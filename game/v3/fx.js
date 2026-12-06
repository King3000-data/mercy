// MERCY 2.5D — particle effects (fire, smoke, embers, holy light, dust), shock rings and pooled fire lights.
(function () {
  "use strict";
  const T = THREE;
  const FX = {};
  function tex(kind) {
    const c = document.createElement("canvas"); c.width = c.height = 64; const g = c.getContext("2d");
    if (kind === "smoke") {
      for (let i = 0; i < 46; i++) {
        const a = Math.random() * 6.283, rr = Math.random() * 14, x = 32 + Math.cos(a) * rr, y = 32 + Math.sin(a) * rr, r = 5 + Math.random() * 11;
        const gr = g.createRadialGradient(x, y, 0, x, y, r); gr.addColorStop(0, "rgba(255,255,255,.22)"); gr.addColorStop(.6, "rgba(255,255,255,.08)"); gr.addColorStop(1, "rgba(255,255,255,0)");
        g.fillStyle = gr; g.fillRect(0, 0, 64, 64);
      }
      const m = g.createRadialGradient(32, 32, 10, 32, 32, 32); m.addColorStop(0, "rgba(0,0,0,0)"); m.addColorStop(1, "rgba(0,0,0,1)"); g.globalCompositeOperation = "destination-out"; g.fillStyle = m; g.fillRect(0, 0, 64, 64); g.globalCompositeOperation = "source-over";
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
    varying float vA; varying vec3 vC; varying float vR; uniform float scale;
    #include <fog_pars_vertex>
    void main(){ vA=alpha; vC=pcol; vR=rot; vec4 mvPosition=modelViewMatrix*vec4(position,1.);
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
      this.u = T.UniformsUtils.merge([T.UniformsLib.fog, { map: { value: map }, scale: { value: 500 } }]); this.u.map.value = map;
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
  const FLAME_VS = `attribute vec4 iPos; attribute vec4 iSize; varying vec2 vUv; varying float vSeed; varying float vInt; varying float vFog;
    void main(){ vUv=uv; vSeed=iPos.w; vInt=iSize.z;
      vec3 camR=normalize(vec3(viewMatrix[0][0],viewMatrix[1][0],viewMatrix[2][0]));
      float sway=sin(iSize.w+position.y*2.0)*0.0;
      vec3 wp=iPos.xyz+camR*(position.x*iSize.x)+vec3(0.,1.,0.)*(position.y*iSize.y);
      vec4 mv=viewMatrix*vec4(wp,1.); vFog=-mv.z; gl_Position=projectionMatrix*mv; }`;
  const FLAME_FS = `uniform float t; uniform vec3 fogColor; uniform float fogNear; uniform float fogFar; varying vec2 vUv; varying float vSeed; varying float vInt; varying float vFog;
    float h(vec2 p){ return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
    float n(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.-2.*f); return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y); }
    float fb(vec2 p){ float v=0.,a=.5; for(int i=0;i<4;i++){ v+=a*n(p); p=p*2.03+vec2(1.7,9.2); a*=.5; } return v; }
    void main(){
      vec2 uv=vUv; float y=uv.y; float tt=t*(1.0+fract(vSeed*7.1)*.5);
      float n1=fb(vec2(uv.x*2.2+vSeed*13., y*1.8-tt*1.9));
      float n2=fb(vec2(uv.x*5.0-vSeed*5., y*4.2-tt*3.6));
      float x=(uv.x-.5)*2.0; x+=(n1-.5)*1.4*y;
      float w=mix(.95,.05,pow(y,.6));
      float body=1.-smoothstep(w*.25,w,abs(x));
      float tip=1.-smoothstep(.15,.9,y+(n2-.5)*.9);
      float f=body*tip*smoothstep(0.,.12,y);
      f*=.4+1.1*n2;
      f=smoothstep(.18,.9,f);
      vec3 c=mix(vec3(.45,.05,.0),vec3(.95,.32,.04),smoothstep(.0,.4,f));
      c=mix(c,vec3(1.,.62,.18),smoothstep(.45,.8,f)); c=mix(c,vec3(1.,.85,.5),smoothstep(.9,1.,f)*.6);
      float fogK=smoothstep(fogNear,fogFar*1.25,vFog);
      gl_FragColor=vec4(c*f*vInt*.8*(1.-fogK*.85),1.);
      if(f<.01) discard; }`;
  function makeFlames(n) {
    const base = new T.PlaneGeometry(1, 1); base.translate(0, .5, 0);
    const g = new T.InstancedBufferGeometry(); g.index = base.index; g.setAttribute("position", base.attributes.position); g.setAttribute("uv", base.attributes.uv);
    const P = new Float32Array(n * 4), S = new Float32Array(n * 4);
    g.setAttribute("iPos", new T.InstancedBufferAttribute(P, 4).setUsage(T.DynamicDrawUsage)); g.setAttribute("iSize", new T.InstancedBufferAttribute(S, 4).setUsage(T.DynamicDrawUsage));
    g.instanceCount = 0;
    const m = new T.ShaderMaterial({ uniforms: { t: { value: 0 }, fogColor: { value: new T.Color(0x1c1630) }, fogNear: { value: 28 }, fogFar: { value: 150 } }, vertexShader: FLAME_VS, fragmentShader: FLAME_FS,
      transparent: true, depthWrite: false, blending: T.AdditiveBlending, side: T.DoubleSide });
    const mesh = new T.Mesh(g, m); mesh.frustumCulled = false; mesh.renderOrder = 4;
    return { mesh, g, P, S, n, stat: [], dyn: 0, m };
  }
  // static flame: returns a handle whose .on (0..1) can be changed later (e.g. shrine candles lighting)
  FX.flame = function (x, y, z, w, h, inten = 1, o = {}) { const f = { x, y, z, w, h, i: inten, on: o.on == null ? 1 : o.on, seed: Math.random(), cull: o.cull || 80 }; FX.FL.stat.push(f); return f; };
  // dynamic flame for this frame only
  FX.flameDyn = function (x, y, z, w, h, inten = 1, seed = .5) { const F = FX.FL; if (F.dyn >= 400) return; F.dynL[F.dyn++] = [x, y, z, w, h, inten, seed]; };
  FX.flamesUpdate = function (dt, cx, cz, px, pz) {
    const F = FX.FL; F.m.uniforms.t.value += dt; let k = 0; const P = F.P, S = F.S;
    for (const f of F.stat) { if (f.on <= .01) continue; const d = Math.abs(f.x - px) + Math.abs(f.z - pz); if (d > f.cull * 1.3) continue; if (k >= F.n) break;
      const fl = .85 + .15 * Math.sin(F.m.uniforms.t.value * 9 + f.seed * 40);
      P[k * 4] = f.x; P[k * 4 + 1] = f.y; P[k * 4 + 2] = f.z; P[k * 4 + 3] = f.seed * 10; S[k * 4] = f.w; S[k * 4 + 1] = f.h * fl; S[k * 4 + 2] = f.i * f.on; S[k * 4 + 3] = 0; k++; }
    for (let i = 0; i < F.dyn && k < F.n; i++) { const q = F.dynL[i]; P[k * 4] = q[0]; P[k * 4 + 1] = q[1]; P[k * 4 + 2] = q[2]; P[k * 4 + 3] = q[6] * 10; S[k * 4] = q[3]; S[k * 4 + 1] = q[4]; S[k * 4 + 2] = q[5]; S[k * 4 + 3] = 0; k++; }
    F.dyn = 0; F.g.instanceCount = k; F.g.attributes.iPos.needsUpdate = true; F.g.attributes.iSize.needsUpdate = true; F.count = k;
  };
  const R = Math.random;
  FX.init = function (scene) {
    FX.scene = scene;
    FX.add = new Pool(5000, tex("flame"), true, false);
    FX.dot = new Pool(3000, tex("dot"), true, false);
    FX.smoke = new Pool(3500, tex("smoke"), false, true);
    for (const p of [FX.smoke, FX.add, FX.dot]) scene.add(p.pts);
    FX.wind = new T.Vector3(.9, 0, -.4);
    FX.rings = []; FX.lights = [];
    FX.ringGeo = new T.RingGeometry(.86, 1, 64); FX.ringGeo.rotateX(-Math.PI / 2);
    FX.sources = []; // persistent emitters
    FX.FL = makeFlames(1400); FX.FL.dynL = []; scene.add(FX.FL.mesh);
  };
  FX.setScale = function (h, fov) { const s = h / (2 * Math.tan(fov * Math.PI / 360)); for (const p of [FX.add, FX.dot, FX.smoke]) p.u.scale.value = s; };
  // --- presets ---
  FX.fire = function (x, y, z, s = 1, o = {}) {
    FX.add.add({ x: x + (R() - .5) * .4 * s, y, z: z + (R() - .5) * .4 * s, vx: (R() - .5) * .5, vy: (1.4 + R() * 1.6) * Math.sqrt(s), vz: (R() - .5) * .5, life: .45 + R() * .5, max: .95,
      s0: (.38 + R() * .3) * s, s1: .06 * s, c0: o.c0 || [1, .72, .3], c1: o.c1 || [.7, .12, .02], a: o.a || .55, r: R() * 6, vr: (R() - .5) * 2, drag: .98, wind: .8, fin: .08, fo: 1.2 });
  };
  FX.ember = function (x, y, z, o = {}) {
    const l = 1.2 + R() * 1.8;
    FX.dot.add({ x, y, z, vx: (R() - .5) * 1.6 + (o.vx || 0), vy: 1.2 + R() * 2.4 + (o.vy || 0), vz: (R() - .5) * 1.6, life: l, max: l, s0: .09 + R() * .06, s1: .02,
      c0: o.c || [1, .7, .25], c1: [1, .25, .05], a: 1, r: 0, g: -.3, drag: .985, wind: 1.6, wob: 3, ph: R() * 9, fin: .02, fo: 2 });
  };
  FX.puff = function (x, y, z, o = {}) { // smoke
    const l = (o.life || 3.5) * (.7 + R() * .6), s = o.s || 1;
    FX.smoke.add({ x: x + (R() - .5) * .3 * s, y, z: z + (R() - .5) * .3 * s, vx: (R() - .5) * .4 + (o.vx || 0), vy: (o.vy != null ? o.vy : .9) * (.6 + R() * .8), vz: (R() - .5) * .4 + (o.vz || 0),
      life: l, max: l, s0: (o.s0 || .6) * s, s1: (o.s1 || 3.2) * s, c0: o.c0 || [.13, .11, .11], c1: o.c1 || [.32, .29, .3], a: o.a || .5, r: R() * 6, vr: (R() - .5) * .6,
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
  FX.ring = function (x, y, z, r, col, dur = .45, o = {}) {
    const m = new T.MeshBasicMaterial({ color: col, transparent: true, opacity: o.op || .9, blending: T.AdditiveBlending, depthWrite: false, side: T.DoubleSide });
    const mesh = new T.Mesh(FX.ringGeo, m); mesh.position.set(x, y + .06, z); FX.scene.add(mesh);
    FX.rings.push({ mesh, r, t: 0, dur, r0: o.r0 || .2 });
  };
  // pooled point lights for transient flashes
  FX.flash = function (x, y, z, col, inten, dur, dist = 14) { FX.lights.push({ x, y, z, col: new T.Color(col), i: inten, t: 0, dur, dist }); };
  FX.update = function (dt) {
    FX.add.update(dt, FX.wind); FX.dot.update(dt, FX.wind); FX.smoke.update(dt, FX.wind);
    for (let i = FX.rings.length - 1; i >= 0; i--) { const r = FX.rings[i]; r.t += dt; const k = r.t / r.dur;
      if (k >= 1) { FX.scene.remove(r.mesh); r.mesh.material.dispose(); FX.rings.splice(i, 1); continue; }
      const rad = r.r0 + (r.r - r.r0) * (1 - Math.pow(1 - k, 3)); r.mesh.scale.set(rad, 1, rad); r.mesh.material.opacity = (1 - k) * .9; }
    for (let i = FX.lights.length - 1; i >= 0; i--) { const l = FX.lights[i]; l.t += dt; if (l.t > l.dur) FX.lights.splice(i, 1); }
  };
  window.FX = FX;
})();
