class_name ScreenWindow
extends CanvasLayer
## A page over the lake (the prototype's titled pages: `Layouts.app` with `title`): the lake dimmed behind, the
## title and an x back to the lake at the top (Esc does it too), and the page below in a panel that scrolls.
## The shop, the bag and the logbook fill `body` in `build()`, and call `refresh()` after a change.

signal closed

const GOLD := Palette.GOLD
const INK := Palette.INK
const DIM := Palette.DIM
const GOOD := Palette.GOOD

var title := ""
var body: VBoxContainer
var _ui: Control
var _scroll: ScrollContainer


func _init(page_title: String) -> void:
	title = page_title
	layer = 4


func _ready() -> void:
	_ui = Control.new()
	_ui.theme = UiTheme.make()
	_ui.size = Vector2(320, 180)
	add_child(_ui)
	Screen.attach(self)
	var veil := ColorRect.new()
	veil.color = Color(Palette.VEIL, 0.45)
	_ui.add_child(veil)
	Screen.cover(veil)
	var head := Label.new()
	head.text = title
	head.add_theme_font_size_override("font_size", 16)
	head.add_theme_color_override("font_shadow_color", Palette.SHADOW)
	head.add_theme_constant_override("shadow_offset_x", 1)
	head.add_theme_constant_override("shadow_offset_y", 1)
	# Under the purse, as the prototype's page title sits under its top row.
	_ui.add_child(head)
	var x := Button.new()
	x.text = "x"
	x.tooltip_text = "Back to the lake (Esc)"
	x.focus_mode = Control.FOCUS_NONE
	x.pressed.connect(close)
	_ui.add_child(x)
	var panel := PanelContainer.new()
	_ui.add_child(panel)
	# The whole safe area: the title under the purse, x in the top right corner, the list down to just over the dock
	# (a bigger screen shows more of it before it scrolls).
	Screen.follow(
		panel,
		func() -> void:
			var r := Screen.safe_local()
			head.position = r.position + Vector2(10, 12)
			x.position = Vector2(r.end.x - 20, r.position.y + 15)
			panel.position = r.position + Vector2(10, 31)
			panel.size = r.size - Vector2(20, 31 + 28)
	)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(_scroll)
	body = VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 3)
	_scroll.add_child(body)
	refresh()
	Sfx.play("devOpen")


## Builds the page again from the save (after a purchase or a sale), keeping the scroll and the focus's place.
## A row that just changed lights up and settles (style.css bump-sm; the list lays its rows out, so it brightens
## rather than grows).
static func bump(row: Control) -> void:
	row.modulate = Color(1.3, 1.3, 1.3)
	row.create_tween().tween_property(row, "modulate", Color.WHITE, 0.4).set_trans(Tween.TRANS_QUINT).set_ease(
		Tween.EASE_OUT
	)


func refresh() -> void:
	var at := _scroll.scroll_vertical
	var focused := -1
	var buttons := _buttons()
	for i in buttons.size():
		if buttons[i].has_focus():
			focused = i
	for c in body.get_children():
		body.remove_child(c)
		c.queue_free()
	build()
	# At once (the scrollbar keeps its range until the list is laid out, so it isn't clamped) and again once laid
	# out: never a frame at the top.
	_scroll.scroll_vertical = at
	await get_tree().process_frame
	_scroll.scroll_vertical = at
	buttons = _buttons()
	if not buttons.is_empty():
		buttons[clampi(focused, 0, buttons.size() - 1)].grab_focus()


func _buttons() -> Array:
	return body.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return not b.disabled)


## Gives each control the width of the widest (a column of prices or counts lines up, and one whose text changes
## doesn't push its row about). Call once they're in `body`.
static func even_widths(nodes: Array) -> void:
	var w := 0.0
	for n: Control in nodes:
		w = maxf(w, n.get_combined_minimum_size().x)
	for n: Control in nodes:
		n.custom_minimum_size.x = w


## The page's contents, added to `body`.
func build() -> void:
	pass


func close() -> void:
	if Ink.busy:
		return
	Sfx.play("devClose")
	Ink.through(
		func() -> void:
			closed.emit()
			queue_free()
	)


# --- pieces for the pages -------------------------------------------------------------------------------


func heading(text: String) -> Label:
	var l := label(text, 11, GOLD)
	body.add_child(l)
	return l


func label(text: String, size := 10, color := INK) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


func wrapped(text: String, color := DIM) -> Label:
	var l := label(text, 10, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(280, 0)
	return l


## A fish's picture, dark when it hasn't been caught.
func fish_icon(name: String, known := true) -> TextureRect:
	var t := TextureRect.new()
	t.texture = load("res://art/fish/%s.png" % name)
	t.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	t.custom_minimum_size = Vector2(16, 12)
	t.modulate = Color.WHITE if known else Color(Palette.UNKNOWN_DIM, 0.75)
	t.tooltip_text = name if known else tr("Not caught yet")
	return t


## A thin line between sections.
func rule() -> void:
	var r := ColorRect.new()
	r.color = Color(UiTheme.FRAME, 0.18)
	r.custom_minimum_size = Vector2(0, 1)
	body.add_child(r)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		close()
