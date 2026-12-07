"""Procedural (CC0, made by us) textures for MERCY packs: foliage cards, fire/smoke/ember
flipbooks, vair fur, and the decal set. Deterministic (fixed seeds).

    py godot/blender/environment/scripts/gen_procedural_textures.py [name ...]

Foliage cards are drawn from botanical descriptions (leaf outline, margin, venation,
colour of both faces) so each Tuscan species reads correctly at gameplay distance.
"""
import json, math, os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from build_texture_packs import OUT, fbm, voronoi_edges, lum, PACK_VERSION  # noqa: E402

SS = 2  # supersampling for drawn shapes


def rgb(c):
    return tuple(int(max(0, min(1, v)) * 255) for v in c)


def finish_card(img_ss, size):
    """Downsample RGBA, bleed colour under transparent pixels (no dark fringes with mipmaps)."""
    im = img_ss.resize((size, size), Image.LANCZOS)
    a = np.asarray(im, np.float32)
    rgbv, al = a[..., :3], a[..., 3:4] / 255
    blur = np.asarray(im.filter(ImageFilter.GaussianBlur(6)), np.float32)
    bal = blur[..., 3:4] / 255
    bleed = np.where(bal > 0.01, blur[..., :3] / np.maximum(bal, 1e-3), rgbv.mean((0, 1)))
    out = np.concatenate([np.where(al > 0.02, rgbv / np.maximum(al, 1e-3) * (al > 0.02), bleed), al * 255], 2)
    out[..., :3] = np.where(al > 0.5, rgbv, out[..., :3])
    return Image.fromarray(np.clip(out, 0, 255).astype(np.uint8), "RGBA")


def normal_from_alpha(card, strength=3.0):
    """Cheap rounded normal for leaf cards: height = blurred alpha (leaves domed)."""
    a = np.asarray(card.split()[3].filter(ImageFilter.GaussianBlur(3)), np.float32) / 255
    gy, gx = np.gradient(a)
    n = np.dstack([-gx * strength, gy * strength, np.ones_like(a)])
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    return Image.fromarray(((n * 0.5 + 0.5) * 255).astype(np.uint8))


def leaf_poly(cx, cy, length, width, ang, shape="lance", teeth=0, tooth_depth=0.0, steps=40):
    pts_l, pts_r = [], []
    for i in range(steps + 1):
        t = i / steps
        if shape == "lance":
            w = math.sin(math.pi * t) ** 0.9
        elif shape == "ovate":
            w = math.sin(math.pi * min(1, t ** 0.75)) ** 0.8
        elif shape == "obovate":
            w = math.sin(math.pi * t ** 1.3) ** 0.7
        else:
            w = math.sin(math.pi * t)
        if teeth:
            w *= 1 - tooth_depth * (0.5 + 0.5 * math.cos(t * teeth * 2 * math.pi)) * (t > 0.12)
        hw = w * width / 2
        pts_l.append((t * length, hw))
        pts_r.append((t * length, -hw))
    pts = pts_l + pts_r[::-1]
    ca, sa = math.cos(ang), math.sin(ang)
    return [(cx + x * ca - y * sa, cy + x * sa + y * ca) for x, y in pts]


def jitter(c, rng, amt=0.06):
    return tuple(np.clip(np.array(c) * (1 + rng.normal(0, amt, 3)) + rng.normal(0, amt * 0.3), 0, 1))


# --------------------------------------------------------------- species sprigs
SPECIES = {
    # top colour, underside colour, leaf length/width (px at 1024 card), shape, teeth
    # olive: opposite, narrow lanceolate, grey-green over silver; holm oak: alternate, ovate, toothed on
    # young shoots; chestnut: alternate, long oblong-lanceolate, regular bristle-tipped teeth.
    "olive": dict(top=(0.24, 0.29, 0.19), under=(0.52, 0.55, 0.47), L=82, W=15, shape="lance", teeth=0, under_p=0.25, opp=True, scale=1.0, n=22),
    "holm_oak": dict(top=(0.13, 0.20, 0.11), under=(0.50, 0.50, 0.40), L=95, W=44, shape="ovate", teeth=5, td=0.10, under_p=0.2, opp=False, scale=1.45, n=16),
    "chestnut": dict(top=(0.22, 0.34, 0.12), under=(0.36, 0.44, 0.24), L=190, W=62, shape="lance", teeth=14, td=0.12, under_p=0.15, opp=False, scale=1.2, n=9),
    # ENV2 additions (all March 1300 states):
    # downy oak (Quercus pubescens) is marcescent: last year's dry, lobed, russet leaves stay on until the new
    # leaves push in April -> the oak woods read brown-bronze among the dark holm oaks in March.
    "downy_oak": dict(top=(0.46, 0.31, 0.16), under=(0.58, 0.46, 0.30), L=105, W=58, shape="ovate", teeth=5, td=0.30, under_p=0.35, opp=False, scale=1.35, n=13, bark=(0.26, 0.22, 0.18)),
    # strawberry tree (Arbutus unedo): evergreen, glossy dark elliptic serrate leaves, reddish twigs
    "strawberry_tree": dict(top=(0.12, 0.22, 0.09), under=(0.34, 0.40, 0.22), L=110, W=36, shape="lance", teeth=10, td=0.05, under_p=0.15, opp=False, scale=1.3, n=15, bark=(0.42, 0.18, 0.12)),
}


def draw_tree_heath(size=1024, seed=21):
    """Erica arborea (tree heath, scopo): needle-like leaves in whorls, white bell flowers in March-April."""
    rng = np.random.default_rng(seed)
    S = size * SS
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    dr = ImageDraw.Draw(img)
    for cell in range(4):
        ox, oy = (cell % 2) * S / 2, (cell // 2) * S / 2
        for b in range(5):
            x0, y0 = ox + S / 4 + rng.normal(0, S * 0.03), oy + S / 2 - 2
            a = -math.pi / 2 + rng.normal(0, 0.25)
            L = S * rng.uniform(0.3, 0.44)
            pts = [(x0 + math.cos(a) * L * t, y0 + math.sin(a) * L * t) for t in np.linspace(0, 1, 30)]
            dr.line(pts, fill=rgb((0.30, 0.22, 0.15)) + (255,), width=int(2.5 * SS))
            for (px, py) in pts[4:]:
                for s in (-1, 1):
                    la = a + s * rng.uniform(0.6, 1.2)
                    ln = rng.uniform(7, 12) * SS
                    dr.line([(px, py), (px + math.cos(la) * ln, py + math.sin(la) * ln)], fill=rgb(jitter((0.16, 0.26, 0.10), rng)) + (255,), width=SS * 2)
                if rng.random() < 0.45:   # white bells
                    r = rng.uniform(2.2, 3.4) * SS
                    fx, fy = px + rng.normal(0, 6 * SS), py + rng.normal(0, 6 * SS)
                    dr.ellipse([fx - r, fy - r, fx + r, fy + r], fill=rgb(jitter((0.90, 0.88, 0.84), rng, 0.04)) + (255,))
    return finish_card(img, size)


def draw_juniper(size=1024, seed=22):
    """Juniperus communis / oxycedrus: stiff prickly needles in threes, grey-green with a bluish bloom."""
    rng = np.random.default_rng(seed)
    S = size * SS
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    dr = ImageDraw.Draw(img)
    for cell in range(4):
        ox, oy = (cell % 2) * S / 2, (cell // 2) * S / 2

        def twig(x, y, a, L, d):
            pts = [(x + math.cos(a) * L * t, y + math.sin(a) * L * t) for t in np.linspace(0, 1, 18)]
            dr.line(pts, fill=rgb((0.32, 0.25, 0.18)) + (255,), width=int((d + 1.5) * SS))
            for (px, py) in pts[1:]:
                for s in (-1, 0, 1):
                    la = a + s * 0.9 + rng.normal(0, 0.15) - 0.4 * (s == 0)
                    ln = rng.uniform(10, 16) * SS
                    dr.line([(px, py), (px + math.cos(la) * ln, py + math.sin(la) * ln)], fill=rgb(jitter((0.22, 0.32, 0.24), rng, 0.08)) + (255,), width=SS * 2)
            if d > 0:
                for k in range(3):
                    t = rng.uniform(0.3, 0.8)
                    bx, by = pts[int(t * 17)]
                    twig(bx, by, a + rng.choice([-1, 1]) * rng.uniform(0.4, 0.8), L * 0.5, d - 1)
        twig(ox + S / 4, oy + S / 2 - 2, -math.pi / 2 + rng.normal(0, 0.1), S * 0.42, 2)
    return finish_card(img, size)


def draw_bramble(size=1024, seed=23):
    """Rubus ulmifolius in March: arching purplish prickly canes, some overwintered dark trifoliate/
    5-foliate leaves (semi-evergreen), a few fresh pale shoots."""
    rng = np.random.default_rng(seed)
    S = size * SS
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    dr = ImageDraw.Draw(img)
    for _ in range(14):
        x0 = rng.uniform(0.1, 0.9) * S
        a = -math.pi / 2 + rng.normal(0, 0.5)
        L = S * rng.uniform(0.5, 0.95)
        pts = []
        for t in np.linspace(0, 1, 30):
            pts.append((x0 + math.cos(a) * L * t + (t ** 2) * L * 0.35 * np.sign(math.cos(a) + 1e-3), S - 2 + math.sin(a) * L * t + (t ** 2) * L * 0.55))
        dr.line(pts, fill=rgb(jitter((0.36, 0.20, 0.20), rng, 0.05)) + (255,), width=int(3.5 * SS))
        for i, (px, py) in enumerate(pts[3::3]):
            fresh = rng.random() < 0.25
            col = jitter((0.30, 0.42, 0.16) if fresh else (0.12, 0.20, 0.09), rng, 0.05)
            n = 3 if rng.random() < 0.6 else 5
            base = rng.uniform(0, 2 * math.pi)
            for k in range(n):
                la = base + (k - (n - 1) / 2) * 0.9
                ll = rng.uniform(26, 40) * SS * (0.8 if fresh else 1)
                dr.polygon(leaf_poly(px, py, ll, ll * 0.55, la, "ovate", 8, 0.06), fill=rgb(col) + (255,))
    return finish_card(img, size)


def draw_catkins(kind, size=1024, seed=24):
    """Bare winter twigs with catkins (March): willow (silver 'pussy willow' buds), alder (dangling
    purple-brown catkins + last year's cones), poplar (red pendulous catkins)."""
    rng = np.random.default_rng(seed)
    S = size * SS
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    dr = ImageDraw.Draw(img)
    bark = {"willow": (0.48, 0.36, 0.20), "alder": (0.22, 0.18, 0.16), "poplar": (0.40, 0.38, 0.32)}[kind]
    for cell in range(4):
        ox, oy = (cell % 2) * S / 2, (cell // 2) * S / 2

        def twig(x, y, a, L, d):
            ex, ey = x + math.cos(a) * L, y + math.sin(a) * L
            dr.line([(x, y), (ex, ey)], fill=rgb(jitter(bark, rng, 0.04)) + (255,), width=max(SS, int((d + 1) * 2 * SS)))
            if d > 0:
                for k in range(3):
                    t = rng.uniform(0.35, 0.95)
                    twig(x + (ex - x) * t, y + (ey - y) * t, a + rng.choice([-1, 1]) * rng.uniform(0.35, 0.7), L * 0.55, d - 1)
            else:
                for k in range(3):
                    t = rng.uniform(0.3, 1.0)
                    px, py = x + (ex - x) * t, y + (ey - y) * t
                    if kind == "willow":
                        r = rng.uniform(4, 6) * SS
                        dr.ellipse([px - r * 0.7, py - r * 1.3, px + r * 0.7, py + r * 1.3], fill=rgb(jitter((0.80, 0.80, 0.70), rng, 0.04)) + (255,))
                    else:
                        cl = rng.uniform(26, 44) * SS
                        col = (0.42, 0.24, 0.20) if kind == "alder" else (0.58, 0.20, 0.16)
                        dr.line([(px, py), (px + rng.normal(0, 4 * SS), py + cl)], fill=rgb(jitter(col, rng, 0.05)) + (255,), width=int(5 * SS))
        twig(ox + S / 4, oy + S / 2 - 2, -math.pi / 2 + rng.normal(0, 0.1), S * 0.24, 2)
    return finish_card(img, size)


def draw_flowers(size=1024, seed=25):
    """Early-spring ground flora atlas (4 columns, sparse in March): sweet violet (Viola odorata),
    Anemone hortensis (lilac-pink), daisy (Bellis perennis), wallflower (Erysimum cheiri, yellow, on walls)."""
    rng = np.random.default_rng(seed)
    S = size * SS
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    dr = ImageDraw.Draw(img)
    spec = [((0.36, 0.22, 0.52), 5, 0.22, 7), ((0.74, 0.56, 0.74), 10, 0.45, 9), ((0.94, 0.93, 0.88), 16, 0.30, 6), ((0.92, 0.72, 0.12), 4, 0.70, 7)]
    for ci, (petal, npet, hmax, rr) in enumerate(spec):
        x0 = ci * S / 4
        # leaves rosette
        for _ in range(26):
            bx = x0 + rng.uniform(0.15, 0.85) * S / 4
            la = -math.pi / 2 + rng.normal(0, 0.7)
            ll = rng.uniform(40, 70) * SS * (1.4 if ci == 3 else 1)
            dr.polygon(leaf_poly(bx, S - 2, ll, ll * (0.8 if ci == 0 else 0.35), la, "ovate" if ci == 0 else "lance"), fill=rgb(jitter((0.18, 0.30, 0.11), rng)) + (255,))
        for _ in range(5 if ci != 3 else 4):
            bx = x0 + rng.uniform(0.2, 0.8) * S / 4
            h = S * rng.uniform(hmax * 0.6, hmax)
            tx = bx + rng.normal(0, 10 * SS)
            dr.line([(bx, S - 2), (tx, S - h)], fill=rgb((0.24, 0.34, 0.14)) + (255,), width=int(2.5 * SS))
            heads = 1 if ci != 3 else 6
            for k in range(heads):
                hx, hy = tx + (rng.normal(0, 8 * SS) if heads > 1 else 0), S - h + k * 9 * SS
                r = rr * SS
                for p in range(npet):
                    a = p * 2 * math.pi / npet
                    px, py = hx + math.cos(a) * r, hy + math.sin(a) * r
                    dr.ellipse([px - r * 0.62, py - r * 0.62, px + r * 0.62, py + r * 0.62], fill=rgb(jitter(petal, rng, 0.04)) + (255,))
                dr.ellipse([hx - r * 0.45, hy - r * 0.45, hx + r * 0.45, hy + r * 0.45], fill=rgb((0.90, 0.75, 0.15) if ci != 1 else (0.18, 0.14, 0.24)) + (255,))
    return finish_card(img, size)


def draw_moss(size=512, seed=26):
    """Moss / lichen cushions for wall tops and north faces (alpha card, 4x1 atlas)."""
    rng = np.random.default_rng(seed)
    S = size * SS
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    dr = ImageDraw.Draw(img)
    for _ in range(900):
        x, y = rng.uniform(0.05, 0.95) * S, S - abs(rng.normal(0, 0.18)) * S
        r = rng.uniform(3, 9) * SS
        col = jitter((0.24, 0.30, 0.10) if rng.random() < 0.8 else (0.52, 0.50, 0.36), rng, 0.08)
        dr.ellipse([x - r, y - r, x + r, y + r], fill=rgb(col) + (255,))
    return finish_card(img, size)


def draw_twig_card(species, size=1024, seed=0):
    sp = SPECIES[species]
    rng = np.random.default_rng(seed)
    S = size * SS
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    dr = ImageDraw.Draw(img)
    bark = sp.get("bark", (0.24, 0.20, 0.16) if species != "olive" else (0.42, 0.40, 0.34))
    # 4 sprigs in a 2x2 atlas, each a twig from bottom-centre of its cell
    for cell in range(4):
        ox, oy = (cell % 2) * S / 2, (cell // 2) * S / 2
        base = (ox + S / 4 + rng.normal(0, S * 0.01), oy + S / 2 - S * 0.02)
        ang = -math.pi / 2 + rng.normal(0, 0.15)
        length = S * 0.42
        n_leaf = sp.get("n", 9)
        pts = [base]
        for k in range(1, 12):
            t = k / 11
            a2 = ang + math.sin(t * 3 + cell) * 0.12
            pts.append((pts[-1][0] + math.cos(a2) * length / 11, pts[-1][1] + math.sin(a2) * length / 11))
        dr.line(pts, fill=rgb(bark) + (255,), width=int(5 * SS))
        for k in range(n_leaf):
            t = 0.15 + 0.85 * k / (n_leaf - 1)
            idx = min(10, int(t * 11))
            px, py = pts[idx]
            for side in ((-1, 1) if sp["opp"] else ((-1,) if k % 2 else (1,))):
                la = ang + side * (0.75 + rng.normal(0, 0.15)) * (1 - 0.4 * t)
                sc = (0.75 + 0.35 * rng.random()) * SS * (0.8 + 0.3 * (1 - abs(t - 0.6))) * sp.get("scale", 1.0)
                L, W = sp["L"] * sc, sp["W"] * sc
                under = rng.random() < sp["under_p"]
                col = jitter(sp["under"] if under else sp["top"], rng)
                poly = leaf_poly(px, py, L, W, la, sp["shape"], sp.get("teeth", 0), sp.get("td", 0))
                dr.polygon(poly, fill=rgb(col) + (255,))
                # midrib
                ex, ey = px + math.cos(la) * L * 0.92, py + math.sin(la) * L * 0.92
                dr.line([(px, py), (ex, ey)], fill=rgb(np.array(col) * 1.25 + 0.03) + (255,), width=max(1, int(1.2 * SS)))
                if species == "chestnut":  # parallel lateral veins
                    for v in range(1, 12):
                        tv = v / 12
                        vx, vy = px + math.cos(la) * L * tv, py + math.sin(la) * L * tv
                        for s2 in (-1, 1):
                            va = la + s2 * 0.9
                            dr.line([(vx, vy), (vx + math.cos(va) * W * 0.45, vy + math.sin(va) * W * 0.45)],
                                    fill=rgb(np.array(col) * 1.18) + (255,), width=max(1, SS))
        # terminal leaf
        px, py = pts[-1]
        col = jitter(sp["top"], rng)
        dr.polygon(leaf_poly(px, py, sp["L"] * SS, sp["W"] * SS, ang, sp["shape"], sp.get("teeth", 0), sp.get("td", 0)), fill=rgb(col) + (255,))
    return finish_card(img, size)


def draw_cypress(size=1024, seed=3):
    """Cupressus sempervirens: dense upright scale-leaf sprays, dark green, fine texture."""
    rng = np.random.default_rng(seed)
    S = size * SS
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    dr = ImageDraw.Draw(img)

    def spray(x, y, a, L, depth):
        ex, ey = x + math.cos(a) * L, y + math.sin(a) * L
        col = jitter((0.10, 0.17, 0.09) if depth > 1 else (0.16, 0.25, 0.12), rng, 0.08)
        dr.line([(x, y), (ex, ey)], fill=rgb(col) + (255,), width=max(2, int((depth + 1.6) * SS * 1.6)))
        # scale leaves = little bumps along the axis
        for k in range(int(L / (4 * SS))):
            t = k / max(1, int(L / (4 * SS)))
            bx, by = x + (ex - x) * t, y + (ey - y) * t
            r = (depth + 1.2) * SS * 1.3
            dr.ellipse([bx - r, by - r, bx + r, by + r], fill=rgb(jitter(col, rng, 0.1)) + (255,))
        if depth > 0:
            n = 7
            for k in range(1, n):
                t = k / n
                bx, by = x + (ex - x) * t, y + (ey - y) * t
                for s in (-1, 1):
                    spray(bx, by, a + s * (0.55 + rng.normal(0, 0.08)), L * (0.42 - 0.18 * t), depth - 1)

    for cell in range(4):
        ox, oy = (cell % 2) * S / 2, (cell // 2) * S / 2
        spray(ox + S / 4, oy + S / 2 - 4 * SS, -math.pi / 2 + rng.normal(0, 0.05), S * 0.44, 2)
    return finish_card(img, size)


def draw_palmate(kind, size=1024, seed=5):
    """vine (Vitis vinifera, 5-lobed, toothed) / ivy (Hedera helix, 3-5 lobed, glossy dark)."""
    rng = np.random.default_rng(seed)
    S = size * SS
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    dr = ImageDraw.Draw(img)
    top = (0.30, 0.42, 0.14) if kind == "vine" else (0.10, 0.18, 0.08)
    for cell in range(4):
        ox, oy = (cell % 2) * S / 2, (cell // 2) * S / 2
        # stem
        sx, sy = ox + S * 0.06, oy + S * 0.44
        stem = [(sx, sy)]
        for k in range(10):
            stem.append((stem[-1][0] + S * 0.038, stem[-1][1] - S * 0.032 + rng.normal(0, S * 0.006)))
        dr.line(stem, fill=rgb((0.30, 0.22, 0.14)) + (255,), width=int(4 * SS))
        for k, (px, py) in enumerate(stem[2::2]):
            r = S * (0.10 if kind == "vine" else 0.085) * (0.8 + 0.4 * rng.random())
            a0 = rng.uniform(-0.6, 0.6) + (-math.pi / 2 if k % 2 else math.pi / 2) * 0.6
            cx, cy = px + math.cos(a0 - math.pi / 2) * r * 0.9, py + math.sin(a0 - math.pi / 2) * r * 0.9
            col = jitter(top, rng)
            lobes = 5 if kind == "vine" or rng.random() < 0.5 else 3
            for li in range(lobes):
                la = a0 - math.pi / 2 + (li - (lobes - 1) / 2) * (1.15 if lobes == 3 else 0.72)
                ll = r * (1.0 if li == (lobes - 1) // 2 else 0.78)
                dr.polygon(leaf_poly(cx, cy, ll, ll * 0.95, la, "ovate", 7 if kind == "vine" else 0, 0.12 if kind == "vine" else 0), fill=rgb(col) + (255,))
            dr.ellipse([cx - r * 0.45, cy - r * 0.45, cx + r * 0.45, cy + r * 0.45], fill=rgb(col) + (255,))
            for li in range(lobes):  # main veins
                la = a0 - math.pi / 2 + (li - (lobes - 1) / 2) * (1.15 if lobes == 3 else 0.72)
                dr.line([(cx, cy), (cx + math.cos(la) * r * 0.85, cy + math.sin(la) * r * 0.85)],
                        fill=rgb(np.array(col) * (1.3 if kind == "vine" else 1.7) + 0.02) + (255,), width=max(1, int(1.5 * SS)))
    return finish_card(img, size)


def draw_grass(size=1024, seed=9, clover=False):
    rng = np.random.default_rng(seed)
    S = size * SS
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    dr = ImageDraw.Draw(img)
    if clover:
        for _ in range(70):
            x, y = rng.uniform(0.08, 0.92) * S, rng.uniform(0.35, 0.95) * S
            col = jitter((0.20, 0.33, 0.12), rng)
            dr.line([(x, S), (x + rng.normal(0, 8 * SS), y)], fill=rgb((0.25, 0.35, 0.15)) + (255,), width=SS * 2)
            r = rng.uniform(14, 24) * SS
            for k in range(3):
                a = k * 2 * math.pi / 3 + rng.uniform(0, 1)
                cx, cy = x + math.cos(a) * r * 0.7, y + math.sin(a) * r * 0.7
                dr.ellipse([cx - r * 0.62, cy - r * 0.62, cx + r * 0.62, cy + r * 0.62], fill=rgb(col) + (255,))
                dr.arc([cx - r * 0.35, cy - r * 0.35, cx + r * 0.35, cy + r * 0.35], 0, 300, fill=rgb(np.array(col) * 1.5) + (255,), width=SS)
        return finish_card(img, size)
    # 4 vertical strips (atlas columns): dense grass, tall grass, grass with seed heads, dry grass
    for col_i in range(4):
        x0 = col_i * S / 4
        for _ in range(140 if col_i < 2 else 90):
            bx = x0 + rng.uniform(0.06, 0.94) * S / 4
            h = S * rng.uniform(0.35, 0.95) * (0.6 if col_i == 0 else 1)
            lean = rng.normal(0, 0.18)
            base = (0.22, 0.32, 0.12) if col_i != 3 else (0.48, 0.42, 0.24)
            colr = jitter(base, rng, 0.12)
            w = rng.uniform(3, 7) * SS
            pts = []
            for k in range(13):
                t = k / 12
                pts.append((bx + lean * h * t * t, S - h * t))
            poly = [(p[0] - w * (1 - k / 12) / 2, p[1]) for k, p in enumerate(pts)] + [(p[0] + w * (1 - k / 12) / 2, p[1]) for k, p in reversed(list(enumerate(pts)))]
            dr.polygon(poly, fill=rgb(colr) + (255,))
            if col_i == 2 and rng.random() < 0.35:   # panicle seed head
                tx, ty = pts[-1]
                for k in range(10):
                    sy = ty + k * 6 * SS
                    for s in (-1, 1):
                        dr.line([(tx, sy), (tx + s * rng.uniform(6, 16) * SS, sy - rng.uniform(4, 12) * SS)], fill=rgb((0.55, 0.50, 0.32)) + (255,), width=SS)
    return finish_card(img, size)


def draw_broom(size=1024, seed=12):
    """Spartium junceum: erect rush-like green stems, nearly leafless (no flowers in early April)."""
    rng = np.random.default_rng(seed)
    S = size * SS
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    dr = ImageDraw.Draw(img)
    for _ in range(160):
        bx = S / 2 + rng.normal(0, S * 0.12)
        a = -math.pi / 2 + rng.normal(0, 0.28)
        L = S * rng.uniform(0.4, 0.95)
        ex, ey = bx + math.cos(a) * L, S + math.sin(a) * L
        mx, my = (bx + ex) / 2 + rng.normal(0, S * 0.02), (S + ey) / 2
        col = jitter((0.24, 0.36, 0.14), rng, 0.1)
        dr.line([(bx, S), (mx, my), (ex, ey)], fill=rgb(col) + (255,), width=int(rng.uniform(2.5, 4.5) * SS))
    return finish_card(img, size)


# --------------------------------------------------------------- fire / smoke / embers
def ramp_fire(i):
    # black-body-ish ramp: deep red -> orange -> yellow -> near white core
    stops = [(0.0, (0, 0, 0)), (0.25, (0.45, 0.04, 0.0)), (0.5, (0.95, 0.30, 0.03)), (0.75, (1.0, 0.66, 0.18)), (1.0, (1.0, 0.95, 0.75))]
    out = np.zeros(i.shape + (3,), np.float32)
    for (a, ca), (b, cb) in zip(stops, stops[1:]):
        m = (i >= a) & (i <= b)
        t = ((i - a) / (b - a))[m][:, None]
        out[m] = np.array(ca) * (1 - t) + np.array(cb) * t
    return out


def flipbook(kind, size=2048, grid=8, seed=40):
    fs = size // grid
    N = grid * grid
    tex = fbm(fs, 6, 3, seed=seed)          # tileable -> scrolling loops seamlessly
    tex2 = fbm(fs, 5, 5, seed=seed + 1)
    ys, xs = np.mgrid[0:fs, 0:fs].astype(np.float32) / fs
    sheet = np.zeros((size, size, 4), np.float32)
    for f in range(N):
        t = f / N
        shift = int(t * fs) % fs
        n1 = np.roll(tex, -shift * 2 % fs, axis=0)      # scroll up 2 periods per loop
        n2 = np.roll(np.roll(tex2, -shift * 3 % fs, axis=0), int(math.sin(t * 2 * math.pi) * 6), axis=1)
        if kind == "fire":
            cx = 0.5 + (n2 - 0.5) * 0.18
            width = 0.30 * (1 - ys) ** 0.25 * np.clip(ys * 3.0, 0, 1) ** 0.5   # widest near base (ys=1 bottom)
            width = 0.14 + 0.30 * np.clip(ys, 0, 1) ** 0.7
            d = np.abs(xs - cx) / np.maximum(width, 1e-3)
            body = np.clip(1 - d * d, 0, 1) * np.clip(ys * 1.1 + 0.05, 0, 1)
            inten = np.clip(body * 2.0 - (1 - n1) * 0.75 + (n2 - 0.5) * 0.3, 0, 1) ** 1.1
            inten *= np.clip((ys - 0.02) * 6, 0, 1) * np.clip((1 - ys) * 12, 0, 1) * np.clip((1 - np.abs(xs - 0.5) * 2) * 6, 0, 1)
            col = ramp_fire(inten)
            frame = np.dstack([col, np.clip(inten * 1.3, 0, 1)])
        else:  # smoke: soft billows rising and widening, fading at top
            cx = 0.5 + (n2 - 0.5) * 0.25
            width = 0.16 + 0.30 * (1 - ys)
            d = np.abs(xs - cx) / width
            dens = np.clip(1 - d * d, 0, 1) ** 0.6 * np.clip(n1 * 2.2 - 0.45, 0, 1) * 1.6
            dens *= np.clip(ys * 3, 0, 1) * np.clip((1 - ys) * 1.5, 0, 1) ** 0.6 * np.clip((1 - np.abs(xs - 0.5) * 2) * 5, 0, 1)
            g = 0.16 + 0.22 * n2
            frame = np.dstack([g, g * 0.97, g * 0.95, np.clip(dens, 0, 1) * 0.9])
        r, c = divmod(f, grid)
        sheet[r * fs:(r + 1) * fs, c * fs:(c + 1) * fs] = frame
    return Image.fromarray((np.clip(sheet, 0, 1) * 255).astype(np.uint8), "RGBA")


def embers(size=512, grid=4, seed=50):
    rng = np.random.default_rng(seed)
    fs = size // grid
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    dr = ImageDraw.Draw(img)
    for f in range(grid * grid):
        r, c = divmod(f, grid)
        cx, cy = c * fs + fs / 2, r * fs + fs / 2
        if f < 8:  # round glows of varying size
            rad = fs * (0.08 + 0.04 * (f % 4))
            for k in range(12, 0, -1):
                t = k / 12
                col = ramp_fire(np.array([1 - t * 0.7]))[0]
                dr.ellipse([cx - rad * t * 2, cy - rad * t * 2, cx + rad * t * 2, cy + rad * t * 2], fill=rgb(col) + (int(255 * (1 - t) ** 1.5),))
        else:      # streaks (motion-blurred sparks)
            ln = fs * (0.25 + 0.05 * (f % 4))
            for k in range(8, 0, -1):
                t = k / 8
                col = ramp_fire(np.array([1 - t * 0.6]))[0]
                dr.line([(cx, cy - ln / 2), (cx, cy + ln / 2)], fill=rgb(col) + (int(255 * (1 - t) ** 1.2),), width=max(1, int(t * 7)))
    return img.filter(ImageFilter.GaussianBlur(0.8))


def char_ember(size=1024, seed=60):
    cr = voronoi_edges(size, 220, seed=seed)
    n = fbm(size, 5, 6, seed=seed + 1)
    m = np.clip(1 - cr / 0.07, 0, 1) * np.clip((n - 0.45) * 5, 0, 1)
    m = np.maximum(m, np.clip((n - 0.68) * 4, 0, 1) * 0.5)
    return Image.fromarray((m * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.5))


def vair(size=1024, seed=70):
    """Heraldic/real vair: rows of alternating blue-grey back pelts and white belly pelts."""
    rng = np.random.default_rng(seed)
    S = size
    img = Image.new("RGB", (S, S), rgb((0.86, 0.85, 0.80)))
    dr = ImageDraw.Draw(img)
    rows, cols = 6, 6
    ph, pw = S / rows, S / cols
    for r in range(rows):
        off = (pw / 2) if r % 2 else 0
        for c in range(-1, cols + 1):
            x = c * pw + off
            y = r * ph
            poly = [(x, y), (x + pw * 0.5, y), (x + pw * 0.5, y + ph * 0.55), (x + pw * 0.25, y + ph), (x, y + ph * 0.55)]
            poly = [(px - pw * 0.25, py) for px, py in poly]
            dr.polygon(poly, fill=rgb(jitter((0.38, 0.42, 0.50), rng, 0.05)))
    a = np.asarray(img, np.float32) / 255
    strands = fbm(S, 6, 32, seed=seed + 1)
    a *= (0.80 + 0.35 * strands)[..., None]
    return Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8))


# --------------------------------------------------------------- decals
def decal(kind, size=1024, seed=80):
    ys, xs = np.mgrid[0:size, 0:size].astype(np.float32) / size
    n = fbm(size, 6, 4, seed=seed)
    n2 = fbm(size, 4, 12, seed=seed + 1)
    edge = np.clip(np.minimum.reduce([xs, 1 - xs, ys, 1 - ys]) * 8, 0, 1)
    if kind == "soot":      # plume above a window/door: rises and spreads
        d = np.abs(xs - 0.5) / (0.18 + 0.32 * (1 - ys))
        a = np.clip(1 - d, 0, 1) ** 0.7 * np.clip(ys * 1.6, 0, 1) * np.clip((n - 0.25) * 2.2, 0, 1)
        col = (0.03, 0.028, 0.026)
    elif kind == "grime":   # rain streaks below sills
        streak = fbm(size, 4, 24, seed=seed + 2)
        streak = np.asarray(Image.fromarray((streak * 255).astype(np.uint8)).resize((size, size)).filter(ImageFilter.BoxBlur(0)), np.float32) / 255
        col_streak = np.tile(streak[:1, :], (size, 1))
        a = np.clip((col_streak - 0.45) * 3, 0, 1) * (1 - ys) ** 0.8 * np.clip((n - 0.3) * 2, 0, 1) * 0.75
        col = (0.12, 0.11, 0.09)
    elif kind == "moss":    # lichen/moss patch for bases of walls and north faces
        a = np.clip((n - 0.48) * 4, 0, 1) * np.clip((n2 - 0.3) * 3, 0, 1) * np.clip(ys * 1.4 - 0.1, 0, 1)
        col = (0.22, 0.28, 0.12)
    elif kind == "cracks":
        cr = voronoi_edges(size, 25, seed=seed + 3)
        a = np.clip(1 - cr / 0.025, 0, 1) * np.clip((n - 0.42) * 4, 0, 1)
        col = (0.06, 0.05, 0.045)
    elif kind == "scorch":  # radial burn mark for floors/walls hit by fire
        d = np.sqrt((xs - 0.5) ** 2 + (ys - 0.5) ** 2) * 2
        a = np.clip(1 - d - (n - 0.5) * 0.6, 0, 1) ** 0.8
        col = (0.025, 0.022, 0.02)
    a *= edge
    rgbv = np.zeros((size, size, 3), np.float32) + np.array(col) * (0.8 + 0.4 * n2)[..., None]
    return Image.fromarray((np.dstack([np.clip(rgbv, 0, 1), np.clip(a, 0, 1)]) * 255).astype(np.uint8), "RGBA")


# --------------------------------------------------------------- main
def save_card(pack, name, card, note, normal=True):
    d = os.path.join(OUT, pack, name)
    os.makedirs(d, exist_ok=True)
    card.save(os.path.join(d, f"{name}_albedo.png"), optimize=True)
    if normal:
        normal_from_alpha(card).save(os.path.join(d, f"{name}_normal.jpg"), quality=88)
    meta = {"surface": name, "pack": pack, "source": "MERCY procedural", "authors": "MERCY project (generated by gen_procedural_textures.py)",
            "licence": "CC0 1.0", "res": card.size[0], "note": note}
    json.dump(meta, open(os.path.join(d, "source.json"), "w"), indent=1)
    return meta


def update_pack_json(pack, metas):
    pj = os.path.join(OUT, pack, "pack.json")
    old = json.load(open(pj)) if os.path.exists(pj) else {"pack": pack, "version": PACK_VERSION, "surfaces": []}
    names = {m["surface"] for m in metas}
    old["surfaces"] = [s for s in old["surfaces"] if s and s.get("surface") not in names] + metas
    old["version"] = PACK_VERSION
    json.dump(old, open(pj, "w"), indent=1)


def main():
    want = set(sys.argv[1:])
    def on(n):
        return not want or n in want
    fol = []
    if on("grass"): fol.append(save_card("grass_foliage", "grass_cards", draw_grass(1024), "4 columns: short, tall, seed heads, dry"))
    if on("clover"): fol.append(save_card("grass_foliage", "clover_cards", draw_grass(512, clover=True), "Trifolium clumps"))
    if on("ivy"): fol.append(save_card("grass_foliage", "ivy_cards", draw_palmate("ivy"), "Hedera helix sprigs, 2x2 atlas"))
    if on("vine"): fol.append(save_card("grass_foliage", "vine_leaves", draw_palmate("vine", seed=6), "Vitis vinifera sprigs, 2x2 atlas"))
    if on("olive"): fol.append(save_card("grass_foliage", "olive_leaves", draw_twig_card("olive", seed=1), "Olea europaea twigs, 2x2 atlas"))
    if on("holm_oak"): fol.append(save_card("grass_foliage", "holm_oak_leaves", draw_twig_card("holm_oak", seed=2), "Quercus ilex twigs, 2x2 atlas"))
    if on("chestnut"): fol.append(save_card("grass_foliage", "chestnut_leaves", draw_twig_card("chestnut", seed=3), "Castanea sativa twigs, 2x2 atlas"))
    if on("cypress"): fol.append(save_card("grass_foliage", "cypress_sprays", draw_cypress(), "Cupressus sempervirens sprays, 2x2 atlas"))
    if on("broom"): fol.append(save_card("grass_foliage", "broom_sprigs", draw_broom(), "Spartium junceum, no flowers (Holy Week)"))
    if on("downy_oak"): fol.append(save_card("grass_foliage", "downy_oak_leaves", draw_twig_card("downy_oak", seed=31), "Quercus pubescens, marcescent dry leaves (March)"))
    if on("strawberry_tree"): fol.append(save_card("grass_foliage", "strawberry_tree_leaves", draw_twig_card("strawberry_tree", seed=32), "Arbutus unedo, evergreen"))
    if on("tree_heath"): fol.append(save_card("grass_foliage", "tree_heath_sprigs", draw_tree_heath(), "Erica arborea, white flowers March-April"))
    if on("juniper"): fol.append(save_card("grass_foliage", "juniper_sprigs", draw_juniper(), "Juniperus communis/oxycedrus"))
    if on("bramble"): fol.append(save_card("grass_foliage", "bramble_canes", draw_bramble(), "Rubus ulmifolius, March, semi-evergreen"))
    for k in ("willow", "alder", "poplar"):
        if on(k): fol.append(save_card("grass_foliage", f"{k}_catkins", draw_catkins(k, seed=40 + len(k)), f"{k}: bare twigs with March catkins"))
    if on("flowers"): fol.append(save_card("grass_foliage", "spring_flowers", draw_flowers(), "4 cols: violet, Anemone hortensis, daisy, wallflower"))
    if on("moss"): fol.append(save_card("grass_foliage", "moss_cushions", draw_moss(), "moss/lichen cushions"))
    if fol: update_pack_json("grass_foliage", fol)
    fx = []
    if on("fire"): fx.append(save_card("fire_smoke", "fire_flipbook", flipbook("fire"), "8x8 flipbook 64 frames, loops; rgb=colour a=intensity (use additive or premult)", normal=False))
    if on("smoke"): fx.append(save_card("fire_smoke", "smoke_flipbook", flipbook("smoke", seed=44), "8x8 flipbook 64 frames, loops; alpha blend", normal=False))
    if on("embers"): fx.append(save_card("fire_smoke", "embers_sheet", embers(), "4x4: 8 glows + 8 streaks", normal=False))
    if on("char_ember"):
        d = os.path.join(OUT, "fire_smoke", "char_ember"); os.makedirs(d, exist_ok=True)
        char_ember().save(os.path.join(d, "char_ember_emit.png"), optimize=True)
        m = {"surface": "char_ember", "pack": "fire_smoke", "source": "MERCY procedural", "authors": "MERCY project", "licence": "CC0 1.0", "res": 1024, "note": "tiling ember-crack emission mask"}
        json.dump(m, open(os.path.join(d, "source.json"), "w"), indent=1); fx.append(m)
    if fx: update_pack_json("fire_smoke", fx)
    if on("vair"):
        d = os.path.join(OUT, "fabric", "vair_fur"); os.makedirs(d, exist_ok=True)
        v = vair(); v.save(os.path.join(d, "vair_fur_albedo.jpg"), quality=88)
        h = Image.fromarray((fbm(1024, 6, 32, seed=71) * 255).astype(np.uint8))
        gy, gx = np.gradient(np.asarray(h, np.float32) / 255)
        nn = np.dstack([-gx * 8, gy * 8, np.ones_like(gx)]); nn /= np.linalg.norm(nn, axis=2, keepdims=True)
        Image.fromarray(((nn * 0.5 + 0.5) * 255).astype(np.uint8)).save(os.path.join(d, "vair_fur_normal.jpg"), quality=88)
        Image.merge("RGB", [Image.new("L", (512, 512), 255), Image.new("L", (512, 512), 235), Image.new("L", (512, 512), 0)]).save(os.path.join(d, "vair_fur_orm.jpg"), quality=88)
        m = {"surface": "vair_fur", "pack": "fabric", "source": "MERCY procedural", "authors": "MERCY project", "licence": "CC0 1.0", "res": 1024, "tile_m": 0.4, "note": "vair pelts"}
        json.dump(m, open(os.path.join(d, "source.json"), "w"), indent=1)
        update_pack_json("fabric", [m])
    dec = []
    for k in ("soot", "grime", "moss", "cracks", "scorch"):
        if on("decals") or on(k):
            dec.append(save_card("decals", f"decal_{k}", decal(k, seed=80 + len(dec) * 7), f"{k} decal (Decal node albedo+alpha)", normal=False))
    if dec: update_pack_json("decals", dec)


if __name__ == "__main__":
    main()
