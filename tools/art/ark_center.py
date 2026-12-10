"""The big ark's name and bay light centered on its hull (owner, 2026-12-10). The hull's middle is x 90.5 (171 px
wide), so whatever sits on it must be an odd width: the name's N drawn five wide like its M (39 px in all), the bay
light one column wider (13). Usage: python3 -I tools/art/ark_center.py in.png out.png [...]"""
import sys

from PIL import Image

NAME = [
    "#...#.###.##..##..#.#...#.###.###.#...#",
    "##.##.#...#.#.#.#.#.##.##.#.#.#.#.##..#",
    "#.#.#.##..##..##..#.#.#.#.#.#.#.#.#.#.#",
    "#...#.#...#.#.#.#.#.#...#.#.#.#.#.#..##",
    "#...#.###.#.#.#.#.#.#...#.###.###.#...#",
]
MID = 90.5

for src, out in zip(sys.argv[1::2], sys.argv[2::2]):
    im = Image.open(src).convert("RGBA")
    px = im.load()
    ink = px[72, 40]
    # The old name off: each of its pixels takes the hull's color beside it in that row.
    for y in range(40, 45):
        last = px[70, y]
        for x in range(70, 112):
            if px[x, y] == ink:
                px[x, y] = last
            else:
                last = px[x, y]
    x0 = int(MID - len(NAME[0]) / 2)
    for r, row in enumerate(NAME):
        for i, ch in enumerate(row):
            if ch == "#":
                px[x0 + i, 40 + r] = ink
    # The bay light a column wider on the right: its right frame out a pixel, the lamp under it.
    for y in range(64, 71):
        px[96, y] = px[95, y]
        px[95, y] = px[94, y]
    im.save(out)
