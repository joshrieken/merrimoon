extends Node
## The device's settings (not the save, which a cloud save may carry elsewhere): fullscreen and the volume of each
## audio bus, the accessibility choices, kept in user://settings.cfg and applied at launch. Also owns the input
## actions every screen shares and their keys (KEYS, remappable in the pause menu), and F11 for fullscreen. Runs
## while the game is paused.

## Where they live (tests point it elsewhere).
## Run with a script (`-s`: tests, tools/*.gd, film scripts), the game uses its own settings file from the start
## and never goes fullscreen: a run must never read or change the owner's settings, or cover the screen. Each run
## starts from the defaults (the file is cleared at launch), so what one run changed never leaks into the next.
const TOOL_PATH := "user://tool_settings.cfg"
var scripted := Array(OS.get_cmdline_args()).any(
	func(a: String) -> bool: return a in ["-s", "--script", "--quit-after"]
)
var path := TOOL_PATH if scripted else "user://settings.cfg"
## Volume sliders by bus, 0-100, heard on a square curve so the middle sounds like the middle (as the prototype).
## The audio buses (PORT.md): Music, Sfx, Ambience (the night around the lake), and Voice, which goes through Sfx
## so the Sounds slider covers it until it gets a slider of its own.
const BUSES := ["Master", "Music", "Sfx", "Ambience"]
const SENDS := {"Music": "Master", "Sfx": "Master", "Ambience": "Master", "Voice": "Sfx"}

## Where the volumes start, and where the menu's Default volume puts them back.
const DEFAULT_VOLUME := {"Master": 80, "Music": 70, "Sfx": 100, "Ambience": 100}
var volume := DEFAULT_VOLUME.duplicate()
var fullscreen := false
## The music's own switch (the prototype's Music on/off).
var music_on := true
## How fast Odile's lines type out (the prototype's text speed): slow, normal, fast, fastest or instant.
const TEXT_SPEEDS := ["slow", "normal", "fast", "fastest", "instant"]
var text_speed := "normal"
## The mouse pointer's size (owner, 2026-12-08): small, medium or large, a third, half or all of the art's scale.
const POINTER_SIZES := ["small", "medium", "large"]
var pointer_size := "medium"
## The CRT filter (owner, 2026-12-08): off, soft or strong.
const CRTS := ["off", "soft", "strong"]
var crt := "soft"
## Day or night (docs/PORT.md; owner, 2026-12-08): "auto" follows the local clock (DayNight), or one chosen.
const TIMES := ["auto", "morning", "day", "afternoon", "evening", "night"]
var time_of_day := "auto"
## The weather (owner, 2026-12-08: a choice): "auto" (Weather's own changes) or one kind to keep.
const WEATHERS := ["auto", "clear", "rain", "fog", "storm", "snow"]
var weather := "auto"
## Motion: "auto" follows the device's reduce-motion setting, "full" or "reduced" choose (the prototype's
## prefers-reduced-motion). Reduced keeps fades but drops big movement: the opening and the shuttle trips, the
## report's count, the fish riding the line, idle moves, leaps, shakes, pops.
const MOTIONS := ["auto", "full", "reduced"]
var motion := "auto"
## How hard a fish pulls, as a share of your pace (the accessibility baseline's slower-pace option): at 80 the
## line holds steady typing at four fifths of your pace. The pace itself and its goals stay yours.
const PULLS := [100, 80, 60]
var pull := 100
## Colorblind-safe colors for the things a color tells apart (rarities, the line's strain): Palette.safe().
var safe_colors := false
## The remappable actions: their name in the menu and their key by position (a physical keycode), and the keys
## and buttons that always work as well. Typing is never an action: every letter types.
const KEYS := {
	"pause": ["Pause", KEY_ESCAPE],
	"skill_1": ["Skill 1", KEY_BRACKETLEFT],
	"skill_2": ["Skill 2", KEY_BRACKETRIGHT],
	"skill_3": ["Skill 3", KEY_BACKSLASH],
	"comm_next": ["Odile next", KEY_ENTER],
	"comm_back": ["Odile back", KEY_LEFT],
}
## Shorter names for keys whose names are long (short_key_name).
const SHORT_KEYS := {
	"Escape": "Esc",
	"Backspace": "Bksp",
	"Delete": "Del",
	"Insert": "Ins",
	"PageUp": "PgUp",
	"PageDown": "PgDn",
	"CapsLock": "Caps",
	"NumLock": "NumLk",
	"ScrollLock": "ScrLk",
	"Print": "PrtSc",
	"VolumeDown": "Vol -",
	"VolumeUp": "Vol +",
	"VolumeMute": "Mute",
	"MediaPlay": "Play",
	"MediaStop": "Stop",
	"MediaNext": "Next",
	"MediaPrevious": "Prev",
	"MediaRecord": "Rec",
}
const KP_MARKS := {"Multiply": "*", "Divide": "/", "Subtract": "-", "Add": "+", "Period": ".", "Enter": "Enter"}
const ALSO := {"comm_next": [KEY_KP_ENTER, KEY_SPACE, KEY_RIGHT]}
## Actions used while typing a passage: their keys can't be ones that type its letters.
const WHILE_TYPING := ["pause", "skill_1", "skill_2", "skill_3"]
var keys := {}
var _typed := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for bus: String in SENDS:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
			AudioServer.set_bus_send(AudioServer.bus_count - 1, SENDS[bus])
	for a: String in KEYS:
		keys[a] = KEYS[a][1]
	if scripted and path == TOOL_PATH and FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var cfg := ConfigFile.new()
	if cfg.load(path) == OK:
		pull = int(cfg.get_value("play", "pull", 100))
		if not pull in PULLS:
			pull = 100
		safe_colors = bool(cfg.get_value("display", "safe_colors", false))
		for a: String in KEYS:
			keys[a] = int(cfg.get_value("keys", a, keys[a]))
		for bus: String in BUSES:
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
		pointer_size = str(cfg.get_value("display", "pointer_size", "medium"))
		if not pointer_size in POINTER_SIZES:
			pointer_size = "medium"
		crt = str(cfg.get_value("display", "crt", "soft"))
		if not crt in CRTS:
			crt = "soft"
		time_of_day = str(cfg.get_value("display", "time_of_day", "auto"))
		if not time_of_day in TIMES:
			time_of_day = "auto"
		weather = str(cfg.get_value("display", "weather", "auto"))
		if not weather in WEATHERS:
			weather = "auto"
		# (Debug keys only now, F12 and F10: a player's build always runs on Auto; owner, 2026-12-09.)
		if not OS.is_debug_build():
			time_of_day = "auto"
			weather = "auto"
	for a: String in KEYS:
		_bind(a)
	for bus: String in BUSES:
		_apply_volume(bus)
	if fullscreen and not scripted:
		set_fullscreen.call_deferred(true)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F11:
		set_fullscreen(not fullscreen)
		get_viewport().set_input_as_handled()


func set_volume(bus: String, v: int) -> void:
	volume[bus] = clampi(v, 0, 100)
	_apply_volume(bus)
	_write()


func reset_volume() -> void:
	volume = DEFAULT_VOLUME.duplicate()
	for bus: String in BUSES:
		_apply_volume(bus)
	_write()


## Every setting back to where a new install starts (the menu's All settings to default); the caller restarts
## the music if it was off.
func reset_all() -> void:
	volume = DEFAULT_VOLUME.duplicate()
	for bus: String in BUSES:
		_apply_volume(bus)
	music_on = true
	text_speed = "normal"
	pointer_size = "medium"
	crt = "soft"
	time_of_day = "auto"
	weather = "auto"
	motion = "auto"
	pull = 100
	safe_colors = false
	for a: String in KEYS:
		keys[a] = KEYS[a][1]
		_bind(a)
	if fullscreen:
		set_fullscreen(false)
	_write()


func set_fullscreen(on: bool) -> void:
	fullscreen = on
	if (OS.has_feature("pc") or OS.has_feature("web")) and not scripted:
		DisplayServer.window_set_mode(
			DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED
		)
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


## Keys that move a scene on or skip it (owner, 2026-12-08: Cmd+Shift+4 for a screenshot was skipping the
## opening): Space or Enter, pressed alone.
const SKIP_KEYS := [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]


## A key press with Cmd or Ctrl held: the system's or the player's shortcut, never the game's.
func is_shortcut(event: InputEvent) -> bool:
	var k := event as InputEventKey
	return k != null and (k.meta_pressed or k.ctrl_pressed)


## A press of Space or Enter with no Cmd, Ctrl or Alt: what skips or moves a scene on.
func is_skip_key(event: InputEvent) -> bool:
	var k := event as InputEventKey
	return k != null and k.pressed and not k.echo and not (is_shortcut(k) or k.alt_pressed) and k.keycode in SKIP_KEYS


func next_crt() -> void:
	crt = CRTS[(CRTS.find(crt) + 1) % CRTS.size()]
	_write()


func next_time_of_day() -> void:
	time_of_day = TIMES[(TIMES.find(time_of_day) + 1) % TIMES.size()]
	_write()


func next_pointer_size() -> void:
	pointer_size = POINTER_SIZES[(POINTER_SIZES.find(pointer_size) + 1) % POINTER_SIZES.size()]
	_write()


func next_pull() -> void:
	pull = PULLS[(PULLS.find(pull) + 1) % PULLS.size()]
	_write()


## A color that tells something apart (a rarity, the line's strain), swapped for its colorblind-safe stand-in
## when that's chosen: GOOD becomes sky blue, PINK orange, GOLD yellow.
func safe(c: Color) -> Color:
	if not safe_colors:
		return c
	match c:
		Palette.GOOD:
			return Palette.SAFE_SKY
		Palette.PINK:
			return Palette.SAFE_ORANGE
		Palette.GOLD:
			return Palette.SAFE_YELLOW
	return c


func set_safe_colors(on: bool) -> void:
	safe_colors = on
	_write()


## The key an action is on, as the keyboard in use labels it ("[" or "Escape").
func key_label(action: String) -> String:
	# (Headless has no keyboard layout: the position's own code, as on a US keyboard.)
	var code := int(keys[action])
	if DisplayServer.get_name() != "headless":
		# (Keys off the layout, media keys or Scroll Lock, map to nothing: their own code then.)
		var mapped := int(DisplayServer.keyboard_get_keycode_from_physical(keys[action] as Key))
		if mapped != 0:
			code = mapped
	# A key that types a mark shows the mark ("[", not "BracketLeft").
	if code > 32 and code < 127:
		return String.chr(code)
	return short_key_name(OS.get_keycode_string(code as Key))


## Godot's name for a key, shortened where it's long or odd (owner, 2026-12-08): "Kp Multiply" is "Num *",
## "LaunchMail" "Mail"; any other stays as Godot names it.
static func short_key_name(name: String) -> String:
	if name.begins_with("Kp "):
		var rest := name.substr(3)
		return "Num " + str(KP_MARKS.get(rest, rest))
	if name.begins_with("Launch"):
		return "App" if name.length() <= 7 else name.substr(6)
	return str(SHORT_KEYS.get(name, name))


## Puts an action on the key pressed in `event`. Returns why not, or "": a key another action is on, or one
## that types a passage's letters for pausing or a skill.
func set_key(action: String, event: InputEventKey) -> String:
	var code := int(event.physical_keycode)
	if code == 0:
		return tr("can't use that")
	if action in WHILE_TYPING and event.unicode >= 32 and String.chr(event.unicode).to_lower() in _passage_letters():
		return tr("that key types")
	for other: String in keys:
		if other != action and keys[other] == code:
			return tr("already %s") % tr(String(KEYS[other][0]))
	keys[action] = code
	_bind(action)
	_write()
	return ""


func reset_keys() -> void:
	for a: String in KEYS:
		keys[a] = KEYS[a][1]
		_bind(a)
	_write()


func set_music_on(on: bool) -> void:
	music_on = on
	_write()


func _apply_volume(bus: String) -> void:
	var i := AudioServer.get_bus_index(bus)
	var k := pow(volume[bus] / 100.0, 2.0)
	AudioServer.set_bus_mute(i, k <= 0.0)
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(k, 0.0001)))


## Time of day and weather back to Auto (Start over, when asked), saved.
func clock_to_auto() -> void:
	time_of_day = "auto"
	weather = "auto"
	_write()


func _write() -> void:
	var cfg := ConfigFile.new()
	for bus: String in BUSES:
		cfg.set_value("volume", bus, volume[bus])
	cfg.set_value("display", "fullscreen", fullscreen)
	cfg.set_value("display", "motion", motion)
	cfg.set_value("audio", "music_on", music_on)
	cfg.set_value("text", "speed", text_speed)
	cfg.set_value("display", "pointer_size", pointer_size)
	cfg.set_value("display", "crt", crt)
	cfg.set_value("display", "time_of_day", time_of_day)
	cfg.set_value("display", "weather", weather)
	cfg.set_value("play", "pull", pull)
	cfg.set_value("display", "safe_colors", safe_colors)
	for a: String in KEYS:
		cfg.set_value("keys", a, keys[a])
	cfg.save(path)


## An action on its key (by position) and the ones that always work with it.
func _bind(action: String) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	InputMap.action_erase_events(action)
	var main := InputEventKey.new()
	main.physical_keycode = keys[action] as Key
	InputMap.action_add_event(action, main)
	for code: int in ALSO.get(action, []):
		var e := InputEventKey.new()
		e.keycode = code
		InputMap.action_add_event(action, e)
	if action == "pause":
		InputMap.action_add_event(action, _pad(JOY_BUTTON_START))


## Every letter and mark the passages use, lowercase.
func _passage_letters() -> String:
	if _typed == "":
		var seen := {}
		for spot: Dictionary in GameData.spots:
			for passage: String in GameData.passages(int(spot["id"])):
				for ch in String(passage).to_lower():
					seen[ch] = true
		_typed = "".join(seen.keys())
	return _typed


func _pad(button: JoyButton) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	return e
