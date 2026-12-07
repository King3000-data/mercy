"""people.py - shared hand-drawn anatomy for MERCY's illustrated cast (all faces 3/4 to screen-left).

Head local space: origin between the eyes at lid level, +y down, 1 unit = 1 px at scale 1.
Head is ~235 units crown-to-chin. Hands have their own local space (see fist / hooked_hand).
"""
from __future__ import annotations

import math

import numpy as np

from inkdraw import Canvas, xf, hexc, INK, derive

# ------------------------------------------------------------------ expressions
EXPR = {
    #            brow_in  lift  open  look(x,y)   mouth
    "neutral": dict(bi=3, bl=0, eo=0.82, lx=-3, ly=0, mouth="set"),
    "resolve": dict(bi=8, bl=-1, eo=0.66, lx=-4, ly=0, mouth="clench"),
    "anger": dict(bi=13, bl=-2, eo=0.95, lx=-4, ly=0, mouth="snarl"),
    "grief": dict(bi=-9, bl=2, eo=0.55, lx=-2, ly=4, mouth="down"),
    "fear": dict(bi=-7, bl=7, eo=1.12, lx=-1, ly=-1, mouth="gasp"),
    "prayer": dict(bi=-3, bl=0, eo=0.0, lx=0, ly=3, mouth="soft"),
}
TALK = {"set": "talk", "clench": "talk_hard", "snarl": "shout", "down": "talk_sad", "gasp": "gasp_wide",
        "soft": "talk"}


def pal(skin="#d9a47e", skin_sh="#a76f5c", skin_dp="#73443f", skin_hi="#f2c9a2", rim="#ff9a45",
        lip="#a2524a", hair="#231a1e", hair_sh="#120c10", hair_hi="#4d4660", iris="#4a3524", stubble=None):
    d = dict(skin=hexc(skin), skin_sh=hexc(skin_sh), skin_dp=hexc(skin_dp), skin_hi=hexc(skin_hi), rim=hexc(rim),
             lip=hexc(lip), hair=hexc(hair), hair_sh=hexc(hair_sh), hair_hi=hexc(hair_hi), iris=hexc(iris))
    d["stubble"] = hexc(stubble) if stubble else None
    return d


def _ss(e0, e1, x):
    t = min(1.0, max(0.0, (x - e0) / (e1 - e0)))
    return t * t * (3 - 2 * t)


def _bump(x, c, w):
    return math.exp(-((x - c) / w) ** 2)


# Per-character construction ("build"). Every value is a deviation from the base 3/4 head, so each cast member gets
# their own skull, nose, eyes, brows and mouth rather than a re-coloured template.
BUILD0: dict = dict(
    fw=1.0,          # face width
    crown=1.0,       # cranium height above the brow
    mid=1.0,         # brow-to-mouth length
    chin=1.0,        # mouth-to-chin length
    jaw_w=1.0,       # jaw width relative to the cheekbones (<1 tapers, >1 square / heavy)
    brow_ridge=0.0,  # profile bulge above the eye
    nose="straight", # straight | aquiline | broken | broad | button
    nose_p=0.0,      # extra projection
    eye_s=1.0, eye_tilt=0.0, lid=0.0, eye_round=0.0, iris_s=1.0,
    brow_w=1.0, brow_y=0.0, brow_arch=0.0, brow_len=1.0, brow_bushy=0, brow_col=None,
    mouth_w=1.0, lip=1.0, corners=0.0,  # corners>0 = turned down
    cheek_hollow=0.0, cheekbone=0.0, temple=0.0,
    bags=0.0, scar=None, gap_tooth=False, freckles=0,
)

NOSES = {   # replaces the bridge->nostril run of the profile contour
    "straight": [(-64, -6), (-70, 14), (-75, 28, 'c'), (-65, 36, 'c'), (-61, 44)],
    "aquiline": [(-66, -8), (-74, 4), (-77, 18), (-77, 31, 'c'), (-67, 38, 'c'), (-61, 44)],
    "broken":   [(-64, -6), (-72, 6), (-68, 15), (-76, 28, 'c'), (-66, 37, 'c'), (-61, 44)],
    "broad":    [(-64, -6), (-69, 12), (-77, 25, 'c'), (-75, 36, 'c'), (-62, 42)],
    "button":   [(-63, -4), (-66, 12), (-72, 24, 'c'), (-67, 32, 'c'), (-61, 40)],
}


class Head:
    """Draws one head. ox,oy = canvas position of the head origin, s = scale, build = construction overrides."""

    def __init__(self, cv: Canvas, ox, oy, s, p, ex, talk=False, blink=False, jaw=1.0, age=0.0, rot=0.0, build=None):
        self.cv, self.ox, self.oy, self.s, self.p = cv, ox, oy, s, p
        self.e = dict(EXPR[ex])
        self.ex = ex
        if blink:
            self.e["eo"] = 0.0
        if talk:
            self.e["mouth"] = TALK[self.e["mouth"]]
        self.jaw, self.age, self.rot = jaw, age, rot
        self.b = dict(BUILD0)
        self._mx = False
        if build:
            self.b.update(build)

    def warp(self, x, y):
        b = self.b
        if self._mx:     # mouth construction: width and corner set
            r = min(1.0, abs(x + 36) / 26.0)
            x = -36 + (x + 36) * b["mouth_w"]
            y += b["corners"] * 5 * r * r
        x0, y0 = x, y
        if y0 < -30:
            y = -30 + (y0 + 30) * b["crown"]
        elif y0 > 58:
            y = -6 + 64 * b["mid"] + (y0 - 58) * b["chin"]
        elif y0 > -6:
            y = -6 + (y0 + 6) * b["mid"]
        t = _ss(10, 105, y0)
        x = -10 + (x0 + 10) * b["fw"] * (1 + (b["jaw_w"] - 1) * t)
        if x0 < -56:
            x -= b["brow_ridge"] * 7 * _bump(y0, -24, 12)
        if x0 < -40:
            x -= b["nose_p"] * 7 * _ss(-8, 14, y0) * (1 - _ss(30, 44, y0)) * _ss(-40, -66, x0)
        return x, y

    def T(self, pts):
        w = []
        for p in pts:
            x, y = self.warp(p[0], p[1])
            w.append((x, y, p[2]) if len(p) > 2 else (x, y))
        return xf(w, self.ox, self.oy, self.s, self.rot)

    def poly(self, pts):
        return self.cv.poly(self.T(pts))

    def stroke(self, pts, w0, w1=None, w2=None, col=INK, clip=None, alpha=1.0):
        s = self.s
        return self.cv.stroke(self.T(pts), w0 * s, None if w1 is None else w1 * s, None if w2 is None else w2 * s,
                              col=col, clip=clip, alpha=alpha)

    # -------------------------------------------------------------- pieces
    def face_pts(self):
        j = self.jaw
        head = [(-6, -118), (-42, -106), (-60, -80), (-64, -40), (-62, -22)]
        tail = [(-64, 53), (-60, 60, 'c'), (-63, 67), (-57, 79, 'c'), (-61, 96),
                (-50 * j, 113, 'c'), (-10, 116), (34 * j, 96, 'c'), (48, 52), (56, -6), (52, -62), (30, -102)]
        ch = self.b["cheek_hollow"]
        if ch > 0.3:   # the near cheek contour dips under the cheekbone, the cheekbone itself juts
            tail[8] = (48 - 10 * ch, 58)
            tail[9] = (58 + 3 * ch, 2)
        return head + NOSES[self.b["nose"]] + tail

    def neck(self, pts=None):
        p = self.p
        pts = pts or [(-34, 84), (40, 66), (52, 120), (58, 168), (-46, 172), (-40, 128)]
        m = self.poly(pts)
        pr = self.cv.part(m, p["skin_sh"], ink=3.2 * self.s)
        pr.band(p["skin_dp"], self.T([(-40, 100), (44, 86), (52, 128), (-44, 138)]), soft=3)
        pr.rim(p["rim"], d=4 * self.s, dirv=(1, -0.1), inset=0)
        # sterno-mastoid / throat line
        self.stroke([(28, 96), (12, 130), (-4, 160)], 1.2, 2.0, 0.3, clip=m)
        return m

    def ear(self):
        p = self.p
        m = self.poly([(34, -22), (50, -28), (60, -12), (58, 12), (48, 30), (36, 26)])
        pr = self.cv.part(m, p["skin"], ink=2.6 * self.s, mat=2)
        hi_, b_, sh_, dp_ = derive(p["skin"], p["skin_sh"])
        pr.auto(p["skin_sh"], d=7 * self.s, dirv=(-1, -0.2), ramp=(b_, b_, sh_, dp_))
        pr.rim(p["rim"], d=3 * self.s, dirv=(1, -0.3), inset=0)
        self.stroke([(52, -14), (54, 4), (46, 20)], 1.6, 1.8, 0.4, clip=m)
        self.stroke([(42, -6), (46, 6), (42, 14)], 1.2, 1.4, 0.4, clip=m)

    def face(self):
        p, e, s = self.p, self.e, self.s
        fm = self.poly(self.face_pts())
        self.fm = fm
        pr = self.cv.part(fm, p["skin"], ink=3.4 * s, mat=2)
        # light planes: forehead/cheek/nose ridge lighter
        pr.band(p["skin_hi"], self.T([(-56, -96), (-10, -112), (8, -80), (-20, -50), (-44, -44), (-60, -56)]), soft=4)
        pr.band(p["skin_hi"], self.T([(-64, -2), (-40, -8), (-30, 14), (-52, 24), (-66, 18)]), soft=3)
        # main cel shadow: near side of face (away from the key), cheekbone terminator
        pr.band(p["skin_sh"], self.T([(10, -114), (60, -100), (62, 40), (40, 100), (-12, 120), (-30, 118), (-14, 100),
                                      (12, 74), (22, 40), (26, 14), (18, -4), (30, -24), (20, -60), (6, -88)]), soft=2)
        # eye sockets
        pr.band(p["skin_sh"], self.T([(-22, -26), (34, -34), (40, -14), (30, -2), (4, 2), (-16, -6)]), soft=2)
        pr.band(p["skin_sh"], self.T([(-58, -26), (-34, -26), (-30, -6), (-50, -2), (-60, -10)]), soft=2)
        # nose shadow (near side of the bridge) + under-nose
        pr.band(p["skin_sh"], self.T([(-34, -12), (-26, -4), (-38, 24), (-46, 34), (-56, 38), (-48, 22)]), soft=1)
        pr.band(p["skin_dp"], self.T([(-64, 37), (-48, 37), (-40, 41), (-56, 44)]), soft=1)
        # under lip + chin form
        pr.band(p["skin_sh"], self.T([(-58, 70), (-30, 70), (-24, 78), (-50, 82)]), soft=2)
        # deep shadow: under jaw / behind cheek
        pr.band(p["skin_dp"], self.T([(30, 30), (58, 20), (52, 70), (34, 100), (10, 114), (24, 84)]), soft=2)
        b = self.b
        if b["cheekbone"] > 0:      # lit cheekbone shelf: a painted highlight plane with a hard lower edge
            pr.band(p["skin_hi"], self.T([(-30, -2), (0, 2), (24, 8), (30, 16), (6, 16), (-24, 12)]), soft=1)
        if b["cheek_hollow"] > 0:   # hollow under the cheekbone (gaunt / starved)
            c = tuple(a * (1 - 0.6 * b["cheek_hollow"]) + bb * 0.6 * b["cheek_hollow"]
                      for a, bb in zip(p["skin"], p["skin_dp"]))
            pr.band(c, self.T([(2, 22), (34, 18), (44, 34), (36, 64), (16, 70), (4, 50)]), soft=3)
            self.stroke([(30, 18), (18, 40), (14, 66)], 0.3, 1.8 * b["cheek_hollow"], 0.3, col=p["skin_dp"], clip=fm)
        if b["temple"] > 0:
            pr.band(p["skin_sh"], self.T([(30, -84), (52, -70), (54, -28), (40, -32), (36, -60)]), soft=3)
        a = self.age
        if a > 0:
            # forehead furrows (broken, not ruled lines), crow's feet, naso-labial fold, marionette lines
            for k, y in enumerate((-58, -70, -82)[:1 + int(a * 2.4)]):
                self.stroke([(-50, y + 3), (-30, y - 1), (-12, y + 1)], 0.3, 1.3 * a, 0.2, col=p["skin_sh"], clip=fm)
                self.stroke([(-2, y), (16, y - 3), (32, y - 1)], 0.3, 1.1 * a, 0.2, col=p["skin_sh"], clip=fm)
            self.stroke([(-42, 30), (-32, 48), (-26, 66)], 0.6, 2.0 * a, 0.3, col=p["skin_dp"], clip=fm)
            for dy in (-6, 2, 9)[:1 + int(a * 2.5)]:
                self.stroke([(36, -8 + dy * 0.4), (46, -10 + dy), (52, -12 + dy * 1.4)], 0.3, 1.2 * a, 0.2,
                            col=p["skin_dp"], clip=fm)
            if a > 0.5:
                self.stroke([(-14, 66), (-12, 80), (-16, 92)], 0.3, 1.4 * a, 0.2, col=p["skin_dp"], clip=fm)
                self.stroke([(26, 82), (18, 100), (6, 110)], 0.3, 1.6 * a, 0.2, col=p["skin_sh"], clip=fm)  # jowl
        if b["bags"] > 0:
            self.stroke([(-8, 10), (8, 16), (26, 12)], 0.3, 1.5 * b["bags"], 0.3, col=p["skin_dp"], clip=fm)
            self.stroke([(-50, 6), (-40, 9)], 0.3, 1.0 * b["bags"], 0.3, col=p["skin_dp"], clip=fm)
        if b["freckles"]:
            rng = np.random.default_rng(11)
            for _ in range(b["freckles"]):
                x, y = rng.uniform(-60, 20), rng.uniform(4, 26)
                e = self.cv.ellipse(*self.T([(x, y)])[0], 1.3 * self.s, 1.1 * self.s) & fm
                self.cv.paint(e, p["skin_sh"], alpha=0.7)
        if p["stubble"] is not None:
            st = self.poly([(-62, 44), (-40, 46), (-8, 60), (20, 46), (44, 40), (40, 96), (-10, 118), (-52, 112), (-62, 88)]) & fm
            st = self.cv.soften(st, 4) & fm
            self.cv.paint(st, p["stubble"], alpha=0.22)
            rng = np.random.default_rng(5)     # stippled, not a smear
            for _ in range(140):
                x, y = rng.uniform(-60, 40), rng.uniform(46, 112)
                e = self.cv.ellipse(*self.T([(x, y)])[0], 0.8 * self.s, 0.8 * self.s) & st
                self.cv.paint(e, p["stubble"], alpha=0.55)
        pr.rim(p["rim"], d=4.5 * s, dirv=(1, -0.15), inset=0)
        # jaw / cheekbone accent lines
        self.stroke([(22, 46), (24, 70), (10, 96)], 0.4, 1.6, 0.3, col=INK, clip=fm)
        self.stroke([(-14, 8), (4, 18), (18, 22)], 0.3, 1.2, 0.2, col=p["skin_dp"], clip=fm)

    def nose(self):
        p, n = self.p, self.b["nose"]
        fm = self.fm
        dp, sh, hi = p["skin_dp"], p["skin_sh"], p["skin_hi"]
        if n == "aquiline":      # high bony bridge, long tip that droops over a narrow wing
            self.stroke([(-34, -10), (-42, 2), (-48, 16), (-54, 28)], 0.4, 1.6, 0.6, col=dp, clip=fm)
            self.stroke([(-60, 34), (-52, 39), (-45, 35)], 0.8, 2.0, 0.5, clip=fm)
            self.stroke([(-48, 26), (-40, 32), (-44, 39)], 0.3, 1.4, 0.3, col=dp, clip=fm)
            self.stroke([(-58, 2), (-60, 14)], 0.4, 2.2, 0.4, col=hi, clip=fm)
        elif n == "broken":      # a kink in the bridge, the tip pushed a little off line
            self.stroke([(-32, -10), (-42, 4), (-40, 10), (-50, 24)], 0.4, 1.8, 0.6, col=dp, clip=fm)
            self.stroke([(-60, 34), (-52, 38), (-44, 34)], 0.9, 2.4, 0.6, clip=fm)
            self.stroke([(-46, 24), (-36, 30), (-40, 38)], 0.4, 1.6, 0.3, col=dp, clip=fm)
            self.stroke([(-62, 6), (-60, 10)], 1.0, 1.6, 0.6, col=hi, clip=fm)
        elif n == "broad":       # fleshy bulb, wide flared wing
            self.stroke([(-34, -10), (-40, 8), (-46, 20)], 0.4, 1.4, 0.6, col=dp, clip=fm)
            self.stroke([(-62, 32), (-54, 38), (-44, 36)], 1.0, 2.6, 0.6, clip=fm)
            self.stroke([(-50, 20), (-34, 26), (-32, 36), (-42, 42)], 0.4, 2.0, 0.4, col=dp, clip=fm)
            e = self.cv.ellipse(*self.T([(-66, 24)])[0], 3.2 * self.s, 2.6 * self.s) & fm
            self.cv.paint(e, hi)
        elif n == "button":      # short, soft, slightly upturned
            self.stroke([(-36, 4), (-44, 18)], 0.3, 1.0, 0.4, col=sh, clip=fm)
            self.stroke([(-60, 30), (-54, 33), (-48, 30)], 0.6, 1.6, 0.4, clip=fm)
            self.stroke([(-50, 22), (-44, 26), (-46, 32)], 0.3, 1.0, 0.3, col=dp, clip=fm)
            e = self.cv.ellipse(*self.T([(-64, 22)])[0], 2.4 * self.s, 2.0 * self.s) & fm
            self.cv.paint(e, hi)
        else:
            self.stroke([(-32, -10), (-40, 8), (-50, 22)], 0.4, 1.4, 0.6, col=dp, clip=fm)
            self.stroke([(-60, 33), (-52, 37), (-44, 33)], 0.8, 2.2, 0.6, clip=fm)
            self.stroke([(-48, 24), (-40, 30), (-43, 37)], 0.3, 1.3, 0.3, col=dp, clip=fm)
            self.stroke([(-62, 30), (-60, 34)], 1.6, 1.6, 0.8, clip=fm)

    def _brow(self, pts_in, near=True, w=7.5):
        e, b = self.e, self.b
        out = []
        n = len(pts_in)
        for i, (x, y) in enumerate(pts_in):
            f = 1.0 - i / (n - 1)
            arch = b["brow_arch"] * 7 * math.sin(math.pi * i / (n - 1))
            out.append((x, y + e["bi"] * f - e["bl"] + b["brow_y"] - arch))
        return out

    def _eye_xf(self, pts, c, outer_sign):
        b = self.b
        cx, cy = c
        res = []
        for p in pts:
            x, y = p[0], p[1]
            x = cx + (x - cx) * b["eye_s"]
            y = cy + (y - cy) * b["eye_s"]
            y -= b["eye_tilt"] * 5 * (x - cx) * outer_sign / 22.0
            res.append((x, y))
        return res

    def eyes(self):
        p, e, b = self.p, self.e, self.b
        eo = e["eo"]
        cv = self.cv
        for (ic, oc, top, low, irx, iry, irr, scl, sg) in (
                ((-8, -4), (31, -10), [(0, -15), (16, -17)], [(14, 3)], 10, -6, 7.2, 1.0, 1),
                ((-33, -5), (-57, -9), [(-41, -13), (-51, -14)], [(-45, -1)], -44, -6, 5.2, 0.7, -1)):
            c = ((ic[0] + oc[0]) * 0.5, (ic[1] + oc[1]) * 0.5)
            mid_y = c[1] + 1
            ro = 1 + 0.45 * b["eye_round"]
            hood = b["lid"]
            top_o = [(x, mid_y + (y - mid_y) * ro * eo * (1 - 0.35 * hood)) for (x, y) in top]
            low_o = [(x, mid_y + (y - mid_y) * (1 + 0.6 * b["eye_round"])) for (x, y) in low]
            ic2, oc2 = self._eye_xf([ic, oc], c, sg)
            top_o = self._eye_xf(top_o, c, sg)
            low_o = self._eye_xf(low_o, c, sg)
            up = [ic2] + top_o + [oc2]
            lo = [oc2] + low_o + [ic2]
            if eo > 0.08:
                white = cv.poly(self.T(up + lo[1:-1]))
                cv.paint(white, hexc("#efe2cf"))
                cv.paint(white & cv.shift(white, 0, -4 * self.s), hexc("#c9b2a0"))  # lid shadow on the ball
                ir = irr * b["iris_s"] * b["eye_s"]
                cx, cy = self._eye_xf([(irx + e["lx"], iry + e["ly"] + 2 * hood)], c, sg)[0]
                ctr = self.T([(cx, cy)])[0]
                iris = cv.ellipse(*ctr, ir * self.s * (0.82 if scl < 1 else 1), ir * self.s) & white
                cv.paint(iris, p["iris"])
                # iris: darker upper half under the lid, lighter lower crescent (painted depth)
                cv.paint(iris & ~cv.shift(iris, 0, 3 * self.s), tuple(min(1, k * 1.35 + 0.06) for k in p["iris"]))
                cv.paint(iris & cv.shift(iris, 0, -ir * 0.9 * self.s) & ~cv.shift(iris, 0, ir * 0.2 * self.s),
                         tuple(k * 0.6 for k in p["iris"]))
                pup = cv.ellipse(*self.T([(cx - 0.5, cy)])[0], ir * 0.42 * self.s, ir * 0.5 * self.s) & white
                cv.paint(pup, INK)
                gl = cv.ellipse(*self.T([(cx - ir * 0.35, cy - ir * 0.35)])[0], 1.7 * self.s, 1.7 * self.s) & white
                cv.paint(gl, hexc("#fff6e8"))
                # upper lid: heavy ink with flick at the outer corner
                self.stroke(up, 2.0 * scl, (4.2 + 1.2 * hood) * scl, 2.2 * scl)
                fl = (oc2[0] + (5 if sg > 0 else -5), oc2[1] - 2 - 2 * b["eye_tilt"])
                self.stroke([up[-2], oc2, fl], 2.6 * scl, 2.0 * scl, 0.3)
                self.stroke(lo, 0.5, 1.3 * scl, 0.4, col=self.p["skin_dp"])
                # crease / hooded fold above the lid
                cr = [(x, y - 6 + 3 * hood) for (x, y) in up][1:]
                self.stroke(cr, 0.3, (1.2 + 1.6 * hood) * scl, 0.3, col=self.p["skin_dp"])
            else:
                cl = [ic2] + [(x, mid_y + 3 + (y - mid_y) * 0.08) for (x, y) in top_o] + [oc2]
                self.stroke(cl, 1.6 * scl, 3.6 * scl, 1.8 * scl)
                self.stroke([(x, y - 5) for (x, y) in cl[1:-1]], 0.4, 1.2 * scl, 0.3, col=self.p["skin_dp"])

    def brows(self, col=None):
        b = self.b
        col = b["brow_col"] or INK
        L = b["brow_len"]
        near = self._brow([(-14, -22), (4, -29), (24 * L, -33), (40 * L, -28)])
        far = self._brow([(-28, -23), (-44, -30), (-60, -30)])
        w = b["brow_w"]
        self.stroke(near, 6.5 * w, 7.5 * w, 2.0 * w, col=col)
        self.stroke(far, 5.0 * w, 4.8 * w, 1.4 * w, col=col)
        if b["brow_bushy"]:
            rng = np.random.default_rng(3)
            for _ in range(b["brow_bushy"]):
                i = rng.uniform(0, 1)
                x, y = near[0][0] + (near[-1][0] - near[0][0]) * i, near[0][1] + (near[-1][1] - near[0][1]) * i
                self.stroke([(x, y), (x + rng.uniform(4, 9), y - rng.uniform(1, 5))], 1.4 * w, 1.0 * w, 0.2, col=col)
        # inner-brow tension lines
        if self.e["bi"] >= 8:
            self.stroke([(-22, -28), (-20, -16)], 0.4, 1.6, 0.3, col=self.p["skin_dp"], clip=self.fm)
            self.stroke([(-16, -30), (-13, -20)], 0.4, 1.2, 0.3, col=self.p["skin_dp"], clip=self.fm)
        if self.e["bi"] <= -6:
            self.stroke([(-26, -44), (-12, -48), (4, -46)], 0.4, 1.3, 0.3, col=self.p["skin_dp"], clip=self.fm)

    def scar(self):
        pts = self.b["scar"]
        if not pts:
            return
        if not isinstance(pts[0][0], (int, float)):
            for q in pts:
                self.b["scar"] = q
                self.scar()
            self.b["scar"] = pts
            return
        p = self.p
        self.stroke(pts, 1.0, 5.0, 1.0, col=p["skin_dp"], clip=self.fm)
        self.stroke(pts, 0.6, 2.8, 0.6, col=tuple(min(1, c * 1.12 + 0.04) for c in p["skin_hi"]), clip=self.fm)
        for i in range(1, len(pts) - 1):      # old stitch marks across the line
            x, y = pts[i]
            self.stroke([(x - 4, y - 2), (x + 4, y + 2)], 0.8, 1.2, 0.8, col=p["skin_dp"], clip=self.fm)

    def mouth(self):
        p, m = self.p, self.e["mouth"]
        cv = self.cv
        L, R, y = -61, -10, 58
        if m in ("set", "soft"):
            self.stroke([(L, y), (-46, y - 1), (-28, y + 1), (R, y + 3)], 1.0, 3.0, 0.6)
            self.stroke([(-52, y + 8), (-32, y + 9)], 0.4, 1.6, 0.4, col=p["lip"])
        elif m == "clench":
            self.stroke([(L, y + 1), (-44, y), (-26, y + 1), (R + 2, y + 4)], 1.4, 3.6, 1.2)
            self.stroke([(R - 2, y + 2), (R + 6, y + 8)], 0.4, 1.4, 0.3, col=p["skin_dp"])
            self.stroke([(-50, y + 9), (-34, y + 9)], 0.4, 1.4, 0.4, col=p["lip"])
        elif m == "down":
            self.stroke([(L, y + 2), (-46, y - 1), (-28, y + 1), (R, y + 7)], 1.0, 2.8, 0.6)
            self.stroke([(-52, y + 9), (-32, y + 10)], 0.4, 1.6, 0.4, col=p["lip"])
        else:
            shapes = {
                "talk": ([(L, y - 1), (-40, y - 3), (-16, y), (R, y + 2), (-22, y + 9), (-44, y + 10), (L + 1, y + 4)], 0.5),
                "talk_hard": ([(L, y), (-40, y - 2), (-14, y + 1), (R, y + 3), (-24, y + 8), (-46, y + 8)], 0.7),
                "talk_sad": ([(L, y + 1), (-40, y - 1), (-16, y + 2), (R, y + 7), (-24, y + 10), (-46, y + 10)], 0.5),
                "snarl": ([(L, y - 2), (-44, y - 6), (-18, y - 3), (R + 2, y + 2), (-20, y + 12), (-44, y + 13), (L + 1, y + 6)], 1.0),
                "shout": ([(L, y - 3), (-44, y - 7), (-18, y - 3), (R + 2, y + 2), (-22, y + 20), (-44, y + 22), (L + 1, y + 10)], 1.0),
                "gasp": ([(L + 4, y - 1), (-42, y - 4), (-24, y - 1), (-20, y + 8), (-36, y + 14), (-52, y + 10)], 0.0),
                "gasp_wide": ([(L + 3, y - 2), (-42, y - 6), (-22, y - 2), (-18, y + 12), (-36, y + 20), (-54, y + 14)], 0.0),
            }
            pts, teeth = shapes[m]
            mm = self.poly(pts)
            cv.ink_ring(mm, 1.6 * self.s, var=0.2, shadow_boost=0.3)
            cv.paint(mm, hexc("#3a1418"))
            if teeth:
                tm = self.poly([(L + 2, y - 3), (-40, y - 6), (-16, y - 2), (R, y + 2), (-20, y + 2 + 3 * teeth),
                                (-44, y + 1 + 3 * teeth)]) & mm
                cv.paint(tm, hexc("#e8dcc8"))
                if self.b["gap_tooth"]:    # Mira's gap tooth (canon)
                    cv.paint(self.poly([(-38, y - 6), (-34, y - 6), (-34, y + 4), (-38, y + 4)]) & tm, hexc("#3a1418"))
                if m in ("snarl", "shout"):
                    bt = self.poly([(-50, y + 8), (-22, y + 7), (-24, y + 14), (-48, y + 15)]) & mm
                    cv.paint(bt, hexc("#d6c8b2"))
            tongue = self.poly([(-48, y + 30), (-46, y + 8), (-26, y + 8), (-24, y + 30)]) & mm
            cv.paint(tongue & cv.shift(mm, 0, 4 * self.s) & ~cv.shift(mm, 0, 8 * self.s), hexc("#8a3a3a"))
            self.stroke([(-52, y + 18 + (6 if 'shout' in m else 0)), (-30, y + 19 + (6 if 'shout' in m else 0))],
                        0.4, 1.6, 0.4, col=p["lip"])
            if m in ("snarl", "shout"):  # nose wrinkle + naso-labial tension
                self.stroke([(-44, 26), (-30, 46), (-22, 62)], 0.5, 2.2, 0.4, col=p["skin_dp"], clip=self.fm)
                self.stroke([(-40, -6), (-34, 2)], 0.4, 1.3, 0.3, col=p["skin_dp"], clip=self.fm)

    def draw_face(self):
        self.face()
        self.ear()
        self.nose()
        self.eyes()
        self.brows()
        self.scar()
        self._mx = True
        lip = self.b["lip"]
        if lip > 1.05 and self.e["mouth"] in ("set", "soft", "clench", "down"):   # fuller lower lip, painted
            m = self.poly([(-54, 62), (-40, 60), (-24, 62), (-30, 70), (-46, 71)]) & self.fm
            self.cv.paint(m, self.p["lip"], alpha=min(1.0, (lip - 1) * 2.2))
            self.stroke([(-48, 65), (-36, 64)], 0.3, 1.2, 0.3, col=self.p["skin_hi"])
        self.mouth()
        self._mx = False


# ------------------------------------------------------------------ hands
def _part(cv, m, p, ink, shade_d, rim=True):
    pr = cv.part(m, p["skin"], ink=ink)
    pr.auto(p["skin_sh"], d=shade_d)
    if rim:
        pr.rim(p["rim"], d=ink * 1.1, dirv=(1, -0.2), inset=0)
    return pr


def fist(cv, ox, oy, s, rot, p, flip=False):
    """Fist gripping a fold (cloak edge), knuckles toward the viewer, wrist on +x side.
    Draw the gripped cloth BEFORE calling (it passes through the fist)."""
    T = lambda pts: xf(pts, ox, oy, s, rot, flip)
    ink = 2.4 * s
    # dorsum (back of hand) + wrist
    m = cv.poly(T([(64, -20), (34, -26), (8, -30, 'c'), (-4, -14), (-4, 16), (6, 28, 'c'), (34, 26), (64, 18)]))
    pr = _part(cv, m, p, ink, 10 * s)
    pr.band(p["skin_hi"], T([(34, -24), (8, -28), (2, -16), (30, -12)]), soft=2)
    cv.stroke(T([(30, -4), (14, -8)]), 0.3 * s, 1.2 * s, 0.2 * s, col=p["skin_dp"], clip=m)   # tendon
    # curled fingers: middle phalanges stacked toward the viewer
    rows = [(-24, 0.95), (-10, 1.0), (4, 1.0), (17, 0.85)]
    for i, (y, w) in enumerate(reversed(rows)):
        fy = y
        f = cv.chain(T([(6, fy), (-14 * w, fy + 1), (-26 * w, fy + 3)]), [6.6 * s, 6.6 * s, 6.0 * s])
        fp = _part(cv, f, p, ink, 7 * s)
        fp.band(p["skin_hi"], T([(-6, fy - 6), (-22 * w, fy - 4), (-22 * w, fy - 1), (-6, fy - 2)]), soft=1)
        cv.stroke(T([(-16 * w, fy - 5), (-17 * w, fy + 4)]), 0.3 * s, 1.2 * s, 0.3 * s, col=p["skin_dp"], clip=f)  # joint crease
    # thumb wraps over the top
    t = cv.chain(T([(26, -26), (6, -36), (-14, -34), (-26, -28)]), [8 * s, 7.5 * s, 6.5 * s, 5.5 * s])
    tp = _part(cv, t, p, ink, 7 * s)
    tp.band(p["skin_hi"], T([(16, -38), (-14, -40), (-14, -36), (14, -34)]), soft=1)
    nail = cv.poly(T([(-28, -32), (-20, -34), (-18, -28), (-26, -26)])) & t
    cv.paint(nail, hexc("#e9c0a6"))
    return m


def hooked_hand(cv, ox, oy, s, rot, p, flip=False, splay=1.0):
    """Relaxed hand resting with fingers hooked over a belt: back of hand toward viewer, fingers point +y."""
    T = lambda pts: xf(pts, ox, oy, s, rot, flip)
    ink = 2.3 * s
    m = cv.poly(T([(-26, -40), (14, -44), (30, -16), (30, 10, 'c'), (-24, 14, 'c'), (-34, -12)]))
    pr = _part(cv, m, p, ink, 10 * s)
    pr.band(p["skin_hi"], T([(-24, -36), (8, -40), (6, -26), (-22, -20)]), soft=2)
    for x in (-14, -2, 10):
        cv.stroke(T([(x * 0.8 + 4, -34), (x, 4)]), 0.3 * s, 1.1 * s, 0.3 * s, col=p["skin_dp"], clip=m)
    # fingers (index nearest the viewer's left), hooked down over the belt edge
    for i, (x, L, r) in enumerate(((-18, 34, 6.2), (-5, 38, 6.4), (8, 36, 6.2), (20, 28, 5.4))):
        xx = x * splay
        f = cv.chain(T([(xx, 4), (xx - 1, 4 + L * 0.55), (xx - 3, 4 + L)]), [r * s, r * 0.95 * s, r * 0.82 * s])
        fp = _part(cv, f, p, ink, 6 * s)
        fp.band(p["skin_hi"], T([(xx - r + 1, 8), (xx - 2, 8), (xx - 3, 4 + L - 4), (xx - r, 4 + L - 6)]), soft=1)
        cv.stroke(T([(xx - 5, 4 + L * 0.55), (xx + 4, 4 + L * 0.55)]), 0.3 * s, 1.1 * s, 0.3 * s, col=p["skin_dp"], clip=f)
    # thumb along the side
    t = cv.chain(T([(-30, -22), (-42, -2), (-44, 16)]), [7.5 * s, 6.5 * s, 5.5 * s])
    _part(cv, t, p, ink, 6 * s)
    return m


def open_hand(cv, ox, oy, s, rot, p, flip=False, curl=0.3):
    """Open hand, palm toward the viewer, fingers point -y (raised in speech / warding)."""
    T = lambda pts: xf(pts, ox, oy, s, rot, flip)
    ink = 2.3 * s
    m = cv.poly(T([(-24, 40), (22, 40), (30, 6), (26, -24, 'c'), (-24, -26, 'c'), (-32, 4)]))
    pr = _part(cv, m, p, ink, 9 * s)
    pr.band(p["skin_sh"], T([(-6, -18), (10, -14), (6, 18), (-10, 26)]), soft=3)
    cv.stroke(T([(-22, -4), (0, 6), (20, 26)]), 0.3 * s, 1.3 * s, 0.3 * s, col=p["skin_dp"], clip=m)
    for (x, L, r) in ((-18, 38, 6.0), (-5, 44, 6.3), (8, 41, 6.1), (20, 32, 5.3)):
        f = cv.chain(T([(x, -22), (x + x * 0.08, -22 - L * 0.55), (x + x * 0.12 - curl * 6, -22 - L)]),
                     [r * s, r * 0.95 * s, r * 0.8 * s])
        fp = _part(cv, f, p, ink, 6 * s)
        cv.stroke(T([(x - 5, -22 - L * 0.5), (x + 5, -22 - L * 0.5)]), 0.3 * s, 1.0 * s, 0.3 * s, col=p["skin_dp"], clip=f)
    t = cv.chain(T([(-28, 18), (-46, 0), (-56, -16)]), [7.5 * s, 6.5 * s, 5.5 * s])
    _part(cv, t, p, ink, 6 * s)
    return m


# ------------------------------------------------------------------ jointed hand (2.5-D)
# Hand local 3-D space: wrist at the origin, fingers along +y, back of the hand facing +z (the viewer) before the
# view rotation; +x is the thumb side for a right hand (flip mirrors). Each phalanx is a tapered capsule drawn as
# its own inked shape in depth order, so fingers separate, overlap and foreshorten like a real hand.
FINGERS = (   # knuckle x, knuckle y, (proximal, middle, distal) lengths, base radius
    (15.5, 50, (23, 14, 11), 5.0),    # index
    (5, 54, (26, 16, 12), 5.2),       # middle
    (-5.5, 52, (24, 15, 11), 4.9),    # ring
    (-15.5, 46, (18, 11, 9), 4.3),    # little
)


HAND_K = 1.3   # a hand is about three-quarters of a face long; earlier hands read as mittens partly by being tiny


def _rotv(v, yaw, pitch):
    x, y, z = v
    cy, sy = math.cos(math.radians(yaw)), math.sin(math.radians(yaw))
    x, z = x * cy + z * sy, -x * sy + z * cy
    cp, sp = math.cos(math.radians(pitch)), math.sin(math.radians(pitch))
    y, z = y * cp - z * sp, y * sp + z * cp
    return x, y, z


def hand(cv, ox, oy, s, rot, p, flip=False, curl=(0.2, 0.25, 0.3, 0.35), spread=0.0, thumb=(0.4, 0.3),
         yaw=0.0, pitch=0.0, between=None, wrist_w=17.0, knuckle_hi=True, nails=True, dry=False):
    """Draw a hand. curl: per finger 0 (straight) .. 1 (closed fist); thumb: (opposition 0..1, curl 0..1);
    yaw/pitch turn the hand in 3-D before projection (yaw 180 = palm toward the viewer).
    between(): drawn after everything behind the palm plane (z<0) - the object the hand holds."""
    sg = -1.0 if flip else 1.0
    s = s * HAND_K

    def P(v):
        x, y, z = _rotv(v, yaw, pitch)
        return (x * sg, y), z

    def T2(pts):
        return xf(pts, ox, oy, s, rot)

    items = []   # (z, kind, data)
    # palm / dorsum: a slab with the knuckle arch
    palm3 = [(-wrist_w * 0.9, 0, 0), (wrist_w * 0.8, 0, 0), (22, 16, 0), (21, 34, 0), (19, 50, 0), (10, 55, 0),
             (0, 57, 0), (-10, 54, 0), (-19, 47, 0), (-21, 30, 0), (-20, 14, 0)]
    back_vis = _rotv((0, 0, 1), yaw, pitch)[2]   # >0: back of the hand faces the viewer
    items.append((3.0 * back_vis, "palm", palm3))   # the dorsum surface sits ~3 units above the knuckle axis
    for i, (kx, ky, L, r) in enumerate(FINGERS):
        c = curl[i] if isinstance(curl, (tuple, list)) else curl
        ang = [c * 85, c * 100, c * 65]
        sp = spread * (i - 1.5) * 7
        d = (math.sin(math.radians(sp)), math.cos(math.radians(sp)))
        j = (kx, ky, 0.0)
        a = 0.0
        for k in range(3):
            a += ang[k]
            dirv = (d[0] * math.cos(math.radians(a)), d[1] * math.cos(math.radians(a)), -math.sin(math.radians(a)))
            j2 = (j[0] + dirv[0] * L[k], j[1] + dirv[1] * L[k], j[2] + dirv[2] * L[k])
            r0, r1 = r * (1 - 0.1 * k), r * (0.9 - 0.1 * k)
            nrm = (0.0, math.sin(math.radians(a)), math.cos(math.radians(a)))  # back of this phalanx
            zc = (_rotv(j, yaw, pitch)[2] + _rotv(j2, yaw, pitch)[2]) * 0.5
            items.append((zc + 1.5 * r0 * (1 if back_vis >= 0 else -0.2) + 0.01 * k, "seg", (j, j2, r0, r1, k, nrm)))
            j = j2
    # thumb: from the base of the palm, opposes across toward the little finger and curls
    opp, tc = thumb
    tb = (19, 14, -4.0)
    td0 = (0.55 - 0.9 * opp, 0.8, -0.25 - 0.5 * opp)
    n0 = math.sqrt(sum(q * q for q in td0))
    td0 = tuple(q / n0 for q in td0)
    j = tb
    for k, (L, r0, r1) in enumerate(((20, 8.0, 6.8), (14, 6.6, 5.8), (12, 5.8, 4.8))):
        t = tc * (k + 0.5) / 3
        dv = (td0[0] - 0.9 * t, td0[1] - 0.3 * t, td0[2] - 0.6 * t)
        n1 = math.sqrt(sum(q * q for q in dv))
        dv = tuple(q / n1 for q in dv)
        j2 = (j[0] + dv[0] * L, j[1] + dv[1] * L, j[2] + dv[2] * L)
        zc = (_rotv(j, yaw, pitch)[2] + _rotv(j2, yaw, pitch)[2]) * 0.5
        items.append((zc + 0.02, "thumb", (j, j2, r0, r1, k, (dv[1] * 0.2, -dv[0], 0.8))))
        j = j2
    items.sort(key=lambda it: it[0])
    ink = 2.2 * s
    # centre of the finger loop (where a held shaft passes), in canvas space
    mj = [d[0] for z_, kd, d in items if kd == "seg" and d[4] in (1, 2)]
    ctr = None
    if mj:
        q = [P(v)[0] for v in mj]
        ctr = T2([(sum(a for a, _ in q) / len(q), sum(b for _, b in q) / len(q))])[0]
    if dry:
        return ctr
    if between is not None and between.__code__.co_argcount >= 1:
        _b = between
        between = lambda: _b(ctr)
    called = between is None
    pm = None
    for z, kind, data in items:
        if not called and z > 0.5:
            between()
            called = True
        if kind == "palm":
            pts = [P(v)[0] for v in data]
            pm = cv.poly(T2(pts))
            col = p["skin"] if back_vis > -0.2 else p["skin_sh"]
            pr = cv.part(pm, col, ink=ink, mat=2)
            pr.auto(p["skin_sh"], d=12 * s)
            if back_vis > 0.3:   # tendons fanning to the knuckles + knuckle highlights
                for kx, ky, _, _ in FINGERS[:3]:
                    a2, b2 = P((kx * 0.35, 12, 0))[0], P((kx, ky - 6, 0))[0]
                    cv.stroke(T2([a2, b2]), 0.3 * s, 1.1 * s, 0.4 * s, col=p["skin_sh"], clip=pm)
            elif back_vis < -0.3:  # palm creases
                for a2, b2, c2 in (((-20, 34), (0, 40), (20, 36)), ((-18, 22), (2, 28), (16, 18)),
                                   ((14, 10), (8, 26), (2, 44))):
                    cv.stroke(T2([P((*a2, 0))[0], P((*b2, 0))[0], P((*c2, 0))[0]]), 0.3 * s, 1.2 * s, 0.3 * s,
                              col=p["skin_dp"], clip=pm)
            pr.rim(p["rim"], d=ink * 1.2, dirv=(1, -0.2), inset=0)
        else:
            j, j2, r0, r1, k, nrm = data
            a2, _ = P(j)
            b2, _ = P(j2)
            m = cv.chain(T2([a2, b2]), [r0 * s, r1 * s])
            nz = _rotv(nrm, yaw, pitch)[2]
            col = p["skin"] if nz > -0.25 else p["skin_sh"]
            pr = cv.part(m, col, ink=ink * (0.9 if kind == "seg" else 1.0), mat=2)
            pr.auto(p["skin_sh"], d=max(3.0, r0 * 0.9) * s)
            if knuckle_hi and nz > 0.2:   # knuckle / joint highlight: painted hard dab on the bony end
                e = cv.ellipse(*T2([a2])[0], r0 * 0.55 * s, r0 * 0.45 * s) & m
                cv.paint(e, p["skin_hi"])
                if k > 0:
                    cv.stroke(T2([(a2[0] - r0 * 0.6, a2[1] - 1), (a2[0] + r0 * 0.6, a2[1] + 1)]), 0.3 * s, 1.1 * s,
                              0.3 * s, col=p["skin_dp"], clip=m)
            if nails and k == 2 and nz > 0.35:   # fingernail on the back of the last phalanx
                t = 0.62
                cxy = (a2[0] * (1 - t) + b2[0] * t, a2[1] * (1 - t) + b2[1] * t)
                L2 = math.hypot(b2[0] - a2[0], b2[1] - a2[1]) + 1e-6
                ang = math.degrees(math.atan2(b2[1] - a2[1], b2[0] - a2[0])) + rot
                e = cv.ellipse(*T2([cxy])[0], max(1.5, L2 * 0.32 * nz) * s, r1 * 0.62 * s, ang) & m
                cv.paint(e, hexc("#ecc8b0"))
                cv.paint(e & ~cv.shift(e, 1.2 * s, 1.2 * s), p["skin_sh"])
            pr.rim(p["rim"], d=ink * 1.1, dirv=(1, -0.2), inset=0)
    if not called:
        between()
    return ctr


def grip(cv, ox, oy, s, rot, p, flip=False, between=None, tight=1.0, yaw=0.0, dry=False):
    """Closed hand round a shaft (staff, haft, belt): knuckles to the viewer, fingers wrap behind, thumb over."""
    c = 0.78 + 0.2 * tight
    return hand(cv, ox, oy, s, rot, p, flip=flip, curl=(c - 0.05, c, c + 0.02, c + 0.04), thumb=(0.85, 0.55),
                yaw=yaw, pitch=0.0, between=between, dry=dry)
