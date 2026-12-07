"""Fetch the real-world source data for the opening village (Monteriggioni, SI).

Run with a Python that has numpy + Pillow + requests (here: `py -3.12`):
    py godot/blender/environment/scripts/fetch_village_data.py

Outputs (godot/blender/environment/data/):
  monteriggioni_osm.json   OpenStreetMap ways/nodes, local metres (ODbL 1.0,
                           (c) OpenStreetMap contributors - attribution required)
  monteriggioni_dem.npy    float32 height grid (m a.s.l.), 2 m spacing
  monteriggioni_dem.json   grid metadata (origin, spacing, size)
Local frame: origin = Piazza / church area (43.38998 N, 11.22374 E),
+X = east, +Y = north, metres (equirectangular, error < 1 cm over 500 m).

DEM source: AWS Terrain Tiles (Mapzen "terrarium" encoding), open data;
for Italy the tiles are built from SRTM / EU-DEM / national sources.
Attribution text recorded in godot/CREDITS.md.
"""
import io, json, math, os, sys, time
import numpy as np
import requests
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
DATA = os.path.normpath(os.path.join(HERE, "..", "data"))
os.makedirs(DATA, exist_ok=True)

C_LAT, C_LON = 43.38998, 11.22374
BBOX = (43.3840, 11.2160, 43.3950, 11.2310)  # s, w, n, e
MIRRORS = [
    "https://overpass-api.de/api/interpreter",
    "https://maps.mail.ru/osm/tools/overpass/api/interpreter",
    "https://overpass.kumi.systems/api/interpreter",
]
UA = {"User-Agent": "MERCY-game-research/1.0 (offline village reconstruction)"}


def to_local(lat, lon):
    x = (lon - C_LON) * 111320.0 * math.cos(math.radians(C_LAT))
    y = (lat - C_LAT) * 110574.0
    return round(x, 2), round(y, 2)


def fetch_osm(raw_path=None):
    """raw_path: optional previously downloaded Overpass JSON (same query)."""
    s, w, n, e = BBOX
    q = f"[out:json][timeout:90];(nwr({s},{w},{n},{e}););out body geom;"
    if raw_path:
        d = json.load(open(raw_path, encoding="utf-8"))
        MIRRORS_ = []
    else:
        MIRRORS_ = MIRRORS * 3
    for url in MIRRORS_:
        try:
            r = requests.post(url, data={"data": q}, headers=UA, timeout=180)
            d = r.json()
            break
        except Exception as ex:  # mirror refused / not JSON
            print("overpass mirror failed", url, ex)
            time.sleep(10)
    else:
        if not raw_path:
            sys.exit("all overpass mirrors failed")
    keep_keys = ("building", "barrier", "historic", "highway", "man_made",
                 "landuse", "amenity", "place", "leisure", "natural", "surface", "name")
    out = {"source": "OpenStreetMap contributors, ODbL 1.0, via Overpass API",
           "fetched": time.strftime("%Y-%m-%d"), "origin_latlon": [C_LAT, C_LON],
           "frame": "x east, y north, metres", "ways": [], "nodes": []}
    for el in d["elements"]:
        t = el.get("tags", {})
        if not t or not any(k in t for k in keep_keys):
            continue
        if el["type"] == "way" and "geometry" in el:
            pts = [to_local(p["lat"], p["lon"]) for p in el["geometry"]]
            out["ways"].append({"id": el["id"], "tags": t, "pts": pts})
        elif el["type"] == "node":
            out["nodes"].append({"id": el["id"], "tags": t, "pt": to_local(el["lat"], el["lon"])})
    with open(os.path.join(DATA, "monteriggioni_osm.json"), "w", encoding="utf-8") as f:
        json.dump(out, f, ensure_ascii=False, separators=(",", ":"))
    print("osm ways", len(out["ways"]), "nodes", len(out["nodes"]))


def tile_xy(lat, lon, z):
    n = 2 ** z
    x = (lon + 180) / 360 * n
    y = (1 - math.asinh(math.tan(math.radians(lat))) / math.pi) / 2 * n
    return x, y


def fetch_dem(z=15, half=400.0, step=2.0):
    """Sample terrarium tiles into a local grid of +-half metres at `step` m."""
    cache = {}

    def tile(tx, ty):
        if (tx, ty) not in cache:
            url = f"https://s3.amazonaws.com/elevation-tiles-prod/terrarium/{z}/{tx}/{ty}.png"
            im = np.asarray(Image.open(io.BytesIO(requests.get(url, headers=UA, timeout=60).content)).convert("RGB"), dtype=np.float64)
            cache[(tx, ty)] = im[..., 0] * 256 + im[..., 1] + im[..., 2] / 256 - 32768
        return cache[(tx, ty)]

    nx = int(2 * half / step) + 1
    grid = np.zeros((nx, nx), np.float32)
    for j in range(nx):          # rows: north -> south? we store row j = y from -half (south) upward
        yl = -half + j * step
        lat = C_LAT + yl / 110574.0
        for i in range(nx):
            xl = -half + i * step
            lon = C_LON + xl / (111320.0 * math.cos(math.radians(C_LAT)))
            fx, fy = tile_xy(lat, lon, z)
            tx, ty = int(fx), int(fy)
            px, py = (fx - tx) * 256 - 0.5, (fy - ty) * 256 - 0.5
            # bilinear inside tile (clamped at tile edge; tiles are 256 px)
            x0, y0 = int(math.floor(px)), int(math.floor(py))
            ax, ay = px - x0, py - y0
            t = tile(tx, ty)
            def g(xx, yy):
                return t[min(max(yy, 0), 255), min(max(xx, 0), 255)]
            grid[j, i] = (g(x0, y0) * (1 - ax) * (1 - ay) + g(x0 + 1, y0) * ax * (1 - ay)
                          + g(x0, y0 + 1) * (1 - ax) * ay + g(x0 + 1, y0 + 1) * ax * ay)
    np.save(os.path.join(DATA, "monteriggioni_dem.npy"), grid)
    meta = {"origin_xy": [-half, -half], "step_m": step, "size": [nx, nx],
            "row_axis": "y (south->north)", "col_axis": "x (west->east)",
            "zoom": z, "min": float(grid.min()), "max": float(grid.max()),
            "source": "AWS Terrain Tiles (terrarium), Mapzen/Tilezen; includes SRTM, EU-DEM (Copernicus) data"}
    json.dump(meta, open(os.path.join(DATA, "monteriggioni_dem.json"), "w"), indent=1)
    print("dem", nx, "x", nx, "range", meta["min"], meta["max"])


if __name__ == "__main__":
    what = sys.argv[1:] or ["osm", "dem"]
    raw = next((a.split("=", 1)[1] for a in what if a.startswith("--raw=")), None)
    if "osm" in what:
        fetch_osm(raw)
    if "dem" in what:
        fetch_dem()
