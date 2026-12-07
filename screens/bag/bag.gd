class_name Bag
extends ScreenWindow
## The bag (the prototype's InventoryLive): the fish in hand, rarest first, with what each sells for at the
## angler's level; Sell one, or Sell everything for the lot.


## Rows by fish, to bump one whose count went down or sink those sold out (inventory_live.ex: Bump, sink).
var _rows := {}
var _bump_fish := ""


func _init() -> void:
	super(tr("Bag"))


func build() -> void:
	var inv: Dictionary = Save.data["inventory"]
	var fish := Purse.sort_fish(inv.keys())
	if fish.is_empty():
		body.add_child(wrapped(tr("Your bag is empty. Go fishing and every fish you land comes here."), INK))
		return
	var bar := HBoxContainer.new()
	var h := label(tr("Your catch"), 11, GOLD)
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(h)
	var all := Button.new()
	all.text = "Sell everything · " + Fmt.coins(Purse.bag_worth(Save.data))
	all.add_theme_color_override("font_color", GOLD)
	all.pressed.connect(_sell.bind(""))
	bar.add_child(all)
	body.add_child(bar)
	var level := int(Save.data["level"])
	_rows.clear()
	for f: String in fish:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 5)
		row.add_child(fish_icon(f))
		var name := label(f, 11, Settings.safe(_rarity_color(f)))
		name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(name)
		row.add_child(label(tr("x %d") % int(inv[f]), 10, DIM))
		var one := Button.new()
		one.text = "Sell one · " + Fmt.coins(Rules.sell_price(f, level))
		one.pressed.connect(_sell.bind(f))
		row.add_child(one)
		body.add_child(row)
		_rows[f] = row
		if f == _bump_fish:
			bump.call_deferred(row)
	_bump_fish = ""


func _sell(what: String) -> void:
	var inv: Dictionary = Save.data["inventory"]
	var gone: Array = inv.keys() if what == "" else ([what] if int(inv.get(what, 0)) <= 1 else [])
	if Purse.sell(Save.data, what) <= 0:
		return
	Save.write()
	if gone.is_empty():
		_bump_fish = what
		refresh()
		return
	# Sold out: the row fades and sinks away (0.25 s), then the bag is rebuilt.
	var tw := create_tween().set_parallel(true)
	for f: String in gone:
		if _rows.has(f):
			tw.tween_property(_rows[f], "modulate:a", 0.0, 0.25).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
	tw.chain().tween_callback(refresh)


## The prototype's rarity colors (style.css .fish-chip.rarity-*).
static func _rarity_color(name: String) -> Color:
	match GameData.fish[name]["rarity"]:
		"uncommon":
			return Palette.GOOD
		"rare":
			return Palette.GOLD
		"legendary":
			return Palette.PINK
	return Palette.INK
