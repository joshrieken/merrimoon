extends GutTest
## The live fight plays as the prototype's Trip hook: reeling, typos, idle pull, snaps, streaks, the Net.

const NEVER := 0.99


func never() -> Callable:
	return func() -> float: return NEVER


func params(opts := {}) -> Dictionary:
	var p := Rules.trip_params(GameData.spot(7), {}, 40)
	p["run_chance"] = 0.0
	p["hazard_hit"] = null
	p.merge(opts, true)
	return p


func type_all(f: Fight, s: String, now: int, ms_per_key := 100) -> int:
	for ch in s:
		f.type_char(ch, now)
		now += ms_per_key
	return now


func test_typing_the_passage_clears_it_with_a_word_by_word_report() -> void:
	var f := Fight.new("one two three", params(), [])
	var got := []
	f.finished.connect(func(r: Dictionary) -> void: got.append(r))
	f.start(0)
	type_all(f, "one two three", 0)
	assert_eq(got.size(), 1)
	var r: Dictionary = got[0]
	assert_true(r["cleared"])
	assert_eq(r["keys"], 13)
	assert_eq(r["errors"], 0)
	assert_eq(r["words"].size(), 3)
	assert_eq(r["words"].map(func(w: Dictionary) -> int: return w["chars"]), [4, 4, 5])


func test_a_bite_starts_a_fight_and_its_last_word_wins_it() -> void:
	var f := Fight.new("a b c d e f g", params(), [{"at": 2, "len": 3}])
	var started := []
	var won := []
	f.fight_started.connect(func(b: Dictionary) -> void: started.append(b))
	f.fight_won.connect(func(i: int, ws: Array) -> void: won.append([i, ws.size()]))
	f.start(0)
	type_all(f, "a b ", 0)
	assert_eq(started.size(), 1)
	assert_eq(f.tension, 20.0, "the line takes up tension")
	type_all(f, "c d e ", 1000)
	assert_eq(won, [[0, 3]])
	assert_true(f.fight.is_empty())


func test_a_typo_in_a_fight_pulls_and_breaks_the_streak() -> void:
	var f := Fight.new("a b c d e f g", params(), [{"at": 1, "len": 5}])
	f.start(0)
	type_all(f, "a ", 0)
	var before := f.tension
	f.type_char("x", 500)
	assert_almost_eq(f.tension, before + float(f.params["typo"]), 0.001)
	assert_eq(f.errors, 1)
	assert_eq(f.streak, 0)


func test_idle_in_a_fight_pulls_harder_until_the_line_snaps() -> void:
	var f := Fight.new("a b c d e f g h i j", params(), [{"at": 1, "len": 5}])
	var snapped := []
	f.snapped.connect(func(left: int) -> void: snapped.append(left))
	f.start(0)
	type_all(f, "a ", 0)
	var now := 200
	while snapped.is_empty() and now < 60000:
		now += Fight.TICK_MS
		f.tick(now, never())
	assert_eq(snapped, [2], "a spare is tied on")
	assert_true(f.locked())
	f.type_char("b", now + 100)
	assert_eq(f.keys, 2, "keys do nothing while tying on")
	f.tick(now + Fight.SNAP_LOCK_MS, never())
	assert_false(f.locked())
	assert_eq(f.tension, 0.0)


func test_the_fourth_snap_ends_the_trip() -> void:
	var f := Fight.new("a b c d e f g h", params(), [{"at": 1, "len": 5}])
	var got := []
	f.finished.connect(func(r: Dictionary) -> void: got.append(r))
	f.start(0)
	type_all(f, "a ", 0)
	f.snaps = 3
	f.tension = 99.0
	f.type_char("x", 300)
	assert_eq(got.size(), 1)
	assert_false(got[0]["cleared"])
	assert_eq(got[0]["snaps"], 4)


func test_where_the_line_cannot_break_tension_stops_at_eighty() -> void:
	var f := Fight.new("a b c d e f g h", Rules.trip_params(GameData.spot(0), {}, 40), [{"at": 1, "len": 5}])
	f.params["run_chance"] = 0.0
	f.start(0)
	type_all(f, "a ", 0)
	for t in 600:
		f.tick(300 + t * 100, never())
	assert_eq(f.snaps, 0)
	assert_almost_eq(f.tension, 80.0, 0.001)


func test_thirty_clean_keys_start_a_streak_and_a_typo_ends_it() -> void:
	var text := "abcde ".repeat(8).strip_edges()
	var f := Fight.new(text, params({"streak": true}), [])
	var rushes := []
	f.rush_changed.connect(func(on: bool) -> void: rushes.append(on))
	f.start(0)
	type_all(f, text.substr(0, 30), 0)
	assert_true(f.rush)
	f.type_char("x", 5000)
	assert_eq(rushes, [true, false])


func test_the_net_finishes_a_word_and_marks_it() -> void:
	var f := Fight.new("one two three", params(), [])
	f.start(0)
	f.type_char("o", 0)
	assert_true(f.use_skill({"id": "net", "cooldown": 25}, 100))
	assert_eq(f.index, 4)
	assert_true(f.words[0]["net"])
	assert_false(f.use_skill({"id": "net", "cooldown": 25}, 200), "it rests")


func test_flow_is_the_share_of_ticks_in_a_streak() -> void:
	var text := "abcde ".repeat(10).strip_edges()
	var f := Fight.new(text, params({"streak": true}), [])
	var got := []
	f.finished.connect(func(r: Dictionary) -> void: got.append(r))
	f.start(0)
	var now := 0
	for ch in text:
		f.type_char(ch, now)
		now += 100
		f.tick(now, never())
	assert_between(got[0]["flow"], 40, 60)
