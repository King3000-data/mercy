// MERCY v3 — every crucifix in the game (Agent CHURCH owns them; WORLD only places them). See docs/church-accuracy.md.
// Type: Tuscany c.1300. The carved corpora follow the sculptors' Gothic type that Nicola Pisano brought into Tuscany
// (Pisa Baptistery pulpit, 1260; Lucca Deposition lunette, c.1270) and Giotto painted at Santa Maria Novella (c.1290-95):
// Christus patiens — dead, eyes closed, head fallen onto His right shoulder, the body swung in a curve, knees bent,
// the feet crossed right over left on ONE nail (three nails in all), a knotted perizoma, the lance wound in His right side,
// the titulus board above the head. No crown of thorns (it is absent from the Tuscan painted and carved crosses of the 13th c.:
// Giunta, Coppo, Cimabue, Giotto). The great painted cross in the church is Cimabue's own (real image, four nails, as he painted it).
// The figure is the UAL base body (same rig as every actor) posed bone by bone and baked ONCE into static geometry, with its
// long hair and beard; every corpus in the game shares that geometry (scaled), so a crucifix costs one draw per material.
(() => {
  "use strict";
  const T = window.THREE; if (!T) return;
  const CR = (window.CRUCIFIX = {});
  let BAKED = null; // { body, hair, cloth, wounds, top, foot, span, nailL, nailR, nailF }
  const D = Math.PI / 180;

  // ---- pose the rig in world axes (x = His left, y = up, z = toward the viewer) ----
  const _q = new T.Quaternion(), _pq = new T.Quaternion(), _wq = new T.Quaternion();
  function rotW(b, ax, deg) { if (!b) return; b.parent.updateMatrixWorld(true); b.parent.getWorldQuaternion(_pq); b.getWorldQuaternion(_wq);
    _q.setFromAxisAngle(ax, deg * D).multiply(_wq); b.quaternion.copy(_pq.invert().multiply(_q)); b.updateMatrixWorld(true); }
  const X = new T.Vector3(1, 0, 0), Y = new T.Vector3(0, 1, 0), Z = new T.Vector3(0, 0, 1);
  const wpB = (b) => new T.Vector3().setFromMatrixPosition(b.matrixWorld);
  function pose(B) { const b = (n) => B[n];
    // the hips swing out to His right, the chest comes back over the centre (the curve of Cimabue's and Giotto's Christ, gentler)
    rotW(b("pelvis"), Z, -11); rotW(b("spine_01"), Z, 8); rotW(b("spine_02"), Z, 7); rotW(b("spine_03"), Z, 4);
    rotW(b("spine_01"), X, 5); rotW(b("spine_02"), X, 3); // the belly slackens forward
    // the weight hangs from the nails: arms rise a little from the shoulders, slack at the elbow
    rotW(b("clavicle_l"), Z, 5); rotW(b("clavicle_r"), Z, -5); rotW(b("upperarm_l"), Z, 4); rotW(b("upperarm_r"), Z, -4);
    rotW(b("lowerarm_l"), Z, -3); rotW(b("lowerarm_r"), Z, 3);
    // palms turned to the front, open on the nail; the fingers fall in a little
    for (const s of ["l", "r"]) { rotW(b("lowerarm_" + s), X, -45); rotW(b("hand_" + s), X, -45);
      for (const f of ["index", "middle", "ring", "pinky"]) for (const k of ["_02_", "_03_"]) rotW(b(f + k + s), Y, s === "l" ? -22 : 22);
      rotW(b("thumb_01_" + s), Y, s === "l" ? -10 : 10); }
    // the beam is level: raise or lower the upper arms until both palms sit at the same height
    for (let it = 0; it < 6; it++) { const hl = wpB(b("hand_l")), hr = wpB(b("hand_r")), sl = wpB(b("upperarm_l")), sr = wpB(b("upperarm_r")), tgt = (hl.y + hr.y) / 2;
      rotW(b("upperarm_l"), Z, Math.asin(Math.max(-.5, Math.min(.5, (tgt - hl.y) / (hl.x - sl.x)))) / D); rotW(b("upperarm_r"), Z, -Math.asin(Math.max(-.5, Math.min(.5, (tgt - hr.y) / (sr.x - hr.x)))) / D); }
    // the head falls forward onto the right shoulder
    rotW(b("neck_01"), Z, 16); rotW(b("neck_01"), X, 18); rotW(b("Head"), Z, 12); rotW(b("Head"), X, 16); rotW(b("Head"), Y, -10);
    // legs: knees bent forward, the right leg crossed over the left, feet pointed down, the right foot laid on the left
    rotW(b("thigh_l"), X, -20); rotW(b("thigh_r"), X, -28); rotW(b("calf_l"), X, 34); rotW(b("calf_r"), X, 40);
    for (let it = 0; it < 8; it++) { const fl = wpB(b("foot_l")), fr = wpB(b("foot_r")), mid = wpB(b("spine_03")).x * .5 + wpB(b("pelvis")).x * .5;
      const tl = mid - .02, tr = mid + .02; // the ankles meet under the body, the right just past the left
      const thl = wpB(b("thigh_l")), thr = wpB(b("thigh_r"));
      rotW(b("thigh_l"), Z, Math.atan2(tl - fl.x, thl.y - fl.y) / D * .8); rotW(b("thigh_r"), Z, Math.atan2(tr - fr.x, thr.y - fr.y) / D * .8);
      const dz = (fl.z + .07) - fr.z; rotW(b("thigh_r"), X, -dz * 60); const dy = fl.y - fr.y - .04; rotW(b("calf_r"), X, dy * 40); }
    rotW(b("foot_l"), X, 60); rotW(b("foot_r"), X, 52); rotW(b("foot_l"), Y, 14); rotW(b("foot_r"), Y, -12); }

  // CPU skinning into a static geometry (positions + normals + uv), in world space of the posed clone
  // src: the posed body's bones by name — hair and beard are driven by the BODY's skeleton (their own files rest the head lower)
  function bakeMesh(m, src) { const g = m.geometry, P = g.attributes.position, N = g.attributes.normal, SI = g.attributes.skinIndex, SW = g.attributes.skinWeight, sk = m.skeleton;
    m.updateMatrixWorld(true); sk.bones.forEach((bn) => bn.updateMatrixWorld(true));
    const bm = sk.bones.map((bn, i) => new T.Matrix4().multiplyMatrices(((src && src[bn.name]) || bn).matrixWorld, sk.boneInverses[i]));
    const n = P.count, pos = new Float32Array(n * 3), nor = new Float32Array(n * 3), v = new T.Vector3(), w = new T.Vector3(), nn = new T.Vector3(), acc = new T.Vector3(), accN = new T.Vector3(), M = new T.Matrix4(), N3 = new T.Matrix3();
    const bind = m.bindMatrix, bindI = m.bindMatrixInverse, toW = m.matrixWorld;
    for (let i = 0; i < n; i++) { v.fromBufferAttribute(P, i).applyMatrix4(bind); nn.fromBufferAttribute(N, i).transformDirection(bind); acc.set(0, 0, 0); accN.set(0, 0, 0);
      for (let k = 0; k < 4; k++) { const wt = SW.getComponent(i, k); if (!wt) continue; const j = SI.getComponent(i, k); w.copy(v).applyMatrix4(bm[j]); acc.addScaledVector(w, wt); w.copy(nn).transformDirection(bm[j]); accN.addScaledVector(w, wt); }
      acc.applyMatrix4(bindI).applyMatrix4(toW); accN.transformDirection(bindI).transformDirection(toW);
      pos[i * 3] = acc.x; pos[i * 3 + 1] = acc.y; pos[i * 3 + 2] = acc.z; nor[i * 3] = accN.x; nor[i * 3 + 1] = accN.y; nor[i * 3 + 2] = accN.z; }
    const o = new T.BufferGeometry(); o.setAttribute("position", new T.BufferAttribute(pos, 3)); o.setAttribute("normal", new T.BufferAttribute(nor, 3));
    if (g.attributes.uv) o.setAttribute("uv", g.attributes.uv.clone()); if (g.index) o.setIndex(g.index.clone()); return o; }
  function merge(list) { let nv = 0, ni = 0; for (const g of list) { nv += g.attributes.position.count; ni += g.index ? g.index.count : g.attributes.position.count; }
    const pos = new Float32Array(nv * 3), nor = new Float32Array(nv * 3), idx = new Uint32Array(ni); let ov = 0, oi = 0;
    for (const g of list) { const c = g.attributes.position.count; pos.set(g.attributes.position.array, ov * 3); nor.set(g.attributes.normal.array, ov * 3);
      if (g.index) { const a = g.index.array; for (let i = 0; i < a.length; i++) idx[oi + i] = a[i] + ov; oi += a.length; } else { for (let i = 0; i < c; i++) idx[oi + i] = i + ov; oi += c; } ov += c; }
    const o = new T.BufferGeometry(); o.setAttribute("position", new T.BufferAttribute(pos, 3)); o.setAttribute("normal", new T.BufferAttribute(nor, 3)); o.setIndex(new T.BufferAttribute(idx, 1)); return o; }

  // the perizoma: a linen cloth shrink-wrapped over the posed hips (sampled from the body itself), knotted on His right hip,
  // its hem falling unevenly to above the knees, the long end of the knot hanging down the right thigh
  function perizoma(body, B) { const P = body.attributes.position, pel = new T.Vector3().setFromMatrixPosition(B.pelvis.matrixWorld);
    const kL = new T.Vector3().setFromMatrixPosition(B.calf_l.matrixWorld), kR = new T.Vector3().setFromMatrixPosition(B.calf_r.matrixWorld);
    const y0 = pel.y + .045, y1 = Math.max(kL.y, kR.y) + .07, RS = 48, HS = 16, bins = [];
    for (let j = 0; j <= HS; j++) { const y = y0 + (y1 - y0) * j / HS; let cx = 0, cz = 0, c = 0;
      for (let i = 0; i < P.count; i++) { const py = P.getY(i); if (Math.abs(py - y) > .03) continue; const px = P.getX(i); if (Math.abs(px - pel.x) > .3) continue; cx += px; cz += P.getZ(i); c++; }
      cx = c ? cx / c : pel.x; cz = c ? cz / c : pel.z; const r = new Float32Array(RS).fill(.06);
      for (let i = 0; i < P.count; i++) { const py = P.getY(i); if (Math.abs(py - y) > .045) continue; const px = P.getX(i) - cx, pz = P.getZ(i) - cz; if (Math.abs(px) > .3) continue;
        const a = Math.atan2(pz, px), k = ((Math.round(a / (Math.PI * 2) * RS) % RS) + RS) % RS, d = Math.hypot(px, pz); for (const kk of [k, (k + 1) % RS, (k + RS - 1) % RS]) if (d > r[kk]) r[kk] = d; }
      bins.push({ y, cx, cz, r }); }
    const pos = [], idx = [];
    for (let j = 0; j <= HS; j++) { const B0 = bins[j], v = j / HS;
      for (let i = 0; i <= RS; i++) { const a = i / RS * Math.PI * 2, ii = i % RS; const side = Math.cos(a); // +1 = His left, -1 = His right (the knot side)
        const fold = 1 + (.035 + .07 * v) * Math.sin(a * 7 + v * 2) + .03 * Math.sin(a * 13);
        const rr = (B0.r[ii] + .016 + .03 * v * v) * fold; // (fold amplitude grows toward the hem)
        // slung low across the hips (higher on the left, dropping to the knot on the right); the hem longer on the right
        const top = (.03 * side - .012 * Math.max(0, Math.sin(a))) * (1 - v), hem = v * v * ((side < 0 ? -.09 : .02) * Math.abs(side) - .025 * Math.sin(a * 5) - .006 * Math.sin(a * 11));
        pos.push(B0.cx + Math.cos(a) * rr, B0.y + top + hem, B0.cz + Math.sin(a) * rr); } }
    for (let j = 0; j < HS; j++) for (let i = 0; i < RS; i++) { const a = j * (RS + 1) + i, b = a + RS + 1; idx.push(a, b, a + 1, b, b + 1, a + 1); }
    // the knot and its hanging end on the right hip: a gathered fold that falls flat against the thigh, widening as it drops
    const base = pos.length / 3, kx = bins[1].cx - bins[1].r[RS / 2] + .01, kz = bins[1].cz + bins[1].r[(RS * 3 / 4) | 0] * .2 + .03;
    const L = 9, len = (y0 - y1) + .2; for (let j = 0; j <= L; j++) { const v = j / L, y = y0 - .01 - v * len, w = .025 + .055 * v;
      const x = kx - .012 - .02 * Math.sin(v * 2.4), z = kz + .02 * Math.sin(v * 4); pos.push(x + w * .55, y - .02 * v, z + w * .6, x - .012, y, z + .012, x - w * .3, y - .03 * v, z - w * .7); }
    for (let j = 0; j < L; j++) for (let k = 0; k < 2; k++) { const a = base + j * 3 + k, b = a + 3; idx.push(a, b, a + 1, b, b + 1, a + 1); }
    { const c = base - 0; } // (the knot itself is the gathered top of this fold)
    const g = new T.BufferGeometry(); g.setAttribute("position", new T.Float32BufferAttribute(pos, 3)); g.setIndex(idx); g.computeVertexNormals(); return g; }

  function bake() { if (BAKED) return BAKED; const V = window.VCHAR; if (!V || !V.S || !V.S.glb || !V.S.glb.male_head) return null;
    const parts = []; let B = null; const take = (key, re) => { const src = V.S.glb[key]; if (!src) return null; const sc = T.SkeletonUtils.clone(src.scene); let mesh = null, bones = {};
      sc.traverse((o) => { if (o.isBone) bones[o.name] = o; if (o.isSkinnedMesh && re.test(o.name)) mesh = o; }); sc.updateMatrixWorld(true); return { sc, mesh, bones }; };
    const body = take("male_head", /SuperHero_/), eyes = take("male_head", /^Eyes$/), hair = take("hair_long", /Hair/), beard = take("hair_beard", /Hair/);
    pose(body.bones); body.sc.updateMatrixWorld(true); B = body.bones;
    const bodyG = merge([bakeMesh(body.mesh)].concat(eyes && eyes.mesh ? [bakeMesh(eyes.mesh, B)] : [])); // the eyes become the closed lids of the carving
    const hairG = merge([hair, beard].filter((p) => p && p.mesh).map((p) => bakeMesh(p.mesh, B)));
    const cloth = perizoma(bodyG, B);
    const wp = (n) => new T.Vector3().setFromMatrixPosition(B[n].matrixWorld);
    // nails at the palms (between hand bone and middle knuckle), and through both feet
    const nailL = wp("hand_l").lerp(wp("middle_01_l"), .55), nailR = wp("hand_r").lerp(wp("middle_01_r"), .55), nailF = wp("foot_l").lerp(wp("foot_r"), .5).lerp(wp("ball_r"), .35);
    // origin = midpoint between the palms, on the beam
    const o = nailL.clone().add(nailR).multiplyScalar(.5); o.z -= .03; for (const g of [bodyG, hairG, cloth]) g.translate(-o.x, -o.y, -o.z);
    for (const v of [nailL, nailR, nailF]) v.sub(o);
    bodyG.computeBoundingBox(); const bb = bodyG.boundingBox;
    // the wounds: hands, feet and the lance wound in His right side (below the right breast), with a little painted blood
    const side = wp("spine_03").sub(o); side.x -= .1; side.y -= .04; side.z += .1;
    BAKED = { body: bodyG, hair: hairG, cloth, top: bb.max.y, foot: bb.min.y, back: bb.min.z, span: nailL.x - nailR.x, nailL, nailR, nailF, side };
    for (const p of [body, eyes, hair, beard]) if (p && p.sc) p.sc.traverse((q) => { if (q.isMesh && q.skeleton) q.skeleton.dispose && 0; });
    return BAKED; }
  CR.bake = bake;

  // ---- materials (shared) ----
  const MC = {};
  function noiseTex(key, base, spots, n = 900, sz = 128) { if (MC["t" + key]) return MC["t" + key]; const c = document.createElement("canvas"); c.width = c.height = sz; const g = c.getContext("2d"); g.fillStyle = base; g.fillRect(0, 0, sz, sz);
    for (let i = 0; i < n; i++) { g.fillStyle = spots[Math.random() * spots.length | 0]; g.globalAlpha = Math.random() * .25; g.fillRect(Math.random() * sz, Math.random() * sz, 1 + Math.random() * 3, 1 + Math.random() * 3); }
    const t = new T.CanvasTexture(c); t.wrapS = t.wrapT = T.RepeatWrapping; t.colorSpace = T.SRGBColorSpace; return (MC["t" + key] = t); }
  function env(m, k) { try { if (window.VCHAR && VCHAR.envMap) { m.envMap = VCHAR.envMap(); m.envMapIntensity = k; } } catch (e) { /* no env */ } return m; }
  // kind: "wood" = carved and painted (polychrome): flesh in pale ochre, hair dark umber, white linen with a gilt hem line
  //       "stone" = weathered pietra serena; "gilt" = gilt copper (the altar cross)
  function mats(kind) { if (MC[kind]) return MC[kind]; let m;
    if (kind === "stone") { const t = noiseTex("stone", "#8d887e", ["#5a564e", "#b5afa2", "#6c7058", "#3e3a34"], 1600); const s = env(new T.MeshStandardMaterial({ color: 0xb4ada0, map: t, roughness: .95 }), .15);
      m = { flesh: s, hair: s, cloth: s, blood: s, cross: s }; }
    else if (kind === "gilt") { const g = env(new T.MeshStandardMaterial({ color: 0xd8a94a, metalness: 1, roughness: .34 }), 1.1); m = { flesh: g, hair: g, cloth: g, blood: g, cross: g }; }
    else { const crack = noiseTex("poly", "#ffffff", ["#7a6a58", "#c8b8a0", "#ffffff"], 700);
      m = { flesh: env(new T.MeshStandardMaterial({ color: 0xc6a27a, map: crack, roughness: .6 }), .3),
        hair: env(new T.MeshStandardMaterial({ color: 0x2a1c12, roughness: .7 }), .2),
        cloth: env(new T.MeshStandardMaterial({ color: 0xe6dcc6, map: crack, roughness: .74, side: T.DoubleSide }), .25),
        blood: new T.MeshStandardMaterial({ color: 0x6a0c0a, roughness: .35 }),
        cross: env(new T.MeshStandardMaterial({ color: 0x8a6646, map: noiseTex("wood", "#7a5a3c", ["#3e2a1a", "#9a7a54", "#2e2014"], 2400), roughness: .82 }), .15) }; }
    m.cloth.side = T.DoubleSide; return (MC[kind] = m); }
  CR.mats = mats;
  // the titulus, written as on the Tuscan crosses (Cimabue, Arezzo: HIC EST IHESUS NAZARENUS REX IUDEORUM)
  function titTex(kind) { const k = "tit" + kind; if (MC[k]) return MC[k]; const c = document.createElement("canvas"); c.width = 256; c.height = 96; const g = c.getContext("2d");
    g.fillStyle = kind === "stone" ? "#9a958a" : kind === "gilt" ? "#c89a3a" : "#8a1c14"; g.fillRect(0, 0, 256, 96); g.strokeStyle = kind === "wood" ? "#d8b050" : "rgba(40,30,20,.6)"; g.lineWidth = 5; g.strokeRect(4, 4, 248, 88);
    g.fillStyle = kind === "wood" ? "#f0d890" : "rgba(30,24,18,.85)"; g.font = "bold 22px Georgia, serif"; g.textAlign = "center"; g.textBaseline = "middle";
    ["HIC EST IHESVS", "NAZARENVS REX", "IVDEORVM"].forEach((s, i) => g.fillText(s, 128, 24 + i * 24));
    const t = new T.CanvasTexture(c); t.colorSpace = T.SRGBColorSpace; return (MC[k] = t); }

  const GEO = {}; const gbox = (w, h, d) => { const k = w + "," + h + "," + d; return GEO[k] || (GEO[k] = new T.BoxGeometry(w, h, d)); };
  // corpus(h, kind): the figure alone, scaled so the head-to-feet height is h; origin = nail line between the palms
  CR.corpus = function (h = .9, kind = "wood") { const b = bake(), g = new T.Group(); if (!b) return g; const m = mats(kind), k = h / (b.top - b.foot);
    const add = (geo, mt) => { const o = new T.Mesh(geo, mt); o.scale.setScalar(k); o.castShadow = true; o.receiveShadow = true; g.add(o); return o; };
    add(b.body, m.flesh); add(b.hair, m.hair); add(b.cloth, m.cloth);
    if (kind === "wood") { if (!GEO.drop) { GEO.drop = new T.SphereGeometry(.018, 6, 5); GEO.nail = new T.CylinderGeometry(.012, .012, .06, 6); GEO.nail.rotateX(Math.PI / 2); }
      for (const p of [b.nailL, b.nailR, b.nailF]) { const n = new T.Mesh(GEO.nail, m.hair); n.position.copy(p).multiplyScalar(k); n.position.z += .02 * k; n.scale.setScalar(k); g.add(n);
        const d = new T.Mesh(GEO.drop, m.blood); d.position.copy(n.position); d.position.y -= .03 * k; d.scale.set(k * .8, k * 2.2, k * .6); g.add(d); }
      const s = new T.Mesh(GEO.drop, m.blood); s.position.copy(b.side).multiplyScalar(k); s.scale.set(k * .32, k * 1.5, k * .3); s.rotation.z = -.35; g.add(s);
      const s2 = new T.Mesh(GEO.drop, m.blood); s2.position.copy(s.position); s2.position.y -= .045 * k; s2.position.x += .008 * k; s2.scale.set(k * .14, k * 1.8, k * .14); g.add(s2); }
    g.userData.k = k; g.userData.b = b; return g; };

  // a wayside cross (croce viaria): the corpus on a squared cross of chestnut, the titulus above, a small gabled roof of boards and
  // shingles over it to keep off the rain, set in a stepped stone base. opts: {h: total height, kind: "wood"|"stone", roof: true}
  CR.wayside = function (o = {}) { const H = o.h || 3.4, kind = o.kind || "wood", g = new T.Group(), b = bake(), m = mats(kind), wood = kind === "stone" ? m.cross : mats("wood").cross;
    const beamY = H * .74, post = kind === "stone" ? .2 : .14, figH = H * .34;
    const add = (geo, mt, x, y, z, ry = 0, rz = 0) => { const q = new T.Mesh(geo, mt); q.position.set(x, y, z); q.rotation.set(0, ry, rz); q.castShadow = true; q.receiveShadow = true; g.add(q); return q; };
    add(gbox(post, H - .44, post * .9), wood, 0, .44 + (H - .44) / 2, 0); const span = b ? b.span * figH / (b.top - b.foot) : .8; add(gbox(span + .34, post * .85, post * .9), wood, 0, beamY, 0);
    const st = mats("stone").cross; add(gbox(1.0, .22, 1.0), st, 0, .11, 0); add(gbox(.66, .22, .66), st, 0, .33, 0);
    const tit = new T.Mesh(gbox(.34, .13, .025), [wood, wood, wood, wood, new T.MeshStandardMaterial({ map: titTex(kind), roughness: .8 }), wood]); tit.position.set(0, beamY + figH * .42, post * .45 + .015); g.add(tit);
    if (b) { const c = CR.corpus(figH, kind); c.position.set(0, beamY, post * .45 + .01 - b.back * c.userData.k * .9); g.add(c); g.userData.corpus = c; }
    if (o.roof !== false) { const rw = span * .5 + .34, pitch = .52, ry = H + .03 - Math.sin(pitch) * rw; // ridge on the post head const sh = MC.shingle || (MC.shingle = env(new T.MeshStandardMaterial({ color: 0x6a5238, roughness: .9, map: noiseTex("sh", "#6a5038", ["#3a2a1c", "#8a6a48"], 1800) }), .1));
      // two boards meeting at a ridge over the post head, eaves well forward of the corpus to keep the rain off it
      for (const s of [-1, 1]) add(gbox(rw, .04, .62), sh, s * Math.cos(pitch) * rw / 2, ry + Math.sin(pitch) * rw / 2, .14, 0, -s * pitch);
      add(gbox(.06, .06, .64), wood, 0, ry + Math.sin(pitch) * rw + .01, .14); for (const s of [-1, 1]) add(gbox(.05, .05, .5), wood, s * (rw * .9 * Math.cos(pitch)), ry + .02, .1); }
    g.userData.beamY = beamY; return g; };

  // the altar cross: gilt copper, on a foot, with its small corpus (Innocent III's cross between the two candles)
  CR.altar = function (h = .62) { const g = new T.Group(), m = mats("gilt"), gl = m.cross;
    const foot = new T.Mesh(new T.LatheGeometry([[0, 0], [.1, 0], [.1, .02], [.05, .06], [.03, .12], [.045, .14], [.02, .17], [0, .17]].map(([r, y]) => new T.Vector2(r, y)), 12), gl); g.add(foot);
    const up = new T.Mesh(gbox(.035, h - .17, .02), gl); up.position.y = .17 + (h - .17) / 2; g.add(up); const arY = .17 + (h - .17) * .68; const ar = new T.Mesh(gbox(.26, .035, .02), gl); ar.position.y = arY; g.add(ar);
    for (const [x, y] of [[0, h], [-.13, arY], [.13, arY]]) { const t = new T.Mesh(gbox(.055, .055, .024), gl); t.position.set(x, y, 0); g.add(t); }
    const tit = new T.Mesh(gbox(.07, .03, .006), gl); tit.position.set(0, arY + .085, .014); g.add(tit);
    const b = bake(); if (b) { const c = CR.corpus(.2, "gilt"); c.position.set(0, arY - .002, .016 - b.back * c.userData.k); g.add(c); }
    g.traverse((q) => { if (q.isMesh) q.castShadow = true; }); return g; };
})();
