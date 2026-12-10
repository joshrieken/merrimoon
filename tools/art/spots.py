# Draws the sketched Stillglass spots' still scenery as a first pass, as SpotFeatures drew it in code (owner,
# 2026-12-09: drawings as sprites the owner can repaint): one PNG per layer of art/src/spots.aseprite (320x180, the
# lake's own coordinates), made from these once (tools/art/emotes_to_aseprite.lua, w=320 h=180) and the truth after
# that. Export with tools/export_art.sh spots. What moves stays in code (the lamps' light on the water, the falls'
# streaks and spray, the weir's spill and foam, motes, the pale thing's crossing).
#   python3 -I tools/art/spots.py OUT_DIR
# lamps_8 (Lantern Shallows: stones under the water, the posts, the lamps and their stepped glow), falls_2 (Mistfall
# Creek: the falls' pale body and the white water at its foot), weir_9 (Old Weir: its stones, the gap left open),
# deep_10 (the Glass Deep's cold hole: darker rings, a faint lighter edge), deep_pale (the big pale thing far down,
# its middle at pixel (40, 20), at its brightest).
import math
import os
import sys

from PIL import Image

W, H = 320, 180


def c(h, a=1.0):
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), round(255 * a))


SLATE, STONE, LAMP, WOOD, WHITE, DEEP, PING = "3a3f55", "9aa2b0", "ffe6a1", "8a5a3a", "ffffff", "07061c", "d9f2ff"


class Canvas:
    def __init__(self, w=W, h=H):
        self.im = Image.new("RGBA", (w, h), (0, 0, 0, 0))

    def pixels(self, pts, col):
        layer = Image.new("RGBA", self.im.size, (0, 0, 0, 0))
        for x, y in pts:
            if 0 <= x < self.im.width and 0 <= y < self.im.height:
                layer.putpixel((x, y), col)
        self.im.alpha_composite(layer)

    def rect(self, x, y, w, h, col):
        x0, y0 = math.floor(x + 0.5), math.floor(y + 0.5)
        x1, y1 = math.floor(x + w + 0.5), math.floor(y + h + 0.5)
        self.pixels([(xx, yy) for yy in range(y0, y1) for xx in range(x0, x1)], col)

    def ellipse(self, cx, cy, rx, ry, col):
        self.pixels(
            [
                (x, y)
                for y in range(int(cy - ry) - 1, int(cy + ry) + 2)
                for x in range(int(cx - rx) - 1, int(cx + rx) + 2)
                if ((x + 0.5 - cx) / rx) ** 2 + ((y + 0.5 - cy) / ry) ** 2 <= 1.0
            ],
            col,
        )

    def ring(self, cx, cy, rx, ry, col):
        pts = set()
        for i in range(720):
            a = i / 720 * math.tau
            pts.add((math.floor(cx + math.cos(a) * rx), math.floor(cy + math.sin(a) * ry)))
        self.pixels(pts, col)

    def save(self, out, name):
        self.im.save(os.path.join(out, name + ".png"))


def lamps(out):
    cv = Canvas()
    for x, y, w in [(118, 150, 7), (160, 166, 10), (204, 141, 5), (248, 158, 8), (292, 171, 11), (140, 176, 6)]:
        cv.rect(x, y, w, 2, c(SLATE, 0.35))
        cv.rect(x + 1, y - 1, w - 2, 1, c(STONE, 0.3))
    for x, foot, h in [(132, 112, 11), (178, 107, 8), (226, 121, 15), (282, 110, 10), (306, 128, 18)]:
        cv.rect(x, foot - h, 1, h, c(WOOD))
        for r, a in ((6.0, 0.06), (4.0, 0.1)):
            cv.ellipse(x + 0.5, foot - h - 1.5, r, r, c(LAMP, a))
        cv.rect(x - 1, foot - h - 3, 3, 3, c(LAMP))
        cv.rect(x - 1, foot - h - 4, 3, 1, c(WOOD))
    cv.save(out, "lamps_8")


def falls(out):
    cv = Canvas()
    top, foot, fx = 72.0, 100.0, 236.0
    rows = int(foot - top)
    for r in range(rows):
        w = 4.0 + r * 4.0 / rows
        x0 = round(fx - w / 2.0)
        cv.rect(x0, top + r, w, 1, c(WHITE, 0.4))
    cv.rect(fx - 8, foot, 16, 1, c(WHITE, 0.55))
    cv.rect(fx - 5, foot + 1, 10, 1, c(WHITE, 0.3))
    cv.save(out, "falls_2")


def weir(out):
    cv = Canvas()
    y0, gap = 113.0, (196, 210)
    x, i = 98.0, 0
    while x < 320.0:
        sw = 4.0 + float((i * 7) % 3)
        if x + sw > gap[0] and x < gap[1]:
            x = gap[1]
            continue
        top = y0 - float((i * 5) % 2)
        cv.rect(x, top, sw - 1.0, y0 + 3.0 - top, c(SLATE))
        cv.rect(x, top, sw - 1.0, 1, c(STONE))
        cv.rect(x, y0 + 3.0, sw - 1.0, 1, c(WHITE, 0.25))
        x += sw
        i += 1
    cv.save(out, "weir_9")


def deep(out):
    cv = Canvas()
    hx, hy = 206, 146
    for r, a in ((78.0, 0.1), (62.0, 0.12), (46.0, 0.14)):
        cv.ellipse(hx, hy, r, r * 0.3, c(DEEP, a))
    cv.ring(hx, hy, 80.0, 24.0, c(PING, 0.12))
    cv.save(out, "deep_10")
    cv = Canvas()
    cv.ellipse(40, 20, 34.0, 34.0 * 0.32, c(WHITE, 0.1))
    cv.ellipse(80, 20, 14.0, 14.0 * 0.32, c(WHITE, 0.08))
    cv.save(out, "deep_pale")


if __name__ == "__main__":
    o = sys.argv[1]
    os.makedirs(o, exist_ok=True)
    lamps(o)
    falls(o)
    weir(o)
    deep(o)
