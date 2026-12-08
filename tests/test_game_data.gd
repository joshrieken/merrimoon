extends GutTest
## The data exported from the prototype loads and holds what the game needs.


func test_fish_have_value_weight_icon_and_rarity() -> void:
	# 13 from the prototype, and 6 that only come out in some weather or at some time (owner, 2026-12-08).
	assert_eq(GameData.fish.size(), 19)
	var minnow: Dictionary = GameData.fish["Minnow"]
	assert_eq(int(minnow["value"]), 10)
	assert_eq(minnow["rarity"], "common")
	assert_eq(minnow["lb"], [0.1, 0.4])


func test_the_path_starts_at_stillglass_lake_with_its_goals() -> void:
	var path := GameData.path()
	assert_eq(path.size(), 6)
	assert_eq(path[0]["name"], "Stillglass Lake")
	# (JSON numbers come in as floats.)
	assert_eq(path[0]["goals"][0], ["fish", 1.0])


func test_every_spot_has_eight_passages() -> void:
	for s: Dictionary in GameData.spots:
		assert_eq(GameData.passages(int(s["id"])).size(), 8, s["name"])


func test_odile_has_her_calls() -> void:
	assert_eq(GameData.odile["home"]["hello"].size(), 11)
	assert_true(GameData.odile["chart"].has("chart"))


func test_upgrades_and_the_xp_curve() -> void:
	assert_eq(GameData.upgrade("line")["name"], "Titanium Line")
	assert_eq(GameData.constants["xp_to_next"].size(), 60)
