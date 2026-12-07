extends Node
## The save, on the device (user://save.json, versioned JSON): the same fields as the prototype's `anglers` row
## (docs/PORT.md). An autoload: `Save.data`, `Save.write()`. Tests point `path` elsewhere and call reset().

const VERSION := 1
## The pace before any tuning (the tuning comes with the demo; PORT.md).
const START_PACE := 30

var path := "user://save.json"
var data: Dictionary = {}


func _init() -> void:
	load_save()


static func fresh() -> Dictionary:
	return {
		"version": VERSION,
		"gold": 0,
		"level": 1,
		"xp": 0,
		"upgrades": {},
		"inventory": {},
		"permits": [0],
		"collection": [],
		"stars": {},
		"read": {},
		"notes_seen": [],
		"pace": {"key": {"wpm": START_PACE, "best": START_PACE, "samples": []}},
		"trips": 0,
		"fish_caught": 0,
		"keys_typed": 0,
		"best_wpm": 0,
	}


func load_save() -> void:
	data = fresh()
	if not FileAccess.file_exists(path):
		return
	var got = JSON.parse_string(FileAccess.get_file_as_string(path))
	if got is Dictionary:
		# Newer fields come in with their defaults; numbers come back as floats from JSON, so counters are int()ed
		# where they're read.
		data.merge(got, true)


func write() -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(data, "  "))


func reset() -> void:
	data = fresh()
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


## The pace for an input kind ("key").
func pace(kind := "key") -> int:
	return int(data["pace"].get(kind, {"wpm": START_PACE})["wpm"])
