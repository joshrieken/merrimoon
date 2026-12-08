extends Node
## The weather over the lake (owner, 2026-12-08: docs/PORT.md "Weather"): clear through the first mission (`unlocked`),
## then clear most of the time; at the start and every 20 to 40 minutes after, a chance of rain, fog, a storm or snow. A
## change waits for a calm moment (as DayNight's clock does: `DayNight.calm`) and eases in or out over TURN seconds.
## Some fish come only in their weather (Rules). An autoload: `WeatherView` (in the lake scene) draws it, `Ambience`
## plays it.

## When the kind it is turning to changes.
signal changed(kind: String)

const KINDS := ["clear", "rain", "fog", "storm", "snow"]
## How likely each is when the weather turns (clear most of the time).
const ODDS := {"clear": 55.0, "rain": 15.0, "fog": 14.0, "storm": 7.0, "snow": 9.0}
const TURN := 8.0

## What the weather is turning to (or is), and how much of each kind is showing (0..1): each eases toward 1 for
## `kind` and 0 for the rest together, so rain can thicken into a storm, or fog lift as snow comes, smoothly.
var kind := "clear"
var _amounts := {}
var _next := "clear"
var _wait := 0.0
var _check := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# The game starts in whatever the weather is (no easing in at launch); tools always start clear.
	for w: String in KINDS:
		_amounts[w] = 0.0
	if Settings.weather != "auto":
		kind = Settings.weather
	elif not Settings.scripted and unlocked():
		kind = _roll()
	_next = kind
	_amounts[kind] = 1.0
	_wait = randf_range(20.0, 40.0) * 60.0


## Whether the weather turns on its own yet (owner, 2026-12-08: not till later; the first mission, Stillglass Lake,
## is always clear): once a second spot is open. A kind chosen in the menu shows whenever.
func unlocked() -> bool:
	return Rules.open_spots(Save.data) > 1


func _roll() -> String:
	var total := 0.0
	for w: float in ODDS.values():
		total += w
	var r := randf() * total
	for name: String in ODDS:
		r -= ODDS[name]
		if r <= 0.0:
			return name
	return "clear"


## Turns to `to` (eased); for tests, the debug keys and anything that wants a weather now.
func set_weather(to: String, at_once := false) -> void:
	_next = to
	if at_once:
		kind = to
		for w: String in KINDS:
			_amounts[w] = 1.0 if w == to else 0.0
		changed.emit(kind)


func _process(delta: float) -> void:
	_wait -= delta
	# A kind chosen in the menu stays; Auto turns on its own.
	if Settings.weather != "auto":
		_next = Settings.weather
	elif not unlocked():
		# (Clear through the first mission.)
		_next = "clear"
	elif _wait <= 0.0:
		_check += delta
		if _check >= 3.0:
			_check = 0.0
			if DayNight.calm.call():
				_wait = randf_range(20.0, 40.0) * 60.0
				_next = _roll()
	if _next != kind:
		kind = _next
		changed.emit(kind)
	var step := delta / TURN
	for w: String in KINDS:
		_amounts[w] = move_toward(float(_amounts[w]), 1.0 if w == kind else 0.0, step)


## How much of `which` is showing now (0..1).
func amount(which: String) -> float:
	return float(_amounts.get(which, 0.0))


## How cloudy it is (0 clear .. 1 a storm's sky): the cloud deck, the fading of the stars and moon.
func overcast() -> float:
	return minf(1.0, 0.85 * amount("rain") + amount("storm") + 0.45 * amount("fog") + 0.75 * amount("snow"))
