"""Hand-paint Elias's albedo textures for the drawn-look 3-D model (Belmont's Curse method).

  py -3.12 paint_elias.py <mesh_npz_dir> <out_dir> [--only body,cloak] [--preview]

Every texture = flat palette colour + DESIGNED marks computed in 3-D (so they flow across UV seams):
  * painted fold shadows/highlights (pleat fans on cloak & skirts, creases at elbows/knees/belt),
  * ink lines (hems, cuffs, collar = open mesh edges; fold valleys; garment seams),
  * brush streaks along the weave + paper grain,
  * the face (brows, lid lines, nose, mouth, cheek/jaw shadow, stubble) drawn in a front projection and
    projected onto the head; one body texture per expression (neutral / anger / hurt).
No photos, no generated imagery. Colours come from elias_design.C (shared with the portraits + turnaround).
"""
import os, sys, argparse
import numpy as np
import cv2

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, "..", "..", "..", "portraits", "tools"))
from uvpaint import rasterise, dilate_fill, fbm3, vnoise3, boundary_edges, uv_seam_edges, texel_size_m  # noqa: E402


def hx(h):
    h = h.lstrip("#")
    return np.array([int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)], np.float32)


INK = hx("#1a1018")
# palette (matches elias_design.C / turnaround concept)
# FACE AGE ON HOLD (Jared may make Elias older, with a beard): YOUTH=False keeps the original weathered,
# stubbled face; YOUTH=True is the 16-year-old pass (no stubble, light brows, no fold lines, soft sockets).
YOUTH = True   # canon: demo = 1295 prologue, Elias 16, beardless (model_target_approved.png)

PAL = {
    "cloak": (hx("#33406a"), hx("#262f50"), hx("#181d33"), hx("#4c5f86")),
    "lining": (hx("#b8a684"), hx("#857356"), hx("#5e5040"), hx("#d6c7a2")),
    "tunic": (hx("#9a4128"), hx("#73301d"), hx("#4a1f15"), hx("#b04d2f")),
    "sleeve": (hx("#6f5a38"), hx("#544328"), hx("#3a2e1b"), hx("#8c774c")),
    "shirt": (hx("#7a482f"), hx("#5c3522"), hx("#3e2317"), hx("#965a3a")),
    "hose": (hx("#5a3524"), hx("#43271a"), hx("#2c1911"), hx("#734632")),
    "leather": (hx("#6e462e"), hx("#4e311f"), hx("#311e13"), hx("#8f5f3f")),
    "leather_lt": (hx("#7a5033"), hx("#56351f"), hx("#382213"), hx("#a3714a")),
    "metal": (hx("#a29a88"), hx("#6c6658"), hx("#45413a"), hx("#e0d9c4")),
    "wood": (hx("#8a6a44"), hx("#5e472d"), hx("#3d2e1d"), hx("#b08a5a")),
    "skin": (hx("#d9a07c"), hx("#b47657"), hx("#7e4c38"), hx("#ecbb95")),
    "hair": (hx("#4a2f1e"), hx("#33201a"), hx("#1f140f"), hx("#7a5638")),
    "garter": (hx("#6b2c25"), hx("#4a1d19"), hx("#301210"), hx("#8e4234")),
    "mail": (hx("#8a8a86"), hx("#5a5a58"), hx("#383838"), hx("#c8c8c0")),
    "gambeson": (hx("#b9a27a"), hx("#8a7656"), hx("#5e4f3a"), hx("#d8c49a")),
    "surcoat": (hx("#d8d0bc"), hx("#a89f8a"), hx("#7a725f"), hx("#f0ead8")),
    "red": (hx("#8e2a22"), hx("#661c17"), hx("#40110e"), hx("#b54232")),
    "bead": (hx("#8f6a3e"), hx("#64482a"), hx("#3e2c18"), hx("#b88c56")),
}
# object -> (palette, pattern, resolution)
OBJ = {
    "elias_cloak": ("cloak", "cloak", 2048), "elias_cloak_armoured": ("cloak", "cloak", 2048),
    "elias_hood": ("cloak", "hood", 1024),
    "elias_tunic": ("tunic", "tunic", 1024), "elias_tunic_surcoated": ("tunic", "tunic", 1024),
    "elias_tunic_skirt": ("tunic", "skirt", 1024), "elias_tunic_skirt_surcoated": ("tunic", "skirt", 512),
    "elias_shirt": ("shirt", "plain", 256), "elias_shirt_tunic": ("shirt", "plain", 256),
    "elias_hose": ("hose", "hose", 1024),
    "elias_garter_l": ("leather", "strap", 256), "elias_garter_r": ("leather", "strap", 256),
    "elias_shoes": ("leather", "leather", 512), "elias_boots": ("leather", "leather", 1024),
    "elias_belt": ("leather", "strap", 512), "elias_swordbelt_tunic": ("leather", "strap", 512),
    "elias_swordbelt_armour": ("leather", "strap", 512), "elias_satchel_strap": ("leather_lt", "strap", 512),
    "elias_purse": ("leather_lt", "leather", 512), "elias_satchel": ("leather_lt", "scrip", 512),
    "elias_scabbard": ("leather", "leather", 512), "elias_gloves": ("leather_lt", "leather", 1024),
    "elias_paternoster": ("bead", "beads", 256), "elias_badge": ("metal", "metal", 256),
    "elias_cross": ("red", "plain", 128), "elias_surcoat_cross": ("red", "plain", 128),
    "elias_penitent_cord": ("lining", "strap", 256),
    "elias_penitent_tunic": ("lining", "tunic", 1024), "elias_penitent_skirt": ("lining", "skirt", 1024),
    "elias_gambeson": ("gambeson", "quilt", 1024), "elias_gambeson_surcoated": ("gambeson", "quilt", 1024),
    "elias_gambeson_mailed": ("gambeson", "quilt", 512), "elias_gambeson_skirt": ("gambeson", "quilt", 512),
    "elias_gambeson_skirt_mailed": ("gambeson", "quilt", 512),
    "elias_mail": ("mail", "mail", 1024), "elias_mail_surcoated": ("mail", "mail", 1024),
    "elias_mail_skirt": ("mail", "mail", 512),
    "elias_surcoat": ("surcoat", "skirt", 1024), "elias_surcoat_skirt": ("surcoat", "skirt", 1024),
    "elias_coif": ("mail", "mail", 512),
    "elias_hair": ("hair", "hair", 512), "elias_hair_unkempt": ("hair", "hair", 512),
    "elias_eyebrows": ("hair", "plain", 64), "elias_stubble": ("hair", "plain", 64),
    "elias_eyes": ("skin", "eyes", 512),
    "elias_body": ("skin", "skin", 2048),
}

ss = lambda a, b, x: np.clip((x - a) / (b - a + 1e-9), 0, 1) ** 2 * (3 - 2 * np.clip((x - a) / (b - a + 1e-9), 0, 1))


class Painter:
    def __init__(self, name, d, res):
        self.name = name
        self.res = res
        self.tri_uv, self.tri_co, self.tri_n = d["tri_uv"], d["tri_co"], d["tri_n"]
        self.P, self.N, self.M, self.T = rasterise(self.tri_uv, self.tri_co, self.tri_n, res)
        self.ts = max(texel_size_m(self.P, self.M), 1e-5)
        self.img = np.zeros((res, res, 3), np.float32)
        self.dn = max(1, res // 512)            # noise is evaluated at <=512^2 then upsampled (it is smooth)
        self.Ph = cv2.resize(self.P, (res // self.dn, res // self.dn), interpolation=cv2.INTER_NEAREST)
        self._nc = {}

    def noise(self, scale, oct=3, seed=0):
        key = (tuple(np.atleast_1d(scale).tolist()), oct, seed)
        if key not in self._nc:
            n = fbm3(self.Ph * np.array(scale, np.float32), oct, seed).astype(np.float32)
            self._nc[key] = cv2.resize(n, (self.res, self.res), interpolation=cv2.INTER_LINEAR) if self.dn > 1 else n
        return self._nc[key]

    def mm(self, v):
        """millimetres -> texels"""
        return v / 1000.0 / self.ts

    def fill(self, col):
        self.img[self.M] = col

    def lay(self, mask_f, col, alpha=1.0):
        """Paint a colour through a soft 0..1 mask (as a flat cel shape)."""
        a = np.clip(mask_f, 0, 1)[..., None] * alpha * self.M[..., None]
        self.img = self.img * (1 - a) + col * a

    def brushy(self, field, thr, edge_mm=1.2, noise_amp=0.18, seed=1, scale=(40, 40, 12)):
        """Threshold a field with a painted, slightly ragged edge (dry brush)."""
        n = self.noise(scale, 3, seed) - 0.5
        e = max(edge_mm / 1000.0, 1e-4) * 40
        return ss(thr - e, thr + e, field + n * noise_amp)

    def ink_edges(self, edges, w_mm, col=INK, jitter=0.35, seed=4):
        """Draw ink along UV edges (list of (uvA,uvB,...)) with brush-like width variation."""
        res = self.res
        lay = np.zeros((res, res), np.float32)
        rng = np.random.default_rng(seed)
        w = max(self.mm(w_mm), 1.0)
        for e in edges:
            a, b = e[0], e[1]
            pa = (a[0] * res - 0.5, (1 - a[1]) * res - 0.5)
            pb = (b[0] * res - 0.5, (1 - b[1]) * res - 0.5)
            ww = max(1, int(round(w * (1 + jitter * (rng.random() - 0.5) * 2))))
            cv2.line(lay, (int(pa[0] * 16), int(pa[1] * 16)), (int(pb[0] * 16), int(pb[1] * 16)), 1.0, ww,
                     cv2.LINE_AA, shift=4)
        self.lay(lay, col)

    def ink_field(self, dist_field, w_mm, taper=None, col=INK, alpha=1.0):
        """Ink where |field| (in metres-ish units of the field) < width; taper multiplies width (0..1)."""
        w = w_mm / 1000.0
        if taper is not None:
            w = w * taper
        a = 1 - ss(w * 0.55, w, np.abs(dist_field))
        self.lay(a * (w > 1e-5), col, alpha)

    def streaks(self, amt=0.06, scale=(90, 90, 9), seed=11):
        n = self.noise(scale, 3, seed) - 0.5
        self.img *= (1 + n[..., None] * amt * 2)

    def grain(self, amt=0.025, seed=2):
        rng = np.random.default_rng(seed)
        g = cv2.GaussianBlur(rng.standard_normal((self.res, self.res)).astype(np.float32), (0, 0), 0.8)
        self.img *= (1 + g[..., None] * amt)

    def boundary(self):
        return boundary_edges(self.tri_co, self.tri_uv)

    def seams(self):
        return uv_seam_edges(self.tri_co, self.tri_uv)

    def save(self, path):
        out = dilate_fill(self.img, self.M, 10)
        out = np.clip(out, 0, 1)
        bgr = (out[..., ::-1] * 255 + 0.5).astype(np.uint8)
        cv2.imwrite(path, bgr)


# ------------------------------------------------------------------ pattern painters
def p_pleats(pt, pal, axis=(0.0, 0.03), k=11, z_top=1.45, z_bot=0.35, fan=1.0, ink_mm=5.0, seed=0, hi=True):
    base, sh, dp, li = pal
    P = pt.P
    th = np.arctan2(P[..., 0] - axis[0], -(P[..., 1] - axis[1]))   # 0 = front
    t = np.clip((z_top - P[..., 2]) / (z_top - z_bot), 0, 1)          # 0 at top, 1 at hem
    warp = (pt.noise([4, 4, 2.0], 2, seed + 3) - 0.5) * 4.0
    ph = th * k * (0.75 + 0.5 * t * fan) + warp
    s = np.sin(ph)
    # broad painted fold shadow (wider toward the hem), deep core, crest highlight
    pt.lay(pt.brushy(-s, 0.25 - 0.35 * t, seed=seed + 1), sh)
    pt.lay(pt.brushy(-s, 0.80 - 0.18 * t, seed=seed + 2) * ss(0.15, 0.5, t), dp)
    if hi:
        pt.lay(pt.brushy(s, 0.86 - 0.1 * t, seed=seed + 5) * ss(0.05, 0.4, t) * (1 - ss(0.7, 1.0, t) * 0.5), li, 0.9)
    # ink in the fold valley: s = -1  -> distance proxy via phase
    valley = np.abs(((ph + np.pi / 2) / (2 * np.pi)) % 1.0 - 0.5)   # 0 at the valley... re-centre
    dist = (0.5 - valley)      # 0 at valley
    # convert phase distance to metres using local circumference / k
    r = np.hypot(P[..., 0] - axis[0], P[..., 1] - axis[1]) + 0.05
    dist_m = dist * (2 * np.pi * r / (k * (0.75 + 0.5 * t * fan)))
    taper = ss(0.12, 0.75, t) * (0.6 + 0.8 * pt.noise([3, 3, 9], 2, seed + 9))
    pt.ink_field(dist_m, ink_mm, taper)


def worn_hem(pt, pal, z_hem, band=0.05, seed=0):
    """Worn, slightly frayed hem: dirt-dark band + broken light edge (wool rubbed pale) + ink."""
    P = pt.P
    d = P[..., 2] - z_hem
    pt.lay(pt.brushy(-d, -band, seed=seed + 1, noise_amp=0.5), pal[2], 0.55)
    pt.lay(pt.brushy(-d, -0.012, seed=seed + 2, noise_amp=0.6) * (pt.noise([90, 90, 90], 2, seed + 3) > 0.45), pal[3], 0.5)


def paint_cloak(pt, pal):
    pt.fill(pal[0])
    pt.streaks(0.07, (70, 70, 6))
    # heavy wool: fewer, deeper folds; big shadow masses, crisp ink in every valley
    p_pleats(pt, pal, axis=(0.0, 0.05), k=4, z_top=1.40, z_bot=0.36, fan=1.0, ink_mm=3.0, seed=10, hi=False)
    P, N = pt.P, pt.N
    # shoulder/collar mass shadow under the hood roll, back-side shadow plane
    pt.lay(pt.brushy(P[..., 2] - 1.36, 0.0, seed=21) * (P[..., 1] > -0.05), pal[1], 0.8)
    pt.lay(pt.brushy(-N[..., 0] * 0.8 + N[..., 1] * 0.2, 0.55, seed=22), pal[1], 0.75)   # side away from key
    # shoulder highlight shelf (light from upper left)
    pt.lay(pt.brushy(N[..., 2] * 0.9 + N[..., 0] * 0.3, 0.55, seed=23) * ss(1.25, 1.35, P[..., 2]), pal[3], 0.8)
    worn_hem(pt, pal, float(np.percentile(P[..., 2][pt.M], 1)), seed=24)
    pt.ink_edges(pt.boundary(), 9.0)          # dark ink hem (target)
    pt.grain()


def paint_hood(pt, pal):
    pt.fill(pal[0])
    pt.streaks(0.07, (70, 70, 20))
    P = pt.P
    s = np.sin(np.arctan2(P[..., 0], P[..., 1]) * 7 + (pt.noise(9, 2, 3) - .5) * 3)
    pt.lay(pt.brushy(-s, 0.35, seed=4), pal[1])
    pt.lay(pt.brushy(-s, 0.85, seed=5), pal[2], 0.8)
    pt.lay(pt.brushy(s, 0.85, seed=6), pal[3], 0.8)
    pt.ink_edges(pt.boundary(), 6.0)
    pt.grain()


def paint_tunic(pt, pal):
    base, sh, dp, li = pal
    pt.fill(base)
    pt.streaks(0.06, (80, 80, 10))
    P, N = pt.P, pt.N
    ax = np.abs(P[..., 0])
    sleeve = ss(0.17, 0.22, ax)
    # torso: drape folds from chest to belt (diagonal from armpits), shadow pooling above the belt
    s = np.sin(P[..., 0] * 60 + (P[..., 2] - 1.0) * 25 * np.sign(P[..., 0]) + (pt.noise(8, 2, 7) - .5) * 3)
    blouse = ss(1.12, 0.98, P[..., 2]) * (1 - sleeve)
    pt.lay(pt.brushy(-s, 0.35, seed=31) * blouse, sh)
    pt.ink_field((np.arcsin(np.clip(-s, -1, 1)) - np.pi / 2) / 60, 3.0, blouse * 0.9)
    # sleeves: ring creases at the elbow and wrist, shadow on the underside
    elbow = 1 - ss(0.0, 0.05, np.abs(ax - 0.42))
    ring = np.sin(ax * 260 + (pt.noise(30, 2, 9) - .5) * 4)
    under = ss(0.1, -0.4, N[..., 2])
    pt.lay(pt.brushy(under, 0.5, seed=33) * sleeve, sh)
    pt.lay(pt.brushy(-ring, 0.55, seed=34) * elbow * sleeve, sh)
    pt.ink_field((np.arcsin(np.clip(-ring, -1, 1)) - np.pi / 2) / 260, 2.5, elbow * sleeve)
    # armpit + side shadow
    side = ss(0.4, 0.9, np.abs(N[..., 0])) * (1 - sleeve)
    pt.lay(pt.brushy(side, 0.5, seed=35), sh, 0.85)
    # chest highlight (lit planes facing up/front)
    pt.lay(pt.brushy(-N[..., 1] * 0.6 + N[..., 2] * 0.8, 0.55, seed=36) * (1 - sleeve), li, 0.7)
    # belt gathers: short vertical folds bunched above the belt (z~1.0), ink ticks at each gather
    g = np.sin(np.arctan2(P[..., 0], -P[..., 1]) * 22 + (pt.noise(12, 2, 37) - .5) * 2.5)
    gath = (1 - ss(1.02, 1.09, P[..., 2])) * (1 - sleeve)
    pt.lay(pt.brushy(-g, 0.2, seed=38) * gath, sh)
    pt.lay(pt.brushy(-g, 0.85, seed=39) * gath * ss(1.06, 1.0, P[..., 2]), dp, 0.9)
    pt.ink_field((np.arcsin(np.clip(-g, -1, 1)) - np.pi / 2) / 22 * 0.2, 2.4, gath * ss(1.075, 1.0, P[..., 2]))
    pt.lay(pt.brushy(g, 0.8, seed=40) * gath, li, 0.6)
    # forearms: olive-brown under-sleeves (bible) - recolour the painted red shading so folds/creases carry over
    fore = ss(0.27, 0.30, ax)[..., None] * pt.M[..., None]
    pt.img = pt.img * (1 - fore) + pt.img * (PAL["sleeve"][0] / base) * fore
    # cuff wear: rubbed-pale band + frayed ink at the wrists
    amax = float(np.percentile(ax[pt.M], 99.5))
    cuff = ss(amax - 0.045, amax - 0.03, ax)
    pt.lay(cuff * (pt.noise([120, 120, 120], 2, 41) > 0.42), li, 0.55)
    pt.ink_field(ax - (amax - 0.035), 1.6)   # cuff turn-back line
    pt.ink_edges(pt.boundary(), 4.5)
    pt.grain()


def paint_skirt(pt, pal):
    pt.fill(pal[0])
    pt.streaks(0.06, (80, 80, 8))
    z = pt.P[..., 2]
    zt, zb = float(np.percentile(z[pt.M], 98)), float(np.percentile(z[pt.M], 2))
    p_pleats(pt, pal, axis=(0.0, -0.02), k=6, z_top=zt + 0.02, z_bot=zb, fan=0.8, ink_mm=4.5, seed=40, hi=False)
    # riding slits front and back: dark gap shape + ink edges, from the hem up ~40 %
    P = pt.P
    th = np.arctan2(P[..., 0], -P[..., 1])
    t = np.clip((zt - P[..., 2]) / (zt - zb), 0, 1)
    for c in (0.0, np.pi):
        dth = np.abs((th - c + np.pi) % (2 * np.pi) - np.pi)
        up = ss(0.55, 0.62, t)
        gap = (1 - ss(0.025, 0.035, dth + (1 - t) * 0.03)) * up
        pt.lay(gap, pal[2])
        r = np.hypot(P[..., 0], P[..., 1] + 0.02)
        pt.ink_field(dth * r - 0.008 * t, 2.6, up)
    worn_hem(pt, pal, zb, band=0.035, seed=44)
    pt.ink_edges(pt.boundary(), 5.0)
    pt.grain()


def mason_mark(pt, centre, size=0.028, col=None):
    """Tomas's stonemason's mark (a simple incised banner-and-cross shape), tooled into Elias's scrip flap.
    Projected along +X onto the outer face. Identity accent: period masons signed blocks with such marks."""
    P, N = pt.P, pt.N
    u = (P[..., 1] - centre[0]) / size
    v = (P[..., 2] - centre[1]) / size
    face = ss(0.3, 0.6, N[..., 0])
    seg = lambda a, b, w=0.11: (np.minimum(np.hypot(u - a[0] - np.clip(((u - a[0]) * (b[0] - a[0]) + (v - a[1]) * (b[1] - a[1])) /
                                ((b[0] - a[0]) ** 2 + (b[1] - a[1]) ** 2), 0, 1) * (b[0] - a[0]),
                                v - a[1] - np.clip(((u - a[0]) * (b[0] - a[0]) + (v - a[1]) * (b[1] - a[1])) /
                                ((b[0] - a[0]) ** 2 + (b[1] - a[1]) ** 2), 0, 1) * (b[1] - a[1])), 9) < w)
    m = seg((0, -1), (0, 1)) | seg((-0.5, 0.45), (0.5, 0.45)) | seg((0, 1), (0.6, 0.7)) | seg((0.6, 0.7), (0, 0.45)) \
        | seg((-0.45, -1), (0.45, -1))
    pt.lay(m.astype(np.float32) * face, col if col is not None else INK, 0.85)


def paint_scrip(pt, pal):
    paint_leather(pt, pal)
    mason_mark(pt, (-0.01, 0.83))


def paint_hose(pt, pal):
    base, sh, dp, li = pal
    pt.fill(base)
    pt.streaks(0.05, (120, 120, 14))
    P, N = pt.P, pt.N
    # inner-leg + back shadow, knee creases, ankle bunching
    inner = ss(0.0, -0.6, N[..., 0] * np.sign(P[..., 0]))
    pt.lay(pt.brushy(inner, 0.5, seed=51), sh)
    back = ss(-0.1, 0.6, N[..., 1])
    pt.lay(pt.brushy(back, 0.5, seed=52), sh)
    knee = 1 - ss(0.0, 0.04, np.abs(P[..., 2] - 0.5))
    ring = np.sin(P[..., 2] * 300 + (pt.noise(40, 2, 5) - .5) * 4)
    pt.ink_field((np.arcsin(np.clip(-ring, -1, 1)) - np.pi / 2) / 300, 2.0, knee * back)
    ankle = 1 - ss(0.0, 0.05, np.abs(P[..., 2] - 0.13))
    pt.lay(pt.brushy(-ring, 0.5, seed=53) * ankle, sh)
    pt.lay(pt.brushy(-N[..., 1], 0.6, seed=54) * (1 - knee), li, 0.6)   # shin highlight
    pt.ink_edges(pt.boundary(), 3.0)
    pt.grain()


def paint_leather(pt, pal):
    base, sh, dp, li = pal
    pt.fill(base)
    P, N = pt.P, pt.N
    pt.streaks(0.10, (160, 160, 160))
    scuff = pt.noise(120, 3, 61)
    pt.lay(pt.brushy(scuff, 0.62, seed=62), li, 0.45)
    pt.lay(pt.brushy(-scuff, -0.38, seed=63), sh, 0.6)
    pt.lay(pt.brushy(-N[..., 2], 0.4, seed=64), dp, 0.6)   # underside dark
    pt.lay(pt.brushy(N[..., 2] - 0.2 * N[..., 1], 0.55, seed=65), li, 0.6)  # top-plane sheen
    b = pt.boundary()
    pt.ink_edges(b, 2.5)
    pt.grain(0.03)


def paint_strap(pt, pal):
    pt.fill(pal[0])
    pt.streaks(0.08, (200, 200, 200))
    pt.lay(pt.brushy(-pt.N[..., 2], 0.3, seed=71), pal[1], 0.8)
    pt.ink_edges(pt.boundary(), 1.6)
    pt.grain()


def paint_plain(pt, pal):
    pt.fill(pal[0])
    pt.lay(pt.brushy(-pt.N[..., 2], 0.3, seed=81), pal[1], 0.7)
    pt.ink_edges(pt.boundary(), 1.5)


def paint_beads(pt, pal):
    pt.fill(pal[0])
    pt.lay(pt.brushy(pt.N[..., 2] - pt.N[..., 1] * 0.5, 0.6, seed=91), pal[3])
    pt.lay(pt.brushy(-pt.N[..., 2], 0.2, seed=92), pal[2])


def paint_metal(pt, pal):
    pt.fill(pal[1])
    pt.lay(pt.brushy(pt.N[..., 2] - pt.N[..., 1], 0.3, seed=95), pal[0])
    pt.lay(pt.brushy(pt.N[..., 2] - pt.N[..., 1], 0.95, seed=96), pal[3])
    pt.ink_edges(pt.boundary(), 1.2)


def paint_mail(pt, pal):
    pt.fill(pal[0])
    P = pt.P
    rings = np.sin(P[..., 0] * 900) * np.sin(P[..., 2] * 900 + np.sin(P[..., 0] * 450) * 2)
    pt.lay(pt.brushy(rings, 0.4, seed=97, noise_amp=0.05), pal[1], 0.7)
    pt.lay(pt.brushy(-pt.N[..., 2], 0.2, seed=98), pal[2], 0.8)
    pt.ink_edges(pt.boundary(), 3.0)


def paint_quilt(pt, pal):
    pt.fill(pal[0])
    P = pt.P
    q = np.sin(P[..., 2] * 160 + (pt.noise(20, 2, 99) - .5))
    pt.ink_field((np.arcsin(np.clip(q, -1, 1)) - np.pi / 2) / 160, 2.2, alpha=0.8)
    pt.lay(pt.brushy(-q, 0.3, seed=100), pal[1], 0.8)
    pt.ink_edges(pt.boundary(), 4.0)
    pt.grain()


def paint_hair(pt, pal):
    """Hair cards tile UV: paint a flat dark mass with one broad cool sheen band (BC hair reads as a shape)."""
    res = pt.res
    base, sh, dp, li = pal
    yy, xx = np.mgrid[0:res, 0:res].astype(np.float32) / res
    img = np.zeros((res, res, 3), np.float32) + base
    clump = np.sin(xx * 2 * np.pi * 3 + np.sin(yy * 2 * np.pi) * 0.6)
    a = ss(0.55, 0.65, -clump)[..., None]
    img = img * (1 - a) + sh * a
    a = (ss(0.7, 0.8, clump) * ss(0.3, 0.4, yy) * (1 - ss(0.55, 0.65, yy)))[..., None] * 0.7
    img = img * (1 - a) + li * a
    pt.img = img
    pt.M[:] = True



# ------------------------------------------------------------------ painted face from the approved target
# BC faces are painted, not shaded: the approved target face (docs/character-bible/elias/model_target_approved.png)
# is frontalised (its near, lit half mirrored about the nose line - the drawing is a 3/4 view) and projected onto
# the head front and the eyeballs through world (x, z). Landmarks (target px): eyes (488,108)/(537,110), nose
# bridge x 512, mouth y 154; model: eyes x +-0.0325 z 1.5992, mouth z 1.513.
PROJECT_TARGET = True
_TGT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../../../../docs/character-bible/elias/model_target_approved.png"))
T_MID, T_EYE_X, T_EYE_Y, T_MOUTH_Y = 512.0, 488.0, 108.5, 154.0
M_EYE_X, M_EYE_Z, M_MOUTH_Z = 0.0325, 1.5992, 1.513
_tgt_cache = {}


def target_face(P):
    """(rgb, ok) sampled from the frontalised target for world points P (..., 3)."""
    if "img" not in _tgt_cache:
        im = cv2.imread(_TGT, cv2.IMREAD_COLOR)[..., ::-1].astype(np.float32) / 255.0
        _tgt_cache["img"] = np.ascontiguousarray(im)
    im = _tgt_cache["img"]
    sx = (T_MID - T_EYE_X) / M_EYE_X               # px per metre, horizontal
    sz = (T_MOUTH_Y - T_EYE_Y) / (M_EYE_Z - M_MOUTH_Z)
    mx = (T_MID - np.abs(P[..., 0]) * sx).astype(np.float32)
    # piecewise vertical map: hairline, brow, eye, mouth, chin of the drawing onto the head's own features
    my = np.interp(-P[..., 2], [-1.70, -1.645, -1.6125, -M_EYE_Z, -1.541, -M_MOUTH_Z, -1.474, -1.40],
                   [8.0, 62.0, 95.0, T_EYE_Y, 134.0, T_MOUTH_Y, 187.0, 260.0]).astype(np.float32)
    del sz
    rgb = cv2.remap(im, mx, my, cv2.INTER_CUBIC, borderMode=cv2.BORDER_REPLICATE)
    return np.clip(rgb, 0, 1)


def face_oval(P):
    """soft mask over the painted features: brows to chin, cheek to cheek"""
    d = (P[..., 0] / 0.060) ** 2 + ((P[..., 2] - 1.560) / np.where(P[..., 2] > 1.560, 0.080, 0.075)) ** 2
    return np.clip((1.0 - d) / 0.25, 0.0, 1.0)


def project_face(pt, front):
    rgb = target_face(pt.P)
    # colour-match the drawing's cheek to this skin base so the oval edge disappears
    cheek = target_face(np.array([[[0.045, -0.1, 1.570]]], np.float32))[0, 0]
    base = pt.img[(front > 0.9)].mean(axis=0) if (front > 0.9).any() else cheek
    rgb = np.clip(rgb * (base / np.maximum(cheek, 1e-3)) ** 0.6, 0, 1)
    a = (face_oval(pt.P) * front)[..., None]
    pt.img = pt.img * (1 - a) + rgb * a

def paint_eyes(pt, pal, look=(0.0, 0.0)):
    """Eyeballs: warm white, big dark iris facing forward (-Y), pupil, lid shadow across the top."""
    P = pt.P
    white = hx("#e9dccb")
    pt.fill(white)
    if PROJECT_TARGET:   # the eyeballs carry the drawing's painted iris, catchlight and lid ink
        front = (P[..., 1] < -0.14).astype(np.float32)
        a_ = front[..., None]
        rgb = target_face(P)
        lum = rgb.mean(-1, keepdims=True)
        # only the drawing's iris/pupil lands on the eyeball; its lid ink + shadow stay on the skin, otherwise the
        # two stack into "sunglasses" at gameplay size (ortho review)
        iris = np.clip((0.30 - lum) / 0.08, 0, 1)
        rgb = white * (1 - iris) + rgb * iris
        pt.img = pt.img * (1 - a_) + rgb * a_
        return
    for sg in (-1, 1):
        c = np.array([sg * 0.0325 + look[0], 1.5992 + look[1]], np.float32)
        side = (P[..., 0] * sg > 0)
        front = P[..., 1] < -0.146
        d = np.hypot(P[..., 0] - c[0], P[..., 2] - c[1])
        iris = (d < 0.0068) & side & front
        pt.lay(iris.astype(np.float32), hx("#4b3a2c"))
        pt.lay(((d < 0.0068) & (d > 0.0052) & side & front).astype(np.float32), hx("#2a1d17"))
        pt.lay(((d < 0.0030) & side & front).astype(np.float32), hx("#0c0809"))
        hl = np.hypot(P[..., 0] - c[0] - 0.002 * -sg, P[..., 2] - c[1] - 0.0025) < 0.0012
        pt.lay((hl & side & front).astype(np.float32), hx("#f6efe3"))
    pt.lay((P[..., 2] > 1.6020).astype(np.float32), hx("#b07560"))   # upper lid covers the top of the ball (hooded)
    pt.lay(((P[..., 2] > 1.6002) & (P[..., 2] <= 1.6020)).astype(np.float32), INK)   # lid ink line
    pt.lay((P[..., 2] < 1.5915).astype(np.float32), hx("#c78f72"))   # lower lid


# ------------------------------------------------------------------ face (front projection)
FX0, FZ0, FPX = -0.105, 1.745, 4000.0     # canvas origin (x left, z top) and px per metre
FW, FH = int(0.21 * FPX), int(0.33 * FPX)


def fpt(x, z):
    return ((x - FX0) * FPX, (FZ0 - z) * FPX)


def _cr(pts, n=12):
    pts = [np.array(p, np.float32) for p in pts]
    if len(pts) < 3:
        return np.array([pts[0] + (pts[-1] - pts[0]) * t for t in np.linspace(0, 1, n)])
    ext = [2 * pts[0] - pts[1]] + pts + [2 * pts[-1] - pts[-2]]
    out = []
    for i in range(1, len(ext) - 2):
        p0, p1, p2, p3 = ext[i - 1], ext[i], ext[i + 1], ext[i + 2]
        for t in np.linspace(0, 1, n, endpoint=False):
            out.append(0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t +
                              (-p0 + 3 * p1 - 3 * p2 + p3) * t ** 3))
    out.append(pts[-1])
    return np.array(out)


def fstroke(lay, pts_m, w0, w1, w2, val=1.0):
    """Tapered brush stroke in face canvas; pts in (x,z) metres; widths in mm at start/middle/end."""
    q = _cr([fpt(*p) for p in pts_m], 14)
    n = len(q)
    for i, (x, y) in enumerate(q):
        t = i / max(n - 1, 1)
        w = (w0 + (w1 - w0) * t * 2) if t < 0.5 else (w1 + (w2 - w1) * (t - 0.5) * 2)
        r = max(w / 1000.0 * FPX * 0.5, 0.6)
        cv2.circle(lay, (int(x * 8), int(y * 8)), int(r * 8), val, -1, cv2.LINE_AA, shift=3)


def fshape(lay, pts_m, val=1.0, blur=1.5):
    q = _cr([fpt(*p) for p in pts_m] + [fpt(*pts_m[0])], 10)
    cv2.fillPoly(lay, [np.round(q * 8).astype(np.int32)], val, cv2.LINE_AA, shift=3)
    if blur:
        lay[:] = np.maximum(lay, cv2.GaussianBlur(lay, (0, 0), blur) * 0)


FACE_EXPR = {
    #          brow inner dz, brow outer dz, lid (upper) drop, mouth corners dz, mouth open, wrinkle
    "neutral": dict(bi=0.000, bo=0.000, lid=0.0, mc=0.000, mo=0.0, knit=0.0),
    "anger":   dict(bi=-0.006, bo=0.003, lid=0.0015, mc=-0.003, mo=0.004, knit=1.0),
    "hurt":    dict(bi=0.004, bo=-0.003, lid=0.003, mc=-0.004, mo=0.003, knit=0.6),
}


def draw_face(expr="neutral"):
    """Return (ink, shadow, blush, stubble, lip) masks in the front canvas."""
    e = FACE_EXPR[expr]
    ink = np.zeros((FH, FW), np.float32)
    shd = np.zeros_like(ink)
    stb = np.zeros_like(ink)
    lip = np.zeros_like(ink)
    for sg in (-1, 1):
        ex = sg * 0.0325
        # brows: heavy, low and straight (determined); inner end lower/knit in anger
        bi, bo = 1.6130 + e["bi"], 1.6150 + e["bo"]
        fstroke(ink, [(sg * 0.011, bi - 0.0015), (sg * 0.026, bi + 0.0015), (sg * 0.044, bo + 0.0005), (sg * 0.057, bo - 0.0035)],
                *((7.5, 7.0, 2.5) if YOUTH else (11.0, 10.5, 3.5)))
        # upper lid: heavy, nearly straight ink (narrowed, steady gaze); lower lid: short thin line
        lz = 1.6050 - e["lid"]
        fstroke(ink, [(ex - sg * 0.0165, 1.6000), (ex - sg * 0.008, lz), (ex + sg * 0.006, lz),
                      (ex + sg * 0.0165, 1.6010)], 2.6, 4.6, 2.0)
        fstroke(ink, [(ex - sg * 0.008, 1.5935), (ex + sg * 0.004, 1.5925), (ex + sg * 0.012, 1.5940)], 0.4, 1.0, 0.3, 0.6)
        # lid crease + eye-socket shadow under the brow
        fstroke(ink, [(ex - sg * 0.010, 1.6115 - e["lid"] * 0.5), (ex + sg * 0.012, 1.6125)], 0.3, 0.9, 0.3, 0.6)
        fshape(shd, [(sg * 0.014, 1.612), (sg * 0.03, 1.6155), (sg * 0.05, 1.612), (sg * 0.052, 1.602), (sg * 0.048, 1.598),
                     (sg * 0.02, 1.604)])
        # cheekbone: one crisp ink accent under the bone instead of a painted plane (planes fought the cel light
        # and read as blotches in game); the shader supplies the light/shadow bands
        fstroke(ink, [(sg * 0.050, 1.566), (sg * 0.058, 1.556), (sg * 0.062, 1.544)], 0.3, 1.0 if YOUTH else 1.1, 0.3,
                0.25 if YOUTH else 0.55)
        # nasolabial fold
        if YOUTH and e["knit"] > 0:   # youthful: the fold only appears when the face is strained
            fstroke(ink, [(sg * 0.017, 1.545), (sg * 0.023, 1.534), (sg * 0.024, 1.526)], 0.3, 1.2 * e["knit"], 0.3,
                    0.5 * e["knit"])
        elif not YOUTH:
            fstroke(ink, [(sg * 0.017, 1.545), (sg * 0.023, 1.534), (sg * 0.024, 1.526)], 0.3, 1.2 + e["knit"] * 1.2, 0.3,
                    0.45 + 0.4 * e["knit"])
    # brow-ridge: shadow tucked just under each brow (masculine, BC-style), not a forehead band
    for sg in (-1, 1):
        fshape(shd, [(sg * 0.010, 1.6085), (sg * 0.03, 1.6125), (sg * 0.052, 1.6115), (sg * 0.05, 1.6065),
                     (sg * 0.03, 1.6075), (sg * 0.012, 1.6045)])
    # nose: bridge shadow on screen-right side, tip + nostrils
    fshape(shd, [(0.006, 1.600), (0.012, 1.598), (0.014, 1.552), (0.008, 1.542), (0.004, 1.556)])
    fstroke(ink, [(0.009, 1.578), (0.011, 1.556), (0.007, 1.541)], 0.4, 1.4, 0.6, 0.8)
    fstroke(ink, [(-0.013, 1.545), (-0.006, 1.538), (0.0, 1.5405), (0.006, 1.538), (0.013, 1.545)], 0.6, 2.0, 0.6)
    # knit wrinkles between the brows (anger/hurt)
    if e["knit"] > 0:
        for sg in (-1, 1):
            fstroke(ink, [(sg * 0.004, 1.612), (sg * 0.006, 1.620)], 0.4, 1.2 * e["knit"], 0.3, 0.8)
    # mouth: strong upper-lip line, corners, lower-lip shadow; open = dark interior shape
    mc, mo = e["mc"], e["mo"]
    if mo > 0:
        fshape(ink, [(-0.018, 1.513 + mc), (0, 1.5165), (0.018, 1.513 + mc), (0.01, 1.513 - mo), (-0.01, 1.513 - mo)])
        fstroke(lip, [(-0.012, 1.5135), (0.012, 1.5135)], 1.0, 1.6, 1.0, 0.8)   # teeth hint
    fstroke(ink, [(-0.021, 1.5120 + mc), (-0.01, 1.5135), (0.0, 1.5130), (0.01, 1.5135), (0.021, 1.5120 + mc)],
            0.8, 3.0, 0.8)
    fstroke(ink, [(-0.007, 1.5030 - mo), (0.007, 1.5030 - mo)], 0.3, 1.0, 0.3, 0.5)
    fshape(lip, [(-0.011, 1.5095 - mo), (0.011, 1.5095 - mo), (0.007, 1.5045 - mo), (-0.007, 1.5045 - mo)])
    # chin cleft shadow + jaw shadow under the chin
    if not YOUTH:
        fstroke(ink, [(-0.006, 1.484), (0.0, 1.481), (0.006, 1.484)], 0.3, 1.2, 0.3, 0.6)
    fshape(shd, [(-0.06, 1.505), (-0.03, 1.47), (0.03, 1.47), (0.06, 1.505), (0.075, 1.53), (0.074, 1.47), (-0.074, 1.47),
                 (-0.075, 1.53)])
    # stubble field (jaw line + chin, not the cheeks): crisp-edged so it reads as a painted shape, not a smear
    fshape(stb, [(-0.074, 1.565), (-0.058, 1.540), (-0.030, 1.508), (-0.024, 1.522), (-0.012, 1.528), (0.0, 1.5265),
                 (0.012, 1.528), (0.024, 1.522), (0.030, 1.508), (0.058, 1.540), (0.074, 1.565), (0.078, 1.50),
                 (0.03, 1.462), (-0.03, 1.462), (-0.078, 1.50)])
    # keep the lips themselves clear of the beard
    fshape(stb, [(-0.019, 1.5145), (0.019, 1.5145), (0.010, 1.5035), (-0.010, 1.5035)], 0.0)
    shd[:] = cv2.GaussianBlur(np.clip(shd, 0, 1), (0, 0), 1.2)
    stb[:] = cv2.GaussianBlur(np.clip(stb, 0, 1), (0, 0), 3)
    return np.clip(ink, 0, 1), shd, stb, np.clip(lip, 0, 1)


def sample_face(P, mask_front, layers):
    x = (P[..., 0] - FX0) * FPX
    y = (FZ0 - P[..., 2]) * FPX
    mapx = x.astype(np.float32)
    mapy = y.astype(np.float32)
    out = []
    for L in layers:
        s = cv2.remap(L, mapx, mapy, cv2.INTER_LINEAR, borderMode=cv2.BORDER_CONSTANT, borderValue=0)
        out.append(s * mask_front)
    return out


def paint_skin(pt, pal, expr="neutral"):
    base, sh, dp, li = pal
    P, N = pt.P, pt.N
    pt.fill(base)
    head = ss(1.40, 1.44, P[..., 2])
    flat = pt.img.copy()
    pt.streaks(0.03, (60, 60, 60))
    pt.img[:] = pt.img * (1 - head[..., None]) + flat * head[..., None]   # the face stays one clean skin value
    # painted form: warm shadow under the jaw/neck, side planes of the head, ear inner, hands' knuckle creases
    neck = (1 - ss(1.42, 1.49, P[..., 2])) * ss(1.30, 1.36, P[..., 2])
    pt.lay(pt.brushy(neck, 0.5, seed=111), sh)
    sideplane = ss(0.75, 0.9, np.abs(N[..., 0])) * head * (P[..., 2] < 1.62)
    pt.lay(sideplane, sh, 0.35)
    # hair line darkening (scalp under hair)
    scalp = ss(1.645, 1.665, P[..., 2]) + ss(-0.05, 0.02, P[..., 1]) * head * ss(1.54, 1.58, P[..., 2])
    pt.lay(np.clip(scalp, 0, 1), pal_hair_scalp, 1.0)
    # hands: knuckle lines and palm-side shade
    hand = ss(0.40, 0.42, np.abs(P[..., 0])) * (1 - head)   # rest-pose hand: |x| 0.42-0.54, z 0.96-1.11
    # round 3: hands were pale stumps (the old mask |x|>0.55 never hit the mesh) - sun-browned, ruddier than the
    # face, darkening toward the fingertips, the palm/underside and finger sides in shadow so fingers separate
    s_hand = 0.5 * ((np.abs(P[..., 0]) - 0.42) / 0.12 + (1.11 - P[..., 2]) / 0.15)   # 0 wrist .. 1 fingertips
    pt.lay(hand, hx("#c88a6e"), 0.55)
    fingers = ss(0.5, 0.65, s_hand) * hand
    pt.lay(fingers, hx("#a96a58"), 0.6)
    pt.lay(ss(0.82, 0.98, s_hand) * hand, hx("#8e5650"), 0.5)
    pt.lay(pt.brushy(-N[..., 2], 0.25, seed=113) * hand, sh)
    pt.lay(ss(0.45, 0.8, np.abs(N[..., 1])) * fingers, dp, 0.45)   # finger sides
    knuck = np.sin(np.abs(P[..., 0]) * 420)
    pt.ink_field((np.arcsin(np.clip(knuck, -1, 1)) - np.pi / 2) / 420, 1.1, hand * ss(0.2, 0.6, N[..., 2]), col=dp,
                 alpha=0.8)
    # face
    front = ss(-0.05, -0.35, N[..., 1]) * head * (P[..., 1] < -0.04)
    ink, shd, stb, lip = sample_face(P, front, draw_face(expr))
    if PROJECT_TARGET:
        project_face(pt, front)
        if expr != "neutral":   # expressions: only the strain marks on top of the painted face
            k = np.zeros((FH, FW), np.float32)
            e = FACE_EXPR[expr]
            for sg in (-1, 1):
                fstroke(k, [(sg * 0.004, 1.612), (sg * 0.006, 1.620)], 0.4, 1.2 * e["knit"], 0.3, 0.8)
            pt.lay(sample_face(P, front, [k])[0], INK)
        ear = (np.abs(P[..., 0]) > 0.072) & (P[..., 2] > 1.55) & (P[..., 2] < 1.62) & head.astype(bool)
        pt.lay(pt.brushy(-np.abs(N[..., 1]), -0.5, seed=114) * ear, dp, 0.6)
        pt.ink_edges(pt.boundary(), 1.0, col=dp)
        return
    pt.lay(shd, dp, 0.5 if YOUTH else 0.75)    # eye sockets, brow ridge, under-nose
    if not YOUTH:
        pt.lay(stb, hx("#3a2618"), 0.78)          # short dark stubble beard on jaw/chin (bible + portrait)
    # sun-weathered warmth across cheeks and nose (portrait), so the face is not one sallow value
    cheeks = np.zeros((FH, FW), np.float32)
    for sg in (-1, 1):
        fshape(cheeks, [(sg * 0.030, 1.585), (sg * 0.058, 1.580), (sg * 0.062, 1.556), (sg * 0.040, 1.548), (sg * 0.026, 1.565)])
    fshape(cheeks, [(-0.008, 1.575), (0.008, 1.575), (0.012, 1.545), (-0.012, 1.545)])
    cheeks = cv2.GaussianBlur(cheeks, (0, 0), 6)
    pt.lay(sample_face(P, front, [cheeks])[0], hx("#b0604a"), 0.2)
    g = cv2.GaussianBlur(np.random.default_rng(115).standard_normal((pt.res, pt.res)).astype(np.float32), (0, 0), 0.6)
    stip = (g > 0.9) * (P[..., 2] > 1.468)
    if not YOUTH:
        pt.lay(stb * stip, hx("#5a4648"), 0.3)    # sparse stipple only
    pt.lay(lip, hx("#a5645a") if expr == "neutral" else hx("#efe6d6"), 0.35 if expr == "neutral" else 0.85)
    pt.lay(ink, INK)
    # ears: a crisp inner-ear ink shape on the side planes
    ear = (np.abs(P[..., 0]) > 0.072) & (P[..., 2] > 1.55) & (P[..., 2] < 1.62) & head.astype(bool)
    pt.lay(pt.brushy(-np.abs(N[..., 1]), -0.5, seed=114) * ear, dp, 0.6)
    pt.ink_edges(pt.boundary(), 1.0, col=dp)
    pt.grain(0.006)


pal_hair_scalp = hx("#3e281e")   # = hair base, so gaps between hair cards read as hair mass, not scalp

PATTERNS = dict(cloak=paint_cloak, hood=paint_hood, tunic=paint_tunic, skirt=paint_skirt, hose=paint_hose, scrip=paint_scrip,
                leather=paint_leather, strap=paint_strap, plain=paint_plain, beads=paint_beads, metal=paint_metal,
                mail=paint_mail, quilt=paint_quilt, hair=paint_hair, eyes=paint_eyes)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("mesh_dir")
    ap.add_argument("out_dir")
    ap.add_argument("--only", default="")
    ap.add_argument("--final", action="store_true", help="full resolution (default caps at 1024 for iteration)")
    a = ap.parse_args()
    import time
    os.makedirs(a.out_dir, exist_ok=True)
    only = [s for s in a.only.split(",") if s]
    for name, (pk, pat, res) in OBJ.items():
        short = name.replace("elias_", "")
        if only and short not in only and name not in only:
            continue
        f = os.path.join(a.mesh_dir, name + "_mesh.npz")
        if not os.path.exists(f):
            print("skip", name)
            continue
        d = np.load(f)
        if len(d["tri_uv"]) == 0:
            continue
        if not a.final:
            res = min(res, 1024)
        t0 = time.time()
        pt = Painter(name, d, res)
        if pat == "skin":
            for ex in FACE_EXPR:
                pt.img[:] = 0
                paint_skin(pt, PAL[pk], ex)
                pt.save(os.path.join(a.out_dir, f"{short}_{ex}.png"))
            print("painted", name, res, "x3 expressions %.1fs" % (time.time() - t0), flush=True)
            continue
        PATTERNS[pat](pt, PAL[pk])
        pt.save(os.path.join(a.out_dir, short + ".png"))
        print("painted", name, res, "texel_mm=%.2f" % (pt.ts * 1000), "%.1fs" % (time.time() - t0), flush=True)


if __name__ == "__main__":
    main()
