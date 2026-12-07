"""MERCY UI: cel-lit half-body dialogue portrait renders (v2) for the procedural paint pass.

blender -b godot/blender/portrait_src/<src>_portrait_src.blend --python render_portraits_cel.py -- <id> <out_dir> [expr,expr] [scale]

For every expression three aligned EEVEE images are written (same camera, same pose):
  <expr>_color.png  flat cel lighting: 3 value bands x albedo + hard coloured rim light (Standard view transform)
  <expr>_normal.png camera-space normals (ink lines from creases)
  <expr>_data.png   R = camera distance (ink lines from depth breaks), G = per-object random (ink at part borders)
The paint pass (paint_cel.py) turns these into the final illustrated portrait. No AI imagery anywhere.

Costume fixes live here, not in the game GLBs (owned by STYLE): Tomas gets STYLE's complete-sleeve tunic from the
game GLB, dark hair and a period linen coif; Corrado/Remnant wear the in-game modular soldier kit plus an iron
kettle hat (chapel de fer, c.1300) on the Elias source body, matching how the game dresses them.
"""
import sys, os, math, importlib, random
sys.path.insert(0, r"C:/Projects/Personal/Games/mercy/godot/blender/scripts")
import bpy, bmesh
from mathutils import Vector, Matrix, Euler
import mercy_common as mc

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
PID = argv[0]
OUT = argv[1]
ONLY = argv[2].split(",") if len(argv) > 2 and argv[2] not in ("", "all") else None
SCALE = float(argv[3]) if len(argv) > 3 else 2.0
CHAR_DIR = r"C:/Projects/Personal/Games/mercy/godot/assets/characters"

# Garments are built as closed shells grown from the posed body itself (no holes, no body poke-through):
# (name, region, offset_m, linear_rgb, fold_strength)
WOOL = (0.20, 0.075, 0.032)
CFG = {
    "elias": dict(rim=(1.0, 0.72, 0.30), turn=-28, keep_src=True),
    "tomas": dict(rim=(1.0, 0.46, 0.16), turn=-28, keep_src="face_hair", hair=(0.03, 0.02, 0.014),
                  cap=(0.33, 0.055, 0.03),
                  shells=[("tunic", "cover", 0.018, WOOL, 0.012),
                          ("strap", "strap", 0.026, (0.30, 0.16, 0.07), 0.0),
                          ("apron", "apron", 0.032, (0.36, 0.20, 0.085), 0.0),
                          ("belt", "belt", 0.040, (0.035, 0.02, 0.012), 0.0)]),
    "mira": dict(rim=(1.0, 0.62, 0.55), turn=28, keep_src=True),
    "anselm": dict(rim=(0.95, 0.85, 0.55), turn=26, keep_src=True),
    "corrado": dict(rim=(0.55, 0.72, 1.0), turn=-30, keep_src="face_hair", hair=(0.09, 0.085, 0.08),
                    hat=(0.20, 0.21, 0.24),
                    shells=[("gambeson", "cover", 0.018, (0.30, 0.22, 0.11), 0.004),
                            ("surcoat", "torso", 0.034, (0.42, 0.045, 0.025), 0.007),
                            ("mail", "mail", 0.030, (0.13, 0.14, 0.16), 0.0),
                            ("belt", "belt", 0.046, (0.03, 0.018, 0.01), 0.0)]),
    "remnant": dict(rim=(0.62, 0.70, 0.95), turn=30, keep_src="face_hair", hair=(0.05, 0.04, 0.035),
                    hat=(0.11, 0.075, 0.05), grime=0.35,
                    shells=[("gambeson", "cover", 0.018, (0.16, 0.13, 0.085), 0.008),
                            ("mail", "mail", 0.028, (0.10, 0.075, 0.05), 0.0),
                            ("belt", "belt", 0.040, (0.03, 0.018, 0.01), 0.0)]),
}[PID]

# MPFB expression units. Mouths stay closed except the explicit *_talk frames.
EXPRESSIONS = {
    "neutral": {"mouth-compression": 0.15},
    "grief": {"eyebrows-inner-up": 0.9, "mouth-depression": 0.55, "eye-slit": 0.25, "mouth-compression": 0.3,
              "neck-platysma": 0.15},
    "anger": {"eyebrows-down": 1.0, "nose-elevation": 0.45, "mouth-compression": 0.6, "eye-slit": 0.35,
              "nose-compression": 0.3},
    "fear": {"eyebrows-inner-up": 0.8, "eyebrows-up": 0.55, "eye-opened-up": 0.7, "mouth-retraction": 0.3,
             "mouth-compression": 0.2, "neck-platysma": 0.3},
    "resolve": {"eyebrows-down": 0.45, "mouth-compression": 0.45, "eye-slit": 0.2},
    "prayer": {"eye-closure": 1.0, "eyebrows-inner-up": 0.3, "mouth-compression": 0.2},
}
for _k in list(EXPRESSIONS):
    if _k == "prayer":
        continue
    _b = dict(EXPRESSIONS[_k]); _b["eye-closure"] = 0.6; _b.pop("eye-opened-up", None); _b.pop("eye-slit", None)
    EXPRESSIONS[_k + "_blink"] = _b
    _t = dict(EXPRESSIONS[_k]); _t["mouth-open"] = 0.16; _t.pop("mouth-compression", None)
    EXPRESSIONS[_k + "_talk"] = _t
GAIN = 1.8
SIDED = ("eyebrows-inner-up", "eyebrows-up", "eyebrows-down", "eyebrows-extern-up", "eye-slit", "eye-closure",
         "eye-opened-up", "nose-elevation", "nose-dilatation")

mc.enable_mpfb()
TS = importlib.import_module(mc.MPFB + ".services.targetservice").TargetService
CS = importlib.import_module(mc.MPFB + ".services.clothesservice").ClothesService
OS_ = importlib.import_module(mc.MPFB + ".services.objectservice").ObjectService

sc = bpy.context.scene
body = next(o for o in bpy.data.objects if o.type == 'MESH' and OS_.object_is_basemesh(o)
            and not o.name.startswith("_") and not o.hide_render)
for o in [o for o in bpy.data.objects if o.name == "_weight_src"]:
    bpy.data.objects.remove(o, do_unlink=True)
arm = body.parent
FACE_PARTS = ("eyebrow", "eyelash", "eyes")


def is_face(o):
    return o == body or any(k in o.name.lower() for k in FACE_PARTS)


# ------------------------------------------------------------------ costume
src_meshes = [o for o in bpy.data.objects if o.type == 'MESH' and o.parent == arm and o != body]
if CFG["keep_src"] == "face_hair":
    for o in src_meshes:
        n = o.name.lower()
        if not (is_face(o) or "hair" in n or "beard" in n or "stubble" in n):
            bpy.data.objects.remove(o, do_unlink=True)
garm = None

for md in body.modifiers:
    if md.type == 'SUBSURF':
        md.levels = 1; md.render_levels = 1

# ------------------------------------------------------------------ expression units
race = "caucasian"
sys_targets = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(importlib.import_module(mc.MPFB).__file__))),
                           "mpfb", "data", "targets")
units_path = os.path.join(sys_targets, "expression", "units", race)


def unit_files(name):
    if name in SIDED:
        a, b = name.split("-", 1)
        return [f"{a}-left-{b}", f"{a}-right-{b}"]
    return [name]


keymap = {}
for expr in EXPRESSIONS.values():
    for u in expr:
        for f in unit_files(u):
            if f in keymap:
                continue
            p = os.path.join(units_path, f + ".target.gz")
            if os.path.exists(p):
                keymap[f] = TS.load_target(body, p, weight=0.0).name
            else:
                print("MISSING UNIT", p)
refit = [o for o in bpy.data.objects if o.type == 'MESH' and o.parent == arm and
         any(k in o.name.lower() for k in ("eyebrow", "eyelash"))]


def set_expression(expr):
    for n in keymap.values():
        body.data.shape_keys.key_blocks[n].value = 0.0
    for u, w in EXPRESSIONS[expr].items():
        for f in unit_files(u):
            kb = body.data.shape_keys.key_blocks.get(keymap.get(f, "?"))
            if kb:
                kb.value = min(1.0, w * GAIN)
    bpy.context.view_layer.update()
    for o in refit:
        try:
            CS.fit_clothes_to_human(o, body, set_parent=False)
        except Exception as e:
            print("refit failed", o.name, e)


# ------------------------------------------------------------------ heroic 3/4 pose
def rot_bone(a, name, axis, deg):
    pb = a.pose.bones.get(name)
    if not pb:
        return
    h = pb.head.copy()
    pb.matrix = Matrix.Translation(h) @ Matrix.Rotation(math.radians(deg), 4, axis) @ Matrix.Translation(-h) @ pb.matrix
    bpy.context.view_layer.update()


def pose(a):
    bpy.context.view_layer.objects.active = a
    for side, sgn in (("l", 1), ("r", -1)):
        rot_bone(a, "upperarm_" + side, 'Y', 52 * sgn)   # arms down from the A-pose
        rot_bone(a, "lowerarm_" + side, 'X', 14)
    t = CFG["turn"]
    rot_bone(a, "spine_03", 'X', -4)             # chest up: heroic
    rot_bone(a, "neck_01", 'Z', t * 0.40)        # face turns toward the viewer, body stays 3/4
    rot_bone(a, "head", 'X', 3)                  # eyes level with the viewer


pose(arm)
if garm:
    pose(garm)
bpy.context.view_layer.update()

# body extents for framing and accessories (evaluated, posed)
dg = bpy.context.evaluated_depsgraph_get()
ev = body.evaluated_get(dg)
vs = [body.matrix_world @ v.co for v in ev.data.vertices]
top_z = max(v.z for v in vs)
head = arm.matrix_world @ arm.pose.bones["head"].head
hv = [v for v in vs if v.z > head.z - 0.02]
hcx = sum(v.x for v in hv) / len(hv); hcy = sum(v.y for v in hv) / len(hv)


# ------------------------------------------------------------------ accessories
def flat_mat(name, rgb):
    m = bpy.data.materials.new(name); m.use_nodes = True
    m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (*rgb, 1)
    return m


COVER = {"pelvis", "spine_01", "spine_02", "spine_03", "clavicle_l", "clavicle_r", "upperarm_l", "upperarm_r",
         "lowerarm_l", "lowerarm_r", "thigh_l", "thigh_r"}
TORSO = {"pelvis", "spine_01", "spine_02", "spine_03", "thigh_l", "thigh_r"}
CANDS = COVER | {"neck_01", "head", "hand_l", "hand_r", "calf_l", "calf_r"}
SEG = {n: (arm.matrix_world @ arm.pose.bones[n].head, arm.matrix_world @ arm.pose.bones[n].tail) for n in CANDS}


def seg_d(p, a, b):
    ab = b - a
    t = max(0.0, min(1.0, (p - a).dot(ab) / max(ab.length_squared, 1e-9)))
    return (a + ab * t - p).length


if CFG.get("shells"):
    base_me = bpy.data.meshes.new_from_object(body.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    base_me.transform(body.matrix_world)
    base_me.calc_normals_split() if hasattr(base_me, "calc_normals_split") else None
    gname = {g.index: g.name for g in body.vertex_groups}

    def canon(n):
        for k in ("hand_l", "hand_r"):
            if n.endswith(k[-2:]) and n.split("_")[0] in ("index", "middle", "pinky", "ring", "thumb"):
                return k
        return n

    def lab(v):
        best, bw = None, 0.0
        for g in v.groups:
            n = canon(gname.get(g.group, ""))
            if n in SEG and g.weight > bw:
                best, bw = n, g.weight
        return best or min(SEG, key=lambda n: seg_d(v.co, *SEG[n]))
    label = [lab(v) for v in base_me.vertices]
    waist_z = (arm.matrix_world @ arm.pose.bones["spine_01"].head).z + 0.035
    chest_z = (arm.matrix_world @ arm.pose.bones["spine_03"].head).z + 0.04
    neck_z = (arm.matrix_world @ arm.pose.bones["neck_01"].head).z
    upper_l = arm.matrix_world @ arm.pose.bones["upperarm_l"].tail
    upper_r = arm.matrix_world @ arm.pose.bones["upperarm_r"].tail
    cx = (arm.matrix_world @ arm.pose.bones["spine_02"].head).x

    def region(kind, v, lb):
        co, nm = v.co, v.normal
        if kind == "cover":
            return lb in COVER
        if kind == "torso":
            return lb in TORSO and co.z < chest_z + 0.12
        if kind == "belt":
            return lb in TORSO and abs(co.z - waist_z) < 0.03
        if kind == "apron":
            bib = co.z < chest_z + 0.11 and abs(co.x - cx) < (0.17 if co.z < waist_z + 0.06 else 0.12)
            return lb in TORSO and nm.y < -0.15 and bib
        if kind == "strap":  # apron neck strap
            return lb in {"spine_03", "clavicle_l", "clavicle_r", "neck_01"} and co.z > chest_z + 0.08 \
                and co.z < neck_z + 0.02 and abs(abs(co.x - cx) - 0.09) < 0.018
        if kind == "mail":   # mail tippet/aventail: neck, shoulders and upper chest
            return (lb in {"neck_01", "clavicle_l", "clavicle_r", "spine_03"} or
                    (lb in {"upperarm_l", "upperarm_r"} and co.z > min(upper_l.z, upper_r.z) + 0.12)) \
                and co.z > chest_z - 0.06 and co.z < neck_z + 0.07
        return False

    for name, kind, off, rgb, fold in CFG["shells"]:
        bm = bmesh.new(); bm.from_mesh(base_me)
        bm.verts.ensure_lookup_table()
        keep = [region(kind, base_me.vertices[i], label[i]) for i in range(len(base_me.vertices))]
        bmesh.ops.delete(bm, geom=[v for v in bm.verts if not keep[v.index]], context='VERTS')
        bm.normal_update()
        # garment, not skin: smooth anatomy away, then push every vertex back out to >= off from the body
        orig = {v: (v.co.copy(), v.normal.copy()) for v in bm.verts}
        flat = 40 if kind in ("apron", "belt", "strap") else 22
        for _ in range(flat):
            bmesh.ops.smooth_vert(bm, verts=bm.verts, factor=0.6, use_axis_x=True, use_axis_y=True, use_axis_z=True)
        for v in bm.verts:
            o, n = orig[v]
            need = off - (v.co - o).dot(n)
            if need > 0:
                v.co += n * need
        for _ in range(3):
            bmesh.ops.smooth_vert(bm, verts=bm.verts, factor=0.5, use_axis_x=True, use_axis_y=True, use_axis_z=True)
        me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
        ob = bpy.data.objects.new(f"{PID}_{name}", me); sc.collection.objects.link(ob)
        sm = ob.modifiers.new("soft", 'SMOOTH'); sm.factor = 0.5; sm.iterations = 3
        sub = ob.modifiers.new("sub", 'SUBSURF'); sub.levels = 1; sub.render_levels = 1
        if fold > 0:
            tx = bpy.data.textures.new("folds_" + name, 'WOOD')
            tx.wood_type = 'BANDNOISE'; tx.noise_basis_2 = 'SIN'; tx.turbulence = 5.0; tx.noise_scale = 0.055
            d = ob.modifiers.new("folds", 'DISPLACE'); d.texture = tx; d.strength = fold; d.mid_level = 0.5
            d.texture_coords = 'GLOBAL'
        so = ob.modifiers.new("thick", 'SOLIDIFY'); so.thickness = 0.004
        for pl in me.polygons:
            pl.use_smooth = True
        ob.data.materials.append(flat_mat(name, rgb))
        xs = [v.co.x for v in me.vertices]; ys = [v.co.y for v in me.vertices]; zs = [v.co.z for v in me.vertices]
        print("SHELL", name, len(me.vertices), "x", round(min(xs), 3), round(max(xs), 3), "y", round(min(ys), 3),
              round(max(ys), 3), "z", round(min(zs), 3), round(max(zs), 3), "waist", round(waist_z, 3),
              "chest", round(chest_z, 3), "cx", round(cx, 3))

if CFG.get("cap"):
    # Felt cap of a 1300 artisan: rounded crown with a rolled brim, dark hair visible beneath.
    hz = top_z - 0.055
    bpy.ops.mesh.primitive_uv_sphere_add(segments=48, ring_count=24, radius=1, location=(hcx, hcy + 0.012, hz))
    crown = bpy.context.active_object; crown.scale = (0.103, 0.116, 0.080)
    bm = bmesh.new(); bm.from_mesh(crown.data)
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.z < -0.05], context='VERTS'); bm.to_mesh(crown.data); bm.free()
    bpy.ops.mesh.primitive_torus_add(major_radius=0.100, minor_radius=0.016, location=(hcx, hcy + 0.012, hz - 0.004))
    brim = bpy.context.active_object; brim.scale = (1.0, 1.13, 1.0)
    for o in (crown, brim):
        o.name = "felt_cap"
        o.rotation_euler = (math.radians(9), 0, 0)
        for pl in o.data.polygons:
            pl.use_smooth = True
        o.data.materials.append(flat_mat("felt_" + o.name, CFG["cap"]))

if CFG.get("hat"):
    # Kettle hat (chapel de fer): rounded iron skull with a broad sloping brim.
    hz = top_z - 0.02
    bpy.ops.mesh.primitive_uv_sphere_add(segments=48, ring_count=24, radius=1, location=(hcx, hcy + 0.005, hz - 0.035))
    skull = bpy.context.active_object; skull.scale = (0.122, 0.135, 0.105)
    bm = bmesh.new(); bm.from_mesh(skull.data)
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.z < 0.0], context='VERTS'); bm.to_mesh(skull.data); bm.free()
    bpy.ops.mesh.primitive_cone_add(vertices=48, radius1=0.172, radius2=0.118, depth=0.045,
                                    location=(hcx, hcy + 0.005, hz - 0.058))
    brim = bpy.context.active_object; brim.scale = (1.0, 1.08, 1.0)
    bpy.ops.mesh.primitive_torus_add(major_radius=0.172, minor_radius=0.006, location=(hcx, hcy + 0.005, hz - 0.085))
    lip = bpy.context.active_object; lip.scale = (1.0, 1.08, 1.0)
    for o in (skull, brim, lip):
        o.name = "kettle_hat"
        o.modifiers.new("thick", 'SOLIDIFY').thickness = 0.004 if o is not lip else 0.0
        for p in o.data.polygons:
            p.use_smooth = True
        o.data.materials.append(flat_mat("iron_hat", CFG["hat"]))
        o.rotation_euler = (math.radians(-6), 0, 0)

if CFG.get("hair"):
    for o in bpy.data.objects:
        if o.type == 'MESH' and any(k in o.name.lower() for k in ("hair", "beard", "eyebrow")):
            o["mercy_tint"] = CFG["hair"]

# ------------------------------------------------------------------ lights / camera / render
for o in list(bpy.data.objects):
    if o.type in ('LIGHT', 'CAMERA'):
        bpy.data.objects.remove(o)
mc.setup_render(res=(int(1000 * SCALE), int(1250 * SCALE)))
sc.render.film_transparent = True
sc.view_settings.view_transform = "Standard"
try:
    sc.view_settings.look = "None"
except Exception:
    pass
sc.world.node_tree.nodes["Background"].inputs[1].default_value = 0.0
try:
    sc.eevee.taa_render_samples = 16
    sc.eevee.use_shadows = True
except Exception:
    pass
sc.render.image_settings.color_depth = '16'
target = Vector((hcx, hcy, head.z + 0.03))
key_side = -1 if CFG["turn"] < 0 else 1
sun = bpy.data.objects.new("key", bpy.data.lights.new("key", 'SUN'))
sc.collection.objects.link(sun)
sun.data.energy = 3.2; sun.data.angle = math.radians(2)
kd = Vector((key_side * 0.9, -1.0, 0.75)).normalized()
sun.rotation_euler = (-kd).to_track_quat('-Z', 'Y').to_euler()
cam = bpy.data.objects.new("pcam", bpy.data.cameras.new("pcam")); sc.collection.objects.link(cam); sc.camera = cam
cam.data.lens = 62; cam.data.sensor_fit = 'VERTICAL'; cam.data.sensor_height = 36
a = math.radians(CFG["turn"] * -1.0)
hgt = (top_z - arm.location.z) / 1.75
dist = 1.22 * hgt
frame_c = Vector((hcx, hcy, top_z - 0.31 * hgt))
cam.location = (frame_c.x + dist * math.sin(a), frame_c.y - dist * math.cos(a), frame_c.z - 0.05)   # slightly low = heroic
cam.rotation_euler = (frame_c - Vector(cam.location)).to_track_quat('-Z', 'Y').to_euler()
bpy.context.view_layer.update()
CAM_RIGHT = (cam.matrix_world.to_3x3() @ Vector((1, 0, 0))).normalized()
CAM_UP = (cam.matrix_world.to_3x3() @ Vector((0, 1, 0))).normalized()
RIM_DIR = (CAM_RIGHT * (1.0 if CFG["turn"] < 0 else -1.0) + CAM_UP * 0.35).normalized()

# subject sits right of centre for right-side portraits; the box crops the waist

# ------------------------------------------------------------------ cel materials
RIM = CFG["rim"]
GRIME = CFG.get("grime", 0.0)


def base_source(mat):
    """(color_socket_or_None, alpha_socket_or_None, rgba_default) of the original material."""
    if not mat or not mat.use_nodes:
        return None, None, (0.6, 0.6, 0.6, 1)
    for n in mat.node_tree.nodes:
        if n.type == 'BSDF_PRINCIPLED':
            bc = n.inputs["Base Color"]; al = n.inputs["Alpha"]
            c = bc.links[0].from_socket if bc.links else None
            a = al.links[0].from_socket if al.links else None
            return c, a, tuple(bc.default_value)
    return None, None, (0.6, 0.6, 0.6, 1)


def cel(mat, tint=None, is_skin=False, is_eye=False, over=None):
    nt = mat.node_tree; N = nt.nodes; L = nt.links
    csock, asock, dflt = base_source(mat)
    for n in list(N):
        if n.type in ('BSDF_PRINCIPLED', 'OUTPUT_MATERIAL'):
            N.remove(n)
    out = N.new("ShaderNodeOutputMaterial")
    # mode switch read from the view layer: 0 colour, 1 normals, 2 depth/id
    mode = N.new("ShaderNodeAttribute"); mode.attribute_type = 'VIEW_LAYER'; mode.attribute_name = "pmode"
    if over is not None:
        csock = None; dflt = (*over, 1)
    if csock is None:
        rgb = N.new("ShaderNodeRGB"); rgb.outputs[0].default_value = dflt; csock = rgb.outputs[0]
    if tint is not None:
        # keep texture value detail, replace hue: dark hair / grimy kit
        bw = N.new("ShaderNodeRGBToBW"); L.new(csock, bw.inputs[0])
        mul = N.new("ShaderNodeMix"); mul.data_type = 'RGBA'; mul.blend_type = 'MULTIPLY'; mul.inputs[0].default_value = 1
        L.new(bw.outputs[0], mul.inputs[6]); mul.inputs[7].default_value = (tint[0] * 2.2, tint[1] * 2.2, tint[2] * 2.2, 1)
        csock = mul.outputs[2]
    if GRIME and not is_skin and not is_eye:
        hsv = N.new("ShaderNodeHueSaturation"); hsv.inputs["Saturation"].default_value = 1 - GRIME
        hsv.inputs["Value"].default_value = 0.85; L.new(csock, hsv.inputs["Color"]); csock = hsv.outputs[0]
    # light -> 3 flat value bands
    dif = N.new("ShaderNodeBsdfDiffuse"); dif.inputs[0].default_value = (1, 1, 1, 1)
    s2r = N.new("ShaderNodeShaderToRGB"); L.new(dif.outputs[0], s2r.inputs[0])
    bw = N.new("ShaderNodeRGBToBW"); L.new(s2r.outputs[0], bw.inputs[0])
    ramp = N.new("ShaderNodeValToRGB"); ramp.color_ramp.interpolation = 'CONSTANT'
    e = ramp.color_ramp.elements
    e[0].position = 0.0; e[0].color = (0.075, 0.062, 0.12, 1)        # cool violet shadow band
    e[1].position = 0.16; e[1].color = (0.36, 0.30, 0.31, 1)       # half-tone band
    e3 = e.new(0.46); e3.color = (1.0, 0.93, 0.82, 1)               # warm lit band
    L.new(bw.outputs[0], ramp.inputs[0])
    lit = N.new("ShaderNodeMix"); lit.data_type = 'RGBA'; lit.blend_type = 'MULTIPLY'; lit.inputs[0].default_value = 1
    L.new(csock, lit.inputs[6]); L.new(ramp.outputs[0], lit.inputs[7])
    # coloured rim: grazing normals on the camera-right side, hard-edged
    geo = N.new("ShaderNodeNewGeometry")
    dot = N.new("ShaderNodeVectorMath"); dot.operation = 'DOT_PRODUCT'
    L.new(geo.outputs["Normal"], dot.inputs[0]); dot.inputs[1].default_value = RIM_DIR
    lw = N.new("ShaderNodeLayerWeight"); lw.inputs[0].default_value = 0.5
    side = N.new("ShaderNodeMath"); side.operation = 'MULTIPLY'
    L.new(dot.outputs["Value"], side.inputs[0]); L.new(lw.outputs["Facing"], side.inputs[1])
    step = N.new("ShaderNodeMath"); step.operation = 'GREATER_THAN'; step.inputs[1].default_value = 0.42 if not is_eye else 9
    L.new(side.outputs[0], step.inputs[0])
    rim = N.new("ShaderNodeMix"); rim.data_type = 'RGBA'; rim.blend_type = 'SCREEN'
    L.new(step.outputs[0], rim.inputs[0]); L.new(lit.outputs[2], rim.inputs[6])
    rim.inputs[7].default_value = (*RIM, 1)
    # data modes
    nrm = N.new("ShaderNodeVectorMath"); nrm.operation = 'MULTIPLY_ADD'
    L.new(geo.outputs["Normal"], nrm.inputs[0]); nrm.inputs[1].default_value = (0.5, 0.5, 0.5); nrm.inputs[2].default_value = (0.5, 0.5, 0.5)
    cam = N.new("ShaderNodeCameraData")
    dn = N.new("ShaderNodeMapRange"); dn.inputs[1].default_value = 1.2; dn.inputs[2].default_value = 3.6
    L.new(cam.outputs["View Distance"], dn.inputs[0])
    oi = N.new("ShaderNodeObjectInfo")
    comb = N.new("ShaderNodeCombineXYZ"); L.new(dn.outputs[0], comb.inputs[0]); L.new(oi.outputs["Random"], comb.inputs[1])
    is1 = N.new("ShaderNodeMath"); is1.operation = 'COMPARE'; is1.inputs[1].default_value = 1; is1.inputs[2].default_value = 0.1
    is2 = N.new("ShaderNodeMath"); is2.operation = 'COMPARE'; is2.inputs[1].default_value = 2; is2.inputs[2].default_value = 0.1
    L.new(mode.outputs["Fac"], is1.inputs[0]); L.new(mode.outputs["Fac"], is2.inputs[0])
    m1 = N.new("ShaderNodeMix"); m1.data_type = 'RGBA'; L.new(is1.outputs[0], m1.inputs[0])
    L.new(rim.outputs[2], m1.inputs[6]); L.new(nrm.outputs[0], m1.inputs[7])
    m2 = N.new("ShaderNodeMix"); m2.data_type = 'RGBA'; L.new(is2.outputs[0], m2.inputs[0])
    L.new(m1.outputs[2], m2.inputs[6]); L.new(comb.outputs[0], m2.inputs[7])
    em = N.new("ShaderNodeEmission"); L.new(m2.outputs[2], em.inputs[0])
    if asock is not None:
        clip = N.new("ShaderNodeMath"); clip.operation = 'GREATER_THAN'; clip.inputs[1].default_value = 0.5
        L.new(asock, clip.inputs[0])
        tr = N.new("ShaderNodeBsdfTransparent")
        mx = N.new("ShaderNodeMixShader"); L.new(clip.outputs[0], mx.inputs[0]); L.new(tr.outputs[0], mx.inputs[1])
        L.new(em.outputs[0], mx.inputs[2]); L.new(mx.outputs[0], out.inputs[0])
        try:
            mat.surface_render_method = 'DITHERED'
        except Exception:
            pass
    else:
        L.new(em.outputs[0], out.inputs[0])


done = set()
for o in bpy.data.objects:
    if o.type != 'MESH' or o.hide_render:
        continue
    for i, slot in enumerate(o.material_slots):
        m = slot.material
        if m is None:
            m = flat_mat("grey", (0.5, 0.5, 0.5)); slot.material = m
        key = (m.name, tuple(o.get("mercy_tint", ())))
        if m.name in done and not o.get("mercy_tint"):
            continue
        over = CFG.get("colors", {}).get(o.name.split(".")[0])
        if o.get("mercy_tint") or over:
            m = m.copy(); slot.material = m
        if not m.use_nodes:
            m.use_nodes = True
        nm = m.name.lower()
        cel(m, tint=o.get("mercy_tint"), is_skin="skin" in nm or "body" in nm, is_eye="eye" in nm and "brow" not in nm and "lash" not in nm, over=over)
        done.add(m.name)

os.makedirs(OUT, exist_ok=True)
vl = bpy.context.view_layer
for expr in EXPRESSIONS:
    if ONLY and expr not in ONLY:
        continue
    set_expression(expr)
    for mode, suffix in ((0, "color"), (1, "normal"), (2, "data")):
        vl["pmode"] = float(mode)
        sc.eevee.taa_render_samples = 16 if mode == 0 else 4
        sc.render.filepath = os.path.join(OUT, f"{expr}_{suffix}.png")
        bpy.ops.render.render(write_still=True)
    print("PORTRAIT", PID, expr)
print("CEL_DONE", PID)
