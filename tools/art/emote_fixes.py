"""Two of Odile's emotes redrawn (owner, 2026-12-09: "lol wtf is this"): the saxophone, which never read as one,
replaced by a music note, and the ringed planet, round, banded, lit from the upper right, its ring tilted and
whole (behind the planet at the top, in front of it at the bottom). A first pass; art/src/emotes.aseprite is the
truth after (tools/art/add_layer.lua). Writes OUT/1f3b5-note.png and OUT/1fa90-planet.png."""
import math
import sys
from PIL import Image

OUT = sys.argv[1]
INK = (27, 22, 48)

# The music note that replaced the saxophone (owner, 2026-12-09: "let's pivot to a music note"): an eighth note in the
# icon's teal, lit from the upper right (the stem's right side, the flag, a glint on the head), the outline round it.
NOTE = [
    "..................",
    "..................",
    ".........cddd.....",
    ".........cdddd....",
    ".........cd.ddd...",
    ".........cd..ddd..",
    ".........cd...dd..",
    ".........cd...dd..",
    ".........cd..dd...",
    ".........cd..d....",
    ".........cd.......",
    "......ccccd.......",
    "....cccccddc......",
    "...ecccccccc......",
    "...eccccccc.......",
    "....eeeeee........",
    "..................",
    "..................",
]
C = {"c": (111, 216, 196), "d": (190, 245, 232), "e": (64, 150, 140)}
im = Image.new("RGBA", (18, 18))
for y, row in enumerate(NOTE):
    assert len(row) == 18, (y, len(row))
    for x, ch in enumerate(row):
        if ch != ".":
            im.putpixel((x, y), (*C[ch], 255))
out = im.copy()
for y in range(18):
    for x in range(18):
        if not im.getpixel((x, y))[3] and any(
            0 <= x + a < 18 and 0 <= y + b < 18 and im.getpixel((x + a, y + b))[3]
            for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))
        ):
            out.putpixel((x, y), (*INK, 255))
out.save(f"{OUT}/1f3b5-note.png")


# The planet: a disc of radius 5 at (8.5, 8.5), lit from the upper right, a pink band across it; a ring tilted up
# to the right, its back half hidden by the disc, its front half over it.
VIO, SHADE, LIGHT, BAND, BAND_SH = (150, 110, 210), (112, 80, 172), (192, 162, 236), (240, 138, 160), (200, 104, 132)
RING, RING_SH = (255, 214, 110), (214, 160, 64)
cx, cy, r = 8.5, 8.5, 5.2
px = {}
for y in range(18):
    for x in range(18):
        dx, dy = x + 0.5 - cx, y + 0.5 - cy
        if dx * dx + dy * dy <= r * r:
            lit = (dx * 0.6 - dy * 0.8) / r  # toward the upper right
            band = abs((y + 0.5 - cy) + (x + 0.5 - cx) * 0.27 + 0.6) < 1.0
            c = (BAND if lit > -0.35 else BAND_SH) if band else (LIGHT if lit > 0.45 else (VIO if lit > -0.4 else SHADE))
            px[(x, y)] = c
disc = set(px)
tilt = math.radians(-18)
ring = {}
for i in range(720):
    t = math.tau * i / 720
    ex, ey = 8.6 * math.cos(t), 2.1 * math.sin(t)
    x = cx + ex * math.cos(tilt) - ey * math.sin(tilt)
    y = cy + ex * math.sin(tilt) + ey * math.cos(tilt)
    p = (int(math.floor(x)), int(math.floor(y)))
    front = math.sin(t) > 0
    if 0 <= p[0] < 18 and 0 <= p[1] < 18:
        if front or p not in disc:
            ring[p] = RING if (front and math.cos(t) > -0.6) else RING_SH
px.update(ring)
im = Image.new("RGBA", (18, 18))
for p, c in px.items():
    im.putpixel(p, (*c, 255))
# The outline round the whole.
out = im.copy()
for y in range(18):
    for x in range(18):
        if im.getpixel((x, y))[3]:
            continue
        if any(0 <= x + a < 18 and 0 <= y + b < 18 and im.getpixel((x + a, y + b))[3] for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))):
            out.putpixel((x, y), (*INK, 255))
# The ring's shadow on the disc, just under its front.
for (x, y), c in ring.items():
    if (x, y + 1) in disc and (x, y + 1) not in ring:
        out.putpixel((x, y + 1), (*SHADE, 255))
out.save(f"{OUT}/1fa90-planet.png")
