"""Build Elias's drawn-style lowered hood (cowl): the character bible (turnaround + Canva portrait) shows the woad hood
pushed DOWN, bunched in a thick roll around the neck and shoulders, open in a V at the front, with the empty hood
bag folded on the upper back. The stock kit only has a raised hood, so the silhouette lost its strongest shape.

    blender -b --factory-startup --python make_cowl.py -- <out.glb>

Coordinates: Elias armature space (Blender Z-up, -Y forward), fitted to elias_cloak's collar (z 1.42-1.47, x +-0.14
at the neck, back y +0.12). DrawnLook skins it rigidly to the UpperChest bone through elias_cloak's Skin.
UV: u = around the neck ring (0 back .. 1), v = around the tube (0..0.4 lining side, 0.4..1 woad outer).
"""
import bpy, bmesh, math, sys
from mathutils import Vector

out = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else "cowl_drawn.glb"

RING = 64
TUBE = 14


def ring_point(a):
    """a: 0 = centre back, pi = centre front. Returns (centre of the tube, tube radius, outward dir)."""
    c = math.cos(a)                     # +1 back, -1 front
    front = max(0.0, -c)                 # 0..1 toward the front
    rx = 0.150 + 0.040 * (1 - abs(c))    # wider over the shoulders, close to the body
    ry = 0.135
    x = math.sin(a) * rx
    y = c * ry + 0.008
    # rides on the shoulders, rises at the back of the neck, drops into a V at the front
    z = 1.430 + 0.012 * max(0.0, c) - 0.075 * front ** 2.2 - 0.022 * (1 - abs(c)) ** 2
    r = 0.020 + 0.008 * max(0.0, c) + 0.008 * (1 - abs(c)) - 0.006 * front ** 1.5   # thin wool collar
    out_d = Vector((math.sin(a), math.cos(a), 0.0)).normalized()
    return Vector((x, y, z)), r, out_d


bm = bmesh.new()
uvl = bm.loops.layers.uv.new("UVMap")
rows = []
for i in range(RING + 1):
    a = 2 * math.pi * i / RING
    cen, r, od = ring_point(a)
    tang = Vector((math.cos(a), -math.sin(a), 0.0))
    up = Vector((0, 0, 1))
    row = []
    # fold wobble: a few soft bunches along the roll
    wob = 1.0 + 0.06 * math.sin(a * 7 + 0.4) + 0.03 * math.sin(a * 13)
    for j in range(TUBE):
        t = 2 * math.pi * j / TUBE
        # flattened vertically (a roll of cloth resting on the shoulders)
        p = cen + od * math.cos(t) * r * wob * 1.15 + up * math.sin(t) * r * wob * 0.8
        row.append(bm.verts.new(p))
    rows.append(row)
for i in range(RING):
    for j in range(TUBE):
        j2 = (j + 1) % TUBE
        f = bm.faces.new((rows[i][j], rows[i + 1][j], rows[i + 1][j2], rows[i][j2]))
        for l, (ii, jj) in zip(f.loops, ((i, j), (i + 1, j), (i + 1, j2 if j2 else TUBE), (i, j2 if j2 else TUBE))):
            l[uvl].uv = (ii / RING, jj / TUBE)

# shoulder drape (approved target): the cloak's upper part falls over both shoulders and the tops of the arms,
# open at the front. A flared skirt below the roll, scalloped hem, outer-cloth UVs.
SK = 4
srows = []
for i in range(RING + 1):
    a = 2 * math.pi * i / RING
    cen, r, od = ring_point(a)
    c = math.cos(a)
    front = max(0.0, -c)
    sh = 1 - abs(c)                                # 1 over the shoulders
    drop = 0.10 + 0.07 * sh + 0.03 * max(0.0, c)   # deepest over the arms
    flare = 0.012 + 0.030 * sh            # falls close to the arms
    hem = 0.012 * math.sin(a * 9)
    row = []
    for k in range(SK + 1):
        t = k / SK
        p0 = cen - Vector((0, 0, r * 0.7))
        p = p0 + od * (r * 0.9 + flare * t ** 0.8) - Vector((0, 0, (drop + hem) * t))
        p -= od * 0.03 * front * t                 # tuck the front edges in
        p -= od * 0.025 * max(0.0, c) * t          # narrows at the back
        row.append(bm.verts.new(p))
    srows.append(row)
for i in range(RING):
    a0 = 2 * math.pi * (i + 0.5) / RING
    if -math.cos(a0) > 0.55:                       # open at the front
        continue
    for k in range(SK):
        f = bm.faces.new((srows[i][k], srows[i][k + 1], srows[i + 1][k + 1], srows[i + 1][k]))
        for l, (ii, kk) in zip(f.loops, ((i, k), (i, k + 1), (i + 1, k + 1), (i + 1, k))):
            l[uvl].uv = (ii / RING, 0.55 + 0.4 * kk / SK)

# hood bag folded on the upper back: a flattened, slightly pointed lobe hanging from the roll
BAG_U, BAG_V = 12, 10
bag = []
for i in range(BAG_V + 1):
    s = i / BAG_V                                   # 0 top (at the roll) .. 1 the tip
    row = []
    for k in range(BAG_U + 1):
        u = k / BAG_U * 2 - 1                       # -1..1 across
        w = 0.10 * (1 - s ** 1.6) + 0.010
        x = u * w
        z = 1.435 - 0.15 * s
        y = 0.135 + 0.014 * (1 - u * u) * (1 - s) + 0.006 * math.sin(s * 3.1)
        row.append(bm.verts.new(Vector((x, y, z))))
    bag.append(row)
for i in range(BAG_V):
    for k in range(BAG_U):
        f = bm.faces.new((bag[i][k], bag[i][k + 1], bag[i + 1][k + 1], bag[i + 1][k]))
        for l, (ii, kk) in zip(f.loops, ((i, k), (i, k + 1), (i + 1, k + 1), (i + 1, k))):
            l[uvl].uv = (0.35 + 0.3 * kk / BAG_U, 0.45 + 0.5 * ii / BAG_V)
cen_f, r_f, od_f = ring_point(math.pi)
cl_c = cen_f + Vector((0, -0.028, -0.030))
cl = []
for k in range(17):
    t = 2 * math.pi * k / 16
    for rr, yy in ((0.018, 0.0), (0.011, -0.004)):
        cl.append(bm.verts.new(cl_c + Vector((math.cos(t) * rr, yy, math.sin(t) * rr * 0.8))))
for k in range(16):
    a_, b_, c_, d_ = cl[2 * k], cl[2 * k + 2], cl[2 * k + 3], cl[2 * k + 1]
    f = bm.faces.new((a_, b_, c_, d_))
    for l in f.loops:
        l[uvl].uv = (0.98, 0.03)
bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
me = bpy.data.meshes.new("cowl")
bm.to_mesh(me)
bm.free()
obj = bpy.data.objects.new("elias_cowl_drawn", me)
bpy.context.scene.collection.objects.link(obj)
mod = obj.modifiers.new("solid", "SOLIDIFY")
mod.thickness = 0.005
bpy.ops.object.select_all(action="DESELECT")
obj.select_set(True)
bpy.context.view_layer.objects.active = obj
bpy.ops.object.modifier_apply(modifier="solid")
for p in me.polygons:
    p.use_smooth = True
mat = bpy.data.materials.new("cowl_drawn")
me.materials.append(mat)
print("COWL verts", len(me.vertices), "faces", len(me.polygons))
bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", use_selection=True, export_apply=True,
                          export_materials="PLACEHOLDER", export_yup=True)
print("EXPORTED", out)
