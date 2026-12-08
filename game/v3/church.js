// MERCY 2.5D — the village church of St Lucy at Valcorvo (Prologue: "The Vigil").
// A Romanesque nave in cut-away, built physically: worn stone flags, ashlar columns with cushion capitals and Attic
// bases, round arches of real voussoirs, plastered walls carrying frescoes (photographs of Giotto's Assisi cycle and
// Cavallini's Roman work, weathered onto the plaster), an open timber king-post roof, a raised chancel and apse with a
// half-dome (Cavallini's Christ in glory) over a stone altar with a painted antependium and a dossal (Meliore, 1271).
// The painted cross (Cimabue's Arezzo crucifix, c.1270) is a real cut wooden panel, gilded at its edges, hung on chains
// in the triumphal arch. Our Lady's side altar carries Coppo di Marcovaldo's Madonna del Bordone in a gabled frame.
// No pews; no altar tabernacle: the Sacrament is reserved in a wall aumbry with its lamp. All art is Public Domain,
// all surface textures CC0 (Poly Haven) — see game/CREDITS.md, "Art & 3D".
(function () {
  "use strict";
  const T = THREE, G = () => window.V3API, X = () => window.V3S, ST = () => window.STORY;
  const clamp = (v, a, b) => Math.max(a, Math.min(b, v)), lerp = (a, b, t) => a + (b - a) * t, sstep = (a, b, x) => { const t = clamp((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t); };
  const CX = 0, CZ = 160, LEN = 29.6; // nave axis runs +x from the west door (s=0) to the chancel step
  const CH = window.CHURCH = { CX, CZ, LEN, flags: {}, cands: [], fires: [], shafts: [], panes: [], rays: 0, raysT: 0, dark: 0, darkT: 0, yaw: 0, yawT: null, doorK: 0, doorT: 0 };
  const P = (x, y, z) => new T.Vector3(CX + x, y, CZ + z);
  const MOB = () => !!window.V3MOBILE;

  // =====================================================================================================================
  // CUTAWAY — see-through near walls, reusable for any building or level (window.CUTAWAY).
  //   const h = CUTAWAY.add(meshesOrGroups, opts)   materials of every mesh inside are cloned once and patched
  //     opts.ghost      (.16)  opacity the whole set keeps while cut away (0 = gone, 1 = solid; the wall still "reads")
  //     opts.radius     (2.4)  radius in world metres of the fully clear circle round the target (Elias)
  //     opts.soft       (1.6)  width in metres of that circle's soft rim
  //     opts.solidBelow (-1e9) world height below which the surface stays solid (pair it with a capped low stub so the
  //                            player sees the wall's thickness where it has been "cut")
  //     opts.edge       (0x1c140e or null) colour of a thin darker ring just outside the clear circle (the cut section)
  //     opts.order      (20)   renderOrder while cut (cut walls are the frontmost layer, so sorting is trivial)
  //   h.amtT = 1 / 0 (or h.set(on)): eases between an ordinary solid building (0) and the cut-away view (1)
  //   CUTAWAY.update(dt, camera, target, renderer)  once per frame before rendering; target = world Vector3 (his chest)
  // How: onBeforeCompile appends a mask to the fragment shader — a screen-space circle round the projected target,
  // sized from its view depth so the radius is in metres — that scales the fragment alpha; PBR shading is untouched.
  // While cut, materials are transparent with depthWrite off; at amt 0 they return to opaque (no cost when outside).
  // Shadows are unaffected (the depth pass ignores the mask): a cut wall still shades the room like the real wall.
  // =====================================================================================================================
  const CUTAWAY = window.CUTAWAY = window.CUTAWAY || (function () {
    const sets = [], _v = new T.Vector3(), _s = new T.Vector2();
    function patch(m0, U) { const m = m0.clone(); m.userData.cutU = U; const prev = m0.onBeforeCompile;
      m.onBeforeCompile = function (sh, r) { if (prev) prev.call(this, sh, r); Object.assign(sh.uniforms, U);
        sh.vertexShader = "varying vec3 vCutW;\n" + sh.vertexShader.replace("#include <project_vertex>", "#include <project_vertex>\n vCutW = (modelMatrix * vec4(transformed, 1.0)).xyz;");
        sh.fragmentShader = "varying vec3 vCutW; uniform vec2 uCutC; uniform float uCutR, uCutS, uCutAmt, uCutGhost, uCutSolid, uCutEdgeK; uniform vec3 uCutEdge;\n" +
          sh.fragmentShader.replace("#include <dithering_fragment>", "#include <dithering_fragment>\n {" +
          " float cd = distance(gl_FragCoord.xy, uCutC); float hole = 1.0 - smoothstep(uCutR, uCutR + uCutS, cd);" +
          " float keep = mix(1.0, uCutGhost * (1.0 - hole), uCutAmt);" +
          " float rim = smoothstep(uCutR + uCutS * .55, uCutR + uCutS * .8, cd) * (1.0 - smoothstep(uCutR + uCutS * .9, uCutR + uCutS * 1.25, cd)) * uCutEdgeK * uCutAmt;" +
          " gl_FragColor.rgb = mix(gl_FragColor.rgb, uCutEdge, rim * .8); keep = max(keep, rim * .7);" +
          " if (vCutW.y < uCutSolid) keep = 1.0; gl_FragColor.a *= keep; if (gl_FragColor.a < .003) discard; }"); };
      m.customProgramCacheKey = () => "cutaway|" + (m0.customProgramCacheKey ? m0.customProgramCacheKey() : m0.type);
      return m; }
    function add(list, o = {}) { const U = { uCutC: { value: new T.Vector2(-9999, -9999) }, uCutR: { value: 0 }, uCutS: { value: 1 }, uCutAmt: { value: 0 },
        uCutGhost: { value: o.ghost != null ? o.ghost : .16 }, uCutSolid: { value: o.solidBelow != null ? o.solidBelow : -1e9 },
        uCutEdge: { value: new T.Color(o.edge === undefined ? 0x1c140e : (o.edge || 0)) }, uCutEdgeK: { value: o.edge === null ? 0 : 1 } };
      const h = { U, mats: [], meshes: [], amt: 0, amtT: 0, radius: o.radius || 2.4, soft: o.soft || 1.6, order: o.order || 20, set(on) { this.amtT = on ? 1 : 0; } }, cache = new Map();
      for (const it of [].concat(list)) it.traverse((ms) => { if (!ms.isMesh) return; const one = !Array.isArray(ms.material);
        const out = (one ? [ms.material] : ms.material).map((m0) => { if (!cache.has(m0)) { const m = patch(m0, U); cache.set(m0, m); h.mats.push(m); } return cache.get(m0); });
        ms.material = one ? out[0] : out; ms.userData.cutOrder = ms.renderOrder; h.meshes.push(ms); });
      sets.push(h); return h; }
    function update(dt, cam, target, R) { if (!cam || !target) return; R.getDrawingBufferSize(_s);
      _v.copy(target).applyMatrix4(cam.matrixWorldInverse); const depth = Math.max(.5, -_v.z), f = _s.y / 2 / Math.tan(cam.fov * Math.PI / 360);
      _v.copy(target).project(cam); const cx = (_v.x * .5 + .5) * _s.x, cy = (_v.y * .5 + .5) * _s.y;
      for (const h of sets) { h.amt += (h.amtT - h.amt) * (1 - Math.exp(-dt * 3)); if (Math.abs(h.amt - h.amtT) < .002) h.amt = h.amtT;
        const U = h.U; U.uCutAmt.value = h.amt; U.uCutC.value.set(cx, cy); U.uCutR.value = h.radius * f / depth; U.uCutS.value = h.soft * f / depth;
        const cut = h.amt > .001; if (cut !== h.cut) { h.cut = cut; for (const m of h.mats) { m.transparent = cut; m.depthWrite = !cut; m.needsUpdate = true; } for (const ms of h.meshes) ms.renderOrder = cut ? h.order : ms.userData.cutOrder; } } }
    return { add, update, sets };
  })();

  // ---------------- textures (static files under v3/art/church; each file is loaded once and shared) ----------------
  const ART = "v3/art/church/", TL = new T.TextureLoader(), TXC = {};
  function tx(n, srgb) { const id = n + (srgb ? "|s" : ""); if (TXC[id]) return TXC[id]; const t = TL.load(ART + n + ".jpg"); t.wrapS = t.wrapT = T.RepeatWrapping; t.anisotropy = MOB() ? 2 : 8; t.colorSpace = srgb ? T.SRGBColorSpace : T.NoColorSpace; return (TXC[id] = t); }
  const IMC = {}; const img = (n) => IMC[n] || (IMC[n] = new Promise((res) => { const im = new Image(); im.onload = () => res(im); im.onerror = () => res(null); im.src = ART + n + ".jpg"; }));
  function ctex(w, h, draw) { const c = document.createElement("canvas"); c.width = w; c.height = h; const g = c.getContext("2d"); draw(g, w, h); const t = new T.CanvasTexture(c); t.colorSpace = T.SRGBColorSpace; t.anisotropy = MOB() ? 2 : 8; return t; }
  // a candle-lit interior for gold and iron to reflect (three PMREM-filters a cube texture used as envMap)
  let ENVC = null;
  function envMap() { if (ENVC) return ENVC; const faces = [];
    for (let i = 0; i < 6; i++) { const c = document.createElement("canvas"); c.width = c.height = 32; const g = c.getContext("2d");
      if (i === 2) { g.fillStyle = "#3a2a20"; g.fillRect(0, 0, 32, 32); } else if (i === 3) { g.fillStyle = "#1a120c"; g.fillRect(0, 0, 32, 32); }
      else { const gr = g.createLinearGradient(0, 0, 0, 32); gr.addColorStop(0, "#2a2018"); gr.addColorStop(.45, "#6a4a30"); gr.addColorStop(.55, i % 2 ? "#ffcf80" : "#c88a48"); gr.addColorStop(.65, "#4a3020"); gr.addColorStop(1, "#1a120c"); g.fillStyle = gr; g.fillRect(0, 0, 32, 32);
        g.fillStyle = "rgba(255,220,150,.9)"; for (let k = 0; k < 3; k++) { g.beginPath(); g.arc(6 + k * 10, 15, 1.6, 0, 7); g.fill(); } }
      faces.push(c); }
    ENVC = new T.CubeTexture(faces); ENVC.colorSpace = T.SRGBColorSpace; ENVC.needsUpdate = true; return ENVC; }
  // PBR surface from a CC0 set: <k>_c (albedo), <k>_n (normal), <k>_arm (R=AO, G=roughness, B=metalness)
  function pbr(k, o = {}) { const arm = tx(k + "_arm"); return new T.MeshStandardMaterial(Object.assign({ map: tx(k + "_c", 1), normalMap: tx(k + "_n"), roughnessMap: arm, aoMap: arm, aoMapIntensity: .9, roughness: 1, metalness: 0 }, o)); }
  // a painted panel: the photograph as albedo, and a gold-leaf mask (<n>_mr: G=roughness, B=metalness) so the gold glints
  function artMat(n, o = {}) { const mr = tx(n + "_mr"); return new T.MeshStandardMaterial(Object.assign({ map: tx(n, 1), roughnessMap: mr, metalnessMap: mr, roughness: 1, metalness: 1, envMap: envMap(), envMapIntensity: 1.1 }, o)); }
  function frescoMat(n) { const t = tx(n, 1); t.wrapS = t.wrapT = T.ClampToEdgeWrapping; return new T.MeshStandardMaterial({ map: t, normalMap: tx("plaster_n"), normalScale: new T.Vector2(.6, .6), roughness: .93, metalness: 0, polygonOffset: true, polygonOffsetFactor: -2 }); }
  function uvS(geo, su, sv, ou = 0, ov = 0) { const uv = geo.attributes.uv; for (let i = 0; i < uv.count; i++) uv.setXY(i, uv.getX(i) * su + ou, uv.getY(i) * sv + ov); uv.needsUpdate = true; return geo; }

  // ---------------- geometry helpers ----------------
  let root = null, env = null;
  function mesh(geo, mat, x, y, z, o = {}) { const m = new T.Mesh(geo, mat); m.position.set(CX + x, y, CZ + z); if (o.ry) m.rotation.y = o.ry; if (o.rx) m.rotation.x = o.rx; if (o.rz) m.rotation.z = o.rz; m.castShadow = o.cast !== false; m.receiveShadow = true; (o.parent || root).add(m); return m; }
  const box = (w, h, d, mat, x, y, z, o) => mesh(new T.BoxGeometry(w, h, d), mat, x, y, z, o);
  // a box whose UVs are in metres (so tiled PBR sets keep their real scale on beams, slabs and steps)
  function mbox(w, h, d, mat, x, y, z, o = {}, tile = 2) { const g = new T.BoxGeometry(w, h, d); const uv = g.attributes.uv, n = g.attributes.normal;
    for (let i = 0; i < uv.count; i++) { const ax = Math.abs(n.getX(i)), ay = Math.abs(n.getY(i)); const [a, b] = ax > .5 ? [d, h] : ay > .5 ? [w, d] : [w, h]; uv.setXY(i, uv.getX(i) * a / tile + (o.ou || 0), uv.getY(i) * b / tile + (o.ov || 0)); }
    return mesh(g, mat, x, y, z, o); }
  function archHole(sh, cx, y0, y1, r) { const p = new T.Path(); p.moveTo(cx - r, y0); p.lineTo(cx + r, y0); p.lineTo(cx + r, y1); p.absarc(cx, y1, r, 0, Math.PI, false); p.lineTo(cx - r, y0); sh.holes.push(p); }
  function kit(name, x, y, z, ry = 0, s = 1, mat) { const src = env && env.scene.getObjectByName(name); if (!src) return null; const o = src.clone(true); o.position.set(CX + x, y, CZ + z); o.rotation.set(0, ry, 0); o.scale.setScalar(s);
    o.traverse((m) => { if (!m.isMesh) return; m.material = mat || new T.MeshStandardMaterial({ color: m.material.color ? m.material.color.getHex() : 0xffffff, map: m.material.map || null, roughness: .8 }); m.castShadow = true; m.receiveShadow = true; }); root.add(o); return o; }
  // voussoirs: a ring of cut stones round an arch (cx,cy in the plane of the wall; the ring lies in local XY)
  function voussoirs(parent, cx, cy, r0, r1, n, depth, mat, matB) { const geos = [[], []];
    for (let k = 0; k < n; k++) { const a0 = Math.PI - k / n * Math.PI - .006, a1 = Math.PI - (k + 1) / n * Math.PI + .006; const s = new T.Shape();
      s.moveTo(cx + Math.cos(a0) * r0, cy + Math.sin(a0) * r0); s.lineTo(cx + Math.cos(a0) * r1, cy + Math.sin(a0) * r1); s.lineTo(cx + Math.cos(a1) * r1, cy + Math.sin(a1) * r1); s.lineTo(cx + Math.cos(a1) * r0, cy + Math.sin(a1) * r0); s.closePath();
      const g = new T.ExtrudeGeometry(s, { depth, bevelEnabled: true, bevelThickness: .015, bevelSize: .015, bevelSegments: 1, curveSegments: 1 }); uvS(g, .5, .5, Math.random(), Math.random()); geos[k % 2].push(g); }
    for (let i = 0; i < 2; i++) { const m = new T.Mesh(mergeG(geos[i]), i && matB ? matB : mat); m.castShadow = true; m.receiveShadow = true; parent.add(m); } }
  // merge non-indexed geometries (position/normal/uv) into one draw call
  function mergeG(list) { let n = 0; for (const g of list) n += g.attributes.position.count; const out = new T.BufferGeometry();
    for (const [k, sz] of [["position", 3], ["normal", 3], ["uv", 2]]) { const a = new Float32Array(n * sz); let o = 0; for (const g of list) { const src = (g.index ? g.toNonIndexed() : g).attributes[k]; a.set(src.array, o); o += src.array.length; } out.setAttribute(k, new T.BufferAttribute(a, sz)); }
    for (const g of list) g.dispose(); out.computeBoundingSphere(); return out; }
  // a Romanesque column: square plinth, Attic base (torus-scotia-torus), a slightly swelling shaft, astragal, cushion capital, abacus
  let COLG = null;
  function columnGeos() { if (COLG) return COLG; const prof = [[0, .25], [.44, .25], [.46, .3], [.44, .36], [.39, .38], [.37, .42], [.41, .46], [.39, .5], [.34, .52], [.335, .7], [.33, 1.9], [.315, 3.0], [.35, 3.03], [.355, 3.07], [.32, 3.1], [0, 3.1]];
    const shaft = new T.LatheGeometry(prof.map(([r, y]) => new T.Vector2(r, y)), 28); uvS(shaft, 2, 1.6);
    const cap = new T.BoxGeometry(.9, .4, .9, 10, 6, 10); const p = cap.attributes.position;
    for (let i = 0; i < p.count; i++) { const x = p.getX(i), y = p.getY(i), z = p.getZ(i), t = (y + .2) / .4, sq = Math.max(Math.abs(x), Math.abs(z)) || 1e-4, len = Math.hypot(x, z) || 1e-4;
      const cx = x / len * .33 * sq / .45, cz = z / len * .33 * sq / .45, k = 1 - Math.pow(clamp(1 - t, 0, 1), 2.2); p.setXYZ(i, lerp(cx, x, k), y, lerp(cz, z, k)); }
    cap.computeVertexNormals(); cap.translate(0, 3.3, 0); uvS(cap, .5, .5, .2, .1);
    const plinth = new T.BoxGeometry(.96, .25, .96); plinth.translate(0, .125, 0); uvS(plinth, .5, .3);
    const abacus = new T.BoxGeometry(1.02, .14, 1.02); abacus.translate(0, 3.57, 0); uvS(abacus, .5, .2, .3, .6);
    return (COLG = { shaft, cap, plinth, abacus }); }
  function column(x, z, mat, capMat) { const c = columnGeos(); for (const [g, m] of [[c.plinth, mat], [c.shaft, mat], [c.cap, capMat], [c.abacus, capMat]]) mesh(g, m, x, 0, z); }
  // a wax candle with drips (shared geometry), a shader flame and a light source the game's light pool can pick up
  let WAXG = null;
  function waxGeo() { if (WAXG) return WAXG; const g = new T.CylinderGeometry(.03, .034, 1, 10, 4, false); g.translate(0, .5, 0); const p = g.attributes.position;
    for (let i = 0; i < p.count; i++) { const y = p.getY(i); if (y > .99) p.setY(i, .96 + Math.sin(p.getX(i) * 90 + p.getZ(i) * 70) * .03); }
    g.computeVertexNormals(); const drip = new T.CapsuleGeometry(.009, .2, 3, 6); return (WAXG = { g, drip }); }
  function candle(x, y, z, kind = "candle", lit = 1, h = .3) {
    const W = waxGeo(), wax = mesh(W.g, CH.M.wax, x, y, z, { cast: false }); wax.scale.y = h; const fy = y + h + .05;
    if (h > .08) for (let k = 0; k < 2; k++) { const d = new T.Mesh(W.drip, CH.M.wax); const a = Math.random() * 6.28; d.position.set(Math.cos(a) * .031, .82 - k * .3, Math.sin(a) * .031); d.scale.set(1, (.04 + Math.random() * .05) / .22 / h, 1); wax.add(d); }
    const f = { x: CX + x, y: fy + .05, z: CZ + z, s: .1, kind: lit ? kind : "out", k0: kind };
    const flame = window.FX && FX.flame ? FX.flame(CX + x, fy, CZ + z, kind === "lamp" ? .08 : .06, kind === "lamp" ? .17 : .14, 1.2, { cull: 40, on: lit }) : null;
    const c = { f, flame, x, y: fy, z, wax }; CH.cands.push(c); return c; } // fires join W3.fires on the first update (after game.js registerFlames, which would double them)
  CH.light = function (c, on = 1) { c.f.kind = on ? c.f.k0 : "out"; if (c.flame) c.flame.on = on ? 1 : 0; if (!on && window.FX) FX.puff(CX + c.x, c.y + .1, CZ + c.z, { s: .25, life: 2.2, vy: .5, c0: [.4, .4, .42], c1: [.5, .5, .52], a: .5 }); else if (window.FX) FX.holy(CX + c.x, c.y, CZ + c.z, 8, .6); };
  // iron chain: instanced oval links from a to b (world-relative coords)
  function chain(a, b, linkL = .07) { const d = b.clone().sub(a), L = d.length(), n = Math.max(2, Math.round(L / linkL)); const geo = new T.TorusGeometry(.024, .006, 4, 8); geo.scale(1, 1.6, 1);
    const im = new T.InstancedMesh(geo, CH.M.ironD, n); const q0 = new T.Quaternion().setFromUnitVectors(new T.Vector3(0, 1, 0), d.clone().normalize()), q90 = new T.Quaternion().setFromAxisAngle(new T.Vector3(0, 1, 0), Math.PI / 2), m4 = new T.Matrix4();
    for (let i = 0; i < n; i++) { const p = a.clone().addScaledVector(d, (i + .5) / n); const q = i % 2 ? q0.clone().multiply(q90) : q0; m4.compose(new T.Vector3(CX + p.x, p.y, CZ + p.z), q, new T.Vector3(1, 1, 1)); im.setMatrixAt(i, m4); }
    im.castShadow = true; root.add(im); return im; }

  // ---------------- the sacred panels ----------------
  // outlines traced from the photographs (normalised: x right, y down), simplified Douglas-Peucker
  const CROSS_O = [0.493,0.000,0.509,0.001,0.532,0.008,0.547,0.018,0.557,0.032,0.562,0.045,0.562,0.059,0.559,0.071,0.552,0.083,0.545,0.089,0.546,0.091,0.625,0.091,0.628,0.093,0.631,0.195,0.627,0.198,0.570,0.196,0.568,0.199,0.569,0.312,0.572,0.315,0.629,0.316,0.842,0.316,0.845,0.313,0.843,0.291,0.846,0.289,0.971,0.287,0.974,0.289,0.976,0.295,0.979,0.411,0.979,0.448,0.976,0.452,0.848,0.452,0.844,0.448,0.845,0.426,0.843,0.424,0.684,0.423,0.682,0.425,0.681,0.697,0.683,0.793,0.682,0.795,0.679,0.797,0.573,0.799,0.568,0.801,0.568,0.824,0.571,0.831,0.605,0.830,0.608,0.833,0.606,0.936,0.603,0.939,0.570,0.939,0.568,0.940,0.568,0.998,0.565,1.000,0.434,0.999,0.432,0.997,0.433,0.941,0.430,0.939,0.395,0.939,0.393,0.938,0.395,0.833,0.397,0.831,0.428,0.831,0.432,0.829,0.433,0.801,0.430,0.799,0.322,0.800,0.320,0.798,0.323,0.562,0.321,0.426,0.319,0.424,0.304,0.424,0.156,0.423,0.153,0.426,0.155,0.451,0.153,0.453,0.025,0.452,0.021,0.450,0.020,0.447,0.021,0.294,0.022,0.289,0.025,0.286,0.153,0.286,0.157,0.288,0.159,0.293,0.159,0.313,0.162,0.315,0.339,0.317,0.378,0.316,0.380,0.315,0.382,0.301,0.394,0.279,0.407,0.266,0.432,0.253,0.433,0.209,0.432,0.199,0.430,0.197,0.376,0.199,0.371,0.195,0.370,0.096,0.374,0.093,0.454,0.091,0.455,0.089,0.443,0.076,0.436,0.061,0.436,0.045,0.439,0.036,0.445,0.025,0.457,0.013,0.475,0.004];
  const CROSS_I = [0.495,0.008,0.511,0.010,0.527,0.016,0.539,0.025,0.550,0.041,0.554,0.052,0.553,0.057,0.547,0.070,0.536,0.082,0.537,0.098,0.606,0.098,0.618,0.098,0.620,0.100,0.621,0.190,0.562,0.189,0.559,0.192,0.561,0.319,0.564,0.322,0.620,0.323,0.850,0.323,0.853,0.320,0.853,0.296,0.855,0.295,0.964,0.295,0.967,0.302,0.970,0.418,0.970,0.442,0.967,0.445,0.856,0.445,0.853,0.442,0.854,0.419,0.851,0.417,0.676,0.417,0.674,0.418,0.673,0.704,0.674,0.788,0.670,0.790,0.565,0.792,0.559,0.795,0.561,0.836,0.562,0.838,0.599,0.839,0.597,0.929,0.595,0.932,0.561,0.932,0.559,0.933,0.560,0.991,0.558,0.992,0.524,0.993,0.444,0.993,0.441,0.991,0.441,0.934,0.439,0.932,0.403,0.933,0.401,0.931,0.403,0.840,0.405,0.838,0.436,0.838,0.441,0.836,0.441,0.794,0.439,0.792,0.330,0.792,0.329,0.791,0.331,0.569,0.330,0.419,0.328,0.417,0.312,0.417,0.147,0.416,0.145,0.419,0.145,0.445,0.045,0.445,0.031,0.444,0.029,0.442,0.030,0.295,0.033,0.292,0.145,0.293,0.148,0.295,0.150,0.300,0.150,0.320,0.153,0.322,0.347,0.324,0.386,0.323,0.388,0.322,0.390,0.308,0.402,0.286,0.416,0.273,0.441,0.260,0.441,0.202,0.441,0.192,0.438,0.190,0.382,0.191,0.380,0.189,0.378,0.103,0.382,0.100,0.462,0.098,0.464,0.096,0.464,0.082,0.452,0.069,0.445,0.055,0.447,0.043,0.453,0.032,0.465,0.020,0.483,0.011];
  const DOSSAL_O = [0, 1, 1, 1, 1, .275, .62, .275, .498, .001, .377, .275, 0, .275];
  const toShape = (a, Path = T.Shape) => { const s = new Path(); for (let i = 0; i < a.length; i += 2) { const x = a[i], y = 1 - a[i + 1]; i ? s.lineTo(x, y) : s.moveTo(x, y); } s.closePath(); return s; };
  // a real panel: aged wooden board cut to the outline, the painting on its face (UV = the outline coordinates), a raised
  // gilded moulding just inside the edge, gilt edges. Returns a group centred on the panel, face toward +z.
  function panel3D(o) { const g = new T.Group(), W = o.W, H = o.H, sx = W, sy = H; const out = toShape(o.outer);
    const body = new T.ExtrudeGeometry(out, { depth: o.depth, bevelEnabled: false, curveSegments: 6 }); body.translate(-.5, -.5, -o.depth); body.scale(sx, sy, 1); uvS(body, W * .8, H * .8);
    const bm = new T.Mesh(body, [CH.M.panelBack, CH.M.gilt]); bm.castShadow = true; bm.receiveShadow = true; g.add(bm);
    const face = new T.ShapeGeometry(out, 6); face.translate(-.5, -.5, .001); face.scale(sx, sy, 1); const fm = new T.Mesh(face, o.mat); fm.receiveShadow = true; g.add(fm);
    if (o.inner) { const ring = toShape(o.outer); ring.holes.push(toShape(o.inner, T.Path)); const rg = new T.ExtrudeGeometry(ring, { depth: o.frame || .03, bevelEnabled: true, bevelThickness: .008, bevelSize: .004, bevelSegments: 2, curveSegments: 6 });
      rg.translate(-.5, -.5, 0); rg.scale(sx, sy, 1); const rm = new T.Mesh(rg, CH.M.gilt); rm.castShadow = true; g.add(rm); }
    return g; }

  // ---------------- build ----------------
  CH.build = function (scene, gltf) {
    env = gltf; root = new T.Group(); root.name = "church"; scene.add(root);
    // poses that must override the animation mixers: applied after every update, just before the frame is drawn
    { const prev = scene.onBeforeRender; scene.onBeforeRender = function () { if (prev) prev.apply(this, arguments); if (!root.visible) return;
      // [anim] the lateral offset beside his father blends in over .8 s (he steps aside instead of snapping)
      if (CH.holdLat != null) { const E = G().E, tn = G().time || 0; let k = Math.min(1, Math.max(0, (tn - (CH._hlT0 || 0)) / .8)); if (CH._hlT1 != null) { k = Math.min(k, 1 - (tn - CH._hlT1) / .8); if (k <= 0) { CH.holdLat = null; CH._hlT1 = null; k = 0; } }
        const kk = k * k * (3 - 2 * k), w = G().wpos({ br: "church", s: E.s, lat: CH.holdLat == null ? 0 : CH.holdLat }); if (kk > 0) { E.g.position.x += (w.x - E.g.position.x) * kk; E.g.position.z += (w.z - E.g.position.z) * kk; } if (CH.holdHand) faceTo(E.g, G().wpos({ br: "church", s: CH.tomas.s - .8, lat: CH.tomas.lat }), 1); E.g.updateMatrixWorld(true); }
      if (CH.holdHand) { handHold(); skel(G().E.g); if (CH.tomas) skel(CH.tomas.m.g); } if (CH.mira && CH.mira.carry && CH.mira.vis) carryPose(CH.mira, CH.mira.carry); }; }
    // the renderer may already have uploaded this frame's bone matrices: push the IK-adjusted ones again
    function skel(g) { const seen = new Set(); g.traverse((o) => { if (o.isSkinnedMesh && !seen.has(o.skeleton)) { seen.add(o.skeleton); o.skeleton.update(); } }); }
    // the path: a straight branch along the nave, outside the valley (it is never linked to the road; the door teleports)
    const n = Math.round(LEN / .25) + 1, st = LEN / (n - 1), Xa = new Float32Array(n), Ya = new Float32Array(n), Za = new Float32Array(n);
    for (let i = 0; i < n; i++) { Xa[i] = CX + i * st; Ya[i] = 0; Za[i] = CZ; }
    W3.BR.church = { id: "church", n, st, len: LEN, X: Xa, Y: Ya, Z: Za, next: [], prev: [], loop: false, name: "The Church of St Lucy", music: "church", interior: 1 };

    const E_ = envMap();
    const M = CH.M = {
      floor: pbr("floor", { color: 0xd8ccbc }), ashlar: pbr("ashlar", { color: 0xe6dccb }), stone: pbr("ashlar", { color: 0xd8cdb8 }), stoneB: pbr("ashlar", { color: 0xb8ab94 }),
      plaster: pbr("rplaster", { color: 0xe8dcc4 }), plasterW: pbr("plaster", { color: 0xe4d6bc }), wood: pbr("wood", { color: 0x9a8070 }), woodD: pbr("wood", { color: 0x6a5446 }), planks: pbr("planks", { color: 0x8a7464 }),
      iron: pbr("iron", { color: 0x5a524c, metalnessMap: tx("iron_arm"), metalness: .9, envMap: E_, envMapIntensity: .6 }), ironD: new T.MeshStandardMaterial({ color: 0x2a2624, roughness: .55, metalness: .85, envMap: E_, envMapIntensity: .7 }),
      gilt: new T.MeshStandardMaterial({ color: 0xd8a848, roughness: .3, metalness: 1, envMap: E_, envMapIntensity: 1.4 }), brass: new T.MeshStandardMaterial({ color: 0xb08a48, roughness: .38, metalness: 1, envMap: E_, envMapIntensity: 1.2 }),
      panelBack: pbr("wood", { color: 0x5a4030 }), wax: new T.MeshStandardMaterial({ color: 0xf0e4c4, roughness: .45, emissive: 0x3a2610, emissiveIntensity: .6 }),
      linen: new T.MeshStandardMaterial({ color: 0xece4d2, roughness: .9, normalMap: tx("plaster_n"), normalScale: new T.Vector2(.3, .3) }), ochre: pbr("plaster", { color: 0x9a4a2c }),
    };
    // floor: worn stone flags, nave and the forecourt outside the west door
    const fl = mesh(uvS(new T.PlaneGeometry(40, 40), 10, 10), M.floor, 18.4, 0, 9.5, { rx: -Math.PI / 2, cast: false });
    mesh(uvS(new T.PlaneGeometry(10, 12), 2.5, 3), pbr("floor", { color: 0x6a5a50 }), -6.5, -.01, -1, { rx: -Math.PI / 2, cast: false });
    // outside the west door: the valley burning, rendered live from the road into a portal (see CH.portal in update)
    { const rt = new T.WebGLRenderTarget(MOB() ? 320 : 640, MOB() ? 200 : 400); rt.texture.colorSpace = T.SRGBColorSpace;
      const pc = new T.PerspectiveCamera(48, 1.6, .5, 600); CH.portal = { rt, cam: pc, t: 9 };
      const glowT = ctex(64, 128, (g, w, h) => { const gr = g.createLinearGradient(0, 0, 0, h); gr.addColorStop(0, "#12060a"); gr.addColorStop(.55, "#6a1c0c"); gr.addColorStop(.85, "#e86a1a"); gr.addColorStop(1, "#ffb050"); g.fillStyle = gr; g.fillRect(0, 0, w, h); });
      CH.portal.glow = glowT;
      // the live view of the valley, with the glow of the burning farms on the horizon and drifting smoke laid over it
      CH.portal.mat = new T.ShaderMaterial({ uniforms: { map: { value: glowT }, glow: { value: glowT }, live: { value: 0 }, t: { value: 0 } }, fog: false, toneMapped: false,
        vertexShader: "varying vec2 vU;void main(){vU=uv;gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}",
        fragmentShader: "uniform sampler2D map,glow;uniform float live,t;varying vec2 vU;float h(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5);}float n(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y);}" +
          "void main(){vec3 g=texture2D(glow,vec2(.5,vU.y)).rgb;vec3 v=texture2D(map,vU).rgb;vec3 c=mix(g,v*1.5+g*.35*smoothstep(.75,.35,vU.y),live);" +
          "float fl=n(vec2(vU.x*9.,t*1.7))*n(vec2(vU.x*23.+3.,t*2.3));c+=vec3(1.,.42,.12)*fl*smoothstep(.62,.38,vU.y)*smoothstep(.2,.4,vU.y)*1.4;" +
          "float sm=n(vU*vec2(4.,3.)+vec2(t*.05,-t*.12))*n(vU*vec2(9.,6.)+vec2(-t*.08,-t*.2));c=mix(c,vec3(.05,.03,.03),sm*smoothstep(.35,.9,vU.y)*.8);gl_FragColor=vec4(c,1.);}" });
      mesh(new T.PlaneGeometry(16, 10), CH.portal.mat, -9, 4.4, -1, { ry: Math.PI / 2, cast: false }); }

    // ---- north arcade wall: round arches of voussoirs on columns, string course, frescoed clerestory ----
    const x0 = -1.6, x1 = 30, top = 9.8, spr = 3.64, piers = [2.4, 6.6, 10.8, 15.0, 19.2, 23.4, 27.6];
    const bays = [[-1.3, 2.0]]; for (let i = 0; i < piers.length - 1; i++) bays.push([piers[i] + .4, piers[i + 1] - .4]);
    const sh = new T.Shape(); sh.moveTo(x0, 0); sh.lineTo(-1.3, 0); sh.lineTo(-1.3, spr);
    bays.forEach(([a, b], i) => { if (i) sh.lineTo(a, spr); sh.absarc((a + b) / 2, spr, (b - a) / 2, Math.PI, 0, true); });
    sh.lineTo(28.0, spr); sh.lineTo(28.0, 0); sh.lineTo(x1, 0); sh.lineTo(x1, top); sh.lineTo(x0, top); sh.lineTo(x0, 0);
    const clere = bays.map(([a, b]) => (a + b) / 2); for (const c of clere) archHole(sh, c, 6.9, 8.25, .34);
    const arcGeo = uvS(new T.ExtrudeGeometry(sh, { depth: .8, bevelEnabled: false, curveSegments: 24 }), 1 / 3, 1 / 3);
    mesh(arcGeo, [M.plaster, M.ashlar], 0, 0, -4.2);
    const vg = new T.Group(); vg.position.set(CX, 0, CZ - 4.23); root.add(vg);
    bays.forEach(([a, b]) => voussoirs(vg, (a + b) / 2, spr, (b - a) / 2, (b - a) / 2 + .42, 15, .86, M.stone, M.stoneB));
    for (const p of piers) column(p, -3.8, M.ashlar, M.stone);
    mbox(31.8, .2, .16, M.stone, 14.2, 5.95, -3.36); mbox(31.8, .12, .1, M.stoneB, 14.2, 5.8, -3.36); // string course
    mbox(31.8, .28, .2, M.stone, 14.2, top - .14, -3.34); // wall plate cornice
    // clerestory frescoes between the windows: Giotto's Legend of St Francis (Assisi, Upper Church, c.1295-1300)
    const cf = ["fresco_renun_giotto", "fresco_ecstasy_giotto", "fresco_stigmata_giotto", "fresco_death_giotto", "fresco_clare_giotto", "fresco_canon_giotto"];
    cf.forEach((n, i) => { const h = 2.45, w = h * [633 / 704, 623 / 704, 677 / 704, 661 / 704, 649 / 704, 616 / 704][i]; mesh(new T.PlaneGeometry(w, h), frescoMat(n), piers[i], 6.32 + h / 2, -3.395, { cast: false }); });
    // ochre fictive frames round the clerestory windows and a red ochre band under the cornice (Romanesque painted decoration)
    for (const c of clere) { const fr = mesh(new T.PlaneGeometry(1.0, 1.85), M.ochre, c, 7.65, -3.397, { cast: false }); fr.renderOrder = -1; }
    mbox(31.8, .3, .02, M.ochre, 14.2, 9.35, -3.39, { cast: false });

    // ---- aisle (seen through the arches): frescoed outer wall with windows, lean-to timber roof ----
    const ax0 = -1.6, ax1 = 28.4, AHt = 5.8, ash = new T.Shape(); ash.moveTo(ax0, 0); ash.lineTo(ax1, 0); ash.lineTo(ax1, AHt); ash.lineTo(ax0, AHt); ash.lineTo(ax0, 0);
    const aWin = [1, 3, 5].map((i) => (bays[i][0] + bays[i][1]) / 2); for (const c of aWin) archHole(ash, c, 2.4, 3.5, .32);
    mesh(uvS(new T.ExtrudeGeometry(ash, { depth: .4, bevelEnabled: false, curveSegments: 16 }), 1 / 3, 1 / 3), M.plaster, 0, 0, -8.4);
    // frescoes: Giotto (Assisi) — the crib at Greccio, the sermon to the birds; Cimabue's Maesta with St Francis (Assisi, Lower Church); Cavallini's Annunciation
    [[0, "fresco_greccio_giotto", 934 / 990], [2, "fresco_birds_giotto", 782 / 990], [4, "fresco_madonna_cimabue", 990 / 918], [6, "fresco_annunciation_cavallini", 990 / 639]].forEach(([bi, n, asp]) => {
      const c = (bays[bi][0] + bays[bi][1]) / 2; let w = Math.min(2.9, 3.3 * asp), h = w / asp; if (h > 3.4) { h = 3.4; w = h * asp; } mesh(new T.PlaneGeometry(w, h), frescoMat(n), c, 1.55 + h / 2, -7.995, { cast: false }); });
    mbox(30, 1.25, .02, M.ochre, 13.4, .625, -7.99, { cast: false }); mbox(30, .06, .03, M.stoneB, 13.4, 1.27, -7.985, { cast: false }); // red ochre dado
    { const ar = mbox(30.4, .08, 4.6, M.planks, 13.4, 6.25, -6.1, {}, 1.5); ar.rotation.x = -.2; }
    for (let x = -1; x < 28.5; x += 1.4) { const b = mbox(.14, .18, 4.6, M.woodD, x, 6.12, -6.1); b.rotation.x = -.2; }
    // nave roof: open timber king-post trusses, purlins and boards (Tuscan churches of 1300 had no vault over the nave)
    const roofY = top, ridge = 13.2, half = 4.6, rl = Math.hypot(half, ridge - roofY), ra = Math.atan2(ridge - roofY, half);
    for (const x of [-1.2, ...piers, 29.6]) { mbox(.26, .32, half * 2 + .4, M.wood, x, roofY + .1, 0, {}, 1.5); mbox(.2, ridge - roofY + .2, .2, M.wood, x, (roofY + ridge) / 2 + .1, 0, {}, 1.5);
      for (const sd of [-1, 1]) { const r = mbox(.22, .26, rl + .3, M.wood, x, (roofY + ridge) / 2 + .2, sd * half / 2, {}, 1.5); r.rotation.x = sd * ra; const s = mbox(.14, .16, 1.9, M.woodD, x, roofY + 1.15, sd * .9, {}, 1.5); s.rotation.x = -sd * .9; } }
    for (const sd of [-1, 1]) { for (const t of [.33, .66]) mbox(31.6, .18, .18, M.woodD, 14.2, roofY + .4 + (ridge - roofY) * t, sd * half * (1 - t), {}, 1.5);
      const b = mbox(31.6, .05, rl + .4, M.planks, 14.2, (roofY + ridge) / 2 + .42, sd * half / 2, {}, 1.2); b.rotation.x = sd * ra; }
    mbox(31.6, .22, .22, M.wood, 14.2, ridge + .1, 0, {}, 1.5);
    // shadow-only roof over the nave (keeps the moon out except through the windows)
    const roofM = new T.MeshBasicMaterial({ colorWrite: false, depthWrite: false }); const rf = box(36, .3, 16, roofM, 15, ridge + .7, 1); rf.receiveShadow = false;

    // ---- south (camera-side) wall: the church is closed on all four sides; this wall is cut away round Elias ----
    // A plain nave wall (no south aisle, as in many village churches), three small round-headed windows high up, a low
    // side door for the village, painted dado. Below CUT_Y it stays solid and is capped, so the player sees the section
    // of a real wall .8 m thick; above, CUTAWAY fades it to a ghost with a clear circle round Elias.
    { const CUT_Y = .62, sx0 = -1.6, sx1 = 30.8, ssh = new T.Shape(); ssh.moveTo(sx0, CUT_Y); ssh.lineTo(sx1, CUT_Y); ssh.lineTo(sx1, top); ssh.lineTo(sx0, top); ssh.lineTo(sx0, CUT_Y);
      CH.southWin = [5.0, 13.4, 21.6]; for (const c of CH.southWin) archHole(ssh, c, 6.9, 8.1, .3);
      const sg = uvS(new T.ExtrudeGeometry(ssh, { depth: .8, bevelEnabled: false, curveSegments: 16 }), 1 / 3, 1 / 3);
      const sw = new T.Group(); root.add(sw); mesh(sg, [M.plaster, M.ashlar], 0, 0, 3.4, { parent: sw });
      mbox(31.8, .2, .14, M.stone, 14.2, 5.95, 3.33, { parent: sw }); mbox(31.8, .28, .2, M.stone, 14.2, top - .14, 3.34, { parent: sw }); // string course, wall plate
      mbox(32.4, 1.25 - CUT_Y, .02, M.ochre, 14.6, (1.25 + CUT_Y) / 2, 3.39, { cast: false, parent: sw }); // red ochre dado (continues the north aisle's)
      CH.southWall = sw;
      // the solid stub below the cut: same wall, capped with the stone of its core (rubble between ashlar faces), so it reads as a section
      mbox(32.4, CUT_Y, .8, M.ashlar, 14.6, CUT_Y / 2, 3.8, {}, 1.2); mbox(32.4, .03, .82, M.stoneB, 14.6, CUT_Y + .012, 3.8, { cast: false }, .6); }

    // ---- west wall with the great door ----
    const wsh = new T.Shape(); wsh.moveTo(-8.4, 0); wsh.lineTo(-1.15, 0); wsh.lineTo(-1.15, 2.6); wsh.absarc(0, 2.6, 1.15, Math.PI, 0, true); wsh.lineTo(1.15, 0); wsh.lineTo(13, 0); wsh.lineTo(13, 13.4); wsh.lineTo(-8.4, 13.4); wsh.lineTo(-8.4, 0); // [r5] jamb down to the sill (lineTo(1.15,0)): without it a triangle south of the door was open to the void
    mesh(uvS(new T.ExtrudeGeometry(wsh, { depth: .7, bevelEnabled: false, curveSegments: 20 }), 1 / 3, 1 / 3), [M.plaster, M.ashlar], -1.6, 0, 0, { ry: -Math.PI / 2 });
    { const g = new T.Group(); g.position.set(CX - 1.58, 0, CZ); g.rotation.y = -Math.PI / 2; root.add(g); voussoirs(g, 0, 2.6, 1.15, 1.6, 11, .74, M.stone, M.stoneB); }
    const leafSh = new T.Shape(); leafSh.moveTo(0, 0); leafSh.lineTo(1.13, 0); leafSh.lineTo(1.13, 2.6); leafSh.absarc(0, 2.6, 1.13, 0, Math.PI / 2, false); leafSh.lineTo(0, 0);
    const leafGeo = uvS(new T.ExtrudeGeometry(leafSh, { depth: .1, bevelEnabled: false, curveSegments: 12 }), .6, .6); CH.leaves = [];
    for (const sd of [1, -1]) { const pv = new T.Group(); pv.position.set(CX - 1.75, 0, CZ + sd * 1.15); const lf = new T.Mesh(leafGeo, M.woodD); lf.castShadow = true;
      if (sd > 0) { lf.rotation.y = -Math.PI / 2; lf.position.z = -1.13; } else { lf.rotation.y = Math.PI / 2; lf.position.z = 1.13; lf.position.x = .1; }
      for (const yy of [.5, 1.6, 2.7]) { const s = new T.Mesh(new T.BoxGeometry(.035, .09, 1.0), M.ironD); s.position.set(.07, yy, -sd * .55); pv.add(s); }
      pv.add(lf); root.add(pv); CH.leaves.push({ pv, sd }); }
    // holy water stoup by the door
    { const prof = [[0, 0], [.2, 0], [.2, .08], [.11, .14], [.1, .78], [.16, .84], [.3, .92], [.33, 1.08], [.28, 1.1], [.25, .98], [0, .96]].map(([r, y]) => new T.Vector2(r, y));
      mesh(uvS(new T.LatheGeometry(prof, 20), 2, 1), M.stone, .9, 0, -2.6);
      // the baptismal font by the door: an octagonal stone basin on a step, a wooden lid (Tuscan pievi kept the font near the entrance)
      mbox(1.9, .16, 1.9, M.stoneB, 3.4, .08, -2.35, {}, 1.2); const fb = mesh(uvS(new T.CylinderGeometry(.78, .7, .86, 8, 1), 2, .5), M.stone, 3.4, .59, -2.35); fb.rotation.y = Math.PI / 8;
      const fr = mesh(new T.TorusGeometry(.76, .07, 6, 8), M.stoneB, 3.4, 1.02, -2.35, { rx: Math.PI / 2 }); fr.rotation.z = Math.PI / 8; const lid = mesh(new T.CylinderGeometry(.74, .74, .06, 8), M.woodD, 3.4, 1.08, -2.35); lid.rotation.y = Math.PI / 8;
      mesh(new T.ConeGeometry(.12, .22, 8), M.woodD, 3.4, 1.22, -2.35); mesh(new T.CircleGeometry(.25, 18), new T.MeshStandardMaterial({ color: 0x24303a, roughness: .05, metalness: .2, envMap: E_ }), .9, 1.0, -2.6, { rx: -Math.PI / 2, cast: false }); }

    // ---- triumphal arch, chancel, apse, altar ----
    const tsh = new T.Shape(); tsh.moveTo(-8.4, 0); tsh.lineTo(-3.4, 0); tsh.lineTo(-3.4, 5); tsh.absarc(-.4, 5, 3, Math.PI, 0, true); tsh.lineTo(2.6, 13.4); tsh.lineTo(-8.4, 13.4); tsh.lineTo(-8.4, 0);
    mesh(uvS(new T.ExtrudeGeometry(tsh, { depth: .8, bevelEnabled: false, curveSegments: 28 }), 1 / 3, 1 / 3), [M.plaster, M.ashlar], 30.8, 0, 0, { ry: -Math.PI / 2 });
    { const g = new T.Group(); g.position.set(CX + 29.98, 0, CZ); g.rotation.y = -Math.PI / 2; root.add(g); voussoirs(g, -.4, 5, 3, 3.5, 21, .84, M.stone, M.stoneB);
      for (const z of [-3.4, 2.6]) { const imp = mbox(.95, .22, .5, M.stone, 30.4, 5.0, z + Math.sign(z + .4) * .05); } }
    CH.nearPier = mbox(.8, 13, .7, M.plaster, 30.4, 6.5, 2.95); // camera-side pier: faded out (dollhouse cut-away) when the view swings toward the altar
    mbox(1.2, .18, 6.6, M.stone, 30.2, .09, -.4); mbox(8, .36, 7.2, M.floor, 34.6, .18, -.4, {}, 2.5); // chancel step and floor
    mbox(4, 9.6, .5, M.plaster, 32.6, 4.8, -4.05);
    // apse wall: Cavallini's apostles (Santa Cecilia, Rome, c.1293) in a band over a painted curtain; composed on a canvas
    const apC = document.createElement("canvas"); apC.width = 2048; apC.height = 1024; const apTex = new T.CanvasTexture(apC); apTex.colorSpace = T.SRGBColorSpace; apTex.wrapS = T.RepeatWrapping; apTex.repeat.set(-1, 1); apTex.anisotropy = MOB() ? 2 : 8;
    Promise.all([img("rplaster_c"), img("apostles_cavallini")]).then(([pl, ap]) => { const g = apC.getContext("2d"), w = apC.width, h = apC.height; const Y = (y) => (6.2 - y) / 6.2 * h;
      if (pl) for (let x = 0; x < w; x += 340) for (let y = 0; y < h; y += 340) g.drawImage(pl, x, y, 340, 340); g.fillStyle = "rgba(226,206,168,.55)"; g.fillRect(0, 0, w, h);
      g.fillStyle = "rgba(120,40,26,.92)"; g.fillRect(0, Y(6.2), w, Y(5.95) - Y(6.2)); g.fillRect(0, Y(4.25), w, Y(4.1) - Y(4.25));
      if (ap) { const bh = w / (ap.width / ap.height); g.drawImage(ap, 0, Y(5.95), w, Math.min(bh, Y(4.25) - Y(5.95))); }
      // the velum: a painted hanging below, in red ochre folds (multiplied over the plaster so the wall grain shows)
      g.globalCompositeOperation = "multiply"; const top = Y(1.75); for (let x = 0; x < w; x += 46) { const gr = g.createLinearGradient(x, 0, x + 46, 0); gr.addColorStop(0, "#7a3424"); gr.addColorStop(.5, "#c06a4a"); gr.addColorStop(1, "#7a3424"); g.fillStyle = gr; g.fillRect(x, top, 46, h - top); }
      g.globalCompositeOperation = "source-over"; g.fillStyle = "rgba(180,140,70,.8)"; g.fillRect(0, top - 6, w, 6); apTex.needsUpdate = true; });
    mesh(new T.CylinderGeometry(3.25, 3.25, 6.2, 48, 1, true, 0, Math.PI), new T.MeshStandardMaterial({ map: apTex, normalMap: tx("plaster_n"), normalScale: new T.Vector2(.5, .5), roughness: .92, side: T.DoubleSide }), 34.6, .36 + 3.1, -.4);
    // the half-dome: Cavallini's Christ in glory among the seraphim (Last Judgement, Santa Cecilia in Trastevere, c.1293)
    { const t = tx("conch_cavallini", 1); const cm = new T.MeshStandardMaterial({ map: t, normalMap: tx("plaster_n"), normalScale: new T.Vector2(.5, .5), roughness: .9, side: T.DoubleSide });
      const cg = new T.SphereGeometry(3.25, 48, 16, Math.PI / 2, Math.PI, 0, Math.PI / 2); uvS(cg, -1, 1, 1, 0); mesh(cg, cm, 34.6, 6.56, -.4, { cast: false });  }
    // the night outside, beyond the chancel and above the aisle roof (never a sky-blue void)
    { const nm = new T.MeshBasicMaterial({ color: 0x07060a, fog: false }); mesh(new T.PlaneGeometry(30, 22), nm, 38.3, 8, -.4, { ry: -Math.PI / 2, cast: false }); mesh(new T.PlaneGeometry(50, 14), nm, 18, 9, -8.8, { cast: false }); }
    // [r5] the chancel's south return, in section like the nave wall: beyond the apse the eye met a flat black void; now
    // the masonry of the chancel flank closes it (ashlar, unlit but textured), behind the apse's outer face
    mbox(.8, 13.4, 5.2, M.ashlar, 38.2, 6.7, 3.0, { cast: false }, 1.2);
    // a narrow round-headed window in the apse: the church's one coloured window (a small lancet of pot-metal glass:
    // blue ground, red border, white beading, a cross in a medallion — the glazier's simplest ornamental scheme)
    { const sgT = ctex(64, 224, (g, w, h) => { g.fillStyle = "#1d2e6a"; g.fillRect(0, 0, w, h); g.fillStyle = "#8a1a16"; g.fillRect(0, 0, 9, h); g.fillRect(w - 9, 0, 9, h);
        g.fillStyle = "#e8e2c8"; for (let y = 6; y < h; y += 10) { g.beginPath(); g.arc(13, y, 2.4, 0, 6.3); g.arc(w - 13, y, 2.4, 0, 6.3); g.fill(); }
        for (const cy of [62, 150]) { g.fillStyle = "#c8a030"; g.beginPath(); g.arc(w / 2, cy, 19, 0, 6.3); g.fill(); g.fillStyle = "#2a6a3a"; g.beginPath(); g.arc(w / 2, cy, 15, 0, 6.3); g.fill(); g.fillStyle = "#f0e6c0"; g.fillRect(w / 2 - 3, cy - 12, 6, 24); g.fillRect(w / 2 - 10, cy - 5, 20, 6); }
        g.strokeStyle = "#141414"; g.lineWidth = 2; for (const y of [30, 106, 120, 194]) { g.beginPath(); g.moveTo(9, y); g.lineTo(w - 9, y); g.stroke(); } g.strokeRect(9, 0, w - 18, h); });
      mesh(new T.PlaneGeometry(.42, 1.5), new T.MeshBasicMaterial({ map: sgT, color: 0x8a90a8, fog: false }), 37.8, 3.9, -.4, { ry: -Math.PI / 2, cast: false });
      mesh(new T.CircleGeometry(.21, 16, 0, Math.PI), new T.MeshBasicMaterial({ color: 0x1d2e6a, fog: false }), 37.8, 4.65, -.4, { ry: -Math.PI / 2, cast: false }); }
    // the altar: a stone mensa on a block. [r5] Holy Thursday night: after Vespers the altars were stripped (denudatio
    // altarium) of cloths, frontal and ornaments until the Easter Vigil; only the cross and the candlesticks, the candles
    // put out, stay on the bare stone (docs/church-accuracy.md s.4). So no linen and no antependium tonight.
    mbox(.95, 1.0, 2.0, M.stone, 33.6, .86, -.6, {}, 1.2); mbox(1.2, .12, 2.36, M.stone, 33.6, 1.42, -.6, {}, 1.2);
    // the dossal behind the mensa: Meliore's Christ blessing between the Virgin, St John, St Peter and St Paul (1271)
    { const W = 2.3, H = W / 2.4395 * 1.0; const d = panel3D({ outer: DOSSAL_O, W, H, depth: .07, mat: artMat("dossal_meliore") }); d.position.set(CX + 33.98, 1.5 + H / 2, CZ - .6); d.rotation.y = -Math.PI / 2; root.add(d); }
    CH.altarC = []; for (const z of [-1.55, .35]) { const prof = [[0, 0], [.09, 0], [.09, .03], [.03, .06], [.022, .26], [.05, .28], [.06, .31], [0, .31]].map(([r, y]) => new T.Vector2(r, y)); mesh(new T.LatheGeometry(prof, 14), M.brass, 33.75, 1.495, z); const ac = candle(33.75, 1.8, z, "lamp", 0, .32); ac.stripped = 1; CH.altarC.push(ac); } // put out after Vespers
    // great iron standing candlesticks at the chancel step
    for (const z of [-2.7, 1.7]) { const k = kit("CandleStick_Stand", 30.9, .36, z, 0, 1, M.iron); if (!k) { mesh(new T.CylinderGeometry(.03, .045, 1.3, 8), M.iron, 30.9, 1.0, z); mesh(new T.CylinderGeometry(.22, .26, .06, 10), M.iron, 30.9, .39, z); } candle(30.9, .36 + 1.32, z, "candle", 1, .36); }
    // the altar cross: gilt copper on a foot, with its corpus, standing on the mensa between the two candlesticks (crucifix.js)
    // Innocent III, De sacro altaris mysterio II.21 (c.1198), "De candelabro et cruce, quae super medio collocantur altaris" (PL 217, col. 811)
    if (window.CRUCIFIX) { const cg = CRUCIFIX.altar(.62); cg.position.set(CX + 33.72, 1.495, CZ - .6); cg.rotation.y = -Math.PI / 2; root.add(cg); CH.altarCross = cg;
      // [r5] Lent: "the crosses are covered" until Good Friday (Durandus, Rationale I.iii.34-35): a plain linen veil, tied at the foot
      const vm = new T.MeshStandardMaterial({ color: 0xd8cfbd, roughness: 1, side: T.DoubleSide }), vg = new T.Group(); vg.position.copy(cg.position); vg.rotation.y = cg.rotation.y; root.add(vg);
      const sh = new T.CylinderGeometry(.06, .14, .6, 10, 1, true); sh.translate(0, .36, 0); vg.add(new T.Mesh(sh, vm)); const ar = new T.CylinderGeometry(.05, .07, .36, 8, 1, true); ar.rotateZ(Math.PI / 2); ar.translate(0, .5, 0); vg.add(new T.Mesh(ar, vm));
      const tp = new T.SphereGeometry(.065, 10, 6, 0, Math.PI * 2, 0, Math.PI / 2); tp.translate(0, .66, 0); vg.add(new T.Mesh(tp, vm)); const cd = new T.TorusGeometry(.09, .008, 4, 12); cd.rotateX(Math.PI / 2); cd.translate(0, .14, 0); vg.add(new T.Mesh(cd, M.woodD));
      cg.visible = false; CH.altarVeil = vg; }
    // [r5] no missal on the bare altar: there is no Mass on Good Friday (the Mass of the Presanctified uses the Host reserved tonight)
    // the chancel enclosure: low marble plutei either side of the opening, inlaid with green serpentine in the Tuscan
    // Romanesque manner (cf. the chancel screen of San Miniato al Monte, 1207); the people stand in the nave, the clergy within
    { const pT = ctex(256, 128, (g, w, h) => { g.fillStyle = "#e4dccb"; g.fillRect(0, 0, w, h); g.fillStyle = "#24382c"; g.fillRect(8, 8, w - 16, 6); g.fillRect(8, h - 14, w - 16, 6); g.fillRect(8, 8, 6, h - 16); g.fillRect(w - 14, 8, 6, h - 16);
        for (let i = 0; i < 3; i++) { const cx = 46 + i * 82, cy = h / 2; g.fillStyle = "#24382c"; g.beginPath(); g.arc(cx, cy, 34, 0, 6.3); g.fill(); g.fillStyle = "#e4dccb"; g.beginPath(); g.arc(cx, cy, 28, 0, 6.3); g.fill();
          g.fillStyle = "#24382c"; g.save(); g.translate(cx, cy); g.rotate(Math.PI / 4); g.fillRect(-15, -15, 30, 30); g.restore(); g.fillStyle = "#8a2c22"; g.beginPath(); g.arc(cx, cy, 7, 0, 6.3); g.fill(); }
        for (let k = 0; k < 900; k++) { g.fillStyle = `rgba(${Math.random() < .5 ? "90,80,70" : "255,250,240"},${Math.random() * .08})`; g.fillRect(Math.random() * w, Math.random() * h, 3, 1); } });
      const pM = new T.MeshStandardMaterial({ map: pT, roughness: .42, metalness: 0, envMap: E_, envMapIntensity: .35 }), mrb = new T.MeshStandardMaterial({ color: 0xe0d8c6, roughness: .45, envMap: E_, envMapIntensity: .35 });
      for (const [z0, z1] of [[-3.4, -1.55], [.75, 2.6]]) { const L = z1 - z0, zc = (z0 + z1) / 2; box(.16, .86, L, [pM, pM, mrb, mrb, mrb, mrb], 31.35, .36 + .43, zc);
        mbox(.26, .08, L + .06, mrb, 31.35, .36 + .9, zc, {}, 1); for (const z of [z0 + .04, z1 - .04]) mbox(.22, .98, .14, mrb, 31.35, .36 + .49, z, {}, 1); } }
    // the floor of the nave: burials under incised slabs (a rector, the master mason who built the church, a benefactor)
    { const slab = (lines, emblem) => ctex(192, 448, (g, w, h) => { g.fillStyle = "#7c7468"; g.fillRect(0, 0, w, h); for (let k = 0; k < 2200; k++) { g.fillStyle = `rgba(${Math.random() < .5 ? "30,26,22" : "190,182,168"},${Math.random() * .18})`; g.fillRect(Math.random() * w, Math.random() * h, 2, 2); }
        g.strokeStyle = "rgba(28,22,18,.85)"; g.lineWidth = 3; g.strokeRect(10, 10, w - 20, h - 20); g.lineWidth = 2; g.strokeRect(34, 34, w - 68, h - 68);
        g.fillStyle = "rgba(28,22,18,.85)"; g.font = "600 15px Georgia, serif"; g.textAlign = "center";
        const edge = lines.join(" · "), per = edge.length / 4 | 0; const side = [edge.slice(0, per), edge.slice(per, 2 * per), edge.slice(2 * per, 3 * per), edge.slice(3 * per)];
        g.save(); g.translate(w / 2, 26); g.fillText(side[0], 0, 0); g.restore(); g.save(); g.translate(w - 22, h / 2); g.rotate(Math.PI / 2); g.fillText(side[1], 0, 0); g.restore();
        g.save(); g.translate(w / 2, h - 18); g.rotate(Math.PI); g.fillText(side[2], 0, 0); g.restore(); g.save(); g.translate(22, h / 2); g.rotate(-Math.PI / 2); g.fillText(side[3], 0, 0); g.restore();
        g.strokeStyle = "rgba(28,22,18,.8)"; g.lineWidth = 4; emblem(g, w, h); });
      const cross = (g, w, h) => { g.beginPath(); g.moveTo(w / 2, 80); g.lineTo(w / 2, h - 90); g.moveTo(w / 2 - 40, 150); g.lineTo(w / 2 + 40, 150); g.stroke(); g.beginPath(); g.moveTo(w / 2 - 34, h - 90); g.lineTo(w / 2 - 20, h - 110); g.lineTo(w / 2 + 20, h - 110); g.lineTo(w / 2 + 34, h - 90); g.closePath(); g.stroke(); };
      const chalice = (g, w, h) => { cross(g, w, h); g.beginPath(); g.moveTo(w / 2 - 22, 210); g.quadraticCurveTo(w / 2, 262, w / 2 + 22, 210); g.moveTo(w / 2, 248); g.lineTo(w / 2, 280); g.moveTo(w / 2 - 16, 282); g.lineTo(w / 2 + 16, 282); g.stroke(); };
      const mason = (g, w, h) => { g.beginPath(); g.moveTo(w / 2 - 40, 120); g.lineTo(w / 2 - 40, 210); g.lineTo(w / 2 + 30, 210); g.stroke(); g.beginPath(); g.moveTo(w / 2 + 8, 250); g.lineTo(w / 2 + 8, 340); g.moveTo(w / 2 - 22, 250); g.lineTo(w / 2 + 36, 250); g.lineTo(w / 2 + 36, 266); g.lineTo(w / 2 - 22, 266); g.closePath(); g.stroke(); };
      const shield = (g, w, h) => { g.beginPath(); g.moveTo(w / 2 - 44, 150); g.lineTo(w / 2 + 44, 150); g.lineTo(w / 2 + 44, 210); g.quadraticCurveTo(w / 2 + 40, 270, w / 2, 300); g.quadraticCurveTo(w / 2 - 40, 270, w / 2 - 44, 210); g.closePath(); g.stroke(); g.beginPath(); g.moveTo(w / 2 - 44, 200); g.lineTo(w / 2 + 44, 200); g.stroke(); };
      const S_ = [[8.6, 1.3, ["+ HIC IACET PRESBITER BONIFATIVS", "RECTOR HVIVS ECCLESIE", "A D MCCLXXXVII"], chalice], [18.4, -1.7, ["+ MAGISTER GVIDO LAPICIDA", "QVI HANC ECCLESIAM EDIFICAVIT", "A D MCCXIIII"], mason], [24.2, 1.5, ["+ S VGOLINI DE VALCORVO", "ET HEREDVM SVORVM", "A D MCCLXII"], shield]];
      for (const [x, z, lines, em] of S_) { const m = new T.MeshStandardMaterial({ map: slab(lines, em), roughness: .78, normalMap: tx("floor_n"), normalScale: new T.Vector2(.4, .4), polygonOffset: true, polygonOffsetFactor: -2 });
        const s = mesh(new T.PlaneGeometry(.82, 1.92), m, x, .004, z, { rx: -Math.PI / 2, cast: false }); s.rotation.z = Math.PI / 2; } }
    // the bell rope: down from the bell-cote through a hole in the roof boards at the west end (it swings by itself in the attack)
    { const rp = new T.Group(); rp.position.set(CX + .3, 9.7, CZ + 2.7); root.add(rp); const rM = new T.MeshStandardMaterial({ color: 0x8a7656, roughness: .95 });
      const r = new T.Mesh(new T.CylinderGeometry(.018, .018, 8.6, 6), rM); r.position.y = -4.3; rp.add(r); const tail = new T.Mesh(new T.TorusGeometry(.09, .018, 5, 12), rM); tail.position.y = -8.68; rp.add(tail); CH.rope = rp; CH.ropeK = 0; }
    // ---- the painted cross (croce dipinta: Cimabue, Arezzo, c.1270), a real cut panel hung on chains in the triumphal arch ----
    { const H = 3.36, W = H * .8247; const cr = panel3D({ outer: CROSS_O, inner: CROSS_I, W, H, depth: .085, frame: .032, mat: artMat("cross_cimabue") });
      const ry = -Math.PI / 2 + .55; cr.position.set(CX + 30.3, 5.0, CZ - .45); cr.rotation.y = ry; root.add(cr); CH.crossG = cr;
      const loc = (u, v) => new T.Vector3((u - .5) * W, (.5 - v) * H, -.04).applyAxisAngle(new T.Vector3(0, 1, 0), ry).add(new T.Vector3(30.3, 5.0, -.45));
      for (const u of [.2, .8]) { const a = loc(u, .29); chain(a, new T.Vector3(a.x + .25, 8.45, -.4 + (u - .5) * 1.8)); }
      CH.crossPos = P(30.3, 5.1, -.45); }
    // ---- the aumbry in the wall by the chancel: the Blessed Sacrament reserved, its lamp burning before it ----
    mbox(.74, .9, .16, M.stone, 28.95, 1.75, -3.33); box(.52, .64, .1, new T.MeshStandardMaterial({ color: 0x0a0608, roughness: 1 }), 28.95, 1.75, -3.27, { cast: false });
    const doorPv = new T.Group(); doorPv.position.set(CX + 28.7, 1.75, CZ - 3.2); const ad = new T.Mesh(new T.BoxGeometry(.5, .62, .05), M.wood); for (const yy of [-.18, .18]) { const strap = new T.Mesh(new T.BoxGeometry(.46, .04, .02), M.ironD); strap.position.set(.25, yy, .03); doorPv.add(strap); } ad.position.x = .25; doorPv.add(ad);
    const lockM = new T.Mesh(new T.BoxGeometry(.06, .08, .03), M.ironD); lockM.position.set(.44, 0, .03); doorPv.add(lockM); root.add(doorPv); CH.aumbryDoor = doorPv; CH.aumbryK = 0; CH.aumbryT = 0;
    CH.pyx = mesh(new T.CylinderGeometry(.07, .06, .1, 12), M.gilt, 28.95, 1.65, -3.3, { cast: false }); const pl = new T.Mesh(new T.ConeGeometry(.075, .08, 12), M.gilt); pl.position.y = .09; CH.pyx.add(pl);
    // sanctuary lamp: red glass in a brass cage on chains
    const lampG = new T.Group(); lampG.position.set(CX + 28.95, 2.75, CZ - 2.5); const cup = new T.Mesh(new T.CylinderGeometry(.1, .055, .17, 14), new T.MeshStandardMaterial({ color: 0xa01010, emissive: 0x801010, roughness: .15, transparent: true, opacity: .82, envMap: E_ })); lampG.add(cup);
    const ringM = new T.Mesh(new T.TorusGeometry(.105, .008, 4, 18), M.brass); ringM.rotation.x = Math.PI / 2; ringM.position.y = .08; lampG.add(ringM); root.add(lampG); CH.lampCup = cup;
    for (let i = 0; i < 3; i++) { const a = i / 3 * 6.28; chain(new T.Vector3(28.95 + Math.cos(a) * .1, 2.84, -2.5 + Math.sin(a) * .1), new T.Vector3(28.95, 3.4, -2.5), .05); } chain(new T.Vector3(28.95, 3.4, -2.5), new T.Vector3(28.95, 9.7, -2.5), .09);
    CH.lamp = candle(28.95, 2.72, -2.5, "candle", 1, .02); CH.lamp.wax.visible = false;
    // ---- Our Lady's side altar: Coppo's Madonna in a gabled frame, a frontal, the iron candle tree with Mamma's candle at the top ----
    // [r5] a built altar, not a box: wooden footpace, moulded plinth, a block whose front is carved with a blind arcade
    // (Tuscan Romanesque altars: S. Pietro a Grado, S. Miniato), a projecting mensa with a chamfered edge. Stripped tonight like
    // the high altar (no cloth, no frontal); the image is veiled for Passiontide (docs/church-accuracy.md s.4).
    mbox(1.9, .12, 1.45, M.wood, 13.0, .06, -2.75, {}, 1); mbox(1.42, .14, .82, M.stone, 13.0, .19, -2.95, {}, 1.2); mbox(1.36, .05, .76, M.stoneB || M.stone, 13.0, .285, -2.95, {}, 1.2);
    mbox(1.24, .66, .66, M.stone, 13.0, .64, -2.95, {}, 1.2); mbox(1.32, .06, .72, M.stoneB || M.stone, 13.0, .94, -2.95, {}, 1.2);
    mbox(1.46, .09, .86, M.stone, 13.0, 1.015, -2.95, {}, 1.2);
    { const ca = new T.CylinderGeometry(.028, .028, .4, 8), ar = new T.TorusGeometry(.13, .026, 5, 10, Math.PI), cp = new T.BoxGeometry(.075, .04, .075);
      for (let i = 0; i < 4; i++) { const xx = 13.0 - .45 + i * .3; mesh(ca, M.stone, xx, .55, -2.6, { cast: false }); mesh(cp, M.stone, xx, .76, -2.6, { cast: false }); mesh(cp, M.stone, xx, .33, -2.6, { cast: false }); }
      for (let i = 0; i < 3; i++) mesh(ar, M.stone, 13.0 - .3 + i * .3, .76, -2.6, { cast: false });
      const rc = new T.MeshStandardMaterial({ color: 0x2c2622, roughness: 1 }); for (let i = 0; i < 3; i++) mesh(new T.PlaneGeometry(.22, .5), rc, 13.0 - .3 + i * .3, .6, -2.615, { cast: false }); } // the shadowed recesses
    { const W = .86, Hp = W / (561 / 1024), Hg = .36, Ht = Hp + Hg; // panel + gable
      const outer = [0, 1, 1, 1, 1, Hg / Ht, .5, 0, 0, Hg / Ht]; const g = panel3D({ outer, W: W + .1, H: Ht + .06, depth: .07, mat: new T.MeshStandardMaterial({ color: 0xc89a48, metalness: 1, roughness: .38, envMap: E_, envMapIntensity: 1.2 }) });
      const ph = new T.Mesh(new T.PlaneGeometry(W, Hp), artMat("madonna_coppo")); ph.position.set(0, -(Ht + .06) / 2 + .03 + Hp / 2, .004); g.add(ph);
      // raised gilt mouldings round the picture and along the gable
      const mk = (w, h, x, y, rz = 0) => { const b = new T.Mesh(new T.BoxGeometry(w, h, .03), M.gilt); b.position.set(x, y, .015); b.rotation.z = rz; b.castShadow = true; g.add(b); };
      const yb = -(Ht + .06) / 2, yt = yb + .03 + Hp; mk(W + .1, .05, 0, yb + .025); mk(W + .1, .04, 0, yt); mk(.05, Hp + .06, -(W + .05) / 2, yb + Hp / 2 + .03); mk(.05, Hp + .06, (W + .05) / 2, yb + Hp / 2 + .03);
      const gl = Math.hypot((W + .1) / 2, Hg + .03), ga = Math.atan2(Hg + .03, (W + .1) / 2); mk(gl, .045, -(W + .1) / 4, yt + (Hg + .03) / 2, ga); mk(gl, .045, (W + .1) / 4, yt + (Hg + .03) / 2, -ga);
      g.position.set(CX + 13.0, 1.045 + (Ht + .06) / 2, CZ - 3.18); root.add(g); CH.madonna = g;
      // [r5] Passiontide: the image is veiled (Durandus I.iii.34: all ornament "removed or covered over"; veils come off on Good
      // Friday). A plain linen veil hung from the frame's top moulding, its folds baked once; the gilt gable shows above it.
      { const vg = new T.PlaneGeometry(W + .2, Hp + .12, 18, 10), pv = vg.attributes.position; for (let i = 0; i < pv.count; i++) { const vx = pv.getX(i), vy = pv.getY(i), dn = (Hp / 2 - vy) / Hp; pv.setZ(i, (Math.sin(vx * 26) * .018 + Math.sin(vx * 9 + 1) * .01) * (.3 + dn)); pv.setX(i, vx * (1 + .05 * dn)); } vg.computeVertexNormals();
        const vm = new T.MeshStandardMaterial({ color: 0x8a8070, roughness: 1, side: T.DoubleSide }), vl = new T.Mesh(vg, vm); vl.position.set(0, yb + .03 + Hp / 2 - .04, .06); vl.castShadow = true; g.add(vl); CH.maryVeil = vl; } }
    // [r5] no painted frontal tonight: the altars are stripped (the carved arcade above is the altar's own stone)
    // candle tree (wrought iron)
    mesh(new T.CylinderGeometry(.022, .028, 2.25, 8), M.iron, 14.45, 1.12, -1.5); mesh(new T.CylinderGeometry(.2, .26, .05, 12), M.iron, 14.45, .03, -1.5);
    for (let k = 0; k < 3; k++) { const leg = mbox(.03, .03, .4, M.iron, 14.45 + Math.cos(k * 2.09) * .15, .1, -1.5 + Math.sin(k * 2.09) * .15); leg.rotation.y = -k * 2.09; leg.rotation.x = .5; }
    const tree = [[14.2, 1.02], [14.7, 1.32], [14.22, 1.66], [14.45, 2.26]]; CH.mary = [];
    for (const [x, y] of tree) { box(Math.abs(x - 14.45) + .02, .022, .022, M.iron, (x + 14.45) / 2, y - .02, -1.5, { cast: false }); mesh(new T.CylinderGeometry(.06, .035, .04, 10), M.iron, x, y, -1.5, { cast: false }); CH.mary.push(candle(x, y + .02, -1.5, "candle", y < 2.2 ? 1 : 0, .22)); }
    CH.topCandle = CH.mary[3];
    // hanging oil lamps in the nave (brass bowls with glass cups)
    for (const x of [7.5, 20.5]) { const prof = [[0, 0], [.06, .0], [.17, .08], [.19, .14], [.17, .15], [.0, .1]].map(([r, y]) => new T.Vector2(r, y)); mesh(new T.LatheGeometry(prof, 16), M.brass, x, 3.82, -1.2);
      for (let i = 0; i < 3; i++) { const a = i / 3 * 6.28; chain(new T.Vector3(x + Math.cos(a) * .18, 3.97, -1.2 + Math.sin(a) * .18), new T.Vector3(x, 4.6, -1.2), .06); } chain(new T.Vector3(x, 4.6, -1.2), new T.Vector3(x, 9.8, -1.2), .1);
      CH.nave = CH.nave || []; CH.nave.push(candle(x, 3.96, -1.2, "lamp", 1, .01)); }
    // ---- glass: pale leaded glass in the clerestory and aisle windows, moonlight shafts through them ----
    const glassT = ctex(64, 128, (g, w, h) => { g.fillStyle = "#b4c2a4"; g.fillRect(0, 0, w, h); for (let y = 0; y < h; y += 16) for (let x = (y / 16 % 2) * 8 - 8; x < w; x += 16) { const v = 150 + Math.random() * 60 | 0; g.fillStyle = `rgb(${v - 14},${v},${v - 30})`; g.beginPath(); g.moveTo(x + 8, y); g.lineTo(x + 16, y + 8); g.lineTo(x + 8, y + 16); g.lineTo(x, y + 8); g.fill(); }
      g.strokeStyle = "#2a2a2a"; g.lineWidth = 1.5; for (let i = -h; i < w + h; i += 16) { g.beginPath(); g.moveTo(i, 0); g.lineTo(i + h, h); g.stroke(); g.beginPath(); g.moveTo(i, 0); g.lineTo(i - h, h); g.stroke(); } });
    const glassM = new T.MeshBasicMaterial({ map: glassT, color: 0x7f9078, fog: false, transparent: true, opacity: .92 }); // pale greenish glass in small leaded quarries (uncoloured, as most village glazing was)
    const shaftMat = (col) => new T.ShaderMaterial({ transparent: true, depthWrite: false, blending: T.AdditiveBlending, side: T.DoubleSide, uniforms: { col: { value: new T.Color(col) }, a: { value: .0 } },
      vertexShader: "varying vec2 vU; varying vec3 vN; varying vec3 vV; void main(){ vU=uv; vec4 mv=modelViewMatrix*vec4(position,1.); vN=normalize(normalMatrix*normal); vV=normalize(-mv.xyz); gl_Position=projectionMatrix*mv; }",
      fragmentShader: "uniform vec3 col; uniform float a; varying vec2 vU; varying vec3 vN; varying vec3 vV; void main(){ float e=pow(abs(dot(vN,vV)),2.0); float l=smoothstep(1.,.82,vU.y)*smoothstep(0.,.45,vU.y)*(.55+.45*vU.y); gl_FragColor=vec4(col*e*l*a,1.); }" });
    const md = X() ? X().MOONDIR : new T.Vector3(-.55, .62, -.72).normalize(); const d = md.clone().negate();
    const mkShaft = (x, y, z, rTop, rBot, mat) => { const L = (y - .02) / -d.y; const geo = new T.CylinderGeometry(rTop, rBot, L, 12, 1, true); geo.translate(0, -L / 2, 0); const m = new T.Mesh(geo, mat); m.position.set(CX + x, y, CZ + z); m.quaternion.setFromUnitVectors(new T.Vector3(0, -1, 0), d); m.renderOrder = 5; m.frustumCulled = false; root.add(m); return m; };
    for (const c of clere) { const p = mesh(new T.PlaneGeometry(.68, 1.7), glassM, c, 7.7, -3.85, { cast: false }); CH.panes.push(p); CH.shafts.push({ m: mkShaft(c, 7.7, -3.8, .3, .9, shaftMat(0xa8b8ff)), k: 1 }); }
    for (const c of aWin) { const p = mesh(new T.PlaneGeometry(.64, 1.4), glassM, c, 3.05, -8.05, { cast: false }); CH.panes.push(p); CH.shafts.push({ m: mkShaft(c, 3.1, -8.0, .3, .7, shaftMat(0x98a8ff)), k: .8 }); }
    for (const c of CH.southWin) { const p = mesh(new T.PlaneGeometry(.58, 1.48), glassM, c, 7.66, 3.8, { cast: false, ry: Math.PI, parent: CH.southWall }); CH.panes.push(p); }
    // the near wall dissolves round Elias while he is inside (see CUTAWAY at the top of this file)
    // [r5] user: the ghosted wall read as a huge brown ring framing the screen, and its string course/wall plate as thin bright
    // lines across the nave. As in Castlevania the near wall is simply gone while he is inside: ghost 0, no rim. It still
    // casts its shadows (the shadow pass ignores the cut), so the moon still comes through its windows; the capped stub stays.
    CH.cut = CUTAWAY.add([CH.southWall], { ghost: 0, radius: 2.3, soft: 2.5, edge: null });
    // the prayer: a shaft of gold from above the chancel onto the kneeling boy and the cross
    CH.goldShaft = mkShaft(31.5, 11, -.8, .5, 1.6, shaftMat(0xffd890)); { const v = P(27.6, 0, 0).sub(P(31.5, 11, -.8)).normalize(); CH.goldShaft.quaternion.setFromUnitVectors(new T.Vector3(0, -1, 0), v); CH.goldShaft.scale.y = 1.05; }
    // a warm light that the scenes can raise (the prayer rays, Anselm's "Vade retro")
    CH.doorGlow = new T.PointLight(0xff7a2a, 0, 12, 1.4); CH.doorGlow.position.copy(P(-1.2, 1.8, 0)); root.add(CH.doorGlow);
    CH.glow = new T.PointLight(0xffd8a0, 0, 16, 1.2); CH.glow.position.copy(P(29, 4, -.5)); root.add(CH.glow);
    // [r5] the actors' key: a warm candle-coloured light that rides between the camera and Elias, so faces and figures read
    // in the dark church (the user: "only the paintings were lit"). Always present (fixed light count = no shader recompiles).
    CH.keyL = new T.PointLight(0xffc890, 0, 9, 1.3); root.add(CH.keyL);
    // ---- the cast (hidden until their entrances) ----
    CH.buildCast = function () { if (CH.cast) return; const S = ST(); CH.cast = 1;
      CH.mira = S.actor("mira", 1.22, "church", .5, .3, 1); CH.tomas = S.actor("tomas", 1.8, "church", .3, .4, 1); CH.anselm = S.actor("anselm", 1.74, "church", .2, .5, 1); CH.count = window.COUNT ? COUNT.make(S, 1.9, "church", .6, .4, 1) : S.actor("count", 1.9, "church", .6, .4, 1);
      for (const a of [CH.mira, CH.tomas, CH.anselm, CH.count]) a.vis = 0;
      if (window.LEGION) { CH.legion = LEGION.build(root, G()); CH.legionA = 0; CH.legionS = 17.6; } else buildLegion(); };
  };

  // ---------------- Legion: "a darkness made of many" ----------------
  // A towering mass of shadow: several dark, writhing figures (the imp rig at different sizes and tempi) packed into a column
  // of black smoke, with dozens of ember eyes opening and closing inside it. One "core" figure carries the scripted anims.
  function buildLegion() { const g = G(), A = g.A, L = { g: new T.Group(), parts: [], smoke: [], t: 0 }; root.add(L.g); L.g.visible = false;
    const lay = [[0, 0, 0, 7.2, 1], [-1.6, .9, -.8, 4.2, .8], [1.7, .6, -.6, 4.6, 1.15], [-.8, 2.6, -1.3, 3.4, .7], [1.0, 3.0, -1.2, 3.2, 1.3], [-2.4, -.2, -.3, 3.0, .9], [2.5, -.1, -.4, 3.3, 1.05], [0, 4.2, -1.6, 3.6, .85]];
    for (const [dx, dy, dz, s, sp] of (MOB() ? lay.slice(0, 5) : lay)) { const b = g.mkBeast(A.imp, s, A.bclips, 0x0a0608); if (b.g.parent) b.g.parent.remove(b.g); L.g.add(b.g); b.g.position.set(dx, dy, dz); b.g.rotation.y = (Math.random() - .5) * .8;
      b.anim.play(["Idle_Loop", "Spell_Simple_Idle_Loop", "Idle_Loop"][L.parts.length % 3], { at: Math.random() }); b.sp = sp;
      b.mats.forEach((m) => { m.transparent = true; m.opacity = 0; if (m.color) m.color.setHex(0x020102); if (m.emissive) m.emissive.setHex(0x240604); if ("roughness" in m) m.roughness = 1; if ("metalness" in m) m.metalness = 0; m.envMap = null; });
      // pure shadow: every surface of the rig black, unlit except a dull ember glow (overrides vchar's own rim/toon shading)
      b.shadowMats = []; b.g.traverse((o) => { if (!o.isMesh && !o.isSkinnedMesh) return; const sm = new T.MeshStandardMaterial({ color: 0x010001, emissive: 0x1c0403, roughness: 1, metalness: 0, transparent: true, opacity: 0 }); o.material = sm; o.castShadow = false; b.shadowMats.push(sm); });
      L.parts.push(b); }
    L.anim = L.parts[0].anim; L.mats = L.parts.flatMap((p) => p.shadowMats);
    // smoke: three noisy billboards, flowing upward; dark, with a faint ember glow low down
    const sm = (k) => new T.ShaderMaterial({ transparent: true, depthWrite: false, uniforms: { t: { value: 0 }, a: { value: 0 }, k: { value: k } },
      vertexShader: "varying vec2 vU; void main(){ vU=uv; gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.); }",
      fragmentShader: "uniform float t,a,k; varying vec2 vU; float h(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);} float n(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+1.),f.x),f.y);} float fb(vec2 p){float v=0.,w=.5;for(int i=0;i<5;i++){v+=w*n(p);p*=2.03;w*=.5;}return v;}" +
        "void main(){ vec2 p=vU*vec2(3.,4.)+vec2(k*7.,-t*.35); float f=fb(p+fb(p*1.7+t*.1)); float edge=smoothstep(0.,.25,vU.x)*smoothstep(1.,.75,vU.x)*smoothstep(0.,.12,vU.y)*smoothstep(1.,.55,vU.y); float d=smoothstep(.35,.75,f)*edge; vec3 c=mix(vec3(.01,.005,.008),vec3(.35,.06,.02),pow(1.-vU.y,6.)*smoothstep(.5,.8,f)); gl_FragColor=vec4(c,d*a); }" });
    for (let i = 0; i < 3; i++) { const m = new T.Mesh(new T.PlaneGeometry(9 - i, 12), sm(i)); m.position.set((i - 1) * .7, 5.4, i ? -1.2 - i * .5 : 1.6); m.renderOrder = i ? 3 : 9; m.userData.front = !i; L.g.add(m); L.smoke.push(m); }
    // ember eyes: pairs of tiny additive points that open and close
    const NE = MOB() ? 24 : 48, pos = new Float32Array(NE * 2 * 3), ph = new Float32Array(NE * 2);
    for (let i = 0; i < NE; i++) { const x = (Math.random() - .5) * 5.5, y = 1.2 + Math.random() * 8.5, z = .9 + Math.random() * .4, s = .07 + Math.random() * .08, p = Math.random() * 20;
      pos.set([x - s, y, z, x + s, y + (Math.random() - .5) * .02, z], i * 6); ph[i * 2] = ph[i * 2 + 1] = p; }
    const eg = new T.BufferGeometry(); eg.setAttribute("position", new T.BufferAttribute(pos, 3)); eg.setAttribute("ph", new T.BufferAttribute(ph, 1));
    L.eyes = new T.Points(eg, new T.ShaderMaterial({ transparent: true, depthWrite: false, blending: T.AdditiveBlending, uniforms: { t: { value: 0 }, a: { value: 0 } },
      vertexShader: "attribute float ph; uniform float t; varying float vO; void main(){ float c=sin(t*.6+ph); vO=smoothstep(.2,.6,c); vec4 mv=modelViewMatrix*vec4(position,1.); gl_PointSize=110./-mv.z*(.6+.4*vO); gl_Position=projectionMatrix*mv; }",
      fragmentShader: "uniform float a; varying float vO; void main(){ vec2 d=gl_PointCoord-.5; float r=length(d*vec2(1.,2.2)); float k=smoothstep(.5,.0,r); gl_FragColor=vec4(vec3(1.,.35,.08)*k*vO*a*2.,1.); }" }));
    L.eyes.renderOrder = 7; L.g.add(L.eyes);
    // the glow of the pit behind and beneath it, so the mass of shadow reads as a silhouette against ember light
    const bg = new T.Mesh(new T.PlaneGeometry(11, 13), new T.MeshBasicMaterial({ map: ctex(64, 64, (c, w, h) => { const gr = c.createRadialGradient(w / 2, h * .75, 2, w / 2, h * .7, w * .55); gr.addColorStop(0, "rgba(255,90,30,.9)"); gr.addColorStop(.45, "rgba(150,25,10,.45)"); gr.addColorStop(1, "rgba(0,0,0,0)"); c.fillStyle = gr; c.fillRect(0, 0, w, h); }),
      transparent: true, depthWrite: false, blending: T.AdditiveBlending, opacity: 0, fog: false }));
    bg.position.set(0, 5.2, -1.8); bg.renderOrder = 4; L.g.add(bg); L.back = bg;
    L.light = new T.PointLight(0xff3a10, 0, 14, 1.6); L.light.position.set(0, 1.2, 1.6); L.g.add(L.light);
    CH.legion = L; CH.legionA = 0; CH.legionS = 17.6; }

  // ---------------- small IK helpers (rotate a bone so its child points at a world target) ----------------
  const _a = new T.Vector3(), _b = new T.Vector3(), _q = new T.Quaternion(), _qw = new T.Quaternion(), _qp = new T.Quaternion(), _d1 = new T.Vector3();
  function aim(bone, child, target) { bone.updateMatrixWorld(true); bone.getWorldPosition(_a); child.getWorldPosition(_b); const d0 = _b.sub(_a).normalize(), d1 = _d1.copy(target).sub(_a).normalize();
    _q.setFromUnitVectors(d0, d1); bone.getWorldQuaternion(_qw); bone.parent.getWorldQuaternion(_qp); bone.quaternion.copy(_qp.invert().multiply(_q.multiply(_qw))); bone.updateMatrixWorld(true); }
  function syncCopies(inst, names) { for (const n of names) { const arr = inst.bones[n]; if (!arr) continue; for (let i = 1; i < arr.length; i++) arr[i].quaternion.copy(arr[0].quaternion); } }
  // [anim] world position of a bone into a reusable vector (pool slot), no per-frame allocation
  const _bwP = []; for (let i = 0; i < 12; i++) _bwP.push(new T.Vector3());
  const bw = (inst, n, slot = 11) => { const b = inst.bones[n] && inst.bones[n][0]; return b ? b.getWorldPosition(_bwP[slot]) : null; };
  // [anim] analytic two-bone IK: shoulder -> elbow -> hand reaches a world point with the true bone lengths; the elbow bends
  // toward `pole` (a world direction, default down and back); the hand then points along `hdir` (a world direction) if given
  const _s = new T.Vector3(), _e = new T.Vector3(), _w = new T.Vector3(), _dir = new T.Vector3(), _pp = new T.Vector3(), _t2 = new T.Vector3(), _hd = new T.Vector3();
  function reach(inst, sd, target, pole, hdir, wgt = 1) { const B = inst.bones, ua = B["upperarm_" + sd] && B["upperarm_" + sd][0], la = B["lowerarm_" + sd] && B["lowerarm_" + sd][0], hd = B["hand_" + sd] && B["hand_" + sd][0]; if (!ua || !la || !hd) return;
    ua.getWorldPosition(_s); la.getWorldPosition(_e); hd.getWorldPosition(_w);
    const a = _s.distanceTo(_e), b = _e.distanceTo(_w); _t2.copy(_w).lerp(target, wgt);
    _dir.copy(_t2).sub(_s); let d = _dir.length(); _dir.divideScalar(d || 1); d = Math.min(Math.max(d, Math.abs(a - b) + 1e-3), (a + b) * .999);
    const ca = (a * a + d * d - b * b) / (2 * a * d), sa = Math.sqrt(Math.max(0, 1 - ca * ca));
    _pp.copy(pole || _a.set(0, -1, 0)); _pp.addScaledVector(_dir, -_pp.dot(_dir)); if (_pp.lengthSq() < 1e-6) _pp.set(0, -1, 0).addScaledVector(_dir, -_dir.y); _pp.normalize();
    _e.copy(_s).addScaledVector(_dir, a * ca).addScaledVector(_pp, a * sa); _t2.copy(_s).addScaledVector(_dir, d);
    aim(ua, la, _e); aim(la, hd, _t2);
    if (hdir) { const mf = B["middle_01_" + sd] && B["middle_01_" + sd][0]; if (mf) { hd.getWorldPosition(_hd); _hd.add(hdir); aim(hd, mf, _hd); } }
    syncCopies(inst, ["upperarm_" + sd, "lowerarm_" + sd, "hand_" + sd]); }
  // [anim] hand-hold beside the dying (vigil). Tomas lies on his back on the flagstones; Elias kneels at his side (both knees,
  // back straight, leaning in), takes his father's nearer hand in his and closes his other hand over it. Tomas's arm lifts a
  // little toward his son, his fingers grip, his head turns to look at him and his chest rises and falls; at death
  // (CH.tomasDead = time) the breath stops, the grip and the head go slack over ~2 s and the hand sinks into Elias's.
  const _hv = { es: new T.Vector3(), th: new T.Vector3(), meet: new T.Vector3(), top: new T.Vector3(), pole: new T.Vector3(), hdir: new T.Vector3(), side: new T.Vector3(), fwd: new T.Vector3(), eh: new T.Vector3(), tp: new T.Vector3(), up: new T.Vector3(0, 1, 0), q: new T.Quaternion() };
  function handHold() { const E = G().E, Tm = CH.tomas; if (!E.inst || !Tm || !Tm.m.inst) return; E.g.updateMatrixWorld(true); Tm.m.g.updateMatrixWorld(true);
    const ti = Tm.m.inst, ei = E.inst, V = window.VCHAR, now = G().time || 0, H = _hv;
    // a clamped (finished) Death01 no longer rewrites the bones each frame: restore his lying pose before re-applying the IK
    if (CH._tbFor !== ti) { CH._tbFor = ti; CH._tb = []; for (const n in ti.bones) { const b = ti.bones[n][0]; if (b) CH._tb.push(b, b.quaternion.clone()); } }
    else for (let i = 0; i < CH._tb.length; i += 2) CH._tb[i].quaternion.copy(CH._tb[i + 1]);
    Tm.m.g.updateMatrixWorld(true);
    const dead = CH.tomasDead != null ? Math.min(1, Math.max(0, (now - CH.tomasDead) / 2.2)) : 0, alive = 1 - dead;
    // [anim] IK weight: reaches in while he settles onto his knees, lets go over .9 s when the scene ends (CH._hhOut)
    if (CH._hhT0 == null) CH._hhT0 = now; let wI = Math.min(1, Math.max(0, (now - CH._hhT0 - .5) / 1.1));
    if (CH._hhOut != null) { wI = Math.min(wI, 1 - (now - CH._hhOut) / .9); if (wI <= 0) { CH.holdHand = 0; CH._hhOut = null; CH._hhT0 = null; return; } }
    const wh = wI * wI * (3 - 2 * wI);
    // the son's body: the authored kneel, both knees, leaning toward his father, no joined hands
    if (V && V.prayHands && E.anim.cur === "Fixing_Kneeling") V.prayHands(ei, E.k || 1, { hands: 0, bow: .2, lean: .32 });
    const hl = bw(ti, "hand_l", 0), hr = bw(ti, "hand_r", 1), es = H.es.copy(bw(ei, "spine_03", 2) || E.g.position); if (!hl || !hr) return;
    const tSide = hl.distanceTo(es) < hr.distanceTo(es) ? "l" : "r"; H.th.copy(tSide === "l" ? hl : hr);
    const tSh = bw(ti, "upperarm_" + tSide, 3); const el = bw(ei, "hand_l", 4), er = bw(ei, "hand_r", 5); const eSide = el.distanceTo(H.th) < er.distanceTo(H.th) ? "l" : "r", eO = eSide === "l" ? "r" : "l";
    const floor = Tm.m.g.position.y;
    // the meeting point: in front of the kneeling son, over his father's chest, a forearm above the floor; it sinks when he dies
    H.fwd.set(0, 0, 1).transformDirection(ei.model.matrixWorld).setY(0).normalize();
    const tCh = bw(ti, "spine_02", 9); // over his father's chest/belly, between the two of them (never up by his face)
    if (tCh) H.meet.copy(tCh).lerp(es, .42); else H.meet.copy(es).addScaledVector(H.fwd, .3).lerp(tSh, .2);
    H.meet.y = floor + .4 * alive + .2 * dead + Math.sin(now * 1.3) * .006 * alive;
    // Tomas: arm lifts from the shoulder toward his son, elbow resting toward the floor; palm toward Elias
    H.pole.set(0, -1, 0); H.hdir.copy(H.meet).sub(tSh).setY(0).normalize().multiplyScalar(.1); H.hdir.y = .02;
    reach(ti, tSide, H.tp.copy(H.meet).addScaledVector(H.up, -.025), H.pole, wh > .5 ? H.hdir : null, wh);
    if (V && V.curlFingers) V.curlFingers(ti, tSide, (.55 * alive + .12 * dead) * wh, .35 * alive * wh);
    // Elias: the near hand under/around his father's, palm up-ish, elbow out to the side; the other hand closes over it from above
    H.fwd.copy(H.th).sub(es).setY(0).normalize(); H.side.crossVectors(H.up, H.fwd).normalize(); if (eSide === "r") H.side.negate();
    H.pole.copy(H.side).multiplyScalar(-.6).add(_a.set(0, -1, 0)); H.hdir.copy(H.fwd).multiplyScalar(.1); H.hdir.y = -.02;
    reach(ei, eSide, H.tp.copy(H.meet).addScaledVector(H.up, -.035), H.pole, wh > .5 ? H.hdir : null, wh);
    H.top.copy(H.meet).addScaledVector(H.up, .055).addScaledVector(H.fwd, -.01);
    H.pole.copy(H.side).multiplyScalar(.6).add(_a.set(0, -1, 0)); H.hdir.copy(H.fwd).multiplyScalar(.08).addScaledVector(H.side, -.05); H.hdir.y = -.05;
    reach(ei, eO, H.top, H.pole, wh > .5 ? H.hdir : null, wh);
    if (V && V.curlFingers) { V.curlFingers(ei, eSide, .6 * wh, .45 * wh); V.curlFingers(ei, eO, .45 * wh, .2 * wh); }
    // Elias's head looks down at his father's face
    const eh = bw(ei, "neck_01", 6), tHead = bw(ti, "Head", 7), en = ei.bones.neck_01 && ei.bones.neck_01[0], eH = ei.bones.Head && ei.bones.Head[0];
    if (en && eH && tHead) { H.q.copy(en.quaternion); aim(en, eH, H.eh.copy(eh).add(_a.set(0, 1, 0)).lerp(tHead, .35)); en.quaternion.slerpQuaternions(H.q, en.quaternion, wh); syncCopies(ei, ["neck_01"]); }
    // Tomas: breathing (chest) while alive, head turned toward his son; slack at death
    const tc = ti.bones.spine_03 && ti.bones.spine_03[0], tn = ti.bones.neck_01 && ti.bones.neck_01[0], tH = ti.bones.Head && ti.bones.Head[0];
    if (tc) { H.q.setFromAxisAngle(_a.set(1, 0, 0), Math.sin(now * 1.3) * .045 * alive); tc.quaternion.multiply(H.q); syncCopies(ti, ["spine_03"]); }
    if (tn && tH && eh) { H.q.copy(tn.quaternion); H.eh.copy(eh).addScaledVector(H.up, .05); aim(tn, tH, H.eh); tn.quaternion.slerpQuaternions(H.q, tn.quaternion, .55 * alive + .1 * dead); syncCopies(ti, ["neck_01"]); }
  }
  // over the shoulder: the Count carries Mira, her hips on his shoulder, head and arms hanging down his back
  const _qa = new T.Quaternion(), _qb = new T.Quaternion();
  function carryPose(a, c) { const ci = c.m.inst; c.m.g.updateMatrixWorld(true); const sh = bw(ci, "upperarm_r") || c.m.g.position.clone().add(new T.Vector3(0, 1.6, 0)); sh.y += .1;
    _qa.setFromAxisAngle(new T.Vector3(1, 0, 0), -Math.PI / 2 - .5); _qb.setFromAxisAngle(new T.Vector3(0, 1, 0), Math.PI);
    a.m.g.quaternion.copy(c.m.g.quaternion).multiply(_qa).multiply(_qb); const up = new T.Vector3(0, 1, 0).applyQuaternion(a.m.g.quaternion);
    a.m.g.position.copy(sh).addScaledVector(up, -a.hh * .5); a.m.g.updateMatrixWorld(true); }
  const faceTo = (g, p, k) => { const y = Math.atan2(p.x - g.position.x, p.z - g.position.z); let d = y - g.rotation.y; d = Math.atan2(Math.sin(d), Math.cos(d)); g.rotation.y += d * k; };

  // ---------------- per-frame: lighting mood, door, lamps, shafts, Legion, poses ----------------
  let saved = null, inside = 0; const _cutT = new T.Vector3();
  CH.update = function (dt, I) {
    const g = G(), x = X(); if (!g || !g.E || !W3.BR.church) return; const E = g.E, inC = E.br === "church";
    if (!CH.firesIn) { CH.firesIn = 1; for (const k of CH.cands) W3.fires.push(k.f); }
    if (inC !== !!inside) { inside = inC; mood(inC); root.visible = inC; }
    if (!inC) return;
    if (CH.cut && g.cam && window.V3DBG && V3DBG.R) { CH.cut.amtT = CH.cutOff ? 0 : 1; E.g.getWorldPosition(_cutT); _cutT.y += 1.1; CUTAWAY.update(dt, g.cam, _cutT, V3DBG.R); }
    CH.dark = lerp(CH.dark, CH.darkT, 1 - Math.exp(-dt * 1.2)); const dk = CH.dark;
    x.hemi.intensity = lerp(.85, .34, dk); x.ambL.intensity = lerp(.5, .24, dk); x.moon.intensity = lerp(2.3, 2.9, dk); // [r5] dark, but figures must read
    // [r5] the Legion fight is played, so it must be read: cold moonlight pours through the broken windows against its red glow
    CH.fightK = lerp(CH.fightK || 0, CH.fightKT || 0, 1 - Math.exp(-dt * 1.6)); const fk = CH.fightK; if (fk > .002) { x.hemi.intensity += .2 * fk; x.ambL.intensity += .12 * fk; x.moon.intensity += 1.4 * fk; }
    if (CH.keyL && g.cam) { const ep = E.g.position, cp = g.cam.position, ft = ST().focus; let ax = ep.x, az = ep.z; if (ft && ST().focusKT > .3) { ax = (ax + ft.x) / 2; az = (az + ft.z) / 2; }
      CH.keyL.position.set(ax + (cp.x - ax) * .3, ep.y + 2.4, az + (cp.z - az) * .3); CH.keyL.intensity = (6 + 10 * dk) * (E.br === "church" ? 1 : 0); }
    CH.rays = lerp(CH.rays, CH.raysT, 1 - Math.exp(-dt * 1.5)); CH.goldShaft.material.uniforms.a.value = CH.rays * .55; CH.glow.intensity = CH.rays * 7 + (CH.flash || 0) + 5 * (1 - dk) + .8;
    CH.flash = Math.max(0, (CH.flash || 0) - dt * 14);
    const sa = (.05 + .045 * dk) * (CH.broken ? 1.2 : 1); for (const s of CH.shafts) s.m.material.uniforms.a.value = sa * s.k * (.9 + .1 * Math.sin(ST().t * .7 + s.m.position.x));
    if (Math.random() < dt * 6) { const s = CH.shafts[Math.random() * CH.shafts.length | 0], t = .2 + Math.random() * .7, L = s.m.geometry.parameters.height; const p = new T.Vector3(0, -L * t, 0).applyQuaternion(s.m.quaternion).add(s.m.position);
      FX.dot.add({ x: p.x + (Math.random() - .5) * .5, y: p.y, z: p.z + (Math.random() - .5) * .5, vx: .05, vy: -.03, vz: 0, life: 4, max: 4, s0: .05, s1: .05, c0: [.8, .85, 1], a: .5, r: 0, wob: 1, ph: Math.random() * 9, fin: .4, fo: 1 }); }
    // the great door, and the burning valley beyond it
    CH.doorK = lerp(CH.doorK, CH.doorT, 1 - Math.exp(-dt * (CH.doorFast ? 9 : 2.2))); for (const l of CH.leaves) l.pv.rotation.y = -l.sd * CH.doorK * 1.45; CH.doorGlow.intensity = CH.doorK * (9 + 3 * Math.sin(ST().t * 11) * Math.sin(ST().t * 7.3));
    if (CH.doorK > .05 && CH.portal) { CH.portal.t += dt; CH.portal.mat.uniforms.t.value += dt; if (!CH.portal.done || CH.portal.t > (MOB() ? 6 : 2.5)) portalShot(); }
    CH.nearPier.visible = CH.yaw < .15;
    if (CH.rope) { CH.ropeK = Math.max(0, CH.ropeK - dt * .12); const rt = ST().t || 0; CH.rope.rotation.x = Math.sin(rt * 2.1) * .07 * CH.ropeK; CH.rope.position.y = 9.7 + Math.max(0, Math.sin(rt * 4.2)) * .5 * CH.ropeK; }
    CH.aumbryK = lerp(CH.aumbryK, CH.aumbryT, 1 - Math.exp(-dt * 3)); CH.aumbryDoor.rotation.y = -CH.aumbryK * 1.7;
    CH.lampCup.material.emissiveIntensity = CH.lamp.f.kind === "out" ? .05 : .85 + .15 * Math.sin(ST().t * 9);
    if (CH.doorK > .3 && Math.random() < dt * 5) FX.ember(CX - 3.5, 1 + Math.random() * 2, CZ + (Math.random() - .5) * 2, { vy: 1 });
    // no sword until Tomas gives it
    if (!CH.flags.sword) E.sw.visible = false;
    // praying: Elias kneels toward the cross and the altar (or beside his father), not toward the camera
    if (E.anim.cur === "Fixing_Kneeling" && CH.faceT) { const tg = CH.faceT === "tomas" && CH.tomas ? G().wpos({ br: "church", s: CH.tomas.s - .8, lat: CH.tomas.lat }) : CH.crossPos; faceTo(E.g, tg, CH.faceSnap ? 1 : 1 - Math.exp(-dt * 6)); CH.faceSnap = 0; E.g.updateMatrixWorld(true); }
    // Legion: a darkness made of many — shadow figures writhing in black smoke, ember eyes opening and closing
    if (CH.legion && CH.legion.ext) { const L = CH.legion; L.g.visible = CH.legionA > .01; if (L.g.visible) { LEGION.update(L, dt, CH.legionA, g.wpos({ br: "church", s: CH.legionS, lat: -1.4 })); if (CH.fightK > .002) { L.fill.intensity += 14 * CH.fightK; L.light.intensity += 6 * CH.fightK; } }
      if (CH.fight && !CH.fight.done && L.g.visible) updFight(dt); } // [enemies: legion.js]
    else if (CH.legion) { const L = CH.legion; L.g.visible = CH.legionA > .01; if (L.g.visible) { L.t += dt; const w = g.wpos({ br: "church", s: CH.legionS, lat: -1.4 }); L.g.position.set(w.x, w.y, w.z); x.face(L.g, w, -1, .25, 1);
      for (const p of L.parts) { p.anim.update(dt * p.sp); p.g.position.y += Math.sin(L.t * p.sp * 1.3 + p.sp * 9) * .004; p.g.rotation.z = Math.sin(L.t * .7 * p.sp + p.sp * 3) * .08; }
      const A = CH.legionA; L.mats.forEach((m) => { m.opacity = A * .96; m.depthWrite = A > .9; });
      for (const s of L.smoke) { s.material.uniforms.t.value = L.t; s.material.uniforms.a.value = A * (s.userData.front ? .5 : .95); s.quaternion.copy(G().cam.quaternion); s.quaternion.premultiply(_qp.copy(L.g.quaternion).invert()); }
      L.eyes.material.uniforms.t.value = L.t; L.eyes.material.uniforms.a.value = A; L.back.material.opacity = A * (.75 + .25 * Math.sin(L.t * 2.3)); L.back.quaternion.copy(L.smoke[0].quaternion); L.light.intensity = A * (7 + 2 * Math.sin(L.t * 5.1)); L.g.scale.setScalar(.6 + .4 * A);
      if (Math.random() < dt * 12 * A) FX.puff(w.x + (Math.random() - .5) * 3.5, w.y + Math.random() * 6, w.z + (Math.random() - .5) * 1.5, { s: 1.8, life: 2.8, vy: .7, c0: [.03, .015, .03], c1: [.08, .04, .06], a: .65 });
      if (Math.random() < dt * 4) FX.flash(w.x, w.y + 3.2, w.z + 1, 0xc02030, 4 * A, .25, 14); } }
    if (CH.lash) { CH.lash.t += dt; CH.lash.m.material.opacity = Math.max(0, 1 - CH.lash.t / .45); if (CH.lash.t > .45) { root.remove(CH.lash.m); CH.lash = null; } }
  };
  // the west door opens on the valley: render the burning road (from outside the door) into the portal behind it
  function portalShot() { const x = X(), g = G(), R = window.V3DBG && V3DBG.R, P0 = CH.portal; if (!R || !W3.BR.road) return; P0.t = 0; P0.done = 1;
    const br = W3.BR.road, i0 = 0, i1 = Math.min(br.n - 1, Math.round(30 / br.st)); const a = new T.Vector3(br.X[i0], br.Y[i0], br.Z[i0]), b = new T.Vector3(br.X[i1], br.Y[i1], br.Z[i1]); const d = b.clone().sub(a).normalize();
    P0.cam.position.copy(a).addScaledVector(d, -6).add(new T.Vector3(0, 3.2, 0)); P0.cam.lookAt(b.clone().add(new T.Vector3(0, 2.4, 0))); P0.cam.updateMatrixWorld();
    const vis = root.visible, sc = g.scene; mood(false); root.visible = false; const ext = W3.churchExt; if (ext) ext.vis(false); /* [world] the door view looks out from inside the exterior shell */ const prevT = R.getRenderTarget(); R.setRenderTarget(P0.rt); R.render(sc, P0.cam); R.setRenderTarget(prevT); root.visible = vis; if (ext) ext.vis(true); mood(true);
    P0.mat.uniforms.map.value = P0.rt.texture; P0.mat.uniforms.live.value = 1; }
  function mood(inC) { const x = X(), sc = G().scene; if (!x) return;
    if (inC) { saved = saved || { hc: x.hemi.color.clone(), hg: x.hemi.groundColor.clone(), hi: x.hemi.intensity, ac: x.ambL.color.clone(), ai: x.ambL.intensity, mi: x.moon.intensity, mc: x.moon.color.clone(), fc: sc.fog.color.clone(), fn: sc.fog.near, ff: sc.fog.far };
      x.hemi.color.set(0xd8b890); x.hemi.groundColor.set(0x2a1a10); x.ambL.color.set(0x5a4034); x.moon.color.set(0xa8b8ff); sc.fog.color.set(0x140c0a); sc.fog.near = 26; sc.fog.far = 110; }
    else if (saved) { x.hemi.color.copy(saved.hc); x.hemi.groundColor.copy(saved.hg); x.hemi.intensity = saved.hi; x.ambL.color.copy(saved.ac); x.ambL.intensity = saved.ai; x.moon.intensity = saved.mi; x.moon.color.copy(saved.mc); sc.fog.color.copy(saved.fc); sc.fog.near = saved.fn; sc.fog.far = saved.ff; } }
  // camera: side-on in the nave; as you near the chancel it swings west and turns to face the altar and the cross
  CH.cam = function (want, look, dt) {
    const E = G().E; const tgt = CH.yawT != null ? CH.yawT : sstep(20, 27.5, E.s) * .6 - (CH.doorK > .5 ? sstep(9, 3, E.s) * .6 : 0); CH.yaw = lerp(CH.yaw, tgt, 1 - Math.exp(-dt * 1.1)); const yk = CH.yaw;
    const lx = clamp(E.g.position.x, CX + 3.2, CX + 30) + yk * 1.6, ly = 2.45 + E.y * .4 + yk * .2, lz = CZ - .3 * yk;
    const ang = yk * .55, dist = 15.5 + yk * 2; look.set(lx, ly, lz); want.set(lx - Math.sin(ang) * dist, ly + .55, lz + Math.cos(ang) * dist);
  };
  CH.lashTo = function (from, to) { const c = new T.CatmullRomCurve3([from, from.clone().lerp(to, .5).add(new T.Vector3(0, 1.2, 0)), to]); const m = new T.Mesh(new T.TubeGeometry(c, 20, .07, 6), new T.MeshBasicMaterial({ color: 0x400010, transparent: true }));
    if (CH.lash) root.remove(CH.lash.m); root.add(m); CH.lash = { m, t: 0 }; FX.spark(to.x, to.y, to.z, 14, [1, .2, .2], 5); };
  CH.shatter = function () { CH.broken = 1; for (const p of CH.panes) { p.visible = false; FX.spark(p.position.x, p.position.y, p.position.z + .3, 10, [[.6, .65, .7], [.8, .8, .85], [1, .8, .3]][Math.random() * 3 | 0], 5); } };
  CH.legionPos = () => { const w = G().wpos({ br: "church", s: CH.legionS, lat: -1.4 }); return new T.Vector3(w.x, w.y, w.z); };
  // ---- [r5] the Legion fight: played, three phases, each attack telegraphed by its body (legion.js atkCurve) and a ring on the floor ----
  // Its flesh does not feel the blade; its eyes do (LEGION.update bursts the nearest open eye when Elias's sword lands).
  // Phase 1 grasps (guard, or step back); 2 adds the slam (jump it: the floor is struck, no guard holds); 3 adds the smoke
  // it retches (get clear). Burst `goal` eyes and it recoils; beaten down to one heart, the story goes on all the same
  // (the prologue never kills him here, so it cannot wall a player). No allocation per frame.
  function fHurt(F, d, noBlock) { const g = G(), E = g.E; if (E.inv > 0 || E.st === "roll" || E.dead) return;
    if (E.hp - d < 1 && !(E.st === "guard" && !noBlock)) { F.done = 1; F.lost = 1; E.hp = 1; g.redFlash = .8; g.shake = 1.2; g.sfx("hurt"); E.vy = 5; E.onG = 0; E.vs = -Math.sign(CH.legionS - E.s) * 6; E.anim.play("Hit_Chest", { once: 1, restart: 1 }); return; }
    g.hurtPlayer(d, CH.legionS - E.s, noBlock); }
  function updFight(dt) { const F = CH.fight, g = G(), E = g.E, L = CH.legion, S = ST(); F.t += dt;
    E.s = clamp(E.s, 3.5, 27); const lp = CH.legionPos(), dist = Math.hypot(E.g.position.x - lp.x, E.g.position.z - lp.z);
    if (S.focus) S.focus.set((E.g.position.x + lp.x) / 2, 3.2, (E.g.position.z + lp.z) / 2);
    const burst = F.n0 - L.eyesLeft; if (burst !== F.burst) { F.burst = burst; if (burst > 0) g.toast("Eyes put out: " + Math.min(burst, F.goal) + " / " + F.goal, 1.6); }
    F.ph = burst >= F.goal * 2 / 3 ? 3 : burst >= F.goal / 3 ? 2 : 1;
    if (F.ph !== F.lastPh) { if (F.lastPh) { g.shake = .9; g.sfx("growl", 1.4); g.toast(F.ph === 2 ? "It rears up. When its arms go high, JUMP: the floor itself is struck." : "It retches smoke from its mouths: get clear of it.", 3.4); } F.lastPh = F.ph; }
    if (burst >= F.goal || F.t > 100) { F.done = 1; F.won = burst >= F.goal; return; }
    if (L.atk < 0) { F.next -= dt; if (F.next <= 0) { const pool = F.ph === 1 ? FP1 : F.ph === 2 ? FP2 : FP3;
        let k = pool[Math.random() * pool.length | 0]; if (k === F.lastK && Math.random() < .6) k = pool[(pool.indexOf(k) + 1) % pool.length]; F.lastK = k;
        L.anim.play(k === "slam" ? "Slam" : k === "spit" ? "Spit" : "Grab"); F.hitN = 0; F.tick = 0; F.boom = 0; F.next = [2.3, 1.8, 1.45][F.ph - 1] + Math.random() * .7;
        // the warning on the floor: the reach of what is coming, dim (the strike flashes it bright)
        if (FX.ring) FX.ring(lp.x, lp.y + .06, lp.z + 1.2, k === "slam" ? 5.8 : k === "spit" ? 7.5 : 6.2, k === "spit" ? 0x60ff70 : 0xff3018, k === "slam" ? .6 : .45, { op: .35 }); } return; }
    const t = L.atk, K = L.atkK;
    if (K === "grab" && t > .25 && t < .55 && !F.hitN && dist < 6.2 && E.y < 2) { F.hitN = 1; fHurt(F, 1, 0); }
    if (K === "slam") { if (t > .6 && !F.boom) { F.boom = 1; g.shake = 1.3; g.sfx("boom", .9); if (FX.ring) FX.ring(lp.x, lp.y + .06, lp.z + 1.2, 6.2, 0xffa040, .5, { op: .9 });
        for (let i = 0; i < 10; i++) { const a = i / 10 * 6.28; FX.puff(lp.x + Math.cos(a) * 3, lp.y + .2, lp.z + 1.2 + Math.sin(a) * 2, { s: .9, life: 1.4, vy: .4, c0: [.3, .26, .22], c1: [.15, .13, .12], a: .55 }); } }
      if (t > .6 && t < .82 && !F.hitN && dist < 5.8 && E.y < .45) { F.hitN = 1; fHurt(F, 2, 1); } }
    if (K === "spit" && t > .5 && t < 1.5 && dist < 7.5 && E.y < 2.5) { F.tick -= dt; if (F.tick <= 0) { F.tick = .7; fHurt(F, 1, 1); } } }
  const FP1 = ["grab"], FP2 = ["grab", "slam", "slam"], FP3 = ["grab", "slam", "spit"];
  CH.legionFight = function* () { const g = G(), S = ST(), E = g.E, L = CH.legion; if (!L || !L.ext) return { won: 1 };
    const n0 = L.eyesLeft, goal = Math.max(4, Math.min(9, Math.round(n0 * .4)));
    CH.fight = { t: 0, next: 2.0, n0, goal, burst: 0, ph: 1, lastPh: 0, done: 0 }; CH.fightKT = 1; S.mus = "boss"; S.focus = CH._ff || (CH._ff = new T.Vector3()); S.focus.set(14, 3.2, CZ); S.focusKT = .55; S.zoomT = 1.18;
    E.hp = Math.max(E.hp, Math.min(E.maxhp, 5)); S.freeE();
    g.toast("Strike at its eyes: put out " + goal + ". Guard its grasp, or step back out of reach.", 4.5);
    yield () => CH.fight.done; const F = CH.fight; CH.fightKT = 0; S.lockE(); E.vs = 0; return F; };

  // ---------------- the Prologue ----------------
  const stages = ["intro", "mira", "family", "attack", "fight", "legion", "vigil", "exit"];
  CH.begin = function (from = "intro") { const g = G(), E = g.E, x = X(), S = ST(); CH.buildCast();
    E.br = "church"; E.s = 27.6; E.lat = 0; E.latT = 0; E.y = 0; E.vs = 0; E.f = 1; E.hp = E.maxhp; x.came = {}; x.snapCam = 1; x.areaT = 0;
    g.checkpoint = { br: "church", s: 14, name: "the church of St Lucy" }; S.lockE(); S.kneelE(); CH.faceT = "altar"; CH.faceSnap = 1; S.black = 1; S.blackT = 1; S.mus = "adoramus";
    S.run(prologue(Math.max(0, stages.indexOf(from))), "prologue"); };
  function clearFoes() { return !G().foes.some((e) => e.br === "church" && e.alive && !e.subdued && !e.gone); }
  function spawnC(kind, s) { const e = G().spawn(kind, "church", s); e.active = 1; e.st = kind === "imp" ? "hover" : kind === "hound" ? "prowl" : "chase"; const w = G().wpos(e); FX.puff(w.x, w.y + 1, w.z, { s: 1.5, life: 1.5, vy: 1, c0: [.1, .05, .08], c1: [.2, .1, .1], a: .7 }); return e; }
  function purgeFoes() { for (const e of G().foes) if (e.br === "church" && e.alive && !e.gone) { e.alive = 0; if (G().destroyFoe) G().destroyFoe(e); else if (e.m && e.m.g) e.m.g.visible = false; } }
  function* prologue(from) {
    const g = G(), E = g.E, S = ST(), Mi = CH.mira, Tm = CH.tomas, An = CH.anselm, Ct = CH.count;
    const place = (a, s, lat, f, vis = 1) => { a.s = s; a.lat = lat; a.f = f; a.vis = vis; a.tgt = null; a.carry = null; a.y = 0; };
    const later = (st) => from <= stages.indexOf(st);
    // a clean slate: nobody in the church but Elias, everyone alive and standing, every candle lit, glass whole
    for (const a of [Mi, Tm, An, Ct]) { place(a, 0, 0, 1, 0); a.idle = "Idle_Loop"; a.m.anim.play("Idle_Loop", { restart: 1 }); }
    CH.darkT = 0; CH.dark = from >= 5 ? 1 : 0; CH.legionA = 0; CH.legionS = 17.6; CH.fight = null; CH.fightKT = 0; if (CH.legion && CH.legion.eyeD) { for (const e of CH.legion.eyeD) e.dead = 0; CH.legion.eyesLeft = CH.legion.eyeD.length; } CH.doorT = 0; CH.aumbryT = 0; CH.pyx.visible = true; E.lying = 0;
    for (const c of CH.cands) { const on = c !== CH.topCandle && !c.stripped; c.f.kind = on ? c.f.k0 : "out"; if (c.flame) c.flame.on = on ? 1 : 0; } CH.broken = 0; for (const p of CH.panes) p.visible = true;
    if (from > 0) { S.black = 0; S.blackT = 0; CH.faceT = null; CH.yawT = null; CH.raysT = 0; S.boxT = 0; S.zoomT = 1; S.focusKT = 0; S.freeE(); E.anim.play("Idle_Loop", { restart: 1 }); } // debug starts skip the card
    if (from >= 2) { place(Mi, 15, -.6, -1); S.pose(Mi, "Idle_Loop"); CH.light(CH.topCandle, 1); }
    if (from >= 3) { place(Tm, 11.4, .2, 1); place(An, 9.8, .3, 1); CH.flags.sword = 1; E.s = 12.6; S.freeE(); }
    else { CH.flags.sword = 0; if ("hasSword" in g) g.hasSword = 0; } // before Tomas's gift Elias carries only the pilgrim staff
    if (from === 4) { for (const c of CH.cands) if (c !== CH.lamp) { c.f.kind = "out"; if (c.flame) c.flame.on = 0; } CH.darkT = 1; CH.dark = 1; CH.broken = 1; for (const p of CH.panes) p.visible = false; place(Mi, 14.8, -.6, -1); S.pose(Mi, "Crouch_Idle_Loop"); }
    if (from >= 5) { for (const c of CH.cands) if (c !== CH.lamp) CH.light(c, 0); CH.darkT = 1; place(Ct, .8, .3, 1); CH.shatter(); }
    if (from >= 7) { place(Tm, 14.3, .1, 1); Tm.m.anim.play("Death01", { once: 1, at: .99 }); Tm.idle = "Death01"; place(An, 22.4, .3, -1); An.m.anim.play("Death01", { once: 1, at: .99 }); An.idle = "Death01"; CH.light(CH.lamp, 0); }
    if (from >= 6) { Mi.vis = 0; Ct.vis = 0; CH.pyx.visible = false; CH.aumbryT = 1; }

    if (later("intro")) {
      S.boxT = 1; S.zoomT = .95; CH.yawT = 1; S.focus = CH.crossPos; S.focusKT = .12;
      yield* S.card("MERCY", "The church of St Lucy, Valcorvo. The night of Holy Thursday, in the Year of Our Lord 1300.", 5.6);
      yield* S.fade(0, 3.4); yield 1.6; // let the church breathe: the lamps, the moonlight, the boy at prayer
      yield* S.holdSeq("pray", [[0, "", "Adoramus te, Christe, et benedicimus tibi,", 1], [2.8, "", "quia per sanctam crucem tuam redemisti mundum.", 1], [5.6, "", "We adore You, O Christ, and we bless You,", 1], [8.4, "", "because by Your holy Cross You have redeemed the world.", 1]], 11.2,
        { onP: (p) => { CH.raysT = p; } });
      yield 2.2; CH.raysT = 0; yield 1.2; S.focusKT = 0; S.zoomT = 1; S.boxT = 0; CH.yawT = null; yield 1.4; CH.faceT = null; S.freeE(); g.toast("Walk with {move}.", 4);
    }
    if (later("mira")) {
      yield 2.4; CH.doorT = 1; g.sfx("step", 2); place(Mi, .5, .3, 1); S.mus = "ave"; yield 1.0;
      S.go(Mi, Math.max(1.5, E.s - 1.4), 2.6, "Jog_Fwd_Loop"); yield () => Mi.tgt == null || Math.abs(Mi.s - E.s) < 1.6; Mi.tgt = null; S.pose(Mi, "Idle_Loop"); Mi.f = Math.sign(E.s - Mi.s) || 1; yield .5; CH.doorT = 0;
      S.pose(Mi, "Idle_Talking_Loop"); yield* S.say([["MIRA", "Elias! Papa says we leave at first light! Rome, Elias. Rome!"]]); S.pose(Mi, "Idle_Loop"); yield .9;
      yield* S.walk(Mi, 15.0, 2.4, "Jog_Fwd_Loop"); Mi.f = -1; Mi.lat = -.6; yield .7;
      for (let i = 0; i < 3; i++) { for (let k = 0; k < 26; k++) { Mi.y = Math.sin(k / 26 * Math.PI) * .28; yield 1 / 60; } yield .18; } Mi.y = 0; yield .6;
      Mi.f = 1; S.pose(Mi, "Idle_Talking_Loop"); yield* S.say([["MIRA", "Mamma's candle is the top one. I can't reach it…"]]); S.pose(Mi, "Idle_Loop"); Mi.f = -1;
      yield* S.interact("Lift her", "church", 14.6, 1.4);
      S.lockE(); yield* S.walkE(13.85, 1.2); E.f = 1; E.anim.play("Spell_Simple_Idle_Loop", { fade: .4 }); place(Mi, 14.12, -.45, 1); Mi.toward = -.6; S.pose(Mi, "Idle_Loop"); yield .4;
      for (let k = 0; k < 60; k++) { const t = k / 59; Mi.y = t * t * (3 - 2 * t) * 1.02; yield 1 / 60; } yield .5; S.pose(Mi, "Interact", { once: 1, restart: 1 }); yield 1.1;
      CH.light(CH.topCandle, 1); g.sfx("pick"); g.goldFlash = .25; yield 1.6; S.pose(Mi, "Idle_Loop"); yield .6;
      yield* S.say([["MIRA", "For Mamma. Do you think she can see it?"]]); yield .8;
      yield* S.say([["ELIAS", "We pray for her, Mira. And she prays for us."]]); yield .6;
      yield* S.say([["MIRA", "Then she'll pray for us all the way to Rome."]]); yield .5;
      for (let k = 0; k < 50; k++) { const t = k / 49; Mi.y = (1 - t * t * (3 - 2 * t)) * 1.02; yield 1 / 60; } place(Mi, 15.0, -.6, -1); Mi.toward = .3; yield .4; S.freeE();
    }
    if (later("family")) {
      yield 2.0; CH.doorT = 1; g.sfx("step", 2); place(Tm, .4, .4, 1); place(An, .1, -.1, 1); yield 1.2;
      S.go(Tm, 11.4, 1.25); yield 1.1; S.go(An, 9.8, 1.05); yield () => Tm.tgt == null && An.tgt == null; yield .4; CH.doorT = 0; Tm.f = 1; An.f = 1; yield .8;
      Tm.m.anim.play("Idle_Talking_Loop", { fade: .3 }); yield* S.say([["TOMAS", "There you are, both of you. Elias, come here. I have something for you."]]); S.pose(Tm, "Idle_Loop");
      yield* S.interact("Take it", "church", Tm.s + .4, 1.4);
      S.lockE(); E.f = Math.sign(Tm.s - E.s) || -1; yield .6; Tm.m.anim.play("Interact", { once: 1, restart: 1 }); yield .9;
      CH.flags.sword = 1; if ("hasSword" in g) g.hasSword = 1; g.sfx("block", .5); yield 1.0; Tm.m.anim.play("Idle_Talking_Loop", { fade: .3 });
      yield* S.say([["TOMAS", "My father's sword. He carried it home from the wars, hung it over the door, and never drew it in anger again."]]); yield .7;
      yield* S.say([["TOMAS", "Pray God you never need it. But the road to Rome is long, and a brother keeps his sister safe."]]); S.pose(Tm, "Idle_Loop"); yield 1.0;
      An.m.anim.play("Idle_Talking_Loop", { fade: .3 }); S.mus = "adoramus"; /* [AUDIO r4] the blessing gets the monks' chant */ yield* S.say([["FATHER ANSELM", "Before a journey, a blessing. Kneel, children."]]); S.pose(An, "Idle_Loop"); yield .5;
      E.f = -1; S.go(Mi, E.s + .75, 1.6); S.go(Tm, E.s - .1, 1.0); yield () => Mi.tgt == null && Tm.tgt == null; Mi.lat = -.35; Tm.lat = .6; Mi.f = -1; Tm.f = -1; yield .4; S.kneelE(); yield .5; S.pose(Mi, "kneel"); yield .4; S.pose(Tm, "kneel"); yield .9; An.f = 1; An.m.anim.play("Spell_Simple_Idle_Loop", { fade: .6 }); S.boxT = 1; yield 1.0;
      yield* S.say([["FATHER ANSELM", "Benedicat vos omnipotens Deus, Pater, et Filius, et Spiritus Sanctus."]]); yield .6; yield* S.say([["", "Amen."]]); yield 1.6;
      S.pose(An, "Idle_Loop"); yield .6; S.pose(Tm, "Idle_Loop"); S.mus = ""; S.boxT = 0; yield 1.4;
    }
    if (later("attack")) {
      // the tension builds: silence, the wind, a bell that no one rings, then the candles die one by one
      yield 1.6; g.sfx("bell", .7); CH.ropeK = 1; yield 2.6; S.pose(Tm, "Idle_Loop"); Tm.f = -1; An.f = -1; yield 1.2; g.sfx("bell", 1.0); CH.ropeK = 1; yield 1.8;
      g.sfx("bell", 1.2); g.sfx("boom", .5); g.shake = 1; CH.ropeK = 1; yield 2.4; S.mus = "dread";
      An.m.anim.play("Idle_Talking_Loop", { fade: .3 }); yield* S.say([["FATHER ANSELM", "The bell… It was bound at the Gloria tonight; no bell may ring until Easter. And no one is at the rope."]]); S.pose(An, "Idle_Loop"); yield 1.0;
      E.anim.play("Idle_Loop", { fade: .3 }); E.f = 1; S.pose(Mi, "Crouch_Idle_Loop"); S.go(Mi, 14.8, 1.8); yield .8;
      { const cs = CH.cands.filter((c) => c !== CH.lamp && c.f.kind !== "out").sort((a, b) => b.x - a.x); let i = 0;
        for (const c of cs) { CH.light(c, 0); g.sfx("step", .5); CH.darkT = Math.min(1, CH.darkT + .9 / cs.length); yield i++ < 4 ? 1.0 : .45; } }
      CH.darkT = 1; yield 1.8;
      yield* S.say([["FATHER ANSELM", "The sanctuary lamp still burns. He is here. Do not be afraid."]]); yield 1.6;
      CH.doorFast = 1; CH.doorT = 1; g.whiteFlash = .8; g.shake = 1.4; g.sfx("boom"); FX.flash(CX - 1, 2, CZ, 0xff7a2a, 30, .8, 20); place(Ct, .8, .3, 1); S.pose(Ct, "Idle_Loop"); yield 1.1; CH.doorFast = 0;
      yield* S.say([["COUNT RUGGERO", "Good evening, Father Anselm. I have come for what you keep behind that little door."], ["FATHER ANSELM", "You will not touch Him, Ruggero."], ["COUNT RUGGERO", "Then I will take something else."]]);
      CH.shatter(); g.sfx("block", 1.4); g.sfx("shriek"); g.shake = 1; spawnC("imp", 6); spawnC("imp", 21);
      yield* S.say([["TOMAS", "Elias! Stay by your sister!"]]);
      S.go(An, 28.6, 2.2); An.lat = -1.0; S.go(Tm, 15.6, 2.2); Tm.lat = .3; S.pose(Mi, "Crouch_Idle_Loop");
    }
    if (later("fight")) {
      S.mus = "battle"; S.freeE(); E.flasks = Math.max(E.flasks, 3); g.toast("Strike with {attack}. Three strikes make a combo; {heavy} is a heavy blow.", 5);
      const waves = [() => { spawnC("imp", 6); spawnC("imp", 21); },
        () => { g.toast("Guard with {guard}, roll with {roll}, holy water with {water}. Hold {pray} to pray when hurt.", 5.5); spawnC("cultist", 2.5); spawnC("imp", 9); spawnC("imp", 24); },
        () => { spawnC("hound", 1.5); spawnC("hound", 3); spawnC("imp", 22); }];
      for (let w = 0; w < waves.length; w++) { CH.wave = w;
        if (w > 0 || !G().foes.some((e) => e.br === "church" && e.alive && !e.gone)) waves[w]();
        for (;;) { yield () => clearFoes() || E.dead; if (!E.dead) break;
          // fallen: when he wakes, the same wave comes again (whatever was already slain of it returns)
          yield () => !E.dead && E.br === "church"; purgeFoes(); E.flasks = Math.max(E.flasks, 3); yield 1.2; g.toast("Again. They come again.", 2.2); waves[w](); }
        yield .8; }
      CH.wave = -1;
    }
    if (later("legion")) {
      S.lockE(); S.mus = "dread"; S.boxT = 1; yield* S.fade(1, .5);
      E.s = 10.2; E.f = 1; E.vs = 0; E.anim.play("Sword_Idle"); place(Mi, 14.6, -.5, -1); S.pose(Mi, "Crouch_Idle_Loop"); place(Tm, 13.4, .1, 1); S.pose(Tm, "Idle_Loop"); place(Ct, 3.4, .5, 1); place(An, 28.9, -1.0, -1); S.pose(An, "Idle_Loop");
      purgeFoes(); X().snapCam = 1;
      yield* S.fade(0, .6);
      S.focus = P(15.2, 3.4, -.6); S.focusKT = 1; S.zoomT = 1.34;
      yield* S.say([["COUNT RUGGERO", "Enough. Legion. Come and take what is mine."]]);
      g.sfx("growl", 1.4); g.shake = 1.2; for (let i = 0; i < 90; i++) { CH.legionA = i / 90; yield 1 / 60; } CH.legionA = 1; CH.legion.anim.play("Idle_Loop");
      yield* S.say([["", "It towers over the arches: not one thing but many, faces and limbs knotted in smoke, a darkness made of many. The lamps shrink from it."], ["LEGION", "My name is Legion: for we are many."]]);
      // [r5] played, not shown: Anselm names the weak point, Elias has the field until the eyes are put out (or he is beaten down)
      yield* S.say([["FATHER ANSELM", "Its eyes, Elias! The flesh is nothing; strike at the eyes!"]]);
      { const F = yield* CH.legionFight(); yield .5;
        yield* S.say([F.won ? ["", "Its eyes burst and weep smoke. It shrieks, and turns from Elias to the ones he would protect."] : ["", "Elias is beaten to his knees. It does not finish him. It turns to the ones he would protect."]]); }
      E.anim.play("Sword_Idle"); E.f = 1; S.focus = P(15.2, 3.4, -.6); S.focusKT = 1; S.zoomT = 1.34; S.mus = "dread";
      // the lash: Tomas throws himself between it and his daughter
      CH.legion.anim.play("Spell_Simple_Shoot", { once: 1, restart: 1 }); S.go(Tm, 14.3, 6, "Jog_Fwd_Loop"); yield .35;
      { const w = G().wpos(Tm); CH.lashTo(CH.legionPos().add(new T.Vector3(0, 3.2, 0)), new T.Vector3(w.x, w.y + 1.2, w.z)); }
      g.whiteFlash = .6; g.shake = 1.6; g.hitstop = .25; g.sfx("hurt"); g.sfx("growl"); Tm.tgt = null; Tm.f = 1; Tm.m.anim.play("Death01", { once: 1, restart: 1 }); Tm.idle = "Death01"; yield 1.8;
      yield* S.say([["MIRA", "PAPA!"]]); yield .6;
      S.go(Ct, 14.0, 3.4); yield () => Ct.tgt == null; Ct.f = -1; yield .2; Mi.carry = Ct; Mi.m.anim.play("Jump_Loop"); g.sfx("shriek", .6);
      yield* S.say([["MIRA", "Elias! ELIAS!"]]);
      E.anim.play("Jog_Fwd_Loop"); E.f = 1; for (let i = 0; i < 18; i++) { E.vs = 6; yield 1 / 60; } E.vs = 0;
      { const w = G().wpos(E); CH.lashTo(CH.legionPos().add(new T.Vector3(0, 3.2, 0)), new T.Vector3(w.x, w.y + 1.2, w.z)); }
      g.sfx("hurt"); g.shake = 1.4; g.redFlash = .6; E.vy = 5; E.onG = 0; for (let i = 0; i < 24; i++) { E.vs = -6; yield 1 / 60; } E.vs = 0; E.anim.play("Death01", { once: 1, restart: 1 }); E.lying = 1; yield 1.2;
      yield* S.say([["COUNT RUGGERO", "Your father died for a box of bread. I will give this child a better father."]]);
      Ct.f = -1; yield* S.walk(Ct, .5, 2.6); CH.doorT = 1; yield .3; g.sfx("step", 1.4); yield .3; Ct.vis = 0; Mi.vis = 0; Mi.carry = null; g.sfx("boom", .4);
      yield* S.say([["", "Hooves on the stones outside: many riders, going south. Then only the fire."]]); CH.doorT = 0;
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
      CH.holdLat = Tm.lat - .62; CH._hlT0 = G().time; CH._hlT1 = null; yield* S.walkE(Tm.s - .85, 1.2); // [anim] he steps to his father's side (no teleport)
      S.lockE(); E.f = 1; S.kneelE(); CH.faceT = "tomas"; CH.holdHand = 1; CH._hhT0 = null; CH._hhOut = null; CH.tomasDead = null; CH._tbFor = null; S.mus = "requiem"; S.boxT = 1; S.zoomT = .46; S.focus = P(Tm.s - .1, .75, Tm.lat - .3); S.focusKT = 1; // [anim] two-shot on the hands and faces; [r5] wide enough for Tomas's legs inside the letterbox, Anselm in frame
      An.f = -1; An.s = Tm.s + .75; An.lat = Tm.lat - .75; S.pose(An, "kneel"); An.toward = .4; // [r5] Anselm kneels at Tomas's head, beside him (was 1.9 m away, half off-screen)
      yield* S.holdSeq("stay with him", [[0, "TOMAS", "Elias… is she…?"], [3.4, "ELIAS", "They took her, Papa."], [6.8, "TOMAS", "Then bring her home. Promise me."], [10.2, "ELIAS", "I promise. I promise."],
        [13.6, "FATHER ANSELM", "Per istam sanctam unctionem et suam piissimam misericordiam, indulgeat tibi Dominus quidquid deliquisti.", 1, () => { An.m.anim.play("Interact", { once: 1, restart: 1, speed: .5 }); const w = G().wpos(Tm); FX.holy(w.x, w.y + .5, w.z, 14, .8); }],
        [18.0, "", "Through this holy anointing and His most tender mercy, may the Lord forgive you whatever you have done wrong.", 1],
        [22.6, "TOMAS", "Don't let them teach you to hate, son. Hate is theirs…"], [26.4, "TOMAS", "…tell Mira… your mother… we…"]], 30,
        { heart: 1, onP: (p) => { S.dimT = p * .5; } });
      CH.tomasDead = G().time; // [anim] his breath stops; grip and head go slack (handHold)
      yield 3.4; S.dimT = .3;
      yield* S.say([["FATHER ANSELM", "Elias. Listen. My strength is going."],
        ["FATHER ANSELM", "Take this letter to Rome, to the Cardinal Penitentiary, before Easter. Ruggero has sold himself to the Father of Lies. He goes to Rome for the Jubilee, and he means harm to all of it."],
        ["FATHER ANSELM", "Whatever the Enemy promises you, it is a lie. Christ has already won. Go with God, my son."], ["FATHER ANSELM", "In manus tuas, Domine, commendo spiritum meum."]]);
      An.m.anim.play("Death01", { once: 1, restart: 1, speed: .5 }); An.idle = "Death01"; yield 2.2; CH.light(CH.lamp, 0); yield 1.6;
      yield* S.say([["", "Father Anselm is dead. The sanctuary lamp goes out: there is no longer anything in the aumbry for it to keep watch over."]]);
      CH._hhOut = G().time; CH._hlT1 = G().time; CH.faceT = null; /* [anim] the hand-hold lets go smoothly; handHold clears holdHand */ S.dimT = 0; S.boxT = 0; S.zoomT = 1; S.focusKT = 0; S.freeE(); g.toast("Take your father's chisel.", 3.5);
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
  CH.leave = function () { const g = G(), E = g.E, x = X(), S = ST(); S.flags.prologueDone = 1; if (window.SAVE) SAVE.setFlag("prologueDone"); S.mus = null; S.boxT = 0; S.dimT = 0; S.zoomT = 1; S.focusKT = 0; CH.faceT = null; CH.holdHand = 0;
    E.br = "road"; E.s = 3; E.lat = 0; E.y = 0; E.vs = 0; E.f = 1; E.hp = E.maxhp; E.flasks = E.maxFl; E.lying = 0; x.came = {}; x.snapCam = 1; g.checkpoint = { br: "road", s: 3, name: "the road" };
    E.st = "free"; E.anim.play("Idle_Loop", { restart: 1 }); x.startGame();
    // [church r5] he walks out of the church's own door (the exterior's portal stands over road s = 0): a short establishing shot
    if (CH.ext) { E.s = .1; CH.exitT = 3.4; x.snapCam = 1; S.run((function* () { yield .35; yield* S.walkE(2.6, 1.6); S.freeE(); })(), "exitDoor"); } };
  // ---------------- St Lucy seen from outside (world.js placeChurch calls this at the head of the road) ----------------
  // The same church as the interior, at the level's scale (uniform, so every proportion matches inside): a Romanesque
  // ashlar front with a round-arched portal (the door Elias walks out of; its leaves stand open inward), an oculus, a
  // bell-cote (campanile a vela) with its bell on the gable, the plain south flank with the interior's three small
  // round-headed windows (CH.southWin), the north aisle under its lean-to, square chancel and apse, coppi roofs.
  // The attack: every window broken (CH.shatter), soot above them and round the portal, a smouldering breach in the
  // south roof by the chancel. All static: one merged mesh per material (~10 draws), no per-frame work.
  // Local frame: origin on the door sill, +z out of the door, the nave runs to -z, +x is the north side.
  CH.buildExterior = function (o) {
    const sc = clamp((o.nave || 20) / 33.9, .55, .9), NW = 4.8, WT = 9.8, RG = 13.4, FL = 33.9, TH = .7, AX = 8.8, AH = 5.8, AJ = 7.1, TLc = 2 / sc;
    const g = new T.Group(); g.name = "churchExterior";
    // the facade stands 1.8 m nearer the road than the door point, so the road's first metres (s = 0) lie inside the door
    g.position.set(o.x + Math.sin(o.ry) * 1.8, o.y, o.z + Math.cos(o.ry) * 1.8); g.rotation.y = o.ry; g.scale.setScalar(sc);
    const soot = ctex(128, 128, (c, w, h) => { const r = c.createRadialGradient(w / 2, h * .62, 2, w / 2, h * .62, w / 2); r.addColorStop(0, "rgba(8,5,4,.92)"); r.addColorStop(.45, "rgba(12,8,6,.6)"); r.addColorStop(1, "rgba(14,10,8,0)"); c.fillStyle = r; c.fillRect(0, 0, w, h);
      for (let i = 0; i < 40; i++) { c.fillStyle = `rgba(6,4,3,${.08 + Math.random() * .12})`; const x = w * (.3 + Math.random() * .4); c.fillRect(x, 0, 1 + Math.random() * 3, h * (.35 + Math.random() * .4)); } });
    const MX = {
      ash: pbr("ashlar", { color: 0xd8ccb6 }), trim: pbr("ashlar", { color: 0x9c8e7a }), wood: pbr("wood", { color: 0x4e3e34 }),
      roof: window.MATS ? MATS.mat("roof", { color: 0xc49a80 }) : new T.MeshStandardMaterial({ color: 0x9a5a3a, roughness: .9 }),
      dark: new T.MeshBasicMaterial({ color: 0x050304 }), darkB: new T.MeshBasicMaterial({ color: 0x0a0605, side: T.BackSide }),
      char: new T.MeshStandardMaterial({ color: 0x15100e, roughness: 1 }), iron: new T.MeshStandardMaterial({ color: 0x2a2624, roughness: .6, metalness: .7 }),
      bronze: new T.MeshStandardMaterial({ color: 0x7c5c34, roughness: .4, metalness: .9 }),
      glass: new T.MeshStandardMaterial({ color: 0xa8b4b8, roughness: .12, metalness: .4, transparent: true, opacity: .6, side: T.DoubleSide, depthWrite: false }),
      soot: new T.MeshBasicMaterial({ map: soot, transparent: true, depthWrite: false, polygonOffset: true, polygonOffsetFactor: -2, polygonOffsetUnits: -2 }) };
    const GE = {}; for (const k in MX) GE[k] = [];
    const _m = new T.Matrix4(), _q = new T.Quaternion(), _e = new T.Euler(), _one = new T.Vector3(1, 1, 1), _p = new T.Vector3();
    const add = (k, geo, x, y, z, rx = 0, ry = 0, rz = 0) => { _e.set(rx, ry, rz, "YXZ"); _q.setFromEuler(_e); _m.compose(_p.set(x, y, z), _q, _one); const ng = geo.index ? geo.toNonIndexed() : geo; if (ng !== geo) geo.dispose(); ng.applyMatrix4(_m); GE[k].push(ng); return ng; };
    const bx = (k, w, h, d, x, y, z, rx, ry, rz) => { const b = new T.BoxGeometry(w, h, d), uv = b.attributes.uv, n = b.attributes.normal;
      for (let i = 0; i < uv.count; i++) { const ax = Math.abs(n.getX(i)), ay = Math.abs(n.getY(i)); const [a, c] = ax > .5 ? [d, h] : ay > .5 ? [w, d] : [w, h]; uv.setXY(i, uv.getX(i) * a / TLc, uv.getY(i) * c / TLc); }
      return add(k, b, x, y, z, rx, ry, rz); };
    const ext = (k, sh, depth, x, y, z, ry = 0, seg = 16) => add(k, uvS(new T.ExtrudeGeometry(sh, { depth, bevelEnabled: false, curveSegments: seg }), 1 / TLc, 1 / TLc), x, y, z, 0, ry);
    const ring = (r0, r1, a0 = 0, a1 = Math.PI) => { const s = new T.Shape(); s.absarc(0, 0, r1, a0, a1, false); s.absarc(0, 0, r0, a1, a0, true); return s; };
    const arched = (w, h, y0 = 0) => { const s = new T.Shape(), r = w / 2; s.moveTo(-r, y0); s.lineTo(r, y0); s.lineTo(r, y0 + h); s.absarc(0, y0 + h, r, 0, Math.PI, false); s.lineTo(-r, y0); return s; };

    // ---- the west front: gable of the nave, half-gable of the north aisle, the portal and the oculus cut through ----
    const fs = new T.Shape(); fs.moveTo(-NW, 0); fs.lineTo(-1.15, 0); fs.lineTo(-1.15, 2.6); fs.absarc(0, 2.6, 1.15, Math.PI, 0, true); fs.lineTo(1.15, 0); fs.lineTo(AX, 0);
    fs.lineTo(AX, AH); fs.lineTo(NW, AJ); fs.lineTo(NW, WT); fs.lineTo(0, RG); fs.lineTo(-NW, WT); fs.lineTo(-NW, 0);
    { const oc = new T.Path(); oc.absarc(0, 8.1, .95, 0, Math.PI * 2, true); fs.holes.push(oc); }
    ext("ash", fs, TH, 0, 0, -TH, 0, 24);
    // portal: jambs, a moulded arch of voussoirs (two orders) proud of the wall, a stone sill and a step down to the road
    for (const sd of [-1, 1]) { bx("trim", .42, 2.6, .34, sd * 1.36, 1.3, .12); bx("trim", .3, 2.5, .2, sd * 1.72, 1.25, .06); bx("trim", .62, .22, .4, sd * 1.36, 2.62, .14); }
    ext("trim", ring(1.15, 1.58), .34, 0, 2.6, -.04, 0, 20); ext("trim", ring(1.58, 1.9), .22, 0, 2.6, -.04, 0, 20);
    bx("trim", 4.4, .32, 1.1, 0, -.15, .52); bx("trim", 2.3, .06, TH + .1, 0, .0, -TH / 2);
    // the leaves stand open, swung in against the reveals; beyond them the dark nave (an inside-out box: nothing to see through)
    { const lf = new T.Shape(); lf.moveTo(0, 0); lf.lineTo(1.12, 0); lf.lineTo(1.12, 2.6); lf.absarc(0, 2.6, 1.12, 0, Math.PI / 2, false); lf.lineTo(0, 0);
      for (const sd of [-1, 1]) { const q = ext("wood", lf, .09, 0, 0, 0, 0, 10); q.translate(-1.12, 0, 0); if (sd < 0) q.scale(-1, 1, 1); q.rotateY(sd * -1.62); q.translate(sd * 1.1, 0, -TH - .05);
        for (const yy of [.5, 1.6, 2.6]) { const s = bx("iron", .04, .08, 1.0, 0, yy, 0); s.translate(0, 0, 0); s.rotateY(0); s.translate(sd * 1.0, 0, -TH - .6); } }
      bx("darkB", 2.5, 4.2, 6, 0, 2.1, -TH - 2.95); }
    // oculus: a stone ring with a wheel of eight spokes, the dark church behind it (its glass is gone)
    ext("trim", ring(.95, 1.25, 0, Math.PI * 2), .3, 0, 8.1, -.1, 0, 24);
    for (let i = 0; i < 4; i++) bx("trim", 1.9, .09, .12, 0, 8.1, -.2, 0, 0, i * Math.PI / 4);
    bx("dark", 2, 2, .05, 0, 8.1, -TH + .05);
    // pilaster strips (lesene) at the corners and between nave and aisle, a moulded cornice up both rakes of the gable
    for (const x of [-NW + .3, NW - .05, AX - .3]) bx("ash", .6, x > NW + 1 ? AH : WT, .16, x, (x > NW + 1 ? AH : WT) / 2, .08);
    { const ra = Math.atan2(RG - WT, NW), rl = Math.hypot(NW, RG - WT) + .5; for (const sd of [-1, 1]) bx("trim", rl, .3, .34, sd * NW / 2, (WT + RG) / 2 + .12, .1, 0, 0, -sd * ra);
      bx("trim", Math.hypot(AX - NW, AJ - AH) + .3, .26, .3, (AX + NW) / 2, (AH + AJ) / 2 + .1, .08, 0, 0, -Math.atan2(AJ - AH, AX - NW)); }
    // arched corbel-table under the gable rakes (the Lombard band of Tuscan Romanesque fronts)
    { const ra = Math.atan2(RG - WT, NW); for (let i = 1; i < 9; i++) { const t = i / 9; for (const sd of [-1, 1]) { const x = sd * NW * (1 - t), y = WT + (RG - WT) * t - .55; bx("trim", .14, .34, .18, x, y, .1); } } }
    // ---- the bell-cote on the apex: a pierced wall, the bell on its headstock, a small gable and an iron cross ----
    { const bs = new T.Shape(); bs.moveTo(-1.5, RG - 1.6); bs.lineTo(1.5, RG - 1.6); bs.lineTo(1.5, RG + 2.6); bs.lineTo(0, RG + 3.5); bs.lineTo(-1.5, RG + 2.6); bs.lineTo(-1.5, RG - 1.6);
      const hole = new T.Path(); hole.moveTo(-.68, RG + .2); hole.lineTo(.68, RG + .2); hole.lineTo(.68, RG + 1.5); hole.absarc(0, RG + 1.5, .68, 0, Math.PI, false); hole.lineTo(-.68, RG + .2); bs.holes.push(hole);
      ext("ash", bs, TH, 0, 0, -TH, 0, 16); ext("trim", ring(.68, .92), .2, 0, RG + 1.5, .02, 0, 14); bx("trim", 3.3, .22, TH + .3, 0, RG + .14, -TH / 2);
      bx("wood", 1.5, .16, .2, 0, RG + 1.86, -TH / 2);
      const prof = [[0, 0], [.32, 0], [.34, .05], [.3, .12], [.22, .3], [.2, .52], [.15, .64], [.06, .7], [0, .71]].map(([r, y]) => new T.Vector2(r, y));
      const bell = new T.LatheGeometry(prof, 18); bell.rotateZ(Math.PI); add("bronze", bell, 0, RG + 1.78, -TH / 2); bx("iron", .05, .3, .05, 0, RG + 1.06, -TH / 2);
      bx("iron", .08, 1.1, .08, 0, RG + 4.0, -TH / 2); bx("iron", .56, .08, .08, 0, RG + 4.15, -TH / 2); }
    CH.extBell = { y: RG + 1.78 };

    // ---- the flanks: south nave wall (camera side), north clerestory and the aisle, the east gable ----
    bx("ash", TH, WT, FL - TH, -NW + TH / 2, WT / 2, -TH - (FL - TH) / 2); bx("ash", TH, WT, FL - TH, NW - TH / 2, WT / 2, -TH - (FL - TH) / 2);
    bx("ash", TH, AH, FL - 3.4, AX - TH / 2, AH / 2, -TH - (FL - 3.4) / 2); bx("ash", AX - NW, AH, TH, (AX + NW) / 2, AH / 2, -FL + 2.7 + TH / 2);
    { const es = new T.Shape(); es.moveTo(-NW, 0); es.lineTo(NW, 0); es.lineTo(NW, WT); es.lineTo(0, RG); es.lineTo(-NW, WT); es.lineTo(-NW, 0); ext("ash", es, TH, 0, 0, -FL, 0, 4); }
    // plinth course all round and string course + corbel table under the south eaves; it runs down into the slope behind
    bx("trim", NW * 2 + .25, 3.1, .3, 0, -1.0, .1); bx("trim", .25, 3.1, FL, -NW - .1, -1.0, -FL / 2); bx("trim", .25, 3.1, FL - 3.4, AX + .1, -1.0, -(FL - 3.4) / 2);
    bx("trim", .16, .2, FL, -NW - .07, WT - .32, -FL / 2); bx("trim", .18, .24, FL - 3.4, AX + .08, AH - .3, -(FL - 3.4) / 2);
    for (let z = -1.2; z > -FL + .6; z -= 1.05) bx("trim", .2, .32, .16, -NW - .1, WT - .62, z);
    for (const zc of [3.4, 9.8, 16.2, 22.6, 29]) bx("ash", .14, WT - .6, .5, -NW - .06, (WT - .6) / 2, -zc); // shallow buttress strips
    // the three small round-headed windows of the south wall (the interior's CH.southWin), deep splays, glass gone
    for (const xi of [5.0, 13.4, 21.6]) { const zc = -(xi + 1.6 + TH);
      add("dark", new T.ShapeGeometry(arched(.66, 1.25, 6.85), 10), -NW - .012, 0, zc, 0, -Math.PI / 2);
      ext("trim", ring(.33, .5), .2, 0, 8.1, 0, 0, 10); { const q = GE.trim[GE.trim.length - 1]; q.translate(0, -8.1, 0); q.rotateY(-Math.PI / 2); q.translate(-NW - .02, 8.1, zc); }
      for (const sd of [-1, 1]) bx("trim", .2, 1.25, .17, -NW - .08, 7.47, zc + sd * .415); bx("trim", .26, .14, 1.1, -NW - .1, 6.8, zc);
      for (let k = 0; k < 3; k++) bx("glass", .02, .28 + k * .07, .1 + k * .03, -NW - .03, 7.0 + k * .4, zc + (k % 2 ? .24 : -.25), (k - 1) * .5, 0, .4 * (k - 1));
      add("soot", new T.PlaneGeometry(1.8, 2.8), -NW - .03, 9.1, zc, 0, -Math.PI / 2); }
    add("soot", new T.PlaneGeometry(4.6, 4.8), 0, 3.4, .03); add("soot", new T.PlaneGeometry(2.6, 2.6), 0, 9.0, .02);
    // ---- roofs: nave (eaves overhang, ridge of coppi), north aisle lean-to, chancel ----
    { const ex = NW + .5, y0 = WT - .2, a = Math.atan2(RG + .15 - y0, ex), L = Math.hypot(ex, RG + .15 - y0);
      for (const sd of [-1, 1]) bx("roof", L, .2, FL + .5, sd * ex / 2, (y0 + RG + .15) / 2, -FL / 2 + .1, 0, 0, -sd * a);
      add("roof", new T.CylinderGeometry(.18, .18, FL + .5, 8, 1), 0, RG + .26, -FL / 2 + .1, Math.PI / 2);
      const la = Math.atan2(AJ + .1 - (AH - .2), AX + .45 - NW), ll = Math.hypot(AX + .45 - NW, AJ + .1 - (AH - .2)); bx("roof", ll, .18, FL - 3.0, (AX + .45 + NW) / 2, (AJ + .1 + AH - .2) / 2, -(FL - 3.0) / 2 + .1, 0, 0, -la);
      // the breach: tiles gone over two bays by the chancel, rafters charred, smoke still rising (W3.fires below)
      bx("char", L * .55, .24, 4.2, -ex / 2 - .4, (y0 + RG) / 2 - .5, -FL + 6.5, 0, 0, a); for (let i = 0; i < 4; i++) bx("char", L * .7, .16, .18, -ex / 2, (y0 + RG) / 2 + .02, -FL + 4.9 + i * 1.05, 0, 0, a + (i % 2 ? .06 : -.04)); }
    // chancel and apse (narrower, lower), the apse window the interior's coloured lancet
    { const CW = 4.0, CHt = 8.0, CL = 2.4, z0 = -FL; bx("ash", CW * 2, CHt, CL, 0, CHt / 2, z0 - CL / 2); bx("trim", CW * 2 + .25, 3.1, CL, 0, -1.0, z0 - CL / 2);
      const ap = new T.CylinderGeometry(3.6, 3.6, 7.0, 20, 1, false, Math.PI / 2, Math.PI); uvS(ap, 22.6 / TLc, 7 / TLc); add("ash", ap, 0, 3.5, z0 - CL);
      const apR = new T.ConeGeometry(4.05, 2.3, 20, 1, true, Math.PI / 2, Math.PI); add("roof", apR, 0, 7.0 + 1.1, z0 - CL);
      const ca = Math.atan2(2.3, CW + .4), cl = Math.hypot(CW + .4, 2.3); for (const sd of [-1, 1]) bx("roof", cl, .18, CL + .4, sd * (CW + .4) / 2, CHt + 1.1, z0 - CL / 2, 0, 0, -sd * ca);
      add("dark", new T.ShapeGeometry(arched(.4, 1.3, 3.6), 8), 0, 0, z0 - CL - 3.62, 0, Math.PI); }
    // the torch by the portal: an iron ring on a wall bracket, a pitch-soaked stave in it (its flame is a W3.fires entry)
    bx("iron", .06, .06, .55, -2.75, 3.15, .3); add("iron", new T.TorusGeometry(.1, .025, 5, 10), -2.75, 3.15, .55, Math.PI / 2); bx("wood", .09, .8, .09, -2.75, 3.2, .55, 0, 0, .12); bx("char", .14, .2, .14, -2.8, 3.55, .55);
    // ---- merge: one mesh per material ----
    for (const k in GE) { if (!GE[k].length) continue; const list = GE[k]; let n = 0; for (const q of list) n += q.attributes.position.count;
      const out = new T.BufferGeometry(); for (const [a, sz] of [["position", 3], ["normal", 3], ["uv", 2]]) { const arr = new Float32Array(n * sz); let off = 0; for (const q of list) { const s = q.attributes[a]; if (s) arr.set(s.array, off); off += q.attributes.position.count * sz; } out.setAttribute(a, new T.BufferAttribute(arr, sz)); }
      for (const q of list) q.dispose(); out.computeBoundingSphere(); const m = new T.Mesh(out, MX[k]); m.name = "churchExt_" + k; const solid = !/soot|glass|dark/.test(k); m.castShadow = solid; m.receiveShadow = solid || k === "soot"; if (k === "soot" || k === "glass") m.renderOrder = 2; g.add(m); }
    g.updateMatrixWorld(true);
    // smoke from the broken windows and the roof breach, a smouldering glow in the breach (game.js updateFires drives them)
    const wp = (x, y, z) => new T.Vector3(x, y, z).applyMatrix4(g.matrixWorld);
    if (window.W3 && W3.fires) { for (const xi of [5.0, 13.4]) { const p = wp(-NW - .4, 8.2, -(xi + 2.3)); W3.fires.push({ x: p.x, y: p.y, z: p.z, s: 0, kind: "chimney" }); }
      const b = wp(-NW * .55, (WT + RG) / 2, -FL + 6.5); W3.fires.push({ x: b.x, y: b.y, z: b.z, s: .5, smoke: 1.2, kind: "fire" }); W3.fires.push({ x: b.x, y: b.y + .5, z: b.z, s: 0, kind: "chimney" });
      const t = wp(-2.75, 3.55, .55); W3.fires.push({ x: t.x, y: t.y, z: t.z, s: .16, smoke: .2, kind: "fire" }); } // the torch in its iron ring by the portal
    // keep the village's dressing out of the whole church (world.js adds the level's 20 x 8 m footprint; the apse runs past it)
    if (window.W3 && W3.foot) { const c = wp(2, 0, -(FL + 6) / 2); W3.foot.push({ x: c.x, z: c.z, c: Math.cos(o.ry), s: Math.sin(o.ry), hw: (AX + NW) / 2 * sc + .6, hd: (FL + 6) / 2 * sc + .6 }); }
    CH.ext = { g, sc, door: wp(0, 0, 0), front: new T.Vector3(Math.sin(o.ry), 0, Math.cos(o.ry)) };
    return g;
  };
  // the walk out of the door at the head of the road: a short establishing shot of the front, then the game camera takes over
  CH.extCam = function (want, look, dt) { if (!(CH.exitT > 0) || !CH.ext || G().E.br !== "road") return; CH.exitT -= dt;
    const k = sstep(0, .9, CH.exitT), D = CH.ext.door, F = CH.ext.front; _eA.set(D.x + F.x * 1.6, D.y + 2.0, D.z + F.z * 1.6); _eB.set(D.x + F.x * 8.5 - F.z * 6.5, D.y + 3.1, D.z + F.z * 8.5 + F.x * 6.5);
    look.lerp(_eA, k); want.lerp(_eB, k); };
  const _eA = new T.Vector3(), _eB = new T.Vector3();
  // debug: STORY/CHURCH entry points (see V3DBG usage in the report)
  CH.debug = function (stage) { for (const c of ST().scripts) c.done = 1; const d = G().dlg; if (d) { d.lines = [["", "… … …"]]; d.i = 0; d.n = 9; d.cb = null; } ST().hold = null; ST().prompt = null; CH.faceT = null; CH.holdHand = 0; CH.begin(stage); };
})();
