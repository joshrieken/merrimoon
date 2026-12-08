// The CRT filter (scripts/crt.gd): the finished screen seen through an old monitor. Scanlines on the art's own
// rows (each art pixel's row darker at its edges), a faint phosphor grille across the screen's columns, a little
// glow bleeding from bright pixels into their neighbours, and darker corners. `strength` 0..1.
shader_type canvas_item;

uniform sampler2D screen : hint_screen_texture, filter_nearest;
uniform float step_px = 4.0;
uniform float strength = 0.5;

void fragment() {
	vec2 uv = SCREEN_UV;
	vec3 c = texture(screen, uv).rgb;
	vec2 one = SCREEN_PIXEL_SIZE * step_px;
	vec3 g = texture(screen, uv + vec2(one.x, 0.0)).rgb + texture(screen, uv - vec2(one.x, 0.0)).rgb
		+ texture(screen, uv + vec2(0.0, one.y)).rgb + texture(screen, uv - vec2(0.0, one.y)).rgb;
	g *= 0.25;
	// The glow: bright neighbours lift a pixel, never darken it.
	c += max(g - c, vec3(0.0)) * 0.35 * strength + g * g * 0.08 * strength;
	vec2 at = uv / SCREEN_PIXEL_SIZE;
	float big = step(2.5, step_px);
	// Scanlines: across each art row, darkest at its top and bottom edges.
	float f = fract(at.y / step_px) * 2.0 - 1.0;
	float line = 1.0 - big * strength * 0.55 * f * f;
	// The grille: each screen column leans red, green or blue in turn.
	float col = mod(floor(at.x), 3.0);
	vec3 mask = vec3(col == 0.0 ? 1.0 : 0.82, col == 1.0 ? 1.0 : 0.82, col == 2.0 ? 1.0 : 0.82);
	mask = mix(vec3(1.0), mask, big * strength * 0.45);
	// Darker corners.
	vec2 v = uv * (1.0 - uv);
	float vig = pow(clamp(v.x * v.y * 16.0, 0.0, 1.0), 0.18 * strength);
	// What the lines and grille take away, given back in brightness.
	c *= 1.0 + 0.3 * strength * big;
	COLOR = vec4(c * line * mask * vig, 1.0);
}
