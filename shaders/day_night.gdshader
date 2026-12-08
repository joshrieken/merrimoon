// A lake layer by day and night (scripts/day_night.gd): its night art (TEXTURE) and its day art (day_tex, the
// same size: the `<layer>_day` layer of art/src/stillglass.aseprite). While the time turns, each art pixel fades
// smoothly from one to the other (owner, 2026-12-08: gradual as the day's lights blend, not a dither), the rows
// nearest the horizon first, so the light sweeps up the sky and the dark falls from the top. With `twinkle` each star fades to a quarter and back on its own time, as the prototype's
// style.css: three groups (by where the star sits), every 3.2, 4.4 or 5.6 seconds.
shader_type canvas_item;

uniform float day = 0.0;
uniform sampler2D day_tex : filter_nearest, repeat_disable;
// The layer repeats sideways (the stars) rather than holding its edge.
uniform bool wrap = false;
// Past its edges on a wide screen the layer carries on mirrored (owner, 2026-12-08: a held edge column stretched
// into streaks).
uniform bool mirror = false;
// Or, left of its edge, a stretch of it repeated (art pixels tile_from to tile_to): the pier running on to the shore.
uniform vec2 tile = vec2(0.0);
// The day's light (DayNight.LIGHTS): the day art's colors times `grade`, plus `grade_add` (only as much as a color
// has light: the darks stay dark, owner 2026-12-08: the morning lifted space's black to plum).
uniform vec3 grade = vec3(1.0);
uniform vec3 grade_add = vec3(0.0);
uniform bool twinkle = false;
// Reflections on the water (owner, 2026-12-08): each row swaying sideways by whole pixels, out of step with the
// next, more toward the viewer (`ripple` pixels at most); `sparkle` makes each row of a light's path come and go.
uniform float ripple = 0.0;
uniform bool sparkle = false;
varying vec2 world;
// The node's modulate (in fragment(), COLOR already holds the texture's pixel times it).
varying vec4 tint;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	tint = COLOR;
}

void fragment() {
	vec2 uv = UV;
	if (tile.y > tile.x && uv.x < 0.0) {
		float w = 1.0 / TEXTURE_PIXEL_SIZE.x;
		uv.x = (tile.x + mod(uv.x * w - tile.x, tile.y - tile.x)) / w;
	} else if (mirror) {
		uv.x = 1.0 - abs(mod(uv.x, 2.0) - 1.0);
	}
	if (ripple > 0.0) {
		float row = floor(world.y);
		float near = clamp((row - 100.0) / 80.0, 0.0, 1.0);
		float sway = sin(TIME * 1.7 + row * 0.73) * 0.6 + sin(TIME * 0.9 - row * 0.31) * 0.4;
		uv.x += floor(sway * ripple * (0.4 + 0.6 * near) + 0.5) * TEXTURE_PIXEL_SIZE.x;
	}
	vec4 c = texture(TEXTURE, uv);
	if (day > 0.0) {
		// Each row starts its fade a little after the row under it: the low rows lead by half the turn.
		float low = clamp((floor(world.y) + 20.0) / 200.0, 0.0, 1.0);
		float w = day >= 1.0 ? 1.0 : smoothstep(0.0, 1.0, clamp((day - (1.0 - low) * 0.5) / 0.5, 0.0, 1.0));
		vec4 d = texture(day_tex, wrap ? fract(uv) : uv);
		d.rgb = clamp(d.rgb * grade + grade_add * clamp(dot(d.rgb, vec3(0.299, 0.587, 0.114)) * 4.0, 0.0, 1.0), 0.0, 1.0);
		// (Weighted by each side's alpha, so an empty pixel on one side doesn't darken the other as it fades.)
		float a = mix(c.a, d.a, w);
		vec3 rgb = (c.rgb * c.a * (1.0 - w) + d.rgb * d.a * w) / max(a, 0.0001);
		c = vec4(rgb, a);
	}
	if (twinkle) {
		vec2 cell = floor(world / 4.0);
		int g = int(mod(floor(fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453) * 3.0), 3.0));
		float period = g == 0 ? 3.2 : (g == 1 ? 4.4 : 5.6);
		float ahead = g == 0 ? 0.0 : (g == 1 ? 1.6 : 3.0);
		c.a *= 0.625 + 0.375 * cos(TAU * fract((TIME + ahead) / period));
	}
	if (sparkle) {
		float row = floor(world.y);
		c.a *= 0.55 + 0.45 * step(0.0, sin(TIME * 2.6 + row * 2.1 + floor(world.x / 6.0) * 1.3));
	}
	COLOR = c * tint;
}
