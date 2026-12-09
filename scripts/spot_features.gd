class_name SpotFeatures
extends Node2D
## What a Stillglass spot adds to the lake (the prototype's scene.ex features, shown by `area`): the Reedbed's
## reeds on the far shore and close by, stems 2 or 3 px apart with uneven tops (thicker at the foot when tall),
## a blade leaning off some, cattail heads on the tall ones (a spike above, lit on the moon's side), every third
## stem swaying (style.css `sway`: skewX -4deg over 6 s from its foot); at home, seven
## will-o'-wisps drifting low over the water, fading in and out (style.css `wisp`). The rest of Stillglass's spots
## (owner, 2026-12-08: each its own place, WORLDS.md "Looks"), sketched in code for now: Lantern Shallows' lamps on
## posts in the water, their light rippling under them, stones showing through, gold motes; Mistfall Creek's falls
## off the far hills, white water at their foot (and its fog, WeatherView); Old Weir's low stone weir across the
## water, broken in one place and spilling white, foam carried off; the Glass Deep's darker, stiller water, silver
## motes, and now and then something very big and pale passing far down.

## Reed clumps: left x, stems, foot y, height (scene.ex @reed_clumps).
const REED_CLUMPS := [
	[164, 8, 101, 9],
	[246, 10, 101, 11],
	[196, 6, 124, 12],
	[270, 7, 130, 16],
	[104, 6, 181, 18],
	[232, 9, 181, 26],
	[286, 12, 181, 32]
]
const C_REED := Palette.DEEP_NIGHT
const C_HEAD := Palette.REED_HEAD
const C_HEAD_LIT := Palette.WOOD
## Wisps: x, y (scene.ex @wisps), each its own period and head start (style.css .wisp.w1-w7).
const WISPS := [
	[228, 87, 9.0, 0.0],
	[100, 78, 11.0, 3.0],
	[195, 84, 13.0, 6.0],
	[233, 104, 10.0, 1.0],
	[214, 88, 12.0, 8.0],
	[138, 87, 14.0, 5.0],
	[286, 100, 9.5, 7.0]
]
const C_WISP := Palette.WISP

var spot_id := 0
var _t := 0.0
var _stems: Array = []


func _ready() -> void:
	# Each stem: x, top, height, a blade's side (0 for none).
	for c: Array in REED_CLUMPS:
		var x: int = c[0]
		for i in int(c[1]):
			var h: int = c[3]
			var top: int = c[2] - h + (i * 7) % 5 * (h / 6) + (h / 4 if (i * 3) % 4 == 0 else 0)
			var blade := 0
			if h >= 12 and i % 3 == 1:
				blade = 1 if i % 2 == 1 else -1
			_stems.append([x, top, int(c[2]) - top, blade])
			x += 3 if (i * 5) % 3 == 0 else 2


func _process(delta: float) -> void:
	_t += delta
	if spot_id in [0, 7, 8, 2, 9, 10]:
		queue_redraw()


func _draw() -> void:
	match spot_id:
		0:
			_draw_wisps()
		8:
			_draw_lamps()
		2:
			_draw_falls()
		9:
			_draw_weir()
		10:
			_draw_deep()
	if spot_id != 7:
		return
	# The sway: 0 at rest, 1 at its lean (half way through the 6 s), eased in and out.
	var lean := (1.0 - cos(_t / 6.0 * TAU)) / 2.0
	# Bent further, and quicker, in a storm's wind.
	lean *= 1.0 + 1.5 * Weather.amount("storm") + 0.5 * Weather.amount("rain")
	for n in _stems.size():
		var s: Array = _stems[n]
		var x: int = s[0]
		var top: int = s[1]
		var h: int = s[2]
		var sways := (n + 1) % 3 == 0
		var k := 0.07 * lean if sways else 0.0
		# Row by row, skewed from the foot when it sways: each row shifts left by its height over the foot times
		# tan(4deg). The bottom third of a tall stem is 2 px wide.
		for r in h:
			var dx := -float(h - r) * k
			var w := 2 if h > 20 and r > h * 2 / 3 else 1
			draw_rect(Rect2(x + dx, top + r, w, 1), C_REED)
		# A blade off the stem: from near the foot up half its height, leaning out a pixel every three rows.
		var blade: int = s[3]
		if blade != 0:
			var foot := top + h
			for r in range(2, h / 2):
				var y := foot - r
				var dx := -float(r) * k + blade * (1 + r / 3)
				draw_rect(Rect2(x + dx, y, 1, 1), C_REED)
		if h > 14 and x % 3 == 0:
			var hx := x - float(h) * k
			draw_rect(Rect2(hx, top - 5, 1, 2), C_REED)
			draw_rect(Rect2(hx, top - 3, 2, 4), C_HEAD)
			draw_rect(Rect2(hx + 1, top - 3, 1, 2), C_HEAD_LIT)


## Each wisp out 14 px right and 6 up and back over its period, eased; its glow at 0 at the ends, 0.9 at a fifth
## and four fifths, 0.4 at the far point.
func _draw_wisps() -> void:
	for w: Array in WISPS:
		var k := fmod(_t + float(w[3]), float(w[2])) / float(w[2])
		var half := k * 2.0 if k < 0.5 else (1.0 - k) * 2.0
		var e := half * half * (3.0 - 2.0 * half)
		var at := Vector2(w[0], w[1]) + Vector2(14, -6) * e
		var a := 0.0
		if k < 0.2:
			a = 0.9 * k / 0.2
		elif k < 0.5:
			a = lerpf(0.9, 0.4, (k - 0.2) / 0.3)
		elif k < 0.8:
			a = lerpf(0.4, 0.9, (k - 0.5) / 0.3)
		else:
			a = 0.9 * (1.0 - k) / 0.2
		# The glow (the prototype's 2 px drop shadow), then the wisp.
		draw_rect(Rect2(at - Vector2(2, 2), Vector2(6, 6)), Color(C_WISP, 0.08 * a))
		draw_rect(Rect2(at - Vector2(1, 1), Vector2(4, 4)), Color(C_WISP, 0.16 * a))
		draw_rect(Rect2(at, Vector2(2, 2)), Color(C_WISP, a))


# --- the rest of Stillglass's spots --------------------------------------------------------------------

## Lantern Shallows' lamps: foot x, foot y (on the water), post height. Nearer ones lower on the screen and taller.
const LAMPS := [[132, 112, 11], [178, 107, 8], [226, 121, 15], [282, 110, 10], [306, 128, 18]]
## Stones under the clear shallows: x, y, width.
const STONES := [[118, 150, 7], [160, 166, 10], [204, 141, 5], [248, 158, 8], [292, 171, 11], [140, 176, 6]]


func _draw_lamps() -> void:
	# Stones showing through the clear water, dim, their tops a shade lighter.
	for st: Array in STONES:
		var w: int = st[2]
		draw_rect(Rect2(st[0], st[1], w, 2), Color(Palette.SLATE, 0.35))
		draw_rect(Rect2(st[0] + 1, st[1] - 1, w - 2, 1), Color(Palette.STONE, 0.3))
	for i in LAMPS.size():
		var l: Array = LAMPS[i]
		var x: float = l[0]
		var foot: float = l[1]
		var h: float = l[2]
		# The light rippling on the water under it: short gold dashes, each row swaying on its own.
		for r in range(1, 14):
			var sway := sin(_t * 1.6 + r * 0.9 + i) * (1.0 + r * 0.15)
			var w := maxf(1.0, 3.0 - r * 0.15)
			draw_rect(Rect2(x - w / 2.0 + sway, foot + r, w, 1), Color(Palette.LAMP, 0.55 - r * 0.035))
		# The post, its lit side, the lamp at the top with a stepped glow round it.
		draw_rect(Rect2(x, foot - h, 1, h), Palette.WOOD)
		for ring: Array in [[6.0, 0.06], [4.0, 0.1]]:
			draw_circle(Vector2(x + 0.5, foot - h - 1.5), ring[0], Color(Palette.LAMP, ring[1]))
		draw_rect(Rect2(x - 1, foot - h - 3, 3, 3), Palette.LAMP)
		draw_rect(Rect2(x - 1, foot - h - 4, 3, 1), Palette.WOOD)
	# Gold motes lifting off the water now and then.
	for m in 5:
		var k := fmod(_t * 0.12 + m * 0.21, 1.0)
		var mx := 120.0 + fmod(m * 47.3, 190.0) + sin(_t * 0.8 + m) * 3.0
		draw_rect(Rect2(mx, 125.0 - k * 28.0, 1, 1), Color(Palette.GOLD, sin(k * PI) * 0.7))


## Mistfall Creek's falls: from a notch in the far hills down to the water, white streaks running down, foam at
## the foot.
const FALLS_X := 236.0
const FALLS_TOP := 72.0
const FALLS_FOOT := 100.0


func _draw_falls() -> void:
	# Narrow where it pours over the notch, wider as it falls; pale water, brighter streaks running down at
	# their own pace, darker gaps between.
	var rows := int(FALLS_FOOT - FALLS_TOP)
	for r in rows:
		var w := 4.0 + r * 4.0 / rows
		var y := FALLS_TOP + r
		var x0 := roundf(FALLS_X - w / 2.0)
		draw_rect(Rect2(x0, y, w, 1), Color(Palette.WHITE, 0.4))
	for c in 8:
		var speed := 26.0 + float((c * 13) % 5) * 6.0
		for n in 3:
			var y := FALLS_TOP + fmod(_t * speed + n * 11.0 + c * 7.0, float(rows))
			var w := 4.0 + (y - FALLS_TOP) * 4.0 / rows
			var x := roundf(FALLS_X - w / 2.0) + float(c) * w / 8.0
			draw_rect(Rect2(x, y, 1, 2 + c % 2), Color(Palette.WHITE, 0.85))
	# Spray rising off the foot, and the white water spreading on the lake.
	for p in 9:
		var k := fmod(_t * 0.7 + p * 0.29, 1.0)
		var px := FALLS_X + (p - 4) * 2.0 + sin(p * 2.3) * 1.5
		draw_rect(Rect2(px - 1, FALLS_FOOT - 1.0 - k * 6.0, 2, 2), Color(Palette.WHITE, (1.0 - k) * 0.55))
	draw_rect(Rect2(FALLS_X - 8, FALLS_FOOT, 16, 1), Color(Palette.WHITE, 0.55))
	draw_rect(Rect2(FALLS_X - 5, FALLS_FOOT + 1, 10, 1), Color(Palette.WHITE, 0.3))


## Old Weir: a low line of stones across the water at WEIR_Y from the pier's end to the far side, a gap where it
## broke spilling white, foam carried off down the current.
const WEIR_Y := 113.0
const WEIR_GAP := Vector2(196, 210)


func _draw_weir() -> void:
	var x := 98.0
	var i := 0
	while x < 320.0:
		var sw := 4.0 + float((i * 7) % 3)
		if x + sw > WEIR_GAP.x and x < WEIR_GAP.y:
			x = WEIR_GAP.y
			continue
		var top := WEIR_Y - float((i * 5) % 2)
		draw_rect(Rect2(x, top, sw - 1.0, WEIR_Y + 3.0 - top), Palette.SLATE)
		draw_rect(Rect2(x, top, sw - 1.0, 1), Palette.STONE)
		# Water lapping over its foot.
		draw_rect(Rect2(x, WEIR_Y + 3.0, sw - 1.0, 1), Color(Palette.WHITE, 0.25))
		x += sw
		i += 1
	# The spill through the gap: white streaks pouring, foam spreading below.
	for c in int(WEIR_GAP.y - WEIR_GAP.x):
		var y := WEIR_Y + fmod(_t * (12.0 + c % 3 * 4.0) + c * 3.0, 6.0)
		draw_rect(Rect2(WEIR_GAP.x + c, y, 1, 2), Color(Palette.WHITE, 0.7))
	for f in 10:
		var k := fmod(_t * 0.25 + f * 0.1, 1.0)
		var fx := WEIR_GAP.x + 7.0 + (f - 5) * 3.0 * (0.4 + k)
		draw_rect(Rect2(fx, WEIR_Y + 6.0 + k * 40.0, 2, 1), Color(Palette.WHITE, (1.0 - k) * 0.5))


## The Glass Deep: the water a shade darker and stiller (a veil over it), silver motes, and once in a long while
## (every 45 s, 12 s across) something very big and pale passing far down.
func _draw_deep() -> void:
	draw_rect(Rect2(-200, 101, 720, 200), Color(Palette.WATER_DEEP, 0.18))
	# The cold hole itself: the water darkening round the middle where the bottom drops out of sight, a faint
	# lighter edge where the shelf ends (flattened by the view).
	var hole := Vector2(206, 146)
	draw_set_transform(hole, 0.0, Vector2(1.0, 0.3))
	for ring: Array in [[78.0, 0.1], [62.0, 0.12], [46.0, 0.14]]:
		draw_circle(Vector2.ZERO, ring[0], Color(Palette.WATER_DEEP, ring[1]))
	draw_arc(Vector2.ZERO, 80.0, 0, TAU, 64, Color(Palette.PING, 0.12), 1.0)
	draw_set_transform(Vector2.ZERO)
	for m in 4:
		var k := fmod(_t * 0.08 + m * 0.27, 1.0)
		var mx := 110.0 + fmod(m * 61.7, 200.0)
		draw_rect(Rect2(mx, 140.0 - k * 34.0, 1, 1), Color(Palette.WHITE, sin(k * PI) * 0.6))
	var swim := fmod(_t, 45.0)
	if swim < 12.0:
		var k := swim / 12.0
		var a := sin(k * PI) * 0.1
		var at := Vector2(lerpf(330.0, 90.0, k), 150.0)
		draw_set_transform(at, 0.0, Vector2(1.0, 0.32))
		draw_circle(Vector2.ZERO, 34.0, Color(Palette.WHITE, a))
		draw_circle(Vector2(40, 0), 14.0, Color(Palette.WHITE, a * 0.8))
		draw_set_transform(Vector2.ZERO)


## Where a practice word on the water would be hard to see (owner, 2026-12-09: never where the scene hides it),
## in the lake's coordinates: the moon's or sun's glitter path (its bright core, art/stillglass glitter), the lily
## pads, the posts standing in the water at the right, this spot's own things on the water (Lantern Shallows' lamps
## and their light, Old Weir's weir), and the buttons along the bottom (the dock and Choose location, on
## screen-wide layers shifted by where the picture sits; the Moonpager button on the picture's own).
static func word_blocks(main: Node) -> Array[Rect2]:
	var out: Array[Rect2] = [
		Rect2(232, 101, 34, 20), Rect2(220, 121, 54, 40), Rect2(225, 161, 54, 19), Rect2(294, 86, 22, 32)
	]
	for l: Array in main.get("LILIES"):
		out.append(Rect2(float(l[0]) - float(l[2]) / 2.0 - 2.0, float(l[1]) - 3.0, float(l[2]) + 4.0, 6.0))
	var spot := int(main.get("spot")["id"])
	if spot == 8:
		for l: Array in LAMPS:
			out.append(Rect2(float(l[0]) - 5.0, float(l[1]) - float(l[2]) - 8.0, 11.0, float(l[2]) + 24.0))
	elif spot == 9:
		out.append(Rect2(96, WEIR_Y - 3.0, 230, 12))
	for c: Control in [main.get("hud").get("_dock"), main.get("_go_fish")]:
		if c != null and c.is_visible_in_tree():
			var r := c.get_global_rect()
			out.append(Rect2(r.position - Screen.frame.position, r.size).grow(2))
	var home: Node = main.get("home")
	var shell: Control = home.get("_shell_btn")
	if shell != null and shell.visible:
		out.append(shell.get_rect().grow(2))
	# Call Odile's hint beside it (its arrow and words), when it shows.
	var tip: Node2D = home.get("_call_tip")
	if tip != null and tip.visible:
		for c: Node in tip.get_children():
			if c is Control:
				var r := (c as Control).get_rect()
				out.append(Rect2(tip.position + r.position - Vector2(6, 2), r.size + Vector2(8, 4)))
	return out
