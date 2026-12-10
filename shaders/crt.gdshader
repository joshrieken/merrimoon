// The CRT filter (scripts/crt.gd): the finished screen seen through an old monitor (owner, 2026-12-10: made
// better). Each art row is a scan of the beam: brightest down its middle, falling off to dark at its edges, and
// every row's beam the same. A soft
// glow from bright pixels into their neighbours, a faint phosphor grille across the screen's columns, darker
// corners; what the lines take is given back so the picture keeps its brightness. `strength` 0..1.
shader_type canvas_item;

uniform sampler2D screen : hint_screen_texture, filter_nearest;
// From Godot's own numbers each frame (scripts/crt.gd): how many window pixels an art pixel is (`scale_px`), where
// the picture's first art pixel starts in the window (`origin_px`), and the window's width in its pixels
// (`win_px`), against which the screen texture's own size gives the screen pixels per window pixel (2 on some
// Retina setups). So the lines are an art row apart and run along the rows whatever the window did (owner,
// 2026-12-10: "every fourth or so line is lighter", after a fullscreen launch, and still after leaving it).
uniform float scale_px = 4.0;
uniform vec2 origin_px = vec2(0.0);
uniform float win_px = 1280.0;
uniform float strength = 0.5;

float luma(vec3 c) {
	return dot(c, vec3(0.299, 0.587, 0.114));
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec3 c = texture(screen, uv).rgb;
	float k = 1.0 / (SCREEN_PIXEL_SIZE.x * win_px);
	float step_px = scale_px * k;
	vec2 one = SCREEN_PIXEL_SIZE * step_px;
	// The glow: the eight neighbours an art pixel away, and four two away, lifting a pixel toward the bright
	// ones (never darkening it), most from the brightest.
	vec3 g = vec3(0.0);
	for (int i = -1; i <= 1; i++) {
		for (int j = -1; j <= 1; j++) {
			if (i != 0 || j != 0) {
				g += texture(screen, uv + vec2(float(i), float(j)) * one).rgb * (i == 0 || j == 0 ? 1.0 : 0.6);
			}
		}
	}
	g /= 6.4;
	vec3 far = (texture(screen, uv + vec2(2.0 * one.x, 0.0)).rgb + texture(screen, uv - vec2(2.0 * one.x, 0.0)).rgb
		+ texture(screen, uv + vec2(0.0, 2.0 * one.y)).rgb + texture(screen, uv - vec2(0.0, 2.0 * one.y)).rgb) * 0.25;
	vec3 bloom = max(g - c, vec3(0.0)) * 0.3 + max(far - c, vec3(0.0)) * 0.12;
	bloom *= smoothstep(0.35, 0.9, luma(max(g, far)));
	c += bloom * strength;
	vec2 at = uv / SCREEN_PIXEL_SIZE - origin_px * k;
	// Lines only when an art pixel is big enough on the screen to show them (3 screen pixels or more).
	float big = smoothstep(2.4, 3.2, step_px);
	// The beam across its row: d is 0 at the row's middle, 1 at its edges; one width for every row.
	float d = abs(fract(at.y / step_px + 1000.0) - 0.5) * 2.0;
	// (One width for every row: a width that grew with brightness made the sky's lighter rows show as lighter
	// lines every few rows; owner, 2026-12-10.)
	float w = 0.95;
	float beam = exp(-1.6 * pow(d / w, 2.4));
	// (Divided by the beam's own average across a row, so a row keeps its brightness on the whole.)
	float avg = 0.0;
	for (int k = 0; k < 8; k++) {
		avg += exp(-1.6 * pow((float(k) + 0.5) / 8.0 / w, 2.4));
	}
	avg /= 8.0;
	float line = mix(1.0, beam / avg, big * strength * 0.5);
	// The grille: each screen column leans red, green or blue in turn, faintly.
	float col = mod(floor(at.x), 3.0);
	vec3 mask = vec3(col == 0.0 ? 1.0 : 0.86, col == 1.0 ? 1.0 : 0.86, col == 2.0 ? 1.0 : 0.86);
	mask = mix(vec3(1.0), mask, big * strength * 0.5);
	// Darker corners.
	vec2 v = uv * (1.0 - uv);
	float vig = pow(clamp(v.x * v.y * 18.0, 0.0, 1.0), 0.16 * strength);
	// What the grille takes away, given back.
	c /= mix(1.0, 0.907, big * strength * 0.5);
	COLOR = vec4(c * line * mask * vig, 1.0);
}
