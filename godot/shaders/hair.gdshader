// MERCY painted finish — role: hair
// Kajiya-Kay style anisotropic highlight along the strand (mesh tangent), soft diffuse.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, diffuse_lambert, cull_disabled;

#include "res://shaders/painted_common.gdshaderinc"

uniform float aniso_shift : hint_range(-1.0, 1.0) = 0.1;
uniform float aniso_power : hint_range(4.0, 256.0) = 60.0;
uniform float aniso_strength : hint_range(0.0, 2.0) = 0.35;
uniform vec4 highlight_tint : source_color = vec4(1.0, 0.92, 0.8, 1.0);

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
	float lit = clamp(ndl * 0.75 + 0.25, 0.0, 1.0);
	DIFFUSE_LIGHT += lc * ATTENUATION * lit;
	DIFFUSE_LIGHT += mercy_shadow_fill(lc, lit, ATTENUATION);
	if (mercy_shader_tier >= 2) {
		vec3 t = normalize(v_tangent_vs + NORMAL * aniso_shift);
		vec3 h = normalize(LIGHT + VIEW);
		float th = dot(t, h);
		float s = pow(sqrt(max(1.0 - th * th, 0.0)), aniso_power);
		SPECULAR_LIGHT += lc * ATTENUATION * highlight_tint.rgb * s * aniso_strength * clamp(ndl + 0.2, 0.0, 1.0);
	} else if (mercy_shader_tier >= 1) {
		vec3 h = normalize(LIGHT + VIEW);
		SPECULAR_LIGHT += lc * ATTENUATION * pow(clamp(dot(NORMAL, h), 0.0, 1.0), 32.0) * 0.12;
	}
}
