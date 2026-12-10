"""The angler's head turned a degree at a time, cleanly (owner, 2026-12-09: "the little light box that's supposed to
be in his face is sometimes not": turning the 14-pixel head sprite itself sheared the face's one-pixel light rim out
past the hood). RotSprite: the head scaled up 8 times with Scale2x (which keeps its edges as lines), turned about
the neck (Angler.NECK), and read back at the original size, each pixel from the middle of its block. Writes
art/angler/head_turn/<deg>.png for -MAX..MAX (deg + MAX in the name, so 0..2*MAX), from art/angler/head.png; the
angler shows the nearest one instead of turning the sprite. Run again after the head's art changes."""
import math
import os
from PIL import Image

MAX = 20
NECK = (69.0, 95.0)
src = Image.open("art/angler/head.png").convert("RGBA")
x0, y0, x1, y1 = src.getbbox()
PAD = 6
box = (x0 - PAD, y0 - PAD, x1 + PAD, y1 + PAD)
crop = src.crop(box)


def scale2x(im):
    w, h = im.size
    p = im.load()
    out = Image.new("RGBA", (w * 2, h * 2))
    q = out.load()
    for y in range(h):
        for x in range(w):
            e = p[x, y]
            a = p[x, y - 1] if y > 0 else e
            b = p[x + 1, y] if x < w - 1 else e
            c = p[x - 1, y] if x > 0 else e
            d = p[x, y + 1] if y < h - 1 else e
            if c == a and c != d and a != b:
                e0 = a
            else:
                e0 = e
            if a == b and a != c and b != d:
                e1 = b
            else:
                e1 = e
            if d == c and d != b and c != a:
                e2 = c
            else:
                e2 = e
            if b == d and b != a and d != c:
                e3 = d
            else:
                e3 = e
            q[2 * x, 2 * y], q[2 * x + 1, 2 * y], q[2 * x, 2 * y + 1], q[2 * x + 1, 2 * y + 1] = e0, e1, e2, e3
    return out


big = scale2x(scale2x(scale2x(crop)))
bp = big.load()
K = 8
os.makedirs("art/angler/head_turn", exist_ok=True)
for deg in range(-MAX, MAX + 1):
    t = math.radians(deg)
    ct, st = math.cos(t), math.sin(t)
    out = Image.new("RGBA", src.size)
    op = out.load()
    for y in range(box[1] - 4, box[3] + 4):
        for x in range(box[0] - 4, box[2] + 4):
            # This pixel's middle, turned back about the neck, read from the big head.
            dx, dy = x + 0.5 - NECK[0], y + 0.5 - NECK[1]
            sx = NECK[0] + dx * ct + dy * st
            sy = NECK[1] - dx * st + dy * ct
            bx, by = int(math.floor((sx - box[0]) * K)), int(math.floor((sy - box[1]) * K))
            if 0 <= bx < big.width and 0 <= by < big.height:
                op[x, y] = bp[bx, by]
    out.save(f"art/angler/head_turn/{deg + MAX:02d}.png")
