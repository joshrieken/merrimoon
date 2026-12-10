// The big ark in the opening (scripts/opening.gd): coming into sunlight, and its thrusters running.
// `sun` sweeps the light across it from the left (0 all in shadow, 1 all lit), the edge in four dithered steps;
// in shadow it's a dark silhouette in `shade`. The thruster glow (the faint pixels under it) flows downward and
// pulses, a step at a time.
shader_type canvas_item;

uniform float sun : hint_range(0.0, 1.0) = 1.0;
// On the lake as well as in the opening (owner, 2026-12-09: the big ark stays, crisp): its day look by
// DayNight.follow's `day` (mixed as shaders/day_night.gdshader does, graded by the day's light), and on the water
// its reflection's sway (`ripple`, as day_night's).
uniform float day = 0.0;
uniform sampler2D day_tex : filter_nearest, repeat_disable;
uniform vec3 grade = vec3(1.0);
uniform vec3 grade_add = vec3(0.0);
uniform float ripple = 0.0;
varying vec2 world;
uniform vec4 shade : source_color = vec4(0.07, 0.06, 0.16, 1.0);
// The node's modulate (in fragment(), COLOR already holds the texture's pixel times it).
varying vec4 tint;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	tint = COLOR;
}


void fragment() {
	vec2 uv = UV;
	if (ripple > 0.0) {
		float row = floor(world.y);
		float near = clamp((row - 100.0) / 80.0, 0.0, 1.0);
		float sway = sin(TIME * 1.7 + row * 0.73) * 0.6 + sin(TIME * 0.9 - row * 0.31) * 0.4;
		// (In screen pixels: the art is drawn at a tenth of a screen pixel or so, so sway by screen pixels' worth.)
		float per = length(vec2(dFdx(uv.x), dFdy(uv.x)));
		uv.x += floor(sway * ripple * (0.4 + 0.6 * near) + 0.5) * per;
	}
	vec4 c = texture(TEXTURE, uv);
	if (day > 0.0) {
		float w = smoothstep(0.0, 1.0, day);
		vec4 d = texture(day_tex, uv);
		d.rgb = clamp(d.rgb * grade + grade_add * clamp(dot(d.rgb, vec3(0.299, 0.587, 0.114)) * 4.0, 0.0, 1.0), 0.0, 1.0);
		float a = mix(c.a, d.a, w);
		vec3 rgb = (c.rgb * c.a * (1.0 - w) + d.rgb * d.a * w) / max(a, 0.0001);
		c = vec4(rgb, a);
	}
	vec2 px = floor(uv / TEXTURE_PIXEL_SIZE);
	// (Only under the hull, rows 63 on: the faint pixels higher up are its other glows, which stay still.)
	if (c.a > 0.0 && c.a < 0.5 && px.y >= 63.0) {
		float step_n = floor(TIME * 7.0);
		// The checker of the glow scrolling down a row each step, and a slow three-step pulse.
		float on = mod(px.x + px.y - step_n, 2.0);
		float pulse = 0.7 + 0.3 * floor(3.0 * (0.5 + 0.5 * sin(TIME * 5.3))) / 2.0;
		c.a = on < 1.0 ? c.a * 1.6 * pulse : 0.0;
	}
	float across = px.x * TEXTURE_PIXEL_SIZE.x;
	float edge = sun * 1.3 - 0.15;
	// (Owner, 2026-12-09: the edge's steps read as stark vertical lines.) A wider edge in more steps, each step's
	// boundary broken up by a 4x4 ordered dither so no straight line runs down the hull.
	float lit = clamp((edge - across) / 0.2, 0.0, 1.0);
	int bx = int(mod(px.x, 4.0));
	int by = int(mod(px.y, 4.0));
	float bayer[16] = {0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0};
	float d = (bayer[by * 4 + bx] + 0.5) / 16.0;
	lit = clamp(floor(lit * 4.0 + d) / 4.0, 0.0, 1.0);
	vec3 dark = c.rgb * shade.rgb * 2.2;
	COLOR = vec4(mix(dark, c.rgb, lit), c.a) * tint;
}
