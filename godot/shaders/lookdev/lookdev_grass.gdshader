shader_type spatial;
render_mode cull_disabled;
// LOOKDEV procedural grass blades (MultiMesh). UV.y = 0 at the root, 1 at the tip; COLOR.r = blade random.
uniform vec3 root_col : source_color = vec3(0.10, 0.14, 0.05);
uniform vec3 tip_col : source_color = vec3(0.45, 0.55, 0.20);
uniform vec3 dry_col : source_color = vec3(0.62, 0.52, 0.28);
uniform float dry_amount = 0.25;
uniform float translucency = 0.6;
uniform float wind = 0.08;
varying float tipf;
varying vec3 wpos;
varying float rnd;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	tipf = UV.y;
	rnd = COLOR.r;
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float sway = (vnoise(wpos.xz * 0.15 + vec2(TIME * 0.3)) - 0.5) * wind;
	VERTEX.x += sway * tipf * tipf;
	// soft, up-facing normals: grass shades like a lit mass, not like flat cards
	NORMAL = normalize(mix(NORMAL, (inverse(MODEL_MATRIX) * vec4(0.0, 1.0, 0.0, 0.0)).xyz, 0.75));
}

void fragment() {
	float patch = vnoise(wpos.xz / 6.0);
	vec3 tip = mix(tip_col, dry_col, smoothstep(1.0 - dry_amount, 1.0, patch * 0.7 + rnd * 0.5));
	vec3 c = mix(root_col, tip, smoothstep(0.0, 0.9, tipf));
	c *= mix(0.8, 1.15, rnd);
	ALBEDO = c;
	BACKLIGHT = c * translucency;
	ROUGHNESS = 0.75;
	SPECULAR = 0.25;
	AO = mix(0.45, 1.0, smoothstep(0.0, 0.6, tipf));
	AO_LIGHT_AFFECT = 0.6;
}
