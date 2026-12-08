class_name Shop
extends ScreenWindow
## The tackle shop (the prototype's ShopLive): gear that levels up, and skills to use on a trip. Each slot has
## its name, its level in pips, what it does (and how long a skill rests), and Buy with its price, or Maxed /
## Owned. A purchase that can't be paid for is greyed.

## The gear's icons (ShopLive @gear_icons); skills carry their own.
const GEAR_ICONS := {"reel": "⚙️", "luck": "✨", "line": "🧵", "stab": "🧭", "light": "🔦"}

## The slot just bought (it bumps once the shop is rebuilt).
var _bought := ""


func _init() -> void:
	super(tr("Tackle shop"))


func build() -> void:
	heading(tr("Gear"))
	for u: Dictionary in GameData.upgrades.filter(func(x: Dictionary) -> bool: return x["kind"] == "gear"):
		body.add_child(_slot(u))
	rule()
	heading(tr("Skills"))
	body.add_child(
		wrapped(
			(
				tr("Buttons on the trip screen, or the keys %s, %s and %s. Each one rests a while after use.")
				% [Settings.key_label("skill_1"), Settings.key_label("skill_2"), Settings.key_label("skill_3")]
			)
		)
	)
	for u: Dictionary in GameData.upgrades.filter(func(x: Dictionary) -> bool: return x["kind"] == "skill"):
		body.add_child(_slot(u))
	# Every row's Buy (or Maxed) the same width, so the descriptions wrap the same whatever the prices.
	even_widths(_right)
	_right.clear()


## Each row's right-hand cell, evened out at the end of build().
var _right: Array = []


func _slot(u: Dictionary) -> Control:
	var level := int(Save.data["upgrades"].get(u["id"], 0))
	var cost := Rules.upgrade_cost(u, level)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 4)
	top.add_child(label("%s %s" % [u.get("icon", Icons.swap(GEAR_ICONS.get(u["id"], ""))), u["name"]], 11, INK))
	if int(u["max"]) > 1:
		var pips := Control.new()
		pips.custom_minimum_size = Vector2(int(u["max"]) * 4, 8)
		pips.tooltip_text = "Level %d of %d" % [level, int(u["max"])]
		pips.draw.connect(
			func() -> void:
				for i in int(u["max"]):
					pips.draw_rect(Rect2(i * 4, 3, 3, 3), GOOD if i < level else Color(UiTheme.FRAME, 0.25))
		)
		top.add_child(pips)
	col.add_child(top)
	var desc: String = u["desc"]
	if u.has("cooldown"):
		desc += " · rests %ds" % int(u["cooldown"])
	col.add_child(label(desc, 10, DIM))
	if cost >= 0:
		var buy := Button.new()
		buy.text = "Buy · " + Fmt.coins(cost)
		buy.disabled = int(Save.data["gold"]) < cost
		buy.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		buy.add_theme_color_override("font_color", GOLD)
		buy.pressed.connect(
			func() -> void:
				if Purse.buy(Save.data, u["id"]) == "":
					Save.write()
					_bought = u["id"]
					refresh()
		)
		row.add_child(buy)
		_right.append(buy)
	else:
		var owned := label(tr("Maxed") if int(u["max"]) > 1 else tr("Owned"), 10, GOOD)
		owned.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		owned.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		row.add_child(owned)
		_right.append(owned)
	if u["id"] == _bought:
		_bought = ""
		bump.call_deferred(row)
	return row
