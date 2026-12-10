extends CanvasLayer
## The CRT filter (owner, 2026-12-08): shaders/crt.gdshader over the whole picture, the mouse pointer above it
## (Cursors, layer 128). Settings.crt: off, soft or strong. An autoload. Tools and tests run without it unless
## CRT is set in their environment.

const STRENGTH := {"soft": 0.5, "strong": 1.0}

var _rect := ColorRect.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 127
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/crt.gdshader")
	_rect.material = m
	add_child(_rect)


func _process(_delta: float) -> void:
	var mode := Settings.crt
	if Settings.scripted and not OS.has_environment("CRT"):
		mode = "off"
	_rect.visible = mode != "off"
	if not _rect.visible:
		return
	# Covering the whole window, whatever the view's offset.
	var r := get_viewport().get_visible_rect()
	_rect.position = r.position
	_rect.size = r.size
	var m := _rect.material as ShaderMaterial
	var xf := get_viewport().get_final_transform()
	m.set_shader_parameter("scale_px", xf.x.x)
	# (The picture's own top left, Screen.frame's in the view, carried into the window.)
	m.set_shader_parameter("origin_px", xf * Screen.frame.position)
	m.set_shader_parameter("win_px", float(get_tree().root.size.x))
	m.set_shader_parameter("strength", STRENGTH[mode])
