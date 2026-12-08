extends SceneTree
## Random play to shake out errors and stuck states: letters (mostly the next one to type), Enter, Esc, arrows
## and clicks anywhere, for SECS real seconds (default 60) at three times speed, then a summary of the states
## reached and the longest stay in each. FRESH=1 starts from a new save (the opening, the call, the tuning);
## otherwise a few trips in. SEED=n repeats a run; OUT=/dir/ saves the last frame. Quiet window flags as
## tools/playthrough.gd; Quit and Start over are switched off, and settings go to their own file. MENUS=1 leans on
## Esc, arrows and Enter (the menu, its pages, the map, the dock) more than typing. Every 30 s it prints the
## objects and nodes alive and the memory in use, so a leak shows as a number that keeps climbing.
@warning_ignore_start("untyped_declaration", "inferred_declaration", "unsafe_method_access", "unsafe_property_access")

var main
var rng := RandomNumberGenerator.new()
var stays := {}
var reached := {}
var _state := -1
var _since := 0.0
var _menus := false
var _next_count := 0


func _initialize() -> void:
	var secs := float(OS.get_environment("SECS")) if OS.has_environment("SECS") else 60.0
	rng.seed = int(OS.get_environment("SEED")) if OS.has_environment("SEED") else randi()
	print("MONKEY seed ", rng.seed)
	_menus = OS.get_environment("MENUS") == "1"
	await process_frame
	# Its own settings file: a run never changes the owner's (volumes, keys, colors).
	root.get_node("Settings").path = "user://tool_settings.cfg"
	var save = root.get_node("Save")
	save.path = "user://monkey_save.json"
	save.reset()
	if OS.get_environment("FRESH") != "1":
		var d: Dictionary = save.data
		d["opened"] = true
		d["tutorial_done"] = true
		d["notes_seen"].append("hello")
		d["pace"] = {"key": {"wpm": 40, "tuned": 40, "best": 40, "samples": []}}
		d["trips"] = 9
		d["gold"] = 400
		d["inventory"] = {"Minnow": 2}
	main = load("res://scenes/main.tscn").instantiate()
	main.set("pause_on_blur", false)
	root.add_child(main)
	# Quit and Start over would end the run: off.
	await process_frame
	for b in main._menu.find_children("*", "Button", true, false):
		if b.text in [main._menu.tr("Quit"), main._menu.tr("Start over")]:
			b.disabled = true
	Engine.time_scale = 3.0
	var end := Time.get_ticks_msec() + int(secs * 1000.0)
	while Time.get_ticks_msec() < end:
		_poke()
		_watch()
		if Time.get_ticks_msec() >= _next_count:
			_next_count = Time.get_ticks_msec() + 30000
			print(
				(
					"MONKEY alive objects %d nodes %d memory %.1f MB"
					% [
						Performance.get_monitor(Performance.OBJECT_COUNT),
						Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
						Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0
					]
				)
			)
		await create_timer(rng.randf_range(0.03, 0.12), true, false, true).timeout
	Engine.time_scale = 1.0
	_watch()
	stays[_state] = maxf(stays.get(_state, 0.0), Time.get_ticks_msec() / 1000.0 - _since)
	if OS.has_environment("OUT"):
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OS.get_environment("OUT") + "monkey_end.png")
	var names: Array = main.State.keys()
	for s in reached:
		print("MONKEY state %-8s visits %3d longest %.1f s" % [names[s], reached[s], stays.get(s, 0.0)])
	print("MONKEY done")
	quit()


func _watch() -> void:
	var s: int = main.state
	var now := Time.get_ticks_msec() / 1000.0
	if s != _state:
		if _state >= 0:
			stays[_state] = maxf(stays.get(_state, 0.0), now - _since)
		_state = s
		_since = now
		reached[s] = reached.get(s, 0) + 1


func _key(code: Key, uni := 0) -> void:
	for pressed in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.unicode = uni if pressed else 0
		e.pressed = pressed
		Input.parse_input_event(e)


func _poke() -> void:
	var r := rng.randf()
	if _menus:
		# Fewer letters; the rest spread over Enter, Esc, arrows and clicks.
		r = 0.55 + r * 0.45 if r > 0.15 else r
	if r < 0.55:
		# Mostly the letter wanted next, sometimes a wrong one.
		var want := ""
		var f = main.get("fight")
		if f and f.active and f.index < f.text.length():
			want = f.text[f.index]
		var tune = main.get("_tuning")
		if tune and tune.visible and not tune.done and tune.index < tune.text.length():
			want = tune.text[tune.index]
		if want == "" or rng.randf() < 0.1:
			want = "abcdefghijklmnopqrstuvwxyz "[rng.randi_range(0, 26)]
		_key(KEY_A, want.unicode_at(0))
	elif r < 0.65:
		_key(KEY_ENTER)
	elif r < (0.72 if _menus else 0.69):
		_key(KEY_ESCAPE)
	elif r < (0.86 if _menus else 0.76):
		_key([KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN][rng.randi_range(0, 3)])
	else:
		var win := Vector2(root.size)
		var at := Vector2(rng.randf() * win.x, rng.randf() * win.y)
		for pressed in [true, false]:
			var m := InputEventMouseButton.new()
			m.button_index = MOUSE_BUTTON_LEFT
			m.pressed = pressed
			m.position = at
			m.global_position = at
			Input.parse_input_event(m)
