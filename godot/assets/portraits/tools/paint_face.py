"""Painted face/skin textures for the cast portraits (DRAW round 4).

  py -3.12 paint_face.py <face.npz from export_face_mesh.py> <who> <out.png> [--res 2048]

Belmont's Curse faces are PAINTED: one clean flat skin value (the cel shader adds the 3 hard light bands), painted
brows, a dark lash line, a lip line, a nose shadow shape, warm cheeks, and a few character lines. This replaces the
photo-sourced MPFB skin (pores, mottling, specular blotches) that made the faces read as 3-D game renders.
Marks are designed in a front projection on a face template and placed from the model's own landmarks (eye
centres from the eye mesh, nose tip from the profile), so they land on each character's real features; the 3-D form,
silhouette and anatomy stay the model's. Free tools only: numpy + OpenCV, no imagery input.
"""
import os, sys, argparse
import numpy as np
import cv2

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "..", "characters", "elias_drawn", "tools"))
from uvpaint import rasterise, dilate_fill  # noqa: E402


def hx(h):
    h = h.lstrip("#")
    return np.array([int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)], np.float32)


ss = lambda a, b, x: np.clip((x - a) / (b - a + 1e-9), 0, 1) ** 2 * (3 - 2 * np.clip((x - a) / (b - a + 1e-9), 0, 1))
INK = hx("#1c1216")

#        skin base, skin shade (painted planes), hair (brows/scalp), warmth, line colour, lip
CAST = {
    "corrado": dict(skin="#c08a68", shade="#9a6550", hair="#2a1e17", warm="#b86450", line="#4a2a24", lip="#9a5a4c",
                    brow=1.25, age=0.5, stubble="#5a4a44", stubble_a=0.30, scar=True, broken_nose=True),
    "remnant": dict(skin="#bfa088", shade="#8f7262", hair="#2c241e", warm="#a87264", line="#40282a", lip="#8e6058",
                    brow=0.9, age=0.4, stubble="#55504c", stubble_a=0.45, sunken=True),
    "mira":    dict(skin="#efc4a2", shade="#d4987e", hair="#3a2414", warm="#e0806a", line="#6a3a30", lip="#c0706a",
                    brow=0.55, age=0.0, freckles=True),
    "tomas":   dict(skin="#c99272", shade="#a06a56", hair="#3a2c22", warm="#bf6c56", line="#4c2c26", lip="#9e6052",
                    brow=1.0, age=0.6),
    "anselm":  dict(skin="#dcb59a", shade="#b48a76", hair="#8a8580", warm="#c88672", line="#5a3a34", lip="#a87468",
                    brow=0.8, age=1.0, scalp_skin=True),
}

# face template, in Elias's metres (the hand-designed face in paint_elias.draw_face): eyes at x=+-0.0325,
# z=1.602, nose tip 1.541; everything is re-mapped onto each model's own landmarks
TE_X, TE_Z, TN_Z, TC_Z = 0.0325, 1.602, 1.541, 1.468


class Face:
    def __init__(self, eyes, nose_z, chin_z, ppm=4000.0):
        self.ex = abs(eyes[0][0] - eyes[1][0]) * 0.5
        self.ez = float(eyes[:, 2].mean())
        self.nz = nose_z
        self.sx = self.ex / TE_X
        self.sz = (self.ez - nose_z) / (TE_Z - TN_Z)          # eye -> nose tip
        self.sz2 = (nose_z - chin_z) / (TN_Z - TC_Z)          # nose tip -> chin (piecewise: kids' faces differ)
        self.ppm = ppm
        self.x0 = -0.12 * self.sx
        self.z0 = self.ez + 0.16 * self.sz
        self.W = int(0.24 * self.sx * ppm)
        self.H = int((self.z0 - (chin_z - 0.05)) * ppm)

    def px(self, xe, ze):
        x = xe * self.sx
        z = self.ez + (ze - TE_Z) * self.sz if ze >= TN_Z else self.nz + (ze - TN_Z) * self.sz2
        return ((x - self.x0) * self.ppm, (self.z0 - z) * self.ppm)

    def layer(self):
        return np.zeros((self.H, self.W), np.float32)

    def mm(self, v):
        return v / 1000.0 * self.ppm * (self.sx + self.sz) * 0.5


def _cr(pts, n=14):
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


def stroke(F, lay, pts, w0, w1, w2, val=1.0):
    """tapered brush stroke; pts in template metres; widths in mm at start / middle / end"""
    q = _cr([F.px(*p) for p in pts])
    n = len(q)
    for i, (x, y) in enumerate(q):
        t = i / max(n - 1, 1)
        w = (w0 + (w1 - w0) * t * 2) if t < 0.5 else (w1 + (w2 - w1) * (t - 0.5) * 2)
        r = max(F.mm(w) * 0.5, 0.6)
        cv2.circle(lay, (int(x * 8), int(y * 8)), int(r * 8), val, -1, cv2.LINE_AA, shift=3)


def shape(F, lay, pts, val=1.0):
    q = _cr([F.px(*p) for p in pts] + [F.px(*pts[0])], 10)
    cv2.fillPoly(lay, [np.round(q * 8).astype(np.int32)], val, cv2.LINE_AA, shift=3)


def ellipse(F, lay, c, rx, rz, val=1.0):
    x, y = F.px(*c)
    cv2.ellipse(lay, (int(x * 8), int(y * 8)), (int(rx * F.sx * F.ppm * 8), int(rz * F.sz * F.ppm * 8)), 0, 0, 360,
                val, -1, cv2.LINE_AA, shift=3)


def design(F, c):
    """Return named masks in the front canvas."""
    L = {k: F.layer() for k in ("ink", "line", "brow", "shade", "warm", "lip", "stubble", "pale")}
    bw = c["brow"]
    age = c["age"]
    for sg in (-1, 1):
        ex = sg * TE_X
        # brows: painted shapes in hair colour, heavier toward the inner end; a touch of arch
        stroke(F, L["brow"], [(sg * 0.012, 1.6125), (sg * 0.026, 1.6160), (sg * 0.043, 1.6168), (sg * 0.055, 1.6135)],
               6.5 * bw, 5.5 * bw, 1.6)
        # upper lash line: the strongest dark on the face, thicker at the outer corner
        stroke(F, L["ink"], [(ex - sg * 0.0150, 1.6005), (ex - sg * 0.007, 1.6052), (ex + sg * 0.006, 1.6055),
                             (ex + sg * 0.0158, 1.6010)], 1.4, 2.8, 3.2)
        # lower lid: short thin line under the iris
        stroke(F, L["line"], [(ex - sg * 0.007, 1.5948), (ex + sg * 0.004, 1.5940), (ex + sg * 0.011, 1.5952)],
               0.3, 0.9, 0.3, 0.8)
        # lid crease
        stroke(F, L["line"], [(ex - sg * 0.010, 1.6095), (ex, 1.6110), (ex + sg * 0.013, 1.6098)], 0.3, 0.9, 0.3, 0.7)
        # eye-socket shade under the brow, nose-side of the eye
        shape(F, L["shade"], [(sg * 0.013, 1.6105), (sg * 0.030, 1.6135), (sg * 0.050, 1.6105), (sg * 0.052, 1.6055),
                              (sg * 0.030, 1.6085), (sg * 0.016, 1.6040)])
        # cheek warmth: one clean painted oval, not airbrush
        ellipse(F, L["warm"], (sg * 0.046, 1.566), 0.014, 0.009)
        # nasolabial fold (stronger with age)
        stroke(F, L["line"], [(sg * 0.017, 1.548), (sg * 0.024, 1.534), (sg * 0.026, 1.524)], 0.3,
               0.8 + 1.0 * age, 0.3, 0.35 + 0.45 * age)
        if age > 0.3:     # crow's feet + under-eye bag line
            for k in range(2 + int(age > 0.7)):
                stroke(F, L["line"], [(sg * 0.050, 1.6015 - k * 0.0035), (sg * 0.058, 1.6000 - k * 0.0055)],
                       0.3, 0.7, 0.2, 0.25 + 0.4 * age)
            stroke(F, L["line"], [(ex - sg * 0.008, 1.5905), (ex + sg * 0.004, 1.5888), (ex + sg * 0.012, 1.5905)],
                   0.2, 0.7 * age, 0.2, 0.5)
    if age > 0.5:         # forehead lines
        for k in range(1 + int(age > 0.7) * 2):
            z = 1.632 + k * 0.007
            stroke(F, L["line"], [(-0.030, z - 0.001), (0.0, z + 0.0015), (0.030, z - 0.001)], 0.2, 0.8, 0.2,
                   0.25 + 0.3 * age)
    # nose: the shadow shape down the shadow-side of the bridge (character's left), wing + nostrils, tip
    shape(F, L["shade"], [(0.005, 1.600), (0.011, 1.597), (0.014, 1.553), (0.010, 1.543), (0.004, 1.556)])
    stroke(F, L["line"], [(0.010, 1.574), (0.012, 1.556), (0.008, 1.544)], 0.4, 1.3, 0.5, 0.8)
    stroke(F, L["ink"], [(-0.012, 1.5455), (-0.006, 1.5395), (0.0, 1.5410), (0.006, 1.5395), (0.012, 1.5455)],
           0.5, 1.6, 0.5, 0.85)
    shape(F, L["shade"], [(-0.012, 1.539), (0.012, 1.539), (0.006, 1.534), (-0.006, 1.534)])   # under the nose
    # mouth: the lip line (dark, tapered), a lip tint, the lower-lip shadow
    stroke(F, L["ink"], [(-0.021, 1.5125), (-0.010, 1.5135), (0.0, 1.5128), (0.010, 1.5135), (0.021, 1.5125)],
           0.6, 2.2, 0.6, 0.9)
    shape(F, L["lip"], [(-0.016, 1.5118), (0.0, 1.5110), (0.016, 1.5118), (0.009, 1.5050), (-0.009, 1.5050)])
    shape(F, L["lip"], [(-0.015, 1.5140), (-0.004, 1.5185), (0.0, 1.5175), (0.004, 1.5185), (0.015, 1.5140)], 0.6)
    stroke(F, L["line"], [(-0.008, 1.5020), (0.008, 1.5020)], 0.3, 1.1, 0.3, 0.7)
    # under-chin / jaw shade
    shape(F, L["shade"], [(-0.062, 1.505), (-0.030, 1.468), (0.030, 1.468), (0.062, 1.505), (0.076, 1.53),
                          (0.076, 1.46), (-0.076, 1.46), (-0.076, 1.53)])
    if c.get("stubble"):
        shape(F, L["stubble"], [(-0.068, 1.535), (-0.034, 1.512), (-0.022, 1.524), (-0.010, 1.531), (0.010, 1.531),
                                (0.022, 1.524), (0.034, 1.512), (0.068, 1.535), (0.070, 1.49), (0.030, 1.458),
                                (-0.030, 1.458), (-0.070, 1.49)])
    if c.get("scar"):     # Corrado: an old cut from the right brow down across the cheekbone (pale seam, dark edge)
        pts = [(-0.050, 1.627), (-0.044, 1.612), (-0.047, 1.590), (-0.044, 1.566), (-0.037, 1.552)]
        stroke(F, L["line"], pts, 0.5, 2.6, 0.5, 1.0)
        stroke(F, L["pale"], pts, 0.2, 1.2, 0.2, 1.0)
    if c.get("broken_nose"):   # knocked to his right: a hard bridge shadow and the old break as a dent line
        shape(F, L["shade"], [(-0.003, 1.590), (-0.008, 1.586), (-0.006, 1.574), (-0.001, 1.578)])
        stroke(F, L["line"], [(-0.007, 1.583), (-0.001, 1.580), (0.006, 1.582)], 0.4, 1.3, 0.4, 0.9)
    if c.get("sunken"):   # Remnant: dark sockets all round the eyes, hollow cheeks under the cheekbones
        for sg in (-1, 1):
            ex = sg * TE_X
            shape(F, L["shade"], [(ex - sg * 0.020, 1.610), (ex, 1.6145), (ex + sg * 0.022, 1.608),
                                  (ex + sg * 0.020, 1.592), (ex, 1.5845), (ex - sg * 0.016, 1.5905)], 1.0)
            shape(F, L["shade"], [(sg * 0.040, 1.565), (sg * 0.058, 1.560), (sg * 0.062, 1.530), (sg * 0.050, 1.512),
                                  (sg * 0.038, 1.530)], 1.0)
            stroke(F, L["line"], [(sg * 0.040, 1.566), (sg * 0.050, 1.556), (sg * 0.058, 1.540)], 0.3, 1.2, 0.3, 0.8)
    if c.get("freckles"):
        rng = np.random.default_rng(9)
        for _ in range(40):
            sg = rng.choice([-1, 1])
            x = sg * rng.uniform(0.006, 0.050)
            z = rng.uniform(1.555, 1.585) + 0.01 * (abs(x) < 0.015)
            ellipse(F, L["line"], (x, z), 0.0007, 0.0007, 0.45)
    for k in ("shade", "warm"):
        L[k] = cv2.GaussianBlur(np.clip(L[k], 0, 1), (0, 0), 1.5)
    return {k: np.clip(v, 0, 1) for k, v in L.items()}


def landmarks(co, eyes):
    """nose tip = most forward midline point below the eyes; chin = where the midline profile, scanning down from
    the nose, falls back sharply (the under-chin)"""
    ez = float(eyes[:, 2].mean())
    m = (np.abs(co[:, 0]) < 0.004) & (co[:, 2] < ez - 0.012) & (co[:, 2] > ez - 0.18) & (co[:, 1] < eyes[0][1] + 0.03)
    s = co[m]
    zs = np.arange(ez - 0.012, ez - 0.18, -0.003)
    prof = []
    for z in zs:
        b = s[np.abs(s[:, 2] - z) < 0.0018]
        prof.append(b[:, 1].min() if len(b) else np.nan)
    prof = np.array(prof)
    i_n = int(np.nanargmin(prof[: int(0.08 / 0.003)]))
    # chin: lowest point still within 3 cm of the nose tip's depth (gaps of <= 2 samples = the mouth slit)
    near = prof < prof[i_n] + 0.03
    last, gap = i_n, 0
    for i in range(i_n + 1, len(zs)):
        if near[i]:
            last, gap = i, 0
        else:
            gap += 1
            if gap > 2:
                break
    return float(zs[i_n]), float(zs[last])


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("npz")
    ap.add_argument("who")
    ap.add_argument("out")
    ap.add_argument("--res", type=int, default=2048)
    a = ap.parse_args()
    d = np.load(a.npz)
    c = CAST[a.who]
    eyes = d["eyes"]
    co = d["tri_co"].reshape(-1, 3)
    nz, cz = landmarks(co, eyes)
    F = Face(eyes, nz, cz)
    print("landmarks eye_z %.4f nose_z %.4f chin_z %.4f half-sep %.4f  sx %.3f sz %.3f sz2 %.3f"
          % (F.ez, nz, cz, F.ex, F.sx, F.sz, F.sz2))
    P, N, M, _ = rasterise(d["tri_uv"], d["tri_co"], d["tri_n"], a.res)
    img = np.zeros((a.res, a.res, 3), np.float32)
    img[M] = hx(c["skin"])
    s = (F.sx + F.sz) * 0.5
    ez, eyl = F.ez, float(eyes[:, 1].mean())
    head = ss(ez - 0.13 * s, ez - 0.10 * s, P[..., 2])

    def lay(mask, col, alpha=1.0):
        nonlocal img
        al = np.clip(mask, 0, 1)[..., None] * alpha * M[..., None]
        img = img * (1 - al) + hx(col) * al if isinstance(col, str) else img * (1 - al) + col * al

    # painted planes (soft-edged but flat): the side planes of the head and the underside of the jaw/neck
    lay(ss(0.72, 0.86, np.abs(N[..., 0])) * head * (P[..., 2] < ez + 0.02 * s), c["shade"], 0.35)
    neck = (1 - ss(ez - 0.115 * s, ez - 0.085 * s, P[..., 2])) * ss(ez - 0.20 * s, ez - 0.17 * s, P[..., 2])
    lay(neck * ss(0.1, 0.5, -N[..., 2] + 0.3), c["shade"], 0.45)
    # scalp under the hair cards painted as hair mass (no pale gaps in the parting)
    if not c.get("scalp_skin"):
        top = ss(ez + 0.060 * s, ez + 0.075 * s, P[..., 2])
        back = ss(eyl + 0.07 * s, eyl + 0.10 * s, P[..., 1]) * ss(ez - 0.04 * s, ez - 0.01 * s, P[..., 2])
        lay(np.clip(top + back, 0, 1) * head, c["hair"], 1.0)
    # the face, sampled from the front canvas onto the head's front-facing texels
    front = ss(-0.05, -0.35, N[..., 1]) * head * (P[..., 1] < eyl + 0.03 * s)
    Lm = design(F, c)
    mapx = ((P[..., 0] - F.x0) * F.ppm).astype(np.float32)
    mapy = ((F.z0 - P[..., 2]) * F.ppm).astype(np.float32)
    S = {k: cv2.remap(v, mapx, mapy, cv2.INTER_LINEAR, borderMode=cv2.BORDER_CONSTANT, borderValue=0) * front
         for k, v in Lm.items()}
    lay(S["shade"], c["shade"], 0.55)
    lay(S["warm"], c["warm"], 0.28)
    lay(S["stubble"], c.get("stubble", "#000000"), c.get("stubble_a", 0.0))
    lay(S["lip"], c["lip"], 0.55)
    lay(S["brow"], c["hair"], 0.95)
    lay(S["line"], c["line"], 0.85)
    lay(S["pale"], "#e2b8a0", 0.9)
    lay(S["ink"], INK, 1.0)
    # very light paper grain so the flat skin is not digital-dead (no pores, no mottling)
    g = cv2.GaussianBlur(np.random.default_rng(3).standard_normal((a.res, a.res)).astype(np.float32), (0, 0), 1.0)
    img *= (1 + g[..., None] * 0.012)
    out = np.clip(dilate_fill(img, M, 12), 0, 1)
    os.makedirs(os.path.dirname(os.path.abspath(a.out)), exist_ok=True)
    cv2.imwrite(a.out, (out[..., ::-1] * 255 + 0.5).astype(np.uint8))
    print("painted", a.who, a.out)


if __name__ == "__main__":
    main()
