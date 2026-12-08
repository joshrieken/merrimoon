class_name UiTheme
## The look of panels, buttons and text over the lake (ui/theme.tres, the prototype's colors); VT323 throughout
## (Pixelify Sans, the prototype's UI font, is too small to read at 320x180).

const WIN := Color(Palette.WINDOW_DEEP, 0.94)
const WIN_2 := Palette.WINDOW
const FRAME := Palette.FRAME
const GOLD := Palette.GOLD
const ON_WIN := Palette.INK


## The game's one theme (ui/theme.tres; the panels, buttons and every named variation: CommPanel, Device,
## TensionBar, OdileNote...). Edit it in the editor; tools/make_theme.gd is how it was first made.
static func make() -> Theme:
	return load("res://ui/theme.tres")


## Lays out an emoji once, so the system's emoji font is found and loaded now, at launch, and not in the middle of
## play the first time Odile's emote or a fish's emoji shows (a ~70 ms hitch on a Mac, more on a phone).
static func warm_emoji() -> void:
	var l := Label.new()
	l.theme = make()
	l.text = "🌙🍪🐟"
	l.get_minimum_size()
	l.free()


## VT323 with its ligatures off ("fi" stays two letters).
static func font() -> FontVariation:
	var f := FontVariation.new()
	f.base_font = load("res://fonts/vt323-latin-400-normal.woff2")
	f.opentype_features = {"liga": 0}
	return f
