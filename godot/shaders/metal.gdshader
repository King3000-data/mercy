// MERCY painted finish — role: metal
// Crisp specular (sharp highlight + painted hot spot) for iron, steel, mail.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_lambert;

#include "res://shaders/painted_common.gdshaderinc"

uniform vec4 metal_tint : source_color = vec4(0.8, 0.82, 0.86, 1.0);
uniform float spec_power : hint_range(8.0, 512.0) = 140.0;
uniform float spec_strength : hint_range(0.0, 4.0) = 1.6;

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
	float lit = clamp(ndl, 0.0, 1.0) * 0.55;
	DIFFUSE_LIGHT += lc * ATTENUATION * lit;
	DIFFUSE_LIGHT += mercy_shadow_fill(lc, lit, ATTENUATION);
	vec3 h = normalize(LIGHT + VIEW);
	float nh = clamp(dot(NORMAL, h), 0.0, 1.0);
	float s = pow(nh, spec_power);
	if (mercy_shader_tier >= 1) {
		s = max(s, smoothstep(0.9, 0.96, pow(nh, spec_power * 0.25)) * 0.5); // painted crisp hot spot
	}
	SPECULAR_LIGHT += lc * ATTENUATION * metal_tint.rgb * s * spec_strength * step(0.0, ndl);
}
