"""Odile's mouths redrawn at the face's own size (owner, 2026-12-09: her lips too big, weird). The first ones were
the 24 px face's doubled, two pixels thick and up to 12 wide; these are one pixel thick, at most 8 wide (6 for most),
with darker corners and a lit lower lip on the big smiles; the line itself lighter in its middle, deeper to its
corners. Rows are x 16-31 of the 48 px face, from y 24; the
middle is between columns 7 and 8. A first pass; art/src/odile48.aseprite is the truth after (add_layer.lua).
Writes OUT/m_*.png."""
import sys
from PIL import Image

INK = {
    "L": (168, 80, 94),  # lip line
    "C": (132, 58, 74),  # corners
    "P": (200, 118, 124),  # lower lip's light
    "I": (90, 42, 54),  # inside
    "T": (224, 122, 127),  # tongue
    "W": (233, 230, 240),  # teeth
}
M = {
    "beam": ["................", "....C......C....", ".....LLLLLL.....", ".......PP......."],
    "joy": ["................", "....C......C....", ".....IIIIII.....", "......LTTL......"],
    "happy": ["................", ".....C....C.....", "......LLLL......", "................"],
    "grin": ["................", ".....CWWWWC.....", "......LLLL......", "................"],
    "laugh": ["................", ".....IWWWWI.....", "......ITTI......", "................"],
    "laugh_up": [".....C....C.....", ".....IWWWWI.....", "......ITTI......", "................"],
    "calm": ["................", "................", "......CLLC......", "................"],
    "deadpan": ["................", "................", ".....CLLLLC.....", "................"],
    "frown": ["................", "......LLLL......", ".....C....C.....", "................"],
    "o": ["................", ".......LL.......", "......LIIL......", ".......LL......."],
    "open": ["................", "......IIII......", ".......TT.......", "................"],
    "rest": ["................", "..........C.....", "......CLLL......", "................"],
    "small": ["................", "......LIIL......", ".......TT.......", "................"],
    "smirk": ["................", "..........C.....", ".....CLLLL......", "................"],
    "wide": ["................", ".....IIIIII.....", "......ITTI......", "................"],
    "wobble": ["................", "......LL..L.....", ".....L..LL......", "................"],
}
for name, rows in M.items():
    im = Image.new("RGBA", (48, 48))
    for r, row in enumerate(rows):
        for c, ch in enumerate(row):
            if ch != ".":
                im.putpixel((16 + c, 24 + r), (*INK[ch], 255))
    # The lip line shaded (owner, 2026-12-09: picked B): lighter in its middle, deeper toward the corners.
    line = [(x, y) for y in range(48) for x in range(48) if im.getpixel((x, y))[:3] == INK["L"] and im.getpixel((x, y))[3]]
    if line:
        mid = (min(x for x, _ in line) + max(x for x, _ in line)) / 2
        for x, y in line:
            d = abs(x - mid)
            im.putpixel((x, y), ((190, 98, 112) if d < 1.5 else ((168, 80, 94) if d < 2.5 else (150, 68, 84))) + (255,))
    im.save(f"{sys.argv[1]}/m_{name}.png")
