class_name Purse
## Money in and out of the save, as the prototype's Anglers does it: buying the next level of an upgrade, and
## selling fish from the bag at the angler's level's price. Each returns "" (or the money made) on success, or
## why not, and changes nothing then.


## Buys the next level of an upgrade: "" when bought, else "unknown", "maxed" or "poor".
static func buy(save: Dictionary, id: String) -> String:
	var up := upgrade(id)
	if up.is_empty():
		return "unknown"
	var level := int(save["upgrades"].get(id, 0))
	var cost := Rules.upgrade_cost(up, level)
	if cost < 0:
		return "maxed"
	if cost > int(save["gold"]):
		return "poor"
	save["gold"] = int(save["gold"]) - cost
	save["upgrades"][id] = level + 1
	return ""


## Sells one of a fish (`what` its name) or the whole bag (`what` ""): the money made, 0 if there was nothing.
static func sell(save: Dictionary, what: String = "") -> int:
	var inv: Dictionary = save["inventory"]
	var names: Array = inv.keys() if what == "" else ([what] if inv.has(what) else [])
	var money := 0
	for name: String in names:
		var n := int(inv[name])
		if n <= 0 or not GameData.fish.has(name):
			continue
		var count := n if what == "" else 1
		money += count * Rules.sell_price(name, int(save["level"]))
		if n - count > 0:
			inv[name] = n - count
		else:
			inv.erase(name)
	save["gold"] = int(save["gold"]) + money
	save["money_earned"] = int(save.get("money_earned", 0)) + money
	return money


## What the whole bag sells for now.
static func bag_worth(save: Dictionary) -> int:
	var total := 0
	for name: String in save["inventory"]:
		total += int(save["inventory"][name]) * Rules.sell_price(name, int(save["level"]))
	return total


static func upgrade(id: String) -> Dictionary:
	for u: Dictionary in GameData.upgrades:
		if u["id"] == id:
			return u
	return {}


## Fish names rarest first, then the most valuable, then by name (Game.sort_fish).
static func sort_fish(names: Array) -> Array:
	var key := func(n: String) -> Array:
		var f: Dictionary = GameData.fish[n]
		return [-int(GameData.constants["tiers"][f["rarity"]]), -float(f["value"]), n]
	var out := names.duplicate()
	out.sort_custom(
		func(a: String, b: String) -> bool:
			var ka: Array = key.call(a)
			var kb: Array = key.call(b)
			for i in 3:
				if ka[i] != kb[i]:
					return ka[i] < kb[i]
			return false
	)
	return out


## Buys a shuttle look (`id`): "" if bought, else why not ("unknown", "owned", "poor").
static func buy_shuttle(save: Dictionary, id: String) -> String:
	var looks := GameData.shuttles.filter(func(l: Dictionary) -> bool: return l["id"] == id)
	if looks.is_empty() or not looks[0]["unlock"].has("cost"):
		return "unknown"
	if id in save["shuttles"]:
		return "owned"
	var cost := int(looks[0]["unlock"]["cost"])
	if cost > int(save["gold"]):
		return "poor"
	save["gold"] = int(save["gold"]) - cost
	save["shuttles"].append(id)
	return ""
