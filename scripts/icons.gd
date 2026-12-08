class_name Icons
## The game's pixel icons in place of emoji (owner, 2026-12-08: the same on every platform, pixel art like the
## rest). Each emoji the game writes has an icon in art/src/icons.aseprite (a layer named `<hex>-<word>`, hex the
## emoji's code); tools/build_icons.py packs them into fonts/icons.ttf on private-use characters and lists which
## in data/icons.json. `setup()` puts that font behind VT323, and `swap()` turns emoji into those characters:
## GameData swaps all its text as it loads, and code writing an emoji itself goes through `swap()`. An emoji with
## no icon yet still shows, from the system's emoji font (tests/test_icons.gd lists any missing).

const FONT := "res://fonts/icons.ttf"
const VT323 := "res://fonts/vt323-latin-400-normal.woff2"

## Emoji code -> its icon's character.
static var _map := {}
## Icon character -> its emoji (for a screen reader).
static var _back := {}


## Loads the map and puts the icon font behind VT323 (every font made from it, the theme's too). Once, at launch.
static func setup() -> void:
	if not _map.is_empty():
		return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/icons.json"))
	if data is Dictionary:
		for emoji: String in data:
			_map[emoji.unicode_at(0)] = int(data[emoji])
			_back[int(data[emoji])] = emoji
	var icons: FontFile = load(FONT)
	icons.fixed_size_scale_mode = TextServer.FIXED_SIZE_SCALE_INTEGER_ONLY
	var vt: FontFile = load(VT323)
	if not vt.fallbacks.has(icons):
		vt.fallbacks = vt.fallbacks + [icons]


## `text` with each emoji that has an icon written as the icon's character (and emoji presentation marks dropped).
static func swap(text: String) -> String:
	setup()
	var out := ""
	for i in text.length():
		var c := text.unicode_at(i)
		if c == 0xFE0F:
			continue
		out += String.chr(int(_map.get(c, c)))
	return out


## Every String in `data` (nested in Arrays and Dictionaries) swapped, in place where it can be.
static func swap_all(data: Variant) -> Variant:
	if data is String:
		return swap(data)
	if data is Array:
		for i in (data as Array).size():
			data[i] = swap_all(data[i])
	elif data is Dictionary:
		for k: Variant in (data as Dictionary).keys():
			data[k] = swap_all(data[k])
	return data


## `text` with icon characters back as their emoji (what a screen reader should be given).
static func plain(text: String) -> String:
	setup()
	var out := ""
	for i in text.length():
		var c := text.unicode_at(i)
		out += _back.get(c, String.chr(c))
	return out


## Whether `c` (an emoji's code) has an icon.
static func has(c: int) -> bool:
	setup()
	return _map.has(c)
