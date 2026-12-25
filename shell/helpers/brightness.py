#!/usr/bin/env python3
"""List the external monitors whose brightness can be set, and how bright each is now.

Asks them directly over DDC/CI. `ddcutil detect` / `getvcp` give the same answer but also probe
the graphics card, and on NVIDIA no window can open meanwhile: a panel opened then froze for over
a second. Prints what ddcutil would, so one parser reads both:

    Display 1
       I2C bus:          /dev/i2c-7
       DRM connector:    card1-DP-2
    VCP 7 VCP 10 C 40 100

Which bus leads to which connector is found by comparing EDIDs. Reading one from a monitor holds up
windows on NVIDIA too (0.2 s in all), so the answer is kept in ~/.cache/mochi-shell/ddc.json until
the monitors or the ports they're on change.

Exits with 1 when it finds none. Standard library only, run with python3 -I.
"""

import concurrent.futures
import fcntl
import glob
import hashlib
import json
import os
import sys
import time

I2C_SLAVE = 0x0703
EDID, DDC = 0x50, 0x37  # the addresses a monitor answers on
BRIGHTNESS = 0x10
CACHE = os.path.join(os.environ.get("XDG_CACHE_HOME") or os.path.expanduser("~/.cache"), "mochi-shell/ddc.json")


def read(path):
    try:
        with open(path, "rb") as f:
            return f.read()
    except OSError:
        return b""


def on_graphics_card(bus):
    """Only a graphics card's buses are asked: on the mainboard's, 0x50 is a memory stick."""
    base = f"/sys/bus/i2c/devices/{bus}"
    name = read(f"{base}/name")
    if b"SMBus" in name or b"SMU" in name:
        return False
    path = os.path.realpath(base)
    while path.startswith("/sys/devices/"):
        kind = read(f"{path}/class")
        if kind:
            return kind.startswith(b"0x03")
        path = os.path.dirname(path)
    return False


def talk(bus, address, message, length, wait=0.0):
    fd = os.open(f"/dev/{bus}", os.O_RDWR)
    try:
        fcntl.ioctl(fd, I2C_SLAVE, address)
        os.write(fd, bytes(message))
        time.sleep(wait)
        return os.read(fd, length)
    finally:
        os.close(fd)


def checksum(data, start):
    for b in data:
        start ^= b
    return start


def brightness(bus):
    request = [0x51, 0x82, 0x01, BRIGHTNESS]
    request.append(checksum(request, DDC << 1))
    for _ in range(5):  # monitors miss a request now and then
        try:
            r = talk(bus, DDC, request, 11, 0.05)
            # a "VCP reply", no error, for brightness
            if r[2:5] == bytes([0x02, 0x00, BRIGHTNESS]) and checksum(r, 0x50) == 0:
                return int.from_bytes(r[8:10], "big"), int.from_bytes(r[6:8], "big")
        except OSError:
            pass
        time.sleep(0.05)
    return None


def edid_of(bus):
    try:
        edid = talk(bus, EDID, [0], 128)
    except OSError:
        return b""
    return edid if edid.startswith(b"\x00\xff\xff\xff\xff\xff\xff\x00") else b""


def match(pool, buses, connectors):
    """{bus: connector}, or None when two monitors say exactly the same about themselves (ddcutil
    tells those apart)."""
    found = {}
    for bus, edid in zip(buses, pool.map(edid_of, buses)):
        same = [c for c, e in connectors.items() if e == edid] if edid else []
        if len(same) > 1:
            return None
        if same:
            found[bus] = same[0]
    return found


def remembered(setup):
    try:
        with open(CACHE) as f:
            kept = json.load(f)
        return kept["buses"] if kept["setup"] == setup else None
    except (OSError, ValueError, KeyError, TypeError):
        return None


def remember(setup, buses):
    try:
        os.makedirs(os.path.dirname(CACHE), exist_ok=True)
        with open(CACHE, "w") as f:
            json.dump({"setup": setup, "buses": buses}, f)
    except OSError:
        pass


def main():
    connectors = {}
    for path in sorted(glob.glob("/sys/class/drm/card*-*")):
        edid = read(f"{path}/edid")[:128]
        if edid:
            connectors[os.path.basename(path)] = edid
    buses = [os.path.basename(b) for b in glob.glob("/sys/bus/i2c/devices/i2c-*")]
    buses = sorted((b for b in buses if on_graphics_card(b)), key=lambda b: int(b[4:]))
    names = [(b, read(f"/sys/bus/i2c/devices/{b}/name").decode(errors="replace")) for b in buses]
    setup = hashlib.sha256(repr((sorted(connectors.items()), names)).encode()).hexdigest()

    with concurrent.futures.ThreadPoolExecutor(max(1, len(buses))) as pool:
        matched = remembered(setup)
        if matched is None:
            matched = match(pool, buses, connectors)
            if matched is None:
                return 1
            if matched:
                remember(setup, matched)
        levels = [(b, c, level) for (b, c), level in zip(matched.items(), pool.map(brightness, matched)) if level]

    for n, (bus, connector, _) in enumerate(levels, 1):
        print(f"Display {n}\n   I2C bus:          /dev/{bus}\n   DRM connector:    {connector}\n")
    for bus, _, (now, most) in levels:
        print(f"VCP {bus[4:]} VCP 10 C {now} {most}")
    return 0 if levels else 1


if __name__ == "__main__":
    sys.exit(main())
