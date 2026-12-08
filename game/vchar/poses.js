// MERCY — authored full-body poses shared by the Character Lab (game/lab.html) and the game scenes.
// Pure bone math on a VCHAR instance (inst.bones[name] = [bone, ...copies on the other skinned meshes]).
//   VPOSE.lie(inst, k, on)            Tomas flat on his back (root turned -90° about X; head toward the group's -Z)
//   VPOSE.kneel2(inst, o)             both knees on the floor, shins flat behind, back upright (no UAL clip does this)
//   VPOSE.handHold(eInst, tInst, o)   the vigil: Elias kneels on both knees beside his father and clasps Tomas's raised
//                                     hand in both of his; Tomas lies flat, head slightly raised, the free arm natural.
// Base pose: freeze "Idle_Loop" (anim.play("Idle_Loop", { speed: 0, at: 0 })) on both men; call handHold every frame AFTER
// the mixer update. Idempotent: a bone the mixer did not rewrite since our last write (paused clip) gets its base back first.
// No allocation per frame.
(function () {
  "use strict";
  const T = window.THREE; if (!T) return;
  const V3 = T.Vector3, Qt = T.Quaternion;
  const UP = new V3(0, 1, 0), DOWN = new V3(0, -1, 0);
  const _a = new V3(), _b = new V3(), _c = new V3(), _d = new V3(), _q = new Qt(), _q2 = new Qt(), _q3 = new Qt();
  const _i1 = new V3(), _i2 = new V3(), _i3 = new V3(), _i4 = new V3(), _i5 = new V3(), _i6 = new V3(), _i7 = new V3();
  const W = { fwd: new V3(), lat: new V3(), ax: new V3(), p: new V3(), k: new V3(), f: new V3(), t: new V3(), pole: new V3(), meet: new V3(), hd: new V3(), sh: new V3(), ch: new V3(), tp: new V3(), es: new V3(), x: new V3() };
  const REG = new WeakMap();
  const bn = (inst, n) => { const a = inst.bones[n]; return a && a[0]; };

  // ---- idempotent write bracket ----
  function begin(inst, names) { let s = REG.get(inst); if (!s) { s = { m: new Map(), list: [] }; REG.set(inst, s); } s.list.length = 0;
    for (const n of names) { const b = bn(inst, n); if (!b) continue; let r = s.m.get(b);
      if (!r) { r = { n, bq: b.quaternion.clone(), bp: b.position.clone(), oq: new Qt(), op: new V3(), w: 0 }; s.m.set(b, r); }
      else if (r.w && b.quaternion.equals(r.oq) && b.position.equals(r.op)) { b.quaternion.copy(r.bq); b.position.copy(r.bp); }
      else { r.bq.copy(b.quaternion); r.bp.copy(b.position); }
      r.w = 0; s.list.push(b, r); }
    inst.root.updateMatrixWorld(true); return s; }
  function end(inst, s, w = 1) { for (let i = 0; i < s.list.length; i += 2) { const b = s.list[i], r = s.list[i + 1];
      if (w < 1) { b.quaternion.slerpQuaternions(r.bq, _q.copy(b.quaternion), w); b.position.lerpVectors(r.bp, _a.copy(b.position), w); }
      r.oq.copy(b.quaternion); r.op.copy(b.position); r.w = 1;
      const arr = inst.bones[r.n]; for (let j = 1; j < arr.length; j++) { arr[j].quaternion.copy(b.quaternion); arr[j].position.copy(b.position); } }
    inst.root.updateMatrixWorld(true); }

  // ---- bone helpers (world space) ----
  function setWQ(b, wq) { b.parent.getWorldQuaternion(_q2); b.quaternion.copy(_q2.invert().multiply(wq)); b.updateMatrixWorld(true); }
  function rotW(b, axis, ang) { if (!b || !ang) return; _q.setFromAxisAngle(axis, ang); b.getWorldQuaternion(_q3); setWQ(b, _q.multiply(_q3)); }
  function aimW(b, child, target) { if (!b || !child) return; b.getWorldPosition(_a); child.getWorldPosition(_b); _c.subVectors(_b, _a).normalize(); _d.subVectors(target, _a).normalize();
    if (_c.dot(_d) > .999999) return; _q.setFromUnitVectors(_c, _d); b.getWorldQuaternion(_q3); setWQ(b, _q.multiply(_q3)); }
  // two-bone IK: root - mid - end reaches t, the mid joint bends toward the pole point p
  function ik2(ra, mb, ec, t, p) { if (!ra || !mb || !ec) return; ra.getWorldPosition(_i1); mb.getWorldPosition(_i2); ec.getWorldPosition(_i3);
    const l1 = _i1.distanceTo(_i2), l2 = _i2.distanceTo(_i3); _i4.subVectors(t, _i1); let d = _i4.length(); d = Math.min(Math.max(d, Math.abs(l1 - l2) + 1e-3), (l1 + l2) * .999); _i4.normalize();
    const ca = (l1 * l1 + d * d - l2 * l2) / (2 * l1 * d), sa = Math.sqrt(Math.max(0, 1 - ca * ca));
    _i5.subVectors(p, _i1); _i5.addScaledVector(_i4, -_i5.dot(_i4)); if (_i5.lengthSq() < 1e-9) _i5.set(0, -1, 0).addScaledVector(_i4, _i4.y); _i5.normalize();
    _i6.copy(_i1).addScaledVector(_i4, ca * l1).addScaledVector(_i5, sa * l1); aimW(ra, mb, _i6);
    _i7.copy(_i1).addScaledVector(_i4, d); aimW(mb, ec, _i7); }
  function setWPos(b, p) { b.parent.updateWorldMatrix(true, false); _a.copy(p); b.parent.worldToLocal(_a); b.position.copy(_a); b.updateMatrixWorld(true); }

  // ---- lying on the back ----
  // inst.root: rotated so the chest faces up; head toward the group's -Z, feet toward +Z; centred on the group origin
  function lie(inst, k, on = true) { const r = inst.root, u = r.userData;
    if (on) { if (!u.lie) u.lie = { p: r.position.clone(), r: r.rotation.clone() }; r.rotation.set(-Math.PI / 2, 0, 0); r.position.set(0, LIE.back * k, LIE.centre * k); }
    else if (u.lie) { r.position.copy(u.lie.p); r.rotation.copy(u.lie.r); u.lie = null; }
    r.updateMatrixWorld(true); }
  const LIE = { back: .135, centre: .86 }; // metres for a 1.8 m man (scaled by h/1.8): back of the ribs above the floor; feet-to-centre

  // ---- both knees on the floor ----
  // o: { floor (world y), fwd (unit, horizontal facing), k (h/1.8), tilt (thigh lean from vertical, rad), sit (0 upright .. 1 on the heels), spread }
  const LEG = ["pelvis", "thigh_l", "calf_l", "foot_l", "ball_l", "thigh_r", "calf_r", "foot_r", "ball_r"];
  function kneelLegs(inst, o) { const k = o.k || 1, fwd = o.fwd, pel = bn(inst, "pelvis"); if (!pel) return;
    W.lat.crossVectors(UP, fwd).normalize(); // character's left
    const th = bn(inst, "thigh_l"), ca = bn(inst, "calf_l"), fo = bn(inst, "foot_l");
    th.getWorldPosition(_a); ca.getWorldPosition(_b); fo.getWorldPosition(_c); const l1 = _a.distanceTo(_b), l2 = _b.distanceTo(_c);
    const tilt = o.tilt == null ? .12 : o.tilt, sit = o.sit || 0, kneeY = o.floor + .055 * k;
    // hip height so the thighs reach the floor at the chosen tilt (sitting back folds the knee and lowers the hips)
    const thetaT = tilt - sit * 1.1; const hipY = kneeY + l1 * Math.cos(thetaT);
    th.getWorldPosition(_a); const dy = hipY - _a.y;
    pel.getWorldPosition(W.p); W.p.y += dy; W.p.addScaledVector(fwd, -l1 * Math.sin(thetaT) * .9); setWPos(pel, W.p);
    for (const sd of ["l", "r"]) { const t = bn(inst, "thigh_" + sd), c = bn(inst, "calf_" + sd), f = bn(inst, "foot_" + sd), ball = bn(inst, "ball_" + sd); if (!t || !c || !f) continue;
      t.getWorldPosition(W.t); const out = (sd === "l" ? 1 : -1) * (o.spread == null ? .05 : o.spread) * k;
      W.k.copy(W.t).addScaledVector(fwd, l1 * Math.sin(thetaT)); W.k.y = kneeY; W.k.addScaledVector(W.lat, out);
      // the knee sits exactly a thigh-length from the hip
      W.x.subVectors(W.k, W.t).setLength(l1); W.k.copy(W.t).add(W.x);
      aimW(t, c, W.k);
      c.getWorldPosition(W.k); W.f.copy(W.k).addScaledVector(fwd, -l2 * .97); W.f.y = o.floor + (.075 + sit * .03) * k; W.f.addScaledVector(W.lat, out * .6);
      aimW(c, f, W.f);
      if (ball) { f.getWorldPosition(W.f); W.x.copy(W.f).addScaledVector(fwd, -.14 * k); W.x.y = o.floor + .02 * k; aimW(f, ball, W.x); } } }

  // ---- the vigil hand-hold ----
  // the exact pose definitions used by the church scene (tuned in the lab at the game camera)
  const HANDHOLD = {
    elias: { tilt: .1, sit: .18, spread: .06, lean: .42, bowNeck: .25, look: .45, offset: .5, along: .1 },
    tomas: { headLift: .32, headTurn: .5, meetUp: .34, meetOut: .26, meetAlong: .1, breath: .045 },
  };
  const EB = LEG.concat(["spine_01", "spine_02", "spine_03", "neck_01", "Head", "clavicle_l", "clavicle_r", "upperarm_l", "lowerarm_l", "hand_l", "upperarm_r", "lowerarm_r", "hand_r"]);
  const TB = ["spine_03", "neck_01", "Head", "upperarm_l", "lowerarm_l", "hand_l", "upperarm_r", "lowerarm_r", "hand_r"];
  // where Elias kneels: beside his father's chest on the side `side` (+1 = Tomas's left), facing him.
  // tg: Tomas's group (lying via VPOSE.lie). Writes the world position into out and returns the facing yaw.
  function handHoldPlace(tg, h, side, out) { const P = HANDHOLD.elias, k = h / 1.8; tg.updateMatrixWorld(true);
    _a.set(side * P.offset * k, 0, -(.42 + P.along) * k); tg.localToWorld(_a); out.copy(_a); out.y = tg.position.y;
    _b.set(0, 0, -(.42 + P.along) * k); tg.localToWorld(_b); return Math.atan2(_b.x - out.x, _b.z - out.z); }
  // o: { floor, k (Elias h/1.8), kt (Tomas h/1.8), w (0..1 blend), dead (0..1), time, curl (VCHAR.curlFingers) }
  function handHold(ei, ti, o = {}) { const PE = HANDHOLD.elias, PT = HANDHOLD.tomas, k = o.k || 1, kt = o.kt || 1, dead = o.dead || 0, alive = 1 - dead, now = o.time || 0, w = o.w == null ? 1 : o.w;
    const se = begin(ei, EB), st = begin(ti, TB);
    // Elias faces his father's chest
    const eP = bn(ei, "pelvis"), tC = bn(ti, "spine_02"); if (!eP || !tC) return;
    eP.getWorldPosition(W.es); tC.getWorldPosition(W.ch); W.fwd.subVectors(W.ch, W.es).setY(0).normalize();
    const floor = o.floor != null ? o.floor : ti.root.parent.position.y;
    // --- Tomas: head lifted a little off the flagstones and turned toward his son; breathing chest ---
    const tg = ti.root; // lying root: its local +Y is the head-ward axis in world (-Z of the group)
    W.hd.set(0, 1, 0).transformDirection(tg.matrixWorld); // head-ward
    W.lat.crossVectors(W.hd, UP).normalize(); // Tomas's lateral axis (lifting the head rotates about it)
    rotW(bn(ti, "spine_03"), W.lat, -Math.sin(now * 1.3) * PT.breath * alive);
    rotW(bn(ti, "neck_01"), W.lat, -PT.headLift * (alive + .35 * dead) * .6);
    rotW(bn(ti, "Head"), W.lat, -PT.headLift * (alive + .35 * dead) * .4);
    // turn toward Elias about the head-ward axis (sign: toward the side Elias kneels on)
    { const hb = bn(ti, "Head"); hb.getWorldPosition(_a); _b.subVectors(W.es, _a); const sideSign = Math.sign(_b.dot(W.lat)) || 1; rotW(hb, W.hd, -sideSign * PT.headTurn * alive * .8 + -sideSign * .25 * dead); }
    // near arm: which of his hands is nearer his son
    const hl = bn(ti, "hand_l"), hr = bn(ti, "hand_r"); hl.getWorldPosition(_a); hr.getWorldPosition(_b);
    const tS = _a.distanceTo(W.es) < _b.distanceTo(W.es) ? "l" : "r";
    const tSh = bn(ti, "upperarm_" + tS); tSh.getWorldPosition(W.sh);
    // the meeting point: out from his side toward Elias, a forearm above the floor, level with his chest; it sinks as he dies
    W.meet.copy(W.ch).addScaledVector(W.fwd, -PT.meetOut * kt).addScaledVector(W.hd, -PT.meetAlong * kt); W.meet.y = floor + (PT.meetUp * alive + .17 * dead) * kt + Math.sin(now * 1.3) * .005 * alive;
    // elbow rests toward the floor, out to the side
    W.pole.copy(W.sh).addScaledVector(W.fwd, -.35).addScaledVector(DOWN, .6).addScaledVector(W.hd, -.3);
    ik2(tSh, bn(ti, "lowerarm_" + tS), bn(ti, "hand_" + tS), W.meet, W.pole);
    // --- Elias: both knees down, back nearly upright, leaning in over his father ---
    kneelLegs(ei, { floor, fwd: W.fwd, k, tilt: PE.tilt, sit: PE.sit, spread: PE.spread });
    W.ax.crossVectors(UP, W.fwd).normalize(); // lean axis (rotates up toward fwd)
    const L = PE.lean; rotW(bn(ei, "spine_01"), W.ax, L * .3); rotW(bn(ei, "spine_02"), W.ax, L * .35); rotW(bn(ei, "spine_03"), W.ax, L * .35);
    // hands: the near one under his father's hand, the other closed over it from above
    bn(ei, "hand_l").getWorldPosition(_a); bn(ei, "hand_r").getWorldPosition(_b); const eS = _a.distanceTo(W.meet) < _b.distanceTo(W.meet) ? "l" : "r", eO = eS === "l" ? "r" : "l";
    W.lat.crossVectors(UP, W.fwd).normalize(); // Elias's left
    for (const [sd, dy, dx] of [[eS, -.035, -.01], [eO, .05, .0]]) { const ua = bn(ei, "upperarm_" + sd); ua.getWorldPosition(W.sh);
      W.tp.copy(W.meet).addScaledVector(UP, dy * k).addScaledVector(W.fwd, dx * k);
      W.pole.copy(W.sh).addScaledVector(W.lat, (sd === "l" ? 1 : -1) * .5).addScaledVector(DOWN, .7).addScaledVector(W.fwd, -.2);
      ik2(ua, bn(ei, "lowerarm_" + sd), bn(ei, "hand_" + sd), W.tp, W.pole);
      // the hand points on toward his father (fingers along fwd, tipped down over the grip)
      const hb = bn(ei, "hand_" + sd), mid = bn(ei, "middle_01_" + sd); if (hb && mid) { hb.getWorldPosition(_c); W.x.copy(_c).addScaledVector(W.fwd, .1).addScaledVector(UP, sd === eS ? -.015 : -.05).addScaledVector(W.lat, (sd === "l" ? -1 : 1) * .03); aimW(hb, mid, W.x); } }
    { const hb = bn(ti, "hand_" + tS), mid = bn(ti, "middle_01_" + tS); if (hb && mid) { hb.getWorldPosition(_c); W.x.copy(_c).addScaledVector(W.fwd, -.1).addScaledVector(UP, .02 * alive - .04 * dead); aimW(hb, mid, W.x); } }
    // Elias's head bows to look at his father's face
    { const nk = bn(ei, "neck_01"), hd = bn(ei, "Head"), th = bn(ti, "Head"); if (nk && hd && th) { nk.getWorldPosition(_a); th.getWorldPosition(_b); W.x.copy(_a).add(UP).lerp(_b, PE.look); aimW(nk, hd, W.x); rotW(hd, W.ax, PE.bowNeck * .4); } }
    end(ei, se, w); end(ti, st, w);
    if (o.curl) { o.curl(ti, tS, (.55 * alive + .12 * dead) * w, .35 * alive * w); o.curl(ei, eS, .6 * w, .45 * w); o.curl(ei, eO, .5 * w, .2 * w); }
  }
  // stand-alone two-knee kneel (any character): call after the mixer, o as kneelLegs plus { lean }
  function kneel2(inst, o) { const s = begin(inst, EB); kneelLegs(inst, o); if (o.lean) { W.ax.crossVectors(UP, o.fwd).normalize(); rotW(bn(inst, "spine_01"), W.ax, o.lean * .3); rotW(bn(inst, "spine_02"), W.ax, o.lean * .35); rotW(bn(inst, "spine_03"), W.ax, o.lean * .35); } end(inst, s, o.w == null ? 1 : o.w); }
  // forget the cached base of an instance (call when its clip changes while posed)
  function reset(inst) { REG.delete(inst); }
  window.VPOSE = { lie, LIE, kneel2, kneelLegs, handHold, handHoldPlace, HANDHOLD, ik2, aimW, rotW, reset };
})();
