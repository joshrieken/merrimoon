class_name Device
extends PanelContainer
## The Earshell, the angler's handheld (the prototype's Device hook, HomeLive #device): Contacts (Odile, who
## calls her), a Keypad (it dials, but nobody's number is known yet: "No answer") and Apps (empty: apps get
## installed on it later, as the story brings them). Esc or Close puts it away.

signal call_odile
## Put away (the x, Esc, or calling Odile from Contacts).
signal closed

const GLOW := Palette.GLOW
const INK := Palette.INK

var _pages := {}
var _tabs := {}
var _number: Label
var _digits := ""
var _calling := false
var _aerial: Node2D
var _stack: MarginContainer


func _init() -> void:
	# Built like the prototype's (style.css .device): a purple case with an aerial whose tip blinks, a dark glass
	# screen under scanlines with a glowing bar along its top (Earshell, the signal), Contacts as a row with her
	# face, and the tabs under the screen.
	custom_minimum_size = Vector2(128, 0)
	theme_type_variation = "Device"
	var aerial := Node2D.new()
	aerial.draw.connect(
		func() -> void:
			aerial.draw_rect(Rect2(10, -9, 3, 9), Palette.WINDOW_DEEP)
			var on := int(Time.get_ticks_msec() / 1200.0) % 2 == 0
			aerial.draw_rect(Rect2(10, -12, 3, 3), GLOW if on else Color(GLOW, 0.35))
	)
	add_child(aerial)
	_aerial = aerial
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	add_child(v)
	# Put away: the x at the top right of the case.
	var top := HBoxContainer.new()
	top.alignment = BoxContainer.ALIGNMENT_END
	var close_btn := Button.new()
	close_btn.text = "x"
	close_btn.tooltip_text = tr("Put away")
	close_btn.add_theme_font_size_override("font_size", 10)
	close_btn.pressed.connect(self.close)
	top.add_child(close_btn)
	v.add_child(top)
	var screen := PanelContainer.new()
	screen.theme_type_variation = "DeviceScreen"
	screen.custom_minimum_size = Vector2(0, 96)
	v.add_child(screen)
	var inside := VBoxContainer.new()
	inside.add_theme_constant_override("separation", 3)
	screen.add_child(inside)
	var bar := Control.new()
	bar.custom_minimum_size = Vector2(0, 11)
	bar.draw.connect(
		func() -> void:
			bar.draw_rect(Rect2(Vector2(-3, -3), Vector2(bar.size.x + 6, 14)), GLOW)
			var font := bar.get_theme_default_font()
			bar.draw_string(font, Vector2(1, 8), "Earshell", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Palette.WINDOW_DEEP)
			for k in 3:
				var hgt := 3 + k * 2
				bar.draw_rect(Rect2(bar.size.x - 12 + k * 4, 9 - hgt, 3, hgt), Palette.WINDOW_DEEP)
	)
	inside.add_child(bar)
	# The pages, each the full width of the glass; the glass kept as tall as the tallest (the keypad), so switching
	# tabs moves nothing.
	var stack := MarginContainer.new()
	stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	inside.add_child(stack)
	_stack = stack
	# Scanlines over the glass.
	var lines := Control.new()
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lines.draw.connect(
		func() -> void:
			for y in range(0, int(lines.size.y), 3):
				lines.draw_rect(Rect2(0, y, lines.size.x, 1), Color(Palette.VEIL, 0.16))
	)
	screen.add_child(lines)
	# Contacts: Odile, her face, who she is, the call icon.
	var contacts := VBoxContainer.new()
	var odile := Button.new()
	odile.custom_minimum_size = Vector2(0, 28)
	odile.pressed.connect(
		func() -> void:
			Sfx.play("devTab")
			call_odile.emit()
	)
	var face := OdileFace.new(1)
	face.position = Vector2(3, 2)
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	odile.add_child(face)
	var who := UiBits.label("Odile", 11, INK)
	who.position = Vector2(31, 1)
	odile.add_child(who)
	var ship := UiBits.label("The Merrimoon", 10, Color(INK, 0.7))
	ship.position = Vector2(31, 12)
	odile.add_child(ship)
	var phone := UiBits.label(Icons.swap("☎"), 10, INK)
	odile.add_child(phone)
	# At the row's right end, however wide the glass is.
	phone.anchor_left = 1.0
	phone.anchor_right = 1.0
	phone.offset_left = -14.0
	phone.offset_right = -3.0
	phone.offset_top = 8.0
	for c: Control in [who, ship, phone]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	contacts.add_child(odile)
	_pages["contacts"] = contacts
	# The keypad.
	var keypad := VBoxContainer.new()
	keypad.add_theme_constant_override("separation", 1)
	_number = Label.new()
	_number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_number.add_theme_color_override("font_color", INK)
	_number.custom_minimum_size = Vector2(0, 11)
	keypad.add_child(_number)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 1)
	grid.add_theme_constant_override("v_separation", 1)
	for k: String in ["1", "2", "3", "4", "5", "6", "7", "8", "9", "*", "0", "#"]:
		var b := Button.new()
		b.text = k
		b.add_theme_font_size_override("font_size", 10)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(_key.bind(k))
		grid.add_child(b)
	keypad.add_child(grid)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 1)
	for kb: Array in [["Del", _del], ["Call", _dial]]:
		var b := Button.new()
		b.text = kb[0]
		b.add_theme_font_size_override("font_size", 10)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(kb[1])
		row.add_child(b)
	keypad.add_child(row)
	_pages["keypad"] = keypad
	# Apps: none yet.
	# Apps: six dashed spaces for the apps to come (style.css .device-apps), and the word that there are none yet.
	var apps := VBoxContainer.new()
	apps.add_theme_constant_override("separation", 6)
	var spaces := Control.new()
	spaces.custom_minimum_size = Vector2(0, 42)
	spaces.draw.connect(
		func() -> void:
			var cell := 18.0
			var gap := 8.0
			var x0 := roundf((spaces.size.x - (cell * 3 + gap * 2)) / 2.0)
			for i in 6:
				var at := Vector2(x0 + (i % 3) * (cell + gap), 4 + (i / 3) * (cell + gap / 2.0))
				for d in range(0, int(cell), 3):
					for e: Rect2 in [
						Rect2(at.x + d, at.y, 2, 1),
						Rect2(at.x + d, at.y + cell - 1, 2, 1),
						Rect2(at.x, at.y + d, 1, 2),
						Rect2(at.x + cell - 1, at.y + d, 1, 2)
					]:
						spaces.draw_rect(e, Color(GLOW, 0.4))
	)
	apps.add_child(spaces)
	var none := Label.new()
	none.text = "No apps installed"
	none.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	none.add_theme_color_override("font_color", Color(INK, 0.6))
	apps.add_child(none)
	_pages["apps"] = apps
	for p: Control in _pages.values():
		stack.add_child(p)
	var tabs := HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("separation", 2)
	for t: Array in [["contacts", tr("Contacts")], ["keypad", tr("Keypad")], ["apps", tr("Apps")]]:
		var b := Button.new()
		b.text = t[1]
		b.add_theme_font_size_override("font_size", 10)
		b.pressed.connect(_tab.bind(t[0]))
		tabs.add_child(b)
		_tabs[t[0]] = b
	v.add_child(tabs)
	_tab("contacts", true)


func open() -> void:
	UiBits.fade_in(self)
	visible = true
	# The glass as tall as its tallest page.
	var tallest := 0.0
	for p: Control in _pages.values():
		tallest = maxf(tallest, p.get_combined_minimum_size().y)
	_stack.custom_minimum_size.y = tallest
	# Held up at the bottom middle, as the prototype's.
	reset_size()
	position = Vector2(roundf(160.0 - size.x / 2.0), 180.0 - size.y - 6.0)
	Sfx.play("devOpen")
	_tabs["contacts"].grab_focus.call_deferred()


func close() -> void:
	if not visible:
		return
	visible = false
	closed.emit()
	Sfx.play("devClose")


func _tab(which: String, quiet := false) -> void:
	if not quiet:
		Sfx.play("devTab")
	for k: String in _pages:
		_pages[k].visible = k == which


func _key(k: String) -> void:
	_calling = false
	if _digits.length() < 12:
		_digits += k
	Sfx.play("devKey" + {"*": "star", "#": "hash"}.get(k, k))
	_number.text = _digits


func _del() -> void:
	_calling = false
	if _digits == "":
		Sfx.play("devNo")
		return
	Sfx.play("devTab")
	_digits = _digits.left(-1)
	_number.text = _digits


func _dial() -> void:
	if _digits == "" or _calling:
		if _digits == "":
			Sfx.play("devNo")
		return
	_calling = true
	Sfx.play("devNobody")
	_number.text = "Calling..."
	await get_tree().create_timer(3.0).timeout
	if not _calling:
		return
	_number.text = "No answer"
	await get_tree().create_timer(1.6).timeout
	if _calling:
		_calling = false
		_digits = ""
		_number.text = ""


func _process(_delta: float) -> void:
	if visible:
		_aerial.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause")):
		get_viewport().set_input_as_handled()
		close()
