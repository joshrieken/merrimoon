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
	draw_hint(self, get_theme_default_font(), (_t - _hold_since) / HOLD if _hold_since >= 0.0 else -1.0)


## "Hold Space to skip" in the bottom right corner of the screen, on a dark tag so it reads over any sky (owner,
## 2026-12-08: it was too faint to read); `held` 0..1 fills the ring beside it while a hold is on (-1: none). `fade`
## eases it in. Shared with the opening.
## How much of the hint shows while nothing is on it: about as much as the old menu button did (owner, 2026-12-09).
const QUIET := 0.3


static func draw_hint(canvas: CanvasItem, font: Font, held: float, fade := 1.0) -> void:
	var label := TranslationServer.translate("Hold Space to skip")
	var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
	var r := Screen.rect()
	# One line through the middle of the tag: the ring and the text centered on it, 4 px of tag round both.
	var mid := r.end.y - 9.0
	var right := r.end.x - 4.0
	var text_x := right - 4.0 - w
	var c := Vector2(text_x - 6.0, mid)
	# The words' capitals centered on the line (VT323's cap height at 10 is 5.5 px).
	var base := mid + UiTheme.CAP_10 / 2.0
	# Quiet until the pointer is on it (or a hold is on), then full, easing between (owner, 2026-12-08). Quiet, not
	# gone (2026-12-09: at 22% on a plain dark tag it vanished, and over the morning sky it couldn't be seen at all):
	# a dark tag under its words, so it reads over any sky, as the old menu button did.
	var box := Rect2(c.x - 7.0, mid - 6.0, right - (c.x - 7.0), 12.0)
	var want := 1.0 if held >= 0.0 or box.has_point(canvas.get_local_mouse_position()) else QUIET
	var k: float = move_toward(float(canvas.get_meta("hint_k", QUIET)), want, 0.08)
	canvas.set_meta("hint_k", k)
	var a := fade * k
	canvas.draw_rect(
		Rect2(c.x - 7.0, mid - 6.0, right - (c.x - 7.0), 12.0), Color(Palette.LABEL_SHADOW, minf(1.0, 1.5 * a))
	)
	canvas.draw_arc(c, 3.0, 0.0, TAU, 14, Color(Palette.DIM, a), 1.0)
	if held >= 0.0:
		canvas.draw_arc(c, 3.0, -PI / 2.0, -PI / 2.0 + TAU * clampf(held, 0.0, 1.0), 14, Color(Palette.GOOD, a), 1.0)
	canvas.draw_string(
		font,
		Vector2(text_x, base),
		label,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		10,
		Color(Palette.DIM if held < 0.0 else Palette.INK, a)
	)
