extends CanvasLayer
## The one fade between screens (PORT.md "Screen changes"): 0.25 s through ink, the change made at its darkest.
## Pages, the map and the dock use it; the opening, travel and trips keep their own moves. An autoload:
## `Ink.through(change)`.

const HALF := 0.125

## Whether a fade is running (another change asked for meanwhile happens at once, inside it).
var busy := false
var _veil: ColorRect


func _ready() -> void:
	layer = 110
	process_mode = Node.PROCESS_MODE_ALWAYS
	_veil = ColorRect.new()
	_veil.color = Color(Palette.SHADOW, 0.0)
	_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_veil)


## Fades to ink, calls `change`, fades back. Clicks are held off while it runs.
func through(change: Callable) -> void:
	if busy:
		change.call()
		return
	busy = true
	_veil.mouse_filter = Control.MOUSE_FILTER_STOP
	var tw := create_tween()
	tw.tween_property(_veil, "color:a", 1.0, HALF)
	tw.tween_callback(change)
	tw.tween_property(_veil, "color:a", 0.0, HALF)
	tw.tween_callback(
		func() -> void:
			busy = false
			_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	)


## The scene reloaded under full ink (Start over): already dark, `reload` is called, and the ink stays a few frames
## until the new scene has laid itself out (its buttons sit at the top left for a frame first), then lifts.
func reload_dark(reload: Callable) -> void:
	busy = true
	_veil.color.a = 1.0
	_veil.mouse_filter = Control.MOUSE_FILTER_STOP
	reload.call()
	for i in 6:
		await get_tree().process_frame
	var tw := create_tween()
	tw.tween_property(_veil, "color:a", 0.0, 0.4)
	tw.tween_callback(
		func() -> void:
			busy = false
			_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	)
