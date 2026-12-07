extends Node
## The night around the lake: audio/ambience/night_*.ogg, recorded from the web prototype's synthesized ambience
## (hooks.js Ambient; tools/port/ambience.js) as placeholders: a breeze and the pines rustling in gusts, the still
## water, crickets either side, now and then a frog, an owl, a loon, a night bird. Calm places (home and
## Stillglass Lake, Lantern Shallows, the Glass Deep, the Koi Garden) are stiller, and going to one settles into
## it over a few seconds. Full between songs and with the music off, under half under a song. Plays on the
## "Ambience" bus (its own slider, "Around the lake"), on through the pause menu.

## The calm places, by spot id (hooks.js Ambient CALM; home is Stillglass Lake, spot 0).
const CALM := [0, 1, 8, 10]
const FULL := 1.0
const UNDER := 0.5

var _calm: AudioStreamPlayer
var _open: AudioStreamPlayer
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
	_calm = _player("calm")
	_open = _player("open")


func _player(name: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	var path := "res://audio/ambience/night_%s.ogg" % name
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
	var g := _level * _under
	_calm.volume_db = linear_to_db(maxf(g * _mix, 0.00001))
	_open.volume_db = linear_to_db(maxf(g * (1.0 - _mix), 0.00001))
