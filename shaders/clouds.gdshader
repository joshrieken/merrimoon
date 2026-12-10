// The lake's clouds as they drift (scripts/main.gd), by night and day (scripts/day_night.gd: day_tex, each art
// pixel fading smoothly from one to the other as the time turns, no dither: owner, 2026-12-10). Each cloud's outer ring (marked by its color:
// blue 70 by night, red 250 by day) is dotted on the art's pixel grid, or, where it crosses the moon's disc, lit
// as a silver lining (warm by day) with the cloud's body letting the moon show faintly through. Works in the
// lake's own coordinates, so the light stays on the moon.
shader_type canvas_item;

uniform float day = 0.0;
uniform sampler2D day_tex : filter_nearest;
uniform vec2 moon = vec2(248.5, 38.5);
uniform float moon_r = 17.5;
uniform vec4 rim : source_color = vec4(0.502, 0.478, 0.769, 1.0);
uniform vec4 rim_day : source_color = vec4(1.0, 0.863, 0.478, 1.0);
// The day's light (DayNight.LIGHTS), as shaders/day_night.gdshader.
uniform vec3 grade = vec3(1.0);
uniform vec3 grade_add = vec3(0.0);
varying vec2 world;
// The node's modulate (in fragment(), COLOR already holds the texture's pixel times it).
varying vec4 tint;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	tint = COLOR;
}

// One side's pixel (night or day art): its outer ring dotted, or over the moon's disc a silver lining with the body
// letting the moon show through.
vec4 side(vec4 c, bool lit_day, vec2 px) {
	bool ring = c.a > 0.0 && (lit_day ? abs(c.r * 255.0 - 250.0) < 0.5 : abs(c.b * 255.0 - 70.0) < 0.5);
	if (lit_day) {
		c.rgb = clamp(c.rgb * grade + grade_add * clamp(dot(c.rgb, vec3(0.299, 0.587, 0.114)) * 4.0, 0.0, 1.0), 0.0, 1.0);
	}
	if (distance(px + 0.5, moon) < moon_r + 0.5) {
		if (ring) {
			c = vec4(lit_day ? rim_day.rgb : rim.rgb, 0.9);
		} else {
			c.a = min(c.a, 0.86);
		}
	} else if (ring && mod(px.x + px.y, 2.0) > 0.5) {
		c.a = 0.0;
	}
	return c;
}

void fragment() {
	vec2 px = floor(world);
	vec4 c = day >= 1.0 ? vec4(0.0) : side(texture(TEXTURE, UV), false, px);
	if (day > 0.0) {
		vec4 d = side(texture(day_tex, UV), true, px);
		float w = smoothstep(0.0, 1.0, day);
		// (Weighted by each side's alpha, so an empty pixel on one side doesn't darken the other as it fades.)
		float a = mix(c.a, d.a, w);
		vec3 rgb = (c.rgb * c.a * (1.0 - w) + d.rgb * d.a * w) / max(a, 0.0001);
		c = vec4(rgb, a);
	}
	COLOR = c * tint;
}
