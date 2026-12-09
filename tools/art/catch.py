# Draws the practice catch as a first pass, exactly as CatchFx drew it in code (owner, 2026-12-09: drawings as
# sprites the owner can repaint): one PNG per layer of art/src/catch.aseprite, made from these once
# (tools/art/emotes_to_aseprite.lua, w=4 h=6) and the truth after that. Repaint there; export with
# tools/export_art.sh catch.
#   python3 -I tools/art/catch.py OUT_DIR
# 4x6, the catch's own (0, 0) (the hook) at pixel (2, 0), nose up: fish_0..2 (its tail flicked left, middle,
# right) and junk (a lump).
import os
import sys

from PIL import Image


def c(h):
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), 255)


BODY, BELLY, FIN, EYE, STONE, DIM = "6fd8c4", "c8fff2", "3fa898", "0e1a2a", "9aa2b0", "6e68a0"


def rect(im, x, y, w, h, col):
    for yy in range(y, y + h):
        for xx in range(x, x + w):
            im.putpixel((xx + 2, yy), c(col))


def main(out):
    os.makedirs(out, exist_ok=True)
    for i, flick in enumerate((-1, 0, 1)):
        im = Image.new("RGBA", (4, 6), (0, 0, 0, 0))
        rect(im, -1, 1, 2, 4, BODY)
        rect(im, 0, 2, 1, 2, BELLY)
        rect(im, -1 + flick, 5, 2, 1, FIN)
        rect(im, -1, 1, 1, 1, EYE)
        im.save(os.path.join(out, f"fish_{i}.png"))
    im = Image.new("RGBA", (4, 6), (0, 0, 0, 0))
    rect(im, -1, 0, 3, 3, STONE)
    rect(im, -1, 0, 1, 1, DIM)
    im.save(os.path.join(out, "junk.png"))


if __name__ == "__main__":
    main(sys.argv[1])
