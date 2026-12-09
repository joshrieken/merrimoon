extends Node
## The game's sounds: audio/sfx/<name>.ogg, recorded from the web prototype's synthesized sounds (hooks.js Sfx) as
## placeholders until the new recordings (docs/PORT.md). An autoload: `Sfx.play("bite")`, `Sfx.play("rare", 0.25)`.
## Sounds that repeat a lot vary their pitch a little each time, as the prototype's did.

const VARY := ["blip", "miss", "coin", "coinTick", "reelClick", "catch", "bite", "skill", "click"]
const VOICES := 10

var _streams := {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0


func _ready() -> void:
	# The menu's own clicks play while the game is paused.
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		p.bus = "Sfx"
		add_child(p)
		_players.append(p)


## Plays a sound now, or after `delay` seconds.
## `pitch` > 0 sets its pitch (1 as recorded), `db` its loudness (0 as recorded).
func play(name: String, delay := 0.0, pitch := 0.0, db := 0.0) -> void:
	if delay > 0.0:
		get_tree().create_timer(delay).timeout.connect(play.bind(name, 0.0, pitch, db))
		return
	var stream := _stream(name)
	if stream == null:
		return
	var p := _players[_next]
	_next = (_next + 1) % VOICES
	p.stream = stream
	p.pitch_scale = pitch if pitch > 0.0 else (randf_range(0.95, 1.05) if name in VARY else 1.0)
	p.volume_db = db
	p.play()
	# The music dips a little under every sound but the small ones (hooks.js Sfx.play).
	if name != "blip" and not name.begins_with("idle") and not name.begins_with("dev"):
		Music.duck()


## Everything playing stops (a skipped shuttle trip, as the prototype's Sfx.cut).
func cut() -> void:
	for p in _players:
		p.stop()


func _stream(name: String) -> AudioStream:
	if not _streams.has(name):
		var path := "res://audio/sfx/%s.ogg" % name
		_streams[name] = load(path) if ResourceLoader.exists(path) else null
	return _streams[name]
