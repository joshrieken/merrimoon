// The fog (scripts/weather_view.gd): banks of mist drifting slowly over the water and the far shore, thickest low
// over the horizon, broken up by layered noise and laid down in a 4x4 ordered dither (no soft blur), each art pixel
// on or off. `amount` 0..1 brings it in; `drift` moves it (0 with reduced motion).
shader_type canvas_item;

uniform float amount = 0.0;
uniform float drift = 0.0;
uniform vec4 tint : source_color = vec4(1.0);
// Where the band is thickest and how tall it is, how wide and tall its billows are, and how solid its middle is:
// the fog low over the horizon by default; the weather's cloud deck high in the sky (weather_view.gd).
uniform float band_y = 104.0;
uniform float band_h = 20.0;
uniform vec2 billow = vec2(46.0, 9.0);
uniform float solid = 0.34;
varying vec2 world;

const float BAYER[16] = float[](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec2 px = floor(world);
	// Wide, flat banks: stretched sideways, drifting.
	vec2 q = vec2((px.x + drift) / billow.x, px.y / billow.y);
	float n = noise(q) * 0.6 + noise(q * 2.1 + 7.3) * 0.3 + noise(q * 4.3 - 3.1) * 0.1;
	// Thickest in a band over the horizon (y ~100), thinning above and below.
	float band = exp(-pow((px.y - band_y) / band_h, 2.0));
	// Banks rather than a sheet: the noise sharpened, so there are gaps.
	float v = amount * band * smoothstep(0.35, 0.75, n);
	// Flat in the middle of a bank, dithered only across its edge (v 0.15 to 0.45), clear beyond.
	float b = BAYER[int(mod(px.y, 4.0)) * 4 + int(mod(px.x, 4.0))] / 16.0;
	float edge = clamp((v - 0.15) / 0.3, 0.0, 1.0);
	float a = v >= 0.45 ? solid + 0.16 * clamp((v - 0.45) / 0.4, 0.0, 1.0) : (edge > b ? solid * 0.88 : 0.0);
	COLOR = vec4(tint.rgb, a);
}
