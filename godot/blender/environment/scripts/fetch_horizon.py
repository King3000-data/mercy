"""Real-world backdrop for the Monteriggioni level: distant terrain ring + real landmarks.

    py godot/blender/environment/scripts/fetch_horizon.py

Replaces the old fictional "Count's castle on a crag" backdrop (removed from the story with the
Dracula-like noble villain). Every background landmark is a REAL place, at its true bearing and
distance, shown as it was c.1300, and only if it is actually visible from Monteriggioni
(line of sight tested on the DEM, with Earth curvature + standard refraction).

Writes godot/blender/environment/data/:
  horizon_dem.npy / horizon_dem.json   +-24 km, 120 m grid, heights a.s.l. (AWS Terrain Tiles z11)
  landmarks.json                        local x/y (m), ground height, bearing, distance, visibility
"""
import io, json, math, os, time
import numpy as np
import requests
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
D = os.path.join(HERE, "..", "data")
CACHE = os.path.join(os.environ.get("LOCALAPPDATA", os.path.expanduser("~")), "hermes", "cache", "scratch", "env", "tiles")
os.makedirs(CACHE, exist_ok=True)
LAT0, LON0 = 43.38998, 11.22374
KX = 111320.0 * math.cos(math.radians(LAT0))
KY = 110574.0
UA = {"User-Agent": "MERCY-game/1.0 (horizon build)"}

# What stood there in 1300 (sources in godot/docs/village-research.md). "h" = landmark height above
# its ground for the visibility test; "keep" lists what to model, "omit" what did NOT exist yet.
LANDMARKS = [
    dict(id="abbadia_a_isola", name="Abbadia a Isola (Badia dei SS. Salvatore e Cirino)", lat=43.39060, lon=11.19060, h=18,
         keep="Romanesque abbey church (consecrated 1001; three aisles, apses), monastery, its walls; the abbey's marsh/lake (Isola) lowland",
         omit="later bell tower top, 18th-c. alterations"),
    dict(id="strove", name="Strove (castello / pieve S. Martino)", lat=43.37910, lon=11.17207, h=15,
         keep="small walled hamlet, church", omit=""),
    dict(id="castel_pietraio", name="Castel Pietraio", lat=43.37590, lon=11.17830, h=20,
         keep="fortified tower-house / castle (12th-13th c.)", omit="later villa additions"),
    dict(id="colle_val_d_elsa", name="Colle di Val d'Elsa (Colle Alta)", lat=43.42140, lon=11.12050, h=25,
         keep="walled hill town on its ridge, towers, the Elsa valley below", omit="Duomo of 1603, 16th-c. Porta Nova, Palazzo Campana (1539)"),
    dict(id="san_gimignano", name="San Gimignano", lat=43.46770, lon=11.04320, h=54,
         keep="walled hill town with many tower-houses (dozens c.1300; Torre Grossa 54 m, finished 1311 - under construction)",
         omit="nothing later than 1300 on the skyline is major"),
    dict(id="siena", name="Siena", lat=43.31800, lon=11.33100, h=48,
         keep="three-ridged walled city, Duomo with its dome (1264) and the lower facade (Giovanni Pisano, 1284-97), many tower-houses",
         omit="Torre del Mangia (1338-48), Duomo Nuovo (1339), cathedral campanile (finished 1313), Palazzo Pubblico upper storeys (1297-1310, building site in 1300)"),
    dict(id="monte_maggio", name="Montemaggio (Montagnola Senese, 658-671 m)", lat=43.35245, lon=11.20091, h=0,
         keep="wooded ridge (holm oak / chestnut), charcoal-burners' smoke", omit=""),
    dict(id="chianti_hills", name="Chianti hills (Castellina direction)", lat=43.47000, lon=11.29000, h=0,
         keep="wooded ridges with castles (Castellina in Chianti was a Florentine outpost)", omit=""),
    dict(id="poggibonsi_poggio_imperiale", name="Poggio Bonizio (destroyed 1270) - Poggibonsi", lat=43.46500, lon=11.14800, h=0,
         keep="in 1300: the hill of the destroyed Ghibelline town (razed 1270); new Poggibonsi in the valley below",
         omit="the Medicean Fortezza di Poggio Imperiale (1488)"),
]


def to_local(lat, lon):
    return ((lon - LON0) * KX, (lat - LAT0) * KY)


def tile_xy(lat, lon, z):
    n = 2 ** z
    x = (lon + 180) / 360 * n
    y = (1 - math.log(math.tan(math.radians(lat)) + 1 / math.cos(math.radians(lat))) / math.pi) / 2 * n
    return x, y


def get_tile(z, tx, ty):
    p = os.path.join(CACHE, f"t{z}_{tx}_{ty}.png")
    if not os.path.exists(p):
        for i in range(4):
            try:
                r = requests.get(f"https://s3.amazonaws.com/elevation-tiles-prod/terrarium/{z}/{tx}/{ty}.png", headers=UA, timeout=60)
                r.raise_for_status()
                open(p, "wb").write(r.content)
                break
            except Exception as ex:
                print("retry", ex)
                time.sleep(2 + 2 * i)
    a = np.asarray(Image.open(p).convert("RGB"), np.float32)
    return a[..., 0] * 256 + a[..., 1] + a[..., 2] / 256 - 32768


def sample_grid(half, step, z):
    n = int(2 * half / step) + 1
    xs = np.linspace(-half, half, n)
    grid = np.zeros((n, n), np.float32)
    tiles = {}
    for r, y in enumerate(xs):
        lat = LAT0 + y / KY
        for c, x in enumerate(xs):
            lon = LON0 + x / KX
            fx, fy = tile_xy(lat, lon, z)
            tx, ty = int(fx), int(fy)
            if (tx, ty) not in tiles:
                tiles[(tx, ty)] = get_tile(z, tx, ty)
            t = tiles[(tx, ty)]
            px, py = (fx - tx) * 256, (fy - ty) * 256
            x0, y0 = min(254, int(px)), min(254, int(py))
            ax, ay = px - x0, py - y0
            grid[r, c] = (t[y0, x0] * (1 - ax) * (1 - ay) + t[y0, x0 + 1] * ax * (1 - ay) + t[y0 + 1, x0] * (1 - ax) * ay + t[y0 + 1, x0 + 1] * ax * ay)
    return grid, len(tiles)


def h_at(grid, half, step, x, y):
    c, r = (x + half) / step, (y + half) / step
    c0, r0 = int(c), int(r)
    if not (0 <= c0 < grid.shape[1] - 1 and 0 <= r0 < grid.shape[0] - 1):
        return None
    fc, fr = c - c0, r - r0
    return float(grid[r0, c0] * (1 - fc) * (1 - fr) + grid[r0, c0 + 1] * fc * (1 - fr) + grid[r0 + 1, c0] * (1 - fc) * fr + grid[r0 + 1, c0 + 1] * fc * fr)


def visible(grid, half, step, eye, target, steps=600):
    """Line of sight with curvature + refraction (k=0.13): drop = d^2 (1-k) / (2R)."""
    R = 6371000.0
    (ex, ey, ez), (tx, ty, tz) = eye, target
    D = math.hypot(tx - ex, ty - ey)
    worst = -1e9
    for i in range(1, steps):
        t = i / steps
        x, y = ex + (tx - ex) * t, ey + (ty - ey) * t
        g = h_at(grid, half, step, x, y)
        if g is None:
            continue
        d = D * t
        drop_g = d * d * 0.87 / (2 * R)
        line = ez + (tz - D * D * 0.87 / (2 * R) - ez) * t
        # terrain relative to the straight sight line (in the curved-earth frame)
        clearance = line - (g - drop_g + 0.0) - (d * (D - d) * 0.0)
        worst = max(worst, -clearance)
    return worst < 0, round(-worst, 1)


def main():
    half, step, z = 24000.0, 120.0, 11
    grid, nt = sample_grid(half, step, z)
    np.save(os.path.join(D, "horizon_dem.npy"), grid)
    json.dump({"half_m": half, "step_m": step, "size": list(grid.shape), "zoom": z, "rows": "south->north", "cols": "west->east",
               "origin": [LAT0, LON0], "min": float(grid.min()), "max": float(grid.max()),
               "source": "AWS Terrain Tiles (terrarium), Mapzen/Tilezen; SRTM, EU-DEM (Copernicus)"},
              open(os.path.join(D, "horizon_dem.json"), "w"), indent=1)
    print("horizon grid", grid.shape, "tiles", nt, "min/max", grid.min(), grid.max())
    eye_ground = h_at(grid, half, step, 0, 0)
    eye = (0.0, 0.0, eye_ground + 15.0)          # top of the walls / church roof
    out = []
    for lm in LANDMARKS:
        x, y = to_local(lm["lat"], lm["lon"])
        g = h_at(grid, half, step, x, y)
        vis, margin = visible(grid, half, step, eye, (x, y, g + max(lm["h"], 5)))
        if lm["h"] == 0:   # a ridge is its own horizon: it is drawn by the terrain ring, the LOS test does not apply
            vis, margin = "ridge (horizon terrain)", 0.0
        brg = (math.degrees(math.atan2(x, y)) + 360) % 360
        e = dict(lm, x=round(x, 1), y=round(y, 1), ground=round(g, 1), distance_km=round(math.hypot(x, y) / 1000, 2),
                 bearing_deg=round(brg, 1), visible_from_walls=vis, los_margin_m=margin)
        out.append(e)
        print(f"{lm['id']:28s} {e['distance_km']:6.2f} km  brg {brg:5.1f}  ground {g:6.1f}  visible={vis} ({margin:+.0f} m)")
    json.dump({"eye_local": eye, "eye_note": "Monteriggioni walls, 15 m above the ground at the piazza", "landmarks": out},
              open(os.path.join(D, "landmarks.json"), "w"), indent=1)


if __name__ == "__main__":
    main()
