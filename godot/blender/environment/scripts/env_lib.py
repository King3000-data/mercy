"""Shared helpers for MERCY environment Blender scripts (Blender 5.x, run headless).

Conventions
- Units metres, +Z up in Blender (glTF export converts to +Y up for Godot).
- Every mesh gets world-box-projected UVs at 1 UV unit = 1 metre; the Godot materials
  (assets/textures/<pack>/<surface>/<surface>.tres) scale UVs by 1/tile_m, so every kit
  piece shares one texel density.
- Material names == texture-pack surface names ("rubble_wall", "roof_coppi", ...).
  GLBs are exported WITHOUT images; Godot remaps by name (scripts in scenes/env_test/env_kit.gd).
"""
import bpy, bmesh, math, os, json
from mathutils import Vector, Matrix

HERE = os.path.dirname(os.path.abspath(__file__))
GODOT = os.path.normpath(os.path.join(HERE, "..", "..", ".."))
TEX = os.path.join(GODOT, "assets", "textures")
OUT_ENV = os.path.join(GODOT, "assets", "environment")
OUT_PROPS = os.path.join(GODOT, "assets", "props")
RENDERS = os.path.join(GODOT, "blender", "renders", "env")
for d in (OUT_ENV, OUT_PROPS, RENDERS):
    os.makedirs(d, exist_ok=True)

_SURF_PACK = {}
for pack in os.listdir(TEX):
    if os.path.isdir(os.path.join(TEX, pack)):
        for s in os.listdir(os.path.join(TEX, pack)):
            _SURF_PACK[s] = pack


def reset_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.unit_settings.system = "METRIC"
    return sc


# ------------------------------------------------------------------ materials
_MATS = {}


def mat(name):
    """Material named after a texture-pack surface; textured for Blender renders."""
    if name in _MATS:
        return _MATS[name]
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    pack = _SURF_PACK.get(name)
    base = name.replace("_burnt", "")
    pack = pack or _SURF_PACK.get(base)
    d = os.path.join(TEX, pack, base) if pack else None
    if d and os.path.isdir(d):
        meta = json.load(open(os.path.join(d, "source.json")))
        tile = float(meta.get("tile_m", 2.0))
        uv = nt.nodes.new("ShaderNodeTexCoord")
        mp = nt.nodes.new("ShaderNodeMapping")
        mp.inputs["Scale"].default_value = (1 / tile, 1 / tile, 1)
        nt.links.new(uv.outputs["UV"], mp.inputs["Vector"])

        def img(fn, non_color=False):
            p = os.path.join(d, fn)
            if not os.path.exists(p):
                return None
            n = nt.nodes.new("ShaderNodeTexImage")
            n.image = bpy.data.images.load(p, check_existing=True)
            if non_color:
                n.image.colorspace_settings.name = "Non-Color"
            nt.links.new(mp.outputs["Vector"], n.inputs["Vector"])
            return n
        a = img(f"{base}_albedo.jpg") or img(f"{base}_albedo.png")
        if a:
            if name.endswith("_burnt"):
                mix = nt.nodes.new("ShaderNodeMix")
                mix.data_type = "RGBA"
                mix.blend_type = "MULTIPLY"
                mix.inputs[0].default_value = 1.0
                mix.inputs[7].default_value = (0.32, 0.29, 0.27, 1)
                nt.links.new(a.outputs["Color"], mix.inputs[6])
                nt.links.new(mix.outputs[2], bsdf.inputs["Base Color"])
            else:
                nt.links.new(a.outputs["Color"], bsdf.inputs["Base Color"])
            if a.image.file_format == "PNG" or base.endswith(("_cards", "_leaves", "_sprays", "_sprigs")):
                nt.links.new(a.outputs["Alpha"], bsdf.inputs["Alpha"])
                m.blend_method = "HASHED" if hasattr(m, "blend_method") else None
        nrm = img(f"{base}_normal.jpg", True)
        if nrm:
            nm = nt.nodes.new("ShaderNodeNormalMap")
            nt.links.new(nrm.outputs["Color"], nm.inputs["Color"])
            nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
        orm = img(f"{base}_orm.jpg", True)
        if orm:
            sep = nt.nodes.new("ShaderNodeSeparateColor")
            nt.links.new(orm.outputs["Color"], sep.inputs["Color"])
            nt.links.new(sep.outputs["Green"], bsdf.inputs["Roughness"])
            nt.links.new(sep.outputs["Blue"], bsdf.inputs["Metallic"])
        em = img(f"{base}_emit.png", True)
        if em:
            nt.links.new(em.outputs["Color"], bsdf.inputs["Emission Strength"])
            bsdf.inputs["Emission Color"].default_value = (1.0, 0.35, 0.08, 1)
    else:
        bsdf.inputs["Base Color"].default_value = (0.5, 0.5, 0.5, 1)
    _MATS[name] = m
    return m


# ------------------------------------------------------------------ mesh building
def new_obj(name, bm, material):
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    if material:
        ob.data.materials.append(mat(material))
    return ob


def box(name, size, loc, material, rot_z=0.0):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=Vector(size), verts=bm.verts)
    if rot_z:
        bmesh.ops.rotate(bm, cent=(0, 0, 0), matrix=Matrix.Rotation(rot_z, 3, "Z"), verts=bm.verts)
    bmesh.ops.translate(bm, vec=Vector(loc), verts=bm.verts)
    return new_obj(name, bm, material)


def cyl(name, r, h, loc, material, seg=12, r2=None, axis="Z"):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=seg, radius1=r, radius2=r if r2 is None else r2, depth=h)
    if axis == "X":
        bmesh.ops.rotate(bm, cent=(0, 0, 0), matrix=Matrix.Rotation(math.pi / 2, 3, "Y"), verts=bm.verts)
    elif axis == "Y":
        bmesh.ops.rotate(bm, cent=(0, 0, 0), matrix=Matrix.Rotation(math.pi / 2, 3, "X"), verts=bm.verts)
    bmesh.ops.translate(bm, vec=Vector(loc), verts=bm.verts)
    return new_obj(name, bm, material)


def prism(name, profile_xz, depth, y0, material):
    """Extrude a closed XZ polygon along +Y from y0 by depth."""
    bm = bmesh.new()
    vs0 = [bm.verts.new((x, y0, z)) for x, z in profile_xz]
    vs1 = [bm.verts.new((x, y0 + depth, z)) for x, z in profile_xz]
    n = len(profile_xz)
    bm.faces.new(vs0[::-1])
    bm.faces.new(vs1)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((vs0[i], vs0[j], vs1[j], vs1[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return new_obj(name, bm, material)


def arch_profile(w, spring, kind="round", seg=10):
    """Opening outline (XZ) centred on x=0, sill at z=0. kind: round | pointed | flat | segmental."""
    hw = w / 2
    pts = [(-hw, 0.0), (hw, 0.0), (hw, spring)]
    if kind == "round":
        for i in range(1, seg):
            a = math.pi * i / seg
            pts.append((hw * math.cos(a), spring + hw * math.sin(a)))
    elif kind.startswith("pointed"):   # two arcs: r = 0.8 w ("quinto acuto"-like); pointed_slight r = 0.6 w
        r = (0.6 if kind == "pointed_slight" else 0.8) * w
        cxr, cxl = hw - r, -hw + r
        apex_h = math.sqrt(r * r - cxr * cxr) if r > abs(cxr) else 0
        for i in range(1, seg):
            t = i / seg
            a = math.atan2(apex_h, 0 - cxr) * t
            pts.append((cxr + r * math.cos(a), spring + r * math.sin(a)))
        pts.append((0.0, spring + apex_h))
        for i in range(seg - 1, 0, -1):
            t = i / seg
            a = math.atan2(apex_h, 0 - cxr) * t
            pts.append((cxl - r * math.cos(a), spring + r * math.sin(a)))
    elif kind == "segmental":
        rise = w * 0.18
        r = (hw * hw + rise * rise) / (2 * rise)
        cz = spring + rise - r
        a0 = math.asin(hw / r)
        for i in range(1, seg):
            a = -a0 + 2 * a0 * i / seg
            pts.append((r * math.sin(a) * -1 * -1 if False else r * math.sin(-a), cz + r * math.cos(a)))
    pts.append((-hw, spring))
    return pts


def arch_top_z(w, spring, kind):
    if kind == "round":
        return spring + w / 2
    if kind.startswith("pointed"):
        r = (0.6 if kind == "pointed_slight" else 0.8) * w
        c = w / 2 - r
        return spring + math.sqrt(r * r - c * c)
    if kind == "segmental":
        return spring + w * 0.18
    return spring


def cut(target, cutter, delete=True):
    """Boolean difference (exact)."""
    md = target.modifiers.new("cut", "BOOLEAN")
    md.operation = "DIFFERENCE"
    md.object = cutter
    try:
        md.material_mode = "INDEX"   # cut faces take the target's slot 0, no empty slot from the cutter
    except (TypeError, AttributeError):
        pass
    try:
        md.solver = "EXACT"
    except TypeError:
        pass
    bpy.context.view_layer.objects.active = target
    bpy.ops.object.modifier_apply(modifier=md.name)
    if delete:
        bpy.data.objects.remove(cutter, do_unlink=True)


def opening_cutter(w, spring, kind, depth, loc, rot_z=0.0):
    prof = arch_profile(w, spring, kind)
    ob = prism("_cutter", prof, depth, -depth / 2, None)
    ob.rotation_euler = (0, 0, rot_z)
    ob.location = loc
    apply_tf(ob)
    return ob


def arch_ring(name, w, spring, kind, t, depth, loc, rot_z, material, seg=10):
    """Voussoir ring around an opening (inner = opening outline, outer offset by t). Only the curved part + jambs (t wide)."""
    inner = arch_profile(w, spring, kind, seg)[2:]          # from right spring point over the top to left spring
    outer = arch_profile(w + 2 * t, spring, kind, seg)[2:]
    if kind == "flat":
        inner = [(w / 2, spring), (-w / 2, spring)]
        outer = [(w / 2 + t, spring), (-w / 2 - t, spring)]
    # outer extra lift for flat lintel
    outer = [(x, z + (t if kind == "flat" else 0)) for x, z in outer]
    bm = bmesh.new()
    d0, d1 = -depth / 2, depth / 2
    iv0 = [bm.verts.new((x, d0, z)) for x, z in inner]
    iv1 = [bm.verts.new((x, d1, z)) for x, z in inner]
    ov0 = [bm.verts.new((x, d0, z)) for x, z in outer]
    ov1 = [bm.verts.new((x, d1, z)) for x, z in outer]
    n = min(len(inner), len(outer))
    for i in range(n - 1):
        bm.faces.new((iv0[i], ov0[i], ov0[i + 1], iv0[i + 1]))
        bm.faces.new((iv1[i + 1], ov1[i + 1], ov1[i], iv1[i]))
        bm.faces.new((ov0[i], ov1[i], ov1[i + 1], ov0[i + 1]))
        bm.faces.new((iv0[i + 1], iv1[i + 1], iv1[i], iv0[i]))
    bm.faces.new((iv0[0], iv1[0], ov1[0], ov0[0]))
    bm.faces.new((ov0[n - 1], ov1[n - 1], iv1[n - 1], iv0[n - 1]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    ob = new_obj(name, bm, material)
    ob.rotation_euler = (0, 0, rot_z)
    ob.location = loc
    apply_tf(ob)
    return ob


def gable_roof(name, w, l, eave_z, pitch_deg, overhang, thick, loc, material, ridge_axis="Y"):
    """Two-slope roof slab (coppi pitch in Tuscany ~ 18-25 deg)."""
    hw = w / 2 + overhang
    rise = (w / 2) * math.tan(math.radians(pitch_deg))
    hl = l / 2 + overhang * 0.6
    e = overhang * math.tan(math.radians(pitch_deg))
    prof = [(-hw, eave_z - e), (0, eave_z + rise), (hw, eave_z - e),
            (hw, eave_z - e - thick), (0, eave_z + rise - thick / math.cos(math.radians(pitch_deg))), (-hw, eave_z - e - thick)]
    ob = prism(name, prof, 2 * hl, -hl, material)
    if ridge_axis == "X":
        ob.rotation_euler = (0, 0, math.pi / 2)
    ob.location = loc
    apply_tf(ob)
    return ob, rise


def gable_wall(name, w, eave_z, rise, t, y, material):
    prof = [(-w / 2, eave_z), (w / 2, eave_z), (0, eave_z + rise)]
    return prism(name, prof, t, y - t / 2, material)


def apply_tf(ob):
    """Bake loc/rot/scale into the mesh. Built from the properties directly: matrix_world is
    stale until a depsgraph update, so using it silently drops rotations set just before."""
    mw = Matrix.LocRotScale(ob.location, ob.rotation_euler.to_quaternion(), ob.scale)
    ob.data.transform(mw)
    ob.location = (0, 0, 0)
    ob.rotation_euler = (0, 0, 0)
    ob.scale = (1, 1, 1)
    ob.matrix_world = Matrix.Identity(4)


def world_box_uv(ob, scale=1.0):
    me = ob.data
    if not me.uv_layers:
        me.uv_layers.new(name="UVMap")
    uvl = me.uv_layers.active.data
    mw = ob.matrix_world
    nmat = mw.to_3x3()
    for poly in me.polygons:
        n = (nmat @ poly.normal)
        ax = max(range(3), key=lambda i: abs(n[i]))
        for li in poly.loop_indices:
            co = mw @ me.vertices[me.loops[li].vertex_index].co
            if ax == 0:
                u, v = co.y * (1 if n.x > 0 else -1), co.z
            elif ax == 1:
                u, v = co.x * (-1 if n.y > 0 else 1), co.z
            else:
                u, v = co.x, co.y
            uvl[li].uv = (u * scale, v * scale)


def join(objs, name):
    objs = [o for o in objs if o is not None]
    for o in objs:
        world_box_uv(o)
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    if len(objs) > 1:
        bpy.ops.object.join()
    ob = bpy.context.view_layer.objects.active
    ob.name = name
    ob.data.name = name
    # merge duplicate material slots (same material appended multiple times)
    uniq = []
    remap = {}
    first = next((s.material for s in ob.material_slots if s.material), None)
    for i, s in enumerate(ob.material_slots):
        m = s.material or first
        if m not in uniq:
            uniq.append(m)
        remap[i] = uniq.index(m)
    idx = [remap.get(p.material_index, 0) for p in ob.data.polygons]
    ob.data.materials.clear()          # NB: clear() resets every polygon's material_index to 0
    for m in uniq:
        ob.data.materials.append(m)
    ob.data.polygons.foreach_set("material_index", idx)
    ob.data.update()
    bpy.ops.object.shade_flat() if hasattr(bpy.ops.object, "shade_flat") else None
    return ob


def tris(ob):
    return sum(len(p.vertices) - 2 for p in ob.data.polygons)


def export_glb(objs, path):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
        for c in o.children_recursive:
            c.select_set(True)
    kw = dict(filepath=path, export_format="GLB", use_selection=True, export_apply=True, export_yup=True,
              export_texcoords=True, export_normals=True, export_materials="EXPORT")
    try:
        bpy.ops.export_scene.gltf(export_image_format="NONE", **kw)
    except TypeError:
        bpy.ops.export_scene.gltf(**kw)
    return path


# ------------------------------------------------------------------ render rigs
def render_setup(res=(1280, 720), engine=None):
    """Cycles CPU, few samples + OpenImageDenoise: on this machine headless EEVEE spends ~4 min
    compiling shaders per run, Cycles renders a kit piece in ~10-20 s."""
    sc = bpy.context.scene
    engine = engine or os.environ.get("MERCY_RENDER_ENGINE", "CYCLES")
    if engine == "CYCLES":
        sc.render.engine = "CYCLES"
        sc.cycles.device = "CPU"
        sc.cycles.samples = int(os.environ.get("MERCY_SAMPLES", "24"))
        sc.cycles.use_denoising = True
        sc.cycles.max_bounces = 4
        sc.cycles.transparent_max_bounces = 16
    else:
        for e in ("BLENDER_EEVEE_NEXT", "BLENDER_EEVEE"):
            try:
                sc.render.engine = e
                break
            except TypeError:
                continue
    sc.render.resolution_x, sc.render.resolution_y = res
    sc.render.film_transparent = False
    sc.view_settings.view_transform = "AgX" if "AgX" in [i.identifier for i in sc.view_settings.bl_rna.properties["view_transform"].enum_items] else "Filmic"
    sc.view_settings.look = "None"
    try:
        sc.eevee.taa_render_samples = 32
        sc.eevee.use_shadows = True
    except Exception:
        pass
    return sc


def world_color(rgb, strength):
    w = bpy.data.worlds.new("W")
    w.use_nodes = True
    bg = w.node_tree.nodes.get("Background")
    bg.inputs[0].default_value = (*rgb, 1)
    bg.inputs[1].default_value = strength
    bpy.context.scene.world = w


def sun(rot_deg, energy, color, name="sun"):
    ld = bpy.data.lights.new(name, "SUN")
    ld.energy = energy
    ld.color = color
    ob = bpy.data.objects.new(name, ld)
    ob.rotation_euler = [math.radians(a) for a in rot_deg]
    bpy.context.scene.collection.objects.link(ob)
    return ob


def point(loc, energy, color, radius=0.3, name="pt"):
    ld = bpy.data.lights.new(name, "POINT")
    ld.energy = energy
    ld.color = color
    ld.shadow_soft_size = radius
    ob = bpy.data.objects.new(name, ld)
    ob.location = loc
    bpy.context.scene.collection.objects.link(ob)
    return ob


def lighting(kind):
    """studio: neutral key + cool rim + fill.  night: moon + rim + fires (MERCY attack night)."""
    for o in [o for o in bpy.data.objects if o.type == "LIGHT"]:
        bpy.data.objects.remove(o, do_unlink=True)
    if kind == "night":
        world_color((0.018, 0.022, 0.04), 0.6)
        sun((55, 0, 30), 0.35, (0.6, 0.7, 1.0), "moon")
        sun((15, 0, 200), 1.2, (0.55, 0.68, 1.0), "rim")
        return "night"
    world_color((0.45, 0.47, 0.52), 0.55)
    sun((50, 0, -35), 3.2, (1.0, 0.95, 0.86), "key")
    sun((20, 0, 160), 2.0, (0.55, 0.68, 1.0), "rim")
    return "studio"


def camera_frame(objs, name="cam", elev=18, azim=-35, lens=50, margin=1.15):
    pts = []
    for o in objs:
        pts += [o.matrix_world @ Vector(c) for c in o.bound_box]
    mn = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    mx = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    c = (mn + mx) / 2
    r = (mx - mn).length / 2 * margin
    cd = bpy.data.cameras.new(name)
    cd.lens = lens
    cd.clip_end = 5000
    cam = bpy.data.objects.new(name, cd)
    bpy.context.scene.collection.objects.link(cam)
    fov = 2 * math.atan(18 / lens)
    dist = r / math.sin(fov / 2)
    e, a = math.radians(elev), math.radians(azim)
    cam.location = c + Vector((math.sin(a) * math.cos(e), -math.cos(a) * math.cos(e), math.sin(e))) * dist
    d = c - cam.location
    cam.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()
    bpy.context.scene.camera = cam
    return cam


def render(path):
    bpy.context.scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
    print("RENDERED", path)
