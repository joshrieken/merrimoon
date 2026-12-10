class_name Comm
extends CanvasLayer
## Odile on the comm (the prototype's HomeLive call and its Comm hook): the Moonpager rings in the angler's cloak,
## they get it out (a first visit waits to be answered: Space or Enter, Answer, or a click on it; calling her, it dials
## and rings out and she picks up), she picks up big ("HIIII!!!!" and a wave) and shrinks into the panel, then
## her lines type out a letter at a time with a blip, her face moving with each line's mood and her mouth with
## the words, the line's emoji popping in near its end, and the angler reacting once it's said. Enter, Space or
## a click finishes a line or moves on; Back goes back; Skip ends the call. Hanging up, the angler tucks the
## Moonpager away. Emits `ended` once the panel is gone.

signal ended

const GLOW := Palette.GLOW
const INK := Palette.INK
const DARK := Palette.DEVICE_PANEL
const EDGE := Palette.SHADOW
const GOLD := Palette.GOLD
## The text speeds (hooks.js SPEEDS), in seconds: letters a step, a letter's time, after a stop, after a comma.
## Instant shows the whole line at once (Settings.text_speed).
const SPEEDS := {
	"slow": [1, 0.028, 0.24, 0.11],
	"normal": [1, 0.016, 0.17, 0.075],
	"fast": [1, 0.008, 0.1, 0.045],
	"fastest": [2, 0.008, 0.055, 0.022],
}
## Every call is on the Moonpager (owner, 2026-12-08): its case held up right of the angler on the pier (so their
## reactions to her show), her caller card, Answer, big hello and lines all on its screen; the case's middle (CX)
## and where it stands (CASE).
const CX := 200.0
## The caller card filling the Moonpager's screen (owner, 2026-12-08: "almost fill it"): her photo at this many
## times (whole pixels), the frame round it, its words at 16.
const PHOTO_K := 4
const PHOTO := 78
## Where her photo sits in its frame: her 48 px face doubled is wider than the frame, so centered, her head in
## view and her shoulders cropped, as a close-up.
const PHOTO_AT := Vector2(-9, -2)
const CASE := Rect2(92, 8, 216, 154)
## (Her face at 2x and the panel a little wider to keep the text its room; owner, 2026-12-08: a bigger avatar.)
const FACE_K := 2
## Where her big hello's face sits: under the Moonpager bar (which ends at 28), where her caller photo is (owner,
## 2026-12-09: it went over the bar).
const BIG_Y := 31.0
const PANEL_W := 198
const PANEL_X := 101
const TEXT_X := 60
## The lines' rows sit a pixel closer than VT323's own spacing, as the prototype's panel.
const LINE_GAP := -1

var main: Node2D
var lines: Array = []
## The first visit's first call (it rings until answered; "HIIII!!!!").
var first := false
## The Moonpager is already out (called from it): no getting it out of the cloak first.
var in_hand := false
## The last line's button: "Look around", "Tune my reel" or "Done".
var last_label := "Done"
var idx := 0
var _angler: Angler
var _t := 0.0
var _cues: Array = []
var _phase := "wait"
var _segs: Array = []
var _plain := ""
var _marks: Array = []
var _shown := 0
var _typing := false
var _step_left := 0.0
var _since_blip := 0
var _emoted := false
var _reacted := false
var _mood_back := -1.0
var _isms_at := 2.5
var _ui: Control
var _panel: Control
var _face: OdileFace
var _emote: TextureRect
var _emote_k := 0.0
var _text: RichTextLabel
var _dots: Control
var _back: Button
var _next: Button
var _skip: Button
var _caller: Control
var _photo: OdileFace
var _prop: TextureRect
var _who: Label
var _answer: Button
var _big: OdileFace
var _hi: Control
var _hi_word := ""
var _hi_hand := ""
var _hi_t := -1.0
var _open_k := 0.0
var _case: Control


func _init(main_node: Node2D, call_lines: Array, is_first: bool, last: String) -> void:
	main = main_node
	lines = call_lines
	first = is_first
	last_label = last
	layer = 6


func _ready() -> void:
	_angler = main.angler
	_build()
	_load_line()
	# A first visit gives a breath before the ring; calling her, it rings straight away.
	_cue(2.5 if first else 0.1, _ring)


func _cue(after: float, f: Callable) -> void:
	_cues.append([_t + after, f])
	_cues.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])


func _process(delta: float) -> void:
	_t += delta
	while not _cues.is_empty() and _cues[0][0] <= _t:
		var c: Array = _cues.pop_front()
		c[1].call()
	if _typing:
		_step_left -= delta
		while _typing and _step_left <= 0.0:
			_type_step()
	if _mood_back >= 0.0 and _t >= _mood_back:
		_mood_back = -1.0
		_face.mood = "happy"
	if _phase == "open" and _t >= _isms_at:
		_isms()
	if _emoted and _emote_k < 1.0:
		_emote_k = minf(1.0, _emote_k + delta / 0.35)
	if _emote.texture != null:
		var pop := 1.0 + 0.3 * sin(_emote_k * PI)
		_emote.scale = Vector2(pop, pop) * _emote_k
		_emote.get_parent().position.y = sin(_t * 2.2) * 1.0
	if _hi_t >= 0.0:
		_hi_t += delta
		_hi.queue_redraw()
	_dots.queue_redraw()


# --- the ring and the answer ---------------------------------------------------------------------------


func _ring() -> void:
	_phase = "ring"
	if in_hand:
		# Calling her from the Moonpager, already out: lowered to the side to dial.
		_angler.call_pose = "held"
		_cue(0.2, _in_hand)
		return
	_angler.call_pose = "ring"
	if first:
		_ring_again()
	var times := [1.4, 2.1, 3.1] if first else [0.7, 0.9, 1.5]
	_cue(times[0], func() -> void: Sfx.play("cloth"))
	_cue(
		times[1],
		func() -> void:
			Sfx.play("cloth")
			_angler.call_pose = "part"
	)
	_cue(lerpf(times[1], times[2], 0.45), func() -> void: _angler.call_pose = "open")
	_cue(
		times[2],
		func() -> void:
			Sfx.play("click")
			_angler.call_pose = "held"
	)
	_cue(times[2] + 0.2, _in_hand)


## Her pair of rings every 3.6 s until it's answered.
func _ring_again() -> void:
	if _phase != "ring":
		return
	Sfx.play("call")
	_cue(
		1.5,
		func() -> void:
			if _phase == "ring":
				Sfx.play("call2")
	)
	_cue(3.6, _ring_again)


func _in_hand() -> void:
	# The Moonpager held up: its case comes in, the call on its screen.
	_case.visible = true
	UiBits.fade_in(_case, 0.25)
	# (Answered already, before it was out: nothing more to show.)
	if _phase != "ring":
		return
	if not first:
		# Calling her: it dials, rings out twice at her end, and she picks up.
		_cue(0.2, func() -> void: Sfx.play("dial"))
		_cue(1.25, _show_caller)
		_cue(1.7, func() -> void: Sfx.play("ringback"))
		_cue(2.7, func() -> void: Sfx.play("ringback"))
		_cue(3.7, _answer_it)
		return
	_show_caller()
	_answer.visible = true
	_answer.grab_focus()


func _show_caller() -> void:
	# Her contact photo in one of its strange poses (always the first, far too close, on the first call).
	var poses: Array = GameData.odile.get("poses", [{"pose": "close", "mood": "grin"}])
	var p: Dictionary = poses[0] if first else poses[randi_range(1, poses.size() - 1)]
	_caller.visible = true
	_caller.modulate.a = 0.0
	_photo.mood = p["mood"]
	_photo.laugh = "shut"
	_prop.texture = Emotes.texture(p.get("prop", ""))
	_who.text = tr("(It's Odile)") if first else tr("(Calling Odile...)")
	# Its box just round the words, centered under the photo.
	_who.size = Vector2(_who.get_minimum_size().x + 2.0, _who.size.y)
	_who.position.x = PHOTO / 2.0 - roundf(_who.size.x / 2.0)
	_pose_photo(_photo, p["pose"])
	create_tween().tween_property(_caller, "modulate:a", 1.0, 0.8)


## The caller photo's poses (style.css .caller-photo[data-pose]): moved, turned or scaled inside its frame.
func _pose_photo(photo: OdileFace, pose: String) -> void:
	photo.position = Vector2(3, 3)
	photo.modulate.a = 1.0
	photo.rotation = 0.0
	photo.scale = Vector2.ONE
	photo.pivot_offset = photo.size / 2.0
	match pose:
		"close":
			photo.scale = Vector2(1.6, 1.6)
			photo.position = Vector2(3, 9)
		"upside":
			photo.rotation = PI
		"eye":
			photo.scale = Vector2(2.4, 2.4)
			photo.position = Vector2(1, 13)
		"tiny":
			photo.scale = Vector2(0.5, 0.5)
			photo.position = Vector2(8, 10)
		"asleep":
			photo.rotation = deg_to_rad(-80)
			photo.position = Vector2(3, 11)
		"tilt":
			photo.rotation = deg_to_rad(20)
		"peek":
			photo.position = Vector2(17, 9)
		"blur":
			photo.modulate.a = 0.6
		"fish", "noodle":
			photo.position = Vector2(-1, 7)
		"side":
			photo.rotation = deg_to_rad(90)
		"spin":
			photo.rotation = deg_to_rad(-30)
			photo.scale = Vector2(0.8, 0.8)
	# (The poses were set for a photo at 1x; the card's is PHOTO_K times: its offsets from the corner grow alike,
	# and a zoom is rounded so her pixels stay a whole number of screen pixels, all one size.)
	photo.position = PHOTO_AT + (photo.position - Vector2(3, 3)) * PHOTO_K
	# Never bigger than her normal photo (owner, 2026-12-10: zoomed in she looked blocky): the close-ups keep
	# her pixels at their usual size and frame her face or an eye instead.
	var px := clampf(roundf(photo.scale.x * PHOTO_K), 1.0, PHOTO_K)
	photo.scale = Vector2.ONE * px / PHOTO_K
	match pose:
		"close":
			photo.position = Vector2(-9, 3)
		"eye":
			photo.position = Vector2(1, 5)


func _answer_it() -> void:
	if _phase != "ring":
		return
	# "answering" until her face is up: a second key now must not skip a greeting that hasn't started.
	_phase = "answering"
	_answer.visible = false
	var tw := create_tween()
	tw.tween_property(_caller, "modulate:a", 0.0, 0.3)
	tw.tween_callback(func() -> void: _caller.visible = false)
	_angler.call_pose = "call"
	Sfx.play("click")
	# Reduced motion: no big hello, the comm just opens (hooks.js greet).
	_cue(0.8, _greet if Settings.motion_ok() else _open_plain)


func _open_plain() -> void:
	_panel.visible = true
	_switch_on(1.0)
	_phase = "open"
	_mood()
	_type_start(0.2)


# --- her hello: big in the middle, then into the panel ----------------------------------------------------


func _greet() -> void:
	var hellos: Array = GameData.odile.get("hellos", [[Icons.swap("👋"), "HIIII!!!!"]])
	# Any that fits the time of day (hooks.js picks by the theme; DayNight), said out loud as hello_<i>.
	var now := "day" if DayNight.day else "night"
	var fits: Array = range(hellos.size()).filter(
		func(k: int) -> bool: return hellos[k].size() < 3 or hellos[k][2] == now
	)
	var i: int = 0 if first else fits.pick_random()
	_hi_hand = hellos[i][0]
	_hi_word = hellos[i][1]
	Sfx.play("hello_%d" % i)
	Sfx.play("hi")
	_phase = "greet"
	_big.visible = true
	_big.mood = "laugh"
	_big.laugh = "open"
	_big.position = Vector2(CX - 48, BIG_Y)
	_big.scale = Vector2.ONE
	_hi.visible = true
	_hi_t = 0.0
	for at: float in [0.65, 1.35]:
		_cue(
			at,
			func() -> void:
				if _phase == "greet":
					_big.flash_eyes("shut", 0.14)
		)
	_cue(1.8, _settle.bind(0.65))


## She shrinks into the panel's portrait, the panel switches on, and her first line starts.
func _settle(wait: float) -> void:
	if _phase != "greet":
		return
	_phase = "settling"
	var tw := create_tween().set_parallel(true)
	var to: Vector2 = _panel.position + _face.position
	tw.tween_property(_big, "position", to, 0.35).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_big, "scale", Vector2.ONE * FACE_K / 4.0, 0.35).set_ease(Tween.EASE_IN_OUT).set_trans(
		Tween.TRANS_SINE
	)
	tw.tween_property(_hi, "modulate:a", 0.0, 0.3)
	_panel.visible = true
	_open_k = 0.0
	var on := create_tween()
	on.tween_method(_switch_on, 0.0, 1.0, 0.45)
	_cue(
		0.36,
		func() -> void:
			_big.visible = false
			_hi.visible = false
			_hi_t = -1.0
	)
	_cue(
		wait,
		func() -> void:
			_phase = "open"
			_mood()
			_type_start(0.2)
	)


## The panel switching on like an old TV: a bright line opening out across, then the picture rolling open.
func _switch_on(k: float) -> void:
	_open_k = k
	_panel.pivot_offset = _panel.size / 2.0
	_panel.scale = Vector2(minf(1.0, k / 0.4), maxf(0.04, clampf((k - 0.4) / 0.6, 0.0, 1.0)))


# --- the lines -----------------------------------------------------------------------------------------


func _load_line() -> void:
	var line: String = lines[idx]
	var tag := Odile.tag(line)
	_segs = _segments(line)
	_plain = ""
	_marks = []
	var bb := ""
	for g: Array in _segs:
		if g[1].begins_with("mood-"):
			_marks.append([_plain.length(), g[1].substr(5)])
			continue
		_plain += g[0]
		var t: String = g[0].replace("[", "[lb]")
		match g[1]:
			"hl":
				bb += "[color=#%s]%s[/color]" % [GOLD.to_html(false), t]
			"u":
				bb += "[u]%s[/u]" % t
			"wave":
				bb += ("[wave amp=12 freq=4]%s[/wave]" if Settings.motion_ok() else "%s") % t
			"shake":
				bb += ("[shake rate=12 level=4]%s[/shake]" if Settings.motion_ok() else "%s") % t
			"aqua":
				bb += (
					(
						"[wave amp=10 freq=3][color=#%s]%s[/color][/wave]"
						if Settings.motion_ok()
						else "[color=#%s]%s[/color]"
					)
					% [Palette.GOOD.to_html(false), t]
				)
			_:
				bb += t
	_text.text = bb
	_text.visible_characters = 0
	_shown = 0
	_emote.texture = Emotes.texture(tag["emote"])
	_emote_k = 0.0
	_emoted = false
	_reacted = false
	_back.visible = idx > 0
	_next.text = (last_label if idx == lines.size() - 1 else tr("Next >"))
	_next.size = _next.get_combined_minimum_size()
	_next.position.x = PANEL_W - 6 - _next.size.x
	_back.position.x = _next.position.x - 4 - _back.size.x


## The line in pieces, each with its look (GameComponents.odile_segments): plain, hl (*gold*), u (_under_),
## wave (~x~), shake (^x^), aqua (=x=, the mission), and mood-x for a mood change partway (`{sad}`).
static func _segments(line: String) -> Array:
	line = RegEx.create_from_string("^\\{[^}]*\\}\\s*").sub(line, "")
	var re := RegEx.create_from_string("(\\*[^*]+\\*|_[^_]+_|~[^~]+~|\\^[^^]+\\^|=[^=]+=|\\{\\w+\\})")
	var out := []
	var at := 0
	for m in re.search_all(line):
		if m.get_start() > at:
			out.append([line.substr(at, m.get_start() - at), "plain"])
		var piece := m.get_string()
		var inner := piece.substr(1, piece.length() - 2)
		match piece[0]:
			"*":
				out.append([inner, "hl"])
			"_":
				out.append([inner, "u"])
			"~":
				out.append([inner, "wave"])
			"^":
				out.append([inner, "shake"])
			"=":
				out.append([inner, "aqua"])
			"{":
				out.append(["", "mood-" + inner])
		at = m.get_end()
	if at < line.length():
		out.append([line.substr(at), "plain"])
	return out


## The line's mood on her face while she says it (a laugh settling into a smile), the angler's last reaction
## stopped.
func _mood() -> void:
	_angler.unreact()
	var tag := Odile.tag(lines[idx])
	_face.laugh = "shut" if randf() < 0.5 else "open"
	_face.mood = tag["mood"]
	_mood_back = _t + 2.6 if tag["mood"] == "laugh" else -1.0


func _type_start(after: float) -> void:
	Announce.say(tr("Odile: ") + _plain.strip_edges())
	_typing = true
	_since_blip = 0
	_step_left = minf(after, 0.12) if Settings.text_speed == "instant" else after


func _type_step() -> void:
	if Settings.text_speed == "instant":
		for k: Array in _marks:
			if k.size() == 2:
				k.append(true)
				_face.mood = k[1]
		_finish()
		return
	var sp: Array = SPEEDS.get(Settings.text_speed, SPEEDS["normal"])
	var ch := _plain[_shown] if _shown < _plain.length() else ""
	_shown += 1
	# Fastest: a second letter in the same step, unless the first ended a sentence or clause.
	if int(sp[0]) > 1 and ch != "" and not ".?!,".contains(ch) and _shown < _plain.length():
		ch = _plain[_shown]
		_shown += 1
		_since_blip += 1
	_text.visible_characters = _shown
	for k: Array in _marks:
		if k[0] <= _shown and k.size() == 2:
			k.append(true)
			_mood_back = -1.0
			_face.mood = k[1]
	_since_blip += 1
	if ch != "" and RegEx.create_from_string("[A-Za-z0-9]").search(ch) and _since_blip >= 4:
		_since_blip = 0
		Sfx.play("blip")
		var shapes := (
			["open", "wide", "open", "small"] if "aeiouAEIOU".contains(ch) else ["small", "open", "small", "wide"]
		)
		var m: String = shapes.pick_random()
		if m == _face.mouth:
			m = "open" if m == "small" else "small"
		_face.mouth = m
	elif ch == "" or " .,?!".contains(ch):
		_face.mouth = ""
	if _shown >= _plain.length():
		_finish()
		return
	if _shown >= _plain.length() * 0.65:
		_pop_emote()
	_step_left += float(sp[2]) if ".?!".contains(ch) else (float(sp[3]) if ch == "," else float(sp[1]))


func _pop_emote() -> void:
	_emoted = true


## Done talking: the whole line, the emoji, the angler's reaction, and now and then a squint or a nod.
func _finish() -> void:
	_typing = false
	_shown = _plain.length()
	_text.visible_characters = -1
	_pop_emote()
	for k: Array in _marks:
		if k.size() == 2:
			k.append(true)
			_face.mood = k[1]
	_face.mouth = ""
	if not _reacted:
		_reacted = true
		_angler.react(Odile.tag(lines[idx])["react"])
	var r := 1.0 if Odile.tag(lines[idx])["mood"] != "" else randf()
	if r < 0.35:
		_face.flash_eyes("happy", 1.0)
	elif r < 0.55:
		_face.flash_head("nod", 0.5)


## Her habits while the call is open: a blink every few seconds, now and then a tilt or a nod, rarely a wink.
func _isms() -> void:
	_isms_at = _t + 1.8 + randf() * 2.6
	var r := randf()
	if r < 0.62:
		_face.flash_eyes("shut", 0.14)
	elif r < 0.8:
		_face.flash_head("tilt-l" if randf() < 0.5 else "tilt-r", 0.9)
	elif r < 0.95:
		_face.flash_head("nod", 0.5)
	else:
		_face.flash_eyes("wink", 0.45)


func advance(dir: int) -> void:
	if _phase in ["greet"]:
		_settle(0.35)
		return
	if _phase != "open":
		return
	if dir > 0 and _typing:
		_finish()
		return
	if dir > 0 and idx >= lines.size() - 1:
		hang_up()
		return
	var to := clampi(idx + dir, 0, lines.size() - 1)
	if to == idx:
		return
	Sfx.play("click")
	idx = to
	_load_line()
	_mood()
	_type_start(0.08)


func hang_up() -> void:
	if _phase == "closing":
		return
	_phase = "closing"
	_typing = false
	_angler.unreact()
	Sfx.play("click")
	_answer.visible = false
	_caller.visible = false
	_big.visible = false
	_hi.visible = false
	# The panel switching off: squashing to a bright line, then out.
	var tw := create_tween()
	tw.tween_method(_switch_on, 1.0, 0.0, 0.4)
	tw.tween_callback(func() -> void: _panel.visible = false)
	# Then the Moonpager put away.
	tw.tween_property(_case, "modulate:a", 0.0, 0.25)
	# Lowered to the side, the cloak pulled open, tucked inside, the cloak let fall closed.
	var was := _angler.call_pose
	if was == "":
		_cue(0.45, _done)
		return
	_angler.call_pose = "held"
	_cue(
		0.38,
		func() -> void:
			_angler.call_pose = "open"
			Sfx.play("cloth")
	)
	_cue(0.85, func() -> void: _angler.call_pose = "part")
	_cue(
		1.15,
		func() -> void:
			_angler.call_pose = ""
			Sfx.play("cloth")
	)
	_cue(1.25, _done)


func _done() -> void:
	ended.emit()
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.is_action("pause") or Settings.is_shortcut(event):
			return
		if _phase == "ring" and _answer.visible and Settings.is_skip_key(event):
			get_viewport().set_input_as_handled()
			_answer_it()
			return
		if event.is_action("comm_next") and (_phase == "open" or not event.keycode == KEY_RIGHT):
			get_viewport().set_input_as_handled()
			advance(1)
		elif event.is_action("comm_back") and _phase == "open":
			get_viewport().set_input_as_handled()
			advance(-1)
		elif _phase in ["greet", "ring"]:
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if _phase == "ring" and _answer.visible:
			# A click on the Moonpager in the angler's hand (a few pixels of slack) answers too.
			var hand: Vector2 = _angler.position + Vector2(74, 98) + Angler.STAND_OFFSET
			if main.get_global_mouse_position().distance_to(hand) < 8.0:
				get_viewport().set_input_as_handled()
				_answer_it()
		elif _phase == "greet":
			get_viewport().set_input_as_handled()
			_settle(0.35)
		elif _phase == "open" and _panel.get_global_rect().has_point(_ui.get_global_mouse_position()):
			get_viewport().set_input_as_handled()
			advance(1)


# --- building the UI -----------------------------------------------------------------------------------


func _button(text: String, filled: bool) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_ALL
	b.theme_type_variation = "CommButtonFilled" if filled else "CommButton"
	return b


func _build() -> void:
	_ui = Control.new()
	_ui.theme = main._theme
	_ui.size = Vector2(320, 180)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ui)
	Screen.attach(self)
	_case = Device.make_case(CASE.size)
	_case.position = CASE.position
	_case.visible = false
	_ui.add_child(_case)
	var font: Font = main._theme.default_font
	# The panel: as tall as her longest line at this width, so the buttons never move between lines.
	var tallest := 0.0
	for l: String in lines:
		var plain := ""
		for g: Array in _segments(l):
			plain += g[0]
		var rows := roundi(
			(
				font.get_multiline_string_size(plain, HORIZONTAL_ALIGNMENT_LEFT, PANEL_W - TEXT_X - 8, 10).y
				/ font.get_height(10)
			)
		)
		tallest = maxf(tallest, rows * (font.get_height(10) + LINE_GAP))
	# (Tall enough for her face with the emote under it; owner, 2026-12-08: taller, the emote underneath.)
	var h := int(maxf(66.0, tallest + 6.0)) + 18
	_panel = Panel.new()
	_panel.theme_type_variation = "CommPanel"
	_panel.size = Vector2(PANEL_W, h)
	# As the prototype: the panel's bottom at 146, so it sits over the water, clear of the bottom edge; on a portrait
	# screen, under the picture.
	Screen.follow(
		_panel,
		func() -> void:
			_panel.position = Screen.under_at(PANEL_W, 8) if Screen.portrait else Vector2(PANEL_X, 146.0 - h)
	)
	_panel.mouse_filter = Control.MOUSE_FILTER_PASS
	_panel.visible = false
	_ui.add_child(_panel)
	# The tab with her name and the signal bars; Skip on the right.
	var tab := Panel.new()
	tab.theme_type_variation = "CommTab"
	tab.position = Vector2(6, -11)
	tab.size = Vector2(36, 12)
	tab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(tab)
	var bars := Control.new()
	bars.draw.connect(
		func() -> void:
			for i in 3:
				var bh: int = [2, 4, 6][i]
				if i == 2 and fmod(_t, 2.4) / 2.4 > 0.4 and fmod(_t, 2.4) / 2.4 < 0.46:
					continue
				bars.draw_rect(Rect2(i * 2, 7 - bh, 1, bh), DARK)
	)
	bars.position = Vector2(3, 2)
	tab.add_child(bars)
	var name := Label.new()
	name.text = "Odile"
	name.add_theme_color_override("font_color", DARK)
	name.add_theme_font_size_override("font_size", 10)
	var line_h: float = name.get_combined_minimum_size().y
	name.size = Vector2(25, line_h)
	name.position = Vector2(11, (10.0 - line_h) / 2.0)
	name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tab.add_child(name)
	_skip = _button(tr("Skip >>"), false)
	_skip.theme_type_variation = "CommSkip"
	_skip.pressed.connect(hang_up)
	_panel.add_child(_skip)
	_skip.size = _skip.get_combined_minimum_size()
	_skip.size.y = 12
	_skip.position = Vector2(PANEL_W - 6 - _skip.size.x, -11)
	# Her portrait in a frame, the line's emoji under it.
	var frame := Panel.new()
	frame.theme_type_variation = "CommFrame"
	frame.position = Vector2(5, 5)
	frame.size = Vector2(24 * FACE_K + 2, 24 * FACE_K + 2)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(frame)
	_face = OdileFace.new(FACE_K)
	_face.position = Vector2(6, 6)
	_panel.add_child(_face)
	# Her emote, drawn big (Emotes: 18x18 in the game's own pixels).
	_emote = TextureRect.new()
	# Twice the text size, a whole scale, so the icon is big enough to read and stays crisp.
	_emote.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_emote.size = Vector2(18, 18)
	_emote.pivot_offset = Vector2(9, 9)
	# Under her face, centered on it.
	_emote.position = Vector2(5 + (24 * FACE_K + 2) / 2.0 - 9, 5 + 24 * FACE_K + 2 + 4)
	_emote.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Floats in a Node2D holder (a control's own position snaps to whole pixels).
	var holder := Node2D.new()
	_panel.add_child(holder)
	holder.add_child(_emote)
	_text = RichTextLabel.new()
	_text.bbcode_enabled = true
	_text.scroll_active = false
	_text.position = Vector2(TEXT_X, 4)
	_text.size = Vector2(PANEL_W - TEXT_X - 6, h - 20)
	_text.add_theme_color_override("default_color", INK)
	_text.add_theme_font_size_override("normal_font_size", 10)
	_text.add_theme_constant_override("line_separation", LINE_GAP)
	_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Laid out whole from the first letter, so the lines don't rewrap as the rest types in.
	_text.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	_panel.add_child(_text)
	# The dots (one per line, lit up to this one), Back and Next.
	_dots = Control.new()
	_dots.position = Vector2(TEXT_X, h - 9)
	_dots.size = Vector2(80, 3)
	_dots.draw.connect(
		func() -> void:
			# Closer together when there are many, always clear of Back by 6 px.
			var room := _back.position.x - TEXT_X - 6.0
			var step := clampf(floorf((room + 1.0) / maxf(1.0, lines.size())), 2.0, 4.0)
			for i in lines.size():
				_dots.draw_rect(Rect2(i * step, 0, step - 1.0, 3), GLOW if i <= idx else Color(GLOW, 0.22))
	)
	_dots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(_dots)
	_back = _button(tr("Back"), false)
	_back.pressed.connect(advance.bind(-1))
	_panel.add_child(_back)
	_back.size = _back.get_combined_minimum_size()
	_next = _button(tr("Next >"), true)
	_next.pressed.connect(advance.bind(1))
	_panel.add_child(_next)
	_next.size = _next.get_combined_minimum_size()
	for b: Button in [_back, _next]:
		b.position.y = h - 4 - b.size.y
	# The caller card (her contact photo, who it is) and Answer, in the middle of the screen.
	_caller = Control.new()
	_caller.visible = false
	_caller.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caller.position = Vector2(CX - PHOTO / 2.0, 31)
	_ui.add_child(_caller)
	var clip := Panel.new()
	clip.theme_type_variation = "CommPhoto"
	clip.clip_contents = true
	clip.size = Vector2(PHOTO, PHOTO)
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caller.add_child(clip)
	_photo = OdileFace.new(PHOTO_K)
	_photo.position = PHOTO_AT
	clip.add_child(_photo)
	_prop = TextureRect.new()
	_prop.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_prop.size = Vector2(18, 18)
	_prop.position = Vector2(PHOTO - 22, PHOTO - 22)
	clip.add_child(_prop)
	var who := Label.new()
	_who = who
	who.add_theme_font_size_override("font_size", 16)
	who.add_theme_color_override("font_color", INK)
	who.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	who.size = Vector2(140, 16)
	who.position = Vector2(PHOTO / 2.0 - 70, PHOTO + 3)
	who.theme_type_variation = "CommWho"
	# Its words a pixel lower than the font sets them, so they sit in the middle of the box.
	# (From the theme itself: the label isn't in the tree yet, where asking it gives an empty box.)
	var box := UiTheme.make().get_stylebox("normal", "CommWho").duplicate() as StyleBox
	box.content_margin_top += 1.0
	who.add_theme_stylebox_override("normal", box)
	_caller.add_child(who)
	_answer = _button(tr("Answer"), true)
	_answer.add_theme_font_size_override("font_size", 11)
	_answer.visible = false
	_answer.pressed.connect(_answer_it)
	_ui.add_child(_answer)
	_answer.size = _answer.get_combined_minimum_size() + Vector2(8, 4)
	_answer.position = Vector2(CX - _answer.size.x / 2.0, 31 + PHOTO + 23)
	# Her hello, big, and the word under it, letters waving in turn.
	_big = OdileFace.new(4)
	_big.visible = false
	_ui.add_child(_big)
	_hi = Control.new()
	_hi.size = Vector2(320, 180)
	_hi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hi.visible = false
	_hi.draw.connect(_draw_hi)
	_ui.add_child(_hi)


func _draw_hi() -> void:
	var font: Font = main._theme.default_font
	var size := 16
	var word := _hi_word
	var w := font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + 14
	var x := CX - w / 2.0
	var y := BIG_Y + 96 + 14
	_hi.draw_string(font, Vector2(x, y), _hi_hand, HORIZONTAL_ALIGNMENT_LEFT, -1, 13)
	x += 14
	for i in word.length():
		var c := word[i]
		var k := fmod(_hi_t * 1.6 - i * 0.08, 1.0)
		var lift := -2.0 * sin(clampf(k / 0.4, 0.0, 1.0) * PI) if k >= 0.0 else 0.0
		_hi.draw_string(
			font, Vector2(x + 1, y + 1 + lift), c, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Palette.DEVICE_PANEL
		)
		_hi.draw_string(font, Vector2(x, y + lift), c, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Palette.CREAM)
		x += font.get_string_size(c, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
