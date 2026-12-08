class_name TripBrief
extends PanelContainer
## Odile's note before a trip's first cast at a spot (trip_live.ex briefing): her face in the line's mood, its
## emote popping in, her words and "Press Space to start", under the passage box. The main scene ends it.

var _face: OdileFace
var _emote: Label
var _text: RichTextLabel


func _init() -> void:
	custom_minimum_size = Vector2(304, 0)
	visible = false
	var bh := HBoxContainer.new()
	bh.add_theme_constant_override("separation", 4)
	add_child(bh)
	var fbox := Control.new()
	# (Room under the face for the emote.)
	fbox.custom_minimum_size = Vector2(OdileFace.SIZE, OdileFace.SIZE + 12)
	fbox.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	bh.add_child(fbox)
	_face = OdileFace.new()
	fbox.add_child(_face)
	_emote = UiBits.label("", 10, Palette.INK)
	# Under her face, not over it (owner, 2026-12-08: it covered her chin).
	_emote.position = Vector2(OdileFace.SIZE / 2.0 - 5.0, OdileFace.SIZE + 1.0)
	fbox.add_child(_emote)
	_text = RichTextLabel.new()
	_text.bbcode_enabled = true
	_text.fit_content = true
	_text.scroll_active = false
	# Its width given (304, less the face and the margins), so it wraps to its true height from the first layout.
	_text.custom_minimum_size = Vector2(304 - 8 - OdileFace.SIZE - 4, 0)
	_text.add_theme_font_size_override("normal_font_size", 10)
	_text.add_theme_font_size_override("italics_font_size", 10)
	bh.add_child(_text)
	# A small gold arrow from her note up to the box above (owner, 2026-12-08: show, don't tell).
	draw.connect(
		func() -> void:
			for row in 3:
				draw_rect(Rect2(14 - row, -4 + row, 1 + row * 2, 1), Palette.GOLD)
	)


## Shows her lines at `at`, faded in, and tells a screen reader.
func show_lines(lines: Array, at: Vector2) -> void:
	var mood := String(Odile.tag(lines[0])["mood"])
	var emote := ""
	for l: String in lines:
		if emote == "":
			emote = Odile.tag(l)["emote"]
	_face.mood = mood if mood != "" else "happy"
	_face.laugh = "shut" if randf() < 0.5 else "open"
	_emote.text = emote
	var said := PackedStringArray()
	for l: String in lines:
		# (The emoji stays with the face, not in the words.)
		said.append(Odile.markup(RegEx.create_from_string("^\\{[^}]*\\}\\s*").sub(l, "")))
	_text.text = (
		tr("[color=#%s]Odile[/color]  %s  [i][color=#%s]Press Space to start[/color][/i]")
		% [Palette.GOLD.to_html(false), " ".join(said), Palette.FRAME_DIM.to_html(false)]
	)
	Announce.say(
		tr("Odile: %s Press Space to start.") % " ".join(lines.map(func(l: String) -> String: return Odile.plain(l)))
	)
	UiBits.type_in(_text, _face)
	position = at
	modulate.a = 0.0
	size = Vector2.ZERO
	visible = true
	create_tween().tween_property(self, "modulate:a", 1.0, 0.3)
	_emote.scale = Vector2.ZERO if Settings.motion_ok() else Vector2.ONE
	create_tween().tween_property(_emote, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(
		Tween.EASE_OUT
	)


## Fades out.
func hide_brief() -> void:
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.4)
	tw.tween_callback(func() -> void: visible = false)
