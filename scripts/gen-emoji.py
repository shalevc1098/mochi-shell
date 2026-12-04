#!/usr/bin/env python3
"""Generate shell/assets/emoji.tsv for the launcher's ":" picker.

Usage: python3 scripts/gen-emoji.py <emoji-test.txt> <cldr annotations dir>
  emoji-test.txt: nixpkgs#unicode-emoji, share/unicode/emoji/emoji-test.txt
  annotations: nixpkgs#cldr-annotations, share/unicode/cldr/common (annotations/en.xml and
  annotationsDerived/en.xml are read)

Each line: character <TAB> name <TAB> group <TAB> keywords. Emoji first (no skin-tone variants,
Unicode emoji <= 15.1 so common fonts have them), then symbols named from Python's Unicode
database. Keywords are CLDR's English search words ("smile", "lol", ...).
"""
import html
import re
import sys
import unicodedata

keywords = {}
for sub in ("annotations", "annotationsDerived"):
    try:
        text = open(f"{sys.argv[2]}/{sub}/en.xml", encoding="utf-8").read()
    except OSError:
        continue
    for cp, kind, words in re.findall(r'<annotation cp="([^"]+)"( type="tts")?>([^<]*)</annotation>', text):
        if kind:
            continue
        cp = html.unescape(cp)
        keywords.setdefault(cp, []).extend(w.strip().lower() for w in html.unescape(words).split("|"))


def words_for(char, name):
    found = keywords.get(char) or keywords.get(char.replace("\ufe0f", "")) or []
    out = []
    for w in found:
        if w and w not in name and w not in out:
            out.append(w)
    return " ".join(out)

MAX_EMOJI_VERSION = 15.1
rows, seen = [], set()

group = ""
for line in open(sys.argv[1], encoding="utf-8"):
    if line.startswith("# group:"):
        group = line.split(":", 1)[1].strip()
        continue
    if line.startswith("#") or "; fully-qualified" not in line or group == "Component":
        continue
    m = re.search(r"# (\S+) E(\d+\.\d+) (.+)$", line.strip())
    if not m:
        continue
    char, version, name = m.group(1), float(m.group(2)), m.group(3)
    if version > MAX_EMOJI_VERSION or "skin tone" in name:
        continue
    seen.add(char)
    seen.add(char.replace("️", ""))
    rows.append((char, name, group, words_for(char, name)))

SYMBOLS = [
    ("Arrows", [(0x2190, 0x21FF), (0x27F0, 0x27FF)]),
    ("Math", [(0x2200, 0x22FF), (0x00D7, 0x00D7), (0x00F7, 0x00F7), (0x00B1, 0x00B1)]),
    ("Greek", [(0x0391, 0x03A9), (0x03B1, 0x03C9)]),
    ("Currency", [(0x20A0, 0x20C0), (0x0024, 0x0024), (0x00A2, 0x00A5)]),
    ("Letterlike", [(0x2100, 0x214F)]),
    ("Super & subscript", [(0x2070, 0x209C), (0x00B2, 0x00B3), (0x00B9, 0x00B9)]),
    ("Fractions", [(0x2150, 0x215F), (0x00BC, 0x00BE)]),
    ("Technical", [(0x2300, 0x23FF)]),
    ("Shapes", [(0x25A0, 0x25FF)]),
    ("Misc symbols", [(0x2600, 0x26FF)]),
    ("Dingbats", [(0x2700, 0x27BF)]),
    ("Punctuation", [(0x2010, 0x2027), (0x2030, 0x205E), (0x00A1, 0x00BF)]),
]
for group, ranges in SYMBOLS:
    for lo, hi in ranges:
        for cp in range(lo, hi + 1):
            ch = chr(cp)
            name = unicodedata.name(ch, "")
            if not name or ch in seen or unicodedata.category(ch) in ("Cc", "Cf", "Zs", "Mn"):
                continue
            seen.add(ch)
            rows.append((ch, name.lower(), group, words_for(ch, name.lower())))

with open("shell/assets/emoji.tsv", "w", encoding="utf-8") as f:
    for char, name, group, words in rows:
        f.write(f"{char}\t{name}\t{group}\t{words}\n")
print(f"{len(rows)} entries")
