extends Node2D
## Stillglass Lake at night, as layers rendered from the web prototype's scene (art/stillglass, AI draft per
## docs/PROVENANCE.md), stacked back to front. The stars twinkle, the moon's path on the water shimmers and the
## fireflies drift, each on a slow loop.

const LAYERS := ["back", "stars", "shimmer", "ark", "fireflies", "pier", "angler"]

var _layer := {}
var _t := 0.0


func _ready() -> void:
	for name in LAYERS:
		var s := Sprite2D.new()
		s.name = name.capitalize()
		s.texture = load("res://art/stillglass/%s.png" % name)
		s.centered = false
		add_child(s)
		_layer[name] = s


func _process(delta: float) -> void:
	_t += delta
	_layer["stars"].modulate.a = 0.75 + 0.25 * sin(_t * 1.3)
	_layer["shimmer"].modulate.a = 0.7 + 0.3 * sin(_t * 2.1)
	_layer["fireflies"].position = Vector2(round(sin(_t * 0.4) * 2.0), round(sin(_t * 0.7) * 1.0))
	_layer["ark"].position.y = round(sin(_t * 0.5) * 1.0)
