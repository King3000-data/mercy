"""Build the MERCY texture packs (godot/assets/textures/<pack>/<surface>/...).

    py godot/blender/environment/scripts/build_texture_packs.py [pack ...] [--force]

Needs Python 3 with numpy + Pillow + requests (here: `py` = 3.12).
Raw downloads are cached in the Hermes scratch dir (never committed).

Per surface it writes:
  <surface>_albedo.jpg   sRGB, graded to the shared MERCY palette (see texture-packs.md)
  <surface>_normal.jpg   OpenGL convention (+Y up) = Godot convention. Poly Haven nor_gl /
                         ambientCG NormalGL are used directly; nothing DirectX is shipped.
  <surface>_orm.jpg      R = ambient occlusion, G = roughness, B = metallic (Godot ORMMaterial3D)
  <surface>_emit.png     (only charred / ember surfaces) grey ember mask
and per pack: pack.json (sources, licence, authors, grade values, tile sizes).
"""
import io, json, math, os, sys, zipfile, time
import numpy as np
import requests
from PIL import Image, ImageFilter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from texture_manifest import PACKS, PACK_VERSION  # noqa: E402

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", ".."))  # godot/
OUT = os.path.join(ROOT, "assets", "textures")
CACHE = os.path.join(os.environ.get("LOCALAPPDATA", os.path.expanduser("~")), "hermes", "cache", "scratch", "env", "texcache")
os.makedirs(CACHE, exist_ok=True)
UA = {"User-Agent": "MERCY-game/1.0 (texture pack build)"}
FORCE = "--force" in sys.argv

# ---------------------------------------------------------------- shared palette
# Value targets are mean sRGB luminance of the graded albedo. Together they keep every
# family inside one painted value range: nothing below 0.03 (no pure black), nothing
# above 0.80 (no pure white), plaster the brightest large surface, wood/bark darkest.
FAMILY_GRADE = {
    "stone_masonry": dict(target=0.42, sat=0.80),
    "brick_terracotta": dict(target=0.36, sat=0.85),
    "plaster_fresco": dict(target=0.60, sat=0.70),
    "wood": dict(target=0.28, sat=0.80),
    "ground": dict(target=0.33, sat=0.75),
    "grass_foliage": dict(target=0.30, sat=0.80),
    "bark": dict(target=0.28, sat=0.70),
    "fire_smoke": dict(target=None, sat=1.0),
    "fabric": dict(target=0.40, sat=0.80),
    "metal": dict(target=None, sat=0.90),
    "sacred": dict(target=None, sat=0.95),
}
V_MIN, V_MAX = 0.03, 0.80
CONTRAST = 0.90          # local contrast kept after re-centering
SPLIT_SHADOW = np.array([0.94, 0.97, 1.07])   # cool umber-blue shadows (matches mercy_shadow_tint)
SPLIT_LIGHT = np.array([1.05, 1.00, 0.92])    # warm ochre lights (matches mercy_fire_tint)
SPLIT_AMOUNT = 0.35


def lum(a):
    return a[..., 0] * 0.2126 + a[..., 1] * 0.7152 + a[..., 2] * 0.0722


def grade(img, family, extra):
    a = np.asarray(img.convert("RGB"), np.float32) / 255.0
    fg = FAMILY_GRADE[family]
    target = extra.get("target", fg["target"])
    sat = fg["sat"] * extra.get("sat", 1.0)
    L = lum(a)
    m = float(L.mean())
    if "tint" in extra:  # regrade toward a tint: replace chroma by tint * luminance
        t = np.array(extra["tint"], np.float32)
        t = t / max(1e-4, float(lum(t[None, None, :])[0, 0]))
        a = a * (1 - extra.get("tint_mix", 0.65)) + (L[..., None] * t[None, None, :]) * extra.get("tint_mix", 0.65)
        L = lum(a)
        m = float(L.mean())
    if target is not None:
        Ln = target + (L - m) * CONTRAST
        Ln = np.clip(Ln, V_MIN, V_MAX)
        a = a * (Ln / np.maximum(L, 1e-4))[..., None]
        L = Ln
        m = target
    # saturation
    a = L[..., None] + (a - L[..., None]) * sat
    # split tone
    w = np.clip((L - m) * 4.0 + 0.5, 0, 1)[..., None]
    tone = SPLIT_SHADOW * (1 - w) + SPLIT_LIGHT * w
    a = a * (1 - SPLIT_AMOUNT + SPLIT_AMOUNT * tone)
    a = np.clip(a, 0, 1)
    return Image.fromarray((a * 255 + 0.5).astype(np.uint8)), {"target_value": target, "sat": round(sat, 3), "measured_mean_value": round(float(lum(a).mean()), 3)}


# ---------------------------------------------------------------- tileable noise
def fbm(n, octaves=5, base=4, seed=0):
    rng = np.random.default_rng(seed)
    out = np.zeros((n, n), np.float32)
    amp, tot = 1.0, 0.0
    for o in range(octaves):
        g = base * (2 ** o)
        grid = rng.random((g, g)).astype(np.float32)
        x = np.linspace(0, g, n, endpoint=False)
        i0 = np.floor(x).astype(int)
        f = x - i0
        f = f * f * (3 - 2 * f)
        i1 = (i0 + 1) % g
        rows = grid[i0][:, i0] * (1 - f)[None, :] + grid[i0][:, i1] * f[None, :]
        rows1 = grid[i1][:, i0] * (1 - f)[None, :] + grid[i1][:, i1] * f[None, :]
        layer = rows * (1 - f)[:, None] + rows1 * f[:, None]
        out += layer * amp
        tot += amp
        amp *= 0.5
    return out / tot


def voronoi_edges(n, cells=60, seed=1):
    """Tileable crack network: distance to cell border (F2-F1)."""
    rng = np.random.default_rng(seed)
    pts = rng.random((cells, 2)).astype(np.float32)
    ys, xs = np.mgrid[0:n, 0:n].astype(np.float32) / n
    f1 = np.full((n, n), 9.0, np.float32)
    f2 = np.full((n, n), 9.0, np.float32)
    for p in pts:
        dx = np.abs(xs - p[0]); dx = np.minimum(dx, 1 - dx)
        dy = np.abs(ys - p[1]); dy = np.minimum(dy, 1 - dy)
        d = np.sqrt(dx * dx + dy * dy)
        nf2 = np.where(d < f1, f1, np.minimum(f2, d))
        f1 = np.minimum(f1, d)
        f2 = nf2
    return (f2 - f1) * math.sqrt(cells)


# ---------------------------------------------------------------- downloads
def dl(url, path):
    if os.path.exists(path) and os.path.getsize(path) > 1000:
        return path
    for i in range(4):
        try:
            r = requests.get(url, headers=UA, timeout=180)
            r.raise_for_status()
            open(path, "wb").write(r.content)
            return path
        except Exception as ex:
            print("  retry", url, ex)
            time.sleep(3 + i * 3)
    raise RuntimeError("download failed " + url)


_ph_info = {}


def ph_fetch(slug):
    info = requests.get(f"https://api.polyhaven.com/info/{slug}", headers=UA, timeout=60).json()
    files = requests.get(f"https://api.polyhaven.com/files/{slug}", headers=UA, timeout=60).json()
    out = {}
    for keys, name in ((("Diffuse", "diff_png"), "albedo"), (("nor_gl",), "normal"), (("arm",), "arm")):
        key = next((k for k in keys if k in files), None)
        if key is None:
            continue
        fmt = files[key]["2k"]
        ext = "jpg" if "jpg" in fmt else "png"
        out[name] = dl(fmt[ext]["url"], os.path.join(CACHE, f"ph_{slug}_{name}.{ext}"))
    if "albedo" not in out:
        raise RuntimeError(f"Poly Haven {slug}: no diffuse map ({list(files)})")
    authors = ", ".join(info.get("authors", {}).keys())
    meta = {"source": "Poly Haven", "url": f"https://polyhaven.com/a/{slug}", "authors": authors,
            "licence": "CC0 1.0", "name": info.get("name", slug)}
    return out, meta


def acg_fetch(aid):
    zp = os.path.join(CACHE, f"acg_{aid}_2K.zip")
    dl(f"https://ambientcg.com/get?file={aid}_2K-JPG.zip", zp)
    z = zipfile.ZipFile(zp)
    out = {}
    for n in z.namelist():
        low = n.lower()
        for tag, name in (("_color", "albedo"), ("_normalgl", "normal"), ("_roughness", "rough"),
                          ("_ambientocclusion", "ao"), ("_metalness", "metal"), ("_opacity", "opacity")):
            if tag in low and low.endswith((".jpg", ".png")):
                p = os.path.join(CACHE, f"acg_{aid}_{name}{os.path.splitext(n)[1]}")
                if not os.path.exists(p):
                    open(p, "wb").write(z.read(n))
                out[name] = p
    meta = {"source": "ambientCG", "url": f"https://ambientcg.com/view?id={aid}", "authors": "Lennart Demes (ambientCG)",
            "licence": "CC0 1.0", "name": aid}
    return out, meta


# ---------------------------------------------------------------- per surface
def load(p, size, mode="RGB"):
    im = Image.open(p).convert(mode)
    if im.size != (size, size):
        im = im.resize((size, size), Image.LANCZOS)
    return im


def make_orm(ao, rough, metal, size):
    def ch(x, default):
        if x is None:
            return np.full((size, size), default, np.uint8)
        return np.asarray(x.convert("L").resize((size, size), Image.LANCZOS))
    return Image.merge("RGB", [Image.fromarray(ch(ao, 255)), Image.fromarray(ch(rough, 200)), Image.fromarray(ch(metal, 0))])


def save_jpg(im, path, q=87):
    im.save(path, "JPEG", quality=q, optimize=True, progressive=False, subsampling=0 if q >= 90 else 2)


def process_surface(pack, name, src, aid, res, extra, built):
    d = os.path.join(OUT, pack, name)
    os.makedirs(d, exist_ok=True)
    pa, pn, po = (os.path.join(d, f"{name}_{s}") for s in ("albedo.jpg", "normal.jpg", "orm.jpg"))
    if src == "gen":
        return None  # handled by gen_procedural_textures.py
    if not FORCE and all(os.path.exists(p) for p in (pa, pn, po)) and src != "derived":
        meta = json.load(open(os.path.join(d, "source.json")))
        built[name] = (pa, pn, po, meta)
        return meta
    hres = res // 2
    if src == "ph":
        f, meta = ph_fetch(aid)
        alb = load(f["albedo"], res)
        nrm = load(f["normal"], res)
        arm = load(f["arm"], hres) if "arm" in f else None
        orm = arm if arm is not None else make_orm(None, None, None, hres)
    elif src == "acg":
        f, meta = acg_fetch(aid)
        alb = load(f["albedo"], res)
        nrm = load(f["normal"], res)
        orm = make_orm(load(f["ao"], hres, "L") if "ao" in f else None,
                       load(f["rough"], hres, "L") if "rough" in f else None,
                       load(f["metal"], hres, "L") if "metal" in f else None, hres)
    elif src == "derived":
        if extra["from"] not in built:  # source surface lives in another pack: load it from disk
            for p2, entries2 in PACKS.items():
                for e2 in entries2:
                    if e2[0] == extra["from"]:
                        d2 = os.path.join(OUT, p2, e2[0])
                        built[e2[0]] = tuple(os.path.join(d2, f"{e2[0]}_{s}") for s in ("albedo.jpg", "normal.jpg", "orm.jpg")) + (json.load(open(os.path.join(d2, "source.json"))),)
                        pack_from = p2
        base = built[extra["from"]]
        meta = dict(base[3])
        meta["derived_from"] = extra["from"]
        rawp = os.path.join(CACHE, f"raw_{base[3].get('pack', pack)}_{extra['from']}.png")
        alb = Image.open(rawp if os.path.exists(rawp) else base[0])
        alb = alb.convert("RGB").resize((res, res), Image.LANCZOS)
        nrm = Image.open(base[1]).convert("RGB").resize((res, res), Image.LANCZOS)
        orm = Image.open(base[2]).convert("RGB").resize((hres, hres), Image.LANCZOS)
        alb, nrm, orm = apply_derivation(name, alb, nrm, orm, extra, res)
    fam = pack
    galb, gmeta = grade(alb, fam, extra if src != "derived" else {k: v for k, v in extra.items() if k in ("tint", "sat", "target")})
    if src == "derived" and ("char" in extra or "scorch" in extra or "band" in extra):
        galb = alb if "char" in extra else galb
    save_jpg(galb, pa, 87)
    save_jpg(nrm, pn, 90)
    save_jpg(orm, po, 88)
    # keep the ungraded albedo only in cache (for derivations)
    alb.save(os.path.join(CACHE, f"raw_{pack}_{name}.png"))
    meta = dict(meta)
    meta.update({"surface": name, "pack": pack, "res": res, "orm_res": hres, "tile_m": extra.get("tile_m", 2.0),
                 "note": extra.get("note", ""), "grade": gmeta, "normal_convention": "OpenGL (+Y), Godot native"})
    json.dump(meta, open(os.path.join(d, "source.json"), "w"), indent=1)
    built[name] = (pa, pn, po, meta)
    return meta


def apply_derivation(name, alb, nrm, orm, extra, res):
    a = np.asarray(alb, np.float32) / 255
    o = np.asarray(orm, np.float32) / 255
    h = o.shape[0]
    if "band" in extra:
        # 13th-c. painted dado: red-ochre framing lines, ochre field below, plain plaster above.
        ys = np.arange(res)[:, None] / res
        n = fbm(res, 4, 8, seed=7)[..., None]
        ochre = np.array([0.72, 0.52, 0.28]); red = np.array([0.55, 0.20, 0.13])
        field = (ys > 0.62)
        line = ((ys > 0.585) & (ys < 0.615)) | ((ys > 0.94) & (ys < 0.965))
        brush = 0.82 + 0.18 * n
        paint = np.where(line[..., None], red, np.where(field[..., None], ochre, 0))
        k = np.where(line | field, 0.78, 0.0)[..., None] * brush
        a = a * (1 - k) + paint * a.mean() * 1.6 * k
        a = np.clip(a, 0, 1)
    if "scorch" in extra:
        ys = np.arange(res)[:, None] / res  # 0 top ... 1 bottom: soot plume rising from openings (bottom)
        n = fbm(res, 5, 4, seed=11)
        s = np.clip((ys * 1.25 - 0.35) + (n - 0.5) * 0.9, 0, 1) ** 1.3
        a = a * (1 - 0.88 * s[..., None]) + np.array([0.035, 0.03, 0.028]) * 0.88 * s[..., None]
        heat = np.clip(s * 1.6 - 0.2, 0, 1)
        a[..., 0] *= 1 + 0.08 * (1 - heat) * s; a = np.clip(a, 0, 1)
        sh = np.asarray(Image.fromarray((s * 255).astype(np.uint8)).resize((h, h)), np.float32) / 255
        o[..., 1] = np.clip(o[..., 1] + 0.15 * sh, 0, 1)
    if "char" in extra:
        n = fbm(res, 5, 6, seed=21)
        cr = voronoi_edges(res // 2, 260, seed=22)                # half-res network, tiled 2x2 -> ~1000 checks per tile
        cr = np.tile(cr, (2, 2))
        crack = np.clip(1 - cr / 0.10, 0, 1)                       # alligator-pattern char checks
        L = lum(a)
        base = 0.035 + 0.06 * L[..., None] + 0.02 * n[..., None]
        a = base * np.array([1.0, 0.92, 0.85]) * (1 - 0.7 * crack[..., None])
        a = np.clip(a, 0, 1)
        emit = np.clip(crack * 1.2, 0, 1) * np.clip((n - 0.50) * 5, 0, 1)   # only some checks glow
        Image.fromarray((emit * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.2)).save(
            os.path.join(OUT, "wood", name, f"{name}_emit.png"), optimize=True)
        # normal: emboss the crack network
        g = Image.fromarray(((1 - crack) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.5))
        gy, gx = np.gradient(np.asarray(g, np.float32) / 255)
        nn = np.asarray(nrm, np.float32) / 255 * 2 - 1
        nn[..., 0] -= gx * 6; nn[..., 1] += gy * 6
        nn /= np.linalg.norm(nn, axis=2, keepdims=True)
        nrm = Image.fromarray(((nn * 0.5 + 0.5) * 255).astype(np.uint8))
        o[..., 1] = np.clip(0.55 + 0.4 * o[..., 1], 0, 1)
    if "gesso" in extra:
        L = lum(a)
        a = (0.80 + (L[..., None] - L.mean()) * 0.25) * np.array([1.0, 0.95, 0.84])
        cr = voronoi_edges(res, 400, seed=31)
        crack = np.clip(1 - cr / 0.035, 0, 1) * (fbm(res, 3, 4, seed=32) > 0.45)
        a = a * (1 - 0.35 * crack[..., None])
        a = np.clip(a, 0, 1)
        nn = np.zeros((res, res, 3), np.float32); nn[..., 2] = 1
        g = Image.fromarray(((1 - crack) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.8))
        gy, gx = np.gradient(np.asarray(g, np.float32) / 255)
        nn[..., 0] -= gx * 4; nn[..., 1] += gy * 4
        nn /= np.linalg.norm(nn, axis=2, keepdims=True)
        nrm = Image.fromarray(((nn * 0.5 + 0.5) * 255).astype(np.uint8))
        o[..., 1] = 0.55; o[..., 0] = 1.0; o[..., 2] = 0
    alb = Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8))
    orm = Image.fromarray((np.clip(o, 0, 1) * 255).astype(np.uint8))
    return alb, nrm, orm


def main():
    sel = [a for a in sys.argv[1:] if not a.startswith("--")] or list(PACKS)
    for pack in sel:
        built = {}
        entries = []
        for (name, src, aid, res, extra) in PACKS[pack]:
            if src == "gen":
                continue
            print(pack, name, src, aid)
            m = process_surface(pack, name, src, aid, res, extra, built)
            entries.append(m)
        pj = os.path.join(OUT, pack, "pack.json")
        old = json.load(open(pj)) if os.path.exists(pj) else {}
        gen_entries = [e for e in old.get("surfaces", []) if e and e.get("source") == "MERCY procedural"]
        json.dump({"pack": pack, "version": PACK_VERSION, "surfaces": [e for e in entries if e] + gen_entries},
                  open(pj, "w"), indent=1)


if __name__ == "__main__":
    main()
