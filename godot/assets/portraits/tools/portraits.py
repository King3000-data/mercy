"""MERCY dialogue portraits, hand-drawn (Belmont's Curse illustrated style): half-body WITH arms and hands.
Every shape is a hand-placed control polygon (inkdraw/people). No tracing, no renders, no AI.
    py -3.12 portraits.py <out_dir> [who,who] [expr,expr]
Writes <out_dir>/<who>/<expr>.png and <expr>_blink.png (800x1000 RGBA cut-out, facing screen-left; the UI flips),
and for Elias the HUD medallion faces hud.png / hud_hurt.png (256x256).
Period: Tuscany, Holy Week 1300 (docs/design/02-characters-npcs.md).
"""
import copy
import math
import os
import sys

import numpy as np
from PIL import Image

from inkdraw import Canvas, hexc, INK, xf
from people import Head, pal, fist, hooked_hand, open_hand, hand, grip
from elias_design import C
from keyart import limb, lock, scallop, hair as elias_hair

W, H = 800, 1000
EXPRS = ["neutral", "resolve", "anger", "grief", "fear", "prayer"]
RIM = "#ff9a45"


def X(*cols):
    return [hexc(c) for c in cols]


# ------------------------------------------------------------------ shared drawing helpers
def garment(cv, pts, base, sh, hi=None, ink=4.0, d=26, dirv=None, rim=True, hi_pts=None, sh_pts=None):
    m = cv.poly(pts)
    pr = cv.part(m, base, ink=ink, mat=1)
    pr.auto(sh, d=d, dirv=dirv)
    if sh_pts:
        for sp in sh_pts:
            pr.band(sh, sp, soft=2)
    if hi is not None and hi_pts:
        for hp in hi_pts:
            pr.band(hi, hp, soft=2)
    if rim:
        pr.rim(hexc(RIM), d=ink * 1.3, dirv=(1, -0.25), inset=0)
    return m, pr


def fold(cv, m, pts, w=3.0, col=INK):
    cv.stroke(pts, 0.4, w, 0.5, col=col, clip=m)


def arm(cv, path, wl, wr, base, sh, hi, cuff=None, ink=3.8):
    m = cv.poly(limb(path, wl, wr))
    pr = cv.part(m, base, ink=ink, mat=1)
    pr.auto(sh, d=sum(wl) / len(wl) * 0.8)
    # light plane along the key side (screen-left/up) of the upper arm
    a, b = np.array(path[0]), np.array(path[1])
    dd = (b - a) / (np.linalg.norm(b - a) + 1e-6)
    n = np.array([dd[1], -dd[0]])
    if n[0] > 0:
        n = -n
    pr.band(hi, [tuple(a + n * wl[0] * 0.9), tuple(b + n * wl[1] * 0.9), tuple(b + n * wl[1] * 0.3),
                 tuple(a + n * wl[0] * 0.3)], soft=2)
    # elbow crease (inside of the bend)
    if len(path) > 2:
        e = np.array(path[1])
        cv.stroke([tuple(e + n * 4 - dd * 16), tuple(e - n * 6), tuple(e - n * 12 + dd * 10)], 0.4, 2.4, 0.4, clip=m)
    if cuff is not None:
        t, u = np.array(path[-1]), np.array(path[-2])
        d2 = (t - u) / (np.linalg.norm(t - u) + 1e-6)
        n2 = np.array([d2[1], -d2[0]])
        c = cv.poly([tuple(t - d2 * 26 + n2 * (wl[-1] + 2)), tuple(t + n2 * (wl[-1] + 2)), tuple(t - n2 * (wr[-1] + 2)),
                     tuple(t - d2 * 26 - n2 * (wr[-1] + 2))]) & m
        cv.paint(c, cuff)
        cv.stroke([tuple(t - d2 * 26 + n2 * wl[-1]), tuple(t - d2 * 26 - n2 * wr[-1])], 1.0, 2.6, 1.0, clip=m)
    pr.rim(hexc(RIM), d=5, dirv=(1, -0.2), inset=0)
    return m


def mail(cv, m, base="#7d7f86", dark="#3a3c44", light="#b9bcc4", sp=9.0):
    """Riveted mail: base fill, rows of ring arcs (painted pattern, offset every other row)."""
    S = cv.S
    cv.paint(m, hexc(base), mat=1)
    yy, xx = np.mgrid[0:cv.H, 0:cv.W].astype(np.float32) / S
    row = np.floor(yy / (sp * 0.62))
    lx = (xx + (row % 2) * sp * 0.5) % sp - sp * 0.5
    ly = yy % (sp * 0.62) - sp * 0.31
    r = np.hypot(lx, ly * 1.3)
    ring = (r > sp * 0.26) & (r < sp * 0.45) & (ly > -sp * 0.06)
    cv.paint(m & ring, hexc(dark))
    cv.paint(m & ring & (lx < -sp * 0.12) & (ly < sp * 0.12), hexc(light))


def staff_v(cv, x_top, x_bot, y_top=-40, y_bot=1040, col="#7a5636", sh="#4c3422", w=10):
    m = cv.poly([(x_top - w, y_top, 'c'), (x_top + w, y_top, 'c'), (x_bot + w + 1, y_bot, 'c'), (x_bot - w - 1, y_bot, 'c')])
    pr = cv.part(m, hexc(col), ink=3.0, mat=1)
    pr.auto(hexc(sh), d=w * 0.9, dirv=(1, 0))
    pr.rim(hexc(RIM), d=3, dirv=(1, 0), inset=0)
    return m


def prayer_hands(cv, cx, cy, s, p):
    """Palms pressed together, fingers up, seen from the 3/4 side (thumbs toward us)."""
    T = lambda pts: xf(pts, cx, cy, s, -8)
    for side, dx in ((-1, -6), (1, 6)):
        m = cv.poly(T([(dx + side * 2, 70), (dx + side * 30, 54), (dx + side * 34, 0), (dx + side * 22, -64),
                       (dx + side * 6, -98, 'c'), (dx - side * 2, -90), (dx - side * 2, 40)]))
        pr = cv.part(m, p["skin"] if side < 0 else p["skin_sh"], ink=2.4 * s)
        pr.auto(p["skin_sh"] if side < 0 else p["skin_dp"], d=8 * s)
        for k, y in enumerate((-60, -30, 0)):
            cv.stroke(T([(dx + side * 4, y), (dx + side * 22, y + 6)]), 0.3 * s, 1.0 * s, 0.3 * s, col=p["skin_dp"], clip=m)
        pr.rim(p["rim"], d=3 * s, dirv=(1, -0.2), inset=0)
    t = cv.chain(T([(-30, 50), (-34, 14), (-22, -14)]), [9 * s, 8 * s, 6.5 * s])
    pr = cv.part(t, p["skin"], ink=2.2 * s)
    pr.auto(p["skin_sh"], d=6 * s)
    pr.band(p["skin_hi"], T([(-40, 40), (-40, 8), (-34, 8), (-34, 40)]), soft=1)


def beard(h, base, sh, hi, full=1.0, mustache=True):
    """Short trimmed beard following the jaw; cel shapes + a few strand strokes. full: 0.6 short .. 1.2 long."""
    j = h.jaw
    m = h.poly([(-62, 40), (-50, 52), (-30, 50), (-10, 54), (20, 44), (44, 20), (50, -10), (56, 30), (50, 70),
                (34 * j, 106 + 14 * full, 'c'), (-10, 128 + 16 * full, 'c'), (-48 * j, 118 + 10 * full, 'c'), (-62, 94),
                (-60, 64)]) & ~h.poly([(-56, 62), (-30, 60), (-22, 72), (-48, 80)])   # lower lip stays visible
    pr = h.cv.part(m, base, ink=2.8 * h.s)
    pr.band(sh, h.T([(0, 50), (56, 20), (50, 80), (30, 120), (-10, 140), (-6, 100)]), soft=2)
    pr.band(hi, h.T([(-60, 80), (-40, 84), (-38, 110), (-54, 108)]), soft=2)
    for x in (-46, -30, -14, 4, 22):
        h.stroke([(x, 80), (x + 2, 104 + 8 * full), (x - 2, 118 + 10 * full)], 0.3, 1.4, 0.3, col=sh, clip=m)
    pr.rim(h.p["rim"], d=4 * h.s, dirv=(1, -0.2), inset=0)
    if mustache:
        mm = h.poly([(-68, 44), (-52, 40), (-36, 44), (-20, 46), (-8, 52), (-22, 56), (-40, 52), (-60, 56)])
        h.cv.part(mm, base, ink=2.0 * h.s).band(sh, h.T([(-36, 50), (-8, 52), (-22, 58), (-40, 56)]))


def kettle_hat(h, steel="#80838a", sh="#4c4f58", dp="#2c2e36", hi="#c4c7cc", rust=None):
    """Cappello di ferro: low rounded crown with a raised central comb, broad nearly-flat riveted brim.
    Seen from the 3/4 front at eye level: brim a thin dark band with a lit top edge, not a pith-helmet dome."""
    cv, s = h.cv, h.s
    steel, sh, dp, hi = hexc(steel), hexc(sh), hexc(dp), hexc(hi)
    # brim underside first (deep shadow on the forehead it casts is painted by the caller)
    brim = h.poly([(-150, -66), (-100, -82), (-20, -92), (60, -90), (120, -78), (150, -60), (140, -50), (90, -56),
                   (0, -62), (-90, -54), (-146, -50)])
    pr = cv.part(brim, sh, ink=3.6 * s, mat=1)
    pr.band(steel, h.T([(-150, -66), (-100, -82), (-20, -92), (60, -90), (120, -78), (150, -60), (90, -72), (0, -80),
                        (-100, -72)]))
    pr.band(hi, h.T([(-150, -66), (-100, -82), (-30, -90), (-90, -78)]), soft=1)
    for x in (-120, -70, -20, 30, 80, 124):  # brim rivets / lap joint
        e = cv.ellipse(*xf([(x, -74 + abs(x) * 0.08)], h.ox, h.oy, s)[0], 2.6 * s, 2.0 * s)
        cv.paint(e & brim, dp)
    # crown: low dome (wider than tall), central comb ridge as a hard light/shadow split
    crown = h.poly([(-92, -86), (-88, -130), (-60, -170), (-10, -186), (44, -178), (84, -148), (100, -108), (98, -84),
                    (40, -90), (-30, -92)])
    pr = cv.part(crown, steel, ink=3.8 * s, mat=1)
    pr.band(sh, h.T([(10, -186), (44, -178), (84, -148), (100, -108), (98, -84), (30, -90), (14, -140)]))
    pr.band(dp, h.T([(70, -150), (96, -110), (98, -86), (72, -88), (80, -120)]), soft=1)
    pr.band(hi, h.T([(-70, -150), (-30, -178), (-16, -176), (-44, -150), (-72, -110)]), soft=1)
    h.stroke([(-14, -186), (2, -150), (8, -92)], 1.2, 3.0, 1.2, clip=crown)          # comb seam (ink)
    h.stroke([(-8, -186), (6, -150), (12, -92)], 0.6, 1.6, 0.6, col=hi, clip=crown)  # comb lit edge
    band = h.poly([(-92, -86), (-30, -92), (40, -90), (98, -84), (98, -100), (40, -104), (-30, -106), (-90, -100)]) & crown
    cv.paint(band, sh)
    for x in (-70, -20, 30, 76):
        e = cv.ellipse(*xf([(x, -95)], h.ox, h.oy, s)[0], 2.8 * s, 2.8 * s)
        cv.part(e & crown, hi, ink=1.2 * s)
    if rust:
        r = h.poly([(30, -120), (60, -130), (70, -100), (40, -96)]) & crown
        cv.paint(cv.soften(r, 3) & crown, hexc(rust), alpha=0.35)
    pr.rim(h.p["rim"], d=5 * s, dirv=(1, -0.3), inset=0)


def pose(lean=0.0, tilt=0.0, curve=0.0, pivot=(420, 1000), tilt_x=420):
    """Body attitude as a smooth warp of every authored point: lean = forward lean (px per px of height; <0 leans
    toward screen-left, where everyone faces), curve = extra lean growing with height (a stoop), tilt = shoulder line
    slope (>0 drops the screen-right / near shoulder). Fades out toward the frame bottom so the cut stays put."""
    px, py = pivot

    def f(x, y):
        h = max(0.0, py - y)
        nx = x + lean * h + curve * h * h / 1000.0
        w = 1.0 if y < 640 else max(0.0, 1.0 - (y - 640) / 300.0)
        ny = y + tilt * (x - tilt_x) * w
        return nx, ny
    return f


def staff_through(c, lean, col="#7a5636", sh="#4c3422", w=10, y_top=-40, y_bot=1040, cv=None):
    """Full-length staff passing through the grip centre c with a lean (dx per dy)."""
    x_top = c[0] + lean * (y_top - c[1])
    x_bot = c[0] + lean * (y_bot - c[1])
    return staff_v(cv, x_top, x_bot, y_top, y_bot, col=col, sh=sh, w=w)


def shaft_seg(cv, x0, y0, x1, y1, col, sh, w):
    m = cv.poly([(x0 - w, y0), (x0 + w, y0), (x1 + w, y1), (x1 - w, y1)])
    pr = cv.part(m, hexc(col), ink=3.0, mat=1)
    pr.auto(hexc(sh), d=w * 0.9, dirv=(1, 0))
    pr.rim(hexc(RIM), d=3, dirv=(1, 0), inset=0)


# ------------------------------------------------------------------ characters
# Every body function draws everything below the head (and returns nothing); every head function draws the head.
# Coordinates: canvas px, head origin at HX,HY with scale HS (people.Head: crown -118, chin +116).
HX, HY, HS = 420, 262, 1.3


def elias_pal():
    return pal(rim=RIM, stubble="#3a2c2e", hair="#231a1e", hair_sh="#100b0e", hair_hi="#55506e")


def elias_body(cv, p, ex):
    tu, tsh, tdp, thi = C["tunic"], C["tunic_sh"], C["tunic_dp"], C["tunic_hi"]
    # cloak behind: falls from both shoulders (the far side visible past the arm)
    garment(cv, [(150, 560), (240, 470), (420, 440), (640, 456), (740, 520), (790, 700), (800, 1000), (100, 1000),
                 (120, 760)], C["cloak"], C["cloak_sh"], C["cloak_hi"], ink=5.0, d=40,
            sh_pts=[[(100, 700), (180, 640), (200, 1000), (100, 1000)]])
    # thrown-back hood: a cowl with depth behind the neck
    hm, _ = garment(cv, [(300, 470), (360, 400), (470, 380), (580, 400), (640, 450), (600, 500), (420, 500)],
                    C["cloak"], C["cloak_sh"], C["cloak_hi"], ink=4.2, d=18)
    cv.paint(cv.poly([(380, 420), (470, 396), (560, 410), (520, 450), (420, 456)]) & hm, C["cloak_dp"])
    # torso (tunic), fitted
    bm, bp = garment(cv, [(210, 560), (300, 486), (420, 470), (560, 476), (650, 520), (660, 640), (630, 1000),
                          (230, 1000), (220, 760)], tu, tsh, thi, ink=4.4, d=36,
                     hi_pts=[[(220, 560), (300, 500), (360, 520), (330, 700), (240, 760)]],
                     sh_pts=[[(470, 700), (600, 640), (640, 1000), (520, 1000)]])
    for a, b, c in (((300, 620), (340, 760), (350, 900)), ((420, 640), (440, 800), (450, 960)),
                    ((560, 600), (520, 720), (500, 820))):
        fold(cv, bm, [a, b, c], 3.0)
    # belt gathers at the bottom edge
    for x in range(260, 620, 26):
        fold(cv, bm, [(x + 4, 910), (x, 950), (x + 2, 970)], 2.4)
    belt = cv.poly([(226, 960), (632, 950), (634, 990), (228, 1000)])
    cv.part(belt, C["leather"], ink=3.0).auto(C["leather_sh"], d=8, dirv=(0, 1)).hi(C["leather_hi"], d=4, dirv=(0, -1))
    # shirt at the neck opening
    sh = cv.poly([(360, 480), (480, 472), (452, 560, 'c'), (420, 574), (392, 560, 'c')])
    cv.part(sh, C["shirt"], ink=2.6).auto(C["shirt_sh"], d=10)
    cv.stroke([(420, 574), (418, 640)], 0.6, 2.6, 0.6, clip=bm)
    # scrip strap diagonal: far shoulder -> near hip
    st = cv.poly([(250, 520), (290, 500), (660, 940), (624, 958)])
    cv.part(st, C["leather"], ink=2.8).auto(C["leather_sh"], d=6, dirv=(1, 1)).hi(C["leather_hi"], d=3, dirv=(-1, -1))
    # cloak front over the near shoulder (the part he grips), lining at the edge, scallop badge
    if ex != "prayer":
        cm, cp = garment(cv, [(560, 470), (660, 470), (740, 520), (780, 640), (790, 1000), (600, 1000), (560, 880),
                              (520, 720), (530, 560)], C["cloak"], C["cloak_sh"], C["cloak_hi"], ink=5.0, d=36,
                         hi_pts=[[(570, 476), (660, 476), (730, 520), (690, 530), (600, 510)]])
        for a, b, c in (((540, 660), (640, 620), (740, 600)), ((540, 720), (650, 760), (760, 820)),
                        ((560, 800), (640, 900), (700, 1000))):
            cv.paint(cv.poly([a, (b[0], b[1] - 10), c, (b[0], b[1] + 14)]) & cm, C["cloak_sh"])
            fold(cv, cm, [a, b, c], 3.8)
        lin = cv.poly([(526, 560), (540, 560), (552, 720), (596, 880), (616, 1000), (600, 1000), (566, 880), (528, 720)])
        cv.part(lin, C["lining"], ink=2.0).auto(C["lining_sh"], d=4)
        scallop(cv, 664, 560, 1.15)
        # near arm comes from under the cloak: forearm up to the hand that grips the cloak edge at the chest
        arm(cv, [(720, 800), (640, 740), (574, 700)], [34, 30, 27], [34, 30, 27], tu, tsh, thi, cuff=thi)
        lin_x = 540
        grip(cv, 584, 706, 1.75, 72, p, flip=True, yaw=35,
             between=lambda: cv.part(cv.poly([(lin_x - 14, 640), (lin_x + 12, 640), (lin_x + 18, 780),
                                               (lin_x - 10, 780)]), C["lining"], ink=2.2).auto(C["lining_sh"], d=5))
        # far arm: out and forward to the staff, planted wide of the body
        arm(cv, [(236, 560), (240, 760), (196, 850)], [40, 36, 30], [40, 34, 30], tu, tsh, thi, cuff=thi)
        grip(cv, 200, 852, 1.75, 98, p, flip=True, yaw=30,
             between=lambda c: staff_through(c, -0.03, cv=cv))
    else:
        arm(cv, [(236, 560), (250, 780), (380, 800)], [40, 36, 30], [40, 34, 30], tu, tsh, thi, cuff=thi)
        arm(cv, [(640, 560), (640, 790), (480, 800)], [42, 38, 32], [42, 36, 32], tu, tsh, thi, cuff=thi)
        prayer_hands(cv, 428, 730, 1.2, p)


ELIAS_B = dict(fw=0.97, chin=1.06, jaw_w=1.04, brow_ridge=0.5, nose="straight", nose_p=0.25, eye_tilt=0.2, lid=0.35,
               brow_w=1.05, brow_y=3, cheekbone=1.0, mouth_w=0.94, corners=0.1)


def elias_head(cv, p, ex, blink, talk=False):
    h = Head(cv, HX, HY, HS, p, ex, talk=talk, blink=blink, jaw=1.08, age=0.15, rot=-7, build=ELIAS_B)
    elias_hair(h, "back")
    h.neck([(-40, 80), (46, 62), (60, 120), (68, 172), (-52, 176), (-46, 128)])
    h.draw_face()
    elias_hair(h, "front")
    return h


# ---- Mira (9): round face, braid with a faded blue ribbon, madder-rose wool gown over a linen chemise
def mira_pal():
    return pal(skin="#e6b494", skin_sh="#b87c68", skin_dp="#82504a", skin_hi="#f8d6b6", rim=RIM, lip="#b25e56",
               hair="#5a3422", hair_sh="#36200f", hair_hi="#8a5a3a", iris="#5a4630")


def mira_body(cv, p, ex):
    g, gs, gd, gh = X("#9c5446", "#6e3630", "#4a2422", "#c07462")
    bm, _ = garment(cv, [(260, 580), (330, 520), (420, 506), (520, 512), (590, 560), (610, 700), (600, 1000),
                         (250, 1000), (250, 760)], g, gs, gh, ink=4.2, d=34,
                    hi_pts=[[(262, 590), (330, 530), (370, 560), (330, 720), (262, 760)]])
    for a, b, c in (((330, 760), (340, 880), (334, 1000)), ((450, 740), (470, 880), (480, 1000))):
        fold(cv, bm, [a, b, c], 3.0)
    # chemise at the round neckline
    ch = cv.poly([(352, 520), (420, 512), (494, 518), (470, 546, 'c'), (420, 556), (372, 546, 'c')])
    cv.part(ch, C["shirt"], ink=2.4).auto(C["shirt_sh"], d=8)
    # a little wooden cross on a cord (simple Latin cross)
    cv.stroke([(372, 540), (400, 600), (420, 640)], 1.0, 1.2, 1.0, col=C["cord"])
    cv.stroke([(460, 540), (440, 600), (420, 640)], 1.0, 1.2, 1.0, col=C["cord"])
    cr = cv.poly([(416, 636), (424, 636), (424, 648), (436, 648), (436, 656), (424, 656), (424, 684), (416, 684),
                  (416, 656), (404, 656), (404, 648), (416, 648)])
    cv.part(cr, hexc("#8a6038"), ink=1.6).auto(hexc("#5a3c22"), d=3)
    if ex == "prayer":
        arm(cv, [(270, 600), (290, 800), (390, 820)], [34, 30, 26], [34, 30, 26], g, gs, gh, cuff=C["shirt"])
        arm(cv, [(590, 600), (580, 810), (460, 820)], [34, 30, 26], [34, 30, 26], g, gs, gh, cuff=C["shirt"])
        prayer_hands(cv, 426, 760, 1.05, p)
    else:
        # far arm hangs loose, hand half-open at the skirt; near hand comes up and closes round the little cross
        arm(cv, [(272, 600), (256, 800), (270, 920)], [34, 30, 26], [34, 30, 26], g, gs, gh, cuff=C["shirt"])
        hand(cv, 270, 922, 1.3, -6, p, flip=True, curl=(0.3, 0.38, 0.46, 0.55), thumb=(0.35, 0.3), yaw=-35)
        arm(cv, [(588, 600), (600, 790), (500, 700)], [34, 30, 26], [34, 30, 26], g, gs, gh, cuff=C["shirt"])
        hand(cv, 506, 706, 1.3, 80, p, flip=True, curl=(0.55, 0.72, 0.8, 0.86), thumb=(0.75, 0.35), yaw=25)


MIRA_B = dict(fw=1.07, crown=1.1, mid=0.86, chin=0.82, jaw_w=0.86, nose="button", eye_s=1.1, eye_round=0.45,
              iris_s=1.12, brow_w=0.72, brow_arch=0.5, brow_col=hexc("#4a2a1a"), mouth_w=0.9, lip=1.15,
              gap_tooth=True, freckles=16)


def mira_head(cv, p, ex, blink, talk=False):
    h = Head(cv, HX, HY + 30, 1.36, p, ex, talk=talk, blink=blink, jaw=0.8, age=0.0, rot=6, build=MIRA_B)
    # a child's face: brows higher and softer, eyes a touch more open
    h.e["bi"] -= 6
    h.e["bl"] += 2
    if h.e["eo"] > 0:
        h.e["eo"] = min(1.15, h.e["eo"] + 0.15)
    hb = h.poly([(-62, -70), (-50, -118), (-10, -146), (40, -142), (78, -112), (96, -60), (100, 0), (80, 60), (40, 40),
                 (10, -20)])
    h.cv.part(hb, p["hair_sh"], ink=3.2 * h.s)
    # braid over the near shoulder, hanging in front: interlocking lobes + the faded blue ribbon
    for i in range(7):
        y = 40 + i * 36
        x = 74 - i * 2 + (8 if i % 2 else -8)
        lobe = h.poly([(x - 20, y - 4), (x + 4, y - 22), (x + 22, y - 6), (x + 16, y + 20), (x - 10, y + 22)])
        pr = h.cv.part(lobe, p["hair"], ink=2.4 * h.s)
        pr.auto(p["hair_sh"], d=6 * h.s, dirv=(1, 0.5))
        h.stroke([(x - 10, y - 2), (x + 8, y + 2)], 0.4, 2.4, 0.4, col=p["hair_hi"], clip=lobe)
    rib = h.poly([(52, 286), (90, 282), (96, 300), (54, 304)])
    h.cv.part(rib, hexc("#6f86a8"), ink=2.0 * h.s).auto(hexc("#4a5d7a"), d=4)
    for d in (-1, 1):
        t = h.poly([(72, 300), (72 + d * 14, 340), (72 + d * 4, 344)])
        h.cv.part(t, hexc("#6f86a8"), ink=1.8 * h.s).auto(hexc("#4a5d7a"), d=3)
    tail = h.poly([(60, 304), (88, 304), (96, 350), (74, 372, 'c'), (56, 346)])
    h.cv.part(tail, p["hair"], ink=2.2 * h.s).auto(p["hair_sh"], d=6)
    h.neck([(-34, 84), (36, 70), (44, 120), (50, 150), (-40, 154), (-36, 120)])
    h.draw_face()
    # front hair: centre-parted, smoothed back over the ears toward the braid; a few escaped wisps
    cap = h.poly([(-64, -60), (-58, -104), (-24, -136), (20, -146), (62, -128), (90, -90), (96, -40), (62, -20),
                  (40, -70), (0, -100), (-30, -96)])
    pr = h.cv.part(cap, p["hair"], ink=3.0 * h.s)
    pr.band(p["hair_sh"], h.T([(20, -146), (90, -100), (96, -40), (62, -20), (40, -80)]), soft=1)
    for a, b in (((-40, -110), (20, -130)), ((-30, -100), (40, -110)), ((0, -120), (70, -100))):
        h.stroke([a, ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2 - 8), b], 0.4, 2.6, 0.4, col=p["hair_hi"], clip=cap)
    h.stroke([(-60, -70), (-70, -40), (-66, -20)], 0.3, 1.4, 0.2, col=p["hair_sh"])
    pr.rim(p["rim"], d=4 * h.s, dirv=(1, -0.3), inset=0)
    return h


# ---- Tomas (45): master mason, broad, grey in the beard, sleeves rolled, leather apron, mason's hammer
def tomas_pal():
    return pal(skin="#cf9672", skin_sh="#9a6252", skin_dp="#6a3e38", skin_hi="#e8b896", rim=RIM, lip="#9a4e46",
               hair="#4a3c38", hair_sh="#2a2020", hair_hi="#8a8088", iris="#3e3426")


def tomas_body(cv, p, ex):
    t, ts, td, th = X("#6e6250", "#4a4034", "#302a22", "#8e826c")
    bm, _ = garment(cv, [(150, 600), (250, 500), (420, 474), (600, 490), (700, 560), (720, 720), (690, 1000),
                         (160, 1000), (150, 800)], t, ts, th, ink=4.6, d=40,
                    hi_pts=[[(160, 600), (250, 510), (320, 530), (280, 720), (170, 800)]])
    sh = cv.poly([(340, 490), (500, 482), (470, 560, 'c'), (420, 580), (370, 560, 'c')])
    cv.part(sh, C["shirt"], ink=2.6).auto(C["shirt_sh"], d=10)
    # leather apron bib with neck strap
    ap, _ = garment(cv, [(300, 640), (560, 630), (590, 1000), (280, 1000)], *X("#6a4428", "#44281a"), ink=4.0, d=24,
                    hi=hexc("#8e6038"), hi_pts=[[(300, 640), (360, 640), (340, 1000), (290, 1000)]])
    for x in (330, 450, 530):
        fold(cv, ap, [(x, 700), (x + 4, 860), (x - 2, 1000)], 2.2, col=hexc("#2e1c12"))
    for a, b in (((300, 640), (352, 500)), ((560, 630), (500, 490))):
        cv.part(cv.chain([a, b], [7, 7]), hexc("#5a3a22"), ink=2.0).auto(hexc("#3a2414"), d=4)
    cv.stroke([(300, 660), (560, 650)], 1.0, 1.8, 1.0, col=hexc("#a07a50"))  # stitched edge
    if ex == "prayer":
        arm(cv, [(200, 600), (220, 820), (360, 820)], [52, 46, 36], [52, 44, 36], t, ts, th)
        arm(cv, [(660, 600), (670, 820), (500, 820)], [52, 46, 36], [52, 44, 36], t, ts, th)
        prayer_hands(cv, 430, 740, 1.4, p)
        return
    # near arm: sleeve rolled above the elbow, bare mason's forearm, hand hooked on the apron strap
    arm(cv, [(660, 600), (690, 760)], [52, 48], [52, 48], t, ts, th, cuff=th)
    fa = cv.poly(limb([(690, 760), (620, 700), (540, 640)], [36, 34, 28], [38, 34, 28]))
    pr = cv.part(fa, p["skin"], ink=3.4)
    pr.auto(p["skin_sh"], d=24).rim(p["rim"], d=4, dirv=(1, -0.2), inset=0)
    for a, b in (((660, 720), (580, 670)), ((640, 740), (570, 690))):
        cv.stroke([a, b], 0.3, 1.4, 0.3, col=p["skin_dp"], clip=fa)   # forearm muscle / hair strokes
    # thumb hooked behind the apron strap, fingers hanging over it
    hand(cv, 540, 640, 1.75, 62, p, flip=True, curl=(0.45, 0.5, 0.55, 0.62), thumb=(0.1, 0.15), yaw=15)
    # far arm: holds the mason's hammer, head-up
    arm(cv, [(210, 600), (214, 790), (250, 850)], [52, 46, 36], [50, 44, 36], t, ts, th, cuff=th)
    hx = 150

    def hammer():
        hm = cv.poly([(hx - 10, 640), (hx + 10, 640), (hx + 11, 900), (hx - 9, 900)])
        cv.part(hm, hexc("#8a6440"), ink=2.6).auto(hexc("#5a3e26"), d=6)
        head = cv.poly([(hx - 56, 600, 'c'), (hx + 54, 596, 'c'), (hx + 56, 652, 'c'), (hx - 56, 656, 'c')])
        pr = cv.part(head, hexc("#6e6c6a"), ink=3.0)
        pr.auto(hexc("#3c3a3a"), d=10, dirv=(0, 1)).hi(hexc("#a8a4a0"), d=6)
        for x in range(hx - 48, hx + 50, 10):
            cv.stroke([(x, 604), (x, 648)], 0.6, 0.8, 0.6, col=hexc("#3c3a3a"), clip=head)
    grip(cv, 254, 852, 1.8, 96, p, flip=True, yaw=30, between=hammer)


TOMAS_B = dict(fw=1.06, crown=0.95, chin=1.06, jaw_w=1.18, brow_ridge=0.9, nose="broad", nose_p=0.2, eye_s=0.9,
               lid=0.5, brow_w=1.25, brow_bushy=12, brow_col=hexc("#3a3030"), mouth_w=1.05, corners=0.3,
               cheekbone=1.0, bags=0.7)


def tomas_head(cv, p, ex, blink, talk=False):
    h = Head(cv, HX, HY, HS, p, ex, talk=talk, blink=blink, jaw=1.15, age=0.85, rot=-1, build=TOMAS_B)
    hb = h.poly([(-60, -74), (-50, -112), (-10, -136), (40, -132), (76, -104), (92, -56), (88, 10), (60, 30), (10, -20)])
    h.cv.part(hb, p["hair_sh"], ink=3.2 * h.s)
    h.neck([(-44, 80), (50, 62), (66, 120), (76, 172), (-60, 176), (-52, 128)])
    h.draw_face()
    beard(h, *X("#7c7470", "#4e4644", "#b0a8a8"), full=0.9)
    cap = h.poly([(-58, -84), (-50, -110), (-14, -134), (36, -132), (72, -106), (90, -60), (60, -50), (30, -94),
                  (-20, -104)])
    pr = h.cv.part(cap, p["hair"], ink=3.0 * h.s)
    pr.band(p["hair_sh"], h.T([(36, -132), (90, -60), (60, -50), (40, -100)]), soft=1)
    for a, b in (((-40, -112), (20, -126)), ((0, -122), (60, -108)), ((40, -100), (84, -70))):
        h.stroke([a, b], 0.4, 2.2, 0.4, col=p["hair_hi"], clip=cap)
    # temple greying: a few light strokes over the hair, not a patch
    for a, b in (((44, -70), (70, -60)), ((50, -56), (80, -44)), ((46, -42), (74, -30))):
        h.stroke([a, b], 0.3, 1.6, 0.3, col=hexc("#a49ca0"), clip=hb)
    pr.rim(p["rim"], d=4 * h.s, dirv=(1, -0.3), inset=0)
    return h


# ---- Father Anselm (60): thin, stooped, tonsure; black cappa over a white surplice; violet Lenten stole; breviary
def anselm_pal():
    return pal(skin="#d8a88a", skin_sh="#a6766a", skin_dp="#744a46", skin_hi="#f0cdb2", rim=RIM, lip="#9a5a54",
               hair="#a8a2a2", hair_sh="#6e6a6c", hair_hi="#dad6d6", iris="#4a4a52")


def anselm_body(cv, p, ex):
    cap_ = X("#24222a", "#141218", "#0a090c", "#46424e")
    garment(cv, [(170, 620), (260, 520), (420, 500), (590, 512), (690, 590), (710, 1000), (150, 1000)], cap_[0], cap_[1],
            cap_[3], ink=4.6, d=34, hi_pts=[[(172, 630), (260, 530), (300, 560), (240, 1000), (170, 1000)]])
    sp, _ = garment(cv, [(270, 560), (360, 520), (420, 516), (500, 522), (580, 560), (600, 1000), (250, 1000)],
                    *X("#e6e0d2", "#aaa494"), ink=3.6, d=24, hi=hexc("#fbf8f0"),
                    hi_pts=[[(270, 570), (340, 530), (360, 600), (290, 1000), (255, 1000)]])
    for x in (300, 360, 470, 540):
        fold(cv, sp, [(x, 620), (x + 6, 800), (x - 4, 1000)], 2.4, col=hexc("#8a8476"))
    # amice / collar
    cv.part(cv.poly([(350, 520), (490, 516), (470, 560, 'c'), (420, 572), (370, 560, 'c')]), hexc("#e6e0d2"),
            ink=2.6).auto(hexc("#aaa494"), d=8)
    # violet stole (Lent/Passiontide), crossing the shoulders and hanging in two straight bands, fringed + small crosses
    for pts in ([(330, 530), (370, 520), (360, 1000), (318, 1000)], [(470, 520), (512, 530), (520, 1000), (476, 1000)]):
        m, _ = garment(cv, pts, *X("#5a3a6e", "#3a2448"), ink=3.0, d=10, hi=hexc("#7a5a92"),
                       hi_pts=[[pts[0], pts[1], (pts[1][0] - 8, 1000), (pts[0][0] - 2, 1000)]])
        cx = (pts[0][0] + pts[1][0]) / 2
        cv.stroke([(cx, 600), (cx - 1, 640)], 2.6, 2.6, 2.6, col=hexc("#d8b860"))
        cv.stroke([(cx - 12, 614), (cx + 12, 614)], 2.6, 2.6, 2.6, col=hexc("#d8b860"))
    if ex == "prayer":
        arm(cv, [(220, 640), (240, 820), (370, 820)], [44, 46, 50], [44, 46, 50], *X("#e6e0d2", "#aaa494", "#fbf8f0"))
        arm(cv, [(640, 640), (640, 820), (490, 820)], [44, 46, 50], [44, 46, 50], *X("#e6e0d2", "#aaa494", "#fbf8f0"))
        prayer_hands(cv, 430, 740, 1.15, p)
        return
    # wide surplice sleeves, both hands holding the breviary at the chest
    arm(cv, [(220, 640), (230, 830), (340, 820)], [44, 48, 54], [44, 48, 54], *X("#e6e0d2", "#aaa494", "#fbf8f0"))
    arm(cv, [(640, 640), (650, 830), (540, 820)], [44, 48, 54], [44, 48, 54], *X("#e6e0d2", "#aaa494", "#fbf8f0"))
    def book():
        bk = cv.poly([(330, 730), (520, 716), (530, 860), (340, 878)])
        pr = cv.part(bk, hexc("#5a2a24"), ink=3.4)
        pr.auto(hexc("#381a16"), d=16).hi(hexc("#7e4034"), d=8)
        pg = cv.poly([(340, 872), (530, 856), (532, 868), (342, 886)])
        cv.part(pg, hexc("#e8dcc0"), ink=2.0)
        cv.stroke([(380, 760), (488, 750)], 1.2, 1.6, 1.2, col=hexc("#c8a050"), clip=bk)   # blind-tooled border
        cv.stroke([(384, 840), (494, 830)], 1.2, 1.6, 1.2, col=hexc("#c8a050"), clip=bk)
        cv.stroke([(432, 770), (434, 824)], 2.0, 2.0, 2.0, col=hexc("#c8a050"), clip=bk)  # a plain cross, gilt
        cv.stroke([(412, 790), (456, 786)], 2.0, 2.0, 2.0, col=hexc("#c8a050"), clip=bk)
    # far hand grips the book's spine edge (fingers behind it, thumb over the board); the near hand lies flat on
    # the cover with long thin fingers - an old priest's hand, knuckly
    grip(cv, 300, 806, 1.6, -92, p, between=book, tight=0.6, yaw=-25)
    hand(cv, 560, 770, 1.6, 104, p, flip=True, curl=(0.12, 0.08, 0.15, 0.25), spread=0.35, thumb=(0.2, 0.1), yaw=8)


ANSELM_B = dict(fw=0.9, crown=1.08, mid=1.08, chin=1.04, jaw_w=0.82, brow_ridge=0.9, nose="aquiline", nose_p=0.6,
                eye_s=0.92, lid=0.85, eye_tilt=-0.35, brow_w=0.8, brow_bushy=16, brow_col=hexc("#d4d0d0"),
                brow_arch=0.45, mouth_w=0.9, lip=0.8, corners=0.45, cheek_hollow=0.8, cheekbone=1.0, temple=1.0,
                bags=1.0)


def anselm_head(cv, p, ex, blink, talk=False):
    h = Head(cv, HX - 6, HY + 34, 1.24, p, ex, talk=talk, blink=blink, jaw=0.96, age=1.0, rot=10,
             build=ANSELM_B)   # stooped, head craned forward
    # bald crown behind the face (tonsure) + the ring of grey hair round the back and over the ear
    sk = h.poly([(-50, -100), (-20, -132), (30, -134), (70, -110), (88, -60), (80, -20), (40, -40)])
    pr = h.cv.part(sk, p["skin"], ink=3.2 * h.s)
    pr.band(p["skin_sh"], h.T([(30, -134), (70, -110), (88, -60), (60, -50), (40, -100)]), soft=2)
    pr.band(p["skin_hi"], h.T([(-20, -126), (10, -132), (0, -116), (-24, -114)]), soft=2)
    h.neck([(-34, 84), (40, 66), (54, 120), (60, 176), (-44, 178), (-40, 128)])
    h.draw_face()
    ring = h.poly([(-56, -70), (-40, -92), (20, -100), (72, -86), (96, -50), (96, 10), (70, 40), (50, 0), (40, -60),
                   (0, -76), (-40, -70)])
    pr = h.cv.part(ring, p["hair"], ink=2.8 * h.s)
    pr.band(p["hair_sh"], h.T([(40, -70), (96, -50), (96, 10), (70, 40), (50, 0)]), soft=1)
    for a, b in (((-40, -86), (0, -92)), ((20, -94), (70, -80)), ((70, -60), (90, -10))):
        h.stroke([a, b], 0.3, 1.8, 0.3, col=p["hair_hi"], clip=ring)
    pr.rim(p["rim"], d=4 * h.s, dirv=(1, -0.3), inset=0)
    # tonsure top re-drawn over the ring top edge: shiny pate, thin skin over the skull
    top = h.poly([(-46, -100), (-16, -128), (30, -130), (66, -108), (30, -96), (-20, -96)])
    h.cv.part(top, p["skin"], ink=2.8 * h.s).band(p["skin_hi"], h.T([(-16, -122), (16, -128), (6, -112), (-18, -110)]))
    h.stroke([(-40, -40), (-20, -30)], 0.3, 1.2, 0.3, col=p["skin_dp"], clip=h.fm)   # crow's feet
    return h


# ---- Corrado da Cave (38): broad, heavy-browed sergeant; kettle hat, gambeson, Remnant surcoat, billhook
def corrado_pal():
    return pal(skin="#c48a66", skin_sh="#8e5a4a", skin_dp="#5e3630", skin_hi="#dcae8a", rim=RIM, lip="#8a4a42",
               hair="#1e1818", hair_sh="#0e0a0a", hair_hi="#4a4450", iris="#30281e", stubble="#1e1616")


def soldier_body(cv, p, ex, sur, mail_body=False, weapon="bill"):
    gam = X("#b09a74", "#7e6a4c", "#5a4a34", "#d0bc94")
    if mail_body:
        m = cv.poly([(140, 600), (240, 500), (420, 476), (610, 492), (720, 570), (740, 1000), (140, 1000)])
        cv.ink_ring(m, 4.6)
        mail(cv, m)
        cv.paint(cv.poly([(560, 520), (740, 600), (740, 1000), (600, 1000)]) & m, hexc("#3a3c44"), alpha=0.45)
        cv.paint(cv.poly([(150, 600), (240, 510), (290, 540), (230, 1000), (150, 1000)]) & m, hexc("#b9bcc4"), alpha=0.2)
    else:
        gm, _ = garment(cv, [(140, 600), (240, 500), (420, 476), (610, 492), (720, 570), (740, 1000), (140, 1000)],
                        gam[0], gam[1], gam[3], ink=4.8, d=40,
                        hi_pts=[[(150, 610), (240, 510), (300, 540), (250, 1000), (150, 1000)]])
        for x in range(170, 740, 34):   # vertical quilting
            cv.stroke([(x, 520 + abs(x - 420) * 0.2), (x + 6, 1000)], 1.0, 1.4, 1.0, col=gam[2], clip=gm)
        # mail collar (standard) at the neck
        col = cv.poly([(300, 500), (420, 480), (560, 492), (590, 560), (420, 580), (280, 560)])
        cv.ink_ring(col, 3.4)
        mail(cv, col)
    # long sleeveless surcoat over it: faded livery, the badge cut off (a darker unfaded patch + loose threads)
    s0, s1, s2, s3 = X(*sur)
    sm, _ = garment(cv, [(250, 560), (330, 520), (420, 516), (520, 520), (600, 560), (630, 1000), (230, 1000)], s0, s1,
                    s3, ink=4.2, d=28, hi_pts=[[(252, 570), (320, 530), (350, 600), (290, 1000), (232, 1000)]])
    # the lord's arms were unpicked: a shield-shaped patch of UNFADED cloth (same dye, darker), a ring of needle
    # holes along its edge and a few cut thread ends - a scar on the livery, not a stain
    sh_pts = [(380, 630), (480, 624), (484, 700), (472, 744, 'c'), (432, 778, 'c'), (392, 748, 'c'), (380, 700)]
    patch = cv.poly(sh_pts) & sm
    cv.paint(patch, s2)
    cv.paint(patch & ~cv.shift(patch, -3, -3), s1)
    rng = np.random.default_rng(7)
    edge = np.array([p[:2] for p in sh_pts] + [sh_pts[0][:2]], float)
    for i in range(len(edge) - 1):
        for t in np.linspace(0, 1, 5, endpoint=False):
            x, y = edge[i] * (1 - t) + edge[i + 1] * t
            cv.paint(cv.ellipse(x, y, 1.6, 1.6) & sm, INK)
            if rng.random() < 0.25:
                cv.stroke([(x, y), (x + rng.uniform(-6, 6), y + rng.uniform(4, 12))], 0.8, 0.8, 0.3, col=s3, clip=sm)
    for a, b, c in (((300, 800), (310, 900), (300, 1000)), ((540, 780), (560, 900), (570, 1000))):
        fold(cv, sm, [a, b, c], 2.8)
    belt = cv.poly([(232, 920), (628, 908), (630, 944), (232, 956)])
    cv.part(belt, C["leather"], ink=3.0).auto(C["leather_sh"], d=8, dirv=(0, 1))
    sleeve = gam if not mail_body else X("#7d7f86", "#3a3c44", "#2a2c30", "#b9bcc4")
    if ex == "prayer":
        arm(cv, [(200, 620), (220, 820), (370, 820)], [56, 50, 40], [56, 48, 40], sleeve[0], sleeve[1], sleeve[3])
        arm(cv, [(660, 620), (670, 820), (500, 820)], [56, 50, 40], [56, 48, 40], sleeve[0], sleeve[1], sleeve[3])
        prayer_hands(cv, 430, 740, 1.45, p)
        return
    if weapon == "bill":
        # billhook over the near shoulder, gripped at the chest; the hooked blade + back spike visible top-right
        sh = cv.poly([(470, 1000), (500, 1000), (700, 150), (676, 146)])
        cv.part(sh, hexc("#7a5636"), ink=3.0).auto(hexc("#4c3422"), d=8, dirv=(1, 0))
        bl = cv.poly([(676, 160), (700, 164), (712, 100), (730, 40), (742, 0, 'c'), (712, 20), (690, 60), (660, 70),
                      (640, 96, 'c'), (668, 104)])
        pr = cv.part(bl, hexc("#7a7c82"), ink=3.2)
        pr.auto(hexc("#3c3e46"), d=10, dirv=(1, 0)).hi(hexc("#c4c7cc"), d=4)
        pr.rim(hexc(RIM), d=3, dirv=(1, -0.3), inset=0)
        cv.stroke([(712, 110), (726, 50), (738, 8)], 0.6, 1.4, 0.4, col=hexc("#dfe2e6"), clip=bl)   # honed edge
        sp = cv.poly([(704, 120), (740, 112), (744, 122), (706, 134)])
        cv.part(sp, hexc("#6e7076"), ink=2.4).auto(hexc("#3c3e46"), d=4)
        arm(cv, [(680, 620), (700, 800), (650, 752)], [56, 50, 40], [56, 48, 40], sleeve[0], sleeve[1], sleeve[3],
            cuff=sleeve[2])
        grip(cv, 654, 752, 1.9, 104, p, flip=True, yaw=35,
             between=lambda c: shaft_seg(cv, 485 + (1070 - c[1]) * 0.238, c[1] - 70, 485 + (930 - c[1]) * 0.238,
                                         c[1] + 70, "#7a5636", "#4c3422", 12))
        # far thumb hooked in the belt, fingers hanging over it: a man at ease with violence
        arm(cv, [(200, 620), (186, 820), (240, 906)], [56, 50, 40], [56, 48, 40], sleeve[0], sleeve[1], sleeve[3],
            cuff=sleeve[2])
        hand(cv, 244, 906, 1.8, -24, p, curl=(0.5, 0.55, 0.62, 0.7), thumb=(0.05, 0.1), yaw=-15)
    else:
        arm(cv, [(200, 620), (232, 800), (250, 850)], [56, 50, 40], [56, 48, 40], sleeve[0], sleeve[1], sleeve[3],
            cuff=sleeve[2])
        grip(cv, 254, 852, 1.85, 96, p, flip=True, yaw=30,   # spear shaft (head above the frame)
             between=lambda c: staff_through(c, -0.025, col="#6e4e30", sh="#40281a", w=11, cv=cv))
        # near arm hangs slack, the hand open and empty
        arm(cv, [(680, 620), (700, 830), (690, 920)], [56, 50, 40], [56, 48, 40], sleeve[0], sleeve[1], sleeve[3],
            cuff=sleeve[2])
        hand(cv, 690, 922, 1.8, 8, p, curl=(0.22, 0.3, 0.38, 0.45), thumb=(0.3, 0.2), yaw=-40)


def corrado_body(cv, p, ex):
    soldier_body(cv, p, ex, ("#6e3a32", "#4a2420", "#5a2620", "#8e5446"), mail_body=False, weapon="bill")


CORRADO_B = dict(fw=1.1, crown=0.9, mid=0.95, chin=1.1, jaw_w=1.3, brow_ridge=1.3, nose="broken", nose_p=0.3,
                 eye_s=0.84, lid=0.6, eye_tilt=-0.1, brow_w=1.4, brow_y=5, brow_len=1.1, mouth_w=1.08, lip=0.9,
                 corners=0.6, cheekbone=1.0,
                 scar=[[(16, -50), (20, -34)], [(30, 2), (26, 30), (18, 62), (16, 84)]])   # split brow, cheek cut


def corrado_head(cv, p, ex, blink, talk=False):
    h = Head(cv, HX - 8, HY + 30, HS, p, ex, talk=talk, blink=blink, jaw=1.22, age=0.55, rot=-9, build=CORRADO_B)
    hb = h.poly([(30, -60), (80, -70), (96, -20), (84, 30), (50, 20)])
    h.cv.part(hb, p["hair_sh"], ink=3.0 * h.s)
    h.neck([(-50, 80), (56, 60), (76, 120), (86, 176), (-66, 180), (-58, 128)])
    h.draw_face()
    beard(h, *X("#2a2222", "#161010", "#4a4040"), full=0.4)
    # heavy brow: hard shadow shelf from the hat brim on the forehead
    h.cv.paint(h.poly([(-66, -84), (56, -90), (56, -44), (-66, -50)]) & h.fm, p["skin_sh"])
    h.brows()
    kettle_hat(h, rust="#8a5a3a")
    return h


# ---- Remnant soldier: mail hauberk + coif under the kettle hat, faded red livery with the arms cut away, spear
def remnant_pal():
    return pal(skin="#c09474", skin_sh="#8a6656", skin_dp="#5a4038", skin_hi="#d8b294", rim=RIM, lip="#86504a",
               hair="#2a2424", hair_sh="#141010", hair_hi="#4a4448", iris="#3a3228", stubble="#3a3434")


def remnant_body(cv, p, ex):
    soldier_body(cv, p, ex, ("#7a4a3c", "#523026", "#64302a", "#98604c"), mail_body=True, weapon="spear")


REMNANT_B = dict(fw=0.92, mid=1.06, chin=1.1, jaw_w=0.9, nose="straight", nose_p=0.45, eye_s=0.9, lid=0.3,
                 eye_round=0.25, brow_w=0.9, brow_arch=0.3, cheek_hollow=1.0, temple=1.0, bags=1.0, mouth_w=0.9,
                 corners=0.35, lip=0.8)


def remnant_head(cv, p, ex, blink, talk=False):
    h = Head(cv, HX + 6, HY + 34, HS, p, ex, talk=talk, blink=blink, jaw=1.0, age=0.6, rot=4, build=REMNANT_B)
    # mail coif: frames the face, covers the neck and the throat, drapes onto the shoulders
    coif = h.poly([(-80, -96), (-40, -132), (30, -136), (86, -104), (110, -40), (116, 60), (120, 150), (150, 210),
                   (-120, 214), (-90, 150), (-70, 120)])
    h.cv.ink_ring(coif, 3.8 * h.s)
    mail(h.cv, coif)
    h.cv.paint(h.poly([(40, -100), (116, -40), (120, 150), (150, 210), (40, 214), (60, 120)]) & coif, hexc("#3a3c44"),
               alpha=0.45)
    h.draw_face()
    beard(h, *X("#3a3434", "#201c1c", "#5a5454"), full=0.3, mustache=False)
    # the coif's face opening sits over the cheek/jaw edge
    h.stroke([(-64, -80), (-20, -100), (30, -96), (52, -40), (54, 40), (34, 96), (-10, 118)], 2.0, 4.0, 2.0)
    h.cv.paint(h.poly([(-66, -84), (56, -90), (56, -46), (-66, -52)]) & h.fm, p["skin_sh"])
    h.brows()
    kettle_hat(h, steel="#72757c", rust="#7a4a30")
    return h


# Each character's attitude (asymmetric, not a front-on mannequin)
POSES = {
    "elias": pose(lean=-0.05, tilt=0.07),              # leaning into the road, near shoulder dropped to the grip
    "mira": pose(lean=0.03, tilt=-0.06),               # head-up, shoulder hitched: a question coming
    "tomas": pose(lean=0.06, tilt=0.04),               # weight back, chest out, master of his yard
    "anselm": pose(lean=-0.02, curve=-0.25, tilt=0.05),  # stooped, shoulders rounded over the book
    "corrado": pose(lean=-0.08, tilt=-0.08),           # pushing forward, bill-shoulder squared up
    "remnant": pose(lean=0.04, tilt=0.09),             # slumped, the slack arm's shoulder dropping
}

CHARS = {
    "elias": (elias_pal, elias_body, elias_head),
    "mira": (mira_pal, mira_body, mira_head),
    "tomas": (tomas_pal, tomas_body, tomas_head),
    "anselm": (anselm_pal, anselm_body, anselm_head),
    "corrado": (corrado_pal, corrado_body, corrado_head),
    "remnant": (remnant_pal, remnant_body, remnant_head),
}


def render(who, ex, blink=False, body_cache=None):
    pf, bf, hf = CHARS[who]
    p = pf()
    pose = "prayer" if ex == "prayer" else "std"
    if body_cache is not None and pose in body_cache:
        cv = copy.deepcopy(body_cache[pose])
    else:
        cv = Canvas(W, H, S=2, seed=sum(map(ord, who)) % 1000)
        cv.tex_strength.update({1: 1.0})
        cv.pre = POSES.get(who)
        bf(cv, p, ex)
        if body_cache is not None:
            body_cache[pose] = copy.deepcopy(cv)
    hf(cv, p, ex, blink)
    cv.texture(seed=5, streak=0.045, grain=0.022)
    return cv.image()


def hud_crop(img):
    """Medallion: full head and shoulders, centred on the face."""
    box = (95, 0, 745, 650)
    return img.crop(box).resize((256, 256), Image.LANCZOS)


def main():
    out = sys.argv[1]
    whos = sys.argv[2].split(",") if len(sys.argv) > 2 and sys.argv[2] not in ("", "all") else list(CHARS)
    exs = sys.argv[3].split(",") if len(sys.argv) > 3 else EXPRS
    for who in whos:
        os.makedirs(os.path.join(out, who), exist_ok=True)
        cache = {}
        for ex in exs:
            for blink in (False, True):
                if blink and ex == "prayer":
                    continue   # prayer already has closed eyes
                img = render(who, ex, blink, cache)
                name = ex + ("_blink" if blink else "")
                img.save(os.path.join(out, who, name + ".png"))
                if not blink and ex == "neutral":
                    hud_crop(img).save(os.path.join(out, who, "hud.png"))
                if who == "elias" and not blink and ex == "fear":
                    hud_crop(img).save(os.path.join(out, who, "hud_hurt.png"))
                print("saved", who, name, flush=True)


if __name__ == "__main__":
    main()
