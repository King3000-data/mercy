"""MERCY UI: half-body dialogue portrait renders (raw, for the paint pass) from the MPFB portrait source.
Derived from godot/blender/scripts/portraits.py (same expression units); adds _blink variants, half-body framing,
Belmont's-Curse-style strong rim lighting. Output goes to a scratch dir, never straight into the project.
blender -b godot/blender/portrait_src/<char>_portrait_src.blend --python godot/blender/scripts/portraits.py -- <char>

Writes godot/assets/characters/<char>/portraits/<expression>.png (1024, transparent) and
portraits/mobile/<expression>.png (512). Expressions are MPFB/MakeHuman expression *units* (FACS-like
shape targets) mixed per emotion; eyebrows/eyelashes are refitted to the deformed face each time.
Lighting: warm low candle key from camera-left, cool moon rim from behind-right, faint fill.
"""
import sys, os, math, importlib
sys.path.insert(0, r"C:/Projects/Personal/Games/mercy/godot/blender/scripts")
import bpy
from mathutils import Vector
import mercy_common as mc
import mercy_garments as mg

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
CHAR = argv[0]
OUT = argv[1]
ONLY = argv[2].split(",") if len(argv) > 2 else None

# unit weights per expression (units are applied to both sides unless the name has left/right)
EXPRESSIONS = {
    "neutral": {},
    "grief": {"eyebrows-inner-up": 0.9, "mouth-depression": 0.55, "eye-slit": 0.25, "mouth-compression": 0.25,
              "neck-platysma": 0.15},
    "anger": {"eyebrows-down": 1.0, "nose-elevation": 0.45, "mouth-compression": 0.55, "eye-slit": 0.35,
              "nose-compression": 0.3},
    "fear": {"eyebrows-inner-up": 0.8, "eyebrows-up": 0.55, "eye-opened-up": 0.7, "mouth-retraction": 0.35,
             "mouth-open": 0.18, "neck-platysma": 0.3},
    "resolve": {"eyebrows-down": 0.4, "mouth-compression": 0.4, "eye-slit": 0.18},
    "prayer": {"eye-closure": 1.0, "eyebrows-inner-up": 0.3, "mouth-compression": 0.1},
}
for _k in list(EXPRESSIONS):
    if _k != "prayer":
        _b = dict(EXPRESSIONS[_k]); _b["eye-closure"] = 0.56; _b.pop("eye-opened-up", None); _b.pop("eye-slit", None)
        EXPRESSIONS[_k + "_blink"] = _b
GAIN = 1.8  # push the FACS units a little past "subtle" so they read at dialogue-box size
SIDED = ("eyebrows-inner-up", "eyebrows-up", "eyebrows-down", "eyebrows-extern-up", "eye-slit", "eye-closure",
         "eye-opened-up", "nose-elevation", "nose-dilatation")

HS = mc.enable_mpfb()
TS = importlib.import_module(mc.MPFB + ".services.targetservice").TargetService
CS = importlib.import_module(mc.MPFB + ".services.clothesservice").ClothesService
OS_ = importlib.import_module(mc.MPFB + ".services.objectservice").ObjectService

body = next(o for o in bpy.data.objects if o.type == 'MESH' and OS_.object_is_basemesh(o)
            and not o.name.startswith("_") and not o.hide_render)
for o in [o for o in bpy.data.objects if o.name == "_weight_src"]:
    bpy.data.objects.remove(o, do_unlink=True)
arm = body.parent
race = "caucasian"
sys_targets = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(importlib.import_module(mc.MPFB).__file__))),
                           "mpfb", "data", "targets")
units_path = os.path.join(sys_targets, "expression", "units", race)
print("UNITS", units_path, os.path.isdir(units_path))


def unit_files(name):
    if name in SIDED:
        a, b = name.split("-", 1)
        return [f"{a}-left-{b}", f"{a}-right-{b}"]
    return [name]


loaded = set()
keymap = {}
for expr in EXPRESSIONS.values():
    for u in expr:
        for f in unit_files(u):
            if f in loaded:
                continue
            p = os.path.join(units_path, f + ".target.gz")
            if os.path.exists(p):
                kb = TS.load_target(body, p, weight=0.0)
                keymap[f] = kb.name
                loaded.add(f)
            else:
                print("MISSING UNIT", p)

# graded skin from the game textures, so portraits match the in-game look
tex = os.path.join(mc.TEX_CACHE, CHAR)
base = os.path.join(tex, f"skin_{CHAR}_base.png")
nrm = os.path.join(tex, f"skin_{CHAR}_normal.png")
if os.path.exists(base):
    bi = bpy.data.images.load(base)
    ni = bpy.data.images.load(nrm) if os.path.exists(nrm) else None
    if ni:
        ni.colorspace_settings.name = 'Non-Color'
    body.data.materials.clear()
    body.data.materials.append(mg.image_material(f"skin_{CHAR}", bi, ni, None, rough_value=0.5))
for md in body.modifiers:
    if md.type == 'SUBSURF':
        md.levels = 1; md.render_levels = 1
for o in bpy.data.objects:
    if o.type == 'MESH' and o.name == "_weight_src":
        o.hide_render = True

refit = [o for o in bpy.data.objects if o.type == 'MESH' and any(k in o.name for k in ("eyebrow", "eyelash"))]

# --- scene: transparent film, candle key, cool rim
sc = bpy.context.scene
for o in list(bpy.data.objects):
    if o.type in ('LIGHT', 'CAMERA'):
        bpy.data.objects.remove(o)
mc.setup_render(res=(1000, 1250))
sc.render.film_transparent = True
sc.world.node_tree.nodes["Background"].inputs[1].default_value = 0.15
head = arm.matrix_world @ arm.data.bones["head"].head_local
neck = arm.matrix_world @ arm.data.bones["neck_01"].head_local
target = Vector((head.x, head.y, head.z + 0.03))


def light(name, typ, loc, energy, color, size=0.3):
    ld = bpy.data.lights.new(name, typ)
    ld.energy = energy; ld.color = color
    if typ == 'AREA':
        ld.size = size
    else:
        ld.shadow_soft_size = size
    lo = bpy.data.objects.new(name, ld)
    sc.collection.objects.link(lo)
    lo.location = loc
    lo.rotation_euler = (target - Vector(loc)).to_track_quat('-Z', 'Y').to_euler()


# character faces -Y. Camera three-quarter from the character's right (camera-left of frame is face-front)
light("candle", 'AREA', (target.x - 0.9, target.y - 1.0, target.z + 0.25), 55, (1.0, 0.72, 0.45), 0.5)
light("rim", 'AREA', (target.x + 0.6, target.y + 0.75, target.z + 0.25), 300, (0.62, 0.74, 1.0), 0.4)
light("rim2", 'AREA', (target.x - 0.7, target.y + 0.8, target.z + 0.05), 180, (1.0, 0.78, 0.5), 0.35)
light("fill", 'AREA', (target.x + 1.0, target.y - 0.7, target.z - 0.1), 10, (0.6, 0.66, 0.9), 1.5)
cam_d = bpy.data.cameras.new("pcam")
cam = bpy.data.objects.new("pcam", cam_d)
sc.collection.objects.link(cam)
sc.camera = cam
cam_d.lens = 70
a = math.radians(-24)
dist = 1.95 * (head.z / 1.62) ** 0.5
frame_c = Vector((target.x, target.y, head.z - 0.21 * (head.z / 1.62)))
cam.location = (frame_c.x + dist * math.sin(a), frame_c.y - dist * math.cos(a), frame_c.z + 0.04)
cam.rotation_euler = (frame_c - cam.location).to_track_quat('-Z', 'Y').to_euler()

out = OUT
os.makedirs(out, exist_ok=True)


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


print("KEYMAP", len(keymap))
# relax the A-pose arms down beside the body for head-and-shoulders framing
from mathutils import Matrix
bpy.context.view_layer.objects.active = arm
for side, sgn in (("l", 1), ("r", -1)):
    pb = arm.pose.bones.get("upperarm_" + side)
    if pb:
        h = pb.head.copy()
        pb.matrix = Matrix.Translation(h) @ Matrix.Rotation(math.radians(48) * sgn, 4, 'Y') @ Matrix.Translation(-h) @ pb.matrix
        bpy.context.view_layer.update()
for expr in EXPRESSIONS:
    if ONLY and expr not in ONLY:
        continue
    set_expression(expr)
    p = os.path.join(out, f"{expr}.png")
    sc.render.filepath = p
    bpy.ops.render.render(write_still=True)
    print("PORTRAIT", p)
