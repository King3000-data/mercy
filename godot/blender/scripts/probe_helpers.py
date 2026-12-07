import sys, os
sys.path.insert(0, os.path.dirname(__file__))
import importlib, mercy_common as mc
import bpy
arm, body, parts = mc.build_human("Probe", {"gender": 1.0, "age": 0.3, "muscle": 0.5, "weight": 0.4},
                                  {"asian": 0.0, "caucasian": 0.9, "african": 0.1}, {},
                                  {"eyes": "high-poly.mhclo", "eyebrows": "eyebrow001.mhclo",
                                   "eyelashes": "eyelashes01.mhclo", "hair": "short02.mhclo",
                                   "teeth": "teeth_base.mhclo"},
                                  "middleage_caucasian_male/middleage_caucasian_male.mhmat")
sk = mc.mesh_from_body_group(body, "helper-skirt", "skirt")
ti = mc.mesh_from_body_group(body, "helper-tights", "tights")
print("SKIRT", len(sk.data.vertices), len(sk.data.polygons), sk.dimensions[:], "TIGHTS", len(ti.data.vertices), ti.dimensions[:])
zs = [v.co.z for v in sk.data.vertices]; print("skirt z", min(zs), max(zs))
zs = [v.co.z for v in ti.data.vertices]; print("tights z", min(zs), max(zs))
mat = bpy.data.materials.new("m"); mat.diffuse_color = (0.6, 0.2, 0.2, 1)
sk.location.x = 0.8; ti.location.x = -0.8
mc.setup_render(res=(1400, 900))
mc.add_studio_lights()
mc.render_turnaround("probe_helpers", views=("front", "side"), res=(1400, 900), height=2.6)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(os.environ.get("TMPDIR", "."), "probe2.blend"))
