"""Backdrop: real horizon terrain ring + real landmarks (as in 1300) at true bearing/distance.

    blender -b --factory-startup --python godot/blender/environment/scripts/build_backdrop.py -- [--no-render]

Inputs data/horizon_dem.npy (+-24 km, 120 m) and data/landmarks.json (fetch_horizon.py).
Outputs godot/assets/environment/backdrop/:
  horizon_ring.glb     terrain from 700 m to 24 km out (the near 800 m is the playable DEM), heights
                       relative to the piazza, decimated with distance; material "horizon_terrain"
                       (vertex colour: wooded ridges dark green-grey, fields ochre, valley floor lighter)
  lm_<id>.glb          landmark silhouette kits (low poly, 1300 state; only landmarks with
                       visible_from_walls == True are placed by Godot, the rest exist for other camera
                       positions / maps)
No fictional castle: the old "Count's castle on a crag" is removed from the game.
"""
import bpy, bmesh, json, math, os, sys, random
import numpy as np
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import env_lib as L  # noqa: E402

ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
NO_RENDER = "--no-render" in ARGS
D = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "data")
OUT = os.path.join(L.OUT_ENV, "backdrop")
os.makedirs(OUT, exist_ok=True)
grid = np.load(os.path.join(D, "horizon_dem.npy"))
hm = json.load(open(os.path.join(D, "horizon_dem.json")))
lms = json.load(open(os.path.join(D, "landmarks.json")))
local = json.load(open(os.path.join(D, "monteriggioni_dem.json")))
H0 = 266.7   # piazza height (build_village_layout.py prints the exact value; kept in sync by the layout JSON)
try:
    H0 = json.load(open(os.path.join(L.OUT_ENV, "village_layout.json")))["terrain"]["h0"]
except Exception:
    pass
HALF, STEP = hm["half_m"], hm["step_m"]


def h_at(x, y):
    c, r = (x + HALF) / STEP, (y + HALF) / STEP
    c0, r0 = max(0, min(grid.shape[1] - 2, int(c))), max(0, min(grid.shape[0] - 2, int(r)))
    fc, fr = c - c0, r - r0
    return float(grid[r0, c0] * (1 - fc) * (1 - fr) + grid[r0, c0 + 1] * fc * (1 - fr) + grid[r0 + 1, c0] * (1 - fc) * fr + grid[r0 + 1, c0 + 1] * fc * fr)


def horizon_ring():
    """Polar grid: 256 bearings x radii growing geometrically 390 m -> 24 km (the playable DEM is +-400 m)."""
    nb = 256
    radii = [390.0]
    while radii[-1] < HALF * 0.98:
        radii.append(min(HALF * 0.98, radii[-1] * 1.12))
    bm = bmesh.new()
    col = bm.loops.layers.color.new("Col")
    R = 6371000.0
    verts = []
    for r in radii:
        row = []
        for i in range(nb):
            a = 2 * math.pi * i / nb
            x, y = math.sin(a) * r, math.cos(a) * r
            z = h_at(x, y) - H0 - r * r * 0.87 / (2 * R) - (2.5 if r < 600 else 0.0)   # tuck under the playable terrain corners
            row.append(bm.verts.new((x, y, z)))
        verts.append(row)
    rng = random.Random(3)
    for j in range(len(radii) - 1):
        for i in range(nb):
            a, b = verts[j][i], verts[j][(i + 1) % nb]
            c, d = verts[j + 1][(i + 1) % nb], verts[j + 1][i]
            f = bm.faces.new((d, c, b, a))   # upward-facing (bearings run clockwise seen from above)
            for lp in f.loops:
                z = lp.vert.co.z + H0
                rng.seed(int(lp.vert.co.x // 400) * 7919 + int(lp.vert.co.y // 300))   # coherent patches, no per-loop checker
                # land cover by altitude (Montagnola/Chianti ridges wooded; Elsa/Staggia valleys farmed)
                if z > 420:
                    cc = (0.12, 0.16, 0.10)          # holm oak / chestnut woods
                elif z > 300:
                    cc = (0.20, 0.23, 0.13) if rng.random() < 0.6 else (0.36, 0.33, 0.20)   # mixed: olive + wood
                else:
                    cc = (0.42, 0.38, 0.24) if rng.random() < 0.7 else (0.30, 0.34, 0.18)   # fields (green wheat in March) + fallow
                lp[col] = (*cc, 1.0)
    me = bpy.data.meshes.new("horizon_ring")
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new("horizon_ring", me)
    bpy.context.scene.collection.objects.link(ob)
    m = bpy.data.materials.new("horizon_terrain")
    m.use_nodes = True
    vc = m.node_tree.nodes.new("ShaderNodeVertexColor")
    vc.layer_name = "Col"
    m.node_tree.links.new(vc.outputs["Color"], m.node_tree.nodes["Principled BSDF"].inputs["Base Color"])
    m.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 1.0
    me.materials.append(m)
    for p in me.polygons:
        p.use_smooth = True
    return ob


# ------------------------------------------------------------------ landmark silhouettes
def towers_town(name, n_towers, radius, h_range, seed, wall_h=8.0, dome=None, church=True):
    """Hill town silhouette: wall ring, roofs mass, tower-houses (square, merlon-less tops in Tuscany
    were common - flat/roofed), optional cathedral dome. Scale 1:1, seen from 9-17 km."""
    rng = random.Random(seed)
    objs = []
    # wall ring
    seg = 24
    for i in range(seg):
        a0, a1 = 2 * math.pi * i / seg, 2 * math.pi * (i + 1) / seg
        r = radius * (1 + 0.15 * math.sin(i * 1.7))
        p0 = Vector((math.cos(a0) * r, math.sin(a0) * r, 0))
        p1 = Vector((math.cos(a1) * r, math.sin(a1) * r, 0))
        mid = (p0 + p1) / 2
        ln = (p1 - p0).length
        b = L.box("w", (ln, 2.0, wall_h), (mid.x, mid.y, wall_h / 2 - 3), "city_wall", rot_z=math.atan2(p1.y - p0.y, p1.x - p0.x))
        objs.append(b)
    # roof mass (houses) - a few big blocks
    for i in range(int(radius / 12)):
        a = rng.uniform(0, 2 * math.pi)
        r = rng.uniform(0, radius * 0.8)
        objs.append(L.box("h", (rng.uniform(15, 35), rng.uniform(10, 20), rng.uniform(8, 13)), (math.cos(a) * r, math.sin(a) * r, 2), "roof_coppi_old", rot_z=rng.uniform(0, 3.14)))
    # tower-houses
    for i in range(n_towers):
        a = rng.uniform(0, 2 * math.pi)
        r = rng.uniform(0, radius * 0.75)
        h = rng.uniform(*h_range)
        w = rng.uniform(5, 8)
        objs.append(L.box("t", (w, w, h), (math.cos(a) * r, math.sin(a) * r, h / 2), "ashlar_coursed"))
    if church:
        objs.append(L.box("church", (14, 40, 18), (radius * 0.15, -radius * 0.1, 9), "ashlar_travertine"))
    if dome:
        objs.append(L.cyl("drum", dome * 0.9, dome * 0.5, (radius * 0.15, -radius * 0.1 + 8, 18 + dome * 0.25), "ashlar_travertine", seg=6))  # hexagonal drum (Siena)
        objs.append(L.cyl("dome", dome * 0.9, dome * 0.8, (radius * 0.15, -radius * 0.1 + 8, 18 + dome * 0.5 + dome * 0.4), "roof_coppi_old", seg=12, r2=dome * 0.12))
    return L.join(objs, name)


def abbey(name):
    """Abbadia a Isola: Romanesque abbey church (3 aisles, 3 apses, consecrated 1001), cloister,
    walled monastic enclosure (walled by Siena in the 14th c.? - kept low and partial: RECON)."""
    objs = [L.box("nave", (8, 34, 13), (0, 0, 6.5), "ashlar_travertine"),
            L.box("aisles", (17, 30, 7), (0, -2, 3.5), "rubble_wall"),
            L.cyl("apse", 4, 9, (0, 17, 4.5), "rubble_wall", seg=10),
            L.box("cloister", (30, 30, 7), (-20, 0, 3.5), "rubble_wall"),
            L.box("tower", (5, 5, 18), (6, -14, 9), "ashlar_coursed")]
    r, _ = L.gable_roof("roof", 8, 34, 13, 22, 0.4, 0.3, (0, 0, 0), "roof_coppi")
    objs.append(r)
    return L.join(objs, name)


def castle_small(name, h=16):
    """Castel Pietraio / Strove: a tower-house with a walled court and a few houses (real rural castelli)."""
    objs = [L.box("keep", (9, 9, h), (0, 0, h / 2), "ashlar_coursed"),
            L.box("court_wall", (30, 2, 7), (0, -14, 3.5), "city_wall"),
            L.box("court_wall2", (2, 28, 7), (-15, 0, 3.5), "city_wall"),
            L.box("house", (14, 9, 8), (8, 9, 4), "rubble_wall"),
            L.box("house2", (10, 8, 7), (-6, 10, 3.5), "rubble_wall")]
    return L.join(objs, name)


LM_BUILD = {
    "abbadia_a_isola": lambda: abbey("lm_abbadia_a_isola"),
    "castel_pietraio": lambda: castle_small("lm_castel_pietraio", 18),
    "strove": lambda: castle_small("lm_strove", 12),
    "san_gimignano": lambda: towers_town("lm_san_gimignano", 40, 220, (25, 54), 7),       # dozens of towers c.1300
    "colle_val_d_elsa": lambda: towers_town("lm_colle_val_d_elsa", 10, 260, (18, 30), 8),
    "siena": lambda: towers_town("lm_siena", 45, 700, (25, 45), 9, dome=12),               # Duomo dome 1264; NO Torre del Mangia (1338)
}


def main():
    L.reset_scene()
    ring = horizon_ring()
    L.export_glb([ring], os.path.join(OUT, "horizon_ring.glb"))
    stats = {"horizon_ring_tris": L.tris(ring)}
    placed = []
    for lm in lms["landmarks"]:
        if lm["id"] not in LM_BUILD:
            continue
        ob = LM_BUILD[lm["id"]]()
        L.export_glb([ob], os.path.join(OUT, f"lm_{lm['id']}.glb"))
        stats[lm["id"]] = L.tris(ob)
        z = h_at(lm["x"], lm["y"]) - H0 - (lm["x"] ** 2 + lm["y"] ** 2) * 0.87 / (2 * 6371000.0)
        placed.append({"id": lm["id"], "glb": f"res://assets/environment/backdrop/lm_{lm['id']}.glb",
                       "pos_godot": [lm["x"], round(z, 1), -lm["y"]], "visible_from_walls": lm["visible_from_walls"],
                       "distance_km": lm["distance_km"], "bearing_deg": lm["bearing_deg"], "name": lm["name"],
                       "keep_1300": lm["keep"], "omit_post_1300": lm["omit"]})
        ob.location = (lm["x"], lm["y"], z)
    json.dump({"note": "Real landmarks only (no fictional castle). Place only visible_from_walls == true by default.",
               "landmarks": placed, "stats": stats}, open(os.path.join(OUT, "backdrop.json"), "w"), indent=1)
    print("BACKDROP", stats)
    if not NO_RENDER:
        # panorama check from the walls toward San Gimignano / Abbadia (NW-W)
        L.render_setup((1600, 600))
        L.lighting("studio")
        cd = bpy.data.cameras.new("pano")
        cd.lens = 18
        cd.clip_end = 40000
        cam = bpy.data.objects.new("pano", cd)
        bpy.context.scene.collection.objects.link(cam)
        cam.location = (0, 0, 15)
        for nm, az in (("west", 280), ("southeast", 132)):
            cam.rotation_euler = (math.radians(88), 0, math.radians(-az))
            bpy.context.scene.camera = cam
            L.render(os.path.join(L.RENDERS, f"backdrop_{nm}.png"))


main()
