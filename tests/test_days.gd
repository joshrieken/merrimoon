extends GutTest
## Days and the time of day (Days): the clock runs from the morning, a jump moves it on, past 2 am the angler dozes
## off, resting begins the next day; DayNight shows the hour.

var _was: Dictionary
var _hold: Callable


func before_each() -> void:
	_was = Save.data.duplicate(true)
	_hold = Days.hold
	Save.data = Save.fresh()


func after_each() -> void:
	Save.data = _was
	Days.hold = _hold
	Days.speed = 1.0


func test_a_day_starts_in_the_morning() -> void:
	assert_eq(Days.day(), 1)
	assert_eq(Days.hour(), Days.START_HOUR)
	assert_eq(Days.label(), "Day 1, 6:30 am")


func test_the_clock_shows_five_minute_steps() -> void:
	assert_eq(Days.time_text(13.99), "1:55 pm")
	assert_eq(Days.time_text(0.0), "12:00 am")
	assert_eq(Days.time_text(24.5), "12:30 am")
	assert_eq(Days.time_text(12.0), "12:00 pm")


func test_the_clock_runs_unless_held() -> void:
	Days.hold = func() -> bool: return false
	Days._process(Days.REAL_DAY / 24.0)
	assert_almost_eq(Days.hour(), Days.START_HOUR + 1.0, 0.001, "an hour of the day in REAL_DAY / 24 seconds")
	Days.hold = func() -> bool: return true
	Days._process(100.0)
	assert_almost_eq(Days.hour(), Days.START_HOUR + 1.0, 0.001)


func test_a_trip_spends_hours() -> void:
	Days.spend()
	assert_eq(Days.hour(), Days.START_HOUR + Days.TRIP_HOURS)
	assert_eq(Days.day(), 1)


func test_past_2_am_the_angler_dozes_off() -> void:
	watch_signals(Days)
	Days.advance(Days.END_HOUR - Days.START_HOUR - 0.1)
	assert_true(Days.late())
	assert_eq(Days.day(), 1)
	Days.advance(0.2)
	assert_eq(Days.day(), 2)
	assert_eq(Days.hour(), Days.START_HOUR)
	assert_true(Save.data["tired"])
	assert_signal_emitted_with_parameters(Days, "new_day", [true, {"fish": 0, "coins": 0, "day": 1}])


func test_resting_begins_the_next_day_rested_with_a_summary() -> void:
	watch_signals(Days)
	Days.advance(8.0)
	Save.data["fish_caught"] = 4
	Save.data["money_earned"] = 120
	Days.rest()
	assert_eq(Days.day(), 2)
	assert_eq(Days.hour(), Days.START_HOUR)
	assert_false(Save.data["tired"])
	assert_signal_emitted_with_parameters(Days, "new_day", [false, {"fish": 4, "coins": 120, "day": 1}])
	assert_eq(Days.today(), {"fish": 0, "coins": 0})
