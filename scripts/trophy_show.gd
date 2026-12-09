class_name TrophyShow
extends CanvasLayer
## A planet's trophy landed for the first time (owner, 2026-12-08: the Stillfin is the end of Stillglass, a big
## moment rather than an ordinary report): the lake dimmed, gold rays turning slowly behind the fish shown big (its
## art at four times, whole pixels), its name, "Trophy" and its weight, sparkles bursting now and then, the
## legendary jingle. A key or a click after a moment lets it fade, then `then` runs (Odile's call). `play()` makes
## and adds it.

const SCALE := 4.0
var _fish: Dictionary
var _then: Callable
var _t := 0.0
var _ready_at := 1.4
var _leaving := false
var _ui: Control
var _rays: Control


## A fish landed: if it's this spot's trophy and its call hasn't been heard, main keeps it for after the report.
static func note_landed(main: Node, fish: Dictionary) -> void:
	var name := String(fish["name"])
	if name == main.get("spot").get("trophy") and not name.to_lower() in Save.data["notes_seen"]:
		main.set("_trophy", fish)


## After the report: main's `_trophy` (set when a planet's trophy is landed for the first time) shown, then her
## call for it (odile.json home.<trophy>); true if it's showing.
static func after_report(main: Node) -> bool:
	var fish: Dictionary = main.get("_trophy")
	if fish.is_empty():
		return false
	main.set("_trophy", {})
	play(main, fish, Callable(main, "_start_call").bind(String(fish["name"]).to_lower()))
	return true


static func play(main: Node, fish: Dictionary, then: Callable) -> void:
	var s := TrophyShow.new()
	s._fish = fish
	s._then = then
	main.add_child(s)


func _ready() -> void:
	layer = 7
	_ui = Control.new()
	_ui.theme = UiTheme.make()
	_ui.size = Vector2(320, 180)
	_ui.mouse_filter = Control.MOUSE_FILTER_STOP
	_ui.gui_input.connect(_on_click)
	add_child(_ui)
	Screen.attach(self)
	var veil := ColorRect.new()
	veil.color = Color(Palette.SHADOW, 0.78)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(veil)
	Screen.cover(veil)
	_rays = Control.new()
	_rays.size = Vector2(320, 180)
	_rays.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rays.draw.connect(_draw_rays)
	_ui.add_child(_rays)
	var name := String(_fish.get("name", ""))
	var art := TextureRect.new()
	var path := "res://art/fish/%s.png" % name
	if ResourceLoader.exists(path):
		art.texture = load(path)
	art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	art.stretch_mode = TextureRect.STRETCH_SCALE
	art.size = Vector2(16, 12) * SCALE
	art.position = (Vector2(160, 70) - art.size / 2.0).round()
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(art)
	var title := UiBits.label(tr("The %s") % name, 16, Palette.GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.size = Vector2(320, 18)
	title.position = Vector2(0, 104)
	_ui.add_child(title)
	var sub := UiBits.label("%s  %s" % [tr("Trophy"), Fmt.lb(float(_fish.get("lb", 0.0)))], 11, Palette.CREAM)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.size = Vector2(320, 14)
	sub.position = Vector2(0, 124)
	_ui.add_child(sub)
	_ui.modulate.a = 0.0
	create_tween().tween_property(_ui, "modulate:a", 1.0, 0.6)
	Sfx.play("legendary", 0.3)
	Announce.say(tr("Trophy: the %s, %s pounds.") % [name, _fish.get("lb", 0)])


func _process(delta: float) -> void:
	_t += delta
	_rays.queue_redraw()


## Gold rays turning slowly round the fish, sparkles bursting off it now and then.
func _draw_rays() -> void:
	var at := Vector2(160, 70)
	var turn := _t * 0.25 if Settings.motion_ok() else 0.0
	for i in 12:
		var a := turn + i * TAU / 12.0
		var tip := at + Vector2(cos(a), sin(a)) * 90.0
		var side := Vector2(-sin(a), cos(a)) * 9.0
		_rays.draw_colored_polygon(PackedVector2Array([at, tip + side, tip - side]), Color(Palette.GOLD, 0.07))
	var k := fmod(_t, 1.6) / 1.6
	CatchFx.sparkles(_rays, at, k, Palette.GOLD, 10, 34.0)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		get_viewport().set_input_as_handled()
		_continue()


## (Clicks land on the overlay, which keeps them off the lake.)
func _on_click(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		_continue()


func _continue() -> void:
	if _leaving or _t < _ready_at:
		return
	_leaving = true
	Sfx.play("click")
	var tw := create_tween()
	tw.tween_property(_ui, "modulate:a", 0.0, 0.5)
	tw.tween_callback(
		func() -> void:
			queue_free()
			_then.call()
	)
