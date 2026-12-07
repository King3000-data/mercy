"""Export per-mesh triangle UVs + rest-pose world positions/normals for the texture painter (fast, no bake).
  blender -b elias_modular.blend --factory-startup --python export_mesh_data.py -- <out_dir>
Writes <out_dir>/<obj>_mesh.npz : tri_uv (T,3,2), tri_co (T,3,3), tri_n (T,3,3) (Blender Z-up, metres)."""
import bpy, sys, os
import numpy as np

OUT = sys.argv[sys.argv.index("--") + 1]
os.makedirs(OUT, exist_ok=True)
for o in bpy.data.objects:
    if o.type == 'ARMATURE':
        o.data.pose_position = 'REST'
bpy.context.view_layer.update()
dg = bpy.context.evaluated_depsgraph_get()
for o in bpy.data.objects:
    if o.type != 'MESH' or len(o.data.vertices) == 0 or not o.data.uv_layers:
        continue
    me = o.data
    me.calc_loop_triangles()
    nt = len(me.loop_triangles)
    loops = np.zeros(nt * 3, np.int32)
    me.loop_triangles.foreach_get("loops", loops)
    verts = np.zeros(nt * 3, np.int32)
    me.loop_triangles.foreach_get("vertices", verts)
    uv = np.zeros(len(me.loops) * 2, np.float32)
    me.uv_layers.active.data.foreach_get("uv", uv)
    uv = uv.reshape(-1, 2)
    co = np.zeros(len(me.vertices) * 3, np.float32)
    me.vertices.foreach_get("co", co)
    co = co.reshape(-1, 3)
    nn = np.zeros(len(me.vertices) * 3, np.float32)
    me.vertices.foreach_get("normal", nn)
    nn = nn.reshape(-1, 3)
    mw = np.array(o.matrix_world)
    cow = co @ mw[:3, :3].T + mw[:3, 3]
    nw = nn @ mw[:3, :3].T
    nw /= np.linalg.norm(nw, axis=1, keepdims=True) + 1e-9
    np.savez_compressed(os.path.join(OUT, o.name + "_mesh.npz"), tri_uv=uv[loops].reshape(-1, 3, 2),
                        tri_co=cow[verts].reshape(-1, 3, 3), tri_n=nw[verts].reshape(-1, 3, 3))
    print("MESH", o.name, nt)
print("DONE")
