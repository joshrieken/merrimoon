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
## How much of the bottom of the view a phone's on-screen keyboard covers (0 when it's down or there is none).
var keyboard := 0.0
## A device a debug build is pretending to be (DeviceSim, F3): its screen in points, safe-area insets and keyboard
## height in points. Empty: the real device.
var sim := {}
## F4 in DeviceSim: the pretend keyboard up even when nothing takes typing.
var sim_keyboard := false
## Whether typing is on, so the on-screen keyboard is wanted (`want_keyboard`).
var _typing := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().root.size_changed.connect(_update)
	if OS.is_debug_build() and OS.has_feature("pc") and DisplayServer.get_name() != "headless":
		add_child(DeviceSim.new())
	_update()


## Works the layout out again (after `sim` changes).
func refresh() -> void:
	_update()


## The keyboard's height, polled (the platform gives no signal); the layout changes when it does.
func _process(_delta: float) -> void:
	if not on_screen_keyboard():
		return
	var got := 0.0
	if not sim.is_empty():
		got = floorf(float(sim["kb"]) * size.x / float(sim["pts"].x)) if _typing or sim_keyboard else 0.0
	else:
		var win := float(DisplayServer.window_get_size().y)
		got = 0.0 if win <= 0.0 else floorf(DisplayServer.virtual_keyboard_get_height() * size.y / win)
	if got != keyboard:
		keyboard = got
		changed.emit()


## Typing starts or stops: a phone's keyboard comes up or goes down. Called every frame is fine.
func want_keyboard(on: bool) -> void:
	if on == _typing:
		return
	_typing = on
	if not on_screen_keyboard() or not sim.is_empty():
		return
	if on:
		DisplayServer.virtual_keyboard_show("")
	else:
		DisplayServer.virtual_keyboard_hide()


## A tap while typing: the keyboard back up if it was put away.
func keyboard_again() -> void:
	if _typing and on_screen_keyboard() and sim.is_empty() and keyboard <= 0.0:
		DisplayServer.virtual_keyboard_show("")


## Whether this device types on a keyboard drawn on its screen (a phone or a tablet).
func on_screen_keyboard() -> bool:
	if not sim.is_empty():
		return sim.has("kb")
	return (
		DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD) and DisplayServer.is_touchscreen_available()
	)


func _update() -> void:
	_fit_view()
	size = get_tree().root.get_visible_rect().size.floor()
	safe = _safe_rect()
	portrait = size.y > size.x
	var x := floorf((size.x - BASE.x) / 2.0)
	if portrait:
		frame = Rect2(Vector2(x, safe.position.y), BASE)
	else:
		# (Never above the top edge: on a short screen the bottom water goes under a home bar instead.)
		frame = Rect2(Vector2(x, maxf(0.0, safe.end.y - BASE.y)), BASE)
	changed.emit()


## The view as the window divided by the scale step, so the picture fills the window: the zoom is set here, a whole
## number (Godot's own integer scaling, with expand, drew the frame 10x and then macOS shrank it into a 3200x2000
## box in fullscreen on a 3456x2168 screen, so the CRT lines bunched; owner, 2026-12-10). The last few window pixels
## past a whole art pixel stay dark, as before.
func _fit_view() -> void:
	var root := get_tree().root
	var win := Vector2(root.size)
	if win.x < BASE.x or win.y < BASE.y:
		return
	var step := maxf(1.0, floorf(minf(win.x / BASE.x, win.y / BASE.y)))
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	if root.content_scale_factor != step:
		root.content_scale_factor = step


## The safe area in view pixels (a phone's; a desktop window is all safe).
func _safe_rect() -> Rect2:
	var all := Rect2(Vector2.ZERO, size)
	if not sim.is_empty():
		var k := size.x / float(sim["pts"].x)
		var ins: Array = sim.get("insets", [0, 0, 0, 0])
		var lt := (Vector2(ins[0], ins[1]) * k).ceil()
		var rb := (Vector2(ins[2], ins[3]) * k).ceil()
		return Rect2(lt, size - lt - rb)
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


## The room under the picture in portrait (down to the safe bottom, or the top of the on-screen keyboard), in the
## coordinates of a layer placed on the frame; nothing in landscape.
func under() -> Rect2:
	if not portrait:
		return Rect2(0, BASE.y, BASE.x, 0)
	var bottom := minf(safe.end.y, size.y - keyboard)
	return Rect2(-frame.position.x, BASE.y, size.x, maxf(0.0, bottom - frame.end.y))


## Where a box `width` wide goes at the top of the room under the picture, `down` below its top (frame coordinates).
func under_at(width: float, down := 4.0) -> Vector2:
	return Vector2(floorf((BASE.x - width) / 2.0), BASE.y + down)


## The whole view in the coordinates of a layer placed on the frame (its left edge is at -frame.position.x).
func rect() -> Rect2:
	return Rect2(-frame.position, size)


## The safe area in the coordinates of a layer placed on the frame (where a page or a centered box goes).
func safe_local() -> Rect2:
	return Rect2(safe.position - frame.position, safe.size)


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
