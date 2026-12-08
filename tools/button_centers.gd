extends SceneTree
## Renders every button style with "HAH" at text sizes 10 and 11 on gray (T=dir: saves T/b.png, VARS="Button
## CommButton ..." the styles), printing each one's top and height, to check the words sit in the middle of the
## face (rows 1 to h-4: under the outline and lit row, above the two shade rows). Use with --resolution 640x360.
@warning_ignore_start("untyped_declaration", "inferred_declaration", "unsafe_method_access", "unsafe_property_access")


func _initialize() -> void:
	await process_frame
	var bg := ColorRect.new()
	bg.color = Color(0.5, 0.5, 0.5)
	bg.size = Vector2(2000, 2000)
	root.add_child(bg)
	var ui := Control.new()
	ui.theme = load("res://ui/theme.tres")
	root.add_child(ui)
	var vars = OS.get_environment("VARS").split(" ", false)
	var y := 2
	for v in vars:
		for fs in [10, 11]:
			var b := Button.new()
			b.text = "HAH"
			b.theme_type_variation = "" if v == "Button" else v
			b.add_theme_font_size_override("font_size", fs)
			b.focus_mode = Control.FOCUS_NONE
			ui.add_child(b)
			b.position = Vector2(4, y)
			b.size = b.get_combined_minimum_size()
			print("btn ", v, " ", fs, " y=", y, " h=", b.size.y)
			y += int(b.size.y) + 3
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(OS.get_environment("T") + "/b.png")
	quit()
