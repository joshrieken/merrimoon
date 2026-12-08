extends Node
## The night around the lake: audio/ambience/night_*.ogg, recorded from the web prototype's synthesized ambience
## (hooks.js Ambient; tools/port/ambience.js) as placeholders: a breeze and the pines rustling in gusts, the still
## water, crickets either side, now and then a frog, an owl, a loon, a night bird. By day (DayNight),
## day_*.ogg: birds instead (songbirds, a dove, a duck, a glassy-voiced bird). While the time turns it hushes,
## as if time were sped up past it, and comes back as the other. Calm places (home and
## Stillglass Lake, Lantern Shallows, the Glass Deep, the Koi Garden) are stiller, and going to one settles into
## it over a few seconds. Full between songs and with the music off, under half under a song. Plays on the
## "Ambience" bus (its own slider, "Around the lake"), on through the pause menu.

## The calm places, by spot id (hooks.js Ambient CALM; home is Stillglass Lake, spot 0).
const CALM := [0, 1, 8, 10]
const FULL := 1.0
const UNDER := 0.5

var _calm: AudioStreamPlayer
var _open: AudioStreamPlayer
var _calm_day: AudioStreamPlayer
var _open_day: AudioStreamPlayer
## The weather's loops (Weather): rain, a storm's rain and wind, snow's hush. The lake's own sounds go quieter
## under rain and a storm, and hushed under snow.
var _weather := {}
## Day's loops (1) or night's (0), switched while hushed; the hush itself (0 while the time turns).
var _day := 0.0
var _hush := 1.0
var _hush_to := 1.0
## How calm the place sounds (1 calm, 0 open), easing toward the spot's.
var _mix := 1.0
var _mix_to := 1.0
## The overall level (the opening keeps it down in space), easing toward `_level_to` with its own time constant.
var _level := 0.0
var _level_to := 0.0
var _level_tau := 0.4
var _level_wait := 0.0
## Under a song or not, eased (down over about 4 s, up over about 5).
var _under := 1.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_calm = _player("night_calm")
	_open = _player("night_open")
	_calm_day = _player("day_calm")
	_open_day = _player("day_open")
	for w: String in ["rain", "storm", "snow"]:
		_weather[w] = _player(w)
	_day = 1.0 if DayNight.day else 0.0
	DayNight.turning.connect(func(_d: bool) -> void: _hush_to = 0.0)
	DayNight.turned.connect(
		func(d: bool) -> void:
			_day = 1.0 if d else 0.0
			_hush_to = 1.0
	)


func _player(name: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	var path := "res://audio/ambience/%s.ogg" % name
	if ResourceLoader.exists(path):
		var s: AudioStreamOggVorbis = load(path)
		s.loop = true
		p.stream = s
	p.bus = "Ambience"
	p.volume_db = -80.0
	add_child(p)
	return p


## Starts it (once), at `level` reached over about `secs`.
func begin(level := FULL, secs := 1.2) -> void:
	if not _calm.playing and _calm.stream != null:
		# The open place's loop starts partway through, so the two never line up.
		_calm.play()
		_open.play(randf() * 60.0)
		_calm_day.play(randf() * 60.0)
		_open_day.play(randf() * 60.0)
		for p: AudioStreamPlayer in _weather.values():
			p.play(randf() * 20.0)
	to(level, secs)


## Toward a level (FULL, or 0 for silence) over about `secs`, starting `delay` seconds from now.
func to(level: float, secs := 3.0, delay := 0.0) -> void:
	_level_to = level
	_level_tau = maxf(0.05, secs / 3.0)
	_level_wait = delay


func set_spot(id: int) -> void:
	_mix_to = 1.0 if id in CALM else 0.0


func _process(delta: float) -> void:
	if _level_wait > 0.0:
		_level_wait -= delta
	else:
		_level = lerpf(_level, _level_to, 1.0 - exp(-delta / _level_tau))
	_mix = lerpf(_mix, _mix_to, 1.0 - exp(-delta / 2.0))
	var song: bool = Music.playing()
	_under = lerpf(_under, UNDER if song else FULL, 1.0 - exp(-delta / (1.33 if song else 1.67)))
	_hush = lerpf(_hush, _hush_to, 1.0 - exp(-delta / (0.25 if _hush_to < _hush else 1.2)))
	var g := _level * _under * _hush
	for w: String in _weather:
		var p: AudioStreamPlayer = _weather[w]
		# (Rain and a storm well under the lake's own sounds: owner, 2026-12-08, the rain was too loud.)
		var loud: float = {"rain": 0.3, "storm": 0.45, "snow": 0.2}[w]
		p.volume_db = linear_to_db(maxf(_level * _under * Weather.amount(w) * loud, 0.00001))
	g *= 1.0 - 0.5 * (Weather.amount("rain") + Weather.amount("storm")) - 0.6 * Weather.amount("snow")
	var night := 1.0 - _day
	_calm.volume_db = linear_to_db(maxf(g * _mix * night, 0.00001))
	_open.volume_db = linear_to_db(maxf(g * (1.0 - _mix) * night, 0.00001))
	_calm_day.volume_db = linear_to_db(maxf(g * _mix * _day, 0.00001))
	_open_day.volume_db = linear_to_db(maxf(g * (1.0 - _mix) * _day, 0.00001))
