"""Cut a painted portrait off its plain dark background (no network models).
  py -3.12 cutout.py <src.png> <out_rgba.png> [--work 1000] [--debug dbg.png]
1. background colour model: k-means clusters (Lab) from frame regions that are certainly background (top band,
   upper side bands);
2. background = pixels close to that model AND connected to the frame edge (the painting's dark ink outline stops
   the flood, so the navy cloak - dark but blue - is kept);
3. GrabCut refines the boundary band only; then a guided filter on the full-res image gives a soft alpha for hair
   strands and staff edges, and edge colours are decontaminated against the inpainted background."""
import argparse
import numpy as np
import cv2


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("src")
    ap.add_argument("out")
    ap.add_argument("--work", type=int, default=1000)
    ap.add_argument("--thr", type=float, default=11.0, help="Lab distance to the bg model counted as background")
    ap.add_argument("--debug", default="")
    ap.add_argument("--ink", type=float, default=22.0, help="OpenCV Lab L (0-255) below which a pixel is ink")
    ap.add_argument("--seal", type=int, default=3)
    ap.add_argument("--lw", type=float, default=0.6)
    ap.add_argument("--bgrect", action="append", default=[], help="x0,y0,x1,y1 in source px")
    ap.add_argument("--fgrect", action="append", default=[], help="x0,y0,x1,y1 in source px")
    ap.add_argument("--median", type=int, default=1, help="odd kernel; >1 for textured figures on flat backdrops")
    ap.add_argument("--robust", type=float, default=1e9, help="Lab radius around the band median kept as backdrop samples")
    ap.add_argument("--tex", type=float, default=0.0, help="max local grey std-dev for backdrop (0 = off)")
    ap.add_argument("--pocket", type=int, default=0, help="min area (work px) of enclosed backdrop pockets to cut (0 = off)")
    ap.add_argument("--close", type=int, default=5, help="closing kernel on the background mask")
    a = ap.parse_args()
    img = cv2.imread(a.src, cv2.IMREAD_COLOR)
    H, W = img.shape[:2]
    s = a.work / max(H, W)
    sm = cv2.resize(img, (int(W * s), int(H * s)), interpolation=cv2.INTER_AREA)
    sm = cv2.bilateralFilter(sm, 5, 20, 3)
    h, w = sm.shape[:2]
    # --median: textured figures (mail, wicker) on a flat backdrop - median-blur the colour model input so the
    # backdrop seen through texture gaps averages into the figure's tone and the flood cannot leak through
    lab = cv2.cvtColor(cv2.medianBlur(sm, a.median) if a.median > 1 else sm, cv2.COLOR_BGR2LAB).astype(np.float32)
    b = max(6, int(w * 0.02))
    sure = np.zeros((h, w), bool)
    sure[:b, :] = True
    sure[:int(h * 0.28), :b] = True
    sure[:int(h * 0.15), w - b:] = True
    samples = lab[sure]
    # figure parts that touch the frame (veil, hat brim, spear tip) must not enter the backdrop model: keep only
    # samples near the band's dominant colour
    med = np.median(samples, 0)
    keep = np.linalg.norm(samples - med, axis=1) < a.robust
    if keep.sum() > 50:
        samples = samples[keep]
    K = 8
    _, _, centers = cv2.kmeans(samples, K, None, (cv2.TERM_CRITERIA_EPS + cv2.TERM_CRITERIA_MAX_ITER, 30, 0.5), 3,
                               cv2.KMEANS_PP_CENTERS)
    # distance with chroma weighted up (cloak = dark blue vs bg = dark brown differ mostly in a/b)
    wgt = np.array([a.lw, 1.6, 1.6], np.float32)
    d = np.min(np.stack([np.linalg.norm((lab - c) * wgt, axis=2) for c in centers]), 0)
    # the painting's ink outline (near-black) walls the flood in; dilate a little to seal hairline gaps
    raw = cv2.cvtColor(cv2.resize(img, (w, h), interpolation=cv2.INTER_AREA), cv2.COLOR_BGR2LAB)
    ink = (raw[..., 0] < a.ink).astype(np.uint8)
    ink = cv2.dilate(ink, np.ones((a.seal, a.seal), np.uint8))
    bgl = ((d < a.thr) & (ink == 0)).astype(np.uint8)
    if a.tex > 0:
        # a flat painted backdrop has little local texture; mail / wicker / stone have a lot
        g = cv2.cvtColor(cv2.resize(img, (w, h), interpolation=cv2.INTER_AREA), cv2.COLOR_BGR2GRAY).astype(np.float32)
        mu = cv2.blur(g, (7, 7))
        sd = np.sqrt(np.maximum(cv2.blur(g * g, (7, 7)) - mu * mu, 0))
        sd = cv2.dilate(sd, np.ones((5, 5), np.uint8))
        bgl &= (sd < a.tex).astype(np.uint8)
    # extra bounded zones (source px) where the painted backdrop glow is lighter than the model: there, brown /
    # low-chroma pixels (not the blue cloak, not skin) also count as background candidates
    for r in a.bgrect:
        x0, y0, x1, y1 = [int(float(v) * s) for v in r.split(",")]
        z = np.zeros((h, w), bool)
        z[y0:y1, x0:x1] = True
        brown = (lab[..., 2] > 128.5) & (lab[..., 1] < 134) & (lab[..., 0] < 120)
        bgl |= (z & brown & (ink == 0)).astype(np.uint8)
    for r in a.fgrect:   # zones known to be figure (dark cloak interior with backdrop-like chroma)
        x0, y0, x1, y1 = [int(float(v) * s) for v in r.split(",")]
        bgl[y0:y1, x0:x1] = 0
    n, labm, st, _ = cv2.connectedComponentsWithStats(bgl, 4)
    bg = np.zeros((h, w), bool)
    for i in range(1, n):
        x, y, ww, hh, ar = st[i]
        if x == 0 or y == 0 or x + ww == w:     # touches left/top/right frame (bottom is figure)
            bg |= labm == i
        elif a.pocket > 0 and ar >= a.pocket:  # enclosed backdrop pocket (between spear and body, arm and hip)
            bg |= labm == i
    bg = cv2.morphologyEx(bg.astype(np.uint8), cv2.MORPH_CLOSE, np.ones((a.close, a.close), np.uint8)) > 0
    fg = ~bg
    # fill interior holes of the figure
    inv = (~fg).astype(np.uint8)
    n2, lab2, st2, _ = cv2.connectedComponentsWithStats(inv, 4)
    for i in range(1, n2):
        x, y, ww, hh, ar = st2[i]
        if not (x == 0 or y == 0 or x + ww == w or y + hh == h) and (a.pocket <= 0 or ar < a.pocket):
            fg[lab2 == i] = True
    n3, lab3, st3, _ = cv2.connectedComponentsWithStats(fg.astype(np.uint8), 8)
    fg = lab3 == 1 + int(np.argmax(st3[1:, cv2.CC_STAT_AREA]))
    # GrabCut on the boundary band only
    gm = np.where(fg, cv2.GC_FGD, cv2.GC_BGD).astype(np.uint8)
    band = cv2.dilate(fg.astype(np.uint8), np.ones((9, 9), np.uint8)) & cv2.dilate((~fg).astype(np.uint8), np.ones((9, 9), np.uint8))
    gm[(band > 0) & fg] = cv2.GC_PR_FGD
    gm[(band > 0) & ~fg] = cv2.GC_PR_BGD
    bgd, fgd = np.zeros((1, 65), np.float64), np.zeros((1, 65), np.float64)
    cv2.grabCut(sm, gm, None, bgd, fgd, 4, cv2.GC_INIT_WITH_MASK)
    fg2 = np.isin(gm, (cv2.GC_FGD, cv2.GC_PR_FGD)).astype(np.float32)
    up = cv2.resize(fg2, (W, H), interpolation=cv2.INTER_LINEAR)
    guide = cv2.cvtColor(img, cv2.COLOR_BGR2GRAY)
    r = max(4, int(W / 450))
    try:
        al = cv2.ximgproc.guidedFilter(guide, up, r * 2, 2e-3)
    except AttributeError:
        al = cv2.GaussianBlur(up, (0, 0), r)
    al = np.clip((al - 0.1) / 0.8, 0, 1)
    hard = up > 0.5
    er = cv2.erode(hard.astype(np.uint8), np.ones((r * 3, r * 3), np.uint8)) > 0
    di = cv2.dilate(hard.astype(np.uint8), np.ones((r * 3, r * 3), np.uint8)) > 0
    al[er] = 1
    al[~di] = 0
    al = cv2.GaussianBlur(al, (0, 0), 0.8)
    bgc = cv2.inpaint(cv2.resize(img, (W // 4, H // 4)), cv2.resize((up > 0.2).astype(np.uint8) * 255, (W // 4, H // 4)),
                      7, cv2.INPAINT_TELEA)
    bgc = cv2.resize(bgc, (W, H)).astype(np.float32)
    f = img.astype(np.float32)
    aa = np.maximum(al, 0.08)[..., None]
    rgb = np.clip((f - (1 - aa) * bgc) / aa, 0, 255)
    rgb = np.where((al > 0.98)[..., None], f, rgb)
    cv2.imwrite(a.out, np.dstack([rgb, al * 255]).astype(np.uint8))
    if a.debug:
        dbg = sm.copy()
        dbg[bg] = (dbg[bg] * 0.3 + np.array([200, 0, 255]) * 0.7).astype(np.uint8)
        cv2.imwrite(a.debug, dbg)
    print("matte", W, H, "fg frac %.3f" % float(al.mean()))


if __name__ == "__main__":
    main()
