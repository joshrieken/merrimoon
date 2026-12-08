class_name UiTheme
## The look of panels, buttons and text over the lake (ui/theme.tres, the prototype's colors); VT323 throughout
## (Pixelify Sans, the prototype's UI font, is too small to read at 320x180).

const WIN := Color(Palette.WINDOW_DEEP, 0.94)
const WIN_2 := Palette.WINDOW
const FRAME := Palette.FRAME
const GOLD := Palette.GOLD
const ON_WIN := Palette.INK
## VT323's capital height at size 10, in screen (art) pixels: what to center on when lining words up with a box,
## a ring or an icon (owner, 2026-12-08: text and icons vertically centered, everywhere). Measured from a render.
const CAP_10 := 5.5


## The game's one theme (ui/theme.tres; the panels, buttons and every named variation: CommPanel, Device,
## TensionBar, OdileNote...). Edit it in the editor; tools/make_theme.gd is how it was first made.
static func make() -> Theme:
	return load("res://ui/theme.tres")


## VT323 with its ligatures off ("fi" stays two letters).
## The tiny font for small hints (owner, 2026-12-08: smaller than VT323 can go and stay legible): Tiny5 (OFL,
## fonts/), crisp at its own size TINY. Loaded once.
const TINY := 8
static var _tiny: FontVariation


static func tiny() -> FontVariation:
	if _tiny == null:
		_tiny = FontVariation.new()
		_tiny.base_font = load("res://fonts/tiny5.ttf")
	return _tiny


static func font() -> FontVariation:
	var f := FontVariation.new()
	f.base_font = load("res://fonts/vt323-latin-400-normal.woff2")
	f.opentype_features = {"liga": 0}
	return f
