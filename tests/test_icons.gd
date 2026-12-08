extends GutTest
## Every emoji the game writes has its pixel icon (Icons): add the icon to art/src/icons.aseprite, export it and
## run tools/build_icons.py when this fails.

const EMOJI_RANGES := [[0x2300, 0x23FF], [0x2600, 0x27BF], [0x2B00, 0x2BFF], [0x1F000, 0x1FFFF]]


func _emoji_in(text: String) -> Array:
	var out := []
	for i in text.length():
		var c := text.unicode_at(i)
		for r: Array in EMOJI_RANGES:
			if c >= r[0] and c <= r[1] and not out.has(c):
				out.append(c)
	return out


func _files(dir: String, ext: String) -> Array:
	var out := []
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(ext):
			out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		out.append_array(_files(dir.path_join(d), ext))
	return out


func test_every_emoji_has_an_icon() -> void:
	var missing := {}
	var files := _files("res://data", ".json") + _files("res://scripts", ".gd") + _files("res://screens", ".gd")
	for f: String in files:
		if f.ends_with("icons.json"):
			continue
		for c: int in _emoji_in(FileAccess.get_file_as_string(f)):
			if not Icons.has(c):
				missing["%s (%x)" % [String.chr(c), c]] = f.get_file()
	assert_eq(missing, {}, "emoji with no icon yet")


func test_swap_and_back() -> void:
	var s := Icons.swap("Spares 🧵🧵 and ⚓️")
	assert_false(s.contains("🧵"), "swapped")
	assert_false(s.contains(String.chr(0xFE0F)), "presentation mark dropped")
	assert_eq(Icons.plain(s), "Spares 🧵🧵 and ⚓")
