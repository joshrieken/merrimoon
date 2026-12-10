"""The big ark's hull detail (owner, 2026-12-09: check what to add or take away). Its windows were specks of mixed
shapes at odd spacing: now one row of 2x1 windows along the hull's upper band, even and mirrored side to side, most
lit; and single specks of grime alone on the lower hull are gone (the clusters stay, as weathering). Done on the
space look, then carried into the day and night looks by their own colors for the same pixels. Reads and writes the
looks in DIR (then tools/art/add_layer.lua into art/src/opening_ark.aseprite)."""
from collections import Counter
import sys
from PIL import Image

DIR = sys.argv[1]
HULL = (53, 58, 116)
LIT = (255, 224, 138)
DARK = (29, 32, 64)
NAME = range(62, 118)
OLD_WINDOWS = [LIT, DARK, (14, 16, 41), (44, 47, 82)]
GRIME = [(201, 192, 162), (91, 84, 70), (56, 82, 95), (51, 52, 93), (37, 36, 63)]
LIT_PATTERN = [1, 1, 0, 1, 1, 1, 0, 1]

space = Image.open(f"{DIR}/ark_big_space.png").convert("RGBA")
old = space.copy()
px = space.load()
W, H = space.size
for y in range(36, 46):
    for x in range(8, 172):
        if x not in NAME and px[x, y][3] == 255 and px[x, y][:3] in OLD_WINDOWS:
            px[x, y] = (*HULL, 255)
for i, x in enumerate(range(20, 60, 6)):
    for a, lit in ((x, LIT_PATTERN[i % 8]), (178 - x, LIT_PATTERN[(i + 3) % 8])):
        room = all(px[a + d, 42][:3] in (HULL, (43, 47, 97), (70, 76, 130)) for d in (0, 1))
        inside = all(px[a + d, 41][3] == 255 and px[a + d, 43][3] == 255 for d in (0, 1))
        if room and inside:
            for d in (0, 1):
                px[a + d, 42] = (*(LIT if lit else DARK), 255)
before = space.copy().load()
for y in range(50, 62):
    for x in range(1, W - 1):
        c = before[x, y]
        if c[3] == 255 and c[:3] in GRIME:
            near = [before[x + dx, y + dy][:3] for dx in (-1, 0, 1) for dy in (-1, 0, 1) if dx or dy]
            if not any(n in GRIME for n in near):
                around = [before[x + dx, y + dy] for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))]
                around = [a for a in around if a[3] == 255]
                px[x, y] = Counter(around).most_common(1)[0][0]
space.save(f"{DIR}/ark_big_space.png")
op = old.load()
changed = [(x, y) for y in range(H) for x in range(W) if px[x, y] != op[x, y]]
print("space", len(changed), "pixels")
for look in ("day", "night"):
    im = Image.open(f"{DIR}/ark_big_{look}.png").convert("RGBA")
    lp = im.load()
    # Each space color's counterpart in this look: what the same pixels are, most often.
    pairs = {}
    for y in range(H):
        for x in range(W):
            if op[x, y][3]:
                pairs.setdefault(op[x, y], Counter())[lp[x, y]] += 1
    for x, y in changed:
        lp[x, y] = pairs[px[x, y]].most_common(1)[0][0]
    im.save(f"{DIR}/ark_big_{look}.png")
    print(look, "carried")
