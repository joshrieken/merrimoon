"""Extracts the prototype's opening animations (style.css @keyframes) into data/opening.json, so the Godot
opening replays them exactly. Run from the merrimoon repo: python3 -I tools/port/keyframes.py

Each animation becomes {"name": [{"at": 0..1, "ease": "linear"|"ease-in-out"|..., props...}, ...]} where props
are any of: x, y (translate), sx, sy (scale), rot (degrees), opacity. A keyframe's ease is the timing function
of the segment that starts at it (CSS's animation-timing-function, default ease)."""
import json, re, sys

CSS = "../typecast/priv/static/assets/style.css"
NAMES = ["shuttle-fly", "shuttle-pitch", "shuttle-beam", "shuttle-hatch", "shuttle-ramp", "disembark",
         "bucket-carry", "disembark-crouch", "disembark-face", "tackle-carry",
         # Going to another spot: the pickup (and boarding), the drop-off's shuttle leaving.
         "shuttle-pick", "shuttle-pick-pitch", "pick-beam", "pick-hatch", "pick-ramp", "board", "board-crouch",
         "bucket-board", "tackle-board", "carry-on-board", "carry-off-board",
         "shuttle-leave", "shuttle-leave-pitch", "leave-beam", "leave-hatch", "leave-ramp"]


def block(css, name):
    i = css.index("@keyframes %s {" % name) + len("@keyframes %s {" % name)
    depth, j = 1, i
    while depth:
        depth += {"{": 1, "}": -1}.get(css[j], 0)
        j += 1
    return css[i:j - 1]


def num(s):
    # var(--stand-x): where the angler stands, which the game knows (null here).
    return None if s == "STAND" else float(s.replace("px", "").replace("deg", ""))


def props(body):
    p = {}
    m = re.search(r"opacity:\s*([\d.]+)", body)
    if m:
        p["opacity"] = float(m.group(1))
    t = re.search(r"transform:\s*([^;]+)", body)
    if t:
        tv = t.group(1).strip().replace("var(--stand-x)", "STAND")
        if tv == "none":
            p.update(x=0.0, y=0.0, sx=1.0, sy=1.0, rot=0.0)
        for fn, args in re.findall(r"(\w+)\(([^)]*)\)", tv):
            a = [num(x) for x in re.split(r"[\s,]+", args.strip()) if x]
            if fn == "translate":
                p["x"], p["y"] = a[0], a[1] if len(a) > 1 else 0.0
            elif fn == "translateY":
                p["y"] = a[0]
            elif fn == "translateX":
                p["x"] = a[0]
            elif fn == "scale":
                p["sx"], p["sy"] = a[0], a[1] if len(a) > 1 else a[0]
            elif fn == "scaleX":
                p["sx"] = a[0]
            elif fn == "rotate":
                p["rot"] = a[0]
    e = re.search(r"animation-timing-function:\s*((?:cubic-bezier|steps)\([^)]*\)|[\w-]+)", body)
    p["ease"] = re.sub(r"\s+", "", e.group(1)) if e else "ease"
    return p


def frames(css, name):
    out = []
    for sel, body in re.findall(r"((?:[\d.]+%|from|to)(?:\s*,\s*(?:[\d.]+%|from|to))*)\s*\{([^}]*)\}", block(css, name)):
        for pct in sel.split(","):
            pct = {"from": "0%", "to": "100%"}.get(pct.strip(), pct.strip())
            out.append(dict(at=round(float(pct.rstrip("%")) / 100, 5), **props(body)))
    out.sort(key=lambda f: f["at"])
    return out


css = open(CSS).read()
data = {n: frames(css, n) for n in NAMES}
json.dump(data, open("data/opening.json", "w"), indent=0)
for n, f in data.items():
    print(n, len(f), f[0], f[-1])
