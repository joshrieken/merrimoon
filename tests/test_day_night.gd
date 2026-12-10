extends GutTest
## Day or night drawn from the hour: the clock's (Days), or one the debug key holds.

var _was: Dictionary
var _tod: String


func before_each() -> void:
	_was = Save.data.duplicate(true)
	_tod = Settings.time_of_day
	Save.data = Save.fresh()


func after_each() -> void:
	Save.data = _was
	Settings.time_of_day = _tod


func _at(h: float) -> void:
	Settings.time_of_day = "auto"
	Save.data["hour"] = h
	DayNight._draw_hour(DayNight.hour(), true)


func test_the_clock_chooses() -> void:
	_at(12.0)
	assert_true(DayNight.day)
	assert_eq(DayNight.light, "noon")
	_at(23.0)
	assert_false(DayNight.day)
	_at(25.0)
	assert_false(DayNight.day, "past midnight is night")


func test_the_sun_is_down_before_dark_and_up_at_noon() -> void:
	_at(12.0)
	assert_eq(DayNight.body_y(), 0.0)
	_at(19.5)
	assert_true(DayNight.k > 0.5, "still light")
	assert_eq(DayNight.body_shown(), 0.0, "the sun behind the hills")


func test_the_setting_holds_an_hour() -> void:
	Save.data["hour"] = 23.0
	Settings.time_of_day = "afternoon"
	DayNight._draw_hour(DayNight.hour(), true)
	assert_true(DayNight.day)
	assert_eq(DayNight.light, "afternoon")
