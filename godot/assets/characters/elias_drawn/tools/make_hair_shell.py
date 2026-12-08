"""Elias drawn hair, v2: ONE solid hair shell with sculpted curl clumps and a painted texture (approved target
docs/character-bible/elias/model_target_approved.png: short, thick, curly, ear length, one dark-brown mass).
The v1 lock ribbons (make_hair.py) left forehead skin showing through the gaps and read as spikes.

    blender -b --factory-startup --python make_hair_shell.py -- <out.glb> <out_tex.png>

Geometry: the scalp ellipsoid (same fit as make_hair.py) offset outward, with ~60 curl clumps sculpted as bumps;
the lower edge follows the clumps, so the fringe and the nape end in a scalloped curl line instead of a cut.
Texture: painted in the same pass from the same clump layout - each clump a flat mid-brown shape with a light
crescent on its upper side, a dark lower lip and an ink line where two clumps meet (2-3 flat values + ink).
"""
import bpy, bmesh, math, random, sys
import numpy as np
from mathutils import Vector

args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
out = args[0] if args else "hair_drawn.glb"
out_tex = args[1] if len(args) > 1 else "hair_drawn.png"
random.seed(11)
C = np.array((0.0, -0.058, 1.622))
R = np.array((0.084, 0.100, 0.104))


def surf(d):
    """points on the ellipsoid along unit directions d (N,3) + outward normals"""
    t = 1.0 / np.sqrt(((d / R) ** 2).sum(-1))
    p = C + d * t[:, None]
    n = (p - C) / R ** 2
    return p, n / np.linalg.norm(n, axis=-1, keepdims=True)


def hairline(p):
    """signed height above the hairline (m): >0 inside the hair region"""
    front = -(p[:, 1] - C[1]) / R[1]
    side = np.abs(p[:, 0] - C[0]) / R[0]
    z = p[:, 2]
    lim = np.full(len(p), 1.548)                          # nape
    s = (side > 0.7) & (front > -0.3)
    lim[s] = 1.598 - 0.02 * np.clip(front[s], 0, 1)      # over the top of the ears
    f = front > 0.5
    lim[f] = 1.640 - 0.035 * side[f]   # messy fringe over the forehead (target)                      # forehead, dipping at the temples
    return z - lim


def dirs(az, el):
    return np.stack([np.sin(az) * np.cos(el), np.cos(az) * np.cos(el), np.sin(el)], -1)


# ---- curl clump layout (poisson-ish on the hair region, a row placed along the hairline for the scallops)
cand = dirs(np.random.default_rng(3).uniform(-np.pi, np.pi, 6000), np.arcsin(np.random.default_rng(4).uniform(-0.9, 1, 6000)))
cp, cn = surf(cand)
hl = hairline(cp)
centers, radii, heights = [], [], []
order = np.argsort(-np.abs(hl + 0.006))[::-1]           # hairline row first, then fill
for i in order:
    if hl[i] < -0.010:
        continue
    r = random.uniform(0.018, 0.034) if hl[i] > 0.01 else random.uniform(0.016, 0.024)
    if any(np.linalg.norm(cp[i] - c) < 0.72 * (r + rr) for c, rr in zip(centers, radii)):
        continue
    centers.append(cp[i]); radii.append(r); heights.append(random.uniform(0.0, 0.002))   # smooth under-layer
centers = np.array(centers); radii = np.array(radii); heights = np.array(heights)
print("CLUMPS", len(centers))


def clump_field(p):
    """nearest / second-nearest clump: index, normalised distance d1/r, edge gap (d2-d1)"""
    d = np.linalg.norm(p[:, None, :] - centers[None], axis=-1) / radii[None]
    o = np.argsort(d, axis=1)
    i1 = o[:, 0]
    d1 = d[np.arange(len(p)), i1]
    d2 = d[np.arange(len(p)), o[:, 1]]
    return i1, d1, d2 - d1


# ---- mesh: lat/long grid (exact UVs), pole cap
NU, NV = 160, 72
EL0, EL1 = -0.95, 1.50
az = np.linspace(-np.pi, np.pi, NU + 1)
el = np.linspace(EL0, EL1, NV + 1)
AZ, EL = np.meshgrid(az, el)
D = dirs(AZ.ravel(), EL.ravel())
P, N = surf(D)
i1, d1, gap = clump_field(P)
bump = heights[i1] * np.clip(1 - d1 ** 2, 0, 1) ** 1.5
h = hairline(P)
inside = (h > 0) | ((d1 < 0.95) & (hairline(centers[i1]) > -0.012))
edge_t = np.clip((h + 0.012) / 0.03, 0, 1)
lift = 0.006 + 0.016 * edge_t + bump * (0.55 + 0.45 * edge_t)
V = P + N * lift[:, None]
U_ = (AZ.ravel() + np.pi) / (2 * np.pi)
V_ = (EL.ravel() - EL0) / (EL1 - EL0)

bm = bmesh.new()
uvl = bm.loops.layers.uv.new("UVMap")
verts = [bm.verts.new(Vector(v)) for v in V]
keep = inside.reshape(NV + 1, NU + 1)
for j in range(NV):
    for k in range(NU):
        ids = [j * (NU + 1) + k, j * (NU + 1) + k + 1, (j + 1) * (NU + 1) + k + 1, (j + 1) * (NU + 1) + k]
        if sum(inside[q] for q in ids) < 3:
            continue
        f = bm.faces.new([verts[q] for q in ids])
        for l, q in zip(f.loops, ids):
            l[uvl].uv = (U_[q], V_[q])
top = bm.verts.new(Vector(surf(np.array([[0, 0, 1.0]]))[0][0] + np.array([0, 0, 0.016])))
for k in range(NU):
    ids = [NV * (NU + 1) + k, NV * (NU + 1) + k + 1]
    f = bm.faces.new([verts[ids[0]], verts[ids[1]], top])
    for l, uv in zip(f.loops, [(U_[ids[0]], 1.0), (U_[ids[1]], 1.0), (U_[ids[0]], 1.0)]):
        l[uvl].uv = uv
loose = [v for v in bm.verts if not v.link_faces]
bmesh.ops.delete(bm, geom=loose, context="VERTS")
bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
me = bpy.data.meshes.new("hair_shell")
bm.to_mesh(me)
bm.free()
obj = bpy.data.objects.new("elias_hair_drawn", me)
bpy.context.scene.collection.objects.link(obj)
mod = obj.modifiers.new("solid", "SOLIDIFY")
mod.thickness = 0.004
mod.offset = -1
bpy.ops.object.select_all(action="DESELECT")
obj.select_set(True)
bpy.context.view_layer.objects.active = obj
bpy.ops.object.modifier_apply(modifier="solid")
for p in me.polygons:
    p.use_smooth = True
me.materials.append(bpy.data.materials.new("hair_drawn"))
# ---- v3 LOCKS (lead review: the clump shell read as a helmet / turtle shell). The shell is now only the dark
# under-layer; ~130 chunky tapered locks (triangular section, ridge out) lie over it, combed from the crown,
# falling over the forehead, ears and nape with curled tips - an irregular, tousled silhouette like the target.
# UVs: u = root->tip along a gradient band at the bottom of the texture (v<0.016 normal, v 0.016-0.031 highlight).
tb = bmesh.new()
tb.from_mesh(me)
tuv = tb.loops.layers.uv.verify()
rng_t = random.Random(5)
crown = C + np.array([0.0, 0.035, R[2] * 0.97])
cand = dirs(np.random.default_rng(13).uniform(-np.pi, np.pi, 8000), np.arcsin(np.random.default_rng(14).uniform(-0.8, 1, 8000)))
rp, rn = surf(cand)
roots = []
for i in np.argsort(rp[:, 2])[::-1]:          # crown first
    if hairline(rp[i:i + 1])[0] < 0.004:
        continue
    if any(np.linalg.norm(rp[i] - q) < 0.021 for q in roots):
        continue
    roots.append(rp[i])
print("LOCKS", len(roots))


def onsurf(p, lift):
    d = p - C
    d /= np.linalg.norm(d)
    q, n = surf(d[None])
    return q[0] + n[0] * lift, n[0]


nlock = 0
for r0 in roots:
    r0 = np.array(r0)
    front = -(r0[1] - C[1]) / R[1]
    side_k = abs(r0[0] - C[0]) / R[0]
    L = rng_t.uniform(0.050, 0.080)
    zmin = 1.50
    if front > 0.35 and side_k < 0.75:
        zmin = 1.634                     # fringe: stops above the brows
        L *= 0.8
    elif side_k > 0.6 and front > -0.4:
        zmin = 1.556                     # over the ear tops, ear length
    curl = rng_t.choice((-1, 1)) * rng_t.uniform(0.6, 1.6)
    w0 = rng_t.uniform(0.013, 0.020)
    hi = rng_t.random() < 0.18 and r0[2] > 1.67
    pts = []
    p = r0.copy()
    lift0 = 0.007 + 0.006 * rng_t.random()
    for k in range(9):
        t = k / 8
        q, n = onsurf(p, lift0 + 0.010 * math.sin(t * 2.6) + 0.004 * t)
        pts.append((q, n))
        flow = p - crown
        flow = flow - n * (flow @ n)
        dn = np.array([0, 0, -1.0]) - n * (-n[2])
        f = 0.55 * flow / (np.linalg.norm(flow) + 1e-6) + 0.45 * dn / (np.linalg.norm(dn) + 1e-6)
        f /= np.linalg.norm(f) + 1e-6
        tang = np.cross(n, f)
        f = f * math.cos(curl * t * 0.6) + tang * math.sin(curl * t * 0.6)   # tips swirl into a curl
        p = p + f * L / 8
        if p[2] < zmin:
            p[2] = zmin
    rows = []
    tipk = 0.008 + 0.016 * rng_t.random()
    for k, (q, n) in enumerate(pts):
        t = k / 8
        tg_ = (pts[min(k + 1, 8)][0] - pts[max(k - 1, 0)][0])
        tg_ /= np.linalg.norm(tg_) + 1e-6
        sd = np.cross(n, tg_)
        sd /= np.linalg.norm(sd) + 1e-6
        w = w0 * (1 - t) ** 0.7 + 0.0012
        tip_out = n * tipk * t * t                      # tips lift off: irregular silhouette
        rows.append((tb.verts.new(Vector(q + tip_out - sd * w)), tb.verts.new(Vector(q + tip_out + sd * w)),
                     tb.verts.new(Vector(q + tip_out + n * w * 0.55)), t))
    vrow = 0.024 if hi else 0.008
    for k in range(8):
        for e0, e1 in ((0, 2), (2, 1), (1, 0)):
            fc = tb.faces.new((rows[k][e0], rows[k][e1], rows[k + 1][e1], rows[k + 1][e0]))
            for l, tt in zip(fc.loops, (rows[k][3], rows[k][3], rows[k + 1][3], rows[k + 1][3])):
                l[tuv].uv = (0.02 + 0.96 * tt, vrow)
    fc = tb.faces.new((rows[8][0], rows[8][1], rows[8][2]))
    for l in fc.loops:
        l[tuv].uv = (0.98, vrow)
    nlock += 1
bmesh.ops.recalc_face_normals(tb, faces=tb.faces)
tb.to_mesh(me)
tb.free()
print("HAIR verts", len(me.vertices), "faces", len(me.polygons))
bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", use_selection=True, export_apply=True,
                          export_materials="PLACEHOLDER", export_yup=True)
print("EXPORTED", out)

# ---- painted texture, same clump layout. Blender image rows run bottom-up = UV v, so row j <-> v=(j+.5)/H.
W, H = 1024, 512
uu = (np.arange(W) + 0.5) / W
vv = (np.arange(H) + 0.5) / H
UU, VV = np.meshgrid(uu, vv)
TP, TN = surf(dirs(UU.ravel() * 2 * np.pi - np.pi, EL0 + VV.ravel() * (EL1 - EL0)))
ti, td, tg = clump_field(TP)
hx = lambda s: np.array([int(s[i:i + 2], 16) for i in (1, 3, 5)], np.float32) / 255
mid, dark, light, ink, deep = hx("#3a271d"), hx("#2a1b14"), hx("#6b4732"), hx("#140d0a"), hx("#20140f")
off = TP - centers[ti]
up = np.array([0, 0, 1.0])
# "upper side" of each clump = away from the head centre's down direction, tangent to the surface
tn = TN
upt = up - (tn @ up)[:, None] * tn
upt /= np.linalg.norm(upt, axis=-1, keepdims=True) + 1e-6
s = (off * upt).sum(-1) / radii[ti]                       # -1 bottom .. +1 top of the clump
col = np.tile(mid, (len(TP), 1))
rng = np.random.default_rng(9)
tone = rng.uniform(-0.04, 0.04, len(centers))[ti]
col += tone[:, None]
sx = (off * np.cross(tn, upt)).sum(-1) / radii[ti]
twist = rng.uniform(-0.5, 0.5, len(centers))[ti]
col[(s + 0.35 * twist * sx < -0.15) & (tg < 0.45)] = dark    # dark comma under each curl
col[(s < -0.2) & (tg < 0.12)] = deep
brk = rng.random(len(centers))[ti] > 0.45
col[(s < -0.35) & (tg < 0.05) & brk] = ink                   # short broken ink strokes, not a grid
rr = np.hypot(s + 0.35, sx - 0.3 * twist)          # crescent: a ring arc over the top of the curl
lit = rng.random(len(centers))[ti] < 0.7
streak = (rr > 0.70) & (rr < 0.82) & (s > 0.15) & (np.abs(sx) < 0.55) & lit & (tg > 0.08)
col = np.tile(mid * 0.85, (len(TP), 1))          # v3: the shell is a plain dark under-layer under the locks
col[TP[:, 2] < 1.60] = deep
col = col.reshape(H, W, 3)
# lock gradient bands (rows 0-7 normal, 8-15 highlight), u = root -> tip
g = np.linspace(0, 1, W)[:, None]
rootc, tipc, hic = hx("#1e130d"), hx("#4a3022"), hx("#6e4a32")
normal = np.clip(rootc + (mid - rootc) * np.clip(g / 0.35, 0, 1) + (tipc - mid) * np.clip((g - 0.5) / 0.5, 0, 1), 0, 1)
hiband = np.where(((g > 0.45) & (g < 0.72)), hic, normal)
col[:8] = normal[None]
col[8:16] = hiband[None]
col = col.reshape(-1, 3)
img = bpy.data.images.new("hair_tex", W, H, alpha=True)
px = np.concatenate([np.clip(col, 0, 1), np.ones((len(col), 1))], -1).astype(np.float32)
img.pixels.foreach_set(px.ravel())
img.filepath_raw = out_tex
img.file_format = "PNG"
img.save()
print("TEX", out_tex)
