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


## Seconds a letter takes to appear for each of Odile's text speeds (Settings.text_speed), as her calls go.
const TYPE_SECS := {"slow": 0.04, "normal": 0.025, "fast": 0.014, "fastest": 0.007}


## Odile's words coming in a letter at a time (owner, 2026-12-08: every dialogue does), laid out whole from the
## start so the box has room for all of it and nothing moves as it fills.
## With her voice as on a call (comm.gd): a blip every fourth letter, and `face`'s mouth moving with it (`voiced`
## false: words that aren't hers, silent).
static func type_in(text: RichTextLabel, face: OdileFace = null, voiced := true) -> Tween:
	text.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	text.visible_characters = 0
	var plain := text.get_parsed_text()
	var secs: float = TYPE_SECS.get(Settings.text_speed, 0.025) * plain.length()
	var said := {"n": 0, "since": 0}
	var tw := text.create_tween()
	tw.tween_method(
		func(n: int) -> void:
			while said["n"] < n:
				var ch := plain[said["n"]]
				said["n"] += 1
				said["since"] += 1
				if voiced and said["since"] >= 4 and (ch.to_lower() != ch.to_upper() or ch.is_valid_int()):
					said["since"] = 0
					Sfx.play("blip")
					if face:
						face.mouth = ["open", "small", "wide"].pick_random()
			text.visible_characters = n,
		0,
		plain.length(),
		secs
	)
	if face:
		tw.tween_callback(func() -> void: face.mouth = "")
	return tw


## A window or panel easing in rather than popping on (owner, 2026-12-08).
static func fade_in(node: CanvasItem, secs := 0.25) -> void:
	node.modulate.a = 0.0
	node.create_tween().tween_property(node, "modulate:a", 1.0, secs)


## Words rising slowly off the bobber (a catch, a snap): in a Node2D holder so they glide (a control's own position
## steps in whole pixels), fading as they go.
static func float_text(ui: Control, theme: Theme, at: Vector2, text: String, color: Color, fish_name := "") -> void:
	var l := HBoxContainer.new()
	l.add_theme_constant_override("separation", 2)
	if fish_name != "":
		l.add_child(fish_icon(fish_name))
	l.add_child(label(text, 10, color))
	var holder := Node2D.new()
	ui.add_child(holder)
	holder.add_child(l)
	# (A theme passes down through controls only: past the Node2D it needs its own.)
	l.theme = theme
	l.reset_size()
	# Held at its middle so it pops in from there (owner, 2026-12-08: punchier): in small, a bit too big, settled
	# (CatchFx.pop), with a little wobble; then rising and fading.
	var mid := Vector2(clampf(at.x - l.size.x / 2.0, 2, 318 - l.size.x), at.y - 22) + l.size / 2.0
	holder.position = mid
	l.position = -l.size / 2.0
	var tw := holder.create_tween()
	tw.tween_method(
		func(t: float) -> void:
			holder.scale = Vector2.ONE * CatchFx.pop(t)
			holder.rotation = 0.12 * sin(t * 30.0) * maxf(0.0, 1.0 - t / 0.45),
		0.0,
		0.45,
		0.45
	)
	tw.tween_property(holder, "position:y", mid.y - 14.0, 1.4)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 1.4).set_delay(0.4)
	tw.tween_callback(holder.queue_free)
