class_name ArkLook
extends Node2D
## The ark over the lake as the opening shows it (owner, 2026-12-09: the small lake ark turned blurry when the big
## one from the opening handed over to it; keep the big one, finer than the 320x180 grid is fine): the opening's
## art (art/opening/ark_big_*, five art pixels to a unit) at the size and place the opening parks it, on the lake's
## ark layer (`Main._layer["ark"]`), which no longer draws its own small picture but still carries the ark: its bob
## (position), its glides off and back (offset), its fade (modulate) and its showing (visible); everything that
## follows the ark (the bay doors, the bay light, the trail, clicks) goes on reading that layer. `mirror`: the
## reflection's copy, on the reflection sprite, upside down about the horizon and swaying (the shader's ripple).
## Its look by day and night and its thrusters' flowing glow are shaders/ark.gdshader's.

const NIGHT := preload("res://art/opening/ark_big_night.png")
const DAY := preload("res://art/opening/ark_big_day.png")
const SHADER := preload("res://shaders/ark.gdshader")

var _src: Sprite2D
## The reflection only: a stand-in ark it mirrors instead of the layer (the opening's big ark, coming down).
var follow: Node2D
var _mirror := false
var _sprite: Sprite2D
var _at := Vector2.ZERO


## Puts the big ark on the lake's ark layer and its reflection (after the reflection has copied the layer).
static func dress(ark: Sprite2D, refl: Sprite2D) -> void:
	ark.texture = null
	refl.texture = null
	ark.add_child(ArkLook.new(ark, false))
	refl.add_child(ArkLook.new(ark, true))


func _init(src: Sprite2D, mirror: bool) -> void:
	_src = src
	_mirror = mirror
	# As Opening._ark_at parks it: the art's middle at ARK_PARKED plus its middle at ARK_SCALE.
	var mid := Opening.ARK_BB.position + Opening.ARK_BB.size / 2.0
	_at = Opening.ARK_PARKED + mid * Opening.ARK_SCALE
	scale = Vector2(Opening.ARK_SCALE, -Opening.ARK_SCALE if mirror else Opening.ARK_SCALE)
	var s := Sprite2D.new()
	s.texture = NIGHT
	s.centered = false
	s.offset = Vector2(-5, -25)
	s.scale = Vector2.ONE / Opening.ARK_PX
	# Shown at a tenth of its size here: averaged (mipmaps), not every tenth pixel picked, which speckled it.
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	s.position = -mid
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("day_tex", DAY)
	if mirror:
		m.set_shader_parameter("ripple", 1.5)
	DayNight.follow(m)
	s.material = m
	add_child(s)
	_sprite = s
	_place()


func _process(_delta: float) -> void:
	_place()
	ArkLook.sit_back(_sprite.material, _src.get_parent(), 1.0)


## The ark `k` of the way back into the sky (0 crisp, 1 as it sits over the lake): softened and hazed in the sky's
## color behind it.
static func sit_back(m: Material, main: Node, k: float) -> void:
	var sm := m as ShaderMaterial
	if sm == null:
		return
	sm.set_shader_parameter("soft", Opening.ARK_SOFT * k)
	sm.set_shader_parameter("haze", Opening.ARK_HAZE * k)
	if main.has_method("haze_color"):
		var c: Color = main.call("haze_color")
		sm.set_shader_parameter("haze_color", Vector3(c.r, c.g, c.b))


## Where it sits: its parked place moved by the layer's offset (a sprite's offset doesn't carry its children). The
## reflection's (on a sprite at 21 - the bob, mirrored about the horizon at 100): row y shows at 179 - y.
func _place() -> void:
	if follow != null:
		# Mirrored under the opening's big ark as it comes down, as this would mirror the ark layer were it there:
		# its rows from the layer's own place, its bank turned the other way (owner, 2026-12-09: "the reflection
		# should come with the ship exactly where it should be").
		position = Vector2(follow.position.x - get_parent().position.x, 179.0 - (follow.position.y - _src.position.y))
		scale = Vector2(follow.scale.x, -follow.scale.y)
		rotation = -follow.rotation
		modulate = follow.modulate
		return
	rotation = 0.0
	modulate = Color.WHITE
	scale = Vector2(Opening.ARK_SCALE, -Opening.ARK_SCALE if _mirror else Opening.ARK_SCALE)
	var p := _at + _src.offset
	position = Vector2(p.x, 179.0 - p.y) if _mirror else p
