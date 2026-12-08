"""MERCY portrait finishing pass (DRAW, round 3 method change).

The figure comes from a posed 3-D render (portrait_studio.tscn), so anatomy is the model's. This pass only does
things that cannot distort anatomy:
  * key out the chroma-green studio background (+ green despill on the antialiased edge)
  * thicken the outer silhouette ink a little and vary its weight (heavier on the shadow/bottom side)
  * paper grain over the figure, a painted background wash behind it (dialogue panel) or transparent (HUD)
  * blink frames: lids painted over the eye points the studio exported (x.json), in the face's own skin colour
  * HUD crop: head + shoulders centred, from the same render

usage: py -3.12 finish.py <render.png> <out.png> [--bg wash|none] [--size 400x500] [--blink 0|1|2] [--hud out_hud.png]
"""
import json, sys, argparse
import numpy as np
from PIL import Image, ImageFilter

INK = np.array([22, 16, 22], np.float32)


def key_green(rgb):
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    # how much greener than the other channels: 1 on the backdrop, 0 on the figure
    spill = g - np.maximum(r, b)
    a = 1.0 - np.clip((spill - 40.0) / 120.0, 0.0, 1.0)
    # despill: clamp green to max(r, b) where it leaks
    g2 = np.where(spill > 0, np.maximum(r, b) + np.clip(spill, 0, 12) * 0.0, g)
    out = rgb.copy()
    out[..., 1] = g2
    return out, a


def silhouette_ink(rgb, a, px):
    # dilate alpha -> a ring outside the figure, darker and wider toward bottom-right (shadow side)
    al = Image.fromarray((a * 255).astype(np.uint8))
    big = np.asarray(al.filter(ImageFilter.MaxFilter(2 * px + 1)), np.float32) / 255.0
    small = np.asarray(al.filter(ImageFilter.MaxFilter(2 * max(px // 2, 1) + 1)), np.float32) / 255.0
    h, w = a.shape
    yy, xx = np.mgrid[0:h, 0:w]
    side = np.clip((xx / w - 0.35) * 1.6 + (yy / h - 0.3) * 0.6, 0.0, 1.0)   # weight toward right / lower
    ring = np.clip(small + (big - small) * side, 0, 1)
    ring = np.maximum(ring, a)
    ink_only = np.clip(ring - a, 0, 1)
    rgb = rgb * a[..., None] + INK * ink_only[..., None]
    return rgb, ring


def grain(shape, seed=7, scale=0.06):
    rng = np.random.default_rng(seed)
    n = rng.normal(0, 1, shape[:2]).astype(np.float32)
    im = Image.fromarray(((n * 0.25 + 0.5).clip(0, 1) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.8))
    return (np.asarray(im, np.float32) / 255.0 - 0.5) * 2 * scale


def wash(h, w, seed=3):
    # warm-dark painterly wash: vignette + low-frequency mottling, BC dialogue-panel feel
    rng = np.random.default_rng(seed)
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    cx, cy = w * 0.42, h * 0.38
    d = np.sqrt(((xx - cx) / w) ** 2 + ((yy - cy) / h) ** 2)
    base = np.array([58, 44, 46], np.float32) * (1.0 - d[..., None] * 0.9) + np.array([14, 10, 14], np.float32) * d[..., None]
    low = rng.normal(0, 1, (h // 40 + 2, w // 40 + 2)).astype(np.float32)
    low = np.asarray(Image.fromarray(((low * 0.2 + 0.5).clip(0, 1) * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC), np.float32) / 255.0
    return np.clip(base * (0.85 + 0.3 * low[..., None]), 0, 255)


def dusk(h, w, seed=7):
    # key-art backdrop: a dusk sky wash (ember band low on the horizon into bruise-violet), a low hill line and a
    # distant tower silhouette on the ridge, all as soft flat washes (no detail competes with the figure)
    rng = np.random.default_rng(seed)
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    t = yy / h
    top, mid, low = np.array([34, 26, 48], np.float32), np.array([92, 52, 70], np.float32), np.array([214, 112, 60], np.float32)
    sky = np.where(t[..., None] < 0.55, top + (mid - top) * (t[..., None] / 0.55),
                   mid + (low - mid) * np.clip((t[..., None] - 0.55) / 0.2, 0, 1))
    lowf = rng.normal(0, 1, (h // 60 + 2, w // 60 + 2)).astype(np.float32)
    lowf = np.asarray(Image.fromarray(((lowf * 0.2 + 0.5).clip(0, 1) * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC), np.float32) / 255.0
    sky = sky * (0.9 + 0.2 * lowf[..., None])
    ridge = h * (0.74 + 0.03 * np.sin(xx / w * 5.0 + 1.0) + 0.015 * np.sin(xx / w * 13.0))
    tower = (np.abs(xx - w * 0.80) < w * 0.022) & (yy > h * 0.60)
    tower |= (np.abs(xx - w * 0.80) < w * 0.032) & (yy > h * 0.60) & (yy < h * 0.625)
    land = (yy > ridge) | tower
    sky[land] = np.array([30, 20, 30], np.float32) + (sky[land] - 30) * 0.12
    d = np.sqrt(((xx - w * 0.5) / w) ** 2 + ((yy - h * 0.45) / h) ** 2)
    return np.clip(sky * (1.0 - d[..., None] * 0.55), 0, 255)


def blink(rgb, a, pts, amount, scale):
    if "eye_l" not in pts or amount <= 0:
        return rgb
    h, w = a.shape
    r = pts["eye_rad"] * scale * 1.5
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    for k in ("eye_l", "eye_r"):
        ex, ey = pts[k][0] * scale, pts[k][1] * scale
        # skin sample from just under the eye (cheek)
        sy, sx = int(min(h - 1, ey + r * 1.6)), int(min(w - 1, max(0, ex)))
        skin = rgb[sy - 2:sy + 3, sx - 2:sx + 3].reshape(-1, 3).mean(0)
        lid_y = ey - r * 0.9 + (r * 1.7) * (0.55 if amount == 1 else 1.0)
        m = (((xx - ex) / (r * 1.25)) ** 2 + ((yy - ey) / r) ** 2 <= 1.0) & (yy <= lid_y)
        rgb[m] = skin * 0.92
        # lash line along the lid edge
        edge = m & (yy > lid_y - max(1.5, r * 0.14))
        rgb[edge] = INK
    return rgb


def render_lines(base, a, strength=1.0):
    """Ink lines extracted from the studio's own aux renders (base_n.png normals, base_d.png depth+part id):
    depth breaks (jaw over neck, nose over cheek, sleeve over torso) and part boundaries get a full line, sharp
    normal creases (nose side, lid fold, cloth folds) a thinner one. No shapes are drawn by hand."""
    import cv2
    try:
        nrm = np.asarray(Image.open(base + "_n.png").convert("RGB"), np.float32) / 127.5 - 1.0
        dd = np.asarray(Image.open(base + "_d.png").convert("RGB"), np.float32) / 255.0
    except OSError:
        return None
    ids = {}
    try:
        ids = json.load(open(base + "_ids.json"))
    except OSError:
        pass
    cov = dd[..., 2] > 0.5
    dep = dd[..., 0] * 1.8          # metres across the +-0.9 m window
    pid = np.round(dd[..., 1] * 100).astype(np.int32)
    h, w = cov.shape
    k = max(1, int(round(w / 900)))
    nl = nrm / (np.linalg.norm(nrm, axis=2, keepdims=True) + 1e-6)
    crease = np.zeros((h, w), np.float32)
    depth_e = np.zeros((h, w), np.float32)
    id_e = np.zeros((h, w), np.float32)
    for dy, dx in ((0, k), (k, 0), (k, k), (k, -k)):
        n2 = np.roll(nl, (dy, dx), (0, 1))
        c2 = np.roll(cov, (dy, dx), (0, 1))
        both = cov & c2
        crease = np.maximum(crease, (1 - (nl * n2).sum(2)) * both)
        depth_e = np.maximum(depth_e, np.abs(dep - np.roll(dep, (dy, dx), (0, 1))) * both)
        id_e = np.maximum(id_e, ((pid != np.roll(pid, (dy, dx), (0, 1))) & both).astype(np.float32))
    noisy = np.zeros((h, w), bool)
    for key in ("hair", "lash"):
        if key in ids:
            noisy |= pid == int(round(ids[key] * 100))
    crease_l = np.clip((crease - 0.22) / 0.2, 0, 1) * (~noisy)
    depth_l = np.clip((depth_e - 0.010) / 0.02, 0, 1)
    # hair over skin / brows over skin: keep the hair-mass contour but not every card edge inside it
    id_l = id_e
    if "eye" in ids:   # eyeballs: their rim against the lids would fill small eyes with ink (key art scale)
        eye = cv2.dilate((pid == int(round(ids["eye"] * 100))).astype(np.uint8), np.ones((3 * k, 3 * k), np.uint8)) > 0
        id_l = id_l * (~eye)
        depth_l = depth_l * (~eye)
        crease_l = crease_l * (~eye)
    heavy = np.maximum(depth_l, id_l)
    heavy = cv2.dilate(heavy, np.ones((2, 2), np.uint8))
    lines = np.maximum(heavy, crease_l * 0.85)
    # drop specks: components smaller than ~a few line-lengths are texture noise, not drawing
    m8 = (lines > 0.35).astype(np.uint8)
    nlab, lab, stats, _ = cv2.connectedComponentsWithStats(m8, 8)
    small = stats[:, cv2.CC_STAT_AREA] < (12 * k * k)
    small[0] = False
    lines[small[lab]] = 0
    # brush feel: slow weight variation along the strokes, then antialias
    rng = np.random.default_rng(5)
    low = rng.normal(0, 1, (h // 60 + 2, w // 60 + 2)).astype(np.float32)
    low = cv2.resize(low, (w, h), interpolation=cv2.INTER_CUBIC)
    lines = np.clip(lines * (0.8 + 0.25 * low), 0, 1)
    lines = cv2.GaussianBlur(lines, (0, 0), 0.6 * k)
    return np.clip(lines * strength, 0, 1) * a


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("src")
    ap.add_argument("out")
    ap.add_argument("--bg", default="none")
    ap.add_argument("--size", default="")
    ap.add_argument("--blink", type=int, default=0)
    ap.add_argument("--ink", type=int, default=3)
    ap.add_argument("--hud", default="")
    ap.add_argument("--hudsize", type=int, default=256)
    ap.add_argument("--lines", type=float, default=1.0, help="render-extracted ink lines (0 = off)")
    a_ = ap.parse_args()
    im = Image.open(a_.src).convert("RGB")
    pts = {}
    try:
        pts = json.load(open(a_.src[:-4] + ".json"))
    except OSError:
        pass
    rgb = np.asarray(im, np.float32)
    rgb, a = key_green(rgb)
    if a_.lines > 0:
        ln = render_lines(a_.src[:-4], a, a_.lines)
        if ln is not None:
            rgb = rgb * (1 - ln[..., None]) + INK * ln[..., None]
    rgb = blink(rgb, a, pts, a_.blink, 1.0)
    rgb, a = silhouette_ink(rgb, a, a_.ink)
    rgb = np.clip(rgb * (1.0 + grain(rgb.shape)[..., None] * a[..., None]), 0, 255)
    h, w = a.shape
    if a_.bg in ("wash", "dusk"):
        bg = wash(h, w) if a_.bg == "wash" else dusk(h, w)
        comp = rgb * a[..., None] + bg * (1 - a[..., None])
        out = Image.fromarray(comp.astype(np.uint8), "RGB").convert("RGBA")
    else:
        out = Image.fromarray(np.dstack([rgb, a * 255]).astype(np.uint8), "RGBA")
    if a_.size:
        W, H = map(int, a_.size.split("x"))
        out = out.resize((W, H), Image.LANCZOS)
    out.save(a_.out)
    if a_.hud and "head" in pts:
        # head + shoulders: square from just above the crown down past the shoulders
        hx = pts["head"][0]
        top = pts["head_top"][1]
        neck = pts["neck"][1]
        side = (neck - top) * 1.7
        y0 = top - side * 0.06
        box = (int(hx - side * 0.52), int(y0), int(hx - side * 0.52 + side), int(y0 + side))
        full = Image.fromarray(np.dstack([rgb, a * 255]).astype(np.uint8), "RGBA")
        full.crop(box).resize((a_.hudsize, a_.hudsize), Image.LANCZOS).save(a_.hud)
    print("finished", a_.out)


if __name__ == "__main__":
    main()
