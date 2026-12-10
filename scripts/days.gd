extends Node
## Days and their slots (docs/DESIGN.md "A day is five slots", 2026-12-08; built 2026-12-09): one day count for
## everything, each day morning, midday, afternoon, evening and night, then two late slots (late night, the small
## hours) for staying up. The slots are data (constants.json `slots`: id, name, the light it's in, `late`). A big
## thing spends a slot (a fishing outing now; ark visitors and town errands when they're built) and the light moves
## on to the next (DayNight turns, time sped up); small things are free. Resting on the ark ends the day; past the
## small hours the angler dozes off on the pier and wakes on the next morning, tired (Save `tired`, for the
## tiredness to come). An autoload; the save holds `day` (from 1) and `slot` (an index into the slots).

## The day or slot changed (the frame's label, anything showing them).
signal changed
## A new day began: how it ended (true: dozed off past the small hours) and what the day before brought.
signal new_day(dozed: bool, summary: Dictionary)


func slots() -> Array:
	return GameData.constants["slots"]


func day() -> int:
	return maxi(1, int(Save.data.get("day", 1)))


func index() -> int:
	return clampi(int(Save.data.get("slot", 0)), 0, slots().size() - 1)


func slot() -> Dictionary:
	return slots()[index()]


## The light the slot is in: one of DayNight.LIGHTS' keys, or "night".
func light() -> String:
	return String(slot()["light"])


## Staying up: one of the slots after night.
func late() -> bool:
	return bool(slot().get("late", false))


## "Day 3, afternoon".
func label() -> String:
	return tr("Day %d, %s") % [day(), tr(String(slot()["name"])).to_lower()]


## A slot spent: on to the next, the light turning; past the last the angler dozes off and the next day begins.
func spend() -> void:
	if index() >= slots().size() - 1:
		_begin_day(true)
		return
	Save.data["slot"] = index() + 1
	Save.write()
	changed.emit()


## Resting on the ark: the day ends, the next begins in the morning.
func rest() -> void:
	_begin_day(false)


## What today has brought so far: {fish, coins} since the morning.
func today() -> Dictionary:
	var start: Dictionary = Save.data.get("day_start", {})
	return {
		"fish": int(Save.data.get("fish_caught", 0)) - int(start.get("fish", 0)),
		"coins": int(Save.data.get("money_earned", 0)) - int(start.get("coins", 0)),
	}


func _begin_day(dozed: bool) -> void:
	var summary := today()
	summary["day"] = day()
	Save.data["day"] = day() + 1
	Save.data["slot"] = 0
	Save.data["tired"] = dozed
	Save.data["day_start"] = {
		"fish": int(Save.data.get("fish_caught", 0)), "coins": int(Save.data.get("money_earned", 0))
	}
	Save.write()
	changed.emit()
	new_day.emit(dozed, summary)
	DayNight.refresh(false)
