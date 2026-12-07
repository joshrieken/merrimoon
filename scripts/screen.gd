extends Node
## The screen the game is shown on, whatever its shape (PORT.md "screens"): the picture is drawn at 320x180 and
## scaled by whole steps; the view grows past that in one direction (project.godot stretch aspect "expand"), so a
## phone shows more width and a tablet more height, never black bars. `frame` is where the 320x180 picture sits on
## the view: centered across, on the bottom edge (a taller screen shows more sky, the water and the dock stay at
## the bottom); on a portrait screen at the top, under the notch, the screens' boxes moving into the room under
## it (`under()`, `under_at()`). The lake, and every screen laid out at 320x180, is placed there; the HUD, the
## menu, the pages and the report use the whole view.
## An autoload: `Screen.frame`, `Screen.size`, `Screen.safe`, `Screen.portrait`, `Screen.attach(layer)`,
## `Screen.cover(control)`, `Screen.follow(node, fit)`.

signal changed

const BASE := Vector2(320, 180)

## The whole view, in picture pixels (at least 320x180).
var size := BASE
## Where the 320x180 picture sits on the view.
var frame := Rect2(Vector2.ZERO, BASE)
## The part of the view clear of a phone's notch, rounded corners and home bar.
var safe := Rect2(Vector2.ZERO, BASE)
## A tall screen (a phone held upright): the picture on top, the screens' boxes in the room under it.
var portrait := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().root.size_changed.connect(_update)
	_update()


func _update() -> void:
	size = get_tree().root.get_visible_rect().size.floor()
	safe = _safe_rect()
	portrait = size.y > size.x
	var x := floorf((size.x - BASE.x) / 2.0)
	if portrait:
		frame = Rect2(Vector2(x, safe.position.y), BASE)
	else:
		frame = Rect2(Vector2(x, safe.end.y - BASE.y), BASE)
	changed.emit()


## The safe area in view pixels (a phone's; a desktop window is all safe).
func _safe_rect() -> Rect2:
	var all := Rect2(Vector2.ZERO, size)
	if not OS.has_feature("mobile"):
		return all
	var win := Vector2(DisplayServer.window_get_size())
	if win.x <= 0.0 or win.y <= 0.0:
		return all
	var area := Rect2(DisplayServer.get_display_safe_area())
	var k := size / win
	var got := Rect2((area.position - Vector2(DisplayServer.window_get_position())) * k, area.size * k).intersection(
		all
	)
	return got if got.has_area() else all


## The room under the picture in portrait (down to the safe bottom), in the coordinates of a layer placed on the
## frame; nothing in landscape.
func under() -> Rect2:
	if not portrait:
		return Rect2(0, BASE.y, BASE.x, 0)
	return Rect2(-frame.position.x, BASE.y, size.x, maxf(0.0, safe.end.y - frame.end.y))


## Where a box `width` wide goes at the top of the room under the picture, `down` below its top (frame coordinates).
func under_at(width: float, down := 4.0) -> Vector2:
	return Vector2(floorf((BASE.x - width) / 2.0), BASE.y + down)


## The whole view in the coordinates of a layer placed on the frame (its left edge is at -frame.position.x).
func rect() -> Rect2:
	return Rect2(-frame.position, size)


## Places a CanvasLayer on the frame, so what it lays out at 320x180 sits over the picture, and keeps it there.
func attach(layer: CanvasLayer) -> void:
	follow(layer, func() -> void: layer.offset = frame.position)


## Stretches a Control (a veil, a curtain, a dim) over the whole view, in a frame-placed layer, and keeps it so.
func cover(c: Control) -> void:
	follow(
		c,
		func() -> void:
			c.position = rect().position
			c.size = size
	)


## Runs `fit` now and whenever the screen changes, until `node` leaves the tree.
func follow(node: Node, fit: Callable) -> void:
	fit.call()
	changed.connect(fit)
	node.tree_exiting.connect(func() -> void: changed.disconnect(fit), CONNECT_ONE_SHOT)
