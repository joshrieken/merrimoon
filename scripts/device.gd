class_name Device
extends PanelContainer
## The Moonpager, the angler's handheld (the prototype's Device hook, HomeLive #device): Contacts (Odile, who
## calls her), a Keypad (it dials, but nobody's number is known yet: "No answer") and Apps (empty: apps get
## installed on it later, as the story brings them). Esc or Close puts it away.

signal call_odile
## Put away (the x, Esc, or calling Odile from Contacts).
signal closed

const GLOW := Palette.GLOW
## The aerial (its light lit or dim) and the signal bars: sprites in art/src/device.aseprite.
const AERIAL_ON := preload("res://art/device/aerial_on.png")
const AERIAL_OFF := preload("res://art/device/aerial_off.png")
const SIGNAL := preload("res://art/device/signal.png")
## The name on its top bar: a dark pill with a crescent and MOONPAGER (owner, 2026-12-09).
const WORDMARK := preload("res://art/device/wordmark.png")
## How often the signal bars sweep, and how often the top one flickers (seconds).
const SIGNAL_EVERY := 4.0
const SIGNAL_FLICKER := 11.0
const INK := Palette.INK

var _pages := {}
var _tabs := {}
var _number: Label
var _digits := ""
var _calling := false
var _aerial: Node2D
var _stack: MarginContainer
## The apps: what's installed (Save's apps) and what can be, in order; the Apps page's spaces, the line to type
## to install the next, the keyboard (how far out, 0..1) and the key last pressed on it.
const APPS := [{"id": "log", "name": "Logbook", "cmd": "log"}, {"id": "notes", "name": "Notes", "cmd": "notes"}]
var _slots: Control
var _tell: HBoxContainer
var _tell_face: OdileFace
var _tell_text: RichTextLabel
var _install: RichTextLabel
## The Notes app's page (Notes.entries): the list of them, or one being read.
var _note_list: VBoxContainer
var _note_text: RichTextLabel
var _note_back: Button
var _keys: Control
var _typed := 0
var _slip := false
var _kb := 0.0
var _kb_to := 0.0
var _pressed := ""
var _pressed_t := 0.0
signal open_app(id: String)


func _init() -> void:
	# Built like the prototype's (style.css .device): a purple case with an aerial whose tip blinks, a dark glass
	# screen under scanlines with a glowing bar along its top (Moonpager, the signal), Contacts as a row with her
	# face, and the tabs under the screen.
	# (Bigger, owner 2026-12-08: room for its apps, the Logbook first.)
	# (Bigger again, owner 2026-12-08: "bigger in general", as wide as a call on it.)
	custom_minimum_size = Vector2(216, 0)
	theme_type_variation = "Device"
	var aerial := Node2D.new()
	aerial.draw.connect(
		func() -> void:
			var on := int(Time.get_ticks_msec() / 1200.0) % 2 == 0
			aerial.draw_texture(AERIAL_ON if on else AERIAL_OFF, Vector2(10, -12))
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
	close_btn.tooltip_text = tr("Put away")
	close_btn.custom_minimum_size = Vector2(15, 15)
	close_btn.pressed.connect(self.close)
	# A drawn X (a lowercase letter sat low, set by the capitals' height): 5 by 5, centered on the button's whole
	# inside (rows 1 to h-2, as Hud's old menu button: an icon reads centered there), sunk a pixel while pressed.
	close_btn.draw.connect(
		func() -> void:
			var sink := 1.0 if close_btn.is_pressed() else 0.0
			var c := Vector2(
				roundf(close_btn.size.x / 2.0) - 3.0, roundf((1.0 + close_btn.size.y - 2.0) / 2.0) - 2.0 + sink
			)
			for i in 5:
				close_btn.draw_rect(Rect2(c + Vector2(i, i), Vector2.ONE), INK)
				close_btn.draw_rect(Rect2(c + Vector2(4 - i, i), Vector2.ONE), INK)
	)
	top.add_child(close_btn)
	v.add_child(top)
	var screen := PanelContainer.new()
	screen.theme_type_variation = "DeviceScreen"
	screen.custom_minimum_size = Vector2(0, 112)
	v.add_child(screen)
	var inside := VBoxContainer.new()
	inside.add_theme_constant_override("separation", 3)
	screen.add_child(inside)
	var bar := Control.new()
	bar.custom_minimum_size = Vector2(0, 11)
	bar.draw.connect(
		func() -> void:
			bar.draw_rect(Rect2(Vector2(-3, -3), Vector2(bar.size.x + 6, 14)), GLOW)
			bar.draw_texture(WORDMARK, Vector2(0, 1))
			draw_signal(bar, Vector2(bar.size.x - 12, 0))
	)
	inside.add_child(bar)
	_tick(bar)
	# The pages, each the full width of the glass; the glass kept as tall as the tallest (the keypad), so switching
	# tabs moves nothing.
	var stack := MarginContainer.new()
	stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	inside.add_child(stack)
	_stack = stack
	# The little keyboard that slides up over the bottom of the glass while there's something to type (just for
	# show: its keys light as they're typed).
	_keys = Control.new()
	_keys.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_keys.draw.connect(_draw_keys)
	screen.add_child(_keys)
	# Scanlines on the glass, under what's on the screen (owner, 2026-12-09: not across her face).
	var lines := Control.new()
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lines.draw.connect(
		func() -> void:
			for y in range(0, int(lines.size.y), 3):
				lines.draw_rect(Rect2(0, y, lines.size.x, 1), Color(Palette.VEIL, 0.16))
	)
	screen.add_child(lines)
	screen.move_child(lines, inside.get_index())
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
	# Keys their own size, the pad centered (owner, 2026-12-08: narrower).
	var grid := GridContainer.new()
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 1)
	grid.add_theme_constant_override("v_separation", 1)
	for k: String in ["1", "2", "3", "4", "5", "6", "7", "8", "9", "*", "0", "#"]:
		var b := Button.new()
		b.text = k
		b.add_theme_font_size_override("font_size", 10)
		b.custom_minimum_size = Vector2(28, 0)
		b.pressed.connect(_key.bind(k))
		grid.add_child(b)
	keypad.add_child(grid)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 1)
	for kb: Array in [["Del", _del], ["Call", _dial]]:
		var b := Button.new()
		b.text = kb[0]
		b.add_theme_font_size_override("font_size", 10)
		b.custom_minimum_size = Vector2(42, 0)
		b.pressed.connect(kb[1])
		row.add_child(b)
	keypad.add_child(row)
	_pages["keypad"] = keypad
	# Apps (owner, 2026-12-08): six spaces; an app ready to install waits in one as an outline with its name, and
	# typing "Install <name>" (the line under them, its next letter lit) installs it. The Logbook is the first;
	# installed, choosing it opens the logbook.
	var apps := VBoxContainer.new()
	apps.add_theme_constant_override("separation", 4)
	_slots = Control.new()
	_slots.custom_minimum_size = Vector2(0, 62)
	_slots.mouse_filter = Control.MOUSE_FILTER_STOP
	_slots.draw.connect(_draw_slots)
	_slots.gui_input.connect(_slots_input)
	apps.add_child(_slots)
	_install = RichTextLabel.new()
	_install.bbcode_enabled = true
	_install.fit_content = true
	_install.scroll_active = false
	_install.add_theme_font_override("normal_font", UiTheme.font())
	_install.add_theme_font_size_override("normal_font_size", 11)
	_install.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# One line, its width given: measured before it's laid out, a wrapping line takes a letter a row and the page
	# (and the Moonpager) grows far too tall.
	_install.autowrap_mode = TextServer.AUTOWRAP_OFF
	_install.custom_minimum_size = Vector2(180, 14)
	# (Above the spaces: the keyboard rises over the bottom of the glass.)
	apps.add_child(_install)
	apps.move_child(_install, 0)
	# Odile's note the first time an app waits (Save's apps_told): her face and how to install it.
	_tell = HBoxContainer.new()
	_tell.add_theme_constant_override("separation", 4)
	_tell.visible = false
	# Her face centered against her words, a little in from the glass's edge (owner, 2026-12-09: lined up).
	var tf_pad := MarginContainer.new()
	tf_pad.add_theme_constant_override("margin_left", 2)
	tf_pad.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var tf := Panel.new()
	tf.theme_type_variation = "CommFrame"
	tf.custom_minimum_size = Vector2(26, 26)
	_tell_face = OdileFace.new(1)
	_tell_face.position = Vector2(1, 1)
	tf.add_child(_tell_face)
	tf_pad.add_child(tf)
	_tell.add_child(tf_pad)
	_tell_text = RichTextLabel.new()
	_tell_text.bbcode_enabled = true
	_tell_text.fit_content = true
	_tell_text.scroll_active = false
	_tell_text.custom_minimum_size = Vector2(164, 0)
	_tell_text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_tell_text.add_theme_font_size_override("normal_font_size", 10)
	_tell.add_child(_tell_text)
	apps.add_child(_tell)
	_pages["apps"] = apps
	_pages["notes"] = _build_notes()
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


## The signal bars, alive (owner, 2026-12-09): every few seconds they dip and fill back up left to right, as if
## finding the signal again, and now and then the top bar flickers. Each bar is its own columns of the art (3 wide).
static func draw_signal(c: CanvasItem, at: Vector2) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	var cycle := fmod(t, SIGNAL_EVERY)
	for i in 3:
		var a := 1.0
		# The sweep: all dim, then each back on in turn.
		if cycle < 0.25 + i * 0.14:
			a = 0.3
		# The flicker: the top bar off for a blink, once in a while.
		if i == 2 and fmod(t, SIGNAL_FLICKER) < 0.18 and fmod(t * 10.0, 1.0) < 0.5:
			a = 0.3
		c.draw_texture_rect_region(
			SIGNAL, Rect2(at + Vector2(i * 4, 0), Vector2(3, 12)), Rect2(i * 4, 0, 3, 12), Color(1, 1, 1, a)
		)


## Redraws `bar` a few times a second while it's up, for the signal's life.
static func _tick(bar: Control) -> void:
	var t := Timer.new()
	t.wait_time = 0.07
	t.autostart = true
	t.timeout.connect(bar.queue_redraw)
	bar.add_child(t)


## The Moonpager's case on its own, `size` big, for a call on it (Comm): the purple case with its aerial blinking,
## the dark glass under scanlines with the glowing Moonpager bar along its top. What's on the screen goes over it.
static func make_case(size: Vector2) -> Control:
	var root := Control.new()
	root.size = size
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var body := Panel.new()
	body.theme_type_variation = "Device"
	body.size = size
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(body)
	var aerial := Control.new()
	aerial.mouse_filter = Control.MOUSE_FILTER_IGNORE
	aerial.draw.connect(
		func() -> void:
			var on := int(Time.get_ticks_msec() / 1200.0) % 2 == 0
			aerial.draw_texture(AERIAL_ON if on else AERIAL_OFF, Vector2(10, -12))
	)
	root.add_child(aerial)
	var blink := Timer.new()
	blink.wait_time = 0.3
	blink.autostart = true
	blink.timeout.connect(aerial.queue_redraw)
	root.add_child(blink)
	var glass := Panel.new()
	glass.theme_type_variation = "DeviceScreen"
	glass.position = Vector2(6, 6)
	glass.size = size - Vector2(12, 12)
	glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(glass)
	var bar := Control.new()
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.position = Vector2(3, 3)
	bar.size = Vector2(glass.size.x - 6, 11)
	bar.draw.connect(
		func() -> void:
			bar.draw_rect(Rect2(Vector2(-3, -3), Vector2(bar.size.x + 6, 14)), GLOW)
			bar.draw_texture(WORDMARK, Vector2(0, 1))
			draw_signal(bar, Vector2(bar.size.x - 12, 0))
	)
	glass.add_child(bar)
	_tick(bar)
	var lines := Control.new()
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lines.size = glass.size
	lines.draw.connect(
		func() -> void:
			for y in range(0, int(lines.size.y), 3):
				lines.draw_rect(Rect2(0, y, lines.size.x, 1), Color(Palette.VEIL, 0.16))
	)
	glass.add_child(lines)
	return root


func open() -> void:
	UiBits.fade_in(self)
	visible = true
	# The glass as tall as its tallest page, measured with Odile's note on the Apps page if it's still to come
	# (it was clipped when measured without it).
	var tell_due: bool = not _available().is_empty() and not Save.data.get("apps_told", false)
	if tell_due:
		_tell_text.text = Odile.markup(RegEx.create_from_string("^\\{[^}]*\\}\\s*").sub(_install_line(), ""))
		_tell.visible = true
		_slots.custom_minimum_size.y = 30.0
	var tallest := 0.0
	for p: Control in _pages.values():
		tallest = maxf(tallest, p.get_combined_minimum_size().y)
	if tell_due:
		_tell.visible = false
		_slots.custom_minimum_size.y = 62.0
	_stack.custom_minimum_size.y = tallest
	# Where it sits during Odile's calls (Comm.CASE), to the right, so the angler on the pier stays in view (owner,
	# 2026-12-10; it was held up at the bottom middle, as the prototype's). On a portrait screen, still the bottom
	# middle, under the picture.
	reset_size()
	if Screen.portrait:
		position = Vector2(roundf(160.0 - size.x / 2.0), 180.0 - size.y - 6.0)
	else:
		var c := Comm.CASE
		position = (c.position + (c.size - size) / 2.0).round()
	Sfx.play("devOpen")
	# Always back on Contacts (owner, 2026-12-08), whatever page it was put away on.
	_tab("contacts", true)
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
	if which == "notes":
		_fill_notes()
	_typed = 0
	# The first time an app waits on the Apps page, Odile says how to install it; the spaces go to one row for it.
	var tell: bool = which == "apps" and not _available().is_empty() and not Save.data.get("apps_told", false)
	_tell.visible = tell
	_slots.custom_minimum_size.y = 30.0 if tell else 62.0
	if tell:
		Save.data["apps_told"] = true
		Save.write()
		var said := _install_line()
		var mood := String(Odile.tag(said)["mood"])
		_tell_face.mood = mood if mood != "" else "happy"
		# (The line's tag sets her face; the words go without it.)
		_tell_text.text = Odile.markup(RegEx.create_from_string("^\\{[^}]*\\}\\s*").sub(said, ""))
		UiBits.type_in(_tell_text, _tell_face)
	_paint_install()


## Once the app's in, Odile's note switches off like an old TV (owner, 2026-12-08; Comm switches on the same way):
## squashed to a bright line, the line pulled in to a dot, gone; the spaces take back their room.
func _switch_off_tell() -> void:
	if not _tell.visible:
		return
	_tell.pivot_offset = _tell.size / 2.0
	var tw := create_tween()
	tw.tween_interval(0.35)
	tw.tween_property(_tell, "modulate", Color(1.6, 1.6, 1.6), 0.06)
	tw.tween_property(_tell, "scale:y", 0.06, 0.14).set_ease(Tween.EASE_IN)
	tw.tween_property(_tell, "scale:x", 0.0, 0.12).set_ease(Tween.EASE_IN)
	tw.tween_callback(
		func() -> void:
			_tell.visible = false
			_tell.scale = Vector2.ONE
			_tell.modulate = Color.WHITE
			_slots.custom_minimum_size.y = 62.0
	)


func _install_line() -> String:
	return String(GameData.odile["earshell"]["install"])


## The next app to install, or {}.
func _available() -> Dictionary:
	for a: Dictionary in APPS:
		if not a["id"] in Save.data.get("apps", []):
			return a
	return {}


## Typing to install: on the Apps page, while an app waits.
func _installing() -> bool:
	return visible and _pages["apps"].visible and not _available().is_empty()


func _paint_install() -> void:
	var a := _available()
	if a.is_empty():
		_install.text = "[center]%s[/center]" % tr("No more apps to install")
		_kb_to = 0.0
	else:
		var line := "/install %s" % a["cmd"]
		_install.text = "[center]%s[/center]" % UiBits.typed_markup(line, _typed, _slip, Color(INK, 0.45), INK)
		# (Up once the typing starts while her note is showing, so it's read first.)
		_kb_to = 1.0 if _installing() and (_typed > 0 or not _tell.visible) else 0.0
	_slots.queue_redraw()


func _input(event: InputEvent) -> void:
	if not _installing() or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var key := event as InputEventKey
	if key.unicode < 32 or key.ctrl_pressed or key.meta_pressed:
		return
	get_viewport().set_input_as_handled()
	var line := "/install %s" % _available()["cmd"]
	var ch := char(key.unicode)
	_pressed = ch.to_upper()
	_pressed_t = 0.2
	if ch.to_lower() == line[_typed].to_lower():
		_typed += 1
		_slip = false
		Sfx.play("devKey%d" % (_typed % 10))
		if _typed >= line.length():
			Save.data["apps"].append(_available()["id"])
			Save.write()
			Sfx.play("cleared")
			_typed = 0
			_switch_off_tell()
	else:
		_slip = true
		Sfx.play("devNo")
	_paint_install()


## The spaces: installed apps solid with their picture, the next to install dashed with its picture faint and its
## name, the rest empty dashes.
func _slot_rect(i: int) -> Rect2:
	var cell := Vector2(36, 26)
	var gap := 10.0
	var x0 := roundf((_slots.size.x - (cell.x * 3 + gap * 2)) / 2.0)
	return Rect2(Vector2(x0 + (i % 3) * (cell.x + gap), 2 + (i / 3) * (cell.y + 6)), cell)


func _draw_slots() -> void:
	var installed: Array = Save.data.get("apps", [])
	var next := _available()
	for i in 6:
		var r := _slot_rect(i)
		if r.end.y > _slots.size.y:
			continue
		var app: Dictionary = APPS[i] if i < APPS.size() else {}
		var have: bool = not app.is_empty() and app["id"] in installed
		if have:
			_slots.draw_rect(r, Color(GLOW, 0.18))
			_slots.draw_rect(r, GLOW, false, 1.0)
		else:
			for d in range(0, int(r.size.x), 3):
				_slots.draw_rect(Rect2(r.position.x + d, r.position.y, 2, 1), Color(GLOW, 0.4))
				_slots.draw_rect(Rect2(r.position.x + d, r.end.y - 1, 2, 1), Color(GLOW, 0.4))
			for d in range(0, int(r.size.y), 3):
				_slots.draw_rect(Rect2(r.position.x, r.position.y + d, 1, 2), Color(GLOW, 0.4))
				_slots.draw_rect(Rect2(r.end.x - 1, r.position.y + d, 1, 2), Color(GLOW, 0.4))
		if app.is_empty():
			continue
		# Its picture (the dock's, Hud.ICONS), and its name under the space while it waits.
		var icon: Array = Hud.ICONS[app["id"]]
		var at := r.position + Vector2(roundf((r.size.x - 12) / 2.0), 3)
		var a := 1.0 if have else 0.35
		for y in icon.size():
			for x in String(icon[y]).length():
				var c: String = icon[y][x]
				if c == "#" or c == "+":
					_slots.draw_rect(Rect2(at + Vector2(x, y), Vector2.ONE), Color(INK if c == "#" else GLOW, a))
		if have or app == next:
			var font := _slots.get_theme_default_font()
			var w := font.get_string_size(app["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
			_slots.draw_string(
				font,
				Vector2(r.position.x + (r.size.x - w) / 2.0, r.end.y - 2),
				app["name"],
				HORIZONTAL_ALIGNMENT_LEFT,
				-1,
				10,
				INK
			)


func _slots_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb == null or not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	for i in APPS.size():
		if _slot_rect(i).has_point(mb.position) and APPS[i]["id"] in Save.data.get("apps", []):
			Sfx.play("devTab")
			# (Notes opens on the Moonpager itself; the rest are pages over the lake.)
			if APPS[i]["id"] == "notes":
				_tab("notes", true)
				# (Under the Apps tab: that one stays lit.)
				_tabs["apps"].grab_focus()
			else:
				open_app.emit(APPS[i]["id"])


## The Notes app: a scrolling list of the notes by title; choosing one shows it whole with a Back above.
func _build_notes() -> Control:
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 2)
	_note_back = Button.new()
	_note_back.text = tr("< Notes")
	_note_back.add_theme_font_size_override("font_size", 10)
	_note_back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_note_back.pressed.connect(_fill_notes)
	page.add_child(_note_back)
	# (A fixed height, scrolling: a long list or note never makes the Moonpager taller.)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 70)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(scroll)
	var inside := VBoxContainer.new()
	inside.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inside.add_theme_constant_override("separation", 1)
	scroll.add_child(inside)
	_note_list = VBoxContainer.new()
	_note_list.add_theme_constant_override("separation", 1)
	inside.add_child(_note_list)
	_note_text = RichTextLabel.new()
	_note_text.bbcode_enabled = true
	_note_text.fit_content = true
	_note_text.scroll_active = false
	_note_text.add_theme_font_override("normal_font", UiTheme.font())
	_note_text.add_theme_font_size_override("normal_font_size", 10)
	_note_text.add_theme_color_override("default_color", INK)
	_note_text.custom_minimum_size = Vector2(170, 0)
	inside.add_child(_note_text)
	return page


## The list of notes (or a line saying there are none yet).
func _fill_notes() -> void:
	for c: Node in _note_list.get_children():
		c.queue_free()
	_note_text.visible = false
	_note_back.visible = false
	_note_list.visible = true
	var notes := Notes.entries()
	if notes.is_empty():
		_note_list.add_child(UiBits.label(tr("No notes yet."), 10, Color(INK, 0.7)))
	for n: Dictionary in notes:
		var b := Button.new()
		b.text = "%s: %s" % [n["title"], Odile.plain(String(n["text"]))]
		b.clip_text = true
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 10)
		b.custom_minimum_size = Vector2(170, 0)
		b.pressed.connect(_read_note.bind(n))
		_note_list.add_child(b)


func _read_note(n: Dictionary) -> void:
	Sfx.play("devTab")
	_note_list.visible = false
	_note_back.visible = true
	_note_text.visible = true
	_note_text.text = (
		"[color=#%s]%s[/color]\n%s" % [Palette.GOLD.to_html(false), n["title"], Odile.markup(String(n["text"]))]
	)


## The keyboard, risen `_kb` of its height over the bottom of the glass: three rows of little keys, the one just
## typed lit.
func _draw_keys() -> void:
	if _kb <= 0.0:
		return
	var rows := ["QWERTYUIOP", "ASDFGHJKL", "ZXCVBNM"]
	var h := 30.0
	var top := _keys.size.y - h * _kb
	_keys.draw_rect(Rect2(0, top, _keys.size.x, h), Palette.WINDOW_DEEP)
	_keys.draw_rect(Rect2(0, top, _keys.size.x, 1), Color(GLOW, 0.5))
	for r in rows.size():
		var row: String = rows[r]
		var kw := 9.0
		var x0 := roundf((_keys.size.x - row.length() * kw) / 2.0)
		for i in row.length():
			var lit := _pressed_t > 0.0 and _pressed == row[i]
			var kr := Rect2(x0 + i * kw, top + 3 + r * 8, kw - 1, 7)
			_keys.draw_rect(kr, GLOW if lit else Color(GLOW, 0.22))
	# The space bar.
	var sp := Rect2(roundf(_keys.size.x / 2.0 - 18), top + 3 + 3 * 8 - 1, 36, 3)
	_keys.draw_rect(sp, GLOW if _pressed_t > 0.0 and _pressed == " " else Color(GLOW, 0.22))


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


func _process(delta: float) -> void:
	if visible:
		_aerial.queue_redraw()
		# The keyboard sliding out, or away once the typing's done.
		_kb = move_toward(_kb, _kb_to if _installing() else 0.0, delta / 0.3)
		_pressed_t = maxf(0.0, _pressed_t - delta)
		_keys.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause")):
		get_viewport().set_input_as_handled()
		close()
