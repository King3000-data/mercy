shader_type spatial;
render_mode cull_disabled, diffuse_lambert;
// Round 2 painted vista. Distant Tuscan landscape from the real DEM ring, painted as a patchwork:
// valley fields (ploughed earth with furrows, young wheat, fallow, vines), hedgerow and cypress
// lines on field boundaries, olive terraces on the middle slopes, dark holm-oak / chestnut woods on
// the ridges. Aerial perspective cools and lifts values with distance (blue-violet, not a slab).
uniform vec3 plough : source_color = vec3(0.50, 0.36, 0.24);
uniform vec3 wheat : source_color = vec3(0.42, 0.50, 0.22);
uniform vec3 fallow : source_color = vec3(0.62, 0.54, 0.32);
uniform vec3 olive : source_color = vec3(0.47, 0.52, 0.40);
uniform vec3 wood : source_color = vec3(0.13, 0.19, 0.12);
uniform vec3 haze_col : source_color = vec3(0.50, 0.52, 0.70);
varying vec3 wpos;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
vec4 cells(vec2 p) { // voronoi fields: x = edge distance, yz = id
	vec2 i = floor(p), f = fract(p); vec2 id = vec2(0); float d1 = 9.0, d2 = 9.0;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 g = vec2(float(x), float(y)); vec2 o = vec2(hash(i + g), hash(i + g + 7.1)) * 0.85;
		vec2 r = g + o - f; float d = dot(r, r);
		if (d < d1) { d2 = d1; d1 = d; id = i + g; } else if (d < d2) { d2 = d; }
	}
	return vec4(sqrt(d2) - sqrt(d1), id, sqrt(d1));
}

void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	float alt = wpos.y + 266.7;
	vec2 p = wpos.xz;
	float n = vnoise(p / 380.0) * 0.65 + vnoise(p / 90.0) * 0.35;
	vec4 c4 = cells(p / 160.0);
	float k = hash(c4.yz);
	float ang = k * 6.2831;
	float stripe = sin(dot(p, vec2(cos(ang), sin(ang))) * 0.9);
	vec3 f;
	if (k < 0.3) f = plough * (0.86 + 0.14 * stripe);
	else if (k < 0.58) f = wheat * (0.92 + 0.08 * stripe);
	else if (k < 0.78) f = fallow * (0.92 + 0.08 * vnoise(p / 8.0));
	else f = mix(olive, wheat, 0.4) * (0.8 + 0.2 * step(0.2, stripe));
	float hedge = 1.0 - smoothstep(0.015, 0.04, c4.x);
	float cyp = step(0.55, vnoise(p / 6.0)) * step(0.5, hash(c4.yz + 3.0));
	f = mix(f, wood * (0.9 + cyp * 0.2), hedge * (0.55 + cyp * 0.45));
	float terr = smoothstep(270.0, 300.0, alt) * (1.0 - smoothstep(350.0, 400.0, alt + (n - 0.5) * 60.0));
	float rows = step(0.5, fract(alt * 0.35)) * step(0.45, vnoise(p / 3.0));
	vec3 olives = mix(olive * 0.85, olive * 1.15, rows);
	vec3 c = mix(f, olives, terr * smoothstep(0.35, 0.55, n));
	float woods = smoothstep(360.0, 440.0, alt + (n - 0.5) * 90.0);
	c = mix(c, wood * (0.8 + 0.4 * vnoise(p / 14.0)), woods);
	float distance_m = length(wpos.xz - CAMERA_POSITION_WORLD.xz);
	float haze = 1.0 - exp(-distance_m / 2600.0);
	float up = clamp((wpos.y - CAMERA_POSITION_WORLD.y) / 400.0, 0.0, 1.0);
	c = mix(c, haze_col, clamp(haze * 0.72 + up * 0.1, 0.0, 0.86));
	ALBEDO = c;
	EMISSION = c * (0.10 + haze * 0.35);
	ROUGHNESS = 1.0;
	SPECULAR = 0.05;
}
