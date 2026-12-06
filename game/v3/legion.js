// MERCY 2.5D — LEGION ("My name is Legion: for we are many", Mark 5:9). A towering, fused mass of wet flesh:
// dozens of veined eyeballs that track Elias and blink out of step, many arms grown out of it that grope, reach and
// retract, mouths that open and groan, black smoke and embers. All procedural: one merged body mesh, instanced eyes
// and arm segments (matrices updated per frame, no per-frame allocation), shared materials.
// API (used by church.js): L = LEGION.build(parent, G) -> { g, anim:{play(n)}, ext:1 }; LEGION.update(L, dt, A, w)
//   A = 0..1 presence (fade/scale), w = world position from wpos(); L.anim.play("Spell_Simple_Shoot") = lash/grab.
(function () {
  "use strict";
  const LEGION = window.LEGION = {};
  const T = THREE, rnd = Math.random;
  const MOB = () => !!(window.VCHAR && VCHAR.MOBILE);
  const v1 = new T.Vector3(), v2 = new T.Vector3(), v3 = new T.Vector3(), v4 = new T.Vector3(), up = new T.Vector3(0, 1, 0), m4 = new T.Matrix4(), q1 = new T.Quaternion(), s1 = new T.Vector3(), inv = new T.Matrix4();

  // cheap smooth 3D value noise (deterministic), for the lumpy surface
  function hash(x, y, z) { const s = Math.sin(x * 127.1 + y * 311.7 + z * 74.7) * 43758.5453; return s - Math.floor(s); }
  function noise(x, y, z) { const ix = Math.floor(x), iy = Math.floor(y), iz = Math.floor(z), fx = x - ix, fy = y - iy, fz = z - iz, u = fx * fx * (3 - 2 * fx), v = fy * fy * (3 - 2 * fy), w = fz * fz * (3 - 2 * fz);
    const L = (a, b, t) => a + (b - a) * t, h = (a, b, c) => hash(ix + a, iy + b, iz + c);
    return L(L(L(h(0, 0, 0), h(1, 0, 0), u), L(h(0, 1, 0), h(1, 1, 0), u), v), L(L(h(0, 0, 1), h(1, 0, 1), u), L(h(0, 1, 1), h(1, 1, 1), u), v), w); }
  // the fused mass: overlapping blobs (several bodies melted together), each a displaced sphere
  const BLOBS = [[0, 2.2, 0, 2.3, 2.6, 1.7], [-1.5, 4.4, -.2, 1.7, 1.9, 1.4], [1.4, 4.9, -.3, 1.6, 1.8, 1.3], [0, 6.6, -.4, 1.5, 1.4, 1.2], [-2.3, 1.4, .1, 1.2, 1.5, 1.1], [2.3, 1.7, 0, 1.3, 1.6, 1.1], [.2, .5, .5, 1.9, 1.0, 1.4]];
  function surf(b, d, out) { const n = noise(d.x * 2.1 + b[0] * 3, d.y * 2.1 + b[1], d.z * 2.1) * .55 + noise(d.x * 5.3, d.y * 5.3 + b[1], d.z * 5.3) * .18;
    const k = .82 + n; return out.set(b[0] + d.x * b[3] * k, b[1] + d.y * b[4] * k, b[2] + d.z * b[5] * k); }
  function bodyGeo(seg) { const P = [], N = [], U = [], I = []; let base = 0;
    for (const b of BLOBS) { const g = new T.SphereGeometry(1, seg, Math.round(seg * .66)); const p = g.attributes.position, uv = g.attributes.uv;
      for (let i = 0; i < p.count; i++) { v1.set(p.getX(i), p.getY(i), p.getZ(i)); surf(b, v1, v2); P.push(v2.x, v2.y, v2.z); U.push(uv.getX(i) * 3, uv.getY(i) * 2); }
      for (let i = 0; i < g.index.count; i++) I.push(g.index.getX(i) + base); base += p.count; g.dispose(); }
    const geo = new T.BufferGeometry(); geo.setAttribute("position", new T.Float32BufferAttribute(P, 3)); geo.setAttribute("uv", new T.Float32BufferAttribute(U, 2)); geo.setIndex(I); geo.computeVertexNormals(); return geo; }
  // a point on the outer skin facing roughly `dir` (searches the blobs for the outermost hit)
  // a point on the outermost skin: ray from outside toward the core (along -dir), first hit wins
  const RC = new T.Raycaster(); let BODY = null; const CORE = new T.Vector3(0, 3.2, 0);
  function skinPoint(dir, out, nrm) { if (BODY) { RC.set(v3.copy(CORE).addScaledVector(dir, 20), v4.copy(dir).negate()); const h = RC.intersectObject(BODY, false)[0];
      if (h) { out.copy(h.point); nrm.copy(h.face.normal); return out; } }
    let best = -1e9; for (const b of BLOBS) { surf(b, dir, v3); const s = v3.dot(dir); if (s > best) { best = s; out.copy(v3); nrm.copy(v3).sub(v4.set(b[0], b[1], b[2])).normalize(); } } return out; }

  // wet, veined flesh: canvas texture (vein network on livid red-grey skin) + low roughness; breathing in the vertex shader
  function fleshTex() { const c = document.createElement("canvas"); c.width = c.height = 256; const g = c.getContext("2d");
    g.fillStyle = "#6a3434"; g.fillRect(0, 0, 256, 256);
    for (let i = 0; i < 900; i++) { const r = 2 + rnd() * 14; g.fillStyle = `rgba(${90 + rnd() * 60 | 0},${30 + rnd() * 30 | 0},${35 + rnd() * 25 | 0},${.05 + rnd() * .12})`; g.beginPath(); g.arc(rnd() * 256, rnd() * 256, r, 0, 7); g.fill(); }
    const vein = (x, y, a, w, n) => { g.beginPath(); g.moveTo(x, y); for (let i = 0; i < n; i++) { a += (rnd() - .5) * .9; x += Math.cos(a) * 9; y += Math.sin(a) * 9; g.lineTo(x, y); if (rnd() < .15 && w > .8) vein(x, y, a + (rnd() < .5 ? 1 : -1), w * .6, n - i); } g.lineWidth = w; g.stroke(); };
    g.strokeStyle = "rgba(20,8,30,.55)"; for (let i = 0; i < 26; i++) vein(rnd() * 256, rnd() * 256, rnd() * 7, 2.2, 22);
    g.strokeStyle = "rgba(140,20,25,.45)"; for (let i = 0; i < 30; i++) vein(rnd() * 256, rnd() * 256, rnd() * 7, 1.3, 16);
    const t = new T.CanvasTexture(c); t.wrapS = t.wrapT = T.RepeatWrapping; t.colorSpace = T.SRGBColorSpace; t.anisotropy = 4; return t; }
  function fleshMat(U, tex, col) { const m = new T.MeshStandardMaterial({ map: tex, color: col, roughness: .32, metalness: .05, emissive: 0x5a1410, emissiveMap: tex, transparent: true, opacity: 1 });
    m.onBeforeCompile = (sh) => { sh.uniforms.lt = U.t; sh.vertexShader = "uniform float lt;\n" + sh.vertexShader.replace("#include <begin_vertex>", "#include <begin_vertex>\n transformed += normal * (sin(lt * 1.7 + position.y * 2.3 + position.x * 1.3) * .045 + sin(lt * 4.1 + position.x * 5.) * .012);"); };
    return m; }

  // eyeball: veined sclera, amber-red iris and pupil on local +Z, lids closing with the per-instance "blink"
  function eyeMat(U) { return new T.ShaderMaterial({ uniforms: { a: U.a, t: U.t },
    vertexShader: "attribute float blink; attribute float hue; varying vec3 vP; varying vec3 vN; varying float vB; varying float vH; varying vec3 vV;\n void main(){ vP=position; vB=blink; vH=hue; vec4 wp=modelMatrix*instanceMatrix*vec4(position,1.); vN=normalize(mat3(modelMatrix)*mat3(instanceMatrix)*normal); vV=normalize(cameraPosition-wp.xyz); gl_Position=projectionMatrix*viewMatrix*wp; }",
    fragmentShader: "uniform float a; uniform float t; varying vec3 vP; varying vec3 vN; varying float vB; varying float vH; varying vec3 vV;\n float h(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);} float n(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+1.),f.x),f.y);}\n" +
      "void main(){ vec3 p=normalize(vP); float ang=atan(p.y,p.x); float r=length(p.xy); float front=p.z;\n" +
      " float vn=n(vec2(ang*4.+vH*9.,front*6.))+.35*n(vec2(ang*11.,front*15.)); float vein=(1.-smoothstep(.0,.035,abs(vn-.68)))*smoothstep(.8,.1,front); vec3 scl=mix(vec3(.86,.8,.68), vec3(.6,.06,.05), clamp(vein*.95 + smoothstep(.2,-.9,front)*.75,0.,1.));\n" +
      " float ir=smoothstep(.46,.43,r)*step(0.,front); vec3 irc=mix(vec3(.55,.16,.03), vec3(.95,.55,.08), n(vec2(ang*10.,r*30.))*.7+.3*vH); irc*=1.-smoothstep(.3,.45,r)*.6;\n" +
      " float pu=smoothstep(.2,.17,r*(1.+.25*sin(t*3.+vH*20.)))*step(0.,front); vec3 c=mix(scl, irc, ir); c=mix(c, vec3(.01,0.,0.), pu);\n" +
      " float lid=step(1.-vB*2.05, abs(p.y)+ (1.-front)*.0) ; if (vB>.02 && (p.y>1.-vB*2.05 || -p.y>1.-vB*2.05)) c=vec3(.22,.08,.08);\n" +
      " vec3 L=normalize(vec3(.3,.6,.7)); float d=max(dot(vN,L),0.)*.7+.25; float under=max(-vN.y,0.)*.6; vec3 col=c*d + c*vec3(.9,.25,.08)*under; float sp=pow(max(dot(reflect(-L,vN),vV),0.),40.)*(1.-step(.02,vB)*.8);\n" +
      " col+=sp*vec3(1.,.95,.85)*.9; col+=irc*ir*(1.-pu)*.35; gl_FragColor=vec4(col, a); }",
    transparent: true }); }

  function mergeGeos(list) { const P = [], N = [], I = []; let base = 0;
    for (const [g, m] of list) { const gg = g.index ? g : g; gg.applyMatrix4(m); const p = gg.attributes.position, nn = gg.attributes.normal; for (let i = 0; i < p.count; i++) { P.push(p.getX(i), p.getY(i), p.getZ(i)); N.push(nn.getX(i), nn.getY(i), nn.getZ(i)); }
      if (gg.index) for (let i = 0; i < gg.index.count; i++) I.push(gg.index.getX(i) + base); else for (let i = 0; i < p.count; i++) I.push(i + base); base += p.count; }
    const out = new T.BufferGeometry(); out.setAttribute("position", new T.Float32BufferAttribute(P, 3)); out.setAttribute("normal", new T.Float32BufferAttribute(N, 3)); out.setIndex(I); return out; }
  const M = (x, y, z, rx = 0, ry = 0, rz = 0, sx = 1, sy = 1, sz = 1) => new T.Matrix4().compose(new T.Vector3(x, y, z), new T.Quaternion().setFromEuler(new T.Euler(rx, ry, rz)), new T.Vector3(sx, sy, sz));
  // a grasping hand, built along +Y (wrist at 0): palm, four long jointed fingers curled, thumb
  function handGeo() { const L = [[new T.BoxGeometry(.2, .24, .07), M(0, .12, 0)]];
    for (let i = 0; i < 4; i++) { const x = -.075 + i * .05, l = [.13, .15, .14, .11][i];
      L.push([new T.BoxGeometry(.035, l, .035), M(x, .24 + l / 2, .01, .35)]); L.push([new T.BoxGeometry(.03, l * .9, .03), M(x, .24 + l + l * .38, .07 + l * .2, 1.0)]); }
    L.push([new T.BoxGeometry(.04, .12, .04), M(.12, .1, .03, .4, 0, -.7)]); return mergeGeos(L); }
  function segGeo(r0, r1) { const g = new T.CylinderGeometry(r1, r0, 1, 7, 1, true); g.translate(0, .5, 0); return g; }
  // a mouth: swollen lips, black gullet, ragged teeth (merged), opened by scaling Y
  function mouthGeo() { const L = [[new T.TorusGeometry(.32, .09, 6, 16), M(0, 0, 0, 0, 0, 0, 1, .55, 1)]];
    for (let i = 0; i < 11; i++) { const a = (i / 11) * Math.PI * 2, up2 = Math.sin(a) > 0; L.push([new T.ConeGeometry(.035, .14 + rnd() * .06, 4), M(Math.cos(a) * .27, Math.sin(a) * .15, .03, 0, 0, up2 ? Math.PI : 0)]); }
    return mergeGeos(L); }

  LEGION.build = function (parent, G) {
    const mob = MOB(), U = { t: { value: 0 }, a: { value: 0 } }, tex = fleshTex();
    const L = { ext: 1, g: new T.Group(), t: 0, A: 0, U, grab: 0, groanT: 2, mats: [] }; parent.add(L.g); L.g.visible = false;
    const flesh = fleshMat(U, tex, 0xd08c84), armM = fleshMat(U, tex, 0xd89a90), mouthM = new T.MeshStandardMaterial({ color: 0x2a0606, roughness: .3, emissive: 0x200000, transparent: true });
    L.mats.push(flesh, armM, mouthM);
    const body = new T.Mesh(bodyGeo(mob ? 26 : 40), flesh); body.castShadow = false; body.receiveShadow = false; L.g.add(body); L.body = body; body.updateMatrixWorld(true); BODY = body; body.matrixWorld.identity();
    // ---- eyes
    const NE = mob ? 30 : 56, eg = new T.SphereGeometry(1, mob ? 14 : 18, mob ? 10 : 14), em = eyeMat(U);
    const blink = new Float32Array(NE), hue = new Float32Array(NE); eg.setAttribute("blink", new T.InstancedBufferAttribute(blink, 1)); eg.setAttribute("hue", new T.InstancedBufferAttribute(hue, 1));
    const eyes = new T.InstancedMesh(eg, em, NE); eyes.frustumCulled = false; eyes.renderOrder = 2; L.g.add(eyes); L.eyes = eyes; L.eyeD = [];
    for (let i = 0; i < NE; i++) { const big = i < 4; v1.set((rnd() - .5) * 3.4, (rnd() - .4) * 2.6, .25 + rnd() * .7).normalize(); if (big) v1.set([-.25, .3, .15, -.05][i], [.15, .5, -.2, .05][i], 1).normalize(); const p = new T.Vector3(), n = new T.Vector3(); skinPoint(v1, p, n);
      const r = big ? .45 + rnd() * .2 : .13 + Math.pow(rnd(), 2) * .3; p.addScaledVector(n, -r * .35); hue[i] = rnd();
      L.eyeD.push({ p, n, r, bt: rnd() * 5, bl: 0, rate: big ? 5 : 1.5 + rnd() * 4.5, off: new T.Vector3(), sac: rnd() * 2, look: new T.Vector3(0, 0, 1) }); }
    // ---- arms: shoulder on the skin, two tapered segments and a grasping hand (instanced)
    const NA = mob ? 9 : 16, ua = new T.InstancedMesh(segGeo(.17, .12), armM, NA), fa = new T.InstancedMesh(segGeo(.12, .075), armM, NA), hd = new T.InstancedMesh(handGeo(), armM, NA);
    for (const im of [ua, fa, hd]) { im.frustumCulled = false; L.g.add(im); } L.arms = { ua, fa, hd, d: [] };
    for (let i = 0; i < NA; i++) { const sd = i % 2 ? 1 : -1; v1.set(sd * (.5 + rnd()), rnd() * 1.6 - .5, .2 + rnd() * .9).normalize(); const p = new T.Vector3(), n = new T.Vector3(); skinPoint(v1, p, n);
      const len = .95 + rnd() * 1.0, dir = n.clone().add(new T.Vector3(sd * .6, rnd() * .3 - .1, .7)); dir.y = Math.min(dir.y, .45); dir.normalize();
      L.arms.d.push({ p, n, len, dir, ph: rnd() * 9, w: .5 + rnd() * .9, sd, ext: .3, tgt: new T.Vector3(), el: new T.Vector3(), wr: new T.Vector3(), th: 1.5 + rnd() * .7 }); }
    // ---- mouths
    const mg = mouthGeo(); L.mouths = [];
    for (const [x, y, s] of (mob ? [[0, 3.2, 1.6], [-1.4, 5.2, 1]] : [[0, 3.2, 1.6], [-1.4, 5.2, 1], [1.6, 2.0, .9], [.9, 6.4, .8]])) { v1.set(x * .3, (y - 3) * .25, 1).normalize(); const p = new T.Vector3(), n = new T.Vector3(); skinPoint(v1, p, n);
      const mm = new T.Mesh(mg, mouthM); mm.position.copy(p).addScaledVector(n, -.05); mm.lookAt(v2.copy(p).add(n)); mm.scale.setScalar(s); L.g.add(mm);
      const gul = new T.Mesh(L.gulG || (L.gulG = new T.CircleGeometry(.3, 12)), L.gulM || (L.gulM = new T.MeshBasicMaterial({ color: 0x050000, transparent: true }))); gul.position.z = -.04; mm.add(gul); L.mats.push(L.gulM);
      L.mouths.push({ m: mm, s, ph: rnd() * 6, open: 0 }); }
    // ---- ember glow behind it (silhouette) and a light from the pit
    const c = document.createElement("canvas"); c.width = c.height = 64; const cg = c.getContext("2d"), gr = cg.createRadialGradient(32, 46, 2, 32, 44, 34); gr.addColorStop(0, "rgba(255,90,30,.9)"); gr.addColorStop(.45, "rgba(150,25,10,.45)"); gr.addColorStop(1, "rgba(0,0,0,0)"); cg.fillStyle = gr; cg.fillRect(0, 0, 64, 64);
    const bg = new T.Mesh(new T.PlaneGeometry(12, 13), new T.MeshBasicMaterial({ map: new T.CanvasTexture(c), transparent: true, depthWrite: false, blending: T.AdditiveBlending, opacity: 0, fog: false })); bg.position.set(0, 4.6, -2.4); bg.renderOrder = -1; L.g.add(bg); L.back = bg;
    L.light = new T.PointLight(0xff4a18, 0, 16, 1.6); L.light.position.set(0, 1.2, 2.6); L.g.add(L.light);
    L.anim = { play(n) { if (/Shoot|Attack|Spell/.test(n)) { L.grab = 1.1; G.sfx && G.sfx("growl", 1.2); } }, update() {} };
    BODY = null; L.G = G; return L; };

  LEGION.update = function (L, dt, A, w) { const G = L.G, U = L.U; L.t += dt; L.A = A; U.t.value = L.t; U.a.value = A;
    if (w) { L.g.position.set(w.x, w.y, w.z); if (G.cam) { v1.set(G.cam.position.x - w.x, 0, G.cam.position.z - w.z); L.g.rotation.y = Math.atan2(v1.x, v1.z) * .85 + Math.atan2(w.tx, w.tz) * .15 - .0; } }
    L.g.scale.setScalar(.62 + .38 * A); const solid = A > .985;
    for (const m of L.mats) { m.opacity = A; m.transparent = !solid; m.depthWrite = solid || m === L.gulM; }
    L.g.updateMatrixWorld(true); inv.copy(L.g.matrixWorld).invert();
    // the target: Elias's head in Legion's local space
    const E = G.E; if (E && E.g) v4.set(E.g.position.x, E.g.position.y + 1.5, E.g.position.z).applyMatrix4(inv); else v4.set(0, 1.5, 6);
    // stare half at Elias, half out at the viewer, so the irises read from the side-on game camera
    L.tg = L.tg || new T.Vector3(); L.tc = L.tc || new T.Vector3(); L.tc.copy(G.cam.position).applyMatrix4(inv); L.tg.copy(v4).lerp(L.tc, .55);
    // eyes: track (with saccades), blink out of step, squeeze shut in a wave when struck/grabbing
    const eyes = L.eyes, bl = eyes.geometry.attributes.blink;
    for (let i = 0; i < L.eyeD.length; i++) { const e = L.eyeD[i]; e.sac -= dt; if (e.sac < 0) { e.sac = .3 + rnd() * 1.8; e.off.set((rnd() - .5) * 1.4, (rnd() - .5) * 1.2, (rnd() - .5) * 1.4); }
      v1.copy(L.tg).add(e.off).sub(e.p).normalize(); e.look.lerp(v1, 1 - Math.exp(-dt * 14)).normalize();
      e.bt -= dt; if (e.bt < 0) { e.bt = e.rate * (.4 + rnd()); e.bl = .2; } let b = 0; if (e.bl > 0) { e.bl -= dt; b = Math.sin((1 - e.bl / .2) * Math.PI); }
      if (L.grab > 0) b = Math.max(b, i % 3 === 0 ? 0 : 0); bl.array[i] = A < .2 ? 1 - A * 5 : b;
      v2.copy(e.p).add(e.look); m4.lookAt(v2, e.p, up); q1.setFromRotationMatrix(m4); const pulse = 1 + Math.sin(L.t * 2 + i) * .03; s1.set(e.r * pulse, e.r * pulse, e.r * pulse);
      m4.compose(e.p, q1, s1); eyes.setMatrixAt(i, m4); }
    eyes.instanceMatrix.needsUpdate = true; bl.needsUpdate = true;
    // arms: grope in slow waves; on a grab every arm on the near side lunges toward Elias, then they retract
    if (L.grab > 0) L.grab -= dt; const gk = L.grab > 0 ? Math.sin(Math.min(1, (1.1 - L.grab) / .35) * Math.PI * .5) * (L.grab < .4 ? L.grab / .4 : 1) : 0;
    const AR = L.arms;
    for (let i = 0; i < AR.d.length; i++) { const a = AR.d[i]; const wave = .5 + .5 * Math.sin(L.t * a.w + a.ph), ext = .32 + .45 * wave * wave + gk * .5;
      // reach direction: its own rest direction swaying, bent toward Elias when he is close or on a grab
      v1.copy(a.dir); v1.x += Math.sin(L.t * a.w * .7 + a.ph) * .35; v1.y += Math.sin(L.t * a.w * .9 + a.ph * 2) * .25; v1.y = Math.min(v1.y, .5); v2.copy(L.tg).sub(a.p).normalize(); v1.lerp(v2, .25 + gk * .7).normalize();
      const reach = a.len * 2 * Math.min(.98, ext); a.wr.copy(a.p).addScaledVector(v1, reach);
      // elbow: off the straight line, bowed outward/upward (two-bone, equal segments)
      const half = Math.sqrt(Math.max(0, a.len * a.len - (reach / 2) * (reach / 2))); v3.crossVectors(v1, up); if (v3.lengthSq() < 1e-4) v3.set(1, 0, 0); v3.normalize().multiplyScalar(a.sd); v2.crossVectors(v3, v1).normalize();
      a.el.copy(a.p).addScaledVector(v1, reach / 2).addScaledVector(v2, half * .8).addScaledVector(v3, half * .3);
      seg(AR.ua, i, a.p, a.el, a.th); seg(AR.fa, i, a.el, a.wr, a.th);
      // hand: along the forearm, fingers clench as it closes on its prey
      v3.copy(a.wr).sub(a.el).normalize(); q1.setFromUnitVectors(up, v3); s1.setScalar(a.th * 1.5 * (1 - gk * .15)); m4.compose(a.wr, q1, s1); AR.hd.setMatrixAt(i, m4); }
    AR.ua.instanceMatrix.needsUpdate = AR.fa.instanceMatrix.needsUpdate = AR.hd.instanceMatrix.needsUpdate = true;
    // mouths: open slowly and groan; gape on a grab
    let groan = 0; for (const m of L.mouths) { const o = Math.max(0, Math.sin(L.t * .55 + m.ph)) ** 2 * .9 + gk; if (o > .6 && m.open <= .6) groan = 1; m.open = o; m.m.scale.set(m.s, m.s * (.25 + .9 * Math.min(1.2, o)), m.s); }
    L.groanT -= dt; if (groan && L.groanT < 0 && A > .5) { L.groanT = 3 + rnd() * 3; G.sfx && G.sfx("growl", .55 + rnd() * .3); }
    L.back.material.opacity = A * (.7 + .3 * Math.sin(L.t * 2.3)); L.back.lookAt(v2.copy(G.cam.position)); L.light.intensity = A * (7 + 2.5 * Math.sin(L.t * 5.1) + gk * 6);
    // smoke rolling off it and embers rising
    if (w && G.FX) { const FX = G.FX, sc = L.g.scale.x; if (rnd() < dt * 14 * A) { v1.set((rnd() - .5) * 5, rnd() * 7, (rnd() - .3) * 2).multiplyScalar(sc).applyMatrix4(m4.makeRotationY(L.g.rotation.y)); FX.puff(w.x + v1.x, w.y + v1.y, w.z + v1.z, { s: 1.6, life: 2.8, vy: .7, c0: [.03, .015, .03], c1: [.09, .045, .06], a: .6 }); }
      if (rnd() < dt * 10 * A) FX.ember(w.x + (rnd() - .5) * 4 * sc, w.y + rnd() * 2, w.z + (rnd() - .5) * 2, { vy: 2 }); }
  };
  function seg(im, i, a, b, th) { v3.copy(b).sub(a); const l = v3.length(); v3.multiplyScalar(1 / (l || 1)); q1.setFromUnitVectors(up, v3); s1.set(th, l, th); m4.compose(a, q1, s1); im.setMatrixAt(i, m4); }
  LEGION.dispose = function (L) { L.g.parent && L.g.parent.remove(L.g); };
})();
