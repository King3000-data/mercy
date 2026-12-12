shader_type spatial;
// Soft spherical glow around a flame (camera-facing). Additive, never brighter than the flame core.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec3 color : source_color = vec3(1.0, 0.62, 0.28);
uniform float strength = 0.35;
uniform float flicker = 1.0;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(
		vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
		vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0),
		vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0),
		vec4(0.0, 0.0, 0.0, 1.0));
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r2 = dot(p, p);
	float a = exp(-r2 * 5.5) * 0.85 + exp(-r2 * 40.0) * 0.4;
	a *= (1.0 - smoothstep(0.8, 1.0, sqrt(r2)));
	ALBEDO = color * a * strength * flicker;
	ALPHA = clamp(a * strength, 0.0, 1.0);
}
