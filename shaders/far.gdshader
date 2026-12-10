// Something far off in the sky, softened and hazed as the ark is (shaders/ark.gdshader's `soft` and `haze`): the
// shuttle while it's back by the ark, crisping up as it comes in (scripts/shuttle.gd; owner, 2026-12-10).
shader_type canvas_item;

uniform float soft = 0.0;
uniform float haze = 0.0;
uniform vec3 haze_color = vec3(0.5);
varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	if (soft > 0.0) {
		// Rings round the middle, out to `soft` frame pixels, weighted by alpha so the edge softens into the sky.
		vec2 per = vec2(length(vec2(dFdx(UV.x), dFdy(UV.x))), length(vec2(dFdx(UV.y), dFdy(UV.y))))
			/ max(length(vec2(dFdx(world.x), dFdy(world.x))), 0.0001);
		vec4 sum = vec4(c.rgb * c.a, c.a) * 2.0;
		float n = 2.0;
		for (int r = 1; r <= 3; r++) {
			float rad = soft * float(r) / 3.0;
			float wgt = 1.0 - float(r) * 0.2;
			for (int i = 0; i < 8; i++) {
				float ang = float(i) * 0.785398 + float(r) * 0.26;
				vec4 s = texture(TEXTURE, UV + vec2(cos(ang), sin(ang)) * per * rad);
				sum += vec4(s.rgb * s.a, s.a) * wgt;
				n += wgt;
			}
		}
		c = vec4(sum.rgb / max(sum.a, 0.0001), sum.a / n);
	}
	COLOR = vec4(mix(c.rgb, haze_color, haze), c.a) * COLOR;
}
