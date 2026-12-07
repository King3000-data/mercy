"""Checks: lane length, which pieces intrude on the main lane (gameplay strip must stay clear).
    py godot/blender/environment/scripts/check_lane.py
"""
import json, math, os
ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", ".."))
lay = json.load(open(os.path.join(ROOT, "assets", "environment", "monteriggioni_1300_layout.json")))
pts = lay["main_lane"]["points"]
print("lane", len(pts), "pts, length", round(sum(math.dist(a, b) for a, b in zip(pts, pts[1:]))), "m; start", pts[0], "end", pts[-1])
HALF = {"house_bottega": 4.6, "house_long": 4.6, "house_tower": 3.8, "house_small": 3.0, "house_mason": 4.6, "well": 1.3,
        "mason_yard": 4.0, "garden": 4.5, "church_santa_maria_assunta": 5.5}
bad = []
for e in lay["pieces"]:
    k = e["piece"].replace("monteriggioni_", "")
    if k not in HALF:
        continue
    d = min(math.dist((e["pos"][0], e["pos"][2]), (p[0], p[2])) for p in pts)
    if d < HALF[k] + 1.5:
        bad.append((k, round(d, 1), e["pos"]))
print("intruding", len(bad))
for b in sorted(bad, key=lambda x: x[1]):
    print(" ", b)
