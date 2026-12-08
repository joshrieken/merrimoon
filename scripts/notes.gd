class_name Notes
## What the Notes app on the Moonpager holds (owner, 2026-12-08: codes and secrets, Odile's tips, rules as they're
## taught, scraps found in the world): made from what the save says has been heard, so nothing new is kept. Her
## tackle box note once her hello has given the code (home.json notes); each spot's first-visit notes once a trip
## there has played them (spots.json notes: her tips and the rules they teach). Newest last.


## The notes there are now: [{title, text}], the text in Odile's markup (Odile.markup shows it).
static func entries() -> Array:
	var out := []
	var seen: Array = Save.data.get("notes_seen", [])
	if "hello" in seen or Save.data.get("tutorial_done", false):
		var t: Dictionary = GameData.home["notes"]["tackle"]
		out.append({"title": TranslationServer.translate(String(t["title"])), "text": String(t["text"])})
	for spot: Dictionary in GameData.spots:
		if not str(int(spot["id"])) in seen:
			continue
		var notes: Dictionary = spot.get("notes", {})
		for k: String in ["start", "bite", "tight", "land"]:
			if notes.has(k):
				out.append({"title": String(spot["name"]), "text": String(notes[k])})
	return out


## Odile's note over the tackle box, `age` seconds up: a scrap of paper in from small, her words on it, fading at
## the end. Kept upright and on whole pixels so the words stay crisp.
static func draw_note(c: CanvasItem, at: Vector2, age: float, font: Font) -> void:
	var lines := Odile.plain(String(GameData.home["notes"]["tackle"]["text"])).split(". ", false)
	var w := 0.0
	for l in lines:
		w = maxf(w, font.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x)
	var size := Vector2(roundf(w) + 8.0, lines.size() * 9.0 + 5.0)
	var a := clampf((5.0 - age) / 0.5, 0.0, 1.0)
	var pop := CatchFx.pop(age, 0.25)
	var box := Rect2((at - Vector2(size.x / 2.0, size.y) * pop).round(), (size * pop).round())
	box.position.x = maxf(box.position.x, Screen.rect().position.x + 2.0)
	c.draw_rect(Rect2(box.position + Vector2(1, 1), box.size), Color(Palette.LABEL_SHADOW, 0.5 * a))
	c.draw_rect(box, Color(Palette.PAPER, a))
	if pop < 0.95:
		return
	for i in lines.size():
		var line: String = lines[i] + ("." if i < lines.size() - 1 else "")
		c.draw_string(
			font,
			box.position + Vector2(4, 9 + i * 9),
			line,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			10,
			Color(Palette.PAPER_INK, a)
		)
