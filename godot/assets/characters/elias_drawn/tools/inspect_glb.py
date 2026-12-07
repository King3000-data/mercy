import bpy, sys, mathutils
GLB = r"C:/Projects/Personal/Games/mercy/godot/assets/characters/elias/elias_modular.glb"
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=GLB)
for o in bpy.data.objects:
    if o.type == "MESH" and any(k in o.name for k in ("hair", "body", "hood", "eyes")):
        ws = [o.matrix_world @ v.co for v in o.data.vertices]
        mn = mathutils.Vector((min(v.x for v in ws), min(v.y for v in ws), min(v.z for v in ws)))
        mx = mathutils.Vector((max(v.x for v in ws), max(v.y for v in ws), max(v.z for v in ws)))
        print("MESH", o.name, len(ws), "min", tuple(round(c, 4) for c in mn), "max", tuple(round(c, 4) for c in mx),
              "parent", o.parent.name if o.parent else None, "vg", len(o.vertex_groups))
    if o.type == "ARMATURE":
        print("ARM", o.name, o.matrix_world)
        for b in o.data.bones:
            if any(k in b.name.lower() for k in ("cloak", "cape", "robe", "hood")):
                print("CLOTHBONE", b.name)
            if any(k in b.name.lower() for k in ("head", "neck", "spine", "hips", "pelvis", "upperarm", "thigh", "clavicle")):
                print("BONE", b.name, tuple(round(c, 4) for c in (o.matrix_world @ b.head_local)),
                      tuple(round(c, 4) for c in (o.matrix_world @ b.tail_local)))
