"""Smooth the big ark's outlines (owner, 2026-12-10): the domes redrawn as clean symmetric curves, the hull's
outline steps reordered to shrink steadily toward each end. Reads/writes the given PNGs."""
import sys, math
from PIL import Image

def dome(im, rows, cx2, base_below_inside, hl):
    """rows: {y: half_width_in_half_pixels?} -> here rows {y:(x0,x1)} inclusive; repaint rim/fill in those rows."""
    px = im.load()
    ys = sorted(rows)
    top = ys[0]
    # Colors from this picture: rim from the top row's middle, fill from the middle of the widest row inside.
    mid_x = (rows[top][0] + rows[top][1]) // 2
    rim = px[mid_x, top]
    wy = ys[-1]
    fill = px[(rows[wy][0] + rows[wy][1]) // 2, wy - 1]
    speck = []
    old = set()
    for y in ys:
        for x in range(rows[y][0] - 4, rows[y][1] + 5):
            p = px[x, y]
            if p[3]:
                old.add((x, y))
    def inside(x, y):
        if y in rows:
            return rows[y][0] <= x <= rows[y][1]
        return y > ys[-1] and base_below_inside
    lights = {}
    for y in ys:
        x0, x1 = rows[y]
        # Pixels of the old dome outside the new curve: cleared (only those just past its ends).
        for x in range(x0 - 4, x0):
            if (x, y) in old and not inside(x, y):
                px[x, y] = (0, 0, 0, 0)
        for x in range(x1 + 1, x1 + 5):
            if (x, y) in old and not inside(x, y):
                px[x, y] = (0, 0, 0, 0)
        for x in range(x0, x1 + 1):
            edge = not inside(x - 1, y) or not inside(x + 1, y) or not inside(x, y - 1)
            p = px[x, y]
            keep_speck = p[3] and p[:3] == hl.get("speck")
            if edge:
                px[x, y] = rim
            elif keep_speck:
                pass
            else:
                px[x, y] = fill
    # The glass's highlight: a one-pixel arc just inside the rim on the upper left.
    cx = cx2 / 2.0
    h = ys[-1] - top + 1
    for y in ys:
        x0, x1 = rows[y]
        for x in range(x0, x1 + 1):
            if px[x, y] == rim or not inside(x, y):
                continue
            touching = px[x - 1, y] == rim or px[x, y - 1] == rim
            if touching and x < cx - 1 and y < top + h * 0.6 and x > rows[y][0] and y > top + 1:
                px[x, y] = hl["light"]

def runs_smooth(im, ys, side, grow_down):
    """Reorders the outline's steps on one side over rows ys (top to bottom) so they shrink toward the tip."""
    px = im.load()
    W = im.size[0]
    def edge(y):
        if side == "L":
            # the first opaque pixel of the run that reaches the middle
            x = W // 2
            while x > 0 and px[x - 1, y][3]:
                x -= 1
            return x
        x = W // 2
        while x < W - 1 and px[x + 1, y][3]:
            x += 1
        return x
    e = [edge(y) for y in ys]
    sgn = 1 if side == "L" else -1
    # steps between rows, as distances inward going toward the tip row (ys[0] for the top half when grow_down)
    steps = [sgn * (e[i] - e[i + 1]) for i in range(len(e) - 1)] if grow_down else [sgn * (e[i + 1] - e[i]) for i in range(len(e) - 1)]
    if any(s < 0 for s in steps):
        print("non-monotone edge, left as is", side, ys[0], steps)
        return
    if grow_down:
        new_steps = sorted(steps, reverse=True)  # biggest steps at the top (the tip)
        ne = [e[0]]
        for s in new_steps:
            ne.append(ne[-1] - sgn * s)
    else:
        new_steps = sorted(steps)  # biggest steps at the bottom (the tip)
        ne = [e[0]]
        for s in new_steps:
            ne.append(ne[-1] + sgn * s)
    rim = px[e[0], ys[0]] if True else None
    for i, y in enumerate(ys):
        old_x, new_x = e[i], ne[i]
        if old_x == new_x:
            continue
        if sgn * (new_x - old_x) > 0:
            # moves inward: clear what's now outside
            for x in range(min(old_x, new_x), max(old_x, new_x)):
                if (x - new_x) * sgn < 0:
                    px[x, y] = (0, 0, 0, 0)
        else:
            # moves outward: fill with the color just inside the old edge
            fillc = px[old_x + sgn, y]
            for x in range(min(old_x, new_x), max(old_x, new_x) + 1):
                if (x - old_x) * sgn < 0:
                    px[x, y] = fillc
    # The rim again: on each row, from its edge to just short of the next row's edge toward the tip.
    for i, y in enumerate(ys):
        tip_i = i - 1 if grow_down else i + 1
        x = ne[i]
        px[x, y] = rim
        if 0 <= tip_i < len(ys):
            other = ne[tip_i]
            n = sgn * (other - x)
            for k in range(1, n):
                px[x + sgn * k, y] = rim
        # old rim pixels left inside: the color under/over them
        nxt = ne[tip_i] if 0 <= tip_i < len(ys) else x
        span_end = x + sgn * max(1, sgn * (nxt - x))
        for k in range(0, 10):
            xx = span_end + sgn * k
            if px[xx, y][:3] == rim[:3] and not (0 <= tip_i < len(ys) and sgn * (ne[tip_i] - xx) > 0):
                yy = y + (1 if grow_down else -1)
                px[xx, y] = px[xx, yy]
            else:
                break
    print(side, ys[0], ys[-1], "steps", steps, "->", new_steps)

for path, out in zip(sys.argv[1::2], sys.argv[2::2]):
    im = Image.open(path).convert("RGBA")
    px = im.load()
    C = px[82, 16]  # the dome's highlight color in this picture (row 16, inside the rim)
    # The big dome: center between x 89 and 90, base row 33 from 66 to 113, top row 13.
    halves = {}
    a, b, base = 24.0, 21.0, 34.0
    for y in range(13, 34):
        t = (base - (y + 0.5)) / b
        halves[y] = max(4, int(round(a * math.sqrt(max(0.0, 1 - t * t)))))
    big = {y: (90 - w, 89 + w) for y, w in halves.items()}
    print("big dome halves", [halves[y] for y in range(13, 34)])
    speck = px[81, 27][:3]
    dome(im, big, 180, True, {"light": C, "speck": speck})
    for cx2, x_even in [(98, True), (262, False)]:
        hw = [2, 4, 5, 6, 7]
        if x_even:
            rows = {30 + i: (49 - w, 48 + w) for i, w in enumerate(hw)}
        else:
            rows = {30 + i: (131 - w, 131 + w) for i, w in enumerate(hw)}
        dome(im, rows, cx2, True, {"light": C, "speck": None})
    runs_smooth(im, list(range(36, 48)), "L", True)
    runs_smooth(im, list(range(36, 48)), "R", True)
    runs_smooth(im, list(range(50, 62)), "L", False)
    runs_smooth(im, list(range(50, 62)), "R", False)
    im.save(out)
