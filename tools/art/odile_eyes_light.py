"""Odile's catchlights moved to where the light is (owner, 2026-12-09: "make sure our lighting direction stays
consistent"): the key light is at her upper right, so each eye's glint sits at the top right of its iris, not the
top left. Every eye layer with a glint (white beside an iris pixel to its right) swaps the two. Writes OUT/e_*.png
for the layers it changes; art/src/odile48.aseprite is the truth after (tools/art/add_layer.lua)."""
import glob
import os
import sys
from PIL import Image

WHITE = (255, 255, 255)
IRIS = {(34, 24, 56), (50, 34, 88), (98, 70, 154)}
for f in sorted(glob.glob("art/odile48/e_*.png")):
    im = Image.open(f).convert("RGBA")
    px = im.load()
    moved = False
    for y in range(48):
        for x in range(47):
            if px[x, y][3] and px[x, y][:3] == WHITE and px[x + 1, y][3] and px[x + 1, y][:3] in IRIS:
                px[x, y], px[x + 1, y] = px[x + 1, y], px[x, y]
                moved = True
    if moved:
        im.save(os.path.join(sys.argv[1], os.path.basename(f)))
        print(os.path.basename(f))
