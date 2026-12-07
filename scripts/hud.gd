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
const GOOD := Color("9ef5d6")
const GOLD := Color("ffd98a")
const DIM := Color("a9a3d6")
const INK := Color("05040f")
## The dock's icons, 12x12 (# the icon's color, + a darker shade).
const ICONS := {
	"home": [".....##.....", "....####....", "...######...", "..########..", ".##########.", "############",
		"..########..", "..##++##+#..", "..##++##+#..", "..##++####..", "..##++####..", "..########.."],
	"fish": ["............", "..........#.", ".........#..", "...#####.#..", "..#######...", ".##+######.#",
		".#########.#", "..#######.#.", "...#####....", "............", "............", "............"],
	"shop": ["............", "#...........", ".#..........", ".##########.", ".#++++++++#.", ".#++++++++#.",
		"..#++++++#..", "..########..", "...#....#...", "..###..###..", "..###..###..", "............"],
	"bag": ["....####....", "...#....#...", "...#....#...", ".##########.", "#++++++++++#", "#++++##++++#",
		"#++++##++++#", "#++++++++++#", "#++++++++++#", "#++++++++++#", ".##########.", "............"],
	"log": ["............", ".#####.####.", "#+++++#++++#", "#+++++#++++#", "#+++++#++++#", "#+++++#++++#",
		"#+++++#++++#", "#+++++#++++#", "#+++++#++++#", ".#####.####.", "......#.....", "............"],
}
const LABELS := {"home": "Home", "fish": "Fish", "shop": "Shop", "bag": "Bag", "log": "Log"}

## The page on screen: its dock button is lit and does nothing.
var here := "home":
	set(v):
		if v != here:
			here = v
			for t in _tiles.values():
				t.queue_redraw()
var _ui: Control
var _purse: Control
var _dock: HBoxContainer
var _tiles := {}
var _shown_gold := 0.0
var _gold_from := 0
var _gold_to := 0
var _gold_t := -1.0
var _gold_ms := 0.0
var _ticks := 0


func _init() -> void:
	layer = 5


func _ready() -> void:
	_ui = Control.new()
	_ui.theme = UiTheme.make()
	_ui.size = Vector2(320, 180)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ui)
	_purse = Control.new()
	_purse.position = Vector2(4, 3)
	_purse.size = Vector2(200, 12)
	_purse.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_purse.draw.connect(_draw_purse)
	_ui.add_child(_purse)
	_dock = HBoxContainer.new()
	_dock.add_theme_constant_override("separation", 3)
	_ui.add_child(_dock)
	for id in ["home", "fish", "shop", "bag", "log"]:
		var b := Button.new()
		b.custom_minimum_size = Vector2(26, 23)
		b.focus_mode = Control.FOCUS_NONE
		b.tooltip_text = LABELS[id]
		b.pressed.connect(func():
			if id != here:
				Sfx.play("click")
				pressed.emit(id))
		b.draw.connect(_draw_tile.bind(b, id))
		_dock.add_child(b)
		_tiles[id] = b
	_shown_gold = int(Save.data["gold"])
	_gold_to = int(_shown_gold)


## How far in the angler is (Layouts.stage): trips, or the whole frame with money, a level or a brought-in save.
static func stage() -> int:
	var d: Dictionary = Save.data
	var t := int(d["trips"])
	return maxi(t, 9) if int(d["gold"]) > 0 or int(d["level"]) > 1 else t


static func is_open(part: String) -> bool:
	return stage() >= int(UNLOCKS[part])


## Shows the frame for what's on screen: the purse on the lake and on pages, the dock on the lake and pages.
func show_for(on_lake: bool, on_page: bool) -> void:
	_purse.visible = (on_lake or on_page) and is_open("purse")
	_dock.visible = (on_lake or on_page) and is_open("home")
	_tiles["shop"].visible = is_open("shop")
	_tiles["fish"].visible = is_open("fish")
	_dock.reset_size()
	_dock.position = Vector2(round(160 - _dock.size.x / 2.0), 180 - 25)


func _process(delta: float) -> void:
	var gold := int(Save.data["gold"])
	if gold != _gold_to:
		if gold < _gold_to:
			# Spent: it just changes.
			Sfx.play("spend")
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
	var shadow := func(t: String, at: Vector2, size: int, c: Color):
		_purse.draw_string(font, at + Vector2(1, 1), t, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(INK, 0.8))
		_purse.draw_string(font, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, size, c)
	var lv := "Level %d" % level
	shadow.call(lv, Vector2(x, 9), 11, GOOD)
	x += font.get_string_size(lv, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x + 5
	# The XP bar: a dark trough in a light frame, filled in stripes.
	_purse.draw_rect(Rect2(x, 3, 34, 6), Color("cdc8f2"))
	_purse.draw_rect(Rect2(x + 1, 4, 32, 4), INK)
	var fill := int(32.0 * clampf(float(d["xp"]) / maxf(1.0, need), 0.0, 1.0))
	for i in fill:
		_purse.draw_rect(Rect2(x + 1 + i, 4, 1, 4), GOOD if i % 4 != 3 else Color("5fc8a8"))
	x += 37
	var xp := "%d/%d" % [int(d["xp"]), need]
	shadow.call(xp, Vector2(x, 9), 10, DIM)
	x += font.get_string_size(xp, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x + 7
	# The money, after its gold coin.
	_purse.draw_rect(Rect2(x, 3, 5, 5), GOLD)
	_purse.draw_rect(Rect2(x + 3, 5, 2, 3), Color("ef7d57"))
	_purse.draw_rect(Rect2(x + 1, 7, 4, 1), Color("ef7d57"))
	x += 7
	var g := Fmt.coins(int(_shown_gold))
	shadow.call(g, Vector2(x, 9), 11, GOLD)
	x += font.get_string_size(g, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x + 5
	if level > 1:
		shadow.call("+%d%%" % Rules.level_bonus(level), Vector2(x, 9), 10, DIM)


func _draw_tile(b: Button, id: String) -> void:
	var on := id == here
	# The prototype's tile: a panel with a heavy frame and an inset shade; the page you're on in gold.
	b.draw_rect(Rect2(Vector2.ZERO, b.size), Color("cdc8f2"))
	b.draw_rect(Rect2(Vector2(1, 1), b.size - Vector2(2, 2)), GOLD if on else Color(0.086, 0.075, 0.18))
	b.draw_rect(Rect2(Vector2(b.size.x - 2, 1), Vector2(1, b.size.y - 2)), Color("ef7d57") if on else Color("2a2552"))
	b.draw_rect(Rect2(Vector2(1, b.size.y - 2), Vector2(b.size.x - 2, 1)), Color("ef7d57") if on else Color("2a2552"))
	var icon: Array = ICONS[id]
	var c := INK if on else Color("eeebff")
	var shade := Color(INK, 0.55) if on else Color("8a84c0")
	var at := Vector2(round((b.size.x - 12) / 2.0), 2)
	for y in icon.size():
		for x in String(icon[y]).length():
			var ch: String = icon[y][x]
			if ch == "#":
				b.draw_rect(Rect2(at + Vector2(x, y), Vector2.ONE), c)
			elif ch == "+":
				b.draw_rect(Rect2(at + Vector2(x, y), Vector2.ONE), shade)
	var font: Font = _ui.theme.default_font
	var w := font.get_string_size(LABELS[id], HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
	b.draw_string(font, Vector2(round((b.size.x - w) / 2.0), 21), LABELS[id], HORIZONTAL_ALIGNMENT_LEFT, -1, 10, c)
