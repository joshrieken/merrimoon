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
	# (Owner, 2026-12-10: "shift darker and darker into night", not a stark change: through dusk and dawn the day art
	# darkens and cools toward the night's colors while it fades into them. Only the running clock uses it.)
	"dusk": {"grade": Vector3(0.45, 0.42, 0.62), "add": Vector3(0.0, 0.0, 0.04), "sun": 30.0},
}

## A day running past on a clock (owner, 2026-12-10: trying a real-time day; Shift+F12 in the debug overlay): the
## hour, 0 to 24, or -1 when off. While it runs, the clock sets everything below, blending all the time: dawn
## fading night into day, the lights easing morning to noon to afternoon to evening, the sun sliding down, dusk
## fading day into night. Nothing is saved.
var clock := -1.0
## How many real seconds the whole day takes while it runs: a minute (Shift+F12), or at the pace a real day might
## have in the game (Ctrl+F12, owner 2026-12-10: "in real time like it would be in the final game"): 18 minutes, 45
## seconds a game hour (a first guess, near Stardew's pace; not decided).
const CLOCK_DAY := 60.0
const CLOCK_REAL := 18.0 * 60.0
var _clock_day := CLOCK_DAY
## It starts in the morning, runs through the night and stops when morning comes round again (owner, 2026-12-10),
## easing in at 6:30 over CLOCK_EASE seconds from whatever was showing (never a snap): the light blends, and the sun
## or moon that was up fades where it is rather than sliding (owner, 2026-12-10: sliding it down to the morning's
## place read as the sun dipping and coming back up). 6:30 is just before sunrise, so the sun then rises from behind
## the hills.
const CLOCK_START := 6.5
const CLOCK_EASE := 3.0
## Hours run so far, and what showed when it started (day amount, the sun or moon's drop).
var _ran := 0.0
var _start_k := 0.0
var _start_body := 0.0
## How much of the eased-in start is done (0 to 1).
var _clock_in := 1.0
var _start_grade := Vector3.ONE
var _start_add := Vector3.ZERO
## How much is day (`k`) through the day: hour, amount; dawn and dusk are the slopes.
const DAYLIGHT: Array[Vector2] = [
	Vector2(0, 0), Vector2(4.5, 0), Vector2(7.5, 1), Vector2(18.5, 1), Vector2(21.5, 0), Vector2(24, 0)
]
## The day's light through the day: hour, LIGHTS key (night hides it, so it only matters from dawn to dusk).
const LIGHT_HOURS: Array = [
	[0.0, "dusk"],
	[4.5, "dusk"],
	[7.0, "morning"],
	[8.0, "morning"],
	[12.0, "noon"],
	[14.0, "noon"],
	[16.0, "afternoon"],
	[18.0, "evening"],
	[20.5, "dusk"],
	[24.0, "dusk"],
]

## Where the sun or moon is on the clock (owner, 2026-12-10: "doesn't the sun need to disappear before night
## comes?"): hour, pixels below its place. It sets behind the hills before dusk, the sky darkens with neither up,
## the moon rises after; it sets before dawn and the sun comes up once it's light. (Down 75 is out of sight.)
const BODY_PATH: Array[Vector2] = [
	Vector2(0, 0),
	Vector2(3, 0),
	Vector2(5, 75),
	Vector2(6.5, 75),
	Vector2(9, 26),
	Vector2(12, 0),
	Vector2(14, 0),
	Vector2(16, 12),
	Vector2(17, 30),
	Vector2(19, 75),
	Vector2(21, 75),
	Vector2(23, 0),
	Vector2(24, 0),
]
## How far below its place the sun or moon is now, on the clock.
var body := 0.0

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
	if clock >= 0.0:
		_run_clock(delta)
		return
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


## Starts or stops the day running past, from an hour that matches what's shown (5 pm by day, 10 pm by night: no
## jump, and dusk or dawn comes soon); stopped, it settles back on what the slot says.
func run_clock(on: bool, secs := CLOCK_DAY) -> void:
	if on:
		_clock_day = secs
		_start_k = k
		_start_body = roundf(sun * k)
		_start_grade = grade
		_start_add = add
		_ran = 0.0
		_clock_in = 0.0
		clock = CLOCK_START
		if lapsing:
			lapsing = false
			Engine.time_scale = 1.0
		return
	clock = -1.0
	_from = {"grade": grade, "add": add, "sun": sun}
	light = wants_light()
	_lk = 0.0
	day = k >= 0.5
	refresh()


func _run_clock(delta: float) -> void:
	# (Held at the start while it eases in, so the sun comes up from behind the hills after; held once it's morning
	# again.)
	_clock_in = minf(1.0, _clock_in + delta / CLOCK_EASE)
	var step := 0.0 if _clock_in < 1.0 else minf(delta * 24.0 / _clock_day, 24.0 - _ran)
	_ran += step
	clock = fmod(clock + step, 24.0)
	var v := _between(DAYLIGHT, clock)
	var ease := smoothstep(0.0, 1.0, _clock_in)
	# The light: between the two LIGHTS around this hour, eased.
	for i in range(1, LIGHT_HOURS.size()):
		var b: Array = LIGHT_HOURS[i]
		if clock <= float(b[0]):
			var a: Array = LIGHT_HOURS[i - 1]
			var e := smoothstep(float(a[0]), float(b[0]), clock)
			var la: Dictionary = LIGHTS[a[1]]
			var lb: Dictionary = LIGHTS[b[1]]
			grade = (la["grade"] as Vector3).lerp(lb["grade"], e)
			add = (la["add"] as Vector3).lerp(lb["add"], e)
			sun = lerpf(float(la["sun"]), float(lb["sun"]), e)
			light = String(b[1]) if e > 0.5 else String(a[1])
			# (Dusk is only a shade of the evening: what goes by the time of day still sees evening.)
			if light == "dusk":
				light = "evening"
			break
	body = _start_body if _clock_in < 1.0 else _between(BODY_PATH, clock)
	v = lerpf(_start_k, v, ease)
	grade = _start_grade.lerp(grade, ease)
	add = _start_add.lerp(add, ease)
	var was := day
	day = v >= 0.5
	if day != was:
		turning.emit(day)
		turned.emit(day)
	_push(v)


## How far below its place the sun or moon sits: by the clock while it runs (gliding, not rounded: it moves slowly),
## else the day's light lowering the sun (whole pixels, as before).
func body_y() -> float:
	return body if clock >= 0.0 else roundf(sun * k)


## How much of the sun or moon is above the hills (its light on the water goes with it).
func body_shown() -> float:
	return 1.0 - smoothstep(25.0, 70.0, body) if clock >= 0.0 else 1.0


## The sun or moon's own fade: out where it is while the clock eases in, then whole.
func body_alpha() -> float:
	return 1.0 - smoothstep(0.0, 1.0, _clock_in) if clock >= 0.0 and _clock_in < 1.0 else 1.0


## A curve's value at `x`: eased between the points around it.
static func _between(points: Array[Vector2], x: float) -> float:
	for i in range(1, points.size()):
		if x <= points[i].x:
			var a := points[i - 1]
			var b := points[i]
			return lerpf(a.y, b.y, smoothstep(a.x, b.x, x))
	return points[-1].y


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
	_push(v)


## What's shown: `v` of day, in the light now, on every material following.
func _push(v: float) -> void:
	k = v
	_materials = _materials.filter(func(w: WeakRef) -> bool: return w.get_ref() != null)
	for w: WeakRef in _materials:
		var m := w.get_ref() as ShaderMaterial
		m.set_shader_parameter("day", k)
		m.set_shader_parameter("grade", grade)
		m.set_shader_parameter("grade_add", add)
	shown.emit(k)
