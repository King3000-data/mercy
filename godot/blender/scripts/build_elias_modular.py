"""Elias, modular + moral-state build.

Runs on the portrait source (the finished Elias scene saved while the MPFB basemesh is still live):
  blender -b godot/blender/portrait_src/elias_portrait_src.blend --python godot/blender/scripts/build_elias_modular.py

Adds, on the SAME shared game_engine armature:
  * equipment modules: gambeson, mail haubergeon, mail coif, surcoat, armoured cloak/hood, gloves, boots,
    sword belt (tunic / armour fits) + scabbard + purse, paternoster cord, penitent's tunic + cord
  * moral-state parts: unkempt hair, stubble
  * face morph targets on body (+ brows/lashes/stubble follow): "fatigue", "hardness"
  * skin state mask in vertex colour COLOR_0: R ash cross, G scars, B under-eye shadow, A stubble shadow
  * weapon sockets (empties parented to bones): socket_hand_R, socket_hand_L, socket_back, socket_hip_L
Exports:
  godot/assets/characters/elias/elias_modular.glb  -- every module (toggle by mesh name, see elias_look.gd)
  godot/assets/characters/elias/elias.glb          -- default (light-path pilgrim) look only, same names
"""
import sys, os, math, re, json, importlib
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, bmesh
from mathutils import Vector, Matrix
import mercy_common as mc
import mercy_garments as mg
import mercy_build as mb
from build_elias import srgb, PAL, olive_grade, hair_grade, cape_lower_weights

CHAR = "elias"
HS = mc.enable_mpfb()
svc = lambda n: importlib.import_module(mc.MPFB + ".services." + n)
TS = svc("targetservice").TargetService
CS = svc("clothesservice").ClothesService
OS_ = svc("objectservice").ObjectService
AS = svc("assetservice").AssetService

# ------------------------------------------------------------------ scene
body = next(o for o in bpy.data.objects if o.type == 'MESH' and OS_.object_is_basemesh(o)
            and not o.name.startswith("_"))
arm = body.parent
ws = bpy.data.objects["_weight_src"]
ctx = mb.Ctx(arm, body)
ctx.weight_src = ws
P = lambda n: bpy.data.objects.get(f"{CHAR}_{n}")
existing = {o.name for o in bpy.data.objects if o.type == 'MESH' and o.name.startswith(CHAR + "_")}
print("EXISTING", sorted(existing))
for m in bpy.data.materials:  # drop Blender's ".001" so slot names are exactly <role><char>_<part>
    base = re.sub(r"\.\d{3}$", "", m.name)
    if base != m.name and base not in bpy.data.materials:
        m.name = base

COL = {
    "gambeson": srgb("#a8946e"), "mail": srgb("#7a7c80"), "surcoat": srgb("#8c8a82"),
    "glove": srgb("#4a3324"), "boot": srgb("#3b2819"), "swordbelt": srgb("#3a2618"),
    "scabbard": srgb("#2e2119"), "chape": srgb("#5c5d60"), "purse": srgb("#5a3c26"),
    "bead": srgb("#6e5236"), "cordp": srgb("#5e4a33"), "penitent": srgb("#7a6f5c"), "rope": srgb("#8b7b5a"),
}
new_parts = []


def finish(ob, role, col, kind, size=1024, allowed=None, smooth=0, solid=0.0, **kw):
    ob.name = ob.name[len(role):] if ob.name.startswith(role) else ob.name
    o = mb.finish_garment(ob, ctx, CHAR, role, col, kind, size, weights_allowed=allowed, smooth=smooth,
                          solid=solid, mat_kw=kw)
    new_parts.append(o)
    return o


def add_bump_pattern(mat, kind, scale, strength=0.6, darken=0.35):
    """Quilting channels (gambeson) or riveted rings (mail) layered onto a procedural material."""
    nt = mat.node_tree; N, L = nt.nodes, nt.links
    bsdf = next(n for n in N if n.type == 'BSDF_PRINCIPLED')
    bump = next(n for n in N if n.type == 'BUMP')
    tc = next(n for n in N if n.type == 'TEX_COORD')
    if kind == "quilt":
        tex = N.new("ShaderNodeTexWave"); tex.wave_type = 'BANDS'; tex.bands_direction = 'X'
        tex.wave_profile = 'SIN'; tex.inputs["Scale"].default_value = scale
        L.new(tc.outputs["Object"], tex.inputs["Vector"])
        h = N.new("ShaderNodeMath"); h.operation = 'POWER'; h.inputs[1].default_value = 0.35
        L.new(tex.outputs["Fac"], h.inputs[0])
        height = h.outputs[0]
    else:  # mail rings: a ring around every Voronoi seed
        vor = N.new("ShaderNodeTexVoronoi"); vor.inputs["Scale"].default_value = scale
        vor.inputs["Randomness"].default_value = 0.15
        L.new(tc.outputs["Object"], vor.inputs["Vector"])
        r1 = N.new("ShaderNodeMapRange"); r1.interpolation_type = 'SMOOTHSTEP'
        r1.inputs["From Min"].default_value = 0.22; r1.inputs["From Max"].default_value = 0.30
        r2 = N.new("ShaderNodeMapRange"); r2.interpolation_type = 'SMOOTHSTEP'
        r2.inputs["From Min"].default_value = 0.46; r2.inputs["From Max"].default_value = 0.38
        L.new(vor.outputs["Distance"], r1.inputs["Value"]); L.new(vor.outputs["Distance"], r2.inputs["Value"])
        mul = N.new("ShaderNodeMath"); mul.operation = 'MULTIPLY'
        L.new(r1.outputs[0], mul.inputs[0]); L.new(r2.outputs[0], mul.inputs[1])
        height = mul.outputs[0]
    L.new(height, bump.inputs["Height"])
    bump.inputs["Strength"].default_value = strength
    # darken the grooves in the base colour
    src = bsdf.inputs["Base Color"].links[0].from_socket
    mr = N.new("ShaderNodeMapRange")
    mr.inputs["To Min"].default_value = 1 - darken; mr.inputs["To Max"].default_value = 1.0
    L.new(height, mr.inputs["Value"])
    mx = N.new("ShaderNodeMix"); mx.data_type = 'RGBA'; mx.blend_type = 'MULTIPLY'
    mx.inputs[0].default_value = 1.0
    L.new(src, mx.inputs[6]); L.new(mr.outputs[0], mx.inputs[7])
    L.new(mx.outputs[2], bsdf.inputs["Base Color"])


def finish_patterned(ob, role, col, kind, pattern, scale, size=1024, metallic=0.0, allowed=None, **kw):
    ob.name = ob.name[len(role):] if ob.name.startswith(role) else ob.name
    if "coif" not in ob.name:
        print("QA relax_boundary", ob.name, mg.relax_boundary(ob))
    mg.shade_smooth(ob); mg.recalc_normals_outside(ob)
    mat = mg.procedural_cloth(f"{role}{CHAR}_{ob.name}", col, kind=kind, metallic=0.0, **kw)
    add_bump_pattern(mat, pattern, scale)
    mg.assign(ob, mat); mg.uv_unwrap(ob)
    fm = mg.bake_material(ob, CHAR, size=size)
    if metallic:
        for n in fm.node_tree.nodes:
            if n.type == 'BSDF_PRINCIPLED':
                n.inputs["Metallic"].default_value = metallic
    mg.transfer_weights(ob, ctx.weight_src, allowed=allowed)
    mg.bind_to_armature(ob, arm)
    ob.name = f"{CHAR}_{ob.name}"
    new_parts.append(ob)
    return ob


def body_shell(name, pred, offset_fn):
    ob = mc.mesh_from_body_group(body, "body", name)
    mg.keep_verts(ob, pred)
    mg.offset_along_normals(ob, offset_fn)
    return ob


# ------------------------------------------------------------------ 1. armour & equipment
# gambeson (aketon): quilted linen, standing collar, long sleeves, mid-thigh skirt
gb = mb.garment_upper(ctx, "cloth_gambeson", 0.020, 0.012, 1.96, waist_overlap=0.10)
mg.smooth_mesh(gb, 0.3, 1)
finish_patterned(gb, "cloth_", COL["gambeson"], "linen", "quilt", 32.0, dirt=0.15, dirt_height=0.5)
gbs = mb.garment_skirt(ctx, "cloth_gambeson_skirt", 0.024, ctx.knee_z + 0.10, flare=0.06, folds=8,
                       fold_amp=0.006, seed=13)
finish_patterned(gbs, "cloth_", COL["gambeson"], "linen", "quilt", 32.0, dirt=0.3, dirt_height=0.7)
# mail haubergeon over it: elbow-length sleeves, skirt shorter than the gambeson
ml = mb.garment_upper(ctx, "metal_mail", 0.032, 0.02, 1.30, waist_overlap=0.10)
mg.smooth_mesh(ml, 0.3, 1)
finish_patterned(ml, "metal_", COL["mail"], "metal", "rings", 150.0, size=2048, metallic=0.55, rough=0.45,
                 dirt=0.1, dirt_height=0.4)
mls = mb.garment_skirt(ctx, "metal_mail_skirt", 0.036, ctx.knee_z + 0.17, flare=0.05, folds=6, fold_amp=0.004,
                       seed=17)
finish_patterned(mls, "metal_", COL["mail"], "metal", "rings", 150.0, size=1024, metallic=0.55, rough=0.45,
                 dirt=0.15, dirt_height=0.6)

# mail coif: head + a short cape over the shoulders, face left open (hides scalp hair when worn)
eyes_ob = P("eyes")
ev = [eyes_ob.matrix_world @ v.co for v in eyes_ob.data.vertices]
eye_l = sum((p for p in ev if p.x > 0), Vector()) / max(1, len([p for p in ev if p.x > 0]))
eye_r = sum((p for p in ev if p.x <= 0), Vector()) / max(1, len([p for p in ev if p.x <= 0]))
eye_c = (eye_l + eye_r) / 2
hb = ctx.b["head"][0]
face_front_y = eye_c.y + 0.035  # anything in front of this plane, inside the face oval, stays bare


# coif hood: an icosphere shrink-wrapped over the head (covers ears smoothly, never follows face detail),
# face opening cut, then a short mail cape (pisane-like) over the shoulders from the cape generator.
head_c = Vector((0.0, hb.y + 0.01, eye_c.z + 0.01))
bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=5, radius=0.16, location=head_c)
cf = bpy.context.active_object; cf.name = "metal_coif"
cf.scale = (1.0, 1.15, 1.35); bpy.ops.object.transform_apply(scale=True)
sw = cf.modifiers.new("sw", 'SHRINKWRAP'); sw.target = ctx.body; sw.wrap_method = 'NEAREST_SURFACEPOINT'
sw.offset = 0.012
mg.apply_modifiers(cf)
mg.keep_verts(cf, lambda p, v: p.z > ctx.shoulder_z - 0.03 and math.hypot(p.x, p.y - hb.y) < 0.2 and not (
    p.y < eye_c.y + 0.045 and eye_c.z - 0.11 < p.z < eye_c.z + 0.035 and abs(p.x) < 0.062 * (1.0 if p.z > eye_c.z - 0.07 else 0.85)))
mg.smooth_mesh(cf, 0.5, 4, pin_boundary=False)
sw = cf.modifiers.new("sw", 'SHRINKWRAP'); sw.target = ctx.body; sw.wrap_method = 'NEAREST_SURFACEPOINT'
sw.wrap_mode = 'OUTSIDE_SURFACE'; sw.offset = 0.011
mg.apply_modifiers(cf)
# below the jaw the coif drapes over the gambeson / mail collar
for tgt in (P("gambeson"), P("mail")):
    sw = cf.modifiers.new("sw", 'SHRINKWRAP'); sw.target = tgt; sw.wrap_method = 'NEAREST_SURFACEPOINT'
    sw.wrap_mode = 'OUTSIDE_SURFACE'; sw.offset = 0.006
    mg.apply_modifiers(cf)
print("QA relax_boundary coif", mg.relax_boundary(cf))
mg.solidify(cf, 0.003, 1.0); mg.apply_modifiers(cf)      # BEFORE binding: apply_modifiers would drop the skin
finish_patterned(cf, "metal_", COL["mail"], "metal", "rings", 150.0, size=1024, metallic=0.55, rough=0.45,
                 dirt=0.0, allowed={"head", "neck_01", "spine_03", "clavicle_l", "clavicle_r"})

# surcoat: sleeveless, to the knee, undyed grey wool with the red vow cross on the breast (accent)
sc_up = mb.garment_upper(ctx, "cloth_surcoat", 0.046, 0.05, 0.08, waist_overlap=0.12, front_neck_drop=0.03)
finish(sc_up, "cloth_", COL["surcoat"], "wool", value_var=0.14, dirt=0.1, dirt_height=0.3)
sc_sk = mb.garment_skirt(ctx, "cloth_surcoat_skirt", 0.050, ctx.knee_z - 0.05, flare=0.16, folds=10,
                         fold_amp=0.016, seed=19)
finish(sc_sk, "cloth_", COL["surcoat"], "wool", value_var=0.14, dirt=0.35, dirt_height=0.7)
loc, nrm = mb.nearest_on([P("surcoat")], Vector((0.0, -0.3, ctx.shoulder_z - 0.17)))
scx = mb.cloth_cross("surcoat_cross", loc + nrm * 0.003, nrm, arm_len=0.10, width=0.03)
mg.assign(scx, mg.procedural_cloth(f"cloth_{CHAR}_surcoat_cross", PAL["cross"], kind="wool", dirt=0,
                                   value_var=0.08))
mg.uv_unwrap(scx); mg.bake_material(scx, CHAR, size=256)
mg.transfer_weights(scx, ctx.weight_src, allowed={"spine_02", "spine_03"}); mg.bind_to_armature(scx, arm)
scx.name = f"{CHAR}_surcoat_cross"; new_parts.append(scx)

# gloves (leather, short cuff) and boots (calf-high turnshoe boots)
gl = body_shell("leather_gloves", lambda p, v: ctx.is_arm(p) and ctx.arm_t(p) > 1.86, lambda co: 0.0035)
finish(gl, "leather_", COL["glove"], "leather", 512, rough=0.6, dirt=0.1, dirt_height=1.0)
bt = body_shell("leather_boots", lambda p, v: (not ctx.is_arm(p)) and p.z < ctx.knee_z - 0.09,
                lambda co: 0.009 + (0.004 if co.z < 0.02 else 0.0))
for v in bt.data.vertices:
    if v.co.z < 0.008:
        v.co.z = 0.0
finish(bt, "leather_", COL["boot"], "leather", 1024, rough=0.6, dirt=0.5, dirt_height=0.12)

# sword belt: one fitted over the tunic, one over gambeson+mail; scabbard + purse hang at the hips
tunic_layers = [P("tunic"), P("tunic_skirt")]
armour_layers = [P("mail"), P("mail_skirt"), P("gambeson_skirt")]
for nm, layers in (("swordbelt_tunic", tunic_layers), ("swordbelt_armour", armour_layers)):
    b = mb.belt(ctx, nm, ctx.hip_z + 0.015, layers, width=0.04, thick=0.006)
    finish(b, "leather_", COL["swordbelt"], "leather", 512, allowed={"pelvis", "spine_01"}, rough=0.55, dirt=0)
hip_x = ctx.shoulder_w - 0.02
scab_top = Vector((hip_x, -0.07, ctx.hip_z - 0.01))
tilt = Matrix.Rotation(math.radians(-24), 4, 'X') @ Matrix.Rotation(math.radians(8), 4, 'Y')
L_SC = 0.86
pts = [scab_top + (tilt @ Vector((0, 0, -L_SC * t))).to_3d() for t in [i / 12 for i in range(13)]]
sc = mg.tube_along(pts, [0.024 - 0.012 * (i / 12) ** 1.5 for i in range(13)], "scabbard", segs=10)
sc.scale = (1.0, 1.0, 1.0)
# flatten to a blade section (wide across the body side, thin front-back)
for v in sc.data.vertices:
    rel = v.co - scab_top
    v.co.x = scab_top.x + rel.x * 0.45
mg.assign(sc, mg.procedural_cloth(f"leather_{CHAR}_scabbard", COL["scabbard"], kind="leather", rough=0.5, dirt=0))
mg.uv_unwrap(sc); mg.bake_material(sc, CHAR, size=512)
mg.rigid_bind(sc, arm, "pelvis"); sc.name = f"{CHAR}_scabbard"; new_parts.append(sc)
pu = mb.rounded_box("purse", (0.035, 0.09, 0.11), (-(ctx.shoulder_w - 0.06), -0.12, ctx.hip_z - 0.06), 0.012)
mb.conform_to(pu, [ctx.body] + armour_layers + tunic_layers, 0.004)
mg.assign(pu, mg.procedural_cloth(f"leather_{CHAR}_purse", COL["purse"], kind="leather", rough=0.6, dirt=0.1))
mg.uv_unwrap(pu); mg.bake_material(pu, CHAR, size=256)
mg.rigid_bind(pu, arm, "pelvis"); pu.name = f"{CHAR}_purse"; new_parts.append(pu)

# paternoster: a short cord of wooden beads hanging from the belt at the right front (light path)
bvh_t = mg.body_bvh([ctx.body] + tunic_layers)
start = Vector((-0.07, -0.16, ctx.waist_z - 0.02))
curve = []
for i in range(21):
    t = i / 20
    curve.append(start + Vector((-0.05 * t, 0.0, -0.20 * math.sin(math.pi * t * 0.5) - 0.02 * t)))
curve = mg.push_out(curve, bvh_t, 0.012, iters=4)
cord = mg.tube_along(curve, [0.0018] * len(curve), "paternoster_cord", segs=6)
beads = []
for i, p in enumerate(curve[2:-1:2]):
    bpy.ops.mesh.primitive_uv_sphere_add(radius=0.0065 if i != 4 else 0.009, segments=10, ring_count=6, location=p)
    beads.append(bpy.context.active_object)
bpy.ops.mesh.primitive_cone_add(vertices=8, radius1=0.008, radius2=0.002, depth=0.035,
                                location=curve[-1] + Vector((0, 0, -0.018)))
beads.append(bpy.context.active_object)
bpy.ops.object.select_all(action='DESELECT')
for o in beads + [cord]:
    o.select_set(True)
bpy.context.view_layer.objects.active = cord
bpy.ops.object.join()
mg.shade_smooth(cord)
mg.assign(cord, mg.procedural_cloth(f"cloth_{CHAR}_paternoster", COL["bead"], kind="wood", rough=0.5, dirt=0))
mg.uv_unwrap(cord); mg.bake_material(cord, CHAR, size=256)
mg.rigid_bind(cord, arm, "pelvis"); cord.name = f"{CHAR}_paternoster"; new_parts.append(cord)

# penitent's tunic: undyed sackcloth, ankle length, long sleeves, rope cincture
pt = mb.garment_upper(ctx, "cloth_penitent_tunic", 0.012, 0.03, 1.86, waist_overlap=0.10)
finish(pt, "cloth_", COL["penitent"], "wool", value_var=0.2, dirt=0.15, dirt_height=0.4)
ps = mb.garment_skirt(ctx, "cloth_penitent_skirt", 0.014, ctx.ankle_z + 0.04, flare=0.14, folds=11,
                      fold_amp=0.014, seed=23)
finish(ps, "cloth_", COL["penitent"], "wool", value_var=0.2, dirt=0.4, dirt_height=0.4)
rp = mb.belt(ctx, "penitent_cord", ctx.waist_z - 0.01, [P("penitent_tunic"), P("penitent_skirt")],
             width=0.013, thick=0.010)
finish(rp, "cloth_", COL["rope"], "linen", 256, allowed={"pelvis", "spine_01"}, dirt=0)

# armoured cloak + hood: same generator, refitted over gambeson+mail; UVs/material reused from the cloak
clothed_arm = [ctx.body, P("gambeson"), P("gambeson_skirt"), P("mail"), P("mail_skirt"), P("coif")]
bvh_a = mg.body_bvh(clothed_arm)
ck = mg.make_cape("cloak_armoured", bvh_a, ctx.neck_z - 0.005, ctx.shoulder_z + 0.02, ctx.shoulder_w + 0.03,
                  ctx.knee_z - 0.16, open_front_deg=50, lower_phi=100, hem_rx=0.40, hem_ry=0.31, folds=9,
                  fold_amp=0.028, clearance=0.016, seed=11)
mg.uv_unwrap(ck)
mg.solidify(ck, 0.006, 1.0); mg.apply_modifiers(ck)
old = P("cloak")
if len(old.data.loops) == len(ck.data.loops):
    ck.data.uv_layers.active.data.foreach_set(
        "uv", [c for l in old.data.uv_layers.active.data for c in l.uv])
    mg.assign(ck, old.active_material)
    print("CLOAK_ARMOURED reused cloak UV+material")
else:
    print("CLOAK_ARMOURED rebake", len(old.data.loops), len(ck.data.loops))
    ck.data.materials.clear()
    mg.assign(ck, mg.procedural_cloth(f"cape_{CHAR}_cloak_armoured", PAL["cloak"], kind="wool", dirt=0.45,
                                      dirt_height=0.75, value_var=0.18))
    mg.bake_material(ck, CHAR, size=2048)
mg.transfer_weights(ck, ctx.weight_src, allowed={"spine_01", "spine_02", "spine_03", "neck_01", "clavicle_l",
                                                 "clavicle_r", "pelvis", "upperarm_l", "upperarm_r"},
                    smooth_iters=4, smooth_factor=0.6)
cape_lower_weights(ck, ctx)
mg.bind_to_armature(ck, arm); ck.name = f"{CHAR}_cloak_armoured"; new_parts.append(ck)

# ------------------------------------------------------------------ 2. moral-state MPFB parts
def add_asset(fragment, subdir, asset_type):
    p = AS.find_asset_absolute_path(fragment, subdir)
    if not p:
        print("MISSING ASSET", fragment); return None
    return HS.add_mhclo_asset(p, body, asset_type=asset_type, subdiv_levels=0, material_type="MAKESKIN")


def dark_hair_grade(rgb):
    import numpy as np
    return np.clip(hair_grade(rgb) * 0.85, 0, 1)


hair_unkempt = add_asset("cortu_short_messy_hair.mhclo", "hair", "Hair")
if hair_unkempt:
    mb.finalize_part(hair_unkempt, "hair_", CHAR, tex=1024, grade=dark_hair_grade, alpha_clip=True,
                     rename="hair_unkempt", rough=0.8)
stubble = add_asset("elvs_scruffy_beard1.mhclo", "clothes", "Clothes")
if stubble:
    mb.finalize_part(stubble, "hair_", CHAR, tex=512, grade=dark_hair_grade, alpha_clip=True, rename="stubble",
                     rough=0.8)
    # stubble, not a beard: pull every card point 70% of the way back to the skin (weeks, not years)
    bvh_s = mg.body_bvh([body])
    mws = stubble.matrix_world; inv = mws.inverted()
    for v in stubble.data.vertices:
        w = mws @ v.co
        loc, nrm, i, d = bvh_s.find_nearest(w)
        if loc is not None:
            v.co = inv @ (loc + (w - loc) * 0.3 + nrm * 0.0008)

# ------------------------------------------------------------------ 3. face morphs (fatigue / hardness)
units_dir = os.path.join(os.path.dirname(importlib.import_module(mc.MPFB).__file__), "data", "targets",
                         "expression", "units", "caucasian")
MORPHS = {
    # tired, sunken: heavy upper lids, inner brows lifted a little, mouth corners down, cheeks slack
    "fatigue": {"eye-slit": 0.55, "eyebrows-inner-up": 0.35, "mouth-depression": 0.35, "neck-platysma": 0.1},
    # hardened: brows down/in, lids narrowed, lips pressed, nostrils tight
    "hardness": {"eyebrows-down": 0.75, "eye-slit": 0.3, "mouth-compression": 0.6, "nose-compression": 0.25},
}
SIDED = ("eyebrows-inner-up", "eyebrows-up", "eyebrows-down", "eye-slit", "eye-closure", "nose-elevation")


def unit_files(n):
    if n in SIDED:
        a, b = n.split("-", 1)
        return [f"{a}-left-{b}", f"{a}-right-{b}"]
    return [n]


keymap = {}
for units in MORPHS.values():
    for u in units:
        for f in unit_files(u):
            if f not in keymap:
                p = os.path.join(units_dir, f + ".target.gz")
                if os.path.exists(p):
                    keymap[f] = TS.load_target(body, p, weight=0.0).name
                else:
                    print("MISSING UNIT", f)
followers = [o for o in (P("eyebrows"), P("eyelashes"), stubble) if o]


def body_mix():
    keys = body.data.shape_keys.key_blocks
    basis = keys[0]
    co = [v.co.copy() for v in basis.data]
    for kb in keys[1:]:
        if kb.value == 0.0 or kb.mute:
            continue
        rel = kb.relative_key
        for i, d in enumerate(kb.data):
            co[i] += (d.co - rel.data[i].co) * kb.value
    return co


def set_units(units):
    for n in keymap.values():
        body.data.shape_keys.key_blocks[n].value = 0.0
    for u, w in units.items():
        for f in unit_files(u):
            if f in keymap:
                body.data.shape_keys.key_blocks[keymap[f]].value = w
    bpy.context.view_layer.update()
    for o in followers:
        try:
            CS.fit_clothes_to_human(o, body, set_parent=False)
        except Exception as e:
            print("refit failed", o.name, e)


set_units({})
ref_body = body_mix()
ref_f = {o.name: [v.co.copy() for v in o.data.vertices] for o in followers}
deltas_body, deltas_f = {}, {}
for m, units in MORPHS.items():
    set_units(units)
    mix = body_mix()
    deltas_body[m] = [a - b for a, b in zip(mix, ref_body)]
    deltas_f[m] = {o.name: [v.co - r for v, r in zip(o.data.vertices, ref_f[o.name])] for o in followers}
    print("MORPH", m, "max body delta", max(d.length for d in deltas_body[m]))
set_units({})
for n in keymap.values():
    body.shape_key_remove(body.data.shape_keys.key_blocks[n])

# keep original vertex ids through the skin clean-up
oid = body.data.attributes.new("oidx", 'INT', 'POINT')
oid.data.foreach_set("value", list(range(len(body.data.vertices))))

# ------------------------------------------------------------------ 4. body finalize (same as build_elias)
def covered(p, w):
    if p.z > ctx.neck_z - 0.07:
        return False
    if ctx.is_arm(p) and ctx.arm_t(p) > 1.62:
        return False
    return True


mb.finalize_body(ctx, covered, CHAR, skin_grade=olive_grade, tex=2048)
ids = [0] * len(body.data.vertices)
body.data.attributes["oidx"].data.foreach_get("value", ids)
body.data.attributes.remove(body.data.attributes["oidx"])
body.shape_key_add(name="Basis", from_mix=False)
for m in MORPHS:
    kb = body.shape_key_add(name=m, from_mix=False)
    for i, v in enumerate(body.data.vertices):
        kb.data[i].co = v.co + deltas_body[m][ids[i]]
for o in followers:
    o.shape_key_add(name="Basis", from_mix=False)
    for m in MORPHS:
        kb = o.shape_key_add(name=m, from_mix=False)
        for i, v in enumerate(o.data.vertices):
            kb.data[i].co = v.co + deltas_f[m][o.name][i]

# ------------------------------------------------------------------ 5. skin state mask -> COLOR_0
mw = body.matrix_world
bvh_b = mg.body_bvh([body])


def on_skin(p):
    loc, n, i, d = bvh_b.find_nearest(p)
    return loc


def seg_dist(p, a, b):
    ab = b - a
    t = max(0.0, min(1.0, (p - a).dot(ab) / ab.length_squared))
    return (p - (a + ab * t)).length


def soft(d, r):
    return max(0.0, min(1.0, 1.0 - d / r)) ** 0.8


fore = on_skin(Vector((eye_c.x, eye_c.y - 0.05, eye_c.z + 0.045)))
ash = [(on_skin(fore + Vector((0, 0, 0.016))), on_skin(fore + Vector((0, 0, -0.014)))),
       (on_skin(fore + Vector((-0.012, 0, 0.004))), on_skin(fore + Vector((0.012, 0, 0.004))))]
hand_r = ctx.b["hand_r"]
scars = [(on_skin(eye_l + Vector((0.012, -0.04, 0.032))), on_skin(eye_l + Vector((0.019, -0.04, 0.012)))),
         (on_skin(eye_r + Vector((-0.018, -0.04, -0.03))), on_skin(eye_r + Vector((-0.036, -0.03, -0.045)))),
         (on_skin(hand_r[0].lerp(hand_r[1], 0.3) + Vector((0.0, 0.0, 0.03))),
          on_skin(hand_r[0].lerp(hand_r[1], 0.8) + Vector((0.01, 0.0, 0.03))))]
mouth_z = eye_c.z - 0.072
nose_z = eye_c.z - 0.045
chin_z = eye_c.z - 0.118
attr = body.data.color_attributes.new("state", 'FLOAT_COLOR', 'POINT')
for i, v in enumerate(body.data.vertices):
    p = mw @ v.co
    r = max(soft(seg_dist(p, a, b), 0.0055) for a, b in ash)
    g = max(soft(seg_dist(p, a, b), 0.0028) for a, b in scars)
    bsh = 0.0
    for e in (eye_l, eye_r):
        q = p - (e + Vector((0, -0.004, -0.017)))
        dd = math.sqrt((q.x / 0.019) ** 2 + (q.y / 0.03) ** 2 + (q.z / 0.011) ** 2)
        bsh = max(bsh, max(0.0, 1 - dd) ** 0.7 if p.y < e.y + 0.01 else 0.0)
    a = 0.0
    if chin_z - 0.035 < p.z < nose_z - 0.004 and p.y < hb.y - 0.01:
        lip = abs(p.z - mouth_z) < 0.009 and abs(p.x) < 0.026 and p.y < eye_c.y - 0.01
        top = min(1.0, (nose_z - 0.004 - p.z) / 0.01)
        bottom = min(1.0, (p.z - (chin_z - 0.035)) / 0.025)
        a = 0.0 if lip else max(0.0, min(top, bottom))
    attr.data[i].color = (r, g, bsh, a)
body.data.color_attributes.active_color = attr
try:
    body.data.color_attributes.render_color_index = body.data.color_attributes.find("state")
except Exception:
    pass

# ------------------------------------------------------------------ 6. weapon sockets
def socket(name, bone, loc, rot=Matrix()):
    e = bpy.data.objects.new(name, None)
    e.empty_display_type = 'ARROWS'; e.empty_display_size = 0.08
    mg.link(e)
    e.parent = arm; e.parent_type = 'BONE'; e.parent_bone = bone
    e.matrix_world = Matrix.Translation(loc) @ rot.to_4x4()
    return e


def bone_rot(bone):
    return (arm.matrix_world @ arm.data.bones[bone].matrix_local).to_3x3().normalized()


bpy.context.view_layer.update()
sockets = []
for side, nm in (("r", "socket_hand_R"), ("l", "socket_hand_L")):
    h, t = ctx.b["hand_" + side]
    idx = ctx.b["index_01_" + side][0]; pk = ctx.b["pinky_01_" + side][0]; mid = ctx.b["middle_01_" + side][0]
    fingers = (mid - h).normalized()
    grip = (idx - pk).normalized()              # pinky -> index: the blade leaves the fist this way
    grip = (grip - fingers * grip.dot(fingers)).normalized()
    palm = fingers.cross(grip).normalized()
    if palm.dot(Vector((-1.0 if side == "l" else 1.0, 0, 0))) < 0:   # palm faces the body midline
        palm = -palm
    rot = Matrix((grip.cross(palm), grip, palm)).transposed()  # right-handed X = Y x Z
    fist = mid + fingers * 0.035 + palm * 0.02
    sockets.append(socket(nm, "hand_" + side, fist, rot))
sp = ctx.b["spine_03"][0]
sockets.append(socket("socket_back", "spine_03", Vector((0.0, sp.y + 0.17, sp.z - 0.05)),
                      Matrix.Rotation(math.radians(30), 3, 'Y')))
sockets.append(socket("socket_hip_L", "pelvis", scab_top + Vector((0, 0, 0.02)), tilt.to_3x3()))

HUMANOID = {"hand_r": "RightHand", "hand_l": "LeftHand", "spine_03": "UpperChest", "pelvis": "Hips"}
C = Matrix(((1, 0, 0, 0), (0, 0, 1, 0), (0, -1, 0, 0), (0, 0, 0, 1)))  # Blender Z-up -> glTF Y-up
sock_json = {}
for e in sockets:
    m = C @ e.matrix_world @ C.inverted()
    sock_json[e.name[len("socket_"):]] = {"bone": HUMANOID[e.parent_bone], "source_bone": e.parent_bone,
                                         "basis": [[m[r][c] for r in range(3)] for c in range(3)],
                                         "origin": [m[0][3], m[1][3], m[2][3]]}
json.dump(sock_json, open(os.path.join(mc.CHAR_DIR, CHAR, f"{CHAR}_sockets.json"), "w"), indent=1)

# ------------------------------------------------------------------ 7. export
for o in list(bpy.data.objects):
    if o.type == 'MESH' and (o.name.startswith("Elias.") or o.name == "_weight_src"):
        bpy.data.objects.remove(o, do_unlink=True)
all_meshes = sorted([o for o in bpy.data.objects if o.type == 'MESH' and o.name.startswith(CHAR + "_")],
                    key=lambda o: o.name)
for o in all_meshes:  # material slot names stay exact
    for m in o.data.materials:
        if m:
            base = re.sub(r"\.\d{3}$", "", m.name)
            if base != m.name and base not in bpy.data.materials:
                m.name = base
# ---- QA: skirt weights everywhere, then pre-culled variants for every stacked combination
mb.qa_fix_layers(CHAR, ctx, all_meshes, cull=False)
mb.add_cloth_rig(CHAR, ctx, arm, all_meshes)   # cloak_* and robe_* bones + elias_cloth.json


def culled_copy(src_name, suffix, outer_names):
    src = P(src_name)
    if src is None:
        return None
    dup = src.copy(); dup.data = src.data.copy(); mg.link(dup)
    dup.name = f"{CHAR}_{src_name}_{suffix}"
    outs = [P(n) for n in outer_names if P(n)]
    print("QA cull", dup.name, "->", mb.cull_covered(dup, outs), "faces")
    return dup


VARIANTS = [("gambeson", "mailed", ["mail", "mail_skirt"]), ("gambeson_skirt", "mailed", ["mail", "mail_skirt"]),
            ("gambeson", "surcoated", ["surcoat", "surcoat_skirt"]),
            ("gambeson_skirt", "surcoated", ["surcoat", "surcoat_skirt"]),
            ("mail", "surcoated", ["surcoat", "surcoat_skirt"]), ("mail_skirt", "surcoated", ["surcoat", "surcoat_skirt"]),
            ("tunic", "surcoated", ["surcoat", "surcoat_skirt"]), ("tunic_skirt", "surcoated", ["surcoat", "surcoat_skirt"]),
            ("shirt", "tunic", ["tunic"])]
for src_name, suf, outs in VARIANTS:
    d = culled_copy(src_name, suf, outs)
    if d:
        all_meshes.append(d)
# the default shirt is always under the tunic: cull it in place
mb.cull_covered(P("shirt"), [P("tunic")])
all_meshes = [o for o in all_meshes if o.name != f"{CHAR}_shirt_tunic"]
out_dir = os.path.join(mc.CHAR_DIR, CHAR)
mg.export_glb(os.path.join(out_dir, f"{CHAR}_modular.glb"), arm, all_meshes, morph=True,
              vertex_color=True)
DEFAULT = ["body", "eyes", "eyebrows", "eyelashes", "hair", "shirt", "tunic", "tunic_skirt", "hose", "garter_l",
           "garter_r", "shoes", "belt", "satchel_strap", "satchel", "cloak", "hood", "badge", "cross",
           "paternoster"]
default_meshes = [P(n) for n in DEFAULT if P(n)]
mg.export_glb(os.path.join(out_dir, f"{CHAR}.glb"), arm, default_meshes, morph=True,
              vertex_color=True)
rep = {"character": CHAR, "meshes": {o.name: {"material": o.active_material.name if o.active_material else None,
                                              "tris": mg.tri_count(o),
                                              "morphs": [k.name for k in o.data.shape_keys.key_blocks[1:]]
                                              if o.data.shape_keys else []} for o in all_meshes},
       "sockets": {s.name: s.parent_bone for s in sockets}, "default": [o.name for o in default_meshes],
       "tris_all": sum(mg.tri_count(o) for o in all_meshes), "tris_default": sum(mg.tri_count(o) for o in default_meshes),
       "height_m": round(max((o.matrix_world @ v.co).z for o in default_meshes for v in o.data.vertices), 3),
       "bones": [b.name for b in arm.data.bones], "tris": {"LOD0": sum(mg.tri_count(o) for o in default_meshes)}}
json.dump(rep, open(os.path.join(out_dir, f"{CHAR}_modular_report.json"), "w"), indent=1)
json.dump(rep, open(os.path.join(out_dir, f"{CHAR}_report.json"), "w"), indent=1)
print("MODULAR_REPORT", rep["tris_all"], rep["tris_default"], len(all_meshes), "meshes")
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(mc.BLEND_DIR, f"{CHAR}_modular.blend"))
