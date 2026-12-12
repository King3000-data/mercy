shader_type spatial;
// MERCY env fire (env-assets pass, 11 Dec 2026): a painted, layered flame on a Y-billboard quad.
// Two scrolling noise octaves distort a teardrop mask; three hard-edged value bands give a white-gold
// core, an orange body and deep-red licking tips (BC-style banded paint, not a smooth glow).
// Additive, depth-tested, soft-faded where it meets geometry (no hard intersection line).
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://shaders/style/wind.gdshaderinc"

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D depth_tex : hint_depth_texture, filter_linear_mipmap;
uniform vec4 col_core : source_color = vec4(1.0, 0.96, 0.78, 1.0);
uniform vec4 col_body : source_color = vec4(1.0, 0.56, 0.16, 1.0);
uniform vec4 col_tip : source_color = vec4(0.78, 0.16, 0.05, 1.0);
uniform float energy = 1.3;
uniform float speed = 1.0;
uniform float turbulence = 1.0;   // tongue sway (candles low, house fires high)
uniform float base_width = 0.62;  // 0..1 of the quad at the root
uniform float soft_m = 0.08;      // soft-particle fade distance in metres
uniform float phase = 0.0;
uniform float lean = 0.25;        // wind lean of the tip, fraction of quad width

varying float v_phase;

void vertex() {
	// Y-axis billboard that keeps the node's scale (flames stay upright, always face the camera)
	vec3 sc = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	vec3 right = normalize(cross(vec3(0.0, 1.0, 0.0), INV_VIEW_MATRIX[2].xyz));
	vec3 fwd = normalize(cross(right, vec3(0.0, 1.0, 0.0)));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(right * sc.x, 0.0), vec4(0.0, sc.y, 0.0, 0.0), vec4(fwd * sc.z, 0.0), MODEL_MATRIX[3]);
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
	vec3 o = MODEL_MATRIX[3].xyz;
	v_phase = phase + o.x * 1.37 + o.z * 2.11;
	float h = 1.0 - UV.y;
	VERTEX.x += h * h * (lean * (sin(TIME * 2.3 + v_phase) * 0.35 + mercy_wind.x * mercy_wind.z));
}

void fragment() {
	float h = 1.0 - UV.y;                       // 0 root .. 1 top
	float t = TIME * speed + v_phase;
	float n1 = texture(noise_tex, vec2(UV.x * 0.9 + v_phase * 0.13, UV.y * 0.75 + t * 0.9)).r;
	float n2 = texture(noise_tex, vec2(UV.x * 2.1 - v_phase * 0.07, UV.y * 1.7 + t * 1.65)).r;
	float n = n1 * 0.62 + n2 * 0.38;
	float x = (UV.x - 0.5) * 2.0;
	x += (n1 - 0.5) * 0.9 * turbulence * h;     // tongues sway more toward the tip
	float w = base_width * mix(1.0, 0.08, pow(h, 0.75));
	w *= mix(0.45, 1.0, smoothstep(0.0, 0.28, h)); // teardrop: rounded, narrower root
	float shape = 1.0 - smoothstep(w * 0.45, w, abs(x));
	shape *= smoothstep(0.0, 0.16, h + (n - 0.5) * 0.12); // ragged, soft root (no flat bottom)
	float f = shape * (0.55 + n * 0.9) - h * 0.95;
	float tip = smoothstep(0.02, 0.10, f);
	float body = smoothstep(0.22, 0.30, f);
	float core = smoothstep(0.48, 0.56, f);
	vec3 c = mix(col_tip.rgb, col_body.rgb, body);
	c = mix(c, col_core.rgb, core);
	float flick = 0.88 + 0.12 * sin(t * 11.0) * sin(t * 7.3 + 1.7);
	// soft particles: fade where the quad meets the wick / log / wall behind
	float d = texture(depth_tex, SCREEN_UV).r;
	vec4 vp = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0);
	vp.xyz /= vp.w;
	float soft = clamp((VERTEX.z - vp.z) / soft_m, 0.0, 1.0);
	ALBEDO = c * tip * energy * flick * soft;
}
