extends Node
## The save, on the device (user://save.json, versioned JSON): the same fields as the prototype's `anglers` row
## (docs/PORT.md). An autoload: `Save.data`, `Save.write()`. Tests point `path` elsewhere and call reset().
## Written to a temp file, then renamed over the save, the last three kept as save.json.1-3; a save that won't
## read falls back to the newest backup that does. Older versions are brought up to date by `migrations`, in
## order, each taking the save from its index + 1 to the next.

const VERSION := 4
## Saves older than this start over (owner, 2026-12-10: the time of day moved to a real-time clock and the game
## starts again from the beginning: "wipe everyone's saves"). The old file is kept beside it as save.json.wiped.
const WIPED_BEFORE := 4
const BACKUPS := 3
## The pace before any tuning (the tuning comes with the demo; PORT.md).
const START_PACE := 30

## Run with a script (`-s`: tests, tools/*.gd, film scripts) or for a few frames (`--quit-after`: the checks) it
## is a file of its own, as Settings' is, emptied at launch: a run must never read or change the owner's save
## (2026-12-09: the Days tests wrote a fresh save, at night, over it on every check).
const TOOL_PATH := "user://tool_save.json"
var scripted := Array(OS.get_cmdline_args()).any(
	func(a: String) -> bool: return a in ["-s", "--script", "--quit-after"]
)
var path := TOOL_PATH if scripted else "user://save.json"
var data: Dictionary = {}


func _init() -> void:
	if scripted:
		for p: String in [path] + range(1, BACKUPS + 1).map(func(i: int) -> String: return "%s.%d" % [path, i]):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	load_save()


static func fresh() -> Dictionary:
	return {
		"version": VERSION,
		"gold": 0,
		"level": 1,
		"xp": 0,
		"upgrades": {},
		# The shuttle look flown, and the looks bought (those that come with a level are open once it's reached).
		"shuttle": "patchwork",
		"shuttles": [],
		# The Moonpager's apps installed (Device.APPS ids).
		"apps": [],
		# Odile has said how to install an app (the first time the Apps page had one waiting).
		"apps_told": false,
		# The tackle box opened with Odile's code (it's locked until then).
		"tackle_open": false,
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
		# The day ("YYYY-MM-DD") of the last secret cast ("cast" typed at home pays once a day).
		"last_secret_cast": "",
		# The spot fished last (its patches show on the lake).
		"spot": 0,
		"trips": 0,
		"fish_caught": 0,
		"keys_typed": 0,
		"best_wpm": 0,
		"money_earned": 0,
		# The day (from 1) and the hour (Days: from 6:30, past 24 after midnight), whether the angler dozed off
		# last night, and the counts at the day's start (for its summary).
		"day": 1,
		"hour": 6.5,
		"tired": false,
		"day_start": {},
		# The newest trips first, at most 15: {at (unix seconds), spot, wpm, accuracy, fish, best, cleared}.
		"log": [],
	}


func load_save() -> void:
	data = fresh()
	for p: String in [path] + range(1, BACKUPS + 1).map(func(i: int) -> String: return "%s.%d" % [path, i]):
		if not FileAccess.file_exists(p):
			continue
		# JSON.new().parse (not parse_string) so a broken file is quietly passed over for its backup.
		var json := JSON.new()
		if json.parse(FileAccess.get_file_as_string(p)) == OK and json.data is Dictionary:
			if int((json.data as Dictionary).get("version", 1)) < WIPED_BEFORE:
				DirAccess.copy_absolute(
					ProjectSettings.globalize_path(p), ProjectSettings.globalize_path(path + ".wiped")
				)
				write()
				return
			data = migrate(json.data)
			return


## A save as read from disk, brought up to VERSION: the migrations it hasn't had, then any newer field with its
## default. Numbers come back as floats from JSON, so counters are int()ed where they're read.
static func migrate(got: Dictionary) -> Dictionary:
	var from := int(got.get("version", 1))
	for i in range(from - 1, migrations.size()):
		migrations[i].call(got)
	var out := fresh()
	out.merge(got, true)
	out["version"] = VERSION
	return out


## migrations[0] takes version 1 to 2, and so on.
static var migrations: Array[Callable] = [_v1_to_v2, _v2_to_v3]


## Version 1 saves from before the opening and Odile's calls were ported: anyone who has fished has been to the
## lake and heard her already.
static func _v1_to_v2(s: Dictionary) -> void:
	var fished: bool = int(s.get("trips", 0)) > 0 or s.get("pace", {}).has("key")
	if not s.has("opened"):
		s["opened"] = fished
	if not s.has("tutorial_done") and fished:
		s["tutorial_done"] = true
		var seen: Array = s.get("notes_seen", [])
		if not "hello" in seen:
			seen.append("hello")
		s["notes_seen"] = seen


## Temp file first, then the backups shift down and the temp is renamed over the save, so a crash mid-write
## never leaves a half-written save.
func write() -> void:
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_error("Save: can't write %s (%s)" % [tmp, error_string(FileAccess.get_open_error())])
		return
	f.store_string(JSON.stringify(data, "  "))
	f.close()
	for i in range(BACKUPS, 1, -1):
		_move("%s.%d" % [path, i - 1], "%s.%d" % [path, i])
	_move(path, path + ".1")
	_move(tmp, path)


static func _move(from: String, to: String) -> void:
	if FileAccess.file_exists(from):
		DirAccess.rename_absolute(ProjectSettings.globalize_path(from), ProjectSettings.globalize_path(to))


## Start over (the menu, as the prototype's Anglers.reset): the save back to the start, the logbook's trips kept.
## The file written over keeps its backups.
func start_over() -> void:
	var log: Array = data.get("log", [])
	data = fresh()
	data["log"] = log
	write()


func reset() -> void:
	data = fresh()
	for p: String in (
		[path, path + ".tmp"] + range(1, BACKUPS + 1).map(func(i: int) -> String: return "%s.%d" % [path, i])
	):
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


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


## Version 2 saves from before the tackle box had a lock: whoever has heard Odile's hello (which now gives the
## code) never heard the code, so their box is already open.
static func _v2_to_v3(s: Dictionary) -> void:
	if not s.has("tackle_open"):
		s["tackle_open"] = "hello" in s.get("notes_seen", []) or s.get("tutorial_done", false)
