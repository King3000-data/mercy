"""Drape a cloak with Blender cloth sim (the standard 'pattern + simulate + retopo' garment workflow).

Stage 1 (SETUP): build a collision proxy from the posed body + head and a cone-shaped cloak
pattern pinned at the neckline. Stage 2 (STEP): advance the sim in chunks (laptop-safe).
Stage 3 (FREEZE): bake the final frame into a clean mesh `elias_cloak_v3`.
Run with MODE set before exec: MODE = 'setup' | 'step' | 'freeze'.
"""
import bpy, bmesh, math
from mathutils import Vector

SC = bpy.context.scene
ARM = bpy.data.objects["Elias"]
Z_NECK, LEN = 1.47, 1.10          # neckline height, cloak length along the cone
COLS, ROWS = 56, 42
GAP = 165.0                          # front opening in degrees


def proxy():
    old = bpy.data.objects.get("COL_proxy")
    if old:
        bpy.data.objects.remove(old, do_unlink=True)
    dg = bpy.context.evaluated_depsgraph_get()
    bm = bmesh.new()
    for n in ("elias_bc_body", "mh_head"):
        o = bpy.data.objects[n]
        masks = [m for m in o.modifiers if m.type == "MASK"]
        for m in masks:
            m.show_viewport = False
        dg.update()
        tmp = bmesh.new()
        tmp.from_object(o, dg)
        tmp.transform(o.matrix_world)
        if n == "elias_bc_body":
            # forearms/hands out of collision so the cloak falls behind the arms
            gi = {g.index for g in o.vertex_groups
                  if any(k in g.name for k in ("lowerarm", "hand", "thumb", "index", "middle", "ring", "pinky"))}
            tmp.verts.ensure_lookup_table()
            dead = []
            for v in o.data.vertices:
                w = sum(e.weight for e in v.groups if e.group in gi)
                if w > 0.3:
                    dead.append(tmp.verts[v.index])
            bmesh.ops.delete(tmp, geom=dead, context="VERTS")
        me = bpy.data.meshes.new("tmp")
        tmp.to_mesh(me)
        tmp.free()
        bm.from_mesh(me)
        bpy.data.meshes.remove(me)
        for m in masks:
            m.show_viewport = True
    # drop small props far from the axis (buckler, boss) so the cloak doesn't hang on them
    seen, kill = set(), []
    for v in bm.verts:
        if v in seen:
            continue
        comp, stack = [], [v]
        seen.add(v)
        while stack:
            a = stack.pop()
            comp.append(a)
            for e in a.link_edges:
                b = e.other_vert(a)
                if b not in seen:
                    seen.add(b)
                    stack.append(b)
        c = sum((a.co for a in comp), Vector()) / len(comp)
        if len(comp) < 1500 and (math.hypot(c.x, c.y) > 0.26 or (abs(c.x) > 0.2 and c.z < 1.2)):
            kill += comp
    kill = set(kill) | {v for v in bm.verts if v.co.z < 0.55}
    bmesh.ops.delete(bm, geom=list(kill), context="VERTS")
    me = bpy.data.meshes.new("COL_proxy")
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new("COL_proxy", me)
    SC.collection.objects.link(ob)
    ob.modifiers.new("Collision", "COLLISION")
    ob.collision.thickness_outer = 0.012
    ob.collision.cloth_friction = 8.0
    ob.hide_render = True
    ob.display_type = "WIRE"
    ob.hide_set(True)
    print("proxy tris", len(me.polygons), "removed", len(kill))


def pattern():
    old = bpy.data.objects.get("CLOAK_sim")
    if old:
        bpy.data.objects.remove(old, do_unlink=True)
    bm = bmesh.new()
    grid = []
    a0, a1 = -(180 - GAP / 2), (180 - GAP / 2)   # angle 0 = straight back (+Y)
    for r in range(ROWS + 1):
        d = LEN * r / ROWS
        row = []
        for c in range(COLS + 1):
            a = math.radians(a0 + (a1 - a0) * c / COLS)
            # neckline ellipse, then a steep cone that clears the shoulders, then near-vertical
            rad = 0.105 + min(d, 0.16) * 1.9 + max(0.0, d - 0.16) * 0.09
            x = math.sin(a) * rad * 1.08
            y = math.cos(a) * rad * 0.92 - 0.01
            z = Z_NECK + 0.02 - (min(d, 0.16) * 0.55 + max(0.0, d - 0.16) * 0.995)
            row.append(bm.verts.new((x, y, z)))
        grid.append(row)
    for r in range(ROWS):
        for c in range(COLS):
            bm.faces.new((grid[r][c], grid[r][c + 1], grid[r + 1][c + 1], grid[r + 1][c]))
    me = bpy.data.meshes.new("CLOAK_sim")
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new("CLOAK_sim", me)
    SC.collection.objects.link(ob)
    pin = ob.vertex_groups.new(name="pin")
    n = COLS + 1
    pin.add(list(range(n)), 1.0, "REPLACE")
    pin.add(list(range(n, 2 * n)), 0.6, "REPLACE")
    cl = ob.modifiers.new("Cloth", "CLOTH")
    s = cl.settings
    s.quality = 7
    s.mass = 0.35                       # wool
    s.tension_stiffness = 40
    s.compression_stiffness = 40
    s.shear_stiffness = 8
    s.bending_stiffness = 3.0           # low = many soft folds
    s.air_damping = 8.0
    s.vertex_group_mass = "pin"
    s.pin_stiffness = 1.0
    cs = cl.collision_settings
    cs.collision_quality = 4
    cs.distance_min = 0.006
    cs.use_self_collision = globals().get("SELF", False)
    cs.self_distance_min = 0.004
    cl.point_cache.frame_start = 1
    cl.point_cache.frame_end = 250
    mat = bpy.data.materials.get("CloakV2") or bpy.data.materials.new("CloakV2")
    me.materials.append(mat)
    for f in me.polygons:
        f.use_smooth = True
    for n_ in ("elias_cloak_v2", "elias_mantle_v2"):
        o = bpy.data.objects.get(n_)
        if o:
            o.hide_set(True)
    SC.frame_set(1)
    print("pattern verts", len(me.vertices))


def step(n=20):
    f0 = SC.frame_current
    for f in range(f0 + 1, f0 + n + 1):
        SC.frame_set(f)
    print("frame", SC.frame_current)


def freeze():
    ob = bpy.data.objects["CLOAK_sim"]
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(ob.evaluated_get(dg))
    old = bpy.data.objects.get("elias_cloak_v3")
    if old:
        bpy.data.objects.remove(old, do_unlink=True)
    out = bpy.data.objects.new("elias_cloak_v3", me)
    SC.collection.objects.link(out)
    out.matrix_world = ob.matrix_world
    ob.hide_set(True)
    print("frozen", len(me.vertices), "verts", sum(len(p.vertices) - 2 for p in me.polygons), "tris")


MODE = globals().get("MODE", "setup")
if MODE == "setup":
    proxy()
    pattern()
elif MODE == "step":
    step(globals().get("N", 20))
elif MODE == "freeze":
    freeze()
