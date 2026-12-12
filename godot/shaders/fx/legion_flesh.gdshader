shader_type spatial;
// Legion's flesh: wet near-black hide with a sick violet rim, slow crowd breathing in the vertices,
// per-instance phase so the mass heaves like many bodies, and a noise dissolve for the expulsion.
render_mode diffuse_lambert, specular_schlick_ggx;

uniform float breath = 0.0;      // 0..1 driven by the boss (inhale swell)
uniform float dissolve = 0.0;    // 0 whole .. 1 gone
uniform float hurt = 0.0;        // flash on hits
uniform vec3 rim_col : source_color = vec3(0.42, 0.16, 0.34);

float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

varying vec3 wpos;

void vertex() {
	float ph = float(INSTANCE_ID) * 1.37;
	float w = 0.035 * sin(TIME * 1.6 + ph + VERTEX.y * 3.1) + 0.02 * sin(TIME * 3.7 + ph * 2.0 + VERTEX.x * 5.0);
	VERTEX += NORMAL * (w + breath * 0.07);
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float n = vnoise(wpos.xy * 6.0 + vec2(0.0, TIME * 0.2)) * 0.6 + vnoise(wpos.xy * 19.0) * 0.4;
	if (dissolve > 0.0 && n < dissolve * 1.1 - 0.05) { discard; }
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.6);
	vec3 base = mix(vec3(0.028, 0.022, 0.03), vec3(0.07, 0.05, 0.06), n);
	ALBEDO = base;
	ROUGHNESS = 0.35 + 0.4 * n;      // wet in places
	SPECULAR = 0.6;
	EMISSION = rim_col * rim * 0.55 + vec3(1.0, 0.95, 0.9) * hurt * 0.8;
	float edge = dissolve > 0.0 ? 1.0 - smoothstep(0.0, 0.06, n - (dissolve * 1.1 - 0.05)) : 0.0;
	EMISSION += vec3(1.0, 0.97, 0.9) * edge * 3.0;   // burns away in white light, not fire
}
