extends Node
## Day or night and the day's light (docs/PORT.md), drawn from the hour (owner, 2026-12-10: the time runs in real time,
## Days' clock; before, the day's slots chose a light). An autoload. Everything blends all the time: dawn fades night
## into day, the lights ease morning to noon to afternoon to evening, the sun sinks behind the hills before dusk and
## the moon rises after, dusk fades day into night. A jump in the time (a new morning, a debug key) eases over
## EASE_SECS from what showed (`ease_in`): the light blends, and the sun or moon fades where it is and back in at its
## new place, never sliding (it read as the sun dipping and coming back up). Settings.time_of_day (a debug key, F12)
## holds an hour instead.
##
## `k` is what's shown: 0 night, 1 day. Each material that `follow`s it gets it as its shader parameter `day`
## (shaders/day_night.gdshader), paused or not. (A global shader parameter never reached the shaders on the
## Compatibility renderer.) The opening comes down into whichever it is (owner, 2026-12-08), the clock held till
## it lands (`locked`).

signal turning(to_day: bool)
signal turned(day: bool)
## Each frame `k` moves (for whatever draws its colors itself).
signal shown(k: float)

## The hours the debug key holds.
const HELD_HOURS := {"morning": 8.0, "day": 12.0, "afternoon": 15.5, "evening": 17.5, "night": 23.0}
const EASE_SECS := 3.0
## The light of the day's times (owner, 2026-12-08: morning, noon, evening, night; afternoon added 2026-12-09):
## the day art graded (each color times `grade`, plus `add`).
## Morning soft and pink, afternoon a little warmer, evening golden and low behind the mountains; noon as drawn.
const LIGHTS := {
	"morning": {"grade": Vector3(1.0, 0.9, 0.93), "add": Vector3(0.1, 0.04, 0.07)},
	"noon": {"grade": Vector3(1.0, 1.0, 1.0), "add": Vector3(0.0, 0.0, 0.0)},
	# (Owner, 2026-12-09: the day's slots have an afternoon: a little warmer, the sun starting down.)
	"afternoon": {"grade": Vector3(1.0, 0.95, 0.88), "add": Vector3(0.06, 0.025, 0.0)},
	"evening": {"grade": Vector3(1.0, 0.8, 0.72), "add": Vector3(0.13, 0.05, 0.0)},
	# (Owner, 2026-12-10: "shift darker and darker into night", not a stark change: through dusk and dawn the day art
	# darkens and cools toward the night's colors while it fades into them.)
	"dusk": {"grade": Vector3(0.45, 0.42, 0.62), "add": Vector3(0.0, 0.0, 0.04)},
}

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
## How far below its place the sun or moon is now.
var body := 0.0

var day := false
var k := 0.0
## The day's light now (LIGHTS' keys; dusk counts as evening), and its grade.
var light := "noon"
var grade := Vector3.ONE
var add := Vector3.ZERO
## Whether now is a good moment for a change that waits for one (the weather; main sets it).
var calm: Callable = func() -> bool: return true
## Set while the opening comes down from space (owner, 2026-12-08): the clock holds until the view has landed.
var locked := false
var _materials: Array[WeakRef] = []
## How far an ease (`ease_in`) has gone (1: none going), and what showed when it began.
var _ease := 1.0
var _start_k := 0.0
var _start_body := 0.0
var _start_grade := Vector3.ONE
var _start_add := Vector3.ZERO
var _held := "auto"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_held = Settings.time_of_day
	_draw_hour(hour(), true)


## The hour shown: one the debug key holds, else Days' clock (0 to 24).
func hour() -> float:
	var held: float = HELD_HOURS.get(Settings.time_of_day, -1.0)
	return held if held >= 0.0 else fmod(Days.hour(), 24.0)


## A jump in the time is coming: ease over to it from what's shown now.
func ease_in() -> void:
	_start_k = k
	_start_body = body
	_start_grade = grade
	_start_add = add
	_ease = 0.0 if not Settings.scripted else 1.0


func _process(delta: float) -> void:
	if Settings.time_of_day != _held:
		_held = Settings.time_of_day
		ease_in()
	if _ease < 1.0:
		_ease = minf(1.0, _ease + delta / Engine.time_scale / EASE_SECS)
	_draw_hour(hour(), false)


func _draw_hour(h: float, first: bool) -> void:
	var v := _between(DAYLIGHT, h)
	# The light: between the two LIGHTS around this hour, eased.
	for i in range(1, LIGHT_HOURS.size()):
		var b: Array = LIGHT_HOURS[i]
		if h <= float(b[0]):
			var a: Array = LIGHT_HOURS[i - 1]
			var e := smoothstep(float(a[0]), float(b[0]), h)
			var la: Dictionary = LIGHTS[a[1]]
			var lb: Dictionary = LIGHTS[b[1]]
			grade = (la["grade"] as Vector3).lerp(lb["grade"], e)
			add = (la["add"] as Vector3).lerp(lb["add"], e)
			light = String(b[1]) if e > 0.5 else String(a[1])
			# (Dusk is only a shade of the evening: what goes by the time of day still sees evening.)
			if light == "dusk":
				light = "evening"
			break
	body = _between(BODY_PATH, h)
	if _ease < 1.0:
		var e := smoothstep(0.0, 1.0, _ease)
		v = lerpf(_start_k, v, e)
		grade = _start_grade.lerp(grade, e)
		add = _start_add.lerp(add, e)
		# (The sun or moon where it was for the first half, fading out; at its new place for the second.)
		if _ease < 0.5:
			body = _start_body
	var was := day
	day = v >= 0.5
	if day != was and not first:
		turning.emit(day)
		turned.emit(day)
	_push(v)


## How far below its place the sun or moon sits (gliding, not rounded: it moves slowly).
func body_y() -> float:
	return body


## How much of the sun or moon is above the hills (its light on the water goes with it).
func body_shown() -> float:
	return 1.0 - smoothstep(25.0, 70.0, body)


## The sun or moon's own fade while the time eases over: out where it was, then in at its new place.
func body_alpha() -> float:
	return 1.0 if _ease >= 1.0 else absf(1.0 - 2.0 * smoothstep(0.0, 1.0, _ease))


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
