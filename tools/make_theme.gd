extends SceneTree
## Writes the game's one UI theme, ui/theme.tres (the build decision: one theme, no styles made in scripts). The
## theme is the source now: edit ui/theme.tres in the editor. This script is kept as the record of how it was
## first made from the prototype's colors (style.css), and to remake it wholesale:
##   Godot --headless --path . -s tools/make_theme.gd

const WIN := Color(0.086, 0.075, 0.18, 0.94)
const WIN_2 := Palette.WINDOW
const FRAME := Palette.FRAME
const GOLD := Palette.GOLD
const ON_WIN := Palette.INK


func _initialize() -> void:
	var t := make()
	var err := ResourceSaver.save(t, "res://ui/theme.tres")
	print("ui/theme.tres ", error_string(err))
	quit()


func make() -> Theme:
	var t := Theme.new()
	t.default_font = UiTheme.font()
	t.default_font_size = 11
	var panel := StyleBoxFlat.new()
	panel.bg_color = WIN
	panel.border_color = Color(FRAME, 0.6)
	panel.set_border_width_all(1)
	panel.set_content_margin_all(4)
	t.set_stylebox("panel", "PanelContainer", panel)
	for s: String in ["normal", "hover", "pressed", "focus"]:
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
	for s: String in ["grabber", "grabber_highlight", "grabber_pressed"]:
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
	# --- Odile's comm (comm.gd): its buttons outlined or filled in her glow, the panel, the tab, Skip, the
	# portrait's frame, the caller card.
	for filled: bool in [false, true]:
		var v := "CommButtonFilled" if filled else "CommButton"
		t.set_type_variation(v, "Button")
		for s: String in ["normal", "hover", "pressed", "focus"]:
			var hot: bool = s != "normal"
			var bg := Palette.GLOW if filled else Color(0, 0, 0, 0)
			if filled and s == "pressed":
				bg = Palette.GLOW.darkened(0.15)
			if not filled and hot:
				bg = Color(Palette.GLOW, 0.15)
			var border := Palette.INK if hot else (Palette.GLOW.darkened(0.3) if filled else Color(Palette.GLOW, 0.5))
			t.set_stylebox(s, v, _flat(bg, border, 1, 1, [5, 5, 0, 0]))
		for c: String in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
			t.set_color(c, v, Palette.DEVICE_PANEL if filled else Palette.INK)
		t.set_font_size("font_size", v, 10)
	t.set_type_variation("CommSkip", "Button")
	for s: String in ["normal", "hover", "pressed", "focus"]:
		var hot: bool = s != "normal"
		var box := (
			_flat(Palette.DEVICE_PANEL, Palette.SHADOW, 1, 1, [5, 5, 0, 0])
			if not hot
			else _flat(Color(Palette.GLOW, 0.15), Palette.INK, 1, 1, [5, 5, 0, 0])
		)
		t.set_stylebox(s, "CommSkip", box)
	for c: String in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
		t.set_color(c, "CommSkip", Palette.INK)
	t.set_font_size("font_size", "CommSkip", 10)
	t.set_type_variation("CommPanel", "Panel")
	var pb := _flat(Palette.DEVICE_PANEL, Palette.GLOW.darkened(0.15), 1, 2)
	pb.shadow_color = Color(Palette.GLOW, 0.18)
	pb.shadow_size = 4
	t.set_stylebox("panel", "CommPanel", pb)
	t.set_type_variation("CommTab", "Panel")
	t.set_stylebox("panel", "CommTab", _flat(Palette.GLOW, Palette.SHADOW, 1, 1))
	t.set_type_variation("CommFrame", "Panel")
	t.set_stylebox("panel", "CommFrame", _flat(Color(0, 0, 0, 0), Color(Palette.GLOW, 0.5), 1, 1))
	t.set_type_variation("CommPhoto", "Panel")
	t.set_stylebox("panel", "CommPhoto", _flat(Palette.DEVICE_PANEL, Color(Palette.GLOW, 0.6), 1, 1))
	t.set_type_variation("CommWho", "Label")
	t.set_stylebox("normal", "CommWho", _flat(Palette.DEVICE_PANEL, Color(Palette.GLOW, 0.6), 1, 1, [2, 0, 0, 0]))
	# --- the Earshell (device.gd): its case and its screen.
	t.set_type_variation("Device", "PanelContainer")
	t.set_stylebox("panel", "Device", _flat(Palette.WINDOW_DEEP, Palette.SLATE, 2, 4, [5, 5, 5, 5]))
	t.set_type_variation("DeviceScreen", "PanelContainer")
	t.set_stylebox("panel", "DeviceScreen", _flat(Palette.DEVICE_PANEL, Color(0, 0, 0, 0), 0, 0, [3, 3, 3, 3]))
	# --- the trip and the report (main.gd): the line's meter (pink when hot), the level badge.
	for v: Array in [
		["TensionBar", Palette.BLUE],
		["TensionBarHot", Palette.PINK],
		["TensionBarHotSafe", Palette.SAFE_ORANGE],
		["TuningClock", Palette.GOLD]
	]:
		t.set_type_variation(v[0], "ProgressBar")
		t.set_stylebox("background", v[0], _flat(Palette.WINDOW, Color(0, 0, 0, 0), 0, 0))
		t.set_stylebox("fill", v[0], _flat(v[1], Color(0, 0, 0, 0), 0, 0))
	t.set_type_variation("LevelBadge", "PanelContainer")
	t.set_stylebox("panel", "LevelBadge", _flat(Palette.GOLD, Color(0, 0, 0, 0), 0, 0))
	# --- the opening's Begin and Launch (opening.gd): filled in the good green.
	t.set_type_variation("MainButton", "Button")
	for s: String in ["normal", "hover", "pressed", "focus"]:
		var bg := Palette.GOOD if s != "pressed" else Palette.GOOD.darkened(0.15)
		var border := Palette.INK if s in ["hover", "focus"] else Palette.GOOD.darkened(0.35)
		t.set_stylebox(s, "MainButton", _flat(bg, border, 1, 0, [7, 7, 2, 2]))
	for c: String in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
		t.set_color(c, "MainButton", Palette.SHADOW)
	# --- the pause menu (menu.gd): items are text, not boxes (the cursor shows focus).
	t.set_type_variation("MenuItem", "Button")
	for s: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		var e := StyleBoxEmpty.new()
		e.content_margin_left = 10
		e.content_margin_right = 4
		t.set_stylebox(s, "MenuItem", e)
	t.set_color("font_hover_color", "MenuItem", ON_WIN)
	t.set_color("font_pressed_color", "MenuItem", GOLD)
	t.set_color("default_color", "RichTextLabel", ON_WIN)
	# [bgcolor] (the letter to type) hugs its letter: Godot pads it 3px each way by default.
	t.set_constant("text_highlight_h_padding", "RichTextLabel", 0)
	t.set_constant("text_highlight_v_padding", "RichTextLabel", 0)
	return t


func _flat(bg: Color, border: Color, width: int, radius: int, margins := [0, 0, 0, 0]) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = bg
	b.border_color = border
	b.set_border_width_all(width)
	b.set_corner_radius_all(radius)
	b.content_margin_left = margins[0]
	b.content_margin_right = margins[1]
	b.content_margin_top = margins[2]
	b.content_margin_bottom = margins[3]
	return b
