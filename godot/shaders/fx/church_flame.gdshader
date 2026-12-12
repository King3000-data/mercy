shader_type spatial;
// Hand-tuned flame card for candles, the sanctuary lamp and torches (v0.5 church drama pass).
// Y-axis billboard (the camera is side-on), additive, HDR core so the church glow picks it up.
// Shape: tear-drop profile, blue root (wax flames), white-gold core, orange body, red sooty tip,
// two octaves of rising noise for the lick, `lean` for draughts, `gutter` 0..1 for dying out.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform float seed = 0.0;
uniform float energy = 2.4;
uniform float lean = 0.0;        // + leans toward +X (door draughts, gusts)
uniform float gutter = 0.0;      // 0 burning .. 1 out
uniform float torch = 0.0;       // 0 = wax flame, 1 = pitch torch (ragged, no blue root)
uniform float speed = 1.0;
uniform vec3 core_col : source_color = vec3(1.0, 0.96, 0.82);
uniform vec3 body_col : source_color = vec3(1.0, 0.62, 0.20);
uniform vec3 tip_col : source_color = vec3(0.75, 0.16, 0.04);

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) { return 0.6 * vnoise(p) + 0.3 * vnoise(p * 2.13 + 7.1) + 0.1 * vnoise(p * 4.7 + 3.3); }

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		vec4(normalize(cross(vec3(0.0, 1.0, 0.0), INV_VIEW_MATRIX[2].xyz)), 0.0),
		vec4(0.0, 1.0, 0.0, 0.0),
		vec4(normalize(cross(INV_VIEW_MATRIX[0].xyz, vec3(0.0, 1.0, 0.0))), 0.0),
		MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(
		vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
		vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0),
		vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0),
		vec4(0.0, 0.0, 0.0, 1.0));
}

void fragment() {
	float t = TIME * speed + seed * 17.0;
	float y = 1.0 - UV.y;                 // 0 at the wick
	float x = (UV.x - 0.5) * 2.0;
	// height breathes; guttering shrinks it toward the wick
	float h = (1.0 - gutter * 0.82) * (0.9 + 0.07 * sin(t * 11.0) + 0.06 * (vnoise(vec2(t * 3.1, seed)) - 0.5) * 2.0);
	float yy = y / max(h, 0.05);
	// licking: noise displaces sideways more toward the tip
	float lick = (fbm(vec2(yy * 2.6 - t * 2.4, seed * 3.0)) - 0.5) * (0.28 + 0.5 * torch);
	x -= (lean * yy * yy * 0.9 + lick * yy * 1.4);
	float w = 0.62 * pow(clamp(yy, 0.0, 1.0), 0.42) * pow(clamp(1.0 - yy, 0.0, 1.0), 0.85 - 0.35 * torch) * 1.75;
	if (torch > 0.5) {
		w *= 0.7 + 0.6 * fbm(vec2(x * 1.7 + seed, yy * 3.5 - t * 3.6));
	}
	float d = abs(x) / max(w, 0.001);
	float inside = step(0.0, yy) * (1.0 - smoothstep(0.86, 1.0, yy));
	float body = (1.0 - smoothstep(0.62, 1.0, d)) * inside;
	float core = (1.0 - smoothstep(0.0, 0.62, d)) * (1.0 - smoothstep(0.12, 0.72, yy)) * inside;
	float blue = (1.0 - smoothstep(0.0, 0.2, yy)) * body * (1.0 - torch);
	vec3 col = mix(tip_col, body_col, 1.0 - smoothstep(0.35, 0.95, yy));
	col = mix(col, core_col, core);
	col = mix(col, vec3(0.25, 0.42, 1.0), blue * 0.75);
	// a dark gap right above the wick, as in a real wax flame
	float gap = (1.0 - torch) * (1.0 - smoothstep(0.0, 0.07, yy)) * (1.0 - smoothstep(0.0, 0.5, d));
	float a = body * (1.0 - gap * 0.6) * (1.0 - gutter * 0.4);
	ALBEDO = col * energy * a;
	ALPHA = clamp(a, 0.0, 1.0);
}
