"""The big ark's rim, all the way round (owner, 2026-12-09: "not missing a single pixel"). Its light outline had
gaps: dome glass touching the sky at the steps' corners, hull showing through along its top and its underside. Every
pixel on the silhouette's edge (a see-through neighbor beside it, up, down or sideways) takes the rim's color, but
for the flag and its pole, the vines, the thrusters' nozzles and lights, and the bay's light. Reads and writes the
three looks in DIR (then tools/art/add_layer.lua into art/src/opening_ark.aseprite)."""
import sys
from PIL import Image

DIR = sys.argv[1]
RIM = {"space": (214, 224, 255), "day": (237, 242, 255), "night": (215, 225, 255)}


def kept(x, y, c):
    r, g, b = c[:3]
    if 88 <= x <= 102 and y <= 13:  # the flag and its pole
        return True
    if g > r + 25 and g > b + 10:  # the vines
        return True
    if y >= 59 and (b > 200 or r > 200):  # the nozzles' lit mouths, the bay's light
        return True
    return False


def fixed_block(px, block, look, solid):
    x0 = min(x for x, _ in block)
    x1 = max(x for x, _ in block)
    y0 = min(y for _, y in block)
    y1 = max(y for _, y in block)
    if px[x0 - 1, y1][3] and px[x0 - 1, y1][:3] == RIM[look]:
        return True  # (framed already)
    c = px[x0 + 1, y0 + 1]
    lit = tuple(round(v + (255 - v) * 0.45) for v in c[:3])
    for x in range(x0, x1 + 1):
        px[x, y0] = (*lit, solid)
        px[x, y1 + 1] = (*RIM[look], solid)
    # (Up to the hull: it hung a pixel under it.)
    if not px[x0, y0 - 1][3]:
        y0 -= 1
        for x in range(x0, x1 + 1):
            px[x, y0] = (*lit, solid)
    for y in range(y0, y1 + 1):
        px[x0 - 1, y] = (*RIM[look], solid)
        px[x1 + 1, y] = (*RIM[look], solid)
    print(look, "bay light framed", (x0, y0, x1, y1))
    return True


for look in RIM:
    im = Image.open(f"{DIR}/ark_big_{look}.png").convert("RGBA")
    px = im.load()
    W, H = im.size
    solid = 153 if look == "night" else 255
    src = im.copy().load()
    fixed = []
    for y in range(H):
        for x in range(W):
            c = src[x, y]
            if c[3] < solid or c[:3] == RIM[look] or kept(x, y, c):
                continue
            if any(
                not (0 <= x + dx < W and 0 <= y + dy < H) or src[x + dx, y + dy][3] == 0
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))
            ):
                px[x, y] = (*RIM[look], solid)
                fixed.append((x, y))
    # The bay's light under the middle (a flat block): framed in the rim on its sides and bottom, its top row lit.
    block = [(x, y) for y in range(59, H) for x in range(W) if px[x, y][3] >= solid and px[x, y][0] > 230 and px[x, y][2] < 190]
    if block and not fixed_block(px, block, look, solid):
        pass
    im.save(f"{DIR}/ark_big_{look}.png")
    print(look, len(fixed), fixed[:40])
