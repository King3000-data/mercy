// MERCY — input devices, key bindings, prompt glyphs, pause menu and per-device control help.
// Loaded BEFORE game.js. Owns:
//   INPUT.device          "kbm" | "pad" | "touch"  (the device the player used last; switches live)
//   INPUT.padType         "xbox" | "ps" | "switch"  (from the gamepad id string)
//   INPUT.key             action table fed by the keyboard (game.js readInput reads it; V3DBG.run writes it)
//   INPUT.touch           action table fed by touch.js (also exported as window.V3TOUCH by game.js)
//   INPUT.poll()          gamepad + mouse action table for this frame
//   INPUT.glyph(action)   short label for the active device: "E", "RT", "R2", "ZR", "✋ Pray"…
//   INPUT.hint(text)      replaces {tokens} with [glyphs]:  INPUT.hint("Hold {pray} to pray") -> "Hold [E] to pray"
//                         tokens: move path jump attack heavy cut guard roll pray use spare water pulse ward michael rosary pause ok back
//   INPUT.context()       what the use/pray action would do right now ("Pray", "Spare", a story prompt label…) or null
//   INPUT.addContext(fn)  register a context provider: fn(E, G) -> label | null (checked before the built-in ones)
//   INPUT.rumble(ms, k)   short vibration on the active device (pad rumble / phone haptics)
//   INPUT.pause(on), INPUT.paused, INPUT.pauseInput(I)   pause menu (Resume · Controls · Touch settings · Fullscreen)
// Events on window: "inputdevice" (device changed), "inputcfg" (touch settings changed).
(function () {
  "use strict";
  const SV = () => window.SAVE, G = () => window.V3API;
  const IN = window.INPUT = { device: "kbm", padType: "xbox", key: {}, touch: {}, paused: false, ver: 0, onAny: null };
  const hasQ = (k) => new RegExp("[?&]" + k + "(=|&|$)").test(location.search);

  // ---------------- keyboard bindings (remappable, saved) ----------------
  // [combat r4] ONE clean PC scheme: left hand WASD + Space/Shift/Q/E/R/1-3/Tab, right hand J K L I (or the mouse). No hidden aliases.
  //   A/D ←/→ move · W/S ↑/↓ path & aim · Space jump · J / left click strike · K / middle click heavy · L / Shift roll · I / right click guard
  //   E (hold) pray · use · spare · Q holy water · R Holy Pulse (also 1) · 2 Ward · 3 St Michael · Tab rosary · Esc / P pause
  const DEF = { l: ["KeyA", "ArrowLeft"], r: ["KeyD", "ArrowRight"], u: ["KeyW", "ArrowUp"], d: ["KeyS", "ArrowDown"],
    jmp: ["Space"], atk: ["KeyJ"], hvy: ["KeyK"], blk: ["KeyI"], dge: ["KeyL", "ShiftLeft", "ShiftRight"],
    thr: ["KeyQ"], pry: ["KeyE"], pulse: ["KeyR", "Digit1"], ward: ["Digit2"], mic: ["Digit3"], menu: ["Tab"], pause: ["Escape", "KeyP"],
    ok: ["Enter", "NumpadEnter"], esc: ["Escape", "Backspace"] };
  const REMAP = ["l", "r", "u", "d", "jmp", "atk", "hvy", "blk", "dge", "thr", "pry", "pulse", "ward", "mic", "menu", "pause"];
  const BINDV = 4; // bump whenever DEF changes: older saved custom bindings are dropped (they held keys that no longer exist, e.g. Q/E/V all on holy water)
  let binds = {}, CODE = {};
  function loadBinds() { let s = SV() && SV().get("input.keys", null); if (s && SV().get("input.keysV", 0) !== BINDV) { s = null; SV().set("input.keys", null); }
    binds = {}; for (const a in DEF) binds[a] = (s && Array.isArray(s[a]) && s[a].length ? s[a] : DEF[a]).slice(); rebuild(); }
  function rebuild() { CODE = {}; for (const a in binds) for (const c of binds[a]) (CODE[c] || (CODE[c] = [])).push(a); IN.ver++; HC.clear(); }
  function saveBinds() { if (SV()) { SV().set("input.keys", binds); SV().set("input.keysV", BINDV); } rebuild(); }
  IN.bind = function (act, code) { for (const a of REMAP) if (a !== act) binds[a] = binds[a].filter((c) => c !== code); const cur = binds[act].filter((c) => c !== code); binds[act] = [code, ...cur.slice(1)]; saveBinds(); };
  IN.resetBinds = function () { if (SV()) SV().set("input.keys", null); loadBinds(); };
  IN.binds = () => binds;

  // ---------------- touch settings (saved) ----------------
  const TDEF = { size: 1, alpha: .6, mode: "buttons", haptics: 1, left: 0 };
  IN.touchCfg = Object.assign({}, TDEF, (window.SAVE && SAVE.get("input.touch", null)) || {});
  IN.setTouch = function (k, v) { IN.touchCfg[k] = v; if (SV()) SV().set("input.touch", IN.touchCfg); HC.clear(); IN.ver++; dispatchEvent(new Event("inputcfg")); };

  // ---------------- active device ----------------
  const coarse = matchMedia("(pointer: coarse)").matches, fine = matchMedia("(any-pointer: fine)").matches;
  IN.touchCapable = coarse || "ontouchstart" in window || navigator.maxTouchPoints > 0 || hasQ("touch");
  IN.device = hasQ("touch") || (coarse && !fine) || (coarse && /Android|iPhone|iPad/i.test(navigator.userAgent)) ? "touch" : "kbm";
  function setDev(d) { if (IN.device === d) return; IN.device = d; IN.ver++; HC.clear(); dispatchEvent(new Event("inputdevice")); }
  IN.setDevice = setDev;

  const key = IN.key;
  addEventListener("keydown", (e) => {
    if (remapWait) { e.preventDefault(); e.stopImmediatePropagation(); if (e.code !== "Escape") IN.bind(remapWait, e.code); remapWait = null; renderPause(); return; }
    setDev("kbm"); const acts = CODE[e.code]; if (acts) { for (const a of acts) key[a] = 1; if (!e.ctrlKey && !e.metaKey) e.preventDefault(); }
    if (IN.onAny) IN.onAny();
  });
  addEventListener("keyup", (e) => { const acts = CODE[e.code]; if (acts) for (const a of acts) key[a] = 0; });
  const clearKeys = () => { for (const k in key) key[k] = 0; for (const k in mouse) mouse[k] = 0; };
  addEventListener("blur", clearKeys); // no stuck keys after alt-tab
  // mouse: left = strike, right = guard, middle = heavy (only on the game canvas)
  const mouse = {};
  addEventListener("pointerdown", (e) => {
    if (e.pointerType === "touch" || e.pointerType === "pen") { setDev("touch"); return; }
    if (e.pointerType !== "mouse") return; setDev("kbm");
    if (e.target && e.target.id === "gl" && !IN.paused) { const a = ["atk", "hvy", "blk"][e.button]; if (a) mouse[a] = 1; }
  }, true);
  addEventListener("pointerup", (e) => { if (e.pointerType === "mouse") { const a = ["atk", "hvy", "blk"][e.button]; if (a) mouse[a] = 0; } }, true);
  addEventListener("contextmenu", (e) => { if (e.target && (e.target.id === "gl" || e.target.closest && e.target.closest("#tc"))) e.preventDefault(); });
  addEventListener("touchstart", () => setDev("touch"), { passive: true, capture: true });

  // ---------------- gamepad (standard mapping) ----------------
  // A jump · B roll · X strike · Y heavy/thrust · LB guard · RB holy water · LT Holy Pulse · RT pray/use (hold)
  // left stick / d-pad move & choose path · right stick = directional cut · L3 Ward · R3 St Michael · View/Select rosary · Menu/Start pause
  const PAD = {}, padPrev = [];
  const SWD = (x, y) => { const a = Math.atan2(-y, x) * 180 / Math.PI; return a > 65 && a < 115 ? "up" : (a >= 20 && a <= 65) || (a >= 115 && a <= 160) ? "diag" : a < -40 && a > -140 ? "down" : "thrust"; };
  function padType(id) { return /xbox|xinput|045e/i.test(id) ? "xbox" : /054c|playstation|dualshock|dualsense|ps[345]|wireless controller/i.test(id) ? "ps" : /057e|nintendo|switch|joy-?con|pro controller/i.test(id) ? "switch" : "xbox"; }
  IN.poll = function () {
    for (const k in PAD) PAD[k] = 0; PAD.sw = null; PAD.swF = 0;
    const pads = navigator.getGamepads ? navigator.getGamepads() : [];
    for (let gi = 0; gi < pads.length; gi++) { const g = pads[gi]; if (!g || !g.connected) continue;
      const bt = g.buttons, b = (i) => !!(bt[i] && (bt[i].pressed || bt[i].value > .5)), ax = g.axes[0] || 0, ay = g.axes[1] || 0, rx = g.axes[2] || 0, ry = g.axes[3] || 0;
      let pressed = 0; for (let i = 0; i < bt.length; i++) { const v = b(i); if (v && !padPrev[gi * 32 + i]) pressed = 1; padPrev[gi * 32 + i] = v; }
      if (pressed || Math.abs(ax) > .5 || Math.abs(ay) > .5 || Math.abs(rx) > .5 || Math.abs(ry) > .5) { const t = padType(g.id || ""); if (t !== IN.padType) { IN.padType = t; IN.ver++; HC.clear(); } setDev("pad"); if (pressed && IN.onAny) IN.onAny(); }
      PAD.l |= ax < -.35 || b(14); PAD.r |= ax > .35 || b(15); PAD.u |= ay < -.5 || b(12); PAD.d |= ay > .5 || b(13);
      PAD.jmp |= b(0); PAD.dge |= b(1); PAD.atk |= b(2); PAD.hvy |= b(3); PAD.blk |= b(4); PAD.thr |= b(5); PAD.pulse |= b(6); PAD.pry |= b(7);
      PAD.menu |= b(8); PAD.pause |= b(9); PAD.ward |= b(10); PAD.mic |= b(11); PAD.ok |= b(0); PAD.esc |= b(1);
      if (Math.hypot(rx, ry) > .6) { PAD.atk = 1; PAD.sw = SWD(rx, ry); PAD.swF = PAD.sw === "up" || PAD.sw === "down" ? 0 : rx >= 0 ? 1 : -1; } }
    for (const k in mouse) if (mouse[k]) PAD[k] = 1;
    return PAD;
  };
  IN.rumble = function (ms = 60, k = .5) {
    if (IN.device === "touch") { if (IN.touchCfg.haptics && navigator.vibrate) navigator.vibrate(ms); return; }
    if (IN.device !== "pad" || !navigator.getGamepads) return;
    for (const g of navigator.getGamepads()) { const v = g && g.vibrationActuator; if (v && v.playEffect) v.playEffect("dual-rumble", { duration: ms, strongMagnitude: k, weakMagnitude: k * .6 }).catch(() => {}); }
  };

  // ---------------- glyphs ----------------
  const ALIAS = { jump: "jmp", attack: "atk", strike: "atk", heavy: "hvy", thrust: "hvy", execute: "hvy", guard: "blk", block: "blk", parry: "blk", roll: "dge", dodge: "dge",
    water: "thr", holywater: "thr", pray: "pry", use: "pry", spare: "pry", interact: "pry", michael: "mic", rosary: "menu", back: "esc", confirm: "ok", left: "l", right: "r", up: "u", down: "d" };
  const PADN = {
    xbox: { jmp: "A", dge: "B", atk: "X", hvy: "Y", blk: "LB", thr: "RB", pulse: "LT", pry: "RT", menu: "View", pause: "Menu", ward: "L3", mic: "R3", ok: "A", esc: "B" },
    ps: { jmp: "✕", dge: "○", atk: "□", hvy: "△", blk: "L1", thr: "R1", pulse: "L2", pry: "R2", menu: "Create", pause: "Options", ward: "L3", mic: "R3", ok: "✕", esc: "○" },
    switch: { jmp: "B", dge: "A", atk: "Y", hvy: "X", blk: "L", thr: "R", pulse: "ZL", pry: "ZR", menu: "−", pause: "+", ward: "L3", mic: "R3", ok: "B", esc: "A" } };
  const PADX = { move: "left stick", path: "left stick ↑/↓", cut: "right stick", l: "←", r: "→", u: "↑", d: "↓" };
  const TOUCHN = { jmp: "Jump", dge: "Roll", atk: "Attack", hvy: "hold Attack", blk: "Guard", thr: "Holy water", pulse: "Pulse", ward: "Ward", mic: "St Michael",
    menu: "Rosary", pause: "☰", pry: "✋ Pray", ok: "tap", esc: "✕", move: "left thumb-stick", path: "stick ↑/↓", cut: "swipe on Attack", l: "stick ←", r: "stick →", u: "stick ↑", d: "stick ↓" };
  const KN = { Space: "Space", ShiftLeft: "Shift", ShiftRight: "R-Shift", ControlLeft: "Ctrl", ControlRight: "R-Ctrl", AltLeft: "Alt", Tab: "Tab", Escape: "Esc", Enter: "Enter", NumpadEnter: "Enter",
    Backspace: "Backspace", ArrowLeft: "←", ArrowRight: "→", ArrowUp: "↑", ArrowDown: "↓", Semicolon: ";", Comma: ",", Period: ".", Slash: "/", Quote: "'", BracketLeft: "[", BracketRight: "]", Minus: "-", Equal: "=", Backquote: "`", Backslash: "\\" };
  const kname = (c) => KN[c] || (/^Key/.test(c) ? c.slice(3) : /^Digit/.test(c) ? c.slice(5) : /^Numpad/.test(c) ? "Num " + c.slice(6) : c);
  IN.keyName = kname;
  const k1 = (a) => kname((binds[a] || [])[0] || "?");
  function glyphFor(dev, a) {
    a = ALIAS[a] || a;
    if (dev === "pad") return PADX[a] || (PADN[IN.padType] || PADN.xbox)[a] || a;
    if (dev === "touch") { const ges = IN.touchCfg.mode === "gestures";
      if (ges && a === "atk") return "tap right side"; if (ges && a === "cut") return "swipe right side"; if (ges && a === "blk") return "hold right side"; if (ges && a === "hvy") return "hold & release right side";
      return TOUCHN[a] || a; }
    if (a === "move") return k1("l") + "/" + k1("r");
    if (a === "path") return k1("u") + "/" + k1("d");
    if (a === "cut") return k1("u") + "/" + k1("d") + "/toward + " + k1("atk");
    return k1(a);
  }
  IN.glyph = (a) => glyphFor(IN.device, a);
  const HC = new Map();
  IN.hint = function (s) { if (!s || s.indexOf("{") < 0) return s; let r = HC.get(s); if (r) return r; r = s.replace(/\{(\w+)\}/g, (m, t) => "[" + IN.glyph(t) + "]"); if (HC.size > 300) HC.clear(); HC.set(s, r); return r; };

  // ---------------- context: what "use / pray" would do right now ----------------
  const CTX = [];
  IN.addContext = (fn) => { CTX.push(fn); };
  IN.context = function () {
    const g = G(), ST = window.STORY; if (!g || !g.E || g.mode !== "play") return null; const E = g.E;
    if (ST && ST.hold) return "Hold: " + (ST.hold.label || "pray");
    if (g.dlg || g.ctrl === 0 || E.dead) return null;
    for (const fn of CTX) { try { const r = fn(E, g); if (r) return r; } catch (_) {} }
    if (ST && ST.prompt && E.br === ST.prompt.br && Math.abs(E.s - ST.prompt.s) < ST.prompt.r) return ST.prompt.label;
    const fs = g.foes, M = window.MERCY, yl = (e) => M && M.yielding ? M.yielding(e) : (e.st === "yield" && !e.alive && !e.gone);
    for (let i = 0; i < fs.length; i++) { const e = fs[i]; if (yl(e) && e.br === E.br && Math.abs(e.s - E.s) < 2.4) return "Spare"; } // CORE's design: no "spare" prompt — the ✋ simply offers to pray near him (touch needs a way to hold pray)
    if (E.hp < E.maxhp && E.fervor >= 30 && E.onG) return "Pray";
    return null;
  };

  // ---------------- title line ----------------
  function titleLine() { const t = document.querySelector("#title .k"); if (!t) return;
    t.textContent = IN.device === "touch" ? "tap to begin" : IN.device === "pad" ? `press ${glyphFor("pad", "ok")} to begin` : "press any key to begin"; }

  // ---------------- control help (per device) ----------------
  const ROWS = [["Move", "move"], ["Choose a path at a fork · aim a cut up/down", "path"], ["Jump (↓ + strike in the air = plunge)", "jmp"], ["Strike (3-hit combo, also in the air)", "atk"], ["Directional cuts", "cut"],
    ["Heavy blow / thrust (also: execute a yielding foe)", "hvy"], ["Guard (just before a hit = parry)", "blk"], ["Roll with a direction · backdash without (strike out of either)", "dge"],
    ["Pray · use · show mercy (hold)", "pry"], ["Holy water", "thr"], ["Holy Pulse", "pulse"], ["Ward", "ward"], ["St Michael", "mic"], ["Rosary", "menu"], ["Pause", "pause"]];
  const esc = (s) => String(s).replace(/[&<>"]/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" })[c]);
  function kbList(a) { if (a === "move") return [k1("l") + " / " + k1("r"), kname(binds.l[1] || "") + " / " + kname(binds.r[1] || "")].filter((x) => x.trim() !== "/").join(" · ");
    if (a === "path") return k1("u") + " / " + k1("d") + " near the signpost"; if (a === "cut") return "hold " + k1("u") + ", " + k1("d") + " or toward + " + k1("atk");
    const xs = (binds[a] || []).map(kname); const m = { atk: "left click", blk: "right click", hvy: "middle click" }[a]; return xs.join(" / ") + (m ? " · " + m : ""); }
  function helpHTML(dev, remap) {
    const head = dev === "touch" ? "Touch" : dev === "pad" ? ({ xbox: "Controller (Xbox layout)", ps: "Controller (PlayStation layout)", switch: "Controller (Switch layout)" })[IN.padType] : "Keyboard & mouse";
    let h = `<div class="pzh">${head}</div>`;
    if (dev === "touch") {
      const ges = IN.touchCfg.mode === "gestures";
      h += `<table class="pzt">` + [["Move / choose a path", "Left thumb anywhere on the left half: a stick appears under it. Push ↑/↓ at a fork."],
        ["Strike", ges ? "Tap the right side" : "Tap <b>Attack</b>"], ["Directional cuts", ges ? "Swipe on the right side (up = rising cut, sideways = thrust, down = low cut / plunge)" : "Swipe from <b>Attack</b>: up = rising cut, sideways = thrust, down = low cut / plunge"],
        ["Heavy blow", ges ? "Hold the right side, release" : "Hold <b>Attack</b> until it glows"], ["Jump · Roll", "<b>Jump</b> · <b>Roll</b> (rolls the way you face)"],
        ["Guard / parry", ges ? "Hold the right side" : "Hold <b>Guard</b>; press just before a hit to parry"],
        ["Pray · use · mercy", "Hold the <b>✋</b> button that appears when something can be done (Pray, Spare, Take…). During a prayer you can hold anywhere."],
        ["Execute", "Heavy blow or thrust on a foe who yields"], ["Holy water · prayers", "Small buttons: <b>Holy water</b>, <b>Pulse</b>, <b>Ward</b>, <b>St Michael</b>"], ["Rosary · pause", "<b>Rosary</b> · <b>☰</b> (top right)"]]
        .map(([a, b]) => `<tr><td>${a}</td><td>${b}</td></tr>`).join("") + `</table>`;
      return h; }
    h += `<table class="pzt">`;
    for (const [lab, a] of ROWS) { const v = dev === "pad" ? (a === "move" ? "Left stick / d-pad" : a === "path" ? "Left stick or d-pad ↑/↓ near the signpost" : a === "cut" ? `Right stick (or tilt + ${glyphFor("pad", "atk")})` : glyphFor("pad", a)) : kbList(a);
      const can = remap && REMAP.includes(a);
      h += `<tr class="${can ? "pzb rm" : ""}" ${can ? `data-act="${a}"` : ""}><td>${esc(lab)}</td><td>${remapWait === a ? "<i>press a key… (Esc cancels)</i>" : `<kbd>${esc(v)}</kbd>`}</td></tr>`; }
    h += `</table>`;
    if (remap) h += `<div class="pzs">Click a row (or select it and press Enter) to rebind it. <span class="pzb" data-do="reset">Reset to defaults</span></div>`;
    return h; }
  IN.helpHTML = helpHTML;

  // ---------------- pause menu ----------------
  const css = `#pz{z-index:20;background:rgba(6,4,9,.86)}
  #pz .pzbox{min-width:min(560px,92vw);max-width:94vw;max-height:88vh;overflow:auto;padding:14px 22px;padding-left:max(22px,env(safe-area-inset-left));padding-right:max(22px,env(safe-area-inset-right))}
  #pz h2{font-weight:400;letter-spacing:.3em;color:#f2e2bc;margin:.2em 0 .6em;font-size:28px}
  #pz .pzb{display:block;margin:6px auto;padding:9px 16px;border:1px solid #3a2c26;border-radius:5px;cursor:pointer;color:#efe2c4;max-width:420px;font-size:17px}
  #pz .pzb.sel,#pz .pzb:hover{border-color:#e8c060;background:rgba(232,192,96,.1)}
  #pz table.pzt{border-collapse:collapse;margin:0 auto;text-align:left;font-size:14px}
  #pz .pzt td{padding:5px 10px;border-bottom:1px solid #2a2026;vertical-align:top;color:#e6d8b8} #pz .pzt td:first-child{color:#c8a060;white-space:nowrap}
  #pz tr.pzb{display:table-row;border:none;font-size:14px} #pz tr.pzb.sel td,#pz tr.pzb:hover td{background:rgba(232,192,96,.1)}
  #pz kbd{font:600 13px Georgia,serif;padding:1px 6px;border:1px solid #6a5434;border-radius:3px;background:rgba(40,28,20,.7);color:#f2e2bc}
  #pz .pzh{color:#c8a060;letter-spacing:.08em;margin:4px 0 8px} #pz .pzs{font-size:13px;color:#bfae94;margin-top:10px} #pz .pzs .pzb{display:inline-block;font-size:13px;padding:4px 10px;margin:4px}
  #pz .opt{display:inline-block;margin:0 4px;padding:3px 10px;border:1px solid #3a2c26;border-radius:4px;color:#bfae94} #pz .opt.on{border-color:#e8c060;color:#ffe1a0}
  #pz .foot{font-size:12px;color:#9a8a70;margin-top:12px;font-style:italic}
  #ctlcard{position:fixed;left:50%;top:max(8px,env(safe-area-inset-top));transform:translateX(-50%);z-index:6;pointer-events:none;font:13px Georgia,serif;color:rgba(242,230,204,.92);
    background:rgba(10,6,12,.55);border:1px solid rgba(200,160,96,.35);border-radius:6px;padding:5px 12px;text-align:center;line-height:1.55;max-width:min(92vw,880px);transition:opacity .8s;opacity:0}
  #ctlcard b{color:#e8c060;font-weight:600}
  #rosary .rclose{position:absolute;top:max(10px,env(safe-area-inset-top));right:max(14px,env(safe-area-inset-right));width:54px;height:54px;border-radius:50%;border:1px solid #8a6a3a;
    color:#efe2c4;font-size:26px;display:flex;align-items:center;justify-content:center;background:rgba(20,10,8,.6);cursor:pointer}`;
  const st = document.createElement("style"); st.textContent = css; document.head.appendChild(st);
  const pz = document.createElement("div"); pz.id = "pz"; pz.className = "ov"; pz.hidden = true; pz.innerHTML = `<div class="pzbox"></div>`;
  const card = document.createElement("div"); card.id = "ctlcard";
  const mount = () => { document.body.appendChild(pz); document.body.appendChild(card); const r = document.getElementById("rosary");
    if (r && !r.querySelector(".rclose")) { const x = document.createElement("div"); x.className = "rclose"; x.textContent = "✕"; x.title = "Close";
      x.addEventListener("click", (e) => { e.stopPropagation(); IN.touch.menu = 1; setTimeout(() => { IN.touch.menu = 0; }, 90); }); r.appendChild(x); } titleLine(); };
  let page = "main", sel = 0, remapWait = null;
  function items() { return [...pz.querySelectorAll(".pzb")]; }
  function renderPause() {
    const box = pz.querySelector(".pzbox"); const dev = IN.device;
    if (page === "main") box.innerHTML = `<h2>PAUSED</h2>
      <div class="pzb" data-do="resume">Resume</div><div class="pzb" data-do="controls">Controls</div>
      ${IN.touchCapable ? `<div class="pzb" data-do="touch">Touch controls</div>` : ""}
      ${IN.touchCapable && (document.documentElement.requestFullscreen || document.documentElement.webkitRequestFullscreen) ? `<div class="pzb" data-do="full">Full screen</div>` : ""}
      <div class="foot">${esc(IN.hint(IN.device === "touch" ? "Tap Resume to continue" : "{pause} to resume"))}</div>`;
    else if (page === "controls") box.innerHTML = `<h2>CONTROLS</h2>${helpHTML(dev, dev === "kbm")}<div class="pzb" data-do="main">Back</div>
      <div class="foot">The help follows the device you touch last: keyboard, controller or touch screen.</div>`;
    else if (page === "touch") { const c = IN.touchCfg, o = (k, v, lab) => `<span class="opt ${c[k] === v ? "on" : ""}">${lab}</span>`;
      box.innerHTML = `<h2>TOUCH</h2>
      <div class="pzb" data-do="t-size">Button size: ${o("size", .85, "Small")}${o("size", 1, "Medium")}${o("size", 1.2, "Large")}</div>
      <div class="pzb" data-do="t-alpha">Visibility: ${o("alpha", .4, "Faint")}${o("alpha", .6, "Normal")}${o("alpha", .85, "Strong")}</div>
      <div class="pzb" data-do="t-mode">Style: ${o("mode", "buttons", "Buttons")}${o("mode", "gestures", "Gestures (swipe & hold)")}</div>
      <div class="pzb" data-do="t-left">Hands: ${o("left", 0, "Stick left")}${o("left", 1, "Stick right")}</div>
      <div class="pzb" data-do="t-hap">Vibration: ${o("haptics", 1, "On")}${o("haptics", 0, "Off")}</div>
      <div class="pzb" data-do="main">Back</div>`; }
    const its = items(); sel = Math.max(0, Math.min(sel, its.length - 1)); its.forEach((el, i) => el.classList.toggle("sel", i === sel));
  }
  const cyc = (k, vals) => { const i = vals.indexOf(IN.touchCfg[k]); IN.setTouch(k, vals[(i + 1) % vals.length]); };
  function act(el) {
    if (!el) return; const d = el.dataset.do, a = el.dataset.act;
    if (a) { remapWait = a; renderPause(); return; }
    if (d === "resume") return IN.pause(false);
    if (d === "controls" || d === "touch" || d === "main") { page = d; sel = 0; }
    else if (d === "full") { if (window.V3FULL) V3FULL(); }
    else if (d === "reset") IN.resetBinds();
    else if (d === "t-size") cyc("size", [.85, 1, 1.2]); else if (d === "t-alpha") cyc("alpha", [.4, .6, .85]);
    else if (d === "t-mode") cyc("mode", ["buttons", "gestures"]); else if (d === "t-left") cyc("left", [0, 1]); else if (d === "t-hap") cyc("haptics", [1, 0]);
    renderPause();
  }
  pz.addEventListener("click", (e) => { const el = e.target.closest(".pzb"); if (!el) return; sel = items().indexOf(el); act(el); });
  IN.pause = function (on) { if (on === IN.paused) return; IN.paused = on; pz.hidden = !on; page = "main"; sel = 0; remapWait = null; clearKeys();
    const g = G(); if (g && g.MUS) g.MUS.duck = on ? .35 : 1; if (on) renderPause(); };
  IN.pauseInput = function (I) {
    if (remapWait) return;
    if (I.pauseP || I.escP) { if (page !== "main") { page = "main"; sel = 0; renderPause(); } else IN.pause(false); return; }
    const n = items().length; if (I.dP || I.rP) { sel = (sel + 1) % n; renderPause(); } if (I.uP || I.lP) { sel = (sel - 1 + n) % n; renderPause(); }
    if (I.okP || (IN.device === "pad" && I.jmpP)) act(items()[sel]);
  };
  addEventListener("visibilitychange", () => { const g = G(); if (document.hidden && g && g.mode === "play" && !IN.paused) IN.pause(true); });

  // ---------------- device-aware control card (first seconds of play, and when the device changes) ----------------
  let cardT = 0, played = 0;
  function cardHTML() { const g = (a) => `<b>${esc(IN.glyph(a))}</b>`;
    if (IN.device === "touch") return IN.touchCfg.mode === "gestures"
      ? `Left thumb: move (push ↑/↓ at forks) · right side: tap strike, swipe cut, hold guard · ${g("jmp")} · ${g("dge")} · hold <b>✋</b> to pray or spare`
      : `Left thumb: move (push ↑/↓ at forks) · <b>Attack</b>: tap strike, swipe cut, hold heavy · <b>Jump</b> · <b>Roll</b> · <b>Guard</b> · hold <b>✋</b> to pray or spare`;
    return `${g("move")} move · ${g("path")} path · ${g("jmp")} jump · ${g("atk")} strike · ${g("hvy")} heavy · ${g("dge")} roll · ${g("blk")} guard · hold ${g("pry")} pray/use/spare · ${g("thr")} holy water · ${g("pulse")} pulse · ${g("pause")} pause & controls`; }
  function showCard(sec) { card.innerHTML = cardHTML(); cardT = performance.now() + sec * 1000; card.style.opacity = 1; }
  setInterval(() => { const g = G(), playing = g && g.mode === "play" && !IN.paused;
    if (playing && !played) { played = 1; showCard(10); }
    if (card.style.opacity === "1" && (performance.now() > cardT || !playing)) card.style.opacity = 0; }, 250);
  addEventListener("inputdevice", () => { titleLine(); if (!pz.hidden) renderPause(); const g = G(); if (played && g && g.mode === "play") showCard(6); });
  addEventListener("inputcfg", () => { if (!pz.hidden) renderPause(); });
  IN.showControls = showCard;

  loadBinds();
  if (document.body) mount(); else addEventListener("DOMContentLoaded", mount);
})();
