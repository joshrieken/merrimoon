extends Node2D
## Stillglass Lake: the scene (layers rendered from the prototype, art/stillglass), the patches on the water,
## and a trip from cast to report. One screen for the slice (docs/PORT.md); it moves into its own scenes as
## the game grows.
##
## States: PICK (choose a patch: arrows/stick or click), CARD (its fish and Cast), TRIP (Odile's notes, then
## typing the passage), REPORT (the result; any confirm goes back to the water). Keys type only in TRIP.

enum State { OPENING, CALL, LOOK, MAP, PAGE, TUNE, PICK, CARD, CASTING, TRIP, LANDING, REPORT, TRAVEL }

const LAYERS := ["back", "stars", "shimmer", "ark", "pier", "bucket"]
const ROD := Palette.DEEP_NIGHT
const LINE := Palette.LINE
const PATCH_Y := 131.0
const C_REST := Palette.FRAME
const C_DONE := Palette.FRAME_DIM
const C_GOLD := Palette.GOLD
const C_INK := Palette.SHADOW
const C_BAD := Palette.BAD
const C_BLUE := Palette.BLUE

var state := State.PICK
var spot: Dictionary
var patch_list: Array = []
var selected := 0
var trip: Trip
var fight: Fight
var bob := Vector2(150, 132)
var bob_dip := 0.0
var line_out := false
## Fish coming up on the line out of the water and over into the bucket (hooks.js reelIn): each {t, dur, w, col,
## from}; the newest has the line.
var _flights: Array = []
## Drops thrown up at the bobber: the drops as a fish leaves the water, the splash (style.css drop, splash).
var _drops: Array = []
## The quick cast back out after a catch: how far along (1 = the bobber is on the water).
var _recast := 1.0
var _plop := -1.0
## The passage box's flash when a fish is landed, its rarity's color (style.css land-flash).
var _land_flash: Panel
var _run_flash: Panel
var _slip_glow: Panel
## When the fish bit and when the last typo was (the clock, ms; -1 none): the bite's rings, the line's jolt.
var _bit_at := -1.0
var _slip_at := -1.0
var guiding := false
var slip_ms := -1
var tick_left := 0.0

var _layer := {}
var _t := 0.0
var _theme: Theme
var _ui: Control
var _patches_root: Node2D
var _line: Node2D
var _lilies: Node2D
var _features: SpotFeatures
var _go_fish: Button
var hud: Hud
var _page: ScreenWindow
var _page_kind := ""
var angler: Angler
var _note_up := false
var camera: Camera2D
var opening: Opening
var home: Home
var comm: Comm
var _card: PanelContainer
var _hint: Label
var _passage_box: PanelContainer
var _passage: RichTextLabel
var _tension: ProgressBar
var _spares: Label
## The trip's skill buttons, in key order ([ ] \\, or Alt+1/2/3).
var _skills: HBoxContainer
## WPM, accuracy and fish so far (the prototype's trip hud).
var _stats: Label
## Odile's briefing note before the countdown (hooks.js briefing): her face, an emote, her lines for a first
## visit, "Press any key to start".
var _brief: PanelContainer
var _brief_face: OdileFace
var _brief_emote: Label
var _brief_text: RichTextLabel
var _brief_at := 0
var _cast_target := Vector2.ZERO
## The countdown over the passage (the prototype's .countdown): a dark veil and a big gold number.
var _count_box: ColorRect
var _count: Label
var _tip: PanelContainer
var _tip_text: RichTextLabel
var _report: PanelContainer
var _tuning: Tuning
var _menu: Menu
## The game's clock in ms: it stops while the menu has the game paused, so a trip waits too.
var _clock := 0.0


func _ready() -> void:
	_fit_window()
	spot = GameData.spot(int(Save.data.get("spot", 0)))
	if spot.is_empty() or not Rules.in_build(spot) or not Rules.is_open(Save.data, spot):
		spot = GameData.spot(0)
	for name in LAYERS:
		var s := Sprite2D.new()
		s.texture = load("res://art/stillglass/%s.png" % name)
		s.centered = false
		add_child(s)
		_layer[name] = s
	# The lily pads, over the water and under its shimmer: each bobs on its own slow swell.
	_lilies = Node2D.new()
	_lilies.draw.connect(_draw_lilies)
	add_child(_lilies)
	move_child(_lilies, LAYERS.find("stars") + 1)
	# Fireflies and the lantern's moths, over the water and under the pier.
	var critters := Critters.new()
	add_child(critters)
	move_child(critters, _layer["pier"].get_index())
	# The spot's own things on the lake (the Reedbed's reeds), over the water, under the pier.
	_features = SpotFeatures.new()
	add_child(_features)
	move_child(_features, _layer["pier"].get_index())
	_patches_root = Node2D.new()
	add_child(_patches_root)
	move_child(_patches_root, LAYERS.find("pier"))
	angler = Angler.new()
	add_child(angler)
	angler.position.x = Angler.HOME_X
	# The rod, line and bobber, above the pier and the angler.
	_line = Node2D.new()
	_line.draw.connect(_draw_line)
	add_child(_line)
	camera = Camera2D.new()
	camera.anchor_mode = Camera2D.ANCHOR_MODE_FIXED_TOP_LEFT
	add_child(camera)
	camera.make_current()
	_build_ui()
	hud = Hud.new()
	hud.pressed.connect(_on_dock)
	add_child(hud)
	if OS.is_debug_build():
		add_child(DebugOverlay.new(self))
	_dress_spot()
	Ambience.set_spot(int(spot["id"]))
	home = Home.new(self)
	add_child(home)
	home.call_odile.connect(func(): _start_call("main"))
	home.earshell_call.connect(func(): _start_call("again"))
	# The first launch opens out in space and lands on the pier (Opening); after that, straight to the lake.
	if not Save.data.get("opened", false):
		state = State.OPENING
		_hint.visible = false
		opening = Opening.new(self)
		opening.finished.connect(_after_opening)
		add_child(opening)
	else:
		Music.begin()
		Ambience.begin()
		_after_opening()


func _after_opening() -> void:
	if not Save.data.get("opened", false):
		Save.data["opened"] = true
		Save.write()
	angler.visible = true
	# A first visit: Odile calls as you land, before the title or the music (STORY.md "The first visit").
	if not heard_hello():
		_start_call("hello")
	else:
		_arrive()


func heard_hello() -> bool:
	return Save.data.get("tutorial_done", false) or "hello" in Save.data["notes_seen"]


## The music, as the landing plays out: on a first visit it waits for Odile's hello to end.
func landing_music() -> void:
	if heard_hello():
		Music.begin()


## Home: the tackle box on the pier; before Odile's second call a look around (Call Odile once a practice cast
## has landed), else the tuning if the reel isn't tuned yet, else the patches.
func _arrive() -> void:
	Music.begin()
	home.show_tackle()
	if not Save.data.get("tutorial_done", false):
		state = State.LOOK
		_hint.visible = false
		home.show_call_button(Save.data.get("practiced", false))
	elif Save.tuned():
		_show_patches()
	else:
		open_tuning()


## Odile on the comm: "hello" (the first visit's first call), "main" (calling her back: the rest of it, then the
## tuning) or "again" (calling her from the Earshell after that: the next of her sets, in order, round again).
func _start_call(kind: String) -> void:
	state = State.CALL
	_hint.visible = false
	_card.visible = false
	home.show_call_button(false)
	for m in _patches_root.get_children():
		m.queue_free()
	var calls: Dictionary = GameData.odile["home"]
	var lines: Array
	var last := tr("Done")
	match kind:
		"hello":
			lines = calls["hello"]
			last = tr("Look around")
		"main":
			lines = calls["main"].duplicate()
			if home.did != "" and calls["did"].has(home.did):
				lines.insert(1, calls["did"][home.did])
			last = tr("Done") if Save.tuned() else tr("Tune my reel")
		_:
			var sets: Array = calls["again"]
			lines = sets[int(Save.data.get("calls", 0)) % sets.size()]
	comm = Comm.new(self, lines, kind == "hello", last)
	# Called from the Earshell: it's already out and in hand.
	comm.in_hand = angler.call_pose == "call"
	comm.ended.connect(_after_call.bind(kind))
	add_child(comm)


func _after_call(kind: String) -> void:
	comm = null
	match kind:
		"hello":
			Save.data["notes_seen"].append("hello")
			Save.write()
			# She hangs up: the title comes in, the music starts, the tackle box comes out of the cloak.
			Music.begin()
			home.show_tackle(true)
			state = State.LOOK
			home.show_call_button(Save.data.get("practiced", false))
		"main":
			Save.data["tutorial_done"] = true
			Save.write()
			if Save.tuned():
				_show_patches()
			else:
				open_tuning()
		_:
			Save.data["calls"] = int(Save.data.get("calls", 0)) + 1
			Save.write()
			_show_patches()


## The dock: Home back to the lake, Fish the map, the shop, the bag and the logbook as pages over it.
func _on_dock(which: String) -> void:
	if not state in [State.PICK, State.PAGE, State.MAP]:
		return
	_close_overlays()
	match which:
		"home":
			_show_patches()
		"fish":
			state = State.PICK
			open_map()
		_:
			open_page(which)


## Closes the page or the map that's open, without going back to the patches.
func _close_overlays() -> void:
	for c in get_children():
		if c is ScreenWindow or c is SpotMap:
			c.closed.disconnect(_show_patches)
			c.queue_free()
	_page = null


## A page over the lake: "shop", "bag" or "log".
func open_page(which: String) -> void:
	state = State.PAGE
	_hint.visible = false
	_card.visible = false
	for m in _patches_root.get_children():
		m.queue_free()
	_page_kind = which
	match which:
		"shop":
			_page = Shop.new()
		"bag":
			_page = Bag.new()
		_:
			_page = Logbook.new()
	_page.closed.connect(_show_patches)
	add_child(_page)


## Go fishing: the map of Stillglass's spots over the lake; Cast here moves to that spot.
func open_map() -> void:
	if state != State.PICK:
		return
	state = State.MAP
	_hint.visible = false
	_card.visible = false
	for m in _patches_root.get_children():
		m.queue_free()
	var map := SpotMap.new()
	map.cast_here.connect(func(id: int):
		if id == int(spot["id"]):
			_show_patches()
			return
		# Another spot: the shuttle comes for the angler, and sets them down there (Travel); with reduced motion
		# the lake just changes (hooks.js: the shuttle only with motion).
		if not Settings.motion_ok():
			set_spot(id)
			_show_patches()
			return
		state = State.TRAVEL
		var go := Travel.new(self, id)
		go.finished.connect(_show_patches)
		add_child(go))
	map.closed.connect(_show_patches)
	add_child(map)


## Fishing at another spot: its look on the lake, its patches; remembered in the save.
func set_spot(id: int) -> void:
	spot = GameData.spot(id)
	Ambience.set_spot(id)
	Save.data["spot"] = id
	Save.write()
	_dress_spot()


## The lake as this spot: its water (`back_<id>`, if it has its own) and its features.
func _dress_spot() -> void:
	var id := int(spot["id"])
	var own := "res://art/stillglass/back_%d.png" % id
	_layer["back"].texture = load(own if ResourceLoader.exists(own) else "res://art/stillglass/back.png")
	_features.spot_id = id
	_features.queue_redraw()


## Whether the lake is free for clicks and practice words: home, no call, the angler standing about.
func home_free() -> bool:
	return state in [State.LOOK, State.PICK] and comm == null and not angler.walking and angler.call_pose == "" \
		and not get_tree().paused and not angler.seated


## A practice cast landed: what it brought in (Rules.practice_catch), a fish going in the bag. The first one
## brings up Call Odile.
func practice_catch() -> Dictionary:
	var got := Rules.practice_catch()
	if got["kind"] == "fish":
		var inv: Dictionary = Save.data["inventory"]
		inv[got["name"]] = int(inv.get(got["name"], 0)) + 1
		if not got["name"] in Save.data["collection"]:
			Save.data["collection"].append(got["name"])
		Save.data["fish_caught"] = int(Save.data["fish_caught"]) + 1
	var first: bool = not Save.data.get("practiced", false)
	Save.data["practiced"] = true
	Save.write()
	if first and state == State.LOOK:
		get_tree().create_timer(2.2).timeout.connect(func(): if state == State.LOOK: home.show_call_button(true))
	return got


## Tuning the reel (the first time, or a retune): the patches wait until it's done.
func open_tuning() -> void:
	state = State.TUNE
	_hint.visible = false
	_card.visible = false
	for m in _patches_root.get_children():
		m.queue_free()
	_tuning.start()


func _process(delta: float) -> void:
	_t += delta
	_clock += delta * 1000.0
	# The night's slow loops: the stars and the water's shimmer breathing, the ark bobbing (all still with reduced
	# motion, as the prototype's style.css stops every animation).
	if Settings.motion_ok():
		_layer["stars"].modulate.a = 0.75 + 0.25 * sin(_t * 1.3)
		_layer["shimmer"].modulate.a = 0.7 + 0.3 * sin(_t * 2.1)
		_layer["ark"].position.y = round(sin(_t * 0.5) * 1.0)
	for m in _patches_root.get_children():
		m.queue_redraw()
	if fight and fight.active:
		tick_left += delta * 1000.0
		while tick_left >= Fight.TICK_MS and fight and fight.active:
			tick_left -= Fight.TICK_MS
			fight.tick(_now())
		_paint_tension()
	# A fish's run: the box red, its border flashing between two reds (style.css run-flash).
	var run := fight != null and fight.active and fight.running(_now())
	_run_flash.modulate.a = 1.0 if run else 0.0
	# (Reduced motion: a steady red border, style.css .water.running.)
	_run_flash.self_modulate = Palette.RUN if int(_clock / 250.0) % 2 == 0 or not Settings.motion_ok() else Palette.RUN_DEEP
	bob_dip = move_toward(bob_dip, 0.0, delta * 6.0)
	_catch_step(delta)
	_line.queue_redraw()
	_lilies.queue_redraw()
	home.show_title(state in [State.LOOK, State.PICK] and int(spot["id"]) == 0 and not home.tackle_or_device_open())
	var lake := state == State.PICK
	hud.show_for(lake, state in [State.PAGE, State.MAP])
	hud.here = _page_kind if state == State.PAGE else ("fish" if state == State.MAP else "home")
	_go_fish.visible = lake and Save.data.get("tutorial_done", false) and not Hud.is_open("fish")
	_hint.position.y = 144 if Hud.is_open("home") else 166
	home.show_earshell(state == State.PICK and Save.data.get("tutorial_done", false))


# --- the lily pads -------------------------------------------------------------------------------------

## The prototype's three pads (scene.ex @lilies: x, y, width) and the flower on the middle one.
const LILIES := [[214, 125, 10], [232, 134, 13], [262, 121, 8]]
const C_LILY := Color(Palette.LILY, 0.7)
## Where a landed fish drops into the bucket, and the bucket's foot (it squashes from there).
const BUCKET_MOUTH := Vector2(54, 103)
const BUCKET_FOOT := Vector2(54, 112)
const DROPS := [Vector2(-9, -10), Vector2(-3, -15), Vector2(4, -13), Vector2(9, -8)]
const SPLASH := [Vector2(-7, -8), Vector2(-3, -11), Vector2(2, -12), Vector2(6, -9), Vector2(-10, -4), Vector2(10, -5)]
const C_FLOWER := Palette.FLOWER
## When the lilies were last poked (they bob a pixel down and back, style.css poke-bob), -1 never.
var lily_poked := -1.0


func _draw_lilies() -> void:
	for i in LILIES.size():
		var l: Array = LILIES[i]
		# A pixel up and down on a slow swell, each pad out of step; a little sideways drift with it.
		var phase := (_t if Settings.motion_ok() else 0.0) * 0.9 + i * 2.1
		var dy := 1.0 if sin(phase) > 0.35 else 0.0
		var pk := (_t - lily_poked) / 0.8
		if lily_poked >= 0.0 and pk > 0.1 and pk < 0.45:
			dy += 1.0
		var dx := roundf(sin((_t if Settings.motion_ok() else 0.0) * 0.23 + i * 1.7) * 1.0)
		var at := Vector2(l[0] + dx, l[1] + dy)
		var w: int = l[2]
		_lilies.draw_rect(Rect2(at + Vector2(2, 0), Vector2(w - 5, 1)), C_LILY)
		_lilies.draw_rect(Rect2(at + Vector2(0, 1), Vector2(w, 1)), C_LILY)
		_lilies.draw_rect(Rect2(at + Vector2(1, 2), Vector2(w - 2, 1)), C_LILY)
		# A faint ring where the pad dips.
		var k := fmod(phase, TAU) / TAU
		if k > 0.08 and k < 0.3:
			var a := 0.18 * (1.0 - (k - 0.08) / 0.22)
			_lilies.draw_rect(Rect2(at + Vector2(-2, 3), Vector2(w + 4, 1)), Color(0.75, 0.82, 1.0, a))
		if i == 1:
			_lilies.draw_rect(Rect2(at + Vector2(6, -3), Vector2(2, 2)), C_FLOWER)


# --- drawing the line and the bobber ------------------------------------------------------------------


func _draw_line() -> void:
	if not angler.seated or angler.rod_reach <= 0.0:
		return
	# The rod bends and its tip dips as the line tightens.
	var pull := fight.tension / 100.0 if fight else 0.0
	# A fish coming up hauls the rod down hardest as it leaves the water, easing off as it swings over.
	var haul := 0.0
	if not _flights.is_empty():
		var f: Dictionary = _flights.back()
		haul = pow(1.0 - minf(1.0, f["t"] / f["dur"]), 0.6) * (1.0 + 4.0 * float(f["w"]))
	var tip := angler.rod_tip(round(pull * 3.0 + bob_dip + haul))
	var hand := angler.rod_hand()
	var bend := (hand + tip) / 2.0 + Vector2(-2, -6 + pull * 6.0 + haul)
	_line.draw_polyline(_curve(hand, bend, tip), ROD, 2.0)
	_draw_flights()
	if not _flights.is_empty():
		var pose := _flight_pose(_flights.back())
		_line.draw_line(tip, pose[0] + Vector2(0, -5.0 * pose[1]).rotated(deg_to_rad(pose[2] + 90.0)), Color(LINE, 0.7), 1.0)
		return
	if not line_out:
		return
	if _recast < 1.0:
		# The bobber flying back out to its spot.
		var p := tip.lerp(bob, _recast) + Vector2(0, -sin(_recast * PI) * 14.0)
		_line.draw_line(tip, p, Color(LINE, 0.7), 1.0)
		_line.draw_rect(Rect2(p + Vector2(-1, -2), Vector2(2, 2)), Palette.PINK)
		return
	var at := bob + Vector2(0, round(bob_dip * 2.0))
	_draw_bob_water()
	# A fish's run zips the bobber side to side (style.css zip); a typo jolts the line (line-jolt).
	if fight and fight.running(_now()) and Settings.motion_ok():
		var z := fmod(_clock, 250.0) / 250.0
		at += Vector2(-2, 1) if z < 0.5 else Vector2(2, 0)
	if _slip_at >= 0.0 and _clock - _slip_at >= 100.0 and _clock - _slip_at < 200.0:
		at += Vector2(0, 1)
	var sag := (tip + at) / 2.0 + Vector2(0, 10 - pull * 10.0)
	# Gold while tense, pink and thicker in danger (style.css .tense/.danger .line).
	var lc := Color(LINE, 0.7)
	var lw := 1.0
	if angler.strain == "tense":
		lc = Palette.GOLD
	elif angler.strain == "danger":
		lc = Palette.PINK
		lw = 1.5
	_line.draw_polyline(_curve(tip, sag, at + (Vector2(0, 0.5) if angler.strain == "danger" and int(_clock / 60.0) % 2 == 1 else Vector2.ZERO)), lc, lw)
	_line.draw_rect(Rect2(at + Vector2(-1, -2), Vector2(2, 2)), Palette.PINK)
	_line.draw_rect(Rect2(at + Vector2(-1, 0), Vector2(2, 1)), Palette.INK)


## The bobber's water (scene.ex bobber-water): a shadow circling in the two words before a bite, three rings
## spreading when it takes, churn while the fish runs.
const CHURN := [Vector2(-6, -1), Vector2(5, -2), Vector2(-3, 2), Vector2(3, 3), Vector2(-9, 1), Vector2(8, 1)]


func _draw_bob_water() -> void:
	if not fight:
		return
	var n := fight.words.size()
	var ahead := int(fight.bites[fight.next_bite]["at"]) - n if fight.fight.is_empty() and fight.next_bite < fight.bites.size() else 0
	if ahead > 0 and ahead <= 2:
		# Round a loop in 2.4 s, behind and to the right of the bobber (style.css stir).
		var a := fmod(_clock, 2400.0) / 2400.0 * TAU
		var c := bob + Vector2(7, 0) + Vector2(-6.5 + 6.5 * cos(a), -2.0 * sin(a))
		_ellipse(c.round(), 4.0, 1.1, Color(Palette.WATER_DEEP, 0.7), true)
	if _bit_at >= 0.0:
		for i in 3:
			var k := (_clock - _bit_at - i * 250.0) / 1400.0
			if k >= 0.0 and k < 1.0:
				var g := lerpf(0.6, 3.2, 1.0 - pow(1.0 - k, 3.0))
				_ellipse(bob + Vector2(0, -3), 4.0 * g, 1.0 * g, Color(Palette.WATER_PATH, 0.8 * (1.0 - k)), false)
	if fight.running(_now()) and Settings.motion_ok():
		for i in CHURN.size():
			var on := int((_clock + (i % 3) * 100.0) / 150.0) % 2 == 1
			var p: Vector2 = bob + Vector2(0, -3) + CHURN[i] + (Vector2(1, -1) if on else Vector2.ZERO)
			_line.draw_rect(Rect2(p, Vector2(2, 1)), Color(Palette.WATER_PATH, 0.75 * (0.3 if on else 1.0)))


func _ellipse(c: Vector2, rx: float, ry: float, col: Color, filled: bool) -> void:
	var pts := PackedVector2Array()
	for j in 25:
		pts.append(c + Vector2(cos(j * TAU / 24.0) * rx, sin(j * TAU / 24.0) * ry))
	if filled:
		_line.draw_colored_polygon(pts, col)
	else:
		_line.draw_polyline(pts, col, 1.0)


func _curve(a: Vector2, c: Vector2, b: Vector2) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 13:
		var t := i / 12.0
		pts.append(a.lerp(c, t).lerp(c.lerp(b, t), t))
	return pts


# --- the patches --------------------------------------------------------------------------------------


func _show_patches() -> void:
	state = State.PICK
	_page = null
	for c in _patches_root.get_children():
		c.queue_free()
	patch_list = Rules.patches(spot)
	var lo := 108.0
	var hi := 250.0
	for i in patch_list.size():
		var m := PatchMarker.new()
		var x := lo + (hi - lo) * ((i + 0.5) / patch_list.size())
		m.position = Vector2(round(x), PATCH_Y + i * 5)
		m.n = i
		m.locked = not Rules.patch_open(patch_list[i], Save.data["upgrades"])
		m.main = self
		_patches_root.add_child(m)
	selected = clampi(selected, 0, patch_list.size() - 1)
	_mark_selected()
	_hint.visible = true
	_card.visible = false


func _mark_selected() -> void:
	for m in _patches_root.get_children():
		m.selected = m.n == selected


func pick_patch(i: int) -> void:
	if state != State.PICK and state != State.CARD:
		return
	selected = i
	state = State.CARD
	Sfx.play("click")
	_hint.visible = false
	_fill_card()
	_mark_selected()


func _fill_card() -> void:
	var p: Dictionary = patch_list[selected]
	var box: VBoxContainer = _card.get_child(0)
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()
	box.add_child(_label(p["name"], 11, C_GOLD))
	# The fish here: each a dark silhouette with a "?" until caught, then itself.
	var names := Rules.patch_fish(p)
	var found := names.filter(func(n): return n in Save.data["collection"]).size()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	for name in names:
		var caught: bool = name in Save.data["collection"]
		var slot := Control.new()
		slot.custom_minimum_size = Vector2(16, 12)
		slot.tooltip_text = name if caught else tr("Not caught yet")
		var icon := _fish_icon(name)
		slot.add_child(icon)
		if not caught:
			icon.modulate = Color(0.2, 0.18, 0.38)
			var q := _label("?", 10, Palette.DIM)
			q.position = Vector2(6, 2)
			slot.add_child(q)
		row.add_child(slot)
	box.add_child(row)
	box.add_child(_label(tr("%d of %d found") % [found, names.size()], 10, Palette.DIM))
	if Rules.patch_open(p, Save.data["upgrades"]):
		var cast := Button.new()
		cast.text = "Cast"
		cast.pressed.connect(_cast)
		box.add_child(cast)
		cast.call_deferred("grab_focus")
	else:
		box.add_child(_label(Rules.patch_needs(p), 10, Palette.DIM))
	var m: Node2D = _patches_root.get_child(selected)
	_card.visible = true
	_card.size = Vector2.ZERO
	await get_tree().process_frame
	_card.reset_size()
	var size := _card.size
	_card.position = Vector2(clampf(m.position.x - size.x / 2.0, 4, 316 - size.x), m.position.y - size.y - 8)


func _unpick() -> void:
	Sfx.play("close")
	state = State.PICK
	_card.visible = false
	_hint.visible = true
	_mark_selected()


# --- a trip -------------------------------------------------------------------------------------------


func _cast() -> void:
	var p: Dictionary = patch_list[selected]
	trip = Trip.begin(Save.data, int(spot["id"]), p["id"], Save.pace())
	if trip == null:
		return
	state = State.CASTING
	_card.visible = false
	_hint.visible = false
	_cast_target = _patches_root.get_child(selected).position + Vector2(0, 1)
	# Walk out to the end of the pier and sit down on its edge, the rod stowed, while the passage comes up; Odile's
	# notes for a first visit; then the countdown, the rod coming out, and the cast on "1" (hooks.js intro).
	angler.stow_rod()
	if angler.position.x != 0.0:
		await angler.walk_to(0.0).finished
	_setup_fight()
	_passage_box.visible = true
	_passage_box.modulate.a = 0.0
	create_tween().tween_property(_passage_box, "modulate:a", 1.0, 0.6)
	_paint_passage()
	_paint_tension()
	await angler.sit().finished
	angler.stow_rod()
	# Her first-visit notes before the countdown, as the prototype's briefing: the start, the bite, the line tightening.
	var lines: Array = []
	for k in ["start", "bite", "tight"]:
		if trip.notes.has(k):
			lines.append(trip.notes[k])
	guiding = int(Save.data["trips"]) == 0
	if lines.is_empty():
		_countdown()
	else:
		_show_brief(lines)


## All her lines in one note under the passage, her face in the mood of the first, the first emote among them
## popping beside it; a key or a click starts the countdown, but not in the first 0.6 s (a key still held from
## before doesn't skip it unread).
func _show_brief(lines: Array) -> void:
	var mood := String(Odile.tag(lines[0])["mood"])
	var emote := ""
	for l in lines:
		if emote == "":
			emote = Odile.tag(l)["emote"]
	_brief_face.mood = mood if mood != "" else "happy"
	_brief_face.laugh = "shut" if randf() < 0.5 else "open"
	_brief_emote.text = emote
	var said := PackedStringArray()
	for l in lines:
		# (The emoji stays with the face, not in the words.)
		said.append(Odile.markup(RegEx.create_from_string("^\\{[^}]*\\}\\s*").sub(l, "")))
	_brief_text.text = tr("[color=#%s]Odile[/color]  %s  [i][color=#%s]Press any key to start[/color][/i]") % [
		C_GOLD.to_html(false), " ".join(said), Palette.FRAME_DIM.to_html(false)]
	Announce.say(tr("Odile: %s Press any key to start.") % " ".join(lines.map(func(l): return Odile.plain(l))))
	_brief.position = Vector2(_passage_box.position.x, _passage_box.position.y + _passage_box.size.y + 4)
	_brief.modulate.a = 0.0
	_brief.size = Vector2.ZERO
	_brief.visible = true
	create_tween().tween_property(_brief, "modulate:a", 1.0, 0.3)
	_brief_emote.scale = Vector2.ZERO if Settings.motion_ok() else Vector2.ONE
	create_tween().tween_property(_brief_emote, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_brief_at = Time.get_ticks_msec()
	_note_up = true
	Sfx.play("blip")


func _end_brief() -> void:
	_note_up = false
	var tw := create_tween()
	tw.tween_property(_brief, "modulate:a", 0.0, 0.4)
	tw.tween_callback(func(): _brief.visible = false)
	_countdown()


## 3, 2, 1 over the passage, a tick each (0.8 s apart); the rod comes out as it starts and the cast goes as "1"
## ends, so the bobber lands on the water as the trip begins.
func _countdown() -> void:
	_tip.visible = false
	angler.ready_rod()
	_count_box.visible = true
	for i in 3:
		get_tree().create_timer(i * 0.8).timeout.connect(func():
			_count.text = str(3 - i)
			Sfx.play("count")
			_count.pivot_offset = _count.size / 2.0
			_count.scale = Vector2(1.6, 1.6) if Settings.motion_ok() else Vector2.ONE
			_count.modulate.a = 0.0
			var tw := create_tween().set_parallel(true)
			tw.tween_property(_count, "scale", Vector2.ONE, 0.7).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
			tw.tween_property(_count, "modulate:a", 1.0, 0.28))
	get_tree().create_timer(1.76).timeout.connect(func():
		angler.cast()
		get_tree().create_timer(0.1).timeout.connect(func():
			var tip := angler.rod_tip()
			bob = tip
			line_out = true
			Sfx.play("cast")
			create_tween().tween_method(func(t: float): bob = tip.lerp(_cast_target, t) + Vector2(0, -sin(t * PI) * 20), 0.0, 1.0, 0.55)))
	get_tree().create_timer(2.4).timeout.connect(func():
		_count_box.visible = false
		_begin_trip())


func _setup_fight() -> void:
	bob_dip = 1.5
	_flights.clear()
	_drops.clear()
	_recast = 1.0
	fight = Fight.new(trip.passage, trip.params, trip.bites)
	fight.fight_started.connect(_on_bite)
	fight.fight_won.connect(_on_fight_won)
	fight.snapped.connect(_on_snap)
	fight.slipped.connect(func():
		slip_ms = _now()
		_slip_at = _clock
		_slip_glow.modulate.a = 1.0
		create_tween().tween_property(_slip_glow, "modulate:a", 0.0, 0.3).set_ease(Tween.EASE_OUT)
		Sfx.play("miss")
		angler.flinch())
	fight.run_started.connect(func(): Sfx.play("run"))
	fight.rush_changed.connect(func(on: bool):
		if on:
			Sfx.play("rush"))
	fight.finished.connect(_on_finished)
	_spares.visible = trip.params["snap"] != false
	_build_skills()


func _begin_trip() -> void:
	state = State.TRIP
	angler.on_trip = true
	_show_guide()
	_paint_passage()
	_paint_tension()


## On the very first trip, the guide tip under the passage until the first few letters are in.
func _show_guide() -> void:
	_tip.visible = guiding
	if guiding:
		_tip_text.text = tr("[center]Type the [color=#%s]glowing letter[/color] to reel. Keep going, word by word.[/center]") % C_GOLD.to_html(false)


func _now() -> int:
	return int(_clock)


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		return
	if state == State.CASTING and _note_up:
		var press := false
		if event is InputEventKey and event.pressed and not event.echo:
			press = not (event.keycode in [KEY_SHIFT, KEY_META, KEY_CTRL, KEY_ALT, KEY_TAB])
		elif event is InputEventMouseButton:
			press = event.pressed
		if press:
			get_viewport().set_input_as_handled()
			if Time.get_ticks_msec() - _brief_at >= 600:
				_end_brief()
		return
	if state != State.TRIP or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	get_viewport().set_input_as_handled()
	# Skill keys: the skill_1-3 actions ([ ] \\ by position unless remapped; never keys a passage types), or
	# Alt+1/2/3.
	var k := -1
	if not (event.alt_pressed or event.ctrl_pressed or event.meta_pressed):
		for i in 3:
			if event.is_action_pressed("skill_%d" % (i + 1)):
				k = i
	if k < 0 and event.alt_pressed and event.physical_keycode >= KEY_1 and event.physical_keycode <= KEY_3:
		k = event.physical_keycode - KEY_1
	if k >= 0:
		_use_skill(k)
		return
	var code: int = event.unicode
	if code < 32:
		return
	var now := _now()
	if not fight.active and not fight.done:
		fight.start(now)
		tick_left = 0.0
	var before := fight.index
	fight.type_char(char(code), now)
	if fight.index > before and fight.keys % 4 == 0:
		Sfx.play("reelClick")
	if guiding and fight.index >= 4:
		guiding = false
		_tip.visible = false
	_paint_passage()


## On a desktop: the biggest whole-number multiple of 320x180 that fits 90% of the screen (in its real pixels, so
## a Retina screen gets a properly big window), centered.
func _fit_window() -> void:
	if not OS.has_feature("pc") or DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_WINDOWED:
		return
	var screen := DisplayServer.window_get_current_screen()
	var area := DisplayServer.screen_get_usable_rect(screen)
	var scale := maxi(1, int(floor(minf(area.size.x / 320.0, area.size.y / 180.0) * 0.9)))
	var size := Vector2i(320 * scale, 180 * scale)
	DisplayServer.window_set_size(size)
	DisplayServer.window_set_position(area.position + (area.size - size) / 2)


## Switching away mid-trip or mid-tuning opens the menu, which pauses the clock until the player is back.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and state in [State.TRIP, State.TUNE] and _menu and not _menu.visible:
		_menu.in_trip = state == State.TRIP
		_menu.can_tune = false
		_menu.open()


func _unhandled_input(event: InputEvent) -> void:
	# Esc (or Start) backs out of a card or the report; anywhere else it opens the menu.
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		if state == State.CARD:
			_unpick()
		elif state == State.REPORT:
			_close_report()
		else:
			_menu.in_trip = state == State.TRIP
			_menu.can_tune = state == State.PICK
			_menu.open()
		return
	# Home: a letter goes to a word on the water; a click to whatever is there.
	if state in [State.LOOK, State.PICK]:
		if event is InputEventKey and event.pressed and not event.echo and event.unicode >= 97 and event.unicode <= 122:
			if home.type_char(char(event.unicode)):
				get_viewport().set_input_as_handled()
				return
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			home.poke(get_global_mouse_position())
	match state:
		State.PICK:
			if event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
				var d := -1 if event.is_action_pressed("ui_left") else 1
				selected = clampi(selected + d, 0, patch_list.size() - 1)
				pick_patch(selected)
			elif event.is_action_pressed("ui_accept"):
				pick_patch(selected)
		State.CARD:
			if event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
				var d := -1 if event.is_action_pressed("ui_left") else 1
				pick_patch(clampi(selected + d, 0, patch_list.size() - 1))
			elif event.is_action_pressed("ui_cancel"):
				_unpick()


func _on_bite(b: Dictionary) -> void:
	Announce.say(tr("A fish bites! Type the next %d words to land it.") % int(b["len"]))
	bob_dip = 2.0
	_bit_at = _clock
	Sfx.play("bite")
	angler.nod()
	_paint_passage()


func _on_fight_won(i: int, words: Array) -> void:
	var fish := trip.land(i, words)
	Announce.say(tr("Landed a %s, %s pounds.") % [fish["name"], fish["lb"]])
	_float_fish(fish)
	# A rare fish: a little jump of joy (hooks.js, after the fish comes up).
	if fish.get("rarity", "") in ["rare", "legendary"]:
		get_tree().create_timer(0.9).timeout.connect(angler.thrill)
	_paint_passage()


func _on_snap(left: int) -> void:
	Announce.say(tr("The line broke and the fish got away. Tying on a spare line: %d spare%s left after this.") % [left, "" if left == 1 else "s"])
	Sfx.play("snap")
	angler.recoil()
	_float_text(tr("Snap! %d spare%s left") % [left, "" if left == 1 else "s"], Palette.PINK)
	_paint_passage()


func _on_finished(report: Dictionary) -> void:
	state = State.LANDING
	Music.set_mood(0)
	Music.set_rush(false)
	angler.on_trip = false
	angler.strain = ""
	angler.rush = false
	angler.running = false
	var extra := {}
	if report["cleared"]:
		extra = trip.bonus()
		if not extra.is_empty():
			_float_fish(extra)
			Announce.say(tr("Bonus: a %s, %s pounds.") % [extra["name"], extra["lb"]])
	var level_before := int(Save.data["level"])
	var score := trip.finish(Save.data, report)
	Save.write()
	score["level_up"] = int(Save.data["level"]) > level_before
	# (The jingles come as the report finishes counting.)
	if report["cleared"]:
		angler.cheer()
	else:
		angler.slump()
	await get_tree().create_timer(1.4 if extra.is_empty() else 2.2).timeout
	line_out = false
	_passage_box.visible = false
	_tip.visible = false
	_show_report(score)


func _float_fish(fish: Dictionary) -> void:
	bob_dip = 2.5
	# Out of the water on the line and into the bucket, a splash, the box flashing its rarity's color; a rarer
	# fish gets its own fanfare (hooks.js landFight).
	var rarity: String = fish["rarity"]
	var col: Color = Settings.safe({"common": Palette.GOOD, "uncommon": Palette.PINK}.get(rarity, Palette.GOLD))
	# Reduced motion: no ride up the line (hooks.js reelIn), the fish just goes in the bucket.
	if Settings.motion_ok():
		_reel_in(0.25 + 0.75 * float(fish.get("size", 0.3)), col)
		_drops.append({"t": 0.0, "at": bob, "kind": "splash"})
	else:
		Sfx.play("catch")
		Sfx.play("catchLand", 0.3)
	_flash_box(col)
	if rarity != "common":
		Sfx.play(rarity, 0.25)
	_float_text("%s, %s" % [fish["name"], Fmt.lb(float(fish["lb"]))], C_GOLD, fish["name"])


## A fish up out of the water at the bobber, high over and down into the bucket, hanging nose up from the hook
## and wriggling (a big one slower and wider), the rod hauling; then a quick cast back out (hooks.js reelIn).
func _reel_in(weight: float, col: Color) -> void:
	Sfx.play("catch")
	_drops.append({"t": 0.0, "at": bob, "kind": "drops"})
	_flights.append({"t": 0.0, "dur": 0.65 + 0.35 * weight, "w": weight, "col": col, "from": bob})
	_recast = 0.0


func _catch_step(delta: float) -> void:
	for d in _drops:
		d["t"] += delta
	_drops = _drops.filter(func(d): return d["t"] < 0.8)
	if _plop >= 0.0:
		_plop += delta
		# The bucket squashes as the fish drops in (style.css plop), from its bottom.
		var k := clampf(_plop / 0.3, 0.0, 1.0)
		var e := k / 0.4 if k < 0.4 else (1.0 - k) / 0.6
		var sc := Vector2(1.0 + 0.15 * e, 1.0 - 0.15 * e)
		var bucket: Sprite2D = _layer["bucket"]
		bucket.scale = sc
		bucket.position = BUCKET_FOOT * (Vector2.ONE - sc)
		if k >= 1.0:
			_plop = -1.0
	var newest: Variant = null if _flights.is_empty() else _flights.back()
	for f in _flights.duplicate():
		f["t"] += delta
		if f["t"] < f["dur"]:
			continue
		_flights.erase(f)
		Sfx.play("catchLand")
		_plop = 0.0
		if f == newest:
			angler.nod()
			# A quick cast back out, the bobber away until it lands (not once the trip is over).
			if state == State.TRIP and fight and fight.active:
				Sfx.play("cast")
				_recast = 0.001
			else:
				_recast = 1.0
	if _flights.is_empty() and _recast > 0.0 and _recast < 1.0:
		_recast = minf(1.0, _recast + delta / 0.5)


## Where a fish in flight is, how big, and how it hangs: [position, scale, rotation in degrees].
func _flight_pose(f: Dictionary) -> Array:
	var k: float = minf(1.0, f["t"] / f["dur"])
	var e := 2.0 * k * k if k < 0.5 else 1.0 - pow(-2.0 * k + 2.0, 2.0) / 2.0
	var a: Vector2 = f["from"]
	var c := Vector2((a.x + BUCKET_MOUTH.x) / 2.0 + 14.0, 22.0)
	var at := a.lerp(c, e).lerp(c.lerp(BUCKET_MOUTH, e), e)
	var w: float = f["w"]
	var wiggle := sin(k * (28.0 - 8.0 * w)) * (18.0 + 14.0 * w) * (1.0 - k * 0.5)
	return [at, 0.75 + 0.6 * w, -90.0 + wiggle]


func _draw_flights() -> void:
	for f in _flights:
		var pose := _flight_pose(f)
		var col: Color = f["col"]
		_line.draw_set_transform(pose[0], deg_to_rad(pose[2]), Vector2(pose[1], pose[1]))
		# A soft glow in its color, then the fish: body, tail, belly, eye (scene.ex .catch, nose to the right).
		for rc in [Rect2(-4, -3, 10, 6), Rect2(-6, -4, 4, 8)]:
			_line.draw_rect(rc, Color(col, 0.25))
		_line.draw_rect(Rect2(-3, -2, 8, 4), col)
		_line.draw_rect(Rect2(-5, -3, 2, 6), col)
		_line.draw_rect(Rect2(-2, 1, 6, 1), Palette.INK)
		_line.draw_rect(Rect2(3, -1, 1, 1), Palette.SHADOW)
	_line.draw_set_transform(Vector2.ZERO)
	# Drops: four bigger ones as the fish leaves the water, six small ones in the splash (style.css drop, splash).
	for d in _drops:
		var t: float = d["t"]
		var at: Vector2 = d["at"]
		if d["kind"] == "drops":
			var k := minf(1.0, t / 0.5)
			var e := 1.0 - pow(1.0 - k, 2.0)
			var a := 1.0 if k < 0.6 else 1.0 - (k - 0.6) / 0.4
			for v in DROPS:
				_line.draw_rect(Rect2((at + Vector2(-1, -1) + Vector2(v.x, v.y + 12.0) * e).round(), Vector2(2, 2)), Color(LINE, a))
		else:
			var k := minf(1.0, t / 0.8)
			for v in SPLASH:
				var p: Vector2
				var a := 1.0
				if k < 0.55:
					p = v * (1.0 - pow(1.0 - k / 0.55, 2.0))
				else:
					var j := (k - 0.55) / 0.45
					p = v.lerp(Vector2(v.x * 1.3, 2.0), j)
					a = 1.0 - j
				_line.draw_rect(Rect2((at + p).round(), Vector2(1, 1)), Color(LINE, a))


## The passage box flashes the landed fish's color and gives a little punch (style.css land-flash, land-punch).
func _overlay(variation: String) -> Panel:
	var p := Panel.new()
	p.theme_type_variation = variation
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.set_anchors_preset(Control.PRESET_FULL_RECT)
	p.modulate.a = 0.0
	_passage_box.add_child(p)
	return p


func _flash_box(col: Color) -> void:
	_land_flash.self_modulate = col
	_land_flash.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_property(_land_flash, "modulate:a", 0.0, 0.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	if not Settings.motion_ok():
		return
	_passage_box.pivot_offset = _passage_box.size / 2.0
	var p := create_tween()
	p.tween_property(_passage_box, "scale", Vector2(1.03, 1.03), 0.13).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	p.tween_property(_passage_box, "scale", Vector2.ONE, 0.19)


func _float_text(text: String, color: Color, fish_name := "") -> void:
	var l := HBoxContainer.new()
	l.add_theme_constant_override("separation", 2)
	if fish_name != "":
		l.add_child(_fish_icon(fish_name))
	l.add_child(_label(text, 10, color))
	_ui.add_child(l)
	l.reset_size()
	l.position = Vector2(clampf(bob.x - l.size.x / 2.0, 2, 318 - l.size.x), bob.y - 22)
	var tw := create_tween()
	tw.tween_property(l, "position:y", l.position.y - 14, 1.6)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 1.6).set_delay(0.6)
	tw.tween_callback(l.queue_free)


# --- painting the trip --------------------------------------------------------------------------------


func _paint_passage() -> void:
	if not fight:
		return
	var text := fight.text
	var fight_from := -1
	var fight_to := -1
	if not fight.fight.is_empty():
		var words := text.split(" ")
		var start := 0
		for w in int(fight.fight["at"]):
			start += words[w].length() + 1
		var end := start
		for w in range(int(fight.fight["at"]), int(fight.fight["at"]) + int(fight.fight["len"])):
			end += words[w].length() + 1
		fight_from = start
		fight_to = end - 1
	var slip := slip_ms >= 0 and _now() - slip_ms < 400
	var out := ""
	for i in text.length():
		var ch := text[i].replace("[", "[lb]")
		var c := (C_DONE if i < fight.index else C_REST).to_html(false)
		var piece := "[color=#%s]%s[/color]" % [c, ch]
		if i == fight.index:
			piece = "[bgcolor=#%s][color=#%s]%s[/color][/bgcolor]" % [(C_BAD if slip else C_GOLD).to_html(false), (Palette.INK if slip else C_INK).to_html(false), ch if ch != " " else " "]
		if i >= fight_from and i < fight_to:
			piece = "[u]%s[/u]" % piece
		out += piece
	_passage.text = out
	if fight.locked():
		_passage_box.modulate = Color(1, 0.8, 0.85)
	else:
		_passage_box.modulate = Color.WHITE


## A button per skill owned: its icon and key, greyed with the seconds left while it rests.
func _build_skills() -> void:
	for c in _skills.get_children():
		c.queue_free()
	var list: Array = trip.params["skills"]
	for i in list.size():
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.tooltip_text = tr("%s (%s or Alt+%d)") % [list[i]["name"], Settings.key_label("skill_%d" % (i + 1)), i + 1]
		b.add_theme_font_size_override("font_size", 10)
		b.pressed.connect(_use_skill.bind(i))
		# While it rests a shade covers it, shrinking down to its foot as the rest runs out (style.css rest).
		var skill: Dictionary = list[i]
		b.draw.connect(func():
			if not fight:
				return
			var k := fight.rest_left(skill["id"], _now()) / (float(skill["cooldown"]) * 1000.0)
			if k > 0.0:
				var h := roundf(b.size.y * minf(1.0, k))
				b.draw_rect(Rect2(0, b.size.y - h, b.size.x, h), Color(Palette.SHADOW, 0.75)))
		_skills.add_child(b)
	_paint_skills()


func _use_skill(i: int) -> void:
	var list: Array = trip.params["skills"]
	if i >= list.size() or not fight:
		return
	if fight.use_skill(list[i], _now()):
		Sfx.play("skill")
		_float_text(str(list[i]["icon"]), Palette.GOOD)
		_paint_passage()
		_paint_tension()
	else:
		Sfx.play("devNo")


func _paint_skills() -> void:
	var list: Array = trip.params["skills"]
	for i in mini(list.size(), _skills.get_child_count()):
		var b: Button = _skills.get_child(i)
		var left := fight.rest_left(list[i]["id"], _now()) if fight else 0
		b.queue_redraw()
		b.text = "%s %s" % [list[i]["icon"], ("%ds" % ceili(left / 1000.0)) if left > 0 else Settings.key_label("skill_%d" % (i + 1))]
		b.disabled = left > 0


func _paint_tension() -> void:
	if not fight:
		return
	_paint_skills()
	# The angler feels the line: tense over half, in danger over 80%; gold eyes in a streak; straining on a run.
	angler.strain = "danger" if fight.tension > 80 else ("tense" if fight.tension > 50 else "")
	angler.rush = fight.rush
	angler.running = fight.running(_now())
	var st := fight.live_stats(_now())
	_stats.text = tr(" %d wpm  %d%%  %d fish") % [st[0], st[1], trip.landed.size()]
	_tension.value = fight.tension
	var hot := fight.tension >= 70
	# The music builds with a fish on, a heartbeat when the line is tight, open hats in a streak.
	Music.set_mood(0 if fight.fight.is_empty() else (2 if hot else 1))
	Music.set_rush(fight.rush)
	_tension.theme_type_variation = ("TensionBarHotSafe" if Settings.safe_colors else "TensionBarHot") if hot else "TensionBar"
	if trip.params["snap"] != false:
		var left := maxi(0, int(trip.params["snaps"]) - fight.snaps)
		_spares.text = tr("Spares ") + "🧵".repeat(left)
	if slip_ms >= 0 and _now() - slip_ms >= 400:
		slip_ms = -1
		_paint_passage()


# --- the report ---------------------------------------------------------------------------------------


## The report over the lake (trip_live.ex report, hooks.js Report): it rises, the banner stamps down, the numbers
## count up one by one with a tick, then the rest fades in (goals, pace, Odile, the level, the catch, the button)
## and the jingle plays: the trip's, the level-up's, then the best fish's rarity.
func _show_report(score: Dictionary) -> void:
	state = State.REPORT
	var box: VBoxContainer = _report.get_child(0)
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()
	var cleared: bool = score["cleared"]
	var counts: Array = []
	var later: Array[Control] = []
	var banner := _label(tr("SUCCESS!") if cleared else tr("OUT OF LINE!"), 22, Palette.GOOD if cleared else Palette.PINK)
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.add_theme_color_override("font_shadow_color", Palette.SHADOW)
	banner.add_theme_constant_override("shadow_offset_x", 2)
	banner.add_theme_constant_override("shadow_offset_y", 2)
	banner.modulate.a = 0.0
	box.add_child(banner)
	# The title, and a level gained beside it (there, the report keeps to the screen's height).
	var head := HBoxContainer.new()
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_theme_constant_override("separation", 8)
	head.add_child(_label(tr("Passage cleared") if cleared else tr("Every spare line broke"), 10, Palette.DIM))
	box.add_child(head)
	# What's between the head and the button scrolls when the report would be taller than the screen (as the
	# prototype's report-body).
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 1)
	scroll.add_child(body)
	# WPM, accuracy, fish kept; then each XP line and the total, two to a row.
	var stats := HBoxContainer.new()
	stats.alignment = BoxContainer.ALIGNMENT_CENTER
	stats.add_theme_constant_override("separation", 14)
	for st in [[tr("WPM"), int(score["wpm"]), ""], [tr("Accuracy"), int(score["accuracy"]), "%"], [tr("Fish kept"), score["haul"].size(), ""]]:
		var cell := HBoxContainer.new()
		cell.add_theme_constant_override("separation", 3)
		cell.add_child(_label(st[0], 10, Palette.DIM))
		var n := _label("0" + st[2], 11, Palette.INK)
		cell.add_child(n)
		counts.append([n, int(st[1]), "", st[2]])
		stats.add_child(cell)
	body.add_child(stats)
	var ledger := GridContainer.new()
	ledger.columns = 2
	ledger.add_theme_constant_override("h_separation", 12)
	ledger.add_theme_constant_override("v_separation", 0)
	var rows: Array = score["lines"].filter(func(l): return int(l[1]) > 0)
	rows.append([tr("XP"), int(score["xp"])])
	for l in rows:
		var total: bool = l == rows.back()
		var row := HBoxContainer.new()
		row.custom_minimum_size = Vector2(120, 0)
		row.add_child(_label(l[0], 10, C_GOLD if total else Palette.INK))
		var gap := Control.new()
		gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(gap)
		var n := _label("+0", 11 if total else 10, C_GOLD if total else Palette.GOOD)
		row.add_child(n)
		counts.append([n, int(l[1]), "+", ""])
		ledger.add_child(row)
	body.add_child(ledger)
	for g in score["goals"]:
		var mark := "[x]" if g["met"] else "[ ]"
		var col := C_GOLD if g["new"] else (Palette.INK if g["met"] else Palette.FRAME_DIM)
		later.append(_label("%s %s%s" % [mark, g["text"], tr("  new!") if g["new"] else ""], 10, col))
	var pace: Dictionary = score["pace"]
	if int(pace["after"]) > 0:
		var b := int(pace["before"])
		var a := int(pace["after"])
		var change := tr(" (up from %d).") % b if a > b and b > 0 else (tr(" (from %d).") % b if a < b else ".")
		later.append(_label(tr("Your pace: %d words a minute%s") % [a, change], 10, Palette.DIM))
	if score["opened"] != "":
		later.append(_label(tr("%s is open.") % score["opened"], 10, C_GOLD))
	if score.get("demo_end", false):
		later.append(_label(tr("That's the end of the demo. More of Stillglass is on the way!"), 10, C_GOLD))
	for n in score["odile"]:
		later.append(Odile.note(n))
	var level_up: Label = null
	if score.get("level_up", false):
		level_up = _label(tr(" Level %d! ") % int(Save.data["level"]), 11, Palette.SHADOW)
		var badge := PanelContainer.new()
		badge.theme_type_variation = "LevelBadge"
		badge.add_child(level_up)
		badge.modulate.a = 0.0
		head.add_child(badge)
	# The catch side by side, wrapping when the bucket is full, so the report fits the screen.
	var catches: Array = score["catch_list"]
	var bucket := HFlowContainer.new()
	bucket.add_theme_constant_override("h_separation", 8)
	if catches.is_empty():
		bucket.add_child(_label(tr("Nothing this time."), 10, Palette.DIM))
	for c in catches:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 3)
		line.add_child(_fish_icon(c["name"]))
		line.add_child(_label("%s  %s" % [c["name"], Fmt.lb(float(c["lb"]))], 10, Palette.INK))
		bucket.add_child(line)
	later.append(bucket)
	# The foot (trip_live.ex report-foot): Cast again here, Sell the catch in the bag, Other spots on the map; the
	# last two once the dock and the map are open.
	var back := HBoxContainer.new()
	back.alignment = BoxContainer.ALIGNMENT_CENTER
	back.add_theme_constant_override("separation", 4)
	var buttons: Array[Button] = []
	for b in [[tr("Cast again"), "", true], [tr("Sell the catch"), "bag", Hud.is_open("home")], [tr("Other spots"), "fish", Hud.is_open("fish")]]:
		if not b[2]:
			continue
		var btn := Button.new()
		btn.text = b[0]
		btn.disabled = true
		var then: String = b[1]
		btn.pressed.connect(func(): _close_report(then))
		# Up and down scroll the body (the buttons keep the focus).
		btn.gui_input.connect(func(e: InputEvent):
			for a in [["ui_up", -12], ["ui_down", 12]]:
				if e.is_action_pressed(a[0], true):
					scroll.scroll_vertical += a[1]
					btn.accept_event())
		back.add_child(btn)
		buttons.append(btn)
	for c in later:
		body.add_child(c)
	later.append(back)
	box.add_child(back)
	for c in later:
		c.modulate.a = 0.0
	_report.visible = true
	await get_tree().process_frame
	var inner := body.get_combined_minimum_size()
	var room := 176.0 - (_report.get_combined_minimum_size().y - scroll.get_combined_minimum_size().y)
	scroll.custom_minimum_size = Vector2(inner.x, minf(inner.y, room))
	_report.reset_size()
	await get_tree().process_frame
	var at := ((Vector2(320, 180) - _report.size) / 2.0).round()
	# Reduced motion: all of it at once, faded in (hooks.js Report: finish()).
	var still := not Settings.motion_ok()
	if still:
		_report.position = at
		_report.modulate.a = 0.0
		create_tween().tween_property(_report, "modulate:a", 1.0, 0.3)
		banner.modulate.a = 1.0
		for c in counts:
			c[0].text = "%s%d%s" % [c[2], c[1], c[3]]
	# Up from below, settling with a little overshoot (style.css report-up).
	_report.pivot_offset = _report.size / 2.0
	if not still:
		await _report_up(at, banner, counts)
	# Closed with Esc while counting: nothing more to show or play.
	if not _report.visible:
		return
	_report_rest(later, buttons, cleared, level_up, catches, score, still)


## The report rising, its banner stamping down, its numbers counting up in turn.
func _report_up(at: Vector2, banner: Control, counts: Array) -> void:
	_report.position = at + Vector2(0, 80)
	_report.scale = Vector2(0.9, 0.9)
	_report.modulate.a = 0.0
	var up := create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	up.tween_property(_report, "position", at, 0.7)
	up.tween_property(_report, "scale", Vector2.ONE, 0.7)
	up.tween_property(_report, "modulate:a", 1.0, 0.3)
	# The banner stamps down (style.css stamp: from big and tilted).
	await get_tree().create_timer(0.4).timeout
	banner.pivot_offset = banner.size / 2.0
	banner.scale = Vector2(2.6, 2.6)
	banner.rotation_degrees = -8.0
	var st := create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	st.tween_property(banner, "scale", Vector2.ONE, 0.5)
	st.tween_property(banner, "rotation_degrees", 0.0, 0.5)
	st.tween_property(banner, "modulate:a", 1.0, 0.2)
	await get_tree().create_timer(0.1).timeout
	for c in counts:
		await _count_up(c[0], c[1], c[2], c[3])
	await get_tree().create_timer(0.25).timeout


## Then the rest fades in, the buttons wake and the jingles play.
func _report_rest(later: Array, buttons: Array[Button], cleared: bool, level_up: Label, catches: Array, score: Dictionary, still: bool) -> void:
	for c in later:
		var tw := create_tween()
		tw.tween_property(c, "modulate:a", 1.0, 0.5).set_ease(Tween.EASE_OUT)
		if c.has_meta("pop"):
			c.get_meta("pop").call()
	for btn in buttons:
		btn.disabled = false
	buttons[0].grab_focus()
	Sfx.play("cleared" if cleared else "failed")
	if level_up != null:
		create_tween().tween_property(level_up.get_parent(), "modulate:a", 1.0, 0.5)
		Sfx.play("levelup", 0.9)
	if level_up != null and not still:
		# A cheer: four little hops (style.css cheer).
		var badge: Control = level_up.get_parent()
		badge.pivot_offset = badge.size / 2.0
		var ch := create_tween().set_loops(4)
		ch.tween_property(badge, "scale", Vector2(1.06, 1.06), 0.25).set_trans(Tween.TRANS_SINE)
		ch.tween_property(badge, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_SINE)
	var tiers: Array = catches.map(func(c): return String(c["rarity"]))
	for best in ["legendary", "rare", "uncommon"]:
		if best in tiers:
			Sfx.play(best, 1.9 if level_up != null else 0.9)
			break
	if score.get("demo_done", false):
		_demo_done()


## One number of the report counting up from 0 (eased out, a tick every 45 ms, white while it counts), then a
## bump (hooks.js Report countOne).
func _count_up(n: Label, to: int, pre: String, suf: String) -> void:
	var secs := 0.05 if to == 0 else minf(0.22, 0.08 + to * 0.0015)
	var col: Color = n.get_theme_color("font_color")
	n.add_theme_color_override("font_color", Palette.WHITE)
	var start := Time.get_ticks_msec()
	var last_tick := -1000
	while true:
		var now := Time.get_ticks_msec()
		var k := minf(1.0, (now - start) / (secs * 1000.0))
		n.text = "%s%d%s" % [pre, roundi(to * (1.0 - pow(1.0 - k, 3.0))), suf]
		if k >= 1.0 or not _report.visible:
			break
		if now - last_tick > 45:
			Sfx.play("tick")
			last_tick = now
		await get_tree().process_frame
	n.add_theme_color_override("font_color", col)
	n.pivot_offset = n.size / 2.0
	var tw := create_tween()
	tw.tween_property(n, "scale", Vector2(1.18, 1.18), 0.1)
	tw.tween_property(n, "scale", Vector2.ONE, 0.18)
	await get_tree().create_timer(0.02).timeout


## Leaving partway (the menu): the trip is dropped, as the prototype's Leave: no fish, no pay, nothing saved.
func _leave_trip() -> void:
	Music.set_mood(0)
	Music.set_rush(false)
	fight = null
	trip = null
	_note_up = false
	_brief.visible = false
	guiding = false
	line_out = false
	_passage_box.visible = false
	_tip.visible = false
	angler.get_up()
	angler.walk_to(Angler.HOME_X)
	_show_patches()


## The demo's ending, over the report (the prototype's TripLive #demo-done): every star at its spots is yours.
func _demo_done() -> void:
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(220, 0)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	card.add_child(v)
	var head := _label(tr("That's the demo"), 16, C_GOLD)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(head)
	for t in [tr("Every star at Stillglass Lake and the Reedbed is yours. That's all there is to fish in the demo."),
			tr("Thanks for playing! The full game is in the works, with the rest of the lake and the worlds past it.")]:
		var l := _label(t, 10, Palette.INK)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(210, 0)
		v.add_child(l)
	var keep := Button.new()
	keep.text = "Keep fishing"
	keep.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	keep.pressed.connect(func():
		Sfx.play("click")
		card.queue_free())
	v.add_child(keep)
	_ui.add_child(card)
	card.reset_size()
	await get_tree().process_frame
	card.position = ((Vector2(320, 180) - card.size) / 2.0).round()
	keep.grab_focus()


## Off the report: back to this spot's water, or on to the bag ("bag") or the map ("fish").
func _close_report(then := "") -> void:
	Sfx.play("click")
	_report.visible = false
	fight = null
	trip = null
	angler.get_up()
	angler.walk_to(Angler.HOME_X)
	_show_patches()
	if then == "bag":
		open_page("bag")
	elif then == "fish":
		open_map()


# --- building the UI ----------------------------------------------------------------------------------


func _build_ui() -> void:
	_theme = UiTheme.make()
	var layer := CanvasLayer.new()
	add_child(layer)
	_ui = Control.new()
	_ui.theme = _theme
	_ui.size = Vector2(320, 180)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_ui)

	_go_fish = Button.new()
	_go_fish.text = "Go fishing"
	_go_fish.visible = false
	_go_fish.focus_mode = Control.FOCUS_NONE
	_go_fish.pressed.connect(open_map)
	_ui.add_child(_go_fish)
	_go_fish.size = _go_fish.get_combined_minimum_size()
	_go_fish.position = Vector2(316 - _go_fish.size.x, 164)

	_hint = _label(tr("Pick a shimmer on the water to cast there."), 10, Palette.INK)
	_hint.position = Vector2(0, 166)
	_hint.size = Vector2(320, 10)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ui.add_child(_hint)

	_card = PanelContainer.new()
	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 2)
	_card.add_child(cv)
	_card.visible = false
	_ui.add_child(_card)

	_passage_box = PanelContainer.new()
	_passage_box.position = Vector2(8, 6)
	_passage_box.custom_minimum_size = Vector2(304, 0)
	var pv := VBoxContainer.new()
	_passage_box.add_child(pv)
	_land_flash = Panel.new()
	_land_flash.theme_type_variation = "LandFlash"
	_land_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_land_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_land_flash.modulate.a = 0.0
	_run_flash = _overlay("RunFlash")
	_slip_glow = _overlay("SlipGlow")
	_passage = RichTextLabel.new()
	_passage.bbcode_enabled = true
	_passage.fit_content = true
	_passage.scroll_active = false
	_passage.custom_minimum_size = Vector2(296, 0)
	_passage.add_theme_font_override("normal_font", UiTheme.font())
	_passage.add_theme_font_size_override("normal_font_size", 11)
	pv.add_child(_passage)
	var row := HBoxContainer.new()
	row.custom_minimum_size = Vector2(0, 23) # tall enough for the skill buttons, so the box never changes size
	_tension = ProgressBar.new()
	_tension.show_percentage = false
	_tension.custom_minimum_size = Vector2(72, 4)
	_tension.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_tension.theme_type_variation = "TensionBar"
	row.add_child(_label(tr("Line"), 10, Palette.DIM))
	row.add_child(_tension)
	_spares = _label("", 10, Palette.DIM)
	row.add_child(_spares)
	_stats = _label("", 10, Palette.DIM)
	row.add_child(_stats)
	_skills = HBoxContainer.new()
	_skills.add_theme_constant_override("separation", 2)
	_skills.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_skills.alignment = BoxContainer.ALIGNMENT_END
	row.add_child(_skills)
	pv.add_child(row)
	_passage_box.visible = false
	_ui.add_child(_passage_box)

	_count_box = ColorRect.new()
	_count_box.color = Color(Palette.SHADOW, 0.75)
	_count_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_count_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	_count_box.visible = false
	_passage_box.add_child(_count_box)
	_passage_box.add_child(_land_flash)
	_count = _label("", 32, Palette.GOLD)
	_count.add_theme_color_override("font_shadow_color", Palette.SHADOW)
	_count.add_theme_constant_override("shadow_offset_x", 2)
	_count.add_theme_constant_override("shadow_offset_y", 2)
	_count.set_anchors_preset(Control.PRESET_FULL_RECT)
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_count_box.add_child(_count)

	_brief = PanelContainer.new()
	_brief.custom_minimum_size = Vector2(304, 0)
	_brief.visible = false
	var bh := HBoxContainer.new()
	bh.add_theme_constant_override("separation", 4)
	_brief.add_child(bh)
	var fbox := Control.new()
	fbox.custom_minimum_size = Vector2(OdileFace.SIZE, OdileFace.SIZE)
	fbox.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	bh.add_child(fbox)
	_brief_face = OdileFace.new()
	fbox.add_child(_brief_face)
	_brief_emote = _label("", 10, Palette.INK)
	_brief_emote.position = Vector2(OdileFace.SIZE - 8, OdileFace.SIZE - 8)
	fbox.add_child(_brief_emote)
	_brief_text = RichTextLabel.new()
	_brief_text.bbcode_enabled = true
	_brief_text.fit_content = true
	_brief_text.scroll_active = false
	# Its width given (304, less the face and the margins), so it wraps to its true height from the first layout.
	_brief_text.custom_minimum_size = Vector2(304 - 8 - OdileFace.SIZE - 4, 0)
	_brief_text.add_theme_font_size_override("normal_font_size", 10)
	_brief_text.add_theme_font_size_override("italics_font_size", 10)
	bh.add_child(_brief_text)
	_ui.add_child(_brief)

	_tip = PanelContainer.new()
	_tip.position = Vector2(40, 140)
	_tip.custom_minimum_size = Vector2(240, 0)
	_tip_text = RichTextLabel.new()
	_tip_text.bbcode_enabled = true
	_tip_text.fit_content = true
	_tip_text.add_theme_font_size_override("normal_font_size", 10)
	_tip.add_child(_tip_text)
	_tip.visible = false
	_ui.add_child(_tip)

	_report = PanelContainer.new()
	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 1)
	_report.add_child(rv)
	_report.visible = false
	_ui.add_child(_report)

	_tuning = Tuning.new()
	_tuning.visible = false
	_tuning.closed.connect(func():
		_tuning.visible = false
		_show_patches())
	_ui.add_child(_tuning)

	_menu = Menu.new()
	add_child(_menu)
	_menu.build(_theme)
	_menu.leave_trip.connect(_leave_trip)
	_menu.tune.connect(open_tuning)


## A fish's sprite (art/fish, 16x12), or its emoji if it has none yet.
func _fish_icon(name: String) -> Control:
	var path := "res://art/fish/%s.png" % name
	if ResourceLoader.exists(path):
		var t := TextureRect.new()
		t.texture = load(path)
		t.custom_minimum_size = Vector2(16, 12)
		t.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		return t
	return _label(GameData.fish[name]["icon"], 10, Palette.INK)


func _label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l
