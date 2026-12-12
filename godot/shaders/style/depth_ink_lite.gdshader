shader_type spatial;
render_mode unshaded, blend_mul, depth_draw_never, depth_test_disabled, cull_disabled, fog_disabled;
// TOWN-V06 perf: Low/Medium ink (shader tier 0/1). Depth only, 4 cross taps, multiplicative tint:
// no normal-roughness buffer and no screen-texture copy (the full depth_ink pass cost ~4 ms at
// Medium/u66 on the Iris Xe). Silhouettes come from depth steps; creases (wall corners, eaves)
// from the second derivative of depth across the same taps, faded out with distance.
uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec4 ink : source_color = vec4(0.13,0.07,0.12,1.0); // kept for parameter compatibility
uniform float strength = 0.97;
uniform float width = 1.4;
uniform vec3 line_mul = vec3(0.30,0.23,0.29);
void vertex(){POSITION=vec4(VERTEX.xy,1.0,1.0);}
float linear_depth(vec2 uv,mat4 inv){float d=texture(depth_tex,uv).r;vec4 v=vec4(uv*2.0-1.0,d,1.0);
 float z=dot(vec4(inv[0][2],inv[1][2],inv[2][2],inv[3][2]),v);float w=dot(vec4(inv[0][3],inv[1][3],inv[2][3],inv[3][3]),v);return -z/w;}
void fragment(){
 vec2 px=width/VIEWPORT_SIZE;
 mat4 inv=INV_PROJECTION_MATRIX;
 float d=linear_depth(SCREEN_UV,inv);
 float r=linear_depth(SCREEN_UV+vec2(px.x,0.0),inv);
 float l=linear_depth(SCREEN_UV-vec2(px.x,0.0),inv);
 float u=linear_depth(SCREEN_UV+vec2(0.0,px.y),inv);
 float b=linear_depth(SCREEN_UV-vec2(0.0,px.y),inv);
 float nearest=min(min(min(r,l),min(u,b)),d);
 float inv_d=1.0/max(nearest,1.0);
 // far side of a depth step draws (outside of the silhouette)
 float disc=smoothstep(0.012,0.04,(d-nearest)*inv_d);
 // crease: slope change (second derivative) relative to depth; planar slopes cancel out
 float c2=max(abs(r+l-2.0*d),abs(u+b-2.0*d))/max(d,1.0);
 float crease=smoothstep(0.004,0.012,c2)*0.6*(1.0-smoothstep(25.0,60.0,d));
 float a=clamp(max(disc,crease),0.0,1.0)*strength*(1.0-smoothstep(70.0,220.0,nearest));
 ALBEDO=mix(vec3(1.0),line_mul,a);
}
