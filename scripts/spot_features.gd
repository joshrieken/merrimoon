class_name SpotFeatures
extends Node2D
## What a Stillglass spot adds to the lake (the prototype's scene.ex features, shown by `area`): the Reedbed's
## reeds on the far shore and close by, stems 2 or 3 px apart with uneven tops (thicker at the foot when tall),
## a blade leaning off some, cattail heads on the tall ones (a spike above, lit on the moon's side), every third
## stem swaying (style.css `sway`: skewX -4deg over 6 s from its foot); at home, seven
## will-o'-wisps drifting low over the water, fading in and out (style.css `wisp`). Other spots add theirs here
## as the game opens them.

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
	if spot_id == 7 or spot_id == 0:
		queue_redraw()


func _draw() -> void:
	if spot_id == 0:
		_draw_wisps()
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
