class_name UiBits
## Small pieces every screen builds with: a label in a size and color, a fish's picture.


static func label(text: String, size := 10, color := Palette.INK) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


## A fish's sprite (art/fish, 16x12), or its emoji if it has none yet.
static func fish_icon(name: String) -> Control:
	var path := "res://art/fish/%s.png" % name
	if ResourceLoader.exists(path):
		var t := TextureRect.new()
		t.texture = load(path)
		t.custom_minimum_size = Vector2(16, 12)
		t.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		return t
	return label(GameData.fish[name]["icon"], 10, Palette.INK)


## Text being typed, as BBCode: the typed part in `done`, the next letter lit (red after a slip), the rest in
## `rest`, `[under_from, under_to)` underlined. Colored in runs, not letter by letter, so a long passage stays quick
## to set on every key.
static func typed_markup(
	text: String, index: int, slip: bool, done: Color, rest: Color, under_from := -1, under_to := -1
) -> String:
	var out := PackedStringArray()
	var n := text.length()
	var i := 0
	while i < n:
		var under := i >= under_from and i < under_to
		var piece := ""
		var j := i + 1
		if i == index:
			piece = (
				"[bgcolor=#%s][color=#%s]%s[/color][/bgcolor]"
				% [
					(Palette.BAD if slip else Palette.GOLD).to_html(false),
					(Palette.INK if slip else Palette.SHADOW).to_html(false),
					text[i].replace("[", "[lb]")
				]
			)
		else:
			j = n
			for stop: int in [index, under_from, under_to]:
				if stop > i and stop < j:
					j = stop
			piece = (
				"[color=#%s]%s[/color]"
				% [(done if i < index else rest).to_html(false), text.substr(i, j - i).replace("[", "[lb]")]
			)
		out.append("[u]%s[/u]" % piece if under else piece)
		i = j
	return "".join(out)
