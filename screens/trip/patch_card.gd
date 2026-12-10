class_name PatchCard
extends PanelContainer
## The card over a picked patch (map_live.ex patch card): its name, its fish (a dark "?" until caught), how many
## are found, and Cast, or what it needs while it's locked. `cast` says Cast was pressed.

signal cast

var _box: VBoxContainer


func _init() -> void:
	visible = false
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 2)
	add_child(_box)


## Fills the card for patch `p` and sets it above `at` (the patch's marker), kept on the screen.
func show_patch(p: Dictionary, at: Vector2) -> void:
	for c: Node in _box.get_children():
		_box.remove_child(c)
		c.queue_free()
	_box.add_child(UiBits.label(p["name"], 11, Palette.GOLD))
	# The fish here: each a dark silhouette with a "?" until caught, then itself.
	var names := Rules.patch_fish(p)
	var found := names.filter(func(n: String) -> bool: return n in Save.data["collection"]).size()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	for name: String in names:
		var caught: bool = name in Save.data["collection"]
		var slot := Control.new()
		slot.custom_minimum_size = Vector2(16, 12)
		slot.tooltip_text = name if caught else tr("Not caught yet")
		var icon := UiBits.fish_icon(name)
		slot.add_child(icon)
		if not caught:
			icon.modulate = Palette.ICON_DIM
			var q := UiBits.label("?", 10, Palette.DIM)
			q.position = Vector2(6, 2)
			slot.add_child(q)
		row.add_child(slot)
	_box.add_child(row)
	_box.add_child(UiBits.label(tr("%d of %d found") % [found, names.size()], 10, Palette.DIM))
	# This place's goals, each with its star (owner, 2026-12-08: what you're working toward, before you cast).
	var spot := GameData.spot(int(Save.data.get("spot", 0)))
	var have: Array = Save.data["stars"].get(str(int(spot["id"])), []).map(func(i: Variant) -> int: return int(i))
	var goals: Array = spot.get("goals", [])
	for i in goals.size():
		var g := HBoxContainer.new()
		g.add_theme_constant_override("separation", 3)
		g.add_child(_star(i in have))
		g.add_child(UiBits.label(Rules.goal_text(goals[i]), 10, Palette.INK if i in have else Palette.DIM))
		_box.add_child(g)
	if Rules.patch_open(p, Save.data["upgrades"]):
		var b := Button.new()
		b.text = "Cast"
		b.theme_type_variation = "MainButton"
		b.pressed.connect(func() -> void: cast.emit())
		_box.add_child(b)
		b.call_deferred("grab_focus")
	else:
		_box.add_child(UiBits.label(Rules.patch_needs(p), 10, Palette.DIM))
	visible = true
	size = Vector2.ZERO
	await get_tree().process_frame
	reset_size()
	# Over its patch, clear of the angler on the pier (right of x 80); on a portrait screen, under the picture.
	position = (
		Screen.under_at(size.x)
		if Screen.portrait
		else Vector2(clampf(at.x - size.x / 2.0, 80, maxf(80.0, 316 - size.x)), at.y - size.y - 8)
	)


## A goal's star (SpotMap's), gold once met.
func _star(met: bool) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(8, 9)
	c.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	c.draw.connect(
		func() -> void:
			for y in SpotMap.STAR.size():
				for x: int in SpotMap.STAR[y].length():
					if SpotMap.STAR[y][x] == "#":
						c.draw_rect(
							Rect2(Vector2(x, 2 + y), Vector2.ONE), Palette.GOLD if met else Color(UiTheme.FRAME, 0.45)
						)
	)
	return c
