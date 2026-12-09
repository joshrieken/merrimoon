class_name Home
extends Node2D
## The lake between trips, as the prototype's Home page and its Poke hook: the title over the lake, the tackle box
## on the pier (out of the cloak the first time, as Odile hangs up after her hello; clicked, the lid lifts and its
## window shows the gear with Odile's labels), things that answer a click (the lantern turns up and moths come,
## or back down; the ark's lights flash back; the bucket knocks and a fish peeks out; the angler does a little
## something; rings on the water, a spark in the sky, the moon brightens and a star shoots past), and now and then
## a word floating over the water to type for a practice cast (it always brings something in: junk mostly, else
## a small fish, into the bag). Before Odile's second call "Call Odile" waits once a practice cast has landed;
## after it, the Moonpager (Contacts, Keypad, Apps) calls her again.
## The first thing done before calling her back is remembered for her (`did`).

signal call_odile
signal earshell_call

const C_GOLD := Palette.GOLD
const C_INK := Palette.INK
const LANTERN := Vector2(91, 100)
const MOON := Vector2(248, 37)
const TACKLE := Rect2(37, 105, 12, 8)
const BUCKET := Rect2(50, 102, 9, 11)

var main: Node2D
## What the angler did first before calling Odile back: "tackle", "cast", "lantern" or "ark".
var did := ""
var lantern_up := false
var tackle_out := false
var _t := 0.0
var _title: Control
var _title_k := 0.0
var _title_shown := false
## Seconds since the title was asked for, and how far it has faded out once it's not.
var _title_t := 0.0
var _title_out := 1.0
## The first time in a session the title takes its time, as the prototype's opening (style.css title-grand: rising
## out of nothing over 7 s, fully there a little past half way; the subtitle 4.5 s later over 5.5 s); after that
## its quick title-in (0.7 s, the subtitle 0.1 s behind).
var _grand := true
var _rise := 0.0
var _sub_a := 0.0
## The title sitting there twinkles (hooks.js Home.twinkle): a sparkle winks somewhere on the word every second
## or so ({at, t}), and now and then a band of moonlight crosses the letters (`_shine` 0..1, -1 when none).
var _sparkles: Array = []
var _sparkle_in := 4.0
var _shine := -1.0
var _shine_in := 12.0
var _tackle: Node2D
var _tackle_open := false
var _tackle_anim := -1.0
var _tackle_window: PanelContainer
var _tackle_slots: GridContainer
var _fx: Node2D
var _tag := Node2D.new()
var _bits: Array = []
var _ark_flash := -1.0
var _moon_flash := -1.0
var _lamp_flash := -1.0
var _word := ""
## The word on show is the tackle box's code (typed out, it unlocks the box) rather than a practice cast.
var _word_code := false
## The code (Odile gives it on her hello call), and when the locked box was last rattled.
const TACKLE_CODE := "penny"
var _rattle := -10.0
var _word_at := 0
var _word_pos := Vector2.ZERO
var _word_left := 0.0
var _word_miss := -1.0
var _offer_in := 7.0
var _practiced := 0
var _last_word := ""
var _cast_t := -1.0
var _cast_to := Vector2.ZERO
var _cast_catch: Dictionary = {}
var _label: Dictionary = {}
## When Odile wants a call: an arrow at the Moonpager, "Call Odile when you're ready" (owner, 2026-12-08), bobbing
## toward it.
var _call_tip := Node2D.new()
var _tip_ready := false
var _call_wanted := false
## Where the fish leaps before Call Odile comes in.
const LEAP_AT := Vector2(186, 138)
var _secret := ""
var _flash_box: PanelContainer
var _ui: Control
var _shell_btn: Button
var _device: Device
## The Moonpager coming out or going back (the cloak moving): no other click starts it meanwhile.
var _shell_busy := false
## Closed by calling Odile from Contacts: the call takes the Moonpager over.
var _calling := false


func _init(main_node: Node2D) -> void:
	main = main_node


func _ready() -> void:
	# The tackle box and the lantern's glow, in the scene, over the pier; the pokes' bits over everything.
	_tackle = Node2D.new()
	_tackle.draw.connect(_draw_tackle)
	_tackle.visible = false
	main.add_child(_tackle)
	main.move_child(_tackle, main.get_children().find(main._layer["bucket"]))
	_fx = Node2D.new()
	_fx.draw.connect(_draw_fx)
	main.add_child(_fx)
	_build_ui()


# --- what's shown, from main ---------------------------------------------------------------------------


## The tackle box's node, carried on and off the shuttle by `Travel`.
func tackle_node() -> Node2D:
	return _tackle


## The tackle box on the pier (already out), or brought out of the cloak now (the first time).
func show_tackle(bring := false) -> void:
	tackle_out = true
	_tackle.visible = true
	if bring:
		_tackle_anim = 0.0


func show_title(on: bool) -> void:
	if on and not _title_shown:
		_title_t = 0.0
		_title_out = 1.0
	_title_shown = on


func _fade_title(delta: float) -> void:
	if _title_shown:
		_title_t += delta
	else:
		_title_out = maxf(0.0, _title_out - delta / 0.4)
	var t := _title_t
	var ta: float
	if _grand:
		ta = smoothstep(0.0, 3.85, t)
		_rise = 14.0 * pow(1.0 - clampf(t / 7.0, 0.0, 1.0), 3.0)
		_sub_a = 1.0 - pow(1.0 - clampf((t - 4.5) / 5.5, 0.0, 1.0), 2.0)
		if t >= 10.0 or (_title_out == 0.0 and t > 0.0):
			_grand = false
	else:
		# (Slowly and gradually, owner 2026-12-08: the title over about 2.5 s, eased, the subtitle a second after.)
		ta = smoothstep(0.0, 2.5, t)
		_rise = 6.0 * pow(1.0 - ta, 2.0)
		_sub_a = smoothstep(1.0, 3.5, t)
	if not Settings.motion_ok():
		_rise = 0.0
	_title_k = minf(ta, _sub_a) * _title_out
	_title.modulate.a = ta * _title_out
	_title.visible = _title_shown or _title_out > 0.0
	_title.visible = _title.visible and ta > 0.0


func _twinkle(delta: float) -> void:
	for sp: Dictionary in _sparkles:
		sp["t"] += delta
	_sparkles = _sparkles.filter(func(sp: Dictionary) -> bool: return sp["t"] < 1.0)
	if _shine >= 0.0:
		_shine += delta / 1.8
		if _shine >= 1.0:
			_shine = -1.0
	if not _title.visible or _title_k < 1.0 or not Settings.motion_ok():
		return
	_sparkle_in -= delta
	if _sparkle_in <= 0.0:
		_sparkle_in = randf_range(1.2, 3.0)
		_sparkles.append({"at": Vector2(randf_range(0.06, 0.92), randf_range(0.08, 0.58)), "t": 0.0})
	_shine_in -= delta
	if _shine_in <= 0.0:
		_shine_in = randf_range(12.0, 20.0)
		_shine = 0.0


## Call Odile comes in after a fish leaps out on the lake, to turn the eye to the water (hooks.js FishFirst):
## the fish and its splash, the second splash where it goes back in, then the button.
func show_call_button(on: bool) -> void:
	var was := _call_wanted
	_call_wanted = on
	if not on:
		_tip_ready = false
		return
	if was or _tip_ready:
		return
	# Reduced motion: no fish first (hooks.js FishFirst), the button comes straight in.
	var motion := Settings.motion_ok()
	if motion:
		_leap(LEAP_AT, 6.0, true)
	get_tree().create_timer(1.7 if motion else 0.01).timeout.connect(
		func() -> void:
			if _call_wanted and not _tip_ready:
				_tip_ready = true
				UiBits.fade_in(_call_tip, 0.6)
				_shell_btn.grab_focus.call_deferred()
	)


## A small fish leaping out of the water at `at` and back in `dx` * 2 along, with rings and a splash both ends
## (`big`: the Call Odile leap) or a drop where it goes in (a lily's).
func _leap(at: Vector2, dx: float, big: bool) -> void:
	_bit("ring", at, 1.3)
	_bit("ring", at, 1.3, Vector2.ZERO, 0.22)
	_bit("leap", at, 1.2, Vector2(dx, 0))
	Sfx.play("pokeSplash" if big else "pokeDrop")
	var back := at + Vector2(12 if big else 8, 0)
	get_tree().create_timer(1.1 if big else 1.05).timeout.connect(
		func() -> void:
			_bit("ring", back, 1.6)
			_bit("ring", back, 1.6, Vector2.ZERO, 0.3)
			Sfx.play("pokeSplash" if big else "pokeDrop")
	)


## Typed at home (not into a practice word): "cast" pays once a day and rains fish (hooks.js Home onKey,
## anglers.ex secret_cast).
func _secret_key(ch: String) -> void:
	var sc: Dictionary = GameData.home["secret_cast"]
	var word: String = sc["word"]
	_secret = (_secret + ch.to_lower()).right(word.length())
	if _secret != word:
		return
	_secret = ""
	if Settings.motion_ok():
		_fish_rain()
	var today := Time.get_date_string_from_system()
	if Save.data.get("last_secret_cast", "") == today:
		_flash(sc["already"])
		return
	Save.data["last_secret_cast"] = today
	Save.data["gold"] = int(Save.data["gold"]) + int(GameData.constants["secret_cast_gold"])
	Save.write()
	_flash(sc["found"])


## Fish rising up the screen from below, turning as they go (style.css .rain-fish).
func _fish_rain() -> void:
	var kinds: Array = GameData.home["secret_cast"]["rain"]
	for i in 24:
		var f := Label.new()
		f.text = kinds.pick_random()
		f.add_theme_font_size_override("font_size", 16)
		f.position = Vector2(randf_range(0.05, 0.9) * 320.0, 184)
		f.pivot_offset = Vector2(8, 8)
		f.mouse_filter = Control.MOUSE_FILTER_IGNORE
		f.modulate.a = 0.0
		_ui.add_child(f)
		var tw := create_tween()
		tw.tween_interval(i * 0.09)
		tw.tween_property(f, "modulate:a", 1.0, 0.0)
		tw.tween_property(f, "position:y", -30.0, 2.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(f, "rotation_degrees", 200.0, 2.4).set_trans(Tween.TRANS_QUAD).set_ease(
			Tween.EASE_IN
		)
		tw.parallel().tween_property(f, "modulate:a", 0.0, 2.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(f.queue_free)


## A line at the top of the screen for a few seconds (the prototype's flash).
func _flash(text: String) -> void:
	if is_instance_valid(_flash_box):
		_flash_box.queue_free()
	_flash_box = PanelContainer.new()
	var l := Label.new()
	l.text = text
	_flash_box.add_child(l)
	_flash_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_flash_box)
	_flash_box.size = _flash_box.get_combined_minimum_size()
	_flash_box.position = Vector2(160 - _flash_box.size.x / 2.0, 22).round()
	var tw := _flash_box.create_tween()
	tw.tween_interval(3.5)
	tw.tween_property(_flash_box, "modulate:a", 0.0, 0.5)
	tw.tween_callback(_flash_box.queue_free)


func show_earshell(on: bool) -> void:
	_shell_btn.visible = on


## Whether the lake is free for a practice word and clicks: home, nothing open, the angler standing about.
func _free() -> bool:
	return main.home_free() and not _tackle_open and (_device == null or not _device.visible)


# --- the clock -----------------------------------------------------------------------------------------


func _process(delta: float) -> void:
	_t += delta
	var nudge := 1.5 * (1.0 - cos(_t * 3.0)) if Settings.motion_ok() else 0.0
	_call_tip.position = _shell_btn.position + Vector2(_shell_btn.size.x + 3.0 + nudge, _shell_btn.size.y / 2.0)
	# Grayed and dead while the Moonpager is coming out, open, or going back (owner, 2026-12-08).
	var busy := _shell_busy or (_device != null and _device.visible)
	_shell_btn.disabled = busy
	_shell_btn.modulate.a = 0.45 if busy else 1.0
	_call_tip.visible = (
		_tip_ready
		and _call_wanted
		and _shell_btn.visible
		and not _shell_busy
		and (_device == null or not _device.visible)
	)
	_fade_title(delta)
	_twinkle(delta)
	_title.queue_redraw()
	if _tackle_anim >= 0.0:
		_tackle_anim += delta
		if _tackle_anim > 1.7:
			_tackle_anim = -1.0
	for b: Dictionary in _bits:
		b["life"] += delta
	_bits = _bits.filter(func(b: Dictionary) -> bool: return b["life"] < b["max"])
	# A practice word now and then, fading if it's left alone (14 s).
	if _word != "":
		_word_left -= delta
		if _word_left <= 0.0 or not _free():
			_drop_word()
	# (Not while the title is still coming in: the title and subtitle both there first; owner, 2026-12-09.)
	elif tackle_out and _cast_t < 0.0 and (not _title_shown or _sub_a >= 1.0):
		_offer_in -= delta
		if _offer_in <= 0.0:
			if _free():
				_offer_word()
				_offer_in = 9.0 + randf() * 12.0
			else:
				_offer_in = 4.0
	if _cast_t >= 0.0:
		_cast_step(delta)
	# Standing about: every 8 to 15 s the angler does something (the prototype's Idle).
	_idle_in -= delta
	if _idle_in <= 0.0:
		_idle_in = 8.0 + randf() * 7.0
		# (Not with reduced motion: hooks.js Idle only when motionOk.)
		if _free() and _cast_t < 0.0 and not main.angler.moving() and not main.angler.walking and Settings.motion_ok():
			_idle()
	_tackle.queue_redraw()
	_fx.queue_redraw()
	_tag.queue_redraw()


# --- clicks on the lake --------------------------------------------------------------------------------


## A click at `p` (scene units) while home: whatever is there answers.
func poke(p: Vector2) -> void:
	if not _free():
		return
	var angler: Angler = main.angler
	var fig := Rect2(angler.position + Vector2(59, 74), Vector2(16, 34))
	if tackle_out and TACKLE.grow(2).has_point(p):
		# Locked until it's been opened with Odile's code (owner, 2026-12-08): it rattles; once she's given the
		# code, the code floats over it to type.
		if Save.data.get("tackle_open", false):
			_open_tackle()
		elif "hello" in Save.data["notes_seen"]:
			_drop_word()
			_word = TACKLE_CODE
			_word_code = true
			_word_at = 0
			_word_left = 20.0
			_word_pos = TACKLE.position + Vector2(TACKLE.size.x / 2.0 - 2.0, -4.0)
			# Her note pops up over it with the code (owner, 2026-12-08); it's in Notes from her hello on.
			_bits = _bits.filter(func(b: Dictionary) -> bool: return b["kind"] != "note")
			_bit("note", TACKLE.position + Vector2(TACKLE.size.x / 2.0, -16.0), 5.0)
			Sfx.play("blip")
		else:
			_rattle = _t
			Sfx.play("pokeWood")
	elif BUCKET.grow(3).has_point(p):
		Sfx.play("pokeKnock")
		_bit("peek", Vector2(53, 103), 1.5)
		_bit("drop", Vector2(52, 104), 1.5, Vector2(-2, 0))
		_bit("drop", Vector2(56, 104), 1.5, Vector2(2, 0))
	elif Rect2(87, 94, 9, 10).has_point(p):
		lantern_up = not lantern_up
		_lamp_flash = _t
		Sfx.play("pokeFlame" if lantern_up else "lanternDown")
		if lantern_up:
			_did("lantern")
	elif fig.has_point(p):
		_poke_angler()
	elif Rect2(76, 42, 22, 14).has_point(p + Vector2(0, -main._layer["ark"].position.y)):
		_ark_flash = _t
		Sfx.play("pokeHum")
		Sfx.play("arkChirp", 0.25)
		_did("ark")
	elif p.distance_to(MOON) < 13.0:
		_moon_flash = _t
		_bit("streak", p + Vector2(20, -22), 1.0)
		Sfx.play("pokeChime")
	elif _lily_at(p) >= 0:
		main.lily_poked = main._t
		Sfx.play("pokeDrop")
		if randf() < 0.5 and Settings.motion_ok():
			_bit("leap", p, 1.2, Vector2(4, 0))
			get_tree().create_timer(1.05).timeout.connect(
				func() -> void:
					_bit("ring", p + Vector2(8, 0), 1.6)
					_bit("ring", p + Vector2(8, 0), 1.6, Vector2.ZERO, 0.3)
					Sfx.play("pokeDrop")
			)
	elif p.y > 117.0 and p.x > 100.0:
		_bit("ring", p, 1.6)
		_bit("ring", p, 1.6, Vector2.ZERO, 0.3)
		if randf() < 0.35:
			_bit("dart", p + Vector2(0, 2), 1.2, Vector2(-24 if randf() < 0.5 else 24, 0))
		Sfx.play("pokeDrop")
	elif p.y > 105.0 and p.x < 100.0:
		_bit("spark", p, 1.2)
		Sfx.play("pokeWood")
	elif p.y < 100.0:
		_bit("spark", p, 1.2)
		_bit("vspark", p, 1.2)
		Sfx.play("pokeChime")


## Which lily pad is at `p` (within 3 px), -1 none.
func _lily_at(p: Vector2) -> int:
	for i: int in main.LILIES.size():
		var l: Array = main.LILIES[i]
		if Rect2(l[0], l[1], l[2], 3).grow(3).has_point(p):
			return i
	return -1


var _pokes := 0
var _poked_at := -10.0
var _angler_last := -1
var _idle_in := 7.0
var _idle_last := -1


## One idle move, never the same twice running (hooks.js IDLE and CLOAK), with what goes with it: a shooting
## star, a fish peeking out of the bucket, a pebble skimmed, and from the cloak a fish, a moth off to the lantern,
## a biscuit, a puff of dust, or the comm checked with nothing on it.
func _idle(pick := -1) -> void:
	var a: Angler = main.angler
	var o := a.position + Angler.STAND_OFFSET
	var i := randi() % 12 if pick < 0 else pick
	if i == _idle_last and pick < 0:
		i = (i + 1) % 12
	_idle_last = i
	match i:
		0:
			a.move("clasped", 3.5 + randf() * 3.0)
		1:
			a.move("stretch", 2.6)
			Sfx.play("idleStretch")
		2:
			a.move("shuffle", 1.4)
			Sfx.play("idleStep")
		3:
			a.move("gaze", 5.0)
			if randf() < 0.5:
				_later(
					1.8,
					func() -> void:
						_bit("streak", Vector2(150 + randf() * 60, 20 + randf() * 15) + Vector2(30, -18), 1.0)
						Sfx.play("idleStar")
				)
		4:
			a.move("bucket", 2.8)
			_later(
				0.9,
				func() -> void:
					_bit("peek", Vector2(53, 103), 1.5)
					_later(0.45, func() -> void: Sfx.play("idleBlub"))
			)
		5:
			a.move("toss", 0.9)
			_later(
				0.38,
				func() -> void:
					Sfx.play("idleToss")
					_skim(o + Vector2(80, 97))
			)
		6:
			a.move("clasped", 2.6)
			a.move("rub", 2.6)
			_later(0.3, func() -> void: Sfx.play("idleRub"))
		7:
			_cloak(2.2)
			_later(
				0.6,
				func() -> void:
					_bit("cloak_fish", o + Vector2(71, 103), 1.5)
					_later(0.45, func() -> void: Sfx.play("idleBlub"))
			)
		8:
			_cloak(1.6)
			_later(
				0.5,
				func() -> void:
					var from := o + Vector2(72, 104.5)
					_bits.append({"kind": "moth", "p": from, "life": 0.0, "max": 4.1, "move": LANTERN - from})
					Sfx.play("idleMoth")
			)
		9:
			_cloak(2.9)
			_later(
				0.45,
				func() -> void:
					var hand := o + Vector2(78, 101)
					var mouth := o + Vector2(71.5, 94)
					_bits.append({"kind": "snack", "p": hand, "life": 0.0, "max": 2.3, "move": mouth - hand})
					for k in 3:
						_later(
							0.25 + k * 0.5,
							func() -> void:
								_bit("crumb", mouth + Vector2(0, 1), 0.85, Vector2((k - 1) * 2, 12))
								Sfx.play("idleCrunch")
						)
			)
		10:
			a.move("flap", 1.5)
			Sfx.play("idleFlap")
			for t: float in [0.2, 0.65, 1.1]:
				_later(
					t,
					func() -> void:
						for k in 3:
							_bit("mote", o + Vector2(66.5 + 4 + (k - 1) * 3, 103.5 - k), 1.8, Vector2((k - 1) * 4, -22))
				)
		11:
			_cloak(2.4)
			_later(
				0.26,
				func() -> void:
					a.move("cloak_glow", 2.4)
					a.move("peek_in", 2.4)
			)
			_later(0.9, func() -> void: Sfx.play("idleComm"))
			_later(2.0, func() -> void: a.move("no_news", 0.7))


## The cloak eased open, held open `secs`, and let fall shut.
func _cloak(secs: float) -> void:
	var a: Angler = main.angler
	a.move("cloak_part", 0.26)
	Sfx.play("idleCloak")
	_later(0.26, func() -> void: a.move("cloak", secs))
	_later(0.26 + secs, func() -> void: Sfx.play("idleCloakShut"))


## A pebble from the hand out over the end of the pier, skipping once to three times before it sinks.
func _skim(from: Vector2) -> void:
	var to := Vector2(from.x + 46 + randf() * 16, 108 + randf() * 5)
	_bits.append({"kind": "pebble", "p": from, "life": 0.0, "max": 0.7, "move": to - from})
	for i in 1 + randi() % 3:
		_later(
			0.7 + i * 0.26,
			func() -> void:
				_bit("ring", to + Vector2(i * 11, -i), 1.6)
				Sfx.play(["idleSkip", "idleSkip1", "idleSkip2"][i])
		)


func _later(secs: float, f: Callable) -> void:
	get_tree().create_timer(secs).timeout.connect(f)


## The angler, poked (owner, 2026-12-08: a number of different things): a hop, a nod, a look up, a laugh, a shrug,
## a puzzled look, a blank stare or a moment with the hands clasped, never the same twice running; poked again and
## again in a few seconds, a startled jump, then a shake of the head.
func _poke_angler() -> void:
	var angler: Angler = main.angler
	_pokes = _pokes + 1 if _t - _poked_at < 2.5 else 1
	_poked_at = _t
	var moves := ["hop", "nod", "lookup", "laugh", "shrug", "puzzled", "stare", "clasped"]
	var name: String
	if _pokes == 4:
		name = "startle"
	elif _pokes >= 6:
		name = "shake"
	else:
		var i := randi() % moves.size()
		if i == _angler_last:
			i = (i + 1) % moves.size()
		_angler_last = i
		name = moves[i]
	var secs := 1.4
	if name == "clasped":
		# Standing about a moment with the hands clasped, a "!" over the hood.
		angler.move("clasped", 1.8)
		angler.rx_mark = "bang"
		get_tree().create_timer(1.2).timeout.connect(func() -> void: angler.rx_mark = "")
	else:
		angler.react(name)
		secs = 0.0
		for f: Dictionary in Angler.reactions[name]:
			secs += float(f["ms"]) / 1000.0
	get_tree().create_timer(secs + 0.1).timeout.connect(
		func() -> void:
			if main.home_free():
				angler.unreact()
	)
	Sfx.play("pokeHey")


func _did(what: String) -> void:
	if did == "" and not Save.data.get("tutorial_done", false):
		did = what


func _bit(kind: String, at: Vector2, secs: float, move := Vector2.ZERO, delay := 0.0) -> void:
	_bits.append({"kind": kind, "p": at, "life": -delay, "max": secs, "move": move})


# --- the tackle box ------------------------------------------------------------------------------------


## One slot of the tackle box: its icon twice the text size, Odile's label on a scrap of paper set a little askew
## (every other one the other way); an empty slot is a dashed outline.
func _tackle_slot(icon: String, tag: String, i: int) -> Control:
	var slot := Control.new()
	slot.custom_minimum_size = Vector2(56, 52)
	var empty := icon == ""
	slot.draw.connect(
		func() -> void:
			var r := Rect2(Vector2.ZERO, slot.size)
			if empty:
				for x in range(0, int(r.size.x), 4):
					slot.draw_rect(Rect2(x, 0, 2, 1), Color(Palette.TACKLE_LIT, 0.55))
					slot.draw_rect(Rect2(x, r.size.y - 1, 2, 1), Color(Palette.TACKLE_LIT, 0.55))
				for y in range(0, int(r.size.y), 4):
					slot.draw_rect(Rect2(0, y, 1, 2), Color(Palette.TACKLE_LIT, 0.55))
					slot.draw_rect(Rect2(r.size.x - 1, y, 1, 2), Color(Palette.TACKLE_LIT, 0.55))
				return
			slot.draw_rect(r, Color(Palette.TACKLE_WELL, 0.55))
			slot.draw_rect(r, Palette.MOSS_DARK, false, 1.0)
	)
	if empty:
		return slot
	var pic := UiBits.label(Icons.swap(icon), 20, Palette.INK)
	pic.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pic.position = Vector2(0, 1)
	pic.size = Vector2(56, 22)
	slot.add_child(pic)
	var paper := Label.new()
	paper.text = tag
	paper.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	paper.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	paper.add_theme_font_size_override("font_size", 10)
	paper.add_theme_color_override("font_color", Palette.PAPER_INK)
	paper.add_theme_constant_override("line_spacing", -3)
	paper.size = Vector2(50, 0)
	# The scrap of paper behind the words (drawn by a holder: a label's own text would come out under it).
	var scrap := Control.new()
	scrap.position = Vector2(3, 21)
	scrap.rotation = deg_to_rad(-2.0 if i % 2 == 0 else 1.5)
	scrap.pivot_offset = Vector2(25, 10)
	scrap.draw.connect(
		func() -> void:
			scrap.draw_rect(Rect2(Vector2(1, 1), paper.size), Color(Palette.VEIL, 0.35))
			scrap.draw_rect(Rect2(Vector2.ZERO, paper.size), Palette.PAPER)
	)
	paper.resized.connect(scrap.queue_redraw)
	scrap.add_child(paper)
	slot.add_child(scrap)
	return slot


func _open_tackle() -> void:
	_tackle_open = true
	Sfx.play("tackleOpen")
	_did("tackle")
	var list := _tackle_slots
	for c in list.get_children():
		c.queue_free()
	var ups: Dictionary = Save.data["upgrades"]
	var i := 0
	for id: String in ["reel", "luck", "line", "anchor", "net", "chum"]:
		var lvl := int(ups.get(id, 0))
		var u := _upgrade(id)
		var icon := ""
		var tag := ""
		if id in ["reel", "luck", "line"]:
			var st: Array = GameData.home["starter_labels"][id]
			icon = st[0]
			tag = st[1] if lvl == 0 else tr("%s. Level %d.") % [str(u.get("name", id)).to_upper(), lvl]
		elif lvl > 0:
			icon = u.get("icon", "")
			tag = "%s." % str(u.get("name", id)).to_upper()
		list.add_child(_tackle_slot(icon, tag, i))
		i += 1
	UiBits.fade_in(_tackle_window)
	_tackle_window.visible = true
	# Centered up and down once laid out, so it never runs off the bottom (owner, 2026-12-08).
	(
		(func() -> void:
			_tackle_window.reset_size()
			_tackle_window.position.y = maxf(2.0, roundf((180.0 - _tackle_window.size.y) / 2.0)))
		. call_deferred()
	)
	_tackle_window.get_node("V/Close").grab_focus.call_deferred()


func _upgrade(id: String) -> Dictionary:
	for u: Dictionary in GameData.upgrades:
		if u["id"] == id:
			return u
	return {}


func _close_tackle() -> void:
	_tackle_window.visible = false
	_tackle_open = false
	Sfx.play("tackleShut")


func _draw_tackle() -> void:
	var off := Vector2.ZERO
	# Rattled while locked: a quick shake side to side.
	var since := _t - _rattle
	if since < 0.4:
		off.x = 1.0 if int(since / 0.05) % 2 == 0 else -1.0
	if _tackle_anim >= 0.0:
		# Out of the cloak and down onto the pier (style.css tackle-out).
		var k := _tackle_anim / 1.7
		if k < 0.3:
			return
		var keys := [
			[0.34, Vector2(31, -12)],
			[0.58, Vector2(15, -19)],
			[0.82, Vector2.ZERO],
			[0.9, Vector2(0, -1)],
			[1.0, Vector2.ZERO]
		]
		var prev := [0.3, Vector2(31, -12)]
		for kf: Array in keys:
			if k <= kf[0]:
				var e: float = (k - prev[0]) / maxf(0.001, kf[0] - prev[0])
				e = 1.0 - pow(1.0 - e, 2.0) if kf[1].y <= prev[1].y else e * e
				off = prev[1].lerp(kf[1], e).round()
				break
			prev = kf
	var lid := Vector2(0, -3) if _tackle_open else Vector2.ZERO
	var r := func(x: float, y: float, w: float, h: float, c: Color) -> void:
		_tackle.draw_rect(Rect2(Vector2(x, y) + off, Vector2(w, h)), c)
	# A worn metal tackle box (owner, 2026-12-08: realistic-ish, nothing samey): lit on the left, shaded on the
	# right, a pressed ridge, rivets, the gold latch, rust spots, little feet; the lid's lip shading the body.
	var lit := Palette.LEAF.lerp(Palette.WHITE, 0.22)
	var shade := Palette.LEAF.lerp(Palette.MOSS_DARK, 0.55)
	if _tackle_open:
		r.call(38, 106, 10, 2, Palette.MOSS_DARK)
		r.call(40, 106, 1, 1, Palette.PINK)
		r.call(43, 106, 2, 1, Palette.STONE)
		r.call(46, 107, 1, 1, Palette.CREAM)
	r.call(38, 108, 10, 5, Palette.LEAF)
	r.call(38, 108, 1, 5, lit)
	r.call(47, 108, 1, 5, shade)
	r.call(38, 108, 10, 1, shade)
	r.call(39, 110, 8, 1, shade)
	r.call(39, 109, 1, 1, lit)
	r.call(46, 109, 1, 1, Palette.STONE)
	r.call(39, 111, 1, 1, Palette.WOOD)
	r.call(45, 111, 2, 1, Palette.WOOD)
	r.call(38, 112, 10, 1, Palette.MOSS_DARK)
	r.call(38, 113, 1, 1, Palette.MOSS_DARK)
	r.call(47, 113, 1, 1, Palette.MOSS_DARK)
	off += lid
	r.call(37, 106, 12, 2, Palette.LEAF)
	r.call(37, 106, 12, 1, lit)
	r.call(48, 106, 1, 2, shade)
	r.call(40, 107, 1, 1, Palette.WOOD)
	r.call(41, 104, 1, 2, Palette.MOSS_DARK)
	r.call(44, 104, 1, 2, Palette.MOSS_DARK)
	r.call(42, 103, 2, 1, Palette.MOSS_DARK)
	r.call(42, 107, 2, 2, Palette.LOCK)
	r.call(42, 107, 1, 1, Palette.CREAM)


# --- the practice cast ---------------------------------------------------------------------------------


func _offer_word() -> void:
	var words: Array = GameData.home["practice_words"]
	var w: String = words.pick_random()
	if w == _last_word:
		w = words[(words.find(w) + 1) % words.size()]
	_last_word = w
	_word = w
	_word_at = 0
	_word_left = 14.0
	# Never on a shimmer (owner, 2026-12-08: the words and the ripples kept apart): the word's whole box, its letters
	# and the hint under it while that shows, clear of each shown shimmer's (its rings, 18 either side, and its
	# arrow above) by a few pixels; failing that, the clearest place tried.
	var font: Font = main._theme.default_font
	var wide := font.get_string_size(w, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
	if _practiced < 2:
		var tiny := UiTheme.tiny()
		wide = maxf(
			wide, tiny.get_string_size(tr("type to practice casting"), HORIZONTAL_ALIGNMENT_LEFT, -1, UiTheme.TINY).x
		)
	var best := -INF
	var best_pos := Vector2.ZERO
	for tries in 40:
		# Only out past the end of the pier (x 94), the whole word clear of it (owner, 2026-12-08); wider over the
		# water after a few tries.
		var half := wide / 2.0 + 2.0
		var lo := 100.0 + half
		var hi := minf(190.0 if tries < 10 else 300.0, _reach()) - half
		# (Anywhere down the water from just under the far shore, so there's room between the shimmers' rows; clear
		# of the dock and the buttons along the bottom, SpotFeatures.word_blocks.)
		var tall := 23.0 if _practiced < 2 else 17.0
		var at := Vector2(lo + randf() * maxf(0.0, hi - lo), 122 + randf() * (178.0 - tall - 107.0)).round()
		var box := Rect2(at.x - half, at.y - 15, half * 2.0, tall)
		var gap := INF
		var blocks := SpotFeatures.word_blocks(main)
		for m: Node2D in main._patches_root.get_children():
			if m.visible:
				blocks.append(Rect2(m.position + Vector2(-18, -21), Vector2(36, 28)))
		for mark: Rect2 in blocks:
			var dx := maxf(mark.position.x - box.end.x, box.position.x - mark.end.x)
			var dy := maxf(mark.position.y - box.end.y, box.position.y - mark.end.y)
			gap = minf(gap, maxf(dx, dy))
		if gap > best:
			best = gap
			best_pos = at
		if gap >= 3.0:
			break
	_word_pos = best_pos
	Sfx.play("blip")


## How far out the gear casts (owner, 2026-12-08: words only where you can reach): the far edge of the furthest
## layer of shimmers it opens (PatchMarker.place's columns).
func _reach() -> float:
	var ps := Rules.patches(main.spot)
	var layers := maxi(1, ps.size() / 2)
	var far := 0
	for p: Dictionary in ps:
		if Rules.patch_open(p, Save.data["upgrades"]):
			far = maxi(far, int(p["layer"]))
	return 108.0 + 142.0 * (far + 1.0) / layers + 14.0


func _drop_word() -> void:
	if _word == "":
		return
	_bit("word_out", _word_pos, 0.7)
	_bits[-1]["word"] = _word
	_word = ""
	_word_code = false


## A letter typed while a word is on the water; true if it was taken.
func type_char(ch: String) -> bool:
	if not _free():
		return false
	if _word == "":
		_secret_key(ch)
		return false
	# Typed out: the cast is on its way and the word drops in a moment; letters till then go nowhere.
	if _word_at >= _word.length():
		return true
	if ch.to_lower() != _word[_word_at]:
		Sfx.play("pokeWood")
		_word_miss = _t
		return true
	_word_at += 1
	Sfx.play("blip")
	if _word_at < _word.length():
		return true
	if _word_code:
		# The box unlocked: the code goes, the lid comes up.
		_word_code = false
		_word = ""
		Save.data["tackle_open"] = true
		Save.write()
		Sfx.play("coin")
		_open_tackle()
		return true
	_practiced += 1
	_cast_to = _word_pos
	_cast_t = 0.0
	# The rod drawn out of the cloak first, then the arm out in front for the cast and the reeling in (CAST_*).
	main.angler.move("cloak_part", CAST_ARM)
	_cast_catch = {}
	get_tree().create_timer(1.0).timeout.connect(_drop_word)
	_did("cast")
	return true


## The practice cast (owner, 2026-12-08: the rod comes out first and the cast goes back then forward; the reeling
## hand turns; the catch shows on the line coming in; the rod goes back into the cloak with the hand): the rod drawn
## out of the cloak, swung back over the shoulder, whipped forward as the lure flies to the word, a splash, the catch
## hooked and reeled back across the water, the far hand cranking (a click a turn), its name rising from the rod tip
## as it lands, and the rod tucked away again.
const CAST_ARM := PracticeRod.ARM
const CAST_FLY := PracticeRod.FLY
const CAST_SPLASH := PracticeRod.SPLASH
const CAST_REEL := PracticeRod.REEL
const CAST_LAND := PracticeRod.LAND
const CAST_END := PracticeRod.END


func _cast_step(delta: float) -> void:
	var was := _cast_t
	_cast_t += delta
	var angler: Angler = main.angler
	if was < CAST_ARM and _cast_t >= CAST_ARM:
		angler.move("toss", CAST_LAND - CAST_ARM)
	angler.toss_driven = _cast_t < CAST_LAND
	angler.toss_turn = _arm_turn()
	if was < CAST_FLY and _cast_t >= CAST_FLY:
		Sfx.play("idleToss")
	if was < CAST_SPLASH and _cast_t >= CAST_SPLASH:
		_bit("ring", _cast_to, 1.6)
		_bit("ring", _cast_to, 1.6, Vector2.ZERO, 0.3)
		for i in 3:
			_bit("drop", _cast_to + Vector2(0, -1), 0.9, Vector2((i - 1) * 3, -5 - (i % 2) * 4))
		Sfx.play("pokeSplash")
		_cast_catch = main.practice_catch()
	if (
		_cast_t > CAST_REEL
		and _cast_t < CAST_LAND
		and int((_cast_t - CAST_REEL) / 0.32) != int((was - CAST_REEL) / 0.32)
	):
		Sfx.play("reelClick")
	# Its wake across the water (owner, 2026-12-08): a ripple spreading either side, left every tenth of a second.
	var reel_k := (_cast_t - CAST_REEL) / (CAST_LAND - CAST_REEL)
	if reel_k > 0.0 and reel_k < 0.8 and int(_cast_t / 0.1) != int(was / 0.1):
		_bit("wake", _cast_to.lerp(Vector2(_tip().x + 4, _cast_to.y), reel_k / 0.8) + Vector2(2, 0), 0.7)
	if was < CAST_LAND and _cast_t >= CAST_LAND:
		angler.move("cloak_part", CAST_END - CAST_LAND)
		if not _cast_catch.is_empty():
			var c := _cast_catch
			Sfx.play("pokeDrop" if c["kind"] == "junk" else "catch")
			var txt := "%s %s" % [c["icon"], c["name"]]
			if c.has("lb"):
				txt += " " + Fmt.lb(float(c["lb"]))
			_label = {"text": txt, "at": _tip() + Vector2(0, -22), "t": _t, "junk": c["kind"] == "junk"}
			# A fish dances off the hook, three hops and a spin, and dives into the bucket (CatchFx; owner,
			# 2026-12-08); junk goes into the angler's pocket instead (owner, 2026-12-09).
			var junk: bool = c["kind"] == "junk"
			_bit("dance", _tip() + Vector2(0, 2), 0.7 if junk else 1.1)
			_bits[-1]["junk"] = junk
			if not junk:
				_bit("burst", _tip() + Vector2(0, -6), 0.6)
			get_tree().create_timer(0.7 if junk else 1.1).timeout.connect(_dance_landed.bind(junk))
	if _cast_t >= CAST_END:
		_cast_t = -1.0
		angler.toss_driven = false


## The arm's swing with the rod (PracticeRod).
func _arm_turn() -> float:
	return PracticeRod.arm_turn(_cast_t)


func _rod_base() -> Vector2:
	return main.angler.position + Angler.STAND_OFFSET


func _tip() -> Vector2:
	if _cast_t < 0.0:
		return _rod_base() + Vector2(93, 86)
	return PracticeRod.tip(_cast_t, _rod_base())


const LEAPER_PARTS := [
	["body", -2, -3, 6, 3],
	["body", -1, -4, 4, 1],
	["belly", -1, -1, 4, 1],
	["fin", -4, -4, 2, 1],
	["fin", -3, -3, 1, 1],
	["fin", -4, -2, 2, 1],
	["eye", 2, -3, 1, 1]
]


## The leaping fish at `k` (0..1) of its arc (style.css poke-leap, each half eased in and out): up `dx` and 10
## px nose up, then down `dx` more and nose into the water, fading in and out at the ends; turned about the
## middle of its body.
func _draw_leaper(at: Vector2, dx: float, k: float) -> void:
	var h := smoothstep(0.0, 1.0, k * 2.0) if k < 0.5 else smoothstep(0.0, 1.0, k * 2.0 - 1.0)
	var off := Vector2(dx * h, -10.0 * h) if k < 0.5 else Vector2(dx + dx * h, -10.0 + 10.0 * h)
	var rot := -40.0 * h if k < 0.5 else -40.0 - 50.0 * h
	var a := minf(1.0, k / 0.1) if k < 0.9 else (1.0 - k) / 0.1
	var mid := Vector2(0, -2)
	var cols := {
		"body": Palette.LEAPER, "belly": Palette.LEAPER_BELLY, "fin": Palette.LEAPER_FIN, "eye": Palette.LEAPER_EYE
	}
	_fx.draw_set_transform(at + off + mid, deg_to_rad(rot))
	for part: Array in LEAPER_PARTS:
		_fx.draw_rect(Rect2(Vector2(part[1], part[2]) - mid, Vector2(part[3], part[4])), Color(cols[part[0]], a))
	_fx.draw_set_transform(Vector2.ZERO)


func _draw_fx() -> void:
	var font: Font = main._theme.default_font
	# The lantern turned up: a bigger, warmer glow and moths round it.
	var lamp := 0.0
	if lantern_up:
		lamp = 1.0
	if _lamp_flash >= 0.0 and _t - _lamp_flash < 1.2:
		lamp += 0.6 * (1.0 - (_t - _lamp_flash) / 1.2)
	if lamp > 0.0:
		for i in 6:
			var rr := 6.0 + i * 3.5
			_fx.draw_circle(LANTERN, rr, Color(Palette.LANTERN_GLOW, 0.05 * lamp))
		_fx.draw_rect(Rect2(90, 99, 3, 3), Color(Palette.LAMP, minf(1.0, lamp)))
	if lantern_up:
		for i in 3:
			var a := _t * (1.6 + i * 0.5) + i * 2.1
			var p := LANTERN + Vector2(cos(a) * (7 + i * 2), sin(a * 1.3) * (4 + i)) + Vector2(0, -2)
			_fx.draw_rect(Rect2(p.round(), Vector2(2 if i < 2 and int(_t * 8) % 2 == 0 else 1, 1)), Palette.CREAM)
	# The ark's running lights flashing back; the moon brightening.
	if _ark_flash >= 0.0 and _t - _ark_flash < 1.3:
		var on := int((_t - _ark_flash) / 0.16) % 2 == 0
		if on:
			var ay: float = main._layer["ark"].position.y
			_fx.draw_rect(Rect2(78, 52 + ay, 1, 1), Palette.PINK)
			_fx.draw_rect(Rect2(96, 52 + ay, 1, 1), Palette.GOOD)
			_fx.draw_rect(Rect2(87, 46 + ay, 1, 1), Palette.WHITE)
	if _moon_flash >= 0.0 and _t - _moon_flash < 1.5:
		_fx.draw_circle(MOON, 13.0, Color(1, 1, 1, 0.25 * (1.0 - (_t - _moon_flash) / 1.5)))
	for b: Dictionary in _bits:
		if b["life"] < 0.0:
			continue
		var k: float = b["life"] / b["max"]
		var p: Vector2 = b["p"] + b["move"] * k
		match b["kind"]:
			"leap":
				_draw_leaper(b["p"], b["move"].x, k)
			"ring":
				# A flat ring on the water, 4 by 1 grown from a third to 2.6 times, easing out (style.css poke-ring).
				var g := lerpf(0.3, 2.6, 1.0 - pow(1.0 - k, 3.0))
				var pts := PackedVector2Array()
				for j in 25:
					pts.append(p + Vector2(cos(j * TAU / 24.0) * 4.0 * g, sin(j * TAU / 24.0) * g))
				_fx.draw_polyline(pts, Color(Palette.STAR_TRAIL, 0.9 * (1.0 - k)), 1.0)
			"dance":
				CatchFx.draw_dance(_fx, k, p, _pocket() if b["junk"] else main.BUCKET_MOUTH, _t, b["junk"])
			"burst":
				CatchFx.sparkles(_fx, p, k, C_GOLD)
			"note":
				Notes.draw_note(_fx, p, b["life"], main._theme.default_font)
			"wake":
				var spread := lerpf(1.0, 5.0, 1.0 - pow(1.0 - k, 2.0))
				var wc := Color(Palette.STAR_TRAIL, 0.7 * (1.0 - k))
				_fx.draw_rect(Rect2(p + Vector2(-spread - 2.0, 0), Vector2(2, 1)), wc)
				_fx.draw_rect(Rect2(p + Vector2(spread, 0), Vector2(2, 1)), wc)
			"drop":
				var y := -4.0 * sin(k * PI) * absf(b["move"].y) / 5.0 if b["move"].y < 0 else 0.0
				_fx.draw_rect(
					Rect2((b["p"] + Vector2(b["move"].x * k, y)).round(), Vector2(1, 1)),
					Color(Palette.SPARK_TRAIL, 1.0 - k)
				)
			"dart":
				_fx.draw_rect(
					Rect2(p.round() - Vector2(4, 0), Vector2(8, 1)), Color(Palette.SPARK_SHADE, 0.5 * (1.0 - k))
				)
			"spark":
				_fx.draw_rect(Rect2(p.round() - Vector2(1, 0), Vector2(3, 1)), Color(Palette.WARM_FLASH, 1.0 - k))
			"vspark":
				_fx.draw_rect(Rect2(p.round() - Vector2(0, 1), Vector2(1, 3)), Color(Palette.WARM_FLASH, 1.0 - k))
			"streak":
				_fx.draw_rect(Rect2((p + Vector2(-30 * k, 18 * k)).round(), Vector2(6, 1)), Color(1, 1, 1, 1.0 - k))
			"peek", "cloak_fish":
				# A fish's head up out of the bucket (or the cloak), blinking, and back down (style.css bucket-peek).
				var up := _plateau3(k, 0.18, 0.3, 0.72, 0.84)
				if up > 0.0:
					var at: Vector2 = (b["p"] + Vector2(0, 2.0 * (1.0 - up))).round()
					_fx.draw_rect(Rect2(at, Vector2(3, 2)), Color(Palette.GOOD, up))
					if k < 0.45 or k > 0.55:
						_fx.draw_rect(Rect2(at + Vector2(2, 0), Vector2(1, 1)), Color(Palette.SHADOW, up))
			"pebble":
				var pp: Vector2 = b["p"] + b["move"] * k + Vector2(0, -18.0 * 4.0 * k * (1.0 - k))
				_fx.draw_rect(Rect2(pp.round() - Vector2(1, 1), Vector2(3, 3)), Color(Palette.INK, 0.25))
				_fx.draw_rect(Rect2(pp.round(), Vector2(1, 1)), Palette.INK)
			"moth":
				# Wobbling off to the lantern, round it twice, and away up (hooks.js CLOAK).
				var d: Vector2 = b["move"]
				var way := [
					Vector2.ZERO,
					Vector2(d.x * 0.2, d.y * 0.2 - 6),
					Vector2(d.x * 0.45, d.y * 0.4 + 2),
					Vector2(d.x * 0.7, d.y * 0.7 - 7),
					d + Vector2(0, -4),
					d + Vector2(4, -1),
					d + Vector2(0, 2),
					d + Vector2(-4, -1),
					d + Vector2(0, -4),
					d + Vector2(4, -1),
					d + Vector2(10, -14)
				]
				var f := k * (way.size() - 1)
				var seg := mini(int(f), way.size() - 2)
				var mp: Vector2 = b["p"] + way[seg].lerp(way[seg + 1], f - seg)
				var fade := 1.0 - maxf(0.0, (k - 0.9) / 0.1)
				_fx.draw_rect(
					Rect2(mp, Vector2(2, 2 if int(b["life"] / 0.06) % 2 == 0 else 1)), Color(Palette.CREAM, fade)
				)
			"snack":
				var life: float = b["life"]
				var sp: Vector2 = b["p"] + b["move"] * (1.0 - pow(1.0 - minf(1.0, life / 0.4), 2.0))
				var w := 2.0 - 0.7 * float(int(life > 0.25) + int(life > 0.75) + int(life > 1.25))
				if w > 0.6:
					_fx.draw_rect(Rect2(sp.round() - Vector2(1, 1), Vector2(round(w), 2)), Palette.LOCK)
			"crumb":
				var cp: Vector2 = b["p"] + b["move"] * k * k
				_fx.draw_rect(Rect2(cp.round(), Vector2(1, 1)), Color(Palette.LOCK, 1.0 - k))
			"mote":
				var ma := minf(1.0, k / 0.2) * (1.0 - k)
				var mo: Vector2 = b["p"] + b["move"] * (1.0 - pow(1.0 - k, 2.0))
				_fx.draw_rect(Rect2(mo - Vector2(1, 1), Vector2(3, 3)), Color(Palette.EYE, 0.25 * ma))
				_fx.draw_rect(Rect2(mo, Vector2(1, 1)), Color(Palette.EYE, ma))
			"word_out":
				_fx.draw_string(
					font,
					p + Vector2(-12, -6 - 4 * k),
					b["word"],
					HORIZONTAL_ALIGNMENT_LEFT,
					-1,
					11,
					Color(C_INK, 1.0 - k)
				)
	# The word on the water, swaying letter by letter; the typed part lit gold.
	if _word != "":
		var x := _word_pos.x - font.get_string_size(_word, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x / 2.0
		var shake := 1.0 if _word_miss >= 0.0 and _t - _word_miss < 0.2 else 0.0
		for i in _word.length():
			var c := _word[i]
			var y: float = round(_word_pos.y - 6) + sin(_t * 2.2 - i * 0.6) * 1.0
			var col := C_GOLD if i < _word_at else Color(Palette.WORD_PALE, 0.85)
			_fx.draw_string(
				font, Vector2(x + shake, y + 1), c, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(Palette.LABEL_SHADOW, 0.6)
			)
			_fx.draw_string(font, Vector2(x + shake, y), c, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, col)
			x += font.get_string_size(c, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		if _practiced < 2 and not _word_code:
			# In the tiny font (owner, 2026-12-08: smaller), on a whole pixel.
			var hint := tr("type to practice casting")
			var hw := UiTheme.tiny().get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, UiTheme.TINY).x
			_fx.draw_string(
				UiTheme.tiny(),
				Vector2(roundf(_word_pos.x - hw / 2.0), _word_pos.y + 2),
				hint,
				HORIZONTAL_ALIGNMENT_LEFT,
				-1,
				UiTheme.TINY,
				Color(Palette.HINT_VIOLET, 0.75)
			)
	# The practice rod, its line and lure.
	if _cast_t >= 0.0 and _cast_t < CAST_END:
		var h := PracticeRod.hand(_cast_t, _rod_base())
		var tip := PracticeRod.draw(_fx, _cast_t, _rod_base())
		# Reeling in: the other arm out of the cloak, its hand on the crank, a turn a click.
		if _cast_t >= CAST_REEL and _cast_t < CAST_LAND:
			Angler.draw_reel(_fx, h, (_cast_t - CAST_REEL) / 0.32 * TAU, _rod_base() + Vector2(73, 97))
		# Before the cast: the lure on a short line under the tip, trailing it.
		if _cast_t < CAST_FLY:
			var hang := PracticeRod.lure_before(_cast_t, _rod_base())
			_fx.draw_line(tip, hang, Color(Palette.LINE, 0.7), 1.0)
			_fx.draw_rect(Rect2(hang, Vector2(1, 1)), Palette.PINK)
			return
		var lure := tip
		var sag := 0.0
		var k := (_cast_t - CAST_FLY) / (CAST_SPLASH - CAST_FLY)
		if k < 1.0:
			# Off the rod fast, slowing as the line drags; up in an arc and down on the word.
			var from := PracticeRod.lure_before(CAST_FLY, _rod_base())
			var kx := 1.0 - pow(1.0 - k, 2.0)
			lure = Vector2(lerpf(from.x, _cast_to.x, kx), lerpf(from.y, _cast_to.y, k) - 22 * 4 * kx * (1.0 - k))
			sag = -6.0 * (1.0 - k)
		elif _cast_t < CAST_REEL:
			lure = _cast_to
			sag = 2.0
		elif _cast_t < CAST_LAND:
			var r := clampf((_cast_t - CAST_REEL) / (CAST_LAND - CAST_REEL), 0.0, 1.0)
			var shore := Vector2(tip.x + 4, _cast_to.y)
			if r < 0.8:
				lure = _cast_to.lerp(shore, r / 0.8) + Vector2(0, sin(r * 18) * 0.3)
				sag = 2.0
			else:
				lure = shore.lerp(tip + Vector2(0, 2), (r - 0.8) / 0.2)
				sag = 1.0 - (r - 0.8) / 0.2
		else:
			return
		var mid := Vector2((tip.x + lure.x) / 2.0, maxf(tip.y, lure.y) + sag)
		var pts := PackedVector2Array()
		for i in 13:
			var u := i / 12.0
			pts.append(tip.lerp(mid, u).lerp(mid.lerp(lure, u), u))
		_fx.draw_polyline(pts, Color(Palette.LINE, 0.7), 1.0)
		if not _cast_catch.is_empty() and _cast_t >= CAST_REEL:
			_draw_hooked(lure)
		else:
			_fx.draw_rect(Rect2(lure, Vector2(1, 1)), Palette.PINK)


func _dance_landed(junk: bool) -> void:
	if junk:
		Sfx.play("cloth")
		return
	Sfx.play("catchLand")
	main._plop = 0.0
	_bit("burst", main.BUCKET_MOUTH, 0.6)


## The angler's pocket, where junk goes: at the cloak's side.
func _pocket() -> Vector2:
	return _rod_base() + Vector2(70, 99)


## What's on the end of the line coming in (owner, 2026-12-08): a fish wriggling, tail flicking, or a lump of junk
## swinging; a little wake behind it while it's on the water.
func _draw_hooked(at: Vector2) -> void:
	var junk: bool = _cast_catch["kind"] == "junk"
	var on_water := at.y >= _cast_to.y - 1.0
	if on_water:
		for i in 3:
			_fx.draw_rect(Rect2(at + Vector2(-4 - i * 3, 2), Vector2(2, 1)), Color(Palette.WHITE, 0.4 - i * 0.12))
	# Hanging from the hook by the mouth: body down, the tail flicking side to side.
	CatchFx.draw_small_fish(_fx, at, 1.0 if int(_t / 0.12) % 2 == 0 else -1.0, junk)


## What the cast brought in, rising from the rod tip, on a dark tag so it reads over the sky by day or night (and
## over the title: it's drawn above it).
func _draw_tag() -> void:
	if not _label.is_empty() and not CatchFx.draw_tag(_tag, _label, _t - _label["t"], main._theme.default_font):
		_label = {}


# --- the UI: the title, the tackle box's window, Call Odile, the Moonpager ------------------------------


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 2
	add_child(layer)
	var ui := Control.new()
	ui.theme = main._theme
	ui.size = Vector2(320, 180)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(ui)
	Screen.attach(layer)
	_ui = ui
	_title = Control.new()
	_title.size = Vector2(320, 80)
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title.visible = false
	# The name in pixel lettering (art/src/title.aseprite, white: each pass below tints it).
	var title_tex: Texture2D = load("res://art/title/title.png")
	var sub_font: Font = load("res://fonts/jersey-10-latin-400-normal.woff2")
	_title.draw.connect(
		func() -> void:
			var size := 34
			var w := float(title_tex.get_width())
			var x := roundf(160.0 - w / 2.0)
			# From the screen's top edge (owner, 2026-12-08): on a laptop's taller screen the title and subtitle sit
			# above the ark; never higher than 12 px over the picture on a very tall one.
			var base := maxf(Screen.rect().position.y, -16.0) + 4.0
			var top := base + _rise
			# Lettering with depth, as the prototype's: a faint ghost below, then a 3-pixel purple extrusion. By day
			# (style.css light), deep violet letters over a pale extrusion.
			var day := DayNight.k >= 0.5
			if not day:
				_title.draw_texture(title_tex, Vector2(x, top + 4), Color(Palette.TITLE_GLOW, 0.12))
			for dy: int in [3, 2, 1]:
				var ex := Palette.WINDOW_HOVER if dy < 3 else Palette.WINDOW
				if day:
					ex = Color(Palette.WHITE, 0.75 if dy < 3 else 0.4)
				_title.draw_texture(title_tex, Vector2(x, top + dy), ex)
			_title.draw_texture(title_tex, Vector2(x, top), Palette.DAY_TITLE if day else Palette.INK)
			# The band of moonlight: the letters lit gold as it passes, left to right (style.css title-shimmer), in
			# three steps out from its middle, two pixels at a time.
			if _shine >= 0.0:
				var band := x - 20.0 + (w + 40.0) * ease(_shine, -2.0)
				var fade := 1.0 if _shine < 0.9 else (1.0 - _shine) / 0.1
				for cx in range(0, int(w), 2):
					var k := ceilf(clampf(1.0 - absf(x + cx + 1.0 - band) / 16.0, 0.0, 1.0) * 3.0) / 3.0
					if k > 0.0:
						_title.draw_texture_rect_region(
							title_tex,
							Rect2(x + cx, top, 2, title_tex.get_height()),
							Rect2(cx, 0, 2, title_tex.get_height()),
							Color(Palette.GOLD.lerp(Palette.CREAM, k), 0.85 * k * fade)
						)
			# The sparkles: a little four-point star growing, turning and gone in a second (style.css title-twinkle).
			for sp: Dictionary in _sparkles:
				var t: float = sp["t"]
				var g := t / 0.4 if t < 0.4 else 1.0 - (t - 0.4) / 0.6
				var arm := roundi(g * 3.0)
				if arm <= 0:
					continue
				var spot: Vector2 = sp["at"]
				var at := (Vector2(x, top + 27 - size * 0.8) + Vector2(w, size * 0.9) * spot).round()
				var col := Color(Palette.GOLD, 0.9 * g)
				var core := 1 if arm > 1 else 0
				_title.draw_rect(
					Rect2(at - Vector2(core, core), Vector2(1 + 2 * core, 1 + 2 * core)), Color(Palette.CREAM, 0.95 * g)
				)
				for d: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
					for k in range(1 + core, arm + 1):
						_title.draw_rect(Rect2(at + d * k, Vector2(1, 1)), col)
			var sub: String = GameData.home["tagline"]
			var sw := sub_font.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
			for i in 4:
				_title.draw_rect(
					Rect2(160 - sw / 2.0 - 8 + i * 2, base + 33 + i, sw + 16 - i * 4, 11 - i * 2),
					Color(Palette.WHITE if day else Palette.VEIL, 0.14 * _sub_a)
				)
			_title.draw_string(
				sub_font,
				Vector2(160 - sw / 2.0 + 1, base + 42),
				sub,
				HORIZONTAL_ALIGNMENT_LEFT,
				-1,
				10,
				Color(Palette.WHITE, 0.7 * _sub_a) if day else Color(Palette.SUB_SHADOW, 0.8 * _sub_a)
			)
			_title.draw_string(
				sub_font,
				Vector2(160 - sw / 2.0, base + 41),
				sub,
				HORIZONTAL_ALIGNMENT_LEFT,
				-1,
				10,
				Color(Palette.DAY_SUB if day else Palette.INK, _sub_a)
			)
	)
	DayNight.shown.connect(func(_k: float) -> void: _title.queue_redraw())
	ui.add_child(_title)
	_tag.draw.connect(_draw_tag)
	ui.add_child(_tag)
	# The tackle box's window.
	_tackle_window = PanelContainer.new()
	_tackle_window.visible = false
	_tackle_window.position = Vector2(66, 8)
	_tackle_window.custom_minimum_size = Vector2(188, 0)
	var v := VBoxContainer.new()
	v.name = "V"
	_tackle_window.add_child(v)
	var head := Label.new()
	head.text = "Tackle box"
	head.add_theme_color_override("font_color", C_GOLD)
	v.add_child(head)
	# The prototype's (style.css .tackle-slots): a green tray of six slots, three across, the gear above and the
	# skills below; each holds its icon and Odile's paper label, an empty one only dashes.
	var slots := GridContainer.new()
	slots.name = "Slots"
	_tackle_slots = slots
	slots.columns = 3
	slots.add_theme_constant_override("h_separation", 4)
	slots.add_theme_constant_override("v_separation", 4)
	slots.draw.connect(
		func() -> void:
			var r := Rect2(Vector2(-4, -4), slots.size + Vector2(8, 8))
			slots.draw_rect(r, Color(Palette.TACKLE, 0.35))
			slots.draw_rect(r, Palette.MOSS_DARK, false, 2.0)
	)
	var tray := MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		tray.add_theme_constant_override("margin_" + side, 4)
	tray.add_child(slots)
	v.add_child(tray)
	var close := Button.new()
	close.name = "Close"
	close.text = "Close"
	close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close.pressed.connect(_close_tackle)
	v.add_child(close)
	ui.add_child(_tackle_window)
	_shell_btn = Button.new()
	# Its own picture (art/src/hud.aseprite: the spiral shell, its glowing window, the aerial), not a word or the
	# pager emoji (owner, 2026-12-08: obvious at a glance).
	# (The whole picture, aerial and all, on the middle of the button's face: rows 3 to 18 of a face 1 to 20.)
	_shell_btn.icon = load("res://art/hud/earshell.png")
	_shell_btn.tooltip_text = tr("Moonpager")
	_shell_btn.visible = false
	_shell_btn.pressed.connect(open_earshell)
	ui.add_child(_shell_btn)
	# Room for the 16 px picture with 3 px of face round it (and the two shade rows under), the picture centered.
	_shell_btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_shell_btn.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
	_shell_btn.custom_minimum_size = Vector2(24, 24)
	_shell_btn.size = _shell_btn.get_combined_minimum_size()
	_shell_btn.position = Vector2(4, 176.0 - _shell_btn.size.y)  # (on main's bottom row, BOTTOM_ROW)
	var tip := UiBits.label(tr("Call Odile when you're ready"), 10, Palette.INK)
	tip.theme = main._theme
	# The capitals' middle on the arrow's (its rows -3 to 3: y 0.5), from the font's own ascent (owner, 2026-12-09).
	var asc: float = main._theme.default_font.get_ascent(10)
	tip.position = Vector2(8, roundf(0.5 - asc + UiTheme.CAP_10 / 2.0))
	_call_tip.add_child(tip)
	_call_tip.draw.connect(
		func() -> void:
			# The arrow: pointing left at the Moonpager.
			for i in 4:
				_call_tip.draw_rect(Rect2(i, -i, 1, 1 + i * 2), Palette.GOLD)
	)
	ui.add_child(_call_tip)
	_device = Device.new()
	_device.visible = false
	_device.call_odile.connect(
		func() -> void:
			_calling = true
			_device.close()
			# The call she's waiting for, if there is one; otherwise just ringing her again.
			if _call_wanted:
				_call_wanted = false
				call_odile.emit()
			else:
				earshell_call.emit()
	)
	_device.closed.connect(_put_away_earshell)
	# An app chosen on the Moonpager: put it away and open that page (the Logbook).
	_device.open_app.connect(
		func(id: String) -> void:
			_device.close()
			main.open_page(id)
	)
	ui.add_child(_device)


## The Moonpager taken out: the hand eases the cloak open, the Moonpager glowing inside, then it's held out in
## front to look at (its screen lighting the hood) as the device comes up.
func open_earshell() -> void:
	if not main.home_free() or _shell_busy:
		return
	_drop_word()
	_shell_busy = true
	var angler: Angler = main.angler
	angler.call_pose = "part"
	Sfx.play("idleCloak")
	var tw := create_tween()
	tw.tween_interval(0.26)
	tw.tween_callback(func() -> void: angler.call_pose = "open")
	tw.tween_interval(0.34)
	tw.tween_callback(
		func() -> void:
			angler.call_pose = "call"
			_shell_busy = false
			_device.open()
	)


## Put back: lowered, the cloak pulled open, tucked inside, the cloak let fall shut. Calling Odile from it
## leaves it in hand for the call.
func _put_away_earshell() -> void:
	if _calling:
		_calling = false
		return
	# Put away without calling her: the button to call her is back.
	var angler: Angler = main.angler
	_shell_busy = true
	angler.call_pose = "held"
	var tw := create_tween()
	tw.tween_interval(0.25)
	tw.tween_callback(func() -> void: angler.call_pose = "open")
	tw.tween_interval(0.4)
	tw.tween_callback(func() -> void: angler.call_pose = "part")
	tw.tween_interval(0.2)
	tw.tween_callback(
		func() -> void:
			angler.call_pose = ""
			_shell_busy = false
			Sfx.play("idleCloakShut")
	)


func tackle_or_device_open() -> bool:
	return _tackle_open or _device.visible


func close_open() -> void:
	if _tackle_open:
		_close_tackle()
	elif _device.visible:
		_device.close()


func _unhandled_input(event: InputEvent) -> void:
	if _tackle_open and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause")):
		get_viewport().set_input_as_handled()
		_close_tackle()


## 0 until `a`, easing up to 1 by `b`, held to `c`, easing back to 0 by `d`.
static func _plateau3(k: float, a: float, b: float, c: float, d: float) -> float:
	var u := 0.0
	if k >= a and k < b:
		u = (k - a) / (b - a)
	elif k >= b and k < c:
		u = 1.0
	elif k >= c and k < d:
		u = 1.0 - (k - c) / (d - c)
	return u * u * (3.0 - 2.0 * u)
