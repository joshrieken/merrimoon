extends CanvasLayer
## What a screen reader says as things happen (the prototype's sr-only aria-live line, hooks.js announce): a bite,
## a landed fish, a snapped line, Odile's words. An autoload: `Announce.say("A fish bites!")`. A hidden label in
## a polite live region; nothing shows on screen.

signal said(text: String)

var _label: Label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 100
	_label = Label.new()
	_label.accessibility_live = AccessibilityServer.LIVE_POLITE
	_label.modulate.a = 0.0
	_label.size = Vector2(1, 1)
	_label.clip_text = true
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_label)


## Says `text` (again, if it's the same as last time).
func say(text: String) -> void:
	_label.text = ""
	_show.call_deferred(text)


## The last thing said (for tests and films).
func last() -> String:
	return _label.text


func _show(text: String) -> void:
	# (Icons back as their emoji, which a screen reader can name.)
	text = Icons.plain(text)
	_label.text = text
	said.emit(text)
