// MERCY painted finish — role: leather
// Banded diffuse with a soft broad specular (belts, boots, scabbard).
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_lambert;

#include "res://shaders/painted_common.gdshaderinc"

uniform float spec_strength : hint_range(0.0, 1.0) = 0.25;

void fragment() {
	vec3 alb = mercy_albedo(UV);
	if (use_normal_tex) {
		NORMAL_MAP = texture(normal_tex, UV).rgb;
		NORMAL_MAP_DEPTH = normal_depth;
	}
	float fr = mercy_fresnel(NORMAL, VIEW, 1.5);
	if (mercy_shader_tier >= 2) {
		alb *= 1.0 - edge_darken * fr * 0.6;
	}
	ALBEDO = alb;
	ROUGHNESS = roughness;
	v_tangent_vs = TANGENT;
	EMISSION = mercy_rim(NORMAL, VIEW);
}

void light() {
	vec3 lc = mercy_grade_light(LIGHT_COLOR, LIGHT_IS_DIRECTIONAL) / PI;
	float ndl = dot(NORMAL, LIGHT);
	float lit = mercy_shader_tier >= 2 ? mix(clamp(ndl, 0.0, 1.0), mercy_bands(ndl, band_softness), 0.5) : clamp(ndl, 0.0, 1.0);
	DIFFUSE_LIGHT += lc * ATTENUATION * lit;
	DIFFUSE_LIGHT += mercy_shadow_fill(lc, lit, ATTENUATION);
	vec3 h = normalize(LIGHT + VIEW);
	SPECULAR_LIGHT += lc * ATTENUATION * pow(clamp(dot(NORMAL, h), 0.0, 1.0), mix(48.0, 8.0, roughness)) * spec_strength;
}
