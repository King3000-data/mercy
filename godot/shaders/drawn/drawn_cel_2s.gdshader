shader_type spatial;
// Drawn-cel, two-sided: cloaks, mantles, hoods, banners, leaf cards. Back faces show the LINING colour
// (a painted inner fabric) with the same painted folds, so turned edges read as two layers of cloth.
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_lambert, specular_disabled;
#include "res://shaders/drawn/drawn_cel.gdshaderinc"
#include "res://shaders/drawn/drawn_drape.gdshaderinc"

uniform vec4 lining_color : source_color = vec4(0.72, 0.65, 0.52, 1.0);
/// how much of the painted outer texture's value (folds, ink) carries through to the lining
uniform float lining_marks : hint_range(0.0, 1.0) = 0.75;
/// luminance of the outer fabric's base paint (marks darker than this darken the lining)
uniform float outer_value = 0.33;
uniform bool cutout = false;
uniform float cutout_threshold = 0.5;

void vertex() {
	drawn_drape(VERTEX, NORMAL, TIME);
}

void fragment() {
	float a;
	vec3 c = drawn_albedo(UV, a);
	if (cutout && a < cutout_threshold) {
		discard;
	}
	if (!FRONT_FACING) {
		float v = dot(c, vec3(0.299, 0.587, 0.114)) / max(outer_value, 0.05);
		c = lining_color.rgb * mix(1.0, clamp(v, 0.15, 1.2), lining_marks);
	}
	ALBEDO = c;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = FRONT_FACING ? (drawn_rim(NORMAL, VIEW) * ALBEDO * 0.6 + drawn_rim(NORMAL, VIEW) * 0.4) : vec3(0.0);
}

void light() {
	// TOWN-V06: fade the band floor with positional falloff (cluster-tile squares otherwise)
	DIFFUSE_LIGHT += drawn_band(NORMAL, LIGHT, ATTENUATION, LIGHT_COLOR) * (LIGHT_IS_DIRECTIONAL ? 1.0 : clamp(ATTENUATION * 2.0, 0.0, 1.0));
}
