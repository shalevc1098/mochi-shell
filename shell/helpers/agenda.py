#!/usr/bin/env python3
"""Calendar events for mochi, from iCal (.ics) links, files or folders (standard library only).

usage: agenda.py '<sources json>' <days back> <days ahead>
  sources: [{"name": "Work", "url": "https://... or webcal://..."}, {"name": "Home", "path": "~/cal"}]
  A Google calendar's "secret address in iCal format" is a link; CalDAV calendars (Nextcloud,
  iCloud, Fastmail...) can be synced to a folder of .ics files with vdirsyncer.

Prints {"events": [{title, start, end, allDay, location, calendar, color}], "errors": [...]}
with start / end in epoch milliseconds. Repeating events are expanded within the window
(FREQ DAILY / WEEKLY / MONTHLY / YEARLY with INTERVAL, COUNT, UNTIL, BYDAY, BYMONTHDAY,
BYMONTH, EXDATE, RECURRENCE-ID). Links are cached so the last copy is used while offline.
"""

import hashlib
import json
import os
import sys
import urllib.request
from datetime import date, datetime, timedelta, timezone
from pathlib import Path

try:
    from zoneinfo import ZoneInfo
except ImportError:  # very old Python
    ZoneInfo = None



def local_zone():
    """The system's time zone with its daylight-saving rules. datetime.now().astimezone() is only
    today's fixed offset: a summer event read in winter came out an hour off, and an all-day event
    then spilled onto the next day too."""
    if ZoneInfo is not None:
        name = os.environ.get("TZ", "").lstrip(":")
        try:
            if name:
                return ZoneInfo(name)
        except Exception:
            pass
        try:
            with open("/etc/localtime", "rb") as f:
                return ZoneInfo.from_file(f, key="localtime")
        except Exception:
            pass
    return datetime.now().astimezone().tzinfo


LOCAL = local_zone()
CACHE = Path(os.environ.get("XDG_CACHE_HOME") or Path.home() / ".cache") / "mochi-shell" / "calendars"
DAYS = ["MO", "TU", "WE", "TH", "FR", "SA", "SU"]
# Windows / Outlook zone names that show up in TZID
WINDOWS_ZONES = {
    "Israel Standard Time": "Asia/Jerusalem", "UTC": "UTC", "GMT Standard Time": "Europe/London",
    "W. Europe Standard Time": "Europe/Berlin", "Central Europe Standard Time": "Europe/Budapest",
    "Romance Standard Time": "Europe/Paris", "Eastern Standard Time": "America/New_York",
    "Central Standard Time": "America/Chicago", "Mountain Standard Time": "America/Denver",
    "Pacific Standard Time": "America/Los_Angeles", "India Standard Time": "Asia/Kolkata",
    "China Standard Time": "Asia/Shanghai", "Tokyo Standard Time": "Asia/Tokyo",
    "AUS Eastern Standard Time": "Australia/Sydney", "Russian Standard Time": "Europe/Moscow",
}


def zone(name):
    if not name or ZoneInfo is None:
        return LOCAL
    name = name.strip('"')
    for candidate in (name, WINDOWS_ZONES.get(name), name.split("/", 1)[-1] if "/" in name else None):
        if not candidate:
            continue
        try:
            return ZoneInfo(candidate)
        except Exception:
            pass
    return LOCAL


def unescape(text):
    out, i = [], 0
    while i < len(text):
        c = text[i]
        if c == "\\" and i + 1 < len(text):
            n = text[i + 1]
            out.append("\n" if n in "nN" else n)
            i += 2
        else:
            out.append(c)
            i += 1
    return "".join(out)


def parse_line(line):
    """'NAME;P=V;Q="x:y":value' -> (NAME, {P: V}, value)"""
    quoted, cut = False, None
    for i, c in enumerate(line):
        if c == '"':
            quoted = not quoted
        elif c == ":" and not quoted:
            cut = i
            break
    if cut is None:
        return None
    head, value = line[:cut], line[cut + 1:]
    parts = head.split(";")
    params = {}
    for p in parts[1:]:
        if "=" in p:
            k, v = p.split("=", 1)
            params[k.upper()] = v
    return parts[0].upper(), params, value


def parse_ics(text):
    """The VEVENTs of a calendar as dicts of NAME -> [(params, value)]."""
    lines = []
    for raw in text.replace("\r\n", "\n").replace("\r", "\n").split("\n"):
        if raw[:1] in (" ", "\t") and lines:
            lines[-1] += raw[1:]
        else:
            lines.append(raw)
    events, current, depth = [], None, 0
    for line in lines:
        parsed = parse_line(line)
        if not parsed:
            continue
        name, params, value = parsed
        if name == "BEGIN":
            if value.upper() == "VEVENT" and current is None:
                current, depth = {}, 0
            elif current is not None:
                depth += 1  # a VALARM inside the event
        elif name == "END":
            if current is not None:
                if depth:
                    depth -= 1
                elif value.upper() == "VEVENT":
                    events.append(current)
                    current = None
        elif current is not None and not depth:
            current.setdefault(name, []).append((params, value))
    return events


def when(params, value):
    """-> (aware datetime, all day?)"""
    value = value.strip()
    if params.get("VALUE", "").upper() == "DATE" or (len(value) == 8 and value.isdigit()):
        d = datetime.strptime(value[:8], "%Y%m%d")
        return d.replace(tzinfo=LOCAL), True
    utc = value.endswith("Z")
    d = datetime.strptime(value.rstrip("Z")[:15], "%Y%m%dT%H%M%S")
    if utc:
        return d.replace(tzinfo=timezone.utc), False
    return d.replace(tzinfo=zone(params.get("TZID"))), False


def duration(text):
    """ISO 8601 duration ('PT1H30M', 'P1D', '-PT15M') -> timedelta"""
    text = text.strip()
    sign = -1 if text.startswith("-") else 1
    text = text.lstrip("+-")[1:]  # drop the P
    days = seconds = 0
    num, in_time = "", False
    for c in text:
        if c == "T":
            in_time = True
        elif c.isdigit():
            num += c
        else:
            n = int(num or 0)
            num = ""
            if c == "W":
                days += 7 * n
            elif c == "D":
                days += n
            elif c == "H":
                seconds += 3600 * n
            elif c == "M" and in_time:
                seconds += 60 * n
            elif c == "S":
                seconds += n
    return sign * timedelta(days=days, seconds=seconds)


def nth_weekday(year, month, weekday, n):
    """the n-th (1-based, negative from the end) given weekday of a month, or None"""
    first = date(year, month, 1)
    days_in = (date(year + month // 12, month % 12 + 1, 1) - first).days
    matches = [first + timedelta(d) for d in range(days_in) if (first + timedelta(d)).weekday() == weekday]
    try:
        return matches[n - 1] if n > 0 else matches[n]
    except IndexError:
        return None


def occurrences(start, rule, window_end):
    """start times (wall clock in the event's zone) of a repeating event up to window_end"""
    r = {}
    for part in rule.split(";"):
        if "=" in part:
            k, v = part.split("=", 1)
            r[k.upper()] = v.upper()
    freq = r.get("FREQ", "")
    interval = max(1, int(r.get("INTERVAL", "1") or 1))
    count = int(r["COUNT"]) if "COUNT" in r else None
    until = None
    if "UNTIL" in r:
        until, _ = when({}, r["UNTIL"])
        if len(r["UNTIL"]) == 8:
            until = until + timedelta(days=1) - timedelta(seconds=1)
    byday = [d for d in r.get("BYDAY", "").split(",") if d]
    bymonthday = [int(d) for d in r.get("BYMONTHDAY", "").split(",") if d]
    bymonth = [int(m) for m in r.get("BYMONTH", "").split(",") if m]
    tz = start.tzinfo
    wall = start.replace(tzinfo=None)

    def at(d):
        return datetime.combine(d, wall.time()).replace(tzinfo=tz)

    def candidates():
        k = 0
        while k < 3000:
            if freq == "DAILY":
                yield [wall.date() + timedelta(days=k * interval)]
            elif freq == "WEEKLY":
                week = wall.date() - timedelta(days=wall.weekday()) + timedelta(weeks=k * interval)
                days = sorted({DAYS.index(d[-2:]) for d in byday}) if byday else [wall.weekday()]
                yield [week + timedelta(days=d) for d in days]
            elif freq in ("MONTHLY", "YEARLY"):
                if freq == "MONTHLY":
                    m = wall.month - 1 + k * interval
                    months = [(wall.year + m // 12, m % 12 + 1)]
                else:
                    months = [(wall.year + k * interval, mo) for mo in (bymonth or [wall.month])]
                out = []
                for y, mo in months:
                    if byday:
                        for d in byday:
                            n = int(d[:-2]) if d[:-2] not in ("", "+") else None
                            if n is None:  # every such weekday of the month
                                for i in range(1, 6):
                                    x = nth_weekday(y, mo, DAYS.index(d[-2:]), i)
                                    if x:
                                        out.append(x)
                            else:
                                x = nth_weekday(y, mo, DAYS.index(d[-2:]), n)
                                if x:
                                    out.append(x)
                    else:
                        for md in bymonthday or [wall.day]:
                            last = (date(y + mo // 12, mo % 12 + 1, 1) - timedelta(days=1)).day
                            day = md if md > 0 else last + md + 1
                            if 1 <= day <= last:
                                out.append(date(y, mo, day))
                yield sorted(set(out))
            else:
                yield []
                return
            k += 1

    made = 0
    for group in candidates():
        for d in group:
            occ = at(d)
            if occ < start:
                continue
            if until and occ > until:
                return
            if occ > window_end:
                return
            made += 1
            if count is not None and made > count:
                return
            yield occ


def events_of(text, source, window_start, window_end):
    out = []
    raw = parse_ics(text)
    # one-off changes to repeating events: UID -> {original start: event}
    overrides = {}
    for ev in raw:
        if "RECURRENCE-ID" in ev:
            p, v = ev["RECURRENCE-ID"][0]
            overrides.setdefault(ev.get("UID", [({}, "")])[0][1], {})[when(p, v)[0].timestamp()] = ev

    def one(ev, start=None):
        if ev.get("STATUS", [({}, "")])[0][1].upper() == "CANCELLED" or "DTSTART" not in ev:
            return None
        p, v = ev["DTSTART"][0]
        s, all_day = when(p, v)
        if "DTEND" in ev:
            e, _ = when(*ev["DTEND"][0])
        elif "DURATION" in ev:
            e = s + duration(ev["DURATION"][0][1])
        else:
            e = s + (timedelta(days=1) if all_day else timedelta(0))
        if start is not None:
            e, s = start + (e - s), start
        if e < window_start or s > window_end:
            return None
        return {
            "title": unescape(ev.get("SUMMARY", [({}, "")])[0][1]) or "(No title)",
            "start": int(s.timestamp() * 1000),
            "end": int(e.timestamp() * 1000),
            "allDay": all_day,
            "location": unescape(ev.get("LOCATION", [({}, "")])[0][1]),
            "calendar": source.get("name", ""),
            "color": source.get("color", ""),
        }

    for ev in raw:
        if "RECURRENCE-ID" in ev:
            item = one(ev)
            if item:
                out.append(item)
            continue
        if "RRULE" not in ev:
            item = one(ev)
            if item:
                out.append(item)
            continue
        if "DTSTART" not in ev:
            continue
        start, _ = when(*ev["DTSTART"][0])
        skip = set()
        for p, v in ev.get("EXDATE", []):
            for x in v.split(","):
                if x.strip():
                    skip.add(when(p, x)[0].timestamp())
        changed = overrides.get(ev.get("UID", [({}, "")])[0][1], {})
        for occ in occurrences(start, ev["RRULE"][0][1], window_end):
            t = occ.timestamp()
            if t in skip or t in changed:
                continue
            item = one(ev, occ)
            if item:
                out.append(item)
    return out


def fetch(url):
    url = url.strip()
    if url.startswith("webcal://"):
        url = "https://" + url[len("webcal://"):]
    CACHE.mkdir(parents=True, exist_ok=True)
    cached = CACHE / (hashlib.sha1(url.encode()).hexdigest() + ".ics")
    try:
        req = urllib.request.Request(url, headers={"User-Agent": "mochi-shell calendar"})
        with urllib.request.urlopen(req, timeout=20) as resp:
            text = resp.read().decode("utf-8", "replace")
        if "BEGIN:VCALENDAR" not in text:
            raise ValueError("not an iCal calendar")
        cached.write_text(text)
        return text, None
    except Exception as e:  # offline or broken: the last good copy
        if cached.exists():
            return cached.read_text(), f"{e} (showing the saved copy)"
        raise


def read_path(path):
    p = Path(os.path.expanduser(path))
    if p.is_dir():
        return "\n".join(f.read_text(errors="replace") for f in sorted(p.rglob("*.ics")))
    return p.read_text(errors="replace")


def main():
    sources = json.loads(sys.argv[1]) if len(sys.argv) > 1 else []
    back = int(sys.argv[2]) if len(sys.argv) > 2 else 45
    ahead = int(sys.argv[3]) if len(sys.argv) > 3 else 200
    now = datetime.now().astimezone()
    window_start, window_end = now - timedelta(days=back), now + timedelta(days=ahead)
    events, errors = [], []
    for source in sources:
        name = source.get("name") or source.get("url") or source.get("path") or "calendar"
        try:
            if source.get("url"):
                text, warning = fetch(source["url"])
                if warning:
                    errors.append(f"{name}: {warning}")
            elif source.get("path"):
                text = read_path(source["path"])
            else:
                continue
            events += events_of(text, source, window_start, window_end)
        except Exception as e:
            errors.append(f"{name}: {e}")
    events.sort(key=lambda e: (e["start"], not e["allDay"]))
    json.dump({"events": events, "errors": errors}, sys.stdout)


if __name__ == "__main__":
    main()
