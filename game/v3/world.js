// MERCY 2.5D — world: path graph, terrain, static batching of the CC0 Quaternius kits, level dressing.
(function () {
  "use strict";
  const T = THREE, UP = new T.Vector3(0, 1, 0);
  const W3 = { BR: {}, list: [], fires: [], TPL: {}, MAN: null };
  // ---------- deterministic random / noise ----------
  let seed = (window.LEVEL && window.LEVEL.seed) || 7; const rnd = () => { seed = (seed * 16807) % 2147483647; return (seed - 1) / 2147483646; }; // LEVEL.seed: same seed = same scatter
  W3.rnd = rnd; W3.seed = (s) => { seed = s; };
  const hash = (x, z) => { const s = Math.sin(x * 127.1 + z * 311.7) * 43758.5453; return s - Math.floor(s); };
  function vn(x, z) { const xi = Math.floor(x), zi = Math.floor(z), xf = x - xi, zf = z - zi, u = xf * xf * (3 - 2 * xf), v = zf * zf * (3 - 2 * zf);
    const a = hash(xi, zi), b = hash(xi + 1, zi), c = hash(xi, zi + 1), d = hash(xi + 1, zi + 1); return a + (b - a) * u + (c - a) * v + (a - b - c + d) * u * v; }
  const fbm = (x, z) => { let s = 0, a = .5, f = 1; for (let i = 0; i < 5; i++) { s += a * vn(x * f, z * f); f *= 2.03; a *= .5; } return s; };
  W3.fbm = fbm;
  const sstep = (a, b, x) => { const t = Math.max(0, Math.min(1, (x - a) / (b - a))); return t * t * (3 - 2 * t); };

  // ---------- path graph ----------
  function branch(id, pts, o = {}) {
    const V = (p) => new T.Vector3(p[0], p[2] || 0, p[1]);
    let poly;
    if (o.raw) poly = pts.map(V);
    else {
      const P = pts.map(V); poly = [P[0]]; const R = o.r || 6;
      for (let i = 1; i < P.length - 1; i++) {
        const a = P[i - 1], b = P[i], c = P[i + 1], l1 = a.distanceTo(b), l2 = b.distanceTo(c), d = Math.min(R, l1 * .45, l2 * .45);
        const p1 = b.clone().lerp(a, d / l1), p2 = b.clone().lerp(c, d / l2);
        for (let k = 0; k <= 20; k++) { const t = k / 20; poly.push(new T.Vector3().addScaledVector(p1, (1 - t) * (1 - t)).addScaledVector(b, 2 * t * (1 - t)).addScaledVector(p2, t * t)); }
      }
      poly.push(P[P.length - 1]);
    }
    const cum = [0]; for (let i = 1; i < poly.length; i++) cum.push(cum[i - 1] + Math.hypot(poly[i].x - poly[i - 1].x, poly[i].z - poly[i - 1].z));
    const L = cum[cum.length - 1], n = Math.max(2, Math.round(L / .25) + 1), st = L / (n - 1);
    const X = new Float32Array(n), Y = new Float32Array(n), Z = new Float32Array(n); let j = 0;
    for (let i = 0; i < n; i++) { const s = i * st; while (j < cum.length - 2 && cum[j + 1] < s) j++; const f = Math.min(1, (s - cum[j]) / ((cum[j + 1] - cum[j]) || 1)), a = poly[j], b = poly[j + 1];
      X[i] = a.x + (b.x - a.x) * f; Y[i] = a.y + (b.y - a.y) * f; Z[i] = a.z + (b.z - a.z) * f; }
    const b = Object.assign({ id, n, st, len: L, X, Y, Z, next: [], prev: [], loop: !!o.loop }, o.meta || {});
    W3.BR[id] = b; W3.list.push(b); return b;
  }
  function link(a, b) { W3.BR[a].next.push(b); W3.BR[b].prev.push(a); }
  const _o = [0, 0, 0];
  function at(b, s, out = _o) {
    if (b.loop) s = ((s % b.len) + b.len) % b.len; else s = Math.max(0, Math.min(b.len, s));
    const f = s / b.st; let i = Math.floor(f); if (i >= b.n - 1) i = b.n - 2; const k = f - i;
    out[0] = b.X[i] + (b.X[i + 1] - b.X[i]) * k; out[1] = b.Y[i] + (b.Y[i + 1] - b.Y[i]) * k; out[2] = b.Z[i] + (b.Z[i + 1] - b.Z[i]) * k; return out;
  }
  function tan(b, s) { const a = at(b, s - .7, [0, 0, 0]), c = at(b, s + .7, [0, 0, 0]); let dx = c[0] - a[0], dz = c[2] - a[2]; const l = Math.hypot(dx, dz) || 1; return [dx / l, dz / l]; }
  W3.at = at; W3.tan = tan;

  function buildPaths() {
    const L = window.LEVEL; // data-driven level (game/v3/levels/*.js); the literal graph below is the fallback copy of Act I
    if (L && L.branches) {
      for (const d of L.branches) branch(d.id, d.pts, { r: d.r, raw: d.raw, loop: d.loop, meta: d.meta });
      for (const [a, c] of L.links || []) link(a, c);
      for (const f of L.forks || []) if (W3.BR[f.br]) W3.BR[f.br].alt = { id: f.alt, side: f.side || 1 };
    } else {
    branch("road", [[0, 0, 0], [30, 0, .3], [62, 0, 0], [96, 0, 0], [96, -26, 0], [60, -26, 0]], { meta: { name: "The Burning Road", music: "road", paved: 1 } });
    branch("lane", [[60, -26, 0], [14, -26, 0], [14, -104, 0]], { meta: { name: "Lane of the Smiths", music: "lane", paved: 1 } });
    branch("orchard", [[60, -26, 0], [50, -36, .2], [48, -50, .6], [48, -84, .3], [24, -98, 0], [14, -104, 0]], { meta: { name: "The Orchard Walk", music: "orchard" } });
    branch("chapel", [[14, -104, 0], [14, -160, 0], [-24, -160, 0], [-24, -178, 0]], { meta: { name: "Square of St Lucy", music: "chapel", paved: 1 } });
    branch("ridge", [[-24, -178, 0], [-24, -194, 2.2], [-26, -214, 6], [-26, -236, 7], [-24, -252, 3.5], [-24, -266, 0]], { r: 8, meta: { name: "The Gallows Ridge", music: "ridge" } });
    branch("hollow", [[-24, -178, 0], [-12, -188, -1], [-6, -200, -3.5], [-6, -240, -4], [-14, -256, -1.5], [-24, -266, 0]], { r: 7, meta: { name: "The Hollow of Tenebrae", music: "hollow" } });
    branch("gate", [[-24, -266, 0], [-24, -300, 0]], { meta: { name: "The Pyre Gate", music: "gate" } });
    const ring = []; for (let i = 0; i <= 240; i++) { const th = -i / 240 * Math.PI * 2; ring.push([-42 + 18 * Math.cos(th), -300 + 18 * Math.sin(th), 0]); }
    branch("ring", ring, { raw: 1, loop: 1, meta: { name: "The Pyre of Malacoda", music: "tension" } });
    branch("calvary", [[-24, -300, 0], [-24, -330, 1.5], [-20, -350, 4.2], [-10, -366, 6.5], [-6, -372, 6.8]], { r: 8, meta: { name: "Calvary at Dawn", music: "dawn" } });
    link("road", "lane"); link("road", "orchard"); W3.BR.road.alt = { id: "orchard", side: 1 };
    link("lane", "chapel"); link("orchard", "chapel");
    link("chapel", "ridge"); link("chapel", "hollow"); W3.BR.chapel.alt = { id: "hollow", side: 1 };
    link("ridge", "gate"); link("hollow", "gate");
    link("gate", "ring"); link("ring", "calvary"); link("ring", "ring"); W3.BR.ring.alt = { id: "ring", side: -1 };
    }
    buildJoins(L && L.joins);
    // downsampled samples (1 m) for spatial queries
    const S = []; for (const b of W3.list) { for (let s = 0; s <= b.len; s += 1) { const p = at(b, s, [0, 0, 0]), t = tan(b, s); S.push({ b, s, x: p[0], y: p[1], z: p[2], tx: t[0], tz: t[1], nx: -t[1], nz: t[0] }); } }
    W3.samples = S;
  }
  // REJOINS work as forks in reverse: where two ways end at the start of one branch, walking back along that branch past the
  // junction takes the way you came by default, or the camera-side way if you hold ↓ / the far way if you hold ↑ (game.js
  // pickPrev). b.join = { alt, main, side }: side = +1 when `alt` lies toward the camera (+lat). Computed from the geometry so
  // the input always matches what is on screen; LEVEL.joins [{br, alt, side}] may override.
  function buildJoins(over) {
    for (const b of W3.list) {
      if (b.loop) continue; const pv = [...new Set(b.prev.filter((p) => p !== b.id))]; if (pv.length < 2) continue;
      const t = tan(b, .8), nx = -t[1], nz = t[0], s0 = at(b, 0, [0, 0, 0]);
      const sd = pv.map((id) => { const p = W3.BR[id], q = at(p, Math.max(0, p.len - 7), [0, 0, 0]), dx = q[0] - s0[0], dz = q[2] - s0[2]; return { id, sd: dx * nx + dz * nz, al: -(dx * t[0] + dz * t[1]) }; });
      sd.sort((a, c) => Math.abs(c.sd) - Math.abs(a.sd)); // the way that comes in most from the side is the "side way"; the straightest is the main way
      const a = sd[0], m = sd[1]; b.join = { alt: a.id, main: m.id, side: a.sd - m.sd >= 0 ? 1 : -1 };
    }
    for (const j of over || []) if (W3.BR[j.br] && W3.BR[j.br].join) { const J = W3.BR[j.br].join; if (j.alt && j.alt !== J.alt) { J.main = J.alt; J.alt = j.alt; } if (j.side) J.side = j.side; }
  }
  // camera-corridor aware placement test
  W3.foot = []; // building footprints: nothing may be scattered inside a house
  function inFoot(x, z, pad = 0) { for (const f of W3.foot) { const dx = x - f.x, dz = z - f.z, lx = dx * f.c - dz * f.s, lz = dx * f.s + dz * f.c; if (Math.abs(lx) < f.hw + pad && Math.abs(lz) < f.hd + pad) return true; } return false; }
  W3.inFoot = inFoot;
  function free(x, z, rad = .5, h = 3, pathPad = 2.2) {
    if (inFoot(x, z, rad + .35)) return false;
    for (const p of W3.samples) {
      const dx = x - p.x, dz = z - p.z, d2 = dx * dx + dz * dz;
      if (d2 < (pathPad + rad) * (pathPad + rad)) return false;
      if (h > 1.15 && d2 < 900) { const al = dx * p.tx + dz * p.tz, sd = dx * p.nx + dz * p.nz; if (Math.abs(al) < .62 + rad && sd > 1 - rad && sd < 18 + rad) return false; }
    }
    return true;
  }
  function nearest(x, z) { let best = null, bd = 1e9; for (const p of W3.samples) { const d = (x - p.x) ** 2 + (z - p.z) ** 2; if (d < bd) { bd = d; best = p; } } return { p: best, d: Math.sqrt(bd) }; }
  W3.free = free; W3.nearest = nearest;

  // ---------- terrain ----------
  const TB = { x0: -110, x1: 130, z0: -420, z1: 50, res: 1.5 };
  const bumps = [[-44, -222, 24, 8], [-36, -250, 12, 4], [-8, -372, 22, 6], [-64, -150, 30, 6], [110, -60, 40, 9], [40, -200, 40, 7], [-80, -300, 40, 10]];
  function natural(x, z, dmin) {
    let h = fbm(x * .045, z * .045) * 2.2 - 1.1 + Math.max(0, dmin - 22) * .32 * (.6 + fbm(x * .02 + 9, z * .02) * .9);
    for (const b of bumps) { const d = Math.hypot(x - b[0], z - b[1]); h += b[3] * Math.exp(-((d / b[2]) ** 2)); }
    return h;
  }
  function buildTerrain(scene) {
    const nx = Math.round((TB.x1 - TB.x0) / TB.res) + 1, nz = Math.round((TB.z1 - TB.z0) / TB.res) + 1;
    const H = new Float32Array(nx * nz), D = new Float32Array(nx * nz);
    const byB = W3.list.map((b) => W3.samples.filter((p) => p.b === b));
    for (let iz = 0; iz < nz; iz++) for (let ix = 0; ix < nx; ix++) {
      const x = TB.x0 + ix * TB.res, z = TB.z0 + iz * TB.res;
      let sw = 0, sy = 0, dmin = 1e9;
      for (const arr of byB) { let bd = 1e18, by = 0; for (let k = 0; k < arr.length; k += 1) { const p = arr[k], d = (x - p.x) ** 2 + (z - p.z) ** 2; if (d < bd) { bd = d; by = p.y; } }
        const d = Math.sqrt(bd); dmin = Math.min(dmin, d); const w = 1 / (1 + (d / 4.6) ** 4); sw += w; sy += w * by; }
      const W0 = .012; H[iz * nx + ix] = (sy + W0 * natural(x, z, dmin)) / (sw + W0); D[iz * nx + ix] = dmin;
    }
    W3.TH = { H, D, nx, nz };
    const g = new T.PlaneGeometry(TB.x1 - TB.x0, TB.z1 - TB.z0, nx - 1, nz - 1); g.rotateX(-Math.PI / 2);
    const pos = g.attributes.position, col = new Float32Array(pos.count * 3), aW = new Float32Array(pos.count * 3), aT = new Float32Array(pos.count * 3);
    for (let i = 0; i < pos.count; i++) { const ix = i % nx, iz = Math.floor(i / nx); pos.setX(i, TB.x0 + ix * TB.res); pos.setZ(i, TB.z0 + iz * TB.res); pos.setY(i, H[i]); }
    g.computeVertexNormals(); const nrm = g.attributes.normal;
    for (let i = 0; i < pos.count; i++) {
      const x = pos.getX(i), z = pos.getZ(i), d = D[i], ny = nrm.getY(i), n1 = fbm(x * .12, z * .12), n2 = fbm(x * .5 + 3, z * .5);
      const n3 = fbm(x * .035 + 11, z * .035 - 4);                                                // macro patches: lush / dry / heather
      let r = .1 + .07 * n1, gg = .16 + .09 * n1, b = .06 + .03 * n2;                          // night grass
      const dry = sstep(.5, .72, n3), hea = sstep(.55, .25, n3) * sstep(.45, .7, n2);
      r += (.24 - r) * dry * .7; gg += (.2 - gg) * dry * .7; b += (.08 - b) * dry * .7; r += (.17 - r) * hea * .55; gg += (.1 - gg) * hea * .55; b += (.17 - b) * hea * .55;
      const dirt = 1 - sstep(1.8, 3.6, d + n2 * 1.2);                                               // path edges
      r += (.27 - r) * dirt; gg += (.21 - gg) * dirt; b += (.15 - b) * dirt;
      const rock = sstep(.86, .7, ny); r += (.26 - r) * rock; gg += (.25 - gg) * rock; b += (.27 - b) * rock;
      let sc = 0; for (const f of W3.scorch) { const q = Math.hypot(x - f[0], z - f[1]); if (q < f[2]) { const k = (1 - q / f[2]) * .8; sc = Math.max(sc, k); r += (.07 - r) * k; gg += (.06 - gg) * k; b += (.055 - b) * k; } }
      col[i * 3] = r; col[i * 3 + 1] = gg; col[i * 3 + 2] = b;
      aW[i * 3] = dirt; aW[i * 3 + 1] = rock; aW[i * 3 + 2] = sc; aT[i * 3] = dry; aT[i * 3 + 1] = hea; aT[i * 3 + 2] = n1;
    }
    g.setAttribute("color", new T.BufferAttribute(col, 3)); g.setAttribute("aW", new T.BufferAttribute(aW, 3)); g.setAttribute("aT", new T.BufferAttribute(aT, 3));
    let m;
    if (window.MATS) m = MATS.terrain(); // photo-textured splat (pbr.js)
    else { m = new T.MeshLambertMaterial({ vertexColors: true, map: grassTex() });
    // break texture tiling: blend the map with itself at a second, rotated world scale and add soft macro shading
    m.onBeforeCompile = (sh) => { sh.vertexShader = "varying vec3 vWp;\n" + sh.vertexShader.replace("#include <worldpos_vertex>", "#include <worldpos_vertex>\n vWp=(modelMatrix*vec4(transformed,1.)).xyz;");
      sh.fragmentShader = "varying vec3 vWp;\n" + sh.fragmentShader.replace("#include <map_fragment>", `vec4 tA=texture2D(map,vMapUv); vec2 q=mat2(.8,-.6,.6,.8)*vWp.xz*.29; vec4 tB=texture2D(map,q);
        float mk=.5+.5*sin(vWp.x*.09+sin(vWp.z*.07)*2.)*sin(vWp.z*.11+1.3); diffuseColor*=mix(tA,tB,mk);`); };
    m.customProgramCacheKey = () => "terrain2"; }

    const mesh = new T.Mesh(g, m); mesh.receiveShadow = true; scene.add(mesh); W3.terrain = mesh;
  }
  function groundH(x, z) {
    const t = W3.TH; if (!t) return 0; const fx = (x - TB.x0) / TB.res, fz = (z - TB.z0) / TB.res;
    const ix = Math.max(0, Math.min(t.nx - 2, Math.floor(fx))), iz = Math.max(0, Math.min(t.nz - 2, Math.floor(fz))), u = Math.min(1, Math.max(0, fx - ix)), v = Math.min(1, Math.max(0, fz - iz));
    const H = t.H, a = H[iz * t.nx + ix], b = H[iz * t.nx + ix + 1], c = H[(iz + 1) * t.nx + ix], d = H[(iz + 1) * t.nx + ix + 1];
    return a * (1 - u) * (1 - v) + b * u * (1 - v) + c * (1 - u) * v + d * u * v;
  }
  W3.groundH = groundH;
  function canvasTex(draw, rep) { const c = document.createElement("canvas"); c.width = c.height = 256; draw(c.getContext("2d")); const t = new T.CanvasTexture(c); t.wrapS = t.wrapT = T.RepeatWrapping; t.colorSpace = T.SRGBColorSpace; t.anisotropy = 8; if (rep) t.repeat.set(rep, rep); return t; }
  function grassTex() {
    const t = canvasTex((g) => { g.fillStyle = "#c8c8c8"; g.fillRect(0, 0, 256, 256);
      for (let i = 0; i < 2600; i++) { const x = Math.random() * 256, y = Math.random() * 256, l = 3 + Math.random() * 7, v = 150 + Math.random() * 105 | 0;
        g.strokeStyle = `rgb(${v},${v},${v})`; g.lineWidth = 1 + Math.random(); g.beginPath(); g.moveTo(x, y); g.lineTo(x + (Math.random() - .5) * 3, y - l); g.stroke(); }
      for (let i = 0; i < 160; i++) { g.fillStyle = `rgba(90,90,90,${Math.random() * .3})`; g.beginPath(); g.arc(Math.random() * 256, Math.random() * 256, 4 + Math.random() * 14, 0, 7); g.fill(); } });
    t.repeat.set(70, 140); return t;
  }
  function cobbleTex() {
    return canvasTex((g) => { g.fillStyle = "#6b6157"; g.fillRect(0, 0, 256, 256);
      for (let y = 0; y < 256; y += 22) for (let x = (y / 22 % 2) * 14; x < 270; x += 28) { const v = 120 + Math.random() * 70 | 0;
        g.fillStyle = `rgb(${v},${v - 8},${v - 16})`; g.beginPath(); g.ellipse(x, y + 11, 12 + Math.random() * 2, 9 + Math.random() * 2, Math.random() * .4, 0, 7); g.fill();
        g.strokeStyle = "rgba(30,25,20,.7)"; g.lineWidth = 2; g.stroke(); } });
  }
  function dirtTex() {
    return canvasTex((g) => { g.fillStyle = "#8a7a66"; g.fillRect(0, 0, 256, 256);
      for (let i = 0; i < 900; i++) { const v = 90 + Math.random() * 110 | 0; g.fillStyle = `rgba(${v},${v - 10},${v - 25},.5)`; g.beginPath(); g.arc(Math.random() * 256, Math.random() * 256, Math.random() * 5, 0, 7); g.fill(); }
      for (let i = 0; i < 12; i++) { g.strokeStyle = "rgba(50,40,30,.35)"; g.lineWidth = 3; g.beginPath(); const y = Math.random() * 256; g.moveTo(0, y); g.bezierCurveTo(80, y + 20, 160, y - 20, 256, y); g.stroke(); } });
  }
  function buildPathStrips(scene) {
    const mats = window.MATS ? { 1: MATS.mat("cobble", { color: 0xb0a89c, po: 1, edge: 1 }), 0: MATS.mat("dirt", { color: 0xd8ccbc, po: 1, edge: 1 }) } // photo cobbles / packed earth, ragged edges
      : { 1: new T.MeshLambertMaterial({ map: cobbleTex(), color: 0x9a8f86, polygonOffset: true, polygonOffsetFactor: -2, polygonOffsetUnits: -2 }),
      0: new T.MeshLambertMaterial({ map: dirtTex(), color: 0x8a7c6a, polygonOffset: true, polygonOffsetFactor: -2, polygonOffsetUnits: -2 }) };
    // one width rule per surface (cobbles in the village, packed earth outside); where strips meet at a fork they are
    // stacked in a fixed order (paved > main earth > side way) a few mm apart, so junctions never z-fight
    const alts = new Set(W3.list.filter((b) => b.alt && b.alt.id !== b.id).map((b) => b.alt.id));
    for (const b of W3.list) {
      const wdt = (b.paved ? 1.9 : 1.6) * (window.MATS ? 1.25 : 1), lift = b.paved ? .055 : alts.has(b.id) ? .035 : .045, P = [], N = [], UV = [], I = [], AE = []; let k = 0;
      for (let s = 0; s <= b.len + .001; s += .5) {
        const p = at(b, s, [0, 0, 0]), t = tan(b, s), nx = -t[1], nz = t[0];
        for (const sd of [-1, 1]) { const x = p[0] + nx * wdt * sd, z = p[2] + nz * wdt * sd; P.push(x, Math.max(p[1], groundH(x, z)) + lift, z); N.push(0, 1, 0); UV.push(sd * .5 + .5, s / 3); AE.push(sd * .5 + .5); }
        if (k) { const a = (k - 1) * 2; I.push(a, a + 1, a + 2, a + 1, a + 3, a + 2); } k++;
      }
      const g = new T.BufferGeometry(); g.setAttribute("position", new T.Float32BufferAttribute(P, 3)); g.setAttribute("normal", new T.Float32BufferAttribute(N, 3)); g.setAttribute("uv", new T.Float32BufferAttribute(UV, 2)); g.setAttribute("aEdge", new T.Float32BufferAttribute(AE, 1)); g.setIndex(I);
      const m = new T.Mesh(g, mats[b.paved ? 1 : 0]); m.receiveShadow = true; scene.add(m);
    }
  }

  // ---------- sky ----------
  // painted night sky: violet gradient, drifting clouds underlit by the burning valley, moon with halo, stars; dawn blends it all to morning
  function buildSky(scene) {
    const u = { dawn: { value: 0 }, t: W3.animU.t };
    const m = new T.ShaderMaterial({ uniforms: u, side: T.BackSide, depthWrite: false, fog: false,
      vertexShader: `varying vec3 vD; void main(){ vD=normalize(position); gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.); gl_Position.z=gl_Position.w*.9999; }`,
      fragmentShader: `uniform float dawn; uniform float t; varying vec3 vD;
        float h(vec3 p){ return fract(sin(dot(p,vec3(12.9898,78.233,37.719)))*43758.5453); }
        float h2(vec2 p){ return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
        float n(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.-2.*f); return mix(mix(h2(i),h2(i+vec2(1,0)),f.x),mix(h2(i+vec2(0,1)),h2(i+vec2(1,1)),f.x),f.y); }
        float fb(vec2 p){ float v=0.,a=.5; for(int i=0;i<5;i++){ v+=a*n(p); p=p*2.07+vec2(3.1,1.7); a*=.5; } return v; }
        void main(){ vec3 d=normalize(vD); float y=d.y; float az=atan(d.z,d.x); float nt=1.-dawn;
          vec3 top=mix(vec3(.018,.022,.07),vec3(.32,.42,.66),dawn), mid=mix(vec3(.085,.055,.15),vec3(.6,.55,.62),dawn), hor=mix(vec3(.3,.12,.12),vec3(.98,.66,.42),dawn);
          vec3 c=mix(hor,mid,smoothstep(-.03,.16,y)); c=mix(c,top,smoothstep(.14,.62,y));
          float fg=(.5+.5*sin(az*2.+.6))*(.6+.4*sin(az*5.3+1.))*smoothstep(.32,-.03,y); c+=vec3(.55,.16,.03)*fg*nt;
          vec3 md=normalize(vec3(-.55,.42,-.72)); float mm=max(0.,dot(d,md));
          vec2 cp=d.xz/(max(y,0.)+.16)*.9+vec2(t*.012,t*.005);
          float cn=fb(cp*.9), cn2=fb(cp*2.3+5.);
          float cl=smoothstep(.42,.72,cn+cn2*.15)*smoothstep(-.03,.12,y)*(1.-smoothstep(.6,.95,y)*.7);
          vec3 st=vec3(step(.9967,h(floor(d*430.)))*smoothstep(.06,.4,y)*nt)*(1.-cl);
          vec2 mp=vec2(dot(d,normalize(cross(md,vec3(0,1,0)))),dot(d,normalize(cross(cross(md,vec3(0,1,0)),md))))*900.;
          float disc=smoothstep(.99925,.9995,mm); vec3 moonC=vec3(.98,.95,.84)*(.82+.18*n(mp*.6))*(1.-.18*smoothstep(.55,.7,n(mp*.25+3.)));
          vec3 halo=vec3(.3,.32,.48)*pow(mm,90.)*.9+vec3(.16,.17,.28)*pow(mm,14.)*.5;
          c+=st+halo*nt;
          vec3 under=vec3(.5,.17,.05)*(.35+1.4*fg)*smoothstep(.4,0.,y);
          vec3 ccol=mix(vec3(.045,.04,.075),vec3(.75,.55,.45)*dawn+vec3(.045,.04,.075)*nt,dawn)+under*nt*(.5+.5*(1.-cn2));
          ccol+=vec3(.42,.45,.62)*pow(mm,6.)*smoothstep(.45,.7,cn)*(1.-smoothstep(.62,.9,cn))*.9*nt;
          c=mix(c+disc*moonC*nt,ccol,cl*.92); c+=disc*moonC*nt*(1.-cl)*.0;
          c*=.93+.14*n(vec2(az*38.,y*9.)+cn*3.);
          gl_FragColor=vec4(c,1.); }` });
    const sky = new T.Mesh(new T.SphereGeometry(800, 48, 24), m); sky.renderOrder = -10; scene.add(sky); W3.sky = sky; W3.skyU = u;
    for (const L of [[330, 48, 120, 0x141428], [520, 90, 200, 0x1d2140]]) {
      const [r, hmax, seg, col] = L, P = [], I = [];
      for (let i = 0; i <= seg; i++) { const a = i / seg * Math.PI * 2, x = -10 + Math.cos(a) * r, z = -180 + Math.sin(a) * r, h = hmax * (.35 + .65 * fbm(i * .17, r)) * (.6 + .4 * Math.abs(Math.sin(a * 3.1)));
        P.push(x, -20, z, x, h, z); if (i) { const k = (i - 1) * 2; I.push(k, k + 2, k + 1, k + 1, k + 2, k + 3); } }
      const g = new T.BufferGeometry(); g.setAttribute("position", new T.Float32BufferAttribute(P, 3)); g.setIndex(I);
      const mm = new T.Mesh(g, new T.MeshBasicMaterial({ color: col, fog: false, side: T.DoubleSide })); mm.renderOrder = -9; scene.add(mm); (W3.mtn = W3.mtn || []).push(mm);
    }
    buildSilhouettes(scene);
  }
  // distant layer between the hills and the mountains: Italian hill towns with tower-houses and a Romanesque cathedral + campanile,
  // a few lit windows, and far villages burning on the horizon. Two draws (silhouettes, glows) + one for smoke plumes.
  function buildSilhouettes(scene) {
    const P = [], C = [], GP = [], GC = [], GU = [], SP = [], SU = [];
    const cA = new T.Color(0x1d1830), cB = new T.Color(0x110e20), cF = new T.Color(0x5a2414), tmpC = new T.Color();
    const add = (geo, M, fire) => { const g = geo.index ? geo.toNonIndexed() : geo; g.applyMatrix4(M); const pa = g.attributes.position;
      for (let i = 0; i < pa.count; i++) { const y = pa.getY(i); P.push(pa.getX(i), y, pa.getZ(i)); tmpC.copy(cA).lerp(cB, Math.max(0, Math.min(1, y / 45))); if (fire) tmpC.lerp(cF, Math.max(0, 1 - (y + 5) / 30) * .7); C.push(tmpC.r, tmpC.g, tmpC.b); } };
    const quad = (arr, uv, x, y, z, w, h, ry) => { const c = Math.cos(ry), s = Math.sin(ry), hw = w / 2; const ax = x - c * hw, az = z + s * hw, bx = x + c * hw, bz = z - s * hw;
      arr.push(ax, y, az, bx, y, bz, bx, y + h, bz, ax, y, az, bx, y + h, bz, ax, y + h, az); uv.push(0, 0, 1, 0, 1, 1, 0, 0, 1, 1, 0, 1); };
    const win = (x, y, z, ry, s, col) => { quad(GP, GU, x, y, z, s * .8, s * 1.2, ry); for (let k = 0; k < 6; k++) GC.push(col[0], col[1], col[2]); };
    const box = (x, y, z, w, h, d, ry, fire) => { const g = new T.BoxGeometry(w, h, d); g.translate(0, h / 2, 0); add(g, new T.Matrix4().compose(new T.Vector3(x, y, z), new T.Quaternion().setFromAxisAngle(UP, ry), new T.Vector3(1, 1, 1)), fire); };
    const pyr = (x, y, z, w, h, ry, fire) => { const g = new T.ConeGeometry(w * .72, h, 4); g.rotateY(Math.PI / 4); g.translate(0, h / 2, 0); add(g, new T.Matrix4().compose(new T.Vector3(x, y, z), new T.Quaternion().setFromAxisAngle(UP, ry), new T.Vector3(1, 1, 1)), fire); };
    const cyp = (x, y, z, h) => { const g = new T.ConeGeometry(h * .13, h, 6); g.scale(1, 1, 1); const p2 = g.attributes.position; for (let i = 0; i < p2.count; i++) { const yy = p2.getY(i) / h + .5, k = Math.sin(Math.min(1, yy * 1.25) * Math.PI) * .9 + .1; p2.setX(i, p2.getX(i) * k * 1.4); p2.setZ(i, p2.getZ(i) * k * 1.4); } g.translate(0, h / 2, 0); add(g, new T.Matrix4().makeTranslation(x, y, z)); }; // flame-shaped Tuscan cypress
    const gable = (x, y, z, w, h, d, ry, fire) => { const sh = new T.Shape(); sh.moveTo(-w / 2, 0); sh.lineTo(w / 2, 0); sh.lineTo(0, h); sh.lineTo(-w / 2, 0); const g = new T.ExtrudeGeometry(sh, { depth: d, bevelEnabled: false }); g.translate(0, 0, -d / 2); add(g, new T.Matrix4().compose(new T.Vector3(x, y, z), new T.Quaternion().setFromAxisAngle(UP, ry), new T.Vector3(1, 1, 1)), fire); };
    function town(ang, r, size, o = {}) {
      const cx = -10 + Math.cos(ang) * r, cz = -180 + Math.sin(ang) * r, tx = -Math.sin(ang), tz = Math.cos(ang), ry = Math.atan2(-Math.cos(ang), -Math.sin(ang)), fire = !!o.fire;
      const L = 60 * size, H = 26 * size, hill = (u) => H * Math.pow(Math.max(0, 1 - u * u), .8) + (fbm(u * 3 + ang, 2) - .5) * 5 * size;
      { const seg = 30, hp = []; for (let i = 0; i <= seg; i++) { const u = i / seg * 2 - 1, x = cx + tx * u * L * 1.5, z = cz + tz * u * L * 1.5; hp.push([x, z, hill(u * 1.5) - 2]); }
        for (let i = 0; i < seg; i++) { const [x0, z0, h0] = hp[i], [x1, z1, h1] = hp[i + 1]; for (const [x, y, z] of [[x0, -30, z0], [x1, -30, z1], [x1, h1, z1], [x0, -30, z0], [x1, h1, z1], [x0, h0, z0]]) { P.push(x, y, z); tmpC.copy(cA).lerp(cB, Math.max(0, Math.min(1, y / 40)) * .7); C.push(tmpC.r, tmpC.g, tmpC.b); } } }
      // town wall along the crest
      for (let u = -.62; u <= .62; u += .08) { const x = cx + tx * u * L, z = cz + tz * u * L, y = hill(u) - 3; box(x, y, z, L * .085, 7 * size, 3, ry, fire); if (Math.abs(u) > .55 || rnd() < .15) box(x, y, z, 5 * size, 13 * size, 5 * size, ry, fire); }
      const nh = Math.round(22 * size);
      for (let i = 0; i < nh; i++) { const u = (rnd() * 2 - 1) * .55, back = (rnd() - .3) * 14 * size, x = cx + tx * u * L - Math.cos(ang) * back * 0 + Math.cos(ang) * back, z = cz + tz * u * L + Math.sin(ang) * back, y = hill(u) + 2;
        const hw = (4 + rnd() * 5) * size, hh = (5 + rnd() * 8) * size * (1 - Math.abs(u) * .5); box(x, y, z, hw, hh, 7 * size, ry, fire); gable(x, y + hh, z, hw, 2.6 * size, 7 * size, ry, fire);
        if (rnd() < .45) win(x + Math.cos(ry) * (rnd() - .5) * hw * .5 - Math.sin(ry) * 0, y + hh * (.35 + rnd() * .4), z - Math.sin(ry) * (rnd() - .5) * hw * .5, ry, 1.1 * size, fire && rnd() < .5 ? [1, .35, .05] : [.95, .55, .16]); }
      // [world] Tuscan cypress silhouettes lining the slopes below the walls
      for (let i = 0; i < Math.round(9 * size); i++) { const u = (rnd() < .5 ? -1 : 1) * (.62 + rnd() * .5), back = (rnd() - .5) * 10 * size, x = cx + tx * u * L + Math.cos(ang) * back, z = cz + tz * u * L + Math.sin(ang) * back; cyp(x, hill(u) - 1, z, (9 + rnd() * 6) * size); }
      // San Gimignano-style tower houses
      const nt = o.towers == null ? 3 : o.towers; for (let i = 0; i < nt; i++) { const u = (rnd() * 2 - 1) * .4, x = cx + tx * u * L, z = cz + tz * u * L, y = hill(u); const th = (24 + rnd() * 18) * size; box(x, y, z, 4.5 * size, th, 4.5 * size, ry, fire); if (rnd() < .5) pyr(x, y + th, z, 5 * size, 3 * size, ry, fire); else for (const k of [-1, 1]) box(x + Math.cos(ry) * k * 1.6 * size, y + th, z - Math.sin(ry) * k * 1.6 * size, 1.2 * size, 1.6 * size, 4.5 * size, ry, fire); if (rnd() < .6) win(x, y + th * .8, z, ry, 1.2 * size, [.95, .6, .2]); }
      if (o.cathedral) { const u = o.cathedral, x0 = cx + tx * u * L, z0 = cz + tz * u * L, y = hill(u) + 1, s = size;
        // nave along the ring (facade faces the valley), side aisles, apse, campanile, dome over crossing
        box(x0, y, z0, 34 * s, 17 * s, 13 * s, ry); gable(x0, y + 17 * s, z0, 13 * s, 6 * s, 34 * s, ry + Math.PI / 2);
        box(x0, y, z0, 30 * s, 9 * s, 21 * s, ry);
        { const g = new T.CylinderGeometry(6 * s, 6 * s, 14 * s, 12, 1, false, 0, Math.PI); g.translate(0, 7 * s, 0); add(g, new T.Matrix4().compose(new T.Vector3(x0 + tx * 17 * s, y, z0 + tz * 17 * s), new T.Quaternion().setFromAxisAngle(UP, ry + Math.PI / 2), new T.Vector3(1, 1, 1))); }
        { const g = new T.CylinderGeometry(4.5 * s, 7 * s, 7 * s, 8); g.translate(0, 3.5 * s, 0); add(g, new T.Matrix4().makeTranslation(x0 + tx * 8 * s, y + 21 * s, z0 + tz * 8 * s)); const d = new T.SphereGeometry(4.6 * s, 10, 6, 0, Math.PI * 2, 0, Math.PI / 2); add(d, new T.Matrix4().makeTranslation(x0 + tx * 8 * s, y + 28 * s, z0 + tz * 8 * s)); }
        const bx = x0 - tx * 22 * s, bz = z0 - tz * 22 * s; box(bx, y, bz, 7 * s, 48 * s, 7 * s, ry); box(bx, y + 48 * s, bz, 8 * s, 1.2 * s, 8 * s, ry); pyr(bx, y + 49 * s, bz, 7 * s, 11 * s, ry);
        { const g = new T.BoxGeometry(.5 * s, 4 * s, .5 * s); g.translate(0, 2 * s, 0); add(g, new T.Matrix4().makeTranslation(bx, y + 60 * s, bz)); const g2 = new T.BoxGeometry(2.6 * s, .5 * s, .5 * s); add(g2, new T.Matrix4().makeTranslation(bx, y + 62.8 * s, bz)); }
        for (const k of [-1, 0, 1]) win(bx + Math.cos(ry) * k * 1.8 * s, y + 41 * s, bz - Math.sin(ry) * k * 1.8 * s, ry, 1.3 * s, [1, .7, .3]);
        const fx = x0 - tx * 17.2 * s - Math.cos(ang) * 0, fz = z0 - tz * 17.2 * s; quad(GP, GU, x0 + Math.cos(ry) * 0, y + 12 * s, z0, 3.2 * s, 3.2 * s, ry); for (let k = 0; k < 6; k++) GC.push(1, .62, .22);
        for (let k = -3; k <= 3; k++) win(x0 + tx * k * 4 * s, y + 10 * s, z0 + tz * k * 4 * s, ry, 1.3 * s, [1, .66, .26]); }
      if (fire) { // the town burns: a glow on the hill and a leaning smoke plume
        const gx = cx + tx * (rnd() - .5) * L * .6, gz = cz + tz * (rnd() - .5) * L * .6, gy = hill(0) - 6; quad(GP, GU, gx, gy, gz, 70 * size, 34 * size, ry); for (let k = 0; k < 6; k++) GC.push(-1, -1, -1);
        for (let k = 0; k < 3; k++) { const hh = 90 * size, sx = gx + tx * 12 * k * size, sz = gz + tz * 12 * k * size; quad(SP, SU, sx, gy + 4, sz, 40 * size, hh, ry); } }
    }
    town(-Math.PI / 2 - .08, 262, 1.1, { cathedral: .42, towers: 4 });
    town(-Math.PI * .78, 255, .85, { fire: 1 });
    town(Math.PI, 262, 1, { towers: 5 });
    town(Math.PI * .8, 250, .8, { fire: 1, towers: 2 });
    town(-Math.PI * .22, 258, .9, { towers: 3, fire: 1 });
    town(Math.PI * .5 + .3, 265, 1, { cathedral: -.35 });
    town(Math.PI * .25, 250, .8, { towers: 2 });
    // [world] the goal on the horizon: the Rocca of Count Ruggero on its crag, beyond Calvary — keep, curtain wall, towers, a few lit slits
    { const ang = -Math.PI / 2 + .3, r = 292, cx = -10 + Math.cos(ang) * r, cz = -180 + Math.sin(ang) * r, ry = Math.atan2(-Math.cos(ang), -Math.sin(ang)), top = 74;
      const crag = new T.ConeGeometry(62, top + 26, 11, 5); crag.translate(0, (top + 26) / 2 - 26, 0); const cp = crag.attributes.position;
      for (let i = 0; i < cp.count; i++) { const y = cp.getY(i); if (y > top - 27) { cp.setY(i, Math.min(y, top - 2)); cp.setX(i, cp.getX(i) * 1.15 + 14); cp.setZ(i, cp.getZ(i) * 1.15); continue; } const k = 1 + (fbm(cp.getX(i) * .08, y * .09 + 3) - .5) * .7; cp.setX(i, cp.getX(i) * k); cp.setZ(i, cp.getZ(i) * k); }
      add(crag, new T.Matrix4().makeTranslation(cx, 0, cz));
      const R = (lx, lz) => [cx + Math.cos(ry) * lx + Math.sin(ry) * lz + 14 * 0, cz - Math.sin(ry) * lx + Math.cos(ry) * lz];
      for (let k = -5; k <= 5; k++) { const [x, z] = R(k * 4.2, 6); box(x, top - 3, z, 4.4, 9, 2.4, ry); if (k % 2 === 0) box(x, top + 6, z, 1.6, 1.4, 2.4, ry); } // curtain wall + merlons
      for (const k of [-1, 1]) { const [x, z] = R(k * 23, 4); box(x, top - 4, z, 6, 17, 6, ry); for (const j of [-1, 1]) { const [mx, mz] = R(k * 23 + j * 2, 4); box(mx, top + 13, mz, 1.5, 1.6, 6, ry); } }
      { const [x, z] = R(-6, -4); box(x, top - 2, z, 11, 38, 11, ry); for (const j of [-1, 0, 1]) { const [mx, mz] = R(-6 + j * 4, -4); box(mx, top + 36, mz, 1.8, 2, 11, ry); } win(x, top + 26, z - 0, ry, 1.6, [1, .5, .12]); win(x, top + 18, z, ry, 1.3, [.95, .45, .1]); }
      { const [x, z] = R(10, -2); box(x, top - 2, z, 7, 24, 7, ry); pyr(x, top + 22, z, 8, 7, ry); win(x, top + 14, z, ry, 1.2, [1, .55, .15]); }
      for (let i = 0; i < 7; i++) { const u = i / 6, [x, z] = R(-40 + u * 30, 30 - u * 18); cyp(x, -6 + u * 30, z, 10 + rnd() * 4); } // cypress-lined road climbing the crag
    }
    const g = new T.BufferGeometry(); g.setAttribute("position", new T.Float32BufferAttribute(P, 3)); g.setAttribute("color", new T.Float32BufferAttribute(C, 3));
    const silM = new T.MeshBasicMaterial({ vertexColors: true, fog: false, side: T.DoubleSide });
    if (window.MATS) { // painterly-real distant towns: photo stone / tile texture in world space, moonlit faces vs shadowed faces, haze toward the horizon
      g.computeVertexNormals(); const stT = MATS.tex("stone_c", true), rfT = MATS.tex("roof_c", true);
      silM.onBeforeCompile = (sh) => { sh.uniforms.tS = { value: stT }; sh.uniforms.tR = { value: rfT };
        sh.vertexShader = "varying vec3 vTP; varying vec3 vTN;\n" + sh.vertexShader.replace("#include <begin_vertex>", "#include <begin_vertex>\n vTP=(modelMatrix*vec4(transformed,1.)).xyz; vTN=normalize(mat3(modelMatrix)*normal);");
        sh.fragmentShader = "uniform sampler2D tS; uniform sampler2D tR; varying vec3 vTP; varying vec3 vTN;\n" + sh.fragmentShader.replace("#include <color_fragment>", `#include <color_fragment>
          { vec3 n=normalize(vTN); float lum=dot(diffuseColor.rgb,vec3(.33));
            if(lum<.22){ vec2 uv=abs(n.x)>abs(n.z)?vTP.zy:vTP.xy; vec3 st=abs(n.y)>.55?texture2D(tR,vTP.xz/9.).rgb:texture2D(tS,uv/7.).rgb;
              float lit=max(0.,dot(n,normalize(vec3(-.45,.55,.7))))*.9+.35; float haze=smoothstep(-10.,60.,vTP.y);
              vec3 c=diffuseColor.rgb*(.55+1.1*st/max(.2,dot(st,vec3(.33))*1.6))*lit; diffuseColor.rgb=mix(c,diffuseColor.rgb*1.15,haze*.55); } }`); };
      silM.customProgramCacheKey = () => "towns_pbr"; }
    const sil = new T.Mesh(g, silM); sil.renderOrder = -8; scene.add(sil); W3.mtn.push(sil);
    // glows: windows (solid warm) and burning-town halos (radial texture, flagged by negative colour)
    const gt = canvasTex((c) => { const gr = c.createRadialGradient(128, 160, 0, 128, 160, 128); gr.addColorStop(0, "rgba(255,150,60,1)"); gr.addColorStop(.35, "rgba(200,60,15,.55)"); gr.addColorStop(1, "rgba(0,0,0,0)"); c.fillStyle = gr; c.fillRect(0, 0, 256, 256); });
    const gg = new T.BufferGeometry(); gg.setAttribute("position", new T.Float32BufferAttribute(GP, 3)); gg.setAttribute("color", new T.Float32BufferAttribute(GC, 3)); gg.setAttribute("uv", new T.Float32BufferAttribute(GU, 2));
    const gm = new T.ShaderMaterial({ uniforms: { map: { value: gt }, t: W3.animU.t }, transparent: true, depthWrite: false, blending: T.AdditiveBlending, side: T.DoubleSide, fog: false,
      vertexShader: `attribute vec3 color; varying vec3 vC; varying vec2 vUv; varying float vS; void main(){ vC=color; vUv=uv; vS=position.x*.13+position.z*.07; gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.); }`,
      fragmentShader: `uniform sampler2D map; uniform float t; varying vec3 vC; varying vec2 vUv; varying float vS; void main(){ float fl=.85+.15*sin(t*3.+vS*9.)*sin(t*1.3+vS);
        if(vC.r<0.){ vec4 m=texture2D(map,vUv); gl_FragColor=vec4(m.rgb*m.a*.75*fl,1.); } else { vec2 q=abs(vUv-.5); float a=step(q.x,.38)*step(q.y,.42); gl_FragColor=vec4(vC*a*fl*.9,1.); } }` });
    const glow = new T.Mesh(gg, gm); glow.renderOrder = -7; scene.add(glow); W3.mtn.push(glow);
    const stx = canvasTex((c) => { c.clearRect(0, 0, 256, 256); for (let i = 0; i < 60; i++) { const y = 256 - i * 4.2, x = 128 + Math.sin(i * .13) * 30 + i * .9, r = 18 + i * 1.1; const gr = c.createRadialGradient(x, y, 0, x, y, r); gr.addColorStop(0, "rgba(14,11,18,.42)"); gr.addColorStop(1, "rgba(14,11,18,0)"); c.fillStyle = gr; c.fillRect(0, 0, 256, 256); } });
    const sg = new T.BufferGeometry(); sg.setAttribute("position", new T.Float32BufferAttribute(SP, 3)); sg.setAttribute("uv", new T.Float32BufferAttribute(SU, 2));
    const sm = new T.Mesh(sg, new T.MeshBasicMaterial({ map: stx, transparent: true, depthWrite: false, fog: false, side: T.DoubleSide, toneMapped: false })); sm.renderOrder = -7.5; scene.add(sm); W3.mtn.push(sm);
  }

  // ---------- static batching ----------
  // chunks of CH metres per material: bigger chunks = fewer draw calls (frustum culling still drops chunks off screen)
  const CH = window.QUAL && QUAL.P.chunk || 56, CHH = CH / 2; // bigger merged chunks on low preset = fewer draw calls
  const batches = new Map(); const darkCache = new Map(); W3.chunks = [];
  W3.drawK = 1; W3.propK = 1; // set by quality.js (governor)
  W3.cull = function (px, pz, cx, cz) { const k = W3.drawK || 1, pk = W3.propK || 1; for (const c of W3.chunks) { const d = Math.hypot(c.x - px, c.z - pz), dc = Math.hypot(c.x - cx, c.z - cz);
    c.mesh.visible = c.small ? d < 62 * pk || dc < 30 * pk : d < (c.sh ? 120 : c.far ? 160 : 78) * k || dc < 46; c.mesh.castShadow = c.sh && !c.small && d < 52 * Math.min(1, k); } };
  // LOD: vertex-cluster simplification of heavy kit pieces whose material is world-projected (bark, beams, iron, stone, tiles).
  // UV-mapped foliage cards are left alone. Cuts the twisted/dead trees, doors and props from 4-10k to ~1-3k triangles.
  function clusterPart(p, cell) {
    const g = p.g, pa = g.attributes.position, na = g.attributes.normal, ua = g.attributes.uv, ca = g.attributes.color, ix = g.index;
    const map = new Map(), P = [], N = [], U = [], C = [], I = [], remap = new Int32Array(pa.count).fill(-1);
    const id = (v) => { if (remap[v] >= 0) return remap[v];
      const nx = na ? na.getX(v) : 0, ny = na ? na.getY(v) : 1, nz = na ? na.getZ(v) : 0;
      const key = Math.round(pa.getX(v) / cell) + "," + Math.round(pa.getY(v) / cell) + "," + Math.round(pa.getZ(v) / cell) + "," + (nx > .3 ? 1 : nx < -.3 ? -1 : 0) + (ny > .3 ? 1 : ny < -.3 ? -1 : 0) + (nz > .3 ? 1 : nz < -.3 ? -1 : 0);
      let k = map.get(key);
      if (k == null) { k = P.length / 3; map.set(key, k); P.push(0, 0, 0); N.push(0, 0, 0); U.push(ua ? ua.getX(v) : 0, ua ? ua.getY(v) : 0); if (ca) C.push(ca.getX(v), ca.getY(v), ca.getZ(v)); P.cnt = P.cnt || []; P.cnt[k] = 0; }
      P[k * 3] += pa.getX(v); P[k * 3 + 1] += pa.getY(v); P[k * 3 + 2] += pa.getZ(v); N[k * 3] += nx; N[k * 3 + 1] += ny; N[k * 3 + 2] += nz; P.cnt[k]++;
      return (remap[v] = k); };
    for (let t = p.start; t < p.start + p.count; t += 3) { const a = id(ix ? ix.getX(t) : t), b = id(ix ? ix.getX(t + 1) : t + 1), c = id(ix ? ix.getX(t + 2) : t + 2); if (a !== b && b !== c && a !== c) I.push(a, b, c); }
    const nv = P.length / 3; for (let k = 0; k < nv; k++) { const n = P.cnt[k]; P[k * 3] /= n; P[k * 3 + 1] /= n; P[k * 3 + 2] /= n; const l = Math.hypot(N[k * 3], N[k * 3 + 1], N[k * 3 + 2]) || 1; N[k * 3] /= l; N[k * 3 + 1] /= l; N[k * 3 + 2] /= l; }
    const ng = new T.BufferGeometry(); ng.setAttribute("position", new T.Float32BufferAttribute(P, 3)); ng.setAttribute("normal", new T.Float32BufferAttribute(N, 3)); ng.setAttribute("uv", new T.Float32BufferAttribute(U, 2));
    if (ca) ng.setAttribute("color", new T.Float32BufferAttribute(C, 3)); ng.setIndex(I);
    return { g: ng, mat: p.mat, kn: p.kn, m: p.m, start: 0, count: I.length };
  }
  function lodTemplate(parts) {
    let tris = 0; const box = new T.Box3(), b = new T.Box3();
    for (const p of parts) { tris += p.count / 3; p.g.computeBoundingBox(); b.copy(p.g.boundingBox).applyMatrix4(p.m); box.union(b); }
    if (tris < 1800 || !window.MATS) return parts;
    const cell = box.getSize(new T.Vector3()).length() / (tris > 4000 ? 38 : 60);
    return parts.map((p) => (p.mat.userData.pbr || p.mat.metalness > .3) && p.count > 300 ? clusterPart(p, cell / (p.m.getMaxScaleOnAxis() || 1)) : p);
  }
  function prepTemplates(gltf) {
    for (const root of gltf.scene.children) {
      root.updateMatrixWorld(true); const inv = root.matrixWorld.clone().invert(), parts = [];
      root.traverse((o) => { if (!o.isMesh) return; const m = inv.clone().multiply(o.matrixWorld), g = o.geometry, mats = Array.isArray(o.material) ? o.material : [o.material];
        for (const mt of mats) { mt.metalness = 0; mt.roughness = Math.max(.75, mt.roughness ?? 1); if (mt.map) mt.map.anisotropy = 4; }
        const pm = (mt) => (window.MATS ? MATS.kit(mt) : mt); // realistic PBR replacement (pbr.js); kn keeps the kit name for tints
        if (g.groups && g.groups.length && Array.isArray(o.material)) for (const gr of g.groups) parts.push({ g, mat: pm(mats[gr.materialIndex]), kn: mats[gr.materialIndex].name, m, start: gr.start, count: gr.count });
        else parts.push({ g, mat: pm(mats[0]), kn: mats[0].name, m, start: 0, count: g.index ? g.index.count : g.attributes.position.count }); });
      W3.TPL[root.name] = lodTemplate(parts);
    }
  }
  function dark(mat, k) { const key = mat.uuid + k; let d = darkCache.get(key); if (!d) { d = window.MATS ? MATS.clone(mat) : mat.clone(); d.color = (mat.color ? mat.color.clone() : new T.Color(1, 1, 1)).multiplyScalar(k); darkCache.set(key, d); } return d; }
  // tinted copy of a kit material (plaster colour washes, weathered roof tiles); cached so houses sharing a tint batch together
  function tinted(mat, hex) { const key = mat.uuid + "t" + hex; let d = darkCache.get(key); if (!d) { d = window.MATS ? MATS.clone(mat) : mat.clone(); d.color = new T.Color(hex); darkCache.set(key, d); } return d; }
  // wind sway: vertices move by (height above the prop's base)^2, phase from world position, swells with gusts (W3.animU.g)
  function swayed(mat) { const key = mat.uuid + "sw"; let d = darkCache.get(key); if (d) return d; d = window.MATS ? MATS.clone(mat) : mat.clone();
    const prev = d.onBeforeCompile, prevKey = d.customProgramCacheKey ? d.customProgramCacheKey() : ""; // keep the PBR / foliage shader (pbr.js) underneath the wind sway
    d.onBeforeCompile = (sh, r) => { if (prev) prev.call(d, sh, r); sh.uniforms.uSwT = W3.animU.t; sh.uniforms.uG = W3.animU.g;
      sh.vertexShader = "attribute float aSw; uniform float uSwT; uniform float uG;\n" + sh.vertexShader.replace("#include <begin_vertex>", `#include <begin_vertex>
        { float ph=uSwT*1.5+position.x*.21+position.z*.17; float a=aSw*aSw*.0055*(.55+uG);
          transformed.x+=(sin(ph)+.45*sin(ph*2.7+1.3))*a; transformed.z+=(cos(ph*.83)*.6+.3*sin(ph*3.1))*a; }`); };
    d.customProgramCacheKey = () => "sway2" + prevKey; darkCache.set(key, d); return d; }
  const _q = new T.Quaternion(), _v = new T.Vector3(), _s = new T.Vector3();
  const SMALL = /Grass|Flowers|Mushrooms|Clover|Plant|PathRocks|Leaves$/; // small scatter: culled sooner, thinned by the quality governor
  // [world] real-world sizes (metres, min..max height) for the nature kit, whatever scale a dresser asks for: grass ankle-to-knee,
  // small flowers, shrubs .5-1.4 m, sensible boulders, trees of believable height. In front of the path (between it and the
  // camera) anything natural is also capped so it can never hide Elias's feet: the camera->feet line is ~.22 m high per metre.
  const SZ = [[/^Grass_Common_Short/, .2, .45], [/^Grass_Common_Tall/, .35, .7], [/^Grass_Wispy/, .3, .65], [/^Clover/, .12, .25], [/^Flower/, .2, .45], [/^Plant_1$/, .3, .6], [/^Plant_7/, .1, .3],
    [/^Bush_Common/, .5, 1.4], [/^Fern/, .35, .8], [/^Mushroom/, .06, .14], [/^Rock_Medium/, .3, 1.5], [/^CommonTree/, 4.5, 7.5], [/^Pine_/, 6, 12], [/^DeadTree/, 4, 10], [/^TwistedTree/, 6, 10]];
  function camCap(x, z) { let cap = 1e9; for (const p of W3.samples) { const dx = x - p.x, dz = z - p.z; if (dx * dx + dz * dz > 400) continue; const al = dx * p.tx + dz * p.tz, sd = dx * p.nx + dz * p.nz; if (Math.abs(al) < 1.4 && sd > .6 && sd < 16) cap = Math.min(cap, .22 * sd); } return cap; }
  function realSize(name, x, z, s) { const r = SZ.find((q) => q[0].test(name)), bb = r && W3.MAN && W3.MAN[name]; if (!bb) return s; const H = Math.max(.05, bb[4] - Math.max(0, bb[1]));
    const h = Math.min(Math.max(H * s, r[1]), r[2], camCap(x, z)); return h < .1 ? 0 : h / H; }
  function put(name, x, y, z, ry = 0, s = 1, o = {}) {
    const tp = W3.TPL[name]; if (!tp) { console.warn("no tpl", name); return; }
    if (!o.raw) { s = realSize(name, x, z, s); if (!s) return; }
    if (y == null) y = groundH(x, z);
    const M = new T.Matrix4().compose(_v.set(x, y, z), _q.setFromAxisAngle(UP, ry), _s.set(s * (o.sx || 1), s * (o.sy || 1), s * (o.sz || 1)));
    if (o.rx || o.rz) M.multiply(new T.Matrix4().makeRotationFromEuler(new T.Euler(o.rx || 0, 0, o.rz || 0)));
    const ck = Math.floor(x / CH) + "," + Math.floor(z / CH);
    for (const p of tp) { const kn = p.kn || p.mat.name, tn = o.tints && o.tints[kn]; let mat = p.mat, col = null;
      if (mat.vertexColors) { if (tn != null || o.dark || o.col) { col = new T.Color(tn != null ? tn : 0xffffff); if (o.col) col.multiply(o.col); if (o.dark) col.multiplyScalar(o.dark); } }
      else { if (tn != null) mat = tinted(mat, tn); if (o.dark) mat = dark(mat, o.dark); }
      if (o.sway) mat = swayed(mat);
      const key = mat.uuid + "|" + ck + (o.ns ? "n" : "") + (W3.tag ? "#" + W3.tag : "");
      let b = batches.get(key); if (!b) batches.set(key, b = { mat, list: [], shadow: !o.ns, ck, sway: !!o.sway, small: SMALL.test(kn), tag: W3.tag }); b.list.push([p, M.clone().multiply(p.m), o.sway || 0, col]); }
  }
  function putMesh(geo, mat, M, o = {}) { if (o.sway) mat = swayed(mat); const ck = Math.floor(M.elements[12] / CH) + "," + Math.floor(M.elements[14] / CH); const key = mat.uuid + "|" + ck + (o.ns ? "n" : "") + (o.far ? "f" : "") + (W3.tag ? "#" + W3.tag : ""); let b = batches.get(key); if (!b) batches.set(key, b = { mat, list: [], shadow: !o.ns, ck, far: o.far, sway: !!o.sway, tag: W3.tag }); b.list.push([{ g: geo, start: 0, count: geo.index ? geo.index.count : geo.attributes.position.count }, M, o.sway || 0]); }
  // cheap distant trees (about 60-90 triangles each) for the far forest
  let farG = null, farM = null;
  function farTree(x, z, s, dead) {
    if (!farG) {
      const mk = (tiers) => { const gs = []; const trunk = new T.CylinderGeometry(.12, .2, 2, 5); trunk.translate(0, 1, 0); gs.push(trunk);
        for (let i = 0; i < tiers; i++) { const c = new T.ConeGeometry(1.6 - i * .4, 2.2, 7); c.translate(0, 2 + i * 1.3, 0); gs.push(c); } return gs; };
      farG = { pine: mk(3), dead: (() => { const gs = []; const t = new T.CylinderGeometry(.08, .22, 4.5, 5); t.translate(0, 2.25, 0); gs.push(t); for (let i = 0; i < 4; i++) { const b = new T.CylinderGeometry(.03, .08, 1.8, 4); b.translate(0, .9, 0); b.rotateZ(.9 * (i % 2 ? 1 : -1)); b.rotateY(i * 1.7); b.translate(0, 2 + i * .55, 0); gs.push(b); } return gs; })() };
      farM = { pine: [new T.MeshLambertMaterial({ color: 0x3a2a20 }), new T.MeshLambertMaterial({ color: 0x1f3326 })], dead: [new T.MeshLambertMaterial({ color: 0x2e2622 })] };
    }
    const gs = dead ? farG.dead : farG.pine, ms = dead ? farM.dead : farM.pine;
    const M = new T.Matrix4().compose(new T.Vector3(x, groundH(x, z) - .1, z), new T.Quaternion().setFromAxisAngle(UP, rnd() * 6), new T.Vector3(s, s * (.9 + rnd() * .4), s));
    gs.forEach((g, i) => putMesh(g, ms[Math.min(i, ms.length - 1)], M, { ns: 1, far: 1 }));
  }
  W3.put = put; W3.putMesh = putMesh; W3.tag = null; W3.tagged = {};
  function flush(scene) {
    const nm = new T.Matrix3();
    for (const b of batches.values()) {
      let nv = 0, ni = 0; for (const [p] of b.list) { nv += p.g.attributes.position.count; ni += p.count; }
      const P = new Float32Array(nv * 3), N = new Float32Array(nv * 3), U = new Float32Array(nv * 2), I = nv > 65000 ? new Uint32Array(ni) : new Uint16Array(ni), SW = b.sway ? new Float32Array(nv) : null, CO = b.mat.vertexColors ? new Uint8Array(nv * 3) : null;
      let vo = 0, io = 0; const v = new T.Vector3();
      for (const [p, M, swk, col] of b.list) {
        const g = p.g, pa = g.attributes.position, na = g.attributes.normal, ua = g.attributes.uv, c = pa.count; nm.getNormalMatrix(M);
        for (let i = 0; i < c; i++) { v.set(pa.getX(i), pa.getY(i), pa.getZ(i)).applyMatrix4(M); P[(vo + i) * 3] = v.x; P[(vo + i) * 3 + 1] = v.y; P[(vo + i) * 3 + 2] = v.z;
          if (na) { v.set(na.getX(i), na.getY(i), na.getZ(i)).applyMatrix3(nm).normalize(); N[(vo + i) * 3] = v.x; N[(vo + i) * 3 + 1] = v.y; N[(vo + i) * 3 + 2] = v.z; } else N[(vo + i) * 3 + 1] = 1;
          if (SW) SW[vo + i] = Math.max(0, P[(vo + i) * 3 + 1] - M.elements[13]) * swk;
          if (ua) { U[(vo + i) * 2] = ua.getX(i); U[(vo + i) * 2 + 1] = ua.getY(i); }
          if (CO) { const ca = g.attributes.color; let r = col ? col.r : 1, gg = col ? col.g : 1, bb = col ? col.b : 1; if (ca) { r *= ca.getX(i); gg *= ca.getY(i); bb *= ca.getZ(i); }
            CO[(vo + i) * 3] = Math.min(255, r * 255 + .5); CO[(vo + i) * 3 + 1] = Math.min(255, gg * 255 + .5); CO[(vo + i) * 3 + 2] = Math.min(255, bb * 255 + .5); } }
        if (g.index) { const ix = g.index; for (let k = 0; k < p.count; k++) I[io + k] = ix.getX(p.start + k) + vo; }
        else for (let k = 0; k < p.count; k++) I[io + k] = p.start + k + vo;
        vo += c; io += p.count;
      }
      const geo = new T.BufferGeometry(); geo.setAttribute("position", new T.BufferAttribute(P, 3)); geo.setAttribute("normal", new T.BufferAttribute(N, 3)); geo.setAttribute("uv", new T.BufferAttribute(U, 2)); geo.setIndex(new T.BufferAttribute(I, 1)); if (SW) geo.setAttribute("aSw", new T.BufferAttribute(SW, 1)); if (CO) geo.setAttribute("color", new T.BufferAttribute(CO, 3, true));
      geo.computeBoundingSphere(); geo.computeBoundingBox();
      const mesh = new T.Mesh(geo, b.mat); mesh.castShadow = b.shadow; mesh.receiveShadow = true; mesh.matrixAutoUpdate = false; scene.add(mesh);
      if (b.tag) (W3.tagged[b.tag] = W3.tagged[b.tag] || []).push(mesh); // [world] tagged set pieces (e.g. the church exterior) can be hidden as a whole
      if (b.ck) { const [cx, cz] = b.ck.split(",").map(Number); W3.chunks.push({ mesh, x: cx * CH + CHH, z: cz * CH + CHH, sh: b.shadow, far: !!b.far, small: !!b.small }); }
    }
    batches.clear();
  }

  // ---------- architecture ----------
  const WALLH = 3.12;
  // window interiors: animated shader glow. Burning rooms show rising flame tongues behind charred beams and smoke
  // pooling under the lintel; candle-lit rooms a warm pool of light that flickers. World position seeds each window.
  W3.animU = { t: { value: 0 }, g: { value: .5 } };
  const WIN_VS = `varying vec2 vUv; varying vec3 vW;
    #include <fog_pars_vertex>
    void main(){ vUv=uv; vec4 wp=modelMatrix*vec4(position,1.); vW=wp.xyz; vec4 mvPosition=viewMatrix*wp; gl_Position=projectionMatrix*mvPosition;
      #include <fog_vertex>
    }`;
  const WIN_FS = (fire) => `uniform float t; varying vec2 vUv; varying vec3 vW;
    #include <fog_pars_fragment>
    float h(vec2 p){ return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
    float n(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.-2.*f); return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y); }
    float fb(vec2 p){ float v=0.,a=.5; for(int i=0;i<3;i++){ v+=a*n(p); p=p*2.03+vec2(1.7,9.2); a*=.5; } return v; }
    void main(){ vec2 uv=vUv; float s=h(floor(vW.xz*1.3+.5)); float y=uv.y, x=uv.x;
      ${fire ? `float tt=t*(1.+s*.4); float n1=fb(vec2(x*3.+s*20., y*2.2-tt*1.7)); float n2=fb(vec2(x*7.-s*9.+n1, y*5.-tt*3.3));
      float fl=.8+.2*sin(t*8.+s*30.)*sin(t*3.1+s*11.);
      float f=clamp((1.05-y)*(.55+n1*.9)+n2*.35-.35,0.,1.); f=smoothstep(.05,.75,f);
      vec3 c=mix(vec3(.05,.008,.0),vec3(.85,.18,.015),f); c=mix(c,vec3(1.,.55,.12),smoothstep(.6,.95,f*fl)); c=mix(c,vec3(1.,.85,.5),smoothstep(.9,1.,f*fl)*.5);
      float bm=1.-smoothstep(.02,.045,abs(y-.6-.06*sin(s*9.)+(x-.5)*.25*s)); bm=max(bm,(1.-smoothstep(.02,.04,abs(x-.32-.35*s)))*step(.58,y));
      c*=1.-.9*bm; c*=mix(1.,.25,smoothstep(.55,1.,y+n1*.25)); gl_FragColor=vec4(c*fl*1.15,1.);`
      : `float fl=.85+.08*sin(t*6.+s*40.)+.07*sin(t*13.+s*17.); float d=length((uv-vec2(.5+.15*(s-.5),.3))*vec2(1.,.8));
      vec3 c=mix(vec3(.75,.36,.09),vec3(.12,.04,.02),smoothstep(.05,.75,d)); float mul=1.-smoothstep(.015,.03,abs(x-.5))*0.; gl_FragColor=vec4(c*fl*mul,1.);`}
      #include <fog_fragment>
    }`;
  const winMat = (fire) => new T.ShaderMaterial({ uniforms: T.UniformsUtils.merge([T.UniformsLib.fog, {}]), vertexShader: WIN_VS, fragmentShader: WIN_FS(fire), fog: true });
  const glowMat = { fire: winMat(1), candle: winMat(0) }; for (const k in glowMat) glowMat[k].uniforms.t = W3.animU.t;
  const plane = new T.PlaneGeometry(1.5, 1.6);
  W3.windows = []; W3.burnHouses = [];
  // furnished ground floor + ceiling, so a look through a window or door shows a lived-in room, not grass
  const woodFloorMat = window.MATS ? MATS.mat("wood", { color: 0x8a6a52 }) : new T.MeshLambertMaterial({ color: 0x4a3222 }), ceilMat = window.MATS ? MATS.mat("wood", { color: 0x5a4434, side: T.DoubleSide }) : new T.MeshLambertMaterial({ color: 0x2a1c14, side: T.DoubleSide }),
    charMat = window.MATS ? (MATS.charMat ? MATS.charMat() : MATS.mat("wood", { color: 0x231a15 })) : new T.MeshLambertMaterial({ color: 0x17110e });
  const boxG = new T.BoxGeometry(1, 1, 1);
  // [AUDIO] burnt-house dressing (all merged per material by putMesh): soot plumes above burning windows/doors,
  // fallen charred roof timbers, heaps of broken coppi and ash-black rubble; W3.smoulder feeds smoke wisps (fx.js)
  W3.smoulder = [];
  const sootMat = (() => { const c = document.createElement("canvas"); c.width = 64; c.height = 128; const g = c.getContext("2d");
    for (let i = 0; i < 90; i++) { const t = Math.random(), y = 128 - Math.pow(t, .8) * 120, w = 10 + t * 26, x = 32 + (Math.random() - .5) * w * 1.1, r = 7 + t * 16;
      const gr = g.createRadialGradient(x, y, 0, x, y, r); const a = .2 * (1 - t * .85); gr.addColorStop(0, `rgba(0,0,0,${a})`); gr.addColorStop(1, "rgba(0,0,0,0)"); g.fillStyle = gr; g.fillRect(0, 0, 64, 128); }
    const fade = g.createLinearGradient(0, 0, 0, 128); fade.addColorStop(0, "rgba(0,0,0,1)"); fade.addColorStop(.97, "rgba(0,0,0,0)"); fade.addColorStop(1, "rgba(0,0,0,1)");
    g.globalCompositeOperation = "destination-out"; g.fillStyle = fade; g.fillRect(0, 0, 64, 128);
    const t = new T.CanvasTexture(c); return new T.MeshBasicMaterial({ color: 0x0c0907, alphaMap: t, transparent: true, depthWrite: false, polygonOffset: true, polygonOffsetFactor: -4, polygonOffsetUnits: -4, fog: true }); })();
  const sootG = new T.PlaneGeometry(1.9, 2.7); sootG.translate(0, 1.35, 0);
  const tileG = (() => { const g = new T.CylinderGeometry(.09, .075, .44, 6, 1, true, 0, Math.PI); g.rotateZ(Math.PI / 2); return g; })();
  const heapG = (() => { const g = new T.IcosahedronGeometry(1, 1); const p = g.attributes.position; for (let i = 0; i < p.count; i++) { const y = p.getY(i); p.setY(i, y < 0 ? -.05 : y * (.75 + .5 * Math.abs(Math.sin(i * 12.9898) * 43758.5453 % 1))); } g.computeVertexNormals(); return g; })();
  const tileMat = window.MATS ? MATS.mat("roof", { color: 0xb8826a }) : new T.MeshLambertMaterial({ color: 0x8a4a30 }), heapMat = window.MATS ? MATS.mat("rock", { color: 0x4a403a }) : new T.MeshLambertMaterial({ color: 0x2a2420 });
  function soot(x, y, z, ry, sx = 1, sy = 1) { putMesh(sootG, sootMat, new T.Matrix4().compose(new T.Vector3(x, y, z), new T.Quaternion().setFromAxisAngle(UP, ry), new T.Vector3(sx, sy, 1)), { ns: 1 }); }
  const _rq = new T.Quaternion(), _re = new T.Euler();
  function ruin(x, z, ry, W, D, y0, top, L2W) { // collapsed timbers + tile heap along the street side of a burnt house
    const beam = (lx, lz, len, pitch, yaw, y) => { const [wx, wz] = L2W(lx, lz); _re.set(pitch, ry + yaw, 0, "YXZ"); _rq.setFromEuler(_re);
      putMesh(boxG, charMat, new T.Matrix4().compose(new T.Vector3(wx, y, wz), _rq, new T.Vector3(.24 + rnd() * .08, .24 + rnd() * .06, len))); W3.smoulder.push([wx, y + .2, wz]); };
    const fz = D / 2 + 1.1;
    for (let i = 0; i < 3; i++) { const lx = (rnd() - .5) * (W - 1), len = 2.6 + rnd() * 1.6, p = -.35 - rnd() * .5; beam(lx, fz - .2 + rnd() * .6, len, p, (rnd() - .5) * .9, y0 + Math.sin(-p) * len * .5 + .05); }
    beam((rnd() - .5) * W * .5, fz + .9, 3 + rnd(), 0, Math.PI / 2 + (rnd() - .5) * .5, y0 + .14); // one lying flat across the street edge
    for (let i = 0; i < 2; i++) { const lx = (rnd() - .5) * (W - 1.5), lz = (rnd() - .5) * (D - 1.5); beam(lx, lz, 3 + rnd(), -.5 - rnd() * .4, (rnd() - .5) * 2, y0 + 1.1); } // fallen through the floor
    for (let h = 0; h < 2; h++) { const hx = (h ? 1 : -1) * W * (.18 + rnd() * .15), hz = fz + .2 + rnd() * .5, [wx, wz] = L2W(hx, hz), r = .9 + rnd() * .5;
      putMesh(heapG, heapMat, new T.Matrix4().compose(new T.Vector3(wx, y0, wz), new T.Quaternion().setFromAxisAngle(UP, rnd() * 6), new T.Vector3(r * 1.3, .42 + rnd() * .2, r)));
      for (let k = 0; k < 16; k++) { const a = rnd() * 6.283, d = Math.sqrt(rnd()) * r * 1.5, [tx, tz] = L2W(hx + Math.cos(a) * d * 1.2, hz + Math.sin(a) * d), hk = Math.max(0, 1 - d / (r * 1.4));
        _re.set((rnd() - .5) * .9, rnd() * 6.283, (rnd() < .5 ? Math.PI : 0) + (rnd() - .5) * .6, "YXZ"); _rq.setFromEuler(_re);
        putMesh(tileG, tileMat, new T.Matrix4().compose(new T.Vector3(tx, y0 + .04 + hk * .45, tz), _rq, new T.Vector3(1, 1, rnd() < .4 ? .6 : 1))); } }
  }
  
  function interior(x, z, ry, W, D, y0, floors, L2W, o) {
    const q = new T.Quaternion().setFromAxisAngle(UP, ry);
    const slab = (lx, ly, lz, sx, sy, sz, mat) => { const [wx, wz] = L2W(lx, lz); putMesh(boxG, mat, new T.Matrix4().compose(new T.Vector3(wx, y0 + ly, wz), q, new T.Vector3(sx, sy, sz)), { ns: 1 }); };
    const burn = !!o.burn;
    slab(0, .04, 0, W - .4, .08, D - .4, burn ? charMat : woodFloorMat);                       // floor boards cover the terrain
    for (let f = 1; f <= floors; f++) slab(0, f * WALLH - .12, 0, W - .3, .14, D - .3, burn ? charMat : ceilMat); // joists / ceiling
    // beams under the ceiling
    for (let k = -1; k <= 1; k++) slab(k * W * .3, WALLH - .3, 0, .18, .22, D - .4, burn ? charMat : ceilMat);
    const has = (n) => W3.TPL[n];
    const fp = (n, lx, lz, r = 0, sc = 1) => { if (!has(n)) return; const [wx, wz] = L2W(lx, lz); put(n, wx, y0 + .08, wz, ry + r, sc, burn ? { dark: .3 } : {}); };
    // a hearth/table room: table + benches in the middle, shelf/barrels by the back wall, bed in a corner
    fp("Table_Large", 0, -.2, Math.PI / 2 * (W > D ? 0 : 1)); fp("Bench", 0, .9); fp("Bench", 0, -1.3);
    fp(has("Shelf_Simple") ? "Shelf_Simple" : "Shelf_Arch", -W / 2 + .7, -D / 2 + .5, 0);
    fp("Barrel", W / 2 - .7, -D / 2 + .7); fp("Stool", W / 2 - 1.4, .6);
    fp(has("Bed_Twin1") ? "Bed_Twin1" : "Bed_Twin2", -W / 2 + 1.1, D / 2 - 1.2, Math.PI / 2);
    fp("Cauldron", W / 2 - .9, D / 2 - .9);
    if (!burn && has("CandleStick_Triple")) { const [wx, wz] = L2W(0, -.2); put("CandleStick_Triple", wx, y0 + .9, wz, ry, 1); }
  }
  function house(x, z, fx, fz, nx, nz, floors, o = {}) {
    const ry = Math.atan2(fx, fz), c = Math.cos(ry), s = Math.sin(ry), W = nx * 2, D = nz * 2;
    const rad = Math.hypot(W, D) / 2;
    if (!o.force && !free(x, z, rad * .8, 8, 2.4)) { console.warn("house blocked", o.tag || "", x, z); return false; }
    const y0 = Math.min(...[[-1, -1], [1, -1], [-1, 1], [1, 1], [0, 0]].map(([a, b]) => groundH(x + a * W / 2 * c + b * D / 2 * s, z - a * W / 2 * s + b * D / 2 * c)));
    const L2W = (lx, lz) => [x + lx * c + lz * s, z - lx * s + lz * c];
    W3.foot.push({ x, z, c, s, hw: W / 2 + .3, hd: D / 2 + .3 });
    // Italian hill-town colour washes: ochre, rose, sienna, cream plaster; tiles from fresh terracotta to old moss-brown
    const PL = [0xe8b874, 0xdc9c8a, 0xc98a5a, 0xf2e2c2, 0xd8c8a8, 0xe0a868], RF = [0xffffff, 0xd8a890, 0xb89a88, 0xe8c0a0, 0x9a8a7a];
    const op = { dark: o.burn ? .55 : (o.dim || 0), tints: { MI_Plaster: o.plaster || PL[Math.floor(rnd() * PL.length)], MI_RoundTiles: o.tiles || RF[Math.floor(rnd() * RF.length)] } };
    interior(x, z, ry, W, D, y0, floors, L2W, o);
    const brick = o.style === "brick";
    const sides = [[0, D / 2, 0, nx], [W / 2, 0, Math.PI / 2, nz], [0, -D / 2, Math.PI, nx], [-W / 2, 0, -Math.PI / 2, nz]];
    for (let f = 0; f < floors; f++) {
      const yy = y0 + f * WALLH;
      sides.forEach(([sx, sz, sr, n], si) => {
        for (let i = 0; i < n; i++) {
          const off = -n + 1 + i * 2;
          const lx = sx + (si % 2 === 0 ? off * (si === 0 ? 1 : -1) : 0), lz = sz + (si % 2 === 1 ? off * (si === 1 ? -1 : 1) : 0);
          let piece;
          const mid = i === Math.floor(n / 2);
          if (f === 0) piece = brick || o.stoneBase !== false ? (si === 0 && mid && !o.noDoor ? "Wall_UnevenBrick_Door_Round" : ((i + si + f) % 2 ? "Wall_UnevenBrick_Window_Thin_Round" : "Wall_UnevenBrick_Straight")) : "Wall_Plaster_Straight";
          else piece = brick ? ((i + si) % 2 ? "Wall_UnevenBrick_Window_Wide_Round" : "Wall_UnevenBrick_Straight") : ((i + si + f) % 3 === 0 ? "Wall_Plaster_WoodGrid" : (i + si) % 2 ? "Wall_Plaster_Window_Wide_Round" : "Wall_Plaster_Window_Thin_Round");
          const [wx, wz] = L2W(lx, lz);
          put(piece, wx, yy, wz, ry + sr, 1, op);
          if (/Window/.test(piece)) {
            const inw = .5, [gx, gz] = L2W(lx - Math.sin(sr) * inw, lz - Math.cos(sr) * inw);
            const M = new T.Matrix4().compose(new T.Vector3(gx, yy + 1.85, gz), new T.Quaternion().setFromAxisAngle(UP, ry + sr), new T.Vector3(1, 1, 1));
            const lit = o.burn ? "fire" : (o.lit === false ? null : (rnd() < .55 ? "candle" : null));
            if (lit) putMesh(plane, glowMat[lit], M, { ns: 1 });
            const [ox, oz] = L2W(lx + Math.sin(sr) * .45, lz + Math.cos(sr) * .45);
            W3.windows.push({ x: gx, y: yy + 1.8, z: gz, ox, oz, oy: yy + 1.15, burn: !!o.burn, f });
            if (o.burn) { const [sx2, sz2] = L2W(lx + Math.sin(sr) * .2, lz + Math.cos(sr) * .2); soot(sx2, yy + 2.15, sz2, ry + sr, /Wide/.test(piece) ? 1.15 : .85, .9 + rnd() * .35); } // [AUDIO] soot plume above the window
            if (!o.burn && f > 0 && /Wide/.test(piece) && rnd() < .45) put("WindowShutters_Wide_Round_Open", wx, yy, wz, ry + sr, 1, op);
          }
          if (/Door/.test(piece)) { if (o.burn) { const [sx3, sz3] = L2W(lx + Math.sin(sr) * .2, lz + Math.cos(sr) * .2); soot(sx3, yy + 2.3, sz3, ry + sr, 1.2, 1.1); } put(rnd() < .5 || window.MATS ? "Door_1_Round" : "Door_2_Round", wx, yy, wz, ry + sr, 1, op); if (!o.burn) { const [lx2, lz2] = L2W(lx + 1.05, lz + .25); put("Lantern_Wall", lx2, yy + 1.6, lz2, ry + sr, 1, op); W3.fires.push({ x: lx2, y: yy + 2.2, z: lz2, s: .12, kind: "lamp" }); } }
        }
      });
      // dressed-stone quoins at the corners (12 triangles each instead of the kit's 3,100-triangle toon brick corner)
      for (const [a, b] of [[-1, -1], [1, -1], [-1, 1], [1, 1]]) { const [cx, cz] = L2W(a * W / 2, b * D / 2);
        if (window.MATS) putMesh(boxG, MATS.mat("stone", { vc: true }), new T.Matrix4().compose(new T.Vector3(cx, yy + WALLH / 2, cz), new T.Quaternion().setFromAxisAngle(UP, ry), new T.Vector3(.5, WALLH + .02, .5)));
        else put(f === 0 || brick ? "Corner_Exterior_Brick" : "Corner_Exterior_Wood", cx, yy, cz, ry + Math.atan2(a, b) - Math.PI / 4, 1, op); }
    }
    const top = y0 + floors * WALLH;
    const rn = o.roof || (W * D > 70 ? "Roof_RoundTiles_8x8" : W * D > 40 ? "Roof_RoundTiles_6x8" : W * D > 30 ? "Roof_RoundTiles_6x6" : "Roof_RoundTiles_4x4");
    const bb = W3.MAN[rn]; if (bb) {
      const bw = bb[3] - bb[0], bd = bb[5] - bb[2], cx0 = (bb[0] + bb[3]) / 2, cz0 = (bb[2] + bb[5]) / 2;
      const swap = (W > D) !== (bw > bd) && Math.abs(W - D) > .1;
      const sx = (swap ? D : W) + 1.3, sz = (swap ? W : D) + 1.3; const kx = sx / bw, kz = sz / bd, ky = Math.min(1.25, (kx + kz) / 2);
      const rry = ry + (swap ? Math.PI / 2 : 0), cr = Math.cos(rry), sr2 = Math.sin(rry);
      const ox = -cx0 * kx, oz = -cz0 * kz;
      put(rn, x + ox * cr + oz * sr2, top + (bb[1] < 0 ? -bb[1] * ky * .55 : 0), z - ox * sr2 + oz * cr, rry, 1, Object.assign({ sx: kx, sy: ky, sz: kz }, op));
      W3.lastRoof = { top: top + (bb[4] - Math.max(0, bb[1])) * ky * .7 };
    }
    if (o.chimney !== false) { const [cx, cz] = L2W(W / 2 - 1.2, -D / 4); put("Prop_Chimney", cx, top - .5, cz, ry, 1, op); if (!o.burn) W3.fires.push({ x: cx, y: top + 2.8, z: cz, s: 0, kind: "chimney" }); }
    if (o.burn) {
      W3.scorch.push([x, z, rad + 4]);
      const rt = W3.lastRoof ? W3.lastRoof.top : top + 2;
      { const ax = W >= D, L = (ax ? W : D) / 2; const pts = []; for (let k = -2; k <= 2; k++) { const [px, pz] = ax ? L2W(k / 2 * L * .85, 0) : L2W(0, k / 2 * L * .85); pts.push([px, pz]); }
        W3.burnHouses.push({ x, z, y0, top, rt, ridge: pts, W, D, fx: s, fz: c, wins: W3.windows.filter((q) => q.burn && Math.hypot(q.x - x, q.z - z) < rad + 1) }); }
      for (let i = 0; i < 3; i++) { const [px, pz] = L2W((i - 1) * W * .3, (rnd() - .5) * D * .3); W3.fires.push({ x: px, y: rt - .6 - rnd() * .8, z: pz, s: 1.1 + rnd() * .7, smoke: 1, kind: "big", light: i === 1 }); }
      const [dx, dz] = L2W(0, D / 2 + .6); W3.fires.push({ x: dx, y: y0 + .2, z: dz, s: .8, kind: "fire", smoke: .5 });
      for (let i = 0; i < 4; i++) { const [px, pz] = L2W((rnd() - .5) * W, D / 2 + 1 + rnd() * 1.5); put(["Prop_Brick1", "Prop_Brick2", "Prop_Brick3", "Vase_Rubble_Medium"][i], px, null, pz, rnd() * 6, 1, op); }
      { const [px, pz] = L2W(-W / 2 + .5, D / 2 + 1.2); put("Roof_Support2", px, null, pz, rnd() * 6, 1, { dark: .4, rz: 1.2 }); }
      ruin(x, z, ry, W, D, y0, top, L2W); // [AUDIO] fallen charred timbers + broken-tile heaps
    }
    if (o.deco !== false) {
      const [bx, bz] = L2W(W / 2 - .8, D / 2 + .7); if (rnd() < .7) put(rnd() < .5 ? "Barrel" : "Crate_Wooden", bx, null, bz, rnd() * 6, 1, op);
      const [vx, vz] = L2W(-W / 2 + .2, D / 2 + .1); if (!o.burn && rnd() < .5) put("Prop_Vine5", vx, y0 + 2.6, vz, ry, 1);
      if (!o.burn && floors > 1 && rnd() < .5) { const [b2x, b2z] = L2W(0, D / 2 + .25); put("Banner_1", b2x + c * 1.2, y0 + WALLH * floors - .3, b2z - s * 1.2, ry, .8); }
      if (floors > 1 && rnd() < .5) { const [b3x, b3z] = L2W(-W / 2 + 2, D / 2); put("Balcony_Simple_Straight", b3x, y0 + WALLH, b3z, ry, 1, op); }
    }
    return true;
  }
  W3.house = house;

  function cross(x, z, h = 3.2, y, sc = 1, mat) {
    mat = mat || W3.woodMat; y = y == null ? groundH(x, z) : y;
    const g1 = new T.BoxGeometry(.22 * sc, h * sc, .22 * sc), g2 = new T.BoxGeometry(1.5 * sc, .2 * sc, .2 * sc);
    putMesh(g1, mat, new T.Matrix4().makeTranslation(x, y + h * sc / 2, z));
    putMesh(g2, mat, new T.Matrix4().makeTranslation(x, y + h * sc * .72, z));
  }
  W3.cross = cross;


  // in-world signposts at every fork: the way on is read from the world, never from a prompt
  // [world r5] pointed arms (one shared shape) that really point down their way (the old boxes were turned 180 deg and
  // centred, so they read as plain planks), and a second post just past every JOIN pointing back up both ways, so a
  // player walking the level backwards reads the split too. Unlettered: peasants of 1300 read a painted mark, not a word.
  let ARMG = null;
  function armGeo() { if (ARMG) return ARMG; const sh = new T.Shape(); sh.moveTo(0, -.15); sh.lineTo(1.02, -.15); sh.lineTo(1.24, 0); sh.lineTo(1.02, .15); sh.lineTo(0, .15); sh.closePath();
    ARMG = new T.ExtrudeGeometry(sh, { depth: .06, bevelEnabled: false }); ARMG.translate(0, 0, -.03); return ARMG; }
  function signAt(x, z, targets, lamp) { const y = groundH(x, z);
    putMesh(new T.BoxGeometry(.16, 2.6, .16), W3.woodMat, new T.Matrix4().makeTranslation(x, y + 1.3, z));
    putMesh(G.cone, W3.woodMat, MX(x, y + 2.68, z, 0, .16, .16, .16));
    targets.forEach((p2, k) => { const ang = Math.atan2(p2[0] - x, p2[2] - z);
      const M = new T.Matrix4().compose(new T.Vector3(x, y + 2.1 - k * .42, z), new T.Quaternion().setFromAxisAngle(UP, ang - Math.PI / 2), new T.Vector3(1, 1, 1)).multiply(new T.Matrix4().makeTranslation(.06, 0, 0));
      putMesh(armGeo(), k ? W3.signMat2 || W3.signMat : W3.signMat, M); });
    if (lamp) W3.fires.push({ x, y: y + 2.95, z, s: .1, kind: "lamp" });
    W3.foot.push({ x, z, c: 1, s: 0, hw: .3, hd: .3 }); }
  function signJoin(id) { // just past a join, on the far side: arms point back up each incoming way
    const b = W3.BR[id]; if (!b || !b.join || !b.prev || b.prev.length < 2) return; const s = Math.min(16, b.len * .3), q = at(b, s, [0, 0, 0]), t = tan(b, s), nx = -t[1], nz = t[0]; // s 16: clear of the wayside cross that greets each join
    const x = q[0] - nx * 2.6, z = q[2] - nz * 2.6; if (!free(x, z, .2, 1, 2.0)) return;
    signAt(x, z, b.prev.filter((p) => p !== id).map((p) => { const pb = W3.BR[p]; return at(pb, Math.max(0, pb.len - Math.min(14, pb.len * .5)), [0, 0, 0]); }), !b.loop); W3.joinSign = (W3.joinSign || 0) + 1; }
  function signpost(id) {
    const b = W3.BR[id]; if (!b.alt) return; const s = b.len - 9, q = at(b, s, [0, 0, 0]), t = tan(b, s), nx = -t[1], nz = t[0];
    const x = q[0] - nx * 2.6, z = q[2] - nz * 2.6, y = groundH(x, z);
    const other = b.next.find((n) => n !== b.alt.id);
    signAt(x, z, [b.alt.id, other].map((nid) => { const nb = W3.BR[nid]; return at(nb, Math.min(14, nb.len * .5), [0, 0, 0]); }), !b.loop);
    if (b.loop) return;
    // a lantern on a post marks the mouth of the side way (on its far edge, never between path and camera), so the split reads from a distance
    const ab = W3.BR[b.alt.id], aq = at(ab, 7, [0, 0, 0]), at2 = tan(ab, 7), e0 = at(b, b.len, [0, 0, 0]), en = tan(b, b.len - 1);
    let sg = 1; { const tx = aq[0] + at2[1] * 3.2, tz = aq[2] - at2[0] * 3.2; if ((tx - e0[0]) * -en[1] + (tz - e0[2]) * en[0] > 0) sg = -1; } // the side away from the camera
    const ax = aq[0] + at2[1] * 3.2 * sg, az = aq[2] - at2[0] * 3.2 * sg, ay = groundH(ax, az);
    if (free(ax, az, .2, 1, 2.0)) { putMesh(new T.BoxGeometry(.12, 2.1, .12), W3.woodMat, new T.Matrix4().makeTranslation(ax, ay + 1.05, az)); W3.fires.push({ x: ax, y: ay + 2.2, z: az, s: .09, kind: "lamp" }); W3.forkLamp = (W3.forkLamp || 0) + 1; }
  }
  // ---------- procedural props (kit has no wells, hay, gravestones, shrines or laundry) ----------
  let PM = null;
  function propMats() { if (PM) return PM;
    const strawT = canvasTex((g) => { g.fillStyle = "#b8923e"; g.fillRect(0, 0, 256, 256); for (let i = 0; i < 1400; i++) { const v = Math.random(); g.strokeStyle = `rgba(${150 + v * 100 | 0},${110 + v * 80 | 0},${40 + v * 40 | 0},.8)`; g.lineWidth = 1 + Math.random() * 1.5; const x = Math.random() * 256, y = Math.random() * 256; g.beginPath(); g.moveTo(x, y); g.lineTo(x + (Math.random() - .5) * 10, y + 6 + Math.random() * 14); g.stroke(); } });
    const stoneT = canvasTex((g) => { g.fillStyle = "#8a847c"; g.fillRect(0, 0, 256, 256); for (let i = 0; i < 500; i++) { const v = 100 + Math.random() * 80 | 0; g.fillStyle = `rgba(${v},${v - 4},${v - 10},.35)`; g.beginPath(); g.arc(Math.random() * 256, Math.random() * 256, 2 + Math.random() * 9, 0, 7); g.fill(); }
      for (let i = 0; i < 40; i++) { g.fillStyle = `rgba(70,90,50,${Math.random() * .35})`; g.beginPath(); g.arc(Math.random() * 256, 200 + Math.random() * 56, 4 + Math.random() * 12, 0, 7); g.fill(); } });
    const icon = (() => { const c = document.createElement("canvas"); c.width = 64; c.height = 96; const g = c.getContext("2d"); g.fillStyle = "#c8962a"; g.fillRect(0, 0, 64, 96); g.fillStyle = "#e8c050"; g.beginPath(); g.arc(32, 30, 16, 0, 7); g.fill();
      g.fillStyle = "#1c2f78"; g.beginPath(); g.moveTo(32, 26); g.quadraticCurveTo(8, 60, 12, 96); g.lineTo(52, 96); g.quadraticCurveTo(56, 60, 32, 26); g.fill(); g.fillStyle = "#8a1c14"; g.fillRect(26, 50, 12, 46); g.fillStyle = "#e0b898"; g.beginPath(); g.arc(32, 31, 6, 0, 7); g.fill();
      const t = new T.CanvasTexture(c); t.colorSpace = T.SRGBColorSpace; return t; })();
    PM = { stone: new T.MeshLambertMaterial({ map: stoneT, color: 0xb0a89c }), dstone: new T.MeshLambertMaterial({ map: stoneT, color: 0x6e6a70 }), straw: new T.MeshLambertMaterial({ map: strawT, color: 0xd8b060 }),
      wood: W3.woodMat, icon: new T.MeshLambertMaterial({ map: icon, emissive: 0x3a2808, emissiveMap: icon }), rope: new T.MeshLambertMaterial({ color: 0x5a4a34 }), water: new T.MeshLambertMaterial({ color: 0x0c1418 }),
      cloth: [0x8a1c14, 0xb07a22, 0x2a3e7a, 0xd8cfb8, 0x2f5a2a, 0x5a2a62, 0xc8b88a].map((c) => new T.MeshLambertMaterial({ color: c, side: T.DoubleSide })),
      tiles: (W3.TPL.Roof_RoundTiles_4x4 || []).map((p) => p.mat).find((m) => m.name === "MI_RoundTiles") || W3.woodMat };
    return PM; }
  const G = { box: new T.BoxGeometry(1, 1, 1), cyl: new T.CylinderGeometry(1, 1, 1, 14), cylO: new T.CylinderGeometry(1, 1, 1, 16, 1, true), cone: new T.ConeGeometry(1, 1, 4), half: new T.CylinderGeometry(1, 1, 1, 10, 1, false, 0, Math.PI), plane: new T.PlaneGeometry(1, 1) };
  G.cone.rotateY(Math.PI / 4); G.half.rotateZ(Math.PI / 2); G.half.rotateY(Math.PI / 2);
  const MX = (x, y, z, ry, sx, sy, sz, rx = 0, rz = 0) => { const M = new T.Matrix4().compose(new T.Vector3(x, y, z), new T.Quaternion().setFromAxisAngle(UP, ry), new T.Vector3(sx, sy, sz)); if (rx || rz) M.multiply(new T.Matrix4().makeRotationFromEuler(new T.Euler(rx, 0, rz))); return M; };
  // local->world helper for a prop at (x,z) rotated ry
  const LW = (x, z, ry) => (lx, lz) => [x + lx * Math.cos(ry) + lz * Math.sin(ry), z - lx * Math.sin(ry) + lz * Math.cos(ry)];
  W3.hay = function (x, z, ry, kind = 0) { const m = propMats(), y = groundH(x, z);
    if (kind === 1) { putMesh(G.cyl, m.straw, MX(x, y + .5, z, ry, .55, 1.15, .55, 0, Math.PI / 2)); return; }  // round bale lying down
    if (kind === 2) { putMesh(G.box, m.straw, MX(x, y + .35, z, ry, 1.2, .7, .7)); putMesh(G.box, m.straw, MX(x + .2, y + 1.05, z, ry + .1, 1.1, .7, .7)); return; }
    putMesh(G.cyl, m.straw, MX(x, y + 1, z, ry, 1.5, 2, 1.5)); { const c = new T.Matrix4().compose(new T.Vector3(x, y + 2.9, z), new T.Quaternion(), new T.Vector3(1.75, 1.8, 1.75)); putMesh(new T.ConeGeometry(1, 1, 10), m.straw, c); }
    putMesh(G.box, m.wood, MX(x, y + 2.4, z, 0, .1, 4.8, .1)); W3.foot.push({ x, z, c: 1, s: 0, hw: 1.6, hd: 1.6 }); };
  W3.well = function (x, z, ry) { const m = propMats(), y = groundH(x, z), L = LW(x, z, ry);
    putMesh(G.cylO, m.stone, MX(x, y + .45, z, 0, 1.05, .9, 1.05)); putMesh(G.cylO, m.dstone, MX(x, y + .45, z, 0, .85, .9, .85)); putMesh(G.cyl, m.stone, MX(x, y + .93, z, 0, 1.12, .08, 1.12)); putMesh(G.cyl, m.water, MX(x, y + .3, z, 0, .84, .05, .84));
    for (const k of [-1, 1]) { const [px, pz] = L(k * .95, 0); putMesh(G.box, m.wood, MX(px, y + 1.4, pz, ry, .16, 2.8, .16)); }
    putMesh(G.box, m.wood, MX(x, y + 2.55, z, ry, 2.2, .12, .12)); putMesh(G.cone, m.tiles, MX(x, y + 3.15, z, ry, 1.9, 1.2, 1.5));
    putMesh(G.box, m.rope, MX(x, y + 1.95, z, 0, .03, 1.2, .03)); if (W3.TPL.Bucket_Wooden_1) put("Bucket_Wooden_1", x + .2, y + 1.02, z + .1, ry, .9);
    W3.foot.push({ x, z, c: 1, s: 0, hw: 1.3, hd: 1.3 }); };
  W3.grave = function (x, z, ry, k = 0) { const m = propMats(), y = groundH(x, z), tilt = (rnd() - .5) * .25;
    if (k % 3 === 0) { putMesh(G.box, m.dstone, MX(x, y + .35, z, ry, .55, .75, .14, tilt, (rnd() - .5) * .15)); putMesh(G.half, m.dstone, MX(x, y + .72, z, ry, .275, .14, .275, tilt)); }
    else if (k % 3 === 1) { putMesh(G.box, m.dstone, MX(x, y + .5, z, ry, .14, 1.0, .14, tilt)); putMesh(G.box, m.dstone, MX(x, y + .72, z, ry, .6, .13, .13, tilt)); }
    else putMesh(G.box, m.dstone, MX(x, y + .08, z, ry, .7, .16, 1.5)); };
  // roadside edicola: stone pier, little tiled roof, painted Madonna on gold, a candle that burns all night
  W3.shrine = function (x, z, ry) { const m = propMats(), y = groundH(x, z), L = LW(x, z, ry);
    putMesh(G.box, m.stone, MX(x, y + .7, z, ry, .7, 1.4, .55)); putMesh(G.box, m.stone, MX(x, y + 1.85, z, ry, .8, .9, .55)); putMesh(G.box, m.dstone, MX(x, y + 1.42, z, ry, .9, .1, .66));
    const [ix, iz] = L(0, .24); putMesh(G.plane, m.icon, MX(ix, y + 1.88, iz, ry, .46, .7, 1));
    putMesh(G.cone, m.tiles, MX(x, y + 2.55, z, ry, .78, .55, .62));
    const [cx, cz] = L(0, .34); W3.fires.push({ x: cx, y: y + 1.6, z: cz, s: .08, kind: "candle" });
    if (W3.TPL.Flower_3_Group) { const [fx, fz] = L(.25, .5); put("Flower_3_Group", fx, null, fz, ry, .5, { ns: 1, sway: 4 }); }
    W3.foot.push({ x, z, c: Math.cos(ry), s: Math.sin(ry), hw: .6, hd: .5 }); };
  // laundry line between two points (sagging rope, coloured cloths that move in the wind)
  W3.laundry = function (x1, z1, x2, z2, y) { const m = propMats(), n = 8, len = Math.hypot(x2 - x1, z2 - z1), ry = Math.atan2(x2 - x1, z2 - z1);
    for (let i = 0; i < n; i++) { const t0 = i / n, t1 = (i + 1) / n, sag = (t) => -1.2 * 4 * t * (1 - t) * (len / 8) * .35, ax = x1 + (x2 - x1) * t0, az = z1 + (z2 - z1) * t0, bx = x1 + (x2 - x1) * t1, bz = z1 + (z2 - z1) * t1, ay = y + sag(t0), by = y + sag(t1);
      const sl = Math.hypot(bx - ax, bz - az, by - ay); putMesh(G.box, m.rope, MX((ax + bx) / 2, (ay + by) / 2, (az + bz) / 2, ry, .025, .025, sl, -Math.atan2(by - ay, Math.hypot(bx - ax, bz - az)))); }
    for (let t = .12; t < .9; t += .13 + rnd() * .08) { if (rnd() < .2) continue; const cx = x1 + (x2 - x1) * t, cz = z1 + (z2 - z1) * t, cy = y - 1.2 * 4 * t * (1 - t) * (len / 8) * .35, w = .5 + rnd() * .5, h = .6 + rnd() * .5;
      putMesh(G.plane, m.cloth[Math.floor(rnd() * m.cloth.length)], MX(cx, cy - h / 2, cz, ry + Math.PI / 2, w, h, 1, (rnd() - .5) * .2), { ns: 1, sway: 2.5 }); } };
  function beside(id, s, d) { const b = W3.BR[id], q = at(b, s, [0, 0, 0]), t = tan(b, s), nx = -t[1], nz = t[0]; return [q[0] - nx * d, q[2] - nz * d, Math.atan2(nx, nz)]; }
  function tryAt(fn, id, s, d, rad, ...a) { for (const k of [0, 2, -2, 4, -4, 6]) { const [x, z, ry] = beside(id, s + k, d); if (free(x, z, rad, 1, 2.2)) { fn(x, z, ry, ...a); return true; } } return false; }
  function dress2() {
    tryAt(W3.shrine, "road", 37, 3.1, .6); tryAt(W3.well, "road", 52, 4.6, 1.3); tryAt(W3.shrine, "lane", 30, 3.2, .6); tryAt(W3.shrine, "orchard", 40, 3, .6); tryAt(W3.shrine, "ridge", 12, 3, .6); tryAt(W3.shrine, "calvary", 20, 3, .6);
    tryAt(W3.well, "chapel", 18, 5, 1.3); tryAt(W3.well, "orchard", 30, 6, 1.3);
    for (const [id, s, d, k] of [["road", 66, 4.2, 1], ["road", 67.6, 4.6, 1], ["road", 82, 4, 2], ["orchard", 12, 4.5, 0], ["orchard", 50, 5, 0], ["orchard", 54, 3.6, 1], ["orchard", 58, 3.8, 2], ["lane", 58, 3.6, 2], ["lane", 12, 4, 1], ["chapel", 40, 4, 1]]) tryAt(W3.hay, id, s, d, 1.6, k);
    // laundry across the gaps between the road houses, hung from the upper floors
    for (const [x1, x2, y] of [[12.3, 15.7, 4.7], [24.3, 28.7, 4.5], [35.3, 40.7, 4.6], [49.3, 54.7, 4.4], [61.3, 65.7, 4.7]]) W3.laundry(x1, -7.4, x2, -7.6, groundH((x1 + x2) / 2, -7.5) + y);
    for (const [x1, x2] of [[-1.5, -12], [-1.5, -12]]) { } 
    W3.laundry(-2.5, -58.5, -2.5, -61.5, groundH(-2.5, -60) + 4.6); W3.laundry(-2.5, -82.5, -2.5, -85.5, groundH(-2.5, -84) + 4.4);
    // churchyard: gravestones among the crosses; and old graves on the hollow and the gallows ridge
    for (let i = 0; i < 16; i++) { const x = -9 + rnd() * 13, z = -122 - rnd() * 8; if (free(x, z, .5, 1, 2.2)) W3.grave(x, z, (rnd() - .5) * .3, i); }
    for (let i = 0; i < 14; i++) { const x = -27 - rnd() * 12, z = -190 - rnd() * 60; if (free(x, z, .5, 1, 2.5)) W3.grave(x, z, rnd() * 6, i); }
    for (let i = 0; i < 10; i++) { const x = -8 - rnd() * 9, z = -200 - rnd() * 40; if (free(x, z, .5, 1, 2.5)) W3.grave(x, z, rnd() * 6, i * 2 + 1); }
    // carts and stalls along the lane and road, one loaded with hay
    for (const [id, s, d] of [["lane", 66, 4.4], ["road", 90, 4.4], ["chapel", 30, 5]]) { const [x, z, ry] = beside(id, s, d); if (free(x, z, 1.5, 1, 2.3)) { put("Prop_Wagon", x, null, z, ry + Math.PI / 2, 1, { dark: .85 }); putMesh(G.box, propMats().straw, MX(x, groundH(x, z) + 1.25, z, ry + Math.PI / 2, 1.1, .5, 2.2)); } }
    // banners (heraldic cloth) on the podesta and the chapel; fences behind the orchard and the chapel yard
    if (W3.TPL.Banner_1_Cloth) for (const [x, z, y, ry] of [[83.5, -8.8, 6.6, 0], [88.5, -8.8, 6.6, 0], [3.2, -137, 4.6, Math.PI / 2], [3.2, -143, 4.6, Math.PI / 2]]) put("Banner_1_Cloth", x, groundH(x, z) + y, z, ry, 1, { ns: 1, sway: 1.5 });
    for (let x = -12; x <= -2; x += 2.1) put("Prop_WoodenFence_Extension1", x, null, -131.5, 0, 1, { dark: .8 });
  }

  // ---------- level dressing ----------
  function dress() {
    W3.woodMat = new T.MeshLambertMaterial({ color: 0x4a3626 }); W3.signMat = new T.MeshLambertMaterial({ color: 0x7a5a38 }); W3.signMat2 = new T.MeshLambertMaterial({ color: 0x9a7a4a });
    for (const b of W3.list) if (b.alt && b.alt.id !== b.id) signpost(b.id); // every fork of the level gets its signpost + lanterns
    for (const b of W3.list) if (b.join) signJoin(b.id); // [world r5] and every join a post pointing back up both ways
    const N = (x, z) => nearest(x, z);
    const row = [[8, 4, 2, 0], [20, 4, 2, 1], [32, 3, 3, 0], [45, 4, 2, 1], [58, 3, 2, 0], [70, 4, 2, 1]];
    for (const [x, w, fl, burn] of row) house(x, -11, 0, 1, w, 4, fl, { burn, tag: "row" + x });
    house(86, -13, 0, 1, 4, 6, 3, { style: "brick", tag: "podesta" });
    for (const [z, burn, fl] of [[-40, 0, 2], [-52, 1, 2], [-64, 0, 3], [-76, 1, 2], [-88, 1, 2]]) house(1, z, 1, 0, 4, 4, fl, { burn, tag: "lane" + z });
    for (const [z, burn] of [[-46, 1], [-70, 0], [-94, 1]]) house(-14, z, 1, 0, 4, 5, 3, { burn, style: burn ? "" : "brick", tag: "lane2" + z, deco: false });
    for (const [x, z, n, r] of [[9, -46, "Stall_Empty", Math.PI / 2], [9, -58, "Stall_Cart_Empty", Math.PI / 2], [9.5, -70, "Anvil_Log", 0], [10, -71.5, "Workbench", Math.PI / 2], [9.5, -82, "WeaponStand", Math.PI / 2], [9, -34, "Table_Large", Math.PI / 2]]) put(n, x, null, z, r);
    for (const z of [-44, -56, -66, -80, -92]) { put("Barrel", 9.6, null, z + rnd() * 2, rnd() * 6); put("Crate_Wooden", 10, null, z + 3, rnd() * 6); }
    put("Cauldron", 9.5, null, -73.5); W3.fires.push({ x: 9.5, y: groundH(9.5, -73.5) + .7, z: -73.5, s: .5, kind: "fire", smoke: .3 });
    // foreground (camera side of the road): no fence strip; sparse low clutter that frames the shot without hiding the player
    for (let x = 6; x < 92; x += 7 + rnd() * 6) { const z = 4.2 + rnd() * 3; if (!free(x, z, .6, 1, 2.6)) continue; const k = rnd();
      if (k < .3) put(rnd() < .5 ? "Pebble_Round_1" : "Clover_1", x, null, z, rnd() * 6, 1, { ns: 1, dark: .7 }); // [world] no boulders in the camera corridor
      else if (k < .55) put(rnd() < .5 ? "Plant_1" : "Grass_Common_Short", x, null, z, rnd() * 6, 1, { ns: 1, dark: .75, sway: 3 }); /* [world] no hay bales between the camera and Elias */ else put(rnd() < .5 ? "Bush_Common" : "Grass_Wispy_Tall", x, null, z, rnd() * 6, .55 + rnd() * .2, { ns: 1, dark: .75, sway: 3 }); }
    put("Prop_Wagon", 26, null, -4.2, Math.PI / 2 + .2, 1, { dark: .5 }); W3.fires.push({ x: 26, y: 1.3, z: -4.2, s: .9, kind: "fire", smoke: .8, light: 1 });
    put("Prop_Wagon", 78, null, -21.4, 1.4, 1); // beside the road, not on it (Elias walks a line: anything on the strip is walked through)
    for (let i = 0; i < 14; i++) { const x = 6 + rnd() * 84; put(["Barrel", "Crate_Wooden", "Bucket_Wooden_1", "Bag", "Pot_1", "Vase_2"][i % 6], x, null, -4 - rnd() * 1.5, rnd() * 6); }
    for (let i = 0; i < 8; i++) { const x = 63 + rnd() * 30, z = -21.8 + rnd() * .8, r = rnd() * 6; if (free(x, z, .5, 1, 2.6)) put(["Bench", "Barrel_Apples", "Stool", "Chair_1"][i % 4], x, null, z, r); } // never on a path (the orchard way starts here); [world r5] on the FAR side of the road's back stretch (they stood at z -30, between the camera and Elias)
    /* the wayside-cross checkpoint (game.js buildShrine) stands here now */ put("CandleStick_Stand", 6.2, null, -3.4); W3.fires.push({ x: 6.2, y: groundH(6.2, -3.4) + 1.35, z: -3.4, s: .1, kind: "candle" });
    for (let x = 28; x <= 44; x += 5.5) for (let z = -42; z >= -84; z -= 6) { const xx = x + (rnd() - .5) * 2, zz = z + (rnd() - .5) * 2; if (free(xx, zz, 1.5, 7)) put(["CommonTree_1", "CommonTree_2", "CommonTree_5"][Math.floor(rnd() * 3)], xx, null, zz, rnd() * 6, .65 + rnd() * .2, { sway: 1.2 }); }
    for (let z = -40; z > -84; z -= 2.1) put("Prop_WoodenFence_Extension1", 45.6, null, z, Math.PI / 2);
    house(36, -63, 1, 0, 3, 3, 1, { tag: "farm", deco: true });
    for (const [x, z, n] of [[44, -52, "Barrel_Apples"], [44.5, -55, "FarmCrate_Apple"], [43.8, -57, "FarmCrate_Empty"], [44, -70, "Prop_Wagon"], [44, -76, "Cage_Small"], [44.4, -46, "Bucket_Wooden_1"]]) put(n, x, null, z, rnd() * 6);
    house(-4, -140, 1, 0, 9, 5, 2, { style: "brick", tag: "chapel", roof: "Roof_RoundTiles_8x8", chimney: false, deco: false, lit: true });
    house(-4, -153, 1, 0, 2, 2, 4, { style: "brick", tag: "tower", roof: "Roof_Tower_RoundTiles", chimney: false, deco: false, noDoor: true, force: true });
    cross(-4, -153, 2.4, groundH(-4, -153) + 4 * WALLH + 5.2, 1);
    cross(2.8, -140, 1.6, groundH(2.8, -140) + 2 * WALLH + 1.6, .9);
    for (let i = 0; i < 9; i++) cross(-6 + (i % 3) * 3 + rnd() * .6, -124 - Math.floor(i / 3) * 2.2 + rnd() * .4, 1.2, null, .7);
    for (let x = -10; x <= 2; x += 2) put("Prop_MetalFence_Simple", x, null, -120.5, 0, .55);
    for (const [x, z] of [[3.5, -136], [3.5, -144]]) { put("CandleStick_Stand", x, null, z); W3.fires.push({ x, y: groundH(x, z) + 1.35, z, s: .1, kind: "candle" }); }
    put("Bench", 9, null, -128, Math.PI / 2); put("Bench", 9, null, -150, Math.PI / 2);
    for (let i = 0; i < 6; i++) put(["Vase_4", "Pot_1", "Bucket_Wooden_1"][i % 3], 4 + rnd() * 4, null, -126 - rnd() * 30, rnd() * 6);
    house(-38, -132, 1, 0, 3, 4, 2, { burn: 1, tag: "sq1" }); house(-30, -112, 0, -1, 4, 3, 2, { tag: "sq2" });
    for (let i = 0; i < 40; i++) { const x = -30 - rnd() * 30, z = -185 - rnd() * 80; if (free(x, z, 2.5, 12)) put(["DeadTree_1", "DeadTree_2", "DeadTree_3", "DeadTree_4", "DeadTree_5"][i % 5], x, null, z, rnd() * 6, .7 + rnd() * .4); }
    for (const [x, z] of [[-34, -206], [-38, -240]]) if (free(x, z, 6, 12)) put("TwistedTree_" + (1 + Math.floor(rnd() * 3)), x, null, z, rnd() * 6, .8);
    { const x = -29.5, z = -225, y = groundH(x, z); const post = new T.BoxGeometry(.3, 4.6, .3), beam = new T.BoxGeometry(.25, .25, 2.8);
      putMesh(post, W3.woodMat, new T.Matrix4().makeTranslation(x, y + 2.3, z)); putMesh(beam, W3.woodMat, new T.Matrix4().makeTranslation(x + .1, y + 4.4, z + 1.1)); put("Rope_1", x + .1, y + 4.2, z + 2.2, 0, 1, { rx: Math.PI / 2 }); }
    for (let i = 0; i < 26; i++) { const x = -28 - rnd() * 14, z = -185 - rnd() * 75; if (free(x, z, 1.5, 3)) put(["Rock_Medium_1", "Rock_Medium_2", "Rock_Medium_3"][i % 3], x, groundH(x, z) - .3, z, rnd() * 6, .5 + rnd() * .5); }
    for (let i = 0; i < 60; i++) { const x = -9 - rnd() * 13, z = -190 - rnd() * 62; if (free(x, z, 1.2, 3, 2.4)) put(["Rock_Medium_1", "Rock_Medium_2", "Rock_Medium_3"][i % 3], x, groundH(x, z) - .4, z, rnd() * 6, .6 + rnd() * .8, { dark: .8 }); }
    for (let i = 0; i < 40; i++) { const x = -8 - rnd() * 10, z = -190 - rnd() * 60; if (free(x, z, .8, 1.2, 2.3)) put(i % 3 ? "Fern_1" : "Mushroom_Common", x, null, z, rnd() * 6, i % 3 ? .22 + rnd() * .12 : 1); }
    { const x = -10.5, z = -222; put("CandleStick_Triple", x, groundH(x, z) + .02, z, Math.PI / 2); put("Chalice", x + .2, groundH(x, z), z + .6); cross(-11, -223.5, 1.4, null, .7); W3.fires.push({ x, y: groundH(x, z) + .5, z, s: .08, kind: "candle" }); }
    { const cx = -42, cz = -300, y = groundH(cx, cz);
      for (let i = 0; i < 10; i++) { const a = i / 10 * 6.283; put("Roof_Log", cx + Math.cos(a) * 1.2, y - 3.7, cz + Math.sin(a) * 1.2, -a, .5, { rx: .5, dark: .35 }); }
      const stake = new T.BoxGeometry(.4, 7, .4); putMesh(stake, W3.woodMat, new T.Matrix4().makeTranslation(cx, y + 3.5, cz)); putMesh(new T.BoxGeometry(3, .35, .35), W3.woodMat, new T.Matrix4().makeTranslation(cx, y + 5.6, cz));
      W3.fires.push({ x: cx, y: y + 1, z: cz, s: 3, smoke: 1.6, kind: "big", light: 1 }); W3.fires.push({ x: cx + 1, y: y + 2.5, z: cz, s: 2, smoke: .5, kind: "big" });
      for (let i = 0; i < 8; i++) { const a = i / 8 * 6.283 + .2, x = cx + Math.cos(a) * 12.5, z = cz + Math.sin(a) * 12.5; put("Cauldron", x, null, z, a); W3.fires.push({ x, y: groundH(x, z) + .8, z, s: .55, kind: "fire", smoke: .4 }); }
      for (let i = 0; i < 14; i++) { const a = rnd() * 6.283, x = cx + Math.cos(a) * (6 + rnd() * 5), z = cz + Math.sin(a) * (6 + rnd() * 5); put(["Prop_Brick1", "Vase_Rubble_Medium", "Chain_Coil", "Shield_Wooden"][i % 4], x, null, z, rnd() * 6); }
      W3.scorch.push([cx, cz, 16]);
    }
    dress2();
    // [world r5] the summit: ONE cross, not three. Calvary groups of three crosses (and the Sacri Monti) are 15th-16th c.;
    // a Tuscan hilltop of 1300 carried a single cross (docs/church-accuracy.md #7). It is the CRUCIFIX module's wayside cross
    // (accurate Christus patiens, titulus, three nails), tall, unroofed, on its stepped stone base, turned to the climbing path
    // so Elias kneels before Christ at dawn. Plain stones are heaped round the base, as on hill crosses; two votive candles.
    { const b = W3.BR.calvary, e = b ? at(b, b.len, [0, 0, 0]) : [-6, 0, -372], f = b ? at(b, Math.max(0, b.len - 14), [0, 0, 0]) : [-10, 0, -366];
      const x = e[0] + 2 * (e[0] - f[0]) / 14 * 2.1, z = e[2] + 2 * (e[2] - f[2]) / 14 * 2.1, y = groundH(x, z);
      // faces the game camera (camera side = +normal), turned a little toward the climbing path: the beam and the corpus read square-on
      const tl = Math.hypot(e[0] - f[0], e[2] - f[2]) || 1, tx = (e[0] - f[0]) / tl, tz = (e[2] - f[2]) / tl, ry = Math.atan2(-tz * 10 - tx * 5, tx * 10 - tz * 5);
      if (window.CRUCIFIX && CRUCIFIX.wayside) { const g = CRUCIFIX.wayside({ h: 5.2, kind: "wood", roof: false }); g.position.set(x, y - .05, z); g.rotation.y = ry; g.name = "calvary-cross"; W3.calvaryCross = g; W3.pendingAdd = (W3.pendingAdd || []).concat([g]); }
      else cross(x, z, 5.5, null, 1.15);
      const st = propMats(); for (let i = 0; i < 9; i++) { const a = i / 9 * 6.283 + rnd() * .4, r = .75 + rnd() * .25; putMesh(G.box, st.stone, MX(x + Math.cos(a) * r, y + .08, z + Math.sin(a) * r, rnd() * 3, .22 + rnd() * .12, .16 + rnd() * .08, .2 + rnd() * .1)); }
      for (const k of [-1, 1]) { const cx = x + Math.cos(ry) * .55 * k + Math.sin(ry) * .7, cz = z - Math.sin(ry) * .55 * k + Math.cos(ry) * .7; put("CandleStick_Stand", cx, null, cz, ry, .7); W3.fires.push({ x: cx, y: groundH(cx, cz) + .95, z: cz, s: .08, kind: "candle" }); }
      W3.foot.push({ x, z, c: Math.cos(ry), s: Math.sin(ry), hw: .9, hd: .9 }); }
    // [world r5] hidden fork rewards (LEVEL.secrets): a nook on the far verge of a side way, half screened by a dry-stone wall
    // with a gap; breakables.js hangs the lit lantern in the gap (strike it: the reward spills onto the path).
    for (const q of (window.LEVEL && LEVEL.secrets) || []) { const b = W3.BR[q.br]; if (!b) continue;
      const p0 = at(b, q.s, [0, 0, 0]), t = tan(b, q.s), nx = -t[1], nz = t[0], lat = q.lat != null ? q.lat : -2;
      const P = (s2, l2) => { const pp = at(b, q.s + s2, [0, 0, 0]); return [pp[0] + nx * l2, pp[2] + nz * l2]; };
      const ry = Math.atan2(nx * Math.sign(-lat), nz * Math.sign(-lat)), m = propMats();
      const [hx, hz] = P(0, lat - 1.3);
      if (q.kind === "shrine") W3.shrine(hx, hz, ry);
      else { const y = groundH(hx, hz); // hermit's cache: a rock overhang, a bench, a sack-barrel, a candle burning on a stone
        for (let i = 0; i < 6; i++) { const [rx, rz] = P(-1.4 + i * .56 + rnd() * .2, lat - 1.6 - rnd() * .6); putMesh(G.box, m.dstone, MX(rx, groundH(rx, rz) + .35, rz, rnd() * 3, .6 + rnd() * .5, .7 + rnd() * .9, .5 + rnd() * .4, (rnd() - .5) * .3, (rnd() - .5) * .3)); }
        putMesh(G.box, m.dstone, MX(hx, y + 1.75, hz, ry, 2.6, .35, 1.3, .12, 0));
        { const [bx, bz] = P(-.7, lat - .7); put("Bench", bx, null, bz, ry + Math.PI / 2, .8); } { const [bx, bz] = P(.8, lat - .9); put("Barrel_Apples", bx, null, bz, ry, .85); }
        { const [cx, cz] = P(.15, lat - 1.05); putMesh(G.box, m.stone, MX(cx, groundH(cx, cz) + .25, cz, ry, .4, .5, .4)); W3.fires.push({ x: cx, y: groundH(cx, cz) + .62, z: cz, s: .08, kind: "candle" }); }
        W3.foot.push({ x: hx, z: hz, c: Math.cos(ry), s: Math.sin(ry), hw: 1.5, hd: .9 }); }
      for (const sg of [-1, 1]) for (let i = 0; i < 3; i++) { const [wx, wz] = P(sg * (1.2 + i * .9), lat + .1); putMesh(G.box, m.dstone, MX(wx, groundH(wx, wz) + .3, wz, ry + (rnd() - .5) * .15, .95, .6 + rnd() * .15, .45)); }
    }
      for (let i = 0, nT = Math.round(1800 * PROPK("trees")); i < nT; i++) { const x = TB_rand("x"), z = TB_rand("z"), q = N(x, z); if (q.d < 22) continue;
      const ridge = x < -20 && z < -170 && z > -320;
      if (q.d < 38) { if (rnd() < .45 && free(x, z, 2.5, 10, 4)) put(ridge ? ["DeadTree_1", "DeadTree_2", "DeadTree_3"][i % 3] : ["Pine_1", "Pine_2", "Pine_3", "CommonTree_3", "CommonTree_4"][i % 5], x, null, z, rnd() * 6, .9 + rnd() * .6, { dark: .8, sway: ridge ? .5 : 1 }); }
      else if (free(x, z, 2, 10, 4)) farTree(x, z, 1.4 + rnd() * 1.2, ridge && rnd() < .7); }
    for (let i = 0, nS = Math.round(3000 * PROPK("scatter")); i < nS; i++) {
      const q0 = W3.samples[Math.floor(rnd() * W3.samples.length)]; const side = rnd() < .5 ? -1 : 1, d = 2.6 + rnd() * 16, x = q0.x + q0.nx * d * side + (rnd() - .5) * 2, z = q0.z + q0.nz * d * side + (rnd() - .5) * 2;
      const camSide = side > 0, sc = camSide ? .5 + rnd() * .3 : .8 + rnd() * .5, h = camSide ? 1 : 1.6;
      if (!free(x, z, .4, h * sc, 2.5)) continue;
      const near = W3.scorch.some((f) => Math.hypot(x - f[0], z - f[1]) < f[2]);
      const pick = near ? ["Pebble_Round_1", "Prop_Brick4", "Pebble_Round_2", "Grass_Wispy_Tall"] : (camSide ? ["Grass_Common_Short", "Grass_Common_Short", "Clover_1", "Pebble_Round_3", "Plant_7", "Grass_Wispy_Tall"] : ["Grass_Common_Short", "Grass_Common_Tall", "Grass_Wispy_Tall", "Bush_Common", "Flower_3_Group", "Plant_1", "Bush_Common_Flowers", "Clover_1"]);
      const pk = pick[Math.floor(rnd() * pick.length)]; put(pk, x, null, z, rnd() * 6.28, sc, { ns: 1, dark: near ? .45 : .85, sway: /Grass|Bush|Plant|Flower|Clover/.test(pk) ? 4 : 0 });
    }
  }
  function TB_rand(a) { return a === "x" ? TB.x0 + 10 + rnd() * (TB.x1 - TB.x0 - 20) : TB.z0 + 10 + rnd() * (TB.z1 - TB.z0 - 20); }

  // level prop density (LEVEL.props.trees / .scatter, 1 = as authored) and per-level dressers (hand-placed set pieces)
  const PROPK = (k) => { const L = window.LEVEL; const v = L && L.props && L.props[k]; return v == null ? 1 : Math.max(0, v); };
  W3.dressers = { act1: () => dress() };
  // [world] the church Elias walks out of: LEVEL.church = { br, s, nave, width } puts its west door at branch s (s < 0 = before the
  // branch start), facing along the branch, nave behind. church.js CHURCH.buildExterior(opts) builds it when it exists; until then a
  // Romanesque parish church from the house kit stands in. Its meshes are tagged "church" so the door portal can hide them (W3.churchExt).
  function placeChurch(scene) {
    const L = window.LEVEL, C = L && L.church, b = C && W3.BR[C.br]; if (!b) return;
    const s0 = Math.max(0, C.s || 0), off = Math.min(0, C.s || 0), q = at(b, s0, [0, 0, 0]), t = tan(b, s0);
    const dx = q[0] + t[0] * off, dz = q[2] + t[1] * off, y = q[1], ry = Math.atan2(t[0], t[1]), nave = C.nave || 20, wid = C.width || 8;
    const cx = dx - t[0] * nave / 2, cz = dz - t[1] * nave / 2;
    W3.churchDoor = { x: dx, y, z: dz, ry, br: C.br, s: C.s || 0 };
    W3.churchExt = { vis(v) { for (const m of W3.tagged.church || []) m.visible = v; if (W3.churchExt.g) W3.churchExt.g.visible = v; } };
    if (window.CHURCH && CHURCH.buildExterior) {
      const g = CHURCH.buildExterior({ x: dx, y, z: dz, ry, nave, width: wid, scene, put, putMesh, groundH });
      if (g && g.isObject3D) { if (!g.parent) scene.add(g); W3.churchExt.g = g; }
      W3.foot.push({ x: cx, z: cz, c: Math.cos(ry), s: Math.sin(ry), hw: wid / 2 + .6, hd: nave / 2 + .6 }); return;
    }
    W3.tag = "church";
    house(cx, cz, t[0], t[1], Math.round(wid / 2), Math.round(nave / 2), 2, { style: "brick", tag: "parish", roof: "Roof_RoundTiles_8x8", chimney: false, deco: false, lit: true, force: true });
    const nx = -t[1], nz = t[0], tx = cx - nx * (wid / 2 + 2.4) - t[0] * nave * .22, tz = cz - nz * (wid / 2 + 2.4) - t[1] * nave * .22; // campanile on the far side, toward the apse
    house(tx, tz, t[0], t[1], 2, 2, 5, { style: "brick", tag: "parish-tower", roof: "Roof_Tower_RoundTiles", chimney: false, deco: false, noDoor: true, force: true });
    W3.tag = null;
  }
  W3.build = function (scene, gltf, manifest) {
    W3.MAN = manifest; W3.scorch = [];
    buildPaths(); prepTemplates(gltf);
    // dressing needs heights; build a provisional terrain first (scorch colours are applied after dressing)
    buildTerrainHeights();
    placeChurch(scene); // [world] before the dresser, so nothing is scattered inside it
    { const L = window.LEVEL, dz = W3.dressers[(L && (L.dresser || L.id)) || "act1"]; if (dz) dz(); else { W3.woodMat = new T.MeshLambertMaterial({ color: 0x4a3626 }); W3.signMat = new T.MeshLambertMaterial({ color: 0x7a5a38 }); for (const b of W3.list) if (b.alt && b.alt.id !== b.id) signpost(b.id); } }
    buildTerrain(scene); buildPathStrips(scene); buildSky(scene); flush(scene);
    for (const g of W3.pendingAdd || []) scene.add(g); W3.pendingAdd = []; // [world r5] module-built set pieces (the calvary crucifix)
  };
  function buildTerrainHeights() { const s = W3.scorch; W3.scorch = []; const fake = { add() {} }; buildTerrain({ add() {} }); W3.scorch = s; }
  // [world r5] first-sight freeze fix (the "ring stall"): R.compile alone left 40+ programs (shadow-depth variants, PBR
  // programs compiled with the wrong light count because hidden groups' lights were switched on) plus ~100 textures and
  // ~300 merged geometries to be built the first time each part of the valley came into view: 1-4 s hitches on the road,
  // the ring and the gate. One real frame at load with every mesh drawn (no frustum culling, all chunks shown) but the
  // lights in their gameplay state builds all of it behind the loading screen.
  W3.warm = function (R, scene, cam) {
    const lights = [], hid = [], fc = [];
    scene.traverse((o) => { if (!o.isLight) return; let v = true; for (let p = o; p; p = p.parent) if (!p.visible) { v = false; break; } if (!v && o.visible) lights.push(o); });
    for (const l of lights) l.visible = false;
    scene.traverse((o) => { if (!o.visible && !o.isLight) { hid.push(o); o.visible = true; } if ((o.isMesh || o.isPoints || o.isLine || o.isSprite) && o.frustumCulled) { fc.push(o); o.frustumCulled = false; } });
    const sz = R.getSize(new T.Vector2());
    try { R.setScissorTest(true); R.setScissor(0, 0, 8, 8); R.render(scene, cam); } catch (e) { console.warn("warm", e); }
    finally { R.setScissorTest(false); R.setScissor(0, 0, sz.x, sz.y); for (const o of hid) o.visible = false; for (const o of fc) o.frustumCulled = true; for (const l of lights) l.visible = true; }
    // textures whose images were still downloading (or whose materials were swapped in later) at that frame, ~90 PBR
    // maps, would upload on first sight instead (the 1 s hitch at road s~120): upload them as soon as they exist, a few
    // per tick, while the title shows. Re-scans the scene each tick because PBR sets swap their maps in asynchronously.
    let tries = 0, idle = 0;
    const tick = () => { let n = 0, pend = 0; const seen = new Set(), t0 = performance.now();
      scene.traverse((o) => { const ms = o.material ? (Array.isArray(o.material) ? o.material : [o.material]) : []; for (const m of ms) for (const k in m) { const t = m[k]; if (!t || !t.isTexture || seen.has(t)) continue; seen.add(t);
        if (R.properties.get(t).__webglTexture) continue; const im = t.image; pend++;
        if ((n < 2 || performance.now() - t0 < 40) && im && im.complete !== false && (im.width || im.data)) { try { R.initTexture(t); } catch (e) {} n++; } } });
      idle = pend ? 0 : idle + 1; if (++tries < 300 && idle < 8) setTimeout(tick, 100); };
    tick();
  };
  window.W3 = W3;
})();
