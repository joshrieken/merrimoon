extends Node2D
## Stillglass Lake: the scene (layers rendered from the prototype, art/stillglass), the patches on the water,
## and a trip from cast to report. One screen for the slice (docs/PORT.md); it moves into its own scenes as
## the game grows.
##
## States: PICK (choose a patch: arrows/stick or click), CARD (its fish and Cast), TRIP (Odile's notes, then
## typing the passage), REPORT (the result; any confirm goes back to the water). Keys type only in TRIP.

enum State { OPENING, CALL, LOOK, MAP, PAGE, TUNE, PICK, CARD, CASTING, TRIP, LANDING, REPORT, TRAVEL }

## The lake's art, back to front (art/src/stillglass.aseprite, one layer each; tools/export_art.sh). A spot with
## its own version of a layer has `<layer>_<id>.png` (the Reedbed's reflection).
const LAYERS := [
	"sky",
	"galaxy",
	"stars",
	"moon",
	"ark",
	"clouds",
	"hills",
	"trees",
	"near_hills",
	"water",
	"reflection",
	"moon_refl",
	"ripples",
	"star_glints",
	"glitter",
	"lantern_glow",
	"reeds",
	"shimmer",
	"pier",
	"bucket"
]
## Drawn where they are, never carried on sideways over a wider screen: they move, or stand alone in the sky.
## The stretch of pier repeated past the picture's left edge: art x 16 to 52, one post (36 apart), no rope.
const PIER_TILE := Vector2(16, 52)
const AS_DRAWN := ["moon", "moon_refl", "ark", "clouds", "glitter", "lantern_glow", "reeds", "bucket"]
const ROD := Palette.DEEP_NIGHT
const LINE := Palette.LINE
const PATCH_Y := 131.0
const C_GOLD := Palette.GOLD
const C_BLUE := Palette.BLUE

var state := State.PICK
## Off in test runs (tools/playthrough.gd and films): their window sits off the screen and loses focus.
var pause_on_blur := true
var spot: Dictionary
var patch_list: Array = []
var selected := 0
var _chosen := false  # (a shimmer picked yet, this time at the lake)
var trip: Trip
var fight: Fight
var bob := Vector2(150, 132)
var bob_dip := 0.0
var line_out := false
## Fish coming up out of the water into the bucket (hooks.js reelIn): each {t, dur, w, col, from}; newest on line.
var _flights: Array = []
var _sky: Node2D
var _stars_up: Sprite2D
var _galaxy_up: Sprite2D
const DAY_NIGHT := preload("res://shaders/day_night.gdshader")
## Where the bottom row's buttons sit on (their bottom edge).
const BOTTOM_ROW := 176.0
var _clouds: Clouds
var _haze_colors := [Palette.SHADOW, Palette.SHADOW]  # (the sky behind the parked ark, [night, day]: haze_color)
var _sky_colors := [Palette.SHADOW, Palette.SHADOW]  # (the sky over the picture, [night, day]; the water's below)
var _water_colors := [Palette.SHADOW, Palette.SHADOW]
## Drops thrown up at the bobber: the drops as a fish leaves the water, the splash (style.css drop, splash).
var _drops: Array = []
## The quick cast back out after a catch: how far along (1 = the bobber is on the water).
var _recast := 1.0
var _trophy := {}
var _plop := -1.0
## The passage box's flash when a fish is landed, its rarity's color (style.css land-flash).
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
## When the opening parked the ark: its bob grows in from still then, so the hand-over doesn't hop.
var ark_still_at := -1e9
var _patches_root: Node2D
var _line: Node2D
var _lilies: Node2D
## The ark mirrored faintly in the water, as the moon is (owner, 2026-12-08): its picture flipped about the horizon.
var _ark_refl := Sprite2D.new()
var _features: SpotFeatures
var _go_fish: Button
var hud: Hud
var _page: ScreenWindow
var _page_kind := ""
var angler: Angler
var _note_up := false
var camera: Camera2D
var opening: Opening
var parked_shuttle: Shuttle  # (waiting on the pier through Odile's first call)
var home: Home
var comm: Comm
var _card: PatchCard
var _hint: Control  # (whether the arrow over the picked shimmer may show: PatchMarker.pointed)
var _passage_box: PassageBox
## The trip's skill buttons, in key order ([ ] \\, or Alt+1/2/3).
## WPM, accuracy and fish so far (the prototype's trip hud).
## Odile's note before the countdown (hooks.js briefing), a first visit's; Space, Enter or a click starts.
var _brief: TripBrief
var _brief_at := 0
var _cast_target := Vector2.ZERO
## The countdown over the passage (the prototype's .countdown): a dark veil and a big gold number.
var _report: Report
var _tuning: Tuning
var _menu: Menu
## The game's clock in ms: it stops while the menu has the game paused, so a trip waits too.
var _clock := 0.0


func _ready() -> void:
	_fit_window()
	# (A method of this main, so a reload's old main lets go of it by itself: bound to RestCard's static function it
	# stayed hooked up, and every reload logged "already connected".)
	Days.new_day.connect(_on_new_day)
	spot = GameData.spot(int(Save.data.get("spot", 0)))
	if spot.is_empty() or not Rules.in_build(spot) or not Rules.is_open(Save.data, spot):
		spot = GameData.spot(0)
	for name: String in LAYERS:
		var s := Sprite2D.new()
		s.texture = load("res://art/stillglass/%s.png" % name)
		s.centered = false
		# Night or day (its day art set by _dress_spot; DayNight turns between them).
		var dm := ShaderMaterial.new()
		dm.shader = DAY_NIGHT
		dm.set_shader_parameter("wrap", name == "stars")
		DayNight.follow(dm)
		s.material = dm
		add_child(s)
		_layer[name] = s
	# The clouds layer stays as the art; what's drawn is Clouds, its pieces drifting.
	_clouds = Clouds.new(_layer["clouds"])
	add_child(_clouds)
	move_child(_clouds, _layer["clouds"].get_index() + 1)
	# The clock turns the time only while the angler is at home or on the map, no call going.
	DayNight.calm = func() -> bool: return state in [State.LOOK, State.PICK, State.MAP, State.PAGE] and comm == null
	# The day's clock stops for the opening and a call (and the menu, which pauses everything).
	Days.hold = func() -> bool: return state == State.OPENING or comm != null or DayNight.locked
	_sky = Node2D.new()
	_sky.draw.connect(_draw_sky)
	DayNight.shown.connect(func(_k: float) -> void: _sky.queue_redraw())
	add_child(_sky)
	# Over the sky layer (its fill sits above the picture and fades down over its top rows), under the galaxy,
	# which carries on above the picture over a taller screen (_galaxy_up, the band's next 180 rows, a child of
	# the fill so it comes and goes with it), and under the moon, clouds and stars.
	move_child(_sky, _layer["galaxy"].get_index())
	_galaxy_up = Sprite2D.new()
	_galaxy_up.texture = load("res://art/stillglass/galaxy_up.png")
	_galaxy_up.centered = false
	_galaxy_up.region_enabled = true
	var gm := ShaderMaterial.new()
	gm.shader = DAY_NIGHT
	gm.set_shader_parameter("day_tex", load("res://art/stillglass/galaxy_up_day.png"))
	DayNight.follow(gm)
	_galaxy_up.material = gm
	_sky.add_child(_galaxy_up)
	_ark_refl.texture = _layer["ark"].texture
	var rm := _layer["ark"].material.duplicate() as ShaderMaterial
	rm.set_shader_parameter("ripple", 1.5)
	DayNight.follow(rm)
	_ark_refl.material = rm
	_ark_refl.centered = false
	_ark_refl.flip_v = true
	_ark_refl.modulate.a = 0.22
	add_child(_ark_refl)
	move_child(_ark_refl, _layer["reflection"].get_index() + 1)
	ArkLook.dress(_layer["ark"], _ark_refl)
	# The lily pads, over the water and its glints, under its shimmer: each bobs on its own slow swell.
	_lilies = Node2D.new()
	_lilies.draw.connect(_draw_lilies)
	add_child(_lilies)
	move_child(_lilies, _layer["shimmer"].get_index())
	# Fireflies and the lantern's moths by night, birds and a duck by day: over the water, under the pier.
	var critters := Critters.new()
	add_child(critters)
	move_child(critters, _layer["pier"].get_index())
	# The spot's own things on the lake (the Reedbed's reeds), over the water, under the pier.
	_features = SpotFeatures.new()
	add_child(_features)
	move_child(_features, _layer["pier"].get_index())
	_patches_root = Node2D.new()
	add_child(_patches_root)
	move_child(_patches_root, _layer["pier"].get_index())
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
	# The picture sits on Screen.frame; past it each layer's edge pixels carry on, so a wide or tall screen shows
	# more sky and water instead of bars (until the art is drawn wider).
	_fit_screen()
	Screen.changed.connect(_fit_screen)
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
	# The weather, over the whole lake and the angler (Weather, WeatherView).
	add_child(WeatherView.new())
	home.call_odile.connect(func() -> void: _start_call("main"))
	home.earshell_call.connect(func() -> void: _start_call("again"))
	# The first launch opens out in space and lands on the pier (Opening); after that, straight to the lake.
	if not Save.data.get("opened", false):
		state = State.OPENING
		_hint.visible = false
		hud.menu_quiet = true
		hud._menu_button.modulate.a = 0.15
		opening = Opening.new(self)
		opening.finished.connect(_after_opening)
		add_child(opening)
	else:
		Ambience.begin()
		# Back at the lake: the ark glides in and the shuttle sets the angler down on the pier (Travel's arrival;
		# with reduced motion, straight there).
		if Settings.motion_ok():
			hud.menu_quiet = true
			state = State.TRAVEL
			_hint.visible = false
			home.tackle_out = true  # (it rides down with the bucket)
			home.tackle_node().visible = false
			var land := Travel.new(self, int(spot["id"]))
			land.landing_only = true
			land.finished.connect(_after_opening)
			add_child(land)
		else:
			_after_opening()


func _after_opening() -> void:
	hud.menu_quiet = false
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


## Home: the tackle box on the pier; before Odile's second call a look around (Call Odile once a practice cast
## has landed), else the tuning if the reel isn't tuned yet, else the patches.
func _arrive() -> void:
	_music_when_standing()
	home.show_tackle()
	if not Save.data.get("tutorial_done", false):
		state = State.LOOK
		_hint.visible = false
		home.show_call_button(Save.data.get("practiced", false))
	elif Save.tuned():
		_show_patches()
	else:
		open_tuning()


## The music once the angler is standing at their spot, ready (owner, 2026-12-08), not the shuttle's leaving.
func _music_when_standing() -> void:
	while angler.walking:
		await get_tree().process_frame
	Music.begin()


## Odile on the comm: "hello" (the first visit's first call), "main" (calling her back: the rest of it, then the
## tuning) or "again" (calling her from the Moonpager after that: the next of her sets, in order, round again).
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
			var own: bool = kind != "again" and calls.has(kind)  # (a call of its own: a trophy's)
			lines = calls[kind] if own else sets[int(Save.data.get("calls", 0)) % sets.size()]
	comm = Comm.new(self, lines, kind == "hello", last)
	# Called from the Moonpager: it's already out and in hand.
	comm.in_hand = angler.call_pose == "call"
	comm.ended.connect(_after_call.bind(kind))
	add_child(comm)


func _after_call(kind: String) -> void:
	comm = null
	match kind:
		"hello":
			Save.data["notes_seen"].append("hello")
			Save.write()
			Travel.send_off(self, parked_shuttle, is_instance_valid(parked_shuttle))
			home.show_tackle()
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
			if kind != "again":
				Save.data["notes_seen"].append(kind)
			Save.write()
			_show_patches()


## The dock: Home back to the lake, Fish the map, the shop, the bag and the logbook as pages over it.
func _on_dock(which: String) -> void:
	if not state in [State.PICK, State.PAGE, State.MAP] or Ink.busy:
		return
	Ink.through(
		func() -> void:
			_close_overlays()
			match which:
				"home":
					_show_patches()
				"fish":
					state = State.PICK
					open_map()
				_:
					open_page(which)
	)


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
	map.cast_here.connect(
		func(id: int) -> void:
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
			add_child(go)
	)
	map.closed.connect(_show_patches)
	add_child(map)


## Fishing at another spot: its look on the lake, its patches; remembered in the save.
func set_spot(id: int) -> void:
	spot = GameData.spot(id)
	Ambience.set_spot(id)
	Save.data["spot"] = id
	Save.write()
	_dress_spot()


## A lake layer's art as it's drawn (past the picture's edges the shader mirrors it).
func _lake_tex(name: String, file: String) -> Texture2D:
	return null if name == "ark" else load(file)  # (The ark is the opening's big one: ArkLook.)


## The lake as this spot: its own version of any layer (`<layer>_<id>.png`) and its features.
func _dress_spot() -> void:
	var id := int(spot["id"])
	for name: String in LAYERS:
		var path := "res://art/stillglass/%s.png" % name
		var own := "res://art/stillglass/%s_%d.png" % [name, id]
		var file := own if ResourceLoader.exists(own) else path
		var day_file := file.replace(".png", "_day.png")
		if not ResourceLoader.exists(day_file):
			# (A spot's own night art with no day art of its own goes by the lake's day art: the Reedbed's moon
			# reflection has none, and the moon's reflection mustn't show by day.)
			day_file = path.replace(".png", "_day.png") if file == own else file
		if not ResourceLoader.exists(day_file):
			day_file = file
		_layer[name].texture = _lake_tex(name, file)
		(_layer[name].material as ShaderMaterial).set_shader_parameter("day_tex", _lake_tex(name, day_file))
	var sky_day: Texture2D = (_layer["sky"].material as ShaderMaterial).get_shader_parameter("day_tex")
	var water_day: Texture2D = (_layer["water"].material as ShaderMaterial).get_shader_parameter("day_tex")
	_sky_colors = [_row_color(_layer["sky"].texture, 0), _row_color(sky_day, 0)]
	_haze_colors = [_row_color(_layer["sky"].texture, 50), _row_color(sky_day, 50)]
	_water_colors = [_row_color(_layer["water"].texture, 179), _row_color(water_day, 179)]
	_clouds.set_day_art(load("res://art/stillglass/clouds_day.png"))
	_sky.queue_redraw()
	_features.spot_id = id
	_features.queue_redraw()


## The lake on the screen: the camera puts the picture on Screen.frame and the layers cover the whole view: each
## layer mirrored past its sides (the shader's `mirror`), the sky above filled with the color of the sky layer's
## top row (its median) and the water below with the water layer's bottom row, the stars repeated sideways and
## mirrored upward. AS_DRAWN stay as drawn.
func _fit_screen() -> void:
	camera.offset = -Screen.frame.position
	var r := Screen.rect()
	for name: String in LAYERS:
		if name in AS_DRAWN:
			continue
		var s: Sprite2D = _layer[name]
		s.region_enabled = true
		s.region_rect = Rect2(r.position.x, 0, r.size.x, 180)
		s.position = s.region_rect.position
		s.texture_repeat = (
			CanvasItem.TEXTURE_REPEAT_ENABLED if name == "stars" else CanvasItem.TEXTURE_REPEAT_DISABLED
		)
		(s.material as ShaderMaterial).set_shader_parameter("mirror", name != "stars")
		(s.material as ShaderMaterial).set_shader_parameter(
			"tile", PIER_TILE if name in ["pier", "reflection"] else Vector2.ZERO
		)
	# The stars over a taller screen: their field mirrored upward (a child, so it twinkles with them).
	var stars: Sprite2D = _layer["stars"]
	if _stars_up == null:
		_stars_up = Sprite2D.new()
		_stars_up.texture = stars.texture
		_stars_up.centered = false
		_stars_up.flip_v = true
		_stars_up.region_enabled = true
		_stars_up.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		_stars_up.use_parent_material = true
		stars.add_child(_stars_up)
	var up := -r.position.y
	_stars_up.visible = up > 0.0
	_stars_up.region_rect = Rect2(r.position.x, 0, r.size.x, up)
	_stars_up.position = Vector2(0, -up)
	var gu := minf(up, 180.0)
	_galaxy_up.visible = gu > 0.0
	_galaxy_up.region_rect = Rect2(r.position.x, 180.0 - gu, r.size.x, gu)
	_galaxy_up.position = Vector2(r.position.x, -gu)
	_sky.queue_redraw()
	_clouds.queue_redraw()


## The sky's color behind the parked ark now, by night or day (ArkLook.sit_back hazes the ark toward it).
func haze_color() -> Color:
	return (_haze_colors[0] as Color).lerp(DayNight.graded(_haze_colors[1]), DayNight.k)


## The sky over the picture on a taller screen and the water under it (a phone held upright), the layers' edges
## fading into them so no line shows.
func _draw_sky() -> void:
	var r := Screen.rect()
	var sky_c: Color = _sky_colors[0].lerp(DayNight.graded(_sky_colors[1]), DayNight.k)
	var water_c: Color = _water_colors[0].lerp(DayNight.graded(_water_colors[1]), DayNight.k)
	var x0 := r.position.x
	var x1 := r.end.x
	if r.position.y < 0.0:
		_sky.draw_rect(Rect2(x0, r.position.y, r.size.x, -r.position.y), sky_c)
		_fade(x0, x1, 0.0, 24.0, sky_c)
	if r.end.y > 180.0:
		_sky.draw_rect(Rect2(x0, 180, r.size.x, r.end.y - 180.0), water_c)
		_fade(x0, x1, 180.0, 156.0, water_c)


## A band from `from` (solid) to `to` (clear) across the view.
func _fade(x0: float, x1: float, from: float, to: float, col: Color) -> void:
	var clear := Color(col, 0.0)
	_sky.draw_polygon(
		PackedVector2Array([Vector2(x0, from), Vector2(x1, from), Vector2(x1, to), Vector2(x0, to)]),
		PackedColorArray([col, col, clear, clear])
	)


static func _row_color(tex: Texture2D, y: int) -> Color:
	var img := tex.get_image()
	if img.is_compressed():
		img.decompress()
	var row: Array[Color] = []
	for x in img.get_width():
		row.append(img.get_pixel(x, y))
	row.sort_custom(func(a: Color, b: Color) -> bool: return a.get_luminance() < b.get_luminance())
	return Color(row[row.size() / 2], 1.0)


## Whether the lake is free for clicks and practice words: home, no call, the angler standing about.
func home_free() -> bool:
	return (
		state in [State.LOOK, State.PICK]
		and comm == null
		and not angler.walking
		and angler.call_pose == ""
		and not get_tree().paused
		and not angler.seated
	)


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
		get_tree().create_timer(2.2).timeout.connect(
			func() -> void:
				if state == State.LOOK:
					home.show_call_button(true)
		)
	return got


## Tuning the reel (the first time, or a retune): the patches wait until it's done.
func open_tuning() -> void:
	state = State.TUNE
	_hint.visible = false
	_card.visible = false
	for m in _patches_root.get_children():
		m.queue_free()
	_tuning.start()


## Mirrors `ark` on the water in place of the ark layer (the opening's big ark as it comes down), or the layer
## again (null).
func reflect(ark: Node2D) -> void:
	(_ark_refl.get_child(0) as ArkLook).follow = ark


func _process(delta: float) -> void:
	_clouds.drift(delta)
	_t += delta
	_clock += delta * 1000.0
	# A phone's keyboard up while the passage or the tuning takes typing.
	Screen.want_keyboard(
		(state == State.TRIP and fight != null and fight.active) or (state == State.TUNE and not _tuning.done)
	)
	# The night's slow loops: the stars and their glints twinkling, the water's shimmer breathing, the ark bobbing
	# (all still with reduced motion, as the prototype's style.css stops every animation).
	for n: String in ["stars", "star_glints"]:
		(_layer[n].material as ShaderMaterial).set_shader_parameter("twinkle", Settings.motion_ok())
	# Rougher water in rain and much rougher in a storm.
	var rough := 1.5 + 0.8 * Weather.amount("rain") + 2.0 * Weather.amount("storm")
	for n: String in ["reflection", "moon_refl", "glitter"]:
		(_layer[n].material as ShaderMaterial).set_shader_parameter("ripple", rough if Settings.motion_ok() else 0.0)
	(_layer["glitter"].material as ShaderMaterial).set_shader_parameter("sparkle", Settings.motion_ok())
	# Under cloud (rain, a storm, fog, snow) the stars, the galaxy and the moon or sun fade, and their light on the
	# water with them.
	var overcast := Weather.overcast()
	# The conditions some fish and a trip's weather go by (Rules.now): the weather once it's mostly in, the time.
	var wk := Weather.kind if Weather.amount(Weather.kind) >= 0.5 else "clear"
	Rules.now = {"weather": wk, "time": "night" if DayNight.k < 0.5 else DayNight.light}
	# The drifting clouds gray as the weather worsens and fade into fog.
	_clouds.modulate = Color(1, 1, 1, 1.0 - 0.6 * Weather.amount("fog")).lerp(
		Color(0.6, 0.6, 0.68, 1.0), overcast * 0.8
	)
	for n: String in ["stars", "galaxy", "moon", "moon_refl", "star_glints", "glitter"]:
		_layer[n].self_modulate.a = 1.0 - 0.85 * overcast
	# The sun lower in the morning and evening (DayNight.sun), the clouds' silver lining following it.
	_layer["moon"].offset.y = DayNight.body_y()
	Gleam.place(_layer)  # (The sun or moon's light on the water.)
	(_clouds.material as ShaderMaterial).set_shader_parameter("moon", Vector2(248.5, 38.5 + _layer["moon"].offset.y))
	if Settings.motion_ok():
		_layer["shimmer"].modulate.a = 0.7 + 0.3 * sin(_t * 2.1)
		var u := (_t - ark_still_at) * 0.5
		_layer["ark"].position.y = sin(u) * minf(1.0, u / PI)
	var ark: Sprite2D = _layer["ark"]
	_ark_refl.visible = ark.visible or (_ark_refl.get_child(0) as ArkLook).follow != null
	_ark_refl.position = Vector2(ark.position.x, 21.0 - ark.position.y)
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
	_passage_box.run_flash.modulate.a = 1.0 if run else 0.0
	# (Reduced motion: a steady red border, style.css .water.running.)
	_passage_box.run_flash.self_modulate = (
		Palette.RUN if int(_clock / 250.0) % 2 == 0 or not Settings.motion_ok() else Palette.RUN_DEEP
	)
	bob_dip = move_toward(bob_dip, 0.0, delta * 6.0)
	_catch_step(delta)
	_line.queue_redraw()
	_lilies.queue_redraw()
	home.show_title(state in [State.LOOK, State.PICK] and int(spot["id"]) == 0 and not home.tackle_or_device_open())
	var lake := state == State.PICK
	# (Not the dock while the Moonpager is out: it sits to the right, over the dock's place.)
	var at_home := lake or (state == State.LOOK and not Rules.TYPING and comm == null)
	hud.show_for(at_home and not home.device.visible, state in [State.PAGE, State.MAP])
	hud.here = _page_kind if state == State.PAGE else ("fish" if state == State.MAP else "home")
	_go_fish.visible = (
		lake and Save.data.get("tutorial_done", false) and not Hud.is_open("fish") and Rules.open_spots(Save.data) >= 2
	)
	for m: PatchMarker in _patches_root.get_children():
		m.pointed = _hint.visible and m.n == selected and not _chosen and int(Save.data["trips"]) == 0
	# (Owner, 2026-12-08: once a word on the water has been caught.)
	home.show_earshell(state in [State.LOOK, State.PICK] and Save.data.get("practiced", false))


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
		var dy := 0.5 + 0.5 * sin(phase)
		var pk := (_t - lily_poked) / 0.8
		if lily_poked >= 0.0 and pk > 0.1 and pk < 0.45:
			dy += 1.0
		var dx := sin((_t if Settings.motion_ok() else 0.0) * 0.23 + i * 1.7) * 1.0
		var at := Vector2(l[0] + dx, l[1] + dy)
		var w: int = l[2]
		_lilies.draw_rect(Rect2(at + Vector2(2, 0), Vector2(w - 5, 1)), C_LILY)
		_lilies.draw_rect(Rect2(at + Vector2(0, 1), Vector2(w, 1)), C_LILY)
		_lilies.draw_rect(Rect2(at + Vector2(1, 2), Vector2(w - 2, 1)), C_LILY)
		# A faint ring where the pad dips.
		var k := fmod(phase, TAU) / TAU
		if k > 0.08 and k < 0.3:
			var a := 0.18 * (1.0 - (k - 0.08) / 0.22)
			_lilies.draw_rect(Rect2(at + Vector2(-2, 3), Vector2(w + 4, 1)), Color(Palette.LILY_SHEEN, a))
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
	var rod := _curve(hand, bend, tip)
	_line.draw_polyline(rod, ROD, 2.0)
	# Its lit top edge, so it shows against the night.
	for i in rod.size():
		rod[i] += Vector2(0, -1)
	_line.draw_polyline(rod, Palette.ROD_LIT, 1.0)
	Angler.draw_reel(_line, hand, (fight.index if fight else 0) * PI / 2.0 + PI / 4.0, angler.reel_shoulder())
	_draw_flights()
	if not _flights.is_empty():
		var pose := _flight_pose(_flights.back())
		_line.draw_line(
			tip, pose[0] + Vector2(0, -5.0 * pose[1]).rotated(deg_to_rad(pose[2] + 90.0)), Color(LINE, 0.7), 1.0
		)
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
	_line.draw_polyline(
		_curve(
			tip,
			sag,
			at + (Vector2(0, 0.5) if angler.strain == "danger" and int(_clock / 60.0) % 2 == 1 else Vector2.ZERO)
		),
		lc,
		lw
	)
	_line.draw_rect(Rect2(at + Vector2(-1, -2), Vector2(2, 2)), Palette.PINK)
	_line.draw_rect(Rect2(at + Vector2(-1, 0), Vector2(2, 1)), Palette.INK)


## The bobber's water (scene.ex bobber-water): a shadow circling in the two words before a bite, three rings
## spreading when it takes, churn while the fish runs.
const CHURN := [Vector2(-6, -1), Vector2(5, -2), Vector2(-3, 2), Vector2(3, 3), Vector2(-9, 1), Vector2(8, 1)]


func _draw_bob_water() -> void:
	if not fight:
		return
	var n := fight.words.size()
	var ahead := (
		int(fight.bites[fight.next_bite]["at"]) - n
		if fight.fight.is_empty() and fight.next_bite < fight.bites.size()
		else 0
	)
	if ahead > 0 and ahead <= 2:
		# Round a loop in 2.4 s, behind and to the right of the bobber (style.css stir).
		var a := fmod(_clock, 2400.0) / 2400.0 * TAU
		var c := bob + Vector2(7, 0) + Vector2(-6.5 + 6.5 * cos(a), -2.0 * sin(a))
		_ellipse(c, 4.0, 1.1, Color(Palette.WATER_DEEP, 0.7), true)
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
	for i in patch_list.size():
		var m := PatchMarker.new()
		m.position = PatchMarker.place(
			patch_list[i]["layer"], i >= patch_list.size() / 2, patch_list.size() / 2, PATCH_Y
		)
		m.n = i
		m.locked = not Rules.patch_open(patch_list[i], Save.data["upgrades"])
		m.visible = not m.locked  # (shimmers further out show once the gear reaches them)
		m.main = self
		_patches_root.add_child(m)
	selected = clampi(selected, 0, patch_list.size() - 1)
	_chosen = false
	_mark_selected()
	_hint.visible = true
	_card.visible = false


func _mark_selected() -> void:
	for m in _patches_root.get_children():
		m.selected = m.n == selected and _chosen  # (none ringed till one is picked: let them find it)


func pick_patch(i: int) -> void:
	if state != State.PICK and state != State.CARD:
		return
	selected = i
	_chosen = true
	state = State.CARD
	Sfx.play("click")
	_hint.visible = false
	_fill_card()
	_mark_selected()


func _fill_card() -> void:
	_card.show_patch(patch_list[selected], _patches_root.get_child(selected).position)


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
	# The first trip: the passage writes itself in as the angler sits, so the eye goes to the box first.
	if int(Save.data["trips"]) == 0:
		_passage_box.write_in()
	_paint_tension()
	await angler.sit().finished
	angler.stow_rod()
	# Her first-visit notes before the countdown, as the prototype's briefing: the start, the bite, the line tightening.
	var lines: Array = []
	for k: String in ["start", "bite", "tight"]:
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
	_brief.show_lines(lines, Vector2(_passage_box.position.x, _passage_box.position.y + _passage_box.size.y + 4))
	_brief_at = Time.get_ticks_msec()
	_note_up = true
	Sfx.play("blip")


func _end_brief() -> void:
	_note_up = false
	_brief.hide_brief()
	_countdown()


## 3, 2, 1 over the passage, a tick each (0.8 s apart); the rod comes out as it starts and the cast goes as "1"
## ends, so the bobber lands on the water as the trip begins.
func _countdown() -> void:
	angler.ready_rod()
	_passage_box.count_box.visible = true
	for i in 3:
		get_tree().create_timer(i * 0.8).timeout.connect(
			func() -> void:
				_passage_box.count.text = str(3 - i)
				Sfx.play("count")
				_passage_box.count.pivot_offset = _passage_box.count.size / 2.0
				_passage_box.count.scale = Vector2(1.6, 1.6) if Settings.motion_ok() else Vector2.ONE
				_passage_box.count.modulate.a = 0.0
				var tw := create_tween().set_parallel(true)
				tw.tween_property(_passage_box.count, "scale", Vector2.ONE, 0.7).set_trans(Tween.TRANS_QUINT).set_ease(
					Tween.EASE_OUT
				)
				tw.tween_property(_passage_box.count, "modulate:a", 1.0, 0.28)
		)
	get_tree().create_timer(1.76 - Angler.CAST_RELEASE + 0.1).timeout.connect(
		func() -> void:
			angler.cast()
			get_tree().create_timer(Angler.CAST_RELEASE).timeout.connect(
				func() -> void:
					var tip := angler.rod_tip()
					bob = tip
					line_out = true
					Sfx.play("cast")
					create_tween().tween_method(
						func(t: float) -> void: bob = tip.lerp(_cast_target, t) + Vector2(0, -sin(t * PI) * 20),
						0.0,
						1.0,
						0.55
					)
			)
	)
	get_tree().create_timer(2.4).timeout.connect(
		func() -> void:
			_passage_box.count_box.visible = false
			_begin_trip()
	)


func _setup_fight() -> void:
	bob_dip = 1.5
	_flights.clear()
	_drops.clear()
	_recast = 1.0
	fight = Fight.new(trip.passage, trip.params, trip.bites)
	fight.fight_started.connect(_on_bite)
	fight.fight_won.connect(_on_fight_won)
	fight.snapped.connect(_on_snap)
	fight.slipped.connect(
		func() -> void:
			slip_ms = _now()
			_slip_at = _clock
			_passage_box.slip_glow.modulate.a = 1.0
			create_tween().tween_property(_passage_box.slip_glow, "modulate:a", 0.0, 0.3).set_ease(Tween.EASE_OUT)
			Sfx.play("miss")
			angler.flinch()
	)
	fight.run_started.connect(func() -> void: Sfx.play("run"))
	fight.rush_changed.connect(
		func(on: bool) -> void:
			if on:
				Sfx.play("rush")
				# (A streak lifts: sparkles at the bobber and the word over it; owner, 2026-12-08: juice on successes.)
				_drops.append({"t": 0.0, "at": bob, "kind": "spark", "col": Palette.GOLD})
				UiBits.float_text(_ui, _theme, bob, tr("Streak!"), Palette.GOLD)
	)
	fight.finished.connect(_on_finished)
	_passage_box.fight = fight
	_passage_box.spares.visible = trip.params["snap"] != false
	_passage_box.build_skills(trip.params["skills"])


func _begin_trip() -> void:
	state = State.TRIP
	angler.on_trip = true
	_show_guide()
	_paint_passage()
	_paint_tension()


## On the very first trip, the keycap in the box's row showing the first letter until it's typed.
func _show_guide() -> void:
	# (Shown, not told: the keycap tapping out the first letter in the box's row, until it's typed.)
	if guiding:
		_passage_box.key.show_key(fight.text[0])


func _now() -> int:
	return int(_clock)


func _input(event: InputEvent) -> void:
	# A tap while typing brings a put-away phone keyboard back (the prototype's "tap the water to keep typing").
	if event is InputEventScreenTouch and event.pressed:
		Screen.keyboard_again()
	if event.is_action_pressed("pause"):
		return
	if state == State.CASTING and _note_up:
		var press := false
		if event is InputEventKey:
			press = Settings.is_skip_key(event)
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
	if code < 32 or Settings.is_shortcut(event):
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
	_paint_passage()


## On a desktop: the biggest whole-number multiple of 320x180 that fits 90% of the screen (in its real pixels, so
## a Retina screen gets a properly big window), centered.
func _fit_window() -> void:
	if not OS.has_feature("pc") or DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_WINDOWED:
		return
	# A debug build pretending to be another device (DeviceSim) sizes the window itself.
	if not Screen.sim.is_empty():
		return
	# A window sized on the command line (--resolution; test runs, small and off the screen) is left as it was put.
	var start := DisplayServer.window_get_size()
	var base := Vector2i(320, 180)
	if start != base and start != Vector2i(Vector2(base) * DisplayServer.screen_get_scale()):
		return
	var screen := DisplayServer.window_get_current_screen()
	var area := DisplayServer.screen_get_usable_rect(screen)
	var scale := maxi(1, int(floor(minf(area.size.x / 320.0, area.size.y / 180.0) * 0.9)))
	var size := Vector2i(320 * scale, 180 * scale)
	DisplayServer.window_set_size(size)
	DisplayServer.window_set_position(area.position + (area.size - size) / 2)


func _on_new_day(dozed: bool, summary: Dictionary) -> void:
	RestCard.morning(dozed, summary, self)


## Switching away mid-trip or mid-tuning opens the menu, which pauses the clock until the player is back; a phone's
## back button is Esc.
func _notification(what: int) -> void:
	# (Instead of quitting the game: project.godot quit_on_go_back is off.)
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		var back := InputEventAction.new()
		back.action = "pause"
		back.pressed = true
		Input.parse_input_event(back)
		return
	if (
		what == NOTIFICATION_APPLICATION_FOCUS_OUT
		and pause_on_blur
		and state in [State.TRIP, State.TUNE]
		and _menu
		and not _menu.visible
	):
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
		if (
			event is InputEventKey
			and event.pressed
			and not event.echo
			and not Settings.is_shortcut(event)
			and event.unicode >= 97
			and event.unicode <= 122
		):
			if home.type_char(char(event.unicode)):
				get_viewport().set_input_as_handled()
				return
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			home.poke(get_global_mouse_position())
	match state:
		State.PICK:
			if event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
				var d := -1 if event.is_action_pressed("ui_left") else 1
				selected = PatchMarker.next_open(patch_list, selected, d)
				pick_patch(selected)
			elif event.is_action_pressed("ui_accept"):
				pick_patch(selected)
		State.CARD:
			if event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
				var d := -1 if event.is_action_pressed("ui_left") else 1
				pick_patch(PatchMarker.next_open(patch_list, selected, d))
			elif event.is_action_pressed("ui_cancel"):
				_unpick()


func _on_bite(b: Dictionary) -> void:
	Announce.say(tr("A fish bites! Type the next %d words to land it.") % int(b["len"]))
	bob_dip = 3.0
	_bit_at = _clock
	Sfx.play("bite")
	angler.nod()
	# The bobber pulled under with a splash, the box lit gold a moment.
	_drops.append({"t": 0.0, "at": bob, "kind": "drops"})
	_flash_box(Palette.GOLD)
	_paint_passage()


func _on_fight_won(i: int, words: Array) -> void:
	var fish := trip.land(i, words)
	TrophyShow.note_landed(self, fish)
	Announce.say(tr("Landed a %s, %s pounds.") % [fish["name"], fish["lb"]])
	_float_fish(fish)
	# A big or rare one lands with a moment's stop (a hit-stop), the weight of it felt.
	if Settings.motion_ok() and (float(fish.get("size", 0.0)) > 0.6 or fish.get("rarity", "") != "common"):
		CatchFx.hit_stop(get_tree(), 0.09)
	# A rare fish: a little jump of joy (hooks.js, after the fish comes up).
	if fish.get("rarity", "") in ["rare", "legendary"]:
		get_tree().create_timer(0.9).timeout.connect(angler.thrill)
	_paint_passage()


func _on_snap(left: int) -> void:
	Announce.say(
		(
			tr("The line broke and the fish got away. Tying on a spare line: %d spare%s left after this.")
			% [left, "" if left == 1 else "s"]
		)
	)
	Sfx.play("snap")
	angler.recoil()
	UiBits.float_text(_ui, _theme, bob, tr("Snap! %d spare%s left") % [left, "" if left == 1 else "s"], Palette.PINK)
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
	angler.put_away()
	line_out = false
	_passage_box.visible = false
	state = State.REPORT
	_report.show_score(score)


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
	UiBits.float_text(_ui, _theme, bob, "%s, %s" % [fish["name"], Fmt.lb(float(fish["lb"]))], C_GOLD, fish["name"])


## A fish up out of the water at the bobber, high over and down into the bucket, hanging nose up from the hook
## and wriggling (a big one slower and wider), the rod hauling; then a quick cast back out (hooks.js reelIn).
func _reel_in(weight: float, col: Color) -> void:
	Sfx.play("catch")
	_drops.append({"t": 0.0, "at": bob, "kind": "drops"})
	_drops.append({"t": 0.0, "at": bob, "kind": "spark", "col": col})
	_flights.append({"t": 0.0, "dur": 0.65 + 0.35 * weight, "w": weight, "col": col, "from": bob})
	_recast = 0.0


func _catch_step(delta: float) -> void:
	for d: Dictionary in _drops:
		d["t"] += delta
	_drops = _drops.filter(func(d: Dictionary) -> bool: return d["t"] < 0.8)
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
	for f: Dictionary in _flights.duplicate():
		f["t"] += delta
		if f["t"] < f["dur"]:
			continue
		_flights.erase(f)
		Sfx.play("catchLand")
		_drops.append({"t": 0.0, "at": BUCKET_MOUTH, "kind": "spark", "col": f["col"]})
		_plop = 0.0
		if f == newest:
			angler.nod()
			# A quick cast back out, the bobber away until it lands (not once the trip is over).
			if state == State.TRIP and fight and fight.active:
				angler.flick()
				get_tree().create_timer(Angler.FLICK_RELEASE).timeout.connect(Sfx.play.bind("cast"))
				get_tree().create_timer(Angler.FLICK_RELEASE).timeout.connect(func() -> void: _recast = 0.001)
			else:
				_recast = 1.0
	if _flights.is_empty() and _recast > 0.0 and _recast < 1.0:
		_recast = minf(1.0, _recast + delta / 0.5)


## Where a fish in flight is, how big, and how it hangs: [position, scale, rotation in degrees] (CatchFx).
func _flight_pose(f: Dictionary) -> Array:
	return CatchFx.flight_pose(f, BUCKET_MOUTH)


func _draw_flights() -> void:
	for f: Dictionary in _flights:
		var pose := _flight_pose(f)
		var col: Color = f["col"]
		_line.draw_set_transform(pose[0], deg_to_rad(pose[2]), Vector2(pose[1], pose[1]))
		# A soft glow in its color, then the fish: body, tail, belly, eye (scene.ex .catch, nose to the right).
		for rc: Rect2 in [Rect2(-4, -3, 10, 6), Rect2(-6, -4, 4, 8)]:
			_line.draw_rect(rc, Color(col, 0.25))
		_line.draw_rect(Rect2(-3, -2, 8, 4), col)
		_line.draw_rect(Rect2(-5, -3, 2, 6), col)
		_line.draw_rect(Rect2(-2, 1, 6, 1), Palette.INK)
		_line.draw_rect(Rect2(3, -1, 1, 1), Palette.SHADOW)
	_line.draw_set_transform(Vector2.ZERO)
	# Drops: four bigger ones as the fish leaves the water, six small ones in the splash (style.css drop, splash).
	for d: Dictionary in _drops:
		var t: float = d["t"]
		var at: Vector2 = d["at"]
		if d["kind"] == "spark":
			CatchFx.sparkles(_line, at, t / 0.6, d["col"])
		elif d["kind"] == "drops":
			var k := minf(1.0, t / 0.5)
			var e := 1.0 - pow(1.0 - k, 2.0)
			var a := 1.0 if k < 0.6 else 1.0 - (k - 0.6) / 0.4
			for v: Vector2 in DROPS:
				_line.draw_rect(
					Rect2((at + Vector2(-1, -1) + Vector2(v.x, v.y + 12.0) * e).round(), Vector2(2, 2)), Color(LINE, a)
				)
		else:
			var k := minf(1.0, t / 0.8)
			for v: Vector2 in SPLASH:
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
func _flash_box(col: Color) -> void:
	_passage_box.flash(col)


# --- painting the trip --------------------------------------------------------------------------------


func _paint_passage() -> void:
	if fight:
		_passage_box.paint_text(slip_ms >= 0 and _now() - slip_ms < 400)
		if fight.index > 0:
			_passage_box.key.hide_key()


func _use_skill(i: int) -> void:
	var list: Array = trip.params["skills"]
	if i >= list.size() or not fight:
		return
	if fight.use_skill(list[i], _now()):
		Sfx.play("skill")
		UiBits.float_text(_ui, _theme, bob, str(list[i]["icon"]), Palette.GOOD)
		_paint_passage()
		_paint_tension()
	else:
		Sfx.play("devNo")


func _paint_tension() -> void:
	if not fight:
		return
	# The angler feels the line: tense over half, in danger over 80%; gold eyes in a streak; straining on a run.
	angler.strain = "danger" if fight.tension > 80 else ("tense" if fight.tension > 50 else "")
	angler.rush = fight.rush
	angler.running = fight.running(_now())
	var hot := fight.tension >= 70
	_passage_box.paint_line(trip, hot)
	# The music builds with a fish on, a heartbeat when the line is tight, open hats in a streak.
	Music.set_mood(0 if fight.fight.is_empty() else (2 if hot else 1))
	Music.set_rush(fight.rush)
	if slip_ms >= 0 and _now() - slip_ms >= 400:
		slip_ms = -1
		_paint_passage()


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
	angler.get_up()
	angler.walk_to(Angler.HOME_X)
	_show_patches()


## Off the report: back to this spot's water, or on to the bag ("bag") or the map ("fish").
func _close_report(then := "") -> void:
	Sfx.play("click")
	_report.visible = false
	fight = null
	trip = null
	angler.get_up()
	angler.walk_to(Angler.HOME_X)
	_show_patches()
	Days.spend()
	if TrophyShow.after_report(self):
		return
	if then == "bag":
		Ink.through(open_page.bind("bag"))
	elif then == "fish":
		Ink.through(open_map)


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
	Screen.attach(layer)

	_go_fish = Button.new()
	_go_fish.text = tr("Choose location")
	_go_fish.theme_type_variation = "MainButton"
	_go_fish.visible = false
	_go_fish.focus_mode = Control.FOCUS_NONE
	_go_fish.pressed.connect(open_map)
	_ui.add_child(_go_fish)
	_go_fish.size = _go_fish.get_combined_minimum_size()
	# The bottom row (the Moonpager, the hint, Choose location) on one line: buttons 4 px off the bottom, the hint
	# centered on them.
	_go_fish.position = Vector2(316 - _go_fish.size.x, BOTTOM_ROW - _go_fish.size.y)

	_hint = Control.new()
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_hint)

	_card = PatchCard.new()
	_card.cast.connect(_cast)
	_ui.add_child(_card)

	_passage_box = PassageBox.new()
	_passage_box.clock = _now
	_passage_box.skill_used.connect(_use_skill)
	_ui.add_child(_passage_box)

	_brief = TripBrief.new()
	_ui.add_child(_brief)

	_report = Report.new()
	_report.closed.connect(_close_report)
	_ui.add_child(_report)

	_tuning = Tuning.new()
	_tuning.visible = false
	_tuning.closed.connect(
		func() -> void:
			_tuning.visible = false
			_show_patches()
	)
	_ui.add_child(_tuning)

	_menu = Menu.new()
	add_child(_menu)
	_menu.build(_theme)
	_menu.leave_trip.connect(_leave_trip)
	_menu.tune.connect(open_tuning)
