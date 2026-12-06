// MERCY 2.5D — the village church of St Lucy at Valcorvo (Prologue: "The Vigil").
// A Romanesque nave seen in cut-away: an open floor (no pews), a north arcade of round columns with painted
// voussoirs, a frescoed aisle wall, a triumphal arch with the painted cross hanging in it, a raised chancel with
// apse and altar (no tabernacle: the Sacrament is reserved in a wall aumbry with its lamp), and a side altar of
// Our Lady with the candle tree. Built as its own path branch ("church") far outside the valley terrain.
(function () {
  "use strict";
  const T = THREE, G = () => window.V3API, X = () => window.V3S, ST = () => window.STORY;
  const clamp = (v, a, b) => Math.max(a, Math.min(b, v)), lerp = (a, b, t) => a + (b - a) * t, sstep = (a, b, x) => { const t = clamp((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t); };
  const CX = 0, CZ = 160, LEN = 29.6; // nave axis runs +x from the west door (s=0) to the chancel step
  const CH = window.CHURCH = { CX, CZ, LEN, flags: {}, cands: [], fires: [], shafts: [], panes: [], rays: 0, raysT: 0, dark: 0, darkT: 0, yaw: 0, yawT: null, doorK: 0, doorT: 0 };
  const P = (x, y, z) => new T.Vector3(CX + x, y, CZ + z);

  // ---------------- textures ----------------
  function ctex(w, h, draw, o = {}) { const c = document.createElement("canvas"); c.width = w; c.height = h; const g = c.getContext("2d"); draw(g, w, h); const t = new T.CanvasTexture(c); t.colorSpace = T.SRGBColorSpace; t.anisotropy = 8; if (o.rep) { t.wrapS = t.wrapT = T.RepeatWrapping; t.repeat.set(o.rep[0], o.rep[1]); } return t; }
  const rnd = Math.random;
  function speckle(g, w, h, n, a) { for (let i = 0; i < n; i++) { g.fillStyle = `rgba(${rnd() < .5 ? "40,30,20" : "255,245,225"},${a * rnd()})`; g.fillRect(rnd() * w, rnd() * h, 1 + rnd() * 3, 1 + rnd() * 3); } }
  function star(g, x, y, r, col) { g.fillStyle = col; g.beginPath(); for (let i = 0; i < 16; i++) { const a = i / 16 * Math.PI * 2, rr = i % 2 ? r * .42 : r; g.lineTo(x + Math.cos(a) * rr, y + Math.sin(a) * rr); } g.fill(); }
  function drapery(g, x0, x1, y0, y1, c1, c2) { // painted curtain dado
    g.fillStyle = c1; g.fillRect(x0, y0, x1 - x0, y1 - y0); const n = Math.max(2, Math.round((x1 - x0) / 14));
    for (let i = 0; i < n; i++) { const x = x0 + (i + .5) * (x1 - x0) / n; const gr = g.createLinearGradient(x - 7, 0, x + 7, 0); gr.addColorStop(0, "rgba(0,0,0,0)"); gr.addColorStop(.5, c2); gr.addColorStop(1, "rgba(0,0,0,0)"); g.fillStyle = gr; g.fillRect(x - 7, y0 + 4, 14, y1 - y0 - 4); }
    g.fillStyle = "#e8d8b0"; for (let x = x0; x < x1; x += 10) { g.beginPath(); g.arc(x + 5, y0, 5, 0, Math.PI); g.fill(); } g.fillStyle = "#c8a040"; g.fillRect(x0, y0 - 2, x1 - x0, 2); }
  function saint(g, cx, base, h, o) { // a standing saint, Byzantine-Italian manner: halo, mantle, name in Latin capitals
    const hw = h * .2; g.save();
    if (o.wings) { g.fillStyle = "#d8a850"; for (const sd of [-1, 1]) { g.beginPath(); g.moveTo(cx + sd * hw * .3, base - h * .78); g.quadraticCurveTo(cx + sd * hw * 2.2, base - h * 1.0, cx + sd * hw * 1.4, base - h * .3); g.lineTo(cx + sd * hw * .5, base - h * .5); g.fill(); } }
    g.fillStyle = o.robe; g.beginPath(); g.moveTo(cx - hw * .55, base - h * .78); g.lineTo(cx + hw * .55, base - h * .78); g.lineTo(cx + hw, base); g.lineTo(cx - hw, base); g.fill();
    g.fillStyle = o.mantle || o.robe; g.beginPath(); g.moveTo(cx - hw * .6, base - h * .8); g.quadraticCurveTo(cx - hw * 1.2, base - h * .4, cx - hw * .9, base - h * .05); g.lineTo(cx - hw * .1, base - h * .2); g.quadraticCurveTo(cx + hw * .2, base - h * .55, cx + hw * .6, base - h * .8); g.fill();
    g.strokeStyle = "rgba(20,10,5,.5)"; g.lineWidth = 1; for (let i = -2; i <= 2; i++) { g.beginPath(); g.moveTo(cx + i * hw * .2, base - h * .7); g.lineTo(cx + i * hw * .35, base - 2); g.stroke(); }
    g.fillStyle = "#e0b850"; g.beginPath(); g.arc(cx, base - h * .87, h * .12, 0, 7); g.fill(); g.strokeStyle = "#8a5a18"; g.lineWidth = 1.5; g.stroke();
    g.fillStyle = "#e2c6a0"; g.beginPath(); g.ellipse(cx, base - h * .865, h * .055, h * .07, 0, 0, 7); g.fill();
    g.fillStyle = o.hair || "#4a3020"; g.beginPath(); g.ellipse(cx, base - h * .9, h * .058, h * .04, 0, Math.PI, 0); g.fill();
    if (o.extra) o.extra(g, cx, base, h, hw);
    if (o.name) { g.fillStyle = "#f2e2b0"; g.font = `600 ${Math.max(8, h * .075)}px Georgia`; g.textAlign = "center"; g.fillText(o.name, cx, base - h * 1.03); g.textAlign = "left"; }
    g.restore(); }
  function panel(g, x, y, w, h, bg = "#20346e") { g.fillStyle = "#8a2a1a"; g.fillRect(x - 5, y - 5, w + 10, h + 10); g.fillStyle = "#d8b048"; g.fillRect(x - 2, y - 2, w + 4, h + 4); const gr = g.createLinearGradient(0, y, 0, y + h); gr.addColorStop(0, bg); gr.addColorStop(1, "#16244e"); g.fillStyle = gr; g.fillRect(x, y, w, h); for (let i = 0; i < 10; i++) star(g, x + rnd() * w, y + rnd() * h * .5, 2.5, "rgba(230,190,90,.7)"); g.fillStyle = "#5a6a3a"; g.fillRect(x, y + h - 6, w, 6); }

  // ---------------- geometry helpers ----------------
  let root = null, env = null;
  const lam = (c, map, o = {}) => new T.MeshLambertMaterial(Object.assign({ color: c, map: map || null }, o));
  function mesh(geo, mat, x, y, z, o = {}) { const m = new T.Mesh(geo, mat); m.position.set(CX + x, y, CZ + z); if (o.ry) m.rotation.y = o.ry; if (o.rx) m.rotation.x = o.rx; if (o.rz) m.rotation.z = o.rz; m.castShadow = o.cast !== false; m.receiveShadow = true; (o.parent || root).add(m); return m; }
  const box = (w, h, d, mat, x, y, z, o) => mesh(new T.BoxGeometry(w, h, d), mat, x, y, z, o);
  function archHole(sh, cx, y0, y1, r) { const p = new T.Path(); p.moveTo(cx - r, y0); p.lineTo(cx + r, y0); p.lineTo(cx + r, y1); p.absarc(cx, y1, r, 0, Math.PI, false); p.lineTo(cx - r, y0); sh.holes.push(p); }
  function kit(name, x, y, z, ry = 0, s = 1) { const src = env && env.scene.getObjectByName(name); if (!src) return null; const o = src.clone(true); o.position.set(CX + x, y, CZ + z); o.rotation.set(0, ry, 0); o.scale.setScalar(s);
    o.traverse((m) => { if (!m.isMesh) return; m.material = lam(m.material.color ? m.material.color.getHex() : 0xffffff, m.material.map || null); m.castShadow = true; m.receiveShadow = true; }); root.add(o); return o; }
  function candle(x, y, z, kind = "candle", lit = 1, h = .3) { // wax candle with a shader flame and a light source the game's light pool can pick up
    const wax = box(.07, h, .07, CH.M.wax, x, y + h / 2, z, { cast: false }); const fy = y + h + .07;
    const f = { x: CX + x, y: fy + .05, z: CZ + z, s: .1, kind: lit ? kind : "out", k0: kind };
    const flame = window.FX && FX.flame ? FX.flame(CX + x, fy, CZ + z, kind === "lamp" ? .08 : .06, kind === "lamp" ? .17 : .14, 1.2, { cull: 40, on: lit }) : null;
    const c = { f, flame, x, y: fy, z, wax }; CH.cands.push(c); return c; } // fires join W3.fires on the first update (after game.js registerFlames, which would double them)
  CH.light = function (c, on = 1) { c.f.kind = on ? c.f.k0 : "out"; if (c.flame) c.flame.on = on ? 1 : 0; if (!on && window.FX) FX.puff(CX + c.x, c.y + .1, CZ + c.z, { s: .25, life: 2.2, vy: .5, c0: [.4, .4, .42], c1: [.5, .5, .52], a: .5 }); else if (window.FX) FX.holy(CX + c.x, c.y, CZ + c.z, 8, .6); };

  // ---------------- build ----------------
  CH.build = function (scene, gltf) {
    env = gltf; root = new T.Group(); root.name = "church"; scene.add(root);
    // the path: a straight branch along the nave, outside the valley (it is never linked to the road; the door teleports)
    const n = Math.round(LEN / .25) + 1, st = LEN / (n - 1), Xa = new Float32Array(n), Ya = new Float32Array(n), Za = new Float32Array(n);
    for (let i = 0; i < n; i++) { Xa[i] = CX + i * st; Ya[i] = 0; Za[i] = CZ; }
    W3.BR.church = { id: "church", n, st, len: LEN, X: Xa, Y: Ya, Z: Za, next: [], prev: [], loop: false, name: "The Church of St Lucy", music: "adoramus", interior: 1 };

    const M = CH.M = {
      stone: lam(0xb9aa8e), stoneD: lam(0x8a7c66), wood: lam(0x4a3020), woodD: lam(0x2e1e14), iron: lam(0x1e1a1a), gold: new T.MeshToonMaterial({ color: 0xe0b048, emissive: 0x3a2808 }),
      wax: lam(0xf4ead0, null, { emissive: 0x3a2a10 }), linen: lam(0xf0ead8), red: lam(0x8a1e1e),
    };
    // floor: worn stone flags
    const flags = ctex(256, 256, (g, w, h) => { g.fillStyle = "#3a3026"; g.fillRect(0, 0, w, h); let y = 0; while (y < h) { const rh = 40 + rnd() * 30; let x = -rnd() * 40; while (x < w) { const rw = 50 + rnd() * 50, v = 120 + rnd() * 40 | 0; g.fillStyle = `rgb(${v},${v - 10 | 0},${v - 28 | 0})`; g.fillRect(x + 2, y + 2, rw - 4, rh - 4); g.fillStyle = "rgba(0,0,0,.08)"; g.fillRect(x + 2, y + rh * .6, rw - 4, rh * .4 - 2); x += rw; } y += rh; } speckle(g, w, h, 900, .12); }, { rep: [12, 4.5] });
    const fl = mesh(new T.PlaneGeometry(48, 18), lam(0xffffff, flags), 18, 0, -1.5, { rx: -Math.PI / 2, cast: false });
    // outside the west door: the valley is already burning
    const glowT = ctex(64, 128, (g, w, h) => { const gr = g.createLinearGradient(0, 0, 0, h); gr.addColorStop(0, "#12060a"); gr.addColorStop(.55, "#6a1c0c"); gr.addColorStop(.85, "#e86a1a"); gr.addColorStop(1, "#ffb050"); g.fillStyle = gr; g.fillRect(0, 0, w, h); });
    mesh(new T.PlaneGeometry(16, 10), new T.MeshBasicMaterial({ map: glowT, fog: false }), -7, 5, -1, { ry: Math.PI / 2, cast: false });
    box(8, .1, 10, lam(0x1a1210), -6, -.05, -1, { cast: false });

    // ---- north arcade wall: arches on round columns, clerestory windows, painted voussoirs and frieze ----
    const x0 = -1.6, x1 = 30, top = 9.6, spr = 3.6, piers = [2.4, 6.6, 10.8, 15.0, 19.2, 23.4, 27.6];
    const bays = [[-1.3, 2.0]]; for (let i = 0; i < piers.length - 1; i++) bays.push([piers[i] + .4, piers[i + 1] - .4]);
    const sh = new T.Shape(); sh.moveTo(x0, 0); sh.lineTo(-1.3, 0); sh.lineTo(-1.3, spr);
    bays.forEach(([a, b], i) => { if (i) sh.lineTo(a, spr); sh.absarc((a + b) / 2, spr, (b - a) / 2, Math.PI, 0, true); });
    sh.lineTo(28.0, spr); sh.lineTo(28.0, 0); sh.lineTo(x1, 0); sh.lineTo(x1, top); sh.lineTo(x0, top); sh.lineTo(x0, 0);
    const clere = bays.map(([a, b]) => (a + b) / 2); for (const c of clere) archHole(sh, c, 6.7, 8.0, .34);
    const PPM = 36, AW = (x1 - x0), AH = top;
    const arcTex = ctex(Math.round(AW * PPM), Math.round(AH * PPM), (g, w, h) => {
      const X_ = (x) => (x - x0) * PPM, Y_ = (y) => (AH - y) * PPM;
      g.fillStyle = "#d4c29a"; g.fillRect(0, 0, w, h); speckle(g, w, h, 6000, .1);
      // voussoirs: alternating earth red and cream wedges round every arch
      bays.forEach(([a, b]) => { const cx = X_((a + b) / 2), cy = Y_(spr), r0 = (b - a) / 2 * PPM, r1 = r0 + .45 * PPM, nW = 15;
        for (let k = 0; k < nW; k++) { const a0 = Math.PI + k / nW * Math.PI, a1 = Math.PI + (k + 1) / nW * Math.PI; g.fillStyle = k % 2 ? "#e8dcbc" : "#9a3a22"; g.beginPath(); g.arc(cx, cy, r1, a0, a1); g.arc(cx, cy, r0, a1, a0, true); g.fill(); }
        g.strokeStyle = "#5a2a14"; g.lineWidth = 2; g.beginPath(); g.arc(cx, cy, r1, Math.PI, 0); g.stroke(); });
      // spandrel roundels: lapis with a gold star
      for (const p of piers) { const cx = X_(p), cy = Y_(5.1); g.fillStyle = "#d8b048"; g.beginPath(); g.arc(cx, cy, .38 * PPM, 0, 7); g.fill(); g.fillStyle = "#1e3070"; g.beginPath(); g.arc(cx, cy, .32 * PPM, 0, 7); g.fill(); star(g, cx, cy, .2 * PPM, "#e8c060"); }
      // red band with a white zigzag
      g.fillStyle = "#8a2a1a"; g.fillRect(0, Y_(6.15), w, .4 * PPM); g.strokeStyle = "#efe2c4"; g.lineWidth = 2; g.beginPath(); for (let x = 0; x < w; x += 12) g.lineTo(x, Y_(6.15) + (x / 12 % 2 ? 4 : .4 * PPM - 4)); g.stroke();
      // clerestory zone: prophets in lapis panels between the windows, ochre frames round each window
      for (let i = 0; i < piers.length; i++) { const cx = X_(piers[i]); panel(g, cx - .7 * PPM, Y_(8.75), 1.4 * PPM, 2.2 * PPM); saint(g, cx, Y_(6.6), 1.7 * PPM, { robe: ["#7a2a20", "#d8d0b8", "#3a5a3a", "#8a6a2a"][i % 4], mantle: ["#d8b048", "#2a3a7a", "#8a2a1a", "#3a2a5a"][i % 4], hair: "#ddd" }); }
      for (const c of clere) { g.fillStyle = "#b07a30"; g.fillRect(X_(c) - .5 * PPM, Y_(8.5), PPM, 1.95 * PPM); }
      g.fillStyle = "#6a1c12"; g.fillRect(0, 0, w, .55 * PPM); g.fillStyle = "#e0b850"; for (let x = 8; x < w; x += 18) { g.beginPath(); g.arc(x, .27 * PPM, 3, 0, 7); g.fill(); }
      // the solid bay by the chancel: dado curtain, and the painted frame of the aumbry
      drapery(g, X_(28), X_(30), Y_(1.3), h, "#7a2018", "rgba(40,6,4,.5)");
      g.fillStyle = "#d8b048"; g.fillRect(X_(28.45), Y_(2.35), .9 * PPM, 1.2 * PPM); g.fillStyle = "#8a1e1e"; g.fillRect(X_(28.5), Y_(2.3), .8 * PPM, 1.1 * PPM);
      g.fillStyle = "#e8c060"; g.font = `600 ${.16 * PPM}px Georgia`; g.textAlign = "center"; g.fillText("ECCE PANIS ANGELORVM", X_(28.95), Y_(2.5)); g.textAlign = "left";
    });
    arcTex.repeat.set(1 / AW, 1 / AH); arcTex.offset.set(-x0 / AW, 0);
    const arcGeo = new T.ExtrudeGeometry(sh, { depth: .8, bevelEnabled: false, curveSegments: 24 });
    const arcMat = lam(0xffffff, arcTex); const arc = mesh(arcGeo, arcMat, 0, 0, -4.2); arc.position.x = CX;
    // columns with cushion capitals and square bases
    for (const p of piers) { mesh(new T.CylinderGeometry(.33, .38, 3.2, 20), M.stone, p, 1.85, -3.8); box(.92, .25, .92, M.stoneD, p, .125, -3.8); mesh(new T.CylinderGeometry(.42, .34, .12, 20), M.stoneD, p, .3, -3.8);
      mesh(new T.CylinderGeometry(.55, .36, .38, 4, 1, false, Math.PI / 4), M.stone, p, 3.3, -3.8); box(.96, .14, .96, M.stoneD, p, 3.55, -3.8); }
    // ---- aisle (seen through the arches): frescoed outer wall with windows, lean-to roof ----
    const ax0 = -1.6, ax1 = 28.4, AHt = 5.6, ash = new T.Shape(); ash.moveTo(ax0, 0); ash.lineTo(ax1, 0); ash.lineTo(ax1, AHt); ash.lineTo(ax0, AHt); ash.lineTo(ax0, 0);
    const aWin = [1, 3, 5].map((i) => (bays[i][0] + bays[i][1]) / 2); for (const c of aWin) archHole(ash, c, 2.3, 3.4, .32);
    const aisleTex = ctex(Math.round((ax1 - ax0) * PPM), Math.round(AHt * PPM), (g, w, h) => {
      const X_ = (x) => (x - ax0) * PPM, Y_ = (y) => (AHt - y) * PPM;
      g.fillStyle = "#cdb990"; g.fillRect(0, 0, w, h); speckle(g, w, h, 5000, .1);
      drapery(g, 0, w, Y_(1.3), h, "#842418", "rgba(40,6,4,.5)");
      g.fillStyle = "#8a2a1a"; g.fillRect(0, Y_(5.35), w, .25 * PPM);
      const fres = [[0, { name: "S. CHRISTOPHORVS", robe: "#3a5a3a", mantle: "#8a2a1a", h: 3.6, extra: (g, cx, base, hh, hw) => { saint(g, cx + hw * .5, base - hh * .82, hh * .28, { robe: "#d8b048" }); g.strokeStyle = "#5a3a1a"; g.lineWidth = 4; g.beginPath(); g.moveTo(cx - hw * 1.1, base); g.lineTo(cx - hw * 1.2, base - hh * .8); g.stroke(); g.fillStyle = "rgba(60,100,140,.6)"; g.fillRect(cx - hw * 1.6, base - 10, hw * 3.2, 10); } }],
        [2, { name: "S. LVCIA", robe: "#a02a22", mantle: "#2a3a7a", h: 3.0, hair: "#6a3a1a", extra: (g, cx, base, hh, hw) => { g.fillStyle = "#e0b850"; g.beginPath(); g.ellipse(cx + hw * .6, base - hh * .5, hw * .35, hw * .12, 0, 0, 7); g.fill(); g.fillStyle = "#fff"; g.beginPath(); g.arc(cx + hw * .5, base - hh * .53, 2.5, 0, 7); g.arc(cx + hw * .72, base - hh * .53, 2.5, 0, 7); g.fill(); g.fillStyle = "#ffd070"; g.beginPath(); g.ellipse(cx - hw * .7, base - hh * .62, 3, 7, 0, 0, 7); g.fill(); } }],
        [4, { name: "S. FRANCISCVS", robe: "#6a4a2a", mantle: "#5a3a20", h: 3.0, hair: "#3a2414" }], [6, { name: "AVE GRATIA PLENA", robe: "#a03028", mantle: "#24367a", h: 2.8, wings: 0, extra: (g, cx, base, hh, hw) => { saint(g, cx - hw * 3.2, base, hh * .92, { robe: "#e8dcc0", mantle: "#c8a040", wings: 1 }); } }]];
      for (const [bi, o] of fres) { const cx = X_((bays[bi][0] + bays[bi][1]) / 2), hh = o.h * PPM * .8; panel(g, cx - 1.45 * PPM, Y_(5.15), 2.9 * PPM, 3.7 * PPM); saint(g, bi === 6 ? cx + .6 * PPM : cx, Y_(1.55), hh, o); }
      for (const c of aWin) { g.fillStyle = "#b07a30"; g.fillRect(X_(c) - .5 * PPM, Y_(3.95), PPM, 1.8 * PPM); }
    });
    aisleTex.repeat.set(1 / (ax1 - ax0), 1 / AHt); aisleTex.offset.set(-ax0 / (ax1 - ax0), 0);
    const aw = mesh(new T.ExtrudeGeometry(ash, { depth: .4, bevelEnabled: false, curveSegments: 16 }), lam(0xffffff, aisleTex), 0, 0, -8.4); aw.position.x = CX;
    const ar = box(30.4, .16, 4.4, M.woodD, 13.4, 6.05, -6.1); ar.rotation.x = -.2; // aisle roof
    for (let x = -1; x < 28; x += 2.1) { const b = box(.16, .2, 4.4, M.wood, x, 5.85, -6.1); b.rotation.x = -.2; }
    // shadow-only roof over the nave (keeps the moon out except through the windows)
    const roofM = new T.MeshBasicMaterial({ colorWrite: false, depthWrite: false }); const rf = box(36, .3, 16, roofM, 15, 10.2, 1); rf.receiveShadow = false;
    // ---- west wall with the great door ----
    const wsh = new T.Shape(); wsh.moveTo(-8.4, 0); wsh.lineTo(-1.15, 0); wsh.lineTo(-1.15, 2.6); wsh.absarc(0, 2.6, 1.15, Math.PI, 0, true); wsh.lineTo(5, 0); wsh.lineTo(5, 10); wsh.lineTo(-8.4, 10); wsh.lineTo(-8.4, 0);
    const westTex = ctex(512, 384, (g, w, h) => { g.fillStyle = "#cdb990"; g.fillRect(0, 0, w, h); speckle(g, w, h, 3000, .1); drapery(g, 0, w, h * .87, h, "#842418", "rgba(40,6,4,.5)"); });
    westTex.repeat.set(1 / 13.4, 1 / 10); westTex.offset.set(8.4 / 13.4, 0);
    const ww = mesh(new T.ExtrudeGeometry(wsh, { depth: .7, bevelEnabled: false, curveSegments: 20 }), lam(0xffffff, westTex), -1.6, 0, 0, { ry: -Math.PI / 2 });
    const planks = ctex(128, 256, (g, w, h) => { for (let i = 0; i < 6; i++) { const v = 70 + rnd() * 20 | 0; g.fillStyle = `rgb(${v},${v * .66 | 0},${v * .42 | 0})`; g.fillRect(i * w / 6, 0, w / 6 - 2, h); g.strokeStyle = "rgba(20,10,4,.35)"; for (let k = 0; k < 6; k++) { g.beginPath(); const x = i * w / 6 + rnd() * w / 6; g.moveTo(x, 0); g.bezierCurveTo(x + 4, h * .3, x - 4, h * .6, x + 2, h); g.stroke(); } } g.fillStyle = "#1a1412"; g.fillRect(0, h * .2, w, 8); g.fillRect(0, h * .75, w, 8); for (let x = 8; x < w; x += 20) { g.beginPath(); g.arc(x, h * .2 + 4, 2.5, 0, 7); g.arc(x, h * .75 + 4, 2.5, 0, 7); g.fill(); } });
    const leafSh = new T.Shape(); leafSh.moveTo(0, 0); leafSh.lineTo(1.13, 0); leafSh.lineTo(1.13, 2.6); leafSh.absarc(0, 2.6, 1.13, 0, Math.PI / 2, false); leafSh.lineTo(0, 0);
    const leafGeo = new T.ExtrudeGeometry(leafSh, { depth: .1, bevelEnabled: false, curveSegments: 12 }); planks.repeat.set(1 / 1.13, 1 / 3.75);
    const leafMat = lam(0xffffff, planks, { side: T.DoubleSide }); CH.leaves = [];
    for (const sd of [1, -1]) { const pv = new T.Group(); pv.position.set(CX - 1.75, 0, CZ + sd * 1.15); const lf = new T.Mesh(leafGeo, leafMat); lf.castShadow = true; lf.rotation.y = -Math.PI / 2; lf.position.z = -sd * 1.13; if (sd < 0) { lf.scale.x = -1; lf.position.z = 1.13; } lf.position.z = sd > 0 ? -1.13 : 1.13;
      if (sd > 0) { lf.rotation.y = -Math.PI / 2; } else { lf.rotation.y = Math.PI / 2; lf.position.z = 1.13; lf.position.x = .1; }
      pv.add(lf); root.add(pv); CH.leaves.push({ pv, sd }); }
    // holy water stoup by the door
    mesh(new T.CylinderGeometry(.12, .16, .9, 10), M.stone, .9, .45, -2.4); mesh(new T.CylinderGeometry(.32, .2, .22, 14), M.stone, .9, 1.0, -2.4); mesh(new T.CylinderGeometry(.27, .27, .02, 14), lam(0x6a8aa8, null, { emissive: 0x101820 }), .9, 1.1, -2.4, { cast: false });

    // ---- triumphal arch, chancel, apse, altar ----
    const tsh = new T.Shape(); tsh.moveTo(-8.4, 0); tsh.lineTo(-3.4, 0); tsh.lineTo(-3.4, 5); tsh.absarc(-.4, 5, 3, Math.PI, 0, true); tsh.lineTo(2.6, 11); tsh.lineTo(-8.4, 11); tsh.lineTo(-8.4, 0);
    const triTex = ctex(512, 448, (g, w, h) => { const X_ = (z) => (z + 8.4) / 12.4 * w, Y_ = (y) => (11 - y) / 11 * h; g.fillStyle = "#d0bd94"; g.fillRect(0, 0, w, h); speckle(g, w, h, 3000, .1);
      const cx = X_(-.4), cy = Y_(5), r0 = 3 / 12.4 * w, r1 = 3.5 / 12.4 * w; for (let k = 0; k < 19; k++) { const a0 = Math.PI + k / 19 * Math.PI, a1 = Math.PI + (k + 1) / 19 * Math.PI; g.fillStyle = k % 2 ? "#e8dcbc" : "#1e3070"; g.beginPath(); g.arc(cx, cy, r1, a0, a1); g.arc(cx, cy, r0, a1, a0, true); g.fill(); }
      g.fillStyle = "#d8b048"; g.beginPath(); g.arc(cx, Y_(9.4), 34, 0, 7); g.fill(); g.fillStyle = "#1e3070"; g.beginPath(); g.arc(cx, Y_(9.4), 29, 0, 7); g.fill(); g.fillStyle = "#f2ead8"; g.beginPath(); g.ellipse(cx, Y_(9.4) + 6, 16, 9, 0, 0, 7); g.fill(); g.beginPath(); g.arc(cx + 13, Y_(9.4) - 4, 6, 0, 7); g.fill(); g.strokeStyle = "#d8b048"; g.lineWidth = 2; g.beginPath(); g.moveTo(cx - 4, Y_(9.4) + 2); g.lineTo(cx - 6, Y_(9.4) - 22); g.stroke();
      g.fillStyle = "#e8c060"; g.font = "600 13px Georgia"; g.textAlign = "center"; g.fillText("ECCE AGNVS DEI", cx, Y_(9.4) + 48); });
    triTex.repeat.set(1 / 12.4, 1 / 11); triTex.offset.set(8.4 / 12.4, 0);
    mesh(new T.ExtrudeGeometry(tsh, { depth: .8, bevelEnabled: false, curveSegments: 28 }), lam(0xffffff, triTex), 30.8, 0, 0, { ry: -Math.PI / 2 });
    CH.nearPier = box(.8, 11, .7, M.stone, 30.4, 5.5, 2.95); // camera-side pier: faded out (dollhouse cut-away) when the view swings toward the altar
    box(1.2, .18, 6.6, M.stoneD, 30.2, .09, -.4); box(8, .36, 7.2, M.stone, 34.6, .18, -.4); // chancel step and floor
    const chTex = ctex(256, 512, (g, w, h) => { g.fillStyle = "#c9b58c"; g.fillRect(0, 0, w, h); speckle(g, w, h, 2000, .1); drapery(g, 0, w, h * .82, h, "#842418", "rgba(40,6,4,.5)"); g.fillStyle = "#8a2a1a"; g.fillRect(0, h * .1, w, 10); for (let i = 0; i < 3; i++) { g.fillStyle = "#d8b048"; g.beginPath(); g.arc(w / 2, h * (.3 + i * .16), 22, 0, 7); g.fill(); g.fillStyle = "#1e3070"; g.beginPath(); g.arc(w / 2, h * (.3 + i * .16), 18, 0, 7); g.fill(); star(g, w / 2, h * (.3 + i * .16), 11, "#e8c060"); } });
    box(4, 9.6, .5, lam(0xffffff, chTex), 32.6, 4.8, -4.05);
    // apse wall (inner face painted: apostles over a curtain), conch of lapis and gold stars with Christ in a mandorla
    const apTex = ctex(1024, 256, (g, w, h) => { g.fillStyle = "#cdb990"; g.fillRect(0, 0, w, h); speckle(g, w, h, 3000, .1); drapery(g, 0, w, h * .72, h, "#7a1e16", "rgba(40,6,4,.5)"); g.fillStyle = "#1e3070"; g.fillRect(0, h * .18, w, h * .44); g.fillStyle = "#d8b048"; g.fillRect(0, h * .16, w, 4); g.fillRect(0, h * .62, w, 4);
      for (let i = 0; i < 12; i++) saint(g, (i + .5) * w / 12, h * .6, h * .36, { robe: ["#d8d0b8", "#8a2a1a", "#3a5a3a"][i % 3], mantle: ["#c8a040", "#24367a", "#8a6a2a"][i % 3] }); });
    apTex.wrapS = T.RepeatWrapping; apTex.repeat.set(-1, 1);
    const apse = mesh(new T.CylinderGeometry(3.25, 3.25, 6.2, 40, 1, true, .55, Math.PI - .55), lam(0xffffff, apTex, { side: T.DoubleSide }), 34.6, .36 + 3.1, -.4);
    const conchTex = ctex(512, 256, (g, w, h) => { const gr = g.createLinearGradient(0, 0, 0, h); gr.addColorStop(0, "#13235a"); gr.addColorStop(1, "#2a3e86"); g.fillStyle = gr; g.fillRect(0, 0, w, h); for (let i = 0; i < 90; i++) star(g, rnd() * w, rnd() * h, 3 + rnd() * 3, "#e8c060");
      const cx = w * .62, cy = h * .62; g.fillStyle = "#e0b850"; g.beginPath(); g.ellipse(cx, cy, 46, 92, 0, 0, 7); g.fill(); g.fillStyle = "#f4ecd8"; g.beginPath(); g.ellipse(cx, cy, 38, 84, 0, 0, 7); g.fill(); saint(g, cx, cy + 76, 140, { robe: "#a02a22", mantle: "#24367a", hair: "#4a2a14" }); g.fillStyle = "#d8b048"; g.fillRect(0, h - 6, w, 6); });
    mesh(new T.SphereGeometry(3.25, 40, 12, 2.12, 4.712 - 2.12 + .02, 0, Math.PI / 2), lam(0xffffff, conchTex, { side: T.DoubleSide }), 34.6, 6.56, -.4, { cast: false });
    const apWin = mesh(new T.PlaneGeometry(.5, 1.5), new T.MeshBasicMaterial({ color: 0x3a4c8a, fog: false }), 37.75, 3.6, -.9, { ry: -Math.PI / 2, cast: false });
    // the altar: stone block, linen, painted antependium (crimson and gold), two candles
    box(.95, 1.0, 2.0, M.stone, 33.6, .86, -.6); box(1.15, .12, 2.3, M.stone, 33.6, 1.42, -.6); box(1.18, .02, 2.34, M.linen, 33.6, 1.49, -.6, { cast: false });
    const ant = ctex(256, 128, (g, w, h) => { g.fillStyle = "#8a1418"; g.fillRect(0, 0, w, h); g.strokeStyle = "#e0b850"; g.lineWidth = 6; g.strokeRect(6, 6, w - 12, h - 12); g.lineWidth = 2; g.strokeRect(14, 14, w - 28, h - 28);
      g.fillStyle = "#e0b850"; g.beginPath(); g.arc(w / 2, h / 2, 30, 0, 7); g.fill(); g.fillStyle = "#8a1418"; g.fillRect(w / 2 - 5, h / 2 - 22, 10, 44); g.fillRect(w / 2 - 18, h / 2 - 8, 36, 10);
      for (const sx of [.2, .8]) { g.strokeStyle = "#e0b850"; g.lineWidth = 2; for (let k = 0; k < 3; k++) { g.beginPath(); g.arc(w * sx, h / 2, 10 + k * 9, 0, 7); g.stroke(); } } });
    const antM = lam(0xffffff, ant); mesh(new T.PlaneGeometry(2.0, .95), antM, 33.11, .87, -.6, { ry: -Math.PI / 2, cast: false }); mesh(new T.PlaneGeometry(.95, .95), antM, 33.6, .87, .41, { cast: false });
    CH.altarC = []; for (const z of [-1.4, .2]) { mesh(new T.CylinderGeometry(.05, .1, .3, 8), M.gold, 33.7, 1.63, z); CH.altarC.push(candle(33.7, 1.78, z, "lamp")); }
    // great standing candlesticks at the chancel step
    for (const z of [-2.7, 1.7]) { const k = kit("CandleStick_Stand", 30.9, .36, z); if (!k) { mesh(new T.CylinderGeometry(.04, .06, 1.3, 8), M.iron, 30.9, 1.0, z); } candle(30.9, .36 + 1.32, z, "candle", 1, .12); }
    // ---- the painted cross (croce dipinta) hung in the triumphal arch, turned a little toward the nave and the viewer ----
    const crossTex = ctex(256, 352, (g, w, h) => {
      const shape = () => { g.beginPath(); g.rect(106, 26, 44, 316); g.rect(8, 70, 240, 46); g.rect(70, 112, 116, 150); g.rect(94, 0, 68, 30); g.rect(0, 62, 26, 62); g.rect(230, 62, 26, 62); g.rect(92, 316, 72, 36); };
      g.fillStyle = "#d8b048"; shape(); g.fill(); g.save(); g.translate(128, 176); g.scale(.95, .97); g.translate(-128, -176); g.fillStyle = "#8a1a16"; shape(); g.fill(); g.restore();
      g.save(); g.translate(128, 176); g.scale(.9, .94); g.translate(-128, -176); g.fillStyle = "#1c2a62"; shape(); g.fill(); g.restore();
      g.fillStyle = "#6a1612"; g.fillRect(78, 120, 100, 136); for (let y = 126; y < 250; y += 14) for (let x = 84; x < 174; x += 14) star(g, x + 6, y + 6, 4, "#d8b048");
      saint(g, 30, 116, 40, { robe: "#24367a", mantle: "#1e2a5a" }); saint(g, 226, 116, 40, { robe: "#a02a22", mantle: "#8a6a2a" });
      g.fillStyle = "#f2e2b0"; g.font = "600 14px Georgia"; g.textAlign = "center"; g.fillText("I·N·R·I", 128, 20);
      // Christ, dead upon the cross, His head bowed (Christus patiens)
      g.fillStyle = "#e0b850"; g.beginPath(); g.arc(122, 84, 19, 0, 7); g.fill(); g.strokeStyle = "#8a1a16"; g.lineWidth = 3; g.beginPath(); g.moveTo(122, 66); g.lineTo(122, 102); g.moveTo(104, 84); g.lineTo(140, 84); g.stroke();
      g.fillStyle = "#e6d2ac"; g.strokeStyle = "#7a5a3a"; g.lineWidth = 1.2;
      g.beginPath(); g.moveTo(18, 82); g.quadraticCurveTo(70, 90, 112, 100); g.lineTo(112, 108); g.quadraticCurveTo(70, 100, 18, 92); g.fill(); g.stroke();
      g.beginPath(); g.moveTo(238, 82); g.quadraticCurveTo(186, 90, 144, 100); g.lineTo(144, 108); g.quadraticCurveTo(186, 100, 238, 92); g.fill(); g.stroke();
      g.beginPath(); g.moveTo(112, 100); g.quadraticCurveTo(128, 96, 144, 100); g.quadraticCurveTo(152, 150, 138, 200); g.lineTo(112, 200); g.quadraticCurveTo(100, 150, 112, 100); g.fill(); g.stroke();
      g.beginPath(); g.ellipse(124, 92, 9, 11, -.35, 0, 7); g.fill(); g.stroke(); g.fillStyle = "#3a2414"; g.beginPath(); g.ellipse(121, 86, 10, 6, -.4, Math.PI, 0); g.fill();
      g.fillStyle = "rgba(245,240,230,.85)"; g.beginPath(); g.moveTo(108, 196); g.lineTo(146, 196); g.lineTo(140, 230); g.lineTo(112, 232); g.fill();
      g.fillStyle = "#e6d2ac"; g.beginPath(); g.moveTo(114, 230); g.quadraticCurveTo(118, 280, 128, 318); g.lineTo(134, 318); g.quadraticCurveTo(140, 270, 138, 230); g.fill(); g.stroke();
      g.fillStyle = "#a01010"; for (const [x, y] of [[20, 86], [236, 86], [131, 316], [142, 140]]) { g.beginPath(); g.arc(x, y, 3, 0, 7); g.fill(); }
    });
    const cr = mesh(new T.PlaneGeometry(2.4, 3.3), lam(0xffffff, crossTex, { transparent: false, alphaTest: .5, side: T.DoubleSide, emissive: 0x140c08 }), 30.35, 5.35, -.5, { ry: -Math.PI / 2 + .62 });
    const back = mesh(new T.PlaneGeometry(2.4, 3.3), lam(0x2a1c12, crossTex, { alphaTest: .5 }), 30.38, 5.35, -.52, { ry: Math.PI / 2 + .62 }); back.material.map = crossTex;
    for (const dz of [-.7, .7]) mesh(new T.CylinderGeometry(.015, .015, 1.6, 4), M.iron, 30.35 - Math.sin(.62) * dz * .3, 7.8, -.5 + dz * .8, { cast: false });
    CH.crossPos = P(30.35, 5.6, -.5);
    // ---- the aumbry in the wall by the chancel: the Blessed Sacrament reserved, its lamp burning before it ----
    box(.66, .82, .2, M.gold, 28.95, 1.75, -3.35); box(.5, .62, .1, lam(0x0a0608), 28.95, 1.75, -3.27, { cast: false });
    const doorPv = new T.Group(); doorPv.position.set(CX + 28.7, 1.75, CZ - 3.2); const ad = new T.Mesh(new T.BoxGeometry(.5, .62, .05), lam(0x7a5030)); for (const yy of [-.18, .18]) { const strap = new T.Mesh(new T.BoxGeometry(.46, .04, .02), M.gold); strap.position.set(.25, yy, .03); doorPv.add(strap); } ad.position.x = .25; doorPv.add(ad);
    const lockM = new T.Mesh(new T.BoxGeometry(.06, .08, .03), M.iron); lockM.position.set(.44, 0, .03); doorPv.add(lockM); root.add(doorPv); CH.aumbryDoor = doorPv; CH.aumbryK = 0; CH.aumbryT = 0;
    CH.pyx = mesh(new T.CylinderGeometry(.07, .06, .1, 12), M.gold, 28.95, 1.65, -3.3, { cast: false }); const pl = new T.Mesh(new T.ConeGeometry(.075, .08, 12), M.gold); pl.position.y = .09; CH.pyx.add(pl);
    // sanctuary lamp: red glass on chains
    const lampG = new T.Group(); lampG.position.set(CX + 28.95, 2.75, CZ - 2.5); const cup = new T.Mesh(new T.CylinderGeometry(.11, .06, .18, 12), new T.MeshLambertMaterial({ color: 0xc01818, emissive: 0x801010, transparent: true, opacity: .85 })); lampG.add(cup);
    for (let i = 0; i < 3; i++) { const ch = new T.Mesh(new T.CylinderGeometry(.006, .006, .6, 3), M.iron); const a = i / 3 * 6.28; ch.position.set(Math.cos(a) * .05, .35, Math.sin(a) * .05); lampG.add(ch); }
    const ch2 = new T.Mesh(new T.CylinderGeometry(.008, .008, 6.5, 3), M.iron); ch2.position.y = 3.9; lampG.add(ch2); root.add(lampG); CH.lampCup = cup;
    CH.lamp = candle(28.95, 2.72, -2.5, "candle", 1, .02); CH.lamp.wax.visible = false;
    // ---- Our Lady's side altar: painted panel, blue antependium, the iron candle tree with Mamma's candle at the top ----
    box(1.3, .95, .7, M.stone, 13.0, .475, -2.95); box(1.42, .08, .8, M.stone, 13.0, .99, -2.95); box(1.44, .02, .82, M.linen, 13.0, 1.04, -2.95, { cast: false });
    const mAnt = ctex(256, 160, (g, w, h) => { g.fillStyle = "#1e3070"; g.fillRect(0, 0, w, h); for (let i = 0; i < 26; i++) star(g, 12 + rnd() * (w - 24), 12 + rnd() * (h - 40), 5, "#e0b850"); g.strokeStyle = "#e0b850"; g.lineWidth = 5; g.strokeRect(5, 5, w - 10, h - 10); g.fillStyle = "#e8c060"; g.font = "600 20px Georgia"; g.textAlign = "center"; g.fillText("AVE MARIA", w / 2, h - 18); });
    mesh(new T.PlaneGeometry(1.3, .92), lam(0xffffff, mAnt), 13.0, .47, -2.59, { cast: false });
    const mad = ctex(192, 288, (g, w, h) => { g.beginPath(); g.moveTo(0, h); g.lineTo(0, 70); g.lineTo(w / 2, 0); g.lineTo(w, 70); g.lineTo(w, h); g.closePath(); g.fillStyle = "#6a1a14"; g.fill(); g.save(); g.clip(); g.fillStyle = "#e0b850"; g.fillRect(8, 8, w - 16, h - 16); for (let i = 0; i < 40; i++) { g.fillStyle = "rgba(160,110,30,.5)"; g.beginPath(); g.arc(rnd() * w, rnd() * h, 1.5, 0, 7); g.fill(); } g.restore();
      const cx = w / 2; g.fillStyle = "#f0d070"; g.beginPath(); g.arc(cx - 8, 92, 30, 0, 7); g.fill(); g.strokeStyle = "#a07020"; g.lineWidth = 2; g.stroke();
      g.fillStyle = "#a02822"; g.beginPath(); g.moveTo(cx - 36, 130); g.lineTo(cx + 20, 130); g.lineTo(cx + 34, 270); g.lineTo(cx - 50, 270); g.fill();
      g.fillStyle = "#1a2a66"; g.beginPath(); g.moveTo(cx - 8, 64); g.quadraticCurveTo(cx - 52, 90, cx - 60, 270); g.lineTo(cx - 22, 270); g.quadraticCurveTo(cx - 30, 160, cx - 4, 120); g.quadraticCurveTo(cx + 24, 160, cx + 40, 270); g.lineTo(cx + 52, 270); g.quadraticCurveTo(cx + 40, 90, cx - 8, 64); g.fill();
      g.fillStyle = "#e0c8a0"; g.beginPath(); g.ellipse(cx - 8, 96, 14, 18, .1, 0, 7); g.fill(); g.fillStyle = "#e0b850"; star(g, cx - 34, 82, 4, "#f4e0a0");
      g.fillStyle = "#f0d070"; g.beginPath(); g.arc(cx + 22, 128, 15, 0, 7); g.fill(); g.fillStyle = "#c8902a"; g.beginPath(); g.moveTo(cx + 6, 140); g.lineTo(cx + 38, 140); g.lineTo(cx + 34, 186); g.lineTo(cx + 8, 186); g.fill(); g.fillStyle = "#e0c8a0"; g.beginPath(); g.arc(cx + 22, 130, 8, 0, 7); g.fill(); g.strokeStyle = "#8a1a16"; g.lineWidth = 2; g.beginPath(); g.moveTo(cx + 22, 114); g.lineTo(cx + 22, 120); g.moveTo(cx + 10, 128); g.lineTo(cx + 14, 128); g.moveTo(cx + 30, 128); g.lineTo(cx + 34, 128); g.stroke();
      g.fillStyle = "#e0c8a0"; g.beginPath(); g.ellipse(cx + 14, 168, 6, 4, 0, 0, 7); g.fill(); g.fillStyle = "#8a1a16"; g.font = "600 13px Georgia"; g.textAlign = "center"; g.fillText("MP  ΘV", cx, 40); });
    mesh(new T.PlaneGeometry(.92, 1.38), lam(0xffffff, mad, { alphaTest: .5, emissive: 0x100c06 }), 13.0, 1.75, -3.22);
    box(1.0, 1.44, .06, M.woodD, 13.0, 1.75, -3.27);
    // candle tree
    mesh(new T.CylinderGeometry(.025, .03, 2.25, 6), M.iron, 14.45, 1.12, -1.5); mesh(new T.CylinderGeometry(.22, .26, .06, 10), M.iron, 14.45, .03, -1.5);
    const tree = [[14.2, 1.02], [14.7, 1.32], [14.22, 1.66], [14.45, 2.26]]; CH.mary = [];
    for (const [x, y] of tree) { box(Math.abs(x - 14.45) + .02, .025, .025, M.iron, (x + 14.45) / 2, y - .02, -1.5, { cast: false }); mesh(new T.CylinderGeometry(.06, .04, .04, 8), M.iron, x, y, -1.5, { cast: false }); CH.mary.push(candle(x, y + .02, -1.5, "candle", y < 2.2 ? 1 : 0, .2)); }
    CH.topCandle = CH.mary[3];
    // hanging oil lamps in the nave
    for (const x of [7.5, 20.5]) { const g = new T.Group(); g.position.set(CX + x, 3.9, CZ - 1.2); const b = new T.Mesh(new T.CylinderGeometry(.16, .06, .14, 10), M.gold); g.add(b); const c = new T.Mesh(new T.CylinderGeometry(.008, .008, 5.8, 3), M.iron); c.position.y = 2.95; g.add(c); root.add(g); CH.nave = CH.nave || []; CH.nave.push(candle(x, 3.96, -1.2, "lamp", 1, .01)); }
    // ---- stained glass in the clerestory and aisle windows, moonlight shafts through them ----
    const glassT = ctex(32, 64, (g, w, h) => { const cols = ["#2a4ab0", "#b02a2a", "#e0b040", "#2a4ab0", "#3a8a5a"]; for (let y = 0; y < h; y += 8) for (let x = 0; x < w; x += 8) { g.fillStyle = cols[(x / 8 + y / 8 * 2) % cols.length | 0]; g.fillRect(x, y, 8, 8); } g.strokeStyle = "#111"; g.lineWidth = 1.5; for (let i = 0; i <= w; i += 8) { g.beginPath(); g.moveTo(i, 0); g.lineTo(i, h); g.stroke(); } for (let i = 0; i <= h; i += 8) { g.beginPath(); g.moveTo(0, i); g.lineTo(w, i); g.stroke(); } });
    const glassM = new T.MeshBasicMaterial({ map: glassT, color: 0x8090a8, fog: false, transparent: true, opacity: .9 });
    const shaftMat = (col) => new T.ShaderMaterial({ transparent: true, depthWrite: false, blending: T.AdditiveBlending, side: T.DoubleSide, uniforms: { col: { value: new T.Color(col) }, a: { value: .0 } },
      vertexShader: "varying vec2 vU; varying vec3 vN; varying vec3 vV; void main(){ vU=uv; vec4 mv=modelViewMatrix*vec4(position,1.); vN=normalize(normalMatrix*normal); vV=normalize(-mv.xyz); gl_Position=projectionMatrix*mv; }",
      fragmentShader: "uniform vec3 col; uniform float a; varying vec2 vU; varying vec3 vN; varying vec3 vV; void main(){ float e=pow(abs(dot(vN,vV)),2.0); float l=pow(vU.y,1.3)*smoothstep(0.,.25,vU.y); gl_FragColor=vec4(col*e*l*a,1.); }" });
    const md = X() ? X().MOONDIR : new T.Vector3(-.55, .62, -.72).normalize(); const d = md.clone().negate();
    const mkShaft = (x, y, z, rTop, rBot, mat) => { const L = (y - .02) / -d.y; const geo = new T.CylinderGeometry(rTop, rBot, L, 12, 1, true); geo.translate(0, -L / 2, 0); const m = new T.Mesh(geo, mat); m.position.set(CX + x, y, CZ + z); m.quaternion.setFromUnitVectors(new T.Vector3(0, -1, 0), d); m.renderOrder = 5; m.frustumCulled = false; root.add(m); return m; };
    for (const c of clere) { const p = mesh(new T.PlaneGeometry(.68, 1.65), glassM, c, 7.52, -3.85, { cast: false }); CH.panes.push(p); CH.shafts.push({ m: mkShaft(c, 7.5, -3.8, .3, .9, shaftMat(0xa8b8ff)), k: 1 }); }
    for (const c of aWin) { const p = mesh(new T.PlaneGeometry(.64, 1.4), glassM, c, 2.95, -8.05, { cast: false }); CH.panes.push(p); CH.shafts.push({ m: mkShaft(c, 3.0, -8.0, .3, .7, shaftMat(0x98a8ff)), k: .8 }); }
    // the prayer: a shaft of gold from above the chancel onto the kneeling boy and the cross
    CH.goldShaft = mkShaft(31.5, 11, -.8, .5, 1.6, shaftMat(0xffd890)); { const v = P(27.6, 0, 0).sub(P(31.5, 11, -.8)).normalize(); CH.goldShaft.quaternion.setFromUnitVectors(new T.Vector3(0, -1, 0), v); CH.goldShaft.scale.y = 1.05; }
    // a warm light that the scenes can raise (the prayer rays, Anselm's "Vade retro")
    CH.doorGlow = new T.PointLight(0xff7a2a, 0, 12, 1.4); CH.doorGlow.position.copy(P(-1.2, 1.8, 0)); root.add(CH.doorGlow);
    CH.glow = new T.PointLight(0xffd8a0, 0, 16, 1.2); CH.glow.position.copy(P(29, 4, -.5)); root.add(CH.glow);
    // ---- the cast (hidden until their entrances) ----
    CH.buildCast = function () { if (CH.cast) return; const S = ST(); CH.cast = 1;
      CH.mira = S.actor("mira", 1.22, "church", .5, .3, 1); CH.tomas = S.actor("tomas", 1.8, "church", .3, .4, 1); CH.anselm = S.actor("anselm", 1.74, "church", .2, .5, 1); CH.count = S.actor("count", 1.9, "church", .6, .4, 1);
      for (const a of [CH.mira, CH.tomas, CH.anselm, CH.count]) a.vis = 0;
      const A = G().A; CH.legion = G().mkBeast(A.imp, 7.6, A.bclips, 0x4a2a44); CH.legion.g.visible = false; CH.legion.anim.play("Idle_Loop"); CH.legionA = 0;
      CH.legion.mats.forEach((m) => { m.transparent = true; m.opacity = 0; if (m.emissive) m.emissive.setHex(0x3a0610); }); CH.legionS = 17.6; };
    root.traverse((o) => { if (o.isMesh && o.material && o.material.map === crossTex) o.renderOrder = 1; });
  };

  // ---------------- per-frame: lighting mood, door, lamps, shafts, Legion ----------------
  let saved = null, inside = 0;
  CH.update = function (dt, I) {
    const g = G(), x = X(); if (!g || !g.E || !W3.BR.church) return; const E = g.E, inC = E.br === "church";
    if (!CH.firesIn) { CH.firesIn = 1; for (const k of CH.cands) W3.fires.push(k.f); }
    if (inC !== !!inside) { inside = inC; mood(inC); root.visible = inC; }
    if (!inC) return;
    CH.dark = lerp(CH.dark, CH.darkT, 1 - Math.exp(-dt * 1.2)); const dk = CH.dark;
    x.hemi.intensity = lerp(.62, .2, dk); x.ambL.intensity = lerp(.42, .16, dk); x.moon.intensity = lerp(2.3, 2.9, dk);
    CH.rays = lerp(CH.rays, CH.raysT, 1 - Math.exp(-dt * 1.5)); CH.goldShaft.material.uniforms.a.value = CH.rays * .55; CH.glow.intensity = CH.rays * 7 + (CH.flash || 0);
    CH.flash = Math.max(0, (CH.flash || 0) - dt * 14);
    const sa = (.22 + .18 * dk) * (CH.broken ? 1.5 : 1); for (const s of CH.shafts) s.m.material.uniforms.a.value = sa * s.k * (.9 + .1 * Math.sin(ST().t * .7 + s.m.position.x));
    if (Math.random() < dt * 6) { const s = CH.shafts[Math.random() * CH.shafts.length | 0], t = .2 + Math.random() * .7, L = s.m.geometry.parameters.height; const p = new T.Vector3(0, -L * t, 0).applyQuaternion(s.m.quaternion).add(s.m.position);
      FX.dot.add({ x: p.x + (Math.random() - .5) * .5, y: p.y, z: p.z + (Math.random() - .5) * .5, vx: .05, vy: -.03, vz: 0, life: 4, max: 4, s0: .05, s1: .05, c0: [.8, .85, 1], a: .5, r: 0, wob: 1, ph: Math.random() * 9, fin: .4, fo: 1 }); }
    // the great door
    CH.doorK = lerp(CH.doorK, CH.doorT, 1 - Math.exp(-dt * (CH.doorFast ? 9 : 2.2))); for (const l of CH.leaves) l.pv.rotation.y = -l.sd * CH.doorK * 1.45; CH.doorGlow.intensity = CH.doorK * (9 + 3 * Math.sin(ST().t * 11) * Math.sin(ST().t * 7.3));
    CH.nearPier.visible = CH.yaw < .15;
    CH.aumbryK = lerp(CH.aumbryK, CH.aumbryT, 1 - Math.exp(-dt * 3)); CH.aumbryDoor.rotation.y = -CH.aumbryK * 1.7;
    CH.lampCup.material.emissiveIntensity = CH.lamp.f.kind === "out" ? .05 : .85 + .15 * Math.sin(ST().t * 9);
    if (CH.doorK > .3 && Math.random() < dt * 5) FX.ember(CX - 3.5, 1 + Math.random() * 2, CZ + (Math.random() - .5) * 2, { vy: 1 });
    // no sword until Tomas gives it
    if (!CH.flags.sword) E.sw.visible = false;
    // Legion: a shadow taller than the arches, seething smoke, a red glow at its heart
    if (CH.legion) { const L = CH.legion; L.g.visible = CH.legionA > .01; if (L.g.visible) { const w = g.wpos({ br: "church", s: CH.legionS, lat: -1.4 }); L.g.position.set(w.x, w.y, w.z); x.face(L.g, w, -1, .25, 1); L.anim.update(dt);
      L.mats.forEach((m) => { m.opacity = CH.legionA * .92; m.depthWrite = CH.legionA > .9; }); L.g.scale.setScalar(.6 + .4 * CH.legionA);
      if (Math.random() < dt * 14 * CH.legionA) FX.puff(w.x + (Math.random() - .5) * 2.5, w.y + Math.random() * 4.5, w.z + (Math.random() - .5) * 1.5, { s: 1.6, life: 2.5, vy: .6, c0: [.05, .02, .05], c1: [.12, .06, .1], a: .7 });
      if (Math.random() < dt * 6) FX.flash(w.x, w.y + 3.2, w.z + 1, 0xc02030, 5 * CH.legionA, .25, 14); } }
    if (CH.lash) { CH.lash.t += dt; CH.lash.m.material.opacity = Math.max(0, 1 - CH.lash.t / .45); if (CH.lash.t > .45) { root.remove(CH.lash.m); CH.lash = null; } }
  };
  function mood(inC) { const x = X(), sc = G().scene; if (!x) return;
    if (inC) { saved = saved || { hc: x.hemi.color.clone(), hg: x.hemi.groundColor.clone(), hi: x.hemi.intensity, ac: x.ambL.color.clone(), ai: x.ambL.intensity, mi: x.moon.intensity, mc: x.moon.color.clone(), fc: sc.fog.color.clone(), fn: sc.fog.near, ff: sc.fog.far };
      x.hemi.color.set(0xc8b49c); x.hemi.groundColor.set(0x3a2418); x.ambL.color.set(0x4a3434); x.moon.color.set(0xa8b8ff); sc.fog.color.set(0x0c0810); sc.fog.near = 40; sc.fog.far = 140; }
    else if (saved) { x.hemi.color.copy(saved.hc); x.hemi.groundColor.copy(saved.hg); x.hemi.intensity = saved.hi; x.ambL.color.copy(saved.ac); x.ambL.intensity = saved.ai; x.moon.intensity = saved.mi; x.moon.color.copy(saved.mc); sc.fog.color.copy(saved.fc); sc.fog.near = saved.fn; sc.fog.far = saved.ff; } }
  // camera: side-on in the nave; as you near the chancel it swings west and turns to face the altar and the cross
  CH.cam = function (want, look, dt) {
    const E = G().E; const tgt = CH.yawT != null ? CH.yawT : sstep(20, 27.5, E.s) * .6; CH.yaw = lerp(CH.yaw, tgt, 1 - Math.exp(-dt * 1.8)); const yk = CH.yaw;
    const lx = clamp(E.g.position.x, CX + 3.2, CX + 30) + yk * 1.6, ly = 2.45 + E.y * .4 + yk * .2, lz = CZ - .3 * yk;
    const ang = yk * .55, dist = 15.5 + yk * 2; look.set(lx, ly, lz); want.set(lx - Math.sin(ang) * dist, ly + .55, lz + Math.cos(ang) * dist);
  };
  CH.lashTo = function (from, to) { const c = new T.CatmullRomCurve3([from, from.clone().lerp(to, .5).add(new T.Vector3(0, 1.2, 0)), to]); const m = new T.Mesh(new T.TubeGeometry(c, 20, .07, 6), new T.MeshBasicMaterial({ color: 0x400010, transparent: true }));
    if (CH.lash) root.remove(CH.lash.m); root.add(m); CH.lash = { m, t: 0 }; FX.spark(to.x, to.y, to.z, 14, [1, .2, .2], 5); };
  CH.shatter = function () { CH.broken = 1; for (const p of CH.panes) { p.visible = false; FX.spark(p.position.x, p.position.y, p.position.z + .3, 10, [[.3, .4, 1], [1, .25, .2], [1, .8, .3]][Math.random() * 3 | 0], 5); } };
  CH.legionPos = () => { const w = G().wpos({ br: "church", s: CH.legionS, lat: -1.4 }); return new T.Vector3(w.x, w.y, w.z); };

  // ---------------- the Prologue ----------------
  const stages = ["intro", "mira", "family", "attack", "fight", "legion", "vigil", "exit"];
  CH.begin = function (from = "intro") { const g = G(), E = g.E, x = X(), S = ST(); CH.buildCast();
    E.br = "church"; E.s = 27.6; E.lat = 0; E.latT = 0; E.y = 0; E.vs = 0; E.f = 1; E.hp = E.maxhp; x.came = {}; x.snapCam = 1; x.areaT = 0;
    g.checkpoint = { br: "church", s: 14, name: "the church of St Lucy" }; S.lockE(); S.kneelE(); S.black = 1; S.blackT = 1; S.mus = "adoramus";
    S.run(prologue(Math.max(0, stages.indexOf(from))), "prologue"); };
  function clearFoes() { return !G().foes.some((e) => e.br === "church" && e.alive && !e.subdued && !e.gone); }
  function spawnC(kind, s) { const e = G().spawn(kind, "church", s); e.active = 1; e.st = kind === "imp" ? "hover" : kind === "hound" ? "prowl" : "chase"; const w = G().wpos(e); FX.puff(w.x, w.y + 1, w.z, { s: 1.5, life: 1.5, vy: 1, c0: [.1, .05, .08], c1: [.2, .1, .1], a: .7 }); return e; }
  function* prologue(from) {
    const g = G(), E = g.E, S = ST(), Mi = CH.mira, Tm = CH.tomas, An = CH.anselm, Ct = CH.count;
    const place = (a, s, lat, f, vis = 1) => { a.s = s; a.lat = lat; a.f = f; a.vis = vis; a.tgt = null; a.carry = null; a.y = 0; };
    const later = (st) => from <= stages.indexOf(st);
    if (from > 0) { S.black = 0; S.blackT = 0; } // debug starts skip the card
    // stage setup when starting mid-way (debug)
    if (from >= 2) { place(Mi, 15, -.6, -1); S.pose(Mi, "Idle_Loop"); CH.light(CH.topCandle, 1); }
    if (from >= 3) { place(Tm, 11.4, .2, 1); place(An, 9.8, .3, 1); CH.flags.sword = 1; E.s = 12.6; S.freeE(); }
    if (from >= 5) { for (const c of CH.cands) if (c !== CH.lamp) CH.light(c, 0); CH.darkT = 1; place(Ct, .8, .3, 1); CH.shatter(); }

    if (later("intro")) {
      S.boxT = 1; S.zoomT = .95; CH.yawT = 1; S.focus = CH.crossPos; S.focusKT = .12;
      yield* S.card("MERCY", "The church of St Lucy, Valcorvo. Holy Week, in the Year of Our Lord 1300.", 4.4);
      yield* S.fade(0, 2.4);
      yield* S.holdSeq("pray", [[0, "", "Adoramus te, Christe, et benedicimus tibi,", 1], [2.2, "", "quia per sanctam crucem tuam redemisti mundum.", 1], [4.4, "", "We adore You, O Christ, and we bless You,", 1], [6.6, "", "because by Your holy Cross You have redeemed the world.", 1]], 8.8,
        { onP: (p) => { CH.raysT = p; } });
      yield 1.0; CH.raysT = 0; S.focusKT = 0; S.zoomT = 1; S.boxT = 0; CH.yawT = null; S.freeE(); g.toast("Walk with ← → or A / D (left stick on a pad).", 4);
    }
    if (later("mira")) {
      yield 1.4; CH.doorT = 1; g.sfx("step", 2); place(Mi, .5, .3, 1); S.mus = "ave"; yield .5;
      S.go(Mi, Math.max(1.5, E.s - 1.4), 3.4, "Jog_Fwd_Loop"); yield () => Mi.tgt == null || Math.abs(Mi.s - E.s) < 1.6; Mi.tgt = null; S.pose(Mi, "Idle_Loop"); Mi.f = Math.sign(E.s - Mi.s) || 1; CH.doorT = 0;
      yield* S.say([["MIRA", "Elias! Papa says we leave at first light! Rome, Elias. Rome!"]]);
      yield* S.walk(Mi, 15.0, 3.2, "Jog_Fwd_Loop"); Mi.f = -1; Mi.lat = -.6;
      for (let i = 0; i < 3; i++) { for (let k = 0; k < 20; k++) { Mi.y = Math.sin(k / 20 * Math.PI) * .28; yield 1 / 60; } } Mi.y = 0;
      yield* S.say([["MIRA", "Mamma's candle is the top one. I can't reach it…"]]);
      yield* S.interact("Lift her", "church", 14.6, 1.4);
      S.lockE(); E.s = 13.85; E.f = 1; E.anim.play("Spell_Simple_Idle_Loop", { fade: .3 }); place(Mi, 14.12, -.45, 1); Mi.toward = -.6; S.pose(Mi, "Idle_Loop");
      for (let k = 0; k < 30; k++) { Mi.y = k / 30 * 1.02; yield 1 / 60; } S.pose(Mi, "Interact", { once: 1, restart: 1 }); yield .7;
      CH.light(CH.topCandle, 1); g.sfx("pick"); g.goldFlash = .25; yield .8; S.pose(Mi, "Idle_Loop");
      yield* S.say([["MIRA", "For Mamma. Do you think she can see it?"], ["ELIAS", "We pray for her, Mira. And she prays for us."], ["MIRA", "Then she'll pray for us all the way to Rome."]]);
      for (let k = 0; k < 24; k++) { Mi.y = (1 - k / 24) * 1.02; yield 1 / 60; } place(Mi, 15.0, -.6, -1); Mi.toward = .3; S.freeE();
    }
    if (later("family")) {
      yield .8; CH.doorT = 1; g.sfx("step", 2); place(Tm, .4, .4, 1); place(An, .1, -.1, 1); yield .3;
      S.go(Tm, 11.4, 1.7); S.go(An, 9.8, 1.5); yield () => Tm.tgt == null && An.tgt == null; CH.doorT = 0; Tm.f = 1; An.f = 1;
      yield* S.say([["TOMAS", "There you are, both of you. Elias, come here. I have something for you."]]);
      yield* S.interact("Take it", "church", Tm.s + .4, 1.4);
      S.lockE(); E.f = Math.sign(Tm.s - E.s) || -1; CH.flags.sword = 1; g.sfx("block", .5); Tm.m.anim.play("Idle_Talking_Loop", { fade: .3 });
      yield* S.say([["TOMAS", "My father's sword. He carried it home from the wars, hung it over the door, and never drew it in anger again."], ["TOMAS", "Pray God you never need it. But the road to Rome is long, and a brother keeps his sister safe."],
        ["FATHER ANSELM", "Before a journey, a blessing. Kneel, children."]]);
      S.pose(Tm, "Idle_Loop"); E.f = -1; S.go(Mi, E.s + .75, 2.6, "Jog_Fwd_Loop"); S.go(Tm, E.s - .1, 1.2); yield () => Mi.tgt == null && Tm.tgt == null; Mi.lat = -.35; Tm.lat = .6; Mi.f = -1; Tm.f = -1; S.kneelE(); S.pose(Mi, "kneel"); S.pose(Tm, "kneel"); An.f = 1; An.m.anim.play("Spell_Simple_Idle_Loop", { fade: .4 }); S.boxT = 1;
      yield* S.say([["FATHER ANSELM", "Benedicat vos omnipotens Deus, Pater, et Filius, et Spiritus Sanctus."], ["", "Amen."]]);
      S.pose(An, "Idle_Loop"); S.pose(Tm, "Idle_Loop"); S.mus = ""; S.boxT = 0;
    }
    if (later("attack")) {
      yield .9; g.sfx("bell", 1.2); g.sfx("boom", .5); g.shake = 1; yield 2.2; S.mus = "dread";
      yield* S.say([["FATHER ANSELM", "The bell… there is no one in the tower."]]);
      E.anim.play("Idle_Loop", { fade: .3 }); E.f = 1; S.pose(Mi, "Crouch_Idle_Loop"); S.go(Mi, 14.8, 2.5);
      for (const c of CH.cands) { if (c === CH.lamp || c.f.kind === "out") continue; CH.light(c, 0); g.sfx("step", .8); CH.darkT = Math.min(1, CH.darkT + .09); yield .32; } CH.darkT = 1;
      yield* S.say([["FATHER ANSELM", "The sanctuary lamp still burns. He is here. Do not be afraid."]]);
      CH.doorFast = 1; CH.doorT = 1; g.whiteFlash = .8; g.shake = 1.4; g.sfx("boom"); FX.flash(CX - 1, 2, CZ, 0xff7a2a, 30, .8, 20); place(Ct, .8, .3, 1); S.pose(Ct, "Idle_Loop"); yield 1.1; CH.doorFast = 0;
      yield* S.say([["COUNT RUGGERO", "Good evening, Father Anselm. I have come for what you keep behind that little door."], ["FATHER ANSELM", "You will not touch Him, Ruggero."], ["COUNT RUGGERO", "Then I will take something else."]]);
      CH.shatter(); g.sfx("block", 1.4); g.sfx("shriek"); g.shake = 1; spawnC("imp", 6); spawnC("imp", 21);
      yield* S.say([["TOMAS", "Elias! Stay by your sister!"]]);
      S.go(An, 28.6, 2.2); An.lat = -1.0; S.go(Tm, 15.6, 2.2); Tm.lat = .3; S.pose(Mi, "Crouch_Idle_Loop");
    }
    if (later("fight")) {
      S.mus = "battle"; S.freeE(); E.flasks = Math.max(E.flasks, 3); g.toast("Strike with X or J (□ on a pad). Three strikes make a combo.", 5);
      if (!G().foes.some((e) => e.br === "church" && e.alive)) { spawnC("imp", 6); spawnC("imp", 21); }
      yield () => clearFoes(); yield .8;
      g.toast("Block with C, roll with Shift. Throw holy water with V. Hold F to pray when you are hurt.", 5.5); spawnC("cultist", 2.5); spawnC("imp", 9); spawnC("imp", 24);
      yield () => clearFoes(); yield .8; spawnC("hound", 1.5); spawnC("hound", 3); spawnC("imp", 22);
      yield () => clearFoes(); yield .8;
    }
    if (later("legion")) {
      S.lockE(); S.mus = "dread"; S.boxT = 1; yield* S.fade(1, .5);
      E.s = 10.2; E.f = 1; E.vs = 0; E.anim.play("Sword_Idle"); place(Mi, 14.6, -.5, -1); S.pose(Mi, "Crouch_Idle_Loop"); place(Tm, 13.4, .1, 1); S.pose(Tm, "Idle_Loop"); place(Ct, 3.4, .5, 1); place(An, 28.9, -1.0, -1); S.pose(An, "Idle_Loop");
      for (const e of G().foes) if (e.br === "church" && e.alive) e.alive = 0; X().snapCam = 1;
      yield* S.fade(0, .6);
      S.focus = P(15.2, 2.9, -.6); S.focusKT = 1; S.zoomT = 1.28;
      yield* S.say([["COUNT RUGGERO", "Enough. Legion. Come and take what is mine."]]);
      g.sfx("growl", 1.4); g.shake = 1.2; for (let i = 0; i < 80; i++) { CH.legionA = i / 80; yield 1 / 60; } CH.legionA = 1; CH.legion.anim.play("Idle_Loop");
      yield* S.say([["", "It towers over the arches, a darkness made of many. The lamps shrink from it."]]);
      E.anim.play("Sword_Attack", { once: 1, restart: 1 }); E.vs = 3; yield .3; E.vs = 0; { const p = CH.legionPos(); FX.spark(p.x, p.y + 1.5, p.z + .5, 16, [.8, .2, .3], 4); } g.sfx("block"); yield .6; g.toast("It does not feel the blade.", 2.4); yield 1.2;
      // the lash: Tomas throws himself between it and his daughter
      CH.legion.anim.play("Spell_Simple_Shoot", { once: 1, restart: 1 }); S.go(Tm, 14.3, 6, "Jog_Fwd_Loop"); yield .35;
      { const w = G().wpos(Tm); CH.lashTo(CH.legionPos().add(new T.Vector3(0, 3.2, 0)), new T.Vector3(w.x, w.y + 1.2, w.z)); }
      g.whiteFlash = .6; g.shake = 1.6; g.hitstop = .25; g.sfx("hurt"); g.sfx("growl"); Tm.tgt = null; Tm.f = 1; Tm.m.anim.play("Death01", { once: 1, restart: 1 }); Tm.idle = "Death01"; yield 1.2;
      yield* S.say([["MIRA", "PAPA!"]]);
      S.go(Ct, 14.0, 3.4); yield () => Ct.tgt == null; Mi.carry = Ct; Mi.m.anim.play("Jump_Loop"); g.sfx("shriek", .6);
      yield* S.say([["MIRA", "Elias! ELIAS!"]]);
      E.anim.play("Jog_Fwd_Loop"); E.f = 1; for (let i = 0; i < 18; i++) { E.vs = 6; yield 1 / 60; } E.vs = 0;
      { const w = G().wpos(E); CH.lashTo(CH.legionPos().add(new T.Vector3(0, 3.2, 0)), new T.Vector3(w.x, w.y + 1.2, w.z)); }
      g.sfx("hurt"); g.shake = 1.4; g.redFlash = .6; E.vy = 5; E.onG = 0; for (let i = 0; i < 24; i++) { E.vs = -6; yield 1 / 60; } E.vs = 0; E.anim.play("Death01", { once: 1, restart: 1 }); E.lying = 1; yield 1.2;
      yield* S.say([["COUNT RUGGERO", "Your father died for a box of bread. I will give this child a better father."]]);
      Ct.f = -1; yield* S.walk(Ct, .5, 2.6); CH.doorT = 1; Ct.vis = 0; Mi.vis = 0; Mi.carry = null; g.sfx("boom", .4); yield .6; CH.doorT = 0;
      // Father Anselm: the Hosts must not be profaned; he consumes them, then turns on the darkness
      CH.aumbryT = 1; An.f = -1; An.toward = -1; An.m.anim.play("Interact", { once: 1, restart: 1 }); yield .9; CH.pyx.visible = false; yield .4;
      yield* S.say([["", "Father Anselm takes the pyx from the aumbry and reverently consumes the Hosts, so that nothing may be profaned."], ["FATHER ANSELM", "He is safe now, within me. You will not have Him."]]);
      An.toward = .3; yield* S.walk(An, 22.4, 1.6); An.f = -1; An.m.anim.play("Spell_Simple_Idle_Loop", { fade: .3 });
      yield* S.say([["FATHER ANSELM", "Vade retro, Satana!"]]);
      g.whiteFlash = 1; g.sfx("michael"); g.shake = 1.4; CH.flash = 40; { const w = G().wpos(An); FX.holy(w.x, w.y + 1.6, w.z, 60, 4); FX.ring && FX.ring(w.x, w.y + .2, w.z, 9, 0xffe0a0, .8); }
      g.sfx("shriek", 1.2); for (let i = 0; i < 90; i++) { CH.legionA = 1 - i / 90; CH.legionS -= .03; yield 1 / 60; } CH.legionA = 0;
      S.pose(An, "kneel"); yield 1.6; // spent, he sinks to his knees
      S.mus = ""; S.focusKT = 0; S.zoomT = 1; yield 1.4;
    }
    if (later("vigil")) {
      if (from === stages.indexOf("vigil")) { place(Tm, 14.3, .1, 1); Tm.m.anim.play("Death01", { once: 1, at: .99 }); Tm.idle = "Death01"; place(An, 22.4, .3, -1); S.pose(An, "kneel"); CH.darkT = 1; CH.flags.sword = 1; }
      E.lying = 0; S.boxT = 0; S.freeE(); g.toast("Go to your father.", 3.5);
      yield* S.interact("Papa", "church", Tm.s + .6, 1.4);
      S.lockE(); E.s = Tm.s - .55; E.f = 1; S.kneelE(); S.mus = "requiem"; S.boxT = 1; S.zoomT = .62; S.focus = P(Tm.s, 1.0, Tm.lat); S.focusKT = .5;
      An.f = -1; An.s = Tm.s + 1.9; An.lat = -.2; S.pose(An, "kneel"); An.toward = .4;
      yield* S.holdSeq("stay with him", [[0, "TOMAS", "Elias… is she…?"], [2.4, "ELIAS", "They took her, Papa."], [4.8, "TOMAS", "Then bring her home. Promise me."], [7.2, "ELIAS", "I promise. I promise."],
        [9.6, "FATHER ANSELM", "Per istam sanctam unctionem et suam piissimam misericordiam, indulgeat tibi Dominus quidquid deliquisti.", 1, () => { An.m.anim.play("Interact", { once: 1, restart: 1, speed: .5 }); const w = G().wpos(Tm); FX.holy(w.x, w.y + .5, w.z, 14, .8); }],
        [13.4, "", "Through this holy anointing and His most tender mercy, may the Lord forgive you whatever you have done wrong.", 1],
        [17.2, "TOMAS", "Don't let them teach you to hate, son. Hate is theirs…"], [20, "TOMAS", "…tell Mira… your mother… we…"]], 23,
        { heart: 1, onP: (p) => { S.dimT = p * .5; } });
      yield 2.4; S.dimT = .3;
      yield* S.say([["FATHER ANSELM", "Elias. Listen. My strength is going."],
        ["FATHER ANSELM", "Take this letter to Rome, to the Cardinal Penitentiary, before Easter. Ruggero has sold himself to the Father of Lies. He goes to Rome for the Jubilee, and he means harm to all of it."],
        ["FATHER ANSELM", "Whatever the Enemy promises you, it is a lie. Christ has already won. Go with God, my son."], ["FATHER ANSELM", "In manus tuas, Domine, commendo spiritum meum."]]);
      An.m.anim.play("Death01", { once: 1, restart: 1, speed: .5 }); An.idle = "Death01"; yield 2.2; CH.light(CH.lamp, 0); yield 1.6;
      yield* S.say([["", "Father Anselm is dead. The sanctuary lamp goes out: there is no longer anything in the aumbry for it to keep watch over."]]);
      S.dimT = 0; S.boxT = 0; S.zoomT = 1; S.focusKT = 0; S.freeE(); g.toast("Take your father's chisel.", 3.5);
      yield* S.interact("Take the chisel", "church", Tm.s + .6, 1.4);
      g.sfx("pick"); g.toast("Your father's chisel. You will carry it all the way to Rome.", 4); yield 1.6;
    }
    if (later("exit")) {
      CH.flags.sword = 1; S.mus = "kyrie"; CH.doorT = 1; g.sfx("step", 2); g.toast("The door. Mira is out there.", 3.5); S.freeE();
      yield () => E.s < 1.0; S.lockE(); yield* S.fade(1, 1.2); S.mus = "";
      yield* S.card("I. The Burning Valley", "Follow the Count's riders into the hills. Bring her home.", 3.6);
      CH.leave(); yield .1; yield* S.fade(0, 1.2);
    }
  }
  CH.leave = function () { const g = G(), E = g.E, x = X(), S = ST(); S.flags.prologueDone = 1; S.mus = null; S.boxT = 0; S.dimT = 0; S.zoomT = 1; S.focusKT = 0;
    E.br = "road"; E.s = 3; E.lat = 0; E.y = 0; E.vs = 0; E.f = 1; E.hp = E.maxhp; E.flasks = E.maxFl; E.lying = 0; x.came = {}; x.snapCam = 1; g.checkpoint = { br: "road", s: 3, name: "the road" };
    E.st = "free"; E.anim.play("Idle_Loop", { restart: 1 }); x.startGame(); };
  // debug: STORY/CHURCH entry points (see V3DBG usage in the report)
  CH.debug = function (stage) { for (const c of ST().scripts) c.done = 1; const d = G().dlg; if (d) { d.lines = [["", "… … …"]]; d.i = 0; d.n = 9; d.cb = null; } ST().hold = null; ST().prompt = null; CH.begin(stage); };
})();
