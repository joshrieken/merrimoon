class_name Odile
## Odile's lines as the prototype writes them ("{mood emoji} text with *emphasis* and _underlines_") turned
## into BBCode: the mood word dropped, its emoji kept, *x* in gold, _x_ underlined.


static func markup(line: String) -> String:
	var out := line.replace("[", "[lb]")
	var head := RegEx.create_from_string("^\\{([^}]*)\\}\\s*")
	var m := head.search(out)
	if m:
		var parts := m.get_string(1).split(" ", false)
		var emoji := ""
		for p in parts:
			if not p.is_valid_identifier():
				emoji += p
		out = (emoji + " " if emoji != "" else "") + out.substr(m.get_end())
	out = RegEx.create_from_string("\\*([^*]+)\\*").sub(
		out, "[color=#%s]$1[/color]" % Palette.GOLD.to_html(false), true
	)
	out = RegEx.create_from_string("_([^_]+)_").sub(out, "[u]$1[/u]", true)
	return out


## A line as plain words for a screen reader (hooks.js: the tag and the * _ marks dropped; here also the comm's
## ~x~ ^x^ =x= and a mid-line {mood}).
static func plain(line: String) -> String:
	var out := RegEx.create_from_string("\\{[^}]*\\}\\s*").sub(line, "", true)
	return RegEx.create_from_string("[*_~^=]").sub(out, "", true).strip_edges()


## A line's tag (`{mood emoji !react}`): its mood, emoji and the angler's reaction.
static func tag(line: String) -> Dictionary:
	var out := {"mood": "", "emote": "", "react": ""}
	var m := RegEx.create_from_string("^\\{([^}]*)\\}\\s*").search(line)
	if m == null:
		return out
	for p in m.get_string(1).split(" ", false):
		if p.begins_with("!"):
			out["react"] = p.substr(1)
		elif RegEx.create_from_string("^\\w+$").search(p):
			out["mood"] = p
		else:
			out["emote"] = p
	return out


## One of her lines as a note (trip_live.ex report-odile, map_live.ex map-odile): a teal panel with her face in
## the line's mood, its emote beside it, "Odile" and the words wrapped to `width`. The emote pops in when the
## note's "pop" meta is called (as it shows).
static func note(line: String, width := 200.0, name_color := Palette.GOLD) -> PanelContainer:
	var t := tag(line)
	var box := PanelContainer.new()
	box.theme_type_variation = "OdileNote"
	box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 4)
	box.add_child(h)
	var fbox := Control.new()
	fbox.custom_minimum_size = Vector2(OdileFace.SIZE, OdileFace.SIZE)
	fbox.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(fbox)
	var face := OdileFace.new()
	face.mood = String(t["mood"]) if String(t["mood"]) != "" else "happy"
	fbox.add_child(face)
	var emote := Label.new()
	emote.text = String(t["emote"])
	emote.add_theme_font_size_override("font_size", 10)
	emote.position = Vector2(OdileFace.SIZE - 8, OdileFace.SIZE - 8)
	emote.pivot_offset = Vector2(5, 5)
	emote.scale = Vector2.ZERO
	fbox.add_child(emote)
	box.set_meta(
		"pop",
		func() -> void:
			if not Settings.motion_ok():
				emote.scale = Vector2.ONE
				return
			emote.create_tween().tween_property(emote, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(
				Tween.EASE_OUT
			)
	)
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.custom_minimum_size = Vector2(width, 0)
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_theme_font_size_override("normal_font_size", 10)
	r.add_theme_color_override("default_color", Palette.ODILE_INK)
	var said := RegEx.create_from_string("^\\{[^}]*\\}\\s*").sub(line, "")
	r.text = (
		String(TranslationServer.translate("[color=#%s]Odile[/color]  %s")) % [name_color.to_html(false), markup(said)]
	)
	h.add_child(r)
	return box
