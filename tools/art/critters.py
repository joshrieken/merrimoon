# Draws the lake's critters as a first pass, exactly as scripts/critters.gd drew them in code (owner, 2026-12-09:
# drawings as sprites the owner can repaint): one PNG per layer of art/src/critters.aseprite, made from these once
# (tools/art/emotes_to_aseprite.lua with w/h) and the truth after that. Repaint there; export with
# tools/export_art.sh critters.
#   python3 -I tools/art/critters.py OUT_DIR
# All 18x10. Birds: the bird's own (0, 0) at pixel (8, 1), facing right: <species>_<up|down|flat>, and ribbon_tail (the
# streamers, drawn behind and bobbed by the code). Water-bird: 18x10, its (0, 0) at pixel (8, 5), facing right:
# waterbird_<0..4>, the dabble from level (0) to head right down (4).
import os
import sys

from PIL import Image


def c(hexs, a=1.0):
    return (int(hexs[0:2], 16), int(hexs[2:4], 16), int(hexs[4:6], 16), round(255 * a))


BIRD, RIBBON, TAIL, FINCH, HEART = "3a3258", "f4f0ff", "fbe2ff", "2a2a50", "ffcf6a"
WHITE, GLOW, DIM, LIT, NIGHT, GOLD = "ffffff", "6fd8c4", "6e68a0", "5d5880", "121024", "ffd98a"
BODY = [(-1, 3), (-1, 2), (0, 2), (1, 2), (2, 2), (3, 2), (4, 2), (5, 1), (5, 2), (6, 2)]
WINGS = {
    "up": [(3, 1), (2, 0), (3, 0)],
    "down": [(3, 3), (2, 4), (3, 4)],
    "flat": [(2, 1), (3, 1)],
}
TAIL_DOTS = [(-2, 3), (-3, 3), (-4, 3), (-5, 3), (-6, 4), (-7, 4)]


def put(im, x, y, w, h, col):
    layer = Image.new("RGBA", im.size, (0, 0, 0, 0))
    for yy in range(y, y + h):
        for xx in range(x, x + w):
            if 0 <= xx < im.width and 0 <= yy < im.height:
                layer.putpixel((xx, yy), col)
    im.alpha_composite(layer)


def main(out):
    os.makedirs(out, exist_ok=True)
    for species, col in (("swift", BIRD), ("ribbon", RIBBON), ("finch", FINCH)):
        for wing, extra in WINGS.items():
            im = Image.new("RGBA", (18, 10), (0, 0, 0, 0))
            for x, y in BODY + extra:
                put(im, x + 8, y + 1, 1, 1, c(col))
            if species == "finch":
                put(im, 2 + 8, 2 + 1, 1, 1, c(HEART))
            im.save(os.path.join(out, f"{species}_{wing}.png"))
    im = Image.new("RGBA", (18, 10), (0, 0, 0, 0))
    for x, y in TAIL_DOTS:
        put(im, x + 8, y + 1, 1, 1, c(TAIL, 0.85))
    im.save(os.path.join(out, "ribbon_tail.png"))
    for i in range(5):
        dip = i / 4.0
        head_y = round(-2 + 4 * dip)
        d = round(dip)
        parts = [
            (-7, 4, 4, 1, c(WHITE, 0.45)),
            (-3, 3, 2, 1, c(WHITE, 0.45)),
            (-4, -2 - d, 1, 1, c(GLOW, 0.6)),
            (-3, -1 - d, 2, 1, c(GLOW, 0.75)),
            (-1, 0 - d, 1, 1, c(GLOW, 0.85)),
            (-3, 1, 2, 1, c(GLOW, 0.45)),
            (1, 0, 5, 1, c(DIM)),
            (0, 1, 7, 2, c(DIM)),
            (1, 3, 6, 1, c(DIM)),
            (1, 1, 4, 1, c(LIT)),
            (6, 1, 1, 1, c(GLOW, 0.7)),
            (6, head_y + 2, 1, 1, c(NIGHT)),
            (6, head_y, 2, 2, c(NIGHT)),
            (7, head_y, 1, 1, c(GLOW)),
            (6, head_y - 1, 1, 1, c(GLOW)),
            (7, head_y - 2, 2, 1, c(GLOW)),
            (8, head_y + 1, 2, 1, c(GOLD)),
            (-1, 4, 9, 1, c(WHITE, 0.3)),
        ]
        im = Image.new("RGBA", (18, 10), (0, 0, 0, 0))
        for x, y, w, h, col in parts:
            put(im, x + 8, y + 5, w, h, col)
        im.save(os.path.join(out, f"waterbird_{i}.png"))


if __name__ == "__main__":
    main(sys.argv[1])
