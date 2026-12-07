extends Node
## The device's settings (not the save, which a cloud save may carry elsewhere): fullscreen and the volume of each
## audio bus, kept in user://settings.cfg and applied at launch. Also owns the input actions every screen shares:
## `pause` (Esc, a controller's Start) and F11 for fullscreen. Runs while the game is paused.

const PATH := "user://settings.cfg"
## Volume sliders by bus, 0-100, heard on a square curve so the middle sounds like the middle (as the prototype).
## The audio buses (PORT.md): Music, Sfx, Ambience (the night around the lake), and Voice, which goes through Sfx
## so the Sounds slider covers it until it gets a slider of its own.
const BUSES := ["Master", "Music", "Sfx", "Ambience"]
const SENDS := {"Music": "Master", "Sfx": "Master", "Ambience": "Master", "Voice": "Sfx"}

var volume := {"Master": 80, "Music": 70, "Sfx": 100, "Ambience": 100}
var fullscreen := false
## The music's own switch (the prototype's Music on/off).
var music_on := true
## How fast Odile's lines type out (the prototype's text speed): slow, normal, fast, fastest or instant.
const TEXT_SPEEDS := ["slow", "normal", "fast", "fastest", "instant"]
var text_speed := "normal"
## Motion: "auto" follows the device's reduce-motion setting, "full" or "reduced" choose (the prototype's
## prefers-reduced-motion). Reduced keeps fades but drops big movement: the opening and the shuttle trips, the
## report's count, the fish riding the line, idle moves, leaps, shakes, pops.
const MOTIONS := ["auto", "full", "reduced"]
var motion := "auto"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for bus in SENDS:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
			AudioServer.set_bus_send(AudioServer.bus_count - 1, SENDS[bus])
	_action("pause", [_key(KEY_ESCAPE), _pad(JOY_BUTTON_START)])
	var cfg := ConfigFile.new()
	if cfg.load(PATH) == OK:
		for bus in BUSES:
			# Settings from before the buses were renamed kept the Sfx slider as "Sounds".
			var was: Variant = cfg.get_value("volume", "Sounds", volume[bus]) if bus == "Sfx" else volume[bus]
			volume[bus] = int(cfg.get_value("volume", bus, was))
		fullscreen = bool(cfg.get_value("display", "fullscreen", false))
		music_on = bool(cfg.get_value("audio", "music_on", true))
		text_speed = str(cfg.get_value("text", "speed", "normal"))
		motion = str(cfg.get_value("display", "motion", "auto"))
		if not motion in MOTIONS:
			motion = "auto"
		if not text_speed in TEXT_SPEEDS:
			text_speed = "normal"
	for bus in BUSES:
		_apply_volume(bus)
	if fullscreen:
		set_fullscreen.call_deferred(true)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F11:
		set_fullscreen(not fullscreen)
		get_viewport().set_input_as_handled()


func set_volume(bus: String, v: int) -> void:
	volume[bus] = clampi(v, 0, 100)
	_apply_volume(bus)
	_write()


func set_fullscreen(on: bool) -> void:
	fullscreen = on
	if OS.has_feature("pc") or OS.has_feature("web"):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED)
	_write()


## Whether big movement is wanted (the prototype's motionOk()).
func motion_ok() -> bool:
	if motion == "auto":
		return DisplayServer.accessibility_should_reduce_animation() != 1
	return motion == "full"


func next_motion() -> void:
	motion = MOTIONS[(MOTIONS.find(motion) + 1) % MOTIONS.size()]
	_write()


func next_text_speed() -> void:
	text_speed = TEXT_SPEEDS[(TEXT_SPEEDS.find(text_speed) + 1) % TEXT_SPEEDS.size()]
	_write()


func set_music_on(on: bool) -> void:
	music_on = on
	_write()


func _apply_volume(bus: String) -> void:
	var i := AudioServer.get_bus_index(bus)
	var k := pow(volume[bus] / 100.0, 2.0)
	AudioServer.set_bus_mute(i, k <= 0.0)
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(k, 0.0001)))


func _write() -> void:
	var cfg := ConfigFile.new()
	for bus in BUSES:
		cfg.set_value("volume", bus, volume[bus])
	cfg.set_value("display", "fullscreen", fullscreen)
	cfg.set_value("display", "motion", motion)
	cfg.set_value("audio", "music_on", music_on)
	cfg.set_value("text", "speed", text_speed)
	cfg.save(PATH)


func _action(name: String, events: Array) -> void:
	if not InputMap.has_action(name):
		InputMap.add_action(name)
	for e in events:
		InputMap.action_add_event(name, e)


func _key(code: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.keycode = code
	return e


func _pad(button: JoyButton) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	return e
