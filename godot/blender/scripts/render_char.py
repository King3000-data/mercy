"""Render Eevee turnarounds + face close-up of a saved character .blend.
blender -b godot/blender/<char>.blend --python godot/blender/scripts/render_char.py -- <char> [suffix]
"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import mercy_common as mc

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
char = argv[0]
suffix = argv[1] if len(argv) > 1 else ""
for o in list(bpy.data.objects):
    if o.type in ('LIGHT', 'CAMERA'):
        bpy.data.objects.remove(o)
meshes = [o for o in bpy.data.objects if o.type == 'MESH' and not o.hide_render]
h = max((o.matrix_world @ v.co).z for o in meshes for v in o.data.vertices)
arm = [o for o in bpy.data.objects if o.type == 'ARMATURE'][0]
head = arm.matrix_world @ arm.data.bones["head"].head_local
# ground plane (dark flagstone tone) so feet read
bpy.ops.mesh.primitive_plane_add(size=6, location=(0, 0, 0))
pl = bpy.context.active_object
m = bpy.data.materials.new("floor"); m.use_nodes = True
m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.05, 0.045, 0.04, 1)
m.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.9
pl.data.materials.append(m)
mc.setup_render()
mc.add_studio_lights(h)
mc.render_turnaround(char, height=h, extra_name=suffix)
mc.render_closeup(char, head.z + 0.09, name="face" + suffix)
mc.render_closeup(char, head.z + 0.09, name="face_side" + suffix, angle=75)
