class_name DebugOverlay
extends CanvasLayer
## F1 in a debug build: the frame rate, the screen's state, the spot and the save's main numbers, top right.
## Not added at all in a release build.

var main: Node
var _label: Label


func _init(owner_main: Node) -> void:
	main = owner_main
	layer = 50
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	_label = Label.new()
	_label.theme = UiTheme.make()
	_label.add_theme_font_size_override("font_size", 10)
	_label.add_theme_color_override("font_shadow_color", Color.BLACK)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_label.position = Vector2(180, 2)
	_label.size = Vector2(136, 60)
	add_child(_label)


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F1:
		visible = not visible
		get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	if not visible:
		return
	var d: Dictionary = Save.data
	_label.text = (
		"%d fps\n%s  spot %d\ntrips %d  $%d  lv %d\npace %d wpm"
		% [
			Engine.get_frames_per_second(),
			main.State.keys()[main.state],
			int(d["spot"]),
			int(d["trips"]),
			int(d["gold"]),
			int(d["level"]),
			Save.pace()
		]
	)
