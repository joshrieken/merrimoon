class_name Fight
extends RefCounted
## One trip's typing, as the prototype's Trip hook plays it (hooks.js): no drawing, only state and signals,
## with the clock passed in so tests can drive it. The trip scene calls tick() ten times a second and
## type_char() for each key.
##
## Tension climbs every tick in a fight (faster when idle, during a fish's run, and with hazard jolts); each
## correct key reels REEL off, always; a typo in a fight adds params.typo. At 100 the line snaps: the fish gets
## away, two seconds to tie on a spare, tension back to 0. params.snaps spares; a snap with none left ends the
## trip. A fight is won when its last word is typed (fight_won: the scene lands the fish with Rules).

signal fight_started(bite: Dictionary)
signal fight_won(index: int, words: Array)
signal snapped(spares_left: int)
signal rush_changed(on: bool)
signal slipped
signal hazard_hit(icon: String)
signal run_started
signal finished(report: Dictionary)

const TICK_MS := 100
const STREAK_FOR_RUSH := 30
const SNAP_LOCK_MS := 2000
const RUN_MS := 1500
const CHUM_MS := 5000

var text: String
var params: Dictionary
var bites: Array

var active := false
var done := false
var index := 0
var keys := 0
var errors := 0
var snaps := 0
var tension := 0.0
var fight := {}
var next_bite := 0
var streak := 0
var rush := false
var words: Array = []

var _chars: Array = []
var _ticks := 0
var _rush_ticks := 0
var _word_errors := 0
var _word_start := 0
var _start := 0
var _last_input := 0
var _locked_until := -1
var _run_until := -1
var _frozen_until := -1
var _cooldowns := {}


func _init(passage: String, trip_params: Dictionary, planned_bites: Array) -> void:
	text = passage
	params = trip_params
	bites = planned_bites
	var tokens := passage.split(" ")
	for i in tokens.size():
		_chars.append(tokens[i].length() + (1 if i < tokens.size() - 1 else 0))


func start(now: int) -> void:
	active = true
	_start = now
	_last_input = now
	_word_start = now


func locked() -> bool:
	return _locked_until >= 0


func running(now: int) -> bool:
	return now < _run_until


## The tick, ten times a second.
func tick(now: int, rand: Callable = Rules.default_rand()) -> void:
	if not active:
		return
	_unlock_if_due(now)
	_ticks += 1
	if rush:
		_rush_ticks += 1
	# Between bites the line is slack: tension eases off, and nothing pulls.
	if fight.is_empty() and not locked() and tension > 0:
		_pull(-3.0, now)
	if not fight.is_empty() and now >= _frozen_until and not locked():
		if not running(now) and float(rand.call()) < float(params["run_chance"]):
			_run_until = now + RUN_MS
			run_started.emit()
		# A pause lets the fish pull harder and harder: from 0.8 s idle up to four times by 2.3 s.
		var idle := now - _last_input
		var idle_mult := 1.0 + minf(3.0, maxf(0.0, idle - 800) / 500.0)
		_pull(float(params["drag"]) * (3.5 if running(now) else 1.0) * idle_mult, now)
		var h: Variant = params.get("hazard_hit")
		if active and h != null and float(rand.call()) < float(h["chance"]) and float(h["damage"]) > 0:
			_pull(float(h["damage"]), now)
			hazard_hit.emit(h["icon"])


## One typed character.
func type_char(ch: String, now: int) -> void:
	if not active:
		return
	_unlock_if_due(now)
	if locked():
		return
	_last_input = now
	if index < text.length() and ch == text[index]:
		_hit(now)
	else:
		_miss(now)


## The trip screen's running numbers (the prototype's stats()): words a minute so far and accuracy, 0-100.
func live_stats(now: int) -> Array:
	var mins := maxf(0.01, float(now - _start) / 60000.0) if active or done else 0.01
	var typed := keys + errors
	return [roundi(keys / 5.0 / mins), (keys * 100) / typed if typed > 0 else 100]


## Milliseconds until a skill can be used again (0 when ready).
func rest_left(id: String, now: int) -> int:
	return maxi(0, int(_cooldowns.get(id, 0)) - now)


## A skill used (anchor, chum, net); false while it rests or the line is down.
func use_skill(skill: Dictionary, now: int) -> bool:
	_unlock_if_due(now)
	var id: String = skill["id"]
	if not active or locked() or _cooldowns.get(id, 0) > now:
		return false
	match id:
		"anchor":
			tension = 0.0
		"chum":
			_frozen_until = now + CHUM_MS
		"net":
			var space := text.find(" ", index)
			index = text.length() if space == -1 else space + 1
			_word_errors = 0
			_word_done(true, now)
			if index >= text.length():
				_finish(true, now)
	_cooldowns[id] = now + int(float(skill["cooldown"]) * 1000)
	return true


func _hit(now: int) -> void:
	var word_ended := text[index] == " "
	index += 1
	keys += 1
	streak += 1
	if streak >= STREAK_FOR_RUSH and not rush and params["streak"] != false:
		_set_rush(true)
	# Every correct key takes the same off, however tight the line: typing always helps.
	_pull(-Rules.REEL, now)
	if word_ended:
		_word_done(false, now)
	if index >= text.length():
		_word_done(false, now)
		_finish(true, now)


func _miss(now: int) -> void:
	errors += 1
	_word_errors += 1
	streak = 0
	if rush:
		_set_rush(false)
	slipped.emit()
	if not fight.is_empty():
		_pull(float(params["typo"]), now)


func _word_done(net: bool, now: int) -> void:
	if done or words.size() >= _chars.size():
		return
	var n := words.size()
	(
		words
		. append(
			{
				"chars": _chars[n],
				"errors": 0 if net else _word_errors,
				"ms": now - _word_start,
				"rush": rush,
				"net": net,
			}
		)
	)
	_word_errors = 0
	_word_start = now
	n = words.size()
	if not fight.is_empty() and n >= int(fight["at"]) + int(fight["len"]):
		var f := fight
		fight = {}
		_run_until = -1
		fight_won.emit(int(f["i"]), words.slice(int(f["at"]), int(f["at"]) + int(f["len"])))
	if fight.is_empty() and next_bite < bites.size() and n == int(bites[next_bite]["at"]):
		var bite: Dictionary = bites[next_bite]
		fight = {"i": next_bite, "at": int(bite["at"]), "len": int(bite["len"])}
		next_bite += 1
		tension = maxf(tension, 20.0)
		fight_started.emit(fight)


func _set_rush(on: bool) -> void:
	rush = on
	if not on:
		streak = 0
	rush_changed.emit(on)


func _pull(amount: float, now: int) -> void:
	if locked():
		return
	# Where the line can't break (the first spot) the tension stops short: a pause tops out at 80%, a run at 92%.
	var top := 100.0
	if params["snap"] == false:
		top = 92.0 if running(now) else 80.0
		if not running(now) and tension > 80.0 and amount > 0:
			amount = -1.5
			top = 92.0
	tension = clampf(tension + amount, 0.0, top)
	if tension >= 100.0:
		_snap(now)


func _snap(now: int) -> void:
	snaps += 1
	if snaps > int(params["snaps"]):
		_finish(false, now)
		return
	_locked_until = now + SNAP_LOCK_MS
	if rush:
		_set_rush(false)
	streak = 0
	fight = {}
	_run_until = -1
	snapped.emit(int(params["snaps"]) - snaps)


func _unlock_if_due(now: int) -> void:
	if locked() and now >= _locked_until:
		_locked_until = -1
		tension = 0.0


func _finish(cleared: bool, now: int) -> void:
	if done:
		return
	done = true
	active = false
	(
		finished
		. emit(
			{
				"cleared": cleared,
				"snaps": mini(snaps, int(params["snaps"]) + 1),
				"keys": keys,
				"errors": errors,
				"ms": maxi(1, now - _start),
				"flow": roundi(_rush_ticks * 100.0 / _ticks) if _ticks > 0 else 0,
				"words": words,
			}
		)
	)
