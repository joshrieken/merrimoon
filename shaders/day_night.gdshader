// A lake layer by day and night (scripts/day_night.gd): its night art (TEXTURE) and its day art (day_tex, the
// same size: the `<layer>_day` layer of art/src/stillglass.aseprite). While the time turns, each art pixel goes
// over on a 4x4 ordered pattern, the rows nearest the horizon first, so the light sweeps up the sky and the dark
// falls from the top. With `twinkle` each star fades to a quarter and back on its own time, as the prototype's
// style.css: three groups (by where the star sits), every 3.2, 4.4 or 5.6 seconds.
shader_type canvas_item;

uniform float day = 0.0;
uniform sampler2D day_tex : filter_nearest, repeat_disable;
// The layer repeats sideways (the stars) rather than holding its edge.
uniform bool wrap = false;
// The day's light (DayNight.LIGHTS): the day art's colors times `grade`, plus `grade_add`.
uniform vec3 grade = vec3(1.0);
uniform vec3 grade_add = vec3(0.0);
uniform bool twinkle = false;
varying vec2 world;
// The node's modulate (in fragment(), COLOR already holds the texture's pixel times it).
varying vec4 tint;

const float BAYER[16] = float[](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	tint = COLOR;
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	if (day > 0.0) {
		vec2 px = floor(world);
		float b = BAYER[int(mod(px.y, 4.0)) * 4 + int(mod(px.x, 4.0))] / 16.0;
		float low = clamp((px.y + 20.0) / 200.0, 0.0, 1.0);
		if (day >= 1.0 || day > b * 0.5 + (1.0 - low) * 0.5) {
			c = texture(day_tex, wrap ? fract(UV) : UV);
			c.rgb = clamp(c.rgb * grade + grade_add, 0.0, 1.0);
		}
	}
	if (twinkle) {
		vec2 cell = floor(world / 4.0);
		int g = int(mod(floor(fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453) * 3.0), 3.0));
		float period = g == 0 ? 3.2 : (g == 1 ? 4.4 : 5.6);
		float ahead = g == 0 ? 0.0 : (g == 1 ? 1.6 : 3.0);
		c.a *= 0.625 + 0.375 * cos(TAU * fract((TIME + ahead) / period));
	}
	COLOR = c * tint;
}
