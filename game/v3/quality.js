// MERCY 2.5D — quality presets, automatic 60 fps governor and the ?fps overlay.
//   Presets low / med / high / ultra: ?q=<name> (stored in SAVE 'quality'), otherwise SAVE, otherwise MOBILE ? low : high.
//   The governor never drops to 30 fps: when frames run long it lowers, in this order,
//   1) render resolution (pixel ratio), 2) shadow map size + shadow distance, 3) particles and small props / foliage density.
//   When there is headroom for a while it climbs back up one notch, with back-off if the climb causes drops again.
//   ?fps shows frame ms (avg / worst), fps, draw calls, triangles, pixel ratio, governor level.  ?nogov disables the governor.
(function () {
  "use strict";
  const qs = location.search;
  const MOBILE = matchMedia("(pointer: coarse)").matches || /Android|iPhone|iPad/i.test(navigator.userAgent) || /[?&]mobile/.test(qs);
  const PRESETS = {
    //        pixel-ratio cap / floor, shadow map, shadow box scale, particles, props (small scatter draw distance), draw distance, texture set, anisotropy, triplanar, fire lights, heat shimmer
    low:   { chunk: 84, prMax: 1,    prMin: .5,  shadow: 1024, shDist: .75, particles: .5,  props: .6,  draw: .7,  tex: "s", aniso: 2,  tri: 0, lights: 4, shimmer: 0 },
    med:   { prMax: 1,    prMin: .6,  shadow: 1024, shDist: .9,  particles: .75, props: .8,  draw: .9,  tex: "s", aniso: 4,  tri: 0, lights: 5, shimmer: 0 },
    high:  { prMax: 1.5,  prMin: .65, shadow: 2048, shDist: 1,   particles: 1,   props: 1,   draw: 1,   tex: "",  aniso: 8,  tri: 1, lights: 7, shimmer: 1 },
    ultra: { prMax: 2,    prMin: .75, shadow: 4096, shDist: 1.15, particles: 1,  props: 1.2, draw: 1.15, tex: "", aniso: 16, tri: 1, lights: 8, shimmer: 1 },
  };
  const m = qs.match(/[?&]q=(low|med|high|ultra)/);
  let name = m ? m[1] : null;
  try { if (name && window.SAVE) SAVE.set("quality", name); if (!name && window.SAVE) name = SAVE.get("quality", null); } catch (e) {}
  if (!PRESETS[name]) name = MOBILE ? "low" : "high";
  const P = Object.assign({}, PRESETS[name]);
  const dpr = window.devicePixelRatio || 1;
  const Q = window.QUAL = { name, P, PRESETS, MOBILE, level: 0, pr: Math.min(dpr, P.prMax), particles: P.particles, props: P.props, draw: P.draw, shadowK: 1, gov: !/[?&]nogov/.test(qs) };

  // ---- governor ladder: each rung is a full state, so stepping down/up is just an index ----
  const prTop = Math.min(dpr, P.prMax), rungs = [];
  { const prs = []; for (let k = 1; k >= .5; k -= .1) { const v = Math.max(P.prMin, +(prTop * k).toFixed(3)); if (!prs.length || v < prs[prs.length - 1] - .01) prs.push(v); }
    for (const pr of prs) rungs.push({ pr, sh: 1, shD: 1, part: 1, props: 1 });
    const lo = prs[prs.length - 1];
    rungs.push({ pr: lo, sh: .5, shD: .85, part: 1, props: 1 });                      // shadows: half-size map, tighter box
    rungs.push({ pr: lo, sh: .5, shD: .7, part: .7, props: .8 });                     // particles + small props
    rungs.push({ pr: lo, sh: .25, shD: .6, part: .5, props: .6 });
    rungs.push({ pr: lo, sh: .25, shD: .55, part: .35, props: .45 }); }
  Q.rungs = rungs;
  let R = null, moon = null, onPR = null, shBox = null;
  function apply(i) {
    i = Math.max(0, Math.min(rungs.length - 1, i)); Q.level = i; const r = rungs[i];
    if (R && Math.abs(R.getPixelRatio() - r.pr) > .001) { R.setPixelRatio(r.pr); Q.pr = r.pr; if (onPR) onPR(r.pr); }
    if (moon) { const want = Math.max(256, Math.round(P.shadow * r.sh)); if (moon.shadow.mapSize.x !== want) { moon.shadow.mapSize.set(want, want); if (moon.shadow.map) { moon.shadow.map.dispose(); moon.shadow.map = null; } }
      const k = P.shDist * r.shD; Object.assign(moon.shadow.camera, { left: -shBox.l * k, right: shBox.r * k, top: shBox.t * k, bottom: -shBox.b * k }); moon.shadow.camera.updateProjectionMatrix(); Q.shadowK = k; }
    Q.particles = P.particles * r.part; Q.props = P.props * r.props; Q.draw = P.draw * (r.props < 1 ? .9 + .1 * r.props : 1);
    if (window.FX) FX.Q = Q.particles;
    if (window.W3) { W3.propK = Q.props; W3.drawK = Q.draw; }
  }
  // init: called by game.js once the renderer and moon exist. onPixelRatio(pr) lets the game rescale particles / outlines.
  Q.init = function (renderer, moonLight, onPixelRatio) {
    R = renderer; moon = moonLight; onPR = onPixelRatio;
    shBox = { l: -moon.shadow.camera.left, r: moon.shadow.camera.right, t: moon.shadow.camera.top, b: -moon.shadow.camera.bottom };
    apply(0); if (overlay) overlay.style.display = "block";
  };
  Q.set = function (n) { if (!PRESETS[n]) return; try { SAVE.set("quality", n); } catch (e) {} location.search = location.search.replace(/[?&]q=\w+/, "") + (location.search ? "&" : "?") + "q=" + n; };

  // ---- frame timing: call Q.frame(dtMs) once per rAF ----
  // vsync quantises dt to the display period, so "over budget" = dt above ~1.1 frame; "headroom" can only be probed by stepping up.
  const win = []; let acc = 0, cool = 0, good = 0, backoff = 6, lastUp = -1, upAt = 0, clock = 0, worst = 0, fpsN = 0, fpsT = 0, fps = 0;
  const BUDGET = 1000 / 60;
  Q.frame = function (dtMs) {
    if (!(dtMs > 0) || dtMs > 250) return; // tab switch / load hitch: ignore
    clock += dtMs / 1000; fpsN++; fpsT += dtMs; if (fpsT >= 500) { fps = fpsN * 1000 / fpsT; fpsN = 0; fpsT = 0; }
    win.push(dtMs); acc += dtMs; if (win.length > 45) acc -= win.shift();
    worst = Math.max(worst * .995, dtMs);
    if (!Q.gov || !R || win.length < 45) return;
    const avg = acc / win.length; let slow = 0; for (const v of win) if (v > BUDGET * 1.35) slow++;
    cool -= dtMs / 1000;
    if (cool <= 0 && (avg > BUDGET * 1.12 || slow > 6)) {         // dropping frames: step down
      if (Q.level < rungs.length - 1) { if (lastUp >= 0 && clock - upAt < 4) backoff = Math.min(60, backoff * 2); apply(Q.level + 1); lastUp = -1; }
      cool = .9; good = 0; win.length = 0; acc = 0; return; }
    if (avg < BUDGET * 1.04 && slow === 0) good += dtMs / 1000; else good = Math.max(0, good - dtMs / 500);
    if (good > backoff && Q.level > 0 && cool <= 0) { apply(Q.level - 1); lastUp = Q.level; upAt = clock; good = 0; cool = 1.5; win.length = 0; acc = 0; }
  };

  // ---- distant-character LOD for the render only (visibility restored right after, so game logic never sees it) ----
  const hidden = [], noSh = [];
  // small standalone props/NPC groups (pickups, shrines, villagers) drawn as many separate meshes: skip them when far away
  let small = [], smallT = 0; const _b = new THREE.Box3(), _s = new THREE.Vector3();
  function scanSmall(scene, foes) { small = []; const fg = new Set((foes || []).map((e) => e.m && e.m.g));
    for (const o of scene.children) { if (!o.isGroup && !(o.isMesh && o.children.length)) continue; if (fg.has(o) || o.isScene) continue; let n = 0; o.traverse((c) => { if (c.isMesh) n++; }); if (n < 3) continue;
      _b.setFromObject(o); if (_b.isEmpty()) continue; _b.getSize(_s); if (Math.max(_s.x, _s.y, _s.z) < 5) { const c = _b.getCenter(new THREE.Vector3()); small.push([o, c.x - o.position.x, c.z - o.position.z]); } } }
  Q.preRender = function (cam, foes) {
    const sc = window.V3DBG && V3DBG.scene; const now = performance.now();
    if (sc) { if (now - smallT > 2000) { smallT = now; scanSmall(sc, foes); } const lim = (Q.MOBILE ? 34 : 48) * Q.draw;
      for (const [o, ox, oz] of small) if (o.visible && o.parent && Math.hypot(o.position.x + ox - cam.position.x, o.position.z + oz - cam.position.z) > lim) { o.visible = false; hidden.push(o); } }
    if (!foes) return; const far = (Q.MOBILE ? 38 : 50) * Q.draw, shd = 20 * Q.shadowK, cx = cam.position.x, cz = cam.position.z;
    for (const e of foes) { const g = e.m && e.m.g; if (!g || !g.visible) continue; const d = Math.hypot(g.position.x - cx, g.position.z - cz);
      if (d > far) { g.visible = false; hidden.push(g); }
      else if (d > shd) g.traverse((o) => { if (o.castShadow) { o.castShadow = false; noSh.push(o); } }); }
  };
  Q.postRender = function () { for (const g of hidden) g.visible = true; for (const o of noSh) o.castShadow = true; hidden.length = 0; noSh.length = 0; };

  // ---- ?fps overlay ----
  let overlay = null;
  if (/[?&]fps/.test(qs)) {
    overlay = document.createElement("div");
    overlay.style.cssText = "position:fixed;left:6px;top:6px;z-index:99;font:11px/1.3 monospace;color:#e8ffe0;background:rgba(0,0,0,.55);padding:4px 6px;pointer-events:none;white-space:pre;display:none";
    document.addEventListener("DOMContentLoaded", () => document.body.appendChild(overlay)); if (document.body) document.body.appendChild(overlay);
  }
  let ovT = 0;
  Q.stats = function () { const i = R ? R.info.render : { calls: 0, triangles: 0 }; return { fps: +fps.toFixed(1), ms: win.length ? +(acc / win.length).toFixed(2) : 0, worst: +worst.toFixed(1), calls: i.calls, tris: i.triangles, pr: Q.pr, level: Q.level, preset: name }; };
  Q.afterRender = function () {
    if (!overlay) return; const now = performance.now(); if (now - ovT < 250) return; ovT = now;
    const s = Q.stats();
    overlay.textContent = `${s.fps.toFixed(0)} fps  ${s.ms.toFixed(1)} ms (worst ${s.worst.toFixed(0)})\ncalls ${s.calls}  tris ${(s.tris / 1000).toFixed(0)}k\n${name}  L${s.level}/${rungs.length - 1}  pr ${s.pr.toFixed(2)}  sh ${moon ? moon.shadow.mapSize.x : 0}${Q.gov ? "" : "  (gov off)"}`;
  };
})();
