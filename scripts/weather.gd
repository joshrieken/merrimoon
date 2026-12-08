extends Node
## The weather over the lake (owner, 2026-12-08: docs/PORT.md "Weather"): clear most of the time; at the start and
## every 20 to 40 minutes after, a chance of rain, fog, a storm or snow. A change waits for a calm moment (as
## DayNight's clock does: `DayNight.calm`) and eases in or out over TURN seconds. Looks and sounds only for now (no
## change to the fishing). An autoload: `WeatherView` (in the lake scene) draws it, `Ambience` plays it.

## Each frame `k` moves, and when the kind changes.
signal changed(kind: String)

const KINDS := ["clear", "rain", "fog", "storm", "snow"]
## How likely each is when the weather turns (clear most of the time).
const ODDS := {"clear": 55.0, "rain": 15.0, "fog": 14.0, "storm": 7.0, "snow": 9.0}
const TURN := 8.0

## What's falling or hanging now, and how far it has come in (0 none, 1 full). Going from one to another, the old
## eases out to clear first, then the new comes in.
var kind := "clear"
var k := 0.0
var _next := "clear"
var _wait := 0.0
var _check := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# The game starts in whatever the weather is (no easing in at launch); tools always start clear.
	if Settings.weather != "auto":
		kind = Settings.weather
		_next = kind
		k = 1.0 if kind != "clear" else 0.0
	elif not Settings.scripted:
		kind = _roll()
		_next = kind
		k = 1.0 if kind != "clear" else 0.0
	_wait = randf_range(20.0, 40.0) * 60.0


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
		k = 1.0 if to != "clear" else 0.0
		changed.emit(kind)


func _process(delta: float) -> void:
	_wait -= delta
	# A kind chosen in the menu stays; Auto turns on its own.
	if Settings.weather != "auto":
		_next = Settings.weather
	elif _wait <= 0.0:
		_check += delta
		if _check >= 3.0:
			_check = 0.0
			if DayNight.calm.call():
				_wait = randf_range(20.0, 40.0) * 60.0
				_next = _roll()
	var step := delta / TURN
	if _next != kind:
		# Out to clear, then in as the next.
		k = maxf(0.0, k - step)
		if k == 0.0:
			kind = _next
			changed.emit(kind)
	elif kind != "clear" and k < 1.0:
		k = minf(1.0, k + step)


## How much of `which` is showing now (0..1).
func amount(which: String) -> float:
	return k if kind == which else 0.0
