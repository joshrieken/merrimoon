extends CanvasLayer
## The game's own mouse pointers (owner, 2026-12-08), drawn in art/src/cursors.aseprite: the arrow, a pointing
## hand over anything to click (every button gets it as it's made; any control whose cursor shape is the hand),
## and the cast ring over a shimmer on the water (anything in the "cast_target" group with a `hovered()` that says
## the mouse is on it). An autoload.
##
## Drawn by the game, a sprite over everything (its size Settings.pointer_size: a third, half or all of the art's
## scale, in whole screen pixels), with the system pointer hidden inside the window: the
## system draws a custom pointer at its own size and, on a Mac, not where it points (2026-12-08: the hand came on
## only in Begin's lower half). This way it points exactly where it's drawn. It
## hides while typing, when a touch comes in, when the mouse leaves the window, and after resting IDLE seconds
## anywhere but on something to click; it comes back when it moves.

## Each pointer: its picture and its hot spot (the art pixel that points).
const POINTERS := {
	Control.CURSOR_ARROW: ["res://art/cursors/arrow.png", Vector2(0, 0)],
	Control.CURSOR_POINTING_HAND: ["res://art/cursors/hand.png", Vector2(3, 0)],
	Control.CURSOR_CROSS: ["res://art/cursors/cast.png", Vector2(4, 4)],
}

var _sprite := Sprite2D.new()
var _shape := -1
var _away := false
var _typing := false
## Off while something steers with the mouse itself and draws its own marker (the fishing test's lure; owner,
## 2026-12-10: a pointer beside the lure was confusing).
var steering := false
## Seconds since the mouse last moved: resting IDLE s over nothing clickable, the pointer goes, in two steps.
var _still := 0.0
const IDLE := 3.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 128
	_sprite.centered = false
	_sprite.visible = false
	add_child(_sprite)
	get_tree().node_added.connect(_on_node_added)
	# (Tools and tests run with -s: the system pointer is left alone there.)
	if not Settings.scripted:
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_MOUSE_EXIT:
		_away = true
	elif what == NOTIFICATION_WM_MOUSE_ENTER:
		_away = false


## A button points with the hand.
func _on_node_added(node: Node) -> void:
	var b := node as BaseButton
	if b and b.mouse_default_cursor_shape == Control.CURSOR_ARROW:
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


func _process(delta: float) -> void:
	_still += delta
	_sprite.visible = not (_away or _typing or steering or Settings.scripted)
	if not _sprite.visible:
		return
	var at := get_viewport().get_mouse_position()
	var want := Control.CURSOR_ARROW
	var over := get_viewport().gui_get_hovered_control()
	if over and POINTERS.has(over.mouse_default_cursor_shape):
		want = over.mouse_default_cursor_shape
		if over is BaseButton and (over as BaseButton).disabled:
			want = Control.CURSOR_ARROW
	elif over == null:
		for n: Node in get_tree().get_nodes_in_group("cast_target"):
			if (n as CanvasItem).is_visible_in_tree() and n.call("hovered"):
				want = Control.CURSOR_CROSS
				break
	# Resting: gone after IDLE s (half, then all), unless it's on something to click.
	var idle := _still - IDLE if want == Control.CURSOR_ARROW else -1.0
	_sprite.modulate.a = 1.0 if idle < 0.0 else (0.5 if idle < 0.12 else 0.0)
	if want != _shape:
		_shape = want
		_sprite.texture = load(POINTERS[want][0])
		_sprite.offset = -POINTERS[want][1]
	# On whole screen pixels, so each art pixel keeps its width as it moves; at the chosen size, each of its
	# pixels a whole number of screen pixels.
	var step := get_viewport().get_final_transform().x.x
	var f: float = {"small": 1.0 / 3.0, "medium": 0.5, "large": 1.0}[Settings.pointer_size]
	_sprite.scale = Vector2.ONE * maxf(1.0, roundf(step * f)) / step
	_sprite.position = (at * step).round() / step


## Hidden while typing (a key that types a letter) or touching; back when the mouse moves.
func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key and key.pressed and key.unicode >= 32 and not (key.ctrl_pressed or key.meta_pressed):
		_typing = true
	elif event is InputEventScreenTouch:
		_typing = true
	elif event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION:
		# (A touch also sends mouse moves, marked as made up: those leave it hidden.)
		if not (event as InputEventMouseMotion).relative.is_zero_approx():
			_typing = false
			_still = 0.0
