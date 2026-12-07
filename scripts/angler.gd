class_name Angler
extends Node2D
## The hooded angler, rigged from parts rendered from the web prototype's scene (art/angler, full 320x180 frames
## in scene coordinates) and moved the way its style.css moves them: standing about (blinking), sitting down on
## the pier's edge with the legs swinging over the water, leaning into a cast, nodding at a bite, flinching at a
## slip, cheering a cleared passage, slumping when the line runs out.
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
## Where the angler stands between trips: at the edge, just past the bucket, where they sit to cast (the
## prototype's --stand-x, -2 there, is 0 here). walk_to still moves them, for the opening.
const HOME_X := 0.0
const WALK_SPEED := 24.0
## The middle of the standing figure (stand_body's art spans x 59 to 74).
const CENTER_X := 66.5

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
		facing_left = v
		if _rig:
			_rig.scale.x = -1.0 if v else 1.0
			_rig.position.x = 2.0 * CENTER_X if v else 0.0
## How far the body and head drop (pixels) while the feet stay put: setting the bucket down.
var crouch := 0.0
var _rig: Node2D
## The Earshell in hand for a call with Odile (the prototype's .handset): "" (put away), "ring" (glowing inside
## the cloak), "part" (the hand easing the cloak open, the prototype's ring-part-g), "open" (the cloak held open,
## the Earshell glowing in the dark inside, ring-open-g), "held" (at the side, ringing), "call" (held out in
## front like a video call, its screen lighting the hood).
var call_pose := "":
	set(v):
		call_pose = v
		_pose_t = 0.0
var _pose_t := 0.0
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
	for name in ["leg_a", "leg_b", "stand_body", "sit_body", "shin", "head"]:
		var s := Sprite2D.new()
		s.texture = load("res://art/angler/%s.png" % name)
		s.centered = false
		_rig.add_child(s)
		_parts[name] = s
	_pivot(_parts["head"], NECK)
	_pivot(_parts["shin"], KNEE)
	_pivot(_parts["sit_body"], HIPS)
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
	if _t >= _blink_at:
		_blink_until = _t + 0.12
		_blink_at = _t + randf_range(2.5, 6.0)
	if seated and mood == "":
		# The legs swing gently over the water.
		_parts["shin"].rotation_degrees = sin(_t * 1.6) * 4.0
	if not seated:
		# Walking: a step every 0.15 s, one leg lifting, the body rising a pixel with it. Crouching: the body
		# and head drop while the feet stay.
		var step := int(_t / 0.15) % 2 if walking else -1
		_parts["leg_a"].position.y = -1 if step == 0 else 0
		_parts["leg_b"].position.y = -1 if step == 1 else 0
		_parts["stand_body"].position.y = (-1 if step == 0 else 0) + round(crouch)
		_parts["head"].position = NECK + STAND_OFFSET + Vector2(0, _parts["stand_body"].position.y) + _rx_head
		_parts["head"].set_meta("rx", _rx_head)
	_pose_t += delta
	_rx_step(delta)
	_parts["head"].position += _rx_head - _parts["head"].get_meta("rx", Vector2.ZERO)
	_parts["head"].set_meta("rx", _rx_head)
	_rig.position.y = _rx_body.y
	_rig.position.x = (2.0 * CENTER_X if facing_left else 0.0) + _rx_body.x
	_eyes.queue_redraw()


# --- drawn over the parts: the eyes, a reaction's mark, the Earshell -------------------------------------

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
	"happy": [Rect2(68, 91, 1, 1), Rect2(69, 90, 1, 1), Rect2(70, 91, 1, 1), Rect2(71, 91, 1, 1), Rect2(72, 90, 1, 1), Rect2(73, 91, 1, 1)],
	"sad": [Rect2(69, 92, 1, 1), Rect2(72, 92, 1, 1)],
	"side": [Rect2(70, 91, 1, 1), Rect2(73, 91, 1, 1)],
	"up": [Rect2(69, 89, 1, 1), Rect2(72, 89, 1, 1)],
}
## The marks over the hood (scene.ex .rx-marks): ! ? and ...
const RX_MARKS := {
	"bang": [Rect2(70, 74, 1, 4), Rect2(70, 79, 1, 1)],
	"what": [Rect2(69, 74, 3, 1), Rect2(68, 75, 1, 1), Rect2(72, 75, 1, 1), Rect2(71, 76, 1, 1), Rect2(70, 77, 1, 1), Rect2(70, 79, 1, 1)],
	"dots": [Rect2(67, 79, 1, 1), Rect2(70, 79, 1, 1), Rect2(73, 79, 1, 1)],
}


func _draw_eyes() -> void:
	var head: Sprite2D = _parts["head"]
	var at := func(p: Vector2) -> Vector2: return head.position + (p - NECK).rotated(head.rotation)
	var standing := not seated
	var off := STAND_OFFSET if standing else Vector2.ZERO
	if call_pose == "call" and standing:
		# The Earshell's screen lighting the hood, flickering a little (style.css ft-flicker).
		var k := fmod(_t, 2.8) / 2.8
		var a := 0.16 if k < 0.4 else (0.22 if k < 0.7 else 0.12)
		_eyes.draw_rect(Rect2(at.call(Vector2(67, 88)).round(), Vector2(7, 7)), Color(C_HS_LIT, a))
	var col := EYE_CHEER if mood == "cheer" else EYE
	if mood == "slump":
		col.a = 0.35
	if rx_eyes != "":
		var c := Color(col, 0.6) if rx_eyes == "shut" else col
		for rc in RX_EYES[rx_eyes]:
			_eyes.draw_rect(Rect2(at.call(rc.position).round(), rc.size), c)
	elif _t >= _blink_until:
		for e in EYES:
			# The eyes ride on the head: its place and its turn about the neck.
			_eyes.draw_rect(Rect2(at.call(e).round(), Vector2(1, 1)), col)
	if rx_mark != "":
		for rc in RX_MARKS[rx_mark]:
			var p: Vector2 = rc.position + off
			_eyes.draw_rect(Rect2(p - Vector2(1, 1), rc.size + Vector2(2, 2)), C_INK)
		for rc in RX_MARKS[rx_mark]:
			_eyes.draw_rect(Rect2(rc.position + off, rc.size), C_GOLD)
	match call_pose:
		"ring":
			# Glowing through the cloak where it's tucked away, blinking.
			if int(_t / 0.35) % 2 == 0:
				_eyes.draw_rect(Rect2(Vector2(72, 104) + off, Vector2(1, 1)), Color(C_HS_LIT, 0.55))
		"part":
			for rc in [[Rect2(71, 101, 2, 7), C_CLOAK_DARK], [Rect2(72, 104, 1, 1), Color(C_HS_LIT, 0.85)],
					[Rect2(73, 100, 2, 9), C_CLOAK], [Rect2(74, 101, 1, 6), C_CLOAK_LIT], [Rect2(73, 99, 2, 1), C_CLOAK_LIT],
					[Rect2(74, 100, 2, 2), C_HAND]]:
				_eyes.draw_rect(Rect2(rc[0].position + off, rc[0].size), rc[1])
		"open":
			for rc in [[Rect2(70, 100, 4, 9), C_CLOAK_DARK], [Rect2(71, 109, 3, 2), C_CLOAK_DARK], [Rect2(72, 104, 1, 2), C_HS_LIT],
					[Rect2(74, 99, 3, 10), C_CLOAK], [Rect2(76, 100, 1, 8), C_CLOAK_LIT], [Rect2(74, 109, 3, 1), C_CLOAK_DARK],
					[Rect2(74, 98, 2, 1), C_CLOAK_LIT], [Rect2(77, 100, 2, 2), C_HAND]]:
				_eyes.draw_rect(Rect2(rc[0].position + off, rc[0].size), rc[1])
		"held":
			# At the side, ringing: the arm down, the Earshell in the hand, its light blinking, waves off it.
			for rc in [[Rect2(73, 93, 3, 10), C_CLOAK], [Rect2(74, 101, 3, 5), C_HS], [Rect2(76, 99, 1, 2), C_HS],
					[Rect2(75, 102, 1, 2), C_HS_LIT if int(_t / 0.35) % 2 == 0 else C_HS], [Rect2(73, 104, 3, 2), C_HAND]]:
				_eyes.draw_rect(Rect2(rc[0].position + off, rc[0].size), rc[1])
			if int(_t / 0.4) % 2 == 0:
				_eyes.draw_rect(Rect2(Vector2(79, 100) + off, Vector2(1, 3)), C_WAVES)
				_eyes.draw_rect(Rect2(Vector2(81, 99) + off, Vector2(1, 5)), C_WAVES)
		"call":
			# Held out in front at chest height, swung up into place (style.css comm-hold-out, a small overshoot).
			var k := clampf(_pose_t / 0.5, 0.0, 1.0)
			var e := 1.0 + 2.7 * pow(k - 1.0, 3.0) + 1.7 * pow(k - 1.0, 2.0)
			var lift := Vector2(-4, 6) * (1.0 - e) + _rx_hand
			for rc in [[Rect2(75, 99, 2, 2), C_CLOAK_LIT], [Rect2(76, 98, 2, 2), C_CLOAK_LIT], [Rect2(77, 97, 2, 2), C_CLOAK_LIT],
					[Rect2(78, 96, 1, 1), C_CLOAK_LIT], [Rect2(75, 101, 2, 1), C_CLOAK_DARK], [Rect2(80, 90, 3, 5), C_HS],
					[Rect2(80, 91, 1, 3), C_HS_LIT], [Rect2(79, 94, 2, 2), C_HAND]]:
				_eyes.draw_rect(Rect2((rc[0].position + off + lift).round(), rc[0].size), rc[1])


## Reacting to a line of Odile's (the prototype's REACTIONS, by name), then again after a rest for as long as it
## isn't stopped (unreact()), so it isn't missed.
func react(name: String) -> void:
	unreact()
	if not REACTIONS.has(name):
		return
	_rx_name = name
	_rx_frames = REACTIONS[name]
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
static var REACTIONS := {
	"nod": [{"head": Vector2(0, 1), "ms": 160}, {"ms": 140}, {"head": Vector2(0, 1), "ms": 160}, {"ms": 260}],
	"hop": [{"body": Vector2(0, -2), "eyes": "happy", "mark": "bang", "ms": 140}, {"eyes": "happy", "mark": "bang", "ms": 110},
		{"body": Vector2(0, -2), "eyes": "happy", "mark": "bang", "ms": 140}, {"eyes": "happy", "mark": "bang", "ms": 520}],
	"laugh": _rep(4, [{"body": Vector2(0, -1), "eyes": "happy", "ms": 90}, {"eyes": "happy", "ms": 90}]) + [{"eyes": "happy", "ms": 320}],
	"shrug": [{"head": Vector2(0, 1), "hand": Vector2(0, -1), "eyes": "half", "ms": 650}, {"eyes": "half", "ms": 200}],
	"startle": [{"body": Vector2(-2, 0), "head": Vector2(-1, -1), "eyes": "wide", "mark": "bang", "ms": 650}, {"body": Vector2(-1, 0), "ms": 160}],
	"puzzled": [{"head": Vector2(1, 0), "eyes": "side", "mark": "what", "ms": 1200}, {"ms": 150}],
	"shake": _rep(3, [{"head": Vector2(-1, 0), "eyes": "shut", "ms": 120}, {"head": Vector2(1, 0), "eyes": "shut", "ms": 120}]) + [{"ms": 150}],
	"droop": [{"eyes": "half", "ms": 200}, {"head": Vector2(0, 1), "eyes": "sad", "ms": 1400}, {"eyes": "half", "ms": 250}],
	"lookup": [{"head": Vector2(0, -1), "eyes": "up", "ms": 1400}, {"ms": 150}],
	"stare": [{"eyes": "half", "mark": "dots", "ms": 1500}, {"ms": 150}],
	"silent": [{"head": Vector2(0, 1), "hand": Vector2(0, -1), "eyes": "half", "mark": "dots", "ms": 1500}, {"eyes": "half", "ms": 200}],
	"lean": [{"body": Vector2(1, 0), "head": Vector2(1, 0), "ms": 1200}, {"ms": 150}],
	"wince": [{"body": Vector2(-1, 0), "head": Vector2(0, 1), "eyes": "shut", "ms": 700}, {"eyes": "half", "ms": 200}],
}


## Standing about, back along the pier, no rod.
func stand() -> void:
	seated = false
	mood = ""
	position.y = 0
	for n in ["leg_a", "leg_b", "stand_body"]:
		_parts[n].visible = true
	for n in ["sit_body", "shin"]:
		_parts[n].visible = false
	_parts["head"].position = NECK + STAND_OFFSET
	_parts["head"].rotation = 0.0
	_parts["sit_body"].rotation = 0.0


## Walks along the pier to `x` (the edge is 0, home HOME_X); the tween's `finished` says when they're there.
func walk_to(x: float) -> Tween:
	walking = true
	# Facing the way they go, then turning back to the water when they get there.
	facing_left = x < position.x
	var tw := create_tween()
	tw.tween_property(self, "position:x", x, absf(position.x - x) / WALK_SPEED)
	tw.tween_callback(func():
		walking = false
		facing_left = false)
	return tw


## Sitting down on the edge of the planks: lowered (no hop), the legs swinging out from tucked to hanging.
func sit() -> Tween:
	seated = true
	mood = ""
	for n in ["leg_a", "leg_b", "stand_body"]:
		_parts[n].visible = false
	for n in ["sit_body", "shin"]:
		_parts[n].visible = true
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


## The cast: lean back, then swing forward as the line goes out.
func cast() -> void:
	var body: Sprite2D = _parts["sit_body"]
	var tw := create_tween()
	tw.tween_property(body, "rotation_degrees", -6.0, 0.25).set_ease(Tween.EASE_OUT)
	tw.tween_property(body, "rotation_degrees", 5.0, 0.15).set_ease(Tween.EASE_IN)
	tw.tween_property(body, "rotation_degrees", 0.0, 0.3).set_ease(Tween.EASE_OUT)


## A fish on: a quick nod.
func nod() -> void:
	_head_to([[8.0, 0.1], [0.0, 0.25]])


## A slip: a small, gentle flinch (no shaking: mistakes stay quiet).
func flinch() -> void:
	_head_to([[-4.0, 0.06], [0.0, 0.2]])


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
	for s in steps:
		_head_tween.tween_property(head, "rotation_degrees", s[0], s[1]).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)


## Where the rod starts and ends, in scene coordinates (seated only).
func rod_hand() -> Vector2:
	return HAND + position


func rod_tip(dip: float = 0.0) -> Vector2:
	return TIP + position + Vector2(0, dip)
