class_name Report
extends PanelContainer
## The report after a trip, over the lake (trip_live.ex report, hooks.js Report). `show_score()` builds and plays
## it; a foot button (or Esc, through the main scene) closes it: `closed` says where to go next, "" for this
## spot's water, "bag" or "fish".

signal closed(then: String)

var _box: VBoxContainer


func _init() -> void:
	visible = false
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 1)
	add_child(_box)


func _close(then: String) -> void:
	closed.emit(then)


## The report over the lake (trip_live.ex report, hooks.js Report): it rises, the banner stamps down, the numbers
## count up one by one with a tick, then the rest fades in (goals, pace, Odile, the level, the catch, the button)
## and the jingle plays: the trip's, the level-up's, then the best fish's rarity.
func show_score(score: Dictionary) -> void:
	var box := _box
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()
	var cleared: bool = score["cleared"]
	var counts: Array = []
	var later: Array[Control] = []
	var banner := UiBits.label(
		tr("SUCCESS!") if cleared else tr("OUT OF LINE!"), 22, Palette.GOOD if cleared else Palette.PINK
	)
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.add_theme_color_override("font_shadow_color", Palette.SHADOW)
	banner.add_theme_constant_override("shadow_offset_x", 2)
	banner.add_theme_constant_override("shadow_offset_y", 2)
	banner.modulate.a = 0.0
	box.add_child(banner)
	# The title, and a level gained beside it (there, the report keeps to the screen's height).
	var head := HBoxContainer.new()
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_theme_constant_override("separation", 8)
	head.add_child(UiBits.label(tr("Passage cleared") if cleared else tr("Every spare line broke"), 10, Palette.DIM))
	box.add_child(head)
	# What's between the head and the button scrolls only when the report would be taller than the screen (as the
	# prototype's report-body); a taller screen gives it more room first.
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 1)
	scroll.add_child(body)
	# WPM, accuracy, fish kept; then each XP line and the total, two to a row.
	var stats := HBoxContainer.new()
	stats.alignment = BoxContainer.ALIGNMENT_CENTER
	stats.add_theme_constant_override("separation", 14)
	for st: Array in [
		[tr("WPM"), int(score["wpm"]), ""],
		[tr("Accuracy"), int(score["accuracy"]), "%"],
		[tr("Fish kept"), score["haul"].size(), ""]
	]:
		var cell := HBoxContainer.new()
		cell.add_theme_constant_override("separation", 3)
		cell.add_child(UiBits.label(st[0], 10, Palette.DIM))
		var n := UiBits.label("0" + st[2], 11, Palette.INK)
		cell.add_child(n)
		counts.append([n, int(st[1]), "", st[2]])
		stats.add_child(cell)
	body.add_child(stats)
	var ledger := GridContainer.new()
	ledger.columns = 2
	ledger.add_theme_constant_override("h_separation", 12)
	ledger.add_theme_constant_override("v_separation", 0)
	var rows: Array = score["lines"].filter(func(l: Array) -> bool: return int(l[1]) > 0)
	rows.append([tr("XP"), int(score["xp"])])
	for l: Array in rows:
		var total: bool = l == rows.back()
		var row := HBoxContainer.new()
		row.custom_minimum_size = Vector2(120, 0)
		row.add_child(UiBits.label(l[0], 10, Palette.GOLD if total else Palette.INK))
		var gap := Control.new()
		gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(gap)
		var n := UiBits.label("+0", 11 if total else 10, Palette.GOLD if total else Palette.GOOD)
		row.add_child(n)
		counts.append([n, int(l[1]), "+", ""])
		ledger.add_child(row)
	body.add_child(ledger)
	for g: Dictionary in score["goals"]:
		var mark := "[x]" if g["met"] else "[ ]"
		var col := Palette.GOLD if g["new"] else (Palette.INK if g["met"] else Palette.FRAME_DIM)
		later.append(UiBits.label("%s %s%s" % [mark, g["text"], tr("  new!") if g["new"] else ""], 10, col))
	var pace: Dictionary = score["pace"]
	if int(pace["after"]) > 0:
		var b := int(pace["before"])
		var a := int(pace["after"])
		var change := tr(" (up from %d).") % b if a > b and b > 0 else (tr(" (from %d).") % b if a < b else ".")
		later.append(UiBits.label(tr("Your pace: %d words a minute%s") % [a, change], 10, Palette.DIM))
	if score["opened"] != "":
		later.append(UiBits.label(tr("%s is open.") % score["opened"], 10, Palette.GOLD))
	if score.get("demo_end", false):
		later.append(
			UiBits.label(tr("That's the end of the demo. More of Stillglass is on the way!"), 10, Palette.GOLD)
		)
	for n: String in score["odile"]:
		later.append(Odile.note(n))
	var level_up: Label = null
	if score.get("level_up", false):
		level_up = UiBits.label(tr(" Level %d! ") % int(Save.data["level"]), 11, Palette.SHADOW)
		var badge := PanelContainer.new()
		badge.theme_type_variation = "LevelBadge"
		badge.add_child(level_up)
		badge.modulate.a = 0.0
		head.add_child(badge)
	# The catch side by side, wrapping when the bucket is full, so the report fits the screen.
	var catches: Array = score["catch_list"]
	var bucket := HFlowContainer.new()
	bucket.add_theme_constant_override("h_separation", 8)
	if catches.is_empty():
		bucket.add_child(UiBits.label(tr("Nothing this time."), 10, Palette.DIM))
	for c: Dictionary in catches:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 3)
		line.add_child(UiBits.fish_icon(c["name"]))
		line.add_child(UiBits.label("%s  %s" % [c["name"], Fmt.lb(float(c["lb"]))], 10, Palette.INK))
		bucket.add_child(line)
	later.append(bucket)
	# The foot (trip_live.ex report-foot): Cast again here, Sell the catch in the bag, Other spots on the map; the
	# last two once the dock and the map are open.
	var back := HBoxContainer.new()
	back.alignment = BoxContainer.ALIGNMENT_CENTER
	back.add_theme_constant_override("separation", 4)
	var buttons: Array[Button] = []
	for b: Array in [
		[tr("Cast again"), "", true],
		[tr("Sell the catch"), "bag", Hud.is_open("home")],
		[tr("Other spots"), "fish", Hud.is_open("fish")]
	]:
		if not b[2]:
			continue
		var btn := Button.new()
		btn.text = b[0]
		btn.disabled = true
		var then: String = b[1]
		btn.pressed.connect(func() -> void: _close(then))
		# Up and down scroll the body (the buttons keep the focus).
		btn.gui_input.connect(
			func(e: InputEvent) -> void:
				for a: Array in [["ui_up", -12], ["ui_down", 12]]:
					if e.is_action_pressed(a[0], true):
						scroll.scroll_vertical += a[1]
						btn.accept_event()
		)
		back.add_child(btn)
		buttons.append(btn)
	for c in later:
		body.add_child(c)
	later.append(back)
	box.add_child(back)
	for c in later:
		c.modulate.a = 0.0
	visible = true
	await get_tree().process_frame
	var inner := body.get_combined_minimum_size()
	var room := Screen.size.y - 4.0 - (get_combined_minimum_size().y - scroll.get_combined_minimum_size().y)
	scroll.custom_minimum_size = Vector2(inner.x, minf(inner.y, room))
	reset_size()
	await get_tree().process_frame
	# Centered on the whole view (its layer sits on the picture's frame).
	var at := (Screen.rect().position + (Screen.size - size) / 2.0).round()
	# Reduced motion: all of it at once, faded in (hooks.js Report: finish()).
	var still := not Settings.motion_ok()
	if still:
		position = at
		modulate.a = 0.0
		create_tween().tween_property(self, "modulate:a", 1.0, 0.3)
		banner.modulate.a = 1.0
		for c: Array in counts:
			c[0].text = "%s%d%s" % [c[2], c[1], c[3]]
	# Up from below, settling with a little overshoot (style.css report-up).
	pivot_offset = size / 2.0
	if not still:
		await _rise(at, banner, counts)
	# Closed with Esc while counting: nothing more to show or play.
	if not visible:
		return
	_rest(later, buttons, cleared, level_up, catches, score, still)


## The report rising, its banner stamping down, its numbers counting up in turn.
func _rise(at: Vector2, banner: Control, counts: Array) -> void:
	position = at + Vector2(0, 80)
	scale = Vector2(0.9, 0.9)
	modulate.a = 0.0
	var up := create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	up.tween_property(self, "position", at, 0.7)
	up.tween_property(self, "scale", Vector2.ONE, 0.7)
	up.tween_property(self, "modulate:a", 1.0, 0.3)
	# The banner stamps down (style.css stamp: from big and tilted).
	await get_tree().create_timer(0.4).timeout
	banner.pivot_offset = banner.size / 2.0
	banner.scale = Vector2(2.6, 2.6)
	banner.rotation_degrees = -8.0
	var st := create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	st.tween_property(banner, "scale", Vector2.ONE, 0.5)
	st.tween_property(banner, "rotation_degrees", 0.0, 0.5)
	st.tween_property(banner, "modulate:a", 1.0, 0.2)
	await get_tree().create_timer(0.1).timeout
	for c: Array in counts:
		await _count_up(c[0], c[1], c[2], c[3])
	await get_tree().create_timer(0.25).timeout


## Then the rest fades in, the buttons wake and the jingles play.
func _rest(
	later: Array, buttons: Array[Button], cleared: bool, level_up: Label, catches: Array, score: Dictionary, still: bool
) -> void:
	for c: Control in later:
		var tw := create_tween()
		tw.tween_property(c, "modulate:a", 1.0, 0.5).set_ease(Tween.EASE_OUT)
		if c.has_meta("pop"):
			c.get_meta("pop").call()
	for btn in buttons:
		btn.disabled = false
	buttons[0].grab_focus()
	Sfx.play("cleared" if cleared else "failed")
	if level_up != null:
		create_tween().tween_property(level_up.get_parent(), "modulate:a", 1.0, 0.5)
		Sfx.play("levelup", 0.9)
	if level_up != null and not still:
		# A cheer: four little hops (style.css cheer).
		var badge: Control = level_up.get_parent()
		badge.pivot_offset = badge.size / 2.0
		var ch := create_tween().set_loops(4)
		ch.tween_property(badge, "scale", Vector2(1.06, 1.06), 0.25).set_trans(Tween.TRANS_SINE)
		ch.tween_property(badge, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_SINE)
	var tiers: Array = catches.map(func(c: Dictionary) -> String: return String(c["rarity"]))
	for best: String in ["legendary", "rare", "uncommon"]:
		if best in tiers:
			Sfx.play(best, 1.9 if level_up != null else 0.9)
			break
	if score.get("demo_done", false):
		_demo_done()


## One number of the report counting up from 0 (eased out, a tick every 45 ms, white while it counts), then a
## bump (hooks.js Report countOne).
func _count_up(n: Label, to: int, pre: String, suf: String) -> void:
	var secs := 0.05 if to == 0 else minf(0.22, 0.08 + to * 0.0015)
	var col: Color = n.get_theme_color("font_color")
	n.add_theme_color_override("font_color", Palette.WHITE)
	var start := Time.get_ticks_msec()
	var last_tick := -1000
	while true:
		var now := Time.get_ticks_msec()
		var k := minf(1.0, (now - start) / (secs * 1000.0))
		n.text = "%s%d%s" % [pre, roundi(to * (1.0 - pow(1.0 - k, 3.0))), suf]
		if k >= 1.0 or not visible:
			break
		if now - last_tick > 45:
			Sfx.play("tick")
			last_tick = now
		await get_tree().process_frame
	n.add_theme_color_override("font_color", col)
	n.pivot_offset = n.size / 2.0
	var tw := create_tween()
	tw.tween_property(n, "scale", Vector2(1.18, 1.18), 0.1)
	tw.tween_property(n, "scale", Vector2.ONE, 0.18)
	await get_tree().create_timer(0.02).timeout


## The demo's ending, over the report (the prototype's TripLive #demo-done): every star at its spots is yours.
func _demo_done() -> void:
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(220, 0)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	card.add_child(v)
	var head := UiBits.label(tr("That's the demo"), 16, Palette.GOLD)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(head)
	for t: String in [
		tr("Every star at Stillglass Lake and the Reedbed is yours. That's all there is to fish in the demo."),
		tr("Thanks for playing! The full game is in the works, with the rest of the lake and the worlds past it.")
	]:
		var l := UiBits.label(t, 10, Palette.INK)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(210, 0)
		v.add_child(l)
	var keep := Button.new()
	keep.text = "Keep fishing"
	keep.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	keep.pressed.connect(
		func() -> void:
			Sfx.play("click")
			card.queue_free()
	)
	v.add_child(keep)
	get_parent().add_child(card)
	card.reset_size()
	await get_tree().process_frame
	card.position = (Screen.rect().position + (Screen.size - card.size) / 2.0).round()
	keep.grab_focus()
