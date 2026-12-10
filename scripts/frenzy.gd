class_name Frenzy
extends RefCounted
## A feeding frenzy (owner, 2026-12-10: "catch a BUNCH of fish at once... just for the dopamine"): for a short
## while the water boils with small fish. Steer the lure onto one and press: it's caught at once and flies onto a
## pile on the pier. Catches close together build a chain, each one a note higher. Nothing to lose, no line to
## watch; at the end, the total. Run by SwimTest (F or Y in its test), which moves the lure and draws the fish.

const SECS := 15.0
## How many fish are in the water at a time, how near the lure one must be to catch it, and a chain's gap.
const SCHOOL := 8
const GRAB := 10.0
const CHAIN_GAP := 1.6
## Where caught fish land: a pile on the pier by the bucket, in frame pixels.
const PILE := Vector2(60, 113)

var t := 0.0
var caught := 0
var chain := 0
var best_chain := 0
## Each fish: [position, velocity, facing, age].
var fish: Array = []
## Each fish in the air: [from, seconds flying].
var flying: Array = []
var _last := -9.0
var _water: Rect2


func _init(water: Rect2) -> void:
	_water = water
	for i in SCHOOL:
		fish.append(_spawn(true))


func done() -> bool:
	return t >= SECS


func _spawn(anywhere: bool) -> Array:
	var w := _water.grow(-6.0)
	var p := Vector2(randf_range(w.position.x, w.end.x), randf_range(w.position.y, w.end.y))
	if not anywhere:
		# (New ones come in from the far side, so the school keeps arriving.)
		p.x = w.end.x - randf_range(0.0, 20.0)
	var v := Vector2.from_angle(randf_range(0.0, TAU)) * randf_range(8.0, 16.0)
	return [p, v, v.normalized(), 0.0]


func step(delta: float) -> void:
	t += delta
	if t - _last > CHAIN_GAP:
		chain = 0
	var w := _water.grow(-4.0)
	for f: Array in fish:
		var p: Vector2 = f[0]
		var v: Vector2 = f[1]
		# Darting about: a wander, a turn back from the edges.
		v = v.rotated(randf_range(-2.0, 2.0) * delta)
		if not w.has_point(p + v * 0.5):
			v = v.lerp((w.get_center() - p).normalized() * v.length(), 0.3)
		f[0] = (p + v * delta).clamp(_water.position, _water.end)
		f[1] = v
		var face: Vector2 = f[2]
		f[2] = face.lerp(v.normalized(), 1.0 - exp(-delta * 6.0)).normalized()
		f[3] = float(f[3]) + delta
	for a: Array in flying:
		a[1] = float(a[1]) + delta
	flying = flying.filter(func(a: Array) -> bool: return float(a[1]) < FLIGHT)


## The fish nearest the lure, if one is near enough to catch (index into `fish`, or -1).
func near(lure: Vector2) -> int:
	var best := -1
	var d := GRAB
	for i in fish.size():
		var at: Vector2 = fish[i][0]
		if at.distance_to(lure) < d:
			d = at.distance_to(lure)
			best = i
	return best


## A press with the lure at `lure`: the fish under it caught (true), another coming in for it.
func grab(lure: Vector2) -> bool:
	var i := near(lure)
	if i < 0 or done():
		return false
	flying.append([fish[i][0], 0.0])
	fish[i] = _spawn(false)
	caught += 1
	chain = chain + 1 if t - _last <= CHAIN_GAP else 1
	best_chain = maxi(best_chain, chain)
	_last = t
	return true


const FLIGHT := 0.5


## Where a caught fish is on its way to the pile: an arc up and over.
static func arc(from: Vector2, k: float) -> Vector2:
	var e := smoothstep(0.0, 1.0, k)
	return from.lerp(PILE, e) + Vector2(0, -22.0 * sin(PI * e))
