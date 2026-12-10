"""The lake's clouds and high cirrus, redrawn for variety (owner, 2026-12-09: "not samey"). Six clouds of different
kinds (a big three-lobed cumulus, a long flat bank, a broken pair, a tall puff, a small puff, a scrap) and seven
cirrus of different kinds, all fibers (a mares' tail with a hook, a loose patch of short fibers, a long double streak,
staggered streamers, a fan, a lone fine line, a broken fiber). Clouds: a lit top row, the body, a shaded base, a
see-through fringe at the sides (stepped, never soft); by night dark against the stars with a faint moonlit top.
Writes the top 40 rows of the clouds and clouds_day layers to OUT (tools/art/add_layer.lua puts them in
stillglass.aseprite) and prints Main.CLOUDS / Main.WISPS: [x, y, w, h, seconds a pixel]."""
import random
import sys
from PIL import Image

OUT = sys.argv[1]
LOOKS = {
    "clouds_day": {
        "top": (255, 253, 255, 255), "body": (251, 246, 255, 255), "shade": (236, 222, 245, 255),
        "base": (220, 200, 232, 255), "fringe": 140, "wisp": (255, 246, 253), "wisp_a": 170,
    },
    "clouds": {
        "top": (54, 49, 100, 255), "body": (28, 25, 69, 255), "shade": (25, 22, 63, 255),
        "base": (22, 19, 56, 255), "fringe": 140, "wisp": (60, 54, 112), "wisp_a": 150,
    },
}
# Each cloud: its place [x, y, w, h], seconds a pixel, and its lobes (cx, cy, rx, ry within the box) over a flat base.
CLOUDS = [
    ((18, 13, 58, 15), 1.5, [(12, 9, 10, 5), (27, 6, 13, 7), (43, 8, 11, 6), (50, 11, 7, 3.5), (6, 11, 6, 3)]),
    ((86, 22, 18, 6), 1.0, [(6, 3.5, 5, 3), (12, 3, 5, 2.6)]),
    ((112, 9, 72, 6), 2.2, [(8, 4, 8, 2.2), (20, 3, 9, 2.8), (34, 3.5, 10, 2.5), (48, 3, 9, 2.8), (62, 4, 9, 2.2)]),
    ((192, 18, 44, 10), 1.3, [(8, 6, 7, 4), (16, 5, 6, 4), (24, 8, 4, 1.5), (31, 6, 6, 3.5), (37, 7, 6, 2.5)]),
    ((246, 11, 34, 13), 1.7, [(17, 6, 8, 6), (10, 9, 7, 4), (25, 9, 7, 4), (17, 3, 5, 3)]),
    ((290, 26, 14, 4), 0.85, [(5, 2.5, 4, 1.8), (10, 2.5, 4, 1.5)]),
]
WISPS = [
    ((4, 2, 46, 5), 3.4, "tail"),
    ((60, 1, 26, 6), 4.6, "mackerel"),
    ((96, 3, 64, 4), 3.9, "double"),
    ((170, 0, 22, 4), 2.9, "feather"),
    ((200, 2, 40, 6), 3.6, "fan"),
    ((252, 5, 30, 2), 4.2, "line"),
    ((288, 1, 30, 4), 3.1, "dashes"),
]


def cloud(px, box, lobes, k):
    x0, y0, w, h = box
    inside = set()
    for y in range(h):
        for x in range(w):
            for cx, cy, rx, ry in lobes:
                if ((x + 0.5 - cx) / rx) ** 2 + ((y + 0.5 - cy) / ry) ** 2 <= 1.0:
                    inside.add((x, y))
                    break
    for x, y in inside:
        up = (x, y - 1) in inside
        down = (x, y + 1) in inside
        side = (x - 1, y) not in inside or (x + 1, y) not in inside
        if not up:
            c = k["top"]
        elif not down:
            c = k["base"]
        elif (x, y + 2) not in inside:
            c = k["shade"]
        else:
            c = k["body"]
        if side and up and down:
            c = (*c[:3], k["fringe"])
        px[x0 + x, y0 + y] = c


def wisp(px, box, kind, k, rnd):
    """Cirrus as fibers (owner, 2026-12-09: a grid of flecks read as a checkerboard): strands of different lengths,
    tapered at their ends, now and then stepping a row up or down, never on a grid."""
    x0, y0, w, h = box
    col = k["wisp"]
    full = k["wisp_a"]

    def put(x, y, a):
        if 0 <= x < w and 0 <= y < h:
            old = px[x0 + x, y0 + y][3]
            px[x0 + x, y0 + y] = (*col, max(old, int(a)))

    def strand(x, y, n, a=1.0, drift=0.0):
        for i in range(n):
            end = min(i, n - 1 - i)
            t = 0.5 if end == 0 else (0.75 if end < 3 else 1.0)
            put(x + i, round(y + drift * i), full * a * t)

    if kind == "tail":  # a long fiber lifting into a hook at its right end, a fainter one under it
        strand(0, 3, w - 5, 1.0)
        for i, (dx, dy) in enumerate([(w - 5, 2), (w - 4, 2), (w - 3, 1), (w - 2, 1), (w - 1, 0)]):
            put(dx, dy, full * (0.9 - i * 0.1))
        strand(6, 4, w // 2, 0.5)
    elif kind == "mackerel":  # a loose patch of short fibers, rows offset at random
        y = 0
        while y < h:
            x = rnd.randint(0, 4)
            while x < w - 3:
                n = rnd.randint(4, 9)
                strand(x, y, n, rnd.choice([0.55, 0.7, 0.85]))
                x += n + rnd.randint(2, 6)
            y += rnd.choice([2, 2, 3])
    elif kind == "double":  # a long fiber and a shorter one under it, offset
        strand(0, 1, w, 1.0)
        strand(12, 2, w - 22, 0.55)
        strand(26, 0, 14, 0.45)
    elif kind == "feather":  # a few streamers of different lengths, staggered
        for i, (x, n, a) in enumerate([(0, 18, 0.9), (4, 12, 0.6), (2, 20, 0.75)]):
            strand(x, i + 1, min(n, w - x), a)
    elif kind == "fan":  # fibers spreading gently from the left
        for slope, n, a in [(-0.06, w, 0.6), (0.0, w - 4, 1.0), (0.07, w - 10, 0.7)]:
            strand(0, 3, n, a, slope)
    elif kind == "line":  # one fine fiber
        strand(0, 0, w, 0.8)
    elif kind == "dashes":  # a fiber broken in places
        x = 0
        while x < w:
            n = rnd.randint(5, 11)
            strand(x, 1 + (1 if rnd.random() < 0.3 else 0), min(n, w - x), rnd.choice([0.7, 0.9]))
            x += n + rnd.randint(1, 3)


for name, k in LOOKS.items():
    im = Image.open(f"art/stillglass/{name}.png").convert("RGBA")
    px = im.load()
    for y in range(40):
        for x in range(im.width):
            px[x, y] = (0, 0, 0, 0)
    rnd = random.Random(7)
    for box, _, lobes in CLOUDS:
        cloud(px, box, lobes, k)
    for box, _, kind in WISPS:
        wisp(px, box, kind, k, rnd)
    im.save(f"{OUT}/{name}.png")
print("CLOUDS", [[*b, s] for b, s, _ in CLOUDS])
print("WISPS", [[*b, s] for b, s, _ in WISPS])
