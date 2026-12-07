"""MERCY UI: procedural illustration pass for cel portrait renders (render_portraits_cel.py output).

py -3.12 paint_cel.py <raw_dir> <out_dir> [expr,...]

Per expression it reads <expr>_color/_normal/_data.png and writes <out_dir>/<expr>.png (800x1000, RGBA):
 1. edge-preserving smoothing (bilateral + small-radius Kuwahara) -> flat painted planes, no watercolour bleed
 2. value posterisation inside each band so planes read as confident flat paint
 3. ink: variable-width lines from depth/normal/object-id discontinuities, outer contour thickest,
    ink thins toward the light (tapered), warm-black sepia ink
 4. hatching: diagonal pen hatching only inside the darkest value band
 5. paper/brush texture overlay (deterministic noise, no external images)
 6. clean alpha: no halo; the silhouette gets a soft dark outer edge
Deterministic (fixed seeds). No AI imagery. Requires opencv-contrib-python-headless + numpy.
"""
import sys, os
import numpy as np
import cv2

RAW, OUT = sys.argv[1], sys.argv[2]
ONLY = sys.argv[3].split(",") if len(sys.argv) > 3 else None
OUT_W, OUT_H = 800, 1000
INK = np.array([22, 14, 10], np.float32)  # sepia-black (RGB)
rng = np.random.default_rng(1300)


def load(path, flags=cv2.IMREAD_UNCHANGED):
    im = cv2.imread(path, flags)
    if im is None:
        raise FileNotFoundError(path)
    return im


def to_f(im):
    return im.astype(np.float32) / (65535.0 if im.dtype == np.uint16 else 255.0)


def kuwahara(img, r=3):
    """Classic 4-quadrant Kuwahara on float RGB, vectorised via box filters."""
    k = r + 1
    lum = img @ np.array([0.299, 0.587, 0.114], np.float32)
    means, vars_ = [], []
    for dy in (-r, 0):
        for dx in (-r, 0):
            # quadrant box of size k x k whose top-left is (dx, dy) relative to pixel
            M = np.float32([[1, 0, -(dx + r / 2.0)], [0, 1, -(dy + r / 2.0)]])
            m = cv2.boxFilter(img, -1, (k, k), borderType=cv2.BORDER_REFLECT)
            l1 = cv2.boxFilter(lum, -1, (k, k), borderType=cv2.BORDER_REFLECT)
            l2 = cv2.boxFilter(lum * lum, -1, (k, k), borderType=cv2.BORDER_REFLECT)
            sh = lambda a: cv2.warpAffine(a, M, (img.shape[1], img.shape[0]), flags=cv2.INTER_NEAREST,
                                          borderMode=cv2.BORDER_REFLECT)
            means.append(sh(m)); vars_.append(sh(l2 - l1 * l1))
    v = np.stack(vars_, 0); idx = np.argmin(v, 0)
    out = np.zeros_like(img)
    for i, m in enumerate(means):
        out[idx == i] = m[idx == i]
    return out


def ink_lines(normal, data, alpha, scale):
    n = to_f(normal)[..., :3]
    d = to_f(data)[..., :3]
    depth = d[..., 2]  # cv2 BGR: R channel = depth is index 2
    oid = d[..., 1]
    a = alpha
    # discontinuities
    def grad(x):
        gx = cv2.Sobel(x, cv2.CV_32F, 1, 0, ksize=3); gy = cv2.Sobel(x, cv2.CV_32F, 0, 1, ksize=3)
        return np.sqrt(gx * gx + gy * gy)
    gn = sum(grad(n[..., c]) for c in range(3))
    gd = grad(depth)
    gi = grad(oid)
    fg = (a > 0.5).astype(np.float32)
    inner = np.clip((gn - 0.55) * 1.6, 0, 1) * fg           # creases
    inner = np.maximum(inner, np.clip((gd - 0.035) * 25, 0, 1) * fg)   # depth steps (chin over neck, arm over body)
    inner = np.maximum(inner, np.clip((gi - 0.05) * 8, 0, 1) * fg)     # part borders (collar, belt, apron)
    inner = cv2.erode(cv2.dilate(inner, None), None)          # close tiny gaps
    # outer contour: thick, from alpha
    ak = int(round(3 * scale)) | 1
    outer = cv2.dilate(a, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (ak * 2 + 1, ak * 2 + 1))) - \
        cv2.erode(a, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (3, 3)))
    outer = np.clip(outer * 1.6, 0, 1)
    return inner, outer


def hatch(shape, angle_deg, spacing, width):
    h, w = shape
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    t = np.deg2rad(angle_deg)
    u = xx * np.cos(t) + yy * np.sin(t)
    wob = cv2.GaussianBlur(rng.standard_normal((h, w)).astype(np.float32), (0, 0), 9) * 6.0
    ph = np.mod(u + wob, spacing)
    return np.clip(1.0 - np.abs(ph - spacing / 2) / width, 0, 1)


def paper(shape):
    h, w = shape
    base = rng.standard_normal((h, w)).astype(np.float32)
    fine = cv2.GaussianBlur(base, (0, 0), 0.8)
    coarse = cv2.GaussianBlur(rng.standard_normal((h, w)).astype(np.float32), (0, 0), 14)
    # directional brush drag
    k = np.zeros((1, 21), np.float32); k[0] = 1.0 / 21
    drag = cv2.filter2D(rng.standard_normal((h, w)).astype(np.float32), -1, cv2.warpAffine(
        np.pad(k, ((10, 10), (0, 0))), cv2.getRotationMatrix2D((10, 10), 62, 1.0), (21, 21)))
    return fine * 0.018 + coarse / max(1e-6, coarse.std()) * 0.025 + drag / max(1e-6, drag.std()) * 0.02


def paint(expr):
    c = load(os.path.join(RAW, f"{expr}_color.png"))
    nrm = load(os.path.join(RAW, f"{expr}_normal.png"))
    dat = load(os.path.join(RAW, f"{expr}_data.png"))
    cf = to_f(c)
    alpha = cf[..., 3]
    rgb = cf[..., :3][..., ::-1].copy()  # -> RGB
    H, W = alpha.shape
    scale = W / 1000.0
    # premultiplied fill of the background so smoothing never drags in a halo colour
    fg = alpha > 0.02
    fill = rgb.copy()
    if fg.any():
        dist_idx = cv2.distanceTransformWithLabels((~fg).astype(np.uint8), cv2.DIST_L2, 5,
                                                   labelType=cv2.DIST_LABEL_PIXEL)[1]
        ys, xs = np.nonzero(fg)
        lut = np.zeros((dist_idx.max() + 1, 3), np.float32)
        lab_fg = dist_idx[fg]
        lut[lab_fg] = rgb[fg]
        fill = lut[dist_idx]
    # 1. edge preserving smoothing
    sm = cv2.bilateralFilter(fill, int(7 * scale) | 1, 0.08, 5 * scale)
    sm = kuwahara(sm, r=max(2, int(round(3 * scale))))
    # 2. posterise value inside each hue: 7 steps of value, keep chroma
    hsv = cv2.cvtColor(sm, cv2.COLOR_RGB2HSV)
    v = hsv[..., 2]
    vq = np.round(v * 7) / 7
    hsv[..., 2] = v * 0.45 + vq * 0.55
    hsv[..., 1] = np.clip(hsv[..., 1] * 1.08, 0, 1)
    sm = cv2.cvtColor(hsv, cv2.COLOR_HSV2RGB)
    # 3. ink
    inner, outer = ink_lines(nrm, dat, alpha, scale)
    lum = sm @ np.array([0.299, 0.587, 0.114], np.float32)
    # lines thin in the light, thicken in shadow
    taper = np.clip(1.15 - lum * 0.9, 0.35, 1.0)
    inner = cv2.GaussianBlur(inner, (0, 0), 0.6 * scale) * taper
    thick = cv2.dilate(inner, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (3, 3)))
    inner = np.where(lum < 0.33, thick, inner)
    ink = np.clip(np.maximum(inner * 0.92, outer), 0, 1)
    # 4. hatching in the darkest band only (cool violet shadow band from the renderer)
    dark = np.clip((0.30 - lum) / 0.10, 0, 1) * (alpha > 0.5)
    dark = cv2.GaussianBlur(dark, (0, 0), 2 * scale)
    hx = hatch((H, W), 58, 7 * scale, 0.9 * scale) * dark
    hx2 = hatch((H, W), -32, 9 * scale, 0.8 * scale) * np.clip((0.2 - lum) / 0.08, 0, 1) * (alpha > 0.5)
    sm = sm * (1 - 0.35 * hx[..., None]) * (1 - 0.3 * hx2[..., None])
    # 5. paper/brush texture
    tex = paper((H, W))
    sm = np.clip(sm * (1 + tex[..., None]), 0, 1)
    out = sm * (1 - ink[..., None]) + (INK / 255.0) * ink[..., None]
    # 6. clean alpha + soft dark outer edge (no halo)
    a_hard = np.clip((alpha - 0.5) * 4 + 0.5, 0, 1)
    a_line = np.maximum(a_hard, outer)
    glow = cv2.GaussianBlur(a_line, (0, 0), 6 * scale) * 0.55
    a_out = np.maximum(a_line, glow)
    col = np.where(a_line[..., None] > 0.01, out, INK / 255.0)
    col = col * a_line[..., None] + (INK / 255.0) * (1 - a_line[..., None])
    # bottom fade so the waist melts into the dialogue box
    fade = np.clip((np.arange(H, dtype=np.float32) / H - 0.80) / 0.20, 0, 1)
    a_out = a_out * (1 - fade[:, None] ** 1.5)
    res = np.dstack([col, a_out])
    res = cv2.resize(res, (OUT_W, OUT_H), interpolation=cv2.INTER_AREA)
    bgra = (np.clip(res, 0, 1) * 255 + 0.5).astype(np.uint8)
    bgra = bgra[..., [2, 1, 0, 3]]
    os.makedirs(OUT, exist_ok=True)
    cv2.imwrite(os.path.join(OUT, f"{expr}.png"), bgra)
    return bgra


def hud_crop(bgra, path):
    """Medallion bust: head and shoulders, square."""
    a = bgra[..., 3]
    ys, xs = np.nonzero(a > 128)
    top = ys.min(); cx = int(np.median(xs[ys < top + 120]))
    s = 470
    x0 = int(np.clip(cx - s // 2, 0, bgra.shape[1] - s)); y0 = int(max(0, top - 30))
    crop = bgra[y0:y0 + s, x0:x0 + s]
    cv2.imwrite(path, cv2.resize(crop, (256, 256), interpolation=cv2.INTER_AREA))


if __name__ == "__main__":
    exprs = sorted({f[:-10] for f in os.listdir(RAW) if f.endswith("_color.png")})
    for e in exprs:
        if ONLY and e not in ONLY:
            continue
        im = paint(e)
        if e == "neutral":
            hud_crop(im, os.path.join(OUT, "hud.png"))
        if e == "fear":
            hud_crop(im, os.path.join(OUT, "hud_hurt.png"))
        print("PAINTED", e)
