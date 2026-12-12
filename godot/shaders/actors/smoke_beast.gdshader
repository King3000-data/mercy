// TOWN-V06 (Jared: "the hound is a solid black unlit blob"): smoke-beast body for the hound / smoke
// dogs (06 §larvae: an assumed body of shadow and air). Dark charcoal-violet, shaded by the scene
// lights in two soft bands (never pure black), a cool moon rim and a hot ember rim on the silhouette,
// faint ember veins crawling through the smoke, and a noise DISSOLVE for banishment: the body burns
// away into ash from glowing edges (dissolve 0 = whole, 1 = gone). No gore.
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;

uniform vec3 body_col : source_color = vec3(0.16, 0.13, 0.18);
uniform vec3 shade_col : source_color = vec3(0.07, 0.055, 0.10);
uniform vec3 ember_col : source_color = vec3(1.0, 0.42, 0.14);
uniform vec3 moon_col : source_color = vec3(0.55, 0.62, 1.0);
uniform float ember_rim = 0.9;
uniform float moon_rim = 0.55;
uniform float veins = 0.35;
uniform float dissolve : hint_range(0.0, 1.0) = 0.0;

varying vec3 wpos;

float h31(vec3 p) { p = fract(p * 0.3183099 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float n3(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h31(i), h31(i + vec3(1, 0, 0)), f.x), mix(h31(i + vec3(0, 1, 0)), h31(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(h31(i + vec3(0, 0, 1)), h31(i + vec3(1, 0, 1)), f.x), mix(h31(i + vec3(0, 1, 1)), h31(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float fbm3(vec3 p) { return n3(p) * 0.55 + n3(p * 2.1 + 3.7) * 0.3 + n3(p * 4.3 + 7.1) * 0.15; }

void vertex() {
	// object space keeps the pattern glued to the running body (no swimming)
	wpos = VERTEX;
}

void fragment() {
	float n = fbm3(wpos * 3.2 + vec3(0.0, -TIME * 0.6, 0.0));
	// banishment: burn away from glowing edges
	float edge = 0.0;
	if (dissolve > 0.0) {
		float d = n - dissolve * 1.15 + 0.08;
		if (d < 0.0) { discard; }
		edge = 1.0 - smoothstep(0.0, 0.09, d);
	}
	ALBEDO = mix(shade_col, body_col, smoothstep(0.25, 0.75, n));
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	float vein = smoothstep(0.70, 0.80, fbm3(wpos * 6.0 + vec3(TIME * 0.2, -TIME * 0.9, 0.0))) * veins;
	EMISSION = ember_col * (fres * ember_rim * (0.7 + 0.3 * n) + vein) + moon_col * fres * moon_rim * 0.35
		+ ember_col * edge * 3.0;
}

void light() {
	// two soft bands; every positional term carries ATTENUATION (no cluster-tile squares)
	float nd = dot(NORMAL, LIGHT);
	float band = 0.35 + 0.65 * smoothstep(-0.1, 0.35, nd);
	// e1 capture: at 1.6 the warm street lights lifted the body to a pale pink faceted plaster look;
	// keep it a dark smoke mass the rims cut out of the night
	DIFFUSE_LIGHT += band * ATTENUATION * LIGHT_COLOR / PI * 0.75;
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float back = clamp(dot(-LIGHT, VIEW) * 0.5 + 0.5, 0.0, 1.0);
	// silhouette rim is light itself, not tinted by the dark body
	SPECULAR_LIGHT += fres * back * ATTENUATION * LIGHT_COLOR * 0.12;
}
