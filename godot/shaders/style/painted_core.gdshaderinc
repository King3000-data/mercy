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
uniform float sway = 0.0;     // Round 3: tree trunks lean with gusts (matches foliage_card)
uniform float flutter = 0.0;  // Round 3: cloth flaps (laundry, banners, awnings)
#include "res://shaders/style/wind.gdshaderinc"
uniform float rim_strength = 0.0;
// ---- Drawn world (docs/drawn-style-bible.md): hand-painted tileable texture + 3 hard bands + rim.
// Active only when the global mercy_drawn_world is on AND the material carries a painted texture.
global uniform float mercy_drawn_world;
global uniform vec4 mercy_shadow_tint;
global uniform vec4 mercy_rim_color;
global uniform float mercy_rim_strength;
uniform sampler2D drawn_paint : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform float drawn_on = 0.0;
uniform float drawn_tile = 3.0;      // metres per texture repeat
uniform float drawn_base_dirt = 1.0; // dirt/damp band at the foot of walls
// v0.3: 1 = the painting covers the unit part once (door leaves, shutters: each board has its own
// ledges, hinges and nails in the right place) instead of tiling in world space
uniform float drawn_local = 0.0;
varying vec3 lpos;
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
 vec4 v=voronoi(p*vec2(4.4,6.4));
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
vec3 coursed(vec2 p, vec3 base, out float mortar){
 // Monteriggioni coursed stone: built in lifts (~1.9 m) whose course heights differ,
 // blocks of varied length, recessed weathered mortar, chipped arrises, no repeat.
 float lift=floor(p.y/1.9);
 float n=3.0+floor(hash(vec2(lift,2.0))*3.0);
 float course=1.9/n;
 float row=floor(p.y/course);
 float len=0.42+hash(vec2(row+lift*13.0,7.0))*0.78;
 // v0.2c: per-course smooth warp + lift-seeded offsets so no two bays share a block pattern
 float laid_x=p.x+0.18*sin(p.x*0.83+row*1.9)+0.09*sin(p.x*2.1-row*0.7);
 vec2 st=vec2((laid_x+hash(vec2(row,lift+1.0))*7.0)/len,p.y/course);
 float wob=(noise(vec2(st.x*0.7,row))-0.5)*0.5;       // irregular head joints
 st.x+=wob*step(0.5,hash(vec2(row,3.0)));
 vec2 id=vec2(floor(st.x),row);
 vec2 f=vec2(fract(st.x),fract(st.y));
 float hb2=0.62+0.38*hash(id+5.0);                            // block height inside its course
 float top=hb2;                                               // above it: pinning stones / mortar
 float chip=(noise(p*11.0)-0.5)*0.09+(noise(p*31.0)-0.5)*0.04;
 vec2 q=vec2((min(f.x,1.0-f.x))*len,(min(f.y,top-f.y))*course); // metres to the block edge
 // some head joints are absent, so block lengths run from ~0.35 m to over 1.5 m
 float mL=step(hash(vec2(id.x,row)+17.0),0.33),mR=step(hash(vec2(id.x+1.0,row)+17.0),0.33);
 top=mix(top,1.0,max(mL,mR));
 q=vec2(min(mix(f.x,9.0,mL),mix(1.0-f.x,9.0,mR))*len,(min(f.y,top-f.y))*course);
 id.x-=mL;   // a merged block takes one colour
 float rr=0.05;                                               // rounded, hand-dressed corners
 float border=(q.x<rr&&q.y<rr)?rr-length(vec2(rr)-q):min(q.x,q.y);
 border+=chip*0.1;
 float inblock=step(f.y,top);
 mortar=max(1.0-smoothstep(0.006,0.022,border),1.0-inblock);
 vec3 c=base*(0.80+hash(id)*0.3);
 c=mix(c,c*vec3(1.10,0.96,0.80),smoothstep(0.4,1.0,hash(id+3.0)));  // ochre limestone
 c=mix(c,vec3(dot(c,vec3(0.33)))*vec3(0.98,0.98,1.0),step(0.8,hash(id+11.0))*0.4); // grey travertine
 c*=0.82+0.3*fbm(p*0.6+id*0.05);                               // painted tonal blotches across blocks
 c*=0.90+0.14*noise(p*4.0+id)+0.08*noise(p*17.0);
 c*=1.0-0.25*smoothstep(0.4,0.9,noise(p*26.0+id))*0.5;          // pitting
 c*=1.0-0.2*smoothstep(0.3,0.0,f.y/top);                       // shadowed lower bed
 c+=base*0.07*smoothstep(0.8,1.0,f.y/top)*(1.0-mortar);
 // pinning stones / spalls in the gap above short blocks, and lime mortar
 float spall=step(0.55,noise(p*vec2(9.0,14.0)));
 vec3 m=mix(base*vec3(0.70,0.68,0.64),base*vec3(0.86,0.80,0.72),spall*(1.0-inblock));
 return mix(c,m,mortar*0.72);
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
 lpos=VERTEX;
 wn=normalize(MODEL_NORMAL_MATRIX*NORMAL);
 base_y=NODE_POSITION_WORLD.y;
 node_xz=NODE_POSITION_WORLD.xz;
 if(family==5){ // gentle canopy sway
  float s=(sin(TIME*1.3+world.x*0.4+world.z*0.3)*0.04+0.05*mercy_gust(world,TIME))*wind*clamp(VERTEX.y,0.0,3.0);
  VERTEX.x+=s;
 }
 if(sway>0.0){
  vec3 o=(MODEL_MATRIX*vec4(0.0,0.0,0.0,1.0)).xyz;
  float h=clamp((world.y-o.y)/length(MODEL_MATRIX[1].xyz)*0.22,0.0,2.0);
  vec3 off=mercy_wind_dir3()*0.05*mercy_gust(o,TIME)*sway*2.5*pow(h,1.5)*length(MODEL_MATRIX[1].xyz);
  VERTEX+=inverse(mat3(MODEL_MATRIX))*off;
  world+=off;
 }
 if(flutter>0.0){
  // hanging cloth: top edge pinned (local y=+0.5), free edge snaps in the gust, ripples travel
  float free=clamp(0.5-VERTEX.y,0.0,1.0);
  float g=mercy_gust(world,TIME);
  float w=sin(TIME*(5.0+g*4.0)+world.x*1.7+world.z*1.3+VERTEX.x*3.0)*0.10+sin(TIME*11.0+VERTEX.x*7.0)*0.03;
  vec3 off=(mercy_wind_dir3()*(0.10+0.25*g)+vec3(0.0,0.0,0.0))*free*flutter+normalize(MODEL_MATRIX[2].xyz)*w*free*flutter*(0.6+g);
  VERTEX+=inverse(mat3(MODEL_MATRIX))*off;
  world+=off;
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
  vec3 stone=mix(vec3(0.49,0.43,0.34),vec3(0.44,0.41,0.37),bh2);
  if(style==0)col=coursed(p,stone,mortar);
  else if(style==1)col=rubble(p,stone*0.95,mortar);
  else if(style==2)col=coursed(p,stone*0.97,mortar);   // Round 3: stone town, no brick facades
  else{
   vec3 plaster=bh2<0.33?vec3(0.54,0.46,0.35):(bh2<0.66?vec3(0.56,0.42,0.30):vec3(0.52,0.43,0.36)); // warmer, lower mids
   plaster*=0.86+0.10*brush(p*1.4);   // Round 3: lit plaster peaks below ~235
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
  // town wall and towers: coursed stone, macro weathering so no two bays repeat,
  // a darker damp base, a string course, lichen and soot streaks
  vec3 stone=mix(vec3(0.38,0.35,0.31),vec3(0.36,0.35,0.335),smoothstep(0.3,0.7,fbm(p*0.07+3.0)));
  // Round 3c: hand-laid courses wander, bigger rough blocks, patches of rubble infill (no brick read)
  vec2 pw=p*vec2(0.62,0.72)+vec2(0.0,(noise(p*vec2(0.22,0.4))-0.5)*0.45);
  col=coursed(pw,stone,mortar);
  float m2=0.0;
  vec3 rb=rubble(p*1.15,stone,m2);
  float rz=smoothstep(0.42,0.52,fbm(p*vec2(0.12,0.2)+4.0));
  col=mix(col,rb,rz);
  mortar=mix(mortar,m2,rz);
  // strong stone-to-stone value scatter on irregular cells (travertine / limestone / grey repairs)
  vec4 vc=voronoi(pw*vec2(1.1,1.9));
  col*=(0.72+0.5*hash(vc.zw))*(1.0-mortar)+mortar;
  col=mix(col,col*vec3(0.92,0.95,1.02),step(0.7,hash(vc.zw+9.0))*0.6*(1.0-mortar));
  // damp tide-mark / darker base and broad lime-wash ghosts (no regular overlay grids)
  col*=0.80+0.32*wash;
  col=mix(col,col*vec3(1.10,1.08,1.04),smoothstep(0.62,0.78,fbm(p*vec2(0.25,0.12)+1.0))*0.3);
  col=mix(col,vec3(0.13,0.12,0.11),(1.0-smoothstep(0.0,3.2+noise(p*0.5)*1.8,hb))*0.45);
  float macro=fbm(p*vec2(0.09,0.05)+7.0);
  col=mix(col,col*vec3(0.74,0.72,0.72),smoothstep(0.42,0.68,macro)*0.8);
  // patched repairs in a greyer stone, ochre iron stains and grey-green lichen across the face
  float rep=smoothstep(0.66,0.70,noise(p*vec2(0.3,0.2)+11.0));
  col=mix(col,col*vec3(0.86,0.90,0.96),rep*0.7);
  col=mix(col,col*vec3(1.12,0.92,0.70),smoothstep(0.62,0.8,noise(p*vec2(0.7,0.18)+5.0))*0.45);
  col=mix(col,vec3(0.36,0.38,0.31),smoothstep(0.7,0.85,noise(p*1.1+2.0))*0.35);
  float streak=smoothstep(0.55,0.9,noise(vec2(p.x*1.6,p.y*0.07)))*0.22*(0.5+0.5*noise(vec2(p.x*0.3,3.0)));
  col*=1.0-streak;
  float sc=hb-6.2;   // string course band (projecting moulding reads as lit top / shadow under)
  col=mix(col,col*1.12,smoothstep(0.0,0.04,sc)*(1.0-smoothstep(0.22,0.26,sc)));
  col=mix(col,col*0.55,smoothstep(-0.26,-0.18,sc)*(1.0-smoothstep(-0.02,0.0,sc)));
  col=mix(col,vec3(0.40,0.42,0.30),smoothstep(0.65,0.8,fbm(p*0.5))*0.35*(1.0-smoothstep(0.0,3.0,hb)));
  col=mix(col,vec3(0.24,0.20,0.16),(1.0-smoothstep(0.0,2.6+noise(p*0.8)*1.5,hb))*0.45);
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
  // painted leaf breakup: overlapping elongated dabs, dark gaps between the clumps
  vec2 lp=p*vec2(5.0,8.0)+vec2(fbm(p*1.3)*2.0,0.0);
  float dab=smoothstep(0.62,0.38,length(fract(lp)-0.5+vec2(0.15*sin(floor(lp.y)*2.1),0.0)));
  float gap=smoothstep(0.42,0.62,fbm(p*1.7+3.0));
  col*=0.80+0.24*dab;
  col=mix(col,col*0.5,gap*0.5);
  col*=vec3(0.92,1.06,0.90);   // keep the canopy green under the warm key and violet sky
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
  // Round 3 painted earth: big tonal patches, darker toward both verges, deep ruts with a lit lip,
  // scattered stones with cast-shadow crescents, grass creeping in from the verges
  col*=0.78+0.34*fbm(q*vec2(0.22,0.08)+9.0);
  col*=mix(0.58,1.0,smoothstep(0.2,1.9,ex));
  float rut2=exp(-pow((abs(x-2.6)-0.78)/0.11,2.0));
  col=mix(col,col*vec3(0.55,0.52,0.52),rut2*0.75*(1.0-gutter));
  col=mix(col,col*1.12,exp(-pow((abs(x-2.6)-0.95)/0.06,2.0))*0.6*(1.0-gutter));
  vec2 sg=floor(q*vec2(3.0,2.2));vec2 sf=fract(q*vec2(3.0,2.2))-0.5;
  float sh=hash(sg+19.0);
  float stone=step(0.86,sh)*(1.0-smoothstep(0.16,0.22,length(sf*vec2(1.0,1.4))));
  float sshad=step(0.86,sh)*(1.0-smoothstep(0.16,0.24,length((sf-vec2(0.06,-0.07))*vec2(1.0,1.4))))*(1.0-stone);
  col=mix(col,col*0.45,sshad*0.8);
  col=mix(col,vec3(0.60,0.56,0.48)*(0.8+0.4*hash(sg)),stone*0.9);
  float verge=1.0-smoothstep(0.25,0.9+noise(q*vec2(1.5,0.7))*0.8,ex);
  col=mix(col,vec3(0.22,0.25,0.12)*(0.8+0.5*noise(q*vec2(6.0,3.0))),verge*0.75);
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
 } else if(family==13){
  // painted bark: long vertical fissure ridges that wander, knots with a pale ring and dark eye,
  // value bands across the limb, moss on the shaded/lower side. p.y runs up the trunk.
  vec2 q=p+vec2(world.x+world.z,0.0)*0.0;
  float wv=noise(vec2(q.x*1.2,q.y*0.35))*1.6;
  float fis=abs(noise(vec2(q.x*7.0+wv,q.y*0.9))-0.5)*2.0;          // 0 in a fissure
  float ridge=smoothstep(0.08,0.35,fis);
  col=pigment.rgb*mix(0.38,1.12,ridge);
  col*=0.86+0.28*noise(vec2(q.x*2.5,q.y*0.6)+5.0);
  col=mix(col,col*vec3(1.18,1.06,0.86),smoothstep(0.55,0.8,noise(q*vec2(0.8,0.25)+2.0))*0.5); // warm bark plates
  vec4 kv=voronoi(q*vec2(1.6,0.7)+3.0);
  float knot=step(0.82,hash(kv.zw));
  float kr=kv.x;
  col=mix(col,col*1.35,knot*(1.0-smoothstep(0.16,0.24,kr))*smoothstep(0.08,0.12,kr));   // healed ring
  col=mix(col,vec3(0.06,0.045,0.04),knot*(1.0-smoothstep(0.06,0.1,kr)));               // dark eye
  float moss=smoothstep(0.5,0.75,fbm(q*0.9))*(1.0-smoothstep(0.0,2.5,hb));
  col=mix(col,vec3(0.24,0.30,0.14),moss*0.55);
 } else if(family==12){ // foreground bank: dark earth and grass in shade
  col=mix(pigment.rgb,pigment.rgb*vec3(0.8,1.1,0.7),fbm(p*0.8));
  col*=0.8+0.4*brush(p*2.5);
 }
 return col*(1.0-wetness*0.16);
}

bool drawn_global(){return mercy_drawn_world>0.5;}
bool drawn_active(){return mercy_drawn_world>0.5&&drawn_on>0.5;}

vec3 drawn_world_albedo(float cam_dist){
 vec3 n=abs(wn);
 bool flat_=n.y>0.7;
 vec2 p=flat_?world.xz:(n.x>n.z?vec2(-world.z,world.y):vec2(world.x,world.y));
 if(!flat_&&n.x>n.z&&wn.x<0.0)p.x=-p.x;
 if(!flat_&&n.x<=n.z&&wn.z>0.0)p.x=-p.x;
 // per-building offset so neighbouring facades never share a stone pattern
 vec2 off=vec2(hash(floor(node_xz*0.37)+1.3),hash(floor(node_xz*0.53)+7.1))*7.0;
 vec2 uv=flat_?p/drawn_tile+off:vec2(p.x/drawn_tile+off.x,-p.y/drawn_tile+off.y);
 if(drawn_local>0.5)uv=vec2(clamp(lpos.x+0.5,0.004,0.996),clamp(0.5-lpos.y,0.004,0.996));
 vec3 col=texture(drawn_paint,uv).rgb;
 // TOWN-V06 (Jared: "repeating brick on the right tower"): tall walls showed the same stone tile
 // stacked in a grid. Blend a second sample (0.61x scale, shifted) through large world-space
 // patches and add soft weathering/soot runs, so no two courses of the tile read the same.
 if(!flat_&&drawn_local<0.5){
  vec2 uv2=uv*0.61+vec2(0.37,0.71)+off.yx*0.29;
  float pm=noise(p*0.19+off)*0.6+noise(p*0.53+off*1.3)*0.4;
  float w2=smoothstep(0.38,0.62,pm);
  col=mix(col,texture(drawn_paint,uv2).rgb,w2);
  float stain=noise(vec2(p.x*0.35,p.y*0.08)+off*2.1);       // vertical rain/soot runs
  col*=mix(1.0,0.80,smoothstep(0.55,0.85,stain));
  col*=0.93+0.14*noise(p*0.09+off*0.7);                      // broad value drift per wall area
 }
 // r4 (BC refs: flat graphic shapes, detail only up close): painted marks fade to the texture's
 // flat mean colour with distance, so far facades read as cel shapes, not busy stone noise.
 float cd=cam_dist;
 col=mix(col,textureLod(drawn_paint,uv,7.0).rgb,smoothstep(14.0,48.0,cd)*0.75);
 // TOWN-V06 (Jared: "ground reads as wood planks"): at the side-on camera's grazing angle the
 // 2.4 m cobble rows foreshorten into long horizontal strokes. On flat street ground, calm the fine
 // marks toward the texture mean, then break it with large world-space patches: grey ash drifts,
 // darker packed earth and soot, so the lane reads as worn cobbles/earth after a raid, never a tile.
 if(flat_&&(family==7||family==8)){
  vec3 mean=textureLod(drawn_paint,uv,9.0).rgb;
  col=mix(col,mean,0.42);
  float big=noise(world.xz*0.21+off)*0.65+noise(world.xz*0.67+off*1.7)*0.35;
  float ash=smoothstep(0.56,0.82,big);
  float earth=1.0-smoothstep(0.18,0.44,big);
  float ml=dot(mean,vec3(0.3,0.59,0.11));
  col=mix(col,vec3(ml*1.05,ml*1.02,ml*1.0),ash*0.55);
  col=mix(col,col*vec3(0.78,0.72,0.66),earth*0.6);
  col=mix(col,vec3(dot(col,vec3(0.3,0.59,0.11))),0.18);
 }
 // r2: keep the material's own pigment (colour variety between houses, darker street earth):
 // tint the painted texture toward pigment/texture-mean, and ground sits a value step below walls.
 vec3 pg=pigment.rgb;
 col=mix(col,col*pg/vec3(0.62,0.53,0.40),0.45);
 // r3: match the v0.2 value key (painted stone ~0.49 albedo): the bible palettes are authored as
 // lit colour; the engine's sun/key already adds the light, so the albedo sits a stop lower.
 // v0.5: ground lifted to lit-earth mid values (target lum ~70-110 in gameplay shots)
 col*=flat_?1.12:0.78;
 if(!flat_&&drawn_base_dirt>0.0){
  // painted base: dry-brush dirt band + darker damp band above it (hard edges, not gradients)
  float hb=world.y-base_y;
  float wob=(noise(vec2(p.x*1.7,3.0))-0.5)*0.35+(noise(vec2(p.x*7.0,9.0))-0.5)*0.08;
  float dirt=1.0-step(0.32+wob,hb);
  float damp=(1.0-step(0.95+wob*1.6,hb))*(1.0-dirt);
  col=mix(col,col*vec3(0.74,0.70,0.66),damp*drawn_base_dirt);
  col=mix(col,vec3(0.36,0.29,0.21),dirt*0.55*drawn_base_dirt);
 }
 return col*(1.0-wetness*0.16);
}

void fragment(){
 float r;
 vec3 col=drawn_active()?drawn_world_albedo(length(world-CAMERA_POSITION_WORLD)):painted_albedo(UV,COLOR,r);
 if(drawn_active())r=1.0;
 ALBEDO=col;
 ROUGHNESS=r-wetness*0.3;
 SPECULAR=drawn_global()?0.0:0.2;
 if(drawn_global())ROUGHNESS=1.0;
 // v0.5: window/door holes read as deep violet-brown shade (never pure black, lum >= ~35)
 if(family==10){EMISSION=vec3(0.020,0.016,0.026);}
 if(mercy_debug>0.5){
  vec3 k[14]=vec3[14](vec3(1,0,0),vec3(1,.6,0),vec3(.5,.3,0),vec3(1,0,1),vec3(0,1,0),vec3(0,.5,0),vec3(.3,.3,.3),vec3(0,1,1),vec3(0,0,1),vec3(1,1,0),vec3(0,0,0),vec3(.5,0,1),vec3(1,1,1),vec3(.6,.4,.2));
  ALBEDO=vec3(0.0);EMISSION=k[clamp(family,0,13)];
 }
 if(family==13){
  // ink contour where the limb turns away + painted cylinder value (lit edge band, dark far side)
  float fv=dot(NORMAL,VIEW);
  ALBEDO*=mix(0.12,1.0,smoothstep(0.12,0.38,fv));
 }
 if(drawn_global()&&family==-1){
  // r3: disabled. A fresnel rim on flat architecture lit every window/door reveal and every grass
  // card pale blue (r2 critique); the depth-ink contour already carries the silhouettes. Kept for a
  // future depth-aware rim (screen-space, silhouettes only).
  vec3 nv=NORMAL;
  float fres=1.0-clamp(dot(nv,VIEW),0.0,1.0);
  float side=dot(normalize(nv.xy+vec2(1e-4)),normalize(vec2(0.85,0.35)));
  float edge=smoothstep(0.78,0.82,fres)*smoothstep(0.0,0.2,side);
  EMISSION+=mercy_rim_color.rgb*edge*(family==5?0.8:0.6)*mercy_rim_strength*0.35;
 }
 if(rim_strength>0.0){
  float rim=pow(1.0-max(dot(NORMAL,VIEW),0.0),2.5);
  EMISSION=vec3(1.0,0.66,0.34)*smoothstep(0.35,0.6,rim)*rim_strength*0.3;
 }
#ifdef PAINTED_FADE
 // 4x4 Bayer screen-door: keeps the opaque pipeline while the occluder thins out
 ivec2 fc=ivec2(FRAGCOORD.xy)&ivec2(3);
 int bi=fc.x+fc.y*4;
 float bay[16]=float[16](0.0,8.0,2.0,10.0,12.0,4.0,14.0,6.0,3.0,11.0,1.0,9.0,15.0,7.0,13.0,5.0);
 if(fade_alpha<(bay[bi]+0.5)/16.0)discard;
#endif
}

void light(){
 // TOWN-V06 (Jared: "blocky, stair-stepped light"): root cause found by toggling one suspect per
 // capture (diag1: noomni removed the squares, noshadow / scale1 / nofx did not). Forward+ runs
 // light() for every omni whose CLUSTER TILE covers the pixel, including pixels outside its range
 // (ATTENUATION = 0 there). Any term not multiplied by the light's falloff therefore paints the
 // light's screen-space cluster tiles as flat squares. Every positional contribution below is
 // now scaled by `pa` (1 for the directional key, falloff for omni/spot).
 float pa=LIGHT_IS_DIRECTIONAL?1.0:ATTENUATION;
 if(drawn_global()&&family!=10&&family!=11&&family!=12){
  // bible ramp (masonry/ground column): 3 values only, shadows take the area's colour-script hue.
  // Foliage uses shadow_hue 0.7 and a little wrap so leaf masses don't go black underneath.
  // r2: the shadow band takes no key light at all (ambient + violet fill only, like the v0.2 look's
  // strong blue shadow sides); the mid band is a half-tone. Openings/lip/bank keep the old path.
  float nl=dot(NORMAL,LIGHT);
  if(family==5)nl=nl*0.7+0.15;
  // demo-gaps 2026-12-11 (Jared: "blocky, stair-stepped light"): the old ramp thresholded
  // min(nl, ATTENUATION*2-1) through a narrow smoothstep. That re-hardened the soft PCF shadow
  // edge into a texel staircase, and positional lights (whose ATTENUATION is distance falloff)
  // added a flat floor out to omni_range: hard-edged discs. Now the painted ramp is built on the
  // surface angle alone and the shadow / falloff term stays a smooth multiplier.
  float lit=smoothstep(0.22,0.46,nl);
  float mid=smoothstep(-0.22,0.02,nl);
  float hue=family==5?0.7:0.6;
  vec3 sh=mix(vec3(0.38,0.35,0.43),mercy_shadow_tint.rgb*0.70,0.45)*(0.82+hue*0.3);
  vec3 md=mix(vec3(0.64),mercy_shadow_tint.rgb*(0.64*1.5),hue*0.35);
  vec3 full=mix(mix(sh,md,mid),vec3(1.0),lit);
  vec3 v=LIGHT_IS_DIRECTIONAL?mix(sh,full,ATTENUATION):full*ATTENUATION;
  DIFFUSE_LIGHT+=LIGHT_COLOR/PI*v;
 } else {
 float nd=dot(NORMAL,LIGHT);
 if(family==5)nd=nd*0.7+0.15; // foliage wraps light a little (not into a white top)
 float att=ATTENUATION;   // smooth: no re-hardening of PCF edges / distance falloff (see above)
 // three readable bands: core shadow / half tone / lit
 float band=0.42*smoothstep(-0.04,0.06,nd)*att+0.58*smoothstep(0.34,0.46,nd)*att;
 if(family==5)band*=0.72;
 if(family==13)band=(0.18+0.82*band)*pa;
 vec3 tint=mix(family==5?vec3(0.50,0.78,0.52):shade.rgb*1.6,vec3(1.0),band);
 // v0.5: openings / foreground lip / bank never fall to black: a tinted floor of light
 float flo=((family==10||family==11||family==12)?0.24:0.0)*pa;
 DIFFUSE_LIGHT+=(tint*band+vec3(0.70,0.56,0.52)*flo*(1.0-band))*LIGHT_COLOR/3.14159;
 }
}
