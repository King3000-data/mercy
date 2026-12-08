"""Turn a cut-out painted portrait (RGBA, full-res) into the DialogueBox/HUD set.
  py -3.12 canva_set.py <cut_rgba.png> <out_dir> --crop x0,y0,x1,y1 --hud x0,y0,x1,y1
        --eye cx,cy,rx,ry --eye cx,cy,rx,ry [--size 800x1000] [--noblink]
Writes neutral.png, neutral_blink.png (eyelids painted closed with the image's own lid/cheek colours), hud.png,
hud_hurt.png. Crops are in source pixels; eye ellipses (source px) cover the visible eye opening."""
import argparse
import os
import numpy as np
import cv2
from PIL import Image


def box(s):
    return tuple(int(float(v)) for v in s.split(","))


def paint_blink(rgba, eyes):
    out = rgba.astype(np.float32).copy()
    H, W = rgba.shape[:2]
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    rgb = rgba[..., :3].astype(np.float32)
    for (cx, cy, rx, ry) in eyes:
        # lid skin from a band just above the opening, cheek skin from just below (median: ignores lashes)
        def sample(y0, y1):
            p = rgb[int(y0):int(y1), int(cx - rx * 0.7):int(cx + rx * 0.7)].reshape(-1, 3)
            lum = p.mean(1)
            p = p[(lum > np.percentile(lum, 20)) & (lum < np.percentile(lum, 60))]   # socket shade, not highlights
            return np.median(p, 0)
        top = sample(cy - ry * 1.9, cy - ry * 1.1) * 0.92
        bot = sample(cy + ry * 1.3, cy + ry * 2.2)
        e = ((xx - cx) / (rx * 1.10)) ** 2 + ((yy - cy) / (ry * 1.25)) ** 2
        m = np.clip((1.0 - e) / 0.35, 0, 1)            # feathered ellipse
        t = np.clip((yy - (cy - ry * 1.35)) / (ry * 2.7), 0, 1)[..., None]
        skin = top * (1 - t) + bot * t
        # keep the painting's own texture: add the high-pass of the surrounding skin (blurred patch shifted up)
        hp = rgb - cv2.GaussianBlur(rgb, (0, 0), 6)
        shift = int(ry * 2.4)
        tex = np.roll(hp, shift, axis=0) * 0.8
        lid = skin + tex
        # the closed lid's crease shadow: a soft darker arc in the upper part of the lid
        crease = np.exp(-(((yy - (cy - ry * 0.55 - 0.25 * ry * (1 - ((xx - cx) / rx) ** 2))) / (ry * 0.28)) ** 2))
        lid = lid * (1 - 0.10 * (crease * (np.abs(xx - cx) < rx))[..., None])
        # lash line: curve from corner to corner, sagging slightly below centre
        u = (xx - cx) / rx
        lash_y = cy + ry * 0.35 + ry * 0.35 * (1 - u ** 2)
        d = np.abs(yy - lash_y)
        th = max(2.0, ry * 0.26) * (1 - 0.7 * u ** 2)
        lash = np.clip(1 - (d - th) / 2.5, 0, 1) * np.clip((1.05 - np.abs(u)) / 0.15, 0, 1)
        ink = np.percentile(rgb[int(cy - ry * 1.4):int(cy + ry * 1.4), int(cx - rx):int(cx + rx)].reshape(-1, 3), 3, axis=0)
        lid = lid * (1 - lash[..., None]) + ink * lash[..., None]
        out[..., :3] = out[..., :3] * (1 - m[..., None]) + lid * m[..., None]
    return np.clip(out, 0, 255).astype(np.uint8)


def crop_resize(rgba, b, size):
    im = Image.fromarray(rgba, "RGBA").crop(b)
    return im.resize(size, Image.LANCZOS)


def edge_fade(im, side=0.07, bottom=0.10):
    # the cloak runs off the painting's frame: fade the crop's sides and bottom so no hard cut shows in the UI
    a = np.asarray(im).astype(np.float32)
    h, w = a.shape[:2]
    x = np.arange(w, dtype=np.float32)
    y = np.arange(h, dtype=np.float32)
    fx = np.clip(np.minimum(x, w - 1 - x) / (w * side), 0, 1)
    fy = np.clip((h - 1 - y) / (h * bottom), 0, 1)
    f = np.outer(fy * fy * (3 - 2 * fy), np.ones(w)) * (fx * fx * (3 - 2 * fx))[None, :]
    a[..., 3] *= f
    return Image.fromarray(a.astype(np.uint8), "RGBA")


def hurt(src, b):
    # crop 20% wider, tilt (recoil), then centre-crop so no empty corner shows inside the medal
    x0, y0, x1, y1 = b
    mx, my = (x1 - x0) // 10, (y1 - y0) // 10
    big = Image.fromarray(src, "RGBA").crop((x0 - mx, y0 - my, x1 + mx, y1 + my)).resize((308, 308), Image.LANCZOS)
    big = big.rotate(-7, resample=Image.BICUBIC, center=(154, 180))
    im = big.crop((26, 26, 282, 282))
    a = np.asarray(im).astype(np.float32)
    rgb = a[..., :3]
    g = rgb.mean(2, keepdims=True)
    rgb = g + (rgb - g) * 0.55                              # drained
    rgb = rgb * np.array([1.12, 0.78, 0.74]) * 0.85         # blood-red wash, darker
    out = np.dstack([np.clip(rgb, 0, 255), a[..., 3]]).astype(np.uint8)
    return Image.fromarray(out, "RGBA")


def lift(src, floor, gamma):
    # moderate the values (Jared: the game reads too contrasty): raise the black floor, open the shadows a little
    if floor <= 0 and gamma == 1.0:
        return src
    a = src.astype(np.float32)
    x = a[..., :3] / 255.0
    a[..., :3] = (floor + (1.0 - floor) * np.power(x, gamma)) * 255.0
    return np.clip(a, 0, 255).astype(np.uint8)


def src_fade(src, side, bottom):
    # half-body crops can run past the painting's own frame: soften the figure where the source image ends
    # (sides and bottom) so no hard vertical/horizontal cut shows inside the crop
    a = src.astype(np.float32)
    h, w = a.shape[:2]
    x = np.arange(w, dtype=np.float32)
    y = np.arange(h, dtype=np.float32)
    fx = np.clip(np.minimum(x, w - 1 - x) / max(1.0, w * side), 0, 1) if side > 0 else np.ones(w, np.float32)
    fy = np.clip((h - 1 - y) / max(1.0, h * bottom), 0, 1) if bottom > 0 else np.ones(h, np.float32)
    f = np.outer(fy * fy * (3 - 2 * fy), np.ones(w)) * (fx * fx * (3 - 2 * fx))[None, :]
    a[..., 3] *= f
    return a.astype(np.uint8)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("cut")
    ap.add_argument("out")
    ap.add_argument("--crop", required=True)
    ap.add_argument("--hud", required=True)
    ap.add_argument("--eye", action="append", default=[])
    ap.add_argument("--size", default="800x1000")
    ap.add_argument("--noblink", action="store_true")
    ap.add_argument("--nohurt", action="store_true", help="only the player needs hud_hurt")
    ap.add_argument("--mirror", action="store_true", help="flip so the figure faces screen-left (the UI flips busts to face into the box)")
    ap.add_argument("--srcfade", default="", help="side,bottom fractions faded at the SOURCE edges (e.g. 0.03,0.04)")
    ap.add_argument("--floor", type=float, default=0.0, help="black floor 0..1 (e.g. 0.04)")
    ap.add_argument("--gamma", type=float, default=1.0, help="<1 opens shadows (e.g. 0.88)")
    a = ap.parse_args()
    w, h = [int(v) for v in a.size.split("x")]
    src = lift(np.asarray(Image.open(a.cut).convert("RGBA")), a.floor, a.gamma)
    if a.srcfade:
        sf, bf = [float(v) for v in a.srcfade.split(",")]
        src = src_fade(src, sf, bf)
    os.makedirs(a.out, exist_ok=True)
    W0 = src.shape[1]

    def mx(b):   # mirror a source-px box
        return (W0 - b[2], b[1], W0 - b[0], b[3]) if a.mirror else b
    if a.mirror:
        a.crop = ",".join(str(v) for v in mx(box(a.crop)))
        a.hud = ",".join(str(v) for v in mx(box(a.hud)))
    blink_src = src
    src = src[:, ::-1].copy() if a.mirror else src
    edge_fade(crop_resize(src, box(a.crop), (w, h))).save(os.path.join(a.out, "neutral.png"), optimize=True)
    if not a.noblink and a.eye:
        bl = paint_blink(blink_src, [box(e) for e in a.eye])
        if a.mirror:
            bl = bl[:, ::-1].copy()
        edge_fade(crop_resize(bl, box(a.crop), (w, h))).save(os.path.join(a.out, "neutral_blink.png"), optimize=True)
    hud = crop_resize(src, box(a.hud), (256, 256))
    hud.save(os.path.join(a.out, "hud.png"), optimize=True)
    if not a.nohurt:
        hurt(src, box(a.hud)).save(os.path.join(a.out, "hud_hurt.png"), optimize=True)
    print("wrote", a.out)


if __name__ == "__main__":
    main()
