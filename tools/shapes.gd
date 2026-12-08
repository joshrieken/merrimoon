extends SceneTree
## The screens that aren't on a trip, one frame each, for tools/shapes.sh: the lake, the shop, the bag, the
## log, the map, the menu and its Accessibility page, Odile's call, the Earshell, a busy trip report and the
## shuttle on its way to another spot. OUT=/dir/ is where the frames go; on its own save.
## SPEED=4 runs it four times faster (tools/shapes.sh does). STRESS=1 fills everything a player can grow or change
## to its extreme (millions of coins, level 40, 3-digit pace, every fish x 999, long key names, a long log), to
## catch text that overflows or pushes things about. Run by tools/shapes.sh (with MERRIMOON_DEVICE and
## a --resolution), or by hand with the quiet flags.
@warning_ignore_start("untyped_declaration", "inferred_declaration", "unsafe_method_access", "unsafe_property_access")

var out_dir := OS.get_environment("OUT") if OS.has_environment("OUT") else "user://shapes/"


func shot(tag: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out_dir + tag + ".png")


## Game seconds: with SPEED=4 everything (tweens, timers, the waits here) runs four times faster.
func wait(s: float) -> void:
	await create_timer(s, true, false, false).timeout


## Until the report has finished (its buttons come on last; its count-up runs in real time, whatever SPEED says).
func report_done(main) -> void:
	var end := Time.get_ticks_msec() + 10000
	while Time.get_ticks_msec() < end:
		var btns: Array = main._report.find_children("*", "Button", true, false)
		if not btns.is_empty() and btns.all(func(b) -> bool: return not b.disabled):
			break
		await create_timer(0.1, true, false, true).timeout
	await wait(0.6)


func _initialize() -> void:
	create_timer(120, true, false, true).timeout.connect(quit)
	Engine.time_scale = float(OS.get_environment("SPEED")) if OS.has_environment("SPEED") else 1.0
	await process_frame
	var save = root.get_node("Save")
	save.path = "user://shapes_save.json"
	save.reset()
	var d: Dictionary = save.data
	d["opened"] = true
	d["tutorial_done"] = true
	d["notes_seen"].append("hello")
	d["pace"] = {"key": {"wpm": 42, "tuned": 40, "best": 45, "samples": []}}
	d["stars"] = {"0": [0, 1]}
	d["trips"] = 9
	d["gold"] = 180
	d["xp"] = 140
	d["fish_caught"] = 9
	d["best_wpm"] = 61
	d["money_earned"] = 220
	d["collection"] = ["Minnow", "Sardine", "Bass"]
	d["inventory"] = {"Minnow": 4, "Sardine": 2, "Bass": 1}
	d["read"] = {"0": 3}
	d["upgrades"] = {"reel": 1}
	d["log"] = [
		{"at": 1765100000, "spot": 0, "wpm": 58, "accuracy": 97, "fish": 2, "best": "Sardine", "cleared": true},
		{"at": 1765090000, "spot": 0, "wpm": 51, "accuracy": 92, "fish": 0, "best": "", "cleared": false}
	]
	var stress := OS.get_environment("STRESS") == "1"
	if stress:
		d["gold"] = 9999999
		d["money_earned"] = 99999999
		d["level"] = 40
		d["xp"] = 9999999
		d["trips"] = 9999
		d["fish_caught"] = 99999
		d["best_wpm"] = 248
		d["pace"] = {"key": {"wpm": 231, "tuned": 199, "best": 248, "samples": []}}
		var game_data = root.get_node("GameData")
		d["collection"] = game_data.fish.keys()
		d["inventory"] = {}
		for f: String in game_data.fish:
			d["inventory"][f] = 999
		d["log"] = []
		for i in 40:
			d["log"].append(
				{
					"at": 1765100000 - i * 3600,
					"spot": 0,
					"wpm": 248,
					"accuracy": 100,
					"fish": 99,
					"best": "Stillfin",
					"cleared": true
				}
			)
		var settings = root.get_node("Settings")
		var long_keys := [
			KEY_KP_MULTIPLY, KEY_MEDIAPLAY, KEY_LAUNCHMAIL, KEY_VOLUMEDOWN, KEY_KP_SUBTRACT, KEY_SCROLLLOCK, KEY_PAUSE
		]
		var i := 0
		for action: String in settings.KEYS:
			var e := InputEventKey.new()
			e.physical_keycode = long_keys[i % long_keys.size()]
			e.keycode = e.physical_keycode
			settings.set_key(action, e)
			i += 1
	var main = load("res://scenes/main.tscn").instantiate()
	main.set("pause_on_blur", false)
	root.add_child(main)
	await wait(1.5)
	await shot("a_lake")
	for page in ["shop", "bag", "log"]:
		main._on_dock(page)
		await wait(0.5)
		await shot("b_" + page)
	main._on_dock("fish")
	await wait(0.6)
	await shot("c_map")
	main._on_dock("home")
	await wait(0.5)
	main._menu.open()
	await wait(0.4)
	await shot("d_menu")
	main._menu._access_btn.pressed.emit()
	await wait(0.3)
	await shot("d_menu_access")
	main._menu.close()
	await wait(0.4)
	main._start_call("again")
	await wait(4.0)
	await shot("e_call")
	# Cut the call short as its end would: the Earshell put away.
	if main.comm:
		main.comm.queue_free()
		main.comm = null
	main.angler.call_pose = ""
	main._show_patches()
	await wait(0.3)
	main.home.open_earshell()
	await wait(1.5)
	await shot("e_earshell")
	main.home._device.close()
	await wait(0.5)
	var score := {
		"cleared": true,
		"haul": ["Sardine", "Sardine", "Bass"],
		"wpm": 248 if stress else 41,
		"accuracy": 100 if stress else 96,
		"lines":
		(
			[["Fish", 9999], ["Form", 4000], ["Passage cleared", 3000]]
			if stress
			else [["Fish", 17], ["Form", 40], ["Passage cleared", 30]]
		),
		"xp": 16999 if stress else 87,
		"goals":
		[
			{"text": "Land a fish", "met": true, "new": true},
			{"text": "Clear it at 90% accuracy or better", "met": true, "new": true},
			{"text": "Clear it at your pace", "met": false, "new": false}
		],
		"pace": {"before": 199, "after": 231} if stress else {"before": 38, "after": 41},
		"opened": "The Reedbed",
		"demo_end": false,
		"odile": ["Your first one's on the bucket! I've written it in your Log as Gerald. Hope that's all right."],
		"catch_list":
		[
			{"name": "Sardine", "lb": 0.3, "rarity": "common"},
			{"name": "Sardine", "lb": 0.4, "rarity": "common"},
			{"name": "Bass", "lb": 0.2, "rarity": "rare"}
		],
		"level_up": true,
		"demo_done": false
	}
	main.state = 11
	main._report.show_score(score)
	await report_done(main)
	await shot("f_report")
	# The fullest report: two notes from Odile, the demo's end, a bucket of six.
	score["odile"] = [
		"Your first one's on the bucket! I've written it in your Log as Gerald. Hope that's all right.",
		"The Reedbed's open now. Bring a longer line, the reeds like to grab."
	]
	if stress:
		# The longest note of each kind a trip can bring (in no one spot together: a worst case).
		var spots: Array = root.get_node("GameData").spots
		score["odile"] = []
		for kind in ["land", "snap", "streak"]:
			var longest := ""
			for sp in spots:
				var n: String = sp.get("notes", {}).get(kind, "")
				if n.length() > longest.length():
					longest = n
			score["odile"].append(longest)
	score["demo_end"] = true
	score["haul"] = ["Sardine", "Sardine", "Bass", "Minnow", "Minnow", "Sardine"]
	score["catch_list"] = []
	for f in score["haul"]:
		score["catch_list"].append({"name": f, "lb": 0.4, "rarity": "common"})
	main._report.show_score(score)
	await report_done(main)
	await shot("f_report_full")
	main._close_report()
	await wait(0.5)
	main._on_dock("fish")
	await wait(0.6)
	for m in main.get_children():
		if m.has_signal("cast_here"):
			m.step(1)
			if m._go:
				m._go.pressed.emit()
			else:
				print("SHAPES the next spot isn't open: no travel")
	await wait(3.0)
	await shot("g_travel")
	await wait(9.0)
	await shot("g_travel_landed")
	quit()
