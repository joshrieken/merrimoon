"""The shuttle's thrusters (owner, 2026-12-09): the back thruster's glow out of each body look into its own layer
(`shuttle_flame[_look]`, so it can idle dull and come back at lift-off), and two small landing thrusters under the
belly, drawn in the look's own hull colors. The flame is whatever lies left of the hull's dark outline on each row.
Writes into OUT (then tools/art/add_layer.lua into art/src/opening_shuttle.aseprite for the plain look; the other
looks are PNGs beside it, as they were)."""
import sys
from PIL import Image

OUT = sys.argv[1]
# The nozzles' middles (art columns), even about the belly between the skid posts.
NOZZLES = [40, 65]  # (spaced out from 44 and 61, owner 2026-12-10)


def dark(c):
    return c[3] == 255 and sum(c[:3]) < 200


for look in ["", "_dawn", "_heron", "_lantern", "_minnow", "_reef"]:
    im = Image.open(f"art/opening/shuttle_body{look}.png").convert("RGBA")
    px = im.load()
    W, H = im.size
    flame = Image.new("RGBA", im.size)
    fp = flame.load()
    for y in range(H):
        edge = next((x for x in range(20) if dark(px[x, y])), None)
        if edge is None:
            continue
        for x in range(edge):
            if px[x, y][3]:
                fp[x, y] = px[x, y]
                px[x, y] = (0, 0, 0, 0)
    # A nozzle under the belly's bottom outline: a lit metal row, then the dark bell mouth, outlined.
    for cx in NOZZLES:
        # (The skid rail is lower down; the bottom outline is the first dark pixel with empty space under it.)
        yb = next(y for y in range(40, H - 1) if dark(px[cx, y]) and not px[cx, y + 1][3])
        edge_c = px[cx, yb]
        metal = px[cx, yb - 2]
        for dx in range(-2, 3):
            side = abs(dx) == 2
            px[cx + dx, yb + 1] = edge_c if side else metal
            px[cx + dx, yb + 2] = edge_c
        print(look or "plain", "nozzle", cx, "under row", yb)
    name = f"shuttle_body{look}"
    im.save(f"{OUT}/{name}.png")
    flame.save(f"{OUT}/shuttle_flame{look}.png")
