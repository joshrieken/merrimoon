"""Draws the fish sprites (art/fish/<Name>.png, 16x12, facing left) in the web prototype's moonlit palette.

Each fish is built from a body profile, a tail, fins and its own marks, then outlined. Run from the repo root:
python3 tools/art/fish.py [--sheet out.png]. AI draft art (docs/PROVENANCE.md), to be redrawn by hand later.
"""
import math
import sys
from pathlib import Path

from PIL import Image, ImageDraw

W, H = 16, 12
OUTLINE = (20, 16, 46, 255)


def hexc(h):
    h = h.lstrip("#")
    alpha = int(h[6:8], 16) if len(h) == 8 else 255
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4)) + (alpha,)


class Fish:
    hand = False

    def __init__(self, pal):
        self.g = [[None] * W for _ in range(H)]
        self.pal = {k: hexc(v) for k, v in pal.items()}

    def put(self, x, y, c, over=True):
        if 0 <= x < W and 0 <= y < H and (over or self.g[y][x] is None):
            self.g[y][x] = c

    def body(self, x0, x1, cy, hh, power=0.8, belly=True):
        """A body from the head (x0) to the tail root (x1): round at the front, tapering back."""
        for x in range(x0, x1 + 1):
            t = (x - x0) / max(1, x1 - x0)
            h = hh * math.sin(math.pi * (0.12 + 0.88 * t) ** power) ** 0.55
            h = max(1, round(h)) if t < 0.95 else 1
            for y in range(cy - h, cy + h + 1):
                c = "b"
                if belly and y > cy + h * 0.2:
                    c = "s"
                if y == cy - h:
                    c = "h"
                self.put(x, y, c)

    def fork(self, x1, cy, length, spread=1):
        for i in range(length):
            x = x1 + 1 + i
            s = round((i + 1) * spread)
            for y in (cy - s, cy - s + 1, cy + s - 1, cy + s):
                self.put(x, y, "f")
            if i == 0:
                for y in range(cy - 1, cy + 2):
                    self.put(x, y, "f")

    def fan(self, x1, cy, length):
        """A rounded fan tail."""
        for i in range(length):
            x = x1 + 1 + i
            s = 1 + i if i < length - 1 else i
            for y in range(cy - s, cy + s + 1):
                self.put(x, y, "f")

    def dorsal(self, xa, xb, top_y, height, c="f"):
        for i, x in enumerate(range(xa, xb + 1)):
            t = i / max(1, xb - xa)
            h = round(height * (1 - abs(t - 0.35) / 0.65))
            for y in range(top_y - h, top_y):
                self.put(x, y, c, over=False)

    def eye(self, x, y):
        self.put(x, y, "e")

    def outline(self):
        g = [row[:] for row in self.g]
        for y in range(H):
            for x in range(W):
                if g[y][x] is None and any(
                    0 <= x + dx < W and 0 <= y + dy < H and g[y + dy][x + dx] not in (None, "o")
                    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))
                ):
                    self.g[y][x] = "o"

    def image(self):
        im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        for y in range(H):
            for x in range(W):
                c = self.g[y][x]
                if c is None:
                    continue
                if c == "o" and "o" in self.pal:
                    col = self.pal["o"]
                elif c == "o":
                    # A selective outline: the body's own color, much darker, so it reads on dark panels too.
                    b = self.pal["b"]
                    col = (round(b[0] * 0.35), round(b[1] * 0.35), round(b[2] * 0.45) + 10, 255)
                elif c == "e":
                    col = self.pal.get("e", OUTLINE)
                else:
                    col = self.pal.get(c, self.pal["b"])
                im.putpixel((x, y), col)
        return im


def minnow():
    f = Fish({"b": "#8fc4b0", "s": "#d6ece0", "h": "#c4f0e0", "f": "#6aa090"})
    f.body(3, 10, 6, 2)
    f.fork(10, 6, 3)
    f.eye(4, 5)
    return f


def sardine():
    f = Fish({"b": "#7a9ad8", "s": "#e2e8f6", "h": "#b0caf4", "f": "#5a74b0", "x": "#3e5294"})
    f.body(2, 11, 6, 2)
    f.fork(11, 6, 3)
    for x in range(4, 11):
        f.put(x, 6, "x")
    f.eye(3, 5)
    return f


def trout():
    f = Fish({"b": "#b89a86", "s": "#f2dccc", "h": "#e0c4b0", "f": "#987a6a", "x": "#e88aa6", "d": "#5e4256"})
    f.body(2, 11, 6, 3)
    f.fan(11, 6, 3)
    f.dorsal(5, 8, 3, 1)
    for x in range(3, 11):
        f.put(x, 6, "x")
    for x, y in ((5, 4), (8, 5), (10, 4), (6, 8)):
        f.put(x, y, "d")
    f.eye(3, 5)
    return f


def bass():
    f = Fish({"b": "#6e9460", "s": "#dcdca8", "h": "#94b882", "f": "#567848", "x": "#44603c"})
    f.body(1, 11, 6, 3, power=0.7)
    f.fan(11, 6, 3)
    f.dorsal(4, 9, 3, 2)
    for x in (5, 7, 9):
        for y in range(4, 7):
            f.put(x, y, "x")
    f.eye(2, 5)
    f.put(1, 7, "o")
    return f


def koi():
    f = Fish({"b": "#f4eee4", "s": "#f8f4ec", "h": "#ffffff", "f": "#f2c4ae", "x": "#e8604a"})
    f.body(2, 10, 6, 3)
    f.fan(10, 6, 4)
    f.dorsal(4, 8, 3, 1)
    for x, y in ((4, 4), (5, 4), (5, 5), (7, 6), (8, 6), (8, 7), (9, 5)):
        f.put(x, y, "x")
    f.eye(3, 5)
    f.put(1, 8, "f")
    return f


def salmon():
    f = Fish({"b": "#c8808e", "s": "#f6bca4", "h": "#ecaab4", "f": "#a8606e", "x": "#8a4a5a"})
    f.body(1, 11, 6, 3)
    f.fork(11, 6, 3)
    f.dorsal(5, 7, 3, 1)
    for x, y in ((6, 4), (8, 4), (10, 5)):
        f.put(x, y, "x")
    f.eye(2, 5)
    f.put(0, 7, "b")
    return f


def pike():
    f = Fish({"b": "#6a8c6c", "s": "#d4e0b8", "h": "#8cb08a", "f": "#557456", "x": "#c4e094"})
    f.body(0, 12, 6, 2, power=1.0)
    f.fork(12, 6, 2)
    f.dorsal(9, 11, 4, 2)
    for x, y in ((4, 5), (6, 6), (8, 5), (10, 6), (5, 7), (9, 7)):
        f.put(x, y, "x")
    f.eye(2, 5)
    return f


def eel():
    f = Fish({"b": "#4e5e84", "s": "#8e9ec6", "h": "#6e80aa", "f": "#3c4a6c"})
    # A long body that waves gently, thick enough to stay in one piece, thinning to the tail.
    for x in range(1, 15):
        cy = 6 + round(math.sin(x * 0.5) * 1.2)
        half = 1 if x < 12 else 0
        for y in range(cy - half - (1 if x < 12 else 0), cy + half + 1):
            f.put(x, y, "b")
        f.put(x, cy - half - (1 if x < 12 else 0), "h")
        if x < 12:
            f.put(x, cy + half, "s")
    for x in range(4, 12):
        f.put(x, 6 + round(math.sin(x * 0.5) * 1.2) - 3, "f", over=False)
    f.eye(2, 6 + round(math.sin(1.0) * 1.2) - 1)
    return f


def marlin():
    f = Fish({"b": "#3e5eae", "s": "#cad8f2", "h": "#6a8ad0", "f": "#6a4aa8", "x": "#a090e0"})
    f.body(3, 11, 7, 2, power=0.9)
    f.fork(11, 7, 3, spread=1.3)
    for x in range(0, 3):
        f.put(x, 7, "b")
    f.dorsal(4, 10, 5, 4, c="f")
    for x in (5, 7, 9):
        f.put(x, 3, "x")
    f.eye(4, 6)
    return f


def stillfin():
    f = Fish({"b": "#e8e6ff", "s": "#f6f4ff", "h": "#ffffff", "f": "#9ef5d6", "x": "#c8f8ea"})
    f.body(2, 10, 6, 3)
    f.fan(10, 6, 4)
    f.dorsal(3, 9, 3, 2)
    for x in range(4, 9):
        f.put(x, 10, "f")
    f.put(6, 11, "f")
    for x, y in ((5, 5), (7, 6), (9, 5)):
        f.put(x, y, "x")
    f.eye(3, 5)
    return f


def shark():
    f = Fish({"b": "#6c7290", "s": "#e2e4f0", "h": "#8e94b0", "f": "#565c78"})
    f.body(1, 11, 7, 2, power=0.75)
    f.dorsal(5, 8, 5, 3)
    for i in range(3):
        f.put(12 + i, 6 - i, "f")
        f.put(12 + i, 7 - i, "f")
    f.put(12, 8, "f")
    f.put(13, 9, "f")
    f.put(6, 10, "f")
    f.eye(3, 6)
    f.put(2, 8, "o")
    return f


def tuna():
    f = Fish({"b": "#2e3e72", "s": "#cacee2", "h": "#4a5c9a", "f": "#3a4a80", "x": "#ffd98a"})
    f.body(1, 11, 6, 3, power=0.85)
    f.fork(11, 6, 3, spread=1.4)
    f.dorsal(4, 6, 3, 2)
    for x in (8, 10):
        f.put(x, 3, "x")
        f.put(x, 9, "x")
    f.eye(3, 5)
    return f


def angler():
    # Drawn pixel by pixel: a round deep-sea body, an underbite with teeth, a glowing eye, and the lure arching
    # forward from the head to a soft glowing bulb.
    f = Fish({
        "o": "#231a42", "b": "#4a3a78", "s": "#5e4c90", "h": "#7a66b4", "f": "#34285c", "t": "#eeebff",
        "m": "#0e0a1e", "e": "#9ef5d6", "l": "#7a66b4", "g": "#e0fff6", "G": "#9ef5d68c",
    })
    f.hand = True
    rows = [
        "................",
        ".G.llll.........",
        "GgG....l........",
        ".G......loooo...",
        "......oohhhhoo.f",
        ".....obbebbbbbof",
        "....obbbbbbbbbff",
        "...otmtmtbbbbbff",
        "...ommmmmsssssof",
        "...otstsssssof..",
        "....oooooooo....",
        "................",
    ]
    for y, row in enumerate(rows):
        assert len(row) == W, (y, row)
        for x, c in enumerate(row):
            if c != ".":
                f.put(x, y, c)
    return f


FISH = {
    "Minnow": minnow, "Sardine": sardine, "Trout": trout, "Bass": bass, "Koi": koi, "Salmon": salmon,
    "Pike": pike, "Eel": eel, "Marlin": marlin, "Stillfin": stillfin, "Shark": shark, "Tuna": tuna,
    "Angler": angler,
}


def main():
    out = Path("art/fish")
    out.mkdir(parents=True, exist_ok=True)
    images = {}
    for name, make in FISH.items():
        f = make()
        if not f.hand:
            f.outline()
        images[name] = f.image()
        images[name].save(out / f"{name}.png")
    if "--sheet" in sys.argv:
        scale, cols = 8, 5
        cell_w, cell_h = W * scale + 24, H * scale + 34
        rows = math.ceil(len(images) / cols)
        sheet = Image.new("RGBA", (cols * cell_w + 16, rows * cell_h + 16), hexc("#16132e"))
        d = ImageDraw.Draw(sheet)
        for i, (name, im) in enumerate(images.items()):
            x, y = 8 + (i % cols) * cell_w + 12, 8 + (i // cols) * cell_h + 6
            big = im.resize((W * scale, H * scale), Image.NEAREST)
            sheet.alpha_composite(big, (x, y))
            d.text((x, y + H * scale + 6), name, fill=(238, 235, 255, 255))
        sheet.save(sys.argv[sys.argv.index("--sheet") + 1])


if __name__ == "__main__":
    main()
