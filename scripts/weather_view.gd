class_name WeatherView
extends Node2D
## The weather drawn over the lake (Weather): in front of the scene and the angler, under the UI.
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

## The fog banks and the cloud deck: rectangles over the screen drawn by shaders/fog.gdshader (the deck high in
## the sky, wide billows, more solid).
var _fog := ColorRect.new()
var _deck := ColorRect.new()


func _ready() -> void:
	for r: ColorRect in [_deck, _fog]:
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/fog.gdshader")
		r.material = m
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(r)
	var dm := _deck.material as ShaderMaterial
	dm.set_shader_parameter("band_y", 14.0)
	dm.set_shader_parameter("band_h", 30.0)
	dm.set_shader_parameter("billow", Vector2(70.0, 12.0))
	dm.set_shader_parameter("solid", 0.82)
	for i in STORM:
		_drops.append(_new_drop(true))
	for i in SNOW:
		_flakes.append(Vector3(randf() * 360.0 - 20.0, randf() * 200.0 - 20.0, randf()))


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
		dm.set_shader_parameter("drift", _t * (5.0 + 10.0 * Weather.amount("storm")) if moving else 0.0)
		var night_c := Palette.CLOUD_DECK.lerp(Palette.STORM_DECK, Weather.amount("storm"))
		var day_c := Palette.CLOUD_DECK_DAY.lerp(Palette.STORM_DECK_DAY, Weather.amount("storm"))
		dm.set_shader_parameter("tint", night_c.lerp(day_c, DayNight.k))
	var fog := Weather.amount("fog")
	_fog.visible = fog > 0.0
	if _fog.visible:
		_fog.position = r.position
		_fog.size = r.size
		var fm := _fog.material as ShaderMaterial
		fm.set_shader_parameter("amount", fog)
		fm.set_shader_parameter("drift", _t * 3.0 if moving else 0.0)
		fm.set_shader_parameter("tint", Palette.FOG.lerp(Palette.FOG_DAY, DayNight.k))
	queue_redraw()


func _draw() -> void:
	var r := Screen.rect()
	var day := DayNight.k
	var wet := Weather.amount("rain") + Weather.amount("storm")
	var storm := Weather.amount("storm")
	var fog := Weather.amount("fog")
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
		for ring: Array in _rings:
			var k: float = ring[1] / 0.5
			var w := 1.0 + 3.0 * k
			draw_rect(Rect2(ring[0] - Vector2(w, 0), Vector2(w * 2.0, 1)), Color(col, 0.35 * (1.0 - k) * wet))
	if snow > 0.0:
		var flake := Palette.WHITE
		for i in int(_flakes.size() * snow):
			var f: Vector3 = _flakes[i]
			var s := 2.0 if f.z > 0.85 else 1.0
			draw_rect(Rect2(Vector2(f.x, f.y), Vector2(s, s)), Color(flake, 0.8))
	if _flash >= 0.0:
		# Twice, softly: a bright moment, a gap, a smaller one.
		var fa := 0.0
		if _flash < 0.08:
			fa = 0.28
		elif _flash > 0.18 and _flash < 0.26:
			fa = 0.16
		if fa > 0.0:
			draw_rect(r, Color(Palette.WHITE, fa * storm))
