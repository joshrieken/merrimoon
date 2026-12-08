class_name Home
extends Node2D
## The lake between trips, as the prototype's Home page and its Poke hook: the title over the lake, the tackle box
## on the pier (out of the cloak the first time, as Odile hangs up after her hello; clicked, the lid lifts and its
## window shows the gear with Odile's labels), things that answer a click (the lantern turns up and moths come,
## or back down; the ark's lights flash back; the bucket knocks and a fish peeks out; the angler does a little
## something; rings on the water, a spark in the sky, the moon brightens and a star shoots past), and now and then
## a word floating over the water to type for a practice cast (it always brings something in: junk mostly, else
## a small fish, into the bag). Before Odile's second call "Call Odile" waits once a practice cast has landed;
## after it, the Earshell (Contacts, Keypad, Apps) calls her again.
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
var _fx: Node2D
var _bits: Array = []
var _ark_flash := -1.0
var _moon_flash := -1.0
var _lamp_flash := -1.0
var _word := ""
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
var _call_btn: Button
var _call_wanted := false
## Where the fish leaps before Call Odile comes in.
const LEAP_AT := Vector2(186, 138)
var _secret := ""
var _flash_box: PanelContainer
var _ui: Control
var _shell_btn: Button
var _device: Device
## The Earshell coming out or going back (the cloak moving): no other click starts it meanwhile.
var _shell_busy := false
## Closed by calling Odile from Contacts: the call takes the Earshell over.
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
		_title_k = 0.0
	_title_shown = on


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
		_call_btn.visible = false
		return
	if was or _call_btn.visible:
		return
	# Reduced motion: no fish first (hooks.js FishFirst), the button comes straight in.
	var motion := Settings.motion_ok()
	if motion:
		_leap(LEAP_AT, 6.0, true)
	get_tree().create_timer(1.7 if motion else 0.01).timeout.connect(
		func() -> void:
			if _call_wanted and not _call_btn.visible:
				_call_btn.visible = true
				_call_btn.modulate.a = 0.0
				create_tween().tween_property(_call_btn, "modulate:a", 1.0, 0.6).set_ease(Tween.EASE_OUT)
				_call_btn.grab_focus.call_deferred()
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
	if _title_shown:
		_title_k = minf(1.0, _title_k + delta / 2.4)
	else:
		_title_k = maxf(0.0, _title_k - delta / 0.4)
	_twinkle(delta)
	_title.modulate.a = _title_k
	_title.visible = _title_k > 0.0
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
	elif tackle_out and _cast_t < 0.0:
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


# --- clicks on the lake --------------------------------------------------------------------------------


## A click at `p` (scene units) while home: whatever is there answers.
func poke(p: Vector2) -> void:
	if not _free():
		return
	var angler: Angler = main.angler
	var fig := Rect2(angler.position + Vector2(59, 74), Vector2(16, 34))
	if tackle_out and TACKLE.grow(2).has_point(p):
		_open_tackle()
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


## The angler, poked: a hop, a nod, a look round, or a moment with the hands clasped; never the same twice running.
func _poke_angler() -> void:
	var angler: Angler = main.angler
	var i := randi() % 4
	if i == _angler_last:
		i = (i + 1) % 4
	_angler_last = i
	if i == 3:
		# Standing about a moment with the hands clasped, a "!" over the hood.
		angler.move("clasped", 1.8)
		angler.rx_mark = "bang"
		get_tree().create_timer(1.2).timeout.connect(func() -> void: angler.rx_mark = "")
	else:
		angler.react(["hop", "nod", "lookup"][i])
	get_tree().create_timer(1.4).timeout.connect(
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


func _open_tackle() -> void:
	_tackle_open = true
	Sfx.play("tackleOpen")
	_did("tackle")
	var list: VBoxContainer = _tackle_window.get_node("V/Slots")
	for c in list.get_children():
		c.queue_free()
	var ups: Dictionary = Save.data["upgrades"]
	for id: String in ["reel", "luck", "line", "anchor", "net", "chum"]:
		var row := Label.new()
		row.add_theme_font_size_override("font_size", 11)
		var lvl := int(ups.get(id, 0))
		var u := _upgrade(id)
		if id in ["reel", "luck", "line"]:
			var st: Array = GameData.home["starter_labels"][id]
			row.text = (
				"%s %s" % [st[0], st[1]]
				if lvl == 0
				else tr("%s %s. Level %d.") % [st[0], str(u.get("name", id)).to_upper(), lvl]
			)
		elif lvl > 0:
			row.text = "%s %s." % [u.get("icon", ""), str(u.get("name", id)).to_upper()]
		else:
			row.text = "   (empty)"
			row.add_theme_color_override("font_color", Palette.FRAME_DIM)
		list.add_child(row)
	_tackle_window.visible = true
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
	if _tackle_open:
		r.call(38, 106, 10, 2, Palette.MOSS_DARK)
		r.call(40, 106, 1, 1, Palette.PINK)
		r.call(43, 106, 2, 1, Palette.STONE)
		r.call(46, 107, 1, 1, Palette.CREAM)
	r.call(38, 108, 10, 5, Palette.LEAF)
	r.call(38, 112, 10, 1, Palette.MOSS_DARK)
	r.call(39, 111, 1, 1, Palette.WOOD)
	r.call(46, 110, 1, 2, Palette.WOOD)
	r.call(44, 110, 2, 1, Palette.MOSS_DARK)
	off += lid
	r.call(37, 106, 12, 2, Palette.LEAF)
	r.call(37, 106, 12, 1, Palette.LEAF)
	r.call(41, 105, 4, 1, Palette.MOSS_DARK)
	r.call(42, 107, 2, 2, Palette.LOCK)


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
	_word_pos = Vector2(120 + randf() * 50, 126 + randf() * 6).round()
	Sfx.play("blip")


func _drop_word() -> void:
	if _word == "":
		return
	_bit("word_out", _word_pos, 0.7)
	_bits[-1]["word"] = _word
	_word = ""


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
	_practiced += 1
	_cast_to = _word_pos
	_cast_t = 0.0
	# The arm out in front for the whole cast (the prototype holds `toss` 3.6 s).
	main.angler.move("toss", 3.6)
	_cast_catch = {}
	get_tree().create_timer(1.0).timeout.connect(_drop_word)
	_did("cast")
	return true


## The cast: a short rod out of the cloak, the lure on an arc to the word, a splash, the catch hooked, reeled
## back across the water (a click a turn), and its name rising from the rod tip as it lands (hooks.js castTo).
func _cast_step(delta: float) -> void:
	var was := _cast_t
	_cast_t += delta
	if was < 0.38 and _cast_t >= 0.38:
		Sfx.play("idleToss")
	if was < 1.03 and _cast_t >= 1.03:
		_bit("ring", _cast_to, 1.6)
		_bit("ring", _cast_to, 1.6, Vector2.ZERO, 0.3)
		for i in 3:
			_bit("drop", _cast_to + Vector2(0, -1), 0.9, Vector2((i - 1) * 3, -5 - (i % 2) * 4))
		Sfx.play("pokeSplash")
		_cast_catch = main.practice_catch()
	if _cast_t > 1.48 and _cast_t < 2.98 and int((_cast_t - 1.48) / 0.32) != int((was - 1.48) / 0.32):
		Sfx.play("reelClick")
	if was < 2.98 and _cast_t >= 2.98 and not _cast_catch.is_empty():
		var c := _cast_catch
		Sfx.play("pokeDrop" if c["kind"] == "junk" else "catch")
		var txt := "%s %s" % [c["icon"], c["name"]]
		if c.has("lb"):
			txt += " " + Fmt.lb(float(c["lb"]))
		_label = {"text": txt, "at": _tip() + Vector2(0, -4), "t": _t, "junk": c["kind"] == "junk"}
	if _cast_t >= 3.6:
		_cast_t = -1.0


func _hand() -> Vector2:
	return main.angler.position + Vector2(80, 97) + Angler.STAND_OFFSET


func _tip() -> Vector2:
	return _hand() + Vector2(13, -11)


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
					Rect2(mp.round(), Vector2(2, 2 if int(b["life"] / 0.06) % 2 == 0 else 1)),
					Color(Palette.CREAM, fade)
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
				_fx.draw_rect(Rect2(mo.round() - Vector2(1, 1), Vector2(3, 3)), Color(Palette.EYE, 0.25 * ma))
				_fx.draw_rect(Rect2(mo.round(), Vector2(1, 1)), Color(Palette.EYE, ma))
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
			var y: float = _word_pos.y - 6 + round(sin(_t * 2.2 - i * 0.6) * 1.0)
			var col := C_GOLD if i < _word_at else Color(Palette.WORD_PALE, 0.85)
			_fx.draw_string(
				font, Vector2(x + shake, y + 1), c, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(Palette.LABEL_SHADOW, 0.6)
			)
			_fx.draw_string(font, Vector2(x + shake, y), c, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, col)
			x += font.get_string_size(c, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		if _practiced < 2:
			var hint := tr("type to practice casting")
			var hw := font.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
			_fx.draw_string(
				font,
				Vector2(_word_pos.x - hw / 2.0, _word_pos.y + 3),
				hint,
				HORIZONTAL_ALIGNMENT_LEFT,
				-1,
				10,
				Color(Palette.HINT_VIOLET, 0.6)
			)
	# The practice rod, its line and lure.
	if _cast_t >= 0.38 and _cast_t < 3.22:
		var h := _hand()
		var tip := _tip()
		_fx.draw_line(h, tip, Palette.CLOAK, 1.0)
		_fx.draw_rect(Rect2(h + Vector2(1, -1), Vector2(2, 2)), Palette.STONE)
		var lure := tip
		var sag := 0.0
		var k := (_cast_t - 0.38) / 0.65
		if k < 1.0:
			lure = tip.lerp(_cast_to, k) + Vector2(0, -22 * 4 * k * (1.0 - k))
			sag = -6.0 * (1.0 - k)
		elif _cast_t < 1.48:
			lure = _cast_to
			sag = 2.0
		else:
			var r := clampf((_cast_t - 1.48) / 1.5, 0.0, 1.0)
			var shore := Vector2(tip.x + 4, _cast_to.y)
			if r < 0.8:
				lure = _cast_to.lerp(shore, r / 0.8) + Vector2(0, sin(r * 18) * 0.3)
				sag = 2.0
			else:
				lure = shore.lerp(tip + Vector2(0, 2), (r - 0.8) / 0.2)
				sag = 1.0 - (r - 0.8) / 0.2
		var mid := Vector2((tip.x + lure.x) / 2.0, maxf(tip.y, lure.y) + sag)
		var pts := PackedVector2Array()
		for i in 13:
			var u := i / 12.0
			pts.append(tip.lerp(mid, u).lerp(mid.lerp(lure, u), u))
		_fx.draw_polyline(pts, Color(Palette.LINE, 0.7), 1.0)
		var lc := Palette.PINK
		if not _cast_catch.is_empty() and _cast_t >= 1.48:
			lc = Palette.STONE if _cast_catch["kind"] == "junk" else Palette.LINE
			_fx.draw_rect(Rect2(lure.round() + Vector2(-1, 0), Vector2(3, 2)), lc)
		else:
			_fx.draw_rect(Rect2(lure.round(), Vector2(1, 1)), lc)
	# What the cast brought in, rising from the rod tip.
	if not _label.is_empty():
		var age: float = _t - _label["t"]
		if age > 2.2:
			_label = {}
		else:
			var txt: String = _label["text"]
			var w := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
			var at: Vector2 = _label["at"] + Vector2(-w / 2.0 + 10, -6 * age)
			var a := minf(1.0, (2.2 - age) / 0.5)
			_fx.draw_string(
				font, at + Vector2(0, 1), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(Palette.LABEL_SHADOW, 0.7 * a)
			)
			_fx.draw_string(
				font,
				at,
				txt,
				HORIZONTAL_ALIGNMENT_LEFT,
				-1,
				10,
				Color(Palette.JUNK_LABEL, a) if _label["junk"] else Color(C_GOLD, a)
			)


# --- the UI: the title, the tackle box's window, Call Odile, the Earshell ------------------------------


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
	var title_font := FontFile.new()
	title_font = load("res://fonts/pirata-one-latin-400-normal.woff2")
	var sub_font: Font = load("res://fonts/jersey-10-latin-400-normal.woff2")
	_title.draw.connect(
		func() -> void:
			var word := "Merrimoon"
			var size := 34
			var w := title_font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
			var x := 160.0 - w / 2.0
			# Lettering with depth, as the prototype's: a faint ghost below, then a 3-pixel purple extrusion.
			_title.draw_string(
				title_font, Vector2(x, 56), word, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(Palette.TITLE_GLOW, 0.12)
			)
			for dy: int in [3, 2, 1]:
				_title.draw_string(
					title_font,
					Vector2(x, 52 + dy),
					word,
					HORIZONTAL_ALIGNMENT_LEFT,
					-1,
					size,
					Palette.WINDOW_HOVER if dy < 3 else Palette.WINDOW
				)
			_title.draw_string(title_font, Vector2(x, 52), word, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Palette.INK)
			# The band of moonlight: each letter lit gold as it passes, left to right (style.css title-shimmer).
			if _shine >= 0.0:
				var band := x - 20.0 + (w + 40.0) * ease(_shine, -2.0)
				var fade := 1.0 if _shine < 0.9 else (1.0 - _shine) / 0.1
				for i in word.length():
					var cx := x + title_font.get_string_size(word.substr(0, i), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
					var cw := title_font.get_string_size(word[i], HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
					var k := clampf(1.0 - absf(cx + cw / 2.0 - band) / 16.0, 0.0, 1.0)
					if k > 0.0:
						# A soft gold glow round the lit letter, then the letter itself warmed (the prototype's drop-shadow).
						for g: Vector2 in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]:
							_title.draw_char(
								title_font, Vector2(cx, 52) + g, word[i], size, Color(Palette.GOLD, 0.3 * k * fade)
							)
						_title.draw_char(
							title_font,
							Vector2(cx, 52),
							word[i],
							size,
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
				var at := (Vector2(x, 52 - size * 0.8) + Vector2(w, size * 0.9) * spot).round()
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
					Rect2(160 - sw / 2.0 - 8 + i * 2, 63 + i, sw + 16 - i * 4, 11 - i * 2), Color(Palette.VEIL, 0.14)
				)
			_title.draw_string(
				sub_font,
				Vector2(160 - sw / 2.0 + 1, 72),
				sub,
				HORIZONTAL_ALIGNMENT_LEFT,
				-1,
				10,
				Color(Palette.SUB_SHADOW, 0.8)
			)
			_title.draw_string(
				sub_font, Vector2(160 - sw / 2.0, 71), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Palette.INK
			)
	)
	ui.add_child(_title)
	# The tackle box's window.
	_tackle_window = PanelContainer.new()
	_tackle_window.visible = false
	_tackle_window.position = Vector2(84, 30)
	_tackle_window.custom_minimum_size = Vector2(152, 0)
	var v := VBoxContainer.new()
	v.name = "V"
	_tackle_window.add_child(v)
	var head := Label.new()
	head.text = "Tackle box"
	head.add_theme_color_override("font_color", C_GOLD)
	v.add_child(head)
	var slots := VBoxContainer.new()
	slots.name = "Slots"
	slots.add_theme_constant_override("separation", -1)
	v.add_child(slots)
	var close := Button.new()
	close.name = "Close"
	close.text = "Close"
	close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close.pressed.connect(_close_tackle)
	v.add_child(close)
	ui.add_child(_tackle_window)
	# Call Odile, in the middle near the bottom; the Earshell at the bottom left.
	_call_btn = Button.new()
	_call_btn.text = "Call Odile"
	_call_btn.visible = false
	_call_btn.pressed.connect(
		func() -> void:
			Sfx.play("click")
			_call_btn.visible = false
			_call_wanted = false
			call_odile.emit()
	)
	ui.add_child(_call_btn)
	_call_btn.size = _call_btn.get_combined_minimum_size() + Vector2(10, 4)
	_call_btn.position = Vector2(160 - _call_btn.size.x / 2.0, 158)
	_shell_btn = Button.new()
	_shell_btn.text = "Earshell"
	_shell_btn.visible = false
	_shell_btn.focus_mode = Control.FOCUS_NONE
	_shell_btn.pressed.connect(open_earshell)
	ui.add_child(_shell_btn)
	_shell_btn.size = _shell_btn.get_combined_minimum_size()
	_shell_btn.position = Vector2(4, 166)
	_device = Device.new()
	_device.visible = false
	_device.call_odile.connect(
		func() -> void:
			_calling = true
			_device.close()
			earshell_call.emit()
	)
	_device.closed.connect(_put_away_earshell)
	ui.add_child(_device)


## The Earshell taken out: the hand eases the cloak open, the Earshell glowing inside, then it's held out in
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
