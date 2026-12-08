"""Build Elias's drawn-style hair: a scalp shell + ~44 clumped, tapered lock shells (solid, so the ink hull outlines
every clump the way a Belmont's Curse illustration inks each hair mass). Matches the key art: tousled locks from a
crown whorl, a few falling over the forehead, swept a little to his left, ragged at the nape and over the ears.

    blender -b --factory-startup --python make_hair.py -- <out.glb>

Coordinates are Elias armature space (Blender Z-up, -Y forward); the glTF exporter converts to Godot's Y-up exactly
as it did for elias_modular.glb, so DrawnLook can attach the mesh to the head bone with the inverse head rest.
"""
import bpy, bmesh, math, random, sys
from mathutils import Vector, Matrix

out = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else "hair_drawn.glb"
random.seed(7)

# scalp ellipsoid fitted to elias_hair bounds (x +-0.097, y -0.178..0.054, z 1.516..1.7385) minus the hair volume
C = Vector((0.0, -0.058, 1.622))
R = Vector((0.084, 0.100, 0.104))
WHORL = Vector((0.012, 0.035, 1.722))


def on_ellipsoid(d, lift=0.0):
    """Point on the ellipsoid along direction d from C (+ lift along the normal)."""
    d = d.normalized()
    t = 1.0 / math.sqrt((d.x / R.x) ** 2 + (d.y / R.y) ** 2 + (d.z / R.z) ** 2)
    p = C + d * t
    n = Vector(((p.x - C.x) / R.x ** 2, (p.y - C.y) / R.y ** 2, (p.z - C.z) / R.z ** 2)).normalized()
    return p + n * lift, n


def hairline_ok(p):
    """Inside the hair region: above the forehead line at the front, above the ears at the sides, to the nape."""
    front = -(p.y - C.y) / R.y          # 1 at the face
    side = abs(p.x - C.x) / R.x
    if front > 0.55:
        return p.z > 1.668 - 0.05 * side
    if side > 0.75 and front > -0.2:
        return p.z > 1.605 - 0.03 * (1 - front)
    return p.z > 1.540


def project(p, lift):
    return on_ellipsoid(p - C, lift)


# ---------------------------------------------------------------- scalp shell
bm = bmesh.new()
bmesh.ops.create_uvsphere(bm, u_segments=72, v_segments=44, radius=1.0)
for v in bm.verts:
    d = v.co.copy()
    v.co, _ = on_ellipsoid(d, 0.007)
kill = [v for v in bm.verts if not hairline_ok(v.co)]
bmesh.ops.delete(bm, geom=kill, context="VERTS")
uvl = bm.loops.layers.uv.new("UVMap")
for f in bm.faces:
    for l in f.loops:
        l[uvl].uv = (0.5, 0.06)          # cap = root colour of the strip texture
cap = bpy.data.meshes.new("cap")
bm.to_mesh(cap)
bm.free()


# ---------------------------------------------------------------- locks
def lock_mesh(bm, uvl, root_dir, length, width, flat, curl, sweep, droop, ring=7, segs=7, lift=0.006):
    """Sweep a flattened ellipse along a path that hugs the scalp, then peels off at the tip."""
    p0, n0 = on_ellipsoid(root_dir, lift)
    # surface flow: away from the whorl, plus gravity, plus a sideways sweep
    away = (p0 - WHORL)
    away -= n0 * away.dot(n0)
    grav = Vector((0, 0, -1))
    grav -= n0 * grav.dot(n0)
    t = (away.normalized() * (1 - droop) + grav.normalized() * droop + Vector((sweep, 0, 0)))
    t -= n0 * t.dot(n0)
    t.normalize()
    pts, nrms = [p0], [n0]
    step = length / segs
    p, n = p0, n0
    for i in range(1, segs + 1):
        f = i / segs
        p_next = p + t * step
        hug, nn = project(p_next, lift + 0.004 * f)
        # tip peels off the scalp (curl) - the tousle
        p_next = hug + nn * (curl * f * f * length * 0.35)
        g = Vector((0, 0, -1))
        t = (t * 0.8 + (g - nn * g.dot(nn)).normalized() * 0.2 * droop)
        t -= nn * t.dot(nn)
        t.normalize()
        pts.append(p_next)
        nrms.append(nn)
        p, n = hug, nn
    rings = []
    for i, (p, n) in enumerate(zip(pts, nrms)):
        f = i / segs
        tan = (pts[min(i + 1, segs)] - pts[max(i - 1, 0)]).normalized()
        side = tan.cross(n).normalized()
        up = side.cross(tan).normalized()
        w = width * (1.0 - 0.85 * f ** 2.2) * (0.8 + 0.2 * math.sin(math.pi * min(1, f * 1.6)))
        w = max(w, 0.0008)
        h = w * flat
        r = []
        for k in range(ring):
            a = 2 * math.pi * k / ring
            co = p + side * (math.cos(a) * w) + up * (math.sin(a) * h + h * 0.6)
            r.append(bm.verts.new(co))
        rings.append(r)
    for i in range(segs):
        for k in range(ring):
            a, b = rings[i][k], rings[i][(k + 1) % ring]
            c, d = rings[i + 1][(k + 1) % ring], rings[i + 1][k]
            f = bm.faces.new((a, b, c, d))
            for l, (u, v) in zip(f.loops, ((k / ring, i / segs), ((k + 1) / ring, i / segs),
                                           ((k + 1) / ring, (i + 1) / segs), (k / ring, (i + 1) / segs))):
                l[uvl].uv = (u, 0.06 + 0.9 * v)
    tip = bm.verts.new(pts[-1] + (pts[-1] - pts[-2]).normalized() * 0.004)
    for k in range(ring):
        f = bm.faces.new((rings[-1][k], rings[-1][(k + 1) % ring], tip))
        for l in f.loops:
            l[uvl].uv = (0.5, 0.97)
    root_cap = bm.faces.new(list(reversed(rings[0])))
    for l in root_cap.loops:
        l[uvl].uv = (0.5, 0.06)


bm = bmesh.new()
uvl = bm.loops.layers.uv.new("UVMap")
locks = []   # (dir from C, length, width, flatness, curl, sweep, droop, lift)
# back: three overlapping rows from the nape up, each row lying on the one below (layered, never bald)
for row, (zz, L0, lift) in enumerate(((-0.35, 0.09, 0.006), (0.05, 0.115, 0.012), (0.45, 0.125, 0.017),
                                      (0.8, 0.115, 0.020))):
    n = 8 - row
    for i in range(n):
        a = math.pi * ((i + 0.5 * (row % 2)) / (n - 1) - 0.5) * 1.05   # stay behind the ears
        d = Vector((math.sin(a) * 0.9, math.cos(a) * 0.9, zz + random.uniform(-0.06, 0.06)))
        locks.append((d, L0 * random.uniform(0.9, 1.15), random.uniform(0.036, 0.044), 0.40,
                      random.uniform(0.25, 0.55), math.sin(a) * 0.15, 0.9, lift))
# sides: rooted high over the temple, hanging straight down over the top of the ear
for sx in (-1, 1):
    # temple lock: covers the temple in front of the ear (no skin wedge between hair and ear)
    locks.append((Vector((sx * 0.8, -0.62, 0.45)), 0.10, 0.032, 0.38, 0.2, 0.0, 1.0, 0.014))
    for i in range(4):
        d = Vector((sx * 0.85, -0.2 + i * 0.28, 0.6 + random.uniform(-0.05, 0.05)))
        locks.append((d, random.uniform(0.085, 0.10), random.uniform(0.036, 0.042), 0.38, random.uniform(0.35, 0.6),
                      0.0, 1.0, 0.016))
# crown / top: radiate from the whorl, tips lifting (the tousle)
for i in range(13):
    a = 2 * math.pi * i / 13 + random.uniform(-0.15, 0.15)
    d = Vector((math.sin(a) * 0.5, -math.cos(a) * 0.5 + 0.2, 0.9))
    locks.append((d, random.uniform(0.10, 0.13), random.uniform(0.036, 0.043), 0.40, random.uniform(0.4, 0.8),
                  random.uniform(0.0, 0.25), 0.35, 0.018))
# fringe: a few broad locks over the forehead, all swept to his left, one stray falling over the brow
for x, z, L, w, sw, curl in ((-0.055, 1.700, 0.095, 0.032, 0.45, 0.3), (-0.022, 1.708, 0.105, 0.034, 0.5, 0.3),
                             (0.012, 1.708, 0.100, 0.032, 0.6, 0.35), (0.045, 1.700, 0.095, 0.030, 0.65, 0.3),
                             (-0.035, 1.712, 0.125, 0.024, 0.3, 0.2), (0.025, 1.712, 0.115, 0.022, 0.2, 0.25)):
    locks.append((Vector((x, -0.12, z)) - C, L, w, 0.36, curl, sw, 0.6, 0.018))
for d, L, w, flat, curl, sw, droop, lift in locks:
    lock_mesh(bm, uvl, d, L, w, flat, curl, sw, droop, lift=lift)
lk = bpy.data.meshes.new("locks")
bm.to_mesh(lk)
bm.free()

# ---------------------------------------------------------------- object, material, export
obj = bpy.data.objects.new("elias_hair_drawn", cap)
bpy.context.scene.collection.objects.link(obj)
ol = bpy.data.objects.new("locks", lk)
bpy.context.scene.collection.objects.link(ol)
bpy.ops.object.select_all(action="DESELECT")
obj.select_set(True)
ol.select_set(True)
bpy.context.view_layer.objects.active = obj
bpy.ops.object.join()
me = obj.data
for p in me.polygons:
    p.use_smooth = True
mat = bpy.data.materials.new("hair_drawn")
me.materials.append(mat)
print("HAIR verts", len(me.vertices), "faces", len(me.polygons), "locks", len(locks))
bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", use_selection=True, export_apply=True,
                          export_materials="PLACEHOLDER", export_yup=True)
print("EXPORTED", out)
