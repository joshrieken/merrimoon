class_name SwimTest
extends CanvasLayer
## A test of a new way to fish, without typing (owner, 2026-12-10: "playable with a controller", and with a mouse
## and keyboard just the same). Shift+F9 at home in a debug build, while the F1 overlay shows. Nothing is saved.
##
## A hooked fish runs and rests, and its rests are your chance (owner, 2026-12-10: "leading it to stars... is that
## fun?"; a fish that only followed the line made a dot-to-dot). It flicks its tail, then runs, away from you: let
## it go, the line following it; holding against it strains the line and scares it.
## Then it stops, tired: lead it on toward the next star, steadily; drag it and it startles into an early run. Each
## star it reaches links into its constellation and tires it, its runs shorter and weaker, its rests longer. Every
## star linked, it rests at the surface and you lift it in; scared enough, it slips away.
##
## Both inputs drive the same thing: the line's end chases the mouse pointer, or moves with the left stick, at a
## speed the reel sets, so neither is quicker or more exact. Hook and lift: left click, Space, Enter or A. Leave:
## right click, Esc or B. The pulse shows on the line, plays as a soft beat, and rumbles a controller.
##
## Placeholder look: the fish is a shadow and the stars are drawn points; the art comes if the idea stays.

## Where the swim happens, in frame pixels (the water in front of the pier).
const WATER := Rect2(96, 122, 214, 54)
## The constellation, in frame pixels, swum in order.
const STARS: Array[Vector2] = [
	Vector2(142, 160),
	Vector2(170, 144),
	Vector2(204, 136),
	Vector2(238, 146),
	Vector2(262, 132),
	Vector2(266, 162),
	Vector2(232, 168),
	Vector2(198, 164)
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
## How near the fish must come to a star to link it.
const REACH := 6.0
## Slack: how far the fish can trail the line before it strains.
const SLACK := 24.0

var main: Node
## The level, 1 to 5 (owner, 2026-12-10: "easier at first and increase in difficulty"): up one for each fish landed,
## down one after two lost in a row. Level 1: it can't get away, doesn't run until its first star, has four
## stars, slow runs with a long warning, long rests, and a hard pull mostly forgiven; level 5 is the constants
## above (softened 2026-12-10: the step from 4 was stark).
var _level := 1
var _lost_run := 0
## This fish's stars (the first few of STARS on the easy levels).
var _stars: Array[Vector2] = []
var _fx := Node2D.new()
var _phase := "wait"
var _t := 0.0
var _mode := "mouse"
var _stick := Vector2.ZERO
var _end := Vector2.ZERO
var _end_v := Vector2.ZERO
var _fish := Vector2.ZERO
var _fish_v := Vector2.ZERO
var _next := 0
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
var _links: Array[float] = []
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
	# (The frame's dock and purse off while it runs: the dock sits over the water and would take clicks.)
	main.hud.visible = false
	var a: Node = main.angler
	await a.sit().finished
	a.ready_rod()


## A setting between its easiest (level 1) and its hardest (level 5).
func _k(easy: float, hard: float) -> float:
	return lerpf(easy, hard, (_level - 1) / 4.0)


func _reset() -> void:
	_stars.assign(STARS.slice(0, 4 + _level - 1))
	_phase = "wait"
	_t = 0.0
	_next = 0
	_stress = 0.0
	_links.clear()
	_fish = _stars[0] + Vector2(-14, 6)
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
	if event is InputEventMouseButton:
		var b := (event as InputEventMouseButton).button_index
		accept = b == MOUSE_BUTTON_LEFT
		back = b == MOUSE_BUTTON_RIGHT
	elif event is InputEventKey:
		var k := (event as InputEventKey).keycode
		accept = k in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]
		back = k == KEY_ESCAPE
	elif event is InputEventJoypadButton:
		var j := (event as InputEventJoypadButton).button_index
		accept = j == JOY_BUTTON_A
		back = j == JOY_BUTTON_B
	else:
		return
	get_viewport().set_input_as_handled()
	if not event.is_pressed() or event.is_echo():
		return
	if back:
		_leave()
	elif accept:
		_press()


func _press() -> void:
	match _phase:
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
			_phase = "landed"
			_t = 0.0
			Sfx.play("catchLand")
			_rumble(0.3, 0.2, 0.15)
		"landed", "lost":
			if _t > 0.6:
				_reset()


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
	if _phase == "swim":
		_swim(delta)
	elif _phase == "rest":
		# Resting at the surface by the line, calm, bobbing a little.
		_fish = _fish.lerp(_end + Vector2(4, 0), 1.0 - exp(-delta * 2.0))
		_stress = maxf(0.0, _stress - delta * 0.5)
	elif _phase == "wait":
		# Nosing about the hook.
		_fish = _stars[0] + Vector2(-14 + sin(_t * 0.9) * 5.0, 6 + sin(_t * 1.7) * 2.0)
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


## The line's end: toward the pointer or along the stick, never faster than the reel lets it, and with some
## weight, so a sudden turn shows as a yank.
func _move_line(delta: float) -> void:
	if _phase in ["landed", "lost"]:
		return
	var want := Vector2.ZERO
	if _mode == "pad":
		want = _stick * LINE_SPEED
	else:
		var to := _fx.get_local_mouse_position() - _end
		want = to * 6.0
		if want.length() > LINE_SPEED:
			want = want.normalized() * LINE_SPEED
	var before := _end_v
	_end_v = _end_v.lerp(want, 1.0 - exp(-delta * LINE_GRIP))
	var turn := (_end_v - before).length() / maxf(delta, 0.001)
	_yank = lerpf(_yank, clampf((turn - 150.0) / 250.0, 0.0, 1.0), 1.0 - exp(-delta * 12.0))
	_end = (_end + _end_v * delta).clamp(WATER.position, WATER.end)


func _swim(delta: float) -> void:
	var tired := float(_next) / _stars.size()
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
			elif _mood_t > _mood_len and not (_level == 1 and _next == 0):
				# (Level 1: no runs until it has reached its first star, so leading is learned first.)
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
				_k(20.0, RUN_SPEED) * (1.0 - 0.5 * tired) * (1.0 - 0.6 * smoothstep(0.6, 1.0, _mood_t / _mood_len))
			)
			_fish_v = _fish_v.lerp(_run_dir * speed, 1.0 - exp(-delta * 6.0))
			_strain = clampf((gap - _k(30.0, SLACK)) / 12.0, 0.0, 1.0)
			_stress = minf(1.0, _stress + _strain * _k(0.15, 0.36) * delta)
			if _strain > 0.4:
				_say("Too tight: follow it")
			var ahead := _fish + _run_dir * 6.0
			if _mood_t > _mood_len or not WATER.grow(-4.0).has_point(ahead):
				_to_mood("rest")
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
	if _fish.distance_to(_stars[_next]) < _k(9.0, REACH):
		_links.append(_t)
		_next += 1
		_flash = 1.0
		Sfx.play("blip", 0.0, 0.0, -4.0)
		_rumble(0.15, 0.3, 0.08)
		_ripple(_fish, 0.8)
		if _next >= _stars.size():
			_phase = "rest"
			_t = 0.0
			Sfx.play("cleared", 0.0, 0.0, -6.0)


func _say(note: String) -> void:
	if _note != note or _t - _note_t > 1.2:
		_note = note
		_note_t = _t


func _to_mood(m: String) -> void:
	var tired := float(_next) / _stars.size()
	_mood = m
	_mood_t = 0.0
	match m:
		"rest":
			_mood_len = lerpf(REST_SECS.x, REST_SECS.y, tired) * randf_range(0.8, 1.2) * _k(1.8, 1.0)
		"warn":
			_mood_len = _k(0.9, WARN_SECS)
			# Its way picked now, so it can turn to face it while it warns (owner, 2026-12-10: a subtle quick hint).
			# Away from the line, give or take (now and then toward its star, a gift), never straight into the edge.
			_run_dir = (_fish - _end).normalized().rotated(randf_range(-1.1, 1.1))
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
	var calm := float(_next) / _stars.size()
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
	_draw_stars()
	for r: Array in _ripples:
		var k: float = r[1] / r[2]
		_fx.draw_arc(r[0], 3.0 + 10.0 * k, 0.0, TAU, 20, Color(Palette.LINE, 0.5 * (1.0 - k)), 1.0)
	_draw_guide()
	_draw_fish()
	_draw_line()
	_draw_words()
	if _phase == "wait":
		_draw_card()


func _draw_stars() -> void:
	# The links so far; then only the next star, big and beating (the rest of the shape stays hidden until it's
	# swum, so there's one thing to aim for).
	for i in range(1, _next):
		_fx.draw_line(_stars[i - 1], _stars[i], Color(Palette.GOLD, 0.6 + 0.35 * _flash), 1.0)
	var done := _phase in ["landed"]
	for i in _stars.size():
		var p := _stars[i]
		if done:
			var a := clampf(1.6 - _t, 0.0, 1.0)
			_fx.draw_circle(p, 1.5, Color(Palette.GOLD, a))
			continue
		if i < _next:
			_fx.draw_circle(p, 1.0, Color(Palette.GOLD, 0.95))
		elif i == _next and _phase in ["swim", "wait"]:
			var throb := 0.5 + 0.5 * sin(_t * 5.0)
			_fx.draw_circle(p, 6.0 + 2.0 * throb, Color(Palette.GOLD, 0.1))
			_fx.draw_arc(p, 4.0 + throb, 0.0, TAU, 16, Color(Palette.GOLD, 0.6), 1.0)
			_fx.draw_circle(p, 1.5, Palette.GOLD)
	if done:
		for i in range(1, _stars.size()):
			_fx.draw_line(_stars[i - 1], _stars[i], Color(Palette.GOLD, clampf(1.4 - _t, 0.0, 1.0)), 1.0)


## While it rests, a trail of dots running from the fish to its star: the way to lead it. While it runs, an arrow
## the way it's going: the way to follow.
func _draw_guide() -> void:
	if _phase != "swim":
		return
	if _mood == "rest":
		var to := _stars[_next]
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
	if _phase == "landed" and _t > 0.4:
		return
	var a := 1.0
	if _phase == "lost":
		a = clampf(1.0 - _t, 0.0, 1.0)
		if a <= 0.0:
			return
	var face := _face
	var swish := sin(_t * (8.0 if _phase == "swim" else 3.0)) * 0.5
	var hot := _phase == "swim" and _mood in ["run", "warn"]
	if _phase == "swim" and _mood == "warn":
		swish = sin(_t * 40.0) * 1.4
	# Its state as a color round it: orange running, blue resting.
	if _phase == "swim":
		_fx.draw_circle(_fish, 8.0, Color(Palette.WARN if hot else Palette.GLOW, 0.3 if hot else 0.18))
	var side := face.orthogonal()
	var body: PackedVector2Array = []
	for j in 14:
		var ang := j * TAU / 14.0
		body.append(_fish + face * cos(ang) * 6.0 + side * sin(ang) * 2.5)
	var tail := _fish - face * 6.0
	var fin := PackedVector2Array(
		[tail, tail - face * 3.5 + side * (2.5 + swish), tail - face * 3.5 - side * (2.5 - swish)]
	)
	var edge := Color(Palette.WARN if hot else Palette.LINE, 0.8 * a)
	body.append(body[0])
	_fx.draw_colored_polygon(fin, Color(Palette.DEEP_NIGHT, a))
	_fx.draw_colored_polygon(body, Color(Palette.DEEP_NIGHT, a))
	_fx.draw_polyline(body, edge, 1.0)
	_fx.draw_circle(_fish + face * 3.5 - side * 0.5, 0.6, Color(Palette.EYE, a))
	# About to run: a big "!" over it.
	if _phase == "swim" and _mood == "warn":
		var font := UiTheme.font()
		var at := (_fish + Vector2(-2, -9)).round()
		_fx.draw_string(font, at + Vector2(1, 1), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Palette.SHADOW)
		_fx.draw_string(font, at, "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Palette.WARN)


func _draw_line() -> void:
	if _phase in ["landed", "lost"] and _t > 0.3:
		return
	var tip: Vector2 = main.angler.rod_tip()
	var to := _fish if _phase != "wait" else _end
	# Its glow: blue when easy, orange when the fish is scared, pink when it's pulled too tight; throbbing on each
	# beat.
	var calm := clampf(float(_next) / _stars.size() * 0.6 + (1.0 - _stress) * 0.4, 0.0, 1.0)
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
				col = Palette.PINK
			elif _mood in ["run", "warn"]:
				say = "It's running: follow it"
				col = Palette.WARN
			else:
				say = "It's resting: lead it to the star"
				col = Palette.GOOD
		"rest":
			say = "It's calm: press to lift it in"
		"landed":
			say = "Landed! Press to go again"
		"lost":
			say = "It got away. Press to try again"
	if say != "":
		_text(say, Vector2(160, 108), col, 10)
	var names := ["", "easy", "gentle", "steady", "lively", "wild"]
	_text("Level %d of 5: %s" % [_level, names[_level]], Vector2(160, 121), Color(Palette.GOLD, 0.9), 8)
	if _phase == "swim":
		# How scared it is: a bar under the words; full, it gets away.
		_fx.draw_rect(Rect2(130, 112, 60, 2), Color(Palette.SHADOW, 0.6))
		_fx.draw_rect(Rect2(130, 112, 60 * _stress, 2), Palette.WARN.lerp(Palette.PINK, _stress))


## The three rules on a card before the hook.
func _draw_card() -> void:
	var box := Rect2(56, 40, 208, 64)
	_fx.draw_rect(Rect2(box.position + Vector2(1, 1), box.size), Color(Palette.SHADOW, 0.6))
	_fx.draw_rect(box, Color(Palette.WINDOW_DEEP, 0.92))
	_fx.draw_rect(box, Palette.FRAME_DIM, false, 1.0)
	var mover := "Move the mouse or stick: steers the lure"
	_text(mover, Vector2(160, 52), Palette.INK, 10)
	_text("Blue, resting: lead it to the star", Vector2(160, 63), Palette.GOOD, 10)
	_text("Orange, running: follow it", Vector2(160, 74), Palette.WARN, 10)
	_text("Too hard and it gets away", Vector2(160, 85), Palette.DIM, 10)
	_text("Click, Space or A to hook. Esc, B or right click to leave", Vector2(160, 99), Palette.DIM, 8)


func _text(say: String, center: Vector2, col: Color, size: int) -> void:
	var font := UiTheme.font() if size >= 10 else UiTheme.tiny()
	var w := font.get_string_size(say, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var at := Vector2(roundf(center.x - w / 2.0), center.y)
	_fx.draw_string(font, at + Vector2(1, 1), say, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(Palette.SHADOW, 0.85))
	_fx.draw_string(font, at, say, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)
