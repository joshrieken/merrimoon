extends Node
## The screen the game is shown on, whatever its shape (PORT.md "screens"): the picture is drawn at 320x180 and
## scaled by whole steps; the view grows past that in one direction (project.godot stretch aspect "expand"), so a
## phone shows more width and a tablet more height, never black bars. `frame` is where the 320x180 picture sits on
## the view: centered across, on the bottom edge (a taller screen shows more sky, the water and the dock stay at
## the bottom). The lake, and every screen laid out at 320x180, is placed there; the HUD and the menu use the
## whole view.
## An autoload: `Screen.frame`, `Screen.size`, `Screen.attach(layer)`, `Screen.cover(control)`.

signal changed

const BASE := Vector2(320, 180)

## The whole view, in picture pixels (at least 320x180).
var size := BASE
## Where the 320x180 picture sits on the view.
var frame := Rect2(Vector2.ZERO, BASE)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().root.size_changed.connect(_update)
	_update()


func _update() -> void:
	size = get_tree().root.get_visible_rect().size.floor()
	frame = Rect2(Vector2(floorf((size.x - BASE.x) / 2.0), size.y - BASE.y), BASE)
	changed.emit()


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
