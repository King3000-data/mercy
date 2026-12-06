// MERCY 2.5D — ambience & sampled SFX (Agent AUDIO).
// Positional fire (crackle bed + roar, louder and panned toward the nearest burning houses), random pops/snaps,
// timber groans, roof-collapse crashes, wind that follows the FX gusts, crows, a distant alarm bell, night crickets,
// and a generated stone-nave impulse response (ConvolverNode) that wets every game sfx inside the church.
// game.js calls AUD.init(AC, master) once the AudioContext exists, AUD.update(dt) every frame, and routes sfx() through AUD.sfxIn.
// Samples: game/audio/sfx (CC0 / CC BY / CC BY-SA, see game/audio/sfx/CREDITS.md). Decoded once; one-shot voices are capped.
(function () {
  "use strict";
  const AUD = window.AUD = { on: 0, sfxIn: null };
  const NAMES = ["fire_loop", "fire_roar", "pops", "snap1", "snap2", "snap3", "snap4", "creak1", "creak2", "collapse", "wind", "crows", "bell", "crickets"];
  const R = Math.random, clamp = (v, a, b) => (v < a ? a : v > b ? b : v);
  let AC = null, out = null, amb = null, lp = null, rev = null, revSend = null, live = 0, MAXV = 8;
  const buf = {}, L = {}; // decoded buffers, looping voices {g, p}
  const st = { fireL: null, crowT: 12, bellT: 40, creakT: 6, popAcc: 0, interior: 0 };

  // stone nave impulse: ~2.6 s decaying noise, early reflections, highs die faster than lows
  function impulse(sec) {
    const sr = AC.sampleRate, n = (sr * sec) | 0, b = AC.createBuffer(2, n, sr);
    for (let c = 0; c < 2; c++) { const d = b.getChannelData(c); let y = 0;
      for (let i = 0; i < n; i++) { const t = i / n, a = .55 - .5 * t; y += a * ((R() * 2 - 1) - y); // one-pole lowpass that darkens with time
        d[i] = y * Math.pow(1 - t, 2.4) * (i < sr * .01 ? i / (sr * .01) : 1); }
      for (const [ms, g] of [[19, .5], [31, .38], [47, .3], [63, .22]]) { const k = (sr * ms / 1000 + c * 37) | 0; if (k < n) d[k] += g * (c ? -1 : 1); } }
    return b;
  }
  function loop(name, gain0) {
    const b = buf[name]; if (!b || L[name]) return;
    const s = AC.createBufferSource(); s.buffer = b; s.loop = true; const g = AC.createGain(); g.gain.value = gain0 || 0;
    const p = AC.createStereoPanner ? AC.createStereoPanner() : null; s.connect(g); if (p) { g.connect(p); p.connect(amb); } else g.connect(amb);
    s.start(AC.currentTime, R() * b.duration * .9); L[name] = { s, g, p };
  }
  // one-shot: gain, pan -1..1, playback rate, delay s, optional lowpass Hz (distance)
  function shot(name, gain, pan = 0, rate = 1, delay = 0, lpHz = 0, dest) {
    const b = buf[name]; if (!AC || !b || live >= MAXV || gain < .004) return;
    const s = AC.createBufferSource(); s.buffer = b; s.playbackRate.value = rate; const g = AC.createGain(); g.gain.value = gain;
    let node = s; if (lpHz) { const f = AC.createBiquadFilter(); f.type = "lowpass"; f.frequency.value = lpHz; s.connect(f); node = f; }
    node.connect(g); let last = g; if (AC.createStereoPanner) { const p = AC.createStereoPanner(); p.pan.value = clamp(pan, -1, 1); g.connect(p); last = p; }
    last.connect(dest || amb); live++; s.onended = () => { live--; try { last.disconnect(); } catch (e) {} };
    s.start(AC.currentTime + delay);
  }
  AUD.shot = shot;
  AUD.init = function (ac, master) {
    if (AC) return; AC = ac; MAXV = window.V3MOBILE ? 5 : 8;
    try {
      out = AC.createGain(); out.gain.value = 1; out.connect(master);
      lp = AC.createBiquadFilter(); lp.type = "lowpass"; lp.frequency.value = 18000; lp.connect(out);
      amb = AC.createGain(); amb.gain.value = 0; amb.connect(lp); // fades in once samples arrive
      rev = AC.createConvolver(); rev.buffer = impulse(2.6); const wet = AC.createGain(); wet.gain.value = .9; rev.connect(wet); wet.connect(master);
      revSend = AC.createGain(); revSend.gain.value = 0; revSend.connect(rev);
      const sIn = AC.createGain(); sIn.connect(master); sIn.connect(revSend); AUD.sfxIn = sIn;
      amb.connect(revSend); // crackle/creaks also ring in the nave when heard from inside
    } catch (e) { return; }
    AUD.on = 1; const ext = (() => { try { return new Audio().canPlayType('audio/ogg; codecs="opus"') ? ".ogg" : ".m4a"; } catch (e) { return ".ogg"; } })(); // [AUDIO r4] AAC twins for older iOS Safari; ?v= busts stale caches
    NAMES.forEach((n) => fetch("audio/sfx/" + n + ext + "?v=r4a").then((r) => r.arrayBuffer()).then((a) => new Promise((res, rej) => AC.decodeAudioData(a, res, rej))).then((b) => {
      buf[n] = b; if (n === "fire_loop" || n === "fire_roar" || n === "wind" || n === "crickets") loop(n, 0); }).catch(() => {}));
  };
  // big fires (houses, wagons, pyres): filtered once, refreshed when the fire list grows (church candles join later)
  function fireList() { const F = window.W3 && W3.fires; if (!F) return []; if (!st.fireL || st.fireN !== F.length) { st.fireN = F.length; st.fireL = F.filter((f) => f.s >= .45 && f.kind !== "chimney" && f.kind !== "lamp" && f.kind !== "candle"); } return st.fireL; }
  const P = { x: 0, y: 0, z: 0 };
  function setG(v, k, dt, rate = 2) { if (!v) return; const g = v.g.gain; g.value += (k - g.value) * Math.min(1, dt * rate); }
  AUD.update = function (dt) {
    if (!AUD.on || !AC || AC.state !== "running") return;
    const D = window.V3DBG, api = window.V3API, W = window.W3; if (!D || !D.E || !api || !W || !W.BR[D.E.br]) return;
    const E = D.E, br = W.BR[E.br]; api.wpos(E, P);
    const cam = D.cam, me = cam && cam.matrixWorld.elements, rx = me ? me[0] : 1, rz = me ? me[2] : 0; // camera right axis (pan)
    const inside = br.interior ? 1 : 0; st.interior += (inside - st.interior) * Math.min(1, dt * 2.5);
    const I0 = st.interior, outK = 1 - I0 * .8;
    amb.gain.value += (1 - amb.gain.value) * Math.min(1, dt * .5);
    lp.frequency.value = 18000 - 16900 * I0; revSend.gain.value = .05 + .6 * I0;
    // fire: inverse-square-ish sum of nearby fires; pan toward their weighted side
    let I = 0, pan = 0; const FL = fireList();
    for (let i = 0; i < FL.length; i++) { const f = FL[i], dx = f.x - P.x, dz = f.z - P.z, dy = (f.y - P.y) * .5, d2 = dx * dx + dz * dz + dy * dy; if (d2 > 3600) continue;
      const w = f.s / (1 + d2 / 28); I += w; pan += w * (dx * rx + dz * rz) / Math.sqrt(d2 + 1); }
    const CH = window.CHURCH; if (CH && CH.firesIn && inside) I *= .6;
    const ip = I > 1e-4 ? clamp(pan / I, -.85, .85) : 0, fk = clamp(I * .9, 0, 1);
    setG(L.fire_loop, fk * .62 * outK + (I > .02 ? .02 : 0), dt); setG(L.fire_roar, clamp(I - .35, 0, 1.2) * .22 * outK, dt);
    if (L.fire_loop && L.fire_loop.p) L.fire_loop.p.pan.value += (ip - L.fire_loop.p.pan.value) * Math.min(1, dt * 3);
    if (L.fire_roar && L.fire_roar.p) L.fire_roar.p.pan.value = L.fire_loop && L.fire_loop.p ? L.fire_loop.p.pan.value * .7 : 0;
    // pops and snapping timber: rate grows with heat
    st.popAcc += dt * fk * 2.6; while (st.popAcc > 1) { st.popAcc -= 1 + R(); if (R() < .3) shot("pops", .25 * fk + .05, ip + (R() - .5) * .5, .85 + R() * .3); else shot("snap" + (1 + ((R() * 4) | 0)), (.12 + R() * .3) * (.4 + .6 * fk) * outK, ip + (R() - .5) * .6, .7 + R() * .6); }
    // groaning beams near a burning house
    let hd = 1e9, hp = 0; const BH = W.burnHouses || []; for (let i = 0; i < BH.length; i++) { const h = BH[i], d = Math.hypot(h.x - P.x, h.z - P.z); if (d < hd) { hd = d; hp = ((h.x - P.x) * rx + (h.z - P.z) * rz) / (d + 1); } }
    st.creakT -= dt; if (st.creakT <= 0) { st.creakT = 5 + R() * 9; if (hd < 26) shot(R() < .6 ? "creak1" : "creak2", (.5 - hd / 60) * outK, hp, .55 + R() * .35, 0, 3500); }
    // wind follows the visual gusts; stronger on the ridge, muffled indoors
    const gust = window.FX && FX.gust != null ? FX.gust : .5;
    setG(L.wind, (.1 + .26 * gust + (E.br === "ridge" ? .12 : 0)) * (1 - I0 * .9), dt, 1.5);
    if (L.wind && L.wind.s) L.wind.s.playbackRate.value = .85 + gust * .3;
    // crickets in the open countryside at night (not in the burning streets, not at dawn)
    const quiet = /orchard|hollow|ridge|gate/.test(E.br) ? 1 : .25, dawn = E.br === "calvary" ? 0 : 1;
    setG(L.crickets, .2 * quiet * dawn * (1 - I0) * (1 - fk * .6), dt, .8);
    // crows: away from fights, every 18-45 s
    st.crowT -= dt; if (st.crowT <= 0) { st.crowT = 18 + R() * 27; if (!inside && !(E.battleT > 0)) shot("crows", .22 + R() * .12, (R() - .5) * 1.6, .92 + R() * .16, 0, 6000); }
    // distant alarm bell (campana a martello) from a neighbouring village: three far-off strokes now and then
    st.bellT -= dt; if (st.bellT <= 0) { st.bellT = 55 + R() * 50; if (!inside && /road|lane|orchard|chapel/.test(E.br)) { const pb = (R() - .5) * 1.4; for (let k = 0; k < 3; k++) shot("bell", .14, pb, .94, k * 2.3, 1800); } }
  };
  // roof collapse (pbr.js collapseFX): splintering crash + a long groan before it, by distance
  AUD.collapse = function (h) {
    if (!AC || !AUD.on) return; const D = window.V3DBG, api = window.V3API; let d = 20, pan = 0;
    if (D && D.E && api) { api.wpos(D.E, P); d = Math.hypot(h.x - P.x, h.z - P.z); const me = D.cam && D.cam.matrixWorld.elements; if (me) pan = ((h.x - P.x) * me[0] + (h.z - P.z) * me[2]) / (d + 1); }
    const k = clamp(1.3 - d / 45, .15, 1);
    shot("creak1", .55 * k, pan, .5, 0, 2500); shot("collapse", .95 * k, pan, .92 + R() * .12, .3, d > 25 ? 2500 : 0); shot("snap3", .5 * k, pan, .7, .45);
  };
})();
