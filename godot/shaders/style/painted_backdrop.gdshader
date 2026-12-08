// v0.4 painted backdrop card: a hand-painted panorama layer (AI-generated, edited) wrapped on a
// cylindrical curtain around the town. UV.x = arc metres, UV.y = 0 bottom .. 1 top.
// Mirrored repeat along the arc keeps the ring seamless; clouds can scroll.
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled, depth_draw_opaque;

uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_enable;
uniform float tile_m = 1000.0;      // arc metres per image width
uniform float phase = 0.0;          // image offset (in tiles) so the hero part faces the lane
uniform float scroll_mps = 0.0;     // cloud drift, arc metres per second
uniform float v0 = 0.0;             // image rows used: v0 (bottom) .. v1 (top), in image space 0=top
uniform float v1 = 1.0;
uniform vec3 tint = vec3(1.0);
uniform float lift = 0.0;           // add a little haze colour (atmosphere toward the town)
uniform vec3 haze_col = vec3(0.72, 0.56, 0.58);
uniform float use_alpha = 1.0;

void fragment() {
	float u = UV.x / tile_m + phase + TIME * scroll_mps / tile_m;
	float f = fract(u * 0.5) * 2.0;
	float mu = f < 1.0 ? f : 2.0 - f;
	float du = dFdx(UV.x / tile_m);
	float dv = dFdx(UV.y);
	float iy = mix(v1, v0, UV.y);   // UV.y 0 -> image row v1 (bottom), 1 -> v0 (top)
	vec4 c = textureGrad(tex, vec2(mu, iy), vec2(abs(du), 0.0), vec2(0.0, abs(dFdy(iy)) + abs(dv) * 0.0));
	vec3 col = mix(c.rgb * tint, haze_col, lift);
	ALBEDO = col;
	if (use_alpha > 0.5) {
		ALPHA = c.a;
		ALPHA_SCISSOR_THRESHOLD = 0.5;
	}
}
