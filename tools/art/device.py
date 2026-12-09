# Draws the Moonpager's small parts as a first pass, exactly as Device drew them in code (owner, 2026-12-09:
# drawings as sprites the owner can repaint): one PNG per layer of art/src/device.aseprite (12x12), made from these
# once (tools/art/emotes_to_aseprite.lua, size=12) and the truth after that. Export with tools/export_art.sh device.
#   python3 -I tools/art/device.py OUT_DIR
# aerial_on / aerial_off: the aerial at the top left (3 wide: the light on its top 3 rows, then the stalk), its
# light lit or dim; signal: the three bars (11x9 at the top left).
import os
import sys

from PIL import Image

DEEP = (0x16, 0x13, 0x2E, 255)
GLOW = (0x6F, 0xD8, 0xC4)


def rect(im, x, y, w, h, col):
    for yy in range(y, y + h):
        for xx in range(x, x + w):
            im.putpixel((xx, yy), col)


def main(out):
    os.makedirs(out, exist_ok=True)
    for name, a in (("aerial_on", 255), ("aerial_off", round(255 * 0.35))):
        im = Image.new("RGBA", (12, 12), (0, 0, 0, 0))
        rect(im, 0, 3, 3, 9, DEEP)
        rect(im, 0, 0, 3, 3, GLOW + (a,))
        im.save(os.path.join(out, f"{name}.png"))
    im = Image.new("RGBA", (12, 12), (0, 0, 0, 0))
    for k in range(3):
        h = 3 + k * 2
        rect(im, k * 4, 9 - h, 3, h, DEEP)
    im.save(os.path.join(out, "signal.png"))


if __name__ == "__main__":
    main(sys.argv[1])
