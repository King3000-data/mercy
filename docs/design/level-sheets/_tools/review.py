# Review helpers. python review.py sheet [N]  -> grid of up to N unreviewed images (scratch/levelsheets/review.jpg)
#                 python review.py ok id1 id2 ... | python review.py redo "<reason>" id1 ...  (ids may be grid numbers from last sheet)
import os, sys, json
from PIL import Image, ImageDraw, ImageFont
import plan, build_docs
SCR = os.path.expanduser(r"~/AppData/Local/hermes/cache/scratch/levelsheets")
LAST = os.path.join(SCR, "last_sheet.json")

def sheet(n=12, cols=4, w=480):
    st = plan.load_state()
    ids = [j for j in plan.all_jobs() if st.get(j["id"], {}).get("status") == "generated"][:n]
    if not ids: print("nothing to review"); return
    f = ImageFont.truetype(r"C:/Windows/Fonts/arialbd.ttf", 16)
    ims = []
    for j in ids:
        im = Image.open(os.path.join(plan.ROOT, j["folder"], j["file"])).convert("RGB")
        im.thumbnail((w, w)); ims.append(im)
    rows = (len(ims) + cols - 1) // cols
    cell = w + 24
    G = Image.new("RGB", (cols * w, rows * cell), (40, 40, 40)); d = ImageDraw.Draw(G)
    for i, (im, j) in enumerate(zip(ims, ids)):
        x, y = (i % cols) * w, (i // cols) * cell
        G.paste(im, (x, y + 22)); d.text((x + 4, y + 2), f"{i+1}: {j['id']}", font=f, fill=(255, 230, 120))
    import time; out = os.path.join(SCR, f"review_{int(time.time())}.jpg"); G.save(out, quality=88)
    json.dump([j["id"] for j in ids], open(LAST, "w"))
    print(out, len(ids))

def resolve(xs):
    last = json.load(open(LAST)) if os.path.exists(LAST) else []
    return [last[int(x) - 1] if x.isdigit() else x for x in xs]

def mark(status, ids, note=""):
    st = plan.load_state(merge=False)
    rv = plan.load_raw(plan.REVIEW)
    for i in resolve(ids):
        rv[i] = dict(status=status, note=note, src=st.get(i, {}).get("src"))
    tmp = plan.REVIEW + ".tmp"
    json.dump(rv, open(tmp, "w", encoding="utf-8"), indent=1); os.replace(tmp, plan.REVIEW)
    build_docs.build(); print("marked", status, len(ids))

if __name__ == "__main__":
    a = sys.argv[1:]
    if a[0] == "sheet": sheet(int(a[1]) if len(a) > 1 else 12)
    elif a[0] == "ok": mark("ok", a[1:])
    elif a[0] == "okall":
        mark("ok", [str(i + 1) for i in range(len(json.load(open(LAST))))])
    elif a[0] == "redo": mark("redo", a[2:], a[1])
