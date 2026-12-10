"""The big ark's domes as smooth, antialiased curves (owner, 2026-12-10: their stepped edges read as jagged).
Each dome is an ideal half ellipse sampled 8x8 per pixel: its rim a band about a pixel wide, faint where the
curve only clips a pixel, the glass inside it, and the glass's highlight a thin arc on the upper left. Centered on the hull's middle, x 90.5 (its pole too).
Usage: python3 -I tools/art/ark_dome_aa.py in.png out.png [in.png out.png ...]"""
import math
import sys

from PIL import Image

N = 8


def over(dst, src):
    """src over dst, both (r, g, b, a) floats 0..1."""
    a = src[3] + dst[3] * (1 - src[3])
    if a <= 0:
        return (0.0, 0.0, 0.0, 0.0)
    rgb = [(src[i] * src[3] + dst[i] * dst[3] * (1 - src[3])) / a for i in range(3)]
    return (*rgb, a)


def dome(im, cx, base, a, b, x0, x1, y0, keep, light=None):
    px = im.load()
    # (Their own alphas kept: by night the glass is see-through.)
    rim = tuple(c / 255 for c in px[int(cx), y0])
    glass = tuple(c / 255 for c in px[int(cx), base - 2])
    hl = tuple(c / 255 for c in light) if light else None
    for y in range(y0, base):
        for x in range(x0, x1 + 1):
            if (x, y) in keep:
                continue
            n_in = n_rim = n_hl = 0
            for sy in range(N):
                for sx in range(N):
                    u = (x + (sx + 0.5) / N - cx) / a
                    v = (y + (sy + 0.5) / N - base) / b
                    r = math.hypot(u, v)
                    if r > 1:
                        continue
                    n_in += 1
                    # the rim: about 1.05 px thick wherever it runs (scaled by the curve's own slope)
                    d = (1 - r) / math.hypot(u / a, v / b) * r if r > 0 else 99
                    if d < 1.05:
                        n_rim += 1
                    elif hl and 1.6 < d < 2.4:
                        ang = math.degrees(math.atan2(-v, u))
                        if 110 < ang < 150:
                            n_hl += 1
            tot = N * N
            p = px[x, y]
            if n_in == 0:
                px[x, y] = (0, 0, 0, 0)
                continue
            old = tuple(c / 255 for c in p)
            if (x, y) in keep or (abs(p[0] / 255 - glass[0]) > 0.15 and n_rim == 0 and n_hl == 0 and n_in == tot):
                inside = old  # a speck on the glass stays
            else:
                inside = glass
            c = inside
            if n_in - n_rim > 0 and n_hl:
                c = over(c, (*hl, glass[3] * n_hl / max(1, n_in - n_rim)))
            if n_rim:
                c = over(c, (*rim[:3], rim[3] * n_rim / n_in))
            k = n_in / tot
            px[x, y] = tuple(int(round(v * 255)) for v in (*c[:3], c[3] * k))


for src, out in zip(sys.argv[1::2], sys.argv[2::2]):
    im = Image.open(src).convert("RGBA")
    px = im.load()
    light = px[80, 18][:3]  # the old highlight's color, just inside the rim
    pole = {(90, y) for y in range(8, 13)}
    dome(im, 90.5, 34, 24.0, 21.0, 64, 117, 13, pole, light)
    dome(im, 49.0, 35, 7.0, 5.0, 41, 56, 30, set())
    dome(im, 132.0, 35, 7.0, 5.0, 123, 140, 30, set())
    im.save(out)
