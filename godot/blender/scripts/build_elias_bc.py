"""Elias, Belmont's Curse rebuild (DRAW). One modest skinned mesh set on the SHARED game skeleton:
    elias_bc_body  (material Body : skin + tunic + hose + boots + belt + kit, one painted albedo atlas)
    elias_bc_hair  (material Hair : the hybrid sculpted head hair)
    elias_bc_cape  (material Cape : cloak over both shoulders + lowered hood, solidified = real backfaces)
plus spring-bone chains for cape / hood / hair (elias_bc_cloth.json, read by MercyCloth - FIX owns the sim).

  blender -b godot/blender/elias.blend --python godot/blender/scripts/build_elias_bc.py -- [head_blend] [--no-export]

Albedo-only: every texture is painted here (numpy), no normal / roughness maps. Target:
docs/character-bible/elias/model_target_approved.png (16, beardless, red tunic, navy cloak, scallop, buckler).
Head + hair come from the hybrid head pipeline (blender/elias_head_src/head_hybrid.blend, eye-centre origin, metres).
"""
import sys, os, math, json, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, bmesh
import numpy as np
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree
import mercy_garments as mg
import mercy_build as mb

ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
HEAD_BLEND = next((a for a in ARGS if a.endswith(".blend")),
                  os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "elias_head_src", "head_hybrid.blend"))
EXPORT = "--no-export" not in ARGS
ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
OUT = os.path.join(ROOT, "assets", "characters", "elias_drawn")
SAVE = os.path.join(ROOT, "blender", "elias_bc.blend")
ATLAS = 2048

def srgb(h):
    h = h.lstrip("#")
    return np.array([int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)])

# sRGB palette sampled from the approved target
PAL = {
    "skin": srgb("#c27c52"), "tunic": srgb("#7a3326"), "cuff": srgb("#7a4c30"), "hose": srgb("#5f3a26"),
    "boot": srgb("#4a2d1c"), "bootcuff": srgb("#5a3722"), "belt": srgb("#5c3a25"), "buckle": srgb("#b09a6a"),
    "pouch": srgb("#7d5536"), "blade": srgb("#9a9894"), "wood": srgb("#8a5a32"), "buck_face": srgb("#4a403b"),
    "buck_rim": srgb("#6e6c6a"), "buck_boss": srgb("#8f8d8a"), "shell": srgb("#cfc8bb"), "iron": srgb("#8a8884"),
    "cape": srgb("#2f3950"), "cape_hi": srgb("#4a5f8e"), "cape_in": srgb("#232b3e"), "hair": srgb("#382619"), "lace": srgb("#3a2418"),
}

# ------------------------------------------------------------------ scene
arm = bpy.data.objects["Elias"]
src_body = bpy.data.objects["elias_body"]
ctx = mb.Ctx(arm, src_body)
B = ctx.b
for o in list(bpy.data.objects):
    if o.type == 'MESH' and o.name not in ("elias_body", "elias_hose", "elias_shoes", "elias_tunic", "elias_tunic_skirt"):
        bpy.data.objects.remove(o, do_unlink=True)
hose_src, shoes_src = bpy.data.objects["elias_hose"], bpy.data.objects["elias_shoes"]
tun_src, skirt_src = bpy.data.objects["elias_tunic"], bpy.data.objects["elias_tunic_skirt"]

def dup(ob, name):
    o = ob.copy(); o.data = ob.data.copy(); o.name = name
    bpy.context.scene.collection.objects.link(o)
    for md in list(o.modifiers):
        o.modifiers.remove(md)
    o.parent = None; o.matrix_world = ob.matrix_world.copy()
    return o

def apply_xf(o):
    mg.activate(o)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

def clear_uv_mat(o):
    while o.data.uv_layers:
        o.data.uv_layers.remove(o.data.uv_layers[0])
    o.data.materials.clear()

# weight source: body + hose + shoes (the body has no legs under the clothes)
wsrc = dup(src_body, "_wsrc")
for s_ in (hose_src, shoes_src, tun_src, skirt_src):
    t = dup(s_, "_tmp"); mg.activate(wsrc); t.select_set(True); bpy.ops.object.join()
apply_xf(wsrc)
full_bvh = mg.body_bvh([src_body, hose_src, shoes_src, tun_src, skirt_src])
torso_bvh = mg.body_bvh([src_body, tun_src])
NECK_Z = B["neck_01"][0].z
EYE = Vector((0.0, -0.1483, 1.5993))
parts = {}           # name -> (object, atlas rect or None)

# ------------------------------------------------------------------ tunic (fitted shells, already weighted) + skin
tunic = dup(tun_src, "tunic"); apply_xf(tunic)
sk = dup(skirt_src, "_skirt"); apply_xf(sk)
# b11: the MH skirt runs to below the knee as a wide A-line. Compress it toward the belt so the hem sits just above
# the knee, taper it, and add a few soft vertical folds (target: belted tunic ending above the knee).
SK_TOP = max(v.co.z for v in sk.data.vertices); SK_BOT = min(v.co.z for v in sk.data.vertices)
HEM_NEW = B["calf_l"][0].z + 0.115
rnd_f = random.Random(11); fph = [rnd_f.uniform(0, 6.28) for _ in range(3)]
for v in sk.data.vertices:
    t = (SK_TOP - v.co.z) / max(1e-4, SK_TOP - SK_BOT)            # 0 at the waist .. 1 at the old hem
    v.co.z = SK_TOP - t * (SK_TOP - HEM_NEW)
    cy = 0.0
    th = math.atan2(v.co.x, v.co.y - cy)
    f = 1.0 - 0.06 * t ** 1.2
    fold = 0.010 * t ** 1.3 * (0.6 * math.sin(9 * th + fph[0]) + 0.4 * math.sin(5 * th + fph[1]))
    rxy = Vector((v.co.x, v.co.y - cy, 0)); L = rxy.length or 1.0
    v.co.x = v.co.x * f + v.co.x / L * fold
    v.co.y = cy + (v.co.y - cy) * (1.0 - 0.05 * t) + (v.co.y - cy) / L * fold
mg.activate(tunic); sk.select_set(True); bpy.ops.object.join()
tunic = bpy.context.active_object; tunic.name = "tunic"
clear_uv_mat(tunic)
HEM_Z = min(v.co.z for v in tunic.data.vertices)
SLEEVE_T = {}
for side, sg in (("l", 1), ("r", -1)):
    ts = [ctx.arm_t(v.co) for v in tunic.data.vertices if v.co.x * sg > 0 and ctx.is_arm(v.co)]
    SLEEVE_T[side] = max(ts) if ts else 1.5
print("TUNIC verts", len(tunic.data.vertices), "hem", round(HEM_Z, 3), "sleeve_t", {k: round(v, 2) for k, v in SLEEVE_T.items()})
skin = dup(src_body, "skin"); apply_xf(skin)
mg.keep_verts(skin, lambda p, v: ctx.is_arm(p) and ctx.arm_t(p) > SLEEVE_T["l" if p.x > 0 else "r"] - 0.08)
# sleeve cuffs: rolled brown band at each sleeve end
def sleeve_loop(side):
    bm = bmesh.new(); bm.from_mesh(tunic.data)
    loops = mg.boundary_loops(bm)
    best = None
    for L in loops:
        c = sum((v.co for v in L), Vector()) / len(L)
        if (c.x > 0) == (side == "l") and abs(c.x) > 0.25:
            best = [v.co.copy() for v in L]
    bm.free()
    return best
skin_bvh = mg.body_bvh([skin])
CUFF_T = 0.52                                   # fraction along the forearm (target: sleeve ends mid-forearm)
def arm_frame(side):
    a0, a1 = B["lowerarm_" + side]
    ax = (a1 - a0).normalized()
    ref = ax.cross(Vector((0, 1, 0))).normalized(); ref2 = ax.cross(ref)
    return a0, a1, ax, ref, ref2
def ring_around(side, t, clear, n=16):
    a0, a1, ax, ref, ref2 = arm_frame(side)
    c = a0.lerp(a1, t)
    ring, ups = [], []
    for k in range(n):
        th = 2 * math.pi * k / n
        d = ref * math.cos(th) + ref2 * math.sin(th)
        hit = skin_bvh.ray_cast(c + d * 0.2, -d, 0.2)
        r = (0.2 - hit[3]) if hit[0] is not None else 0.045
        ring.append(c + d * (r + clear)); ups.append(d)
    return ring, ups
sleeve_ext, cuffs, bracers = [], [], []
for side in "lr":
    t0 = max(0.0, SLEEVE_T[side] - 1.0 - 0.06)
    rings = [ring_around(side, t0 + (CUFF_T - t0) * i / 5, 0.012 + 0.006 * (1 - i / 5))[0] for i in range(6)]
    bm = bmesh.new()
    vv = [[bm.verts.new(q) for q in r] for r in rings]
    n = len(rings[0])
    for i in range(5):
        for k in range(n):
            bm.faces.new((vv[i][k], vv[i][(k + 1) % n], vv[i + 1][(k + 1) % n], vv[i + 1][k]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new("sleeve_" + side); bm.to_mesh(me); bm.free()
    sleeve_ext.append(mg.link(bpy.data.objects.new("sleeve_" + side, me)))
    ring, ups = ring_around(side, CUFF_T, 0.016, n=20)
    cuffs.append(mg.sweep_band(ring, ups, 0.055, 0.012, "cuff_" + side, closed=True))
ring, ups = ring_around("l", 0.80, 0.007, n=20)
bracers.append(mg.sweep_band(ring, ups, 0.06, 0.007, "bracer_l", closed=True))
# ------------------------------------------------------------------ hose (reuse fitted legs) + boots
# b14: the MH hose is sparse below the knee (holes showed the black ink hull), so the visible leg between hem and
# boot is a clean procedural tube along thigh + calf (elliptical, slim knee), weights transferred like the rest.
def leg_center(side, z):
    t0, t1 = B["thigh_" + side]; c0, c1 = B["calf_" + side]
    if z >= t1.z:
        return t0.lerp(t1, (t0.z - z) / (t0.z - t1.z)), (t0 - t1).normalized()
    return c0.lerp(c1, (c0.z - z) / (c0.z - c1.z)), (c0 - c1).normalized()
def hose_r(z):
    kz = B["calf_l"][0].z
    if z >= kz:
        return 0.056 + (0.080 - 0.056) * min(1.0, (z - kz) / 0.22)
    return 0.056 - 0.004 * min(1.0, (kz - z) / 0.12)
def make_hose(z0, z1, nr=10, n=16):
    bm = bmesh.new(); rows = []
    for side in "lr":
        rr = []
        for i in range(nr):
            z = z0 + (z1 - z0) * i / (nr - 1)
            c, ax = leg_center(side, z)
            ref = ax.cross(Vector((0, 1, 0))).normalized(); ref2 = ax.cross(ref)
            r = hose_r(z)
            rr.append([bm.verts.new(c + (ref * math.cos(2 * math.pi * k / n) + ref2 * 1.06 * math.sin(2 * math.pi * k / n)) * r)
                       for k in range(n)])
        for i in range(nr - 1):
            for k in range(n):
                bm.faces.new((rr[i][k], rr[i][(k + 1) % n], rr[i + 1][(k + 1) % n], rr[i + 1][k]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new("hose"); bm.to_mesh(me); bm.free()
    return mg.link(bpy.data.objects.new("hose", me))
BOOT_TOP = B["calf_l"][0].z - 0.055                 # b11: knee-high (target), just under the knee
shoe = dup(shoes_src, "shoe"); apply_xf(shoe); clear_uv_mat(shoe)
for v in shoe.data.vertices:                         # slimmer, shorter soft-leather foot (no clown toes)
    side = "l" if v.co.x > 0 else "r"
    a = B["foot_" + side][0]
    v.co.x = a.x + (v.co.x - a.x) * 0.80
    v.co.y = a.y + (v.co.y - a.y) * 0.90
mg.offset_along_normals(shoe, lambda co: 0.003)
leg_src_bvh = mg.body_bvh([hose_src, src_body])
def leg_ring(side, z, clear, n=16):
    c0, c1 = B["calf_" + side]
    t = (c0.z - z) / (c0.z - c1.z)
    c = c0.lerp(c1, t)
    ax = (c0 - c1).normalized()
    ref = ax.cross(Vector((0, 1, 0))).normalized(); ref2 = ax.cross(ref)
    ring, ups = [], []
    for k in range(n):
        th = 2 * math.pi * k / n
        d = ref * math.cos(th) + ref2 * math.sin(th)
        hit = leg_src_bvh.ray_cast(c + d * 0.15, -d, 0.15)
        r = (0.15 - hit[3]) if hit[0] is not None else 0.045
        zr = (z - ctx.ankle_z) / (BOOT_TOP - ctx.ankle_z)
        r = min(max(r, 0.036 + 0.012 * min(1.0, zr * 1.6)), 0.060)   # slim ankle, calf, no flare
        ring.append(c + d * (r + clear)); ups.append(d)
    return ring, ups
boots, bootcuffs = [], []
for side in "lr":
    zs = [ctx.ankle_z + 0.035 + (BOOT_TOP - ctx.ankle_z - 0.035) * i / 7 for i in range(8)]
    rings = [leg_ring(side, z, 0.006)[0] for z in zs]
    bm = bmesh.new()
    vv = [[bm.verts.new(q) for q in r] for r in rings]
    n = len(rings[0])
    for i in range(len(rings) - 1):
        for k in range(n):
            bm.faces.new((vv[i][k], vv[i][(k + 1) % n], vv[i + 1][(k + 1) % n], vv[i + 1][k]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new("boot_" + side); bm.to_mesh(me); bm.free()
    boots.append(mg.link(bpy.data.objects.new("boot_" + side, me)))
    ring, ups = leg_ring(side, BOOT_TOP - 0.016, 0.011, n=18)          # small soft fold-over at the top
    bootcuffs.append(mg.sweep_band(ring, ups, 0.036, 0.005, "bootcuff_" + side, closed=True))
mg.activate(boots[0]); boots[1].select_set(True); bpy.ops.object.join()
boot = bpy.context.active_object; boot.name = "boot"
hose = make_hose(BOOT_TOP - 0.05, HEM_Z + 0.14)
# ------------------------------------------------------------------ belt + buckle + pouch + trowel
BELT_Z = 1.075
tb = mg.body_bvh([tunic])
bpts, bups = mg.ring_at_height(tb, BELT_Z, 0.0, B["spine_01"][0].y, n=40, clearance=0.003, rmax=0.5, rlimit=0.24)
belt = mg.sweep_band(bpts, bups, 0.042, 0.008, "belt", closed=True)
front = min(bpts, key=lambda q: q.y)
buckle = mb.rounded_box("buckle", (0.05, 0.012, 0.045), front + Vector((-0.02, -0.010, 0)), bevel=0.004)
def on_belt(x):
    q = min(bpts, key=lambda p: abs(p.x - x) + (0 if p.y < B["spine_01"][0].y else 1))
    return q
pq = on_belt(-0.125)
pouch = mb.rounded_box("pouch", (0.10, 0.045, 0.115), pq + Vector((0.0, -0.028, -0.075)), bevel=0.012,
                       rot=(0, 0, math.radians(-25)))
tq = on_belt(-0.075)
bm = bmesh.new()
blade = [Vector((-0.030, 0, 0)), Vector((0.030, 0, 0)), Vector((0.0, 0, -0.115))]
vs = [bm.verts.new(tq + Vector((0, -0.045, -0.13)) + q) for q in blade]
bm.faces.new(vs)
me = bpy.data.meshes.new("trowel_blade"); bm.to_mesh(me); bm.free()
trowel = mg.link(bpy.data.objects.new("trowel", me))
md = trowel.modifiers.new("S", 'SOLIDIFY'); md.thickness = 0.004; mg.apply_modifiers(trowel)
handle = mg.tube_along([tq + Vector((0, -0.045, -0.13)), tq + Vector((0, -0.045, -0.03))], 0.010, "trowel_handle", segs=6)
mg.activate(trowel); handle.select_set(True); bpy.ops.object.join()
# ------------------------------------------------------------------ buckler on the left forearm
la0, la1 = B["lowerarm_l"]
mid = la0.lerp(la1, 0.62)
# c1: the buckler must face OUT (his left, a little forward) once the arm hangs at his side (target). The capture
# stand aims the forearm straight down by the shortest arc from its rest direction, so pick the rest-space normal
# that that arc carries onto the wanted final facing (and that is exactly perpendicular to the forearm).
_d = (la1 - la0).normalized()
_R = _d.rotation_difference(Vector((0.06, -0.10, -0.99)).normalized())
out = (_R.inverted() @ Vector((0.36, -0.93, 0.0)).normalized())   # c2/c4: face out + forward (target shows the disc)
out = (out - _d * out.dot(_d)).normalized()
bm = bmesh.new()
bmesh.ops.create_circle(bm, cap_ends=True, segments=28, radius=0.15)
me = bpy.data.meshes.new("buckler"); bm.to_mesh(me); bm.free()
buckler = mg.link(bpy.data.objects.new("buckler", me))
md = buckler.modifiers.new("S", 'SOLIDIFY'); md.thickness = 0.014; mg.apply_modifiers(buckler)
bm = bmesh.new(); bm.from_mesh(buckler.data)
for v in bm.verts:      # dish it
    r = math.hypot(v.co.x, v.co.y)
    v.co.z += 0.03 * (1 - (r / 0.15) ** 2)
bm.to_mesh(buckler.data); bm.free()
bpy.ops.mesh.primitive_uv_sphere_add(segments=12, ring_count=6, radius=0.04, location=(0, 0, 0.035))
boss = bpy.context.active_object; boss.name = "boss"; boss.scale = (1, 1, 0.55); apply_xf(boss)
mg.activate(buckler); boss.select_set(True); bpy.ops.object.join()
rot = Vector((0, 0, 1)).rotation_difference(out)
buckler.matrix_world = Matrix.Translation(mid + out * 0.05) @ rot.to_matrix().to_4x4()
apply_xf(buckler)
# ------------------------------------------------------------------ cape + lowered hood (Cape material)
SHOULDER_Z = B["upperarm_l"][0].z + 0.035
noarm = dup(src_body, "_noarm"); apply_xf(noarm)
mg.keep_verts(noarm, lambda p, v: not ctx.is_arm(p) or abs(p.x) < B["upperarm_l"][0].x + 0.05)
torso_noarm_bvh = mg.body_bvh([noarm, tunic])
cape = mg.make_cape("cape", torso_noarm_bvh, NECK_Z + 0.005, SHOULDER_Z, abs(B["upperarm_l"][0].x) + 0.085, 0.30,
                    open_front_deg=40, lower_phi=142, hem_rx=0.31, hem_ry=0.27, folds=9, fold_amp=0.022,
                    nu=44, nv=20, clearance=0.03, seed=7, yc_low=0.13, flare_pow=2.0, ry_pow=1.15)   # d1/d3: narrow from the front (drape, not a cone), room behind for the stride
# the hem is uneven and dips at the back (target): lower the back, lift the front edges a little
for v in cape.data.vertices:
    t = max(0.0, (SHOULDER_Z - v.co.z) / (SHOULDER_Z - 0.34))
    back = max(0.0, v.co.y) / 0.3
    v.co.z -= 0.05 * t * back - 0.04 * t * max(0.0, -v.co.y) / 0.3
hood = mg.make_hood_down("hood", torso_noarm_bvh, NECK_Z + 0.01, width=0.19, depth=0.12, clearance=0.03)
for v in hood.data.vertices:                         # bunched at the neck: a fuller roll, not a bag down the back
    v.co.x *= 1.22; v.co.y = v.co.y * 1.10 + 0.005; v.co.z += 0.025
for o in (cape, hood):
    md = o.modifiers.new("S", 'SOLIDIFY'); md.thickness = 0.006; md.offset = 1.0; md.use_rim = True
    mg.apply_modifiers(o)
# clasp ring + scallop badge sit on the cloak front (Body material, rigid to spine_03)
cb = mg.body_bvh([cape, hood])
def cape_front(x, z):
    hit = cb.ray_cast(Vector((x, -0.6, z)), Vector((0, 1, 0)), 1.0)
    return hit[0] if hit[0] is not None else Vector((x, -0.15, z)), hit[1] if hit[1] is not None else Vector((0, -1, 0))
cp, cn = cape_front(0.0, NECK_Z - 0.06)
bpy.ops.mesh.primitive_torus_add(major_radius=0.016, minor_radius=0.004, major_segments=14, minor_segments=5,
                                 location=cp - Vector((0, 0.008, 0)), rotation=(math.pi / 2, 0, 0))
clasp = bpy.context.active_object; clasp.name = "clasp"; apply_xf(clasp)
sp, sn = cape_front(0.10, NECK_Z - 0.09)
shell = mb.scallop("shell", sp - Vector((0, 0.006, 0)), Vector((0.25, -1, 0.15)).normalized(), size=0.034)

# ------------------------------------------------------------------ head (hybrid pipeline)
with bpy.data.libraries.load(HEAD_BLEND, link=False) as (src, dst):
    dst.objects = [n for n in src.objects]
head_objs = [o for o in dst.objects if o is not None and o.type == 'MESH' and "guide" not in o.name]
for o in head_objs:
    bpy.context.scene.collection.objects.link(o)
    o.data.materials.clear()
face_objs = [o for o in head_objs if o.name.startswith(("face", "neck"))]
hair_objs = [o for o in head_objs if o not in face_objs]
print("HEAD parts face", [o.name for o in face_objs], "hair", [o.name for o in hair_objs])
def zr(objs, axis, fn):
    return fn((o.matrix_world @ v.co)[axis] for o in objs for v in o.data.vertices)
h_top = zr(hair_objs, 2, max); h_chin = zr([o for o in face_objs if o.name.startswith("face")], 2, min)
h_front = zr([o for o in face_objs if o.name.startswith("face")], 1, min)
s = 1.14 * 0.0800 / max(1e-4, -h_chin)   # b13: target head ~8 % larger (match sheet)          # h28 calibration: chin at -0.080 -> scale 1.06 (head 0.131 of figure)
mh_front = min((src_body.matrix_world @ v.co).y for v in src_body.data.vertices
               if abs((src_body.matrix_world @ v.co).x) < 0.015 and 1.54 < (src_body.matrix_world @ v.co).z < 1.62)
tz = EYE.z
ty = mh_front - h_front * s + 0.004
print("HEAD scale", round(s, 3), "top", round(h_top, 3), "chin", round(h_chin, 3), "ty", round(ty, 3))
for o in head_objs:
    o.matrix_world = Matrix.Translation((0, ty, tz)) @ Matrix.Scale(s, 4) @ o.matrix_world
    apply_xf(o)
# MakeHuman neck below the chin (the hybrid neck cone is short)
neck = dup(src_body, "mh_neck"); apply_xf(neck)
chin_z = tz + h_chin * s
mg.keep_verts(neck, lambda p, v: NECK_Z - 0.05 < p.z < chin_z + 0.035 and abs(p.x) < 0.075 and p.y > ty - 0.08 * s - 0.2
              and not ctx.is_arm(p))
mg.offset_along_normals(neck, lambda co: -0.004)

# ------------------------------------------------------------------ weights
def transfer(o, allowed=None):
    mg.transfer_weights(o, wsrc, allowed=allowed)
NOARMS = None
for o in [skin, hose, boot, shoe] + sleeve_ext + cuffs + bracers + bootcuffs:
    clear_uv_mat(o) if o in (skin, neck) else None
    transfer(o)
for o, bone in [(belt, None), (buckle, "pelvis"), (pouch, "pelvis"), (trowel, "pelvis"), (buckler, "lowerarm_l"),
                (clasp, "spine_03"), (shell, "spine_03")]:
    if bone is None:
        transfer(o, allowed={"pelvis", "spine_01", "spine_02"})
    else:
        for g in list(o.vertex_groups):
            o.vertex_groups.remove(g)
        o.vertex_groups.new(name=bone).add([v.index for v in o.data.vertices], 1.0, 'REPLACE')
for o in head_objs:
    for g in list(o.vertex_groups):
        o.vertex_groups.remove(g)
    g = o.vertex_groups.new(name="head")
    gn = o.vertex_groups.new(name="neck_01")
    for v in o.data.vertices:
        z = (o.matrix_world @ v.co).z
        w = max(0.0, min(1.0, (z - (chin_z - 0.04)) / 0.05))
        g.add([v.index], w, 'REPLACE')
        if w < 1:
            gn.add([v.index], 1 - w, 'REPLACE')
CAPE_BONES = {"spine_02", "spine_03", "clavicle_l", "clavicle_r", "neck_01", "upperarm_l", "upperarm_r"}
for o in (cape, hood):
    transfer(o, allowed=CAPE_BONES)
    # upper arm influence only near the shoulder top: the cloak must not ride along with the arm
    for side in "lr":
        ga = o.vertex_groups.get("upperarm_" + side)
        if ga:
            for v in o.data.vertices:
                try:
                    w = ga.weight(v.index)
                except RuntimeError:
                    continue
                ga.add([v.index], w * 0.12, 'REPLACE')   # d2: 0.35 dragged the cloak edge out with the staff arm
    mg.finalize_weights(o)

# ------------------------------------------------------------------ spring-bone chains (cape, hood, hair)
mg.activate(arm)
rig = {"chains": [], "capsules": []}
yc = B["spine_03"][0].y
z_top = SHOULDER_Z - 0.10
chains, names = mb.add_chains(arm, "cloak", mb.CLOAK_COLS, "spine_03", cape, z_top, 4, yc)
weight_cape = mb.weight_to_chains
weight_cape(cape, chains, names, mb.CLOAK_COLS, z_top + 0.04, yc)
for c, ns in names.items():
    rig["chains"].append({"root": ns[0], "end": ns[-1], "kind": "cape", "radius": 0.03})

def add_chain(name, parent, pts):
    mg.activate(arm)
    bpy.ops.object.mode_set(mode='EDIT')
    eb = arm.data.edit_bones; par = eb[parent]; out = []
    for k in range(len(pts) - 1):
        n = f"{name}_{k + 1:02d}"
        b = eb.new(n); b.head = pts[k]; b.tail = pts[k + 1]; b.parent = par
        b.use_connect = k > 0; b.use_deform = True; par = b; out.append(n)
    bpy.ops.object.mode_set(mode='OBJECT')
    return out

def weight_along(o, bones, pts, radius, base_bone, share=1.0):
    """Verts within `radius` of the chain segment get chain weights by projection (rest of weight stays)."""
    for n in bones:
        if n not in o.vertex_groups:
            o.vertex_groups.new(name=n)
    G = {g.index: g.name for g in o.vertex_groups}
    a, b = pts[0], pts[-1]
    d = b - a; L2 = d.length_squared
    for v in o.data.vertices:
        p = o.matrix_world @ v.co
        t = (p - a).dot(d) / L2
        if t < -0.15:
            continue
        q = a + d * max(0.0, min(1.0, t))
        dist = (p - q).length
        if dist > radius:
            continue
        f = (1 - dist / radius) * min(1.0, max(0.0, t + 0.15) / 0.4) * share
        seg = max(0.0, min(len(bones) - 1e-3, t * len(bones)))
        k = int(seg)
        old = {G[g.group]: g.weight for g in v.groups}
        tot = sum(old.values()) or 1.0
        for nm, w in old.items():
            o.vertex_groups[nm].add([v.index], w / tot * (1 - f), 'REPLACE')
        o.vertex_groups[bones[k]].add([v.index], f, 'REPLACE')
    mg.finalize_weights(o)

# hood: one 2-bone chain down the hood bag on the back
hz = NECK_Z - 0.02
hp = [Vector((0, 0.09, hz)), Vector((0, 0.13, hz - 0.09)), Vector((0, 0.15, hz - 0.18))]
hb = add_chain("hood_c", "neck_01", hp)
weight_along(hood, hb, hp, 0.14, "neck_01", share=0.8)
rig["chains"].append({"root": hb[0], "end": hb[-1], "kind": "hood", "radius": 0.04})
# hair: three short 2-bone chains (fringe / crown sweep / back) from the head bone
H0 = Vector((0, ty + 0.02, tz + 0.02))
hair_ch = {"fringe": [H0 + Vector((0.0, -0.07, 0.07)), H0 + Vector((0.01, -0.11, 0.06)), H0 + Vector((0.02, -0.13, 0.03))],
           "crown": [H0 + Vector((0.0, -0.01, 0.10)), H0 + Vector((0.04, -0.02, 0.135)), H0 + Vector((0.08, -0.02, 0.15))],
           "back": [H0 + Vector((0.0, 0.07, 0.06)), H0 + Vector((0.0, 0.11, 0.01)), H0 + Vector((0.0, 0.12, -0.04))]}
for k, pts_ in hair_ch.items():
    bn = add_chain("hair_" + k, "head", pts_)
    for o in hair_objs:
        weight_along(o, bn, pts_, 0.06, "head", share=0.45)
    rig["chains"].append({"root": bn[0], "end": bn[-1], "kind": "hair", "radius": 0.015})
rig["capsules"] = [
    {"bone": "Hips", "radius": 0.15, "height": 0.40, "offset": [0, 0.02, 0], "rot": [0, 0, 90]},
    {"bone": "Chest", "radius": 0.16, "height": 0.42, "offset": [0, 0.08, 0], "rot": [0, 0, 90]},
    {"bone": "UpperChest", "radius": 0.15, "height": 0.40, "offset": [0, 0.06, 0], "rot": [0, 0, 90]},
    {"bone": "LeftUpperLeg", "radius": 0.085, "height": 0.52, "offset": [0, 0.21, 0], "rot": [0, 0, 0]},
    {"bone": "RightUpperLeg", "radius": 0.085, "height": 0.52, "offset": [0, 0.21, 0], "rot": [0, 0, 0]},
    {"bone": "LeftLowerLeg", "radius": 0.06, "height": 0.42, "offset": [0, 0.21, 0], "rot": [0, 0, 0]},
    {"bone": "RightLowerLeg", "radius": 0.06, "height": 0.42, "offset": [0, 0.21, 0], "rot": [0, 0, 0]},
    {"bone": "Head", "radius": 0.10, "height": 0.22, "offset": [0, 0.08, 0.0], "rot": [0, 0, 0]}]

# ------------------------------------------------------------------ budget (BC spec: ~8-10k verts total)
def nverts(o):
    return len(o.data.vertices)
for o, cap_ in ((tunic, 1300), (hose, 700), (boot, 500), (shoe, 400), (skin, 700)):
    if nverts(o) > cap_:
        mg.decimate(o, cap_ / nverts(o)); mg.apply_modifiers(o)
for o in hair_objs:
    if nverts(o) > 1500:
        mg.decimate(o, 1500 / nverts(o)); mg.apply_modifiers(o)
bpy.data.objects.remove(neck, do_unlink=True)
print("PARTS", {o.name: nverts(o) for o in sleeve_ext + bracers + [skin, tunic, hose, boot, shoe, belt, buckle, pouch, trowel, buckler,
                                             clasp, shell, cape, hood] + cuffs + bootcuffs + head_objs})

# ------------------------------------------------------------------ UV atlas
RECT = {"face": (0, 0, 1024, 706), "skin": (1024, 0, 512, 512), "tunic": (0, 768, 1024, 1024),
        "hose": (1024, 512, 512, 512), "boot": (1536, 0, 512, 512), "cuff": (1536, 512, 256, 256),
        "belt": (1792, 512, 256, 256), "pouch": (1536, 768, 256, 256), "trowel": (1792, 768, 256, 256),
        "buckler": (1024, 1024, 512, 512), "clasp": (1536, 1024, 256, 256), "bootcuff": (1792, 1024, 256, 256)}
def smart_uv(o):
    if not o.data.uv_layers:
        o.data.uv_layers.new(name="UVMap")
    mg.activate(o)
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.smart_project(angle_limit=math.radians(60), island_margin=0.02)
    bpy.ops.object.mode_set(mode='OBJECT')
def into_rect(o, rect, size=ATLAS, pad=4):
    x0, y0, w, h = rect
    uv = o.data.uv_layers.active.data
    for l in uv:
        u, v = l.uv
        px = x0 + pad + u * (w - 2 * pad); py = y0 + pad + (1 - v) * (h - 2 * pad)
        l.uv = (px / size, 1 - py / size)
groups = {"skin": [skin], "tunic": [tunic] + sleeve_ext, "hose": [hose], "boot": [boot, shoe], "cuff": cuffs + bracers,
          "belt": [belt, buckle], "pouch": [pouch], "trowel": [trowel], "buckler": [buckler],
          "clasp": [clasp, shell], "bootcuff": bootcuffs}
for key, obs in groups.items():
    if not obs:
        continue
    for o in obs:
        if not o.data.uv_layers:
            o.data.uv_layers.new(name="UVMap")
    # one smart-project per group (joined temporarily via a shared pass)
    for o in obs:
        smart_uv(o)
    n = len(obs)
    for i, o in enumerate(obs):     # stack group members side by side inside the rect
        x0, y0, w, h = RECT[key]
        into_rect(o, (x0 + w * i // n, y0, w // n, h))
for o in face_objs:
    if not o.data.uv_layers:
        smart_uv(o)
    o.data.uv_layers.active = o.data.uv_layers[0]
    into_rect(o, RECT["face"], pad=0)
# cape + hood share the Cape texture: cape in the top 3/4, hood below
CAPE_TEX = 1024
for o, (vy0, vy1) in ((cape, (0.0, 0.74)), (hood, (0.76, 1.0))):
    if not o.data.uv_layers:
        smart_uv(o)
    for l in o.data.uv_layers.active.data:
        u, v = l.uv
        l.uv = (0.01 + u * 0.98, 1 - (vy0 + (1 - v) * (vy1 - vy0)))
for o in hair_objs:
    if not o.data.uv_layers:
        smart_uv(o)

# ------------------------------------------------------------------ painting (albedo only)
def raster(objs, size):
    """World position + normal per texel for the given objects' UVs (rest pose). Returns P, N, M."""
    P = np.zeros((size, size, 3), np.float32); N = np.zeros((size, size, 3), np.float32)
    M = np.zeros((size, size), bool); TAG = np.full((size, size), -1, np.int16)
    for oi, o in enumerate(objs):
        me = o.data; me.calc_loop_triangles()
        uvd = me.uv_layers.active.data; mw = o.matrix_world; nm = mw.to_3x3().inverted().transposed()
        co = np.array([mw @ v.co for v in me.vertices], np.float32)
        vn = np.array([(nm @ v.normal).normalized() for v in me.vertices], np.float32)
        for t in me.loop_triangles:
            uv = np.array([uvd[l].uv[:] for l in t.loops], np.float32)
            px = uv[:, 0] * size - 0.5; py = (1 - uv[:, 1]) * size - 0.5
            x0, x1 = int(max(0, np.floor(px.min()))), int(min(size - 1, np.ceil(px.max())))
            y0, y1 = int(max(0, np.floor(py.min()))), int(min(size - 1, np.ceil(py.max())))
            if x1 < x0 or y1 < y0:
                continue
            X, Y = np.meshgrid(np.arange(x0, x1 + 1), np.arange(y0, y1 + 1))
            d = (py[1] - py[2]) * (px[0] - px[2]) + (px[2] - px[1]) * (py[0] - py[2])
            if abs(d) < 1e-9:
                continue
            l0 = ((py[1] - py[2]) * (X - px[2]) + (px[2] - px[1]) * (Y - py[2])) / d
            l1 = ((py[2] - py[0]) * (X - px[2]) + (px[0] - px[2]) * (Y - py[2])) / d
            l2 = 1 - l0 - l1
            ins = (l0 >= -0.02) & (l1 >= -0.02) & (l2 >= -0.02)
            if not ins.any():
                continue
            vi = list(t.vertices)
            L = np.stack([l0, l1, l2], -1)[ins]
            ys, xs = Y[ins], X[ins]
            P[ys, xs] = L @ co[vi]; N[ys, xs] = L @ vn[vi]; M[ys, xs] = True; TAG[ys, xs] = oi
    return P, N, M, TAG

rng = np.random.default_rng(7)
def blur(a, r):
    if r < 1:
        return a
    k = np.exp(-0.5 * (np.arange(-3 * r, 3 * r + 1) / r) ** 2); k /= k.sum()
    a = np.apply_along_axis(lambda m: np.convolve(m, k, mode="same"), 0, a)
    return np.apply_along_axis(lambda m: np.convolve(m, k, mode="same"), 1, a)
def noise(shape, r, amp):
    n = blur(rng.standard_normal(shape).astype(np.float32), r)
    return n / (np.abs(n).max() + 1e-6) * amp
def dilate(img, M, it=6):
    img = img.copy(); M = M.copy()
    for _ in range(it):
        acc = np.zeros_like(img); cnt = np.zeros(M.shape, np.float32)
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            sm = np.roll(M, (dy, dx), (0, 1)); si = np.roll(img, (dy, dx), (0, 1))
            add = sm & ~M
            acc[add] += si[add]; cnt[add] += 1
        new = cnt > 0
        img[new] = acc[new] / cnt[new][:, None]; M = M | new
    return img
def smooth01(x):
    x = np.clip(x, 0, 1); return x * x * (3 - 2 * x)

def _face_lift(a):
    """Lift the painted skin shadows toward the target's shallow skin shadow, but keep the dark face marks
    (brows, eyes, lash line) at full strength so they still read at 30 px."""
    lum = a.mean(-1, keepdims=True)
    w = np.clip((lum - 0.22) / 0.15, 0.0, 1.0)
    return a * (1 - w) + (a ** 0.80) * w

def _segd(P, a, b):
    a = np.array(a, np.float32); b = np.array(b, np.float32); d = b - a
    t = np.clip(((P - a) @ d) / max(1e-9, d @ d), 0, 1)
    return np.linalg.norm(P - (a + t[..., None] * d), axis=-1), t

def _paint_hands(col, P):
    """d1 (lead c4 #3): fists read as mitten blobs. Paint the hand so it reads at 3x: dark gaps between the
    fingers, a dark knuckle crease with a lit ridge before it, a dark outline round the thumb, and slightly
    darker finger undersides. Distances to the rest-pose finger bones decide what is what."""
    for s in ("l", "r"):
        fings = []
        for f in ("index", "middle", "ring", "pinky"):
            segs = [B.get(f + "_0%d_" % k + s) for k in (1, 2, 3)]
            if None in segs:
                continue
            ds = [_segd(P, h, t)[0] for h, t in segs]
            fings.append(np.minimum(np.minimum(ds[0], ds[1]), ds[2]))
        if len(fings) < 2 or B.get("hand_" + s) is None:
            continue
        hd, _ = _segd(P, *B["hand_" + s])
        F = np.stack(fings); Fs = np.sort(F, 0)
        near = Fs[0] < 0.016                                   # on a finger
        gap = near & ((Fs[1] - Fs[0]) < 0.0026)
        col = np.where(gap[..., None], col * 0.58, col)
        kd = np.min(np.stack([_segd(P, B[f + "_01_" + s][0], B[f + "_01_" + s][0] + (B[f + "_01_" + s][1] - B[f + "_01_" + s][0]) * 0.001)[0]
                              for f in ("index", "middle", "ring", "pinky") if B.get(f + "_01_" + s)]), 0)
        col = np.where(((kd > 0.004) & (kd < 0.010) & (Fs[0] < 0.018))[..., None], col * 1.10, col)   # knuckle ridge
        col = np.where(((kd >= 0.010) & (kd < 0.014) & near)[..., None], col * 0.70, col)             # crease
        th = [B.get("thumb_0%d_" % k + s) for k in (1, 2, 3)]
        if None not in th:
            tdist = np.minimum(np.minimum(_segd(P, *th[0])[0], _segd(P, *th[1])[0]), _segd(P, *th[2])[0])
            edge = (np.abs(tdist - np.minimum(Fs[0], hd)) < 0.003) & (tdist < 0.02)
            col = np.where(edge[..., None], col * 0.55, col)                                          # thumb outline
        col = np.where((near & (hd > 0.02))[..., None], col * 0.92, col)
    return col

def paint_body():
    S = ATLAS
    img = np.zeros((S, S, 3), np.float32); allm = np.zeros((S, S), bool)
    # face from the head pipeline
    face_png = os.path.join(os.path.dirname(HEAD_BLEND), "skin_albedo.png")
    if os.path.exists(face_png):
        fi = bpy.data.images.load(face_png)
        w, h = fi.size
        a = np.array(fi.pixels[:], np.float32).reshape(h, w, 4)[::-1, :, :3]
        x0, y0, rw, rh = RECT["face"]
        yy = (np.arange(rh) * h / rh).astype(int); xx = (np.arange(rw) * w / rw).astype(int)
        img[y0:y0 + rh, x0:x0 + rw] = _face_lift(a[yy][:, xx]) * np.array([0.80, 0.84, 0.84], np.float32); allm[y0:y0 + rh, x0:x0 + rw] = True
    for key, obs in groups.items():
        if not obs:
            continue
        P, N, M, TAG = raster(obs, S)
        if not M.any():
            continue
        base = {"skin": PAL["skin"], "tunic": PAL["tunic"], "hose": PAL["hose"], "boot": PAL["boot"],
                "cuff": PAL["cuff"], "belt": PAL["belt"], "pouch": PAL["pouch"], "trowel": PAL["blade"],
                "buckler": PAL["buck_face"], "clasp": PAL["iron"], "bootcuff": PAL["bootcuff"]}[key]
        col = np.broadcast_to(base, (S, S, 3)).copy()
        mott = noise((S, S), 18, 0.07 if key != "skin" else 0.03)[..., None]
        strk = noise((S, S), 3, 0.035 if key != "skin" else 0.0)[..., None]
        col = col * (1 + mott + strk)
        z = P[..., 2]
        if key == "tunic":
            col *= (1 - 0.22 * smooth01((BELT_Z - 0.005 - z) / 0.05) * smooth01((z - (BELT_Z - 0.10)) / 0.04))[..., None]
            col *= (1 - 0.18 * smooth01((HEM_Z + 0.03 - z) / 0.03))[..., None]                         # hem edge
            nxy = N[..., :2]; under = smooth01(-N[..., 2] * 2.0)                                       # undersides
            col *= (1 - 0.10 * under)[..., None]
            nz = NECK_Z - 0.03; vx = np.abs(P[..., 0]); front = (N[..., 1] < -0.4) & (P[..., 1] < 0)
            slit = front & (z < nz) & (z > nz - 0.13) & (vx < 0.004 + 0.10 * np.clip(z - (nz - 0.13), 0, 1) * 0.25)
            col = np.where(slit[..., None], PAL["lace"] * 0.8, col)
            lace = front & (z < nz) & (z > nz - 0.12) & (np.abs(vx - np.abs(((z - nz) * 4000) % 70 - 35) / 35 * 0.012) < 0.0025)
            col = np.where(lace[..., None], PAL["cuff"] * 1.1, col)
        if key == "skin":
            col = _paint_hands(col, P)
        if key == "boot":
            col *= (1 - 0.35 * smooth01((0.022 - z) / 0.01))[..., None]                                # sole
            col = np.where(TAG[..., None] == 1, col * 1.0, col)
        if key == "buckler":
            # boss + rim lighter iron, planks + rivets on the face
            loc = P - (mid + out * 0.05)
            r = np.linalg.norm(loc - out * loc.dot(out)[..., None] if False else loc, axis=-1)
            rr = np.linalg.norm(loc - np.einsum("...i,i->...", loc, np.array(out))[..., None] * np.array(out), axis=-1)
            col = np.where((rr > 0.132)[..., None], PAL["buck_rim"] * (1 + mott), col)
            col = np.where((rr < 0.045)[..., None], PAL["buck_boss"] * (1 + mott), col)
            ang = np.arctan2(loc[..., 2], loc[..., 0] * out[1] - loc[..., 1] * out[0])
            seam = np.abs(np.sin(ang * 4)) < 0.05
            col = np.where((seam & (rr > 0.05) & (rr < 0.13))[..., None], col * 0.6, col)
            riv = (np.abs(rr - 0.14) < 0.006) & (np.abs(np.sin(ang * 6)) < 0.12)
            col = np.where(riv[..., None], PAL["buck_boss"] * 1.2, col)
        if key == "trowel":
            col = np.where((P[..., 2] > (tq.z - 0.132))[..., None], PAL["wood"], col)
        if key == "belt":
            col = np.where((TAG == 1)[..., None], PAL["buckle"] * (1 + mott), col)
        if key == "clasp":
            col = np.where((TAG == 1)[..., None], PAL["shell"] * (1 + mott * 0.6), col)
        if key == "pouch":
            flap = (z > pq.z - 0.075 + 0.02) & (N[..., 1] < -0.3)
            col = np.where(flap[..., None], col * 0.82, col)
        img[M] = col[M]; allm |= M
    img = dilate(img, allm, 8)
    return img

def paint_cape():
    S = CAPE_TEX
    P, N, M, TAG = raster([cape, hood], S)
    col = np.broadcast_to(PAL["cape"], (S, S, 3)).copy()
    col *= 1 + noise((S, S), 10, 0.08)[..., None] + noise((S, S), 2, 0.04)[..., None]
    # vertical brush strokes along the fall of the cloth
    vs = blur(rng.standard_normal((S, S)).astype(np.float32), 1)
    vs = np.apply_along_axis(lambda m: np.convolve(m, np.ones(25) / 25, mode="same"), 0, vs)
    col *= 1 + (vs / (np.abs(vs).max() + 1e-6) * 0.06)[..., None]
    key = np.array([-0.55, -0.45, 0.70]); key /= np.linalg.norm(key)
    lit = smooth01((np.einsum("...i,i->...", N, key) - 0.35) / 0.12)
    col = col * (1 - 0.35 * lit[..., None]) + PAL["cape_hi"] * 0.35 * lit[..., None]
    img = dilate(col * M[..., None], M, 8)
    return img

def to_image(name, arr):
    h, w, _ = arr.shape
    print("PAINT", name, "mean", np.round(arr.reshape(-1, 3).mean(0), 3), "max", round(float(arr.max()), 3))
    path = os.path.join(OUT, "textures", name + ".png")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    rgba = np.concatenate([np.clip(arr, 0, 1), np.ones((h, w, 1), np.float32)], -1)[::-1]
    im = bpy.data.images.new(name, w, h, alpha=True, float_buffer=False)
    im.colorspace_settings.name = "sRGB"
    im.pixels.foreach_set(rgba.astype(np.float32).ravel())
    im.update()
    im.filepath_raw = path; im.file_format = "PNG"
    im.save_render(path) if False else im.save(filepath=path)
    chk = np.empty(w * h * 4, np.float32); im.pixels.foreach_get(chk)
    print("PAINT saved", path, "readback mean", round(float(chk.reshape(-1, 4)[:, :3].mean()), 3))
    return im

def material(name, im):
    m = bpy.data.materials.new(name); m.use_nodes = True
    nt = m.node_tree; bsdf = nt.nodes.get("Principled BSDF")
    tx = nt.nodes.new("ShaderNodeTexImage"); tx.image = im
    nt.links.new(tx.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = 1.0
    return m

body_img = to_image("elias_bc_body", paint_body())
cape_img = to_image("elias_bc_cape", paint_cape())
hair_png = os.path.join(os.path.dirname(HEAD_BLEND), "hair_albedo.png")
hair_img = bpy.data.images.load(hair_png)
hair_img.colorspace_settings.name = "sRGB"
M_BODY, M_HAIR, M_CAPE = material("Body", body_img), material("Hair", hair_img), material("Cape", cape_img)

# ------------------------------------------------------------------ join into the three objects
def outward(o):
    bm = bmesh.new(); bm.from_mesh(o.data)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(o.data); bm.free()

def join(objs, name, mat):
    for o in objs:
        outward(o)
        o.data.materials.clear(); o.data.materials.append(mat)
        for p in o.data.polygons:
            p.use_smooth = True
        # unify the UV layer name so the join keeps one map
        if o.data.uv_layers:
            o.data.uv_layers.active.name = "UVMap"
            for l in list(o.data.uv_layers):
                if l.name != "UVMap":
                    o.data.uv_layers.remove(l)
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    ob = bpy.context.active_object; ob.name = name; ob.data.name = name
    mg.finalize_weights(ob)
    mg.bind_to_armature(ob, arm)
    return ob

body_parts = sleeve_ext + bracers + [skin, tunic, hose, boot, shoe, belt, buckle, pouch, trowel, buckler, clasp, shell] + cuffs + bootcuffs + face_objs
ob_body = join(body_parts, "elias_bc_body", M_BODY)
ob_hair = join(hair_objs, "elias_bc_hair", M_HAIR)
ob_cape = join([cape, hood], "elias_bc_cape", M_CAPE)
for o in list(bpy.data.objects):
    if o.type == 'MESH' and o not in (ob_body, ob_hair, ob_cape):
        bpy.data.objects.remove(o, do_unlink=True)
nv = {o.name: len(o.data.vertices) for o in (ob_body, ob_hair, ob_cape)}
print("BC VERTS", nv, "total", sum(nv.values()))
mx = max(sum(1 for g in v.groups if g.weight > 0) for o in (ob_body, ob_hair, ob_cape) for v in o.data.vertices)
print("BC max influences", mx)
json.dump(rig, open(os.path.join(OUT, "elias_bc_cloth.json"), "w"), indent=1)
print("BC chains", [(c["kind"], c["root"], c["end"]) for c in rig["chains"]])
bpy.ops.wm.save_as_mainfile(filepath=SAVE)
if EXPORT:
    mg.export_glb(os.path.join(OUT, "elias_bc.glb"), arm, [ob_body, ob_hair, ob_cape])
    print("BC EXPORTED", os.path.join(OUT, "elias_bc.glb"))
print("BC DONE")
