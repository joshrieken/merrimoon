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
## it down and walks to their spot; the shuttle flies home into the ark. Holding Space or Enter (or the mouse) skips.
## Runs on its own clock in _process, so the pause menu stops it. Emits `finished`.

signal finished

# The prototype's timings (hooks.js), in seconds.
const STARS := 8.0
const DRIFT := 11.0  # (Owner, 2026-12-09: a shorter wait before it heads down; was 16.)
const PAN := 16.0
const PAN_AT := STARS + DRIFT + 0.4
const FROM := -620.0
const HOLD := 0.7
## The opening line ("You're okay. Up you get."): the dark alone this long, then it fades in over
## BEGIN_FADE.
const BEGIN_WAIT := 1.5
const BEGIN_FADE := 3.0
## The line alone before Rise starts coming in, and how slowly it comes.
const LINE_ALONE := 2.5
const BUTTON_FADE := 4.0
## Rise and the lines over it fading out together once it's pressed.
const BEGIN_OUT := 2.0
## Getting out of bed is hard (owner, 2026-12-10): Rise is held, not pressed. It fills like a sunrise over RISE_SECS
## of holding, trembling with the effort; let go and it sinks back over RISE_SINK (slower), never all at once. A tap
## lifts it a little (RISE_TAP), so the fill shows what to do.
const RISE_SECS := 2.4
const RISE_SINK := 4.0
const RISE_TAP := 0.06
## Its notes, a smidge melancholy (owner, 2026-12-10): each quarter climbs a minor scale (root, minor third, fourth),
## and the top lands on a low, quiet minor chord rather than a jingle. Pitch ratios.
const RISE_NOTES: Array[float] = [0.8, 0.952, 1.068]
const RISE_CHORD: Array[float] = [0.6, 0.713, 0.899]
const LAUNCH := 3.5
const LANDING := 9.0
const FLIGHT := 11.0
# The ark: its art's bounds (scene units), its parked place, and how big it is out in space.
const ARK_BB := Rect2(0, -4.125, 34.125, 14.375)
const ARK_PARKED := Vector2(80, 50)
## The big ark's art: pixels to a scene unit (art/src/opening_ark.aseprite).
const ARK_PX := 5.0
const ARK_SCALE := 0.5
## Parked over the lake, the ark sits back in the sky (owner, 2026-12-10: crisp, it looked pasted on): softened
## this many frame pixels and this much of the sky's color over it (shaders/ark.gdshader), coming in gently over
## the pan down, so there's no moment it changes.
const ARK_SOFT := 0.5
const ARK_HAZE := 0.22
## The bay light under the ark's middle: x 88.5, where the big ark's hull and its lamp are centered as parked
## (owner, 2026-12-10: the light down to Launch shuttle sat half a pixel left of it).
const ARK_LIGHT := Vector2(88.5, 54)
# The shuttle's frame: art at twice size with its origin at (18, 38); the ship turns about its middle.
const C_TEXT := Palette.INK
const ARK_SHADER := preload("res://shaders/ark.gdshader")
const DAY_NIGHT := preload("res://shaders/day_night.gdshader")
## Coming out of the dark: from black to a silhouette over SILHOUETTE s after the stars, then the sunlight
## sweeping across it over SUNRISE s.
const SILHOUETTE := 4.0
const SUNRISE := 10.0
## Rise's inside: the gap between its sun and its words, the room above and below the pair, and a nudge (the
## label's box has room under the letters that the eye doesn't count; measured from a render).
const BEGIN_GAP := 0
const BEGIN_PAD := 4
const BEGIN_NUDGE := 1
## The word moved a quarter pixel right (measured from a render, 2026-12-10): the label centers its advance, not its
## ink, and "Rise" sat a screen pixel left of the sun, which is exactly centered. (In a Node2D: a control's place is
## rounded to whole pixels.)
const BEGIN_WORD_X := 0.25

var main: Node2D
var _hum_fade: Tween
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
var _shuttle: Shuttle
var _light: Node2D
var _light_mode := ""
var _light_t := 0.0
var _ui: Control
var _lines: Array = []
var _begin: Button
var _begin_lines: Array[Label] = []
## The lines and Rise fading in (killed on Begin).
var _begin_in: Tween
## How far up Rise is held (0 to 1), and whether it's held now.
var _rise_k := 0.0
var _rise_held := false
var _rise_fill: Control
## Showing it's held (owner, 2026-12-10: "in case the player can't figure it out"): after RISE_TAPS quick presses let
## go before RISE_QUICK s, a small tag under Rise, "Hold to rise", its ring filling with the hold, as the skip hint's.
const RISE_TAPS := 2
const RISE_QUICK := 0.5
var _rise_taps := 0
var _rise_down_at := -1.0
var _rise_hint: Control
var _rise_hint_k := 0.0
## Up at last: rays of sunrise bursting out from Rise, and how long ago (-1 before).
var _burst: Node2D
var _burst_t := -1.0
var _far_up: Sprite2D
## The pan's depth and arrival (PanArrival), from the pan's first frame.
var _arrival: PanArrival
## Over the lake sky's top rows while the view comes down: the space's own dark fading into it, so no edge shows.
var _seam: Node2D
## The bottom of space by night and by day, which the seam blends into the lake's sky.
var _seam_colors: Array[Color] = [Color.BLACK, Color.BLACK]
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
	_big = minf(ARK_PX, floorf(minf(0.8 * 320.0 / ARK_BB.size.x, 0.4 * 180.0 / ARK_BB.size.y)))
	# Space, above the lake: the dark, the far stars, the galaxy's glow (the lake's own stars are main's layer),
	# and by day the dusk overhead (the prototype's light theme): the dark deepening into the day sky all the way
	# down, with high wisps of cloud lit pink and the evening star.
	for n: String in ["base", "far", "glow", "dusk"]:
		var s := Sprite2D.new()
		s.texture = load("res://art/opening/space_%s.png" % ("dusk_day" if n == "dusk" else n))
		s.centered = false
		s.position = Vector2(0, FROM)
		if n == "base" or n == "glow":
			# By day the dark deepens into the dusk, and the Milky Way thins out before the lit sky (none there).
			var m := ShaderMaterial.new()
			m.shader = DAY_NIGHT
			m.set_shader_parameter("day_tex", load("res://art/opening/space_%s_day.png" % n))
			DayNight.follow(m)
			s.material = m
		if n == "far":
			# The far stars twinkle as the lake's do; by day only where the dusk is still dark (none in the lit sky,
			# like the lake's).
			var fm := ShaderMaterial.new()
			fm.shader = DAY_NIGHT
			fm.set_shader_parameter("day_tex", load("res://art/opening/space_far_day.png"))
			DayNight.follow(fm)
			fm.set_shader_parameter("wrap", true)
			fm.set_shader_parameter("twinkle", Settings.motion_ok())
			s.material = fm
		if n != "base" and n != "dusk":
			s.modulate.a = 0.0
		add_child(s)
		_space[n] = s
	DayNight.shown.connect(_on_day_shown)
	DayNight.locked = true
	_on_day_shown(DayNight.k)
	main.move_child(self, 0)
	# The big ark, drawn over the space and the lake's sky: its space look fading into the night's.
	_trail = Node2D.new()
	_trail.draw.connect(_draw_specks)
	main.add_child(_trail)
	_ark = Node2D.new()
	main.add_child(_ark)
	for look: String in ["night", "space"]:
		var s := Sprite2D.new()
		s.texture = load("res://art/opening/ark_big_%s.png" % look)
		s.centered = false
		# Drawn at ARK_PX pixels to a unit, so at its biggest (_big) it's shown pixel for pixel.
		s.offset = Vector2(-5, -25)
		s.scale = Vector2.ONE / ARK_PX
		# (Averaged as it shrinks, as ArkLook's on the lake, so the hand-over doesn't change its look.)
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
		s.position = -(ARK_BB.position + ARK_BB.size / 2.0)
		var m := ShaderMaterial.new()
		m.shader = ARK_SHADER
		if look == "night":
			# (By day its day look, as ArkLook's on the lake, which takes over from it exactly where it parks.)
			m.set_shader_parameter("day_tex", ArkLook.DAY)
			DayNight.follow(m)
		s.material = m
		_ark.add_child(s)
		if look == "space":
			_ark_space = s
		else:
			_ark_night = s
	_ark.modulate = Color.BLACK
	_sun(0.0)
	# The trail under the lake's ark as well as the big one (over it, its haze washed the ark out for the frames
	# after the hand-over; owner, 2026-12-09: a flash as it settles).
	main.move_child(_trail, main._layer["ark"].get_index())
	main.move_child(_ark, main._layer["ark"].get_index() + 1)
	main._layer["ark"].visible = false
	_light = Node2D.new()
	_light.draw.connect(_draw_light)
	main.add_child(_light)
	main.move_child(_light, main.get_children().find(main._layer["ark"]) + 1)
	_build_shuttle()
	_build_ui()
	# Out in space the lake isn't heard yet.
	Ambience.begin(0.0)
	_hum = AudioStreamPlayer.new()
	_hum.stream = load("res://audio/sfx/spaceHum.ogg")
	_hum.stream.loop = true
	_hum.bus = "Ambience"
	_hum.volume_db = -60.0
	add_child(_hum)
	main.angler.visible = false
	main._layer["bucket"].visible = false
	# The tackle box comes off the shuttle with the bucket (Travel.disembark), hidden till then.
	main.home.tackle_out = true
	main.home.tackle_node().visible = false
	main.camera.position.y = FROM
	_ark_at(0.0, FROM, 0.0, Vector2.ZERO, 0.0)
	_seam = Node2D.new()
	_seam.draw.connect(_draw_seam)
	main.add_child(_seam)
	# Over the lake's sky layer, under its galaxy, which runs on unbroken from the space glow's band above it.
	main.move_child(_seam, main._layer["galaxy"].get_index())
	for look: int in 2:
		var base: Image = (
			(
				(
					(_space["base"].material as ShaderMaterial).get_shader_parameter("day_tex") as Texture2D
					if look
					else _space["base"].texture
				)
				as Texture2D
			)
			. get_image()
		)
		_seam_colors[look] = base.get_pixel(base.get_width() / 2, base.get_height() - 1)
	Screen.follow(self, _fit_space)
	main._sky.modulate.a = 0.0
	# A moment of the dark, then the lines fade in one by one, the last staying alone a while, then Rise fades
	# in slowly under it (owner, 2026-12-09). The button takes no press or focus until it's half there.
	var holder := _begin.get_parent() as Node2D
	holder.modulate.a = 0.0
	_begin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tw := create_tween()
	_begin_in = tw
	tw.tween_interval(BEGIN_WAIT)
	for i in _begin_lines.size():
		var l := _begin_lines[i]
		l.modulate.a = 0.0
		tw.tween_property(l, "modulate:a", 1.0, BEGIN_FADE if i == 2 else 2.0).set_trans(Tween.TRANS_SINE)
		tw.tween_interval(LINE_ALONE if i == 2 else 1.5)
	tw.tween_property(holder, "modulate:a", 1.0, BUTTON_FADE).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.parallel().tween_callback(_begin_ready).set_delay(BUTTON_FADE / 2.0)


## The first button takes presses and focus.
func _begin_ready() -> void:
	_begin.mouse_filter = Control.MOUSE_FILTER_STOP
	_begin.grab_focus()


## Space past the picture (a wide or tall screen): the dark's edge colors carried on sideways and up, the far
## stars repeated, the glow's clear edges carried on (as main's lake layers until the art is drawn wider).
## The dusk overhead shows as much as it's day, and the Milky Way is fainter in the lit sky (as the lake's own).
func _on_day_shown(k: float) -> void:
	_space["dusk"].modulate.a = k
	_space["glow"].self_modulate.a = 1.0 - 0.45 * k
	if is_instance_valid(_seam):
		_seam.queue_redraw()


func _exit_tree() -> void:
	DayNight.locked = false


func _fit_space() -> void:
	var r := Screen.rect()
	var top := minf(0.0, r.position.y)
	for n: String in _space:
		var s: Sprite2D = _space[n]
		s.region_enabled = true
		if n == "dusk":
			# The wisps repeat sideways (one runs off each edge), never up into the dark.
			s.region_rect = Rect2(r.position.x, 0, r.size.x, -FROM)
			s.position = Vector2(r.position.x, FROM)
			s.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
			continue
		if n == "far":
			# The far stars repeat sideways and, over a taller screen, mirror upward (a child, so it fades with them).
			s.region_rect = Rect2(r.position.x, 0, r.size.x, -FROM)
			s.position = Vector2(r.position.x, FROM)
			s.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
			if _far_up == null:
				_far_up = Sprite2D.new()
				_far_up.texture = s.texture
				_far_up.centered = false
				_far_up.flip_v = true
				_far_up.region_enabled = true
				_far_up.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
				_far_up.use_parent_material = true
				s.add_child(_far_up)
			_far_up.visible = top < 0.0
			_far_up.region_rect = Rect2(r.position.x, 0, r.size.x, -top)
			_far_up.position = Vector2(0, top)
			continue
		s.region_rect = Rect2(r.position.x, top, r.size.x, -FROM - top)
		s.position = Vector2(r.position.x, FROM + top)
		s.texture_repeat = CanvasItem.TEXTURE_REPEAT_DISABLED


# --- the clock and its cues ---------------------------------------------------------------------------


func _process(delta: float) -> void:
	t += delta
	while not _cues.is_empty() and _cues[0][0] <= t:
		var c: Array = _cues.pop_front()
		c[1].call()
	match phase:
		"begin":
			_rise_step(delta)
		"space":
			_space_step()
		"gate":
			# The light opens down a moment after the view settles; the button fades in under it.
			if t > 1.5:
				_cone_k = minf(1.0, _cone_k + delta / 2.0)
			_launch.modulate.a = clampf((_cone_k - 0.4) / 0.6, 0.0, 1.0)
		"launch":
			_ark_step()
			_landing_step()
		"landed":
			_ark_step()
	# A gentle float, smooth (a control snaps to whole pixels, its holder doesn't: see _gate_button).
	var float_y := sin(t * 2.4) * 1.0
	if _begin.visible:
		_begin.get_parent().position.y = float_y
		# Straining while it's held, more as it nears the top; easing still when let go (never a snap).
		var strain := 0.0
		if _rise_held and Settings.motion_ok():
			strain = sin(t * 26.0) * 0.5 * (0.4 + 0.6 * _rise_k)
		var hx: float = _begin.get_parent().position.x
		_begin.get_parent().position.x = lerpf(hx, strain, 1.0 - exp(-delta * 20.0))
	if _launch.visible:
		_launch.get_parent().position.y = float_y
	if _burst_t >= 0.0 and _burst != null:
		_burst_t += delta
		_burst.queue_redraw()
		_rise_fill.queue_redraw()
		if _burst_t > 1.3:
			_burst.queue_free()
			_burst = null
			_burst_t = -1.0
	# The hold hint under Rise eases in once it's needed and out as Rise goes.
	var want := 1.0 if _rise_taps >= RISE_TAPS and phase == "begin" else 0.0
	if _rise_hint_k > 0.0 or want > 0.0:
		_rise_hint_k = move_toward(_rise_hint_k, want, delta / 0.6)
		_rise_hint.queue_redraw()
	_specks_step(delta)
	_hint_step(delta)
	_light.queue_redraw()
	_trail.queue_redraw()
	_cone.queue_redraw()


## Runs `f` when the clock reaches `at` (seconds, the same clock as `t`).
func _cue(at: float, f: Callable) -> void:
	_cues.append([at, f])
	_cues.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])


# --- space: Begin, the stars, the line, the drift, the way down --------------------------------------


## Rise held up (or sinking back); at the top, up you get. A soft rising note at each quarter.
func _rise_step(delta: float) -> void:
	if _begin.mouse_filter == Control.MOUSE_FILTER_IGNORE:
		return
	var was := _rise_k
	if _rise_held:
		_rise_k = minf(1.0, _rise_k + delta / RISE_SECS)
	else:
		_rise_k = maxf(0.0, _rise_k - delta / RISE_SINK)
	if floorf(_rise_k * 4.0) > floorf(was * 4.0) and _rise_k < 1.0:
		Sfx.play("blip", 0.0, RISE_NOTES[int(_rise_k * 4.0) - 1], -14.0)
	_rise_fill.queue_redraw()
	if _rise_k >= 1.0:
		_rise_held = false
		_rise_up()
		_on_begin()


## Up you get (owner, 2026-12-10: "something cool when finished holding"): the button flashes bright and pops, and
## rays of sunrise burst out of it with a few sparks, while it fades as before.
func _rise_up() -> void:
	for i in RISE_CHORD.size():
		# (A soft strum: each note a hair after the last.)
		Sfx.play("blip", i * 0.06, RISE_CHORD[i], -9.0)
	_burst_t = 0.0
	_burst = Node2D.new()
	# (Drawn on the node it's given: a redraw can still come after _burst is let go.)
	_burst.draw.connect(_draw_burst.bind(_burst))
	_ui.add_child(_burst)
	_begin.pivot_offset = _begin.size / 2.0
	if Settings.motion_ok():
		var pop := create_tween()
		pop.tween_property(_begin, "scale", Vector2(1.12, 1.12), 0.12).set_trans(Tween.TRANS_SINE)
		pop.tween_property(_begin, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _draw_burst(on: Node2D) -> void:
	var k := _burst_t / 1.2
	if k >= 1.0 or k < 0.0:
		return
	var mid: Vector2 = (_begin.get_parent() as Node2D).position + _begin.position + _begin.size / 2.0
	var a := 1.0 - k
	var e := 1.0 - pow(1.0 - k, 3.0)
	for i in 16:
		var dir := Vector2.from_angle(i * TAU / 16.0 + 0.1)
		var near := 26.0 + 40.0 * e
		var far := near + (14.0 if i % 2 == 0 else 8.0) * (1.0 - k * 0.5)
		# (Squashed, as the button is wider than tall.)
		var squash := Vector2(1.0, 0.6)
		on.draw_line(mid + dir * near * squash, mid + dir * far * squash, Color(Palette.GOLD, 0.8 * a), 1.0)
	for i in 10:
		var dir := Vector2.from_angle(i * 2.39 + 0.5)
		var at := mid + dir * Vector2(1.0, 0.6) * (20.0 + 70.0 * e * (0.6 + 0.4 * fmod(i * 0.37, 1.0)))
		on.draw_rect(Rect2(at, Vector2(1, 1)), Color(Palette.CREAM, a))


## "Hold to rise" on a dark tag under the button (centered on it), the ring beside it filling with the hold.
func _draw_rise_hint() -> void:
	if _rise_hint_k <= 0.0:
		return
	var a := smoothstep(0.0, 1.0, _rise_hint_k)
	var font: Font = main._theme.default_font
	var label := tr("Hold to rise")
	var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
	var mid := _begin.position.y + _begin.size.y + 10.0
	# The ring, a gap, the words: as one, centered under the button.
	var left := roundf(160.0 - (6.0 + 4.0 + w) / 2.0)
	var c := Vector2(left + 3.0, mid)
	_rise_hint.draw_rect(Rect2(left - 4.0, mid - 6.0, 6.0 + 4.0 + w + 8.0, 12.0), Color(Palette.LABEL_SHADOW, a))
	_rise_hint.draw_arc(c, 3.0, 0.0, TAU, 14, Color(Palette.DIM, a), 1.0)
	if _rise_k > 0.0:
		_rise_hint.draw_arc(c, 3.0, -PI / 2.0, -PI / 2.0 + TAU * _rise_k, 14, Color(Palette.GOOD, a), 1.0)
	var base := mid + UiTheme.CAP_10 / 2.0
	_rise_hint.draw_string(
		font, Vector2(left + 10.0, base), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(Palette.INK, a)
	)


## The light filling Rise from the bottom of its face (rows 1 to h-4: under the outline, above the shade rows).
func _draw_rise() -> void:
	if _rise_k <= 0.0:
		return
	var sz := _begin.size
	var face_h := sz.y - 5.0
	if _burst_t >= 0.0:
		# The flash: the whole face lit, fading back over half a second.
		var f := clampf(1.0 - _burst_t / 0.5, 0.0, 1.0)
		_rise_fill.draw_rect(
			Rect2(2, 1, sz.x - 4, face_h), Color(Palette.CREAM.lerp(Palette.GOLD, 1.0 - f), 0.6 + 0.4 * f)
		)
		return
	var h := face_h * _io(_rise_k)
	_rise_fill.draw_rect(Rect2(2, 1 + face_h - h, sz.x - 4, h), Color(Palette.GOLD, 0.6))
	if h > 0.5:
		_rise_fill.draw_rect(Rect2(2, 1 + face_h - h, sz.x - 4, 1), Color(Palette.CREAM, 0.9))


func _on_begin() -> void:
	Sfx.play("click")
	phase = "space"
	t = 0.0
	# Fades out slowly where it is (owner, 2026-12-09), taking no more presses or focus.
	_begin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_begin.focus_mode = Control.FOCUS_NONE
	_begin.release_focus()
	var out := create_tween()
	out.tween_property(_begin.get_parent(), "modulate:a", 0.0, BEGIN_OUT).set_trans(Tween.TRANS_SINE)
	out.tween_callback(func() -> void: _begin.visible = false)
	# (Whatever was still fading in stops, so nothing comes back after it fades out.)
	if _begin_in and _begin_in.is_valid():
		_begin_in.kill()
	# (The lines fade with it, the same time and curve: owner, 2026-12-09.)
	for l: Label in _begin_lines:
		create_tween().tween_property(l, "modulate:a", 0.0, BEGIN_OUT).set_trans(Tween.TRANS_SINE)
	_hum.play()
	_hum_to(linear_to_db(0.5), 6.0)
	# The stars come out slowly (owner, 2026-12-08: twice the prototype's), still coming as the ark drifts in.
	_fade(_space["far"], 0.8, 10.0)
	_fade(main._layer["stars"], 3.0, 10.0, true)
	_fade(_space["glow"], 6.0, 13.0)
	_cue(STARS, func() -> void: _show_line())
	# The skip hint as soon as Rise has gone (owner, 2026-12-09: not after the stars' wait).
	_cue(BEGIN_OUT, func() -> void: _hint_k = 0.001)
	# The lake's sounds come up on the way down (hooks.js ambientTo), and the hum gives way through the second half.
	_cue(PAN_AT, func() -> void: Ambience.to(Ambience.FULL, PAN, PAN * 0.35))
	_cue(PAN_AT + PAN * 0.3, func() -> void: _hum_to(-60.0, PAN * 0.8))
	# Reduced motion: no way down through space, straight to the lake (hooks.js Intro: view(0)).
	if not Settings.motion_ok():
		_end_space.call_deferred(true)


## The hum eased to `db` over `secs`, the fade before it dropped (owner, 2026-12-10: skipped just after Rise, the
## hum's fade in and the skip's fade out ran together and it kept droning).
func _hum_to(db: float, secs: float) -> void:
	if _hum_fade != null and _hum_fade.is_valid():
		_hum_fade.kill()
	_hum_fade = create_tween()
	_hum_fade.tween_property(_hum, "volume_db", db, secs)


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
	# Out of the dark: from black to a dark silhouette, then into sunlight, the light sweeping across it.
	var b := _io(clampf((t - STARS + 1.0) / SILHOUETTE, 0.0, 1.0))
	_ark.modulate = Color(b, b, b)
	_sun(_io(clampf((t - STARS - SILHOUETTE + 1.5) / SUNRISE, 0.0, 1.0)))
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
	if _arrival == null:
		_arrival = PanArrival.new(main)
		main.add_child(_arrival)
		main.reflect(_ark)
	_arrival.step(k)
	ArkLook.sit_back(_ark_night.material, main, smoothstep(0.25, 1.0, k))
	ArkLook.sit_back(_ark_space.material, main, smoothstep(0.25, 1.0, k))
	# (The lake's sky fill over a taller screen stays out of the way until the view is down: faded in over the
	# moving space it showed its top edge as a band.)
	# The ark leads the way down, a little ahead of the view, on a wide arc out and back, banked into it.
	var e := _ease(minf(1.0, k * 1.08)) * 0.85 + _ease(k) * 0.15
	var settle := 1.0 - _ease(k)
	# (Squared, so it comes to rest as it parks: plain, it stopped dead; owner, 2026-12-09.)
	var swing := pow(sin(k * PI), 2.0) * 320.0 * 0.08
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
	for l: Control in _lines:
		if l.modulate.a > 0.0:
			l.modulate.a = minf(l.modulate.a, pow(1.0 - minf(1.0, k / 0.7), 1.25))
	if k >= 1.0:
		_end_space(false)


## Where the ark is, from e (0: big near the top of the screen; 1: parked) and how far in from the side it has
## drifted (d), with the view at view_y; `off` nudges it, `tilt` banks it. Returns (x, y, scale) as a Vector3.
func _ark_at(e: float, view_y: float, d: float, off: Vector2, tilt: float) -> Vector3:
	var sx := 160.0 - (ARK_BB.position.x + ARK_BB.size.x / 2.0) * _big + (1.0 - d) * 320.0 * 0.9
	# Its top 6 px under the screen's top: its thrusters' glow clears the line under it (y 92).
	var sy := 6.0 - ARK_BB.position.y * _big + (1.0 - d) * 180.0 * 0.06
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


## How lit the ark is: 0 in shadow, 1 in full light.
func _sun(k: float) -> void:
	for s: Sprite2D in [_ark_night, _ark_space]:
		(s.material as ShaderMaterial).set_shader_parameter("sun", k)


## How much of the space look the ark still has (1 out in space, 0 its own).
func _look(k: float) -> void:
	_ark_space.modulate.a = k


func _draw_seam() -> void:
	var r := Screen.rect()
	# (The day color in the day's light, as the shader grades the space above it: ungraded, Morning showed a hard
	# line where space met the lake's sky; owner, 2026-12-09.)
	var color := _seam_colors[0].lerp(DayNight.graded(_seam_colors[1]), DayNight.k)
	var clear := Color(color, 0.0)
	_seam.draw_polygon(
		PackedVector2Array(
			[Vector2(r.position.x, 0), Vector2(r.end.x, 0), Vector2(r.end.x, 40), Vector2(r.position.x, 40)]
		),
		PackedColorArray([color, color, clear, clear])
	)


## Debug (F2 in the overlay; owner, 2026-12-09): straight past Begin and the words in space to Launch shuttle.
func skip_to_launch() -> void:
	if phase == "begin":
		_on_begin()
	_end_space(true)
	# (Launch shuttle up at once, not after the light opens.)
	t = 1.5
	_cone_k = 1.0


func _end_space(skipped: bool) -> void:
	if phase != "space":
		return
	main.camera.position.y = 0.0
	if is_instance_valid(_arrival):
		_arrival.land()
	for n: String in ["far", "glow"]:
		_space[n].modulate.a = 1.0
	main._layer["stars"].modulate.a = 1.0
	DayNight.locked = false
	# The blend of space into the lake's sky stays all the way down, then clears once the view has settled.
	var seam := _seam
	if skipped:
		seam.queue_free()
		main._sky.modulate.a = 1.0
	else:
		var fade := create_tween()
		fade.tween_property(seam, "modulate:a", 0.0, 1.4)
		fade.parallel().tween_property(main._sky, "modulate:a", 1.0, 1.4)
		fade.tween_callback(seam.queue_free)
	_ark.visible = false
	main._layer["ark"].visible = true
	main.ark_still_at = main._t
	# Its bob starts from its place this frame (main had already moved it by the old clock: it jumped a pixel).
	main._layer["ark"].position.y = 0.0
	main.reflect(null)
	_hum_to(-60.0, 0.6 if skipped else 2.0)
	Ambience.to(Ambience.FULL, 1.0 if skipped else 2.0)
	# Skipped: the words and Rise gone at once, even mid-fade (owner, 2026-12-09); else the lines fade.
	for l: Control in _lines:
		if skipped:
			l.visible = false
		else:
			create_tween().tween_property(l, "modulate:a", 0.0, 0.5)
	if skipped:
		_begin.visible = false
		for l: Label in _begin_lines:
			l.visible = false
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
	# Reduced motion: no shuttle flight, the angler is set down at once (hooks.js: enter()).
	if not Settings.motion_ok():
		_end_landing.call_deferred(false)
		return
	create_tween().tween_property(self, "_cone_k", 0.0, 0.6)
	_hint_k = 0.001
	_cue(
		0.8,
		func() -> void:
			_light_mode = "warn"
			# (Once: the jingle is 2.4 s, playing out over the doors parting.)
			Sfx.play("bayWarn")
	)
	# The bay doors part under the ark while it warns (Bay; the shuttle drops out through them).
	_cue(2.6, func() -> void: Bay.of(main).to(1.0, 0.8))
	_cue(
		LAUNCH,
		func() -> void:
			_light_mode = "eject"
			_light_t = 0.0
			Sfx.play("eject")
			Sfx.play("shuttleIn", 0.0, 0.0, -9.0)
			_shuttle.fly("land")
	)
	var at := func(s: float) -> float: return LAUNCH + s
	_cue(
		at.call(3.0),
		func() -> void:
			Sfx.play("hover")
			Sfx.play("hatch")
	)
	_cue(at.call(3.25), func() -> void: Sfx.play("ramp"))
	# The music as the angler steps off onto the pier (owner, 2026-12-08: a bit sooner than standing ready); on a
	# first visit it waits for Odile's hello.
	_cue(
		at.call(3.94),
		func() -> void:
			if main.heard_hello():
				Music.begin()
	)
	_cue(at.call(5.5), func() -> void: Sfx.play("ramp"))
	_cue(at.call(5.75), func() -> void: Sfx.play("bucketDown"))
	_cue(at.call(6.15), func() -> void: Sfx.play("hatch"))
	# Its lift-off sound only when it lifts off now; held on the pier for Odile's call, it plays at its real lift-off
	# (owner, 2026-12-09).
	_cue(
		at.call(7.05),
		func() -> void:
			if is_instance_valid(_shuttle) and not _shuttle.held:
				Sfx.play("shuttleOut")
	)
	# Odile's first call still to come: the shuttle shuts up while it's still on the pier (its own flight lifts off at
	# 7.2 s) and waits there through the call (owner, 2026-12-09: it flew off and warped back when held later).
	_cue(
		at.call(6.9),
		func() -> void:
			if not main.heard_hello():
				_shuttle.shut_and_wait()
	)
	_cue(at.call(LANDING), func() -> void: _end_landing(true))
	# The ark's docking warning and the dock only for a shuttle that's coming back now; one held on the pier for
	# Odile's call is still down there (owner, 2026-12-09: "the ark warning still played while the shuttle was down
	# there").
	_cue(
		at.call(LANDING + 0.4),
		func() -> void:
			if is_instance_valid(_shuttle) and not _shuttle.held:
				_light_mode = "dock-warn"
				Sfx.play("dockWarn")
	)
	_cue(
		at.call(LANDING + 1.95),
		func() -> void:
			if is_instance_valid(_shuttle) and not _shuttle.held:
				_light_mode = "docked"
				_light_t = 0.0
				Sfx.play("dock")
	)
	_cue(
		at.call(FLIGHT + 0.2),
		func() -> void:
			_light_mode = ""
			if not _shuttle.held:
				_shuttle.queue_free()
			queue_free()
	)


## The ark while the shuttle is out: its shudder, jolt and dip, and its bay light's clock.
func _ark_step() -> void:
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


func _landing_step() -> void:
	var l := t - LAUNCH
	if l < 0.0:
		return
	var g := minf(l / LANDING, 1.0)
	if g >= 1.0:
		return
	Travel.disembark(main, g, l > 3.94 and l < 5.45)


func _end_landing(natural: bool) -> void:
	if phase != "launch":
		return
	phase = "landed"
	_hint_k = 0.0
	var angler: Angler = main.angler
	angler.carrying = false
	angler.crouch = 0.0
	if not natural:
		# Skipped: the angler and the bucket are in their places, and the shuttle draws its ramp in,
		# shuts its doors and flies back up (owner, 2026-12-08), gone once it's away.
		# (Nothing left of the launch: the alarm and the shuttle's sounds cut, the bay shut; owner, 2026-12-09.)
		Sfx.cut()
		Bay.of(main).stop()
		var ship := _shuttle
		_shuttle.flown.connect(ship.queue_free)
		if main.heard_hello():
			_shuttle.fly("leave")
		else:
			# (Waiting through Odile's first call, as when the landing plays out.)
			if not _shuttle.held:
				_shuttle.shut_and_wait()
			main.parked_shuttle = _shuttle
		_light_mode = ""
		main._layer["ark"].offset = Vector2.ZERO
		_cues.clear()
		angler.visible = true
		angler.crouch = 0.0
		angler.position.x = Angler.HOME_X
		angler.facing_left = false
		main._layer["bucket"].visible = true
		main._layer["bucket"].position = Vector2.ZERO
		main.home.tackle_node().visible = true
		main.home.tackle_node().position = Vector2.ZERO
		finished.emit()
		queue_free.call_deferred()
		return
	if _shuttle.held:
		# Parked on the pier through Odile's first call; main sends it off once she hangs up (owner, 2026-12-09).
		main.parked_shuttle = _shuttle
		_shuttle.flown.connect(_shuttle.queue_free)
	finished.emit()


# --- the shuttle -------------------------------------------------------------------------------------


func _build_shuttle() -> void:
	_shuttle = Shuttle.new()
	_shuttle.place_in(main)


# --- specks of light, the bay light, the light down to Launch shuttle ----------------------------------


func _speck(at: Vector3, k: float) -> void:
	var p := Vector2(at.x + randf_range(-0.5, 0.5) * ARK_BB.size.x * k * 0.45, at.y + randf_range(-1, 1))
	_specks.append({"p": p, "life": 0.0, "max": randf_range(1.3, 2.2), "w": 2.0 if randf() < 0.3 else 1.0})


func _specks_step(delta: float) -> void:
	for s: Dictionary in _specks:
		s["life"] += delta
	_specks = _specks.filter(func(s: Dictionary) -> bool: return s["life"] < s["max"])


func _draw_specks() -> void:
	for s: Dictionary in _specks:
		var a: float = 0.9 * (1.0 - s["life"] / s["max"])
		_trail.draw_rect(Rect2(s["p"].round(), Vector2(s["w"], s["w"])), Color(Palette.SKY_TRAIL, a))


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
	# (Not rounded: it rides the ark's bob, which glides.)
	_light.draw_rect(Rect2(at, Vector2(1, 1)), c)
	if c.v > 0.6:
		_light.draw_rect(Rect2(at - Vector2(1, 1), Vector2(3, 3)), Color(c, 0.3))


func _draw_cone() -> void:
	if _cone_k <= 0.0:
		return
	# The ark's light opening down from its bay to Launch shuttle.
	var ark: Sprite2D = main._layer["ark"]
	var top: Vector2 = ARK_LIGHT + ark.position
	var h: float = (72.0 - top.y + 2.0) * _cone_k
	var w := 44.0 * _cone_k
	var pts := PackedVector2Array(
		[top + Vector2(-1, 0), top + Vector2(1, 0), top + Vector2(w / 2.0, h), top + Vector2(-w / 2.0, h)]
	)
	_cone.draw_colored_polygon(pts, Color(Palette.CONE, 0.22))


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
	Screen.attach(layer)
	_cone = Node2D.new()
	_cone.draw.connect(_draw_cone)
	main.add_child(_cone)
	main.move_child(_cone, main.get_children().find(main._layer["pier"]))
	for i in 2:
		var l := Label.new()
		l.text = [tr("In a galaxy"), tr("a considerable distance away...")][i]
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
	# Out in the dark: a line, and under it the button (owner, 2026-12-09).
	_begin = _gate_button(tr("Rise"), _on_begin)
	# Held, not pressed: the press goes to the hold instead, and the light filling it is drawn under the sun and words.
	_begin.pressed.disconnect(_on_begin)
	_begin.button_down.connect(
		func() -> void:
			_rise_held = true
			_rise_down_at = t
			_rise_k = maxf(_rise_k, RISE_TAP)
	)
	_begin.button_up.connect(
		func() -> void:
			_rise_held = false
			if t - _rise_down_at < RISE_QUICK:
				_rise_taps += 1
	)
	_rise_hint = Control.new()
	_rise_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rise_hint.draw.connect(_draw_rise_hint)
	_ui.add_child(_rise_hint)
	_rise_fill = Control.new()
	_rise_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rise_fill.draw.connect(_draw_rise)
	_begin.add_child(_rise_fill)
	# Big, a rising sun over its words, both centered (owner, 2026-12-09).
	# (Laid out here, not as the button's icon: Godot's icon-above-text left a gap and sat the pair low. The sun and
	# the words as one group, centered on the face: rows 1 to h-4, under the outline, above the two shade rows.)
	var th := UiTheme.make()
	var words := UiBits.label(
		_begin.text, th.get_font_size("font_size", "MainButton"), th.get_color("font_color", "MainButton")
	)
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_begin.text = ""
	var sunup := TextureRect.new()
	sunup.texture = preload("res://art/emotes/1f305-sunrise.png")
	sunup.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	var pair := VBoxContainer.new()
	pair.add_theme_constant_override("separation", BEGIN_GAP)
	# (Clicks and the hand pointer go to the button under the whole pair.)
	for c: Control in [pair, sunup, words]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pair.add_child(sunup)
	var slot := Control.new()
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.custom_minimum_size = words.get_combined_minimum_size()
	pair.add_child(slot)
	var shift := Node2D.new()
	shift.position.x = BEGIN_WORD_X
	slot.add_child(shift)
	words.theme = th
	shift.add_child(words)
	_begin.add_child(pair)
	pair.size = pair.get_combined_minimum_size()
	words.size = Vector2(pair.size.x, slot.custom_minimum_size.y)
	_begin.custom_minimum_size = Vector2(72, pair.size.y + 2 * BEGIN_PAD + 3)
	_begin.size = _begin.get_combined_minimum_size()
	pair.position = Vector2(
		roundf((_begin.size.x - pair.size.x) / 2.0), roundf((_begin.size.y - 2.0 - pair.size.y) / 2.0) + BEGIN_NUDGE
	)
	_begin.position = Vector2(160 - _begin.size.x / 2.0, 118)
	# Over it, one at a time, two blank lines apart: ..., *sigh*, then "You're okay. Up you get." (owner,
	# 2026-12-09).
	# Still: only the button bobs.
	for i in 3:
		var l := Label.new()
		l.text = [tr("..."), tr("*sigh*"), tr("You're okay. Up you get.")][i]
		l.theme = main._theme
		l.add_theme_font_size_override("font_size", 11)
		l.add_theme_color_override("font_color", C_TEXT)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.size = Vector2(320, 14)
		l.position = Vector2(0, 12 + i * 34)
		_ui.add_child(l)
		_begin_lines.append(l)
	_launch = _gate_button(tr("Launch shuttle"), _on_launch)
	# (Centered under the light to the half pixel: the control sits on a whole pixel, its holder takes the rest.)
	var lx := ARK_LIGHT.x - _launch.size.x / 2.0
	_launch.position = Vector2(floorf(lx), 72)
	(_launch.get_parent() as Node2D).position.x = lx - floorf(lx)
	_launch.visible = false
	_hint = Control.new()
	_hint.draw.connect(_draw_hint)
	_hint.size = Vector2(320, 180)
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_hint)


func _gate_button(text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.theme_type_variation = "MainButton"
	b.pressed.connect(on_press)
	# In a Node2D that floats it: a control's own position is rounded to whole pixels (stepping two or three screen
	# pixels at a time); its holder's isn't.
	var holder := Node2D.new()
	_ui.add_child(holder)
	holder.add_child(b)
	# (A theme passes down through controls only: the Node2D breaks the chain, so it's given its own.)
	b.theme = main._theme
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
	# (Holding before the hint is up still skips, and shows it.)
	var held := (t - _hold_since) / HOLD if _hold_since >= 0.0 else -1.0
	HoldSkip.draw_hint(_hint, main._theme.default_font, held, 1.0 if _hold_since >= 0.0 else _hint_k)


func _input(event: InputEvent) -> void:
	var down := false
	var key := ""
	if event is InputEventKey and not event.echo:
		if event.is_action("pause"):
			return
		key = "k%d" % event.physical_keycode
		down = event.pressed
		# Only Space or Enter count toward a skip; any other key (a screenshot's Cmd+Shift+4) goes by.
		if down and not Settings.is_skip_key(event) or not down and not _held.has(key):
			return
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
