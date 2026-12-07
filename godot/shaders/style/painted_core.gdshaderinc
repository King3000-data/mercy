// MERCY painted-world core (Round 2). Shared by painted_world (opaque) and painted_world_fade.
// Families: 0 masonry (per-building style), 1 plaster over stone, 2 wood, 3 coppi/brick roof,
// 4 meadow/earth, 5 foliage (vertex-colour clumps), 6 iron, 7 street ribbon (UV metres),
// 8 piazza setts, 9 town-wall coursed stone, 10 flat ink-dark silhouette (foreground lip).
uniform vec4 pigment : source_color = vec4(0.58,0.43,0.31,1.0);
uniform vec4 shade : source_color = vec4(0.20,0.20,0.36,1.0);
uniform int family = 0;
uniform float fade_alpha = 1.0;
uniform float wetness = 0.0;
uniform float season_blend = 0.0;
uniform float wind = 0.4;
uniform float rim_strength = 0.0;
varying vec3 world;
varying vec3 wn;
varying float base_y;
varying vec2 node_xz;

float hash(vec2 p){vec3 q=fract(vec3(p.xyx)*0.1031);q+=dot(q,q.yzx+33.33);return fract((q.x+q.y)*q.z);}
vec2 hash2(vec2 p){return vec2(hash(p),hash(p+vec2(17.3,41.9)));}
float noise(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
float fbm(vec2 p){float s=0.0,a=0.5;for(int i=0;i<4;i++){s+=a*noise(p);p=p*2.07+vec2(3.1,7.7);a*=0.5;}return s;}
// Voronoi: x = distance to nearest, y = edge distance, zw = cell id
vec4 voronoi(vec2 p){
 vec2 i=floor(p),f=fract(p);vec2 best=vec2(0);vec2 bid=vec2(0);float d1=8.0,d2=8.0;
 for(int y=-1;y<=1;y++)for(int x=-1;x<=1;x++){
  vec2 g=vec2(float(x),float(y));vec2 o=hash2(i+g)*0.8+0.1;vec2 r=g+o-f;float d=dot(r,r);
  if(d<d1){d2=d1;d1=d;bid=i+g;}else if(d<d2){d2=d;}
 }
 return vec4(sqrt(d1),sqrt(d2)-sqrt(d1),bid);
}
vec3 rubble(vec2 p, vec3 base, out float mortar){
 vec4 v=voronoi(p*vec2(2.2,3.6));
 mortar=1.0-smoothstep(0.03,0.09,v.y+(noise(p*14.0)-0.5)*0.04);
 vec3 c=base*(0.74+hash(v.zw)*0.42);
 c=mix(c,c*vec3(1.08,0.98,0.86),hash(v.zw+3.0));
 c*=0.9+0.18*smoothstep(0.35,0.0,v.x); // stone face catches light at its centre
 return mix(c,vec3(0.36,0.33,0.31)*base.r*1.4,mortar*0.8);
}
vec3 ashlar(vec2 p, vec3 base, float course, out float mortar){
 float row=floor(p.y/course);float len=0.45+hash(vec2(row,7.0))*0.55;
 vec2 st=vec2((p.x+hash(vec2(row,1.0))*3.0)/len,p.y/course);
 vec2 id=floor(st),f=fract(st);
 float jitter=(noise(p*16.0)-0.5)*0.05;
 float border=min(min(f.x*len,(1.0-f.x)*len)/course,min(f.y,1.0-f.y))+jitter;
 mortar=1.0-smoothstep(0.03,0.08,border);
 vec3 c=base*(0.80+hash(id+row)*0.32);
 c*=0.94+0.1*noise(p*5.0+id);
 c+=base*smoothstep(0.80,0.97,f.y)*(1.0-mortar)*0.10; // weathered top arris
 return mix(c,base*0.55,mortar*0.75);
}
vec3 brick(vec2 p, vec3 base, out float mortar){
 vec2 st=p/vec2(0.29,0.075);st.x+=mod(floor(st.y),2.0)*0.5;
 vec2 id=floor(st),f=fract(st);
 float border=min(min(f.x,1.0-f.x)*3.8,min(f.y,1.0-f.y));
 mortar=1.0-smoothstep(0.06,0.16,border);
 vec3 c=base*(0.78+hash(id)*0.36);
 c=mix(c,c*vec3(0.75,0.7,0.72),step(0.88,hash(id+5.0)));
 return mix(c,vec3(0.66,0.60,0.52),mortar*0.85);
}
float brush(vec2 p){ // long directional strokes, like a loaded flat brush
 vec2 q=vec2(p.x*0.86+p.y*0.5,p.y*0.86-p.x*0.5);
 return noise(q*vec2(1.2,9.0))*0.6+noise(q*vec2(3.0,22.0))*0.4;
}

void vertex(){
 world=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
 wn=normalize(MODEL_NORMAL_MATRIX*NORMAL);
 base_y=NODE_POSITION_WORLD.y;
 node_xz=NODE_POSITION_WORLD.xz;
 if(family==5){ // gentle canopy sway
  float s=sin(TIME*1.3+world.x*0.4+world.z*0.3)*0.04*wind*clamp(VERTEX.y,0.0,3.0);
  VERTEX.x+=s;
 }
}

vec3 painted_albedo(vec2 uv, vec4 vcol, out float rough){
 vec3 n=abs(wn);
 vec2 p=n.y>0.7?world.xz:(n.x>n.z?world.zy:world.xy);
 if(n.y<=0.7&&n.x>n.z)p.x=-p.x;
 float hb=world.y-base_y;               // height above the instance origin (~ground for buildings)
 float bh=hash(floor(node_xz*0.37)+vec2(3.7,1.1)); // per-building choice
 float bh2=hash(floor(node_xz*0.53)+vec2(9.2,4.4));
 float wash=fbm(p*0.35);
 vec3 col=pigment.rgb;
 float mortar=0.0;
 rough=1.0;
 if(family==0||family==1){
  // Per-building masonry: coursed ashlar, rubble, brick, or plaster-over-stone.
  int style=family==1?(bh<0.5?3:int(bh2*2.99)):int(bh*4.0);
  vec3 stone=mix(vec3(0.58,0.50,0.39),vec3(0.50,0.46,0.42),bh2);
  if(style==0)col=ashlar(p,stone,0.32+bh2*0.14,mortar);
  else if(style==1)col=rubble(p,stone*0.95,mortar);
  else if(style==2)col=brick(p,mix(vec3(0.60,0.32,0.22),vec3(0.66,0.42,0.28),bh2),mortar);
  else{
   vec3 plaster=bh2<0.33?vec3(0.70,0.60,0.46):(bh2<0.66?vec3(0.70,0.52,0.36):vec3(0.66,0.54,0.46));
   plaster*=0.93+0.10*brush(p*1.4);
   float m2;
   vec3 under=rubble(p,stone,m2);
   float patch=smoothstep(0.60,0.66,fbm(p*0.42+bh*9.0)+0.18*(1.0-smoothstep(0.0,2.5,hb)));
   col=mix(plaster,under,patch);
   col=mix(col,plaster*1.08,(smoothstep(0.56,0.60,fbm(p*0.42+bh*9.0))-patch)*0.6); // plaster lip
  }
  col*=0.92+0.14*wash;
  // vertical rain streaks and damp stains
  float streak=smoothstep(0.55,0.85,noise(vec2(p.x*2.6,p.y*0.12+bh*5.0)))*0.16;
  col*=1.0-streak;
  float damp=1.0-smoothstep(0.35+noise(p*vec2(1.6,0.6))*0.9,1.5,hb);
  col=mix(col,col*vec3(0.62,0.64,0.58),damp*0.55);
  float dirt=1.0-smoothstep(0.0,0.55+noise(p*3.0)*0.35,hb);
  col=mix(col,vec3(0.30,0.24,0.18),dirt*0.6);
 } else if(family==9){
  col=ashlar(p,vec3(0.46,0.40,0.32),0.42,mortar);
  col*=0.78+0.36*wash;
  float streak=smoothstep(0.6,0.9,noise(vec2(p.x*1.8,p.y*0.08)))*0.18;
  col*=1.0-streak;
  col=mix(col,vec3(0.40,0.42,0.30),smoothstep(0.65,0.8,fbm(p*0.5))*0.35*(1.0-smoothstep(0.0,3.0,hb)));
 } else if(family==2){
  float grain=sin(p.y*60.0+noise(p*vec2(6,0.6))*14.0);
  col=pigment.rgb*(0.9+grain*0.06);
  col*=mix(0.62,1.0,smoothstep(0.0,0.05,abs(fract(p.x*4.0)-0.5)));
  col*=0.85+0.25*wash;
 } else if(family==3){
  vec2 st=p*vec2(4.2,3.0);st.x+=mod(floor(st.y),2.0)*0.5;
  vec2 id=floor(st),f=fract(st);
  col=pigment.rgb*(0.78+hash(id)*0.38);
  col*=0.70+0.30*sin(f.x*3.14159);
  col=mix(col,vec3(0.42,0.40,0.30),smoothstep(0.62,0.8,fbm(p*0.8))*0.4); // lichen
  col*=1.0-0.35*(1.0-smoothstep(0.0,0.12,f.y));
 } else if(family==4){
  float g=fbm(p*0.25);
  vec3 grass=mix(vec3(0.36,0.42,0.20),vec3(0.50,0.48,0.26),g);
  vec3 earth=vec3(0.46,0.37,0.26);
  col=mix(grass,earth,smoothstep(0.55,0.7,fbm(p*0.6+4.0)));
  col*=0.88+0.2*brush(p*2.0);
 } else if(family==5){
  col=mix(pigment.rgb,vec3(0.48,0.34,0.13),season_blend);
  col*=vcol.rgb;
  col*=0.86+noise(p*7.0)*0.26;
 } else if(family==6){
  col=pigment.rgb*(0.85+0.2*noise(p*20.0));
  rough=0.55;
 } else if(family==7){
  // street ribbon: uv.x across (0..5.2 m), uv.y along. Cobbled edges, central gutter,
  // packed earth with wheel ruts, worn transitions.
  float x=uv.x; vec2 q=vec2(uv.x,uv.y);
  float ex=min(x,5.2-x);
  float edge_w=0.95+(noise(vec2(uv.y*0.35,1.0))-0.5)*0.7;
  vec4 v=voronoi(q*vec2(3.4,3.4));
  vec3 cob=vec3(0.58,0.52,0.44)*(0.72+hash(v.zw)*0.4);
  cob*=0.85+0.25*smoothstep(0.3,0.0,v.x);
  cob=mix(cob,vec3(0.25,0.21,0.18),1.0-smoothstep(0.04,0.1,v.y));
  float earth_n=fbm(q*vec2(1.0,0.4));
  vec3 earth=mix(vec3(0.52,0.42,0.30),vec3(0.44,0.35,0.25),earth_n);
  earth*=0.9+0.16*noise(q*vec2(9.0,2.0));
  float rut=exp(-pow((abs(x-2.6)-1.05)/0.16,2.0));
  earth=mix(earth,earth*vec3(0.72,0.70,0.68),rut*0.7);
  float peb=step(0.93,hash(floor(q*9.0)))*smoothstep(0.5,0.2,length(fract(q*9.0)-0.5));
  earth=mix(earth,vec3(0.62,0.58,0.50),peb*0.7);
  float cobble_mask=1.0-smoothstep(edge_w-0.15,edge_w+0.15,ex+(noise(q*2.0)-0.5)*0.5);
  col=mix(earth,cob,cobble_mask);
  float gutter=1.0-smoothstep(0.16,0.24,abs(x-2.6));
  vec3 slab=vec3(0.50,0.47,0.42)*(0.8+0.3*hash(vec2(floor(uv.y/0.55),2.0)));
  slab=mix(slab,vec3(0.2,0.19,0.18),1.0-smoothstep(0.0,0.03,fract(uv.y/0.55))); // joints
  slab*=0.72+0.28*smoothstep(0.0,0.14,abs(x-2.6)); // dished channel
  col=mix(col,slab,gutter);
  col=mix(col,col*vec3(0.62,0.66,0.74),(1.0-smoothstep(0.12,0.4,abs(x-2.6)))*0.45); // damp
  col=mix(col,vec3(0.30,0.25,0.19),(1.0-smoothstep(0.0,0.35,ex))*0.6); // dirt banked at walls
  rough=mix(1.0,0.6,gutter);
 } else if(family==8){
  vec4 v=voronoi(world.xz*vec2(3.0,3.0));
  col=vec3(0.60,0.54,0.45)*(0.74+hash(v.zw)*0.36);
  col*=0.86+0.22*smoothstep(0.3,0.0,v.x);
  col=mix(col,vec3(0.24,0.21,0.18),1.0-smoothstep(0.04,0.1,v.y));
  col*=0.9+0.18*fbm(world.xz*0.3);
 } else if(family==10){
  col=pigment.rgb*(0.85+0.3*fbm(p*1.5));
 } else if(family==11){ // foreground kerb: dark weathered stones with moss in the joints
  col=rubble(p*1.3,pigment.rgb,mortar);
  col=mix(col,vec3(0.16,0.20,0.10),mortar*0.6+smoothstep(0.6,0.8,fbm(p*0.9))*0.3);
 } else if(family==12){ // foreground bank: dark earth and grass in shade
  col=mix(pigment.rgb,pigment.rgb*vec3(0.8,1.1,0.7),fbm(p*0.8));
  col*=0.8+0.4*brush(p*2.5);
 }
 return col*(1.0-wetness*0.16);
}

void fragment(){
 float r;
 vec3 col=painted_albedo(UV,COLOR,r);
 ALBEDO=col;
 ROUGHNESS=r-wetness*0.3;
 SPECULAR=0.2;
 if(family==10){EMISSION=vec3(0.0);}
 if(rim_strength>0.0){
  float rim=pow(1.0-max(dot(NORMAL,VIEW),0.0),2.5);
  EMISSION=vec3(1.0,0.66,0.34)*smoothstep(0.35,0.6,rim)*rim_strength*0.3;
 }
#ifdef PAINTED_FADE
 ALPHA=fade_alpha;
#endif
}

void light(){
 float nd=dot(NORMAL,LIGHT);
 if(family==5)nd=nd*0.6+0.4; // foliage wraps light
 float att=smoothstep(0.35,0.65,ATTENUATION);
 // three readable bands: core shadow / half tone / lit
 float band=0.42*smoothstep(-0.04,0.06,nd)*att+0.58*smoothstep(0.34,0.46,nd)*att;
 vec3 tint=mix(shade.rgb*1.6,vec3(1.0),band);
 DIFFUSE_LIGHT+=tint*band*LIGHT_COLOR/3.14159;
}
