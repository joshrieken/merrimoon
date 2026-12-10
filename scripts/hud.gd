class_name Hud
extends CanvasLayer
## The frame round the lake (the prototype's Layouts top row and dock): the purse at the top left (the level,
## the XP to the next one, the money, and the level's bonus on what fish sell for), and the dock of chunky
## buttons at the bottom (Home, Fish, Shop, Bag, Log). Both come in over the first trips, as the prototype's
## `@unlocks`: the purse and the dock after the first, the shop after the second, Fish after the third (until
## then Go fishing sits at the bottom right); money, a level or a brought-in save shows the whole frame.
## The money counts up when it rises (a coin tick a step, a coin as it lands) and drops when spent.

signal pressed(which: String)

const UNLOCKS := {"purse": 1, "home": 1, "shop": 2, "fish": 3}
const GOOD := Palette.GOOD
const GOLD := Palette.GOLD
const DIM := Palette.DIM
const INK := Palette.SHADOW
## The dock's icons, 12x12 (# the icon's color, + a darker shade).
const ICONS := {
	# A notepad, its top bound, lines across it (the Moonpager's Notes app).
	"notes":
	[
		"..########..",
		".#++++++++#.",
		".##########.",
		".#........#.",
		".#.######.#.",
		".#........#.",
		".#.######.#.",
		".#........#.",
		".#.####...#.",
		".#........#.",
		".##########.",
		"............"
	],
	"home":
	[
		".....##.....",
		"....####....",
		"...######...",
		"..########..",
		".##########.",
		"############",
		"..########..",
		"..##++##+#..",
		"..##++##+#..",
		"..##++####..",
		"..##++####..",
		"..########.."
	],
	"fish":
	[
		"............",
		"..........#.",
		".........#..",
		"...#####.#..",
		"..#######...",
		".##+######.#",
		".#########.#",
		"..#######.#.",
		"...#####....",
		"............",
		"............",
		"............"
	],
	"shop":
	[
		"............",
		"#...........",
		".#..........",
		".##########.",
		".#++++++++#.",
		".#++++++++#.",
		"..#++++++#..",
		"..########..",
		"...#....#...",
		"..###..###..",
		"..###..###..",
		"............"
	],
	"bag":
	[
		"....####....",
		"...#....#...",
		"...#....#...",
		".##########.",
		"#++++++++++#",
		"#++++##++++#",
		"#++++##++++#",
		"#++++++++++#",
		"#++++++++++#",
		"#++++++++++#",
		".##########.",
		"............"
	],
	"log":
	[
		"............",
		".#####.####.",
		"#+++++#++++#",
		"#+++++#++++#",
		"#+++++#++++#",
		"#+++++#++++#",
		"#+++++#++++#",
		"#+++++#++++#",
		"#+++++#++++#",
		".#####.####.",
		"......#.....",
		"............"
	],
}
const LABELS := {"home": "Home", "fish": "Fish", "shop": "Shop", "bag": "Bag", "log": "Log"}

## The page on screen: its dock button is lit and does nothing.
var here := "home":
	set(v):
		if v != here:
			here = v
			for t: Control in _tiles.values():
				t.queue_redraw()
var _ui: Control
var _purse: Control
var _dock: HBoxContainer
## The menu without a key (owner, 2026-12-08: "a way to access the menu other than Esc"): a small button in the top
## right corner; pressing it is pressing Esc (the pause action), so it does what Esc does wherever you are.
var _menu_button := Button.new()
## Faint during the opening (owner, 2026-12-08: less visible at the beginning), full once on the lake; main sets it.
var menu_quiet := false
var _tiles := {}
var _shown_gold := 0.0
var _gold_from := 0
var _gold_to := 0
var _gold_t := -1.0
var _gold_ms := 0.0
var _ticks := 0
## The XP shown, counting up to the save's as the money does (hooks.js Bump), without the coins.
var _shown_xp := 0.0
var _xp_from := 0
var _xp_to := 0
var _xp_t := -1.0
var _xp_ms := 0.0
## Which dock buttons were open last time it looked, and when each newly earned one came in (it pops in and
## glows a while, style.css .dock a.fresh).
var _was_open := {}
var _fresh := {}
var _t := 0.0


func _init() -> void:
	layer = 5


func _ready() -> void:
	_ui = Control.new()
	_ui.theme = UiTheme.make()
	# The whole view: the purse in its top left corner, the dock centered on its bottom edge.
	_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ui)
	Screen.changed.connect(_place_dock)
	_purse = Control.new()
	_purse.position = Vector2(4, 3)
	_purse.size = Vector2(200, 22)
	_purse.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_purse.draw.connect(_draw_purse)
	Days.changed.connect(_purse.queue_redraw)
	_ui.add_child(_purse)
	_dock = HBoxContainer.new()
	_dock.add_theme_constant_override("separation", 3)
	_ui.add_child(_dock)
	for id: String in ["home", "fish", "shop", "bag", "log"]:
		var b := Button.new()
		b.custom_minimum_size = Vector2(26, 23)
		b.focus_mode = Control.FOCUS_NONE
		b.tooltip_text = tr(String(LABELS[id]))
		b.pressed.connect(
			func() -> void:
				if id != here:
					Sfx.play("click")
					pressed.emit(id)
		)
		b.draw.connect(_draw_tile.bind(b, id))
		_dock.add_child(b)
		_tiles[id] = b
	_menu_button.custom_minimum_size = Vector2(16, 15)
	_menu_button.size = Vector2(16, 15)
	_menu_button.focus_mode = Control.FOCUS_NONE
	_menu_button.tooltip_text = tr("Menu")
	_menu_button.pressed.connect(
		func() -> void:
			var esc := InputEventAction.new()
			esc.action = "pause"
			esc.pressed = true
			Input.parse_input_event(esc)
	)
	_menu_button.draw.connect(_draw_menu_button)
	_ui.add_child(_menu_button)
	_shown_gold = int(Save.data["gold"])
	_gold_to = int(_shown_gold)
	_shown_xp = int(Save.data["xp"])
	_xp_to = int(_shown_xp)
	for id: String in _tiles:
		_was_open[id] = _tile_open(id)


## How far in the angler is (Layouts.stage): trips, or the whole frame with money, a level or a brought-in save.
static func stage() -> int:
	var d: Dictionary = Save.data
	var t := int(d["trips"])
	return maxi(t, 9) if int(d["gold"]) > 0 or int(d["level"]) > 1 else t


static func is_open(part: String) -> bool:
	return stage() >= int(UNLOCKS[part])


## Shows the frame for what's on screen: the purse on the lake and on pages, the dock on the lake and pages.
func show_for(on_lake: bool, on_page: bool) -> void:
	_purse.visible = (on_lake or on_page) and (is_open("purse") or not Rules.TYPING)
	_dock.visible = (on_lake or on_page) and is_open("home")
	for id: String in _tiles:
		var open := _tile_open(id)
		_tiles[id].visible = open
		if open and not _was_open[id] and _dock.visible:
			_was_open[id] = true
			# (Not with reduced motion: style.css .dock a.fresh.)
			if Settings.motion_ok():
				_pop(id)
	_place_dock()


func _place_dock() -> void:
	_dock.reset_size()
	# (Clear of a phone's notch and home bar: the safe area.)
	_purse.position = Screen.safe.position + Vector2(4, 3)
	_dock.position = Vector2(round(Screen.safe.get_center().x - _dock.size.x / 2.0), Screen.safe.end.y - 25)
	_menu_button.position = Vector2(Screen.safe.end.x - 20, Screen.safe.position.y + 3)


func _tile_open(id: String) -> bool:
	return is_open(id) if id in ["shop", "fish"] else is_open("home")


## A newly earned button: in from a fifth of its size with a little overshoot, then a green glow four times.
func _pop(id: String) -> void:
	var b: Button = _tiles[id]
	_fresh[id] = _t
	# (The dock lays its buttons out and resets their scale, so the tile draws itself scaled.)
	b.modulate.a = 0.0
	b.create_tween().tween_property(b, "modulate:a", 1.0, 0.3)


func _process(delta: float) -> void:
	_t += delta
	# Barely visible until the pointer is on it (owner, 2026-12-08), fainter still through the opening.
	var want := 1.0 if _menu_button.is_hovered() else (0.15 if menu_quiet else 0.3)
	_menu_button.modulate.a = move_toward(_menu_button.modulate.a, want, delta / 0.25)
	for id: String in _fresh:
		_tiles[id].queue_redraw()
	for id: String in _fresh.keys() if not _fresh.is_empty() else []:
		if _t - _fresh[id] > 0.6 + 2.4 * 4:
			_fresh.erase(id)
			_tiles[id].queue_redraw()
	_count_xp(delta)
	var gold := int(Save.data["gold"])
	if gold != _gold_to:
		if gold < _gold_to or not Settings.motion_ok():
			# Spent (or reduced motion): it just changes, with a coin up or a spend down.
			Sfx.play("spend" if gold < _gold_to else "coin")
			_shown_gold = gold
			_gold_t = -1.0
		else:
			_gold_from = int(_shown_gold)
			_gold_t = 0.0
			_gold_ms = minf(0.9, 0.3 + (gold - _gold_from) * 0.012)
			_ticks = 0
		_gold_to = gold
	if _gold_t >= 0.0:
		_gold_t += delta
		var k := minf(1.0, _gold_t / _gold_ms)
		var n := roundf(_gold_from + (_gold_to - _gold_from) * (1.0 - pow(1.0 - k, 2.0)))
		if n != _shown_gold and n < _gold_to and _ticks < 12:
			_ticks += 1
			Sfx.play("coinTick")
		_shown_gold = n
		if k >= 1.0:
			_gold_t = -1.0
			_shown_gold = _gold_to
			Sfx.play("coin")
	_purse.queue_redraw()


func _draw_purse() -> void:
	var font: Font = _ui.theme.default_font
	var d: Dictionary = Save.data
	var level := int(d["level"])
	var need := Rules.xp_to_next(level)
	var x := 0.0
	var shadow := func(t: String, at: Vector2, size: int, c: Color) -> void:
		_purse.draw_string(font, at + Vector2(1, 1), t, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(INK, 0.8))
		_purse.draw_string(font, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, size, c)
	if not Rules.TYPING:
		# (Only the day and the time while the fishing is shelved: nothing to earn yet.)
		shadow.call(Days.label(), Vector2(0, 9), 10, Palette.WARN if Days.late() else DIM)
		return
	var lv := tr("Level %d") % level
	shadow.call(lv, Vector2(x, 9), 11, GOOD)
	x += font.get_string_size(lv, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x + 5
	# The XP bar: a dark trough in a light frame, filled in stripes.
	_purse.draw_rect(Rect2(x, 3, 34, 6), Palette.FRAME)
	_purse.draw_rect(Rect2(x + 1, 4, 32, 4), INK)
	var fill := int(32.0 * clampf(_shown_xp / maxf(1.0, need), 0.0, 1.0))
	for i in fill:
		_purse.draw_rect(Rect2(x + 1 + i, 4, 1, 4), GOOD if i % 4 != 3 else Palette.GREEN)
	x += 37
	var xp := "%d/%d" % [int(_shown_xp), need]
	shadow.call(xp, Vector2(x, 9), 10, DIM)
	# Each part's room is set by its widest value for now (the XP as high as this level goes, the gold it's
	# counting toward), so nothing after it slides as the numbers count up.
	x += font.get_string_size("%d/%d" % [need, need], HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x + 7
	# The money, after its gold coin.
	_purse.draw_rect(Rect2(x, 3, 5, 5), GOLD)
	_purse.draw_rect(Rect2(x + 3, 5, 2, 3), Palette.WARN)
	_purse.draw_rect(Rect2(x + 1, 7, 4, 1), Palette.WARN)
	x += 7
	var g := Fmt.coins(int(_shown_gold))
	shadow.call(g, Vector2(x, 9), 11, GOLD)
	var widest := Fmt.coins(maxi(int(_shown_gold), int(d["gold"])))
	x += font.get_string_size(widest, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x + 5
	if level > 1:
		shadow.call("+%d%%" % Rules.level_bonus(level), Vector2(x, 9), 10, DIM)
	# The day and the time under it (Days; past midnight in the warning color).
	shadow.call(Days.label(), Vector2(0, 20), 10, Palette.WARN if Days.late() else DIM)


func _count_xp(delta: float) -> void:
	var xp := int(Save.data["xp"])
	if xp != _xp_to:
		if xp < _xp_to or not Settings.motion_ok():
			# Down (a new level): it just changes.
			_shown_xp = xp
			_xp_t = -1.0
		else:
			_xp_from = int(_shown_xp)
			_xp_t = 0.0
			_xp_ms = minf(0.9, 0.3 + (xp - _xp_from) * 0.012)
		_xp_to = xp
	if _xp_t >= 0.0:
		_xp_t += delta
		var k := minf(1.0, _xp_t / _xp_ms)
		_shown_xp = roundf(_xp_from + (_xp_to - _xp_from) * (1.0 - pow(1.0 - k, 2.0)))
		if k >= 1.0:
			_xp_t = -1.0
			_shown_xp = _xp_to


## Three short lines centered on the whole inside of the button (rows 1 to h-2: on a button this small and dark
## its shade rows read as part of the face, and lines on the face alone looked high; owner, 2026-12-08), sunk a
## pixel while pressed.
func _draw_menu_button() -> void:
	var b := _menu_button
	var mid := roundf((1.0 + b.size.y - 2.0) / 2.0) + (1.0 if b.button_pressed or b.is_pressed() else 0.0)
	for dy: float in [-2.0, 0.0, 2.0]:
		b.draw_rect(Rect2(roundf(b.size.x / 2.0) - 4.0, mid + dy, 8, 1), GOLD if b.is_hovered() else DIM)


func _draw_tile(b: Button, id: String) -> void:
	var on := id == here
	# Newly earned: a soft green glow breathing out and back, four times (style.css dock-glow).
	if _fresh.has(id):
		var g: float = _t - _fresh[id] - 0.6
		if g > 0.0 and g < 2.4 * 4:
			var k := 0.5 - 0.5 * cos(fmod(g, 2.4) / 2.4 * TAU)
			for i in 4:
				b.draw_rect(
					Rect2(Vector2(-1 - i, -1 - i), b.size + Vector2(2 + 2 * i, 2 + 2 * i)),
					Color(GOOD, 0.4 * k * (1.0 - i / 4.0)),
					false,
					1.0
				)
		elif g <= 0.0:
			var sc := lerpf(0.2, 1.0, Tween.interpolate_value(0.0, 1.0, g + 0.6, 0.6, Tween.TRANS_BACK, Tween.EASE_OUT))
			b.draw_set_transform(b.size / 2.0 * (1.0 - sc), 0.0, Vector2(sc, sc))
	# A button like the rest (the theme draws it under this); the page you're on in gold. Pressed, the face sinks
	# a pixel and its icon and label with it.
	if on:
		b.draw_style_box(b.get_theme_stylebox("normal", "DockTileOn"), Rect2(Vector2.ZERO, b.size))
	var sink := Vector2(0, 1) if b.get_draw_mode() == BaseButton.DRAW_PRESSED and not on else Vector2.ZERO
	var icon: Array = ICONS[id]
	var c := INK if on else Palette.INK
	var shade := Color(INK, 0.55) if on else Palette.FRAME_DIM
	var at := Vector2(round((b.size.x - 12) / 2.0), 2) + sink
	for y in icon.size():
		for x in String(icon[y]).length():
			var ch: String = icon[y][x]
			if ch == "#":
				b.draw_rect(Rect2(at + Vector2(x, y), Vector2.ONE), c)
			elif ch == "+":
				b.draw_rect(Rect2(at + Vector2(x, y), Vector2.ONE), shade)
	var font: Font = _ui.theme.default_font
	var label := tr(String(LABELS[id]))
	var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
	b.draw_string(font, Vector2(round((b.size.x - w) / 2.0), 20) + sink, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, c)
