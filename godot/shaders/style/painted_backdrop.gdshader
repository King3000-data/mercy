// v0.4 painted backdrop card: a hand-painted panorama layer (AI-generated, edited) wrapped on a
// cylindrical curtain around the town. UV.x = arc metres, UV.y = 0 bottom .. 1 top.
// Mirrored repeat along the arc keeps the ring seamless.
// v0.5 (Jared: "I love the sky"): the sky is no longer one scrolling sheet. The painting is split in
// the shader into its smooth colour GRADIENT (a heavily mip-blurred sample, kept almost still) and
// its cloud DETAIL (painting minus gradient). The detail is re-added in three height bands that
// drift at different speeds (parallax: low clouds faster), and each band's opacity breathes with a
// very slow low-frequency noise so shapes evolve. Band weights sum to 1 and every band samples the
// same painting, so at rest it reproduces the painting and the colours never change; seamless
// because all sampling goes through the same mirrored wrap.
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled, depth_draw_opaque;

uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_enable;
uniform float tile_m = 1000.0;      // arc metres per image width
uniform float phase = 0.0;          // image offset (in tiles) so the hero part faces the lane
uniform float scroll_mps = 0.0;     // cloud drift, arc metres per second (0 = static card)
uniform float v0 = 0.0;             // image rows used: v0 (bottom) .. v1 (top), in image space 0=top
uniform float v1 = 1.0;
uniform vec3 tint = vec3(1.0);
uniform float lift = 0.0;           // add a little haze colour (atmosphere toward the town)
uniform vec3 haze_col = vec3(0.72, 0.56, 0.58);
uniform float use_alpha = 1.0;
// cloud layers (only when scroll_mps > 0)
uniform vec3 layer_speed = vec3(0.45, 1.0, 1.8);  // x high, y mid, z low band (multiples of scroll)
uniform float base_speed = 0.08;                  // the gradient barely moves
uniform float evolve = 0.16;                      // opacity breathing amplitude
uniform float grad_lod = 4.5;   // TOWN-V06: the sky uses ~9 (see painted_backdrop.gd)
uniform float band_lo = 0.20;   // card height (UV.y) of the low/mid band boundary
uniform float band_hi = 0.34;   // mid/high boundary
uniform float band_soft = 0.05;
uniform float time_override = -1.0;               // >= 0 freezes time (pixel-diff checks)
uniform float horizon_cool = 0.0;                 // 0..1 desaturate warm low rows toward moonlit grey

float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 s = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), s.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), s.x), s.y);
}

float mirror_u(float u) {
	float f = fract(u * 0.5) * 2.0;
	return f < 1.0 ? f : 2.0 - f;
}

void fragment() {
	float t = time_override >= 0.0 ? time_override : TIME;
	float iy = mix(v1, v0, UV.y);   // UV.y 0 -> image row v1 (bottom), 1 -> v0 (top)
	float ub = UV.x / tile_m + phase;
	float du = abs(dFdx(UV.x / tile_m));
	vec2 gy = vec2(0.0, abs(dFdy(iy)));
	vec4 c;
	if (scroll_mps <= 0.0) {
		c = textureGrad(tex, vec2(mirror_u(ub), iy), vec2(du, 0.0), gy);
	} else {
		float s = t * scroll_mps / tile_m;
		vec3 grad = textureLod(tex, vec2(mirror_u(ub + s * base_speed), iy), grad_lod).rgb;
		// three height bands: smooth partition of unity over CARD height (UV.y 0 bottom .. 1 top).
		// TOWN-V06: the bands used image rows (iy), but the gameplay camera only sees the lower ~half
		// of the card (UV.y ~0.05-0.55), so the frame showed one band; band_lo/band_hi are card heights
		float wl = 1.0 - smoothstep(band_lo - band_soft, band_lo + band_soft, UV.y);
		float wh = smoothstep(band_hi - band_soft, band_hi + band_soft, UV.y);
		vec3 w = vec3(wh, 1.0 - wh - wl, wl);
		vec3 det = vec3(0.0);
		float alpha = 0.0;
		for (int k = 0; k < 3; k++) {
			if (w[k] <= 0.001) {
				continue;
			}
			float uk = ub + s * layer_speed[k];
			vec2 q = vec2(mirror_u(uk), iy);
			vec4 ck = textureGrad(tex, q, vec2(du, 0.0), gy);
			vec3 gk = textureLod(tex, q, grad_lod).rgb;
			// slow opacity breathing, carried with the drifting cloud (no popping: value noise is C1)
			float n = vnoise(vec2(uk * 9.0 + float(k) * 17.0, iy * 3.0 + t * 0.011 * (1.0 + float(k) * 0.3)));
			det += w[k] * (ck.rgb - gk) * (1.0 + evolve * (n * 2.0 - 1.0));
			alpha += w[k] * ck.a;
		}
		c = vec4(clamp(grad + det, 0.0, 1.0), alpha);
	}
	vec3 col = mix(c.rgb * tint, haze_col, lift);
	// TOWN-V06 (sunset band at the horizon read as dusk): cool the warm rows near the BOTTOM OF THE
	// CARD (UV.y 0; e2: image-row weighting never reached the visible low sky) to moonlit violet-grey,
	// keeping their value so the cloud shapes stay; the rest of the sky loses a little warmth too
	float hz = horizon_cool * (0.35 + 0.65 * (1.0 - smoothstep(0.04, 0.55, UV.y)));
	float lum = dot(col, vec3(0.30, 0.59, 0.11));
	float warm = clamp((col.r - col.b) * 3.0, 0.0, 1.0);   // only warm (pink/orange) pixels
	col = mix(col, lum * vec3(0.80, 0.82, 1.18), hz * warm);
	ALBEDO = col;
	if (use_alpha > 0.5) {
		ALPHA = c.a;
		ALPHA_SCISSOR_THRESHOLD = 0.5;
	}
}
