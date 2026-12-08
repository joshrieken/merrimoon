extends GutTest
## Patches, a trip's bookkeeping and the save, as the prototype's Anglers does them.


func first() -> Callable:
	return func(a: Array) -> Variant: return a[0]


func zero_int() -> Callable:
	return func(n: int) -> int: return 0


func half() -> Callable:
	return func() -> float: return 0.5


func clean_words(n: int) -> Array:
	var ws := []
	for i in n:
		ws.append({"chars": 5, "errors": 0, "ms": 400, "rush": false, "net": false})
	return ws


func test_patches_share_the_fish_out_near_to_far() -> void:
	var lake := Rules.patches(GameData.spot(0))
	# Two layers, two shimmers each: only the first open from the start, the near one's twin a short cast.
	assert_eq(lake.size(), 4)
	assert_false(lake[0]["short"])
	assert_eq(lake[0]["pool"].keys(), ["Minnow"])
	assert_eq(lake[1]["pool"].keys(), ["Sardine"])
	assert_eq(lake[2]["id"], "p0_b")
	assert_true(lake[2]["short"])
	assert_eq(lake[2]["pool"].keys(), ["Minnow"])
	for i in lake.size():
		assert_eq(Rules.patch_open(lake[i], {}), i == 0, "only the first is open at first")
	assert_eq(lake[2]["needs"], ["reel", 1])
	assert_eq(lake[1]["needs"], ["luck", 1])
	assert_eq(lake[3]["needs"], ["luck", 2])
	var far := Rules.patches(GameData.spot(10))
	assert_eq(far[-1]["trophy"], "Stillfin")
	assert_eq(far[0]["trophy"], null)
	if far.size() == 3:
		assert_eq(far[2]["needs"], ["line", 1])
		assert_false(Rules.patch_open(far[2], {}))
		assert_true(Rules.patch_open(far[2], {"line": 1}))
		assert_eq(Rules.patch_needs(far[2]), "Needs a Titanium Line")


func test_a_short_cast_is_whole_sentences_up_to_about_half() -> void:
	var p := "One two three. Four five six seven. Eight nine ten eleven twelve."
	assert_eq(Rules.short_passage(p), "One two three. Four five six seven.")
	assert_eq(Rules.short_passage("Just one sentence here"), "Just one sentence here")


func test_a_trip_reads_the_next_passage_and_moves_on_when_cleared() -> void:
	var save := Save.fresh()
	save["upgrades"] = {"luck": 1}
	var t := Trip.begin(save, 0, "p1", 30, first(), zero_int(), half())
	assert_eq(t.passage, GameData.passages(0)[0])
	var words := t.passage.split(" ")
	var report := {
		"cleared": true,
		"snaps": 0,
		"keys": t.passage.length(),
		"errors": 0,
		"ms": 30000,
		"flow": 0,
		"words": clean_words(words.size())
	}
	var fish := t.land(0, clean_words(int(t.bites[0]["len"])))
	assert_eq(fish["name"], "Sardine", "the far patch has the Sardine")
	var score := t.finish(save, report)
	assert_eq(save["read"]["0"], 1)
	assert_true("Sardine" in save["collection"])
	assert_eq(int(save["inventory"]["Sardine"]), 1)
	assert_eq(save["trips"], 1)
	assert_true(score["goals"][0]["met"], "land a fish")
	assert_eq(score["opened"], GameData.spot(7)["name"])
	assert_eq(save["stars"]["0"].size() > 0, true)
	assert_eq(Trip.begin(save, 0, "p1", 30, first(), zero_int(), half()).passage, GameData.passages(0)[1])


func test_a_short_cast_keeps_the_story_where_it_is() -> void:
	var save := Save.fresh()
	save["upgrades"] = {"reel": 1}
	var t := Trip.begin(save, 0, "p0_b", 30, first(), zero_int(), half())
	assert_eq(t.passage, Rules.short_passage(GameData.passages(0)[0]))
	t.finish(save, {"cleared": true, "snaps": 0, "keys": 10, "errors": 0, "ms": 9000, "flow": 0, "words": []})
	assert_false(save["read"].has("0"))


func test_a_locked_spot_or_patch_has_no_trip() -> void:
	assert_null(Trip.begin(Save.fresh(), 7, "p0", 30))
	var far := Rules.patches(GameData.spot(10))
	if far.size() == 3:
		var save := Save.fresh()
		save["permits"] = [0, 10]
		save["stars"] = {}
		assert_null(Trip.begin(save, 10, "p2", 30))


func test_the_trophy_bites_last_in_the_furthest_patch_only() -> void:
	var spot := GameData.spot(10)
	var save := Save.fresh()
	save["upgrades"] = {"line": 1}
	for s: Dictionary in GameData.path():
		save["stars"][str(int(s["id"]))] = [0]
	var t := Trip.begin(save, 10, "p2", 30, first(), zero_int(), half())
	var last := t.bites.size() - 1
	assert_eq(t.land(last, clean_words(int(t.bites[last]["len"])))["name"], "Stillfin")
	var near := Trip.begin(save, 10, "p0", 30, first(), zero_int(), half())
	assert_eq(near.bite_spot["trophy"], null)


func test_the_save_writes_and_reads_back() -> void:
	Save.path = "user://test_save.json"
	Save.reset()
	Save.data["gold"] = 42
	Save.data["collection"].append("Minnow")
	Save.write()
	Save.data = {}
	Save.load_save()
	assert_eq(int(Save.data["gold"]), 42)
	assert_eq(Save.data["collection"], ["Minnow"])
	assert_eq(int(Save.data["version"]), Save.VERSION)
	Save.reset()
	Save.path = "user://save.json"
	Save.load_save()


func test_odile_markup_keeps_the_emoji_and_marks_emphasis() -> void:
	assert_eq(Odile.markup("{calm 🤫} Type *at an even pace*."), "🤫 Type [color=#ffd98a]at an even pace[/color].")
	assert_eq(Odile.markup("{🍪} keep the _underlined words_"), "🍪 keep the [u]underlined words[/u]")


func test_the_tuning_sets_the_pace_a_little_under_the_speed_typed() -> void:
	assert_eq(Rules.tune_result(5, 0, 30000), {}, "too little to tell")
	var r := Rules.tune_result(250, 10, 30000)
	assert_eq(r["wpm"], 100)
	assert_eq(r["pace"], 85)
	assert_eq(r["accuracy"], 96)
	assert_eq(Rules.tune_result(10, 0, 30000)["pace"], Rules.MIN_PACE)
	var save := Save.fresh()
	Save.apply_tuning(save, r)
	assert_eq(save["pace"]["key"]["wpm"], 85)
	Save.apply_tuning(save, Rules.tune_result(150, 0, 30000))
	assert_eq(save["pace"]["key"]["wpm"], 51, "a retune moves it to the new result")
	assert_eq(save["pace"]["key"]["best"], 85)


func test_trips_move_the_pace_from_the_tuning() -> void:
	var save := Save.fresh()
	Save.apply_tuning(save, {"pace": 40})
	var t := Trip.begin(save, 0, "p0", 40, first(), zero_int(), half())
	var words := []
	for w in t.passage.split(" "):
		words.append({"chars": 6, "errors": 0, "ms": 1200, "rush": false, "net": false})
	t.finish(save, {"cleared": true, "snaps": 0, "keys": 100, "errors": 0, "ms": 30000, "flow": 0, "words": words})
	assert_eq(save["pace"]["key"]["samples"], [60])
	assert_eq(save["pace"]["key"]["wpm"], 50, "the median of the tuning and the trip")


func test_the_tuning_text_is_the_galley_notes() -> void:
	var text := Rules.tuning_text(false)
	assert_true(text.begins_with(GameData.tuning_notes()[0]))


func test_an_old_save_without_a_tuning_tunes_again_and_trips_still_finish() -> void:
	var save := Save.fresh()
	save["pace"] = {"key": {"wpm": 30, "best": 30, "samples": []}}
	var was: Dictionary = Save.data
	Save.data = save
	assert_false(Save.tuned())
	Save.data = was
	var t := Trip.begin(save, 0, "p0", 30, first(), zero_int(), half())
	t.finish(
		save, {"cleared": true, "snaps": 0, "keys": 100, "errors": 0, "ms": 30000, "flow": 0, "words": clean_words(3)}
	)
	assert_eq(save["trips"], 1)


func test_the_opening_keyframes_play_as_a_browser_would() -> void:
	assert_almost_eq(Keyframes.value("shuttle-fly", "x", 0.0), 88.0, 0.001)
	assert_almost_eq(Keyframes.value("shuttle-fly", "x", 0.2719), 101.0, 0.001)
	assert_almost_eq(Keyframes.value("shuttle-ramp", "sx", 0.5), 1.0, 0.001, "out while parked")
	assert_almost_eq(Keyframes.value("disembark", "x", 1.0, -26.0), -26.0, 0.001, "ends where they stand")
	var mid := Keyframes.value("shuttle-hatch", "opacity", 0.3472)
	assert_true(mid > 0.0 and mid < 1.0, "the hatch fades open")
	assert_almost_eq(Keyframes.value("disembark-face", "sx", 0.5), -1.0, 0.001, "facing the way they walk")


func test_the_opening_plays_once_for_a_new_save_and_not_for_an_old_one() -> void:
	assert_false(Save.fresh()["opened"], "a new save opens in space")
	Save.path = "user://test_save.json"
	var f := FileAccess.open(Save.path, FileAccess.WRITE)
	f.store_string(JSON.stringify({"version": 1, "trips": 3}))
	f.close()
	Save.load_save()
	assert_true(Save.data["opened"], "someone who has fished has seen it")
	Save.reset()
	Save.path = "user://save.json"
	Save.load_save()


func test_the_opening_eases_as_the_prototype() -> void:
	assert_almost_eq(Opening._ease(0.25), 0.125, 0.0001)
	assert_almost_eq(Opening._ease(0.75), 0.875, 0.0001)
	assert_almost_eq(Opening._ease(1.0), 1.0, 0.0001)


func test_the_demo_keeps_to_two_spots_and_ends_when_their_stars_are_won() -> void:
	assert_true(Rules.in_build(GameData.spot(0)))
	assert_true(Rules.in_build(GameData.spot(7)))
	assert_false(Rules.in_build(GameData.spot(8)), "Lantern Shallows waits for the full game")
	assert_false(Rules.in_build(GameData.spot(1)), "so do the side spots")
	var save := Save.fresh()
	save["stars"] = {"0": [0, 1, 2], "7": [1, 2]}
	assert_false(Rules.demo_mastered(save["stars"]))
	var t := Trip.begin(save, 7, "p0", 30, first(), zero_int(), half())
	var words := t.passage.split(" ")
	var report := {
		"cleared": true,
		"snaps": 0,
		"keys": t.passage.length(),
		"errors": 0,
		"ms": 30000,
		"flow": 0,
		"words": clean_words(words.size())
	}
	for b in t.bites.size():
		t.land(b, clean_words(int(t.bites[b]["len"])))
	var score := t.finish(save, report)
	assert_true(score["goals"][0]["met"], "two fish landed")
	assert_true(score["demo_done"], "the last star at the demo's spots ends it")
	assert_false(score["demo_end"], "Lantern Shallows had already been reached by its first star")
	assert_true(Rules.demo_mastered(save["stars"]))
	var again := Trip.begin(save, 7, "p0", 30, first(), zero_int(), half())
	for b in again.bites.size():
		again.land(b, clean_words(int(again.bites[b]["len"])))
	assert_false(again.finish(save, report)["demo_done"], "only once")


func test_the_first_star_at_the_demos_last_spot_says_the_demo_ends_there() -> void:
	var save := Save.fresh()
	save["stars"] = {"0": [0]}
	var t := Trip.begin(save, 7, "p0", 30, first(), zero_int(), half())
	var report := {
		"cleared": true,
		"snaps": 0,
		"keys": t.passage.length(),
		"errors": 0,
		"ms": 30000,
		"flow": 0,
		"words": clean_words(t.passage.split(" ").size())
	}
	var score := t.finish(save, report)
	assert_eq(score["opened"], "", "nothing opens past the demo")
	assert_true(score["demo_end"])


func test_shuttle_looks_open_at_the_start_with_levels_or_bought() -> void:
	var save := Save.fresh()
	var look := func(id: String) -> Dictionary:
		return GameData.shuttles.filter(func(l: Dictionary) -> bool: return l["id"] == id)[0]
	assert_true(Rules.shuttle_open(save, look.call("patchwork")))
	assert_false(Rules.shuttle_open(save, look.call("dawn")))
	save["level"] = 3
	assert_true(Rules.shuttle_open(save, look.call("dawn")))
	assert_false(Rules.shuttle_open(save, look.call("heron")))
	assert_eq(Purse.buy_shuttle(save, "heron"), "poor")
	save["gold"] = 500
	assert_eq(Purse.buy_shuttle(save, "heron"), "")
	assert_eq(int(save["gold"]), 100)
	assert_true(Rules.shuttle_open(save, look.call("heron")))
	assert_eq(Purse.buy_shuttle(save, "heron"), "owned")


func test_some_fish_come_out_only_in_their_weather_or_time() -> void:
	var lake := GameData.spot(0)
	Rules.now = {}
	assert_false("Rainbell" in Rules.patches(lake)[0]["pool"], "nothing seasonal with no conditions")
	Rules.now = {"weather": "rain", "time": "noon"}
	assert_true("Rainbell" in Rules.patches(lake)[0]["pool"])
	assert_false("Moonfin" in Rules.patches(lake)[1]["pool"])
	Rules.now = {"weather": "clear", "time": "night"}
	assert_true("Moonfin" in Rules.patches(lake)[1]["pool"])
	assert_false("Rainbell" in Rules.patches(lake)[0]["pool"])
	Rules.now = {}


func test_the_weather_changes_a_trip() -> void:
	var spot := GameData.spot(0)
	Rules.now = {"weather": "fog", "time": "noon"}
	assert_true(Rules.trip_params(spot, {}, 40)["mist"])
	assert_false(Rules.trip_params(spot, {"light": 1}, 40)["mist"], "the Floodlight sees through it")
	Rules.now = {"weather": "storm", "time": "noon"}
	assert_eq(Rules.trip_params(spot, {}, 40)["hazard_hit"]["icon"], GameData.constants["hazards"]["gale"]["icon"])
	var calm: float = Rules.trip_params(spot, {}, 40)["typo"]
	Rules.now = {"weather": "snow", "time": "noon"}
	assert_gt(float(Rules.trip_params(spot, {}, 40)["typo"]), calm - 0.001)
	Rules.now = {}
