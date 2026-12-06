// VIGIL — 3D character renderer (Belmont's Curse-style cel shading, ink outline, rim light).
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
    elias: { body: "male", parts: ["male_peasant", "hair_parted", "brows_m"], yaw: 0.42,
      mats: { MI_Peasant: { filt: "contrast(1.12)", rules: [{ smax: 0.22, lmin: 0.45, l: 0.86, s: 0.6 }, { h: BROWN, to: 24, s: 0.95, l: 0.78 }] },
              MI_Hair: { color: 0x3a2414 }, MI_Superhero_Male: { color: SKIN_MID }, MI_Regular_Male: { color: SKIN_MID } } },
    young: { body: "male", parts: ["male_peasant", "hair_parted", "brows_m"], yaw: 0.42, child: 1,
      mats: { MI_Peasant: { rules: [{ h: BROWN, to: 26, l: 0.9 }] }, MI_Hair: { color: 0x3a2414 }, MI_Superhero_Male: { color: SKIN_LIGHT }, MI_Regular_Male: { color: SKIN_LIGHT } } },
    boy: { body: "male", parts: ["male_peasant", "hair_buzzed", "brows_m"], yaw: 0.42, child: 1,
      mats: { MI_Peasant: { rules: [{ smax: 0.22, lmin: 0.45, l: 0.8, to: 40, sa: 0.2 }, { h: BROWN, to: 40, s: 0.6 }] }, MI_Hair: { color: 0x4a3020 }, MI_Superhero_Male: { color: SKIN_LIGHT }, MI_Regular_Male: { color: SKIN_LIGHT } } },
    mira: { body: "female", parts: ["female_peasant", "hair_buns", "brows_f"], yaw: 0.42, child: 1, robe: { color: 0x2c4a8a, len: 0.66, top: 0.16, bot: 0.3, up: 0.1 },
      mats: { MI_Peasant: { rules: [{ smax: 0.2, lmin: 0.5 }, { h: [0, 70], smin: 0.12, to: 220, s: 1.5, l: 0.95 }, { h: [70, 360], to: 220, s: 1.3 }] }, MI_Hair: { color: 0x7a3a1a }, MI_Superhero_Female: { color: SKIN_LIGHT }, MI_Regular_Female: { color: SKIN_LIGHT } } },
    tomas: { body: "male", parts: ["male_peasant", "hair_buzzed", "hair_beard", "brows_m"], yaw: 0.42,
      mats: { MI_Peasant: { rules: [{ smax: 0.2, lmin: 0.5, l: 0.85 }, { h: BROWN, smin: 0.25, to: 72, s: 0.75, l: 0.85 }] }, MI_Hair: { color: 0x4a3a2e }, MI_Superhero_Male: { color: 0xe0b498 }, MI_Regular_Male: { color: 0xe0b498 } } },
    anselm: { body: "male", parts: ["male_peasant", "hair_buzzed", "hair_beard", "brows_m"], yaw: 0.42, robe: { color: 0x1d1b24, len: 1.02, top: 0.18, bot: 0.33 },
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

  // ---------- shading ----------
  const INK = new T.Color(0x0c0810);
  const grad = (() => { const d = new Uint8Array([46, 118, 190, 255]); const t = new T.DataTexture(d, 4, 1, T.RedFormat); t.minFilter = t.magFilter = T.NearestFilter; t.needsUpdate = true; return t; })();
  const U = { rimColor: { value: new T.Color(1.0, 0.72, 0.42) }, rimStr: { value: 0.85 }, outlinePx: { value: 1.25 }, res: { value: new T.Vector2(256, 256) } };
  function toonMat(src, spec) {
    const m = new T.MeshToonMaterial({ map: src.map || null, color: new T.Color(spec && spec.color != null ? spec.color : 0xffffff), gradientMap: grad,
      transparent: !!src.transparent, alphaTest: src.alphaTest || (src.transparent ? 0.4 : 0), side: src.side });
    if (m.map) m.map.colorSpace = T.SRGBColorSpace;
    m.onBeforeCompile = (sh) => {
      sh.uniforms.rimColor = U.rimColor; sh.uniforms.rimStr = U.rimStr;
      sh.fragmentShader = "uniform vec3 rimColor; uniform float rimStr;\n" + sh.fragmentShader.replace("#include <opaque_fragment>",
        `{ vec3 vN = normalize(normal); float rim = pow(1.0 - clamp(abs(vN.z),0.0,1.0), 2.6);
           float side = smoothstep(-0.2, 0.6, vN.x); // lit from screen-left in camera space
           outgoingLight = outgoingLight * 1.06 + rimColor * rim * side * rimStr; }
         #include <opaque_fragment>`);
    };
    return m;
  }
  function outlineMat() {
    const m = new T.MeshBasicMaterial({ color: INK, side: T.BackSide });
    m.onBeforeCompile = (sh) => {
      sh.uniforms.outlinePx = U.outlinePx; sh.uniforms.res = U.res;
      sh.vertexShader = "uniform float outlinePx; uniform vec2 res;\n" + sh.vertexShader.replace("#include <project_vertex>",
        `#include <project_vertex>
         { vec3 vn = normalize(normalMatrix * objectNormal); vec2 d = normalize(vn.xy + 1e-5);
           gl_Position.xy += d * outlinePx * 2.0 / res * gl_Position.w; }`);
      // MeshBasic only computes objectNormal under these defines
      if (!/beginnormal_vertex/.test(sh.vertexShader)) sh.vertexShader = sh.vertexShader.replace("#include <begin_vertex>", "#include <beginnormal_vertex>\n#include <skinbase_vertex>\n#include <skinnormal_vertex>\n#include <begin_vertex>");
    };
    m.defines = { USE_ENVMAP_OFF: 1 };
    return m;
  }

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
        o.material = ms.map((m) => { const sp = matSpec(spec, m.name); const tm = toonMat(m, sp); if (sp && (sp.filt || sp.rules)) tm.map = filtered(m.map, sp); return tm; });
        if (o.material.length === 1) o.material = o.material[0];
        if (/SuperHero_/i.test(o.name)) { o.userData.bodyClip = 1; clipBody(o.material, spec.body); }
        if (/^Eyes$/i.test(o.name) && spec.shadowFace) o.visible = false;
        o.frustumCulled = false;
        if (o.isSkinnedMesh && !/Eyes|Eyebrows|Brow/i.test(o.name)) outl.push(o);
      });
      for (const o of outl) {
        const ol = new T.SkinnedMesh(o.geometry, outlineMat()); ol.bind(o.skeleton, o.bindMatrix); ol.frustumCulled = false; ol.renderOrder = -1; ol.name = o.name + "_outline";
        if (o.userData.bodyClip) clipBody(ol.material, spec.body);
        o.parent.add(ol);
      }
      model.add(sc);
      mixers.push(new T.AnimationMixer(sc));
    }
    let host = null; model.traverse((o) => { if (!host && o.isSkinnedMesh && /SuperHero_/i.test(o.name)) host = o; });
    if (spec.robe) addRobe(model, bones, spec.robe, host);
    if (spec.hide) model.traverse((o) => { if (o.isMesh && spec.hide.test(o.name)) o.visible = false; });
    // measure in bind pose
    root.updateMatrixWorld(true);
    const actions = {};
    const inst = { key, spec, root, model, mixers, bones, actions, cur: null, scale: 1 };
    pose(inst, "Idle_Loop", { t: 0 });
    const box = new T.Box3().setFromObject(model, true); const hgt = box.max.y - box.min.y || 1.8;
    inst.baseH = hgt; inst.feet = box.min.y;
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
    const mat = toonMat({ map: null }, { color: rb.color }); mat.side = T.DoubleSide;
    const m = new T.SkinnedMesh(geo, mat), ol = new T.SkinnedMesh(geo, outlineMat());
    for (const x of [m, ol]) { x.bind(sk, host.bindMatrix); x.frustumCulled = false; host.parent.add(x); }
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
      m.customProgramCacheKey = () => "clipbody" + body + (m.side || 0);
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
  function prayHands(inst, k) {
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
    init, render, keyOf, CAST, S, build, pose, clipFor, toonMat, outlineMat, prayHands, U,
    ready: () => S.loaded === 1 && !S.err && !window.VCHAR_OFF,
    has: (o) => S.loaded === 1 && !S.err && !window.VCHAR_OFF && !!keyOf(o),
  };
})();
