class_name KeyHint
extends Control
## The key to press, shown rather than told (owner, 2026-12-08): a little keycap with the letter on it, tapping
## down and up, at the start of a typing box's row until the first right key. Space shows as a wide blank key.
## `show_key(letter)`, `hide_key()`.

var _letter := ""
var _t := 0.0


func _init() -> void:
	custom_minimum_size = Vector2(16, 14)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func show_key(letter: String) -> void:
	_letter = letter
	_t = 0.0
	custom_minimum_size.x = 22.0 if letter == " " else 16.0
	visible = true


func hide_key() -> void:
	visible = false


func _process(delta: float) -> void:
	if visible:
		_t += delta
		queue_redraw()


func _draw() -> void:
	# Pressed for a moment every 0.8 s (with reduced motion, still): the face a pixel lower, the side thinner.
	var down := Settings.motion_ok() and fmod(_t, 0.8) > 0.55
	var w := size.x - 2.0
	var top := 1.0 if down else 0.0
	var at := Vector2(1, roundf((size.y - 13.0) / 2.0))
	# The key's side (its depth under the face), then the face.
	draw_rect(Rect2(at + Vector2(0, 2), Vector2(w, 11)), Palette.FRAME_DIM)
	draw_rect(Rect2(at + Vector2(0, top), Vector2(w, 11 - top)), Palette.FRAME)
	draw_rect(Rect2(at + Vector2(1, top + 1), Vector2(w - 2, 9 - top)), Palette.WINDOW)
	if _letter.strip_edges() == "":
		return
	var font := get_theme_default_font()
	var label := _letter.to_upper()
	var lw := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
	var mid := at.y + top + 5.0
	draw_string(
		font,
		Vector2(at.x + roundf((w - lw) / 2.0), mid + UiTheme.CAP_10 / 2.0),
		label,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		10,
		Palette.GOLD
	)
