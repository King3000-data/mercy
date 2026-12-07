"""inkdraw - a tiny hand-authoring raster toolkit for MERCY's illustrated characters.

Everything here is DRAWN: shapes are hand-placed control points (Catmull-Rom curves, corner
points marked with a 3rd element), filled in painter's order. Each part gets
  * a confident variable-width ink contour (thicker on the shadow side, thinner toward the light),
  * 2-3 flat cel value bands (automatic edge band away from the key light + hand-authored bands),
  * a hard coloured rim light on the back-lit edge,
  * painterly texture (brush-streak + paper grain) applied at the end.
No 3D, no filters over renders, no generated imagery.

Coordinates are authored in OUTPUT pixels; the canvas works internally at S x for clean edges.
"""
from __future__ import annotations

import math
import numpy as np
import cv2
from PIL import Image

INK = (0.085, 0.06, 0.075)


def hexc(h: str):
    h = h.lstrip('#')
    return tuple(int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4))


def _cr_chain(pts, closed=True, n=14):
    """Catmull-Rom through pts. A point (x, y, 'c') is a hard corner (zero tangent)."""
    P = [(float(p[0]), float(p[1])) for p in pts]
    C = [len(p) > 2 and p[2] == 'c' for p in pts]
    m = len(P)
    if m < 2:
        return np.array(P, np.float32)
    out = []
    segs = m if closed else m - 1
    for i in range(segs):
        p0 = P[(i - 1) % m] if (closed or i > 0) else P[i]
        p1 = P[i]
        p2 = P[(i + 1) % m]
        p3 = P[(i + 2) % m] if (closed or i + 2 < m) else p2
        t1 = (0.0, 0.0) if C[i] else ((p2[0] - p0[0]) * 0.5, (p2[1] - p0[1]) * 0.5)
        t2 = (0.0, 0.0) if C[(i + 1) % m] else ((p3[0] - p1[0]) * 0.5, (p3[1] - p1[1]) * 0.5)
        for k in range(n):
            t = k / n
            h00 = 2 * t ** 3 - 3 * t ** 2 + 1
            h10 = t ** 3 - 2 * t ** 2 + t
            h01 = -2 * t ** 3 + 3 * t ** 2
            h11 = t ** 3 - t ** 2
            out.append((h00 * p1[0] + h10 * t1[0] + h01 * p2[0] + h11 * t2[0],
                        h00 * p1[1] + h10 * t1[1] + h01 * p2[1] + h11 * t2[1]))
    if not closed:
        out.append(P[-1])
    return np.array(out, np.float32)


def xf(pts, ox=0.0, oy=0.0, s=1.0, rot=0.0, flip=False):
    """Transform authored local points (keeps corner flags)."""
    c, si = math.cos(math.radians(rot)), math.sin(math.radians(rot))
    res = []
    for p in pts:
        x, y = p[0] * s, p[1] * s
        if flip:
            x = -x
        X, Y = x * c - y * si + ox, x * si + y * c + oy
        res.append((X, Y, p[2]) if len(p) > 2 else (X, Y))
    return res


def _noise(h, w, cell, seed):
    rng = np.random.default_rng(seed)
    gh, gw = max(2, h // cell + 2), max(2, w // cell + 2)
    g = rng.random((gh, gw)).astype(np.float32)
    return cv2.resize(g, (w, h), interpolation=cv2.INTER_CUBIC)


class Canvas:
    def __init__(self, w, h, S=2, key=(-0.8, -0.6), seed=1):
        self.w, self.h, self.S = w, h, S
        self.W, self.H = w * S, h * S
        self.rgb = np.zeros((self.H, self.W, 3), np.float32)
        self.a = np.zeros((self.H, self.W), np.float32)
        self.key = np.array(key, np.float32) / np.linalg.norm(key)
        self.seed = seed
        self._wn = _noise(self.H, self.W, 60 * S, seed) * 0.9 + _noise(self.H, self.W, 14 * S, seed + 7) * 0.3
        self.matte = np.zeros((self.H, self.W), np.uint8)  # per-pixel "material id" for texture strength
        self.tex_strength = {0: 0.0}
        self.lam = np.ones((self.H, self.W), np.float32)   # last painted light term (hatching goes where it is low)
        self.hatch_mats = {1}
        self.light_z = 0.75
        self.pre = None      # optional (x, y) -> (x, y) pose warp applied to every authored point (lean / tilt)

    def _pre(self, pts):
        if self.pre is None:
            return pts
        out = []
        for p in pts:
            x, y = self.pre(float(p[0]), float(p[1]))
            out.append((x, y, p[2]) if len(p) > 2 else (x, y))
        return out

    # ---------------------------------------------------------------- masks
    def poly(self, pts, closed=True):
        q = _cr_chain(self._pre(pts), closed) * self.S
        m = np.zeros((self.H, self.W), np.uint8)
        cv2.fillPoly(m, [np.round(q).astype(np.int32)], 1, lineType=cv2.LINE_8)
        return m.astype(bool)

    def chain(self, pts, radii):
        """Capsule chain (fingers, cords, limbs). radii per point."""
        m = np.zeros((self.H, self.W), np.uint8)
        S = self.S
        pts = self._pre(pts)
        for i in range(len(pts)):
            x, y = pts[i][0] * S, pts[i][1] * S
            cv2.circle(m, (int(round(x)), int(round(y))), int(round(radii[i] * S)), 1, -1)
            if i:
                x0, y0 = pts[i - 1][0] * S, pts[i - 1][1] * S
                r0, r1 = radii[i - 1] * S, radii[i] * S
                d = np.array([x - x0, y - y0])
                L = np.linalg.norm(d) + 1e-6
                nrm = np.array([-d[1], d[0]]) / L
                quad = np.array([[x0, y0] + nrm * r0, [x, y] + nrm * r1, [x, y] - nrm * r1, [x0, y0] - nrm * r0])
                cv2.fillPoly(m, [np.round(quad).astype(np.int32)], 1)
        return m.astype(bool)

    def ellipse(self, cx, cy, rx, ry, ang=0.0):
        m = np.zeros((self.H, self.W), np.uint8)
        S = self.S
        cx, cy = self._pre([(cx, cy)])[0]
        cv2.ellipse(m, (int(cx * S), int(cy * S)), (max(1, int(rx * S)), max(1, int(ry * S))), ang, 0, 360, 1, -1)
        return m.astype(bool)

    def shift(self, m, dx, dy):
        """value of mask at p + (dx, dy) (output px)."""
        sx, sy = int(round(dx * self.S)), int(round(dy * self.S))
        r = np.roll(m, (-sy, -sx), axis=(0, 1))
        return r

    def soften(self, m, r=3):
        k = int(r * self.S) * 2 + 1
        return cv2.GaussianBlur(m.astype(np.float32), (k, k), 0) > 0.5

    # ---------------------------------------------------------------- paint
    def paint(self, m, col, alpha=1.0, mat=None):
        col = np.array(col, np.float32)
        if alpha >= 1.0:
            self.rgb[m] = col
            self.a[m] = 1.0
        else:
            self.rgb[m] = self.rgb[m] * (1 - alpha) + col * alpha
            self.a[m] = np.maximum(self.a[m], alpha)
        if mat is not None:
            self.matte[m] = mat

    def ink_ring(self, m, w=3.0, var=0.45, shadow_boost=0.7, col=INK):
        """Variable-width contour outside mask m (painter's: drawn before the fill)."""
        ys, xs = np.nonzero(m)
        if len(xs) == 0:
            return
        S = self.S
        pad = int((w * (1 + var + shadow_boost) + 4) * S)
        y0, y1 = max(0, ys.min() - pad), min(self.H, ys.max() + pad + 1)
        x0, x1 = max(0, xs.min() - pad), min(self.W, xs.max() + pad + 1)
        sub = m[y0:y1, x0:x1]
        inv = (~sub).astype(np.uint8)
        dist = cv2.distanceTransform(inv, cv2.DIST_L2, 5)
        gx = cv2.Sobel(dist, cv2.CV_32F, 1, 0, ksize=3)
        gy = cv2.Sobel(dist, cv2.CV_32F, 0, 1, ksize=3)
        gl = np.sqrt(gx * gx + gy * gy) + 1e-5
        facing = -(gx * self.key[0] + gy * self.key[1]) / gl  # +1 = edge faces the key light
        n = self._wn[y0:y1, x0:x1]
        # lost edges toward the light (thin, tapering), heavy weight on the shadow side - brush, not a vector stroke
        wf = w * S * (1.0 + var * (n - 0.6) * 2.0 + shadow_boost * np.clip(-facing, 0, 1) - 0.58 * np.clip(facing, 0, 1))
        ring = (dist > 0) & (dist <= np.maximum(wf, 0.6 * S))
        reg = self.rgb[y0:y1, x0:x1]
        reg[ring] = col
        self.a[y0:y1, x0:x1][ring] = 1.0

    def part(self, m, base, ink=3.0, mat=1, **kw):
        if ink > 0:
            self.ink_ring(m, ink, **kw)
        self.paint(m, base, mat=mat)
        self.lam[m] = 0.45
        return Part(self, m, base)

    def stroke(self, pts, w0, w1=None, w2=None, col=INK, clip=None, closed=False, alpha=1.0):
        """Tapered brush stroke: width w0 at start, w1 mid, w2 end (output px)."""
        if w1 is None:
            w1 = w0
        if w2 is None:
            w2 = w0 * 0.2
        q = _cr_chain(self._pre(pts), closed, n=10) * self.S
        if len(q) < 2:
            return
        d = np.gradient(q, axis=0)
        nrm = np.stack([-d[:, 1], d[:, 0]], 1)
        nrm /= (np.linalg.norm(nrm, axis=1, keepdims=True) + 1e-6)
        t = np.linspace(0, 1, len(q))
        wid = np.where(t < 0.5, w0 + (w1 - w0) * (t / 0.5), w1 + (w2 - w1) * ((t - 0.5) / 0.5)) * self.S * 0.5
        left = q + nrm * wid[:, None]
        right = q - nrm * wid[:, None]
        polyp = np.concatenate([left, right[::-1]])
        mm = np.zeros((self.H, self.W), np.uint8)
        cv2.fillPoly(mm, [np.round(polyp).astype(np.int32)], 1)
        mm = mm.astype(bool)
        if clip is not None:
            mm &= clip
        self.paint(mm, col, alpha)
        return mm

    def dots(self, pts, r, col, ink=1.2):
        for p in pts:
            e = self.ellipse(p[0], p[1], r, r)
            self.part(e, col, ink=ink, var=0.1, shadow_boost=0.3).auto(tuple(c * 0.6 for c in col), d=r * 0.8)\
                .hi(tuple(min(1, c * 1.45 + 0.08) for c in col), d=r * 0.55)

    # ---------------------------------------------------------------- finish
    def texture(self, seed=3, streak=0.03, grain=0.02):
        H, W = self.H, self.W
        rng = np.random.default_rng(seed)
        n = rng.standard_normal((H // 2, W // 2)).astype(np.float32)
        n1 = cv2.GaussianBlur(n, (0, 0), sigmaX=6, sigmaY=1.2)   # horizontal-ish brush drag
        M = cv2.getRotationMatrix2D((W / 4, H / 4), -35, 1.0)
        n1 = cv2.warpAffine(n1, M, (W // 2, H // 2), borderMode=cv2.BORDER_REFLECT)
        n1 = cv2.resize(n1, (W, H), interpolation=cv2.INTER_LINEAR)
        n1 /= (n1.std() + 1e-6)
        g = rng.standard_normal((H, W)).astype(np.float32)
        g = cv2.GaussianBlur(g, (0, 0), 0.8)
        g /= (g.std() + 1e-6)
        lf = (self._wn - 0.6)
        strength = np.zeros((H, W), np.float32)
        for k, v in self.tex_strength.items():
            strength[self.matte == k] = v
        strength = np.where(self.matte == 0, 0.0, np.where(strength == 0, 1.0, strength))
        f = 1.0 + strength * (streak * n1 + grain * g + 0.07 * lf)
        # leave pure ink untouched
        inkish = self.rgb.sum(2) < 0.3
        f[inkish] = 1.0
        self.rgb *= f[:, :, None]
        # painted hatching in the shadows of cloth/leather (broken, tapered diagonal strokes, denser where darker)
        hm = np.zeros((H, W), bool)
        for k in self.hatch_mats:
            hm |= self.matte == k
        dark = np.clip((0.05 - self.lam) / 0.6, 0, 1) * hm
        if dark.any():
            yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
            sp = 6.0 * self.S
            u = (xx * 0.5 + yy * 0.866) / sp
            seg = _noise(H, W, 9 * self.S, seed + 21) + 0.35 * _noise(H, W, 3 * self.S, seed + 22)
            fr = np.abs(u - np.round(u))
            thick = 0.06 + 0.16 * dark * np.clip(seg - 0.25, 0, 1)
            line = (fr < thick) & (seg > 0.55 - 0.25 * dark) & (dark > 0.02) & ~inkish
            a = (0.28 + 0.3 * dark)[line][:, None]
            self.rgb[line] = self.rgb[line] * (1 - a) + np.array(INK, np.float32) * a
        np.clip(self.rgb, 0, 1, out=self.rgb)

    def image(self):
        S = self.S
        pm = self.rgb * self.a[:, :, None]
        pm = cv2.resize(pm, (self.w, self.h), interpolation=cv2.INTER_AREA)
        a = cv2.resize(self.a, (self.w, self.h), interpolation=cv2.INTER_AREA)
        rgb = np.where(a[:, :, None] > 1e-4, pm / np.maximum(a[:, :, None], 1e-4), 0)
        out = np.dstack([np.clip(rgb, 0, 1), np.clip(a, 0, 1)])
        return Image.fromarray((out * 255 + 0.5).astype(np.uint8), 'RGBA')


def _mix(a, b, t):
    return tuple(float(x * (1 - t) + y * t) for x, y in zip(a, b))


SHADOW_HUE = (0.16, 0.11, 0.24)   # violet-black the deep shadows lean toward (BC: coloured, never grey)
BOUNCE = (0.95, 0.62, 0.42)       # warm reflected light in the shadow side


def derive(base, sh=None):
    """4-value ramp from a base (+ optional authored shadow): hi, base, sh, dp."""
    base = tuple(base)
    sh = tuple(sh) if sh is not None else _mix(tuple(c * 0.62 for c in base), SHADOW_HUE, 0.18)
    hi = tuple(min(1.0, c * 1.16 + 0.05) for c in _mix(base, (1.0, 0.93, 0.8), 0.12))
    dp = _mix(tuple(c * 0.62 for c in sh), SHADOW_HUE, 0.35)
    return hi, base, sh, dp


class Part:
    """A filled shape. Shading is volumetric: the shape's distance field is read as a pillow height (a painter's
    'form'), lit by the key, and quantised into hard cel bands (hi / base / shadow / deep) - with a soft core-shadow
    gradient inside the shadow band, warm reflected light at the far edge, painted speculars, and a noisy band edge
    so it reads brushed. Authored bands painted later keep that form gradient (they are not flat fills)."""

    def __init__(self, cv: Canvas, m, base=None):
        self.cv, self.m = cv, m
        self.base = tuple(base) if base is not None else None
        self._f = None

    # ---------------------------------------------------------------- form field
    def _field(self, R=None, dirv=None):
        cv, S = self.cv, self.cv.S
        ys, xs = np.nonzero(self.m)
        if len(xs) == 0:
            return None
        pad = 3
        y0, y1 = max(0, ys.min() - pad), min(cv.H, ys.max() + pad + 1)
        x0, x1 = max(0, xs.min() - pad), min(cv.W, xs.max() + pad + 1)
        sub = self.m[y0:y1, x0:x1]
        d = cv2.distanceTransform(sub.astype(np.uint8), cv2.DIST_L2, 5)
        if R is None:
            R = max(3.0, float(np.percentile(d[sub], 92)) / S * 0.9)
        Rp = max(2.0, R * S)
        t = np.clip(d / Rp, 0, 1)
        h = Rp * np.sqrt(np.clip(1 - (1 - t) ** 2, 0, 1))
        h = cv2.GaussianBlur(h, (0, 0), max(1.0, Rp * 0.12))
        gx = cv2.Sobel(h, cv2.CV_32F, 1, 0, ksize=3) / 8.0
        gy = cv2.Sobel(h, cv2.CV_32F, 0, 1, ksize=3) / 8.0
        k = cv.key if dirv is None else np.array(dirv, np.float32) / np.linalg.norm(dirv)
        L = np.array([k[0], k[1], cv.light_z], np.float32)
        L /= np.linalg.norm(L)
        nl = np.sqrt(gx * gx + gy * gy + 1.0)
        lam = (-gx * L[0] - gy * L[1] + L[2]) / nl
        lam0 = L[2]   # a face-on plane
        lam = lam + 0.10 * (cv._wn[y0:y1, x0:x1] - 0.6)          # brushed, irregular band edges
        edge = np.clip(1 - d / (Rp * 0.45), 0, 1)
        self._f = dict(box=(y0, y1, x0, x1), sub=sub, lam=lam, lam0=lam0, edge=edge, gx=gx, gy=gy, nl=nl, R=R)
        return self._f

    def _get(self):
        return self._f if self._f is not None else self._field()

    def _put(self, col_arr, sel, lamv=None):
        f = self._f
        y0, y1, x0, x1 = f["box"]
        reg = self.cv.rgb[y0:y1, x0:x1]
        reg[sel] = col_arr
        if lamv is not None:
            self.cv.lam[y0:y1, x0:x1][sel] = lamv

    # ---------------------------------------------------------------- shading
    def band(self, col, pts, soft=0):
        b = self.cv.poly(pts) & self.m
        if soft:
            b = self.cv.soften(b, soft) & self.m
        return self.mask_band(col, b)

    def mask_band(self, col, mm):
        f = self._get()
        if f is None:
            return self
        y0, y1, x0, x1 = f["box"]
        sel = (mm & self.m)[y0:y1, x0:x1]
        if not sel.any():
            return self
        g = 1.0 + 0.22 * (f["lam"][sel] - f["lam0"])          # keep the form gradient inside the authored shape
        c = np.array(col, np.float32)[None, :] * g[:, None]
        self._put(np.clip(c, 0, 1), sel)
        # a band darker than base counts as shadow for hatching
        if self.base is not None and sum(col) < sum(self.base) * 0.85:
            self.cv.lam[y0:y1, x0:x1][sel] = np.minimum(self.cv.lam[y0:y1, x0:x1][sel], -0.1)
        return self

    def auto(self, col, d=14.0, dirv=None, soft=4, keep=None, ramp=None):
        """Full volumetric cel shading of the part; col = the authored shadow colour, d ~ depth of the shadow
        band (sets how round the shape is)."""
        f = self._field(R=max(3.0, d * 1.9), dirv=dirv)
        if f is None:
            return self
        base = self.base if self.base is not None else tuple(np.median(self.cv.rgb[self.m], 0))
        hi, base, sh, dp = ramp if ramp is not None else derive(base, col)
        lam, edge, sub = f["lam"], f["edge"], f["sub"]
        t_hi, t_mid, t_dp = f["lam0"] + 0.17, f["lam0"] - 0.24, f["lam0"] - 0.92
        sel = sub.copy()
        if keep is not None:
            y0, y1, x0, x1 = f["box"]
            sel &= keep[y0:y1, x0:x1]
        out = np.empty(lam.shape + (3,), np.float32)
        B, SH, DP, HI = (np.array(c, np.float32) for c in (base, sh, dp, hi))
        # base: gentle gradient across the lit plane
        gb = np.clip(1.0 + 0.10 * (lam - f["lam0"]), 0.9, 1.08)
        out[:] = B * gb[..., None]
        # highlight band (painted, hard edge), with a brighter specular core where it peaks
        mh = lam > t_hi
        out[mh] = HI * np.clip(1.0 + 0.10 * (lam[mh] - t_hi), 1.0, 1.06)[:, None]
        sp = lam > t_hi + 0.16
        out[sp] = np.minimum(1.0, HI * 1.08 + 0.04)
        # shadow band: hard terminator, darkest core just past it, lifting toward the edge (reflected light)
        ms = lam <= t_mid
        fsh = np.clip((t_mid - lam) / (t_mid - t_dp), 0, 1)
        core = np.exp(-((fsh - 0.28) / 0.22) ** 2)
        shc = SH[None, None, :] * (1.0 - 0.16 * core)[..., None]
        refl = (edge * np.clip(fsh * 1.6, 0, 1))[..., None] * 0.22
        shc = shc * (1 - refl) + np.array(BOUNCE, np.float32) * np.array(sh, np.float32) * 1.25 * refl
        out[ms] = shc[ms]
        md = lam <= t_dp
        out[md] = DP
        np.clip(out, 0, 1, out=out)
        lamv = np.where(ms, -0.1 - 0.6 * fsh, lam - f["lam0"] + 0.4)
        self._put(out[sel], sel, lamv[sel])
        return self

    def hi(self, col, d=8.0, dirv=None, soft=3):
        """Painted lit plane toward the key (hard edge, soft falloff inside)."""
        f = self._field(R=max(3.0, d * 2.2), dirv=dirv)
        if f is None:
            return self
        lam = f["lam"]
        sel = f["sub"] & (lam > f["lam0"] + 0.12)
        g = np.clip(1.0 + 0.12 * (lam[sel] - f["lam0"] - 0.12), 1.0, 1.08)
        self._put(np.clip(np.array(col, np.float32)[None, :] * g[:, None], 0, 1), sel)
        return self

    def rim(self, col, d=3.5, dirv=(1.0, -0.25), inset=1.2):
        """Coloured back-light: a thin, tapering, broken sliver only where the form turns to the rim light."""
        f = self._get()
        if f is None:
            return self
        k = np.array(dirv, np.float32) / np.linalg.norm(dirv)
        y0, y1, x0, x1 = f["box"]
        S = self.cv.S
        dist = cv2.distanceTransform(f["sub"].astype(np.uint8), cv2.DIST_L2, 3)
        gx, gy = cv2.Sobel(dist, cv2.CV_32F, 1, 0, ksize=3), cv2.Sobel(dist, cv2.CV_32F, 0, 1, ksize=3)
        gl = np.sqrt(gx * gx + gy * gy) + 1e-5
        facing = -(gx * k[0] + gy * k[1]) / gl            # +1: this edge faces the rim light
        wn = self.cv._wn[y0:y1, x0:x1]
        width = d * 0.62 * S * np.clip((facing - 0.35) / 0.5, 0, 1) * (0.7 + 0.6 * wn)
        sel = f["sub"] & (dist <= width) & (width > 0.8 * S)
        c = np.array(col, np.float32)
        reg = self.cv.rgb[y0:y1, x0:x1]
        reg[sel] = reg[sel] * 0.15 + c * 0.85
        return self

    def line(self, pts, w0, w1=None, w2=None, col=INK, clip=True):
        self.cv.stroke(pts, w0, w1, w2, col=col, clip=self.m if clip else None)
        return self
