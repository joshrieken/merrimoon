class_name Menu
extends CanvasLayer
## The pause menu: Esc or a controller's Start. The game stops underneath (the tree pauses, so a trip's clock,
## tweens and typing all wait) and the menu runs on its own. Items are plain text; the focused one turns gold
## with a bobber beside it. Up and down (arrows, d-pad) move, Enter or A picks, left and right set a volume
## (or a click on its pips). Resume, leave a trip (dropped, as the prototype's Leave: no fish, no pay), tune the
## reel again, fullscreen, the volumes, quit (desktop only).

signal leave_trip
signal tune

var in_trip := false
var can_tune := false
var _panel: PanelContainer
var _box: VBoxContainer
var _leave: Button
var _tune: Button
var _full: Button
var _music: Button
var _song: Button
var _speed: Button
var _over: Button
var _motion: Button
var _confirm: PanelContainer
var _cursor: Node2D
var _t := 0.0


func _init() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false


func build(base: Theme) -> void:
	var theme := base.duplicate() as Theme
	# Menu items are text, not boxes: the cursor shows focus.
	for s in ["normal", "hover", "pressed", "focus", "disabled"]:
		var e := StyleBoxEmpty.new()
		e.content_margin_left = 10
		e.content_margin_right = 4
		theme.set_stylebox(s, "Button", e)
	theme.set_color("font_hover_color", "Button", UiTheme.ON_WIN)
	theme.set_color("font_pressed_color", "Button", UiTheme.GOLD)
	var root := Control.new()
	root.theme = theme
	root.size = Vector2(320, 180)
	add_child(root)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.016, 0.06, 0.55)
	dim.size = Vector2(320, 180)
	root.add_child(dim)
	_panel = PanelContainer.new()
	root.add_child(_panel)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 0)
	_panel.add_child(_box)
	var title := Label.new()
	title.text = "Paused"
	title.add_theme_color_override("font_color", UiTheme.GOLD)
	title.add_theme_font_size_override("font_size", 11)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_box.add_child(title)
	_button("Resume", close)
	_leave = _button("Leave this trip", func():
		close()
		leave_trip.emit())
	_tune = _button("Tune your reel", func():
		close()
		tune.emit())
	_full = _button("", func():
		Settings.set_fullscreen(not Settings.fullscreen)
		_label_full())
	_motion = _button("", func():
		Settings.next_motion()
		_label_speed())
	_speed = _button("", func():
		Settings.next_text_speed()
		_label_speed())
	_music = _button("", func():
		Music.set_on(not Settings.music_on)
		_label_music())
	_song = _button("", func():
		Music.next())
	for bus in Settings.BUSES:
		_pips({"Master": "Volume", "Sfx": "Sounds", "Ambience": "Around the lake"}.get(bus, bus), bus)
	_over = _button("Start over", _ask_start_over)
	if OS.has_feature("pc"):
		_button("Quit", func(): get_tree().quit())
	_panel.resized.connect(func(): _panel.position = ((Vector2(320, 180) - _panel.size) / 2).round())
	_cursor = Node2D.new()
	_cursor.draw.connect(_draw_cursor)
	root.add_child(_cursor)


func open() -> void:
	_leave.visible = in_trip
	_tune.visible = can_tune
	# Once there's something to lose (the prototype's brand_new?), and not mid-trip.
	var d: Dictionary = Save.data
	_over.visible = not in_trip and (Hud.stage() > 0 or d["tutorial_done"] or not d["pace"].is_empty() or not d["notes_seen"].is_empty())
	_label_full()
	_label_music()
	_label_speed()
	visible = true
	get_tree().paused = true
	Sfx.play("click")
	_box.get_child(1).grab_focus()


## Start over? (layouts.ex start-over-dialog): what goes and what stays, Keep playing (focused) or Start over.
func _ask_start_over() -> void:
	_panel.visible = false
	_confirm = PanelContainer.new()
	_panel.get_parent().add_child(_confirm)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	_confirm.add_child(v)
	var title := Label.new()
	title.text = "Start over?"
	title.add_theme_color_override("font_color", UiTheme.GOLD)
	title.add_theme_font_size_override("font_size", 11)
	v.add_child(title)
	var text := Label.new()
	text.text = "Money, level, tackle, permits, fish, stars and your pace go back to the start, and the game opens again from the beginning. Your logbook keeps your trips."
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size = Vector2(200, 0)
	text.add_theme_font_size_override("font_size", 10)
	v.add_child(text)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 6)
	v.add_child(row)
	var keep := Button.new()
	keep.text = "Keep playing"
	keep.pressed.connect(_keep_playing)
	row.add_child(keep)
	var go := Button.new()
	go.text = "Start over"
	go.add_theme_color_override("font_color", Palette.PINK)
	go.add_theme_color_override("font_focus_color", Palette.PINK)
	go.pressed.connect(_start_over)
	row.add_child(go)
	_confirm.reset_size()
	_confirm.position = ((Vector2(320, 180) - _confirm.size) / 2).round()
	Sfx.play("click")
	keep.grab_focus()


func _keep_playing() -> void:
	_confirm.queue_free()
	_confirm = null
	_panel.visible = true
	Sfx.play("close")
	_over.grab_focus()


## The dialog goes, everything fades to dark, then the save starts over and the game opens from the beginning.
func _start_over() -> void:
	_confirm.queue_free()
	_confirm = null
	var curtain := ColorRect.new()
	curtain.color = Color(Palette.SHADOW, 0.0)
	curtain.size = Vector2(320, 180)
	_panel.get_parent().add_child(curtain)
	Music.restart()
	Ambience.to(0.0, 0.9)
	var tw := curtain.create_tween()
	tw.tween_property(curtain, "color:a", 1.0, 0.9)
	tw.tween_callback(func():
		Sfx.cut()
		Save.start_over()
		get_tree().paused = false
		get_tree().reload_current_scene())


func close() -> void:
	visible = false
	get_tree().paused = false
	Sfx.play("close")


func _process(delta: float) -> void:
	if visible:
		_t += delta
		_song.text = "Next song   %s" % Music.song_name()
		_cursor.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel")):
		get_viewport().set_input_as_handled()
		if is_instance_valid(_confirm):
			_keep_playing()
		else:
			close()


## The cursor: a little bobber floating beside the focused item.
func _draw_cursor() -> void:
	var f := _cursor.get_viewport().gui_get_focus_owner()
	if not visible or f == null or not _box.is_ancestor_of(f):
		return
	var r := f.get_global_rect()
	var at := Vector2(r.position.x + 2, round(r.position.y + r.size.y / 2.0 - 2 + sin(_t * 4.0) * 0.6))
	_cursor.draw_rect(Rect2(at, Vector2(3, 2)), Palette.PINK)
	_cursor.draw_rect(Rect2(at + Vector2(0, 2), Vector2(3, 2)), Palette.INK)
	_cursor.draw_rect(Rect2(at + Vector2(1, -2), Vector2(1, 2)), Palette.FRAME)


func _label_speed() -> void:
	_motion.text = "Motion          %s" % {"auto": "Auto", "full": "Full", "reduced": "Reduced"}[Settings.motion]
	_speed.text = "Odile's text    %s" % Settings.text_speed.capitalize()


func _label_music() -> void:
	_music.text = "Play music      %s" % ("On" if Settings.music_on else "Off")
	_song.text = "Next song   %s" % Music.song_name()
	_song.visible = Settings.music_on


func _label_full() -> void:
	_full.text = "Fullscreen      %s" % ("On" if Settings.fullscreen else "Off")


func _button(text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.focus_entered.connect(func(): Sfx.play("blip"))
	b.pressed.connect(func():
		Sfx.play("click")
		on_press.call())
	_box.add_child(b)
	return b


func _pips(text: String, bus: String) -> void:
	var p := Pips.new()
	p.label = text
	p.value = int(Settings.volume[bus] / 10)
	p.changed.connect(func(v: int):
		Settings.set_volume(bus, v * 10)
		Sfx.play("tick"))
	p.focus_entered.connect(func(): Sfx.play("blip"))
	_box.add_child(p)


## A volume as ten pips: left and right (or a click) set it.
class Pips extends Control:
	signal changed(value: int)
	const PIP := Vector2(4, 5)
	const LEFT := 80.0
	var label := ""
	var value := 10

	func _init() -> void:
		focus_mode = Control.FOCUS_ALL
		custom_minimum_size = Vector2(LEFT + 10 * (PIP.x + 1), 12)
		focus_entered.connect(queue_redraw)
		focus_exited.connect(queue_redraw)

	func _gui_input(event: InputEvent) -> void:
		var d := 0
		if event.is_action_pressed("ui_left", true):
			d = -1
		elif event.is_action_pressed("ui_right", true):
			d = 1
		elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			grab_focus()
			_pick(clampi(int((event.position.x - LEFT) / (PIP.x + 1)) + 1, 0, 10))
			accept_event()
			return
		if d != 0:
			_pick(clampi(value + d, 0, 10))
			accept_event()

	func _pick(v: int) -> void:
		if v == value:
			return
		value = v
		changed.emit(v)
		queue_redraw()

	func _draw() -> void:
		var font := get_theme_font("font", "Label")
		var col := UiTheme.GOLD if has_focus() else UiTheme.ON_WIN
		draw_string(font, Vector2(10, 9), label, HORIZONTAL_ALIGNMENT_LEFT, -1, get_theme_font_size("font_size", "Label"), col)
		for i in 10:
			var r := Rect2(Vector2(LEFT + i * (PIP.x + 1), 3), PIP)
			draw_rect(r, (UiTheme.GOLD if has_focus() else Palette.GOOD) if i < value else Palette.WINDOW)
