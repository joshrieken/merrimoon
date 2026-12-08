"""Contact sheets for tools/shapes.sh: for each screen, every device's frame side by side at one height."""
import os
import sys

from PIL import Image, ImageDraw

out = sys.argv[1]
devices = sorted(d for d in os.listdir(out) if os.path.isdir(os.path.join(out, d)) and d != "sheets")
frames = sorted({f for d in devices for f in os.listdir(os.path.join(out, d)) if f.endswith(".png")})
os.makedirs(os.path.join(out, "sheets"), exist_ok=True)
H = 480
for f in frames:
    tiles = []
    for d in devices:
        p = os.path.join(out, d, f)
        if os.path.exists(p):
            im = Image.open(p).convert("RGB")
            im = im.resize((max(1, im.width * H // im.height), H), Image.NEAREST)
            tiles.append((d, im))
    if not tiles:
        continue
    sheet = Image.new("RGB", (sum(t.width + 8 for _, t in tiles), H + 16), (40, 40, 48))
    draw = ImageDraw.Draw(sheet)
    x = 0
    for d, t in tiles:
        sheet.paste(t, (x, 16))
        draw.text((x + 2, 2), d, fill=(230, 230, 230))
        x += t.width + 8
    sheet.save(os.path.join(out, "sheets", f))
