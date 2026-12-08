"""MERCY garment / material / export library (Agent ARTIST).

Everything here is deterministic (seeded) so a character script regenerates the same model.
Blender: Z up, character faces -Y, feet on the origin, metres.
"""
import bpy, bmesh, math, os, random
from mathutils import Vector, Matrix, noise
from mathutils.bvhtree import BVHTree
import mercy_common as mc

BONE_PREFIXES = ("Root", "pelvis", "spine", "neck", "head", "clavicle", "upperarm", "lowerarm", "hand",
                 "thumb", "index", "middle", "ring", "pinky", "thigh", "calf", "foot", "ball", "cloak_", "robe_")


def is_bone_group(name):
    return name.startswith(BONE_PREFIXES)


# ------------------------------------------------------------------ basic object utils
def link(ob):
    bpy.context.scene.collection.objects.link(ob)
    return ob


def activate(ob, select_only=True):
    if select_only:
        for o in bpy.context.selected_objects:
            o.select_set(False)
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob


def apply_modifiers(ob):
    activate(ob)
    for md in list(ob.modifiers):
        if md.type == 'ARMATURE':
            continue
        try:
            bpy.ops.object.modifier_apply(modifier=md.name)
        except Exception as e:
            print("modifier_apply failed", ob.name, md.name, e)
            ob.modifiers.remove(md)


def tri_count(ob):
    dg = bpy.context.evaluated_depsgraph_get()
    ev = ob.evaluated_get(dg)
    me = ev.to_mesh()
    n = sum(len(p.vertices) - 2 for p in me.polygons)
    ev.to_mesh_clear()
    return n


def body_bvh(objs):
    """BVH of the evaluated (rest pose) meshes in world space."""
    dg = bpy.context.evaluated_depsgraph_get()
    verts, polys = [], []
    for ob in objs:
        ev = ob.evaluated_get(dg)
        me = ev.to_mesh()
        off = len(verts)
        mw = ob.matrix_world
        verts += [mw @ v.co for v in me.vertices]
        polys += [[i + off for i in p.vertices] for p in me.polygons]
        ev.to_mesh_clear()
    return BVHTree.FromPolygons(verts, polys)


def push_out(points, bvh, clearance, iters=3):
    """Move points that are inside / too close to the bvh surface out along its normal."""
    out = []
    for p in points:
        p = Vector(p)
        for _ in range(iters):
            loc, nrm, idx, dist = bvh.find_nearest(p)
            if loc is None:
                break
            d = p - loc
            side = d.dot(nrm)
            if side < clearance:
                p = loc + nrm * clearance
            else:
                break
        out.append(p)
    return out


def keep_verts(ob, pred):
    bm = bmesh.new(); bm.from_mesh(ob.data)
    mw = ob.matrix_world
    kill = [v for v in bm.verts if not pred(mw @ v.co, v)]
    bmesh.ops.delete(bm, geom=kill, context='VERTS')
    bm.to_mesh(ob.data); bm.free()
    ob.data.update()


def offset_along_normals(ob, dist_fn):
    me = ob.data
    me.update()
    bm = bmesh.new(); bm.from_mesh(me)
    bm.normal_update()
    for v in bm.verts:
        v.co += v.normal * dist_fn(v.co)
    bm.to_mesh(me); bm.free(); me.update()


def smooth_mesh(ob, factor=0.5, iters=2, pin_boundary=True):
    bm = bmesh.new(); bm.from_mesh(ob.data)
    verts = [v for v in bm.verts if not (pin_boundary and v.is_boundary)]
    for _ in range(iters):
        bmesh.ops.smooth_vert(bm, verts=verts, factor=factor, use_axis_x=True, use_axis_y=True, use_axis_z=True)
    bm.to_mesh(ob.data); bm.free()


def boundary_loops(bm):
    """Return list of ordered boundary vertex loops."""
    bedges = [e for e in bm.edges if e.is_boundary]
    adj = {}
    for e in bedges:
        a, b = e.verts
        adj.setdefault(a, []).append(b)
        adj.setdefault(b, []).append(a)
    seen, loops = set(), []
    for start in adj:
        if start in seen:
            continue
        loop = [start]; seen.add(start)
        prev, cur = None, start
        while True:
            nxt = [n for n in adj[cur] if n is not prev and n not in seen]
            if not nxt:
                break
            prev, cur = cur, nxt[0]
            loop.append(cur); seen.add(cur)
        loops.append(loop)
    return loops


def extend_hem(ob, hem_z, flare=0.10, folds=9, fold_amp=0.02, rings=8, seed=1, front_lift=0.0):
    """Extrude the lowest boundary loop of a tube-like garment down to hem_z with flare and folds.
    front_lift raises the hem at the front (y<0) by that many metres (hitched tunic)."""
    rnd = random.Random(seed)
    bm = bmesh.new(); bm.from_mesh(ob.data)
    loops = boundary_loops(bm)
    loop = min(loops, key=lambda L: sum(v.co.z for v in L) / len(L))
    cx = sum(v.co.x for v in loop) / len(loop)
    cy = sum(v.co.y for v in loop) / len(loop)
    z0 = sum(v.co.z for v in loop) / len(loop)
    phases = [rnd.uniform(0, 6.283) for _ in range(3)]
    prev = loop
    for k in range(1, rings + 1):
        t = k / rings
        ring = []
        for v in loop:
            dx, dy = v.co.x - cx, v.co.y - cy
            th = math.atan2(dy, dx)
            r = math.hypot(dx, dy)
            fold = fold_amp * t * (math.sin(folds * th + phases[0]) * 0.7 + math.sin((folds * 2 + 1) * th + phases[1]) * 0.3)
            rr = r * (1 + flare * t) + fold
            lift = front_lift * max(0.0, -dy / (r + 1e-6)) * t
            z = v.co.z + (hem_z - z0) * t + lift
            ring.append(bm.verts.new((cx + rr * math.cos(th), cy + rr * math.sin(th), z)))
        for i in range(len(loop)):
            j = (i + 1) % len(loop)
            try:
                bm.faces.new((prev[i], prev[j], ring[j], ring[i]))
            except ValueError:
                pass
        prev = ring
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(ob.data); bm.free()


def solidify(ob, thickness, offset=1.0, rim=True):
    md = ob.modifiers.new("Solidify", 'SOLIDIFY')
    md.thickness = thickness
    md.offset = offset
    md.use_rim = rim
    md.use_even_offset = True
    md.use_quality_normals = True
    return md


def recalc_normals_outside(ob):
    bm = bmesh.new(); bm.from_mesh(ob.data)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(ob.data); bm.free()


def shade_smooth(ob):
    for p in ob.data.polygons:
        p.use_smooth = True


# ------------------------------------------------------------------ weights
def clear_non_bone_groups(ob):
    for g in list(ob.vertex_groups):
        if not is_bone_group(g.name):
            ob.vertex_groups.remove(g)


def transfer_weights(dst, src, allowed=None, smooth_iters=0, smooth_factor=0.5):
    """Copy bone weights from src (the full body) to dst by nearest-face interpolation."""
    for g in list(dst.vertex_groups):
        dst.vertex_groups.remove(g)
    for g in src.vertex_groups:
        if is_bone_group(g.name) and (allowed is None or g.name in allowed):
            dst.vertex_groups.new(name=g.name)
    md = dst.modifiers.new("WT", 'DATA_TRANSFER')
    md.object = src
    md.use_vert_data = True
    md.data_types_verts = {'VGROUP_WEIGHTS'}
    md.vert_mapping = 'POLYINTERP_NEAREST'
    md.layers_vgroup_select_src = 'ALL'
    md.layers_vgroup_select_dst = 'NAME'
    activate(dst)
    bpy.ops.object.modifier_move_to_index(modifier=md.name, index=0)
    bpy.ops.object.modifier_apply(modifier=md.name)
    if allowed is not None:
        for g in list(dst.vertex_groups):
            if g.name not in allowed:
                dst.vertex_groups.remove(g)
    finalize_weights(dst, smooth_iters, smooth_factor)


def finalize_weights(ob, smooth_iters=0, smooth_factor=0.5):
    activate(ob)
    if len(ob.vertex_groups) == 0:
        return
    if smooth_iters:
        bpy.ops.object.mode_set(mode='WEIGHT_PAINT')
        bpy.ops.object.vertex_group_smooth(group_select_mode='ALL', factor=smooth_factor, repeat=smooth_iters)
        bpy.ops.object.mode_set(mode='OBJECT')
    bpy.ops.object.vertex_group_clean(group_select_mode='ALL', limit=0.01)
    bpy.ops.object.vertex_group_limit_total(group_select_mode='ALL', limit=4)
    bpy.ops.object.vertex_group_normalize_all(group_select_mode='ALL', lock_active=False)
    # make sure every vertex has at least one weight (unweighted verts stay at rest in Godot)
    names = [g.name for g in ob.vertex_groups]
    fallback = "spine_01" if "spine_01" in names else (names[0] if names else None)
    if fallback:
        fg = ob.vertex_groups[fallback]
        for v in ob.data.vertices:
            if not any(g.weight > 0 for g in v.groups):
                fg.add([v.index], 1.0, 'REPLACE')


def bind_to_armature(ob, arm):
    ob.parent = arm
    ob.matrix_parent_inverse = arm.matrix_world.inverted()
    for md in list(ob.modifiers):
        if md.type == 'ARMATURE':
            ob.modifiers.remove(md)
    md = ob.modifiers.new("Armature", 'ARMATURE')
    md.object = arm


def rigid_bind(ob, arm, bone):
    """Weight a prop entirely to one bone."""
    for g in list(ob.vertex_groups):
        ob.vertex_groups.remove(g)
    g = ob.vertex_groups.new(name=bone)
    g.add([v.index for v in ob.data.vertices], 1.0, 'REPLACE')
    bind_to_armature(ob, arm)


# ------------------------------------------------------------------ primitive builders
def sweep_band(points, ups, width, thickness, name, closed=False):
    """Flat band (belt / strap) along points; ups = per-point outward normal."""
    bm = bmesh.new()
    rows = []
    n = len(points)
    for i, p in enumerate(points):
        a = points[(i + 1) % n] if (closed or i < n - 1) else p
        b = points[i - 1] if (closed or i > 0) else p
        tan = (a - b).normalized()
        up = ups[i].normalized()
        side = tan.cross(up).normalized()
        row = [bm.verts.new(p + side * width * 0.5),
               bm.verts.new(p - side * width * 0.5),
               bm.verts.new(p - side * width * 0.5 + up * thickness),
               bm.verts.new(p + side * width * 0.5 + up * thickness)]
        rows.append(row)
    segs = n if closed else n - 1
    for i in range(segs):
        r0, r1 = rows[i], rows[(i + 1) % n]
        for k in range(4):
            bm.faces.new((r0[k], r0[(k + 1) % 4], r1[(k + 1) % 4], r1[k]))
    if not closed:
        bm.faces.new(rows[0][::-1]); bm.faces.new(rows[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    return link(bpy.data.objects.new(name, me))


def tube_along(points, radii, name, segs=10, cap=True):
    bm = bmesh.new()
    rows = []
    n = len(points)
    for i, p in enumerate(points):
        a = points[min(i + 1, n - 1)]; b = points[max(i - 1, 0)]
        tan = (a - b).normalized()
        ref = Vector((0, 0, 1)) if abs(tan.z) < 0.9 else Vector((1, 0, 0))
        s1 = tan.cross(ref).normalized(); s2 = tan.cross(s1).normalized()
        r = radii[i] if hasattr(radii, "__len__") else radii
        rows.append([bm.verts.new(p + (s1 * math.cos(2 * math.pi * k / segs) + s2 * math.sin(2 * math.pi * k / segs)) * r)
                     for k in range(segs)])
    for i in range(n - 1):
        for k in range(segs):
            bm.faces.new((rows[i][k], rows[i][(k + 1) % segs], rows[i + 1][(k + 1) % segs], rows[i + 1][k]))
    if cap:
        bm.faces.new(rows[0][::-1]); bm.faces.new(rows[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    ob = link(bpy.data.objects.new(name, me))
    shade_smooth(ob)
    return ob


def ring_at_height(bvh, z, cx=0.0, cy=0.0, n=48, clearance=0.006, rmax=0.6, rlimit=0.26):
    """Points around a surface at height z, found by casting rays inward from outside. Misses reuse
    the neighbouring radius so a ring never spikes."""
    hits = []
    for i in range(n):
        th = 2 * math.pi * i / n
        d = Vector((math.cos(th), math.sin(th), 0))
        origin = Vector((cx, cy, z)) + d * rmax
        hit, nrm, idx, dist = bvh.ray_cast(origin, -d, rmax)
        travelled = 0.0
        # skip anything farther out than rlimit (arms hanging beside the waist)
        while hit is not None and (rmax - travelled - dist) > rlimit:
            travelled += dist + 0.002
            hit, nrm, idx, dist = bvh.ray_cast(origin - d * travelled, -d, rmax - travelled)
        hits.append((rmax - travelled - dist) if hit is not None else None)
    good = [r for r in hits if r is not None]
    fallback = sorted(good)[len(good) // 2] if good else 0.1
    pts, ups = [], []
    for i, r in enumerate(hits):
        th = 2 * math.pi * i / n
        d = Vector((math.cos(th), math.sin(th), 0))
        if r is None:
            r = fallback
        pts.append(Vector((cx, cy, z)) + d * (r + clearance))
        ups.append(d)
    return pts, ups


def grid_mesh(rows, name, closed_u=False):
    """rows: list (v) of lists (u) of Vector -> quad grid mesh with UVs."""
    bm = bmesh.new()
    vr = [[bm.verts.new(p) for p in row] for row in rows]
    nu = len(rows[0])
    uv_layer = bm.loops.layers.uv.new("UVMap")
    segs = nu if closed_u else nu - 1
    for j in range(len(rows) - 1):
        for i in range(segs):
            i2 = (i + 1) % nu
            f = bm.faces.new((vr[j][i], vr[j][i2], vr[j + 1][i2], vr[j + 1][i]))
            for loop, (uu, vv) in zip(f.loops, ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1))):
                loop[uv_layer].uv = (uu / segs, 1 - vv / (len(rows) - 1))
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    ob = link(bpy.data.objects.new(name, me))
    shade_smooth(ob)
    return ob


# ------------------------------------------------------------------ cape / cloak
def make_cape(name, bvh, neck_z, shoulder_z, shoulder_w, hem_z, open_front_deg=40, lower_phi=84,
              hem_rx=0.42, hem_ry=0.24, folds=8, fold_amp=0.03, nu=56, nv=34, clearance=0.012, seed=3,
              yc_low=0.05, flare_pow=0.9, ry_pow=1.0):
    """A hooded-cloak body hanging from the neck over the shoulders and down the back.
    phi = 0 at the back (+Y), +/-phi_max are the front edges."""
    rnd = random.Random(seed)
    ph = [rnd.uniform(0, 6.28) for _ in range(4)]
    rows = []
    top_phi = 180 - open_front_deg / 2
    for j in range(nv + 1):
        v = j / nv
        if v <= 0.12:  # yoke: neck ring -> over the shoulder tops
            t = v / 0.12
            z = neck_z + (shoulder_z - neck_z) * (t ** 0.8)
            rx = 0.075 + (shoulder_w + 0.005 - 0.075) * math.sin(t * math.pi / 2)
            ry = 0.075 + (0.15 - 0.075) * math.sin(t * math.pi / 2)
            pmax = top_phi
            yc = -0.01
        else:
            t = (v - 0.12) / 0.88
            z = shoulder_z + (hem_z - shoulder_z) * t
            rx = (shoulder_w + 0.005) + (hem_rx - shoulder_w - 0.005) * t ** flare_pow
            ry = 0.15 + (hem_ry - 0.15) * t ** ry_pow
            k = min(1.0, t / 0.22)
            pmax = top_phi + (lower_phi - top_phi) * (k * k * (3 - 2 * k))
            yc = -0.01 + (yc_low + 0.01) * min(1.0, t / 0.3)
        row = []
        amp = fold_amp * (max(0.0, v - 0.15) / 0.85) ** 1.1
        for i in range(nu + 1):
            u = i / nu * 2 - 1  # -1 .. 1
            phi = math.radians(pmax * u)
            x = rx * math.sin(phi)
            y = yc + ry * math.cos(phi)
            d = Vector((math.sin(phi), math.cos(phi) * (ry / max(rx, 1e-4)), 0)).normalized()
            f = amp * (0.65 * math.sin(folds * phi + ph[0]) + 0.35 * math.sin(2.3 * folds * phi + ph[1]))
            row.append(Vector((x, y, z)) + d * f)
        rows.append(row)
    # push out of the body, relax, push again
    flat = [p for r in rows for p in r]
    flat = push_out(flat, bvh, clearance)
    rows = [flat[j * (nu + 1):(j + 1) * (nu + 1)] for j in range(nv + 1)]
    ob = grid_mesh(rows, name)
    smooth_mesh(ob, 0.5, 2, pin_boundary=False)
    me = ob.data
    pts = push_out([v.co.copy() for v in me.vertices], bvh, clearance)
    for v, p in zip(me.vertices, pts):
        v.co = p
    recalc_normals_outside(ob)
    return ob


def make_hood_down(name, bvh, neck_z, back_y=0.09, width=0.17, depth=0.2, clearance=0.02, seed=4):
    """A hood lying back on the shoulders: a folded cowl around the back of the neck."""
    rows = []
    nu, nv = 36, 14
    for j in range(nv + 1):
        v = j / nv  # 0 = rim (around neck), 1 = bottom of the hood bag on the back
        row = []
        for i in range(nu + 1):
            u = i / nu * 2 - 1
            phi = math.radians(150 * u)
            # rim encircles the neck; the bag hangs down the back, narrower towards the point
            rx = (0.10 + 0.05 * v) * (1 - 0.55 * v * v)
            ry = 0.095 + 0.06 * v
            back = max(0.0, math.cos(phi))
            z = neck_z - 0.02 - depth * v * (0.35 + 0.65 * back ** 1.5)
            x = rx * math.sin(phi) * (1 + 0.8 * v * back)
            y = 0.0 + ry * math.cos(phi) + 0.03 * v * back
            row.append(Vector((x, y, z)))
        rows.append(row)
    flat = push_out([p for r in rows for p in r], bvh, clearance)
    rows = [flat[j * (nu + 1):(j + 1) * (nu + 1)] for j in range(nv + 1)]
    ob = grid_mesh(rows, name)
    smooth_mesh(ob, 0.5, 2, pin_boundary=False)
    recalc_normals_outside(ob)
    return ob


# ------------------------------------------------------------------ materials
def _nodes(mat):
    mat.use_nodes = True
    nt = mat.node_tree
    for n in list(nt.nodes):
        nt.nodes.remove(n)
    return nt, nt.nodes, nt.links


def procedural_cloth(name, color, kind="wool", rough=0.85, weave=220.0, value_var=0.14,
                     dirt=0.25, dirt_height=0.35, accent=None, stripes=None, metallic=0.0, bump=0.35):
    """Painterly procedural material (later baked to textures).
    kind: wool | linen | leather | metal | wood | lead | silk
    accent: optional (rgb, mask_fn_name) not used here; simple colour-shift patches."""
    mat = bpy.data.materials.new(name)
    nt, N, L = _nodes(mat)
    out = N.new("ShaderNodeOutputMaterial"); out.location = (900, 0)
    bsdf = N.new("ShaderNodeBsdfPrincipled"); bsdf.location = (600, 0)
    L.new(bsdf.outputs[0], out.inputs[0])
    tc = N.new("ShaderNodeTexCoord"); tc.location = (-1400, 0)
    sep = N.new("ShaderNodeSeparateXYZ"); sep.location = (-1200, -400)
    L.new(tc.outputs["Object"], sep.inputs[0])
    # large painterly value patches
    big = N.new("ShaderNodeTexNoise"); big.location = (-1000, 300)
    big.inputs["Scale"].default_value = 2.2
    big.inputs["Detail"].default_value = 2.0
    big.inputs["Roughness"].default_value = 0.45
    L.new(tc.outputs["Object"], big.inputs["Vector"])
    # posterise the patches a bit (value grouping)
    ramp = N.new("ShaderNodeValToRGB"); ramp.location = (-780, 300)
    cr = ramp.color_ramp
    cr.interpolation = 'EASE'
    cr.elements[0].position = 0.35; cr.elements[0].color = (1 - value_var, 1 - value_var, 1 - value_var, 1)
    cr.elements[1].position = 0.65; cr.elements[1].color = (1 + value_var * 0.6, 1 + value_var * 0.6, 1 + value_var * 0.6, 1)
    mid = cr.elements.new(0.5); mid.color = (1, 1, 1, 1)
    L.new(big.outputs["Fac"], ramp.inputs["Fac"])
    base = N.new("ShaderNodeRGB"); base.location = (-780, 520)
    base.outputs[0].default_value = (*color, 1)
    mul = N.new("ShaderNodeMix"); mul.data_type = 'RGBA'; mul.blend_type = 'MULTIPLY'; mul.location = (-520, 400)
    mul.inputs[0].default_value = 1.0
    L.new(base.outputs[0], mul.inputs[6]); L.new(ramp.outputs[0], mul.inputs[7])
    col = mul.outputs[2]
    # fine weave / grain
    if kind in ("wool", "linen", "silk"):
        w1 = N.new("ShaderNodeTexWave"); w1.location = (-1000, -100)
        w1.wave_type = 'BANDS'; w1.bands_direction = 'X'
        w1.inputs["Scale"].default_value = weave
        w1.inputs["Distortion"].default_value = 2.0 if kind == "wool" else 0.6
        w2 = N.new("ShaderNodeTexWave"); w2.location = (-1000, -300)
        w2.wave_type = 'BANDS'; w2.bands_direction = 'Z'
        w2.inputs["Scale"].default_value = weave
        w2.inputs["Distortion"].default_value = 2.0 if kind == "wool" else 0.6
        L.new(tc.outputs["UV"], w1.inputs["Vector"]); L.new(tc.outputs["UV"], w2.inputs["Vector"])
        wm = N.new("ShaderNodeMath"); wm.operation = 'MULTIPLY'; wm.location = (-780, -200)
        L.new(w1.outputs["Fac"], wm.inputs[0]); L.new(w2.outputs["Fac"], wm.inputs[1])
        fuzz = N.new("ShaderNodeTexNoise"); fuzz.location = (-1000, -520)
        fuzz.inputs["Scale"].default_value = 90.0 if kind == "wool" else 160.0
        fuzz.inputs["Detail"].default_value = 6.0
        L.new(tc.outputs["Object"], fuzz.inputs["Vector"])
        hm = N.new("ShaderNodeMath"); hm.operation = 'ADD'; hm.location = (-560, -300)
        L.new(wm.outputs[0], hm.inputs[0]); L.new(fuzz.outputs["Fac"], hm.inputs[1])
        height = hm.outputs[0]
        grain_strength = 0.10 if kind == "wool" else 0.06
    elif kind == "leather":
        vor = N.new("ShaderNodeTexVoronoi"); vor.location = (-1000, -200)
        vor.inputs["Scale"].default_value = 120.0
        vor.feature = 'DISTANCE_TO_EDGE' if hasattr(vor, "feature") else vor.feature
        L.new(tc.outputs["Object"], vor.inputs["Vector"])
        scr = N.new("ShaderNodeTexNoise"); scr.location = (-1000, -450)
        scr.inputs["Scale"].default_value = 14.0; scr.inputs["Detail"].default_value = 8.0
        L.new(tc.outputs["Object"], scr.inputs["Vector"])
        hm = N.new("ShaderNodeMath"); hm.operation = 'ADD'; hm.location = (-560, -300)
        L.new(vor.outputs[0], hm.inputs[0]); L.new(scr.outputs["Fac"], hm.inputs[1])
        height = hm.outputs[0]
        grain_strength = 0.12
    elif kind == "wood":
        wv = N.new("ShaderNodeTexWave"); wv.location = (-1000, -200)
        wv.wave_type = 'RINGS'; wv.inputs["Scale"].default_value = 6.0
        wv.inputs["Distortion"].default_value = 8.0; wv.inputs["Detail"].default_value = 4.0
        mp = N.new("ShaderNodeMapping"); mp.location = (-1200, -200)
        mp.inputs["Scale"].default_value = (12.0, 12.0, 0.4)
        L.new(tc.outputs["Object"], mp.inputs[0]); L.new(mp.outputs[0], wv.inputs["Vector"])
        height = wv.outputs["Fac"]
        grain_strength = 0.18
    else:  # metal / lead
        scr = N.new("ShaderNodeTexNoise"); scr.location = (-1000, -300)
        scr.inputs["Scale"].default_value = 60.0; scr.inputs["Detail"].default_value = 10.0
        L.new(tc.outputs["Object"], scr.inputs["Vector"])
        height = scr.outputs["Fac"]
        grain_strength = 0.08
    gm = N.new("ShaderNodeMapRange"); gm.location = (-360, -100)
    gm.inputs["To Min"].default_value = 1 - grain_strength
    gm.inputs["To Max"].default_value = 1 + grain_strength * 0.5
    L.new(height, gm.inputs["Value"])
    mul2 = N.new("ShaderNodeMix"); mul2.data_type = 'RGBA'; mul2.blend_type = 'MULTIPLY'; mul2.location = (-200, 300)
    mul2.inputs[0].default_value = 1.0
    L.new(col, mul2.inputs[6]); L.new(gm.outputs[0], mul2.inputs[7])
    col = mul2.outputs[2]
    # dirt / wear toward the ground (object Z) -- dust on hems
    if dirt > 0:
        dz = N.new("ShaderNodeMapRange"); dz.location = (-560, 0)
        dz.inputs["From Min"].default_value = 0.0
        dz.inputs["From Max"].default_value = dirt_height
        dz.inputs["To Min"].default_value = dirt
        dz.inputs["To Max"].default_value = 0.0
        L.new(sep.outputs["Z"], dz.inputs["Value"])
        dn = N.new("ShaderNodeTexNoise"); dn.location = (-560, -150)
        dn.inputs["Scale"].default_value = 9.0
        L.new(tc.outputs["Object"], dn.inputs["Vector"])
        dm = N.new("ShaderNodeMath"); dm.operation = 'MULTIPLY'; dm.location = (-380, 0)
        L.new(dz.outputs[0], dm.inputs[0]); L.new(dn.outputs["Fac"], dm.inputs[1])
        mx = N.new("ShaderNodeMix"); mx.data_type = 'RGBA'; mx.location = (0, 300)
        L.new(dm.outputs[0], mx.inputs[0]); L.new(col, mx.inputs[6])
        mx.inputs[7].default_value = (0.20, 0.17, 0.13, 1)
        col = mx.outputs[2]
    L.new(col, bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metallic
    if kind in ("wool",):
        try:
            bsdf.inputs["Sheen Weight"].default_value = 0.3
        except KeyError:
            pass
    bm_ = N.new("ShaderNodeBump"); bm_.location = (300, -300)
    bm_.inputs["Strength"].default_value = bump
    bm_.inputs["Distance"].default_value = 0.002
    L.new(height, bm_.inputs["Height"])
    L.new(bm_.outputs[0], bsdf.inputs["Normal"])
    # roughness variation
    rm = N.new("ShaderNodeMapRange"); rm.location = (300, -100)
    rm.inputs["To Min"].default_value = max(0.05, rough - 0.12)
    rm.inputs["To Max"].default_value = min(1.0, rough + 0.06)
    L.new(height, rm.inputs["Value"])
    L.new(rm.outputs[0], bsdf.inputs["Roughness"])
    return mat


def assign(ob, mat):
    ob.data.materials.clear()
    ob.data.materials.append(mat)


def uv_unwrap(ob, angle=66, margin=0.01):
    activate(ob)
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.smart_project(angle_limit=math.radians(angle), island_margin=margin, scale_to_bounds=False)
    bpy.ops.object.mode_set(mode='OBJECT')


def bake_material(ob, char, size=1024, normal=True, roughness=True, samples=4):
    """Bake the (procedural) material of ob into base/normal/roughness PNGs and swap to an
    image-based Principled material (glTF-exportable). Returns the new material."""
    sc = bpy.context.scene
    prev_engine = sc.render.engine
    sc.render.engine = 'CYCLES'
    sc.cycles.samples = samples
    sc.cycles.device = 'CPU'
    try:
        sc.cycles.use_denoising = False
    except Exception:
        pass
    src = ob.active_material
    tex_dir = os.path.join(mc.TEX_CACHE, char)
    os.makedirs(tex_dir, exist_ok=True)
    imgs = {}
    passes = [("base", 'DIFFUSE')]
    if normal:
        passes.append(("normal", 'NORMAL'))
    if roughness:
        passes.append(("rough", 'ROUGHNESS'))
    activate(ob)
    for key, btype in passes:
        img = bpy.data.images.new(f"{src.name}_{key}", size, size, alpha=False,
                                  float_buffer=False, is_data=(key != "base"))
        if key != "base":
            img.colorspace_settings.name = 'Non-Color'
        node = src.node_tree.nodes.new("ShaderNodeTexImage")
        node.image = img
        src.node_tree.nodes.active = node
        sb = sc.render.bake
        sb.margin = 8
        kw = {}
        if btype == 'DIFFUSE':
            sb.use_pass_direct = False; sb.use_pass_indirect = False; sb.use_pass_color = True
            kw = dict(pass_filter={'COLOR'})
        if btype == 'NORMAL':
            sb.normal_space = 'TANGENT'
        bpy.ops.object.bake(type=btype, **kw)
        path = os.path.join(tex_dir, f"{src.name}_{key}.png")
        img.filepath_raw = path
        img.file_format = 'PNG'
        img.save()
        src.node_tree.nodes.remove(node)
        imgs[key] = img
    sc.render.engine = prev_engine
    mat = image_material(src.name, imgs.get("base"), imgs.get("normal"), imgs.get("rough"),
                         metallic=_metallic_of(src))
    bpy.data.materials.remove(src)
    assign(ob, mat)
    return mat


def _metallic_of(mat):
    for n in mat.node_tree.nodes:
        if n.type == 'BSDF_PRINCIPLED':
            return n.inputs["Metallic"].default_value
    return 0.0


def image_material(name, base, normal=None, rough=None, metallic=0.0, alpha_clip=False, alpha_blend=False,
                   rough_value=0.8):
    mat = bpy.data.materials.new(name)
    nt, N, L = _nodes(mat)
    out = N.new("ShaderNodeOutputMaterial"); out.location = (600, 0)
    bsdf = N.new("ShaderNodeBsdfPrincipled"); bsdf.location = (300, 0)
    L.new(bsdf.outputs[0], out.inputs[0])
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = rough_value
    if base is not None:
        tb = N.new("ShaderNodeTexImage"); tb.image = base; tb.location = (-300, 200)
        L.new(tb.outputs["Color"], bsdf.inputs["Base Color"])
        if alpha_clip or alpha_blend:
            L.new(tb.outputs["Alpha"], bsdf.inputs["Alpha"])
            if alpha_clip:
                # glTF exporter recognises Round/ GreaterThan on alpha as MASK mode
                m = N.new("ShaderNodeMath"); m.operation = 'ROUND'; m.location = (0, -50)
                L.new(tb.outputs["Alpha"], m.inputs[0])
                L.new(m.outputs[0], bsdf.inputs["Alpha"])
            try:
                mat.surface_render_method = 'DITHERED' if alpha_clip else 'BLENDED'
            except Exception:
                pass
    if normal is not None:
        tn = N.new("ShaderNodeTexImage"); tn.image = normal; tn.location = (-300, -300)
        nm = N.new("ShaderNodeNormalMap"); nm.location = (0, -300)
        L.new(tn.outputs["Color"], nm.inputs["Color"]); L.new(nm.outputs[0], bsdf.inputs["Normal"])
    if rough is not None:
        tr = N.new("ShaderNodeTexImage"); tr.image = rough; tr.location = (-300, -50)
        L.new(tr.outputs["Color"], bsdf.inputs["Roughness"])
    return mat


def find_image_in_material(mat, hint=None):
    for n in mat.node_tree.nodes:
        if n.type == 'TEX_IMAGE' and n.image:
            nm = n.image.name.lower()
            if hint is None or hint in nm:
                return n.image
    return None


def resized_copy(img, size, name, char, grade=None):
    """Copy an MPFB texture, optionally colour-grade (fn(r,g,b)->(r,g,b)) and cap to size px."""
    tex_dir = os.path.join(mc.TEX_CACHE, char)
    os.makedirs(tex_dir, exist_ok=True)
    cp = img.copy()
    cp.name = name
    w, h = cp.size
    if max(w, h) > size:
        s = size / max(w, h)
        cp.scale(max(1, int(w * s)), max(1, int(h * s)))
    if grade is not None:
        import numpy as np
        px = np.empty(cp.size[0] * cp.size[1] * 4, dtype=np.float32)
        cp.pixels.foreach_get(px)
        px = px.reshape(-1, 4)
        px[:, :3] = grade(px[:, :3])
        cp.pixels.foreach_set(px.ravel())
    path = os.path.join(tex_dir, name + ".png")
    cp.filepath_raw = path
    cp.file_format = 'PNG'
    cp.save()
    return cp


# ------------------------------------------------------------------ LOD / export
def decimate(ob, ratio):
    md = ob.modifiers.new("Decimate", 'DECIMATE')
    md.ratio = ratio
    md.use_collapse_triangulate = True
    activate(ob)
    bpy.ops.object.modifier_move_to_index(modifier=md.name, index=0)
    bpy.ops.object.modifier_apply(modifier=md.name)


def export_glb(path, arm, meshes, morph=False, extra=(), vertex_color=False):
    """extra: non-mesh objects to include (socket empties parented to bones).
    morph: export shape keys as glTF morph targets (Elias face fatigue/hardness).
    vertex_color: export the active colour attribute as COLOR_0 (skin state mask)."""
    os.makedirs(os.path.dirname(path), exist_ok=True)
    for o in bpy.context.selected_objects:
        o.select_set(False)
    arm.select_set(True)
    for m in list(meshes) + list(extra):
        m.select_set(True)
    bpy.context.view_layer.objects.active = arm
    kw = dict(filepath=path, export_format='GLB', use_selection=True, export_apply=True,
              export_yup=True, export_skins=True, export_morph=morph, export_animations=False,
              export_materials='EXPORT', export_image_format='AUTO', export_texcoords=True,
              export_normals=True, export_tangents=False)
    if morph:
        kw.update(export_morph_normal=True, export_morph_tangent=False)
    extra_kw = {"export_all_influences": False}
    if vertex_color:
        extra_kw["export_vertex_color"] = 'ACTIVE'
    try:
        bpy.ops.export_scene.gltf(**kw, **extra_kw)
    except TypeError as e:
        print("WARN gltf kw fallback", e)
        try:
            bpy.ops.export_scene.gltf(**kw, export_colors=vertex_color)
        except TypeError:
            bpy.ops.export_scene.gltf(**kw)
    print("EXPORTED", path, os.path.getsize(path))


def relax_boundary(ob, iters=12, factor=0.5, min_loop=8):
    """Smooth open-edge loops (necklines, cuffs, cut edges) so face-level cuts don't leave staircases.
    Only boundary vertices move, along their loop; interior is untouched."""
    bm = bmesh.new(); bm.from_mesh(ob.data); bm.verts.ensure_lookup_table()
    bverts = [v for v in bm.verts if v.is_boundary]
    nb = {}
    for v in bverts:
        ns = [e.other_vert(v) for e in v.link_edges if e.is_boundary]
        if len(ns) == 2:
            nb[v.index] = (ns[0].index, ns[1].index)
    if len(nb) < min_loop:
        bm.free(); return 0
    co = {i: bm.verts[i].co.copy() for i in nb}
    for _ in range(iters):
        new = {}
        for i, (a, b) in nb.items():
            ca = co.get(a, bm.verts[a].co); cb = co.get(b, bm.verts[b].co)
            new[i] = co[i].lerp((ca + cb) * 0.5, factor)
        co = new
    # pull the first interior ring a little too, so the edge doesn't fold
    for i, c in co.items():
        v = bm.verts[i]
        d = c - v.co
        v.co = c
        for e in v.link_edges:
            o = e.other_vert(v)
            if not o.is_boundary:
                o.co += d * 0.35
    bm.to_mesh(ob.data); bm.free(); ob.data.update()
    return len(co)
