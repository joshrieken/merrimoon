class_name SpotMap
extends CanvasLayer
## Go fishing: Stillglass's spots one at a time (the prototype's MapLive planet view), the path first, then the
## side spots. Each card shows the spot's lake, its number and name, a line about it, how hard it is (five
## pips), its goals with a star for each met, its fish (dark until caught), and Cast here; a spot still shut
## says what opens it (a star at the one before), a side spot wants a permit, and in the demo what's past its
## spots says "More to come." Left and right (or the arrows) step through, Enter casts, Esc closes.
## The star chart and the system above it are still to come (docs/PORT.md left-out list).

signal cast_here(spot_id: int)
signal closed

const GOLD := Palette.GOLD
const INK := Palette.INK
const DIM := Palette.DIM
const LOCK := Palette.LOCK
## A five-pointed star, 7x7 (1 = filled).
const STAR := ["...#...", "...#...", "#######", ".#####.", "..###..", ".##.##.", "##...##"]

var _spots: Array = []
var _at := 0
var _ui: Control
var _card: PanelContainer
var _where: Label
var _prev: Button
var _next: Button
var _dots: Control
var _go: Button
## Odile on the map (map_live.ex map-odile): her note the first time, the 📟 button to call her back.
var _odile: PanelContainer
var _call: Button


func _init() -> void:
	layer = 4


func _ready() -> void:
	_spots = Rules.map_spots()
	_ui = Control.new()
	_ui.theme = UiTheme.make()
	_ui.size = Vector2(320, 180)
	add_child(_ui)
	Screen.attach(self)
	# The lake dimmed behind the window.
	var veil := ColorRect.new()
	veil.color = Color(Palette.VEIL, 0.45)
	_ui.add_child(veil)
	Screen.cover(veil)
	var title := Label.new()
	title.text = "Stillglass"
	title.add_theme_font_size_override("font_size", 16)
	title.position = Vector2(10, 12)
	_ui.add_child(title)
	var x := Button.new()
	x.text = "x"
	x.tooltip_text = "Back to the lake (Esc)"
	x.focus_mode = Control.FOCUS_NONE
	x.pressed.connect(close)
	_ui.add_child(x)
	x.position = Vector2(300, 15)
	_where = Label.new()
	_where.add_theme_color_override("font_color", DIM)
	_where.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_where.position = Vector2(180, 28)
	_where.size = Vector2(110, 10)
	_ui.add_child(_where)
	_prev = _arrow("<", -1, Vector2(8, 84))
	_next = _arrow(">", 1, Vector2(296, 84))
	_dots = Control.new()
	_dots.position = Vector2(0, 150)
	_dots.size = Vector2(320, 6)
	_dots.draw.connect(_draw_dots)
	_ui.add_child(_dots)
	_call = Button.new()
	_call.text = Icons.swap("📟")
	_call.tooltip_text = "Call Odile"
	_call.focus_mode = Control.FOCUS_NONE
	_call.pressed.connect(_show_odile)
	_ui.add_child(_call)
	_call.position = Vector2(280, 15)
	_at = _start_at()
	_show()
	Sfx.play("devOpen")
	if not "map-planet" in Save.data["notes_seen"]:
		Save.data["notes_seen"].append("map-planet")
		Save.write()
		_show_odile()


## Where the map opens: the first open spot with a star still to win, as the prototype's next_spot.
func _start_at() -> int:
	for i in _spots.size():
		var s: Dictionary = _spots[i]
		if s["path"] == null or not Rules.in_build(s) or not Rules.is_open(Save.data, s):
			continue
		if Save.data["stars"].get(str(int(s["id"])), []).size() < s["goals"].size():
			return i
	return 0


func _arrow(text: String, dir: int, at: Vector2) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(16, 16)
	b.position = at
	b.pressed.connect(step.bind(dir))
	_ui.add_child(b)
	return b


func _show_odile() -> void:
	if is_instance_valid(_odile):
		return
	_call.visible = false
	_odile = Odile.note(GameData.odile["chart"]["planet"], 232.0, Palette.ODILE_RIM)
	Announce.say(tr("Odile: ") + Odile.plain(GameData.odile["chart"]["planet"]))
	var x := Button.new()
	x.text = "x"
	x.flat = true
	x.focus_mode = Control.FOCUS_NONE
	x.tooltip_text = "Close"
	x.add_theme_color_override("font_color", Palette.ODILE_RIM)
	x.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	x.pressed.connect(_hide_odile)
	_odile.get_child(0).add_child(x)
	# Over the title and the purse (its own layer, above the frame's), so the card and Cast here stay clear.
	var top := CanvasLayer.new()
	top.layer = 6
	add_child(top)
	Screen.attach(top)
	var holder := Control.new()
	holder.theme = _ui.theme
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(holder)
	holder.add_child(_odile)
	_odile.tree_exited.connect(top.queue_free)
	_odile.reset_size()
	_odile.position = Vector2(round(160 - _odile.size.x / 2.0), maxf(2.0, Screen.safe_local().position.y + 2.0))
	_odile.modulate.a = 0.0
	_odile.create_tween().tween_property(_odile, "modulate:a", 1.0, 0.3)
	_odile.get_meta("pop").call()
	Sfx.play("blip")


func _hide_odile() -> void:
	Sfx.play("devClose")
	var o := _odile
	_odile = null
	_call.visible = true
	var tw := o.create_tween()
	tw.tween_property(o, "modulate:a", 0.0, 0.3)
	tw.tween_callback(o.queue_free)


func step(dir: int) -> void:
	var to := clampi(_at + dir, 0, _spots.size() - 1)
	if to == _at:
		return
	_at = to
	Sfx.play("devTab")
	_show()


func close() -> void:
	if Ink.busy:
		return
	Sfx.play("devClose")
	Ink.through(
		func() -> void:
			closed.emit()
			queue_free()
	)


func _show() -> void:
	var s: Dictionary = _spots[_at]
	var paths := _spots.filter(func(x: Dictionary) -> bool: return x["path"] != null).size()
	_where.text = tr("Spot %d of %d") % [int(s["path"]), paths] if s["path"] != null else tr("Side spot: a permit")
	_prev.visible = _at > 0
	_next.visible = _at < _spots.size() - 1
	if _card:
		_card.queue_free()
	_card = _build_card(s)
	_ui.add_child(_card)
	_dots.queue_redraw()
	if _go:
		_go.grab_focus.call_deferred()


func _build_card(s: Dictionary) -> PanelContainer:
	var later := not Rules.in_build(s)
	var open := Rules.is_open(Save.data, s) and not later
	var stars: Array = Save.data["stars"].get(str(int(s["id"])), []).map(func(i: Variant) -> int: return int(i))
	var card := PanelContainer.new()
	card.position = Vector2(28, 38)
	card.custom_minimum_size = Vector2(264, 104)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	card.add_child(row)
	# The spot's lake, padlocked while shut.
	var view := Control.new()
	view.custom_minimum_size = Vector2(64, 36)
	view.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var tex: Texture2D = load("res://art/map/spot_%d.png" % int(s["id"]))
	view.draw.connect(
		func() -> void:
			view.draw_texture(tex, Vector2.ZERO, Color(1, 1, 1, 1) if open else Palette.SHUT_TINT)
			view.draw_rect(Rect2(Vector2.ZERO, Vector2(64, 36)), Color(UiTheme.FRAME, 0.4), false, 1.0)
			if not open:
				_draw_lock(view, Vector2(28, 13))
	)
	row.add_child(view)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 1)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)
	var name := Label.new()
	name.text = ("%d  %s" % [int(s["path"]), s["name"]]) if s["path"] != null else s["name"]
	name.add_theme_color_override("font_color", GOLD)
	col.add_child(name)
	var blurb := Label.new()
	blurb.text = s["blurb"]
	blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	blurb.custom_minimum_size = Vector2(186, 0)
	blurb.add_theme_font_size_override("font_size", 10)
	blurb.add_theme_color_override("font_color", DIM)
	col.add_child(blurb)
	var pips := Control.new()
	pips.custom_minimum_size = Vector2(0, 5)
	pips.tooltip_text = tr("Difficulty %d of 5") % Rules.difficulty(s)
	pips.draw.connect(
		func() -> void:
			for i in 5:
				pips.draw_rect(
					Rect2(i * 5, 0, 4, 4), Palette.PINK if i < Rules.difficulty(s) else Color(UiTheme.FRAME, 0.25)
				)
	)
	col.add_child(pips)
	var goals: Array = s["goals"]
	for i in goals.size():
		var g := HBoxContainer.new()
		g.add_theme_constant_override("separation", 3)
		var star := Control.new()
		star.custom_minimum_size = Vector2(7, 9)
		var met := i in stars
		star.draw.connect(func() -> void: _draw_star(star, Vector2(0, 2), met))
		g.add_child(star)
		var t := Label.new()
		t.text = Rules.goal_text(goals[i])
		t.add_theme_font_size_override("font_size", 10)
		t.add_theme_color_override("font_color", GOLD if met else INK)
		g.add_child(t)
		col.add_child(g)
	# Its fish, dark until caught.
	var fish := HBoxContainer.new()
	fish.add_theme_constant_override("separation", 2)
	var names: Array = s["pool"].keys()
	names.sort_custom(func(a: String, b: String) -> bool: return _rank(a) < _rank(b))
	if s.get("trophy") != null:
		names.append(s["trophy"])
	for f: String in names:
		var icon := TextureRect.new()
		icon.texture = load("res://art/fish/%s.png" % f)
		var known: bool = f in Save.data["collection"]
		icon.modulate = Color.WHITE if known else Color(Palette.UNKNOWN_DIM, 0.75)
		icon.tooltip_text = f if known else tr("Not caught yet")
		fish.add_child(icon)
	# Mastery (every goal and every fish), at the end of the fish row: done, or how many fish are still to land.
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(4, 0)
	fish.add_child(gap)
	var caught := names.filter(func(f: String) -> bool: return f in Save.data["collection"]).size()
	var done := Rules.mastered(Save.data, s)
	var mastery := Label.new()
	mastery.text = tr("Mastered") if done else tr("%d of %d fish") % [caught, names.size()]
	mastery.tooltip_text = (
		tr("Every goal met and every fish landed") if done else tr("Master it: every goal, every fish")
	)
	mastery.add_theme_font_size_override("font_size", 10)
	mastery.add_theme_color_override("font_color", GOLD if done else DIM)
	fish.add_child(mastery)
	col.add_child(fish)
	_go = null
	if later:
		col.add_child(_note(tr("More to come.")))
	elif open:
		_go = Button.new()
		_go.text = "Cast here"
		_go.pressed.connect(
			func() -> void:
				Sfx.play("click")
				cast_here.emit(int(s["id"]))
				queue_free()
		)
		col.add_child(_go)
	elif s["path"] != null:
		var before: Dictionary = {}
		for x: Dictionary in GameData.path():
			if int(x["path"]) == int(s["path"]) - 1:
				before = x
		col.add_child(_note(tr("A star at %s opens this.") % before.get("name", tr("the spot before"))))
	else:
		col.add_child(_note(tr("Needs a permit: %s.") % Fmt.coins(int(s["permit"]))))
	return card


func _rank(name: String) -> int:
	return int(GameData.constants["tiers"].get(GameData.fish[name]["rarity"], 0))


func _note(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 10)
	l.add_theme_color_override("font_color", DIM)
	return l


func _draw_star(c: CanvasItem, at: Vector2, met: bool) -> void:
	for y in STAR.size():
		for x: int in STAR[y].length():
			if STAR[y][x] == "#":
				c.draw_rect(Rect2(at + Vector2(x, y), Vector2.ONE), GOLD if met else Color(UiTheme.FRAME, 0.45))


func _draw_lock(c: CanvasItem, at: Vector2) -> void:
	c.draw_rect(Rect2(at + Vector2(1, 0), Vector2(5, 1)), LOCK)
	c.draw_rect(Rect2(at + Vector2(1, 1), Vector2(1, 3)), LOCK)
	c.draw_rect(Rect2(at + Vector2(5, 1), Vector2(1, 3)), LOCK)
	c.draw_rect(Rect2(at + Vector2(0, 4), Vector2(7, 6)), LOCK)
	c.draw_rect(Rect2(at + Vector2(3, 6), Vector2(1, 2)), Palette.REED_HEAD)


func _draw_dots() -> void:
	var n := _spots.size()
	var x0 := 160.0 - n * 3.0
	for i in n:
		var s: Dictionary = _spots[i]
		var shut := not Rules.in_build(s) or not Rules.is_open(Save.data, s)
		var c := GOLD if i == _at else (Color(UiTheme.FRAME, 0.25) if shut else Color(UiTheme.FRAME, 0.7))
		var r := Rect2(x0 + i * 6, 0, 3, 3) if s["path"] != null else Rect2(x0 + i * 6, 1, 2, 2)
		_dots.draw_rect(r, c)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_left"):
		step(-1)
	elif event.is_action_pressed("ui_right"):
		step(1)
	elif event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		# Esc closes her note first, then the map.
		if is_instance_valid(_odile):
			_hide_odile()
		else:
			close()
	else:
		return
	get_viewport().set_input_as_handled()
