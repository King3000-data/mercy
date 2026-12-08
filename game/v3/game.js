// MERCY 2.5D — game: player, combat, enemies, rosary, HUD, music, camera.
(function () {
  "use strict";
  const T = THREE, $ = (id) => document.getElementById(id), V = window.VCHAR, rnd = Math.random;
  const clamp = (v, a, b) => Math.max(a, Math.min(b, v)), lerp = (a, b, k) => a + (b - a) * k;
  // ---------------- renderer ----------------
  const cv = $("gl");
  const MOBILE = matchMedia("(pointer: coarse)").matches || /Android|iPhone|iPad/i.test(navigator.userAgent) || /[?&]mobile/.test(location.search);
  window.V3MOBILE = MOBILE;
  const R = new T.WebGLRenderer({ canvas: cv, antialias: !MOBILE, powerPreference: "high-performance" });
  const PR = MOBILE ? Math.min(devicePixelRatio, 1) : Math.min(devicePixelRatio, 1.5);
  R.setPixelRatio(PR); R.shadowMap.enabled = true; R.shadowMap.type = T.PCFSoftShadowMap;
  R.outputColorSpace = T.SRGBColorSpace; R.toneMapping = T.ACESFilmicToneMapping; R.toneMappingExposure = 1.75;
  const scene = new T.Scene(); scene.fog = new T.Fog(0x1c1630, 28, 150);
  const cam = new T.PerspectiveCamera(32, 16 / 9, .3, 1000);
  const hemi = new T.HemisphereLight(0x8090c8, 0x302018, 1.1); scene.add(hemi);
  const ambL = new T.AmbientLight(0x3a2c40, .5); scene.add(ambL);
  const moon = new T.DirectionalLight(0xb0c0ff, 1.9); moon.castShadow = true; moon.shadow.mapSize.set(MOBILE ? 1024 : 2048, MOBILE ? 1024 : 2048);
  Object.assign(moon.shadow.camera, { left: -24, right: 24, top: 20, bottom: -20, near: 1, far: 140 }); moon.shadow.bias = -.0006; moon.shadow.normalBias = .04;
  if (window.QUAL) QUAL.init(R, moon); // [world agent] quality preset + 60 fps governor (pixel ratio -> shadows -> particles/props)
  scene.add(moon, moon.target);
  const MOONDIR = new T.Vector3(-.55, .62, -.72).normalize();
  const PL = []; for (let i = 0; i < (MOBILE ? 4 : 7); i++) { const l = new T.PointLight(0xff7a2a, 0, 26, 1.4); scene.add(l); PL.push(l); }
  const hud = $("hud"), H2 = hud.getContext("2d");
  function resize() { const w = innerWidth, h = innerHeight; R.setSize(w, h); cam.aspect = w / h; cam.updateProjectionMatrix(); hud.width = w * devicePixelRatio; hud.height = h * devicePixelRatio; hud.style.width = w + "px"; hud.style.height = h + "px";
    if (window.FX && FX.add) FX.setScale(h * PR, cam.fov); if (V && V.U) { V.U.res.value.set(w * PR, h * PR); V.U.outlinePx.value = 1.7; } }
  addEventListener("resize", resize);

  // ---------------- input ---------------- [Agent CONTROLS] devices, bindings, glyphs, pause menu live in v3/input.js
  const IN = window.INPUT;
  const key = IN.key, prev = {}; let anyKey = 0;
  IN.onAny = () => { anyKey = 1; audioInit(); }; // any key / pad button: starts the game and unlocks audio
  addEventListener("pointerdown", () => { anyKey = 1; audioInit(); }); addEventListener("pointerup", () => { audioInit(); }); addEventListener("touchend", () => { audioInit(); }, { passive: true }); // phones only grant audio/fullscreen on touch END
  // touch controls (phones): touch.js writes into the same action table
  const touchKey = IN.touch; window.V3TOUCH = touchKey;
  const ACTS = ["l", "r", "u", "d", "jmp", "atk", "hvy", "dge", "blk", "thr", "pry", "mic", "pulse", "ward", "menu", "pause", "esc", "ok"];
  // input buffer: a press made up to 150 ms too early (mid-roll, mid-swing, just before landing) still comes out; cleared once the player reacts
  const BUFA = ["jmp", "atk", "hvy", "dge", "thr"], BUFMS = 150, buf = {}; let bufSw = null, bufSwF = 0;
  function readInput() {
    const I = {}, pad = IN.poll(), now = performance.now(), live = mode === "play" && ctrl && !dlg && !menuOpen && !IN.paused && E && !E.dead;
    for (const k of ACTS) { const v = !!(key[k] || pad[k] || touchKey[k]); I[k] = v; const p = v && !prev[k]; prev[k] = v; I[k + "P"] = p; if (p) buf[k] = now; }
    let sw = null, swF = 0;
    if (I.atkP) { if (touchKey.sw) { sw = touchKey.sw; swF = touchKey.swF; } else if (pad.sw) { sw = pad.sw; swF = pad.swF; } } // swipe / right stick = explicit sword move
    if (I.hvyP && E) { I.atkP = true; buf.atk = now; sw = !E.onG && I.d ? "down" : (E.f > 0 ? I.r : I.l) ? "thrust" : "heavy"; swF = 0; } // heavy button: overhead blow, or thrust when pushing forward
    if (touchKey.sw && !touchKey.atk) touchKey.sw = null;
    if (I.atkP) { bufSw = sw; bufSwF = swF; }
    if (live) { for (const k of BUFA) if (!I[k + "P"] && buf[k] && now - buf[k] < BUFMS) { I[k + "P"] = true; if (k === "atk" || k === "hvy") { I.atkP = true; sw = bufSw; swF = bufSwF; } } }
    else for (const k of BUFA) buf[k] = 0;
    if (sw) { I.sw = sw; I.swF = swF; }
    return I;
  }
  // after the player update: drop buffered presses the player has acted on (new state, restarted move, queued combo, take-off)
  function consumeInput(st0, t0, q0, vy0) { if (!E) return;
    if (E.st !== st0 || E.t < t0 || (E.queued && !q0)) for (const k of BUFA) buf[k] = 0;
    if (E.vy > vy0 + 1) buf.jmp = 0; }
  addEventListener("inputdevice", () => { if (menuOpen) drawMenu(); }); // rosary hints follow the device

  // ---------------- audio ----------------
  let AC = null, master = null;
  function audioInit() { if (AC) { if (AC.state === "suspended") AC.resume(); return; } try { AC = new AudioContext(); master = AC.createGain(); master.gain.value = .5; master.connect(AC.destination); if (window.AUD) AUD.init(AC, master); } catch (e) {} MUS.kick(); }
  function noiseBuf() { const b = AC.createBuffer(1, AC.sampleRate, AC.sampleRate), d = b.getChannelData(0); for (let i = 0; i < d.length; i++) d[i] = rnd() * 2 - 1; return b; }
  let NB = null;
  function sfx(kind, vol = 1) {
    if (!AC) return; NB = NB || noiseBuf(); const t = AC.currentTime, g = AC.createGain(); g.connect(window.AUD && AUD.sfxIn || master); // AUD.sfxIn: dry + church-nave convolver send
    const nz = (dur, f0, f1, q = 1, type = "bandpass") => { const s = AC.createBufferSource(); s.buffer = NB; const f = AC.createBiquadFilter(); f.type = type; f.Q.value = q; f.frequency.setValueAtTime(f0, t); f.frequency.exponentialRampToValueAtTime(f1, t + dur); s.connect(f); f.connect(g); s.start(t, rnd()); s.stop(t + dur); };
    const tone = (f0, f1, dur, type = "sine", v = 1) => { const o = AC.createOscillator(), gg = AC.createGain(); o.type = type; o.frequency.setValueAtTime(f0, t); o.frequency.exponentialRampToValueAtTime(f1, t + dur); gg.gain.setValueAtTime(v, t); gg.gain.exponentialRampToValueAtTime(.001, t + dur); o.connect(gg); gg.connect(g); o.start(t); o.stop(t + dur); };
    const env = (a, d, v) => { g.gain.setValueAtTime(0, t); g.gain.linearRampToValueAtTime(v * vol, t + a); g.gain.exponentialRampToValueAtTime(.001, t + a + d); };
    switch (kind) {
      case "swing": env(.01, .18, .35); nz(.2, 900, 3500, 1.5); break;
      case "hit": env(.005, .22, .8); nz(.2, 1400, 200, .8, "lowpass"); tone(160, 50, .18, "triangle", .8); break;
      case "block": env(.002, .3, .5); tone(1800, 1500, .3, "square", .15); tone(2400, 2300, .25, "sine", .4); break;
      case "fire": env(.05, .6, .5); nz(.6, 400, 1600, .7); break;
      case "boom": env(.005, 1.1, 1); nz(1.1, 600, 40, .7, "lowpass"); tone(90, 30, .9, "sine", 1); break;
      case "pick": env(.005, 1.2, .35); tone(1320, 1320, 1.2, "sine", .6); tone(1980, 1980, .8, "sine", .3); break;
      case "bell": env(.005, 2.6, .5); for (const f of [523, 659, 784, 1046]) tone(f, f, 2.6, "sine", .25); break;
      case "pulse": env(.02, 1.2, .7); for (const f of [220, 330, 440, 554]) tone(f, f * 1.01, 1.2, "sine", .3); nz(.8, 3000, 600, 1); break;
      case "ward": env(.05, 1.4, .45); for (const f of [392, 587, 784]) tone(f, f, 1.4, "triangle", .2); break;
      case "hurt": env(.005, .35, .7); tone(220, 90, .3, "sawtooth", .4); nz(.25, 800, 200, 1); break;
      case "growl": env(.05, .7, .5); tone(70, 55, .7, "sawtooth", .5); nz(.7, 300, 150, 3); break;
      case "shriek": env(.02, .5, .35); tone(900, 1500, .4, "sawtooth", .25); break;
      case "step": env(.002, .08, .12); nz(.08, 600, 300, 1); break;
      case "throw": env(.01, .25, .3); nz(.25, 600, 2400, 2); break;
      case "splash": env(.005, .6, .6); nz(.6, 3000, 500, .6); break;
      case "michael": env(.02, 2.4, .9); for (const f of [262, 392, 523, 659, 784]) tone(f, f, 2.4, "sine", .3); nz(1.4, 5000, 200, .5); break;
    }
  }
  // [AUDIO] music: streamed <audio> elements routed through WebAudio gains (iOS ignores el.volume), equal-power crossfades
  // (1.5 s into a fight, 3 s back out, 2 s otherwise). Intensity layering: while a combat cue plays, the exploration cue keeps
  // running underneath at a low "bed" level, so when the fight ends it swells back from where it was instead of restarting.
  // ALIAS keeps older cue names used by other modules working (church prologue "battle", legacy "boss"/"boss2"/"rosary").
  // [AUDIO r4] cue map (see game/audio/music/CREDITS.md): authentic chant only at its sacred moments (adoramus = altar prayer and
  // Anselm's blessing, requiem = Tomas's death); church / shrine / angel / dawn = luminous choir; every exploration zone has its own
  // driving gothic stage theme; fights and bosses = cinematic. URLs carry ?v= so GitHub Pages / browsers fetch the new files, and
  // browsers without Ogg Opus (older iOS Safari) get the AAC .m4a twin.
  const MUS = { els: {}, target: null, bed: null, vol: .85, duck: 1, started: 0, bus: null, V: "r4a",
    EXT: (() => { try { return new Audio().canPlayType('audio/ogg; codecs="opus"') ? ".ogg" : ".m4a"; } catch (e) { return ".ogg"; } })(),
    ALIAS: { battle: "legion", boss: "boss_malacoda", boss2: "boss_malacoda", rosary: "shrine", ave: "church", kyrie: "resolve", valley: "road", village: "orchard" },
    FIGHT: /^(combat|ambush|legion|boss_)/,
    cue(n) { n = n && (this.ALIAS[n] || n); if (this.target === n) return;
      const was = this.target; if (n && this.FIGHT.test(n) && was && !this.FIGHT.test(was)) this.bed = was; else if (!n || !this.FIGHT.test(n)) this.bed = null;
      this.rate = n && this.FIGHT.test(n) ? 1 / 1.5 : was && this.FIGHT.test(was) ? 1 / 3 : 1 / 2;
      this.target = n; if (!n) return; this.get(n); if (this.started) this.els[n].el.play().catch(() => {}); },
    get(n) { let o = this.els[n]; if (!o) { const el = new Audio("audio/music/" + n + this.EXT + "?v=" + this.V); el.loop = true; el.preload = "auto"; el.volume = 0; o = this.els[n] = { el, k: 0, g: null }; } this.wire(o); return o; },
    wire(o) { if (o.g || !AC) return; try { if (!this.bus) { this.bus = AC.createGain(); this.bus.connect(AC.destination); } const src = AC.createMediaElementSource(o.el); o.g = AC.createGain(); o.g.gain.value = 0; src.connect(o.g); o.g.connect(this.bus); o.el.volume = 1; } catch (e) { o.g = null; } },
    kick() { this.started = 1; for (const n of [this.target, this.bed]) { if (!n) continue; const o = this.get(n); o.el.play().catch(() => {}); } },
    update(dt) { const r = (this.rate || .5) * dt;
      for (const n in this.els) { const o = this.els[n], el = o.el; if (!o.g && AC) this.wire(o);
        const want = n === this.target ? 1 : n === this.bed ? .2 : 0; o.k = clamp(o.k + clamp(want - o.k, -r, r), 0, 1);
        if (want > 0 && el.paused && this.started) el.play().catch(() => {});
        const v = this.vol * this.duck * Math.sin(o.k * Math.PI / 2); if (o.g) o.g.gain.value = v; else el.volume = clamp(v, 0, 1);
        if (o.k < .003 && want === 0 && !el.paused) el.pause(); } } };

  // ---------------- asset loading ----------------
  const loader = new T.GLTFLoader();
  const load = (u) => new Promise((res, rej) => loader.load(u, res, undefined, rej));
  let A = {};
  function stripClip(c) { const k = c.clone(); k.tracks = k.tracks.filter((t) => /quaternion$/.test(t.name) && !/^root\./.test(t.name)); return k; }
  // average normals across vertices sharing a position (UV seams split them); once per shared geometry, at load
  function smoothNormals(geo) {
    if (!geo || geo.userData.smooth || !geo.attributes.normal) return; geo.userData.smooth = 1;
    const p = geo.attributes.position, n = geo.attributes.normal, map = new Map(), key = (i) => Math.round(p.getX(i) * 1e4) + "," + Math.round(p.getY(i) * 1e4) + "," + Math.round(p.getZ(i) * 1e4);
    const acc = []; for (let i = 0; i < p.count; i++) { const k = key(i); let a = map.get(k); if (!a) { a = [0, 0, 0]; map.set(k, a); } a[0] += n.getX(i); a[1] += n.getY(i); a[2] += n.getZ(i); acc[i] = a; }
    for (let i = 0; i < p.count; i++) { const a = acc[i], l = Math.hypot(a[0], a[1], a[2]) || 1; n.setXYZ(i, a[0] / l, a[1] / l, a[2] / l); } n.needsUpdate = true;
  }
  function toonify(obj, tint, outline = true, pbr) {
    const mats = [], skins = [];
    obj.traverse((o) => { if (!o.isMesh) return; const ms = Array.isArray(o.material) ? o.material : [o.material];
      const nm = ms.map((m) => { const t = V.pbrMat(m, { color: tint != null ? tint : 0xffffff, pbr }, V.kindOf(o.name, m.name)); mats.push(t); return t; }); o.material = nm.length === 1 ? nm[0] : nm;
      o.castShadow = true; o.frustumCulled = false; if (o.isSkinnedMesh) skins.push(o); }); // realistic PBR, no ink outlines
    return mats;
  }
  function mkHuman(key, h = 1.78, tint) {
    const inst = V.build(key), g = new T.Group(); g.add(inst.root);
    const k = h / inst.baseH; inst.root.scale.setScalar(k); inst.root.position.y = -inst.feet * k; inst.model.rotation.y = 0;
    const mats = [];
    inst.root.traverse((o) => { if (!o.isMesh) return; o.castShadow = !/_outline$/.test(o.name);
      if (!/_outline$/.test(o.name)) { for (const m of (Array.isArray(o.material) ? o.material : [o.material])) { if (tint) m.color.multiply(new T.Color(tint)); mats.push(m); } } });
    for (const n of ["Head"]) for (const hb of inst.bones[n] || []) hb.scale.setScalar(inst.spec.child ? 1.2 : 1);
    scene.add(g);
    return { g, inst, k, mats, anim: new Anim(inst.mixers, A.hclips), bone: (n) => inst.bones[n] && inst.bones[n][0] };
  }
  function mkBeast(src, h, clips, tint, yaw = 0, pbr) {
    const sc = T.SkeletonUtils.clone(src.scene), g = new T.Group(), holder = new T.Group(); holder.add(sc); g.add(holder);
    sc.updateMatrixWorld(true); const box = new T.Box3().setFromObject(sc, true); const k = h / ((box.max.y - box.min.y) || 1); holder.scale.setScalar(k); holder.position.y = -box.min.y * k; holder.rotation.y = yaw;
    let gsz = 0; sc.traverse((o) => { if (o.isMesh) { o.geometry.computeBoundingBox(); const b = o.geometry.boundingBox; gsz = Math.max(gsz, b.max.x - b.min.x, b.max.y - b.min.y, b.max.z - b.min.z); } });
    // triplanar detail runs in bind-space units: rescale so fur/char detail lands at a real-world size whatever the GLB's units
    const mats = toonify(sc, tint, false, Object.assign({ scK: gsz > 0 ? h * 1.6 / gsz : 1 }, pbr)); scene.add(g);
    sc.traverse((o) => { if (o.isMesh) smoothNormals(o.geometry); }); // low-poly GLBs ship faceted normals: weld them so fur/skin read as rounded flesh
    const bones = {}; sc.traverse((o) => { if (o.isBone) bones[o.name] = o; });
    return { g, k, mats, anim: new Anim([new T.AnimationMixer(sc)], clips), bone: (n) => bones[n], box, holder };
  }
  class Anim {
    constructor(mixers, clips) { this.m = mixers; this.clips = clips; this.cur = null; this.acts = new Map(); }
    act(mx, n) { const key = mx.getRoot().uuid + n; let a = this.acts.get(key); if (!a) { const c = this.clips[n]; if (!c) return null; a = mx.clipAction(c); this.acts.set(key, a); } return a; }
    has(n) { return !!this.clips[n]; }
    play(n, o = {}) {
      if (!this.clips[n]) n = (o.fb && this.clips[o.fb]) ? o.fb : (this.clips.Idle_Loop ? "Idle_Loop" : Object.keys(this.clips)[0]);
      // [anim] kneeling: the frozen frame .18 of Fixing_Kneeling is the "on one knee" hold; when the call blends in (fade >= .2,
      // i.e. a standing character kneels on screen) play the real descent 0 -> .18 instead of snapping, and hold there (update)
      if (n === "Fixing_Kneeling" && o.speed === 0 && o.at != null && o.at > .1 && o.at < .25) {
        if (this.cur === n && !o.restart) return; // already kneeling / going down: never freeze mid-descent
        if (o.fade != null && o.fade >= .2) { this.kneelTo = o.at; o = Object.assign({}, o, { speed: .95, at: .015, fade: Math.max(o.fade, .35) }); } else this.kneelTo = 0;
      } else if (n !== "Fixing_Kneeling") this.kneelTo = 0;
      // [anim] leaving the kneel or a death pose: rise with a longer blend so the body does not pop upright
      if ((this.cur === "Fixing_Kneeling" || this.cur === "Death01") && n !== this.cur && (o.fade == null || o.fade < .4)) o = Object.assign({}, o, { fade: .45 });
      if (this.cur === n && !o.restart) { if (o.speed != null) this.speed(o.speed); return; }
      for (const mx of this.m) { const a = this.act(mx, n); if (!a) continue; const p = this.cur && this.act(mx, this.cur);
        a.reset(); a.setLoop(o.once ? T.LoopOnce : T.LoopRepeat, Infinity); a.clampWhenFinished = !!o.once; a.timeScale = o.speed == null ? 1 : o.speed; a.setEffectiveWeight(1); a.play();
        if (o.at != null) a.time = o.at * a.getClip().duration;
        if (p && p !== a) a.crossFadeFrom(p, o.fade == null ? .12 : o.fade, false); }
      this.cur = n;
    }
    speed(s) { for (const mx of this.m) { const a = this.act(mx, this.cur); if (a) a.timeScale = s; } }
    dur() { const c = this.clips[this.cur]; return c ? c.duration : 1; }
    update(dt) { for (const mx of this.m) mx.update(dt);
      if (this.kneelTo && this.cur === "Fixing_Kneeling") { const d = this.dur(), stop = this.kneelTo * d; let done = 0;
        for (const mx of this.m) { const a = this.act(mx, this.cur); if (a && a.time >= stop) { a.time = stop; a.timeScale = 0; done = 1; } }
        if (done) { for (const mx of this.m) mx.update(0); this.kneelTo = 0; } } }
  }

  // ---------------- path helpers ----------------
  const BR = () => W3.BR, _p = [0, 0, 0];
  function wpos(o, out = {}) { const b = W3.BR[o.br]; W3.at(b, o.s, _p); const t = W3.tan(b, o.s), lat = o.lat || 0;
    out.x = _p[0] - t[1] * lat; out.z = _p[2] + t[0] * lat; out.gy = _p[1]; out.y = _p[1] + (o.y || 0); out.tx = t[0]; out.tz = t[1]; return out; }
  function dS(a, b) { if (a.br !== b.br) return null; let d = b.s - a.s; const B = W3.BR[a.br]; if (B.loop) { const L = B.len; d = ((d % L) + L * 1.5) % L - L / 2; } return d; }
  function wrapS(o) { const B = W3.BR[o.br]; if (B.loop) o.s = ((o.s % B.len) + B.len) % B.len; else o.s = clamp(o.s, 0, B.len); }
  function face(g, w, f, toward = .32, k = 1) { const dx = w.tx * f - w.tz * toward, dz = w.tz * f + w.tx * toward; const y = Math.atan2(dx, dz); let d = y - g.rotation.y; d = Math.atan2(Math.sin(d), Math.cos(d)); g.rotation.y += d * k; }

  // ---------------- state ----------------
  let E = null, foes = [], projs = [], hazards = [], pickups = [], shrines = [], npcs = [], time = 0, hitstop = 0, shake = 0, redFlash = 0, whiteFlash = 0, goldFlash = 0;
  let mode = "loading", ctrl = 0, checkpoint = null, came = {}, areaT = 0, areaName = "", toastS = "", toastT = 0, dlg = null, menuOpen = false, fin = 0;
  const RS = { has: 0, aves: 0, decades: 0, slots: 2, owned: [], eq: [], ward: 0, pater: 0 };
  const BEADS = {
    amber: { name: "Amber bead", desc: "Fervor rises half again as fast. Baltic amber, warm in the hand.", col: "#ffae3a" },
    coral: { name: "Coral bead", desc: "The Ward lasts twice as long. Coral was hung on children against the Evil One.", col: "#ff5f4f" },
    jet: { name: "Jet bead", desc: "Holy Pulse reaches farther and strikes harder. Whitby jet, the mourners' stone.", col: "#5a5a78" },
    bone: { name: "Bone bead", desc: "Memento mori: a slain foe may restore a heart.", col: "#efe3c2" },
    crystal: { name: "Rock-crystal bead", desc: "Beads and holy light are drawn to you from afar, and a faint light walks with you.", col: "#bfe6ff" },
  };
  const eq = (k) => RS.eq.includes(k);

  // ---------------- player ----------------
  function makePlayer() {
    const P = mkHuman("elias", 1.8);
    // sword (falchion) held in the right hand
    // a period falchion (c.1300, cf. the Conyers/Thorpe falchions): single edge, widening toward a clipped point, straight iron cross, wheel pommel
    const sw = new T.Group(); const steel = V.propMat("steel", 0xc9ccd2, { r: .26, m: .82 }), wood = V.propMat("leather", 0x5a3a24, { rep: [.6, 1.5] }), brass = V.propMat("steel", 0x8a8c90, { r: .45, m: .75 });
    const bs = new T.Shape(); bs.moveTo(-.022, .12); bs.lineTo(.02, .12); bs.lineTo(.034, .86); bs.quadraticCurveTo(.036, .97, .0, 1.03); bs.lineTo(-.014, .96); bs.quadraticCurveTo(-.026, .6, -.022, .12);
    const bg = new T.ExtrudeGeometry(bs, { depth: .002, bevelEnabled: true, bevelThickness: .0045, bevelSize: .006, bevelSegments: 1, curveSegments: 6 }); bg.translate(0, 0, -.001);
    { const uv = bg.attributes.uv, ps = bg.attributes.position; for (let i = 0; i < uv.count; i++) uv.setXY(i, ps.getX(i) * 4 + .5, ps.getY(i) * 1.2); } bg.computeVertexNormals();
    const blade = new T.Mesh(bg, steel); const guard = new T.Mesh(new T.BoxGeometry(.2, .022, .03), brass); guard.position.y = .1;
    const grip = new T.Mesh(new T.CylinderGeometry(.017, .02, .18, 8), wood); const pom = new T.Mesh(new T.CylinderGeometry(.034, .034, .02, 12), brass); pom.rotation.z = Math.PI / 2; pom.position.y = -.1;
    sw.add(blade, guard, grip, pom);
    // scabbard (leather over wood, iron chape) on a hip belt, hung from the left thigh so it swings with the walk
    const scab = new T.Group(); const sb = new T.Mesh(new T.BoxGeometry(.07, .78, .028), V.propMat("leather", 0x2e1e14, { rep: [.5, 2] })); sb.position.y = -.39;
    const chape = new T.Mesh(new T.BoxGeometry(.074, .07, .032), brass); chape.position.y = -.76; const locket = new T.Mesh(new T.BoxGeometry(.076, .05, .032), brass); locket.position.y = -.03;
    scab.add(sb, chape, locket); scab.traverse((o) => { if (o.isMesh) o.castShadow = false; }); const hip = P.bone("pelvis");
    if (hip) { hip.add(scab); hip.updateWorldMatrix(true, false); const ik = 1 / (hip.getWorldScale(new T.Vector3()).x || 1); scab.scale.setScalar(ik); scab.position.set(.17 * ik, .02 * ik, -.04 * ik); scab.rotation.set(0, 0, -.35); } sw.traverse((o) => { if (o.isMesh) o.castShadow = true; }); scene.add(sw);
    // trail ribbon
    const TN = 28, tg = new T.BufferGeometry(); tg.setAttribute("position", new T.BufferAttribute(new Float32Array(TN * 2 * 3), 3)); tg.setAttribute("color", new T.BufferAttribute(new Float32Array(TN * 2 * 3), 3));
    const ti = []; for (let i = 0; i < TN - 1; i++) { const a = i * 2; ti.push(a, a + 1, a + 2, a + 1, a + 3, a + 2); } tg.setIndex(ti);
    const trail = new T.Mesh(tg, new T.MeshBasicMaterial({ vertexColors: true, transparent: true, blending: T.AdditiveBlending, depthWrite: false, side: T.DoubleSide })); trail.frustumCulled = false; scene.add(trail);
    // ward dome
    const ward = new T.Mesh(new T.SphereGeometry(1.25, 32, 16), new T.ShaderMaterial({ transparent: true, depthWrite: false, blending: T.AdditiveBlending, uniforms: { t: { value: 0 }, a: { value: 0 } },
      vertexShader: "varying vec3 vN; varying vec3 vV; void main(){ vec4 mv=modelViewMatrix*vec4(position,1.); vN=normalize(normalMatrix*normal); vV=normalize(-mv.xyz); gl_Position=projectionMatrix*mv; }",
      fragmentShader: "uniform float t,a; varying vec3 vN; varying vec3 vV; void main(){ float f=pow(1.-abs(dot(vN,vV)),2.2); float bands=.6+.4*sin(vN.y*24.+t*4.); gl_FragColor=vec4(vec3(1.,.82,.42)*(f*1.4+.06)*bands*a,1.); }" }));
    ward.visible = false; scene.add(ward);
    const glow = new T.PointLight(0xffe0a0, 0, 7, 1.5); scene.add(glow);
    // ARMED PILGRIM kit: the carved pilgrim staff (bourdon) before Tomas gives him the sword; afterwards the scabbard
    // and a red cloth cross sewn on the right shoulder of his mantle (he has 'taken the cross'); the scallop badge always
    const staff = new T.Group(); { const sw0 = V.propMat("wood", 0x6a4a2c), irn = V.propMat("steel", 0x3a3634, { r: .6 });
      const sh = new T.Mesh(new T.CylinderGeometry(.019, .024, 1.78, 7), sw0); sh.position.y = .02; const kn = new T.Mesh(new T.SphereGeometry(.042, 8, 6), sw0); kn.position.y = .93;
      const k2 = new T.Mesh(new T.SphereGeometry(.03, 7, 5), sw0); k2.position.y = .74; const fe = new T.Mesh(new T.ConeGeometry(.026, .09, 7), irn); fe.rotation.x = Math.PI; fe.position.y = -.9; // held at mid-height: the ferrule meets the ground
      staff.add(sh, kn, k2, fe); staff.traverse((o) => { if (o.isMesh) o.castShadow = true; }); scene.add(staff); }
    const kit = (() => { P.g.updateMatrixWorld(true); const bw = (n) => { const b = P.bone(n); if (!b) return null; b.updateWorldMatrix(true, false); return b.getWorldPosition(new T.Vector3()); };
      const cl = bw("clavicle_l"), cr = bw("clavicle_r"), s3 = bw("spine_03"), ur = bw("upperarm_r"); const lS = cl && cr ? Math.sign(cl.x - cr.x) || 1 : 1;
      const red = new T.MeshStandardMaterial({ color: 0x9a1612, roughness: .95 }), shell = new T.MeshStandardMaterial({ color: 0xe8dcc4, roughness: .55 });
      const cross = new T.Group(); const c1 = new T.Mesh(new T.BoxGeometry(.012, .15, .045), red), c2 = new T.Mesh(new T.BoxGeometry(.012, .045, .12), red); c2.position.y = .025; cross.add(c1, c2);
      const badge = new T.Group(); const sg = new T.CylinderGeometry(.034, .02, .012, 9, 1, false, 0, Math.PI); const s0 = new T.Mesh(sg, shell); s0.rotation.set(Math.PI / 2, 0, Math.PI / 2); badge.add(s0);
      for (let i = -2; i <= 2; i++) { const r = new T.Mesh(new T.BoxGeometry(.004, .03, .004), shell); r.position.set(i * .011, .012, .007); r.rotation.z = i * .25; badge.add(r); }
      if (ur) { cross.position.set(ur.x - lS * .07, ur.y - .08, ur.z - .01); P.bone("upperarm_r") ? P.bone("upperarm_r").attach(cross) : scene.add(cross); } // sewn flat on the mantle over the right shoulder
      if (s3) { badge.scale.setScalar(1.25); badge.position.set(s3.x + lS * .09, s3.y + .07, s3.z + .17); P.bone("spine_03").attach(badge); }
      return { cross, badge }; })();
    return Object.assign(P, { sw, trail, trailPts: [], ward, glow, staff, scab, kit, hasSword: swordAtStart(),
      br: "road", s: 3, lat: 0, latT: 0, y: 0, vy: 0, onG: 1, f: 1, vs: 0, hp: 6, maxhp: 6, fervor: 0, flasks: 3, maxFl: 3, st: "free", t: 0, combo: 0, hitDone: 0, inv: 0, wardT: 0,
      pray: 0, cdP: 0, cdW: 0, cdT: 0, dead: 0, stepT: 0, kills: 0 });
  }
  // the sword is Tomas's gift in the prologue: a game that starts after the prologue (saved, ?noprologue, no church) always has it
  function swordAtStart() { const sv = window.SAVE; return (sv && (sv.flag("prologueDone") || sv.flag("sword"))) || /[?&]noprologue/.test(location.search) || !window.CHURCH ? 1 : 0; }
  function setSword(v) { if (!E) return; E.hasSword = v ? 1 : 0; if (v && window.SAVE && !SAVE.flag("sword")) SAVE.setFlag("sword"); kitVis(); }
  function kitVis() { const v = !!E.hasSword; E.scab.visible = v; E.kit.cross.visible = v; }
  const atkClips = () => A.hclips.Sword_Regular_A ? ["Sword_Regular_A", "Sword_Regular_B", "Sword_Regular_C"] : ["Sword_Attack", "Sword_Attack", "Sword_Attack"];
  function pickNext(o, b) {
    if (b.lock) return b.loop ? b.id : null;
    if (!b.next.length) return null; if (b.next.length === 1) return b.next[0];
    const alt = b.alt; if (alt && Math.sign(o.lat) === alt.side && Math.abs(o.lat) > .55) return alt.id;
    if (alt && o.forkMem && o.forkMem.br === b.id && Math.abs(o.lat) <= .55 && b.next.includes(o.forkMem.id)) return o.forkMem.id; // turned back at a fork: the way you came is the way you return
    return b.next.find((n) => n !== (alt && alt.id)) || b.next[0];
  }
  function pickPrev(o, b) { if (b.lock) return b.loop ? b.id : null; if (!b.prev.length) return null;
    const J = b.join; if (J && o === E && o.s < 16 && Math.abs(o.lat) > .55) return Math.sign(o.lat) === J.side ? J.alt : J.main; // [world] rejoin walked backward: ↓/↑ picks the way, nothing = the way you came
    if (came[b.id] && b.prev.includes(came[b.id])) return came[b.id]; return b.prev.find((p) => p !== b.id) || b.prev[0]; }
  function moveAlong(o, ds) {
    let b = W3.BR[o.br]; o.s += ds;
    for (let g = 0; g < 4; g++) {
      if (o.s > b.len) { const nx = pickNext(o, b); if (!nx) { o.s = b.len; break; } const w0 = wpos(o, {}); o.s -= b.len; if (nx !== b.id) came[nx] = b.id; o.br = nx; b = W3.BR[nx]; keepPlace(o, w0); if (o === E) enterBranch(b); }
      else if (o.s < 0) { const pv = pickPrev(o, b); if (!pv) { o.s = 0; break; } const w0 = wpos(o, {}); const from = o.br; o.br = pv; b = W3.BR[pv]; o.s += b.len; keepPlace(o, w0); if (o === E) { o.forkMem = b.alt ? { br: pv, id: from } : null; enterBranch(b); } }
      else break;
    }
  }
  // re-express the old world position on the new branch so a junction never pops the character
  function keepPlace(o, w0) { const w1 = wpos(Object.assign({}, o, { lat: 0 }), {}); const dx = w0.x - w1.x, dz = w0.z - w1.z;
    o.lat = -dx * w1.tz + dz * w1.tx; o.s += dx * w1.tx + dz * w1.tz; const B = W3.BR[o.br]; if (B.loop) wrapS(o); else o.s = clamp(o.s, 0, B.len); }
  function routePt(o, s, out) { // point along the player's projected route (camera smoothing)
    let b = W3.BR[o.br];
    if (s > b.len && !b.loop) { const nx = pickNext(o, b); if (nx) { s -= b.len; b = W3.BR[nx]; } }
    else if (s < 0 && !b.loop) { const pv = pickPrev(o, b); if (pv) { b = W3.BR[pv]; s += b.len; } }
    return W3.at(b, s, out);
  }
  function enterBranch(b) { if (b.name && b.name !== areaName) { areaName = b.name; areaT = 4.5; } }
  function nearFork(o) { const b = W3.BR[o.br]; if (!b.alt || b.lock) return 0; const d = b.len - o.s; return d < 16 && d > -1 ? Math.max(d, .001) : 0; } // never 0 at the junction itself (0 = "not near a fork")
  function nearJoin(o) { const b = W3.BR[o.br]; if (!b.join || b.lock) return 0; return o.s < 16 ? Math.max(o.s, .001) : 0; } // [world] the start of a branch where two ways rejoin

  function hurtPlayer(dmg = 1, fromS = null, noBlock = 0) {
    if (E.inv > 0 || E.st === "roll" || E.dead || mode !== "play") return;
    if (E.st === "guard" && !noBlock && fromS != null && Math.sign(fromS) === E.f) {
      const w = wpos(E); FX.spark(w.x + w.tx * E.f * .5, w.y + 1.3, w.z + w.tz * E.f * .5, 16, [1, .9, .6], 6); E.vs = -E.f * 3.5;
      if (E.parryT > 0) { sfx("block", 1.3); hitstop = .12; shake = .3; E.ripT = 1.1; gainFervor(8); floatText(E, "Parry!", "#ffe090", 1);
        for (const e of foes) if (e.alive && e.active && !e.heavy && Math.abs(dS(E, e) || 99) < 3) { e.stun = 1.4; e.kb = Math.sign(dS(E, e)) * 3; e.flashT = .2; } }
      else { sfx("block"); gainFervor(2); }
      return; }
    if (E.wardT > 0) { sfx("block"); const w = wpos(E); FX.spark(w.x, w.y + 1, w.z, 12, [1, .85, .45], 5); return; }
    E.hp -= dmg; E.inv = 1.3; redFlash = .6; shake = Math.max(shake, .5); hitstop = .06; sfx("hurt");
    if (fromS != null) { E.vs = -Math.sign(fromS) * 5; } E.vy = 4; E.onG = 0; E.st = "hurt"; E.t = 0; E.anim.play("Hit_Chest", { once: 1, restart: 1, fade: .05 });
    const w = wpos(E); FX.spark(w.x, w.y + 1.1, w.z, 10, [1, .3, .2], 4);
    if (E.hp <= 0) die();
  }
  // death: horizontal motion is killed (no sliding), he collapses where he stands, the screen fades to black,
  // and he wakes at the last checkpoint. Timed in game time (E.deadT) so V3DBG.run stays deterministic.
  function die() { E.dead = 1; E.st = "dead"; E.hp = 0; E.deadT = 0; E.vs *= .25; E.pray = 0; E.anim.play("Death01", { once: 1, restart: 1, fade: .12 }); MUS.cue("memory"); toast("Into Thy hands, O Lord…", 3); }
  function respawn() {
    const c = checkpoint; Object.assign(E, { br: c.br, s: c.s, lat: 0, y: 0, vy: 0, vs: 0, hp: E.maxhp, flasks: E.maxFl, dead: 0, st: "free", inv: 1.5, fervor: Math.max(E.fervor, 30) });
    E.anim.play("Idle_Loop", { restart: 1 }); fadeIn = 1; came = {}; enterBranch(W3.BR[c.br]); toast(`You wake at ${c.name || "the wayside cross"}.`, 2.4);
    for (const e of foes) if (e.alive && !e.boss) { e.hp = e.max; e.s = e.spawnS; e.st = "idle"; e.stun = 0; e.vs = 0; e.y = e.fly ? 2.4 : 0; }
    if (boss && boss.alive) { resetBoss(); }
    if (window.BOSSES && BOSSES.reset) BOSSES.reset(); // [bosses.js hook]
    if (amb.on && !amb.done) resetAmbush();
    for (const p of projs) p.dead = 1; for (const h of hazards) h.life = 0;
    snapCam = 1;
  }
  let fadeIn = 0, snapCam = 1;

  function gainFervor(v) { E.fervor = clamp(E.fervor + v * (eq("amber") ? 1.5 : 1), 0, 100); }
  function updatePlayer(dt, I) {
    const P = E; P.t += dt; P.inv = Math.max(0, P.inv - dt); P.cdP -= dt; P.cdW -= dt; P.cdT -= dt; P.wardT = Math.max(0, P.wardT - dt);
    if (!P.hasSword && window.CHURCH && CHURCH.flags && CHURCH.flags.sword) setSword(1); // Tomas's "Take it" (church.js) hands him the sword
    if (P.kitV !== P.hasSword) { P.kitV = P.hasSword; kitVis(); }
    const b = W3.BR[P.br]; const canAct = mode === "play" && ctrl && !P.dead && !dlg && !menuOpen;
    if (!canAct) { I = {}; }
    // lateral choice at forks: walking toward a way is enough (↓ = the side way, ↑ = the main way, nothing = keep the way you are on)
    const nf = nearFork(P); if (!nf || I.u || I.d) P.forkMem = nf && P.forkMem && P.forkMem.br === P.br && !(I.u || I.d) ? P.forkMem : null;
    const fm = P.forkMem && b.alt ? (P.forkMem.id === b.alt.id ? b.alt.side * 1.35 : 0) : null;
    const nj = !nf && nearJoin(P); // [world] rejoins: the same choice walking back (↓ = the camera-side way, ↑ = the far way, nothing = the way you came)
    P.latT = nf ? (I.d ? 1.35 : I.u ? -1.35 : fm != null ? fm : (Math.abs(P.lat) > .55 ? Math.sign(P.lat) * 1.35 : 0)) : nj ? (I.d ? 1.35 : I.u ? -1.35 : (Math.abs(P.lat) > .55 ? Math.sign(P.lat) * 1.35 : 0)) : 0; // +lat = toward the camera (↓ on screen)
    P.lat = lerp(P.lat, P.latT, 1 - Math.exp(-dt * (nf || nj ? 3.2 : 1.4)));
    if (P.st === "free") {
      const dir = (I.r ? 1 : 0) - (I.l ? 1 : 0);
      if (dir) P.f = dir;
      const sp = 4.6 * (eq("crystal") ? 1 : 1);
      P.vs = lerp(P.vs, dir * sp, 1 - Math.exp(-dt * (P.onG ? 14 : 5)));
      if (I.jmpP && P.onG) { P.vy = 7.8; P.onG = 0; P.anim.play("Jump_Start", { once: 1, restart: 1, fade: .06, speed: 1.4 }); sfx("step"); }
      if (I.atkP) { startAttack(0, I); }
      else if (I.blk && P.onG) { P.st = "guard"; P.t = 0; P.parryT = .22; P.anim.play(A.hclips.Sword_Block ? "Sword_Block" : "Sword_Idle", { fade: .06, speed: 0, at: .45 }); }
      else if (I.dgeP && P.onG) startDodge(P, dir);
      else if (I.thrP) tryThrow(P);
      else if (I.pulseP && !RS.has) toast("No Holy Pulse yet: the rosary grants it", 1.4);
      else if (I.pulseP && RS.has) { if (P.fervor >= 25 && P.cdP <= 0) { P.fervor -= 25; P.cdP = 1.2; P.st = "cast"; P.t = 0; P.castK = "pulse"; P.anim.play("Spell_Simple_Shoot", { once: 1, restart: 1, speed: 1.3 }); } else toast(P.cdP > 0 ? "" : "Holy Pulse needs 25 fervor", 1); }
      else if (I.wardP) { if (!RS.ward) toast("A Pater bead is needed to raise the Ward", 1.6); else if (P.fervor >= 20 && P.cdW <= 0) { P.fervor -= 20; P.cdW = 1; P.wardT = eq("coral") ? 6 : 3; sfx("ward"); P.anim.play("Spell_Simple_Enter", { once: 1, restart: 1 }); } else toast("Ward needs 20 fervor", 1); }
      else if (I.micP) { if (P.fervor >= 100) michael(); else toast("St Michael answers at full fervor", 1.2); }
      else if (I.pry && P.onG && Math.abs(P.vs) < .5) { P.pray += dt; if (P.pray > .25 && P.anim.cur !== "Fixing_Kneeling") P.anim.play("Fixing_Kneeling", { speed: 0, at: .18, fade: .25 });
        if (P.pray > 1.1 && window.MERCY && MERCY.busy && MERCY.busy()) P.pray = .3; // praying over a yielding man is mercy (mercy.js), not a heal
        if (P.pray > 1.1) { P.pray = 0; if (P.fervor >= 30 && P.hp < P.maxhp) { P.fervor -= 30; P.hp = Math.min(P.maxhp, P.hp + 2); sfx("bell"); const w = wpos(P); FX.holy(w.x, w.y + 1, w.z, 30, 2); goldFlash = .5; toast("“Lord, have mercy.” +2 hearts", 1.6); } else if (P.hp >= P.maxhp) toast("Your heart is whole", 1); else toast("Prayer needs 30 fervor", 1.2); } }
      if (!I.pry) P.pray = 0;
    } else if (P.st === "atk") {
      const M = P.M, p = P.t / M.dur;
      { const ph = M.plunge ? 3 : p < M.w ? 0 : p < M.e ? 1 : 2; if (ph !== P.atkPh) { P.atkPh = ph; stanceFor(P, M, ph); } } // [combat r4] whole body: chamber -> lunge -> recover
      if (M.plunge) { P.vy = Math.min(P.vy, -14); if (P.onG) { P.st = "free"; const w = wpos(P); FX.dust(w.x, w.gy, w.z, 10, 2.5); shake = .3; sfx("step", 2); } }
      else { let lungeOn = p > M.w * .7 && p < M.e; if (lungeOn) for (const e of foes) { if (!e.alive || !e.active || e.br !== P.br) continue; const d = dS(P, e) * P.f; if (d > -.2 && d < e.rad + .7) { lungeOn = false; P.vs = 0; break; } } P.vs = lerp(P.vs, P.onG ? P.f * (lungeOn ? M.lunge : 0) : P.vs, 1 - Math.exp(-dt * (lungeOn ? 18 : 10))); }
      swordHits(P, dt);
      if (I.atkP && p > .12) { P.queued = 1; P.qI = { l: I.l, r: I.r, u: I.u, d: I.d, sw: I.sw, swF: I.swF }; } // [combat r4] mash-friendly: presses from 12% of the swing on are kept (the input buffer covers the rest)
      const chainable = ["cut", "back"].includes(P.mv) && P.combo < 2;
      if (!M.plunge && p > M.e + .02 && P.queued) { const dirMv = pickMove(P.qI || {}, P); if (dirMv && dirMv !== "plunge") { P.combo = 0; startAttack(0, P.qI); } else if (chainable) { P.combo++; startAttack(1, P.qI || {}); } else if (p >= 1) { P.combo = 0; startAttack(0, {}); } }
      else if (!M.plunge && p >= 1) { P.st = "free"; P.combo = 0; }
      // [combat r4] cancels once the blade has passed (recovery is never a trap): roll / backdash, jump, guard, holy water
      if (P.st === "atk" && !M.plunge && p > M.e) {
        if (I.dgeP && P.onG) startDodge(P, (I.r ? 1 : 0) - (I.l ? 1 : 0));
        else if (I.jmpP && P.onG) { P.st = "free"; P.combo = 0; P.vy = 7.8; P.onG = 0; P.anim.play("Jump_Start", { once: 1, restart: 1, fade: .06, speed: 1.4 }); sfx("step"); }
        else if (I.thrP) { P.st = "free"; P.combo = 0; tryThrow(P); }
        else if (I.blk && P.onG && p > M.e + .08) { P.st = "guard"; P.t = 0; P.combo = 0; P.parryT = .22; P.anim.play(A.hclips.Sword_Block ? "Sword_Block" : "Sword_Idle", { fade: .06, speed: 0, at: .45 }); } }
      if (P.st === "atk" && (M.plunge ? P.t > 3 : P.t > M.dur + .3)) { P.st = "free"; P.combo = 0; } // watchdog: never stuck in a swing
    } else if (P.st === "guard") { P.vs *= Math.exp(-dt * 12); P.parryT -= dt; const dir = (I.r ? 1 : 0) - (I.l ? 1 : 0); if (dir) P.f = dir;
      if (!I.blk) { P.st = "free"; } else if (I.atkP) { startAttack(0, I); } else if (I.dgeP) startDodge(P, dir); else if (I.thrP) { P.st = "free"; tryThrow(P); }
    } else if (P.st === "roll") { const bd = P.dodgeK === "back", T0 = bd ? .2 : .38, T1 = bd ? .34 : .5; P.vs = P.dodgeV * (P.t < T0 ? 1 : bd ? .25 : .35);
      if (I.atkP) P.rollQ = 1; // pressed mid-tumble: kept, the slash comes out once he is back on his feet
      const cOK = bd ? P.t > T0 * .6 : P.t > T0 * .95;
      if (P.rollQ && cOK) { P.rollQ = 0; P.st = "free"; startAttack(0, I); if (!bd) P.vs = P.dodgeV * .6; } // strike straight out of the roll (Castlevania backdash -> slash)
      else if (I.jmpP && cOK && P.onG) { P.st = "free"; P.rollQ = 0; P.vy = 7.8; P.onG = 0; P.anim.play("Jump_Start", { once: 1, restart: 1, fade: .06, speed: 1.4 }); }
      else if (P.t > T1) { P.st = "free"; P.rollQ = 0; } }
    else if (P.st === "hurt") { P.vs *= Math.exp(-dt * 4); if (P.t > .45 && P.onG) P.st = "free"; if (P.t > 1.5) P.st = "free"; }
    else if (P.st === "cast") { P.vs *= Math.exp(-dt * (P.onG ? 10 : 1));
      if (P.castK && P.t > (P.castK === "thr" ? .1 : .18)) { const k = P.castK; P.castK = null; if (k === "thr") throwFlask(); if (k === "pulse") pulse(); }
      if (P.t > (P.castE || .55)) { P.st = "free"; P.castE = 0; } }
    else if (P.st === "michael") { P.vs = 0; if (P.t > 1.6) P.st = "free"; }
    else if (P.st === "dead") { P.vs *= Math.exp(-dt * (P.onG ? 14 : 3)); if (Math.abs(P.vs) < .05) P.vs = 0; P.deadT = (P.deadT || 0) + dt; if (P.deadT > 3.6) respawn(); }
    // gravity / movement
    if (!P.onG || P.vy > 0) { P.vy -= 24 * dt; P.y += P.vy * dt; if (P.y <= 0) { P.y = 0; if (!P.onG) { P.onG = 1; sfx("step", 1.6); const w = wpos(P); FX.dust(w.x, w.gy, w.z, 5, 1.5); } P.vy = 0; } }
    const lock = arenaLock();
    let ns = P.s + P.vs * dt; if (lock && P.br === lock.br) { if (ns < lock.a) { ns = lock.a; P.vs = 0; } if (ns > lock.b) { ns = lock.b; P.vs = 0; } }
    moveAlong(P, ns - P.s);
    // animation (locomotion)
    if (P.st === "free" && P.anim.cur !== "Fixing_Kneeling" || (P.st === "free" && !I.pry)) {
      // [anim] landing: a short Jump_Land on touchdown after a real fall (feet absorb, no pop from Jump_Loop to Idle)
      if (P.onG && !P._wasG && P._fallV < -4.5) { P.anim.play("Jump_Land", { once: 1, restart: 1, fade: .05, speed: 1.7 }); P.landT = .22; }
      P._wasG = P.onG; P._fallV = P.onG ? 0 : Math.min(P._fallV || 0, P.vy); if (P.landT > 0) P.landT -= dt;
      const avs = Math.abs(P.vs);
      if (!P.onG) { if (P.anim.cur !== "Jump_Start" || P.vy < 0) P.anim.play("Jump_Loop", { fade: .2 }); }
      else if (P.landT > 0 && avs < 2.5) { /* let the landing play */ }
      // [anim] walk below ~2.2 m/s, jog above; playback rate follows the real ground speed so the feet do not slide
      else if (avs > .6 && avs < 2.2) { P.anim.play("Walk_Loop", { fade: .22 }); P.anim.speed(clamp(avs / 1.45, .6, 1.5)); P.stepT -= dt * avs; if (P.stepT < 0) { P.stepT = 1.3; sfx("step", .5); } }
      else if (avs >= 2.2) { P.anim.play("Jog_Fwd_Loop", { fade: P.anim.cur === "Walk_Loop" ? .3 : .15 }); P.anim.speed(clamp(avs / 4.2, .7, 1.3)); P.stepT -= dt * avs; if (P.stepT < 0) { P.stepT = 1.6; sfx("step", .7); } }
      else P.anim.play(enemyNear(9) ? (A.hclips.Idle_Shield_Loop ? "Sword_Idle" : "Sword_Idle") : "Idle_Loop", { fade: .25 });
    }
    // pose & transform
    const w = wpos(P); P.g.position.set(w.x, w.y, w.z); face(P.g, w, P.f, .3, P.st === "roll" ? 1 : 1 - Math.exp(-dt * 14));
    P.g.visible = !(P.inv > 0 && !P.dead && Math.floor(P.t * 20) % 2 && P.st !== "hurt");
    rigRestore(P); P.anim.update(dt); // [combat r4] undo last frame's lean/IK first: a paused or held clip does not rewrite the bones, so the twist used to pile up (the upper-body spin)
    if (P.anim.cur === "Fixing_Kneeling" && !(window.CHURCH && CHURCH.holdHand)) V.prayHands(P.inst, P.k); // [anim] the hand-hold poses him itself
    P.ripT = Math.max(0, (P.ripT || 0) - dt);
    const pose = swordPose(P); bodyLean(P, pose, w, dt); if (pose && pose.k > .01) armIK(P, pose, w); P.lastPose = pose;
    // sword follows the hand
    const hb = P.bone("hand_r"); if (hb) { hb.updateWorldMatrix(true, false); hb.getWorldPosition(P.sw.position); hb.getWorldQuaternion(P.sw.quaternion); P.sw.quaternion.multiply(SWQ); P.sw.translateY(.02); }
    P.sw.visible = P.hasSword && P.g.visible && P.anim.cur !== "Fixing_Kneeling";
    // the pilgrim staff rides upright in the right hand (planted as he walks), only until he has the sword
    P.staff.visible = !P.hasSword && P.g.visible && P.anim.cur !== "Fixing_Kneeling"; if (P.staff.visible && hb) { P.staff.position.copy(hb.getWorldPosition(_tTip)); P.staff.position.y += .02; P.staff.rotation.set(P.st === "atk" ? 1.1 : .1, P.g.rotation.y, 0, "YXZ"); }
    // trail: sampled from the analytic arc itself (sub-frame), so the swoosh is a smooth crescent instead of a jagged strip
    const TP = P.trailPool || (P.trailPool = Array.from({ length: 29 }, () => [new T.Vector3(), new T.Vector3()]));
    const tip = _tTip.set(0, 1.0, 0).applyQuaternion(P.sw.quaternion).add(P.sw.position), base = _tBase.set(0, .25, 0).applyQuaternion(P.sw.quaternion).add(P.sw.position);
    const TNn = 28, on = P.hasSword && P.st === "atk" && (P.M.plunge || (P.t / P.M.dur > P.M.w * .9 && P.t / P.M.dur < P.M.e + .12)); P.trailA = lerp(P.trailA || 0, on ? 1 : 0, on ? .6 : .2);
    const pa = P.trail.geometry.attributes.position, ca = P.trail.geometry.attributes.color;
    if (P.st === "atk" && !P.M.plunge) {
      const fx = w.tx * P.f, fz = w.tz * P.f, t0 = P.t, tMin = P.M.w * P.M.dur * .85, cur = bladeSeg(swordPose(P));
      const ox = tip.x - (w.x + fx * cur[2]), oy = tip.y - (w.y + cur[3]), oz = tip.z - (w.z + fz * cur[2]);
      const obx = base.x - (w.x + fx * cur[0]), oby = base.y - (w.y + cur[1]), obz = base.z - (w.z + fz * cur[0]);
      P.trailPts.length = 0;
      for (let i = 0; i < TNn; i++) { P.t = Math.max(tMin, t0 - i * .0075); const sp = swordPose(P), g = bladeSeg(sp); const ib = .6; // inner edge sits part-way up the blade
        const bx = lerp(g[0], g[2], ib), by = lerp(g[1], g[3], ib);
        const pr = TP[i]; pr[0].set(w.x + fx * bx + obx, w.y + by + oby, w.z + fz * bx + obz); pr[1].set(w.x + fx * g[2] + ox, w.y + g[3] + oy, w.z + fz * g[2] + oz); P.trailPts.push(pr); }
      P.t = t0;
    } else { // recycle the oldest pair: trailPts always holds TP[0..len-1] in some order, so TP[len] is free
      const pr = P.trailPts.length >= TNn ? P.trailPts.pop() : TP[P.trailPts.length];
      pr[0].copy(base); pr[1].copy(tip); P.trailPts.unshift(pr); if (P.trailPts.length > TNn) P.trailPts.pop(); }
    for (let i = 0; i < TNn; i++) { const q = P.trailPts[Math.min(i, P.trailPts.length - 1)]; pa.setXYZ(i * 2, q[0].x, q[0].y, q[0].z); pa.setXYZ(i * 2 + 1, q[1].x, q[1].y, q[1].z);
      const u = i / (TNn - 1), a = Math.pow(1 - u, 1.6) * P.trailA; ca.setXYZ(i * 2, a * .05, a * .04, a * .03); const hot = u < .15 ? 1 : .7; ca.setXYZ(i * 2 + 1, a * .8 * hot, a * (.7 - u * .25) * hot, a * (.48 - u * .3) * hot); }
    pa.needsUpdate = ca.needsUpdate = true;
    // ward dome
    P.ward.visible = P.wardT > 0; if (P.ward.visible) { P.ward.position.set(w.x, w.y + .95, w.z); P.ward.material.uniforms.t.value = time; P.ward.material.uniforms.a.value = Math.min(1, P.wardT * 2) * (.8 + .2 * Math.sin(time * 20));
      if (rnd() < dt * 30) { const a = rnd() * 6.28; FX.holy(w.x + Math.cos(a) * 1.2, w.y + .3 + rnd() * 1.5, w.z + Math.sin(a) * 1.2, 1, .6); } }
    P.glow.position.set(w.x, w.y + 1.6, w.z); P.glow.intensity = (eq("crystal") ? 2.2 : 0) + (P.wardT > 0 ? 4 : 0);
  }
  const SWQ = new T.Quaternion().setFromEuler(new T.Euler(0, 0, 0)), _tTip = new T.Vector3(), _tBase = new T.Vector3();
  // ---------------- swordsmanship ----------------
  // Every cut is a real arc of the blade in the vertical plane of the path: a = angle of the arm/blade from "forward" (deg, + = up),
  // r = hand distance from the shoulder. The right arm is posed by IK to follow the arc, and hits are tested along the swept blade,
  // so what you see is exactly what connects.
  const MOVES = {
    cut:    { name: "Fendente", a0: 115, a1: -12, r0: .42, r1: .56, dur: .40, w: .26, e: .58, dmg: 1, kb: 3.4, lunge: 2.2 },          // forward swing (overhead to level)
    back:   { name: "Riverso", a0: -55, a1: 92, r0: .48, r1: .5, dur: .36, w: .22, e: .55, dmg: 1, kb: 2.6, lunge: 1.4 },           // rising back-cut (combo 2)
    heavy:  { name: "Colpo", a0: 150, a1: -48, r0: .45, r1: .58, dur: .54, w: .36, e: .66, dmg: 2, kb: 6.5, lunge: 3.2, heavy: 1 }, // overhead finisher (combo 3)
    thrust: { name: "Stoccata", a0: -4, a1: -4, r0: .08, r1: .66, dur: .42, w: .30, e: .50, dmg: 2, kb: 5.5, lunge: 7.5, thrust: 1 },// lunge & stab
    diag:   { name: "Montante", a0: -40, a1: 62, r0: .5, r1: .56, dur: .38, w: .22, e: .55, dmg: 1, kb: 3, lunge: 1.8, lift: 3 },    // rising diagonal
    up:     { name: "Sotto in su", a0: -70, a1: 118, r0: .45, r1: .5, dur: .42, w: .24, e: .60, dmg: 1, kb: 1, lunge: .6, lift: 5.5 }, // upward cut
    low:    { name: "Tondo basso", a0: 40, a1: -72, r0: .5, r1: .58, dur: .38, w: .22, e: .55, dmg: 1, kb: 3, lunge: 1.5 },          // descending low cut
    plunge: { name: "Plunge", a0: -90, a1: -90, r0: .3, r1: .34, dur: 9, w: .01, e: 9, dmg: 2, kb: 2, lunge: 0, plunge: 1 },
    shove:  { name: "Shove", a0: 8, a1: 0, r0: .12, r1: .5, dur: .42, w: .3, e: .55, dmg: 0, kb: 6, lunge: 1.2, thrust: 1, shove: 1 }, // staff push before he has the sword: moves a foe, hurts no one
  };
  const BLADE0 = .18, BLADE1 = 1.02; // blade along the hand's +Y (matches the sword mesh)
  let SH = 1.36; // shoulder height above the feet, measured from the rig at load
  function pickMove(I, P) {
    if (I.sw) { if (I.swF) P.f = I.swF; if (I.sw === "down") return P.onG ? "low" : "plunge"; return I.sw; }
    const fwd = P.f > 0 ? I.r : I.l, up = I.u, dn = I.d;
    if (!P.onG && dn) return "plunge";
    if (up && fwd) return "diag";
    if (up) return "up";
    if (dn) return "low";
    if (fwd && Math.abs(P.vs) > 1.2) return "thrust";
    return null; // neutral -> combo
  }
  function startAttack(chain, I = {}) {
    const P = E; let mv = chain ? null : pickMove(I, P);
    { const want = (I.r ? 1 : 0) - (I.l ? 1 : 0); if (want && !I.sw) P.f = want; } // [combat r4] turn between swings (held direction faces the next cut, as in Castlevania)
    if (!P.hasSword) mv = !P.onG ? null : "shove"; if (!P.hasSword && !mv) return; // no sword yet: only a staff shove on the ground
    if (!mv) { if (!chain) P.combo = 0; mv = ["cut", "back", "heavy"][P.combo]; }
    else P.combo = 0;
    const M = MOVES[mv]; const lp = P.lastPose; P.from = lp && lp.k > .05 ? { a: lp.a, r: lp.r } : null; P.fromK = lp ? lp.k : 0; P.st = "atk"; P.t = 0; P.queued = 0; P.mv = mv; P.M = M; P.hitSet = new Set(); P.atkDur = M.dur; P.prevA = null;
    P.execOK = !chain && !!(M.heavy || M.thrust || M.plunge) && !M.shove; // only a fresh heavy / thrust / plunge can execute a yielding man (mercy.js)
    P.atkPh = -1; // stanceFor() picks the body pose on the first update
    if (M.plunge) { P.vy = Math.min(P.vy, -4); }
    sfx("swing", M.heavy || M.thrust ? 1.2 : 1);
  }
  // [combat r4] full-body stances, held frames of the authored UAL sword clips (their swings spin the hips 120-160°, unusable in a side view,
  // but these frames keep the chest on the path plane): crossfading between them over each phase moves feet, hips and torso with the arm.
  //   chamber: weight back on the guard stance · strike: deep forward lunge (hips drop) · recover: settle back to guard over the recovery
  const STANCE = { guard: ["Sword_Idle", .1], lunge: ["Sword_Dash", .7], deep: ["Sword_Regular_B", .72], low: ["Sword_Block", .3] };
  function stanceFor(P, M, ph) {
    if (!P.onG || ph === 3) { if (P.anim.cur !== "Jump_Loop") P.anim.play("Jump_Loop", { fade: .1 }); return; } // air: legs stay tucked, the arm does the cut
    const ok = (s) => A.hclips[STANCE[s][0]], dur = M.dur;
    const s = ph === 0 ? (M.up ? "low" : "guard") : ph === 1 ? (M.heavy || M.thrust ? "deep" : M.lunge > .9 ? "lunge" : "guard") : "guard";
    const k = ok(s) ? s : "guard"; const fade = ph === 0 ? Math.max(.05, M.w * dur * .8) : ph === 1 ? Math.max(.05, (M.e - M.w) * dur * .55) : Math.max(.08, (1 - M.e) * dur);
    if (P.anim.cur === STANCE[k][0]) return; // already holding it (combo chains): never restart a held pose
    P.anim.play(STANCE[k][0], { speed: 0, at: STANCE[k][1], fade });
  }
  const ease = (x) => x < 0 ? 0 : x > 1 ? 1 : x * x * (3 - 2 * x);
  // whip curve for the cut itself: zero speed at both ends, peak speed a third of the way in, long controlled deceleration
  const whip = (x) => x <= 0 ? 0 : x >= 1 ? 1 : 1 - Math.pow(1 - x, 3) * (1 + 3 * x);
  // the pose of the sword arm for state P at time t: returns {a, r, b (blade angle), k (IK weight)}
  function swordPose(P) {
    if (P.st === "atk") { const M = P.M, p = P.t / M.dur; if (M.plunge) return { a: -90, r: .32, b: -90, k: 1 };
      const rest = P.from || { a: 70, r: .3 }, k0 = P.fromK || 0;
      if (p < M.w) { const q = ease(p / M.w); const wa = M.thrust ? -4 : M.a0 + (M.a0 > 60 ? 15 : M.a0 < -20 ? -10 : 0); // chamber slightly past the start of the cut
        const ar = lerp(rest.a, wa, q); return { a: ar, r: lerp(rest.r, M.thrust ? M.r0 : M.r0 * .9, q), b: M.thrust ? 0 : ar + (M.a0 > 60 ? 25 : -15) * q, k: k0 > .05 ? lerp(k0, 1, q) : Math.min(1, p / M.w * 2) }; }
      if (p < M.e) { const x = (p - M.w) / (M.e - M.w), q = M.thrust ? 1 - Math.pow(1 - x, 4) : whip(x); const ar = lerp(M.a0, M.a1, q); const lag = M.thrust ? 0 : Math.sin(x * Math.PI) * 14 * Math.sign(M.a0 - M.a1);
        return { a: ar, r: lerp(M.r0, M.r1, q), b: M.thrust ? 0 : ar + lag, k: 1 }; } // the blade trails the hand mid-cut
      const q = (p - M.e) / (1 - M.e), over = M.thrust ? 0 : Math.sin(Math.min(1, q * 1.6) * Math.PI) * 9 * Math.sign(M.a1 - M.a0); // follow-through, then settle
      return { a: M.a1 + over, r: M.r1 - (M.thrust ? q * .2 : 0), b: M.thrust ? 0 : M.a1 + over * 1.6, k: 1 - ease(q * 1.1) }; }
    if (P.st === "guard") { const k = Math.min(1, P.t * 10); return { a: 35, r: .38, b: 82, k }; }
    return null;
  }
  // the whole body takes part in a cut: the chest coils away in the wind-up, then uncoils and leans into the blow
  const LEAN = { cut: .26, back: .1, heavy: .4, thrust: .42, diag: .08, up: -.24, low: .48, plunge: .2 };
  const _bq = new T.Quaternion(), _bq2 = new T.Quaternion(), _up = new T.Vector3(0, 1, 0), _lat = new T.Vector3();
  function bodyLean(P, pose, w, dt) {
    let lean = 0, twist = 0;
    if (P.st === "atk") { const M = P.M, p = P.t / M.dur, L = LEAN[P.mv] || .2;
      if (M.plunge) lean = .2;
      else if (p < M.w) { const q = ease(p / M.w); lean = -.1 * q; twist = -.5 * q; }
      else if (p < M.e) { const x = (p - M.w) / (M.e - M.w), q = whip(x); lean = lerp(-.1, L, q); twist = lerp(-.5, .45, q); }
      else { const q = ease((p - M.e) / (1 - M.e)); lean = L * (1 - q * .8); twist = .45 * (1 - q); } }
    else if (P.st === "guard") { lean = .08; twist = .25; }
    if (P.st === "atk" && P.onG && !P.M.plunge) { lean *= .4; twist *= .55; } // [combat r4] the stance clips already bend hips and chest: only a light accent on top
    const k = 1 - Math.exp(-dt * 26); P.bLean = lerp(P.bLean || 0, lean, k); P.bTwist = lerp(P.bTwist || 0, twist, k);
    if (Math.abs(P.bLean) < .002 && Math.abs(P.bTwist) < .002) return;
    const B = P.inst.bones, fx = w.tx * P.f, fz = w.tz * P.f; _lat.set(-fz, 0, fx).normalize(); P.inst.root.updateMatrixWorld(true);
    for (const [n, sh] of LEANB) { const arr = B[n]; if (!arr) continue; const bn = arr[0]; rigSave(P, n);
      _bq.setFromAxisAngle(_lat, -P.bLean * sh * (n === "neck_01" ? .6 : 1)); _bq2.setFromAxisAngle(_up, P.bTwist * sh); _bq.multiply(_bq2);
      const wq = bn.getWorldQuaternion(_bq3); setWorldQuat(bn, _bq.multiply(wq)); for (let i = 1; i < arr.length; i++) { arr[i].quaternion.copy(bn.quaternion); arr[i].updateMatrixWorld(true); } }
  }
  const LEANB = [["spine_01", .3], ["spine_02", .35], ["spine_03", .35], ["neck_01", -.45]], _bq3 = new T.Quaternion();
  // [combat r4] every bone the lean / arm IK touches is saved (as the mixer left it) and put back before the next mixer update.
  // three.js only rewrites a bone when its animated value CHANGES; with a held pose (guard, paused clip) the relative twist was re-applied on top of itself every frame.
  function rigSave(P, n) { const s = P.rigS || (P.rigS = {}), m = P.rigM || (P.rigM = []); if (m.indexOf(n) >= 0) return; (s[n] || (s[n] = new T.Quaternion())).copy(P.inst.bones[n][0].quaternion); m.push(n); }
  function rigRestore(P) { const m = P.rigM; if (!m || !m.length) return; const B = P.inst.bones; for (let i = 0; i < m.length; i++) { const arr = B[m[i]], q = P.rigS[m[i]]; for (let j = 0; j < arr.length; j++) arr[j].quaternion.copy(q); } m.length = 0; }
  // blade segment in path-local 2D (x forward, y up from the feet)
  function bladeSeg(pose) { const ca = Math.cos(pose.a * Math.PI / 180), sa = Math.sin(pose.a * Math.PI / 180), cb = Math.cos(pose.b * Math.PI / 180), sb = Math.sin(pose.b * Math.PI / 180);
    const hx = .08 + ca * pose.r, hy = SH + sa * pose.r; _bs[0] = hx + cb * BLADE0; _bs[1] = hy + sb * BLADE0; _bs[2] = hx + cb * BLADE1; _bs[3] = hy + sb * BLADE1; return _bs; }
  function segBox(x0, y0, x1, y1, bx0, by0, bx1, by1) { // segment vs axis-aligned box (Liang-Barsky)
    let t0 = 0, t1 = 1; const dx = x1 - x0, dy = y1 - y0;
    for (const [p, q] of [[-dx, x0 - bx0], [dx, bx1 - x0], [-dy, y0 - by0], [dy, by1 - y0]]) { if (p === 0) { if (q < 0) return false; } else { const r = q / p; if (p < 0) { if (r > t1) return false; if (r > t0) t0 = r; } else { if (r < t0) return false; if (r < t1) t1 = r; } } }
    return true; }
  function swordHits(P, dt) {
    const M = P.M, p = P.t / M.dur; if (!M.plunge && (p < M.w || p > M.e + .04)) { P.prevA = null; return; }
    const pose = swordPose(P); const steps = 5, prev = P.prevA || pose; let hit = 0;
    for (let i = 1; i <= steps; i++) { const k = i / steps; const sp = _sp; sp.a = lerp(prev.a, pose.a, k); sp.r = lerp(prev.r, pose.r, k); sp.b = lerp(prev.b, pose.b, k); const bs = bladeSeg(sp), x0 = bs[0], y0 = bs[1], x1 = bs[2], y1 = bs[3];
      if (window.BRK && BRK.list.length && P === E && BRK.hit(P, x0, y0, x1, y1, segBox)) hit = 1; // [world] breakable wayside lanterns (breakables.js)
      for (const e of foes) { if (!e.alive && e.st === "yield" && window.MERCY && !P.hitSet.has(e)) { const d = dS(P, e); if (d != null && segBox(x0, y0, x1, y1, d * P.f - e.rad - .25, e.y - P.y - .1, d * P.f + e.rad + .25, e.y - P.y + e.hh * .8)) { P.hitSet.add(e); if (MERCY.strike(e, M, P)) hit = 1; } continue; } // a yielding man: only a deliberate killing blow
        if (!e.alive || !e.active || P.hitSet.has(e)) continue; const d = dS(P, e); if (d == null) continue; const fx = d * P.f, ey = e.y - P.y;
        const pad = .12; if (segBox(x0, y0, x1, y1, fx - e.rad - pad, ey - pad, fx + e.rad + pad, ey + e.hh + pad)) { P.hitSet.add(e); hit = 1;
          if (M.shove) { if (!e.heavy) { e.kb = M.kb * P.f; e.stun = Math.max(e.stun || 0, .45); } sfx("block", .7); continue; } // the staff pushes, it does not wound
          const rip = P.ripT > 0 ? 2 : 1; if (rip > 1) { P.ripT = 0; floatText(e, "Riposte!", "#ffe090"); }
          hitFoe(e, M.dmg * rip, (M.kb) * P.f, "slash");
          if (M.lift && e.alive && !e.heavy) { if (e.fly) e.y += .6; else { e.vy = M.lift; e.air = 1; } }
          const w = wpos(e); const ang = Math.atan2(y1 - y0, x1 - x0); for (let j = 0; j < 8; j++) FX.spark(w.x, P.y + w.gy - wpos(P).gy + (y0 + y1) / 2 * .5 + ey * .0 + Math.min(e.hh, Math.max(.3, (y0 + y1) / 2 - ey)), w.z, 1, [1, .85, .55], 5);
          if (M.plunge) { P.vy = 8.5; P.onG = 0; P.st = "free"; P.anim.play("Jump_Loop", { fade: .1 }); } } } }
    P.prevA = pose;
    if (hit) { hitstop = M.heavy || M.thrust || M.plunge ? .08 : .055; shake = Math.max(shake, M.heavy ? .4 : .22); IN.rumble && IN.rumble(M.heavy ? 90 : 50, M.heavy ? .7 : .4); } // [combat r4] 55 / 80 ms hit-stop
  }
  const _sp = { a: 0, r: 0, b: 0 }, _bs = [0, 0, 0, 0];
  // two-bone CCD IK for the right arm; copies the result onto every skeleton of the multi-mesh character
  const _ik = { a: new T.Vector3(), b: new T.Vector3(), c: new T.Vector3(), d: new T.Vector3(), e: new T.Vector3(), f: new T.Vector3(), t: new T.Vector3(), x: new T.Vector3(), z: new T.Vector3(), q: new T.Quaternion(), q2: new T.Quaternion(), q3: new T.Quaternion(), m: new T.Matrix4() };
  function setWorldQuat(bone, wq) { bone.parent.getWorldQuaternion(_ik.q2); bone.quaternion.copy(_ik.q2.invert().multiply(wq)); bone.updateMatrixWorld(true); }
  function armIK(P, pose, w) {
    const B = P.inst.bones, ua = B.upperarm_r, la = B.lowerarm_r, ha = B.hand_r; if (!ua || !la || !ha) return;
    const u = ua[0], l = la[0], h = ha[0]; rigSave(P, "upperarm_r"); rigSave(P, "lowerarm_r"); rigSave(P, "hand_r"); const save = P.rigS, wk = pose.k;
    const fx = w.tx * P.f, fz = w.tz * P.f; P.inst.root.updateMatrixWorld(true);
    u.getWorldPosition(_ik.a); // shoulder
    const ca = Math.cos(pose.a * Math.PI / 180), sa = Math.sin(pose.a * Math.PI / 180);
    const tgt = _ik.t.set(_ik.a.x + fx * (ca * pose.r + .08), w.y + SH + sa * pose.r, _ik.a.z + fz * (ca * pose.r + .08));
    // keep the shoulder->target distance reachable
    for (let it = 0; it < 6; it++) for (const bn of [l, u]) { bn.getWorldPosition(_ik.b); h.getWorldPosition(_ik.c);
      const v1 = _ik.c.sub(_ik.b).normalize(), v2 = _ik.d.copy(tgt).sub(_ik.b).normalize(); if (v1.dot(v2) > .99999) continue;
      _ik.q.setFromUnitVectors(v1, v2); const wq = bn.getWorldQuaternion(_ik.q3); setWorldQuat(bn, _ik.q.multiply(wq)); }
    // hand: blade (+Y) along the swing angle, flat of the blade facing the camera
    const bd = _ik.e.set(fx * Math.cos(pose.b * Math.PI / 180), Math.sin(pose.b * Math.PI / 180), fz * Math.cos(pose.b * Math.PI / 180)).normalize();
    const lat = _ik.f.set(-fz, 0, fx); const X = _ik.x.crossVectors(bd, lat).normalize(), Z = _ik.z.crossVectors(X, bd).normalize();
    _ik.m.makeBasis(X, bd, Z); const hq = _ik.q3.setFromRotationMatrix(_ik.m); setWorldQuat(h, hq);
    if (wk < 1) { u.quaternion.slerpQuaternions(save.upperarm_r, _ik.q.copy(u.quaternion), wk); l.quaternion.slerpQuaternions(save.lowerarm_r, _ik.q.copy(l.quaternion), wk); h.quaternion.slerpQuaternions(save.hand_r, _ik.q.copy(h.quaternion), wk); u.updateMatrixWorld(true); } // blend in/out by the pose weight (was comparing the wpos object: never blended)
    for (const [arr, src] of [[ua, u], [la, l], [ha, h]]) for (let i = 1; i < arr.length; i++) { arr[i].quaternion.copy(src.quaternion); arr[i].updateMatrixWorld(true); }
  }
  // floating words over heads (prayers of the penitent, riposte, etc.)
  const floats = [];
  function floatText(o, txt, col = "#f2e6cc", dur = 1.4, size = 15) { for (let i = floats.length - 1; i >= 0; i--) if (floats[i].o === o) floats.splice(i, 1); floats.push({ o, txt, col, t: 0, dur, size }); }
  function enemyNear(r) { for (const e of foes) if (e.alive && e.active) { const d = dS(E, e); if (d != null && Math.abs(d) < r) return 1; } return 0; }
  function playerStrike(range, dmg, kb) {
    let hit = 0;
    for (const e of foes) { if (!e.alive || !e.active) continue; const d = dS(E, e); if (d == null) continue; const dd = d * E.f;
      if (dd > -.5 && dd < range + e.rad && Math.abs((e.y + e.hh * .5) - (E.y + .9)) < e.hh * .5 + 1) { hitFoe(e, dmg, kb * E.f, "slash"); hit = 1; } }
    if (hit) { hitstop = .07; shake = Math.max(shake, .25); }
  }
  // [combat r4] dodge: a direction held = roll that way (full i-frames, 0.5 s); no direction = Castlevania backdash (quick hop back, keeps facing, 0.34 s)
  function startDodge(P, dir) { P.combo = 0; P.queued = 0; P.rollQ = 0; P.st = "roll"; P.t = 0; if (!dir && IN.device === "touch") dir = P.f; // touch: the Roll button always rolls the way you face
    if (dir) { P.f = dir; P.dodgeK = "roll"; P.dodgeV = P.f * 8.5; P.anim.play("Roll", { once: 1, restart: 1, speed: 1.35, fade: .05 }); sfx("swing", .6); }
    else { P.dodgeK = "back"; P.dodgeV = -P.f * 9; if (P.onG) { P.vy = 2.4; P.onG = 0; } P.anim.play(A.hclips.Sword_Idle ? "Sword_Idle" : "Idle_Loop", { speed: 0, at: .1, fade: .05 }); sfx("step", 1.4); const w = wpos(P); FX.dust(w.x, w.gy, w.z, 4, 1.2); } // backdash: a low hop back in guard stance
    P.vs = P.dodgeV; }
  // holy water: works on the ground and in the air; tells you why when it cannot
  function tryThrow(P) {
    if (P.flasks <= 0) { toast("No holy water: pray at a shrine to refill", 1.4); sfx("block", .5); return 0; }
    if (P.cdT > 0) return 0;
    P.flasks--; P.cdT = .35; P.st = "cast"; P.t = 0; P.castK = "thr"; P.castE = .32; P.combo = 0;
    P.anim.play(A.hclips.OverhandThrow ? "OverhandThrow" : "Spell_Simple_Shoot", { once: 1, restart: 1, speed: 2, at: .12, fade: .05 }); return 1; }
  // a short, low arc like the classic games: lands about 4 m ahead, bursts into a pool of blessed flame that burns for 1.8 s
  function throwFlask() { sfx("throw"); projs.push({ br: E.br, s: E.s + E.f * .4, y: E.y + 1.45, vs: E.f * 6.2 + E.vs * .35, vy: 4.6, g: 17, kind: "holy", friendly: 1, t: 0 }); }
  function pulse() {
    const w = wpos(E), rad = eq("jet") ? 7.5 : 5, dmg = 2 + RS.decades + (eq("jet") ? 1 : 0); sfx("pulse"); goldFlash = .45; shake = .35;
    FX.ring(w.x, w.gy, w.z, rad, 0xffd27a, .55); FX.ring(w.x, w.gy + .9, w.z, rad * .75, 0xfff1c0, .4); FX.holy(w.x, w.y + 1, w.z, 60, 6); FX.flash(w.x, w.y + 1.5, w.z, 0xffd890, 60, .5, 16);
    for (const e of foes) { if (!e.alive || !e.active) continue; const d = dS(E, e); if (d != null && Math.abs(d) < rad && Math.abs(e.y - E.y) < 4) { hitFoe(e, dmg, Math.sign(d || 1) * 9, "holy"); e.stun = Math.max(e.stun, 1.1); } }
    for (const p of projs) if (!p.friendly && p.br === E.br && Math.abs(dS(E, p)) < rad) { p.dead = 1; const q = wpos(p); FX.holy(q.x, q.y, q.z, 8, 2); }
  }
  function michael() {
    E.fervor = 0; E.st = "michael"; E.t = 0; E.anim.play("Spell_Simple_Idle_Loop", { restart: 1 }); sfx("michael"); whiteFlash = 1; shake = 1;
    toast("“Sancte Michael Archangele, defende nos in proelio.”", 3);
    for (const e of foes) { if (!e.alive || !e.active) continue; const d = dS(E, e); if (d == null || Math.abs(d) > 24) continue;
      const q = wpos(e); for (let i = 0; i < 30; i++) FX.holy(q.x, q.y + i * .6, q.z, 2, .6, [1, .95, .7]); FX.ring(q.x, q.gy, q.z, 4, 0xffffff, .6); FX.flash(q.x, q.y + 2, q.z, 0xfff0d0, 120, .5, 20);
      setTimeout(() => e.alive && hitFoe(e, e.boss ? 10 : 8, Math.sign(d || 1) * 6, "holy"), 350); }
  }

  // ---------------- enemies ----------------
  function hitFoe(e, dmg, kb, kind) {
    if (!e.alive || e.inv > 0) return;
    const w = wpos(e);
    if (e.guard && e.guard() && kind === "slash") { sfx("block"); FX.spark(w.x, w.y + 1.1, w.z, 14, [1, .9, .6], 6); E.vs = -E.f * 4; gainFervor(1); return; }
    e.hp -= dmg; e.flashT = .14; e.inv = .12; gainFervor(kind === "holy" ? 2 : 7); sfx("hit");
    if (!e.heavy) { e.kb = kb; e.stun = Math.max(e.stun || 0, kind === "holy" ? .5 : .32); }
    FX.spark(w.x, w.y + e.hh * .6, w.z, 14, kind === "holy" ? [1, .9, .6] : [1, .75, .4], 5);
    FX.puff(w.x, w.y + e.hh * .6, w.z, { s: .5, c0: [.15, .1, .1], c1: [.3, .25, .25], life: 1, a: .5 });
    e.onHit && e.onHit(dmg, kind);
    if (e.hp <= 0) killFoe(e);
  }
  const PRAYERS = ["Miserere mei, Deus…", "Forgive me, Father, for I have sinned.", "Kyrie eleison… Christe eleison…", "Mea culpa, mea culpa, mea maxima culpa.", "Lord, have mercy on me, a sinner.", "Agnus Dei, qui tollis peccata mundi…"];
  function killFoe(e) {
    if (e.onDefeat) { e.alive = 0; E.kills++; e.onDefeat(); return; } // [bosses.js hook] scripted boss defeats
    e.alive = 0; e.st = "dead"; e.t = 0; E.kills++;
    if (e.human) { // a man is not slain: he is beaten, drops his weapon, kneels and begs (state "yield"; mercy.js: spare or execute)
      e.st = "yield"; e.vs = 0; e.kb = 0; e.stun = 0; e.y = 0; e.f = Math.sign(dS(e, E) || 1); e.keep = 1;
      e.m.anim.play("Fixing_Kneeling", { speed: 0, at: .18, restart: 1, fade: .25 });
      if (e.torch) { e.dropT = 1; } sfx("bell", .35);
      if (!e.onYield) floatText(e, PRAYERS[(E.kills * 7) % PRAYERS.length], "#f4e6c4", 3.2, 15);
      for (const m of e.m.mats) if (m.emissive) { m.userData.em = new T.Color(0, 0, 0); m.emissive.setRGB(0, 0, 0); }
      gainFervor(5);
    } else if (e.onDeath) e.onDeath(); else e.m.anim.play(e.deathClip || "Death01", { once: 1, restart: 1 });
    const w = wpos(e);
    if (rnd() < .3) pickups.push(mkPickup(e.br, e.s, "ave")); else if (rnd() < .12) pickups.push(mkPickup(e.br, e.s, rnd() < .5 ? "flask" : "bread"));
    if (eq("bone") && rnd() < .2 && E.hp < E.maxhp) { E.hp++; toast("Memento mori. +1 heart", 1.2); FX.holy(w.x, w.y + 1, w.z, 14, 2, [1, .95, .85]); }
  }
  function torchMesh() { const g = new T.Group(); const st = new T.Mesh(new T.CylinderGeometry(.03, .035, .7, 6), V.propMat("wood", 0x3a2412)); st.position.y = .2; const head = new T.Mesh(new T.CylinderGeometry(.06, .045, .14, 6), new T.MeshStandardMaterial({ color: 0x241408, roughness: .95, emissive: 0x401000 })); head.position.y = .56; g.add(st, head); scene.add(g); return g; }
  const _v = new T.Vector3(), _q = new T.Quaternion();
  function boneW(m, n, out = new T.Vector3()) { const b = m.bone(n); if (!b) return out.copy(m.g.position).setY(m.g.position.y + 1); b.updateWorldMatrix(true, false); return b.getWorldPosition(out); }
  function baseFoe(type, br, s, o) { return Object.assign({ type, br, s, lat: 0, y: 0, vy: 0, f: -1, alive: 1, st: "idle", t: 0, stun: 0, inv: 0, kb: 0, flashT: 0, active: 0, rad: .5, hh: 1.8, cd: 1 + rnd(), home: s }, o); }
  const KIND = {};
  KIND.cultist = (br, s, o = {}) => { const e = baseFoe("cultist", br, s, { hp: 5, max: 5, hh: 1.8, human: 1 }); e.m = mkHuman("cultist", 1.8, o.tint); e.torch = torchMesh();
    e.m.anim.play("Idle_Torch_Loop", { fb: "Idle_Loop", at: rnd() });
    e.update = (dt, d) => { const ad = Math.abs(d);
      if (e.st === "idle") { if (ad < 15) { e.st = "chase"; sfx("growl", .3); } e.m.anim.play("Idle_Torch_Loop", { fb: "Idle_Loop" }); }
      else if (e.st === "chase") { e.f = Math.sign(d) || e.f; const sp = ad > 6 ? 3.1 : 1.9; e.vs = e.f * sp; e.m.anim.play(ad > 6 ? "Jog_Fwd_Loop" : "Walk_Loop", { fb: "Walk_Loop" });
        e.cd -= dt; if (ad < 1.9 && e.cd <= 0) { e.st = "wind"; e.t = 0; e.vs = 0; e.m.anim.play("Sword_Idle", { restart: 1 }); }
        else if (ad > 5 && ad < 11 && e.cd <= -1.5) { e.st = "throw"; e.t = 0; e.vs = 0; e.m.anim.play("Spell_Simple_Shoot", { once: 1, restart: 1 }); } }
      else if (e.st === "wind") { e.vs = 0; if (e.t > .55) { e.st = "strike"; e.t = 0; e.m.anim.play("Sword_Attack", { once: 1, restart: 1, speed: 1.4 }); sfx("swing"); } const tp = boneW(e.m, "hand_l"); if (rnd() < .5) FX.spark(tp.x, tp.y + .5, tp.z, 1, [1, .3, .1], 2); }
      else if (e.st === "strike") { e.vs = e.f * (e.t < .2 ? 2.5 : 0); if (!e.hd && e.t > .22) { e.hd = 1; if (ad < 2.1 && Math.abs(E.y) < 1.3) hurtPlayer(1, -d); } if (e.t > .8) { e.hd = 0; e.st = "chase"; e.cd = 1.2 + rnd(); } }
      else if (e.st === "throw") { if (!e.hd && e.t > .35) { e.hd = 1; const tt = ad / 7; projs.push({ br: e.br, s: e.s + e.f * .5, y: 1.6, vs: e.f * 7, vy: 4.5 + (tt * 16 / 2 - 4.5) * .5, g: 16, kind: "bomb", t: 0 }); sfx("throw"); } if (e.t > .9) { e.hd = 0; e.st = "chase"; e.cd = 1.5 + rnd(); } }
    };
    e.fx = (dt) => { if (!e.alive) { if (!e.dropped) { e.dropped = 1; const w = wpos(e); e.torch.position.set(w.x + w.tx * e.f * .9, w.gy + .05, w.z + w.tz * e.f * .9); e.torch.rotation.set(0, 0, 1.5); e.dropFire = 2.5; }
        e.dropFire -= dt; if (e.dropFire > 0) { const tp = e.torch.position; if (rnd() < dt * 20) FX.puff(tp.x, tp.y + .1, tp.z, { s: .3, life: 1.6, a: .4 }); FX.flameDyn(tp.x, tp.y, tp.z, .25, .35 * e.dropFire / 2.5, 1, 3); e.light = null; } else e.light = null; return; }
      const h = boneW(e.m, "hand_l", _v); e.torch.position.copy(h); e.torch.quaternion.identity(); e.torch.rotation.z = -.25 * e.f;
      const tip = new T.Vector3(0, .62, 0).applyQuaternion(e.torch.quaternion).add(e.torch.position);
      FX.flameDyn(tip.x, tip.y - .05, tip.z, .32, .55, 1.1, e.home); if (rnd() < dt * 12) FX.fire(tip.x, tip.y + .1, tip.z, .22); if (rnd() < dt * 10) FX.puff(tip.x, tip.y + .45, tip.z, { s: .35, life: 2.2 }); if (rnd() < dt * 5) FX.ember(tip.x, tip.y + .2, tip.z);
      e.light = tip; };
    return e; };
  KIND.firebrand = (br, s) => { const e = baseFoe("firebrand", br, s, { hp: 3, max: 3, hh: 1.8 }); e.m = mkHuman("cultist", 1.82, 0x5a4a44); e.trailS = s;
    for (const m of e.m.mats) { if (m.emissive) m.emissive.setRGB(.25, .06, 0); }
    e.update = (dt, d) => { const ad = Math.abs(d);
      if (e.st === "idle") { e.m.anim.play(A.hclips.Zombie_Idle_Loop ? "Zombie_Idle_Loop" : "Idle_Loop"); if (ad < 18) { e.st = "chase"; sfx("shriek", .5); } }
      else if (e.st === "chase") { e.f = Math.sign(d) || e.f; e.vs = lerp(e.vs || 0, e.f * 5.4, 1 - Math.exp(-dt * 2)); e.m.anim.play("Sprint_Loop", { fb: "Jog_Fwd_Loop" });
        if (Math.abs(e.s - e.trailS) > 1.6) { e.trailS = e.s; hazards.push({ br: e.br, s: e.s, r: .7, life: 2.6, max: 2.6, kind: "fire" }); }
        // [ENEMIES] anticipation -> strike: a burning grab is wound up just out of reach, then lunges
        if (ad < 2.6 && Math.abs(E.y) < 1.2) { e.st = "grab"; e.t = 0; e.hd = 0; e.m.anim.play("Zombie_Scratch", { once: 1, restart: 1, speed: 1.1, fade: .12, fb: "Punch_Cross" }); sfx("shriek", .45); } }
      else if (e.st === "grab") { e.f = Math.sign(d) || e.f; e.vs = e.t < .22 ? lerp(e.vs || 0, e.f * 1.2, 1 - Math.exp(-dt * 10)) : e.t < .5 ? e.f * (ad > .7 ? 6 : 0) : e.vs * Math.exp(-dt * 8);
        if (!e.hd && e.t > .3 && e.t < .6 && ad < 1.05 && Math.abs(E.y) < 1.2) { e.hd = 1; hurtPlayer(1, -d); e.st = "recoil"; e.t = 0; e.vs = -e.f * 3; e.m.anim.play("Hit_Chest", { once: 1, restart: 1, speed: .8, fade: .1 }); }
        else if (e.t > 1) e.st = "chase"; }
      else if (e.st === "recoil") { e.vs *= Math.exp(-dt * 3); if (e.t > .9) e.st = "chase"; }
    };
    e.onDeath = () => { e.st = "dying"; e.t = 0; e.m.anim.play("Hit_Chest", { once: 1, restart: 1, speed: .4 }); };
    e.fx = (dt) => { const sp = Math.abs(e.vs || 0), boom = e.st === "dying";
      for (const bn of ["spine_03", "Head", "hand_l", "hand_r", "thigh_l", "calf_r"]) { const p = boneW(e.m, bn, _v); if (rnd() < dt * (boom ? 60 : 26)) FX.fire(p.x, p.y, p.z, boom ? .7 : .45); }
      const c = boneW(e.m, "spine_02", _v), w = wpos(e);
      if (rnd() < dt * (10 + sp * 4)) FX.puff(c.x, c.y + .5, c.z, { s: 1.1, life: 3.5, vx: -w.tx * (e.vs || 0) * .3, vz: -w.tz * (e.vs || 0) * .3, c0: [.05, .045, .045], c1: [.2, .18, .18], a: .7 });
      if (rnd() < dt * 12) FX.ember(c.x, c.y, c.z, { vx: -(e.vs || 0) * .2 });
      e.light = c;
      if (boom) { if (rnd() < dt * 20) FX.spark(c.x, c.y, c.z, 2, [1, .6, .2], 3); if (e.t > .8 && !e.boomed) { e.boomed = 1; explode(e.br, e.s, 1.6, 2.6, 1); e.m.g.visible = false; e.gone = 1; } }
    };
    return e; };
  function explode(br, s, y, rad, dmg) { const w = wpos({ br, s, y }); sfx("boom"); shake = Math.max(shake, .8);
    for (let i = 0; i < 40; i++) FX.fire(w.x + (rnd() - .5) * 2, w.y + (rnd() - .5) * 1.5, w.z + (rnd() - .5) * 2, 1.4);
    for (let i = 0; i < 18; i++) FX.puff(w.x + (rnd() - .5) * 2, w.y, w.z + (rnd() - .5) * 2, { s: 1.8, life: 5, c0: [.06, .05, .05], c1: [.25, .22, .22], a: .75, vy: 1.6 });
    for (let i = 0; i < 25; i++) FX.ember(w.x, w.y, w.z, { vy: 4 }); FX.spark(w.x, w.y, w.z, 30, [1, .7, .3], 9); FX.ring(w.x, w.gy, w.z, rad + 1.5, 0xff8a30, .5); FX.flash(w.x, w.y, w.z, 0xff7020, 140, .6, 18);
    if (E.br === br && Math.abs(dS(E, { br, s })) < rad && E.y < 2) hurtPlayer(dmg, dS(E, { br, s })); hazards.push({ br, s, r: 1.6, life: 3.5, max: 3.5, kind: "fire" }); }
  KIND.hound = (br, s) => { const e = baseFoe("hound", br, s, { hp: 3, max: 3, hh: 1.1, rad: .8 }); e.m = mkBeast(A.wolf, 1.15, A.wolfClips, 0x3b302a, WOLF_YAW, { ember: 1 }); e.deathClip = "Death";
    e.m.anim.play("Idle", { at: rnd() });
    e.update = (dt, d) => { const ad = Math.abs(d);
      if (e.st === "idle") { e.m.anim.play("Idle_2_HeadLow", { fb: "Idle" }); if (ad < 16) { e.st = "prowl"; sfx("growl", .6); } }
      else if (e.st === "prowl") { e.f = Math.sign(d) || e.f; const want = 6.5 + Math.sin(time * 1.3 + e.home) * 1.5; e.vs = (ad > want ? 1 : -.7) * e.f * 2.6; e.m.anim.play("Walk"); e.cd -= dt;
        if (e.cd <= 0 && ad < 9) { e.st = "crouch"; e.t = 0; e.vs = 0; e.m.anim.play("Idle_2_HeadLow", { fb: "Idle" }); sfx("growl", .7); } }
      else if (e.st === "crouch") { e.vs = 0; e.eye = 2; if (e.t > .5) { e.st = "lunge"; e.t = 0; e.vs = e.f * 10; e.vy = 5.2; e.y = .01; e.m.anim.play("Gallop_Jump", { once: 1, restart: 1, fb: "Gallop" }); } }
      else if (e.st === "lunge") { e.vy -= 20 * dt; e.y += e.vy * dt; if (ad < 1 && Math.abs(E.y - e.y) < 1.2) hurtPlayer(1, -d); if (e.y <= 0) { e.y = 0; e.st = "land"; e.t = 0; const w = wpos(e); FX.dust(w.x, w.gy, w.z, 6, 2); } }
      else if (e.st === "land") { e.vs *= Math.exp(-dt * 6); e.m.anim.play("Idle"); if (e.t > .6) { e.st = "prowl"; e.cd = 1.4 + rnd() * 1.5; } }
    };
    e.onHit = () => { if (e.st !== "lunge") e.m.anim.play(rnd() < .5 ? "Idle_HitReact_Left" : "Idle_HitReact_Right", { once: 1, restart: 1 }); };
    e.fx = (dt) => { const g = e.m.g, w = wpos(e), hx = w.tx * e.f, hz = w.tz * e.f;
      if (rnd() < dt * 9) FX.puff(g.position.x - hx * .3, g.position.y + .9, g.position.z - hz * .3, { s: .45, life: 2.4, c0: [.1, .09, .09], c1: [.28, .26, .26], a: .45 });
      if (rnd() < dt * 4) FX.ember(g.position.x, g.position.y + .8, g.position.z);
      if (e.alive) { const ex = g.position.x + hx * .72, ez = g.position.z + hz * .72, ey = g.position.y + .95 + (e.st === "crouch" ? -.15 : 0); const k = e.eye || 1; e.eye = 1;
        for (const sd of [-1, 1]) FX.dot.add({ x: ex - hz * .07 * sd, y: ey, z: ez + hx * .07 * sd, vx: 0, vy: 0, vz: 0, life: .05, max: .05, s0: .14 * k, s1: .14 * k, c0: [1, .2, .05], a: 1, r: 0, fin: .01, fo: 9 }); } };
    return e; };
  KIND.imp = (br, s, o = {}) => { const e = baseFoe("imp", br, s, { hp: 3, max: 3, hh: 1.3, y: 2.4, fly: 1 }); e.m = mkBeast(A.imp, 1.35, A.bclips, 0xffffff);
    e.m.anim.play("Spell_Simple_Idle_Loop", { at: rnd() }); e.ph = rnd() * 6;
    e.update = (dt, d) => { const ad = Math.abs(d); e.f = Math.sign(d) || e.f;
      if (e.st === "idle") { if (ad < 16) { e.st = "hover"; sfx("shriek", .4); } e.y = 2.4 + Math.sin(time * 2 + e.ph) * .3; }
      else if (e.st === "hover") { const want = 5.5; e.vs = lerp(e.vs || 0, (ad > want + 1 ? e.f : ad < want - 1 ? -e.f : 0) * 3, dt * 2) + Math.sin(time * 1.7 + e.ph) * .06; e.y = lerp(e.y, 2.6 + Math.sin(time * 2.3 + e.ph) * .45, dt * 3);
        e.m.anim.play("Spell_Simple_Idle_Loop"); e.cd -= dt;
        if (e.cd <= 0) { if (rnd() < .55) { e.st = "shoot"; e.t = 0; e.m.anim.play("Spell_Simple_Shoot", { once: 1, restart: 1 }); } else { e.st = "dive"; e.t = 0; e.ds = E.s; sfx("shriek", .6); } } }
      else if (e.st === "shoot") { e.vs = 0; if (!e.hd && e.t > .35) { e.hd = 1; const dy = (E.y + 1) - e.y, tt = Math.max(.6, ad / 6); projs.push({ br: e.br, s: e.s + e.f * .5, y: e.y + .6, vs: d / tt, vy: dy / tt, g: 0, kind: "fireball", t: 0 }); sfx("fire"); } if (e.t > .8) { e.hd = 0; e.st = "hover"; e.cd = 1.8 + rnd() * 1.5; } }
      else if (e.st === "dive") { e.vs = e.f * 8; e.y = lerp(e.y, .7, dt * 5); if (ad < 1 && Math.abs(E.y + .9 - e.y) < 1.2) hurtPlayer(1, -d); if (e.t > .9 || (ad < .5)) { e.st = "climb"; e.t = 0; } }
      else if (e.st === "climb") { e.vs = e.f * 4; e.y = lerp(e.y, 2.8, dt * 2.5); if (e.t > .9) { e.st = "hover"; e.cd = 1.5 + rnd() * 1.5; } }
    };
    e.onDeath = () => { e.st = "fall"; e.t = 0; e.m.anim.play("Hit_Chest", { once: 1, restart: 1 }); sfx("shriek", .7); };
    e.post = (dt) => { if (e.st === "fall") { e.vy -= 18 * dt; e.y += e.vy * dt; const rz = e.m.g.rotation.z; e.m.g.rotation.z = rz + (-1.25 * e.f - rz) * (1 - Math.exp(-dt * 5)); /* [ENEMIES] a limp eased tumble onto its side, no free spinning */ if (e.y <= 0) { e.y = 0; const w = wpos(e); FX.dust(w.x, w.gy, w.z, 10, 2.5, [.2, .18, .17]); for (let i = 0; i < 10; i++) FX.puff(w.x, w.gy + .3, w.z, { s: .9, c0: [.25, .22, .15], c1: [.4, .38, .3], life: 3 }); e.m.g.visible = false; e.gone = 1; e.st = "ash"; } } };
    e.fx = (dt) => { const c = boneW(e.m, "spine_03", _v); if (rnd() < dt * 12) FX.puff(c.x, c.y, c.z, { s: .5, life: 2.2, c0: [.28, .24, .12], c1: [.36, .34, .26], a: .45, vy: .5 }); if (rnd() < dt * 8) FX.ember(c.x, c.y - .2, c.z, { c: [1, .55, .15] });
      if (e.st === "fall" && rnd() < dt * 40) FX.fire(c.x, c.y, c.z, .5);
      if (e.alive) { const h = boneW(e.m, "Head", _v); FX.dot.add({ x: h.x, y: h.y + .05, z: h.z, vx: 0, vy: 0, vz: 0, life: .05, max: .05, s0: .35, s1: .35, c0: [1, .45, .1], a: .5, r: 0, fin: .01, fo: 9 }); }
      const hr = boneW(e.m, "hand_r", _v); if (e.st === "shoot" && e.t < .4 && rnd() < dt * 40) FX.fire(hr.x, hr.y, hr.z, .3); };
    return e; };
  KIND.puglin = (br, s) => { const e = baseFoe("puglin", br, s, { hp: 8, max: 8, hh: 1.6, rad: .7, heavy: 1 }); e.m = mkBeast(A.puglin, 1.65, A.bclips, 0xffffff); e.m.anim.play("Idle_Loop", { at: rnd() }); e.breath = rnd() * 2;
    e.guard = () => e.alive && (e.st === "walk" || e.st === "idle") && Math.sign(dS(e, E) || 1) === e.f;
    e.update = (dt, d) => { const ad = Math.abs(d);
      if (e.st === "idle") { if (ad < 13) e.st = "walk"; }
      else if (e.st === "walk") { e.f = Math.sign(d) || e.f; e.vs = e.f * 1.5; e.m.anim.play("Walk_Loop", { speed: .8 }); e.cd -= dt; if (ad < 2.6 && e.cd <= 0) { e.st = "wind"; e.t = 0; e.vs = 0; e.m.anim.play("Sword_Idle", { restart: 1 }); sfx("growl", .8); } }
      else if (e.st === "wind") { if (e.t > .75) { e.st = "slam"; e.t = 0; e.m.anim.play("Sword_Attack", { once: 1, restart: 1, speed: 1.2 }); } }
      else if (e.st === "slam") { if (!e.hd && e.t > .32) { e.hd = 1; const w = wpos(e); sfx("boom", .6); shake = Math.max(shake, .6); FX.ring(w.x + w.tx * e.f, w.gy, w.z + w.tz * e.f, 3, 0xc8a070, .5); FX.dust(w.x + w.tx * e.f, w.gy, w.z + w.tz * e.f, 18, 4);
          for (const dir of [-1, 1]) hazards.push({ br: e.br, s: e.s + e.f * 1.2, dir, sp: 8, life: .7, max: .7, kind: "wave", r: .6 });
          if (ad < 2.4 && E.y < .6) hurtPlayer(1, -d); }
        if (e.t > .7) { e.st = "tired"; e.t = 0; e.m.anim.play("Idle_Loop"); } }
      else if (e.st === "tired") { if (e.t > 1.2) { e.hd = 0; e.st = "walk"; e.cd = 1 + rnd(); } }
    };
    e.fx = (dt) => { e.breath -= dt; if (e.breath < 0 && e.alive) { e.breath = 1.4 + rnd(); const h = boneW(e.m, "Head", _v), w = wpos(e); for (let i = 0; i < 4; i++) FX.puff(h.x + w.tx * e.f * .3, h.y - .05, h.z + w.tz * e.f * .3, { s: .3, s0: .3, s1: 1.2, life: 1.3, c0: [.55, .55, .6], c1: [.5, .5, .55], a: .35, vy: .3, vx: w.tx * e.f * .8, vz: w.tz * e.f * .8 }); }
      if (e.alive && rnd() < dt * 5) { const c = boneW(e.m, "spine_02", _v); FX.puff(c.x, c.y + .3, c.z, { s: .5, c0: [.12, .1, .1], life: 2, a: .35 }); }
      if (e.st === "tired" && rnd() < dt * 8) { const c = boneW(e.m, "Head", _v); FX.spark(c.x, c.y + .3, c.z, 1, [1, 1, .6], 1); } };
    return e; };
  // --- boss: Malacoda of the Malebranche (Inferno XXI — Dante's journey is set in Holy Week 1300)
  let boss = null;
  KIND.boss = (br, s) => { const e = baseFoe("boss", br, s, { hp: 100, max: 100, hh: 4.2, rad: 1.4, heavy: 1, boss: 1, y: 0 }); e.m = mkBeast(A.imp, 4.3, A.bclips, 0xd8b0a0); e.m.anim.play("Idle_Loop");
    e.phase = 1; e.summoned = 0; e.cd = 2;
    e.update = (dt, d) => { const ad = Math.abs(d); e.f = Math.sign(d) || e.f; if (e.hp < e.max * .5 && e.phase === 1) { e.phase = 2; toast("Malacoda: “Scarmiglione! Libicocco! To me!”", 2.5); summon(); }
      const spd = e.phase === 2 ? 1.25 : 1;
      if (e.st === "idle") { e.st = "walk"; }
      if (e.st === "walk") { e.vs = e.f * 2.4 * spd; e.m.anim.play("Walk_Loop", { speed: .7 }); e.cd -= dt; if (e.cd <= 0) { const r = rnd(); e.t = 0; e.vs = 0;
          if (ad < 4.5 || r < .3) { e.st = "wind"; e.m.anim.play("Sword_Idle", { restart: 1 }); sfx("growl", 1); } else if (r < .6) { e.st = "volley"; e.n = 0; e.m.anim.play("Spell_Simple_Shoot", { once: 1, restart: 1 }); } else if (r < .8 || e.phase === 1) { e.st = "leap"; e.vy = 11; e.m.anim.play("Jump_Loop", { restart: 1 }); sfx("shriek", 1); } else { e.st = "rain"; e.m.anim.play("Spell_Simple_Idle_Loop", { restart: 1 }); } } }
      else if (e.st === "wind") { const an = e.m.anim, k = Math.min(1, e.t / (.6 / spd)); /* [ENEMIES] wind-up = the hook-slam clip scrubbed to its raised pose, released on the strike (contact .38 s) */ if (an.cur !== "Sword_Attack") an.play("Sword_Attack", { once: 1, restart: 1, speed: 0, fade: .15 }); for (const mx of an.m) { const a = an.act(mx, "Sword_Attack"); if (a) { a.timeScale = 0; a.time = .26 * (1 - (1 - k) * (1 - k) * (1 - k)) - (k >= 1 ? .008 * (1 + Math.sin(e.t * 40)) : 0); a.paused = false; } }
        if (e.t > .8 / spd) { e.st = "slam"; e.t = .23; e.hd = 0; for (const mx of an.m) { const a = an.act(mx, "Sword_Attack"); if (a) { a.time = .26; a.timeScale = 1; } } } }
      else if (e.st === "slam") { if (!e.hd && e.t > .35) { e.hd = 1; const w = wpos(e); sfx("boom"); shake = 1; FX.ring(w.x, w.gy, w.z, 6, 0xff8a40, .6); FX.dust(w.x, w.gy, w.z, 26, 6); for (let i = 0; i < 20; i++) FX.ember(w.x, w.gy, w.z, { vy: 3 });
          for (const dir of [-1, 1]) hazards.push({ br: e.br, s: e.s + dir * 1.5, dir, sp: 10 * spd, life: 1.1, max: 1.1, kind: "wave", r: .7, fire: 1 }); if (ad < 3.5 && E.y < 1) hurtPlayer(1, -d); }
        if (e.t > 1.1) { e.hd = 0; e.st = "walk"; e.cd = 1.2 + rnd(); } }
      else if (e.st === "volley") { if (e.t > .3 + e.n * .25 && e.n < (e.phase === 2 ? 5 : 3)) { e.n++; const tt = Math.max(.7, ad / 7); projs.push({ br: e.br, s: e.s + e.f * 1.2, y: 3.4, vs: (d + (rnd() - .5) * 3) / tt, vy: 6, g: (6 * tt + 3.4 - 1) * 2 / (tt * tt), kind: "fireball", big: 1, t: 0 }); sfx("fire"); }
        if (e.t > 1.6) { e.st = "walk"; e.cd = 1 + rnd(); } }
      else if (e.st === "leap") { e.vy -= 14 * dt; e.y += e.vy * dt; e.vs = d * 1.1; if (e.y <= 0 && e.t > .3) { e.y = 0; e.vs = 0; e.st = "slam"; e.t = .34; e.hd = 0; e.m.anim.play("Sword_Attack", { once: 1, restart: 1, at: .24 }); /* [ENEMIES] .24 x 1.53 s = .37 s: the hook's contact frame lands with the slam */ } }
      else if (e.st === "rain") { e.vs = 0; if (!e.hd && e.t > .4) { e.hd = 1; for (let i = 0; i < (e.phase === 2 ? 7 : 4); i++) hazards.push({ br: E.br, s: E.s + (i - 2) * 2.6 + (rnd() - .5), r: 1.3, life: 1.8, max: 1.8, kind: "rain", warn: 1 }); }
        if (e.t > 2.2) { e.hd = 0; e.st = "walk"; e.cd = 1.5; } }
    };
    e.onDeath = () => { e.st = "dying"; e.t = 0; e.m.anim.play("Death01", { once: 1, restart: 1, speed: .5 }); MUS.cue(null); sfx("shriek", 1.2); };
    e.fx = (dt) => { const dmg = 1 - e.hp / e.max;
      for (const bn of ["clavicle_l", "clavicle_r", "spine_03"]) { const p = boneW(e.m, bn, _v); if (rnd() < dt * (6 + dmg * 20)) FX.puff(p.x, p.y + .4, p.z, { s: 1.4 + dmg, life: 4, c0: [.06, .05, .05], c1: [.22, .19, .19], a: .65, vy: 1.4 }); if (rnd() < dt * (4 + dmg * 20)) FX.ember(p.x, p.y, p.z, { vy: 1 }); if (dmg > .7 && rnd() < dt * 20) FX.fire(p.x, p.y, p.z, .8); }
      const h = boneW(e.m, "Head", _v); if (e.alive) FX.dot.add({ x: h.x, y: h.y + .1, z: h.z, vx: 0, vy: 0, vz: 0, life: .05, max: .05, s0: 1, s1: 1, c0: [1, .4, .05], a: .55, r: 0, fin: .01, fo: 9 });
      const hr = boneW(e.m, "hand_r", _v); if (rnd() < dt * 20) FX.fire(hr.x, hr.y, hr.z, .6);
      e.light = boneW(e.m, "spine_02", new T.Vector3());
      if (e.st === "dying") { if (rnd() < dt * 30) { const c = e.light; FX.fire(c.x + (rnd() - .5) * 2, c.y + (rnd() - .5) * 3, c.z + (rnd() - .5) * 2, 1.4); } if (rnd() < dt * 3) { sfx("boom", .5); shake = .5; }
        if (e.t > 3.2 && !e.gone) { e.gone = 1; const p = wpos(e); explode(e.br, e.s, 2, 0, 0); for (let i = 0; i < 60; i++) FX.holy(p.x, p.y + rnd() * 4, p.z, 2, 3); e.m.g.visible = false; bossDone(); } } };
    return e; };
  function summon() { for (const k of [-6, 6]) { const f = spawn("imp", "ring", boss.s + k); f.active = 1; f.st = "hover"; } }
  const WOLF_YAW = 0;
  // enemy readability: a warm ember rim on the ink outline and a faint self-light so foes read against night scenery
  function foeLook(e) {
    const hot = e.type === "imp" || e.type === "firebrand" || e.boss;
    e.m.g.traverse((o) => { if (!o.isMesh) return; const ms = Array.isArray(o.material) ? o.material : [o.material];
      for (const m of ms) { if (m.side === T.BackSide && m.isMeshBasicMaterial) { m.color.set(e.human ? 0x2a0c08 : 0x5a1408); }
        else if (m.emissive && !e.boss) { m.emissive.setHex(e.human ? 0x100a08 : hot ? 0x2a0c04 : 0x1c0a06); m.userData.em = m.emissive.clone(); } } });
  }
  function destroyFoe(e) { if (e.destroyed) return; e.destroyed = 1; e.gone = 1;
    for (const g of [e.m.g, e.torch]) { if (!g) continue; g.parent && g.parent.remove(g); g.traverse((o) => { if (o.isMesh && !o.isSkinnedMesh && o.geometry && !o.geometry.userData.shared) o.geometry.dispose(); }); } }
  // demons and beasts burn away to ash once the death throe ends
  function dissolve(e, dt) { e.dz = (e.dz || 0) + dt / 1.1; const g = e.m.g, w = wpos(e), c = boneW(e.m, e.type === "hound" ? "Spine1" : "spine_02", _v);
    const k = Math.max(0, 1 - e.dz); g.scale.set(1 + e.dz * .15, Math.max(.02, k), 1 + e.dz * .15);
    for (const m of e.m.mats) if (m.emissive) m.emissive.setRGB(.9 * Math.min(1, e.dz * 2), .25 * Math.min(1, e.dz * 2), .02);
    if (rnd() < dt * 40) FX.ember(c.x + (rnd() - .5) * .8, w.gy + rnd() * 1.4 * k + .1, c.z + (rnd() - .5) * .8, { vy: 2.5 });
    if (rnd() < dt * 22) FX.puff(c.x + (rnd() - .5) * .6, w.gy + .3 + rnd() * k, c.z + (rnd() - .5) * .6, { s: .8, life: 2.6, c0: [.08, .07, .07], c1: [.3, .28, .28], a: .55, vy: 1.2 });
    if (rnd() < dt * 18) FX.flameDyn && FX.flameDyn(c.x, w.gy, c.z, .9, 1.2 * k + .2, 1.2, e.s);
    if (e.dz >= 1) { FX.dust(w.x, w.gy, w.z, 10, 2, [.12, .1, .1]); destroyFoe(e); } }
  function spawn(kind, br, s, o) { const e = KIND[kind](br, s, o); e.kind = kind; e.spawnS = s; foeLook(e); foes.push(e); return e; }

  function updateFoes(dt) {
    const lock = arenaLock();
    for (const e of foes) {
      const d = dS(e, E); // + => player ahead
      const w = wpos(e); const dist = Math.hypot(w.x - E.g.position.x, w.z - E.g.position.z);
      e.active = e.br === E.br && Math.abs(d) < 30 || e.boss;
      const vis = dist < 70; e.m.g.visible = vis && !e.gone;
      if (!vis && !e.active) { if (e.torch) e.torch.visible = false; if (!e.alive && !e.boss) { if (e.st === "yield" && window.MERCY) MERCY.spare(e, "walked"); destroyFoe(e); } continue; }
      if (e.torch) e.torch.visible = true;
      e.t += dt; e.inv = Math.max(0, e.inv - dt);
      if (e.alive && e.active && !E.dead) {
        if (e.stun > 0) { e.stun -= dt; e.vs = e.kb; e.kb *= Math.exp(-dt * 6); if (e.m.anim.cur !== "Hit_Chest" && e.type !== "hound" && !e.boss) e.m.anim.play("Hit_Chest", { once: 1, restart: 1, fade: .04 }); if (e.stun <= 0 && e.st !== "idle") { e.st = e.type === "imp" ? "hover" : e.type === "hound" ? "prowl" : e.type === "puglin" ? "walk" : e.st === "idle" ? "idle" : "chase"; e.hd = 0; } }
        else e.update(dt, d);
        if (e.fly && e.stun > 0) e.y = lerp(e.y, 2.2, dt * 2);
      } else if (e.alive && !E.dead) { e.update(dt, 99); e.vs = 0; }
      else if (!e.alive) { e.vs = (e.vs || 0) * Math.exp(-dt * 5);
        if (e.st === "repent" || e.st === "yield") { e.vs = 0; if (!e.react) e.f = Math.sign(dS(e, E) || e.f); if (e.st === "repent" && e.t > 2.5 && rnd() < dt * .25) floatText(e, PRAYERS[Math.floor(rnd() * PRAYERS.length)], "#e8dcc0", 3, 14); if (dist > 60) destroyFoe(e); }
        else if (e.keep) { if (dist > 60) destroyFoe(e); } // spared / executed men stay where they are (enemies.js scripts their reactions)
        else if (!e.gone && !e.boss && e.st !== "fall" && e.st !== "dying" && e.t > (e.type === "hound" ? 1.1 : 1.4)) dissolve(e, dt); }
      if (e.post) e.post(dt);
      if (e.vs) { e.s += e.vs * dt; const B = W3.BR[e.br]; if (B.loop) wrapS(e); else e.s = clamp(e.s, 1, B.len - 1); if (lock && e.br === lock.br && !B.loop) e.s = clamp(e.s, lock.a + .5, lock.b - .5); }
      wpos(e, w); e.m.g.position.set(w.x, w.y, w.z); face(e.m.g, w, e.f, .25, 1 - Math.exp(-dt * 10));
      if (e.fly) { e.m.g.rotation.x = 0; }
      e.flashT = Math.max(0, (e.flashT || 0) - dt); const fk = e.flashT > 0 ? 1 : 0;
      if (e.flashK !== fk) { e.flashK = fk; for (const m of e.m.mats) { if (!m.emissive) continue; if (fk) { m.userData.em = m.userData.em || m.emissive.clone(); m.emissive.setRGB(1.6, 1.4, 1.2); } else if (m.userData.em) m.emissive.copy(m.userData.em); } }
      if (vis && !e.gone) { e.m.anim.update(dt); if (e.st === "repent" || (e.st === "yield" && !e.noPray && !e.onYield)) V.prayHands(e.m.inst, e.m.k); e.fx && e.fx(dt); }
      else if (e.gone && e.fx && e.type === "cultist" && e.dropFire > 0) e.fx(dt);
    }
    for (const e of foes) if (e.gone && !e.boss && !e.destroyed && e.st !== "repent" && e.st !== "yield") destroyFoe(e);
    foes = foes.filter((e) => !e.destroyed);
  }

  // ---------------- projectiles / hazards / pickups ----------------
  function updateProjs(dt) {
    for (const p of projs) { if (p.dead) continue; p.t += dt; p.s += p.vs * dt; p.vy -= p.g * dt; p.y += p.vy * dt; const B = W3.BR[p.br]; if (B.loop) wrapS(p);
      const w = wpos(p);
      if (p.kind === "holy") { FX.dot.add({ x: w.x, y: w.y, z: w.z, vx: 0, vy: 0, vz: 0, life: .25, max: .25, s0: .35, s1: .1, c0: [.7, .85, 1], a: 1, r: 0, fin: .01 }); if (rnd() < .5) FX.holy(w.x, w.y, w.z, 1, .5, [.7, .85, 1]); }
      else { const big = p.big ? 1.8 : 1; FX.fire(w.x, w.y, w.z, .55 * big); if (rnd() < .6) FX.puff(w.x, w.y, w.z, { s: .5 * big, life: 1.8, a: .55 }); if (rnd() < .4) FX.ember(w.x, w.y, w.z); }
      let hit = p.y <= 0 || p.t > 4 || (!B.loop && (p.s <= 0 || p.s >= B.len));
      if (p.friendly) { for (const e of foes) if (e.alive && e.active && e.br === p.br && Math.abs(dS(p, e)) < e.rad + .3 && p.y > e.y - .2 && p.y < e.y + e.hh) hit = 1; }
      else if (E.br === p.br && Math.abs(dS(p, E)) < .55 && p.y > E.y - .1 && p.y < E.y + 1.8) {
        if (E.st === "guard" && Math.sign(-p.vs) === E.f && E.parryT <= 0) { p.dead = 1; sfx("block"); FX.spark(w.x, w.y, w.z, 12, [1, .8, .4], 5); continue; }
        if (E.wardT > 0 || (E.st === "guard" && Math.sign(-p.vs) === E.f)) { p.friendly = 1; p.vs = -p.vs; p.vy = Math.abs(p.vy) + 2; sfx("block"); FX.spark(w.x, w.y, w.z, 10, [1, .9, .5], 4); continue; }
        hurtPlayer(1, -p.vs); hit = 1; }
      if (hit) { p.dead = 1;
        if (p.kind === "holy") { sfx("splash"); for (let i = 0; i < 30; i++) FX.holy(w.x, w.gy + .3, w.z, 1, 3.5, [.75, .88, 1]); FX.ring(w.x, w.gy, w.z, 2.4, 0x9fd0ff, .4); for (let i = 0; i < 8; i++) FX.puff(w.x, w.gy + .2, w.z, { s: .7, c0: [.6, .65, .7], c1: [.7, .72, .75], a: .35, life: 1.5 });
          for (const e of foes) if (e.alive && e.active && e.br === p.br && Math.abs(dS(p, e)) < 2.4) { hitFoe(e, 2, Math.sign(dS(p, e) || 1) * 4, "holy"); if (e.type === "puglin") { e.st = "tired"; e.t = 0; } }
          for (const h of hazards) if (h.kind === "fire" && h.br === p.br && Math.abs(dS(p, h)) < 2.4) h.life = Math.min(h.life, .2);
          hazards.push({ br: p.br, s: p.s, r: 1.5, life: 1.8, max: 1.8, kind: "holyfire", tick: .3 }); } // [combat r4] classic sub-weapon: a pool of blessed flame
        else if (p.friendly) { for (const e of foes) if (e.alive && e.active && e.br === p.br && Math.abs(dS(p, e)) < 1.5) hitFoe(e, 2, Math.sign(p.vs) * 4, "holy"); FX.spark(w.x, w.y, w.z, 14, [1, .7, .3], 5); }
        else { sfx("fire", .7); for (let i = 0; i < 12; i++) FX.fire(w.x, Math.max(w.gy, w.y), w.z, .8); FX.spark(w.x, w.y, w.z, 10, [1, .6, .2], 5); if (p.kind === "bomb" || p.big) hazards.push({ br: p.br, s: p.s, r: 1.1, life: 3, max: 3, kind: "fire" }); } } }
    projs = projs.filter((p) => !p.dead);
  }
  const HOLYF = { c0: [.85, .95, 1], c1: [.2, .4, 1], a: .95 }, HOLYC = [.75, .88, 1];
  function updateHazards(dt) {
    for (const h of hazards) { h.life -= dt; const k = h.life / h.max; const w = wpos(h);
      if (h.kind === "fire") { if (rnd() < dt * 26 * k) FX.fire(w.x + (rnd() - .5) * h.r, w.gy + .05, w.z + (rnd() - .5) * h.r, .5 * (.4 + k)); if (rnd() < dt * 5) FX.puff(w.x, w.gy + .3, w.z, { s: .6, life: 2.5, a: .4 });
        if (E.br === h.br && Math.abs(dS(E, h)) < h.r * .7 && E.y < .4 && k > .15) hurtPlayer(1, dS(h, E) || 1, 1); }
      else if (h.kind === "holyfire") { // pale blessed flame: burns foes (1 dmg every 0.4 s, short stagger), never the player
        if (rnd() < dt * 55 * (.35 + k)) FX.fire(w.x + (rnd() - .5) * h.r * 1.6, w.gy + .05, w.z + (rnd() - .5) * .5, .9 * (.55 + k), HOLYF);
        if (rnd() < dt * 10) FX.holy(w.x + (rnd() - .5) * h.r, w.gy + .2, w.z, 1, 1, HOLYC);
        h.tick -= dt; if (h.tick <= 0) { h.tick = .4; for (const e of foes) if (e.alive && e.active && e.br === h.br && Math.abs(dS(h, e)) < h.r + e.rad * .5 && e.y < 1.2) hitFoe(e, 1, Math.sign(dS(h, e) || 1) * 1.5, "holy"); } }
      else if (h.kind === "wave") { h.s += h.dir * h.sp * dt; wpos(h, w); FX.dust(w.x, w.gy, w.z, 2, 1.5); if (h.fire && rnd() < .7) FX.fire(w.x, w.gy, w.z, .9); if (rnd() < .5) FX.spark(w.x, w.gy + .2, w.z, 1, [1, .8, .5], 3);
        if (E.br === h.br && Math.abs(dS(E, h)) < h.r && E.y < .5) hurtPlayer(1, h.dir, 1); }
      else if (h.kind === "rain") { if (h.warn) { h.warn = 0; h.ringM = new T.Mesh(FX.ringGeo, new T.MeshBasicMaterial({ color: 0xff4020, transparent: true, opacity: .7, blending: T.AdditiveBlending, depthWrite: false })); h.ringM.position.set(w.x, w.gy + .08, w.z); h.ringM.scale.setScalar(h.r); scene.add(h.ringM); }
        if (h.ringM) h.ringM.material.opacity = .4 + .4 * Math.sin(time * 20);
        const fall = h.max - h.life; if (fall > .9 && fall < 1.25) { const y = w.gy + (1.25 - fall) * 40; FX.fire(w.x, y, w.z, 1.5); FX.puff(w.x, y + 1, w.z, { s: .9, life: 1.5 }); }
        if (fall >= 1.25 && !h.boomed) { h.boomed = 1; if (h.ringM) { scene.remove(h.ringM); h.ringM = null; } sfx("boom", .5); FX.ring(w.x, w.gy, w.z, 2.2, 0xff7030, .4); for (let i = 0; i < 16; i++) FX.fire(w.x, w.gy + .2, w.z, 1.2); FX.dust(w.x, w.gy, w.z, 8, 3); FX.flash(w.x, w.gy + 1, w.z, 0xff6020, 60, .4);
          if (E.br === h.br && Math.abs(dS(E, h)) < h.r && E.y < 1.5) hurtPlayer(1, dS(h, E) || 1, 1); hazards.push({ br: h.br, s: h.s, r: 1, life: 2, max: 2, kind: "fire" }); } }
    }
    for (const h of hazards) if (h.life <= 0 && h.ringM) { scene.remove(h.ringM); h.ringM = null; }
    hazards = hazards.filter((h) => h.life > 0);
  }
  const beadGeo = new T.SphereGeometry(.12, 16, 12);
  function mkPickup(br, s, kind, o = {}) {
    const col = kind === "ave" ? 0xf4ecdc : kind === "flask" ? 0x9fd0ff : kind === "bread" ? 0xd8a060 : kind === "pater" ? 0xe8c060 : new T.Color(BEADS[o.id].col).getHex();
    const m = new T.Mesh(kind === "flask" ? new T.CylinderGeometry(.07, .1, .28, 10) : kind === "bread" ? new T.SphereGeometry(.18, 10, 6) : beadGeo, new T.MeshStandardMaterial({ roughness: .35, color: col, emissive: new T.Color(col).multiplyScalar(kind === "ave" ? .35 : .5) }));
    if (kind === "pater" || kind === "bead") m.scale.setScalar(1.6); if (kind === "bread") m.scale.set(1.4, .7, 1); scene.add(m);
    return Object.assign({ br, s, lat: o.lat || 0, y: o.y || .8, kind, id: o.id, m, t: rnd() * 6, col: new T.Color(col) }, o);
  }
  function updatePickups(dt) {
    for (const p of pickups) { if (p.taken) continue; p.t += dt; const w = wpos(p); const bob = Math.sin(p.t * 2.5) * .12;
      const far = Math.hypot(w.x - E.g.position.x, w.z - E.g.position.z); p.m.visible = far < 70;
      if (eq("crystal") && p.br === E.br && Math.abs(dS(p, E)) < 7) { p.s += Math.sign(dS(p, E)) * dt * 6; p.lat *= .9; }
      p.m.position.set(w.x, w.y + bob, w.z); p.m.rotation.y += dt * 2;
      if (far < 40 && rnd() < dt * 12) { const c = p.col; FX.dot.add({ x: w.x, y: w.y + bob, z: w.z, vx: 0, vy: 0, vz: 0, life: .1, max: .1, s0: p.kind === "ave" ? .7 : 1.3, s1: .6, c0: [c.r, c.g, c.b], a: .55, r: 0, fin: .3, fo: 2 }); if (rnd() < .3) FX.holy(w.x, w.y + bob, w.z, 1, .5, [c.r, c.g, c.b]); }
      if (p.br === E.br && Math.abs(dS(p, E)) < .9 + Math.abs(p.lat) * .2 && Math.abs(E.y + .9 - p.y) < 1.4 && (Math.abs(p.lat) < 1 || Math.abs(E.lat - p.lat) < 1.2 || Math.abs(p.lat) < 2)) take(p);
    }
    pickups = pickups.filter((p) => !p.taken);
  }
  function take(p) {
    p.taken = 1; scene.remove(p.m); const w = wpos(p); FX.holy(w.x, w.y, w.z, 20, 2.5, [p.col.r, p.col.g, p.col.b]);
    if (p.kind === "ave") { if (!RS.has) { RS.aves++; sfx("pick"); return; } RS.aves++; sfx("pick"); gainFervor(3); if (RS.aves % 10 === 0) { RS.decades++; E.maxhp++; E.hp = Math.min(E.maxhp, E.hp + 2); sfx("bell"); goldFlash = .6; toast("A decade is complete. Gloria Patri. +1 heart · Holy Pulse grows", 3); } else toast(`Ave bead · ${RS.aves % 10}/10`, 1); }
    else if (p.kind === "flask") { E.flasks = Math.min(E.maxFl, E.flasks + 1); sfx("splash"); toast("Holy water +1", 1.2); }
    else if (p.kind === "bread") { E.hp = Math.min(E.maxhp, E.hp + 1); sfx("pick"); toast("Bread: +1 heart. “Give us this day our daily bread.”", 2); }
    else if (p.kind === "pater") { RS.pater++; RS.slots++; RS.ward = 1; sfx("bell"); goldFlash = .8; say([["", "A Pater bead — the great bead of the Our Father, strung between the decades."], ["", "Ward unlocked {ward}: a golden shield turns aside blows and fire. One more bead slot on your paternoster."]]); }
    else if (p.kind === "bead") { RS.owned.push(p.id); if (RS.eq.length < RS.slots) RS.eq.push(p.id); sfx("bell"); goldFlash = .5; toast(`${BEADS[p.id].name} — ${BEADS[p.id].desc}${RS.eq.includes(p.id) ? " (strung)" : " (open the rosary: {rosary})"}`, 4.5); }
  }

  // ---------------- encounters ----------------
  const AMB = (window.LEVEL && LEVEL.ambush) || null; // [level] the ambush of levels/*.js
  const amb = { on: 0, done: AMB ? 0 : 1, wave: 0, br: AMB ? AMB.br : "chapel", a: AMB ? AMB.a : 14, b: AMB ? AMB.b : 52, t: 0 };
  function arenaLock() { if (amb.on && !amb.done) return { br: amb.br, a: amb.a, b: amb.b }; return (window.BOSSES && BOSSES.lock) ? BOSSES.lock() : null; } // [bosses.js hook]
  function resetAmbush() { for (const e of foes) if (e.amb) { e.m.g.visible = false; if (e.torch) e.torch.visible = false; e.gone = 1; e.alive = 0; } foes = foes.filter((e) => !e.amb); amb.on = 0; amb.wave = 0; }
  const WAVES = [[["cultist", 50], ["cultist", 16]], [["firebrand", 50], ["hound", 16], ["hound", 48]], [["puglin", 50], ["imp", 18], ["cultist", 16]]];
  function updateAmbush(dt) {
    if (amb.done) return;
    if (!amb.on && E.br === amb.br && E.s > (AMB ? AMB.trig[0] : 24) && E.s < (AMB ? AMB.trig[1] : 40)) { amb.on = 1; amb.wave = 0; amb.t = 0; say([["CULTIST", "The bell of St Lucy will not ring for Easter. Nor will you."]], 1); sfx("boom", .6); }
    if (!amb.on) return; amb.t += dt;
    for (const s of [amb.a, amb.b]) { const w = wpos({ br: amb.br, s }); const tt = W3.tan(W3.BR[amb.br], s); for (let i = 0; i < 3; i++) { const l = (rnd() - .5) * 5; if (rnd() < dt * 30) FX.fire(w.x - tt[1] * l, w.gy, w.z + tt[0] * l, 1.1); } if (rnd() < dt * 8) FX.puff(w.x, w.gy + 1.5, w.z, { s: 1.4, life: 4 }); }
    const alive = foes.filter((e) => e.amb && e.alive).length;
    if (alive === 0 && amb.t > 1.5) {
      const WV = AMB && AMB.waves || WAVES; if (amb.wave < WV.length) { for (const [k, s] of WV[amb.wave]) { const e = spawn(k, amb.br, s); e.amb = 1; e.active = 1; if (e.st === "idle") e.st = k === "imp" ? "hover" : k === "hound" ? "prowl" : k === "puglin" ? "walk" : "chase"; const w = wpos(e); FX.puff(w.x, w.y + 1, w.z, { s: 2, life: 2 }); } amb.wave++; amb.t = 0; }
      else { amb.done = 1; amb.on = 0; sfx("bell"); toast("The square is quiet. Something gleams on the chapel steps.", 3); if (AMB && AMB.reward) { for (const r of AMB.reward) pickups.push(mkPickup(r.br, r.s, r.kind, Object.assign({}, r.id ? { id: r.id } : {}, r.lat != null ? { lat: r.lat } : {}))); if (AMB.checkpoint) checkpoint = Object.assign({}, AMB.checkpoint); } else { pickups.push(mkPickup("chapel", 33, "pater", { lat: -1 })); pickups.push(mkPickup("chapel", 36, "bead", { id: "crystal", lat: -1 })); checkpoint = { br: "chapel", s: 33 }; } }
    }
  }
  let bossOn = 0, bossDoneF = 0;
  function updateBoss() {
    const BZ = (window.LEVEL && LEVEL.boss) || { br: "ring", kind: "boss", ahead: 45 }; if (!bossOn && !bossDoneF && E.br === BZ.br) { bossOn = 1; W3.BR[BZ.br].lock = 1; boss = spawn(BZ.kind, BZ.br, E.s + BZ.ahead); boss.active = 1; say([["MALACODA", "Holy Thursday, and you come to my fire with prayer beads?"], ["MALACODA", "I am Malacoda, chief of the Malebranche. Your village is kindling. So are you."]], 1); }
  }
  function resetBoss() { if (!boss) return; boss.hp = boss.max; boss.phase = 1; boss.st = "walk"; boss.s = E.s + 45; wrapS(boss); boss.y = 0; for (const e of foes) if (e.type === "imp" && e.br === "ring") { e.alive = 0; e.gone = 1; e.m.g.visible = false; } }
  function bossDone() { bossOn = 0; bossDoneF = 1; if (window.SAVE) SAVE.setFlag("boss.malacoda.done"); W3.BR[(window.LEVEL && LEVEL.boss && LEVEL.boss.br) || "ring"].lock = 0; toast("Malacoda is cast down. The pyre gutters. East, the sky pales…", 4); sfx("bell"); dawnT = 1; checkpoint = { br: E.br, s: E.s, name: "the burnt-out pyre" }; }
  let dawnT = 0, dawn = 0;

  // ---------------- dialogue / toast ----------------
  function toast(s, t = 2) { if (!s) return; toastS = s; toastT = t; }
  const hintLines = (raw) => raw.map((L) => L[1] && L[1].indexOf("{") >= 0 ? [L[0], IN.hint(L[1])].concat(L.slice(2)) : L);
  function say(lines, auto) { dlg = { lines: hintLines(lines), raw: lines, i: 0, n: 0, auto }; } // [controls] {tokens} -> device glyphs (re-done live on device change)
  addEventListener("inputdevice", () => { if (dlg && dlg.raw) { dlg.lines = hintLines(dlg.raw); dlg.n = Math.min(dlg.n, dlg.lines[dlg.i][1].length); } });
  function updateDlg(dt, I) { if (!dlg) return; const L = dlg.lines[dlg.i]; dlg.n = Math.min(L[1].length, dlg.n + dt * 55);
    if ((I.jmpP || I.atkP || I.okP) && dlg.n > 3) { if (dlg.n < L[1].length) dlg.n = L[1].length; else { dlg.i++; dlg.n = 0; if (dlg.i >= dlg.lines.length) { const cb = dlg.cb; dlg = null; cb && cb(); } } } }

  // ---------------- rosary menu ----------------
  let msel = 0;
  function openMenu(v) { menuOpen = v; $("rosary").hidden = !v; MUS.duck = v ? .4 : 1; if (v) drawMenu(); }
  function drawMenu() {
    const c = $("rcv"), g = c.getContext("2d"), W = c.width, H = c.height; g.clearRect(0, 0, W, H);
    const cx = W / 2, cy = H * .42, r = Math.min(W, H) * .3;
    // the loop: 50 Aves in five decades, Pater beads between, special beads in slots
    const total = 55; const pts = []; for (let i = 0; i < total; i++) { const a = Math.PI / 2 + (i + .5) / total * Math.PI * 2; pts.push([cx + Math.cos(a) * r, cy + Math.sin(a) * r * .92]); }
    g.strokeStyle = "#7a6248"; g.lineWidth = 2; g.beginPath(); pts.forEach(([x, y], i) => i ? g.lineTo(x, y) : g.moveTo(x, y)); g.closePath(); g.stroke();
    let ave = 0, slot = 0;
    for (let i = 0; i < total; i++) { const [x, y] = pts[i]; const isP = i % 11 === 10;
      if (isP) { const sid = RS.eq[slot], open = slot < RS.slots; slot++; g.beginPath(); g.arc(x, y, 10, 0, 7); g.fillStyle = sid ? BEADS[sid].col : open ? "rgba(255,220,140,.14)" : "#2a2228"; g.fill(); g.strokeStyle = open ? "#e8c060" : "#4a3a3a"; g.lineWidth = 2; g.stroke(); if (sid) { g.fillStyle = "rgba(255,255,255,.5)"; g.beginPath(); g.arc(x - 3, y - 3, 3, 0, 7); g.fill(); } }
      else { const lit = ave < RS.aves; ave++; g.beginPath(); g.arc(x, y, 5, 0, 7); g.fillStyle = lit ? "#f4ecdc" : "#3a3236"; g.fill(); if (lit) { g.fillStyle = "rgba(255,255,255,.6)"; g.beginPath(); g.arc(x - 1.5, y - 1.5, 1.5, 0, 7); g.fill(); } } }
    // pendant + crucifix
    g.strokeStyle = "#7a6248"; g.beginPath(); g.moveTo(cx, cy + r * .92); g.lineTo(cx, cy + r * .92 + 60); g.stroke();
    g.fillStyle = "#c89a4a"; g.fillRect(cx - 3, cy + r * .92 + 52, 6, 46); g.fillRect(cx - 15, cy + r * .92 + 64, 30, 6);
    g.fillStyle = "#e8dcc0"; g.font = "600 22px Georgia, serif"; g.textAlign = "center"; g.fillText("The Paternoster", cx, 34);
    g.font = "15px Georgia, serif"; g.fillStyle = "#bfae94"; g.fillText(`Aves ${RS.aves} · Decades ${RS.decades} · Bead slots ${RS.slots}`, cx, 58);
    // list
    const L = $("rlist"); L.innerHTML = "";
    const gl = IN.glyph; const abil = [["Holy Pulse", gl("pulse"), "25 fervor", `A ring of light strikes all near you (${2 + RS.decades + (eq("jet") ? 1 : 0)} dmg).`, RS.has], ["Ward", gl("ward"), "20 fervor", `A golden shield for ${eq("coral") ? 6 : 3}s; turns fire back on the thrower.`, RS.ward], ["St Michael", gl("mic"), "100 fervor", "Smite every foe in sight.", 1], ["Prayer", "hold " + gl("pry"), "30 fervor", "Kneel and heal 2 hearts.", 1]];
    const h = (t) => { const d = document.createElement("div"); d.className = "rh"; d.textContent = t; L.appendChild(d); };
    h(IN.device === "touch" ? "Beads (tap to string / unstring)" : IN.hint("Beads ({ok} to string / unstring · {rosary} to close)"));
    if (!RS.owned.length) { const d = document.createElement("div"); d.className = "rb dim"; d.textContent = "No special beads yet. Some lie off the main way."; L.appendChild(d); }
    RS.owned.forEach((id, i) => { const d = document.createElement("div"); d.className = "rb" + (i === msel ? " sel" : "") + (eq(id) ? " on" : ""); d.innerHTML = `<span class="dotb" style="background:${BEADS[id].col}"></span><b>${BEADS[id].name}</b>${eq(id) ? " <i>strung</i>" : ""}<br><small>${BEADS[id].desc}</small>`; d.onclick = () => { msel = i; toggleBead(); }; L.appendChild(d); });
    h("Prayers"); for (const [n, k, c, ds, ok] of abil) { const d = document.createElement("div"); d.className = "rb" + (ok ? "" : " dim"); d.innerHTML = `<b>${n}</b> <kbd>${k}</kbd> <small>${c}</small><br><small>${ok ? ds : "Locked: find a Pater bead."}</small>`; L.appendChild(d); }
  }
  function toggleBead() { const id = RS.owned[msel]; if (!id) return; if (eq(id)) RS.eq = RS.eq.filter((x) => x !== id); else if (RS.eq.length < RS.slots) RS.eq.push(id); else { toast("All bead slots are full", 1.2); } sfx("pick"); drawMenu(); }
  function menuInput(I) { if (I.menuP || I.escP) { openMenu(false); return; } if (I.dP || I.rP) { msel = Math.min(RS.owned.length - 1, msel + 1); drawMenu(); } if (I.uP || I.lP) { msel = Math.max(0, msel - 1); drawMenu(); } if (I.okP || I.atkP || I.jmpP) toggleBead(); }

  // ---------------- level population ----------------
  function populate() {
    const LV = window.LEVEL;
    if (LV && LV.spawns) { // data-driven level (game/v3/levels/*.js)
      const at = (br, s) => typeof s === "string" && s.endsWith("%") ? Math.round(W3.BR[br].len * parseFloat(s) / 100) : s;
      for (const br in LV.spawns) for (const k in LV.spawns[br]) for (const s of LV.spawns[br][k]) spawn(k, br, at(br, s));
      for (const br in LV.pickups || {}) for (const k in LV.pickups[br]) for (const s of LV.pickups[br][k]) pickups.push(mkPickup(br, at(br, s), k));
      for (const b of LV.beads || []) { const o = { id: b.id }; if (b.lat != null) o.lat = b.lat; if (b.y != null) o.y = b.y; pickups.push(mkPickup(b.br, b.s, "bead", o)); }
      for (const sh of LV.shrines || []) shrines.push({ br: sh.br, s: at(sh.br, sh.s), name: sh.name });
      for (const sh of shrines) if (W3.BR[sh.br]) buildShrine(sh);
      for (const n of LV.npcs || []) { const m = mkHuman(n.key, n.h || 1.75); if (n.kneel) m.anim.play("Fixing_Kneeling", { speed: 0, at: .18 }); else m.anim.play(n.anim || "Idle_Loop"); npcs.push({ m, br: n.br, s: n.s, lat: n.lat || 0, f: n.f || 1, kneel: n.kneel ? 1 : 0 }); }
      return;
    }
    const S = (k, br, list) => list.forEach((s) => spawn(k, br, s));
    S("cultist", "road", [30, 94, 128]); S("hound", "road", [50, 54]); S("firebrand", "road", [74]); S("imp", "road", [112]);
    S("cultist", "lane", [14, 62]); S("firebrand", "lane", [32]); S("imp", "lane", [48]); S("puglin", "lane", [78]); S("hound", "lane", [96, 99]);
    S("hound", "orchard", [16, 19]); S("imp", "orchard", [36, 86]); S("puglin", "orchard", [58]); S("cultist", "orchard", [74]);
    S("cultist", "chapel", [72]); S("imp", "chapel", [86]); S("firebrand", "chapel", [98]);
    S("imp", "ridge", [16, 34, 64]); S("firebrand", "ridge", [52]); S("cultist", "ridge", [80]);
    S("puglin", "hollow", [22]); S("hound", "hollow", [40, 43]); S("cultist", "hollow", [62]); S("imp", "hollow", [80]); S("firebrand", "hollow", [92]);
    const P = (br, list, kind = "ave", o) => list.forEach((s) => pickups.push(mkPickup(br, s, kind, o)));
    P("road", [16, 38, 62, 88, 116, 138]); P("road", [100], "flask");
    P("lane", [22, 44, 70, 106]); P("lane", [56], "bread"); pickups.push(mkPickup("lane", 88, "bead", { id: "coral", lat: -1.4 }));
    P("orchard", [8, 28, 44, 66, 84, 96]); P("orchard", [70], "flask"); pickups.push(mkPickup("orchard", 50, "bead", { id: "amber", lat: -1.2 }));
    P("chapel", [60, 80, 102]); P("chapel", [10], "flask");
    P("ridge", [10, 28, 58, 74, 88]); pickups.push(mkPickup("ridge", 47, "bead", { id: "jet", y: 1.4 }));
    P("hollow", [10, 30, 56, 70, 96]); P("hollow", [50], "bread"); pickups.push(mkPickup("hollow", 46, "bead", { id: "bone", lat: -1.3 }));
    P("gate", [20], "flask"); P("gate", [24], "bread");
    shrines.push({ br: "road", s: 5, name: "the wayside cross" }, { br: "road", s: Math.round(W3.BR.road.len * .55), name: "the smithy shrine" }, { br: "lane", s: 8, name: "the smiths' Madonna" }, { br: "orchard", s: 8, name: "the orchard cross" },
      { br: "chapel", s: 8, name: "St Lucy's door" }, { br: "ridge", s: 8, name: "the gallows cross" }, { br: "hollow", s: 8, name: "the hermit's cross" }, { br: "gate", s: 12, name: "the pyre gate" });
    for (const sh of shrines) if (W3.BR[sh.br]) buildShrine(sh);
    // the widow at the wayside cross
    const wd = mkHuman("widow", 1.7); wd.anim.play("Fixing_Kneeling", { speed: 0, at: .18 }); npcs.push({ m: wd, br: "road", s: 6.2, lat: -2.2, f: -1, kneel: 1 });
  }
  function buildShrine(sh) {
    // wayside cross set BEHIND the road (away from camera) so nothing stands between you and the action;
    // it casts no shadow onto the path (that dark wedge in front of the crosses is gone)
    const ra = routePt({ br: sh.br, lat: 0 }, sh.s - .8, [0, 0, 0]), rb = routePt({ br: sh.br, lat: 0 }, sh.s + .8, [0, 0, 0]), cnx = -(rb[2] - ra[2]), cnz = rb[0] - ra[0]; // camera-side normal (as in updateCam)
    const w1 = wpos({ br: sh.br, s: sh.s, lat: 1 }), w0 = wpos({ br: sh.br, s: sh.s, lat: 0 }), camSide = (w1.x - w0.x) * cnx + (w1.z - w0.z) * cnz > 0 ? 1 : -1;
    const w = wpos({ br: sh.br, s: sh.s, lat: -2.3 * camSide }), g = new T.Group();
    const wood = V.propMat("wood", 0x4a2e1a), stone = new T.MeshStandardMaterial({ color: 0x8a8378, roughness: .92 }), iron = V.propMat("steel", 0x2a2624, { r: .6 });
    const b1 = new T.Mesh(new T.BoxGeometry(1.1, .22, 1.1), stone); b1.position.y = .11;
    const b2 = new T.Mesh(new T.BoxGeometry(.75, .22, .75), stone); b2.position.y = .33;
    const post = new T.Mesh(new T.BoxGeometry(.15, 3.0, .15), wood); post.position.y = 1.9;
    const arm = new T.Mesh(new T.BoxGeometry(1.15, .14, .14), wood); arm.position.y = 2.75;
    const roofL = new T.Mesh(new T.BoxGeometry(.5, .04, .34), wood); roofL.position.set(-.2, 3.42, 0); roofL.rotation.z = .55;
    const roofR = roofL.clone(); roofR.position.x = .2; roofR.rotation.z = -.55;
    // small carved corpus
    const skin = new T.MeshStandardMaterial({ color: 0xc9b089, roughness: .7 });
    const torso = new T.Mesh(new T.BoxGeometry(.13, .42, .07), skin); torso.position.set(0, 2.5, .1);
    const arms = new T.Mesh(new T.BoxGeometry(.8, .05, .05), skin); arms.position.set(0, 2.72, .1);
    const head = new T.Mesh(new T.SphereGeometry(.06, 8, 6), skin); head.position.set(0, 2.8, .12);
    // lantern on an iron bracket, glass glows when the shrine is lit
    const brk = new T.Mesh(new T.BoxGeometry(.04, .04, .32), iron); brk.position.set(0, 1.55, .22);
    const cage = new T.Mesh(new T.CylinderGeometry(.09, .11, .24, 6), iron); cage.position.set(0, 1.4, .36);
    const lamp = new T.Mesh(new T.CylinderGeometry(.07, .08, .18, 6), new T.MeshStandardMaterial({ color: 0x3a2a14, roughness: .8, emissive: 0x000000 })); lamp.position.set(0, 1.4, .36);
    const cap = new T.Mesh(new T.ConeGeometry(.12, .12, 6), iron); cap.position.set(0, 1.58, .36);
    g.add(b1, b2, post, arm, roofL, roofR, torso, arms, head, brk, cage, lamp, cap);
    g.traverse((o) => { if (o.isMesh) { o.castShadow = false; o.receiveShadow = true; } });
    g.position.set(w.x, w.gy, w.z); g.rotation.y = Math.atan2(w.tx, w.tz) + Math.PI / 2 + (camSide > 0 ? Math.PI : 0); scene.add(g); // corpus and lantern face the camera
    g.updateMatrixWorld(true); const lp = new T.Vector3(); lamp.getWorldPosition(lp);
    sh.g = g; sh.lamp = lamp; sh.w = w; sh.fl = FX.flame(lp.x, lp.y - .05, lp.z, .07, .14, 1.1, { on: 0, cull: 60 }); sh.lit = 0;
  }
  let shrineMusT = 0; // [AUDIO r4] praying at a wayside cross plays the angelic "shrine" cue for at least 10 s, and holds while you linger within 6 m
  function updateShrines(dt) {
    shrineMusT = Math.max(0, shrineMusT - dt); if (shrineMusT > 0 && checkpoint && E.br === checkpoint.br && Math.abs(E.s - checkpoint.s) < 6) shrineMusT = Math.max(shrineMusT, 3);
    for (const s of shrines) { if (!s.w) continue; const w = s.w; if (!s.lit && rnd() < dt * 2) FX.holy(w.x, w.gy + 2.6, w.z, 1, .35);
      if (s.lit && rnd() < dt * 4) FX.add.add({ x: w.x, y: w.gy + .9, z: w.z, vx: 0, vy: .3, vz: 0, life: .5, max: .5, s0: .5, s1: .2, c0: [1, .85, .5], c1: [1, .6, .2], a: .5, r: 0, fin: .1 });
      if (E.br === s.br && Math.abs(E.s - s.s) < 2.2 && (!checkpoint || checkpoint.br !== s.br || checkpoint.s !== s.s)) {
        checkpoint = { br: s.br, s: s.s, name: s.name }; for (const o of shrines) if (o.fl) o.fl.on = o === s || o.lit ? 1 : 0; s.lit = 1; s.fl.on = 1; s.lamp.material.emissive.setHex(0xffa040);
        E.flasks = E.maxFl; E.hp = Math.max(E.hp, Math.min(E.maxhp, E.hp + 1)); sfx("bell"); shrineMusT = 10; toast(`Checkpoint — you pray at ${s.name}. Holy water refilled.`, 2.6); FX.holy(w.x, w.gy + 1.5, w.z, 30, 2); goldFlash = .35; } }
    for (const n of npcs) { const w = wpos(n); n.m.g.position.set(w.x, w.y, w.z); face(n.m.g, w, n.f, -.6, 1); n.m.anim.update(dt); if (n.kneel) V.prayHands(n.m.inst, n.m.k); }
  }

  // ---------------- fires & lights ----------------
  // shader flames for every fire in the world: burning houses burn along the ridge, the eaves and out of every window
  let flamesReady = 0;
  function registerFlames() { if (flamesReady) return; flamesReady = 1;
    for (const f of W3.fires) {
      if (f.kind === "big") { FX.flame(f.x, f.y - .3 * f.s, f.z, 1.5 * f.s, 2.6 * f.s, 1.15); FX.flame(f.x + .4, f.y - .2, f.z - .3, 1.0 * f.s, 1.9 * f.s, 1); }
      else if (f.kind === "fire") { FX.flame(f.x, f.y - .15, f.z, 1.0 * f.s + .2, 1.6 * f.s + .3, 1.1); }
      else if (f.kind === "lamp") FX.flame(f.x, f.y - .12, f.z, .1, .2, 1.2, { cull: 45 });
      else if (f.kind === "candle") FX.flame(f.x, f.y - .06, f.z, .06, .13, 1.2, { cull: 35 });
    }
    // roof fires: three layered sheets per ridge point (back sheet, body, front tongues), eave licks along both long sides
    for (const h of W3.burnHouses || []) { const top = h.rt, mob = window.V3MOBILE, fx = h.fx || 0, fz = h.fz || 1, r0 = h.ridge[0], r1 = h.ridge[h.ridge.length - 1];
      h.ridge.forEach(([x, z], i) => { const e = i === 0 || i === h.ridge.length - 1;
        if (!mob) FX.flame(x - fx * .5, top - 1.6, z - fz * .5, e ? 3 : 4.2, e ? 4.5 : 6.5 + rnd() * 2, .75, { lean: .6, grow: .4 });
        FX.flame(x, top - 1.1, z, e ? 2.2 : 3, e ? 3.2 : 4.6 + rnd() * 1.6, 1.1, { lean: .5, grow: .32 });
        if (!e || !mob) FX.flame(x + fx * .8 + (rnd() - .5) * .6, top - .8, z + fz * .8, 1.5 + rnd() * .5, 2.2 + rnd() * 1.5, 1.2, { lean: .45, grow: .45 }); });
      let ux = r1[0] - r0[0], uz = r1[1] - r0[1]; const L = Math.hypot(ux, uz) / .85 || 1; ux /= L * .85 || 1; uz /= L * .85 || 1; const ax = h.W >= h.D, half = (ax ? h.D : h.W) / 2 + .45, n = mob ? 3 : 6;
      for (const sd of [1, -1]) for (let k = 0; k < n; k++) { if (rnd() < .25) continue; const t = ((k + .5) / n - .5) * L * .95 + (rnd() - .5) * .5, x = h.x + ux * t - uz * sd * half, z = h.z + uz * t + ux * sd * half;
        FX.flame(x, h.top - .2, z, 1.2 + rnd() * .6, 2.2 + rnd() * 1.8, 1, { lean: .65, grow: .5 }); } }
    for (const wdw of W3.windows) if (wdw.burn && wdw.ox != null && rnd() < .7) FX.flame(wdw.ox, wdw.oy + .15, wdw.oz, .75 + rnd() * .3, 1.9 + rnd() * 1.2, 1.05, { cull: 70, lean: .25, grow: .4 });
  }
  function updateFires(dt) {
    const px = E.g.position.x, pz = E.g.position.z, cand = [];
    for (const f of W3.fires) { const d = Math.hypot(f.x - px, f.z - pz); if (d > 75) continue;
      if (f.kind === "big") { const s = f.s; if (rnd() < dt * 8 * s) FX.fire(f.x + (rnd() - .5) * 2 * s, f.y + 1.2 * s, f.z + (rnd() - .5) * 2 * s, s * .9); if (rnd() < dt * 3 * s) FX.fire(f.x + (rnd() - .5) * 2.5 * s, f.y + .6, f.z + (rnd() - .5) * 2.5 * s, s); if (rnd() < dt * 7 * (f.smoke || 1)) FX.puff(f.x, f.y + 1.5 * s, f.z, { s: 2.2 * s, life: 7, vy: 2.2, c0: [.07, .06, .06], c1: [.25, .21, .22], a: .6 }); if (rnd() < dt * 10 * s) FX.ember(f.x, f.y + s, f.z, { vy: 2 }); }
      else if (f.kind === "fire") { if (rnd() < dt * 6 * f.s) FX.fire(f.x + (rnd() - .5) * f.s, f.y, f.z + (rnd() - .5) * f.s, f.s * 1.3); if (rnd() < dt * 4 * (f.smoke || .4)) FX.puff(f.x, f.y + .8, f.z, { s: f.s * 1.6, life: 5, vy: 1.4 }); if (rnd() < dt * 4) FX.ember(f.x, f.y + .3, f.z); }
      else if (f.kind === "chimney") { if (rnd() < dt * 2.5) FX.puff(f.x, f.y, f.z, { s: .9, life: 7, vy: .9, c0: [.3, .3, .34], c1: [.36, .36, .4], a: .3 }); }
      else if (f.kind === "lamp" || f.kind === "candle") { if (d < 35 && rnd() < dt * 3) FX.add.add({ x: f.x, y: f.y, z: f.z, vx: 0, vy: .25, vz: 0, life: .25, max: .25, s0: f.kind === "lamp" ? .55 : .3, s1: .15, c0: [1, .8, .45], c1: [1, .5, .2], a: .8, r: 0, fin: .1 }); }
      const pri = f.kind === "big" ? 36 * f.s : f.kind === "fire" ? 14 * f.s + 4 : f.kind === "lamp" ? 3 : f.kind === "candle" ? 2.2 : 0; if (pri) cand.push([d / (1 + pri * .08), f, pri]); }
    for (const e of foes) if (e.light && e.m.g.visible && e.alive) cand.push([Math.hypot(e.light.x - px, e.light.z - pz) * .8, { x: e.light.x, y: e.light.y + .3, z: e.light.z }, e.boss ? 40 : 7]);
    for (const l of FX.lights) cand.push([0, l, l.i * (1 - l.t / l.dur), l]);
    cand.sort((a, b) => a[0] - b[0]);
    for (let i = 0; i < PL.length; i++) { const L = PL[i], c = cand[i]; if (!c) { L.intensity = 0; continue; } const f = c[1]; L.position.set(f.x, f.y + .4, f.z);
      const fl = c[3] ? 1 : FX.flick ? FX.flick(i) : .82 + .18 * Math.sin(time * 17 + i * 3) * Math.sin(time * 7.3 + i); L.intensity = c[2] * fl * (c[3] ? 1 : 1.0); L.color.set(c[3] ? c[3].col : (f.kind === "candle" || f.kind === "lamp") ? 0xffb060 : 0xff6a20); L.distance = c[3] ? c[3].dist : f.kind === "big" ? 34 : 18; }
  }
  // ambient particles per area
  function ambient(dt) {
    const p = E.g.position, b = E.br;
    const fire = ["road", "lane", "chapel", "ring", "gate"].includes(b);
    if (fire && rnd() < dt * 26) FX.ember(p.x + (rnd() - .5) * 30, p.y + rnd() * 2, p.z + (rnd() - .5) * 30, { vy: 1 });
    if (rnd() < dt * (fire ? 40 : 14)) { const l = 5 + rnd() * 4; FX.smoke.add({ x: p.x + (rnd() - .5) * 34, y: p.y + 6 + rnd() * 4, z: p.z + (rnd() - .5) * 34, vx: .3, vy: -.6, vz: 0, life: l, max: l, s0: .07, s1: .05, c0: [.5, .48, .46], a: .8, r: rnd() * 6, vr: 2, wob: 1, ph: rnd() * 9, wind: .6, fin: .1, fo: 3 }); }
    if (b === "orchard" && rnd() < dt * 10) FX.dot.add({ x: p.x + (rnd() - .5) * 24, y: p.y + .5 + rnd() * 2, z: p.z + (rnd() - .5) * 24, vx: (rnd() - .5) * .5, vy: (rnd() - .5) * .3, vz: (rnd() - .5) * .5, life: 3, max: 3, s0: .12, s1: .12, c0: [.8, 1, .4], a: .9, r: 0, wob: 1, ph: rnd() * 9, fin: .3, fo: 1 });
    if (b === "hollow" && rnd() < dt * 10) FX.puff(p.x + (rnd() - .5) * 30, p.y - .2, p.z + (rnd() - .5) * 30, { s: 2.6, s0: .8, s1: 2.5, life: 7, vy: .05, c0: [.45, .47, .55], c1: [.4, .42, .5], a: .22, wind: .3 });
    if (b === "ridge" && rnd() < dt * 3) FX.puff(p.x + (rnd() - .5) * 30, p.y + 4 + rnd() * 3, p.z + (rnd() - .5) * 30, { s: 2.2, life: 8, vy: 0, c0: [.35, .36, .44], c1: [.3, .3, .38], a: .2, wind: 2 });
  }

  // ---------------- camera ----------------
  const camPos = new T.Vector3(), camLook = new T.Vector3(), _a = [0, 0, 0], _b = [0, 0, 0];
  function updateCam(dt) {
    let tx = 0, tz = 0; for (const k of [-7, -3.5, 0, 3.5, 7]) { const s = E.s + k; routePt(E, s - .8, _a); routePt(E, s + .8, _b); const dx = _b[0] - _a[0], dz = _b[2] - _a[2], l = Math.hypot(dx, dz) || 1, w = 1 - Math.abs(k) / 10; tx += dx / l * w; tz += dz / l * w; }
    const l = Math.hypot(tx, tz) || 1; tx /= l; tz /= l; const nx = -tz, nz = tx;
    const p = E.g.position, big = (bossOn ? 1 : 0) + (amb.on ? .5 : 0), dist = 15.5 + big * 3.5, hgt = 3.4 + big * 1.2;
    E.lead = lerp(E.lead || 0, E.f * 1.8, 1 - Math.exp(-dt * 1.5));
    const gy = W3.at(W3.BR[E.br], E.s, _a)[1];
    const want = new T.Vector3(p.x + nx * dist + tx * E.lead, gy + hgt + E.y * .35, p.z + nz * dist + tz * E.lead);
    want.y = Math.max(want.y, W3.groundH(want.x, want.z) + 1.4);
    const look = new T.Vector3(p.x + tx * E.lead, gy + 1.25 + E.y * .4, p.z + tz * E.lead);
    if (bossOn && boss) { const bp = boss.m.g.position; look.lerp(new T.Vector3(bp.x, bp.y + 2, bp.z), .18); }
    if (window.BOSSES && BOSSES.cam) BOSSES.cam(want, look, dt, nx, nz, tx, tz); // [bosses.js hook] boss framing / intro pull-back
    if (window.STORY && STORY.cam) STORY.cam(want, look, dt, nx, nz, tx, tz); // [story hook] church / scene framing
    if (window.MERCY && MERCY.cam) MERCY.cam(want, look, dt, nx, nz, tx, tz); // [mercy.js] execution cut-away
    const k = snapCam ? 1 : 1 - Math.exp(-dt * 3.2); camPos.lerp(want, k); camLook.lerp(look, snapCam ? 1 : 1 - Math.exp(-dt * 6)); snapCam = 0;
    const sh = shake * shake * .35; cam.position.set(camPos.x + (rnd() - .5) * sh, camPos.y + (rnd() - .5) * sh, camPos.z + (rnd() - .5) * sh); cam.lookAt(camLook);
    moon.position.set(p.x + MOONDIR.x * 60, p.y + MOONDIR.y * 60, p.z + MOONDIR.z * 60); moon.target.position.set(p.x, p.y, p.z);
    W3.cull(p.x, p.z, cam.position.x, cam.position.z); W3.sky.position.copy(cam.position); for (const m of W3.mtn) { m.position.x = cam.position.x * .6; m.position.z = (cam.position.z + 180) * .6; }
  }

  // ---------------- HUD ----------------
  function heart(g, x, y, s, fill) { g.beginPath(); g.moveTo(x, y + s * .3); g.bezierCurveTo(x, y, x - s * .5, y, x - s * .5, y + s * .3); g.bezierCurveTo(x - s * .5, y + s * .6, x, y + s * .8, x, y + s); g.bezierCurveTo(x, y + s * .8, x + s * .5, y + s * .6, x + s * .5, y + s * .3); g.bezierCurveTo(x + s * .5, y, x, y, x, y + s * .3); g.fillStyle = fill; g.fill(); g.strokeStyle = "#1a0a0a"; g.lineWidth = 2; g.stroke(); }
  function drawHUD() {
    const g = H2, dp = devicePixelRatio, W = hud.width / dp, Hh = hud.height / dp; g.setTransform(dp, 0, 0, dp, 0, 0); g.clearRect(0, 0, W, Hh);
    if (redFlash > 0) { g.fillStyle = `rgba(160,10,10,${redFlash * .35})`; g.fillRect(0, 0, W, Hh); }
    if (whiteFlash > 0) { g.fillStyle = `rgba(255,250,235,${whiteFlash * .8})`; g.fillRect(0, 0, W, Hh); }
    if (goldFlash > 0) { const gr = g.createRadialGradient(W / 2, Hh / 2, 0, W / 2, Hh / 2, W * .7); gr.addColorStop(0, `rgba(255,220,140,${goldFlash * .25})`); gr.addColorStop(1, "rgba(255,200,100,0)"); g.fillStyle = gr; g.fillRect(0, 0, W, Hh); }
    // vignette
    const vg = g.createRadialGradient(W / 2, Hh / 2, Hh * .35, W / 2, Hh / 2, W * .75); vg.addColorStop(0, "rgba(0,0,0,0)"); vg.addColorStop(1, "rgba(5,2,10,.55)"); g.fillStyle = vg; g.fillRect(0, 0, W, Hh);
    if (fadeIn > 0) { g.fillStyle = `rgba(0,0,0,${fadeIn})`; g.fillRect(0, 0, W, Hh); }
    if (E && E.dead && E.deadT > 1.5) { g.fillStyle = `rgba(0,0,0,${Math.min(1, (E.deadT - 1.5) / 1.5)})`; g.fillRect(0, 0, W, Hh); } // death: fade to black, then wake at the checkpoint
    if (window.MERCY && MERCY.hud) MERCY.hud(g, W, Hh); // [mercy.js] execution letterbox
    if (mode !== "play" || !E || (window.MERCY && MERCY.state.cut)) return; // the cut-away is clean: no HUD over it
    g.save(); g.translate(22, 20);
    for (let i = 0; i < E.maxhp; i++) heart(g, 12 + i * 26, 0, 22, i < E.hp ? "#c8202a" : "#3a2226");
    // fervor
    g.fillStyle = "rgba(0,0,0,.55)"; g.fillRect(0, 30, 220, 10); const fg = g.createLinearGradient(0, 0, 220, 0); fg.addColorStop(0, "#b07a20"); fg.addColorStop(1, "#ffe090"); g.fillStyle = fg; g.fillRect(0, 30, 220 * E.fervor / 100, 10);
    for (const c of [20, 25, 30]) { g.fillStyle = "rgba(255,255,255,.35)"; g.fillRect(220 * c / 100, 30, 1, 10); } g.strokeStyle = "#5a4020"; g.strokeRect(0, 30, 220, 10);
    if (E.fervor >= 100) { g.fillStyle = `rgba(255,240,200,${.5 + .5 * Math.sin(time * 6)})`; g.font = "600 12px Georgia"; g.fillText("St Michael ready — Q", 228, 40); }
    // flasks
    for (let i = 0; i < E.maxFl; i++) { g.fillStyle = i < E.flasks ? "#8cc8ff" : "#26303a"; g.beginPath(); g.ellipse(8 + i * 18, 60, 6, 8, 0, 0, 7); g.fill(); g.fillRect(5 + i * 18, 48, 6, 5); }
    // rosary
    if (RS.has) { g.translate(0, 82); g.strokeStyle = "#9a7a50"; g.lineWidth = 1.5; g.beginPath(); g.arc(14, 12, 12, 0, 7); g.stroke(); for (let i = 0; i < 10; i++) { const a = -Math.PI / 2 + i / 10 * 6.283; g.fillStyle = i < RS.aves % 10 ? "#f4ecdc" : "#3a3236"; g.beginPath(); g.arc(14 + Math.cos(a) * 12, 12 + Math.sin(a) * 12, 2.6, 0, 7); g.fill(); }
      RS.eq.forEach((id, i) => { g.fillStyle = BEADS[id].col; g.beginPath(); g.arc(38 + i * 14, 12, 5, 0, 7); g.fill(); });
      g.fillStyle = "#e8dcc0"; g.font = "12px Georgia"; g.fillText(`Decade ${RS.decades} · ${IN.glyph("menu")}`, 38 + RS.slots * 14, 16);
      const ab = [["R", "Pulse", 25, E.cdP], ["G", "Ward", 20, E.cdW]]; ab.forEach(([k, n, c, cd], i) => { const ok = E.fervor >= c && cd <= 0 && (k !== "G" || RS.ward); g.fillStyle = ok ? "rgba(255,220,140,.9)" : "rgba(160,140,120,.45)"; g.font = "600 12px Georgia"; g.fillText(`${IN.device === "touch" ? "" : "[" + IN.glyph(k === "G" ? "ward" : "pulse") + "] "}${n}${k === "G" && !RS.ward ? " (locked)" : ""}`, i * 86, 44); }); }
    g.restore();
    // floating words (prayers of the penitent, parries)
    for (let i = floats.length - 1; i >= 0; i--) { const f = floats[i]; f.t += 1 / 60; if (f.t > f.dur || !f.o || !f.o.m && f.o !== E) { floats.splice(i, 1); continue; }
      const g3 = (f.o === E ? E.g : f.o.m.g); if (!g3.parent) { floats.splice(i, 1); continue; } const v = new T.Vector3(g3.position.x, g3.position.y + (f.o.hh || 1.8) + .5 + f.t * .25, g3.position.z).project(cam); if (v.z > 1) continue;
      const x = (v.x * .5 + .5) * W, y = (-v.y * .5 + .5) * Hh; const a = Math.min(1, f.t * 4, (f.dur - f.t) * 2);
      g.globalAlpha = a; g.font = `italic ${f.size}px Georgia, serif`; g.textAlign = "center"; g.fillStyle = "rgba(0,0,0,.6)"; g.fillText(f.txt, x + 1, y + 1); g.fillStyle = f.col; g.fillText(f.txt, x, y); g.textAlign = "left"; g.globalAlpha = 1; }
    // area name
    if (areaT > 0) { const a = Math.min(1, areaT, (4.5 - areaT) * 2); g.globalAlpha = a; g.fillStyle = "#efe2c4"; g.font = "italic 30px Georgia, serif"; g.textAlign = "center"; g.fillText(areaName, W / 2, Hh * .2); g.fillStyle = "#c8a060"; g.fillRect(W / 2 - 90, Hh * .2 + 12, 180, 1); g.textAlign = "left"; g.globalAlpha = 1; }
    // toast
    if (toastT > 0) { const toastS2 = IN.hint(toastS); g.globalAlpha = Math.min(1, toastT * 2); g.font = "17px Georgia, serif"; g.textAlign = "center"; const tw = g.measureText(toastS2).width; g.fillStyle = "rgba(10,6,12,.7)"; g.fillRect(W / 2 - tw / 2 - 16, Hh * .76 - 22, tw + 32, 34); g.fillStyle = "#f2e6cc"; g.fillText(toastS2, W / 2, Hh * .76); g.textAlign = "left"; g.globalAlpha = 1; } // [controls] {tokens} follow the live device
    if (window.BOSSES && BOSSES.hud && BOSSES.hud(g, W, Hh)) {} /* [bosses.js hook] draws all boss bars + name cards */ else
    if (bossOn && boss) { const bw = Math.min(600, W * .6); g.fillStyle = "rgba(0,0,0,.6)"; g.fillRect(W / 2 - bw / 2, Hh - 54, bw, 12); g.fillStyle = "#a01818"; g.fillRect(W / 2 - bw / 2, Hh - 54, bw * Math.max(0, boss.hp) / boss.max, 12); g.strokeStyle = "#c8a060"; g.strokeRect(W / 2 - bw / 2, Hh - 54, bw, 12);
      g.fillStyle = "#efe2c4"; g.font = "italic 16px Georgia"; g.textAlign = "center"; g.fillText("Malacoda, chief of the Malebranche", W / 2, Hh - 62); g.textAlign = "left"; }
    if (window.STORY && STORY.hud) STORY.hud(g, W, Hh); // [story hook] cards, hold-prompts, dimming
    // dialogue
    if (dlg) { const L = dlg.lines[dlg.i]; const bw = Math.min(760, W - 40), x = W / 2 - bw / 2, y = Hh - 170; g.fillStyle = "rgba(12,8,14,.82)"; g.fillRect(x, y, bw, 108); g.strokeStyle = "#8a6a3a"; g.strokeRect(x + .5, y + .5, bw, 108);
      if (L[0]) { g.fillStyle = "#d8a850"; g.font = "600 14px Georgia"; g.fillText(L[0], x + 18, y + 24); } g.fillStyle = "#f2e6cc"; g.font = "18px Georgia"; wrap(g, L[1].slice(0, Math.floor(dlg.n)), x + 18, y + (L[0] ? 50 : 36), bw - 36, 24);
      if (dlg.n >= L[1].length) { g.fillStyle = `rgba(232,200,140,${.5 + .5 * Math.sin(time * 5)})`; g.fillText("▼", x + bw - 28, y + 96); } }
  }
  function wrap(g, s, x, y, w, lh) { const words = s.split(" "); let line = ""; for (const wd of words) { const t = line + wd + " "; if (g.measureText(t).width > w && line) { g.fillText(line, x, y); line = wd + " "; y += lh; } else line = t; } g.fillText(line, x, y); }

  // ---------------- main loop ----------------
  let last = performance.now(), introDone = 0;
  function frame(now) {
    requestAnimationFrame(frame);
    if (manual) return;
    if (window.QUAL) QUAL.frame(now - last);
    const dt = Math.min(.05, (now - last) / 1000); last = now; tick(dt);
  }
  let manual = 0;
  function tick(dt) {
    const I = readInput();
    if (mode === "title") { if (anyKey) startGame(); else MUS.cue("title"); MUS.update(dt); renderFrame(dt); drawHUD(); return; }
    if (mode !== "play") return;
    time += dt;
    if (menuOpen) { menuInput(I); MUS.update(dt); drawHUD(); return; }
    if (IN.paused) { IN.pauseInput(I); MUS.update(dt); return; } // [controls] pause menu (Esc / P · Start · ☰)
    if (I.pauseP) { IN.pause(true); return; }
    if (I.menuP && RS.has && !dlg) { openMenu(true); return; }
    updateDlg(dt, I);
    if (hitstop > 0) { hitstop -= dt; dt *= .1; }
    shake = Math.max(0, shake - dt * 2); redFlash = Math.max(0, redFlash - dt * 1.5); whiteFlash = Math.max(0, whiteFlash - dt * 1.2); goldFlash = Math.max(0, goldFlash - dt * 1.2); fadeIn = Math.max(0, fadeIn - dt * .8);
    areaT = Math.max(0, areaT - dt); toastT = Math.max(0, toastT - dt);
    { const s0 = E.st, t0 = E.t, q0 = E.queued, v0 = E.vy; updatePlayer(dt, I); consumeInput(s0, t0, q0, v0); } if (window.MERCY) MERCY.update(dt, I); /* [mercy.js] spare / execute */ updateFoes(dt); updateProjs(dt); updateHazards(dt); updatePickups(dt); updateShrines(dt); updateAmbush(dt); updateBoss(); if (window.BOSSES && BOSSES.update) BOSSES.update(dt); /* [bosses.js hook] */ if (window.STORY && STORY.update) STORY.update(dt, I); /* [story hook] */ updateFires(dt); ambient(dt);
    // music by situation
    const engaged = foes.filter((e) => e.alive && e.active && e.st !== "idle" && !e.boss && e.br === E.br && Math.abs(dS(e, E)) < 16).length;
    E.battleT = engaged >= 1 || amb.on ? 5 : Math.max(0, (E.battleT || 0) - dt);
    const zone = W3.BR[E.br].music;
    const bossMus = window.BOSSES && BOSSES.music ? BOSSES.music() : null; // [bosses.js hook]
    const storyMus = window.STORY && STORY.music ? STORY.music() : null; // [story hook] scripted scenes own the music ("" = silence)
    MUS.cue(E.dead ? "memory" : storyMus != null ? storyMus : bossMus ? bossMus : bossOn ? "boss_malacoda" : bossDoneF ? (E.br === "calvary" ? "dawn" : "victory") : E.battleT > 0 ? (amb.on ? "ambush" : "combat") : (amb.done && AMB && AMB.music && E.br === amb.br && E.s < (AMB.musicUntil || 50)) ? AMB.music : shrineMusT > 0 ? "shrine" : zone);
    MUS.update(dt); if (window.AUD) AUD.update(dt); // [AUDIO] fire crackle / wind / crows / bell / crickets
    // dawn
    if (dawnT) { const target = E.br === "calvary" ? .4 + .6 * clamp(E.s / W3.BR.calvary.len, 0, 1) : .35; dawn = lerp(dawn, target, dt * .3); W3.skyU.dawn.value = dawn;
      scene.fog.color.setRGB(lerp(.11, .55, dawn), lerp(.086, .42, dawn), lerp(.19, .42, dawn)); hemi.intensity = .7 + dawn * .6; hemi.color.setRGB(lerp(.42, 1, dawn), lerp(.47, .8, dawn), lerp(.72, .7, dawn)); moon.color.setRGB(lerp(.66, 1, dawn), lerp(.72, .78, dawn), lerp(1, .55, dawn)); }
    { const FZ = (window.LEVEL && LEVEL.finale) || { br: "calvary", fromEnd: 4 }; if (E.br === FZ.br && W3.BR[FZ.br] && E.s > W3.BR[FZ.br].len - FZ.fromEnd && !fin) finale(); } // [level] end-of-level trigger
    renderFrame(dt); drawHUD();
  }
  let skipR = 0;
  function renderFrame(dt) { if (!E) return; FX.update(dt); updateCam(dt); FX.flamesUpdate(dt, cam.position.x, cam.position.z, E.g.position.x, E.g.position.z); if (window.MATS) MATS.update(dt, E.g.position.x, E.g.position.z);
    if (!skipR) { if (window.QUAL) QUAL.preRender(cam, foes); R.render(scene, cam); if (window.QUAL) { QUAL.postRender(); QUAL.afterRender(); } } }
  function finale() { if (window.STORY && STORY.finale) { fin = 1; ctrl = 0; E.vs = 0; STORY.finale(); return; } // [story hook]
    fin = 1; ctrl = 0; E.vs = 0; E.st = "free"; E.f = 1; MUS.cue("dawn"); setTimeout(() => { E.anim.play("Fixing_Kneeling", { speed: 0, at: .18 }); }, 800);
    say([["ELIAS", "The fire is out. The bells of St Lucy were bound at last night's Gloria, as every year, until the Gloria of the Easter Vigil. Yet one rang in the dark, and no man's hand was on the rope."], ["ELIAS", "Today He goes to the Cross. On the third day He will rise. Let the valley rise with Him."]]);
    dlg.cb = () => { $("endc").hidden = false; $("endstats").textContent = `Foes laid low: ${E.kills} · Aves gathered: ${RS.aves} · Beads strung: ${RS.eq.map((b) => BEADS[b].name).join(", ") || "none"}`; }; }

  function startGame() {
    if (window.STORY && STORY.intercept && STORY.intercept()) { mode = "play"; $("title").hidden = true; MUS.kick(); return; } // [story hook] the church prologue comes first
    mode = "play"; $("title").hidden = true; ctrl = 1; fadeIn = 1; areaName = W3.BR.road.name; areaT = 4.5; MUS.cue("valley"); MUS.kick();
    setTimeout(() => { if (RS.has) return; ctrl = 1; say([["WIDOW AGNESE", "Elias! They came with torches at Compline, and the Malebranche came with them. They are burning the whole valley."], ["WIDOW AGNESE", "Take my husband's paternoster. Fifty Aves on a cord. Pray as you walk, and Our Lady will keep you."], ["", "Paternoster received. Holy Pulse {pulse}. Open the rosary with {rosary}. Gather Ave beads to complete decades; special beads strung on it grant graces."], ["", "{move} move · {jump} jump · {attack} strike (3-hit combo) · {heavy} heavy · {guard} guard · {roll} roll · {water} holy water · hold {pray} pray · Where the road forks, push {path} toward the way you want."]]);
      dlg.cb = () => { RS.has = 1; sfx("bell"); }; }, 900);
  }

  // ---------------- boot ----------------
  async function boot() {
    const st = (t) => { $("loadmsg").textContent = t; };
    try {
      st("Loading characters…"); await V.init("vchar/");
      st("Loading the valley…");
      const [env, man, imp, pug, wolf, ual2] = await Promise.all([load("v3/env.glb"), fetch("v3/env_manifest.json").then((r) => r.json()), load("v3/imp.glb"), load("v3/puglin.glb"), load("v3/wolf.glb"), load("v3/ual2.glb").catch(() => null)]);
      A.hclips = Object.assign({}, V.S.clips); if (ual2) for (const c of ual2.animations) if (!A.hclips[c.name]) A.hclips[c.name] = c;
      A.bclips = {}; for (const k in A.hclips) A.bclips[k] = stripClip(A.hclips[k]);
      A.imp = imp; A.puglin = pug; A.wolf = wolf; A.wolfClips = {}; for (const c of wolf.animations) A.wolfClips[c.name] = c;
      st("Raising houses and kindling fires…"); await new Promise((r) => setTimeout(r, 30));
      W3.build(scene, env, man); FX.init(scene); resize();
      if (window.CHURCH && CHURCH.build) CHURCH.build(scene, env); // [story hook] church of St Lucy (church.js)
      E = makePlayer(); populate(); registerFlames(); checkpoint = Object.assign({ br: "road", s: 3, name: "the road" }, window.LEVEL && LEVEL.start);
      updatePlayer(0, {}); snapCam = 1; updateCam(0);
      // warm up shaders — [anim] freeze fix: include hidden objects (church interior, cutscene props, pooled FX, foes not yet
      // active): R.compile skips invisible ones, so ~30 programs compiled on first sight instead (multi-frame hitches)
      { const hid = []; scene.traverse((o) => { if (!o.visible) { hid.push(o); o.visible = true; } });
        try { R.compile(scene, cam); } finally { for (const o of hid) o.visible = false; } }
      if (W3.warm) W3.warm(R, scene, cam); // [world r5] also build shadow programs, textures and geometry for the whole valley at load (first-sight freezes)
      mode = "title"; $("loading").hidden = true; $("title").hidden = false; anyKey = 0;
      // [bosses.js hook] internal API for game/v3/bosses.js (loaded after this file)
      window.V3API = { T, scene, cam, A, KIND, FX, MUS, PRAYERS, spawn, baseFoe, mkHuman, mkBeast, foeLook, destroyFoe, wpos, dS, boneW, hurtPlayer, hitFoe, sfx, toast, floatText, explode, gainFervor, enterBranch,
        say(lines, cb) { say(lines); if (dlg) dlg.cb = cb || null; }, get E() { return E; }, get foes() { return foes; }, get hazards() { return hazards; }, get projs() { return projs; }, get time() { return time; }, get mode() { return mode; },
        get dlg() { return dlg; }, get bossOn() { return bossOn; }, get boss() { return boss; },
        get shake() { return shake; }, set shake(v) { shake = v; }, get hitstop() { return hitstop; }, set hitstop(v) { hitstop = v; },
        get redFlash() { return redFlash; }, set redFlash(v) { redFlash = v; }, get whiteFlash() { return whiteFlash; }, set whiteFlash(v) { whiteFlash = v; }, get goldFlash() { return goldFlash; }, set goldFlash(v) { goldFlash = v; },
        get ctrl() { return ctrl; }, set ctrl(v) { ctrl = v; }, get checkpoint() { return checkpoint; }, set checkpoint(v) { checkpoint = v; },
        get hasSword() { return E.hasSword; }, set hasSword(v) { setSword(v); }, // [core] sword gating: church.js sets this at Tomas's "Take it"
        get snapCam() { return snapCam; }, set snapCam(v) { snapCam = v; }, get camPos() { return camPos; }, get camLook() { return camLook; }, routePt, moveAlong, killFoe, gainFervor2: gainFervor, get level() { return window.LEVEL; } };
      // [story hook] extra internals for church.js / story.js
      window.V3S = { startGame, mkPickup, RS, amb, npcs, hemi, moon, ambL, PL, MOONDIR, face, get fadeIn() { return fadeIn; }, set fadeIn(v) { fadeIn = v; }, set snapCam(v) { snapCam = v; }, get fin() { return fin; }, set fin(v) { fin = v; }, get pickups() { return pickups; }, get came() { return came; }, set came(v) { came = v; }, get areaT() { return areaT; }, set areaT(v) { areaT = v; }, set areaName(v) { areaName = v; }, get dawnT() { return dawnT; }, get bossDoneF() { return bossDoneF; } };
      window.V3DBG = { E, get foes() { return foes; }, RS, W3, scene, cam, R, FX, BEADS, amb, MUS, SWQ, pickups,
        tp(br, s) { E.br = br; E.s = s; E.lat = 0; snapCam = 1; enterBranch(W3.BR[br]); }, god() { E.maxhp = 99; E.hp = 99; }, fervor() { E.fervor = 100; }, give(id) { RS.owned.push(id); RS.eq.push(id); },
        start() { anyKey = 1; }, key, run(sec, keys = {}, nr) { manual = 1; Object.assign(key, keys); const n = Math.max(1, Math.round(sec * 60)); skipR = 1; for (let i = 0; i < n; i++) { if (i === n - 1 && !nr) skipR = 0; tick(1 / 60); } skipR = 0; for (const k in keys) key[k] = 0; }, auto() { manual = 0; last = performance.now(); },
        get bossOn() { return bossOn; }, get dawn() { return dawn; }, skip() { dlg = null; RS.has = 1; }, sword(v = 1) { setSword(v); }, die() { E.inv = 0; E.st = "free"; E.wardT = 0; hurtPlayer(99, E.f, 1); }, menu: openMenu, say, toast, get boss() { return boss; }, set ctrl(v) { ctrl = v; }, sfx };
    } catch (e) { console.error(e); st("Failed to load: " + e.message); }
    requestAnimationFrame(frame);
  }
  boot();
})();
