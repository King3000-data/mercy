"""Blender: export a cast GLB's skin mesh (rest pose) + eye centres for paint_face.py.
  blender -b --factory-startup --python export_face_mesh.py -- <in.glb> <out.npz>
tri_uv (T,3,2), tri_co (T,3,3), tri_n (T,3,3) in Blender Z-up metres (character faces -Y); eyes (2,3) [left(+x), right]."""
import bpy, sys
import numpy as np

a = sys.argv[sys.argv.index("--") + 1:]
for o in list(bpy.data.objects):
    bpy.data.objects.remove(o, do_unlink=True)
bpy.ops.import_scene.gltf(filepath=a[0])
for o in bpy.data.objects:
    if o.type == 'ARMATURE':
        o.data.pose_position = 'REST'
bpy.context.view_layer.update()


def matnames(o):
    return " ".join((m.name.lower() if m else "") for m in o.data.materials)


skin = eyes = None
for o in bpy.data.objects:
    if o.type != 'MESH':
        continue
    mn = matnames(o)
    print("MESH", o.name, "mats:", mn, "verts", len(o.data.vertices))
    if "eyes" in mn or o.name.lower().endswith("eyes"):
        eyes = eyes or o
    elif "skin" in mn and "lod" not in o.name.lower() and (skin is None or len(o.data.vertices) > len(skin.data.vertices)):
        skin = o
me = skin.data
me.calc_loop_triangles()
nt = len(me.loop_triangles)
loops = np.zeros(nt * 3, np.int32); me.loop_triangles.foreach_get("loops", loops)
verts = np.zeros(nt * 3, np.int32); me.loop_triangles.foreach_get("vertices", verts)
uv = np.zeros(len(me.loops) * 2, np.float32); me.uv_layers.active.data.foreach_get("uv", uv); uv = uv.reshape(-1, 2)
co = np.zeros(len(me.vertices) * 3, np.float32); me.vertices.foreach_get("co", co); co = co.reshape(-1, 3)
nn = np.zeros(len(me.vertices) * 3, np.float32); me.vertices.foreach_get("normal", nn); nn = nn.reshape(-1, 3)
mw = np.array(skin.matrix_world)
cow = co @ mw[:3, :3].T + mw[:3, 3]
nw = nn @ mw[:3, :3].T
nw /= np.linalg.norm(nw, axis=1, keepdims=True) + 1e-9
ec = np.zeros((2, 3), np.float32)
if eyes:
    ev = np.array([eyes.matrix_world @ v.co for v in eyes.data.vertices], np.float32)
    ec[0] = ev[ev[:, 0] > 0].mean(0)
    ec[1] = ev[ev[:, 0] <= 0].mean(0)
img = ""
for m in skin.data.materials:
    if m and m.use_nodes:
        for n in m.node_tree.nodes:
            if n.type == 'TEX_IMAGE' and n.image:
                img = n.image.filepath or n.image.name
                break
np.savez_compressed(a[1], tri_uv=uv[loops].reshape(-1, 3, 2), tri_co=cow[verts].reshape(-1, 3, 3),
                    tri_n=nw[verts].reshape(-1, 3, 3), eyes=ec)
print("SKIN", skin.name, nt, "EYES", ec.tolist(), "IMG", img)
