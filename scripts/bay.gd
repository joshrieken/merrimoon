class_name Bay
extends Node2D
## The ark's shuttle bay (owner, 2026-12-08): doors in the middle of its hull's underside that part, both halves
## sliding outward, while the alarm plays, so the shuttle comes out of the ark, and shut behind it; on the way back
## they open as it comes up and shut once it's in. Drawn over the ark's layer, riding the ark (its bob, glide and
## jolt). `Bay.of(main)` finds or makes it; `to(open, secs, delay)` moves it. Heard as they move (owner,
## 2026-12-09): bayOpen as they part, bayShut as they close (tools/port/bay_sound.py).

## Where the doors are on the ark's picture (art/stillglass ark: its underside, row 53, around x 88), how far each
## half slides.
const AT := Vector2(88, 53)
const HALF := 3.0

var k := 0.0
var _main: Node2D
var _tween: Tween


static func of(main: Node2D) -> Bay:
	var b := main.get_node_or_null("Bay") as Bay
	if b == null:
		b = Bay.new()
		b.name = "Bay"
		b._main = main
		main.add_child(b)
		main.move_child(b, main._layer["ark"].get_index() + 1)
	return b


## Open (1) or shut (0) over `secs`, starting `delay` seconds from now.
func to(open: float, secs := 0.5, delay := 0.0) -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween()
	if delay > 0.0:
		_tween.tween_interval(delay)
	_tween.tween_callback(func() -> void: _heard(open))
	_tween.tween_property(self, "k", open, secs).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## The doors' sound as they start to move, if they're moving.
func _heard(to_k: float) -> void:
	if not is_equal_approx(to_k, k):
		Sfx.play("bayOpen" if to_k > k else "bayShut", 0.0, 0.0, -4.0)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if k <= 0.0:
		return
	var ark: Sprite2D = _main._layer["ark"]
	if not ark.visible:
		return
	var at := AT + ark.position + ark.offset
	var gap := HALF * 2.0 * k
	# The way in: dark, a faint teal glow in it once it's wide.
	draw_rect(Rect2(at.x - gap / 2.0, at.y, gap, 1), Palette.DEEP_NIGHT)
	if k > 0.5:
		draw_rect(
			Rect2(at.x - gap / 2.0 + 1.0, at.y, maxf(0.0, gap - 2.0), 1), Color(Palette.GLOW, 0.5 * (k - 0.5) * 2.0)
		)
	# The two halves, slid out to either side, hanging just under the hull.
	var door := Color(Palette.FRAME_DIM, ark.modulate.a)
	draw_rect(Rect2(at.x - gap / 2.0 - HALF, at.y + 1, HALF, 1), door)
	draw_rect(Rect2(at.x + gap / 2.0, at.y + 1, HALF, 1), door)


## Open over 0.4 s after `delay`, held `hold` seconds, shut over 0.5 s.
func pulse(delay: float, hold: float) -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween()
	if delay > 0.0:
		_tween.tween_interval(delay)
	_tween.tween_callback(func() -> void: _heard(1.0))
	_tween.tween_property(self, "k", 1.0, 0.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_interval(hold)
	_tween.tween_callback(func() -> void: _heard(0.0))
	_tween.tween_property(self, "k", 0.0, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## Shut at once and silently, anything still to come dropped (a skip: the doors mustn't go on moving after it).
func stop() -> void:
	if _tween:
		_tween.kill()
	k = 0.0


## Where the bay's doorway is now, in lake coordinates (riding the ark).
static func door(main: Node2D) -> Vector2:
	var ark: Sprite2D = main._layer["ark"]
	return AT + ark.position + ark.offset + Vector2(0, 1)
