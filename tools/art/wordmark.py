"""The Moonpager's wordmark for its top bar (owner, 2026-12-09: the name "heavily stylized"; picked D of five): a
dark pill with a crescent moon and MOONPAGER in light capitals. A first pass; art/src/device_wordmark.aseprite
is the truth after (tools/art/add_layer.lua). Writes OUT/wordmark.png."""
import sys
from PIL import Image

DEEP = (22, 19, 46)
LIGHT = (236, 255, 248)
G = {
    "M": ["#...#", "##.##", "#.#.#", "#.#.#", "#...#", "#...#", "#...#"],
    "O": [".###.", "#...#", "#...#", "#...#", "#...#", "#...#", ".###."],
    "N": ["#...#", "##..#", "#.#.#", "#.#.#", "#..##", "#...#", "#...#"],
    "P": ["####.", "#...#", "#...#", "####.", "#....", "#....", "#...."],
    "A": [".###.", "#...#", "#...#", "#####", "#...#", "#...#", "#...#"],
    "G": [".###.", "#...#", "#....", "#.###", "#...#", "#...#", ".###."],
    "E": ["#####", "#....", "#....", "####.", "#....", "#....", "#####"],
    "R": ["####.", "#...#", "#...#", "####.", "#.#..", "#..#.", "#...#"],
}
MOON = ["..##.", ".##..", "##...", "##...", "##...", ".##..", "..##."]
W, H = 69, 9
im = Image.new("RGBA", (W, H))
px = im.load()
for y in range(H):
    for x in range(W):
        if (y in (0, H - 1)) and (x in (0, W - 1)):
            continue
        px[x, y] = (*DEEP, 255)


def stamp(x, y, shape):
    for r, row in enumerate(shape):
        for c, ch in enumerate(row):
            if ch == "#":
                px[x + c, y + r] = (*LIGHT, 255)


stamp(3, 1, MOON)
x = 11
for letter in "MOONPAGER":
    stamp(x, 1, G[letter])
    x += 6
im.save(f"{sys.argv[1]}/wordmark.png")
