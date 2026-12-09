# Odile's face at 48x48, a first pass (owner, 2026-12-09: twice the detail, shown at 1x, as the genre's portraits
# are bigger drawings at the same pixel size): every 24x24 part in art/odile doubled with Scale2x (EPX), which
# rounds the stair-steps off diagonals instead of copying each pixel as a 2x2 block. Written to OUT_DIR, then
# made into art/src/odile48.aseprite (tools/art/emotes_to_aseprite.lua) and refined there by hand.
#   python3 -I tools/art/odile48.py OUT_DIR
import glob
import os
import sys

from PIL import Image


def scale2x(src):
    w, h = src.size
    out = Image.new("RGBA", (w * 2, h * 2))
    p = src.load()

    def at(x, y):
        return p[min(max(x, 0), w - 1), min(max(y, 0), h - 1)]

    for y in range(h):
        for x in range(w):
            e = at(x, y)
            b, d, f, hh = at(x, y - 1), at(x - 1, y), at(x + 1, y), at(x, y + 1)
            e0 = d if d == b and b != f and d != hh else e
            e1 = f if b == f and b != d and f != hh else e
            e2 = d if d == hh and d != b and hh != f else e
            e3 = f if hh == f and d != hh and b != f else e
            out.putpixel((x * 2, y * 2), e0)
            out.putpixel((x * 2 + 1, y * 2), e1)
            out.putpixel((x * 2, y * 2 + 1), e2)
            out.putpixel((x * 2 + 1, y * 2 + 1), e3)
    return out


# The eyes redrawn by hand at 48 (doubling a 2x2 eye only blurs it): each a lash line, the white, an iris with
# a catch-light, looking in toward the nose as the 24 px ones do. Left eye x 18-21, right 26-29, rows 15-20.
INK = (27, 20, 38, 255)
WHITE = (233, 230, 240, 255)
SHINE = (255, 255, 255, 255)


def eye_open(im, tall=False):
    top = 15 if tall else 16
    for x0, inward in ((18, 1), (26, -1)):
        for x in range(x0 - (1 if inward > 0 else 0), x0 + 4 + (1 if inward < 0 else 0)):
            im.putpixel((x, top), INK)
        for y in range(top + 1, 20 + (1 if tall else 0)):
            for x in range(x0, x0 + 4):
                im.putpixel((x, y), WHITE)
        ix = x0 + 2 if inward > 0 else x0
        for y in range(top + 1, 20 + (1 if tall else 0)):
            for x in (ix, ix + 1):
                im.putpixel((x, y), INK)
        im.putpixel((ix, top + 1), SHINE)


def eye_arc(im, x0, up=True):
    # A happy ^ (up) or a closed curve (down), 5 wide.
    pts = [(0, 3), (1, 2), (2, 1), (3, 2), (4, 3)] if up else [(0, 1), (1, 2), (2, 2), (3, 2), (4, 1)]
    for dx, dy in pts:
        im.putpixel((x0 + dx, 16 + dy), INK)


def eyes(name):
    im = Image.new("RGBA", (48, 48))
    if name == "open":
        eye_open(im)
    elif name == "wide":
        eye_open(im, tall=True)
    elif name == "sad":
        eye_open(im)
        # The inner ends of the lashes lifted: worried, sad.
        for x, y in ((21, 15), (26, 15)):
            im.putpixel((x, y), INK)
        for x, y in ((17, 16), (30, 16)):
            im.putpixel((x, y), (0, 0, 0, 0))
    elif name == "shut":
        eye_arc(im, 17, up=False)
        eye_arc(im, 26, up=False)
    elif name == "happy":
        eye_arc(im, 17)
        eye_arc(im, 26)
    elif name == "squeeze":
        for dx, dy in ((0, 0), (1, 1), (2, 2), (1, 3), (0, 4)):
            im.putpixel((18 + dx, 15 + dy), INK)
            im.putpixel((29 - dx, 15 + dy), INK)
    elif name == "wink":
        full = Image.new("RGBA", (48, 48))
        eye_open(full)
        im.paste(full.crop((16, 14, 23, 22)), (16, 14))
        eye_arc(im, 26)
    return im


def main():
    out = sys.argv[1]
    os.makedirs(out, exist_ok=True)
    for f in sorted(glob.glob("art/odile/*.png")):
        scale2x(Image.open(f).convert("RGBA")).save(os.path.join(out, os.path.basename(f)))
    for name in ("open", "wide", "sad", "shut", "happy", "squeeze", "wink"):
        eyes(name).save(os.path.join(out, "e_%s.png" % name))
    print("doubled", len(glob.glob(os.path.join(out, "*.png"))), "parts to", out, "(eyes by hand)")


main()
