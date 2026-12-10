class_name Shuttle
extends Node2D
## The ark's shuttle (art/opening/shuttle_*.png) flying one of the prototype's flights on its own clock: the
## opening's landing ("land"; the drop-off plays it quick), picking the angler up to go to another spot ("pick"),
## flying back up after a drop-off ("leave"). Its trail of specks (hooks.js shuttleTrail) is drawn by `trail`,
## placed above the ark's layer as the prototype's .shuttle-trail; the ship itself goes just behind the pier.

signal flown
## Off the pier: a leaving flight's lift-off (after a wait on the pier, once `go()` has it level).
signal lifted

const MID := Vector2(41.5, 27.5)
const FLAME := Vector2(-5, 30)
const RAMP_PIVOT := Vector2(26, 54)
## Each flight's keyframes (style.css): the place and the pitch over `fly` seconds after `delay`; the beam, the
## hatch and the ramp over their own lengths from the start.
const FLIGHTS := {
	"land":
	{
		"place": "shuttle-fly",
		"pitch": "shuttle-pitch",
		"fly": 11.0,
		"delay": 0.0,
		"doors": [["shuttle-beam", 9.0], ["shuttle-hatch", 9.0], ["shuttle-ramp", 9.0]]
	},
	"pick":
	{
		"place": "shuttle-pick",
		"pitch": "shuttle-pick-pitch",
		"fly": 7.2,
		"delay": 0.0,
		"doors": [["pick-beam", 6.0], ["pick-hatch", 6.0], ["pick-ramp", 6.0]]
	},
	"leave":
	{
		"place": "shuttle-leave",
		"pitch": "shuttle-leave-pitch",
		# (Owner, 2026-12-08: up at its own speed, a pause at the top of the climb, then it turns and goes.)
		"fly": 3.2,
		"delay": 0.45,
		"stall": true,
		"doors": [["leave-beam", 0.9], ["leave-hatch", 0.45], ["leave-ramp", 0.35]]
	},
}
## The drop-off's quick landing (style.css .landing.quick): the flight in 7.35 s, the doors at 70% of their times.
const QUICK_FLY := 8.4
## Where the leaving flight tops its climb (shuttle-leave at 0.6723: x 178, y 10), before it turns.
const APEX := 0.6723
const QUICK_DOORS := 0.7

## Shut up and waiting on the pier through Odile's first call (owner, 2026-12-09): its leave stopped just before it
## lifts, bobbing gently; `go()` carries on.
var held := false
var _held_t := 0.0
var _going := false
## Its engine, heard through every flight (owner, 2026-12-09): one loop, louder the nearer the ship is (the bigger
## it's drawn), so it comes up as it flies in, ticks over quietly on the pier and dies away as it goes back up.
var _idle: AudioStreamPlayer
const IDLE := preload("res://audio/sfx/shuttleIdle.ogg")
## The engine's loudness on the pier, at full size.
const ENGINE_DB := -22.0
## The middle of its body (the body art's, in its own space): what sits on the bay's middle as it drops out.
const BODY_MID := Vector2(40.5, 22.5)
var trail := Node2D.new()
var _ship := Node2D.new()
var _beam: Sprite2D
var _hatch: Sprite2D
var _door_l: Sprite2D
var _door_r: Sprite2D
## How far each half slides to clear the doorway.
const DOOR_SLIDE := 11.0
var _ramp := Node2D.new()
var _main: Node2D
var _flight := {}
var _t := 0.0
var _fly_len := 1.0
var _door_k := 1.0
var _specks: Array = []
var _last := Vector2.INF
## Where the last flight left it, off this flight's first frame: eased away over CARRY seconds so a new flight
## starts from there, no jump (a drop-off's leave from wherever the parked bob had it).
var _carry := Vector2.ZERO
const CARRY := 0.6


func _init() -> void:
	visible = false
	trail.draw.connect(_draw_trail)
	_ship.position = MID
	add_child(_ship)
	_beam = _layer("beam", _ship, -MID)
	# A faint glow round it (the prototype's drop-shadow(0 0 2px var(--ark-glow))): a one-pixel outline.
	for step: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		var halo := _layer("body", _ship, -MID + step)
		halo.modulate = Color(Palette.HALO, 0.22)
	_layer("body", _ship, -MID)
	_hatch = _layer("hatch", _ship, -MID)
	# The door in two halves that part from the middle and slide out along the hull, like a bus's (owner,
	# 2026-12-08), and close the same way; the lit inside shows between them.
	_door_l = _layer("door_l", _ship, -MID)
	_door_r = _layer("door_r", _ship, -MID)
	_ramp.position = RAMP_PIVOT - MID
	_ship.add_child(_ramp)
	_layer("ramp", _ramp, -RAMP_PIVOT)


## Into the lake scene: the ship just behind the pier, its trail above the ark.
func place_in(main: Node2D) -> void:
	_main = main
	main.add_child(self)
	main.move_child(self, main.get_children().find(main._layer["pier"]))
	main.add_child(trail)
	main.move_child(trail, main.get_children().find(main._layer["ark"]) + 1)
	tree_exiting.connect(trail.queue_free)


## Ramp in, doors shut, and it waits there (`held`) until `go()`, its engine ticking over (owner, 2026-12-09: a
## sound while it sits there; audio/sfx/shuttleIdle.ogg, tools/port/idle_sound.py).
func shut_and_wait() -> void:
	held = true
	_held_t = 0.0
	fly("leave")
	_engine_on()


func _engine_on() -> void:
	if _idle == null:
		_idle = AudioStreamPlayer.new()
		_idle.stream = IDLE
		_idle.bus = "Sfx"
		add_child(_idle)
	if not _idle.playing:
		_idle.volume_db = -60.0
		_idle.play()


## How loud the engine is for where the ship is: by its size (near is big), squared so far off is faint.
func _engine_db() -> float:
	var near := clampf(scale.x, 0.0, 1.0) * modulate.a
	return ENGINE_DB + linear_to_db(maxf(near * near, 0.001))


## Off it goes from waiting, once its bob comes back level (so the lift-off starts without a jump).
func go() -> void:
	_going = true


func fly(kind: String, quick := false) -> void:
	var was := position if visible and not _flight.is_empty() else Vector2.INF
	_flight = FLIGHTS[kind]
	_t = 0.0
	_carry = Vector2.ZERO
	_fly_len = QUICK_FLY if quick else float(_flight["fly"])
	_door_k = QUICK_DOORS if quick else 1.0
	_last = Vector2.INF
	visible = true
	_engine_on()
	_pose()
	# (Only a small step, as a bob leaves it: a skip mid-flight still puts it straight on its new path.)
	if was != Vector2.INF and was.distance_to(position) < 4.0:
		_carry = was - position
		_pose()
	# Leaving: the ramp drawn in, the doors shutting, the lift-off (owner, 2026-12-08: heard, skipped or not).
	if kind == "leave":
		for c: Array in [[0.0, "ramp"], [0.3, "hatch"]] + ([] if held else [[0.5, "shuttleOut"]]):
			get_tree().create_timer(c[0]).timeout.connect(Sfx.play.bind(c[1]))
		if not held:
			get_tree().create_timer(float(_flight["delay"])).timeout.connect(lifted.emit)
	# The ark's bay doors (Bay): open as it drops out and shut behind it; open as it comes back and shut once it's
	# in (owner, 2026-12-08).
	if _main != null:
		var bay := Bay.of(_main)
		var end := float(_flight["delay"]) + _fly_len
		match kind:
			"land":
				bay.pulse(0.0, 1.2)
			"pick":
				bay.pulse(0.0, 1.2)
				get_tree().create_timer(maxf(0.0, end - 1.0)).timeout.connect(bay.pulse.bind(0.0, 0.8))
			"leave":
				bay.pulse(maxf(0.0, end - 0.9), 0.8)


func _notification(what: int) -> void:
	# A trail never placed in a scene goes with the ship.
	if what == NOTIFICATION_PREDELETE and is_instance_valid(trail) and not trail.is_inside_tree():
		trail.free()


## Gone at once, its trail with it (a skip).
func stop() -> void:
	_flight = {}
	visible = false
	_specks.clear()
	trail.queue_redraw()
	if _idle != null:
		_idle.stop()


func _layer(name: String, parent: Node2D, at: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	# The look flown (Save's shuttle), where it has its own art for this part; else the shuttle's own.
	var look: String = Save.data.get("shuttle", "patchwork")
	var own := "res://art/opening/shuttle_%s_%s.png" % [name, look]
	s.texture = load(own if ResourceLoader.exists(own) else "res://art/opening/shuttle_%s.png" % name)
	s.centered = false
	s.offset = Vector2(-9, -19)
	s.position = at
	parent.add_child(s)
	return s


func _process(delta: float) -> void:
	for s: Dictionary in _specks:
		s["life"] += delta
	_specks = _specks.filter(func(s: Dictionary) -> bool: return s["life"] < s["max"])
	trail.queue_redraw()
	if _flight.is_empty():
		return
	if held:
		_held_t += delta
		_t = minf(_t + delta, float(_flight["delay"]) * 0.999)
		if _going and _t >= float(_flight["delay"]) * 0.99 and absf(sin(_held_t * 1.6)) < 0.08:
			held = false
			_going = false
			_t = float(_flight["delay"])
			Sfx.play("shuttleOut")
			lifted.emit()
	else:
		_t += delta
	_pose()
	if _idle != null and _idle.playing:
		_idle.volume_db = move_toward(_idle.volume_db, _engine_db(), delta * 40.0)
	if _t >= float(_flight["delay"]) + _fly_len:
		_flight = {}
		visible = false
		if _idle != null:
			_idle.stop()
		flown.emit()


func _pose() -> void:
	# Keyframes fill both ways (CSS `both`): before the delay the first frame holds.
	var f := clampf((_t - float(_flight["delay"])) / _fly_len, 0.0, 1.0)
	var hover := 0.0
	if _flight.get("stall", false):
		# The climb at its own speed up to the top (APEX of the keyframes, just before it turns), a pause there
		# with a small bob, then the turn and away to the ship.
		if f < 0.53:
			f = APEX * f / 0.53
		elif f < 0.75:
			hover = sin((f - 0.53) / 0.22 * TAU) * 1.0
			f = APEX
		else:
			f = APEX + (1.0 - APEX) * (f - 0.75) / 0.25
	# Waiting to go (the leave's delay, the doors shutting): it keeps its parked bob rather than freezing (owner,
	# 2026-12-08), back level as the flight starts.
	var delay := float(_flight["delay"])
	if _t < delay:
		hover = -0.7 * sin(PI * _t / delay)
	if held:
		hover = -0.7 * sin(_held_t * 1.6)
	var place: String = _flight["place"]
	var pitch: String = _flight["pitch"]
	position = Vector2(Keyframes.value(place, "x", f), Keyframes.value(place, "y", f) + hover)
	position += _carry * smoothstep(1.0, 0.0, minf(_t / CARRY, 1.0))
	scale = Vector2(Keyframes.value(place, "sx", f), Keyframes.value(place, "sy", f))
	# Small, by the ark: its middle on the bay's middle, riding the ark's bob (owner, 2026-12-09: out of exactly the
	# middle of the opening; it grows from its corner, which put it 1.6 px off), easing off as it nears.
	if _main != null:
		var by_ark := 1.0 - smoothstep(0.04, 0.25, scale.x)
		var ark: Sprite2D = _main._layer["ark"]
		position += (Vector2(Bay.AT.x - 88.0 - BODY_MID.x * scale.x, 0) + ark.position + ark.offset) * by_ark
	modulate.a = Keyframes.value(place, "opacity", f)
	var flip := Keyframes.value(pitch, "sx", f)
	var rot := Keyframes.value(pitch, "rot", f)
	_ship.scale = Vector2(flip, 1)
	# CSS's scaleX(-1) rotate(r) is Godot's rotation -r after the flip.
	_ship.rotation_degrees = -rot if flip < 0.0 else rot
	var doors: Array = _flight["doors"]
	var k := func(i: int) -> float: return clampf(_t / (float(doors[i][1]) * _door_k), 0.0, 1.0)
	_beam.modulate.a = Keyframes.value(doors[0][0], "opacity", k.call(0))
	# (The prototype faded the hatch in and out: that fade now is how far open the doors are.)
	var open := clampf(Keyframes.value(doors[1][0], "opacity", k.call(1)), 0.0, 1.0)
	_hatch.modulate.a = 1.0 if open > 0.0 else 0.0
	_door_l.position = -MID + Vector2(-DOOR_SLIDE * open, 0)
	_door_r.position = -MID + Vector2(DOOR_SLIDE * open, 0)
	_ramp.scale.x = maxf(0.001, Keyframes.value(doors[2][0], "sx", k.call(2)))
	if modulate.a > 0.0:
		_speck()


## Specks at the engine's core along the way it went, about half a speck apart, sized to the flame (10 scene units
## at full size, at least 2.5): filled in between frames when it's flying fast (owner, 2026-12-09: the trail had
## gaps on the zoom back), the ones further back a touch older.
## Where its engine is now (lake coordinates), or Vector2.INF once it's gone (TitleDrop's letters come out there).
func engine() -> Vector2:
	if not visible or _flight.is_empty():
		return Vector2.INF
	return transform * (_ship.transform * (FLAME - MID))


func _speck() -> void:
	var c: Vector2 = transform * (_ship.transform * (FLAME - MID))
	var size := maxf(2.5, 10.0 * absf(scale.x))
	if _last == Vector2.INF:
		_last = c
		_specks.append({"p": c, "life": 0.0, "max": 2.2, "w": size})
		return
	var gap := maxf(1.0, size * 0.5)
	var far := c.distance_to(_last)
	if far < gap:
		return
	var n := mini(int(far / gap), 24)
	for i in range(1, n + 1):
		var k := float(i) / n
		_specks.append({"p": _last.lerp(c, k), "life": (1.0 - k) * 0.03, "max": 2.2, "w": size})
	_last = c


func _draw_trail() -> void:
	# Warm from the engine, cooling to the ark's glow by 30% of the way, fading and shrinking to a quarter
	# (style.css trail-fade, ease-out).
	var warm := Palette.GOLD
	var glow := Palette.HALO
	for s: Dictionary in _specks:
		var k: float = s["life"] / s["max"]
		var e := 1.0 - pow(1.0 - k, 2.0)
		var col := warm.lerp(glow, minf(1.0, e / 0.3))
		col.a = lerpf(0.85, 0.6, e / 0.3) if e < 0.3 else lerpf(0.6, 0.0, (e - 0.3) / 0.7)
		var w: float = s["w"] * (1.0 if e < 0.3 else lerpf(1.0, 0.25, (e - 0.3) / 0.7))
		trail.draw_rect(Rect2(s["p"] - Vector2(w, w) / 2.0, Vector2(w, w)), col)
