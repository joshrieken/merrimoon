extends Node2D
## The first scene: a placeholder night over Stillglass Lake until the slice's scene is built (docs/PORT.md).

const SKY := Color("0e0c23")
const WATER := Color("1b1f4a")
const MOON := Color("e9e5ff")


func _draw() -> void:
	draw_rect(Rect2(0, 0, 320, 120), SKY)
	draw_rect(Rect2(0, 120, 320, 60), WATER)
	draw_circle(Vector2(250, 40), 12, MOON)
