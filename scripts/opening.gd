class_name Opening
extends Node2D
## The game's opening on a first launch, ported from the prototype (STORY.md "The opening", hooks.js Intro,
## touchdown and holdSkip, style.css): out in space a Begin button; Begin brings the hum of space in as the stars
## come out (the far ones, the lake's, then the galaxy's glow); "In a galaxy a considerable distance away..."
## fades in while the ark drifts in from the side, big and close, out of the dark; the view comes down past the
## stars to the lake with the ark leading the way down on a wide arc, a trail of specks behind it, settling into
## its place. Then the ark's light opens down to Launch shuttle; pressed, the bay light flashes amber, the ark
## shudders and kicks the shuttle out, which swoops down to the end of the pier (data/opening.json: the
## prototype's keyframes), the hatch opens, the ramp slides out, and the angler steps off with the bucket, sets
## it down and walks to their spot; the shuttle flies home into the ark. Holding any key (or the mouse) skips.
## Runs on its own clock in _process, so the pause menu stops it. Emits `finished`.

signal finished

# The prototype's timings (hooks.js), in seconds.
const STARS := 6.0
const DRIFT := 16.0
const PAN := 16.0
const PAN_AT := STARS + DRIFT + 0.4
const FROM := -620.0
const HOLD := 0.7
const LAUNCH := 3.5
const LANDING := 9.0
const FLIGHT := 11.0
# The ark: its art's bounds (scene units), its parked place, and how big it is out in space.
const ARK_BB := Rect2(0, -4.125, 34.125, 14.375)
const ARK_PARKED := Vector2(80, 50)
const ARK_SCALE := 0.5
const ARK_LIGHT := Vector2(88, 54)
# The shuttle's frame: art at twice size with its origin at (18, 38); the ship turns about its middle.
const SHIP_MID := Vector2(41.5, 27.5)
const FLAME := Vector2(-5, 30)
const RAMP_PIVOT := Vector2(26, 54)
const C_TEXT := Palette.INK

var main: Node2D
var phase := "begin"
var t := 0.0
var _big := 1.0
var _ark: Node2D
var _ark_space: Sprite2D
var _ark_night: Sprite2D
var _space := {}
var _trail: Node2D
var _specks: Array = []
var _speck_due := 0.0
var _ship_place: Node2D
var _ship: Node2D
var _hatch: Sprite2D
var _ramp: Node2D
var _beam: Sprite2D
var _ship_trail: Array = []
var _trail_frame := 0
var _trail_last := Vector2.INF
var _light: Node2D
var _light_mode := ""
var _light_t := 0.0
var _ui: Control
var _lines: Array = []
var _begin: Button
var _launch: Button
var _cone: Node2D
var _cone_k := 0.0
var _hint: Control
var _hint_k := 0.0
var _hum: AudioStreamPlayer
var _cues: Array = []
var _hold_since := -1.0
var _swallow := false
var _held := {}


func _init(main_node: Node2D) -> void:
	main = main_node


func _ready() -> void:
	_big = minf(0.8 * 320.0 / ARK_BB.size.x, 0.4 * 180.0 / ARK_BB.size.y)
	# Space, above the lake: the dark, the far stars, the galaxy's glow (the lake's own stars are main's layer).
	for n in ["base", "far", "glow"]:
		var s := Sprite2D.new()
		s.texture = load("res://art/opening/space_%s.png" % n)
		s.centered = false
		s.position = Vector2(0, FROM)
		if n != "base":
			s.modulate.a = 0.0
		add_child(s)
		_space[n] = s
	main.move_child(self, 0)
	# The big ark, drawn over the space and the lake's sky: its space look fading into the night's.
	_trail = Node2D.new()
	_trail.draw.connect(_draw_specks)
	main.add_child(_trail)
	_ark = Node2D.new()
	main.add_child(_ark)
	for look in ["night", "space"]:
		var s := Sprite2D.new()
		s.texture = load("res://art/opening/ark_big_%s.png" % look)
		s.centered = false
		s.offset = Vector2(-8, -40)
		s.scale = Vector2(0.125, 0.125)
		s.position = -(ARK_BB.position + ARK_BB.size / 2.0)
		_ark.add_child(s)
		if look == "space":
			_ark_space = s
		else:
			_ark_night = s
	_ark.modulate = Color.BLACK
	main.move_child(_trail, main.get_children().find(main._layer["ark"]) + 1)
	main.move_child(_ark, main.get_children().find(_trail) + 1)
	main._layer["ark"].visible = false
	_light = Node2D.new()
	_light.draw.connect(_draw_light)
	main.add_child(_light)
	main.move_child(_light, main.get_children().find(main._layer["ark"]) + 1)
	_build_shuttle()
	_build_ui()
	_hum = AudioStreamPlayer.new()
	_hum.stream = load("res://audio/sfx/spaceHum.ogg")
	_hum.stream.loop = true
	_hum.bus = "Ambience"
	_hum.volume_db = -60.0
	add_child(_hum)
	main.angler.visible = false
	main._layer["bucket"].visible = false
	main.camera.position.y = FROM
	_ark_at(0.0, FROM, 0.0, Vector2.ZERO, 0.0)
	_begin.grab_focus.call_deferred()


# --- the clock and its cues ---------------------------------------------------------------------------


func _process(delta: float) -> void:
	t += delta
	while not _cues.is_empty() and _cues[0][0] <= t:
		var c: Array = _cues.pop_front()
		c[1].call()
	match phase:
		"space":
			_space_step()
		"gate":
			# The light opens down a moment after the view settles; the button fades in under it.
			if t > 1.5:
				_cone_k = minf(1.0, _cone_k + delta / 2.0)
			_launch.modulate.a = clampf((_cone_k - 0.4) / 0.6, 0.0, 1.0)
		"launch":
			_landing_step()
	if _begin.visible:
		_begin.position.y = 120 + round(sin(t * 2.4) * 1.0)
	if _launch.visible:
		_launch.position.y = 72 + round(sin(t * 2.4) * 1.0)
	_specks_step(delta)
	_hint_step(delta)
	_light.queue_redraw()
	_trail.queue_redraw()
	_cone.queue_redraw()


## Runs `f` when the clock reaches `at` (seconds, the same clock as `t`).
func _cue(at: float, f: Callable) -> void:
	_cues.append([at, f])
	_cues.sort_custom(func(a, b): return a[0] < b[0])


# --- space: Begin, the stars, the line, the drift, the way down --------------------------------------


func _on_begin() -> void:
	Sfx.play("click")
	phase = "space"
	t = 0.0
	_begin.visible = false
	_hum.play()
	create_tween().tween_property(_hum, "volume_db", linear_to_db(0.5), 6.0)
	_fade(_space["far"], 0.4, 5.0)
	_fade(main._layer["stars"], 1.8, 5.0, true)
	_fade(_space["glow"], 3.5, 7.0)
	_cue(STARS, func():
		_show_line()
		_hint_k = 0.001)
	# The lake's sounds would come up here; the hum gives way through the second half of the way down.
	_cue(PAN_AT + PAN * 0.3, func(): create_tween().tween_property(_hum, "volume_db", -60.0, PAN * 0.8))


func _fade(node: CanvasItem, delay: float, secs: float, from_zero := false) -> void:
	if from_zero:
		node.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_interval(delay)
	tw.tween_property(node, "modulate:a", 1.0, secs).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _show_line() -> void:
	for i in _lines.size():
		var tw := create_tween()
		tw.tween_interval(5.0 * i)
		tw.tween_property(_lines[i], "modulate:a", 1.0, 4.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _space_step() -> void:
	# Out of the dark: the ark brightens from black to its own colors from 6 s to 18 s.
	var b := clampf((t - STARS) / 12.0, 0.0, 1.0)
	b = _io(b)
	_ark.modulate = Color(b, b, b)
	if t < STARS:
		return
	if t < PAN_AT:
		# Drifting in from the side under the line, coasting to a stop: banked while moving, then hovering.
		var d := clampf((t - STARS) / DRIFT, 0.0, 1.0)
		var speed := pow(1.0 - d, 2.0)
		var tilt := -5.0 * speed + 0.6 * sin(d * PI) * (1.0 - speed)
		_ark_at(0.0, FROM, 1.0 - pow(1.0 - d, 3.0), Vector2(0, _bob() * (1.0 - speed)), tilt)
		return
	var k := clampf((t - PAN_AT) / PAN, 0.0, 1.0)
	var y := FROM * (1.0 - _ease(k))
	main.camera.position.y = y
	# The ark leads the way down, a little ahead of the view, on a wide arc out and back, banked into it.
	var e := _ease(minf(1.0, k * 1.08)) * 0.85 + _ease(k) * 0.15
	var settle := 1.0 - _ease(k)
	var swing := sin(k * PI) * 320.0 * 0.08
	var bank := cos(k * PI) * 4.0 * sin(minf(1.0, k * 1.6) * PI / 2.0) * settle
	var at := _ark_at(e, y, 1.0, Vector2(swing, _bob() * settle), bank)
	_look(1.0 - minf(1.0, k / 0.85))
	if k > 0.04 and k < 0.97:
		_speck_due += get_process_delta_time() * 80.0
		var n := 0
		while _speck_due >= 1.0 and n < 3:
			_speck_due -= 1.0
			n += 1
			var c := ARK_BB.position + Vector2(ARK_BB.size.x / 2.0, ARK_BB.size.y * 0.35)
			_speck(Vector3(at.x + c.x * at.z, at.y + c.y * at.z, at.z), at.z)
	for l in _lines:
		if l.modulate.a > 0.0:
			l.modulate.a = minf(l.modulate.a, pow(1.0 - minf(1.0, k / 0.7), 1.25))
	if k >= 1.0:
		_end_space(false)


## Where the ark is, from e (0: big near the top of the screen; 1: parked) and how far in from the side it has
## drifted (d), with the view at view_y; `off` nudges it, `tilt` banks it. Returns (x, y, scale) as a Vector3.
func _ark_at(e: float, view_y: float, d: float, off: Vector2, tilt: float) -> Vector3:
	var sx := 160.0 - (ARK_BB.position.x + ARK_BB.size.x / 2.0) * _big + (1.0 - d) * 320.0 * 0.9
	var sy := 18.0 - ARK_BB.position.y * _big + (1.0 - d) * 180.0 * 0.06
	var k := _big + (ARK_SCALE - _big) * e
	var x := sx + (ARK_PARKED.x - sx) * e + off.x
	var y := sy + (ARK_PARKED.y - sy) * e + view_y + off.y
	var mid := ARK_BB.position + ARK_BB.size / 2.0
	_ark.position = Vector2(x, y) + mid * k
	_ark.scale = Vector2(k, k)
	_ark.rotation_degrees = tilt
	return Vector3(x, y, k)


func _bob() -> float:
	return sin(t / 3.4 * TAU) * 0.06 * ARK_BB.size.y * _big


## How much of the space look the ark still has (1 out in space, 0 its own).
func _look(k: float) -> void:
	_ark_space.modulate.a = k


func _end_space(skipped: bool) -> void:
	if phase != "space":
		return
	main.camera.position.y = 0.0
	for n in ["far", "glow"]:
		_space[n].modulate.a = 1.0
	main._layer["stars"].modulate.a = 1.0
	_ark.visible = false
	main._layer["ark"].visible = true
	create_tween().tween_property(_hum, "volume_db", -60.0, 0.6 if skipped else 2.0)
	for l in _lines:
		create_tween().tween_property(l, "modulate:a", 0.0, 0.5)
	_hint_k = 0.0
	_hold_since = -1.0
	phase = "gate"
	t = 0.0
	_cues.clear()
	_launch.visible = true
	_launch.modulate.a = 0.0
	_launch.grab_focus.call_deferred()


# --- the landing ---------------------------------------------------------------------------------------


func _on_launch() -> void:
	if phase != "gate":
		return
	Sfx.play("click")
	phase = "launch"
	t = 0.0
	_launch.visible = false
	create_tween().tween_property(self, "_cone_k", 0.0, 0.6)
	_hint_k = 0.001
	_cue(0.8, func():
		_light_mode = "warn"
		Sfx.play("bayWarn"))
	_cue(2.1, func(): Sfx.play("bayWarn"))
	_cue(LAUNCH, func():
		_light_mode = "eject"
		_light_t = 0.0
		Sfx.play("eject")
		Sfx.play("shuttleIn")
		_ship_place.visible = true)
	var at := func(s: float) -> float: return LAUNCH + s
	_cue(at.call(3.0), func():
		Sfx.play("hover")
		Sfx.play("hatch"))
	_cue(at.call(3.25), func(): Sfx.play("ramp"))
	_cue(at.call(5.5), func(): Sfx.play("ramp"))
	_cue(at.call(5.75), func(): Sfx.play("bucketDown"))
	_cue(at.call(6.15), func(): Sfx.play("hatch"))
	_cue(at.call(6.5), func(): main.landing_music())
	_cue(at.call(7.05), func(): Sfx.play("shuttleOut"))
	_cue(at.call(LANDING), func(): _end_landing(true))
	_cue(at.call(LANDING + 0.4), func():
		_light_mode = "dock-warn"
		Sfx.play("dockWarn"))
	_cue(at.call(LANDING + 1.95), func():
		_light_mode = "docked"
		_light_t = 0.0
		Sfx.play("dock"))
	_cue(at.call(FLIGHT + 0.2), func():
		_ship_place.visible = false
		_light_mode = ""
		queue_free())


func _landing_step() -> void:
	var ark: Sprite2D = main._layer["ark"]
	_light_t += get_process_delta_time()
	# The ark shudders while it warns (from 1.4 s into the warning), jolts as it lets go, dips as it catches.
	var shake := 0.0
	if _light_mode == "warn" and t > 2.2:
		shake = 0.5 if int(t * 20.0) % 2 == 0 else -0.5
	ark.offset.x = shake
	if _light_mode == "eject":
		var k := _light_t / 0.7
		ark.offset.y = -2.0 * sin(clampf(k / 0.3, 0.0, 1.0) * PI) if k < 1.0 else 0.0
	elif _light_mode == "docked":
		var k := _light_t / 1.4
		ark.offset.y = 1.0 * sin(clampf(k / 0.4, 0.0, 1.0) * PI) if k < 1.0 else 0.0
	var l := t - LAUNCH
	if l < 0.0:
		return
	var f := l / FLIGHT
	var g := minf(l / LANDING, 1.0)
	_ship_place.position = Vector2(Keyframes.value("shuttle-fly", "x", f), Keyframes.value("shuttle-fly", "y", f))
	_ship_place.scale = Vector2(Keyframes.value("shuttle-fly", "sx", f), Keyframes.value("shuttle-fly", "sy", f))
	_ship_place.modulate.a = Keyframes.value("shuttle-fly", "opacity", f)
	var flip := Keyframes.value("shuttle-pitch", "sx", f)
	var rot := Keyframes.value("shuttle-pitch", "rot", f)
	_ship.scale = Vector2(flip, 1)
	# CSS's scaleX(-1) rotate(r) is Godot's rotation -r after the flip.
	_ship.rotation_degrees = -rot if flip < 0.0 else rot
	_hatch.modulate.a = Keyframes.value("shuttle-hatch", "opacity", g)
	_beam.modulate.a = Keyframes.value("shuttle-beam", "opacity", g)
	_ramp.scale.x = maxf(0.001, Keyframes.value("shuttle-ramp", "sx", g))
	if _ship_place.visible and _ship_place.modulate.a > 0.0:
		_ship_speck()
	if g >= 1.0:
		return
	# The angler: out of the hatch, along the pier with the bucket, setting it down (a crouch), on to their spot.
	var angler: Angler = main.angler
	var a := Keyframes.value("disembark", "opacity", g)
	angler.visible = a > 0.0
	if g < 0.667:
		angler.position.x = Keyframes.value("disembark", "x", g) + 2.0
		angler.walking = (l > 3.94 and l < 5.45)
		angler.facing_left = true
		angler.crouch = Keyframes.value("disembark-crouch", "y", g)
	var bucket: Sprite2D = main._layer["bucket"]
	bucket.visible = Keyframes.value("bucket-carry", "opacity", g) > 0.0
	# Carried until it's set down (the crouch), the hand on its handle.
	if angler.crouch >= 1.0:
		angler.set_meta("bucket_down", true)
	angler.carrying = bucket.visible and g < 0.667 and angler.visible and not angler.has_meta("bucket_down")
	bucket.position = Vector2(Keyframes.value("bucket-carry", "x", g), Keyframes.value("bucket-carry", "y", g))
	if g >= 0.667 and not angler.has_meta("homeward"):
		angler.set_meta("homeward", true)
		angler.crouch = 0.0
		angler.walk_to(Angler.HOME_X)


func _end_landing(natural: bool) -> void:
	if phase != "launch":
		return
	phase = "landed"
	_hint_k = 0.0
	var angler: Angler = main.angler
	angler.carrying = false
	if not natural:
		# Skipped: the shuttle goes now, the angler and the bucket are in their places, the music starts.
		_ship_place.visible = false
		_light_mode = ""
		main._layer["ark"].offset = Vector2.ZERO
		_cues.clear()
		main.landing_music()
		angler.visible = true
		angler.crouch = 0.0
		angler.position.x = Angler.HOME_X
		angler.facing_left = false
		main._layer["bucket"].visible = true
		main._layer["bucket"].position = Vector2.ZERO
		finished.emit()
		queue_free.call_deferred()
		return
	angler.remove_meta("homeward")
	finished.emit()


# --- the shuttle -------------------------------------------------------------------------------------


func _build_shuttle() -> void:
	_ship_place = Node2D.new()
	_ship_place.visible = false
	main.add_child(_ship_place)
	main.move_child(_ship_place, main.get_children().find(main._layer["pier"]))
	_ship = Node2D.new()
	_ship.position = SHIP_MID
	_ship_place.add_child(_ship)
	var layer := func(name: String, parent: Node2D, at: Vector2) -> Sprite2D:
		var s := Sprite2D.new()
		s.texture = load("res://art/opening/shuttle_%s.png" % name)
		s.centered = false
		s.offset = Vector2(-18, -38)
		s.scale = Vector2(0.5, 0.5)
		s.position = at
		# It shrinks and grows by fractions of a pixel in flight: smooth, as the prototype does.
		s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		parent.add_child(s)
		return s
	_beam = layer.call("beam", _ship, -SHIP_MID)
	# A soft glow round it, as the prototype's drop-shadow(0 0 2px var(--ark-glow)).
	for i in 8:
		var halo: Sprite2D = layer.call("body", _ship, -SHIP_MID + Vector2.from_angle(i * TAU / 8.0) * 0.8)
		halo.modulate = Color(0.66, 0.96, 0.89, 0.22)
	layer.call("body", _ship, -SHIP_MID)
	_hatch = layer.call("hatch", _ship, -SHIP_MID)
	_ramp = Node2D.new()
	_ramp.position = RAMP_PIVOT - SHIP_MID
	_ship.add_child(_ramp)
	layer.call("ramp", _ramp, -RAMP_PIVOT)


## The shuttle's trail (hooks.js shuttleTrail): a speck at the engine's core every other frame once the ship has
## moved a third of a speck, sized to the flame (10 scene units at full size, at least 2.5).
func _ship_speck() -> void:
	_trail_frame += 1
	if _trail_frame % 2 != 0:
		return
	var c: Vector2 = _ship_place.transform * (_ship.transform * (FLAME - SHIP_MID))
	var size := maxf(2.5, 10.0 * absf(_ship_place.scale.x))
	if _trail_last != Vector2.INF and c.distance_to(_trail_last) <= size * 0.35:
		return
	_trail_last = c
	_ship_trail.append({"p": c, "life": 0.0, "max": 2.2, "w": size})


# --- specks of light, the bay light, the light down to Launch shuttle ----------------------------------


func _speck(at: Vector3, k: float) -> void:
	var p := Vector2(at.x + randf_range(-0.5, 0.5) * ARK_BB.size.x * k * 0.45, at.y + randf_range(-1, 1))
	_specks.append({"p": p, "life": 0.0, "max": randf_range(1.3, 2.2), "w": 2.0 if randf() < 0.3 else 1.0})


func _specks_step(delta: float) -> void:
	for list in [_specks, _ship_trail]:
		for s in list:
			s["life"] += delta
		var keep: Array = list.filter(func(s): return s["life"] < s["max"])
		list.clear()
		list.append_array(keep)


func _draw_specks() -> void:
	for s in _specks:
		var a: float = 0.9 * (1.0 - s["life"] / s["max"])
		_trail.draw_rect(Rect2(s["p"].round(), Vector2(s["w"], s["w"])), Color(0.86, 0.92, 1.0, a))
	# Warm from the engine, cooling to the ark's glow by 30% of the way, fading and shrinking to a quarter
	# (style.css trail-fade, ease-out).
	var warm := Palette.GOLD
	var glow := Color(0.66, 0.96, 0.89)
	for s in _ship_trail:
		var k: float = s["life"] / s["max"]
		var e := 1.0 - pow(1.0 - k, 2.0)
		var col := warm.lerp(glow, minf(1.0, e / 0.3))
		col.a = lerpf(0.85, 0.6, e / 0.3) if e < 0.3 else lerpf(0.6, 0.0, (e - 0.3) / 0.7)
		var w: float = s["w"] * (1.0 if e < 0.3 else lerpf(1.0, 0.25, (e - 0.3) / 0.7))
		_trail.draw_rect(Rect2(s["p"] - Vector2(w, w) / 2.0, Vector2(w, w)), col)


func _draw_light() -> void:
	var c := Palette.GOLD
	match _light_mode:
		"warn":
			c = Palette.WARN if int(t / 0.21) % 2 == 0 else Palette.REED_HEAD
		"dock-warn":
			c = Palette.WARN if int(t / 0.3) % 2 == 0 else Palette.REED_HEAD
		"eject":
			c = Color.WHITE.lerp(Palette.GOLD, clampf(_light_t / 0.7, 0.0, 1.0))
		"docked":
			c = Palette.CREAM.lerp(Palette.GOLD, clampf(_light_t / 1.4, 0.0, 1.0))
		_:
			return
	var ark: Sprite2D = main._layer["ark"]
	var at: Vector2 = ARK_LIGHT + ark.position + ark.offset
	_light.draw_rect(Rect2(at.round(), Vector2(1, 1)), c)
	if c.v > 0.6:
		_light.draw_rect(Rect2(at.round() - Vector2(1, 1), Vector2(3, 3)), Color(c, 0.3))


func _draw_cone() -> void:
	if _cone_k <= 0.0:
		return
	# The ark's light opening down from its bay to Launch shuttle.
	var ark: Sprite2D = main._layer["ark"]
	var top: Vector2 = ARK_LIGHT + ark.position
	var h: float = (72.0 - top.y + 2.0) * _cone_k
	var w := 44.0 * _cone_k
	var pts := PackedVector2Array([top + Vector2(-1, 0), top + Vector2(1, 0), top + Vector2(w / 2.0, h), top + Vector2(-w / 2.0, h)])
	_cone.draw_colored_polygon(pts, Color(0.86, 0.84, 1.0, 0.22))


# --- the UI: the buttons, the line, the skip hint, holding to skip -----------------------------------


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	_ui = Control.new()
	_ui.theme = main._theme
	_ui.size = Vector2(320, 180)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_ui)
	_cone = Node2D.new()
	_cone.draw.connect(_draw_cone)
	main.add_child(_cone)
	main.move_child(_cone, main.get_children().find(main._layer["pier"]))
	for i in 2:
		var l := Label.new()
		l.text = ["In a galaxy", "a considerable distance away..."][i]
		l.add_theme_font_size_override("font_size", 16)
		l.add_theme_color_override("font_color", C_TEXT)
		l.add_theme_color_override("font_shadow_color", Palette.SHADOW)
		l.add_theme_constant_override("shadow_offset_y", 1)
		l.add_theme_constant_override("shadow_offset_x", 0)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.size = Vector2(320, 14)
		l.position = Vector2(0, 92 + i * 16)
		l.modulate.a = 0.0
		_ui.add_child(l)
		_lines.append(l)
	_begin = _gate_button("Begin", _on_begin)
	_begin.position = Vector2(160 - _begin.size.x / 2.0, 120)
	_launch = _gate_button("Launch shuttle", _on_launch)
	_launch.position = Vector2(ARK_LIGHT.x - _launch.size.x / 2.0, 72)
	_launch.visible = false
	_hint = Control.new()
	_hint.draw.connect(_draw_hint)
	_hint.size = Vector2(320, 180)
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_hint)


func _gate_button(text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	var bg := Palette.GOOD
	for s in ["normal", "hover", "pressed", "focus"]:
		var box := StyleBoxFlat.new()
		box.bg_color = bg if s != "pressed" else bg.darkened(0.15)
		box.border_color = Palette.INK if s in ["hover", "focus"] else bg.darkened(0.35)
		box.set_border_width_all(1)
		box.content_margin_left = 7
		box.content_margin_right = 7
		box.content_margin_top = 2
		box.content_margin_bottom = 2
		b.add_theme_stylebox_override(s, box)
	for c in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
		b.add_theme_color_override(c, Palette.SHADOW)
	b.pressed.connect(on_press)
	_ui.add_child(b)
	b.size = b.get_combined_minimum_size()
	return b


func _hint_step(delta: float) -> void:
	if _hint_k > 0.0 and _hint_k < 1.0:
		_hint_k = minf(1.0, _hint_k + delta / 1.5)
	_hint.queue_redraw()
	if _hold_since >= 0.0 and t - _hold_since >= HOLD:
		_hold_since = -1.0
		_swallow = true
		if phase == "space":
			_end_space(true)
		elif phase == "launch":
			_end_landing(false)


func _draw_hint() -> void:
	if _hint_k <= 0.0 and _hold_since < 0.0:
		return
	var font: Font = main._theme.default_font
	# (Holding before the hint is up still skips, and shows it.)
	var a := maxf(_hint_k, 1.0 if _hold_since >= 0.0 else 0.0) * 0.8
	var c := Vector2(232, 172)
	_hint.draw_arc(c, 4.0, 0.0, TAU, 20, Color(1, 1, 1, 0.25 * a), 1.0)
	if _hold_since >= 0.0:
		var k := clampf((t - _hold_since) / HOLD, 0.0, 1.0)
		_hint.draw_arc(c, 4.0, -PI / 2.0, -PI / 2.0 + TAU * k, 20, Color(0.62, 0.96, 0.84, a), 1.0)
	_hint.draw_string(font, Vector2(240, 175), "Hold any key to skip", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.85, 0.83, 1.0, a))


func _input(event: InputEvent) -> void:
	var down := false
	var key := ""
	if event is InputEventKey and not event.echo:
		if event.is_action("pause"):
			return
		key = "k%d" % event.physical_keycode
		down = event.pressed
	elif event is InputEventMouseButton:
		key = "m%d" % event.button_index
		down = event.pressed
	elif event is InputEventJoypadButton:
		key = "j%d" % event.button_index
		down = event.pressed
	else:
		return
	if down:
		_held[key] = true
	else:
		_held.erase(key)
	if _swallow:
		# After a skip, nothing reaches the game until every key is let go.
		get_viewport().set_input_as_handled()
		if _held.is_empty():
			_swallow = false
		return
	if phase in ["space", "launch"]:
		# Holding anything (a hold begun after Begin's own press) skips; its presses go no further.
		if down and _hold_since < 0.0:
			_hold_since = t
		elif _held.is_empty():
			_hold_since = -1.0
		get_viewport().set_input_as_handled()


static func _ease(k: float) -> float:
	return 2.0 * k * k if k < 0.5 else 1.0 - pow(-2.0 * k + 2.0, 2.0) / 2.0


static func _io(k: float) -> float:
	return k * k * (3.0 - 2.0 * k)
