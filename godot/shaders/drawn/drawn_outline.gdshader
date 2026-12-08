shader_type spatial;
// Inverted-hull ink for drawn-cel objects. Width is in SCREEN PIXELS (so the contour holds at gameplay
// distance), clamped to a world-space maximum for close-ups; brush-like variation along the surface.
// If the mesh carries smoothed outline normals in COLOR (rgb = n*0.5+0.5, a = width scale) set use_color_normals.
render_mode unshaded, cull_front, depth_draw_opaque, shadows_disabled, fog_disabled, specular_disabled;
#include "res://shaders/drawn/drawn_drape.gdshaderinc"

uniform vec4 ink : source_color = vec4(0.07, 0.05, 0.07, 1.0);
uniform float width_px = 2.6;
uniform float width_world_max = 0.018;
uniform float width_world_min = 0.0015;
uniform float wobble : hint_range(0.0, 1.0) = 0.35;
uniform float wobble_freq = 7.0;
uniform bool use_color_normals = false;
uniform float depth_push = 0.0002;
uniform float ref_height = 1080.0;
// Fade the hull where the surface faces the camera: silhouettes (normal ~ perpendicular to view) keep full width,
// but concave interiors (eye sockets, nostrils, mouth corners) can no longer poke dark ink through the face.
uniform float facing_fade_from = 2.0;   // >1 = off (default keeps old behaviour)
uniform float facing_fade_to = 3.0;

float h3(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.1, 0.2, 0.3));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float vnoise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	vec3 n = NORMAL;
	drawn_drape(VERTEX, n, TIME);
	float wscale = 1.0;
	if (use_color_normals) {
		n = normalize(COLOR.rgb * 2.0 - 1.0);
		wscale = COLOR.a;
	}
	vec4 view_pos = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec3 nv = normalize((MODELVIEW_MATRIX * vec4(n, 0.0)).xyz);
	float dist = max(-view_pos.z, 0.01);
	// pixels -> world at this depth (ref_height: width_px is authored for a 1080-line screen)
	float px_world = dist * 2.0 / (abs(PROJECTION_MATRIX[1][1]) * ref_height);
	float wob = mix(1.0, 0.55 + 0.9 * vnoise(VERTEX * wobble_freq), wobble);
	float w = clamp(width_px * px_world * wob, width_world_min, width_world_max) * wscale;
	w *= 1.0 - smoothstep(facing_fade_from, facing_fade_to, nv.z);
	// push along the model-space normal (scale-corrected) and nudge away from the camera
	float sc = length((MODELVIEW_MATRIX * vec4(n, 0.0)).xyz);
	VERTEX += n * (w / max(sc, 1e-4));
	VERTEX -= (inverse(MODELVIEW_MATRIX) * vec4(0.0, 0.0, depth_push * dist, 0.0)).xyz;
}

void fragment() {
	ALBEDO = ink.rgb;
}
