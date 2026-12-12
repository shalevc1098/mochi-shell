#!/usr/bin/env python3
"""Generate shell/assets/fonts/GoogleSansFlex-<weight>.ttf, mochi's font, one file per weight.

Usage (fontTools: nix shell nixpkgs#python3Packages.fonttools):
  python3 scripts/gen-fonts.py <GoogleSansFlex[ROND,opsz,slnt,wdth,wght].ttf> [roundness]
  The variable font: github.com/google/fonts, ofl/googlesansflex (its OFL.txt goes beside them as GoogleSansFlex-OFL.txt).
  roundness: 0 (sharp corners, the default) to 100 (fully rounded ends).

Qt draws a variable font that mochi loads itself (FontLoader) in its regular weight only, so every
weight is cut from it as a file of its own (about 130 KB each, against 4 MB for the variable one).
"""
import os
import sys

from fontTools.ttLib import TTFont
from fontTools.varLib import instancer

src = sys.argv[1]
rond = float(sys.argv[2]) if len(sys.argv) > 2 else 0
out = os.path.join(os.path.dirname(__file__), "..", "shell", "assets", "fonts")
# roundness first, apart: naming the weights looks each pinned value up among the font's named
# ones, and it names only roundness 0 and 100
rounded = instancer.instantiateVariableFont(TTFont(src), {"ROND": rond})
for weight in range(100, 1000, 100):
    font = instancer.instantiateVariableFont(
        rounded,
        # None pins an axis at its default: the default optical size, width and slant
        {"wght": weight, "opsz": None, "wdth": None, "slnt": None},
        static=True,
        updateFontNames=True,
    )
    font.save(os.path.join(out, f"GoogleSansFlex-{weight}.ttf"))
