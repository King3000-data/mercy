shader_type spatial;
render_mode cull_disabled;
// Distant Tuscan landscape colour by altitude (metres relative to the Monteriggioni piazza, 266.7 m a.s.l.)
// and a large-scale patch noise: valley fields (ochre / green wheat), olive-and-wood middle slopes,
// dark holm-oak / chestnut woods on the Montagnola and Chianti ridges.
uniform vec3 field_a : source_color = vec3(0.47, 0.42, 0.26);
uniform vec3 field_b : source_color = vec3(0.33, 0.38, 0.19);
uniform vec3 mixed : source_color = vec3(0.26, 0.29, 0.17);
uniform vec3 wood : source_color = vec3(0.12, 0.16, 0.10);
varying vec3 wpos;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	float alt = wpos.y + 266.7;
	float n = vnoise(wpos.xz / 380.0) * 0.65 + vnoise(wpos.xz / 90.0) * 0.35;
	vec3 fields = mix(field_a, field_b, step(0.5, n));
	vec3 c = mix(fields, mixed, smoothstep(250.0, 330.0, alt + (n - 0.5) * 60.0));
	c = mix(c, wood, smoothstep(360.0, 450.0, alt + (n - 0.5) * 80.0));
	float distance_m=length(wpos.xz-CAMERA_POSITION_WORLD.xz);
	float haze=1.0-exp(-distance_m/1800.0);
	c=mix(c,vec3(0.42,0.32,0.43),haze*0.85);
	c*=0.94+0.06*vnoise(wpos.xz/18.0);
	ALBEDO = c;
	EMISSION=c*(0.25+haze*0.6);
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
}
