extends Node
## The music: audio/music/*.ogg, recorded from the web prototype's synthesized songs (hooks.js Music) as
## placeholders until the new recorded pieces (docs/PORT.md). As the prototype plays them: the theme (The Ark)
## first, then a shuffle of the rest, each about three minutes ending in its own fade, with 35-70 s of quiet
## between songs. The trial songs (`audio/music/trial/`) are not in the rotation. Plays on the "Music" bus, and
## on through the pause menu.
##
## A trip builds the music (hooks.js Sfx.mood, Sfx.rush): each song has its trip layers as stems in step with it
## (`audio/music/stems/<song>_<layer>.ogg`, tools/port/stems.js): a fish on brings in a pulsing bass and a shaker
## (mood 1), the line getting tight adds a kick on every beat, a heartbeat (mood 2), and a streak adds open hats
## on the off-beats (rush). Each comes and goes in a moment, with the song (none while it rests).

const ROTATION := ["the-ark", "pier-lights", "moonwater", "far-shore", "lantern-waltz", "moonrise", "silver-tide"]
const REST := Vector2(35.0, 70.0)
const FADE_IN := 2.0
const LAYERS := ["m1", "m2", "rush"]
## How quickly a layer comes in or goes (seconds).
const LAYER_FADE := 0.3

var _player: AudioStreamPlayer
var _order: Array = []
var _played := false
var _rest: Timer
var _layers := {}
var _layer_k := {"m1": 0.0, "m2": 0.0, "rush": 0.0}
var _mood := 0
var _rush := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_player = AudioStreamPlayer.new()
	_player.bus = "Music"
	_player.finished.connect(_rest_then_next)
	add_child(_player)
	for l in LAYERS:
		var p := AudioStreamPlayer.new()
		p.bus = "Music"
		add_child(p)
		_layers[l] = p
	_rest = Timer.new()
	_rest.one_shot = true
	_rest.timeout.connect(_next)
	add_child(_rest)


## What the trip adds: 0 nothing, 1 a fish on, 2 the line tight too.
func set_mood(n: int) -> void:
	_mood = n


func set_rush(on: bool) -> void:
	_rush = on


func _process(delta: float) -> void:
	var want := {"m1": _mood >= 1, "m2": _mood >= 2, "rush": _rush}
	for l in LAYERS:
		_layer_k[l] = move_toward(_layer_k[l], 1.0 if want[l] else 0.0, delta / LAYER_FADE)
		var p: AudioStreamPlayer = _layers[l]
		if p.playing:
			p.volume_db = _player.volume_db + linear_to_db(maxf(_layer_k[l], 0.0001))


## Whether a song is playing (not resting between songs, not stopped).
func playing() -> bool:
	return _player.playing


## Starts the music (once; later calls do nothing while it plays or rests).
func begin() -> void:
	if _player.playing or not _rest.is_stopped():
		return
	_next()


func _next() -> void:
	if _order.is_empty():
		_order = ROTATION.duplicate()
		_order.shuffle()
		if not _played:
			_order.erase("the-ark")
			_order.push_front("the-ark")
	_played = true
	var path := "res://audio/music/%s.ogg" % _order.pop_front()
	if not ResourceLoader.exists(path):
		return
	_player.stream = load(path)
	_player.volume_db = -40.0
	# Its layers start with it, silent until a trip wants them.
	for l in LAYERS:
		var p: AudioStreamPlayer = _layers[l]
		var stem := path.replace("res://audio/music/", "res://audio/music/stems/").replace(".ogg", "_%s.ogg" % l)
		p.stop()
		p.stream = load(stem) if ResourceLoader.exists(stem) else null
		p.volume_db = -80.0
		if p.stream != null:
			p.play()
	_player.play()
	# The fade in rises slowly at first, as ears hear loudness on a log scale.
	create_tween().tween_property(_player, "volume_db", 0.0, FADE_IN).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_EXPO)


func _rest_then_next() -> void:
	for l in LAYERS:
		_layers[l].stop()
	_rest.start(randf_range(REST.x, REST.y))
