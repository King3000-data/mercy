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
    a_ = ap.parse_args()
    im = Image.open(a_.src).convert("RGB")
    pts = {}
    try:
        pts = json.load(open(a_.src[:-4] + ".json"))
    except OSError:
        pass
    rgb = np.asarray(im, np.float32)
    rgb, a = key_green(rgb)
    rgb = blink(rgb, a, pts, a_.blink, 1.0)
    rgb, a = silhouette_ink(rgb, a, a_.ink)
    rgb = np.clip(rgb * (1.0 + grain(rgb.shape)[..., None] * a[..., None]), 0, 255)
    h, w = a.shape
    if a_.bg == "wash":
        bg = wash(h, w)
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
