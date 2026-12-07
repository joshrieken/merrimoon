class_name Tuning
extends PanelContainer
## Tuning the reel (WORLDS.md), as the prototype's TuneLive and Tune hook do it: half a minute of typing Odile's
## galley notes at a normal speed, timed from the first key, sets the pace. Before the first trip, and again
## whenever the angler likes. Emits `closed` when they go fishing.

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


func _init() -> void:
	position = Vector2(8, 6)
	custom_minimum_size = Vector2(304, 0)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	add_child(v)
	_odile = RichTextLabel.new()
	_odile.bbcode_enabled = true
	_odile.fit_content = true
	_odile.custom_minimum_size = Vector2(296, 0)
	_odile.add_theme_font_size_override("normal_font_size", 10)
	v.add_child(_odile)

	_typing = VBoxContainer.new()
	var bar := HBoxContainer.new()
	_clock = ProgressBar.new()
	_clock.show_percentage = false
	_clock.custom_minimum_size = Vector2(60, 4)
	_clock.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_clock.max_value = Rules.TUNING_MS
	var bg := StyleBoxFlat.new()
	bg.bg_color = Palette.WINDOW
	var fill := StyleBoxFlat.new()
	fill.bg_color = C_GOLD
	_clock.add_theme_stylebox_override("background", bg)
	_clock.add_theme_stylebox_override("fill", fill)
	bar.add_child(_clock)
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
	_go.pressed.connect(func():
		Sfx.play("click")
		closed.emit())
	_buttons.add_child(_go)
	var again := Button.new()
	again.text = "Tune again"
	again.pressed.connect(func():
		Sfx.play("click")
		start())
	_buttons.add_child(again)
	v.add_child(_buttons)


## A fresh tuning: Odile's ask, the notes shuffled, the clock waiting for the first key.
func start(short := false) -> void:
	visible = true
	text = Rules.tuning_text()
	index = 0
	keys = 0
	errors = 0
	timing = false
	done = false
	_clock.value = 0
	_hint.text = "The clock starts on your first key."
	_typing.visible = true
	_buttons.visible = false
	var ask := "Type what I send you for half a minute at your normal speed and I'll tune your reel to your hands. Nothing bites while I'm tuning; I put a sign on the water."
	if short:
		ask = "I didn't catch enough of that to tell. Give it another go? I won't write that one down."
	elif Save.tuned():
		ask = "Type what I send you for half a minute at your normal speed and I'll reset your pace to it."
	_say(ask)
	_paint()


func _say(line: String) -> void:
	_odile.text = "[color=#%s]Odile[/color]  %s" % [C_GOLD.to_html(false), line]


func _process(delta: float) -> void:
	if done or not timing:
		return
	elapsed_ms += delta * 1000.0
	_clock.value = elapsed_ms
	if elapsed_ms >= Rules.TUNING_MS:
		_finish()


func _input(event: InputEvent) -> void:
	if done or not visible or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var code: int = event.unicode
	if code < 32:
		return
	get_viewport().set_input_as_handled()
	if not timing:
		timing = true
		elapsed_ms = 0.0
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
	_say("%d words a minute, %d%% clean. The egg timer's impressed. I've set your reel a little under that, at %d, to start you off gently, and I'll nudge it up as you get quicker. Clean, quick typing brings up the bigger, rarer fish, and those sell for more." % [r["wpm"], r["accuracy"], r["pace"]])
	_go.grab_focus.call_deferred()


## The notes with the typed part dimmed and the next letter lit, scrolled so its line is the second one showing.
func _paint() -> void:
	var slip := _slip_ms >= 0 and Time.get_ticks_msec() - _slip_ms < 400
	var out := ""
	for i in text.length():
		var ch := text[i].replace("[", "[lb]")
		if i == index:
			out += "[bgcolor=#%s][color=#%s]%s[/color][/bgcolor]" % [(C_BAD if slip else C_GOLD).to_html(false), (Palette.INK if slip else C_INK).to_html(false), ch]
		else:
			out += "[color=#%s]%s[/color]" % [(C_DONE if i < index else C_REST).to_html(false), ch]
	_water.text = out
	_scroll.call_deferred()


func _scroll() -> void:
	var line := _water.get_character_line(mini(index, text.length() - 1))
	_water.scroll_to_line(maxi(0, line - 1))
