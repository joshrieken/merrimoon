class_name BugReport
## What a playtester pastes when something goes wrong: the game's version, the device, the screen, where the save
## is at, the settings, and the end of the game's log. Copied from the pause menu ("Copy a bug report"); it goes
## only where the player pastes it. The home folder is written as ~, so the player's name doesn't go with it.


## The game's version (project.godot application/config/version).
static func version() -> String:
	return str(ProjectSettings.get_setting("application/config/version", "0.0.0"))


static func text(log_lines := 40) -> String:
	var d: Dictionary = Save.data
	var out: PackedStringArray = [
		(
			"Merrimoon %s (%s build, Godot %s)"
			% [version(), "debug" if OS.is_debug_build() else "release", Engine.get_version_info()["string"]]
		),
		(
			"Device: %s %s, %s, %s"
			% [OS.get_name(), OS.get_version(), OS.get_model_name(), RenderingServer.get_video_adapter_name()]
		),
		(
			"Screen: window %s, view %s%s%s"
			% [
				DisplayServer.window_get_size(),
				Screen.size,
				", upright" if Screen.portrait else "",
				", touch" if DisplayServer.is_touchscreen_available() else ""
			]
		),
		(
			"Save: v%d, %d trips, spot %d, level %d, %d fish, tuned %s"
			% [
				int(d.get("version", 0)),
				int(d.get("trips", 0)),
				int(d.get("spot", 0)),
				int(d.get("level", 1)),
				int(d.get("fish_caught", 0)),
				Save.tuned()
			]
		),
		(
			"Settings: motion %s, text %s, pull %d%%, safe colors %s, music %s"
			% [Settings.motion, Settings.text_speed, Settings.pull, Settings.safe_colors, Settings.music_on]
		),
	]
	var path := "user://logs/godot.log"
	if FileAccess.file_exists(path):
		var lines := FileAccess.get_file_as_string(path).strip_edges().split("\n")
		out.append("Log (last %d lines):" % mini(log_lines, lines.size()))
		out.append_array(lines.slice(maxi(0, lines.size() - log_lines)))
	var home := OS.get_environment("HOME")
	var all := "\n".join(out)
	return all.replace(home, "~") if home.length() > 1 else all
