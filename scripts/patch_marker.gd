class_name PatchMarker
extends Node2D
## A shimmering patch on the water: a soft glow, rings and glints, brighter when picked. Click or tap it to pick
## it (the main scene also moves between patches with the arrows or a stick).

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
	var a := 0.35 if locked else 0.6
	if selected:
		a = 0.95
	var glow := Color(Palette.GOOD, (0.10 + 0.08 * pulse) * a)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.35))
	draw_circle(Vector2.ZERO, 16, glow)
	draw_circle(Vector2.ZERO, 9, Color(glow, glow.a * 1.6))
	var ring := 6.0 + fmod(_t * 6.0, 12.0)
	draw_arc(Vector2.ZERO, ring, 0, TAU, 24, Color(Palette.PING, (1.0 - ring / 18.0) * 0.5 * a), 1.0)
	if selected:
		draw_arc(Vector2.ZERO, 18, 0, TAU, 32, Color(Palette.GOLD, 0.9), 1.0)
	draw_set_transform(Vector2.ZERO)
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
