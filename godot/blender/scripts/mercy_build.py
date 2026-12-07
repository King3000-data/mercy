"""MERCY character builder (Agent ARTIST): MPFB body + scripted period garments + bake + LOD + GLB.

A character script defines a SPEC dict and calls build(SPEC). See build_elias.py.
"""
import bpy, bmesh, math, os, sys, json, time
from mathutils import Vector
import mercy_common as mc
import mercy_garments as mg

ASSET_DATA = None  # MPFB user data dir, resolved at runtime


def mpfb_data_dir():
    return os.path.join(bpy.utils.extension_path_user(mc.MPFB, create=False), "data")


def age_value(years):
    """MakeHuman age slider: 1y=0, 11y=0.1875, 25y=0.5, 90y=1."""
    if years <= 11:
        return max(0.0, (years - 1) / 10 * 0.1875)
    if years <= 25:
        return 0.1875 + (years - 11) / 14 * 0.3125
    return min(1.0, 0.5 + (years - 25) / 65 * 0.5)


def natural_height(HS, phenotype, race):
    from importlib import import_module
    TS = import_module(mc.MPFB + ".services.targetservice").TargetService
    macro = TS.get_default_macro_info_dict()
    macro.update(phenotype)
    macro["race"] = race
    mc.clear_scene()
    b = HS.create_human(scale=0.1, macro_detail_dict=macro)
    dg = bpy.context.evaluated_depsgraph_get()
    ev = b.evaluated_get(dg)
    me = ev.to_mesh()
    h = max((b.matrix_world @ v.co).z for v in me.vertices) - min((b.matrix_world @ v.co).z for v in me.vertices)
    ev.to_mesh_clear()
    mc.clear_scene()
    return h


def build_body(spec):
    HS = mc.enable_mpfb()
    ph = dict(spec["phenotype"])
    ph["age"] = age_value(spec["age_years"])
    h0 = natural_height(HS, ph, spec["race"])
    scale = 0.1 * spec["height_m"] / h0
    info = HS._create_default_human_info_dict()
    info["name"] = spec["name"]
    info["phenotype"].update(ph)
    info["phenotype"]["race"] = spec["race"]
    info["rig"] = "game_engine"
    parts = spec["mpfb_parts"]
    for k in ("eyes", "eyebrows", "eyelashes", "teeth", "tongue", "hair"):
        info[k] = parts.get(k, "")
    info["proxy"] = ""
    info["clothes"] = parts.get("clothes", [])
    info["skin_mhmat"] = spec["skin"]
    info["skin_material_type"] = "GAMEENGINE"
    info["eyes_material_type"] = "GAMEENGINE"
    info["clothes_material_type"] = "GAMEENGINE"
    info["targets"] = [{"target": t, "value": v} for t, v in spec.get("targets", {}).items()]
    s = HS.get_default_deserialization_settings()
    s["subdiv_levels"] = 0
    s["scale"] = scale
    body = HS.deserialize_from_dict(info, s)
    arm = body.parent
    arm.name = spec["name"]
    arm.data.name = spec["name"] + "_skeleton"
    print("HEIGHT natural", h0, "target", spec["height_m"], "scale", scale)
    return arm, body


QA_CTX = None  # set by Ctx(); lods_and_export runs qa_fix_layers with it


class Ctx:
    """Measurements of the built body used by the garment recipes."""
    def __init__(self, arm, body):
        global QA_CTX
        QA_CTX = self
        self.arm, self.body = arm, body
        B = arm.data.bones
        mw = arm.matrix_world
        self.b = {b.name: (mw @ b.head_local, mw @ b.tail_local) for b in B}
        dg = bpy.context.evaluated_depsgraph_get()
        ev = body.evaluated_get(dg)
        me = ev.to_mesh()
        zs = [(body.matrix_world @ v.co).z for v in me.vertices]
        ev.to_mesh_clear()
        self.height = max(zs)
        self.neck_z = self.b["neck_01"][0].z
        self.head_z = self.b["head"][0].z
        self.shoulder_z = self.b["upperarm_l"][0].z + 0.035
        self.shoulder_w = abs(self.b["upperarm_l"][0].x) + 0.04
        self.waist_z = self.b["spine_01"][0].z + 0.02
        self.hip_z = self.b["pelvis"][0].z
        self.crotch_z = self.b["thigh_l"][0].z - 0.09 * self.height / 1.75
        self.knee_z = self.b["calf_l"][0].z
        self.ankle_z = self.b["foot_l"][0].z
        self.bvh = mg.body_bvh([body])

    def along(self, bone, p):
        h, t = self.b[bone]
        d = t - h
        return (p - h).dot(d) / d.length_squared

    def arm_t(self, p):
        """0 at the shoulder joint, 1 at the elbow, 2 at the wrist (per side)."""
        side = "l" if p.x > 0 else "r"
        ua, la = "upperarm_" + side, "lowerarm_" + side
        tu = self.along(ua, p)
        tl = self.along(la, p)
        if tl > 0:
            return 1 + tl
        return tu

    def is_arm(self, p):
        side = "l" if p.x > 0 else "r"
        if p.z < self.hip_z + 0.05:
            return False
        return abs(p.x) > abs(self.b["upperarm_" + side][0].x) - 0.01 and self.along("upperarm_" + side, p) > -0.05


def helper(ctx, group, name):
    ob = mc.mesh_from_body_group(ctx.body, group, name)
    return ob


def keep_bone_groups_from_body(ob, ctx):
    """Helper-derived meshes: restore bone weights by transfer from the body (helpers are weighted)."""
    mg.transfer_weights(ob, ctx.body_weight_src)


# ------------------------------------------------------------------ recipes
def garment_upper(ctx, name, offset, neck_drop, sleeve_t, waist_overlap=0.06, front_neck_drop=0.0, vneck=0.0,
                  sleeve_only_from=None):
    """sleeve_only_from: keep only the sleeve beyond this arm_t (inner layers: only the part that shows,
    so it can never poke through the outer layer)."""
    """Upper body + sleeves from the tights helper. sleeve_t: 2.0 = to wrist, 1.0 = elbow."""
    ob = helper(ctx, "helper-tights", name)
    nz = ctx.neck_z - neck_drop
    def pred(p, v):
        if p.z < ctx.waist_z - waist_overlap:
            return False
        if ctx.is_arm(p) and ctx.arm_t(p) > sleeve_t:
            return False
        if sleeve_only_from is not None and not (ctx.is_arm(p) and ctx.arm_t(p) > sleeve_only_from):
            return False
        zcut = nz - (front_neck_drop if p.y < -0.02 else 0.0)
        if vneck and p.y < 0:
            zcut -= vneck * max(0.0, 1 - abs(p.x) / 0.07)
        return p.z < zcut
    mg.keep_verts(ob, pred)
    mg.offset_along_normals(ob, lambda co: offset)
    return ob


def garment_skirt(ctx, name, offset, hem_z, flare=0.08, folds=10, fold_amp=0.015, front_lift=0.0, seed=1,
                  top_z=None):
    ob = helper(ctx, "helper-skirt", name)
    zmin = min(v.co.z for v in ob.data.vertices)
    top = top_z if top_z is not None else 10
    cut = max(hem_z, zmin + 0.01)
    mg.keep_verts(ob, lambda p, v: p.z >= cut - 1e-4 and p.z <= top)
    mg.offset_along_normals(ob, lambda co: offset)
    rem = (zmin if hem_z < zmin else hem_z)
    if hem_z < zmin - 0.005:
        rings = max(2, int((zmin - hem_z) / 0.04))
        mg.extend_hem(ob, hem_z, flare=flare, folds=folds, fold_amp=fold_amp, rings=rings, seed=seed,
                      front_lift=front_lift)
    else:
        # add a short flared ring with folds to give the hem body
        mg.extend_hem(ob, hem_z - 0.02, flare=flare * 0.3, folds=folds, fold_amp=fold_amp, rings=1, seed=seed,
                      front_lift=front_lift)
    return ob


def garment_legs(ctx, name, offset, top_z, bottom_z=-1.0):
    ob = helper(ctx, "helper-tights", name)
    mg.keep_verts(ob, lambda p, v: (p.z <= top_z and p.z >= bottom_z and not ctx.is_arm(p)))
    mg.offset_along_normals(ob, lambda co: offset)
    return ob


def shoes(ctx, name, offset=0.006, top=0.045):
    ob = helper(ctx, "helper-tights", name)
    zc = ctx.ankle_z + top
    mg.keep_verts(ob, lambda p, v: p.z <= zc)
    mg.offset_along_normals(ob, lambda co: offset + (0.004 if co.z < 0.02 else 0.0))
    # flatten the sole
    for v in ob.data.vertices:
        if v.co.z < 0.006:
            v.co.z = 0.0
    return ob


def belt(ctx, name, z, surfaces, width=0.035, thick=0.006, clearance=0.004):
    bvh = mg.body_bvh(surfaces)
    pts, ups = mg.ring_at_height(bvh, z, cy=0.0, n=48, clearance=clearance)
    return mg.sweep_band(pts, ups, width, thick, name, closed=True)


def strap(ctx, name, a, b, surfaces, width=0.03, thick=0.004, n=28, clearance=0.006, bulge=0.0, via=None):
    """A strap from point a to b hugging the surfaces (e.g. satchel strap across the chest)."""
    bvh = mg.body_bvh(surfaces)
    pts, ups = [], []
    way = [a] + list(via or []) + [b]
    lens = [(way[k + 1] - way[k]).length for k in range(len(way) - 1)]
    tot = sum(lens)
    for i in range(n):
        s = tot * i / (n - 1)
        k = 0
        while k < len(lens) - 1 and s > lens[k]:
            s -= lens[k]; k += 1
        pts.append(way[k].lerp(way[k + 1], min(1.0, s / max(lens[k], 1e-6))))
    pts = mg.push_out(pts, bvh, clearance, iters=5)
    # second relax pass
    for _ in range(2):
        pts = [pts[0]] + [(pts[i - 1] + pts[i] * 2 + pts[i + 1]) / 4 for i in range(1, n - 1)] + [pts[-1]]
        pts = mg.push_out(pts, bvh, clearance, iters=3)
    for p in pts:
        loc, nrm, idx, d = bvh.find_nearest(p)
        ups.append(nrm if nrm is not None else Vector((0, -1, 0)))
    return mg.sweep_band(pts, ups, width, thick, name)


def rounded_box(name, size, loc, bevel=0.012, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc, rotation=rot)
    ob = bpy.context.active_object
    ob.name = name
    ob.scale = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    md = ob.modifiers.new("Bevel", 'BEVEL'); md.width = bevel; md.segments = 3
    mg.apply_modifiers(ob)
    mg.shade_smooth(ob)
    return ob


def scallop(name, loc, normal, size=0.035, ribs=11):
    """Pilgrim scallop badge (lead), a ribbed fan with two small 'ears'."""
    bm = bmesh.new()
    center = bm.verts.new((0, 0, 0))
    rim = []
    n = 33
    for i in range(n):
        a = math.radians(-80 + 160 * i / (n - 1))
        r = size * (0.95 + 0.07 * math.cos(ribs * a * 2.2))
        rim.append(bm.verts.new((r * math.sin(a), 0, r * math.cos(a) - size * 0.35)))
    hinge_l = bm.verts.new((-size * 0.45, 0, -size * 0.55)); hinge_r = bm.verts.new((size * 0.45, 0, -size * 0.55))
    for i in range(n - 1):
        bm.faces.new((center, rim[i], rim[i + 1]))
    bm.faces.new((center, hinge_l, rim[0])); bm.faces.new((center, rim[-1], hinge_r))
    # ribs as height: push rim verts along -Y alternately
    for i, v in enumerate(rim):
        v.co.y = -0.003 * (0.5 + 0.5 * math.cos(i * math.pi * ribs / (n - 1) * 2))
    center.co.y = -0.004
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    ob = mg.link(bpy.data.objects.new(name, me))
    md = ob.modifiers.new("Solidify", 'SOLIDIFY'); md.thickness = 0.002
    mg.apply_modifiers(ob)
    rot = Vector((0, -1, 0)).rotation_difference(normal)
    ob.matrix_world = __import__("mathutils").Matrix.Translation(loc) @ rot.to_matrix().to_4x4()
    bpy.ops.object.select_all(action='DESELECT')
    mg.activate(ob)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    return ob


def cloth_cross(name, loc, normal, arm_len=0.07, width=0.022, thick=0.002):
    """Red cloth cross sewn on a garment (pilgrim's vow): one plus-shaped outline, solidified."""
    w, L, c = width / 2, arm_len, 0.012
    outline = [(-w, -L), (w, -L), (w, c - w), (L * 0.8, c - w), (L * 0.8, c + w), (w, c + w), (w, L * 0.75),
               (-w, L * 0.75), (-w, c + w), (-L * 0.8, c + w), (-L * 0.8, c - w), (-w, c - w)]
    bm = bmesh.new()
    vs = [bm.verts.new((x, 0, z)) for x, z in outline]
    bm.faces.new(vs)
    bmesh.ops.triangulate(bm, faces=bm.faces[:])
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    ob = mg.link(bpy.data.objects.new(name, me))
    md = ob.modifiers.new("Solidify", 'SOLIDIFY'); md.thickness = thick
    mg.apply_modifiers(ob)
    from mathutils import Matrix
    rot = Vector((0, -1, 0)).rotation_difference(normal)
    ob.matrix_world = Matrix.Translation(loc) @ rot.to_matrix().to_4x4()
    mg.activate(ob)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    return ob


def conform_to(ob, surfaces, clearance):
    """Push every vertex of ob outside the given surfaces."""
    bvh = mg.body_bvh(surfaces)
    me = ob.data
    pts = mg.push_out([ob.matrix_world @ v.co for v in me.vertices], bvh, clearance)
    inv = ob.matrix_world.inverted()
    for v, p in zip(me.vertices, pts):
        v.co = inv @ p


def nearest_on(surfaces, p):
    bvh = mg.body_bvh(surfaces)
    loc, nrm, idx, d = bvh.find_nearest(p)
    return loc, nrm


# ------------------------------------------------------------------ body cleanup / skin / eyes / hair
def finalize_body(ctx, covered_pred, char, skin_grade=None, tex=2048):
    body = ctx.body
    mg.activate(body)
    # bake targets, drop helper geometry, drop covered skin
    mc.bake_shape_keys(body)
    gi = body.vertex_groups["body"].index
    bm = bmesh.new(); bm.from_mesh(body.data)
    dl = bm.verts.layers.deform.active
    mw = body.matrix_world
    names = {g.index: g.name for g in body.vertex_groups}
    kill = []
    for v in bm.verts:
        dv = v[dl]
        if gi not in dv or dv[gi] < 0.5:
            kill.append(v); continue
        w = {names[k]: x for k, x in dv.items() if is_bone(names[k])}
        if covered_pred(mw @ v.co, w):
            kill.append(v)
    bmesh.ops.delete(bm, geom=kill, context='VERTS')
    bm.to_mesh(body.data); bm.free()
    for md in list(body.modifiers):
        if md.type != 'ARMATURE':
            body.modifiers.remove(md)
    mg.clear_non_bone_groups(body)
    mg.finalize_weights(body)
    # skin material -> graded, size-capped texture
    mat = body.active_material
    img = mg.find_image_in_material(mat, "diffuse") or mg.find_image_in_material(mat)
    nimg = mg.find_image_in_material(mat, "normal")
    base = mg.resized_copy(img, tex, f"skin_{char}_base", char, grade=skin_grade)
    nrm = mg.resized_copy(nimg, tex, f"skin_{char}_normal", char) if nimg else None
    if nrm:
        nrm.colorspace_settings.name = 'Non-Color'
    body.data.materials.clear()
    body.data.materials.append(mg.image_material(f"skin_{char}", base, nrm, None, rough_value=0.55))
    body.name = f"{char}_body"


def is_bone(n):
    return mg.is_bone_group(n)


def finalize_part(ob, role, char, tex=1024, grade=None, alpha_clip=False, tint=None, rough=0.6, rename=None):
    """MPFB bodypart (hair/eyes/brows/lashes/teeth): role-prefixed material with capped textures."""
    mat = ob.active_material
    img = mg.find_image_in_material(mat, "diffuse") or mg.find_image_in_material(mat)
    nimg = None
    for n in mat.node_tree.nodes:
        if n.type == 'TEX_IMAGE' and n.image and n.image is not img and "normal" in n.image.name.lower():
            nimg = n.image
    nm = rename or ob.name.split(".", 1)[-1]
    base = mg.resized_copy(img, tex, f"{role}{char}_{nm}_base", char, grade=grade) if img else None
    nrm = mg.resized_copy(nimg, tex, f"{role}{char}_{nm}_normal", char) if nimg else None
    if nrm:
        nrm.colorspace_settings.name = 'Non-Color'
    ob.data.materials.clear()
    m = mg.image_material(f"{role}{char}_{nm}", base, nrm, None, alpha_clip=alpha_clip, rough_value=rough)
    if alpha_clip:
        m.use_backface_culling = False
    ob.data.materials.append(m)
    for md in list(ob.modifiers):
        if md.type != 'ARMATURE':
            ob.modifiers.remove(md)
    mg.clear_non_bone_groups(ob)
    mg.finalize_weights(ob)
    ob.name = f"{char}_{nm}"
    return ob


def eye_material(ob, char, color="brown", tex=512):
    d = os.path.join(mpfb_data_dir(), "eyes", "materials", f"{color}_eye.png")
    img = bpy.data.images.load(d)
    base = mg.resized_copy(img, tex, f"skin_{char}_eyes_base", char)
    ob.data.materials.clear()
    m = mg.image_material(f"skin_{char}_eyes", base, None, None, rough_value=0.08, alpha_clip=True)
    ob.data.materials.append(m)
    for md in list(ob.modifiers):
        if md.type != 'ARMATURE':
            ob.modifiers.remove(md)
    mg.clear_non_bone_groups(ob)
    mg.finalize_weights(ob)
    ob.name = f"{char}_eyes"


def tonsure(hair_ob, ctx, radius=0.055):
    """Clerical corona: remove the hair cards on the crown."""
    top = Vector((ctx.b["head"][1].x, ctx.b["head"][1].y + 0.01, 0))
    zmax = max((hair_ob.matrix_world @ v.co).z for v in hair_ob.data.vertices)
    def pred(p, v):
        d = math.hypot(p.x - top.x, p.y - top.y)
        return not (d < radius and p.z > zmax - 0.06)
    mg.keep_verts(hair_ob, pred)


def mpfb_part(name_hint):
    for o in bpy.data.objects:
        if o.type == 'MESH' and name_hint in o.name:
            return o
    return None


# ------------------------------------------------------------------ pipeline driver
def make_garment_material(ob, char, role, color, kind, size, **kw):
    mat = mg.procedural_cloth(f"{role}{char}_{ob.name}", color, kind=kind, **kw)
    mg.assign(ob, mat)
    mg.uv_unwrap(ob)
    return mg.bake_material(ob, char, size=size)


def finish_garment(ob, ctx, char, role, color, kind, size=1024, weights_allowed=None, smooth=0, solid=0.0,
                   solid_offset=1.0, mat_kw=None):
    """UV + bake material, weights from body, optional solidify (real back faces), bind."""
    if not any(k in ob.name for k in ("belt", "strap", "cord", "tie", "ribbon", "stole", "band", "cross")):
        print("QA relax_boundary", ob.name, mg.relax_boundary(ob))
    mg.shade_smooth(ob)
    mg.recalc_normals_outside(ob)
    make_garment_material(ob, char, role, color, kind, size, **(mat_kw or {}))
    if solid > 0:
        mg.solidify(ob, solid, solid_offset)
        mg.apply_modifiers(ob)
    mg.transfer_weights(ob, ctx.weight_src, allowed=weights_allowed, smooth_iters=smooth)
    mg.bind_to_armature(ob, ctx.arm)
    ob.name = f"{char}_{ob.name}"
    return ob


def weight_source(ctx):
    """A frozen copy of the full body (incl. helpers) to transfer bone weights from."""
    src = ctx.body.copy()
    src.data = ctx.body.data.copy()
    src.name = "_weight_src"
    mg.link(src)
    for md in list(src.modifiers):
        src.modifiers.remove(md)
    mc.bake_shape_keys(src)
    mg.clear_non_bone_groups(src)
    src.hide_render = True
    return src


def lods_and_export(char, arm, meshes, out_dir, variant=""):
    """Export ONE glb per character. LODs are generated by Godot's importer (meshes/generate_lods,
    on by default), which avoids embedding the same textures three times. Returns tri count."""
    for f in os.listdir(out_dir):
        if f.startswith(char + variant + "_lod") and f.endswith(".glb"):
            try:
                os.remove(os.path.join(out_dir, f))
            except OSError as e:
                print("WARN could not remove stale LOD file (locked by Godot?)", f, e)
    if QA_CTX is not None:
        qa_fix_layers(char, QA_CTX, meshes)
        add_cloth_rig(char, QA_CTX, arm, meshes)
    n = sum(mg.tri_count(o) for o in meshes)
    mg.export_glb(os.path.join(out_dir, f"{char}{variant}.glb"), arm, meshes)
    return {"LOD0": n}


def report(char, arm, meshes, tris, out_dir, variant=""):
    rep = {
        "character": char + variant,
        "height_m": round(max((m.matrix_world @ v.co).z for m in meshes for v in m.data.vertices), 3),
        "bones": [b.name for b in arm.data.bones],
        "meshes": {m.name: {"material": m.active_material.name if m.active_material else None,
                            "tris": mg.tri_count(m)} for m in meshes},
        "tris": tris,
    }
    with open(os.path.join(out_dir, f"{char}{variant}_report.json"), "w") as f:
        json.dump(rep, f, indent=1)
    print("REPORT", json.dumps(rep["tris"]), rep["height_m"])
    return rep


def save_portrait_src(char):
    """Save a copy of the scene while the MPFB basemesh is still whole (all verts, shape keys and asset
    metadata), so portraits.py can load MPFB expression units and refit brows/lashes per expression."""
    p = os.path.join(mc.BLEND_DIR, "portrait_src", f"{char}_portrait_src.blend")
    os.makedirs(os.path.dirname(p), exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=p, copy=True)
    print("PORTRAIT_SRC", p)

# ---------------------------------------------------------------- QA: skirt weights + layer culling
def skirt_weights(ob, ctx, top_z=None, pelvis_hem=0.04, side_blend=0.06):
    """Procedural weights below the hips for skirts / aprons / long tunics: pelvis at the top fading to
    `pelvis_hem` at the hem, the rest to the thigh on the vertex's own side (narrow blend at the midline).
    Nearest-body transfer gives hems calf / other-leg weights, which lets knees pierce the cloth."""
    top = (ctx.hip_z + 0.01) if top_z is None else top_z
    mw = ob.matrix_world
    zs = [(mw @ v.co).z for v in ob.data.vertices]
    hem = min(zs)
    if hem > top - 0.08:
        return 0
    lx = ctx.b["thigh_l"][0].x
    thigh_len = (ctx.b["thigh_l"][1] - ctx.b["thigh_l"][0]).length
    for n in ("pelvis", "thigh_l", "thigh_r"):
        if n not in ob.vertex_groups:
            ob.vertex_groups.new(name=n)
    G = {g.index: g for g in ob.vertex_groups}
    gp, gl, gr = ob.vertex_groups["pelvis"], ob.vertex_groups["thigh_l"], ob.vertex_groups["thigh_r"]
    n = 0
    for v, z in zip(ob.data.vertices, zs):
        if z >= top:
            continue
        blend = min(1.0, (top - z) / 0.05)          # 5 cm transition from the transferred weights
        # fade over the upper 35% of the thigh, not the skirt length: below that the cloth must move
        # with the leg like the leg's own skin does, or the knee comes through in crouch / sprint
        t = min(1.0, (top - z) / (thigh_len * 0.35))
        pw = 1.0 + (pelvis_hem - 1.0) * t
        x = (mw @ v.co).x * (1 if lx > 0 else -1)
        sl = max(0.0, min(1.0, (x + side_blend) / (2 * side_blend)))
        sl = sl * sl * (3 - 2 * sl)
        new = {"pelvis": pw, "thigh_l": (1 - pw) * sl, "thigh_r": (1 - pw) * (1 - sl)}
        old = {G[g.group].name: g.weight for g in v.groups}
        tot_old = sum(old.values()) or 1.0
        mixed = {k: w / tot_old * (1 - blend) for k, w in old.items()}
        for k, w in new.items():
            mixed[k] = mixed.get(k, 0.0) + w * blend
        for k, w in mixed.items():
            if k not in ob.vertex_groups:
                ob.vertex_groups.new(name=k)
            ob.vertex_groups[k].add([v.index], w, 'REPLACE')
        n += 1
    mg.finalize_weights(ob)
    return n


SKIRT_PARTS = ("skirt", "apron")
LAYER_RANK = [  # inner -> outer. Props, belts, straps, stoles, badges are neither culled nor culling.
    ("shirt", "shift", "hose"),
    ("tunic", "tunic_skirt", "dress", "dress_skirt", "gambeson", "gambeson_skirt", "penitent_tunic",
     "penitent_skirt"),
    ("apron", "mail", "mail_skirt"),
    ("surcoat", "surcoat_skirt", "coif_mantle"),
]  # capes / mantles / hoods never cull: they lift in sprint and roll, so holes beneath would show


def part_rank(char, ob):
    part = ob.name[len(char) + 1:] if ob.name.startswith(char + "_") else ob.name
    for i, names in enumerate(LAYER_RANK):
        if part in names:
            return i
    return None


def cull_covered(inner, outers, maxd=0.07):
    """Delete faces of `inner` whose vertices (and their neighbours) all sit under an outer layer
    (ray along the outward normal hits it within maxd). Covered cloth can then never poke through."""
    if not outers:
        return 0
    bvh = mg.body_bvh(outers)
    me = inner.data
    mw = inner.matrix_world; nm = mw.to_3x3().inverted().transposed()
    bm = bmesh.new(); bm.from_mesh(me); bm.verts.ensure_lookup_table()
    cy = sum((mw @ v.co).y for v in bm.verts) / max(1, len(bm.verts))
    cov = []
    for v in bm.verts:
        p = mw @ v.co
        n = (nm @ v.normal).normalized()
        radial = Vector((p.x, p.y - cy, 0.0))
        if radial.length > 1e-4 and n.dot(radial) < 0:
            n = -n
        hit = bvh.ray_cast(p + n * 0.0005, n, maxd)
        cov.append(hit[0] is not None)
    cov2 = [c and all(cov[e.other_vert(v).index] for e in v.link_edges) for v, c in zip(bm.verts, cov)]
    dead = [f for f in bm.faces if all(cov2[v.index] for v in f.verts)]
    bmesh.ops.delete(bm, geom=dead, context='FACES_ONLY')
    loose = [v for v in bm.verts if not v.link_faces]
    bmesh.ops.delete(bm, geom=loose, context='VERTS')
    bm.to_mesh(me); bm.free(); me.update()
    return len(dead)


def qa_fix_layers(char, ctx, meshes, cull=True):
    """Run before export: skirt weights on skirt-like parts, then cull every ranked layer under the
    layers above it. Prints QA lines for the log."""
    for ob in meshes:
        part = ob.name[len(char) + 1:]
        if any(k in part for k in SKIRT_PARTS):
            print("QA skirt_weights", ob.name, skirt_weights(ob, ctx))
    if not cull:
        return
    ranked = [(part_rank(char, o), o) for o in meshes]
    ranked = [(r, o) for r, o in ranked if r is not None]
    for r, o in ranked:
        outs = [o2 for r2, o2 in ranked if r2 > r]
        if outs:
            print("QA cull", o.name, "under", [x.name for x in outs], "->", cull_covered(o, outs), "faces")


# ---------------------------------------------------------------- cloth bones for spring-bone simulation
CAPE_PARTS = ("cloak", "cloak_armoured", "mantle")
# column angles in degrees around Z, 0 = straight back (+Y), positive = character's left (+X)
CLOAK_COLS = {"r2": -125, "r1": -65, "c": 0, "l1": 65, "l2": 125}
ROBE_COLS = {"fr": -150, "br": -40, "bl": 40, "fl": 150}


def _bvh_single(ob):
    return mg.body_bvh([ob])


def _chain_points(ob, bvh, ang, z_top, z_bot, segs, yc, inset=0.012):
    a = math.radians(ang)
    d = Vector((math.sin(a), math.cos(a), 0.0))
    pts, r_prev = [], 0.18
    for k in range(segs + 1):
        z = z_top + (z_bot - z_top) * k / segs
        o = Vector((0.0, yc, z))
        hit = bvh.ray_cast(o + d * 0.8, -d, 0.8)   # from outside inward: outermost cloth surface
        r = (hit[0] - o).length - inset if hit[0] is not None else r_prev
        r_prev = r
        pts.append(o + d * r)
    return pts


def add_chains(arm, prefix, cols, parent, ob_ref, z_top, segs, yc):
    """Create bone chains <prefix>_<col>_01.._NN following the surface of ob_ref (rest pose)."""
    bvh = _bvh_single(ob_ref)
    mw = ob_ref.matrix_world
    chains = {}
    for col, ang in cols.items():
        a = math.radians(ang)
        d = Vector((math.sin(a), math.cos(a), 0.0))
        # hem height in this sector
        zs = [(mw @ v.co).z for v in ob_ref.data.vertices
              if Vector(((mw @ v.co).x, (mw @ v.co).y - yc, 0)).normalized().dot(d) > 0.95]
        if not zs:
            continue
        z_bot = min(zs) + 0.03
        chains[col] = _chain_points(ob_ref, bvh, ang, z_top, z_bot, segs, yc)
    mg.activate(arm)
    bpy.ops.object.mode_set(mode='EDIT')
    eb = arm.data.edit_bones
    inv = arm.matrix_world.inverted()
    names = {}
    for col, pts in chains.items():
        par = eb[parent]
        names[col] = []
        for k in range(segs):
            n = f"{prefix}_{col}_{k + 1:02d}"
            if n in eb:
                eb.remove(eb[n])
            b = eb.new(n)
            b.head = inv @ pts[k]; b.tail = inv @ pts[k + 1]
            b.roll = 0.0
            b.parent = par; b.use_connect = k > 0; b.use_deform = True
            par = b
            names[col].append(n)
    bpy.ops.object.mode_set(mode='OBJECT')
    return chains, names


def weight_to_chains(ob, chains, names, cols, z_top, yc, chain_share=1.0, blend_band=0.08):
    """Below z_top, replace weights with column x segment interpolation onto the chains.
    chain_share < 1 keeps that fraction of the previous (e.g. thigh) weights at the hem."""
    order = sorted(names, key=lambda c: cols[c])
    angs = [cols[c] for c in order]
    mw = ob.matrix_world
    chain_set = set()
    for c in order:
        for n in names[c]:
            chain_set.add(n)
            if n not in ob.vertex_groups:
                ob.vertex_groups.new(name=n)
    G = {gr.index: gr.name for gr in ob.vertex_groups}
    for v in ob.data.vertices:
        p = mw @ v.co
        if p.z >= z_top:
            continue
        ang = math.degrees(math.atan2(p.x, p.y - yc))
        # angular interpolation between the two neighbouring columns (clamped at the open front)
        if ang <= angs[0]:
            cw = [(order[0], 1.0)]
        elif ang >= angs[-1]:
            cw = [(order[-1], 1.0)]
        else:
            i = max(j for j in range(len(angs)) if angs[j] <= ang)
            f = (ang - angs[i]) / (angs[i + 1] - angs[i])
            cw = [(order[i], 1 - f), (order[i + 1], f)]
        new = {}
        for col, wc in cw:
            pts = chains[col]
            zs = [q.z for q in pts]
            segs = len(names[col])
            # continuous segment coordinate, weights centred on segment midpoints
            if p.z >= zs[0]:
                s = 0.0
            elif p.z <= zs[-1]:
                s = segs
            else:
                k = max(j for j in range(segs + 1) if zs[j] >= p.z)
                k = min(k, segs - 1)
                s = k + (zs[k] - p.z) / max(1e-4, zs[k] - zs[k + 1])
            m = min(max(s - 0.5, 0.0), segs - 1)
            b0 = int(math.floor(m)); b1 = min(b0 + 1, segs - 1); fb = m - b0
            new[names[col][b0]] = new.get(names[col][b0], 0) + wc * (1 - fb)
            new[names[col][b1]] = new.get(names[col][b1], 0) + wc * fb
        band = min(1.0, (z_top - p.z) / blend_band) * chain_share
        old = {G[gr.group]: gr.weight for gr in v.groups if G[gr.group] not in chain_set}
        for gr in v.groups:
            if G[gr.group] in chain_set:
                gr.weight = 0.0
        tot = sum(old.values()) or 1.0
        for gname in list(old):
            ob.vertex_groups[gname].add([v.index], old[gname] / tot * (1 - band), 'REPLACE')
        for n, w in new.items():
            ob.vertex_groups[n].add([v.index], w * band, 'REPLACE')
    mg.finalize_weights(ob)


def add_cloth_rig(char, ctx, arm, meshes):
    """Cloak/mantle chains (5 x 4) from spine_03 and long-robe hem chains (4 x 3) from pelvis.
    Writes <char>_cloth.json: chains + collision capsules (humanoid bone names) for MercyCloth."""
    by = {m.name[len(char) + 1:]: m for m in meshes if m.name.startswith(char + "_")}
    yc = ctx.b["spine_03"][0].y
    rig = {"chains": [], "capsules": []}
    capes = [by[n] for n in CAPE_PARTS if n in by]
    if capes:
        z_top = ctx.shoulder_z - 0.10
        chains, names = add_chains(arm, "cloak", CLOAK_COLS, "spine_03", capes[0], z_top, 4, yc)
        for cp in capes:
            weight_to_chains(cp, chains, names, CLOAK_COLS, z_top + 0.04, yc)
        for c, ns in names.items():
            rig["chains"].append({"root": ns[0], "end": ns[-1], "kind": "cape", "radius": 0.03})
        print("CLOTH cloak chains", sum(len(v) for v in names.values()), "bones on", [c.name for c in capes])
    robes = [m for n, m in by.items() if (n.endswith("skirt") and
             min((m.matrix_world @ v.co).z for v in m.data.vertices) < ctx.knee_z - 0.15)]
    if robes:
        z_top = ctx.crotch_z - 0.02
        ref = min(robes, key=lambda m: min((m.matrix_world @ v.co).z for v in m.data.vertices))
        chains, names = add_chains(arm, "robe", ROBE_COLS, "pelvis", ref, z_top, 3, ctx.b["pelvis"][0].y)
        for rb in robes:
            weight_to_chains(rb, chains, names, ROBE_COLS, z_top + 0.04, ctx.b["pelvis"][0].y, chain_share=0.7)
        for c, ns in names.items():
            rig["chains"].append({"root": ns[0], "end": ns[-1], "kind": "robe", "radius": 0.025})
        print("CLOTH robe chains on", [r.name for r in robes])
    if rig["chains"]:
        sc = 1.0 if ctx.height > 1.5 else ctx.height / 1.75
        thigh_len = (ctx.b["thigh_l"][1] - ctx.b["thigh_l"][0]).length
        rig["capsules"] = [
            {"bone": "Hips", "radius": 0.15 * sc, "height": 0.40 * sc, "offset": [0, 0.02, 0], "rot": [0, 0, 90]},
            {"bone": "Chest", "radius": 0.16 * sc, "height": 0.42 * sc, "offset": [0, 0.08, 0], "rot": [0, 0, 90]},
            {"bone": "UpperChest", "radius": 0.15 * sc, "height": 0.40 * sc, "offset": [0, 0.06, 0], "rot": [0, 0, 90]},
            {"bone": "LeftUpperLeg", "radius": 0.085 * sc, "height": thigh_len + 0.1, "offset": [0, thigh_len / 2, 0], "rot": [0, 0, 0]},
            {"bone": "RightUpperLeg", "radius": 0.085 * sc, "height": thigh_len + 0.1, "offset": [0, thigh_len / 2, 0], "rot": [0, 0, 0]},
            {"bone": "LeftLowerLeg", "radius": 0.06 * sc, "height": thigh_len, "offset": [0, thigh_len / 2, 0], "rot": [0, 0, 0]},
            {"bone": "RightLowerLeg", "radius": 0.06 * sc, "height": thigh_len, "offset": [0, thigh_len / 2, 0], "rot": [0, 0, 0]},
        ]
    json.dump(rig, open(os.path.join(mc.CHAR_DIR, char, f"{char}_cloth.json"), "w"), indent=1)
    return rig
