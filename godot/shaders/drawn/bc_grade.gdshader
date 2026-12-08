shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, depth_test_disabled, cull_disabled, fog_disabled, shadows_disabled;
// BC look (--look=bc): frame-level illustration grade. Belmont's Curse groups VALUE by DEPTH and keeps one
// dominant key hue per scene:
//   foreground (nearer than the action plane)  -> dark, simplified silhouette in the key's shadow colour
//   action plane (characters, the walkway)      -> the clearest read: full value range, own colours kept
//   background (behind the action plane)        -> lighter, lower contrast, less detail, tinted toward the key
// Depth fades toward the KEY HUE (atmospheric tint), not toward grey or black. Values are gradient-mapped
// onto a 3-colour key ramp, compressed per layer and softly posterised into bands.
// Drawn by a full-screen quad on the camera (render_priority after the depth ink quad).

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;

group_uniforms palette;
uniform vec4 key_shadow : source_color = vec4(0.17, 0.10, 0.09, 1.0);
uniform vec4 key_mid : source_color = vec4(0.62, 0.36, 0.20, 1.0);
uniform vec4 key_light : source_color = vec4(1.00, 0.82, 0.52, 1.0);
uniform vec4 haze : source_color = vec4(0.93, 0.66, 0.38, 1.0);     // what distance dissolves into
uniform vec4 fg_tint : source_color = vec4(0.13, 0.08, 0.08, 1.0);  // foreground silhouette colour
/// how much of each surface's own chroma survives the key ramp (action plane / background)
uniform float keep_mid : hint_range(0.0, 1.5) = 0.85;
uniform float keep_bg : hint_range(0.0, 1.5) = 0.30;

group_uniforms depth;
uniform float focus = 16.0;        // metres to the action plane (set every frame)
uniform float fg_gap = 2.2;        // nearer than focus - fg_gap = foreground
uniform float bg_gap = 1.6;        // farther than focus + bg_gap = background
uniform float bg_range = 26.0;     // metres over which the background reaches full haze
uniform float haze_amount : hint_range(0.0, 1.0) = 0.62;
uniform float fg_amount : hint_range(0.0, 1.0) = 0.78;
uniform float max_lod : hint_range(0.0, 6.0) = 2.6;   // background detail reduction (screen mips)

group_uniforms values;
uniform vec2 mid_range = vec2(0.07, 1.0);   // action-plane luminance range after grading
uniform vec2 bg_range_v = vec2(0.40, 0.92); // background luminance range (lighter, compressed)
uniform vec2 fg_range_v = vec2(0.05, 0.22); // foreground luminance range (dark)
uniform float bands : hint_range(2.0, 12.0) = 5.0;
uniform float posterise : hint_range(0.0, 1.0) = 0.55;
uniform float band_edge : hint_range(0.01, 0.5) = 0.18;
uniform float strength : hint_range(0.0, 1.0) = 1.0;

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

float linear_depth(vec2 uv, mat4 inv) {
	float d = texture(depth_tex, uv).r;
	vec4 p = inv * vec4(uv * 2.0 - 1.0, d, 1.0);
	return -p.z / p.w;
}

float luma(vec3 c) {
	return dot(c, vec3(0.299, 0.587, 0.114));
}

vec3 key_ramp(float l) {
	return l < 0.5 ? mix(key_shadow.rgb, key_mid.rgb, l * 2.0) : mix(key_mid.rgb, key_light.rgb, (l - 0.5) * 2.0);
}

float soft_posterise(float l) {
	float x = l * bands;
	float f = fract(x);
	float stepped = (floor(x) + smoothstep(0.5 - band_edge, 0.5 + band_edge, f)) / bands;
	return mix(l, stepped, posterise);
}

void fragment() {
	float d = linear_depth(SCREEN_UV, INV_PROJECTION_MATRIX);
	float far = clamp((d - focus - bg_gap) / bg_range, 0.0, 1.0);
	far = 1.0 - (1.0 - far) * (1.0 - far);                 // reaches haze quickly behind the plane
	float bgw = smoothstep(0.0, 0.08, far);
	float fgw = 1.0 - smoothstep(focus - fg_gap - 1.5, focus - fg_gap, d);
	vec3 src = textureLod(screen, SCREEN_UV, far * max_lod).rgb;
	vec3 sharp = texture(screen, SCREEN_UV).rgb;
	float l = clamp(luma(src), 0.0, 1.0);
	// value grouping by depth
	vec2 rng = mix(mid_range, bg_range_v, bgw);
	rng = mix(rng, fg_range_v, fgw);
	float lv = mix(rng.x, rng.y, soft_posterise(l));
	// gradient map onto the key ramp, keep part of the surface's own chroma
	vec3 chroma = src - vec3(l);
	float keep = mix(keep_mid, keep_bg, bgw) * (1.0 - fgw);
	vec3 col = key_ramp(lv) + chroma * keep;
	// atmospheric tint toward the key hue (lighter), foreground toward the dark silhouette colour
	col = mix(col, mix(col, haze.rgb, 0.85) * (0.82 + 0.3 * lv), far * haze_amount);
	col = mix(col, fg_tint.rgb * (0.7 + 1.6 * lv), fgw * fg_amount);
	ALBEDO = mix(sharp, clamp(col, 0.0, 1.0), strength);
}
