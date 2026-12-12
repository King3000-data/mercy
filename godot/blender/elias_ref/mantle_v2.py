"""Elias mantle v2: the hood-down shoulder mantle that sits over cloak_v2 (ref: turnaround.jpg).
Covers neck, shoulders and upper arms; V-opening at the chest closed by a clasp at the throat; rolled hood bulk
at the back of the neck. Needs cloak_v2.py next to it (shares islands/weights). Rebuilds `elias_mantle_v2`.
"""
import bpy, bmesh, math, os
from mathutils import Vector
from mathutils.bvhtree import BVHTree

HERE = r"C:/Projects/Personal/Games/mercy/godot/blender/elias_ref"
NS = {}
exec(open(os.path.join(HERE, "cloak_v2.py")).read().replace("\nbuild()\n", "\n"), NS)
ARM = NS["ARM"]
AX = Vector((0.0, 0.0))

Z_TOP = 1.475
COLS, ROWS = 56, 22
CLEAR = 0.02


def bvh():
    """posed body (arms included) + head + cloak_v2, minus the buckler."""
    cov = bpy.data.objects["elias_bc_body"].modifiers.get("HIDE_COVERED")
    if cov:
        cov.show_viewport = False
    dg = bpy.context.evaluated_depsgraph_get()
    dg.update()
    verts, polys = [], []
    for n in ("elias_bc_body", "mh_head", "elias_cloak_v2"):
        o = bpy.data.objects[n]
        bm = bmesh.new()
        bm.from_object(o, dg)
        bm.transform(o.matrix_world)
        skip = set()
        for comp in (NS["_islands"](bm) if n != "elias_cloak_v2" else []):
            xs = [v.co.x for v in comp]
            ys = [v.co.y for v in comp]
            if max(xs) > 0.34 or min(xs) > 0.25 or min(ys) > 0.10:
                skip.update(v.index for v in comp)
        off = len(verts)
        verts += [v.co.copy() for v in bm.verts]
        polys += [[off + v.index for v in f.verts] for f in bm.faces if not any(v.index in skip for v in f.verts)]
        bm.free()
    if cov:
        cov.show_viewport = True
    return BVHTree.FromPolygons(verts, polys)


BVH = bvh()


def body_r(z, th):
    d = Vector((math.sin(math.radians(th)), math.cos(math.radians(th)), 0.0))
    c = Vector((AX.x, AX.y, z))
    hit = BVH.ray_cast(c + d * 0.7, -d, 0.7)
    return (hit[0] - c).length if hit[0] else 0.0


def front_angle(z):
    # V opening: closed at the clasp (z ~1.43), open to ~140 deg by the hem
    t = max(0.0, min(1.0, (1.43 - z) / 0.25))
    return 176.0 + (140.0 - 176.0) * t


def hem_z(u):
    th = abs(u) * 180
    base = 1.10 + 0.10 * (th / 180) ** 2          # back hangs lowest (hood), front points shortest
    side = -0.04 * math.exp(-((th - 95) / 30) ** 2)   # drapes lower over the upper arm
    return base + side


def column(u):
    zs = [Z_TOP - i * 0.004 for i in range(200)]
    prof, rmax = [], 0.0
    hz = hem_z(u)
    for z in zs:
        if z < hz:
            break
        th = u * front_angle(z)
        rb = body_r(z, th)
        if z > Z_TOP - 0.03:
            rb = max(rb, 0.07)
        rmax = max(rmax, rb)
        back = math.cos(math.radians(th))
        hood = 0.045 * max(0.0, back) ** 2 * math.exp(-((z - 1.40) / 0.06) ** 2)   # rolled hood at the nape
        drop = max(0.0, 1.36 - z)
        fold = 0.010 * min(1.0, drop / 0.12) * math.sin(math.radians(th) * 9 + 1.3)
        r = rmax + CLEAR + hood + 0.06 * drop + fold
        prof.append(Vector((math.sin(math.radians(th)) * r, math.cos(math.radians(th)) * r, z)))
    L = [0.0]
    for a, b in zip(prof, prof[1:]):
        L.append(L[-1] + (b - a).length)
    out, j = [], 0
    for i in range(ROWS + 1):
        s = L[-1] * i / ROWS
        while j < len(L) - 2 and L[j + 1] < s:
            j += 1
        t = (s - L[j]) / max(1e-9, L[j + 1] - L[j])
        out.append(prof[j].lerp(prof[j + 1], t))
    return out


def build():
    old = bpy.data.objects.get("elias_mantle_v2")
    if old:
        bpy.data.objects.remove(old)
    grid = [column(-1 + 2 * c / COLS) for c in range(COLS + 1)]
    for _ in range(3):
        g2 = [list(col) for col in grid]
        for c in range(1, COLS):
            for r in range(ROWS + 1):
                g2[c][r] = grid[c][r] * 0.5 + (grid[c - 1][r] + grid[c + 1][r]) * 0.25
        grid = g2
    # never let smoothing pull the cloth inside the body: re-cast each vertex and push it out
    for c in range(COLS + 1):
        for r in range(ROWS + 1):
            p = grid[c][r]
            d2 = Vector((p.x - AX.x, p.y - AX.y))
            if d2.length < 1e-6:
                continue
            th = math.degrees(math.atan2(d2.x, d2.y))
            need = body_r(p.z, th) + CLEAR + 0.010
            if d2.length < need:
                d2 = d2.normalized() * need
                grid[c][r] = Vector((AX.x + d2.x, AX.y + d2.y, p.z))
    bm = bmesh.new()
    V = [[bm.verts.new(grid[c][r]) for r in range(ROWS + 1)] for c in range(COLS + 1)]
    uv = bm.loops.layers.uv.new("UVMap")
    for c in range(COLS):
        for r in range(ROWS):
            f = bm.faces.new((V[c][r], V[c][r + 1], V[c + 1][r + 1], V[c + 1][r]))
            for lp, (cc, rr) in zip(f.loops, ((c, r), (c, r + 1), (c + 1, r + 1), (c + 1, r))):
                lp[uv].uv = (cc / COLS, 1 - rr / ROWS)
    bm.normal_update()
    bm.faces.ensure_lookup_table()
    f0 = bm.faces[len(bm.faces) // 2]
    if f0.normal.to_2d().dot(f0.calc_center_median().to_2d() - AX) < 0:
        bmesh.ops.reverse_faces(bm, faces=bm.faces)
    me = bpy.data.meshes.new("elias_mantle_v2")
    bm.to_mesh(me)
    bm.free()
    for p in me.polygons:
        p.use_smooth = True
    ob = bpy.data.objects.new("elias_mantle_v2", me)
    bpy.context.scene.collection.objects.link(ob)
    me.materials.append(bpy.data.materials["CloakV2"])
    me.materials.append(bpy.data.materials["CloakV2_in"])
    so = ob.modifiers.new("thick", "SOLIDIFY")
    so.thickness = 0.008
    so.offset = -1
    so.material_offset = 1
    weight(ob, grid)
    unpose(ob)
    ob.parent = ARM
    ob.modifiers.new("Armature", "ARMATURE").object = ARM
    print("mantle_v2", len(me.vertices), "verts")
    return ob


def unpose(ob):
    """grid was built around the POSED body; move verts back to rest space so the Armature modifier
    re-applies the pose exactly once (otherwise arm-weighted verts get rotated twice)."""
    from mathutils import Matrix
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
            M = M * (1.0 / tw)
            v.co = M.inverted_safe() @ v.co


def weight(ob, grid):
    G = {}

    def add(name, idx, w):
        if w <= 1e-4:
            return
        if name not in G:
            G[name] = ob.vertex_groups.new(name=name)
        G[name].add([idx], w, "ADD")

    for c in range(COLS + 1):
        for r in range(ROWS + 1):
            idx = c * (ROWS + 1) + r
            p = grid[c][r]
            ws = {}
            side = max(0.0, min(1.0, (abs(p.x) - 0.08) / 0.10))
            arm = max(0.0, min(1.0, (abs(p.x) - 0.17) / 0.06)) * max(0.0, min(1.0, (1.36 - p.z) / 0.08))
            sfx = "l" if p.x > 0 else "r"
            ws["spine_03"] = (1 - side)
            ws[f"clavicle_{sfx}"] = side * (1 - 0.5 * arm)
            ws[f"upperarm_{sfx}"] = side * 0.5 * arm
            if p.y > 0.04 and p.z < 1.42:          # back panel follows the hood chain
                k = max(0.0, min(1.0, (p.y - 0.04) / 0.05)) * (1 - side)
                hood = "hood_c_02" if p.z < 1.30 else "hood_c_01"
                for n in list(ws):
                    ws[n] *= (1 - k)
                ws[hood] = ws.get(hood, 0) + k
            if p.z > Z_TOP - 0.04:
                k = (p.z - (Z_TOP - 0.04)) / 0.04
                for n in list(ws):
                    ws[n] *= (1 - 0.6 * k)
                ws["neck_01"] = ws.get("neck_01", 0) + 0.6 * k
            s = sum(ws.values())
            for n, w in ws.items():
                add(n, idx, w / s)


def hide_covered():
    """mask body verts on the shoulder tops that the mantle covers (they poke through between mantle verts)."""
    dg = bpy.context.evaluated_depsgraph_get()
    m = bpy.data.objects["elias_mantle_v2"]
    t = bmesh.new()
    t.from_object(m, dg)
    t.transform(m.matrix_world)
    mb = BVHTree.FromBMesh(t)
    t.free()
    body = bpy.data.objects["elias_bc_body"]
    masks = [md for md in body.modifiers if md.type == "MASK"]
    for md in masks:
        md.show_viewport = False
    dg = bpy.context.evaluated_depsgraph_get()
    dg.update()
    ev = body.evaluated_get(dg).to_mesh()
    assert len(ev.vertices) == len(body.data.vertices)
    g = body.vertex_groups.get("covered") or body.vertex_groups.new(name="covered")
    g.remove(list(range(len(body.data.vertices))))
    gi = {gr.name: gr.index for gr in body.vertex_groups}
    armi = {gi[n] for n in gi if n.startswith(("upperarm", "lowerarm", "hand"))}
    tb = bmesh.new()
    tb.from_mesh(body.data)
    props = {v.index for comp in NS["_islands"](tb) if len(comp) < 100 for v in comp}   # clasp, scallop, etc.
    tb.free()
    ids = []
    for v, v0 in zip(ev.vertices, body.data.vertices):
        if v0.index in props:
            continue
        p = body.matrix_world @ v.co
        if p.z < 1.33 or p.to_2d().length < 0.075:
            continue
        if p.z < 1.36 and sum(e.weight for e in v0.groups if e.group in armi) > 0.5:
            continue
        d = Vector((p.x, p.y, 0)).normalized()
        hit = mb.ray_cast(Vector((0, 0, p.z)) + d * 0.7, -d, 0.7)
        if hit[0] is not None and hit[0].to_2d().length > p.to_2d().length - 0.05:
            ids.append(v0.index)
    body.evaluated_get(dg).to_mesh_clear()
    for md in masks:
        md.show_viewport = True
    g.add(ids, 1.0, "REPLACE")
    mk = body.modifiers.get("HIDE_COVERED") or body.modifiers.new("HIDE_COVERED", "MASK")
    mk.vertex_group = "covered"
    mk.invert_vertex_group = True
    print("covered verts hidden:", len(ids))


def place_badges():
    """sit the clasp (throat) and scallop (his left chest) on the mantle surface (translation only)."""
    dg = bpy.context.evaluated_depsgraph_get()
    m = bpy.data.objects["elias_mantle_v2"]
    t = bmesh.new()
    t.from_object(m, dg)
    t.transform(m.matrix_world)
    mb = BVHTree.FromBMesh(t)
    t.free()
    body = bpy.data.objects["elias_bc_body"]
    bm = bmesh.new()
    bm.from_mesh(body.data)
    groups = {70: [], 72: []}
    for comp in NS["_islands"](bm):
        if len(comp) not in (70, 72):
            continue
        c0 = sum((v.co for v in comp), Vector()) / len(comp)
        if not (1.25 < c0.z < 1.45) or abs(c0.x) > 0.2:
            continue
        groups[len(comp)] += comp
    for key, comp in groups.items():
        if not comp:
            continue
        cen = sum((v.co for v in comp), Vector()) / len(comp)
        is_clasp = key == 70
        x, z = (0.03, 1.415) if is_clasp else (0.125, 1.365)
        hit = mb.ray_cast(Vector((x, -0.6, z)), Vector((0, 1, 0)), 1.0)
        nrm = hit[1].normalized()
        if nrm.y > 0:
            nrm = -nrm
        if is_clasp:
            nrm = Vector((0, -1, 0.1)).normalized()
        # current facing of the badge = its thinnest principal axis (ring axis / shell normal)
        import numpy as np
        P = np.array([tuple(v.co - cen) for v in comp])
        w, vec = np.linalg.eigh(P.T @ P)
        cur = Vector(vec[:, 0].tolist()).normalized()
        if cur.y > 0:
            cur = -cur
        R = cur.rotation_difference(nrm).to_matrix()
        width = max(v.co.x for v in comp) - min(v.co.x for v in comp)
        sc = 1.6 if (is_clasp and width < 0.05) else 1.0
        tgt = Vector((0.0 if is_clasp else x, hit[0].y, z)) + nrm * (0.006 if is_clasp else 0.009)
        for v in comp:
            v.co = tgt + R @ ((v.co - cen) * sc)
    bm.to_mesh(body.data)
    bm.free()
    body.data.update()


build()
place_badges()
hide_covered()
