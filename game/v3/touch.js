// MERCY — touch controls (phones/tablets). Writes into the same action table as keyboard and gamepad (window.V3TOUCH),
// so every platform drives one input layer. Shown automatically on touch devices, or with ?touch in the URL.
(function () {
  const want = matchMedia("(pointer: coarse)").matches || "ontouchstart" in window || /[?&]touch/.test(location.search);
  if (!want) return;
  const css = `
  #tc{position:fixed;inset:0;pointer-events:none;z-index:5;user-select:none;-webkit-user-select:none;touch-action:none}
  #tc .zone{position:absolute;left:0;bottom:0;width:45%;height:70%;pointer-events:auto;touch-action:none}
  #tc .base{position:absolute;width:132px;height:132px;margin:-66px 0 0 -66px;border-radius:50%;border:2px solid rgba(232,200,140,.35);background:rgba(20,10,8,.25);display:none}
  #tc .knob{position:absolute;width:58px;height:58px;margin:-29px 0 0 -29px;border-radius:50%;background:rgba(232,200,140,.45);border:2px solid rgba(255,230,180,.6)}
  #tc .btn{position:absolute;pointer-events:auto;touch-action:none;border-radius:50%;display:flex;align-items:center;justify-content:center;
    font:600 13px Georgia,serif;color:#f2e6cc;background:rgba(30,16,12,.45);border:2px solid rgba(232,200,140,.45);text-shadow:0 1px 2px #000}
  #tc .btn.on{background:rgba(232,180,90,.55);border-color:#ffe0a0}
  #tc .sm{width:46px;height:46px;font-size:11px}
  #tc .md{width:64px;height:64px}
  #tc .lg{width:86px;height:86px;font-size:15px}
  #tc .hint{position:absolute;left:12px;bottom:8px;font:italic 11px Georgia;color:rgba(232,210,170,.55)}
  #tc.off{display:none}`;
  const st = document.createElement("style"); st.textContent = css; document.head.appendChild(st);
  const tc = document.createElement("div"); tc.id = "tc"; tc.className = "off";
  tc.innerHTML = `<div class="zone"></div><div class="base"><div class="knob"></div></div>
   <div class="hint">stick: move · up/down + Strike = rising / low cuts · run + Strike = thrust</div>`;
  document.body.appendChild(tc);
  const T = () => window.V3TOUCH || {};
  // buttons: [label, action, size class, right px, bottom px]
  const B = [["Strike", "atk", "lg", 104, 34], ["Jump", "jmp", "md", 20, 116], ["Guard", "blk", "md", 200, 22], ["Roll", "dge", "md", 22, 30],
    ["Holy<br>water", "thr", "md", 116, 138], ["Pray", "pry", "sm", 196, 104], ["Pulse", "pulse", "sm", 250, 150], ["Ward", "ward", "sm", 196, 160], ["St<br>Michael", "mic", "sm", 20, 196]];
  const mk = (lab, act, cls, css) => { const b = document.createElement("div"); b.className = "btn " + cls; b.innerHTML = lab; Object.assign(b.style, css); tc.appendChild(b);
    const on = (e) => { e.preventDefault(); T()[act] = 1; b.classList.add("on"); if (navigator.vibrate) navigator.vibrate(8); };
    const off = (e) => { e.preventDefault(); T()[act] = 0; b.classList.remove("on"); };
    b.addEventListener("pointerdown", on); b.addEventListener("pointerup", off); b.addEventListener("pointercancel", off); b.addEventListener("pointerleave", off); return b; };
  for (const [l, a, c, r, bt] of B) mk(l, a, c, { right: r + "px", bottom: bt + "px" });
  mk("Rosary", "menu", "sm", { right: "16px", top: "14px" });
  // floating stick
  const zone = tc.querySelector(".zone"), base = tc.querySelector(".base"), knob = tc.querySelector(".knob");
  let id = null, ox = 0, oy = 0; const R = 56;
  const setDir = (dx, dy) => { const t = T(), m = Math.hypot(dx, dy), dz = 16;
    t.l = t.r = t.u = t.d = 0; if (m < dz) return; const a = Math.atan2(-dy, dx), oct = Math.round(a / (Math.PI / 4));
    // 8 directions; diagonals set both keys (up+forward = diagonal cut)
    const map = { 0: ["r"], 1: ["r", "u"], 2: ["u"], 3: ["l", "u"], 4: ["l"], "-4": ["l"], "-3": ["l", "d"], "-2": ["d"], "-1": ["r", "d"] };
    for (const k of map[oct]) t[k] = 1; };
  zone.addEventListener("pointerdown", (e) => { e.preventDefault(); if (id !== null) return; id = e.pointerId; zone.setPointerCapture(id); ox = e.clientX; oy = e.clientY;
    base.style.display = "block"; base.style.left = ox + "px"; base.style.top = oy + "px"; knob.style.left = "66px"; knob.style.top = "66px"; });
  zone.addEventListener("pointermove", (e) => { if (e.pointerId !== id) return; let dx = e.clientX - ox, dy = e.clientY - oy; const m = Math.hypot(dx, dy); if (m > R) { dx *= R / m; dy *= R / m; }
    knob.style.left = 66 + dx + "px"; knob.style.top = 66 + dy + "px"; setDir(dx, dy); });
  const end = (e) => { if (e.pointerId !== id) return; id = null; base.style.display = "none"; setDir(0, 0); };
  zone.addEventListener("pointerup", end); zone.addEventListener("pointercancel", end);
  // first tap: fullscreen + landscape (best effort), and show the controls once the game is running
  addEventListener("pointerdown", () => { const d = document.documentElement; if (!document.fullscreenElement && d.requestFullscreen) d.requestFullscreen().then(() => screen.orientation && screen.orientation.lock && screen.orientation.lock("landscape").catch(() => {})).catch(() => {}); }, { once: true });
  setInterval(() => { const title = document.getElementById("title"), load = document.getElementById("loading"), ros = document.getElementById("rosary");
    const show = title && title.hidden && load && load.hidden; tc.classList.toggle("off", !show);
    tc.querySelectorAll(".btn,.zone").forEach((el) => { if (!el.textContent.includes("Rosary")) el.style.visibility = ros && !ros.hidden ? "hidden" : "visible"; }); }, 250);
  // portrait warning
  const pw = document.createElement("div"); pw.style.cssText = "position:fixed;inset:0;z-index:9;display:none;align-items:center;justify-content:center;background:#07050b;color:#efe2c4;font:italic 20px Georgia;text-align:center;padding:20px";
  pw.textContent = "Turn your device sideways to play."; document.body.appendChild(pw);
  const chk = () => { pw.style.display = innerHeight > innerWidth * 1.05 ? "flex" : "none"; }; addEventListener("resize", chk); chk();
})();
