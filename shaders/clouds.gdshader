// The lake's clouds as they drift (scripts/main.gd): each cloud's outer ring (marked by its blue, 70) dotted on
// the art's pixel grid, or, where it crosses the moon's disc, lit as a silver lining with the cloud's body letting
// the moon show faintly through. Works in the lake's own coordinates, so the light stays on the moon.
shader_type canvas_item;

uniform vec2 moon = vec2(248.5, 38.5);
uniform float moon_r = 17.5;
uniform vec4 rim : source_color = vec4(0.502, 0.478, 0.769, 1.0);
varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec2 px = floor(world);
	bool ring = c.a > 0.0 && abs(c.b * 255.0 - 70.0) < 0.5;
	if (distance(px + 0.5, moon) < moon_r + 0.5) {
		if (ring) {
			c = vec4(rim.rgb, 0.9);
		} else {
			c.a = min(c.a, 0.86);
		}
	} else if (ring && mod(px.x + px.y, 2.0) > 0.5) {
		c.a = 0.0;
	}
	COLOR = c * COLOR;
}
