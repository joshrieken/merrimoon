extends GutTest
## The accessibility settings: keys refused when they'd clash, the fish pull scaling a trip's line.

var _was := {}
var _path := ""


func before_each() -> void:
	_path = Settings.path
	Settings.path = "user://test_settings.cfg"
	_was = {"keys": Settings.keys.duplicate(), "pull": Settings.pull}


func after_each() -> void:
	Settings.pull = _was["pull"]
	for a: String in _was["keys"]:
		Settings.keys[a] = _was["keys"][a]
		Settings._bind(a)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings.path))
	Settings.path = _path


func key(code: Key, unicode := 0) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.unicode = unicode
	e.pressed = true
	return e


func test_a_skill_cannot_go_on_a_letter() -> void:
	assert_eq(Settings.set_key("skill_1", key(KEY_A, 97)), "that key types")
	assert_eq(Settings.keys["skill_1"], KEY_BRACKETLEFT)


func test_odile_next_can_go_on_a_letter() -> void:
	assert_eq(Settings.set_key("comm_next", key(KEY_N, 110)), "")
	var press := key(KEY_N, 110)
	assert_true(press.is_action("comm_next"))


func test_a_key_in_use_is_refused() -> void:
	assert_eq(Settings.set_key("skill_2", key(KEY_BRACKETLEFT, 91)), "already Skill 1")


func test_a_free_key_moves_the_action() -> void:
	assert_eq(Settings.set_key("skill_1", key(KEY_F2)), "")
	assert_true(key(KEY_F2).is_action("skill_1"))
	assert_false(key(KEY_BRACKETLEFT, 91).is_action("skill_1"))
	assert_eq(Settings.key_label("skill_2"), "]")


func test_fish_pull_scales_the_line() -> void:
	var save := Save.fresh()
	Settings.pull = 100
	var full := Trip.begin(save, 0, "p0", 40)
	Settings.pull = 60
	var light := Trip.begin(save, 0, "p0", 40)
	assert_almost_eq(float(light.params["drag"]), maxf(0.15, float(full.params["drag"]) * 0.6), 0.002)
	assert_eq(light.pace, 40)


func test_every_setting_comes_back_after_a_restart() -> void:
	var was := {
		"volume": Settings.volume.duplicate(),
		"music_on": Settings.music_on,
		"text_speed": Settings.text_speed,
		"motion": Settings.motion,
		"safe_colors": Settings.safe_colors,
		"pointer_size": Settings.pointer_size,
		"crt": Settings.crt,
		"time_of_day": Settings.time_of_day,
	}
	Settings.volume["Music"] = 30
	Settings.music_on = false
	Settings.text_speed = "fast"
	Settings.motion = "reduced"
	Settings.pull = 60
	Settings.safe_colors = true
	Settings.pointer_size = "small"
	Settings.crt = "strong"
	Settings.time_of_day = "day"
	Settings.keys["comm_back"] = KEY_BACKSPACE
	Settings._write()
	var fresh: Node = load("res://scripts/settings.gd").new()
	fresh.path = Settings.path
	fresh._ready()
	assert_eq(fresh.volume["Music"], 30)
	assert_false(fresh.music_on)
	assert_eq(fresh.text_speed, "fast")
	assert_eq(fresh.motion, "reduced")
	assert_eq(fresh.pull, 60)
	assert_true(fresh.safe_colors)
	assert_eq(fresh.pointer_size, "small")
	assert_eq(fresh.crt, "strong")
	assert_eq(fresh.time_of_day, "auto", "a held time of day isn't kept: the clock runs from the start")
	assert_eq(fresh.keys["comm_back"], int(KEY_BACKSPACE))
	fresh.free()
	Settings.volume = was["volume"]
	Settings.music_on = was["music_on"]
	Settings.text_speed = was["text_speed"]
	Settings.motion = was["motion"]
	Settings.safe_colors = was["safe_colors"]
	Settings.pointer_size = was["pointer_size"]
	Settings.crt = was["crt"]
	Settings.time_of_day = was["time_of_day"]
	for bus: String in Settings.BUSES:
		Settings._apply_volume(bus)


func test_default_volume_puts_every_slider_back() -> void:
	var was: Dictionary = Settings.volume.duplicate()
	Settings.set_volume("Master", 10)
	Settings.set_volume("Sfx", 0)
	Settings.reset_volume()
	assert_eq(Settings.volume, Settings.DEFAULT_VOLUME)
	Settings.volume = was
	for bus: String in Settings.BUSES:
		Settings._apply_volume(bus)


func test_all_settings_to_default() -> void:
	var was := {
		"volume": Settings.volume.duplicate(),
		"music_on": Settings.music_on,
		"text_speed": Settings.text_speed,
		"motion": Settings.motion,
		"safe_colors": Settings.safe_colors,
	}
	Settings.volume["Music"] = 20
	Settings.music_on = false
	Settings.text_speed = "fast"
	Settings.motion = "reduced"
	Settings.pull = 60
	Settings.safe_colors = true
	Settings.keys["comm_back"] = KEY_BACKSPACE
	Settings.reset_all()
	assert_eq(Settings.volume, Settings.DEFAULT_VOLUME)
	assert_true(Settings.music_on)
	assert_eq(Settings.text_speed, "normal")
	assert_eq(Settings.motion, "auto")
	assert_eq(Settings.pull, 100)
	assert_false(Settings.safe_colors)
	assert_eq(Settings.keys["comm_back"], int(Settings.KEYS["comm_back"][1]))
	Settings.volume = was["volume"]
	Settings.music_on = was["music_on"]
	Settings.text_speed = was["text_speed"]
	Settings.motion = was["motion"]
	Settings.safe_colors = was["safe_colors"]
	for bus: String in Settings.BUSES:
		Settings._apply_volume(bus)


func test_short_key_names() -> void:
	assert_eq(Settings.short_key_name("Kp Multiply"), "Num *")
	assert_eq(Settings.short_key_name("Kp 7"), "Num 7")
	assert_eq(Settings.short_key_name("LaunchMail"), "Mail")
	assert_eq(Settings.short_key_name("VolumeDown"), "Vol -")
	assert_eq(Settings.short_key_name("Escape"), "Esc")
	assert_eq(Settings.short_key_name("F5"), "F5")
