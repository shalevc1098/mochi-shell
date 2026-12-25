#!/usr/bin/env python3
"""Read the text in a picture with tesseract, for mochi's screen tools.

No single setup reads screens well: a second language in the mix garbles the first ("add" read
as "800" with another script next to English), and each thresholding method fails on some dark-theme
screens (one misses lines of a terminal, another a busy web page). So this tries a few setups
at once and keeps the one tesseract read the most text from with confidence.

    ocr.py IMAGE [LANGS] [FALLBACK]

LANGS pins the languages ("eng+deu"); empty means the installed ones: each alone, and all
together for mixed text. With many installed (a full install has 100+), just FALLBACK
(default "eng"). Prints the text; standard library only, run with python3 -I.
"""

import concurrent.futures
import os
import shutil
import subprocess
import sys
import tempfile

METHODS = ("1", "2")  # tesseract thresholding: adaptive Otsu, Sauvola


def installed():
    try:
        out = subprocess.run(["tesseract", "--list-langs"], capture_output=True, text=True, timeout=10).stdout
    except (OSError, subprocess.TimeoutExpired):
        return []
    return [l.strip() for l in out.splitlines()[1:] if l.strip() and l.strip() != "osd"]


def candidates(pinned, fallback):
    if pinned:
        return [pinned]
    langs = installed()
    if not langs:
        return ["eng"]
    if len(langs) > 3:
        return [fallback if fallback in langs else langs[0]]
    sets = list(langs)
    if len(langs) > 1:
        sets.append("+".join(langs))
    return sets


def read(image, langs, method, workdir, psm=None):
    base = os.path.join(workdir, f"{langs}-{method}-{psm or 'auto'}")
    layout = ["--psm", psm] if psm else []
    try:
        subprocess.run(
            ["tesseract", image, base, "-l", langs, *layout, "-c", f"thresholding_method={method}", "txt", "tsv"],
            capture_output=True,
            timeout=60,
        )
    except subprocess.TimeoutExpired:
        return 0.0, ""  # this setup is out; the others may still read it
    try:
        with open(base + ".txt", encoding="utf-8") as f:
            text = f.read()
        with open(base + ".tsv", encoding="utf-8") as f:
            rows = f.read().splitlines()[1:]
    except OSError:
        return 0.0, ""
    # characters read, weighted by how sure tesseract was of each word: reading more text
    # confidently wins; a setup that skips lines, or reads them as junk, scores lower
    score = 0.0
    for row in rows:
        cols = row.split("\t")
        if len(cols) < 12:
            continue
        try:
            conf = float(cols[10])
        except ValueError:
            continue
        word = cols[11].strip()
        if conf > 0 and word:
            score += conf / 100 * len(word)
    return score, text


def main():
    if len(sys.argv) < 2:
        print(__doc__.strip(), file=sys.stderr)
        return 2
    if shutil.which("tesseract") is None:
        return 127  # mochi says tesseract isn't installed
    image = sys.argv[1]
    pinned = sys.argv[2] if len(sys.argv) > 2 else ""
    fallback = sys.argv[3] if len(sys.argv) > 3 and sys.argv[3] else "eng"
    jobs = [(langs, method) for langs in candidates(pinned, fallback) for method in METHODS]
    with tempfile.TemporaryDirectory(prefix="mochi-ocr-") as workdir:
        with concurrent.futures.ThreadPoolExecutor(max_workers=len(jobs)) as pool:
            results = list(pool.map(lambda j: (read(image, j[0], j[1], workdir), j), jobs))
    # the best method for each language set
    best = {}
    for (score, text), (langs, method) in results:
        if langs not in best or score > best[langs][0]:
            best[langs] = (score, text, method)
    # one language unless all of them together read clearly more: together they always edge
    # ahead a little (a few more characters) while garbling single-language text, and only
    # win by a lot on text that really mixes them
    singles = [l for l in best if "+" not in l] or list(best)
    langs = max(singles, key=lambda l: best[l][0])
    mixed = [l for l in best if "+" in l]
    if mixed and best[mixed[0]][0] > best[langs][0] * 1.12:
        langs = mixed[0]
    score, text, method = best[langs]
    # Nothing read: tesseract's page layout finds no text in a few big, isolated words (a clock's
    # digits, a title on a poster). Its sparse-text mode does; only as a fallback, since on
    # ordinary text it loses the line layout.
    if not text.strip():
        jobs = [(langs, m) for m in ("0", "2")]
        with tempfile.TemporaryDirectory(prefix="mochi-ocr-") as workdir:
            with concurrent.futures.ThreadPoolExecutor(max_workers=len(jobs)) as pool:
                sparse = list(pool.map(lambda j: (read(image, j[0], j[1], workdir, "11"), j), jobs))
        (s_score, s_text), (_, s_method) = max(sparse, key=lambda r: r[0][0])
        if s_text.strip():
            score, text, method = s_score, "\n".join(l for l in s_text.splitlines() if l.strip()) + "\n", f"{s_method} sparse"
    print(f"ocr: {langs} method {method} ({score:.0f})", file=sys.stderr)
    sys.stdout.write(text)
    return 0


if __name__ == "__main__":
    sys.exit(main())
