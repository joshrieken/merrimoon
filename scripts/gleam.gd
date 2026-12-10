class_name Gleam
## The sun or moon's light on the lake, wherever it is in the sky (owner, 2026-12-10: right for every time of day):
## its reflection (the moon_refl layer) mirrored about the horizon, rising toward it as the moon sinks and cut off
## there (the art's rows that would cross it hidden); the glitter path under it narrowing as it gets low (widest at
## its highest); both fading as it goes behind the hills, and while the test clock eases in.

## Where the horizon is, and the middle of the sun or moon (art pixels).
const HORIZON := 100.0
const MIDDLE_X := 248.5


## Sets the lake's layers (Main._layer) for the sun or moon as it is now (after the moon layer's offset is set).
static func place(layer: Dictionary) -> void:
	var moon: Sprite2D = layer["moon"]
	var refl: Sprite2D = layer["moon_refl"]
	var glitter: Sprite2D = layer["glitter"]
	var d := moon.offset.y
	var seen := DayNight.body_shown() * DayNight.body_alpha()
	moon.self_modulate.a *= DayNight.body_alpha()
	glitter.self_modulate.a *= seen
	refl.self_modulate.a *= seen
	refl.region_enabled = true
	refl.region_rect = Rect2(0, HORIZON + d, 320, maxf(0.0, 180.0 - HORIZON - d))
	refl.offset.y = HORIZON
	var narrow := lerpf(1.0, 0.6, smoothstep(0.0, 50.0, d))
	glitter.scale.x = narrow
	glitter.position.x = MIDDLE_X * (1.0 - narrow)
