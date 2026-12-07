
"""MERCY portrait paint-over: turns raw Blender renders (renderer-authored, our own CC0/MPFB characters)
into illustrated half-body portraits - flat painted patches, banded shading, ink contour + interior ink,
back rim light, directional brush texture, umber/ultramarine shadow grading, bottom fade into the box.
Usage: py -3.12 paint_over.py <raw_dir> <out_dir> [rim_side=+1]
No AI generation; deterministic image processing only."""
import sys, os, glob
import numpy as np
from PIL import Image, ImageFilter

def blur(a, r):
    im = Image.fromarray(np.clip(a * 255, 0, 255).astype(np.uint8))
    return np.asarray(im.filter(ImageFilter.GaussianBlur(r)), dtype=np.float32) / 255.0

def shift(a, dx, dy):
    return np.roll(np.roll(a, dy, 0), dx, 1)

def paint(src, rim_side=1.0, seed=1300):
    im = Image.open(src).convert("RGBA")
    rgb_im = im.convert("RGB")
    a = np.asarray(im.split()[3], dtype=np.float32) / 255.0
    # 1. painted patches: mode filter flattens texture into strokes, median rounds them
    flat = rgb_im.filter(ImageFilter.ModeFilter(5)).filter(ImageFilter.MedianFilter(3))
    orig = np.asarray(rgb_im, dtype=np.float32) / 255.0
    rgb = 0.7 * np.asarray(flat, dtype=np.float32) / 255.0 + 0.3 * orig
    lum = rgb @ np.array([0.299, 0.587, 0.114], dtype=np.float32)
    # 2. banded shading on the *smoothed* value (bands follow form, not texture noise)
    slum = blur(lum, 6.0)
    bands = np.round(slum * 4.0) / 4.0
    target = lum + 0.35 * (bands - slum)
    rgb = rgb * ((target + 1e-3) / (lum + 1e-3))[..., None]
    lum2 = np.clip(rgb @ np.array([0.299, 0.587, 0.114], dtype=np.float32), 0, 1)
    # 3. grading: shadows to warm umber/ultramarine, highlights to warm cream
    sh = np.clip(1.0 - lum2 * 2.2, 0, 1)[..., None]
    hi = np.clip(lum2 * 2.0 - 1.1, 0, 1)[..., None]
    rgb = rgb * (1 - 0.45 * sh) + np.array([0.10, 0.08, 0.16]) * 0.45 * sh
    rgb = rgb * (1 - 0.25 * hi) + np.array([1.0, 0.93, 0.78]) * 0.25 * hi
    rgb = np.clip((rgb - 0.5) * 1.12 + 0.5, 0, 1)
    # 4. rim light from behind (cool) on rim_side, faint warm bounce on the other
    sx = int(10 * rim_side)
    rim = np.clip(a - shift(a, sx, 6), 0, 1)
    rim = np.clip(blur(rim, 2.0) * 1.8, 0, 1) * a
    rim2 = np.clip(a - shift(a, -int(7 * rim_side), 3), 0, 1)
    rim2 = np.clip(blur(rim2, 2.5) * 1.2, 0, 1) * a
    rgb = rgb + rim[..., None] * np.array([0.55, 0.70, 1.0]) * 0.75
    rgb = rgb + rim2[..., None] * np.array([1.0, 0.70, 0.40]) * 0.30
    # 5. ink: silhouette contour + interior edges of the flattened image
    edge_a = np.clip(blur(a, 1.6) * (1 - blur(a, 1.6)) * 4.0, 0, 1)
    lum_im = Image.fromarray((np.clip(lum2, 0, 1) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.2))
    e = np.asarray(lum_im.filter(ImageFilter.FIND_EDGES), dtype=np.float32) / 255.0
    e = np.clip((e - 0.035) * 11.0, 0, 1)
    e = np.asarray(Image.fromarray((e * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(3)).filter(ImageFilter.GaussianBlur(0.8)), dtype=np.float32) / 255.0
    ink = np.clip(e * 0.8 + edge_a * 1.0, 0, 1) * a
    ink_col = np.array([0.13, 0.08, 0.06])
    rgb = rgb * (1 - ink[..., None]) + ink_col * ink[..., None]
    # 6. brush texture: directional (diagonal) streaks modulating value slightly
    rng = np.random.default_rng(seed)
    n = rng.random(a.shape).astype(np.float32)
    acc = np.zeros_like(n)
    for k in range(-9, 10):
        acc += shift(n, k, -k // 2)
    acc = acc / 19.0
    acc = (acc - acc.mean()) / (acc.std() + 1e-6)
    rgb = rgb * (1.0 + 0.045 * acc[..., None])
    grain = blur(rng.random(a.shape).astype(np.float32), 0.7)
    rgb = rgb * (0.97 + 0.06 * grain[..., None])
    # 7. soft alpha edge + fade the bottom into the dialogue box
    h = a.shape[0]
    fade = np.clip((np.arange(h) - h * 0.86) / (h * 0.14), 0, 1)[:, None]
    out_a = np.clip(blur(a, 0.8), 0, 1)
    out = np.dstack([np.clip(rgb, 0, 1), out_a])
    return Image.fromarray((out * 255).astype(np.uint8), "RGBA")

def frame(img):
    """Half-body framing: head top ~5% from the top, crop 1.28x tighter, 4:5."""
    w, h = img.size
    a = np.asarray(img.split()[3])
    rows = np.where(a.max(1) > 40)[0]
    top = int(rows[0]) if len(rows) else 0
    cols = np.where(a[top:top + 160].max(0) > 40)[0]
    cx = int(cols.mean()) if len(cols) else w // 2
    ch = int(h * 0.80)
    cw = int(ch * 0.8)
    y0 = max(0, top - int(ch * 0.06))
    x0 = cx - cw // 2
    out = img.crop((x0, y0, x0 + cw, y0 + ch)).resize((800, 1000), Image.LANCZOS)
    arr = np.asarray(out).astype(np.float32)
    fade = np.clip((np.arange(1000) - 840) / 160.0, 0, 1)[:, None]
    arr[..., 3] *= (1 - fade * fade)
    return Image.fromarray(arr.astype(np.uint8), "RGBA")

def hud_crop(img, out):
    # head medallion: square around the face
    w, h = img.size
    a = np.asarray(img.split()[3])
    rows = np.where(a.max(1) > 40)[0]
    top = int(rows[0]) if len(rows) else 0
    cols = np.where(a[top:top + 200].max(0) > 40)[0]
    cx = int(cols.mean()) if len(cols) else w // 2
    s = int(w * 0.64) # Complete head and shoulders, not only forehead
    box = (cx - s // 2, max(0, top - 20), cx + s // 2, max(0, top - 20) + s)
    img.crop(box).resize((256, 256), Image.LANCZOS).save(out)

if __name__ == "__main__":
    src, dst = sys.argv[1], sys.argv[2]
    side = float(sys.argv[3]) if len(sys.argv) > 3 else 1.0
    os.makedirs(dst, exist_ok=True)
    for p in sorted(glob.glob(os.path.join(src, "*.png"))):
        name = os.path.basename(p)
        img = frame(paint(p, side))
        img.save(os.path.join(dst, name), optimize=True)
        print("painted", name)
    for base, outname in [("neutral.png", "hud.png"), ("fear.png", "hud_hurt.png")]:
        q = os.path.join(dst, base)
        if os.path.exists(q):
            hud_crop(Image.open(q), os.path.join(dst, outname))
