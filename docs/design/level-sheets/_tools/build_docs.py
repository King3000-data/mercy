# Rebuild MANIFEST.md and index.html (contact sheet) from plan.py + state.json.
import os, html, datetime
from collections import OrderedDict
import plan

BOX = {"ok": "[x]", "generated": "[x]"}

def build():
    st = plan.load_state()
    jobs = plan.all_jobs()
    byarea = OrderedDict()
    for a in plan.AREAS: byarea[a["id"]] = []
    byarea["objects"] = []
    for j in jobs: byarea[j["area"]].append(j)
    tot = len(jobs); ndone = sum(1 for j in jobs if st.get(j["id"], {}).get("status") in ("ok", "generated"))
    L = ["# MERCY level design sheets: MANIFEST", "", "> **SUPERSEDED (2026-12-12).** Jared rejected these sheets: each image invented its own church and town (\"zero consistency\"). They are kept only as an archive. The ONE canon is `docs/design/canon/` (CANON.md, canon_town_1295.json, Blender blockout, index.html). Do not resume `runner.py` and do not use these images as references for layout.", "",
         "Every planned image, written before generation so work can resume. Source of truth: `_tools/plan.py`; "
         "status lives in `_tools/state.json`; this file and `index.html` are rebuilt by `_tools/build_docs.py` after every image.", "",
         "- Resume: `cd docs/design/level-sheets/_tools && python runner.py` (one Codex generation at a time; skips finished images; create `_tools/STOP` to halt).",
         "- Status: `planned` = not yet made; `generated` = made, not yet reviewed; `ok` = reviewed (no people/creatures, period, no gibberish, nothing cropped); `redo` = rejected, will regenerate; `failed` = two attempts gave no image.",
         "- Rules: no people, animals or monsters; every overview in a NO FLAMES (`_calm`) and WITH FLAMES (`_fire`) version, the fire one made from the calm one as reference. 1300 areas: calm = intact before the raid. Objects: plain light-grey background, front + 3/4 (+ `_fire` for things that burn).",
         "- Sacred images (painted cross, altar cross corpus, Madonna panel) are depicted art, not figures, and follow docs/church-accuracy.md.",
         "- Map labels are drawn in code from the legend below (the generator only places digits).", "",
         f"**Progress: {ndone} / {tot} images** (updated {datetime.datetime.now():%Y-%m-%d %H:%M}).", ""]
    q = st.get("_quota")
    if q:
        import re
        m = re.search(r"resets_at[^0-9]*(\d{10})", q["msg"])
        when = datetime.datetime.fromtimestamp(int(m.group(1))).strftime("%a %d %b %Y %H:%M (local time)") if m else "see run log"
        L += [f"**Stopped on the ChatGPT image-generation usage limit (HTTP 429) at {q['time']}; resets {when}.** Resume with the runner command above after that.", ""]
    for aid, js in byarea.items():
        a = next((x for x in plan.AREAS if x["id"] == aid), None)
        d = sum(1 for j in js if st.get(j["id"], {}).get("status") in ("ok", "generated"))
        L.append(f"## {aid} — {a['title'] if a else 'Meshy-ready isolated objects'} ({d}/{len(js)})")
        if a:
            L.append("")
            L.append("Legend: " + "; ".join(f"{i+1} {t}" for i, t in enumerate(a["legend"])) + ".")
            if a.get("fire_note"): L.append(f"Fire note: {a['fire_note']}")
        L.append("")
        for j in js:
            s = st.get(j["id"], {}); status = s.get("status", "planned")
            note = (" — " + s["note"]) if s.get("note") else ""
            desc = j["desc"] if aid != "objects" else f"{j['kind'][4:]} view: {j['desc'][:90]}"
            L.append(f"- {BOX.get(status, '[ ]')} `{j['folder']}/{j['file']}` — {desc[:160]} — **{status}**{note}")
        L.append("")
    with open(os.path.join(plan.ROOT, "MANIFEST.md"), "w", encoding="utf-8") as f:
        f.write("\n".join(L))
    # ---- contact sheet ----
    def img(j):
        if j is None: return "<td></td>"
        s = st.get(j["id"], {}).get("status", "planned")
        p = f"{j['folder']}/{j['file']}"
        if s in ("ok", "generated", "redo") and os.path.exists(os.path.join(plan.ROOT, p)):
            return f'<td><a href="{p}"><img loading="lazy" src="{p}"></a><div class="c">{html.escape(j["file"])} · {s}</div></td>'
        return f'<td class="ph"><div>{html.escape(j["file"])}<br>{s}</div></td>'
    H = ["<!doctype html><meta charset='utf-8'><title>MERCY level sheets</title><style>",
         "body{background:#1b1714;color:#e8dcc4;font-family:Georgia,serif;margin:20px}h1{color:#e2c482}h2{color:#e2c482;border-bottom:1px solid #4a3d30;margin-top:40px}",
         "table{border-collapse:collapse}td{padding:6px;vertical-align:top;width:440px}img{width:430px;display:block;border:1px solid #4a3d30;background:#c8c8c8}",
         ".obj td{width:260px}.obj img{width:250px}.c{font-size:12px;color:#b8a888}.ph div{width:430px;height:120px;border:1px dashed #5a4a3a;color:#7a6a5a;display:flex;align-items:center;justify-content:center;text-align:center;font-size:12px}",
         ".obj .ph div{width:250px}th{color:#b8a888;text-align:left;font-weight:normal}p.n{color:#b8a888}</style>",
         "<div style='background:#7a2a20;color:#fff;padding:14px 18px;font-size:18px;border:2px solid #e2c482'><b>SUPERSEDED (2026-12-12)</b>: Jared rejected these sheets as inconsistent (each image invented its own church and town). Archive only. The canon is <a style='color:#ffe0a0' href='../canon/index.html'>docs/design/canon/index.html</a> (CANON.md + one Blender model).</div>",
         f"<h1>MERCY — level design sheets</h1><p class='n'>{ndone} / {tot} images. Left: NO FLAMES (calm). Right: WITH FLAMES. See MANIFEST.md.</p>"]
    for aid, js in byarea.items():
        a = next((x for x in plan.AREAS if x["id"] == aid), None)
        if a:
            H.append(f"<h2>{aid} — {html.escape(a['title'])}</h2>")
            if a.get("fire_note"): H.append(f"<p class='n'>Fire note: {html.escape(a['fire_note'])}</p>")
            H.append("<table><tr><th>No flames</th><th>With flames</th></tr>")
            names = OrderedDict()
            for j in js: names.setdefault(j["file"].rsplit("_", 1)[0], {})[j["variant"]] = j
            for nm, v in names.items():
                H.append("<tr>" + img(v.get("calm")) + img(v.get("fire")) + "</tr>")
            H.append("</table>")
        else:
            H.append("<h2>objects — Meshy-ready isolated objects</h2><table class='obj'><tr><th>Front</th><th>3/4</th><th>Burning</th></tr>")
            objs = OrderedDict()
            for j in js: objs.setdefault(j["obj"], {})[j["kind"]] = j
            for nm, v in objs.items():
                H.append("<tr>" + img(v.get("obj_front")) + img(v.get("obj_34")) + img(v.get("obj_fire")) + "</tr>")
            H.append("</table>")
    with open(os.path.join(plan.ROOT, "index.html"), "w", encoding="utf-8") as f:
        f.write("\n".join(H))

if __name__ == "__main__":
    build(); print("built")
