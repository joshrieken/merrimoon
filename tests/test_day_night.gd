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
