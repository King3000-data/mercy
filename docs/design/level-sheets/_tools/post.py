# Post-process a raw generation into the deliverable file (JPG q92 <=2048 px for overviews, PNG for objects; map legend in code).
import os
from PIL import Image, ImageDraw, ImageFont
import plan

FONT = r"C:/Windows/Fonts/georgia.ttf"; FONTB = r"C:/Windows/Fonts/georgiab.ttf"

def legend(im, area, variant):
    a = next(x for x in plan.AREAS if x["id"] == area)
    W = im.width
    items = a["legend"]
    cols = 2 if len(items) > 5 else 1
    rows = (len(items) + cols - 1) // cols
    fs = max(18, W // 60)
    f = ImageFont.truetype(FONT, fs); fb = ImageFont.truetype(FONTB, int(fs * 1.25))
    lh = int(fs * 1.5)
    H = int(fs * 2.6) + rows * lh + fs
    out = Image.new("RGB", (W, im.height + H), (34, 28, 24))
    out.paste(im, (0, 0))
    d = ImageDraw.Draw(out)
    y0 = im.height + int(fs * 0.6)
    d.text((fs, y0), f"{a['title']} — masterplan ({'no flames' if variant == 'calm' else 'with flames'})", font=fb, fill=(226, 196, 130))
    y0 += int(fs * 2.0)
    cw = (W - 2 * fs) // cols
    for i, t in enumerate(items):
        c, r = divmod(i, rows)
        x, y = fs + c * cw, y0 + r * lh
        d.ellipse((x, y, x + fs * 1.2, y + fs * 1.2), fill=(228, 210, 170), outline=(90, 60, 30), width=2)
        n = str(i + 1)
        tw = d.textlength(n, font=f)
        d.text((x + fs * 0.6 - tw / 2, y + fs * 0.05), n, font=f, fill=(40, 28, 18))
        d.text((x + fs * 1.6, y), t, font=f, fill=(232, 224, 210))
    return out

def finish(job, raw):
    im = Image.open(raw).convert("RGB")
    dst = os.path.join(plan.ROOT, job["folder"], job["file"])
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    if job["folder"] == "objects":
        s = 2048 / max(im.size)
        if s < 1: im = im.resize((round(im.width * s), round(im.height * s)), Image.Resampling.LANCZOS)
        im.save(dst, "PNG", optimize=True)
        return dst
    if job["kind"] == "map":
        im = legend(im, job["area"], job["variant"])
    s = 2048 / max(im.size)
    if s < 1: im = im.resize((round(im.width * s), round(im.height * s)), Image.Resampling.LANCZOS)
    im.save(dst, "JPEG", quality=92, optimize=True)
    return dst
