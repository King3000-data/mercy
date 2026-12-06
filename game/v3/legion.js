// MERCY 2.5D — LEGION ("My name is Legion: for we are many", Mark 5:9). A towering, fused mass of wet flesh:
// dozens of eyeballs set in lidded sockets that track Elias and blink out of step, long organic arms (smooth tapered
// tubes with biceps, elbows, forearms and wrists, rebuilt every frame as one mesh) ending in knuckled, jointed hands
// that grope, reach and clutch, mouths that gape and groan, and billowing dark smoke pouring off it and pooling on
// the floor, lit red from below by its own glow, with embers. All procedural, shared materials, no per-frame allocation.
// API (church.js): L = LEGION.build(parent, G) -> { g, anim:{play(n)}, ext:1 }; LEGION.update(L, dt, A, w)
//   A = 0..1 presence (fade/scale), w = world position from wpos().
//   L.anim.play(n): "Spell_Simple_Shoot"/"Attack"/"Grab" = the lash/grab (anticipation .25 s -> strike -> recovery),
//   "Slam" = arms rear up and hammer the floor, "Spit" = the mouths retch a gout of smoke and embers, "Hit" = flinch.
// Weak point: the eyes. LEGION.hitEye(L, worldPoint, r) bursts the nearest open eye in range (returns true);
// L.eyesLeft counts the living eyes. LEGION.dispose(L).
(function () {
  "use strict";
  const LEGION = window.LEGION = {};
  const T = THREE, rnd = Math.random;
  const MOB = () => !!(window.VCHAR && VCHAR.MOBILE);
  const PART = () => (window.QUAL ? (QUAL.particles || 1) : 1);
  const v1 = new T.Vector3(), v2 = new T.Vector3(), v3 = new T.Vector3(), v4 = new T.Vector3(), v5 = new T.Vector3(), up = new T.Vector3(0, 1, 0);
  const m4 = new T.Matrix4(), q1 = new T.Quaternion(), q2 = new T.Quaternion(), s1 = new T.Vector3(), inv = new T.Matrix4(), e1 = new T.Euler();
  const sstep = (a, b, x) => { const t = Math.min(1, Math.max(0, (x - a) / (b - a))); return t * t * (3 - 2 * t); };
  const easeO = (x) => 1 - (1 - x) * (1 - x) * (1 - x), easeIO = (x) => x < .5 ? 4 * x * x * x : 1 - Math.pow(-2 * x + 2, 3) / 2;

  // cheap smooth 3D value noise (deterministic), for the lumpy surface
  function hash(x, y, z) { const s = Math.sin(x * 127.1 + y * 311.7 + z * 74.7) * 43758.5453; return s - Math.floor(s); }
  function noise(x, y, z) { const ix = Math.floor(x), iy = Math.floor(y), iz = Math.floor(z), fx = x - ix, fy = y - iy, fz = z - iz, u = fx * fx * (3 - 2 * fx), v = fy * fy * (3 - 2 * fy), w = fz * fz * (3 - 2 * fz);
    const L = (a, b, t) => a + (b - a) * t, h = (a, b, c) => hash(ix + a, iy + b, iz + c);
    return L(L(L(h(0, 0, 0), h(1, 0, 0), u), L(h(0, 1, 0), h(1, 1, 0), u), v), L(L(h(0, 0, 1), h(1, 0, 1), u), L(h(0, 1, 1), h(1, 1, 1), u), v), w); }
  // the fused mass: overlapping blobs (several bodies melted together), each a displaced sphere
  const BLOBS = [[0, 2.2, 0, 2.3, 2.6, 1.7], [-1.5, 4.4, -.2, 1.7, 1.9, 1.4], [1.4, 4.9, -.3, 1.6, 1.8, 1.3], [0, 6.6, -.4, 1.5, 1.4, 1.2], [-2.3, 1.4, .1, 1.2, 1.5, 1.1], [2.3, 1.7, 0, 1.3, 1.6, 1.1], [.2, .5, .5, 1.9, 1.0, 1.4]];
  function surf(b, d, out) { const n = noise(d.x * 2.1 + b[0] * 3, d.y * 2.1 + b[1], d.z * 2.1) * .5 + noise(d.x * 4.3, d.y * 4.3 + b[1], d.z * 4.3) * .12 + noise(d.x * 9, d.y * 9, d.z * 9 + b[0]) * .025;
    const k = .84 + n; return out.set(b[0] + d.x * b[3] * k, b[1] + d.y * b[4] * k, b[2] + d.z * b[5] * k); }
  // ellipsoid distance of a point to blob c (1 = on its rest surface)
  const qd = (c, x, y, z) => Math.hypot((x - c[0]) / c[3], (y - c[1]) / c[4], (z - c[2]) / c[5]);
  function bodyGeo(seg) { const P = [], C = [], U = [], I = []; let base = 0;
    for (let bi = 0; bi < BLOBS.length; bi++) { const b = BLOBS[bi], g = new T.SphereGeometry(1, seg, Math.round(seg * .7)); const p = g.attributes.position, uv = g.attributes.uv;
      for (let i = 0; i < p.count; i++) { v1.set(p.getX(i), p.getY(i), p.getZ(i)); surf(b, v1, v2); P.push(v2.x, v2.y, v2.z); U.push(uv.getX(i) * 3, uv.getY(i) * 2);
        // crevices where the melted bodies meet go dark and livid (baked ambient occlusion), lower parts bruised
        let qm = 9; for (let ci = 0; ci < BLOBS.length; ci++) if (ci !== bi) qm = Math.min(qm, qd(BLOBS[ci], v2.x, v2.y, v2.z) / .95);
        const ao = .28 + .72 * sstep(.95, 1.45, qm), patch = noise(v2.x * .8 + 7, v2.y * .8, v2.z * .8), low = .78 + .22 * sstep(-.2, 3, v2.y);
        C.push(ao * low * (.9 + .25 * patch), ao * low * (.82 - .2 * patch), ao * low * (.86 - .1 * patch)); }
      for (let i = 0; i < g.index.count; i++) I.push(g.index.getX(i) + base); base += p.count; g.dispose(); }
    const geo = new T.BufferGeometry(); geo.setAttribute("position", new T.Float32BufferAttribute(P, 3)); geo.setAttribute("color", new T.Float32BufferAttribute(C, 3)); geo.setAttribute("uv", new T.Float32BufferAttribute(U, 2)); geo.setIndex(I); geo.computeVertexNormals(); return geo; }
  // a point on the outermost skin: ray from outside toward the core (along -dir), first hit wins
  const RC = new T.Raycaster(); let BODY = null; const CORE = new T.Vector3(0, 3.2, 0);
  function skinPoint(dir, out, nrm) { if (BODY) { RC.set(v3.copy(CORE).addScaledVector(dir, 20), v4.copy(dir).negate()); const h = RC.intersectObject(BODY, false)[0];
      if (h) { out.copy(h.point); nrm.copy(h.face.normal); return out; } }
    let best = -1e9; for (const b of BLOBS) { surf(b, dir, v3); const s = v3.dot(dir); if (s > best) { best = s; out.copy(v3); nrm.copy(v3).sub(v4.set(b[0], b[1], b[2])).normalize(); } } return out; }

  // wet, veined flesh: canvas texture (vein network on livid red-grey skin), the same canvas as a bump map so veins stand
  // proud; clearcoat for the wet sheen; a red subsurface rim (light bleeding through thin flesh at grazing angles)
  function fleshTex() { const c = document.createElement("canvas"); c.width = c.height = 512; const g = c.getContext("2d"); g.scale(2, 2);
    g.fillStyle = "#6a3434"; g.fillRect(0, 0, 256, 256);
    for (let i = 0; i < 900; i++) { const r = 2 + rnd() * 14; g.fillStyle = `rgba(${90 + rnd() * 60 | 0},${30 + rnd() * 30 | 0},${35 + rnd() * 25 | 0},${.05 + rnd() * .12})`; g.beginPath(); g.arc(rnd() * 256, rnd() * 256, r, 0, 7); g.fill(); }
    const vein = (x, y, a, w, n) => { g.beginPath(); g.moveTo(x, y); for (let i = 0; i < n; i++) { a += (rnd() - .5) * .9; x += Math.cos(a) * 9; y += Math.sin(a) * 9; g.lineTo(x, y); if (rnd() < .15 && w > .8) vein(x, y, a + (rnd() < .5 ? 1 : -1), w * .6, n - i); } g.lineWidth = w; g.stroke(); };
    g.lineCap = "round"; g.lineJoin = "round";
    g.strokeStyle = "rgba(20,8,30,.55)"; for (let i = 0; i < 26; i++) vein(rnd() * 256, rnd() * 256, rnd() * 7, 2.2, 22);
    g.strokeStyle = "rgba(140,20,25,.45)"; for (let i = 0; i < 30; i++) vein(rnd() * 256, rnd() * 256, rnd() * 7, 1.3, 16);
    const t = new T.CanvasTexture(c); t.wrapS = t.wrapT = T.RepeatWrapping; t.colorSpace = T.SRGBColorSpace; t.anisotropy = 4; return t; }
  function fleshMat(U, tex, col, o = {}) { const m = new T.MeshPhysicalMaterial({ map: tex, bumpMap: tex, bumpScale: o.bump == null ? 3 : o.bump, color: col, roughness: .38, metalness: 0, clearcoat: .7, clearcoatRoughness: .28,
      emissive: 0x3a0c08, emissiveMap: tex, vertexColors: !!o.vc, transparent: true, opacity: 1 });
    m.onBeforeCompile = (sh) => { sh.uniforms.lt = U.t; sh.uniforms.lrim = U.rim;
      sh.vertexShader = "uniform float lt;\n" + sh.vertexShader.replace("#include <begin_vertex>", "#include <begin_vertex>\n transformed += normal * (sin(lt * 1.7 + position.y * 2.3 + position.x * 1.3) * " + (o.breath == null ? ".045" : o.breath) + " + sin(lt * 4.1 + position.x * 5.) * .012);");
      sh.fragmentShader = "uniform float lrim;\n" + sh.fragmentShader.replace("#include <emissivemap_fragment>", "#include <emissivemap_fragment>\n { float fr = 1. - abs(dot(normalize(normal), normalize(vViewPosition))); totalEmissiveRadiance += vec3(.55, .07, .04) * pow(fr, 2.2) * lrim; }"); };
    return m; }

  // eyeball: veined sclera, amber-red iris and pupil on local +Z (the lids are real geometry; the shader only darkens a burst eye)
  function eyeMat(U) { return new T.ShaderMaterial({ uniforms: { a: U.a, t: U.t },
    vertexShader: "attribute float blink; attribute float hue; varying vec3 vP; varying vec3 vN; varying float vB; varying float vH; varying vec3 vV;\n void main(){ vP=position; vB=blink; vH=hue; vec4 wp=modelMatrix*instanceMatrix*vec4(position,1.); vN=normalize(mat3(modelMatrix)*mat3(instanceMatrix)*normal); vV=normalize(cameraPosition-wp.xyz); gl_Position=projectionMatrix*viewMatrix*wp; }",
    fragmentShader: "uniform float a; uniform float t; varying vec3 vP; varying vec3 vN; varying float vB; varying float vH; varying vec3 vV;\n float h(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);} float n(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+1.),f.x),f.y);}\n" +
      "void main(){ vec3 p=normalize(vP); float ang=atan(p.y,p.x); float r=length(p.xy); float front=p.z;\n" +
      " float vn=n(vec2(ang*4.+vH*9.,front*6.))+.35*n(vec2(ang*11.,front*15.)); float vein=(1.-smoothstep(.0,.035,abs(vn-.68)))*smoothstep(.8,.1,front); vec3 scl=mix(vec3(.86,.8,.68), vec3(.6,.06,.05), clamp(vein*.95 + smoothstep(.2,-.9,front)*.75,0.,1.));\n" +
      " float ir=smoothstep(.46,.43,r)*step(0.,front); vec3 irc=mix(vec3(.55,.16,.03), vec3(.95,.55,.08), n(vec2(ang*10.,r*30.))*.7+.3*vH); irc*=1.-smoothstep(.3,.45,r)*.6;\n" +
      " float pu=smoothstep(.2,.17,r*(1.+.25*sin(t*3.+vH*20.)))*step(0.,front); vec3 c=mix(scl, irc, ir); c=mix(c, vec3(.01,0.,0.), pu);\n" +
      " c=mix(c, vec3(.18,.0,.0)*(.6+.4*n(vec2(ang*6.,front*8.))), vB);\n" +
      " vec3 L=normalize(vec3(.3,.6,.7)); float d=max(dot(vN,L),0.)*.7+.25; float under=max(-vN.y,0.)*.6; vec3 col=c*d + c*vec3(.9,.25,.08)*under; float sp=pow(max(dot(reflect(-L,vN),vV),0.),40.)*(1.-vB);\n" +
      " col+=sp*vec3(1.,.95,.85)*.9; col+=irc*ir*(1.-pu)*.35*(1.-vB); gl_FragColor=vec4(col, a); }",
    transparent: true }); }

  function mergeGeos(list) { const P = [], N = [], I = []; let base = 0;
    for (const [g, m] of list) { g.applyMatrix4(m); const p = g.attributes.position, nn = g.attributes.normal; for (let i = 0; i < p.count; i++) { P.push(p.getX(i), p.getY(i), p.getZ(i)); N.push(nn.getX(i), nn.getY(i), nn.getZ(i)); }
      if (g.index) for (let i = 0; i < g.index.count; i++) I.push(g.index.getX(i) + base); else for (let i = 0; i < p.count; i++) I.push(i + base); base += p.count; g.dispose(); }
    const out = new T.BufferGeometry(); out.setAttribute("position", new T.Float32BufferAttribute(P, 3)); out.setAttribute("normal", new T.Float32BufferAttribute(N, 3)); out.setIndex(I); return out; }
  // a long grasping hand built along +Y (wrist at 0), palm facing +Z: a rounded palm, four three-jointed capsule fingers
  // with knuckles and claw tips, and a two-jointed thumb. curl 0..1 bends every joint toward the palm (open / clutch morphs).
  function handGeo(curl, mob) { const L = [], rs = mob ? 6 : 9, cs = mob ? 2 : 3;
    L.push([new T.SphereGeometry(1, rs + 3, rs), new T.Matrix4().compose(v1.set(0, .11, 0), q1.identity(), s1.set(.105, .13, .048))]);
    L.push([new T.SphereGeometry(1, rs, rs - 2), new T.Matrix4().compose(v1.set(0, .01, -.005), q1.identity(), s1.set(.07, .06, .05))]);
    const fingers = [[-.066, .2, .05, .8], [-.022, .225, .015, 1], [.024, .222, -.015, .96], [.066, .195, -.06, .78]];
    for (const [x, y, splay, ln] of fingers) { const segs = [.095 * ln, .07 * ln, .055 * ln], rad = [.021, .018, .015]; let ang = .15 + curl * .25;
      const pos = new T.Vector3(x, y, .005), dir = new T.Vector3(Math.sin(splay), Math.cos(splay), 0);
      for (let k = 0; k < 3; k++) { // knuckle, then the phalanx along dir bent toward +Z (palm side) by the joint curl
        L.push([new T.SphereGeometry(rad[k] * 1.18, rs, rs - 3), new T.Matrix4().makeTranslation(pos.x, pos.y, pos.z)]);
        const bend = ang + curl * [.75, 1.0, .85][k]; const dd = new T.Vector3(dir.x * Math.cos(bend), dir.y * Math.cos(bend), Math.sin(bend)).normalize();
        q1.setFromUnitVectors(up, dd); const mid = pos.clone().addScaledVector(dd, segs[k] / 2);
        L.push([new T.CapsuleGeometry(rad[k], segs[k], cs, rs), new T.Matrix4().compose(mid, q1, s1.set(1, 1, 1))]); pos.addScaledVector(dd, segs[k]); ang = bend; }
      L.push([new T.ConeGeometry(.012, .035, rs - 2), new T.Matrix4().compose(pos, q1, s1.set(1, 1, 1))]); }
    { const pos = new T.Vector3(.09, .07, .03), segs = [.07, .055], rad = [.024, .02]; const dir = new T.Vector3(.75, .55, .35 + curl * .4).normalize();
      for (let k = 0; k < 2; k++) { L.push([new T.SphereGeometry(rad[k] * 1.15, rs, rs - 3), new T.Matrix4().makeTranslation(pos.x, pos.y, pos.z)]);
        dir.lerp(v2.set(-.3, .3, 1), .25 + curl * .45).normalize(); q1.setFromUnitVectors(up, dir);
        L.push([new T.CapsuleGeometry(rad[k], segs[k], cs, rs), new T.Matrix4().compose(pos.clone().addScaledVector(dir, segs[k] / 2), q1, s1.set(1, 1, 1))]); pos.addScaledVector(dir, segs[k]); } }
    return mergeGeos(L); }
  // a mouth: swollen lips, black gullet, ragged teeth (merged), opened by scaling Y
  function mouthGeo() { const L = [[new T.TorusGeometry(.32, .1, 10, 28), new T.Matrix4().makeScale(1, .55, 1)]];
    for (let i = 0; i < 13; i++) { const a = (i / 13) * Math.PI * 2, up2 = Math.sin(a) > 0; L.push([new T.ConeGeometry(.035, .14 + rnd() * .06, 6), new T.Matrix4().compose(v1.set(Math.cos(a) * .27, Math.sin(a) * .15, .03), q1.setFromEuler(e1.set(0, 0, up2 ? Math.PI : 0)), s1.set(1, 1, 1))]); }
    return mergeGeos(L); }
  // eyelid: a hemisphere shell (pole +Y) with a thick rolled rim at its edge; upper lid as is, lower lid mirrored
  function lidGeo(lower, mob) { const sh = new T.SphereGeometry(1.05, mob ? 16 : 24, mob ? 6 : 9, 0, Math.PI * 2, 0, Math.PI / 2), rim = new T.TorusGeometry(1.02, .085, mob ? 5 : 8, mob ? 16 : 28);
    const g = mergeGeos([[sh, new T.Matrix4()], [rim, new T.Matrix4().makeRotationX(Math.PI / 2)]]);
    if (lower) { g.scale(1, -1, 1); const ix = g.index.array; for (let i = 0; i < ix.length; i += 3) { const t = ix[i]; ix[i] = ix[i + 2]; ix[i + 2] = t; } const n = g.attributes.normal; for (let i = 0; i < n.count; i++) n.setY(i, -n.getY(i)); }
    return g; }

  // ---------------- billowing smoke: big soft camera-facing sprites, procedural fbm density, lit red from below ----------------
  function smokeSys(parent, n) {
    const geo = new T.InstancedBufferGeometry(); const base = new T.PlaneGeometry(1, 1); geo.index = base.index; geo.setAttribute("position", base.attributes.position); geo.setAttribute("uv", base.attributes.uv);
    const pos = new Float32Array(n * 3), dat = new Float32Array(n * 4); // dat: size, alpha, rot, heat
    const seeds = new Float32Array(n); for (let i = 0; i < n; i++) seeds[i] = rnd() * 50;
    const aP = new T.InstancedBufferAttribute(pos, 3), aD = new T.InstancedBufferAttribute(dat, 4), aS = new T.InstancedBufferAttribute(seeds, 1);
    aP.setUsage(T.DynamicDrawUsage); aD.setUsage(T.DynamicDrawUsage); geo.setAttribute("iP", aP); geo.setAttribute("iD", aD); geo.setAttribute("iS", aS); geo.instanceCount = n;
    const U = { t: { value: 0 }, cR: { value: new T.Vector3(1, 0, 0) }, cU: { value: new T.Vector3(0, 1, 0) }, floorY: { value: 0 }, glow: { value: new T.Color(1, .2, .05) } };
    const mat = new T.ShaderMaterial({ uniforms: U, transparent: true, depthWrite: false, fog: false,
      vertexShader: "attribute vec3 iP; attribute vec4 iD; attribute float iS; uniform vec3 cR; uniform vec3 cU; varying vec2 vU; varying float vA; varying float vH; varying float vS; varying float vY;\n" +
        "void main(){ float c=cos(iD.z), s=sin(iD.z); vec2 q=vec2(c*position.x-s*position.y, s*position.x+c*position.y)*iD.x; vec3 wp=iP+cR*q.x+cU*q.y; vY=wp.y; vU=uv; vA=iD.y; vH=iD.w; vS=iS;\n" +
        " vec4 mv=viewMatrix*vec4(wp,1.); vA*=smoothstep(.6, 2.6, -mv.z); gl_Position=projectionMatrix*mv; }",
      fragmentShader: "uniform float t; uniform float floorY; uniform vec3 glow; varying vec2 vU; varying float vA; varying float vH; varying float vS; varying float vY;\n" +
        "float h(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);} float n(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+1.),f.x),f.y);}\n" +
        "float fbm(vec2 p){float a=.5,r=0.;for(int i=0;i<4;i++){r+=a*n(p);p=p*2.03+vec2(1.7,9.2);a*=.5;}return r;}\n" +
        "void main(){ if(vA<.004) discard; vec2 p=vU-.5; float r=length(p)*2.; vec2 w=vec2(fbm(vU*2.3+vS+t*.07), fbm(vU*2.3-vS+t*.05)); float d=fbm(vU*3.+w*1.6+vS*.37);\n" +
        " float dens=smoothstep(.32,.78, d*1.25*(1.-smoothstep(.35,1.,r))+ (1.-r)*.25); dens*=1.-smoothstep(.8,1.,r);\n" +
        " float lit=vH*(.35+.9*(1.-vU.y))*(1.-dens*.55); float edge=smoothstep(.05,.3,dens)*(1.-smoothstep(.35,.75,dens)); vec3 col=vec3(.05,.028,.032)*(.6+.8*d) + glow*lit*.9 + glow*(.12+vH)*edge*.3*smoothstep(.35,.75,d);\n" +
        " float a=min(1.,dens*1.25)*vA*smoothstep(floorY-.6, floorY+.2, vY); if(a<.004) discard; gl_FragColor=vec4(col,a); }" });
    const mesh = new T.Mesh(geo, mat); mesh.frustumCulled = false; mesh.renderOrder = 6; mesh.matrixAutoUpdate = false; mesh.matrixWorldAutoUpdate = false; parent.add(mesh); // world-space particles: identity world matrix, hidden with Legion
    const S = { mesh, n, U, aP, aD, pos, dat, p: [] };
    for (let i = 0; i < n; i++) S.p.push({ live: 0, x: 0, y: 0, z: 0, vx: 0, vy: 0, vz: 0, age: 0, life: 1, s0: 1, s1: 3, rot: 0, vr: 0, a: .6, kind: 0, sd: rnd() * 9 });
    return S; }

  LEGION.build = function (parent, G) {
    const mob = MOB(), U = { t: { value: 0 }, a: { value: 0 }, rim: { value: 1 } }, tex = fleshTex();
    const L = { ext: 1, g: new T.Group(), t: 0, A: 0, U, groanT: 2, mats: [], atk: -1, atkK: "", hitT: 0, eyesLeft: 0, spawnAcc: 0 }; parent.add(L.g); L.g.visible = false;
    const flesh = fleshMat(U, tex, 0xd08c84, { vc: 1 }), armM = fleshMat(U, tex, 0xd89a90, { breath: ".012", bump: 2 }), handM = fleshMat(U, tex, 0xcf8f86, { breath: "0.", bump: 1.2 }), lidM = fleshMat(U, tex, 0xb87068, { breath: "0.", bump: 1 });
    const mouthM = new T.MeshStandardMaterial({ color: 0x3a0808, roughness: .25, emissive: 0x200000, transparent: true });
    L.mats.push(flesh, armM, handM, lidM, mouthM);
    const body = new T.Mesh(bodyGeo(mob ? 36 : 64), flesh); body.castShadow = false; body.receiveShadow = false; body.renderOrder = 1; L.g.add(body); L.body = body; body.updateMatrixWorld(true); BODY = body; body.matrixWorld.identity();
    // ---- eyes in lidded sockets: the eye turns inside a socket that stays fixed to the skin
    const NE = mob ? 26 : 46, eg = new T.SphereGeometry(1, mob ? 16 : 22, mob ? 12 : 16), em = eyeMat(U);
    const blink = new Float32Array(NE), hue = new Float32Array(NE); eg.setAttribute("blink", new T.InstancedBufferAttribute(blink, 1)); eg.setAttribute("hue", new T.InstancedBufferAttribute(hue, 1));
    const eyes = new T.InstancedMesh(eg, em, NE); eyes.frustumCulled = false; eyes.renderOrder = 2; L.g.add(eyes); L.eyes = eyes; L.eyeD = [];
    L.lidU = new T.InstancedMesh(lidGeo(0, mob), lidM, NE); L.lidD = new T.InstancedMesh(lidGeo(1, mob), lidM, NE);
    for (const im of [L.lidU, L.lidD]) { im.frustumCulled = false; im.renderOrder = 2; L.g.add(im); }
    for (let i = 0; i < NE; i++) { const big = i < 4; v1.set((rnd() - .5) * 3.4, (rnd() - .4) * 2.6, .25 + rnd() * .7).normalize(); if (big) v1.set([-.25, .3, .15, -.05][i], [.15, .5, -.2, .05][i], 1).normalize(); const p = new T.Vector3(), n = new T.Vector3(); skinPoint(v1, p, n);
      const r = big ? .42 + rnd() * .16 : .13 + Math.pow(rnd(), 2) * .26; p.addScaledVector(n, -r * .42); hue[i] = rnd();
      const sx = new T.Vector3().crossVectors(up, n); if (sx.lengthSq() < 1e-4) sx.set(1, 0, 0); sx.normalize(); const sy = new T.Vector3().crossVectors(n, sx);
      const sq = new T.Quaternion().setFromRotationMatrix(new T.Matrix4().makeBasis(sx, sy, n));
      L.eyeD.push({ p, n, r, sq, sx, bt: rnd() * 5, bl: 0, rate: big ? 5 : 1.5 + rnd() * 4.5, off: new T.Vector3(), sac: rnd() * 2, look: n.clone(), lid: 1, dead: 0, squint: rnd() * .25, big }); }
    L.eyesLeft = NE;
    // ---- arms: smooth tapered tubes (shoulder buried in the skin -> biceps -> rounded elbow -> forearm -> wrist), one dynamic mesh
    const NA = mob ? 8 : 14, NS = mob ? 16 : 26, RS = mob ? 8 : 12, VPA = (NS + 1) * (RS + 1);
    const ap = new Float32Array(NA * VPA * 3), an = new Float32Array(NA * VPA * 3), au = new Float32Array(NA * VPA * 2), ai = [];
    for (let a = 0; a < NA; a++) { const b0 = a * VPA; for (let i = 0; i <= NS; i++) for (let j = 0; j <= RS; j++) { const k = b0 + i * (RS + 1) + j; au[k * 2] = j / RS * 2; au[k * 2 + 1] = i / NS * 4;
        if (i < NS && j < RS) { const A0 = k, B0 = k + RS + 1; ai.push(A0, A0 + 1, B0, B0, A0 + 1, B0 + 1); } } }
    const ag = new T.BufferGeometry(); ag.setAttribute("position", new T.BufferAttribute(ap, 3).setUsage(T.DynamicDrawUsage)); ag.setAttribute("normal", new T.BufferAttribute(an, 3).setUsage(T.DynamicDrawUsage)); ag.setAttribute("uv", new T.BufferAttribute(au, 2)); ag.setIndex(ai);
    const armMesh = new T.Mesh(ag, armM); armMesh.frustumCulled = false; armMesh.renderOrder = 1; L.g.add(armMesh);
    const hgO = handGeo(.05, mob), hgC = handGeo(1, mob); hgO.morphAttributes.position = [hgC.attributes.position]; hgO.morphAttributes.normal = [hgC.attributes.normal];
    const hands = new T.InstancedMesh(hgO, handM, NA); hands.frustumCulled = false; hands.renderOrder = 1; hands.morphTargetInfluences = [0]; L.g.add(hands);
    L.arms = { mesh: armMesh, ap, an, NS, RS, VPA, hands, d: [], C: Array.from({ length: NS + 1 }, () => new T.Vector3()), Tn: Array.from({ length: NS + 1 }, () => new T.Vector3()), mo: { morphTargetInfluences: [0] } };
    for (let i = 0; i < NA; i++) { const sd = i % 2 ? 1 : -1; v1.set(sd * (.5 + rnd()), rnd() * 1.7 - .55, .2 + rnd() * .9).normalize(); const p = new T.Vector3(), n = new T.Vector3(); skinPoint(v1, p, n); p.addScaledVector(n, -.18);
      const len = .9 + rnd() * .9, dir = n.clone().add(new T.Vector3(sd * .6, rnd() * .3 - .1, .7)); dir.y = Math.min(dir.y, .45); dir.normalize();
      L.arms.d.push({ p, n, len, dir, ph: rnd() * 9, w: .45 + rnd() * .8, sd, el: new T.Vector3(), wr: new T.Vector3(), th: .85 + rnd() * .5, grip: 0, tmp: new T.Vector3() }); }
    // ---- mouths
    const mg = mouthGeo(); L.mouths = [];
    for (const [x, y, s] of (mob ? [[0, 3.2, 1.6], [-1.4, 5.2, 1]] : [[0, 3.2, 1.6], [-1.4, 5.2, 1], [1.6, 2.0, .9], [.9, 6.4, .8]])) { v1.set(x * .3, (y - 3) * .25, 1).normalize(); const p = new T.Vector3(), n = new T.Vector3(); skinPoint(v1, p, n);
      const mm = new T.Mesh(mg, mouthM); mm.position.copy(p).addScaledVector(n, -.05); mm.lookAt(v2.copy(p).add(n)); mm.scale.setScalar(s); mm.renderOrder = 2; L.g.add(mm);
      const gul = new T.Mesh(L.gulG || (L.gulG = new T.CircleGeometry(.3, 16)), L.gulM || (L.gulM = new T.MeshBasicMaterial({ color: 0x0a0000, transparent: true }))); gul.position.z = -.04; mm.add(gul);
      L.mouths.push({ m: mm, s, ph: rnd() * 6, open: 0, p: p.clone(), n: n.clone() }); }
    L.mats.push(L.gulM);
    // ---- the infernal glow behind it (silhouette), a red light from the pit lighting it and the floor, a warm fill from above-front
    const c = document.createElement("canvas"); c.width = c.height = 128; const cg = c.getContext("2d"), gr = cg.createRadialGradient(64, 92, 4, 64, 88, 68); gr.addColorStop(0, "rgba(255,90,30,.95)"); gr.addColorStop(.4, "rgba(150,25,10,.5)"); gr.addColorStop(1, "rgba(0,0,0,0)"); cg.fillStyle = gr; cg.fillRect(0, 0, 128, 128);
    const bg = new T.Mesh(new T.PlaneGeometry(14, 15), new T.MeshBasicMaterial({ map: new T.CanvasTexture(c), transparent: true, depthWrite: false, blending: T.AdditiveBlending, opacity: 0, fog: false, toneMapped: false })); bg.position.set(0, 4.6, -2.6); bg.renderOrder = -1; L.g.add(bg); L.back = bg;
    L.light = new T.PointLight(0xff4418, 0, 18, 1.4); L.light.position.set(0, 1.0, 3.0); L.g.add(L.light);
    L.fill = new T.PointLight(0xff7a40, 0, 22, 1.2); L.fill.position.set(.5, 6.5, 5.5); L.g.add(L.fill);
    // ---- smoke
    L.smoke = smokeSys(L.g, Math.round((mob ? 56 : 120) * Math.max(.5, PART())));
    L.anim = { play(n) { const k = /Slam/.test(n) ? "slam" : /Spit|Breath/.test(n) ? "spit" : /Hit|Hurt|Flinch/.test(n) ? "hit" : /Shoot|Attack|Spell|Grab|Lash/.test(n) ? "grab" : "";
        if (k === "hit") { L.hitT = .6; G.sfx && G.sfx("growl", .9); return; } if (!k) return; L.atk = 0; L.atkK = k; G.sfx && G.sfx(k === "spit" ? "shriek" : "growl", 1.2); }, update() {} };
    BODY = null; L.G = G;
    return L; };

  // attack curves (t = seconds since play): [anticipation (draw back, swell), strike]
  function atkCurve(L) { const t = L.atk; if (t < 0) return [0, 0];
    if (L.atkK === "grab") { const ant = t < .25 ? easeIO(t / .25) : t < .38 ? 1 - easeO((t - .25) / .13) : 0, str = t < .25 ? 0 : t < .42 ? easeO((t - .25) / .17) : t < .62 ? 1 : t < 1.3 ? 1 - easeIO((t - .62) / .68) : 0; return [ant, str]; }
    if (L.atkK === "slam") { const ant = t < .6 ? easeIO(t / .6) : t < .75 ? 1 - easeO((t - .6) / .15) : 0, str = t < .6 ? 0 : t < .75 ? easeO((t - .6) / .15) : t < 1 ? 1 : t < 1.8 ? 1 - easeIO((t - 1) / .8) : 0; return [ant, str]; }
    if (L.atkK === "spit") { const ant = t < .45 ? easeIO(t / .45) : t < 1.6 ? 1 : t < 2 ? 1 - (t - 1.6) / .4 : 0, str = t < .45 ? 0 : t < 1.5 ? 1 : t < 2 ? 1 - (t - 1.5) / .5 : 0; return [ant * .5, str]; }
    return [0, 0]; }
  const ATKDUR = { grab: 1.35, slam: 1.85, spit: 2.05 };
  LEGION.ATK = ATKDUR;

  LEGION.update = function (L, dt, A, w) { const G = L.G, U = L.U; L.t += dt; L.A = A; U.t.value = L.t; U.a.value = A;
    if (L.atk >= 0) { L.atk += dt; if (L.atk > (ATKDUR[L.atkK] || 1.4)) L.atk = -1; }
    const ac = atkCurve(L), ant = ac[0], str = ac[1], K = L.atkK; L.hitT = Math.max(0, L.hitT - dt); const fl = L.hitT > 0 ? Math.sin((1 - L.hitT / .6) * Math.PI) : 0;
    // flinch when Elias's blade lands on it in the scene (church.js plays Sword_Attack right in front of it)
    const E = G.E; if (E && E.anim && E.g && w) { const ca = E.anim.cur; if (ca !== L.eCur) { L.eCur = ca; if (/Sword_Attack|Sword_Regular|Sword_Dash/.test(ca || "") && Math.hypot(E.g.position.x - w.x, E.g.position.z - w.z) < 6) L.flinchIn = .22; } }
    if (L.flinchIn > 0) { L.flinchIn -= dt; if (L.flinchIn <= 0) { L.hitT = .6; if (A > .9 && E && E.g) { v1.set(E.g.position.x, E.g.position.y + 1.6, E.g.position.z); v1.lerp(L.g.position, .35); LEGION.hitEye(L, v1, 4.5); } } } // the weak point: the blade bursts the nearest open eye
    if (w) { L.g.position.set(w.x, w.y, w.z); if (G.cam) { v1.set(G.cam.position.x - w.x, 0, G.cam.position.z - w.z); L.g.rotation.y = Math.atan2(v1.x, v1.z) * .85 + Math.atan2(w.tx, w.tz) * .15; } }
    // the mass rears back and swells on the wind-up, lunges forward on the strike, recoils on a flinch
    const lean = (K === "slam" ? -.09 : -.05) * ant + (K === "slam" ? .11 : .06) * str - .06 * fl;
    L.g.rotation.x = lean * Math.min(1, A / .3); L.g.rotation.z = Math.sin(L.t * .6) * .015;
    const sc = .62 + .38 * A; L.g.scale.set(sc * (1 + .03 * ant - .02 * fl), sc * (1 + .04 * ant + .01 * Math.sin(L.t * 1.3)), sc);
    const solid = A > .6; U.rim.value = .8 + .6 * ant + 1.2 * fl;
    for (const m of L.mats) { m.opacity = A; m.depthWrite = solid; m.transparent = A < .99; } // opaque pass once fully present (no sorting against the church's transparent decor)
    L.g.updateMatrixWorld(true); inv.copy(L.g.matrixWorld).invert();
    // the target: Elias's head in Legion's local space
    if (E && E.g) v4.set(E.g.position.x, E.g.position.y + 1.5, E.g.position.z).applyMatrix4(inv); else v4.set(0, 1.5, 6);
    L.tg = L.tg || new T.Vector3(); L.tc = L.tc || new T.Vector3(); L.tE = L.tE || new T.Vector3(); L.tE.copy(v4); L.tc.copy(G.cam.position).applyMatrix4(inv); L.tg.copy(v4).lerp(L.tc, .55);
    updEyes(L, dt, A, ant, str, fl); updArms(L, dt, A, ant, str, fl); updMouths(L, dt, A, ant, str);
    L.back.material.opacity = A * (.75 + .25 * Math.sin(L.t * 2.3) + .3 * str); L.back.lookAt(v2.copy(G.cam.position));
    L.light.intensity = A * (16 + 5 * Math.sin(L.t * 5.1) + 10 * str + 8 * fl); L.fill.intensity = A * (7 + 2 * Math.sin(L.t * 3.3));
    updSmoke(L, dt, A, w, ant, str);
    if (w && G.FX) { const FX = G.FX, s = L.g.scale.x; L.emb = (L.emb || 0) + dt * (14 + 30 * str) * A; while (L.emb > 1) { L.emb--; v1.set((rnd() - .5) * 4.5, rnd() * 6.5, (rnd() - .2) * 2).multiplyScalar(s).applyAxisAngle(up, L.g.rotation.y); FX.ember(w.x + v1.x, w.y + v1.y, w.z + v1.z, { vy: 1.5 + rnd() * 1.5 }); } }
  };

  function updEyes(L, dt, A, ant, str, fl) { const eyes = L.eyes, bl = eyes.geometry.attributes.blink;
    for (let i = 0; i < L.eyeD.length; i++) { const e = L.eyeD[i]; e.sac -= dt; if (e.sac < 0) { e.sac = .3 + rnd() * 1.8; e.off.set((rnd() - .5) * 1.4, (rnd() - .5) * 1.2, (rnd() - .5) * 1.4); }
      // look at Elias (with saccades), but never roll the iris into the flesh: clamp to a cone around the socket normal
      v1.copy(L.tg).add(e.off).sub(e.p).normalize(); const dn = v1.dot(e.n); if (dn < .55) v1.lerp(e.n, (.55 - dn) / (1.55 - dn)).normalize();
      e.look.lerp(v1, 1 - Math.exp(-dt * 14)).normalize();
      e.bt -= dt; if (e.bt < 0) { e.bt = e.rate * (.4 + rnd()); e.bl = .22; } let b = 0; if (e.bl > 0) { e.bl -= dt; b = Math.sin((1 - e.bl / .22) * Math.PI); }
      // eyes widen on the wind-up, squeeze shut in a wave when it flinches; they open as it fades in
      const wave = fl > 0 ? sstep(0, 1, fl * 1.6 - (i % 7) * .08) : 0; let close = Math.max(b, wave, A < .4 ? 1 - A / .4 : 0, e.squint * (1 - ant)); close = Math.min(1, close) * (1 - ant * .3 * (1 - b));
      if (e.dead) close = .75; e.lid += (close - e.lid) * (1 - Math.exp(-dt * 30)); bl.array[i] = e.dead ? 1 : 0;
      v2.copy(e.p).add(e.look); m4.lookAt(v2, e.p, up); q1.setFromRotationMatrix(m4); const r = e.r * (1 + Math.sin(L.t * 2 + i) * .03 + ant * .06) * (e.dead ? .8 : 1);
      m4.compose(e.p, q1, s1.set(r, r, r)); eyes.setMatrixAt(i, m4);
      const rs = e.r * 1.08; // lids rotate about the socket's own X axis: the upper one opens back/up, the lower one down
      q2.setFromAxisAngle(e.sx, -.62 + .74 * e.lid - ant * .12); q2.multiply(e.sq); m4.compose(e.p, q2, s1.set(rs, rs, rs)); L.lidU.setMatrixAt(i, m4);
      q2.setFromAxisAngle(e.sx, .78 - .9 * e.lid + ant * .1); q2.multiply(e.sq); m4.compose(e.p, q2, s1.set(rs, rs, rs)); L.lidD.setMatrixAt(i, m4); }
    eyes.instanceMatrix.needsUpdate = true; bl.needsUpdate = true; L.lidU.instanceMatrix.needsUpdate = true; L.lidD.instanceMatrix.needsUpdate = true; }

  // radius along the arm (u 0 shoulder .. 1 wrist): taper + biceps + elbow knob + forearm swell, narrowing to the wrist
  function armR(u) { return (.2 - .13 * u) + .05 * Math.exp(-(((u - .24) / .11) ** 2)) + .022 * Math.exp(-(((u - .5) / .035) ** 2)) + .035 * Math.exp(-(((u - .63) / .1) ** 2)) - .02 * sstep(.85, 1, u) + .03 * Math.exp(-((u / .06) ** 2)); }
  const RADT = []; for (let i = 0; i <= 64; i++) RADT.push(armR(i / 64));
  function updArms(L, dt, A, ant, str, fl) { const AR = L.arms, NS = AR.NS, RS = AR.RS, C = AR.C, Tn = AR.Tn, ap = AR.ap, an = AR.an, K = L.atkK;
    for (let i = 0; i < AR.d.length; i++) { const a = AR.d[i]; const wave = .5 + .5 * Math.sin(L.t * a.w + a.ph);
      // which arms strike: those whose rest direction already faces Elias (every arm on a slam)
      v2.copy(L.tE).sub(a.p).normalize(); const face = K === "slam" ? 1 : sstep(-.2, .6, a.dir.dot(v2)); const S = str * face, An = ant * face;
      const ext = .3 + .42 * wave * wave + S * .62 - An * .2 - fl * .15;
      v1.copy(a.dir); v1.x += Math.sin(L.t * a.w * .7 + a.ph) * .35; v1.y += Math.sin(L.t * a.w * .9 + a.ph * 2) * .25; v1.y = Math.min(v1.y, .5);
      if (K === "slam") { v1.y += An * 1.4 - S * 1.1; v1.lerp(v2, S * .3); } // rear high overhead, then hammer down to the floor before him
      else { v1.lerp(v2, .22 + S * .75); v1.addScaledVector(a.n, An * .5); v1.y += An * .35; } // coil back against the body, then lash out
      v1.normalize(); if (K === "slam" && S > 0) { const fy = -a.p.y / Math.max(.5, a.len * 2); v1.y = Math.max(v1.y, fy); v1.normalize(); }
      const reach = a.len * 2 * Math.min(.97, Math.max(.25, ext)); a.wr.copy(a.p).addScaledVector(v1, reach);
      // elbow: two equal bones; bowed outward/upward off the straight line
      const half = Math.sqrt(Math.max(0, a.len * a.len - (reach / 2) * (reach / 2))); v3.crossVectors(v1, up); if (v3.lengthSq() < 1e-4) v3.set(1, 0, 0); v3.normalize().multiplyScalar(a.sd); v5.crossVectors(v3, v1).normalize();
      a.el.copy(a.p).addScaledVector(v1, reach / 2).addScaledVector(v5, half * .8).addScaledVector(v3, half * .3);
      // centreline: shoulder->elbow, a rounded elbow corner (quadratic), elbow->wrist; a slight living undulation
      const La = a.p.distanceTo(a.el), Lb = a.el.distanceTo(a.wr), kc = Math.min(La, Lb) * .32;
      for (let s = 0; s <= NS; s++) { const u = s / NS, P = C[s];
        const d = u * (La + Lb); if (d < La - kc) P.copy(a.p).lerp(a.el, d / La); else if (d > La + kc) P.copy(a.el).lerp(a.wr, (d - La) / Lb);
        else { const q = (d - (La - kc)) / (2 * kc); v3.copy(a.p).sub(a.el).setLength(kc).add(a.el); v4.copy(a.wr).sub(a.el).setLength(kc).add(a.el);
          const o = 1 - q; P.set(o * o * v3.x + 2 * o * q * a.el.x + q * q * v4.x, o * o * v3.y + 2 * o * q * a.el.y + q * q * v4.y, o * o * v3.z + 2 * o * q * a.el.z + q * q * v4.z); }
        P.addScaledVector(v5, Math.sin(u * 9 + L.t * 3 + a.ph) * .025 * Math.sin(u * Math.PI)); }
      for (let s = 0; s <= NS; s++) Tn[s].copy(C[Math.min(NS, s + 1)]).sub(C[Math.max(0, s - 1)]).normalize();
      // rings on a parallel-transported frame (no twisting), the forearm's cross-section slightly flattened
      v3.crossVectors(Tn[0], v5); if (v3.lengthSq() < 1e-5) v3.crossVectors(Tn[0], up); v3.normalize(); const b0 = i * AR.VPA, th = a.th * (1 + .08 * S);
      for (let s = 0; s <= NS; s++) { const t = Tn[s]; v3.addScaledVector(t, -v3.dot(t)).normalize(); v4.crossVectors(t, v3); const u = s / NS, R = RADT[Math.round(u * 64)] * th, fz = u > .5 ? .84 : 1;
        for (let j = 0; j <= RS; j++) { const ang = j / RS * Math.PI * 2, ca = Math.cos(ang), sa = Math.sin(ang), k = (b0 + s * (RS + 1) + j) * 3;
          ap[k] = C[s].x + (v3.x * ca + v4.x * sa * fz) * R; ap[k + 1] = C[s].y + (v3.y * ca + v4.y * sa * fz) * R; ap[k + 2] = C[s].z + (v3.z * ca + v4.z * sa * fz) * R;
          const nx = v3.x * ca + v4.x * sa / fz, ny = v3.y * ca + v4.y * sa / fz, nz = v3.z * ca + v4.z * sa / fz, nl = 1 / Math.hypot(nx, ny, nz); an[k] = nx * nl; an[k + 1] = ny * nl; an[k + 2] = nz * nl; } }
      // hand at the wrist: fingers along the forearm, palm turned toward its prey; it splays on the wind-up and clutches on the strike
      const tw = Tn[NS]; v4.copy(L.tE).sub(a.wr); v4.addScaledVector(tw, -v4.dot(tw)); if (v4.lengthSq() < 1e-4) v4.copy(v5); v4.normalize(); v3.crossVectors(tw, v4).normalize();
      const flex = .35 * S - .25 * An; v4.applyAxisAngle(v3, flex); a.tmp.copy(tw).applyAxisAngle(v3, flex); m4.makeBasis(v3, a.tmp, v4); q1.setFromRotationMatrix(m4);
      const hs = a.th * 2.6; m4.compose(v1.copy(a.wr).addScaledVector(tw, -.03 * hs), q1, s1.set(hs, hs, hs)); AR.hands.setMatrixAt(i, m4);
      const gripT = Math.min(1, Math.max(0, .25 + .2 * Math.sin(L.t * a.w * 1.3 + a.ph) + (str > .5 ? S : 0) * .8 - An * .5)); a.grip += (gripT - a.grip) * (1 - Math.exp(-dt * 10)); AR.mo.morphTargetInfluences[0] = a.grip; AR.hands.setMorphAt(i, AR.mo); }
    AR.mesh.geometry.attributes.position.needsUpdate = true; AR.mesh.geometry.attributes.normal.needsUpdate = true; AR.hands.instanceMatrix.needsUpdate = true; if (AR.hands.morphTexture) AR.hands.morphTexture.needsUpdate = true; }

  function updMouths(L, dt, A, ant, str) { const G = L.G; let groan = 0;
    for (const m of L.mouths) { const o = Math.max(0, Math.sin(L.t * .55 + m.ph)) ** 2 * .9 + ant * .6 + str * (L.atkK === "spit" ? 1.2 : .6); if (o > .6 && m.open <= .6) groan = 1; m.open += (o - m.open) * (1 - Math.exp(-dt * 12)); m.m.scale.set(m.s * (1 + .1 * str), m.s * (.25 + .9 * Math.min(1.3, m.open)), m.s); }
    L.groanT -= dt; if (groan && L.groanT < 0 && A > .5) { L.groanT = 3 + rnd() * 3; G.sfx && G.sfx("growl", .55 + rnd() * .3); } }

  // smoke: billows off the upper body and arms, pours down its flanks and pools on the floor around it; a spit
  // retches a gout forward out of the mouths; all of it lit red by its distance to the glow
  function emit(L, kind, w) { const S = L.smoke; for (const p of S.p) { if (p.live) continue; const sc = L.g.scale.x, mw = L.g.matrixWorld; p.live = 1; p.age = 0; p.kind = kind; p.rot = rnd() * 6.28; p.vr = (rnd() - .5) * .35;
      if (kind === 1) { const a = rnd() * 6.28, r = (1.2 + rnd() * 2.6) * sc; v1.set(Math.cos(a) * r * 1.3, .35 + rnd() * .3, Math.sin(a) * r * .8 + .4).applyAxisAngle(up, L.g.rotation.y); p.x = w.x + v1.x; p.y = w.y + v1.y; p.z = w.z + v1.z;
        v2.set(v1.x, 0, v1.z).normalize(); p.vx = v2.x * (.35 + rnd() * .3); p.vy = .02 + rnd() * .05; p.vz = v2.z * (.35 + rnd() * .3); p.life = 5 + rnd() * 3; p.s0 = 1.6 * sc; p.s1 = (4 + rnd() * 2) * sc; p.a = .85 + rnd() * .15; }
      else if (kind === 2) { const m = L.mouths[(rnd() * L.mouths.length) | 0]; v1.copy(m.p).addScaledVector(m.n, .3).applyMatrix4(mw); v2.copy(m.n).transformDirection(mw); p.x = v1.x; p.y = v1.y; p.z = v1.z;
        const sp = 2.4 + rnd() * 1.6; p.vx = v2.x * sp + (rnd() - .5) * .6; p.vy = v2.y * sp - .2 + rnd() * .5; p.vz = v2.z * sp + (rnd() - .5) * .6; p.life = 2.2 + rnd() * 1.2; p.s0 = .8 * sc; p.s1 = (3.2 + rnd() * 1.5) * sc; p.a = .75; }
      else { // off the skin: mostly the shoulders/crown and flanks, some from where the arms grow
        if (rnd() < .35) { const a = L.arms.d[(rnd() * L.arms.d.length) | 0]; v1.copy(a.p).lerp(a.el, rnd()); } else { v1.set((rnd() - .5) * 2, rnd() * 1.2 - .3, (rnd() - .5) * 1.6).normalize(); v1.y = Math.abs(v1.y) * .8 + .1; v1.normalize(); skinPoint(v1, v2, v3); v1.copy(v2); }
        v1.applyMatrix4(mw); p.x = v1.x; p.y = v1.y; p.z = v1.z; p.vx = (rnd() - .5) * .5; p.vy = .5 + rnd() * .7; p.vz = (rnd() - .5) * .5 - .15; p.life = 3.5 + rnd() * 2.5; p.s0 = 1.1 * sc; p.s1 = (3.4 + rnd() * 2) * sc; p.a = .8 + rnd() * .2; }
      return p; } return null; }
  function updSmoke(L, dt, A, w, ant, str) { const S = L.smoke, G = L.G, cam = G.cam; if (!w) return;
    S.U.t.value = L.t; S.U.floorY.value = w.y; cam.updateMatrixWorld(); S.U.cR.value.setFromMatrixColumn(cam.matrixWorld, 0); S.U.cU.value.setFromMatrixColumn(cam.matrixWorld, 1);
    // spawn budget: a steady stream, more on the wind-up/strike; a spit retches a gout
    L.spawnAcc += dt * A * (S.n / 4.2) * (1 + str * .8 + ant * .5); while (L.spawnAcc > 1) { L.spawnAcc--; emit(L, rnd() < .42 ? 1 : 0, w); }
    if (L.atkK === "spit" && str > .2 && L.atk >= 0) for (let k = 0; k < 2; k++) if (rnd() < dt * 22) { emit(L, 2, w); if (G.FX) { const m = L.mouths[0]; v1.copy(m.p).applyMatrix4(L.g.matrixWorld); G.FX.ember(v1.x, v1.y, v1.z, { vy: 1 }); } }
    v5.set(0, 1.2, 1.6).applyMatrix4(L.g.matrixWorld); const t = L.t; // glow centre: low in front of it
    for (let i = 0; i < S.n; i++) { const p = S.p[i], k3 = i * 3, k4 = i * 4; if (!p.live) { S.dat[k4 + 1] = 0; S.dat[k4] = 0; continue; }
      p.age += dt; const k = p.age / p.life; if (k >= 1) { p.live = 0; S.dat[k4 + 1] = 0; continue; }
      // curling field: rising swirl around its trunk + slow noise eddies; floor smoke creeps outward and stays low
      const fx = Math.sin(p.y * .9 + t * .5 + p.sd) * .45 + Math.sin(p.z * 1.3 - t * .3) * .25, fz = Math.cos(p.y * .8 - t * .4 + p.sd * 2) * .45 + Math.cos(p.x * 1.1 + t * .35) * .25;
      const dx = p.x - w.x, dz = p.z - w.z, sw = .5 / (Math.hypot(dx, dz) + .5);
      const tvx = fx - dz * sw, tvz = fz + dx * sw, tvy = p.kind === 1 ? .03 : p.kind === 2 ? .35 : .55 + .25 * Math.sin(p.x * .7 + t * .6);
      const dr = p.kind === 2 ? .8 : 1.2; p.vx += (tvx - p.vx) * dr * dt; p.vy += (tvy - p.vy) * dr * dt; p.vz += (tvz - p.vz) * dr * dt;
      p.x += p.vx * dt; p.y += p.vy * dt; p.z += p.vz * dt; if (p.kind === 1) p.y = Math.max(w.y + .25, p.y); p.rot += p.vr * dt;
      const size = p.s0 + (p.s1 - p.s0) * (1 - Math.exp(-k * 3)), al = p.a * sstep(0, .14, k) * (1 - sstep(.5, 1, k)) * A;
      const heat = Math.max(0, 1 - Math.hypot(p.x - v5.x, (p.y - v5.y) * .8, p.z - v5.z) / 7.5) * (.9 + .4 * str);
      S.pos[k3] = p.x; S.pos[k3 + 1] = p.y; S.pos[k3 + 2] = p.z; S.dat[k4] = size; S.dat[k4 + 1] = al; S.dat[k4 + 2] = p.rot; S.dat[k4 + 3] = heat; }
    S.aP.needsUpdate = true; S.aD.needsUpdate = true; }

  // the weak point: an eye struck by holy water / a blade bursts (dark spray, the lids sag over the ruin)
  LEGION.hitEye = function (L, wp, r = 1.2) { let best = null, bd = r; L.g.updateMatrixWorld(true);
    for (const e of L.eyeD) { if (e.dead || e.lid > .7) continue; v1.copy(e.p).applyMatrix4(L.g.matrixWorld); const d = v1.distanceTo(wp) - e.r * L.g.scale.x; if (d < bd) { bd = d; best = e; best.wp = best.wp || new T.Vector3(); best.wp.copy(v1); } }
    if (!best) return false; best.dead = 1; L.eyesLeft--; L.hitT = .6; const G = L.G, FX = G.FX, q = best.wp;
    if (FX) { FX.spark(q.x, q.y, q.z, 18, [.6, .05, .05], 5); for (let i = 0; i < 6; i++) FX.puff(q.x, q.y, q.z, { s: .6, life: 1.4, c0: [.25, .02, .02], c1: [.1, .02, .02], a: .7, vy: -.3 }); FX.flash && FX.flash(q.x, q.y, q.z, 0xff3010, 30, .25, 8); }
    G.sfx && G.sfx("shriek", 1.1); return true; };
  LEGION.dispose = function (L) { L.g.parent && L.g.parent.remove(L.g); };
})();
