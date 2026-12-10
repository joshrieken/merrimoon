class_name DebugOverlay
extends CanvasLayer
## F1 in a debug build: the frame rate, the screen's state, the spot and the save's main numbers, top right, and
## test keys while it shows (F2 past the opening's words to Launch shuttle, F5 $500, F6 every gear a level up, F7
## this spot mastered, F8 every spot in the build open, F9 straight to fishing: the opening, Odile's hello and the
## tuning done; F10 the next weather, F12 the next time of day: neither is on the pause menu, owner 2026-12-09).
## Shift+F9 the fishing test (SwimTest: a constellation swim with a controller or a mouse, at home). Not added at all
## in a release build. (F3 and F4 are DeviceSim's.)

const HELP := (
	"F2 skip intro text\nF5 +$500  F6 gear+1\nF7 master spot\nF8 open spots\nF9 skip to fishing\n"
	+ "Shift+F9 fishing test\n"
	+ "F10 weather  F12 time of day\nShift+F12 a day in a minute\nCtrl+F12 a day in real time"
)

var main: Node
var _label: Label
## The clock while a day runs past (Shift+F12), on its own layer so it shows with the overlay hidden.
var _clock: Label


func _init(owner_main: Node) -> void:
	main = owner_main
	layer = 50
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	_label = Label.new()
	_label.theme = UiTheme.make()
	_label.add_theme_font_size_override("font_size", 10)
	_label.add_theme_color_override("font_shadow_color", Color.BLACK)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(_label)
	Screen.follow(
		self,
		func() -> void:
			_label.size = Vector2(200, 148)
			_label.position = Vector2(Screen.safe.end.x - 204, Screen.safe.position.y + 2)
	)


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F1:
		visible = not visible
		get_viewport().set_input_as_handled()
	elif visible and event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F9 and event.shift_pressed:
			get_viewport().set_input_as_handled()
			_swim_test()
			return
		if event.keycode == KEY_F12 and (event.shift_pressed or event.ctrl_pressed):
			get_viewport().set_input_as_handled()
			_day_clock(DayNight.CLOCK_REAL if event.ctrl_pressed else DayNight.CLOCK_DAY)
			return
		var tool: Callable = (
			{
				KEY_F2: _skip_intro,
				KEY_F5: _money,
				KEY_F6: _gear,
				KEY_F7: _master,
				KEY_F8: _open_spots,
				KEY_F9: _skip_to_fishing,
				KEY_F10: _next_weather,
				KEY_F12: _next_time
			}
			. get(event.keycode, Callable())
		)
		if tool.is_valid():
			get_viewport().set_input_as_handled()
			tool.call()
			Save.write()
			if main.state in [main.State.PICK, main.State.LOOK]:
				main._show_patches()


func _money() -> void:
	Save.data["gold"] = int(Save.data["gold"]) + 500


func _gear() -> void:
	var ups: Dictionary = Save.data["upgrades"]
	for u: Dictionary in GameData.upgrades:
		if u["kind"] == "gear":
			ups[u["id"]] = mini(int(ups.get(u["id"], 0)) + 1, int(u["max"]))


func _master() -> void:
	var spot: Dictionary = main.spot
	Save.data["stars"][str(int(spot["id"]))] = range(spot["goals"].size())
	for n: String in Rules.spot_fish(spot):
		if not n in Save.data["collection"]:
			Save.data["collection"].append(n)


func _open_spots() -> void:
	for s: Dictionary in GameData.spots:
		if not Rules.in_build(s):
			continue
		if s["path"] == null:
			if not int(s["id"]) in Save.data["permits"]:
				Save.data["permits"].append(int(s["id"]))
		elif Save.data["stars"].get(str(int(s["id"])), []).is_empty():
			Save.data["stars"][str(int(s["id"]))] = [0]


## The window as the CRT filter sees it (owner, 2026-12-10: lines uneven after a fullscreen launch): its size,
## the view's, and how many window pixels an art pixel is.
func _window_numbers() -> String:
	var root := get_tree().root
	return (
		"win %dx%d view %dx%d x%.1f"
		% [root.size.x, root.size.y, Screen.size.x, Screen.size.y, get_viewport().get_final_transform().x.x]
	)


## The fishing test, at home with the lake free (the overlay hides so it doesn't cover the water).
func _swim_test() -> void:
	if not main.home_free():
		return
	visible = false
	main.add_child(SwimTest.new(main))


func _skip_intro() -> void:
	if is_instance_valid(main.opening):
		main.opening.skip_to_launch()


func _skip_to_fishing() -> void:
	var d: Dictionary = Save.data
	d["opened"] = true
	d["tutorial_done"] = true
	if not "hello" in d["notes_seen"]:
		d["notes_seen"].append("hello")
	if not Save.tuned():
		d["pace"] = {"key": {"wpm": 40, "tuned": 40, "best": 40, "samples": []}}
	Save.write()
	get_tree().paused = false
	get_tree().reload_current_scene.call_deferred()


func _process(_delta: float) -> void:
	if not visible:
		return
	var d: Dictionary = Save.data
	_label.text = (
		"%d fps\n%s\n%s  spot %d\ntrips %d  $%d  lv %d\npace %d wpm%s\n%s"
		% [
			Engine.get_frames_per_second(),
			_window_numbers(),
			main.State.keys()[main.state],
			int(d["spot"]),
			int(d["trips"]),
			int(d["gold"]),
			int(d["level"]),
			Save.pace(),
			"  mastered" if Rules.mastered(d, main.spot) else "",
			HELP
		]
	)


## The next time of day (Settings.TIMES in turn: Auto, then each held), turning as it would.
## A whole day running past in a minute, on a clock (DayNight.run_clock), the hour at the top left; again to stop.
func _day_clock(secs: float) -> void:
	var on := DayNight.clock < 0.0
	DayNight.run_clock(on, secs)
	if on and _clock == null:
		var layer := CanvasLayer.new()
		layer.layer = 50
		main.add_child(layer)
		_clock = Label.new()
		_clock.theme = UiTheme.make()
		_clock.add_theme_font_size_override("font_size", 11)
		_clock.add_theme_color_override("font_shadow_color", Color.BLACK)
		layer.add_child(_clock)
		Screen.follow(layer, func() -> void: _clock.position = Screen.safe.position + Vector2(4, 30))
		_clock.process_mode = Node.PROCESS_MODE_ALWAYS
		get_tree().process_frame.connect(_tick_clock)
	if not on and _clock != null:
		_clock.get_parent().queue_free()
		_clock = null
		get_tree().process_frame.disconnect(_tick_clock)


func _tick_clock() -> void:
	if _clock == null:
		return
	var h := DayNight.clock
	var hour := int(h)
	var mins := int((h - hour) * 60.0) / 5 * 5
	var shown := hour % 12
	_clock.text = "%d:%02d %s" % [12 if shown == 0 else shown, mins, "am" if hour < 12 else "pm"]


func _next_time() -> void:
	var i := Settings.TIMES.find(Settings.time_of_day)
	Settings.time_of_day = Settings.TIMES[(i + 1) % Settings.TIMES.size()]
	DayNight.refresh()


## The next weather (Weather.KINDS in turn), easing in as it would.
func _next_weather() -> void:
	var i := Weather.KINDS.find(Weather.kind)
	Settings.weather = Weather.KINDS[(i + 1) % Weather.KINDS.size()]
