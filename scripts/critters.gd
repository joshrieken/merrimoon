class_name Critters
extends Node2D
## Critters on the lake (the prototype's hooks.js critters). By night: fireflies over the reeds and the pier, up
## to five, one more now and then (a chance each second), each drifting between a few points and glowing on and
## off before it goes out; about one in twelve rises slowly up past the hills and stays a while as one more
## star. Two moths loop round the pier lantern on wobbly circles. By day (DayNight): now and then a flock of
## three to five birds crosses the sky (swifts, Stillglass's pale ribbon-tails with their streamers, or lamp
## finches with a glowing heart), flapping and gliding each on its own rhythm along a level, swooping, climbing
## or waving path, now and then a loop; and a duck paddles slowly across far out. Their own clock, so the pause
## menu stops them; none set off with reduced motion.

const HUES := {
	"": [Palette.FIREFLY, Color(Palette.FIREFLY_GLOW, 0.35)],
	"teal": [Palette.EYE, Color(Palette.GLOW, 0.35)],
	"rose": [Palette.FLOWER, Color(Palette.PINK, 0.35)],
}
const LANTERN := Vector2(91, 99)

## A fly's glow: the four pixels round it.
const AROUND: Array[Vector2] = [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]

## A bird's three frames, seen from the side as it flies across (owner, 2026-12-09: the old front-on Vs looked odd
## flying sideways), facing right: the body with its head and beak forward and tail behind, and the wing raised,
## swept down, or held out level.
## (The tail runs on from the body in a line, a small flick down at its end: a corner-to-corner tail pixel read as
## a speck apart from the bird; owner, 2026-12-09.)
const BODY: Array[Vector2i] = [
	Vector2i(-1, 3),
	Vector2i(-1, 2),
	Vector2i(0, 2),
	Vector2i(1, 2),
	Vector2i(2, 2),
	Vector2i(3, 2),
	Vector2i(4, 2),
	Vector2i(5, 1),
	Vector2i(5, 2),
	Vector2i(6, 2)
]
const UP: Array[Vector2i] = BODY + [Vector2i(3, 1), Vector2i(2, 0), Vector2i(3, 0)]
const DOWN: Array[Vector2i] = BODY + [Vector2i(3, 3), Vector2i(2, 4), Vector2i(3, 4)]
const FLAT: Array[Vector2i] = BODY + [Vector2i(2, 1), Vector2i(3, 1)]
## The ribbon-tail's streamers (Stillglass's own pale bird): trailing level from its tail, curving down at the tip.
const TAIL: Array[Vector2i] = [
	Vector2i(-2, 3), Vector2i(-3, 3), Vector2i(-4, 3), Vector2i(-5, 3), Vector2i(-6, 4), Vector2i(-7, 4)
]
## A flock's whole flight stays above the hills.
const HILLS := 72.0
const SPREAD := 11.0

var _flies: Array = []
var _moths: Array = []
var _flocks: Array = []
var _ducks: Array = []
var _next_flock := randf_range(4.0, 9.0)
var _next_duck := randf_range(15.0, 40.0)
var _t := 0.0
var _tick := 0.0

## The duck's own canvas, placed behind the lake's reeds layer (the posts in the water) once the lake is built.
var _duck_node := Node2D.new()


func _ready() -> void:
	_duck_node.draw.connect(_draw_ducks)
	_place_duck.call_deferred()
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


func _place_duck() -> void:
	var main := get_parent()
	main.add_child(_duck_node)
	main.move_child(_duck_node, (main.get("_layer")["reeds"] as Node).get_index())


func _process(delta: float) -> void:
	_t += delta
	_duck_node.queue_redraw()
	_tick += delta
	if _tick >= 1.0:
		_tick -= 1.0
		# (None drifting about with reduced motion.)
		# (None out in the rain or a storm.)
		var wet := Weather.amount("rain") + Weather.amount("storm")
		if _flies.size() < 5 and randf() < 0.35 and Settings.motion_ok() and not DayNight.day and wet < 0.3:
			_flies.append(_new_fly())
	if DayNight.day and Settings.motion_ok():
		_next_flock -= delta
		_next_duck -= delta
		if _next_flock <= 0.0:
			_next_flock = randf_range(12.0, 28.0)
			# Birds stay in out of bad weather.
			if Weather.overcast() < 0.4:
				_flocks.append(_new_flock())
		if _next_duck <= 0.0:
			_next_duck = randf_range(40.0, 90.0)
			var ltr := randf() < 0.5
			# Across the whole screen, however wide, at the same pace as across the picture's 344.
			var view := Screen.rect()
			_ducks.append(
				{
					"dab": randf() * 7.0,
					"age": 0.0,
					"ms": randf_range(55.0, 80.0) * (view.size.x + 24.0) / 344.0,
					"from": view.position.x - 12.0,
					"to": view.end.x + 12.0,
					"ltr": ltr,
					"y": float(randi_range(103, 109))
				}
			)
	for f: Dictionary in _flocks + _ducks:
		f["age"] += delta
	_flocks = _flocks.filter(func(f: Dictionary) -> bool: return f["age"] < f["ms"])
	_ducks = _ducks.filter(func(f: Dictionary) -> bool: return f["age"] < f["ms"])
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
## The way a flock crosses: its rise or dip at t (0 to 1) along the way, and a sideways step in a loop.
static func _path(kind: String, t: float) -> Vector2:
	match kind:
		"swoop":
			return Vector2(0, sin(t * PI) * 22.0)
		"climb":
			return Vector2(0, -t * 30.0 + sin(t * PI * 4.0) * 1.5)
		"wave":
			return Vector2(0, sin(t * TAU) * 9.0)
	return Vector2(0, sin(t * PI * 3.0) * 2.0)


func _new_flock() -> Dictionary:
	# (No loop-the-loops: side-on, a flock looping read as a strange swirl; owner, 2026-12-09.)
	var kind: String = ["level", "swoop", "climb", "wave"].pick_random()
	# Flattened to fit between the top of the sky and the hills.
	var lo := 0.0
	var hi := 0.0
	for k in 41:
		var dy := _path(kind, k / 40.0).y
		lo = minf(lo, dy)
		hi = maxf(hi, dy)
	var top := 8.0
	var fit := clampf((HILLS - top) / (hi - lo + SPREAD * 2.0), 0.2, 1.0)
	var y_min := top - (lo - SPREAD) * fit
	var y_max := maxf(y_min, HILLS - (hi + SPREAD) * fit)
	var r := randf()
	var species := "swift" if r < 0.55 else ("ribbon" if r < 0.775 else "finch")
	var birds: Array = []
	var n := randi_range(3, 5)
	for i in mini(n, 3) if species == "ribbon" else n:
		var half := randf_range(0.17, 0.26)
		var slots: Array = []
		for j in randi_range(3, 9):
			slots.append_array([UP, DOWN])
		for j in randi_range(3, 9):
			slots.append(FLAT)
		var wander: Array = [Vector2.ZERO]
		for j in 3:
			wander.append(Vector2(randf_range(-2.5, 2.5), randf_range(-2.0, 2.0)))
		wander.append(Vector2.ZERO)
		(
			birds
			. append(
				{
					"at":
					Vector2(-i * randf_range(7.0, 10.0), (1 if i % 2 else -1) * ceili(i / 2.0) * randf_range(3.0, 5.0)),
					"half": half,
					"slots": slots,
					"phase": randf() * slots.size() * half,
					"wander": wander,
					"wms": randf_range(4.0, 7.0),
					"tail_ms": randf_range(0.9, 1.3),
				}
			)
		)
	# Across the whole screen, however wide (owner, 2026-12-08: they vanished short of the left edge): from just
	# past one edge till the last bird (up to ~50 px behind the lead) is past the other, at the same speed as across
	# the picture's 360.
	var view := Screen.rect()
	var span := view.size.x + 80.0
	return {
		"age": 0.0,
		"ms": randf_range(16.0, 26.0) * span / 360.0,
		"from": view.position.x - 20.0,
		"span": span,
		"ltr": randf() < 0.5,
		"kind": kind,
		"fit": fit,
		"y0": randf_range(y_min, y_max),
		"species": species,
		"birds": birds
	}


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
		var p: Vector2 = _along(f["pts"], k)
		var a: float = _along(f["glow"], k)
		var c: Array = HUES[f["hue"]]
		var glow: Color = c[1]
		glow.a *= a
		for d: Vector2 in AROUND:
			draw_rect(Rect2(p + d, Vector2.ONE), glow)
		draw_rect(Rect2(p, Vector2.ONE), Color(c[0], a))
	for fl: Dictionary in _flocks:
		_draw_flock(fl)
	if DayNight.k >= 0.5:
		return
	for m: Dictionary in _moths:
		var k: float = fmod(_t, m["ms"]) / m["ms"]
		var pts: Array = m["pts"]
		var at: float = k * 12.0
		var i := mini(int(at), 11)
		var p: Vector2 = (pts[i] as Vector2).lerp(pts[i + 1], at - i)
		draw_rect(Rect2(p, Vector2.ONE), Palette.CREAM)


func _draw_flock(fl: Dictionary) -> void:
	var t: float = fl["age"] / fl["ms"]
	var ltr: bool = fl["ltr"]
	var step := _path(fl["kind"], t) * Vector2(1.0, fl["fit"])
	var from: float = fl["from"]
	var span: float = fl["span"]
	var x := (from + t * span + step.x) if ltr else (from + span - 40.0 - t * span - step.x)
	var lead := Vector2(x, fl["y0"] + step.y)
	var species: String = fl["species"]
	var col: Color = {"swift": Palette.BIRD, "ribbon": Palette.BIRD_RIBBON, "finch": Palette.FINCH}[species]
	for b: Dictionary in fl["birds"]:
		var slots: Array = b["slots"]
		var half: float = b["half"]
		var slot := int(fmod(fl["age"] + b["phase"], slots.size() * half) / half) % slots.size()
		var frame: Array = slots[slot]
		var wob: Vector2 = _along(b["wander"], fmod(fl["age"], b["wms"]) / b["wms"])
		var off: Vector2 = b["at"] + wob
		var at := lead + Vector2(off.x if ltr else -off.x, off.y)
		var dots: Array = frame.duplicate()
		if species == "ribbon":
			var bob := roundf(lerpf(1.0, -1.5, (1.0 - cos(fmod(fl["age"], b["tail_ms"]) / b["tail_ms"] * TAU)) / 2.0))
			for p: Vector2i in TAIL:
				_dot(at, p + Vector2i(0, int(bob)), ltr, Color(Palette.BIRD_TAIL, 0.85))
		for p: Vector2i in dots:
			_dot(at, p, ltr, col)
		if species == "finch":
			_dot(at, Vector2i(2, 2), ltr, Palette.FINCH_HEART)


## One of a bird's pixels, mirrored when it flies left.
func _dot(at: Vector2, p: Vector2i, ltr: bool, col: Color) -> void:
	draw_rect(Rect2(at + Vector2(p.x if ltr else 4 - p.x, p.y), Vector2.ONE), col)


## The duck, on its own node behind the reeds' layer (owner, 2026-12-09: it swam in front of the posts standing in
## the water, though it's further out).
func _draw_ducks() -> void:
	for d: Dictionary in _ducks:
		var k: float = d["age"] / d["ms"]
		# Gliding, not stepping a whole art pixel at a time (CLAUDE.md "The look").
		var x := lerpf(d["from"], d["to"], k) if d["ltr"] else lerpf(d["to"], d["from"], k)
		var s := 1.0 if d["ltr"] else -1.0
		# Riding the swell (a gentle bob), and now and then a dabble: head down into the water, tail up, a ring
		# spreading where the head went in.
		var age: float = d["age"]
		var bob := 0.5 * sin(age * 2.3) if Settings.motion_ok() else 0.0
		var at := Vector2(x, d["y"] + bob)
		var dk := fmod(age + float(d.get("dab", 0.0)), 7.0)
		var dip := clampf(minf(dk / 0.3, (1.6 - dk) / 0.3), 0.0, 1.0) if dk < 1.6 and Settings.motion_ok() else 0.0
		# Stillglass's own water-bird (owner, 2026-12-09: more detail, and not an Earth duck): a rounded violet body
		# with a lighter wing, two long glowing tail plumes, a dark head with a glowing eye and a teal crest curling
		# forward, a pale gold bill, a soft light on its chest, a waterline.
		var head_y := -2.0 + 4.0 * dip
		for part: Array in [
			[-7, 4, 4, 1, Color(Palette.WHITE, 0.45)],
			[-3, 3, 2, 1, Color(Palette.WHITE, 0.45)],
			[-4, -2 - dip, 1, 1, Color(Palette.GLOW, 0.6)],
			[-3, -1 - dip, 2, 1, Color(Palette.GLOW, 0.75)],
			[-1, 0 - dip, 1, 1, Color(Palette.GLOW, 0.85)],
			[-3, 1, 2, 1, Color(Palette.GLOW, 0.45)],
			[1, 0, 5, 1, Palette.FRAME_DIM],
			[0, 1, 7, 2, Palette.FRAME_DIM],
			[1, 3, 6, 1, Palette.FRAME_DIM],
			[1, 1, 4, 1, Palette.CLOAK_LIT],
			[6, 1, 1, 1, Color(Palette.GLOW, 0.7)],
			[6, head_y + 2.0, 1, 1, Palette.DEEP_NIGHT],
			[6, head_y, 2, 2, Palette.DEEP_NIGHT],
			[7, head_y, 1, 1, Palette.GLOW],
			[6, head_y - 1.0, 1, 1, Palette.GLOW],
			[7, head_y - 2.0, 2, 1, Palette.GLOW],
			[8, head_y + 1.0, 2, 1, Palette.GOLD],
			[-1, 4, 9, 1, Color(Palette.WHITE, 0.3)]
		]:
			var px := float(part[0]) if s > 0.0 else -float(part[0]) - float(part[2]) + 1.0
			_duck_node.draw_rect(Rect2(at + Vector2(px, part[1]), Vector2(part[2], part[3])), part[4])
		if dk > 0.3 and dk < 1.9 and Settings.motion_ok():
			var r := (dk - 0.3) / 1.6
			var hx := 7.0 if s > 0.0 else -7.0
			for side: float in [-1.0, 1.0]:
				_duck_node.draw_rect(
					Rect2(at + Vector2(hx + side * (1.0 + 4.0 * r) - 0.5, 3), Vector2(2, 1)),
					Color(Palette.WHITE, 0.5 * (1.0 - r))
				)
