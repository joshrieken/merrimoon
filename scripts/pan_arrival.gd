class_name PanArrival
extends Node2D
## The end of the opening's pan down (owner, 2026-12-09: "make it look amazing"): depth and an arrival.
##
## Depth: the camera alone would slide every layer at one speed. Here the lake's layers come up into place faster the
## nearer they are (the hills a little, the trees and near hills more, the water and everything on it most, the
## clouds rushing past), each landing exactly where it belongs as the view settles, so the hand-over to the lake
## shows nothing moving. Where the water drops below the hills for a moment, this node (behind the hills) carries the
## water's far edge up to them, so no sky shows between.
##
## The arrival: the sun (or the moon) comes up from behind the hills as the view lands; by day stepped light rays
## fan from it and fade, and the light on the water (the glitter) comes on as it arrives.
##
## Opening calls `step(k)` (k: how far down the pan is, 0..1) each frame of the pan and `land()` once it's down; it
## keeps itself going a few seconds after for the rays, then frees itself.

## How far below its place each group starts as the lake comes into view (art pixels), back to front.
const DEPTH := {"clouds": 14.0, "hills": 8.0, "trees": 13.0, "near_hills": 18.0, "water": 30.0}
## How much the depth has left, from the pan's ease: it starts as the lake's top comes into view.
const FROM_E := 0.3
## The sun's (or moon's) climb into its place, pixels, over the pan's last part.
const RISE := 16.0
## The rays: their fan (degrees, 0 is to the right, down is positive), reach, and how long they stay after.
const RAY_ANGLES := [-170.0, -150.0, -128.0, -100.0, -64.0, -32.0, -10.0, 20.0, 160.0]
const RAY_WIDTH := 5.0
const RAY_REACH := 110.0
const RAYS_AFTER := 3.5
const SUN := Vector2(248.5, 38.5)

var main: Node2D
## Each moved node: [group, the offset last applied, the y it was given]; see _shift.
var _moved := {}
var _fill: PackedColorArray = []
var _fill_day: PackedColorArray = []
var _rays: ImageTexture
var _rise := 0.0
var _rays_k := 0.0
var _water_k := 1.0
var _after := -1.0
var _top := 0.0


func _init(main_node: Node2D) -> void:
	main = main_node


func _ready() -> void:
	# Behind the clouds and hills, over the sky: the water's far edge carried up, and the rays.
	main.move_child(self, main._layer["clouds"].get_index())
	var water: Sprite2D = main._layer["water"]
	_fill = _row(water.texture)
	_fill_day = _row((water.material as ShaderMaterial).get_shader_parameter("day_tex") as Texture2D)
	_rays = ImageTexture.create_from_image(_ray_image())
	var from: int = main._layer["hills"].get_index()
	var to: int = main._layer["bucket"].get_index()
	for c: Node in main.get_children():
		var i := c.get_index()
		if c == self or not c is Node2D or i < from or i > to:
			continue
		var group := "water"
		for g: String in ["hills", "trees", "near_hills"]:
			if c == main._layer[g]:
				group = g
		_moved[c] = [group, 0.0, (c as Node2D).position.y]
	_moved[main._clouds] = ["clouds", 0.0, main._clouds.position.y]


## A frame of the pan, k from 0 to 1.
func step(k: float) -> void:
	var e := Opening._ease(k)
	var u := clampf((1.0 - e) / FROM_E, 0.0, 1.6)
	var left := u * u
	for n: Node2D in _moved:
		_shift(n, DEPTH[_moved[n][0]] * left)
	_top = DEPTH["hills"] * left
	# The sun climbs over the last third, and the rays and the light on the water come with it.
	var late := clampf((k - 0.62) / 0.38, 0.0, 1.0)
	_rise = RISE * (1.0 - Opening._io(late))
	_rays_k = clampf((k - 0.7) / 0.2, 0.0, 1.0)
	_water_k = clampf((k - 0.84) / 0.16, 0.0, 1.0)
	_apply()


## The view is down: everything back in its place; the rays fade over RAYS_AFTER.
func land() -> void:
	for n: Node2D in _moved:
		_shift(n, 0.0)
	_moved.clear()
	_top = 0.0
	_rise = 0.0
	_water_k = 1.0
	_after = 0.0
	_apply()


func _process(delta: float) -> void:
	if _after < 0.0:
		return
	_after += delta
	_rays_k = 1.0 - _after / RAYS_AFTER
	queue_redraw()
	if _after >= RAYS_AFTER:
		queue_free()


func _apply() -> void:
	# (main sets the sun's place each frame before this runs, the opening being its child.)
	main._layer["moon"].offset.y += _rise
	main._layer["glitter"].modulate.a = _water_k
	queue_redraw()


## Moves a node `by` below its place. Something else may set its place each frame (the ark's reflection): if its y
## isn't what was set last, that's its place now.
func _shift(n: Node2D, by: float) -> void:
	var m: Array = _moved[n]
	var place: float = n.position.y if not is_equal_approx(n.position.y, m[2]) else m[2] - m[1]
	n.position.y = place + by
	m[1] = by
	m[2] = n.position.y


func _draw() -> void:
	var r := Screen.rect()
	# The water's far edge up to the hills while it sits lower than they do.
	var water_shift: float = _moved[main._layer["water"]][1] if _moved.has(main._layer["water"]) else 0.0
	if water_shift > _top + 0.01:
		var k := DayNight.k
		for x in range(int(r.position.x), int(r.end.x)):
			var i := clampi(x, 0, 319)
			var c: Color = _fill[i].lerp(DayNight.graded(_fill_day[i]), k)
			draw_rect(Rect2(x, 100.0 + _top, 1, water_shift - _top + 1.0), c)
	# The rays, by day, from the sun where it is.
	var a := _rays_k * DayNight.k
	if a > 0.0:
		var sun_y: float = main._layer["moon"].offset.y
		draw_texture(_rays, Vector2(0, sun_y), Color(1, 1, 1, a))


## The top row of the water's art: the color its far edge carries on up.
func _row(tex: Texture2D) -> PackedColorArray:
	var out := PackedColorArray()
	var img := tex.get_image()
	for x in 320:
		out.append(img.get_pixel(x, 100))
	return out


## The rays, drawn once: thin wedges out from the sun in whole-pixel steps, dithered (no soft glow), thinning
## once as they reach out.
func _ray_image() -> Image:
	var img := Image.create(320, 180, false, Image.FORMAT_RGBA8)
	var c := Color(Palette.CREAM, 0.0)
	for y in 180:
		for x in 320:
			var d := Vector2(x + 0.5, y + 0.5) - SUN
			var dist := d.length()
			if dist < 14.0 or dist > RAY_REACH:
				continue
			var ang := rad_to_deg(d.angle())
			var on := false
			for a: float in RAY_ANGLES:
				var off := absf(wrapf(ang - a, -180.0, 180.0))
				if off * dist * PI / 180.0 < RAY_WIDTH * 0.5 + dist * 0.035:
					on = true
			if not on:
				continue
			# Near the sun every other pixel, then one in four.
			var keep := (x + y) % 2 == 0 if dist < 55.0 else (x % 2 == 0 and y % 2 == 0)
			if keep:
				c.a = 0.45
				img.set_pixel(x, y, c)
	return img
