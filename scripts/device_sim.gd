class_name DeviceSim
extends CanvasLayer
## Debug builds on a desktop only: pretend to be another device, to see the layout on it without one (PORT.md
## "Every screen shape"). F3 sizes the window to the next device's shape (Shift+F3 the one before; the first stop
## is your own window, as it was), with its notch, rounded corners and home bar drawn over the game and its safe
## area given to `Screen.safe`. A phone or tablet's keyboard comes up while typing, as the real one will; F4 keeps
## it up anywhere. `MERRIMOON_DEVICE=<key>` starts as that device without moving the window (tools/shapes.sh sizes
## it), `MERRIMOON_KEYBOARD=1` with the keyboard up.

## Each device: its screen in points, points to pixels, the safe area's insets in points (left, top, right,
## bottom), the keyboard's height in points, the corners' radius, the camera cutout.
const PRESETS := [
	{"key": "desktop", "name": "Desktop 16:9", "pts": Vector2(1280, 720), "ratio": 1.0},
	{"key": "deck", "name": "Steam Deck", "pts": Vector2(1280, 800), "ratio": 1.0},
	{
		"key": "ipad",
		"name": "iPad, sideways",
		"pts": Vector2(1180, 820),
		"ratio": 2.0,
		"insets": [0, 24, 0, 20],
		"kb": 398,
		"corner": 18,
	},
	{
		"key": "ipad_up",
		"name": "iPad, upright",
		"pts": Vector2(820, 1180),
		"ratio": 2.0,
		"insets": [0, 24, 0, 20],
		"kb": 314,
		"corner": 18,
	},
	{
		"key": "iphone",
		"name": "iPhone 15, upright",
		"pts": Vector2(393, 852),
		"ratio": 3.0,
		"insets": [0, 59, 0, 34],
		"kb": 336,
		"corner": 55,
		"cutout": "island",
	},
	{
		"key": "iphone_side",
		"name": "iPhone 15, sideways",
		"pts": Vector2(852, 393),
		"ratio": 3.0,
		"insets": [59, 0, 59, 21],
		"kb": 209,
		"corner": 55,
		"cutout": "island_side",
	},
	{
		"key": "iphone_se",
		"name": "iPhone SE",
		"pts": Vector2(375, 667),
		"ratio": 2.0,
		"insets": [0, 20, 0, 0],
		"kb": 260,
	},
	{
		"key": "android",
		"name": "Android, tall",
		"pts": Vector2(412, 915),
		"ratio": 2.625,
		"insets": [0, 32, 0, 24],
		"kb": 300,
		"corner": 30,
		"cutout": "hole",
	},
]

## Which device it is: -1 for your own window.
var at := -1
var _marks: Control
var _label: Label
var _label_t := 0.0


## The view a device shows the game in (the picture scaled by whole steps, the view grown to its shape).
static func view_of(p: Dictionary) -> Vector2:
	var px: Vector2 = p["pts"] * float(p["ratio"])
	var step := maxf(1.0, floorf(minf(px.x / 320.0, px.y / 180.0)))
	return (px / step).floor()


static func find(key: String) -> int:
	for i in PRESETS.size():
		if PRESETS[i]["key"] == key:
			return i
	return -1


func _init() -> void:
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	_marks = Control.new()
	_marks.set_anchors_preset(Control.PRESET_FULL_RECT)
	_marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marks.draw.connect(_draw_marks)
	add_child(_marks)
	_label = Label.new()
	_label.theme = UiTheme.make()
	_label.add_theme_font_size_override("font_size", 10)
	_label.add_theme_color_override("font_shadow_color", Palette.SHADOW)
	_label.add_theme_constant_override("shadow_offset_y", 1)
	_label.modulate.a = 0.0
	add_child(_label)
	Screen.changed.connect(_marks.queue_redraw)
	Screen.sim_keyboard = OS.get_environment("MERRIMOON_KEYBOARD") == "1"
	var key := OS.get_environment("MERRIMOON_DEVICE")
	if key != "":
		_pick(find(key), false)
		# (Started as a device for tools/shapes.sh: its frames are labeled there.)
		_label_t = 0.0


func _process(delta: float) -> void:
	if _label_t > 0.0:
		_label_t -= delta
		_label.modulate.a = clampf(_label_t, 0.0, 1.0)


func _input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k == null or not k.pressed or k.echo:
		return
	if k.keycode == KEY_F3:
		get_viewport().set_input_as_handled()
		var n := PRESETS.size() + 1
		_pick(posmod(at + 1 + (-1 if k.shift_pressed else 1), n) - 1, true)
	elif k.keycode == KEY_F4:
		get_viewport().set_input_as_handled()
		Screen.sim_keyboard = not Screen.sim_keyboard
		_say("Keyboard up" if Screen.sim_keyboard else "Keyboard as when typing")


## Becomes device `i` (-1: your own window), sizing the window to its shape if `resize`.
func _pick(i: int, resize: bool) -> void:
	at = i
	Screen.sim = {} if i < 0 else PRESETS[i]
	if resize and i >= 0:
		var view := view_of(PRESETS[i])
		var area := Rect2(DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen()))
		var step := maxf(1.0, floorf(minf(area.size.x * 0.9 / view.x, area.size.y * 0.9 / view.y)))
		var win := Vector2i(view * step)
		DisplayServer.window_set_size(win)
		DisplayServer.window_set_position(Vector2i(area.position) + (Vector2i(area.size) - win) / 2)
	Screen.refresh()
	_say("Your window" if i < 0 else String(PRESETS[i]["name"]))


func _say(text: String) -> void:
	_label.text = text
	_label.reset_size()
	_label.position = Vector2(round(Screen.safe.get_center().x - _label.size.x / 2.0), Screen.safe.position.y + 14)
	_label_t = 2.5


## The device's own marks over the game: rounded corners, the camera cutout, the home bar, the keyboard.
func _draw_marks() -> void:
	var sim := Screen.sim
	if sim.is_empty():
		return
	var s := Screen.size
	var k := s.x / float(sim["pts"].x)
	var ink := Palette.SHADOW
	var r := float(sim.get("corner", 0)) * k
	if r > 0.0:
		for c: Vector2 in [Vector2(0, 0), Vector2(s.x, 0), Vector2(0, s.y), s]:
			var dir := Vector2(1.0 if c.x == 0.0 else -1.0, 1.0 if c.y == 0.0 else -1.0)
			var mid := c + dir * r
			var pts := PackedVector2Array([c])
			for j in 9:
				var a := PI / 2.0 * j / 8.0
				pts.append(mid - Vector2(cos(a) * dir.x, sin(a) * dir.y) * r)
			_marks.draw_colored_polygon(pts, ink)
	match String(sim.get("cutout", "")):
		"island":
			_pill(Rect2(s.x / 2.0 - 63 * k, 11 * k, 126 * k, 37 * k), ink)
		"island_side":
			_pill(Rect2(11 * k, s.y / 2.0 - 63 * k, 37 * k, 126 * k), ink)
		"hole":
			_marks.draw_circle(Vector2(s.x / 2.0, 18 * k), 6 * k, ink)
	if float(sim.get("insets", [0, 0, 0, 0])[3]) >= 20.0 and Screen.keyboard <= 0.0:
		_pill(Rect2(s.x / 2.0 - 67 * k, s.y - 13 * k, 134 * k, 5 * k), Color(Palette.INK, 0.8))
	if Screen.keyboard > 0.0:
		_draw_keyboard(Rect2(0, s.y - Screen.keyboard, s.x, Screen.keyboard), k)


func _pill(rc: Rect2, col: Color) -> void:
	var rad := minf(rc.size.x, rc.size.y) / 2.0
	if rc.size.x > rc.size.y:
		_marks.draw_rect(Rect2(rc.position.x + rad, rc.position.y, rc.size.x - 2.0 * rad, rc.size.y), col)
		_marks.draw_circle(Vector2(rc.position.x + rad, rc.get_center().y), rad, col)
		_marks.draw_circle(Vector2(rc.end.x - rad, rc.get_center().y), rad, col)
	else:
		_marks.draw_rect(Rect2(rc.position.x, rc.position.y + rad, rc.size.x, rc.size.y - 2.0 * rad), col)
		_marks.draw_circle(Vector2(rc.get_center().x, rc.position.y + rad), rad, col)
		_marks.draw_circle(Vector2(rc.get_center().x, rc.end.y - rad), rad, col)


## A plain phone keyboard: a panel and four rows of keys (ten, nine, nine, then the space bar).
func _draw_keyboard(rc: Rect2, k: float) -> void:
	_marks.draw_rect(rc, Color(Palette.WINDOW_DEEP, 0.97))
	var pad := 6.0 * k
	var rows := [10, 9, 9, 1]
	var row_h := (rc.size.y - pad * 5.0) / 4.0
	for i in rows.size():
		var n: int = rows[i]
		var key_w := (rc.size.x - pad * 11.0) / 10.0
		var y := rc.position.y + pad + i * (row_h + pad)
		if n == 1:
			_marks.draw_rect(Rect2(rc.size.x * 0.25, y, rc.size.x * 0.5, row_h), Palette.FRAME_DIM)
			continue
		var x0 := (rc.size.x - (n * key_w + (n - 1) * pad)) / 2.0
		for j in n:
			_marks.draw_rect(Rect2(x0 + j * (key_w + pad), y, key_w, row_h), Palette.FRAME_DIM)
