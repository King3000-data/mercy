"""Elias cloak v2: clean quad-grid cloak draped over the arms-down body, open at the front, weighted to the
existing cloak chains (cloak_{r2,r1,c,l1,l2}_01..04) + spine_03 / clavicles. Run inside Blender:
exec(open(<this file>).read()).  Rebuilds object `elias_cloak_v2`.

Shape = 'hang' envelope: at each angle around the body, the cloth radius at height z is the widest body radius
at or above z (fabric falls straight from the widest point above) + clearance + flare. Columns run around the
back from his right front edge to his left front edge; rows run neckline -> hem, resampled by arc length so the
shoulder slope gets as many rows as its length deserves.
"""
import bpy, bmesh, math
from mathutils import Vector
from mathutils.bvhtree import BVHTree

ARM = bpy.data.objects["Elias"]
AX = Vector((0.0, 0.0))            # body axis (x, y)
Z_NECK, Z_HEM = 1.455, 0.34        # neckline height, hem height at the back
COLS, ROWS = 40, 34
CLEAR = 0.022                      # clearance over the body
OPEN_TOP, OPEN_LOW = 172.0, 100.0  # front-edge angle from the back (deg): closed at the clasp, open below
Z_OPEN = 1.30                      # opening is fully wide by this height
FOLD_N, FOLD_A = 7.0, 0.016        # vertical folds: count per radian-ish, amplitude at the hem


def _islands(bm):
    bm.verts.ensure_lookup_table()
    seen, out = set(), []
    for v in bm.verts:
        if v.index in seen:
            continue
        st, comp = [v], []
        seen.add(v.index)
        while st:
            x = st.pop()
            comp.append(x)
            for ed in x.link_edges:
                o = ed.other_vert(x)
                if o.index not in seen:
                    seen.add(o.index)
                    st.append(o)
        out.append(comp)
    return out


def body_bvh():
    """posed body + head, minus props that sit outside the cloak (buckler, boss, old back badges)."""
    dg = bpy.context.evaluated_depsgraph_get()
    verts, polys = [], []
    for n in ("elias_bc_body", "mh_head"):
        o = bpy.data.objects[n]
        bm = bmesh.new()
        bm.from_object(o, dg)
        bm.transform(o.matrix_world)
        skip = set()
        dl = bm.verts.layers.deform.active
        if dl is not None:   # arms below the shoulder hang in FRONT of the cloak edge: leave them out
            arm_ids = {i for g, i in o.vertex_groups.items()
                       if g.startswith(("upperarm", "lowerarm", "hand", "index", "middle", "ring", "pinky", "thumb"))}
            for v in bm.verts:
                if v.co.z < 1.27 and sum(w for gi, w in v[dl].items() if gi in arm_ids) > 0.4:
                    skip.add(v.index)
        for comp in _islands(bm):
            xs = [v.co.x for v in comp]
            ys = [v.co.y for v in comp]
            if max(xs) > 0.34 or min(xs) > 0.25 or min(ys) > 0.10:
                skip.update(v.index for v in comp)
        off = len(verts)
        verts += [v.co.copy() for v in bm.verts]
        polys += [[off + v.index for v in f.verts] for f in bm.faces if not any(v.index in skip for v in f.verts)]
        bm.free()
    return BVHTree.FromPolygons(verts, polys)


BVH = body_bvh()


def body_r(z, th):
    """outermost body radius at height z, angle th (deg, 0 = back/+Y, + = his left/+X)."""
    d = Vector((math.sin(math.radians(th)), math.cos(math.radians(th)), 0.0))
    o = Vector((AX.x, AX.y, z)) + d * 0.7
    hit = BVH.ray_cast(o, -d, 0.7)
    return (hit[0] - Vector((AX.x, AX.y, z))).length if hit[0] else 0.0


def front_angle(z):
    t = max(0.0, min(1.0, (Z_NECK - z) / (Z_NECK - Z_OPEN)))
    t = t * t * (3 - 2 * t)
    return OPEN_TOP + (OPEN_LOW - OPEN_TOP) * t


def column(u):
    """u in [-1, 1] (his right front edge .. back .. left front edge) -> list of points neckline->hem."""
    zs = [Z_NECK - i * 0.005 for i in range(int((Z_NECK - 0.25) / 0.005))]
    prof, rmax = [], 0.0
    hem = Z_HEM + 0.05 * abs(u) ** 2 + 0.018 * math.sin(u * math.pi * FOLD_N * 0.66 + 0.6)  # wavy hem, shorter at the front edges
    for z in zs:
        if z < hem:
            break
        th = u * front_angle(z)
        rb = body_r(z, th)
        if z > Z_NECK - 0.02:                   # collar sits on the neck
            rb = max(rb, 0.065)
        rmax = max(rmax, rb)
        drop = max(0.0, 1.30 - z)
        flare = 0.05 * drop + 0.03 * drop * math.cos(math.radians(th)) ** 2
        fold = FOLD_A * min(1.0, drop / 0.6) * math.sin(math.radians(th) * FOLD_N + 0.6)
        shoulder = 0.012 * max(0.0, min(1.0, (z - 1.30) / 0.06)) * max(0.0, min(1.0, (1.44 - z) / 0.04))
        r = rmax + CLEAR + flare + fold + shoulder
        prof.append(Vector((AX.x + math.sin(math.radians(th)) * r, AX.y + math.cos(math.radians(th)) * r, z)))
    # arc-length resample
    L = [0.0]
    for a, b in zip(prof, prof[1:]):
        L.append(L[-1] + (b - a).length)
    out, j = [], 0
    for i in range(ROWS + 1):
        s = L[-1] * (i / ROWS) ** 1.0
        while j < len(L) - 2 and L[j + 1] < s:
            j += 1
        t = (s - L[j]) / max(1e-9, L[j + 1] - L[j])
        out.append(prof[j].lerp(prof[j + 1], t))
    return out


def build():
    old = bpy.data.objects.get("elias_cloak_v2")
    if old:
        bpy.data.objects.remove(old)
    grid = [column(-1 + 2 * c / COLS) for c in range(COLS + 1)]
    # smooth across columns (removes ray noise) a few passes, keep edges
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
            need = body_r(p.z, th) + CLEAR + 0.012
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
    # outward normals: compare with radial direction
    f0 = bm.faces[len(bm.faces) // 2]
    radial = f0.calc_center_median().to_2d() - AX
    if f0.normal.to_2d().dot(radial) < 0:
        bmesh.ops.reverse_faces(bm, faces=bm.faces)
    me = bpy.data.meshes.new("elias_cloak_v2")
    bm.to_mesh(me)
    bm.free()
    for p in me.polygons:
        p.use_smooth = True
    ob = bpy.data.objects.new("elias_cloak_v2", me)
    bpy.context.scene.collection.objects.link(ob)
    # materials: outer navy, inner darker (solidify material offset)
    def mat(name, rgb):
        m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
        m.use_nodes = True
        b = m.node_tree.nodes["Principled BSDF"]
        b.inputs["Base Color"].default_value = (*rgb, 1)
        b.inputs["Roughness"].default_value = 0.9
        return m
    srgb = lambda h: tuple((int(h[i:i + 2], 16) / 255) ** 2.2 for i in (0, 2, 4))
    me.materials.append(mat("CloakV2", srgb("2f3950")))
    me.materials.append(mat("CloakV2_in", srgb("232b3e")))
    so = ob.modifiers.new("thick", "SOLIDIFY")
    so.thickness = 0.008
    so.offset = -1
    so.material_offset = 1
    so.use_rim = True
    weight(ob, grid)
    ob.parent = ARM
    am = ob.modifiers.new("Armature", "ARMATURE")
    am.object = ARM
    bpy.ops.object.select_all(action="DESELECT")
    print("cloak_v2", len(me.vertices), "verts", len(me.polygons), "quads")
    return ob


CHAINS = [("r2", -121.0), ("r1", -61.0), ("c", 0.0), ("l1", 61.0), ("l2", 121.0)]


def weight(ob, grid):
    bones = ARM.data.bones
    groups = {}

    def g(name):
        if name not in groups:
            groups[name] = ob.vertex_groups.new(name=name)
        return groups[name]

    for c in range(COLS + 1):
        for r in range(ROWS + 1):
            idx = c * (ROWS + 1) + r
            p = grid[c][r]
            th = math.degrees(math.atan2(p.x - AX.x, p.y - AX.y))
            th = max(-121.0, min(121.0, th))
            # angular blend between neighbouring chains
            for (a, ta), (b, tb) in zip(CHAINS, CHAINS[1:]):
                if ta <= th <= tb:
                    t = (th - ta) / (tb - ta)
                    chain_w = [(a, 1 - t), (b, t)]
                    break
            # vertical: blend segment weights along the chain, spine/clavicle above the shoulder line
            top = 1.0 - max(0.0, min(1.0, (1.30 - p.z) / 0.10))   # 1 above 1.30, 0 below 1.20
            ws = {}
            for ch, cw in chain_w:
                heads = [bones[f"cloak_{ch}_0{i}"].head_local.z for i in range(1, 5)] + [bones[f"cloak_{ch}_04"].tail_local.z]
                mids = [(heads[i] + heads[i + 1]) / 2 for i in range(4)]
                if p.z >= mids[0]:
                    seg = [(1, 1.0)]
                elif p.z <= mids[3]:
                    seg = [(4, 1.0)]
                else:
                    for i in range(3):
                        if mids[i + 1] <= p.z <= mids[i]:
                            t = (mids[i] - p.z) / (mids[i] - mids[i + 1])
                            seg = [(i + 1, 1 - t), (i + 2, t)]
                            break
                for si, sw in seg:
                    n = f"cloak_{ch}_0{si}"
                    ws[n] = ws.get(n, 0) + cw * sw * (1 - top)
            if top > 0:
                side = max(0.0, min(1.0, (abs(p.x) - 0.08) / 0.10))
                cl = "clavicle_l" if p.x > 0 else "clavicle_r"
                ws["spine_03"] = ws.get("spine_03", 0) + top * (1 - side)
                ws[cl] = ws.get(cl, 0) + top * side
            if p.z > Z_NECK - 0.03:
                k = (p.z - (Z_NECK - 0.03)) / 0.03
                for n in list(ws):
                    ws[n] *= (1 - 0.5 * k)
                ws["neck_01"] = ws.get("neck_01", 0) + 0.5 * k
            s = sum(ws.values())
            for n, w in ws.items():
                if w > 1e-4:
                    g(n).add([idx], w / s, "REPLACE")


build()
