class_name Clouds
extends Node2D
## The clouds over the lake drifting (owner, 2026-12-08): each cut from the clouds layer's art (`art`, kept hidden)
## and drawn moving right at its own pace, round again past the screen's edge, lit where it crosses the moon
## (shaders/clouds.gdshader). The art is tools/art/clouds.py's (owner, 2026-12-09: every one its own kind).

## Each cloud: its place in the art (left, top, width, height) and the seconds it takes to move a pixel right.
const CLOUDS := [
	[18, 13, 58, 15, 1.5],
	[86, 22, 18, 6, 1.0],
	[112, 9, 72, 6, 2.2],
	[192, 18, 44, 10, 1.3],
	[246, 11, 34, 13, 1.7],
	[290, 26, 14, 4, 0.85]
]
## Thin cirrus higher up, slower (farther off; owner, 2026-12-09).
const WISPS := [
	[4, 2, 46, 5, 3.4],
	[60, 1, 26, 6, 4.6],
	[96, 3, 64, 4, 3.9],
	[170, 0, 22, 4, 2.9],
	[200, 2, 40, 6, 3.6],
	[252, 5, 30, 2, 4.2],
	[288, 1, 30, 4, 3.1]
]

var art: Sprite2D
var _t := 0.0


func _init(layer: Sprite2D) -> void:
	art = layer
	art.visible = false
	var cm := ShaderMaterial.new()
	cm.shader = preload("res://shaders/clouds.gdshader")
	DayNight.follow(cm)
	material = cm


## Their day art (a spot can't change it, but the lake's dressing sets it with the rest).
func set_day_art(tex: Texture2D) -> void:
	(material as ShaderMaterial).set_shader_parameter("day_tex", tex)


func drift(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var tex: Texture2D = art.texture
	var r := Screen.rect()
	for c: Array in CLOUDS + WISPS:
		var w := float(c[2])
		var step := _t / float(c[4])
		# Round the screen: off the right edge, back in from the left.
		var left := r.position.x - w
		var x := left + fposmod(float(c[0]) + step - left, r.size.x + w)
		draw_texture_rect_region(
			tex, Rect2(x, float(c[1]), w, float(c[3])), Rect2(float(c[0]), float(c[1]), w, float(c[3]))
		)
