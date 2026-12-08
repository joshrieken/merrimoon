extends Node
## Day or night (docs/PORT.md; owner, 2026-12-08): Settings.time_of_day chooses, or "auto" follows the local
## clock as the prototype's theme.js does (day between a rough sunrise and sunset for the date, checked every
## minute). An autoload.
##
## `k` is what's shown: 0 night, 1 day. It moves over TURN seconds when the time changes while playing (time
## sped up: the light sweeps up from the horizon, the night or day sounds pause and come back as the other, the
## music runs a little fast), and jumps when the game starts. Each material that `follow`s it gets it as its
## shader parameter `day` (shaders/day_night.gdshader), paused or not. (A global shader parameter never reached
## the shaders on the Compatibility renderer.) The opening comes down into whichever it is (owner,
## 2026-12-08: no turn there, and no changing it until the view has come down: `locked`). The clock's own
## changes (Auto) wait for a calm moment: not during a trip, the tuning, a call or the opening (`calm`, set by
## main); a change chosen in the menu happens at once.

signal turning(to_day: bool)
signal turned(day: bool)
## Each frame `k` moves (for whatever draws its colors itself).
signal shown(k: float)

const TURN := 6.0

var day := false
var k := 0.0
var _check := 0.0
## Whether now is a good moment for the clock to turn the time (main sets it); until it is, it checks every few
## seconds.
var calm: Callable = func() -> bool: return true
## Set while the opening comes down from space (owner, 2026-12-08): the menu's Time of day is dimmed until the
## view has settled on the lake.
var locked := false
var _waiting := false
var _materials: Array[WeakRef] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	day = wants_day()
	_show(1.0 if day else 0.0)


## Day between rough sunrise and sunset for the date (northern mid-latitudes, clock time: about 15 hours of day
## in late June, 9 in late December, centered a little after noon), as theme.js.
static func daytime(when: Dictionary) -> bool:
	var jan1 := Time.get_unix_time_from_datetime_dict({"year": when["year"], "month": 1, "day": 1})
	var today := Time.get_unix_time_from_datetime_dict(
		{"year": when["year"], "month": when["month"], "day": when["day"]}
	)
	var n := int((today - jan1) / 86400) + 1
	var length := 12.0 + 3.0 * cos(TAU * (n - 172) / 365.0)
	var hour := float(when["hour"]) + float(when["minute"]) / 60.0
	return absf(hour - 12.75) < length / 2.0


func wants_day() -> bool:
	match Settings.time_of_day:
		"day":
			return true
		"night":
			return false
	return daytime(Time.get_datetime_dict_from_system())


## Whether it should be day now; a change turns the time over TURN seconds (or at once, `animate` false).
func refresh(animate := true) -> void:
	var want := wants_day()
	if want == day:
		return
	day = want
	if animate and not Settings.scripted:
		turning.emit(day)
	else:
		_show(1.0 if day else 0.0)
		turned.emit(day)


func _process(delta: float) -> void:
	_check += delta
	if _check >= (3.0 if _waiting else 60.0):
		_check = 0.0
		_waiting = wants_day() != day and not calm.call()
		if not _waiting:
			refresh()
	var target := 1.0 if day else 0.0
	if k != target:
		_show(move_toward(k, target, delta / TURN))
		if k == target:
			turned.emit(day)


## A material that shows day or night by its `day` parameter.
func follow(m: ShaderMaterial) -> void:
	_materials.append(weakref(m))
	m.set_shader_parameter("day", k)


func _show(v: float) -> void:
	k = v
	_materials = _materials.filter(func(w: WeakRef) -> bool: return w.get_ref() != null)
	for w: WeakRef in _materials:
		(w.get_ref() as ShaderMaterial).set_shader_parameter("day", k)
	shown.emit(k)
