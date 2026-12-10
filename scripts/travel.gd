class_name Travel
extends Node
## Going to another spot (hooks.js WalkTo, pickup and dropoff): the shuttle comes down to the end of the pier,
## the angler walks out to it with the bucket (and the tackle box, if it's out) and climbs in, it flies back up and
## the Merrimoon glides off. The lake becomes the new spot, the Merrimoon glides in, the shuttle sets them down
## (the opening's landing at 70% of its times) and flies back up. Any key or click skips ahead a part: the pickup
## to the arrival, the arrival to its end.

signal finished

const PICKUP := 7.2
const ARK_MOVE := 1.1
## The quick landing: the doors and the angler at 70% of the opening's times (Shuttle.QUICK_DOORS).
const QUICK := 0.7
const ARK_OUT := "cubic-bezier(0.5,0,0.9,0.6)"
const ARK_IN := "cubic-bezier(0.1,0.4,0.5,1)"

var main: Node2D
var spot_id: int
## pickup (to the ark gliding off), arrive (gliding in, the drop-off), done (the shuttle flying back up).
var phase := "pickup"
var t := 0.0
var _shuttle: Shuttle
var _cues: Array = []
var _stand_x := 0.0
var _tackle: Node2D
## Only the arrival (owner, 2026-12-08: every launch of the game after the first brings the angler down to the pier
## this way): the ark glides in and the shuttle sets them down where they are.
var landing_only := false
## How long the ark takes to glide in, and the landing's pace against the opening's: quick between spots, the
## opening's own (and a slower glide) when the game starts (owner, 2026-12-08).
var _ark_in := ARK_MOVE
var _hint := HoldSkip.new()
## When the shuttle drops (after the alarm, starting the game), and the ark's bay light while it warns.
const ALARM := 2.0
var _land_at := 0.0
var _light := Node2D.new()
var _quick := QUICK


func _init(main_node: Node2D, to_spot: int) -> void:
	main = main_node
	spot_id = to_spot


func _ready() -> void:
	main.hud.visible = false
	var angler: Angler = main.angler
	angler.stop_moves()
	_stand_x = angler.position.x
	_tackle = main.home.tackle_node() if main.home.tackle_out else null
	_shuttle = Shuttle.new()
	_shuttle.place_in(main)
	_shuttle.flown.connect(
		func() -> void:
			if phase == "done":
				_shuttle.queue_free()
				queue_free()
				main.parked_shuttle = null
	)
	# Held to skip, as the opening (owner, 2026-12-08): the pickup on to the arrival, the arrival to its end.
	_hint.skipped.connect(_skip)
	main._ui.add_child(_hint)
	_light.draw.connect(_draw_light)
	main.add_child(_light)
	main.move_child(_light, main._layer["ark"].get_index() + 1)
	if landing_only:
		_ark_in = 3.0
		_quick = 1.0
		# (No music until the shuttle has lifted off again: _finish releases it.)
		Music.hold = true
		_arrive()
		return
	_shuttle.fly("pick")
	Sfx.play("shuttleIn", 0.0, 0.0, -9.0)
	for c: Array in [[2.4, "hatch"], [2.58, "ramp"], [4.38, "ramp"], [4.8, "shuttleOut"], [5.04, "hatch"]]:
		_cue(c[0], Sfx.play.bind(c[1]))
	_cue(PICKUP + ARK_MOVE, _arrive)


func _cue(at: float, f: Callable) -> void:
	_cues.append([at, f])
	_cues.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])


func _process(delta: float) -> void:
	t += delta
	while not _cues.is_empty() and _cues[0][0] <= t:
		var c: Array = _cues.pop_front()
		c[1].call()
	var ark: Sprite2D = main._layer["ark"]
	match phase:
		"pickup":
			_board(minf(t / 6.0, 1.0))
			var k := Keyframes.timing(ARK_OUT, clampf((t - PICKUP) / ARK_MOVE, 0.0, 1.0))
			ark.offset = Vector2(560, -30) * k
			ark.modulate.a = 1.0 - k
		"arrive":
			var k := Keyframes.timing(ARK_IN, clampf(t / _ark_in, 0.0, 1.0))
			ark.offset = Vector2(-560, -30) * (1.0 - k)
			ark.modulate.a = k
			ark.offset += _alarm_jolt()
			_light.queue_redraw()
			var l := (t - _land_at) / _quick
			if l >= 0.0:
				var g := minf(l / Opening.LANDING, 1.0)
				disembark(main, g, l > 3.94 and l < 5.45)


## Up from their spot to the bucket (a dip to pick it up), on along the pier and up into the hatch (style.css board,
## board-crouch, bucket-board, tackle-board, carry-on-board), at `g` of the 6 s.
func _board(g: float) -> void:
	var angler: Angler = main.angler
	var x := Keyframes.value("board", "x", g, _stand_x - 2.0) + 2.0
	if not is_equal_approx(x, angler.position.x):
		angler.facing_left = x < angler.position.x
	angler.position.x = x
	angler.position.y = Keyframes.value("board", "y", g) + 8.0
	angler.visible = Keyframes.value("board", "opacity", g) > 0.0
	angler.walking = t > 2.88 and t < 4.26
	angler.crouch = Keyframes.value("board-crouch", "y", g)
	angler.carrying = Keyframes.value("carry-on-board", "opacity", g) > 0.5
	var bucket: Sprite2D = main._layer["bucket"]
	bucket.position = Vector2(Keyframes.value("bucket-board", "x", g), Keyframes.value("bucket-board", "y", g))
	bucket.visible = Keyframes.value("bucket-board", "opacity", g) > 0.0
	_carry_tackle("tackle-board", g)


func _carry_tackle(anim: String, g: float) -> void:
	if _tackle == null:
		return
	_tackle.position = Vector2(Keyframes.value(anim, "x", g), Keyframes.value(anim, "y", g))
	_tackle.visible = Keyframes.value(anim, "opacity", g) > 0.0


## The angler and the bucket coming off the shuttle (style.css disembark, disembark-crouch, bucket-carry), at `g`
## of the landing; `walking` while they stride. Facing the pier until the bucket is down, then on to their spot.
## Shared with the opening's landing.
static func disembark(main: Node2D, g: float, walking: bool) -> void:
	var angler: Angler = main.angler
	angler.visible = Keyframes.value("disembark", "opacity", g) > 0.0
	var bucket: Sprite2D = main._layer["bucket"]
	bucket.visible = Keyframes.value("bucket-carry", "opacity", g) > 0.0
	bucket.position = Vector2(Keyframes.value("bucket-carry", "x", g), Keyframes.value("bucket-carry", "y", g))
	# The tackle box carried off with the bucket and set down beside it (owner, 2026-12-08: every landing).
	if main.home.tackle_out:
		var box: Node2D = main.home.tackle_node()
		box.position = Vector2(Keyframes.value("tackle-carry", "x", g), Keyframes.value("tackle-carry", "y", g))
		box.visible = Keyframes.value("tackle-carry", "opacity", g) > 0.0
	# Carried until it's set down (the middle of the crouch), the hand on its handle.
	angler.carrying = bucket.visible and angler.visible and g < 0.635
	if g < 0.667:
		angler.position = Vector2(Keyframes.value("disembark", "x", g) + 2.0, 0.0)
		angler.walking = walking
		angler.facing_left = true
		angler.crouch = Keyframes.value("disembark-crouch", "y", g)
	elif not angler.walking and (angler.crouch > 0.0 or angler.facing_left):
		angler.crouch = 0.0
		angler.walk_to(Angler.HOME_X)


func _arrive() -> void:
	phase = "arrive"
	t = 0.0
	_cues.clear()
	_shuttle.stop()
	main.set_spot(spot_id)
	var angler: Angler = main.angler
	angler.visible = false
	main._layer["bucket"].visible = false
	if _tackle != null:
		_tackle.visible = false
	# Starting the game: the bay's alarm sounds and the ark shudders before the shuttle drops, as the opening's
	# Launch shuttle, a little quicker (owner, 2026-12-08).
	_land_at = _ark_in
	# The ark's hum as it glides in (the opening's spaceHum), fading as it settles.
	var hum := AudioStreamPlayer.new()
	hum.stream = load("res://audio/sfx/spaceHum.ogg")
	hum.stream.loop = true
	# (On Sfx at full: under the lake's sounds and the music, the Ambience bus at half went unheard.)
	hum.bus = "Sfx"
	hum.volume_db = -30.0
	add_child(hum)
	hum.play()
	var tw := create_tween()
	tw.tween_property(hum, "volume_db", 0.0, _ark_in * 0.5)
	tw.tween_interval(_ark_in * 0.5 + 1.2)
	tw.tween_property(hum, "volume_db", -40.0, 2.0)
	tw.tween_callback(hum.queue_free)
	if landing_only:
		_land_at = _ark_in + ALARM
		# (Once: the jingle is 2.4 s; a second over it started it again partway, a repeated note.)
		_cue(_ark_in + 0.2, Sfx.play.bind("bayWarn"))
		# The bay doors part under the ark while it warns (Bay).
		_cue(_ark_in + 1.2, func() -> void: Bay.of(main).to(1.0, 0.7))
		_cue(_land_at, Sfx.play.bind("eject"))
	_cue(
		_land_at,
		func() -> void:
			_shuttle.fly("land", _quick < 1.0)
			Sfx.play("shuttleIn", 0.0, 0.0, -9.0)
	)
	for c: Array in [[3.0, "hover"], [3.0, "hatch"], [3.25, "ramp"], [5.75, "bucketDown"]]:
		_cue(_land_at + c[0] * _quick, Sfx.play.bind(c[1]))
	_cue(_land_at + 6.3 * _quick, _finish)


## Set down: the shuttle flies back up on its own while the angler goes on to their spot.
## (`skipped`: the angler is already standing at their spot, not walking off the shuttle; owner, 2026-12-08. Either
## way the shuttle draws its ramp in, shuts its doors and flies back up.)
func _finish(skipped := false) -> void:
	phase = "done"
	_hint.queue_free()
	_light.queue_free()
	_cues.clear()
	if landing_only and not main.heard_hello():
		# Odile's first call still to come: the shuttle waits on the pier through it (main sends it off after).
		_shuttle.shut_and_wait()
		main.parked_shuttle = _shuttle
	else:
		Travel.send_off(main, _shuttle, landing_only)
	var ark: Sprite2D = main._layer["ark"]
	ark.offset = Vector2.ZERO
	ark.modulate.a = 1.0
	var angler: Angler = main.angler
	angler.visible = true
	angler.carrying = false
	angler.crouch = 0.0
	angler.position.y = 0.0
	if skipped:
		angler.walking = false
		angler.position.x = Angler.HOME_X
		angler.facing_left = false
	elif not angler.walking:
		angler.walk_to(Angler.HOME_X)
	main._layer["bucket"].visible = true
	main._layer["bucket"].position = Vector2.ZERO
	if _tackle != null:
		_tackle.visible = true
		_tackle.position = Vector2.ZERO
	main.hud.visible = true
	finished.emit()


## The shuttle lifts off; once it's up in the air (owner, 2026-12-08) the music, and on an arrival (`title`) the
## title's letters coming out of its trail as it climbs, drifting, and landing in place once it's in the bay.
## (`ship` gone: the music alone, as after Odile's first call with no shuttle waiting.)
static func send_off(main: Node, ship: Shuttle, title: bool) -> void:
	if not is_instance_valid(ship):
		Music.begin()
		return
	var drop: TitleDrop = main.home.drop_title(ship.engine) if title else null
	# Counted from the lift-off itself (owner, 2026-12-09: a shuttle held on the pier can take a moment to go, and
	# the title's first letter came out of it before it left).
	var tree := ship.get_tree()
	var once := {"done": false}
	var begin := func() -> void:
		if once["done"]:
			return
		once["done"] = true
		Music.release()
		Music.begin()
		if drop != null:
			drop.start()
	ship.lifted.connect(func() -> void: tree.create_timer(0.75).timeout.connect(begin), CONNECT_ONE_SHOT)
	# The letters land once it's back in the ark's bay (owner, 2026-12-09); gone before that, a skip: at once.
	if drop != null:
		ship.flown.connect(drop.land, CONNECT_ONE_SHOT)
		ship.tree_exiting.connect(drop.land)
	# (Gone before it lifted, a skip: the music and the title at once.)
	ship.tree_exiting.connect(begin)
	if ship.held:
		ship.go()
	else:
		ship.fly("leave")


func _skip() -> void:
	if phase == "done":
		return
	Sfx.cut()
	Bay.of(main).stop()
	if phase == "pickup":
		_arrive()
		# (Held again to skip the arrival too.)
		_hint.queue_free()
		_hint = HoldSkip.new()
		_hint.skipped.connect(_skip)
		main._ui.add_child(_hint)
	else:
		_finish(true)


## The alarm's shudder (side to side, from 0.9 s into it) and the jolt as the shuttle lets go (Opening._ark_step).
func _alarm_jolt() -> Vector2:
	if not landing_only:
		return Vector2.ZERO
	var w := t - _ark_in
	if w > 0.9 and w < ALARM:
		return Vector2(0.5 if int(t * 20.0) % 2 == 0 else -0.5, 0)
	var k := (t - _land_at) / 0.7
	if k >= 0.0 and k < 1.0:
		return Vector2(0, -2.0 * sin(clampf(k / 0.3, 0.0, 1.0) * PI))
	return Vector2.ZERO


## The bay light blinking its warning while the alarm sounds, white as the shuttle goes.
func _draw_light() -> void:
	if not landing_only or phase != "arrive":
		return
	var w := t - _ark_in
	if w < 0.2 or w > ALARM + 0.7:
		return
	var c := Palette.WARN if int(t / 0.21) % 2 == 0 else Palette.REED_HEAD
	if w >= ALARM:
		c = Color.WHITE.lerp(Palette.GOLD, clampf((w - ALARM) / 0.7, 0.0, 1.0))
	var ark: Sprite2D = main._layer["ark"]
	var at: Vector2 = Opening.ARK_LIGHT + ark.position + ark.offset
	_light.draw_rect(Rect2(at, Vector2(1, 1)), c)
	_light.draw_rect(Rect2(at - Vector2(1, 1), Vector2(3, 3)), Color(c, 0.3))
