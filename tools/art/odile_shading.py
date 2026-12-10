"""Odile's portrait painted richer (owner, 2026-12-09: "detailed and real and make her very pretty"; her lips and
colors flat). Each material on its own ramp, hue-shifted (skin warming to rose in shadow, hair cooling to violet, the
jacket to indigo), lit from the upper right with a faint teal edge from the ark's screens behind her: her fringe's
shadow, the shaded left of her face, a lit cheek, a hint of nose, her jaw and the shadow under her chin; a curved
shine on her crown and strands in her locks; every eye with an iris that lightens at the bottom, a lid shadow and a
lash; every mouth with rose corners and a lit lower lip; a soft blush; the collar's folds, the scarf's knot, the
jacket's creases and lit shoulder, the badge's shine. A first pass painted on the layer PNGs as they first were
(run once); art/src/odile48.aseprite is the truth after (tools/art/add_layer.lua). Writes into OUT."""
import glob
import os
import sys
from PIL import Image

OUT = sys.argv[1]
D = sys.argv[2] if len(sys.argv) > 2 else "art/odile48/"  # (the layers as they first were)

# Skin.
S_HI, S_LT, S_BASE, S_MID, S_SH, S_DEEP = (
    (246, 212, 182), (236, 196, 164), (224, 179, 148), (214, 164, 136), (200, 146, 124), (176, 116, 110))
# Hair.
H_DEEP, H_DARK, H_BASE, H_MID, H_SHEEN, H_HI, H_RIM = (
    (22, 16, 38), (32, 24, 50), (43, 33, 64), (64, 50, 98), (94, 78, 148), (132, 116, 196), (52, 92, 108))
# Jacket.
J_DEEP, J_SH, J_BASE, J_MID, J_LT, J_HI = (
    (38, 31, 84), (54, 45, 110), (75, 63, 143), (88, 76, 162), (107, 95, 184), (142, 130, 216))
# Collar, scarf, badge.
C_BASE, C_SH, C_DEEP = (244, 236, 226), (216, 204, 200), (186, 172, 182)
P_HI, P_BASE, P_SH = (238, 134, 162), (214, 95, 134), (176, 70, 112)
G_HI, G_BASE, G_SH = (255, 243, 196), (255, 217, 138), (214, 158, 98)
OLD_HAIR, OLD_HAIR_B = (43, 33, 64), (74, 58, 102)


def load(n):
    return Image.open(D + n + ".png").convert("RGBA")


def put(px, x, y, c, only=None):
    if px[x, y][3] and (only is None or px[x, y][:3] in only):
        px[x, y] = (*c, 255)


# --- head: face, fringe, crown, side locks, earring -------------------------------------------------------------
head = load("head")
hp = head.load()
skin = {(x, y) for y in range(48) for x in range(48) if hp[x, y][3] and hp[x, y][:3] == S_BASE}
for x, y in skin:
    if (x, y - 1) not in skin and hp[x, y - 1][3]:
        hp[x, y] = (*S_SH, 255)  # right under the fringe
    elif (x, y - 2) not in skin and hp[x, y - 2][3] and (x, y - 1) in skin:
        hp[x, y] = (*S_MID, 255)
for y in range(16, 27):  # the left of the face, away from the light
    xs = sorted(x for x, yy in skin if yy == y)
    if xs:
        put(hp, xs[0], y, S_SH)
        if y > 17:
            put(hp, xs[0] + 1, y, S_MID, (S_BASE,))
        put(hp, xs[-1], y, S_MID, (S_BASE,))
for x, y in [(27, 18), (28, 18), (27, 19), (28, 19), (29, 19), (26, 17), (27, 17)]:  # the lit cheek under her right eye
    put(hp, x, y, S_LT, (S_BASE,))
put(hp, 28, 18, S_HI, (S_LT,))
put(hp, 23, 21, S_MID, (S_BASE,))  # the nose: a shade on its left, light on its tip
put(hp, 24, 21, S_LT, (S_BASE,))
for x in range(21, 27):  # the chin and jaw
    put(hp, x, 29, S_SH, (S_BASE, S_MID))
for x, y in [(17, 26), (30, 26)]:  # (nothing right under the mouth: it read as part of the smile)
    put(hp, x, y, S_MID, (S_BASE,))
hair = {(x, y) for y in range(48) for x in range(48) if hp[x, y][3] and hp[x, y][:3] in (OLD_HAIR, OLD_HAIR_B)}
for x, y in hair:  # the base, then the crown's shine and the strands
    hp[x, y] = (*(H_MID if hp[x, y][:3] == OLD_HAIR_B else H_BASE), 255)
for x, y in hair:
    below = (x, y + 1)
    if below not in hair and below not in skin:
        put(hp, x, y, H_DARK)  # strands' ends
    if below in skin:
        put(hp, x, y, H_DEEP)  # where the fringe meets the face
for x, y, c in (
    [(x, 5, H_MID) for x in range(21, 28)]
    + [(x, 6, H_MID) for x in range(19, 22)] + [(x, 6, H_SHEEN) for x in range(22, 27)]
    + [(x, 7, H_MID) for x in range(18, 20)] + [(x, 7, H_SHEEN) for x in range(20, 23)]
    + [(x, 7, H_HI) for x in range(23, 26)] + [(26, 7, H_SHEEN)]
    + [(21, 10, H_SHEEN), (22, 10, H_SHEEN), (22, 11, H_MID)]
):
    put(hp, x, y, c)
for x, y in hair:  # the locks: strand light, a dark outer edge, the teal edge light on the far left
    if y >= 16 and hp[x, y][:3] == H_MID:
        if (x, y - 1) in hair and (x, y + 1) in hair and hp[x, y - 1][:3] == H_MID:
            put(hp, x, y, H_SHEEN)
    if y >= 16 and (x + 1, y) not in hair and (x + 1, y) not in skin and x > 30:
        put(hp, x, y, H_DARK, (H_BASE,))
    if (x - 1, y) not in hair and (x - 1, y) not in skin and x < 14:
        put(hp, x, y, H_RIM, (H_BASE, H_DARK))
for y in range(4, 8):  # the crown's left edge
    xs = sorted(x for x, yy in hair if yy == y)
    if xs:
        put(hp, xs[0], y, H_RIM)
        put(hp, xs[-1], y, H_DARK)
put(hp, 32, 22, (176, 242, 228))  # the earring's shine and shade
put(hp, 33, 23, (64, 150, 140))
put(hp, 29, 8, (255, 250, 228))  # the clip catching the light
put(hp, 31, 8, G_SH)

# --- the hair behind ---------------------------------------------------------------------------------------------
back = load("head_back")
bp = back.load()
pts = {(x, y) for y in range(48) for x in range(48) if bp[x, y][3]}
for x, y in pts:
    edge = any((x + dx, y + dy) not in pts for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)))
    if y >= 26 and 15 <= x <= 32:
        bp[x, y] = (*H_DEEP, 255)  # in the shadow behind her neck
    elif edge:
        bp[x, y] = (*(H_RIM if x < 14 else H_DARK), 255)
    elif x in (12, 35) and 12 < y < 30 and y % 6 < 4:
        bp[x, y] = (*H_MID, 255)
    else:
        bp[x, y] = (*H_BASE, 255)

# --- the body: neck, collar, scarf, jacket, badge ----------------------------------------------------------------
body = load("body")
jp = body.load()
for x in range(21, 27):
    put(jp, x, 30, S_DEEP, ((206, 150, 118),))
    put(jp, x, 31, S_SH, ((206, 150, 118),))
put(jp, 22, 32, S_MID, (S_BASE,))
put(jp, 22, 33, S_MID, (S_BASE,))
for y in range(48):
    for x in range(48):
        c = jp[x, y]
        if not c[3]:
            continue
        k = c[:3]
        if k == C_BASE:  # the collar: shaded where it folds under and beside the neck
            if not jp[x, y + 1][3] if y < 47 else False:
                continue
            if jp[x, y + 1][:3] in (J_BASE, J_LT, J_SH):
                jp[x, y] = (*C_SH, 255)
            elif x < 24 and jp[x - 1, y][:3] not in (C_BASE, C_SH):
                jp[x, y] = (*C_SH, 255)
        elif k == (207, 194, 178):
            jp[x, y] = (*C_DEEP, 255)
        elif k == P_BASE:  # the scarf: lit at its top right, shaded low and on the left
            if y == 34 and x >= 24:
                jp[x, y] = (*P_HI, 255)
            elif y >= 38 or x <= 19:
                jp[x, y] = (*P_SH, 255)
        elif k == J_LT:  # the shoulders: the right one lit along its top
            if x > 30 and not jp[x, y - 1][3] or (x > 30 and jp[x, y - 1][:3] == (75, 63, 143) and y == 36):
                jp[x, y] = (*J_HI, 255)
        elif k == J_BASE:
            if jp[x, y - 1][:3] in (C_BASE, C_SH, P_BASE, P_SH, (207, 194, 178), C_DEEP):
                jp[x, y] = (*J_SH, 255)  # under the collar
            elif x == 26 and y >= 40:
                jp[x, y] = (*J_MID, 255)  # the placket's lit edge
            elif x in (10, 11) and y >= 42:
                jp[x, y] = (*J_SH, 255)  # a crease from the arm
            elif x in (36,) and y >= 43:
                jp[x, y] = (*J_MID, 255)
        elif k == J_SH and x in (4, 43):
            jp[x, y] = (*J_DEEP, 255)
        elif k == G_BASE:  # the badge: shine top right, shade bottom left
            if not jp[x + 1, y][3] or jp[x + 1, y][:3] != G_BASE:
                pass
            if jp[x, y - 1][:3] != G_BASE and x >= 33:
                jp[x, y] = (*G_HI, 255)
            elif jp[x, y + 1][:3] != G_BASE and x <= 33:
                jp[x, y] = (*G_SH, 255)

# --- eyes: iris, lid shadow, lash ---------------------------------------------------------------------------------
LID = (27, 20, 38)
WHITE = (233, 230, 240)


def eyes(im):
    px = im.load()
    for side in (range(0, 24), range(24, 48)):
        dark = [(x, y) for y in range(48) for x in side if px[x, y][3] and px[x, y][:3] == LID]
        if not dark:
            continue
        top = min(y for _, y in dark)
        for x, y in dark:
            if y > top and px[x, y - 1][3]:
                tone = (34, 24, 56) if y == top + 1 else ((50, 34, 88) if y == top + 2 else (98, 70, 154))
                px[x, y] = (*tone, 255)
        for y in range(48):
            for x in side:
                if px[x, y][3] and px[x, y][:3] == WHITE and y > 0 and px[x, y - 1][3] and px[x, y - 1][:3] == LID:
                    px[x, y] = (*(220, 216, 236), 255)
        row = sorted(x for x, y in dark if y == top)
        outer = row[0] if side.start == 0 else row[-1]
        lash = (outer - 1, top - 1) if side.start == 0 else (outer + 1, top - 1)
        if not px[lash][3]:
            px[lash] = (*LID, 255)


# --- mouths: rose corners, a lit lower lip -------------------------------------------------------------------------
LIP, INSIDE, TONGUE = (168, 80, 94), (90, 42, 54), (224, 122, 127)


def lips(im):
    """Inside the mouth's own shape only (owner, 2026-12-09: a lit pixel under the smile read as a drip, a dark upper
    row as thick lips): its corners darker, and where the line is two thick its lower row lit in the middle."""
    px = im.load()
    pts = {(x, y) for y in range(48) for x in range(48) if px[x, y][3] and px[x, y][:3] == LIP}
    if not pts:
        return
    x0 = min(x for x, _ in pts)
    x1 = max(x for x, _ in pts)
    third = (x1 - x0 + 1) / 3.0
    for x, y in pts:
        near = sum(1 for dx in (-1, 0, 1) for dy in (-1, 0, 1) if (dx or dy) and (x + dx, y + dy) in pts)
        if near <= 1 and len(pts) > 2:
            px[x, y] = (*(132, 58, 74), 255)
        elif (x, y - 1) in pts and x0 + third <= x <= x1 - third:
            px[x, y] = (*(188, 94, 108), 255)  # the lower lip's light, in its middle


# --- blush: soft, two tones -----------------------------------------------------------------------------------------
blush = load("blush")
lp = blush.load()
for y in range(48):
    for x in range(48):
        if lp[x, y][3]:
            ends = not lp[x - 1, y][3] or not lp[x + 1, y][3]
            lp[x, y] = (*((236, 158, 146) if ends or y == 20 else (232, 128, 134)), 255)

for n, im in (("head", head), ("head_back", back), ("body", body), ("blush", blush)):
    im.save(f"{OUT}/{n}.png")
for f in sorted(glob.glob(D + "e_*.png")):
    im = Image.open(f).convert("RGBA")
    eyes(im)
    im.save(f"{OUT}/{os.path.basename(f)}")
for f in sorted(glob.glob(D + "m_*.png")):
    im = Image.open(f).convert("RGBA")
    lips(im)
    im.save(f"{OUT}/{os.path.basename(f)}")
print("done")
