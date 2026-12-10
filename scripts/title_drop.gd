class_name TitleDrop
extends RefCounted
## The title coming out of the shuttle's trail (owner, 2026-12-09): after the arrival's lift-off, as the shuttle
## climbs back to the ark, each letter of the name comes out of its trail in turn (SPACING apart along it) and drifts
## up, way past its place, out over the top of the screen; once the shuttle is back in the ark's bay (`land`), they
## fall into place one after another (owner, 2026-12-09: "land in place after the shuttle gets into the bay", "fly way
## up then fall into place instead of falling into place from below").
## Each letter its own way (owner, 2026-12-10: "be more creative ... it's a bit too uniform"): some swing wide or
## corkscrew on the way up, each waits at its own height, they land from the middle out at uneven gaps, and each
## comes down in one of four ways: a drop with bounces, a flutter like a leaf, a spin, or a spring past its place
## and back. All of it eases into place (standing rule: animations blend).
## The music starts with the first. Home draws it in place of the title's fade until every letter has landed
## (`done`), then the subtitle fades in as usual. The letters are the title picture's columns between its gaps.

const TITLE: Texture2D = preload("res://art/title/title.png")
## Out of the trail evenly along the shuttle's climb (owner, 2026-12-09: equidistant as it goes up, not bunched at
## its end): a letter each SPACING units it travels from the start, then each slowly into place, growing.
const SPACING := 7.0
## How slowly a letter flies up before the landing (seconds to get most of the way, about), how far above its place
## it waits (out of sight over the top, about); each letter's own are near these.
const DRIFT := 1.8
const HANG := -46.0
## The ways down, and how long each takes.
const FALLS := ["drop", "flutter", "spin", "spring"]
const FALL_SECS := {"drop": 1.2, "flutter": 1.9, "spin": 1.4, "spring": 1.3}
## The soft blip each letter makes as it first lands, a step up a pentatonic scale each, quiet (owner, 2026-12-09:
## a subtle noise that matches the rest).
const NOTES := [1.0, 1.122, 1.26, 1.498, 1.682, 2.0, 2.245, 2.52, 2.997]

## Where a letter comes out: the shuttle's engine now (lake coordinates), or Vector2.INF once it's gone.
var emitter: Callable
var _start := INF
## Where the trail was last seen, for letters coming out after the shuttle has gone into the ark.
var _last_from := Vector2(160, -20)
## How far the shuttle has gone since the letters started, and how many are out.
var _travelled := 0.0
var _out := 0
var _letters: Array = []
var _t := 0.0
## When the landing began (INF until the shuttle is in the bay).
var _land := INF
var done := false
## (The same every time: each letter's ways are picked from a fixed seed.)
var _rng := RandomNumberGenerator.new()


func _init(from: Callable, title: Texture2D) -> void:
	emitter = from
	_rng.seed = 20261210
	var img := title.get_image()
	if img.is_compressed():
		img.decompress()
	var x := 0
	var w := img.get_width()
	while x < w:
		while x < w and _empty(img, x):
			x += 1
		var x0 := x
		while x < w and not _empty(img, x):
			x += 1
		if x > x0:
			_letters.append({"x": x0, "w": x - x0, "from": Vector2.INF, "at": INF})
	_give_ways()


## Each letter's own rise, wait and fall, and the order they land in: from the middle out, at uneven gaps.
func _give_ways() -> void:
	var n := _letters.size()
	var falls: Array = []
	for i in n:
		falls.append(FALLS[i % FALLS.size()])
	_shuffle(falls)
	var mid := (n - 1) / 2.0
	var order: Array = range(n)
	order.sort_custom(func(a: int, b: int) -> bool: return absf(a - mid) + a * 0.01 < absf(b - mid) + b * 0.01)
	var wait := 0.0
	for rank in n:
		var l: Dictionary = _letters[order[rank]]
		l["land_after"] = wait
		wait += _rng.randf_range(0.07, 0.24)
	for i in n:
		var l: Dictionary = _letters[i]
		l["fall"] = falls[i]
		l["secs"] = FALL_SECS[falls[i]] * _rng.randf_range(0.9, 1.15)
		l["drift"] = DRIFT * _rng.randf_range(0.7, 1.3)
		l["hang"] = Vector2(_rng.randf_range(-14.0, 14.0), HANG + _rng.randf_range(-10.0, 8.0))
		# On the way up: a swing to one side or the other, sometimes a corkscrew loop, a turn or so of spin.
		l["sway"] = _rng.randf_range(2.0, 8.0) * (1.0 if _rng.randf() < 0.5 else -1.0)
		l["sway_hz"] = _rng.randf_range(0.6, 1.4)
		l["loop"] = _rng.randf_range(4.0, 7.0) if _rng.randf() < 0.4 else 0.0
		l["spin"] = _rng.randf_range(-1.2, 1.2) * TAU
		l["phase"] = _rng.randf() * TAU


func _shuffle(a: Array) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var tmp: Variant = a[i]
		a[i] = a[j]
		a[j] = tmp


static func _empty(img: Image, x: int) -> bool:
	for y in img.get_height():
		if img.get_pixel(x, y).a > 0.05:
			return false
	return true


## Starts the letters coming out now.
func start() -> void:
	_start = _t


## The shuttle is in the bay: the letters settle into place, one after another.
func land() -> void:
	if _land == INF:
		_land = _t


func started() -> bool:
	return _start < INF


func step(delta: float) -> void:
	_t += delta
	var now: Vector2 = emitter.call() if emitter.is_valid() else Vector2.INF
	if started() and now != Vector2.INF and _out > 0:
		_travelled += now.distance_to(_last_from)
	if now != Vector2.INF:
		_last_from = now
	if not started():
		return
	# The next letter once the shuttle has gone SPACING further (the first at once); any left when it's gone, out
	# from its last place.
	while _out < _letters.size() and (_out == 0 or _travelled >= _out * SPACING or now == Vector2.INF):
		var l: Dictionary = _letters[_out]
		l["from"] = _last_from
		l["at"] = _t
		_out += 1
	for i in _letters.size():
		var l: Dictionary = _letters[i]
		if l["at"] != INF and not l.get("landed", false) and _settle(i) >= 1.0:
			l["landed"] = true
			Sfx.play("blip", 0.0, float(NOTES[mini(i, NOTES.size() - 1)]), -8.0)
	done = _letters.all(func(l: Dictionary) -> bool: return l.get("landed", false))


## How far letter `i` has settled into place (0 until the landing reaches it, 1 once it's there).
func _settle(i: int) -> float:
	if _land == INF:
		return 0.0
	var l: Dictionary = _letters[i]
	var start := maxf(_land + float(l["land_after"]), float(l["at"]) + 0.6)
	return clampf((_t - start) / float(l["secs"]), 0.0, 1.0)


## Each letter that's out, flying up from where it came out to wait high over its slot of the title at (x, top),
## then falling in, with the title's own depth under it (Home's passes: by night a purple extrusion, by
## day pale; `day` 0 to 1 blends them).
func draw(c: CanvasItem, tex: Texture2D, x: float, top: float, day: float) -> void:
	var h := float(tex.get_height())
	var col := Palette.INK.lerp(Palette.DAY_TITLE, day)
	for i in _letters.size():
		var l: Dictionary = _letters[i]
		if l["at"] == INF:
			continue
		var age := _t - float(l["at"])
		var slot := Vector2(x + float(l["x"]), top)
		var from: Vector2 = l["from"] - Vector2(float(l["w"]) / 2.0, h / 2.0)
		# Flying up: easing out toward its own spot high over its place, swinging to one side and back, some
		# corkscrewing (a loop that shrinks as it slows), turning as it goes.
		var d := 1.0 - exp(-age / float(l["drift"]))
		var hang := from.lerp(slot + Vector2(l["hang"]), d)
		var ph: float = l["phase"]
		hang.x += sin(age * TAU * float(l["sway_hz"]) * 0.5) * float(l["sway"]) * (1.0 - d)
		var loop: float = l["loop"] * (1.0 - d)
		hang += Vector2(cos(age * 5.0 + ph), sin(age * 5.0 + ph)) * loop
		hang.y += sin(age * 2.3 + ph) * 1.5 * d
		var turn: float = float(l["spin"]) * d
		# Falling in, its own way: `e` how far down (0 waiting, 1 in place), `off` and `rot` on top, both 0 at the
		# end, and `pop` a little extra size that settles to nothing.
		var s := _settle(i)
		var e := 0.0
		var off := Vector2.ZERO
		var rot := 0.0
		var pop := 0.0
		match l["fall"]:
			"drop":
				# Gathering speed, then two bounces, each lower.
				e = minf(1.0, pow(s / 0.6, 2.0))
				if s > 0.6:
					var b := (s - 0.6) / 0.4
					off.y = -absf(sin(b * TAU)) * 4.0 * (1.0 - b)
			"flutter":
				# Drifting down slowly, swinging side to side and rocking, the swings dying away.
				e = 1.0 - pow(1.0 - s, 2.2)
				var sw := sin(s * TAU * 2.0) * (1.0 - s)
				off.x = sw * 9.0
				rot = sw * 0.35
			"spin":
				# A turn and a half on the way down, slowing into place, a little big as it arrives.
				e = 1.0 - pow(1.0 - s, 3.0)
				rot = TAU * 1.5 * pow(1.0 - s, 2.0)
				pop = 0.25 * sin(clampf((s - 0.6) / 0.4, 0.0, 1.0) * PI)
			"spring":
				# Down fast, past its place, and back on a spring.
				e = minf(1.0, pow(s / 0.45, 2.0))
				if s > 0.45:
					var u := (s - 0.45) / 0.55
					off.y = 5.0 * sin(u * TAU * 1.5) * exp(-u * 4.0)
		var at := hang.lerp(slot, e) + off
		# (The spin it went up with comes off as it falls.)
		rot += turn * (1.0 - e)
		var src := Rect2(float(l["x"]), 0, float(l["w"]), h)
		var a := minf(1.0, age * 2.0)
		# Out of the trail small, most of its size as it drifts, full size as it settles; scaled about its middle.
		var sc := lerpf(lerpf(0.3, 0.8, d), 1.0, e) + pop
		var size := src.size * sc
		c.draw_set_transform(at + src.size / 2.0, rot)
		var place := -size / 2.0
		# A gold rim a pixel out while it's on its way, fading as it settles.
		var glow := 1.0 - e
		if glow > 0.0:
			for o: Vector2 in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]:
				c.draw_texture_rect_region(tex, Rect2(place + o, size), src, Color(Palette.GOLD, 0.7 * glow * a))
		for dy: int in [3, 2, 1]:
			var ex := _depth(dy, day)
			c.draw_texture_rect_region(tex, Rect2(place + Vector2(0, dy * sc), size), src, Color(ex, ex.a * a))
		c.draw_texture_rect_region(tex, Rect2(place, size), src, Color(col.lerp(Palette.GOLD, 0.5 * glow), a))
		c.draw_set_transform(Vector2.ZERO)


## The title standing still (Home's, as the prototype's): a faint ghost below by night, the 3-pixel extrusion, the
## letters; the band of moonlight passing (`shine` 0..1, -1 off; a `blast` when the letters have landed: wider and
## brighter); the sparkles ({at, t, big}). `day` 0 to 1 blends night's look into day's.
static func draw_still(
	c: CanvasItem, tex: Texture2D, x: float, top: float, day: float, shine: float, sparkles: Array, blast := false
) -> void:
	var size := 34
	var w := float(tex.get_width())
	if day < 1.0:
		c.draw_texture(tex, Vector2(x, top + 4), Color(Palette.TITLE_GLOW, 0.12 * (1.0 - day)))
	for dy: int in [3, 2, 1]:
		c.draw_texture(tex, Vector2(x, top + dy), _depth(dy, day))
	c.draw_texture(tex, Vector2(x, top), Palette.INK.lerp(Palette.DAY_TITLE, day))
	# The band of moonlight: the letters lit gold as it passes, left to right (style.css title-shimmer), in
	# three steps out from its middle, two pixels at a time.
	if shine >= 0.0:
		var band := x - 20.0 + (w + 40.0) * ease(shine, -2.0)
		var fade := 1.0 if shine < 0.9 else (1.0 - shine) / 0.1
		for cx in range(0, int(w), 2):
			var k := ceilf(clampf(1.0 - absf(x + cx + 1.0 - band) / (28.0 if blast else 16.0), 0.0, 1.0) * 3.0) / 3.0
			if k > 0.0:
				c.draw_texture_rect_region(
					tex,
					Rect2(x + cx, top, 2, tex.get_height()),
					Rect2(cx, 0, 2, tex.get_height()),
					Color(
						(Palette.CREAM if blast else Palette.GOLD).lerp(Palette.WHITE if blast else Palette.CREAM, k),
						(1.0 if blast else 0.85) * k * fade
					)
				)
	# The sparkles: a little four-point star growing, turning and gone in a second (style.css title-twinkle).
	for sp: Dictionary in sparkles:
		var t: float = sp["t"]
		var g := t / 0.4 if t < 0.4 else 1.0 - (t - 0.4) / 0.6
		var big: bool = sp.get("big", false)
		var arm := roundi(g * (16.0 if big else 3.0))
		if arm <= 0:
			continue
		var spot: Vector2 = sp["at"]
		var at := (Vector2(x, top + 27 - size * 0.8) + Vector2(w, size * 0.9) * spot).round()
		# The landing's big flash (owner, 2026-12-09: bigger and brighter): a white core, long rays, short diagonals.
		var col := Color(Palette.WHITE if big else Palette.GOLD, (1.0 if big else 0.9) * g)
		var core := (3 if big else 1) if arm > 1 else 0
		c.draw_rect(
			Rect2(at - Vector2(core, core), Vector2(1 + 2 * core, 1 + 2 * core)),
			Color(Palette.WHITE if big else Palette.CREAM, 0.95 * g)
		)
		for d: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
			for k in range(1 + core, arm + 1):
				var fade := 1.0 - 0.5 * float(k) / arm
				# (The big one's rays rimmed in gold either side, so they stand out on a pale sky.)
				if big and k < arm - 1:
					var side := Vector2(d.y, d.x)
					c.draw_rect(Rect2(at + d * k + side, Vector2(1, 1)), Color(Palette.GOLD, 0.7 * g * fade))
					c.draw_rect(Rect2(at + d * k - side, Vector2(1, 1)), Color(Palette.GOLD, 0.7 * g * fade))
				c.draw_rect(Rect2(at + d * k, Vector2(1, 1)), Color(col, col.a * fade))
		if big:
			for d: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
				for k in range(core, arm * 2 / 3 + 1):
					c.draw_rect(Rect2(at + d * k, Vector2(1, 1)), Color(Palette.GOLD, 0.85 * g))


## The extrusion's color `dy` pixels under the letters: purple by night, pale by day, blended by `day`.
static func _depth(dy: int, day: float) -> Color:
	var night := Palette.WINDOW_HOVER if dy < 3 else Palette.WINDOW
	return night.lerp(Color(Palette.WHITE, 0.75 if dy < 3 else 0.4), day)
