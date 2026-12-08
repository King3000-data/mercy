// MERCY drawn-cel core (Belmont's Curse method): painted albedo + 3 hard light bands + coloured rim.
// Shared by characters, buildings, props, plants. See godot/docs/drawn-style-bible.md.
// Include from a spatial shader AFTER its render_mode line.

global uniform vec4 mercy_rim_color;
global uniform float mercy_rim_strength;
global uniform vec4 mercy_shadow_tint;
global uniform float mercy_wet;

group_uniforms paint;
uniform sampler2D paint_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
// c1: negative mip bias keeps the bold face marks (eyes, brows, mouth) from averaging away at the 30 px head.
uniform float paint_mip_bias = 0.0;
uniform vec4 paint_tint : source_color = vec4(1.0);
uniform float paint_saturation = 1.0;
group_uniforms bands;
/// NdotL (x shadow) thresholds: above band_lit = lit, above band_mid = half-tone, else shadow.
uniform float band_lit = 0.42;
uniform float band_mid = -0.02;
uniform float band_soft : hint_range(0.0, 0.2) = 0.025;
uniform float mid_value : hint_range(0.0, 1.0) = 0.66;
uniform float shadow_value : hint_range(0.0, 1.0) = 0.36;
/// how strongly the shadow bands take the area's colour-script shadow hue (mercy_shadow_tint)
uniform float shadow_hue : hint_range(0.0, 1.0) = 0.55;
uniform float lit_boost = 1.0;
group_uniforms rim;
uniform float rim_amount : hint_range(0.0, 3.0) = 1.0;
uniform float rim_width : hint_range(0.0, 1.0) = 0.22;
/// view-space side the rim comes from (x right, y up); the rim only paints edges facing it.
uniform vec2 rim_dir = vec2(0.85, 0.35);
uniform float rim_spread : hint_range(-1.0, 1.0) = 0.05;
uniform vec4 rim_override : source_color = vec4(0.0);
group_uniforms ink;
uniform vec4 ink_color : source_color = vec4(0.07, 0.05, 0.07, 1.0);
/// darken where the painted texture already has ink (keeps painted lines black under any light)
uniform float ink_keep : hint_range(0.0, 1.0) = 1.0;

varying float v_ink;

vec3 drawn_albedo(vec2 uv, out float alpha) {
	vec4 t = texture(paint_tex, uv, paint_mip_bias);
	alpha = t.a;
	vec3 c = t.rgb * paint_tint.rgb;
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(vec3(l), c, paint_saturation);
	return c;
}

vec3 drawn_rim(vec3 n_view, vec3 view) {
	float nd = dot(n_view, view);
	float fres = 1.0 - clamp(nd, 0.0, 1.0);
	float side = dot(normalize(n_view.xy + vec2(1e-4)), normalize(rim_dir));
	float edge = smoothstep(1.0 - rim_width, 1.0 - rim_width + 0.04, fres) * smoothstep(rim_spread - 0.05, rim_spread + 0.15, side);
	// cloth panels seen past edge-on (normal turned away from the eye) would flood with rim: keep it on the silhouette
	edge *= smoothstep(-0.25, -0.02, nd);
	// a flat panel seen edge-on has a uniformly high fresnel; a true silhouette curves away fast (nd changes per pixel)
	edge *= smoothstep(0.004, 0.03, fwidth(nd));
	vec3 rc = rim_override.a > 0.0 ? rim_override.rgb : mercy_rim_color.rgb;
	return rc * edge * rim_amount * mercy_rim_strength;
}

// banded diffuse with coloured shadows; call from light()
vec3 drawn_band(vec3 n, vec3 l, float atten, vec3 light_col) {
	float ndl = dot(n, l);
	float lv = min(ndl, atten * 2.0 - 1.0);
	float lit = smoothstep(band_lit - band_soft, band_lit + band_soft, lv);
	float mid = smoothstep(band_mid - band_soft, band_mid + band_soft, lv);
	vec3 sh = mix(vec3(shadow_value), mercy_shadow_tint.rgb * (shadow_value * 2.2), shadow_hue);
	vec3 md = mix(vec3(mid_value), mercy_shadow_tint.rgb * (mid_value * 1.6), shadow_hue * 0.35);
	vec3 v = mix(sh, md, mid);
	v = mix(v, vec3(lit_boost), lit);
	return light_col / PI * v;
}
