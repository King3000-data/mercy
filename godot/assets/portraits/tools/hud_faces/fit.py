"""Fit generated HUD faces into the 256x256 medallion format with one shared eye line and scale.
py -3.12 fit.py [names...]   (default: every out/*.png)
Alignment chain (similarity transforms, ORB + RANSAC): <tier>_ouch -> <tier> -> <path>_healthy -> neutral_healthy
(the canonical frame). Path-healthy faces whose ORB match is weak use eye points from eyes.json instead.
Then: cutout.py matte -> warp -> lift values (no crushed blacks) -> canonical crop -> 256 px.
Writes fit/<name>.png and fit/report.json."""
import glob
import json
import os
import subprocess
import sys
import numpy as np
import cv2
from PIL import Image
from align import similarity, describe

TOOLS = "C:/Projects/Personal/Games/mercy/godot/assets/portraits/tools"
# canonical eye points in neutral_healthy (source px) and the HUD crop derived from them
NH_EYES = np.float32(json.load(open("eyes.json"))["neutral_healthy"])
IOD = float(np.linalg.norm(NH_EYES[1] - NH_EYES[0]))
SIDE = IOD / 0.23                     # interocular = 23% of the medallion image (matches the old hud.png)
MID = NH_EYES.mean(0)
X0, Y0 = MID[0] - 0.49 * SIDE, MID[1] - 0.41 * SIDE
BOX = (X0, Y0, X0 + SIDE, Y0 + SIDE)
MIN_INLIERS = 60


def anchor(name):
    if name.endswith("_ouch"):
        return name[:-5]
    p, t = name.split("_", 1)
    if t != "healthy":
        return f"{p}_healthy"
    return None if p == "neutral" else "neutral_healthy"


def eye_sim(pts):
    src = np.float32(pts)
    M, _ = cv2.estimateAffinePartial2D(src, NH_EYES)
    return M


def to3(M):
    return np.vstack([M, [0, 0, 1]])


_cache = {}


def transform(name, eyes, report):
    if name in _cache:
        return _cache[name]
    a = anchor(name)
    if a is None:
        T = np.eye(3)
    elif name in eyes and name != "neutral_healthy":
        T = to3(eye_sim(eyes[name]))
        report[name] = {"anchor": "eyes.json", "t": describe(T[:2])}
    else:
        M, n, g = similarity(f"out/{name}.png", f"out/{a}.png")
        ok = M is not None and n >= MIN_INLIERS
        report[name] = {"anchor": a, "inliers": n, "matches": g, "ok": bool(ok), "t": describe(M) if M is not None else None}
        if not ok:
            raise ValueError(f"{name}: weak alignment ({n} inliers); review and add absolute eye points to eyes.json")
        T = transform(a, eyes, report) @ to3(M)
    _cache[name] = T
    return T


def lift(a, floor=0.035, gamma=0.9):
    x = a[..., :3].astype(np.float32) / 255.0
    a = a.astype(np.float32)
    a[..., :3] = (floor + (1.0 - floor) * np.power(x, gamma)) * 255.0
    return np.clip(a, 0, 255).astype(np.uint8)


def main():
    names = sys.argv[1:] or sorted(os.path.splitext(os.path.basename(f))[0] for f in glob.glob("out/*.png"))
    eyes = json.load(open("eyes.json")) if os.path.exists("eyes.json") else {}
    os.makedirs("cut", exist_ok=True)
    os.makedirs("fit", exist_ok=True)
    rp = "fit/report.json"
    report = json.load(open(rp)) if os.path.exists(rp) else {}
    for n in names:
        src = f"out/{n}.png"
        cut = f"cut/{n}.png"
        if not os.path.exists(cut) or os.path.getmtime(cut) < os.path.getmtime(src):
            subprocess.run(["py", "-3.12", f"{TOOLS}/cutout.py", src, cut], check=True, capture_output=True)
        T = transform(n, eyes, report)
        # map the canonical crop straight to 256 px: out = S * T * src
        s = 256.0 / SIDE
        S = np.float64([[s, 0, -BOX[0] * s], [0, s, -BOX[1] * s], [0, 0, 1]])
        M = (S @ T)[:2]
        rgba = np.asarray(Image.open(cut).convert("RGBA"))
        # premultiply so the soft matte edge does not drag background colour in while downsampling
        pm = rgba.astype(np.float32)
        pm[..., :3] *= pm[..., 3:4] / 255.0
        # supersample: warp at 4x then area-downscale (cleaner than one huge minification)
        S4 = np.diag([4.0, 4.0, 1.0]) @ np.vstack([M, [0, 0, 1]])
        big = cv2.warpAffine(pm, S4[:2], (1024, 1024), flags=cv2.INTER_CUBIC, borderMode=cv2.BORDER_CONSTANT, borderValue=0)
        small = cv2.resize(big, (256, 256), interpolation=cv2.INTER_AREA)
        al = np.clip(small[..., 3:4], 0, 255)
        rgb = np.where(al > 0.5, small[..., :3] * 255.0 / np.maximum(al, 1e-3), 0)
        out = np.dstack([np.clip(rgb, 0, 255), al]).astype(np.uint8)
        Image.fromarray(lift(out), "RGBA").save(f"fit/{n}.png", optimize=True)
        print(n, report.get(n, {"anchor": "canonical"}))
    json.dump(report, open(rp, "w"), indent=1)


if __name__ == "__main__":
    main()
