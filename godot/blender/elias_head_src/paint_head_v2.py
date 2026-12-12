"""Paint Elias (16) head v2 albedo (BC style: albedo-only, bold marks readable at ~30 px, symmetric form shadow).
Input : head_v2_geo.npz (exported from Blender: per-triangle uv / position / normal of `mh_head`, uv layer 'paint').
Output: head_v2_albedo.png (1024).   Run: py -3.12 paint_head_v2.py
All marks are functions of 3-D position/normal (metres, figure space: +X = his left, -Y = front, Z up).
"""
import os, sys, math
import numpy as np
import cv2

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "..", "assets", "characters", "elias_drawn", "tools"))
from uvpaint import rasterise, dilate_fill  # noqa: E402

RES = 1024


def hexc(h):
    h = h.lstrip("#")
    return np.array([int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)], np.float32)


PAL = dict(skin=hexc("#c47e56"), shade=hexc("#a15e40"), deep=hexc("#7c4231"), cheek=hexc("#c86a4b"),
           lip=hexc("#a9563f"), lipd=hexc("#5e2a20"), brow=hexc("#2c1b11"), lash=hexc("#1c110b"),
           iris=hexc("#5a341d"), irisd=hexc("#24140b"), sclera=hexc("#e6d8c4"), catch=hexc("#fff8ee"),
           hair=hexc("#3a2518"), ear=hexc("#b0644a"))


def ss(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def g2(dx, dz, sx, sz):
    return np.exp(-(dx * dx) / (2 * sx * sx) - (dz * dz) / (2 * sz * sz))


def main():
    d = np.load(os.path.join(HERE, "head_v2_geo.npz"))
    P, N, M, _ = rasterise(d["uv"], d["co"], d["n"], RES)
    X, Y, Z = P[..., 0], P[..., 1], P[..., 2]
    NX, NY, NZ = N[..., 0], N[..., 1], N[..., 2]
    AX = np.abs(X)
    img = np.zeros((RES, RES, 3), np.float32) + PAL["skin"]

    def mix(col, a):
        a = np.clip(a, 0, 1)[..., None]
        img[:] = img * (1 - a) + col * a

    face = (Y < -0.09) & (NY < 0.2)
    front = ss(-0.1, -0.5, NY)                     # 1 where the surface faces forward

    # ---- symmetric form shadow (works for both facings) ----
    mix(PAL["shade"], 0.55 * ss(0.55, 0.85, np.abs(NX)) * ss(1.49, 1.52, Z) * ss(1.67, 1.64, Z) * ss(-0.01, -0.05, Y))   # side planes
    mix(PAL["shade"], 0.75 * ss(-0.35, -0.6, NZ) * (Z < 1.53))                                      # under jaw
    mix(PAL["shade"], 0.50 * ss(1.505, 1.49, Z) * ss(1.44, 1.47, Z) * ss(-0.04, -0.09, Y) * ss(0.2, -0.3, NY + 0.0 * NZ))   # neck under chin
    for sx in (-1, 1):                                                                              # eye sockets
        mix(PAL["shade"], 0.45 * g2(X - sx * 0.021, Z - 1.617, 0.006, 0.005) * face)
        mix(PAL["shade"], 0.30 * g2(X - sx * 0.036, Z - 1.616, 0.010, 0.004) * face)
    mix(PAL["shade"], 0.65 * (AX < 0.017) * ss(-0.2, -0.55, NZ) * (Z > 1.553) * (Z < 1.572) * face)   # under nose
    mix(PAL["shade"], 0.35 * ss(0.35, 0.7, np.abs(NX)) * (AX < 0.02) * (Z > 1.56) * (Z < 1.605) * (Y < -0.15))  # nose sides
    mix(PAL["shade"], 0.55 * g2(X, Z - 1.5305, 0.010, 0.0022) * face)                               # under lower lip
    # ---- warmth ----
    for sx in (-1, 1):
        mix(PAL["cheek"], 0.45 * g2(X - sx * 0.043, Z - 1.578, 0.012, 0.010) * face)
    mix(PAL["cheek"], 0.40 * g2(X, Z - 1.575, 0.008, 0.007) * face)                                # nose tip
    mix(PAL["ear"], 0.6 * (AX > 0.062) * (Z > 1.56) * (Z < 1.64) * (Y > -0.08) * (Y < 0.0))          # ears
    # ---- freckles over nose bridge and cheeks ----
    rng = np.random.default_rng(16)
    for _ in range(26):
        sx = rng.choice([-1, 1])
        fx = sx * rng.uniform(0.008, 0.048)
        fz = 1.585 + rng.uniform(-0.010, 0.010) - 0.10 * (abs(fx) - 0.03) ** 2 * 40
        mix(PAL["shade"], 0.55 * (g2(X - fx, Z - fz, 0.0009, 0.0009) > 0.5) * face * front)
    # ---- mouth: faint smile line, lips ----
    for_mouth = face & (AX < 0.026)
    zm = 1.5455 + 0.0022 * (X / 0.021) ** 2
    mix(PAL["lip"], 0.45 * (np.abs(Z - (zm + 0.0028)) < 0.0028) * (AX < 0.018) * for_mouth)
    mix(PAL["lip"], 0.30 * (np.abs(Z - (zm - 0.0040)) < 0.0035) * (AX < 0.016) * for_mouth)
    w = 0.0007 + 0.0005 * (1 - (X / 0.018) ** 2)
    mix(PAL["lipd"], ss(w + 0.0004, w, np.abs(Z - zm)) * ss(0.0185, 0.014, AX) * for_mouth)
    for sx in (-1, 1):   # corner dimples
        mix(PAL["lipd"], 0.45 * g2(X - sx * 0.0185, Z - 1.5470, 0.0010, 0.0010) * face)
    # ---- nostrils ----
    for sx in (-1, 1):
        mix(PAL["deep"], 0.8 * ss(1.0, 0.7, ((X - sx * 0.0062) / 0.0026) ** 2 + ((Z - 1.5655) / 0.0013) ** 2) * face)
    # ---- brows: bold, slightly arched, tapering outward ----
    for sx in (-1, 1):
        u = (X * sx - 0.008) / 0.044                       # 0 inner .. 1 outer
        zc = 1.6285 + 0.0065 * np.sin(np.clip(u, 0, 1) * math.pi * 0.85) - 0.002 * u
        th = 0.0030 * (1 - 0.55 * np.clip(u, 0, 1)) + 0.0006
        mask = (u > 0) & (u < 1) & (np.abs(Z - zc) < th) & face
        soft = ss(0.0, 0.08, u) * ss(1.0, 0.9, u)
        mix(PAL["brow"], mask * soft)
    # ---- eyes: almond opening, big dark iris, pupil, catchlight, heavy upper lash line ----
    for sx in (-1, 1):
        ex, ez, hw = sx * 0.0305, 1.6105, 0.0140
        dx = (X - ex) * sx                                 # + toward the outer corner
        t = np.clip(dx / hw, -1, 1)
        tilt = 0.0010 * t
        up = ez + tilt + 0.0056 * (1 - t * t) ** 0.75
        lo = ez + tilt - 0.0040 * (1 - t * t) ** 0.9
        reg = face & (np.abs(dx) < hw) & (Y < -0.12)
        inside = reg & (Z < up) & (Z > lo)
        mix(PAL["sclera"], inside.astype(np.float32))
        ir = np.sqrt((X - ex) ** 2 + (Z - (ez + 0.0006)) ** 2) * 0.93
        mix(PAL["iris"], inside * (ir < 0.0056))
        mix(PAL["irisd"], inside * ((ir < 0.0026) | ((ir > 0.0049) & (ir < 0.0056))))
        cx, cz = ex - 0.0017, ez + 0.0024                  # catchlight: same side on both eyes
        mix(PAL["catch"], inside * (np.sqrt((X - cx) ** 2 + (Z - cz) ** 2) < 0.0012))
        lash_t = 0.0011 + 0.0013 * ss(-0.4, 1.0, t)
        lash = reg & (Z >= up - 0.0004) & (Z < up + lash_t)
        flick = face & (dx > hw * 0.85) & (dx < hw * 1.25) & (np.abs(Z - (ez + 0.0012 + (dx - hw) * 0.25)) < 0.0009)
        mix(PAL["lash"], (lash | flick).astype(np.float32))
        mix(PAL["deep"], 0.55 * (reg & (np.abs(Z - (lo - 0.0004)) < 0.0005)))       # lower lid line
        mix(PAL["shade"], 0.55 * (reg & (np.abs(Z - (up + 0.0042)) < 0.0007)) * ss(-0.9, -0.3, t))  # lid crease
    # ---- painted hairline under the clumps (sideburns, nape, temples) ----
    C = np.array([0, -0.045, 1.630], np.float32)
    az = np.degrees(np.arctan2(X, -(Y - C[1])))
    k = ss(90, 150, np.abs(az))
    cy, cz = C[1] + 0.035 * k, C[2] - 0.015 * k
    dvx, dvy, dvz = X, Y - cy, Z - cz
    el = np.degrees(np.arcsin(np.clip(dvz / (np.sqrt(dvx ** 2 + dvy ** 2 + dvz ** 2) + 1e-9), -1, 1)))
    line = np.interp(np.abs(az), [0, 60, 80, 110, 130, 180], [22, 12, 2, -2, -40, -62])
    jag = 1.6 * np.sin(az * 0.55) + 1.0 * np.sin(az * 1.7 + 1.0)
    hairm = ss(line + jag - 1.0, line + jag + 1.0, el)
    hairm = hairm * (1 - ((AX > 0.064) & (Z < 1.645) & (Z > 1.565) & (Y > -0.09) & (Y < 0.01)))   # keep the ears skin
    mix(PAL["hair"], hairm)

    img = dilate_fill(img, M, it=12)
    out = (np.clip(img, 0, 1) * 255 + 0.5).astype(np.uint8)
    cv2.imwrite(os.path.join(HERE, "head_v2_albedo.png"), cv2.cvtColor(out, cv2.COLOR_RGB2BGR))
    print("wrote head_v2_albedo.png", out.shape, "coverage", round(float(M.mean()), 3))


if __name__ == "__main__":
    main()
