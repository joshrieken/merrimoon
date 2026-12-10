class_name SwimTest
extends CanvasLayer
## A test of a new way to fish, without typing (owner, 2026-12-10: "playable with a controller", and with a mouse
## and keyboard just the same). Shift+F9 at home in a debug build, while the F1 overlay shows. Nothing is saved.
##
## A hooked fish runs and rests, and its rests are your chance. It flicks its tail, turns, then runs, away from
## you: let it go, the line following it; holding against it strains the line and scares it. Then it stops, tired:
## lead it in toward the pier, steadily; drag it and it startles into an early run. Each run tires it, more when
## followed cleanly ("Nice!"). Brought in to the pier, it rests at the surface and you lift it in, its star pattern
## lighting up; scared enough, it slips away (owner, 2026-12-10: bring it in rather than lead it along stars, which
## made no sense in the world; quick wins: small fish first, the big ones more often as the levels go up).
##
## Every input drives the same thing: the line's end chases the mouse pointer, or moves with the left stick, WASD
## or the arrow keys, at a speed the reel sets, so none is quicker or more exact. Hook and lift: left click,
## Space, Enter or A. Leave: right click, Esc or B. The pulse shows on the line, plays as a soft beat, and
## rumbles a controller.
##
## Placeholder look: the fish is a shadow and the effects are drawn; the art comes if the idea stays.

## Where the swim happens, in frame pixels (the water in front of the pier).
const WATER := Rect2(96, 122, 214, 54)
## Where a fish is brought in to, by the pier, in frame pixels, and how near it must come.
const HOME := Vector2(108, 146)
const LANDED_AT := 10.0
## Where a lifted fish ends up: in front of the angler, at the hands.
const LIFT_TO := Vector2(92, 104)
## The sizes a fish comes in: how far out it's hooked, how hard it runs, how much each run tires it, its weight.
const SIZES: Array[Dictionary] = [
	{"name": "Small", "dist": 70.0, "run": 0.75, "tire": 0.34, "lb": Vector2(0.4, 1.6)},
	{"name": "Medium", "dist": 120.0, "run": 1.0, "tire": 0.22, "lb": Vector2(2.0, 5.0)},
	{"name": "Big", "dist": 172.0, "run": 1.2, "tire": 0.15, "lb": Vector2(6.0, 12.0)},
]
## How often each size bites at each level (small, medium, big): small first, so the first wins come quickly.
const SIZE_ODDS: Array[Vector3] = [
	Vector3(1, 0, 0), Vector3(0.7, 0.3, 0), Vector3(0.4, 0.5, 0.1), Vector3(0.25, 0.5, 0.25), Vector3(0.15, 0.45, 0.4)
]
## How fast the line's end can move (frame pixels a second) and how quickly it answers.
const LINE_SPEED := 46.0
const LINE_GRIP := 9.0
## The fish: how fast it comes when led, how fast it runs (fresh; it tires to about half), how long it runs and
## rests (fresh, then tired), and the tail flick before a run.
const LED_SPEED := 20.0
const RUN_SPEED := 32.0
const RUN_SECS := Vector2(1.5, 0.8)
const REST_SECS := Vector2(1.4, 2.8)
const WARN_SECS := 0.45
## Dragging a resting fish: how far ahead of it the line can be before it notices, and for how long.
const DRAG := 20.0
const DRAG_SECS := 0.35
## Slack: how far the fish can trail the line before it strains.
const SLACK := 24.0
## How far the lure can get from the fish: it's on the end of the line in the fish's mouth, so it never wanders
## off (owner, 2026-12-10: a pointer far past the fish left the lure out of reach when it ran).
const LEASH := 40.0

## Things floating off the straight way in (owner, 2026-12-10: "things you can navigate to... like treasure chests"):
## steer the lure over one to pick it up. Each: its icon (the game's pixel icons; a chest needs drawing) and words.
const FINDS: Array[Array] = [
	["🍾", "A bottle with a note"],
	["🌟", "A star shard"],
	["🗺", "A scrap of star chart"],
	["🎣", "Someone's lost lure"],
]
## How near the lure (or the fish) must pass to pick one up.
const PICK := 7.0

## The keys that steer the lure, like the stick (owner, 2026-12-10).
const MOVE_KEYS := {
	KEY_W: Vector2.UP,
	KEY_A: Vector2.LEFT,
	KEY_S: Vector2.DOWN,
	KEY_D: Vector2.RIGHT,
	KEY_UP: Vector2.UP,
	KEY_LEFT: Vector2.LEFT,
	KEY_DOWN: Vector2.DOWN,
	KEY_RIGHT: Vector2.RIGHT,
}

var main: Node
## The level, 1 to 5 (owner, 2026-12-10: "easier at first and increase in difficulty"): up one for each fish landed,
## down one after two lost in a row. Level 1: only small fish, it can't get away, doesn't run until
## led a third of the way in, slow runs with a long warning, long rests, and a hard pull mostly forgiven; level 5
## is the constants above (softened 2026-12-10: the step from 4 was stark).
var _level := 1
var _lost_run := 0
## This fish: its size (one of SIZES), weight, how far out it was hooked, how tired it is (0 to 1), and its star
## pattern (spots on its back, shown as it's lifted in).
var _size: Dictionary = SIZES[0]
var _lb := 1.0
var _start_d := 70.0
var _tired := 0.0
var _pattern: Array[Vector2] = []
## The most the line strained this run (a clean follow stays under a quarter; a startled run never counts) and
## the fish landed this visit.
var _run_strain := 0.0
var _landed := 0
## A feeding frenzy, while one runs (F or Y between fish).
var _frenzy: Frenzy = null
## This fish's finds in the water: [position, FINDS index, picked up (seconds since, or -1)].
var _finds: Array = []
var _fx := Node2D.new()
var _phase := "wait"
var _t := 0.0
var _mode := "mouse"
var _stick := Vector2.ZERO
var _end := Vector2.ZERO
var _end_v := Vector2.ZERO
var _fish := Vector2.ZERO
var _fish_v := Vector2.ZERO
var _stress := 0.0
var _strain := 0.0
var _yank := 0.0
var _beat := 0.0
var _flash := 0.0
## The fish's state while hooked: "rest", "warn" (the tail flick) or "run"; how long in it, and for how long.
var _mood := "rest"
var _mood_t := 0.0
var _mood_len := 2.0
var _run_dir := Vector2.ZERO
var _rush := 0.0
## A short word on a mistake ("Too hard", "Too tight"), and when it was said.
var _note := ""
var _note_t := -9.0
## (A run it was startled into by a drag: a short one.)
var _startled := false
## The way the fish faces, eased (`_turn`).
var _face := Vector2.RIGHT
var _ripples: Array = []


func _init(owner_main: Node) -> void:
	main = owner_main
	layer = 3
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	Screen.attach(self)
	var eat := Control.new()
	eat.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(eat)
	Screen.cover(eat)
	add_child(_fx)
	_fx.draw.connect(_draw_fx)
	_reset()
	# (No pointer: the lure is what the mouse moves.)
	Cursors.steering = true
	# (The frame's dock and purse off while it runs: the dock sits over the water and would take clicks.)
	main.hud.visible = false
	var a: Node = main.angler
	await a.sit().finished
	a.ready_rod()


## How far it has been brought in, 0 (where it was hooked) to 1 (at the pier).
func _progress() -> float:
	return clampf(1.0 - (_fish.distance_to(HOME) - LANDED_AT) / maxf(_start_d - LANDED_AT, 1.0), 0.0, 1.0)


## A setting between its easiest (level 1) and its hardest (level 5).
func _k(easy: float, hard: float) -> float:
	return lerpf(easy, hard, (_level - 1) / 4.0)


func _reset() -> void:
	var odds := SIZE_ODDS[_level - 1]
	var roll := randf() * (odds.x + odds.y + odds.z)
	_size = SIZES[0] if roll < odds.x else SIZES[1] if roll < odds.x + odds.y else SIZES[2]
	var lb: Vector2 = _size["lb"]
	_lb = snappedf(randf_range(lb.x, lb.y), 0.1)
	_start_d = float(_size["dist"])
	_tired = 0.0
	_pattern.clear()
	for i in randi_range(4, 6):
		_pattern.append(Vector2(randf_range(-4.5, 4.5), randf_range(-1.6, 1.6)))
	_phase = "wait"
	_t = 0.0
	_stress = 0.0
	_fish = HOME + Vector2(_start_d, 2.0)
	# One find (two from level 3), off to the side of the straight way in, so getting it is a detour.
	_finds.clear()
	var first_side := 1.0 if randf() < 0.5 else -1.0
	for i in 1 if _level < 3 else 2:
		var along := randf_range(0.3, 0.8)
		# (A second on the other side of the way in; both below the words at the top of the water.)
		var side := first_side * (1.0 if i == 0 else -1.0) * randf_range(12.0, 20.0)
		var at := HOME.lerp(_fish, along) + Vector2(0, side)
		at = at.clamp(Vector2(WATER.position.x + 6, 134), WATER.end - Vector2(6, 6))
		_finds.append([at, randi() % FINDS.size(), -1.0])
	_end = _fish + Vector2(-6, 0)
	_end_v = Vector2.ZERO
	_fish_v = Vector2.ZERO
	_to_mood("rest")
	_rush = 0.0


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_mode = "mouse"
		return
	if event is InputEventJoypadMotion:
		if absf((event as InputEventJoypadMotion).axis_value) > 0.25:
			_mode = "pad"
		return
	var accept := false
	var back := false
	var frenzy := false
	if event is InputEventMouseButton:
		var b := (event as InputEventMouseButton).button_index
		accept = b == MOUSE_BUTTON_LEFT
		back = b == MOUSE_BUTTON_RIGHT
	elif event is InputEventKey:
		if _steer_keys() != Vector2.ZERO or (event as InputEventKey).physical_keycode in MOVE_KEYS:
			_mode = "pad"
		var k := (event as InputEventKey).keycode
		accept = k in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]
		back = k == KEY_ESCAPE
		frenzy = k == KEY_F
	elif event is InputEventJoypadButton:
		var j := (event as InputEventJoypadButton).button_index
		accept = j == JOY_BUTTON_A
		back = j == JOY_BUTTON_B
		frenzy = j == JOY_BUTTON_Y
	else:
		return
	get_viewport().set_input_as_handled()
	if not event.is_pressed() or event.is_echo():
		return
	if back:
		_leave()
	elif frenzy and _phase in ["wait", "landed", "lost"]:
		_start_frenzy()
	elif accept:
		_press()


func _start_frenzy() -> void:
	_frenzy = Frenzy.new(WATER)
	_phase = "frenzy"
	_t = 0.0
	Sfx.play("bite")
	_rumble(0.5, 0.7, 0.3)
	for i in 6:
		_ripple(Vector2(randf_range(WATER.position.x, WATER.end.x), randf_range(WATER.position.y, WATER.end.y)), 1.0)


## A press in a frenzy: the fish under the lure caught, each catch in a chain a note higher.
func _frenzy_press() -> void:
	if _frenzy.done():
		if _t > _frenzy.SECS + 0.8:
			_frenzy = null
			_reset()
		return
	var at: Vector2 = _frenzy.fish[maxi(0, _frenzy.near(_end))][0]
	if not _frenzy.grab(_end):
		return
	_flash = 1.0
	_ripple(at, 0.7)
	var step := mini(_frenzy.chain - 1, 16)
	Sfx.play("blip", 0.0, 1.0 + 0.06 * step, -3.0)
	if _frenzy.chain % 5 == 0:
		Sfx.play("coin", 0.0, 0.0, -8.0)
	_rumble(0.1 + 0.02 * step, 0.15 + 0.03 * step, 0.06)


func _press() -> void:
	match _phase:
		"frenzy":
			_frenzy_press()
		"wait":
			_phase = "swim"
			_t = 0.0
			_beat = 0.0
			Sfx.play("bite")
			_rumble(0.6, 0.8, 0.25)
			_ripple(_fish, 1.4)
		"rest":
			_lost_run = 0
			_level = mini(5, _level + 1)
			_landed += 1
			_phase = "landed"
			_t = 0.0
			Sfx.play("catchLand")
			_rumble(0.3, 0.2, 0.15)
			_ripple(_fish, 0.8)
			_ripple(_fish, 1.3)
		"landed", "lost":
			if _t > 0.6:
				_reset()


func _exit_tree() -> void:
	Cursors.steering = false


func _leave() -> void:
	set_process(false)
	main.hud.visible = true
	main.angler.get_up()
	queue_free()


func _process(delta: float) -> void:
	_t += delta
	main.hud.visible = false
	_flash = maxf(0.0, _flash - delta * 2.0)
	_read_stick()
	_move_line(delta)
	if _phase == "frenzy":
		var was := _frenzy.done()
		if not was:
			_frenzy.step(delta)
			if randf() < delta * 5.0:
				_ripple(_frenzy.fish[randi() % _frenzy.fish.size()][0], 0.6)
		if _frenzy.done() and not was:
			Sfx.play("cleared", 0.0, 0.0, -4.0)
			_rumble(0.4, 0.5, 0.3)
	if _phase == "swim":
		_swim(delta)
		_pick_up()
	elif _phase == "rest":
		# Resting at the surface by the pier, calm, bobbing a little.
		_fish = _fish.lerp(HOME + Vector2(0, sin(_t * 2.0)), 1.0 - exp(-delta * 2.0))
		_stress = maxf(0.0, _stress - delta * 0.5)
	elif _phase == "wait":
		# Nosing about the hook.
		_fish = HOME + Vector2(_start_d + sin(_t * 0.9) * 5.0, 2.0 + sin(_t * 1.7) * 2.0)
	for f: Array in _finds:
		if float(f[2]) >= 0.0:
			f[2] = float(f[2]) + delta
	_turn(delta)
	_pulse(delta)
	for r: Array in _ripples:
		r[1] += delta
	_ripples = _ripples.filter(func(r: Array) -> bool: return r[1] < r[2])
	_fx.queue_redraw()


func _read_stick() -> void:
	var v := Vector2.ZERO
	for d in Input.get_connected_joypads():
		var s := Vector2(Input.get_joy_axis(d, JOY_AXIS_LEFT_X), Input.get_joy_axis(d, JOY_AXIS_LEFT_Y))
		if s.length() > v.length():
			v = s
	# A soft dead zone, then the rest of the throw stretched to full.
	var l := v.length()
	_stick = Vector2.ZERO if l < 0.2 else v / l * minf(1.0, (l - 0.2) / 0.75)
	# WASD or the arrows: full speed that way, diagonals too.
	var keys := _steer_keys()
	if keys != Vector2.ZERO:
		_stick = keys.normalized()


## WASD (by place on the keyboard, so other layouts work) and the arrows, as a direction.
func _steer_keys() -> Vector2:
	var v := Vector2.ZERO
	for k: Key in MOVE_KEYS:
		if Input.is_physical_key_pressed(k):
			v += MOVE_KEYS[k]
	return v


## The line's end: toward the pointer or along the stick, never faster than the reel lets it, and with some
## weight, so a sudden turn shows as a yank.
func _move_line(delta: float) -> void:
	if _phase in ["landed", "lost"]:
		return
	var want := Vector2.ZERO
	if _mode == "pad":
		want = _stick * LINE_SPEED * (1.8 if _phase == "frenzy" else 1.0)
	else:
		var to := _fx.get_local_mouse_position() - _end
		want = to * 6.0
		var cap := LINE_SPEED * (1.8 if _phase == "frenzy" else 1.0)
		if want.length() > cap:
			want = want.normalized() * cap
	var before := _end_v
	_end_v = _end_v.lerp(want, 1.0 - exp(-delta * LINE_GRIP))
	var turn := (_end_v - before).length() / maxf(delta, 0.001)
	_yank = lerpf(_yank, clampf((turn - 150.0) / 250.0, 0.0, 1.0), 1.0 - exp(-delta * 12.0))
	var was := _end
	_end = (_end + _end_v * delta).clamp(WATER.position, WATER.end)
	if _phase in ["swim", "rest"] and _end.distance_to(_fish) > LEASH:
		_end = _fish + (_end - _fish).normalized() * LEASH
	# (Held at an edge or the leash, it stops there rather than pressing on, so it answers at once on the way back.)
	if delta > 0.0:
		_end_v = (_end - was) / delta


func _swim(delta: float) -> void:
	var tired := _tired
	_mood_t += delta
	var gap := _fish.distance_to(_end)
	_strain = 0.0
	match _mood:
		"rest":
			# Led: it comes along toward the line at its own pace. Rushed (the line well ahead of it for a moment),
			# it startles.
			var to := _end - _fish
			var want := to / maxf(gap, 0.01) * _k(24.0, LED_SPEED) * clampf((gap - 3.0) / 5.0, 0.0, 1.0)
			_fish_v = _fish_v.lerp(want, 1.0 - exp(-delta * 4.0))
			# (Not in its first half second: a fish just stopped isn't startled by the line catching up.)
			_rush = _rush + delta if gap > _k(28.0, DRAG) and _mood_t > 0.5 else maxf(0.0, _rush - delta * 2.0)
			if _rush > _k(0.7, DRAG_SECS):
				_rush = 0.0
				_stress = minf(1.0, _stress + _k(0.03, 0.06))
				_say("Too hard: it spooked")
				_ripple(_fish, 0.6)
				_to_mood("warn")
				_startled = true
			elif _mood_t > _mood_len and not (_level == 1 and _progress() < 0.34):
				# (Level 1: no runs until it's a third of the way in, so leading is learned first.)
				_to_mood("warn")
			if gap < _k(28.0, DRAG):
				_stress = maxf(0.0, _stress - 0.12 * delta)
		"warn":
			_fish_v = _fish_v.lerp(Vector2.ZERO, 1.0 - exp(-delta * 8.0))
			if _mood_t > _mood_len:
				_to_mood("run")
				_rumble(0.4, 0.6, 0.2)
				_ripple(_fish, 0.7)
		"run":
			# Off on its own, the way it chose; the line must follow, or it strains.
			var speed := (
				_k(20.0, RUN_SPEED)
				* float(_size["run"])
				* (1.0 - 0.5 * tired)
				* (1.0 - 0.6 * smoothstep(0.6, 1.0, _mood_t / _mood_len))
			)
			_fish_v = _fish_v.lerp(_run_dir * speed, 1.0 - exp(-delta * 6.0))
			# Strain is the line held back behind it, against the run; out ahead or to the side is slack given, fine.
			var behind := (_fish - _end).dot(_run_dir)
			_strain = clampf((behind - _k(30.0, SLACK)) / 12.0, 0.0, 1.0)
			_stress = minf(1.0, _stress + _strain * _k(0.15, 0.36) * delta)
			_run_strain = maxf(_run_strain, _strain)
			if _strain > 0.4:
				_say("Too tight: follow it")
			var ahead := _fish + _run_dir * 6.0
			if _mood_t > _mood_len or not WATER.grow(-4.0).has_point(ahead):
				_end_run()
	_stress = minf(1.0, _stress + _yank * _k(0.08, 0.26) * delta)
	_fish = (_fish + _fish_v * delta).clamp(WATER.position, WATER.end)
	# (Level 1: it can't get away, the bar stops just short.)
	if _level == 1:
		_stress = minf(_stress, 0.95)
	if _stress >= 1.0:
		_lost_run += 1
		if _lost_run >= 2:
			_lost_run = 0
			_level = maxi(1, _level - 1)
		_phase = "lost"
		_t = 0.0
		Sfx.play("failed", 0.0, 0.0, -6.0)
		_ripple(_fish, 1.2)
		return
	if _fish.distance_to(HOME) < LANDED_AT:
		_phase = "rest"
		_t = 0.0
		Sfx.play("cleared", 0.0, 0.0, -6.0)


## A find under the lure or the fish: picked up, with a pop.
func _pick_up() -> void:
	for f: Array in _finds:
		var at: Vector2 = f[0]
		if float(f[2]) < 0.0 and (at.distance_to(_end) < PICK or at.distance_to(_fish) < PICK):
			f[2] = 0.0
			_ripple(at, 0.7)
			Sfx.play("coin", 0.0, 0.0, -6.0)
			_rumble(0.15, 0.2, 0.08)
			_say("Got it: %s" % FINDS[int(f[1])][1].to_lower())


## A run over: it tires; followed without straining the line, a "Nice!", a sparkle, and it tires more.
func _end_run() -> void:
	var clean := _run_strain < 0.25
	_tired = minf(1.0, _tired + float(_size["tire"]) * (1.5 if clean else 1.0))
	if clean:
		_say("Nice!")
		_flash = 1.0
		Sfx.play("blip", 0.0, 0.0, -4.0)
		_rumble(0.15, 0.3, 0.08)
	_to_mood("rest")


func _say(note: String) -> void:
	if _note != note or _t - _note_t > 1.2:
		_note = note
		_note_t = _t


func _to_mood(m: String) -> void:
	var tired := _tired
	_mood = m
	_mood_t = 0.0
	match m:
		"rest":
			_mood_len = lerpf(REST_SECS.x, REST_SECS.y, tired) * randf_range(0.8, 1.2) * _k(1.8, 1.0)
		"warn":
			_mood_len = _k(0.9, WARN_SECS)
			# Its way picked now, so it can turn to face it while it warns (owner, 2026-12-10: a subtle quick hint).
			# Away from the pier, give or take, never straight into the edge.
			_run_dir = (_fish - HOME).normalized().rotated(randf_range(-1.1, 1.1))
			if _run_dir == Vector2.ZERO:
				_run_dir = Vector2.RIGHT
			var c := WATER.get_center()
			if not WATER.grow(-10.0).has_point(_fish + _run_dir * 25.0):
				_run_dir = (_run_dir + (c - _fish).normalized() * 1.2).normalized()
		"run":
			_mood_len = (
				lerpf(RUN_SECS.x, RUN_SECS.y, tired)
				* randf_range(0.8, 1.2)
				* (0.5 if _startled else 1.0)
				* _k(0.7, 1.0)
			)
			_run_strain = 1.0 if _startled else 0.0
			_startled = false


## The way the fish faces, eased round (never snapped): the way it's swimming; nosing about before the hook; and
## while it warns, quickly round toward where it's about to run, the hint to read.
func _turn(delta: float) -> void:
	var want := _face
	var rate := 6.0
	if _phase == "wait":
		want = Vector2(1.0 if cos(_t * 0.9) >= 0.0 else -1.0, 0)
		rate = 4.0
	elif _phase == "swim" and _mood == "warn":
		want = _run_dir
		rate = _k(5.0, 9.0)
	elif _fish_v.length() > 2.0:
		want = _fish_v.normalized()
	var turn := wrapf(want.angle() - _face.angle(), -PI, PI)
	_face = _face.rotated(turn * (1.0 - exp(-delta * rate)))


## The fish's pulse: slower as more of its stars are linked, quicker when it's scared. Each beat throbs the line,
## plays a soft beat and rumbles.
func _pulse(delta: float) -> void:
	if _phase != "swim":
		return
	var calm := _tired
	var bpm := (150.0 if _mood == "run" else 130.0 if _mood == "warn" else lerpf(100.0, 60.0, calm)) + 50.0 * _stress
	_beat += delta * bpm / 60.0
	if _beat >= 1.0:
		_beat -= 1.0
		Sfx.play("devTab", 0.0, 0.0, -18.0 + 8.0 * _stress)
		_rumble(0.12 + 0.35 * _stress, 0.05 + 0.3 * _stress, 0.07)


func _rumble(weak: float, strong: float, secs: float) -> void:
	for d in Input.get_connected_joypads():
		Input.start_joy_vibration(d, weak, strong, secs)


func _ripple(at: Vector2, secs: float) -> void:
	_ripples.append([at, 0.0, secs])


# --- drawing (placeholder: effects only, the fish a silhouette) -------------------------------------------
# Made to read at a glance (owner, 2026-12-10: "this is not obvious how to play"): one bright star at a time and a
# moving trail to it while the fish rests, a big "!" before it runs and an arrow where it's going, a clear lure on
# the line's end, the line pink when it's too tight, and a card with the three rules before the hook.


func _draw_fx() -> void:
	_draw_home()
	_draw_finds()
	for r: Array in _ripples:
		var k: float = r[1] / r[2]
		_fx.draw_arc(r[0], 3.0 + 10.0 * k, 0.0, TAU, 20, Color(Palette.LINE, 0.5 * (1.0 - k)), 1.0)
	_draw_guide()
	_draw_fish()
	_draw_line()
	_draw_payoff()
	if _frenzy != null:
		_draw_frenzy()
	_draw_words()
	if _phase == "wait":
		_draw_card()


## Where it's brought in to: a soft ring by the pier, beating while it's on the line.
func _draw_home() -> void:
	if _phase not in ["wait", "swim"]:
		return
	var throb := 0.5 + 0.5 * sin(_t * 4.0)
	_fx.draw_arc(HOME, 6.0 + throb, 0.0, TAU, 18, Color(Palette.GOLD, 0.35 + 0.2 * throb), 1.0)
	_fx.draw_circle(HOME, 1.5, Color(Palette.GOLD, 0.8))


## The finds bobbing in the water, a faint glint round each; picked up, it rises and fades.
func _draw_finds() -> void:
	if _phase == "frenzy":
		return
	var font := UiTheme.font()
	for i in _finds.size():
		var f: Array = _finds[i]
		var at: Vector2 = f[0]
		var since := float(f[2])
		var a := 1.0
		if since >= 0.0:
			a = clampf(1.0 - since / 0.8, 0.0, 1.0)
			if a <= 0.0:
				continue
			at += Vector2(0, -14.0 * since)
		else:
			at += Vector2(0, sin(_t * 2.0 + i * 1.7) * 0.8)
			_fx.draw_arc(at, 6.0 + sin(_t * 3.0 + i), 0.0, TAU, 14, Color(Palette.GOLD, 0.3), 1.0)
		var icon := Icons.swap(FINDS[int(f[1])][0])
		var w := font.get_string_size(icon, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
		_fx.draw_string(font, at + Vector2(-w / 2.0, 4), icon, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1, 1, 1, a))


## Lifted in: the fish rises out of the water toward the rod, its star pattern lighting up on its back and joining
## into its constellation; a sparkle on a clean follow.
func _draw_payoff() -> void:
	if _flash > 0.0 and _phase == "swim":
		for i in 6:
			var ang := i * TAU / 6.0 + _t
			var r := 6.0 + 8.0 * (1.0 - _flash)
			_fx.draw_rect(Rect2(_fish + Vector2.from_angle(ang) * r, Vector2(1, 1)), Color(Palette.GOLD, _flash))
	if _phase != "landed":
		return
	var k := minf(_t / 0.6, 1.0)
	var at := _lift_at()
	var a := clampf(2.4 - _t, 0.0, 1.0)
	var on := clampf((_t - 0.3) / 0.5, 0.0, 1.0)
	var scale := 1.0 + 2.0 * smoothstep(0.3, 1.0, on)
	var pts: Array[Vector2] = []
	for p in _pattern:
		pts.append(at + p * scale)
	for i in range(1, pts.size()):
		_fx.draw_line(pts[i - 1], pts[i], Color(Palette.GOLD, 0.6 * on * a), 1.0)
	for p in pts:
		_fx.draw_circle(p, 1.0 + 0.6 * on, Color(Palette.GOLD, on * a))
		_fx.draw_circle(p, 3.0, Color(Palette.GOLD, 0.15 * on * a))
	for i in 8:
		var ang := i * TAU / 8.0
		_fx.draw_rect(
			Rect2(at + Vector2.from_angle(ang) * (4.0 + 18.0 * k), Vector2(1, 1)), Color(Palette.LINE, (1.0 - k) * 0.9)
		)


## Where the fish is as it's lifted in: up out of the water in an arc toward the rod tip.
func _lift_at() -> Vector2:
	var k := smoothstep(0.0, 1.0, minf(_t / 0.6, 1.0))
	var top := _fish.lerp(LIFT_TO, k)
	return top + Vector2(0, -12.0 * sin(PI * k))


## While it rests, a trail of dots running from the fish to its star: the way to lead it. While it runs, an arrow
## the way it's going: the way to follow.
func _draw_guide() -> void:
	if _phase != "swim":
		return
	if _mood == "rest":
		var to := HOME
		var d := _fish.distance_to(to)
		var dir := (to - _fish) / maxf(d, 0.01)
		var off := fmod(_t * 12.0, 5.0)
		var k := 6.0 + off
		while k < d - 4.0:
			_fx.draw_rect(Rect2((_fish + dir * k).floor(), Vector2(1, 1)), Color(Palette.GOLD, 0.8))
			k += 5.0
	elif _mood == "run":
		var tip := _fish + _run_dir * 12.0
		var side := _run_dir.orthogonal() * 3.0
		_fx.draw_line(_fish + _run_dir * 7.0, tip, Color(Palette.WARN, 0.9), 1.0)
		_fx.draw_colored_polygon(
			PackedVector2Array([tip + _run_dir * 3.0, tip + side, tip - side]), Color(Palette.WARN, 0.9)
		)


func _draw_fish() -> void:
	if _phase == "frenzy":
		return
	var a := 1.0
	var fish_at := _fish
	if _phase == "landed":
		fish_at = _lift_at()
		a = clampf(2.4 - _t, 0.0, 1.0)
		if a <= 0.0:
			return
	if _phase == "lost":
		a = clampf(1.0 - _t, 0.0, 1.0)
		if a <= 0.0:
			return
	var face := _face
	var big := 0.8 if _size == SIZES[0] else 1.3 if _size == SIZES[2] else 1.0
	var swish := sin(_t * (8.0 if _phase == "swim" else 3.0)) * 0.5
	var hot := _phase == "swim" and _mood in ["run", "warn"]
	if _phase == "swim" and _mood == "warn":
		swish = sin(_t * 40.0) * 1.4
	# Its state as a color round it: orange running, blue resting.
	if _phase == "swim":
		_fx.draw_circle(fish_at, 8.0, Color(Palette.WARN if hot else Palette.GLOW, 0.3 if hot else 0.18))
	_shape(fish_at, face, big, swish, Color(Palette.WARN if hot else Palette.LINE, 0.8 * a), a)
	# About to run: a big "!" over it.
	if _phase == "swim" and _mood == "warn":
		var font := UiTheme.font()
		var at := (_fish + Vector2(-2, -9)).round()
		_fx.draw_string(font, at + Vector2(1, 1), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Palette.SHADOW)
		_fx.draw_string(font, at, "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Palette.WARN)


## A fish's silhouette (placeholder): body, swishing tail, eye, an edge in `edge`.
func _shape(at: Vector2, face: Vector2, big: float, swish: float, edge: Color, a: float) -> void:
	var side := face.orthogonal()
	var body: PackedVector2Array = []
	for j in 14:
		var ang := j * TAU / 14.0
		body.append(at + face * cos(ang) * 6.0 * big + side * sin(ang) * 2.5 * big)
	var tail := at - face * 6.0 * big
	var fin := PackedVector2Array(
		[
			tail,
			tail - face * 3.5 * big + side * (2.5 + swish) * big,
			tail - face * 3.5 * big - side * (2.5 - swish) * big
		]
	)
	body.append(body[0])
	_fx.draw_colored_polygon(fin, Color(Palette.DEEP_NIGHT, a))
	_fx.draw_colored_polygon(body, Color(Palette.DEEP_NIGHT, a))
	_fx.draw_polyline(body, edge, 1.0)
	_fx.draw_circle(at + face * 3.5 * big - side * 0.5, 0.6, Color(Palette.EYE, a))


## The frenzy: the school darting about (the one under the lure lit up: press now), the catches flying onto the
## pile on the pier, the pile growing, the lure; at the end, coins falling.
func _draw_frenzy() -> void:
	var f := _frenzy
	var hit := -1 if f.done() else f.near(_end)
	# (Over: the school scatters, fading.)
	var school_a := 1.0 if not f.done() else clampf(1.0 - (_t - Frenzy.SECS) * 2.0, 0.0, 1.0)
	for i in f.fish.size():
		var at: Vector2 = f.fish[i][0]
		var lit := i == hit
		if lit:
			_fx.draw_circle(at, 7.0, Color(Palette.GOLD, 0.35))
		var sw := sin(_t * 12.0 + i) * 0.6
		_shape(at, f.fish[i][2], 0.7, sw, Color(Palette.GOLD if lit else Palette.LINE, 0.8 * school_a), school_a)
	# The pile: rows narrowing upward (8 to 3), a fish for each caught, full at 33 (the count goes on).
	var n := mini(f.caught, 33)
	var row := 0
	var in_row := 0
	for i in n:
		var width := 8 - row
		var at := Frenzy.PILE + Vector2((in_row - (width - 1) / 2.0) * 4.0, -row * 2.0)
		_shape(at, Vector2.RIGHT if (i % 2) == 0 else Vector2.LEFT, 0.45, 0.0, Color(Palette.LINE, 0.7), 1.0)
		in_row += 1
		if in_row >= width:
			in_row = 0
			row += 1
	for a: Array in f.flying:
		var k := float(a[1]) / Frenzy.FLIGHT
		var at := Frenzy.arc(a[0], k)
		_shape(at, Vector2.LEFT, 0.6, sin(_t * 30.0), Color(Palette.GOLD, 0.9), 1.0)
	if not f.done():
		_fx.draw_line(main.angler.rod_tip(), _end, Color(Palette.LINE, 0.5), 1.0)
		_fx.draw_circle(_end, 2.0, Palette.PINK)
		_fx.draw_arc(_end, 3.5 + 2.0 * _flash, 0.0, TAU, 14, Color(Palette.WHITE, 0.7), 1.0)
		return
	# Over: coins falling across the water.
	var since := _t - Frenzy.SECS
	for i in mini(f.caught, 40):
		var x := 100.0 + fmod(i * 37.0, 200.0)
		var y := 20.0 + (since * 90.0 - fmod(i * 13.0, 60.0))
		if y > 20.0 and y < 176.0:
			_fx.draw_rect(Rect2(x, y, 2, 2), Palette.GOLD)


func _draw_line() -> void:
	if _phase == "frenzy" or (_phase in ["landed", "lost"] and _t > 0.3):
		return
	var tip: Vector2 = main.angler.rod_tip()
	var to := _fish if _phase != "wait" else _end
	# Its glow: blue when easy, orange when the fish is scared, pink when it's pulled too tight; throbbing on each
	# beat.
	var calm := clampf(_progress() * 0.6 + (1.0 - _stress) * 0.4, 0.0, 1.0)
	var col := Palette.WARN.lerp(Palette.GLOW, calm).lerp(Palette.PINK, _strain)
	var throb := pow(1.0 - _beat, 6.0) if _phase == "swim" else 0.0
	var sag := (1.0 - _strain) * 6.0
	var mid := (tip + to) / 2.0 + Vector2(0, sag)
	var pts: PackedVector2Array = []
	for j in 17:
		var k := j / 16.0
		pts.append(tip.lerp(mid, k).lerp(mid.lerp(to, k), k))
	_fx.draw_polyline(pts, Color(col, 0.3 + 0.35 * throb + 0.3 * _strain), 3.0)
	_fx.draw_polyline(pts, Color(Palette.LINE.lerp(Palette.PINK, _strain), 0.8), 1.0)
	# The lure on the line's end: what you steer, joined to the fish by a short leader.
	if _phase == "swim":
		_fx.draw_line(_fish, _end, Color(Palette.LINE, 0.5), 1.0)
		_fx.draw_circle(_end, 2.0, Palette.PINK)
		_fx.draw_arc(_end, 3.5, 0.0, TAU, 14, Color(Palette.WHITE, 0.7), 1.0)


func _draw_words() -> void:
	var say := ""
	var col := Palette.INK
	match _phase:
		"swim":
			if _note != "" and _t - _note_t < 1.2:
				say = _note
				col = Palette.GOLD if _note == "Nice!" else Palette.PINK
			elif _mood in ["run", "warn"]:
				say = "It's running: follow it"
				col = Palette.WARN
			else:
				say = "It's resting: lead it in"
				col = Palette.GOOD
			if _note == "Nice!" and _t - _note_t < 1.2:
				col = Palette.GOLD
		"rest":
			say = "It's calm: press to lift it in"
		"landed":
			say = "%s fish! %.1f lb" % [_size["name"], _lb]
			col = Palette.GOLD
		"lost":
			say = "It got away. Press to try again"
	if say != "":
		_text(say, Vector2(160, 108), col, 10)
	if _phase == "frenzy":
		_draw_frenzy_words()
		return
	var names := ["", "easy", "gentle", "steady", "lively", "wild"]
	var tally := "Level %d of 5: %s   Landed %d" % [_level, names[_level], _landed]
	if _phase in ["landed", "lost"] and _t > 0.6:
		tally = "Press to go again   Landed %d" % _landed
		var got := _finds.filter(func(f: Array) -> bool: return float(f[2]) >= 0.0)
		if not got.is_empty():
			tally += "   Found %d" % got.size()
	_text(tally, Vector2(160, 121), Color(Palette.GOLD, 0.9), 8)
	if _phase == "swim":
		# How scared it is: a bar under the words; full, it gets away.
		_fx.draw_rect(Rect2(130, 112, 60, 2), Color(Palette.SHADOW, 0.6))
		_fx.draw_rect(Rect2(130, 112, 60 * _stress, 2), Palette.WARN.lerp(Palette.PINK, _stress))


func _draw_frenzy_words() -> void:
	var f := _frenzy
	if f.done():
		_text("Feeding frenzy over: %d fish!" % f.caught, Vector2(160, 98), Palette.GOLD, 11)
		_text("Longest chain x%d" % f.best_chain, Vector2(160, 110), Palette.INK, 10)
		if _t > Frenzy.SECS + 0.8:
			_text("Press to go again", Vector2(160, 121), Color(Palette.GOLD, 0.9), 8)
		return
	var say := "Feeding frenzy! %d fish" % f.caught
	_text(say, Vector2(160, 108), Palette.GOLD, 10)
	if f.chain > 1:
		_text("x%d chain" % f.chain, Vector2(160, 121), Palette.WARN.lerp(Palette.GOLD, 0.5), 8)
	else:
		_text("Steer onto a fish and press", Vector2(160, 121), Color(Palette.INK, 0.8), 8)
	var left := 1.0 - f.t / Frenzy.SECS
	_fx.draw_rect(Rect2(130, 112, 60, 2), Color(Palette.SHADOW, 0.6))
	_fx.draw_rect(Rect2(130, 112, 60 * left, 2), Palette.GOLD)


## The three rules on a card before the hook.
func _draw_card() -> void:
	var box := Rect2(56, 40, 208, 64)
	_fx.draw_rect(Rect2(box.position + Vector2(1, 1), box.size), Color(Palette.SHADOW, 0.6))
	_fx.draw_rect(box, Color(Palette.WINDOW_DEEP, 0.92))
	_fx.draw_rect(box, Palette.FRAME_DIM, false, 1.0)
	var mover := "Mouse, stick, WASD or arrows: steer the lure"
	_text(mover, Vector2(160, 52), Palette.INK, 10)
	_text("Blue, resting: lead it in to the pier", Vector2(160, 63), Palette.GOOD, 10)
	_text("Orange, running: follow it. Steer over finds", Vector2(160, 74), Palette.WARN, 10)
	_text("Too hard and it gets away. F or Y: a frenzy", Vector2(160, 85), Palette.DIM, 10)
	_text("Click, Space or A to hook. Esc, B or right click to leave", Vector2(160, 99), Palette.DIM, 8)


func _text(say: String, center: Vector2, col: Color, size: int) -> void:
	var font := UiTheme.font() if size >= 10 else UiTheme.tiny()
	var w := font.get_string_size(say, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var at := Vector2(roundf(center.x - w / 2.0), center.y)
	_fx.draw_string(font, at + Vector2(1, 1), say, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(Palette.SHADOW, 0.85))
	_fx.draw_string(font, at, say, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)
