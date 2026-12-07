class_name UiTheme
## The look of panels, buttons and text over the lake: the prototype's colors (style.css); VT323 throughout
## (Pixelify Sans, the prototype's UI font, is too small to read at 320x180).

const WIN := Color(0.086, 0.075, 0.18, 0.94)
const WIN_2 := Palette.WINDOW
const FRAME := Palette.FRAME
const GOLD := Palette.GOLD
const ON_WIN := Palette.INK


static func make() -> Theme:
	var t := Theme.new()
	t.default_font = font()
	t.default_font_size = 11
	var panel := StyleBoxFlat.new()
	panel.bg_color = WIN
	panel.border_color = Color(FRAME, 0.6)
	panel.set_border_width_all(1)
	panel.set_content_margin_all(4)
	t.set_stylebox("panel", "PanelContainer", panel)
	for s in ["normal", "hover", "pressed", "focus"]:
		var b := StyleBoxFlat.new()
		b.bg_color = WIN_2 if s == "normal" else Palette.WINDOW_HOVER
		b.border_color = GOLD if s == "focus" or s == "hover" else Color(FRAME, 0.5)
		b.set_border_width_all(1)
		b.content_margin_left = 6
		b.content_margin_right = 6
		b.content_margin_top = 1
		b.content_margin_bottom = 1
		t.set_stylebox(s, "Button", b)
	t.set_color("font_color", "Button", ON_WIN)
	t.set_color("font_hover_color", "Button", GOLD)
	t.set_color("font_focus_color", "Button", GOLD)
	t.set_font_size("font_size", "Button", 11)
	# A thin scrollbar in the window's colors (the report's body, long pages).
	var track := StyleBoxFlat.new()
	track.bg_color = Color(FRAME, 0.15)
	track.content_margin_left = 2
	track.content_margin_right = 0
	t.set_stylebox("scroll", "VScrollBar", track)
	for s in ["grabber", "grabber_highlight", "grabber_pressed"]:
		var g := StyleBoxFlat.new()
		g.bg_color = Color(FRAME, 0.6) if s == "grabber" else GOLD
		t.set_stylebox(s, "VScrollBar", g)
	# The passage box's flash when a fish is landed: white, tinted to the fish's rarity by self_modulate.
	t.set_type_variation("LandFlash", "Panel")
	var flash := StyleBoxFlat.new()
	flash.bg_color = Color(1, 1, 1, 0.22)
	flash.border_color = Color.WHITE
	flash.set_border_width_all(2)
	t.set_stylebox("panel", "LandFlash", flash)
	# Odile's note on the report.
	t.set_type_variation("OdileNote", "PanelContainer")
	var note := StyleBoxFlat.new()
	note.bg_color = Palette.ODILE_NOTE
	note.border_color = Palette.ODILE_RIM
	note.set_border_width_all(1)
	note.set_corner_radius_all(2)
	note.set_content_margin_all(4)
	t.set_stylebox("panel", "OdileNote", note)
	# A fish's run: the box goes red and its border flashes (self_modulate blinks it).
	t.set_type_variation("RunFlash", "Panel")
	var run := StyleBoxFlat.new()
	run.bg_color = Color(Palette.RUN_DEEP, 0.16)
	run.border_color = Color.WHITE
	run.set_border_width_all(1)
	t.set_stylebox("panel", "RunFlash", run)
	# A typo: a soft pink glow inside the border, gone in a moment.
	t.set_type_variation("SlipGlow", "Panel")
	var slip := StyleBoxFlat.new()
	slip.bg_color = Color(0, 0, 0, 0)
	slip.border_color = Color(Palette.SLIP, 0.5)
	slip.set_border_width_all(2)
	t.set_stylebox("panel", "SlipGlow", slip)
	t.set_color("default_color", "RichTextLabel", ON_WIN)
	# [bgcolor] (the letter to type) hugs its letter: Godot pads it 3px each way by default.
	t.set_constant("text_highlight_h_padding", "RichTextLabel", 0)
	t.set_constant("text_highlight_v_padding", "RichTextLabel", 0)
	return t


## VT323 with its ligatures off ("fi" stays two letters).
static func font() -> FontVariation:
	var f := FontVariation.new()
	f.base_font = load("res://fonts/vt323-latin-400-normal.woff2")
	f.opentype_features = {"liga": 0}
	return f
