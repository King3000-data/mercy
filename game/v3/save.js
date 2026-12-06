// MERCY — tiny persistent save (localStorage). Shared by story.js, church.js, bosses.js, game.js.
//   SAVE.get(key, default)  SAVE.set(key, value)  SAVE.flag(name) -> bool  SAVE.setFlag(name)  SAVE.reset()
// Add ?fresh to the URL to ignore and clear the save.
(function () {
  const KEY = "mercy.save.v1";
  let data = {};
  try { if (/[?&]fresh/.test(location.search)) localStorage.removeItem(KEY); data = JSON.parse(localStorage.getItem(KEY) || "{}") || {}; } catch (_) { data = {}; }
  const write = () => { try { localStorage.setItem(KEY, JSON.stringify(data)); } catch (_) {} };
  window.SAVE = {
    get: (k, d) => (k in data ? data[k] : d),
    set: (k, v) => { data[k] = v; write(); },
    flag: (n) => !!(data.flags && data.flags[n]),
    setFlag: (n, v = true) => { (data.flags || (data.flags = {}))[n] = v; write(); },
    reset: () => { data = {}; write(); },
    get data() { return data; },
  };
})();
