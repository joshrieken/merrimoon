class_name Trip
extends RefCounted
## One trip's bookkeeping, as the prototype's `Anglers` does it on the server (start_trip, land, bonus,
## finish_trip), now on the device: the passage and bites for a spot and patch, each fish landed, and the
## result written into the save. The typing itself is a Fight.

var spot: Dictionary
## The spot as the bites see it: its trophy only in the furthest patch.
var bite_spot: Dictionary
var patch: Dictionary
var passage: String
var read: int
var bites: Array
var params: Dictionary
var pace: int
var upgrades: Dictionary
var notes: Dictionary
var landed: Array = []
var bonus_fish: Dictionary = {}
var _rand: Callable


## A trip at a spot's patch for this save, or null if the patch is locked. `pick` chooses a passage once all
## have been read; `rand_int`/`rand` as in Rules.
static func begin(
	save: Dictionary,
	spot_id: int,
	patch_id: String,
	pace_wpm: int,
	pick: Callable = func(a: Array) -> Variant: return a.pick_random(),
	rand_int: Callable = Rules.default_rand_int(),
	rand: Callable = Rules.default_rand()
) -> Trip:
	var s := GameData.spot(spot_id)
	var p := Rules.patch(s, patch_id)
	if s.is_empty() or p.is_empty() or not Rules.is_open(save, s) or not Rules.patch_open(p, save["upgrades"]):
		return null
	var t := Trip.new()
	t.spot = s
	t.patch = p
	t.upgrades = save["upgrades"].duplicate()
	t.pace = pace_wpm
	t._rand = rand
	var passages := GameData.passages(spot_id)
	t.read = int(save["read"].get(str(spot_id), 0))
	t.passage = passages[t.read] if t.read < passages.size() else pick.call(passages)
	if p["short"]:
		# Near the pier: the start of a passage already read (the story stays put), or of the next one.
		var from: String = t.passage if t.read == 0 else pick.call(passages.slice(0, t.read))
		t.passage = Rules.short_passage(from)
	t.bite_spot = s.duplicate()
	t.bite_spot["trophy"] = p["trophy"]
	t.bites = Rules.plan_bites(t.passage.split(" ").size(), rand_int, t.bite_spot)
	# (Fish pull, the slower-pace setting: the line pulls as at that share of your pace.)
	t.params = Rules.trip_params(s, t.upgrades, pace_wpm * Settings.pull / 100.0)
	t.notes = {} if str(spot_id) in save["notes_seen"] else s["notes"]
	return t


## A fight won: the fish it lands (the trophy on the last fight where there is one).
func land(i: int, words: Array) -> Dictionary:
	var fish: Dictionary
	if bite_spot["trophy"] != null and i == bites.size() - 1:
		fish = Rules.land_trophy(bite_spot, words, _rand)
	else:
		fish = Rules.land_fish(bite_spot, upgrades, words, _rand, patch["pool"])
	var kept := fish.duplicate()
	kept["i"] = i
	landed.append(kept)
	return fish


## The passage done with no fish for a while: a small one pulled in anyway, once (counts if the trip clears).
func bonus() -> Dictionary:
	if not bonus_fish.is_empty() or not Rules.bonus_due(passage, bites, landed):
		return {}
	bonus_fish = Rules.land_fish(bite_spot, upgrades, [], _rand, patch["pool"])
	return bonus_fish


## The trip's result from the fight's report, applied to `save`: the score plus goals ([{text, met, new}]),
## pace ({before, after}), opened (the next spot's name or ""), demo_end (the demo's last spot opened its
## first star), demo_done (every star at the demo's spots, as of this trip) and odile (her notes on how it went).
func finish(save: Dictionary, report: Dictionary) -> Dictionary:
	var catches := landed.duplicate()
	var score := Rules.score_trip(bite_spot, report, catches)
	if score["cleared"] and not bonus_fish.is_empty():
		catches.append(bonus_fish)
		score = Rules.score_trip(bite_spot, report, catches)
	var words: Array = report["words"]
	var calm := Rules.calm_wpm(words, bites)
	var streak := words.any(func(w: Dictionary) -> bool: return w["rush"])
	var key := str(int(spot["id"]))

	# (Where the XP stood before, for the report's bar; the species new to the register, for its "New!".)
	score["xp_before"] = [int(save["level"]), int(save["xp"])]
	var lx := Rules.add_xp(int(save["level"]), int(save["xp"]), int(score["xp"]))
	save["level"] = lx[0]
	save["xp"] = lx[1]
	var new_species := []
	for name: String in score["haul"]:
		save["inventory"][name] = int(save["inventory"].get(name, 0)) + 1
		if not name in save["collection"]:
			save["collection"].append(name)
			new_species.append(name)
	score["new_species"] = new_species

	# Goals: met now or before; the next spot opens with the first star here.
	var mastered_before := Rules.demo_mastered(save["stars"])
	var had: Array = save["stars"].get(key, []).map(func(i: Variant) -> int: return int(i))
	var goals := []
	var now := []
	for i: int in spot["goals"].size():
		var g: Array = spot["goals"][i]
		var met := Rules.goal_met(g, score, pace, streak)
		goals.append({"text": Rules.goal_text(g), "met": met or i in had, "new": met and not i in had})
		if met or i in had:
			now.append(i)
	if not now.is_empty():
		save["stars"][key] = now
	var next := Rules.next_on_path(spot)
	var opened: String = next["name"] if not next.is_empty() and had.is_empty() and not now.is_empty() else ""
	# In the demo, the spot past its last one doesn't open: the report says the demo ends there instead.
	var demo_end := opened != "" and not Rules.in_build(next)
	if demo_end:
		opened = ""
	if opened != "" and int(next["id"]) == 9 and int(save["upgrades"].get("anchor", 0)) == 0:
		save["upgrades"]["anchor"] = 1

	# The pace follows the calm typing of the last ten trips, never below 80% of the best.
	var entry: Dictionary = save["pace"].get("key", {})
	var after := int(entry.get("wpm", pace))
	if calm > 0 and entry.has("tuned"):
		var samples: Array = entry["samples"]
		samples.push_front(calm)
		entry["samples"] = samples.slice(0, 10)
		var pb := Rules.pace_from([int(entry["tuned"])] + entry["samples"], int(entry["best"]))
		entry["wpm"] = pb[0]
		entry["best"] = pb[1]
		after = pb[0]

	if score["cleared"] and not patch["short"]:
		var total := GameData.passages(int(spot["id"])).size()
		save["read"][key] = mini(maxi(int(save["read"].get(key, 0)), read + 1), total)
	if not key in save["notes_seen"]:
		save["notes_seen"].append(key)
	save["trips"] = int(save["trips"]) + 1
	save["fish_caught"] = int(save["fish_caught"]) + score["haul"].size()
	save["keys_typed"] = int(save["keys_typed"]) + int(report["keys"])
	save["best_wpm"] = maxi(int(save["best_wpm"]), int(score["wpm"]))
	# The logbook's "Lately": this trip at the top, the best fish the rarest then the heaviest.
	var best := ""
	for c: Dictionary in catches:
		if best == "" or _better(c, best, catches):
			best = c["name"]
	var log: Array = save.get("log", [])
	log.push_front(
		{
			"at": int(Time.get_unix_time_from_system()),
			"spot": int(spot["id"]),
			"wpm": int(score["wpm"]),
			"accuracy": int(score["accuracy"]),
			"fish": catches.size(),
			"best": best,
			"cleared": bool(score["cleared"])
		}
	)
	save["log"] = log.slice(0, 15)

	var odile := []
	for n: Array in [["land", score["haul"].size() > 0], ["snap", int(report["snaps"]) > 0], ["streak", streak]]:
		if n[1] and notes.has(n[0]):
			odile.append(notes[n[0]])
	score["goals"] = goals
	score["pace"] = {"before": pace, "after": after}
	score["opened"] = opened
	score["demo_end"] = demo_end
	# This trip met the last goal at the demo's spots: the report shows the demo's ending over it, once.
	score["demo_done"] = (
		int(GameData.constants.get("demo_path", 0)) > 0 and not mastered_before and Rules.demo_mastered(save["stars"])
	)
	score["odile"] = odile
	score["catch_list"] = catches
	return score


static func _better(c: Dictionary, best: String, catches: Array) -> bool:
	var tiers: Dictionary = GameData.constants["tiers"]
	var b: Dictionary = catches.filter(func(x: Dictionary) -> bool: return x["name"] == best)[0]
	var tc := int(tiers[c["rarity"]])
	var tb := int(tiers[b["rarity"]])
	return tc > tb or (tc == tb and float(c["lb"]) > float(b["lb"]))
