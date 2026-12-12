"""Cloth-sim garments for Elias v3 (skirt of the tunic, cloak, hood), simulated in the display pose
against a collision proxy of the posed body + already-built garments, then frozen and bound to the
rig (weights by formula, mesh converted to rest space with garments_v3.unpose).

Usage (inside Blender): PIECE='skirt'|'cloak'|'hood'; MODE='setup'|'step'|'freeze'; N=frames.
"""
import bpy, bmesh, math
from mathutils import Vector
from mathutils.bvhtree import BVHTree

HERE = r"C:/Projects/Personal/Games/mercy/godot/blender/elias_ref/"
G = {}
exec(open(HERE + "garments_v3.py").read().split('STEP = globals().get("STEP", "all")')[0], G)
SC = bpy.context.scene
ARM = bpy.data.objects["Elias"]

PIECE = globals().get("PIECE", "skirt")
MODE = globals().get("MODE", "setup")

COLLIDERS = {
    "skirt": ["elias_body_v3", "elias_tunic_v3", "elias_boots_v3"],
    "cloak": ["elias_body_v3", "elias_tunic_v3", "elias_skirt_v3", "elias_belt_v3", "elias_cuff_l_v3",
              "elias_cuff_r_v3", "elias_bracer_v3"],
    "hood": ["elias_body_v3", "elias_tunic_v3", "elias_cloak_v4"],
}
EXCLUDE = {  # body parts left out of collision per piece
    "skirt": ("hand", "thumb", "index", "middle", "ring", "pinky", "lowerarm"),
    "cloak": ("hand", "thumb", "index", "middle", "ring", "pinky", "lowerarm"),
    "hood": (),
}


def proxy():
    old = bpy.data.objects.get("COL_v3")
    if old:
        bpy.data.objects.remove(old, do_unlink=True)
    dg = bpy.context.evaluated_depsgraph_get()
    bm = bmesh.new()
    for n in COLLIDERS[PIECE]:
        o = bpy.data.objects.get(n)
        if not o:
            continue
        tmp = bmesh.new()
        tmp.from_object(o, dg)
        tmp.transform(o.matrix_world)
        if n == "elias_body_v3" and EXCLUDE[PIECE]:
            names = {g.index: g.name for g in o.vertex_groups}
            tmp.verts.ensure_lookup_table()
            dead = [tmp.verts[v.index] for v in o.data.vertices
                    if sum(e.weight for e in v.groups if any(k in names[e.group] for k in EXCLUDE[PIECE])) > 0.3]
            bmesh.ops.delete(tmp, geom=dead, context="VERTS")
        if PIECE == "skirt" and n == "elias_body_v3":
            dead = [v for v in tmp.verts if v.co.z > 1.06]
            bmesh.ops.delete(tmp, geom=dead, context="VERTS")
        me = bpy.data.meshes.new("t")
        tmp.to_mesh(me)
        tmp.free()
        bm.from_mesh(me)
        bpy.data.meshes.remove(me)
    me = bpy.data.meshes.new("COL_v3")
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new("COL_v3", me)
    SC.collection.objects.link(ob)
    ob.modifiers.new("Collision", "COLLISION")
    ob.collision.thickness_outer = 0.006
    ob.collision.cloth_friction = 5.0
    ob.display_type = "WIRE"
    ob.hide_render = True
    ob.hide_set(True)
    print("proxy", len(me.polygons))
    return ob


def collider_bvh(names):
    dg = bpy.context.evaluated_depsgraph_get()
    bm = bmesh.new()
    for n in names:
        o = bpy.data.objects.get(n)
        if not o:
            continue
        tmp = bmesh.new()
        tmp.from_object(o, dg)
        tmp.transform(o.matrix_world)
        me = bpy.data.meshes.new("t")
        tmp.to_mesh(me)
        tmp.free()
        bm.from_mesh(me)
        bpy.data.meshes.remove(me)
    t = BVHTree.FromBMesh(bm)
    bm.free()
    return t


def radius_at(T, z, a, cx=0.0, cy=0.0, rmax=0.5):
    d = Vector((math.sin(a), math.cos(a), 0))
    o = Vector((cx, cy, z)) + d * rmax
    h = T.ray_cast(o, -d, rmax)
    return (h[0] - Vector((cx, cy, z))).length if h[0] else 0.12


def sim_object(name, verts, faces, pin_rows, mat, cols, s_overrides=None):
    old = bpy.data.objects.get(name)
    if old:
        bpy.data.objects.remove(old, do_unlink=True)
    me = bpy.data.meshes.new(name)
    me.from_pydata(verts, [], faces)
    ob = bpy.data.objects.new(name, me)
    SC.collection.objects.link(ob)
    me.materials.append(G["mat"](mat))
    for p in me.polygons:
        p.use_smooth = True
    pin = ob.vertex_groups.new(name="pin")
    for r, w in pin_rows:
        pin.add(list(range(r * cols, (r + 1) * cols)), w, "REPLACE")
    cl = ob.modifiers.new("Cloth", "CLOTH")
    s = cl.settings
    s.quality = 8
    s.mass = 0.3
    s.tension_stiffness = 40
    s.compression_stiffness = 40
    s.shear_stiffness = 8
    s.bending_stiffness = 2.0
    s.air_damping = 8.0
    s.vertex_group_mass = "pin"
    for k, v in (s_overrides or {}).items():
        setattr(s, k, v)
    cs = cl.collision_settings
    cs.collision_quality = 4
    cs.distance_min = 0.004
    cs.use_self_collision = True
    cs.self_distance_min = 0.003
    cl.point_cache.frame_start = 1
    cl.point_cache.frame_end = 400
    SC.frame_set(1)
    return ob


# ---------------------------------------------------------------- skirt
SK_TOP, SK_HEM = 1.040, 0.525
SK_COLS, SK_ROWS = 96, 44


def skirt_setup():
    px = proxy()
    T = BVHTree.FromPolygons([v.co.copy() for v in px.data.vertices], [tuple(p.vertices) for p in px.data.polygons])
    verts, faces = [], []
    L = SK_TOP - SK_HEM
    env = [0.0] * SK_COLS
    for r in range(SK_ROWS + 1):
        d = L * r / SK_ROWS
        z = SK_TOP - d
        for c in range(SK_COLS):
            a = 2 * math.pi * c / SK_COLS
            env[c] = max(env[c], radius_at(T, z, a) + 0.014)       # running envelope: never inside the hips
            rad = env[c] + d * 0.20
            verts.append((math.sin(a) * rad, math.cos(a) * rad, z))
    for r in range(SK_ROWS):
        for c in range(SK_COLS):
            c2 = (c + 1) % SK_COLS
            faces.append((r * SK_COLS + c, r * SK_COLS + c2, (r + 1) * SK_COLS + c2, (r + 1) * SK_COLS + c))
    ob = sim_object("SKIRT_sim", verts, faces, [(0, 1.0), (1, 0.6)], "TunicV3", SK_COLS,
                    {"bending_stiffness": 6.0, "mass": 0.25, "compression_stiffness": 80, "tension_stiffness": 80})
    ob.modifiers["Cloth"].collision_settings.use_self_collision = False
    print("skirt sim verts", len(verts))


def skirt_weights(p):
    t = max(0.0, min(1.0, (SK_TOP - p.z) / (SK_TOP - SK_HEM)))
    s = max(0.0, min(1.0, (p.x + 0.08) / 0.16))
    s = s * s * (3 - 2 * s)
    w = {"pelvis": 1.0 - 0.55 * t, "thigh_l": 0.55 * t * s, "thigh_r": 0.55 * t * (1 - s)}
    return {k: v for k, v in w.items() if v > 0.01}


def skirt_proc():
    """deterministic skirt: running hip envelope + flare + soft tubular folds that deepen to the hem."""
    import random
    random.seed(7)
    px = proxy()
    T = BVHTree.FromPolygons([v.co.copy() for v in px.data.vertices], [tuple(p.vertices) for p in px.data.polygons])
    COLS, ROWS = 160, 48
    L = SK_TOP - SK_HEM
    K = 15
    ph = [random.uniform(-0.25, 0.25) for _ in range(K)]
    def fold(a):
        u = a / (2 * math.pi) * K
        i = int(u) % K
        f = u - int(u)
        return math.cos(2 * math.pi * (f + ph[i] * 0.3))
    env = [0.0] * COLS
    verts, faces = [], []
    for r in range(ROWS + 1):
        d = L * r / ROWS
        z = SK_TOP - d
        t = d / L
        for c in range(COLS):
            a = 2 * math.pi * c / COLS
            env[c] = max(env[c], radius_at(T, z, a) + 0.012)
        sm = [sum(env[(c + k) % COLS] for k in range(-6, 7)) / 13 for c in range(COLS)]
        sm = [max(sm[c], env[c] - 0.004) for c in range(COLS)]
        for c in range(COLS):
            a = 2 * math.pi * c / COLS
            amp = 0.020 * (t ** 1.3)
            rad = sm[c] + 0.085 * t ** 1.4 + amp * fold(a)
            zz = z + 0.012 * t * fold(a * 1.0 + 0.4)          # hem dips at fold valleys
            verts.append((math.sin(a) * rad, math.cos(a) * rad, zz))
    for r in range(ROWS):
        for c in range(COLS):
            c2 = (c + 1) % COLS
            faces.append((r * COLS + c, r * COLS + c2, (r + 1) * COLS + c2, (r + 1) * COLS + c))
    me = bpy.data.meshes.new("elias_skirt_v3")
    me.from_pydata(verts, [], faces)
    me.update()
    wts = [skirt_weights(Vector(v)) for v in verts]
    sim = bpy.data.objects.get("SKIRT_sim")
    if sim:
        bpy.data.objects.remove(sim, do_unlink=True)
    ob = G["finish"]("elias_skirt_v3", me, wts, "TunicV3", 0.003, 1)
    print("skirt verts", len(verts))
    return ob


# ---------------------------------------------------------------- cloak
CL_NECK = 1.452
CL_LEN = 1.06
CL_COLS, CL_ROWS = 72, 56
CL_GAP = 150.0


def cloak_setup():
    proxy()
    verts, faces = [], []
    a0, a1 = -(180 - CL_GAP / 2), (180 - CL_GAP / 2)
    for r in range(CL_ROWS + 1):
        d = CL_LEN * r / CL_ROWS
        for c in range(CL_COLS + 1):
            a = math.radians(a0 + (a1 - a0) * c / CL_COLS)
            rad = 0.098 + min(d, 0.17) * 1.85 + max(0.0, d - 0.17) * 0.10
            x = math.sin(a) * rad * 1.10
            y = math.cos(a) * rad * 0.90 - 0.012
            z = CL_NECK + 0.02 - (min(d, 0.17) * 0.52 + max(0.0, d - 0.17) * 0.995)
            verts.append((x, y, z))
    n = CL_COLS + 1
    for r in range(CL_ROWS):
        for c in range(CL_COLS):
            faces.append((r * n + c, r * n + c + 1, (r + 1) * n + c + 1, (r + 1) * n + c))
    ob = sim_object("CLOAK_v4_sim", verts, faces, [(0, 1.0), (1, 0.7)], "CloakV3", n,
                    {"bending_stiffness": 2.5, "mass": 0.35})
    print("cloak sim verts", len(verts))


def cloak_weights(p, col_frac):
    """top 15 cm rigid to chest/shoulders; below, 5 chain columns x 4 bones (spec §8)."""
    drop = max(0.0, CL_NECK - p.z)
    chains = ["r2", "r1", "c", "l1", "l2"]
    # column position across the back: 0 = his right front edge .. 1 = his left front edge
    f = col_frac * 4
    i0 = min(3, int(f))
    fr = f - i0
    cols = [(chains[i0], 1 - fr), (chains[i0 + 1], fr)]
    w = {}
    rigid = max(0.0, min(1.0, 1 - (drop - 0.10) / 0.10))
    if rigid > 0:
        side = "l" if p.x > 0 else "r"
        w["spine_03"] = rigid * 0.6
        w[f"clavicle_{side}"] = rigid * 0.4
    k = 1 - rigid
    if k > 0:
        seg = max(0.0, min(3.999, (drop - 0.10) / ((CL_LEN - 0.10) / 4)))
        b0 = int(seg)
        bf = seg - b0
        for ch, cw in cols:
            for bi, bw in ((b0, 1 - bf), (min(3, b0 + 1), bf)):
                key = f"cloak_{ch}_0{bi + 1}"
                w[key] = w.get(key, 0) + k * cw * bw
    tot = sum(w.values())
    return {a: b / tot for a, b in w.items() if b / tot > 0.02}


# ---------------------------------------------------------------- common
def step(n):
    f0 = SC.frame_current
    for f in range(f0 + 1, f0 + n + 1):
        SC.frame_set(f)
    print("frame", SC.frame_current)


def freeze(simname, outname, wfn, mat, solid=0.003, subsurf=1, cols=None):
    sim = bpy.data.objects[simname]
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(sim.evaluated_get(dg))
    me.transform(sim.matrix_world)
    wts = []
    for i, v in enumerate(me.vertices):
        wts.append(wfn(v.co, i))
    ob = G["finish"](outname, me, wts, mat, solid, subsurf)
    sim.hide_set(True)
    print("frozen", outname, len(me.vertices))
    return ob


def cloak_proc():
    """deterministic cloak: hangs from the shoulder envelope behind the arms, relaxes toward the
    body/skirt below, tubular folds deepen toward a mid-shin hem (spec: hem 0.30-0.35 m)."""
    import random
    random.seed(11)
    names = ["elias_tunic_v3", "elias_skirt_v3", "elias_belt_v3", "elias_cuff_l_v3", "elias_cuff_r_v3", "elias_bracer_v3"]
    T = collider_bvh(names)
    # body without arms below the shoulder
    dg = bpy.context.evaluated_depsgraph_get()
    B = bpy.data.objects["elias_body_v3"]
    tmp = bmesh.new()
    tmp.from_object(B, dg)
    tmp.transform(B.matrix_world)
    gn = {g.index: g.name for g in B.vertex_groups}
    tmp.verts.ensure_lookup_table()
    dead = [tmp.verts[v.index] for v in B.data.vertices
            if sum(e.weight for e in v.groups if any(k in gn[e.group] for k in ("thumb", "index", "middle", "ring", "pinky"))) > 0.3]
    bmesh.ops.delete(tmp, geom=dead, context="VERTS")
    TB = BVHTree.FromBMesh(tmp)
    tmp.free()
    Z0, HEM = 1.455, 0.33
    COLS, ROWS = 150, 90
    SPAN = math.radians(118)            # each side from straight back
    K = 11
    ph = [random.uniform(-0.3, 0.3) for _ in range(K + 2)]
    def fold(u):                        # u in 0..1 across the cloak
        x = u * K
        i = int(x)
        return math.cos(2 * math.pi * (x - i + ph[min(i, K + 1)]))
    def rad(T_, z, a):
        d = Vector((math.sin(a), math.cos(a), 0))
        o = Vector((0, 0.01, z)) + d * 0.6
        h = T_.ray_cast(o, -d, 0.6)
        return (h[0] - Vector((0, 0.01, z))).length if h[0] else 0.0
    env = [0.0] * COLS
    verts = []
    needs = []
    for r in range(ROWS + 1):
        t = r / ROWS
        z = Z0 - (Z0 - HEM) * t
        raws = []
        for c in range(COLS):
            u = c / (COLS - 1)
            a = -SPAN + 2 * SPAN * u
            raws.append(max(rad(T, z, a), rad(TB, z, a), rad(TB, z + 0.02, a), rad(TB, z - 0.02, a)))
        # max filter across neighbours, then a soft blur -> no dents, nothing pokes through
        mx = [max(raws[max(0, c - 4):c + 5]) for c in range(COLS)]
        bl = [sum(mx[max(0, c - 5):c + 6]) / len(mx[max(0, c - 5):c + 6]) for c in range(COLS)]
        for c in range(COLS):
            u = c / (COLS - 1)
            a = -SPAN + 2 * SPAN * u
            clear = 0.018 + 0.006 * t
            need = max(bl[c], mx[c]) + clear
            env[c] = max(need, env[c] - 0.0018) if r else need
            drop = max(0.0, (1.36 - z) / (1.36 - HEM))
            amp = 0.028 * drop ** 1.1 * (0.5 + 0.5 * math.cos(a * 0.7))
            R = env[c] + 0.035 * drop + amp * (fold(u) * 0.5 + 0.5)
            edge = min(u, 1 - u)
            x, y = math.sin(a) * R, math.cos(a) * R + 0.01
            zz = z + 0.014 * drop * fold(u + 0.5 / K) - (0.02 * (1 - edge * 2) * drop)
            verts.append((x, y, zz))
            needs.append(need)
    faces = []
    for r in range(ROWS):
        for c in range(COLS - 1):
            faces.append((r * COLS + c, r * COLS + c + 1, (r + 1) * COLS + c + 1, (r + 1) * COLS + c))
    # smooth the radial field a little (kills ray noise)
    me = bpy.data.meshes.new("elias_cloak_v4")
    me.from_pydata(verts, [], faces)
    bm = bmesh.new()
    bm.from_mesh(me)
    bm.verts.ensure_lookup_table()
    for it in range(12):
        bmesh.ops.smooth_vert(bm, verts=[v for v in bm.verts if not v.is_boundary], factor=0.5,
                              use_axis_x=True, use_axis_y=True, use_axis_z=True)
        for i, v in enumerate(bm.verts):
            q = Vector((v.co.x, v.co.y - 0.01, 0))
            if q.length < needs[i]:
                q = q.normalized() * needs[i]
                v.co.x, v.co.y = q.x, q.y + 0.01
    verts = [tuple(v.co) for v in bm.verts]
    bm.to_mesh(me)
    bm.free()
    wts = [cloak_weights(Vector(verts[i]), (i % COLS) / (COLS - 1)) for i in range(len(verts))]
    for n in ("CLOAK_v4_sim", "COL_v3"):
        o = bpy.data.objects.get(n)
        if o:
            bpy.data.objects.remove(o, do_unlink=True)
    ob = G["finish"]("elias_cloak_v4", me, wts, "CloakV3", 0.004, 1)
    print("cloak verts", len(verts))
    return ob


def hood_proc():
    """hood down: a soft cowl rolled around the neck, bag of fabric hanging between the shoulder blades."""
    T = collider_bvh(["elias_cloak_v4", "elias_tunic_v3", "elias_body_v3"])
    COLS, ROWS = 120, 44
    SPAN = math.radians(150)
    verts = []
    for r in range(ROWS + 1):
        s = r / ROWS                     # 0 = neck edge (front opening rim) .. 1 = bottom of the bag
        for c in range(COLS):
            u = c / (COLS - 1)
            a = -SPAN + 2 * SPAN * u
            back = math.cos(a) * 0.5 + 0.5         # 1 at the back, 0 at the front
            back = back ** 1.6
            # profile: lies down -- starts at the neck, rolls outward over the cloak, falls down the back
            depth = 0.05 + 0.24 * back
            if s < 0.35:
                k = s / 0.35
                z = 1.462 + 0.012 * math.sin(math.pi * k)
                out = 0.004 + 0.05 * k
            else:
                k = (s - 0.35) / 0.65
                z = 1.462 - depth * (k ** 0.9)
                out = 0.054 - 0.02 * k
            d = Vector((math.sin(a), math.cos(a), 0))
            o = Vector((0, 0.0, z)) + d * 0.5
            h = T.ray_cast(o, -d, 0.5)
            base = (h[0] - Vector((0, 0, z))).length if h[0] else 0.12
            R = base + out * (0.5 + 0.5 * back) + 0.014
            if s > 0.7:
                k = (s - 0.7) / 0.3
                a2 = a * (1 - 0.45 * k * back)
                d = Vector((math.sin(a2), math.cos(a2), 0))
            p = Vector((0, 0, z)) + d * R
            verts.append(tuple(p))
    faces = []
    for r in range(ROWS):
        for c in range(COLS - 1):
            faces.append((r * COLS + c, r * COLS + c + 1, (r + 1) * COLS + c + 1, (r + 1) * COLS + c))
    me = bpy.data.meshes.new("elias_hood_v4")
    me.from_pydata(verts, [], faces)
    def hw(p):
        w = {"neck_01": 0.3, "spine_03": 0.4}
        k = max(0.0, min(1.0, (1.44 - p[2]) / 0.2))
        w["hood_c_01"] = 0.3 + 0.3 * k
        if k > 0.5:
            w["hood_c_02"] = (k - 0.5)
        t = sum(w.values())
        return {a: b / t for a, b in w.items()}
    wts = [hw(v) for v in verts]
    ob = G["finish"]("elias_hood_v4", me, wts, "CloakV3", 0.004, 1)
    print("hood verts", len(verts))
    return ob


if PIECE == "skirt":
    if MODE == "setup":
        skirt_setup()
    elif MODE == "step":
        step(globals().get("N", 30))
    elif MODE == "proc":
        skirt_proc()
    elif MODE == "freeze":
        freeze("SKIRT_sim", "elias_skirt_v3", lambda p, i: skirt_weights(p), "TunicV3")
elif PIECE == "cloak":
    if MODE == "setup":
        cloak_setup()
    elif MODE == "step":
        step(globals().get("N", 30))
    elif MODE == "proc":
        cloak_proc()
    elif MODE == "freeze":
        n = CL_COLS + 1
        freeze("CLOAK_v4_sim", "elias_cloak_v4", lambda p, i: cloak_weights(p, (i % n) / CL_COLS), "CloakV3",
               solid=0.004)
elif PIECE == "hood":
    hood_proc()
