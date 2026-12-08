class_name Critters
extends Node2D
## Night critters on the lake (the prototype's hooks.js critters): fireflies over the reeds and the pier, up to
## five, one more now and then (a chance each second), each drifting between a few points and glowing on and
## off before it goes out; about one in twelve rises slowly up past the hills and stays a while as one more
## star. Two moths loop round the pier lantern on wobbly circles. Their own clock, so the pause menu stops them.

const HUES := {
	"": [Palette.FIREFLY, Color(Palette.FIREFLY_GLOW, 0.35)],
	"teal": [Palette.EYE, Color(Palette.GLOW, 0.35)],
	"rose": [Palette.FLOWER, Color(Palette.PINK, 0.35)],
}
const LANTERN := Vector2(91, 99)

## A fly's glow: the four pixels round it.
const AROUND: Array[Vector2] = [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]

var _flies: Array = []
var _moths: Array = []
var _t := 0.0
var _tick := 0.0


func _ready() -> void:
	for i in 2:
		var pts: Array = []
		var r := randf_range(4.0, 7.0)
		var dir := 1 if i % 2 else -1
		for k in 13:
			var a := dir * (k / 12.0) * TAU + i * 2
			pts.append(
				LANTERN + Vector2(cos(a) * (r + randf_range(-1.5, 1.5)), sin(a) * (r * 0.7 + randf_range(-1, 1)))
			)
		pts[12] = pts[0]
		_moths.append({"pts": pts, "ms": randf_range(1.8, 2.8)})


func _process(delta: float) -> void:
	_t += delta
	_tick += delta
	if _tick >= 1.0:
		_tick -= 1.0
		# (None drifting about with reduced motion.)
		if _flies.size() < 5 and randf() < 0.35 and Settings.motion_ok():
			_flies.append(_new_fly())
	for f: Dictionary in _flies:
		f["age"] += delta
	_flies = _flies.filter(func(f: Dictionary) -> bool: return f["age"] < f["ms"])
	queue_redraw()


func _new_fly() -> Dictionary:
	var hue: String = ["", "", "teal", "rose"][randi() % 4]
	var x := randf_range(4, 150)
	var y := randf_range(84, 124)
	var pts: Array = [Vector2(x, y)]
	var rises := randf() < 0.08
	var ms := randf_range(30, 40) if rises else randf_range(9, 15)
	var glow: Array = [0.0]
	if rises:
		for k in range(1, 6):
			pts.append(Vector2(x + randf_range(-3, 3), y - k * randf_range(18, 26)))
		glow += [1.0, 0.9, 0.8, 0.8, 0.8]
	else:
		for k in 5:
			x += randf_range(-14, 14)
			y = clampf(y + randf_range(-7, 7), 76, 130)
			pts.append(Vector2(x, y))
		for k in 4:
			glow += [randf_range(0.75, 1.0), randf_range(0.05, 0.3)]
	glow.append(0.0)
	return {"hue": hue, "pts": pts, "glow": glow, "ms": ms, "age": 0.0}


## Along evenly spaced keyframes, eased in and out between each pair (the Web Animations `ease-in-out`).
static func _along(keys: Array, k: float) -> Variant:
	var n := keys.size() - 1
	var at := clampf(k, 0.0, 1.0) * n
	var i := mini(int(at), n - 1)
	var e := at - i
	e = e * e * (3.0 - 2.0 * e)
	return lerp(keys[i], keys[i + 1], e)


func _draw() -> void:
	for f: Dictionary in _flies:
		var k: float = f["age"] / f["ms"]
		var p: Vector2 = (_along(f["pts"], k) as Vector2).round()
		var a: float = _along(f["glow"], k)
		var c: Array = HUES[f["hue"]]
		var glow: Color = c[1]
		glow.a *= a
		for d: Vector2 in AROUND:
			draw_rect(Rect2(p + d, Vector2.ONE), glow)
		draw_rect(Rect2(p, Vector2.ONE), Color(c[0], a))
	for m: Dictionary in _moths:
		var k: float = fmod(_t, m["ms"]) / m["ms"]
		var pts: Array = m["pts"]
		var at: float = k * 12.0
		var i := mini(int(at), 11)
		var p: Vector2 = (pts[i] as Vector2).lerp(pts[i + 1], at - i).round()
		draw_rect(Rect2(p, Vector2.ONE), Palette.CREAM)
