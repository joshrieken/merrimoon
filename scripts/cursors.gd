extends Node
## The game's own mouse pointers (owner, 2026-12-08), drawn in art/src/cursors.aseprite: the arrow, a pointing
## hand over anything to click (every button gets it as it's made), and the cast ring over a shimmer on the
## water (anything in the "cast_target" group with a `hovered()` that says the mouse is on it). The pointer hides
## while typing and comes back when the mouse moves. An autoload; the pointers are drawn at the screen's
## scale step, as the picture is, so they're as crisp and as big as the art around them.

## Each pointer: its picture and its hot spot (the art pixel that points).
const POINTERS := {
	Input.CURSOR_ARROW: ["res://art/cursors/arrow.png", Vector2(0, 0)],
	Input.CURSOR_POINTING_HAND: ["res://art/cursors/hand.png", Vector2(3, 0)],
	Input.CURSOR_CROSS: ["res://art/cursors/cast.png", Vector2(4, 4)],
}

var _step := 0.0
var _shape := Input.CURSOR_ARROW


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().node_added.connect(_on_node_added)
	Screen.changed.connect(_draw_pointers)
	_draw_pointers()


## The pointers redrawn at the scale step the window is at now (only when that changes).
func _draw_pointers() -> void:
	var win := Vector2(get_tree().root.size)
	var step := maxf(1.0, floorf(minf(win.x / Screen.BASE.x, win.y / Screen.BASE.y)))
	if step == _step:
		return
	_step = step
	# (A pointer's picture is read in points, not pixels, on a Retina Mac: there it's drawn at half the step.)
	var k := maxf(1.0, roundf(step / DisplayServer.screen_get_scale()))
	for shape: int in POINTERS:
		var img: Image = (load(POINTERS[shape][0]) as Texture2D).get_image()
		img.resize(int(img.get_width() * k), int(img.get_height() * k), Image.INTERPOLATE_NEAREST)
		Input.set_custom_mouse_cursor(ImageTexture.create_from_image(img), shape, POINTERS[shape][1] * k)


## A button points with the hand.
func _on_node_added(node: Node) -> void:
	var b := node as BaseButton
	if b and b.mouse_default_cursor_shape == Control.CURSOR_ARROW:
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


## The cast ring while the mouse is on a shimmer.
func _process(_delta: float) -> void:
	var want := Input.CURSOR_ARROW
	for n: Node in get_tree().get_nodes_in_group("cast_target"):
		if (n as CanvasItem).is_visible_in_tree() and n.call("hovered"):
			want = Input.CURSOR_CROSS
			break
	if want != _shape:
		_shape = want
		Input.set_default_cursor_shape(want)


## Hidden while typing (a key that types a letter), back when the mouse moves.
func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key and key.pressed and key.unicode >= 32 and not (key.ctrl_pressed or key.meta_pressed):
		if Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
			Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_HIDDEN:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
