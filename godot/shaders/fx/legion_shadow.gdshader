shader_type spatial;
// Floor telegraph: a cold, spreading shadow where a hand is about to fall (no UI marker).
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform float amount = 0.0;
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float ang = atan(p.y, p.x);
	float ragged = 0.82 + 0.12 * sin(ang * 7.0 + TIME * 2.0) + 0.06 * sin(ang * 13.0 - TIME * 3.0);
	float a = (1.0 - smoothstep(ragged * 0.55, ragged, r)) * amount;
	ALBEDO = vec3(0.02, 0.01, 0.03);
	ALPHA = clamp(a * 0.85, 0.0, 0.9);
}
