"""Summarise the Monteriggioni OSM extract (walls, gates, buildings, streets) -> printed report
and data/monteriggioni_layout.json used by build_village_layout.py.
    py godot/blender/environment/scripts/inspect_village_data.py
"""
import json, math, os

D = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "data")
d = json.load(open(os.path.join(D, "monteriggioni_osm.json"), encoding="utf-8"))
print("keys", list(d.keys()))


def cen(p):
    return (sum(a for a, b in p) / len(p), sum(b for a, b in p) / len(p))


def area(p):
    return abs(sum(p[i][0] * p[(i + 1) % len(p)][1] - p[(i + 1) % len(p)][0] * p[i][1] for i in range(len(p)))) / 2


walls = [w for w in d["ways"] if w["tags"].get("barrier") in ("city_wall", "wall") or w["tags"].get("historic") in ("city_wall", "citywalls")]
for w in walls:
    p = w["pts"]
    ln = sum(math.dist(p[i], p[i + 1]) for i in range(len(p) - 1))
    c = cen(p)
    if math.hypot(*c) < 200:
        print("WALL", w["id"], len(p), round(ln), {k: v for k, v in w["tags"].items() if not k.startswith(("name:", "wiki"))})
for n in d["nodes"]:
    t = n["tags"]
    if any(k in t for k in ("barrier", "historic", "man_made", "amenity", "tourism")) and math.hypot(*n["pt"]) < 220:
        print("NODE", [round(v, 1) for v in n["pt"]], {k: v for k, v in t.items() if not k.startswith(("name:", "wiki"))})
B = [w for w in d["ways"] if "building" in w["tags"]]
inside = [w for w in B if math.hypot(*cen(w["pts"])) < 115]
print(len(B), "buildings total;", len(inside), "within 115 m")
for w in sorted(inside, key=lambda w: -area(w["pts"]))[:12]:
    print("BLD", w["id"], round(area(w["pts"])), [round(v) for v in cen(w["pts"])], {k: v for k, v in w["tags"].items() if not k.startswith(("name:", "wiki"))})
for w in d["ways"]:
    if "highway" in w["tags"] and math.hypot(*cen(w["pts"])) < 140:
        print("HWY", w["id"], w["tags"].get("highway"), w["tags"].get("name"), len(w["pts"]), [round(v) for v in cen(w["pts"])])
out = {"walls": [w["pts"] for w in walls if math.hypot(*cen(w["pts"])) < 200],
       "buildings": [{"id": w["id"], "pts": w["pts"], "tags": w["tags"]} for w in inside],
       "streets": [{"id": w["id"], "pts": w["pts"], "tags": w["tags"]} for w in d["ways"] if "highway" in w["tags"] and math.hypot(*cen(w["pts"])) < 140]}
json.dump(out, open(os.path.join(D, "monteriggioni_layout.json"), "w"), indent=0)
print("wrote layout json")
