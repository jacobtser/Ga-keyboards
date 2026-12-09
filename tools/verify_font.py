"""Verify that the bundled Noto Sans subset covers every keyboard glyph."""
from fontTools.ttLib import TTFont
import os
import sys

FONT = sys.argv[1] if len(sys.argv) > 1 else "NotoSans-Ga.ttf"

# Code points used by the keyboard: ASCII, Latin-1, Latin Extended-A/B,
# IPA extensions, combining diacritics, Latin Extended Additional,
# General Punctuation and Currency Symbols.
RANGES = [
    (0x0020, 0x007E),
    (0x00A0, 0x024F),
    (0x0250, 0x02AF),
    (0x0300, 0x036F),
    (0x1E00, 0x1EFF),
    (0x2000, 0x206F),
    (0x20A0, 0x20CF),
]

REQUIRED = [ord(c) for c in (
    "iíìĩĩ́ẽ́ẽ̀eéè"
    "ɛɛ́ɛ̀ɛ̃ɛ̃́ɛ̃̀"
    "aáàãã́ã̀"
    "ɔɔ́ɔ̀ɔ̃ɔ̃́ɔ̃̀"
    "oóòõṍõ̀"
    "uúùũṹũ̀"
    "ŋƐƆŊ"
    "1234567890.,?!'\"~#+=₵&@-/:;()[]{}%^*_\\|<>€£¥•"
    "“”‘’…—·ABC space return"
)]

font = TTFont(FONT)
cmap = font.getBestCmap()
missing = [cp for cp in REQUIRED if cp not in cmap]

print(f"Font: {FONT}")
print(f"Size: {os.path.getsize(FONT) / 1024:.1f} KB")
print(f"Glyphs in cmap: {len(cmap)}")
print(f"Missing required code points: {len(missing)}")
for cp in missing:
    print(f"  U+{cp:04X}")

if missing:
    sys.exit(1)
