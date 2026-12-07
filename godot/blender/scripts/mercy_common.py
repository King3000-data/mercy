"""MERCY shared Blender pipeline helpers (Agent ARTIST).

Run inside Blender 5.3 (blender.exe -b --factory-startup --python <character script>).
Requires the MPFB 2 extension (bl_ext.user_default.mpfb) with the MakeHuman CC0 system assets
installed into the MPFB user data dir (see godot/docs/art-pipeline.md).
Conventions: Blender Z-up, character faces -Y, feet at origin, 1 unit = 1 m.
"""
import bpy, bmesh, math, os, sys, random, importlib
from mathutils import Vector, Matrix, noise

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))  # godot/
BLEND_DIR = os.path.join(ROOT, "blender")
CHAR_DIR = os.path.join(ROOT, "assets", "characters")
RENDER_DIR = os.path.join(BLEND_DIR, "renders")
TEX_CACHE = os.path.join(BLEND_DIR, "textures")
MPFB = "bl_ext.user_default.mpfb"


# ---------------------------------------------------------------- MPFB
def enable_mpfb():
    import addon_utils
    addon_utils.enable(MPFB, default_set=True, persistent=True)
    return importlib.import_module(MPFB + ".services.humanservice").HumanService


def clear_scene():
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    for coll in (bpy.data.meshes, bpy.data.materials, bpy.data.images, bpy.data.armatures,
                 bpy.data.actions):
        for d in list(coll):
            if d.users == 0:
                coll.remove(d)


def build_human(name, phenotype, race, targets, parts, skin):
    """Create an MPFB human with the game_engine rig. Returns (armature, body, {part: obj})."""
    HS = enable_mpfb()
    clear_scene()
    info = HS._create_default_human_info_dict()
    info["name"] = name
    info["phenotype"].update(phenotype)
    info["phenotype"]["race"] = race
    info["rig"] = "game_engine"
    for k in ("eyes", "eyebrows", "eyelashes", "teeth", "tongue", "hair"):
        info[k] = parts.get(k, "")
    info["proxy"] = ""
    info["clothes"] = parts.get("clothes", [])
    info["skin_mhmat"] = skin
    info["skin_material_type"] = "GAMEENGINE"
    info["eyes_material_type"] = "GAMEENGINE"
    info["clothes_material_type"] = "GAMEENGINE"
    if parts.get("eye_color"):
        info["eyes_material_settings"] = {}
    info["targets"] = [{"target": t, "value": v} for t, v in targets.items()]
    s = HS.get_default_deserialization_settings()
    s["subdiv_levels"] = 0
    body = HS.deserialize_from_dict(info, s)
    arm = body.parent
    out = {}
    for o in bpy.data.objects:
        if o.type == 'MESH' and o is not body:
            out[o.name.split(".", 1)[1] if "." in o.name else o.name] = o
    return arm, body, out


def mesh_from_body_group(body, group, name, delete_others=True):
    """Duplicate the basemesh with shape keys baked and keep only verts in `group`."""
    dg = bpy.context.evaluated_depsgraph_get()
    me = body.data.copy()
    me.name = name
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    ob.matrix_world = body.matrix_world.copy()
    # bake current shape-key mix into the mesh
    if me.shape_keys:
        mix = [0.0] * (len(me.vertices) * 3)
        keys = me.shape_keys.key_blocks
        basis = keys[0]
        co = [v.co.copy() for v in basis.data]
        for kb in keys[1:]:
            if kb.value == 0.0 or kb.mute:
                continue
            for i, d in enumerate(kb.data):
                co[i] += (d.co - basis.data[i].co) * kb.value
        ob.shape_key_clear()
        for i, v in enumerate(me.vertices):
            v.co = co[i]
    if delete_others:
        gi = ob.vertex_groups[group].index
        bm = bmesh.new(); bm.from_mesh(me)
        dl = bm.verts.layers.deform.active
        kill = [v for v in bm.verts if gi not in v[dl] or v[dl][gi] < 0.5]
        bmesh.ops.delete(bm, geom=kill, context='VERTS')
        bm.to_mesh(me); bm.free()
    for md in list(ob.modifiers):
        ob.modifiers.remove(md)
    ob.vertex_groups.clear()
    me.materials.clear()
    return ob


def bake_shape_keys(ob):
    """Apply the current shape key mix into the mesh (game export needs no morphs)."""
    if ob.data.shape_keys is None:
        return
    keys = ob.data.shape_keys.key_blocks
    basis = keys[0]
    co = [v.co.copy() for v in basis.data]
    for kb in keys[1:]:
        if kb.value == 0.0 or kb.mute:
            continue
        rel = kb.relative_key
        for i, d in enumerate(kb.data):
            co[i] += (d.co - rel.data[i].co) * kb.value
    ob.shape_key_clear()
    for i, v in enumerate(ob.data.vertices):
        v.co = co[i]


# ---------------------------------------------------------------- render
def setup_render(res=(900, 1400), engine="EEVEE"):
    sc = bpy.context.scene
    for e in ("BLENDER_EEVEE", "BLENDER_EEVEE_NEXT"):
        try:
            sc.render.engine = e
            break
        except Exception:
            pass
    if engine == "CYCLES":
        sc.render.engine = "CYCLES"
        sc.cycles.samples = 64
    sc.render.resolution_x, sc.render.resolution_y = res
    sc.render.film_transparent = False
    sc.view_settings.view_transform = "AgX"
    try:
        sc.view_settings.look = "AgX - Medium High Contrast"
    except Exception:
        pass
    w = bpy.data.worlds.new("studio") if not sc.world else sc.world
    sc.world = w
    w.use_nodes = True
    bg = w.node_tree.nodes.get("Background")
    bg.inputs[0].default_value = (0.05, 0.05, 0.06, 1)
    bg.inputs[1].default_value = 0.4


def add_studio_lights(height=1.7):
    def light(name, typ, loc, energy, color, size=1.0):
        ld = bpy.data.lights.new(name, typ)
        ld.energy = energy; ld.color = color
        if typ == 'AREA':
            ld.size = size
        lo = bpy.data.objects.new(name, ld)
        bpy.context.scene.collection.objects.link(lo)
        lo.location = loc
        d = Vector((0, 0, height * 0.6)) - Vector(loc)
        lo.rotation_euler = d.to_track_quat('-Z', 'Y').to_euler()
        return lo
    light("key", 'AREA', (-2.2, -3.0, 2.8), 320, (1.0, 0.9, 0.78), 2.0)
    light("fill", 'AREA', (2.8, -2.0, 1.4), 70, (0.75, 0.82, 1.0), 3.0)
    light("rim", 'AREA', (0.5, 3.2, 2.6), 300, (0.9, 0.95, 1.0), 2.0)
    light("floor", 'AREA', (0, -2.0, 0.05), 15, (1.0, 0.85, 0.7), 2.0)


def render_turnaround(prefix, height=1.75, views=("front", "q34", "side", "back"), res=(800, 1300),
                      ortho=True, extra_name=""):
    sc = bpy.context.scene
    cam_d = bpy.data.cameras.new("cam")
    cam = bpy.data.objects.new("cam", cam_d)
    sc.collection.objects.link(cam)
    sc.camera = cam
    if ortho:
        cam_d.type = 'ORTHO'
        cam_d.ortho_scale = height * 1.18
    else:
        cam_d.lens = 85
    angles = {"front": 0, "q34": 35, "side": 90, "back": 180, "q34back": 145, "left": -90}
    os.makedirs(RENDER_DIR, exist_ok=True)
    paths = []
    for v in views:
        a = math.radians(angles[v])
        r = 6.0
        # character faces -Y; camera on -Y side for front
        cam.location = (r * math.sin(a), -r * math.cos(a), height * 0.52)
        cam.rotation_euler = (math.radians(90), 0, a)
        p = os.path.join(RENDER_DIR, f"{prefix}{extra_name}_{v}.png")
        sc.render.filepath = p
        bpy.ops.render.render(write_still=True)
        paths.append(p)
        print("RENDER", p)
    return paths


def render_closeup(prefix, head_z, name="face", res=(800, 800), angle=20):
    sc = bpy.context.scene
    sc.render.resolution_x, sc.render.resolution_y = res
    cam_d = bpy.data.cameras.new("camf")
    cam = bpy.data.objects.new("camf", cam_d)
    sc.collection.objects.link(cam)
    sc.camera = cam
    cam_d.lens = 100
    a = math.radians(angle)
    r = 1.6
    cam.location = (r * math.sin(a), -r * math.cos(a), head_z)
    cam.rotation_euler = (math.radians(90), 0, a)
    p = os.path.join(RENDER_DIR, f"{prefix}_{name}.png")
    sc.render.filepath = p
    bpy.ops.render.render(write_still=True)
    print("RENDER", p)
    return p
