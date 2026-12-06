// MERCY 2.5D — realistic PBR materials for the outdoor world (window.MATS).
// CC0 photo textures (Poly Haven, see game/CREDITS.md) projected in WORLD space, so every wall, roof, beam and stone
// in the village shares one consistent texel density no matter how the low-poly kit pieces were UV-mapped:
//   tri    — triplanar (walls, beams, stone, props). Cheap presets use the dominant axis only (one fetch per map).
//   roof   — slope-aligned projection: coppi rows always run down the pitch of the roof.
//   ground — top-down projection with a second rotated sample to break tiling (path strips).
// Every patched material also reads the shared burn uniforms: walls and roofs near a burning house char over time
// (soot, roughness, glowing ember cracks) and roofs can cave in (partial collapse) — driven by MATS.update().
(function () {
  "use strict";
  const T = THREE, Q = window.QUAL || { P: { tex: "", aniso: 8, tri: 1 } };
  const BASE = "v3/env/", SUF = Q.P.tex ? "_" + Q.P.tex : "";
  const loader = new T.TextureLoader(), cache = {};
  function tex(name, srgb) {
    const k = name + (srgb ? "1" : "0"); if (cache[k]) return cache[k];
    const file = BASE + name + (/_r$/.test(name) ? "" : SUF) + ".jpg";
    const t = loader.load(file); t.wrapS = t.wrapT = T.RepeatWrapping; t.anisotropy = Q.P.aniso || 4; if (srgb) t.colorSpace = T.SRGBColorSpace;
    return (cache[k] = t);
  }
  const NB = 8; // burn sources sent to the GPU (nearest burning houses)
  const U = {
    uT: { value: 0 },
    uBA: { value: Array.from({ length: NB }, () => new T.Vector4(0, 0, 0, 0)) },   // x, z, radius, char 0..1
    uBB: { value: Array.from({ length: NB }, () => new T.Vector4(0, -99, -99, 0)) }, // collapse 0..1, wall top y, base y, heat
  };
  // kind -> texture set + metres per texture repeat + material params
  const KINDS = {
    plaster: { t: "plaster", s: 2.6, rough: 1, mode: "tri" },
    stone:   { t: "stone",   s: 2.2, rough: 1, mode: "tri" },
    roof:    { t: "roof",    s: 2.4, rough: 1, mode: "roof" },
    wood:    { t: "wood",    s: 1.6, rough: 1, mode: "tri" },
    bark:    { t: "bark",    s: 1.3, rough: 1, mode: "tri" },
    rock:    { t: "rock",    s: 3.5, rough: 1, mode: "tri" },
    cobble:  { t: "cobble",  s: 2.4, rough: 1, mode: "ground" },
    dirt:    { t: "dirt",    s: 3.2, rough: 1, mode: "ground" },
  };
  const NOISE = `
    float mH(vec2 p){ return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
    float mN(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.-2.*f); return mix(mix(mH(i),mH(i+vec2(1,0)),f.x),mix(mH(i+vec2(0,1)),mH(i+vec2(1,1)),f.x),f.y); }
    float mN3(vec3 p){ return mN(p.xz+p.y*vec2(.71,1.37)); }`;
  const BURN_PARS = `uniform vec4 uBA[${NB}]; uniform vec4 uBB[${NB}]; uniform float uT;`;
  // vertex: world position/normal + roof cave-in for vertices above a collapsing house's wall top
  const VS_PARS = `varying vec3 vWP; varying vec3 vWN; varying float vEdge;\n#ifdef M_EDGE\nattribute float aEdge;\n#endif\n${BURN_PARS}\n`;
  const VS_BODY = `
    { vec3 wp=(modelMatrix*vec4(transformed,1.)).xyz;
      for(int i=0;i<${NB};i++){ vec4 a=uBA[i], b=uBB[i]; if(b.x<=0.) continue; float d=length(wp.xz-a.xy);
        if(d<a.z && wp.y>b.y-.05){ float k=1.-d/a.z; k=k*k*(3.-2.*k); float sag=b.x*k*(wp.y-b.y+1.6)*.85; transformed.y-=sag; wp.y-=sag;
          transformed.xz+=(a.xy-wp.xz)*b.x*k*.12; } }
      vWP=wp; vWN=normalize(mat3(modelMatrix)*objectNormal); }
    #ifdef M_EDGE
      vEdge=aEdge;
    #endif`;
  // fragment: sampling helpers
  const FS_PARS = `varying vec3 vWP; varying vec3 vWN; varying float vEdge; uniform sampler2D tC; uniform sampler2D tN; uniform sampler2D tR; uniform float uS;\n${BURN_PARS}\n${NOISE}
    vec3 mUnpack(vec4 t){ return t.xyz*2.-1.; }
    float burnK=0., emberK=0., charA=0., charC=1.;
    // [AUDIO] alligator-cracked char: F2-F1 cellular noise (x: distance to crack, y: F1, z: cell id)
    vec3 mVor(vec2 p){ vec2 i=floor(p),f=fract(p); float d1=8.,d2=8.,id=0.;
      for(int y=-1;y<=1;y++) for(int x=-1;x<=1;x++){ vec2 g=vec2(float(x),float(y)); vec2 o=vec2(mH(i+g),mH(i+g+17.31))*.85+.075; vec2 r=g+o-f; float d=dot(r,r);
        if(d<d1){ d2=d1; d1=d; id=mH(i+g+3.7); } else if(d<d2) d2=d; }
      return vec3(sqrt(d2)-sqrt(d1),d1,id); }
`;
  // computes: vec4 mAlb, float mRgh, vec3 mNw (world normal)
  const SAMPLE = {
    tri: (cheap) => cheap ? `
      vec3 n0=normalize(vWN), an=abs(n0); vec2 uv; vec3 Nw;
      if(an.x>an.y&&an.x>an.z){ uv=vWP.zy/uS; } else if(an.y>an.z){ uv=vWP.xz/uS; } else { uv=vWP.xy/uS; }
      vec4 mAlb=texture2D(tC,uv); float mRgh=texture2D(tR,uv).g; vec3 tn=mUnpack(texture2D(tN,uv));
      if(an.x>an.y&&an.x>an.z){ tn=vec3(tn.xy+n0.zy,abs(tn.z)*n0.x); Nw=tn.zyx; } else if(an.y>an.z){ tn=vec3(tn.xy+n0.xz,abs(tn.z)*n0.y); Nw=tn.xzy; } else { tn=vec3(tn.xy+n0.xy,abs(tn.z)*n0.z); Nw=tn; }
      vec3 mNw=normalize(Nw);` : `
      vec3 n0=normalize(vWN); vec3 w=pow(abs(n0),vec3(4.)); w/=(w.x+w.y+w.z);
      vec2 ux=vWP.zy/uS, uy=vWP.xz/uS, uz=vWP.xy/uS;
      vec4 mAlb=texture2D(tC,ux)*w.x+texture2D(tC,uy)*w.y+texture2D(tC,uz)*w.z;
      float mRgh=texture2D(tR,ux).g*w.x+texture2D(tR,uy).g*w.y+texture2D(tR,uz).g*w.z;
      vec3 tx=mUnpack(texture2D(tN,ux)), ty=mUnpack(texture2D(tN,uy)), tz=mUnpack(texture2D(tN,uz));
      tx=vec3(tx.xy+n0.zy,abs(tx.z)*n0.x); ty=vec3(ty.xy+n0.xz,abs(ty.z)*n0.y); tz=vec3(tz.xy+n0.xy,abs(tz.z)*n0.z);
      vec3 mNw=normalize(tx.zyx*w.x+ty.xzy*w.y+tz.xyz*w.z);`,
    roof: () => `
      vec3 n0=normalize(vWN); vec2 hz=n0.xz; float L=length(hz); vec2 dn=L>.05?hz/L:vec2(0.,1.);
      vec3 tU=vec3(-dn.y,0.,dn.x), tV=normalize(vec3(dn.x*n0.y,-L,dn.y*n0.y));
      vec2 uv=vec2(dot(vWP,tU),dot(vWP,tV))/uS;
      vec4 mAlb=texture2D(tC,uv); float mRgh=texture2D(tR,uv).g; vec3 tn=mUnpack(texture2D(tN,uv));
      vec3 mNw=normalize(tU*tn.x-tV*tn.y+n0*tn.z);`,
    ground: () => `
      vec3 n0=normalize(vWN); vec2 uv=vWP.xz/uS; vec2 uv2=mat2(.8,-.6,.6,.8)*vWP.xz/(uS*1.37)+.37;
      float mk=smoothstep(.25,.75,mN(vWP.xz*.11));
      vec4 mAlb=mix(texture2D(tC,uv),texture2D(tC,uv2),mk); float mRgh=mix(texture2D(tR,uv).g,texture2D(tR,uv2).g,mk);
      vec3 tn=mUnpack(mix(texture2D(tN,uv),texture2D(tN,uv2),mk)); tn=vec3(tn.xy+n0.xz,abs(tn.z)*n0.y);
      vec3 mNw=normalize(tn.xzy);
      #ifdef M_EDGE
        { float e=abs(vEdge-.5)*2.; if(e>.78+.2*mN(vWP.xz*1.9)) discard; }
      #endif`,
  };
  const BURN_FS = `
    { for(int i=0;i<${NB};i++){ vec4 a=uBA[i], b=uBB[i]; if(a.w<=0.) continue; float d=length(vWP.xz-a.xy);
        float k=(1.-smoothstep(a.z*.45,a.z*1.08,d))*a.w; k*=.55+.45*smoothstep(b.z,b.y+1.,vWP.y);
        float nn=mN3(vWP*1.7)*.6+mN3(vWP*5.3)*.4; burnK=max(burnK,smoothstep(.25,.62,k+(nn-.5)*.7));
        float cr=pow(max(0.,1.-abs(mN3(vWP*3.1+vec3(0.,uT*.05,0.))-.5)*7.),3.); emberK=max(emberK,cr*smoothstep(.55,.95,k)*b.w*(.65+.35*sin(uT*3.1+nn*9.))); } }`;
  // [AUDIO] charred timber: wood (and fully charred M_CHAR beams) breaks into blocky alligator cells along the grain; cracks are
  // deep black and, while hot, glow with embers that pulse cell by cell. Cells get a faint charcoal sheen (lower roughness).
  const CHAR_FS = `
    #if defined(M_WOOD) || defined(M_CHAR)
    {
      #ifdef M_CHAR
        burnK=1.;
      #endif
      if(burnK>.04){ vec3 an2=abs(normalize(vWN)); vec2 cu=an2.x>an2.y&&an2.x>an2.z?vWP.zy:(an2.y>an2.z?vWP.xz:vWP.xy);
        vec3 v=mVor(cu*vec2(7.,3.6)); float cr=1.-smoothstep(.025,.11,v.x+(mN(cu*23.)-.5)*.05);
        charA=cr*burnK; charC=(.6+.8*v.z)*(1.-.35*smoothstep(.3,0.,v.y));
        #ifdef M_CHAR
          float hot=smoothstep(.42,.9,v.z)*(.25+.75*pow(.5+.5*sin(uT*(.9+v.z*1.3)+v.z*41.),3.));
          emberK=max(emberK,cr*hot*.55);
        #else
          emberK=emberK*(.2+1.7*cr);
        #endif
      } }
    #endif`;
  function patch(mat, kind, o = {}) {
    const K = KINDS[kind], cheap = !Q.P.tri && K.mode === "tri";
    mat.userData.pbr = { kind, o };
    const sc = (o.s || 1) * K.s;
    mat.onBeforeCompile = (sh) => {
      Object.assign(sh.uniforms, U); sh.uniforms.tC = { value: tex(K.t + "_c", true) }; sh.uniforms.tN = { value: tex(K.t + "_n") }; sh.uniforms.tR = { value: tex(K.t + "_r") }; sh.uniforms.uS = { value: sc };
      sh.vertexShader = (o.edge ? "#define M_EDGE\n" : "") + VS_PARS + sh.vertexShader.replace("#include <begin_vertex>", "#include <begin_vertex>\n" + VS_BODY);
      sh.fragmentShader = (o.edge ? "#define M_EDGE\n" : "") + (kind === "wood" || kind === "bark" ? "#define M_WOOD\n" : "") + (o.char ? "#define M_CHAR\n" : "") + FS_PARS + sh.fragmentShader
        .replace("#include <map_fragment>", SAMPLE[K.mode](cheap) + `
          { float mv=mN(vWP.xz*.23+vWP.y*.11)*.7+mN(vWP.xz*1.1)*.3; mAlb.rgb*=.82+.36*mv; }
          ${o.grime ? "mAlb.rgb*=mix(.62,1.,smoothstep(.0,1.4,vWP.y-" + o.grime.toFixed(2) + "+mN(vWP.xz*2.)*.6));" : ""}
          ${BURN_FS}
          ${CHAR_FS}
          diffuseColor.rgb*=mAlb.rgb;`)
        .replace("#include <color_fragment>", "#include <color_fragment>\n diffuseColor.rgb=mix(diffuseColor.rgb,vec3(.03,.024,.021)*(.7+.6*mN3(vWP*9.))*charC*(1.-.85*charA),burnK*.94);")
        .replace("#include <roughnessmap_fragment>", "float roughnessFactor=mix(roughness*(.45+.75*mRgh),.58+.4*charA+.25*(1.-charC),burnK);")
        .replace("#include <normal_fragment_maps>", "normal=normalize((viewMatrix*vec4(mNw,0.)).xyz);")
        .replace("#include <emissivemap_fragment>", "#include <emissivemap_fragment>\n totalEmissiveRadiance+=vec3(1.,.32,.05)*emberK*2.6;");
    };
    mat.customProgramCacheKey = () => "pbr_" + K.mode + (cheap ? "c" : "") + (o.edge ? "e" : "") + (o.grime ? "g" : "") + (o.char ? "x" : "") + (mat.vertexColors ? "v" : "") + kind;
    return mat;
  }
  const mcache = {};
  // shared world material for a kind. o.color tint, o.vc vertex colours (tints baked per-vertex by world.js), o.s texel scale
  function mat(kind, o = {}) {
    const key = kind + JSON.stringify(o); if (mcache[key]) return mcache[key];
    const m = new T.MeshStandardMaterial({ color: o.color != null ? o.color : 0xffffff, roughness: o.rough != null ? o.rough : 1, metalness: o.metal || 0, vertexColors: !!o.vc, side: o.side || T.FrontSide,
      polygonOffset: !!o.po, polygonOffsetFactor: o.po ? -2 : 0, polygonOffsetUnits: o.po ? -2 : 0 });
    m.name = "pbr_" + kind; patch(m, kind, o); return (mcache[key] = m);
  }
  // clone that keeps the world-space shader (Material.clone() drops onBeforeCompile)
  function clone(m) { const c = m.clone(); const p = m.userData.pbr; if (p) patch(c, p.kind, p.o); else if (m.onBeforeCompile) { c.onBeforeCompile = m.onBeforeCompile; c.customProgramCacheKey = m.customProgramCacheKey; } return c; }
  // kit material (Quaternius medieval village, flat toon atlases) -> realistic replacement
  const KIT = { MI_Plaster: ["plaster"], MI_Brick: ["stone", { color: 0xd8ccb8 }], MI_RockTrim: ["stone"], MI_UnevenBrick: ["stone"], MI_RoundTiles: ["roof"],
    MI_WoodTrim: ["wood", { color: 0x9a8270 }], MI_WoodTrim_Wear: ["wood", { color: 0xa08a78 }], MI_Trim_Furniture: ["wood", { color: 0xb09682 }],
    MI_WindowGlass: ["wood", { color: 0x5a4a40 }], Rocks: ["rock", { color: 0xc0b8b0 }], PathRocks: ["stone", { color: 0xa8a098 }],
    Bark_NormalTree: ["bark"], Bark_DeadTree: ["bark", { color: 0x8a8480 }], Bark_TwistedTree: ["bark", { color: 0x9a9088 }] };
  const IRON = { MI_MetalOrnaments: 1, MI_Trim_Metal: 1, MI_Trim_Metal_Vertex: 1 };
  const kitCache = {};
  function kit(src) {
    const n = src.name; if (kitCache[n]) return kitCache[n];
    let out;
    if (KIT[n]) { const [k, o] = KIT[n]; out = mat(k, Object.assign({ vc: true }, o || {})); }
    else if (IRON[n]) out = new T.MeshStandardMaterial({ color: 0x2c2826, roughness: .62, metalness: .55, vertexColors: true });
    else { // foliage, cloth, pottery: keep the painted atlas but light it physically (no toon ramp), soften saturation a touch
      out = new T.MeshStandardMaterial({ map: src.map || null, color: src.color ? src.color.clone() : 0xffffff, roughness: .88, metalness: 0, vertexColors: true,
        alphaTest: src.alphaTest || (src.transparent ? .5 : 0), transparent: false, side: src.side });
      if (src.map) { src.map.anisotropy = Q.P.aniso || 4; }
      if (/Leaves|Grass|Flowers|Vine|Clover/.test(n)) { out.side = T.DoubleSide; out.alphaTest = Math.max(.45, out.alphaTest); out.color.multiplyScalar(.82);
        // the kit's saturated cartoon palette -> Tuscan olive / holm-oak / dry-grass greens with per-plant variation
        if (!/Flowers/.test(n)) { out.onBeforeCompile = (sh) => { sh.vertexShader = "varying vec3 vFP;\n" + sh.vertexShader.replace("#include <worldpos_vertex>", "#include <worldpos_vertex>\n vFP=(modelMatrix*vec4(transformed,1.)).xyz;");
          sh.fragmentShader = "varying vec3 vFP;\n" + NOISE + "\n" + sh.fragmentShader.replace("#include <map_fragment>", `#include <map_fragment>
            { float l=dot(diffuseColor.rgb,vec3(.3,.59,.11)); float v=mN(vFP.xz*.35+vFP.y*.2); vec3 ol=mix(vec3(.36,.40,.24),vec3(.30,.36,.30),v);
              diffuseColor.rgb=mix(diffuseColor.rgb, l*ol*2.2, ${/Grass/.test(n) ? ".55" : ".7"}); diffuseColor.rgb*=.75+.4*mN(vFP.xz*2.3+vFP.y); }`); };
          out.customProgramCacheKey = () => "foliage" + (/Grass/.test(n) ? "g" : "l"); } }
    }
    if (!KIT[n]) out.name = n;
    return (kitCache[n] = out);
  }
  // ---- terrain: grass / packed earth / rock / scorched earth splat, all photo-textured, anti-tiled, world-projected ----
  // attributes from world.js: aW = (dirt, rock, scorch) weights, aT = (dry straw, heather, macro noise)
  function terrain() {
    const cheap = !Q.P.tri;
    const m = new T.MeshStandardMaterial({ color: 0xffffff, roughness: 1, metalness: 0, vertexColors: true });
    m.name = "pbr_terrain";
    m.onBeforeCompile = (sh) => {
      Object.assign(sh.uniforms, U);
      for (const [k, n] of [["gC", "grass_c"], ["gN", "grass_n"], ["dC", "dirt_c"], ["dN", "dirt_n"], ["rC", "rock_c"], ["rN", "rock_n"], ["bC", "burnt_c"], ["gR", "grass_r"], ["dR", "dirt_r"]]) sh.uniforms[k] = { value: tex(n, /_c$/.test(n)) };
      sh.vertexShader = "attribute vec3 aW; attribute vec3 aT; varying vec3 vW3; varying vec3 vT3; varying vec3 vWP; varying vec3 vWN;\n" + sh.vertexShader.replace("#include <begin_vertex>", "#include <begin_vertex>\n vW3=aW; vT3=aT; vWP=(modelMatrix*vec4(transformed,1.)).xyz; vWN=normalize(mat3(modelMatrix)*objectNormal);");
      sh.fragmentShader = (cheap ? "#define T_CHEAP\n" : "") + "uniform sampler2D gC,gN,dC,dN,rC,rN,bC,gR,dR; varying vec3 vW3; varying vec3 vT3; varying vec3 vWP; varying vec3 vWN;\n" + NOISE + "\n vec3 tU(vec4 t){ return t.xyz*2.-1.; }\n" + sh.fragmentShader
        .replace("#include <map_fragment>", `
          vec3 n0=normalize(vWN); vec2 p=vWP.xz;
          float mk=smoothstep(.2,.8,mN(p*.09)+mN(p*.31)*.35-.15);
          vec2 g1=p/3.1, g2=mat2(.8,-.6,.6,.8)*p/4.3+.31;
          #ifdef T_CHEAP
            vec4 G=texture2D(gC,g1); vec3 GN=tU(texture2D(gN,g1)); float GR=texture2D(gR,g1).g;
          #else
            vec4 G=mix(texture2D(gC,g1),texture2D(gC,g2),mk); vec3 GN=tU(mix(texture2D(gN,g1),texture2D(gN,g2),mk)); float GR=mix(texture2D(gR,g1).g,texture2D(gR,g2).g,mk);
          #endif
          G.rgb=mix(G.rgb,dot(G.rgb,vec3(.3,.59,.11))*vec3(1.25,1.02,.62),vT3.x*.8);        // dry straw patches
          G.rgb*=mix(vec3(1.),vec3(1.02,.84,.98),vT3.y*.55);                                   // heather
          G.rgb*=.78+.44*vT3.z;
          vec2 d1=p/3.3; vec4 Dd=texture2D(dC,d1); Dd.rgb*=vec3(1.0,.84,.64)*(.8+.4*mN(p*.21)); vec3 DN=tU(texture2D(dN,d1)); float DR=texture2D(dR,d1).g;
          float hD=dot(Dd.rgb,vec3(.33)), wd=smoothstep(.35,.65,vW3.x+(hD-.35)*.9+(mN(p*.7)-.5)*.25);
          vec3 alb=mix(G.rgb,Dd.rgb*vec3(1.,.96,.9),wd); vec3 tn=mix(GN,DN,wd); float rg=mix(GR,DR,wd);
          #ifndef T_CHEAP
            { vec2 ru=abs(n0.x)>abs(n0.z)?vWP.zy/4.:vWP.xy/4.; vec4 Rr=texture2D(rC,ru*.9+p*.05); float wr=smoothstep(.3,.7,vW3.y+(dot(Rr.rgb,vec3(.33))-.3)*.8);
              alb=mix(alb,Rr.rgb*vec3(1.05,1.,.95),wr); tn=mix(tn,tU(texture2D(rN,ru*.9+p*.05)),wr); rg=mix(rg,.85,wr); }
            { vec4 B=texture2D(bC,p/2.9); float wb=smoothstep(.2,.6,vW3.z+(mN(p*.5)-.5)*.3); alb=mix(alb,B.rgb*.55,wb);
              alb=mix(alb,vec3(.36,.35,.34)*(.7+.5*mN(p*3.1)),wb*smoothstep(.45,.75,mN(p*.8+3.)+mN(p*4.3)*.25)*.55); } // [AUDIO] drifts of pale ash
          #else
            alb=mix(alb,vec3(.3,.29,.28),smoothstep(.4,.7,vW3.y)); alb*=1.-.75*smoothstep(.2,.6,vW3.z);
          #endif
          diffuseColor.rgb*=alb*mix(1.9,.95,max(wd,0.));
          vec3 tN3=vec3(tn.xy+n0.xz,abs(tn.z)*n0.y); vec3 mNw=normalize(tN3.xzy); float mRgh=rg;`)
        .replace("#include <color_fragment>", "diffuseColor.rgb*=mix(vec3(dot(vColor.rgb,vec3(.333))),vColor.rgb,.45);")
        .replace("#include <roughnessmap_fragment>", "float roughnessFactor=.5+.5*mRgh;")
        .replace("#include <normal_fragment_maps>", "normal=normalize((viewMatrix*vec4(mNw,0.)).xyz);");
    };
    m.customProgramCacheKey = () => "pbr_terrain" + (cheap ? "c" : "");
    return m;
  }
  // ---- burn state: nearest burning houses char over time; some cave in when the player comes near ----
  const R = Math.random;
  function update(dt, px, pz) {
    U.uT.value += dt;
    const W = window.W3; if (!W || !W.burnHouses) return;
    const list = W.burnHouses;
    for (const h of list) { if (h.char == null) { h.char = .4 + R() * .25; h.canFall = R() < .7; h.col = 0; h.heat = 1; }
      h.char = Math.min(1, h.char + dt / 140);
      const d = Math.hypot(h.x - px, h.z - pz);
      if (h.canFall && !h.fall && h.char > .45 && d < 20) { h.fall = 1e-3; collapseFX(h); }
      if (h.fall) { h.fall = Math.min(1, h.fall + dt / 1.3); const k = h.fall; h.col = Math.min(1, 1 - Math.pow(1 - k, 3) + Math.sin(k * Math.PI) * .12) * .8; h.heat = 1.35 - .35 * k; }
    }
    const near = list.map((h) => [Math.hypot(h.x - px, h.z - pz), h]).sort((a, b) => a[0] - b[0]);
    for (let i = 0; i < NB; i++) { const e = near[i], a = U.uBA.value[i], b = U.uBB.value[i];
      if (!e || e[0] > 140) { a.set(0, 0, 0, 0); b.set(0, -99, -99, 0); continue; }
      const h = e[1]; a.set(h.x, h.z, Math.hypot(h.W, h.D) / 2 + 1.2, h.char); b.set(h.col || 0, h.top, h.y0, h.heat * (window.FX && FX.flick ? FX.flick(i) : 1)); }
  }
  function collapseFX(h) {
    const FX = window.FX; if (!FX) return; h.fallAt = performance.now();
    setTimeout(() => { try {
      FX.flash(h.x, h.rt, h.z, 0xff8a30, 60, 1.1, 34);
      FX.spark(h.x, h.rt, h.z, Q.MOBILE ? 30 : 70, [1, .75, .35], 9);
      for (let i = 0; i < (Q.MOBILE ? 6 : 14); i++) FX.puff(h.x + (R() - .5) * h.W, h.top + R() * 2, h.z + (R() - .5) * h.D, { s: 2.4, life: 5, vy: 2.4, c0: [.45, .25, .12], c1: [.12, .11, .11], a: .55 });
      for (let i = 0; i < 24; i++) FX.ember(h.x + (R() - .5) * h.W, h.rt, h.z + (R() - .5) * h.D, { vy: 4 + R() * 4 });
      const fx = h.fx || 0, fz = h.fz || 1; FX.dropBeam(h.x + fx * (h.D / 2 + .3), h.top + .4, h.z + fz * (h.D / 2 + .3), fx * 2, fz * 2);
      if (window.AUD && AUD.collapse) AUD.collapse(h); else if (window.V3DBG && V3DBG.sfx) V3DBG.sfx("hit");
    } catch (e) {} }, 350);
  }
  // [AUDIO] shared charred-timber material (merged batches: one program, one material for every fallen/standing burnt beam)
  const charMat = () => mat("wood", { color: 0x2a211c, char: 1 });
  window.MATS = { U, tex, mat, kit, clone, patch, update, terrain, KINDS, NB, charMat };
})();
