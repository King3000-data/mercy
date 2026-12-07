shader_type spatial;
// Round 3: screen-door (ordered-dither) fade instead of alpha blending. The faded occluder stays in
// the opaque pass: no sorting, no blended overdraw of half-screen gate towers (was ~28 ms at the
// Porta Romea), and no ghosted double image of the vista through the stone.
render_mode diffuse_lambert, specular_schlick_ggx;
#define PAINTED_FADE
#include "res://shaders/style/painted_core.gdshaderinc"
