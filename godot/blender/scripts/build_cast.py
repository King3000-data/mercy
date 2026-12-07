"""Tomas (father, 45), Mira (sister, 9), Father Anselm (priest, 70). Same pipeline as build_elias.py.
blender -b --factory-startup --python godot/blender/scripts/build_cast.py -- <tomas|mira|anselm> [--no-render]
"""
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
from mathutils import Vector
import mercy_common as mc
import mercy_garments as mg
import mercy_build as mb
from build_elias import srgb, cape_lower_weights

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
CHAR = argv[0] if argv else "tomas"


def grade_skin(warm=1.0, sat=1.0, val=0.9, pale=0.0):
    def g(rgb):
        import numpy as np
        out = np.stack([rgb[:, 0], rgb[:, 1] * (0.95 - 0.01 * warm), rgb[:, 2] * (0.85 - 0.03 * warm)], axis=1)
        lum = out.mean(axis=1, keepdims=True)
        out = lum + (out - lum) * sat
        out = out * (1 - pale) + lum * pale
        return np.clip(out * val, 0, 1)
    return g


def grade_hair(rgb_target, grey=0.0):
    def g(rgb):
        import numpy as np
        lum = rgb.mean(axis=1, keepdims=True)
        tgt = np.array(rgb_target) * (1 - grey) + np.array([0.55, 0.55, 0.55]) * grey
        return np.clip(lum / max(float(lum.mean()), 1e-3) * tgt, 0, 1)
    return g


SPECS = {
    "tomas": {
        "name": "Tomas", "age_years": 45, "height_m": 1.78,
        "phenotype": {"gender": 1.0, "muscle": 0.7, "weight": 0.62, "proportions": 0.5, "height": 0.6},
        "race": {"asian": 0.0, "caucasian": 0.9, "african": 0.1},
        "targets": {},
        "skin": "middleage_caucasian_male/middleage_caucasian_male.mhmat",
        "mpfb_parts": {"eyes": "high-poly.mhclo", "eyebrows": "eyebrow001.mhclo", "eyelashes": "eyelashes02.mhclo",
                       "hair": "short02.mhclo", "clothes": ["wdg_scruffy_beard.mhclo"]},
    },
    "mira": {
        "name": "Mira", "age_years": 9, "height_m": 1.30,
        "phenotype": {"gender": 0.0, "muscle": 0.45, "weight": 0.4, "proportions": 0.5, "height": 0.5},
        "race": {"asian": 0.0, "caucasian": 0.92, "african": 0.08},
        "targets": {},
        "skin": "toigo_light_skin_female_freckles/toigo_light_skin_female_freckles.mhmat",
        "mpfb_parts": {"eyes": "high-poly.mhclo", "eyebrows": "eyebrow010.mhclo", "eyelashes": "eyelashes01.mhclo",
                       "hair": "braid01.mhclo"},
    },
    "anselm": {
        "name": "Anselm", "age_years": 70, "height_m": 1.63,
        "phenotype": {"gender": 1.0, "muscle": 0.3, "weight": 0.3, "proportions": 0.5, "height": 0.4},
        "race": {"asian": 0.0, "caucasian": 0.95, "african": 0.05},
        "targets": {},
        "skin": "old_caucasian_male/old_caucasian_male.mhmat",
        "mpfb_parts": {"eyes": "high-poly.mhclo", "eyebrows": "eyebrow001.mhclo", "eyelashes": "eyelashes02.mhclo",
                       "hair": "short02.mhclo"},
    },
}
EYES = {"tomas": "brown", "mira": "bluegreen", "anselm": "lightblue"}


def apron(ctx, name, top_z, bottom_z, half_w, surfaces, clearance=0.008, nu=16, nv=22, flare=0.03):
    """Front panel hanging straight from the waist: never moves back toward the body below the hips."""
    bvh = mg.body_bvh(surfaces)
    rows, prev = [], None
    for j in range(nv + 1):
        z = top_z + (bottom_z - top_z) * j / nv
        t = j / nv
        row = []
        for i in range(nu + 1):
            x = (-1 + 2 * i / nu) * (half_w + flare * t)
            hit, nrm, idx, dist = bvh.ray_cast(Vector((x, -1.0, z)), Vector((0, 1, 0)), 2.0)
            y = (hit.y if hit else -0.1) - clearance
            if prev is not None:
                y = min(y, prev[i].y)
            row.append(Vector((x, y, z)))
        # pull the sides back a little around the body
        for i in range(nu + 1):
            u = abs(-1 + 2 * i / nu)
            row[i].y += 0.035 * u ** 3 * (1 - 0.7 * t)
        rows.append(row); prev = row
    ob = mg.grid_mesh(rows, name)
    mg.smooth_mesh(ob, 0.4, 1, pin_boundary=False)
    mg.recalc_normals_outside(ob)
    # face normals should point away from the body (-Y)
    if sum(p.normal.y for p in ob.data.polygons) > 0:
        bpy.ops.object.select_all(action='DESELECT'); mg.activate(ob)
        bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT')
        bpy.ops.mesh.flip_normals(); bpy.ops.object.mode_set(mode='OBJECT')
    return ob


def garment(ctx, parts, ob, role, col, kind, size=1024, allowed=None, smooth=0, solid=0.0, **kw):
    if len(ob.data.polygons) == 0:
        print("WARN empty garment skipped", ob.name)
        bpy.data.objects.remove(ob, do_unlink=True)
        return None
    ob.name = ob.name.replace(role, "") if ob.name.startswith(role) else ob.name
    parts.append(mb.finish_garment(ob, ctx, CHAR, role, col, kind, size, weights_allowed=allowed,
                                   smooth=smooth, solid=solid, mat_kw=kw))
    return parts[-1]


def cloak(ctx, parts, surfaces, pal_col, hem_z, name="cloak", open_deg=50, lower_phi=100, hem_rx=0.36,
          hem_ry=0.27, tex=2048, hood=True, seed=11):
    bvh = mg.body_bvh(surfaces)
    ck = mg.make_cape(name, bvh, ctx.neck_z - 0.005, ctx.shoulder_z, ctx.shoulder_w, hem_z, open_front_deg=open_deg,
                      lower_phi=lower_phi, hem_rx=hem_rx, hem_ry=hem_ry, folds=9, fold_amp=0.028, clearance=0.014,
                      seed=seed)
    mg.uv_unwrap(ck)
    mg.assign(ck, mg.procedural_cloth(f"cape_{CHAR}_{name}", pal_col, kind="wool", dirt=0.4, dirt_height=0.6,
                                      value_var=0.16))
    mg.bake_material(ck, CHAR, size=tex)
    mg.solidify(ck, 0.006, 1.0); mg.apply_modifiers(ck)
    mg.transfer_weights(ck, ctx.weight_src, allowed={"spine_01", "spine_02", "spine_03", "neck_01", "clavicle_l",
                                                     "clavicle_r", "pelvis", "upperarm_l", "upperarm_r"},
                        smooth_iters=4, smooth_factor=0.6)
    cape_lower_weights(ck, ctx)
    mg.bind_to_armature(ck, ctx.arm)
    ck.name = f"{CHAR}_{name}"
    out = [ck]
    if hood:
        hd = mg.make_hood_down("hood", mg.body_bvh(surfaces + [ck]), ctx.neck_z + 0.01, clearance=0.018)
        mg.uv_unwrap(hd)
        mg.assign(hd, mg.procedural_cloth(f"cape_{CHAR}_hood", pal_col, kind="wool", value_var=0.16, dirt=0))
        mg.bake_material(hd, CHAR, size=1024)
        mg.solidify(hd, 0.006, 1.0); mg.apply_modifiers(hd)
        mg.transfer_weights(hd, ctx.weight_src, allowed={"neck_01", "spine_03", "clavicle_l", "clavicle_r"},
                            smooth_iters=3)
        mg.bind_to_armature(hd, ctx.arm)
        hd.name = f"{CHAR}_hood"
        out.append(hd)
    return out


def prop_material(ob, name, col, kind, size=256, metallic=0.0, rough=0.7):
    mg.assign(ob, mg.procedural_cloth(name, col, kind=kind, dirt=0, metallic=metallic, rough=rough))
    mg.uv_unwrap(ob)
    mg.bake_material(ob, CHAR, size=size)


# ------------------------------------------------------------------ per character recipes
def dress_tomas(ctx):
    P = {"shirt": srgb("#d6cbb2"), "tunic": srgb("#6a5240"), "hose": srgb("#3b332b"), "shoes": srgb("#3d2a1c"),
         "apron": srgb("#5a3d28"), "belt": srgb("#3e2818"), "iron": srgb("#5a5a5c"), "wood": srgb("#7a5a3a")}
    parts = []
    garment(ctx, parts, mb.garment_upper(ctx, "cloth_shirt", 0.004, 0.035, 1.55, sleeve_only_from=0.68), "cloth_", P["shirt"], "linen")
    garment(ctx, parts, mb.garment_upper(ctx, "cloth_tunic", 0.012, 0.05, 0.75, front_neck_drop=0.02), "cloth_",
            P["tunic"], "wool")
    garment(ctx, parts, mb.garment_skirt(ctx, "cloth_tunic_skirt", 0.014, ctx.knee_z + 0.03, flare=0.10, folds=9,
                                         fold_amp=0.012, front_lift=0.10, seed=7), "cloth_", P["tunic"], "wool",
            dirt=0.3, dirt_height=0.8)
    garment(ctx, parts, mb.garment_legs(ctx, "cloth_hose", 0.0035, ctx.waist_z - 0.02), "cloth_", P["hose"], "wool",
            dirt=0.45, dirt_height=0.4)
    garment(ctx, parts, mb.shoes(ctx, "leather_shoes", 0.008, 0.05), "leather_", P["shoes"], "leather", 512,
            rough=0.6, dirt=0.45, dirt_height=0.1)
    bl = mb.belt(ctx, "belt", ctx.waist_z - 0.01, [parts[1], parts[2]], width=0.04, thick=0.007)
    garment(ctx, parts, bl, "leather_", P["belt"], "leather", 512, allowed={"pelvis", "spine_01"}, rough=0.55, dirt=0)
    # heavy leather apron, bib to the knee, stone dust in the folds (pale dirt)
    ap = apron(ctx, "apron", ctx.shoulder_z - 0.16, ctx.knee_z - 0.06, 0.17, [ctx.body] + parts, clearance=0.01)
    ap.name = "apron"
    mg.shade_smooth(ap)
    mat = mg.procedural_cloth(f"leather_{CHAR}_apron", P["apron"], kind="leather", rough=0.65, dirt=0.35,
                              dirt_height=1.6, value_var=0.2)
    # stone dust: swap the dirt colour to pale grey
    for n in mat.node_tree.nodes:
        if n.type == 'MIX' and n.inputs[7].default_value[:3] == (0.20, 0.17, 0.13):
            n.inputs[7].default_value = (0.55, 0.53, 0.5, 1)
    mg.assign(ap, mat); mg.uv_unwrap(ap); mg.bake_material(ap, CHAR, size=1024)
    mg.solidify(ap, 0.005, 1.0); mg.apply_modifiers(ap)
    mg.transfer_weights(ap, ctx.weight_src, allowed={"pelvis", "spine_01", "spine_02", "spine_03", "thigh_l", "thigh_r"},
                        smooth_iters=6, smooth_factor=0.7)
    mg.bind_to_armature(ap, ctx.arm); ap.name = f"{CHAR}_apron"; parts.append(ap)
    # neck strap of the bib
    a = Vector((-0.09, -0.12, ctx.shoulder_z - 0.15)); b = Vector((0.09, -0.12, ctx.shoulder_z - 0.15))
    nk = mb.strap(ctx, "apron_strap", a, b, [ctx.body] + parts, width=0.025, thick=0.004, clearance=0.006)
    # route it behind the neck: a strap from bib corner over the shoulder to the other side
    bpy.data.objects.remove(nk)
    for s in (1, -1):
        st = mb.strap(ctx, f"apron_strap_{'l' if s > 0 else 'r'}", Vector((s * 0.15, -0.11, ctx.shoulder_z - 0.16)),
                      Vector((s * 0.05, 0.06, ctx.neck_z - 0.01)), [ctx.body] + parts, width=0.025, thick=0.004)
        garment(ctx, parts, st, "leather_", P["apron"], "leather", 256,
                allowed={"spine_03", "neck_01", "clavicle_l", "clavicle_r"}, rough=0.6, dirt=0)
    # mallet hanging at the right hip (iron head, ash handle)
    hx = -(ctx.shoulder_w - 0.02)
    handle = mg.tube_along([Vector((hx, 0.0, ctx.waist_z - 0.02)), Vector((hx - 0.01, 0.0, ctx.waist_z - 0.30))],
                           0.012, "mallet_handle")
    prop_material(handle, f"cloth_{CHAR}_mallet_handle", P["wood"], "wood")
    head = mb.rounded_box("mallet_head", (0.05, 0.11, 0.05), (hx - 0.012, 0.0, ctx.waist_z - 0.32), 0.008)
    prop_material(head, f"metal_{CHAR}_mallet_head", P["iron"], "metal", metallic=0.9, rough=0.5)
    for o in (handle, head):
        mb.conform_to(o, [ctx.body] + parts, 0.004)
        mg.rigid_bind(o, ctx.arm, "pelvis"); o.name = f"{CHAR}_{o.name}"; parts.append(o)
    cover = lambda p, w: p.z < ctx.neck_z - 0.07 and not (ctx.is_arm(p) and ctx.arm_t(p) > 1.5)
    return parts, cover, grade_skin(1.2, 0.95, 0.85), grade_hair((0.20, 0.15, 0.11), grey=0.45)


def dress_mira(ctx):
    P = {"shift": srgb("#ddd2b8"), "dress": srgb("#3f5f95"), "band": srgb("#4a6a9c"), "apron": srgb("#cbbd9c"),
         "ribbon": srgb("#b3262e"), "shoes": srgb("#4a3020"), "cross": srgb("#6b4a2c")}
    parts = []
    garment(ctx, parts, mb.garment_upper(ctx, "cloth_shift", 0.003, 0.02, 1.95, sleeve_only_from=1.55), "cloth_", P["shift"], "linen")
    garment(ctx, parts, mb.garment_upper(ctx, "cloth_dress", 0.008, 0.035, 1.80, waist_overlap=0.10), "cloth_",
            P["dress"], "wool", value_var=0.12)
    hem = ctx.ankle_z + 0.035
    garment(ctx, parts, mb.garment_skirt(ctx, "cloth_dress_skirt", 0.01, hem, flare=0.22, folds=11, fold_amp=0.014,
                                         seed=3), "cloth_", P["dress"], "wool", dirt=0.3, dirt_height=0.35,
            value_var=0.12)
    garment(ctx, parts, mb.garment_legs(ctx, "cloth_hose", 0.003, ctx.knee_z + 0.05), "cloth_", P["shift"], "linen")
    garment(ctx, parts, mb.shoes(ctx, "leather_shoes", 0.006, 0.035), "leather_", P["shoes"], "leather", 256,
            rough=0.6, dirt=0.4, dirt_height=0.1)
    # let-down hem band: the bottom 7 cm of the skirt in a lighter, less-faded blue
    sk = parts[2]
    band = sk.copy(); band.data = sk.data.copy(); mg.link(band)
    band.modifiers.clear() if hasattr(band.modifiers, "clear") else None
    for md in list(band.modifiers):
        band.modifiers.remove(md)
    band.parent = None
    band.matrix_world = sk.matrix_world.copy()
    mg.keep_verts(band, lambda p, v: p.z < hem + 0.075)
    mg.offset_along_normals(band, lambda co: 0.0025)
    band.name = "hem_band"
    for g in list(band.vertex_groups):
        band.vertex_groups.remove(g)
    garment(ctx, parts, band, "cloth_", P["band"], "wool", 512, dirt=0.35, dirt_height=0.2, value_var=0.1)
    # small linen apron
    ap = apron(ctx, "apron", ctx.waist_z, ctx.knee_z - 0.12, 0.12, [ctx.body] + parts, clearance=0.008)
    mg.shade_smooth(ap)
    mg.assign(ap, mg.procedural_cloth(f"cloth_{CHAR}_apron", P["apron"], kind="linen", dirt=0.3, dirt_height=1.0))
    mg.uv_unwrap(ap); mg.bake_material(ap, CHAR, size=512)
    mg.solidify(ap, 0.003, 1.0); mg.apply_modifiers(ap)
    mg.transfer_weights(ap, ctx.weight_src, allowed={"pelvis", "spine_01", "thigh_l", "thigh_r"}, smooth_iters=6,
                        smooth_factor=0.7)
    mg.bind_to_armature(ap, ctx.arm); ap.name = f"{CHAR}_apron"; parts.append(ap)
    bl = mb.belt(ctx, "apron_tie", ctx.waist_z + 0.005, [ctx.body] + parts, width=0.016, thick=0.004)
    garment(ctx, parts, bl, "cloth_", P["apron"], "linen", 256, allowed={"pelvis", "spine_01"}, dirt=0)
    # carved wooden cross on a cord (father's keepsake)
    loc, nrm = mb.nearest_on([parts[1]], Vector((0.0, -0.2, ctx.shoulder_z - 0.10)))
    cr = mb.cloth_cross("keepsake", loc + nrm * 0.004, nrm, arm_len=0.022, width=0.008, thick=0.005)
    prop_material(cr, f"cloth_{CHAR}_keepsake", P["cross"], "wood")
    mg.rigid_bind(cr, ctx.arm, "spine_03"); cr.name = f"{CHAR}_keepsake"; parts.append(cr)
    cover = lambda p, w: p.z < ctx.neck_z - 0.05 and not (ctx.is_arm(p) and ctx.arm_t(p) > 1.88)
    return parts, cover, grade_skin(0.6, 0.95, 0.95), grade_hair((0.13, 0.085, 0.055))


def ribbon_on_braid(ctx, hair, parts, color):
    """Red wool ribbon: a bow at the end of the plait with two ~35 cm tails hanging down the back."""
    mw = hair.matrix_world
    back = [mw @ v.co for v in hair.data.vertices if (mw @ v.co).y > 0.02]
    if not back:
        return
    end = min(back, key=lambda p: p.z)
    tip = Vector((sum(p.x for p in back if p.z < end.z + 0.04) / max(1, len([p for p in back if p.z < end.z + 0.04])),
                  end.y + 0.01, end.z + 0.03))
    objs = []
    for s in (1, -1):  # bow loops
        pts = [tip + Vector((s * 0.035 * math.sin(math.pi * t), 0.012 * math.sin(math.pi * t), 0.022 * math.sin(2 * math.pi * t)))
               for t in [i / 10 for i in range(11)]]
        objs.append(mg.sweep_band(pts, [Vector((0, 1, 0))] * len(pts), 0.016, 0.002, f"bow_{s}"))
    for s in (1, -1):  # tails
        pts = [tip + Vector((s * (0.008 + 0.02 * t), 0.02 * t, -0.36 * t)) for t in [i / 12 for i in range(13)]]
        objs.append(mg.sweep_band(pts, [Vector((0, 1, 0))] * len(pts), 0.016, 0.002, f"tail_{s}"))
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    rb = objs[0]; rb.name = "ribbon"
    mb.conform_to(rb, [ctx.body] + parts, 0.006)
    prop_material(rb, f"cloth_{CHAR}_ribbon", color, "wool", size=256)
    mg.rigid_bind(rb, ctx.arm, "spine_02")
    rb.name = f"{CHAR}_ribbon"
    parts.append(rb)


def dress_anselm(ctx):
    P = {"tunic": srgb("#1c1a1a"), "mantle": srgb("#161515"), "stole": srgb("#4a2a5e"), "shoes": srgb("#2a1f17"),
         "belt": srgb("#262020"), "silver": srgb("#a8a8ac")}
    parts = []
    garment(ctx, parts, mb.garment_upper(ctx, "cloth_tunic", 0.008, 0.03, 1.92, waist_overlap=0.10), "cloth_",
            P["tunic"], "wool", value_var=0.2)
    garment(ctx, parts, mb.garment_skirt(ctx, "cloth_tunic_skirt", 0.01, ctx.ankle_z + 0.02, flare=0.14, folds=10,
                                         fold_amp=0.012, seed=9), "cloth_", P["tunic"], "wool", dirt=0.35,
            dirt_height=0.3, value_var=0.2)
    garment(ctx, parts, mb.shoes(ctx, "leather_shoes", 0.007, 0.04), "leather_", P["shoes"], "leather", 256,
            rough=0.6, dirt=0.3, dirt_height=0.1)
    bl = mb.belt(ctx, "cincture", ctx.waist_z - 0.005, [parts[0], parts[1]], width=0.02, thick=0.006)
    garment(ctx, parts, bl, "leather_", P["belt"], "leather", 256, allowed={"pelvis", "spine_01"}, dirt=0)
    # violet Passiontide stole: from the back of the neck over each shoulder, hanging to below the knee
    for s in (1, -1):
        st = mb.strap(ctx, f"stole_{'l' if s > 0 else 'r'}", Vector((s * 0.02, 0.08, ctx.neck_z - 0.01)),
                      Vector((s * 0.10, -0.25, ctx.knee_z - 0.10)), [ctx.body] + parts, width=0.065, thick=0.004,
                      n=48, clearance=0.008,
                      via=[Vector((s * 0.085, 0.03, ctx.shoulder_z + 0.03)),
                           Vector((s * 0.10, -0.14, ctx.shoulder_z - 0.10)),
                           Vector((s * 0.10, -0.22, ctx.waist_z))])
        garment(ctx, parts, st, "cloth_", P["stole"], "wool", 512,
                allowed={"spine_01", "spine_02", "spine_03", "neck_01", "pelvis", "clavicle_l", "clavicle_r"},
                smooth=3, value_var=0.1, dirt=0)
    parts += cloak(ctx, parts, [ctx.body] + parts, P["mantle"], ctx.ankle_z + 0.12, name="mantle", open_deg=70,
                   lower_phi=95, hem_rx=0.40, hem_ry=0.30, seed=21)
    cover = lambda p, w: p.z < ctx.neck_z - 0.04 and not (ctx.is_arm(p) and ctx.arm_t(p) > 1.9)
    return parts, cover, grade_skin(0.4, 0.8, 0.9, pale=0.1), grade_hair((0.75, 0.74, 0.72))


def build(render=True):
    spec = SPECS[CHAR]
    arm, body = mb.build_body(spec)
    ctx = mb.Ctx(arm, body)
    ctx.weight_src = mb.weight_source(ctx)
    print("CTX", CHAR, "neck", ctx.neck_z, "waist", ctx.waist_z, "knee", ctx.knee_z, "height", ctx.height)
    parts, cover, skin_g, hair_g = {"tomas": dress_tomas, "mira": dress_mira, "anselm": dress_anselm}[CHAR](ctx)

    hair = mb.mpfb_part(spec["mpfb_parts"]["hair"].split(".")[0]) or mb.mpfb_part(".hair")
    if CHAR == "anselm":
        mb.tonsure(hair, ctx, radius=0.06)
    mb.finalize_part(hair, "hair_", CHAR, tex=1024, grade=hair_g, alpha_clip=True, rename="hair", rough=0.75)
    if CHAR == "mira":
        ribbon_on_braid(ctx, hair, parts, srgb("#b3262e"))
    brows = mb.mpfb_part("eyebrow"); mb.finalize_part(brows, "hair_", CHAR, tex=512, grade=hair_g, alpha_clip=True,
                                                      rename="eyebrows")
    lashes = mb.mpfb_part("eyelashes"); mb.finalize_part(lashes, "hair_", CHAR, tex=256, alpha_clip=True,
                                                         rename="eyelashes")
    extra = []
    for c in spec["mpfb_parts"].get("clothes", []):
        o = mb.mpfb_part(c.split(".")[0])
        if o:
            mb.finalize_part(o, "hair_", CHAR, tex=1024, grade=hair_g, alpha_clip=True, rename="beard", rough=0.7)
            extra.append(o)
    eyes = mb.mpfb_part("high-poly"); mb.eye_material(eyes, CHAR, EYES[CHAR])
    mb.save_portrait_src(CHAR)
    mb.finalize_body(ctx, cover, CHAR, skin_grade=skin_g, tex=2048)
    for o in list(bpy.data.objects):
        if o.type == 'MESH' and (o.name.startswith(spec["name"] + ".") or o.name == "_weight_src"):
            bpy.data.objects.remove(o, do_unlink=True)
    meshes = [ctx.body, hair, brows, lashes, eyes] + extra + parts
    out_dir = os.path.join(mc.CHAR_DIR, CHAR)
    os.makedirs(out_dir, exist_ok=True)
    tris = mb.lods_and_export(CHAR, arm, meshes, out_dir)
    mb.report(CHAR, arm, meshes, tris, out_dir)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(mc.BLEND_DIR, f"{CHAR}.blend"))


if __name__ == "__main__":
    build(render="--no-render" not in sys.argv)
