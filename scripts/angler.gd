class_name Angler
extends Node2D
## The hooded angler, rigged from parts rendered from the web prototype's scene (art/angler, full 320x180 frames
## in scene coordinates) and moved the way its style.css moves them: standing about (blinking), sitting down on
## the pier's edge with the legs swinging over the water, leaning into a cast, nodding at a bite, flinching at a
## slip, cheering a cleared passage, slumping when the line runs out.
##
## The main scene draws the rod and line from rod_hand() to rod_tip().

const EYE := Color("b7fff1")
const EYE_CHEER := Color("ffd98a")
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
		_parts["head"].position.y = NECK.y + STAND_OFFSET.y + _parts["stand_body"].position.y
	_eyes.queue_redraw()


func _draw_eyes() -> void:
	if _t < _blink_until:
		return
	var head: Sprite2D = _parts["head"]
	var col := EYE_CHEER if mood == "cheer" else EYE
	if mood == "slump":
		col.a = 0.35
	for e in EYES:
		# The eyes ride on the head: its place and its turn about the neck.
		var p: Vector2 = head.position + (e - NECK).rotated(head.rotation)
		_eyes.draw_rect(Rect2(p.round(), Vector2(1, 1)), col)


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
