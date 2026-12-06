// MERCY 2.5D — enemies: the Count's men (each with a personality), the possessed and the demons, attack readability
// (weapon meshes, wind-up glints, swing arcs, visible crossbow bolts), attack tokens / circling, separation, and the
// per-personality yield / mercy / execute reactions of the SHARED INTERFACE (core calls e.onSpare(G) / e.onExecute(G)).
// Also COUNT.make(): Count Ruggero of Valcorvo as a nobleman of c.1300.
// Loaded after game.js; talks to it only through window.V3API (internals) — installed as soon as V3API exists.
(function () {
  "use strict";
  const rnd = Math.random, clamp = (v, a, b) => Math.max(a, Math.min(b, v)), lerp = (a, b, k) => a + (b - a) * k;
  let G = null, T = null, FX = null, V = null, inited = 0;
  const EN = window.ENEMIES = { MAXTOK: 2, tok: new Set(), types: {} };
  const MOB = () => !!(window.VCHAR && VCHAR.MOBILE);

  // ---------------- costumes (runtime CAST entries on the CC0 Quaternius rigs) ----------------
  const BROWN = [8, 55], GREEN = [60, 170];
  const SK = (c) => ({ MI_Superhero_Male: { color: c }, MI_Regular_Male: { color: c } });
  function casts() {
    const C = V.CAST; if (C.spearman) return;
    // the Count's foot-soldier: quilted gambeson of undyed linen, mail coif under a kettle hat, red-and-black livery hose
    C.spearman = { body: "male", parts: ["male_ranger", "hair_buzzed", "brows_m"], yaw: .42, hide: /Head_Hood/,
      robe: { color: 0x8c7a58, len: .5, top: .2, bot: .29, up: .12, kind: "cloth" }, coif: {},
      mats: Object.assign({ MI_Ranger: { filt: "contrast(1.1)", rules: [{ h: GREEN, to: 40, s: .35, l: .95 }, { h: BROWN, smin: .2, to: 355, s: .9, l: .55 }] }, MI_Hair: { color: 0x2a2018 } }, SK(0xdcae90)) };
    // a road ruffian hired with the Count's silver: patched russet, a brown hood lying on the shoulders, unkempt beard
    C.ruffian = { body: "male", parts: ["male_peasant", "hair_long", "hair_beard", "brows_m"], yaw: .42,
      mantle: { color: 0x4a3626, len: .62, arc: 1.4, hoodKind: "wool" },
      mats: Object.assign({ MI_Peasant: { filt: "contrast(1.2) saturate(.7)", rules: [{ smax: .22, lmin: .45, l: .62, to: 30, sa: .25 }, { h: BROWN, to: 18, s: .8, l: .62 }] }, MI_Hair: { color: 0x2c2118 } }, SK(0xc9a184)) };
    // a false pilgrim of the cult: black habit to the ankles, deep hood (shadowed face), rope girdle
    C.acolyte = { body: "male", parts: ["male_ranger", "brows_m"], yaw: .42, shadowFace: 1,
      robe: { color: 0x1a1418, len: 1.0, top: .18, bot: .36, up: .06, kind: "wool" },
      mats: Object.assign({ MI_Ranger: { rules: [{ h: GREEN, to: 345, sa: .25, l: .3 }, { to: 300, sa: .06, l: .38 }] }, MI_Hair: { color: 0x1a1418 } }, SK(0x3a2a30)) };
    // the Count's executioner-woodsman: huge, bare-armed in a leather jerkin and apron, shaved head, black beard
    C.brute = { body: "male", parts: ["male_peasant", "hair_buzzed", "hair_beard", "brows_m"], yaw: .42,
      mats: Object.assign({ MI_Peasant: { filt: "contrast(1.25)", rules: [{ smax: .22, lmin: .45, l: .7, to: 32, sa: .35 }, { h: BROWN, to: 20, s: 1.1, l: .55 }] }, MI_Hair: { color: 0x120e0c } }, SK(0xc08a6c)) };
    // a crossbowman of the garrison: green-grey cote, red chaperon hood, quiver at the hip
    C.xbow = { body: "male", parts: ["male_ranger", "hair_parted", "brows_m"], yaw: .42, hide: /Head_Hood/,
      mats: Object.assign({ MI_Ranger: { rules: [{ h: GREEN, to: 95, s: .45, l: .7 }, { h: BROWN, smin: .2, to: 28, s: .8, l: .7 }] }, MI_Hair: { color: 0x5a3a20 } }, SK(0xe0b498)) };
    // a man possessed and burning (firebrand): charred peasant
    C.burning = { body: "male", parts: ["male_peasant", "hair_buzzed", "brows_m"], yaw: .42,
      mats: Object.assign({ MI_Peasant: { filt: "brightness(.45) contrast(1.4)", rules: [{ to: 15, sa: .3, l: .5 }] }, MI_Hair: { color: 0x0a0806 } }, SK(0x3a2620)) };
    // COUNT RUGGERO OF VALCORVO: black silk-wool surcoat over a crimson cote, a crimson mantle with a vair collar,
    // grey-streaked kept beard, pale skin. Props (circlet, gilt belt, sword, arms on the breast, eyes, shadow) in COUNT.make.
    C.ruggero = { body: "male", parts: ["male_ranger", "hair_long", "hair_beard", "brows_m"], yaw: .42, hide: /Head_Hood/,
      robe: { color: 0x141018, len: 1.0, top: .19, bot: .37, up: .14, kind: "cloth" },
      mantle: { color: 0x5c0c12, len: 1.12, arc: 1.95, kind: "wool", hoodKind: "fur", hoodColor: 0xd6d2cc },
      mats: Object.assign({ MI_Ranger: { filt: "contrast(1.2)", rules: [{ h: GREEN, to: 352, s: 1.4, l: .55 }, { h: BROWN, smin: .2, to: 330, sa: .1, l: .32 }] }, MI_Hair: { color: 0x332c2a } }, SK(0xe6d2ca)) };
  }

  // ---------------- props (shared geometry + materials, built once) ----------------
  const P = {};
  function propsInit() {
    const steel = V.propMat("steel", 0x9a9ea6, { r: .4, m: .8 }), dark = V.propMat("steel", 0x55575c, { r: .5 }), ash = V.propMat("wood", 0x7a5a36), oak = V.propMat("wood", 0x4a3420),
      lea = V.propMat("leather", 0x3a2618, { rep: [.5, 1.5] }), gold = V.propMat("brass", 0xc8a040);
    P.mat = { steel, dark, ash, oak, lea, gold };
    const cyl = (r0, r1, h, n = 8) => new T.CylinderGeometry(r0, r1, h, n);
    P.geo = { shaft: cyl(.018, .022, 2.3), leaf: new T.ConeGeometry(.035, .26, 4), socket: cyl(.022, .026, .12, 6),
      club: cyl(.055, .028, .78, 7), knot: new T.DodecahedronGeometry(.045), axeH: cyl(.024, .03, 1.1, 8), falch: null, guard: new T.BoxGeometry(.16, .022, .03), grip: cyl(.018, .018, .12, 6),
      stock: new T.BoxGeometry(.05, .62, .07), prod: null, bolt: cyl(.008, .008, .42, 5), boltH: new T.ConeGeometry(.016, .07, 4), fletch: new T.BoxGeometry(.04, .07, .002) };
    // falchion: single-edged, broadening to a clipped point (extruded profile)
    const fs = new T.Shape(); fs.moveTo(-.014, 0); fs.lineTo(.016, 0); fs.lineTo(.03, .5); fs.quadraticCurveTo(.034, .6, -.008, .68); fs.lineTo(-.012, .6); fs.lineTo(-.014, 0);
    P.geo.falch = new T.ExtrudeGeometry(fs, { depth: .006, bevelEnabled: true, bevelThickness: .002, bevelSize: .003, bevelSegments: 1 }); P.geo.falch.translate(0, .07, -.003);
    // axe head: a bearded woodsman's axe
    const ax = new T.Shape(); ax.moveTo(0, -.05); ax.lineTo(.08, -.07); ax.quadraticCurveTo(.2, -.16, .22, -.02); ax.quadraticCurveTo(.23, .08, .17, .12); ax.lineTo(.08, .05); ax.lineTo(0, .05); ax.lineTo(0, -.05);
    P.geo.axe = new T.ExtrudeGeometry(ax, { depth: .014, bevelEnabled: true, bevelThickness: .004, bevelSize: .004, bevelSegments: 1 }); P.geo.axe.translate(0, 0, -.007);
    const pr = new T.TorusGeometry(.34, .014, 5, 16, Math.PI * .7); pr.rotateZ(Math.PI * .15); P.geo.prod = pr;
    // kettle hat (chapel de fer): lathe profile, y up from the brim
    const prof = [[0, .17], [.05, .165], [.1, .145], [.125, .1], [.135, .05], [.14, .025], [.17, .012], [.235, -.02], [.255, -.04], [.25, -.045], [.22, -.025], [.16, .004], [.13, .016], [.123, .05], [.112, .1], [.085, .14], [.04, .155], [0, .16]].map((p) => new T.Vector2(p[0], p[1]));
    P.geo.kettle = new T.LatheGeometry(prof, 22);
    // swing arc: a crescent ribbon in the XY plane (x forward, y up), drawn additively for a few frames
    const N = 18, pos = [], al = [], idx = [];
    for (let i = 0; i <= N; i++) { const q = i / N, a = Math.PI * (.62 - 1.05 * q); for (let j = 0; j < 2; j++) { const r = j ? 1 : .55 + .25 * Math.sin(q * Math.PI); pos.push(Math.cos(a) * r, Math.sin(a) * r, 0); al.push(Math.sin(q * Math.PI) * (j ? 1 : 0)); } }
    for (let i = 0; i < N; i++) { const a = i * 2; idx.push(a, a + 1, a + 2, a + 1, a + 3, a + 2); }
    const sg = new T.BufferGeometry(); sg.setAttribute("position", new T.Float32BufferAttribute(pos, 3)); sg.setAttribute("al", new T.Float32BufferAttribute(al, 1)); sg.setIndex(idx); P.geo.swoosh = sg;
    P.swooshes = []; for (let i = 0; i < 8; i++) { const m = new T.Mesh(sg, new T.ShaderMaterial({ transparent: true, depthWrite: false, blending: T.AdditiveBlending, side: T.DoubleSide, uniforms: { c: { value: new T.Color(1, .85, .6) }, a: { value: 0 } },
      vertexShader: "attribute float al; varying float vA; void main(){ vA=al; gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.); }", fragmentShader: "uniform vec3 c; uniform float a; varying float vA; void main(){ gl_FragColor=vec4(c*vA*a*1.6, 1.); }" }));
      m.visible = false; m.frustumCulled = false; m.renderOrder = 8; G.scene.add(m); P.swooshes.push({ m, t: 1, d: .2 }); }
    // crossbow bolts in flight (pooled meshes)
    P.bolts = []; const bm = V.propMat("wood", 0x8a6a40), fm = new T.MeshStandardMaterial({ color: 0xd8d0c0, roughness: .9, side: T.DoubleSide });
    for (let i = 0; i < 6; i++) { const g = new T.Group(); const sh = new T.Mesh(P.geo.bolt, bm); sh.rotation.z = Math.PI / 2; const hd = new T.Mesh(P.geo.boltH, dark); hd.rotation.z = -Math.PI / 2; hd.position.x = .24;
      const f1 = new T.Mesh(P.geo.fletch, fm); f1.position.x = -.18; f1.rotation.z = Math.PI / 2; const f2 = f1.clone(); f2.rotation.x = Math.PI / 2; g.add(sh, hd, f1, f2); g.visible = false; G.scene.add(g); P.bolts.push({ g, live: 0 }); }
    // aim line for crossbows (one per shooter; shared geometry)
    P.geo.aim = new T.PlaneGeometry(1, .03); P.geo.aim.translate(.5, 0, 0);
  }
  function grp(parts) { const g = new T.Group(); for (const [geo, mat, x, y, z, rx, ry, rz] of parts) { const m = new T.Mesh(geo, mat); m.position.set(x || 0, y || 0, z || 0); m.rotation.set(rx || 0, ry || 0, rz || 0); m.castShadow = true; g.add(m); } return g; }
  const W = {
    spear: () => grp([[P.geo.shaft, P.mat.ash, 0, .35, 0], [P.geo.socket, P.mat.dark, 0, 1.52, 0], [P.geo.leaf, P.mat.steel, 0, 1.7, 0]]),
    club: () => { const g = grp([[P.geo.club, P.mat.oak, 0, .32, 0], [P.geo.grip, P.mat.lea, 0, -.04, 0]]); for (let i = 0; i < 5; i++) { const k = new T.Mesh(P.geo.knot, P.mat.oak); const a = i * 2.4; k.position.set(Math.cos(a) * .045, .45 + i * .06, Math.sin(a) * .045); g.add(k); } return g; },
    falchion: () => grp([[P.geo.falch, P.mat.steel, 0, 0, 0], [P.geo.guard, P.mat.dark, 0, .065, 0], [P.geo.grip, P.mat.lea, 0, 0, 0]]),
    axe: () => grp([[P.geo.axeH, P.mat.ash, 0, .38, 0], [P.geo.axe, P.mat.steel, .02, .86, 0]]),
    crossbow: () => grp([[P.geo.stock, P.mat.oak, 0, .2, 0], [P.geo.prod, P.mat.dark, 0, .44, 0, Math.PI / 2, 0, 0], [P.geo.bolt, P.mat.ash, 0, .32, .045]]),
    kettle: () => grp([[P.geo.kettle, P.mat.steel, 0, 0, 0]]),
  };
  // weapons ride the hand bone (local offset), so every clip carries them and they never drift
  const _a = new THREE.Vector3(), _b = new THREE.Vector3(), _c = new THREE.Vector3(), _s = new THREE.Vector3();
  // hand-bone frame (Quaternius UE rig): fingers run along local +Y, index→pinky across local Z, so a fist grips a rod
  // lying along ±Z; the weapon's +Y is turned onto that axis (right hand +Z, left hand -Z). Offsets are in metres.
  function inHand(e, obj, bone = "hand_r", o = {}) { const hb = e.m.bone(bone); if (!hb || !obj) return; hb.updateWorldMatrix(true, false); hb.getWorldScale(_s); const sx = _s.x || 1, L = /_l$/.test(bone) ? -1 : 1;
    hb.add(obj); obj.position.set((o.x || 0) / sx, (o.y != null ? o.y : .085) / sx, (o.z || 0) / sx); obj.rotation.set(o.rx != null ? o.rx : -L * Math.PI / 2, o.ry || 0, o.rz || 0); obj.scale.setScalar((o.s || 1) / sx); obj.userData.home = bone; }
  function onHead(e, obj, dy, sc) { const m = e.m, hb = m.bone("Head"); if (!hb) return; m.g.updateMatrixWorld(true); G.boneW(m, "Head", _a);
    obj.position.set(_a.x, _a.y + dy, _a.z); obj.rotation.set(0, m.g.rotation.y, 0); obj.scale.setScalar(sc); G.scene.add(obj); hb.attach(obj); }
  // lay a weapon on the ground before the man (it leaves the hand)
  function dropW(e, obj, side = 1, upright = 0) { if (!obj || obj.userData.down) return; obj.userData.down = 1; const w = G.wpos({ br: e.br, s: e.s + e.f * .9 * side, lat: (e.lat || 0) + .3 });
    G.scene.attach(obj); obj.scale.setScalar(1); if (upright) { obj.position.set(w.x, w.gy - .35, w.z); obj.rotation.set(.08, 0, .06); }
    else { obj.position.set(w.x, w.gy + .04, w.z); obj.rotation.set(0, Math.atan2(w.tx, w.tz), Math.PI / 2); } G.sfx("block", .45); FX.dust(w.x, w.gy, w.z, 5, 1); }

  // ---------------- readability FX ----------------
  function glint(p, k = 1, c = [1, .95, .7]) { FX.dot.add({ x: p.x, y: p.y, z: p.z, vx: 0, vy: 0, vz: 0, life: .06, max: .06, s0: .9 * k, s1: .9 * k, c0: c, a: 1, r: 0, fin: .01, fo: 9 }); }
  function tipOf(obj, len, out) { out.set(0, len, 0); return obj.localToWorld(out); }
  // a visible swing: crescent arc in front of the foe (the hitbox is exactly this reach)
  function swoosh(e, reach, y, col, dur = .2, flip = 0) { const s = P.swooshes.find((x) => x.t >= x.d) || P.swooshes[0]; const w = G.wpos(e);
    s.m.position.set(w.x, w.y + y, w.z); s.m.rotation.set(0, Math.atan2(-w.tz * e.f, w.tx * e.f), flip ? Math.PI : 0); s.m.scale.set(reach, reach * .7, 1);
    s.m.material.uniforms.c.value.setRGB(col[0], col[1], col[2]); s.t = 0; s.d = dur; s.m.visible = true; }
  // a thrust: a short straight streak along the path
  function streak(e, reach, y, col) { const s = P.swooshes.find((x) => x.t >= x.d) || P.swooshes[0]; const w = G.wpos(e);
    s.m.position.set(w.x + w.tx * e.f * .3, w.y + y, w.z + w.tz * e.f * .3); s.m.rotation.set(0, Math.atan2(-w.tz * e.f, w.tx * e.f), 0); s.m.scale.set(reach, .12, 1);
    s.m.material.uniforms.c.value.setRGB(col[0], col[1], col[2]); s.t = 0; s.d = .16; s.m.visible = true; }
  // the attack token: at most MAXTOK foes wind up / strike at once; the rest circle
  function token(e) { if (EN.tok.has(e)) return true; if (EN.tok.size < EN.MAXTOK) { EN.tok.add(e); return true; } return false; }
  function free(e) { EN.tok.delete(e); }
  // anticipation -> strike -> recovery from ONE clip, so the hit lands on the visible blow: during the wind-up the attack
  // clip is scrubbed (ease-out) to its cocked pose just before the swing (COCK, clip seconds, measured from the hand_r
  // speed peak of each clip) and held there trembling; the strike then releases it at atkSp from that very frame.
  // [scrub from, scrub to (cocked pose), release at, contact] in clip seconds. TreeChopping: the raise (end of the
  // loop) is the wind-up, and its first frame equals the raised pose, so the chop is released from 0.
  const COCK = { Sword_Dash: [0, .19, .19, .31], Sword_Regular_A: [0, .15, .15, .25], Sword_Regular_B: [0, .12, .12, .22], Sword_Attack: [0, .26, .26, .36],
    OverhandThrow: [0, .18, .18, .27], Punch_Cross: [0, .13, .13, .21], TreeChopping_Loop: [.42, .95, 0, .12] };
  function scrub(an, n, time) { if (an.cur !== n) an.play(n, { once: 1, restart: 1, speed: 0, fade: .14 }); for (const mx of an.m) { const a = an.act(mx, n); if (a) { a.timeScale = 0; a.time = time; a.paused = false; } } }
  function release(an, n, sp, at) { for (const mx of an.m) { const a = an.act(mx, n); if (a) { a.time = at; a.timeScale = sp; } } }
  const atkName = (e, C) => (e.n ? (C.atkA2 || C.atkA) : C.atkA);
  // seconds from the release to the visible contact, at strike speed
  const hitAfter = (e, C) => { const ck = COCK[atkName(e, C)]; return !ck || !e.cocked ? C.hitT : Math.max(.04, (ck[3] - ck[2]) / (C.atkSp || 1)); };
  // per-frame shared work, run once per tick from whichever foe updates first
  let lastT = -1;
  EN.tick = function (dt) { const t = G.time; if (t === lastT) return; lastT = t;
    for (const s of P.swooshes) if (s.t < s.d) { s.t += dt; const k = 1 - s.t / s.d; s.m.material.uniforms.a.value = k * k; if (s.t >= s.d) s.m.visible = false; }
    for (const e of EN.tok) if (!e.alive || e.destroyed || !e.active) EN.tok.delete(e);
    for (const b of P.bolts) if (b.live) boltStep(b, dt); };
  const BQ = { br: "", s: 0, y: 0, lat: 0 }, BW = {}; // bolt-trail scratch (no per-frame allocation)
  function boltShoot(e, y) { const b = P.bolts.find((x) => !x.live); if (!b) return; Object.assign(b, { live: 1, br: e.br, s: e.s + e.f * .7, y, vs: e.f * 17, lat: e.lat || 0, t: 0 }); const w = G.wpos(b, BW); b.g.position.set(w.x, w.y, w.z); b.g.rotation.set(0, Math.atan2(-w.tz * Math.sign(b.vs), w.tx * Math.sign(b.vs)), 0); b.g.visible = true; } // placed before its first visible frame (no pop from the pool)
  function boltStep(b, dt) { const E = G.E; b.t += dt; b.s += b.vs * dt; const w = G.wpos(b); b.g.position.set(w.x, w.y, w.z); b.g.rotation.set(0, Math.atan2(-w.tz * Math.sign(b.vs), w.tx * Math.sign(b.vs)), 0);
    // a readable flight streak: two pale motion dots per frame along its path (behind the head)
    for (let k = 0; k < 2; k++) { BQ.br = b.br; BQ.s = b.s - Math.sign(b.vs) * (k * .25 + .1); BQ.y = b.y; BQ.lat = b.lat; const w2 = G.wpos(BQ, BW); FX.dot.add({ x: w2.x, y: w2.y, z: w2.z, vx: 0, vy: 0, vz: 0, life: .16, max: .16, s0: .16, s1: .03, c0: [1, .92, .75], a: .75, r: 0, fin: .01 }); }
    let end = b.t > 1.6;
    if (!end && E.br === b.br && Math.abs(G.dS(b, E)) < .5 && b.y > E.y - .1 && b.y < E.y + 1.8 && !E.dead) { end = 1;
      if (E.st === "guard" && Math.sign(-b.vs) === E.f) { G.sfx("block", 1); FX.spark(w.x, w.y, w.z, 12, [1, .85, .5], 5); } else G.hurtPlayer(1, -b.vs); }
    if (end) { b.live = 0; b.g.visible = false; if (b.t <= 1.6) FX.spark(w.x, w.y, w.z, 6, [1, .8, .5], 3); } }

  // ---------------- the Count's men ----------------
  // personality: coward (flees when hurt, sobs and crawls home), zealot (rises once more, spits on mercy, later lays the
  // weapon down), proud (taunts and blocks; breaks his weapon when spared), brute (charges; weeps when spared),
  // penitent (hesitates before he shoots; prays with joined hands when spared)
  const TYPES = EN.types = {
    soldier: { cast: "spearman", h: 1.82, hp: 6, pers: "proud", wpn: "spear", reach: 2.75, hold: 3.6, sp: 1.5, run: 3.1, walk: "Walk_Formal_Loop", idle: "Idle_Loop",
      windA: "Sword_Idle", windT: .62, atkA: "Punch_Cross", atkSp: 1.1, hitT: .26, lunge: 4.6, thrust: 1, taunt: ["Idle_FoldArms_Loop", "Idle_Rail_Call"], blockA: "Sword_Block", hat: 1, col: [1, .9, .65],
      lines: ["Kneel to Count Ruggero!", "A shepherd's whelp with a blade?", "Come, then. Show me."] },
    bandit: { cast: "ruffian", h: 1.74, hp: 4, pers: "coward", wpn: "club", reach: 1.75, hold: 3, sp: 1.9, run: 3.6, walk: "Walk_Loop", idle: "Idle_Loop",
      windA: "Sword_Idle", windT: .42, atkA: "Sword_Regular_A", atkA2: "Sword_Regular_B", atkSp: 1.2, hitT: .22, lunge: 2.5, combo: 2, col: [1, .8, .55],
      lines: ["Your purse, boy!", "The Count pays for heads…", "Easy now… easy…"] },
    zealot: { cast: "acolyte", h: 1.8, hp: 5, pers: "zealot", wpn: "falchion", torch: 1, reach: 1.95, hold: 2.6, sp: 2, run: 3.4, walk: "Walk_Loop", idle: "Idle_Torch_Loop",
      windA: "Sword_Idle", windT: .55, atkA: "Sword_Attack", atkSp: 1.4, hitT: .24, lunge: 2.8, throwA: "OverhandThrow", col: [1, .45, .2],
      lines: ["The fire purifies!", "Burn, and be clean!", "He comes. The Master comes."] },
    brute: { cast: "brute", h: 2.04, hp: 9, pers: "brute", wpn: "axe", heavy: 1, rad: .62, reach: 2.4, hold: 2.2, sp: 1.25, run: 3, walk: "Walk_Loop", idle: "Idle_Loop",
      windA: "Sword_Idle", windT: .8, atkA: "TreeChopping_Loop", atkSp: 1, atkEnd: .5, hitT: .34, lunge: 2, charge: 1, col: [1, .7, .4],
      lines: ["RAAAH!", "I'll split you like kindling.", "Hold still."] },
    crossbow: { cast: "xbow", h: 1.78, hp: 4, pers: "penitent", wpn: "crossbow", ranged: 1, reach: 1.5, hold: 8, sp: 1.6, run: 3, walk: "Walk_Loop", idle: "Idle_Loop", hood: 0x7a1a14,
      windA: "Spell_Simple_Enter", windT: .9, atkA: "Spell_Simple_Shoot", atkSp: 1, hitT: .2, col: [1, .3, .2],
      lines: ["God forgive me…", "Stay back, boy, please…", "I only follow orders."] },
  };
  const MIX = ["zealot", "soldier", "bandit", "zealot", "crossbow", "soldier", "brute", "bandit"]; // "cultist" spawns draw from the band
  function variantFor(br, s) { let h = 0; const k = br + ":" + Math.round(s); for (let i = 0; i < k.length; i++) h = (h * 31 + k.charCodeAt(i)) | 0; return MIX[Math.abs(h) % MIX.length]; }

  function mkMan(kind, br, s, o = {}) {
    const C = TYPES[kind], e = G.baseFoe(kind === "zealot" ? "cultist" : kind, br, s, { hp: C.hp, max: C.hp, hh: C.h, rad: C.rad || .5, human: 1, heavy: C.heavy || 0, personality: C.pers, cfg: C, keep: 1, var: kind });
    e.m = G.mkHuman(C.cast, C.h, o.tint); e.m.anim.play(C.idle, { fb: "Idle_Loop", at: rnd() });
    e.wpn = W[C.wpn](); inHand(e, e.wpn, "hand_r", C.wpn === "spear" ? { y: .09, z: -.0 } : {});
    if (C.hat) { e.hat = W.kettle(); onHead(e, e.hat, .06 * C.h / 1.78, C.h / 1.78 * .84); }
    if (C.torch) { e.torchW = torchMesh(); inHand(e, e.torchW, "hand_l"); e.tip = new T.Vector3(); }
    e.update = (dt, d) => manAI(e, dt, d); e.onHit = (dmg, kind2) => manHit(e, dmg, kind2); e.post = (dt) => manPost(e, dt); e.fx = (dt) => manFx(e, dt);
    e.guard = () => manGuard(e);
    e.onSpare = (g) => spare(e, g); e.onExecute = (g) => execute(e, g); e.onYield = (g) => yieldPose(e);
    e.cleanup = () => free(e);
    return e;
  }
  function torchMesh() { const g = grp([[P.geo.torch || (P.geo.torch = new T.CylinderGeometry(.022, .026, .66, 6)), P.mat.oak, 0, .22, 0]]); const head = new T.Mesh(new T.CylinderGeometry(.06, .045, .14, 6), P.torchM || (P.torchM = new T.MeshStandardMaterial({ color: 0x241408, roughness: .95, emissive: 0x401000 }))); head.position.y = .58; g.add(head); return g; }
  function say1(e, s, col = "#f0d8b0") { G.floatText(e, s, col, 2.2, 14); }
  function face(e, d) { e.f = Math.sign(d) || e.f; }
  function manAI(e, dt, d) {
    const C = e.cfg, an = e.m.anim, ad = Math.abs(d), E = G.E; EN.tick(dt);
    switch (e.st) {
      case "idle": an.play(C.idle, { fb: "Idle_Loop" }); if (ad < (C.ranged ? 17 : 15)) { e.st = "chase"; e.t = 0; if (rnd() < .6) say1(e, C.lines[(rnd() * C.lines.length) | 0]); } return;
      case "chase": { face(e, d); const want = C.ranged ? C.hold : C.reach * .8; const far = ad > want + 1.2;
        if (!far && !token(e) && !C.ranged) { e.st = "circle"; e.t = 0; e.cw = rnd() < .5 ? 1 : -1; return; }
        e.vs = far ? e.f * (ad > 7 ? C.run : C.sp) : ad < want - 1 ? -e.f * C.sp * .8 : 0;
        an.play(Math.abs(e.vs) < .2 ? C.idle : ad > 7 ? "Jog_Fwd_Loop" : C.walk, { fb: "Walk_Loop" });
        e.cd -= dt; if (e.cd <= 0 && ad <= want + 1.2 && (C.ranged || token(e))) start(e, ad);
        else if (C.charge && e.cd <= 0 && ad > 4 && ad < 9 && token(e)) { e.st = "roar"; e.t = 0; e.vs = 0; an.play("Idle_Rail_Call", { restart: 1, fb: "Idle_Loop" }); G.sfx("growl", 1.1); say1(e, C.lines[0], "#ffb080"); }
        else if (C.throwA && e.cd <= -1.2 && ad > 5 && ad < 11) { e.st = "throw"; e.t = 0; e.vs = 0; e.hd = 0; an.play(C.throwA, { once: 1, restart: 1, fb: "Spell_Simple_Shoot" }); }
        return; }
      case "circle": { face(e, d); // wait your turn: hold just out of reach, sidle in and out, taunt
        const want = C.hold + Math.sin(e.t * 1.3 + e.home) * .6; e.vs = (ad > want + .4 ? 1 : ad < want - .4 ? -1 : 0) * e.f * C.sp * .7;
        if (C.taunt && e.t > 1.6 && rnd() < dt * .35 && Math.abs(e.vs) < .1) { e.st = "taunt"; e.t = 0; an.play(C.taunt[(rnd() * 2) | 0], { restart: 1, fb: "Idle_Loop" }); say1(e, C.lines[(rnd() * C.lines.length) | 0]); return; }
        an.play(Math.abs(e.vs) > .2 ? C.walk : C.idle, { fb: "Idle_Loop", speed: Math.abs(e.vs) > .2 && e.vs * e.f < 0 ? -.8 : 1 });
        if (token(e)) { e.st = "chase"; e.cd = Math.min(e.cd, .25 + rnd() * .4); } return; }
      case "taunt": e.vs = 0; face(e, d); if (e.t > 1.7 || ad < 1.8) { e.st = "circle"; e.t = 0; } return;
      case "block": e.vs = -e.f * (e.t < .15 ? 2.5 : 0); an.play(C.blockA || "Sword_Block", { fb: "Idle_Loop" }); if (e.t > .55) { e.st = "riposte"; e.t = 0; } return;
      case "riposte": if (token(e)) start(e, ad, .25); else { e.st = "circle"; e.t = 0; } return;
      case "roar": e.vs = 0; face(e, d); e.tell = 1; if (rnd() < dt * 18) { const w = G.wpos(e); FX.dust(w.x - w.tx * e.f * .4, w.gy, w.z - w.tz * e.f * .4, 1, 1.2); }
        if (e.t > .7) { e.st = "charge"; e.t = 0; e.hd = 0; an.play("Sprint_Loop", { fb: "Jog_Fwd_Loop" }); G.sfx("growl", .9); } return;
      case "charge": { e.vs = e.f * 7.5; if (rnd() < dt * 26) { const w = G.wpos(e); FX.dust(w.x, w.gy, w.z, 1, 1.4); }
        if (!e.hd && d * e.f > -.2 && ad < 1.1 && E.y < 1.4) { e.hd = 1; G.hurtPlayer(1, -d); G.shake = Math.max(G.shake, .5); }
        if (e.t > 1.3 || (e.hd && e.t > .2) || d * e.f < -1.2) { e.st = "tired"; e.t = 0; e.vs = e.f * 2; an.play("Hit_Chest", { once: 1, restart: 1, speed: .6 }); free(e); } return; }
      case "wind": { e.vs = 0; face(e, d); e.tell = 1; const n = atkName(e, C), ck = C.ranged ? null : COCK[n];
        if (ck && an.has(n)) { const k = Math.min(1, e.t / Math.max(.08, e.windT * .7)); scrub(an, n, ck[0] + (ck[1] - ck[0]) * (1 - (1 - k) * (1 - k) * (1 - k)) - (k >= 1 ? .01 * (1 + Math.sin(e.t * 40)) : 0)); e.cocked = 1; } else e.cocked = 0;
        if (e.t > e.windT) { e.st = "strike"; e.t = 0; e.hd = 0; if (e.cocked) release(an, n, C.atkSp || 1, ck[2]); else an.play(n, { once: 1, restart: 1, speed: C.atkSp, fb: "Sword_Attack" }); G.sfx(C.ranged ? "throw" : "swing", C.heavy ? 1.3 : 1); } return; }
      case "strike": {
        if (C.ranged) { e.vs = 0; if (!e.hd && e.t > C.hitT) { e.hd = 1; boltShoot(e, 1.35); G.sfx("block", .5); } if (e.t > .7) { e.st = "reload"; e.t = 0; free(e); an.play("PickUp_Table", { once: 1, restart: 1, speed: .7, fb: "Interact" }); } return; }
        e.vs = ad > e.rad + .5 ? e.f * (e.t < .2 ? C.lunge : 0) : 0; // never slide through Elias
        if (!e.hd && e.t > hitAfter(e, C)) { e.hd = 1; const fr = d * e.f;
          if (C.thrust) streak(e, C.reach, 1.25, C.col); else swoosh(e, C.reach, 1.05, C.col, C.heavy ? .26 : .2, e.n % 2);
          if (fr > -.4 && fr < C.reach && Math.abs(E.y) < 1.4) { G.hurtPlayer(1, -d); if (C.heavy) { G.shake = Math.max(G.shake, .55); G.hitstop = Math.max(G.hitstop, .06); } }
          else if (C.heavy) { const w = G.wpos({ br: e.br, s: e.s + e.f * C.reach * .8 }); FX.dust(w.x, w.gy, w.z, 10, 2.5); G.sfx("boom", .4); } }
        if (e.t > (C.atkEnd || (C.heavy ? 1 : .62))) { e.n = (e.n || 0) + 1; if (C.combo && e.n < C.combo && ad < C.reach + .6) { e.st = "wind"; e.t = 0; e.windT = .18; } else { e.n = 0; e.st = "recover"; e.t = 0; free(e); an.play(C.idle, { fb: "Idle_Loop", fade: .25 }); } } return; }
      case "recover": case "tired": e.vs *= Math.exp(-dt * 6); if (e.t > (C.heavy ? 1.2 : .7)) { e.st = "chase"; e.t = 0; e.cd = .8 + rnd() * 1.2; } return;
      case "reload": e.vs = 0; if (e.t > 1.3) { e.st = "chase"; e.t = 0; e.cd = 1 + rnd(); an.play(C.idle, { fb: "Idle_Loop" }); } return;
      case "hesitate": e.vs = 0; an.play("Idle_No_Loop", { fb: "Idle_Loop" }); if (e.t > 1.6) { e.st = "chase"; e.t = 0; e.cd = .6 + rnd(); } return;
      case "throw": e.vs = 0; if (!e.hd && e.t > .45) { e.hd = 1; const tt = ad / 7; G.projs.push({ br: e.br, s: e.s + e.f * .5, y: 1.7, vs: e.f * 7, vy: 4.5 + (tt * 16 / 2 - 4.5) * .5, g: 16, kind: "bomb", t: 0 }); G.sfx("throw"); }
        if (e.t > 1) { e.hd = 0; e.st = "chase"; e.t = 0; e.cd = 1.4 + rnd(); } return;
      case "flee": { e.f = -Math.sign(d) || e.f; e.vs = e.f * C.run * 1.1; an.play("Sprint_Loop", { fb: "Jog_Fwd_Loop" }); if (rnd() < dt * .8) say1(e, ["Mercy!", "Not me, not me!", "Mother of God…"][(rnd() * 3) | 0], "#e8e0c8");
        if (e.t > 2.6 || ad > 12) { e.st = "cower"; e.t = 0; an.play("Crouch_Idle_Loop", { restart: 1, fb: "Idle_Loop" }); } return; }
      case "cower": e.vs = 0; face(e, d); if (e.t > 2.2 || ad < 1.6) { e.st = "chase"; e.t = 0; e.cd = .2; } return;
      case "rise": e.vs = 0; if (e.t > 1.6) { e.st = "chase"; e.t = 0; e.cd = .3; an.play("Sprint_Loop", { fb: "Jog_Fwd_Loop" }); } return;
      default: e.st = "chase";
    }
  }
  function start(e, ad, wt) { const C = e.cfg; e.vs = 0; e.hd = 0; e.n = 0; e.t = 0;
    if (C.ranged && e.personality === "penitent" && rnd() < .3) { e.st = "hesitate"; say1(e, C.lines[0], "#e8e0c8"); free(e); return; }
    e.st = "wind"; e.windT = wt || C.windT; e.m.anim.play(C.windA, { restart: 1, fb: "Sword_Idle" }); if (C.heavy) G.sfx("growl", .7); }
  function manGuard(e) { const C = e.cfg; if (!e.alive || !C.blockA) return false; const d = G.dS(e, G.E); if ((Math.sign(d) || 1) !== e.f) return false;
    if (e.st === "block") return true; if ((e.st === "circle" || e.st === "taunt" || e.st === "recover") && rnd() < .45) { e.st = "block"; e.t = 0; e.m.anim.play(C.blockA, { restart: 1, fb: "Idle_Loop" }); return true; } return false; }
  function manHit(e, dmg, kind) {
    if (e.st === "wind" || e.st === "strike") { if (!e.cfg.heavy) free(e); }
    // zealot: will not yield until beaten twice — he goes down, then rises burning with faith
    if (e.personality === "zealot" && e.hp <= 0 && !e.rose) { e.rose = 1; e.hp = Math.ceil(e.max * .6); e.st = "rise"; e.t = 0; e.stun = 0; e.kb = 0; e.vs = 0; free(e);
      e.m.anim.play("LayToIdle", { once: 1, restart: 1, fb: "Hit_Knockback" }); G.sfx("growl", .7); setTimeout(() => e.alive && say1(e, "Not yet! The fire is in me!", "#ff9a60"), 700);
      for (const m of e.m.mats) if (m.emissive) { m.userData.em = new T.Color(.12, .03, 0); m.emissive.copy(m.userData.em); } e.cfg = Object.assign({}, e.cfg, { windT: .4, atkSp: 1.6, sp: 2.4 }); return; }
    if (e.personality === "coward" && e.hp > 0 && e.hp <= 1.5 && !e.fled) { e.fled = 1; e.st = "flee"; e.t = 0; free(e); }
    if (e.hp > 0 && e.cfg.heavy && rnd() < .3) e.m.anim.play("Hit_Head", { once: 1, restart: 1, fb: "Hit_Chest" });
  }
  // separation: foes never stand inside each other or inside Elias
  function separate(e, dt) { if (!e.alive || e.fly || e.boss) return; const E = G.E;
    for (const o of G.foes) { if (o === e || !o.alive || o.fly || o.boss || o.br !== e.br) continue; const dd = e.s - o.s, r = (e.rad + o.rad) * .9; if (Math.abs(dd) < r) e.s += (Math.sign(dd) || (e.home > o.home ? 1 : -1)) * Math.min(r - Math.abs(dd), dt * 2.5); }
    if (E.br === e.br && E.y < 1 && e.st !== "charge") { const dd = e.s - E.s, r = e.rad + .32; if (Math.abs(dd) < r) e.s += (Math.sign(dd) || -E.f) * Math.min(r - Math.abs(dd), dt * 4); } }
  function manPost(e, dt) { EN.tick(dt); separate(e, dt);
    if (!e.alive) { if (!e.yP && (e.st === "yield" || e.st === "repent")) { e.yP = 1; yieldPose(e); } if (e.react) react(e, dt); free(e); }
    if (e.shake) { const k = e.shake * Math.sin(G.time * 38); e.m.inst.root.position.x = k * .012; } }
  function manFx(e, dt) { const C = e.cfg;
    if (e.tell && e.wpn && !e.wpn.userData.down) { e.tell = 0; tipOf(e.wpn, C.wpn === "spear" ? 1.75 : C.wpn === "axe" ? .9 : C.wpn === "crossbow" ? .45 : .62, _a); glint(_a, .7 + .3 * Math.sin(G.time * 30), C.col); }
    if (C.ranged && e.alive && e.st === "wind") { // the aim: a thin red line along the bolt's path
      if (!e.aim) { e.aim = new T.Mesh(P.geo.aim, new T.MeshBasicMaterial({ color: 0xff2a10, transparent: true, opacity: .5, blending: T.AdditiveBlending, depthWrite: false, toneMapped: false, side: T.DoubleSide })); e.m.g.add(e.aim); }
      e.aim.visible = true; e.aim.position.set(0, 1.35 / e.m.g.scale.y, .5); e.aim.rotation.set(0, -Math.PI / 2, 0); e.aim.scale.set(Math.min(14, Math.abs(G.dS(e, G.E)) + 1), 1, 1); e.aim.material.opacity = .25 + .5 * Math.min(1, e.t / e.windT) * (.6 + .4 * Math.sin(G.time * 30)); }
    else if (e.aim) e.aim.visible = false;
    if (e.torchW) { if (e.torchW.userData.down) { if (e.torchT == null) e.torchT = 3; e.torchT -= dt; if (e.torchT <= 0) { e.light = null; return; } }
      tipOf(e.torchW, .66, e.tip); const k = e.torchT != null ? e.torchT / 3 : 1; FX.flameDyn(e.tip.x, e.tip.y - .05, e.tip.z, .32 * k, .55 * k, 1.1, e.home); if (rnd() < dt * 10 * k) FX.puff(e.tip.x, e.tip.y + .45, e.tip.z, { s: .35, life: 2.2 }); if (rnd() < dt * 5 * k) FX.ember(e.tip.x, e.tip.y + .2, e.tip.z); e.light = e.tip; }
    if (e.rose && e.alive && rnd() < dt * 10) { const c = G.boneW(e.m, "spine_03", _b); FX.ember(c.x, c.y, c.z, { vy: 1.5 }); }
    if (e.tear && rnd() < dt * 6) { const h = G.boneW(e.m, "Head", _b); FX.dot.add({ x: h.x, y: h.y + .05, z: h.z, vx: 0, vy: -1.2, vz: 0, life: .5, max: .5, s0: .05, s1: .03, c0: [.75, .85, 1], a: .8, r: 0, fin: .01 }); }
  }

  // ---------------- yield / mercy / execute (per personality) ----------------
  const YIELD = {
    coward: { a: "Crouch_Idle_Loop", say: ["Please… please, I have children…", "Don't kill me! I'll go, I'll go!"], pray: 0, shake: 1 },
    zealot: { a: "Sitting_Idle_Loop", say: ["Strike, then! I will burn in glory!", "Your mercy is ashes."], pray: 0 },
    proud: { a: "Fixing_Kneeling", say: ["Finish it. I will not beg.", "Do it cleanly, at least."], pray: 0, plant: 1 },
    brute: { a: "Sitting_Idle_Loop", say: ["…", "Enough… enough…"], pray: 0 },
    penitent: { a: "Fixing_Kneeling", say: ["Lord, have mercy on me, a sinner.", "Forgive me… I never wanted this."], pray: 1 },
  };
  function yieldPose(e) { const Y = YIELD[e.personality] || YIELD.penitent, an = e.m.anim; e.keep = 1; e.noPray = !Y.pray; free(e);
    if (Y.a === "Fixing_Kneeling") an.play("Fixing_Kneeling", { speed: 0, at: Y.pray ? .18 : .12, restart: 1, fade: .3 }); else an.play(Y.a, { restart: 1, fade: .3, fb: "Crouch_Idle_Loop" });
    e.shake = Y.shake ? 1 : 0; if (e.wpn) dropW(e, e.wpn, 1, Y.plant ? 1 : 0); if (e.torchW) dropW(e, e.torchW, -1);
    if (e.aim) e.aim.visible = false; if (e.hat && e.personality === "proud") {} // he keeps his helmet on: pride
    G.floatText(e, Y.say[(rnd() * Y.say.length) | 0], "#f4e6c4", 3, 15); }
  function spare(e, g) { e.keep = 1; e.react = e.personality || "penitent"; e.rt = 0; e.rs = 0; e.shake = 0; free(e); if (!e.yP) { e.yP = 1; yieldPose(e); } e.st = "spared"; e.t = 0; }
  function execute(e, g) { e.keep = 1; e.react = "dead"; e.rt = 0; e.rs = 0; e.shake = 0; e.tear = 0; e.noPray = 1; free(e); e.st = "executed"; e.t = 0;
    const L = { coward: "No— please—", zealot: "Master… receive me…", proud: "…as a soldier, then.", brute: "…", penitent: "Into thy hands…" }[e.personality] || "…";
    G.floatText(e, L, "#c8b8a0", 2.4, 14); if (e.wpn) dropW(e, e.wpn, 1); if (e.torchW) dropW(e, e.torchW, -1);
    e.m.anim.play("Death01", { once: 1, restart: 1, speed: .9, fade: .08 }); }
  // scripted reactions after the player's choice (run from post every frame)
  function react(e, dt) { const an = e.m.anim, E = G.E; e.rt += dt; const t = e.rt, away = -(Math.sign(G.dS(e, E)) || 1);
    switch (e.react) {
      case "dead": e.vs = 0; e.st = "executed"; return; // he lies still where he fell
      case "coward": // sobs, crawls away on hands and knees, then gets up and runs for home
        if (e.rs === 0) { e.rs = 1; e.shake = .6; e.tear = 1; G.floatText(e, "Thank you… thank you… God keep you…", "#f4e6c4", 3, 15); an.play("Crouch_Idle_Loop", { fade: .2 }); }
        if (t > 1.8 && e.rs === 1) { e.rs = 2; e.shake = 0; an.play("Crouch_Fwd_Loop", { fade: .3, fb: "Walk_Loop" }); }
        if (e.rs === 2) { e.f = away; e.s += e.f * dt * .9; if (t > 4.2) { e.rs = 3; e.tear = 0; an.play("Sprint_Loop", { fade: .3 }); } }
        if (e.rs === 3) { e.f = away; e.s += e.f * dt * 5.5; e.lat = Math.max(-2.4, (e.lat || 0) - dt * .5); if (t > 9) gone(e); } return;
      case "zealot": // spits and turns his back… then, alone with it, lays his weapon down and kneels
        if (e.rs === 0) { e.rs = 1; G.floatText(e, "Mercy? I spit on it.", "#ffb080", 2.5, 15); an.play("Idle_No_Loop", { fade: .25, fb: "Idle_Loop" }); const h = G.boneW(e.m, "Head", _b), w = G.wpos(e); for (let i = 0; i < 5; i++) FX.dot.add({ x: h.x, y: h.y, z: h.z, vx: w.tx * -away * 2.2 + (rnd() - .5) * .3, vy: .8, vz: w.tz * -away * 2.2, life: .5, max: .5, s0: .06, s1: .03, c0: [.85, .85, .8], a: .8, r: 0, fin: .01, g: 6 }); }
        if (e.rs === 1 && t > 1.4) { e.rs = 2; e.f = away; an.play("Idle_FoldArms_Loop", { fade: .4, fb: "Idle_Loop" }); }
        if (e.rs === 2) e.f = away;
        if (e.rs === 2 && t > 5.5) { e.rs = 3; an.play("PickUp_Table", { once: 1, restart: 1, fade: .3 }); }
        if (e.rs === 3 && t > 6.6) { e.rs = 4; e.f = -away; e.noPray = 0; an.play("Fixing_Kneeling", { speed: 0, at: .18, restart: 1, fade: .5 }); G.floatText(e, "…Kyrie eleison.", "#f4e6c4", 3, 14); G.sfx("bell", .25); const w = G.wpos(e); FX.holy(w.x, w.y + 1.2, w.z, 12, 1.5); }
        if (e.rs === 4) prayFx(e, dt); return;
      case "proud": // snaps his spear across his knee, throws the halves down, and kneels
        if (e.rs === 0) { e.rs = 1; e.f = -away; if (e.wpn && e.wpn.userData.down) { inHand(e, e.wpn); e.wpn.userData.down = 0; } an.play("Interact", { once: 1, restart: 1, fade: .25, fb: "PickUp_Table" }); G.floatText(e, "Then I am done with the Count.", "#f0d8b0", 2.6, 15); an.speed(.6); }
        if (e.rs === 1 && t > 1.3) { e.rs = 2; breakW(e); an.play("Fixing_Kneeling", { speed: 0, at: .12, restart: 1, fade: .4 }); }
        if (e.rs === 2 && t > 3.2) { e.rs = 3; e.noPray = 0; G.floatText(e, "Pray for me, boy. I have forgotten how.", "#f4e6c4", 3, 14); }
        if (e.rs === 3) prayFx(e, dt); return;
      case "brute": // the giant sits in the ash and weeps into his hands
        if (e.rs === 0) { e.rs = 1; e.tear = 1; e.shake = .35; an.play("Sitting_Idle_Loop", { fade: .3 }); G.floatText(e, "I… I chopped wood. Before. Only wood…", "#f4e6c4", 3.2, 15); }
        if (e.rs === 1 && t > 4) { e.rs = 2; G.floatText(e, "(he weeps)", "#c8c0b0", 2.5, 13); }
        if (e.rs >= 1 && t > 12 && G.dS && Math.abs(G.dS(e, E)) > 30) gone(e); return;
      default: // penitent: kneels and prays with joined hands, light gathering on him
        if (e.rs === 0) { e.rs = 1; e.noPray = 0; e.f = Math.sign(G.dS(e, E)) || 1; an.play("Fixing_Kneeling", { speed: 0, at: .18, restart: 1, fade: .3 }); G.floatText(e, "Pater noster, qui es in caelis…", "#f4e6c4", 3.2, 15); G.sfx("bell", .3); }
        prayFx(e, dt); return;
    }
  }
  function prayFx(e, dt) { if (rnd() < dt * 2.5) { const w = G.wpos(e); FX.holy(w.x, w.y + 1.1, w.z, 1, .5); } }
  function breakW(e) { const w0 = e.wpn; if (!w0) return; G.boneW(e.m, "hand_r", _a); const w = G.wpos(e); G.scene.attach(w0); w0.visible = false;
    G.sfx("hit", 1.1); G.sfx("block", .8); FX.spark(_a.x, _a.y, _a.z, 14, [1, .85, .5], 4);
    for (let i = 0; i < 2; i++) { const h = W[e.cfg.wpn](); h.scale.set(1, .5, 1); const p = G.wpos({ br: e.br, s: e.s + (i ? .7 : -.6) * e.f, lat: (e.lat || 0) + (i ? .4 : -.3) }); h.position.set(p.x, p.gy + .03, p.z); h.rotation.set(0, Math.atan2(w.tx, w.tz) + (i ? .7 : -.5), Math.PI / 2); G.scene.add(h); (e.junk || (e.junk = [])).push(h); }
    const cl = e.cleanup; e.cleanup = () => { cl && cl(); for (const j of e.junk || []) j.parent && j.parent.remove(j); w0.parent && w0.parent.remove(w0); }; }
  function gone(e) { if (e.destroyed) return; e.cleanup && e.cleanup(); for (const o of [e.wpn, e.torchW]) if (o && o.parent && o.userData.down) o.parent.remove(o); G.destroyFoe(e); }

  // ---------------- demons and the possessed: wrap the core factories with looks + readable attacks ----------------
  function wrap(kind, fn) { const orig = G.KIND[kind]; if (!orig || orig.wrapped) return; const w = (br, s, o) => { const e = orig(br, s, o); fn(e); return e; }; w.wrapped = 1; G.KIND[kind] = w; }
  function watch(e, on) { const up = e.update; e.update = (dt, d) => { const st0 = e.st; up(dt, d); if (e.st !== st0 && on[e.st]) on[e.st](d); if (on.always) on.always(dt, d); }; }
  function demons() {
    // imp: a skittering, twitching thing — darker hide with ember cracks, jerky blink-dashes, a claw rake on the dive
    wrap("imp", (e) => { for (const m of e.m.mats) { if (m.color) m.color.setHex(0x8a5a50); }
      watch(e, { dive: () => { swoosh(e, 1.3, .3, [1, .5, .2], .3); G.sfx("shriek", .5); }, shoot: () => { e.tell = 1; },
        always: (dt) => { if (e.st === "hover" && rnd() < dt * .7) { e.jit = .18; e.jd = rnd() < .5 ? -1 : 1; } if (e.jit > 0) { e.jit -= dt; e.s += e.jd * dt * 9; e.y += Math.sin(G.time * 60) * .02; } } });
      const fx = e.fx; e.fx = (dt) => { fx && fx(dt); if (e.tell && e.st === "shoot" && e.t < .35) { const h = G.boneW(e.m, "hand_r", _a); glint(h, .8, [1, .5, .15]); } }; e.post0 = e.post; const po = e.post; e.post = (dt) => { po && po(dt); EN.tick(dt); separate(e, dt); }; });
    // hound: low and pouncing — a crouch that shows its eyes, then a visible bite arc at the end of the lunge
    wrap("hound", (e) => { watch(e, { lunge: () => { G.sfx("growl", .9); }, land: () => { if (e.alive) swoosh(e, 1.2, .6, [1, .4, .15], .18); } });
      const po = e.post; e.post = (dt) => { po && po(dt); EN.tick(dt); separate(e, dt); }; });
    // puglin (the possessed hulk): lumbering zombie gait, ember cracks in its hide, a glinting claw before the slam
    wrap("puglin", (e) => { for (const m of e.m.mats) { if (m.color) m.color.setHex(0xb09080); } e.m.anim.play("Zombie_Idle_Loop", { fb: "Idle_Loop", at: rnd() });
      watch(e, { walk: () => {}, wind: () => { G.sfx("growl", .9); }, slam: () => { setTimeout(() => e.alive && swoosh(e, 2.4, 1.1, [1, .6, .3], .26), 280); },
        always: (dt) => { if (e.st === "walk" && e.alive) e.m.anim.play("Zombie_Walk_Fwd_Loop", { fb: "Walk_Loop", speed: .9 }); if (e.st === "wind") e.tell = 1; } });
      const fx = e.fx; e.fx = (dt) => { fx && fx(dt); if (e.tell) { e.tell = 0; const h = G.boneW(e.m, "hand_r", _a); glint(h, 1, [1, .7, .3]); } };
      const po = e.post; e.post = (dt) => { po && po(dt); EN.tick(dt); separate(e, dt); }; });
    // firebrand: a man possessed and burning — charred body, zombie lurch until it sights Elias, then a screaming sprint
    wrap("firebrand", (e) => { const po = e.post; e.post = (dt) => { po && po(dt); EN.tick(dt); separate(e, dt); }; });
    // Malacoda: Malebranche wings of black membrane and an iron flesh-hook (Inferno XXI–XXII), glint + arc on every blow
    wrap("boss", (e) => { if (e.type !== "boss") return; malDress(e); watch(e, { wind: () => { e.tellT = .8; }, slam: () => { setTimeout(() => e.alive && swoosh(e, 4, 2.4, [1, .5, .2], .3), 330); } });
      const fx = e.fx; e.fx = (dt) => { fx && fx(dt); malFx(e, dt); }; });
  }
  function malDress(e) { const m = e.m, sc = 4.3 / 1.8;
    const hook = grp([[new T.CylinderGeometry(.03, .035, 2.1, 7), P.mat.oak, 0, .55, 0], [new T.TorusGeometry(.16, .025, 6, 14, Math.PI * 1.2), P.mat.dark, .16, 1.62, 0, 0, 0, -.3], [new T.ConeGeometry(.04, .3, 5), P.mat.dark, 0, 1.75, 0]]);
    inHand(e, hook, "hand_r", { s: sc * .55 }); e.hook = hook;
    const wm = new T.MeshStandardMaterial({ color: 0x1a0a0a, roughness: .7, side: T.DoubleSide, emissive: 0x200402, transparent: true, opacity: .96 });
    const ws = new T.Shape(); ws.moveTo(0, 0); ws.lineTo(.3, .5); ws.lineTo(1.1, .9); ws.lineTo(1.6, .5); ws.quadraticCurveTo(1.3, .3, 1.35, -.1); ws.quadraticCurveTo(1.0, 0, .95, -.35); ws.quadraticCurveTo(.6, -.15, .5, -.5); ws.quadraticCurveTo(.3, -.2, 0, 0);
    const wg = new T.ShapeGeometry(ws, 6); e.wings = [];
    const sp = m.bone("spine_03"); if (sp) { m.g.updateMatrixWorld(true); G.boneW(m, "spine_03", _a);
      for (const sd of [-1, 1]) { const piv = new T.Group(), wmesh = new T.Mesh(wg, wm); wmesh.scale.set(sd * 1.3, 1.3, 1.3); piv.add(wmesh); piv.position.set(_a.x, _a.y + .15, _a.z - .25); piv.rotation.set(0, sd * .5, 0); G.scene.add(piv); sp.attach(piv); e.wings.push({ piv, sd, ry: piv.rotation.y }); } }
    for (const mm of m.mats) if (mm.color) mm.color.setHex(0xa0605a); }
  function malFx(e, dt) { for (const w of e.wings || []) w.piv.rotation.y = w.ry + w.sd * (.25 * Math.sin(G.time * (e.st === "leap" ? 9 : 2.2)) + (e.st === "leap" ? .4 : 0));
    if (e.tellT > 0 && e.hook) { e.tellT -= dt; tipOf(e.hook, 1.7, _a); glint(_a, 2 + Math.sin(G.time * 30), [1, .55, .2]); } }

  // ---------------- COUNT RUGGERO ----------------
  // a nobleman of c.1300: black surcoat with his arms on the breast (Or, a raven sable — Valcorvo, "raven valley"), crimson
  // mantle with a vair collar, a gilt sword belt with his sword, a slim jewelled circlet (no crown); possessed: the eyes
  // catch a dull gold light, and his shadow lies wrong — too long, too dark, and it moves when he does not.
  const COUNT = window.COUNT = {};
  function arms() { if (P.arms) return P.arms; const c = document.createElement("canvas"); c.width = 128; c.height = 160; const g = c.getContext("2d");
    const shield = () => { g.beginPath(); g.moveTo(6, 6); g.lineTo(122, 6); g.lineTo(122, 70); g.quadraticCurveTo(120, 128, 64, 154); g.quadraticCurveTo(8, 128, 6, 70); g.closePath(); };
    shield(); g.fillStyle = "#c79a2e"; g.fill(); g.save(); shield(); g.clip(); for (let i = 0; i < 400; i++) { g.fillStyle = `rgba(90,60,10,${rnd() * .12})`; g.fillRect(rnd() * 128, rnd() * 160, 2, 2); } g.restore();
    // the raven, displayed
    g.fillStyle = "#0e0b0c"; g.beginPath(); g.ellipse(64, 84, 15, 30, 0, 0, 7); g.fill(); g.beginPath(); g.arc(64, 48, 10, 0, 7); g.fill();
    g.beginPath(); g.moveTo(70, 46); g.lineTo(86, 50); g.lineTo(70, 53); g.fill();
    for (const sd of [-1, 1]) { g.beginPath(); g.moveTo(64 + sd * 10, 70); g.quadraticCurveTo(64 + sd * 40, 46, 64 + sd * 54, 36); g.lineTo(64 + sd * 48, 58); g.lineTo(64 + sd * 56, 62); g.lineTo(64 + sd * 44, 78); g.lineTo(64 + sd * 50, 84); g.quadraticCurveTo(64 + sd * 30, 96, 64 + sd * 12, 96); g.closePath(); g.fill(); }
    g.beginPath(); g.moveTo(56, 108); g.lineTo(64, 132); g.lineTo(72, 108); g.fill(); g.fillStyle = "#8a1010"; g.beginPath(); g.arc(67, 47, 2.2, 0, 7); g.fill();
    shield(); g.lineWidth = 5; g.strokeStyle = "#5a0c10"; g.stroke();
    const t = new T.CanvasTexture(c); t.colorSpace = T.SRGBColorSpace; t.anisotropy = 4;
    return (P.arms = new T.MeshStandardMaterial({ map: t, transparent: true, alphaTest: .5, roughness: .7, metalness: .15, side: T.DoubleSide })); }
  function shadowMat() { if (P.shadowM) return P.shadowM; const u = { t: { value: 0 } };
    const m = new T.ShaderMaterial({ transparent: true, depthWrite: false, uniforms: u,
      vertexShader: "varying vec2 vU; void main(){ vU=uv; gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.); }",
      fragmentShader: "uniform float t; varying vec2 vU; void main(){ vec2 p=vU*2.-1.; p.y*=.55; float a=atan(p.y,p.x), r=length(p); float arms=.55+.45*sin(a*7.+t*.9+sin(a*3.-t*.6)*1.7); float edge=.42+.5*arms*smoothstep(.2,1.,1.-abs(sin(a*.5))); float d=smoothstep(edge,edge*.35,r); gl_FragColor=vec4(0.,0.,0.,d*.82); }" });
    m.userData.u = u; return (P.shadowM = m); }
  COUNT.make = function (S, h = 1.9, br = "church", s = 0, lat = 0, f = 1) { if (!inited) init(); if (!inited) return S.actor("count", h, br, s, lat, f);
    const a = S.actor("ruggero", h, br, s, lat, f); COUNT.dress(a.m, h); a.key = "count"; return a; };
  COUNT.dress = function (m, h) { const inst = m.inst, g = m.g; g.updateMatrixWorld(true); const k = h / 1.8;
    const at = (bone, obj, dx, dy, dz) => { const b = m.bone(bone); if (!b) return; G.boneW(m, bone, _a); obj.position.set(_a.x + dx * k, _a.y + dy * k, _a.z + dz * k); obj.rotation.set(0, g.rotation.y, 0); G.scene.add(obj); b.attach(obj); };
    // a slim gold circlet set with garnets
    const circ = new T.Group(), ring = new T.Mesh(new T.TorusGeometry(.105 * k, .007 * k, 5, 28), P.mat.gold); ring.rotation.x = Math.PI / 2; ring.scale.set(1, 1.12, 1); circ.add(ring);
    const gem = new T.MeshStandardMaterial({ color: 0x7a0a12, roughness: .15, metalness: .1, emissive: 0x200204 });
    for (let i = 0; i < 7; i++) { const a2 = (i / 7) * Math.PI * 2, s2 = new T.Mesh(new T.OctahedronGeometry(.011 * k * (i === 0 ? 1.6 : 1)), gem); s2.position.set(Math.sin(a2) * .106 * k, 0, Math.cos(a2) * .118 * k); circ.add(s2); }
    at("Head", circ, 0, .12, .01);
    // his arms on the breast of the surcoat
    const sh = new T.Mesh(new T.PlaneGeometry(.2 * k, .25 * k), arms()); at("spine_03", sh, 0, -.02, .155);
    // gilt sword belt slung at the hips, and the sword in a black scabbard on the left
    const belt = new T.Mesh(new T.TorusGeometry(.215 * k, .016 * k, 5, 26), P.mat.gold); belt.rotation.x = Math.PI / 2 - .12; belt.scale.set(1, .9, 1); at("pelvis", belt, 0, -.02, .01);
    const sw = new T.Group(); const scab = new T.Mesh(new T.CylinderGeometry(.022 * k, .016 * k, .82 * k, 6), V.propMat("leather", 0x120c0c)); scab.position.y = -.42 * k; sw.add(scab);
    const cg = new T.Mesh(new T.BoxGeometry(.2 * k, .02 * k, .025 * k), P.mat.gold); sw.add(cg); const gr2 = new T.Mesh(new T.CylinderGeometry(.014 * k, .014 * k, .14 * k, 6), P.mat.lea); gr2.position.y = .08 * k; sw.add(gr2);
    const pom = new T.Mesh(new T.SphereGeometry(.024 * k, 8, 6), P.mat.gold); pom.position.y = .16 * k; sw.add(pom); sw.rotation.z = .35; const sb = m.bone("pelvis");
    if (sb) { G.boneW(m, "pelvis", _a); const sideX = -1; sw.position.set(_a.x + sideX * .2 * k, _a.y - .02 * k, _a.z + .04 * k); G.scene.add(sw); sb.attach(sw); }
    // the eyes: a dull gold glint that should not be there
    inst.root.traverse((o) => { if (o.isMesh && /^Eyes$/i.test(o.name)) { const ms = Array.isArray(o.material) ? o.material : [o.material]; for (const mm of ms) { if (mm.emissive) { mm.emissive.setRGB(.3, .2, .03); mm.userData.em = mm.emissive.clone(); } } } });
    // the wrong shadow
    const shd = new T.Mesh(new T.PlaneGeometry(3.2 * k, 3.2 * k), shadowMat()); shd.rotation.x = -Math.PI / 2; shd.position.set(0, .03, -.5 * k); shd.renderOrder = 2; g.add(shd);
    shd.onBeforeRender = () => { shadowMat().userData.u.t.value = performance.now() / 1000; };
    m.count = { circ, sh, belt, sw, shd }; return m; };

  // ---------------- install ----------------
  function init() { if (inited || !window.V3API || !window.VCHAR) return; G = V3API; T = G.T; FX = G.FX; V = VCHAR; inited = 1;
    casts(); propsInit();
    for (const k in TYPES) G.KIND[k] = (br, s, o) => mkMan(k, br, s, o);
    G.KIND.cultist = (br, s, o = {}) => mkMan(o.variant || variantFor(br, s), br, s, o); // the Count's band, mixed
    const fb = G.KIND.firebrand; G.KIND.firebrand = (br, s, o) => { const e = fb(br, s, o); return e; };
    demons();
    // re-make the men populate() already placed with the old factory (same places)
    for (const e of G.foes.slice()) { if (e.boss || !e.alive || e.destroyed || e.var) continue;
      if (e.type === "cultist") { const n = G.spawn("cultist", e.br, e.spawnS); n.amb = e.amb; n.active = e.active; if (e.st !== "idle") n.st = "chase"; G.destroyFoe(e); }
      else if (["imp", "hound", "puglin"].includes(e.type)) { const n = G.spawn(e.type, e.br, e.spawnS); n.amb = e.amb; n.active = e.active; n.st = e.st; G.destroyFoe(e); } }
  }
  EN.init = init;
  const iv = /noenemies/.test(location.search) ? 0 : setInterval(() => { if (window.V3API && window.VCHAR && V3API.KIND) { clearInterval(iv); init(); } }, 30);
  // debug: ENEMIES.dbg.show(kind) spawns one just ahead of Elias
  EN.dbg = { show(kind, ds = 4, o) { const E = G.E; const e = G.spawn(kind, E.br, E.s + ds, o); e.active = 1; return e; }, yieldNow(e) { e.hp = 0; e.alive = 0; e.st = "yield"; e.t = 0; }, TYPES };
})();
