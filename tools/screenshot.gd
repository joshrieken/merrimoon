extends SceneTree


## Renders the main scene for half a second and saves one frame (320x180): SHOT=/path/out.png
## Godot --path . -s tools/screenshot.gd. Needs a window (not --headless, which draws nothing; add --disable-vsync
## --audio-driver Dummy --position 9000,9000: silent, off the screen).
func _initialize() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	main.set("pause_on_blur", false)
	root.add_child(main)
	for i in 30:
		await process_frame
	# Its own settings file: a run never changes the owner's (volumes, keys, colors).
	root.get_node("Settings").path = "user://tool_settings.cfg"
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		OS.get_environment("SHOT") if OS.has_environment("SHOT") else "user://shot.png"
	)
	quit()
