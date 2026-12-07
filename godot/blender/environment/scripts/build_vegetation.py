"""MERCY Tuscan vegetation (Holy Week 1300 = Easter 10 April: evergreens in full leaf,
chestnut and vine only budding, broom not yet flowering, grass green).

    blender -b --factory-startup --python godot/blender/environment/scripts/build_vegetation.py -- [species ...] [--no-render]

Per species writes godot/assets/environment/vegetation/:
  <sp>_lod0.glb      full tree: trunk/branches (bark material) + leaf cards (alpha-scissor)
  <sp>_lod1.glb      ~35% triangles: fewer branches, bigger merged cards
  <sp>_impostor.glb  2 crossed quads (4 tris) using <sp>_impostor.png
  <sp>_impostor.png  orthographic RGBA render of LOD0 (side view), 512x1024 / 1024 square
Godot: scenes/env_test/vegetation.gd sets visibility ranges LOD0 -> LOD1 -> impostor.
Real sizes (adult, cultivated/managed landscape around Monteriggioni):
  cypress  Cupressus sempervirens 'stricta'   18 m tall, crown 2.4 m
  olive    Olea europaea (pruned, vase form)   5.5 m tall, crown 5.5 m, trunk 0.45 m
  holm_oak Quercus ilex                         12 m tall, crown 10 m
  chestnut Castanea sativa (budding, April)     16 m tall, crown 12 m
  vine     Vitis vinifera on a stake (palo)     1.6 m stake, pruned head (Guyot not yet: alberello / stake)
  broom    Spartium junceum                     2.2 m clump
  grass    tufts 0.3-0.6 m (cards)
"""
import bpy, bmesh, math, os, sys, random
from mathutils import Vector, Matrix, Quaternion

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import env_lib as L  # noqa: E402

ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
NO_RENDER = "--no-render" in ARGS
WANT = [a for a in ARGS if not a.startswith("--")]
OUT = os.path.join(L.OUT_ENV, "vegetation")
os.makedirs(OUT, exist_ok=True)
STATS = {}


# ---------------------------------------------------------------- geometry helpers
class Builder:
    def __init__(self):
        self.bark = bmesh.new()
        self.leaf = bmesh.new()
        self.bark_uv = self.bark.loops.layers.uv.new("UVMap")
        self.leaf_uv = self.leaf.loops.layers.uv.new("UVMap")

    def limb(self, p0, p1, r0, r1, seg=6, v0=0.0):
        """Tapered tube from p0 to p1 (UV: u around in metres, v along in metres)."""
        d = p1 - p0
        ln = d.length
        if ln < 1e-4:
            return
        q = d.normalized().to_track_quat("Z", "Y")
        ring0, ring1 = [], []
        for i in range(seg):
            a = 2 * math.pi * i / seg
            c = Vector((math.cos(a), math.sin(a), 0))
            ring0.append(self.bark.verts.new(p0 + q @ (c * r0)))
            ring1.append(self.bark.verts.new(p1 + q @ (c * r1)))
        circ = 2 * math.pi * max(r0, 0.02)
        for i in range(seg):
            j = (i + 1) % seg
            f = self.bark.faces.new((ring0[i], ring0[j], ring1[j], ring1[i]))
            us = [i / seg * circ, (i + 1) / seg * circ, (i + 1) / seg * circ, i / seg * circ]
            vs = [v0, v0, v0 + ln, v0 + ln]
            for lp, u, v in zip(f.loops, us, vs):
                lp[self.bark_uv].uv = (u, v)

    def card(self, center, normal, up, w, h, cell, atlas=2):
        """Leaf card quad; cell = atlas cell index (2x2 atlas); base of the sprig at the bottom edge."""
        n = normal.normalized()
        u = up.normalized()
        r = u.cross(n).normalized()
        u = n.cross(r).normalized()
        c0 = center - u * (h * 0.1)
        corners = [c0 - r * w / 2, c0 + r * w / 2, c0 + r * w / 2 + u * h, c0 - r * w / 2 + u * h]
        vs = [self.leaf.verts.new(p) for p in corners]
        f = self.leaf.faces.new(vs)
        cx, cy = cell % atlas, cell // atlas
        # image row 0 is the top in PIL, Blender UV v=1 is the top
        u0, u1 = cx / atlas, (cx + 1) / atlas
        v1 = 1 - cy / atlas
        v0 = v1 - 1 / atlas
        for lp, uv in zip(f.loops, [(u0, v0), (u1, v0), (u1, v1), (u0, v1)]):
            lp[self.leaf_uv].uv = uv
        # leaf normals point outward from the crown centre for soft, rounded shading (set later)

    def finish(self, name, bark_mat, leaf_mat, crown_center=None):
        objs = []
        if len(self.bark.faces):
            me = bpy.data.meshes.new(name + "_bark")
            self.bark.to_mesh(me)
            ob = bpy.data.objects.new(name + "_bark", me)
            bpy.context.scene.collection.objects.link(ob)
            ob.data.materials.append(L.mat(bark_mat))
            for p in me.polygons:
                p.use_smooth = True
            objs.append(ob)
        if len(self.leaf.faces):
            me = bpy.data.meshes.new(name + "_leaves")
            self.leaf.to_mesh(me)
            ob = bpy.data.objects.new(name + "_leaves", me)
            bpy.context.scene.collection.objects.link(ob)
            ob.data.materials.append(L.mat(leaf_mat))
            if crown_center is not None:
                # spherical normals (crown looks like a lit volume, not a pile of flat cards)
                me.normals_split_custom_set_from_vertices([(v.co - crown_center).normalized() for v in me.vertices])
            objs.append(ob)
        self.bark.free()
        self.leaf.free()
        bpy.ops.object.select_all(action="DESELECT")
        for o in objs:
            o.select_set(True)
        bpy.context.view_layer.objects.active = objs[0]
        if len(objs) > 1:
            bpy.ops.object.join()
        ob = bpy.context.view_layer.objects.active
        ob.name = name
        return ob


def rand_dir_cone(rng, axis, spread):
    """Random direction within `spread` radians of axis."""
    a = rng.uniform(0, 2 * math.pi)
    t = rng.uniform(0, spread)
    local = Vector((math.sin(t) * math.cos(a), math.sin(t) * math.sin(a), math.cos(t)))
    return axis.normalized().to_track_quat("Z", "Y") @ local


def branch(b, rng, p, d, length, r, depth, cfg, leaves, v0=0.0):
    """Recursive branching. leaves: list of (pos, dir) where leaf clusters go."""
    segs = cfg.get("segs", 3)
    cur = p
    dirv = d.normalized()
    for s in range(segs):
        nl = length / segs
        dirv = (dirv + Vector((rng.gauss(0, cfg["wobble"]), rng.gauss(0, cfg["wobble"]), cfg.get("gravity", 0.0)))).normalized()
        nxt = cur + dirv * nl
        r1 = r * (1 - (s + 1) / segs * cfg.get("taper", 0.35))
        b.limb(cur, nxt, r * (1 - s / segs * cfg.get("taper", 0.35)), r1, seg=max(4, int(6 if depth >= 2 else 5)), v0=v0 + s * nl)
        if depth == 0 or (s == segs - 1 and depth <= 1):
            leaves.append((nxt, dirv))
        cur = nxt
    if depth <= 0:
        return
    n = cfg["children"][min(depth, len(cfg["children"]) - 1)]
    for i in range(n):
        t = rng.uniform(0.35, 1.0)
        start = p + (cur - p) * t
        cd = rand_dir_cone(rng, d, cfg["spread"])
        cd = (cd + Vector((0, 0, cfg.get("up", 0.3)))).normalized()
        branch(b, rng, start, cd, length * cfg["len_ratio"] * rng.uniform(0.75, 1.1), r * cfg["r_ratio"], depth - 1, cfg, leaves, v0)


def leaf_clusters(b, rng, leaves, card_w, card_h, per, spread, center, outward=0.6):
    for (p, d) in leaves:
        for k in range(per):
            pos = p + Vector((rng.gauss(0, spread), rng.gauss(0, spread), rng.gauss(0, spread * 0.8)))
            out = (pos - center)
            out.z *= 0.5
            out = out.normalized() if out.length > 1e-3 else Vector((0, 0, 1))
            up = (d * 0.6 + out * outward + Vector((0, 0, 0.4))).normalized()
            nrm = Vector((rng.gauss(0, 1), rng.gauss(0, 1), rng.gauss(0, 1))).normalized()
            nrm = (nrm - up * nrm.dot(up)).normalized()
            s = rng.uniform(0.8, 1.2)
            b.card(pos, nrm, up, card_w * s, card_h * s, rng.randrange(4))


# ---------------------------------------------------------------- species
def olive(name, lod=0, seed=11):
    """Pruned olive: short twisted (often split) trunk, 3-4 scaffold limbs in a vase, silvery crown."""
    rng = random.Random(seed)
    b = Builder()
    leaves = []
    trunk_h = 1.3
    # gnarled trunk = 3 twisted strands
    for k in range(3):
        a = k * 2.1 + 0.3
        p0 = Vector((math.cos(a) * 0.14, math.sin(a) * 0.14, -0.2))
        prev = p0
        for s in range(5):
            t = (s + 1) / 5
            tw = a + t * 1.6
            pt = Vector((math.cos(tw) * (0.16 - 0.04 * t), math.sin(tw) * (0.16 - 0.04 * t), -0.2 + t * (trunk_h + 0.2)))
            b.limb(prev, pt, 0.17 - 0.03 * t, 0.15 - 0.03 * t, seg=7)
            prev = pt
    cfg = dict(wobble=0.18, spread=0.7, children=[0, 3 if lod == 0 else 2, 3, 3], len_ratio=0.55, r_ratio=0.55, up=0.15, segs=3, taper=0.4)
    for k in range(4):
        a = k * math.pi / 2 + rng.uniform(-0.3, 0.3)
        d = Vector((math.cos(a) * 0.7, math.sin(a) * 0.7, 1.0))
        branch(b, rng, Vector((0, 0, trunk_h)), d, 2.4, 0.13, 2, cfg, leaves)
    center = Vector((0, 0, 3.6))
    if lod == 0:
        leaf_clusters(b, rng, leaves, 0.62, 0.62, 9, 0.55, center)
    else:
        leaf_clusters(b, rng, leaves[::2], 1.0, 1.0, 3, 0.55, center)
    return b.finish(name, "bark_olive", "olive_leaves", center)


def cypress(name, lod=0, seed=12):
    """Columnar cypress: straight trunk, many short upright branches hugging the axis, flame tip."""
    rng = random.Random(seed)
    b = Builder()
    H, R = 18.0, 1.2
    b.limb(Vector((0, 0, -0.3)), Vector((0, 0, H * 0.95)), 0.28, 0.04, seg=7)
    center = Vector((0, 0, H * 0.5))
    n_levels = 70 if lod == 0 else 26
    # dense inner column so the silhouette reads as the solid dark flame of Cupressus sempervirens
    prof_pts = []
    bmc = b.leaf
    ring_prev = None
    for i in range(13):
        z = 0.8 + (H - 0.8) * i / 12
        t = z / H
        rr = R * 0.78 * (math.sin(math.pi * min(1.0, t * 1.05 + 0.08)) ** 0.7) * (1 - t ** 3 * 0.6) + 0.05
        ring = [bmc.verts.new((math.cos(2 * math.pi * k / 8) * rr, math.sin(2 * math.pi * k / 8) * rr, z)) for k in range(8)]
        if ring_prev:
            for k in range(8):
                f = bmc.faces.new((ring_prev[k], ring_prev[(k + 1) % 8], ring[(k + 1) % 8], ring[k]))
                for lp, uv in zip(f.loops, [(0.05, 0.55), (0.45, 0.55), (0.45, 0.95), (0.05, 0.95)]):
                    lp[b.leaf_uv].uv = uv
        ring_prev = ring
    for i in range(n_levels):
        z = 1.2 + (H - 1.6) * i / n_levels
        t = z / H
        # profile: widest at ~30% height, tapering to a point (flame-like)
        prof = R * (math.sin(math.pi * min(1.0, t * 1.05 + 0.08)) ** 0.7) * (1 - t ** 3 * 0.6)
        for k in range(6 if lod == 0 else 4):
            a = rng.uniform(0, 2 * math.pi)
            r = prof * rng.uniform(0.7, 1.0)
            p0 = Vector((0, 0, z))
            p1 = Vector((math.cos(a) * r * 0.6, math.sin(a) * r * 0.6, z + r * 1.4))
            if lod == 0:
                b.limb(p0, p1, 0.035, 0.012, seg=4)
            for j in range(3 if lod == 0 else 2):
                pos = p0 + (p1 - p0) * rng.uniform(0.4, 1.0) + Vector((math.cos(a), math.sin(a), 0)) * r * 0.35
                nrm = Vector((math.cos(a + rng.uniform(-0.8, 0.8)), math.sin(a + rng.uniform(-0.8, 0.8)), 0))
                s = rng.uniform(1.1, 1.5) * (1.0 if lod == 0 else 1.7) * max(0.45, prof / R)
                b.card(pos, nrm, Vector((0, 0, 1)), 0.9 * s, 1.3 * s, rng.randrange(4))
    return b.finish(name, "bark_cypress", "cypress_sprays", center)


def holm_oak(name, lod=0, seed=13):
    rng = random.Random(seed)
    b = Builder()
    leaves = []
    trunk_h = 3.0
    b.limb(Vector((0, 0, -0.3)), Vector((0.1, 0, trunk_h)), 0.42, 0.32, seg=8)
    cfg = dict(wobble=0.15, spread=0.8, children=[0, 4 if lod == 0 else 2, 3, 3], len_ratio=0.55, r_ratio=0.5, up=0.25, segs=3, taper=0.4)
    for k in range(5):
        a = k * 2 * math.pi / 5 + rng.uniform(-0.3, 0.3)
        d = Vector((math.cos(a) * 0.8, math.sin(a) * 0.8, 1.0))
        branch(b, rng, Vector((0.1, 0, trunk_h)), d, 4.5, 0.22, 2, cfg, leaves)
    center = Vector((0, 0, 7.0))
    if lod == 0:
        leaf_clusters(b, rng, leaves, 1.6, 1.6, 6, 0.9, center)
    else:
        leaf_clusters(b, rng, leaves[::2], 2.4, 2.4, 2, 0.9, center)
    return b.finish(name, "bark_oak", "holm_oak_leaves", center)


def chestnut(name, lod=0, seed=14, budding=False):
    """Castanea sativa: bare spreading crown in March (village prologue, 10-11 March 1300, doc 12);
    `budding` = small leaf tufts at the tips (mid-late April)."""
    rng = random.Random(seed)
    b = Builder()
    leaves = []
    trunk_h = 3.5
    b.limb(Vector((0, 0, -0.3)), Vector((0, 0.1, trunk_h)), 0.6, 0.45, seg=9)
    cfg = dict(wobble=0.12, spread=0.75, children=[0, 4 if lod == 0 else 2, 3, 3], len_ratio=0.6, r_ratio=0.5, up=0.35, segs=3, taper=0.45)
    for k in range(5):
        a = k * 2 * math.pi / 5 + rng.uniform(-0.3, 0.3)
        d = Vector((math.cos(a) * 0.85, math.sin(a) * 0.85, 1.0))
        branch(b, rng, Vector((0, 0.1, trunk_h)), d, 5.5, 0.3, 3 if lod == 0 else 2, cfg, leaves)
    center = Vector((0, 0, 9.0))
    if budding:
        leaf_clusters(b, rng, leaves[:: (3 if lod == 0 else 5)], 0.45, 0.45, 1, 0.2, center, outward=0.8)
    return b.finish(name, "bark_chestnut", "chestnut_leaves", center)


def vine(name, lod=0, seed=15, budding=False):
    """Vine on a chestnut stake (palo): short gnarled trunk, pruned head with 2-3 spurs/canes.
    March: dormant, bare wood. `budding`: first leaves (late April)."""
    rng = random.Random(seed)
    b = Builder()
    b.limb(Vector((0.06, 0, -0.2)), Vector((0.06, 0, 1.6)), 0.03, 0.025, seg=5)     # stake (bark_chestnut)
    prev = Vector((0, 0, -0.1))
    for s in range(4):
        nxt = Vector((rng.uniform(-0.05, 0.05), rng.uniform(-0.05, 0.05), 0.2 + s * 0.22))
        b.limb(prev, nxt, 0.045, 0.04, seg=6)
        prev = nxt
    leaves = []
    for k in range(3):
        a = k * 2.1
        p1 = prev + Vector((math.cos(a) * 0.45, math.sin(a) * 0.45, 0.35))
        b.limb(prev, p1, 0.015, 0.01, seg=4)
        leaves.append((p1, (p1 - prev).normalized()))
        leaves.append(((prev + p1) / 2, (p1 - prev).normalized()))
    if budding:
        leaf_clusters(b, rng, leaves, 0.28, 0.28, 1, 0.05, prev, outward=0.5)
    return b.finish(name, "bark_chestnut", "vine_leaves", prev)


def broom(name, lod=0, seed=16):
    rng = random.Random(seed)
    b = Builder()
    center = Vector((0, 0, 1.0))
    n = 10 if lod == 0 else 5
    for k in range(n):
        a = k * 2 * math.pi / n + rng.uniform(-0.3, 0.3)
        p = Vector((math.cos(a) * 0.35, math.sin(a) * 0.35, 0))
        nrm = Vector((math.cos(a + math.pi / 2), math.sin(a + math.pi / 2), 0))
        s = rng.uniform(0.85, 1.15)
        b.card(p, nrm, Vector((math.cos(a) * 0.2, math.sin(a) * 0.2, 1)), 1.8 * s, 2.2 * s, 0, atlas=1)
    return b.finish(name, "bark_olive", "broom_sprigs", center)


def grass(name, lod=0, seed=17):
    """Grass tuft patch: 3 crossed cards per tuft, atlas column per type (4x1 atlas)."""
    rng = random.Random(seed)
    b = Builder()
    for t in range(6 if lod == 0 else 3):
        c = Vector((rng.uniform(-0.6, 0.6), rng.uniform(-0.6, 0.6), 0))
        col = rng.randrange(4)
        h = rng.uniform(0.35, 0.65)
        for k in range(3):
            a = k * math.pi / 3 + rng.uniform(0, 0.4)
            n = Vector((math.cos(a), math.sin(a), 0))
            r = Vector((0, 0, 1)).cross(n)
            corners = [c - r * h * 0.5 + Vector((0, 0, h * 0.1)), c + r * h * 0.5 + Vector((0, 0, h * 0.1)),
                       c + r * h * 0.5 + Vector((0, 0, h * 1.1)), c - r * h * 0.5 + Vector((0, 0, h * 1.1))]
            vs = [b.leaf.verts.new(p - Vector((0, 0, h * 0.1))) for p in corners]
            f = b.leaf.faces.new(vs)
            u0, u1 = col / 4, (col + 1) / 4
            for lp, uv in zip(f.loops, [(u0, 0), (u1, 0), (u1, 1), (u0, 1)]):
                lp[b.leaf_uv].uv = uv
    ob = b.finish(name, "bark_olive", "grass_cards", None)
    return ob


# ---------------------------------------------------------------- ENV2 species (March 1300 states)
def downy_oak(name, lod=0, seed=18):
    """Quercus pubescens: crooked trunk, irregular broad crown; marcescent dry russet leaves (sparser than holm oak)."""
    rng = random.Random(seed)
    b = Builder()
    leaves = []
    trunk_h = 3.2
    b.limb(Vector((0, 0, -0.3)), Vector((0.25, -0.1, trunk_h)), 0.38, 0.28, seg=8)
    cfg = dict(wobble=0.25, spread=0.9, children=[0, 3 if lod == 0 else 2, 3, 3], len_ratio=0.58, r_ratio=0.5, up=0.2, segs=3, taper=0.45)
    for k in range(4):
        a = k * 2 * math.pi / 4 + rng.uniform(-0.4, 0.4)
        d = Vector((math.cos(a) * 0.9, math.sin(a) * 0.9, 1.0))
        branch(b, rng, Vector((0.25, -0.1, trunk_h)), d, 4.6, 0.2, 2, cfg, leaves)
    center = Vector((0, 0, 7.5))
    if lod == 0:
        leaf_clusters(b, rng, leaves, 1.4, 1.4, 4, 0.9, center)
    else:
        leaf_clusters(b, rng, leaves[::2], 2.2, 2.2, 2, 0.9, center)
    return b.finish(name, "bark_oak", "downy_oak_leaves", center)


def chestnut_coppice(name, lod=0, seed=19):
    """Ceduo di castagno: 5-8 straight poles 6-9 m from one stool (cut every ~12-15 years), bare in March."""
    rng = random.Random(seed)
    b = Builder()
    leaves = []
    cfg = dict(wobble=0.08, spread=0.5, children=[0, 3 if lod == 0 else 1, 2], len_ratio=0.45, r_ratio=0.45, up=0.6, segs=3, taper=0.6)
    for k in range(7 if lod == 0 else 5):
        a = rng.uniform(0, 2 * math.pi)
        p0 = Vector((math.cos(a) * 0.35, math.sin(a) * 0.35, -0.2))
        top = p0 + Vector((math.cos(a) * rng.uniform(0.6, 1.4), math.sin(a) * rng.uniform(0.6, 1.4), rng.uniform(5.5, 8.5)))
        b.limb(p0, top, 0.09, 0.03, seg=6 if lod == 0 else 4)
        branch(b, rng, p0 + (top - p0) * 0.55, (top - p0).normalized(), 3.0, 0.04, 1, cfg, leaves)
    b.limb(Vector((0, 0, -0.2)), Vector((0, 0, 0.35)), 0.55, 0.45, seg=8)   # the stool
    return b.finish(name, "bark_chestnut", "chestnut_leaves", None)


def strawberry_tree(name, lod=0, seed=20):
    """Arbutus unedo: evergreen shrub/small tree 3-5 m, several reddish stems, dense rounded crown."""
    rng = random.Random(seed)
    b = Builder()
    leaves = []
    cfg = dict(wobble=0.2, spread=0.9, children=[0, 3 if lod == 0 else 2, 3], len_ratio=0.55, r_ratio=0.5, up=0.3, segs=3, taper=0.4)
    for k in range(4):
        a = k * math.pi / 2 + rng.uniform(-0.4, 0.4)
        branch(b, rng, Vector((0, 0, -0.1)), Vector((math.cos(a) * 0.5, math.sin(a) * 0.5, 1.0)), 2.2, 0.08, 2, cfg, leaves)
    center = Vector((0, 0, 2.4))
    leaf_clusters(b, rng, leaves if lod == 0 else leaves[::2], 0.8 if lod == 0 else 1.2, 0.8 if lod == 0 else 1.2, 4 if lod == 0 else 2, 0.45, center)
    return b.finish(name, "bark_olive", "strawberry_tree_leaves", center)


def _shrub_cards(name, lod, seed, leaf_mat, n, w, h, radius, lean, atlas=2):
    """Generic card shrub: n cards fanned from a small base (tree heath, juniper, bramble mounds)."""
    rng = random.Random(seed)
    b = Builder()
    center = Vector((0, 0, h * 0.45))
    n = n if lod == 0 else max(3, n // 2)
    for k in range(n):
        a = k * 2 * math.pi / n + rng.uniform(-0.3, 0.3)
        p = Vector((math.cos(a) * radius * rng.uniform(0.2, 1.0), math.sin(a) * radius * rng.uniform(0.2, 1.0), -0.05))
        nrm = Vector((math.cos(a + math.pi / 2), math.sin(a + math.pi / 2), 0))
        s = rng.uniform(0.8, 1.2) * (1.0 if lod == 0 else 1.25)
        b.card(p, nrm, Vector((math.cos(a) * lean, math.sin(a) * lean, 1)), w * s, h * s, rng.randrange(atlas * atlas), atlas=atlas)
    return b.finish(name, "bark_olive", leaf_mat, center)


def tree_heath(name, lod=0, seed=21):
    return _shrub_cards(name, lod, seed, "tree_heath_sprigs", 12, 1.3, 2.6, 0.5, 0.25)


def juniper(name, lod=0, seed=22):
    return _shrub_cards(name, lod, seed, "juniper_sprigs", 14, 1.1, 1.9, 0.4, 0.15)


def bramble(name, lod=0, seed=23):
    return _shrub_cards(name, lod, seed, "bramble_canes", 10, 2.2, 1.3, 0.9, 0.9, atlas=1)


def _bare_tree(name, lod, seed, bark, cat_mat, trunk_h, height, r0, n_limbs, spread, up, cat_per, card):
    rng = random.Random(seed)
    b = Builder()
    leaves = []
    b.limb(Vector((0, 0, -0.3)), Vector((0, 0, trunk_h)), r0, r0 * 0.75, seg=8)
    cfg = dict(wobble=0.12, spread=spread, children=[0, 3 if lod == 0 else 2, 3, 3], len_ratio=0.55, r_ratio=0.5, up=up, segs=3, taper=0.45)
    limb_len = (height - trunk_h) * 0.55
    for k in range(n_limbs):
        a = k * 2 * math.pi / n_limbs + rng.uniform(-0.4, 0.4)
        z0 = trunk_h + (height - trunk_h) * 0.35 * rng.random()
        branch(b, rng, Vector((0, 0, z0)), Vector((math.cos(a) * 0.5, math.sin(a) * 0.5, 1.0)), limb_len, r0 * 0.45, 2, cfg, leaves)
    if trunk_h < height * 0.6:   # leader
        b.limb(Vector((0, 0, trunk_h)), Vector((0, 0, height)), r0 * 0.7, 0.05, seg=6)
    center = Vector((0, 0, height * 0.6))
    leaf_clusters(b, rng, leaves[:: (1 if lod == 0 else 3)], card, card, cat_per, 0.3, center, outward=0.5)
    return b.finish(name, bark, cat_mat, center)


def poplar(name, lod=0, seed=24):
    """Populus nigra by streams: tall (18-25 m), bare in March with red catkins."""
    return _bare_tree(name, lod, seed, "bark_oak", "poplar_catkins", 7.0, 22.0, 0.45, 7, 0.45, 0.9, 1, 1.4)


def alder(name, lod=0, seed=25):
    """Alnus glutinosa: conical riparian tree 12-15 m with a leader, purple-brown catkins in March."""
    return _bare_tree(name, lod, seed, "bark_oak", "alder_catkins", 3.0, 14.0, 0.3, 8, 0.6, 0.15, 1, 1.2)


def willow(name, lod=0, seed=26):
    """Salix alba pollard (capitozza) on ditches: 2.2 m trunk with a knuckled head of straight wands (osiers
    cut for vine ties), silver catkins in March."""
    rng = random.Random(seed)
    b = Builder()
    leaves = []
    b.limb(Vector((0, 0, -0.3)), Vector((0.1, 0, 2.2)), 0.35, 0.42, seg=8)
    head = Vector((0.1, 0, 2.3))
    for k in range(26 if lod == 0 else 12):
        d = rand_dir_cone(rng, Vector((0, 0, 1)), 0.7)
        L = rng.uniform(2.0, 3.6)
        p1 = head + d * L
        b.limb(head + Vector((rng.gauss(0, 0.15), rng.gauss(0, 0.15), 0)), p1, 0.035, 0.008, seg=4)
        leaves.append((head + d * L * 0.8, d))
    leaf_clusters(b, rng, leaves[:: (1 if lod == 0 else 2)], 1.0, 1.0, 1, 0.2, head + Vector((0, 0, 1.6)), outward=0.4)
    return b.finish(name, "bark_oak", "willow_catkins", head + Vector((0, 0, 1.6)))


def maple_alberata(name, lod=0, seed=27):
    """Vite maritata (alberata): field maple (Acer campestre) pollarded at ~3 m as a live support, vines
    trained up and festooned between trees; all bare in March."""
    rng = random.Random(seed)
    b = Builder()
    leaves = []
    b.limb(Vector((0, 0, -0.3)), Vector((0, 0, 3.0)), 0.22, 0.18, seg=7)
    cfg = dict(wobble=0.15, spread=0.7, children=[0, 2, 3], len_ratio=0.5, r_ratio=0.5, up=0.5, segs=2, taper=0.5)
    for k in range(4):
        a = k * math.pi / 2 + rng.uniform(-0.3, 0.3)
        branch(b, rng, Vector((0, 0, 3.0)), Vector((math.cos(a) * 0.8, math.sin(a) * 0.8, 1.0)), 1.6, 0.09, 1 if lod else 2, cfg, leaves)
    # the vine: gnarled stem spiralling up the trunk, canes out along the arms and festoons (bark_chestnut)
    prev = Vector((0.25, 0, -0.1))
    for s in range(8):
        t = (s + 1) / 8
        nxt = Vector((math.cos(t * 5) * 0.26, math.sin(t * 5) * 0.26, t * 3.0))
        b.limb(prev, nxt, 0.05, 0.045, seg=5)
        prev = nxt
    for k in range(2):
        a = k * math.pi + 0.4
        end = Vector((math.cos(a) * 3.0, math.sin(a) * 3.0, 2.6))
        mid = (prev + end) / 2 - Vector((0, 0, 0.6))
        b.limb(prev, mid, 0.025, 0.02, seg=4)
        b.limb(mid, end, 0.02, 0.015, seg=4)
    return b.finish(name, "bark_chestnut", "vine_leaves", None)


def flowers(name, lod=0, seed=28):
    """Sparse early-spring flowers: crossed cards on a 4x1 atlas (violet, anemone, daisy, wallflower)."""
    rng = random.Random(seed)
    b = Builder()
    for t in range(3 if lod == 0 else 2):
        c = Vector((rng.uniform(-0.3, 0.3), rng.uniform(-0.3, 0.3), 0))
        col = rng.randrange(3)
        h = rng.uniform(0.18, 0.3)
        for k in range(2):
            a = k * math.pi / 2 + rng.uniform(0, 0.4)
            n = Vector((math.cos(a), math.sin(a), 0))
            r = Vector((0, 0, 1)).cross(n)
            vs = [b.leaf.verts.new(c + p) for p in (-r * h * 0.5, r * h * 0.5, r * h * 0.5 + Vector((0, 0, h)), -r * h * 0.5 + Vector((0, 0, h)))]
            f = b.leaf.faces.new(vs)
            u0, u1 = col / 4, (col + 1) / 4
            for lp, uv in zip(f.loops, [(u0, 0), (u1, 0), (u1, 1), (u0, 1)]):
                lp[b.leaf_uv].uv = uv
    return b.finish(name, "bark_olive", "spring_flowers", None)


def ivy_patch(name, lod=0, seed=29):
    """Hedera helix sheet on a wall face: cards lying in the wall plane (+Y = away from the wall), 2.5 x 3.5 m."""
    rng = random.Random(seed)
    b = Builder()
    for k in range(40 if lod == 0 else 14):
        x, z = rng.gauss(0, 0.7), abs(rng.gauss(0, 1.3))
        s = rng.uniform(0.6, 1.0) * (1.0 if lod == 0 else 1.5)
        nrm = Vector((rng.gauss(0, 0.25), 1, rng.gauss(0, 0.25)))
        b.card(Vector((x, 0.06 + rng.uniform(0, 0.1), z)), nrm, Vector((rng.gauss(0, 0.4), 0, 1)), 0.8 * s, 0.8 * s, rng.randrange(4))
    return b.finish(name, "bark_olive", "ivy_cards", None)


def wall_weeds(name, lod=0, seed=30):
    """Weeds and moss along a wall foot / in cracks: grass tufts + a wallflower + moss cushion cards, 3 m strip."""
    rng = random.Random(seed)
    b = Builder()
    for k in range(10 if lod == 0 else 5):
        x = rng.uniform(-1.5, 1.5)
        h = rng.uniform(0.25, 0.5)
        n = Vector((rng.gauss(0, 0.3), 1, 0))
        b.card(Vector((x, rng.uniform(0.05, 0.4), 0)), n, Vector((0, 0, 1)), h * 1.4, h, 0, atlas=1)
    return b.finish(name, "bark_olive", "moss_cushions", None)


SPECIES = {
    "olive": olive, "cypress": cypress, "holm_oak": holm_oak, "chestnut": chestnut,
    "vine": vine, "broom": broom, "grass": grass,
    "downy_oak": downy_oak, "chestnut_coppice": chestnut_coppice, "strawberry_tree": strawberry_tree,
    "tree_heath": tree_heath, "juniper": juniper, "bramble": bramble, "poplar": poplar, "alder": alder,
    "willow": willow, "maple_alberata": maple_alberata, "flowers": flowers, "ivy_patch": ivy_patch,
    "wall_weeds": wall_weeds,
    "chestnut_budding": lambda n, lod: chestnut(n, lod, budding=True),
    "vine_budding": lambda n, lod: vine(n, lod, budding=True),
}


# ---------------------------------------------------------------- impostor
def impostor(sp, ob):
    """Orthographic RGBA render of LOD0 (front) -> PNG; GLB with 2 crossed quads."""
    sc = bpy.context.scene
    L.render_setup((512, 1024) if sp == "cypress" else (1024, 1024))
    sc.render.film_transparent = True
    L.lighting("studio")
    for o in [o for o in bpy.data.objects if o.type == "CAMERA"]:
        bpy.data.objects.remove(o, do_unlink=True)
    dims = ob.dimensions
    bb = [ob.matrix_world @ Vector(c) for c in ob.bound_box]
    zmin, zmax = min(p.z for p in bb), max(p.z for p in bb)
    zmin = max(zmin, 0.0)
    w = max(dims.x, dims.y) * 1.02
    h = (zmax - zmin) * 1.02
    cd = bpy.data.cameras.new("imp")
    cd.type = "ORTHO"
    aspect = sc.render.resolution_x / sc.render.resolution_y
    cd.ortho_scale = max(w, h * aspect) if aspect >= 1 else max(h, w / aspect)
    cam = bpy.data.objects.new("imp", cd)
    sc.collection.objects.link(cam)
    cam.location = (0, -100, (zmin + zmax) / 2)
    cam.rotation_euler = (math.radians(90), 0, 0)
    sc.camera = cam
    png = os.path.join(OUT, f"{sp}_impostor.png")
    L.render(png)
    sc.render.film_transparent = False
    # quad size = what the camera saw
    if aspect >= 1:
        qw = cd.ortho_scale
        qh = qw / aspect
    else:
        qh = cd.ortho_scale
        qw = qh * aspect
    zc = (zmin + zmax) / 2
    bm = bmesh.new()
    uvl = bm.loops.layers.uv.new("UVMap")
    for a in (0, math.pi / 2):
        r = Vector((math.cos(a), math.sin(a), 0))
        vs = [bm.verts.new(p) for p in (-r * qw / 2 + Vector((0, 0, zc - qh / 2)), r * qw / 2 + Vector((0, 0, zc - qh / 2)),
                                          r * qw / 2 + Vector((0, 0, zc + qh / 2)), -r * qw / 2 + Vector((0, 0, zc + qh / 2)))]
        f = bm.faces.new(vs)
        for lp, uv in zip(f.loops, [(0, 0), (1, 0), (1, 1), (0, 1)]):
            lp[uvl].uv = uv
    me = bpy.data.meshes.new(sp + "_impostor")
    bm.to_mesh(me)
    io = bpy.data.objects.new(sp + "_impostor", me)
    sc.collection.objects.link(io)
    m = bpy.data.materials.new(sp + "_impostor")
    io.data.materials.append(m)
    L.export_glb([io], os.path.join(OUT, f"{sp}_impostor.glb"))
    bpy.data.objects.remove(io, do_unlink=True)
    return png


def build(sp):
    L.reset_scene()
    L._MATS.clear()
    stats = {}
    lod0 = SPECIES[sp](f"{sp}_lod0", 0)
    L.export_glb([lod0], os.path.join(OUT, f"{sp}_lod0.glb"))
    stats["lod0_tris"] = L.tris(lod0)
    stats["size_m"] = [round(v, 2) for v in lod0.dimensions]
    lod1 = SPECIES[sp](f"{sp}_lod1", 1)
    lod1.location.x = 1000  # keep out of renders
    L.export_glb([lod1], os.path.join(OUT, f"{sp}_lod1.glb"))
    stats["lod1_tris"] = L.tris(lod1)
    bpy.data.objects.remove(lod1, do_unlink=True)
    if sp not in ("grass", "flowers", "ivy_patch", "wall_weeds"):
        if not NO_RENDER:
            impostor(sp, lod0)
        stats["impostor_tris"] = 4
    STATS[sp] = stats
    print("VEG", sp, stats)
    if not NO_RENDER:
        L.render_setup((720, 900))
        g = L.box("ground", (60, 60, 0.1), (0, 0, -0.05), "meadow")
        L.world_box_uv(g)
        # human scale reference: 1.75 m post
        L.box("scale_1_75m", (0.12, 0.12, 1.75), (max(lod0.dimensions.x, 1.5) * 0.6 + 0.5, 0, 0.875), "oak_beam")
        for o in [o for o in bpy.data.objects if o.type == "CAMERA"]:
            bpy.data.objects.remove(o, do_unlink=True)
        L.camera_frame([lod0], elev=8, azim=-30, lens=50, margin=1.25)
        L.lighting("studio")
        L.render(os.path.join(L.RENDERS, f"veg_{sp}_studio.png"))


if __name__ == "__main__":
    for sp in (WANT or list(SPECIES)):
        build(sp)
    import json
    p = os.path.join(OUT, "vegetation_stats.json")
    old = json.load(open(p)) if os.path.exists(p) else {}
    old.update(STATS)
    json.dump(old, open(p, "w"), indent=1)
