class_name PatchMarker
extends Node2D
## A shimmering patch on the water: a fish circling under it, a glow, rings, bubbles and glints, brighter when
## picked. Click or tap it to pick it (the main scene also moves between patches with the arrows or a stick).

var n := 0
var selected := false
var locked := false
## Before the first trip, a gold arrow bobbing over it (owner, 2026-12-08: show, don't tell).
var pointed := false
var main: Node
var _t := randf() * 10.0


func _ready() -> void:
	# (Cursors shows the cast ring while the mouse is on it.)
	add_to_group("cast_target")


func _process(delta: float) -> void:
	_t += delta


## Whether the mouse is on it (where a click picks it).
func hovered() -> bool:
	var d := get_local_mouse_position()
	return (d.x / 18.0) ** 2 + (d.y / 7.0) ** 2 <= 1.0


func _draw() -> void:
	if pointed:
		var bob := 2.0 * (1.0 - cos(_t * 4.0)) if Settings.motion_ok() else 0.0
		var tip := Vector2(0, -9.0 - bob)
		for row in 4:
			draw_rect(Rect2(tip.x - row, tip.y - row, 1 + row * 2, 1), Palette.GOLD)
		draw_rect(Rect2(tip.x - 1, tip.y - 8, 3, 4), Palette.GOLD)
	var pulse := 0.5 + 0.5 * sin(_t * 2.4)
	var a := 0.35 if locked else 0.75
	if selected:
		a = 1.0
	# Plainly a place to fish (owner, 2026-12-08: more distinctive): a fish's dark shape circling just under the
	# surface, a brighter glow, two rings spreading out in turn, bubbles popping up now and then, glints.
	var lap := _t * 1.3
	var fish := Vector2(cos(lap) * 7.0, sin(lap) * 2.0)
	var head := Vector2(-sin(lap), cos(lap) * 0.3).normalized()
	for i in 4:
		var p := fish - head * i * 1.6
		draw_rect(Rect2(p.round() - Vector2(1, 0), Vector2(3 - (i / 2), 1)), Color(Palette.SHADOW, 0.45 * a))
	var glow := Color(Palette.GOOD, (0.16 + 0.1 * pulse) * a)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.35))
	draw_circle(Vector2.ZERO, 16, glow)
	draw_circle(Vector2.ZERO, 9, Color(glow, glow.a * 1.6))
	for k in 2:
		var ring := 5.0 + fmod(_t * 7.0 + k * 7.0, 14.0)
		draw_arc(Vector2.ZERO, ring, 0, TAU, 28, Color(Palette.PING, (1.0 - ring / 19.0) * 0.85 * a), 1.0)
	if selected:
		draw_arc(Vector2.ZERO, 18, 0, TAU, 32, Color(Palette.GOLD, 0.9), 1.0)
	draw_set_transform(Vector2.ZERO)
	# A bubble every couple of seconds: rising a few pixels and popping into a dot either side.
	var b := fmod(_t + n * 0.7, 2.2)
	if b < 0.6:
		var bx := roundf(sin(floor((_t + n * 0.7) / 2.2) * 2.7) * 6.0)
		var by := -roundf(b / 0.5 * 3.0)
		if b < 0.5:
			draw_rect(Rect2(Vector2(bx, by), Vector2(1, 1)), Color(1, 1, 1, 0.8 * a))
		else:
			draw_rect(Rect2(Vector2(bx - 1, by), Vector2(1, 1)), Color(1, 1, 1, 0.5 * a))
			draw_rect(Rect2(Vector2(bx + 1, by), Vector2(1, 1)), Color(1, 1, 1, 0.5 * a))
	for i in 4:
		var phase := _t * 1.7 + i * 1.9
		if sin(phase) > 0.4:
			var gx: float = round(cos(i * 2.3 + floor(phase / TAU)) * 10.0)
			var gy: float = round(sin(i * 1.7) * 2.0)
			draw_rect(Rect2(Vector2(gx, gy), Vector2(1, 1)), Color(1, 1, 1, 0.8 * a))


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if hovered():
			get_viewport().set_input_as_handled()
			main.pick_patch(n)


## Where a shimmer sits on the water: a column for each of the `layers`, near to far; a layer's two shimmers set
## apart up and down it (the second lower right), so none overlap.
static func place(layer: int, second: bool, layers: int, y: float) -> Vector2:
	var x := 108.0 + 142.0 * ((layer + 0.5) / layers) + (14.0 if second else -14.0)
	return Vector2(roundf(x), y - 6.0 + layer * 4 + (13.0 if second else 0.0))


## The next shimmer the gear reaches from `from`, a step `d` along `patches` (locked ones are hidden and skipped);
## `from` if there's none that way.
static func next_open(patches: Array, from: int, d: int) -> int:
	var i := from + d
	while i >= 0 and i < patches.size():
		if Rules.patch_open(patches[i], Save.data["upgrades"]):
			return i
		i += d
	return from
