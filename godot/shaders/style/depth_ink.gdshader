shader_type spatial;
render_mode unshaded, blend_mul, depth_draw_never, depth_test_disabled, cull_disabled, fog_disabled;
// Round 2 ink: visible, thin, coloured contour. The line takes the darkened, cooled hue of the
// surface it sits on (never pure black), stronger on silhouettes than on creases.
uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D normals : hint_normal_roughness_texture, repeat_disable, filter_nearest;
uniform vec4 ink : source_color = vec4(0.13,0.07,0.12,1.0);
uniform float strength = 0.97; // demo-gaps: per-level line opacity (town 0.62)
uniform float width = 1.4; // v0.5: was 1.6 (slightly lighter world line)
// TOWN-V06 perf (ink post ~4 ms at Medium/u66 on the Iris Xe): the line is a multiplicative tint
// (blend_mul) instead of a mix with hint_screen_texture, so the pass no longer forces a screen copy.
// This full version (shader tier 2: High/Ultra) reads normals for creases with 8 taps; tiers 0/1
// swap to depth_ink_lite.gdshader (depth only, no normal-roughness buffer), see ink_quad.gd.
// line_mul matches the old mix(ink*1.25, under*vec3(0.40,0.33,0.40), 0.62) at full alpha
uniform vec3 line_mul = vec3(0.30,0.23,0.29);
void vertex(){POSITION=vec4(VERTEX.xy,1.0,1.0);}
float linear_depth(vec2 uv,mat4 inv){float d=texture(depth_tex,uv).r;vec4 v=vec4(uv*2.0-1.0,d,1.0);
 float z=dot(vec4(inv[0][2],inv[1][2],inv[2][2],inv[3][2]),v);float w=dot(vec4(inv[0][3],inv[1][3],inv[2][3],inv[3][3]),v);return -z/w;}
void fragment(){
 vec2 px=width/VIEWPORT_SIZE;
 float d=linear_depth(SCREEN_UV,INV_PROJECTION_MATRIX);
 vec3 n=texture(normals,SCREEN_UV).rgb;
 float edge=0.0;float nearest=d;
 for(int i=0;i<8;i++){
  vec2 off=i==0?vec2(1,0):i==1?vec2(-1,0):i==2?vec2(0,1):i==3?vec2(0,-1):i==4?vec2(0.7,0.7):i==5?vec2(-0.7,0.7):i==6?vec2(0.7,-0.7):vec2(-0.7,-0.7);
  vec2 uv=SCREEN_UV+off*px;
  float dd=linear_depth(uv,INV_PROJECTION_MATRIX);
  nearest=min(nearest,dd);
  // only the far side of a depth step draws: keeps the line on the outside of the silhouette
  float discontinuity=smoothstep(0.012,0.04,(d-dd)/max(dd,1.0));
  float crease=smoothstep(0.30,0.60,length(n-texture(normals,uv).rgb));
  edge=max(edge,max(discontinuity,crease*0.6*(1.0-smoothstep(25.0,60.0,d))));
 }
 float a=clamp(edge,0.0,1.0)*strength*(1.0-smoothstep(70.0,220.0,nearest));
 ALBEDO=mix(vec3(1.0),line_mul,a);
}
