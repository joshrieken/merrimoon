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


func _init() -> void:
	position = Vector2(110, 24)
	custom_minimum_size = Vector2(100, 132)
	var box := StyleBoxFlat.new()
	box.bg_color = Palette.WINDOW_DEEP
	box.border_color = Palette.SLATE
	box.set_border_width_all(2)
	box.set_corner_radius_all(4)
	box.set_content_margin_all(5)
	add_theme_stylebox_override("panel", box)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	add_child(v)
	var bar := HBoxContainer.new()
	var title := Label.new()
	title.text = "Earshell"
	title.add_theme_color_override("font_color", GLOW)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(title)
	var close_btn := Button.new()
	close_btn.text = "x"
	close_btn.pressed.connect(self.close)
	bar.add_child(close_btn)
	v.add_child(bar)
	var screen := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Palette.DEVICE_PANEL
	sb.set_content_margin_all(3)
	screen.add_theme_stylebox_override("panel", sb)
	screen.custom_minimum_size = Vector2(0, 88)
	v.add_child(screen)
	var stack := Control.new()
	screen.add_child(stack)
	# Contacts: Odile.
	var contacts := VBoxContainer.new()
	var odile := Button.new()
	odile.text = "Odile  (The Merrimoon)"
	odile.alignment = HORIZONTAL_ALIGNMENT_LEFT
	odile.pressed.connect(func():
		Sfx.play("devTab")
		call_odile.emit())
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
	for k in ["1", "2", "3", "4", "5", "6", "7", "8", "9", "*", "0", "#"]:
		var b := Button.new()
		b.text = k
		b.custom_minimum_size = Vector2(26, 0)
		b.pressed.connect(_key.bind(k))
		grid.add_child(b)
	keypad.add_child(grid)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var del := Button.new()
	del.text = "Del"
	del.pressed.connect(_del)
	row.add_child(del)
	var dial := Button.new()
	dial.text = "Call"
	dial.pressed.connect(_dial)
	row.add_child(dial)
	keypad.add_child(row)
	_pages["keypad"] = keypad
	# Apps: none yet.
	var apps := VBoxContainer.new()
	var none := Label.new()
	none.text = "No apps installed"
	none.add_theme_color_override("font_color", Color(INK, 0.6))
	apps.add_child(none)
	_pages["apps"] = apps
	for p in _pages.values():
		stack.add_child(p)
	var tabs := HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	for t in [["contacts", "Contacts"], ["keypad", "Keypad"], ["apps", "Apps"]]:
		var b := Button.new()
		b.text = t[1]
		b.add_theme_font_size_override("font_size", 10)
		b.pressed.connect(_tab.bind(t[0]))
		tabs.add_child(b)
		_tabs[t[0]] = b
	v.add_child(tabs)
	_tab("contacts", true)


func open() -> void:
	visible = true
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
	for k in _pages:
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


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause")):
		get_viewport().set_input_as_handled()
		close()
