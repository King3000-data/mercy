# Probe: build an MPFB human headless and list what we get.
import bpy, sys, importlib, addon_utils
mod = "bl_ext.user_default.mpfb"
addon_utils.enable(mod, default_set=True, persistent=True)
mpfb = importlib.import_module(mod)
from bl_ext.user_default.mpfb.services.humanservice import HumanService
bpy.ops.wm.read_factory_settings(use_empty=True) if False else None
for o in list(bpy.data.objects):
    bpy.data.objects.remove(o)
info = HumanService._create_default_human_info_dict()
info["name"] = "Probe"
info["phenotype"].update({"gender": 1.0, "age": 0.45, "muscle": 0.5, "weight": 0.45, "height": 0.5})
info["phenotype"]["race"] = {"asian": 0.0, "caucasian": 0.85, "african": 0.15}
info["rig"] = "game_engine"
info["eyes"] = "high-poly.mhclo"
info["eyebrows"] = "eyebrow001.mhclo"
info["eyelashes"] = "eyelashes01.mhclo"
info["teeth"] = "teeth_base.mhclo"
info["tongue"] = "tongue01.mhclo"
info["hair"] = "short02.mhclo"
info["proxy"] = ""
info["skin_mhmat"] = "middleage_caucasian_male/middleage_caucasian_male.mhmat"
info["skin_material_type"] = "GAMEENGINE"
info["eyes_material_type"] = "GAMEENGINE"
info["clothes_material_type"] = "GAMEENGINE"
info["targets"] = [{"target": "nose-hump-incr", "value": 0.4}]
s = HumanService.get_default_deserialization_settings()
s["subdiv_levels"] = 0
body = HumanService.deserialize_from_dict(info, s)
for o in bpy.data.objects:
    me = o.data if o.type == 'MESH' else None
    print("OBJ", o.name, o.type, o.parent.name if o.parent else None,
          len(me.polygons) if me else "", [m.name for m in o.material_slots] if me else "",
          [md.type for md in o.modifiers], (len(me.shape_keys.key_blocks) if me and me.shape_keys else 0))
arm = [o for o in bpy.data.objects if o.type == 'ARMATURE'][0]
print("BONES", [b.name for b in arm.data.bones])
print("DIMS", body.dimensions[:])
for o in bpy.data.objects:
    if o.type == 'MESH':
        for m in o.material_slots:
            if m.material and m.material.node_tree:
                print("MAT", o.name, m.material.name, [n.type for n in m.material.node_tree.nodes])
bpy.ops.wm.save_as_mainfile(filepath=sys.argv[-1])
