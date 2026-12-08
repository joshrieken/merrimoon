extends Node
## The game's tables and text, from data/*.json (exported from the prototype by `mix typecast.export` for now;
## docs/PORT.md). An autoload: `GameData.spot(0)`, `GameData.fish["Minnow"]`, `GameData.passages(0)`.

var fish: Dictionary = {}
var spots: Array = []
var upgrades: Array = []
## The shuttle's looks (owner, 2026-12-08): [{id, name, desc, unlock: {start | level | cost}}].
var shuttles: Array = []
var constants: Dictionary = {}
var odile: Dictionary = {}
var home: Dictionary = {}
var _passages: Dictionary = {}


func _init() -> void:
	# The text's emoji as the game's pixel icons (Icons); the passages are plain ASCII.
	Icons.setup()
	fish = Icons.swap_all(_load("fish"))
	spots = Icons.swap_all(_load("spots"))
	upgrades = Icons.swap_all(_load("upgrades"))
	shuttles = _load("shuttles")
	constants = _load("constants")
	odile = Icons.swap_all(_load("odile"))
	home = Icons.swap_all(_load("home"))
	_passages = _load("passages")


## A spot by its id, or an empty Dictionary.
func spot(id: int) -> Dictionary:
	for s: Dictionary in spots:
		if int(s["id"]) == id:
			return s
	return {}


## Stillglass's main path, in order.
func path() -> Array:
	var p := spots.filter(func(s: Dictionary) -> bool: return s["path"] != null)
	p.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["path"] < b["path"])
	return p


## A spot's passages, read in order.
func passages(spot_id: int) -> Array:
	return _passages["spots"].get(str(spot_id), [])


## The tuning's galley notes.
func tuning_notes() -> Array:
	return _passages["tuning"]


func upgrade(id: String) -> Dictionary:
	for u: Dictionary in upgrades:
		if u["id"] == id:
			return u
	return {}


func _load(name: String) -> Variant:
	var path := "res://data/%s.json" % name
	var text := FileAccess.get_file_as_string(path)
	var data: Variant = JSON.parse_string(text)
	assert(data != null, "couldn't read %s" % path)
	return data
