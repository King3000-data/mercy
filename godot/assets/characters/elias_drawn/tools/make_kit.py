"""Elias's missing kit from the approved target, as rigid pieces in the drawn model's bind space:
buckler (left forearm), belt pouch + trowel-dagger (hips), folded boot cuffs (both calves).
Each piece is exported to its own GLB (one mesh, palette-UV'd onto textures/kit_drawn.png) and bound rigidly to
one bone at runtime by DrawnLook._add_kit().

    blender -b --factory-startup --python tools/make_kit.py -- <elias_modular.glb> <out_dir>
"""
import bpy, bmesh, math, sys, os
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree

argv = sys.argv[sys.argv.index("--") + 1:]
SRC, OUT = argv[0], argv[1]

# palette swatches on an 8x1 strip (u centre = (i + 0.5) / 8)
SW = {"leather_dk": 0, "leather": 1, "iron": 2, "iron_lt": 3, "wood": 4, "cuff": 5, "ink": 6, "brass": 7}


def uv_of(name):
    return ((SW[name] + 0.5) / 8.0, 0.5)


bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=SRC)
arm = [o for o in bpy.data.objects if o.type == "ARMATURE"][0]
B = {b.name: (arm.matrix_world @ b.head_local, arm.matrix_world @ b.tail_local) for b in arm.data.bones}
meshes = {o.name: o for o in bpy.data.objects if o.type == "MESH"}
print("MESHES", sorted(meshes))


def bvh_of(names):
    bm = bmesh.new()
    for n in names:
        o = meshes.get(n)
        if o is None:
            continue
        t = bmesh.new()
        t.from_mesh(o.data)
        t.transform(o.matrix_world)
        me = bpy.data.meshes.new("tmp")
        t.to_mesh(me)
        bm.from_mesh(me)
        t.free()
    return BVHTree.FromBMesh(bm), bm


def new_piece(name):
    bm = bmesh.new()
    return bm, bm.loops.layers.uv.verify()


def face(bm, uvl, vs, sw):
    f = bm.faces.new(vs)
    for l in f.loops:
        l[uvl].uv = uv_of(sw)
    return f


def frame(n, up_hint=Vector((0, 0, 1))):
    n = n.normalized()
    a = up_hint - n * up_hint.dot(n)
    if a.length < 1e-4:
        a = Vector((1, 0, 0)) - n * n.x
    a.normalize()
    return a, n.cross(a), n   # up, side, normal


def disc(bm, uvl, c, n, up, radius, dome, rings, sw_rings, seg=24):
    """domed disc: rings list of (r_frac, height_frac) from rim to centre with swatches per band; back face flat"""
    up, side, n = frame(n, up)
    loops = []
    for rf, hf in rings:
        loops.append([bm.verts.new(c + (up * math.cos(2 * math.pi * k / seg) + side * math.sin(2 * math.pi * k / seg))
                                   * radius * rf + n * dome * hf) for k in range(seg)])
    for i in range(len(loops) - 1):
        for k in range(seg):
            k2 = (k + 1) % seg
            face(bm, uvl, (loops[i][k], loops[i][k2], loops[i + 1][k2], loops[i + 1][k]), sw_rings[i])
    tip = bm.verts.new(c + n * dome * 1.15)
    for k in range(seg):
        face(bm, uvl, (loops[-1][k], loops[-1][(k + 1) % seg], tip), sw_rings[-1])
    back = [bm.verts.new(c + (up * math.cos(2 * math.pi * k / seg) + side * math.sin(2 * math.pi * k / seg))
                         * radius - n * 0.006) for k in range(seg)]
    for k in range(seg):
        k2 = (k + 1) % seg
        face(bm, uvl, (loops[0][k2], loops[0][k], back[k], back[k2]), "iron")
    face(bm, uvl, list(reversed(back)), "leather_dk")


def box(bm, uvl, c, ax, ay, az, sw, taper=1.0):
    """box from centre and half-axes; taper scales the -az end (bottom)"""
    vs = []
    for sz in (-1, 1):
        s = taper if sz < 0 else 1.0
        for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
            vs.append(bm.verts.new(c + ax * sx * s + ay * sy + az * sz))
    q = [(0, 1, 2, 3), (4, 7, 6, 5), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)]
    for f in q:
        face(bm, uvl, [vs[i] for i in f], sw)


def export(bm, name):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    for p in me.polygons:
        p.use_smooth = True
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    for o in bpy.context.scene.objects:
        o.select_set(o == ob)
    bpy.context.view_layer.objects.active = ob
    path = os.path.join(OUT, name + ".glb")
    bpy.ops.export_scene.gltf(filepath=path, use_selection=True, export_format="GLB", export_animations=False,
                              export_skins=False, export_materials="NONE")
    print("EXPORTED", path, len(me.vertices))


# ---- buckler on the left forearm (outer side), facing out and a little forward
h, t = B["lowerarm_l"]
d = (t - h).normalized()
c0 = h.lerp(t, 0.52)
out = Vector((0.75, -1.0, 0)) - d * Vector((0.75, -1.0, 0)).dot(d)
out.normalize()
bm, uvl = new_piece("kit_buckler")
disc(bm, uvl, c0 + out * 0.062, out, d, 0.135, 0.030,
     [(1.0, 0.0), (0.90, 0.10), (0.84, 0.25), (0.30, 0.80), (0.22, 1.0)],
     ["iron", "ink", "wood", "iron_lt"])
# two straps meeting the forearm
up_, side_, n_ = frame(out, d)
for s in (-0.05, 0.05):
    box(bm, uvl, c0 + out * 0.040 + up_ * s, side_ * 0.04, up_ * 0.008, n_ * 0.022, "leather_dk")
export(bm, "kit_buckler")

# ---- belt pouch + trowel-dagger on Elias's right hip (viewer's left in the front view), against the tunic
cloth = [n for n in meshes if any(k in n for k in ("tunic", "skirt"))]
bvh, _bm = bvh_of(cloth or list(meshes))
belt_z = B["pelvis"][1].z - 0.05


def on_surface(x, z, toward=Vector((0, -1, 0))):
    o = Vector((x, -0.6, z))
    hit = bvh.ray_cast(o, Vector((0, 1, 0)))
    if hit[0] is None:
        return Vector((x, -0.14, z)), Vector((0, -1, 0))
    return hit[0], hit[1].normalized()


p, nrm = on_surface(-0.135, belt_z - 0.075)
nrm = (nrm + Vector((-0.4, 0, 0))).normalized()
bm, uvl = new_piece("kit_pouch")
up, side, n = frame(nrm)
c = p + n * 0.030
box(bm, uvl, c, side * 0.055, n * 0.022, up * 0.060, "leather", taper=0.85)
# flap over the top half, slightly proud, with a brass stud
box(bm, uvl, c + n * 0.006 + up * 0.028, side * 0.058, n * 0.020, up * 0.034, "leather_dk")
box(bm, uvl, c + n * 0.028 + up * 0.002, side * 0.008, n * 0.004, up * 0.008, "brass")
# belt loop up to the belt line
box(bm, uvl, c + n * -0.010 + up * 0.072, side * 0.015, n * 0.006, up * 0.016, "leather_dk")
export(bm, "kit_pouch")

p, nrm = on_surface(-0.055, belt_z - 0.02)
bm, uvl = new_piece("kit_trowel")
up, side, n = frame(nrm)
tilt = (up * math.cos(0.25) + side * math.sin(0.25)).normalized()   # hangs slightly askew
sd = n.cross(tilt).normalized()
c = p + n * 0.022
# wooden grip above the belt line, then a small iron ferrule, then a pointed trowel blade down the thigh
box(bm, uvl, c + tilt * 0.045, sd * 0.011, n * 0.011, tilt * 0.040, "wood")
box(bm, uvl, c, sd * 0.016, n * 0.008, tilt * 0.006, "iron")
blade = [c - tilt * 0.006 + sd * 0.030, c - tilt * 0.006 - sd * 0.030, c - tilt * 0.165]
f0 = [bm.verts.new(v + n * 0.003) for v in blade]
f1 = [bm.verts.new(v - n * 0.003) for v in blade]
face(bm, uvl, f0, "iron_lt")
face(bm, uvl, list(reversed(f1)), "iron")
for i in range(3):
    j = (i + 1) % 3
    face(bm, uvl, (f0[j], f0[i], f1[i], f1[j]), "ink")
export(bm, "kit_trowel")

# ---- folded boot cuffs: a flared band just over each boot top
bootn = [n for n in meshes if "boot" in n]
for sfx in ("l", "r"):
    h, t = B["calf_" + sfx]
    ax = (h - t).normalized()        # up the shin
    top_z = None
    pts = []
    for nm in bootn:
        o = meshes[nm]
        for v in o.data.vertices:
            w = o.matrix_world @ v.co
            if (w.x > 0) == (sfx == "l"):
                pts.append(w)
    if not pts:
        print("NO BOOT verts for", sfx)
        continue
    top_z = max(p.z for p in pts)
    band = [p for p in pts if p.z > top_z - 0.03]
    cen = sum(band, Vector()) / len(band)
    up, side, n = frame(Vector((0, -1, 0)), ax)
    seg = 20
    # boot top radius per angle
    def rad(a):
        dv = side * math.cos(a) + n * math.sin(a)
        best = 0.04
        for p in band:
            q = p - cen
            q -= ax * q.dot(ax)
            if q.length > 1e-4 and q.normalized().dot(dv) > 0.95:
                best = max(best, q.length)
        return best
    rs = [rad(2 * math.pi * k / seg) for k in range(seg)]
    bm, uvl = new_piece("kit_cuff_" + sfx)
    rows = []
    for zf, grow in ((0.012, 0.010), (-0.040, 0.016), (-0.048, 0.010)):
        rows.append([bm.verts.new(cen + ax * zf + (side * math.cos(2 * math.pi * k / seg) + n * math.sin(
            2 * math.pi * k / seg)) * (rs[k] + grow)) for k in range(seg)])
    inner = [bm.verts.new(cen + ax * 0.012 + (side * math.cos(2 * math.pi * k / seg) + n * math.sin(
        2 * math.pi * k / seg)) * (rs[k] + 0.002)) for k in range(seg)]
    for k in range(seg):
        k2 = (k + 1) % seg
        face(bm, uvl, (rows[0][k], rows[0][k2], rows[1][k2], rows[1][k]), "cuff")
        face(bm, uvl, (rows[1][k], rows[1][k2], rows[2][k2], rows[2][k]), "ink")
        face(bm, uvl, (inner[k2], inner[k], rows[0][k], rows[0][k2]), "leather_dk")
    export(bm, "kit_cuff_" + sfx)
    print("CUFF", sfx, "top", round(top_z, 3))
