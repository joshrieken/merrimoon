class_name Angler
extends Node2D
## The hooded angler, rigged from parts rendered from the web prototype's scene (art/angler, full 320x180 frames
## in scene coordinates) and moved the way its style.css moves them: standing about (blinking), sitting down on
## the pier's edge with the legs swinging over the water, leaning into a cast, nodding at a bite, flinching at a
## slip, cheering a cleared passage, slumping when the line runs out; and, standing about between trips, the
## prototype's idle moves (move(), started by Home): hands clasped or rubbed warm, an arm stretched up, the weight
## shifted, a gaze up at the sky, a look down at the bucket, a pebble skimmed, the cloak opened (the comm checked
## inside it, the head bent to it and shaken) or flapped to air it.
##
## The main scene draws the rod and line from rod_hand() to rod_tip().

const EYE := Palette.EYE
const EYE_CHEER := Palette.GOLD
## Standing is the seated art moved back along the pier and up (style.css: translate(-2px, -8px)).
const STAND_OFFSET := Vector2(-2, -8)
const NECK := Vector2(69, 95)
const KNEE := Vector2(79, 113)
const HIPS := Vector2(70, 110)
const HAND := Vector2(83, 101)
const TIP := Vector2(128, 70)
const EYES := [Vector2(69, 91), Vector2(72, 91)]
## The dark of the face inside the hood (art/angler/head.png): the eyes never go outside it, whatever their glance.
const FACE := Rect2(67, 88, 7, 7)
## Where the angler stands between trips: at the edge, just past the bucket, where they sit to cast (the
## prototype's --stand-x, -2 there, is 0 here). walk_to still moves them, for the opening.
const HOME_X := 0.0
const WALK_SPEED := 24.0
## The middle of the standing figure (stand_body's art spans x 59 to 74).
const CENTER_X := 66.5
## The head's turned frames go HEAD_TURN degrees either way; it shows at most HEAD_TILT.
const HEAD_TURN := 20
const HEAD_TILT := 8

var seated := false
var mood := ""
var _parts := {}
var _t := 0.0
var _blink_at := 3.0
var _blink_until := 0.0
var _head_tween: Tween
var _eyes: Node2D
var walking := false
## Facing left (walking left along the pier): the whole figure mirrored about its middle.
var facing_left := false:
	set(v):
		if v != facing_left:
			# The turn, as sprites do it: the eyes slide to the middle of the hood a moment, then the flip.
			_turn_until = _t + 0.06
		facing_left = v
		if _rig:
			_rig.scale.x = -1.0 if v else 1.0
			_rig.position.x = 2.0 * CENTER_X if v else 0.0
## How far the body and head drop (pixels) while the feet stay put: setting the bucket down.
var crouch := 0.0
var _rig: Node2D
var _head_px: Sprite2D
var _head_turns: Array[Texture2D] = []
var _head_deg := 0
## The Moonpager in hand for a call with Odile (the prototype's .handset): "" (put away), "ring" (glowing inside
## the cloak), "part" (the hand easing the cloak open, the prototype's ring-part-g), "open" (the cloak held open,
## the Moonpager glowing in the dark inside, ring-open-g), "held" (at the side, ringing), "call" (held out in
## front like a video call, its screen lighting the hood).
var call_pose := "":
	set(v):
		call_pose = v
		_pose_t = 0.0
var _pose_t := 0.0
## The idle moves going on: {name: [seconds in, seconds long]} (style.css "Idle"; several at once, as clasped
## with rub, or cloak with cloak_glow and peek_in). Names: clasped, rub, stretch, toss, shuffle, gaze, bucket,
## peek_in, no_news, cloak_part, cloak, cloak_glow, flap, throw.
var _moves := {}
var _eye_off := Vector2.ZERO
var _body_off := Vector2.ZERO
## On a trip (the prototype's on-trip): the eyes on the water, the legs swinging quicker, no looking about.
var on_trip := false
## How hard the line pulls (main sets it): "" , "tense" (over half) or "danger" (over 80%, eyes white).
var strain := ""
## A streak going (eyes gold); a fish running (the head straining).
var rush := false
var running := false
var _thrill := -1.0
var _turn_until := -1.0
## A typo or a snap: the eyes go pink a moment (style.css hurt).
var _hurt_until := -1.0
## Carrying the bucket (the landing): the near arm hangs at the side, the hand on its handle.
var carrying := false
## The rod (main draws it from rod_hand() to rod_tip()): how far out of the hand, 0 stowed (the arm resting in
## the lap, the prototype's no-rod and lap-arm) to 1; and how far below its fishing angle it's held, in degrees.
var rod_reach := 1.0
var rod_drop := 0.0
## The practice cast drives the toss arm's swing itself (home.gd), so the hand stays on the rod it draws.
var toss_driven := false
var toss_turn := 0.0
## Reacting to a line of Odile's (react()): eyes, a mark over the hood, and nudges, as the prototype's REACTIONS.
var rx_eyes := ""
var rx_mark := ""
var _rx_head := Vector2.ZERO
var _rx_body := Vector2.ZERO
var _rx_hand := Vector2.ZERO
var _rx_frames: Array = []
var _rx_i := 0
var _rx_left := 0.0
var _rx_again := -1.0
var _rx_name := ""


func _ready() -> void:
	_rig = Node2D.new()
	add_child(_rig)
	for name: String in ["leg_a", "leg_b", "stand_body", "sit_body", "sit_arm", "shin", "head"]:
		var s := Sprite2D.new()
		s.texture = load("res://art/angler/%s.png" % name)
		s.centered = false
		_rig.add_child(s)
		_parts[name] = s
	_pivot(_parts["head"], NECK)
	# The head as shown: one of its turned frames (tools/art/head_turns.py), not the sprite turned (owner,
	# 2026-12-09: turning the sprite sheared the face's rim out past the hood). The head sprite itself still
	# carries the turn, unseen, for the eyes and whatever reads it.
	_head_px = Sprite2D.new()
	_head_px.centered = false
	_head_px.offset = -NECK
	_rig.add_child(_head_px)
	_parts["head"].self_modulate = Color(1, 1, 1, 0)
	for i in HEAD_TURN * 2 + 1:
		_head_turns.append(load("res://art/angler/head_turn/%02d.png" % i))
	_pivot(_parts["shin"], KNEE)
	_pivot(_parts["sit_body"], HIPS)
	_pivot(_parts["sit_arm"], HIPS)
	# Children draw in order: the shin behind the body, the head on top.
	_rig.move_child(_parts["shin"], 0)
	# The eyes glow in the hood, drawn over the head.
	_eyes = Node2D.new()
	_eyes.draw.connect(_draw_eyes)
	_rig.add_child(_eyes)
	stand()


func _pivot(s: Sprite2D, at: Vector2) -> void:
	s.offset = -at
	s.position = at


func _process(delta: float) -> void:
	_t += delta
	_flex(delta)
	# (No blinking with reduced motion: hooks.js only blinks when motionOk.)
	if _t >= _blink_at and Settings.motion_ok():
		_blink_until = _t + 0.12
		_blink_at = _t + randf_range(2.5, 6.0)
	if seated and mood == "":
		# The legs swing over the water (style.css swing: -7deg to 6deg, 3.2 s each way, 2.2 s on a trip); held
		# still, tucked back a little, while the line is tight.
		var shin: Sprite2D = _parts["shin"]
		if strain != "":
			shin.rotation_degrees = move_toward(shin.rotation_degrees, -5.0, 30.0 * delta)
		else:
			var half := 2.2 if on_trip else 3.2
			var u := (1.0 - cos(_t / half * PI)) / 2.0
			shin.rotation_degrees = lerpf(-7.0, 6.0, u)
	if not seated:
		# Walking: a step every 0.15 s, one leg lifting, the body rising a pixel with it. Crouching: the body
		# and head drop while the feet stay.
		var bob := 0.0
		if walking:
			# The walk cycle (style.css stride): each foot plants and slides back, lifts and swings forward, half a
			# step apart; a dip at each footfall (walk-bob).
			_parts["leg_a"].position = _stride(fmod(_t, 0.6) / 0.6)
			_parts["leg_b"].position = _stride(fmod(_t + 0.3, 0.6) / 0.6)
			bob = -0.1 + 0.5 * cos(_t / 0.3 * TAU)
		else:
			_parts["leg_a"].position = Vector2.ZERO
			_parts["leg_b"].position = Vector2.ZERO
		_parts["stand_body"].position = Vector2(_body_off.x, bob + round(crouch) + _body_off.y)
		_parts["head"].position = NECK + STAND_OFFSET + _parts["stand_body"].position + _rx_head
		_parts["head"].set_meta("rx", _rx_head)
	_pose_t += delta
	_still_t = 0.0 if walking or seated or not call_pose in ["", "ring"] else _still_t + delta
	_idle_step(delta)
	_rx_step(delta)
	_parts["head"].position += _rx_head - _parts["head"].get_meta("rx", Vector2.ZERO)
	_parts["head"].set_meta("rx", _rx_head)
	# The thrill: a jittery little jump of joy, the whole figure (style.css thrill, in steps).
	var hop := 0.0
	if _thrill >= 0.0:
		_thrill += delta
		hop = [0, -2, 0, -3, -1, -2, 0][mini(int(_thrill / 0.09), 6)]
		if _thrill > 0.6:
			_thrill = -1.0
	_rig.position.y = _rx_body.y + hop
	_rig.position.x = (2.0 * CENTER_X if facing_left else 0.0) + _rx_body.x
	_show_head()
	_eyes.queue_redraw()


## The head's turned frame nearest its turn, at most HEAD_TILT either way (past that its 14 pixels can't keep the
## face's rim inside the hood).
func _show_head() -> void:
	var head: Sprite2D = _parts["head"]
	_head_deg = clampi(roundi(head.rotation_degrees), -HEAD_TILT, HEAD_TILT)
	_head_px.texture = _head_turns[_head_deg + HEAD_TURN]
	_head_px.position = head.position
	_head_px.visible = head.visible


# --- drawn over the parts: the eyes, a reaction's mark, the Moonpager -------------------------------------

const C_GOLD := Palette.GOLD
const C_INK := Palette.SHADOW
const C_CLOAK_LIT := Palette.CLOAK_LIT
const C_CLOAK_DARK := Palette.DEEP_NIGHT
const C_CLOAK := Palette.CLOAK
const C_HS := Palette.SLATE
const C_HS_LIT := Palette.GLOW
const C_HAND := Palette.DIM
const C_WAVES := Palette.EYE
## Each reaction's eyes (scene.ex .rx-eyes), in the art's pixels; half-pixel shapes rounded to whole ones.
const RX_EYES := {
	"half": [Rect2(69, 92, 1, 1), Rect2(72, 92, 1, 1)],
	"shut": [Rect2(69, 92, 1, 1), Rect2(72, 92, 1, 1)],
	"wide": [Rect2(69, 90, 2, 2), Rect2(72, 90, 2, 2)],
	"happy":
	[
		Rect2(68, 91, 1, 1),
		Rect2(69, 90, 1, 1),
		Rect2(70, 91, 1, 1),
		Rect2(71, 91, 1, 1),
		Rect2(72, 90, 1, 1),
		Rect2(73, 91, 1, 1)
	],
	"sad": [Rect2(69, 92, 1, 1), Rect2(72, 92, 1, 1)],
	"side": [Rect2(70, 91, 1, 1), Rect2(73, 91, 1, 1)],
	"up": [Rect2(69, 89, 1, 1), Rect2(72, 89, 1, 1)],
}
## The marks over the hood (scene.ex .rx-marks): ! ? and ...
const RX_MARKS := {
	"bang": [Rect2(70, 74, 1, 4), Rect2(70, 79, 1, 1)],
	"what":
	[
		Rect2(69, 74, 3, 1),
		Rect2(68, 75, 1, 1),
		Rect2(72, 75, 1, 1),
		Rect2(71, 76, 1, 1),
		Rect2(70, 77, 1, 1),
		Rect2(70, 79, 1, 1)
	],
	"dots": [Rect2(67, 79, 1, 1), Rect2(70, 79, 1, 1), Rect2(73, 79, 1, 1)],
}


func _draw_eyes() -> void:
	var head: Sprite2D = _parts["head"]
	# An eye (or the hood's glow) at `p` in the art, moved by the glance, kept inside the face, riding on the head:
	# its place and its turn about the neck. Not rounded: it glides with the head (owner, 2026-12-08: the eyes
	# slipped onto the hood when rounded apart from it).
	var at := func(p: Vector2, sz := Vector2.ONE) -> Vector2:
		# (On the head's own pixel grid, then carried with it: between two of its pixels, an eye at the face's edge
		# could show a pixel onto the hood; owner, 2026-12-09.)
		var q := (p + _eye_off).round().clamp(FACE.position, FACE.end - sz)
		return head.position + (q - NECK).rotated(deg_to_rad(_head_deg))
	var standing := not seated
	var off := STAND_OFFSET if standing else Vector2.ZERO
	if seated and rod_reach <= 0.0:
		for rc: Array in [
			[Rect2(75, 101, 2, 5), C_CLOAK],
			[Rect2(76, 101, 1, 3), C_CLOAK_LIT],
			[Rect2(76, 106, 3, 2), C_CLOAK],
			[Rect2(76, 108, 3, 1), C_CLOAK_DARK],
			[Rect2(79, 107, 2, 2), C_HAND]
		]:
			_eyes.draw_rect(Rect2(rc[0].position, rc[0].size), rc[1])
	if standing:
		if call_pose in ["", "ring"] and not walking and Settings.motion_ok():
			_draw_breath(off + _parts["stand_body"].position)
		_draw_arms(off + _parts["stand_body"].position)
	if call_pose == "call" and standing:
		# The Moonpager's screen lighting the hood, flickering a little (style.css ft-flicker).
		var k := fmod(_t, 2.8) / 2.8
		var a := 0.16 if k < 0.4 else (0.22 if k < 0.7 else 0.12)
		_eyes.draw_rect(Rect2(at.call(Vector2(67, 88), Vector2(7, 7)), Vector2(7, 7)), Color(C_HS_LIT, a))
	var col := EYE_CHEER if mood == "cheer" or rush or _thrill >= 0.0 else EYE
	if strain == "danger":
		col = Palette.WHITE
	if _t < _hurt_until:
		col = Palette.PINK
	if on_trip:
		_eye_off = Vector2(1, 0.5)
	elif _t < _turn_until:
		_eye_off = Vector2(-1.5, 0)
	elif not seated and _moves.is_empty() and rx_eyes == "":
		_eye_off = _glance()
	elif _moves.is_empty():
		_eye_off = Vector2.ZERO
	if mood == "slump":
		col.a = 0.35
	if rx_eyes != "":
		var c := Color(col, 0.6) if rx_eyes == "shut" else col
		for rc: Rect2 in RX_EYES[rx_eyes]:
			_eyes.draw_rect(Rect2(at.call(rc.position, rc.size), rc.size), c)
	elif _t >= _blink_until:
		for e: Vector2 in EYES:
			# The eyes ride on the head: its place and its turn about the neck.
			_eyes.draw_rect(Rect2(at.call(e), Vector2(1, 1)), col)
	if rx_mark != "":
		for rc: Rect2 in RX_MARKS[rx_mark]:
			var p: Vector2 = rc.position + off
			_eyes.draw_rect(Rect2(p - Vector2(1, 1), rc.size + Vector2(2, 2)), C_INK)
		for rc: Rect2 in RX_MARKS[rx_mark]:
			_eyes.draw_rect(Rect2(rc.position + off, rc.size), C_GOLD)
	match call_pose:
		"ring":
			# Glowing through the cloak where it's tucked away, blinking.
			if int(_t / 0.35) % 2 == 0:
				_eyes.draw_rect(Rect2(Vector2(72, 104) + off, Vector2(1, 1)), Color(C_HS_LIT, 0.55))
		"part":
			for rc: Array in [
				[Rect2(71, 101, 2, 7), C_CLOAK_DARK],
				[Rect2(72, 104, 1, 1), Color(C_HS_LIT, 0.85)],
				[Rect2(73, 100, 2, 9), C_CLOAK],
				[Rect2(74, 101, 1, 6), C_CLOAK_LIT],
				[Rect2(73, 99, 2, 1), C_CLOAK_LIT],
				[Rect2(74, 100, 2, 2), C_HAND]
			]:
				_eyes.draw_rect(Rect2(rc[0].position + off, rc[0].size), rc[1])
		"open":
			for rc: Array in [
				[Rect2(70, 100, 4, 9), C_CLOAK_DARK],
				[Rect2(71, 109, 3, 2), C_CLOAK_DARK],
				[Rect2(72, 104, 1, 2), C_HS_LIT],
				[Rect2(74, 99, 3, 10), C_CLOAK],
				[Rect2(76, 100, 1, 8), C_CLOAK_LIT],
				[Rect2(74, 109, 3, 1), C_CLOAK_DARK],
				[Rect2(74, 98, 2, 1), C_CLOAK_LIT],
				[Rect2(77, 100, 2, 2), C_HAND]
			]:
				_eyes.draw_rect(Rect2(rc[0].position + off, rc[0].size), rc[1])
		"held":
			# At the side, ringing: the arm down, the Moonpager in the hand, its light blinking, waves off it.
			for rc: Array in [
				[Rect2(73, 93, 3, 10), C_CLOAK],
				[Rect2(74, 101, 3, 5), C_HS],
				[Rect2(76, 99, 1, 2), C_HS],
				[Rect2(75, 102, 1, 2), C_HS_LIT if int(_t / 0.35) % 2 == 0 else C_HS],
				[Rect2(73, 104, 3, 2), C_HAND]
			]:
				_eyes.draw_rect(Rect2(rc[0].position + off, rc[0].size), rc[1])
			if int(_t / 0.4) % 2 == 0:
				_eyes.draw_rect(Rect2(Vector2(79, 100) + off, Vector2(1, 3)), C_WAVES)
				_eyes.draw_rect(Rect2(Vector2(81, 99) + off, Vector2(1, 5)), C_WAVES)
		"call":
			# Held out in front at chest height, swung up into place (style.css comm-hold-out, a small overshoot).
			var k := clampf(_pose_t / 0.5, 0.0, 1.0)
			var e := 1.0 + 2.7 * pow(k - 1.0, 3.0) + 1.7 * pow(k - 1.0, 2.0)
			var lift := Vector2(-4, 6) * (1.0 - e) + _rx_hand
			for rc: Array in [
				[Rect2(75, 99, 2, 2), C_CLOAK_LIT],
				[Rect2(76, 98, 2, 2), C_CLOAK_LIT],
				[Rect2(77, 97, 2, 2), C_CLOAK_LIT],
				[Rect2(78, 96, 1, 1), C_CLOAK_LIT],
				[Rect2(75, 101, 2, 1), C_CLOAK_DARK],
				[Rect2(80, 90, 3, 5), C_HS],
				[Rect2(80, 91, 1, 3), C_HS_LIT],
				[Rect2(79, 94, 2, 2), C_HAND]
			]:
				_eyes.draw_rect(Rect2((rc[0].position + off + lift).round(), rc[0].size), rc[1])


## Reacting to a line of Odile's (the prototype's REACTIONS, by name), then again after a rest for as long as it
## isn't stopped (unreact()), so it isn't missed.
func react(name: String) -> void:
	unreact()
	if not reactions.has(name):
		return
	_rx_name = name
	_rx_frames = reactions[name]
	_rx_i = 0
	_rx_left = 0.0
	_rx_again = -1.0


func unreact() -> void:
	_rx_frames = []
	_rx_name = ""
	_rx_again = -1.0
	_rx_show({})


func _rx_show(f: Dictionary) -> void:
	rx_eyes = f.get("eyes", "")
	rx_mark = f.get("mark", "")
	_rx_head = f.get("head", Vector2.ZERO)
	_rx_body = f.get("body", Vector2.ZERO)
	_rx_hand = f.get("hand", Vector2.ZERO)


func _rx_step(delta: float) -> void:
	if _rx_again >= 0.0:
		_rx_again -= delta
		if _rx_again < 0.0 and _rx_name != "":
			react(_rx_name)
		return
	if _rx_frames.is_empty():
		return
	_rx_left -= delta
	while _rx_left <= 0.0:
		if _rx_i >= _rx_frames.size():
			var n := _rx_name
			_rx_show({})
			_rx_frames = []
			_rx_name = n
			_rx_again = 2.6
			return
		var f: Dictionary = _rx_frames[_rx_i]
		_rx_i += 1
		_rx_show(f)
		_rx_left += f["ms"] / 1000.0


static func _rep(n: int, frames: Array) -> Array:
	var out := []
	for i in n:
		out.append_array(frames)
	return out


## hooks.js REACTIONS: frame by frame, eyes, a mark, head/body/hand nudges in pixels, and how long each holds.
static var reactions := {
	"nod": [{"head": Vector2(0, 1), "ms": 160}, {"ms": 140}, {"head": Vector2(0, 1), "ms": 160}, {"ms": 260}],
	"hop":
	[
		{"body": Vector2(0, -2), "eyes": "happy", "mark": "bang", "ms": 140},
		{"eyes": "happy", "mark": "bang", "ms": 110},
		{"body": Vector2(0, -2), "eyes": "happy", "mark": "bang", "ms": 140},
		{"eyes": "happy", "mark": "bang", "ms": 520}
	],
	"laugh":
	(
		_rep(4, [{"body": Vector2(0, -1), "eyes": "happy", "ms": 90}, {"eyes": "happy", "ms": 90}])
		+ [{"eyes": "happy", "ms": 320}]
	),
	"shrug": [{"head": Vector2(0, 1), "hand": Vector2(0, -1), "eyes": "half", "ms": 650}, {"eyes": "half", "ms": 200}],
	"startle":
	[
		{"body": Vector2(-2, 0), "head": Vector2(-1, -1), "eyes": "wide", "mark": "bang", "ms": 650},
		{"body": Vector2(-1, 0), "ms": 160}
	],
	"puzzled": [{"head": Vector2(1, 0), "eyes": "side", "mark": "what", "ms": 1200}, {"ms": 150}],
	"shake":
	(
		_rep(
			3, [{"head": Vector2(-1, 0), "eyes": "shut", "ms": 120}, {"head": Vector2(1, 0), "eyes": "shut", "ms": 120}]
		)
		+ [{"ms": 150}]
	),
	"droop":
	[{"eyes": "half", "ms": 200}, {"head": Vector2(0, 1), "eyes": "sad", "ms": 1400}, {"eyes": "half", "ms": 250}],
	"lookup": [{"head": Vector2(0, -1), "eyes": "up", "ms": 1400}, {"ms": 150}],
	"stare": [{"eyes": "half", "mark": "dots", "ms": 1500}, {"ms": 150}],
	"silent":
	[
		{"head": Vector2(0, 1), "hand": Vector2(0, -1), "eyes": "half", "mark": "dots", "ms": 1500},
		{"eyes": "half", "ms": 200}
	],
	"lean": [{"body": Vector2(1, 0), "head": Vector2(1, 0), "ms": 1200}, {"ms": 150}],
	"wince": [{"body": Vector2(-1, 0), "head": Vector2(0, 1), "eyes": "shut", "ms": 700}, {"eyes": "half", "ms": 200}],
}


## Standing about, back along the pier, no rod.
func stand() -> void:
	seated = false
	mood = ""
	position.y = 0
	for n: String in ["leg_a", "leg_b", "stand_body"]:
		_parts[n].visible = true
	for n: String in ["sit_body", "sit_arm", "shin"]:
		_parts[n].visible = false
	_parts["head"].position = NECK + STAND_OFFSET
	_parts["head"].rotation = 0.0
	_parts["sit_body"].rotation = 0.0
	_parts["sit_arm"].rotation = 0.0


## Walks along the pier to `x` (the edge is 0, home HOME_X); the tween's `finished` says when they're there.
func walk_to(x: float) -> Tween:
	walking = true
	# Facing the way they go, then turning back to the water when they get there.
	facing_left = x < position.x
	var tw := create_tween()
	tw.tween_property(self, "position:x", x, absf(position.x - x) / WALK_SPEED)
	tw.tween_callback(
		func() -> void:
			walking = false
			facing_left = false
	)
	return tw


## Sitting down on the edge of the planks: lowered (no hop), the legs swinging out from tucked to hanging.
func sit() -> Tween:
	seated = true
	mood = ""
	for n: String in ["leg_a", "leg_b", "stand_body"]:
		_parts[n].visible = false
	for n: String in ["sit_body", "shin"]:
		_parts[n].visible = true
	_parts["sit_arm"].visible = rod_reach > 0.0
	_parts["head"].position = NECK
	_parts["stand_body"].position.y = 0
	position = Vector2(0, -4)
	walking = false
	facing_left = false
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "position:y", 0.5, 0.38).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	tw.chain().tween_property(self, "position:y", 0.0, 0.17)
	var shin: Sprite2D = _parts["shin"]
	shin.rotation_degrees = -55
	var sw := create_tween()
	sw.tween_property(shin, "rotation_degrees", 10.0, 0.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	sw.tween_property(shin, "rotation_degrees", -3.0, 0.22)
	sw.tween_property(shin, "rotation_degrees", 0.0, 0.18)
	return sw


## The cast, as PracticeRod's (owner, 2026-12-08: realistic, the fishing the same as the practice): leaning back
## with the rod lifted, quicker as it goes, to just past upright; a moment's pause; driven forward and stopped short
## (the line let go at the stop, CAST_RELEASE in); the tip following the line down, then back to rest. The rod
## bends against its swing and quivers after the stop (`rod_flex`).
const CAST_RELEASE := 0.4
## The rod upright and just past it (degrees of rod_drop from rest: rest is TIP - HAND, about 35 degrees up).
const ROD_UP := -50.0
const ROD_BACK := -73.0


func cast() -> void:
	var tw := create_tween()
	tw.tween_method(_lean, 0.0, -6.0, 0.3).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	tw.tween_method(_lean, -6.0, 5.0, 0.1).set_ease(Tween.EASE_IN)
	tw.tween_method(_lean, 5.0, 0.0, 0.4).set_ease(Tween.EASE_OUT)
	var swing := create_tween()
	swing.tween_property(self, "rod_drop", ROD_BACK, 0.25).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	swing.tween_property(self, "rod_drop", ROD_BACK - 2.0, 0.05)
	swing.tween_property(self, "rod_drop", 3.0, 0.1).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	swing.tween_callback(func() -> void: _stop_at = _t)
	swing.tween_property(self, "rod_drop", 18.0, 0.2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	swing.tween_property(self, "rod_drop", 0.0, 0.35).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)


## The quick cast back out after a catch: a short flick back and forward, the line going at FLICK_RELEASE.
const FLICK_RELEASE := 0.2


func flick() -> void:
	var swing := create_tween()
	swing.tween_property(self, "rod_drop", -40.0, 0.12).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	swing.tween_property(self, "rod_drop", 4.0, 0.08).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	swing.tween_callback(func() -> void: _stop_at = _t)
	swing.tween_property(self, "rod_drop", 0.0, 0.25).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)


## How far the rod's tip lags its swing (degrees, added to rod_drop at the tip): against how fast it turns, and a
## quiver after a cast's stop.
var rod_flex := 0.0
var _stop_at := -9.0
var _last_drop := 0.0


func _flex(delta: float) -> void:
	var speed := (rod_drop - _last_drop) / maxf(delta, 0.001)
	_last_drop = rod_drop
	rod_flex = clampf(-speed * 0.02, -25.0, 25.0)
	var since := _t - _stop_at
	if since < 0.6:
		rod_flex += 10.0 * exp(-since * 14.0) * sin(since * 45.0)


func _lean(deg: float) -> void:
	_parts["sit_body"].rotation_degrees = deg
	_parts["sit_arm"].rotation_degrees = deg


## The rod stowed (sat down before a trip): the arm rests in the lap.
func stow_rod() -> void:
	rod_reach = 0.0
	_parts["sit_arm"].visible = false


## The rod taken out (hooks.js readyRod, 1.5 s; as PracticeRod's): slid up out of the cloak upright, then tipped
## forward to rest.
func ready_rod() -> Tween:
	_parts["sit_arm"].visible = true
	rod_reach = 0.0
	rod_drop = ROD_UP
	var tw := create_tween()
	tw.tween_property(self, "rod_reach", 1.0, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "rod_drop", 0.0, 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	return tw


## Put away after a trip (as PracticeRod's): raised upright, then slid down into the cloak.
func put_away() -> Tween:
	var tw := create_tween()
	tw.tween_property(self, "rod_drop", ROD_UP, 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(self, "rod_reach", 0.0, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(stow_rod)
	return tw


## A fish on: a quick nod.
func nod() -> void:
	_head_to([[8.0, 0.1], [0.0, 0.25]])


## A slip: a small flinch, the eyes pink a moment (no shaking: mistakes stay quiet).
func flinch() -> void:
	_head_to([[-6.0, 0.09], [0.0, 0.21]])
	_hurt_until = _t + 0.2


## The line snapping: the head jerks back and comes forward again, the eyes pink (style.css recoil).
func recoil() -> void:
	_head_to([[-14.0, 0.12], [4.0, 0.36], [0.0, 0.32]])
	_hurt_until = _t + 0.2


## Up off the edge of the pier after a trip, the rod stowed: a little hop up to standing (style.css head-back).
func get_up() -> void:
	stow_rod()
	stand()
	position.y = 7.0
	var tw := create_tween()
	tw.tween_property(self, "position:y", -2.0, 0.18).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(self, "position:y", 0.0, 0.09).set_ease(Tween.EASE_IN)


## A cleared passage: the head bobs up a few times, eyes gold.
func cheer() -> void:
	mood = "cheer"
	var steps := []
	for i in 5:
		steps.append([-7.0, 0.22])
		steps.append([0.0, 0.22])
	_head_to(steps)


## Out of line: the head drops, eyes dim, the legs still.
func slump() -> void:
	mood = "slump"
	_parts["shin"].rotation = 0.0
	_head_to([[16.0, 1.2]])


func _head_to(steps: Array) -> void:
	if _head_tween:
		_head_tween.kill()
	var head: Sprite2D = _parts["head"]
	_head_tween = create_tween()
	for s: Array in steps:
		_head_tween.tween_property(head, "rotation_degrees", s[0], s[1]).set_ease(Tween.EASE_IN_OUT).set_trans(
			Tween.TRANS_SINE
		)


## The reel just up the rod from the hand, and the other hand on its crank (owner, 2026-12-08: the reeling hand
## moves): it turns a quarter with each letter typed (`turns`), so reeling in shows. Drawn on `canvas`.
## The reel at the rod's hand, its crank's knob at angle `a`, and the other arm turning it (owner, 2026-12-09:
## the hand reeling in, not a dot spinning on its own): a dark sleeve from `shoulder`, bent down at the elbow, out
## to the knob, lit on top, the hand on the knob. The reel hangs under the grip, as a reel does (owner,
## 2026-12-09: the arm came out of the rod arm's sleeve, to a reel up the rod, and read as nobody's).
static func draw_reel(canvas: CanvasItem, hand: Vector2, a: float, shoulder: Vector2, at := Vector2.INF) -> void:
	if at == Vector2.INF:
		at = hand + Vector2(1, 2)
	canvas.draw_rect(Rect2(at - Vector2(1, 1), Vector2(3, 3)), Palette.STONE)
	var knob := at + Vector2(0.5, 0.5) + Vector2(cos(a), sin(a)) * 2.5
	# The elbow below the line from the shoulder to the hand, so the arm hangs from the chest into the lap and
	# reaches forward, not straight out like a stick.
	var elbow := (shoulder + knob) / 2.0 + Vector2(-1, 3)
	for seg: Array in [[shoulder, elbow], [elbow, knob]]:
		canvas.draw_line(seg[0], seg[1], Palette.CLOAK, 2.0)
		canvas.draw_line(seg[0] + Vector2(0, -1), seg[1] + Vector2(0, -1), Palette.CLOAK_LIT, 1.0)
	canvas.draw_rect(Rect2(knob - Vector2(1, 1), Vector2(2, 2)), C_HAND)


## Where the reeling arm comes from while seated: out of the front of the cloak at the chest, under the rod arm.
func reel_shoulder() -> Vector2:
	return NECK + Vector2(6, 5) + position


## Where the rod starts and ends, in scene coordinates (seated only).
func rod_hand() -> Vector2:
	return HAND + position


func rod_tip(dip: float = 0.0) -> Vector2:
	return HAND + (TIP - HAND).rotated(deg_to_rad(rod_drop + rod_flex)) * rod_reach + position + Vector2(0, dip)


# --- standing about: the idle moves ---------------------------------------------------------------------

## The arms while standing (scene.ex): one hand holding the cloak shut at the chest (stand-arms), the hands
## clasped in front, the near arm stretched up beside the hood, or out in front skimming a pebble.
const ARMS := {
	"stand":
	[
		[Rect2(70, 99, 2, 2), "hand"],
		[Rect2(72, 100, 1, 1), "dark"],
		[Rect2(73, 101, 1, 1), "dark"],
		[Rect2(74, 102, 1, 1), "dark"]
	],
	"clasped":
	[
		[Rect2(66, 100, 1, 1), "lit"],
		[Rect2(67, 101, 1, 1), "lit"],
		[Rect2(73, 100, 1, 1), "lit"],
		[Rect2(72, 101, 1, 1), "lit"],
		[Rect2(64, 102, 11, 2), "cloak"],
		[Rect2(64, 104, 11, 1), "dark"],
		[Rect2(68, 102, 1, 2), "dark"],
		[Rect2(71, 102, 1, 2), "dark"],
		[Rect2(69, 102, 2, 2), "far"],
		[Rect2(69, 102, 1, 1), "hand"]
	],
	"carry": [[Rect2(76, 98, 2, 6), "lit"], [Rect2(76, 103, 2, 1), "dark"], [Rect2(76, 104, 2, 2), "hand"]],
	"stretch": [[Rect2(75, 91, 2, 8), "lit"], [Rect2(77, 92, 1, 6), "dark"], [Rect2(75, 89, 2, 2), "hand"]],
	"toss":
	[
		[Rect2(74, 99, 2, 2), "lit"],
		[Rect2(76, 98, 2, 2), "lit"],
		[Rect2(78, 97, 1, 2), "lit"],
		[Rect2(74, 101, 3, 1), "dark"],
		[Rect2(79, 96, 2, 2), "hand"]
	],
	# The idle pebble throw: straight out from the shoulder, not up (owner, 2026-12-09: a throw up looked wrong in
	# the perspective). (The practice cast keeps "toss", its rod's hand set by it.)
	"throw":
	[
		[Rect2(74, 99, 2, 2), "lit"],
		[Rect2(76, 99, 2, 2), "lit"],
		[Rect2(78, 99, 1, 2), "lit"],
		[Rect2(74, 101, 4, 1), "dark"],
		[Rect2(79, 99, 2, 2), "hand"]
	],
}
const ARM_COLORS := {
	"hand": Palette.DIM,
	"far": Palette.FRAME_DIM,
	"lit": Palette.CLOAK_LIT,
	"cloak": Palette.CLOAK,
	"dark": Palette.DEEP_NIGHT
}


## Starts an idle move for `secs` (or holds an arm pose, as the practice cast's toss).
func move(name: String, secs: float) -> void:
	_moves[name] = [0.0, secs]


func moving() -> bool:
	return not _moves.is_empty()


func stop_moves() -> void:
	_moves.clear()
	_eye_off = Vector2.ZERO
	_body_off = Vector2.ZERO
	if not seated:
		_parts["head"].rotation = 0.0


## How far into a move, 0-1, or -1 when it isn't going.
func _k(name: String) -> float:
	if not _moves.has(name):
		return -1.0
	return clampf(_moves[name][0] / _moves[name][1], 0.0, 1.0)


## A keyframe that eases to 1 by `a`, holds to `b` and eases back to 0 (style.css `a%, b% { ... }`).
static func _plateau(k: float, a: float, b: float) -> float:
	if k < 0.0:
		return 0.0
	var u := k / a if k < a else (1.0 if k < b else (1.0 - k) / (1.0 - b))
	return u * u * (3.0 - 2.0 * u)


func _idle_step(delta: float) -> void:
	var head: Sprite2D = _parts["head"]
	if running and seated:
		# A fish running: the head strains (style.css strain-head).
		head.offset = -NECK + (Vector2(0.6, 0.3) if int(_t / 0.1) % 2 == 1 else Vector2.ZERO)
	elif head.offset != -NECK:
		head.offset = -NECK
	if _moves.is_empty():
		if (
			not seated
			and not on_trip
			and mood == ""
			and call_pose == ""
			and rx_eyes == ""
			and (_head_tween == null or not _head_tween.is_running())
		):
			head.rotation_degrees = _ease_head(head.rotation_degrees, _look(), delta)
		return
	for n: String in _moves.keys():
		_moves[n][0] += delta
		if _moves[n][0] >= _moves[n][1]:
			_moves.erase(n)
	var rot := 0.0
	_eye_off = Vector2.ZERO
	_body_off = Vector2.ZERO
	# Stretching: the body up a pixel, the head back.
	_body_off.y -= _plateau(_k("stretch"), 0.2, 0.75)
	rot += -6.0 * _plateau(_k("stretch"), 0.25, 0.7)
	# Gazing up; looking at the bucket; bent to the comm inside the cloak.
	rot += -9.0 * _plateau(_k("gaze"), 0.15, 0.85)
	_eye_off += Vector2(1, -1) * _plateau(_k("gaze"), 0.15, 0.85)
	rot += 7.0 * _plateau(_k("bucket"), 0.2, 0.8)
	_eye_off += Vector2(-2, 0.5) * _plateau(_k("bucket"), 0.2, 0.8)
	rot += 11.0 * _plateau(_k("peek_in"), 0.15, 0.85)
	_eye_off += Vector2(0.5, 1) * _plateau(_k("peek_in"), 0.15, 0.85)
	# Nothing on the comm: a little shake of the head.
	var nn := _k("no_news")
	if nn >= 0.0:
		var keys := [[0.0, 0.0], [0.2, -4.0], [0.45, 4.0], [0.7, -3.0], [1.0, 0.0]]
		for i in 4:
			if nn <= keys[i + 1][0]:
				var u: float = (nn - keys[i][0]) / (keys[i + 1][0] - keys[i][0])
				rot += lerpf(keys[i][1], keys[i + 1][1], u * u * (3.0 - 2.0 * u))
				break
	# Shifting weight: a step on each foot (the second 0.5 s later), the body over a pixel and back.
	var sh := _k("shuffle")
	if sh >= 0.0:
		var t: float = _moves["shuffle"][0]
		_parts["leg_a"].position.y = -1 if t >= 0.14 and t < 0.42 else 0
		_parts["leg_b"].position.y = -1 if t >= 0.64 and t < 0.92 else 0
		_body_off.x = 1 if sh >= 0.15 and sh < 0.6 else 0
	if not seated and mood == "" and (_head_tween == null or not _head_tween.is_running()):
		head.rotation_degrees = _ease_head(head.rotation_degrees, rot, delta)


## Standing about, the head looks round every 14 s and the eyes glance with it (style.css look, glance).
## The head eased toward its turn, not set: the look about runs on its own clock, so when a call, a move or a
## mood ends it can be wanted somewhere else; set outright, it jumped there (owner, 2026-12-09: "the animation ends
## and his head is in a different place").
func _ease_head(now: float, want: float, delta: float) -> float:
	return lerpf(now, want, 1.0 - exp(-delta * 14.0))


func _look() -> float:
	var k := fmod(_t, 14.0) / 14.0
	return _keys(
		k,
		[
			[0.0, 0.0],
			[0.18, 0.0],
			[0.24, -8.0],
			[0.34, -8.0],
			[0.40, 0.0],
			[0.58, 7.0],
			[0.68, 7.0],
			[0.74, 0.0],
			[0.84, 0.0],
			[0.88, -3.0],
			[0.92, 0.0],
			[1.0, 0.0]
		]
	)


func _glance() -> Vector2:
	var k := fmod(_t, 14.0) / 14.0
	var x := _keys(
		k,
		[
			[0.0, 0.0],
			[0.18, 0.0],
			[0.24, 1.0],
			[0.34, 1.0],
			[0.40, 0.0],
			[0.58, -2.0],
			[0.68, -2.0],
			[0.74, 0.0],
			[0.84, 0.0],
			[0.87, 1.0],
			[0.92, 1.0],
			[1.0, 0.0]
		]
	)
	var y := _keys(
		k,
		[
			[0.0, 0.0],
			[0.18, 0.0],
			[0.24, -1.0],
			[0.34, -1.0],
			[0.40, 0.0],
			[0.58, 0.5],
			[0.68, 0.5],
			[0.74, 0.0],
			[1.0, 0.0]
		]
	)
	return Vector2(x, y)


## A value along keyframes [[at, value], ...], eased between them.
static func _keys(k: float, keys: Array) -> float:
	for i in keys.size() - 1:
		if k <= keys[i + 1][0]:
			var u: float = (k - keys[i][0]) / maxf(0.0001, keys[i + 1][0] - keys[i][0])
			return lerpf(keys[i][1], keys[i + 1][1], u * u * (3.0 - 2.0 * u))
	return 0.0


## A foot's place in the walk cycle, 0-1: slides back 3 px to -3, lifts 1.5 and swings forward.
static func _stride(k: float) -> Vector2:
	if k < 0.5:
		return Vector2(lerpf(3.0, -3.0, k / 0.5), 0)
	if k < 0.75:
		var u := (k - 0.5) / 0.25
		return Vector2(lerpf(-3.0, 0.0, u), -1.5 * (1.0 - pow(1.0 - u, 2.0)))
	var v := (k - 0.75) / 0.25
	return Vector2(lerpf(0.0, 3.0, v), -1.5 * (1.0 - v * v))


## A rare fish landed: a little jump of joy, eyes gold.
func thrill() -> void:
	_thrill = 0.0


## Breathing while standing (style.css breathe-in, breathe-mist, 5 s): the shoulders lift a pixel, faded in,
## and on the out-breath a little mist drifts up from the hood.
## (From when they came to a stand, not the game's clock: starting mid-breath flashed the shoulders' rise on for a
## moment the instant a walk ended; owner, 2026-12-09.)
var _still_t := 0.0


func _draw_breath(off: Vector2) -> void:
	var k := fmod(_still_t, 5.0) / 5.0
	var a := _keys(k, [[0.0, 0.0], [0.3, 1.0], [0.38, 1.0], [0.78, 0.0], [1.0, 0.0]])
	if a > 0.0:
		for rc: Array in [
			[Rect2(65, 95, 10, 1), C_CLOAK],
			[Rect2(64, 96, 12, 1), C_CLOAK],
			[Rect2(63, 97, 13, 2), C_CLOAK],
			[Rect2(64, 96, 1, 1), C_CLOAK_LIT],
			[Rect2(63, 97, 1, 2), C_CLOAK_LIT]
		]:
			_eyes.draw_rect(Rect2(rc[0].position + off, rc[0].size), Color(rc[1], a))
	if k > 0.4 and k < 0.82:
		var m := (k - 0.4) / 0.42
		var ma := 0.3 * (m / 0.24 if m < 0.24 else 1.0 - (m - 0.24) / 0.76)
		var sc := lerpf(0.6, 1.8, m)
		var at := Vector2(71, 92) + off + Vector2(5, -2) * m
		_eyes.draw_rect(Rect2(at, Vector2(3, 2) * sc), Color(Palette.LINE, ma))


func _draw_arms(off: Vector2) -> void:
	if call_pose not in ["", "ring"] or _moves.has("cloak") or _moves.has("cloak_part") or _moves.has("flap"):
		_draw_cloak(off)
		return
	var arm := "carry" if carrying else "stand"
	for a: String in ["toss", "throw", "stretch", "clasped"]:
		if _moves.has(a):
			arm = a
			break
	var shift := Vector2.ZERO
	if arm == "clasped" and _moves.has("rub") and int(_t / 0.15) % 2 == 1:
		shift.x = 0.5
	var turn := 0.0
	if arm == "toss" and toss_driven:
		turn = toss_turn
	elif arm == "throw":
		# Swung low and back, then through, flat and level from the shoulder (owner, 2026-12-09: straight out).
		var k := minf(1.0, float(_moves["throw"][0]) / 0.9)
		turn = deg_to_rad(lerpf(30.0, -2.0, k / 0.4) if k < 0.4 else lerpf(-2.0, 0.0, (k - 0.4) / 0.6))
	for rc: Array in ARMS[arm]:
		var r: Rect2 = rc[0]
		var p := r.position
		if turn != 0.0:
			p = Vector2(74, 100) + (p - Vector2(74, 100)).rotated(turn)
		_eyes.draw_rect(
			Rect2((p + off + shift).round() if shift == Vector2.ZERO else p + off + shift, r.size), ARM_COLORS[rc[1]]
		)


## The cloak opened while standing about (Idle's CLOAK): eased open, then open, the comm glowing inside when it's
## checked; flapped open and shut to air it.
func _draw_cloak(off: Vector2) -> void:
	var c := call_pose
	if c in ["", "ring"]:
		if _moves.has("flap"):
			c = "open_dark" if int(_moves["flap"][0] / 0.225) % 2 == 0 else ""
		elif _moves.has("cloak"):
			c = "open_glow" if _moves.has("cloak_glow") else "open_dark"
		elif _moves.has("cloak_part"):
			c = "part_dark"
	match c:
		"part_dark":
			for rc: Array in [
				[Rect2(71, 101, 2, 7), C_CLOAK_DARK],
				[Rect2(73, 100, 2, 9), C_CLOAK],
				[Rect2(74, 101, 1, 6), C_CLOAK_LIT],
				[Rect2(73, 99, 2, 1), C_CLOAK_LIT],
				[Rect2(74, 100, 2, 2), C_HAND]
			]:
				_eyes.draw_rect(Rect2(rc[0].position + off, rc[0].size), rc[1])
		"open_dark", "open_glow":
			for rc: Array in [
				[Rect2(70, 100, 4, 9), C_CLOAK_DARK],
				[Rect2(71, 109, 3, 2), C_CLOAK_DARK],
				[Rect2(74, 99, 3, 10), C_CLOAK],
				[Rect2(76, 100, 1, 8), C_CLOAK_LIT],
				[Rect2(74, 109, 3, 1), C_CLOAK_DARK],
				[Rect2(74, 98, 2, 1), C_CLOAK_LIT],
				[Rect2(77, 100, 2, 2), C_HAND]
			]:
				_eyes.draw_rect(Rect2(rc[0].position + off, rc[0].size), rc[1])
			if c == "open_glow":
				_eyes.draw_rect(Rect2(Vector2(72, 104) + off, Vector2(1, 2)), Color(C_HS_LIT, 0.9))
