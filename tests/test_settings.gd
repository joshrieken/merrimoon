extends GutTest
## The accessibility settings: keys refused when they'd clash, the fish pull scaling a trip's line.

var _was := {}


func before_each() -> void:
	Settings.path = "user://test_settings.cfg"
	_was = {"keys": Settings.keys.duplicate(), "pull": Settings.pull}


func after_each() -> void:
	Settings.pull = _was["pull"]
	for a: String in _was["keys"]:
		Settings.keys[a] = _was["keys"][a]
		Settings._bind(a)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings.path))
	Settings.path = "user://settings.cfg"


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
