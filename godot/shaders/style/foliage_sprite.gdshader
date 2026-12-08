// v0.4 painted foliage sprite (AI-generated painting, edited): a Y-axis billboard quad that always
// faces the camera (works for MultiMesh instances with any yaw). Painting carries its own cel
// light; a small dusk key tint and per-instance mirror/sway keep repeats from reading as copies.
// Mesh: quad with VERTEX.x in -0.5..0.5 * width, VERTEX.y 0..height (metres), UV 0..1.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform vec3 key_tint = vec3(0.90, 0.84, 0.86);
uniform float sway = 0.035;      // top sway (fraction of height)
uniform float sink = 0.18;       // m pushed below ground so roots meet uneven terrain
global uniform vec4 mercy_shadow_tint;
varying float flip;
varying float shade;

void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	float sx = length(MODEL_MATRIX[0].xyz);
	float sy = length(MODEL_MATRIX[1].xyz);
	vec3 cam_r = INV_VIEW_MATRIX[0].xyz;
	vec3 right = normalize(vec3(cam_r.x, 0.0, cam_r.z) + vec3(1e-4, 0.0, 0.0));
	float h = fract(sin(dot(o.xz, vec2(12.9898, 78.233))) * 43758.5453);
	flip = h < 0.5 ? 1.0 : 0.0;
	shade = 0.92 + 0.16 * fract(h * 7.31);
	float t = clamp(VERTEX.y / 8.0, 0.0, 1.0);
	float s = sin(TIME * 0.9 + h * 40.0) * sway * t * t * sy * 3.0;
	vec3 w = o + right * (VERTEX.x * sx + s) + vec3(0.0, VERTEX.y * sy - sink, 0.0);
	vec3 to_cam = normalize(INV_VIEW_MATRIX[3].xyz - w);
	NORMAL = (VIEW_MATRIX * vec4(to_cam, 0.0)).xyz;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w, 1.0);
}

void fragment() {
	vec2 uv = UV;
	if (flip > 0.5) uv.x = 1.0 - uv.x;
	vec4 c = texture(tex, uv);
	if (c.a < 0.5) discard;
	ALBEDO = c.rgb * key_tint * shade;
	ALPHA = 1.0;
}
