// MERCY — touch controls for phones and tablets. Full-screen gestures, nothing covering the game:
//   left side : touch anywhere = invisible floating stick (move; hold down to take the other road);
//               tap or flick up = jump, double-tap = roll
//   right side: tap = strike (combo) · swipe = sword move (sideways = thrust that way, up = rising cut,
//               up-sideways = diagonal cut, down = low cut / plunge in the air) · press and hold = guard (time it to parry)
//               · two-finger tap = holy water
//   top-right : faint icons for pray, pulse, ward, St Michael, rosary
// Everything writes into the shared action table (window.V3TOUCH) that keyboard and gamepad also feed.
(function () {
  const want = matchMedia("(pointer: coarse)").matches || "ontouchstart" in window || /[?&]touch/.test(location.search);
  if (!want) return;
  const css = `
  #tc{position:fixed;inset:0;z-index:5;user-select:none;-webkit-user-select:none;touch-action:none}
  #tc.off{display:none}
  #tc .base{position:absolute;width:110px;height:110px;margin:-55px 0 0 -55px;border-radius:50%;border:1.5px solid rgba(232,200,140,.22);display:none;pointer-events:none}
  #tc .knob{position:absolute;width:44px;height:44px;margin:-22px 0 0 -22px;border-radius:50%;background:rgba(232,200,140,.22)}
  #tc .icons{position:absolute;right:10px;top:8px;display:flex;gap:8px}
  #tc .ic{width:38px;height:38px;border-radius:50%;display:flex;align-items:center;justify-content:center;font:600 9px Georgia,serif;color:rgba(242,230,204,.85);
    background:rgba(20,10,8,.25);border:1px solid rgba(232,200,140,.28);opacity:.55;text-align:center;line-height:1}
  #tc .ic.on{opacity:1;background:rgba(232,180,90,.45)}
  #tc .trail{position:absolute;width:8px;height:8px;margin:-4px 0 0 -4px;border-radius:50%;background:rgba(255,220,160,.5);pointer-events:none;transition:opacity .25s}
  #tc .help{position:absolute;left:50%;bottom:14px;transform:translateX(-50%);font:italic 12px Georgia,serif;color:rgba(240,225,195,.9);
    text-shadow:0 1px 3px #000;text-align:center;line-height:1.5;pointer-events:none;transition:opacity 1s;white-space:nowrap}`;
  const st = document.createElement("style"); st.textContent = css; document.head.appendChild(st);
  const tc = document.createElement("div"); tc.id = "tc"; tc.className = "off";
  tc.innerHTML = `<div class="base"><div class="knob"></div></div><div class="icons"></div>
    <div class="help">Left: drag to move · tap or flick up to jump · double-tap to roll<br>Right: tap to strike or use · swipe to cut or thrust · hold to guard · two fingers: holy water · when asked to pray, hold anywhere</div>`;
  document.body.appendChild(tc);
  const K = () => window.V3TOUCH || {};
  const pulse = (act, ms = 70) => { K()[act] = 1; setTimeout(() => { K()[act] = 0; }, ms); };
  const buzz = (n = 8) => { if (navigator.vibrate) navigator.vibrate(n); };
  const icons = tc.querySelector(".icons");
  { const fb = document.createElement("div"); fb.className = "ic"; fb.innerHTML = "&#x26F6;"; fb.style.fontSize = "18px"; icons.appendChild(fb);
    fb.addEventListener("pointerup", (e) => { e.stopPropagation(); goFull(); }); fb.addEventListener("pointerdown", (e) => { e.preventDefault(); e.stopPropagation(); }); }
  for (const [lab, act] of [["Pray", "pry"], ["Pulse", "pulse"], ["Ward", "ward"], ["St<br>Mich.", "mic"], ["Rosary", "menu"]]) {
    const b = document.createElement("div"); b.className = "ic"; b.innerHTML = lab; icons.appendChild(b);
    const on = (e) => { e.preventDefault(); e.stopPropagation(); K()[act] = 1; b.classList.add("on"); buzz(); };
    const off = (e) => { e.preventDefault(); e.stopPropagation(); K()[act] = 0; b.classList.remove("on"); };
    b.addEventListener("pointerdown", on); b.addEventListener("pointerup", off); b.addEventListener("pointercancel", off); b.addEventListener("pointerleave", off);
  }
  const base = tc.querySelector(".base"), knob = tc.querySelector(".knob"), R = 50;
  const ptr = new Map(); let stickId = null, lastLeftTap = 0;
  const setDir = (dx, dy) => { const t = K(); t.l = t.r = t.u = t.d = 0; if (Math.hypot(dx, dy) < 14) return;
    const oct = Math.round(Math.atan2(-dy, dx) / (Math.PI / 4));
    const map = { 0: ["r"], 1: ["r", "u"], 2: ["u"], 3: ["l", "u"], 4: ["l"], "-4": ["l"], "-3": ["l", "d"], "-2": ["d"], "-1": ["r", "d"] };
    for (const k of map[oct]) t[k] = 1; };
  const trail = (x, y) => { const d = document.createElement("div"); d.className = "trail"; d.style.left = x + "px"; d.style.top = y + "px"; tc.appendChild(d);
    requestAnimationFrame(() => { d.style.opacity = 0; }); setTimeout(() => d.remove(), 300); };
  tc.addEventListener("pointerdown", (e) => {
    if (e.target.closest(".ic")) return;
    e.preventDefault(); try { tc.setPointerCapture(e.pointerId); } catch (_) {}
    const left = e.clientX < innerWidth * .45, now = performance.now();
    const SH = window.STORY;
    if (SH && SH.hold) { ptr.set(e.pointerId, { pray: 1, left: 0 }); K().pry = 1; buzz(10); return; } // hold anywhere to pray
    const p = { x0: e.clientX, y0: e.clientY, x: e.clientX, y: e.clientY, t0: now, left, guard: 0, done: 0 }; ptr.set(e.pointerId, p);
    if (left) { if (stickId === null) { stickId = e.pointerId; base.style.display = "block"; base.style.left = e.clientX + "px"; base.style.top = e.clientY + "px"; knob.style.left = "55px"; knob.style.top = "55px"; } return; }
    const rights = [...ptr.values()].filter((q) => !q.left && !q.done);
    if (rights.length >= 2) { for (const q of rights) { q.done = 1; clearTimeout(q.timer); } K().blk = 0; pulse("thr", 90); buzz(15); return; }
    p.timer = setTimeout(() => { if (!p.done && Math.hypot(p.x - p.x0, p.y - p.y0) < 20) { p.guard = 1; K().blk = 1; buzz(12); } }, 260);
  });
  tc.addEventListener("pointermove", (e) => {
    const p = ptr.get(e.pointerId); if (!p) return; p.x = e.clientX; p.y = e.clientY;
    if (e.pointerId === stickId) { let dx = p.x - p.x0, dy = p.y - p.y0; const m = Math.hypot(dx, dy); if (m > R) { dx *= R / m; dy *= R / m; }
      knob.style.left = 55 + dx + "px"; knob.style.top = 55 + dy + "px"; setDir(dx, dy);
      if (!p.flick && dy < -R * .8 && performance.now() - p.t0 < 200) { p.flick = 1; pulse("jmp"); } return; }
    if (!p.left && !p.done && !p.guard) trail(p.x, p.y);
  });
  const end = (e) => {
    const p = ptr.get(e.pointerId); if (!p) return; ptr.delete(e.pointerId); clearTimeout(p.timer);
    if (p.pray) { if (![...ptr.values()].some((q) => q.pray)) K().pry = 0; return; }
    const dx = p.x - p.x0, dy = p.y - p.y0, d = Math.hypot(dx, dy), dt = performance.now() - p.t0;
    if (e.pointerId === stickId) { stickId = null; base.style.display = "none"; setDir(0, 0);
      if (d < 14 && dt < 220 && !p.flick) { const now = performance.now(); if (now - lastLeftTap < 300) { pulse("dge"); lastLeftTap = 0; } else { pulse("jmp"); lastLeftTap = now; } }
      return; }
    if (p.left) return;
    if (p.guard) { K().blk = 0; return; }
    if (p.done) return;
    if (d < 22 && dt < 300) { const SH = window.STORY, G = window.V3API; // near something you can use (candle, father, relic…): tap = use it
      if (SH && SH.prompt && G && G.E && G.E.br === SH.prompt.br && Math.abs(G.E.s - SH.prompt.s) < SH.prompt.r) { pulse("pry", 120); buzz(10); return; }
      pulse("atk"); buzz(6); return; }
    if (d >= 30 && dt < 450) {
      const a = Math.atan2(-dy, dx) * 180 / Math.PI, side = dx >= 0 ? 1 : -1; let sw;
      if (a > 65 && a < 115) sw = "up";
      else if ((a >= 20 && a <= 65) || (a >= 115 && a <= 160)) sw = "diag";
      else if (a < -40 && a > -140) sw = "down";
      else sw = "thrust";
      K().sw = sw; K().swF = sw === "up" || sw === "down" ? 0 : side; pulse("atk"); buzz(10);
    }
  };
  tc.addEventListener("pointerup", end); tc.addEventListener("pointercancel", end);
  tc.addEventListener("contextmenu", (e) => e.preventDefault());
  function goFull() { const d = document.documentElement, rq = d.requestFullscreen || d.webkitRequestFullscreen; if (document.fullscreenElement || document.webkitFullscreenElement || !rq) return;
    try { const pr = rq.call(d, { navigationUI: "hide" }); if (pr && pr.then) pr.then(() => screen.orientation && screen.orientation.lock && screen.orientation.lock("landscape").catch(() => {})).catch(() => {}); } catch (_) {} }
  window.V3FULL = goFull;
  addEventListener("pointerup", goFull); addEventListener("touchend", goFull, { passive: true });
  let shownAt = 0;
  setInterval(() => { const title = document.getElementById("title"), load = document.getElementById("loading");
    const play = title && title.hidden && load && load.hidden;
    tc.classList.toggle("off", !play);
    if (play && !shownAt) shownAt = performance.now();
    tc.querySelector(".help").style.opacity = play && performance.now() - shownAt < 9000 ? 1 : 0; }, 250);
  const pw = document.createElement("div"); pw.style.cssText = "position:fixed;inset:0;z-index:9;display:none;align-items:center;justify-content:center;background:#07050b;color:#efe2c4;font:italic 20px Georgia;text-align:center;padding:20px";
  pw.textContent = "Turn your device sideways to play."; document.body.appendChild(pw);
  const chk = () => { pw.style.display = innerHeight > innerWidth * 1.05 ? "flex" : "none"; }; addEventListener("resize", chk); chk();
})();
