shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, depth_test_disabled, cull_disabled, fog_disabled;
uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D normals : hint_normal_roughness_texture, repeat_disable, filter_nearest;
uniform vec4 ink : source_color = vec4(0.07,0.045,0.10,1.0);
void vertex(){POSITION=vec4(VERTEX.xy,1.0,1.0);}
float linear_depth(vec2 uv,mat4 inv){float d=texture(depth_tex,uv).r;vec4 p=inv*vec4(uv*2.0-1.0,d,1.0);return -p.z/p.w;}
void fragment(){
 vec2 px=1.0/VIEWPORT_SIZE;
 float d=linear_depth(SCREEN_UV,INV_PROJECTION_MATRIX);
 vec3 n=texture(normals,SCREEN_UV).rgb;
 float edge=0.0;
 for(int i=0;i<4;i++){
  vec2 off=i==0?vec2(1,0):i==1?vec2(-1,0):i==2?vec2(0,1):vec2(0,-1);
  vec2 uv=SCREEN_UV+off*px;
  float dd=linear_depth(uv,INV_PROJECTION_MATRIX);
  float discontinuity=smoothstep(0.012,0.045,abs(d-dd)/max(d,1.0));
  float crease=smoothstep(0.32,0.65,length(n-texture(normals,uv).rgb));
  edge=max(edge,max(discontinuity,crease*0.20));
 }
 ALBEDO=ink.rgb;
 ALPHA=edge*0.58*(1.0-smoothstep(45.0,130.0,d));
}
