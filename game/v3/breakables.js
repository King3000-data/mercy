// MERCY 2.5D — breakable wayside lanterns (the Castlevania candles of the valley).
// Tuscany 1300: a pierced-iron lantern with horn panes on a chestnut post, standing at the far edge of the way.
// Strike one with the sword and it bursts in sparks and drops a small blessing: an Ave bead (fervor), now and then
// holy water or bread. Placement is level data: LEVEL.breakables = { every, lat, skip: { br: [[a, b], ...] }, list: [{ br, s }] }.
// Rendering: two InstancedMeshes for the whole level (post + lantern), a broken lantern is scaled to zero. No per-frame work
// except when one breaks. game.js swordHits calls BRK.hit(...) once per blade sub-step (one guarded line).
(function () {
  "use strict";
  const BRK = window.BRK = { list: [], built: 0 };
  const DROPS = ["ave", "ave", "flask", "ave", "ave", "bread", "ave", "ave"];
  const LANT_Y = 1.25; // lantern centre above the ground (Elias's chest height: every swing that is not a low one reaches it)
  let post = null, lamp = null; const _m = new THREE.Matrix4(), _q = new THREE.Quaternion(), _v = new THREE.Vector3(), _s = new THREE.Vector3(), _up = new THREE.Vector3(0, 1, 0);

  function place() {
    const L = window.LEVEL || {}, B = L.breakables; if (B === false) return [];
    const spec = B || {}, every = spec.every || 19, lat = spec.lat != null ? spec.lat : -1.7, out = [];
    if (spec.list) for (const q of spec.list) out.push({ br: q.br, s: q.s, lat: q.lat != null ? q.lat : lat });
    else for (const b of W3.list) {
      if (b.lock || b.loop) continue; const skip = (spec.skip && spec.skip[b.id]) || [];
      for (let s = 9; s < b.len - 6; s += every) {
        if (skip.some(([a, c]) => s > a && s < c)) continue;
        if (b.alt && b.len - s < 18) continue; // keep the fork approach clear for the signpost and lanterns
        out.push({ br: b.id, s, lat });
      }
    }
    return out.concat((L.secrets || []).map((q) => ({ br: q.br, s: q.s, lat: q.lat != null ? q.lat : -2, drops: q.drops, secret: q.kind || 1 }))); // [world r5] hidden fork rewards
  }
  function build() {
    const A = window.V3API, S = window.V3S; if (!A || !A.scene || !S || !window.W3 || !W3.samples) return false;
    const T = THREE, items = place(); BRK.list = items; if (!items.length) return true;
    const wood = new T.MeshLambertMaterial({ color: 0x3e2c1e }), iron = new T.MeshStandardMaterial({ color: 0x2a2622, roughness: .7, metalness: .2, emissive: new T.Color(0xff9a40), emissiveIntensity: .0 });
    const horn = new T.MeshBasicMaterial({ color: 0xffb060, toneMapped: false });
    // post + arm (one geometry), lantern = dark iron cage with glowing horn core (two materials -> one merged geometry with groups)
    const gp = new T.BoxGeometry(.13, LANT_Y + .45, .13); gp.translate(0, (LANT_Y + .45) / 2, 0); // the lantern hangs inside the post top, a hook-and-ring look at game distance
    const core = new T.BoxGeometry(.22, .3, .22), cage = new T.BoxGeometry(.28, .06, .28), cap = new T.ConeGeometry(.22, .18, 4);
    const lampG = mergeGroups([[core, horn, 0, 0], [cage, iron, .16, 0], [cage, iron, -.16, 0], [cap, iron, .28, Math.PI / 4]]);
    post = new T.InstancedMesh(gp, wood, items.length); lamp = new T.InstancedMesh(lampG.geo, lampG.mats, items.length);
    post.castShadow = false; lamp.castShadow = false; post.receiveShadow = true;
    items.forEach((it, i) => { it.i = i; it.w = wposOf(it); it.drop = DROPS[i % DROPS.length];
      _m.compose(_v.set(it.w.x, it.w.y, it.w.z), _q.setFromAxisAngle(_up, it.w.ry), _s.set(1, 1, 1)); post.setMatrixAt(i, _m);
      _m.compose(_v.set(it.w.x, it.w.y + LANT_Y, it.w.z), _q, _s); lamp.setMatrixAt(i, _m); });
    A.scene.add(post); A.scene.add(lamp); BRK.post = post; BRK.lamp = lamp;
    // no W3.fires entries on purpose: those feed the shared point-light pool and static flame sprites (a broken lantern would keep burning)
    return true;
  }
  function mergeGroups(parts) { // [geometry, material, y, rotY] -> one indexed geometry with a group per part
    const T = THREE, P = [], N = [], I = [], mats = [], geo = new T.BufferGeometry(); let vo = 0;
    for (const [g0, mat, y, r] of parts) { const g = g0.clone(); if (r) g.rotateY(r); g.translate(0, y, 0); const gi = g.index ? g : null, pa = g.attributes.position, na = g.attributes.normal;
      for (let i = 0; i < pa.count; i++) { P.push(pa.getX(i), pa.getY(i), pa.getZ(i)); N.push(na.getX(i), na.getY(i), na.getZ(i)); }
      const start = I.length; if (gi) for (let k = 0; k < gi.index.count; k++) I.push(gi.index.getX(k) + vo); else for (let k = 0; k < pa.count; k++) I.push(k + vo);
      let mi = mats.indexOf(mat); if (mi < 0) { mats.push(mat); mi = mats.length - 1; } geo.addGroup(start, I.length - start, mi); vo += pa.count; }
    geo.setAttribute("position", new T.Float32BufferAttribute(P, 3)); geo.setAttribute("normal", new T.Float32BufferAttribute(N, 3)); geo.setIndex(I);
    return { geo, mats };
  }
  function wposOf(it) { const b = W3.BR[it.br], q = W3.at(b, it.s, [0, 0, 0]), t = W3.tan(b, it.s), nx = -t[1], nz = t[0], x = q[0] + nx * it.lat, z = q[2] + nz * it.lat;
    return { x, z, y: Math.max(q[1], W3.groundH(x, z)), ry: Math.atan2(t[0], t[1]) }; }

  // called from game.js swordHits for each blade sub-segment (player-local 2D: x forward along the facing, y up from his feet)
  BRK.hit = function (P, x0, y0, x1, y1, segBox) {
    const A = window.V3API; if (!A) return 0; let n = 0;
    for (const it of BRK.list) { if (it.broken || it.br !== P.br) continue; const d = (it.s - P.s); if (Math.abs(d) > 3) continue;
      const fx = d * P.f, ly = LANT_Y - P.y;
      if (segBox(x0, y0, x1, y1, fx - .28, ly - .45, fx + .28, ly + .3)) { smash(it); n++; } }
    return n;
  };
  function smash(it) {
    const A = window.V3API, S = window.V3S; it.broken = 1; _m.makeScale(0, 0, 0); lamp.setMatrixAt(it.i, _m); lamp.instanceMatrix.needsUpdate = true;
    const x = it.w.x, y = it.w.y + LANT_Y, z = it.w.z;
    if (A.FX) { A.FX.spark(x, y, z, 16, [1, .72, .32], 4); if (A.FX.flash) A.FX.flash(x, y, z, 0xff9a40, 6, .25, 7); }
    if (A.sfx) A.sfx("block", .55);
    if (S && S.mkPickup && S.pickups) {
      if (it.drops) { it.drops.forEach((d, k) => { const o = typeof d === "string" ? { kind: d } : d; if (o.kind === "bead" && S.RS && S.RS.owned.includes(o.id)) return; // a secret bead is found once
          S.pickups.push(S.mkPickup(it.br, it.s + (k - (it.drops.length - 1) / 2) * .8, o.kind, { lat: -.5, y: .9, id: o.id })); });
        if (A.FX && A.FX.holy) A.FX.holy(x, y, z, 30, 2.2, [1, .85, .5]); if (A.sfx) A.sfx("bell", .5); }
      else S.pickups.push(S.mkPickup(it.br, it.s, it.drop, { lat: 0, y: .9 })); }
  }
  BRK.reset = function () { if (!lamp) return; for (const it of BRK.list) { it.broken = 0; _m.compose(_v.set(it.w.x, it.w.y + LANT_Y, it.w.z), _q.setFromAxisAngle(_up, it.w.ry), _s.set(1, 1, 1)); lamp.setMatrixAt(it.i, _m); } lamp.instanceMatrix.needsUpdate = true; };
  // build once the world and the game scene exist (no coupling to game.js start-up order)
  const iv = setInterval(() => { try { if (build()) { BRK.built = 1; clearInterval(iv); } } catch (e) { console.warn("breakables", e); clearInterval(iv); } }, 400);
})();
