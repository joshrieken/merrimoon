# Writes the big ark's day look as a first pass (owner, 2026-12-09: the big ark from the opening stays on the lake,
# crisp, instead of the small blurry one): its space look lifted the way the small lake ark's day art is (darks
# about +50, a little more blue), as a layer for art/src/opening_ark.aseprite (tools/art/add_layer.lua). Repaint
# there; export with tools/export_art.sh opening_ark.
#   python3 -I tools/art/ark_day.py OUT.png
import sys

from PIL import Image

src = Image.open("art/opening/ark_big_space.png").convert("RGBA")
out = Image.new("RGBA", src.size, (0, 0, 0, 0))
for y in range(src.height):
    for x in range(src.width):
        r, g, b, a = src.getpixel((x, y))
        if a:
            out.putpixel((x, y), (min(255, round(r * 0.85 + 55)), min(255, round(g * 0.85 + 52)),
                                  min(255, round(b * 0.85 + 75)), a))
out.save(sys.argv[1])
