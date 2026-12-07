shader_type spatial;
render_mode cull_disabled;
// LOOKDEV distant Tuscan landscape: field patchwork (strips in rotated cells), hedgerows, olive/oak
// stipple on the slopes, dark woods on the ridges, canopy bump so low sun rakes across the land.
uniform vec3 field_a : source_color = vec3(0.50, 0.44, 0.26);   // ploughed / fallow
uniform vec3 field_b : source_color = vec3(0.30, 0.40, 0.15);   // young wheat
uniform vec3 field_c : source_color = vec3(0.42, 0.42, 0.22);   // pasture
uniform vec3 mixed : source_color = vec3(0.24, 0.28, 0.15);
uniform vec3 wood : source_color = vec3(0.11, 0.15, 0.09);
uniform float detail = 1.0;
varying vec3 wpos;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
vec2 hash2(vec2 p) { return vec2(hash(p), hash(p + 19.19)); }
float vnoise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
// voronoi: returns (cell id hash, distance to border)
vec2 voro(vec2 p) {
	vec2 n = floor(p), f = fract(p);
	float md = 8.0, md2 = 8.0;
	vec2 mc = vec2(0.0);
	for (int j = -1; j <= 1; j++)
	for (int i = -1; i <= 1; i++) {
		vec2 g = vec2(float(i), float(j));
		vec2 o = hash2(n + g);
		vec2 r = g + o - f;
		float d = dot(r, r);
		if (d < md) { md2 = md; md = d; mc = n + g; } else if (d < md2) { md2 = d; }
	}
	return vec2(hash(mc), sqrt(md2) - sqrt(md));
}

void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	float alt = wpos.y + 266.7;
	vec2 p = wpos.xz;
	float n = vnoise(p / 380.0) * 0.65 + vnoise(p / 90.0) * 0.35;
	vec2 v = voro(p / 160.0);
	float id = v.x;
	vec3 fields = id < 0.33 ? field_a : (id < 0.7 ? field_b : field_c);
	// furrow strips inside each field
	float ang = id * 6.2831;
	vec2 dir = vec2(cos(ang), sin(ang));
	float strip = 0.5 + 0.5 * sin(dot(p, dir) * 0.9);
	fields *= mix(1.0, 0.88 + 0.12 * strip, detail);
	fields *= 0.85 + 0.3 * vnoise(p / 40.0);
	// hedgerows / tree lines on field borders
	float hedge = 1.0 - smoothstep(0.0, 0.05, v.y);
	vec3 c = mix(fields, wood * 1.2, hedge * 0.85);
	float slope_mix = smoothstep(250.0, 330.0, alt + (n - 0.5) * 60.0);
	// olive/oak stipple on slopes
	float stip = smoothstep(0.55, 0.8, vnoise(p / 9.0)) * slope_mix;
	c = mix(c, mixed, slope_mix * 0.7);
	c = mix(c, wood, stip * 0.8);
	float w = smoothstep(360.0, 450.0, alt + (n - 0.5) * 80.0);
	c = mix(c, wood * (0.8 + 0.4 * vnoise(p / 14.0)), w);
	ALBEDO = c;
	// canopy bumps on wooded parts: lets the low sun model the hills
	float bumpiness = max(w, max(stip, hedge * 0.6)) * detail;
	float e = 4.0;
	float h0 = vnoise(p / e);
	float hx = vnoise((p + vec2(0.5, 0.0)) / e);
	float hz = vnoise((p + vec2(0.0, 0.5)) / e);
	vec3 nb = normalize(vec3((h0 - hx) * 6.0 * bumpiness, 1.0, (h0 - hz) * 6.0 * bumpiness));
	NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(nb, 0.0)).xyz, 0.5 * bumpiness));
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
	AO = 1.0 - bumpiness * 0.3 * (1.0 - h0);
}
