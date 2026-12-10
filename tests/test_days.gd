extends GutTest
## Days and their slots (Days): a trip spends one, the light follows the slot, resting or staying up past the small
## hours begins the next day.

var _was: Dictionary


func before_each() -> void:
	_was = Save.data.duplicate(true)
	Save.data = Save.fresh()


func after_each() -> void:
	Save.data = _was


func test_a_day_starts_in_the_morning() -> void:
	assert_eq(Days.day(), 1)
	assert_eq(Days.slot()["id"], "morning")
	assert_eq(Days.light(), "morning")


func test_spending_moves_through_the_day_and_its_light() -> void:
	var lights := []
	for i in 5:
		lights.append(Days.light())
		Days.spend()
	assert_eq(lights, ["morning", "noon", "afternoon", "evening", "night"])
	assert_eq(Days.slot()["id"], "late")
	assert_true(Days.late())
	assert_eq(Days.day(), 1)


func test_past_the_small_hours_the_angler_dozes_off() -> void:
	watch_signals(Days)
	for i in Days.slots().size():
		Days.spend()
	assert_eq(Days.day(), 2)
	assert_eq(Days.index(), 0)
	assert_true(Save.data["tired"])
	assert_signal_emitted_with_parameters(Days, "new_day", [true, {"fish": 0, "coins": 0, "day": 1}])


func test_resting_begins_the_next_day_rested_with_a_summary() -> void:
	watch_signals(Days)
	Days.spend()
	Save.data["fish_caught"] = 4
	Save.data["money_earned"] = 120
	Days.rest()
	assert_eq(Days.day(), 2)
	assert_eq(Days.slot()["id"], "morning")
	assert_false(Save.data["tired"])
	assert_signal_emitted_with_parameters(Days, "new_day", [false, {"fish": 4, "coins": 120, "day": 1}])
	assert_eq(Days.today(), {"fish": 0, "coins": 0})


func test_auto_time_of_day_follows_the_slot() -> void:
	var was: String = Settings.time_of_day
	Settings.time_of_day = "auto"
	Days.spend()
	Days.spend()
	assert_true(DayNight.wants_day())
	assert_eq(DayNight.wants_light(), "afternoon")
	Days.spend()
	Days.spend()
	assert_false(DayNight.wants_day())
	Settings.time_of_day = was
