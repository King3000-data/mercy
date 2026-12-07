"""Elias full-body turnaround concept (front / 3-4 / side / back), hand-authored in the illustrated style.
Guides the drawn-look 3D model. Run: py -3.12 turnaround.py <out.png>
Scale: 800 px = 1.72 m (crown y=100, soles y=900)."""
import sys
from PIL import Image, ImageDraw, ImageFont
from inkdraw import Canvas, xf, hexc, INK
from people import Head, pal
from elias_design import C, hair

SK = pal(stubble="#3a4660")
cv = Canvas(2000, 1000, S=2, seed=5)


def P(ox, pts, base, sh=None, dp=None, d=18, ink=3.0, rim=True, hi=None, bands=(), mirror=False, lines=()):
    q = xf(pts, ox, 0, 1, 0, mirror)
    m = cv.poly(q)
    pr = cv.part(m, base, ink=ink)
    if sh is not None:
        pr.auto(sh, d=d)
    for col, bp in bands:
        pr.band(col, xf(bp, ox, 0, 1, 0, mirror), soft=2)
    if dp is not None:
        pr.auto(dp, d=d * 0.4)
    if hi is not None:
        pr.hi(hi, d=d * 0.35)
    if rim:
        pr.rim(C["rim"], d=3.2, dirv=(1, -0.2), inset=0)
    for ln in lines:
        cv.stroke(xf(ln, ox, 0, 1, 0, mirror), 0.4, 1.8, 0.3, clip=m)
    return m


def chainp(ox, pts, radii, base, sh, d=12, ink=2.8, mirror=False, hi=None):
    q = xf(pts, ox, 0, 1, 0, mirror)
    m = cv.chain(q, radii)
    pr = cv.part(m, base, ink=ink)
    pr.auto(sh, d=d)
    if hi is not None:
        pr.hi(hi, d=d * 0.4)
    pr.rim(C["rim"], d=3.0, dirv=(1, -0.2), inset=0)
    return m


def beads(ox, top, n=9, step=11, sway=0.0, mirror=False):
    pts = []
    x0, y0 = top
    for i in range(n):
        pts.append((x0 + sway * i, y0 + 8 + i * step))
    cv.stroke(xf([top] + pts, ox, 0, 1, 0, mirror), 1.4, 1.4, 1.0, col=C["cord"])
    for (x, y) in xf(pts, ox, 0, 1, 0, mirror):
        cv.dots([(x, y)], 3.6, C["bead"], ink=1.0)
    lx, ly = xf([pts[-1]], ox, 0, 1, 0, mirror)[0]
    cv.stroke([(lx, ly + 2), (lx, ly + 18)], 2.5, 3.0, 4.5, col=C["lining_sh"])  # small tassel


def hand_front(ox, x, y, mirror=False, s=1.0):
    pts = [(x - 10 * s, y - 14 * s), (x + 9 * s, y - 14 * s), (x + 12 * s, y + 10 * s), (x + 6 * s, y + 30 * s, 'c'),
           (x - 4 * s, y + 32 * s), (x - 11 * s, y + 18 * s), (x - 18 * s, y + 4 * s), (x - 13 * s, y - 2 * s)]
    m = P(ox, pts, SK["skin"], SK["skin_sh"], d=7, ink=2.4, mirror=mirror)
    for k in (-3, 2, 7):
        cv.stroke(xf([(x + k * s, y + 14 * s), (x + k * s, y + 28 * s)], ox, 0, 1, 0, mirror), 0.3, 1.0, 0.3,
                  col=SK["skin_dp"], clip=m)


def head_front(ox, oy, s):
    T = lambda pts: xf(pts, ox, oy, s)
    hb = cv.poly(T([(-70, -60), (-60, -118), (0, -146), (60, -118), (70, -60), (74, 30), (60, 80), (-60, 80), (-74, 30)]))
    cv.part(hb, SK["hair_sh"], ink=3.0 * s)
    for sg in (-1, 1):
        e = cv.poly(T([(sg * 54, -20), (sg * 66, -24), (sg * 70, 4), (sg * 60, 24), (sg * 54, 18)]))
        cv.part(e, SK["skin_sh"] if sg > 0 else SK["skin"], ink=2.4 * s)
    face = [(0, -122), (-46, -110), (-58, -64), (-58, -10), (-52, 40), (-42, 82), (-22, 108), (0, 116),
            (22, 108), (42, 82), (52, 40), (58, -10), (58, -64), (46, -110)]
    fm = cv.poly(T(face))
    pr = cv.part(fm, SK["skin"], ink=3.2 * s)
    pr.band(SK["skin_sh"], T([(14, -120), (60, -100), (60, 40), (40, 100), (0, 118), (16, 90), (28, 50), (30, 10),
                              (22, -20), (30, -60)]), soft=2)
    pr.band(SK["skin_sh"], T([(-8, -20), (4, -20), (2, 30), (12, 38), (-4, 40)]), soft=1)
    cv.paint(cv.soften(cv.poly(T([(-50, 40), (0, 56), (50, 40), (40, 96), (0, 118), (-40, 96)])) & fm, 3) & fm,
             SK["stubble"], alpha=0.22)
    pr.rim(SK["rim"], d=3.5 * s, dirv=(1, -0.1), inset=0)
    st = lambda pts, a, b, c, col=INK: cv.stroke(T(pts), a * s, b * s, c * s, col=col)
    for sg in (-1, 1):
        cx = sg * 26
        white = cv.poly(T([(cx - 14, -4), (cx, -12), (cx + 14, -4), (cx, 3)]))
        cv.paint(white, hexc("#efe2cf"))
        cv.paint(cv.ellipse(*T([(cx - 2 * sg, -4)])[0], 5.5 * s, 6 * s) & white, SK["iris"])
        st([(cx - 15 * sg, -3), (cx - 2 * sg, -13), (cx + 15 * sg, -6), (cx + 19 * sg, -9)], 2, 4, 1.5)
        st([(cx - 22 * sg, -24), (cx - 4 * sg, -31), (cx + 18 * sg, -29)], 7, 6, 1.5)
    st([(-4, 0), (-8, 26), (-2, 34)], 0.5, 1.6, 0.4, SK["skin_dp"])
    st([(-12, 36), (0, 40), (12, 36)], 0.8, 2.0, 0.6)
    st([(-20, 60), (0, 58), (20, 61)], 1.0, 3.0, 0.8)
    st([(-10, 70), (10, 70)], 0.4, 1.6, 0.4, SK["lip"])
    # hair cap + fringe
    hm = cv.poly(T([(-74, 52, 'c'), (-64, 20), (-76, -30), (-72, -96), (-40, -138), (0, -150), (40, -138),
                    (72, -96), (76, -30), (66, 20), (76, 52, 'c'), (58, 30), (56, -10, 'c'), (54, -70), (40, -50, 'c'),
                    (30, -76), (14, -54, 'c'), (0, -78), (-14, -52, 'c'), (-28, -76), (-42, -50, 'c'), (-54, -70),
                    (-56, -10, 'c'), (-58, 30)]))
    hp = cv.part(hm, SK["hair"], ink=3.2 * s)
    hp.band(SK["hair_sh"], T([(10, -150), (74, -110), (70, -40), (50, -60), (34, -76), (24, -110)]), soft=1)
    hp.band(SK["hair_hi"], T([(-48, -110), (-10, -136), (-12, -124), (-44, -100)]), soft=1)
    hp.rim(SK["rim"], d=3.5 * s, dirv=(1, -0.3), inset=0)
    for a in (-40, -14, 14, 40):
        cv.stroke(T([(a * 0.6, -136), (a * 0.9, -100), (a, -60)]), 0.4 * s, 1.6 * s, 0.3 * s, clip=hm)


# =====================================================================  FRONT
def front(ox):
    # cloak inside (lining) visible behind the body
    P(ox, [(-104, 246), (104, 246), (134, 420), (150, 600), (156, 712, 'c'), (100, 702), (40, 712), (-40, 712),
           (-100, 702), (-156, 712, 'c'), (-150, 600), (-134, 420)], C["lining_sh"], C["cloak_dp"], d=40, rim=False)
    for sg in (-1, 1):
        chainp(ox, [(sg * 32, 520), (sg * 36, 676), (sg * 38, 740), (sg * 33, 856)], [27, 17, 19, 11], C["hose"], C["hose_sh"], d=14,
               hi=C["hose_hi"])
        P(ox, [(sg * 18, 836), (sg * 50, 836), (sg * 56, 880), (sg * 60, 900, 'c'), (sg * 14, 902, 'c'), (sg * 16, 870)],
          C["leather"], C["leather_sh"], d=10, hi=C["leather_hi"],
          lines=[[(sg * 18, 862), (sg * 52, 864)]])
    # tunic (knee length, fitted body, flared skirt with pleated folds)
    P(ox, [(-30, 222), (30, 222), (96, 246), (90, 300), (78, 380), (72, 430), (86, 520), (104, 648, 'c'), (52, 656),
           (0, 650), (-52, 656), (-104, 648, 'c'), (-86, 520), (-72, 430), (-78, 380), (-90, 300), (-96, 246)],
      C["tunic"], C["tunic_sh"], C["tunic_dp"], d=34, hi=C["tunic_hi"],
      bands=[(C["tunic_sh"], [(-22, 470), (-6, 470), (-14, 652), (-34, 654)]),
             (C["tunic_sh"], [(30, 470), (44, 470), (62, 655), (40, 655)]),
             (C["tunic_sh"], [(-60, 470), (-50, 470), (-70, 652), (-84, 650)])],
      lines=[[(-6, 450), (-10, 560), (-16, 648)], [(40, 450), (48, 560), (54, 650)], [(-50, 450), (-62, 560), (-76, 648)],
             [(-40, 300), (-20, 330)], [(40, 300), (20, 334)]])
    P(ox, [(-20, 222), (20, 222), (10, 250), (0, 262, 'c'), (-10, 250)], C["shirt"], C["shirt_sh"], d=6, rim=False)
    cv.stroke(xf([(0, 248), (0, 290)], ox, 0), 1.2, 1.8, 0.4)
    # belt + purse + paternoster
    P(ox, [(-74, 422), (74, 422), (76, 440), (-76, 440)], C["leather"], C["leather_sh"], d=6, hi=C["leather_hi"])
    P(ox, [(-14, 420), (2, 420), (2, 442), (-14, 442)], C["metal"], hexc("#6b6457"), d=4, ink=2.0)
    P(ox, [(-6, 438), (2, 438), (4, 500, 'c'), (-4, 500, 'c')], C["leather"], C["leather_sh"], d=3, ink=2.0)
    P(ox, [(40, 440), (66, 440), (74, 492, 'c'), (54, 508), (34, 490, 'c')], C["purse"], C["purse_sh"], d=10,
      hi=C["leather_hi"], lines=[[(36, 466), (54, 474), (72, 466)]])
    beads(ox, (-48, 440), n=10, step=11, sway=-0.4)
    # cloak front panels over the shoulders; opening edges turned to show lining
    for sg in (-1, 1):
        P(ox, [(sg * 30, 230), (sg * 70, 238), (sg * 110, 252, 'c'), (sg * 138, 300), (sg * 150, 400), (sg * 158, 560),
               (sg * 166, 712, 'c'), (sg * 136, 706), (sg * 128, 600), (sg * 124, 470), (sg * 102, 400), (sg * 82, 322),
               (sg * 60, 268)], C["cloak"], C["cloak_sh"], C["cloak_dp"], d=30, hi=C["cloak_hi"],
          bands=[(C["cloak_sh"], [(sg * 140, 420), (sg * 150, 420), (sg * 156, 706), (sg * 144, 706)])],
          lines=[[(sg * 120, 300), (sg * 134, 460), (sg * 146, 700)]])
        P(ox, [(sg * 60, 268), (sg * 82, 322), (sg * 102, 400), (sg * 110, 406), (sg * 90, 320), (sg * 66, 264)],
          C["lining"], C["lining_sh"], d=4, rim=False)
        chainp(ox, [(sg * 90, 262), (sg * 104, 330), (sg * 110, 400), (sg * 114, 520)], [26, 23, 19, 15], C["tunic"], C["tunic_sh"], d=14, hi=C["tunic_hi"])
        cv.stroke(xf([(sg * 98, 392), (sg * 120, 404)], ox, 0), 0.4, 1.6, 0.3)
        hand_front(ox, sg * 114, 540, mirror=False)
    # hood thrown back: thick cowl round the neck
    P(ox, [(-34, 212), (-72, 224), (-104, 248), (-88, 274), (-50, 262), (0, 270), (50, 262), (88, 274), (104, 248),
           (72, 224), (34, 212)], C["cloak"], C["cloak_sh"], C["cloak_dp"], d=12, hi=C["cloak_hi"],
      lines=[[(-60, 246), (-30, 254)], [(60, 246), (30, 254)]])
    P(ox, [(-22, 196), (22, 196), (24, 224), (-24, 224)], SK["skin_sh"], SK["skin_dp"], d=6)
    head_front(ox, 154, 0.46)


# =====================================================================  3/4 (facing left)
def threeq(ox):
    P(ox, [(-80, 250), (96, 246), (132, 420), (146, 600), (150, 712, 'c'), (80, 702), (0, 712), (-70, 706),
           (-120, 712, 'c'), (-112, 560), (-100, 420)], C["lining_sh"], C["cloak_dp"], d=40, rim=False)
    chainp(ox, [(28, 520), (30, 676), (34, 740), (26, 856)], [25, 16, 18, 11], C["hose_sh"], C["hose_sh"], d=14)   # far leg
    P(ox, [(12, 838), (40, 838), (38, 880), (30, 900, 'c'), (-10, 902, 'c'), (-4, 880)], C["leather_sh"], C["leather_sh"], d=10)
    chainp(ox, [(-22, 520), (-34, 676), (-36, 740), (-30, 856)], [27, 17, 19, 12], C["hose"], C["hose_sh"], d=14, hi=C["hose_hi"])
    P(ox, [(-18, 838), (-48, 838), (-52, 878), (-80, 900, 'c'), (-18, 904, 'c'), (-12, 870)], C["leather"],
      C["leather_sh"], d=10, hi=C["leather_hi"], lines=[[(-20, 864), (-56, 866)]])
    P(ox, [(-44, 224), (12, 220), (84, 246), (84, 300), (72, 380), (64, 430), (80, 520), (98, 648, 'c'), (40, 656),
           (-20, 650), (-70, 656), (-94, 646, 'c'), (-80, 520), (-62, 430), (-70, 380), (-80, 300), (-84, 250)],
      C["tunic"], C["tunic_sh"], C["tunic_dp"], d=40, hi=C["tunic_hi"],
      bands=[(C["tunic_sh"], [(-30, 470), (-14, 470), (-20, 652), (-40, 654)]),
             (C["tunic_sh"], [(24, 470), (40, 470), (54, 655), (32, 655)])],
      lines=[[(-14, 450), (-18, 560), (-22, 648)], [(34, 450), (40, 560), (46, 650)], [(-56, 450), (-66, 560), (-78, 648)]])
    P(ox, [(-36, 222), (2, 220), (-6, 246), (-18, 258, 'c'), (-28, 246)], C["shirt"], C["shirt_sh"], d=6, rim=False)
    P(ox, [(-64, 422), (66, 424), (68, 442), (-66, 440)], C["leather"], C["leather_sh"], d=6, hi=C["leather_hi"])
    P(ox, [(-36, 420), (-22, 420), (-22, 442), (-36, 442)], C["metal"], hexc("#6b6457"), d=4, ink=2.0)
    P(ox, [(30, 440), (56, 440), (62, 492, 'c'), (44, 508), (26, 490, 'c')], C["purse"], C["purse_sh"], d=10,
      hi=C["leather_hi"], lines=[[(26, 466), (44, 474), (62, 466)]])
    beads(ox, (-52, 440), n=10, step=11, sway=-0.5)
    # far arm (screen left) partly behind
    P(ox, [(-50, 232), (-84, 244, 'c'), (-104, 300), (-112, 420), (-120, 560), (-130, 712, 'c'), (-104, 706),
           (-96, 560), (-90, 420), (-74, 330), (-58, 272)], C["cloak"], C["cloak_sh"], C["cloak_dp"], d=24,
      hi=C["cloak_hi"])
    chainp(ox, [(-70, 262), (-84, 330), (-92, 400), (-98, 520)], [22, 20, 17, 14], C["tunic"], C["tunic_sh"], d=12, hi=C["tunic_hi"])
    hand_front(ox, -100, 540, s=0.92)
    # near cloak panel (screen right) with strong folds
    P(ox, [(10, 222), (60, 232), (104, 252, 'c'), (130, 300), (144, 400), (154, 560), (160, 712, 'c'), (124, 706),
           (114, 600), (110, 470), (84, 400), (62, 322), (36, 264)], C["cloak"], C["cloak_sh"], C["cloak_dp"], d=34,
      hi=C["cloak_hi"], bands=[(C["cloak_sh"], [(124, 420), (136, 420), (144, 706), (132, 706)])],
      lines=[[(110, 300), (122, 460), (136, 700)], [(84, 330), (98, 470), (110, 640)]])
    P(ox, [(36, 264), (62, 322), (84, 400), (92, 404), (70, 318), (44, 260)], C["lining"], C["lining_sh"], d=4, rim=False)
    chainp(ox, [(80, 262), (96, 330), (104, 400), (110, 520)], [27, 24, 20, 16], C["tunic"], C["tunic_sh"], d=12, hi=C["tunic_hi"])
    hand_front(ox, 110, 540, s=1.05)
    P(ox, [(-50, 214), (-80, 236), (-64, 262), (-20, 266), (40, 262), (90, 272), (108, 246), (70, 222), (20, 208)],
      C["cloak"], C["cloak_sh"], C["cloak_dp"], d=12, hi=C["cloak_hi"], lines=[[(40, 246), (10, 254)]])
    h = Head(cv, ox + 2, 154, 0.46, SK, "neutral")
    hair(h, "back")
    h.neck([(-30, 84), (40, 66), (50, 120), (56, 150), (-40, 156), (-36, 128)])
    h.draw_face()
    hair(h, "front")


# =====================================================================  SIDE (facing left)
def side(ox):
    # cloak back hanging from the shoulders, hood bunched at the nape
    P(ox, [(10, 214), (40, 226), (64, 262), (76, 380), (86, 540), (98, 712, 'c'), (40, 712), (20, 600), (16, 420),
           (6, 300)], C["cloak"], C["cloak_sh"], C["cloak_dp"], d=30, hi=C["cloak_hi"],
      lines=[[(50, 300), (62, 480), (76, 700)]])
    chainp(ox, [(10, 520), (24, 676), (34, 740), (26, 856)], [25, 17, 20, 11], C["hose_sh"], C["hose_sh"], d=14)   # back leg
    P(ox, [(12, 838), (40, 840), (42, 900, 'c'), (-24, 902, 'c'), (-14, 878), (6, 870)], C["leather_sh"], C["leather_sh"], d=10)
    chainp(ox, [(-6, 520), (-16, 676), (-6, 740), (-14, 856)], [27, 17, 20, 12], C["hose"], C["hose_sh"], d=14, hi=C["hose_hi"])
    P(ox, [(-2, 838), (16, 840), (20, 900, 'c'), (-50, 902, 'c'), (-40, 880), (-18, 870)], C["leather"],
      C["leather_sh"], d=10, hi=C["leather_hi"], lines=[[(-30, 878), (12, 870)]])
    P(ox, [(-24, 222), (18, 220), (44, 250), (46, 330), (38, 430), (46, 520), (64, 648, 'c'), (0, 656), (-58, 648, 'c'),
           (-46, 520), (-40, 430), (-48, 330), (-44, 270)], C["tunic"], C["tunic_sh"], C["tunic_dp"], d=34,
      hi=C["tunic_hi"], lines=[[(-10, 450), (-18, 560), (-26, 648)], [(20, 450), (30, 560), (36, 648)]])
    P(ox, [(-42, 422), (40, 424), (42, 442), (-44, 440)], C["leather"], C["leather_sh"], d=6, hi=C["leather_hi"])
    P(ox, [(-30, 440), (-8, 440), (-4, 492, 'c'), (-20, 506), (-36, 490, 'c')], C["purse"], C["purse_sh"], d=10,
      hi=C["leather_hi"])
    chainp(ox, [(6, 250), (2, 390), (-8, 520)], [26, 21, 16], C["tunic"], C["tunic_sh"], d=14, hi=C["tunic_hi"])
    hand_front(ox, -8, 540, s=0.95)
    P(ox, [(-20, 212), (20, 204), (56, 222), (70, 262), (46, 272), (14, 252), (-18, 240)], C["cloak"],
      C["cloak_sh"], C["cloak_dp"], d=12, hi=C["cloak_hi"])
    # profile head
    T = lambda pts: xf(pts, ox, 154, 0.46)
    hb = cv.poly(T([(-50, -100), (-10, -146), (50, -136), (86, -90), (96, -30), (90, 40), (78, 80), (30, 40)]))
    cv.part(hb, SK["hair_sh"], ink=3.0 * 0.46)
    fm = cv.poly(T([(0, -130), (-44, -112), (-58, -70), (-62, -34), (-58, -18), (-72, 20, 'c'), (-82, 30, 'c'),
                    (-64, 38, 'c'), (-62, 50), (-66, 58), (-60, 66), (-64, 74), (-56, 84, 'c'), (-58, 100),
                    (-46, 114, 'c'), (10, 110), (40, 96, 'c'), (60, 120), (64, 180), (-20, 180), (-28, 130), (30, 60)]))
    pr = cv.part(fm, SK["skin"], ink=3.2 * 0.46)
    pr.band(SK["skin_sh"], T([(20, -120), (70, -60), (70, 200), (-30, 200), (-30, 118), (20, 100), (30, 40), (10, 0)]), soft=2)
    pr.rim(SK["rim"], d=3, dirv=(1, -0.1), inset=0)
    s = 0.46
    cv.stroke(T([(-50, -6), (-38, -12), (-28, -8)]), 2 * s, 4 * s, 1 * s)
    cv.paint(cv.ellipse(*T([(-44, -6)])[0], 2.5, 3) & fm, SK["iris"])
    cv.stroke(T([(-58, -30), (-40, -34), (-24, -30)]), 6 * s, 6 * s, 1.5 * s)
    cv.stroke(T([(-64, 58), (-48, 60)]), 1 * s, 2.6 * s, 0.6 * s)
    em = cv.poly(T([(6, -20), (22, -26), (30, -6), (26, 18), (10, 24)]))
    cv.part(em, SK["skin"], ink=2.4 * s).auto(SK["skin_sh"], d=4)
    hm = cv.poly(T([(-60, -50, 'c'), (-62, -96), (-30, -138), (20, -146), (70, -122), (96, -70), (98, -20),
                    (90, 40, 'c'), (70, 10), (50, 50, 'c'), (40, -10), (28, -50), (14, -40, 'c'), (2, -70), (-20, -50, 'c'),
                    (-30, -76), (-46, -54, 'c')]))
    hp = cv.part(hm, SK["hair"], ink=3.2 * s)
    hp.band(SK["hair_sh"], T([(40, -150), (100, -80), (98, 50), (60, 30), (40, -40)]), soft=1)
    hp.band(SK["hair_hi"], T([(-48, -100), (-10, -136), (-12, -124), (-44, -88)]), soft=1)
    hp.rim(SK["rim"], d=3, dirv=(1, -0.3), inset=0)


# =====================================================================  BACK
def back(ox):
    for sg in (-1, 1):
        chainp(ox, [(sg * 32, 520), (sg * 36, 676), (sg * 38, 740), (sg * 33, 856)], [27, 17, 19, 11], C["hose"], C["hose_sh"], d=14,
               hi=C["hose_hi"])
        P(ox, [(sg * 16, 836), (sg * 50, 836), (sg * 56, 880), (sg * 58, 902, 'c'), (sg * 12, 900, 'c'), (sg * 14, 870)],
          C["leather"], C["leather_sh"], d=10, hi=C["leather_hi"])
        chainp(ox, [(sg * 112, 380), (sg * 118, 520)], [20, 15], C["tunic"], C["tunic_sh"], d=12, hi=C["tunic_hi"])
        hand_front(ox, sg * 118, 540, mirror=False)
    P(ox, [(-86, 600), (86, 600), (104, 648, 'c'), (0, 652), (-104, 648, 'c')], C["tunic"], C["tunic_sh"], d=20,
      hi=C["tunic_hi"])
    # cloak back: one broad mass with deep vertical folds
    P(ox, [(-34, 222), (34, 222), (104, 248, 'c'), (136, 300), (148, 420), (156, 560), (164, 712, 'c'), (110, 704),
           (60, 716), (0, 706), (-60, 716), (-110, 704), (-164, 712, 'c'), (-156, 560), (-148, 420), (-136, 300),
           (-104, 248, 'c')], C["cloak"], C["cloak_sh"], C["cloak_dp"], d=34, hi=C["cloak_hi"],
      bands=[(C["cloak_sh"], [(-50, 420), (-34, 420), (-50, 712), (-74, 712)]),
             (C["cloak_sh"], [(30, 420), (46, 420), (70, 712), (48, 712)]),
             (C["cloak_sh"], [(100, 420), (112, 420), (130, 712), (112, 712)])],
      lines=[[(-40, 360), (-48, 540), (-62, 712)], [(36, 360), (46, 540), (58, 712)], [(-110, 360), (-120, 540), (-130, 712)],
             [(104, 360), (114, 540), (122, 712)]])
    # hood lying on the back (pointed cappuccio)
    P(ox, [(-62, 214), (62, 214), (80, 250), (50, 330), (14, 394, 'c'), (-14, 394, 'c'), (-50, 330), (-80, 250)],
      C["cloak"], C["cloak_sh"], C["cloak_dp"], d=18, hi=C["cloak_hi"],
      lines=[[(-40, 250), (-20, 320), (0, 384)], [(40, 250), (24, 310)]])
    T = lambda pts: xf(pts, ox, 154, 0.46)
    hm = cv.poly(T([(-70, -60), (-60, -118), (0, -148), (60, -118), (70, -60), (74, 30), (66, 96, 'c'), (40, 80),
                    (20, 108, 'c'), (0, 86), (-20, 108, 'c'), (-40, 80), (-66, 96, 'c'), (-74, 30)]))
    hp = cv.part(hm, SK["hair"], ink=3.2 * 0.46)
    hp.band(SK["hair_sh"], T([(0, -150), (76, -100), (74, 100), (10, 100)]), soft=1)
    hp.band(SK["hair_hi"], T([(-50, -110), (-10, -138), (-12, -126), (-46, -98)]), soft=1)
    hp.rim(SK["rim"], d=3, dirv=(1, -0.3), inset=0)
    for a in (-50, -20, 10, 40):
        cv.stroke(T([(a * 0.5, -140), (a * 0.9, -40), (a, 90)]), 0.4 * 0.46, 1.6 * 0.46, 0.3 * 0.46, clip=hm)


front(250)
threeq(750)
side(1250)
back(1750)
cv.texture()
im = cv.image()
sheet = Image.new("RGBA", im.size, (226, 214, 190, 255))
d = ImageDraw.Draw(sheet)
for y in range(0, 1000, 4):
    pass
d.line([(40, 902), (1960, 902)], fill=(120, 100, 80, 255), width=2)
for x0 in (40, 1960):
    d.line([(x0, 100), (x0, 902)], fill=(150, 120, 90, 255), width=1)
d.line([(30, 100), (50, 100)], fill=(150, 120, 90, 255), width=2)
sheet.alpha_composite(im)
try:
    f = ImageFont.truetype("C:/Projects/Personal/Games/mercy/godot/assets/fonts/AlegreyaSC-Bold.ttf", 30)
    f2 = ImageFont.truetype("C:/Projects/Personal/Games/mercy/godot/assets/fonts/Alegreya-Variable.ttf", 20)
except Exception:
    f = f2 = None
d = ImageDraw.Draw(sheet)
for x, t in ((250, "Front"), (750, "Three-quarter"), (1250, "Side"), (1750, "Back")):
    d.text((x, 950), t, fill=(60, 40, 30, 255), font=f, anchor="mm")
d.text((60, 30), "ELIAS - turnaround concept (Monteriggioni, 10 March 1300)  -  1.72 m", fill=(60, 40, 30, 255), font=f)
d.text((60, 70), "woad-blue hooded wool cloak (hood down), madder-russet wool tunic, linen shirt, wool hose, leather ankle shoes,"
       " belt with purse + paternoster cord. No sword yet.", fill=(80, 60, 45, 255), font=f2)
d.text((22, 90), "1.72m", fill=(120, 90, 60, 255), font=f2)
sheet.convert("RGB").save(sys.argv[1])
print("saved", sys.argv[1])
