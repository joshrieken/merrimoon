"""Thin high cirrus over the lake (owner, 2026-12-09: thinner clouds higher up), after the prototype's dusk cirrus
(scene.ex @cirrus: a long line, a shorter one under it, a short one over it). Adds them to the top rows of the
clouds and clouds_day layer PNGs (written to OUT, for tools/art/add_layer.lua to put into stillglass.aseprite).
Their places must match Main.WISPS: [x, y (the top row), w, 3]."""
import sys
from PIL import Image

WISPS = [(8, 2, 40), (98, 1, 52), (198, 4, 36), (284, 2, 30)]
LOOKS = {
    "clouds": [(60, 54, 112, 150), (48, 44, 96, 120)],
    "clouds_day": [(255, 244, 252, 165), (246, 214, 234, 140)],
}
out = sys.argv[1]
for name, (main, under) in LOOKS.items():
    im = Image.open(f"art/stillglass/{name}.png").convert("RGBA")
    px = im.load()
    for x0, top, w in WISPS:
        y = top + 1
        for x in range(x0, x0 + w):
            edge = min(x - x0, x0 + w - 1 - x)
            c = main if edge >= 3 else (*main[:3], main[3] // 2)
            px[x, y] = c
        for x in range(x0 + w // 5, x0 + w // 5 + w * 3 // 5):
            px[x, y + 1] = under
        for x in range(x0 + w // 3, x0 + w // 3 + w // 4):
            px[x, y - 1] = under
    im.save(f"{out}/{name}.png")
