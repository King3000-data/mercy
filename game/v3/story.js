// MERCY 2.5D — story runtime: scripted scenes (generator coroutines stepped from the game tick, so they are
// deterministic under V3DBG.run), title cards, hold-to-pray sequences, scripted actors, and the Act 1 beats
// carried over from the 2D build: the guardian angel, the widow and her boy, the St Lucy memory, Mira's ribbon,
// and the dawn finale. The church prologue itself lives in church.js.
(function () {
  "use strict";
  const T = THREE, G = () => window.V3API, X = () => window.V3S, V = window.VCHAR;
  const clamp = (v, a, b) => Math.max(a, Math.min(b, v)), lerp = (a, b, t) => a + (b - a) * t;
  const ST = window.STORY = { scripts: [], flags: {}, actors: [], card: null, hold: null, prompt: null, dim: 0, dimT: 0, black: 0, blackT: 0, box: 0, boxT: 0,
    mus: null, I: {}, cam: null, camK: 0, zoom: 1, zoomT: 1, focus: null, focusK: 0, focusKT: 0, busy: 0, t: 0 };
  // story flags persist in the save (window.SAVE): a reload does not replay the prologue or the Act 1 beats (?fresh begins anew)
  { const sv = window.SAVE, base = Object.assign({}, sv && sv.data && sv.data.flags);
    ST.flags = new Proxy(base, { set(o, k, v) { o[k] = v; if (window.SAVE) SAVE.setFlag(k, v); return true; } }); }

  // ---------------- coroutine runner ----------------
  // a script is a generator; it yields a number (seconds to wait) or a predicate (resume when it returns true)
  ST.run = function (gen, name) { const co = { g: gen, wait: null, name }; ST.scripts.push(co); return co; };
  function step(co, dt) {
    if (co.done) return;
    if (co.wait != null) { if (typeof co.wait === "number") { co.wait -= dt; if (co.wait > 0) return; } else if (!co.wait(dt)) return; }
    let r; try { r = co.g.next(); } catch (e) { console.error("[story]", co.name, e); co.done = 1; return; }
    if (r.done) { co.done = 1; return; } co.wait = r.value == null ? 0 : r.value;
  }
  ST.running = (name) => ST.scripts.some((c) => !c.done && c.name === name);

  // ---------------- script helpers (use with yield*) ----------------
  ST.say = function* (lines) { let d = 0; G().say(lines, () => { d = 1; }); yield () => d; };
  ST.card = function* (title, sub, dur = 3.6) { ST.cardS = { title, sub, t: 0, dur }; yield dur; ST.cardS = null; };
  ST.fade = function* (to, dur = 1) { ST.blackT = to; ST.blackSp = 1 / Math.max(.05, dur); yield () => Math.abs(ST.black - to) < .01; };
  // hold the pray button to advance; lines = [[atSeconds, speaker, text, latin?, fn?], ...]
  ST.holdSeq = function* (label, lines, total, o = {}) {
    ST.hold = { label, lines, total, p: 0, shown: -1, o }; yield () => ST.hold.p >= total; yield .6; ST.hold = null; };
  // wait for the player to come near a spot and press Pray
  ST.interact = function* (label, br, s, r = 1.4) { const E = G().E; ST.prompt = { label, br, s, r };
    yield () => E.br === br && Math.abs(E.s - s) < r && ST.I.pryP && !G().dlg; ST.prompt = null; };
  ST.lockE = function () { const E = G().E; G().ctrl = 0; E.st = "script"; E.vs = 0; E.pray = 0; };
  ST.freeE = function () { const E = G().E; E.st = "free"; E.lying = 0; G().ctrl = 1; E.anim.play("Idle_Loop", { fade: .3 }); };
  ST.walkE = function* (s, sp = 2.2) { const E = G().E; ST.lockE(); E.anim.play("Walk_Loop", { fade: .2 });
    yield () => { const d = s - E.s; if (Math.abs(d) < .12) { E.vs = 0; return true; } E.f = Math.sign(d); E.vs = Math.sign(d) * Math.min(sp, Math.abs(d) * 4 + .3); return false; };
    E.anim.play("Idle_Loop", { fade: .25 }); };
  ST.kneelE = function () { G().E.anim.play("Fixing_Kneeling", { speed: 0, at: .18, fade: .3 }); };

  // ---------------- scripted actors ----------------
  ST.actor = function (key, h, br, s, lat = 0, f = 1, tint) {
    const m = G().mkHuman(key, h, tint); const a = { key, m, br, s, lat, f, y: 0, vis: 1, tgt: null, sp: 1.4, toward: .3, kneel: 0, onArrive: null, idle: "Idle_Loop", hh: h, carry: null };
    m.anim.play("Idle_Loop", { at: Math.random() }); ST.actors.push(a); return a; };
  ST.walk = function* (a, s, sp = 1.4, anim = "Walk_Loop") { a.tgt = s; a.sp = sp; a.walkAnim = anim; yield () => a.tgt == null; };
  ST.go = function (a, s, sp = 1.4, anim = "Walk_Loop") { a.tgt = s; a.sp = sp; a.walkAnim = anim; };
  ST.pose = function (a, n, o = {}) { a.kneel = n === "kneel"; a.idle = n === "kneel" ? "Fixing_Kneeling" : n; if (n === "kneel") a.m.anim.play("Fixing_Kneeling", { speed: 0, at: .18, fade: .3 }); else a.m.anim.play(n, Object.assign({ fade: .25 }, o)); };
  function updateActors(dt) {
    const g = G(), wpos = g.wpos;
    for (const a of ST.actors) {
      a.m.g.visible = !!a.vis && g.E.br === a.br; if (!a.m.g.visible) continue;
      { const w0 = wpos(a); if (Math.abs(w0.x - g.E.g.position.x) + Math.abs(w0.z - g.E.g.position.z) > 60 && a.tgt == null && !a.carry) { a.m.g.visible = false; continue; } } // far: skip skinning work
      if (a.tgt != null) { const d = a.tgt - a.s; if (Math.abs(d) < .08) { a.tgt = null; a.m.anim.play(a.idle === "Fixing_Kneeling" ? "Idle_Loop" : a.idle, { fade: .25 }); }
        else { a.f = Math.sign(d); a.s += Math.sign(d) * Math.min(a.sp * dt, Math.abs(d)); a.m.anim.play(a.walkAnim || "Walk_Loop", { fade: .2 }); } }
      if (a.carry) { const c = a.carry; a.s = c.s + c.f * .15; a.lat = c.lat + .35; a.f = c.f; a.y = .55; }
      const w = wpos(a); a.m.g.position.set(w.x, w.y, w.z); X().face(a.m.g, w, a.f, a.toward, 1 - Math.exp(-dt * 8));
      if (a.lie) a.m.g.rotation.y += 0;
      a.m.anim.update(dt); if (a.m.anim.cur === "Fixing_Kneeling") V.prayHands(a.m.inst, a.m.k);
    }
  }

  // ---------------- main update (called from game.js tick) ----------------
  ST.update = function (dt, I) {
    ST.I = I || {}; ST.t += dt; const g = G(); if (!g || !g.E) return;
    if (ST.hold && I && I.pry && !g.dlg) { const h = ST.hold; h.p = Math.min(h.total, h.p + dt); }
    if (ST.hold) { const h = ST.hold; let k = -1; for (let i = 0; i < h.lines.length; i++) if (h.p >= h.lines[i][0]) k = i; if (k !== h.shown) { h.shown = k; const L = h.lines[k]; if (L && L[4]) L[4](); }
      if (h.o.onP) h.o.onP(h.p / h.total); if (h.o.heart && I && I.pry) { h.hb = (h.hb || 0) - dt; if (h.hb <= 0 && h.p < h.total * .92) { h.hb = 1.15; g.sfx("step", 2.2); } } }
    for (const co of ST.scripts) step(co, dt); ST.scripts = ST.scripts.filter((c) => !c.done);
    updateActors(dt);
    ST.black += clamp(ST.blackT - ST.black, -dt * (ST.blackSp || 1), dt * (ST.blackSp || 1));
    ST.dim = lerp(ST.dim, ST.dimT, 1 - Math.exp(-dt * 2)); ST.box = lerp(ST.box, ST.boxT, 1 - Math.exp(-dt * 3));
    ST.zoom = lerp(ST.zoom, ST.zoomT, 1 - Math.exp(-dt * 1.6)); ST.focusK = lerp(ST.focusK, ST.focusKT, 1 - Math.exp(-dt * 2));
    if (ST.cardS) ST.cardS.t += dt;
    if (window.CHURCH && CHURCH.update) CHURCH.update(dt, I);
    act1(dt);
  };
  ST.music = function () { return ST.mus; };
  ST.cam = function (want, look, dt, nx, nz, tx, tz) {
    if (!window.V3API) return;
    if (window.CHURCH && CHURCH.cam && G().E.br === "church") CHURCH.cam(want, look, dt, nx, nz, tx, tz);
    if (window.CHURCH && CHURCH.extCam) CHURCH.extCam(want, look, dt); // [church r5] walking out of the church door onto the road
    if (ST.focus && ST.focusK > .001) { const d = ST.focus.clone().sub(look).multiplyScalar(ST.focusK * .7); look.add(d); want.x += d.x; want.z += d.z; want.y += d.y * .5; }
    if (Math.abs(ST.zoom - 1) > .002) { want.sub(look).multiplyScalar(ST.zoom).add(look); }
  };
  ST.intercept = function () { if (ST.flags.prologueDone) { setTimeout(() => G() && G().toast && G().toast("The vigil is behind you. (Add ?fresh to the address to begin anew.)", 5), 1500); return false; }
    if (/[?&]noprologue/.test(location.search) || !window.CHURCH || !W3.BR.church) return false; CHURCH.begin(); return true; };

  // ---------------- HUD overlay (called from drawHUD before the dialogue box) ----------------
  ST.hud = function (g, W, H) {
    if (!window.V3API) return;
    const lbl = (k) => window.INPUT ? INPUT.glyph(k) : "F"; // [controls] live device glyph (F / RT / R2 / ZR / ✋ Pray)
    if (ST.dim > .005) { g.fillStyle = `rgba(4,2,6,${ST.dim})`; g.fillRect(0, 0, W, H); }
    if (ST.box > .005) { const b = H * .11 * ST.box; g.fillStyle = "#000"; g.fillRect(0, 0, W, b); g.fillRect(0, H - b, W, b); }
    if (ST.hold) { const h = ST.hold, L = h.lines[h.shown];
      if (L && L[2]) { const bg = g.createLinearGradient(0, H * .3 - 70, 0, H * .3 + 60); bg.addColorStop(0, "rgba(0,0,0,0)"); bg.addColorStop(.35, "rgba(6,3,8,.55)"); bg.addColorStop(.75, "rgba(6,3,8,.55)"); bg.addColorStop(1, "rgba(0,0,0,0)"); g.fillStyle = bg; g.fillRect(0, H * .3 - 70, W, 130);
        g.textAlign = "center"; g.globalAlpha = 1; g.font = (L[3] ? "italic " : "") + "22px Georgia, serif"; g.fillStyle = "rgba(0,0,0,.7)"; wrapC(g, L[2], W / 2 + 1, H * .3 + 1, Math.min(820, W - 60), 30);
        g.fillStyle = L[3] ? "#f0d9a0" : "#f2e6cc"; wrapC(g, L[2], W / 2, H * .3, Math.min(820, W - 60), 30);
        if (L[1]) { g.font = "600 14px Georgia"; g.fillStyle = "#d8a850"; g.fillText(L[1], W / 2, H * .3 - 34); } g.textAlign = "left"; }
      // [church r5] the prompt sits low in the frame on its own dark plate (it used to float faint on the actors' chests)
      const txt = window.INPUT && INPUT.device === "touch" ? "Hold \u270b or your finger anywhere to " + h.label : "Hold " + lbl("pry") + " to " + h.label;
      g.font = "italic 18px Georgia"; const tw = g.measureText(txt).width, cx = W / 2 - tw / 2 - 8, cy = H - Math.max(42, H * .075), k = h.p / h.total;
      g.fillStyle = "rgba(4,2,6,.78)"; g.beginPath(); if (g.roundRect) g.roundRect(cx - 34, cy - 30, tw + 92, 60, 30); else g.rect(cx - 34, cy - 30, tw + 92, 60); g.fill();
      g.strokeStyle = "rgba(232,192,96,.35)"; g.lineWidth = 1; g.stroke(); g.textAlign = "left"; g.fillStyle = `rgba(246,236,212,${.85 + .15 * Math.sin(ST.t * 3)})`; g.fillText(txt, cx + 34, cy + 6);
      g.lineWidth = 4; g.strokeStyle = "rgba(255,255,255,.15)"; g.beginPath(); g.arc(cx, cy, 22, 0, 7); g.stroke();
      g.strokeStyle = "#e8c060"; g.beginPath(); g.arc(cx, cy, 22, -Math.PI / 2, -Math.PI / 2 + k * Math.PI * 2); g.stroke();
      g.font = "600 14px Georgia"; g.textAlign = "center"; g.fillStyle = "#f2e6cc"; g.fillText(lbl("pry"), cx, cy + 5); g.textAlign = "left"; }
    if (ST.prompt) { const p = ST.prompt, E = G().E; const near = E.br === p.br && Math.abs(E.s - p.s) < p.r;
      const v = G().wpos({ br: p.br, s: p.s, lat: 0, y: 2.3 }), q = new T.Vector3(v.x, v.y, v.z).project(G().cam);
      if (q.z < 1) { const x = (q.x * .5 + .5) * W, y = (-q.y * .5 + .5) * H; g.textAlign = "center"; g.globalAlpha = near ? 1 : .55;
        g.fillStyle = "rgba(10,6,12,.75)"; g.font = "16px Georgia"; const tw = g.measureText(p.label).width + 46; g.fillRect(x - tw / 2, y - 20, tw, 28); g.strokeStyle = "#c8a060"; g.strokeRect(x - tw / 2 + .5, y - 19.5, tw, 28);
        g.fillStyle = "#e8c060"; g.font = "600 13px Georgia"; g.fillText(lbl("pry"), x - tw / 2 + 16, y - 1); g.fillStyle = "#f2e6cc"; g.font = "16px Georgia"; g.fillText(p.label, x + 10, y); g.globalAlpha = 1; g.textAlign = "left"; } }
    if (ST.cardS) { const c = ST.cardS, a = Math.min(1, c.t / .8, (c.dur - c.t) / .8); g.globalAlpha = Math.max(0, a); g.textAlign = "center";
      g.fillStyle = "#efe2c4"; g.font = "600 46px Georgia, serif"; g.fillText(c.title, W / 2, H * .44); g.fillStyle = "#c8a060"; g.fillRect(W / 2 - 120, H * .44 + 30, 240, 1);
      g.font = "italic 19px Georgia, serif"; g.fillStyle = "#d8ccb0"; wrapC(g, c.sub, W / 2, H * .44 + 62, Math.min(760, W - 60), 26); g.textAlign = "left"; g.globalAlpha = 1; }
    if (ST.black > .003) { g.fillStyle = `rgba(0,0,0,${ST.black})`; g.fillRect(0, 0, W, H); if (ST.cardS) { const c = ST.cardS, a = Math.min(1, c.t / .8, (c.dur - c.t) / .8); g.globalAlpha = Math.max(0, a) * ST.black; g.textAlign = "center"; g.fillStyle = "#efe2c4"; g.font = "600 46px Georgia, serif"; g.fillText(c.title, W / 2, H * .44); g.fillStyle = "#c8a060"; g.fillRect(W / 2 - 120, H * .44 + 30, 240, 1); g.font = "italic 19px Georgia, serif"; g.fillStyle = "#d8ccb0"; wrapC(g, c.sub, W / 2, H * .44 + 62, Math.min(760, W - 60), 26); g.textAlign = "left"; g.globalAlpha = 1; } }
  };
  function wrapC(g, s, x, y, w, lh) { const words = s.split(" "); let line = "", lines = []; for (const wd of words) { const t = line + wd + " "; if (g.measureText(t).width > w && line) { lines.push(line); line = wd + " "; } else line = t; } lines.push(line); lines.forEach((l, i) => g.fillText(l.trim(), x, y + i * lh)); }

  // ---------------- Act 1 beats ----------------
  // apparitions: a cast member drawn as light (the angel) or as a warm, translucent memory
  // luminous apparitions: translucent, self-lit, a fresnel rim of light; motes of light rise from them (glowMotes)
  function ghost(a, col, op) { const rim = new T.Color(col); a.glowCol = rim; a.m.inst.root.traverse((o) => { if (!o.isMesh) return; const one = !Array.isArray(o.material);
    const ms = (one ? [o.material] : o.material).map((m0) => { const m = m0.clone(); m.transparent = true; m.opacity = op; m.depthWrite = false; if (/_outline$/.test(o.name)) { m.visible = false; return m; }
      if (m.color) m.color.lerp(rim, .55); if (m.emissive) m.emissive.copy(rim).multiplyScalar(.35);
      if (m.isMeshStandardMaterial || m.isMeshPhongMaterial || m.isMeshLambertMaterial) { m.onBeforeCompile = (sh) => { sh.uniforms.rimC = { value: rim }; sh.fragmentShader = "uniform vec3 rimC;\n" + sh.fragmentShader.replace("#include <emissivemap_fragment>",
        "#include <emissivemap_fragment>\n float frR = pow(1.0 - abs(dot(normalize(vNormal), normalize(vViewPosition))), 2.2); totalEmissiveRadiance += rimC * (0.25 + frR * 2.6);"); }; m.customProgramCacheKey = () => "ghostRim"; }
      m.needsUpdate = true; return m; });
    o.material = one ? ms[0] : ms; o.castShadow = false; o.renderOrder = 8; }); }
  function glowMotes(a, op) { if (!a || a.vis === 0 || Math.random() > .3 * op) return; const w = G().wpos(a), c = a.glowCol || new T.Color(1, .9, .7);
    FX.dot.add({ x: w.x + (Math.random() - .5) * .6, y: w.y + Math.random() * (a.hh || 1.7), z: w.z + (Math.random() - .5) * .4, vx: 0, vy: .25 + Math.random() * .3, vz: 0, life: 2, max: 2, s0: .05, s1: .01, c0: [c.r, c.g, c.b], a: .8 * op, r: 0, wob: 1, ph: Math.random() * 9, fin: .3, fo: 1 }); }
  function setOp(a, op) { a.m.inst.root.traverse((o) => { if (!o.isMesh) return; for (const m of (Array.isArray(o.material) ? o.material : [o.material])) m.opacity = op * (/_outline$/.test(o.name) ? .5 : 1); }); }
  function wings(a) { // two feathered fans of light behind the angel's shoulders
    const sh = new T.Shape(); sh.moveTo(0, 0); for (let i = 0; i <= 6; i++) { const t = i / 6, ang = .25 + t * 1.25; sh.quadraticCurveTo(Math.cos(ang) * 1.5 + .2, Math.sin(ang) * 1.5 + .35, Math.cos(ang + .12) * 1.25, Math.sin(ang + .12) * 1.25); } sh.lineTo(0, 0);
    const mat = new T.MeshBasicMaterial({ color: 0xfff0c8, transparent: true, opacity: .55, side: T.DoubleSide, depthWrite: false, blending: T.AdditiveBlending, fog: false });
    const g = new T.Group(); for (const sd of [1, -1]) { const m = new T.Mesh(new T.ShapeGeometry(sh), mat); m.scale.set(sd * .95, 1, 1); m.position.set(0, 1.35, -.12); m.rotation.y = sd * .35; g.add(m); } a.m.g.add(g); a.wingMat = mat; return g; }
  function engaged(r = 14) { const g = G(), E = g.E; return g.foes.some((e) => e.alive && e.active && e.st !== "idle" && !e.subdued && e.br === E.br && Math.abs(e.s - E.s) < r); }
  function free() { const g = G(); return g.mode === "play" && g.ctrl && !g.dlg && !ST.busy && !g.E.dead && !engaged(); }

  // the guardian angel at the smithy shrine (Psalm 90 in the Vulgate numbering, as Elias would have heard it)
  function* angelScene() {
    const g = G(), E = g.E; ST.busy = 1; ST.lockE(); E.f = 1; ST.mus = "angel"; ST.boxT = 1; ST.zoomT = .82;
    const A = ST.actor("young", 1.95, E.br, E.s - 1.7, -.5, 1); A.m.anim.play("Idle_Loop"); ghost(A, 0xfff2d0, 0); wings(A); A.toward = .6; let op = 0;
    const lt = new T.PointLight(0xffe8b0, 0, 9, 1.3); g.scene.add(lt);
    for (let i = 0; i < 60; i++) { op = i / 60; setOp(A, op * .7); A.wingMat.opacity = op * .5; const w = g.wpos(A); lt.position.set(w.x, w.y + 1.6, w.z); lt.intensity = op * 4; if (i % 6 === 0) g.FX.holy(w.x, w.y + 1.4, w.z, 3, 1.2); glowMotes(A, op); yield 1 / 60; }
    ST.run((function* () { for (let k = 0; k < 3600 && A.vis !== 0 && lt.intensity > .05; k++) { glowMotes(A, .8); yield 1 / 60; } })(), "motesA");
    yield* ST.say([["", "A light, behind you. Somehow you are not afraid of it."], ["YOUR GUARDIAN ANGEL", "Elias. From the day you were born, I have stood beside you."]]);
    E.f = -1; yield .4;
    yield* ST.say([["ELIAS", "Then where were you tonight? Where were you when they took her?"],
      ["YOUR GUARDIAN ANGEL", "Beside you, at the door. Beside your father, to his last breath. And Mira is not alone: her own angel has not left her for an instant."],
      ["ELIAS", "I can't do this alone."], ["YOUR GUARDIAN ANGEL", "You were never alone. Rise. When the road falls away beneath you, I will bear you up."],
      ["", "“For he hath given his angels charge over thee, to keep thee in all thy ways. In their hands they shall bear thee up.” (Psalm 90:11–12)"]]);
    E.maxhp += 1; E.hp = E.maxhp; g.goldFlash = .9; g.sfx("michael", .6); { const w = g.wpos(E); g.FX.holy(w.x, w.y + 1.2, w.z, 40, 2.5); }
    g.toast("Your guardian angel keeps watch: one more heart.", 4);
    for (let i = 0; i < 70; i++) { op = 1 - i / 70; setOp(A, op * .8); A.wingMat.opacity = op * .5; lt.intensity = op * 4; yield 1 / 60; }
    A.vis = 0; g.scene.remove(A.m.g); g.scene.remove(lt); ST.actors = ST.actors.filter((x) => x !== A);
    ST.mus = null; ST.boxT = 0; ST.zoomT = 1; ST.freeE(); ST.busy = 0; ST.flags.angel = 1;
  }
  // the widow and her boy: mercy costs a flask of holy water
  let widow = null, boy = null, reliq = null, ribbon = null;
  function* mercyScene() {
    const g = G(), E = g.E; ST.busy = 1; ST.lockE(); E.f = Math.sign(widow.s - E.s) || 1;
    if (!ST.flags.mercyMet) { ST.flags.mercyMet = 1; yield* ST.say([["A MOTHER", "Please… water. My boy breathed the smoke, and the well is burning. I have nothing."]]); }
    if (E.flasks <= 0) { yield* ST.say([["", "You have no holy water left. A wayside cross would fill your flasks again."]]); ST.freeE(); ST.busy = 0; return; }
    ST.mus = "memory"; yield* ST.holdSeq("give her your flask", [[0, "", "Give her one of your flasks."]], 1.6);
    E.flasks--; g.sfx("splash"); const w = g.wpos(boy); g.FX.holy(w.x, w.y + .4, w.z, 16, 1.2, [.7, .85, 1]); yield .5;
    ST.pose(boy, "Sitting_Idle_Loop"); yield .8;
    yield* ST.say([["A MOTHER", "God reward you, child. God reward you."], ["THE BOY", "Who are you?"], ["ELIAS", "Just a pilgrim."],
      ["A MOTHER", "Then go with God, pilgrim. I will pray for the one you are looking for."], ["", "“Blessed are the merciful: for they shall obtain mercy.” (Matthew 5:7)"]]);
    g.gainFervor(40); g.goldFlash = .5; g.toast("Mercy shown. Your fervor rises.", 3);
    ST.flags.mercy = 1; ST.mus = null; ST.freeE(); ST.busy = 0;
  }
  // St Lucy's reliquary on the chapel steps: a memory of Tomas teaching his son to swing
  function* memoryScene() {
    const g = G(), E = g.E; ST.busy = 1; ST.lockE(); ST.kneelE(); ST.mus = "memory"; ST.boxT = 1; reliq.taken = 1; g.scene.remove(reliq.g); g.sfx("pick");
    yield* ST.say([["", "A little reliquary of St Lucy, dropped on the chapel steps. It is warm in your hand. And all at once you are nine years old again, in the workshop that smelled of walnut and lamp oil…"]]);
    const s0 = E.s + 2.6, Tm = ST.actor("tomas", 1.8, E.br, s0 + 1.3, -.4, -1), Y = ST.actor("young", 1.3, E.br, s0, -.4, 1); ghost(Tm, 0xffc880, 0); ghost(Y, 0xffc880, 0); Tm.toward = Y.toward = .5;
    for (let i = 0; i < 50; i++) { setOp(Tm, i / 50 * .6); setOp(Y, i / 50 * .6); yield 1 / 60; }
    const memL = new T.PointLight(0xffc880, 2.5, 7, 1.4); { const w = g.wpos(Tm); memL.position.set(w.x - .6, w.y + 1.4, w.z + .8); } g.scene.add(memL); let memOn = 1;
    ST.run((function* () { while (memOn) { glowMotes(Tm, .7); glowMotes(Y, .7); yield 1 / 60; } g.scene.remove(memL); })(), "motesM");
    Tm.m.anim.play("Idle_Talking_Loop"); Y.m.anim.play("Sword_Idle");
    yield* ST.say([["TOMAS", "No, no. Not with your arm. Plant your feet, Elias."], ["TOMAS", "The strength comes up from the ground, through the whole of you. Like prayer: it is not only the lips that pray. It is the whole man."],
      ["YOUNG ELIAS", "Like this, Papa?"], ["TOMAS", "Like that. Now hold it… hold it… and let it come down."]]);
    Y.m.anim.play("Sword_Attack", { once: 1, restart: 1 }); yield .45; g.sfx("hit", .6); g.shake = .3; yield .6;
    yield* ST.say([["TOMAS", "There. You see? Not anger. Resolve."]]);
    for (let i = 0; i < 60; i++) { setOp(Tm, (1 - i / 60) * .6); setOp(Y, (1 - i / 60) * .6); memL.intensity = 2.5 * (1 - i / 60); yield 1 / 60; } memOn = 0;
    for (const a of [Tm, Y]) { g.scene.remove(a.m.g); } ST.actors = ST.actors.filter((x) => x !== Tm && x !== Y);
    yield* ST.say([["ELIAS", "I'll hold it, Papa. I'll hold on."]]);
    E.fervor = 100; g.goldFlash = .8; g.sfx("pulse", .7); g.toast("Not anger. Resolve. Your fervor is full.", 3.5);
    ST.boxT = 0; ST.mus = null; ST.freeE(); ST.busy = 0; ST.flags.memory = 1;
  }
  function* ribbonScene() {
    const g = G(), E = g.E; ST.busy = 1; ST.lockE(); ribbon.taken = 1; g.scene.remove(ribbon.g); g.sfx("pick"); ST.mus = ""; ST.boxT = 1; ST.zoomT = .85;
    E.anim.play("Crouch_Idle_Loop", { fade: .3 });
    yield* ST.say([["", "A red ribbon, caught on the stones of the gate. Mira's."], ["ELIAS", "She tied it this morning. She was singing."], ["ELIAS", "Hold on, Mira. I'm coming."]]);
    ST.boxT = 0; ST.zoomT = 1; ST.mus = null; ST.freeE(); ST.busy = 0; ST.flags.ribbon = 1; g.toast("Walk on, toward the fire and the dawn beyond it.", 3);
  }
  ST.finale = function () { ST.run(finaleScene(), "finale"); };
  function* finaleScene() {
    const g = G(), E = g.E, x = X(); ST.busy = 1; ST.lockE(); E.f = 1; ST.mus = "dawn"; ST.boxT = 1; yield .8; ST.kneelE(); yield 1;
    yield* ST.holdSeq("pray", [[0, "", "Pater noster, qui es in caelis, sanctificetur nomen tuum.", 1], [2.6, "", "Our Father, who art in heaven, hallowed be Thy name.", 1],
      [5.2, "", "…et ne nos inducas in tentationem, sed libera nos a malo.", 1], [7.8, "", "…and lead us not into temptation, but deliver us from evil.", 1]], 10.4,
      { onP: (p) => { ST.zoomT = 1 - p * .25; } });
    yield* ST.say([["ELIAS", "The fire is out. The bells of St Lucy were bound at last night's Gloria, as every year, until the Gloria of the Easter Vigil. Yet one rang in the dark, and no man's hand was on the rope."], ["ELIAS", "Today He goes to the Cross. On the third day He will rise. Let the valley rise with Him."],
      ["", "Rome lies far to the south. The Count's riders are already on the road."], ["", "Somewhere on that road, Mira is still praying. For you. And for the man who took her."]]);
    ST.boxT = 0; yield 1;
    const D = window.V3DBG; document.getElementById("endc").hidden = false; const es = document.getElementById("endstats");
    if (es) es.textContent = `Foes laid low: ${E.kills} · Aves gathered: ${x.RS.aves} · Beads strung: ${x.RS.eq.map((b) => D.BEADS[b].name).join(", ") || "none"}${ST.flags.mercy ? " · You gave the mother and her boy your holy water" : ST.flags.mercyMet ? " · You passed by the mother and her boy" : ""}. Next: Act II, The Little Poor Man (Assisi).`;
    ST.busy = 0;
  }
  let a1init = 0;
  function initAct1() {
    a1init = 1; const g = G();
    // the widow and her boy, by a burnt wall on the Burning Road
    const sW = Math.round(W3.BR.road.len * .3);
    widow = ST.actor("widow", 1.68, "road", sW, -2.3, 1); ST.pose(widow, "kneel"); widow.toward = .7;
    boy = ST.actor("boy", 1.25, "road", sW + .9, -2.2, -1); boy.m.anim.play("Death01", { once: 1, at: .98, speed: 0 }); boy.idle = "Death01"; boy.toward = .5;
    // St Lucy's reliquary (gold, small, glowing) on the chapel steps
    const rg = new T.Group(); const gold = new T.MeshToonMaterial({ color: 0xe8b850, emissive: 0x6a4a10 });
    const box = new T.Mesh(new T.BoxGeometry(.22, .16, .14), gold), roof = new T.Mesh(new T.ConeGeometry(.15, .12, 4), gold); roof.position.y = .14; roof.rotation.y = Math.PI / 4;
    const crs = new T.Mesh(new T.BoxGeometry(.03, .1, .02), gold); crs.position.y = .25; rg.add(box, roof, crs); g.scene.add(rg); reliq = { g: rg, br: "chapel", s: 40, lat: -.6 };
    // Mira's red ribbon caught on the gate
    const rb = new T.Group(); const red = new T.MeshToonMaterial({ color: 0xc01828, emissive: 0x400408, side: T.DoubleSide });
    for (let i = 0; i < 2; i++) { const m = new T.Mesh(new T.PlaneGeometry(.06, .6, 1, 6), red); m.position.set(i * .07, -.3, 0); m.rotation.z = i ? .25 : -.15; rb.add(m); } g.scene.add(rb); ribbon = { g: rb, br: "gate", s: 5, lat: -.4, t: 0 };
  }
  function act1(dt) {
    const g = G(); if (!g || g.mode !== "play") return; if (!a1init) { if (!window.W3 || !W3.BR.road) return; initAct1(); }
    const E = g.E, x = X();
    // the props glint
    if (reliq && !reliq.taken) { const w = g.wpos(reliq); reliq.g.position.set(w.x, w.gy + .45 + Math.sin(ST.t * 2) * .05, w.z); reliq.g.rotation.y += dt; reliq.g.visible = E.br === "chapel"; if (reliq.g.visible && Math.random() < dt * 3) g.FX.holy(w.x, w.gy + .6, w.z, 1, .4); }
    if (ribbon && !ribbon.taken) { ribbon.t += dt; const w = g.wpos(ribbon); ribbon.g.position.set(w.x, w.gy + 1.1, w.z); ribbon.g.children.forEach((m, i) => { m.rotation.x = Math.sin(ribbon.t * 3 + i) * .35; }); ribbon.g.visible = E.br === "gate"; }
    if (!free()) return;
    if (!ST.flags.angel && E.br === "road" && Math.abs(E.s - Math.round(W3.BR.road.len * .55)) < 2) ST.run(angelScene(), "angel");
    else if (!ST.flags.mercy && widow && E.br === "road" && Math.abs(E.s - widow.s) < 1.6) { ST.prompt = { label: "Give water", br: "road", s: widow.s + .4, r: 1.6 }; if (ST.I.pryP) { ST.prompt = null; ST.run(mercyScene(), "mercy"); } }
    else if (!ST.flags.memory && reliq && E.br === "chapel" && Math.abs(E.s - reliq.s) < .9) ST.run(memoryScene(), "memory");
    else if (!ST.flags.ribbon && ribbon && E.br === "gate" && Math.abs(E.s - ribbon.s) < .9) ST.run(ribbonScene(), "ribbon");
    else if (ST.prompt && ST.prompt.br === "road" && !ST.flags.mercy && !(E.br === "road" && Math.abs(E.s - widow.s) < 1.6)) ST.prompt = null;
  }
})();
