class_name Menu
extends CanvasLayer
## The pause menu: Esc or a controller's Start. The game stops underneath (the tree pauses, so a trip's clock,
## tweens and typing all wait) and the menu runs on its own. Items are plain text; the focused one turns gold
## with a bobber beside it. Up and down (arrows, d-pad) move, Enter or A picks, left and right set a volume
## (or a click on its pips), and left and right also step a setting either way. The first page is short (owner,
## 2026-12-08: easier to use): Resume, leave a trip (dropped, as the prototype's Leave: no fish, no pay), tune
## the reel again, the time of day, then a page each for Sound (music, the next song, volumes), Display
## (fullscreen, CRT, pointer), Accessibility (motion, Odile's text speed, fish pull, colorblind-safe colors,
## all settings to default) and Controls (the keys), then Start over, a bug report to copy, quit (desktop
## only). Esc on a page goes back to the first.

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
var _pull: Button
var _colors: Button
var _pointer: Button
var _crt: Button
var _time: Button
## The Time of day page's choices, by setting.
var _time_btns := {}
var _weather: Button
var _weather_btns := {}
var _access: VBoxContainer
var _access_btn: Button
## The pages after the first, and the first page's row that opens each (focused again on the way back).
var _pages: Array[VBoxContainer] = []
var _opener := {}
## How many values each setting row steps through (left takes it back one: that many minus one presses).
var _steps := {}
var _key_rows := {}
var _volume_pips := {}
## The action waiting for its new key, and why the last one was turned down.
var _capturing := ""
var _refused := {}
var _confirm: PanelContainer
var _cursor: Node2D
var _t := 0.0


func _init() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false


func _center_panel() -> void:
	_panel.position = (Screen.safe.get_center() - _panel.size / 2).round()


func build(base: Theme) -> void:
	# (Menu items are text, not boxes: the MenuItem variation; the cursor shows focus.)
	var root := Control.new()
	root.theme = base
	# The whole view (not the picture's frame): the menu centers on the screen.
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	var dim := ColorRect.new()
	dim.color = Color(Palette.SHADOW, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	_panel = PanelContainer.new()
	root.add_child(_panel)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 0)
	_panel.add_child(_box)
	# The title row: Paused, then the version and a bug report to copy (in the row, so the menu is no taller).
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 6)
	_box.add_child(top)
	var title := Label.new()
	title.text = "Paused"
	title.add_theme_color_override("font_color", UiTheme.GOLD)
	title.add_theme_font_size_override("font_size", 11)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	var ver := UiBits.label("v" + BugReport.version(), 10, Palette.DIM)
	top.add_child(ver)
	_button(tr("Resume"), close)
	_leave = _button(
		tr("Leave this trip"),
		func() -> void:
			close()
			leave_trip.emit()
	)
	_tune = _button(
		tr("Tune your reel"),
		func() -> void:
			close()
			tune.emit()
	)
	# Time of day on the first page (owner, 2026-12-08); it opens its own page of choices, so nothing changes
	# while looking through them: a choice sets it and comes back.
	var times := _page(tr("Time of day"))
	_time = _button("", func() -> void: _show(times), _box)
	_opener[times] = _time
	for t: String in Settings.TIMES:
		_time_btns[t] = _button(
			"",
			func() -> void:
				Settings.time_of_day = t
				DayNight.refresh()
				_show(_box),
			times
		)
	_back(times)
	# Weather, the same way (owner, 2026-12-08): Auto or one kind kept.
	var skies := _page(tr("Weather"))
	_weather = _button("", func() -> void: _show(skies), _box)
	_opener[skies] = _weather
	for w: String in Settings.WEATHERS:
		_weather_btns[w] = _button(
			"",
			func() -> void:
				Settings.weather = w
				_show(_box),
			skies
		)
	_back(skies)
	var sound := _page(tr("Sound"))
	var display := _page(tr("Display"))
	_access = _page(tr("Accessibility"))
	var controls := _page(tr("Controls"))
	_opener[sound] = _button(tr("Sound"), func() -> void: _show(sound))
	_opener[display] = _button(tr("Display"), func() -> void: _show(display))
	_access_btn = _button(tr("Accessibility"), func() -> void: _show(_access))
	_opener[_access] = _access_btn
	_opener[controls] = _button(tr("Controls"), func() -> void: _show(controls))
	_over = _button(tr("Start over"), _ask_start_over)
	# (A lambda captures a local as it is when made, so the button goes through a holder filled after.)
	var held: Array[Button] = [null]
	var report := _button(
		tr("Copy a bug report"),
		func() -> void:
			DisplayServer.clipboard_set(BugReport.text())
			held[0].text = tr("Copied")
			get_tree().create_timer(2.0, true).timeout.connect(func() -> void: held[0].text = tr("Copy a bug report"))
	)
	held[0] = report
	report.add_theme_color_override("font_color", Palette.DIM)
	if OS.has_feature("pc"):
		_button(tr("Quit"), func() -> void: get_tree().quit())
	# --- Sound
	_music = _option(
		2,
		func() -> void:
			Music.set_on(not Settings.music_on)
			_label_music(),
		sound
	)
	_song = _button(
		"",
		func() -> void:
			if Settings.music_on:
				Music.next(),
		sound
	)
	# A long song name is cut off rather than widening the menu.
	_song.clip_text = true
	for bus: String in Settings.BUSES:
		_pips(
			{"Master": tr("Volume"), "Sfx": tr("Sounds"), "Ambience": tr("Around the lake")}.get(bus, bus), bus, sound
		)
	_button(
		tr("Default volume"),
		func() -> void:
			Settings.reset_volume()
			for bus: String in _volume_pips:
				_volume_pips[bus].value = int(Settings.volume[bus] / 10)
				_volume_pips[bus].queue_redraw(),
		sound
	)
	_back(sound)
	# --- Display
	_full = _option(
		2,
		func() -> void:
			Settings.set_fullscreen(not Settings.fullscreen)
			_label_full(),
		display
	)
	_crt = _option(
		Settings.CRTS.size(),
		func() -> void:
			Settings.next_crt()
			_label_full(),
		display
	)
	_pointer = _option(
		Settings.POINTER_SIZES.size(),
		func() -> void:
			Settings.next_pointer_size()
			_label_full(),
		display
	)
	_back(display)
	_build_access(controls)
	_panel.resized.connect(_center_panel)
	Screen.changed.connect(_center_panel)
	_cursor = Node2D.new()
	_cursor.draw.connect(_draw_cursor)
	root.add_child(_cursor)


## The Accessibility page (Motion, Odile's text, Fish pull, Colors, All settings to default) and the Controls page
## (a row per key: Enter or a click, then the new key; Default keys).
func _build_access(controls: VBoxContainer) -> void:
	_motion = _option(
		Settings.MOTIONS.size(),
		func() -> void:
			Settings.next_motion()
			_label_speed(),
		_access
	)
	_speed = _option(
		Settings.TEXT_SPEEDS.size(),
		func() -> void:
			Settings.next_text_speed()
			_label_speed(),
		_access
	)
	_pull = _option(
		Settings.PULLS.size(),
		func() -> void:
			Settings.next_pull()
			_label_speed(),
		_access
	)
	_colors = _option(
		2,
		func() -> void:
			Settings.set_safe_colors(not Settings.safe_colors)
			_label_speed(),
		_access
	)
	for action: String in Settings.KEYS:
		_key_rows[action] = _button(
			"",
			func() -> void:
				_capturing = action
				_refused.erase(action)
				_label_keys(),
			controls
		)
		# Why a key was turned down can run long: cut off, never widening the page.
		_key_rows[action].clip_text = true
	_button(
		tr("Default keys"),
		func() -> void:
			Settings.reset_keys()
			_refused.clear()
			_label_keys(),
		controls
	)
	_back(controls)
	# Everything, volumes and fullscreen too: a second press within 3 s does it.
	var reset_held: Array[Button] = [null]
	var reset_all := _button(
		tr("All settings to default"),
		func() -> void:
			var me: Button = reset_held[0]
			if me.text == tr("All settings to default"):
				me.text = tr("Press again to reset all")
				get_tree().create_timer(3.0, true).timeout.connect(
					func() -> void: me.text = tr("All settings to default")
				)
				return
			me.text = tr("All settings to default")
			Settings.reset_all()
			Music.set_on(true)
			_refused.clear()
			_label_keys()
			_label_speed()
			_label_music()
			_label_full()
			for bus: String in _volume_pips:
				_volume_pips[bus].value = int(Settings.volume[bus] / 10)
				_volume_pips[bus].queue_redraw(),
		_access
	)
	reset_held[0] = reset_all
	_back(_access)


## Shows a page of the menu and focuses its first item (on the way back, the first page's row for the page left).
func _show(page: VBoxContainer) -> void:
	var was: VBoxContainer = null
	for p: VBoxContainer in _pages:
		if p.visible:
			was = p
	_capturing = ""
	_refused.clear()
	_box.visible = page == _box
	for p: VBoxContainer in _pages:
		p.visible = p == page
	_label_speed()
	_label_keys()
	_label_full()
	_label_music()
	_fit_pages()
	if page == _box:
		(_opener[was] if was != null else _box.get_child(1)).grab_focus()
	else:
		page.get_child(1).grab_focus()


## A page after the first: its title, then its rows (in the same panel, hidden until opened).
func _page(title_text: String) -> VBoxContainer:
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 0)
	page.visible = false
	_panel.add_child(page)
	var title := Label.new()
	title.text = title_text
	title.add_theme_color_override("font_color", UiTheme.GOLD)
	title.add_theme_font_size_override("font_size", 11)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	page.add_child(title)
	_pages.append(page)
	return page


## A setting row: Enter, a click or right steps it on; left steps it back (its `steps` values round).
func _option(steps: int, on_press: Callable, box: VBoxContainer) -> Button:
	var b := _button("", on_press, box)
	_steps[b] = {"steps": steps, "press": on_press}
	return b


func _back(page: VBoxContainer) -> void:
	_button(tr("Back"), func() -> void: _show(_box), page)


func open() -> void:
	_leave.visible = in_trip
	_tune.visible = can_tune
	# Once there's something to lose or replay (the prototype's brand_new?; the opening counts, owner 2026-12-08),
	# and not mid-trip.
	var d: Dictionary = Save.data
	_over.visible = (
		not in_trip
		and (
			d.get("opened", false)
			or Hud.stage() > 0
			or d["tutorial_done"]
			or not d["pace"].is_empty()
			or not d["notes_seen"].is_empty()
		)
	)
	_label_full()
	_label_music()
	_show(_box)
	visible = true
	get_tree().paused = true
	Sfx.play("click")
	_box.get_child(1).grab_focus()


## Every page the size of the biggest, so the panel stays put switching between them.
func _fit_pages() -> void:
	var all: Array[VBoxContainer] = [_box]
	all.append_array(_pages)
	var showing := all.map(func(p: VBoxContainer) -> bool: return p.visible)
	var size := Vector2(150, 0)
	for p: VBoxContainer in all:
		p.custom_minimum_size = Vector2.ZERO
		p.visible = true
		size = size.max(p.get_combined_minimum_size())
	for i in all.size():
		all[i].visible = showing[i]
		all[i].custom_minimum_size = size
	_panel.reset_size()


## Start over? (layouts.ex start-over-dialog): what goes and what stays, Keep playing (focused) or Start over.
## Whether Start over also puts the time of day and weather back to Auto (asked when either is held).
var _clock_auto := false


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
	# gdlint: ignore=max-line-length
	text.text = "Money, level, tackle, permits, fish, stars and your pace go back to the start, and the game opens again from the beginning. Your logbook keeps your trips."
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size = Vector2(200, 0)
	text.add_theme_font_size_override("font_size", 10)
	v.add_child(text)
	# Time of day or weather held on one setting (owner, 2026-12-08): back to Auto with the fresh start, ticked; a
	# press keeps the setting.
	_clock_auto = Settings.time_of_day != "auto" or Settings.weather != "auto"
	if _clock_auto:
		var held: Array[String] = []
		if Settings.time_of_day != "auto":
			held.append(_time_name(Settings.time_of_day))
		if Settings.weather != "auto":
			held.append(String(Settings.weather).capitalize())
		var what := (
			tr("Time of day")
			if Settings.weather == "auto"
			else (tr("Weather") if Settings.time_of_day == "auto" else tr("Time of day and weather"))
		)
		var tick := Button.new()
		tick.theme_type_variation = "MenuItem"
		tick.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var paint := func() -> void:
			tick.text = "%s %s back to Auto (now %s)" % ["[x]" if _clock_auto else "[ ]", what, " and ".join(held)]
		paint.call()
		tick.pressed.connect(
			func() -> void:
				_clock_auto = not _clock_auto
				Sfx.play("click")
				paint.call()
		)
		v.add_child(tick)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 6)
	v.add_child(row)
	var keep := Button.new()
	keep.theme_type_variation = "MenuItem"
	keep.text = "Keep playing"
	keep.pressed.connect(_keep_playing)
	row.add_child(keep)
	var go := Button.new()
	go.theme_type_variation = "MenuItem"
	go.text = "Start over"
	go.add_theme_color_override("font_color", Palette.PINK)
	go.add_theme_color_override("font_focus_color", Palette.PINK)
	go.pressed.connect(_start_over)
	row.add_child(go)
	# Keys move between them in a fixed ring (owner, 2026-12-09: Start over couldn't be reached by keyboard).
	var order: Array[Control] = [keep, go]
	if v.get_child_count() > 3:
		order.push_front(v.get_child(2) as Control)
	for i in order.size():
		var here := order[i]
		var nxt := order[(i + 1) % order.size()]
		var prev := order[i - 1]
		here.focus_next = here.get_path_to(nxt)
		here.focus_previous = here.get_path_to(prev)
	keep.focus_neighbor_right = keep.get_path_to(go)
	keep.focus_neighbor_left = keep.get_path_to(go)
	go.focus_neighbor_left = go.get_path_to(keep)
	go.focus_neighbor_right = go.get_path_to(keep)
	var top := order[0] if order.size() > 2 else null
	for b: Control in [keep, go]:
		b.focus_neighbor_top = b.get_path_to(top) if top != null else b.get_path_to(b)
		b.focus_neighbor_bottom = b.get_path_to(b) if top == null else b.get_path_to(top)
	if top != null:
		for side: String in ["focus_neighbor_left", "focus_neighbor_right", "focus_neighbor_top"]:
			top.set(side, top.get_path_to(top))
		top.focus_neighbor_bottom = top.get_path_to(keep)
	_confirm.reset_size()
	_confirm.position = (Screen.safe.get_center() - _confirm.size / 2).round()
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
	curtain.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.get_parent().add_child(curtain)
	Music.restart()
	Ambience.to(0.0, 0.9)
	var tw := curtain.create_tween()
	tw.tween_property(curtain, "color:a", 1.0, 0.9)
	tw.tween_callback(
		func() -> void:
			Sfx.cut()
			if _clock_auto:
				Settings.clock_to_auto()
			Save.start_over()
			get_tree().paused = false
			# (Ink holds the dark over the reload: the curtain here goes with the old scene.)
			Ink.reload_dark(get_tree().reload_current_scene)
	)


func close() -> void:
	visible = false
	get_tree().paused = false
	Sfx.play("close")


func _process(delta: float) -> void:
	if visible:
		_t += delta
		_song.text = tr("Next song   %s") % Music.song_name()
		_cursor.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel")):
		get_viewport().set_input_as_handled()
		if is_instance_valid(_confirm):
			_keep_playing()
		elif not _box.visible:
			_show(_box)
		else:
			close()


## Left or right on a setting row: one step on, or (that many minus one) back round to the one before.
func _step(on: bool) -> void:
	var f := get_viewport().gui_get_focus_owner()
	if not _steps.has(f):
		return
	get_viewport().set_input_as_handled()
	var row: Dictionary = _steps[f]
	Sfx.play("click")
	for i in 1 if on else int(row["steps"]) - 1:
		(row["press"] as Callable).call()


## Waiting for a key: the next key pressed goes to that action (Esc puts it back as it was, unless it's Pause
## being set).
func _input(event: InputEvent) -> void:
	if (
		visible
		and _capturing == ""
		and (event.is_action_pressed("ui_left", true) or event.is_action_pressed("ui_right", true))
	):
		_step(event.is_action_pressed("ui_right", true))
		return
	if not visible or _capturing == "" or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	get_viewport().set_input_as_handled()
	var action := _capturing
	_capturing = ""
	if event.physical_keycode == KEY_ESCAPE and action != "pause":
		Sfx.play("close")
	else:
		var why := Settings.set_key(action, event)
		if why == "":
			_refused.erase(action)
			Sfx.play("click")
		else:
			_refused[action] = why
			Sfx.play("tick")
	_label_keys()


## The cursor: a little bobber floating beside the focused item.
func _draw_cursor() -> void:
	var f := _cursor.get_viewport().gui_get_focus_owner()
	if not visible or f == null or not _panel.is_ancestor_of(f):
		return
	var r := f.get_global_rect()
	var at := Vector2(r.position.x + 2, round(r.position.y + r.size.y / 2.0 - 2) + sin(_t * 4.0) * 0.6)
	_cursor.draw_rect(Rect2(at, Vector2(3, 2)), Palette.PINK)
	_cursor.draw_rect(Rect2(at + Vector2(0, 2), Vector2(3, 2)), Palette.INK)
	_cursor.draw_rect(Rect2(at + Vector2(1, -2), Vector2(1, 2)), Palette.FRAME)


func _label_speed() -> void:
	_motion.text = (
		tr("Motion          %s") % {"auto": tr("Auto"), "full": tr("Full"), "reduced": tr("Reduced")}[Settings.motion]
	)
	_speed.text = (
		tr("Odile's text    %s")
		% (
			{
				"slow": tr("Slow"),
				"normal": tr("Normal"),
				"fast": tr("Fast"),
				"fastest": tr("Fastest"),
				"instant": tr("Instant")
			}
			. get(Settings.text_speed, Settings.text_speed.capitalize())
		)
	)
	_pull.text = tr("Fish pull       %d%%") % Settings.pull
	_colors.text = tr("Colors          %s") % (tr("Colorblind-safe") if Settings.safe_colors else tr("Standard"))


func _label_pointer() -> void:
	_pointer.text = (
		tr("Pointer         %s")
		% {"small": tr("Small"), "medium": tr("Medium"), "large": tr("Large")}[Settings.pointer_size]
	)


## Each key row: the action and its key, "press a key" while it waits, or why the last key was turned down.
func _label_keys() -> void:
	for action: String in _key_rows:
		var shown: String = Settings.key_label(action)
		if action == _capturing:
			shown = tr("press a key")
		elif _refused.has(action):
			shown = _refused[action]
		_key_rows[action].text = "%s%s" % [tr(String(Settings.KEYS[action][0])).rpad(16), shown]


func _label_music() -> void:
	_music.text = tr("Play music      %s") % (tr("On") if Settings.music_on else tr("Off"))
	_song.text = tr("Next song   %s") % Music.song_name()
	# Dimmed, not hidden, with the music off: the rows under it stay where they are.
	_song.disabled = not Settings.music_on
	_song.focus_mode = Control.FOCUS_ALL if Settings.music_on else Control.FOCUS_NONE


func _label_full() -> void:
	_full.text = tr("Fullscreen      %s") % (tr("On") if Settings.fullscreen else tr("Off"))
	_crt.text = tr("CRT filter      %s") % {"off": tr("Off"), "soft": tr("Soft"), "strong": tr("Strong")}[Settings.crt]
	for t: String in _time_btns:
		(_time_btns[t] as Button).text = ("> " if t == Settings.time_of_day else "  ") + _time_name(t)
	_time.text = tr("Time of day     %s") % _time_name(Settings.time_of_day)
	for w: String in _weather_btns:
		(_weather_btns[w] as Button).text = ("> " if w == Settings.weather else "  ") + _weather_name(w)
	_weather.text = tr("Weather         %s") % _weather_name(Settings.weather)
	# Dimmed while the opening comes down from space (DayNight.locked), like Next song with the music off.
	_time.disabled = DayNight.locked
	_time.focus_mode = Control.FOCUS_NONE if DayNight.locked else Control.FOCUS_ALL
	_label_pointer()


func _weather_name(w: String) -> String:
	return {
		"auto": tr("Auto"),
		"clear": tr("Clear"),
		"rain": tr("Rain"),
		"fog": tr("Fog"),
		"storm": tr("Storm"),
		"snow": tr("Snow")
	}[w]


func _time_name(t: String) -> String:
	return {
		"auto": tr("Auto"), "morning": tr("Morning"), "day": tr("Day"), "evening": tr("Evening"), "night": tr("Night")
	}[t]


func _button(text: String, on_press: Callable, box: VBoxContainer = null) -> Button:
	var b := Button.new()
	b.text = text
	b.theme_type_variation = "MenuItem"
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.focus_entered.connect(func() -> void: Sfx.play("blip"))
	b.pressed.connect(
		func() -> void:
			Sfx.play("click")
			on_press.call()
	)
	(box if box != null else _box).add_child(b)
	return b


func _pips(text: String, bus: String, box: VBoxContainer) -> void:
	var p := Pips.new()
	p.label = text
	p.value = int(Settings.volume[bus] / 10)
	p.changed.connect(
		func(v: int) -> void:
			Settings.set_volume(bus, v * 10)
			Sfx.play("tick")
	)
	p.focus_entered.connect(func() -> void: Sfx.play("blip"))
	box.add_child(p)
	_volume_pips[bus] = p


## A volume as ten pips: left and right (or a click) set it.
class Pips:
	extends Control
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
		draw_string(
			font, Vector2(10, 9), label, HORIZONTAL_ALIGNMENT_LEFT, -1, get_theme_font_size("font_size", "Label"), col
		)
		for i in 10:
			var r := Rect2(Vector2(LEFT + i * (PIP.x + 1), 3), PIP)
			draw_rect(r, (UiTheme.GOLD if has_focus() else Palette.GOOD) if i < value else Palette.WINDOW)
