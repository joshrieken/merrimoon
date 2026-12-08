class_name HoldSkip
extends Control
## Skipping a sequence by holding (owner, 2026-12-08: always hold to skip, as the opening does): Space, Enter, a
## click or a pad button held for HOLD seconds emits `skipped`. "Hold Space to skip" sits small and faint in the
## corner, a ring by it filling while a hold is on. Other keys (a screenshot's Cmd+Shift+4) go by. Lay it over the
## screen (a child of a 320x180 UI); free it when the sequence ends.

signal skipped

const HOLD := 0.7

var _t := 0.0
var _hold_since := -1.0
var _held := {}
var _done := false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()
	if not _done and _hold_since >= 0.0 and _t - _hold_since >= HOLD:
		_done = true
		_hold_since = -1.0
		skipped.emit()


func _input(event: InputEvent) -> void:
	var key := ""
	var down := false
	if event is InputEventKey and not event.echo:
		if event.is_action("pause"):
			return
		key = "k%d" % event.physical_keycode
		down = event.pressed
		if down and not Settings.is_skip_key(event) or not down and not _held.has(key):
			return
	elif event is InputEventMouseButton:
		key = "m%d" % event.button_index
		down = event.pressed
	elif event is InputEventJoypadButton:
		key = "j%d" % event.button_index
		down = event.pressed
	else:
		return
	get_viewport().set_input_as_handled()
	if down:
		_held[key] = true
		if _hold_since < 0.0:
			_hold_since = _t
	else:
		_held.erase(key)
		if _held.is_empty():
			_hold_since = -1.0


func _draw() -> void:
	var font: Font = get_theme_default_font()
	var a := 0.8 if _hold_since >= 0.0 else 0.45
	var label := tr("Hold Space to skip")
	var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
	var r := Screen.rect()
	var right := r.end.x - 3.0
	var c := Vector2(right - w - 5.0, r.end.y - 5.0)
	draw_arc(c, 2.5, 0.0, TAU, 12, Color(Palette.FRAME_DIM, a), 1.0)
	if _hold_since >= 0.0:
		var k := clampf((_t - _hold_since) / HOLD, 0.0, 1.0)
		draw_arc(c, 2.5, -PI / 2.0, -PI / 2.0 + TAU * k, 12, Color(Palette.GOOD, a), 1.0)
	draw_string(
		font, Vector2(right - w, r.end.y - 3.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(Palette.FRAME_DIM, a)
	)
