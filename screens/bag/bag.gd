class_name Bag
extends ScreenWindow
## The bag (the prototype's InventoryLive): the fish in hand, rarest first, with what each sells for at the
## angler's level; Sell one, or Sell everything for the lot.


func _init() -> void:
	super("Bag")


func build() -> void:
	var inv: Dictionary = Save.data["inventory"]
	var fish := Purse.sort_fish(inv.keys())
	if fish.is_empty():
		body.add_child(wrapped("Your bag is empty. Go fishing and every fish you land comes here.", INK))
		return
	var bar := HBoxContainer.new()
	var h := label("Your catch", 11, GOLD)
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(h)
	var all := Button.new()
	all.text = "Sell everything · " + Fmt.coins(Purse.bag_worth(Save.data))
	all.add_theme_color_override("font_color", GOLD)
	all.pressed.connect(_sell.bind(""))
	bar.add_child(all)
	body.add_child(bar)
	var level := int(Save.data["level"])
	for f in fish:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 5)
		row.add_child(fish_icon(f))
		var name := label(f, 11, _rarity_color(f))
		name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(name)
		row.add_child(label("x %d" % int(inv[f]), 10, DIM))
		var one := Button.new()
		one.text = "Sell one · " + Fmt.coins(Rules.sell_price(f, level))
		one.pressed.connect(_sell.bind(f))
		row.add_child(one)
		body.add_child(row)


func _sell(what: String) -> void:
	if Purse.sell(Save.data, what) > 0:
		Save.write()
		refresh()


## The prototype's rarity colors (style.css .fish-chip.rarity-*).
static func _rarity_color(name: String) -> Color:
	match GameData.fish[name]["rarity"]:
		"uncommon":
			return Color("9ef5d6")
		"rare":
			return Color("ffd98a")
		"legendary":
			return Color("ff9ec0")
	return Color("eeebff")
