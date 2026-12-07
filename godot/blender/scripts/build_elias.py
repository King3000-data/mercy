"""Elias, 16, pilgrim hero. Run:
blender -b --factory-startup --python godot/blender/scripts/build_elias.py [-- --no-render]
"""
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
from mathutils import Vector
import mercy_common as mc
import mercy_garments as mg
import mercy_build as mb

CHAR = "elias"
SPEC = {
    "name": "Elias",
    "age_years": 16,
    "height_m": 1.72,
    "phenotype": {"gender": 1.0, "muscle": 0.55, "weight": 0.38, "proportions": 0.6,
                  "height": 0.55, "cupsize": 0.5, "firmness": 0.5},
    "race": {"asian": 0.0, "caucasian": 0.92, "african": 0.08},
    "targets": {},
    "skin": "young_caucasian_male/young_caucasian_male.mhmat",
    "mpfb_parts": {"eyes": "high-poly.mhclo", "eyebrows": "eyebrow010.mhclo", "eyelashes": "eyelashes02.mhclo",
                   "hair": "culturalibre_hair_14.mhclo"},
}

# palette (linear-ish sRGB values picked from the brief; value-grouped, desaturated)
def srgb(h):
    h = h.lstrip("#")
    c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return tuple(((x + 0.055) / 1.055) ** 2.4 if x > 0.04045 else x / 12.92 for x in c)

PAL = {
    "shirt": srgb("#d8ccb0"), "tunic": srgb("#5b4636"), "belt": srgb("#4a3020"), "hose": srgb("#3a3029"),
    "garter": srgb("#5e3426"), "shoes": srgb("#3d2a1c"), "cloak": srgb("#4d4f47"), "lining": srgb("#3a3b35"),
    "lead": srgb("#8a8d90"), "cross": srgb("#9e1f24"), "walnut": srgb("#4b3424"),
}


def olive_grade(rgb):
    import numpy as np
    r, g, b = rgb[:, 0], rgb[:, 1], rgb[:, 2]
    out = np.stack([r * 1.0, g * 0.94, b * 0.82], axis=1)  # warmer, a touch olive, less pink
    lum = out.mean(axis=1, keepdims=True)
    out = lum + (out - lum) * 1.0
    return np.clip(out * 0.9, 0, 1)


def hair_grade(rgb):
    import numpy as np
    lum = rgb.mean(axis=1, keepdims=True)
    tgt = np.array([0.16, 0.10, 0.065])  # dark brown
    return np.clip(lum / max(float(lum.mean()), 1e-3) * tgt, 0, 1)


def build(render=True):
    arm, body = mb.build_body(SPEC)
    ctx = mb.Ctx(arm, body)
    ctx.weight_src = mb.weight_source(ctx)
    print("CTX", "neck", ctx.neck_z, "shoulder", ctx.shoulder_z, ctx.shoulder_w, "waist", ctx.waist_z,
          "knee", ctx.knee_z, "ankle", ctx.ankle_z, "height", ctx.height)

    parts = []
    # --- garments (inside -> out)
    shirt = mb.garment_upper(ctx, "cloth_shirt", 0.004, 0.035, 1.78, sleeve_only_from=1.34)
    tunic_up = mb.garment_upper(ctx, "cloth_tunic", 0.011, 0.045, 1.42, front_neck_drop=0.02)
    tunic_sk = mb.garment_skirt(ctx, "cloth_tunic_skirt", 0.013, ctx.knee_z - 0.02, flare=0.12, folds=9,
                                fold_amp=0.012, seed=5)
    hose = mb.garment_legs(ctx, "cloth_hose", 0.0035, ctx.waist_z - 0.02)
    shoe = mb.shoes(ctx, "leather_shoes", 0.007, 0.04)
    for ob, role, col, kind, size, kw in (
            (shirt, "cloth_", PAL["shirt"], "linen", 1024, {}),
            (tunic_up, "cloth_", PAL["tunic"], "wool", 1024, {}),
            (tunic_sk, "cloth_", PAL["tunic"], "wool", 1024, {"dirt": 0.35, "dirt_height": 0.7}),
            (hose, "cloth_", PAL["hose"], "wool", 1024, {"dirt": 0.4, "dirt_height": 0.35}),
            (shoe, "leather_", PAL["shoes"], "leather", 512, {"rough": 0.6, "dirt": 0.4, "dirt_height": 0.1}),
    ):
        ob.name = ob.name.replace(role, "") if ob.name.startswith(role) else ob.name
        parts.append(mb.finish_garment(ob, ctx, CHAR, role, col, kind, size, mat_kw=kw))

    surfaces = [p for p in parts]
    # garters below the knee (one ring per leg)
    for side in ("l", "r"):
        cx = ctx.b["calf_" + side][0].x * 0.85 + ctx.b["calf_" + side][1].x * 0.15
        cy = ctx.b["calf_" + side][0].y
        bvh = mg.body_bvh([parts[3]])
        pts, ups = mg.ring_at_height(bvh, ctx.knee_z - 0.08, cx=cx, cy=cy, n=24, clearance=0.002, rmax=0.12)
        gob = mg.sweep_band(pts, ups, 0.022, 0.004, f"garter_{side}", closed=True)
        parts.append(mb.finish_garment(gob, ctx, CHAR, "cloth_", PAL["garter"], "wool", 256,
                                       weights_allowed={"calf_" + side}))
    beltob = mb.belt(ctx, "belt", ctx.waist_z - 0.01, [parts[1], parts[2]], width=0.032, thick=0.006)
    parts.append(mb.finish_garment(beltob, ctx, CHAR, "leather_", PAL["belt"], "leather", 512,
                                   weights_allowed={"pelvis", "spine_01"}, mat_kw={"rough": 0.55, "dirt": 0}))

    # --- cloak + hood (cape role, separate parts like the Belmont's Curse pipeline)
    clothed = [ctx.body] + parts
    bvh_all = mg.body_bvh(clothed)
    cloak = mg.make_cape("cloak", bvh_all, ctx.neck_z - 0.005, ctx.shoulder_z, ctx.shoulder_w,
                         ctx.knee_z - 0.16, open_front_deg=50, lower_phi=100, hem_rx=0.36, hem_ry=0.27,
                         folds=9, fold_amp=0.028, clearance=0.014, seed=11)
    mg.uv_unwrap(cloak)
    mat = mg.procedural_cloth(f"cape_{CHAR}_cloak", PAL["cloak"], kind="wool", dirt=0.45, dirt_height=0.75,
                              value_var=0.18)
    mg.assign(cloak, mat)
    mg.bake_material(cloak, CHAR, size=2048)
    mg.solidify(cloak, 0.006, 1.0)
    mg.apply_modifiers(cloak)
    cape_bones = {"spine_01", "spine_02", "spine_03", "neck_01", "clavicle_l", "clavicle_r", "pelvis",
                  "upperarm_l", "upperarm_r"}
    mg.transfer_weights(cloak, ctx.weight_src, allowed=cape_bones, smooth_iters=4, smooth_factor=0.6)
    cape_lower_weights(cloak, ctx)
    mg.bind_to_armature(cloak, arm)
    cloak.name = f"{CHAR}_cloak"
    hood = mg.make_hood_down("hood", mg.body_bvh(clothed + [cloak]), ctx.neck_z + 0.01, clearance=0.018)
    mg.uv_unwrap(hood)
    mg.assign(hood, mg.procedural_cloth(f"cape_{CHAR}_hood", PAL["cloak"], kind="wool", value_var=0.18, dirt=0))
    mg.bake_material(hood, CHAR, size=1024)
    mg.solidify(hood, 0.006, 1.0); mg.apply_modifiers(hood)
    mg.transfer_weights(hood, ctx.weight_src, allowed={"neck_01", "spine_03", "clavicle_l", "clavicle_r"},
                        smooth_iters=3)
    mg.bind_to_armature(hood, arm)
    hood.name = f"{CHAR}_hood"

    # --- satchel strap (right shoulder -> left hip) + scrip bag
    a = Vector((-ctx.shoulder_w + 0.05, 0.0, ctx.shoulder_z + 0.01))
    b = Vector((ctx.shoulder_w - 0.02, -0.02, ctx.hip_z - 0.03))
    st = mb.strap(ctx, "satchel_strap", a, b, clothed, width=0.028, thick=0.004, clearance=0.004)
    parts.append(mb.finish_garment(st, ctx, CHAR, "leather_", PAL["belt"], "leather", 512,
                                   weights_allowed={"spine_01", "spine_02", "spine_03", "clavicle_r", "pelvis"},
                                   mat_kw={"rough": 0.55, "dirt": 0}))
    bag = mb.rounded_box("satchel", (0.06, 0.20, 0.17), (ctx.shoulder_w + 0.035, -0.01, ctx.hip_z - 0.10), 0.02)
    mb.conform_to(bag, clothed, 0.004)
    parts.append(mb.finish_garment(bag, ctx, CHAR, "leather_", PAL["belt"], "leather", 512,
                                   weights_allowed={"pelvis"}, mat_kw={"rough": 0.6, "dirt": 0.2,
                                                                       "dirt_height": 1.0}))
    # --- lead scallop on the cloak's left breast, red cloth cross (vow) on the right breast
    loc, nrm = mb.nearest_on([cloak], Vector((0.16, -0.25, ctx.shoulder_z - 0.15)))
    sc = mb.scallop("badge", loc + nrm * 0.003, nrm, size=0.03)
    mg.assign(sc, mg.procedural_cloth(f"metal_{CHAR}_badge", PAL["lead"], kind="lead", rough=0.45,
                                      metallic=0.8, dirt=0))
    mg.uv_unwrap(sc); mg.bake_material(sc, CHAR, size=256, roughness=True)
    mg.rigid_bind(sc, arm, "spine_03"); sc.name = f"{CHAR}_badge"
    loc, nrm = mb.nearest_on([cloak], Vector((-0.15, -0.25, ctx.shoulder_z - 0.14)))
    cr = mb.cloth_cross("vow_cross", loc + nrm * 0.0025, nrm, arm_len=0.05, width=0.016)
    mg.assign(cr, mg.procedural_cloth(f"cloth_{CHAR}_cross", PAL["cross"], kind="wool", dirt=0, value_var=0.08))
    mg.uv_unwrap(cr); mg.bake_material(cr, CHAR, size=256)
    mg.rigid_bind(cr, arm, "spine_03"); cr.name = f"{CHAR}_cross"
    parts += [cloak, hood, sc, cr]

    hair = mb.mpfb_part("culturalibre")
    mb.finalize_part(hair, "hair_", CHAR, tex=1024, grade=hair_grade, alpha_clip=True, rename="hair", rough=0.75)
    brows = mb.mpfb_part("eyebrow")
    mb.finalize_part(brows, "hair_", CHAR, tex=512, grade=hair_grade, alpha_clip=True, rename="eyebrows")
    lashes = mb.mpfb_part("eyelashes")
    mb.finalize_part(lashes, "hair_", CHAR, tex=256, alpha_clip=True, rename="eyelashes")
    eyes = mb.mpfb_part("high-poly")
    mb.eye_material(eyes, CHAR, "brown")
    mb.save_portrait_src(CHAR)
    # --- body: drop skin hidden under clothes, grade skin to olive
    def covered(p, w):
        if p.z > ctx.neck_z - 0.07:
            return False
        if ctx.is_arm(p) and ctx.arm_t(p) > 1.62:
            return False
        return True
    mb.finalize_body(ctx, covered, CHAR, skin_grade=olive_grade, tex=2048)
    for o in list(bpy.data.objects):
        if o.type == 'MESH' and (o.name.startswith(SPEC["name"] + ".") or o.name == "_weight_src"):
            bpy.data.objects.remove(o, do_unlink=True)
    meshes = [ctx.body, hair, brows, lashes, eyes] + parts
    out_dir = os.path.join(mc.CHAR_DIR, CHAR)
    os.makedirs(out_dir, exist_ok=True)
    tris = mb.lods_and_export(CHAR, arm, meshes, out_dir)
    mb.report(CHAR, arm, meshes, tris, out_dir)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(mc.BLEND_DIR, f"{CHAR}.blend"))
    if render:
        mc.setup_render()
        mc.add_studio_lights()
        mc.render_turnaround(CHAR, height=ctx.height)
        mc.render_closeup(CHAR, ctx.head_z + 0.08)
    return arm, meshes


def cape_lower_weights(cloak, ctx):
    """Below the shoulder blades the cloak follows the spine/pelvis, with a little thigh at the hem so it
    swings with the legs instead of being pierced by them."""
    vg = {g.name: g for g in cloak.vertex_groups}
    for n in ("pelvis", "spine_01", "spine_02", "spine_03", "thigh_l", "thigh_r"):
        if n not in vg:
            vg[n] = cloak.vertex_groups.new(name=n)
    z_top = ctx.shoulder_z - 0.12
    for v in cloak.data.vertices:
        p = cloak.matrix_world @ v.co
        if p.z >= z_top:
            continue
        for g in list(v.groups):
            cloak.vertex_groups[g.group].remove([v.index])
        t = max(0.0, min(1.0, (z_top - p.z) / (z_top - ctx.knee_z)))
        w_sp3 = max(0.0, 1 - t * 3)
        w_sp2 = max(0.0, 1 - abs(t - 0.25) * 4)
        w_sp1 = max(0.0, 1 - abs(t - 0.5) * 4)
        w_pel = max(0.0, min(1.0, (t - 0.4) * 2.5))
        front = max(0.0, -p.y) / 0.2
        w_th = max(0.0, (t - 0.55)) * 0.9 * (0.4 + 0.6 * min(1.0, front))
        side = "thigh_l" if p.x > 0 else "thigh_r"
        ws = {"spine_03": w_sp3, "spine_02": w_sp2, "spine_01": w_sp1, "pelvis": w_pel, side: w_th}
        s = sum(ws.values()) or 1
        for n, w in ws.items():
            if w > 0.001:
                vg[n].add([v.index], w / s, 'REPLACE')
    mg.finalize_weights(cloak)


if __name__ == "__main__":
    build(render="--no-render" not in sys.argv)
