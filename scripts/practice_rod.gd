class_name PracticeRod
## The practice cast's rod (Home; owner, 2026-12-08: "more realistic", taking it out and putting it away too): an
## overhead cast as it's done. Taken out: slid up out of the cloak upright, then tipped forward ready. The back
## cast: lifted, quicker as it goes, stopping just past upright, a moment's pause while the line goes out behind.
## The forward cast: driven hard and stopped short, the lure let go at the stop, the tip following the line down,
## then lifted to take up the slack. Put away: raised upright, drawn in to the chest, slid down into the cloak. The
## rod bends against the way it's moving and quivers after the stop. Times are Home's CAST_*; `t` is seconds into
## the cast, `base` the angler's drawing origin (position + Angler.STAND_OFFSET).

const ARM := 0.35
const BACK := 0.6
const FLY := 0.75
const SPLASH := 1.4
const REEL := 1.85
const LAND := 3.35
const END := 3.95
## The rod's angle at rest (degrees from pointing right, up negative), its length.
const REST := -40.0
const LENGTH := 17.0
## Taken out until here (slid up, then tipped forward); raised upright until STOW, then slid away.
const DRAWN := 0.22
const STOW := 3.6
const UPRIGHT := -84.0
## Where the hand is (from `base`): at the cloak, at the chest, and the shoulder with the hand on the arm.
const CLOAK := Vector2(75, 101)
const CHEST := Vector2(77, 97)
const SHOULDER := Vector2(74, 100)
const ON_ARM := Vector2(6, -3)


## The rod's angle (degrees) at `t`.
static func angle(t: float) -> float:
	if t < DRAWN:
		return UPRIGHT
	if t < ARM:
		return lerpf(UPRIGHT, -50.0, smoothstep(DRAWN, ARM, t))
	if t < BACK:
		return lerpf(-50.0, -108.0, smoothstep(ARM, BACK, t))
	if t < BACK + 0.05:
		return lerpf(-108.0, -110.0, (t - BACK) / 0.05)
	if t < FLY:
		# Driven forward, quickest at the stop.
		var k := (t - BACK - 0.05) / (FLY - BACK - 0.05)
		return lerpf(-110.0, -32.0, k * k)
	if t < SPLASH:
		return lerpf(-32.0, -15.0, 1.0 - pow(1.0 - (t - FLY) / (SPLASH - FLY), 2.0))
	if t < REEL:
		return lerpf(-15.0, REST, smoothstep(SPLASH, REEL, t))
	if t < LAND:
		return REST
	return lerpf(REST, UPRIGHT, smoothstep(LAND, STOW, t))


## How much of the rod is out of the cloak (0..1).
static func out(t: float) -> float:
	if t < DRAWN:
		return 1.0 - pow(1.0 - t / DRAWN, 2.0)
	if t < STOW:
		return 1.0
	return 1.0 - smoothstep(STOW, END, t)


## The angler's arm turned with the rod (radians, for Angler.toss_turn): back with the back cast, through with the
## forward one.
static func arm_turn(t: float) -> float:
	if t < ARM or t >= LAND:
		return 0.0
	return deg_to_rad(clampf((angle(t) - REST) * 0.45, -35.0, 15.0))


static func hand(t: float, base: Vector2) -> Vector2:
	var arm := SHOULDER + ON_ARM.rotated(arm_turn(t))
	if t < DRAWN:
		return base + CLOAK.lerp(CHEST, smoothstep(0.0, DRAWN, t))
	if t < ARM:
		return base + CHEST.lerp(arm, smoothstep(DRAWN, ARM, t))
	if t < LAND:
		return base + arm
	if t < STOW:
		return base + arm.lerp(CHEST, smoothstep(LAND, STOW, t))
	return base + CHEST.lerp(CLOAK, smoothstep(STOW, END, t))


## How far the tip lags behind the rod's swing (degrees): against its turning speed, and a quiver after the stop.
static func bend(t: float) -> float:
	var speed := (angle(t) - angle(maxf(0.0, t - 0.02))) / 0.02
	var b := clampf(-speed * 0.02, -25.0, 25.0)
	if t > FLY:
		b += 12.0 * exp(-(t - FLY) * 14.0) * sin((t - FLY) * 45.0)
	return b


static func tip(t: float, base: Vector2) -> Vector2:
	return hand(t, base) + Vector2(LENGTH * out(t), 0).rotated(deg_to_rad(angle(t) + bend(t)))


## Where the lure is before it's cast: hanging just under the tip, trailing it as it swings (where the tip was a
## moment ago).
static func lure_before(t: float, base: Vector2) -> Vector2:
	return tip(maxf(0.0, t - 0.09), base) + Vector2(0, 3)


## The rod drawn bent (dark, with its lit top edge so it shows at night), its reel at the hand; returns the tip.
static func draw(c: CanvasItem, t: float, base: Vector2) -> Vector2:
	var h := hand(t, base)
	var a := angle(t)
	var b := bend(t)
	var tp := tip(t, base)
	var mid := h + Vector2(LENGTH * 0.5 * out(t), 0).rotated(deg_to_rad(a + b * 0.25))
	var pts := PackedVector2Array()
	for i in 7:
		var u := i / 6.0
		pts.append(h.lerp(mid, u).lerp(mid.lerp(tp, u), u))
	var under := PackedVector2Array()
	for p: Vector2 in pts:
		under.append(p + Vector2(0, 1))
	c.draw_polyline(under, Palette.CLOAK, 1.0)
	c.draw_polyline(pts, Palette.ROD_LIT, 1.0)
	# Its reel under the grip, always (owner, 2026-12-09); while reeling in, Angler.draw_reel draws the same reel
	# there with the hand on its crank.
	if t < REEL or t >= LAND:
		c.draw_rect(Rect2(h + Vector2(0, 1), Vector2(3, 3)), Palette.STONE)
	return tp
