class_name RestCard
extends Control
## Resting on the ark (docs/DESIGN.md, days and slots; built 2026-12-09): poking the ark at home asks whether to
## rest (`ask`); resting ends the day (Days.rest). Each new morning, rested or dozed off past the small hours, a
## card sums up the day before (`morning`). Over the whole view, blocking the lake under it; Esc or Not yet closes.

var _panel: PanelContainer
var _box: VBoxContainer


## Asks to rest, over the lake.
static func ask(main: Node) -> void:
	var c := RestCard.new()
	(main.get("_ui") as Control).add_child(c)
	c._title(c.tr("Rest on the ark?"))
	c._line(c.tr("%s. Tomorrow starts in the morning.") % Days.label(), Palette.DIM)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 6)
	var rest := c._button(c.tr("Rest"), row)
	rest.theme_type_variation = "MainButton"
	rest.pressed.connect(
		func() -> void:
			c.queue_free()
			Days.rest()
	)
	c._button(c.tr("Not yet"), row).pressed.connect(c.queue_free)
	c._box.add_child(row)
	c._show(rest)


## The day before, summed up, as the next morning begins (Days.new_day).
static func morning(dozed: bool, summary: Dictionary, main: Node) -> void:
	var c := RestCard.new()
	(main.get("_ui") as Control).add_child(c)
	c._title(c.tr("Day %d") % Days.day())
	if dozed:
		c._line(c.tr("You dozed off on the pier and woke up on the ark."), Palette.DIM)
	var fish := int(summary["fish"])
	var coins := int(summary["coins"])
	c._line(
		c.tr("Yesterday: %s, %s.") % [c.tr("1 fish") if fish == 1 else c.tr("%d fish") % fish, Fmt.coins(coins)],
		Palette.INK
	)
	var b := c._button(c.tr("Morning"), c._box)
	b.pressed.connect(c.queue_free)
	c._show(b)


func _init() -> void:
	# (The day's clock stops while it's up: Days.HOLDS.)
	add_to_group(Days.HOLDS)
	mouse_filter = Control.MOUSE_FILTER_STOP
	Screen.cover(self)
	_panel = PanelContainer.new()
	add_child(_panel)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 3)
	_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_panel.add_child(_box)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		queue_free()


func _title(t: String) -> void:
	_line(t, Palette.GOLD, 11)


func _line(t: String, c: Color, size := 10) -> void:
	var l := UiBits.label(t, size, c)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_box.add_child(l)


func _button(t: String, into: Container) -> Button:
	var b := Button.new()
	b.text = t
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	into.add_child(b)
	return b


func _show(focus: Button) -> void:
	await get_tree().process_frame
	_panel.reset_size()
	# Centered on the picture (this control covers the whole view, so it starts left of and above the picture).
	_panel.position = ((Vector2(320, 180) - _panel.size) / 2.0).round() - position
	focus.grab_focus()
	UiBits.fade_in(_panel)
