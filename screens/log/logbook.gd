class_name Logbook
extends ScreenWindow
## The logbook (the prototype's LogbookLive): lifetime numbers, the pace, the collection (every fish, dark
## until caught), how far each open spot's passages have been read, and the newest trips.


func _init() -> void:
	super(tr("Logbook"))


func build() -> void:
	var d: Dictionary = Save.data
	var stats := HBoxContainer.new()
	stats.add_theme_constant_override("separation", 10)
	for st: Array in [
		[tr("Trips"), str(int(d["trips"]))],
		[tr("Fish landed"), str(int(d["fish_caught"]))],
		[tr("Money made"), Fmt.coins(int(d.get("money_earned", 0)))],
		[tr("Best WPM"), str(int(d["best_wpm"]))]
	]:
		var c := VBoxContainer.new()
		c.add_theme_constant_override("separation", -2)
		c.add_child(label(st[0], 10, DIM))
		c.add_child(label(st[1], 16, GOLD))
		stats.add_child(c)
	body.add_child(stats)
	rule()
	heading(tr("Your pace"))
	var pace: Dictionary = d["pace"].get("key", {})
	if pace.has("tuned"):
		var line := tr("Keyboard: %d words a minute. You started at %d") % [int(pace["wpm"]), int(pace["tuned"])]
		if int(pace.get("best", 0)) > int(pace["wpm"]):
			line += tr("; your best is %d") % int(pace["best"])
		body.add_child(wrapped(line + ".", INK))
	else:
		body.add_child(wrapped(tr("Not tuned yet.")))
	(
		body
		. add_child(
			wrapped(
				tr(
					# gdlint: ignore=max-line-length
					"The water follows your pace: it's measured from the calm typing on your trips, so it rises as you get faster. Retune your reel from the menu."
				)
			)
		)
	)
	rule()
	var all := Purse.sort_fish(GameData.fish.keys())
	heading(tr("Collection · %d of %d") % [d["collection"].size(), all.size()])
	var grid := HFlowContainer.new()
	grid.add_theme_constant_override("h_separation", 3)
	grid.add_theme_constant_override("v_separation", 2)
	for f: String in all:
		grid.add_child(fish_icon(f, f in d["collection"]))
	body.add_child(grid)
	rule()
	heading(tr("Read"))
	body.add_child(wrapped(tr("Every trip types the spot's next passage, in order, until you've read them all.")))
	for s: Dictionary in Rules.map_spots():
		if not Rules.in_build(s) or not Rules.is_open(d, s):
			continue
		var total := GameData.passages(int(s["id"])).size()
		var read := mini(int(d["read"].get(str(int(s["id"])), 0)), total)
		var row := HBoxContainer.new()
		var n := label(s["name"], 10, INK)
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(n)
		row.add_child(label(tr("%d of %d") % [read, total], 10, GOLD))
		body.add_child(row)
	rule()
	heading(tr("Lately"))
	var log: Array = d.get("log", [])
	if log.is_empty():
		body.add_child(wrapped(tr("No trips yet.")))
		return
	var table := GridContainer.new()
	table.columns = 6
	table.add_theme_constant_override("h_separation", 6)
	table.add_theme_constant_override("v_separation", 0)
	for h: String in [tr("When"), tr("Where"), tr("WPM"), tr("Acc."), tr("Fish"), tr("Best")]:
		table.add_child(label(h, 10, DIM))
	for t: Dictionary in log:
		var col := INK if t["cleared"] else DIM
		var when := Time.get_datetime_dict_from_unix_time(int(t["at"]) + _tz())
		table.add_child(
			label(
				(
					"%s %d %02d:%02d"
					% [_month(int(when["month"])), int(when["day"]), int(when["hour"]), int(when["minute"])]
				),
				10,
				col
			)
		)
		table.add_child(
			label(GameData.spot(int(t["spot"]))["name"] + ("" if t["cleared"] else tr(" (out of line)")), 10, col)
		)
		table.add_child(label(str(int(t["wpm"])), 10, col))
		table.add_child(label("%d%%" % int(t["accuracy"]), 10, col))
		table.add_child(label(str(int(t["fish"])), 10, col))
		if t["best"] != "":
			table.add_child(fish_icon(t["best"]))
		else:
			table.add_child(label("", 10, col))
	body.add_child(table)


## The device's time zone offset in seconds.
static func _tz() -> int:
	return int(Time.get_time_zone_from_system()["bias"]) * 60


static func _month(m: int) -> String:
	return ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"][m - 1]
