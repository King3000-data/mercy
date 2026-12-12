"""Elias v3 costume, built over the MPFB anatomical body `elias_body_v3` (same skeleton as `Elias`,
uniform 1.145 scale of MH16, so weights transfer by name).

Workflow (standard garment pipeline): every piece is made in the DISPLAY pose (arms down) from the
posed body, then `unpose()` converts it back to rest space using the same bone weights, so the
Armature modifier reproduces the shape exactly and the piece animates with the rig.

Run: STEP = 'tunic' | 'boots' | 'belt' | 'cuffs' | 'materials' | 'all' then exec(this file).
Reference: docs/character-bible/elias_young/turnaround.jpg (+ details.jpg).
"""
import bpy, bmesh, math
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree

ARM = bpy.data.objects["Elias"]
BODY = bpy.data.objects["elias_body_v3"]
SC = bpy.context.scene
COLL = SC.collection

PAL = {  # albedo, sRGB 0-255 (spec §5 + details.jpg swatches)
    "SkinV3": (224, 152, 104), "TunicV3": (155, 82, 48), "HoseV3": (92, 62, 42),
    "BootV3": (120, 74, 44), "LeatherV3": (113, 66, 43), "LinenV3": (220, 196, 160),
    "CloakV3": (60, 72, 110), "BrassV3": (176, 140, 70), "IronV3": (147, 127, 109),
}


def srgb(c):
    def f(u):
        u /= 255.0
        return u / 12.92 if u <= 0.04045 else ((u + 0.055) / 1.055) ** 2.4
    return (f(c[0]), f(c[1]), f(c[2]), 1.0)


def mat(name):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.diffuse_color = srgb(PAL[name])
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = srgb(PAL[name])
        bsdf.inputs["Roughness"].default_value = 0.9
    return m


# ---------------------------------------------------------------- body sampling
def body_data():
    """posed world positions + normals of BODY, weights per vertex, bone index lookups."""
    dg = bpy.context.evaluated_depsgraph_get()
    ev = BODY.evaluated_get(dg)
    me = ev.to_mesh()
    P = [BODY.matrix_world @ v.co for v in me.vertices]
    N = [(BODY.matrix_world.to_3x3() @ v.normal).normalized() for v in me.vertices]
    ev.to_mesh_clear()
    names = {g.index: g.name for g in BODY.vertex_groups}
    W = [{names[e.group]: e.weight for e in v.groups if e.weight > 0.001} for v in BODY.data.vertices]
    return P, N, W


def body_bvh(exclude=()):
    dg = bpy.context.evaluated_depsgraph_get()
    bm = bmesh.new()
    bm.from_object(BODY, dg)
    bm.transform(BODY.matrix_world)
    if exclude:
        names = {g.index: g.name for g in BODY.vertex_groups}
        bm.verts.ensure_lookup_table()
        dead = []
        for v in BODY.data.vertices:
            w = sum(e.weight for e in v.groups if any(k in names[e.group] for k in exclude))
            if w > 0.3:
                dead.append(bm.verts[v.index])
        bmesh.ops.delete(bm, geom=dead, context="VERTS")
    t = BVHTree.FromBMesh(bm)
    bm.free()
    return t


def dom(w):
    return max(w, key=w.get) if w else ""


def bone_t(p, bone):
    """0 at bone head .. 1 at tail (posed, world)."""
    pb = ARM.pose.bones[bone]
    h = ARM.matrix_world @ pb.head
    t = ARM.matrix_world @ pb.tail
    d = t - h
    return (p - h).dot(d) / d.length_squared


# ---------------------------------------------------------------- shell builder
def shell(name, keep, offset, smooth_iters=12, matname="TunicV3", solid=0.003, subsurf=1):
    """Copy BODY faces whose verts all satisfy keep(i, P, W) into a new object, smooth the
    anatomy away, then push every vertex to >= offset(i) outside the body surface."""
    P, N, W = body_data()
    me0 = BODY.data
    sel = [keep(i, P[i], W[i]) for i in range(len(P))]
    bm = bmesh.new()
    vmap = {}
    for f in me0.polygons:
        if all(sel[i] for i in f.vertices):
            for i in f.vertices:
                if i not in vmap:
                    vmap[i] = bm.verts.new(P[i])
            try:
                bm.faces.new([vmap[i] for i in f.vertices])
            except ValueError:
                pass
    bm.verts.ensure_lookup_table()
    src = {v: i for i, v in vmap.items()}
    # drop tiny islands
    seen = set()
    for v in list(bm.verts):
        if v in seen or not v.is_valid:
            continue
        comp, st = [], [v]
        seen.add(v)
        while st:
            a = st.pop()
            comp.append(a)
            for e in a.link_edges:
                b = e.other_vert(a)
                if b not in seen:
                    seen.add(b)
                    st.append(b)
        if len(comp) < 40:
            bmesh.ops.delete(bm, geom=comp, context="VERTS")
    # laplacian smooth (boundary verts smoothed only along the boundary)
    for _ in range(smooth_iters):
        new = {}
        for v in bm.verts:
            nb = [e.other_vert(v) for e in v.link_edges]
            if v.is_boundary:
                nb = [b for b in nb if b.is_boundary]
            if nb:
                new[v] = v.co * 0.5 + (sum((b.co for b in nb), Vector()) / len(nb)) * 0.5
        for v, c in new.items():
            v.co = c
    # push out
    T = body_bvh()
    for v in bm.verts:
        i = src[v]
        off = offset(i, P[i], W[i])
        for _ in range(2):
            q, n, _, _ = T.find_nearest(v.co)
            if q is None:
                break
            d = (v.co - q).dot(n)
            if d < off:
                v.co += n * (off - d)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    order = [src[v] for v in bm.verts]
    bm.free()
    ob = finish(name, me, [W[i] for i in order], matname, solid, subsurf)
    return ob


def finish(name, me, weights, matname, solid=0.0, subsurf=0, smooth=True):
    old = bpy.data.objects.get(name)
    if old:
        bpy.data.objects.remove(old, do_unlink=True)
    ob = bpy.data.objects.new(name, me)
    COLL.objects.link(ob)
    me.materials.clear()
    me.materials.append(mat(matname))
    for p in me.polygons:
        p.use_smooth = smooth
    groups = {}
    for vi, w in enumerate(weights):
        for g, x in w.items():
            if g not in groups:
                groups[g] = ob.vertex_groups.new(name=g)
            groups[g].add([vi], x, "REPLACE")
    unpose(ob)
    ob.parent = ARM
    if solid:
        s = ob.modifiers.new("Solidify", "SOLIDIFY")
        s.thickness = solid
        s.offset = -1.0
    a = ob.modifiers.new("Armature", "ARMATURE")
    a.object = ARM
    if subsurf:
        s2 = ob.modifiers.new("Subsurf", "SUBSURF")
        s2.levels = subsurf
        s2.render_levels = subsurf
    return ob


def unpose(ob):
    """posed world coords -> rest coords (inverse of the weighted bone matrices)."""
    mats = {pb.name: ARM.matrix_world @ pb.matrix @ pb.bone.matrix_local.inverted() @ ARM.matrix_world.inverted()
            for pb in ARM.pose.bones}
    names = {g.index: g.name for g in ob.vertex_groups}
    for v in ob.data.vertices:
        M = Matrix(((0, 0, 0, 0),) * 4)
        tw = 0.0
        for e in v.groups:
            n = names[e.group]
            if n in mats and e.weight > 0:
                M = M + mats[n] * e.weight
                tw += e.weight
        if tw > 0:
            v.co = (M * (1.0 / tw)).inverted_safe() @ v.co
    ob.data.update()


# ---------------------------------------------------------------- pieces
TORSO = {"pelvis", "spine_01", "spine_02", "spine_03", "clavicle_l", "clavicle_r", "neck_01",
         "upperarm_l", "upperarm_r", "lowerarm_l", "lowerarm_r", "thigh_l", "thigh_r"}
SLEEVE_END = 0.16          # fraction down the forearm where the red sleeve stops (rolled cuff covers it)
NECK_Z = 1.448


def tunic():
    def keep(i, p, w):
        d = dom(w)
        if d not in TORSO:
            return False
        if p.z < 0.93:                       # skirt is simulated separately
            return False
        if d.startswith("thigh"):
            return p.z > 0.93
        if p.z > NECK_Z - (0.035 if p.y < -0.05 else 0.0):
            return False
        if d.startswith("lowerarm"):
            return bone_t(p, d) < SLEEVE_END
        if d == "neck_01":
            return p.z < NECK_Z - 0.01
        # keyhole: narrow slit at the throat, front
        if abs(p.x) < 0.010 and p.y < -0.05 and p.z > 1.34:
            return False
        return True

    def off(i, p, w):
        d = dom(w)
        if d.startswith("upperarm") or d.startswith("lowerarm"):
            return 0.014
        return 0.009

    return shell("elias_tunic_v3", keep, off, smooth_iters=14, matname="TunicV3", solid=0.003, subsurf=1)


def boots():
    """turn-shoe + shaft: convex hull of each foot (shoe volume, no toes) unioned with the lower-calf
    shell by voxel remesh, then smoothed; plus a turned-down cuff band at the top."""
    from mathutils.kdtree import KDTree
    P, N, W = body_data()
    TOP = 0.275
    kd = KDTree(len(P))
    for i, p in enumerate(P):
        kd.insert(p, i)
    kd.balance()
    parts = []
    for side in "lr":
        for lo, hi, dset in ((-1.0, 0.105, ("foot", "ball")), (0.05, TOP, ("calf", "foot"))):
            ids = [i for i, w in enumerate(W)
                   if any(dom(w) == f"{d}_{side}" for d in dset) and lo < P[i].z < hi]
            bm = bmesh.new()
            for i in ids:
                q = P[i] + N[i] * 0.007
                q.z = max(q.z, 0.0)
                bm.verts.new(q)
            bmesh.ops.convex_hull(bm, input=bm.verts)
            me = bpy.data.meshes.new("tmp_boot")
            bm.to_mesh(me)
            bm.free()
            parts.append(me)
    # union all hulls per side with one voxel remesh
    bm = bmesh.new()
    for m2 in parts:
        bm.from_mesh(m2)
        bpy.data.meshes.remove(m2)
    me = bpy.data.meshes.new("tmp_boot")
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new("tmp_boot", me)
    COLL.objects.link(ob)
    rm = ob.modifiers.new("Remesh", "REMESH")
    rm.mode = "VOXEL"
    rm.voxel_size = 0.004
    sm = ob.modifiers.new("Smooth", "CORRECTIVE_SMOOTH")
    sm.iterations = 20
    sm.use_only_smooth = True
    dg = bpy.context.evaluated_depsgraph_get()
    parts = [bpy.data.meshes.new_from_object(ob.evaluated_get(dg))]
    bpy.data.objects.remove(ob, do_unlink=True)
    bpy.data.meshes.remove(me)
    bm = bmesh.new()
    for m2 in parts:
        bm.from_mesh(m2)
        bpy.data.meshes.remove(m2)
    # open the top (delete faces above TOP-0.004) so the cuff sits over it
    kill = [f for f in bm.faces if all(v.co.z > TOP - 0.004 for v in f.verts)]
    bmesh.ops.delete(bm, geom=kill, context="FACES")
    me = bpy.data.meshes.new("elias_boots_v3")
    bm.to_mesh(me)
    wts = []
    for v in bm.verts:
        _, i, _ = kd.find(v.co)
        wts.append(W[i])
    bm.free()
    ob = finish("elias_boots_v3", me, wts, "BootV3", solid=0.0, subsurf=0)
    # cuff
    T = body_bvh()
    outs = [ob]
    for side, sx in (("l", 1), ("r", -1)):
        h, t = limb_axis(f"calf_{side}")
        z0, z1 = 0.19, TOP + 0.012
        def cen(s, h=h, t=t):
            z = z0 + (z1 - z0) * s
            k = (z - h.z) / (t.z - h.z)
            return h.lerp(t, k)
        outs.append(band_around(f"elias_bootcuff_{side}_v3", cen, lambda s, h=h, t=t: (h - t), 0.0, 1.0, 6, 40,
                                lambda s, a: 0.028 - 0.012 * s + 0.003 * math.sin(a * 5), "BootV3", T, (P, N, W),
                                solid=0.004, subsurf=1))
    return outs


def ring(name, bone_ring, matname, profile, rows=8, cols=40, weights_from="body"):
    """Generic band wrapped around the body: bone_ring(z or t) gives (centre, axis); profile(s)->
    extra radius. Built by ray-casting outwards from the bone axis to the body surface."""
    raise NotImplementedError


def band_around(name, centre_fn, axis_fn, s0, s1, rows, cols, extra_fn, matname, tbvh, wsrc,
                solid=0.003, subsurf=1):
    """Band around a limb/torso: for s in [s0,s1] take centre_fn(s) and axis_fn(s) and cast rays
    perpendicular to the axis; radius = body hit + extra_fn(s)."""
    bm = bmesh.new()
    grid = []
    P, N, W = wsrc
    kd_src = __import__("mathutils").kdtree.KDTree(len(P))
    for i, p in enumerate(P):
        kd_src.insert(p, i)
    kd_src.balance()
    wts = []
    for r in range(rows + 1):
        s = s0 + (s1 - s0) * r / rows
        c = centre_fn(s)
        ax = axis_fn(s).normalized()
        u = ax.orthogonal().normalized()
        v_ = ax.cross(u).normalized()
        row = []
        for k in range(cols):
            a = 2 * math.pi * k / cols
            d = (u * math.cos(a) + v_ * math.sin(a))
            hit = tbvh.ray_cast(c, d, 0.4)
            rad = (hit[0] - c).length if hit[0] else 0.05
            p = c + d * (rad + extra_fn(s, a))
            row.append(bm.verts.new(p))
            _, idx, _ = kd_src.find(hit[0] if hit[0] else p)
            wts.append(W[idx])
        grid.append(row)
    for r in range(rows):
        for k in range(cols):
            bm.faces.new((grid[r][k], grid[r][(k + 1) % cols], grid[r + 1][(k + 1) % cols], grid[r + 1][k]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    return finish(name, me, wts, matname, solid, subsurf)


def limb_axis(bone):
    pb = ARM.pose.bones[bone]
    h = ARM.matrix_world @ pb.head
    t = ARM.matrix_world @ pb.tail
    return h, t


def cuffs():
    """rolled linen cuffs at the sleeve end + left-forearm bracer."""
    wsrc = body_data()
    T = body_bvh(exclude=("hand", "thumb", "index", "middle", "ring", "pinky", "spine", "pelvis", "thigh"))
    out = []
    for side in "lr":
        h, t = limb_axis(f"lowerarm_{side}")
        c = lambda s, h=h, t=t: h.lerp(t, s)
        ax = lambda s, h=h, t=t: (t - h)
        roll = lambda s, a: 0.016 + 0.012 * math.sin(math.pi * (s - 0.08) / 0.22) ** 2
        out.append(band_around(f"elias_cuff_{side}_v3", c, ax, 0.08, 0.30, 6, 36, roll, "LinenV3", T, wsrc))
    h, t = limb_axis("lowerarm_l")
    out.append(band_around("elias_bracer_v3", lambda s: h.lerp(t, s), lambda s: (t - h), 0.42, 0.86, 6, 36,
                           lambda s, a: 0.008, "LeatherV3", T, wsrc))
    return out


def belt():
    wsrc = body_data()
    tun = bpy.data.objects.get("elias_tunic_v3")
    dg = bpy.context.evaluated_depsgraph_get()
    bm = bmesh.new()
    bm.from_object(tun, dg)
    bm.transform(tun.matrix_world)
    T = BVHTree.FromBMesh(bm)
    bm.free()
    Z0, Z1 = 1.028, 1.068
    c = lambda s: Vector((0.0, 0.0, Z0 + (Z1 - Z0) * s))
    ax = lambda s: Vector((0, 0, 1))
    return band_around("elias_belt_v3", c, ax, 0.0, 1.0, 3, 64, lambda s, a: 0.006, "LeatherV3", T, wsrc,
                       solid=0.004, subsurf=1)


def hose_material():
    """legs of the body become hose (brown wool); everything else stays skin."""
    me = BODY.data
    names = {g.index: g.name for g in BODY.vertex_groups}
    for n in ("SkinV3", "HoseV3"):
        if n not in [m.name for m in me.materials]:
            me.materials.append(mat(n))
    mi = {m.name: k for k, m in enumerate(me.materials)}
    for f in me.polygons:
        ws = []
        for i in f.vertices:
            w = {names[e.group]: e.weight for e in me.vertices[i].groups}
            ws.append(dom(w))
        legish = all(d in {"thigh_l", "thigh_r", "calf_l", "calf_r", "pelvis", "foot_l", "foot_r", "ball_l", "ball_r"}
                     for d in ws) and max(me.vertices[i].co.z for i in f.vertices) < 0.98
        f.material_index = mi["HoseV3"] if legish else mi["SkinV3"]


STEP = globals().get("STEP", "all")
if STEP in ("tunic", "all"):
    o = tunic(); print("tunic", len(o.data.vertices))
if STEP in ("boots", "all"):
    print("boots", [x.name for x in boots()])
if STEP in ("cuffs", "all"):
    print("cuffs", [x.name for x in cuffs()])
if STEP in ("belt", "all"):
    o = belt(); print("belt", len(o.data.vertices))
if STEP in ("materials", "all"):
    hose_material(); print("hose material set")
