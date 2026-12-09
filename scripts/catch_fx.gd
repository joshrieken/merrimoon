class_name CatchFx
## A catch made fun (owner, 2026-12-08: "punchier and more fun, dance the fish around"): the fish's flight into
## the bucket with a flip and a spin, the practice catch's little dance off the hook (three hops, turning round on
## each, a spin on the last, then a dive into the bucket), the bursts of sparkles, and the pop of the catch's
## name (in big, a bounce back, settled).


## A trip's fish in flight from the water to the bucket (hooks.js reelIn, then a flip and a spin at the top):
## [position, scale, rotation in degrees].
static func flight_pose(f: Dictionary, mouth: Vector2) -> Array:
	var k: float = minf(1.0, f["t"] / f["dur"])
	var e := 2.0 * k * k if k < 0.5 else 1.0 - pow(-2.0 * k + 2.0, 2.0) / 2.0
	var a: Vector2 = f["from"]
	var c := Vector2((a.x + mouth.x) / 2.0 + 14.0, 22.0)
	var at := a.lerp(c, e).lerp(c.lerp(mouth, e), e)
	var w: float = f["w"]
	var wiggle := sin(k * (28.0 - 8.0 * w)) * (18.0 + 14.0 * w) * (1.0 - k * 0.5)
	# Over the top: a whole turn, and bigger for a moment.
	var spin := 360.0 * smoothstep(0.3, 0.68, k)
	var big := 1.0 + 0.35 * sin(PI * clampf((k - 0.25) / 0.5, 0.0, 1.0))
	return [at, (0.75 + 0.6 * w) * big, -90.0 + wiggle + spin]


## The practice catch dancing off the hook over `k` (0..1), from the rod tip `from` into the bucket's mouth `to`:
## [position, facing (1 or -1), rotation in degrees, squash (scale)].
static func dance_pose(k: float, from: Vector2, to: Vector2) -> Array:
	# (Owner, 2026-12-09: over to above the bucket, its little dance there, then down into it.) First a swing from
	# the rod tip to a spot just above the bucket's mouth...
	var over := to + Vector2(0, -12)
	if k < 0.3:
		var u := smoothstep(0.0, 1.0, k / 0.3)
		var peak := Vector2((from.x + over.x) / 2.0, minf(from.y, over.y) - 12.0)
		return [from.lerp(peak, u).lerp(peak.lerp(over, u), u), -1.0 if over.x < from.x else 1.0, 0.0, Vector2.ONE]
	# ...three hops there, each lower and quicker, turning round on each, a spin on the last...
	if k < 0.82:
		var hops := [[0.3, 0.5, 7.0], [0.5, 0.67, 5.0], [0.67, 0.82, 3.0]]
		for i in hops.size():
			var h: Array = hops[i]
			if k < h[1]:
				var u: float = (k - h[0]) / (h[1] - h[0])
				var y: float = -float(h[2]) * 4.0 * u * (1.0 - u)
				# Squashed as it pushes off and lands, stretched up in the air.
				var sq := Vector2(1.3, 0.7) if u < 0.12 or u > 0.88 else Vector2(0.9, 1.15)
				var face := 1.0 if i % 2 == 0 else -1.0
				var rot := 360.0 * smoothstep(0.1, 0.9, u) if i == 2 else 0.0
				return [over + Vector2(0, y), face, rot, sq]
	# ...then straight down into the bucket, nose first.
	var d := (k - 0.82) / 0.18
	return [over.lerp(to, d * d), 1.0, 90.0 * d, Vector2.ONE]


## A small fish (the practice catch), nose up from `at` as it hangs, or as posed; or a lump of junk.
static func draw_small_fish(c: CanvasItem, at: Vector2, flick: float, junk: bool) -> void:
	if junk:
		c.draw_rect(Rect2(at + Vector2(-1, 0), Vector2(3, 3)), Palette.STONE)
		c.draw_rect(Rect2(at + Vector2(-1, 0), Vector2(1, 1)), Palette.FRAME_DIM)
		return
	c.draw_rect(Rect2(at + Vector2(-1, 1), Vector2(2, 4)), Palette.LEAPER)
	c.draw_rect(Rect2(at + Vector2(0, 2), Vector2(1, 2)), Palette.LEAPER_BELLY)
	c.draw_rect(Rect2(at + Vector2(-1 + flick, 5), Vector2(2, 1)), Palette.LEAPER_FIN)
	c.draw_rect(Rect2(at + Vector2(-1, 1), Vector2(1, 1)), Palette.LEAPER_EYE)


## A burst of sparkles out from `at` over `k` (0..1): little crosses flying out and slowing, twinkling to dots,
## fading.
static func sparkles(c: CanvasItem, at: Vector2, k: float, col: Color, n := 8, reach := 14.0) -> void:
	if k >= 1.0:
		return
	var e := 1.0 - pow(1.0 - k, 3.0)
	for i in n:
		var ang := TAU * (i + 0.5 * (i % 2)) / n
		var r := reach * e * (0.7 + 0.3 * ((i * 7) % 3) / 2.0)
		var p := at + Vector2(cos(ang), sin(ang)) * r
		var a := 1.0 - k
		var cc := Color(col if i % 3 else Palette.WHITE, a)
		c.draw_rect(Rect2(p, Vector2(1, 1)), cc)
		if k < 0.5:
			for v: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
				c.draw_rect(Rect2(p + v, Vector2(1, 1)), Color(cc, a * 0.6))


## A pop in (0..1 over its first moments): from small to a bit too big and back, settling at 1.
static func pop(t: float, secs := 0.32) -> float:
	var k := clampf(t / secs, 0.0, 1.0)
	var c1 := 2.2
	return 1.0 + (c1 + 1.0) * pow(k - 1.0, 3.0) + c1 * pow(k - 1.0, 2.0)


## The practice catch dancing (dance_pose), drawn on `c`.
static func draw_dance(c: CanvasItem, k: float, from: Vector2, to: Vector2, t: float, junk: bool) -> void:
	# Junk doesn't dance: it swings straight off the hook into the pocket, shrinking from sight as it goes in.
	if junk:
		var e := k * k * (3.0 - 2.0 * k)
		var top := Vector2((from.x + to.x) / 2.0, minf(from.y, to.y) - 6.0)
		var at := from.lerp(top, e).lerp(top.lerp(to, e), e)
		if k < 0.9:
			draw_small_fish(c, at - Vector2(0, 1), 0.0, true)
		return
	var dp := dance_pose(k, from, to)
	c.draw_set_transform(dp[0], deg_to_rad(dp[2]), Vector2(dp[1] * dp[3].x, dp[3].y))
	draw_small_fish(c, Vector2(0, -3), 1.0 if int(t / 0.1) % 2 == 0 else -1.0, junk)
	c.draw_set_transform(Vector2.ZERO)


## What a practice cast brought in, rising from the rod tip on a dark tag so it reads over the sky by day or night
## (over the title too), popping in (pop, a wobble); `label` {text, at, junk}, `age` seconds. False once it's gone.
static func draw_tag(c: CanvasItem, label: Dictionary, age: float, font: Font) -> bool:
	if age > 2.2:
		return false
	var txt: String = label["text"]
	var w := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
	var at: Vector2 = label["at"] + Vector2(-w / 2.0 + 10, -6 * age)
	var a := minf(1.0, (2.2 - age) / 0.5)
	var centre := at + Vector2(w / 2.0, -3)
	c.draw_set_transform(centre, 0.12 * sin(age * 30.0) * maxf(0.0, 1.0 - age / 0.45), Vector2.ONE * pop(age))
	at -= centre
	c.draw_rect(Rect2(at + Vector2(-3, -9), Vector2(w + 6, 12)), Color(Palette.LABEL_SHADOW, 0.8 * a))
	var col := Color(Palette.JUNK_LABEL, a) if label["junk"] else Color(Palette.GOLD, a)
	c.draw_string(font, at, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, col)
	c.draw_set_transform(Vector2.ZERO)
	return true


## A moment's stop on a big landing (a hit-stop): the game slowed nearly to a halt for `secs` of real time, then
## back as it was (the time-lapse's speed, if it's running).
static func hit_stop(tree: SceneTree, secs: float) -> void:
	var was := Engine.time_scale
	Engine.time_scale = was * 0.05
	await tree.create_timer(secs, true, false, true).timeout
	Engine.time_scale = was
