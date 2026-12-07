extends GutTest
## The rules give the prototype's numbers (its test/typecast/game_test.exs, case for case).


func word(opts := {}) -> Dictionary:
	var w := {"chars": 6, "errors": 0, "ms": 1200, "rush": false, "net": false}
	w.merge(opts, true)
	return w


func report(opts := {}) -> Dictionary:
	var r := {"cleared": true, "snaps": 0, "keys": 200, "errors": 0, "ms": 60000, "flow": 0}
	r.merge(opts, true)
	return r


func fixed(x: float) -> Callable:
	return func() -> float: return x


func test_levels_cost_one_and_a_half_times_the_last_and_xp_carries_over() -> void:
	assert_eq(Rules.xp_to_next(1), 300)
	assert_eq(Rules.xp_to_next(2), 450)
	assert_eq(Rules.add_xp(1, 0, 299), [1, 299])
	assert_eq(Rules.add_xp(1, 200, 600), [3, 50])
	assert_eq(Rules.xp_to_next(12), int(GameData.constants["xp_to_next"][11]))


func test_sale_price_rises_ten_percent_a_level_rounded_up() -> void:
	assert_eq(Rules.sell_price("Minnow", 1), 10)
	assert_eq(Rules.sell_price("Minnow", 2), 11)
	assert_eq(Rules.sell_price("Bass", 11), 240)


func test_upgrade_cost_grows_and_stops_at_max() -> void:
	var reel := GameData.upgrade("reel")
	assert_eq(Rules.upgrade_cost(reel, 0), 100)
	assert_eq(Rules.upgrade_cost(reel, 1), 150)
	assert_eq(Rules.upgrade_cost(reel, 5), -1)


func test_the_pull_follows_stretch_and_pace_and_carbon_drag() -> void:
	var abyss := GameData.spot(6)
	assert_almost_eq(Rules.trip_params(abyss, {}, 48)["drag"], 2.3, 0.0001)
	assert_almost_eq(Rules.trip_params(abyss, {"reel": 5}, 48)["drag"], 1.15, 0.0001)
	assert_lt(Rules.trip_params(GameData.spot(0), {}, 48)["drag"], Rules.trip_params(abyss, {}, 48)["drag"])
	assert_almost_eq(Rules.trip_params(abyss, {}, 96)["drag"], 4.6, 0.0001)
	assert_almost_eq(Rules.trip_params(abyss, {}, 48)["typo"], 90.0, 0.0001)
	assert_almost_eq(Rules.trip_params(abyss, {"line": 10}, 48)["typo"], 22.5, 0.0001)


func test_the_path_opens_a_spot_at_a_time_and_side_spots_by_permit() -> void:
	var path := GameData.path()
	var first: Dictionary = path[0]
	var second: Dictionary = path[1]
	assert_eq(int(first["id"]), 0)
	assert_eq(int(second["id"]), 7)
	assert_true(Rules.is_open({"stars": {}, "permits": [0]}, first))
	assert_false(Rules.is_open({"stars": {}, "permits": [0]}, second))
	assert_true(Rules.is_open({"stars": {"0": [2]}, "permits": [0]}, second))
	assert_false(Rules.is_open({"stars": {}, "permits": [0]}, GameData.spot(1)))
	assert_true(Rules.is_open({"stars": {}, "permits": [0, 1]}, GameData.spot(1)))
	assert_eq(path[-1]["trophy"], "Stillfin")
	assert_eq(int(Rules.next_on_path(first)["id"]), 7)


func test_goals() -> void:
	var score := {"cleared": true, "haul": ["Minnow", "Stillfin"], "accuracy": 96, "wpm": 42}
	assert_true(Rules.goal_met(["fish", 2], score, 40, false))
	assert_false(Rules.goal_met(["fish", 3], score, 40, false))
	assert_true(Rules.goal_met(["accuracy", 95], score, 40, false))
	assert_true(Rules.goal_met(["pace", 105], score, 40, false))
	assert_false(Rules.goal_met(["pace", 105], score, 41, false))
	var uncleared := score.duplicate()
	uncleared["cleared"] = false
	assert_false(Rules.goal_met(["pace", 100], uncleared, 40, false))
	assert_true(Rules.goal_met(["streak"], score, 40, true))
	assert_true(Rules.goal_met(["trophy"], score, 40, false))
	assert_eq(Rules.goal_text(["fish", 1.0]), "Land a fish")
	assert_eq(Rules.goal_text(["pace", 100.0]), "Clear it at your pace")


func test_the_pace_is_the_median_never_below_eighty_percent_of_the_best() -> void:
	assert_eq(Rules.pace_from([40, 50, 45], 40), [45, 45])
	assert_eq(Rules.pace_from([40, 50], 40), [45, 45])
	assert_eq(Rules.pace_from([20, 22, 30], 60), [48, 60])


func test_calm_speed_leaves_out_the_fights_and_the_net() -> void:
	var words := []
	for i in 10:
		words.append(word({"ms": 100 if i in [2, 3, 4] else 1200, "net": i == 9}))
	assert_eq(Rules.calm_wpm(words, [{"at": 2, "len": 3}]), 60)
	assert_eq(Rules.calm_wpm(words.slice(0, 2), []), -1)


func test_a_spot_caps_its_bites_and_a_trophy_fight_is_longer() -> void:
	var rand := func(n: int) -> int: return 3 % n
	assert_eq(Rules.plan_bites(40, rand, GameData.spot(0)).size(), 1)
	assert_lte(Rules.plan_bites(40, rand, GameData.spot(7)).size(), 2)
	assert_eq(Rules.plan_bites(45, rand, GameData.spot(10))[-1]["len"], 9)


func test_the_gyroscope_softens_hazards_and_skills_show_only_when_owned() -> void:
	var river := GameData.spot(3)
	assert_almost_eq(Rules.trip_params(river, {}, 40)["hazard_hit"]["damage"], 5.0, 0.0001)
	assert_almost_eq(Rules.trip_params(river, {"stab": 5}, 40)["hazard_hit"]["damage"], 0.0, 0.0001)
	assert_eq(Rules.trip_params(river, {}, 40)["skills"], [])
	var skills: Array = Rules.trip_params(river, {"net": 1}, 40)["skills"]
	assert_eq(skills.size(), 1)
	assert_eq(skills[0]["id"], "net")


func test_a_clean_quick_word_in_a_streak_tilts_the_roll() -> void:
	assert_eq(Rules.boost(word({"errors": 1}), 0), 0.0)
	assert_eq(Rules.boost(word({"net": true}), 0), 0.0)
	var slow := Rules.boost(word({"ms": 60000}), 0)
	var fast := Rules.boost(word({"ms": 500}), 0)
	assert_lt(slow, fast)
	assert_gt(Rules.boost(word({"ms": 500, "rush": true}), 0), fast)
	assert_almost_eq(Rules.boost(word({"errors": 1}), 10), 1.0, 0.0001)


func test_the_golden_lure_makes_rare_fish_more_likely() -> void:
	var pool: Dictionary = GameData.spot(1)["pool"]
	var share := func(by: float) -> float:
		var n := 2000
		var hits := 0
		for i in range(1, n + 1):
			var r := ((i * 7919) % n) / float(n)
			if Rules.roll(pool, by, fixed(r)) == "Koi":
				hits += 1
		return hits / float(n)
	assert_gt(share.call(1.0), share.call(0.0))


func test_bites_are_two_to_five_fights_with_calm_words_between() -> void:
	for count: int in [30, 38, 45, 52]:
		for seed in 21:
			var rand := func(n: int) -> int: return (seed * 7 + count) % n
			var bites := Rules.plan_bites(count, rand)
			assert_between(bites.size(), 2, 5, "%d words: %s" % [count, bites])
			assert_gte(bites[0]["at"], 2)
			for b: Dictionary in bites:
				assert_between(b["len"], 5, 7)
				assert_lte(b["at"] + b["len"], count)
			for i in bites.size() - 1:
				assert_gte(bites[i + 1]["at"], bites[i]["at"] + bites[i]["len"] + 3)


func test_a_better_fight_lands_rarer_heavier_fish() -> void:
	var clean := []
	var sloppy := []
	for i in 6:
		clean.append(word({"ms": 300, "rush": true}))
		sloppy.append(word({"errors": 1}))
	assert_eq(Rules.fight_quality(sloppy), 0.0)
	assert_eq(Rules.fight_quality(clean), 1.0)
	var good := Rules.land_fish(GameData.spot(0), {}, clean, fixed(0.5))
	var poor := Rules.land_fish(GameData.spot(0), {}, sloppy, fixed(0.5))
	var lb: Array = GameData.fish[good["name"]]["lb"]
	assert_between(good["lb"], lb[0], lb[1])
	assert_between(good["size"], 0.0, 1.0)
	assert_gt(good["size"], poor["size"])
	assert_has(["common", "uncommon", "rare", "legendary"], good["rarity"])


func test_a_patch_pool_overrides_the_spot_pool() -> void:
	var fish := Rules.land_fish(GameData.spot(0), {}, [], fixed(0.5), {"Sardine": 1})
	assert_eq(fish["name"], "Sardine")


func test_xp_from_the_fish_form_and_the_clear() -> void:
	var landed := [{"name": "Minnow", "lb": 0.4}, {"name": "Sardine", "lb": 0.6}]
	var s := Rules.score_trip(GameData.spot(0), report(), landed)
	assert_true(s["cleared"])
	assert_eq(s["haul"], ["Minnow", "Sardine"])
	assert_eq(s["wpm"], 40)
	assert_eq(s["accuracy"], 100)
	assert_has(s["lines"], ["Fish", 60])
	assert_has(s["lines"], ["Form", 80])
	assert_has(s["lines"], ["Passage cleared", 60])
	assert_eq(s["xp"], 200)


func test_running_out_of_line_keeps_the_fish_without_the_clear_bonus() -> void:
	var s := Rules.score_trip(GameData.spot(0), report({"cleared": false, "snaps": 4}), [{"name": "Minnow", "lb": 0.1}])
	assert_false(s["cleared"])
	assert_eq(s["haul"], ["Minnow"])
	assert_has(s["lines"], ["Passage cleared", 0])


func test_accuracy_counts_every_key() -> void:
	assert_eq(Rules.score_trip(GameData.spot(0), report({"keys": 10, "errors": 30}), [])["accuracy"], 25)


func test_spot_xp_scales_the_fish_line() -> void:
	var landed := [{"name": "Minnow", "lb": 0.4}]
	assert_has(Rules.score_trip(GameData.spot(0), report(), landed)["lines"], ["Fish", 30])
	assert_has(Rules.score_trip(GameData.spot(6), report(), landed)["lines"], ["Fish", 300])


func test_a_bonus_fish_is_due_when_nothing_landed_in_the_last_third() -> void:
	var passage := " ".join(
		PackedStringArray(
			["word", "word", "word", "word", "word", "word", "word", "word", "word", "word", "word", "word"]
		)
	)
	var bites := [{"at": 1, "len": 3}, {"at": 9, "len": 3}]
	assert_true(Rules.bonus_due(passage, bites, []))
	assert_true(Rules.bonus_due(passage, bites, [{"i": 0}]))
	assert_false(Rules.bonus_due(passage, bites, [{"i": 0}, {"i": 1}]))
