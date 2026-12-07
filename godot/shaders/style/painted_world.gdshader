shader_type spatial;
render_mode diffuse_lambert, specular_disabled, depth_prepass_alpha;
uniform vec4 pigment : source_color = vec4(0.58,0.43,0.31,1.0);
uniform vec4 shade : source_color = vec4(0.24,0.19,0.34,1.0);
uniform int family = 0; // stone, plaster, wood, coppi, earth, leaves, iron
uniform float fade_alpha = 1.0;
uniform float wetness = 0.0;
uniform float season_blend = 0.0;
uniform float wind = 0.4;
varying vec3 world;
varying vec3 wn;
float hash(vec2 p){vec3 q=fract(vec3(p.xyx)*0.1031);q+=dot(q,q.yzx+33.33);return fract((q.x+q.y)*q.z);}
float noise(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;wn=normalize(MODEL_NORMAL_MATRIX*NORMAL);}
void fragment(){
 vec3 n=abs(wn); vec2 p=n.y>0.65?world.xz:(n.x>n.z?world.zy:world.xy);
 float wash=noise(p*0.65)*0.65+noise(p*vec2(7.0,29.0))*0.35;
 vec3 col=pigment.rgb*(0.88+wash*0.24);
 if(family==0 || family==3){
  vec2 st=p*(family==3?vec2(5.0,3.5):vec2(1.75,3.8));
  st.x+=mod(floor(st.y),2.0)*0.5;
  vec2 id=floor(st), f=fract(st);
  float jitter=(noise(p*18.0)-0.5)*0.025;
  float border=min(min(f.x,1.0-f.x),min(f.y,1.0-f.y))+jitter;
  float mortar=1.0-smoothstep(0.012,0.037,border);
  col*=0.80+hash(id)*0.36;
  col=mix(col,shade.rgb*0.65,mortar*0.75);
  col+=pigment.rgb*smoothstep(0.91,0.96,f.y)*(1.0-mortar)*0.17;
  if(family==3)col*=0.78+0.22*sin(f.x*3.14159);
 } else if(family==1){
  float worn=smoothstep(0.64,0.72,noise(p*0.9)+0.13*noise(p*6.0));
  col=mix(col,shade.rgb*1.3,worn*0.32);
 } else if(family==2){
  float grain=sin(p.y*80.0+noise(p*vec2(6,0.6))*16.0);
  col*=0.92+grain*0.07;
  col*=mix(0.60,1.0,smoothstep(0.0,0.04,abs(fract(p.x*5.0)-0.5)));
 } else if(family==4){col*=0.88+noise(p*4.0)*0.20;}
 else if(family==5){col=mix(col,vec3(0.48,0.34,0.13),season_blend);col*=0.8+noise(p*9.0)*0.35;}
 ALBEDO=col*(1.0-wetness*0.16);
 ROUGHNESS=1.0-wetness*0.3;
 EMISSION=col*vec3(0.14,0.12,0.18);
 ALPHA=fade_alpha;
}
void light(){
 float nd=dot(NORMAL,LIGHT);
 float band=0.20+0.35*smoothstep(-0.10,0.08,nd)+0.45*smoothstep(0.48,0.64,nd);
 DIFFUSE_LIGHT+=mix(shade.rgb,vec3(1.0),band)*LIGHT_COLOR*ATTENUATION/3.14159;
}
