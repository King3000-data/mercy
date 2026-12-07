shader_type spatial;
// MERCY skin state shader. Vertex colour COLOR_0 (exported from Blender, attribute "state") is a mask:
//   R = ash cross on the forehead (Ash Wednesday / penitent)    -> uniform ash
//   G = old scars (left brow, right cheek, back of right hand)   -> uniform scars (kept once earned)
//   B = under-eye hollows                                        -> uniform eye_shadow (fatigue / dark path)
//   A = beard-shadow area (jaw, upper lip, chin)                  -> uniform stubble_shadow
// plus dirt / blood (dried, unwashed on hands and face) like mercy_cloth_state.
render_mode depth_draw_opaque;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic;
uniform bool has_normal = false;
uniform float roughness = 0.5;
uniform float ash : hint_range(0.0, 1.0) = 0.0;
uniform float scars : hint_range(0.0, 1.0) = 0.0;
uniform float eye_shadow : hint_range(0.0, 1.0) = 0.0;
uniform float stubble_shadow : hint_range(0.0, 1.0) = 0.0;
uniform float dirt : hint_range(0.0, 1.0) = 0.0;
uniform float blood : hint_range(0.0, 1.0) = 0.0;
uniform float pallor : hint_range(0.0, 1.0) = 0.0; // sickly / sleepless desaturation
uniform float rim_strength = 0.7;
uniform float char_height = 1.72;

varying vec4 mask;
varying vec3 obj_pos;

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

void vertex() {
	mask = COLOR;
	obj_pos = VERTEX;
}

void fragment() {
	vec3 col = texture(albedo_tex, UV).rgb;
	float r = roughness;
	float lum = dot(col, vec3(0.3, 0.59, 0.11));
	col = mix(col, vec3(lum) * vec3(1.0, 0.97, 0.95), pallor * 0.45);
	float n = vnoise(obj_pos * 260.0);
	// under-eye hollows: darker, cooler
	col *= mix(vec3(1.0), vec3(0.62, 0.55, 0.6), mask.b * eye_shadow);
	// beard shadow: grey-blue stipple
	float st = mask.a * stubble_shadow * smoothstep(0.35, 0.75, n);
	col = mix(col, col * vec3(0.55, 0.55, 0.6), st);
	// scars: pale, slightly shiny lines
	float sc = mask.g * scars;
	col = mix(col, col * vec3(1.18, 1.05, 1.02) + vec3(0.03, 0.0, 0.0), sc);
	r = mix(r, 0.3, sc);
	// dirt: hands/feet more than face
	float h = clamp(obj_pos.y / char_height, 0.0, 1.0);
	float dn = vnoise(obj_pos * 30.0);
	col = mix(col, vec3(0.2, 0.17, 0.13), dirt * dn * (0.25 + 0.5 * (1.0 - h)));
	// blood: dried, on hands (low) and a few flecks on the face
	float bn = vnoise(obj_pos * 45.0 + 3.0);
	float bm = blood * smoothstep(0.78 - blood * 0.2, 0.8 - blood * 0.2, bn) * (h < 0.62 ? 1.0 : 0.35);
	col = mix(col, vec3(0.23, 0.06, 0.045), bm * 0.9);
	// ash cross: grey, smudged, matt
	float a = mask.r * ash * (0.75 + 0.25 * n);
	col = mix(col, vec3(0.32, 0.31, 0.3), a);
	r = mix(r, 0.95, a);
	ALBEDO = col;
	// Round 2: crisp warm rim (Belmont-style cut-out against the dusk), small fill emission.
	float rim = pow(1.0 - max(dot(NORMAL, VIEW), 0.0), 2.2);
	EMISSION = col * vec3(0.05, 0.05, 0.08) + vec3(1.0, 0.62, 0.30) * smoothstep(0.30, 0.52, rim) * rim_strength * 0.42;
	ROUGHNESS = r;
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
