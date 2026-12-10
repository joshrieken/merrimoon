extends Node
## Day or night and the day's light (docs/PORT.md; owner, 2026-12-08): Auto is the day's slot (`Days`; owner,
## 2026-12-09: days have slots, the clock no longer chooses); Settings.time_of_day (a debug key, F12) holds one.
## An autoload.
##
## `k` is what's shown: 0 night, 1 day. It moves over TURN seconds when the time changes while playing (time sped up:
## the light sweeps up from the horizon, the night or day sounds pause and come back as the other, the lake runs LAPSE
## times as fast, a tape winding over the song), and jumps when the game starts. Each material that `follow`s it gets it
## as its shader parameter `day` (shaders/day_night.gdshader), paused or not. (A global shader parameter never reached
## the shaders on the Compatibility renderer.) The opening comes down into whichever it is (owner, 2026-12-08: no turn
## there, and no changing it until the view has come down: `locked`). A slot spent turns the light at the next calm
## moment: not during a trip, the tuning, a call or the opening (`calm`, set by main; checked every second).

signal turning(to_day: bool)
signal turned(day: bool)
## Each frame `k` moves (for whatever draws its colors itself).
signal shown(k: float)

const TURN := 6.0
## The light of the day's times (owner, 2026-12-08: morning, noon, evening, night; afternoon added 2026-12-09):
## the day art graded (each color times `grade`, plus `add`) and the sun lowered `sun` pixels toward the hills.
## Morning soft and pink, afternoon a little warmer, evening golden and low behind the mountains; noon as drawn.
const LIGHTS := {
	"morning": {"grade": Vector3(1.0, 0.9, 0.93), "add": Vector3(0.1, 0.04, 0.07), "sun": 26.0},
	"noon": {"grade": Vector3(1.0, 1.0, 1.0), "add": Vector3(0.0, 0.0, 0.0), "sun": 0.0},
	# (Owner, 2026-12-09: the day's slots have an afternoon: a little warmer, the sun starting down.)
	"afternoon": {"grade": Vector3(1.0, 0.95, 0.88), "add": Vector3(0.06, 0.025, 0.0), "sun": 12.0},
	"evening": {"grade": Vector3(1.0, 0.8, 0.72), "add": Vector3(0.13, 0.05, 0.0), "sun": 30.0},
}

var day := false
var k := 0.0
## The light by day (LIGHTS), and what's shown of it now: easing over TURN from the last one when it changes.
var light := "noon"
var grade := Vector3.ONE
var add := Vector3.ZERO
var sun := 0.0
var _from := {}
var _lk := 1.0
var _check := 0.0
## Whether now is a good moment for the clock to turn the time (main sets it); until it is, it checks every few
## seconds.
var calm: Callable = func() -> bool: return true
## Set while the opening comes down from space (owner, 2026-12-08): the menu's Time of day is dimmed until the
## view has settled on the lake.
var locked := false
var _materials: Array[WeakRef] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	day = wants_day()
	light = wants_light()
	_lk = 1.0
	_show(1.0 if day else 0.0)


## Auto is the day's slot (Days; owner, 2026-12-09: days have slots now, not the clock); the setting (a debug key)
## holds one.
func wants_day() -> bool:
	match Settings.time_of_day:
		"morning", "day", "afternoon", "evening":
			return true
		"night":
			return false
	return Days.light() != "night"


## The day's light it should be in now (LIGHTS' keys).
func wants_light() -> String:
	match Settings.time_of_day:
		"morning", "afternoon", "evening":
			return Settings.time_of_day
		"day", "night":
			return "noon"
	var l := Days.light()
	return "noon" if l == "night" else l


## Whether it should be day now; a change turns the time over TURN seconds (or at once, `animate` false).
func refresh(animate := true) -> void:
	var want_light := wants_light()
	if want_light != light:
		_from = {"grade": grade, "add": add, "sun": sun}
		light = want_light
		_lk = 0.0 if animate and not Settings.scripted else 1.0
		_show(k)
	var want := wants_day()
	if want == day:
		return
	day = want
	if animate and not Settings.scripted:
		turning.emit(day)
	else:
		_show(1.0 if day else 0.0)
		turned.emit(day)


## How fast the lake runs while the time turns (owner, 2026-12-08: a time-lapse: clouds, birds, the water all
## hurrying), at a calm moment only (never mid-trip); Music plays a tape winding over it.
const LAPSE := 4.0
var lapsing := false


func _process(delta: float) -> void:
	# (Its own clock runs on real time, whatever the lapse.)
	delta /= Engine.time_scale
	var turning_now := k != (1.0 if day else 0.0) or _lk < 1.0
	var lapse: bool = turning_now and not Settings.scripted and not get_tree().paused and calm.call()
	if lapse != lapsing:
		lapsing = lapse
		Engine.time_scale = LAPSE if lapse else 1.0
	_check += delta
	if _check >= 1.0:
		_check = 0.0
		if calm.call() and not locked:
			refresh()
	if _lk < 1.0:
		_lk = minf(1.0, _lk + delta / TURN)
		_show(k)
	var target := 1.0 if day else 0.0
	if k != target:
		_show(move_toward(k, target, delta / TURN))
		if k == target:
			turned.emit(day)


## A day color in the day's light now (as the shaders grade the day art).
func graded(c: Color) -> Color:
	# (The lift only as much as the color has light, as the shaders: the darks stay dark.)
	var lit := clampf(c.get_luminance() * 4.0, 0.0, 1.0)
	return Color(
		clampf(c.r * grade.x + add.x * lit, 0.0, 1.0),
		clampf(c.g * grade.y + add.y * lit, 0.0, 1.0),
		clampf(c.b * grade.z + add.z * lit, 0.0, 1.0),
		c.a
	)


## A material that shows day or night by its `day` parameter.
func follow(m: ShaderMaterial) -> void:
	_materials.append(weakref(m))
	m.set_shader_parameter("day", k)
	m.set_shader_parameter("grade", grade)
	m.set_shader_parameter("grade_add", add)


func _show(v: float) -> void:
	k = v
	var to: Dictionary = LIGHTS[light]
	var e := smoothstep(0.0, 1.0, _lk)
	grade = (_from.get("grade", to["grade"]) as Vector3).lerp(to["grade"], e)
	add = (_from.get("add", to["add"]) as Vector3).lerp(to["add"], e)
	sun = lerpf(float(_from.get("sun", to["sun"])), float(to["sun"]), e)
	_materials = _materials.filter(func(w: WeakRef) -> bool: return w.get_ref() != null)
	for w: WeakRef in _materials:
		var m := w.get_ref() as ShaderMaterial
		m.set_shader_parameter("day", k)
		m.set_shader_parameter("grade", grade)
		m.set_shader_parameter("grade_add", add)
	shown.emit(k)
