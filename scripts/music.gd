extends Node
## The music: audio/music/*.ogg, recorded from the web prototype's synthesized songs (hooks.js Music) as
## placeholders until the new recorded pieces (docs/PORT.md). As the prototype plays them: the theme (The Ark)
## first, then a shuffle of the rest, each about three minutes ending in its own fade, with 35-70 s of quiet
## between songs. The trial songs (`audio/music/trial/`) are not in the rotation. Plays on the "Music" bus, and
## on through the pause menu.

const ROTATION := ["the-ark", "pier-lights", "moonwater", "far-shore", "lantern-waltz", "moonrise", "silver-tide"]
const REST := Vector2(35.0, 70.0)
const FADE_IN := 2.0

var _player: AudioStreamPlayer
var _order: Array = []
var _played := false
var _rest: Timer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_player = AudioStreamPlayer.new()
	_player.bus = "Music"
	_player.finished.connect(_rest_then_next)
	add_child(_player)
	_rest = Timer.new()
	_rest.one_shot = true
	_rest.timeout.connect(_next)
	add_child(_rest)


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
	_player.play()
	# The fade in rises slowly at first, as ears hear loudness on a log scale.
	create_tween().tween_property(_player, "volume_db", 0.0, FADE_IN).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_EXPO)


func _rest_then_next() -> void:
	_rest.start(randf_range(REST.x, REST.y))
