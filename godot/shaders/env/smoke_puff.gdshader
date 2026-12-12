shader_type spatial;
// MERCY smoke puff (particle draw pass). Billboarded, rotated per particle, shaped by domain-warped
// animated noise so each puff curls and boils as it rises. Young puffs are lit orange by the fire
// below, then cool to grey-blue and thin out. Soft-particle depth fade (no hard edges on walls/roofs),
// thins near the camera, and drifts with the shared global wind (mercy_wind).
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://shaders/style/wind.gdshaderinc"

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D depth_tex : hint_depth_texture, filter_linear_mipmap;
uniform vec4 col_lit : source_color = vec4(1.0, 0.55, 0.22, 1.0);    // fire-lit base
uniform vec4 col_mid : source_color = vec4(0.30, 0.26, 0.25, 1.0);
uniform vec4 col_cool : source_color = vec4(0.33, 0.34, 0.40, 1.0);  // grey-blue as it cools
uniform float lit_until = 0.25;       // life fraction that still carries the fire glow
uniform float lit_energy = 1.6;
uniform float opacity = 0.55;
uniform float soft_m = 0.5;
uniform float near_fade0 = 1.2;       // fully transparent closer than this (m)
uniform float near_fade1 = 4.5;       // full opacity beyond this (m)
uniform float wind_drift = 1.6;       // metres of drift per unit wind over a life
uniform float curl = 1.0;

varying float v_age;
varying float v_seed;

void vertex() {
	v_age = INSTANCE_CUSTOM.y;
	v_seed = fract(float(INSTANCE_ID) * 0.6180339);
	vec3 sc = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	mat4 bb = mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	// shared wind drift grows with age (older puffs have travelled further downwind)
	bb[3].xyz += vec3(mercy_wind.x, 0.0, mercy_wind.y) * mercy_wind.z * wind_drift * v_age * v_age;
	float a = INSTANCE_CUSTOM.x;
	mat4 rot = mat4(vec4(cos(a), -sin(a), 0.0, 0.0), vec4(sin(a), cos(a), 0.0, 0.0), vec4(0.0, 0.0, 1.0, 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	MODELVIEW_MATRIX = VIEW_MATRIX * bb * rot * mat4(vec4(sc.x, 0.0, 0.0, 0.0), vec4(0.0, sc.y, 0.0, 0.0), vec4(0.0, 0.0, sc.z, 0.0), vec4(0.0, 0.0, 0.0, 1.0));
}

void fragment() {
	vec2 uv = UV - 0.5;
	float t = TIME * 0.18 + v_seed * 17.0;
	// domain warp: two noise reads bend the lookup so the puff curls instead of sliding
	vec2 w = vec2(texture(noise_tex, UV * 0.6 + vec2(v_seed, t)).r, texture(noise_tex, UV * 0.6 + vec2(t * 0.7, v_seed + 0.5)).r) - 0.5;
	vec2 q = UV * 0.9 + w * 0.55 * curl + vec2(v_seed * 3.1, -t * 0.6);
	float n = texture(noise_tex, q).r * 0.65 + texture(noise_tex, q * 2.3 + w).r * 0.35;
	float r = length(uv + w * 0.18 * curl) * 2.0;
	float shape = smoothstep(1.0, 0.25, r) * smoothstep(0.18, 0.62, n + (1.0 - r) * 0.35);
	// painted value bands: lighter top-left rim, darker core underneath
	float shade = mix(0.78, 1.12, smoothstep(0.35, 0.75, n - uv.y * 0.5));
	vec3 c = mix(col_mid.rgb, col_cool.rgb, smoothstep(0.25, 0.9, v_age)) * shade;
	float lit = 1.0 - smoothstep(lit_until * 0.4, lit_until, v_age);
	c = mix(c, col_lit.rgb * lit_energy, lit * smoothstep(0.1, 0.9, 0.5 - uv.y) * 0.85);
	float d = texture(depth_tex, SCREEN_UV).r;
	vec4 vp = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0);
	vp.xyz /= vp.w;
	float soft = clamp((VERTEX.z - vp.z) / soft_m, 0.0, 1.0);
	float nearf = smoothstep(near_fade0, near_fade1, -VERTEX.z);
	ALBEDO = c;
	ALPHA = clamp(shape * COLOR.a * opacity * soft * nearf, 0.0, 1.0);
}
