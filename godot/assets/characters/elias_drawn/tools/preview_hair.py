"""Workbench preview of the drawn hair on Elias's head (background render, no window).
    blender -b --factory-startup --python preview_hair.py -- <hair.glb> <out_prefix>"""
import bpy, sys, math
from mathutils import Vector

a = sys.argv[sys.argv.index("--") + 1:]
hair, outp = a[0], a[1]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=r"C:/Projects/Personal/Games/mercy/godot/assets/characters/elias/elias_modular.glb")
for o in list(bpy.data.objects):
    if o.type == "MESH" and o.name not in ("elias_body", "elias_eyes"):
        o.hide_render = True
bpy.ops.import_scene.gltf(filepath=hair)
sc = bpy.context.scene
sc.render.engine = "BLENDER_WORKBENCH"
sc.display.shading.light = "STUDIO"
sc.display.shading.color_type = "OBJECT"
sc.display.shading.show_cavity = True
sc.display.shading.show_object_outline = True
for o in bpy.data.objects:
    if o.type == "MESH":
        o.color = (0.12, 0.1, 0.12, 1) if "hair" in o.name else (0.85, 0.65, 0.5, 1)
sc.render.resolution_x = 700
sc.render.resolution_y = 700
cam = bpy.data.cameras.new("c")
cam.lens = 85
co = bpy.data.objects.new("c", cam)
sc.collection.objects.link(co)
sc.camera = co
tgt = Vector((0, -0.06, 1.63))
for name, ang in (("front", 0), ("q34", 35), ("side", 90), ("back", 180)):
    r = 0.85
    pos = tgt + Vector((math.sin(math.radians(ang)) * -r, -math.cos(math.radians(ang)) * r, 0.04))
    co.location = pos
    co.rotation_euler = (tgt - pos).to_track_quat("-Z", "Y").to_euler()
    sc.render.filepath = f"{outp}_{name}.png"
    bpy.ops.render.render(write_still=True)
print("PREVIEW done")
