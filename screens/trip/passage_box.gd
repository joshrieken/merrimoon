class_name PassageBox
extends PanelContainer
## The trip's box at the top (trip_live.ex passage): the passage with the letter to type lit and the fight's words
## underlined, then the line's meter, the spares, the live stats and a button per skill; over it the countdown,
## the landing flash, the red of a fish's run and a typo's glow. The main scene runs the trip and tells it what to
## show; `skill_used` says a skill button was pressed.

signal skill_used(i: int)

const C_REST := Palette.FRAME
const C_DONE := Palette.FRAME_DIM
## How many letters ahead fog lets you see.
const MIST_REACH := 14

## The fight it shows, and the trip clock (ms) the skills' rests are measured on.
## The line's meter, and the least it shrinks to when the row is full.
const LINE_W := 72.0
const LINE_MIN_W := 32.0
var _compact := false
var _fitted := false

var fight: Fight
var clock: Callable
var count_box: ColorRect
var count: Label
var run_flash: Panel
var slip_glow: Panel
var spares: Label
var _text: RichTextLabel
var _line: ProgressBar
var _stats: Label
var _skills: HBoxContainer
var _land_flash: Panel
## The key to press first, tapping at the start of the row on the first trip (main shows and hides it).
var key: KeyHint


func _init() -> void:
	custom_minimum_size = Vector2(304, 0)
	# Over the sky; on a portrait screen, under the picture.
	Screen.follow(self, func() -> void: position = Screen.under_at(304) if Screen.portrait else Vector2(8, 6))
	visible = false
	var pv := VBoxContainer.new()
	add_child(pv)
	_text = RichTextLabel.new()
	_text.bbcode_enabled = true
	_text.fit_content = true
	_text.scroll_active = false
	_text.custom_minimum_size = Vector2(296, 0)
	_text.add_theme_font_override("normal_font", UiTheme.font())
	_text.add_theme_font_size_override("normal_font_size", 11)
	pv.add_child(_text)
	var row := HBoxContainer.new()
	row.custom_minimum_size = Vector2(0, 23)  # tall enough for the skill buttons, so the box never changes size
	_line = ProgressBar.new()
	_line.show_percentage = false
	_line.custom_minimum_size = Vector2(LINE_W, 4)
	_line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_line.theme_type_variation = "TensionBar"
	key = KeyHint.new()
	row.add_child(key)
	row.add_child(UiBits.label(tr("Line"), 10, Palette.DIM))
	row.add_child(_line)
	spares = UiBits.label("", 10, Palette.DIM)
	row.add_child(spares)
	_stats = UiBits.label("", 10, Palette.DIM)
	row.add_child(_stats)
	_skills = HBoxContainer.new()
	_skills.add_theme_constant_override("separation", 2)
	_skills.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_skills.alignment = BoxContainer.ALIGNMENT_END
	row.add_child(_skills)
	pv.add_child(row)
	run_flash = _overlay("RunFlash")
	slip_glow = _overlay("SlipGlow")
	count_box = ColorRect.new()
	count_box.color = Color(Palette.SHADOW, 0.75)
	count_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	count_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	count_box.visible = false
	add_child(count_box)
	_land_flash = _overlay("LandFlash")
	count = UiBits.label("", 32, Palette.GOLD)
	count.add_theme_color_override("font_shadow_color", Palette.SHADOW)
	count.add_theme_constant_override("shadow_offset_x", 2)
	count.add_theme_constant_override("shadow_offset_y", 2)
	count.set_anchors_preset(Control.PRESET_FULL_RECT)
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	count_box.add_child(count)


func _overlay(variation: String) -> Panel:
	var p := Panel.new()
	p.theme_type_variation = variation
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.set_anchors_preset(Control.PRESET_FULL_RECT)
	p.modulate.a = 0.0
	add_child(p)
	return p


## The passage: typed letters dimmed, the next one lit (pink for a moment after a typo), the fight's words
## underlined; the box tinted while the line is locked.
## The passage writing itself in, a letter at a time, before anything is typed (the first trip: owner, 2026-12-08,
## the box arrives on its own so the eye goes there).
func write_in() -> void:
	UiBits.type_in(_text, null, false)


func paint_text(slip: bool) -> void:
	var text := fight.text
	var fight_from := -1
	var fight_to := -1
	if not fight.fight.is_empty():
		var words := text.split(" ")
		var start := 0
		for w: int in int(fight.fight["at"]):
			start += words[w].length() + 1
		var end := start
		for w: int in range(int(fight.fight["at"]), int(fight.fight["at"]) + int(fight.fight["len"])):
			end += words[w].length() + 1
		fight_from = start
		fight_to = end - 1
	# Fog on the water hides the words more than a little way ahead (the Floodlight sees through it): what's past
	# MIST_REACH letters shows only as a faint trace.
	var cut := text.length()
	if fight.params.get("mist", false):
		cut = mini(text.length(), fight.index + MIST_REACH)
	var out := UiBits.typed_markup(
		text.substr(0, cut), fight.index, slip, C_DONE, C_REST, fight_from, mini(fight_to, cut - 1)
	)
	if cut < text.length():
		out += "[color=#%s]%s[/color]" % [Color(C_REST, 0.12).to_html(true), text.substr(cut)]
	_text.text = out
	modulate = Palette.PASSAGE_TINT if fight.locked() else Color.WHITE


## A button per skill owned: its icon and key, greyed with the seconds left while it rests.
func build_skills(list: Array) -> void:
	for c: Node in _skills.get_children():
		_skills.remove_child(c)
		c.queue_free()
	for i: int in list.size():
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.tooltip_text = tr("%s (%s or Alt+%d)") % [list[i]["name"], Settings.key_label("skill_%d" % (i + 1)), i + 1]
		b.add_theme_font_size_override("font_size", 10)
		b.pressed.connect(func() -> void: skill_used.emit(i))
		# While it rests a shade covers it, shrinking down to its foot as the rest runs out (style.css rest).
		var skill: Dictionary = list[i]
		b.draw.connect(
			func() -> void:
				if not fight:
					return
				var k := fight.rest_left(skill["id"], clock.call()) / (float(skill["cooldown"]) * 1000.0)
				if k > 0.0:
					var h := roundf(b.size.y * minf(1.0, k))
					b.draw_rect(Rect2(0, b.size.y - h, b.size.x, h), Color(Palette.SHADOW, 0.75))
		)
		_skills.add_child(b)
	_compact = false
	_fitted = false
	_line.custom_minimum_size.x = LINE_W
	_size_skills(list)
	paint_skills(list)


## Each skill button one width whether it shows its key or the seconds left, so the row never shifts.
func _size_skills(list: Array) -> void:
	for i: int in mini(list.size(), _skills.get_child_count()):
		var b: Button = _skills.get_child(i)
		b.custom_minimum_size.x = 0
		var w := 0.0
		for shown: String in ["99s" if not _compact else "", _key_shown(i)]:
			b.text = ("%s %s" % [list[i]["icon"], shown]).strip_edges()
			w = maxf(w, b.get_combined_minimum_size().x)
		b.custom_minimum_size.x = w


## The key on a skill's button: none when the row is too full for it (it's in the tooltip and the shop).
func _key_shown(i: int) -> String:
	return "" if _compact else Settings.key_label("skill_%d" % (i + 1))


## Once the row's numbers have their room: if the buttons don't fit beside them (three skills and the spares, or
## long key names), they show only their icons, and the line's meter gives up what's still missing.
func _fit_row(list: Array) -> void:
	_fitted = true
	var room := _text.custom_minimum_size.x
	var row: Control = _skills.get_parent()
	if row.get_combined_minimum_size().x <= room:
		return
	_compact = true
	_size_skills(list)
	var over := row.get_combined_minimum_size().x - room
	if over > 0:
		_line.custom_minimum_size.x = maxf(LINE_MIN_W, LINE_W - over)


func paint_skills(list: Array) -> void:
	for i: int in mini(list.size(), _skills.get_child_count()):
		var b: Button = _skills.get_child(i)
		var left := fight.rest_left(list[i]["id"], clock.call()) if fight else 0
		b.queue_redraw()
		b.text = (
			(
				"%s %s"
				% [list[i]["icon"], ("%ds" % ceili(left / 1000.0)) if left > 0 and not _compact else _key_shown(i)]
			)
			. strip_edges()
		)
		b.disabled = left > 0


## The line's meter (pink, or the colorblind-safe orange, from 70), the live stats and the spares left.
func paint_line(trip: Trip, hot: bool) -> void:
	paint_skills(trip.params["skills"])
	var st := fight.live_stats(clock.call())
	_stats.text = tr(" %d wpm  %d%%  %d fish") % [st[0], st[1], trip.landed.size()]
	if _stats.custom_minimum_size.x == 0.0:
		# Room for the widest it gets, so nothing beside it moves as the numbers grow.
		var now := _stats.text
		_stats.text = tr(" %d wpm  %d%%  %d fish") % [999, 100, 99]
		_stats.custom_minimum_size.x = _stats.get_combined_minimum_size().x
		_stats.text = now
	_line.value = fight.tension
	_line.theme_type_variation = (
		("TensionBarHotSafe" if Settings.safe_colors else "TensionBarHot") if hot else "TensionBar"
	)
	if trip.params["snap"] != false:
		var left := maxi(0, int(trip.params["snaps"]) - fight.snaps)
		spares.text = tr("Spares ") + Icons.swap("🧵").repeat(left)
		# As wide as with every spare left (the most it shows): using one doesn't pull the row in.
		spares.custom_minimum_size.x = maxf(spares.custom_minimum_size.x, spares.get_combined_minimum_size().x)
	if not _fitted:
		_fit_row(trip.params["skills"])


## A fish landed: the box flashes the rarity's color and gives a small punch (not with reduced motion).
func flash(col: Color) -> void:
	_land_flash.self_modulate = col
	_land_flash.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_property(_land_flash, "modulate:a", 0.0, 0.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	if not Settings.motion_ok():
		return
	pivot_offset = size / 2.0
	var p := create_tween()
	p.tween_property(self, "scale", Vector2(1.03, 1.03), 0.13).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	p.tween_property(self, "scale", Vector2.ONE, 0.19)
