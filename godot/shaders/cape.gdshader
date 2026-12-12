// MERCY painted finish — role: cape
// As cloth, two-sided, with stronger sheen and banding (cloaks, mantles).
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, diffuse_lambert, cull_disabled;

#include "res://shaders/painted_common.gdshaderinc"

uniform vec4 sheen_color : source_color = vec4(0.75, 0.78, 0.95, 1.0);
uniform float sheen_strength : hint_range(0.0, 2.0) = 0.75;
uniform float band_mix : hint_range(0.0, 1.0) = 0.5; // demo-gaps: softer (was 0.75)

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
	float lit = clamp(ndl, 0.0, 1.0);
	if (mercy_shader_tier >= 1) {
		float wrapped = clamp((ndl + 0.25) / 1.25, 0.0, 1.0);
		lit = mercy_shader_tier >= 2 ? mix(wrapped, mercy_bands(ndl, band_softness), band_mix) : wrapped;
		// velvet: grazing-angle sheen that follows the light
		float sheen = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0) * clamp(ndl + 0.5, 0.0, 1.0);
		DIFFUSE_LIGHT += lc * ATTENUATION * sheen_color.rgb * sheen * sheen_strength;
	}
	DIFFUSE_LIGHT += lc * ATTENUATION * lit;
	DIFFUSE_LIGHT += mercy_shadow_fill(lc, lit, ATTENUATION);
}
