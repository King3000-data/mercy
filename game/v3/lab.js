// MERCY — Character Lab (game/lab.html). Every character and every move, built and driven by the game's own code:
//   people      STORY.actor -> V3API.mkHuman -> VCHAR.build (the church / story cast)
//   the band    V3API.spawn(kind) -> ENEMIES' factories (weapons, hats, torches, costumes)    demons: imp / hound / puglin
//   Elias       the real player (V3DBG.run with injected keys): MOVES, stanceFor, swordPose, bodyLean, armIK, trail
//   scenes      VPOSE (vchar/poses.js): the vigil hand-hold exactly as church.js should use it
// Studio camera (orbit) or the game camera (updateCam); studio light or the game's night light; world hidden or shown.
// Automation: LAB.show(key) · LAB.clip(name, t01) · LAB.move(name) · LAB.step(sec) · LAB.cam(mode) · LAB.look(mode) · LAB.shot()
(function () {
  "use strict";
  if (!/[?&]noprologue/.test(location.search)) { location.replace(location.pathname + (location.search ? location.search + "&" : "?") + "noprologue"); return; }
  const Q = new URLSearchParams(location.search);
  const LAB = window.LAB = { ready: 0 };
  let G, T, V, D, ST, S3, scene, cam, R;
  const PEOPLE = { elias: 1.8, young: 1.3, boy: 1.25, mira: 1.22, tomas: 1.8, anselm: 1.74, widow: 1.68, count: 1.9 };
  const BAND = ["soldier", "bandit", "zealot", "brute", "crossbow"], BEASTS = ["firebrand", "imp", "hound", "puglin"];
  // player moves as the player presses them (keys held for one frame, or a sequence)
  const MOVES = {
    "Fendente (combo 1)": [{ atk: 1 }], "Riverso (combo 2)": [{ atk: 1 }, .2, { atk: 1 }], "Colpo (combo 3)": [{ atk: 1 }, .2, { atk: 1 }, .2, { atk: 1 }],
    "Colpo (heavy)": [{ hvy: 1 }], "Stoccata (fwd+heavy)": [{ hvy: 1, r: 1 }], "Montante (up+fwd)": [{ atk: 1, u: 1, r: 1 }], "Sotto in su (up)": [{ atk: 1, u: 1 }],
    "Tondo basso (down)": [{ atk: 1, d: 1 }], "Plunge (air+down)": [{ jmp: 1 }, .25, { atk: 1, d: 1 }], "Guard": "guard", "Roll": [{ dge: 1, r: 1 }], "Holy water": [{ thr: 1 }],
    "Staff shove (no sword)": "shove",
  };
  const st = { sub: null, kind: "", paused: 0, sp: 1, cam: Q.get("cam") || "studio", look: Q.get("look") || "studio", world: 0, yaw: -.55, pitch: .12, dist: 4.2, held: {}, seq: null, seqT: 0, clipT: null, pose: null };
  const subs = {}; // key -> { kind: "player"|"actor"|"foe", a/e, m }
  let hidden = [], lights = null, floor = null, last = 0, fogSave = null, bgSave = null;
  const $ = (id) => document.getElementById(id);

  const iv = setInterval(() => { if (window.V3API && window.V3DBG && window.STORY && window.ENEMIES && ENEMIES.types && ENEMIES.types.soldier && V3API.mode === "title") { clearInterval(iv); setup(); } }, 50);

  function setup() {
    G = V3API; T = G.T; V = VCHAR; D = V3DBG; ST = STORY; S3 = V3S; scene = G.scene; cam = G.cam; R = D.R;
    D.skip(); S3.RS.has = 1; D.start(); D.run(1 / 60, {}, 1); D.god(); // title -> play (no prologue), widow's greeting skipped
    for (const e of G.foes.slice()) G.destroyFoe(e);
    D.run(.1, {}, 1);
    const E = G.E; st.home = { br: E.br, s: E.s };
    // the world is hidden in the studio: remember every top-level object present now (the player's own meshes stay)
    const keep = new Set([E.g, E.sw, E.trail, E.staff, E.ward, E.glow]);
    for (const o of scene.children) if (!keep.has(o) && !o.isCamera) hidden.push([o, o.visible]);
    fogSave = scene.fog; bgSave = scene.background;
    lights = new T.Group(); const key = new T.DirectionalLight(0xfff0dc, 2.6); key.position.set(3, 5, 4); key.castShadow = true; key.shadow.mapSize.set(1024, 1024);
    const kc = key.shadow.camera; kc.left = kc.bottom = -3; kc.right = kc.top = 3; kc.near = .5; kc.far = 20; key.shadow.bias = -.0005;
    const fill = new T.HemisphereLight(0xc8d0e8, 0x403028, 1.2), rim = new T.DirectionalLight(0xa0b8ff, 1.6); rim.position.set(-3, 3, -4);
    lights.add(key, key.target, fill, rim); scene.add(lights); lights.userData.key = key;
    floor = new T.Mesh(new T.CircleGeometry(4, 48), new T.MeshStandardMaterial({ color: 0x3a3430, roughness: .95 })); floor.rotation.x = -Math.PI / 2; floor.receiveShadow = true; scene.add(floor);
    { const ring = new T.Mesh(new T.RingGeometry(.98, 1, 64), new T.MeshBasicMaterial({ color: 0x6a5a48 })); ring.rotation.x = -Math.PI / 2; ring.position.y = .002; floor.add(ring); ring.rotation.x = 0; }
    buildUI(); applyLook(); show(Q.get("c") || "elias");
    $("loading").hidden = true; $("lab").hidden = false; LAB.ready = 1;
    if (Q.get("pose") === "handhold") pose("handhold");
    last = performance.now(); requestAnimationFrame(loop);
    // orbit
    let drag = null; const gl = $("gl");
    gl.addEventListener("pointerdown", (e) => { drag = [e.clientX, e.clientY]; }); addEventListener("pointerup", () => { drag = null; });
    addEventListener("pointermove", (e) => { if (!drag) return; st.yaw -= (e.clientX - drag[0]) * .008; st.pitch = Math.max(-.4, Math.min(1.3, st.pitch + (e.clientY - drag[1]) * .006)); drag = [e.clientX, e.clientY]; });
    gl.addEventListener("wheel", (e) => { st.dist = Math.max(1.2, Math.min(30, st.dist * (e.deltaY > 0 ? 1.1 : .9))); e.preventDefault(); }, { passive: false });
  }

  // ---------------- subjects ----------------
  function subj(key) { if (subs[key]) return subs[key]; const E = G.E; let s;
    if (key === "elias") s = { kind: "player", m: E };
    else if (PEOPLE[key]) { const a = ST.actor(key, PEOPLE[key], E.br, E.s, 0, 1); a.toward = .3; s = { kind: "actor", a, m: a.m };
      if (key === "count" && window.COUNT && COUNT.dress) { a.m = s.m; COUNT.dress(a.m, PEOPLE[key]); } }
    else { const e = G.spawn(key, E.br, E.s, BAND.includes(key) ? {} : {}); e.lab = 1; e.f = 1; e.update = () => { e.vs = 0; }; e.post = null; e.keep = 1; e.y = e.fly ? 0 : e.y; s = { kind: "foe", e, m: e.m }; }
    subs[key] = s; return s; }
  function show(key) { const E = G.E; st.pose && endPose();
    for (const k in subs) vis(subs[k], 0);
    const s = subj(key); st.sub = s; st.key = key; vis(s, 1); st.clipT = null; st.seq = null;
    if (s.kind === "player") { D.sword(1); E.st = "free"; E.anim.play("Idle_Loop", { fade: .1 }); }
    else if (s.kind === "actor") { s.a.s = E.s; s.a.lat = 0; s.a.f = 1; s.m.anim.play("Idle_Loop", { restart: 1 }); }
    else { s.e.s = E.s; s.e.lat = 0; s.e.f = 1; s.e.st = "lab"; if (s.e.fly) s.e.y = 0; }
    fillClips(); mark("chars", key); info(); }
  function vis(s, on) { const E = G.E;
    if (s.kind === "player") { E.g.visible = !!on; E.labHide = !on; }
    else if (s.kind === "actor") s.a.vis = on ? 1 : 0;
    else { s.e.m.g.visible = !!on; s.e.gone = on ? 0 : 1; if (s.e.wpn) s.e.wpn.visible = !!on; if (s.e.torchW) s.e.torchW.visible = !!on; if (s.e.hat) s.e.hat.visible = !!on; if (s.e.torch) s.e.torch.visible = !!on; s.e.s = on ? E.s : E.s + 200; } }

  // ---------------- clips ----------------
  function clipsOf(s) { return Object.keys(s.m.anim.clips).sort(); }
  function fillClips() { const sel = $("clip"); sel.innerHTML = "<option value=''>(game behaviour)</option>" + clipsOf(st.sub).map((n) => `<option>${n}</option>`).join(""); }
  function clip(name, t01) { const s = st.sub, an = s.m.anim; if (!name) { st.clipT = null; return; }
    if (s.kind === "player") { G.E.st = "lab"; }
    an.play(name, { restart: 1, fade: 0, speed: 1 }); st.clipName = name; st.clipT = t01 == null ? null : t01;
    if (t01 != null) seekClip(t01); $("clip").value = name; }
  function seekClip(t01) { const an = st.sub.m.anim; const d = an.dur(); for (const mx of an.m) { const a = an.act(mx, an.cur); if (a) { a.time = t01 * d; a.timeScale = 0; a.paused = false; } } for (const mx of an.m) mx.update(0); st.clipT = t01; $("scrub").value = t01; }

  // ---------------- player moves ----------------
  function move(name) { if (st.key !== "elias") show("elias"); const E = G.E, m = MOVES[name]; st.clipT = null; E.st = "free"; D.sword(1);
    if (m === "guard") { st.held = { blk: 1 }; st.seq = null; return; }
    if (m === "shove") { D.sword(0); st.seq = [{ atk: 1 }, .9, "sword"]; st.seqT = 0; st.held = {}; return; }
    st.held = {}; st.seq = m.slice(); st.seqT = 0; }
  function runSeq(dt) { if (!st.seq) return {}; if (st.seqT > 0) { st.seqT -= dt; return {}; }
    while (st.seq.length) { const x = st.seq.shift(); if (typeof x === "number") { st.seqT = x; return {}; } if (x === "sword") { D.sword(1); continue; } return x; }
    st.seq = null; return {}; }

  // ---------------- scenes ----------------
  // the vigil: Tomas flat on his back, Elias on both knees beside him clasping his raised hand (VPOSE.handHold)
  function pose(name) { if (name !== "handhold") return; show("elias"); const E = G.E;
    const t = subj("tomas"); vis(t, 1); t.a.s = E.s; t.a.lat = .35; t.a.f = 1; t.a.toward = 0; t.m.anim.play("Idle_Loop", { speed: 0, at: 0, restart: 1, fade: 0 });
    E.st = "lab"; E.anim.play("Idle_Loop", { speed: 0, at: 0, restart: 1, fade: 0 }); D.sword(0);
    st.pose = { name, t, t0: G.time, dead: null }; mark("poses", name); }
  function endPose() { const p = st.pose; if (!p) return; VPOSE.lie(p.t.m.inst, p.t.m.k, false); VPOSE.reset(p.t.m.inst); VPOSE.reset(G.E.inst); vis(p.t, 0); G.E.st = "free"; st.pose = null; mark("poses", ""); }
  function poseFrame() { const p = st.pose; if (!p) return; const E = G.E, tm = p.t.m, k = 1;
    // Tomas lies along the path, head toward -s; his group's -Z is the head-ward axis
    const w = G.wpos({ br: E.br, s: E.s + .1, lat: .25 }); tm.g.position.set(w.x, w.gy, w.z); tm.g.rotation.set(0, Math.atan2(w.tx, w.tz), 0); // group +Z along +s: head (-Z) toward -s
    VPOSE.lie(tm.inst, PEOPLE.tomas / 1.8, true);
    // Elias kneels on the far side (away from the camera) so both faces read in the side view
    const side = st.handSide || -1; const yaw = VPOSE.handHoldPlace(tm.g, 1.8, side, E.g.position); E.g.rotation.set(0, yaw, 0);
    E.g.updateMatrixWorld(true); tm.g.updateMatrixWorld(true);
    const dead = p.dead != null ? Math.min(1, (G.time - p.dead) / 2.2) : 0;
    VPOSE.handHold(E.inst, tm.inst, { floor: w.gy, k, kt: PEOPLE.tomas / 1.8, w: 1, dead, time: G.time, curl: V.curlFingers });
  }

  // ---------------- camera / look ----------------
  function applyLook() { const L = st.look === "game", W = st.world;
    for (const [o, v] of hidden) o.visible = W ? v : (L && (o === S3.hemi || o === S3.moon || o === S3.ambL) ? true : false);
    if (!W && L) for (const l of [S3.hemi, S3.moon, S3.ambL]) if (l) l.visible = true;
    lights.visible = !L; floor.visible = !W; scene.fog = L || W ? fogSave : null; scene.background = L || W ? bgSave : new T.Color(0x2a2430);
    mark("looks", L ? "game" : "studio"); }
  function camFrame() { const E = G.E, s = st.sub; const g = s.kind === "player" ? E.g : s.m.g; const p = g.position;
    floor.position.set(p.x, (st.pose ? p.y : G.wpos(E).gy) + .001, p.z); lights.position.set(p.x, p.y, p.z); lights.userData.key.target.position.set(0, 0, 0);
    if (st.cam === "game") return; // updateCam already placed it
    const w = G.wpos(E), nx = -w.tz, nz = w.tx; // camera side of the path
    const base = Math.atan2(nx, nz); let yaw = base + (st.cam === "front" ? 0 : st.cam === "side" ? 0 : st.yaw), pitch = st.pitch, dist = st.dist;
    if (st.cam === "front") { yaw = Math.atan2(g.getWorldDirection(new T.Vector3()).x, g.getWorldDirection(new T.Vector3()).z); pitch = .05; dist = 3.2; }
    if (st.cam === "face") { const h = s.m.inst ? G.boneW(s.m, "Head") : p; const d = g.getWorldDirection(new T.Vector3()); cam.position.set(h.x + d.x * .9, h.y + .05, h.z + d.z * .9); cam.lookAt(h.x, h.y + .02, h.z); return; }
    const ty = p.y + (s.m.hh || 1.8) * .52 * (st.pose ? .4 : 1);
    cam.position.set(p.x + Math.sin(yaw) * Math.cos(pitch) * dist, ty + Math.sin(pitch) * dist, p.z + Math.cos(yaw) * Math.cos(pitch) * dist); cam.lookAt(p.x, ty, p.z); }

  // ---------------- loop ----------------
  function loop(now) { requestAnimationFrame(loop); const dt = Math.min(.05, (now - last) / 1000); last = now; if (!st.paused) step(dt * st.sp); else render(); }
  function step(dt) { const n = Math.max(1, Math.round(dt * 60 / (1 / 60) / 60)); // game steps at 1/60
    const E = G.E; const keys = Object.assign({}, st.held, runSeq(dt));
    if (st.key === "elias" && st.clipT == null && !st.pose && E.st === "lab") E.st = "free";
    // keep Elias standing on the lab spot (moves lunge him forward: bring him back between moves)
    if (!st.seq && E.st === "free" && E.onG && st.key === "elias" && Math.abs(E.s - st.home.s) > .01) { E.s += (st.home.s - E.s) * Math.min(1, dt * 3); }
    for (const k in subs) { const s = subs[k]; if (s.kind === "foe") { if (s !== st.sub) s.e.s = E.s + 200; else { s.e.s = E.s; s.e.st = "lab"; s.e.vs = 0; s.e.active = 0; } } }
    G.ctrl = 1; E.hp = 99;
    if (st.clipT != null) { D.run(dt, {}, 1); seekClip(st.clipT); }
    else if (st.clipName && st.sub.kind !== "player" && $("clip").value) { D.run(dt, {}, 1); }
    else D.run(dt, keys, 1);
    if (st.sub.kind === "foe" && $("clip").value) st.sub.m.anim.update(0); // foes' mixers are updated by the game only while active
    if (st.sub.kind === "foe" && !$("clip").value) st.sub.m.anim.update(dt);
    if (st.sub.kind === "foe") { const w = G.wpos(st.sub.e); st.sub.m.g.position.set(w.x, w.y + (st.sub.e.y || 0), w.z); G.V3face ? 0 : faceSide(st.sub.m.g, w, 1); }
    if (st.key === "elias" && E.st === "lab" && st.clipT == null && !st.pose) E.anim.update(dt);
    if (E.labHide) E.g.visible = false;
    if (!st.world) for (const [o] of hidden) if (o.visible && !(st.look === "game" && (o === S3.hemi || o === S3.moon || o === S3.ambL))) o.visible = false;
    poseFrame(); render(); info(); }
  function faceSide(g, w, f) { g.rotation.set(0, Math.atan2(w.tx * f - w.tz * .3, w.tz * f + w.tx * .3), 0); }
  function render() { camFrame(); R.render(scene, cam); }
  function info() { const E = G.E, s = st.sub; if (!s) return; const an = s.m.anim;
    $("info").textContent = `${st.key}  ·  ${s.kind}  ·  clip ${an.cur || "-"}${E.st === "atk" && s.kind === "player" ? `  ·  move ${E.mv} ${(E.t / E.M.dur * 100 | 0)}%` : ""}  ·  cam ${st.cam}  ·  ${st.look} light${st.world ? " + world" : ""}`; }

  // ---------------- UI ----------------
  function btns(id, list, fn) { $(id).innerHTML = ""; for (const [k, label] of list) { const b = document.createElement("button"); b.textContent = label; b.dataset.k = k; b.onclick = () => fn(k); $(id).appendChild(b); } }
  function mark(id, k) { for (const b of $(id).querySelectorAll("button")) b.classList.toggle("on", b.dataset.k === k); }
  function buildUI() {
    btns("chars", Object.keys(PEOPLE).map((k) => [k, k]).concat(BAND.map((k) => [k, k]), BEASTS.map((k) => [k, k])), show);
    btns("moves", Object.keys(MOVES).map((k) => [k, k]), move);
    btns("poses", [["handhold", "Vigil hand-hold"], ["die", "…Tomas dies"], ["side", "Swap side"], ["off", "Clear"]], (k) => { if (k === "handhold") pose(k); else if (k === "die" && st.pose) st.pose.dead = G.time; else if (k === "side") st.handSide = -(st.handSide || -1); else endPose(); });
    btns("cams", [["studio", "Studio orbit"], ["game", "Game camera"], ["front", "Front"], ["face", "Face close-up"]], (k) => { st.cam = k; mark("cams", k); });
    btns("looks", [["studio", "Studio light"], ["game", "Game night light"], ["world", "World on/off"]], (k) => { if (k === "world") st.world = st.world ? 0 : 1; else st.look = k; applyLook(); });
    mark("cams", st.cam);
    $("clip").onchange = (e) => { const v = e.target.value; if (!v) { st.clipT = null; st.clipName = null; if (st.sub.kind === "player") G.E.st = "free"; return; } clip(v, null); };
    $("scrub").oninput = (e) => { if (!st.clipName) clip($("clip").value || clipsOf(st.sub)[0], 0); seekClip(+e.target.value); };
    $("play").onclick = () => { st.paused = !st.paused; $("play").textContent = st.paused ? "Play" : "Pause"; };
    $("step").onclick = () => { st.paused = 1; $("play").textContent = "Play"; step(1 / 60); };
    for (const b of document.querySelectorAll("[data-sp]")) b.onclick = () => { st.sp = +b.dataset.sp; for (const c of document.querySelectorAll("[data-sp]")) c.classList.toggle("on", c === b); };
  }

  // ---------------- automation ----------------
  Object.assign(LAB, { show, clip, seekClip, move, pose, endPose, st, subs, MOVES, PEOPLE, BAND, BEASTS,
    cam(m) { st.cam = m; mark("cams", m); }, look(m) { if (m === "world") st.world = 1; else if (m === "noworld") st.world = 0; else st.look = m; applyLook(); },
    pause(v = 1) { st.paused = v; }, step(sec = 1 / 60) { const n = Math.max(1, Math.round(sec * 60)); for (let i = 0; i < n; i++) step(1 / 60); },
    render, shot() { render(); return $("gl").toDataURL("image/png"); }, die() { if (st.pose) st.pose.dead = G.time; } });
})();
