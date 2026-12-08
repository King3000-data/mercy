"""Mira for the 1295 prologue demo: a 6-year-old child (canon decision 2026-12-08), built from scratch on the MPFB
age macro (real child anatomy: large head, short limbs, flat chest, no waist) - never a scaled-down adult.
Design source: docs/character-bible/mira/* + godot/assets/portraits/source/mira_9_gpt.png, translated to age 6:
madder-red ankle-length long-sleeved wool gown over a linen shift (high neck, no bare shoulders), plain brown belt
with a long hanging end, off-white linen kerchief over the head, long auburn plait with a faded blue ribbon,
small carved wooden cross on a cord, soft brown shoes. No apron.

    blender -b --factory-startup --python godot/blender/scripts/build_mira6.py -- mira --no-render

Writes the in-game assets/characters/mira/mira.glb (same path the levels load), via build_cast's pipeline.
"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
from mathutils import Vector
import build_cast as bc
import mercy_garments as mg
import mercy_build as mb
from build_elias import srgb

bc.CHAR = "mira"
bc.SPECS["mira"] = {
    "name": "Mira", "age_years": 6, "height_m": 1.12,
    "phenotype": {"gender": 0.0, "muscle": 0.4, "weight": 0.45, "proportions": 0.5, "height": 0.5},
    "race": {"asian": 0.0, "caucasian": 0.95, "african": 0.05},
    "targets": {},
    "skin": "toigo_light_skin_female_freckles/toigo_light_skin_female_freckles.mhmat",
    "mpfb_parts": {"eyes": "high-poly.mhclo", "eyebrows": "eyebrow010.mhclo", "eyelashes": "eyelashes01.mhclo",
                   "hair": "braid01.mhclo"},
}
bc.EYES["mira"] = "brown"
RIBBON = srgb("#6d7fa6")      # mother's faded blue ribbon (bible)


def kerchief(ctx, parts):
    """Loose off-white linen kerchief: a shell over the crown and the back of the head, standing clear of the hair.
    Built as a lat/long grid cast from the head centre onto the evaluated head surface (BVH), then lifted."""
    import math
    bvh = mg.body_bvh([ctx.body])
    top = ctx.height
    hc = Vector((0.0, 0.0, ctx.neck_z + 0.55 * (top - ctx.neck_z)))
    # true head centre: midway between the front and back surface at that height
    fr = bvh.ray_cast(hc, Vector((0, -1, 0)))[0]
    bk = bvh.ray_cast(hc, Vector((0, 1, 0)))[0]
    if fr and bk:
        hc.y = 0.5 * (fr.y + bk.y)
    rows = []
    NU, NV = 40, 14
    for j in range(NV + 1):
        el = math.radians(-40 + 130 * j / NV)          # from the nape up over the crown
        row = []
        for i in range(NU + 1):
            # front edge sits back from the hairline: ~+-95 deg at the ears, pulled to +-70 over the crown
            half = 95 - 25 * max(0.0, math.sin(el))
            az = math.radians(-half + 2 * half * i / NU)
            d = Vector((math.sin(az) * math.cos(el), math.cos(az) * math.cos(el), math.sin(el)))
            fold = 0.006 * (0.5 + 0.5 * math.sin(az * 9 + el * 2)) * (1 - j / NV)   # soft linen folds
            if el > math.radians(85):
                d = Vector((0, 0.15, 1)).normalized()
            hit = bvh.ray_cast(hc + d * 0.3, -d)[0]
            hit = hit if hit is not None and (hit - hc).length < 0.3 else hc + d * 0.08
            row.append(hit + d * (0.022 + fold + 0.010 * max(0.0, -math.sin(el))))   # clears the hair cards
        rows.append(row)
    # loose tail: two more rows hanging from the nape edge onto the upper back
    for extra in (1, 2):
        rows.insert(0, [p_ + Vector((0, 0.012 * extra, -0.035 * extra)) for p_ in rows[0]])
    k = mg.grid_mesh(rows, "kerchief")
    mg.recalc_normals_outside(k)
    mg.smooth_mesh(k, 0.5, 3)
    mg.shade_smooth(k)
    mg.assign(k, mg.procedural_cloth(f"cloth_{bc.CHAR}_kerchief", srgb("#d8c6a2"), kind="linen", dirt=0.15,
                                     dirt_height=1.0))
    mg.uv_unwrap(k)
    mg.bake_material(k, bc.CHAR, size=512)
    mg.solidify(k, 0.003, 1.0)
    mg.apply_modifiers(k)
    mg.rigid_bind(k, ctx.arm, "head")
    k.name = f"{bc.CHAR}_kerchief"
    parts.append(k)
    print("KERCHIEF verts", len(k.data.vertices), "centre", tuple(round(c, 3) for c in hc))


def from_body(ctx, name, offset, keep, sole=False):
    """A garment from the child's own skin surface (the tights helper is not fitted on the age-6 body)."""
    import mercy_common as mc
    ob = mc.mesh_from_body_group(ctx.body, "body", name)
    mg.keep_verts(ob, lambda p, v: keep(p))
    mg.offset_along_normals(ob, lambda co: offset)
    if sole:
        for v in ob.data.vertices:
            if v.co.z < 0.008:
                v.co.z = 0.0
    print("FROMBODY", name, len(ob.data.vertices))
    return ob


def body_section(ctx, z0, z1):
    """Centre and half-extents (x, y) of the child's torso between heights z0..z1 (T-pose: arms are not there)."""
    import numpy as np
    dg = bpy.context.evaluated_depsgraph_get()
    ev = ctx.body.evaluated_get(dg)
    me = ev.to_mesh()
    co = np.array([ctx.body.matrix_world @ v.co for v in me.vertices])
    ev.to_mesh_clear()
    band = co[(co[:, 2] > z0) & (co[:, 2] < z1) & (np.abs(co[:, 0]) < 0.25)]
    lo, hi = band.min(0), band.max(0)
    c = (lo + hi) / 2
    return Vector((c[0], c[1], 0)), (hi[0] - lo[0]) / 2, (hi[1] - lo[1]) / 2


def ellipse_ring(c, rx, ry, z, n):
    import math
    return [Vector((c.x + math.cos(2 * math.pi * i / n) * rx, c.y + math.sin(2 * math.pi * i / n) * ry, z))
            for i in range(n)]


def skirt_tube(ctx, name, hem):
    """Closed, centred skirt: an ellipse sized to the widest hip section, then a symmetric bell flare with soft folds
    to the hem. (Ray rings from the origin mis-centred on the child body and trailed the back.)"""
    import math
    top = ctx.waist_z + 0.03
    c, rx, ry = body_section(ctx, ctx.knee_z + 0.15, top)
    NR, NU = 14, 48
    rows = []
    for j in range(NR + 1):
        t = j / NR
        z = top - (top - hem) * t
        row = []
        for i in range(NU):
            th = 2 * math.pi * i / NU
            fl = 0.012 + 0.075 * t ** 1.3 + 0.008 * t * math.sin(9 * th + 1.3)
            row.append(Vector((c.x + math.cos(th) * (rx + fl), c.y + math.sin(th) * (ry + fl * 0.9), z)))
        rows.append(row[::-1])   # clockwise seen from above -> grid_mesh normals face OUT (were inside-out)
    ob = mg.grid_mesh(rows, name, closed_u=True)
    print("SKIRT centre", tuple(round(v, 3) for v in c), "rx", round(rx, 3), "ry", round(ry, 3))
    return ob


def hang_weights(ctx, ob, top, hem):
    """Long child's skirt: waist rows follow the pelvis, the hem mostly follows the ROOT (stays under her, never
    tilts with the pelvis) with a share of each thigh so stepping legs push it. Max 4 influences."""
    import math
    arm = ctx.arm if hasattr(ctx, "arm") else ob.find_armature()
    names = {b.name.lower(): b.name for b in arm.data.bones}
    root = names.get("root") or arm.data.bones[0].name
    pel, tl, tr = names["pelvis"], names["thigh_l"], names["thigh_r"]
    for g in list(ob.vertex_groups):
        ob.vertex_groups.remove(g)
    G = {n: ob.vertex_groups.new(name=n) for n in (pel, root, tl, tr)}
    for v in ob.data.vertices:
        co = ob.matrix_world @ v.co
        t = min(1.0, max(0.0, (top - co.z) / max(1e-4, top - hem))) ** 0.8
        side = 0.5 + 0.5 * math.tanh(co.x / 0.04)      # 1 = +x (left of a -Y-facing char)
        w = {pel: 1 - t, root: 0.62 * t, tl: 0.38 * t * side, tr: 0.38 * t * (1 - side)}
        for n, x in w.items():
            if x > 1e-4:
                G[n].add([v.index], x, "REPLACE")
    print("HANG weights", ob.name, "root", root)


def dress_mira6(ctx):
    P = {"shift": srgb("#e2d7bd"), "dress": srgb("#8a3324"), "belt": srgb("#6a4228"), "shoes": srgb("#5a3a24"),
         "cross": srgb("#7a5432")}
    parts = []
    # linen shift: shows at the neck and wrists only
    bc.garment(ctx, parts, mb.garment_upper(ctx, "cloth_shift", 0.003, 0.012, 1.97, sleeve_only_from=1.55), "cloth_",
               P["shift"], "linen")
    # madder-red gown: high round neck, long sleeves, straight child's body (no waist seam, no cinching)
    bc.garment(ctx, parts, mb.garment_upper(ctx, "cloth_dress", 0.009, 0.022, 1.90, waist_overlap=0.12), "cloth_",
               P["dress"], "wool", value_var=0.10)
    hem = ctx.ankle_z + 0.008     # ankle-length: no pale leg band under the hem
    # (the MPFB helper-skirt left an open side seam on the child body -> a see-through slot in side view)
    # pelvis-only base weights (+ the robe hem chains added later): thigh weights tilted the whole tube back and up
    # in Godot (the retargeted thigh rests differ from Blender's), which read as a trailing, see-through skirt
    bc.garment(ctx, parts, skirt_tube(ctx, "cloth_dress_lower", hem), "cloth_", P["dress"], "wool", dirt=0.25,
               dirt_height=0.3, value_var=0.10, solid=0.004, allowed={"pelvis", "spine_01"})
    hang_weights(ctx, parts[-1], ctx.waist_z + 0.03, hem)
    bc.garment(ctx, parts, from_body(ctx, "cloth_hose", 0.003, lambda p: ctx.ankle_z + 0.02 < p.z < ctx.knee_z + 0.04),
               "cloth_", srgb("#5b4636"), "wool")    # brown wool hose (cream read as white shoes in ortho)
    bc.garment(ctx, parts, from_body(ctx, "cloth_shoes", 0.007, lambda p: p.z < ctx.ankle_z + 0.035, sole=True),
               "cloth_", P["shoes"], "leather", 256, rough=0.6, dirt=0.3, dirt_height=0.1)
    # plain belt, sitting loose on the hips (a child's belt is not a waist cinch) + its long hanging end
    bz = ctx.waist_z - 0.03
    # child: the hanging arms are within the adult rlimit of the waist -> the ring wrapped the arms (belt bulge)
    c, rx, ry = body_section(ctx, bz - 0.03, bz + 0.03)
    pts = ellipse_ring(c, rx + 0.016, ry + 0.016, bz, 48)      # flat ring just over the dress
    ups = [(q - Vector((c.x, c.y, bz))).normalized() for q in pts]
    bl = mg.sweep_band(pts, ups, 0.018, 0.004, "belt", closed=True)
    bc.garment(ctx, parts, bl, "leather_", P["belt"], "leather", 256, allowed={"pelvis", "spine_01"}, dirt=0)
    end = mb.strap(ctx, "belt_end", Vector((0.035, -0.12, bz)), Vector((0.05, -0.15, bz - 0.20)), [ctx.body] + parts,
                   width=0.018, thick=0.004, n=16, clearance=0.008)
    bc.garment(ctx, parts, end, "leather_", P["belt"], "leather", 256, allowed={"pelvis"}, dirt=0)
    # small carved wooden cross on a cord (her father's keepsake), at the breastbone
    loc, nrm = mb.nearest_on([parts[1]], Vector((0.0, -0.2, ctx.shoulder_z - 0.07)))
    cr = mb.cloth_cross("keepsake", loc + nrm * 0.004, nrm, arm_len=0.016, width=0.006, thick=0.004)
    bc.prop_material(cr, f"cloth_{bc.CHAR}_keepsake", P["cross"], "wood")
    mg.rigid_bind(cr, ctx.arm, "spine_03")
    cr.name = f"{bc.CHAR}_keepsake"
    parts.append(cr)
    # kerchief(ctx, parts)   # read as a helmet at gameplay size; bible option "braids": bare auburn plait instead
    cover = lambda p, w: p.z < ctx.neck_z - 0.03 and not (ctx.is_arm(p) and ctx.arm_t(p) > 1.9)
    # auburn-red hair (bible: long wavy auburn-red)
    return parts, cover, bc.grade_skin(0.7, 0.95, 0.97), bc.grade_hair((0.46, 0.17, 0.07))


bc.dress_mira = dress_mira6


def paint_child_face(body):
    """Gentle painted face (bible: closed soft mouth, rosy cheeks). Paints the skin albedo through a 3D->UV position
    map of the front of the head: the parted MPFB lips/mouth interior become skin with a small closed rosy mouth line,
    plus soft cheek blush. Landmarks from the eye meshes."""
    import numpy as np
    eyes = [o for o in bpy.data.objects if o.type == "MESH" and o.name.endswith("_eyes")]
    ev = np.array([eyes[0].matrix_world @ v.co for v in eyes[0].data.vertices])
    ez, ey = float(np.median(ev[:, 2])), float(ev[:, 1].min())
    img = None
    for n in body.active_material.node_tree.nodes:
        if n.type == "TEX_IMAGE" and n.image and "base" in n.image.name:
            img = n.image
    if img is None:
        print("FACEPAINT no base image"); return
    W, H = img.size
    px = np.array(img.pixels[:], dtype=np.float32).reshape(H, W, 4)
    me = body.data
    uvl = me.uv_layers.active.data
    co = np.array([body.matrix_world @ v.co for v in me.vertices])
    mz = ez - 0.040                                    # mouth line (age-6 face: eye -> mouth ~4 cm)
    skin = None
    pos = np.zeros((H, W, 3), np.float32); hit = np.zeros((H, W), bool)
    me.calc_loop_triangles()
    for t in me.loop_triangles:
        P = co[list(t.vertices)]
        if P[:, 2].min() < ez - 0.075 or P[:, 2].max() > ez + 0.02 or P[:, 1].min() > ey + 0.06 or abs(P[:, 0]).min() > 0.06:
            continue
        U = np.array([uvl[l].uv[:] for l in t.loops]) * [W, H]
        x0, y0 = np.floor(U.min(0)).astype(int); x1, y1 = np.ceil(U.max(0)).astype(int)
        xs, ys = np.meshgrid(np.arange(x0, x1 + 1), np.arange(y0, y1 + 1))
        q = np.stack([xs + 0.5, ys + 0.5], -1).reshape(-1, 2)
        T = np.array([U[1] - U[0], U[2] - U[0]]).T
        if abs(np.linalg.det(T)) < 1e-9:
            continue
        b = np.linalg.solve(T, (q - U[0]).T).T
        w0 = 1 - b.sum(1); ok = (b[:, 0] >= -0.01) & (b[:, 1] >= -0.01) & (w0 >= -0.01)
        q = q[ok].astype(int); bb = b[ok]; w0 = w0[ok]
        q[:, 0] = np.clip(q[:, 0], 0, W - 1); q[:, 1] = np.clip(q[:, 1], 0, H - 1)
        pos[q[:, 1], q[:, 0]] = w0[:, None] * P[0] + bb[:, :1] * P[1] + bb[:, 1:] * P[2]
        hit[q[:, 1], q[:, 0]] = True
    X, Z = pos[..., 0], pos[..., 2]
    cheek_ref = hit & (np.abs(np.abs(X) - 0.026) < 0.006) & (np.abs(Z - (ez - 0.022)) < 0.006)
    skin = px[cheek_ref, :3].mean(0) if cheek_ref.any() else np.array([0.78, 0.58, 0.48])
    rgb = px[..., :3]
    # 1. cover the parted lips / mouth interior with skin
    lip = hit & ((X / 0.016) ** 2 + ((Z - mz) / 0.009) ** 2 < 1)
    soft = np.clip(1.15 - np.sqrt((X / 0.016) ** 2 + ((Z - mz) / 0.009) ** 2), 0, 1)
    rgb[lip] = rgb[lip] * (1 - soft[lip, None]) + skin * soft[lip, None]
    # 2. small closed mouth: soft rose lower lip + a thin warm line, corners turned up a touch
    curve = mz + 0.0022 * (X / 0.009) ** 2
    lowlip = hit & (np.abs(X) < 0.008) & (Z < curve) & (Z > curve - 0.0035)
    rgb[lowlip] = rgb[lowlip] * 0.55 + np.array([0.80, 0.47, 0.45]) * 0.45
    line = hit & (np.abs(X) < 0.009) & (np.abs(Z - curve) < 0.0007 + 0.0004 * (1 - np.abs(X) / 0.009))
    rgb[line] = np.array([0.55, 0.28, 0.26])
    # 3. rosy cheeks
    for sx in (-1, 1):
        g = np.exp(-(((X - sx * 0.027) ** 2 + (Z - (ez - 0.022)) ** 2) / (2 * 0.009 ** 2)))
        g = g * hit * 0.38
        rgb[:] = rgb * (1 - g[..., None]) + np.array([0.90, 0.50, 0.46]) * g[..., None]
    px[..., :3] = rgb
    img.pixels[:] = px.ravel()
    img.update()
    if img.packed_file or img.filepath:
        try:
            img.pack()
        except Exception as e:
            print("FACEPAINT pack", e)
    print("FACEPAINT eye_z", round(ez, 3), "mouth_z", round(mz, 3), "lip px", int(lip.sum()), "skin", skin.round(2))


_lae = bc.mb.lods_and_export


def close_mouth(body):
    """The MPFB child base has parted lips: the cavity rendered as a dark 'teeth' band under the cel shader.
    Seal it: every vertex in the mouth box that sits behind (or far in front of) a plane fitted to the surrounding
    face skin is moved onto that plane, so lips + cavity become one smooth closed surface for the painted mouth."""
    import numpy as np
    eyes = [o for o in bpy.data.objects if o.type == "MESH" and o.name.endswith("_eyes")]
    ev = np.array([eyes[0].matrix_world @ v.co for v in eyes[0].data.vertices])
    ez, ey = float(np.median(ev[:, 2])), float(ev[:, 1].min())
    mz = ez - 0.040
    if body.data.shape_keys:
        print("CLOSEMOUTH skipped: body has shape keys"); return
    mw = body.matrix_world; inv = mw.inverted()
    co = np.array([mw @ v.co for v in body.data.vertices])
    front = co[:, 1] < ey + 0.05
    # elliptical seal region with a soft falloff (a hard box edge left an inked crease ring under the cel shader)
    d = np.sqrt((co[:, 0] / 0.030) ** 2 + ((co[:, 2] - (mz - 0.002)) / 0.016) ** 2)
    box = front & (d < 1.0)
    ring = front & (d >= 1.0) & (d < 1.6)
    ring &= co[:, 1] < np.percentile(co[ring, 1], 60)          # outer skin only, not the cavity rim
    A = np.c_[co[ring, 0] ** 2, co[ring, 2], np.ones(ring.sum())]
    k, *_ = np.linalg.lstsq(A, co[ring, 1], rcond=None)
    env = k[0] * co[:, 0] ** 2 + k[1] * co[:, 2] + k[2]
    n = 0
    for i in np.nonzero(box)[0]:
        y = co[i, 1]
        tgt = min(max(y, env[i] - 0.0012), env[i] + 0.0003)    # lips may sit ~1 mm proud; cavity comes forward
        f = float(np.clip((1.0 - d[i]) / 0.35, 0, 1)); f = f * f * (3 - 2 * f)
        tgt = y + (tgt - y) * f
        if abs(tgt - y) > 1e-5:
            p = co[i].copy(); p[1] = tgt
            body.data.vertices[i].co = inv @ Vector(p.tolist()); n += 1
    body.data.update()
    print("CLOSEMOUTH moved", n, "of", int(box.sum()), "ring", int(ring.sum()))


def _lae_face(char, arm, meshes, out_dir, variant=""):
    for m in meshes:
        if m.name.endswith("_body"):
            close_mouth(m)
            paint_child_face(m)
    return _lae(char, arm, meshes, out_dir, variant)


bc.mb.lods_and_export = _lae_face
_rob = bc.ribbon_on_braid
bc.ribbon_on_braid = lambda ctx, hair, parts, color: _rob(ctx, hair, parts, RIBBON)

if __name__ == "__main__":
    bc.build(render="--no-render" not in sys.argv)
    print("MIRA6 DONE")
