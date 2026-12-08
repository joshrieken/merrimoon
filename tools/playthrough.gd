extends SceneTree
## Plays a first trip by itself and saves frames along the way: OUT=/dir/ Godot --path . --disable-vsync
## --audio-driver Dummy --position 9000,9000 -s tools/playthrough.gd (a silent window off the screen; headless and
## minimized windows draw nothing). Uses its own save;
## SPOT=<id> plays at another spot; TOD=day or night picks the time; WEATHER=fog (or rain, storm, snow) the weather.
var out_dir := OS.get_environment("OUT") if OS.has_environment("OUT") else "user://play/"
var main: Node


func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out_dir + name + ".png")


func key(ch: String) -> void:
	var e := InputEventKey.new()
	e.pressed = true
	e.unicode = ch.unicode_at(0)
	# (Space is a skip key too: Odile's brief waits for it.)
	e.keycode = KEY_SPACE if ch == " " else KEY_A
	root.push_input(e)
	var u := InputEventKey.new()
	u.pressed = false
	u.keycode = e.keycode
	root.push_input(u)


func wait(s: float) -> void:
	await create_timer(s).timeout


func _initialize() -> void:
	# (Real seconds, not game seconds: an off-screen window can be slowed down by macOS.)
	create_timer(600, true, false, true).timeout.connect(quit)
	# SPEED=4 runs the whole game (clock, tweens, waits) four times faster for a quick check.
	Engine.time_scale = float(OS.get_environment("SPEED")) if OS.get_environment("SPEED") != "" else 1.0
	await process_frame
	var save: Node = root.get_node_or_null("Save")
	save.path = "user://play_save.json"
	save.reset()
	save.data["opened"] = true
	save.data["tutorial_done"] = true
	save.data["notes_seen"].append("hello")
	# SPOT=7 plays at that spot (a star at the one before is given, so it's open).
	if OS.get_environment("SPOT") != "":
		save.data["spot"] = int(OS.get_environment("SPOT"))
		save.data["stars"] = {"0": [0]}
	# SKILLS=1 owns the Anchor and the Net, and uses the Anchor (key [) part way through.
	var skills := OS.get_environment("SKILLS") != ""
	if skills:
		save.data["upgrades"] = {"anchor": 1, "net": 1}
	# STRESS=1 owns all three skills on long key names (Kp Multiply...), to catch a trip row that overflows.
	if OS.get_environment("STRESS") == "1":
		save.data["upgrades"] = {"anchor": 1, "net": 1, "chum": 1}
		var settings: Node = root.get_node("Settings")
		var long_keys := [KEY_KP_MULTIPLY, KEY_LAUNCHMAIL, KEY_VOLUMEDOWN]
		for n in 3:
			var e := InputEventKey.new()
			e.physical_keycode = long_keys[n]
			settings.set_key("skill_%d" % (n + 1), e)
	# TOD=day or night to see one (else the clock's).
	if OS.get_environment("TOD") != "":
		root.get_node("Settings").time_of_day = OS.get_environment("TOD")
		root.get_node("DayNight").refresh(false)
	# WEATHER=rain, fog, storm or snow to play in it.
	if OS.get_environment("WEATHER") != "":
		root.get_node("Settings").weather = OS.get_environment("WEATHER")
		root.get_node("Weather").set_weather(OS.get_environment("WEATHER"), true)
	main = load("res://scenes/main.tscn").instantiate()
	main.set("pause_on_blur", false)
	root.add_child(main)
	# The shuttle sets the angler down first; then a fresh save tunes the reel: type 150 letters, then let the
	# clock run out.
	# (A Node, not Tuning: naming the class here would compile it before the autoloads exist.)
	var tune: Node = main._tuning
	while not tune.visible or tune.text == "":
		await wait(0.1)
	await wait(0.6)
	await shot("0_tune")
	for i in 150:
		var ev := InputEventKey.new()
		ev.pressed = true
		ev.unicode = tune.text.unicode_at(tune.index) if i % 25 else 0x7E
		tune._input(ev)
	await wait(0.2)
	await shot("0b_tuning")
	tune.elapsed_ms += 30000.0
	await wait(0.3)
	await shot("0c_tuned")
	tune._go.pressed.emit()
	await wait(0.6)
	await shot("1_pick")
	main.pick_patch(0)
	await wait(0.3)
	await shot("2_card")
	main._cast()
	# The angler walks out and sits, the rod stowed, and Odile's notes come up (or the countdown, with none).
	while not main._note_up and not main._passage_box.count_box.visible and main.state != main.State.TRIP:
		await wait(0.1)
	await wait(0.3)
	await shot("3_note")
	while main._note_up:
		key(" ")
		await wait(0.1)
	# The countdown: the rod comes out, the cast goes on "1".
	await wait(0.3)
	await shot("3b_count")
	await wait(1.2)
	await shot("3c_rod")
	while main.state != main.State.TRIP:
		await wait(0.1)
	await shot("4_guide")
	var text: String = main.fight.text
	for i in text.length():
		if i == 12:
			key("#")
		key(text[i])
		await wait(0.12)
		if i == 30:
			await shot("5_typing")
		if skills and i == 40:
			var e := InputEventKey.new()
			e.pressed = true
			e.physical_keycode = KEY_BRACKETLEFT
			e.keycode = KEY_BRACKETLEFT
			root.push_input(e)
			await wait(0.3)
			await shot("5b_skill")
		if main.fight and not main.fight.fight.is_empty() and not FileAccess.file_exists(out_dir + "6_fight.png"):
			await shot("6_fight")
	print(
		"end: index=",
		main.fight.index if main.fight else -1,
		" len=",
		text.length(),
		" keys=",
		main.fight.keys if main.fight else -1,
		" errors=",
		main.fight.errors if main.fight else -1,
		" state=",
		main.state
	)
	# The report rises 1.4 s after the end, counts its numbers up, then shows the rest.
	await wait(2.3)
	await shot("7a_counting")
	await wait(2.7)
	print(
		"after wait: state=",
		main.state,
		" report visible=",
		main._report.visible,
		" passage visible=",
		main._passage_box.visible
	)
	await shot("7_report")
	root.get_node("Save").reset()
	quit()
