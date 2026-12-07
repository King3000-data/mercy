"""Write godot/scenes/env_test/monteriggioni_1300.tscn (static parts) from the layout JSON:
root (env_kit.gd, mode=village) + HistoryCollectibles (Marker3D, group history_collectible)
+ MainLane (Path3D: Via Primo Maggio gate to gate, the 2.5D gameplay rail) + PlayerSpawn markers.
Terrain, kit, vegetation, collision are built at runtime by env_kit.gd from the same JSON.
    py godot/blender/environment/scripts/make_monteriggioni_scene.py
"""
import json, math, os

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", ".."))
lay = json.load(open(os.path.join(ROOT, "assets", "environment", "monteriggioni_1300_layout.json")))
pts = lay["main_lane"]["points"]
data = []
for x, y, z in pts:
    data += [0, 0, 0, 0, 0, 0, x, y + 0.05, z]
fmt = lambda v: ("%.3f" % v).rstrip("0").rstrip(".") if isinstance(v, float) else str(v)
L = ['[gd_scene load_steps=3 format=3]', '',
     '[ext_resource type="Script" path="res://scenes/env_test/env_kit.gd" id="1"]', '',
     '[sub_resource type="Curve3D" id="Curve3D_lane"]',
     '_data = {', '"points": PackedVector3Array(%s),' % ", ".join(fmt(float(v)) for v in data),
     '"tilts": PackedFloat32Array(%s)' % ", ".join("0" for _ in pts), '}', 'point_count = %d' % len(pts), '',
     '[node name="Monteriggioni1300" type="Node3D"]', 'script = ExtResource("1")', 'mode = "village"', '',
     '[node name="MainLane" type="Path3D" parent="."]',
     'curve = SubResource("Curve3D_lane")',
     'metadata/_note = "Via Primo Maggio, 272 m: outside Porta Franca/Romea (start, east) -> piazza and Santa Maria Assunta -> outside Porta Fiorentina/San Giovanni (end, west). Points sampled every 2 m on the terrain (y = ground + 5 cm). Side-on camera: look along the lane normal."', '']
def marker(name, pos, parent=".", groups=None, meta=None):
    g = (' groups=[%s]' % ", ".join('"%s"' % x for x in groups)) if groups else ""
    out = [f'[node name="{name}" type="Marker3D" parent="{parent}"{g}]',
           'transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, %s, %s, %s)' % tuple(fmt(float(v)) for v in pos)]
    for k, v in (meta or {}).items():
        out.append(f"metadata/{k} = {json.dumps(v)}")
    return out + [""]
L += marker("PlayerSpawn_PortaFranca", [pts[6][0], pts[6][1] + 1.0, pts[6][2]], groups=["player_spawn"], meta={"id": "porta_franca_outside"})
mid = min(range(len(pts)), key=lambda i: math.dist((pts[i][0], pts[i][2]), (-8.0, -5.0)))
L += marker("PlayerSpawn_Piazza", [pts[mid][0], pts[mid][1] + 1.0, pts[mid][2]], groups=["player_spawn"], meta={"id": "piazza"})
L += ['[node name="HistoryCollectibles" type="Node3D" parent="."]',
      'metadata/_note = "Real-history collectible spots. Group history_collectible; metadata id/title/status (S sourced, U interpretation)/where."', '']
for c in lay["history_collectibles"]:
    L += marker(c["id"], c["pos"], "HistoryCollectibles", ["history_collectible"], {"id": c["id"], "title": c["title"], "status": c["status"], "where": c["where"]})
p = os.path.join(ROOT, "scenes", "env_test", "monteriggioni_1300.tscn")
open(p, "w", newline="\n").write("\n".join(L))
print("wrote", p, len(pts), "lane pts")
