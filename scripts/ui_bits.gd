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
