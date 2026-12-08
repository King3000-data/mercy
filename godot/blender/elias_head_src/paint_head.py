"""HYBRID head step B: paint albedo-only maps in UV space, designed for a ~30 px head first (bold marks).
skin_albedo.png : front-planar frame x in [-0.10,0.10], z in [-0.215,0.075]  (matches build_head.py)
hair_albedo.png : cylindrical u (around), v z in [-0.14,0.13]
Palette sampled from the approved chart. Key light from screen-left, so painted shadows sit on the right planes.
"""
import cv2, numpy as np, os, sys
D = os.path.dirname(os.path.abspath(__file__))
T = cv2.imread("C:/Projects/Personal/Games/mercy/docs/character-bible/elias/model_target_approved.png")
mk = np.load(os.path.join(D, "masks.npz")); K = 3
crop = cv2.resize(T[0:330, 335:690], (355 * K, 330 * K), interpolation=cv2.INTER_CUBIC)
HAIR = np.median(crop[mk["hair"]], 0).astype(float)
yy, xx = np.mgrid[0:330 * K, 0:355 * K]
ck = mk["skin"] & (np.abs(yy - 132 * K) < 10 * K) & ((np.abs(xx - (470 - 335) * K) < 10 * K) | (np.abs(xx - (556 - 335) * K) < 10 * K))
SKIN = np.median(crop[ck], 0).astype(float)
args = dict(a.split("=") for a in sys.argv[1:])
args.setdefault("bold", "1.9")
BOLD = float(args.get("bold", 1.0))
print("SKIN bgr", SKIN.round(), "HAIR bgr", HAIR.round())

FX, FZ0, FZ1 = 0.10, -0.215, 0.075
SW, SH = 512, int(512 * (FZ1 - FZ0) / (2 * FX))
g = np.load(os.path.join(D, "head_geo.npz"))


def raster(V, Tt, UV, W, H, vals):
    """rasterise per-vertex values (N, C) into a W x H UV image; returns img, mask"""
    out = np.zeros((H, W, vals.shape[1]), np.float32); hit = np.zeros((H, W), bool)
    for t, uv in zip(Tt, UV):
        U = uv * [W, H]; U[:, 1] = H - U[:, 1]
        x0, y0 = np.floor(U.min(0)).astype(int); x1, y1 = np.ceil(U.max(0)).astype(int)
        x0, y0 = max(x0, 0), max(y0, 0); x1, y1 = min(x1, W - 1), min(y1, H - 1)
        if x1 < x0 or y1 < y0:
            continue
        xs, ys = np.meshgrid(np.arange(x0, x1 + 1), np.arange(y0, y1 + 1))
        q = np.stack([xs + 0.5, ys + 0.5], -1).reshape(-1, 2)
        M = np.array([U[1] - U[0], U[2] - U[0]]).T
        if abs(np.linalg.det(M)) < 1e-9:
            continue
        b = np.linalg.solve(M, (q - U[0]).T).T; w0 = 1 - b.sum(1)
        ok = (b[:, 0] >= -0.02) & (b[:, 1] >= -0.02) & (w0 >= -0.02)
        q = q[ok].astype(int); b = b[ok]; w0 = w0[ok]
        val = w0[:, None] * vals[t[0]] + b[:, :1] * vals[t[1]] + b[:, 1:] * vals[t[2]]
        out[q[:, 1], q[:, 0]] = val; hit[q[:, 1], q[:, 0]] = True
    return out, hit


def raster_wrap(V, Tt, UV, W, H, vals):
    out, hit = None, None
    for du in (-1.0, 0.0, 1.0):
        o, h = raster(V, Tt, UV + np.array([du, 0.0]), W, H, vals)
        if out is None:
            out, hit = o, h
        else:
            out[h] = o[h]; hit |= h
    return out, hit


# ---------------- skin ----------------
def W2P(x, z):  # world (x, z) -> skin px
    return int(round((x + FX) / (2 * FX) * SW)), int(round((FZ1 - z) / (FZ1 - FZ0) * SH))


SKIN = (SKIN * np.array([1.22, 1.19, 1.08])).clip(0, 255)   # lit value: paint+cel average back to the chart
skin = np.zeros((SH, SW, 3), np.float32); skin[:] = SKIN
px = lambda m: m / (2 * FX) * SW                         # metres -> px
X = (np.arange(SW) + 0.5) / SW * 2 * FX - FX
Z = FZ1 - (np.arange(SH) + 0.5) / SH * (FZ1 - FZ0)
XX, ZZ = np.meshgrid(X, Z)
SHC = SKIN * np.array([0.78, 0.68, 0.74])                # warm shadow, never grey
def blend(mask, col, a):
    m = np.clip(mask, 0, 1)[..., None] * a
    skin[:] = skin * (1 - m) + np.array(col, np.float32) * m
def gauss(cx, cz, rx, rz):
    return np.exp(-(((XX - cx) / rx) ** 2 + ((ZZ - cz) / rz) ** 2))
# big painted planes: shadow side (screen-right = +x), side planes, under-jaw / neck
blend(np.clip((XX - 0.045) / 0.02, 0, 1) * (ZZ > -0.10), SHC, 0.18)
blend(np.clip((np.abs(XX) - 0.055) / 0.015, 0, 1), SHC, 0.22)
blend(np.clip((XX - 0.030) / 0.02, 0, 1) * np.clip((-0.040 - ZZ) / 0.02, 0, 1) * (ZZ > -0.095), SHC * 0.85, 0.5)   # jaw shadow (unlit side)
blend(np.clip((-0.084 - ZZ) / 0.008, 0, 1), FS * 0.85 if False else SHC * 0.66, 0.95)   # h36: neck in shadow (target)
blend(gauss(-0.028, 0.032, 0.03, 0.012), (SKIN * 1.10).clip(0, 255), 0.45)   # lit forehead plane
# h29 FORM SHADOW (chart: key from screen-left): one hard-edged, brush-broken shadow shape down the screen-right
# cheek + jaw, under the jaw onto the neck, under the fringe across the forehead, and in the eye sockets.
rngs = np.random.default_rng(29)
brk = cv2.GaussianBlur(rngs.standard_normal((SH, SW)).astype(np.float32), (0, 0), 2.2)
brk = brk / (np.abs(brk).max() + 1e-6) * 0.004            # +-4 mm broken edge
FS = SKIN * np.array([0.70, 0.60, 0.70])                   # form-shadow colour (warm, ~band-2 of the cel)
def hard(sd):                                              # signed distance (m) -> hard 1.5 mm edge
    return np.clip(0.5 + (sd + brk) / 0.0015, 0, 1)
term = 0.018 + 0.010 * np.clip((0.0 - ZZ) / 0.06, 0, 1) - 0.010 * np.clip((ZZ - 0.02) / 0.03, 0, 1)
blend(hard(XX - term) * (ZZ < 0.05), FS, 0.62)            # shadow side: cheek, temple, jaw
jaw = -0.081 + 0.004 * (XX / 0.06) ** 2                     # h34: under-jaw only (the h29 line sat on the jaw and read as a beard at 1:1)
blend(hard(jaw - ZZ), FS * 0.92, 0.78)                     # under the jaw onto the neck
fr = 0.040 - 0.006 * np.cos(XX / 0.012) - 4.0 * XX * XX     # wavy under-fringe line
blend(hard(ZZ - (fr + 0.008)) * hard(0.075 - ZZ), FS, 0.55)   # c1: fringe shadow thinner/lighter (brows read)
for sx in (-1, 1):
    blend(hard(0.0115 - np.hypot((XX - sx * 0.035) / 1.25, (ZZ - 0.012) / 0.8)), FS * 0.95, 0.75)   # eye sockets
# c4: ear bowls (ears sit at x +-0.074, front-planar UV): darker inner bowl, lit rim
for sx in (-1, 1):
    blend(gauss(sx * 0.0745, -0.022, 0.0040, 0.012), SHC * 0.70, 0.75)
# cheek warmth
BL = (SKIN * np.array([0.80, 0.76, 1.10])).clip(0, 255)
for sx in (-1, 1):
    blend(gauss(sx * 0.040, -0.024, 0.015, 0.010), BL, 0.30)
INK = tuple(float(c) for c in (HAIR * 0.55))
LINE = tuple(float(c) for c in (SKIN * np.array([0.32, 0.30, 0.42])))
# landmarks measured on the frontalised guide (eye z ~ +0.009 m, eyes x +-0.036, nose tip z -0.028, mouth z -0.050)
EZ, EXo, MZ = 0.009, 0.035, -0.050
DARK = tuple(float(c) for c in (HAIR * 0.24))   # c1: near-black              # near-black warm brown: survives 1-px averaging
# brows: thick dark bars, slightly lowered toward the nose (earnest)  ~7 mm thick, 26 mm long
for sx in (-1, 1):
    pts = np.array([W2P(sx * 0.012, EZ + 0.0115), W2P(sx * 0.030, EZ + 0.0165), W2P(sx * 0.052, EZ + 0.0160)], np.int32)
    cv2.polylines(skin, [pts], False, DARK, int(px(0.0068 * BOLD)), cv2.LINE_AA)   # c1: long bold brow, low at the nose
    cv2.fillConvexPoly(skin, np.array([W2P(sx * 0.010, EZ + 0.0150), W2P(sx * 0.024, EZ + 0.0205), W2P(sx * 0.024, EZ + 0.0100),
                                       W2P(sx * 0.010, EZ + 0.0080)], np.int32), DARK, cv2.LINE_AA)   # thick inner end
# eyes: one bold dark almond (lash line + iris merged, ~15 x 6.5 mm), a small light-blue-grey iris ring and a
# catchlight; a sliver of warm sclera at the outer corner only (no grey whites that read as blank at 30 px)
for sx in (-1, 1):
    ex = sx * EXo
    blend(gauss(ex, EZ + 0.004, 0.016, 0.008), SHC * 0.70, 0.45)   # c1: lighter socket (marks keep contrast)   # eye socket plane: reads as the chart's dark brow/eye band at 30 px     # soft under-eye plane
    cv2.ellipse(skin, W2P(ex, EZ - 0.0003), (int(px(0.0062 * BOLD)), int(px(0.0024 * BOLD))), 0, 0, 360,
                (196.0, 214.0, 226.0), -1, cv2.LINE_AA)    # c1: warm off-white almond (eye shape reads)            # h35: dark almond (no white) (read up close; averages to mid at 1:1)
    cv2.ellipse(skin, W2P(ex - sx * 0.0010, EZ + 0.0004), (int(px(0.0040 * BOLD)), int(px(0.0030 * BOLD))), 0, 0, 360, DARK, -1, cv2.LINE_AA)
    cv2.ellipse(skin, W2P(ex + sx * 0.0072, EZ - 0.0004), (int(px(0.0018 * BOLD)), int(px(0.0011 * BOLD))), 0, 0, 360, tuple(float(c) for c in (SKIN * 0.80)), -1, cv2.LINE_AA)
    cv2.circle(skin, W2P(ex - sx * 0.0010, EZ), int(px(0.0034 * BOLD)), (34, 44, 58), -1, cv2.LINE_AA)   # c1: big dark iris
    cv2.circle(skin, W2P(ex - sx * 0.0010, EZ), int(px(0.0018 * BOLD)), (14, 14, 18), -1, cv2.LINE_AA)
    cv2.circle(skin, W2P(ex - sx * 0.0010 - 0.0016, EZ + 0.0014), max(2, int(px(0.0015 * BOLD))), (250, 250, 252), -1, cv2.LINE_AA)
    cv2.ellipse(skin, W2P(ex, EZ + 0.0010), (int(px(0.0068 * BOLD)), int(px(0.0034 * BOLD))), 0, 190, 350, DARK,
                int(px(0.0024 * BOLD)), cv2.LINE_AA)        # heavy upper lid
    cv2.circle(skin, W2P(ex - sx * 0.0010 - 0.0022, EZ + 0.0018), max(3, int(px(0.0011 * BOLD))), (250, 250, 252), -1, cv2.LINE_AA)   # catchlight
# nose: shadow wedge on the unlit side + under-nose shadow block + lit bridge
blend(gauss(0.008, -0.012, 0.0055, 0.018) * (XX > 0.002), SHC * 0.82, 0.85)
blend(gauss(0.001, -0.0325, 0.012, 0.0050), SHC * 0.48, 1.0)   # c1: darker under-nose
pass  # h33: lit-bridge stripe removed (read as a pale split up close)
# mouth: one firm dark line ~24 mm x 3.5 mm, corners level; warm lower lip; chin shadow
blend(gauss(0.0, MZ - 0.005, 0.011, 0.004), (SKIN * np.array([0.74, 0.70, 1.02])).clip(0, 255), 0.8)
mpts = np.array([W2P(-0.015, MZ + 0.0012), W2P(-0.005, MZ), W2P(0.005, MZ), W2P(0.015, MZ + 0.0010)], np.int32)
cv2.polylines(skin, [mpts], False, tuple(float(c) for c in (SKIN * np.array([0.18, 0.17, 0.28]))), int(px(0.0026 * BOLD)), cv2.LINE_AA)   # c1: firm dark line
blend(gauss(0.0, MZ - 0.013, 0.010, 0.0035), SHC, 0.55)
# light freckles across the nose and cheeks (chart detail; invisible at 30 px, OK up close)
rng = np.random.default_rng(4)
for _ in range(26):
    cx = rng.normal(0, 0.022); cz = rng.normal(-0.016, 0.006)
    cv2.circle(skin, W2P(cx, cz), max(1, int(px(0.0009))), tuple(float(c) for c in SKIN * 0.72), -1, cv2.LINE_AA)
# dry-brush paper (3 %)
n = cv2.GaussianBlur(rng.random((SH, SW)).astype(np.float32), (0, 0), 3)
skin *= (1 + 0.03 * (n - n.mean()) / (n.std() + 1e-6))[..., None]
cv2.imwrite(os.path.join(D, "skin_albedo.png"), skin.clip(0, 255).astype(np.uint8))

# ---------------- hair ----------------
HW, HH = 1024, 512
HZ0, HZ1 = -0.16, 0.19
V, Tt, UV, cav = g["hair_v"], g["hair_t"], g["hair_uv"], g["hair_cav"]
cav = (cav - np.median(cav)) / (np.percentile(np.abs(cav - np.median(cav)), 90) + 1e-6)
z = (V[:, 2] - HZ0) / (HZ1 - HZ0)
vals = np.c_[cav, z, V[:, 0]]
img, hit = raster_wrap(V, Tt, UV, HW, HH, vals)
cavi, zi = img[..., 0], img[..., 1]
lo, mid, hi = HAIR * 0.70, (HAIR * np.array([1.05, 1.12, 1.22])).clip(0, 255), (HAIR * np.array([1.9, 2.3, 2.7])).clip(0, 255)
t = np.clip(zi, 0, 1)[..., None]
hair = lo * (1 - t) + mid * t                               # dark nape -> mid crown
c = np.clip(cavi, -1.5, 1.5)[..., None]
hair = hair * (1 + 0.12 * np.clip(-c, -1, 1))               # convex curl tops lighter, crevices darker (painted, not lit)

# curl-scale painting (chart: tousled wavy curls): ~20 lock columns; along each, S-curl C-strokes (dark inner
# edge + short light crescent on the lit outer edge) every ~10 % of the length, so up close it reads as curls,
# and at 1:1 it averages to the chart's mid-dark brown with a few warm sparkles.
hair = np.array(hair, np.float32)
DK = tuple(float(v) for v in lo * 0.70); HL = tuple(float(v) for v in hi)
# tousled waves: each lock = a flowing S-stroke (dark parting) running crown->tip with a short broken sheen
# stroke beside it near the top; a few C-hooks at the tips give the chart's curl ends without a poodle texture
for i in range(0):   # h29: busy S-wave strokes removed
    u0 = (i + rng.uniform(-0.3, 0.3)) / 16 * HW
    amp = rng.uniform(14, 26); ph = rng.uniform(0, 6.28); fr = rng.uniform(2.2, 3.4)
    ys = np.arange(int(HH * rng.uniform(0.0, 0.1)), int(HH * rng.uniform(0.80, 0.97)), 3)
    xs = u0 + amp * np.sin(ys / HH * fr * 3.14 + ph)
    pts = np.stack([xs, ys], 1).astype(np.int32)
    cv2.polylines(hair, [pts], False, DK, 5, cv2.LINE_AA)
    off = int(HW / 16 * 0.42)
    for k0 in (int(len(pts) * rng.uniform(0.05, 0.25)), int(len(pts) * rng.uniform(0.45, 0.6))):
        k1 = k0 + int(len(pts) * rng.uniform(0.08, 0.14))
        cv2.polylines(hair, [pts[k0:k1] + [off, 0]], False, HL, 4, cv2.LINE_AA)
    tip = tuple(int(v) for v in pts[-1]); r = int(rng.uniform(14, 22)); sgn = 1 if rng.random() < 0.5 else -1
    cv2.ellipse(hair, (tip[0] + sgn * r, tip[1] - r // 2), (r, r), 0, 0 if sgn > 0 else 180, 180 if sgn > 0 else 360, DK, 5, cv2.LINE_AA)
# h29: calm painted planes - base mid brown, a lighter TOP PLANE (highlight band) facing the key (screen-left/up),
# a darker under plane, and only the clump crevices as dark lines (from geometry cavity).
Nn = g["hair_n"]; CR = g["hair_crest"] if "hair_crest" in g else np.zeros(len(V))
Lk = np.array([-0.45, -0.35, 0.82]); Lk = Lk / np.linalg.norm(Lk)
nd_v = (Nn / (np.linalg.norm(Nn, axis=1, keepdims=True) + 1e-6)) @ Lk
hl_v = np.clip((CR - 0.40) / 0.25, 0, 1) * np.clip((nd_v + 0.05) / 0.25, 0, 1)      # clump crest facing the key
gv_v = np.clip((0.25 - CR) / 0.2, 0, 1)                                              # groove between clumps
pv, _ = raster_wrap(V, Tt, UV, HW, HH, np.c_[nd_v, hl_v, gv_v].astype(np.float32))
ndl, hli, gvi = pv[..., 0], pv[..., 1], pv[..., 2]
brk2 = cv2.GaussianBlur(rng.standard_normal((HH, HW)).astype(np.float32), (0, 0), 3)
brk2 = brk2 / (np.abs(brk2).max() + 1e-6) * 0.10
base = HAIR * np.array([1.0, 1.04, 1.10])
top = (HAIR * np.array([1.55, 1.75, 2.05])).clip(0, 255)
under = lo * 0.95
hair = np.broadcast_to(base, (HH, HW, 3)).astype(np.float32).copy()
band_top = np.clip((hli + brk2 - 0.45) / 0.06, 0, 1)[..., None]
band_low = np.clip((-0.30 - ndl - brk2) / 0.06, 0, 1)[..., None]
hair = hair * (1 - band_top) + top * band_top
hair = hair * (1 - band_low) + under * band_low
crev = np.clip((gvi + brk2 - 0.5) / 0.1, 0, 1)[..., None]
hair = hair * (1 - 0.40 * crev)
hair = cv2.GaussianBlur(hair, (0, 0), 1.0)
cv2.imwrite(os.path.join(D, "hair_albedo.png"), hair.clip(0, 255).astype(np.uint8))
print("PAINT DONE skin", skin.shape, "hair", hair.shape, "hair coverage", round(float(hit.mean()), 3))
