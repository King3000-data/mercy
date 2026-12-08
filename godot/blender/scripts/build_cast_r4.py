"""Round-4 cast for the drawn portraits (Agent DRAW). Same MPFB pipeline as build_cast.py, NEW output folder so
FIX's in-game GLBs, blends and texture caches are never touched:
    assets/characters/cast_r4/<who>/<who>.glb      (textures cached in blender/textures_r4/<who>)
  corrado : Corrado da Cave, 38, sergeant. Broad, heavy jaw and brow, broken (crooked, humped) nose, short beard,
            kettle hat (brim ~1.35x head width), full-sleeved mail haubergeon, dark oxblood livery surcoat to the
            knee, belted, slit at the front.
  remnant : a Remnant soldier. Gaunt (hollow cheeks, sunken eyes), unshaven; same kit but a faded surcoat with
            the lord's arms unpicked (a darker, unfaded shield-shaped ghost on the breast).
  mira    : Mira, 9. Tuscan 1300: long-sleeved cotta with a high round neckline over a white camicia that shows
            only at the neck; braid with the faded ribbon.
blender -b --factory-startup --python godot/blender/scripts/build_cast_r4.py -- <corrado|remnant|mira>
"""
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, bmesh
from mathutils import Vector, Matrix
import mercy_common as mc
import mercy_garments as mg
import mercy_build as mb
import build_cast as bc
from build_elias import srgb

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
CHAR = argv[0] if argv else "corrado"
bc.CHAR = CHAR
mc.TEX_CACHE = os.path.join(mc.BLEND_DIR, "textures_r4")
mc.CHAR_DIR = os.path.join(mc.CHAR_DIR, "cast_r4")          # cloth json + glb never land in FIX's folders
OUT_DIR = os.path.join(mc.CHAR_DIR, CHAR)
mb.save_portrait_src = lambda char: None

MALE_PARTS = {"eyes": "high-poly.mhclo", "eyebrows": "eyebrow001.mhclo", "eyelashes": "eyelashes02.mhclo"}
SPECS = {
    "corrado": {
        "name": "Corrado", "age_years": 38, "height_m": 1.80,
        "phenotype": {"gender": 1.0, "muscle": 0.85, "weight": 0.68, "proportions": 0.55, "height": 0.6},
        "race": {"asian": 0.0, "caucasian": 0.92, "african": 0.08},
        "targets": {"measure-shoulder-dist-incr": 0.7, "torso-vshape-incr": 0.5, "torso-scale-horiz-incr": 0.3,
                    "torso-muscle-pectoral-incr": 0.4, "neck-scale-horiz-incr": 0.5,
                    "head-square": 0.7, "chin-width-incr": 0.7, "chin-prominent-incr": 0.4, "chin-bones-incr": 0.6,
                    "chin-height-incr": 0.3, "nose-hump-incr": 0.9, "nose-scale-horiz-incr": 0.35,
                    "nose-flaring-incr": 0.4, "asym-nose-2-l": 0.8, "asym-nose-3-r": 0.5,
                    "eyebrows-trans-down": 0.5, "eyebrows-angle-down": 0.3, "forehead-nubian-incr": 0.5,
                    "l-cheek-bones-incr": 0.4, "r-cheek-bones-incr": 0.4},
        "skin": "middleage_caucasian_male/middleage_caucasian_male.mhmat",
        "mpfb_parts": dict(MALE_PARTS, hair="cortu_short_messy_hair.mhclo", clothes=["elvs_scruffy_beard1.mhclo"]),
        "beard_len": 0.007,
        "eyes": "brown",
    },
    "remnant": {
        "name": "Remnant", "age_years": 34, "height_m": 1.74,
        "phenotype": {"gender": 1.0, "muscle": 0.6, "weight": 0.22, "proportions": 0.5, "height": 0.5},
        "race": {"asian": 0.0, "caucasian": 0.9, "african": 0.1},
        "targets": {"measure-shoulder-dist-incr": 0.4, "l-cheek-volume-decr": 1.0, "r-cheek-volume-decr": 1.0,
                    "l-cheek-inner-decr": 1.0, "r-cheek-inner-decr": 1.0, "l-cheek-bones-incr": 0.7,
                    "r-cheek-bones-incr": 0.7, "l-eye-push1-in": 0.6, "r-eye-push1-in": 0.6,
                    "l-eye-bag-incr": 0.6, "r-eye-bag-incr": 0.6, "head-fat-decr": 0.8, "head-oval": 0.6,
                    "chin-width-decr": 0.3, "nose-scale-vert-incr": 0.4, "nose-point-down": 0.3,
                    "eyebrows-trans-down": 0.3, "neck-scale-horiz-decr": 0.4},
        "skin": "jartur69_middleage_slavic_male_with_genitals_and_beard/"
                "jartur69_middleage_slavic_male_with_genitals_and_beard.mhmat",
        "mpfb_parts": dict(MALE_PARTS, eyebrows="eyebrow006.mhclo", hair="short02.mhclo",
                           clothes=["elvs_scruffy_beard1.mhclo"]), "beard_len": 0.0035,
        "eyes": "brown",
    },
    "mira": dict(bc.SPECS["mira"], eyes="bluegreen"),
}


# ------------------------------------------------------------------ helpers
_orig_cloth = mg.procedural_cloth


def _cloth(name, color, kind="wool", **kw):
    """kind='mail': the metal material with a riveted-ring cell pattern (dark ring gaps), so the haubergeon reads as
    mail at portrait size instead of flat grey cloth."""
    if kind != "mail":
        return _orig_cloth(name, color, kind=kind, **kw)
    mat = _orig_cloth(name, color, kind="metal", **kw)
    N, L = mat.node_tree.nodes, mat.node_tree.links
    bsdf = next(n for n in N if n.type == 'BSDF_PRINCIPLED')
    inp = bsdf.inputs["Base Color"]
    src = inp.links[0].from_socket if inp.links else None
    tc = N.new("ShaderNodeTexCoord")
    vor = N.new("ShaderNodeTexVoronoi")
    vor.feature = 'DISTANCE_TO_EDGE'
    vor.inputs["Scale"].default_value = 150.0
    L.new(tc.outputs["Object"], vor.inputs["Vector"])
    ramp = N.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].position = 0.0
    ramp.color_ramp.elements[0].color = (0.22, 0.22, 0.24, 1)
    ramp.color_ramp.elements[1].position = 0.09
    ramp.color_ramp.elements[1].color = (1, 1, 1, 1)
    L.new(vor.outputs["Distance"], ramp.inputs["Fac"])
    mix = N.new("ShaderNodeMix")
    mix.data_type = 'RGBA'
    mix.blend_type = 'MULTIPLY'
    mix.inputs[0].default_value = 1.0
    if src is not None:
        L.new(src, mix.inputs[6])
    else:
        mix.inputs[6].default_value = tuple(color) + (1,) if len(color) == 3 else color
    L.new(ramp.outputs["Color"], mix.inputs[7])
    L.new(mix.outputs[2], inp)
    return mat


mg.procedural_cloth = _cloth


def trim_beard(ob, body, max_len=0.006, min_z=None):
    """Short beard / stubble: pull every beard vertex to within max_len of the skin (keeps the shape and cutout
    texture of the MPFB beard, but cropped close like a soldier's few weeks' growth)."""
    bvh = mg.body_bvh([body])
    mw = ob.matrix_world
    inv = mw.inverted()
    for v in ob.data.vertices:
        p = mw @ v.co
        loc, nrm, idx, d = bvh.find_nearest(p)
        if loc is None:
            continue
        off = p - loc
        if off.length > max_len:
            v.co = inv @ (loc + off.normalized() * max_len)
    if min_z is not None:
        mg.keep_verts(ob, lambda p, v: p.z > min_z)


def head_measure(ctx):
    """Head width, crown z and eye level from the rest body (world space)."""
    mw = ctx.body.matrix_world
    dg = bpy.context.evaluated_depsgraph_get()
    ev = ctx.body.evaluated_get(dg); me = ev.to_mesh()
    pts = [mw @ v.co for v in me.vertices]
    ev.to_mesh_clear()
    head = [p for p in pts if p.z > ctx.head_z and abs(p.y - ctx.b["head"][0].y) < 0.2]
    crown = max(p.z for p in head)
    eye_z = ctx.head_z + (crown - ctx.head_z) * 0.47
    band = [p for p in head if eye_z + 0.01 < p.z < eye_z + 0.05]
    hw = 2 * max(abs(p.x) for p in band)
    cy = sum(p.y for p in band) / len(band)
    return hw, crown, eye_z, cy


def kettle_hat(ctx, col, rust=0.0):
    """Iron kettle hat: a domed skull and a sloping brim ~1.35x the head width, rigid on the head bone."""
    hw, crown, eye_z, cy = head_measure(ctx)
    r_d = hw * 0.5 + 0.014                     # dome just clears the skull
    c = Vector((0.0, cy + 0.006, crown - r_d * 0.72))
    r_b = hw * 0.5 * 1.35                      # brim outer radius: brim ~1.35x head width (lead round 4)
    bm = bmesh.new()
    rings, seg = [], 40
    # dome: from the top down to the brim join (slightly below the sphere equator)
    for i in range(1, 13):
        th = math.radians(90 * i / 12) * 1.08
        ring = []
        for j in range(seg):
            a = 2 * math.pi * j / seg
            r = r_d * math.sin(th)
            ring.append(bm.verts.new((c.x + r * math.cos(a), c.y + r * math.sin(a) * 1.08, c.z + r_d * math.cos(th))))
        rings.append(ring)
    top = bm.verts.new((c.x, c.y, c.z + r_d))
    for j in range(seg):
        bm.faces.new((top, rings[0][(j + 1) % seg], rings[0][j]))
    # brim: two rings sloping down and out
    jz = rings[-1][0].co.z
    for k, (rr, dz) in enumerate(((r_d + (r_b - r_d) * 0.5, -0.007), (r_b, -0.016))):
        ring = []
        for j in range(seg):
            a = 2 * math.pi * j / seg
            ring.append(bm.verts.new((c.x + rr * math.cos(a), c.y + rr * math.sin(a) * 1.06, jz + dz)))
        rings.append(ring)
    for a_, b_ in zip(rings[:-1], rings[1:]):
        for j in range(seg):
            bm.faces.new((a_[j], a_[(j + 1) % seg], b_[(j + 1) % seg], b_[j]))
    me = bpy.data.meshes.new("kettle_hat"); bm.to_mesh(me); bm.free()
    ob = mg.link(bpy.data.objects.new("kettle_hat", me))
    mg.recalc_normals_outside(ob)
    mg.solidify(ob, 0.004, 1.0); mg.apply_modifiers(ob)
    mg.shade_smooth(ob)
    print("HAT head_w", round(hw, 3), "brim_d", round(2 * r_b, 3), "ratio", round(2 * r_b / hw, 2))
    mg.assign(ob, mg.procedural_cloth(f"metal_{CHAR}_kettle_hat", col, kind="metal", metallic=0.0, rough=0.5,
                                      dirt=0.25 + rust, dirt_height=2.0, value_var=0.18))
    mg.uv_unwrap(ob); mg.bake_material(ob, CHAR, size=512)
    mg.rigid_bind(ob, ctx.arm, "head")
    ob.name = f"{CHAR}_kettle_hat"
    return ob, crown


def shield_ghost(ctx, surfaces, col):
    """The unpicked arms: an unfaded shield-shaped patch (thin, conformed) where the badge used to be."""
    w, h = 0.075, 0.115
    pts = [(-w, h * 0.45), (w, h * 0.45), (w, 0.0)]
    for k in range(1, 12):
        t = k / 12
        pts.append((w * (1 - t) ** 0.8, -h * 0.55 * math.sin(t * math.pi / 2)))
    pts.append((0.0, -h * 0.55))
    for k in range(11, 0, -1):
        t = k / 12
        pts.append((-w * (1 - t) ** 0.8, -h * 0.55 * math.sin(t * math.pi / 2)))
    pts.append((-w, 0.0))
    loc, nrm = mb.nearest_on(surfaces, Vector((0.0, -0.3, ctx.shoulder_z - 0.17)))
    bm = bmesh.new()
    vs = [bm.verts.new((x, 0, z)) for x, z in pts]
    bm.faces.new(vs)
    bmesh.ops.triangulate(bm, faces=bm.faces[:])
    bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=2, use_grid_fill=True)
    me = bpy.data.meshes.new("arms_ghost"); bm.to_mesh(me); bm.free()
    ob = mg.link(bpy.data.objects.new("arms_ghost", me))
    rot = Vector((0, -1, 0)).rotation_difference(nrm)
    ob.matrix_world = Matrix.Translation(loc + nrm * 0.002) @ rot.to_matrix().to_4x4()
    mg.activate(ob); bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    mb.conform_to(ob, surfaces, 0.0025)
    return ob


def soldier(ctx, P):
    parts = []
    g = lambda ob, role, col, kind, *a, **k: bc.garment(ctx, parts, ob, role, col, kind, *a, **k)
    # linen shirt only where it can show (neck), padded hose, boots
    g(mb.garment_legs(ctx, "cloth_hose", 0.004, ctx.waist_z - 0.02), "cloth_", P["hose"], "wool", dirt=0.45,
      dirt_height=0.45)
    bt = mc.mesh_from_body_group(ctx.body, "body", "leather_boots")
    mg.keep_verts(bt, lambda p, v: (not ctx.is_arm(p)) and p.z < ctx.knee_z - 0.08)
    mg.offset_along_normals(bt, lambda co: 0.010 + (0.004 if co.z < 0.02 else 0.0))
    for v in bt.data.vertices:
        if v.co.z < 0.008:
            v.co.z = 0.0
    g(bt, "leather_", P["boots"], "leather", 512, rough=0.6, dirt=0.55, dirt_height=0.15)
    # padded gambeson (shows at the collar and under the mail hem), then the full-sleeved haubergeon
    gb = mb.garment_upper(ctx, "cloth_gambeson", 0.018, -0.004, 1.97, waist_overlap=0.10)
    mg.smooth_mesh(gb, 0.3, 1)
    g(gb, "cloth_", P["gambeson"], "linen", dirt=0.3, dirt_height=0.6)
    gbs = mb.garment_skirt(ctx, "cloth_gambeson_skirt", 0.022, ctx.knee_z + 0.06, flare=0.05, folds=8,
                           fold_amp=0.006, seed=13)
    g(gbs, "cloth_", P["gambeson"], "linen", dirt=0.35, dirt_height=0.7)
    ml = mb.garment_upper(ctx, "metal_mail", 0.026, 0.012, 1.90, waist_overlap=0.10)
    mg.smooth_mesh(ml, 0.3, 1)
    mail = g(ml, "metal_", P["mail"], "mail", 2048, metallic=0.0, rough=0.45, dirt=0.2, dirt_height=0.5,
             value_var=0.3)
    mls = mb.garment_skirt(ctx, "metal_mail_skirt", 0.034, ctx.knee_z + 0.12, flare=0.05, folds=6, fold_amp=0.004,
                           seed=17)
    g(mls, "metal_", P["mail"], "mail", 1024, metallic=0.0, rough=0.45, dirt=0.25, dirt_height=0.6, value_var=0.3)
    # livery surcoat: sleeveless, knee length, modest flare, slit up the front to the fork
    sc = mb.garment_upper(ctx, "cloth_surcoat", 0.062, 0.04, 0.80, waist_overlap=0.14, front_neck_drop=0.02)
    g(sc, "cloth_", P["surcoat"], "wool", value_var=0.16, dirt=0.25, dirt_height=0.35)
    sk = mb.garment_skirt(ctx, "cloth_surcoat_skirt", 0.064, ctx.knee_z - 0.02, flare=0.07, folds=8,
                          fold_amp=0.012, seed=19)
    slit_top = ctx.crotch_z + 0.02
    mg.keep_verts(sk, lambda p, v: not (p.y < -0.02 and abs(p.x) < 0.014 + 0.05 * max(0.0, slit_top - p.z)
                                        and p.z < slit_top))
    g(sk, "cloth_", P["surcoat"], "wool", value_var=0.16, dirt=0.45, dirt_height=0.8)
    bl = mb.belt(ctx, "belt", ctx.waist_z - 0.01, [parts[-2], parts[-1]], width=0.04, thick=0.008)
    g(bl, "leather_", P["belt"], "leather", 512, allowed={"pelvis", "spine_01"}, rough=0.5, dirt=0)
    hat, crown = kettle_hat(ctx, P["iron"], rust=P.get("rust", 0.0))
    parts.append(hat)
    return parts


def dress_corrado(ctx):
    P = {"hose": srgb("#3a3128"), "boots": srgb("#33241a"), "gambeson": srgb("#8f7c5c"), "mail": srgb("#6e7074"),
         "surcoat": srgb("#4c1f1b"), "belt": srgb("#2c1d14"), "iron": srgb("#4e4e52")}
    parts = soldier(ctx, P)
    cover = lambda p, w: p.z < ctx.neck_z - 0.02 and not (ctx.is_arm(p) and ctx.arm_t(p) > 1.88)
    return parts, cover, bc.grade_skin(1.3, 0.95, 0.82), bc.grade_hair((0.14, 0.10, 0.075), grey=0.1)


def dress_remnant(ctx):
    P = {"hose": srgb("#3d3a33"), "boots": srgb("#3a2c20"), "gambeson": srgb("#7d725e"), "mail": srgb("#6a625a"),
         "surcoat": srgb("#77735c"), "belt": srgb("#33261b"), "iron": srgb("#5a4e44"), "rust": 0.25}
    parts = soldier(ctx, P)
    sc = [p for p in parts if p.name.endswith("_surcoat")]
    gh = shield_ghost(ctx, sc, None)
    bc.garment(ctx, parts, gh, "cloth_", srgb("#4f4c36"), "wool", 512, allowed={"spine_02", "spine_03"},
               value_var=0.1, dirt=0.15, dirt_height=1.5)
    cover = lambda p, w: p.z < ctx.neck_z - 0.02 and not (ctx.is_arm(p) and ctx.arm_t(p) > 1.88)
    return parts, cover, bc.grade_skin(0.7, 0.75, 0.80, pale=0.15), bc.grade_hair((0.11, 0.09, 0.07))


def dress_mira(ctx):
    P = {"camicia": srgb("#e8e0cc"), "cotta": srgb("#3f5f95"), "band": srgb("#4a6a9c"), "apron": srgb("#cbbd9c"),
         "shoes": srgb("#4a3020"), "cross": srgb("#6b4a2c"), "hose": srgb("#d9cfb8")}
    parts = []
    g = lambda ob, role, col, kind, *a, **k: bc.garment(ctx, parts, ob, role, col, kind, *a, **k)
    # camicia: only a collar band that rises above the cotta's neckline (nothing else can show through)
    cm = mb.garment_upper(ctx, "cloth_camicia", 0.004, -0.018, 0.0, waist_overlap=0.0)
    mg.keep_verts(cm, lambda p, v: p.z > ctx.neck_z - 0.045 and not ctx.is_arm(p))
    g(cm, "cloth_", P["camicia"], "linen", 512, dirt=0)
    # cotta: high round neckline (just at the base of the neck), sleeves to the wrist
    ct = mb.garment_upper(ctx, "cloth_cotta", 0.009, -0.002, 1.96, waist_overlap=0.10, front_neck_drop=0.012)
    g(ct, "cloth_", P["cotta"], "wool", value_var=0.12)
    hem = ctx.ankle_z + 0.035
    g(mb.garment_skirt(ctx, "cloth_cotta_skirt", 0.011, hem, flare=0.20, folds=11, fold_amp=0.014, seed=3),
      "cloth_", P["cotta"], "wool", dirt=0.3, dirt_height=0.35, value_var=0.12)
    g(mb.garment_legs(ctx, "cloth_hose", 0.003, ctx.knee_z + 0.05), "cloth_", P["hose"], "linen")
    g(mb.shoes(ctx, "leather_shoes", 0.006, 0.035), "leather_", P["shoes"], "leather", 256, rough=0.6, dirt=0.4,
      dirt_height=0.1)
    ap = bc.apron(ctx, "apron", ctx.waist_z, ctx.knee_z - 0.12, 0.12, [ctx.body] + parts, clearance=0.008)
    mg.shade_smooth(ap)
    mg.assign(ap, mg.procedural_cloth(f"cloth_{CHAR}_apron", P["apron"], kind="linen", dirt=0.3, dirt_height=1.0))
    mg.uv_unwrap(ap); mg.bake_material(ap, CHAR, size=512)
    mg.solidify(ap, 0.003, 1.0); mg.apply_modifiers(ap)
    mg.transfer_weights(ap, ctx.weight_src, allowed={"pelvis", "spine_01", "thigh_l", "thigh_r"}, smooth_iters=6,
                        smooth_factor=0.7)
    mg.bind_to_armature(ap, ctx.arm); ap.name = f"{CHAR}_apron"; parts.append(ap)
    bl = mb.belt(ctx, "apron_tie", ctx.waist_z + 0.005, [ctx.body] + parts, width=0.016, thick=0.004)
    g(bl, "cloth_", P["apron"], "linen", 256, allowed={"pelvis", "spine_01"}, dirt=0)
    loc, nrm = mb.nearest_on([parts[1]], Vector((0.0, -0.2, ctx.shoulder_z - 0.10)))
    cr = mb.cloth_cross("keepsake", loc + nrm * 0.004, nrm, arm_len=0.022, width=0.008, thick=0.005)
    bc.prop_material(cr, f"cloth_{CHAR}_keepsake", P["cross"], "wood")
    mg.rigid_bind(cr, ctx.arm, "spine_03"); cr.name = f"{CHAR}_keepsake"; parts.append(cr)
    parts.append(veil(ctx, srgb("#ece4d0")))
    cover = lambda p, w: p.z < ctx.neck_z - 0.012 and not (ctx.is_arm(p) and ctx.arm_t(p) > 1.94)
    return parts, cover, bc.grade_skin(0.6, 0.9, 0.95), bc.grade_hair((0.13, 0.085, 0.055))


def veil(ctx, col):
    """A plain linen veil: covers the crown and the back of the head, falls to the shoulders behind; the face and
    a band of hair at the brow stay open. Built from the body's own head surface (offset), rigid to head/neck."""
    hw, crown, eye_z, cy = head_measure(ctx)
    hy = ctx.b["head"][0].y
    ob = mc.mesh_from_body_group(ctx.body, "body", "cloth_veil")
    hair_z = crown - 0.40 * (crown - ctx.head_z)   # the hairline: the veil's front edge sits on it
    front_edge = lambda p: hair_z - 0.35 * max(0.0, abs(p.x) - 0.03)   # dropping toward the ears
    mg.keep_verts(ob, lambda p, v: (not ctx.is_arm(p)) and (
        (p.z > ctx.head_z - 0.02 and (p.y > hy + 0.005 or p.z > front_edge(p))) or
        (p.y > hy + 0.02 and p.z > ctx.shoulder_z - 0.02 and abs(p.x) < 0.13)))
    mw = ob.matrix_world
    zs = [(mw @ v.co).z for v in ob.data.vertices]
    print("VEIL keep", len(zs), "z", round(min(zs), 3) if zs else None, round(max(zs), 3) if zs else None,
          "crown", round(crown, 3), "eye_z", round(eye_z, 3), "head_z", round(ctx.head_z, 3), "hy", round(hy, 3))
    mg.offset_along_normals(ob, lambda co: 0.022 if (mw @ co).z > eye_z else 0.014)
    mg.smooth_mesh(ob, 0.5, 4)
    mg.shade_smooth(ob)
    mg.recalc_normals_outside(ob)
    mg.assign(ob, mg.procedural_cloth(f"cloth_{CHAR}_veil", col, kind="linen", dirt=0.15, dirt_height=1.2))
    mg.uv_unwrap(ob); mg.bake_material(ob, CHAR, size=1024)
    mg.solidify(ob, 0.003, 1.0); mg.apply_modifiers(ob)
    mg.transfer_weights(ob, ctx.weight_src, allowed={"head", "neck_01", "spine_03"}, smooth_iters=4,
                        smooth_factor=0.6)
    mg.bind_to_armature(ob, ctx.arm)
    ob.name = f"{CHAR}_veil"
    print("VEIL verts", len(ob.data.vertices))
    return ob


def build():
    spec = SPECS[CHAR]
    arm, body = mb.build_body(spec)
    keys = [k.name for k in (body.data.shape_keys.key_blocks if body.data.shape_keys else [])]
    print("SHAPEKEYS", len(keys), [k for k in keys if any(s in k for s in ("nose", "chin", "cheek", "eye", "torso"))][:40])
    ctx = mb.Ctx(arm, body)
    ctx.weight_src = mb.weight_source(ctx)
    print("CTX", CHAR, "neck", ctx.neck_z, "waist", ctx.waist_z, "knee", ctx.knee_z, "height", ctx.height)
    parts, cover, skin_g, hair_g = {"corrado": dress_corrado, "remnant": dress_remnant, "mira": dress_mira}[CHAR](ctx)
    hair = mb.mpfb_part(spec["mpfb_parts"]["hair"].split(".")[0]) or mb.mpfb_part(".hair")
    if CHAR in ("corrado", "remnant"):   # cropped under the hat: drop the cards above the hat's band
        hat_z = min((p.matrix_world @ v.co).z for p in parts if p.name.endswith("kettle_hat") for v in p.data.vertices)
        mg.keep_verts(hair, lambda p, v: p.z < hat_z + 0.004 and p.y > ctx.b["head"][0].y - 0.035)   # no stray fringe
    if CHAR == "mira":
        vl = next(p for p in parts if p.name.endswith("_veil"))
        vz = min((vl.matrix_world @ v.co).z for v in vl.data.vertices)
        hy = ctx.b["head"][0].y
        mg.keep_verts(hair, lambda p, v: p.y > hy + 0.03 and p.z < vz + 0.02)   # only the braid below the veil
    mb.finalize_part(hair, "hair_", CHAR, tex=1024, grade=hair_g, alpha_clip=True, rename="hair", rough=0.75)
    if CHAR == "mira":
        bc.ribbon_on_braid(ctx, hair, parts, srgb("#6f84a8"))   # canon: a FADED blue ribbon (their mother's)
    brows = mb.mpfb_part("eyebrow"); mb.finalize_part(brows, "hair_", CHAR, tex=512, grade=hair_g, alpha_clip=True,
                                                      rename="eyebrows")
    lashes = mb.mpfb_part("eyelashes"); mb.finalize_part(lashes, "hair_", CHAR, tex=256, alpha_clip=True,
                                                         rename="eyelashes")
    extra = []
    for c in spec["mpfb_parts"].get("clothes", []):
        o = mb.mpfb_part(c.split(".")[0])
        if o:
            trim_beard(o, ctx.body, spec.get("beard_len", 0.007), min_z=ctx.neck_z - 0.01)
            mb.finalize_part(o, "hair_", CHAR, tex=1024, grade=hair_g, alpha_clip=True, rename="beard", rough=0.7)
            extra.append(o)
    eyes = mb.mpfb_part("high-poly"); mb.eye_material(eyes, CHAR, spec["eyes"])
    mb.finalize_body(ctx, cover, CHAR, skin_grade=skin_g, tex=2048)
    for o in list(bpy.data.objects):
        if o.type == 'MESH' and (o.name.startswith(spec["name"] + ".") or o.name == "_weight_src"):
            bpy.data.objects.remove(o, do_unlink=True)
    meshes = [ctx.body, hair, brows, lashes, eyes] + extra + parts
    os.makedirs(OUT_DIR, exist_ok=True)
    tris = mb.lods_and_export(CHAR, arm, meshes, OUT_DIR)
    mb.report(CHAR, arm, meshes, tris, OUT_DIR)


if __name__ == "__main__":
    build()
