extends Node
## Days and the time of day (owner, 2026-12-10: a real-time clock, as in Stardew, replacing the day's five slots of
## 2026-12-09): one day count for everything, and the hour of the day running on its own while the game plays,
## REAL_DAY real seconds to the whole 24 hours. A day begins at START_HOUR; past END_HOUR (2 am) the angler dozes
## off on the pier and wakes on the next morning, tired (Save `tired`, for the tiredness to come); resting on the ark
## ends it sooner. The clock stops while the game is paused (the menu), during the opening and during a call
## (`hold`, set by main). DayNight shows whatever hour it is. An autoload; the save holds `day` (from 1) and `hour`
## (from START_HOUR; past 24 after midnight).

## The day or the time shown changed (the frame's label, anything showing them).
signal changed
## A new day began: how it ended (true: dozed off past END_HOUR) and what the day before brought.
signal new_day(dozed: bool, summary: Dictionary)

const START_HOUR := 6.5
const END_HOUR := 26.0
## Real seconds to a whole day (45 a game hour; a first guess near Stardew's pace, not decided).
const REAL_DAY := 18.0 * 60.0
## What a fishing outing takes (while trips are on: Rules.TYPING).
const TRIP_HOURS := 2.0
## Anything in this group stops the clock while it's up (the rest and morning cards).
const HOLDS := "holds_time"
## Faster for testing (the debug overlay's Shift+F12: a day in a minute).
var speed := 1.0
## Whether the clock is stopped now; main sets it (the opening, a call). Stopped until it does, so tests and
## tools without the lake never move it.
var hold: Callable = func() -> bool: return true


func _ready() -> void:
	# (Paused with the tree: the menu stops the day.)
	process_mode = Node.PROCESS_MODE_PAUSABLE


func _process(delta: float) -> void:
	if hold.call() or get_tree().get_first_node_in_group(HOLDS) != null:
		return
	var was := hour()
	advance(delta * speed * 24.0 / REAL_DAY, false)
	# The label shows 5-minute steps; the save is written every half hour of the day (and on quitting).
	if floori(was * 12.0) != floori(hour() * 12.0):
		changed.emit()
	if floori(was * 2.0) != floori(hour() * 2.0):
		Save.write()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and not Save.scripted:
		Save.write()


func day() -> int:
	return maxi(1, int(Save.data.get("day", 1)))


## The hour now, from START_HOUR (past 24 after midnight).
func hour() -> float:
	return float(Save.data.get("hour", START_HOUR))


## Up past midnight.
func late() -> bool:
	return hour() >= 24.0


## The hour as a clock shows it, in 5-minute steps: "6:30 am".
static func time_text(h: float) -> String:
	var mins := floori(h * 12.0) * 5
	var hh := (mins / 60) % 24
	var shown := hh % 12
	return "%d:%02d %s" % [12 if shown == 0 else shown, mins % 60, "am" if hh < 12 else "pm"]


## "Day 3, 6:30 am".
func label() -> String:
	return tr("Day %d, %s") % [day(), time_text(hour())]


## Time passing by `hours`; past END_HOUR the angler dozes off and the next day begins. A jump (not the clock's own
## running) eases the light over (DayNight.ease_in).
func advance(hours: float, jump := true) -> void:
	if jump:
		DayNight.ease_in()
	var h := hour() + hours
	if h >= END_HOUR:
		_begin_day(true)
		return
	Save.data["hour"] = h
	if jump:
		Save.write()
		changed.emit()


## A fishing outing spent.
func spend() -> void:
	advance(TRIP_HOURS)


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
	DayNight.ease_in()
	var summary := today()
	summary["day"] = day()
	Save.data["day"] = day() + 1
	Save.data["hour"] = START_HOUR
	Save.data["tired"] = dozed
	Save.data["day_start"] = {
		"fish": int(Save.data.get("fish_caught", 0)), "coins": int(Save.data.get("money_earned", 0))
	}
	Save.write()
	changed.emit()
	new_day.emit(dozed, summary)
