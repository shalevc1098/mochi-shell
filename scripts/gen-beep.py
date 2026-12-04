#!/usr/bin/env python3
"""Writes shell/assets/beep.wav: mochi's alarm and timer sound, a soft "bip bip" that loops.

Two short sine beeps with a little second harmonic (a clock's beep, not a pure test tone),
smooth edges so they don't click, then a pause. Standard library only.
"""
import math
import struct
import wave
from pathlib import Path

RATE = 22050
FREQ = 988.0  # B5
BEEP = 0.11  # seconds per beep
GAP = 0.09
PAUSE = 0.75  # after the pair, before the loop plays it again
PEAK = 0.5


def beep() -> list[float]:
    n = int(BEEP * RATE)
    attack, release = int(0.006 * RATE), int(0.03 * RATE)
    out = []
    for i in range(n):
        t = i / RATE
        env = min(1.0, i / attack) * min(1.0, (n - i) / release)
        s = math.sin(2 * math.pi * FREQ * t) + 0.18 * math.sin(4 * math.pi * FREQ * t)
        out.append(PEAK * env * s / 1.18)
    return out


def silence(seconds: float) -> list[float]:
    return [0.0] * int(seconds * RATE)


samples = beep() + silence(GAP) + beep() + silence(PAUSE)
path = Path(__file__).resolve().parent.parent / "shell" / "assets" / "beep.wav"
with wave.open(str(path), "wb") as w:
    w.setnchannels(1)
    w.setsampwidth(2)
    w.setframerate(RATE)
    w.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, s)) * 32767)) for s in samples))
print(f"wrote {path} ({len(samples) / RATE:.2f} s)")
