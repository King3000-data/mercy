// Town raid sky (demo-gaps 2026-12-11). Jared: "the clouds that move need to be better animated; it
// is hard to tell what is moving." One layer of DISTINCT cloud masses on a cylindrical curtain in front
// of the painted sky card; painted_backdrop.gd stacks three (far / mid / near) that all travel the same
// way on the tramontana at different angular speeds (parallax), so the motion reads at a glance.
//   - masses: a low-frequency field cut into separate rafts with clear sky between them, detailed by
//     a domain-warped fbm that slowly boils (shape change) while the raft drifts
//   - lighting: pseudo-normal from the vertical density gradient; tops catch cool moonlight, bellies are
//     lit orange by the burning town below (stronger near the horizon); thin edges get a moon rim
// Cheap: unshaded alpha, value noise, empty sky discarded early.
// UV.x = arc metres (angle * radius), UV.y = 0 (bottom) .. 1 (top) of the curtain.
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled, depth_draw_never, blend_mix;

uniform float radius = 6000.0;
uniform float speed_dps = 0.6;          // degrees of sky per second (same sign on every layer)
uniform float mass_deg = 26.0;          // typical width of one cloud mass, degrees
uniform float gap = 0.52;               // 0..1, higher = more open sky between masses
uniform float boil = 0.035;             // how fast the shapes change
uniform float opacity = 0.9;
uniform float y_lo = 0.10;              // vertical band the masses live in (curtain UV)
uniform float y_hi = 0.85;
uniform vec3 moon_col : source_color = vec3(0.62, 0.64, 0.82);
uniform vec3 shadow_col : source_color = vec3(0.13, 0.11, 0.21);
uniform vec3 fire_col : source_color = vec3(0.95, 0.46, 0.22);
uniform float fire_glow = 0.85;
uniform float seed = 0.0;
uniform float time_override = -1.0;     // >= 0 freezes time (frame-sequence checks)

float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 s = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), s.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), s.x), s.y);
}
float fbm(vec2 p, int oct) {
	float a = 0.5, r = 0.0;
	for (int i = 0; i < oct; i++) { r += a * vnoise(p); p = p * 2.07 + vec2(1.7, 9.2); a *= 0.5; }
	return r;
}

float dens(vec2 d, float t) {
	float y = d.y;
	float m = vnoise(vec2(d.x / mass_deg + seed, seed * 3.1)) * 0.65 + vnoise(vec2(d.x / (mass_deg * 0.45) + seed * 2.0, 7.0)) * 0.35;
	float centre = mix(y_lo, y_hi, 0.42 + 0.25 * vnoise(vec2(d.x / (mass_deg * 1.7), 3.3 + seed)));
	float half_h = (y_hi - y_lo) * (0.32 + 0.45 * smoothstep(gap - 0.15, 0.9, m));
	float vy = (y - centre) / half_h;
	float shape = 1.0 - (vy > 0.0 ? vy * vy : vy * vy * 2.2);   // domed top, flatter base
	vec2 p = vec2(d.x / (mass_deg * 0.33), y * 4.0);
	vec2 w = vec2(fbm(p * 0.8 + vec2(0.0, t * boil), 3), fbm(p * 0.8 + vec2(5.2, -t * boil * 0.8), 3));
	float detail = fbm(p * 1.3 + w * 1.4 + vec2(t * boil * 0.6, 0.0), 4);
	float field = shape * 0.9 + (m - gap) * 1.4 + (detail - 0.5) * 0.7 + 0.12;
	// never touch the curtain's top/bottom edge (that read as hard rectangular ribbon ends)
	field -= (1.0 - smoothstep(0.0, 0.16, y)) * 1.2 + smoothstep(0.80, 1.0, y) * 1.2;
	return smoothstep(0.0, 0.22, field);
}

void fragment() {
	float t = time_override >= 0.0 ? time_override : TIME;
	float raw = degrees(UV.x / radius);   // 115 .. 475: the ring closes at 115 / 475
	float deg = raw - t * speed_dps;
	vec2 d = vec2(deg, UV.y);
	// fade to open sky over 20 deg either side of the ring's closing bearing (no seam)
	float a = dens(d, t) * smoothstep(115.0, 135.0, raw) * smoothstep(475.0, 455.0, raw);
	if (a < 0.004) { discard; }
	float e = 0.025;
	float top = clamp((a - dens(d + vec2(0.0, e), t)) * 4.0, 0.0, 1.0);
	float belly = clamp((a - dens(d - vec2(0.0, e), t)) * 4.0, 0.0, 1.0);
	float low = 1.0 - smoothstep(0.0, 0.7, UV.y);
	vec3 col = shadow_col;
	col = mix(col, moon_col, top * 0.75);
	col += fire_col * belly * fire_glow * (0.35 + 0.9 * low);
	col += fire_col * fire_glow * low * 0.18;
	float rim = (1.0 - smoothstep(0.15, 0.6, a)) * (0.5 + 0.5 * top);
	col = mix(col, moon_col * 0.95, rim * 0.22);
	ALBEDO = col;
	ALPHA = clamp(a * opacity, 0.0, 0.96);
}
