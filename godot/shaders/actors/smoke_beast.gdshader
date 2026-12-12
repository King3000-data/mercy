// TOWN-V06 (Jared: "the hound is a solid black unlit blob"): smoke-beast body for the hound / smoke
// dogs (06 §larvae: an assumed body of shadow and air). Dark charcoal-violet, shaded by the scene
// lights in two soft bands (never pure black), a cool moon rim and a hot ember rim on the silhouette,
// faint ember veins crawling through the smoke, and a noise DISSOLVE for banishment: the body burns
// away into ash from glowing edges (dissolve 0 = whole, 1 = gone). No gore.
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;

// TOWN-V06 #4 (e3: under the warm street lights it read as a red-brown wolf): cooler, darker body
uniform vec3 body_col : source_color = vec3(0.105, 0.10, 0.13);
uniform vec3 shade_col : source_color = vec3(0.035, 0.035, 0.055);
uniform vec3 ember_col : source_color = vec3(1.0, 0.42, 0.14);
uniform vec3 moon_col : source_color = vec3(0.55, 0.62, 1.0);
uniform float ember_rim = 0.45;   // e3: 0.9 painted the whole faceted flank orange-brown
uniform float moon_rim = 0.55;
uniform float veins = 0.35;
uniform float dissolve : hint_range(0.0, 1.0) = 0.0;
uniform float wisp = 1.0;   // smoke fringe: the silhouette frays into drifting wisps (0 = hard edge)
// helper #5 (wisp fray not visible at gameplay size): the surface billows outward in slow
// smoke lobes (object-space noise, rising), so the outline itself boils at 1080p
uniform float billow = 0.16;   // object units (wolf.glb is fit at ~0.39 scale: ~6 cm in the world)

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
	float b = n3(VERTEX * 2.2 + vec3(0.0, -TIME * 0.9, TIME * 0.25));
	VERTEX += NORMAL * (b - 0.35) * billow * wisp;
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
	// smoke fringe: near the silhouette the body frays into rising wisps, so it reads as a shape of
	// smoke and not a solid animal (noise rises with time, in object space)
	float fr0 = 1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	if (wisp > 0.0) {
		// helper #5: coarser, faster-rising noise and a wider fringe band so whole ragged
		// tongues of the silhouette are eaten away (the old 4.5x fray was sub-pixel at gameplay size)
		float wn = fbm3(wpos * 2.6 + vec3(0.0, -TIME * 1.6, TIME * 0.35));
		if (wn < (fr0 - 0.30) * 1.6 * wisp) { discard; }
	}
	ALBEDO = mix(shade_col, body_col, smoothstep(0.25, 0.75, n));
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	float vein = smoothstep(0.70, 0.80, fbm3(wpos * 6.0 + vec3(TIME * 0.2, -TIME * 0.9, 0.0))) * veins;
	float fres_t = fres * fres;   // narrower ember rim (only the true silhouette glows)
	EMISSION = ember_col * (fres_t * ember_rim * (0.7 + 0.3 * n) + vein) + moon_col * fres * moon_rim * 0.35
		+ ember_col * edge * 3.0;
}

void light() {
	// two soft bands; every positional term carries ATTENUATION (no cluster-tile squares)
	float nd = dot(NORMAL, LIGHT);
	float band = 0.35 + 0.65 * smoothstep(-0.1, 0.35, nd);
	// e1 capture: at 1.6 the warm street lights lifted the body to a pale pink faceted plaster look;
	// keep it a dark smoke mass the rims cut out of the night
	// e3: the warm lamps tinted the body red-brown; smoke takes their value, little of their hue
	vec3 lc = mix(vec3(dot(LIGHT_COLOR, vec3(0.30, 0.59, 0.11))), LIGHT_COLOR, 0.3);
	DIFFUSE_LIGHT += band * ATTENUATION * lc / PI * 0.6;
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float back = clamp(dot(-LIGHT, VIEW) * 0.5 + 0.5, 0.0, 1.0);
	// silhouette rim is light itself, not tinted by the dark body
	SPECULAR_LIGHT += fres * back * ATTENUATION * LIGHT_COLOR * 0.12;
}
