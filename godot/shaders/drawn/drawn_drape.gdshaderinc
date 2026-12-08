// Drawn-look cloth weight for skinned cloaks/hoods that have no cloth bones (Elias's cloak is a static skin).
// Applied in vertex() AFTER skinning (Godot 4 skins in a compute pre-pass), in model space (Y up, +Z forward):
//  * heavy wool falls in a few deep vertical pipe folds (displacement + an analytically bent normal, so the
//    cel bands actually draw each fold - a flat sheet gets none),
//  * the hem hangs in toward the legs instead of standing off as a stiff A-shape (weight),
//  * a slow, low sway on the lower half (air, walking),
//  * hood_inflate gives the thrown-back hood its rolled volume.
// Include in BOTH the surface shader and the outline pass so the ink hull follows the same shape.

uniform bool drape_enabled = false;
uniform float drape_shoulder_y = 1.40;
uniform float drape_hem_y = 0.30;
uniform float drape_folds = 7.0;
uniform float drape_fold_amp = 0.035;
uniform float drape_hang = 0.22;
uniform float drape_sway = 0.012;
uniform vec2 drape_axis = vec2(0.0, 0.02);
uniform float hood_inflate = 0.0;
uniform float hood_y = 1.42;
// a held gust (key art / cutscenes): model-space push, strongest at the hem and on the back panel, with a ripple
uniform vec3 drape_wind = vec3(0.0);

void drawn_drape(inout vec3 v, inout vec3 n, float t_sec) {
	if (!drape_enabled) {
		return;
	}
	vec2 r2 = vec2(v.x - drape_axis.x, v.z - drape_axis.y);
	float r = max(length(r2), 0.05);
	float a = atan(r2.x, r2.y);
	float t = clamp((drape_shoulder_y - v.y) / max(drape_shoulder_y - drape_hem_y, 0.1), 0.0, 1.0);
	float grow = pow(t, 0.75);
	// irregular pipe folds: two harmonics, phase drifting with height so they are not ruled lines
	float ph = a * drape_folds + 0.9 * sin(a * 2.0 + 1.3) + v.y * 1.7;
	float f = sin(ph) * 0.75 + 0.25 * sin(ph * 2.1 + 0.6);
	float df = (cos(ph) * 0.75 + 0.25 * 2.1 * cos(ph * 2.1 + 0.6)) * drape_folds;
	float amp = drape_fold_amp * grow;
	vec3 radial = vec3(r2.x / r, 0.0, r2.y / r);
	vec3 around = vec3(radial.z, 0.0, -radial.x);
	v += radial * (amp * f);
	// weight: the lower cloak hangs in toward the body axis
	float hang = drape_hang * t * t;
	v.x -= r2.x * hang;
	v.z -= r2.y * hang * 0.6;
	// sway
	v.x += sin(t_sec * 0.9 + v.y * 2.0) * drape_sway * t * t;
	v.z += sin(t_sec * 0.7 + 1.7) * drape_sway * 0.6 * t * t;
	// gust: the hem lifts and streams downwind, the back panel most; a travelling ripple keeps it cloth, not a sail
	if (dot(drape_wind, drape_wind) > 0.0) {
		float back = 0.45 + 0.55 * smoothstep(0.05, -0.12, v.z - drape_axis.y);
		float lift = pow(t, 1.6) * back;
		float rip = sin(a * 3.0 - t * 7.0 + 0.8) * 0.35 + sin(a * 5.0 + t * 4.0) * 0.15;
		vec3 w = drape_wind * lift * (1.0 + rip);
		w.y += length(drape_wind.xz) * 0.35 * lift;
		v += w;
	}
	// bend the normal across each fold (d displacement / d arc length)
	n = normalize(n - around * (amp * df / r) * dot(n, radial));
	// hood roll volume
	if (hood_inflate > 0.0) {
		float hm = smoothstep(hood_y - 0.22, hood_y - 0.05, v.y) * (1.0 - smoothstep(hood_y + 0.12, hood_y + 0.3, v.y));
		hm *= smoothstep(0.02, -0.08, v.z - drape_axis.y);
		v += n * hood_inflate * hm;
	}
}
