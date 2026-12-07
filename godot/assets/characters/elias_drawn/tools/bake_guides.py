"""Bake per-object painting guides for the drawn-look Elias (run headless in Blender 5.3).

  blender -b godot/blender/elias_modular.blend --factory-startup --python bake_guides.py -- <out_dir> [res]

For every mesh writes <out_dir>/<obj>_guide.png  (R = local AO (folds/creases), G = pointiness (convex/concave),
B = world-up facing) and <out_dir>/<obj>_uv.npz (triangle UVs, vertex positions/UVs for landmarks).
These are only GUIDES for where a painter would put fold shadows / ink; colour is authored in paint_textures.py.
"""
import bpy, sys, os
import numpy as np

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
OUT = argv[0]
RES = int(argv[1]) if len(argv) > 1 else 1024
os.makedirs(OUT, exist_ok=True)
SKIP = {"elias_coif"}

sc = bpy.context.scene
sc.render.engine = 'CYCLES'
sc.cycles.device = 'CPU'
sc.cycles.samples = 12
sc.cycles.use_denoising = False
sc.render.bake.margin = 6

# rest pose for the bake
for o in bpy.data.objects:
    if o.type == 'ARMATURE':
        o.data.pose_position = 'REST'


def guide_mat(img):
    m = bpy.data.materials.new("bake_guide")
    m.use_nodes = True
    nt = m.node_tree
    for n in list(nt.nodes):
        nt.nodes.remove(n)
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    em = nt.nodes.new("ShaderNodeEmission")
    ao = nt.nodes.new("ShaderNodeAmbientOcclusion")
    ao.only_local = True
    ao.samples = 16
    ao.inputs["Distance"].default_value = 0.06
    geo = nt.nodes.new("ShaderNodeNewGeometry")
    sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    comb = nt.nodes.new("ShaderNodeCombineColor")
    mr = nt.nodes.new("ShaderNodeMapRange")
    mr.inputs[1].default_value = -1.0
    mr.inputs[2].default_value = 1.0
    nt.links.new(geo.outputs["Normal"], sep.inputs[0])
    nt.links.new(sep.outputs["Z"], mr.inputs[0])
    nt.links.new(ao.outputs["AO"], comb.inputs[0])
    nt.links.new(geo.outputs["Pointiness"], comb.inputs[1])
    nt.links.new(mr.outputs[0], comb.inputs[2])
    nt.links.new(comb.outputs[0], em.inputs[0])
    nt.links.new(em.outputs[0], out.inputs[0])
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = img
    nt.nodes.active = tex
    return m


for o in bpy.data.objects:
    if o.type != 'MESH' or o.name in SKIP or len(o.data.vertices) == 0 or not o.data.uv_layers:
        continue
    me = o.data
    # landmark/uv data
    me.calc_loop_triangles()
    nt = len(me.loop_triangles)
    loops = np.zeros(nt * 3, np.int32)
    me.loop_triangles.foreach_get("loops", loops)
    uv = np.zeros(len(me.loops) * 2, np.float32)
    me.uv_layers.active.data.foreach_get("uv", uv)
    uv = uv.reshape(-1, 2)
    lv = np.zeros(len(me.loops), np.int32)
    me.loops.foreach_get("vertex_index", lv)
    co = np.zeros(len(me.vertices) * 3, np.float32)
    me.vertices.foreach_get("co", co)
    co = co.reshape(-1, 3)
    mw = np.array(o.matrix_world)
    cow = co @ mw[:3, :3].T + mw[:3, 3]
    vuv = np.zeros((len(me.vertices), 2), np.float32)
    vuv[lv] = uv
    np.savez_compressed(os.path.join(OUT, o.name + "_uv.npz"), tri_uv=uv[loops].reshape(-1, 3, 2),
                        co=cow, vuv=vuv)
    # bake
    img = bpy.data.images.new(o.name + "_guide", RES, RES, alpha=False, float_buffer=False)
    gm = guide_mat(img)
    saved = [s.material for s in o.material_slots]
    for s in o.material_slots:
        s.material = gm
    if not o.material_slots:
        me.materials.append(gm)
    for ob in bpy.context.view_layer.objects:
        ob.select_set(False)
    hidden = o.hide_get()
    o.hide_set(False)
    o.hide_render = False
    o.select_set(True)
    bpy.context.view_layer.objects.active = o
    try:
        bpy.ops.object.bake(type='EMIT', margin=6)
        img.filepath_raw = os.path.join(OUT, o.name + "_guide.png")
        img.file_format = 'PNG'
        img.save()
        print("BAKED", o.name, len(me.vertices))
    except Exception as e:
        print("BAKEFAIL", o.name, e)
    for s, m in zip(o.material_slots, saved):
        s.material = m
    o.hide_set(hidden)
print("DONE")
