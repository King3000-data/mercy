// MERCY 2.5D — particle effects (fire, smoke, embers, holy light, dust), shock rings and pooled fire lights.
(function () {
  "use strict";
  const T = THREE;
  const FX = {};
  function tex(kind) {
    const c = document.createElement("canvas"); c.width = c.height = 64; const g = c.getContext("2d");
    if (kind === "smoke") {
      c.width = c.height = 128; g.scale(2, 2);
      for (let i = 0; i < 70; i++) {
        const a = Math.random() * 6.283, rr = Math.random() * 16, x = 32 + Math.cos(a) * rr, y = 32 + Math.sin(a) * rr, r = 4 + Math.random() * 12, v = 200 + Math.random() * 55 | 0;
        const gr = g.createRadialGradient(x - r * .25, y - r * .3, 0, x, y, r); gr.addColorStop(0, `rgba(${v},${v},${v},.26)`); gr.addColorStop(.55, `rgba(${v - 40},${v - 40},${v - 40},.12)`); gr.addColorStop(1, "rgba(150,150,150,0)");
        g.fillStyle = gr; g.fillRect(0, 0, 64, 64);
      }
      const m = g.createRadialGradient(32, 32, 9, 32, 32, 32); m.addColorStop(0, "rgba(0,0,0,0)"); m.addColorStop(1, "rgba(0,0,0,1)"); g.globalCompositeOperation = "destination-out"; g.fillStyle = m; g.fillRect(0, 0, 64, 64); g.globalCompositeOperation = "source-over";
    } else if (kind === "flame") {
      const gr = g.createRadialGradient(32, 38, 0, 32, 34, 30); gr.addColorStop(0, "rgba(255,255,255,1)"); gr.addColorStop(.35, "rgba(255,255,255,.55)"); gr.addColorStop(1, "rgba(255,255,255,0)");
      g.fillStyle = gr; g.beginPath(); g.ellipse(32, 36, 22, 28, 0, 0, Math.PI * 2); g.fill();
    } else {
      const gr = g.createRadialGradient(32, 32, 0, 32, 32, 32); gr.addColorStop(0, "rgba(255,255,255,1)"); gr.addColorStop(.2, "rgba(255,255,255,.7)"); gr.addColorStop(1, "rgba(255,255,255,0)");
      g.fillStyle = gr; g.fillRect(0, 0, 64, 64);
    }
    const t = new T.CanvasTexture(c); t.colorSpace = T.SRGBColorSpace; return t;
  }
  const VS = `attribute float size; attribute float alpha; attribute vec3 pcol; attribute float rot;
    varying float vA; varying vec3 vC; varying float vR; uniform float scale; uniform float nf;
    #include <fog_pars_vertex>
    void main(){ vA=alpha; vC=pcol; vR=rot; vec4 mvPosition=modelViewMatrix*vec4(position,1.);
      if(nf>0.){ float sz=size*.5; vA*=smoothstep(sz*.4+nf*.3, sz+nf, -mvPosition.z); } // [AUDIO] smoke fades out as it nears the camera (no screen-filling dark blobs)
      gl_PointSize=min(900., size*scale/max(.1,-mvPosition.z)); gl_Position=projectionMatrix*mvPosition;
      #include <fog_vertex>
    }`;
  const FS = `uniform sampler2D map; varying float vA; varying vec3 vC; varying float vR;
    #include <fog_pars_fragment>
    void main(){ vec2 p=gl_PointCoord-.5; float c=cos(vR),s=sin(vR); p=mat2(c,-s,s,c)*p+.5;
      vec4 t=texture2D(map,p); gl_FragColor=vec4(vC*t.rgb, t.a*vA); if(gl_FragColor.a<.003) discard;
      #include <fog_fragment>
    }`;
  class Pool {
    constructor(n, map, additive, fog) {
      this.n = n; this.c = 0;
      const g = new T.BufferGeometry();
      this.pos = new Float32Array(n * 3); this.col = new Float32Array(n * 3); this.al = new Float32Array(n); this.sz = new Float32Array(n); this.ro = new Float32Array(n);
      g.setAttribute("position", new T.BufferAttribute(this.pos, 3).setUsage(T.DynamicDrawUsage));
      g.setAttribute("pcol", new T.BufferAttribute(this.col, 3).setUsage(T.DynamicDrawUsage));
      g.setAttribute("alpha", new T.BufferAttribute(this.al, 1).setUsage(T.DynamicDrawUsage));
      g.setAttribute("size", new T.BufferAttribute(this.sz, 1).setUsage(T.DynamicDrawUsage));
      g.setAttribute("rot", new T.BufferAttribute(this.ro, 1).setUsage(T.DynamicDrawUsage));
      g.setDrawRange(0, 0);
      this.u = T.UniformsUtils.merge([T.UniformsLib.fog, { map: { value: map }, scale: { value: 500 }, nf: { value: fog ? 3 : 0 } }]); this.u.map.value = map;
      const m = new T.ShaderMaterial({ uniforms: this.u, vertexShader: VS, fragmentShader: FS, transparent: true, depthWrite: false, fog: !!fog,
        blending: additive ? T.AdditiveBlending : T.NormalBlending });
      this.pts = new T.Points(g, m); this.pts.frustumCulled = false; this.pts.renderOrder = additive ? 3 : 2; this.g = g;
      this.P = []; // live particles
    }
    add(p) { if (this.P.length >= this.n) this.P.shift(); this.P.push(p); }
    update(dt, wind) {
      const P = this.P; let w = 0;
      for (let i = 0; i < P.length; i++) {
        const p = P[i]; p.life -= dt; if (p.life <= 0) continue;
        const k = 1 - p.life / p.max; // 0..1
        p.vy += (p.g || 0) * dt; const dr = Math.pow(p.drag || 1, dt * 60);
        p.vx = p.vx * dr + wind.x * (p.wind || 0) * dt; p.vz = p.vz * dr + wind.z * (p.wind || 0) * dt; p.vy *= dr;
        if (p.wob) { p.vx += Math.sin(p.ph + p.life * 9) * p.wob * dt; }
        p.x += p.vx * dt; p.y += p.vy * dt; p.z += p.vz * dt; p.r += (p.vr || 0) * dt;
        const j = w * 3; this.pos[j] = p.x; this.pos[j + 1] = p.y; this.pos[j + 2] = p.z;
        const c0 = p.c0, c1 = p.c1 || c0;
        this.col[j] = c0[0] + (c1[0] - c0[0]) * k; this.col[j + 1] = c0[1] + (c1[1] - c0[1]) * k; this.col[j + 2] = c0[2] + (c1[2] - c0[2]) * k;
        const fin = p.fin || 0.15, a = (k < fin ? k / fin : 1) * (1 - Math.pow(k, p.fo || 1.6));
        this.al[w] = a * p.a; this.sz[w] = p.s0 + (p.s1 - p.s0) * Math.sqrt(k); this.ro[w] = p.r;
        P[w++] = p;
      }
      P.length = w;
      this.g.setDrawRange(0, w);
      for (const k of ["position", "pcol", "alpha", "size", "rot"]) this.g.attributes[k].needsUpdate = true;
    }
  }

  // ---------- shader flames: camera-facing (cylindrical) noise flames, one instanced draw ----------
  // Static flames (houses, braziers, candles) are registered once; dynamic ones (torches, burning bodies) are re-sent every frame.
  // iPos = xyz + seed, iSize = width, height, intensity, lean (how much the wind bends it)
  const FLAME_VS = `attribute vec4 iPos; attribute vec4 iSize; uniform float t; uniform vec3 wind; uniform float gust;
    varying vec2 vUv; varying float vSeed; varying float vInt; varying float vFog;
    uniform float layers;
    void main(){ vUv=uv; float ly=position.z; vSeed=fract(iPos.w+ly*.371); vInt=iSize.z*(layers>1.?(ly<.5?.62:.42):1.);
      vec3 camR=normalize(vec3(viewMatrix[0][0],viewMatrix[1][0],viewMatrix[2][0]));
      // volumetric look: crossed layers (rotated about Y, pushed fore/aft) with their own noise seeds -> parallax + depth as the camera moves
      vec3 camF=normalize(vec3(viewMatrix[0][2],0.,viewMatrix[2][2])); float an=ly<.5?0.:(ly<1.5?.85:-.85);
      camR=normalize(camR*cos(an)+cross(vec3(0.,1.,0.),camR)*sin(an)); float lw=ly<.5?1.:.82;
      float hy=position.y, ph=iPos.w*6.283;
      float sw=(sin(t*2.3+ph+hy*3.)*.09+sin(t*5.7+ph*1.7+hy*7.)*.045)*hy*hy;
      float lk=iSize.w*(.55+.75*gust)*(1.+.25*sin(t*1.7+ph));
      vec3 wp=iPos.xyz+camF*(ly<.5?0.:(ly<1.5?.18:-.18))*iSize.x+camR*((position.x+sw)*iSize.x*lw)+vec3(0.,hy*iSize.y*(ly<.5?1.:.9)*(1.-.18*lk*hy),0.)+wind*lk*pow(hy,1.7)*min(iSize.y,iSize.x*2.2);
      vec4 mv=viewMatrix*vec4(wp,1.); vFog=-mv.z; gl_Position=projectionMatrix*mv; }`;
  const FLAME_FS = `uniform float t; uniform vec3 fogColor; uniform float fogNear; uniform float fogFar; varying vec2 vUv; varying float vSeed; varying float vInt; varying float vFog;
    float h(vec2 p){ return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
    float n(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.-2.*f); return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y); }
    float fb(vec2 p){ float v=0.,a=.5; for(int i=0;i<4;i++){ v+=a*n(p); p=p*2.03+vec2(1.7,9.2); a*=.5; } return v; }
    void main(){
      vec2 uv=vUv; float y=uv.y; float tt=t*(1.0+fract(vSeed*7.1)*.45);
      float n1=fb(vec2(uv.x*2.6+vSeed*13., y*2.0-tt*2.1));
      float n2=fb(vec2(uv.x*5.5-vSeed*5.+n1*1.3, y*4.6-tt*3.9));
      float x=(uv.x-.5)*2.0; x+=(n1-.5)*1.7*y;
      float lobes=.6+.4*sin(uv.x*14.+vSeed*31.+n1*5.-tt*1.3);
      float w=mix(.97,.06,pow(y,.65));
      float body=1.-smoothstep(w*.2,w,abs(x));
      float tip=1.-smoothstep(.1,.95*(.7+.3*lobes),y+(n2-.5)*.85);
      float f=body*tip*smoothstep(0.,.3+.15*n1,y);
      f*=.3+1.25*n2;
      float wisp=smoothstep(.62,.8,n2)*smoothstep(.35,.7,y)*(1.-smoothstep(.7,1.,y))*(1.-smoothstep(.25,.9,abs(x)));
      float hot=smoothstep(.45,.12,y)*smoothstep(0.,.2,y)*body;
      f=smoothstep(.15,.85,f+hot*.22)+wisp*.45;
      vec3 c=mix(vec3(.32,.025,.0),vec3(.98,.3,.035),smoothstep(.0,.38,f));
      c=mix(c,vec3(1.,.6,.15),smoothstep(.42,.75,f)); c=mix(c,vec3(1.,.9,.62),smoothstep(.82,1.,f)*.75*(1.-y));
      float fogK=smoothstep(fogNear,fogFar*1.25,vFog);
      gl_FragColor=vec4(c*f*vInt*.85*(1.-fogK*.85),1.);
      if(f<.01) discard; }`;
  function makeFlames(n) {
    const L = window.QUAL && QUAL.P.tri ? 3 : 2; // flame layers (crossed sheets); low/med presets use 2
    const one = new T.PlaneGeometry(1, 1, 1, 6); one.translate(0, .5, 0);
    const pos = [], uvs = [], idx = []; const nv = one.attributes.position.count;
    for (let l = 0; l < L; l++) { for (let i = 0; i < nv; i++) { pos.push(one.attributes.position.getX(i), one.attributes.position.getY(i), l); uvs.push(one.attributes.uv.getX(i), one.attributes.uv.getY(i)); } for (let i = 0; i < one.index.count; i++) idx.push(one.index.getX(i) + l * nv); }
    const base = new T.BufferGeometry(); base.setAttribute("position", new T.Float32BufferAttribute(pos, 3)); base.setAttribute("uv", new T.Float32BufferAttribute(uvs, 2)); base.setIndex(idx);
    const g = new T.InstancedBufferGeometry(); g.index = base.index; g.setAttribute("position", base.attributes.position); g.setAttribute("uv", base.attributes.uv);
    const P = new Float32Array(n * 4), S = new Float32Array(n * 4);
    g.setAttribute("iPos", new T.InstancedBufferAttribute(P, 4).setUsage(T.DynamicDrawUsage)); g.setAttribute("iSize", new T.InstancedBufferAttribute(S, 4).setUsage(T.DynamicDrawUsage));
    g.instanceCount = 0;
    const m = new T.ShaderMaterial({ uniforms: { layers: { value: L }, t: { value: 0 }, wind: { value: new T.Vector3(.35, 0, -.15) }, gust: { value: .5 }, fogColor: { value: new T.Color(0x1c1630) }, fogNear: { value: 28 }, fogFar: { value: 150 } }, vertexShader: FLAME_VS, fragmentShader: FLAME_FS,
      transparent: true, depthWrite: false, blending: T.AdditiveBlending, side: T.DoubleSide });
    const mesh = new T.Mesh(g, m); mesh.frustumCulled = false; mesh.renderOrder = 4;
    return { mesh, g, P, S, n, stat: [], dyn: 0, m };
  }
  // static flame: returns a handle whose .on (0..1) can be changed later (e.g. shrine candles lighting)
  // o.lean: wind bend (0 candle .. .6 roof fire); o.grow: how much it breathes / swells with gusts
  FX.flame = function (x, y, z, w, h, inten = 1, o = {}) { const f = { x, y, z, w, h, i: inten, on: o.on == null ? 1 : o.on, seed: Math.random(), cull: o.cull || 80, lean: o.lean == null ? Math.min(.45, h * .12) : o.lean, grow: o.grow == null ? Math.min(.35, h * .07) : o.grow }; FX.FL.stat.push(f); return f; };
  // dynamic flame for this frame only
  FX.flameDyn = function (x, y, z, w, h, inten = 1, seed = .5, lean = .25) { const F = FX.FL; if (F.dyn >= 400) return; const q = F.dynL[F.dyn] || (F.dynL[F.dyn] = []); q[0] = x; q[1] = y; q[2] = z; q[3] = w; q[4] = h; q[5] = inten; q[6] = seed; q[7] = lean; F.dyn++; };
  FX.flamesUpdate = function (dt, cx, cz, px, pz) {
    const F = FX.FL; F.m.uniforms.t.value += dt; let k = 0; const P = F.P, S = F.S, tt = F.m.uniforms.t.value, g = FX.gust || .5;
    F.m.uniforms.gust.value = g; F.m.uniforms.wind.value.set(FX.wind.x * .32, 0, FX.wind.z * .32);
    if (window.W3 && W3.animU) { W3.animU.t.value = tt; W3.animU.g.value = g; }
    FX.burnUpdate(dt, px, pz);
    for (const f of F.stat) { if (f.on <= .01) continue; const d = Math.abs(f.x - px) + Math.abs(f.z - pz); if (d > f.cull * 1.3) continue; if (k >= F.n) break;
      const sd = f.seed * 40, br = 1 + f.grow * (Math.sin(tt * 1.1 + sd) * .6 + Math.sin(tt * 2.9 + sd * 1.7) * .4 + (g - .5) * 1.2);
      const fl = (.88 + .12 * Math.sin(tt * 9 + sd)) * br;
      P[k * 4] = f.x; P[k * 4 + 1] = f.y; P[k * 4 + 2] = f.z; P[k * 4 + 3] = f.seed * 10; S[k * 4] = f.w * (.85 + .15 * br); S[k * 4 + 1] = f.h * fl; S[k * 4 + 2] = f.i * f.on * (.8 + .2 * br); S[k * 4 + 3] = f.lean; k++; }
    for (let i = 0; i < F.dyn && k < F.n; i++) { const q = F.dynL[i]; P[k * 4] = q[0]; P[k * 4 + 1] = q[1]; P[k * 4 + 2] = q[2]; P[k * 4 + 3] = q[6] * 10; S[k * 4] = q[3]; S[k * 4 + 1] = q[4]; S[k * 4 + 2] = q[5]; S[k * 4 + 3] = q[7] == null ? .25 : q[7]; k++; }
    F.dyn = 0; F.g.instanceCount = k; F.g.attributes.iPos.needsUpdate = true; F.g.attributes.iSize.needsUpdate = true; F.count = k;
  };
  // light flicker (0.55..1.35) shared by the fire light pool: gusts swell every fire together, plus per-light crackle and flare-ups
  FX.flick = function (i) { const t = FX.T || 0, g = FX.gust || .5; return (.78 + .3 * g) * (.86 + .1 * Math.sin(t * 17 + i * 3) * Math.sin(t * 7.3 + i) + .07 * Math.sin(t * 31 + i * 5.1)) * (1 + .25 * Math.max(0, Math.sin(t * 1.9 + i * 2.3) - .7) * 3); };

  // ---------- burning houses: smoke columns lit from below, ember swarms, flare-ups, falling burning beams ----------
  let beamTex = null;
  function makeBeam() {
    if (!beamTex) { const c = document.createElement("canvas"); c.width = 64; c.height = 256; const g = c.getContext("2d"); g.fillStyle = "#000"; g.fillRect(0, 0, 64, 256);
      for (let i = 0; i < 40; i++) { g.strokeStyle = `rgba(255,${80 + Math.random() * 90 | 0},20,${.4 + Math.random() * .6})`; g.lineWidth = 1 + Math.random() * 3; g.beginPath(); let x = Math.random() * 64, y = Math.random() * 256; g.moveTo(x, y); for (let k = 0; k < 4; k++) { x += (Math.random() - .5) * 20; y += (Math.random() - .3) * 30; g.lineTo(x, y); } g.stroke(); }
      beamTex = new T.CanvasTexture(c); beamTex.colorSpace = T.SRGBColorSpace; }
    const m = new T.MeshLambertMaterial({ color: 0x1c130d, emissive: 0xff5a14, emissiveMap: beamTex, emissiveIntensity: 1.4 });
    const mesh = new T.Mesh(new T.BoxGeometry(.24, .24, 2.6), m); mesh.castShadow = false; mesh.visible = false; FX.scene.add(mesh); return mesh;
  }
  FX.beams = [];
  FX.dropBeam = function (x, y, z, vx, vz) {
    let b = FX.beams.find((q) => !q.live); if (!b) { if (FX.beams.length >= (MOB() ? 3 : 6)) return; b = { mesh: makeBeam() }; FX.beams.push(b); }
    Object.assign(b, { live: 1, x, y, z, vx, vy: 1.5, vz, rx: R() * 3, ry: R() * 6, rz: R() * 3, wx: (R() - .5) * 5, wz: (R() - .5) * 5, t: 0, ground: 0 });
    b.mesh.visible = true; b.mesh.material.emissiveIntensity = 1.6;
    FX.spark(x, y, z, 14, [1, .7, .3], 4); FX.flash(x, y, z, 0xff8a30, 22, .35, 16);
  };
  function updateBeams(dt) {
    for (const b of FX.beams) { if (!b.live) continue; b.t += dt;
      if (!b.ground) { b.vy -= 14 * dt; b.x += b.vx * dt; b.y += b.vy * dt; b.z += b.vz * dt; b.rx += b.wx * dt; b.rz += b.wz * dt;
        if (R() < dt * 30) FX.ember(b.x, b.y, b.z, { vy: -1 }); FX.flameDyn(b.x, b.y - .2, b.z, .9, 1.3, 1, b.ry, .5);
        const gy = (window.W3 && W3.groundH ? W3.groundH(b.x, b.z) : 0) + .14;
        if (b.y <= gy) { b.y = gy; b.ground = 1; b.t = 0; b.rx = Math.PI / 2; b.rz = 0; b.ry += (R() - .5) * 1.5;
          FX.spark(b.x, b.y + .2, b.z, MOB() ? 18 : 36, [1, .78, .35], 7); for (let i = 0; i < 5; i++) FX.puff(b.x + (R() - .5) * 2, b.y + .2, b.z + (R() - .5) * 2, { s: 1.2, life: 2.5, vy: 1.4, c0: [.35, .22, .14], c1: [.16, .13, .12], a: .5 });
          FX.flash(b.x, b.y + .6, b.z, 0xff7020, 46, .6, 22); for (let i = 0; i < 10; i++) FX.ember(b.x, b.y + .2, b.z, { vy: 2 }); if (window.AUD && AUD.on && AUD.shot) AUD.shot("snap" + (1 + (R() * 4 | 0)), .5, 0, .6 + R() * .2); else if (window.V3DBG && V3DBG.sfx) try { V3DBG.sfx("hit"); } catch (e) {} } }
      else { const k = b.t / 9; b.mesh.material.emissiveIntensity = 1.4 * Math.max(0, 1 - k) * (.75 + .25 * Math.sin(b.t * 11));
        if (k < .7) FX.flameDyn(b.x, b.y, b.z, 1.6 * (1 - k), .9 * (1 - k) + .2, .9, b.ry, .6);
        if (R() < dt * 5 * (1 - k)) FX.puff(b.x, b.y + .3, b.z, { s: .7, life: 3, vy: .8, c0: [.3, .17, .1], c1: [.18, .16, .16], a: .35 });
        if (k > 1) { b.y -= dt * .3; if (k > 1.3) { b.live = 0; b.mesh.visible = false; } } }
      b.mesh.position.set(b.x, b.y, b.z); b.mesh.rotation.set(b.rx, b.ry, b.rz); }
  }
  const MOB = () => !!window.V3MOBILE;
  FX.burnUpdate = function (dt, px, pz) {
    updateBeams(dt);
    const W = window.W3; if (!W || !W.burnHouses) return; const mob = MOB(), q = mob ? .5 : 1;
    // [AUDIO] thin grey wisps curling off the smouldering fallen timbers (world.js ruin) near the player
    if (W.smoulder) for (let i = 0; i < W.smoulder.length; i++) { const p = W.smoulder[i]; if (Math.abs(p[0] - px) + Math.abs(p[2] - pz) > 34 || R() > dt * 1.6 * q) continue; const l = 4 + R() * 2.5;
      FX.smoke.add({ x: p[0] + (R() - .5) * 1.4, y: p[1], z: p[2] + (R() - .5) * 1.4, vx: 0, vy: .45 + R() * .3, vz: 0, life: l, max: l, s0: .25, s1: 1.9, c0: [.5, .48, .46], c1: [.42, .41, .41], a: .22, r: R() * 6, vr: (R() - .5) * .8, drag: .99, wind: .9, wob: 1.2, ph: R() * 9, fin: .2, fo: 1.2 }); }
    for (const h of W.burnHouses) { const d = Math.hypot(h.x - px, h.z - pz); if (d > 85) continue;
      const near = d < 60 ? 1 : .4, rp = h.ridge, rt = h.rt;
      // thick rolling smoke column, lit orange from beneath, leaning downwind
      if (R() < dt * 9 * q * near) { const p = rp[(R() * rp.length) | 0]; const l = 8 + R() * 4;
        FX.smoke.add({ x: p[0] + (R() - .5) * 1.5, y: rt + .8, z: p[1] + (R() - .5) * 1.5, vx: (R() - .5) * .4, vy: 2.4 + R() * 1.2, vz: (R() - .5) * .4, life: l, max: l, s0: 2.2, s1: 9 + R() * 4,
          c0: [.62, .24, .07], c1: [.07, .06, .07], a: .62, r: R() * 6, vr: (R() - .5) * .35, drag: .985, wind: 1.5, fin: .06, fo: 1.3 }); }
      // volumetric glow: large faint additive blobs rolling along the burning roof
      if (d < 70 && R() < dt * 10 * q) { const p = rp[(R() * rp.length) | 0], l = .9 + R() * .6; FX.add.add({ x: p[0] + (R() - .5) * 2, y: rt - .5 + R(), z: p[1] + (R() - .5) * 2, vx: 0, vy: 1.6 + R(), vz: 0, life: l, max: l, s0: 4 + R() * 3, s1: 6.5, c0: [1, .45, .12], c1: [.6, .12, .02], a: .13, r: R() * 6, vr: .5, drag: .99, wind: 1.2, fin: .25, fo: 1.2 }); }
      // ember swarm streaming off the ridge
      if (d < 70) { const ne = dt * 22 * q * near; let n = Math.floor(ne) + (R() < ne % 1 ? 1 : 0); while (n--) { const p = rp[(R() * rp.length) | 0]; FX.ember(p[0] + (R() - .5) * 2, rt - .4 + R(), p[1] + (R() - .5) * 2, { vy: 2.5 + R() * 2.5 }); } }
      // fire licking out of burning windows with dark smoke rolling up the facade
      if (h.wins && d < 55 && R() < dt * 4 * q) { const w = h.wins[(R() * h.wins.length) | 0]; FX.puff(w.ox, w.y + .6, w.oz, { s: .9, life: 4, vy: 1.3, c0: [.45, .2, .07], c1: [.1, .09, .1], a: .45 }); }
      // flare-ups: a tongue of flame bursts through the roof for a moment
      h.fl = (h.fl || 0) - dt; if (h.fl <= 0 && d < 70) { h.fl = 1.5 + R() * 4; const p = rp[(R() * rp.length) | 0]; h.flare = { x: p[0], z: p[1], t: 0, s: .8 + R() * .7 }; if (d < 40) FX.flash(p[0], rt + 1, p[1], 0xff7a25, 26 * h.flare.s, .9, 30); }
      if (h.flare) { const f = h.flare; f.t += dt; const k = f.t / 1.1; if (k >= 1) h.flare = null; else { const e = Math.sin(k * Math.PI); FX.flameDyn(f.x, rt - .6, f.z, 2.4 * f.s * (.6 + .4 * e), 6.5 * f.s * e + .5, 1.2, f.x * .1, .55); if (R() < dt * 30) FX.ember(f.x, rt + 1.5 * e, f.z, { vy: 4 }); } }
      // burning beams break from the eaves and fall into the street
      h.bt = (h.bt == null ? 2 + R() * 6 : h.bt) - dt; if (h.bt <= 0) { h.bt = 5 + R() * 9; if (d < 38) { const a = (R() - .5) * (Math.max(h.W, h.D) - 1.5), fx = h.fx || 0, fz = h.fz || 1;
        const x = h.x + fx * (h.D / 2 + .4) + fz * a, z = h.z + fz * (h.D / 2 + .4) - fx * a; FX.dropBeam(x, h.top + .2, z, fx * (1.2 + R() * 1.5), fz * (1.2 + R() * 1.5)); } }
    }
  };
  const R = Math.random;
  FX.init = function (scene) {
    FX.scene = scene;
    FX.add = new Pool(5000, tex("flame"), true, false);
    FX.dot = new Pool(3000, tex("dot"), true, false);
    FX.smoke = new Pool(MOB() ? 2200 : 3800, tex("smoke"), false, true);
    for (const p of [FX.smoke, FX.add, FX.dot]) scene.add(p.pts);
    FX.wind = new T.Vector3(.9, 0, -.4); FX.wind0 = FX.wind.clone(); FX.T = 0; FX.gust = .5;
    FX.rings = []; FX.lights = [];
    FX.ringGeo = new T.RingGeometry(.86, 1, 64); FX.ringGeo.rotateX(-Math.PI / 2);
    FX.sources = []; // persistent emitters
    FX.FL = makeFlames(1600); FX.FL.dynL = []; scene.add(FX.FL.mesh);
  };
  FX.setScale = function (h, fov) { const s = h / (2 * Math.tan(fov * Math.PI / 360)); for (const p of [FX.add, FX.dot, FX.smoke]) p.u.scale.value = s; };
  // --- presets ---
  FX.fire = function (x, y, z, s = 1, o = {}) {
    FX.add.add({ x: x + (R() - .5) * .4 * s, y, z: z + (R() - .5) * .4 * s, vx: (R() - .5) * .5, vy: (1.4 + R() * 1.6) * Math.sqrt(s), vz: (R() - .5) * .5, life: .45 + R() * .5, max: .95,
      s0: (.38 + R() * .3) * s, s1: .06 * s, c0: o.c0 || [1, .72, .3], c1: o.c1 || [.7, .12, .02], a: o.a || .55, r: R() * 6, vr: (R() - .5) * 2, drag: .98, wind: .8, fin: .08, fo: 1.2 });
  };
  FX.Q = 1; // particle density from the quality governor (quality.js)
  FX.ember = function (x, y, z, o = {}) {
    if (FX.Q < 1 && R() > FX.Q) return;
    const l = 1.2 + R() * 1.8;
    FX.dot.add({ x, y, z, vx: (R() - .5) * 1.6 + (o.vx || 0), vy: 1.2 + R() * 2.4 + (o.vy || 0), vz: (R() - .5) * 1.6, life: l, max: l, s0: .09 + R() * .06, s1: .02,
      c0: o.c || [1, .7, .25], c1: [1, .25, .05], a: 1, r: 0, g: -.3, drag: .985, wind: 1.6, wob: 3, ph: R() * 9, fin: .02, fo: 2 });
  };
  FX.puff = function (x, y, z, o = {}) { // smoke
    if (FX.Q < 1 && R() > FX.Q) return;
    const l = (o.life || 3.5) * (.7 + R() * .6), s = (o.s || 1) * (FX.Q < 1 ? 1 + (1 - FX.Q) * .5 : 1);
    FX.smoke.add({ x: x + (R() - .5) * .3 * s, y, z: z + (R() - .5) * .3 * s, vx: (R() - .5) * .4 + (o.vx || 0), vy: (o.vy != null ? o.vy : .9) * (.6 + R() * .8), vz: (R() - .5) * .4 + (o.vz || 0),
      life: l, max: l, s0: (o.s0 || .6) * s, s1: (o.s1 || 3.2) * s, c0: o.c0 || [.3, .27, .25], c1: o.c1 || [.46, .44, .43], a: (o.a || .5) * .8, r: R() * 6, vr: (R() - .5) * .6,
      drag: o.drag || .992, wind: o.wind != null ? o.wind : 1, fin: .12, fo: 1.4 });
  };
  FX.spark = function (x, y, z, n = 10, c = [1, .85, .5], sp = 6) {
    for (let i = 0; i < n; i++) { const a = R() * 6.283, e = (R() - .3) * 2; const l = .25 + R() * .35;
      FX.dot.add({ x, y, z, vx: Math.cos(a) * sp * R(), vy: e * sp * .7 + 2, vz: Math.sin(a) * sp * R(), life: l, max: l, s0: .14, s1: .03, c0: c, c1: [c[0] * .8, c[1] * .4, c[2] * .2], a: 1, r: 0, g: -16, drag: .95, fin: .01, fo: 1 }); }
  };
  FX.holy = function (x, y, z, n = 12, sp = 2.5, c = [1, .86, .45]) {
    for (let i = 0; i < n; i++) { const a = R() * 6.283; const l = .6 + R() * .7;
      FX.dot.add({ x: x + (R() - .5) * .3, y: y + (R() - .5) * .5, z: z + (R() - .5) * .3, vx: Math.cos(a) * sp * R(), vy: R() * sp + .6, vz: Math.sin(a) * sp * R(), life: l, max: l, s0: .22, s1: .04, c0: c, c1: [1, 1, .9], a: 1, r: 0, g: .4, drag: .95, fin: .05, fo: 1.2 }); }
  };
  FX.dust = function (x, y, z, n = 8, sp = 2, c = [.42, .36, .3]) {
    for (let i = 0; i < n; i++) { const a = R() * 6.283; const l = .7 + R() * .6;
      FX.smoke.add({ x, y: y + .1, z, vx: Math.cos(a) * sp * (.4 + R()), vy: .3 + R() * .8, vz: Math.sin(a) * sp * (.4 + R()), life: l, max: l, s0: .4, s1: 1.6, c0: c, c1: c, a: .55, r: R() * 6, vr: 1, drag: .94, wind: .3, fin: .05, fo: 1.5 }); }
  };
  FX.ringPool = []; // [anim] freeze fix: ring materials are pooled; disposing the last one released its shader program, so every next ring recompiled it (~30-50 ms hitch)
  FX.ring = function (x, y, z, r, col, dur = .45, o = {}) {
    const m = FX.ringPool.pop() || new T.MeshBasicMaterial({ transparent: true, blending: T.AdditiveBlending, depthWrite: false, side: T.DoubleSide });
    m.color.set(col); m.opacity = o.op || .9;
    const mesh = new T.Mesh(FX.ringGeo, m); mesh.position.set(x, y + .06, z); FX.scene.add(mesh);
    FX.rings.push({ mesh, r, t: 0, dur, r0: o.r0 || .2 });
  };
  // pooled point lights for transient flashes
  FX.flash = function (x, y, z, col, inten, dur, dist = 14) { FX.lights.push({ x, y, z, col: new T.Color(col), i: inten, t: 0, dur, dist }); };
  FX.update = function (dt) {
    // wind gusts: slow swell + quicker buffets; flames lean and swell, smoke and embers are blown further
    FX.T += dt; const t = FX.T; FX.gust = Math.max(0, Math.min(1, .45 + .3 * Math.sin(t * .29) + .22 * Math.sin(t * 1.07 + 2) * Math.sin(t * .53) + .1 * Math.sin(t * 2.9)));
    const gk = .45 + 1.25 * FX.gust; FX.wind.set(FX.wind0.x * gk, 0, FX.wind0.z * gk);
    FX.add.update(dt, FX.wind); FX.dot.update(dt, FX.wind); FX.smoke.update(dt, FX.wind);
    for (let i = FX.rings.length - 1; i >= 0; i--) { const r = FX.rings[i]; r.t += dt; const k = r.t / r.dur;
      if (k >= 1) { FX.scene.remove(r.mesh); FX.ringPool.push(r.mesh.material); FX.rings.splice(i, 1); continue; }
      const rad = r.r0 + (r.r - r.r0) * (1 - Math.pow(1 - k, 3)); r.mesh.scale.set(rad, 1, rad); r.mesh.material.opacity = (1 - k) * .9; }
    for (let i = FX.lights.length - 1; i >= 0; i--) { const l = FX.lights[i]; l.t += dt; if (l.t > l.dur) FX.lights.splice(i, 1); }
  };
  window.FX = FX;
})();
