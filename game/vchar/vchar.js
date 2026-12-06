// MERCY — 3D character renderer (physically based: MeshStandard + CC0 scanned detail normals, faint rim light).
// Models: Quaternius Universal Base Characters + Modular Fantasy Outfits + Universal Animation Library (all CC0).
// Requires THREE (three_rt.js) loaded first. Characters are rendered on demand into one shared WebGL canvas,
// then composited into the game's 2D canvas by drawChar(), so the existing scene lighting still applies.
(function () {
  "use strict";
  const T = window.THREE;
  if (!T) { window.VCHAR = { ready: () => false, has: () => false }; return; }

  // ---------- character casting ----------
  // parts: glb names; tint: per-material colour multiply (by material name prefix); filt: canvas filter for the texture
  const SKIN_LIGHT = 0xffe2cc, SKIN_MID = 0xf0c8a8, SKIN_OLD = 0xf3d4c0;
  const BROWN = [8, 55], GREEN = [60, 170];
  const CAST = {
    elias: { body: "male", parts: ["male_peasant", "hair_parted", "brows_m"], yaw: 0.42, mantle: { color: 0x6c6a66, len: 0.98, cloth: { drag: 2.6, lift: 2.2 } }, // grey pilgrim cloak (undyed wool) over the brown tunic
      mats: { MI_Peasant: { filt: "contrast(1.12)", rules: [{ smax: 0.22, lmin: 0.45, l: 0.86, s: 0.6 }, { h: BROWN, to: 24, s: 0.95, l: 0.78 }] },
              MI_Hair: { color: 0x3a2414 }, MI_Superhero_Male: { color: SKIN_MID }, MI_Regular_Male: { color: SKIN_MID } } },
    young: { body: "male", parts: ["male_peasant", "hair_parted", "brows_m"], yaw: 0.42, child: 1,
      mats: { MI_Peasant: { rules: [{ h: BROWN, to: 26, l: 0.9 }] }, MI_Hair: { color: 0x3a2414 }, MI_Superhero_Male: { color: SKIN_LIGHT }, MI_Regular_Male: { color: SKIN_LIGHT } } },
    boy: { body: "male", parts: ["male_peasant", "hair_buzzed", "brows_m"], yaw: 0.42, child: 1,
      mats: { MI_Peasant: { rules: [{ smax: 0.22, lmin: 0.45, l: 0.8, to: 40, sa: 0.2 }, { h: BROWN, to: 40, s: 0.6 }] }, MI_Hair: { color: 0x4a3020 }, MI_Superhero_Male: { color: SKIN_LIGHT }, MI_Regular_Male: { color: SKIN_LIGHT } } },
    mira: { body: "female", parts: ["female_peasant", "hair_buns", "brows_f"], yaw: 0.42, child: 1, robe: { color: 0x2c4a8a, len: 0.66, top: 0.16, bot: 0.3, up: 0.1 }, mantle: { color: 0x7a5a3c, len: 0.62, arc: 1.7, hoodColor: 0x7a5a3c }, // short undyed-brown wool mantle over her blue dress
      mats: { MI_Peasant: { rules: [{ smax: 0.2, lmin: 0.5 }, { h: [0, 70], smin: 0.12, to: 220, s: 1.5, l: 0.95 }, { h: [70, 360], to: 220, s: 1.3 }] }, MI_Hair: { color: 0x7a3a1a }, MI_Superhero_Female: { color: SKIN_LIGHT }, MI_Regular_Female: { color: SKIN_LIGHT } } },
    tomas: { body: "male", parts: ["male_peasant", "hair_buzzed", "hair_beard", "brows_m"], yaw: 0.42,
      mats: { MI_Peasant: { rules: [{ smax: 0.2, lmin: 0.5, l: 0.85 }, { h: BROWN, smin: 0.25, to: 72, s: 0.75, l: 0.85 }] }, MI_Hair: { color: 0x4a3a2e }, MI_Superhero_Male: { color: 0xe0b498 }, MI_Regular_Male: { color: 0xe0b498 } } },
    anselm: { body: "male", parts: ["male_peasant", "hair_buzzed", "hair_beard", "brows_m"], yaw: 0.42, robe: { color: 0x1d1b24, len: 1.02, top: 0.18, bot: 0.33 }, mantle: { color: 0x141218, len: 1.0, arc: 1.9 }, // black choir cappa over the cassock (Compline of Holy Thursday)
      mats: { MI_Peasant: { rules: [{ to: 250, sa: 0.1, l: 0.38 }] }, MI_Hair: { color: 0xe6e6e6 }, MI_Superhero_Male: { color: SKIN_OLD }, MI_Regular_Male: { color: SKIN_OLD } } },
    count: { body: "male", parts: ["male_ranger", "hair_long", "hair_beard", "brows_m"], yaw: 0.42, hide: /Head_Hood/,
      mats: { MI_Ranger: { filt: "contrast(1.15)", rules: [{ h: GREEN, to: 352, s: 1.35, l: 0.72 }, { h: BROWN, smin: 0.2, to: 330, sa: 0.12, l: 0.5 }] }, MI_Hair: { color: 0xa8a8b6 }, MI_Superhero_Male: { color: 0xe8d4cc }, MI_Regular_Male: { color: 0xe8d4cc } } },
    cultist: { body: "male", parts: ["male_ranger", "brows_m"], yaw: 0.42, shadowFace: 1,
      mats: { MI_Ranger: { rules: [{ h: GREEN, to: 345, sa: 0.25, l: 0.42 }, { to: 300, sa: 0.08, l: 0.45 }] }, MI_Superhero_Male: { color: 0x3a2a30 }, MI_Regular_Male: { color: 0x3a2a30 }, MI_Hair: { color: 0x1a1418 } } },
    widow: { body: "female", parts: ["female_peasant", "hair_long", "brows_f"], yaw: 0.42, robe: { color: 0x4a3c30, len: 0.95, top: 0.17, bot: 0.32, up: 0.08 },
      mats: { MI_Peasant: { rules: [{ smax: 0.2, lmin: 0.5, l: 0.9 }, { to: 28, sa: 0.18, l: 0.7 }] }, MI_Hair: { color: 0x3a2a20 }, MI_Superhero_Female: { color: 0xeac2a4 }, MI_Regular_Female: { color: 0xeac2a4 } } },
    soldier: { body: "male", parts: ["male_ranger", "hair_buzzed", "brows_m"], yaw: 0.42, hide: /Head_Hood/,
      mats: { MI_Ranger: { filt: "contrast(1.1)", rules: [{ h: GREEN, to: 355, s: 1.2, l: 0.6 }, { h: BROWN, smin: 0.2, to: 220, sa: 0.06, l: 0.75 }] }, MI_Hair: { color: 0x2a2018 }, MI_Superhero_Male: { color: 0xe0b498 }, MI_Regular_Male: { color: 0xe0b498 } } },
    sergeant: { body: "male", parts: ["male_ranger", "hair_buzzed", "hair_beard", "brows_m"], yaw: 0.42, hide: /Head_Hood/,
      robe: { color: 0x6e1c20, len: 0.62, top: 0.19, bot: 0.3, up: 0.1, kind: "cloth" }, coif: {},
      mats: { MI_Ranger: { filt: "contrast(1.15)", rules: [{ h: GREEN, to: 350, s: 1.3, l: 0.5 }, { h: BROWN, smin: 0.2, to: 36, s: 0.75, l: 0.72 }] }, MI_Hair: { color: 0x1e1814 }, MI_Superhero_Male: { color: 0xd4a088 }, MI_Regular_Male: { color: 0xd4a088 } } },
    archer: { body: "male", parts: ["male_ranger", "hair_parted", "brows_m"], yaw: 0.42,
      mats: { MI_Ranger: { rules: [{ h: GREEN, to: 75, s: 0.6, l: 0.75 }] }, MI_Hair: { color: 0x3a2a1c }, MI_Superhero_Male: { color: 0xe0b498 }, MI_Regular_Male: { color: 0xe0b498 } } },
  };
  // which OUT key a game outfit object maps to
  function keyOf(o) { if (!window.OUT) return null; for (const k in OUT) if (OUT[k] === o) return CAST[k] ? k : null; return null; }

  // ---------- pose -> clip ----------
  const TAU = Math.PI * 2;
  const cyc = (ph) => (((ph / TAU) % 1) + 1) % 1;
  function clipFor(p) {
    const n = p && p._n, a = p && p._a;
    switch (n) {
      case "stand": return ["Idle_Loop", { t: a || 0 }];
      case "walk": return ["Walk_Loop", { f: cyc(a || 0) }];
      case "run": return ["Jog_Fwd_Loop", { f: cyc(a || 0) }];
      case "jump": return ["Jump_Start", { f: 0.75 }];
      case "fall": return ["Jump_Loop", { f: 0.5 }];
      case "flip": return ["Jump_Loop", { f: 0.2 }];
      case "kneel": case "kneelStaff": case "pray": case "holdHand": return ["Fixing_Kneeling", { f: 0.18, pray: n !== "holdHand" }];
      case "holdRibbon": return ["Idle_Talking_Loop", { f: 0.3 }];
      case "atk0": case "slash": return ["Sword_Attack", { f: 0.15 + 0.6 * clamp01(a) }];
      case "atk1": return ["Sword_Attack", { f: 0.3 + 0.55 * clamp01(a) }];
      case "atk2": case "slam": case "atkDown": case "carve": return ["Sword_Attack", { f: 0.2 + 0.7 * clamp01(a) }];
      case "atkUp": case "atkAir": return ["Spell_Simple_Shoot", { f: clamp01(a) }];
      case "charge": return ["Sword_Idle", { t: a || 0 }];
      case "throw": case "cast": return ["Spell_Simple_Shoot", { f: clamp01(a) }];
      case "roll": return ["Crouch_Idle_Loop", { f: 0 }];
      case "hurt": return ["Hit_Chest", { f: 0.25 }];
      case "lift": case "michael": return ["Spell_Simple_Idle_Loop", { t: 0 }];
      case "reach": return ["Interact", { f: 0.35 }];
      case "bless": return ["Spell_Simple_Idle_Loop", { t: a || 0 }];
      case "cower": return ["Crouch_Idle_Loop", { t: a || 0 }];
      case "sit": case "held": return ["Sitting_Idle_Loop", { t: 0 }];
      case "lie": return ["Death01", { f: 1, lie: 1 }];
      case "anoint": return ["PickUp_Table", { f: 0.4 }];
      default: return ["Idle_Loop", { t: (window.time || 0) }];
    }
  }
  const clamp01 = (v) => (v == null ? 0 : v < 0 ? 0 : v > 1 ? 1 : v);

  // ---------- shading: physically based ----------
  // MeshStandardMaterial everywhere (consistent with the PBR world). Small detail comes from real CC0 scans
  // (ambientCG Fabric031, Leather037, Chainmail001, Metal038, Lava004 in v3/tex), applied TRIPLANAR in bind space:
  // the Quaternius outfits use tiny palette-atlas UV islands, so UV-tiled detail would be noise. Bind-space
  // coordinates ride with the skin, the tangent frame comes from screen derivatives (no tangents needed).
  const MOBILE = matchMedia("(pointer: coarse)").matches || /Android|iPhone|iPad/i.test(navigator.userAgent) || /[?&]mobile/.test(location.search);
  const TEXC = {}, TL = new T.TextureLoader();
  function tex(n, srgb, rep) { const id = n + (rep || ""); if (TEXC[id]) return TEXC[id];
    const t = TEXC[n] ? TEXC[n].clone() : TL.load((S.base || "vchar/") + "../v3/tex/" + n + ".jpg"); if (!TEXC[n]) TEXC[n] = t;
    t.wrapS = t.wrapT = T.RepeatWrapping; t.anisotropy = MOBILE ? 2 : 4; t.colorSpace = srgb ? T.SRGBColorSpace : T.NoColorSpace; if (rep) t.repeat.set(rep[0], rep[1]); t.needsUpdate = true; return (TEXC[id] = t); }
  // a tiny procedural environment (night sky above, firelight on the horizon, dark earth below) so metal and wet
  // highlights have something to reflect; three PMREM-filters it automatically. Only set on character materials.
  let ENV = null;
  function envMap() { if (ENV) return ENV; const faces = [];
    for (let i = 0; i < 6; i++) { const c = document.createElement("canvas"); c.width = c.height = 32; const g = c.getContext("2d");
      if (i === 2) { g.fillStyle = "#2e3a5c"; g.fillRect(0, 0, 32, 32); } else if (i === 3) { g.fillStyle = "#140e0a"; g.fillRect(0, 0, 32, 32); }
      else { const gr = g.createLinearGradient(0, 0, 0, 32); gr.addColorStop(0, "#26304e"); gr.addColorStop(.5, "#4a3a3a"); gr.addColorStop(.6, i === 0 || i === 4 ? "#c0703c" : "#80503a"); gr.addColorStop(.7, "#2a1c14"); gr.addColorStop(1, "#140e0a"); g.fillStyle = gr; g.fillRect(0, 0, 32, 32); }
      faces.push(c); }
    ENV = new T.CubeTexture(faces); ENV.colorSpace = T.SRGBColorSpace; ENV.needsUpdate = true; return ENV; }
  // shared uniforms: a very faint warm rim for readability at night (no ink outlines any more), ember pulse clock
  const U = { rimColor: { value: new T.Color(1.0, 0.72, 0.45) }, rimStr: { value: 0.1 }, time: { get value() { return performance.now() / 1000; } }, outlinePx: { value: 0 }, res: { value: new T.Vector2(256, 256) } };
  // physical presets: r roughness, m metalness, n detail normal (triplanar), ns strength, sc repeats per metre, a diffuse mask tex
  const PRESET = {
    cloth: { r: .9, m: 0, n: "fabric_n", ns: .7, sc: 7, sheen: .06 },
    wool: { r: .95, m: 0, n: "fabric_n", ns: .9, sc: 5, sheen: .08 },
    leather: { r: .55, m: 0, n: "leather_n", ns: .6, sc: 5 },
    mail: { r: .38, m: .9, n: "mail_n", ns: 1.1, sc: 16, a: "mail_c", env: 1.1 },
    metal: { r: .32, m: 1, n: "metal_n", ns: .5, sc: 3, env: 1 },
    skin: { r: .5, m: 0, sss: .22 },
    hair: { r: .42, m: 0, n: "fabric_n", ns: .25, sc: 22 },
    eye: { r: .08, m: 0 },
    fur: { r: .85, m: 0, n: "fabric_n", ns: 1.2, sc: 9, fur: .5 },
    demon: { r: .62, m: 0, n: "lava_n", ns: .8, sc: 3, ember: 1, sss: .1 },
  };
  function kindOf(meshName, matName) {
    const n = meshName || "", m = matName || "";
    if (/^Eyes/i.test(n) || /MI_Eyes/.test(m)) return "eye";
    if (/Eyebrow|Brows|Hair/i.test(n) || /MI_Hair/.test(m)) return "hair";
    if (/Superhero|Regular_(Male|Female)/i.test(m)) return "skin";
    if (/Belt|Boots|Bracer|Pauldron|Feet/i.test(n)) return "leather";
    if (/MI_Imp|MI_Puglin/.test(m)) return "demon";
    if (/^(Main|Main_Light|Nose)$/.test(m)) return "fur";
    return "cloth";
  }
  // the shader patch: triplanar detail normal, optional diffuse mask, fake subsurface for skin, fur fuzz, ember cracks, faint rim
  function patch(m, o) {
    m.onBeforeCompile = (sh) => {
      sh.uniforms.rimColor = U.rimColor; sh.uniforms.rimStr = U.rimStr; sh.uniforms.uTime = U.time;
      sh.uniforms.triN = { value: o.n ? tex(o.n) : null }; sh.uniforms.triA = { value: o.a ? tex(o.a, true) : null };
      sh.uniforms.triEm = { value: o.ember ? tex("lava_e", true) : null };
      sh.uniforms.triS = { value: (o.sc || 6) * (o.scK || 1) }; sh.uniforms.triStr = { value: o.ns || 0 }; sh.uniforms.sss = { value: o.sss || 0 }; sh.uniforms.fur = { value: o.fur || 0 }; sh.uniforms.sheen = { value: o.sheen || 0 };
      sh.uniforms.ember = m.userData.emberU || (m.userData.emberU = { value: o.ember ? 1 : 0 });
      const defs = (o.n ? "#define TRI_N\n" : "") + (o.a ? "#define TRI_A\n" : "") + (o.ember ? "#define TRI_EM\n" : "") + (MOBILE ? "#define TRI_ONE\n" : "");
      sh.vertexShader = "varying vec3 vTriP; varying vec3 vTriN;\n" + sh.vertexShader.replace("#include <begin_vertex>", "#include <begin_vertex>\n vTriP = position; vTriN = normal;");
      sh.fragmentShader = defs + `uniform vec3 rimColor; uniform float rimStr, uTime, triS, triStr, sss, fur, sheen, ember; uniform sampler2D triN, triA, triEm;
varying vec3 vTriP; varying vec3 vTriN;
vec3 triW() { vec3 w = pow(abs(normalize(vTriN)), vec3(4.0)); w /= (w.x + w.y + w.z);
#ifdef TRI_ONE
  w = step(max(w.yzx, w.zxy), w); w /= max(1.0, w.x + w.y + w.z);
#endif
  return w; }
vec3 triFrame(vec3 eye, vec3 N, vec3 mN, vec2 uv) { vec3 q0 = dFdx(eye), q1 = dFdy(eye); vec2 s0 = dFdx(uv), s1 = dFdy(uv);
  vec3 q1p = cross(q1, N), q0p = cross(N, q0); vec3 Tt = q1p * s0.x + q0p * s1.x, Bt = q1p * s0.y + q0p * s1.y;
  float det = max(dot(Tt, Tt), dot(Bt, Bt)); float k = det == 0.0 ? 0.0 : inversesqrt(det); return normalize(Tt * (mN.x * k) + Bt * (mN.y * k) + N * mN.z); }
` + sh.fragmentShader;
      sh.fragmentShader = sh.fragmentShader.replace("#include <normal_fragment_maps>", `#include <normal_fragment_maps>
{ vec3 tw = triW(); vec3 P = vTriP * triS;
#ifdef TRI_N
  vec3 nA = texture2D(triN, P.zy).xyz * 2.0 - 1.0, nB = texture2D(triN, P.xz).xyz * 2.0 - 1.0, nC = texture2D(triN, P.xy).xyz * 2.0 - 1.0;
  nA.xy *= triStr; nB.xy *= triStr; nC.xy *= triStr; vec3 e = -vViewPosition;
  vec3 dn = vec3(0.0); if (tw.x > 0.0) dn += tw.x * triFrame(e, normal, nA, P.zy); if (tw.y > 0.0) dn += tw.y * triFrame(e, normal, nB, P.xz); if (tw.z > 0.0) dn += tw.z * triFrame(e, normal, nC, P.xy);
  normal = normalize(dn);
  float cav = tw.x * nA.z + tw.y * nB.z + tw.z * nC.z; roughnessFactor = clamp(roughnessFactor * (0.92 + 0.12 * (1.0 - cav)), 0.04, 1.0);
#endif
#ifdef TRI_A
  float am = dot(tw.x * texture2D(triA, P.zy).rgb + tw.y * texture2D(triA, P.xz).rgb + tw.z * texture2D(triA, P.xy).rgb, vec3(0.333));
  diffuseColor.rgb *= mix(0.25, 1.15, smoothstep(0.05, 0.6, am)); roughnessFactor = mix(0.85, roughnessFactor, smoothstep(0.1, 0.5, am));
#endif
}`);
      sh.fragmentShader = sh.fragmentShader.replace("#include <emissivemap_fragment>", `#include <emissivemap_fragment>
#ifdef TRI_EM
{ vec3 tw = triW(); vec3 P = vTriP * triS * 0.6; vec3 ec = tw.x * texture2D(triEm, P.zy).rgb + tw.y * texture2D(triEm, P.xz).rgb + tw.z * texture2D(triEm, P.xy).rgb;
  float lum = dot(ec, vec3(0.3, 0.55, 0.15)); float crack = smoothstep(0.55, 0.95, lum); float pulse = 0.65 + 0.35 * sin(uTime * 2.6 + vTriP.y * 9.0 + vTriP.x * 5.0);
  totalEmissiveRadiance += vec3(1.0, 0.32, 0.06) * crack * pulse * ember * 1.6; diffuseColor.rgb *= 1.0 - crack * 0.6 * ember; }
#endif`);
      sh.fragmentShader = sh.fragmentShader.replace("#include <opaque_fragment>", `{ vec3 vN = normalize(normal); float fr = 1.0 - clamp(abs(vN.z), 0.0, 1.0);
  float rim = pow(fr, 2.8); float side = smoothstep(-0.2, 0.6, vN.x);
  outgoingLight += rimColor * rim * side * rimStr;
  outgoingLight += diffuseColor.rgb * vec3(1.0, 0.45, 0.32) * pow(fr, 1.6) * sss * (0.25 + 0.75 * max(0.0, dot(outgoingLight, vec3(0.33))));
  outgoingLight += diffuseColor.rgb * pow(fr, 1.2) * (fur + sheen) * (0.3 + dot(outgoingLight, vec3(0.6))); }
#include <opaque_fragment>`);
    };
    m.customProgramCacheKey = () => "vpbr" + (o.n || "") + (o.a || "") + (o.ember ? "e" : "") + (m.userData.clip || "") + (m.side || 0);
  }
  // PBR material from a GLB source material; spec = {color, kind, ...overrides}. Name kept (toonMat) for older callers.
  function pbrMat(src, spec, kind) {
    const o = Object.assign({}, PRESET[(spec && spec.kind) || kind || "cloth"] || PRESET.cloth, spec && spec.pbr);
    const m = new T.MeshStandardMaterial({ map: src.map || null, color: new T.Color(spec && spec.color != null ? spec.color : 0xffffff), roughness: o.r, metalness: o.m || 0,
      transparent: !!src.transparent, alphaTest: src.alphaTest || (src.transparent ? 0.4 : 0), side: src.side != null ? src.side : T.FrontSide });
    if (m.map) m.map.colorSpace = T.SRGBColorSpace;
    if (o.m || o.env) { m.envMap = envMap(); m.envMapIntensity = o.env || .6; } else { m.envMap = envMap(); m.envMapIntensity = .25; }
    m.userData.kind = (spec && spec.kind) || kind || "cloth"; m.userData.pbr = o;
    patch(m, o);
    return m;
  }
  const toonMat = (src, spec) => pbrMat(src, spec, spec && spec.kind);
  // ink outlines are gone with the move to realistic shading; kept as an invisible stub for old callers
  const OUTL = new T.MeshBasicMaterial({ visible: false });
  function outlineMat() { return OUTL; }
  // rigid props (sword, helm, shield, mace): UV-mapped scans, shared per kind
  const PROPC = {};
  function propMat(kind, color, o = {}) { const id = kind + "|" + color + "|" + JSON.stringify(o); if (PROPC[id]) return PROPC[id]; let m;
    if (kind === "steel") m = new T.MeshStandardMaterial({ color, metalness: o.m != null ? o.m : 1, roughness: o.r != null ? o.r : .28, map: tex("metal_c", true, o.rep), normalMap: tex("metal_n", false, o.rep), roughnessMap: tex("metal_r", false, o.rep) });
    else if (kind === "leather") m = new T.MeshStandardMaterial({ color, roughness: .62, map: tex("leather_c", true, o.rep), normalMap: tex("leather_n", false, o.rep), roughnessMap: tex("leather_r", false, o.rep) });
    else if (kind === "wood") m = new T.MeshStandardMaterial({ color, roughness: .78, normalMap: tex("leather_n", false, o.rep || [1, 3]), normalScale: new T.Vector2(.3, .3) });
    else if (kind === "brass") m = new T.MeshStandardMaterial({ color, metalness: 1, roughness: .38, normalMap: tex("metal_n", false, o.rep), normalScale: new T.Vector2(.4, .4) });
    else if (kind === "cloth") m = new T.MeshStandardMaterial({ color, roughness: .92, normalMap: tex("fabric_n", false, o.rep || [2, 2]), normalScale: new T.Vector2(.6, .6) });
    else m = new T.MeshStandardMaterial({ color, roughness: o.r != null ? o.r : .6, metalness: o.m || 0 });
    m.envMap = envMap(); m.envMapIntensity = /steel|brass/.test(kind) ? 1.1 : .3; if (o.em) m.emissive = new T.Color(o.em);
    if (o.unique) return m; return (PROPC[id] = m); }

  // ---------- loading ----------
  const S = { base: "", loaded: 0, err: null, glb: {}, clips: {}, inst: {}, renderer: null, cam: null, scene: null, maxW: 0, maxH: 0 };
  const loader = new T.GLTFLoader();
  function loadGLB(name) { return new Promise((res, rej) => loader.load(S.base + name + ".glb", res, undefined, rej)); }
  const filtCache = {};
  // per-pixel recolour: rules [{h:[min,max] (deg), smin, to (deg|null), s (mult), l (mult)}], first match wins
  function rgb2hsl(r, g, b) { const mx = Math.max(r, g, b), mn = Math.min(r, g, b), l = (mx + mn) / 2; let h = 0, s = 0;
    if (mx !== mn) { const d = mx - mn; s = l > 0.5 ? d / (2 - mx - mn) : d / (mx + mn);
      h = mx === r ? (g - b) / d + (g < b ? 6 : 0) : mx === g ? (b - r) / d + 2 : (r - g) / d + 4; h *= 60; } return [h, s, l]; }
  function hue2(p, q, t) { if (t < 0) t += 1; if (t > 1) t -= 1; return t < 1 / 6 ? p + (q - p) * 6 * t : t < 1 / 2 ? q : t < 2 / 3 ? p + (q - p) * (2 / 3 - t) * 6 : p; }
  function hsl2rgb(h, s, l) { h /= 360; if (!s) return [l, l, l]; const q = l < 0.5 ? l * (1 + s) : l + s - l * s, p = 2 * l - q; return [hue2(p, q, h + 1 / 3), hue2(p, q, h), hue2(p, q, h - 1 / 3)]; }
  function filtered(tex, sp) {
    if (!sp || !tex || !tex.image || (!sp.filt && !sp.rules)) return tex;
    const id = tex.uuid + JSON.stringify(sp); if (filtCache[id]) return filtCache[id];
    const im = tex.image, c = document.createElement("canvas"); c.width = im.width; c.height = im.height;
    const g = c.getContext("2d", { willReadFrequently: true }); if (sp.filt) g.filter = sp.filt; g.drawImage(im, 0, 0); g.filter = "none";
    if (sp.rules) {
      const d = g.getImageData(0, 0, c.width, c.height), a = d.data;
      for (let i = 0; i < a.length; i += 4) {
        let [h, s, l] = rgb2hsl(a[i] / 255, a[i + 1] / 255, a[i + 2] / 255);
        for (const r of sp.rules) {
          if (r.h && !(h >= r.h[0] && h <= r.h[1])) continue;
          if (r.smin != null && s < r.smin) continue; if (r.smax != null && s > r.smax) continue;
          if (r.lmin != null && l < r.lmin) continue; if (r.lmax != null && l > r.lmax) continue;
          if (r.to != null) h = r.to; if (r.s != null) s = Math.min(1, s * r.s); if (r.sa != null) s = r.sa; if (r.l != null) l = Math.min(1, l * r.l);
          break;
        }
        const o = hsl2rgb(h, s, l); a[i] = o[0] * 255; a[i + 1] = o[1] * 255; a[i + 2] = o[2] * 255;
      }
      g.putImageData(d, 0, 0);
    }
    const t = new T.CanvasTexture(c); t.flipY = tex.flipY; t.colorSpace = T.SRGBColorSpace; t.wrapS = tex.wrapS; t.wrapT = tex.wrapT; t.anisotropy = 4;
    return (filtCache[id] = t);
  }
  function matSpec(spec, name) { for (const k in spec.mats) if (name && name.indexOf(k) === 0) return spec.mats[k]; return null; }

  function build(key) {
    const spec = CAST[key], root = new T.Group(), model = new T.Group(); root.add(model);
    const parts = [(spec.body === "female" ? "female_head" : "male_head"), ...spec.parts];
    const mixers = [], bones = {};
    for (const pn of parts) {
      const g = S.glb[pn]; if (!g) continue;
      const sc = T.SkeletonUtils.clone(g.scene);
      const outl = [];
      sc.traverse((o) => {
        if (o.isBone) { (bones[o.name] || (bones[o.name] = [])).push(o); }
        if (!o.isMesh) return;
        // the full base body sits under the clothes; keep only the head (and hands for outfits without bare arms)
        const ms = Array.isArray(o.material) ? o.material : [o.material];
        o.material = ms.map((m) => { const sp = matSpec(spec, m.name); const tm = pbrMat(m, sp, (sp && sp.kind) || kindOf(o.name, m.name)); if (sp && (sp.filt || sp.rules)) tm.map = filtered(m.map, sp); return tm; });
        if (o.material.length === 1) o.material = o.material[0];
        if (/SuperHero_/i.test(o.name)) { o.userData.bodyClip = 1; clipBody(o.material, spec.body); }
        if (/^Eyes$/i.test(o.name) && spec.shadowFace) o.visible = false;
        o.frustumCulled = false;
        o.castShadow = !/Eyes|Eyebrows|Brow/i.test(o.name); // no ink outline meshes any more (realistic shading)
      });
      model.add(sc);
      mixers.push(new T.AnimationMixer(sc));
    }
    let host = null; model.traverse((o) => { if (!host && o.isSkinnedMesh && /SuperHero_/i.test(o.name)) host = o; });
    if (spec.robe) addRobe(model, bones, spec.robe, host);
    const mantle = spec.mantle ? addMantle(host, spec.mantle) : null;
    if (spec.coif) addCowl(host, Object.assign({ bag: 0, kind: "mail", color: 0x9a9890, r0: .095, r1: .13, h: .2, y0: .09 }, spec.coif));
    if (spec.hide) model.traverse((o) => { if (o.isMesh && spec.hide.test(o.name)) o.visible = false; });
    // measure in bind pose
    root.updateMatrixWorld(true);
    const actions = {};
    const inst = { key, spec, root, model, mixers, bones, actions, cur: null, scale: 1 };
    inst.restQ = {}; for (const n in bones) if (/^(index|middle|ring|pinky|thumb)_0[123]_[lr]$/.test(n) && bones[n][0]) inst.restQ[n] = bones[n][0].quaternion.clone(); // bind pose of the fingers (open hand)
    pose(inst, "Idle_Loop", { t: 0 });
    const box = new T.Box3().setFromObject(model, true); const hgt = box.max.y - box.min.y || 1.8;
    inst.baseH = hgt; inst.feet = box.min.y;
    // the mantle hangs as real cloth (v3/cloth.js) when the 3D game runs; the skinned sheet stays as its pin target
    if (mantle && window.CLOTH && window.W3) inst.cloth = CLOTH.add(inst, mantle, spec.mantle.cloth || {});
    return inst;
  }
  // a long skirt/robe skinned to the pelvis and both thighs, so it follows the legs when walking or kneeling
  function addRobe(model, bones, rb, host) {
    if (!host || !host.skeleton) return;
    const sk = host.skeleton, idx = (n) => sk.bones.findIndex((b) => b.name === n);
    const iP = idx("pelvis"), iL = idx("thigh_l"), iR = idx("thigh_r"), iCL = idx("calf_l"), iCR = idx("calf_r"); if (iP < 0 || iL < 0 || iR < 0) return;
    const bindPos = (i) => new T.Vector3().setFromMatrixPosition(sk.boneInverses[i].clone().invert());
    const P = bindPos(iP), PL = bindPos(iL), PR = bindPos(iR);
    const len = rb.len || 0.9, rs = 22, hs = 10, top = rb.top || 0.17, bot = rb.bot || 0.3;
    const pos = [], si = [], sw = [], ix = [];
    const half = Math.abs(PL.x - PR.x) / 2 || 0.1, lSign = Math.sign(PL.x - P.x) || 1;
    for (let j = 0; j <= hs; j++) {
      const v = j / hs, y = P.y + (rb.up || 0.06) - v * len, r = top + (bot - top) * Math.pow(v, 0.8);
      for (let i = 0; i <= rs; i++) {
        const a = (i / rs) * Math.PI * 2, fold = 1 + Math.sin(a * 9) * 0.05 * v;
        const x = P.x + Math.cos(a) * r * fold, z = P.z + Math.sin(a) * r * 0.85 * fold;
        pos.push(x, y, z);
        const wl = Math.min(1, Math.max(0, 0.5 + ((x - P.x) * lSign) / (2 * half * 1.6)));
        const wLeg = Math.min(0.42, v * 0.55), calf = 0;
        const wp = 1 - wLeg;
        si.push(iP, iL, iR, wl > 0.5 ? (iCL >= 0 ? iCL : iL) : (iCR >= 0 ? iCR : iR));
        const l = wLeg * wl, r2 = wLeg * (1 - wl), c = Math.min(Math.max(l, r2), calf * 0.5);
        const wv = [wp, l - (wl > 0.5 ? c : 0), r2 - (wl > 0.5 ? 0 : c), c]; const sum = wv[0] + wv[1] + wv[2] + wv[3];
        sw.push(wv[0] / sum, wv[1] / sum, wv[2] / sum, wv[3] / sum);
      }
    }
    for (let j = 0; j < hs; j++) for (let i = 0; i < rs; i++) { const a = j * (rs + 1) + i, b = a + rs + 1; ix.push(a, b, a + 1, b, b + 1, a + 1); }
    const geo = new T.BufferGeometry();
    geo.setAttribute("position", new T.Float32BufferAttribute(pos, 3));
    geo.setAttribute("skinIndex", new T.Uint16BufferAttribute(si, 4));
    geo.setAttribute("skinWeight", new T.Float32BufferAttribute(sw, 4));
    geo.setIndex(ix); geo.computeVertexNormals();
    const mat = pbrMat({ map: null, side: T.DoubleSide }, { color: rb.color }, rb.kind || "wool");
    const m = new T.SkinnedMesh(geo, mat); m.name = "Robe"; m.castShadow = true;
    m.bind(sk, host.bindMatrix); m.frustumCulled = false; host.parent.add(m);
  }
  // a wool mantle (semicircular cloak) hung from the shoulders, open at the front, plus an optional hood lying
  // folded on the back (or a mail coif collar for soldiers). Skinned to the spine/clavicles/pelvis like the robe.
  function bindOf(sk, n) { const i = sk.bones.findIndex((b) => b.name === n); return i < 0 ? null : { i, p: new T.Vector3().setFromMatrixPosition(sk.boneInverses[i].clone().invert()) }; }
  function skinnedSheet(host, pos, si, sw, ix, kind, color, name) {
    const geo = new T.BufferGeometry();
    geo.setAttribute("position", new T.Float32BufferAttribute(pos, 3));
    geo.setAttribute("skinIndex", new T.Uint16BufferAttribute(si, 4));
    geo.setAttribute("skinWeight", new T.Float32BufferAttribute(sw, 4));
    geo.setIndex(ix); geo.computeVertexNormals();
    const mat = pbrMat({ map: null, side: T.DoubleSide }, { color }, kind);
    const m = new T.SkinnedMesh(geo, mat); m.name = name; m.castShadow = true; m.bind(host.skeleton, host.bindMatrix); m.frustumCulled = false; host.parent.add(m); return m;
  }
  function addMantle(host, mt) {
    if (!host || !host.skeleton) return; const sk = host.skeleton;
    const S3 = bindOf(sk, "spine_03"), S1 = bindOf(sk, "spine_01") || bindOf(sk, "spine_02"), P = bindOf(sk, "pelvis"), N = bindOf(sk, "neck_01"),
      CL = bindOf(sk, "clavicle_l"), CR = bindOf(sk, "clavicle_r"), TL = bindOf(sk, "thigh_l"), TR = bindOf(sk, "thigh_r"), BL = bindOf(sk, "ball_l"), FL = bindOf(sk, "foot_l");
    if (!S3 || !S1 || !P || !N || !CL || !CR) return;
    const fwd = BL && FL ? Math.sign(BL.p.z - FL.p.z) || 1 : 1, lS = Math.sign(CL.p.x - CR.p.x) || 1;
    const cx = N.p.x, cz = S3.p.z, topY = N.p.y - .03, len = mt.len || 1.0, A = mt.arc || 1.85, rs = 18, hs = 14;
    const pos = [], si = [], sw = [], ix = [];
    for (let j = 0; j <= hs; j++) { const v = j / hs, y = topY - (v < .1 ? v * .9 : .09 + (v - .1) * (len - .09) / .9) * 1;
      const rx = v < .1 ? .12 + (.255 - .12) * v / .1 : .255 + .12 * (v - .1), rz = v < .1 ? .09 + (.16 - .09) * v / .1 : .16 + .14 * (v - .1);
      for (let i = 0; i <= rs; i++) { const a = -A + 2 * A * i / rs, fold = 1 + Math.sin(a * 7 + 1.3) * .045 * Math.min(1, v * 2.5);
        const x = cx + Math.sin(a) * rx * fold, z = cz - fwd * Math.cos(a) * rz * fold + fwd * .01; pos.push(x, y, z);
        const side = (x - cx) * lS > 0 ? 1 : 0, cl = side ? CL.i : CR.i, th = side ? (TL ? TL.i : P.i) : (TR ? TR.i : P.i);
        if (v < .16) { const wc = .55 * Math.abs(Math.sin(a)) * (1 - v / .16), ws = 1 - wc; si.push(S3.i, cl, S1.i, P.i); sw.push(ws, wc, 0, 0); }
        else { const t = (v - .16) / .84; const w3 = Math.max(0, 1 - t * 2.2), w1 = Math.max(0, 1 - Math.abs(t - .42) * 2.6), wt = Math.max(0, t - .55) * .55, wp = Math.max(0, Math.min(1, (t - .25) * 1.6)) - wt;
          const s = w3 + w1 + Math.max(0, wp) + wt || 1; si.push(S3.i, S1.i, P.i, th); sw.push(w3 / s, w1 / s, Math.max(0, wp) / s, wt / s); } } }
    for (let j = 0; j < hs; j++) for (let i = 0; i < rs; i++) { const a = j * (rs + 1) + i, b = a + rs + 1; ix.push(a, b, a + 1, b, b + 1, a + 1); }
    skinnedSheet(host, pos, si, sw, ix, mt.kind || "wool", mt.color, "Mantle");
    const mm = host.parent.children[host.parent.children.length - 1];
    if (mt.hood !== 0) addCowl(host, { kind: mt.hoodKind || mt.kind || "wool", color: mt.hoodColor != null ? mt.hoodColor : mt.color, bag: 1 });
    return mm;
  }
  // collar round the neck: a hood lying down (bag on the back) or a mail coif's aventail (bag 0)
  function addCowl(host, cw) {
    if (!host || !host.skeleton) return; const sk = host.skeleton;
    const S3 = bindOf(sk, "spine_03"), N = bindOf(sk, "neck_01"), BL = bindOf(sk, "ball_l"), FL = bindOf(sk, "foot_l"); if (!S3 || !N) return;
    const fwd = BL && FL ? Math.sign(BL.p.z - FL.p.z) || 1 : 1, rs = 20, hs = 5, cx = N.p.x, cz = N.p.z - fwd * .015, y0 = N.p.y + (cw.y0 || .05), h = cw.h || .17;
    const pos = [], si = [], sw = [], ix = [];
    for (let j = 0; j <= hs; j++) { const v = j / hs, y = y0 - v * h, r = (cw.r0 || .085) + v * v * (cw.r1 || .12);
      for (let i = 0; i <= rs; i++) { const a = i / rs * Math.PI * 2, back = Math.max(0, -Math.cos(a)), bag = cw.bag ? 1 + back * back * .7 * Math.sin(v * Math.PI) : 1;
        const rr = r * bag * (1 + Math.sin(a * 6) * .03 * v); pos.push(cx + Math.sin(a) * rr, y - (cw.bag ? back * back * .05 * v : 0), cz + fwd * Math.cos(a) * rr * .92);
        si.push(N.i, S3.i, 0, 0); const wn = Math.max(0, 1 - v * 1.4); sw.push(wn, 1 - wn, 0, 0); } }
    for (let j = 0; j < hs; j++) for (let i = 0; i < rs; i++) { const a = j * (rs + 1) + i, b = a + rs + 1; ix.push(a, b, a + 1, b, b + 1, a + 1); }
    skinnedSheet(host, pos, si, sw, ix, cw.kind, cw.color, cw.bag ? "Hood" : "Coif");
  }
  // hide the base body below the neck (the outfit covers it). Bind-pose model Y is used so it holds in every pose.
  function clipBody(mat, body) {
    const ms = Array.isArray(mat) ? mat : [mat];
    for (const m of ms) {
      const prev = m.onBeforeCompile;
      m.onBeforeCompile = (sh, r) => {
        prev && prev(sh, r);
        sh.vertexShader = "varying float vBindY; varying float vBindX;\n" + sh.vertexShader.replace("#include <begin_vertex>", "#include <begin_vertex>\n vBindY = position.y; vBindX = position.x;");
        sh.fragmentShader = "varying float vBindY; varying float vBindX;\n" + sh.fragmentShader.replace("void main() {", "void main() {\n if (vBindY < " + (body === "female" ? "1.40" : "1.47") + " || abs(vBindX) > 0.115) discard;");
      };
      const pk = m.customProgramCacheKey; m.customProgramCacheKey = () => "clipbody" + body + (pk ? pk.call(m) : (m.side || 0));
    }
  }

  function pose(inst, clip, o) {
    const c = S.clips[clip] || S.clips["Idle_Loop"]; if (!c) return;
    for (const mx of inst.mixers) {
      const root = mx.getRoot(), id = root.uuid + c.name;
      let a = inst.actions[id];
      if (!a) { a = inst.actions[id] = mx.clipAction(c); }
      if (inst.cur !== clip) { mx.stopAllAction(); a.reset(); a.play(); }
      a.paused = true;
      const d = c.duration || 1;
      a.time = o.f != null ? Math.min(d - 1e-3, o.f * d) : ((o.t || 0) % d + d) % d;
      mx.update(0);
    }
    inst.cur = clip;
  }
  // two-bone aim (axis-agnostic): rotate `bone` so its child points at world target `tw`
  const _a = new T.Vector3(), _b = new T.Vector3(), _c = new T.Vector3(), _q = new T.Quaternion(), _qw = new T.Quaternion(), _qp = new T.Quaternion();
  function aim(bone, child, tw) {
    bone.updateMatrixWorld(true);
    bone.getWorldPosition(_a); child.getWorldPosition(_b);
    const cur = _b.sub(_a).normalize(), want = _c.copy(tw).sub(_a).normalize();
    _q.setFromUnitVectors(cur, want);
    bone.getWorldQuaternion(_qw); bone.parent.getWorldQuaternion(_qp);
    bone.quaternion.copy(_qp.invert().multiply(_q.multiply(_qw)));
    bone.updateMatrixWorld(true);
  }
  // hands joined in prayer before the chest; computed on the first skeleton, copied to the rest
  // ---------- authored kneel (applied after the mixer, on top of "Fixing_Kneeling", which keys every bone) ----------
  // The source clip only goes down on ONE knee, hunched over a task. kneelPose() turns it into a prayer kneel:
  //   phase 1 (clip 0 -> .18, played by the game's Anim): he steps forward and lowers onto one knee;
  //   phase 2 (.6 s after reaching the knee): the planted leg comes down too, mirrored beside the first knee (both knees),
  //   the back straightens, the head bows, the hands rise and join before the chest, fingers together.
  // Everything blends by weight from the mixer's pose (slerp per bone), so it never snaps; nothing allocates per frame.
  const _k = { p: new T.Vector3(), q: new T.Vector3(), r: new T.Vector3(), s: new T.Vector3(), fwd: new T.Vector3(), side: new T.Vector3(), up: new T.Vector3(0, 1, 0),
    c: new T.Vector3(), nk: new T.Vector3(), hands: new T.Vector3(), out: new T.Vector3(), q0: new T.Quaternion(), qa: new T.Quaternion(), m: new T.Matrix4(), ax: new T.Vector3() };
  const smooth = (x) => (x = x < 0 ? 0 : x > 1 ? 1 : x, x * x * (3 - 2 * x));
  // aim with weight: slerp from the current (mixer) rotation toward the aimed one
  function aimW(bone, child, tw, w) { if (w <= 0) return; _k.q0.copy(bone.quaternion); aim(bone, child, tw); if (w < 1) { bone.quaternion.slerpQuaternions(_k.q0, bone.quaternion, w); bone.updateMatrixWorld(true); } }
  const syncB = (B, names) => { for (const n of names) { const arr = B[n]; if (!arr) continue; for (let i = 1; i < arr.length; i++) arr[i].quaternion.copy(arr[0].quaternion); } };
  const NOW = () => (window.V3API ? V3API.time : performance.now() / 1000);
  const LEGS = ["thigh_l", "calf_l", "foot_l", "thigh_r", "calf_r", "foot_r"], SPINE = ["spine_01", "spine_02", "spine_03", "neck_01", "Head"], ARMS = ["upperarm_l", "lowerarm_l", "hand_l", "upperarm_r", "lowerarm_r", "hand_r"];
  const FING = []; for (const sd of ["l", "r"]) for (const f of ["index", "middle", "ring", "pinky", "thumb"]) for (const j of ["01", "02", "03"]) FING.push(f + "_" + j + "_" + sd);
  // o.hands: 0 = leave the arms to the caller (hand-hold IK); o.bow: head bow 0..1
  function prayHands(inst, k, o) {
    const B = inst.bones, g = (n) => B[n] && B[n][0];
    const chest = g("spine_03"), neck = g("neck_01"), pel = g("pelvis"); if (!chest || !neck || !pel) return;
    const hands = !o || o.hands !== 0, bow = o && o.bow != null ? o.bow : 0.45;
    // where are we in the kneel? (clip time of the descent, then a timer for the second knee)
    let a = null; const clip = S.clips && S.clips.Fixing_Kneeling; if (clip) for (const mx of inst.mixers) { a = mx.existingAction(clip); if (a) break; }
    const d = clip ? clip.duration : 1, ct = a ? a.time / d : 1, now = NOW();
    const st = inst._kn || (inst._kn = { t0: now, last: now, down: 0 });
    if (now - st.last > .5 || now < st.last) { st.t0 = now; st.down = ct > .17 ? now - 9 : 0; } // (re)entered the kneel
    st.last = now; if (!st.down && ct > .17) st.down = now;
    const w1 = smooth((ct - .06) / .1);                         // back straightens as he goes down
    const w2 = st.down ? smooth((now - st.down - .15) / .7) : 0;  // second knee + hands joined
    inst.root.updateMatrixWorld(true);
    const fwd = _k.fwd.set(0, 0, 1).transformDirection(inst.model.matrixWorld).setY(0).normalize(), up = _k.up;
    const side = _k.side.crossVectors(up, fwd).normalize();
    // --- both knees: mirror the kneeling leg (the lower knee) onto the planted one, across the body's mid-plane ---
    const cl = g("calf_l"), cr = g("calf_r");
    if (w2 > 0 && cl && cr && g("thigh_l") && g("thigh_r") && g("foot_l") && g("foot_r")) {
      cl.getWorldPosition(_k.p); cr.getWorldPosition(_k.q);
      const kn = _k.p.y < _k.q.y ? "l" : "r", pl = kn === "l" ? "r" : "l";
      pel.getWorldPosition(_k.c);
      const mir = (v) => { const dd = _k.r.copy(v).sub(_k.c).dot(side); return v.addScaledVector(side, -2 * dd); };
      // knee target: mirrored kneeling knee, a hand's width apart; foot target: mirrored kneeling foot (instep on the floor)
      g("calf_" + kn).getWorldPosition(_k.s); mir(_k.s); _k.r.copy(_k.s).sub(_k.c); const sd0 = _k.r.dot(side), wantSd = Math.sign(sd0 || (pl === "l" ? 1 : -1)) * Math.max(Math.abs(sd0), .1 * k);
      _k.s.addScaledVector(side, wantSd - sd0);
      aimW(g("thigh_" + pl), g("calf_" + pl), _k.s, w2);
      g("foot_" + kn).getWorldPosition(_k.s); mir(_k.s); _k.r.copy(_k.s).sub(_k.c); const fs0 = _k.r.dot(side); _k.s.addScaledVector(side, wantSd - fs0);
      aimW(g("calf_" + pl), g("foot_" + pl), _k.s, w2);
      // the foot copies the kneeling foot's world orientation, mirrored (toes pointing back, sole up)
      const fk = g("foot_" + kn), fp = g("foot_" + pl), bk = g("ball_" + kn), bp = g("ball_" + pl);
      if (bk && bp) { bk.getWorldPosition(_k.s); mir(_k.s); _k.r.copy(_k.s).sub(_k.c); const bs0 = _k.r.dot(side); _k.s.addScaledVector(side, wantSd - bs0); aimW(fp, bp, _k.s, w2); }
      syncB(B, LEGS);
    }
    // --- straight back, bowed head; a slow breath in the chest ---
    const chain = SPINE.map(g);
    if (chain.every(Boolean)) {
      const br = Math.sin(now * 1.6) * .012;
      for (let i = 0; i < 3; i++) { chain[i].getWorldPosition(_k.p); _k.p.addScaledVector(up, 1).addScaledVector(fwd, .06 + br + (o && o.lean || 0)); aimW(chain[i], chain[i + 1], _k.p, w1); }
      chain[3].getWorldPosition(_k.p); _k.p.addScaledVector(up, 1).addScaledVector(fwd, .25 + bow * w2); aimW(chain[3], chain[4], _k.p, w1);
      syncB(B, SPINE);
    }
    if (!hands) return;
    // --- hands joined before the chest, palms together, fingers up ---
    chest.getWorldPosition(_k.c); neck.getWorldPosition(_k.nk);
    _k.hands.copy(_k.c).lerp(_k.nk, .05).addScaledVector(fwd, .22 * k).addScaledVector(up, -.03 * k);
    const wh = smooth(w1 * .35 + w2 * .65);
    for (const sd of ["l", "r"]) {
      const ua = g("upperarm_" + sd), la = g("lowerarm_" + sd), hd = g("hand_" + sd), mf = g("middle_01_" + sd); if (!ua || !la || !hd) continue;
      ua.getWorldPosition(_k.s);
      _k.out.copy(_k.s).sub(_k.c).setY(0); _k.out.addScaledVector(fwd, -_k.out.dot(fwd)).normalize();
      _k.p.copy(_k.s).addScaledVector(up, -.2 * k).addScaledVector(fwd, .08 * k).addScaledVector(_k.out, .06 * k); aimW(ua, la, _k.p, wh);
      _k.p.copy(_k.hands).addScaledVector(_k.out, .016 * k); aimW(la, hd, _k.p, wh);
      if (mf) { _k.p.copy(_k.hands).addScaledVector(up, .12 * k).addScaledVector(fwd, .03 * k).addScaledVector(_k.out, .008 * k); aimW(hd, mf, _k.p, wh); }
    }
    // fingers together and straight (relax the clip's task grip toward the bind pose)
    if (inst.restQ) for (const n of FING) { const b = g(n), rq = inst.restQ[n]; if (b && rq) b.quaternion.slerp(rq, wh * .85); }
    syncB(B, ARMS); syncB(B, FING);
  }
  // relaxed or gripping fingers for IK hands: curl 0 = bind (open), 1 = closed fist; driven around each joint's own bend axis
  function curlFingers(inst, sd, curl, thumb) {
    const B = inst.bones, g = (n) => B[n] && B[n][0]; if (!inst.restQ) return;
    for (const f of ["index", "middle", "ring", "pinky", "thumb"]) for (let j = 1; j <= 3; j++) {
      const n = f + "_0" + j + "_" + sd, b = g(n), rq = inst.restQ[n]; if (!b || !rq) continue;
      const c = f === "thumb" ? (thumb == null ? curl * .5 : thumb) : curl * (j === 1 ? .8 : 1) * (f === "pinky" ? 1.1 : f === "index" ? .9 : 1);
      _k.qa.setFromAxisAngle(_k.ax.set(1, 0, 0), c * (f === "thumb" ? .6 : 1.25)); // the rig's finger joints bend about local +X (from the clips' grips)
      b.quaternion.copy(rq).multiply(_k.qa);
    }
    syncB(B, FING);
  }
  function legacyPrayHands(inst, k) {
    const B = inst.bones, g = (n) => B[n] && B[n][0];
    const chest = g("spine_03"), neck = g("neck_01"); if (!chest || !neck) return;
    inst.root.updateMatrixWorld(true);
    const fwd = new T.Vector3(0, 0, 1).transformDirection(inst.model.matrixWorld).setY(0).normalize();
    const up = new T.Vector3(0, 1, 0);
    const c = new T.Vector3(), nk = new T.Vector3(); chest.getWorldPosition(c); neck.getWorldPosition(nk);
    // straighten the back (the source clip is hunched over a task), head slightly bowed
    const chain = ["spine_01", "spine_02", "spine_03", "neck_01", "Head"].map(g);
    if (chain.every(Boolean)) {
      const p0 = new T.Vector3();
      for (let i = 0; i < 3; i++) { chain[i].getWorldPosition(p0); aim(chain[i], chain[i + 1], p0.clone().addScaledVector(up, 1).addScaledVector(fwd, 0.08)); }
      chain[3].getWorldPosition(p0); aim(chain[3], chain[4], p0.clone().addScaledVector(up, 1).addScaledVector(fwd, 0.45));
      for (const n of ["spine_01", "spine_02", "spine_03", "neck_01"]) { const arr = B[n]; for (let i = 1; i < arr.length; i++) arr[i].quaternion.copy(arr[0].quaternion); }
    }
    chest.getWorldPosition(c); neck.getWorldPosition(nk);
    const hands = c.clone().lerp(nk, 0.05).addScaledVector(fwd, 0.22 * k);
    for (const sd of ["l", "r"]) {
      const ua = g("upperarm_" + sd), la = g("lowerarm_" + sd), hd = g("hand_" + sd); if (!ua || !la || !hd) continue;
      const sh = new T.Vector3(); ua.getWorldPosition(sh);
      const out = sh.clone().sub(c).setY(0); out.addScaledVector(fwd, -out.dot(fwd)); out.normalize();
      const elbow = sh.clone().addScaledVector(up, -0.2 * k).addScaledVector(fwd, 0.1 * k).addScaledVector(out, 0.05 * k);
      aim(ua, la, elbow);
      aim(la, hd, hands.clone().addScaledVector(out, 0.012 * k));
    }
    // mirror the solved local rotations onto every other skeleton copy
    for (const n of ["upperarm_l", "lowerarm_l", "upperarm_r", "lowerarm_r"]) { const arr = B[n]; if (!arr) continue; for (let i = 1; i < arr.length; i++) arr[i].quaternion.copy(arr[0].quaternion); }
  }

  // ---------- render ----------
  const tmpV = new T.Vector3();
  function ensureGL(w, h) {
    if (!S.renderer) {
      const cv = document.createElement("canvas");
      S.renderer = new T.WebGLRenderer({ canvas: cv, alpha: true, antialias: true, preserveDrawingBuffer: true, premultipliedAlpha: true });
      S.renderer.setPixelRatio(1); S.renderer.outputColorSpace = T.SRGBColorSpace; S.renderer.setClearColor(0x000000, 0);
      S.scene = new T.Scene();
      S.cam = new T.OrthographicCamera(-1, 1, 1, -1, -100, 100);
      const hemi = new T.HemisphereLight(0xd8d0ff, 0x281828, 0.55); S.scene.add(hemi);
      const key = new T.DirectionalLight(0xfff0dc, 2.3); key.position.set(-2, 3, 3); S.scene.add(key);
      const fill = new T.DirectionalLight(0x6a78c8, 0.5); fill.position.set(3, 1, -2); S.scene.add(fill);
      S.key = key;
    }
    if (w > S.maxW || h > S.maxH) { S.maxW = Math.max(w, S.maxW); S.maxH = Math.max(h, S.maxH); S.renderer.setSize(S.maxW, S.maxH, false); }
  }
  // Render character `key` in pose `p`. Box is in world units around the feet: [-bw/2, bw/2] x [-bh+pad, pad]
  function render(key, p, R, bw, bh, pad, s) {
    const inst = S.inst[key] || (S.inst[key] = build(key));
    const pw = Math.ceil(bw * R), ph = Math.ceil(bh * R);
    ensureGL(pw, ph);
    const [clip, o] = clipFor(p);
    pose(inst, clip, o);
    const sp = inst.spec, wantH = 35 * (s || 1) * (sp.child ? 0.98 : 1);
    const k = wantH / inst.baseH;
    inst.root.scale.setScalar(k);
    inst.root.position.set(0, -inst.feet * k, 0);
    inst.model.rotation.y = Math.PI / 2 - (o.lie ? 0 : sp.yaw);
    // child proportions: larger head
    for (const hb of inst.bones["Head"] || []) hb.scale.setScalar(sp.child ? 1.2 : 1);
    if (o.pray) prayHands(inst, k);
    if (inst.root.parent !== S.scene) { for (const k2 in S.inst) if (S.inst[k2].root.parent) S.scene.remove(S.inst[k2].root); S.scene.add(inst.root); }
    for (const k2 in S.inst) S.inst[k2].root.visible = k2 === key;
    const c = S.cam; c.left = -bw / 2; c.right = bw / 2; c.top = bh - pad; c.bottom = -pad; c.position.set(0, 0, 50); c.lookAt(0, 0, 0); c.updateProjectionMatrix();
    U.res.value.set(pw, ph); U.outlinePx.value = Math.max(1, Math.min(2.4, R * 0.32));
    const r = S.renderer; r.setViewport(0, S.maxH - ph, pw, ph); r.setScissor(0, S.maxH - ph, pw, ph); r.setScissorTest(true);
    r.clear(); r.render(S.scene, c);
    inst.root.updateMatrixWorld(true);
    const at = (n) => { const b = inst.bones[n] && inst.bones[n][0]; if (!b) return null; b.getWorldPosition(tmpV); return [tmpV.x, -tmpV.y]; };
    return { cv: r.domElement, sx: 0, sy: 0, pw, ph,
      hand: at("hand_r") || [4, -18], handB: at("hand_l") || [2, -18], head: at("Head") || [0, -30], neck: at("neck_01") || [0, -28] };
  }

  const PARTS = ["male_head", "female_head", "male_peasant", "male_ranger", "female_peasant", "hair_parted", "hair_long", "hair_beard", "hair_buzzed", "hair_buns", "brows_m", "brows_f"];
  function init(base) {
    S.base = base;
    const all = PARTS.map((n) => loadGLB(n).then((g) => { S.glb[n] = g; }));
    all.push(loadGLB("anims").then((g) => { for (const c of g.animations) S.clips[c.name] = c; }));
    return Promise.all(all).then(() => { S.loaded = 1; }).catch((e) => { S.err = e; console.warn("VCHAR load failed", e); });
  }
  window.VCHAR = {
    init, render, keyOf, CAST, S, build, pose, clipFor, toonMat, outlineMat, prayHands, curlFingers, U, pbrMat, propMat, kindOf, tex, envMap, MOBILE,
    ready: () => S.loaded === 1 && !S.err && !window.VCHAR_OFF,
    has: (o) => S.loaded === 1 && !S.err && !window.VCHAR_OFF && !!keyOf(o),
  };
})();
