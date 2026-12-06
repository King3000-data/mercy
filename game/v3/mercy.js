// MERCY 2.5D — mercy / execute and karma (Agent CORE). SHARED INTERFACE (see docs/level-authoring.md):
//   A beaten human foe enters e.st = "yield" (kneeling / begging, defenceless; enemies.js poses him per e.personality).
//   No prompt button. The player acts on his own:
//     MERCY   = walk up and HOLD pray (I.pry: F · pad · touch hold) near him for ~0.8 s  -> e.onSpare(G) or default repent
//     EXECUTE = a deliberate killing blow on him: heavy / thrust (a fresh one, never a chained combo hit) or a plunge
//               -> cut-away (letterbox, camera cut, white flash, one heavy sound), e.onExecute(G) or default fall. No blood.
//     Walking away leaves him yielding; once Elias is far off he gets up and goes (counts as mercy, how = "walked").
//   Karma: SAVE "karma" = {mercy, exec}, SAVE "karmaLog" = [{t, kind, pers, br, at, how}], window.KARMA = {mercy(e), exec(e), get()}.
// game.js calls MERCY.update(dt, I) after the player, MERCY.cam(...) in updateCam, MERCY.hud(g, W, H) in the HUD,
// MERCY.strike(e, M) from swordHits for a yielding foe, MERCY.busy() so a held prayer over a foe is not a heal.
(function () {
  "use strict";
  const HOLD = .8, NEAR = 2.4, AWAY = 24, AWAYT = 2.5, CUT = 1.15;
  const K = () => (window.SAVE ? SAVE.get("karma", { mercy: 0, exec: 0 }) : { mercy: 0, exec: 0 });
  function log(t, e, how) {
    if (!window.SAVE) return; const k = K(); k[t === "mercy" ? "mercy" : "exec"]++; SAVE.set("karma", k);
    const L = SAVE.get("karmaLog", []); L.push({ t, kind: e && (e.kind || e.type) || "?", pers: e && e.personality || "", br: e && e.br, at: Date.now(), how: how || "" });
    if (L.length > 200) L.splice(0, L.length - 200); SAVE.set("karmaLog", L);
  }
  const KARMA = window.KARMA = { mercy(e, how) { log("mercy", e, how); }, exec(e, how) { log("exec", e, how); }, get() { const k = K(); return { mercy: k.mercy | 0, exec: k.exec | 0, log: window.SAVE ? SAVE.get("karmaLog", []) : [] }; } };

  const st = { hold: 0, tgt: null, cut: null, box: 0, ctrl0: 1, moteT: 0 };
  const yielding = (e) => e && !e.alive && e.st === "yield" && !e.gone && !e.destroyed && !e.boss && !e.decided;
  function nearest(G) { const E = G.E; let best = null, bd = NEAR;
    for (const e of G.foes) { if (!yielding(e) || e.br !== E.br) continue; const d = Math.abs(G.dS(E, e)); if (d < bd) { bd = d; best = e; } } return best; }

  function spare(e, how) { const G = window.V3API; if (!G || !yielding(e)) return; e.decided = "mercy"; e.yAway = 0;
    if (e.onSpare) e.onSpare(G); else { e.st = "repent"; e.t = 0; } // default: he stays kneeling in prayer (game.js "repent")
    KARMA.mercy(e, how);
    if (how !== "walked") { const w = G.wpos(e); G.FX.holy(w.x, w.y + 1, w.z, 26, 1.6); G.sfx("bell", .55); G.goldFlash = Math.max(G.goldFlash, .35); G.gainFervor(10); G.toast("Mercy shown", 1.6); }
  }
  function execute(e) { const G = window.V3API; if (!G || !yielding(e) || st.cut) return; e.decided = "exec";
    st.cut = { e, t: 0, hit: 0 }; st.ctrl0 = G.ctrl; G.ctrl = 0; const E = G.E; E.vs = 0; G.hitstop = 0;
    if (window.V3API) V3API.snapCam = 1;
  }
  function land() { // the blow lands inside the cut-away: one heavy sound, a white flash, and he falls still
    const G = window.V3API, c = st.cut, e = c.e; c.hit = 1; G.whiteFlash = 1; G.shake = Math.max(G.shake, .35); G.sfx("boom", .55);
    if (e.onExecute) e.onExecute(G); else { e.st = "executed"; e.t = 0; e.keep = 1; e.m.anim.play(e.deathClip || "Death01", { once: 1, restart: 1, fade: .06 }); }
    KARMA.exec(e); G.toast("A life taken", 1.8);
  }

  const MERCY = window.MERCY = {
    HOLD, get state() { return st; }, spare, execute, yielding,
    busy() { const G = window.V3API; return !!(G && G.E && nearest(G)); },
    // a sword blow touched a yielding man: only a deliberate killing strike executes him
    strike(e, M, P) { if (!yielding(e)) return 0; if (!(M.heavy || M.thrust || M.plunge) || M.shove || !P.execOK) return 0; execute(e); return 1; },
    update(dt, I) { const G = window.V3API; if (!G || !G.E) return; const E = G.E;
      // execution cut-away timeline
      if (st.cut) { const c = st.cut; c.t += dt; E.vs = 0; if (!c.hit && c.t > .32) land();
        if (c.t > CUT) { st.cut = null; G.ctrl = st.ctrl0 == null ? 1 : st.ctrl0; if (window.V3API) V3API.snapCam = 1; } }
      st.box += ((st.cut ? 1 : 0) - st.box) * Math.min(1, dt * 9);
      // mercy: hold pray beside him
      const t = !st.cut && !E.dead && G.mode === "play" ? nearest(G) : null;
      if (t !== st.tgt) { st.tgt = t; st.hold = 0; }
      if (t && I && I.pry && E.onG && Math.abs(E.vs) < .8 && E.st === "free") {
        st.hold += dt; E.f = Math.sign(G.dS(E, t)) || E.f;
        st.moteT -= dt; if (st.moteT <= 0) { st.moteT = .08; const w = G.wpos(t); G.FX.holy(w.x, w.y + .4 + st.hold * 1.2, w.z, 2, .5 + st.hold); }
        if (st.hold >= HOLD) { spare(t); st.hold = 0; st.tgt = null; }
      } else st.hold = Math.max(0, st.hold - dt * 3);
      // walking away: he gets up and goes home on his own (mercy by omission)
      for (const e of G.foes) { if (!yielding(e)) continue; const far = e.br !== E.br || Math.abs(G.dS(E, e) || 99) > AWAY;
        e.yAway = far ? (e.yAway || 0) + dt : 0; if (e.yAway > AWAYT) spare(e, "walked"); }
    },
    // camera cut for the execution: closer, low three-quarter framing on the same side of the line, held still
    cam(want, look, dt, nx, nz, tx, tz) { if (!st.cut || st.cut.t > CUT - .05) return 0; const G = window.V3API, E = G.E, e = st.cut.e;
      const a = G.wpos(E), b = G.wpos(e), mx = (a.x + b.x) / 2, mz = (a.z + b.z) / 2, gy = Math.min(a.y, b.y), sd = Math.sign(G.dS(E, e)) || 1;
      want.set(mx + nx * 5.2 - tx * sd * 2.4, gy + 1.05, mz + nz * 5.2 - tz * sd * 2.4); look.set(mx + tx * sd * .4, gy + .85, mz + tz * sd * .4);
      if (window.V3API) V3API.snapCam = 1; return 1; },
    hud(g, W, H) { const G = window.V3API; if (st.box > .01) { const h = H * .12 * st.box; g.fillStyle = "#000"; g.fillRect(0, 0, W, h); g.fillRect(0, H - h, W, h); }
      if (st.tgt && st.hold > .05 && G && window.V3DBG) { // a thin gold ring fills over the man you are sparing (no text)
        const w = G.wpos(st.tgt), v = _v.set(w.x, w.y + (st.tgt.hh || 1.6) * .75 + .5, w.z).project(V3DBG.cam); const x = (v.x * .5 + .5) * W, y = (-v.y * .5 + .5) * H;
        g.save(); g.lineWidth = 3; g.strokeStyle = "rgba(255,225,150,.25)"; g.beginPath(); g.arc(x, y, 16, 0, Math.PI * 2); g.stroke();
        g.strokeStyle = "rgba(255,225,150,.95)"; g.beginPath(); g.arc(x, y, 16, -Math.PI / 2, -Math.PI / 2 + Math.PI * 2 * Math.min(1, st.hold / HOLD)); g.stroke(); g.restore(); } },
  };
  let _v = { set() { return this; }, project() { return this; }, x: 0, y: 0 };
  const iv = setInterval(() => { if (window.THREE) { _v = new THREE.Vector3(); clearInterval(iv); } }, 50);
})();
