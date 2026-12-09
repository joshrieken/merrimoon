class_name Emotes
## Odile's emotes and her caller photo's props drawn big (owner, 2026-12-08: the 9 px icons blown up read as mush):
## 18x18 pixel art in the game's own pixels, art/emotes/<hex>-<word>.png, from art/src/emotes.aseprite (first drawn
## by tools/art/emotes.py). `texture(emoji)` finds an emoji's, or null.

static var _by_hex := {}


static func texture(emoji: String) -> Texture2D:
	if emoji == "":
		return null
	if _by_hex.is_empty():
		# (An exported game lists "<name>.png.import" beside or instead of the PNG.)
		for f in DirAccess.get_files_at("res://art/emotes"):
			var name := f.trim_suffix(".import")
			if name.ends_with(".png"):
				_by_hex[name.get_slice("-", 0)] = "res://art/emotes/" + name
	var codes: Array[String] = []
	for i in emoji.length():
		var c := emoji.unicode_at(i)
		# (GameData's text has its emoji swapped for the icon font's own characters, Icons: back to the emoji.)
		c = int(_from_icon().get(c, c))
		if c != 0xFE0F:
			codes.append("%x" % c)
	var path: String = _by_hex.get("-".join(codes), _by_hex.get(codes[0] if not codes.is_empty() else "", ""))
	return load(path) if path != "" else null


static var _icons := {}


## The icon font's characters back to their emoji's code point (data/icons.json, reversed).
static func _from_icon() -> Dictionary:
	if _icons.is_empty():
		var map: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/icons.json"))
		for emoji: String in map:
			_icons[int(map[emoji])] = emoji.unicode_at(0)
	return _icons
