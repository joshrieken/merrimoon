"""The sun's reflection on the water by day (owner, 2026-12-09: it read as a cool white scatter): a warm path under
the sun, a tight band of bright pale gold where it first meets the water below the far shore (the sun's broken
disc), widening and thinning toward the pier, its dashes longer and further apart nearer, gold in the middle and
peach at its fading edges. Writes OUT/glitter_day.png (tools/art/add_layer.lua into stillglass.aseprite); the
glitter shader still twinkles it."""
import random
import sys
from PIL import Image

OUT = sys.argv[1]
CX, TOP, BOTTOM = 247.5, 101, 179
CORE, GOLD, PEACH = (255, 247, 214), (255, 226, 158), (255, 204, 168)
im = Image.new("RGBA", (320, 180))
px = im.load()
rnd = random.Random(11)
for y in range(TOP, BOTTOM + 1):
    t = (y - TOP) / (BOTTOM - TOP)
    if t > 0.12 and rnd.random() < 0.25 + t * 0.35:
        continue  # gaps between the ripples, more of them nearer
    half = 3.0 + 34.0 * t ** 1.2
    x = CX - half + rnd.uniform(0, 3)
    while x < CX + half:
        n = rnd.randint(2, 3) if t < 0.15 else rnd.randint(2, 4 + int(t * 4))
        off = abs(x + n / 2 - CX) / half  # 0 in the middle, 1 at the edge
        if rnd.random() < (0.95 if t < 0.12 else 0.75 - off * 0.45):
            if off < 0.3 and t < 0.5:
                c, a = CORE, 235 - t * 120
            elif off < 0.65:
                c, a = GOLD, 190 - t * 90 - off * 40
            else:
                c, a = PEACH, 120 - t * 50
            for i in range(n):
                xx = int(x) + i
                if 0 <= xx < 320:
                    px[xx, y] = (*c, max(30, int(a)))
        x += n + (rnd.randint(0, 1) if t < 0.12 else rnd.randint(1, 3 + int(t * 6)))
im.save(f"{OUT}/glitter_day.png")
