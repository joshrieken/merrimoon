"""Odile's outfit: the engineer's jacket (owner, 2026-12-09: picked "engineer" of four, "refine it and make it
better, more detailed"). A teal-gray canvas work jacket open over a dark tee: a turned collar lit on her right,
metal zipper teeth down both open edges with the pull hanging, yoke seams over the shoulders, a chest pocket with a
snapped flap and a pen and a screwdriver clipped in, a stitched sun patch, a star and a little fish, a crease from
the arm and a grease smudge; a ribbed neckline and a teal pendant like her earring. Lit from the upper right as her
face is. A first pass; art/src/odile48.aseprite's `body` layer is the truth after (tools/art/add_layer.lua). Writes
OUT/body.png."""
import sys
from PIL import Image

C = {
    "S": (176, 116, 110), "s": (200, 146, 124), "m": (214, 164, 136), "k": (224, 179, 148), "h": (43, 33, 64),
    "0": (26, 44, 54), "1": (42, 70, 80), "2": (62, 100, 108), "3": (90, 134, 136), "4": (138, 180, 174),
    "5": (182, 214, 204),
    "T": (36, 28, 54), "t": (54, 42, 76), "n": (78, 62, 104),
    "z": (200, 204, 210), "Z": (112, 116, 128), "X": (76, 80, 92), "R": (116, 196, 186), "W": (255, 243, 196),
    "E": (111, 216, 196), "F": (64, 150, 140),
    "G": (255, 217, 138), "g": (214, 158, 98), "r": (210, 92, 96),
    "P": (240, 160, 120), "p": (196, 110, 90), "Q": (255, 210, 170),
    "Y": (255, 217, 138), "y": (214, 158, 98), "x": (30, 36, 44),
}
im = Image.new("RGBA", (48, 48))
px = im.load()


def put(x, y, k):
    px[x, y] = (*C[k], 255)


def row(y, x0, x1, k):
    for x in range(x0, x1 + 1):
        put(x, y, k)


SPAN = {34: (11, 36), 35: (10, 37), 36: (7, 40), 37: (5, 42), 38: (5, 42), 39: (4, 43)}
for y in range(40, 48):
    SPAN[y] = (4, 43)
# The jacket: base, shaded on her right (the left of the picture), lit along her left shoulder.
for y, (a, b) in SPAN.items():
    row(y, a, b, "2")
    put(a, y, "0")
    put(a + 1, y, "1")
    put(b, y, "0")
    if y >= 37:
        row(y, a + 2, a + 3, "1")
for y, x0, x1, k in [(36, 31, 39, "4"), (37, 32, 41, "3"), (38, 33, 41, "3"), (37, 36, 40, "4")]:
    row(y, x0, x1, k)
row(36, 8, 12, "1")
# Yoke seams, a crease from her right arm, a grease smudge.
row(39, 6, 15, "1")
row(39, 32, 41, "2")
for y in range(42, 48):
    put(9 - (1 if y > 44 else 0), y, "1")
put(17, 45, "1")
put(18, 46, "1")
put(17, 46, "x")
# The neck, a ribbed neckline, the tee and its pendant.
row(30, 21, 26, "S")
put(20, 31, "h")
put(27, 31, "h")
row(31, 21, 26, "s")
for y in (32, 33):
    put(21, y, "m")
    row(y, 22, 26, "k")
put(21, 34, "n")
row(34, 22, 25, "k")
put(26, 34, "n")
row(35, 21, 26, "n")
for y in range(36, 48):
    w = 3 + (y - 36) // 4  # the jacket falls open a little wider lower down
    row(y, 24 - w, 23 + w, "T")
    row(y, 24, 23 + w, "t")
    # Zipper teeth down each open edge, alternating, and the jacket's edge beside them.
    put(24 - w - 1, y, "Z" if y % 2 else "X")  # (the teeth on the shadow side darker)
    put(23 + w + 1, y, "Z" if y % 2 else "z")
    put(24 - w - 2, y, "1")
    put(23 + w + 2, y, "4")
put(24, 36, "E")
put(23, 36, "F")
put(24, 37, "F")
# The zipper's pull, hanging on her left.
put(30, 44, "z")
put(30, 45, "Z")
# The turned collar: shaded on her right, lit on her left, its shadow on the jacket under it.
for y, x0, x1 in [(31, 18, 19), (32, 17, 20), (33, 16, 20), (34, 15, 20), (35, 15, 19), (36, 16, 18)]:
    row(y, x0, x1, "2")
    put(x0, y, "3")
row(37, 15, 19, "1")
for y, x0, x1 in [(31, 28, 29), (32, 27, 30), (33, 27, 31), (34, 27, 32), (35, 28, 32), (36, 29, 31)]:
    row(y, x0, x1, "4")
    put(x1, y, "5")
    put(x0, y, "3")
row(37, 28, 32, "2")
# The chest pocket on her left: a flap with a snap, a pen and a screwdriver clipped in.
row(40, 31, 37, "3")
row(41, 31, 37, "3")
put(37, 40, "4")
row(42, 31, 37, "1")
for y in range(43, 47):
    put(31, y, "1")
    put(37, y, "1")
    row(y, 32, 36, "2")
row(47, 31, 37, "1")
put(34, 41, "z")
put(32, 38, "G")
put(32, 39, "g")
put(35, 37, "z")
put(35, 38, "r")
put(35, 39, "r")
# A stitched sun on her right: a ring, lit at its top right.
for x, y, k in [
    (12, 41, "p"), (13, 41, "p"), (14, 41, "p"),
    (11, 42, "p"), (12, 42, "P"), (13, 42, "Q"), (14, 42, "Q"), (15, 42, "p"),
    (11, 43, "p"), (12, 43, "P"), (13, 43, "P"), (14, 43, "Q"), (15, 43, "p"),
    (11, 44, "p"), (12, 44, "P"), (13, 44, "P"), (14, 44, "P"), (15, 44, "p"),
    (12, 45, "p"), (13, 45, "p"), (14, 45, "p"),
]:
    put(x, y, k)
# A star low on her left, and a little teal fish on her right side.
for x, y, k in [(40, 44, "W"), (39, 45, "y"), (40, 45, "Y"), (41, 45, "Y"), (40, 46, "y")]:  # lit top right
    put(x, y, k)
for x, y, k in [(6, 46, "F"), (7, 45, "E"), (7, 46, "E"), (8, 46, "E"), (7, 47, "F"), (5, 45, "F"), (5, 47, "F")]:
    put(x, y, k)
# The teal screen behind her right shoulder edges it (the picture's right; owner, 2026-12-09: the light consistent).
for y in range(36, 43):
    put(SPAN[y][1], y, "R")
im.save(f"{sys.argv[1]}/body.png")
