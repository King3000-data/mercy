// MERCY — touch controls for phones and tablets  [Agent CONTROLS]
// Layout (landscape; mirrored by "Hands: stick right" in Pause > Touch controls):
//   left half   : floating thumb-stick — appears under the thumb (a faint ring shows where it rests). Push ↑/↓ at a fork to take that road.
//   bottom-right: ATTACK (tap = strike/combo · swipe from it = directional cut: up rising, sideways thrust, down low cut/plunge ·
//                 hold until it glows, release = heavy blow) · JUMP · ROLL (dedicated button: no more double-tap) · GUARD (hold; tap just before a hit = parry)
//   above them  : ✋ context button — shows only when it does something (Pray, Spare, Take, Give water…); HOLD it.
//   small row   : Holy water · Pulse · Ward · St Michael.     top-right: Rosary · ☰ pause · ⛶ full screen
//   The empty right side still works as gestures (tap strike, swipe cut, hold guard, two fingers holy water); the "Gestures" style hides
//   Attack/Guard and uses only those. During a prayer, holding anywhere prays. Dialogue: tap anywhere to continue.
// Buttons fade when unused, any button the hero walks behind turns nearly transparent, safe areas respected, haptics optional.
// Everything writes into INPUT.touch (window.V3TOUCH), the same action table keyboard and gamepad feed.
(function () {
  "use strict";
  const IN = window.INPUT;
  const want = IN ? IN.touchCapable : (matchMedia("(pointer: coarse)").matches || "ontouchstart" in window || /[?&]touch/.test(location.search));
  if (!want) return;
  const css = `
  #tc{position:fixed;inset:0;z-index:5;user-select:none;-webkit-user-select:none;touch-action:none;-webkit-touch-callout:none;--s:1;--a:.6}
  #tc.off{display:none}
  #tc .base{position:absolute;width:calc(124px*var(--s));height:calc(124px*var(--s));transform:translate(-50%,-50%);border-radius:50%;border:2px solid rgba(232,200,140,.45);
    background:radial-gradient(rgba(20,10,8,.3),rgba(20,10,8,.06));pointer-events:none;opacity:calc(var(--a)*.7);transition:opacity .3s}
  #tc .base.on{opacity:1}
  #tc .knob{position:absolute;left:50%;top:50%;width:calc(52px*var(--s));height:calc(52px*var(--s));margin:calc(-26px*var(--s)) 0 0 calc(-26px*var(--s));border-radius:50%;
    background:rgba(232,200,140,.45);border:1px solid rgba(255,230,180,.6)}
  #tc .base .ar{position:absolute;left:50%;transform:translateX(-50%);font:calc(11px*var(--s)) Georgia;color:rgba(255,230,180,.75)} #tc .base .ar.u{top:3px} #tc .base .ar.d{bottom:3px}
  #tc .bt{position:absolute;border-radius:50%;display:flex;align-items:center;justify-content:center;flex-direction:column;font:600 calc(12px*var(--s)) Georgia,serif;
    color:#f6ead0;background:rgba(24,12,10,.42);border:2px solid rgba(232,200,140,.55);opacity:var(--a);transition:opacity .35s;text-shadow:0 1px 2px #000;line-height:1.05;text-align:center}
  #tc .bt i{font-style:normal;font-size:1.7em;line-height:1;display:block}
  #tc .bt.on{opacity:1;background:rgba(232,180,90,.5)}
  #tc .bt.charged{box-shadow:0 0 18px 4px rgba(255,200,100,.85);border-color:#ffd890}
  #tc.idle .bt:not(.on):not(.b-pry){opacity:calc(var(--a)*.55)} #tc .bt.behind:not(.on){opacity:.12}
  #tc .bt.hide{display:none}
  #tc .cl{position:absolute;right:max(14px,env(safe-area-inset-right));bottom:max(12px,env(safe-area-inset-bottom));width:calc(300px*var(--s));height:calc(250px*var(--s));pointer-events:none}
  #tc .cl .bt{pointer-events:auto}
  #tc.lefty .cl{right:auto;left:max(14px,env(safe-area-inset-left));transform:scaleX(-1)} #tc.lefty .cl .bt>*{transform:scaleX(-1)}
  #tc .b-atk{width:calc(92px*var(--s));height:calc(92px*var(--s));right:calc(84px*var(--s));bottom:calc(6px*var(--s))}
  #tc .b-jmp{width:calc(76px*var(--s));height:calc(76px*var(--s));right:0;bottom:calc(72px*var(--s))}
  #tc .b-dge{width:calc(64px*var(--s));height:calc(64px*var(--s));right:calc(4px*var(--s));bottom:0}
  #tc .b-blk{width:calc(66px*var(--s));height:calc(66px*var(--s));right:calc(188px*var(--s));bottom:calc(8px*var(--s))}
  #tc .b-pry{width:calc(74px*var(--s));height:calc(74px*var(--s));right:calc(94px*var(--s));bottom:calc(112px*var(--s));border-color:#ffd890;background:rgba(120,80,20,.55);opacity:1;
    animation:tcglow 1.4s ease-in-out infinite} #tc .b-pry .lb{font-size:calc(11px*var(--s))}
  @keyframes tcglow{50%{box-shadow:0 0 16px 3px rgba(255,210,120,.65)}}
  #tc .sm{width:calc(46px*var(--s));height:calc(46px*var(--s));font-size:calc(9.5px*var(--s))}
  #tc .b-thr{right:calc(198px*var(--s));bottom:calc(92px*var(--s))} #tc .b-pulse{right:calc(182px*var(--s));bottom:calc(148px*var(--s))}
  #tc .b-ward{right:calc(26px*var(--s));bottom:calc(160px*var(--s))} #tc .b-mic{right:calc(10px*var(--s));bottom:calc(214px*var(--s))}
  #tc .top{position:absolute;right:max(10px,env(safe-area-inset-right));top:max(8px,env(safe-area-inset-top));display:flex;gap:10px}
  #tc .top .bt{position:relative;width:calc(44px*var(--s));height:calc(44px*var(--s));font-size:calc(10px*var(--s))}
  #tc .trail{position:absolute;width:8px;height:8px;margin:-4px 0 0 -4px;border-radius:50%;background:rgba(255,220,160,.5);pointer-events:none;transition:opacity .25s}
  #tc.ges .b-atk,#tc.ges .b-blk{display:none}
  #tc.dlg .cl .bt,#tc.hold .cl .bt{opacity:.2}`;
  const st = document.createElement("style"); st.textContent = css; document.head.appendChild(st);
  const tc = document.createElement("div"); tc.id = "tc"; tc.className = "off";
  tc.innerHTML = `<div class="base"><span class="ar u">▲</span><span class="ar d">▼</span><div class="knob"></div></div>
    <div class="cl">
      <div class="bt b-atk" data-a="atk"><i>⚔</i><span>Attack</span></div><div class="bt b-jmp" data-a="jmp"><i>⤒</i><span>Jump</span></div><div class="bt b-dge" data-a="dge"><i>↻</i><span>Roll</span></div>
      <div class="bt b-blk" data-a="blk"><i>⛨</i><span>Guard</span></div><div class="bt b-pry hide" data-a="pry"><i>✋</i><span class="lb">Pray</span></div>
      <div class="bt sm b-thr" data-a="thr"><span>Holy<br>water</span></div><div class="bt sm b-pulse" data-a="pulse"><span>Pulse</span></div><div class="bt sm b-ward" data-a="ward"><span>Ward</span></div><div class="bt sm b-mic" data-a="mic"><span>St<br>Michael</span></div>
    </div>
    <div class="top"><div class="bt b-menu" data-a="menu"><span>Rosary</span></div><div class="bt b-pause" data-a="pause"><i>☰</i></div><div class="bt b-full" data-f="1"><i>⛶</i></div></div>`;
  document.body.appendChild(tc);
  const K = () => window.V3TOUCH || (IN && IN.touch) || {};
  const pulse = (act, ms = 80) => { K()[act] = 1; setTimeout(() => { K()[act] = 0; }, ms); };
  const buzz = (n = 8) => { if ((!IN || IN.touchCfg.haptics) && navigator.vibrate) navigator.vibrate(n); };
  const base = tc.querySelector(".base"), knob = tc.querySelector(".knob"), pryB = tc.querySelector(".b-pry"), pryL = pryB.querySelector(".lb");
  const BTN = [...tc.querySelectorAll(".bt")];
  let lastUse = performance.now();
  const cfg = () => (IN ? IN.touchCfg : { size: 1, alpha: .6, mode: "buttons", left: 0, haptics: 1 });
  function applyCfg() { const c = cfg(), sz = c.size * Math.max(.8, Math.min(1.35, Math.min(innerWidth, innerHeight) / 400)); // tablets: same layout, scaled up
    tc.style.setProperty("--s", sz.toFixed(3)); tc.style.setProperty("--a", c.alpha); tc.classList.toggle("ges", c.mode === "gestures"); tc.classList.toggle("lefty", !!c.left); restStick(); }
  addEventListener("inputcfg", applyCfg); addEventListener("resize", applyCfg);

  // ---------------- stick ----------------
  let R = 52; const ptr = new Map(); let stickId = null;
  const stickSide = (x) => cfg().left ? x > innerWidth * .55 : x < innerWidth * .45;
  function restStick() { if (stickId !== null) return; const s = parseFloat(tc.style.getPropertyValue("--s")) || 1; R = 52 * s;
    base.style.left = (cfg().left ? innerWidth - 110 * s : 110 * s) + "px"; base.style.top = innerHeight - 100 * s + "px"; knob.style.transform = ""; base.classList.remove("on"); }
  const setDir = (dx, dy) => { const t = K(); t.l = t.r = t.u = t.d = 0; if (Math.hypot(dx, dy) < R * .28) return;
    const a = Math.atan2(-dy, dx) * 180 / Math.PI; // overlapping sectors: walking while pushing up/down still counts as up/down, so path choice is easy
    if (a > 20 && a < 160) t.u = 1; if (a < -20 && a > -160) t.d = 1; if (Math.abs(a) < 70) t.r = 1; if (Math.abs(a) > 110) t.l = 1; };

  // ---------------- buttons ----------------
  const HEAVY_MS = 380, TAPS = { dge: 1, jmp: 1, thr: 1, menu: 1, pause: 1, pulse: 1, ward: 1, mic: 1 };
  const dialogOpen = () => { const g = window.V3API; return !!(g && g.dlg); };
  for (const b of BTN) {
    b.addEventListener("pointerdown", (e) => { e.preventDefault(); e.stopPropagation(); try { b.setPointerCapture(e.pointerId); } catch (_) {}
      lastUse = performance.now(); if (b.dataset.f) return; const a = b.dataset.a; b.classList.add("on"); buzz(a === "atk" ? 6 : 10);
      const p = { btn: b, a, x0: e.clientX, y0: e.clientY, x: e.clientX, y: e.clientY, t0: performance.now() }; ptr.set(e.pointerId, p);
      if (dialogOpen() && a !== "pause" && a !== "menu" && !(window.STORY && STORY.hold)) { pulse("ok", 90); p.done = 1; return; }
      if (a === "atk") { p.timer = setTimeout(() => { if (Math.hypot(p.x - p.x0, p.y - p.y0) < 24) { p.charged = 1; b.classList.add("charged"); buzz(14); } }, HEAVY_MS); return; } // decided on release
      if (TAPS[a]) { pulse(a, 90); return; }
      K()[a] = 1; });
    b.addEventListener("pointermove", (e) => { const p = ptr.get(e.pointerId); if (p) { p.x = e.clientX; p.y = e.clientY; } });
    const off = (e) => { e.preventDefault(); e.stopPropagation(); const p = ptr.get(e.pointerId); ptr.delete(e.pointerId); b.classList.remove("on", "charged");
      if (b.dataset.f) { if (window.V3FULL) V3FULL(); return; } if (!p || p.done) return; clearTimeout(p.timer); const a = p.a;
      if (a === "atk") { const dx = p.x - p.x0, dy = p.y - p.y0, d = Math.hypot(dx, dy); // screen direction = world direction
        if (d >= 34) swipe(dx, dy); else if (p.charged) pulse("hvy", 90); else pulse("atk", 80); return; }
      if (!TAPS[a]) K()[a] = 0; };
    b.addEventListener("pointerup", off); b.addEventListener("pointercancel", off);
  }
  function swipe(dx, dy) { const a = Math.atan2(-dy, dx) * 180 / Math.PI, side = dx >= 0 ? 1 : -1; let sw;
    if (a > 65 && a < 115) sw = "up"; else if ((a >= 20 && a <= 65) || (a >= 115 && a <= 160)) sw = "diag"; else if (a < -40 && a > -140) sw = "down"; else sw = "thrust";
    const t = K(); t.sw = sw; t.swF = sw === "up" || sw === "down" ? 0 : side; pulse("atk", 80); buzz(10); }

  // ---------------- free area: stick (left) and gestures (right) ----------------
  const trail = (x, y) => { const d = document.createElement("div"); d.className = "trail"; d.style.left = x + "px"; d.style.top = y + "px"; tc.appendChild(d);
    requestAnimationFrame(() => { d.style.opacity = 0; }); setTimeout(() => d.remove(), 300); };
  tc.addEventListener("pointerdown", (e) => {
    if (e.target.closest(".bt")) return;
    e.preventDefault(); try { tc.setPointerCapture(e.pointerId); } catch (_) {} lastUse = performance.now();
    const SH = window.STORY, now = performance.now();
    if (SH && SH.hold) { ptr.set(e.pointerId, { pray: 1 }); K().pry = 1; buzz(10); return; } // hold anywhere to pray
    if (dialogOpen()) { ptr.set(e.pointerId, { done: 1 }); pulse("ok", 90); return; } // tap anywhere to continue
    const left = stickSide(e.clientX);
    const p = { x0: e.clientX, y0: e.clientY, x: e.clientX, y: e.clientY, t0: now, left, guard: 0, done: 0 }; ptr.set(e.pointerId, p);
    if (left) { if (stickId === null) { stickId = e.pointerId; base.style.left = e.clientX + "px"; base.style.top = e.clientY + "px"; base.classList.add("on"); knob.style.transform = ""; } return; }
    const rights = [...ptr.values()].filter((q) => q.x0 !== undefined && !q.left && !q.done && !q.btn);
    if (rights.length >= 2) { for (const q of rights) { q.done = 1; clearTimeout(q.timer); } K().blk = 0; pulse("thr", 90); buzz(15); return; }
    p.timer = setTimeout(() => { if (!p.done && Math.hypot(p.x - p.x0, p.y - p.y0) < 20) { p.guard = 1; K().blk = 1; buzz(12); } }, 260);
  });
  tc.addEventListener("pointermove", (e) => {
    const p = ptr.get(e.pointerId); if (!p || p.btn) return; p.x = e.clientX; p.y = e.clientY;
    if (e.pointerId === stickId) { let dx = p.x - p.x0, dy = p.y - p.y0; const m = Math.hypot(dx, dy);
      if (m > R * 1.6) { const k = (m - R * 1.6) / m; p.x0 += dx * k; p.y0 += dy * k; base.style.left = p.x0 + "px"; base.style.top = p.y0 + "px"; dx = p.x - p.x0; dy = p.y - p.y0; } // the stick follows a drifting thumb
      const mm = Math.hypot(dx, dy), cx = mm > R ? dx * R / mm : dx, cy = mm > R ? dy * R / mm : dy;
      knob.style.transform = `translate(${cx}px,${cy}px)`; setDir(dx, dy); return; }
    if (!p.left && !p.done && !p.guard && p.x0 !== undefined) trail(p.x, p.y);
  });
  const end = (e) => {
    const p = ptr.get(e.pointerId); if (!p || p.btn) return; ptr.delete(e.pointerId); clearTimeout(p.timer);
    if (p.pray) { if (![...ptr.values()].some((q) => q.pray)) K().pry = 0; return; }
    if (e.pointerId === stickId) { stickId = null; setDir(0, 0); restStick(); return; } // no tap actions on the stick: Jump/Roll are buttons (fixes accidental double-tap rolls)
    if (p.left || p.done) return;
    if (p.guard) { K().blk = 0; return; }
    const dx = p.x - p.x0, dy = p.y - p.y0, d = Math.hypot(dx, dy), dt = performance.now() - p.t0;
    if (d < 22 && dt < 300) { pulse("atk"); buzz(6); return; }
    if (d >= 30 && dt < 450) swipe(dx, dy);
  };
  tc.addEventListener("pointerup", end); tc.addEventListener("pointercancel", end);
  tc.addEventListener("contextmenu", (e) => e.preventDefault());

  // ---------------- full screen / orientation ----------------
  function goFull() { const d = document.documentElement, rq = d.requestFullscreen || d.webkitRequestFullscreen; if (document.fullscreenElement || document.webkitFullscreenElement || !rq) return;
    try { const pr = rq.call(d, { navigationUI: "hide" }); if (pr && pr.then) pr.then(() => screen.orientation && screen.orientation.lock && screen.orientation.lock("landscape").catch(() => {})).catch(() => {}); } catch (_) {} }
  window.V3FULL = goFull;
  addEventListener("pointerup", (e) => { if (e.pointerType === "touch") goFull(); }); addEventListener("touchend", goFull, { passive: true });
  const pw = document.createElement("div"); pw.style.cssText = "position:fixed;inset:0;z-index:30;display:none;align-items:center;justify-content:center;background:#07050b;color:#efe2c4;font:italic 20px Georgia;text-align:center;padding:20px";
  pw.textContent = "Turn your device sideways to play."; document.body.appendChild(pw);
  const chk = () => { pw.style.display = (!IN || IN.device === "touch") && innerHeight > innerWidth * 1.05 ? "flex" : "none"; }; addEventListener("resize", chk); addEventListener("inputdevice", chk);

  // ---------------- state, context button, fading, never covering the hero (4×/s; nothing per frame) ----------------
  let V = null, lastCtx = null;
  setInterval(() => {
    const title = document.getElementById("title"), load = document.getElementById("loading"), ros = document.getElementById("rosary"), g = window.V3API;
    const play = title && title.hidden && load && load.hidden && (!ros || ros.hidden) && !(IN && IN.paused) && (!IN || IN.device === "touch");
    tc.classList.toggle("off", !play);
    if (!play) { if (stickId !== null) { ptr.delete(stickId); stickId = null; setDir(0, 0); restStick(); } return; }
    const SH = window.STORY; tc.classList.toggle("dlg", dialogOpen()); tc.classList.toggle("hold", !!(SH && SH.hold));
    tc.classList.toggle("idle", performance.now() - lastUse > 4000);
    let ctx = IN && IN.context ? IN.context() : null; if (ctx) ctx = ctx.split(" · ")[0].replace(/^Hold: /, "");
    if (ctx !== lastCtx) { if (ctx && !lastCtx) buzz(5); lastCtx = ctx; pryB.classList.toggle("hide", !ctx); if (ctx) pryL.textContent = ctx; }
    if (g && g.E && g.cam && g.wpos && g.T) { if (!V) V = new g.T.Vector3(); const E = g.E, w = g.wpos({ br: E.br, s: E.s, lat: E.lat || 0, y: (E.y || 0) + 1 }); V.set(w.x, w.y, w.z).project(g.cam);
      const x = (V.x * .5 + .5) * innerWidth, y = (-V.y * .5 + .5) * innerHeight;
      for (const b of BTN) { const r = b.getBoundingClientRect(); b.classList.toggle("behind", x > r.left - 30 && x < r.right + 30 && y > r.top - 70 && y < r.bottom + 40); } }
  }, 250);
  applyCfg(); chk();
})();
