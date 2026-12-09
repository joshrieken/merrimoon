class_name Report
extends PanelContainer
## The report after a trip, over the lake (trip_live.ex report, hooks.js Report). `show_score()` builds and plays
## it; a foot button (or Esc, through the main scene) closes it: `closed` says where to go next, "" for this
## spot's water, "bag" or "fish".

signal closed(then: String)

## The goals' column: alone, or beside Odile's notes (whose text is NOTE_TEXT wide, her face and the box around it).
const LEFT_ALONE := 290.0
const LEFT_BESIDE := 178.0
const NOTE_TEXT := 82.0
var _note_w := NOTE_TEXT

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
	# The title, a level gained beside it, and the trip's numbers on the same line.
	var head := HBoxContainer.new()
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_theme_constant_override("separation", 8)
	head.add_child(UiBits.label(tr("Passage cleared") if cleared else tr("Every spare line broke"), 10, Palette.DIM))
	box.add_child(head)
	# The report never scrolls (the owner, 2026-12-07): it is laid out to fit the shortest screen, 180 high.
	# WPM, accuracy, fish kept.
	var stats := HBoxContainer.new()
	stats.add_theme_constant_override("separation", 10)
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
	head.add_child(stats)
	# Each XP line and the total in one row (wrapping only if there are many).
	var ledger := HFlowContainer.new()
	ledger.alignment = FlowContainer.ALIGNMENT_CENTER
	ledger.add_theme_constant_override("h_separation", 12)
	ledger.add_theme_constant_override("v_separation", 0)
	var rows: Array = score["lines"].filter(func(l: Array) -> bool: return int(l[1]) > 0)
	rows.append([tr("XP"), int(score["xp"])])
	for l: Array in rows:
		var total: bool = l == rows.back()
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 3)
		row.add_child(UiBits.label(l[0], 10, Palette.GOLD if total else Palette.INK))
		var n := UiBits.label("+0", 11 if total else 10, Palette.GOLD if total else Palette.GOOD)
		row.add_child(n)
		counts.append([n, int(l[1]), "+", ""])
		ledger.add_child(row)
	box.add_child(ledger)
	# The level's bar, filling from where it stood to where it is now (round again on a level up).
	var xp_row := HBoxContainer.new()
	xp_row.alignment = BoxContainer.ALIGNMENT_CENTER
	xp_row.add_theme_constant_override("separation", 4)
	var before: Array = score.get("xp_before", [int(Save.data["level"]), int(Save.data["xp"])])
	var lv := UiBits.label(tr("Level %d") % int(before[0]), 10, Palette.DIM)
	xp_row.add_child(lv)
	var bar := Control.new()
	bar.custom_minimum_size = Vector2(120, 5)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.set_meta("k", float(before[1]) / Rules.xp_to_next(int(before[0])))
	bar.draw.connect(
		func() -> void:
			bar.draw_rect(Rect2(Vector2.ZERO, bar.size), Color(Palette.FRAME_DIM, 0.6))
			bar.draw_rect(Rect2(Vector2(1, 1), Vector2((bar.size.x - 2.0) * float(bar.get_meta("k")), 3)), Palette.GOLD)
	)
	xp_row.add_child(bar)
	box.add_child(xp_row)
	later.append(xp_row)
	xp_row.set_meta("fill", _fill_xp.bind(bar, lv, before))
	# The goals, the pace and what opened on the left; Odile's notes in a column beside them.
	var notes: Array = score["odile"]
	var middle := HBoxContainer.new()
	middle.add_theme_constant_override("separation", 6)
	box.add_child(middle)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 0)
	left.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	middle.add_child(left)
	var lines: Array = []
	var add_line := func(text: String, col: Color) -> void: lines.append([text, col, {}])
	# The spot's goals, each with its star (owner, 2026-12-08: the stars are the progress; a new one pops in).
	for g: Dictionary in score["goals"]:
		var col := Palette.GOLD if g["new"] else (Palette.INK if g["met"] else Palette.FRAME_DIM)
		lines.append([g["text"], col, g])
	var pace: Dictionary = score["pace"]
	if int(pace["after"]) > 0:
		var b := int(pace["before"])
		var a := int(pace["after"])
		var change := tr(" (up from %d).") % b if a > b and b > 0 else (tr(" (from %d).") % b if a < b else ".")
		add_line.call(tr("Your pace: %d words a minute%s") % [a, change], Palette.DIM)
	if score["opened"] != "":
		add_line.call(tr("%s is open.") % score["opened"], Palette.GOLD)
	if score.get("demo_end", false):
		add_line.call(tr("That's the end of the demo. More of Stillglass is on the way!"), Palette.GOLD)
	_note_w = _note_width(notes, lines)
	var left_w := LEFT_ALONE if notes.is_empty() else LEFT_BESIDE - (_note_w - NOTE_TEXT)
	var new_stars: Array[Control] = []
	for line: Array in lines:
		var goal: Dictionary = line[2]
		if goal.is_empty():
			var l := _line(line[0], line[1], left_w)
			left.add_child(l)
			later.append(l)
			continue
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 3)
		var star := _star(goal["met"])
		row.add_child(star)
		row.add_child(_line(line[0], line[1], left_w - STAR_W - 3.0))
		left.add_child(row)
		later.append(row)
		if goal["new"]:
			new_stars.append(star)
	if not notes.is_empty():
		var right := VBoxContainer.new()
		right.add_theme_constant_override("separation", 2)
		right.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		middle.add_child(right)
		right.add_child(_notes(notes, later))
	var level_up: Label = null
	if score.get("level_up", false):
		level_up = UiBits.label(tr(" Level %d! ") % int(Save.data["level"]), 11, Palette.SHADOW)
		var badge := PanelContainer.new()
		badge.theme_type_variation = "LevelBadge"
		badge.add_child(level_up)
		badge.modulate.a = 0.0
		head.add_child(badge)
		head.move_child(badge, 1)
	# The catch side by side, wrapping when the bucket is full, so the report fits the screen.
	var catches: Array = score["catch_list"]
	var bucket := HFlowContainer.new()
	bucket.alignment = FlowContainer.ALIGNMENT_CENTER
	bucket.add_theme_constant_override("h_separation", 8)
	if catches.is_empty():
		bucket.add_child(UiBits.label(tr("Nothing this time."), 10, Palette.DIM))
	# The same fish together ("Sardine x3"), so a full bucket keeps to one row; one of a kind shows its weight.
	var kinds := {}
	for c: Dictionary in catches:
		kinds.get_or_add(c["name"], []).append(c)
	for name: String in kinds:
		var same: Array = kinds[name]
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 3)
		line.add_child(UiBits.fish_icon(name))
		var what := (
			"%s  x%d" % [name, same.size()] if same.size() > 1 else "%s  %s" % [name, Fmt.lb(float(same[0]["lb"]))]
		)
		line.add_child(UiBits.label(what, 10, Palette.INK))
		# A first of its kind: new to the register, in gold, sparkling as it shows.
		if name in score.get("new_species", []):
			var tag := UiBits.label(tr("New!"), 10, Palette.GOLD)
			line.add_child(tag)
			new_stars.append(tag)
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
		back.add_child(btn)
		buttons.append(btn)
	box.add_child(bucket)
	later.append(back)
	box.add_child(back)
	for c in later:
		c.modulate.a = 0.0
	visible = true
	# Each number as wide as its final value from the start, so nothing beside it moves while it counts up.
	for c: Array in counts:
		var n: Label = c[0]
		var start := n.text
		n.text = "%s%d%s" % [c[2], c[1], c[3]]
		n.custom_minimum_size.x = n.get_combined_minimum_size().x
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		n.text = start
	await get_tree().process_frame
	reset_size()
	await get_tree().process_frame
	# Centered on the whole view (its layer sits on the picture's frame).
	var at := (Screen.safe_local().get_center() - size / 2.0).round()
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
	_pop_stars(new_stars, still)


## A goal's star (SpotMap's): gold once met, dim until then; a new one waits hidden to pop in (_pop_stars).
const STAR_W := 9.0


func _star(met: bool) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(STAR_W, 9)
	c.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	c.set_meta("met", met)
	c.draw.connect(
		func() -> void:
			var lit: bool = c.get_meta("met")
			for y in SpotMap.STAR.size():
				for x: int in SpotMap.STAR[y].length():
					if SpotMap.STAR[y][x] == "#":
						c.draw_rect(
							Rect2(Vector2(1 + x, 2 + y), Vector2.ONE),
							Palette.GOLD if lit else Color(UiTheme.FRAME, 0.45)
						)
			if c.has_meta("burst"):
				CatchFx.sparkles(c, Vector2(4.5, 5.5), float(c.get_meta("burst")), Palette.GOLD, 8, 10.0)
	)
	return c


## The goals newly met and the species new to the register, one after another once the rest is in: each pops in
## (small, a bit too big, settled) with a burst of sparkles and a chime (owner, 2026-12-08: a report to look
## forward to). With reduced motion they're simply there.
func _pop_stars(items: Array[Control], still: bool) -> void:
	if still:
		return
	for c in items:
		c.modulate.a = 0.0
	await get_tree().create_timer(0.5).timeout
	for c in items:
		if not visible:
			return
		c.modulate.a = 1.0
		c.pivot_offset = c.size / 2.0
		Sfx.play("pokeChime")
		var tw := create_tween()
		tw.tween_method(func(t: float) -> void: c.scale = Vector2.ONE * CatchFx.pop(t, 0.3), 0.0, 0.3, 0.3)
		tw.parallel().tween_method(
			func(t: float) -> void:
				c.set_meta("burst", t)
				c.queue_redraw(),
			0.0,
			1.0,
			0.6
		)
		await get_tree().create_timer(0.35).timeout


## The level's bar filling to where the XP is now: up to the end and round again for each level gained, the level
## beside it ticking up.
func _fill_xp(bar: Control, lv: Label, before: Array) -> void:
	var level := int(before[0])
	var now_level := int(Save.data["level"])
	var tw := create_tween()
	while level < now_level:
		tw.tween_method(func(k: float) -> void: _set_bar(bar, k), float(bar.get_meta("k")), 1.0, 0.45)
		var next := level + 1
		tw.tween_callback(
			func() -> void:
				lv.text = tr("Level %d") % next
				bar.set_meta("k", 0.0)
		)
		level += 1
	var to := float(Save.data["xp"]) / Rules.xp_to_next(now_level)
	tw.tween_method(
		func(k: float) -> void: _set_bar(bar, k),
		0.0 if now_level > int(before[0]) else float(bar.get_meta("k")),
		to,
		0.6
	)


func _set_bar(bar: Control, k: float) -> void:
	bar.set_meta("k", k)
	bar.queue_redraw()


## A line of the goals' column, wrapped at `w`.
func _line(text: String, col: Color, w: float) -> Label:
	var l := UiBits.label(text, 10, col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# (Wrapped lines as close as the lines above them.)
	l.add_theme_constant_override("line_spacing", 0)
	l.custom_minimum_size = Vector2(w, 0)
	return l


## How wide Odile's notes are: NOTE_TEXT, or wider or narrower (in steps of 8, the goals' column giving or taking
## the same) when that makes the taller of the two columns shorter, so the longest notes keep the report on screen.
func _note_width(notes: Array, lines: Array) -> float:
	if notes.is_empty():
		return NOTE_TEXT
	var measure := func(c: Control) -> float:
		add_child(c)
		var h := c.get_combined_minimum_size().y
		remove_child(c)
		c.free()
		return h
	var best := NOTE_TEXT
	var best_h := INF
	for w in range(int(NOTE_TEXT) - 16, int(NOTE_TEXT) + 65, 8):
		var tallest := 0.0
		for n: String in notes:
			tallest = maxf(tallest, measure.call(Odile.note(n, w)))
		var left := VBoxContainer.new()
		left.add_theme_constant_override("separation", 0)
		for line: Array in lines:
			left.add_child(_line(line[0], line[1], LEFT_BESIDE - (w - NOTE_TEXT)))
		var h := maxf(tallest, measure.call(left))
		# (Ties go to the width nearest NOTE_TEXT, the usual look.)
		if h < best_h or (h == best_h and absf(w - NOTE_TEXT) < absf(best - NOTE_TEXT)):
			best = w
			best_h = h
	return best


## Odile's notes one at a time, in a box as tall as the longest (so nothing moves when they change); a tap or a
## click shows the next (or Enter, with the focus on them: Up from the buttons), and "1 of 2" under them says
## there's more.
func _notes(notes: Array, later: Array) -> Control:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 1)
	var stack := MarginContainer.new()
	col.add_child(stack)
	var pages: Array[Control] = []
	for n: String in notes:
		var note := Odile.note(n, _note_w)
		note.modulate.a = 1.0 if pages.is_empty() else 0.0
		stack.add_child(note)
		pages.append(note)
	stack.set_meta("pop", pages[0].get_meta("pop"))
	later.append(stack)
	if pages.size() == 1:
		return col
	var count := UiBits.label(tr("%d of %d") % [1, pages.size()], 10, Palette.DIM)
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(count)
	later.append(count)
	for c in stack.find_children("*", "Control", true, false):
		(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.mouse_filter = Control.MOUSE_FILTER_STOP
	stack.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	stack.focus_mode = Control.FOCUS_ALL
	var at := [0]
	stack.gui_input.connect(
		func(e: InputEvent) -> void:
			var mb := e as InputEventMouseButton
			var click := mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT
			if not click and not e.is_action_pressed("ui_accept"):
				return
			stack.accept_event()
			var was: int = at[0]
			at[0] = (was + 1) % pages.size()
			Sfx.play("devTab")
			pages[was].modulate.a = 0.0
			pages[at[0]].modulate.a = 1.0
			pages[at[0]].get_meta("pop").call()
			count.text = tr("%d of %d") % [at[0] + 1, pages.size()]
			Announce.say(Odile.plain(notes[at[0]]))
	)
	return col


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
		if c.has_meta("fill"):
			c.get_meta("fill").call()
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
		# (Wrapped lines as close as the lines above them.)
		l.add_theme_constant_override("line_spacing", 0)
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
	card.position = (Screen.safe_local().get_center() - card.size / 2.0).round()
	keep.grab_focus()
