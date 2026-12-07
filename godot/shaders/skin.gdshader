// MERCY painted finish — role: skin
// Soft wrap lighting with a warm subsurface tint at the terminator.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_lambert;

#include "res://shaders/painted_common.gdshaderinc"

uniform float wrap : hint_range(0.0, 1.0) = 0.45;
uniform vec4 subsurface_tint : source_color = vec4(0.85, 0.32, 0.22, 1.0);
uniform float subsurface_strength : hint_range(0.0, 1.0) = 0.35;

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
	float lit;
	if (mercy_shader_tier >= 1) {
		lit = clamp((ndl + wrap) / (1.0 + wrap), 0.0, 1.0);
		lit = mercy_shader_tier >= 2 ? mix(lit, mercy_bands(ndl + wrap * 0.5, band_softness), 0.35) : lit;
		float term = clamp(1.0 - abs(ndl) * 2.0, 0.0, 1.0) * subsurface_strength;
		DIFFUSE_LIGHT += lc * ATTENUATION * (lit + subsurface_tint.rgb * term * 0.5);
	} else {
		lit = clamp(ndl, 0.0, 1.0);
		DIFFUSE_LIGHT += lc * ATTENUATION * lit;
	}
	DIFFUSE_LIGHT += mercy_shadow_fill(lc, lit, ATTENUATION);
	vec3 h = normalize(LIGHT + VIEW);
	SPECULAR_LIGHT += lc * ATTENUATION * pow(clamp(dot(NORMAL, h), 0.0, 1.0), 24.0) * 0.08 * (1.0 - roughness);
}
