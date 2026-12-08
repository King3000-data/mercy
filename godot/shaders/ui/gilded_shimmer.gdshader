shader_type canvas_item;
// v0.5 title logotype: slow gilded shimmer band sweeping across the gold leaf, plus a fade.
uniform float fade : hint_range(0.0, 1.0) = 1.0;
uniform float period = 6.5;        // seconds between sweeps
uniform float band = 0.075;        // band half-width in uv
uniform float strength = 0.55;

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float lum = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	// gold-ness: warm and bright (keeps the lapis/vermilion fills and the ink halo untouched)
	float gold = smoothstep(0.30, 0.62, lum) * smoothstep(0.02, 0.18, c.r - c.b);
	float ph = fract(TIME / period) * 1.9 - 0.45;
	float x = UV.x * 0.82 + UV.y * 0.30;
	float s = exp(-pow((x - ph) / band, 2.0));
	float glint = s * gold * strength;
	c.rgb += vec3(1.0, 0.92, 0.70) * glint;
	c.a *= fade;
	COLOR = c;
}
