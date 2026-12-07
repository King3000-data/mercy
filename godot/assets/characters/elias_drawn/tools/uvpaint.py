"""UV-space rasteriser + 3-D noise helpers for hand-painted ('drawn') textures.

Every painted texture in MERCY's drawn style is authored the same way:
  1. export the mesh's triangle UVs + world positions/normals (export_mesh_data.py, Blender),
  2. rasterise them into UV space -> per-texel world position P, normal N, mask M (this file),
  3. 'paint' with designed functions of P/N (folds, pleats, creases, ink at hems, brush streaks) and
     hand-placed strokes in a projected space (faces, emblems) -> albedo PNG (paint_*.py).
Nothing here is a photo: all colour comes from the palette + authored marks.
"""
import numpy as np
import cv2


def rasterise(tri_uv, tri_co, tri_n, res, pad=4):
    """Return P (H,W,3), N (H,W,3), M (H,W) bool, TID (H,W) int (-1 = empty). UV v is flipped to image rows.
    Vectorised: triangle ids are drawn with cv2.fillConvexPoly (C speed), barycentrics solved per texel in numpy."""
    H = W = res
    uv = tri_uv.astype(np.float64).copy()
    uv[..., 1] = 1.0 - uv[..., 1]
    px = uv * np.array([W, H]) - 0.5
    TID = np.full((H, W), -1, np.int32)
    SH = 4
    pts = np.round(px * (1 << SH)).astype(np.int32)
    for t in range(len(pts)):
        cv2.fillConvexPoly(TID, pts[t], int(t), cv2.LINE_8, shift=SH)
    # grow ids one texel outward so edge texels are covered
    M = TID >= 0
    for _ in range(2):
        grow = cv2.dilate((TID + 1).astype(np.float32), np.ones((3, 3), np.uint8)).astype(np.int32) - 1
        TID = np.where(M, TID, grow)
        M = TID >= 0
    ys, xs = np.nonzero(M)
    t = TID[ys, xs]
    a, b, c = px[t, 0], px[t, 1], px[t, 2]
    v0 = b - a; v1 = c - a
    d = v0[:, 0] * v1[:, 1] - v1[:, 0] * v0[:, 1]
    d = np.where(np.abs(d) < 1e-12, 1e-12, d)
    wx = xs - a[:, 0]; wy = ys - a[:, 1]
    l1 = (wx * v1[:, 1] - v1[:, 0] * wy) / d
    l2 = (v0[:, 0] * wy - wx * v0[:, 1]) / d
    L = np.stack([1 - l1 - l2, l1, l2], 1)
    L = np.clip(L, -0.5, 1.5)
    P = np.zeros((H, W, 3), np.float32)
    N = np.zeros((H, W, 3), np.float32)
    P[ys, xs] = np.einsum("ki,kij->kj", L, tri_co[t])
    N[ys, xs] = np.einsum("ki,kij->kj", L, tri_n[t])
    N /= np.linalg.norm(N, axis=2, keepdims=True) + 1e-9
    return P, N, M, TID


def dilate_fill(img, M, it=8):
    """Push colours outward past island borders so mip-mapping doesn't bleed black."""
    out = img.copy()
    m = M.copy()
    k = np.ones((3, 3), np.uint8)
    for _ in range(it):
        grown = cv2.dilate(m.astype(np.uint8), k).astype(bool)
        ring = grown & ~m
        if not ring.any():
            break
        blur = cv2.blur(out * m[..., None], (3, 3))
        cnt = cv2.blur(m.astype(np.float32), (3, 3))[..., None]
        out[ring] = (blur / np.maximum(cnt, 1e-6))[ring]
        m = grown
    return out


def _hash3(ix, iy, iz, seed):
    h = (ix * 374761393 + iy * 668265263 + iz * 2147483647 + seed * 1442695041) & 0xFFFFFFFF
    h = ((h ^ (h >> 13)) * 1274126177) & 0xFFFFFFFF
    return (h & 0xFFFF).astype(np.float32) / 65535.0


def vnoise3(p, seed=0):
    """Smooth value noise on (...,3) positions (already scaled)."""
    i = np.floor(p).astype(np.int64)
    f = p - i
    f = f * f * (3 - 2 * f)
    out = 0
    for dx in (0, 1):
        for dy in (0, 1):
            for dz in (0, 1):
                w = (f[..., 0] if dx else 1 - f[..., 0]) * (f[..., 1] if dy else 1 - f[..., 1]) * (f[..., 2] if dz else 1 - f[..., 2])
                out = out + w * _hash3(i[..., 0] + dx, i[..., 1] + dy, i[..., 2] + dz, seed)
    return out


def fbm3(p, oct=3, seed=0):
    a, s, t = 0.5, 1.0, 0
    for o in range(oct):
        t = t + a * vnoise3(p * s, seed + o * 7)
        s *= 2.03
        a *= 0.5
    return t / (1 - 0.5 ** oct)


def boundary_edges(tri_co, tri_uv, ndig=4):
    """Open (hem/cuff/collar) edges in UV: edges used by exactly one triangle in 3-D. Returns list of (uvA, uvB)."""
    from collections import defaultdict
    cnt = defaultdict(int)
    store = {}
    key = lambda p: tuple(np.round(p, ndig))
    for t in range(len(tri_co)):
        for a, b in ((0, 1), (1, 2), (2, 0)):
            ka, kb = key(tri_co[t, a]), key(tri_co[t, b])
            k = (ka, kb) if ka < kb else (kb, ka)
            cnt[k] += 1
            store[k] = (tri_uv[t, a], tri_uv[t, b], tri_co[t, a], tri_co[t, b])
    return [store[k] for k, c in cnt.items() if c == 1]


def uv_seam_edges(tri_co, tri_uv, ndig=4):
    """Edges shared in 3-D but split in UV (texture seams). Returns list of (uvA,uvB) pairs (both sides)."""
    from collections import defaultdict
    occ = defaultdict(list)
    key = lambda p: tuple(np.round(p, ndig))
    for t in range(len(tri_co)):
        for a, b in ((0, 1), (1, 2), (2, 0)):
            ka, kb = key(tri_co[t, a]), key(tri_co[t, b])
            if ka < kb:
                occ[(ka, kb)].append((tri_uv[t, a], tri_uv[t, b]))
            else:
                occ[(kb, ka)].append((tri_uv[t, b], tri_uv[t, a]))
    out = []
    for k, lst in occ.items():
        if len(lst) == 2 and (np.abs(lst[0][0] - lst[1][0]).max() > 1e-4 or np.abs(lst[0][1] - lst[1][1]).max() > 1e-4):
            out += lst
    return out


def texel_size_m(P, M):
    """Approx metres per texel (median) — to convert ink widths in mm to texels."""
    dx = np.linalg.norm(P[:, 1:] - P[:, :-1], axis=2)
    ok = M[:, 1:] & M[:, :-1]
    v = dx[ok]
    v = v[v < np.percentile(v, 90)] if v.size else v
    return float(np.median(v)) if v.size else 0.001
