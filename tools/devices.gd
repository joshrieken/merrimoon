extends SceneTree
## Prints each DeviceSim device as "key width height": its view doubled (or as is when that's tall), the window
## size tools/shapes.sh gives it. Headless: Godot --headless --path . -s tools/devices.gd
@warning_ignore_start("untyped_declaration", "inferred_declaration", "unsafe_method_access", "unsafe_property_access")


func _initialize() -> void:
	var sim = load("res://scripts/device_sim.gd")
	for p in sim.PRESETS:
		var view: Vector2 = sim.view_of(p)
		var step := 2 if view.y * 2 <= 1000 else 1
		print("DEVICE %s %d %d" % [p["key"], int(view.x) * step, int(view.y) * step])
	quit()
