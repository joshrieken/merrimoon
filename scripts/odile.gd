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
	out = RegEx.create_from_string("\\*([^*]+)\\*").sub(out, "[color=#%s]$1[/color]" % Palette.GOLD.to_html(false), true)
	out = RegEx.create_from_string("_([^_]+)_").sub(out, "[u]$1[/u]", true)
	return out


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
