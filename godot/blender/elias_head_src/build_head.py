"""HYBRID Elias head, step A (Blender): modest hand-built head fitted to the frontalised Hunyuan GUIDE.
 - star-projected quad-sphere onto the guide's outer surface (captures the curly hair-mass silhouette + face planes)
 - decimated to a modest budget, split into Body (face/neck skin) and Hair objects (separate materials, spec 3.4)
 - UVs: skin = front-planar layout (paint-space, landmarks known); hair = cylindrical (crown->nape strokes)
 - exports head_geo.npz for the painter and head_hybrid.blend
"""
import bpy, bmesh, math, os, sys
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

D = os.path.dirname(os.path.abspath(__file__))
argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
TARGET = int(argv[0]) if argv else 2600
g = np.load(os.path.join(D, "guide_front.npz"))
GV, GF = g["v"].astype(float), g["f"]
keep = GV[GF].min(1)[:, 2] > -0.112                       # drop the hood/shoulders: open neck stump
bvh = BVHTree.FromPolygons([Vector(v) for v in GV], GF[keep].tolist())

bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
C = Vector((0.0, 0.018, 0.005))                           # projection centre inside the skull
bm = bmesh.new()
bmesh.ops.create_cube(bm, size=2.0)
bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=40, use_grid_fill=True)
miss = 0
for v in bm.verts:
    d = v.co.normalized()
    hit = bvh.ray_cast(C + d * 0.6, -d, 0.6)
    if hit[0] is None or (hit[0] - C).length < 0.02:
        miss += 1; v.co = C + d * 0.05; continue
    v.co = hit[0]
    if v.co.z < 0.0:                                     # chart reads eye->chin shorter than the guide: x0.9
        v.co.z *= 0.90
    # tame the image-to-3D afro: hair volume beyond the skull ellipsoid is compressed (chart hair sits closer,
    # tousled, covering the ears); keeps silhouette lumps but at ~55 % of their height
    q = v.co - C
    e = Vector((q.x / 0.074, q.y / 0.094, q.z / 0.104))
    rs = q.length / max(e.length, 1e-6)                    # skull radius along this direction
    if q.length > rs and not (q.y < -0.05 and q.z < 0.03 and abs(q.x) < 0.062):
        k = 0.66 if abs(d.x) > 0.55 else 0.76   # c3: fuller mop (0.52/0.62 read as a helmet)
        v.co = C + q.normalized() * (rs + (q.length - rs) * k)
bm.normal_update()
me = bpy.data.meshes.new("head"); bm.to_mesh(me); bm.free()
ob = bpy.data.objects.new("head", me); sc.collection.objects.link(ob)
bpy.context.view_layer.objects.active = ob; ob.select_set(True)
# relax tiny spikes / overhang artefacts, keep silhouette lumps
# hair-region vertex group: heavy smoothing there merges the guide's small curl bumps into a few big locks
vg = ob.vertex_groups.new(name="hairish")
for v in me.vertices:
    q = v.co - C
    face_zone = (q.y < -0.04 and abs(v.co.x) < 0.058 and -0.115 < v.co.z < 0.03) or (v.co.z < -0.035 and q.y < 0.035)
    w = 0.0 if face_zone else min(1.0, max(0.0, (v.co.z + 0.035) / 0.03)) if q.y < 0.035 else 1.0
    vg.add([v.index], w, "REPLACE")
sm0 = ob.modifiers.new("sm0", "SMOOTH"); sm0.factor = 0.7; sm0.iterations = 5; sm0.vertex_group = "hairish"
bpy.ops.object.modifier_apply(modifier="sm0")
import random
random.seed(11)
lumps = [(Vector((random.uniform(-1, 1), random.uniform(-0.2, 1), random.uniform(-0.6, 1))).normalized(),
          random.uniform(0.004, 0.011) * random.choice((1, 1, -0.6)), random.uniform(0.28, 0.45)) for _ in range(0)]
lumps += [(Vector((-0.55, -0.35, 0.75)).normalized(), 0.014, 0.38), (Vector((0.6, -0.2, 0.75)).normalized(), 0.012, 0.38),
          (Vector((0.0, 0.2, 1.0)).normalized(), 0.016, 0.55), (Vector((-1.0, -0.1, 0.25)).normalized(), 0.010, 0.3),
          (Vector((1.0, 0.0, 0.2)).normalized(), 0.010, 0.3)]
for v in me.vertices:
    w = ob.vertex_groups["hairish"].weight(v.index)
    if w <= 0:
        continue
    q = v.co - C; dn = q.normalized()
    disp = sum(a * math.exp(-((1 - dn.dot(d)) / (1 - math.cos(r))) ** 2 * 2) for d, a, r in lumps)
    v.co = v.co + dn * disp * w
# h29: one big swept mass, rising up and to screen-right (+x) on the crown like the chart (no small curl noise)
for v in me.vertices:
    w = ob.vertex_groups["hairish"].weight(v.index)
    if w <= 0 or v.co.z < 0.02:
        continue
    t = min(1.0, (v.co.z - 0.02) / 0.09) * w
    side = min(1.0, max(0.0, (v.co.x + 0.03) / 0.09))
    v.co.x += 0.010 * t * (0.4 + side)
    v.co.z += 0.016 * t * (0.3 + side) * max(0.0, 1 - max(0.0, v.co.y - 0.04) / 0.08)
sm = ob.modifiers.new("sm", "SMOOTH"); sm.factor = 0.5; sm.iterations = 4
bpy.ops.object.modifier_apply(modifier="sm")
dec = ob.modifiers.new("dec", "DECIMATE"); dec.ratio = TARGET / len(me.vertices); dec.use_collapse_triangulate = True
bpy.ops.object.modifier_apply(modifier="dec")
print("HEAD verts", len(ob.data.vertices), "faces", len(ob.data.polygons), "ray misses", miss)

# neck: tapered tube, top hidden inside the head
bm = bmesh.new()
bmesh.ops.create_cone(bm, cap_ends=False, segments=16, radius1=0.040, radius2=0.036, depth=0.10)
bmesh.ops.translate(bm, verts=bm.verts, vec=(0, 0.014, -0.135))
neck = bpy.data.meshes.new("neck"); bm.to_mesh(neck); bm.free()
nob = bpy.data.objects.new("neck", neck); sc.collection.objects.link(nob)


def hairline(x):
    """front hairline height (m) vs x: fringe dips to the brow in the middle-left like the chart, temples lower"""
    ax = abs(x)
    if ax > 0.058:
        return -0.030
    locks = (0.017 * math.exp(-((x + 0.030) / 0.010) ** 2) + 0.007 * math.exp(-((x - 0.000) / 0.006) ** 2)
             + 0.012 * math.exp(-((x - 0.036) / 0.009) ** 2))
    return 0.068 - 6.0 * ax * ax - locks                   # irregular fringe: three locks dip toward the brows


# classify faces: skin = frontal face region below the hairline, under-chin; hair = rest
me = ob.data
mat_idx = []
for p in me.polygons:
    c, n = p.center, p.normal
    skin = (n.y < -0.15 and abs(c.x) < 0.062 and c.z < hairline(c.x) and c.y < 0.03) or (c.z < -0.050 and c.y < 0.035)
    mat_idx.append(0 if skin else 1)
for p, m in zip(me.polygons, mat_idx):
    p.material_index = m
# split into Body(skin) and Hair objects
for nm in ("Body", "Hair"):
    ob.data.materials.append(bpy.data.materials.new(nm))
bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="DESELECT")
ob.active_material_index = 1; bpy.ops.object.material_slot_select(); bpy.ops.mesh.separate(type="SELECTED")
bpy.ops.object.mode_set(mode="OBJECT")
hair = [o for o in bpy.data.objects if o.name.startswith("head.")][0]
hair.name = "hair"; ob.name = "face_guide"
bpy.data.objects.remove(ob)


FLICKS = [  # h29: 12 big sculpted clumps; crown sweeps up-right, sides fall, nape tucks
    ((0.35, -0.35, 1.0), (1.0, 0.0, 0.55), 0.034, 0.020), ((0.75, -0.15, 0.75), (1.0, 0.1, 0.25), 0.030, 0.018),
    ((-0.10, -0.25, 1.0), (1.0, 0.1, 0.70), 0.034, 0.020), ((-0.55, -0.10, 0.85), (0.6, 0.2, 1.0), 0.030, 0.018),
    ((0.05, 0.35, 1.0), (0.8, 0.6, 0.5), 0.030, 0.019), ((1.0, -0.05, 0.25), (0.45, 0.0, -1.0), 0.026, 0.017),
    ((-1.0, -0.10, 0.35), (-0.40, 0.0, -1.0), 0.028, 0.017), ((-1.0, 0.25, -0.05), (-0.3, 0.2, -1.0), 0.024, 0.016),
    ((1.0, 0.30, -0.10), (0.3, 0.2, -1.0), 0.022, 0.015), ((-0.60, 0.80, -0.25), (-0.3, 0.5, -1.0), 0.024, 0.016),
    ((0.55, 0.85, -0.25), (0.3, 0.5, -1.0), 0.022, 0.016), ((-0.75, -0.45, 0.55), (-0.8, -0.2, -0.6), 0.026, 0.017)]
def build_face():
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=32, v_segments=22, radius=1.0)
    for v in bm.verts:
        x, y, z = v.co
        X, Y, Z = x * 0.071, y * 0.084, z * 0.096 + 0.006
        front = max(0.0, -y)
        if Z < -0.010:                                     # cheeks -> narrow youthful chin
            t = min(1.0, (-0.010 - Z) / 0.085)
            X *= 1 - 0.36 * t ** 1.4
            Y = Y * (1 - 0.28 * t) - 0.008 * t * front
        if Z < -0.072:
            Z = -0.070 + (Z + 0.070) * 0.50
        Y -= 0.014 * front
        if -0.0 < Z < 0.022 and front > 0.6:               # brow ridge
            Y -= 0.004 * max(0.0, 1 - abs(Z - 0.016) / 0.008)
        if front > 0.55 and abs(X) < 0.015 and -0.032 < Z < 0.006:   # nose wedge, tip at z -0.028
            k = (1 - abs(X) / 0.015) * min(1.0, (0.006 - Z) / 0.034)
            Y -= 0.017 * k
        for ex in (-0.035, 0.035):                          # eye sockets
            d = math.hypot(X - ex, Z - 0.009)
            if front > 0.6 and d < 0.015:
                Y += 0.0025 * (1 - d / 0.015)
        v.co = Vector((X, Y + 0.012, Z))
    me = bpy.data.meshes.new("face"); bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new("face", me); sc.collection.objects.link(o)
    return o


ob = build_face()
fb = BVHTree.FromObject(ob, bpy.context.evaluated_depsgraph_get())
bm = bmesh.new(); bm.from_mesh(hair.data)
kill = []
for f in bm.faces:
    c = f.calc_center_median(); n = f.normal
    q = c - C
    if (c.z < -0.050 and c.y < -0.025) or c.z < -0.115:   # guide jaw / hood strap (front only); hair ends at the jaw
        kill.append(f); continue
    if n.y < -0.15 and abs(c.x) < 0.062 and c.z < hairline(c.x) and c.y < 0.03:
        kill.append(f)
    elif c.y < -0.045 and abs(c.x) < 0.056 and -0.06 < c.z < hairline(c.x):   # fringe shelf hanging over the brows
        kill.append(f)
bmesh.ops.delete(bm, geom=kill, context="FACES")
bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
pushed = 0
for v in bm.verts:
    q = v.co - C; d = q.normalized()
    hit = fb.ray_cast(C + d * 0.4, -d, 0.4)
    if hit[0] is not None:
        r_face = (hit[0] - C).length
        if q.length < r_face + 0.004:
            v.co = C + d * (r_face + 0.004); pushed += 1
EAR_Z, EAR_Y = -0.022, 0.012                             # c1: ear centre (z, y); hair is tucked behind the ears
for v in bm.verts:                                       # back hair longer: covers the nape (not the ears)
    if v.co.z < 0.0 and v.co.y > 0.035:
        v.co.z *= 1.10
    ez = math.exp(-((v.co.z - EAR_Z) / 0.026) ** 2) * math.exp(-((v.co.y - EAR_Y) / 0.030) ** 2)
    if abs(v.co.x) > 0.060 and ez > 0.05:                # tuck: pull the side hair in to the skull over the ear
        v.co.x = math.copysign(0.060 + (abs(v.co.x) - 0.060) * (1 - 0.92 * ez), v.co.x)
    if v.co.z > -0.02:                                   # wider at the temples / crown like the chart
        v.co.x *= 1.06
    if v.co.z > 0.03:                                    # taller tousled crown (chart hair rises well above the skull)
        v.co.z = 0.03 + (v.co.z - 0.03) * 1.07
# h30 sculpted clumps: each clump = an elongated ridge on the shell (root -> grow dir), raised ~7 mm, with the tip
# kicked out; neighbours meet in grooves. max() over clumps keeps them distinct.
_tmp = bmesh.new(); _tmp.from_mesh(hair.data); _hb = BVHTree.FromBMesh(_tmp); _tmp.free()
CL = []
for (dr, grow, L, WD) in FLICKS:
    d = Vector(dr).normalized()
    hit = _hb.ray_cast(C + d * 0.4, -d, 0.4)
    if hit[0] is None:
        continue
    n = (hit[0] - C).normalized()
    g = Vector(grow).normalized(); g = (g - n * g.dot(n)).normalized()
    CL.append((hit[0], n, g, L * 1.9, WD * 1.0))
bm.normal_update()
crest_l = bm.verts.layers.float.new("crest")
disp = []; crest = []
for v in bm.verts:
    best = 0.0; bc = 0.0
    for P, n, g, L, W in CL:
        q = v.co - P
        a = q.dot(g); b = (q - g * a - n * q.dot(n)).length
        if a < -0.012 or a > L * 1.05:
            continue
        along = min(1.0, (a + 0.012) / 0.012) * (1 - max(0.0, (a - 0.6 * L) / (0.45 * L)) ** 2)
        wid = W * (1 - 0.55 * max(0.0, a) / L)
        prof = math.exp(-(b / wid) ** 2 * 1.6) * max(0.0, along)
        h_ = 0.010 + 0.010 * max(0.0, a) / L + (0.007 if a > 0.7 * L else 0.0) * (a - 0.7 * L) / (0.3 * L)
        best = max(best, prof * h_)
        bc = max(bc, prof)
    disp.append(best); crest.append(bc)
for v, dv, cr in zip(bm.verts, disp, crest):
    nrm = (v.co - C).normalized()
    v.co += nrm * (dv - 0.004 * max(0.0, 1 - cr / 0.35))
    v[crest_l] = cr
bm.to_mesh(hair.data); bm.free()
print("FACE hand-built verts", len(ob.data.vertices), "hair pushed", pushed, "clumps", len(CL))
# remove the front strap (hood string the image-to-3D fused onto the head) and loose hair islands
bm = bmesh.new(); bm.from_mesh(hair.data)
bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.z < -0.080 and v.co.y < 0.0], context="VERTS")
_ear = [f for f in bm.faces if abs(f.calc_center_median().x) > 0.050 and ((f.calc_center_median().z - EAR_Z) / 0.024) ** 2
        + ((f.calc_center_median().y - EAR_Y) / 0.020) ** 2 < 1.0]
bmesh.ops.delete(bm, geom=_ear, context="FACES")      # c3: window in the side hair: the ear shows (lead b18r #4)
bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
print("EAR windows: hair faces removed", len(_ear))
bm.verts.ensure_lookup_table()
seen = set(); islands = []
for v in bm.verts:
    if v.index in seen:
        continue
    st = [v]; comp = []
    seen.add(v.index)
    while st:
        u = st.pop(); comp.append(u)
        for e in u.link_edges:
            w = e.other_vert(u)
            if w.index not in seen:
                seen.add(w.index); st.append(w)
    islands.append(comp)
islands.sort(key=len, reverse=True)
kill = [v for comp in islands[1:] if len(comp) < 60 for v in comp]
bmesh.ops.delete(bm, geom=kill, context="VERTS")
bm.to_mesh(hair.data); bm.free()
print("HAIR islands", [len(c) for c in islands[:5]], "killed", len(kill))
# explicit fringe locks (spec 3.1.4 solid clumps): tapered, flattened, laid 3-9 mm off the forehead, swept, tips at the
# brows on the left like the chart. Joined into the hair object (shares the hair albedo / UV).
LOCKS = [(-0.048, -0.064, 0.036, 0.017), (-0.027, -0.044, 0.040, 0.019), (-0.004, 0.008, 0.046, 0.017),
         (0.020, 0.038, 0.044, 0.018), (0.044, 0.064, 0.036, 0.015)]   # c1: tips 8-10 mm higher (brows show)
bm = bmesh.new()
for (xr, xt, zt, wd) in LOCKS:
    rings = []
    zr = hairline(xr) + 0.012
    for i in range(7):
        t = i / 6
        x = xr + (xt - xr) * (t ** 1.3) ; z = zr + (zt - zr) * t
        hit = fb.ray_cast(Vector((x, -0.4, z)), Vector((0, 1, 0)), 0.6)
        ys = hit[0].y if hit[0] is not None else -0.08
        y = ys - (0.0035 + 0.0065 * (1 - t))
        w = wd * (1 - 0.75 * t) * 0.5; th = 0.0030 * (1 - 0.5 * t) + 0.0015
        rings.append([bm.verts.new((x + w * math.cos(a), y + th * math.sin(a), z)) for a in [2 * math.pi * k / 6 for k in range(6)]])
    tip = bm.verts.new((xt + 0.002 * (1 if xt > xr else -1), rings[-1][0].co.y, zt - 0.006))
    for i in range(6):
        for k in range(6):
            bm.faces.new((rings[i][k], rings[i][(k + 1) % 6], rings[i + 1][(k + 1) % 6], rings[i + 1][k]))
    for k in range(6):
        bm.faces.new((rings[6][k], rings[6][(k + 1) % 6], tip))
    bm.faces.new(list(reversed(rings[0])))
# silhouette flicks (chart: tousled outline with locks kicking out at temples, crown and nape): tapered clumps rooted
# on the hair shell, growing outward + down, 14-22 mm long
_hm = hair.data
_hbm = bmesh.new(); _hbm.from_mesh(_hm); hb = BVHTree.FromBMesh(_hbm); _hbm.free()
FLICKS = [  # h29: 12 big sculpted clumps; crown sweeps up-right, sides fall, nape tucks
    ((0.35, -0.35, 1.0), (1.0, 0.0, 0.55), 0.034, 0.020), ((0.75, -0.15, 0.75), (1.0, 0.1, 0.25), 0.030, 0.018),
    ((-0.10, -0.25, 1.0), (1.0, 0.1, 0.70), 0.034, 0.020), ((-0.55, -0.10, 0.85), (0.6, 0.2, 1.0), 0.030, 0.018),
    ((0.05, 0.35, 1.0), (0.8, 0.6, 0.5), 0.030, 0.019), ((1.0, -0.05, 0.25), (0.45, 0.0, -1.0), 0.026, 0.017),
    ((-1.0, -0.10, 0.35), (-0.40, 0.0, -1.0), 0.028, 0.017), ((-1.0, 0.25, -0.05), (-0.3, 0.2, -1.0), 0.024, 0.016),
    ((1.0, 0.30, -0.10), (0.3, 0.2, -1.0), 0.022, 0.015), ((-0.60, 0.80, -0.25), (-0.3, 0.5, -1.0), 0.024, 0.016),
    ((0.55, 0.85, -0.25), (0.3, 0.5, -1.0), 0.022, 0.016), ((-0.75, -0.45, 0.55), (-0.8, -0.2, -0.6), 0.026, 0.017)]
MOP = [  # c1 (lead b18r #4): messy dark-brown mop - locks that break the outline at the crown and the sides
    ((0.20, -0.30, 1.0), (1.0, -0.3, 0.55), 0.030, 0.017), ((-0.30, -0.25, 1.0), (-1.0, -0.3, 0.45), 0.028, 0.016),
    ((0.00, 0.30, 1.0), (0.2, 0.7, 0.8), 0.026, 0.016), ((0.45, 0.20, 0.90), (1.0, 0.2, 0.35), 0.026, 0.015),
    ((-0.55, 0.15, 0.85), (-1.0, 0.1, 0.25), 0.026, 0.015), ((0.85, 0.05, 0.45), (1.0, 0.1, -0.35), 0.024, 0.014),
    ((-0.85, 0.05, 0.45), (-1.0, 0.1, -0.35), 0.024, 0.014), ((0.75, 0.75, -0.15), (0.6, 0.5, -1.0), 0.022, 0.014),
    ((-0.75, 0.75, -0.15), (-0.6, 0.5, -1.0), 0.022, 0.014), ((0.55, -0.55, 0.65), (0.9, -0.4, -0.2), 0.020, 0.012),
    ((-0.50, -0.55, 0.70), (-0.9, -0.4, -0.1), 0.020, 0.012), ((0.10, 0.80, 0.60), (0.1, 1.0, -0.2), 0.022, 0.014)]
for (dr, grow, L, WD) in MOP:
    d = Vector(dr).normalized()
    hit = hb.ray_cast(C + d * 0.4, -d, 0.4)
    if hit[0] is None:
        continue
    r0 = hit[0] - d * 0.004
    L *= 0.95
    g_ = (Vector(grow).normalized() * 0.65 + d * 0.35).normalized()   # kick out of the mass: breaks the outline
    side = g_.cross(d).normalized(); up_ = side.cross(g_).normalized()
    if up_.dot(d) < 0:
        up_ = -up_
    rings = []
    for i in range(5):
        t = i / 4
        c = r0 + g_ * L * t + d * (0.003 * math.sin(t * math.pi) + 0.006 * t * t)
        w = WD * 1.4 * (1 - 0.55 * t); th = 0.0105 * (1 - 0.45 * t)   # c2: chunky locks (thin ones read as whiskers)
        rings.append([bm.verts.new(c + side * w * math.cos(a) + up_ * th * math.sin(a)) for a in [2 * math.pi * k / 6 for k in range(6)]])
    tip = bm.verts.new(r0 + g_ * L * 1.2)
    for i in range(4):
        for k in range(6):
            bm.faces.new((rings[i][k], rings[i][(k + 1) % 6], rings[i + 1][(k + 1) % 6], rings[i + 1][k]))
    for k in range(6):
        bm.faces.new((rings[4][k], rings[4][(k + 1) % 6], tip))
    bm.faces.new(list(reversed(rings[0])))
bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
lm = bpy.data.meshes.new("locks"); bm.to_mesh(lm); bm.free()
lo_ = bpy.data.objects.new("locks", lm); sc.collection.objects.link(lo_)
bpy.ops.object.select_all(action="DESELECT"); lo_.select_set(True); hair.select_set(True)
bpy.context.view_layer.objects.active = hair; bpy.ops.object.join()
print("LOCKS", len(LOCKS), "hair verts", len(hair.data.vertices))
# c1 ears (lead b18r #4): a flattened ellipsoid with a rim, tilted back, outside the tucked hair
bm = bmesh.new()
for sx in (-1, 1):
    e = bmesh.ops.create_uvsphere(bm, u_segments=10, v_segments=8, radius=1.0)
    vs = e["verts"]
    for v in vs:
        x, y, z = v.co
        v.co = Vector((x * 0.0090, y * 0.015, z * 0.026))
        if x * sx < 0:                                     # flatten the skull side
            v.co.x *= 0.4
    from mathutils import Matrix
    M = Matrix.Translation((sx * 0.074, EAR_Y, EAR_Z)) @ Matrix.Rotation(sx * 0.30, 4, "Z") @ Matrix.Rotation(-0.18, 4, "X")
    for v in vs:
        v.co = M @ v.co
em = bpy.data.meshes.new("ears"); bm.to_mesh(em); bm.free()
eo = bpy.data.objects.new("ears", em); sc.collection.objects.link(eo)
bpy.ops.object.select_all(action="DESELECT"); eo.select_set(True); ob.select_set(True)
bpy.context.view_layer.objects.active = ob; bpy.ops.object.join()
print("EARS joined; face verts", len(ob.data.vertices))
# skin UV (front planar) + hair UV (cylindrical) - same frames the painter uses
FX, FZ0, FZ1 = 0.10, -0.215, 0.075                       # skin paint frame x in [-FX, FX], z in [FZ0, FZ1]
for o in (ob, nob):
    o.data.uv_layers.new(name="UV") if "UV" not in o.data.uv_layers else None
    uvl = o.data.uv_layers["UV"].data
    for p in o.data.polygons:
        for li in p.loop_indices:
            v = o.data.vertices[o.data.loops[li].vertex_index].co
            uvl[li].uv = ((v.x + FX) / (2 * FX), (v.z - FZ0) / (FZ1 - FZ0))
hair.data.uv_layers.new(name="UV")
uvl = hair.data.uv_layers["UV"].data
HZ0, HZ1 = -0.16, 0.19
for p in hair.data.polygons:
    cu = (math.atan2(p.center.x, -(p.center.y - 0.018)) / (2 * math.pi) + 0.5)
    for li in p.loop_indices:
        v = hair.data.vertices[hair.data.loops[li].vertex_index].co
        u = math.atan2(v.x, -(v.y - 0.018)) / (2 * math.pi) + 0.5
        if abs(u - cu) > 0.5:                              # seam at the back: keep the face continuous
            u += 1 if cu > u else -1
        uvl[li].uv = (u, (v.z - HZ0) / (HZ1 - HZ0))
for o in (ob, nob, hair):
    for p in o.data.polygons:
        p.use_smooth = True


def cavity(o):
    """per-vertex concavity for painting curl crevices into the albedo"""
    bm = bmesh.new(); bm.from_mesh(o.data); bm.verts.ensure_lookup_table(); bm.normal_update()
    out = np.zeros(len(bm.verts))
    for v in bm.verts:
        if not v.link_edges:
            continue
        acc = 0.0
        for e in v.link_edges:
            w = e.other_vert(v)
            dv = (w.co - v.co)
            if dv.length > 1e-6:
                acc += v.normal.dot(dv.normalized())
        out[v.index] = acc / len(v.link_edges)
    bm.free()
    return out


def export(o):
    m = o.data
    m.calc_loop_triangles()
    V = np.array([v.co[:] for v in m.vertices]); N = np.array([v.normal[:] for v in m.vertices])
    T = np.array([t.vertices[:] for t in m.loop_triangles])
    UV = np.array([[m.uv_layers["UV"].data[l].uv[:] for l in t.loops] for t in m.loop_triangles])
    cr = np.array([a.value for a in m.attributes["crest"].data]) if "crest" in m.attributes else np.zeros(len(V))
    return dict(v=V, n=N, t=T, uv=UV, cav=cavity(o), crest=cr)


geo = {}
for nm, o in (("face", ob), ("neck", nob), ("hair", hair)):
    for k, v in export(o).items():
        geo[f"{nm}_{k}"] = v
np.savez_compressed(os.path.join(D, "head_geo.npz"), **geo)
print("SPLIT face", len(ob.data.vertices), "hair", len(hair.data.vertices), "neck", len(nob.data.vertices),
      "total", len(ob.data.vertices) + len(hair.data.vertices) + len(nob.data.vertices))
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(D, "head_hybrid.blend"))
print("BUILD DONE")
