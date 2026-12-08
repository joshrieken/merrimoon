class_name Tuning
extends PanelContainer
## Tuning the reel (WORLDS.md), as the prototype's TuneLive and Tune hook do it: twenty seconds (owner,
## 2026-12-08; the prototype's was 30) of typing Odile's galley notes at a normal speed, timed from the first key,
## sets the pace. Before the first trip, and again whenever the angler likes. Emits `closed` when they go fishing.

signal closed

const C_REST := Palette.FRAME
const C_DONE := Palette.FRAME_DIM
const C_GOLD := Palette.GOLD
const C_INK := Palette.SHADOW
const C_BAD := Palette.BAD
const LINE_H := 11

var text := ""
var index := 0
var keys := 0
var errors := 0
## Time typed so far, counted in _process so it stops while the game is paused.
var elapsed_ms := 0.0
var timing := false
var done := true
var _slip_ms := -1
var _odile: RichTextLabel
var _clock: ProgressBar
var _hint: Label
var _water: RichTextLabel
var _typing: Control
var _buttons: HBoxContainer
var _go: Button
var _left: Label
var _said: HBoxContainer
var _face: OdileFace
## Seconds left in which keys still go nowhere after the notes end (owner, 2026-12-08: still typing, a key pressed
## Go fishing and dismissed what came next).
var _cool := 0.0


func _init() -> void:
	custom_minimum_size = Vector2(304, 0)
	# Over the sky; on a portrait screen, under the picture.
	Screen.follow(self, func() -> void: position = Screen.under_at(304) if Screen.portrait else Vector2(8, 6))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	add_child(v)
	# Her face beside what she says, framed as on a call (comm.gd).
	_said = HBoxContainer.new()
	_said.add_theme_constant_override("separation", 6)
	var frame := Panel.new()
	frame.theme_type_variation = "CommFrame"
	frame.custom_minimum_size = Vector2(26, 26)
	frame.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_face = OdileFace.new(1)
	_face.position = Vector2(1, 1)
	frame.add_child(_face)
	_said.add_child(frame)
	_odile = RichTextLabel.new()
	_odile.bbcode_enabled = true
	_odile.fit_content = true
	_odile.custom_minimum_size = Vector2(264, 0)
	_odile.add_theme_font_size_override("normal_font_size", 10)
	_said.add_child(_odile)
	v.add_child(_said)

	_typing = VBoxContainer.new()
	var bar := HBoxContainer.new()
	# The clock (owner, 2026-12-08: show progress better): a block for each second across the box, lit as they go,
	# and the seconds left beside it.
	_clock = ProgressBar.new()
	_clock.show_percentage = false
	_clock.custom_minimum_size = Vector2(0, 5)
	_clock.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_clock.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_clock.max_value = Rules.TUNING_MS
	_clock.theme_type_variation = "TuningClock"
	_clock.draw.connect(
		func() -> void:
			# The seconds marked off: a gap between each block.
			var n := Rules.TUNING_MS / 1000
			for i in range(1, n):
				_clock.draw_rect(Rect2(roundf(_clock.size.x * i / n), 0, 1, _clock.size.y), Palette.WINDOW_DEEP)
	)
	bar.add_child(_clock)
	_left = Label.new()
	_left.add_theme_font_size_override("font_size", 10)
	_left.add_theme_color_override("font_color", Palette.GOLD)
	_left.custom_minimum_size = Vector2(18, 0)
	_left.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	bar.add_child(_left)
	_hint = Label.new()
	_hint.add_theme_font_size_override("font_size", 10)
	_hint.add_theme_color_override("font_color", Palette.DIM)
	bar.add_child(_hint)
	_typing.add_child(bar)
	_water = RichTextLabel.new()
	_water.bbcode_enabled = true
	_water.scroll_active = false
	_water.custom_minimum_size = Vector2(296, LINE_H * 3 + 2)
	_water.add_theme_font_override("normal_font", UiTheme.font())
	_water.add_theme_font_size_override("normal_font_size", 11)
	_typing.add_child(_water)
	v.add_child(_typing)

	_buttons = HBoxContainer.new()
	_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	_go = Button.new()
	_go.text = "Go fishing"
	_go.pressed.connect(
		func() -> void:
			Sfx.play("click")
			closed.emit()
	)
	_buttons.add_child(_go)
	var again := Button.new()
	again.text = "Tune again"
	again.pressed.connect(
		func() -> void:
			Sfx.play("click")
			start()
	)
	_buttons.add_child(again)
	v.add_child(_buttons)


## A fresh tuning: Odile's ask, the notes shuffled, the clock waiting for the first key.
func start(short := false) -> void:
	if not visible:
		UiBits.fade_in(self)
	visible = true
	text = Rules.tuning_text()
	index = 0
	keys = 0
	errors = 0
	timing = false
	done = false
	_clock.value = 0
	_left.text = "%ds" % (Rules.TUNING_MS / 1000)
	_hint.text = "The clock starts on your first key."
	Announce.say(tr("Type the passage. The clock starts on your first key and runs for 20 seconds."))
	_typing.visible = true
	_buttons.visible = false
	_said.visible = true
	var said: Dictionary = GameData.odile["tuning"]
	var ask: String = said["ask"]
	if short:
		ask = said["short"]
	elif Save.tuned():
		ask = said["again"]
	_say(ask)
	_paint()


func _say(line: String) -> void:
	_odile.text = tr("[color=#%s]Odile[/color]  %s") % [C_GOLD.to_html(false), line]
	UiBits.type_in(_odile, _face)


func _process(delta: float) -> void:
	if _cool > 0.0:
		_cool -= delta
		if _cool <= 0.0:
			for b: Button in [_go, _buttons.get_child(1) as Button]:
				b.disabled = false
			_go.grab_focus()
	if done or not timing:
		return
	elapsed_ms += delta * 1000.0
	# Whole seconds, so each block lights in one go.
	_clock.value = floorf(elapsed_ms / 1000.0 + 1.0) * 1000.0
	_left.text = "%ds" % ceili((Rules.TUNING_MS - elapsed_ms) / 1000.0)
	if elapsed_ms >= Rules.TUNING_MS:
		_finish()


func _input(event: InputEvent) -> void:
	if done and _cool > 0.0 and event is InputEventKey:
		get_viewport().set_input_as_handled()
		return
	if done or not visible or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var code: int = event.unicode
	if code < 32:
		return
	get_viewport().set_input_as_handled()
	if not timing:
		timing = true
		elapsed_ms = 0.0
		# Sideways with a phone's keyboard up there's room only for the notes: her ask (read by now) goes.
		_said.visible = Screen.portrait or Screen.keyboard <= 0.0
		reset_size.call_deferred()
		_hint.text = "Keep going: normal speed."
	if char(code) == text[index]:
		index += 1
		keys += 1
	else:
		errors += 1
		_slip_ms = Time.get_ticks_msec()
		Sfx.play("miss")
	_paint()
	if index >= text.length():
		_finish()


func _finish() -> void:
	done = true
	var ms := maxi(Rules.TUNING_MS, int(elapsed_ms))
	var r := Rules.tune_result(keys, errors, ms)
	if r.is_empty():
		start(true)
		return
	Sfx.play("cleared")
	Save.apply_tuning(Save.data, r)
	Save.write()
	_typing.visible = false
	_buttons.visible = true
	_said.visible = true
	reset_size()
	_say(String(GameData.odile["tuning"]["result"]) % [r["wpm"], r["accuracy"], r["pace"]])
	_cool = 1.2
	for b: Button in [_go, _buttons.get_child(1) as Button]:
		b.disabled = true


## The notes with the typed part dimmed and the next letter lit, scrolled so its line is the second one showing.
func _paint() -> void:
	var slip := _slip_ms >= 0 and Time.get_ticks_msec() - _slip_ms < 400
	var out := UiBits.typed_markup(text, index, slip, C_DONE, C_REST)
	_water.text = out
	_scroll.call_deferred()


func _scroll() -> void:
	var line := _water.get_character_line(mini(index, text.length() - 1))
	_water.scroll_to_line(maxi(0, line - 1))
