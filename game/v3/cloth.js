// MERCY — verlet cloth for capes and mantles (Elias's pilgrim cloak, Count Ruggero's mantle, Anselm's cappa, Mira's mantle).
// vchar.js builds each mantle as a skinned sheet; CLOTH.add() keeps that sheet hidden as the "skin target": its top
// rows (the yoke over the shoulders) stay pinned to the skeleton, the rows below are simulated as a particle grid:
//   gravity, air drag toward the world wind (FX.wind / FX.gust, near-still indoors), an aerodynamic lift on the surface
//   normal (billowing), velocity inherited from the pinned yoke (streams behind when running, billows on jumps and rolls),
//   distance constraints (structural, shear, bend), a soft pull toward the skinned shape near the shoulders, capsule
//   colliders on torso / thighs / shins / upper arms so it never passes through the body, and the floor.
// Fixed 60 Hz steps from game time (V3API.time), pins interpolated across sub-steps, buffers allocated once, fewer
// iterations on the low preset. Runs from scene.onBeforeRender, after the animation mixers and scripted IK, and is
// deterministic under V3DBG.run (a long gap without rendering simply re-drapes the cloth on the skeleton).
(function () {
  "use strict";
  const T = window.THREE; if (!T) return;
  const CL = window.CLOTH = { list: [], on: !/[?&]nocloth/.test(location.search), stats: { ms: 0, n: 0 } };
  const LOW = () => !!(window.QUAL && (QUAL.name === "low" || QUAL.MOBILE));
  const _v = new T.Vector3(), _m = new T.Matrix4(), _mi = new T.Matrix4(), _a = new T.Vector3(), _b = new T.Vector3();
  const PIN_ROWS = 3;      // rows 0..2 = the yoke (v < .16 in vchar's mantle): skinned exactly
  const SHAPE_ROWS = 5;    // rows 3..7: soft pull toward the skinned drape, fading out down the cape
  const CAPS = [["pelvis", "neck_01", .15, .02], ["spine_01", "spine_03", .165, 0], ["thigh_l", "calf_l", .085, 0], ["thigh_r", "calf_r", .085, 0],
    ["calf_l", "foot_l", .065, 0], ["calf_r", "foot_r", .065, 0], ["upperarm_l", "lowerarm_l", .055, 0], ["upperarm_r", "lowerarm_r", .055, 0]];

  // spec: { stiff, drag, lift, len } overrides per character (vchar CAST mantle.cloth)
  CL.add = function (inst, skin, spec = {}) {
    if (!skin || !skin.geometry || !skin.isSkinnedMesh) return null;
    const geo = skin.geometry, n = geo.attributes.position.count, cols = spec.cols || 19, rows = n / cols;
    if (rows !== Math.floor(rows)) return null;
    const idx = geo.index.array;
    // render mesh: same topology, positions written in the parent's local space each frame
    const pos = new Float32Array(n * 3), nrm = new Float32Array(n * 3);
    const rg = new T.BufferGeometry();
    const pa = new T.BufferAttribute(pos, 3); pa.setUsage(T.DynamicDrawUsage); rg.setAttribute("position", pa);
    const na = new T.BufferAttribute(nrm, 3); na.setUsage(T.DynamicDrawUsage); rg.setAttribute("normal", na);
    // triplanar detail rides with the cloth: rest (bind) coordinates in their own attributes
    rg.setAttribute("restP", new T.BufferAttribute(new Float32Array(geo.attributes.position.array), 3));
    rg.setAttribute("restN", new T.BufferAttribute(new Float32Array(geo.attributes.normal.array), 3));
    rg.setIndex(new T.BufferAttribute(new Uint16Array(idx), 1));
    const mat = clothMat(skin.material);
    const mesh = new T.Mesh(rg, mat); mesh.name = "ClothMantle"; mesh.castShadow = true; mesh.receiveShadow = false; mesh.frustumCulled = false;
    skin.parent.add(mesh); skin.visible = false;
    // constraints from the bind geometry (world scale applied at first update)
    const bp = geo.attributes.position.array, cons = [];
    const add = (a, b, k) => { cons.push(a, b, Math.hypot(bp[a * 3] - bp[b * 3], bp[a * 3 + 1] - bp[b * 3 + 1], bp[a * 3 + 2] - bp[b * 3 + 2]), k); };
    for (let j = 0; j < rows; j++) for (let i = 0; i < cols; i++) { const a = j * cols + i;
      if (i + 1 < cols) add(a, a + 1, 1); if (j + 1 < rows) add(a, a + cols, 1);
      if (i + 1 < cols && j + 1 < rows) { add(a, a + cols + 1, .5); add(a + 1, a + cols, .5); }
      if (j + 2 < rows) add(a, a + 2 * cols, .25); if (i + 2 < cols) add(a, a + 2, .2); }
    const nc = cons.length / 4, C = new Float32Array(cons);
    const bones = inst.bones, B = (nm) => bones[nm] && bones[nm][0];
    const caps = CAPS.map((c) => ({ a: B(c[0]), b: B(c[1]), r: c[2], ex: c[3] })).filter((c) => c.a && c.b);
    const c = { inst, skin, mesh, mat, n, cols, rows, C, nc, caps, spec,
      x: new Float32Array(n * 3), p: new Float32Array(n * 3), tgt: new Float32Array(n * 3), pin0: new Float32Array(cols * PIN_ROWS * 3),
      wn: new Float32Array(n * 3), capP: new Float32Array(caps.length * 7), scale: 0, t: -1, acc: 0, init: 0, floorY: -1e9, root: inst.root };
    CL.list.push(c); hook(); return c;
  };
  // MeshStandard from vchar's pbrMat, with the triplanar coordinates read from the rest attributes
  function clothMat(src) {
    const V = window.VCHAR, o = src.userData && src.userData.pbr;
    const m = V ? V.pbrMat({ map: null, side: T.DoubleSide }, { color: src.color.getHex(), pbr: o }, src.userData.kind || "wool") : new T.MeshStandardMaterial({ color: src.color, roughness: .95, side: T.DoubleSide });
    m.side = T.DoubleSide; m.userData.clip = "cloth";
    const prev = m.onBeforeCompile;
    m.onBeforeCompile = function (sh, r) { if (prev) prev.call(this, sh, r);
      sh.vertexShader = "attribute vec3 restP; attribute vec3 restN;\n" + sh.vertexShader.replace("vTriP = position; vTriN = normal;", "vTriP = restP; vTriN = restN;"); };
    return m;
  }
  // chain onto scene.onBeforeRender once the main scene exists (after the church / story hooks, so their IK is final)
  let hooked = 0;
  function hook() { if (hooked) return; const sc = window.V3API && V3API.scene; if (!sc) { setTimeout(hook, 200); return; } hooked = 1;
    const prev = sc.onBeforeRender; sc.onBeforeRender = function () { if (prev) prev.apply(this, arguments); try { CL.update(); } catch (e) { if (!CL.err) { CL.err = e; console.warn("CLOTH", e); } } }; }

  const visible = (o) => { for (; o; o = o.parent) { if (!o.visible) return false; if (o.isScene) return true; } return false; };
  const _cp = new T.Vector3(); let order = [];
  CL.update = function () {
    if (!CL.on) return; const t0 = performance.now();
    const now = window.V3API ? V3API.time : performance.now() / 1000; let prune = 0;
    const cam = window.V3API && V3API.cam; if (cam) cam.getWorldPosition(_cp);
    order.length = 0;
    for (const c of CL.list) { if (!c.skin.parent || !visible(c.skin.parent)) { c.init = 0; if (++c.off > 900) prune = 1; continue; } c.off = 0;
      c.root.getWorldPosition(_v); c.dist = cam ? _v.distanceTo(_cp) : 0; order.push(c); }
    // level of detail: only the nearest few capes (and none far from the camera) are simulated; the rest fall back to the skinned drape
    order.sort((a, b) => a.dist - b.dist); const budget = LOW() ? 2 : 4;
    for (let i = 0; i < order.length; i++) { const c = order[i], sim = i < budget && c.dist < (LOW() ? 16 : 24);
      if (sim !== c.mesh.visible) { c.mesh.visible = sim; c.skin.visible = !sim; c.init = 0; }
      if (sim) step(c, now); }
    if (prune) CL.list = CL.list.filter((c) => c.off <= 900 || visible(c.root)); // dead foes taken out of the scene
    CL.stats.ms = CL.stats.ms * .95 + (performance.now() - t0) * .05; CL.stats.n = Math.min(order.length, budget);
  };
  // skinned vertex i -> world, into arr at o
  function skinW(c, i, arr, o) { c.skin.getVertexPosition(i, _v); _v.applyMatrix4(c.skin.matrixWorld); arr[o] = _v.x; arr[o + 1] = _v.y; arr[o + 2] = _v.z; }

  function step(c, now) {
    const { n, cols, x, p, tgt, pin0 } = c, npin = cols * PIN_ROWS, nshape = cols * Math.min(c.rows, PIN_ROWS + SHAPE_ROWS);
    if (!c.scale) { c.skin.getWorldScale(_v); c.scale = _v.x; }
    // targets: pins exact, the shoulder rows as soft shape targets
    for (let i = 0; i < nshape; i++) skinW(c, i, tgt, i * 3);
    // floor under the character
    c.root.parent.getWorldPosition(_v); c.floorY = _v.y + .015;
    let gap = c.t < 0 ? 1 : now - c.t; c.t = now;
    if (!c.init || gap > .25 || gap < 0) { // (re)drape on the skeleton
      for (let i = 0; i < n; i++) { if (i >= nshape) skinW(c, i, tgt, i * 3); const o = i * 3; x[o] = p[o] = tgt[o]; x[o + 1] = p[o + 1] = tgt[o + 1]; x[o + 2] = p[o + 2] = tgt[o + 2]; }
      for (let i = 0; i < npin * 3; i++) pin0[i] = tgt[i]; c.init = 1; c.acc = 0; gap = 0;
      // a few settling steps so the first frame already hangs
      capsules(c); for (let k = 0; k < 20; k++) sim(c, 1 / 60, 1, 1, 0);
    }
    c.acc = Math.min(c.acc + gap, 4 / 60); let ns = 0; while (c.acc >= 1 / 60 - 1e-6) { c.acc -= 1 / 60; ns++; }
    if (ns) { capsules(c); normals(c, c.wn, x); for (let k = 1; k <= ns; k++) sim(c, 1 / 60, k / ns, 0, 1); }
    for (let i = 0; i < npin * 3; i++) pin0[i] = tgt[i];
    write(c);
  }
  // capsule endpoints in world space (radius scaled with the character)
  function capsules(c) { const P = c.capP; let o = 0;
    for (const cp of c.caps) { cp.a.getWorldPosition(_a); cp.b.getWorldPosition(_b);
      P[o] = _a.x; P[o + 1] = _a.y; P[o + 2] = _a.z; P[o + 3] = _b.x; P[o + 4] = _b.y + cp.ex; P[o + 5] = _b.z; P[o + 6] = cp.r * c.hgt(); o += 7; } }

  function sim(c, dt, f, settle, aero) {
    const { n, cols, x, p, tgt, pin0, C, nc, wn } = c, npin = cols * PIN_ROWS, nshape = cols * Math.min(c.rows, PIN_ROWS + SHAPE_ROWS), sp = c.spec;
    // pins: interpolate previous -> current pose across sub-steps
    for (let i = 0; i < npin * 3; i++) { const v = pin0[i] + (tgt[i] - pin0[i]) * f; p[i] = x[i]; x[i] = v; }
    const W = window.FX && FX.wind, gust = window.FX ? FX.gust || .5 : .5, indoor = c.indoor();
    const t = (window.V3API ? V3API.time : 0);
    const wk = indoor ? .06 : 1, wx = (W ? W.x : .6) * wk * (.55 + gust), wz = (W ? W.z : .2) * wk * (.55 + gust);
    const drag = sp.drag || 2.2, lift = aero ? (sp.lift || 1.6) : 0, damp = settle ? .9 : .992, g = -9.8 * dt * dt;
    for (let i = npin; i < n; i++) { const o = i * 3;
      let vx = (x[o] - p[o]) * damp, vy = (x[o + 1] - p[o + 1]) * damp, vz = (x[o + 2] - p[o + 2]) * damp;
      // flutter: a little turbulent air, stronger at the hem
      const row = (i / cols) | 0, hem = row / (c.rows - 1);
      const tx = wx + (indoor ? 0 : Math.sin(t * 3.1 + row * .7 + (i % cols) * .9) * .5 * gust * hem);
      const tz = wz + (indoor ? 0 : Math.cos(t * 2.3 + row * .5 + (i % cols) * 1.3) * .5 * gust * hem);
      const rvx = tx - vx / dt, rvy = -vy / dt, rvz = tz - vz / dt; // air relative to the cloth (m/s)
      let ax = rvx * drag, ay = rvy * drag * .6, az = rvz * drag;
      if (lift) { const nx = wn[o], ny = wn[o + 1], nz = wn[o + 2], d = (rvx * nx + rvy * ny + rvz * nz) * lift; ax += nx * d; ay += ny * d; az += nz * d; }
      p[o] = x[o]; p[o + 1] = x[o + 1]; p[o + 2] = x[o + 2];
      x[o] += vx + ax * dt * dt; x[o + 1] += vy + g + ay * dt * dt; x[o + 2] += vz + az * dt * dt;
    }
    const it = settle ? 3 : (LOW() || c.inst !== (window.V3API && V3API.E && V3API.E.inst)) ? 3 : 4, stiff = sp.stiff || 1;
    for (let k = 0; k < it; k++) {
      for (let q = 0; q < nc; q++) { const a = C[q * 4] | 0, b = C[q * 4 + 1] | 0, L = C[q * 4 + 2] * c.scale, w = C[q * 4 + 3] * stiff;
        const pa = a < npin, pb = b < npin; if (pa && pb) continue;
        const ao = a * 3, bo = b * 3, dx = x[bo] - x[ao], dy = x[bo + 1] - x[ao + 1], dz = x[bo + 2] - x[ao + 2], d = Math.sqrt(dx * dx + dy * dy + dz * dz) || 1e-6;
        let s = (d - L) / d; if (s < 0) s *= w * .5; else s *= Math.min(1, w * 1.2); // resists stretch hard, folds easily
        if (pa) { x[bo] -= dx * s; x[bo + 1] -= dy * s; x[bo + 2] -= dz * s; }
        else if (pb) { x[ao] += dx * s; x[ao + 1] += dy * s; x[ao + 2] += dz * s; }
        else { s *= .5; x[ao] += dx * s; x[ao + 1] += dy * s; x[ao + 2] += dz * s; x[bo] -= dx * s; x[bo + 1] -= dy * s; x[bo + 2] -= dz * s; } }
      // soft drape near the shoulders
      for (let i = npin; i < nshape; i++) { const o = i * 3, r = ((i / cols) | 0) - PIN_ROWS, kk = (settle ? .5 : .22) * (1 - r / SHAPE_ROWS);
        x[o] += (tgt[o] - x[o]) * kk; x[o + 1] += (tgt[o + 1] - x[o + 1]) * kk; x[o + 2] += (tgt[o + 2] - x[o + 2]) * kk; }
      if (k & 1 || k === it - 1) collide(c, npin); // bodies are convex & slow next to the cloth: every other pass is enough
    }
  }
  function collide(c, npin) {
    const { n, x, capP } = c, nca = c.caps.length, fy = c.floorY, th = .018 * c.hgt();
    for (let i = npin; i < n; i++) { const o = i * 3; let px = x[o], py = x[o + 1], pz = x[o + 2];
      for (let k = 0; k < nca; k++) { const q = k * 7, ax = capP[q], ay = capP[q + 1], az = capP[q + 2], bx = capP[q + 3] - ax, by = capP[q + 4] - ay, bz = capP[q + 5] - az, r = capP[q + 6] + th;
        const bb = bx * bx + by * by + bz * bz || 1e-6; let u = ((px - ax) * bx + (py - ay) * by + (pz - az) * bz) / bb; u = u < 0 ? 0 : u > 1 ? 1 : u;
        const dx = px - (ax + bx * u), dy = py - (ay + by * u), dz = pz - (az + bz * u), d2 = dx * dx + dy * dy + dz * dz;
        if (d2 < r * r) { const d = Math.sqrt(d2) || 1e-6, s = (r - d) / d; px += dx * s; py += dy * s; pz += dz * s; } }
      if (py < fy) { py = fy; c.p[o] = c.p[o] + (px - c.p[o]) * .5; c.p[o + 2] = c.p[o + 2] + (pz - c.p[o + 2]) * .5; } // friction on the floor
      x[o] = px; x[o + 1] = py; x[o + 2] = pz; }
  }
  // area-weighted vertex normals from an index buffer, no allocation
  function normals(c, out, P) { const ix = c.mesh.geometry.index.array; out.fill(0);
    for (let t = 0; t < ix.length; t += 3) { const a = ix[t] * 3, b = ix[t + 1] * 3, d = ix[t + 2] * 3;
      const e1x = P[b] - P[a], e1y = P[b + 1] - P[a + 1], e1z = P[b + 2] - P[a + 2], e2x = P[d] - P[a], e2y = P[d + 1] - P[a + 1], e2z = P[d + 2] - P[a + 2];
      const nx = e1y * e2z - e1z * e2y, ny = e1z * e2x - e1x * e2z, nz = e1x * e2y - e1y * e2x;
      out[a] += nx; out[a + 1] += ny; out[a + 2] += nz; out[b] += nx; out[b + 1] += ny; out[b + 2] += nz; out[d] += nx; out[d + 1] += ny; out[d + 2] += nz; }
    for (let i = 0; i < out.length; i += 3) { const l = Math.hypot(out[i], out[i + 1], out[i + 2]) || 1; out[i] /= l; out[i + 1] /= l; out[i + 2] /= l; } }
  // world -> parent-local for rendering
  function write(c) { const par = c.mesh.parent; par.updateWorldMatrix(true, false); _mi.copy(par.matrixWorld).invert(); const e = _mi.elements;
    const pos = c.mesh.geometry.attributes.position, A = pos.array, x = c.x;
    for (let i = 0; i < c.n * 3; i += 3) { const X = x[i], Y = x[i + 1], Z = x[i + 2]; A[i] = e[0] * X + e[4] * Y + e[8] * Z + e[12]; A[i + 1] = e[1] * X + e[5] * Y + e[9] * Z + e[13]; A[i + 2] = e[2] * X + e[6] * Y + e[10] * Z + e[14]; }
    pos.needsUpdate = true; const nr = c.mesh.geometry.attributes.normal; normals(c, nr.array, A); nr.needsUpdate = true; }
  // helpers bound per cape
  const proto = { hgt() { if (!this._h) { this.root.getWorldScale(_v); this._h = (this.inst.baseH || 1.8) * _v.x / 1.8; } return this._h; },
    indoor() { const E = window.V3API && V3API.E; return !!(E && (E.br === "church" || (W3.BR[E.br] && W3.BR[E.br].indoor))); } };
  const add0 = CL.add; CL.add = function (inst, skin, spec) { const c = add0(inst, skin, spec); if (c) { c.hgt = proto.hgt; c.indoor = proto.indoor; } return c; };
  CL.reset = function () { for (const c of CL.list) c.init = 0; };
  CL.remove = function (inst) { CL.list = CL.list.filter((c) => c.inst !== inst); };
})();
