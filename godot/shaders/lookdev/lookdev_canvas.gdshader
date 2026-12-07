shader_type canvas_item;
render_mode unshaded;
// LOOKDEV display-space painterly pass, after native AgX and transparent foliage.
uniform sampler2D screen_tex : hint_screen_texture, filter_linear, repeat_disable;

uniform float exposure = 1.0;
// painterly filter
uniform int kuwahara_radius = 0;          // pixels at 1080p (0 = off)
uniform float brush_warp = 0.0;           // px of noise warp before the filter (organic strokes)
uniform float brush_scale = 140.0;
// outlines
uniform float outline_strength = 0.0;
uniform float outline_width = 1.0;        // pixels at 1080p
uniform vec3 outline_col : source_color = vec3(0.1, 0.06, 0.05);
uniform float outline_depth_thr = 0.06;
uniform float outline_normal_thr = 0.35;
uniform float outline_far = 200.0;        // metres: outlines fade out toward here
// depth layering (painted vistas)
uniform vec3 layer_col : source_color = vec3(0.8, 0.6, 0.6);
uniform float layer_near = 60.0;
uniform float layer_far = 2500.0;
uniform float layer_amount = 0.0;
uniform float layer_steps = 0.0;          // >0: quantise distance into flat layers
uniform float layer_flatten = 0.0;        // remove contrast in far layers
// tonemap + grade (display space)
uniform float contrast = 1.0;
uniform float saturation = 1.0;
uniform vec3 lift : source_color = vec3(0.0);
uniform vec3 gain : source_color = vec3(1.0);
uniform float gamma_ = 1.0;
uniform vec3 shadow_tint : source_color = vec3(0.5);
uniform vec3 highlight_tint : source_color = vec3(0.5);
uniform float split_amount = 0.0;
// palette (4-key ramp by luminance), mixed by palette_amount
uniform vec3 pal0 : source_color = vec3(0.08, 0.05, 0.14);
uniform vec3 pal1 : source_color = vec3(0.32, 0.14, 0.26);
uniform vec3 pal2 : source_color = vec3(0.80, 0.36, 0.30);
uniform vec3 pal3 : source_color = vec3(1.0, 0.82, 0.55);
uniform float palette_amount = 0.0;
uniform float palette_keep_chroma = 0.35;
// soft light bands
uniform float bands = 0.0;                // number of luminance steps (0 = off)
uniform float band_soft = 0.25;
uniform float band_amount = 0.0;
// texture
uniform float paper_amount = 0.0;
uniform float grain_amount = 0.0;
uniform float stroke_amount = 0.0;
uniform float vignette = 0.25;
uniform int debug_nan = 0;



float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

vec3 kuwahara(vec2 uv, vec2 px, int r) {
	vec3 m[4];
	vec3 s[4];
	for (int k = 0; k < 4; k++) { m[k] = vec3(0.0); s[k] = vec3(0.0); }
	float n = float((r + 1) * (r + 1));
	for (int j = -r; j <= r; j++) {
		for (int i = -r; i <= r; i++) {
			vec3 c = texture(screen_tex, uv + vec2(float(i), float(j)) * px).rgb;
			vec3 c2 = c * c;
			if (i <= 0 && j <= 0) { m[0] += c; s[0] += c2; }
			if (i >= 0 && j <= 0) { m[1] += c; s[1] += c2; }
			if (i <= 0 && j >= 0) { m[2] += c; s[2] += c2; }
			if (i >= 0 && j >= 0) { m[3] += c; s[3] += c2; }
		}
	}
	float best = 1e9;
	vec3 outc = vec3(0.0);
	for (int k = 0; k < 4; k++) {
		vec3 mu = m[k] / n;
		vec3 var = abs(s[k] / n - mu * mu);
		float v = var.r + var.g + var.b;
		if (v < best) { best = v; outc = mu; }
	}
	return outc;
}

vec3 ramp(float l) {
	l = clamp(l, 0.0, 1.0);
	if (l < 0.33) return mix(pal0, pal1, l / 0.33);
	if (l < 0.66) return mix(pal1, pal2, (l - 0.33) / 0.33);
	return mix(pal2, pal3, (l - 0.66) / 0.34);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 res = 1.0 / SCREEN_PIXEL_SIZE;
	float k1080 = res.y / 1080.0;
	vec2 px = 1.0 / res;
	// brush warp
	vec2 wuv = uv;
	if (brush_warp > 0.0) {
		vec2 q = uv * vec2(res.x / res.y, 1.0) * brush_scale;
		vec2 w = vec2(vnoise(q), vnoise(q + 17.3)) - 0.5;
		wuv += w * brush_warp * k1080 * px * 2.0;
	}
	vec3 hdr;
	int r = int(round(float(kuwahara_radius) * k1080));
	if (r > 0) {
		hdr = kuwahara(wuv, px, r);
	} else {
		hdr = texture(screen_tex, wuv).rgb;
	}
	vec3 c = hdr;
	// Restrained luminance-edge ink. Completed colour buffer includes foliage.
	if (outline_strength > 0.0) {
		vec2 o = px * outline_width * k1080;
		vec3 dx = texture(screen_tex, uv + vec2(o.x,0.0)).rgb - texture(screen_tex, uv - vec2(o.x,0.0)).rgb;
		vec3 dy = texture(screen_tex, uv + vec2(0.0,o.y)).rgb - texture(screen_tex, uv - vec2(0.0,o.y)).rgb;
		float edge = smoothstep(0.25, 0.65, length(dx) + length(dy));
		c = mix(c, outline_col, edge * outline_strength * 0.65);
	}
	// ---- grade
	c = (c - 0.5) * contrast + 0.5;
	c = max(c, 0.0);
	c = lift + c * (gain - lift);
	c = pow(max(c, vec3(0.0)), vec3(1.0 / gamma_));
	float lum = dot(c, vec3(0.2126, 0.7152, 0.0722));
	c = mix(vec3(lum), c, saturation);
	// split tone (overlay style)
	if (split_amount > 0.0) {
		vec3 tint = mix(shadow_tint, highlight_tint, smoothstep(0.15, 0.75, lum));
		vec3 ov = mix(2.0 * c * tint, 1.0 - 2.0 * (1.0 - c) * (1.0 - tint), step(0.5, c));
		c = mix(c, ov, split_amount);
	}
	// soft light bands (painted light steps), hue preserved
	if (band_amount > 0.0 && bands > 0.0) {
		float l = dot(c, vec3(0.2126, 0.7152, 0.0722));
		float s = l * bands;
		float lb = (floor(s) + smoothstep(0.5 - band_soft, 0.5 + band_soft, fract(s))) / bands;
		c *= mix(1.0, lb / max(l, 1e-3), band_amount);
	}
	// palette mapping
	if (palette_amount > 0.0) {
		float l = dot(c, vec3(0.2126, 0.7152, 0.0722));
		vec3 pc = ramp(l);
		// keep a little of the original hue so materials stay legible
		vec3 chroma = c - vec3(l);
		pc += chroma * palette_keep_chroma;
		c = mix(c, pc, palette_amount);
	}
	// textures: brush strokes, paper, grain
	vec2 a = uv * vec2(res.x / res.y, 1.0);
	if (stroke_amount > 0.0) {
		vec2 sp = vec2(a.x * 0.9 + a.y * 0.45, a.y * 0.9 - a.x * 0.45);
		float st = vnoise(sp * vec2(60.0, 260.0)) * 0.6 + vnoise(sp * vec2(25.0, 110.0)) * 0.4;
		c *= 1.0 + (st - 0.5) * stroke_amount;
	}
	if (paper_amount > 0.0) {
		float p = vnoise(a * 420.0) * 0.5 + vnoise(a * 90.0) * 0.3 + vnoise(a * 18.0) * 0.2;
		c = mix(c, c * (0.86 + 0.28 * p), paper_amount);
	}
	if (grain_amount > 0.0) {
		c += (hash(uv * res + 0.37) - 0.5) * grain_amount;
	}
	vec2 vc = uv - 0.5;
	c *= 1.0 - vignette * smoothstep(0.25, 0.85, dot(vc * vec2(1.0, 1.25), vc * vec2(1.0, 1.25)) * 2.2);
	c = clamp(c, 0.0, 1.0);
	COLOR = vec4(c, 1.0);
}
