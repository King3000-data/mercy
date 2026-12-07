"""Monteriggioni c.1300 layout -> godot/assets/environment/village_layout.json
    py godot/blender/environment/scripts/build_village_layout.py

Inputs (all in the local metric frame, origin 43.38998 N 11.22374 E, +X east, +Y north):
  data/monteriggioni_layout.json   OSM (ODbL): city wall polygon (way 376812997), building
                                   footprints, streets
  data/monteriggioni_dem.npy/json  terrain heights, 2 m grid (AWS Terrain Tiles)
Output frame = Godot: x = east, z = -north, y = up (metres, heights relative to the piazza).

KNOWN (sources in godot/docs/village-research.md): wall line, two gates at the ends of the
main street, the pieve's footprint and orientation on the piazza, the main street line,
the hilltop terrain, 14 towers (the ring today; number in 1300 unknown, 14-15).
RECONSTRUCTED (flagged in the JSON with "recon": true): which plots were built up in 1300,
house types per plot, tower spacing (evenly spaced, skipping gates), gardens, the well in the
piazza (a public well/cistern is attested later; position from the modern well head),
vegetation distribution outside the walls.
"""
import json, math, os, random
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
D = os.path.join(HERE, "..", "data")
GODOT = os.path.normpath(os.path.join(HERE, "..", "..", ".."))
OUT = os.path.join(GODOT, "assets", "environment", "monteriggioni_1300_layout.json")
rng = random.Random(1300)

lay = json.load(open(os.path.join(D, "monteriggioni_layout.json")))
dem = np.load(os.path.join(D, "monteriggioni_dem.npy"))
meta = json.load(open(os.path.join(D, "monteriggioni_dem.json")))
OX, OY = meta["origin_xy"]
STEP = meta["step_m"]


def h_at(x, y):
    """Bilinear DEM height at local (x east, y north)."""
    c = (x - OX) / STEP
    r = (y - OY) / STEP
    c0, r0 = int(math.floor(c)), int(math.floor(r))
    c0 = max(0, min(dem.shape[1] - 2, c0))
    r0 = max(0, min(dem.shape[0] - 2, r0))
    fc, fr = c - c0, r - r0
    a = dem[r0, c0] * (1 - fc) + dem[r0, c0 + 1] * fc
    b = dem[r0 + 1, c0] * (1 - fc) + dem[r0 + 1, c0 + 1] * fc
    return float(a * (1 - fr) + b * fr)


H0 = h_at(-7, 15)   # piazza level in front of the church = y 0


def G(x, y, h=None):
    """local -> Godot position"""
    return [round(x, 2), round((h_at(x, y) if h is None else h) - H0, 2), round(-y, 2)]


def yaw_facing(dx, dy):
    """Godot Y rotation (radians) so the piece's front (+Z in Godot = -Y Blender) faces local dir (dx,dy).
    Godot forward of piece = +Z(godot) = -north. Direction (dx,dy) in local -> godot (dx, -dy)."""
    return round(math.atan2(dx, -dy), 4)


def poly_area(p):
    return abs(sum(p[i][0] * p[(i + 1) % len(p)][1] - p[(i + 1) % len(p)][0] * p[i][1] for i in range(len(p)))) / 2


def inside(pt, poly):
    x, y = pt
    c = False
    for i in range(len(poly)):
        x1, y1 = poly[i]
        x2, y2 = poly[(i + 1) % len(poly)]
        if (y1 > y) != (y2 > y) and x < (x2 - x1) * (y - y1) / (y2 - y1 + 1e-12) + x1:
            c = not c
    return c


def min_rect(p):
    """Oriented bounding box: (cx, cy, length, width, angle of long axis)."""
    best = None
    for i in range(len(p)):
        x1, y1 = p[i]
        x2, y2 = p[(i + 1) % len(p)]
        a = math.atan2(y2 - y1, x2 - x1)
        ca, sa = math.cos(-a), math.sin(-a)
        xs = [x * ca - y * sa for x, y in p]
        ys = [x * sa + y * ca for x, y in p]
        ar = (max(xs) - min(xs)) * (max(ys) - min(ys))
        if best is None or ar < best[0]:
            mx, my = (max(xs) + min(xs)) / 2, (max(ys) + min(ys)) / 2
            cx, cy = mx * math.cos(a) - my * math.sin(a), mx * math.sin(a) + my * math.cos(a)
            L, W = max(xs) - min(xs), max(ys) - min(ys)
            ang = a if L >= W else a + math.pi / 2
            best = (ar, cx, cy, max(L, W), min(L, W), ang)
    return best[1:]


# ------------------------------------------------------------------ walls, towers, gates
wall = max(lay["walls"], key=len)
if wall[0] == wall[-1]:
    wall = wall[:-1]
# wall is traced on the outer face incl. towers; we use it as the curtain line
seglen = [math.dist(wall[i], wall[(i + 1) % len(wall)]) for i in range(len(wall))]
perim = sum(seglen)
cx = sum(p[0] for p in wall) / len(wall)
cy = sum(p[1] for p in wall) / len(wall)


def along(s):
    s %= perim
    for i, L in enumerate(seglen):
        if s <= L:
            a, b = wall[i], wall[(i + 1) % len(wall)]
            t = s / L if L else 0
            return (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t), (b[0] - a[0], b[1] - a[1])
        s -= L
    return tuple(wall[0]), (1, 0)


def s_of_point(pt):
    best, bs, acc = 1e9, 0, 0
    for i, L in enumerate(seglen):
        a, b = wall[i], wall[(i + 1) % len(wall)]
        ab = (b[0] - a[0], b[1] - a[1])
        t = max(0, min(1, ((pt[0] - a[0]) * ab[0] + (pt[1] - a[1]) * ab[1]) / (L * L + 1e-9)))
        q = (a[0] + ab[0] * t, a[1] + ab[1] * t)
        d = math.dist(q, pt)
        if d < best:
            best, bs = d, acc + t * L
        acc += L
    return bs


# Real gates at the two ends of the main street (Via Primo Maggio, OSM): Porta Franca / Porta Romea at the
# ESE end (the road south-east to Siena and Rome), Porta Fiorentina / Porta San Giovanni at the WNW end
# (the road north to Florence). The western gate's rivellino is not modelled (date uncertain).
GATES = {"porta_franca_romea": (47.0, -16.5), "porta_fiorentina_san_giovanni": (-136.0, 59.5)}
gate_s = {k: s_of_point(v) for k, v in GATES.items()}
pieces = []


def add(piece, x, y, yaw, recon=False, note="", h=None, burnt_variant=None):
    e = {"piece": "monteriggioni_" + piece, "pos": G(x, y, h), "yaw": yaw}
    if recon:
        e["recon"] = True
    if note:
        e["note"] = note
    if burnt_variant:
        e["burnt"] = "monteriggioni_" + burnt_variant
    pieces.append(e)


def outward(dx, dy, px, py):
    """normal of the wall direction pointing away from the town centre"""
    n = (dy, -dx)
    ln = math.hypot(*n) or 1
    n = (n[0] / ln, n[1] / ln)
    if (px - cx) * n[0] + (py - cy) * n[1] < 0:
        n = (-n[0], -n[1])
    return n


SEG = 6.0
s = 0.0
k = 0
while s < perim:
    near_gate = min(min(abs(s - gs), perim - abs(s - gs)) for gs in gate_s.values())
    (px, py), (dx, dy) = along(s + SEG / 2)
    if near_gate > 6.0:
        n = outward(dx, dy, px, py)
        # wall piece: front (outer face, Blender -Y) must face outward
        add("wall_segment", px - n[0] * 0.9, py - n[1] * 0.9, yaw_facing(*n), burnt_variant="wall_segment_burnt")
    s += SEG
    k += 1
# towers: 14, evenly spaced, kept > 18 m from gates
N_T = 14
placed = 0
offset = (gate_s["porta_franca_romea"] + perim / (N_T + 2) / 2)
cands = [(offset + i * perim / N_T) % perim for i in range(N_T)]
for st in cands:
    for gs in gate_s.values():
        if min(abs(st - gs), perim - abs(st - gs)) < 18:
            st = (st + 18) % perim
    (px, py), (dx, dy) = along(st)
    n = outward(dx, dy, px, py)
    add("tower", px - n[0] * 0.9, py - n[1] * 0.9, yaw_facing(*n), recon=True, note="tower count = today's 14; spacing reconstructed")
for name, gs in gate_s.items():
    (px, py), (dx, dy) = along(gs)
    n = outward(dx, dy, px, py)
    add("gate", px - n[0] * 1.5, py - n[1] * 1.5, yaw_facing(*n), note=name)

# ------------------------------------------------------------------ church (footprint way 119205979)
ch = next(b for b in lay["buildings"] if b["tags"].get("building") == "church")
ccx, ccy, cl, cw, ca = min_rect(ch["pts"])
# facade faces the piazza: of the two long-axis directions pick the one pointing toward the piazza centre (-8, -10)
d1 = (math.cos(ca), math.sin(ca))
pz = (-8.0, -12.0)
if (pz[0] - ccx) * d1[0] + (pz[1] - ccy) * d1[1] < 0:
    d1 = (-d1[0], -d1[1])
church_info = {"centroid_local": [round(ccx, 2), round(ccy, 2)], "osm_len": round(cl, 2), "osm_w": round(cw, 2),
               "facade_dir_local": [round(d1[0], 3), round(d1[1], 3)]}
# kit church_santa_maria_assunta is centred on its 20.2 m footprint (nave 14.6 + scarsella 5.6)
add("church_santa_maria_assunta", ccx, ccy, yaw_facing(*d1), note="Santa Maria Assunta (real), OSM way 119205979",
    burnt_variant="church_santa_maria_assunta_burnt")

# ------------------------------------------------------------------ houses on OSM plots
HOUSES = [  # (piece, length along street, depth)
    ("house_bottega", 6.0, 8.0), ("house_long", 9.0, 7.0), ("house_tower", 5.0, 6.5), ("house_small", 5.0, 5.0), ("house_mason", 7.0, 8.0)]
street = []
for st in lay["streets"]:
    if st["tags"].get("name") in ("Via Primo Maggio", "Piazza Dante Alighieri", "Via Giacomo Matteotti", "Via del Tricolore", "Via Ava dei Lambardi"):
        street += st["pts"]


def nearest_street_dir(x, y):
    best = min(street, key=lambda p: math.dist(p, (x, y)))
    return (best[0] - x, best[1] - y)


mason_done = False
for b in lay["buildings"]:
    if b["tags"].get("building") == "church":
        continue
    p = b["pts"]
    bx, by, bl, bw, ba = min_rect(p)
    if not inside((bx, by), wall):
        continue
    ar = poly_area(p)
    if ar < 25:
        continue
    # split large modern blocks into medieval-width plots (5-9 m frontages)
    n_plots = max(1, int(round(bl / 7.5)))
    ax = (math.cos(ba), math.sin(ba))
    for i in range(n_plots):
        t = (i + 0.5) / n_plots - 0.5
        px, py = bx + ax[0] * t * bl, by + ax[1] * t * bl
        sdx, sdy = nearest_street_dir(px, py)
        # face the street: front normal = perpendicular to the long axis, toward the street
        nrm = (-ax[1], ax[0])
        if nrm[0] * sdx + nrm[1] * sdy < 0:
            nrm = (-nrm[0], -nrm[1])
        if not mason_done and math.dist((px, py), (-30, 10)) < 30:
            piece = "house_mason"
            mason_done = True
        else:
            piece = rng.choice(["house_bottega", "house_bottega", "house_long", "house_tower", "house_small"])
        burnt = {"house_bottega": "house_bottega_burnt", "house_long": "house_long_burnt", "house_tower": "house_tower_burnt"}.get(piece)
        add(piece, px, py, yaw_facing(*nrm), recon=True, note=f"OSM plot {b['id']}", burnt_variant=burnt)

# ------------------------------------------------------------------ piazza, well, yard, gardens
add("well", -18.4, -5.2, 0.0, recon=True, note="modern well-head position (OSM node man_made=water_well)")
add("mason_yard", -36.0, -2.0, yaw_facing(1, 0), recon=True, note="Tomas's yard (story), next to the mason's house")
# gardens (orti) in the open areas inside the walls that are unbuilt in OSM (N and S of the main street)
for (gx, gy) in ((-60, 70), (-85, 70), (-40, 60), (-20, 60), (-75, -30), (-50, -45), (-100, 20), (10, 40), (-110, 45)):
    if inside((gx, gy), wall):
        if all(math.dist((gx, gy), (e["pos"][0], -e["pos"][2])) > 9 for e in pieces if "house" in e["piece"]):
            add("garden", gx, gy, rng.uniform(-0.3, 0.3), recon=True, note="orto (reconstructed)")

# ------------------------------------------------------------------ farms, terraces, fields outside the walls
# The hill below the walls in 1300: poderi with olive and vine on dry-stone terraces (south/west sunny
# slopes), cereal fields on the gentler ground, woods (holm oak, chestnut) on the north slope. Layout
# of individual plots is RECONSTRUCTED; land use by aspect/slope follows the Sienese contado pattern.
def grad(x, y, d=3.0):
    gx = (h_at(x + d, y) - h_at(x - d, y)) / (2 * d)
    gy = (h_at(x, y + d) - h_at(x, y - d)) / (2 * d)
    return gx, gy


def ag_zone(x, y):
    """'terrace' (olive/vine), 'field', 'wood', or None."""
    r = math.hypot(x - cx, y - cy)
    if r < 115 or r > 360 or inside((x, y), wall):
        return None
    gx, gy = grad(x, y)
    sl = math.hypot(gx, gy)
    aspect_south = -gy / (sl + 1e-6)           # +1 = slope faces south
    if aspect_south < -0.15 and r > 140:
        return "wood"
    if sl > 0.07:
        return "terrace"
    return "field"


def far_from_wall(x, y, m):
    return all(math.dist(p, (x, y)) >= m for p in wall) and not inside((x, y), wall)


terraces = []
STEP_H = 1.6
for gx_ in range(-360, 260, 5):
    for gy_ in range(-340, 300, 5):
        x, y = float(gx_), float(gy_)
        if ag_zone(x, y) != "terrace" or not far_from_wall(x, y, 22):
            continue
        g1, g2 = grad(x, y)
        sl = math.hypot(g1, g2)
        ux, uy = g1 / sl, g2 / sl                       # uphill unit vector
        lv = math.floor(h_at(x, y) / STEP_H)
        xd, yd = x - ux * 2.5, y - uy * 2.5
        if math.floor(h_at(xd, yd) / STEP_H) < lv:      # a contour step lies between p and downhill
            mx, my = (x + xd) / 2, (y + yd) / 2
            # wall front (-Y Blender = +Z Godot) faces downhill
            add("terrace_wall", mx, my, yaw_facing(-ux, -uy), recon=True)
            terraces.append((mx, my))
# farmhouses (poderi): a few on spurs below the walls, each with its threshing floor
FARMS = [(-215, -120), (-260, 40), (150, -150), (60, -230), (-120, -230), (190, 60), (-300, -40)]
for fx, fy_ in FARMS:
    if far_from_wall(fx, fy_, 40):
        g1, g2 = grad(fx, fy_)
        add("farmhouse", fx, fy_, yaw_facing(-g1 + 1e-3, -g2), recon=True, note="podere (reconstructed position)", burnt_variant="farmhouse_burnt")
# cereal fields on gentle ground: 30 x 20 m strips (green wheat / barley in March; some fallow)
fields = []
for gx_ in range(-340, 240, 32):
    for gy_ in range(-320, 280, 22):
        x, y = gx_ + 16.0, gy_ + 11.0
        if ag_zone(x, y) == "field" and far_from_wall(x, y, 35) and all(math.dist((x, y), f) > 25 for f in FARMS):
            fields.append({"rect_local": [gx_ + 1, gy_ + 1, gx_ + 31, gy_ + 21], "crop": "wheat_green" if rng.random() < 0.7 else "fallow"})

veg = []
# ENV2 vegetation pass: dense, land-use-true planting for March 1300 (all positions RECONSTRUCTED; species,
# spacings and states from the Sienese contado pattern, see godot/docs/scale-reference.md "Vegetation").
#  * crown of the hill just outside the walls (r < ~118 m): kept open (defensive glacis, carbonaie fire
#    ditches, pasture) -> grass, broom, bramble, juniper only; no trees against the wall.
#  * north-facing slopes: mixed bosco of holm oak + downy oak (marcescent, brown in March) + chestnut
#    coppice (ceduo) on the cooler, deeper soils, standard chestnuts, strawberry tree; understorey of tree
#    heath (in flower), juniper, broom, bramble. Trees on a ~5.5 m jittered grid so canopies close.
#  * terraced south/west slopes: olives at 7 m (6-8 m traditional), every 5th block vines on stakes,
#    field maples carrying vines (alberata) along the terrace edges.
#  * gentle ground: cereal strips bounded by hedgerows (bramble, juniper, broom, strawberry tree) with
#    occasional downy oaks / alberata maples standing in the hedge.
#  * drainage lines (flow accumulation on the DEM): poplar, alder, pollard willow + bramble.
def addv(sp, x, y, yaw=None, s=1.0):
    veg.append({"sp": sp, "pos": G(x, y), "yaw": round(rng.uniform(0, 6.283) if yaw is None else yaw, 3), "s": round(s, 2)})


# distance-to-wall and inside-wall rasters (2 m) so the dense passes stay fast
_wp = np.array(wall, np.float64)
_gx = np.arange(-400, 401, 2.0)
_GX, _GY = np.meshgrid(_gx, _gx)
_WD = np.full(_GX.shape, 1e9)
for (wx, wy) in _wp:
    np.minimum(_WD, np.hypot(_GX - wx, _GY - wy), out=_WD)
_IN = np.zeros(_GX.shape, bool)
for r_ in range(_GX.shape[0]):
    for c_ in range(0, _GX.shape[1]):
        if _WD[r_, c_] < 200 and inside((_GX[r_, c_], _GY[r_, c_]), wall):
            _IN[r_, c_] = True


def _cell(x, y):
    return min(400, max(0, int(round((y + 400) / 2)))), min(400, max(0, int(round((x + 400) / 2))))


def clear_of_walls(x, y, m=14):
    r_, c_ = _cell(x, y)
    return _WD[r_, c_] >= m and not _IN[r_, c_]


def free(x, y, m=14):
    return clear_of_walls(x, y, m)


def jgrid(step, x0=-398, x1=398, y0=-398, y1=398, jit=0.42):
    for gx in np.arange(x0, x1, step):
        for gy in np.arange(y0, y1, step):
            yield float(gx + rng.uniform(-jit, jit) * step), float(gy + rng.uniform(-jit, jit) * step)


GLACIS = 118.0


def zone2(x, y):
    if abs(x) > 396 or abs(y) > 396:
        return None
    r = math.hypot(x - cx, y - cy)
    if _IN[_cell(x, y)]:
        return "inside"
    if r < GLACIS:
        return "glacis"
    gx, gy = grad(x, y)
    sl = math.hypot(gx, gy)
    aspect_south = -gy / (sl + 1e-6)
    if aspect_south < -0.15 and r > 135:
        return "wood"
    if sl > 0.16:                      # too steep to terrace -> scrub wood
        return "wood"
    if sl > 0.07:
        return "terrace"
    return "field"


def in_field(x, y, pad=0.0):
    for f in fields:
        r = f["rect_local"]
        if r[0] - pad <= x <= r[2] + pad and r[1] - pad <= y <= r[3] + pad:
            return True
    return False


def near_farm(x, y, m):
    return any(math.dist((x, y), f) < m for f in FARMS)


lane_local = []   # filled after the lane is built; vegetation keeps a 3 m clear corridor (see _clear below)

# --- streams: D8 flow accumulation on a 4 m DEM ---------------------------------------------------
_ds = dem[::2, ::2].astype(np.float64)
_n = _ds.shape[0]
_order = np.argsort(_ds, axis=None)[::-1]
_acc = np.ones_like(_ds)
for idx in _order:
    r_, c_ = divmod(int(idx), _n)
    best, bd = None, 0.0
    for dr_ in (-1, 0, 1):
        for dc_ in (-1, 0, 1):
            if (dr_ or dc_) and 0 <= r_ + dr_ < _n and 0 <= c_ + dc_ < _n:
                d = (_ds[r_, c_] - _ds[r_ + dr_, c_ + dc_]) / math.hypot(dr_, dc_)
                if d > bd:
                    best, bd = (r_ + dr_, c_ + dc_), d
    if best:
        _acc[best] += _acc[r_, c_]
stream_cells = [(OX + c_ * 4.0, OY + r_ * 4.0) for r_, c_ in zip(*np.where(_acc > 900))]
stream_pts = []
for (x, y) in stream_cells:
    if zone2(x, y) in ("wood", "terrace", "field") and free(x, y, 30):
        stream_pts.append((x, y))
for (x, y) in stream_pts:
    if rng.random() < 0.55:
        ox_, oy_ = rng.uniform(-3.5, 3.5), rng.uniform(-3.5, 3.5)
        u = rng.random()
        sp = "poplar" if u < 0.3 else ("alder" if u < 0.62 else "willow")
        addv(sp, x + ox_, y + oy_, s=rng.uniform(0.8, 1.1))
    if rng.random() < 0.5:
        addv("bramble", x + rng.uniform(-4, 4), y + rng.uniform(-4, 4), s=rng.uniform(0.8, 1.3))
stream_set = {(int(x // 8), int(y // 8)) for (x, y) in stream_pts}


def near_stream(x, y):
    return (int(x // 8), int(y // 8)) in stream_set


# --- woods ----------------------------------------------------------------------------------------
for x, y in jgrid(5.6):
    if zone2(x, y) != "wood" or not free(x, y, 40) or near_stream(x, y) or near_farm(x, y, 30) or in_field(x, y, 2):
        continue
    if rng.random() > 0.9:          # small clearings
        continue
    hh = h_at(x, y)
    gx, gy = grad(x, y)
    north = (gy / (math.hypot(gx, gy) + 1e-6)) > 0.3     # slope faces north: cooler, deeper soil
    u = rng.random()
    if north and hh < -25:
        sp = "chestnut_coppice" if u < 0.42 else ("holm_oak" if u < 0.68 else ("downy_oak" if u < 0.88 else ("chestnut" if u < 0.95 else "strawberry_tree")))
    else:
        sp = "holm_oak" if u < 0.5 else ("downy_oak" if u < 0.8 else ("strawberry_tree" if u < 0.9 else "chestnut_coppice"))
    addv(sp, x, y, s=rng.uniform(0.75, 1.15))
# understorey: denser at wood edges (ecotone) and in clearings
for x, y in jgrid(3.4):
    z = zone2(x, y)
    if z != "wood" or not free(x, y, 30) or in_field(x, y, 1):
        continue
    edge = any(zone2(x + dx, y + dy) not in ("wood",) for dx, dy in ((9, 0), (-9, 0), (0, 9), (0, -9)))
    if rng.random() > (0.75 if edge else 0.42):
        continue
    u = rng.random()
    sp = ("bramble" if u < 0.3 else "broom" if u < 0.55 else "juniper" if u < 0.75 else "tree_heath") if edge else \
         ("tree_heath" if u < 0.35 else "juniper" if u < 0.55 else "strawberry_tree" if u < 0.7 else "bramble")
    addv(sp, x, y, s=rng.uniform(0.7, 1.2))

# --- olive terraces (7 m; every 5th block vines on stakes) -----------------------------------------
for gx in range(-396, 396, 7):
    for gy in range(-396, 396, 7):
        x, y = gx + rng.uniform(-0.8, 0.8), gy + rng.uniform(-0.8, 0.8)
        if zone2(x, y) != "terrace" or not free(x, y, 24) or near_stream(x, y):
            continue
        if (gx // 7 + gy // 7) % 5 != 0 or abs(gx) > 330 or abs(gy) > 330:
            if rng.random() < 0.92:
                addv("olive", x, y, s=rng.uniform(0.75, 1.1))
for gx in range(-396, 396, 2):
    for gy in range(-396, 396, 2):
        x, y = gx * 1.0, gy * 1.0
        if gx % 4 == 0 and (int(gx // 7) + int(gy // 7)) % 5 == 0 and abs(gx) <= 330 and abs(gy) <= 330 and \
                zone2(x, y) == "terrace" and free(x, y, 30) and rng.random() < 0.85:
            addv("vine", x + rng.uniform(-0.1, 0.1), y + rng.uniform(-0.1, 0.1), s=rng.uniform(0.9, 1.1))
# alberata (vines married to field maples) along terrace walls, ~1 in 3 terrace segments
for i, (mx, my) in enumerate(terraces):
    if i % 3 == 0 and free(mx, my, 26) and rng.random() < 0.7:
        addv("maple_alberata", mx + rng.uniform(-0.6, 0.6), my + rng.uniform(-0.6, 0.6), s=rng.uniform(0.85, 1.1))

# --- hedgerows on field boundaries + lone oaks ------------------------------------------------------
for f in fields:
    x0, y0, x1, y1 = f["rect_local"]
    for (ax, ay, bx, by) in ((x0, y0, x1, y0), (x1, y0, x1, y1), (x1, y1, x0, y1), (x0, y1, x0, y0)):
        L = math.dist((ax, ay), (bx, by))
        n = int(L / 2.6)
        for k in range(n):
            t = (k + rng.uniform(0.2, 0.8)) / n
            x, y = ax + (bx - ax) * t + rng.uniform(-0.6, 0.6), ay + (by - ay) * t + rng.uniform(-0.6, 0.6)
            if not free(x, y, 16) or rng.random() < 0.3:
                continue
            u = rng.random()
            sp = "bramble" if u < 0.4 else "juniper" if u < 0.55 else "broom" if u < 0.75 else "strawberry_tree" if u < 0.85 else "tree_heath"
            addv(sp, x, y, s=rng.uniform(0.7, 1.15))
        if rng.random() < 0.55:
            t = rng.uniform(0.15, 0.85)
            x, y = ax + (bx - ax) * t, ay + (by - ay) * t
            if free(x, y, 20):
                addv("downy_oak" if rng.random() < 0.55 else "maple_alberata", x, y, s=rng.uniform(0.85, 1.2))

# --- cypresses: road up to Porta Franca (kept from v1), pairs at the poderi and the few landmark trees.
# (Long cypress avenues are a later, Renaissance/19th-c. fashion: kept short and sparse on purpose.)
for i in range(18):
    t = i / 17
    x, y = 60 + t * 140, -23 - t * 120
    addv("cypress", x + 5, y + 3, s=rng.uniform(0.85, 1.1))
for (x, y) in ((-170, 60), (-180, 70), (60, 110), (80, 120), (-60, 140)):
    addv("cypress", x, y, s=rng.uniform(0.9, 1.15))
for fx, fy_ in FARMS:
    for k in range(2 + rng.randrange(3)):
        a = rng.uniform(0, 2 * math.pi)
        addv("cypress", fx + math.cos(a) * rng.uniform(10, 16), fy_ + math.sin(a) * rng.uniform(10, 16), s=rng.uniform(0.75, 1.05))

# --- glacis below the walls: open pasture with scrub -------------------------------------------------
for x, y in jgrid(4.0, cx - 130, cx + 130, cy - 130, cy + 130):
    if zone2(x, y) != "glacis" or not free(x, y, 7):
        continue
    if rng.random() < 0.16:
        u = rng.random()
        addv("broom" if u < 0.45 else "bramble" if u < 0.75 else "juniper", x, y, s=rng.uniform(0.6, 1.0))

# --- weeds, moss, wallflowers and ivy on the town wall ----------------------------------------------
wl = len(wall)
for i in range(wl):
    ax, ay = wall[i]
    bx, by = wall[(i + 1) % wl]
    L = math.dist((ax, ay), (bx, by))
    if L < 0.5:
        continue
    tx, ty = (bx - ax) / L, (by - ay) / L
    mx, my = (ax + bx) / 2, (ay + by) / 2
    ox_, oy_ = -ty, tx
    if inside((mx + ox_ * 2, my + oy_ * 2), wall):
        ox_, oy_ = -ox_, -oy_                       # (ox, oy) = outward normal
    for k in range(max(1, int(L / 2.8))):
        t = (k + rng.uniform(0.1, 0.9)) / max(1, int(L / 2.8))
        x, y = ax + (bx - ax) * t, ay + (by - ay) * t
        if rng.random() < 0.75:
            addv("wall_weeds", x + ox_ * 0.3, y + oy_ * 0.3, yaw=yaw_facing(-ox_, -oy_), s=rng.uniform(0.8, 1.2))
    north_face = oy_ > 0.3
    if rng.random() < (0.35 if north_face else 0.12):
        t = rng.uniform(0.2, 0.8)
        addv("ivy_patch", ax + (bx - ax) * t + ox_ * 0.05, ay + (by - ay) * t + oy_ * 0.05, yaw=yaw_facing(-ox_, -oy_), s=rng.uniform(0.8, 1.4))
# ivy on terrace walls (dry-stone, shaded faces)
for i, (mx, my) in enumerate(terraces):
    if i % 7 == 3:
        g1, g2 = grad(mx, my)
        sl = math.hypot(g1, g2) + 1e-6
        addv("ivy_patch", mx, my, yaw=yaw_facing(g1 / sl, g2 / sl), s=rng.uniform(0.4, 0.6))

# --- ground layer: grass tufts and sparse early-spring flowers (separate compact list) --------------
grass = []
flowers_ = 0
for x, y in jgrid(1.55, cx - 330, cx + 330, cy - 330, cy + 330, jit=0.5):
    z = zone2(x, y)
    if z in (None, "inside") or not free(x, y, 2.5):
        continue
    if z == "field" and in_field(x, y, -1.5):   # inside sown strips: the crop (green wheat) is the cover
        continue
    p = {"glacis": 0.85, "terrace": 0.55, "field": 0.9, "wood": 0.22}[z]
    if rng.random() > p:
        continue
    grass.append(G(x, y) + [round(rng.uniform(0, 6.283), 2), round(rng.uniform(0.6, 1.3), 2)])
    if z in ("glacis", "field", "terrace") and rng.random() < 0.045:
        addv("flowers", x + rng.uniform(-0.5, 0.5), y + rng.uniform(-0.5, 0.5), s=rng.uniform(0.8, 1.2))
        flowers_ += 1
# inside the walls: a little grass in gardens only
# ------------------------------------------------------------------ history collectibles (markers for GODOT)
# Real-history items placed where the history happened. "status": S = sourced, U = our interpretation.
# Nothing that post-dates 1300 (e.g. Dante's Inferno XXXI line on Monteriggioni, written c.1304-08) may be
# an in-world object; it can only appear as a non-diegetic codex note after the game.
COLLECT = [
    ("mon_foundation_1213", "Siena founds Monteriggioni (1213-19), podesta Guelfo da Porcari", (-14.0, -8.0), "S", "Piazza: notice of the commune's foundation"),
    ("mon_peace_1235", "Peace of 10 June 1235 accepted in Santa Maria by Siena and Poggibonsi's envoys", (-8.0, 10.0), "S", "church portal"),
    ("mon_bell_1299", "Bell given by the Republic of Siena (1298/99)", (-6.0, 22.0), "S", "below the bell-gable"),
    ("mon_siege_bolt_1254", "Crossbow bolt from the Florentine assaults (1244 / 1254)", (30.0, 60.0), "S/U", "foot of the north wall"),
    ("mon_carbonaie", "The carbonaie: fire ditches outside the walls instead of a moat", (-60.0, -85.0), "S", "south wall, outside"),
    ("mon_jubilee_1300", "News of Boniface VIII's Jubilee (bull Antiquorum habet, 22 Feb 1300)", (40.0, -14.0), "S", "Porta Franca / Romea, pilgrims to Rome"),
    ("mon_francigena", "The Via Francigena: Sigeric's stage 'Burgenove' is usually identified with Abbadia a Isola", (-128.0, 58.0), "S/U", "Porta Fiorentina, view west"),
    ("mon_grosso_senese", "A Sienese silver grosso", (-22.0, -14.0), "S", "piazza market"),
    ("mon_mason_mark", "A stonemason's mark on a fresh ashlar", (-36.0, -2.0), "U", "the mason's yard"),
    ("mon_cistern", "The village cistern / well of the piazza", (-18.4, -5.2), "U", "well head"),
]
# ------------------------------------------------------------------ main lane (2.5D rail for gameplay)
# Via Primo Maggio, gate to gate through the piazza (OSM ways 1062888594, 1062888593, 699063816, 1394160289,
# 1394160288), extended 25 m outside each gate onto the approach roads. Smoothed, resampled every 2 m.
ids = [1062888594, 1062888593, 699063816, 1394160289, 1394160288]
byid = {st["id"]: st["pts"] for st in lay["streets"]}
pl = []
for i in ids:
    for pt in byid[i]:
        if not pl or math.dist(pl[-1], pt) > 0.5:
            pl.append(tuple(pt))
if pl[0][0] < pl[-1][0]:
    pl.reverse()                  # start at Porta Franca (east)
def ext(a, b, d):
    v = (a[0] - b[0], a[1] - b[1]); n = math.hypot(*v)
    return (a[0] + v[0] / n * d, a[1] + v[1] / n * d)
pl = [ext(pl[0], pl[1], 25)] + pl + [ext(pl[-1], pl[-2], 25)]
for _ in range(3):                # Chaikin smoothing
    sm = [pl[0]]
    for a, b in zip(pl, pl[1:]):
        sm += [(0.75 * a[0] + 0.25 * b[0], 0.75 * a[1] + 0.25 * b[1]), (0.25 * a[0] + 0.75 * b[0], 0.25 * a[1] + 0.75 * b[1])]
    sm.append(pl[-1])
    pl = sm
lane = [pl[0]]
acc = 0.0
for a, b in zip(pl, pl[1:]):
    d = math.dist(a, b)
    while acc + d >= 2.0:
        t = (2.0 - acc) / d
        a = (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)
        lane.append(a)
        d = math.dist(a, b)
        acc = 0.0
    acc += d
lane.append(pl[-1])
lane_g = [G(x, y) for x, y in lane]
# keep the gameplay strip clear: drop reconstructed houses/gardens whose footprint reaches the lane
# gates: centre the passage exactly on the street, passage axis along the street (real gates sit on the road)
for e in pieces:
    if e["piece"].endswith("_gate"):
        gx, gz = e["pos"][0], e["pos"][2]
        i = min(range(1, len(lane) - 1), key=lambda k: math.dist((lane[k][0], -lane[k][1]), (gx, gz)))
        dx, dy = lane[i + 1][0] - lane[i - 1][0], lane[i + 1][1] - lane[i - 1][1]
        if (lane[i][0] - cx) * dx + (lane[i][1] - cy) * dy < 0:
            dx, dy = -dx, -dy                       # outward
        e["pos"] = G(lane[i][0], lane[i][1])
        e["yaw"] = yaw_facing(dx, dy)
        e["note"] = e.get("note", "") + " (snapped to Via Primo Maggio)"
_HALF = {"house_bottega": 4.6, "house_long": 4.6, "house_tower": 3.8, "house_small": 3.0, "house_mason": 4.6, "garden": 4.5}
def _clear(e):
    k = e["piece"].replace("monteriggioni_", "")
    if k not in _HALF:
        return True
    return min(math.dist((e["pos"][0], e["pos"][2]), (p[0], p[2])) for p in lane_g) >= _HALF[k] + 1.5
_n = len(pieces)
pieces[:] = [e for e in pieces if _clear(e)]
print("dropped for lane clearance:", _n - len(pieces))
# vegetation keeps the gameplay strip readable: no trunks within 4.5 m, shrubs 2.5 m, ground cover 0.9 m
_lh = {}
for q in lane_g:
    _lh.setdefault((int(q[0] // 6), int(q[2] // 6)), []).append(q)


def _lane_d(x, z):
    best = 1e9
    for i in (-1, 0, 1):
        for j in (-1, 0, 1):
            for q in _lh.get((int(x // 6) + i, int(z // 6) + j), ()):
                best = min(best, math.hypot(q[0] - x, q[2] - z))
    return best


_TREES = {"olive", "holm_oak", "downy_oak", "chestnut", "chestnut_coppice", "cypress", "poplar", "alder", "willow", "maple_alberata", "strawberry_tree"}
_nv = len(veg)
veg[:] = [v for v in veg if _lane_d(v["pos"][0], v["pos"][2]) >= (4.5 if v["sp"] in _TREES else 0.9 if v["sp"] in ("flowers", "wall_weeds", "ivy_patch") else 2.5)]
_ng = len(grass)
grass[:] = [g for g in grass if _lane_d(g[0], g[2]) >= 0.9]
print("vegetation dropped for lane clearance:", _nv - len(veg), "grass", _ng - len(grass))
print("lane points", len(lane_g), "length m", round(sum(math.dist(a, b) for a, b in zip(lane, lane[1:]))))

collectibles = [{"id": i, "title": t, "pos": G(x, y, h_at(x, y) + 1.0), "status": st, "where": w} for i, t, (x, y), st, w in COLLECT]

out = {
    "frame": "Godot metres; x=east, z=-north, y=up relative to the piazza (DEM height %.1f m a.s.l.)" % H0,
    "origin_latlon": [43.38998, 11.22374],
    "sources": ["OpenStreetMap contributors (ODbL 1.0)", meta["source"]],
    "wall_perimeter_m": round(perim, 1),
    "wall_line": [G(x, y) for x, y in wall],
    "gates": {k: G(*v) for k, v in GATES.items()},
    "church": church_info,
    "pieces": pieces,
    "fields": [{"rect": [G(f["rect_local"][0], f["rect_local"][1])[0], -f["rect_local"][3], G(f["rect_local"][2], f["rect_local"][3])[0], -f["rect_local"][1]], "crop": f["crop"]} for f in fields],
    "history_collectibles": collectibles,
    "main_lane": {"name": "via_primo_maggio", "from": "porta_franca_romea (outside)", "to": "porta_fiorentina_san_giovanni (outside)", "points": lane_g},
    "vegetation": veg,
    "grass": grass,
    "terrain": {"dem": "res://assets/environment/terrain/monteriggioni_height.exr", "origin_xy_local": [OX, OY], "step_m": STEP,
                "size": meta["size"], "h0": H0},
}
os.makedirs(os.path.dirname(OUT), exist_ok=True)
json.dump(out, open(OUT, "w"), separators=(",", ":"))
from collections import Counter
print("perimeter", round(perim), "m; pieces", Counter(e["piece"] for e in pieces))
print("vegetation", Counter(v["sp"] for v in veg), "grass", len(grass))
print("terrace walls", len(terraces), "fields", len(fields), "collectibles", len(collectibles))
print("church", church_info, "H0", round(H0, 1))

# terrain heightfield for Godot: float32 raw (little endian) + json (EXR would need extra libs)
tdir = os.path.join(GODOT, "assets", "environment", "terrain")
os.makedirs(tdir, exist_ok=True)
(dem.astype(np.float32) - np.float32(H0)).tofile(os.path.join(tdir, "monteriggioni_height.r32"))
json.dump({"size": meta["size"], "step_m": STEP, "origin_xy_local": [OX, OY], "rows": "south->north (local +Y)", "cols": "west->east",
           "units": "metres relative to the piazza", "source": meta["source"]}, open(os.path.join(tdir, "monteriggioni_height.json"), "w"), indent=1)
out["terrain"]["dem"] = "res://assets/environment/terrain/monteriggioni_height.r32"
json.dump(out, open(OUT, "w"), separators=(",", ":"))
