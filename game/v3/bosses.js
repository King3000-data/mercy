// MERCY 2.5D — bosses: Sergeant Corrado (human mid-boss, spared) and the Hound of Valcorvo (Act 1 boss),
// plus the boss "spectacle" layer shared by every boss: fire-walled arenas, intro camera pull-back, name cards,
// letterbox, ornate health bars with damage chip + poise, phase changes, hitstop/shake, death cinematics.
// Talks to game.js only through window.V3API (internals) and the small window.BOSSES hooks game.js calls:
//   BOSSES.update(dt) · lock() · reset() · music() · cam(want, look, dt, nx, nz, tx, tz) · hud(g, W, H)
(function () {
  "use strict";
  const rnd = Math.random, clamp = (v, a, b) => Math.max(a, Math.min(b, v)), lerp = (a, b, k) => a + (b - a) * k;
  let G = null, T = null, FX = null, inited = 0;
  const BOSSES = window.BOSSES = {};

  // ---------------- encounters ----------------
  // The Burning Road ends in a straight run west under the burning houses: Corrado holds it for the Count.
  // The Hound hunts the high way or the low way, whichever Elias takes: the gallows crest of the Ridge or the floor of the Hollow.
  const ENC = {
    corrado: { id: "corrado", kind: "corrado", title: "CORRADO", sub: "Sergeant of the Rocca, sworn to the Count", arenas: [{ br: "road", a: 116, b: 146, trig: 120, at: 130 }] },
    hound: { id: "hound", kind: "houndBoss", title: "THE HOUND OF VALCORVO", sub: "a beast of the valley, ridden by the fire", arenas: [{ br: "ridge", a: 28, b: 62, trig: 32, at: 45 }, { br: "hollow", a: 32, b: 68, trig: 36, at: 49 }] },
  };
  const B = { cur: null, ar: null, foe: null, phase: "off", t: 0, done: {}, seen: {}, card: null, lb: 0, lbT: 0, camMode: null, mal: null, malSeen: 0, chip: {}, walls: [], scene: null, freed: null };
  BOSSES.state = B;

  function init() {
    G = window.V3API; T = G.T; FX = G.FX; inited = 1;
    G.KIND.corrado = mkCorrado; G.KIND.houndBoss = mkHoundBoss;
    // persisted across sessions: a beaten boss stays beaten, a seen intro plays short
    if (window.SAVE) for (const k in ENC) { if (SAVE.flag("boss." + k + ".done")) B.done[k] = 1; if (SAVE.flag("boss." + k + ".seen")) B.seen[k] = 1; }
    // clear the ordinary foes that were placed where the arenas now stand (populate() predates the bosses)
    for (const k in ENC) for (const ar of ENC[k].arenas) {
      for (const e of G.foes) if (!e.boss && e.br === ar.br && e.spawnS > ar.a - 4 && e.spawnS < ar.b + 4) G.destroyFoe(e);
      ar.walls = [mkWall(ar.br, ar.a - .9), mkWall(ar.br, ar.b + .9)];
    }
    B.line = mkStrip(); B.line2 = mkStrip(); B.mark = mkMark();
  }

  // ---------------- small render helpers ----------------
  function mkWall(br, s) { const fl = []; for (let i = -2; i <= 2; i++) { const w = G.wpos({ br, s, lat: i * 1.3 }); fl.push(FX.flame(w.x, w.gy - .1, w.z, 1.5, i === 0 ? 3.6 : 2.6 + rnd() * .8, 1.15, { on: 0, cull: 90 })); } return { br, s, fl, k: 0, ft: 0 }; }
  function updateWalls(dt) {
    for (const k in ENC) for (const ar of ENC[k].arenas) { const on = B.ar === ar && B.phase !== "off" && B.phase !== "won";
      for (const wl of ar.walls) { wl.k = clamp(wl.k + (on ? dt * 2.2 : -dt * .8), 0, 1); for (const f of wl.fl) f.on = wl.k; if (wl.k <= .01) continue;
        const near = Math.abs(G.E.s - wl.s) < 40 && G.E.br === wl.br; if (!near) continue;
        for (let i = 0; i < 2; i++) if (rnd() < dt * 22 * wl.k) { const w = G.wpos({ br: wl.br, s: wl.s + (rnd() - .5) * .8, lat: (rnd() - .5) * 6.5 }); FX.fire(w.x, w.gy + rnd() * .6, w.z, 1.3 * wl.k); }
        if (rnd() < dt * 6 * wl.k) { const w = G.wpos({ br: wl.br, s: wl.s, lat: (rnd() - .5) * 5 }); FX.puff(w.x, w.gy + 3, w.z, { s: 2, life: 5, vy: 2, c0: [.08, .06, .06], c1: [.22, .2, .2], a: .55 }); FX.ember(w.x, w.gy + 1, w.z, { vy: 3 }); }
        wl.ft -= dt; if (wl.ft <= 0) { wl.ft = .22; const w = G.wpos({ br: wl.br, s: wl.s }); FX.flash(w.x, w.gy + 1.8, w.z, 0xff6a1c, 26 * wl.k, .3, 20); } } }
  }
  // a glowing strip painted on the ground along the path (red aim line for pounces / charges / breath)
  function mkStrip() {
    const N = 28, geo = new T.BufferGeometry(), pos = new Float32Array((N + 1) * 6), col = new Float32Array((N + 1) * 6), idx = [];
    for (let i = 0; i < N; i++) { const a = i * 2; idx.push(a, a + 1, a + 2, a + 1, a + 3, a + 2); }
    geo.setAttribute("position", new T.BufferAttribute(pos, 3)); geo.setAttribute("color", new T.BufferAttribute(col, 3)); geo.setIndex(idx);
    const mesh = new T.Mesh(geo, new T.MeshBasicMaterial({ vertexColors: true, transparent: true, blending: T.AdditiveBlending, depthWrite: false, side: T.DoubleSide, toneMapped: false }));
    mesh.frustumCulled = false; mesh.renderOrder = 6; mesh.visible = false; G.scene.add(mesh);
    return { mesh, used: 0, set(br, s0, s1, wd, a, c = [1, .12, .04]) { this.used = 1; const t = G.time;
      for (let i = 0; i <= N; i++) { const q = i / N, s = lerp(s0, s1, q); for (let sd = 0; sd < 2; sd++) { const w = G.wpos({ br, s, lat: (sd ? 1 : -1) * wd * (q > .86 ? 1 + (q - .86) * 4 : 1) }); const o = (i * 2 + sd) * 3;
        pos[o] = w.x; pos[o + 1] = w.gy + .08; pos[o + 2] = w.z; const chev = .55 + .45 * Math.max(0, Math.sin(q * 34 - t * 18)); const k = a * (.25 + .75 * q) * chev; col[o] = c[0] * k; col[o + 1] = c[1] * k; col[o + 2] = c[2] * k; } }
      geo.attributes.position.needsUpdate = geo.attributes.color.needsUpdate = true; mesh.visible = true; },
      end() { if (!this.used) mesh.visible = false; this.used = 0; } };
  }
  function mkMark() { const m = new T.Mesh(FX.ringGeo, new T.MeshBasicMaterial({ color: 0xff2a10, transparent: true, opacity: .8, blending: T.AdditiveBlending, depthWrite: false, toneMapped: false })); m.visible = false; m.renderOrder = 6; G.scene.add(m);
    return { m, used: 0, set(br, s, r, a) { this.used = 1; const w = G.wpos({ br, s }); m.position.set(w.x, w.gy + .09, w.z); m.scale.setScalar(r * (1 + .08 * Math.sin(G.time * 20))); m.material.opacity = a; m.visible = true; }, end() { if (!this.used) m.visible = false; this.used = 0; } }; }
  // a bright star at a weapon or a muzzle: the "glint" that announces every attack
  function glint(p, k = 1, c = [1, .95, .7]) { FX.dot.add({ x: p.x, y: p.y, z: p.z, vx: 0, vy: 0, vz: 0, life: .06, max: .06, s0: 1.1 * k, s1: 1.1 * k, c0: c, a: 1, r: 0, fin: .01, fo: 9 });
    if (rnd() < .35) FX.spark(p.x, p.y, p.z, 1, c, 2); }
  const fwdOf = (e) => { const w = G.wpos(e); return [w.tx * e.f, w.tz * e.f, w]; };
  function roar(big = 1) { G.sfx("growl", 1.6 * big); G.sfx("boom", .5 * big); setTimeout(() => G.sfx("shriek", .5 * big), 120); G.shake = Math.max(G.shake, .9 * big); }

  // ======================================================================
  // SERGEANT CORRADO — shield wall and flanged mace; a man, so he is beaten and spared, never slain
  // ======================================================================
  // realistic props (PBR, CC0 scans via VCHAR.propMat): a flanged mace of c.1300, a painted heater shield, a kettle hat over a mail coif
  function maceMesh() { const V = window.VCHAR, g = new T.Group(), iron = V.propMat("steel", 0x8a8c92, { r: .46, m: .72 }), ash = V.propMat("wood", 0x6a4a2c), grip = V.propMat("leather", 0x3a2618, { rep: [.5, 1.5] });
    const haft = new T.Mesh(new T.CylinderGeometry(.024, .03, .82, 10), ash); haft.position.y = .3; g.add(haft);
    const wrap = new T.Mesh(new T.CylinderGeometry(.031, .031, .2, 10), grip); wrap.position.y = 0; g.add(wrap);
    const core = new T.Mesh(new T.CylinderGeometry(.045, .05, .24, 12), iron); core.position.y = .72; g.add(core);
    const fl = new T.Shape(); fl.moveTo(0, -.11); fl.lineTo(.05, -.07); fl.quadraticCurveTo(.075, 0, .05, .07); fl.lineTo(0, .11); fl.lineTo(0, -.11);
    const flg = new T.ExtrudeGeometry(fl, { depth: .012, bevelEnabled: true, bevelThickness: .004, bevelSize: .004, bevelSegments: 1 }); flg.translate(0, 0, -.006);
    for (let i = 0; i < 7; i++) { const f = new T.Mesh(flg, iron); const a = i / 7 * Math.PI * 2; f.position.set(Math.cos(a) * .04, .72, Math.sin(a) * .04); f.rotation.y = -a; g.add(f); }
    const cap = new T.Mesh(new T.ConeGeometry(.045, .07, 12), iron); cap.position.y = .87; g.add(cap); const pom = new T.Mesh(new T.CylinderGeometry(.036, .03, .04, 10), iron); pom.position.y = -.12; g.add(pom);
    g.traverse((o) => { if (o.isMesh) o.castShadow = true; }); G.scene.add(g); return g; }
  function shieldMesh() { const V = window.VCHAR, g = new T.Group(); const sh = new T.Shape(); sh.moveTo(-.33, .42); sh.lineTo(.33, .42); sh.quadraticCurveTo(.36, -.12, 0, -.5); sh.quadraticCurveTo(-.36, -.12, -.33, .42);
    // painted linen over limewood, gesso-cracked: red field with an ochre cross; iron rim; leather back with enarmes
    const red = new T.MeshStandardMaterial({ color: 0x74161e, roughness: .72, normalMap: V.tex("leather_n", false, [1.5, 1.5]), normalScale: new T.Vector2(.35, .35) }),
      gold = new T.MeshStandardMaterial({ color: 0xb08a34, roughness: .6, normalMap: V.tex("leather_n", false, [1.5, 1.5]), normalScale: new T.Vector2(.3, .3) }),
      wood = V.propMat("leather", 0x3a2616, { unique: 1 }), iron = V.propMat("steel", 0x55575c, { r: .5 });
    for (const m of [red, gold]) { m.envMap = V.envMap(); m.envMapIntensity = .35; }
    const bend = (geo, k) => { const p = geo.attributes.position; for (let i = 0; i < p.count; i++) { const x = p.getX(i); p.setZ(i, p.getZ(i) - x * x * k); } geo.computeVertexNormals(); return geo; };
    const fuv = (geo) => { const p = geo.attributes.position, uv = geo.attributes.uv; for (let i = 0; i < uv.count; i++) uv.setXY(i, p.getX(i) + .5, p.getY(i) + .5); return geo; };
    const body = new T.Mesh(bend(fuv(new T.ExtrudeGeometry(sh, { depth: .03, bevelEnabled: true, bevelSize: .012, bevelThickness: .01, bevelSegments: 2, curveSegments: 10 })), .55), red); body.position.z = -.02; g.add(body);
    const back = new T.Mesh(bend(new T.ExtrudeGeometry(sh, { depth: .006, bevelEnabled: false, curveSegments: 10 }), .55), wood); back.position.z = -.03; g.add(back);
    const rimPts = sh.getSpacedPoints(48).map((p) => new T.Vector3(p.x * 1.0, p.y, -p.x * p.x * .55 + .022));
    const rim = new T.Mesh(new T.TubeGeometry(new T.CatmullRomCurve3(rimPts, true), 64, .011, 5, true), iron); g.add(rim);
    const cv = new T.Mesh(bend(new T.BoxGeometry(.075, .74, .012, 1, 4, 1), .55), gold); cv.position.set(0, -.04, .028); const ch = new T.Mesh(bend(new T.BoxGeometry(.5, .075, .012, 8, 1, 1), .55), gold); ch.position.set(0, .16, .028); g.add(cv, ch);
    g.traverse((o) => { if (o.isMesh) o.castShadow = true; }); g.userData.mats = [red, gold]; G.scene.add(g); return g; }
  function helmMesh() { const V = window.VCHAR, g = new T.Group(), steel = V.propMat("steel", 0x9a9ea6, { r: .42, m: .7 }), strap = V.propMat("leather", 0x2a1c12);
    // chapel de fer: a raised crown riveted to a broad downturned brim (lathe profile in metres, y up from the brim)
    const prof = [[0, .19], [.05, .185], [.1, .165], [.13, .12], [.14, .06], [.145, .03], [.17, .015], [.24, -.02], [.27, -.045], [.268, -.05], [.235, -.028], [.165, .004], [.135, .018], [.128, .06], [.118, .12], [.09, .16], [.045, .176], [0, .18]].map((p) => new T.Vector2(p[0], p[1]));
    const hat = new T.Mesh(new T.LatheGeometry(prof, 28), steel); hat.position.y = .02;
    const band = new T.Mesh(new T.TorusGeometry(.142, .008, 4, 28), steel); band.rotation.x = Math.PI / 2; band.position.y = .05;
    const ridge = new T.Mesh(new T.BoxGeometry(.016, .02, .27), steel); ridge.position.y = .2; ridge.rotation.x = 0;
    // mail coif under the hat (the face stays open): tiny riveted rings via the CC0 chainmail scan
    const mail = new T.MeshStandardMaterial({ color: 0xb4b2aa, metalness: .9, roughness: .42, map: V.tex("mail_c", true, [6, 3]), normalMap: V.tex("mail_n", false, [6, 3]), roughnessMap: V.tex("mail_r", false, [6, 3]) }); mail.envMap = V.envMap(); mail.envMapIntensity = 1;
    const coif = new T.Mesh(new T.SphereGeometry(.128, 20, 12, Math.PI * .78, Math.PI * 1.44, 0, Math.PI * .66), mail); coif.position.set(0, -.07, -.008); coif.scale.set(1, 1.18, 1.08);
    const chin = new T.Mesh(new T.TorusGeometry(.105, .006, 4, 16, Math.PI), strap); chin.position.set(0, -.08, .01); chin.rotation.set(0, Math.PI / 2, Math.PI);
    g.add(hat, band, ridge, coif, chin); g.traverse((o) => { if (o.isMesh) o.castShadow = true; }); G.scene.add(g); return g; }
  // props ride bones: placed once in world space in the guard pose, then attached so every animation carries them
  function propW(o, out) { return o.getWorldPosition(out || new T.Vector3()); }

  function mkCorrado(br, s) {
    const e = G.baseFoe("corrado", br, s, { hp: 52, max: 52, hh: 2.1, rad: .6, heavy: 1, boss: 1, human: 1, f: -1, st: "intro", poise: 9, poiseMax: 9, name: "Corrado, Sergeant of the Rocca", ph: 1, turnT: 0, blocks: 0, guardK: 1 });
    e.m = G.mkHuman("sergeant", 1.78 * 1.15); e.mace = maceMesh(); e.shield = shieldMesh(); e.helm = helmMesh();
    e.m.anim.play("Idle_Shield_Loop", { fb: "Idle_Loop" });
    const guarding = () => ["walk", "chase", "intro", "idle", "back"].includes(e.st);
    e.guard = () => { if (!e.alive || !guarding()) return false; if (Math.sign(G.dS(e, G.E) || 1) !== e.f) return false; // shield faces one way only
      const P = G.E; if (P.st === "atk" && P.M && (P.M.heavy || P.M.plunge) && !(e.brkT > 0)) { guardBreak(e); return false; } // a veteran: the same trick will not work twice in a row
      e.blocks++; e.blockFx = .2; if (e.blocks === 2) G.toast("His shield turns the blade — break it with a heavy blow ({heavy}) or the third strike, or roll ({roll}) behind him.", 3.5);
      if (e.blocks % 4 === 0 && e.st !== "intro") { e.st = "back"; e.t = 0; } // a shove after a flurry
      return true; };
    e.onHit = (dmg) => { if (!e.alive) return; const open = e.st === "stagger" || e.st === "broken"; if (!open) e.poise -= dmg; G.shake = Math.max(G.shake, .2); // no stagger-lock: poise only breaks from guard
      if (e.poise <= 0 && !open) { e.st = "stagger"; e.t = 0; e.vs = 0; e.poise = e.poiseMax; e.m.anim.play("Hit_Knockback", { once: 1, restart: 1, fb: "Hit_Chest" }); G.floatText(e, "Staggered!", "#ffe090", 1.2); G.hitstop = Math.max(G.hitstop, .12); G.sfx("hit", 1.3); }
      if (e.ph === 1 && e.hp <= e.max * .5) { e.ph = 2; e.cd = .3; G.say([["CORRADO", "Stubborn as your father. Very well — no more lessons."]]); G.shake = .8; G.sfx("growl", .8); } };
    e.update = (dt, d) => corradoAI(e, dt, d);
    e.onDefeat = () => corradoYield(e);
    e.fx = (dt) => corradoFx(e, dt);
    e.cleanup = () => { for (const m of [e.mace, e.shield, e.helm]) m && m.parent && m.parent.remove(m); };
    return e;
  }
  const CCK = { Sword_Regular_A: [.15, .25], Sword_Regular_B: [.12, .22] }; // [ENEMIES] [cocked pose, contact] clip seconds (hand_r speed peak)
  function guardBreak(e) { e.st = "broken"; e.t = 0; e.brkT = 5 + rnd() * 2; e.vs = -e.f * 2.5; e.poise = Math.max(0, e.poise - 2);
    e.m.anim.play("Idle_Shield_Break", { once: 1, restart: 1, fb: "Hit_Chest" }); G.sfx("block", 1.6); G.sfx("hit", 1); G.hitstop = Math.max(G.hitstop, .16); G.shake = Math.max(G.shake, .7);
    const p = propW(e.shield); FX.spark(p.x, p.y, p.z, 40, [1, .85, .45], 9); FX.flash(p.x, p.y, p.z, 0xffd890, 60, .3, 12); FX.ring(p.x, p.y - 1, p.z, 2.2, 0xffe0a0, .35); G.floatText(e, "Guard broken!", "#ffe090", 1.3, 17); }
  function corradoAI(e, dt, d) {
    const ad = Math.abs(d), P = G.E, sp = e.ph === 2 ? 1.25 : 1, lock = BOSSES.lock(); const an = e.m.anim; e.brkT = (e.brkT || 0) - dt;
    if (e.st === "chase" || e.st === "idle") e.st = "walk";
    if (e.st === "intro") { e.vs = 0; an.play("Idle_Shield_Loop", { fb: "Idle_Loop" }); return; }
    if (e.st === "walk") { // keep the shield toward Elias, slow to turn: jumping over him opens his back
      if (Math.sign(d) !== e.f && ad > .3) { e.turnT += dt; if (e.turnT > .45 / sp) { e.f = Math.sign(d); e.turnT = 0; } } else e.turnT = 0;
      const want = ad > 3.2 ? 1 : ad < 2 ? -.6 : 0; e.vs = lerp(e.vs || 0, want * Math.sign(d) * 1.9 * sp, 1 - Math.exp(-dt * 6));
      an.play(Math.abs(e.vs) > .3 ? "Walk_Loop" : "Idle_Shield_Loop", { fb: "Idle_Loop", speed: Math.abs(e.vs) > .3 ? .85 : 1 });
      e.cd -= dt; if (e.cd <= 0 && Math.sign(d) === e.f) { const r = rnd(); e.t = 0; e.vs = 0; e.hd = 0; e.n = 0;
        if (ad < 3.4 && r < .45) { e.st = "comboT"; G.sfx("swing", .5); }
        else if (r < .78 || ad < 2.5) { e.st = "slamT"; G.sfx("growl", .6); }
        else { e.st = "chargeT"; G.sfx("growl", .8); e.cs = e.s; } } return; }
    if (e.st === "back") { e.vs = -e.f * 3.2 * (e.t < .25 ? 1 : 0); an.play("Shield_OneShot", { once: 1, fb: "Idle_Shield_Loop" }); if (!e.hd && e.t > .12) { e.hd = 1; if (ad < 1.8 && P.y < 1) { P.vs = e.f * 7; G.sfx("block", 1.2); const p = propW(e.shield); FX.spark(p.x, p.y, p.z, 12, [1, .9, .6], 5); } } if (e.t > .7) { e.hd = 0; e.st = "walk"; e.cd = .6; } return; }
    // --- two/three-blow mace combo: each swing announced by a glint on the flanges
    if (e.st === "comboT") { e.vs = 0; e.tell = 1; const cn = ["Sword_Regular_A", "Sword_Regular_B", "Sword_Regular_C"][e.n % 3], ck = CCK[cn], tw = .5 / sp; /* [ENEMIES] wind-up = the combo clip scrubbed to its cocked pose (no pop into the swing) */ if (ck && an.has(cn)) { const k = Math.min(1, Math.max(0, e.t / (tw * .75))); if (an.cur !== cn) an.play(cn, { once: 1, restart: 1, speed: 0, fade: .14 }); for (const mx of an.m) { const a = an.act(mx, cn); if (a) { a.timeScale = 0; a.time = ck[0] * (1 - (1 - k) * (1 - k) * (1 - k)); a.paused = false; } } } else an.play("Sword_Idle", { fb: "Idle_Loop" }); if (e.t > tw) { e.st = "combo"; e.t = 0; e.hd = 0; e.hitAt = ck ? (ck[1] - ck[0]) / (1.15 * sp) : .2 / sp; if (ck && an.cur === cn) { for (const mx of an.m) { const a = an.act(mx, cn); if (a) { a.time = ck[0]; a.timeScale = 1.15 * sp; } } } else an.play(cn, { once: 1, restart: 1, fb: "Sword_Attack", speed: 1.15 * sp }); G.sfx("swing", 1.1); } return; }
    if (e.st === "combo") { e.vs = e.f * (e.t < .18 ? 3.2 : 0); if (!e.hd && e.t > (e.hitAt || .2 / sp)) { e.hd = 1; if (Math.sign(d) === e.f && ad < 2.7 && P.y < 1.4) G.hurtPlayer(1, -d); }
      if (e.t > .45 / sp) { e.n++; if (e.n < (e.ph === 2 ? 3 : 2)) { e.st = "comboT"; e.t = .5 / sp - .28; } else { e.st = "tired"; e.t = 0; an.play("Idle_Loop", { fade: .3 }); } } return; }
    // --- overhead slam: long wind-up, mace high and glinting, a red line shows where the shock runs
    if (e.st === "slamT") { e.vs = 0; e.tell = 1; an.play("Sword_Attack", { restart: e.t < dt * 1.5, speed: .12, fb: "Sword_Idle" }); const L = 3.2;
      B.line.set(e.br, e.s + e.f * .6, e.s + e.f * L, .55, .4 + .6 * Math.min(1, e.t * 2)); if (e.t > .85 / sp) { e.st = "slam"; e.t = 0; e.hd = 0; e.vs = e.f * 4; an.play("Sword_Attack", { once: 1, restart: 1, at: .3, speed: 1.6 }); G.sfx("swing", 1.4); } return; }
    if (e.st === "slam") { e.vs *= Math.exp(-dt * 8); if (!e.hd && e.t > .2) { e.hd = 1; const w = G.wpos({ br: e.br, s: e.s + e.f * 1.3 }); G.sfx("boom", .8); G.shake = Math.max(G.shake, .85); G.hitstop = Math.max(G.hitstop, .07);
        FX.ring(w.x, w.gy, w.z, 3.6, 0xffc080, .45); FX.dust(w.x, w.gy, w.z, 22, 4.5); FX.spark(w.x, w.gy + .2, w.z, 24, [1, .8, .45], 7); FX.flash(w.x, w.gy + 1, w.z, 0xffb060, 40, .3);
        for (const dir of [-1, 1]) G.hazards.push({ br: e.br, s: e.s + e.f * 1.3 + dir * .6, dir, sp: 8.5 * sp, life: .85, max: .85, kind: "wave", r: .6 });
        if (Math.sign(d) === e.f && ad < 3 && P.y < .8) G.hurtPlayer(1, -d, 1); }
      if (e.t > .5) { e.st = "stuck"; e.t = 0; } return; }
    if (e.st === "stuck") { e.vs = 0; const p = e.mace.position; if (rnd() < dt * 6) FX.dust(p.x, p.y - .5, p.z, 1, .6); if (e.t > 1.1 / sp) { e.st = "walk"; e.cd = 1 + rnd() * .6; an.play("Idle_Shield_Loop"); } return; }
    // --- shield charge across the arena; driven into the fire wall he is open
    if (e.st === "chargeT") { e.vs = 0; e.f = Math.sign(d) || e.f; e.tell = 1; an.play("Idle_Shield_Loop", { fb: "Idle_Loop" }); const end = e.f > 0 ? lock.b - .5 : lock.a + .5;
      B.line.set(e.br, e.s + e.f * .8, end, .8, .3 + .7 * Math.min(1, e.t * 2)); if (rnd() < dt * 14) { const w = G.wpos(e); FX.dust(w.x - w.tx * e.f * .4, w.gy, w.z - w.tz * e.f * .4, 1, 1.2); }
      if (e.t > .7 / sp) { e.st = "charge"; e.t = 0; e.hd = 0; an.play("Shield_Dash", { fb: "Sprint_Loop", speed: 1.1 }); G.sfx("growl", 1); } return; }
    if (e.st === "charge") { e.vs = e.f * 9.5 * sp; an.play("Sprint_Loop", { fb: "Jog_Fwd_Loop" }); if (rnd() < dt * 30) { const w = G.wpos(e); FX.dust(w.x, w.gy, w.z, 1, 1.5); }
      if (!e.hd && Math.abs(d) < 1.1 && P.y < 1.6) { e.hd = 1; G.hurtPlayer(1, -d); }
      const atWall = (e.f > 0 && e.s >= lock.b - .7) || (e.f < 0 && e.s <= lock.a + .7);
      if (atWall) { e.st = "stun"; e.t = 0; e.vs = -e.f * 2; G.shake = 1.1; G.sfx("boom", .7); G.sfx("block", 1.4); G.hitstop = .1; const w = G.wpos(e); FX.spark(w.x + w.tx * e.f, w.y + 1.3, w.z + w.tz * e.f, 30, [1, .7, .3], 8); for (let i = 0; i < 20; i++) FX.fire(w.x + w.tx * e.f * 1.2, w.gy + rnd() * 2, w.z + w.tz * e.f * 1.2, 1.2);
        an.play("Hit_Knockback", { once: 1, restart: 1, fb: "Hit_Chest" }); G.toast("He struck the fire wall — his guard is down!", 1.8); }
      else if (e.t > 2.2) { e.st = "tired"; e.t = 0; } return; }
    if (e.st === "stun") { e.vs *= Math.exp(-dt * 4); if (e.t > 1.1) an.play("Idle_Loop", { fade: .3 }); if (e.t > 2) { e.st = "walk"; e.cd = .8; } return; }
    if (e.st === "broken" || e.st === "stagger") { e.vs *= Math.exp(-dt * 5); if (e.t > (e.st === "broken" ? 1.15 : 1.4)) { const was = e.st; e.st = was === "stagger" && Math.abs(d) < 1.8 ? "back" : "walk"; e.t = 0; e.hd = 0; e.cd = .9 + rnd() * .6; e.f = Math.sign(d) || e.f; } return; }
    if (e.st === "tired") { e.vs *= Math.exp(-dt * 6); an.play("Idle_Loop", { fade: .25 }); if (e.t > .9 / sp) { e.st = "walk"; e.cd = .8 + rnd() * .8; } return; }
    e.st = "walk";
  }
  const _v = () => new T.Vector3();
  function corradoFx(e, dt) {
    const m = e.m, g = m.g, ry = g.rotation.y, fx = Math.sin(ry), fz = Math.cos(ry);
    if (e.st === "yield" || e.st === "spared" || e.st === "leave") { if (e.kneel) window.VCHAR.prayHands(m.inst, m.k); }
    // helmet and shield: posed once in world space (guard pose), then parented to the head / left hand so they never drift or clip
    if (!e.rigged && e.t > .05) { e.rigged = 1; const hb = m.bone("Head"), hl = m.bone("hand_l"); g.updateMatrixWorld(true);
      const hd = G.boneW(m, "Head", _v()); e.helm.position.set(hd.x - fx * .005, hd.y + .085, hd.z - fz * .005); e.helm.rotation.set(0, ry, 0); e.helm.scale.setScalar(1.08); if (hb) hb.attach(e.helm);
      if (hl) { const p = G.boneW(m, "hand_l", _v()), sc = G.boneW(m, "spine_03", _v()); const ox = p.x - sc.x, oz = p.z - sc.z, ol = Math.hypot(ox, oz) || 1; // outward from the chest, through the fist
        e.shield.position.set(p.x + fx * .15 + ox / ol * .05, p.y + .04, p.z + fz * .15 + oz / ol * .05); e.shield.rotation.set(0, ry, 0); e.shield.scale.setScalar(1.12); hl.attach(e.shield); e.shieldOn = 1; } }
    // mace in the right fist (dropped on the ground once he yields)
    if (!e.maceDown) { const hb = m.bone("hand_r"); if (hb) { hb.updateWorldMatrix(true, false); hb.getWorldPosition(e.mace.position); hb.getWorldQuaternion(e.mace.quaternion); e.mace.translateY(-.02); } }
    // shield: carried before the chest while guarding, swung out on the arm when he strikes
    if (!e.shieldDown) {
      if (e.blockFx > 0) { e.blockFx -= dt; for (const mm of e.shield.userData.mats) mm.emissive.setRGB(.6 * e.blockFx * 4, .45 * e.blockFx * 4, .2 * e.blockFx * 4); } else for (const mm of e.shield.userData.mats) mm.emissive.setRGB(.03, .01, .01); }
    // tells: the mace head flashes before every blow
    if (e.tell) { e.tell = 0; const p = new T.Vector3(0, .75, 0).applyQuaternion(e.mace.quaternion).add(e.mace.position); glint(p, .9 + .3 * Math.sin(G.time * 30), [1, .9, .6]); }
    if (e.st === "stagger" || e.st === "broken" || e.st === "stun") { if (rnd() < dt * 8) { const h = G.boneW(m, "Head", _v()); FX.spark(h.x, h.y + .35, h.z, 1, [1, 1, .6], 1); } }
    if (e.maceDown && e.st === "yield") { const p = e.mace.position; if (rnd() < dt * 3) FX.holy(p.x, p.y + .1, p.z, 1, .4); }
  }
  function corradoYield(e) {
    e.st = "yield"; e.t = 0; e.vs = 0; e.kb = 0; e.stun = 0; e.y = 0; B.phase = "won"; B.scene = { e, t: 0, step: 0 }; B.camMode = "scene"; B.card = null;
    G.hitstop = .35; G.shake = 1; G.goldFlash = .7; G.sfx("block", 1.5); G.sfx("bell", .5);
    const w = G.wpos(e); FX.spark(w.x, w.y + 1.4, w.z, 50, [1, .88, .5], 8); FX.holy(w.x, w.y + 1.2, w.z, 40, 3); FX.ring(w.x, w.gy, w.z, 4, 0xffe0a0, .6); FX.flash(w.x, w.y + 1.5, w.z, 0xffe0a0, 90, .6, 16);
    e.m.anim.play("Hit_Knockback", { once: 1, restart: 1, fb: "Hit_Chest" });
    for (const o of G.foes) if (o !== e && o.alive && !o.human && o.br === e.br && Math.abs(o.s - e.s) < 40) G.hitFoe(o, 99, 0, "holy");
  }
  function updateCorradoScene(dt) {
    const S = B.scene; if (!S) return; const e = S.e, P = G.E; S.t += dt;
    if (S.step === 0 && S.t > .9) { S.step = 1; e.kneel = 1; e.m.anim.play("Fixing_Kneeling", { speed: 0, at: .18, restart: 1, fade: .35 }); G.sfx("step", 2);
      // he lays the mace down before him, and lets the shield fall
      e.maceDown = 1; e.shieldDown = 1; const w = G.wpos({ br: e.br, s: e.s - e.f * -.95, lat: .25 }); e.mace.position.set(w.x, w.gy + .05, w.z); e.mace.rotation.set(0, Math.atan2(w.tx, w.tz), Math.PI / 2); e.mace.rotation.order = "YXZ"; e.mace.rotation.set(Math.PI / 2, Math.atan2(w.tx, w.tz) + Math.PI / 2, 0);
      const ws = G.wpos({ br: e.br, s: e.s - e.f * .4, lat: -.7 }); G.scene.attach(e.shield); e.shield.position.set(ws.x, ws.gy + .06, ws.z); e.shield.rotation.set(-Math.PI / 2, 0, .4);
      FX.dust(w.x, w.gy, w.z, 6, 1); G.sfx("block", .6); }
    if (S.step === 1 && S.t > 1.8) { S.step = 2; G.ctrl = 0; P.vs = 0; if (P.st !== "dead") P.st = "free";
      const d = G.dS(P, e); if (Math.abs(d) < 2.2) P.s = e.s - Math.sign(d || 1) * 2.4; P.f = Math.sign(G.dS(P, e) || 1);
      G.say([["CORRADO", "Enough… enough. Finish it, boy. That is what he would do."], ["ELIAS", "My father told me not to learn to hate. Get up."], ["CORRADO", "I have a son your age, in the castle. The Count holds him so that I obey."],
        ["CORRADO", "Your sister rode south with the Count, toward Assisi. She was alive. She was praying for him. For him!"], ["ELIAS", "Then go home to your son. And pray for us both."]], () => { S.step = 3; S.t = 0; }); }
    if (S.step === 3) { S.step = 4; G.ctrl = 1; B.done.corrado = 1; saveFlag("corrado", "done"); B.phase = "off"; B.ar = null; B.foe = null; B.camMode = null; G.toast("Corrado lays down his mace.", 2.6); G.sfx("bell", .6);
      G.checkpoint = { br: e.br, s: clamp(e.s - 3, 1, 150), name: "the place Corrado knelt" }; e.kneel = 0; e.st = "leave"; e.t = 0; e.m.anim.play("Idle_Loop", { fade: .5 }); }
    if (S.step === 4) { // he rises and walks home, back down the road toward the castle and his son
      if (e.t > 1.2) { e.m.anim.play("Walk_Loop", { fade: .3 }); e.f = -1; e.s -= dt * 1.5; e.lat = Math.max(-2.6, (e.lat || 0) - dt * .4); }
      if (e.t > 14 || Math.abs(G.dS(P, e) || 99) > 45) { e.helm.parent && e.helm.parent.remove(e.helm); e.cleanup = () => {}; e.mace.parent && 0; G.destroyFoe(e); B.scene = null; } }
  }

  // ======================================================================
  // THE HOUND OF VALCORVO — a wolf of the valley, swollen and burning with what rides it
  // ======================================================================
  const HS = 3.6; // scale over an ordinary wolf
  function mkHoundBoss(br, s) {
    const e = G.baseFoe("houndBoss", br, s, { hp: 100, max: 100, hh: 3.1, rad: 2.3, heavy: 1, boss: 1, f: -1, st: "intro", poise: 16, poiseMax: 16, name: "The Hound of Valcorvo", ph: 1, eye: 1, cd: 1.2 });
    e.m = G.mkBeast(G.A.wolf, 1.15 * HS, G.A.wolfClips, 0x2c2422, 0, { ember: 1, r: .92, ns: 1.4 }); // charred fur with ember cracks breathing under it
    for (const m of e.m.mats) { if (m.color) m.color.setHex(0x241e1c); if (m.emissive) { m.emissive.setHex(0x120402); m.userData.em = m.emissive.clone(); } } // charred, soot-dark hide
    e.m.anim.play("Idle_2_HeadLow", { fb: "Idle" });
    e.onHit = (dmg, kind) => { if (!e.alive) return; if (e.st === "down") { e.hp -= dmg * .5; } else e.poise -= dmg;
      if (e.poise <= 0 && e.st !== "down" && e.st !== "howl") houndDown(e, "The Hound is down — strike!");
      else if (rnd() < .4 && ["prowl", "land"].includes(e.st)) e.m.anim.play(rnd() < .5 ? "Idle_HitReact_Left" : "Idle_HitReact_Right", { once: 1, restart: 1 });
      const w = G.wpos(e); FX.spark(w.x, w.y + e.hh * .6, w.z, 10, [1, .88, .5], 7); FX.holy(w.x, w.y + e.hh * .6, w.z, 4, 2); };
    e.update = (dt, d) => houndAI(e, dt, d);
    e.onDefeat = () => houndDeath(e);
    e.fx = (dt) => houndFx(e, dt);
    return e;
  }
  function houndDown(e, msg) { e.st = "down"; e.t = 0; e.vs = 0; e.y = 0; e.poise = e.poiseMax + e.ph * 2; e.m.anim.play("Death", { once: 1, restart: 1, speed: 1.2 }); G.sfx("shriek", .8); G.shake = Math.max(G.shake, .8); G.hitstop = Math.max(G.hitstop, .14);
    G.floatText(e, msg ? "Down!" : "", "#ffe090", 1.4, 20); if (msg) G.toast(msg, 1.8); const w = G.wpos(e); FX.dust(w.x, w.gy, w.z, 20, 4); }
  function houndPhase(e, ph) { e.ph = ph; e.st = "howl"; e.t = 0; e.vs = 0; e.y = 0; e.spawned = 0; e.m.anim.play("Idle_2", { fb: "Idle", restart: 1 });
    G.toast(ph === 2 ? "The Hound howls, and the valley answers." : "The Hound burns with rage!", 2.4); }
  function houndAI(e, dt, d) {
    const ad = Math.abs(d), P = G.E, lock = BOSSES.lock() || { a: e.s - 15, b: e.s + 15 }, an = e.m.anim, p3 = e.ph === 3, sp = e.ph === 1 ? 1 : e.ph === 2 ? 1.15 : 1.3;
    if (e.st === "chase" || e.st === "idle") e.st = "prowl";
    if (e.st !== "pounce" && e.y > 0) { e.vy = (e.vy || 0) - 30 * dt; e.y = Math.max(0, e.y + e.vy * dt); }
    if (e.st === "intro") { e.vs = 0; return; }
    if (e.ph === 1 && e.hp <= e.max * .66 && e.st !== "pounce") return houndPhase(e, 2);
    if (e.ph === 2 && e.hp <= e.max * .33 && e.st !== "pounce") return houndPhase(e, 3);
    if (e.st === "prowl") { e.f = Math.sign(d) || e.f; const want = 7 + Math.sin(G.time * .9) * 1.5; const v = ad > want + 1 ? 1 : ad < want - 1.5 ? -.7 : 0; e.vs = lerp(e.vs || 0, v * e.f * 3.2 * sp, 1 - Math.exp(-dt * 4));
      an.play(Math.abs(e.vs) > .4 ? "Walk" : "Idle_2_HeadLow", { fb: "Idle", speed: .8 }); e.cd -= dt;
      if (e.ph === 3) { e.rainT = (e.rainT || 4) - dt; if (e.rainT <= 0) { e.rainT = 5 + rnd() * 2; for (let i = 0; i < 3; i++) G.hazards.push({ br: P.br, s: clamp(P.s + (i - 1) * 3.2 + (rnd() - .5), lock.a + 1, lock.b - 1), r: 1.2, life: 1.8, max: 1.8, kind: "rain", warn: 1 }); } }
      if (e.cd <= 0) { e.t = 0; e.vs = 0; e.hd = 0; e.n = 0; const r = rnd(); G.sfx("growl", 1.1);
        if (ad < 5.5 && r < .4) e.st = "biteT";
        else if (p3 && r < .62) e.st = "breathT";
        else if (r < (e.ph === 1 ? .78 : .7)) { e.st = "pounceT"; e.tgt = null; }
        else { e.st = "runT"; } }
      return; }
    // --- pounce: crouch, eyes flare, a red line runs to where it will land
    if (e.st === "pounceT") { e.vs = 0; e.eye = 2.6; an.play("Idle_2_HeadLow", { fb: "Idle" }); e.f = Math.sign(d) || e.f;
      e.tgt = clamp(P.s + P.vs * .25, lock.a + 2.5, lock.b - 2.5); B.line.set(e.br, e.s, e.tgt, .5, .35 + .65 * Math.min(1, e.t * 1.6)); B.mark.set(e.br, e.tgt, 2.8, .5 + .4 * Math.min(1, e.t * 2));
      if (e.t > (p3 ? .6 : .78)) { const TT = .85; e.st = "pounce"; e.t = 0; e.vy = 30 * TT / 2; e.y = .01; e.vs = (e.tgt - e.s) / TT; e.f = Math.sign(e.vs) || e.f; an.play("Gallop_Jump", { once: 1, restart: 1, fb: "Gallop", speed: .8 }); roar(.7); } return; }
    if (e.st === "pounce") { e.vy -= 30 * dt; e.y += e.vy * dt; B.mark.set(e.br, e.tgt, 2.8, .9);
      if (e.y <= 0 && e.t > .2) { e.y = 0; e.vs = 0; e.st = "land"; e.t = 0; e.hd = 0; const w = G.wpos(e); G.shake = Math.max(G.shake, 1.1); G.hitstop = Math.max(G.hitstop, .06); G.sfx("boom", .9);
        FX.ring(w.x, w.gy, w.z, 5, 0xff7a30, .5); FX.dust(w.x, w.gy, w.z, 30, 6); for (let i = 0; i < 24; i++) FX.ember(w.x + (rnd() - .5) * 3, w.gy + .3, w.z + (rnd() - .5) * 3, { vy: 3 }); FX.flash(w.x, w.gy + 1, w.z, 0xff6020, 70, .4, 18);
        if (ad < e.rad + .9 && P.y < 1.4) G.hurtPlayer(e.ph >= 3 ? 2 : 1, -d, 1);
        if (e.ph >= 2) for (const dir of [-1, 1]) G.hazards.push({ br: e.br, s: e.s + dir * 2.2, dir, sp: 10, life: 1, max: 1, kind: "wave", r: .7, fire: 1 }); }
      return; }
    if (e.st === "land") { e.vs = 0; an.play("Idle", { fade: .2 }); if (e.t > (p3 ? .7 : 1.05)) { e.st = "prowl"; e.cd = (.9 + rnd() * .9) / sp; } return; }
    // --- bite combo: head drops and the eyes burn, then two or three lunging snaps
    if (e.st === "biteT") { e.vs = 0; e.eye = 2.4; e.f = Math.sign(d) || e.f; e.tellHead = 1; an.play("Idle_2_HeadLow", { fb: "Idle" }); if (e.t > (e.n ? .42 : .72) / sp) { e.st = "bite"; e.t = 0; e.hd = 0; an.play("Attack", { once: 1, restart: 1, speed: 1.3 * sp }); G.sfx("growl", 1.3); G.sfx("swing", .8); } return; }
    if (e.st === "bite") { e.vs = e.f * (e.t < .22 ? 7.5 * sp : 0); if (!e.hd && e.t > .18) { e.hd = 1; const fr = d * e.f; if (fr > -1 && fr < e.rad + 1.6 && P.y < 2.2) G.hurtPlayer(1, -d);
        const [hx, hz] = fwdOf(e), h = G.boneW(e.m, "Head", _v()); FX.spark(h.x + hx, h.y, h.z + hz, 8, [1, .5, .2], 4); }
      if (e.t > .42) { e.n++; if (e.n < (e.ph === 1 ? 2 : 3)) { e.st = "biteT"; e.t = 0; } else { e.st = "land"; e.t = 0; } } return; }
    // --- charge: paws scrape, then a gallop end to end; it cannot stop before the fire
    if (e.st === "runT") { e.vs = 0; e.f = Math.sign(d) || e.f; e.eye = 2; an.play("Idle_2_HeadLow", { fb: "Idle" }); const end = e.f > 0 ? lock.b - .5 : lock.a + .5; B.line.set(e.br, e.s + e.f * e.rad, end, 1.1, .3 + .7 * Math.min(1, e.t * 1.6));
      if (rnd() < dt * 16) { const w = G.wpos(e); FX.dust(w.x - w.tx * e.f * 1.5, w.gy, w.z - w.tz * e.f * 1.5, 2, 2); }
      if (e.t > .75 / sp) { e.st = "run"; e.t = 0; e.hd = 0; an.play("Gallop", { speed: 1.1 }); roar(.6); } return; }
    if (e.st === "run") { e.vs = e.f * 13 * sp; if (rnd() < dt * 30) { const w = G.wpos(e); FX.dust(w.x, w.gy, w.z, 2, 2); }
      if (!e.hd && Math.abs(d) < e.rad * .9 && P.y < 2.6) { e.hd = 1; G.hurtPlayer(1, -d, 1); }
      if ((e.f > 0 && e.s >= lock.b - .8) || (e.f < 0 && e.s <= lock.a + .8)) { e.vs = 0; G.sfx("boom", 1); G.sfx("shriek", .6); G.shake = 1.3; G.hitstop = .1; const w = G.wpos(e);
        for (let i = 0; i < 40; i++) FX.fire(w.x + w.tx * e.f * 2.4, w.gy + rnd() * 3, w.z + w.tz * e.f * 2.4, 1.5); FX.spark(w.x + w.tx * e.f * 2, w.gy + 2, w.z + w.tz * e.f * 2, 30, [1, .6, .2], 8);
        houndDown(e, "It struck the fire wall — strike now!"); }
      else if (e.t > 3) { e.st = "land"; e.t = 0; } return; }
    // --- fire breath (phase 3): the muzzle fills with light, then a stream sweeps from high to the ground
    if (e.st === "breathT") { e.vs = 0; e.f = Math.sign(d) || e.f; e.eye = 3; e.mouth = Math.min(1, e.t / .9); an.play("Idle_2", { fb: "Idle" }); B.line.set(e.br, e.s + e.f * e.rad, e.s + e.f * (e.rad + 9.5), 1, .3 + .7 * e.mouth, [1, .3, .04]);
      if (e.t > 1.0) { e.st = "breath"; e.t = 0; e.hd = 0; e.fireT = 0; an.play("Attack", { once: 1, restart: 1, speed: .35 }); roar(.8); G.sfx("fire", 1.4); } return; }
    if (e.st === "breath") { e.vs = 0; const D = 1.5, q = Math.min(1, e.t / D), ang = (32 - 60 * q) * Math.PI / 180, L = 9.5; e.mouth = 1; e.breathAng = ang;
      const h = G.boneW(e.m, "Head", _v()), w = G.wpos(e), my = h.y - w.gy + .1, mx = e.rad + .4; // muzzle in path-local coordinates
      const ex = (P.s - e.s) * e.f - mx, ey = P.y + .9 - my; const pa = Math.atan2(ey, ex), dist = Math.hypot(ex, ey);
      if (!e.hd && ex > 0 && dist < L && Math.abs(pa - ang) < .16) { e.hd = 1; G.hurtPlayer(1, -d, 1); }
      e.fireT -= dt; if (ang < -.05 && e.fireT <= 0) { e.fireT = .16; const gx = my / Math.tan(-ang); if (gx < L) G.hazards.push({ br: e.br, s: clamp(e.s + e.f * (mx + gx), lock.a + .5, lock.b - .5), r: 1.3, life: 2.6, max: 2.6, kind: "fire" }); }
      if (e.t > D + .25) { e.mouth = 0; e.st = "land"; e.t = 0; } return; }
    // --- howl: phase change; the lesser hounds come over the fire
    if (e.st === "howl") { e.vs = 0; an.play("Idle_2", { fb: "Idle" }); e.eye = 3;
      if (e.t > .5 && !e.spawned) { e.spawned = 1; G.sfx("shriek", 1.3); G.sfx("growl", 1.5); G.shake = 1.2; G.redFlash = Math.max(G.redFlash, .35); const w = G.wpos(e); FX.ring(w.x, w.gy, w.z, 9, 0xff3010, .8); FX.ring(w.x, w.gy + 2, w.z, 6, 0xff8040, .6); FX.flash(w.x, w.gy + 3, w.z, 0xff3010, 120, .8, 24);
        const dP = G.dS(e, P); if (Math.abs(dP) < 6) P.vs = Math.sign(dP || 1) * 7;
        for (const s of [lock.a + 2, lock.b - 2]) { const f = G.spawn("hound", e.br, s); f.active = 1; f.st = "prowl"; f.bossAdd = 1; f.cd = 1 + rnd(); const q = G.wpos(f); for (let i = 0; i < 10; i++) FX.fire(q.x, q.gy + rnd(), q.z, 1.2); FX.puff(q.x, q.gy + 1, q.z, { s: 2, life: 2 }); } }
      if (e.ph === 3 && e.t > .5) for (const m of e.m.mats) if (m.emissive) { m.emissive.setRGB(.12, .025, .005); m.userData.em = m.emissive.clone(); }
      if (e.t > 2) { e.st = "prowl"; e.cd = .8; } return; }
    if (e.st === "down") { e.vs = 0; if (e.t > 2.4 && !e.rise) { e.rise = 1; an.play("Jump_ToIdle", { once: 1, restart: 1, fb: "Idle" }); G.sfx("growl", 1.2); } if (e.t > 3.0) { e.rise = 0; e.st = "prowl"; e.cd = .6; } return; }
    e.st = "prowl";
  }
  const MANE = ["Neck1", "Neck2", "Neck3", "Torso3", "Torso2", "Torso", "Back"];
  function houndFx(e, dt) {
    const m = e.m, g = m.g, [hx, hz, w] = fwdOf(e), rage = e.ph === 3 ? 1.5 : e.ph === 2 ? 1.2 : 1, dz = e.dz || 0, alive = e.alive || e.st === "dying";
    if (!alive) return;
    const fade = Math.max(0, 1 - dz);
    // the burning mane: shader flames riding the neck and spine
    MANE.forEach((bn, i) => { const p = G.boneW(m, bn, _v()); const s0 = (1 - i / MANE.length * .5) * rage * fade;
      FX.flameDyn(p.x - hx * .2, p.y + .25, p.z - hz * .2, 1.5 * s0, 2.6 * s0 + .5 * Math.sin(G.time * 7 + i), 1.2, i * .13 + .2, .55);
      if (rnd() < dt * 6 * rage) FX.ember(p.x, p.y + .4, p.z, { vy: 2 }); });
    const tail = G.boneW(m, "Tail5", _v()); FX.flameDyn(tail.x, tail.y, tail.z, 1 * rage * fade, 1.8 * rage * fade, 1, .8, .6);
    // smoke rolling off its back
    const c = G.boneW(m, "Torso2", _v()); if (rnd() < dt * 14 * rage) FX.puff(c.x - hx * .5, c.y + .8, c.z - hz * .5, { s: 1.5, life: 4, vy: 1.6, c0: [.06, .05, .05], c1: [.2, .18, .18], a: .6 });
    e.light = { x: c.x - hx * 1.5, y: c.y + 2.6, z: c.z - hz * 1.5 };
    // ember-red eyes; they flare before every attack
    const h = G.boneW(m, "Head", _v()); const k = (e.eye || 1) * fade; e.eye = 1; const lx = -hz, lz = hx;
    for (const sd of [-1, 1]) FX.dot.add({ x: h.x + hx * .55 + lx * .2 * sd, y: h.y + .22, z: h.z + hz * .55 + lz * .2 * sd, vx: 0, vy: 0, vz: 0, life: .05, max: .05, s0: .2 * Math.min(k, 2), s1: .2 * Math.min(k, 2), c0: [1, .22, .05], a: 1, r: 0, fin: .01, fo: 9 });
    if (e.tellHead) { e.tellHead = 0; glint({ x: h.x + hx * 1.1, y: h.y - .1, z: h.z + hz * 1.1 }, 1.3, [1, .35, .15]); }
    // muzzle fire for the breath
    if (e.mouth) { const mp = { x: h.x + hx * 1.2, y: h.y - .15, z: h.z + hz * 1.2 }; if (e.st === "breathT") { glint(mp, .6 + e.mouth * 1.4, [1, .5, .15]); if (rnd() < dt * 40) FX.fire(mp.x, mp.y, mp.z, .5 + e.mouth * .5); }
      else { const a = e.breathAng || 0; for (let i = 0; i < 6; i++) { const v = 13 + rnd() * 4, sa = a + (rnd() - .5) * .12; FX.add.add({ x: mp.x, y: mp.y, z: mp.z, vx: hx * Math.cos(sa) * v, vy: Math.sin(sa) * v, vz: hz * Math.cos(sa) * v, life: .62, max: .62, s0: .5, s1: 2.4, c0: [1, .8, .4], c1: [.8, .15, .02], a: .7, r: rnd() * 6, vr: 2, drag: .96, wind: .2, fin: .04, fo: 1.4 }); }
        FX.flameDyn(mp.x + hx * 1.2, mp.y - .2, mp.z + hz * 1.2, 1.2, 1.4, 1.2, .3, .9); } }
    // phase 3: cracks of fire breathing in its hide
    if (e.ph === 3 && e.alive && !e.flashT) { const pk = .1 + .06 * Math.sin(G.time * 6); for (const mm of m.mats) if (mm.emissive) mm.emissive.setRGB(pk, pk * .2, pk * .04); }
    if (e.st === "down" && rnd() < dt * 10) FX.spark(h.x, h.y + .6, h.z, 1, [1, 1, .6], 1);
  }
  function houndDeath(e) {
    e.st = "dying"; e.t = 0; e.vs = 0; e.dz = 0; B.phase = "dying"; B.camMode = "death"; e.y = 0;
    G.hitstop = .6; G.whiteFlash = .55; G.shake = 1.6; G.sfx("shriek", 1.4); G.sfx("boom", 1); G.E.inv = 6;
    for (const o of G.foes) if (o.bossAdd && o.alive) G.hitFoe(o, 99, 0, "holy");
    e.post = (dt) => houndDying(e, dt);
  }
  function houndDying(e, dt) {
    const m = e.m, an = m.anim, t = e.t, w = G.wpos(e);
    if (t < 1.8) { if (Math.floor(t * 3) !== e.lastJerk) { e.lastJerk = Math.floor(t * 3); an.play(e.lastJerk % 2 ? "Idle_HitReact_Left" : "Idle_HitReact_Right", { once: 1, restart: 1, speed: .7 }); G.shake = Math.max(G.shake, .6); G.sfx("growl", .9); }
      // light breaking through the burning hide: gold shafts and sparks, never blood
      const bn = MANE[(Math.random() * MANE.length) | 0], p = G.boneW(m, bn, _v());
      if (rnd() < dt * 26) { FX.spark(p.x, p.y, p.z, 6, [1, .9, .55], 6); for (let i = 0; i < 6; i++) FX.holy(p.x, p.y + i * .4, p.z, 1, .4, [1, .92, .6]); }
      if (rnd() < dt * 4) { FX.flash(p.x, p.y, p.z, 0xffe0a0, 60 + t * 40, .35, 18); G.sfx("hit", .7); } }
    else if (!e.fell) { e.fell = 1; an.play("Death", { once: 1, restart: 1, speed: .5 }); G.sfx("boom", 1.2); G.shake = 1.4; roar(.9); }
    if (t > 2.6) { // the demon is cast out and burns away to ash and embers
      e.dz = Math.min(1, (t - 2.6) / 2.2); const dz = e.dz, k = 1 - dz, g = m.g, c = G.boneW(m, "Torso2", _v());
      g.scale.set(1 + dz * .1, Math.max(.02, k), 1 + dz * .1);
      for (const mm of m.mats) if (mm.emissive) mm.emissive.setRGB(1 * Math.min(1, dz * 2.5), .3 * Math.min(1, dz * 2.5), .04);
      for (let i = 0; i < 3; i++) if (rnd() < dt * 40) FX.ember(c.x + (rnd() - .5) * 5, w.gy + rnd() * 3 * k + .2, c.z + (rnd() - .5) * 3, { vy: 3.5 });
      if (rnd() < dt * 30) FX.puff(c.x + (rnd() - .5) * 4, w.gy + .4 + rnd() * 2 * k, c.z + (rnd() - .5) * 2, { s: 1.6, life: 4, c0: [.08, .07, .07], c1: [.32, .3, .3], a: .6, vy: 1.6 });
      if (rnd() < dt * 20) FX.flameDyn(c.x + (rnd() - .5) * 3, w.gy, c.z + (rnd() - .5) * 2, 1.6, 3 * k + .4, 1.2, rnd());
      if (rnd() < dt * 18) FX.holy(c.x + (rnd() - .5) * 3, w.gy + rnd() * 3, c.z + (rnd() - .5) * 2, 3, 1.5);
      if (dz >= 1 && !e.gone) { e.gone = 1; G.destroyFoe(e); houndWon(e, w); } }
  }
  function houndWon(e, w) {
    B.phase = "won"; B.camMode = null; B.done.hound = 1; saveFlag("hound", "done"); G.goldFlash = 1; G.whiteFlash = .3; G.shake = .8; G.sfx("bell", 1); G.sfx("pulse", .8);
    FX.ring(w.x, w.gy, w.z, 9, 0xffe0a0, .9); FX.ring(w.x, w.gy + .5, w.z, 6, 0xfff4d0, .7); FX.flash(w.x, w.gy + 2, w.z, 0xffe8b0, 160, 1.2, 30);
    for (let i = 0; i < 80; i++) FX.holy(w.x + (rnd() - .5) * 4, w.gy + rnd() * 5, w.z + (rnd() - .5) * 3, 1, 2.5);
    G.toast("The thing that rode the Hound is cast out. Only ash — and a wolf, trembling.", 4.5);
    G.checkpoint = { br: e.br, s: e.s, name: "the Hound's ashes" };
    // what is left: an ordinary grey wolf, freed, that slinks away into the dark
    const f = G.mkBeast(G.A.wolf, 1.1, G.A.wolfClips, 0xa49a94, 0); f.anim.play("Idle_2_HeadLow", { fb: "Idle" });
    B.freed = { m: f, br: e.br, s: e.s, f: e.f, t: 0, lat: 0 };
    setTimeout(() => { if (B.phase === "won") { B.phase = "off"; B.ar = null; B.foe = null; } }, 2500);
  }
  function updateFreed(dt) { const F = B.freed; if (!F) return; F.t += dt; const m = F.m;
    if (F.t > 2.2) { if (F.t < 2.3) { m.anim.play("Gallop", { speed: .9 }); F.f = -F.f; } F.s += F.f * dt * 7; F.lat -= dt * 1.2; }
    const w = G.wpos(F); m.g.position.set(w.x, w.y, w.z); const y = Math.atan2(w.tx * F.f - w.tz * -.6, w.tz * F.f + w.tx * -.6); m.g.rotation.y = y; m.anim.update(dt);
    if (F.t > 7) { m.g.parent && m.g.parent.remove(m.g); B.freed = null; } }

  // ---------------- encounter flow ----------------
  function saveFlag(id, what) { try { window.SAVE && SAVE.setFlag("boss." + id + "." + what); } catch (_) {} }
  function start(enc, ar) {
    B.cur = enc; B.ar = ar; B.phase = "intro"; B.t = 0; const quick = !!B.seen[enc.id]; B.quick = quick; B.seen[enc.id] = 1; saveFlag(enc.id, "seen");
    for (const e of G.foes) if (e.alive && !e.boss && e.br === ar.br && e.s > ar.a - 2 && e.s < ar.b + 2) { const w = G.wpos(e); FX.puff(w.x, w.y + 1, w.z, { s: 2, life: 2 }); e.alive = 0; e.gone = 1; G.destroyFoe(e); }
    const f = G.spawn(enc.kind, ar.br, ar.at); f.active = 1; f.f = Math.sign(G.dS(f, G.E) || -1); B.foe = f; B.chip[enc.id] = f.max;
    G.ctrl = 0; G.E.vs = 0; B.camMode = quick ? "wide" : "close"; G.sfx("fire", 1.2); G.sfx("boom", .7); G.shake = .5;
  }
  function updateIntro(dt) {
    const enc = B.cur, f = B.foe, t = B.t, q = B.quick;
    if (!q && t > .9 && !B.roared) { B.roared = 1; if (enc.id === "hound") { roar(1.2); f.m.anim.play("Idle_2", { fb: "Idle", restart: 1 }); f.eye = 3; const w = G.wpos(f); FX.ring(w.x, w.gy, w.z, 7, 0xff4010, .7); for (let i = 0; i < 30; i++) FX.ember(w.x, w.gy + 2, w.z, { vy: 4 }); FX.flash(w.x, w.gy + 3, w.z, 0xff4010, 100, .6, 22); }
      else { G.sfx("block", 1.4); G.sfx("growl", .7); f.m.anim.play("Shield_OneShot", { once: 1, restart: 1, fb: "Idle_Shield_Loop" }); const p = propW(f.shield); FX.spark(p.x, p.y, p.z, 20, [1, .9, .6], 6); G.shake = .5; } }
    if (enc.id === "hound" && !q && t > .9 && t < 2.4) { f.eye = 3; }
    if (t > (q ? .1 : 1.5) && B.camMode === "close") B.camMode = "wide";
    if (t > (q ? .2 : 1.7) && !B.card) { B.card = { title: enc.title, sub: enc.sub, t: 0, dur: q ? 2.2 : 3.6 }; if (window.V3S) V3S.areaT = 0; } // the name card replaces the area title
    if (t > (q ? 1.4 : 3.6) && !B.talked) { B.talked = 1;
      if (enc.id === "corrado" && !q) G.say([["CORRADO", "Elias. The Count wants this valley quiet, and you are making a great deal of noise."], ["CORRADO", "Put up that blade, boy. I have broken better men than you, and I took no joy in it."]]); }
    if (B.talked && !G.dlg && t > (q ? 1.5 : 3.8)) { B.phase = "fight"; B.camMode = "fight"; G.ctrl = 1; f.st = enc.id === "hound" ? "prowl" : "walk"; f.cd = 1; B.roared = 0; B.talked = 0; if (enc.id === "hound") roar(.8); }
  }
  BOSSES.update = function (dt) {
    if (!inited) { if (!window.V3API || !G && !window.V3API.E) return; init(); }
    const E = G.E; if (!E) return;
    B.t += dt; if (B.card) { B.card.t += dt; if (B.card.t > B.card.dur || (B.phase === "fight" && B.card.t < B.card.dur - .5 && B.cur)) B.card.t = Math.max(B.card.t, B.card.dur - .5); if (B.card.t > B.card.dur) B.card = null; }
    // Malacoda gets the same entrance as the new bosses
    if (G.bossOn && G.boss && !B.mal && !B.malSeen) { B.malSeen = 1; saveFlag("malacoda", "seen"); B.mal = { t: 0 }; B.card = { title: "MALACODA", sub: "Chief of the Malebranche · Inferno XXI", t: 0, dur: 3.6 }; if (window.V3S) V3S.areaT = 0; roar(1.2); G.shake = 1; }
    if (B.mal) { B.mal.t += dt; if (B.mal.t > 3 || !G.bossOn) B.mal = null; }
    if (B.phase === "off" && !B.scene) for (const k in ENC) { if (B.done[k]) continue; for (const ar of ENC[k].arenas) if (E.br === ar.br && E.s > ar.trig && E.s < ar.b && !E.dead) { start(ENC[k], ar); break; } if (B.phase !== "off") break; }
    if (B.phase === "intro") updateIntro(dt);
    if (B.phase === "fight" && B.foe) { const f = B.foe; const id = B.cur.id; B.chip[id] = Math.max(f.hp, (B.chip[id] || f.max) - dt * f.max * (B.chip[id] - f.hp > 0 ? .25 : 0)); }
    updateCorradoScene(dt); updateWalls(dt); updateFreed(dt);
    B.line.end(); B.line2.end(); B.mark.end();
    const lbT = (B.phase === "intro" && !B.quick) || B.phase === "dying" || (B.scene && B.scene.step >= 2 && B.scene.step < 4) || B.mal ? 1 : 0; B.lb = lerp(B.lb, lbT, 1 - Math.exp(-dt * 4));
  };
  BOSSES.lock = function () { if (!B.ar || B.phase === "off" || B.phase === "won") return null; return { br: B.ar.br, a: B.ar.a, b: B.ar.b }; };
  BOSSES.music = function () { if (B.scene && B.scene.step >= 1 && B.scene.step < 4) return "memory"; if (B.ar && (B.phase === "intro" || B.phase === "fight")) return "boss_" + (B.cur && B.cur.id || "malacoda"); /* [AUDIO] one theme per boss: boss_corrado / boss_hound / boss_malacoda */ if (B.phase === "dying") return null; return null; };
  BOSSES.reset = function () { // Elias fell: the boss withdraws; the fight begins again (shorter intro) when he returns
    if (!B.foe || B.phase === "off" || B.phase === "won") return; const f = B.foe; f.alive = 0; f.gone = 1; f.cleanup && f.cleanup(); G.destroyFoe(f);
    for (const o of G.foes) if (o.bossAdd) { o.alive = 0; o.gone = 1; G.destroyFoe(o); }
    B.foe = null; B.ar = null; B.cur = null; B.phase = "off"; B.camMode = null; B.card = null; B.roared = 0; B.talked = 0; G.ctrl = 1;
  };
  // camera: intro close-up then a pull-back to a wide shot of the arena; in the fight both fighters stay framed
  BOSSES.cam = function (want, look, dt, nx, nz) {
    if (!inited) return; const E = G.E, p = E.g.position;
    if (B.mal && G.boss) { const bp = G.boss.m.g.position, k = Math.min(1, B.mal.t / 2.5); look.lerp(new T.Vector3(bp.x, bp.y + 2.5, bp.z), .6 * (1 - k * .4)); want.x += nx * 6; want.z += nz * 6; want.y += 2.5; return; }
    const f = B.foe; if (!f || !f.m || !B.camMode) return; const bp = f.m.g.position, hh = f.hh;
    if (B.camMode === "close") { const [fx, fz] = fwdOf(f); const cd = f.type === "houndBoss" ? 11 : 5.2; want.set(bp.x + nx * cd + fx * cd * .4, bp.y + hh * .45, bp.z + nz * cd + fz * cd * .4); look.set(bp.x, bp.y + hh * .7, bp.z); return; }
    const mid = new T.Vector3().lerpVectors(p, bp, .5), sep = Math.hypot(bp.x - p.x, bp.z - p.z);
    if (B.camMode === "wide") { want.set(mid.x + nx * (14 + sep * .45), mid.y + 4.5, mid.z + nz * (14 + sep * .45)); look.set(mid.x, mid.y + 2, mid.z); return; }
    if (B.camMode === "scene") { const c = new T.Vector3().lerpVectors(p, bp, .5); want.set(c.x + nx * 7.5, c.y + 1.9, c.z + nz * 7.5); look.set(c.x, c.y + 1.0, c.z); return; }
    if (B.camMode === "death") { const c = new T.Vector3().lerpVectors(p, bp, .7); want.set(c.x + nx * 15, c.y + 3.5, c.z + nz * 15); look.set(c.x, c.y + 1.8, c.z); return; }
    if (B.camMode === "fight") { const ex = clamp(sep * .55, 0, 9) + (f.type === "houndBoss" ? 3 : 0); const m2 = new T.Vector3().lerpVectors(p, bp, f.type === "houndBoss" ? .38 : .32);
      want.set(m2.x + nx * (16.5 + ex), Math.max(want.y, m2.y + 3.8 + ex * .3), m2.z + nz * (16.5 + ex)); look.set(m2.x, m2.y + 1.5 + (f.type === "houndBoss" ? .6 : 0), m2.z); }
  };
  BOSSES.cam_scene = null;

  // ---------------- HUD: letterbox, name card, boss bars ----------------
  function bar(g, W, H, name, hp, max, chip, poise, marks) {
    const bw = Math.min(640, W * .62), x = W / 2 - bw / 2, y = H - 56, h = 12;
    g.save(); g.fillStyle = "rgba(6,3,8,.72)"; g.fillRect(x - 6, y - 5, bw + 12, h + 10);
    g.fillStyle = "rgba(255,240,220,.55)"; g.fillRect(x, y, bw * clamp(chip / max, 0, 1), h);
    const gr = g.createLinearGradient(0, y, 0, y + h); gr.addColorStop(0, "#e0402c"); gr.addColorStop(.5, "#a01414"); gr.addColorStop(1, "#5a0808"); g.fillStyle = gr; g.fillRect(x, y, bw * clamp(hp / max, 0, 1), h);
    g.fillStyle = "rgba(255,255,255,.18)"; g.fillRect(x, y, bw * clamp(hp / max, 0, 1), 3);
    for (const mk of marks || []) { g.fillStyle = "rgba(255,220,150,.7)"; g.fillRect(x + bw * mk - 1, y - 2, 2, h + 4); }
    g.strokeStyle = "#c8a060"; g.lineWidth = 1.5; g.strokeRect(x - 2.5, y - 2.5, bw + 5, h + 5);
    for (const ex of [x - 10, x + bw + 10]) { g.beginPath(); g.moveTo(ex, y + h / 2 - 7); g.lineTo(ex + 6, y + h / 2); g.lineTo(ex, y + h / 2 + 7); g.lineTo(ex - 6, y + h / 2); g.closePath(); g.fillStyle = "#c8a060"; g.fill(); }
    if (poise != null) { g.fillStyle = "rgba(0,0,0,.6)"; g.fillRect(x + bw * .3, y + h + 6, bw * .4, 3); g.fillStyle = "#f0c870"; g.fillRect(x + bw * .3, y + h + 6, bw * .4 * clamp(poise, 0, 1), 3); }
    g.font = "600 15px Georgia, serif"; g.textAlign = "center"; g.fillStyle = "rgba(0,0,0,.7)"; g.fillText(name, W / 2 + 1, y - 11); g.fillStyle = "#efe2c4"; g.fillText(name, W / 2, y - 12); g.restore();
  }
  BOSSES.hud = function (g, W, H) {
    if (!inited) return false;
    if (B.lb > .01) { const bh = H * .1 * B.lb; g.fillStyle = "#000"; g.fillRect(0, 0, W, bh); g.fillRect(0, H - bh, W, bh); }
    const f = B.foe;
    if (f && B.cur && (B.phase === "fight" || B.phase === "dying" || (B.phase === "intro" && B.t > 2.2))) { const id = B.cur.id;
      bar(g, W, H, f.name, Math.max(0, f.hp), f.max, Math.max(f.hp, B.chip[id] || f.max), f.alive ? f.poise / f.poiseMax : null, id === "hound" ? [.33, .66] : [.5]); }
    else if (G.bossOn && G.boss) { const b = G.boss; B.chip.mal = Math.max(b.hp, (B.chip.mal == null ? b.max : B.chip.mal) - (1 / 60) * b.max * .25); bar(g, W, H, "Malacoda, chief of the Malebranche", Math.max(0, b.hp), b.max, B.chip.mal, null, [.5]); }
    if (B.card) { const c = B.card, a = Math.min(1, c.t * 2.2, (c.dur - c.t) * 1.6); if (a > 0) { g.save(); g.globalAlpha = a; const cy = H * .36, lw = Math.min(W * .42, 420) * Math.min(1, c.t * 1.4);
      g.fillStyle = "rgba(0,0,0,.35)"; g.fillRect(0, cy - 58, W, 96);
      g.strokeStyle = "#c8a060"; g.lineWidth = 1; g.beginPath(); g.moveTo(W / 2 - lw, cy - 40); g.lineTo(W / 2 + lw, cy - 40); g.moveTo(W / 2 - lw, cy + 22); g.lineTo(W / 2 + lw, cy + 22); g.stroke();
      g.textAlign = "center"; g.font = `600 ${Math.round(Math.min(46, W / 22))}px Georgia, serif`; g.shadowColor = "rgba(255,60,20,.85)"; g.shadowBlur = 18; g.fillStyle = "#f6e8c8";
      try { g.letterSpacing = "6px"; } catch (e) {} g.fillText(c.title, W / 2, cy + 4); try { g.letterSpacing = "0px"; } catch (e) {}
      g.shadowBlur = 0; g.font = "italic 17px Georgia, serif"; g.fillStyle = "#d8b880"; g.fillText(c.sub, W / 2, cy + 46); g.restore(); } }
    return true;
  };
  // debug helpers (V3DBG-style): BOSSES.dbg.go("corrado"|"hound"[, "hollow"]) teleports just before the trigger
  BOSSES.dbg = {
    go(id, br) { const enc = ENC[id], ar = enc.arenas.find((a) => !br || a.br === br) || enc.arenas[0]; window.V3DBG.tp(ar.br, ar.trig + .6); return ar; },
    hurt(n) { if (B.foe) { B.foe.hp = Math.max(1, B.foe.hp - n); } }, get B() { return B; }, ENC,
  };
})();
