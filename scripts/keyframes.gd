class_name Keyframes
## Plays the prototype's CSS @keyframes (data/opening.json, from tools/port/keyframes.py) the way a browser does:
## each property runs between the keyframes that set it, eased by the timing function of the keyframe that
## starts the segment. Properties: x, y, sx, sy, rot, opacity.

const DEFAULTS := {"x": 0.0, "y": 0.0, "sx": 1.0, "sy": 1.0, "rot": 0.0, "opacity": 1.0}
const BEZIER := {
	"ease": [0.25, 0.1, 0.25, 1.0],
	"ease-in": [0.42, 0.0, 1.0, 1.0],
	"ease-out": [0.0, 0.0, 0.58, 1.0],
	"ease-in-out": [0.42, 0.0, 0.58, 1.0]
}

static var _data := {}


static func frames(name: String) -> Array:
	if _data.is_empty():
		_data = JSON.parse_string(FileAccess.get_file_as_string("res://data/opening.json"))
	return _data[name]


## The value of `prop` in animation `name` at `t` (0 to 1 of its length). `fallback` stands in for a keyframe's
## null (the prototype's var(--stand-x)).
static func value(name: String, prop: String, t: float, fallback := 0.0) -> float:
	var fs := frames(name)
	var prev: Variant = null
	var next: Variant = null
	for f: Dictionary in fs:
		if not f.has(prop):
			continue
		if f["at"] <= t:
			prev = f
		elif next == null:
			next = f
	var v0: float = DEFAULTS[prop] if prev == null else (fallback if prev[prop] == null else float(prev[prop]))
	if next == null:
		return v0
	var v1: float = fallback if next[prop] == null else float(next[prop])
	var a: float = 0.0 if prev == null else float(prev["at"])
	var k := (t - a) / maxf(float(next["at"]) - a, 0.00001)
	var ease: String = "ease" if prev == null else prev["ease"]
	return lerpf(v0, v1, timing(ease, clampf(k, 0.0, 1.0)))


## How far along (0 to 1) a CSS timing function is at `k`: linear, steps, the named curves, cubic-bezier(...).
static func timing(kind: String, k: float) -> float:
	if kind == "linear":
		return k
	if kind.begins_with("steps"):
		return 0.0 if k < 1.0 else 1.0
	var c: Array = BEZIER.get(kind, BEZIER["ease"])
	if kind.begins_with("cubic-bezier("):
		c = Array(kind.trim_prefix("cubic-bezier(").trim_suffix(")").split_floats(","))
	# Solve the curve's x for k (Newton, then bisection as a fallback), return its y.
	var u := k
	for i in 8:
		var x := _bez(u, c[0], c[2]) - k
		var dx := _bez_d(u, c[0], c[2])
		if absf(x) < 0.0001:
			break
		if absf(dx) < 0.000001:
			break
		u = clampf(u - x / dx, 0.0, 1.0)
	return _bez(u, c[1], c[3])


static func _bez(u: float, p1: float, p2: float) -> float:
	return 3.0 * (1.0 - u) * (1.0 - u) * u * p1 + 3.0 * (1.0 - u) * u * u * p2 + u * u * u


static func _bez_d(u: float, p1: float, p2: float) -> float:
	return 3.0 * (1.0 - u) * (1.0 - u) * p1 + 6.0 * (1.0 - u) * u * (p2 - p1) + 3.0 * u * u * (1.0 - p2)
