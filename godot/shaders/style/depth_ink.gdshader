shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, depth_test_disabled, cull_disabled, fog_disabled;
// Round 2 ink: visible, thin, coloured contour. The line takes the darkened, cooled hue of the
// surface it sits on (never pure black), stronger on silhouettes than on creases.
uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D normals : hint_normal_roughness_texture, repeat_disable, filter_nearest;
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform vec4 ink : source_color = vec4(0.13,0.07,0.12,1.0);
uniform float strength = 0.97; // demo-gaps: per-level line opacity (town 0.62)
uniform float width = 1.4; // v0.5: was 1.6 (slightly lighter world line)
// TOWN-V06 perf (5.1 ms on the Iris Xe at High/u66): 4 cross taps below shader tier 2, 8 on tier 2+
global uniform int mercy_shader_tier;
void vertex(){POSITION=vec4(VERTEX.xy,1.0,1.0);}
float linear_depth(vec2 uv,mat4 inv){float d=texture(depth_tex,uv).r;vec4 p=inv*vec4(uv*2.0-1.0,d,1.0);return -p.z/p.w;}
void fragment(){
 vec2 px=width/VIEWPORT_SIZE;
 float d=linear_depth(SCREEN_UV,INV_PROJECTION_MATRIX);
 vec3 n=texture(normals,SCREEN_UV).rgb;
 float edge=0.0;float nearest=d;
 int taps=mercy_shader_tier>=2?8:4;
 for(int i=0;i<taps;i++){
  vec2 off=i==0?vec2(1,0):i==1?vec2(-1,0):i==2?vec2(0,1):i==3?vec2(0,-1):i==4?vec2(0.7,0.7):i==5?vec2(-0.7,0.7):i==6?vec2(0.7,-0.7):vec2(-0.7,-0.7);
  vec2 uv=SCREEN_UV+off*px;
  float dd=linear_depth(uv,INV_PROJECTION_MATRIX);
  nearest=min(nearest,dd);
  // only the far side of a depth step draws: keeps the line on the outside of the silhouette
  float discontinuity=smoothstep(0.012,0.04,(d-dd)/max(dd,1.0));
  float crease=smoothstep(0.30,0.60,length(n-texture(normals,uv).rgb));
  edge=max(edge,max(discontinuity,crease*0.6*(1.0-smoothstep(25.0,60.0,d))));
 }
 vec3 under=texture(screen,SCREEN_UV).rgb;
 vec3 line=mix(ink.rgb*1.25,under*vec3(0.40,0.33,0.40),0.62); // v0.5: softer, less black
 ALBEDO=line;
 ALPHA=clamp(edge,0.0,1.0)*strength*(1.0-smoothstep(70.0,220.0,nearest));
}
