class_name Rules
## The game's pure rules, ported from the prototype's `Typecast.Game` (tests/test_rules.gd checks the same
## numbers as its game_test.exs). Data comes from `GameData`; nothing here keeps state. Random numbers come in
## as Callables so tests can fix them: `rand_int.call(n)` gives 0..n-1, `rand.call()` a float in [0, 1).
##
## A word, as the fight records it: {chars, errors, ms, rush, net}. A bite: {at, len} (words).

const REEL := 5.0
## The typing (practice casts, the tuning, trips) is shelved for now (owner, 2026-12-10: "shelve the typing
## mechanics", building the day first): off, home offers no practice words, so nothing leads on to the fishing.
const TYPING := false


static func default_rand_int() -> Callable:
	return func(n: int) -> int: return randi() % n


static func default_rand() -> Callable:
	return func() -> float: return randf()


# --- levels and money ---------------------------------------------------------------------------------


## XP needed to go from this level to the next.
static func xp_to_next(level: int) -> int:
	return int(floor(300.0 * pow(1.5, level - 1)))


## Adds XP: [level, xp left over].
static func add_xp(level: int, xp: int, gained: int) -> Array:
	var need := xp_to_next(level)
	if xp + gained >= need:
		return add_xp(level + 1, 0, xp + gained - need)
	return [level, xp + gained]


## The sale bonus a level gives, in percent (10 a level after the first).
static func level_bonus(level: int) -> int:
	return (level - 1) * 10


## What one fish sells for at this level.
static func sell_price(name: String, level: int) -> int:
	return int(ceil(float(GameData.fish[name]["value"]) * (100 + level_bonus(level)) / 100.0))


## What the next level of an upgrade costs, or -1 at its max.
static func upgrade_cost(upgrade: Dictionary, level: int) -> int:
	if level >= int(upgrade["max"]):
		return -1
	return int(floor(float(upgrade["base"]) * pow(1.5, level)))


# --- spots and goals ----------------------------------------------------------------------------------


## Whether a spot can be fished: the first on the path always, the next once the one before has a star,
## side spots by permit. `save` has `stars` ({spot id string: [goal indexes]}) and `permits` ([ids]).
static func is_open(save: Dictionary, spot: Dictionary) -> bool:
	if spot["path"] == null:
		return int(spot["id"]) in save["permits"].map(func(p: Variant) -> int: return int(p))
	var n := int(spot["path"])
	if n == 1:
		return true
	for s: Dictionary in GameData.spots:
		if s["path"] != null and int(s["path"]) == n - 1:
			return not save["stars"].get(str(int(s["id"])), []).is_empty()
	return false


## The spot after this one on the path, or an empty Dictionary.
static func next_on_path(spot: Dictionary) -> Dictionary:
	if spot["path"] == null:
		return {}
	for s: Dictionary in GameData.spots:
		if s["path"] != null and int(s["path"]) == int(spot["path"]) + 1:
			return s
	return {}


## A goal in words.
static func goal_text(goal: Array) -> String:
	var n: int = int(goal[1]) if goal.size() > 1 else 0
	match goal[0]:
		"fish":
			return (
				String(TranslationServer.translate("Land a fish"))
				if n == 1
				else String(TranslationServer.translate("Land %d fish")) % n
			)
		"accuracy":
			return String(TranslationServer.translate("Clear it at %d%% accuracy or better")) % n
		"pace":
			return (
				String(TranslationServer.translate("Clear it at your pace"))
				if n == 100
				else String(TranslationServer.translate("Clear it at %d%% of your pace")) % n
			)
		"clear":
			return String(TranslationServer.translate("Clear the passage"))
		"streak":
			return String(TranslationServer.translate("Get a streak going"))
		"trophy":
			return String(TranslationServer.translate("Land the Stillfin"))
	return ""


## Whether a finished trip met a goal: `score` from score_trip, `pace` the pace it was played at, `streak`
## whether any word was typed in a streak.
static func goal_met(goal: Array, score: Dictionary, pace: int, streak: bool) -> bool:
	match goal[0]:
		"fish":
			return score["haul"].size() >= int(goal[1])
		"accuracy":
			return score["cleared"] and score["accuracy"] >= int(goal[1])
		"pace":
			return score["cleared"] and score["wpm"] * 100 >= pace * int(goal[1])
		"clear":
			return score["cleared"]
		"streak":
			return streak
		"trophy":
			return "Stillfin" in score["haul"]
	return false


# --- pace ---------------------------------------------------------------------------------------------


## Words a minute over a trip's calm words (fights and the Net's words left out), or -1 with under 25
## calm characters to tell.
static func calm_wpm(words: Array, bites: Array) -> int:
	var fight := {}
	for b: Dictionary in bites:
		for i in range(int(b["at"]), int(b["at"]) + int(b["len"])):
			fight[i] = true
	var chars := 0
	var ms := 0
	for i in words.size():
		var w: Dictionary = words[i]
		if w["net"] or fight.has(i):
			continue
		chars += int(w["chars"])
		ms += int(w["ms"])
	if chars >= 25 and ms > 0:
		return roundi(chars / 5.0 / (ms / 60000.0))
	return -1


## A pace from its samples: their median, never below 80% of the best so far. Returns [pace, best].
static func pace_from(samples: Array, best: int) -> Array:
	var sorted := samples.duplicate()
	sorted.sort()
	var n := sorted.size()
	var median: int
	if n % 2 == 1:
		median = int(sorted[n / 2])
	else:
		median = roundi((sorted[n / 2 - 1] + sorted[n / 2]) / 2.0)
	var pace := maxi(median, int(ceil(best * 0.8)))
	return [pace, maxi(best, pace)]


# --- a trip's numbers ---------------------------------------------------------------------------------


## How hard a spot's water pulls for this pace, before tackle: holding steady takes pace x stretch.
static func drag(spot: Dictionary, pace: float) -> float:
	return pace * float(spot["stretch"]) / 24.0


## The numbers a trip is played with (the prototype's trip_params): line pull after Carbon Drag, whether the
## line can break and streaks count, a typo's cost after the Titanium Line, the hazard after the Gyroscope,
## whether the Floodlight clears the water, and the skills owned. `ups`: {upgrade id: level}.
static func trip_params(spot: Dictionary, ups: Dictionary, pace: float) -> Dictionary:
	var lvl := func(id: String) -> int: return int(ups.get(id, 0))
	var soften := maxf(0.0, 1.0 - lvl.call("stab") * 0.2)
	var hazard: Variant = GameData.constants["hazards"].get(spot["hazard"])
	var hit: Variant = null
	if hazard != null:
		hit = hazard.duplicate()
		hit["damage"] = snappedf(float(hazard["damage"]) * soften, 0.01)
	var skills := []
	for u: Dictionary in GameData.upgrades:
		if u["kind"] == "skill" and lvl.call(u["id"]) > 0:
			skills.append({"id": u["id"], "icon": u["icon"], "name": u["name"], "cooldown": u["cooldown"]})
	# The weather on the water (owner, 2026-12-08): a storm's gale gusts against the line where the spot has no
	# hazard of its own; snow makes a slip cost more; fog hides the words ahead (the Floodlight sees through it).
	var weather := str(now.get("weather", ""))
	if weather == "storm" and hit == null:
		var gale: Dictionary = GameData.constants["hazards"]["gale"]
		hit = gale.duplicate()
		hit["damage"] = snappedf(float(gale["damage"]) * soften, 0.01)
	var cold := 1.3 if weather == "snow" else 1.0
	return {
		"mist": weather == "fog" and lvl.call("light") == 0,
		"weather": weather,
		"drag": snappedf(maxf(0.15, drag(spot, pace) * (1.0 - lvl.call("reel") * 0.1)), 0.001),
		"snap": spot["snap"],
		"streak": spot["streak"],
		"counters": int(spot["id"]) != 0,
		"typo": snappedf(maxf(5, 20 - lvl.call("line") * 2) * float(spot["risk"]) * cold, 0.01),
		"hazard": spot["hazard"],
		"hazard_hit": hit,
		"run_chance": maxf(0.001, 0.01 - lvl.call("stab") * 0.0015),
		"clear_sight": lvl.call("light") > 0,
		"snaps": int(GameData.constants["snaps_allowed"]),
		"skills": skills,
	}


## Where fish bite in a passage of `count` words: 2 to 5 fights of 5 to 7 words, the first after a few calm
## words, calm words between. A spot's `bites` caps how many; with a trophy the last fight is longer (up
## to 9 words).
static func plan_bites(count: int, rand_int: Callable, spot: Dictionary = {}) -> Array:
	var most: int = int(spot["bites"]) if spot.get("bites") != null else 5
	var bites := []
	var at := 2 + int(rand_int.call(3))
	while true:
		var len := 5 + int(rand_int.call(3))
		if bites.size() < most and at + len <= count:
			bites.append({"at": at, "len": len})
			at = at + len + 3 + int(rand_int.call(3))
		else:
			break
	if spot.get("trophy") != null and not bites.is_empty():
		var last: Dictionary = bites[-1]
		last["len"] = mini(9, count - int(last["at"]))
	return bites


# --- landing fish -------------------------------------------------------------------------------------


## How well one word went, 0 to 1: nothing for a typo or a Net word; 0.4 to 0.8 for a clean word by its
## speed (30 to 90 WPM), 0.2 more in a streak.
static func quality(word: Dictionary) -> float:
	if word["net"] or int(word["errors"]) > 0:
		return 0.0
	var word_wpm := int(word["chars"]) / 5.0 / (maxi(int(word["ms"]), 1) / 60000.0)
	var speed := clampf((word_wpm - 30.0) / 60.0, 0.0, 1.0)
	return 0.4 + 0.4 * speed + (0.2 if word["rush"] else 0.0)


## How far a word tilts its roll towards rare fish, with the Golden Lure's level.
static func boost(word: Dictionary, lure: int) -> float:
	return quality(word) * 1.5 + lure * 0.1


## How well a fight went, 0 to 1: the average of its words' quality.
static func fight_quality(words: Array) -> float:
	if words.is_empty():
		return 0.0
	var sum := 0.0
	for w: Dictionary in words:
		sum += quality(w)
	return sum / words.size()


## One fish from a pool ({name: weight}), each weight times 1 + boost x its tier, names in order.
static func roll(pool: Dictionary, boost_by: float, rand: Callable) -> String:
	var names := pool.keys()
	names.sort()
	var weights := []
	var total := 0.0
	for name: String in names:
		var w := float(pool[name]) * (1.0 + boost_by * int(GameData.constants["tiers"][GameData.fish[name]["rarity"]]))
		weights.append(w)
		total += w
	var left := float(rand.call()) * total
	for i in names.size():
		if i == names.size() - 1 or left < weights[i]:
			return names[i]
		left -= weights[i]
	return names[-1]


## A fish weighed: heavier the better the fight (q, 0 to 1), with a little luck.
## Returns {name, lb, size, rarity, icon}.
static func weigh(name: String, q: float, rand: Callable) -> Dictionary:
	var f: Dictionary = GameData.fish[name]
	var lo := float(f["lb"][0])
	var hi := float(f["lb"][1])
	var share := minf(1.0, (0.2 + 0.7 * q) * (0.85 + 0.3 * float(rand.call())))
	var lb := maxf(snappedf(lo + (hi - lo) * share, 0.1), lo)
	return {
		"name": name,
		"lb": lb,
		"size": snappedf((lb - lo) / (hi - lo), 0.01),
		"rarity": f["rarity"],
		"icon": f["icon"],
	}


## The fish a fight lands: rolled from the pool (the spot's, or a patch's) with the fight's quality and the
## Golden Lure tilting it rarer, then weighed.
static func land_fish(
	spot: Dictionary, ups: Dictionary, words: Array, rand: Callable, pool: Variant = null
) -> Dictionary:
	var q := fight_quality(words)
	var from: Dictionary = pool if pool != null else spot["pool"]
	return weigh(roll(from, q * 1.5 + int(ups.get("luck", 0)) * 0.1, rand), q, rand)


## The spot's trophy, landed by its last fight: always that fish, weighed by the fight.
static func land_trophy(spot: Dictionary, words: Array, rand: Callable) -> Dictionary:
	return weigh(spot["trophy"], fight_quality(words), rand)


## Whether the trip's end brings a bonus fish: nothing landed in its last third (and four words), or nothing
## landed at all. `landed`: [{i: bite index}].
static func bonus_due(passage: String, bites: Array, landed: Array) -> bool:
	var words := passage.split(" ").size()
	var last_end := 0
	if not landed.is_empty():
		var b: Dictionary = bites[int(landed[-1]["i"])]
		last_end = int(b["at"]) + int(b["len"])
	return words - last_end >= maxi(4, words / 3)


# --- the trip's result --------------------------------------------------------------------------------


static func accuracy(keys: int, errors: int) -> int:
	if keys + errors > 0:
		return int(floor(keys * 100.0 / (keys + errors)))
	return 100


## What a trip earns. `report`: cleared, snaps, keys, errors, ms. `landed`: [{name, lb}].
## Returns {cleared, lines: [[label, xp]], xp, haul, catches, wpm, accuracy}.
static func score_trip(spot: Dictionary, report: Dictionary, landed: Array) -> Dictionary:
	var cleared: bool = report["cleared"] and int(report["snaps"]) <= int(GameData.constants["snaps_allowed"])
	var minutes := maxi(int(report["ms"]), 1) / 60000.0
	var wpm := roundi(int(report["keys"]) / 5.0 / minutes)
	var acc := accuracy(int(report["keys"]), int(report["errors"]))
	var fish_xp := 0
	for c: Dictionary in landed:
		var f: Dictionary = GameData.fish[c["name"]]
		var tier_xp := float(GameData.constants["tier_xp"][f["rarity"]])
		fish_xp += roundi(tier_xp * (0.5 + float(c["lb"]) / float(f["lb"][1])) * float(spot["xp"]))
	var lines := [
		[String(TranslationServer.translate("Fish")), fish_xp],
		[String(TranslationServer.translate("Form")), maxi(0, (acc - 80) * 3) + mini(60, maxi(0, wpm - 20))],
		[
			String(TranslationServer.translate("Passage cleared")),
			roundi(float(GameData.constants["clear_xp"]) * float(spot["xp"])) if cleared else 0
		],
	]
	var xp := 0
	for l: Array in lines:
		xp += int(l[1])
	return {
		"cleared": cleared,
		"lines": lines,
		"xp": xp,
		"haul": landed.map(func(c: Dictionary) -> String: return c["name"]),
		"catches": landed.map(func(c: Dictionary) -> Dictionary: return {"name": c["name"], "lb": c["lb"]}),
		"wpm": wpm,
		"accuracy": acc,
	}


# --- patches and mastery ------------------------------------------------------------------------------
# Where to cast at a spot (owner, 2026-12-06): shimmering patches on the water, near the pier to far out, each
# with its own fish from the spot's pool, rarer further out (the trophy in the furthest). By the pier is a
# short cast: the start of a passage (the story doesn't move on). The furthest of three needs a better line.
# Patches stay; mastering a spot means landing all its fish and meeting all its goals.
# (Owner, 2026-12-08: two shimmers to a layer, the same fish in both, at different places; only one open at
# first. The near layer's second needs a Reel; the middle needs a Lure (its second, Lure 2); the far a Line (its
# second, Line 2). The near layer's second is the short cast; the first is a whole passage, so the story moves.)

const PATCH_NAMES := ["By the pier", "Out in the open", "The far water"]
## The weather and time of day now (main keeps it: {weather, time}; empty in tests, so nothing depends on them):
## some fish only come out in theirs (fish.json `when`, a spot's `extra`), and the weather changes a trip
## (trip_params).
static var now := {}


## Whether a fish's `when` ({weather: [...]} or {time: [...]}) holds now.
static func in_season(when: Dictionary) -> bool:
	if when.has("weather") and not str(now.get("weather", "")) in when["weather"]:
		return false
	if when.has("time") and not str(now.get("time", "")) in when["time"]:
		return false
	return not now.is_empty()


## A spot's patches, near to far: [{id, n, name, short, pool, trophy, needs}], up to three, the spot's fish
## shared out commonest first (more in the nearer ones when they don't split evenly).
static func patches(spot: Dictionary) -> Array:
	var tiers: Dictionary = GameData.constants["tiers"]
	var pool: Dictionary = spot["pool"]
	var fish := pool.keys()
	fish.sort_custom(
		func(a: String, b: String) -> bool:
			var ka := [int(tiers[GameData.fish[a]["rarity"]]), -float(pool[a]), a]
			var kb := [int(tiers[GameData.fish[b]["rarity"]]), -float(pool[b]), b]
			for i in 3:
				if ka[i] != kb[i]:
					return ka[i] < kb[i]
			return false
	)
	var k := mini(3, fish.size())
	var out := []
	var from := 0
	for i in k:
		var size := fish.size() / k + (1 if i < fish.size() % k else 0)
		var names := fish.slice(from, from + size)
		from += size
		var p_pool := {}
		for n: String in names:
			p_pool[n] = pool[n]
		(
			out
			. append(
				{
					"id": "p%d" % i,
					"n": i,
					"layer": i,
					"name": PATCH_NAMES[i],
					"short": false,
					"pool": p_pool,
					"trophy": spot.get("trophy") if i == k - 1 else null,
					"needs": [null, ["luck", 1], ["line", 1]][i],
				}
			)
		)
	# The spot's fish that only come out in some weather or at some time (spot `extra`: {name: {weight, layer}}),
	# in their layer's shimmers while it holds.
	var extra: Dictionary = spot.get("extra", {})
	for name: String in extra:
		if in_season(GameData.fish[name].get("when", {})):
			var e: Dictionary = extra[name]
			var pool_of: Dictionary = out[clampi(int(e["layer"]), 0, k - 1)]["pool"]
			pool_of[name] = float(e["weight"])
	# Each layer's second shimmer: the same fish, the next level of the same gear (the near one a Reel, a short
	# cast).
	for i in k:
		var second: Dictionary = out[i].duplicate(true)
		second["id"] = "p%d_b" % i
		second["n"] = k + i
		second["short"] = i == 0
		var needs: Variant = out[i]["needs"]
		second["needs"] = ["reel", 1] if needs == null else [needs[0], int(needs[1]) + 1]
		out.append(second)
	return out


## One of a spot's patches by id, or an empty Dictionary.
static func patch(spot: Dictionary, id: String) -> Dictionary:
	for p: Dictionary in patches(spot):
		if p["id"] == id:
			return p
	return {}


## Whether this gear reaches a patch.
static func patch_open(p: Dictionary, ups: Dictionary) -> bool:
	return p["needs"] == null or int(ups.get(p["needs"][0], 0)) >= int(p["needs"][1])


## What a locked patch needs, in words, or "".
static func patch_needs(p: Dictionary) -> String:
	if p["needs"] == null:
		return ""
	var u := GameData.upgrade(p["needs"][0])
	var n := int(p["needs"][1])
	return (
		String(TranslationServer.translate("Needs %s level %d")) % [u["name"], n]
		if n > 1
		else String(TranslationServer.translate("Needs a %s")) % u["name"]
	)


## The fish a patch has: its pool, then its trophy.
static func patch_fish(p: Dictionary) -> Array:
	var names: Array = p["pool"].keys()
	names.sort()
	if p["trophy"] != null:
		names.append(p["trophy"])
	return names


## The fish a spot has: its pool, then its trophy.
static func spot_fish(spot: Dictionary) -> Array:
	var names: Array = spot["pool"].keys()
	names.sort()
	if spot.get("trophy") != null:
		names.append(spot["trophy"])
	return names


## A spot mastered: every goal met and every fish it has landed at least once.
static func mastered(save: Dictionary, spot: Dictionary) -> bool:
	if save["stars"].get(str(int(spot["id"])), []).size() < spot["goals"].size():
		return false
	for n: String in spot_fish(spot):
		if not n in save["collection"]:
			return false
	return true


## The start of a passage, for a short cast: whole sentences up to about 45% of its words (at least one).
static func short_passage(passage: String) -> String:
	var re := RegEx.new()
	re.compile("(?<=[.?!])\\s+")
	var sentences := []
	var last := 0
	for m in re.search_all(passage):
		sentences.append(passage.substr(last, m.get_start() - last))
		last = m.get_end()
	sentences.append(passage.substr(last))
	var total := passage.split(" ").size()
	var taken := []
	var n := 0
	for s: String in sentences:
		n += s.split(" ").size()
		taken.append(s)
		if n >= total * 0.45:
			break
	return " ".join(PackedStringArray(taken))


# --- the tuning ---------------------------------------------------------------------------------------
# Half a minute of calm typing sets the pace (WORLDS.md): a little under the speed typed, so the first goals are
# within reach; trips raise it.

## (Owner, 2026-12-08: 20 seconds, down from the prototype's 30.)
const TUNING_MS := 20000
const TUNING_EASE := 0.85
const MIN_PACE := 8


## The tuning's result from what was typed in it: {wpm, pace, accuracy}, or {} with too little typed to tell.
static func tune_result(keys: int, errors: int, ms: int) -> Dictionary:
	if keys < 10:
		return {}
	var wpm := maxi(MIN_PACE, roundi(keys / 5.0 / (maxi(ms, 1) / 60000.0)))
	return {"wpm": wpm, "pace": maxi(MIN_PACE, roundi(wpm * TUNING_EASE)), "accuracy": accuracy(keys, errors)}


## The tuning's text: Odile's galley notes in a shuffled order.
static func tuning_text(shuffle := true) -> String:
	var notes := GameData.tuning_notes().duplicate()
	if shuffle:
		notes.shuffle()
	return " ".join(PackedStringArray(notes))


## What a practice cast off the pier brings in (Game.practice_catch): junk seven times in ten ({kind: "junk",
## name, icon}), else a small fish weighed as a so-so fight ({kind: "fish", name, lb, ...}).
static func practice_catch(rand: Callable = default_rand()) -> Dictionary:
	var h: Dictionary = GameData.home
	if rand.call() < float(h["practice_junk"]):
		var junk: Array = h["junk"]
		var j: Array = junk[mini(junk.size() - 1, int(floor(rand.call() * junk.size())))]
		return {"kind": "junk", "name": j[0], "icon": j[1]}
	var fish := weigh(roll(h["practice_pool"], 0.0, rand), 0.2, rand)
	fish["kind"] = "fish"
	return fish


## Whether a spot is fishable in this build: the demo (constants `demo_path`, 0 for the full game) has only the
## path's first spots.
static func in_build(spot: Dictionary) -> bool:
	var last := int(GameData.constants.get("demo_path", 0))
	return last == 0 or (spot["path"] != null and int(spot["path"]) <= last)


## A spot's difficulty in pips, 1 to 5, from its stretch (70% is one pip, 120% five; MapLive.difficulty).
static func difficulty(spot: Dictionary) -> int:
	return clampi(roundi((float(spot["stretch"]) - 0.6) / 0.12), 1, 5)


## Every spot in map order: the path first, then the side spots.
static func map_spots() -> Array:
	var side := GameData.spots.filter(func(s: Dictionary) -> bool: return s["path"] == null)
	return GameData.path() + side


## Every goal met at every spot the demo has (Game.demo_mastered?).
static func demo_mastered(stars: Dictionary) -> bool:
	for s: Dictionary in GameData.path():
		if in_build(s) and stars.get(str(int(s["id"])), []).size() < s["goals"].size():
			return false
	return true


## How many spots there are to fish in this build (Choose location waits for a second, owner 2026-12-08).
static func open_spots(save: Dictionary) -> int:
	return GameData.spots.filter(func(sp: Dictionary) -> bool: return in_build(sp) and is_open(save, sp)).size()


## Whether a shuttle look can be flown: the first from the start, some once a level is reached, the rest once
## bought (save's shuttles).
static func shuttle_open(save: Dictionary, look: Dictionary) -> bool:
	var u: Dictionary = look["unlock"]
	if u.has("start"):
		return true
	if u.has("level"):
		return int(save["level"]) >= int(u["level"])
	return look["id"] in save.get("shuttles", [])
