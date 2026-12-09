# Draws Odile's emotes (and her caller photo props) as a first pass: 18x18 pixel art in the game's own pixels
# (owner, 2026-12-08: the emotes were 9 px icons blown up and read as mush), one PNG per emote named
# "<hex>-<word>" (the emoji's code points without FE0F), each with a 1 px dark outline added round its shapes and a
# lit side. The Aseprite source art/src/emotes.aseprite is made from these once (tools/art/emotes_to_aseprite.lua)
# and is the truth after that: repaint there, export with tools/export_art.sh emotes.
#   python3 -I tools/art/emotes.py OUT_DIR
import os
import sys

from PIL import Image, ImageDraw

S = 18
OUT = (27, 22, 48, 255)
C = {
    "white": (240, 236, 248), "cream": (250, 236, 200), "gold": (255, 214, 110), "gold_d": (214, 160, 64),
    "teal": (111, 216, 196), "teal_d": (60, 150, 150), "blue": (110, 150, 230), "blue_d": (70, 100, 180),
    "pink": (240, 138, 160), "red": (220, 80, 90), "red_d": (160, 50, 70), "brown": (150, 100, 60),
    "brown_l": (200, 146, 92), "gray": (160, 160, 180), "gray_d": (104, 104, 128), "purple": (150, 110, 210),
    "purple_d": (100, 70, 160), "green": (110, 190, 110), "green_d": (60, 130, 80), "skin": (240, 196, 150),
    "skin_d": (200, 150, 110), "navy": (40, 44, 96), "yellow": (250, 220, 90), "orange": (240, 150, 70),
    "dark": (60, 50, 80),
}


def col(n, a=255):
    return C[n] + (a,)


class Icon:
    def __init__(self):
        self.im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
        self.d = ImageDraw.Draw(self.im)

    def px(self, x, y, n):
        if 0 <= x < S and 0 <= y < S:
            self.im.putpixel((x, y), col(n))

    def rect(self, x0, y0, x1, y1, n):
        self.d.rectangle([x0, y0, x1, y1], fill=col(n))

    def ell(self, x0, y0, x1, y1, n):
        self.d.ellipse([x0, y0, x1, y1], fill=col(n))

    def poly(self, pts, n):
        self.d.polygon(pts, fill=col(n))

    def line(self, pts, n, w=1):
        self.d.line(pts, fill=col(n), width=w)

    def clear(self, x, y):
        self.im.putpixel((x, y), (0, 0, 0, 0))

    def outlined(self):
        # A 1 px dark outline round every shape (4-neighbors of a filled pixel that are empty).
        src = self.im.copy()
        for y in range(S):
            for x in range(S):
                if src.getpixel((x, y))[3]:
                    continue
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < S and 0 <= ny < S and src.getpixel((nx, ny))[3] and src.getpixel((nx, ny)) != OUT:
                        self.im.putpixel((x, y), OUT)
                        break
        return self.im


def fish(i, body="blue", dark="blue_d", belly="white", stripes=None):
    i.poly([(12, 9), (16, 4), (16, 14)], dark)
    i.ell(2, 4, 13, 14, body)
    i.ell(4, 10, 11, 13, belly)
    i.poly([(6, 4), (10, 2), (10, 5)], dark)
    if stripes:
        for x in (6, 9):
            i.rect(x, 5, x, 13, stripes)
    i.px(5, 8, "white")
    i.px(5, 8, "dark")
    i.px(4, 7, "white")


def face(i, base="yellow"):
    i.ell(2, 2, 15, 15, base)
    i.ell(4, 3, 9, 6, "cream")


DRAW = {}


def emote(code, word):
    def wrap(f):
        DRAW["%s-%s" % (code, word)] = f
        return f
    return wrap


@emote("1f41f", "fish")
def _(i):
    fish(i)


@emote("1f420", "tropicalfish")
def _(i):
    fish(i, "yellow", "orange", "cream", "blue_d")


@emote("1fa90", "planet")
def _(i):
    i.line([(1, 11), (16, 6)], "gold_d", 2)
    i.ell(4, 4, 13, 13, "purple")
    i.ell(5, 5, 9, 8, "pink")
    i.line([(1, 11), (5, 10)], "gold", 2)
    i.line([(12, 7), (16, 6)], "gold", 2)
    i.line([(5, 11), (12, 9)], "gold", 1)


@emote("1f9f0", "toolbox")
def _(i):
    i.rect(6, 2, 11, 3, "gray_d")
    i.rect(6, 4, 6, 6, "gray_d")
    i.rect(11, 4, 11, 6, "gray_d")
    i.rect(2, 6, 15, 15, "red")
    i.rect(2, 6, 15, 7, "red_d")
    i.rect(2, 10, 15, 10, "red_d")
    i.rect(8, 9, 9, 11, "gold")


@emote("1f52d", "telescope")
def _(i):
    i.line([(9, 10), (5, 16)], "brown", 1)
    i.line([(9, 10), (13, 16)], "brown", 1)
    i.line([(2, 12), (13, 4)], "blue", 4)
    i.line([(12, 4), (15, 2)], "blue_d", 3)
    i.line([(3, 11), (12, 5)], "white", 1)
    i.rect(1, 12, 2, 13, "gray_d")


@emote("1f319", "moon")
def _(i):
    i.ell(2, 2, 15, 15, "gold")
    i.ell(6, 0, 18, 12, "gold")
    m = Image.new("L", (S, S), 0)
    ImageDraw.Draw(m).ellipse([6, 0, 19, 12], fill=255)
    for y in range(S):
        for x in range(S):
            if m.getpixel((x, y)):
                i.clear(x, y)
    i.px(5, 7, "cream")
    i.px(5, 8, "cream")
    i.px(6, 12, "gold_d")


@emote("1f4df", "pager")
def _(i):
    i.rect(12, 1, 13, 4, "gray_d")
    i.rect(3, 4, 14, 15, "purple")
    i.rect(5, 6, 12, 10, "teal")
    i.rect(5, 6, 12, 6, "teal_d")
    for x in (5, 8, 11):
        i.rect(x, 12, x + 1, 13, "purple_d")


@emote("1f389", "party")
def _(i):
    i.poly([(2, 16), (6, 5), (13, 12)], "gold")
    i.line([(4, 12), (8, 14)], "red", 1)
    i.line([(5, 9), (10, 12)], "blue", 1)
    for x, y, n in ((9, 3, "pink"), (13, 4, "teal"), (15, 8, "gold"), (11, 7, "red"), (14, 1, "blue"), (8, 1, "green")):
        i.px(x, y, n)


@emote("1f5fa", "map")
def _(i):
    i.poly([(1, 4), (6, 2), (11, 4), (16, 2), (16, 14), (11, 16), (6, 14), (1, 16)], "cream")
    i.poly([(6, 2), (11, 4), (11, 16), (6, 14)], "brown_l")
    i.rect(2, 7, 4, 9, "green")
    i.rect(12, 9, 14, 11, "blue")
    i.px(8, 8, "red")
    i.px(9, 9, "red")
    i.px(9, 7, "red")
    i.px(8, 10, "red")


@emote("1f36a", "cookie")
def _(i):
    i.ell(2, 2, 15, 15, "brown_l")
    i.ell(3, 3, 8, 7, "cream")
    for x, y in ((6, 9), (10, 5), (11, 11), (7, 13), (13, 8)):
        i.rect(x, y, x + 1, y, "brown")


@emote("1f4a1", "idea")
def _(i):
    i.ell(4, 1, 13, 10, "gold")
    i.rect(6, 10, 11, 11, "gold")
    i.rect(6, 12, 11, 14, "gray")
    i.rect(6, 13, 11, 13, "gray_d")
    i.rect(8, 15, 9, 15, "gray_d")
    i.ell(5, 2, 8, 5, "cream")


@emote("1f3a3", "fishingrod")
def _(i):
    i.line([(2, 15), (14, 2)], "brown", 2)
    i.line([(14, 2), (14, 10)], "white", 1)
    i.rect(13, 11, 15, 12, "red")
    i.rect(3, 12, 5, 13, "gray_d")


@emote("1f3ee", "lantern")
def _(i):
    i.rect(8, 0, 9, 1, "gold_d")
    i.ell(3, 3, 14, 14, "red")
    i.rect(5, 2, 12, 3, "gold_d")
    i.rect(5, 14, 12, 15, "gold_d")
    for x in (6, 11):
        i.rect(x, 5, x, 12, "red_d")
    i.ell(7, 6, 10, 11, "orange")


@emote("1f3de", "landscape")
def _(i):
    i.rect(1, 2, 16, 15, "blue")
    i.poly([(1, 11), (6, 4), (11, 11)], "gray")
    i.poly([(7, 11), (12, 5), (16, 11)], "gray_d")
    i.poly([(5, 6), (6, 4), (7, 6)], "white")
    i.rect(1, 11, 16, 12, "green")
    i.rect(1, 13, 16, 15, "teal")
    i.rect(13, 3, 14, 4, "gold")


@emote("1f441", "eye")
def _(i):
    i.ell(1, 4, 16, 13, "white")
    i.ell(5, 4, 12, 13, "teal")
    i.ell(7, 6, 10, 11, "navy")
    i.px(7, 6, "white")


@emote("1f44b", "wave")
def _(i):
    i.rect(5, 8, 12, 15, "skin")
    for x, top in ((5, 3), (7, 2), (9, 2), (11, 3)):
        i.rect(x, top, x + 1, 9, "skin")
    i.poly([(12, 9), (15, 6), (16, 7), (13, 12)], "skin")
    for x in (6, 8, 10):
        i.rect(x + 1, 4, x + 1, 8, "skin_d")
    i.line([(1, 3), (2, 6)], "gray", 1)
    i.line([(15, 1), (16, 3)], "gray", 1)


@emote("1f30c", "galaxy")
def _(i):
    i.rect(1, 1, 16, 16, "navy")
    i.line([(1, 14), (16, 3)], "purple", 3)
    i.line([(2, 13), (15, 4)], "pink", 1)
    for x, y in ((3, 3), (12, 12), (14, 8), (6, 7), (9, 14), (4, 10)):
        i.px(x, y, "white")


@emote("1f3b7", "sax")
def _(i):
    i.line([(5, 1), (9, 4)], "gray_d", 1)
    i.line([(9, 4), (9, 12)], "gold", 3)
    i.ell(5, 10, 13, 16, "gold")
    i.ell(10, 9, 16, 14, "gold")
    i.ell(11, 10, 15, 13, "gold_d")
    for y in (6, 8, 10):
        i.px(8, y, "cream")


@emote("1f308", "rainbow")
def _(i):
    for r, n in ((8, "red"), (7, "orange"), (6, "yellow"), (5, "green"), (4, "blue"), (3, "purple")):
        i.d.pieslice([9 - r, 13 - r, 8 + r, 12 + r], 180, 360, fill=col(n))
    i.d.pieslice([6, 10, 11, 15], 180, 360, fill=(0, 0, 0, 0))
    i.ell(0, 11, 5, 15, "white")
    i.ell(12, 11, 17, 15, "white")


@emote("1f35e", "bread")
def _(i):
    i.ell(1, 3, 16, 10, "brown")
    i.rect(2, 7, 15, 14, "brown")
    i.ell(3, 5, 14, 11, "cream")
    i.rect(4, 8, 13, 13, "cream")
    i.rect(3, 4, 7, 4, "brown_l")


@emote("1f4f1", "phone")
def _(i):
    i.rect(4, 1, 13, 16, "dark")
    i.rect(5, 3, 12, 13, "blue")
    i.rect(5, 3, 12, 4, "blue_d")
    i.rect(8, 15, 9, 15, "gray")


@emote("23f2", "timer")
def _(i):
    i.rect(7, 0, 10, 1, "gold_d")
    i.ell(2, 2, 15, 16, "gold")
    i.ell(4, 4, 13, 14, "white")
    i.line([(8, 9), (8, 6)], "dark", 1)
    i.line([(8, 9), (11, 10)], "dark", 1)


@emote("1f30a", "tide")
def _(i):
    # A breaking wave: the water rising left to right and curling over, its white crest, foam below.
    i.poly([(1, 16), (1, 11), (5, 6), (10, 3), (14, 3), (16, 6), (13, 6), (11, 8), (12, 11), (16, 12), (16, 16)], "blue")
    i.poly([(10, 3), (14, 3), (16, 6), (13, 6), (11, 8)], "white")
    i.line([(5, 7), (9, 4)], "white", 1)
    i.poly([(1, 13), (6, 10), (11, 12), (16, 12), (16, 16), (1, 16)], "blue_d")
    for x in (3, 8, 13):
        i.px(x, 14, "white")


@emote("1f372", "stew")
def _(i):
    for x in (5, 9, 13):
        i.line([(x, 1), (x - 1, 3), (x, 5)], "gray", 1)
    i.rect(1, 7, 16, 8, "gray_d")
    i.ell(2, 6, 15, 16, "gray")
    i.ell(3, 7, 14, 10, "brown")
    i.px(6, 8, "orange")
    i.px(10, 9, "green")


@emote("1f92b", "shush")
def _(i):
    face(i)
    i.rect(5, 7, 6, 8, "dark")
    i.rect(11, 7, 12, 8, "dark")
    i.rect(7, 12, 10, 12, "red_d")
    i.rect(8, 10, 9, 15, "skin")
    i.rect(8, 10, 9, 10, "skin_d")


@emote("1f5c4", "cabinet")
def _(i):
    i.rect(3, 1, 14, 16, "gray")
    for y in (5, 10):
        i.rect(3, y, 14, y, "gray_d")
    for y in (3, 7, 12):
        i.rect(7, y, 10, y, "dark")


@emote("270f", "pencil")
def _(i):
    i.line([(4, 13), (13, 4)], "yellow", 4)
    i.line([(13, 4), (15, 2)], "pink", 4)
    i.poly([(1, 16), (3, 11), (6, 14)], "cream")
    i.px(1, 16, "dark")
    i.px(2, 15, "dark")


@emote("1fae7", "bubbles")
def _(i):
    for x0, y0, r in ((2, 7, 4), (10, 2, 3), (11, 11, 2), (6, 1, 1)):
        i.d.ellipse([x0, y0, x0 + r * 2, y0 + r * 2], outline=col("teal"))
        i.px(x0 + r // 2 + 1, y0 + r // 2 + 1, "white")


@emote("1f32b", "fog")
def _(i):
    for y, x0, x1 in ((4, 3, 14), (8, 1, 12), (12, 5, 16)):
        i.rect(x0, y, x1, y + 1, "gray")
        i.rect(x0 + 2, y, x1 - 3, y, "white")


@emote("2693", "anchor")
def _(i):
    i.d.ellipse([6, 0, 11, 5], outline=col("gray"), width=2)
    i.rect(8, 5, 9, 15, "gray")
    i.rect(4, 7, 13, 8, "gray")
    i.d.arc([2, 7, 15, 16], 30, 150, fill=col("gray"), width=2)
    i.poly([(1, 11), (3, 9), (4, 12)], "gray")
    i.poly([(16, 11), (14, 9), (13, 12)], "gray")


@emote("1f3f7", "tag")
def _(i):
    i.poly([(2, 7), (7, 2), (16, 2), (16, 13), (7, 13)], "gold")
    i.ell(5, 6, 8, 9, "dark")
    i.line([(6, 7), (1, 16)], "white", 1)
    i.rect(10, 5, 14, 5, "gold_d")
    i.rect(10, 8, 13, 8, "gold_d")


# Her caller photo props.
@emote("1f643", "upsidedown")
def _(i):
    # Turned over: the smile on top, the eyes below, the shine at the bottom.
    i.ell(2, 2, 15, 15, "yellow")
    i.ell(8, 11, 13, 14, "cream")
    i.line([(5, 6), (8, 4), (12, 6)], "dark", 1)
    i.rect(5, 9, 6, 10, "dark")
    i.rect(11, 9, 12, 10, "dark")


@emote("1f4a4", "sleep")
def _(i):
    # Three Zs, small to big, rising.
    for x0, y0, w in ((1, 12, 3), (6, 7, 4), (11, 1, 5)):
        i.line([(x0, y0), (x0 + w, y0)], "blue", 1)
        i.line([(x0 + w, y0), (x0, y0 + w)], "blue", 1)
        i.line([(x0, y0 + w), (x0 + w, y0 + w)], "blue", 1)


@emote("1f973", "partyface")
def _(i):
    face(i)
    i.poly([(9, 0), (4, 6), (12, 5)], "pink")
    i.rect(5, 8, 6, 9, "dark")
    i.rect(11, 8, 12, 9, "dark")
    i.line([(6, 12), (9, 13), (11, 12)], "dark", 1)
    i.line([(11, 12), (16, 11)], "teal", 1)


@emote("1f35d", "spaghetti")
def _(i):
    i.ell(1, 8, 16, 16, "white")
    i.ell(3, 5, 14, 12, "yellow")
    for x in (5, 8, 11):
        i.line([(x, 6), (x + 1, 11)], "gold_d", 1)
    i.ell(7, 6, 10, 9, "red")


@emote("1f300", "cyclone")
def _(i):
    i.d.arc([1, 1, 16, 16], 0, 300, fill=col("blue"), width=2)
    i.d.arc([4, 4, 13, 13], 60, 360, fill=col("teal"), width=2)
    i.d.arc([7, 7, 10, 10], 0, 270, fill=col("blue"), width=1)


def main():
    out = sys.argv[1]
    os.makedirs(out, exist_ok=True)
    for name, f in DRAW.items():
        i = Icon()
        f(i)
        i.outlined().save(os.path.join(out, name + ".png"))
    print(len(DRAW), "emotes drawn to", out)


main()
