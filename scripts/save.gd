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
		# By input kind: {wpm, tuned, best, samples}; empty until the first tuning.
		"pace": {},
		# The opening (space, the landing) has played.
		"opened": false,
		# Odile's second call heard (the first is "hello" in notes_seen); calls to her since; a practice cast landed.
		"tutorial_done": false,
		"calls": 0,
		"practiced": false,
		# The spot fished last (its patches show on the lake).
		"spot": 0,
		"trips": 0,
		"fish_caught": 0,
		"keys_typed": 0,
		"best_wpm": 0,
		"money_earned": 0,
		# The newest trips first, at most 15: {at (unix seconds), spot, wpm, accuracy, fish, best, cleared}.
		"log": [],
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
		# Saves from before the opening was ported: anyone who has fished has been to the lake already.
		if not got.has("opened"):
			data["opened"] = int(data["trips"]) > 0 or data["pace"].has("key")
		# Saves from before Odile's calls were ported: anyone who has fished has heard them.
		if not got.has("tutorial_done") and (int(data["trips"]) > 0 or data["pace"].has("key")):
			data["tutorial_done"] = true
			if not "hello" in data["notes_seen"]:
				data["notes_seen"].append("hello")


func write() -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(data, "  "))


func reset() -> void:
	data = fresh()
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


## The pace for an input kind ("key"); START_PACE before any tuning.
func pace(kind := "key") -> int:
	return int(data["pace"].get(kind, {"wpm": START_PACE})["wpm"])


## Whether this input has been tuned.
func tuned(kind := "key") -> bool:
	# Saves from before the tuning have a pace entry without "tuned": those tune again.
	return data["pace"].get(kind, {}).has("tuned")


## A tuning's result into the save: the pace starts again from it (a retune moves it to the new result).
static func apply_tuning(save: Dictionary, result: Dictionary, kind := "key") -> void:
	var was: Dictionary = save["pace"].get(kind, {})
	var pace := int(result["pace"])
	save["pace"][kind] = {"wpm": pace, "tuned": pace, "best": maxi(int(was.get("best", 0)), pace), "samples": []}
