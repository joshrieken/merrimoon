class_name WeatherView
extends Node2D
## The weather drawn over the lake (Weather): in front of the scene and the angler, under the UI; but each part that
## belongs inside the scene sits in its layer (owner, 2026-12-08): the cloud deck in the sky with the clouds (behind
## the hills), the fog banks over the water and far shore (behind the reeds, pier, bucket and angler), the rain's
## rings on the water's surface (under the pier).
## - Rain: thin streaks slanting down, small rings where they land on the water, the sky dimmed toward gray.
## - Storm: heavier and more slanted, the sky darker, now and then lightning: the sky lit pale for a moment, once or
##   twice (never a hard strobe), thunder a second or three later.
## - Fog: banks of mist (ordered dither, no soft blur) drifting slowly over the water and the far shore, the far
##   hills hazed.
## - Snow: flakes drifting down and sideways, a pale hush over everything.
## By day the colors are the day's. With reduced motion nothing falls or drifts: the veil and the fog only.

const RAIN := 110
const STORM := 190
const SNOW := 80

var _drops: Array = []
var _rings: Array = []
var _flakes: Array = []
var _t := 0.0
var _flash := -1.0
var _thunder_in := -1.0
var _next_bolt := 6.0
## Drops splashing up off the pier's deck in the rain: [x, age].
var _splashes: Array = []
## How much snow has settled on the pier (0..1): building while it snows, melting after.
var _settled := 0.0
## The pier's deck top (art/stillglass pier: x 0 to 93 at row 113), its mooring post's cap and the lantern's roof.
const DECK := Rect2(0, 113, 94, 1)
const LANTERN := Vector2(91, 100)

## The fog banks and the cloud deck: rectangles over the screen drawn by shaders/fog.gdshader (the deck high in
## the sky, wide billows, more solid).
var _fog := ColorRect.new()
var _deck := ColorRect.new()
var _deck_x := 0.0
var _water := Node2D.new()


func _ready() -> void:
	for r: ColorRect in [_deck, _fog]:
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/fog.gdshader")
		r.material = m
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Into the lake's layers (Main.LAYERS), deferred: the lake is still being built when this is added.
	_water.draw.connect(_draw_rings)
	_place.call_deferred()
	var dm := _deck.material as ShaderMaterial
	dm.set_shader_parameter("band_y", 14.0)
	dm.set_shader_parameter("band_h", 30.0)
	dm.set_shader_parameter("billow", Vector2(70.0, 12.0))
	dm.set_shader_parameter("solid", 0.82)
	for i in STORM:
		_drops.append(_new_drop(true))
	for i in SNOW:
		_flakes.append(Vector3(randf() * 360.0 - 20.0, randf() * 200.0 - 20.0, randf()))


## The fog showing: the weather's, or Mistfall Creek's own mist, always some there (its name; WORLDS.md).
func _fog_amount() -> float:
	var main := get_parent()
	var here := int(main.get("spot")["id"]) if main and main.get("spot") is Dictionary else -1
	return maxf(Weather.amount("fog"), 0.5 if here == 2 else 0.0)


func _place() -> void:
	var main := get_parent()
	var layer: Dictionary = main.get("_layer")
	for put: Array in [[_deck, "clouds"], [_water, "ripples"], [_fog, "lantern_glow"]]:
		main.add_child(put[0])
		main.move_child(put[0], (layer[put[1]] as Node).get_index() + 1)


func _new_drop(anywhere := false) -> Dictionary:
	var r := Screen.rect()
	return {
		"p":
		Vector2(
			r.position.x + randf() * (r.size.x + 40.0) - 20.0,
			(randf() * r.size.y if anywhere else 0.0) + r.position.y - 10.0
		),
		# Where it ends: on the water (a ring) below the horizon, or anywhere above (behind the hills, unseen).
		"end": randf_range(104.0, r.end.y) if randf() < 0.6 else randf_range(r.position.y, 100.0),
		"v": randf_range(0.85, 1.15)
	}


func _process(delta: float) -> void:
	_t += delta
	var r := Screen.rect()
	var moving := Settings.motion_ok()
	var wet := Weather.amount("rain") + Weather.amount("storm")
	var storm := Weather.amount("storm")
	if moving and wet > 0.0:
		var fall := 170.0 + 60.0 * storm
		var slant := 28.0 + 40.0 * storm
		for d: Dictionary in _drops:
			var p: Vector2 = d["p"]
			p += Vector2(slant, fall) * float(d["v"]) * delta
			if p.y >= float(d["end"]):
				if float(d["end"]) > 103.0 and randf() < 0.7:
					_rings.append([p, 0.0])
				d.merge(_new_drop(), true)
			else:
				d["p"] = p
	for ring: Array in _rings:
		ring[1] += delta
	_rings = _rings.filter(func(ring: Array) -> bool: return ring[1] < 0.5)
	if moving and Weather.amount("snow") > 0.0:
		for i in _flakes.size():
			var f: Vector3 = _flakes[i]
			f.y += (10.0 + 8.0 * f.z) * delta
			f.x += (sin(_t * 0.8 + f.z * 9.0) * 6.0 + 3.0) * delta
			if f.y > r.end.y:
				f = Vector3(r.position.x + randf() * (r.size.x + 20.0) - 10.0, r.position.y - 4.0, randf())
			_flakes[i] = f
	# Splashes on the deck in the rain, more in a storm.
	if moving and wet > 0.05:
		for i in int(randf() < wet * 0.3) + int(randf() < storm * 0.4):
			_splashes.append([randf() * DECK.size.x, 0.0])
	for sp: Array in _splashes:
		sp[1] += delta
	_splashes = _splashes.filter(func(sp: Array) -> bool: return sp[1] < 0.25)
	# Snow settles on the pier over about a minute and melts over about forty seconds.
	var snowing := Weather.amount("snow")
	_settled = move_toward(_settled, snowing, delta / (60.0 if snowing > _settled else 40.0))
	# Lightning in a storm, every 8 to 20 seconds once it's fully in.
	if storm >= 0.9:
		_next_bolt -= delta
		if _next_bolt <= 0.0:
			_next_bolt = randf_range(8.0, 20.0)
			_flash = 0.0
			_thunder_in = randf_range(1.0, 3.0)
	if _flash >= 0.0:
		_flash += delta
		if _flash > 0.6:
			_flash = -1.0
	if _thunder_in >= 0.0:
		_thunder_in -= delta
		if _thunder_in < 0.0:
			Sfx.play("thunder%d" % randi_range(1, 3))
	# The cloud deck: as cloudy as the weather (Weather.overcast), darker for a storm, gray by day.
	var cover := Weather.overcast()
	_deck.visible = cover > 0.0
	if _deck.visible:
		_deck.position = r.position
		_deck.size = r.size
		var dm := _deck.material as ShaderMaterial
		dm.set_shader_parameter("amount", cover * 1.4)
		# Moved on by its speed each frame, so a change of weather never makes it jump ahead (owner, 2026-12-09:
		# not too fast in heavy rain): about 2.5 px a second, 3 in a storm.
		if moving:
			_deck_x += delta * (2.5 + 0.5 * Weather.amount("storm"))
		dm.set_shader_parameter("drift", _deck_x)
		var night_c := Palette.CLOUD_DECK.lerp(Palette.STORM_DECK, Weather.amount("storm"))
		var day_c := Palette.CLOUD_DECK_DAY.lerp(Palette.STORM_DECK_DAY, Weather.amount("storm"))
		dm.set_shader_parameter("tint", night_c.lerp(day_c, DayNight.k))
	var fog := _fog_amount()
	_fog.visible = fog > 0.0
	if _fog.visible:
		_fog.position = r.position
		_fog.size = r.size
		var fm := _fog.material as ShaderMaterial
		fm.set_shader_parameter("amount", fog)
		fm.set_shader_parameter("drift", _t * 3.0 if moving else 0.0)
		fm.set_shader_parameter("tint", Palette.FOG.lerp(Palette.FOG_DAY, DayNight.k))
	queue_redraw()
	_water.queue_redraw()


func _draw() -> void:
	var r := Screen.rect()
	var day := DayNight.k
	var wet := Weather.amount("rain") + Weather.amount("storm")
	var storm := Weather.amount("storm")
	var fog := _fog_amount()
	var snow := Weather.amount("snow")
	# The sky dimmed: gray-blue by day, deeper by night; a pale hush for snow.
	var veil := Palette.RAIN_VEIL.lerp(Palette.RAIN_VEIL_DAY, day)
	var a := 0.22 * Weather.amount("rain") + 0.4 * storm
	if a > 0.0:
		draw_rect(r, Color(veil, a))
	if snow > 0.0:
		draw_rect(r, Color(Palette.SNOW_VEIL.lerp(Palette.WHITE, day), 0.12 * snow))
	if fog > 0.0:
		# A general haze, the banks themselves drawn by the fog shader (_fog).
		draw_rect(r, Color(Palette.FOG.lerp(Palette.FOG_DAY, day), 0.16 * fog))
	if wet > 0.0:
		var col := Palette.RAIN_STREAK.lerp(Palette.WHITE, day)
		# More drops as it comes in, fewer as it goes (not all of them fading at once).
		var n := int((RAIN + (STORM - RAIN) * storm) * minf(1.0, wet * 1.2))
		var len := 4.0 + 2.0 * storm
		var dir := Vector2(28.0 + 40.0 * storm, 170.0 + 60.0 * storm).normalized()
		for i in mini(n, _drops.size()):
			var p: Vector2 = _drops[i]["p"]
			draw_line(p, p - dir * len, Color(col, 0.35), 1.0)
	if snow > 0.0:
		var flake := Palette.WHITE
		for i in int(_flakes.size() * snow):
			var f: Vector3 = _flakes[i]
			var s := 2.0 if f.z > 0.85 else 1.0
			draw_rect(Rect2(Vector2(f.x, f.y), Vector2(s, s)), Color(flake, 0.8))
	# The lantern's light spread wider by fog and rain, in three soft steps.
	var spread := 0.6 * fog + 0.4 * wet
	if spread > 0.0:
		for ring: Array in [[11.0, 0.05], [8.0, 0.07], [5.0, 0.09]]:
			draw_circle(LANTERN, ring[0], Color(Palette.GOLD, ring[1] * spread))
	for sp: Array in _splashes:
		var k: float = sp[1] / 0.25
		var x: float = sp[0]
		draw_rect(
			Rect2(x - 1.0 - k * 2.0, DECK.position.y - 1.0 - k * 2.0, 1, 1), Color(Palette.WHITE, 0.5 * (1.0 - k))
		)
		draw_rect(
			Rect2(x + 1.0 + k * 2.0, DECK.position.y - 1.0 - k * 2.0, 1, 1), Color(Palette.WHITE, 0.5 * (1.0 - k))
		)
	if _settled > 0.0:
		_draw_settled()
	if _flash >= 0.0:
		# Twice, softly: a bright moment, a gap, a smaller one.
		var fa := 0.0
		if _flash < 0.08:
			fa = 0.28
		elif _flash > 0.18 and _flash < 0.26:
			fa = 0.16
		if fa > 0.0:
			draw_rect(r, Color(Palette.WHITE, fa * storm))


## The rain's rings where drops land on the water, drawn at the water's surface (`_water`, under the pier).
func _draw_rings() -> void:
	var wet := Weather.amount("rain") + Weather.amount("storm")
	var col := Palette.RAIN_STREAK.lerp(Palette.WHITE, DayNight.k)
	for ring: Array in _rings:
		var k: float = ring[1] / 0.5
		var w := 1.0 + 3.0 * k
		_water.draw_rect(Rect2(ring[0] - Vector2(w, 0), Vector2(w * 2.0, 1)), Color(col, 0.35 * (1.0 - k) * wet))


## Snow lying on the pier: along the deck's top, thicker as it builds (a dotted line first, then solid, then a
## second row in places), on the mooring post's cap and the lantern's roof.
func _draw_settled() -> void:
	var col := Color(Palette.SNOW_VEIL.lerp(Palette.WHITE, 0.6), 0.85)
	var y := DECK.position.y
	# (Not where the angler stands: their feet are in it.)
	var angler: Node2D = get_parent().get("angler")
	var feet := angler.position.x + 62.0 if angler else -100.0
	for x in int(DECK.size.x):
		if x >= feet and x < feet + 14.0:
			continue
		# Uneven: drifts here and there, thin between.
		var drift := 0.5 + 0.5 * sin(x * 0.37) * sin(x * 0.11 + 1.3)
		var b := fposmod(x * 7.0, 5.0) / 5.0
		if _settled > b * (1.2 - drift):
			draw_rect(Rect2(x, y - 1, 1, 1), col)
		if _settled > 0.75 and drift > 0.75 and b < 0.6:
			draw_rect(Rect2(x, y - 2, 1, 1), col)
	if _settled > 0.3:
		draw_rect(Rect2(5, 106, 7, 1), col)
		draw_rect(Rect2(88, 95, 7, 1), col)
