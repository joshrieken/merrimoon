class_name TitleDrop
extends RefCounted
## The title drifting into place (owner, 2026-12-09): once the arrival's shuttle is back in the ark's bay, each
## letter of the name comes out of the bay in turn (STAGGER apart) and drifts slowly into its place, growing to full
## size, a gold rim fading as it settles, a soft blip as it lands. Home draws it in place of the title's fade until
## every letter has landed (`done`), then the subtitle fades in as usual. The letters are the title picture's
## columns between its gaps.

const TITLE: Texture2D = preload("res://art/title/title.png")
## A letter out of the bay every STAGGER seconds, each taking DRIFT seconds to settle (owner, 2026-12-09: "sort of
## drift into place slowly").
const STAGGER := 0.32
const DRIFT := 3.4
## The soft blip each letter makes as it settles, a step up a pentatonic scale each, quiet (owner, 2026-12-09:
## a subtle noise that matches the rest).
const NOTES := [1.0, 1.122, 1.26, 1.498, 1.682, 2.0, 2.245, 2.52, 2.997]

## Where the letters come out (lake coordinates): the ark's bay.
var emitter: Callable
var _start := INF
var _out := 0
var _letters: Array = []
var _t := 0.0
var done := false


func _init(from: Callable, title: Texture2D) -> void:
	emitter = from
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


static func _empty(img: Image, x: int) -> bool:
	for y in img.get_height():
		if img.get_pixel(x, y).a > 0.05:
			return false
	return true


## Starts the letters coming out now.
func start() -> void:
	_start = _t


func started() -> bool:
	return _start < INF


func step(delta: float) -> void:
	_t += delta
	if not started():
		return
	var from: Vector2 = emitter.call() if emitter.is_valid() else Vector2(160, 40)
	while _out < _letters.size() and _t - _start >= _out * STAGGER:
		var l: Dictionary = _letters[_out]
		l["from"] = from
		l["at"] = _t
		_out += 1
	for i in _letters.size():
		var l: Dictionary = _letters[i]
		if l["at"] != INF and not l.get("landed", false) and _t - float(l["at"]) >= DRIFT * 0.92:
			l["landed"] = true
			Sfx.play("blip", 0.0, float(NOTES[mini(i, NOTES.size() - 1)]), -8.0)
	done = _letters.all(func(l: Dictionary) -> bool: return l["at"] != INF and _t - float(l["at"]) >= DRIFT)


## Each letter that's out, drifting from the bay into its slot of the title at (x, top), with the title's own
## depth under it (Home's passes: by night a purple extrusion, by day pale).
func draw(c: CanvasItem, tex: Texture2D, x: float, top: float, day: bool) -> void:
	var h := float(tex.get_height())
	var col := Palette.DAY_TITLE if day else Palette.INK
	for i in _letters.size():
		var l: Dictionary = _letters[i]
		if l["at"] == INF:
			continue
		var k := clampf((_t - float(l["at"])) / DRIFT, 0.0, 1.0)
		var slot := Vector2(x + float(l["x"]), top)
		var from: Vector2 = l["from"] - Vector2(float(l["w"]) / 2.0, h / 2.0)
		# Slow out and slower in (an ease out), on a gentle bow upward, swaying a little side to side as it goes
		# and still once it's there.
		var e := 1.0 - pow(1.0 - k, 3.0)
		var at := from.lerp(slot, e)
		at.y -= sin(k * PI) * 10.0
		at.x += sin(k * TAU * 1.5 + float(i)) * 2.0 * (1.0 - e)
		var src := Rect2(float(l["x"]), 0, float(l["w"]), h)
		var a := minf(1.0, k * 4.0)
		# Out of the bay small, growing to full size as it settles; scaled about its middle.
		var sc := lerpf(0.3, 1.0, smoothstep(0.0, 0.9, k))
		var size := src.size * sc
		c.draw_set_transform(at + src.size / 2.0)
		var place := -size / 2.0
		# A gold rim a pixel out that fades as it settles.
		var glow := 1.0 - smoothstep(0.55, 1.0, k)
		if glow > 0.0:
			for d: Vector2 in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]:
				c.draw_texture_rect_region(tex, Rect2(place + d, size), src, Color(Palette.GOLD, 0.7 * glow * a))
		for dy: int in [3, 2, 1]:
			var ex := Palette.WINDOW_HOVER if dy < 3 else Palette.WINDOW
			if day:
				ex = Color(Palette.WHITE, 0.75 if dy < 3 else 0.4)
			c.draw_texture_rect_region(tex, Rect2(place + Vector2(0, dy * sc), size), src, Color(ex, ex.a * a))
		c.draw_texture_rect_region(tex, Rect2(place, size), src, Color(col.lerp(Palette.GOLD, 0.5 * glow), a))
		c.draw_set_transform(Vector2.ZERO)


## The title standing still (Home's, as the prototype's): a faint ghost below by night, the 3-pixel extrusion, the
## letters; the band of moonlight passing (`shine` 0..1, -1 off; a `blast` when the letters have landed: wider and
## brighter); the sparkles ({at, t, big}).
static func draw_still(
	c: CanvasItem, tex: Texture2D, x: float, top: float, day: bool, shine: float, sparkles: Array, blast := false
) -> void:
	var size := 34
	var w := float(tex.get_width())
	if not day:
		c.draw_texture(tex, Vector2(x, top + 4), Color(Palette.TITLE_GLOW, 0.12))
	for dy: int in [3, 2, 1]:
		var ex := Palette.WINDOW_HOVER if dy < 3 else Palette.WINDOW
		if day:
			ex = Color(Palette.WHITE, 0.75 if dy < 3 else 0.4)
		c.draw_texture(tex, Vector2(x, top + dy), ex)
	c.draw_texture(tex, Vector2(x, top), Palette.DAY_TITLE if day else Palette.INK)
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
