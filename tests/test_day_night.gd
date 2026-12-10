extends GutTest
## Day or night: the setting (a debug key) choosing; Auto follows the day's slot (test_days).


func test_the_setting_chooses() -> void:
	var was: String = Settings.time_of_day
	Settings.time_of_day = "day"
	assert_true(DayNight.wants_day())
	Settings.time_of_day = "night"
	assert_false(DayNight.wants_day())
	Settings.time_of_day = was


func test_the_setting_picks_the_light() -> void:
	var was: String = Settings.time_of_day
	for t: String in ["morning", "afternoon", "evening"]:
		Settings.time_of_day = t
		assert_true(DayNight.wants_day())
		assert_eq(DayNight.wants_light(), t)
	Settings.time_of_day = "day"
	assert_eq(DayNight.wants_light(), "noon")
	Settings.time_of_day = was
