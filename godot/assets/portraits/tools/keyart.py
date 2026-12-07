"""Elias hero key art (main concept): 3/4 to screen-left, 7.5 heads, wind in the cloak, weight on the near leg,
near hand gripping the cloak edge, far hand on the pilgrim staff, warm rim from a sunset behind-right.
Every shape is a hand-placed control polygon (inkdraw); nothing is traced or generated.
    py -3.12 keyart.py out.png
Identity accents (period-correct, docs: 'armed pilgrim ... scallop badge, scrip'): pewter scallop pilgrim badge
on the cloak shoulder; Tomas's mason's mark tooled on the scrip flap.
"""
import math
import sys

import numpy as np
import cv2
from PIL import Image

from inkdraw import Canvas, hexc, INK, xf
from people import Head, pal, fist, grip, hand
from elias_design import C

W, H = 1200, 1750
GROUND = 1642


def limb(center, wl, wr):
    """Centre-line + left/right half widths -> closed polygon (asymmetric: calf/quad bulges)."""
    P = np.array(center, np.float32)
    out_l, out_r = [], []
    for i in range(len(P)):
        a = P[max(0, i - 1)]
        b = P[min(len(P) - 1, i + 1)]
        d = b - a
        d /= np.linalg.norm(d) + 1e-6
        n = np.array([d[1], -d[0]])  # left normal when walking down (+y): points to -x
        out_l.append(tuple(P[i] + n * wl[i]))
        out_r.append(tuple(P[i] - n * wr[i]))
    return out_l + out_r[::-1]


def lock(root, tip, w, curl=0.0):
    r, t = np.array(root, float), np.array(tip, float)
    d = t - r
    L = np.linalg.norm(d) + 1e-6
    n = np.array([-d[1], d[0]]) / L
    m = r + d * 0.5 + n * curl * L * 0.18
    return [tuple(r + n * w * 0.5), tuple(m + n * w * 0.5), (t[0], t[1], 'c'), tuple(m - n * w * 0.42), tuple(r - n * w * 0.5)]


def backdrop(cv):
    Hh, Ww = cv.H, cv.W
    y = np.linspace(0, 1, Hh)[:, None]
    top, mid, hor = np.array(hexc("#2c2a44")), np.array(hexc("#7b5a6a")), np.array(hexc("#e0a464"))
    t1 = np.clip(y / 0.55, 0, 1)
    t2 = np.clip((y - 0.55) / 0.17, 0, 1)
    sky = top * (1 - t1) + mid * t1
    sky = sky * (1 - t2) + hor * t2
    # banded (painted, not airbrushed): quantise the gradient into 7 bands
    cv.rgb[:] = np.broadcast_to(sky[:, None, :], (Hh, 1, 3))
    cv.a[:] = 1.0
    cv.matte[:] = 2
    # painted cloud bars (flat cel shapes with a warm under-light edge), BC-style backdrop
    for (x0, y0, w, hh, col, lit) in ((-40, 330, 620, 46, "#3e3656", "#a0708a"), (520, 470, 760, 40, "#5a4664", "#d89a8a"),
                                      (-60, 700, 520, 34, "#6e5068", "#f0b080"), (640, 860, 620, 30, "#8a6070", "#ffc890")):
        m = cv.poly([(x0, y0 + hh), (x0 + w * 0.15, y0 + 6), (x0 + w * 0.45, y0), (x0 + w * 0.8, y0 + 10), (x0 + w, y0 + hh * 0.8),
                     (x0 + w * 0.6, y0 + hh * 1.1), (x0 + w * 0.3, y0 + hh * 1.05)])
        cv.paint(m, hexc(col))
        cv.paint(m & ~cv.shift(m, 0, 8), hexc(lit))
    # far hills (cool), then Monteriggioni's ring wall and towers on its hill (ink silhouette, rim-lit edge)
    hills = cv.poly([(0, 1250), (180, 1205), (420, 1235), (700, 1190), (980, 1225), (1200, 1200), (1200, 1400), (0, 1400)])
    cv.paint(hills, hexc("#6a6a86"))
    hill = cv.poly([(620, 1290), (760, 1232), (980, 1222), (1120, 1248), (1200, 1270), (1200, 1400), (600, 1400)])
    cv.paint(hill, hexc("#4c4560"))
    wallc = hexc("#3a3250")
    for x0, x1, top_y in [(735, 1200, 1200)]:
        cv.paint(cv.poly([(x0, 1240, 'c'), (x0, top_y + 14, 'c'), (x1, top_y + 8, 'c'), (x1, 1240, 'c')]), wallc)
    for tx in (760, 828, 902, 974, 1048, 1118, 1180):
        tw, th = 26, 46 + (tx * 37 % 17)
        cv.paint(cv.poly([(tx, 1212, 'c'), (tx, 1212 - th, 'c'), (tx + tw, 1212 - th, 'c'), (tx + tw, 1212, 'c')]), wallc)
        cv.paint(cv.poly([(tx + tw - 5, 1212, 'c'), (tx + tw - 5, 1212 - th, 'c'), (tx + tw, 1212 - th, 'c'),
                          (tx + tw, 1212, 'c')]), hexc("#c98a5a"))
    # ground: dusty road and grass, painted in two values with ink tufts
    g = cv.poly([(0, 1380), (400, 1360), (800, 1372), (1200, 1350), (1200, 1750), (0, 1750)])
    cv.paint(g, hexc("#5a5040"))
    road = cv.poly([(0, 1560), (300, 1520), (700, 1528), (1200, 1500), (1200, 1750), (0, 1750)])
    cv.paint(road, hexc("#7a6a52"))
    cv.paint(cv.poly([(0, 1600), (500, 1590), (1200, 1570), (1200, 1750), (0, 1750)]), hexc("#6c5d48"))
    for x in range(20, 1200, 57):
        yy = 1400 + (x * 13 % 90)
        cv.stroke([(x, yy), (x + 4, yy - 16)], 1.5, 1.2, 0.2, col=hexc("#3a3428"))
        cv.stroke([(x + 8, yy + 2), (x + 15, yy - 12)], 1.2, 1.0, 0.2, col=hexc("#3a3428"))
    # cast shadow (cel, hard) stretching back-left from the sunset rim light
    cv.paint(cv.poly([(330, 1640), (520, 1615), (760, 1622), (800, 1645), (560, 1668), (260, 1662)]),
             hexc("#4a3d34"), alpha=0.85)


def cloak_back(cv, rim):
    """The big wind-blown woad shape behind the body; lining shows inside the near front edge."""
    outer = [(470, 392), (560, 338), (700, 335), (820, 378), (930, 450), (1040, 560), (1118, 700), (1150, 840),
             (1150, 980), (1128, 1080), (1070, 1112), (1040, 1150), (990, 1196), (950, 1246), (900, 1300),
             (850, 1370), (800, 1420), (760, 1426), (730, 1360), (700, 900), (560, 900), (470, 700)]
    m = cv.poly(outer)
    pr = cv.part(m, C["cloak"], ink=5.0, mat=1)
    # deep wind folds: long tapering valleys from the shoulder toward each hem point (BC: few, big, decisive)
    folds = [((830, 420), (960, 720), (1050, 1130)), ((790, 470), (880, 820), (930, 1270)),
             ((900, 440), (1050, 660), (1120, 1040))]
    for a, b, c in folds:
        sh = cv.poly([a, (b[0] + 26, b[1]), (c[0] + 14, c[1], 'c'), (c[0] - 22, c[1] - 30), (b[0] - 18, b[1] + 10)])
        cv.paint(sh & m, C["cloak_sh"])
        cv.stroke([a, b, c], 0.6, 5.5, 1.2, clip=m)
    # under-flap deep shadow near the body + hard dark band where cloth turns under
    pr.band(C["cloak_dp"], [(700, 360), (790, 400), (770, 700), (760, 1100), (735, 1360), (700, 900), (640, 600)], soft=2)
    # wind-lit top planes
    pr.band(C["cloak_hi"], [(600, 345), (760, 350), (900, 430), (1020, 540), (960, 520), (820, 430), (680, 380)], soft=2)
    pr.band(C["cloak_hi"], [(1030, 590), (1130, 720), (1160, 860), (1120, 760)], soft=2)
    # lining: the inside of the near front edge, turned toward us by the wind
    lin = cv.poly([(735, 520), (772, 560), (812, 800), (850, 1060), (890, 1300), (852, 1368), (800, 1418), (762, 1424, 'c'),
                   (742, 1300), (728, 1000), (712, 760)])
    cv.ink_ring(lin, 3.0)
    cv.paint(lin, C["lining"], mat=1)
    cv.paint(lin & cv.poly([(735, 520), (760, 540), (778, 800), (796, 1100), (800, 1418), (762, 1424), (742, 1300),
                            (728, 1000), (712, 760)]), C["lining_sh"])
    for a, b in (((760, 640), (820, 1200)), ((790, 760), (860, 1290))):
        cv.stroke([a, ((a[0] + b[0]) / 2 + 6, (a[1] + b[1]) / 2), b], 0.4, 2.6, 0.6, col=hexc("#6a5a42"), clip=lin)
    # worn hem: frayed lighter edge, ink nicks
    # heavy wool hem: thick turned edge (lining sliver), fold notches where each valley meets it, rubbed wear
    hem = [(1150, 980), (1128, 1080), (1070, 1112), (1040, 1150), (990, 1196), (950, 1246), (900, 1300), (850, 1370),
           (800, 1420), (760, 1426)]
    cv.stroke(hem, 7.0, 9.0, 5.0, col=C["cloak_dp"], clip=m)
    cv.stroke([(x - 2, y - 7) for x, y in hem], 2.0, 3.0, 2.0, col=C["lining_sh"], clip=m)
    for x, y in hem[1::2]:
        cv.stroke([(x - 26, y - 34), (x - 8, y - 10)], 0.5, 2.0, 0.4, col=C["cloak_hi"], clip=m)
    pr.rim(rim, d=7, dirv=(1, -0.4), inset=0)
    return m


def hood(cv, rim):
    # thrown-back hood: a deep cowl with an opening (dark interior) behind the head, not a sausage
    m = cv.poly([(560, 360), (600, 330), (660, 304), (716, 256), (780, 250), (812, 296), (812, 372), (790, 410),
                 (700, 420), (600, 410)])
    pr = cv.part(m, C["cloak"], ink=4.2, mat=1)
    inner = cv.poly([(646, 336), (704, 282), (764, 270), (786, 304), (768, 350), (704, 368)]) & m
    cv.paint(inner, C["cloak_dp"])
    cv.stroke([(646, 336), (704, 282), (764, 270), (786, 304)], 1.0, 3.6, 1.0, clip=m)
    pr.band(C["cloak_sh"], [(600, 405), (700, 380), (790, 400), (812, 372), (800, 420)], soft=2)
    pr.band(C["cloak_hi"], [(716, 256), (780, 250), (800, 272), (760, 266)], soft=1)
    for a, b in (((610, 395), (660, 362)), ((700, 410), (760, 375))):
        cv.stroke([a, b], 0.4, 2.6, 0.5, clip=m)
    pr.rim(rim, d=6, dirv=(1, -0.3), inset=0)


FAR_LEG = [(574, 880), (532, 1046), (486, 1200), (492, 1310), (500, 1420), (508, 1516)]
NEAR_LEG = [(678, 880), (668, 1060), (648, 1222), (638, 1334), (626, 1452), (614, 1562)]


def legs(cv, rim):
    hose, hsh, hhi = C["hose"], C["hose_sh"], C["hose_hi"]
    out = {}
    for key, cl, wl, wr in (
            # relaxed far leg: knee bent and forward (screen-left), shin angled back, heel lifting - mid-step
            ("far", FAR_LEG, [68, 60, 38, 40, 30, 21], [70, 62, 40, 60, 36, 21]),
            # weight-bearing near leg: thigh angles in so the foot plants under the neck pit (balance line)
            ("near", NEAR_LEG, [72, 64, 40, 42, 31, 23], [72, 62, 42, 62, 37, 23])):
        m = cv.poly(limb(cl, wl, wr))
        pr = cv.part(m, hose, ink=3.6, mat=1)
        pr.auto(hsh, d=26 if key == "near" else 30)
        # knee: kneecap plane + crease under it; shin light plane; calf/hamstring separation
        kx, ky = cl[2]
        pr.band(hhi, [(kx - 34, ky - 40), (kx - 6, ky - 46), (kx - 4, ky + 12), (kx - 30, ky + 22)], soft=2)
        cv.stroke([(kx - 20, ky + 26), (kx - 2, ky + 34), (kx + 14, ky + 30)], 0.4, 2.0, 0.4, clip=m)
        cv.stroke([(kx + 28, ky + 20), (kx + 40, ky + 90), (kx + 30, ky + 180)], 0.4, 2.2, 0.4, clip=m)
        sx, sy = cl[3]
        pr.band(hhi, [(sx - 34, sy - 60), (sx - 22, sy - 70), (sx - 14, sy + 160), (sx - 22, sy + 170)], soft=2)
        # hose wrinkles at the ankle
        ax, ay = cl[-1]
        for k in range(2):
            cv.stroke([(ax - 18, ay - 30 - k * 14), (ax, ay - 25 - k * 14), (ax + 18, ay - 32 - k * 14)],
                      0.3, 1.5, 0.3, clip=m)
        pr.rim(rim, d=4.5, dirv=(1, -0.2), inset=0)
        out[key] = m
    return out


def shoes(cv, rim):
    for dx, dy, pts in zip((-40 + 80, 28 - 116), (-32, -3), ([(448, 1526), (492, 1528), (502, 1590), (502, 1628, 'c'), (404, 1632), (350, 1624, 'c'), (372, 1606),
                 (432, 1590)],
                [(680, 1540), (724, 1540), (740, 1600), (738, 1642, 'c'), (640, 1644), (592, 1636, 'c'), (612, 1616),
                 (668, 1602)])):
        pts = [(x + dx, y + dy) + tuple(r) for x, y, *r in pts]
        m = cv.poly(pts)
        pr = cv.part(m, C["leather"], ink=3.4, mat=1)
        pr.auto(C["leather_sh"], d=14)
        x0 = pts[0][0]
        pr.band(C["leather_hi"], [(x0 - 40, pts[-1][1] + 6), (x0 + 6, pts[-1][1] - 4), (x0 + 8, pts[-1][1] + 6),
                                  (x0 - 50, pts[-1][1] + 18)], soft=1)
        # turnshoe sole edge + ankle strap with a small buckle
        cv.stroke([pts[5][:2], pts[4][:2], pts[3][:2]], 0.6, 2.4, 0.6, col=C["leather_sh"], clip=m)
        sy = pts[0][1] + 26
        cv.stroke([(x0 - 6, sy + 4), (x0 + 22, sy), (x0 + 50, sy - 2)], 1.0, 3.6, 1.0, col=INK, clip=m)
        pr.rim(rim, d=4, dirv=(1, -0.2), inset=0)


def staff(cv, rim, top=(405, 140), bot=(246, 1645)):
    t, b = np.array(top, float), np.array(bot, float)
    d = (b - t) / np.linalg.norm(b - t)
    n = np.array([-d[1], d[0]])
    c = lambda v: (float(v[0]), float(v[1]), 'c')
    pts = [c(t + n * 9), c(b + n * 10), c(b - n * 10), c(t - n * 9)]
    m = cv.poly(pts)
    pr = cv.part(m, hexc("#7a5636"), ink=3.2, mat=1)
    pr.auto(hexc("#4c3422"), d=8, dirv=(1, 0))
    # knob + iron ferrule; turned knop below the knob (bourdon)
    k = cv.ellipse(top[0], top[1], 17, 21)
    cv.part(k, hexc("#7a5636"), ink=3.2).auto(hexc("#4c3422"), d=10).hi(hexc("#a57a52"), d=6)
    kn = cv.ellipse(*(t + d * 70), 14, 9)
    cv.part(kn, hexc("#6a4a2e"), ink=2.6).auto(hexc("#4c3422"), d=6)
    fe = cv.poly([c(b - d * 46 + n * 11), c(b + n * 10), c(b - n * 10), c(b - d * 46 - n * 11)])
    cv.part(fe, hexc("#6d6a66"), ink=2.6).auto(hexc("#3c3a3a"), d=6, dirv=(1, 0))
    for f in (0.2, 0.33, 0.55, 0.72):   # grain
        p0 = t + (b - t) * f
        cv.stroke([tuple(p0 - n * 2), tuple(p0 + d * 60 + n * 3)], 0.3, 1.2, 0.3, col=hexc("#4c3422"), clip=m)
    pr.rim(rim, d=3, dirv=(1, -0.1), inset=0)


def torso(cv, rim):
    tu, tsh, tdp, thi = C["tunic"], C["tunic_sh"], C["tunic_dp"], C["tunic_hi"]
    # skirt first (under the belt), with a front riding slit that shows the far thigh
    sk = cv.poly([(515, 712), (742, 702), (790, 860), (828, 1056, 'c'), (780, 1066), (730, 1080), (680, 1078),
                  (630, 1086), (606, 1062, 'c'), (596, 935, 'c'), (582, 1066, 'c'), (540, 1088), (494, 1080),
                  (452, 1084, 'c'), (470, 900)])
    pr = cv.part(sk, tu, ink=4.0, mat=1)
    pr.auto(tsh, d=30)
    # pleats: few strong valleys fanning from the belt, flicked right by the wind
    for a, b in (((560, 725), (520, 1080)), ((620, 725), (640, 1090)), ((680, 720), (720, 1080)),
                 ((725, 715), (800, 1050))):
        v = cv.poly([a, (b[0] + 16, b[1] - 10), (b[0] - 6, b[1], 'c'), (a[0] - 6, a[1] + 20)])
        cv.paint(v & sk, tsh)
        cv.stroke([a, ((a[0] + b[0]) / 2 + 4, (a[1] + b[1]) / 2), b], 0.4, 3.2, 0.8, clip=sk)
    # slit: dark gap, inner face of the flap
    cv.paint(cv.poly([(596, 935), (606, 1062), (582, 1066)]) & sk, tdp)
    cv.stroke([(596, 935), (606, 1062)], 0.4, 3.0, 1.2, clip=sk)
    cv.stroke([(596, 935), (582, 1066)], 0.4, 3.0, 1.2, clip=sk)
    pr.band(thi, [(470, 900), (515, 730), (540, 730), (505, 1070), (470, 1080)], soft=2)
    # worn hem: rubbed-light broken edge
    for x in (470, 520, 560, 610, 660, 705, 760, 810):
        cv.stroke([(x, 1070 + (x % 3) * 8), (x + 22, 1066 + (x % 5) * 5)], 0.4, 2.0, 0.4, col=thi, clip=sk)
    pr.rim(rim, d=5, dirv=(1, -0.2), inset=0)
    # fitted body: V from defined shoulders to the waist
    bd = cv.poly([(560, 362), (650, 356), (720, 372), (790, 398), (800, 450), (772, 490), (762, 580), (742, 704, 'c'),
                  (515, 714, 'c'), (494, 580), (478, 500), (470, 430), (490, 398)])
    pr = cv.part(bd, tu, ink=4.2, mat=1)
    pr.auto(tsh, d=34)
    # pectoral / ribcage planes and the light plane of the chest facing the key
    pr.band(thi, [(492, 410), (560, 392), (600, 420), (590, 520), (520, 560), (494, 520)], soft=3)
    pr.band(tsh, [(600, 540), (700, 520), (740, 600), (700, 690), (620, 700)], soft=3)
    # keyhole neckline with linen shirt showing
    sh = cv.poly([(570, 360), (640, 356), (626, 420, 'c'), (606, 430), (590, 420, 'c')])
    cv.part(sh, C["shirt"], ink=2.6).auto(C["shirt_sh"], d=8)
    cv.stroke([(606, 430), (604, 476)], 0.6, 2.6, 0.6, clip=bd)
    # tension folds: from the near shoulder toward the gripping fist, and from the far armpit to the belt
    for a, b, c in (((740, 420), (690, 440), (660, 470)), ((520, 500), (548, 600), (560, 690)),
                    ((600, 520), (625, 610), (640, 700))):
        cv.stroke([a, b, c], 0.4, 3.0, 0.6, clip=bd)
    # belt gathers: short bunched folds above the belt (the belt pulls the cotte in)
    for x in range(528, 740, 22):
        cv.stroke([(x + 4, 656), (x, 690), (x + 2, 704)], 0.4, 2.4, 0.6, clip=bd)
        cv.paint(cv.poly([(x + 6, 668), (x + 12, 668), (x + 10, 704), (x + 2, 704)]) & bd, tsh)
    pr.rim(rim, d=5, dirv=(1, -0.2), inset=0)
    return bd


def belt_kit(cv, rim):
    b = cv.poly([(512, 696), (744, 684), (746, 712), (514, 726)])
    cv.part(b, C["leather"], ink=3.0).auto(C["leather_sh"], d=8, dirv=(0, 1)).hi(C["leather_hi"], d=4, dirv=(0, -1))
    # buckle + hanging tongue end
    bk = cv.poly([(560, 694, 'c'), (590, 692, 'c'), (590, 726, 'c'), (560, 728, 'c')])
    cv.ink_ring(bk, 2.4)
    cv.paint(bk & ~cv.poly([(566, 700, 'c'), (584, 699, 'c'), (584, 720, 'c'), (566, 721, 'c')]), C["metal"])
    tongue = cv.poly([(586, 712), (604, 712), (600, 800), (592, 812, 'c'), (584, 800)])
    cv.part(tongue, C["leather"], ink=2.6).auto(C["leather_sh"], d=5)
    # paternoster: a loop of wooden beads with a tassel, hanging from the belt
    cx = 540
    pts = [(cx + 24 * math.sin(t) - 4 * t, 730 + 90 * (1 - math.cos(t)) / 2 + 40 * t / math.pi) for t in np.linspace(0, math.pi, 11)]
    cv.stroke(pts, 1.0, 1.4, 1.0, col=C["cord"])
    for (x, y) in pts[1:]:
        e = cv.ellipse(x, y, 6, 6)
        cv.part(e, C["bead"], ink=1.6).auto(tuple(c * 0.6 for c in C["bead"]), d=4).hi(tuple(min(1, c * 1.4) for c in C["bead"]), d=3)
    tx, ty = pts[-1]
    cv.part(cv.poly([(tx - 6, ty + 6), (tx + 6, ty + 6), (tx + 10, ty + 36, 'c'), (tx - 10, ty + 36, 'c')]),
            hexc("#6b2a2a"), ink=1.8).auto(hexc("#4a1c1c"), d=5)


def scrip(cv, rim):
    # strap across the chest from the far shoulder to the near hip (strong diagonal)
    st = cv.poly([(486, 404), (512, 396), (790, 716), (770, 732)])
    cv.part(st, C["leather"], ink=2.8).auto(C["leather_sh"], d=6, dirv=(1, 1)).hi(C["leather_hi"], d=3, dirv=(-1, -1))
    bag = cv.poly([(728, 724), (836, 716), (850, 840), (840, 870, 'c'), (730, 876, 'c'), (722, 840)])
    pr = cv.part(bag, C["purse"], ink=3.4, mat=1)
    pr.auto(C["purse_sh"], d=20)
    flap = cv.poly([(724, 722), (840, 714), (846, 790), (790, 812, 'c'), (726, 792)])
    fp = cv.part(flap, C["purse"], ink=3.0, mat=1)
    fp.auto(C["purse_sh"], d=10, dirv=(0, 1)).hi(hexc("#9a6a40"), d=6)
    # Tomas's mason's mark, tooled into the flap (Elias's family identity)
    mx, my, s = 786, 758, 15
    for a, b in (((0, -1.1), (0, 1.1)), ((-0.6, -0.4), (0.6, -0.4)), ((0, -1.1), (0.7, -0.75)), ((0.7, -0.75), (0, -0.45)),
                 ((-0.5, 1.1), (0.5, 1.1))):
        cv.stroke([(mx + a[0] * s, my + a[1] * s), (mx + b[0] * s, my + b[1] * s)], 2.0, 2.2, 2.0, col=hexc("#3a2414"))
    cv.stroke([(736, 860), (836, 856)], 0.4, 1.8, 0.4, col=C["purse_sh"], clip=bag)
    pr.rim(rim, d=4, dirv=(1, -0.2), inset=0)


def far_arm(cv, rim, p):
    # sleeve: shoulder -> elbow hangs, forearm forward to the staff; fitted, cuff worn
    sl = cv.poly(limb([(492, 410), (505, 520), (528, 640), (490, 660), (452, 662)], [38, 34, 30, 26, 24], [36, 32, 30, 26, 24]))
    pr = cv.part(sl, C["tunic"], ink=3.8, mat=1)
    pr.auto(C["tunic_sh"], d=22)
    pr.band(C["tunic_hi"], [(470, 420), (490, 410), (492, 560), (476, 560)], soft=2)
    cv.stroke([(520, 600), (510, 632), (500, 640)], 0.4, 2.6, 0.5, clip=sl)   # elbow crease
    cv.stroke([(500, 640), (486, 680)], 0.4, 2.0, 0.5, clip=sl)
    cuff = cv.poly([(470, 636), (452, 634), (446, 690), (466, 690)]) & sl
    cv.paint(cuff, C["tunic_hi"])
    cv.stroke([(470, 636), (466, 690)], 1.0, 2.8, 1.0)
    # the staff passes through the closed hand: fingers wrap behind, knuckles and thumb over the wood
    grip(cv, 452, 662, 1.0, 88, p, flip=True, yaw=25)


def near_arm(cv, rim, p):
    # cape over the near shoulder (cloak), forearm emerging under its edge to the fist at the chest
    cape = cv.poly([(640, 356), (720, 362), (800, 388), (842, 450), (858, 560), (842, 640), (796, 652), (752, 596),
                    (704, 520), (664, 452), (640, 400)])
    pr = cv.part(cape, C["cloak"], ink=4.6, mat=1)
    pr.auto(C["cloak_sh"], d=30)
    pr.band(C["cloak_hi"], [(660, 366), (760, 372), (820, 420), (790, 420), (700, 394)], soft=2)
    # tension folds radiating from the fist toward the shoulder and the hanging point
    for a, b, c in (((672, 470), (740, 420), (810, 410)), ((690, 500), (760, 500), (830, 470)),
                    ((700, 520), (770, 590), (840, 610))):
        sh = cv.poly([a, (b[0], b[1] - 8), c, (b[0], b[1] + 12)]) & cape
        cv.paint(sh, C["cloak_sh"])
        cv.stroke([a, b, c], 0.6, 3.6, 0.8, clip=cape)
    pr.rim(rim, d=7, dirv=(1, -0.3), inset=0)
    # pilgrim's scallop badge (pewter) pinned on the shoulder
    scallop(cv, 772, 438, 1.0)
    # forearm sleeve from under the cape to the wrist
    fa = cv.poly(limb([(770, 606), (736, 560), (706, 520)], [30, 28, 25], [30, 28, 25]))
    fpr = cv.part(fa, C["tunic"], ink=3.6, mat=1)
    fpr.auto(C["tunic_sh"], d=16)
    cv.paint(cv.poly([(722, 506), (694, 540), (708, 552), (736, 520)]) & fa, C["tunic_hi"])
    cv.stroke([(736, 520), (708, 552)], 1.0, 2.6, 1.0)
    # the gripped edge of the cloak, bunched through the fist
    ge = cv.poly([(640, 392), (672, 398), (676, 450), (668, 560), (690, 640, 'c'), (650, 640), (640, 540), (630, 450)])
    gp = cv.part(ge, C["cloak"], ink=3.6, mat=1)
    gp.band(C["lining"], [(640, 392), (652, 394), (646, 540), (654, 640), (650, 640), (640, 540), (630, 450)])
    gp.auto(C["cloak_sh"], d=10)
    grip(cv, 706, 522, 0.98, 124, p, flip=True, yaw=25)


def scallop(cv, cx, cy, s):
    m = cv.poly(xf([(0, -22), (18, -16), (26, 0), (18, 16, 'c'), (8, 22), (-8, 22), (-18, 16, 'c'), (-26, 0), (-18, -16)],
                   cx, cy, s))
    cv.part(m, hexc("#a9a69c"), ink=2.2).auto(hexc("#6d6a64"), d=7).hi(hexc("#dedad0"), d=4)
    for a in (-60, -30, 0, 30, 60):
        r = math.radians(a)
        cv.stroke(xf([(0, -18), (math.sin(r) * 22, 20 - abs(math.sin(r)) * 6)], cx, cy, s), 0.6, 1.6, 0.6, clip=m)
    ear = cv.poly(xf([(-12, -20), (12, -20), (6, -28), (-6, -28)], cx, cy, s))
    cv.part(ear, hexc("#a9a69c"), ink=1.8)


def hair(h, part):
    p = h.p
    if part == "back":
        m = h.poly([(-62, -70), (-56, -112), (-20, -144), (34, -146), (78, -118), (104, -72), (112, -24), (122, 6, 'c'),
                    (102, 2), (106, 44, 'c'), (88, 30), (80, 70, 'c'), (64, 50), (48, 74, 'c'), (30, 62), (0, 0)])
        pr = h.cv.part(m, p["hair_sh"], ink=3.4 * h.s)
        pr.rim(p["rim"], d=4.5 * h.s, dirv=(1, -0.2), inset=0)
        return m
    cap = h.poly([(-60, -66), (-58, -106), (-24, -140), (30, -147), (74, -124), (98, -84), (100, -36), (60, -62), (0, -84),
                  (-40, -78)])
    h.cv.part(cap, p["hair"], ink=3.4 * h.s).band(p["hair_sh"], h.T([(20, -150), (100, -110), (100, -30), (60, -70)]), soft=1)
    # tousled locks: individual clumps from the crown whorl, wind pushing them toward screen-right
    crown = (30, -138)
    locks = [((-30, -132), (-72, -54), 28, 0.5), ((-6, -138), (-54, -48), 26, 0.6), ((14, -140), (-30, -58), 26, 0.4),
             ((30, -140), (-6, -60), 24, 0.3), ((44, -136), (24, -50), 24, -0.2), ((58, -128), (54, -36), 26, -0.4),
             ((70, -120), (92, -48), 28, -0.5), ((82, -104), (120, -40), 30, -0.6), ((90, -80), (124, -6), 28, -0.5),
             ((-40, -122), (-64, -86), 22, 0.3), ((50, -146), (100, -132), 24, -0.7)]
    for i, (r, t, w, c) in enumerate(locks):
        m = h.poly(lock(r, t, w, c))
        pr = h.cv.part(m, p["hair"], ink=2.6 * h.s)
        pr.auto(p["hair_sh"], d=9 * h.s, dirv=(1, 0.6))
        # highlight band: a broken sheen across each lock at the same height on the skull (reads as one band)
        mid = (r[0] * 0.55 + t[0] * 0.45, r[1] * 0.55 + t[1] * 0.45)
        h.stroke([(mid[0] - 2, mid[1] - 8), (mid[0] + 2, mid[1] + 6)], 0.6, 3.6, 0.5, col=p["hair_hi"], clip=m)
        pr.rim(p["rim"], d=4 * h.s, dirv=(1, -0.3), inset=0)


# Elias's own construction (shared with the dialogue portrait): long straight nose with a little projection, a
# real brow ridge over hooded, slightly upswept eyes, high cheekbones, a square-ish jaw, mouth set a little down.
ELIAS_B = dict(fw=0.97, chin=1.06, jaw_w=1.04, brow_ridge=0.5, nose="straight", nose_p=0.25, eye_tilt=0.2, lid=0.35,
               brow_w=1.05, brow_y=3, cheekbone=1.0, mouth_w=0.94, corners=0.1)


def main(out):
    cv = Canvas(W, H, S=2, seed=11)
    cv.tex_strength.update({1: 1.0, 2: 0.45})
    backdrop(cv)
    rim = hexc("#ffb060")
    p = pal(rim="#ffb060", stubble="#3a2c2e", hair="#231a1e", hair_sh="#100b0e", hair_hi="#55506e")
    cloak_back(cv, rim)
    hood(cv, rim)
    lg = legs(cv, rim)
    shoes(cv, rim)
    torso(cv, rim)
    belt_kit(cv, rim)
    scrip(cv, rim)
    c = grip(cv, 452, 662, 1.0, 88, p, flip=True, yaw=25, dry=True)
    lean = (246 - 405) / (1645 - 140)
    staff(cv, rim, top=(c[0] + lean * (140 - c[1]), 140), bot=(c[0] + lean * (1645 - c[1]), 1645))
    far_arm(cv, rim, p)
    # head: chin slightly raised, determined ('resolve'), lean strong jaw, some hardness
    h = Head(cv, 600, 236, 0.86, p, "resolve", jaw=1.08, age=0.2, rot=-8, build=ELIAS_B)
    hair(h, "back")
    h.neck([(-40, 80), (46, 62), (60, 120), (68, 168), (-52, 172), (-46, 128)])
    h.draw_face()
    hair(h, "front")
    # front of the hood cowl under the chin (a folded roll with depth, not a tube)
    cw = cv.poly([(556, 352), (606, 344), (664, 346), (690, 364), (660, 392), (604, 398), (566, 388)])
    pr = cv.part(cw, C["cloak"], ink=3.8, mat=1)
    pr.auto(C["cloak_sh"], d=14, dirv=(0.3, 1))
    cv.stroke([(574, 372), (612, 364), (650, 370)], 0.4, 2.8, 0.6, clip=cw)
    near_arm(cv, rim, p)
    cv.texture(seed=5, streak=0.05, grain=0.025)
    img = cv.image().convert("RGB")
    img.save(out)
    print("saved", out)


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "keyart.png")
