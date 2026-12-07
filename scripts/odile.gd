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
