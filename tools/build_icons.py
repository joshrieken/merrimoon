#!/usr/bin/env python3
"""Packs the pixel icons (art/icons/<hex>-<word>.png, one per emoji, exported from art/src/icons.aseprite) into
fonts/icons.ttf, a color font (PNG glyphs in an sbix table, a strike for each whole scale of 10 px, 1x to 8x) that sits behind VT323 as a
fallback, so an emoji in any text draws as the game's own pixel icon on every platform.

Each icon is mapped to a private-use character (U+E000 on, in file order), not to its emoji: text shaping sends
real emoji to the system's emoji font first. data/icons.json lists which (emoji -> character code) for `Icons`
(scripts/icons.gd), which swaps them in all game text. Each icon is cropped to its drawn width.
A color font, not a bitmap (.fnt) one: Godot tints a bitmap font's glyphs with the text color. A strike per
scale: Godot draws text at the window's scale (10 px text in a 3x window asks for 30 px), so each scale finds
the icon drawn pixel for pixel at it, never stretched.

Usage: python3 -I tools/build_icons.py   (stdlib and PIL only)
"""

import io
import json
import os
import struct
import sys

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "art", "icons")
OUT = os.path.join(ROOT, "fonts", "icons.ttf")
MAP = os.path.join(ROOT, "data", "icons.json")
PPEM = 10  # pixels per em at 1x: the size VT323 is drawn at
SCALES = range(1, 9)
UPEM = 1000
PX = UPEM // PPEM  # font units per pixel
# The line's height above and below the baseline, in pixels, kept within VT323's (8 and 2 at 10) so the icons
# never make a line of text taller; declared at half (M) because Godot reads this font at twice its size.
ASCENT, DESCENT = 8, 2
M = PX // 2
PUA = 0xE000


def icons():
    names = sorted(f for f in os.listdir(SRC) if f.endswith(".png") and "-" in f)
    out = []
    for f in names:
        im = Image.open(os.path.join(SRC, f)).convert("RGBA")
        box = im.getbbox()
        if box:
            im = im.crop((box[0], 0, box[2], im.height))
        pngs = {}
        for k in SCALES:
            buf = io.BytesIO()
            im.resize((im.width * k, im.height * k), Image.NEAREST).save(buf, "PNG", optimize=True)
            pngs[k] = buf.getvalue()
        out.append((f, pngs, im.width, im.height))
    return out


def table_head(n_glyphs):
    return struct.pack(
        ">HHiIIHHqqhhhhHHhhh",
        1, 0,  # version
        0x00010000,  # fontRevision
        0,  # checkSumAdjustment
        0x5F0F3CF5,  # magic
        0x000B,  # flags
        UPEM,
        0, 0,  # created, modified
        0, -DESCENT * M, 16 * PX, ASCENT * M,  # bbox
        0,  # macStyle
        8,  # lowestRecPPEM
        2,  # fontDirectionHint
        0,  # indexToLocFormat: short
        0,  # glyphDataFormat
    )


def table_hhea(n_glyphs, max_adv):
    return struct.pack(
        ">IhhhHhhhhhhhhhhhH",
        0x00010000,
        ASCENT * M, -DESCENT * M, 0,
        max_adv, 0, 0, max_adv,
        1, 0, 0,
        0, 0, 0, 0,
        0,
        n_glyphs,
    )


def table_maxp(n_glyphs):
    return struct.pack(">IHHHHHHHHHHHHHH", 0x00010000, n_glyphs, 0, 0, 0, 0, 2, 0, 0, 0, 0, 0, 0, 0, 0)


def table_os2(first, last):
    return struct.pack(
        ">HhHHHhhhhhhhhhhh10sIIII4sHHHhhhHHIIhhHHH",
        4, 5 * PX, 400, 5, 0,
        0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
        0,
        bytes(10),
        0, 0, 0, 0,
        b"LCCZ",
        0x40, min(first, 0xFFFF), min(last, 0xFFFF),
        ASCENT * M, -DESCENT * M, 0,
        ASCENT * M, DESCENT * M,
        1, 0,
        5 * PX, 7 * PX, 0, 32, 0,
    )


def table_name():
    recs = [(1, "Merrimoon Icons"), (2, "Regular"), (4, "Merrimoon Icons"), (6, "MerrimoonIcons")]
    strings = b""
    entries = b""
    for nid, s in recs:
        data = s.encode("utf-16-be")
        entries += struct.pack(">HHHHHH", 3, 1, 0x409, nid, len(data), len(strings))
        strings += data
    return struct.pack(">HHH", 0, len(recs), 6 + 12 * len(recs)) + entries + strings


def table_cmap(codes):
    # Format 12: one group per character (glyph i + 1 for codes[i]).
    groups = b"".join(struct.pack(">III", c, c, i + 1) for i, c in enumerate(codes))
    sub = struct.pack(">HHIII", 12, 0, 16 + len(groups), 0, len(codes)) + groups
    return struct.pack(">HHHHI", 0, 1, 3, 10, 12) + sub


def table_post():
    return struct.pack(">IIhhIIIII", 0x00030000, 0, 0, 0, 1, 0, 0, 0, 0)


def table_sbix(items, n_glyphs):
    # A strike per scale; glyph 0 (.notdef) empty. Each PNG sits on the baseline, its foot DESCENT - 1 below.
    strikes = []
    for k in SCALES:
        datas = [b""]
        for _, pngs, w, h in items:
            datas.append(struct.pack(">hh4s", 0, -(DESCENT - 1) * k, b"png ") + pngs[k])
        head = 4 + 4 * (n_glyphs + 1)
        offsets = []
        at = head
        for d in datas:
            offsets.append(at)
            at += len(d)
        offsets.append(at)
        strikes.append(
            struct.pack(">HH", 2 * PPEM * k, 72) + b"".join(struct.pack(">I", o) for o in offsets) + b"".join(datas)
        )
    out = struct.pack(">HHI", 1, 1, len(strikes))
    at = 8 + 4 * len(strikes)
    for st in strikes:
        out += struct.pack(">I", at)
        at += len(st)
    return out + b"".join(strikes)


def build(items):
    n = len(items) + 1
    codes = [PUA + i for i in range(len(items))]
    # (Advances at half: Godot reads the strikes at twice their size, so these are doubled back.)
    advs = [0] + [(w + 1) * PX // 2 for _, _, w, _ in items]
    tables = {
        "head": table_head(n),
        "hhea": table_hhea(n, max(advs)),
        "maxp": table_maxp(n),
        "OS/2": table_os2(codes[0] if codes else PUA, codes[-1] if codes else PUA),
        "hmtx": b"".join(struct.pack(">Hh", a, 0) for a in advs),
        "cmap": table_cmap(codes),
        "loca": bytes(2 * (n + 1)),
        "glyf": b"",
        "name": table_name(),
        "post": table_post(),
        "sbix": table_sbix(items, n),
    }
    tags = sorted(tables)
    out = struct.pack(">IHHHH", 0x00010000, len(tags), 0, 0, 0)
    at = 12 + 16 * len(tags)
    dir_ = b""
    body = b""
    for t in tags:
        d = tables[t]
        dir_ += struct.pack(">4sIII", t.encode(), 0, at + len(body), len(d))
        body += d + bytes((4 - len(d) % 4) % 4)
    return out + dir_ + body


def main():
    items = icons()
    with open(OUT, "wb") as fh:
        fh.write(build(items))
    icon_map = {chr(int(f.split("-")[0], 16)): PUA + i for i, (f, _, _, _) in enumerate(items)}
    with open(MAP, "w", encoding="utf-8") as fh:
        json.dump(icon_map, fh, ensure_ascii=False, indent=0, sort_keys=True)
        fh.write("\n")
    print(f"{len(items)} icons -> {os.path.relpath(OUT, ROOT)}")


if __name__ == "__main__":
    sys.exit(main())
