extends GutTest
## Day or night: the prototype's clock rule (theme.js daytime), and the setting choosing.


func at(month: int, day: int, hour: int, minute := 0) -> Dictionary:
	return {"year": 2026, "month": month, "day": day, "hour": hour, "minute": minute}


func test_noon_is_day_and_midnight_night() -> void:
	assert_true(DayNight.daytime(at(3, 20, 12)))
	assert_false(DayNight.daytime(at(3, 20, 0)))


func test_summer_evenings_are_longer_than_winter_ones() -> void:
	# About 15 hours of day in late June (to about 20:15), 9 in late December (to about 17:15).
	assert_true(DayNight.daytime(at(6, 21, 20)))
	assert_false(DayNight.daytime(at(12, 21, 18)))
	assert_false(DayNight.daytime(at(12, 21, 7, 30)))
	assert_true(DayNight.daytime(at(6, 21, 6)))


func test_the_setting_chooses() -> void:
	var was: String = Settings.time_of_day
	Settings.time_of_day = "day"
	assert_true(DayNight.wants_day())
	Settings.time_of_day = "night"
	assert_false(DayNight.wants_day())
	Settings.time_of_day = was


func test_the_day_has_a_morning_noon_and_evening() -> void:
	# Late March: day from about 6:45 to 18:45; morning its first 2.5 hours, evening its last.
	assert_eq(DayNight.phase(at(3, 20, 7)), "morning")
	assert_eq(DayNight.phase(at(3, 20, 12)), "noon")
	assert_eq(DayNight.phase(at(3, 20, 17)), "evening")
	assert_eq(DayNight.phase(at(3, 20, 23)), "night")


func test_the_setting_picks_the_light() -> void:
	var was: String = Settings.time_of_day
	for t: String in ["morning", "evening"]:
		Settings.time_of_day = t
		assert_true(DayNight.wants_day())
		assert_eq(DayNight.wants_light(), t)
	Settings.time_of_day = "day"
	assert_eq(DayNight.wants_light(), "noon")
	Settings.time_of_day = was
