// MERCY — gothic painted finish: shared code for every character role shader.
// Look: realistic PBR-ish base, softened into painted light: wrap / banded diffuse, strong cool rim
// for silhouette readability on dark backgrounds, warm firelight vs cool moonlight grading, optional
// edge darkening. Cheap enough for the Mobile renderer; heavier terms are gated by mercy_shader_tier
// (0 = rim + grade only, 1 = + wrap/sheen, 2 = full) which Settings sets per quality preset.

global uniform int mercy_shader_tier;
global uniform vec4 mercy_rim_color;
global uniform float mercy_rim_strength;
global uniform vec4 mercy_shadow_tint;
global uniform vec4 mercy_fire_tint;
global uniform float mercy_grade_strength;

uniform vec4 albedo_color : source_color = vec4(1.0);
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable, hint_default_white;
uniform bool use_albedo_tex = false;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform bool use_normal_tex = false;
uniform float normal_depth : hint_range(0.0, 4.0) = 1.0;
uniform float roughness : hint_range(0.0, 1.0) = 0.8;
uniform float rim_scale : hint_range(0.0, 3.0) = 1.0;      // per-material multiplier on the global rim
uniform float rim_power : hint_range(0.5, 8.0) = 3.0;
uniform float edge_darken : hint_range(0.0, 1.0) = 0.25;   // painterly darkening toward grazing angles
uniform float band_softness : hint_range(0.01, 0.5) = 0.18; // width of the painted light/shadow transition

varying vec3 v_tangent_vs;

vec3 mercy_albedo(vec2 uv) {
	vec3 c = albedo_color.rgb;
	if (use_albedo_tex) {
		c *= texture(albedo_tex, uv).rgb;
	}
	return c;
}

// Fresnel-style factor 0 (facing) .. 1 (grazing)
float mercy_fresnel(vec3 n, vec3 v, float p) {
	return pow(1.0 - clamp(dot(n, v), 0.0, 1.0), p);
}

// Painted banded falloff: three soft steps instead of a smooth Lambert ramp.
float mercy_bands(float ndl, float soft) {
	float a = smoothstep(0.0 - soft, 0.0 + soft, ndl) * 0.55;
	float b = smoothstep(0.45 - soft, 0.45 + soft, ndl) * 0.45;
	return a + b;
}

// Cool rim as emission: always readable against dark scenes, unaffected by shadows.
vec3 mercy_rim(vec3 n, vec3 v) {
	float f = mercy_fresnel(n, v, rim_power);
	return mercy_rim_color.rgb * f * mercy_rim_strength * rim_scale * 0.6;
}

// Light colour grade: moonlight (directional) cooled, fire / point lights warmed.
vec3 mercy_grade_light(vec3 light_color, bool directional) {
	vec3 tint = directional ? mix(vec3(1.0), vec3(0.82, 0.9, 1.12), mercy_grade_strength)
		: mix(vec3(1.0), mercy_fire_tint.rgb * 1.25, mercy_grade_strength * 0.6);
	return light_color * tint;
}

// Shadow-side fill toward deep blue (adds where the light does not reach).
vec3 mercy_shadow_fill(vec3 light_color, float lit, float atten) {
	return mercy_shadow_tint.rgb * light_color * (1.0 - lit) * 0.06 * clamp(atten + 0.4, 0.0, 1.0);
}
