shader_type spatial;
// MERCY character state shader (cloth / leather / metal / cape). Drop-in replacement for the imported
// StandardMaterial3D: elias_look.gd copies albedo / normal / roughness textures in and drives the state.
// dirt  : dust and grime gathering toward the hem (object height) and in the cloth's darker values
// blood : dried, brown-red, unwashed spatter on the front, low and on the sleeves; never bright red
// wear  : threadbare/scuffed patches (desaturate + lighten + rougher) and, past 0.6, small torn holes
render_mode cull_disabled, depth_draw_opaque;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D rough_tex : hint_default_white, filter_linear_mipmap;
uniform bool has_normal = false;
uniform bool has_rough = false;
uniform float roughness = 0.85;
uniform float metallic = 0.0;
uniform vec4 dye : source_color = vec4(1.0);
uniform float alpha_scissor = 0.0; // > 0 for hair-like cards
uniform float dirt : hint_range(0.0, 1.0) = 0.0;
uniform float blood : hint_range(0.0, 1.0) = 0.0;
uniform float wear : hint_range(0.0, 1.0) = 0.0;
uniform float tear_enabled = 1.0; // 0 on metal / leather straps
uniform float rim_strength = 0.7;
uniform float char_height = 1.72;  // metres, for hem-relative dirt
uniform vec3 dirt_color : source_color = vec3(0.20, 0.17, 0.13);
uniform vec3 blood_color : source_color = vec3(0.23, 0.06, 0.045);
uniform float mail_rings = 0.0;   // v0.2c: 1 = riveted mail, painted interlocking rings (AA-faded)
uniform float ring_pitch = 0.022; // metres per ring row

varying vec3 obj_pos;
varying vec3 obj_n;

float hash(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.1, 0.2, 0.3));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}
float vnoise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float fbm(vec3 p) {
	float a = 0.5, s = 0.0;
	for (int k = 0; k < 4; k++) { s += a * vnoise(p); p *= 2.03; a *= 0.5; }
	return s;
}

void vertex() {
	obj_n = NORMAL;
	obj_pos = VERTEX; // skinned, object space: Y up, +Z forward (Godot)
}

void fragment() {
	vec4 base = texture(albedo_tex, UV);
	vec3 col = base.rgb;
	float r = has_rough ? texture(rough_tex, UV).r : roughness;
	float h = clamp(obj_pos.y / char_height, 0.0, 1.0);
	float lum = dot(col, vec3(0.3, 0.59, 0.11));

	// wear: scuffed, sun-faded patches
	float wn = fbm(obj_pos * 7.0);
	float wmask = smoothstep(1.0 - wear * 0.9, 1.05 - wear * 0.9, wn) * step(0.001, wear);
	col = mix(col, mix(vec3(lum), col, 0.55) * 1.18, wmask * 0.7);
	r = mix(r, min(1.0, r + 0.12), wmask);

	// dirt: from the hem up, heavier in folds (dark values)
	float dn = fbm(obj_pos * 11.0 + 3.1);
	float dmask = clamp((0.15 + dirt * 0.65 - h) / 0.35, 0.0, 1.0) * dirt;
	dmask += dirt * 0.35 * smoothstep(0.45, 0.2, lum) * dn;
	dmask = clamp(dmask * (0.55 + dn), 0.0, 1.0);
	col = mix(col, dirt_color * (0.7 + 0.5 * dn), dmask * 0.85);
	r = mix(r, 0.95, dmask * 0.5);

	// blood: dried spatter, front-facing, chest-to-thigh and forearms
	float front = smoothstep(-0.05, 0.12, obj_pos.z);
	float band = smoothstep(0.25, 0.4, h) * smoothstep(0.78, 0.62, h);
	float bn = fbm(obj_pos * 18.0 + 7.7);
	float bmask = smoothstep(1.0 - blood * 0.55, 1.02 - blood * 0.55, bn) * front * band * blood;
	bmask = max(bmask, smoothstep(0.82 - blood * 0.12, 0.86 - blood * 0.12, fbm(obj_pos * 40.0)) * blood * band * 0.9);
	col = mix(col, blood_color * (0.8 + 0.4 * bn), clamp(bmask, 0.0, 1.0) * 0.92);
	r = mix(r, 0.55, clamp(bmask, 0.0, 1.0) * 0.6);

	// tears: small ragged holes near the hem once wear is high
	float tear = tear_enabled * smoothstep(0.6, 1.0, wear);
	float tn = fbm(obj_pos * 14.0 + 11.0);
	if (tear > 0.0 && h < 0.45 && tn > 1.0 - tear * 0.22 * (1.0 - h / 0.45)) {
		discard;
	}
	if (alpha_scissor > 0.0 && base.a < alpha_scissor) {
		discard;
	}
	col *= dye.rgb;
	if (mail_rings > 0.0) {
		// side-projected ring lattice: rows offset by half a ring, each ring a lit upper arc and a
		// dark lower arc + dark hole, so it reads as interlinked metal not a grid. Fades by pixel size.
		vec2 mp = abs(obj_n.x) > abs(obj_n.z) ? obj_pos.zy : obj_pos.xy;
		vec2 g = mp / ring_pitch;
		g.x += 0.5 * mod(floor(g.y), 2.0);
		vec2 f = fract(g) - 0.5;
		float d = length(f * vec2(1.0, 1.25));
		float aa = clamp(fwidth(g.x) * 1.5, 0.0, 1.0);
		float ring = smoothstep(0.42, 0.34, d) * smoothstep(0.16, 0.24, d);
		float lit = ring * smoothstep(-0.2, 0.25, f.y);
		float hole = smoothstep(0.2, 0.12, d) + smoothstep(0.4, 0.5, d) * 0.6;
		float k = mail_rings * (1.0 - smoothstep(0.35, 0.8, aa));
		col = mix(col, col * (0.55 + 0.75 * lit) * (1.0 - 0.45 * hole), k);
		col = mix(col, col * 0.85, mail_rings * smoothstep(0.35, 0.8, aa) * 0.3);
	}
	ALBEDO = col;
	// Round 2: crisp warm rim (Belmont-style cut-out against the dusk), small fill emission.
	float rim = pow(1.0 - max(dot(NORMAL, VIEW), 0.0), 2.2);
	EMISSION = col * vec3(0.05, 0.05, 0.08) + vec3(1.0, 0.62, 0.30) * smoothstep(0.30, 0.52, rim) * rim_strength * 0.42;
	ROUGHNESS = r;
	METALLIC = metallic;
	if (has_normal) {
		NORMAL_MAP = texture(normal_tex, UV).rgb;
	}
}
void light(){
 float n=dot(NORMAL,LIGHT);
 float att=smoothstep(0.35,0.65,ATTENUATION);
 // three visible bands: cool core shadow / half tone / warm lit
 float lit=0.40*smoothstep(-0.03,0.05,n)*att+0.60*smoothstep(0.36,0.44,n)*att;
 vec3 tint=mix(vec3(0.42,0.44,0.78),vec3(1.0),smoothstep(0.0,0.5,lit));
 DIFFUSE_LIGHT+=LIGHT_COLOR*tint*(0.10+lit)/3.14159;
}
