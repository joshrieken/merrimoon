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
const NAMES := {
	"the-ark": "The Ark",
	"pier-lights": "Pier Lights",
	"moonwater": "Moonwater",
	"far-shore": "Far Shore",
	"lantern-waltz": "Lantern Waltz",
	"moonrise": "Moonrise",
	"silver-tide": "Silver Tide"
}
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
## The song's own level (its fade in or out), the duck under sounds, and whether the game has started the music
## (Settings.music_on can still keep it off).
var _level_db := -40.0
var _duck := 1.0
var _duck_at := -1.0
var _fading := false
var _wanted := false
var _now_id := "the-ark"
var _t := 0.0
## While the time of day turns (DayNight's time-lapse), a tape on fast forward (owner, 2026-12-08: rather than the
## song sped up): the song dips to a whisper under audio/sfx/tapeWind.ogg (tools/port/tape_sound.py), which fades in
## and out over TAPE_FADE, a click as the tape stops.
const TAPE_FADE := 0.35
var _tape := AudioStreamPlayer.new()
var _tape_k := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_player = AudioStreamPlayer.new()
	_player.bus = "Music"
	_player.finished.connect(_rest_then_next)
	add_child(_player)
	for l: String in LAYERS:
		var p := AudioStreamPlayer.new()
		p.bus = "Music"
		add_child(p)
		_layers[l] = p
	var tape: AudioStreamOggVorbis = load("res://audio/sfx/tapeWind.ogg")
	tape.loop = true
	_tape.stream = tape
	_tape.bus = "Sfx"
	_tape.volume_db = -80.0
	add_child(_tape)
	_rest = Timer.new()
	_rest.one_shot = true
	_rest.timeout.connect(_next)
	add_child(_rest)


## What the trip adds: 0 nothing, 1 a fish on, 2 the line tight too.
func set_mood(n: int) -> void:
	_mood = n


func set_rush(on: bool) -> void:
	_rush = on


## A sound played: the music dips a little and comes back (hooks.js Music.duck), not while it fades.
func duck() -> void:
	if _player.playing and not _fading:
		_duck_at = _t


## The name of the song playing (or the one that will).
func song_name() -> String:
	return NAMES.get(_now_id, "")


## The menu's Next song: the one playing fades out quickly and the next comes in.
func next() -> void:
	if not Settings.music_on or not _wanted:
		return
	_rest.stop()
	_fading = true
	var tw := create_tween()
	tw.tween_property(self, "_level_db", -40.0, 0.3)
	tw.tween_callback(func() -> void: _next(0.3))


## Silence and back to the start (Start over): the theme plays first again.
func restart() -> void:
	_rest.stop()
	_player.stop()
	for l: String in LAYERS:
		_layers[l].stop()
	_wanted = false
	_played = false
	_order.clear()
	_mood = 0
	_rush = false


## The menu's music switch.
func set_on(on: bool) -> void:
	Settings.set_music_on(on)
	if on:
		if _wanted:
			_rest.stop()
			_next()
	else:
		_rest.stop()
		_player.stop()
		for l: String in LAYERS:
			_layers[l].stop()


func _process(delta: float) -> void:
	_t += delta
	# Down to 0.6 at once, back up after 0.45 s over about a second.
	var target := 1.0
	if _duck_at >= 0.0 and _t - _duck_at < 0.45:
		target = 0.6
	_duck = lerpf(_duck, target, 1.0 - exp(-delta / (0.03 if target < 1.0 else 0.5)))
	# The tape whenever the lake's time-lapse runs (a turn of the light alone, morning to evening, too); its own
	# clock is real time, whatever the lapse.
	var real := delta / Engine.time_scale
	var was := _tape_k
	_tape_k = move_toward(_tape_k, 1.0 if DayNight.lapsing else 0.0, real / TAPE_FADE)
	if _tape_k > 0.0 and not _tape.playing:
		_tape.play()
	elif _tape_k == 0.0 and _tape.playing:
		_tape.stop()
	if was == 1.0 and _tape_k < 1.0:
		Sfx.play("click")
	_tape.volume_db = linear_to_db(maxf(_tape_k * 0.55, 0.0001))
	_player.volume_db = _level_db + linear_to_db(_duck * (1.0 - 0.85 * _tape_k))
	var want := {"m1": _mood >= 1, "m2": _mood >= 2, "rush": _rush}
	for l: String in LAYERS:
		_layer_k[l] = move_toward(_layer_k[l], 1.0 if want[l] else 0.0, delta / LAYER_FADE)
		var p: AudioStreamPlayer = _layers[l]
		p.pitch_scale = _player.pitch_scale
		if p.playing:
			p.volume_db = _player.volume_db + linear_to_db(maxf(_layer_k[l], 0.0001))


## Whether a song is playing (not resting between songs, not stopped).
func playing() -> bool:
	return _player.playing


## The next song and its layers loading in the background while this one plays, so a change of song never
## stalls a frame (a song and its stems take ~30 ms to load, more on a phone).
func _fetch_next() -> void:
	if _order.is_empty():
		return
	var path := "res://audio/music/%s.ogg" % _order[0]
	for p: String in [path] + LAYERS.map(func(l: String) -> String: return _stem(path, l)):
		if (
			ResourceLoader.exists(p)
			and ResourceLoader.load_threaded_get_status(p) == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE
		):
			ResourceLoader.load_threaded_request(p)


## A stream: the background load's if one was asked for, else loaded now.
func _take(path: String) -> AudioStream:
	if ResourceLoader.load_threaded_get_status(path) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		return ResourceLoader.load_threaded_get(path)
	return load(path)


func _stem(path: String, layer: String) -> String:
	return path.replace("res://audio/music/", "res://audio/music/stems/").replace(".ogg", "_%s.ogg" % layer)


## Starts the music (once; later calls do nothing while it plays or rests).
## Held off for a moment the game asks (the arrival's landing: not until the shuttle is up in the air again);
## `release()` lets whatever asked meanwhile start.
var hold := false


func release() -> void:
	hold = false
	if _wanted:
		begin()


func begin() -> void:
	_wanted = true
	if hold:
		return
	if not _loaded:
		_await_loaded()
		return
	if not Settings.music_on or _player.playing or not _rest.is_stopped():
		return
	_next()


## Not until the game's fully loaded (owner, 2026-12-08): its first frame drawn and then twenty frames in a
## row running smooth (the first draws compile shaders and stutter; a window going fullscreen), at most 4 s, and a
## breath after; then whatever asked starts.
var _loaded := false
var _loading := false


func _await_loaded() -> void:
	if _loading:
		return
	_loading = true
	await RenderingServer.frame_post_draw
	var smooth := 0
	var since := Time.get_ticks_msec()
	var last := since
	while smooth < 20 and Time.get_ticks_msec() - since < 4000:
		await get_tree().process_frame
		var now := Time.get_ticks_msec()
		smooth = smooth + 1 if now - last < 34 else 0
		last = now
	await get_tree().create_timer(0.4, true, false, true).timeout
	_loaded = true
	if _wanted:
		begin()


func _next(fade := FADE_IN) -> void:
	if _order.is_empty():
		_order = ROTATION.duplicate()
		_order.shuffle()
		if not _played:
			_order.erase("the-ark")
			_order.push_front("the-ark")
	_played = true
	_now_id = _order.pop_front()
	var path := "res://audio/music/%s.ogg" % _now_id
	if not ResourceLoader.exists(path):
		return
	_player.stream = _take(path)
	_level_db = -40.0
	# Its layers start with it, silent until a trip wants them.
	for l: String in LAYERS:
		var p: AudioStreamPlayer = _layers[l]
		var stem := _stem(path, l)
		p.stop()
		p.stream = _take(stem) if ResourceLoader.exists(stem) else null
		p.volume_db = -80.0
		if p.stream != null:
			p.play()
	_player.play()
	_fetch_next()
	# The fade in rises slowly at first, as ears hear loudness on a log scale.
	_fading = true
	var tw := create_tween()
	tw.tween_property(self, "_level_db", 0.0, fade).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_EXPO)
	tw.tween_callback(func() -> void: _fading = false)


func _rest_then_next() -> void:
	for l: String in LAYERS:
		_layers[l].stop()
	_rest.start(randf_range(REST.x, REST.y))
