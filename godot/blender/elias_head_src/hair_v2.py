"""Elias (16) hair v2: ~14 big sculpted curly clumps + a scalp cap, built on the MPFB-derived head `mh_head`.
Run inside Blender (live MCP or -b): exec(open(<this file>).read()). Rebuilds objects `elias_hair_v2`.
Each lock = list of control points (az deg: 0 front/-Y, 90 = his left/+X; el deg: 90 top; off m above scalp),
plus width, thickness, curl (extra tip curl, rad) and twist.
"""
import bpy, bmesh, math
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree

C = Vector((0, -0.045, 1.630))
HEAD = bpy.data.objects["mh_head"]
BVH = BVHTree.FromObject(HEAD, bpy.context.evaluated_depsgraph_get())


def sdir(az, el):
    a, e = math.radians(az), math.radians(el)
    return Vector((math.sin(a) * math.cos(e), -math.cos(a) * math.cos(e), math.sin(e)))


def centre(az):
    # the skull's back half is centred further back and lower than the face half
    k = max(0.0, min(1.0, (abs(az) - 90) / 60))
    k = k * k * (3 - 2 * k)
    return C + Vector((0, 0.035 * k, -0.015 * k))


def surf(az, el, off):
    dv = sdir(az, el)
    c = centre(az)
    hit = BVH.ray_cast(c + dv * 0.35, -dv, 0.5)
    r = (hit[0] - c).length if hit[0] else 0.09
    return c + dv * (r + off)


def catmull(pts, n):
    P = [pts[0] + (pts[0] - pts[1])] + pts + [pts[-1] + (pts[-1] - pts[-2])]
    out = []
    for i in range(1, len(P) - 2):
        p0, p1, p2, p3 = P[i - 1], P[i], P[i + 1], P[i + 2]
        for k in range(n):
            t = k / n
            t2, t3 = t * t, t * t * t
            out.append(0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t2 + (-p0 + 3 * p1 - 3 * p2 + p3) * t3))
    out.append(pts[-1])
    return out


def lock(bm, ctrl, width, thick, twist=0.0, ring=8, seg=5, belly=0.35):
    pts = catmull([surf(*c) for c in ctrl], seg)
    n = len(pts)
    rings = []
    for i, p in enumerate(pts):
        s = i / (n - 1)
        tan = (pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]).normalized()
        nor = (p - centre(math.degrees(math.atan2(p.x, -(p.y - C.y))))).normalized()
        side = tan.cross(nor).normalized()
        nor = side.cross(tan).normalized()
        ang = twist * s
        side, nor = side * math.cos(ang) + nor * math.sin(ang), nor * math.cos(ang) - side * math.sin(ang)
        prof = (0.85 + 0.35 * math.sin(math.pi * min(1, s / (2 * belly)))) * (1 - s ** 3.0) ** 0.6
        prof = max(prof, 0.22 if i < n - 1 else 0.0)
        w, t = width * 0.5 * prof, thick * 0.5 * prof
        if i == n - 1:
            rings.append([bm.verts.new(p)])
            continue
        rv = []
        for k in range(ring):
            a = 2 * math.pi * k / ring
            # lens cross-section: flat underside, rounded top
            ca, sa = math.cos(a), math.sin(a)
            rv.append(bm.verts.new(p + side * (w * ca) + nor * (t * sa * (1.0 if sa > 0 else 0.45))))
        rings.append(rv)
    for i in range(n - 2):
        a, b = rings[i], rings[i + 1]
        for k in range(ring):
            bm.faces.new((a[k], a[(k + 1) % ring], b[(k + 1) % ring], b[k]))
    tip = rings[-1][0]
    last = rings[-2]
    for k in range(ring):
        bm.faces.new((last[k], last[(k + 1) % ring], tip))
    bm.faces.new(list(reversed(rings[0])))


# (name, control points, width, thickness, twist). Hair grows from a crown whorl (az~170, el~80) and flows
# forward over the top into the fringe, sideways down over the ear tops, and back down to the nape.
# Paths hug the scalp (small offsets); volume comes from layering, not from lifting clumps off the head.
WSCALE, TSCALE = 1.3, 1.0
LOCKS = [
    # fringe: falls over the forehead, sweeping to his right (-X); one curl over the left brow
    ("fringe_c", [(0, 82, 0.008), (-3, 62, 0.016), (-8, 42, 0.016), (-14, 22, 0.012), (-20, 8, 0.01), (-30, 8, 0.007)], 0.040, 0.020, 0.9),
    ("fringe_l", [(20, 80, 0.008), (24, 60, 0.016), (28, 40, 0.016), (32, 24, 0.012), (36, 14, 0.011), (44, 18, 0.007)], 0.040, 0.019, -0.9),
    ("fringe_r", [(-25, 78, 0.008), (-36, 58, 0.016), (-46, 38, 0.014), (-56, 20, 0.012), (-62, 6, 0.01), (-56, -2, 0.007)], 0.040, 0.019, 0.9),
    ("fringe_x", [(8, 76, 0.01), (6, 56, 0.018), (8, 36, 0.016), (12, 20, 0.012), (8, 4, 0.011), (0, 2, 0.007)], 0.030, 0.016, -1.0),
    ("top_f", [(5, 88, 0.01), (12, 72, 0.022), (18, 56, 0.02), (14, 40, 0.016), (6, 30, 0.007)], 0.056, 0.024, -0.4),
    # temples and sides: down over the ear tops, tips flicking forward
    ("temple_l", [(50, 80, 0.008), (56, 60, 0.016), (62, 40, 0.014), (70, 20, 0.012), (74, 6, 0.01), (68, -2, 0.007)], 0.050, 0.020, -0.6),
    ("temple_r", [(-52, 80, 0.008), (-60, 60, 0.016), (-66, 40, 0.014), (-74, 20, 0.012), (-78, 4, 0.01), (-70, -4, 0.007)], 0.050, 0.020, 0.6),
    ("side_l", [(80, 78, 0.008), (88, 58, 0.016), (94, 36, 0.014), (98, 14, 0.012), (96, 6, 0.01), (88, -2, 0.007)], 0.054, 0.022, -0.7),
    ("side_r", [(-80, 78, 0.008), (-88, 58, 0.016), (-94, 36, 0.014), (-98, 14, 0.012), (-96, 6, 0.01), (-88, -2, 0.007)], 0.054, 0.022, 0.7),
    ("side_l2", [(115, 76, 0.008), (118, 54, 0.016), (122, 30, 0.014), (126, 6, 0.012), (124, -2, 0.01), (116, -10, 0.007)], 0.056, 0.022, -0.5),
    ("side_r2", [(-115, 76, 0.008), (-118, 54, 0.016), (-122, 30, 0.014), (-126, 6, 0.012), (-124, -2, 0.01), (-116, -10, 0.007)], 0.056, 0.022, 0.5),
    # back / nape: curls at the collar
    ("back_l", [(145, 74, 0.008), (146, 50, 0.016), (148, 22, 0.014), (150, -6, 0.012), (148, -18, 0.01), (140, -28, 0.007)], 0.058, 0.022, -0.6),
    ("back_c", [(178, 72, 0.008), (180, 48, 0.016), (180, 20, 0.014), (180, -8, 0.012), (178, -22, 0.01), (170, -34, 0.007)], 0.062, 0.022, 0.5),
    ("back_r", [(-145, 74, 0.008), (-146, 50, 0.016), (-148, 22, 0.014), (-150, -6, 0.012), (-148, -18, 0.01), (-140, -28, 0.007)], 0.058, 0.022, 0.6),
    # crown layers from the whorl forward: top volume
    ("crown_l", [(160, 86, 0.008), (120, 88, 0.02), (60, 86, 0.022), (30, 80, 0.018), (20, 70, 0.007)], 0.060, 0.024, -0.3),
    ("crown_r", [(-160, 86, 0.008), (-110, 88, 0.02), (-60, 84, 0.022), (-36, 76, 0.018), (-30, 66, 0.007)], 0.060, 0.024, 0.3),
    # small tousled tufts breaking the silhouette on top
    # behind the ears, down to the nape
    ("ear_back_l", [(105, 70, 0.008), (108, 40, 0.016), (110, 10, 0.014), (112, -6, 0.012), (108, -22, 0.007)], 0.046, 0.019, -0.6),
    ("ear_back_r", [(-105, 70, 0.008), (-108, 40, 0.016), (-110, 10, 0.014), (-112, -6, 0.012), (-108, -22, 0.007)], 0.046, 0.019, 0.6),
    ("tuft_l", [(40, 86, 0.012), (62, 86, 0.03), (82, 78, 0.036), (90, 70, 0.04)], 0.036, 0.016, -1.0),
    ("tuft_r", [(-70, 86, 0.012), (-92, 82, 0.03), (-106, 72, 0.034), (-112, 64, 0.04)], 0.036, 0.016, 1.0),
    ("tuft_f", [(-10, 88, 0.012), (-20, 82, 0.03), (-30, 72, 0.036), (-34, 64, 0.042)], 0.030, 0.014, 1.0),
]


def build():
    old = bpy.data.objects.get("elias_hair_v2")
    if old:
        bpy.data.objects.remove(old)
    bm = bmesh.new()
    # scalp cap: copy of head faces above the hairline, pushed out 7 mm
    hb = bmesh.new()
    hb.from_mesh(HEAD.data)

    def in_hair(p):
        dv = (p - centre(math.degrees(math.atan2(p.x, -(p.y - C.y)))))
        if dv.length < 1e-6:
            return False
        dn = dv.normalized()
        el = math.degrees(math.asin(max(-1, min(1, dn.z))))
        az = math.degrees(math.atan2(dn.x, -dn.y))
        # hairline elevation (deg from C, z=1.63) by |azimuth|: forehead, temple, above ear, behind ear, nape
        pts = [(0, 34), (60, 26), (80, 22), (110, 20), (130, -5), (180, -25)]
        a = abs(az)
        line = pts[-1][1]
        for (a0, l0), (a1, l1) in zip(pts, pts[1:]):
            if a0 <= a <= a1:
                line = l0 + (l1 - l0) * (a - a0) / (a1 - a0)
                break
        return el > line

    keep = [f for f in hb.faces if in_hair(f.calc_center_median())]
    bmesh.ops.delete(hb, geom=[f for f in hb.faces if f not in set(keep)], context="FACES")
    for v in hb.verts:
        v.co += v.normal * 0.007
    me_cap = bpy.data.meshes.new("cap_tmp")
    hb.to_mesh(me_cap)
    hb.free()
    bm.from_mesh(me_cap)
    bpy.data.meshes.remove(me_cap)
    for name, ctrl, w, t, tw in LOCKS:
        lock(bm, ctrl, w * WSCALE, t * TSCALE, tw)
    me = bpy.data.meshes.new("elias_hair_v2")
    bm.to_mesh(me)
    bm.free()
    for p in me.polygons:
        p.use_smooth = True
    ob = bpy.data.objects.new("elias_hair_v2", me)
    bpy.context.scene.collection.objects.link(ob)
    mat = bpy.data.materials.get("HairV2") or bpy.data.materials.new("HairV2")
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (0.042, 0.020, 0.010, 1)
    bsdf.inputs["Roughness"].default_value = 0.7
    me.materials.append(mat)
    print("hair verts", len(me.vertices))
    return ob


build()
