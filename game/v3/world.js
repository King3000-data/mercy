// MERCY 2.5D — world: path graph, terrain, static batching of the CC0 Quaternius kits, level dressing.
(function () {
  "use strict";
  const T = THREE, UP = new T.Vector3(0, 1, 0);
  const W3 = { BR: {}, list: [], fires: [], TPL: {}, MAN: null };
  // ---------- deterministic random / noise ----------
  let seed = 7; const rnd = () => { seed = (seed * 16807) % 2147483647; return (seed - 1) / 2147483646; };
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
    branch("road", [[0, 0, 0], [30, 0, .3], [62, 0, 0], [96, 0, 0], [96, -26, 0], [60, -26, 0]], { meta: { name: "The Burning Road", music: "valley", paved: 1 } });
    branch("lane", [[60, -26, 0], [14, -26, 0], [14, -104, 0]], { meta: { name: "Lane of the Smiths", music: "valley", paved: 1 } });
    branch("orchard", [[60, -26, 0], [50, -36, .2], [48, -50, .6], [48, -84, .3], [24, -98, 0], [14, -104, 0]], { meta: { name: "The Orchard Walk", music: "village" } });
    branch("chapel", [[14, -104, 0], [14, -160, 0], [-24, -160, 0], [-24, -178, 0]], { meta: { name: "Square of St Lucy", music: "kyrie", paved: 1 } });
    branch("ridge", [[-24, -178, 0], [-24, -194, 2.2], [-26, -214, 6], [-26, -236, 7], [-24, -252, 3.5], [-24, -266, 0]], { r: 8, meta: { name: "The Gallows Ridge", music: "adoramus" } });
    branch("hollow", [[-24, -178, 0], [-12, -188, -1], [-6, -200, -3.5], [-6, -240, -4], [-14, -256, -1.5], [-24, -266, 0]], { r: 7, meta: { name: "The Hollow of Tenebrae", music: "dread" } });
    branch("gate", [[-24, -266, 0], [-24, -300, 0]], { meta: { name: "The Pyre Gate", music: "requiem" } });
    const ring = []; for (let i = 0; i <= 240; i++) { const th = -i / 240 * Math.PI * 2; ring.push([-42 + 18 * Math.cos(th), -300 + 18 * Math.sin(th), 0]); }
    branch("ring", ring, { raw: 1, loop: 1, meta: { name: "The Pyre of Malacoda", music: "requiem" } });
    branch("calvary", [[-24, -300, 0], [-24, -330, 1.5], [-20, -350, 4.2], [-10, -366, 6.5], [-6, -372, 6.8]], { r: 8, meta: { name: "Calvary at Dawn", music: "dawn" } });
    link("road", "lane"); link("road", "orchard"); W3.BR.road.alt = { id: "orchard", side: 1 };
    link("lane", "chapel"); link("orchard", "chapel");
    link("chapel", "ridge"); link("chapel", "hollow"); W3.BR.chapel.alt = { id: "hollow", side: 1 };
    link("ridge", "gate"); link("hollow", "gate");
    link("gate", "ring"); link("ring", "calvary"); link("ring", "ring"); W3.BR.ring.alt = { id: "ring", side: -1 };
    // downsampled samples (1 m) for spatial queries
    const S = []; for (const b of W3.list) { for (let s = 0; s <= b.len; s += 1) { const p = at(b, s, [0, 0, 0]), t = tan(b, s); S.push({ b, s, x: p[0], y: p[1], z: p[2], tx: t[0], tz: t[1], nx: -t[1], nz: t[0] }); } }
    W3.samples = S;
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
    const pos = g.attributes.position, col = new Float32Array(pos.count * 3);
    for (let i = 0; i < pos.count; i++) { const ix = i % nx, iz = Math.floor(i / nx); pos.setX(i, TB.x0 + ix * TB.res); pos.setZ(i, TB.z0 + iz * TB.res); pos.setY(i, H[i]); }
    g.computeVertexNormals(); const nrm = g.attributes.normal;
    for (let i = 0; i < pos.count; i++) {
      const x = pos.getX(i), z = pos.getZ(i), d = D[i], ny = nrm.getY(i), n1 = fbm(x * .12, z * .12), n2 = fbm(x * .5 + 3, z * .5);
      let r = .12 + .07 * n1, gg = .15 + .08 * n1, b = .07 + .03 * n2;                       // night grass
      const dirt = 1 - sstep(1.8, 3.6, d + n2 * 1.2);                                               // path edges
      r += (.27 - r) * dirt; gg += (.21 - gg) * dirt; b += (.15 - b) * dirt;
      const rock = sstep(.86, .7, ny); r += (.26 - r) * rock; gg += (.25 - gg) * rock; b += (.27 - b) * rock;
      for (const f of W3.scorch) { const q = Math.hypot(x - f[0], z - f[1]); if (q < f[2]) { const k = (1 - q / f[2]) * .8; r += (.07 - r) * k; gg += (.06 - gg) * k; b += (.055 - b) * k; } }
      col[i * 3] = r; col[i * 3 + 1] = gg; col[i * 3 + 2] = b;
    }
    g.setAttribute("color", new T.BufferAttribute(col, 3));
    const m = new T.MeshLambertMaterial({ vertexColors: true, map: grassTex() });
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
    const mats = { 1: new T.MeshLambertMaterial({ map: cobbleTex(), color: 0x9a8f86, polygonOffset: true, polygonOffsetFactor: -2, polygonOffsetUnits: -2 }),
      0: new T.MeshLambertMaterial({ map: dirtTex(), color: 0x8a7c6a, polygonOffset: true, polygonOffsetFactor: -2, polygonOffsetUnits: -2 }) };
    for (const b of W3.list) {
      const wdt = b.paved ? 1.9 : 1.6, P = [], N = [], UV = [], I = []; let k = 0;
      for (let s = 0; s <= b.len + .001; s += .5) {
        const p = at(b, s, [0, 0, 0]), t = tan(b, s), nx = -t[1], nz = t[0];
        for (const sd of [-1, 1]) { const x = p[0] + nx * wdt * sd, z = p[2] + nz * wdt * sd; P.push(x, Math.max(p[1], groundH(x, z)) + .045, z); N.push(0, 1, 0); UV.push(sd * .5 + .5, s / 3); }
        if (k) { const a = (k - 1) * 2; I.push(a, a + 1, a + 2, a + 1, a + 3, a + 2); } k++;
      }
      const g = new T.BufferGeometry(); g.setAttribute("position", new T.Float32BufferAttribute(P, 3)); g.setAttribute("normal", new T.Float32BufferAttribute(N, 3)); g.setAttribute("uv", new T.Float32BufferAttribute(UV, 2)); g.setIndex(I);
      const m = new T.Mesh(g, mats[b.paved ? 1 : 0]); m.receiveShadow = true; scene.add(m);
    }
  }

  // ---------- sky ----------
  function buildSky(scene) {
    const u = { dawn: { value: 0 } };
    const m = new T.ShaderMaterial({ uniforms: u, side: T.BackSide, depthWrite: false, fog: false,
      vertexShader: `varying vec3 vD; void main(){ vD=normalize(position); gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.); gl_Position.z=gl_Position.w*.9999; }`,
      fragmentShader: `uniform float dawn; varying vec3 vD;
        float h(vec3 p){ return fract(sin(dot(p,vec3(12.9898,78.233,37.719)))*43758.5453); }
        void main(){ float y=vD.y;
          vec3 top=mix(vec3(.025,.03,.085),vec3(.32,.42,.66),dawn), hor=mix(vec3(.2,.11,.16),vec3(.98,.66,.42),dawn);
          vec3 c=mix(hor,top,smoothstep(-.02,.55,y));
          float glow=pow(max(0.,dot(normalize(vec3(vD.x,0.,vD.z)),normalize(vec3(.4,0.,.9)))),6.)*smoothstep(.35,0.,y); c+=vec3(.55,.18,.05)*glow*(1.-dawn);
          vec3 q=floor(vD*420.); float st=step(.9965,h(q))*smoothstep(.05,.4,y)*(1.-dawn); c+=vec3(st*.9);
          vec3 md=normalize(vec3(-.55,.42,-.72)); float md2=dot(vD,md); c+=vec3(.95,.93,.85)*smoothstep(.9993,.9996,md2)*(1.-dawn)+vec3(.25,.27,.4)*pow(max(0.,md2),180.)*(1.-dawn);
          gl_FragColor=vec4(c,1.); }` });
    const sky = new T.Mesh(new T.SphereGeometry(800, 32, 16), m); sky.renderOrder = -10; scene.add(sky); W3.sky = sky; W3.skyU = u;
    for (const L of [[330, 48, 120, 0x141428], [520, 90, 200, 0x1d2140]]) {
      const [r, hmax, seg, col] = L, P = [], I = [];
      for (let i = 0; i <= seg; i++) { const a = i / seg * Math.PI * 2, x = -10 + Math.cos(a) * r, z = -180 + Math.sin(a) * r, h = hmax * (.35 + .65 * fbm(i * .17, r)) * (.6 + .4 * Math.abs(Math.sin(a * 3.1)));
        P.push(x, -20, z, x, h, z); if (i) { const k = (i - 1) * 2; I.push(k, k + 2, k + 1, k + 1, k + 2, k + 3); } }
      const g = new T.BufferGeometry(); g.setAttribute("position", new T.Float32BufferAttribute(P, 3)); g.setIndex(I);
      const mm = new T.Mesh(g, new T.MeshBasicMaterial({ color: col, fog: false, side: T.DoubleSide })); mm.renderOrder = -9; scene.add(mm); (W3.mtn = W3.mtn || []).push(mm);
    }
  }

  // ---------- static batching ----------
  const batches = new Map(); const darkCache = new Map(); W3.chunks = [];
  W3.cull = function (px, pz, cx, cz) { for (const c of W3.chunks) { const d = Math.hypot(c.x - px, c.z - pz), dc = Math.hypot(c.x - cx, c.z - cz); c.mesh.visible = d < (c.sh ? 112 : c.far ? 150 : 66) || dc < 40; c.mesh.castShadow = c.sh && d < 45; } };
  function prepTemplates(gltf) {
    for (const root of gltf.scene.children) {
      root.updateMatrixWorld(true); const inv = root.matrixWorld.clone().invert(), parts = [];
      root.traverse((o) => { if (!o.isMesh) return; const m = inv.clone().multiply(o.matrixWorld), g = o.geometry, mats = Array.isArray(o.material) ? o.material : [o.material];
        for (const mt of mats) { mt.metalness = 0; mt.roughness = Math.max(.75, mt.roughness ?? 1); if (mt.map) mt.map.anisotropy = 4; }
        if (g.groups && g.groups.length && Array.isArray(o.material)) for (const gr of g.groups) parts.push({ g, mat: mats[gr.materialIndex], m, start: gr.start, count: gr.count });
        else parts.push({ g, mat: mats[0], m, start: 0, count: g.index ? g.index.count : g.attributes.position.count }); });
      W3.TPL[root.name] = parts;
    }
  }
  function dark(mat, k) { const key = mat.uuid + k; let d = darkCache.get(key); if (!d) { d = mat.clone(); d.color = (mat.color ? mat.color.clone() : new T.Color(1, 1, 1)).multiplyScalar(k); darkCache.set(key, d); } return d; }
  const _q = new T.Quaternion(), _v = new T.Vector3(), _s = new T.Vector3();
  function put(name, x, y, z, ry = 0, s = 1, o = {}) {
    const tp = W3.TPL[name]; if (!tp) { console.warn("no tpl", name); return; }
    if (y == null) y = groundH(x, z);
    const M = new T.Matrix4().compose(_v.set(x, y, z), _q.setFromAxisAngle(UP, ry), _s.set(s * (o.sx || 1), s * (o.sy || 1), s * (o.sz || 1)));
    if (o.rx || o.rz) M.multiply(new T.Matrix4().makeRotationFromEuler(new T.Euler(o.rx || 0, 0, o.rz || 0)));
    const ck = Math.floor(x / 40) + "," + Math.floor(z / 40);
    for (const p of tp) { const mat = o.dark ? dark(p.mat, o.dark) : p.mat; const key = mat.uuid + "|" + ck + (o.ns ? "n" : "");
      let b = batches.get(key); if (!b) batches.set(key, b = { mat, list: [], shadow: !o.ns, ck }); b.list.push([p, M.clone().multiply(p.m)]); }
  }
  function putMesh(geo, mat, M, o = {}) { const ck = Math.floor(M.elements[12] / 40) + "," + Math.floor(M.elements[14] / 40); const key = mat.uuid + "|" + ck + (o.ns ? "n" : "") + (o.far ? "f" : ""); let b = batches.get(key); if (!b) batches.set(key, b = { mat, list: [], shadow: !o.ns, ck, far: o.far }); b.list.push([{ g: geo, start: 0, count: geo.index ? geo.index.count : geo.attributes.position.count }, M]); }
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
  W3.put = put; W3.putMesh = putMesh;
  function flush(scene) {
    const nm = new T.Matrix3();
    for (const b of batches.values()) {
      let nv = 0, ni = 0; for (const [p] of b.list) { nv += p.g.attributes.position.count; ni += p.count; }
      const P = new Float32Array(nv * 3), N = new Float32Array(nv * 3), U = new Float32Array(nv * 2), I = nv > 65000 ? new Uint32Array(ni) : new Uint16Array(ni);
      let vo = 0, io = 0; const v = new T.Vector3();
      for (const [p, M] of b.list) {
        const g = p.g, pa = g.attributes.position, na = g.attributes.normal, ua = g.attributes.uv, c = pa.count; nm.getNormalMatrix(M);
        for (let i = 0; i < c; i++) { v.set(pa.getX(i), pa.getY(i), pa.getZ(i)).applyMatrix4(M); P[(vo + i) * 3] = v.x; P[(vo + i) * 3 + 1] = v.y; P[(vo + i) * 3 + 2] = v.z;
          if (na) { v.set(na.getX(i), na.getY(i), na.getZ(i)).applyMatrix3(nm).normalize(); N[(vo + i) * 3] = v.x; N[(vo + i) * 3 + 1] = v.y; N[(vo + i) * 3 + 2] = v.z; } else N[(vo + i) * 3 + 1] = 1;
          if (ua) { U[(vo + i) * 2] = ua.getX(i); U[(vo + i) * 2 + 1] = ua.getY(i); } }
        if (g.index) { const ix = g.index; for (let k = 0; k < p.count; k++) I[io + k] = ix.getX(p.start + k) + vo; }
        else for (let k = 0; k < p.count; k++) I[io + k] = p.start + k + vo;
        vo += c; io += p.count;
      }
      const geo = new T.BufferGeometry(); geo.setAttribute("position", new T.BufferAttribute(P, 3)); geo.setAttribute("normal", new T.BufferAttribute(N, 3)); geo.setAttribute("uv", new T.BufferAttribute(U, 2)); geo.setIndex(new T.BufferAttribute(I, 1));
      geo.computeBoundingSphere(); geo.computeBoundingBox();
      const mesh = new T.Mesh(geo, b.mat); mesh.castShadow = b.shadow; mesh.receiveShadow = true; mesh.matrixAutoUpdate = false; scene.add(mesh);
      if (b.ck) { const [cx, cz] = b.ck.split(",").map(Number); W3.chunks.push({ mesh, x: cx * 40 + 20, z: cz * 40 + 20, sh: b.shadow, far: !!b.far }); }
    }
    batches.clear();
  }

  // ---------- architecture ----------
  const WALLH = 3.12;
  const glowMat = { fire: new T.MeshBasicMaterial({ color: new T.Color(.9, .2, .025), fog: true, toneMapped: false }), candle: new T.MeshBasicMaterial({ color: new T.Color(.55, .2, .04), fog: true, toneMapped: false }) };
  const plane = new T.PlaneGeometry(1.5, 1.6);
  W3.windows = []; W3.burnHouses = [];
  // furnished ground floor + ceiling, so a look through a window or door shows a lived-in room, not grass
  const woodFloorMat = new T.MeshLambertMaterial({ color: 0x4a3222 }), ceilMat = new T.MeshLambertMaterial({ color: 0x2a1c14, side: T.DoubleSide }), charMat = new T.MeshLambertMaterial({ color: 0x17110e });
  const boxG = new T.BoxGeometry(1, 1, 1);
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
    const op = { dark: o.burn ? .55 : (o.dim || 0) };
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
            if (!o.burn && f > 0 && /Wide/.test(piece) && rnd() < .45) put("WindowShutters_Wide_Round_Open", wx, yy, wz, ry + sr, 1, op);
          }
          if (/Door/.test(piece)) { put("Door_1_Round", wx, yy, wz, ry + sr, 1, op); if (!o.burn) { const [lx2, lz2] = L2W(lx + 1.05, lz + .25); put("Lantern_Wall", lx2, yy + 1.6, lz2, ry + sr, 1, op); W3.fires.push({ x: lx2, y: yy + 2.2, z: lz2, s: .12, kind: "lamp" }); } }
        }
      });
      for (const [a, b] of [[-1, -1], [1, -1], [-1, 1], [1, 1]]) { const [cx, cz] = L2W(a * W / 2, b * D / 2); put(f === 0 || brick ? "Corner_Exterior_Brick" : "Corner_Exterior_Wood", cx, yy, cz, ry + Math.atan2(a, b) - Math.PI / 4, 1, op); }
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
        W3.burnHouses.push({ x, z, y0, top, rt, ridge: pts, W, D }); }
      for (let i = 0; i < 3; i++) { const [px, pz] = L2W((i - 1) * W * .3, (rnd() - .5) * D * .3); W3.fires.push({ x: px, y: rt - .6 - rnd() * .8, z: pz, s: 1.1 + rnd() * .7, smoke: 1, kind: "big", light: i === 1 }); }
      const [dx, dz] = L2W(0, D / 2 + .6); W3.fires.push({ x: dx, y: y0 + .2, z: dz, s: .8, kind: "fire", smoke: .5 });
      for (let i = 0; i < 4; i++) { const [px, pz] = L2W((rnd() - .5) * W, D / 2 + 1 + rnd() * 1.5); put(["Prop_Brick1", "Prop_Brick2", "Prop_Brick3", "Vase_Rubble_Medium"][i], px, null, pz, rnd() * 6, 1, op); }
      { const [px, pz] = L2W(-W / 2 + .5, D / 2 + 1.2); put("Roof_Support2", px, null, pz, rnd() * 6, 1, { dark: .4, rz: 1.2 }); }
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
  function signpost(id) {
    const b = W3.BR[id]; if (!b.alt) return; const s = b.len - 9, q = at(b, s, [0, 0, 0]), t = tan(b, s), nx = -t[1], nz = t[0];
    const x = q[0] - nx * 2.6, z = q[2] - nz * 2.6, y = groundH(x, z);
    putMesh(new T.BoxGeometry(.16, 2.6, .16), W3.woodMat, new T.Matrix4().makeTranslation(x, y + 1.3, z));
    const other = b.next.find((n) => n !== b.alt.id); const ways = [[b.alt.id, b.alt.side], [other, -b.alt.side]];
    ways.forEach(([nid, side], k) => { const nb = W3.BR[nid]; const p2 = at(nb, Math.min(14, nb.len * .5), [0, 0, 0]); const ang = Math.atan2(p2[0] - x, p2[2] - z);
      const M = new T.Matrix4().compose(new T.Vector3(x, y + 2.1 - k * .42, z), new T.Quaternion().setFromAxisAngle(UP, ang + Math.PI / 2), new T.Vector3(1, 1, 1)).multiply(new T.Matrix4().makeTranslation(.55, 0, 0));
      putMesh(new T.BoxGeometry(1.25, .3, .06), W3.signMat, M); });
    if (b.loop) return;
    W3.fires.push({ x, y: y + 2.7, z, s: .1, kind: "lamp" });
  }
  // ---------- level dressing ----------
  function dress() {
    W3.woodMat = new T.MeshLambertMaterial({ color: 0x4a3626 }); W3.signMat = new T.MeshLambertMaterial({ color: 0x7a5a38 });
    for (const id of ["road", "chapel"]) signpost(id);
    const N = (x, z) => nearest(x, z);
    const row = [[8, 4, 2, 0], [20, 4, 2, 1], [32, 3, 3, 0], [45, 4, 2, 1], [58, 3, 2, 0], [70, 4, 2, 1]];
    for (const [x, w, fl, burn] of row) house(x, -11, 0, 1, w, 4, fl, { burn, tag: "row" + x });
    house(86, -13, 0, 1, 4, 6, 3, { style: "brick", tag: "podesta" });
    for (const [z, burn, fl] of [[-40, 0, 2], [-52, 1, 2], [-64, 0, 3], [-76, 1, 2], [-88, 1, 2]]) house(1, z, 1, 0, 4, 4, fl, { burn, tag: "lane" + z });
    for (const [z, burn] of [[-46, 1], [-70, 0], [-94, 1]]) house(-14, z, 1, 0, 4, 5, 3, { burn, style: burn ? "" : "brick", tag: "lane2" + z, deco: false });
    for (const [x, z, n, r] of [[9, -46, "Stall_Empty", Math.PI / 2], [9, -58, "Stall_Cart_Empty", Math.PI / 2], [9.5, -70, "Anvil_Log", 0], [10, -71.5, "Workbench", Math.PI / 2], [9.5, -82, "WeaponStand", Math.PI / 2], [9, -34, "Table_Large", Math.PI / 2]]) put(n, x, null, z, r);
    for (const z of [-44, -56, -66, -80, -92]) { put("Barrel", 9.6, null, z + rnd() * 2, rnd() * 6); put("Crate_Wooden", 10, null, z + 3, rnd() * 6); }
    put("Cauldron", 9.5, null, -73.5); W3.fires.push({ x: 9.5, y: groundH(9.5, -73.5) + .7, z: -73.5, s: .5, kind: "fire", smoke: .3 });
    for (let x = 4; x < 90; x += 4.2) { if (rnd() < .7) put("Prop_WoodenFence_Single", x, null, 3.4, 0, 1, { dark: .8 }); }
    put("Prop_Wagon", 26, null, -4.2, Math.PI / 2 + .2, 1, { dark: .5 }); W3.fires.push({ x: 26, y: 1.3, z: -4.2, s: .9, kind: "fire", smoke: .8, light: 1 });
    put("Prop_Wagon", 78, null, -27, 1.4, 1);
    for (let i = 0; i < 14; i++) { const x = 6 + rnd() * 84; put(["Barrel", "Crate_Wooden", "Bucket_Wooden_1", "Bag", "Pot_1", "Vase_2"][i % 6], x, null, -4 - rnd() * 1.5, rnd() * 6); }
    for (let i = 0; i < 8; i++) put(["Bench", "Barrel_Apples", "Stool", "Chair_1"][i % 4], 63 + rnd() * 30, null, -30 - rnd(), rnd() * 6);
    cross(5, -3.6, 2.6); put("CandleStick_Stand", 6.2, null, -3.4); W3.fires.push({ x: 6.2, y: groundH(6.2, -3.4) + 1.35, z: -3.4, s: .1, kind: "candle" });
    for (let x = 28; x <= 44; x += 5.5) for (let z = -42; z >= -84; z -= 6) { const xx = x + (rnd() - .5) * 2, zz = z + (rnd() - .5) * 2; if (free(xx, zz, 1.5, 7)) put(["CommonTree_1", "CommonTree_2", "CommonTree_5"][Math.floor(rnd() * 3)], xx, null, zz, rnd() * 6, .65 + rnd() * .2); }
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
    { const x = -4, z = -376; cross(x, z, 5.5, null, 1.15); cross(x - 4, z + 2, 4, null, .9); cross(x + 4, z + 2, 4, null, .9); }
      for (let i = 0; i < 1800; i++) { const x = TB_rand("x"), z = TB_rand("z"), q = N(x, z); if (q.d < 22) continue;
      const ridge = x < -20 && z < -170 && z > -320;
      if (q.d < 38) { if (rnd() < .45 && free(x, z, 2.5, 10, 4)) put(ridge ? ["DeadTree_1", "DeadTree_2", "DeadTree_3"][i % 3] : ["Pine_1", "Pine_2", "CommonTree_3", "CommonTree_4"][i % 4], x, null, z, rnd() * 6, .9 + rnd() * .6, { dark: .8 }); }
      else if (free(x, z, 2, 10, 4)) farTree(x, z, 1.4 + rnd() * 1.2, ridge && rnd() < .7); }
    for (let i = 0; i < 3000; i++) {
      const q0 = W3.samples[Math.floor(rnd() * W3.samples.length)]; const side = rnd() < .5 ? -1 : 1, d = 2.6 + rnd() * 16, x = q0.x + q0.nx * d * side + (rnd() - .5) * 2, z = q0.z + q0.nz * d * side + (rnd() - .5) * 2;
      const camSide = side > 0, sc = camSide ? .5 + rnd() * .3 : .8 + rnd() * .5, h = camSide ? 1 : 1.6;
      if (!free(x, z, .4, h * sc, 2.5)) continue;
      const near = W3.scorch.some((f) => Math.hypot(x - f[0], z - f[1]) < f[2]);
      const pick = near ? ["Pebble_Round_1", "Prop_Brick4", "Pebble_Round_2", "Grass_Wispy_Tall"] : (camSide ? ["Grass_Common_Short", "Grass_Common_Short", "Clover_1", "Pebble_Round_3", "Plant_7", "Grass_Wispy_Tall"] : ["Grass_Common_Short", "Grass_Common_Tall", "Grass_Wispy_Tall", "Bush_Common", "Flower_3_Group", "Plant_1", "Bush_Common_Flowers", "Clover_1"]);
      put(pick[Math.floor(rnd() * pick.length)], x, null, z, rnd() * 6.28, sc, { ns: 1, dark: near ? .45 : .85 });
    }
  }
  function TB_rand(a) { return a === "x" ? TB.x0 + 10 + rnd() * (TB.x1 - TB.x0 - 20) : TB.z0 + 10 + rnd() * (TB.z1 - TB.z0 - 20); }

  W3.build = function (scene, gltf, manifest) {
    W3.MAN = manifest; W3.scorch = [];
    buildPaths(); prepTemplates(gltf);
    // dressing needs heights; build a provisional terrain first (scorch colours are applied after dressing)
    buildTerrainHeights();
    dress();
    buildTerrain(scene); buildPathStrips(scene); buildSky(scene); flush(scene);
  };
  function buildTerrainHeights() { const s = W3.scorch; W3.scorch = []; const fake = { add() {} }; buildTerrain({ add() {} }); W3.scorch = s; }
  window.W3 = W3;
})();
