"""The big ark's glass and outline (owner, 2026-12-09: weird pixels at the top left of the dome). The rendered art
had glints of translucent white with no glass under them (holes that showed the sky through the domes) and an
outline a little short of solid. Each glint is put over the glass beside it and made as solid as the look is; the
outline is made as solid as the look. The night look is the whole ark at 60%, so "solid" there is its alpha.
Also outlines the domes' flat tops, pairs the left running light with a green one on the right. Writes fixed PNGs to OUT for tools/art/add_layer.lua (art/src/opening_ark.aseprite is the truth after)."""
import sys
from PIL import Image

OUT = sys.argv[1]
for look in ["space", "night", "day"]:
    im = Image.open(f"art/opening/ark_big_{look}.png").convert("RGBA")
    px = im.load()
    W, H = im.size
    # How solid this look is: its most common alpha among the drawn pixels.
    alphas = {}
    for y in range(H):
        for x in range(W):
            a = px[x, y][3]
            if a:
                alphas[a] = alphas.get(a, 0) + 1
    solid = max(alphas, key=alphas.get)
    src = im.copy()
    sp = src.load()
    fixed = 0
    for y in range(H):
        for x in range(W):
            r, g, b, a = sp[x, y]
            if not a or a >= solid:
                continue
            # The thrusters' dithered glow (below the hull) stays see-through.
            if y > 60:
                continue
            if (r, g, b) == (255, 255, 255) or min(r, g, b) > 190:
                # A glint or the outline: over the solid glass beside it if there is some, solid either way.
                base = None
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (-1, 1), (1, -1), (-1, -1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < W and 0 <= ny < H:
                        c = sp[nx, ny]
                        if c[3] >= solid and min(c[:3]) < 190:
                            base = c
                            break
                k = a / solid
                if base and (r, g, b) == (255, 255, 255):
                    px[x, y] = (
                        round(base[0] + (255 - base[0]) * k),
                        round(base[1] + (255 - base[1]) * k),
                        round(base[2] + (255 - base[2]) * k),
                        solid,
                    )
                else:
                    px[x, y] = (r, g, b, solid)
                fixed += 1
    # The red running light at the hull's left tip gets its green one at the right tip (owner, 2026-12-09:
    # alone it read as a stray pixel).
    green = (118, 232, 160) if look != "day" else (150, 245, 185)
    for y in (49, 50):
        px[174, y] = (*green, solid)
    # The domes' flat tops had no outline (owner, 2026-12-09): glass straight against the sky. A run of 3 or more
    # glass pixels with nothing above gets the outline's color above it (the corners of the steps already have it).
    rim = (214, 224, 255) if look != "day" else (237, 242, 255)
    for y in range(1, 45):
        run = [x for x in range(W) if px[x, y][3] and px[x, y][1] > 200 and px[x, y][0] < 160 and not px[x, y - 1][3]]
        for x in run:
            if sum(1 for d in (-2, -1, 1, 2) if x + d in run) >= 2:
                px[x, y - 1] = (*rim, solid)
    im.save(f"{OUT}/ark_big_{look}.png")
    print(look, "solid", solid, "fixed", fixed)
