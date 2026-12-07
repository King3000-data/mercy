"""MERCY village kit: Monteriggioni c.1300 (reproducible, headless).

    "C:/Program Files/Blender Foundation/Blender 5.3/blender.exe" -b --factory-startup \
        --python godot/blender/environment/scripts/build_village_kit.py -- [piece ...] [--no-render]

Exports one GLB per piece to godot/assets/environment/kit/<piece>.glb (materials by
texture-pack name, no images) and renders studio + night thumbnails to
godot/blender/renders/env/kit_<piece>_<light>.png.
Orientation: piece origin at ground level, centre of footprint; the FRONT (street side)
faces Blender -Y, i.e. Godot +Z.

Historical rules followed (see godot/docs/village-research.md):
  * no glass, no chimneys on ordinary houses, no plaster signage, no balconies with railings
  * openings small; ground floor of street houses = workshop (bottega) arch
  * coppi roofs at low pitch (~20 deg), timber eaves, external stone stairs
  * Monteriggioni towers are open-backed ("a gola aperta") rectangular towers
  * church = the REAL Santa Maria Assunta, Monteriggioni, as in 1300 (user decision; see
    church_santa_maria_assunta docstring for sources, removals and reconstructions)
  * church interior fixed furnishings follow docs/design/13-liturgy-and-orthodoxy.md; movable
    sacred props are SACRED_* marker nodes
"""
import bpy, math, os, sys, random
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import env_lib as L  # noqa: E402

ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
NO_RENDER = "--no-render" in ARGS
WANT = [a for a in ARGS if not a.startswith("--")]
KIT = os.path.join(L.OUT_ENV, "kit")
os.makedirs(KIT, exist_ok=True)
STATS = {}


# ===================================================================== houses
def shutters(objs, x, z, w, h, front_y, rot, burnt, rng, open_frac=None):
    """Pair of plank shutters hung outside the opening; random open angle."""
    m = "wood_charred" if burnt else "planks_weathered"
    if burnt and rng.random() < 0.5:
        return
    a = rng.choice([0.0, 0.0, 0.6, 1.4]) if open_frac is None else open_frac
    for s in (-1, 1):
        lw = w / 2
        hinge = Vector((x + s * w / 2, front_y - 0.04, z))
        b = L.box("sh", (lw, 0.05, h), (0, 0, h / 2), m)
        b.location = (0, 0, 0)
        # place: rotate around hinge
        import mathutils
        b.data.transform(mathutils.Matrix.Translation((-s * lw / 2, 0, 0)))
        b.data.transform(mathutils.Matrix.Rotation(s * a, 4, "Z"))
        b.data.transform(mathutils.Matrix.Translation(hinge))
        if rot:
            b.data.transform(mathutils.Matrix.Rotation(rot, 4, "Z"))
        objs.append(b)


def house(name, w, d, floors, wall_m="rubble_wall", quoin_m="ashlar_coursed", base_m=None,
          shop=True, shop_kind="segmental", stair="right", burnt=False, seed=1, door_kind="round",
          windows_per_floor=2, pitch=20.0):
    rng = random.Random(seed)
    t = 0.6
    gh, uh = 3.3, 2.9
    H = gh + uh * (floors - 1)
    wm = wall_m + ("_burnt" if burnt else "")
    qm = quoin_m + ("_burnt" if burnt else "")
    objs = []
    fy, by = -d / 2, d / 2
    # four walls as separate boxes (so openings can be cut per wall)
    front = L.box("front", (w, t, H), (0, fy + t / 2, H / 2), wm)
    back = L.box("back", (w, t, H), (0, by - t / 2, H / 2), wm)
    left = L.box("left", (t, d - 2 * t, H), (-w / 2 + t / 2, 0, H / 2), wm)
    right = L.box("right", (t, d - 2 * t, H), (w / 2 - t / 2, 0, H / 2), wm)
    # foundation skirt below ground (hides terrain gaps on slopes)
    objs.append(L.box("found", (w + 0.2, d + 0.2, 1.5), (0, 0, -0.75 + 0.05), base_m or quoin_m))
    if base_m:  # different stone for ground storey (ashlar base)
        objs.append(L.box("base", (w + 0.04, d + 0.04, 1.0), (0, 0, 0.5), base_m + ("_burnt" if burnt else "")))
    # ground floor: bottega arch or door
    if shop:
        sw = min(2.6, w * 0.45)
        sx = -w * 0.18
        L.cut(front, L.opening_cutter(sw, 1.9, shop_kind, 2.0, (sx, fy + t / 2, 0.0)))
        objs.append(L.arch_ring("shop_ring", sw, 1.9, shop_kind, 0.32, t + 0.04, (sx, fy + t / 2, 0.0), 0, "ashlar_coursed"))
        # wooden counter-shutter (lower half) of the bottega
        objs.append(L.box("counter", (sw, 0.12, 0.9), (sx, fy + t * 0.65, 0.45), "wood_charred" if burnt else "planks_old"))
        dx = w * 0.28
        L.cut(front, L.opening_cutter(1.0, 1.75, door_kind, 2.0, (dx, fy + t / 2, 0.0)))
        objs.append(L.arch_ring("door_ring", 1.0, 1.75, door_kind, 0.22, t + 0.04, (dx, fy + t / 2, 0.0), 0, "ashlar_coursed"))
        objs.append(L.box("door", (1.0, 0.08, 2.4), (dx, fy + t * 0.7, 1.2), "wood_charred" if burnt else "planks_old"))
    else:
        L.cut(front, L.opening_cutter(1.1, 1.8, door_kind, 2.0, (0, fy + t / 2, 0.0)))
        objs.append(L.arch_ring("door_ring", 1.1, 1.8, door_kind, 0.25, t + 0.04, (0, fy + t / 2, 0.0), 0, "ashlar_coursed"))
        objs.append(L.box("door", (1.1, 0.08, 2.5), (0, fy + t * 0.7, 1.25), "wood_charred" if burnt else "planks_old"))
    # upper floors: few small windows with stone frames and shutters
    for f in range(1, floors):
        z0 = gh + uh * (f - 1) + 0.9
        n = windows_per_floor
        for i in range(n):
            x = (i - (n - 1) / 2) * (w / max(n, 1)) * 0.9
            ww, wh = 0.6, 0.9
            kind = rng.choice(["round", "flat", "round"]) if f == 1 else "flat"
            L.cut(front, L.opening_cutter(ww, wh * 0.7 if kind == "round" else wh, kind, 2.0, (x, fy + t / 2, z0)))
            objs.append(L.arch_ring("win_ring", ww, wh * 0.7 if kind == "round" else wh, kind, 0.14, t + 0.04, (x, fy + t / 2, z0), 0, "ashlar_coursed"))
            objs.append(L.box("sill", (ww + 0.3, 0.3, 0.1), (x, fy - 0.05, z0 - 0.05), "ashlar_coursed"))
            shutters(objs, x, z0, ww, wh, fy, 0, burnt, rng)
        # one small window on the back
        L.cut(back, L.opening_cutter(0.5, 0.7, "flat", 2.0, (w * 0.2, by - t / 2, z0)))
    # side wall slit (light/air for workshop)
    L.cut(left, L.opening_cutter(0.2, 0.7, "flat", 2.0, (-w / 2 + t / 2, d * 0.15, 1.4), math.pi / 2))
    objs += [front, back, left, right]
    # corner quoins (alternating long/short ashlar)
    for cx in (-w / 2, w / 2):
        for cy in (fy, by):
            z = 0.0
            k = 0
            while z < H - 0.2:
                hgt = 0.38
                lx, ly = (0.75, 0.45) if k % 2 == 0 else (0.45, 0.75)
                ox = cx - math.copysign(lx / 2 - 0.02, cx)
                oy = cy - math.copysign(ly / 2 - 0.02, cy)
                objs.append(L.box("q", (lx, ly, hgt - 0.02), (ox, oy, z + hgt / 2), qm))
                z += hgt
                k += 1
    # upper floor slab + beams (seen through openings / in burnt state)
    for f in range(1, floors):
        z = gh + uh * (f - 1)
        if not burnt or rng.random() < 0.5:
            objs.append(L.box("floor", (w - 2 * t, d - 2 * t, 0.12), (0, 0, z), "wood_charred" if burnt else "planks_old"))
        for k in range(int((d - 2 * t) / 0.9)):
            objs.append(L.box("joist", (w - 2 * t + 0.4, 0.2, 0.22), (0, -d / 2 + t + 0.45 + k * 0.9, z - 0.17), "wood_charred" if burnt else "oak_beam"))
    # external stair to the first floor (stone, with low parapet)
    if stair and floors > 1:
        s = 1 if stair == "right" else -1
        steps = 14
        rise = gh / steps
        run = 0.28
        sx0 = s * (w / 2 + 0.55)
        y_start = fy + 0.3 + steps * run
        for i in range(steps):
            objs.append(L.box("step", (1.0, run + 0.02, rise * (i + 1)), (sx0, y_start - (i + 0.5) * run, rise * (i + 1) / 2), quoin_m + ("_burnt" if burnt else "")))
        objs.append(L.box("landing", (1.0, 1.2, gh), (sx0, fy + 0.3 - 0.6 + 0.6, gh / 2), quoin_m + ("_burnt" if burnt else "")))
        objs.append(L.box("landing_parapet", (1.0, 0.25, 0.9), (sx0, fy - 0.15 + 0.6 - 0.6 + 0.12, gh + 0.45), quoin_m))
        # first-floor door on the side wall reached by the stair
        sd = right if s > 0 else left
        L.cut(sd, L.opening_cutter(0.9, 1.7, "round", 2.0, (s * (w / 2 - t / 2), fy + t + 0.5, gh), math.pi / 2))
    # roof (ridge along X = parallel to the street), eaves front & back
    if not burnt:
        roof, rise = L.gable_roof("roof", d, w, H, pitch, 0.55, 0.14, (0, 0, 0), "roof_coppi", ridge_axis="X")
        objs.append(roof)
        # ridge coppi row
        objs.append(L.cyl("ridge", 0.13, w + 0.6, (0, 0, H + rise + 0.02), "roof_coppi", seg=8, axis="X"))
        # gable walls
        for sx in (-1, 1):
            g = L.gable_wall("gable", d, H, rise, t, 0, wm)
            g.rotation_euler = (0, 0, math.pi / 2)
            g.location = (sx * (w / 2 - t / 2), 0, 0)
            L.apply_tf(g)
            objs.append(g)
        # rafter ends under the eaves
        for k in range(int(w / 0.6)):
            x = -w / 2 + 0.3 + k * 0.6
            for sy in (-1, 1):
                objs.append(L.box("rafter", (0.12, 0.6, 0.12), (x, sy * (d / 2 + 0.22), H - 0.08), "oak_beam"))
    else:
        # burnt: roof gone, a few charred rafters + collapsed ridge beam, gables kept
        rise = (d / 2) * math.tan(math.radians(pitch))
        for sx in (-1, 1):
            g = L.gable_wall("gable", d, H, rise, t, 0, wm)
            g.rotation_euler = (0, 0, math.pi / 2)
            g.location = (sx * (w / 2 - t / 2), 0, 0)
            L.apply_tf(g)
            objs.append(g)
        for k in range(3):
            x = -w / 2 + 0.8 + k * (w - 1.6) / 2 + rng.uniform(-0.3, 0.3)
            r = L.box("charred_rafter", (0.14, d / 2 / math.cos(math.radians(pitch)), 0.14), (x, -d / 4, H + rise / 2), "wood_charred")
            r.rotation_euler = (math.radians(pitch) * (1 if k != 1 else -0.5), 0, rng.uniform(-0.1, 0.1))
            L.apply_tf(r)
            objs.append(r)
        rb = L.box("ridge_beam_fallen", (w * 0.9, 0.25, 0.25), (0.2, 0.3, gh + 0.3), "wood_charred")
        rb.rotation_euler = (0, math.radians(14), math.radians(6))
        L.apply_tf(rb)
        objs.append(rb)
        for k in range(10):  # rubble of fallen coppi on the floor
            objs.append(L.box("debris", (rng.uniform(0.3, 0.8), rng.uniform(0.3, 0.8), rng.uniform(0.1, 0.3)),
                              (rng.uniform(-w / 2 + 1, w / 2 - 1), rng.uniform(-d / 2 + 1, d / 2 - 1), gh + 0.1), "roof_coppi_old"))
    return L.join(objs, name)


# ===================================================================== defences
MERLON_W, MERLON_GAP, MERLON_H = 1.3, 0.9, 1.5


def merlons(objs, length, z, y, thick, m, axis="X", x0=0.0):
    n = max(1, int((length + MERLON_GAP) // (MERLON_W + MERLON_GAP)))
    span = n * MERLON_W + (n - 1) * MERLON_GAP
    for i in range(n):
        c = -span / 2 + MERLON_W / 2 + i * (MERLON_W + MERLON_GAP) + x0
        if axis == "X":
            objs.append(L.box("merlon", (MERLON_W, thick, MERLON_H), (c, y, z + MERLON_H / 2), m))
        else:
            objs.append(L.box("merlon", (thick, MERLON_W, MERLON_H), (y, c, z + MERLON_H / 2), m))


def wall_segment(name, length=6.0, height=10.0, burnt=False):
    """Curtain wall: 1.8 m thick, wall-walk behind a merloned parapet (outside = -Y)."""
    m = "city_wall" + ("_burnt" if burnt else "")
    t = 1.8
    objs = [L.box("wall", (length, t, height + 4.0), (0, 0, (height - 4.0) / 2), m)]   # 4 m below 0 for slopes
    pt = 0.55
    objs.append(L.box("parapet", (length, pt, 1.1), (0, -t / 2 + pt / 2, height + 0.55), m))
    merlons(objs, length, height + 1.1, -t / 2 + pt / 2, pt, m)
    # string course + slight batter at the foot (scarpa)
    objs.append(L.box("scarp", (length, 0.6, 3.0), (0, -t / 2 - 0.2, -0.5), m))
    # wall-walk boards' supports (putlog beam ends inside)
    for k in range(int(length / 1.5)):
        objs.append(L.box("putlog", (0.18, 0.5, 0.18), (-length / 2 + 0.75 + k * 1.5, t / 2 + 0.2, height - 0.4), "oak_beam"))
    return L.join(objs, name)


def tower(name, w=6.0, dep=4.0, height=16.0, burnt=False):
    """Monteriggioni tower: rectangular, projecting outward (-Y), open at the back (gola aperta)."""
    m = "city_wall" + ("_burnt" if burnt else "")
    t = 1.3
    objs = []
    fy = -dep - 1.8 / 2   # tower front projects dep metres beyond the outer wall face
    objs.append(L.box("tw_front", (w, t, height + 4), (0, fy + t / 2, (height - 4) / 2), m))
    for s in (-1, 1):
        objs.append(L.box("tw_side", (t, dep + 1.8, height + 4), (s * (w / 2 - t / 2), fy + (dep + 1.8) / 2, (height - 4) / 2), m))
    front = objs[0]
    # arrow slits (feritoie) on three faces, two levels
    for zz in (4.0, 9.0):
        L.cut(front, L.opening_cutter(0.14, 1.3, "flat", 3.0, (0, fy + t / 2, zz)))
    for side in objs[1:3]:
        sx = side.location.x if False else None
    # timber floors (inside, visible from the town because the back is open)
    for zz in (5.5, 10.5):
        objs.append(L.box("tw_floor", (w - 2 * t, dep + 0.6, 0.16), (0, fy + t + (dep + 0.6) / 2, zz), "wood_charred" if burnt else "planks_old"))
        objs.append(L.box("ladder", (0.5, 0.08, 5.0), (w / 2 - t - 0.5, fy + t + 0.6, zz - 2.5), "oak_beam"))
    # merlons on the three outer faces
    top = height
    objs.append(L.box("tw_band", (w + 0.2, t + 0.2, 0.25), (0, fy + t / 2, top - 0.12), m))
    merlons(objs, w, top, fy + t / 2, t * 0.6, m)
    for s in (-1, 1):
        merlons(objs, dep + 1.0, top, s * (w / 2 - t * 0.3), t * 0.6, m, axis="Y", x0=fy + (dep + 1.8) / 2)
    return L.join(objs, name)


def gate(name, burnt=False):
    """Porta Franca (Porta Romea), east gate: pointed travertine arch through a gate tower."""
    m = "city_wall" + ("_burnt" if burnt else "")
    W, D, H = 9.0, 7.0, 13.0
    pw, ps = 3.6, 3.4
    body = L.box("gate_body", (W, D, H + 4), (0, 0, (H - 4) / 2), m)
    L.cut(body, L.opening_cutter(pw, ps, "pointed", D + 2, (0, 0, 0.0)))
    objs = [body]
    for y in (-D / 2, D / 2):
        objs.append(L.arch_ring("gate_arch", pw, ps, "pointed", 0.55, 0.7, (0, y, 0.0), 0, "travertine_dressed"))
    # portcullis groove + gate leaves (open, against the passage walls)
    objs.append(L.box("groove_l", (0.25, 0.25, ps + 1.5), (-pw / 2 - 0.05, -D / 2 + 1.2, (ps + 1.5) / 2), "iron_forged"))
    objs.append(L.box("groove_r", (0.25, 0.25, ps + 1.5), (pw / 2 + 0.05, -D / 2 + 1.2, (ps + 1.5) / 2), "iron_forged"))
    for s in (-1, 1):
        lf = L.box("leaf", (0.12, pw / 2, ps + 0.6), (s * (pw / 2 - 0.08), -D / 2 + 2.2 + pw / 4, (ps + 0.6) / 2), "wood_charred" if burnt else "planks_old")
        objs.append(lf)
    objs.append(L.box("gate_band", (W + 0.2, D + 0.2, 0.3), (0, 0, H - 0.15), m))
    merlons(objs, W, H, -D / 2 + 0.4, 0.8, m)
    merlons(objs, W, H, D / 2 - 0.4, 0.8, m)
    return L.join(objs, name)


# ===================================================================== church
def church_santa_maria_assunta(name, burnt=False, with_placeholders=True):
    """Chiesa (pieve from the late 13th c.) di Santa Maria Assunta, Piazza Roma, Monteriggioni, AS IN 1300.
    Sources (godot/docs/village-research.md): BeWeB/CEI census sheet 5421; it.wikipedia; Moretti-Stopani
    via [8] there; monteriggioniturismo.it; OSM way 119205979 (footprint 20.2 x 10.1 m).
    KNOWN and modelled:
      * built 1213-1235; single rectangular nave + square scarsella (cross-vaulted), facade on the piazza
      * gabled ("a capanna") facade of golden travertine in very regular horizontal courses
      * portal: very slightly pointed arch, Florentine crescent extrados + moulded Pisan ring, bare lunette
        over a heavy architrave
      * oculus of carved cotto (foliage) with a ring coordinated with the portal
      * north flank: 2 double-splayed single lights with brick archivolts + 2 side portals
        (one is blocked today; date unknown -> both shown open, flagged [U]); south flank: 2 lights
      * eaves of both flanks AND the scarsella: cotto corbels carved with small human heads
      * scarsella: wide central single light + 2 side niches = late-13th-c. works (pieve elevation) -> present in 1300
      * presbytery raised three steps behind a pointed brick arch (arcone acuto in mattoni)
      * bell given by Siena 1298/99 -> a bell existed in 1300
    REMOVED (post-1300): 18th-c. campanile on the north corner of the tribune, 15th-c. tabernacles, 16th-c.
      choir, 19th-c. alterations incl. the plastered lunette barrel vaults of the nave, the 1990s altar.
    RECONSTRUCTED [U]: open timber trusses over the nave (the vaults are later); flank masonry = coursed
      stone; the 1299 bell hung in a small bell-gable (vela) on the nave's EAST gable, so the original
      facade keeps only its apex cross; door leaves; floor. Interior furnishings follow doc 13 (sacred_furnishings).
    Kit frame: facade at -Y (real azimuth ~206 deg, SSW, placed by the layout), altar at +Y."""
    nw, nl, nh = 10.1, 14.6, 8.6
    t = 0.85
    fm = "ashlar_travertine" + ("_burnt" if burnt else "")
    wm = "ashlar_coursed" + ("_burnt" if burnt else "")
    br = "brick_medieval" + ("_burnt" if burnt else "")
    td = "travertine_dressed" + ("_burnt" if burnt else "")
    objs = []
    fy = -nl / 2 - 2.8      # nave + scarsella (5.6 m) centred on the 20.2 m footprint
    pitch = 22.0
    rise = (nw / 2) * math.tan(math.radians(pitch))
    facade = L.box("facade", (nw, t, nh), (0, fy + t / 2, nh / 2), fm)
    fg = L.gable_wall("facade_gable", nw, nh, rise, t, fy + t / 2, fm)
    # portal
    pw, ps = 1.9, 2.75
    arch_k = "pointed_slight"
    L.cut(facade, L.opening_cutter(pw, ps, arch_k, 3.0, (0, fy + t / 2, 0.0)))
    objs.append(L.box("architrave", (pw + 0.5, t * 0.7, 0.5), (0, fy + t * 0.45, ps - 0.25 + 0.0), td))
    lun = L.prism("lunette", [p for p in L.arch_profile(pw, 0.0, arch_k)[2:]] + [(pw / 2, 0.0)], 0.2, 0, fm)
    lun.location = (0, fy + t * 0.5, ps)
    L.apply_tf(lun)
    objs.append(lun)
    objs.append(L.arch_ring("ghiera_pisana", pw, ps, arch_k, 0.3, t + 0.1, (0, fy + t / 2 - 0.03, 0.0), 0, td))
    objs.append(L.arch_ring("estradosso_fiorentino", pw + 0.6, ps, arch_k, 0.32, 0.22, (0, fy - 0.06, 0.0), 0, td))
    for sx in (-1, 1):   # jambs
        objs.append(L.box("jamb", (0.32, t + 0.1, ps), (sx * (pw / 2 + 0.16), fy + t / 2 - 0.03, ps / 2), td))
    objs.append(L.box("door_leaves", (pw, 0.12, ps - 0.25), (0, fy + t * 0.75, (ps - 0.25) / 2), "wood_charred" if burnt else "planks_old"))
    # oculus: carved cotto ring + outer ring matching the portal
    oz = nh - 1.2
    L.cut(facade, L.cyl("_oc", 0.55, 3.0, (0, fy + t / 2, oz), None, seg=24, axis="Y"))
    for nmr, r_out, r_in, d, m in (("oculus_cotto", 0.85, 0.55, t + 0.08, br), ("oculus_ghiera", 1.05, 0.85, 0.2, td)):
        ring = L.cyl(nmr, r_out, d, (0, fy + t / 2 - (0 if m == br else t / 2), oz), m, seg=24, axis="Y")
        L.cut(ring, L.cyl("_r", r_in, d + 1.0, (0, fy + t / 2, oz), None, seg=24, axis="Y"))
        objs.append(ring)
    objs += [facade, fg]
    # flanks: coursed stone, double-splayed lights with brick archivolts, corbel cornice with heads
    for s in (-1, 1):
        sw = L.box("flank", (t, nl - t, nh), (s * (nw / 2 - t / 2), fy + t + (nl - t) / 2, nh / 2), wm)
        for k, y in enumerate((fy + 4.3, fy + 10.3)):
            L.cut(sw, L.opening_cutter(0.28, 1.2, "round", 3.0, (s * (nw / 2 - t / 2), y, 4.4), math.pi / 2))
            objs.append(L.arch_ring("light_archivolt", 0.28, 1.2, "round", 0.16, t + 0.06, (s * (nw / 2 - t / 2), y, 4.4), math.pi / 2, br))
        if s < 0:   # north flank (Blender -X once placed with the facade SSW): two side portals
            for y in (fy + 2.4, fy + 7.4):
                L.cut(sw, L.opening_cutter(1.1, 2.1, "round", 3.0, (s * (nw / 2 - t / 2), y, 0.0), math.pi / 2))
                objs.append(L.arch_ring("side_portal", 1.1, 2.1, "round", 0.22, t + 0.06, (s * (nw / 2 - t / 2), y, 0.0), math.pi / 2, td))
                objs.append(L.box("side_door", (0.1, 1.1, 2.6), (s * (nw / 2 - t * 0.65), y, 1.3), "wood_charred" if burnt else "planks_old"))
        objs.append(sw)
        for k in range(int((nl - 0.6) / 0.62)):
            y = fy + 0.5 + k * 0.62
            objs.append(L.box("corbel_head", (0.36, 0.2, 0.24), (s * (nw / 2 + 0.12), y, nh - 0.2), br))
        objs.append(L.box("cornice", (0.5, nl, 0.14), (s * (nw / 2 + 0.1), fy + nl / 2, nh - 0.02), br))
    # east wall of the nave with the pointed brick arch into the presbytery
    ew = L.box("east", (nw, t, nh), (0, fy + nl - t / 2, nh / 2), wm)
    sc_w, sc_l, sc_h = 6.0, 5.6, 7.2
    arch_w = sc_w - 2 * 0.7
    L.cut(ew, L.opening_cutter(arch_w, 3.4, "pointed", 3.0, (0, fy + nl - t / 2, 0.0)))
    objs.append(L.arch_ring("arcone_acuto", arch_w, 3.4, "pointed", 0.4, t + 0.08, (0, fy + nl - t / 2, 0.0), 0, br))
    eg = L.gable_wall("east_gable", nw, nh, rise, t, fy + nl - t / 2, wm)
    objs += [ew, eg]
    # scarsella: square, cross-vaulted (vault not modelled: flat ceiling hidden by roof), corbels coordinated
    sy0 = fy + nl
    for s in (-1, 1):
        sd = L.box("sc_side", (0.7, sc_l, sc_h), (s * (sc_w / 2 - 0.35), sy0 + sc_l / 2, sc_h / 2), wm)
        # the two side niches (late 13th c.): shallow recess, inner face
        L.cut(sd, L.box("_niche", (0.5, 1.0, 1.4), (s * (sc_w / 2 - 0.7), sy0 + 2.6, 1.95), None))
        objs.append(sd)
        for k in range(8):
            objs.append(L.box("corbel_head", (0.36, 0.2, 0.24), (s * (sc_w / 2 + 0.12), sy0 + 0.4 + k * 0.65, sc_h - 0.2), br))
    scb = L.box("sc_back", (sc_w, 0.7, sc_h), (0, sy0 + sc_l - 0.35, sc_h / 2), wm)
    L.cut(scb, L.opening_cutter(0.7, 2.4, "pointed", 3.0, (0, sy0 + sc_l - 0.35, 2.6)))   # wide central light (late 13th c.)
    objs.append(L.arch_ring("east_light", 0.7, 2.4, "pointed", 0.18, 0.8, (0, sy0 + sc_l - 0.35, 2.6), 0, br))
    objs.append(scb)
    objs.append(L.box("sc_vault_ceiling", (sc_w - 1.4, sc_l - 0.7, 0.3), (0, sy0 + (sc_l - 0.7) / 2, sc_h - 0.6), "intonaco"))
    if not burnt:
        r2, rise2 = L.gable_roof("sc_roof", sc_w, sc_l, sc_h, 22, 0.35, 0.12, (0, sy0 + sc_l / 2, 0), "roof_coppi")
        g2 = L.gable_wall("sc_gable", sc_w, sc_h, rise2, 0.7, sy0 + sc_l - 0.35, wm)
        objs += [r2, g2]
        roof, _ = L.gable_roof("nave_roof", nw, nl, nh, pitch, 0.5, 0.16, (0, fy + nl / 2, 0), "roof_coppi")
        objs.append(roof)
        objs.append(L.cyl("ridge", 0.14, nl + 0.8, (0, fy + nl / 2, nh + rise + 0.03), "roof_coppi", seg=8, axis="Y"))
        for k in range(5):   # open timber trusses [U: reconstruction; the present vaults are later]
            y = fy + 2.0 + k * 2.7
            objs.append(L.box("tie", (nw - 0.4, 0.28, 0.32), (0, y, nh - 0.3), "oak_beam"))
            objs.append(L.box("king", (0.24, 0.24, rise - 0.3), (0, y, nh + (rise - 0.3) / 2), "oak_beam"))
            for s in (-1, 1):   # principal rafter as an explicit XZ profile (eave -> ridge), under the roof slab
                xe = s * (nw / 2 - t)
                zr = nh + rise - 0.35
                ze = nh + (t) * math.tan(math.radians(pitch)) - 0.35
                prof = [(xe, ze - 0.26), (0.0, zr - 0.26), (0.0, zr), (xe, ze)]
                if s < 0:
                    prof = prof[::-1]
                objs.append(L.prism("rafter", prof, 0.24, y - 0.12, "oak_beam"))
    # floors: nave cotto; presbytery raised THREE steps (0.16 m each)
    sanct_z = 0.48
    objs.append(L.box("floor", (nw - 2 * t, nl - 2 * t + 0.1, 0.1), (0, fy + nl / 2, 0.05), "cotto_floor"))
    objs.append(L.box("sc_floor", (sc_w - 1.4, sc_l - 0.7 + 0.85, sanct_z), (0, sy0 + (sc_l - 0.7) / 2 - 0.42, sanct_z / 2), "cotto_floor"))
    for k in range(3):
        objs.append(L.box("presb_step", (arch_w + 0.6, 0.32, 0.16 * (k + 1)), (0, sy0 - t - 0.16 - (2 - k) * 0.32, 0.08 * (k + 1)), td))
    objs.append(L.box("step", (pw + 1.6, 0.9, 0.25), (0, fy - 0.45, 0.125), td))
    objs.append(L.box("found", (nw + 0.3, nl + sc_l + 0.3, 1.5), (0, fy + (nl + sc_l) / 2, -0.75), "ashlar_coursed"))
    # facade apex: plain Latin cross (no corpus), allowed for a gable finial (docs/church-accuracy.md #4)
    bz = nh + rise
    objs.append(L.box("cross_v", (0.12, 0.12, 1.1), (0, fy + t / 2, bz + 0.55), "iron_forged"))
    objs.append(L.box("cross_h", (0.6, 0.12, 0.12), (0, fy + t / 2, bz + 0.75), "iron_forged"))
    # bell-gable on the nave's east gable for the 1298/99 Sienese bell [RECONSTRUCTION, flagged]
    ey = fy + nl - t / 2
    vela = L.box("vela", (1.9, 0.7, 2.2), (0, ey, bz + 0.9), wm)
    L.cut(vela, L.opening_cutter(0.9, 0.8, "round", 2.0, (0, ey, bz + 0.3)))
    objs.append(vela)
    objs.append(L.cyl("bell_1299", 0.3, 0.5, (0, ey, bz + 0.8), "bronze", seg=14, r2=0.17))
    objs.append(L.box("bell_yoke", (1.0, 0.16, 0.16), (0, ey, bz + 1.12), "oak_beam"))
    screen_y = sy0 - t - 1.6 - 2.2     # low tramezzo 2.2 m west of the presbytery steps
    altar_y = sy0 + sc_l / 2 + 0.3
    if with_placeholders:
        sacred_furnishings(objs, nw - 2 * t, fy + t, screen_y, altar_y, sc_w - 1.4, sanct_z, pw, sy0 + sc_l - 0.7, burnt)
    ob = L.join(objs, name)
    if with_placeholders:
        attach_markers(ob, sacred_markers(nw - 2 * t, fy + t, screen_y, altar_y, sc_w - 1.4, sanct_z, pw))
    return ob


# ===================================================================== sacred furnishings (doc 13)
def sacred_furnishings(objs, inner_w, west_y, screen_y, altar_y, sanct_w, sanct_z, door_w, sanct_back_y, burnt=False):
    """Fixed, architectural furnishings exactly as docs/design/13-liturgy-and-orthodoxy.md §2:
      * baptismal font near the west door (pieve with baptismal rights)          §2.1 [S]
      * holy-water stoup beside the door                                         §2.1 [S]
      * NO pews or benches                                                       §2.1 [S]
      * low tramezzo: parapet with a central doorway, laity west / clergy east   §2.2 [S/U]
      * fixed stone altar, consecrated mensa with sealed sepulcrum               §2.3 [S]
      * locked wall aumbry on the GOSPEL side (left facing the altar) + lamp      §2.4 [U, defensible]
      * Lenten veil rod across the sanctuary before the altar                     §2.5 [S]
    Movable sacred objects (altar cross, the TWO candlesticks, painted cross, pyx, lamp, veil
    cloth) are NOT modelled here: they are named marker nodes for the props owner (ARTIST/CHURCH).
    Kit frame: facade at -Y, altar at +Y, so the Gospel side (left facing the altar) is -X.
    Which side of the door the font/stoup stand on is not fixed by doc 13: font on the Gospel
    (-X) side, stoup on the right of the entrance (+X) [U, our decision, flagged]."""
    st = "travertine_dressed" + ("_burnt" if burnt else "")
    # font: octagonal basin on a stepped base
    fx, fyy = -inner_w / 2 + 1.4, west_y + 1.6
    objs.append(L.cyl("font_step", 0.85, 0.18, (fx, fyy, 0.09), st, seg=8))
    objs.append(L.cyl("font_shaft", 0.32, 0.55, (fx, fyy, 0.18 + 0.275), st, seg=8))
    basin = L.cyl("font_basin", 0.62, 0.42, (fx, fyy, 0.73 + 0.21), st, seg=8)
    L.cut(basin, L.cyl("_fb", 0.5, 0.5, (fx, fyy, 0.73 + 0.21 + 0.12), None, seg=8))
    objs.append(basin)
    objs.append(L.cyl("font_cover", 0.6, 0.06, (fx, fyy, 1.18), "planks_old" if not burnt else "wood_charred", seg=8))  # covered and locked (Lateran IV c.20 applies to chrism; fonts were covered)
    # stoup: small bowl on a column right of the door
    sx = door_w / 2 + 0.7
    objs.append(L.cyl("stoup_col", 0.09, 0.85, (sx, west_y + 0.35, 0.425), st, seg=8))
    bowl = L.cyl("stoup_bowl", 0.22, 0.16, (sx, west_y + 0.35, 0.93), st, seg=10, r2=0.14)
    L.cut(bowl, L.cyl("_sb", 0.17, 0.2, (sx, west_y + 0.35, 1.0), None, seg=10))
    objs.append(bowl)
    # tramezzo: low parapet (1.15 m) across the nave with a central doorway (1.6 m), beam above
    door = 1.6
    half = (inner_w - door) / 2
    for s in (-1, 1):
        objs.append(L.box("tramezzo", (half, 0.3, 1.15), (s * (door / 2 + half / 2), screen_y, 0.575), st))
        objs.append(L.box("tramezzo_cap", (half + 0.04, 0.38, 0.08), (s * (door / 2 + half / 2), screen_y, 1.19), st))
    # screen beam (trave) spanning the nave at 4.2 m: carries the painted cross (marker), and the Lenten veil hangs east of it
    objs.append(L.box("screen_beam", (inner_w, 0.28, 0.32), (0, screen_y, 4.2), "oak_beam" if not burnt else "wood_charred"))
    # sanctuary step already in the shell; fixed stone altar: block + overhanging mensa
    objs.append(L.box("altar_block", (1.9, 0.95, 0.95), (0, altar_y, sanct_z + 0.475), st))
    objs.append(L.box("altar_mensa", (2.1, 1.1, 0.12), (0, altar_y, sanct_z + 0.95 + 0.06), "marble_altar"))
    objs.append(L.box("altar_predella", (2.6, 1.9, 0.15), (0, altar_y - 0.25, sanct_z + 0.075), st))  # footpace
    # aumbry: Gospel side (-X) wall of the sanctuary, carved stone frame, iron-bound locked door
    ax = -sanct_w / 2 + 0.02
    ay = altar_y - 0.3
    objs.append(L.box("aumbry_frame", (0.16, 0.85, 0.95), (ax + 0.08, ay, sanct_z + 1.45), st))
    objs.append(L.box("aumbry_door", (0.06, 0.55, 0.62), (ax + 0.18, ay, sanct_z + 1.45), "planks_old" if not burnt else "wood_charred"))
    for dz in (-0.18, 0.18):
        objs.append(L.box("aumbry_strap", (0.02, 0.58, 0.05), (ax + 0.22, ay, sanct_z + 1.45 + dz), "iron_forged"))
    objs.append(L.box("aumbry_lock", (0.03, 0.1, 0.12), (ax + 0.23, ay + 0.18, sanct_z + 1.45), "iron_forged"))
    objs.append(L.box("lamp_bracket", (0.6, 0.04, 0.04), (ax + 0.3, ay, sanct_z + 2.6), "iron_forged"))
    # Lenten veil rod across the sanctuary entrance, east of the screen
    objs.append(L.cyl("lenten_veil_rod", 0.035, sanct_w + 0.2, (0, altar_y - 1.6, sanct_z + 4.0), "iron_forged", seg=8, axis="X"))


def sacred_markers(inner_w, west_y, screen_y, altar_y, sanct_w, sanct_z, door_w):
    """Marker nodes (Empties -> Node3D in Godot) for movable sacred props, per doc 13."""
    ax = -sanct_w / 2 + 0.25
    return [
        ("SACRED_altar_cross_ON_MENSA_doc13_2.3", (0, altar_y + 0.25, sanct_z + 1.02)),
        ("SACRED_candlestick_1_of_2_doc13_2.3", (-0.7, altar_y + 0.25, sanct_z + 1.02)),
        ("SACRED_candlestick_2_of_2_doc13_2.3", (0.7, altar_y + 0.25, sanct_z + 1.02)),
        ("SACRED_painted_cross_ON_SCREEN_BEAM_doc13_2.2", (0, screen_y, 4.36)),
        ("SACRED_aumbry_pyx_INSIDE_LOCKED_doc13_2.4", (ax, altar_y - 0.3, sanct_z + 1.45)),
        ("SACRED_sanctuary_lamp_BEFORE_AUMBRY_doc13_2.4", (ax + 0.35, altar_y - 0.3, sanct_z + 2.0)),
        ("SACRED_lenten_veil_HANGS_FROM_ROD_doc12_doc13_2.5", (0, altar_y - 1.6, sanct_z + 4.0)),
        ("SACRED_antependium_FRONT_OF_ALTAR_plain_in_Lent_doc13_2.3", (0, altar_y - 0.56, sanct_z + 0.5)),
    ]


def attach_markers(ob, markers):
    for nm, loc in markers:
        e = bpy.data.objects.new(nm, None)
        e.empty_display_type = "ARROWS"
        e.location = loc
        bpy.context.scene.collection.objects.link(e)
        e.parent = ob


# ===================================================================== well, yard, garden
def well(name):
    objs = []
    head = L.cyl("wellhead", 0.95, 0.95, (0, 0, 0.475), "ashlar_travertine", seg=16)
    L.cut(head, L.cyl("_in", 0.62, 3.0, (0, 0, 0.5), None, seg=16))
    objs.append(head)
    objs.append(L.cyl("water", 0.62, 0.05, (0, 0, -0.6), "iron_forged", seg=16))
    for s in (-1, 1):
        objs.append(L.box("post", (0.3, 0.3, 2.3), (s * 0.85, 0, 1.15), "ashlar_coursed"))
    objs.append(L.box("beam", (2.1, 0.22, 0.22), (0, 0, 2.2), "oak_beam"))
    objs.append(L.cyl("pulley", 0.2, 0.1, (0, 0, 2.0), "oak_beam", seg=12, axis="Y"))
    objs.append(L.cyl("rope", 0.015, 1.4, (0.2, 0, 1.3), "linen_coarse", seg=6))
    objs.append(L.cyl("bucket", 0.18, 0.32, (0.2, 0, 0.75), "planks_old", seg=10, r2=0.15))
    objs.append(L.cyl("step", 1.25, 0.15, (0, 0, 0.075), "ashlar_coursed", seg=16))
    return L.join(objs, name)


def mason_yard(name, seed=4):
    """Stonemason's yard (Tomas's workshop): blocks, banker, sheerlegs with lewis, tools."""
    rng = random.Random(seed)
    objs = []
    # rough blocks from the quarry
    for k in range(9):
        s = (rng.uniform(0.5, 1.0), rng.uniform(0.4, 0.8), rng.uniform(0.35, 0.6))
        b = L.box("rough", s, (rng.uniform(-3.5, -1.2), rng.uniform(-1.5, 1.5), s[2] / 2 + (0.0 if k < 6 else 0.5)), "rubble_wall")
        b.rotation_euler = (0, 0, rng.uniform(-0.4, 0.4))
        L.apply_tf(b)
        objs.append(b)
    # squared ashlar stack on timber skids
    for i in range(3):
        for j in range(2):
            objs.append(L.box("ashlar", (0.6, 0.35, 0.3), (1.6 + i * 0.64, -1.2 + j * 0.4, 0.25 + 0.31 * (j == 1 and i < 2)), "ashlar_travertine"))
    objs.append(L.box("skid", (2.2, 0.12, 0.1), (2.2, -1.3, 0.05), "oak_beam"))
    objs.append(L.box("skid", (2.2, 0.12, 0.1), (2.2, -0.9, 0.05), "oak_beam"))
    # banker (work bench): stone block on a timber trestle, block being dressed on top
    objs.append(L.box("banker_leg", (0.25, 0.7, 0.75), (0.0, 0.0, 0.375), "oak_beam"))
    objs.append(L.box("banker_leg", (0.25, 0.7, 0.75), (1.0, 0.0, 0.375), "oak_beam"))
    objs.append(L.box("banker_top", (1.4, 0.8, 0.12), (0.5, 0.0, 0.81), "planks_old"))
    objs.append(L.box("work_block", (0.6, 0.45, 0.35), (0.5, 0.0, 1.05), "ashlar_travertine"))
    # tools: mallet (mazzuolo), point and claw chisels, square
    objs.append(L.cyl("mallet_head", 0.07, 0.18, (0.95, 0.25, 0.94), "oak_beam", seg=8, axis="X"))
    objs.append(L.cyl("mallet_handle", 0.018, 0.3, (0.95, 0.4, 0.89), "oak_beam", seg=6, axis="Y"))
    for k in range(3):
        objs.append(L.cyl("chisel", 0.012, 0.22, (0.1 + k * 0.06, 0.28, 0.89), "iron_forged", seg=6, axis="Y"))
    objs.append(L.box("square_a", (0.4, 0.03, 0.01), (0.2, -0.3, 0.875), "iron_forged"))
    objs.append(L.box("square_b", (0.03, 0.25, 0.01), (0.02, -0.18, 0.875), "iron_forged"))
    # lifting frame: sheerlegs (three poles) with pulley, rope and lewis on a block
    top = Vector((2.4, 1.8, 4.2))
    for a in (0.0, 2.1, 4.2):
        foot = Vector((2.4 + 1.5 * math.cos(a), 1.8 + 1.5 * math.sin(a), 0))
        v = top - foot
        p = L.cyl("pole", 0.08, v.length, (0, 0, 0), "oak_beam", seg=8)
        p.rotation_euler = v.to_track_quat("Z", "Y").to_euler()
        p.location = (foot + top) / 2
        L.apply_tf(p)
        objs.append(p)
    objs.append(L.cyl("pulley", 0.14, 0.08, (2.4, 1.8, 3.95), "oak_beam", seg=10, axis="X"))
    objs.append(L.cyl("rope", 0.018, 2.8, (2.4, 1.8, 2.5), "linen_coarse", seg=6))
    objs.append(L.box("lewis", (0.1, 0.06, 0.25), (2.4, 1.8, 1.05), "iron_forged"))
    objs.append(L.box("hoisted_block", (0.7, 0.45, 0.4), (2.4, 1.8, 0.75), "ashlar_coursed"))
    # mortar trough and lime/sand heap
    tr = L.box("trough", (1.2, 0.6, 0.3), (-1.0, 2.2, 0.15), "planks_old")
    objs.append(tr)
    objs.append(L.cyl("sand", 0.9, 0.6, (-2.6, 2.4, 0.3), "earth_road", seg=10, r2=0.1))
    # chips/dust patch
    objs.append(L.box("chips", (3.0, 2.4, 0.03), (0.6, 0.2, 0.015), "dry_ground"))
    return L.join(objs, name)


def garden(name, w=8.0, d=6.0, seed=2):
    """Orto (kitchen garden) inside the walls: low dry-stone enclosure, earth beds, reed stakes."""
    rng = random.Random(seed)
    objs = []
    for (sx, sy, lx, ly) in ((0, -d / 2, w, 0.5), (0, d / 2, w, 0.5), (-w / 2, 0, 0.5, d), (w / 2, 0, 0.5, d)):
        objs.append(L.box("dry_wall", (lx, ly, 0.8), (sx, sy, 0.4), "rubble_mossy"))
    for k in range(int((d - 1.2) / 0.9)):
        objs.append(L.box("bed", (w - 1.4, 0.55, 0.18), (0, -d / 2 + 0.95 + k * 0.9, 0.09), "mud"))
    for k in range(12):
        objs.append(L.cyl("stake", 0.015, 1.4, (rng.uniform(-w / 2 + 1, w / 2 - 1), rng.uniform(-d / 2 + 1, d / 2 - 1), 0.7), "planks_weathered", seg=5))
    return L.join(objs, name)


def terrace_wall(name, length=6.0, height=1.3, seed=8):
    """Dry-stone retaining wall of a farm terrace (muro a secco / ciglione), slight batter, earth behind (+Y)."""
    rng = random.Random(seed)
    objs = [L.box("wall", (length, 0.7, height + 0.6), (0, 0, (height - 0.6) / 2), "rubble_mossy")]
    objs.append(L.box("cap", (length, 0.8, 0.18), (0, 0.05, height + 0.05), "rubble_wall"))
    objs.append(L.box("earth", (length, 3.0, 0.4), (0, 1.85, height - 0.2), "dry_ground"))
    for k in range(5):
        objs.append(L.box("stone", (rng.uniform(0.3, 0.6), 0.5, rng.uniform(0.2, 0.35)), (rng.uniform(-length / 2 + 0.4, length / 2 - 0.4), -0.25, rng.uniform(0.2, height - 0.2)), "rubble_wall"))
    return L.join(objs, name)


def farmhouse(name, burnt=False, seed=9):
    """Podere farmhouse c.1300 outside the walls: one-storey stone dwelling over a byre reached by an
    external stair, plank-roofed lean-to (capanna) for hay/tools, a threshing floor (aia) of beaten earth."""
    h = house(name + "_core", 6.0, 6.0, 2, wall_m="rubble_wall", quoin_m="rubble_wall", shop=False, stair="right", windows_per_floor=1, seed=seed, burnt=burnt)
    objs = [h]
    objs.append(L.box("lean_to_back", (0.5, 4.0, 2.6), (-5.2, 0, 1.3), "rubble_wall"))
    for y in (-1.8, 1.8):
        objs.append(L.box("post", (0.22, 0.22, 2.9), (-3.4, y, 1.45), "oak_beam"))
    if not burnt:
        lr = L.box("lean_to_roof", (2.8, 4.6, 0.1), (-4.1, 0, 3.0), "planks_roof")
        lr.rotation_euler = (0, math.radians(-12), 0)
        L.apply_tf(lr)
        objs.append(lr)
    objs.append(L.cyl("aia", 4.0, 0.06, (0, -8.0, 0.03), "dry_ground", seg=20))
    objs.append(L.cyl("haystack", 1.2, 2.6, (4.5, -7.0, 1.3), "dry_ground", seg=10, r2=0.2))
    return L.join(objs, name)


# ===================================================================== catalogue
PIECES = {
    "house_bottega": lambda: house("house_bottega", 6.0, 8.0, 2, seed=1, stair="right"),
    "house_bottega_burnt": lambda: house("house_bottega_burnt", 6.0, 8.0, 2, seed=1, stair="right", burnt=True),
    "house_tower": lambda: house("house_tower", 5.0, 6.5, 3, wall_m="rubble_wall", base_m="ashlar_coursed", shop=False, door_kind="pointed", stair=None, windows_per_floor=1, seed=2),
    "house_tower_burnt": lambda: house("house_tower_burnt", 5.0, 6.5, 3, wall_m="rubble_wall", base_m="ashlar_coursed", shop=False, door_kind="pointed", stair=None, windows_per_floor=1, seed=2, burnt=True),
    "house_small": lambda: house("house_small", 5.0, 5.0, 1, wall_m="rubble_mossy", quoin_m="rubble_wall", shop=False, stair=None, seed=3),
    "house_long": lambda: house("house_long", 9.0, 7.0, 2, wall_m="plaster_over_stone", shop=True, stair="left", windows_per_floor=3, seed=5),
    "house_long_burnt": lambda: house("house_long_burnt", 9.0, 7.0, 2, wall_m="plaster_over_stone", shop=True, stair="left", windows_per_floor=3, seed=5, burnt=True),
    "house_mason": lambda: house("house_mason", 7.0, 8.0, 2, wall_m="rubble_wall", base_m="ashlar_travertine", shop=True, shop_kind="round", stair="left", seed=7),
    "wall_segment": lambda: wall_segment("wall_segment"),
    "wall_segment_burnt": lambda: wall_segment("wall_segment_burnt", burnt=True),
    "tower": lambda: tower("tower"),
    "gate": lambda: gate("gate"),
    "church_santa_maria_assunta": lambda: church_santa_maria_assunta("church_santa_maria_assunta"),
    "church_santa_maria_assunta_burnt": lambda: church_santa_maria_assunta("church_santa_maria_assunta_burnt", burnt=True),
    "well": lambda: well("well"),
    "mason_yard": lambda: mason_yard("mason_yard"),
    "garden": lambda: garden("garden"),
    "terrace_wall": lambda: terrace_wall("terrace_wall"),
    "farmhouse": lambda: farmhouse("farmhouse"),
    "farmhouse_burnt": lambda: farmhouse("farmhouse_burnt", burnt=True),
}


PREFIX = "monteriggioni_"   # user decision: the opening village IS Monteriggioni; assets named monteriggioni_*


def build(name):
    L.reset_scene()
    L._MATS.clear()
    ob = PIECES[name]()
    ob.name = PREFIX + name
    path = L.export_glb([ob], os.path.join(KIT, f"{PREFIX}{name}.glb"))
    STATS[PREFIX + name] = {"tris": L.tris(ob), "mats": [m.name if m else "NONE" for m in ob.data.materials],
                   "size": [round(v, 2) for v in ob.dimensions]}
    print("KIT", PREFIX + name, STATS[PREFIX + name])
    if not NO_RENDER:
        L.render_setup((960, 720))
        g = L.box("ground", (80, 80, 0.1), (0, 0, -0.05), "cobble_square")
        L.world_box_uv(g)
        L.camera_frame([ob], elev=20, azim=-38, lens=45)
        for lt in ("studio", "night"):
            L.lighting(lt)
            if lt == "night":
                d = max(ob.dimensions.x, ob.dimensions.y)
                L.point((-d * 0.4, -d * 0.7, 1.5), 1500, (1.0, 0.5, 0.18), 0.5, "fire1")
                L.point((d * 0.5, -d * 0.4, 1.0), 900, (1.0, 0.45, 0.15), 0.5, "fire2")
            L.render(os.path.join(L.RENDERS, f"kit_{PREFIX}{name}_{lt}.png"))
        if name.startswith("church") or name.startswith("farmhouse") or name == "gate":
            for o in [o for o in bpy.data.objects if o.type == "CAMERA"]:
                bpy.data.objects.remove(o, do_unlink=True)
            L.lighting("studio")
            L.camera_frame([ob], elev=24, azim=150, lens=45)
            L.render(os.path.join(L.RENDERS, f"kit_{PREFIX}{name}_rear.png"))
            if name.startswith("church"):   # interior: from inside the west door toward the altar (doc 13 check)
                for o in [o for o in bpy.data.objects if o.type == "CAMERA"]:
                    bpy.data.objects.remove(o, do_unlink=True)
                cd = bpy.data.cameras.new("int")
                cd.lens = 16
                cam = bpy.data.objects.new("int", cd)
                bpy.context.scene.collection.objects.link(cam)
                cam.location = (2.4, -8.7, 1.7)
                cam.rotation_euler = (math.radians(86), 0, math.radians(10))
                bpy.context.scene.camera = cam
                L.point((0, -2, 6), 1500, (1.0, 0.9, 0.75), 1.0, "int_fill")
                L.point((0, 6.5, 3), 500, (1.0, 0.85, 0.6), 0.5, "int_sanct")
                L.render(os.path.join(L.RENDERS, f"kit_{PREFIX}{name}_interior.png"))
    return path


if __name__ == "__main__":
    names = WANT or list(PIECES)
    for n in names:
        build(n)
    import json
    sp = os.path.join(KIT, "kit_stats.json")
    old = json.load(open(sp)) if os.path.exists(sp) else {}
    old.update(STATS)
    json.dump(old, open(sp, "w"), indent=1)
