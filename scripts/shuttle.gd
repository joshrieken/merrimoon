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
		# (Owner, 2026-12-08: up at its own speed, a pause at the top of the climb, then it turns and goes; owner,
		# 2026-12-10: over to the ark much more slowly, 2.8 s rather than 0.8.)
		"fly": 5.2,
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
## The leave's three parts as shares of its flight: the climb (1.7 s), the pause at the top (0.75 s), then over to
## the ark (2.75 s).
const CLIMB_END := 0.327
const HOVER_END := 0.471

## Shut up and waiting on the pier through Odile's first call (owner, 2026-12-09): its leave stopped just before it
## lifts, bobbing gently; `go()` carries on.
var held := false
## Counts flights (and stops): a timer from an earlier one does nothing (`_later`).
var _gen := 0
var _held_t := 0.0
var _going := false
## The leave's path from the top of its climb to the bay, as distance gone at each of 129 even steps (`_along`).
var _way: Array[float] = []
## Its engine, heard through every flight (owner, 2026-12-09): one loop, louder the nearer the ship is (the bigger
## it's drawn), so it comes up as it flies in, ticks over quietly on the pier and dies away as it goes back up.
var _idle: AudioStreamPlayer
const IDLE := preload("res://audio/sfx/shuttleIdle.ogg")
## The engine's loudness on the pier, at full size.
const ENGINE_DB := -22.0
## The middle of its body (the body art's, in its own space): what sits on the bay's middle as it drops out.
const BODY_MID := Vector2(40.5, 22.5)
## The thrusters (owner, 2026-12-09). The back one (its own layer, `flame`) runs full while it flies and idles dull
## once it has settled, back to full as it lifts off; the two small landing thrusters under the belly (art columns
## 40 and 65, spaced further apart on 2026-12-10; their mouths on row 76) push down as it nears the water, hardest
## coming down and lifting off, and ripple the water under it.
const NOZZLES := [Vector2(40.5, 76), Vector2(65.5, 76)]
const ART_AT := Vector2(-9, -19)
## How dull the back thruster idles.
const IDLE_FLAME := 0.3
## The water under where it parks (lake y): where the landing thrusters' rings spread.
const WASH_Y := 127.0
## Its skids' bottom below its place (art row 80).
const SKIDS := 61.0
var _flame: Sprite2D
var _flame_k := 1.0
var _jets := Node2D.new()
var _jet_k := 0.0
var _jet_core := Color.WHITE
var _jet_glow := Color.WHITE
var _vel := Vector2.ZERO
var _was := Vector2.INF
var wash := Node2D.new()
var _rings: Array = []
var _ring_wait := 0.0
var _doors_shut := false
var _spray: Array = []
var _jet_at: Array = []
var trail := Node2D.new()
var _ship := Node2D.new()
## Every part's look: softened and hazed while it's back by the ark, as the ark is (shaders/far.gdshader; owner,
## 2026-12-10), crisp as it comes in.
var _far := ShaderMaterial.new()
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
	_far.shader = preload("res://shaders/far.gdshader")
	_ship.position = MID
	add_child(_ship)
	_beam = _layer("beam", _ship, -MID)
	# A faint glow round it (the prototype's drop-shadow(0 0 2px var(--ark-glow))): a one-pixel outline.
	for step: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		var halo := _layer("body", _ship, -MID + step)
		halo.modulate = Color(Palette.HALO, 0.22)
	_flame = _layer("flame", _ship, -MID)
	_layer("body", _ship, -MID)
	_jet_colors()
	_jets.draw.connect(_draw_jets)
	_ship.add_child(_jets)
	wash.draw.connect(_draw_wash)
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
	main.add_child(wash)
	main.move_child(wash, main.get_children().find(self))
	main.add_child(trail)
	main.move_child(trail, main.get_children().find(main._layer["ark"]) + 1)
	tree_exiting.connect(trail.queue_free)
	tree_exiting.connect(wash.queue_free)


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
	_gen += 1
	var was := position if visible and not _flight.is_empty() else Vector2.INF
	# Already shut (the landing's own flight shuts it before it waits): a leave from here doesn't shut it again
	# (owner, 2026-12-09: it closed twice).
	var shut := visible and not _flight.is_empty() and _hatch.modulate.a == 0.0 and _ramp.scale.x < 0.01
	_doors_shut = kind == "leave" and shut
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
		var sounds: Array = [] if _doors_shut else [[0.0, "ramp"], [0.3, "hatch"]]
		for c: Array in sounds + ([] if held else [[0.5, "shuttleOut"]]):
			_later(c[0], Sfx.play.bind(c[1]))
		if not held:
			_later(float(_flight["delay"]), lifted.emit)
			_dock_cues(float(_flight["delay"]) + _fly_len)
	# The ark's bay doors (Bay): open as it drops out and shut behind it; open as it comes back and shut once it's
	# in (owner, 2026-12-08). A leave that waits on the pier opens them only once it lifts (owner, 2026-12-09: they
	# opened and shut over the shuttle still parked by the angler).
	if _main != null:
		var bay := Bay.of(_main)
		var end := float(_flight["delay"]) + _fly_len
		match kind:
			"land":
				bay.pulse(0.0, 1.2)
			"pick":
				bay.pulse(0.0, 1.2)
				_later(maxf(0.0, end - 1.0), bay.pulse.bind(0.0, 0.8))
			"leave":
				if not held:
					bay.pulse(maxf(0.0, end - 0.9), 0.8)


## The keyframe time `u` of the way (0..1, by distance) from the top of the climb to the bay. The distance counts
## shrinking as well as moving, so it keeps going as it heads off into the distance.
func _along(place: String, u: float) -> float:
	if _way.is_empty():
		var at := func(f: float) -> Vector3:
			return Vector3(
				Keyframes.value(place, "x", f), Keyframes.value(place, "y", f), Keyframes.value(place, "sx", f) * 80.0
			)
		var sum := 0.0
		var last: Vector3 = at.call(APEX)
		_way.append(0.0)
		for i in range(1, 129):
			var now: Vector3 = at.call(APEX + (1.0 - APEX) * i / 128.0)
			sum += now.distance_to(last)
			last = now
			_way.append(sum)
	var want := u * _way[-1]
	var i := _way.bsearch(want)
	if i <= 0:
		return APEX
	if i >= _way.size():
		return 1.0
	var k := (want - _way[i - 1]) / maxf(_way[i] - _way[i - 1], 0.0001)
	return APEX + (1.0 - APEX) * (i - 1 + k) / 128.0


## The ark's docking warning and the dock as it gets home in `secs` (owner, 2026-12-10: in step with the slower
## run over to the ark, on every leave, held or not).
func _dock_cues(secs: float) -> void:
	if _main == null:
		return
	_later(maxf(0.0, secs - 1.55), Sfx.play.bind("dockWarn"))
	_later(secs, Sfx.play.bind("dock"))


## `f` in `secs`, unless this flight has been replaced or stopped by then (a skip).
func _later(secs: float, f: Callable) -> void:
	var gen := _gen
	get_tree().create_timer(secs).timeout.connect(
		func() -> void:
			if gen == _gen:
				f.call()
	)


func _notification(what: int) -> void:
	# A trail never placed in a scene goes with the ship.
	if what == NOTIFICATION_PREDELETE and is_instance_valid(trail) and not trail.is_inside_tree():
		trail.free()
	if what == NOTIFICATION_PREDELETE and is_instance_valid(wash) and not wash.is_inside_tree():
		wash.free()


## Gone at once, its trail with it (a skip).
func stop() -> void:
	_gen += 1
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
	s.material = _far
	parent.add_child(s)
	return s


func _process(delta: float) -> void:
	for s: Dictionary in _specks:
		s["life"] += delta
	_specks = _specks.filter(func(s: Dictionary) -> bool: return s["life"] < s["max"])
	trail.queue_redraw()
	for r: Dictionary in _rings:
		r["life"] += delta
	_rings = _rings.filter(func(r: Dictionary) -> bool: return r["life"] < RING_LIFE)
	for sp: Dictionary in _spray:
		sp["life"] += delta
		sp["v"].y += 60.0 * delta
		sp["p"] += sp["v"] * delta
	_spray = _spray.filter(func(sp: Dictionary) -> bool: return sp["life"] < 0.6 and sp["p"].y <= WASH_Y + 0.5)
	_jet_at.clear()
	wash.queue_redraw()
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
			if _main != null:
				Bay.of(_main).pulse(maxf(0.0, _fly_len - 0.9), 0.8)
				_dock_cues(_fly_len)
	else:
		_t += delta
	_pose()
	_thrusters(delta)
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
		if f < CLIMB_END:
			f = APEX * f / CLIMB_END
		elif f < HOVER_END:
			hover = sin((f - CLIMB_END) / (HOVER_END - CLIMB_END) * TAU) * 1.0
			f = APEX
		else:
			# Eased away and in, at an even pace along its path (the keyframes crowd nearly all the way over into a
			# sliver of time): it gathers speed off the hover and slows as it nears the bay.
			var k := (f - HOVER_END) / (1.0 - HOVER_END)
			f = _along(String(_flight["place"]), smoothstep(0.0, 1.0, k))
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
		ArkLook.sit_back(_far, _main, by_ark)
		var ark: Sprite2D = _main._layer["ark"]
		position += (Vector2(Bay.AT.x - 88.0 - BODY_MID.x * scale.x, 0) + ark.position + ark.offset) * by_ark
	modulate.a = Keyframes.value(place, "opacity", f)
	var flip := Keyframes.value(pitch, "sx", f)
	var rot := Keyframes.value(pitch, "rot", f)
	_ship.scale = Vector2(flip, 1)
	# CSS's scaleX(-1) rotate(r) is Godot's rotation -r after the flip.
	_ship.rotation_degrees = -rot if flip < 0.0 else rot
	var doors: Array = _flight["doors"]
	var k := func(i: int) -> float: return 1.0 if _doors_shut else clampf(_t / (float(doors[i][1]) * _door_k), 0.0, 1.0)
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


## The jets' colors from its own flame (each look's flame is its own color): the brightest pixel the core, a
## see-through one the glow.
func _jet_colors() -> void:
	var img := _flame.texture.get_image()
	if img.is_compressed():
		img.decompress()
	var best := -1.0
	for y in img.get_height():
		for x in 20:
			var c := img.get_pixel(x, y)
			if c.a > 0.99 and c.get_luminance() > best:
				best = c.get_luminance()
				_jet_core = c
			elif c.a > 0.1 and c.a < 0.6:
				_jet_glow = Color(c, 1.0)


## How long a ring on the water lasts, and how wide it gets.
const RING_LIFE := 1.2
const RING_W := 16.0


func _thrusters(delta: float) -> void:
	if _was != Vector2.INF and delta > 0.0:
		_vel = _vel.lerp((position - _was) / delta, minf(1.0, delta * 8.0))
	_was = position
	var near := smoothstep(0.8, 1.0, scale.x)
	# Settled (parked, or hovering on the pier with only its bob): the back thruster eases down; moving, straight up.
	var settled := held or (near > 0.99 and _vel.length() < 5.0)
	var want := IDLE_FLAME if settled else 1.0
	_flame_k = move_toward(_flame_k, want, delta * (0.6 if want < _flame_k else 3.0))
	_flame.modulate.a = _flame_k
	# The landing thrusters: on near the water, a steady hover push, more the faster it's going up or down.
	var height := WASH_Y - (position.y + SKIDS * scale.y)
	var low := clampf(1.0 - (height - 6.0) / 24.0, 0.0, 1.0)
	_jet_k = near * low * clampf(0.35 + absf(_vel.y) / 14.0, 0.0, 1.0)
	_jets.queue_redraw()
	# The downwash on the water (owner, 2026-12-09: vigorous, as it would be): rings off both jets several a second,
	# spray thrown out sideways where they hit, the water churning under each.
	_ring_wait -= delta
	if _jet_k > 0.12 and _ring_wait <= 0.0:
		_ring_wait = 0.22 / _jet_k
		for n: Vector2 in NOZZLES:
			_wash_at(transform * (_ship.transform * (n + ART_AT - MID)))
	if _jet_k > 0.12:
		for n: Vector2 in NOZZLES:
			_jet_at.append((transform * (_ship.transform * (n + ART_AT - MID))).x)


## A ring and spray off the water where a jet hits it.
func _wash_at(at: Vector2) -> void:
	_rings.append({"p": Vector2(at.x + randf_range(-1.5, 1.5), WASH_Y), "life": 0.0, "k": _jet_k})
	for i in int(1 + 3 * _jet_k):
		var side := -1.0 if randf() < 0.5 else 1.0
		_spray.append(
			{
				"p": Vector2(at.x + side * randf_range(1, 3), WASH_Y),
				"v": Vector2(side * randf_range(10, 28) * (0.5 + _jet_k), -randf_range(8, 22) * _jet_k),
				"life": 0.0
			}
		)


## The landing jets: short stepped columns under the nozzles, flickering, longer the harder they push.
func _draw_jets() -> void:
	if _jet_k <= 0.02:
		return
	for nozzle: Vector2 in NOZZLES:
		var n: Vector2 = nozzle + ART_AT - MID
		# (Both in step: owner, 2026-12-09.)
		var flick := 0.75 + 0.25 * sin(_held_t * 31.0 + _t * 27.0)
		var length := roundf((2.0 + 5.0 * _jet_k) * flick)
		_jets.draw_rect(Rect2(n.x - 1.5, n.y, 3, length), Color(_jet_glow, minf(1.0, 0.5 + _jet_k)))
		_jets.draw_rect(Rect2(n.x - 0.5, n.y, 1, maxf(1.0, length - 1.0)), Color(_jet_core, minf(1.0, 0.6 + _jet_k)))


## The rings the landing jets push across the water: flat, widening and fading; the spray; the churn under each jet.
func _draw_wash() -> void:
	for x: float in _jet_at:
		for i in 4:
			var w := randf_range(1.0, 3.0)
			var dx := randf_range(-4.0, 4.0)
			wash.draw_rect(Rect2(x + dx - w / 2.0, WASH_Y - float(i % 2), w, 1), Color(Palette.INK, 0.5 + 0.5 * _jet_k))
	for sp: Dictionary in _spray:
		var a: float = 1.0 - sp["life"] / 0.6
		wash.draw_rect(Rect2(sp["p"], Vector2.ONE), Color(Palette.INK, a))
	for r: Dictionary in _rings:
		var u: float = r["life"] / RING_LIFE
		var w := 2.0 + RING_W * u
		var a: float = (1.0 - u) * minf(1.0, 0.45 + float(r["k"]))
		var p: Vector2 = r["p"]
		wash.draw_rect(Rect2(p.x - w, p.y, w * 0.6, 1), Color(Palette.INK, a))
		wash.draw_rect(Rect2(p.x + w * 0.4, p.y, w * 0.6, 1), Color(Palette.INK, a))
		wash.draw_rect(Rect2(p.x - w * 0.5, p.y - 1, w, 1), Color(Palette.INK, a * 0.5))
