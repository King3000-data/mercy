"""MERCY drawn world painter (Belmont's Curse method, see godot/docs/drawn-style-bible.md).

Paints TILEABLE hand-drawn textures for the environment: flat palette base -> cel value shapes with
dry-brush edges -> broken ink joints / cracks -> edge wear -> streaks -> paper grain. The script is the
source; never retouch the PNGs by hand.

    py -3.12 paint_world.py [--res 1024] [--only wall,ground,cobble] [--out <dir>]

Free tools only (numpy + OpenCV + Pillow). Everything is periodic so the textures tile seamlessly.
"""
import argparse
import os

import cv2
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.normpath(os.path.join(HERE, ".."))


def hexc(h):
    h = h.lstrip("#")
    return np.array([int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)], np.float32)


# style bible palette (Monteriggioni walls, day). base / shadow / deep / light
PAL = {
    "stone": [hexc("#b9a07c"), hexc("#8a7358"), hexc("#5c4b3c"), hexc("#dcc7a0")],
    "stone_grey": [hexc("#a89f8c"), hexc("#7d7566"), hexc("#504a40"), hexc("#cfc6b0")],
    "earth": [hexc("#8c7a5a"), hexc("#6c5c42"), hexc("#4a3e2e"), hexc("#b09c74")],
    "grass": [hexc("#6f8050"), hexc("#55663c"), hexc("#3a4a2a"), hexc("#8ea060")],
    "cobble": [hexc("#9c8b6e"), hexc("#7a6a52"), hexc("#4e4234"), hexc("#c6b28c")],
    "lichen": [hexc("#8a8a62"), hexc("#6a6c4a")],
}
INK = hexc("#120d12")


class Painter:
    """Periodic canvas helpers. Coordinates are pixels on an R x R torus."""

    def __init__(self, res, seed):
        self.R = res
        self.rng = np.random.default_rng(seed)
        self.img = np.zeros((res, res, 3), np.float32)
        yy, xx = np.mgrid[0:res, 0:res].astype(np.float32)
        self.X, self.Y = xx, yy

    # periodic value noise: lattice of `cells` per side, bicubic-smoothed, wraps exactly
    def noise(self, cells, seed=0):
        r = np.random.default_rng(seed + 7919 * cells)
        g = r.random((cells, cells)).astype(np.float32)
        big = np.tile(g, (3, 3))
        up = cv2.resize(big, (self.R * 3, self.R * 3), interpolation=cv2.INTER_CUBIC)
        return np.clip(up[self.R:2 * self.R, self.R:2 * self.R], 0, 1)

    def fbm(self, cells, seed=0, octaves=4):
        s, a, tot = 0.0, 0.5, 0.0
        for o in range(octaves):
            s = s + a * self.noise(cells * (2 ** o), seed + o * 31)
            tot += a
            a *= 0.5
        return s / tot

    # dry-brush threshold: hard edge with a wobbling, broken boundary
    def brushy(self, field, thr, seed=0, wobble=0.08, cells=24):
        w = (self.fbm(cells, seed) - 0.5) * 2.0 * wobble
        return (field + w > thr).astype(np.float32)

    def lay(self, mask, col, amount=1.0):
        m = np.clip(mask * amount, 0, 1)[..., None]
        self.img = self.img * (1 - m) + col[None, None, :] * m

    def mul(self, mask, k):
        self.img *= (1 - mask[..., None] * (1 - k))

    def wrap_poly(self, canvas, pts, color, thickness):
        """draw a polyline on a uint8 canvas at the 9 torus offsets (so strokes wrap)."""
        R = self.R
        for ox in (-R, 0, R):
            for oy in (-R, 0, R):
                p = (pts + np.array([ox, oy])).astype(np.int32)
                cv2.polylines(canvas, [p], False, color, int(thickness), cv2.LINE_AA)

    def wrap_fill(self, canvas, pts, color):
        R = self.R
        for ox in (-R, 0, R):
            for oy in (-R, 0, R):
                cv2.fillPoly(canvas, [(pts + np.array([ox, oy])).astype(np.int32)], color, cv2.LINE_AA)

    def grain(self, amount=0.025):
        g = self.rng.random((self.R, self.R)).astype(np.float32)
        g = cv2.GaussianBlur(g, (0, 0), 0.7)
        self.img *= (1.0 - amount) + 2.0 * amount * g[..., None]

    def streaks(self, amount, seed, vertical=True, cells=(96, 3)):
        # long directional strokes: stretched periodic noise
        n = self.noise(cells[0], seed)
        k = max(3, self.R // cells[1]) | 1
        n = cv2.blur(np.tile(n, (3, 1) if vertical else (1, 3)), (1, k) if vertical else (k, 1))
        n = n[self.R:2 * self.R] if vertical else n[:, self.R:2 * self.R]
        s = np.clip((n - 0.5) * 3.0, 0, 1)
        self.mul(s, 1.0 - amount)

    def ink_lines(self, mask_u8, ink=INK, amount=1.0):
        m = (mask_u8.astype(np.float32) / 255.0) * amount
        self.lay(m, ink)

    def save(self, name, out):
        a = (np.clip(self.img, 0, 1) * 255 + 0.5).astype(np.uint8)
        p = os.path.join(out, name)
        Image.fromarray(a).save(p)
        print("PAINTED", p, a.shape)


# ---------------------------------------------------------------- masonry
def paint_wall(res, out, name="drawn_wall_pietra.png", pal_key="stone", seed=11, tile_m=3.0):
    """Coursed pietra-forte rubble/ashlar: 3 m tile. Courses 18-36 cm, blocks 30-95 cm."""
    P = Painter(res, seed)
    r = P.rng
    pxm = res / tile_m
    pal, grey = PAL[pal_key], PAL["stone_grey"]
    base, shadow, deep, light = pal
    P.img[:] = deep  # mortar / gaps
    block_id = np.full((res, res), -1, np.int32)
    joints = np.zeros((res, res), np.uint8)
    chips_ink = np.zeros((res, res), np.uint8)
    # course heights that sum exactly to res
    hs = []
    while sum(hs) < res:
        hs.append(int(r.uniform(0.28, 0.55) * pxm))   # r2: big hand-cut courses, not brick
    hs[-1] -= sum(hs) - res
    if hs[-1] < 0.12 * pxm:
        hs[-2] += hs[-1]
        hs.pop()
    y0 = 0
    bid = 0
    blocks = []
    for h in hs:
        x = r.uniform(0, res)
        x_end = x + res
        while x < x_end - 1:
            L = r.uniform(0.45, 1.30) * pxm
            if x + L > x_end - 0.22 * pxm:
                L = x_end - x
            gap = r.uniform(3.0, 6.0) * res / 1024
            # irregular, slightly rounded block (hand-cut stone)
            jit = lambda: r.uniform(-0.06, 0.06) * pxm
            x0, x1 = x + gap * 0.5, x + L - gap * 0.5
            yt, yb = y0 + gap * 0.5, y0 + h - gap * 0.5
            poly = np.array([
                [x0 + jit(), yt + jit() * 0.5], [(x0 + x1) / 2 + jit(), yt + jit() * 0.4], [x1 + jit(), yt + jit() * 0.5],
                [x1 + jit() * 0.7, (yt + yb) / 2], [x1 + jit(), yb + jit() * 0.4], [(x0 + x1) / 2 + jit(), yb + jit() * 0.3],
                [x0 + jit(), yb + jit() * 0.4], [x0 + jit() * 0.7, (yt + yb) / 2]], np.float32)
            m = np.zeros((res, res), np.uint8)
            P.wrap_fill(m, poly, 255)
            block_id[m > 127] = bid
            blocks.append((poly, m > 127))
            # joint ink: broken (not every joint), 2-4 mm => 1-2 px at 3 mm/px
            if r.random() < 0.8:
                seg = poly.copy()
                # bottom and right edges only get the heavier ink (shadow side), top/left are lighter or absent
                lower = np.array([poly[3], poly[4], poly[5], poly[6]])
                P.wrap_poly(joints, lower, 255, max(2, round(res / 340)))
                P.wrap_poly(joints, np.array([poly[2], poly[3], poly[4]]), 255, max(1, round(res / 500)))
                if r.random() < 0.35:
                    upper = np.array([poly[7], poly[0], poly[1], poly[2]])
                    P.wrap_poly(joints, upper, 150, 1)
            # chips at a corner: notch + ink on its shadow side
            if r.random() < 0.3:
                cx, cy = (poly[4] if r.random() < 0.5 else poly[2])
                rr = r.uniform(0.03, 0.07) * pxm
                ang = np.linspace(0, np.pi * 2, 9)
                chip = np.stack([cx + np.cos(ang) * rr * r.uniform(0.6, 1.2, 9), cy + np.sin(ang) * rr * r.uniform(0.6, 1.2, 9)], 1)
                cm = np.zeros((res, res), np.uint8)
                P.wrap_fill(cm, chip, 255)
                blocks.append((None, cm > 127))
                P.wrap_poly(chips_ink, chip[4:8], 255, 1)
            bid += 1
            x += L
        y0 += h
    # per-block flat tone (cel): base / light-ish / greyer repair / darker
    for i, (poly, m) in enumerate(blocks):
        if poly is None:
            P.lay(m.astype(np.float32), deep * 0.95 + shadow * 0.05)
            continue
        t = r.random()
        if t < 0.18:
            col = grey[0]
        elif t < 0.30:
            col = shadow * 0.55 + base * 0.45
        elif t < 0.55:
            col = base * 0.8 + light * 0.2
        else:
            col = base * (0.92 + 0.12 * r.random())
        P.lay(m.astype(np.float32), col)
    inside = (block_id >= 0).astype(np.float32)
    # lit shapes on the up/left planes of each stone: distance from block bottom-right, dry-brush edge
    dist = cv2.distanceTransform((inside * 255).astype(np.uint8), cv2.DIST_L2, 5)
    # direction cue: shift the distance field toward top-left
    shifted = np.roll(np.roll(dist, -int(0.03 * pxm), 0), -int(0.03 * pxm), 1)
    # r3: one clean lit plane per stone (BC: flat planes, no mottling); wobble only at the shape edge
    lit = P.brushy(shifted / (0.12 * pxm), 0.45, seed + 1, wobble=0.16, cells=14) * inside
    lit *= P.brushy(P.fbm(4, seed + 2), 0.30, seed + 3, wobble=0.05)  # a few stones stay unlit
    P.lay(lit, light, 0.75)
    # bevel shadow: thin band along each stone's bottom/right edge
    edge_sh = ((dist > 0) & (dist < 0.05 * pxm)).astype(np.float32)
    br = (np.roll(np.roll(dist, int(0.02 * pxm), 0), int(0.02 * pxm), 1) < dist).astype(np.float32)
    P.lay(edge_sh * br * inside, shadow, 0.8)
    # edge wear: broken lighter rubbed arris on the top edges
    top_edge = ((dist > 0.006 * pxm) & (dist < 0.016 * pxm)).astype(np.float32) * (1 - br)
    P.lay(top_edge * P.brushy(P.noise(64, seed + 4), 0.55, seed + 5, 0.15), light, 0.7)
    # pitting / tooling marks: small dark dabs inside stones
    dabs = P.brushy(P.noise(48, seed + 6), 0.86, seed + 7, 0.05) * inside   # r2: sparse pits, no speckle
    P.lay(dabs, shadow, 0.5)
    # lichen and iron-stain shapes (cel, not gradients)
    lich = P.brushy(P.fbm(6, seed + 8), 0.76, seed + 9, 0.12, 40) * inside
    P.lay(lich, PAL["lichen"][0], 0.35)
    stain = P.brushy(P.fbm(5, seed + 10), 0.78, seed + 11, 0.1, 30) * inside
    P.lay(stain, np.array([0.62, 0.45, 0.28], np.float32), 0.25)
    # inks
    P.ink_lines(joints, amount=0.92)
    P.ink_lines(chips_ink, amount=0.85)
    P.streaks(0.10, seed + 12, vertical=True, cells=(128, 4))
    P.grain(0.025)
    P.save(name, out)


# ---------------------------------------------------------------- ground
def paint_ground(res, out, name="drawn_ground_earth.png", seed=21, tile_m=4.0):
    """Packed earth road/track with grass shapes, pebbles (ink underside) and tapered cracks: 4 m tile."""
    P = Painter(res, seed)
    r = P.rng
    pxm = res / tile_m
    e, g = PAL["earth"], PAL["grass"]
    P.img[:] = e[0]
    # value shapes on the earth: worn lighter ruts, darker damp hollows
    P.lay(P.brushy(P.fbm(6, seed + 1), 0.62, seed + 2, 0.08, 24), e[3], 0.35)
    P.lay(P.brushy(P.fbm(7, seed + 3), 0.66, seed + 4, 0.08, 24), e[1], 0.45)
    # grass clumps: cel patches with darker underside and a few blade ticks
    gm = P.brushy(P.fbm(6, seed + 5), 0.70, seed + 6, 0.12, 32)   # r2: broken tufts, no camo blobs
    P.lay(gm, g[0])
    P.lay(gm * P.brushy(P.fbm(12, seed + 7), 0.55, seed + 8, 0.2, 48), g[3], 0.7)
    ticks = np.zeros((res, res), np.uint8)
    for _ in range(int(900 * (res / 1024) ** 2)):
        x, y = r.uniform(0, res, 2)
        if gm[int(y) % res, int(x) % res] < 0.5:
            continue
        L = r.uniform(4, 11) * res / 1024
        a = -np.pi / 2 + r.uniform(-0.5, 0.5)
        P.wrap_poly(ticks, np.array([[x, y], [x + np.cos(a) * L, y + np.sin(a) * L]], np.float32), 255, 1)
    P.lay(ticks.astype(np.float32) / 255.0, g[2], 0.8)
    # pebbles: light top shape + ink on the lower edge
    ink = np.zeros((res, res), np.uint8)
    for _ in range(int(520 * (res / 1024) ** 2)):
        x, y = r.uniform(0, res, 2)
        rr = r.uniform(0.02, 0.06) * pxm
        ang = np.linspace(0, np.pi * 2, 10, endpoint=False)
        pts = np.stack([x + np.cos(ang) * rr * r.uniform(0.7, 1.2, 10), y + np.sin(ang) * rr * 0.7 * r.uniform(0.7, 1.2, 10)], 1)
        m = np.zeros((res, res), np.uint8)
        P.wrap_fill(m, pts, 255)
        P.lay(m.astype(np.float32) / 255.0, e[3] if r.random() < 0.6 else PAL["stone_grey"][0])
        P.wrap_poly(ink, pts[1:5], 255, 1)
    # tapered cracks: thin at the ends, thickest mid-length
    for _ in range(int(14 * (res / 1024) ** 2)):
        x, y = r.uniform(0, res, 2)
        a = r.uniform(0, np.pi * 2)
        n = int(r.integers(5, 10))
        for k in range(n):
            a += r.uniform(-0.6, 0.6)
            L = r.uniform(0.04, 0.12) * pxm
            x2, y2 = x + np.cos(a) * L, y + np.sin(a) * L
            th = 1 + int(2 * np.sin(np.pi * (k + 0.5) / n) * res / 1024)
            P.wrap_poly(ink, np.array([[x, y], [x2, y2]], np.float32), 200, th)
            x, y = x2, y2
    P.ink_lines(ink, amount=0.8)
    P.streaks(0.05, seed + 9, vertical=False, cells=(64, 3))
    P.grain(0.03)
    P.save(name, out)


def paint_cobble(res, out, name="drawn_ground_cobble.png", seed=31, tile_m=2.0):
    """Piazza cobbles / setts: rounded stones in loose rows, deep gaps, ink on lower edges: 2 m tile."""
    P = Painter(res, seed)
    r = P.rng
    pxm = res / tile_m
    c = PAL["cobble"]
    P.img[:] = c[2] * 0.6 + PAL["earth"][1] * 0.4
    # earth between stones shows through in places
    P.lay(P.brushy(P.fbm(6, seed + 1), 0.55, seed + 2, 0.15), PAL["earth"][1], 0.8)
    ink = np.zeros((res, res), np.uint8)
    rows = []
    while sum(rows) < res:
        rows.append(int(r.uniform(0.13, 0.22) * pxm))
    rows[-1] -= sum(rows) - res
    y0 = 0
    for h in rows:
        x = r.uniform(0, res)
        x_end = x + res
        while x < x_end - 1:
            L = min(r.uniform(0.13, 0.30) * pxm, x_end - x)
            cx, cy = x + L / 2, y0 + h / 2 + r.uniform(-0.12, 0.12) * h
            ang = np.linspace(0, np.pi * 2, 12, endpoint=False)
            rx, ry = L * 0.47, h * 0.46
            rot = r.uniform(-0.35, 0.35)
            pr = r.uniform(0.78, 1.08, 12)
            ex, ey = np.cos(ang) * rx * pr, np.sin(ang) * ry * pr
            pts = np.stack([cx + ex * np.cos(rot) - ey * np.sin(rot), cy + ex * np.sin(rot) + ey * np.cos(rot)], 1)
            m = np.zeros((res, res), np.uint8)
            P.wrap_fill(m, pts, 255)
            mf = m.astype(np.float32) / 255.0
            t = r.random()
            col = c[0] * (0.9 + 0.15 * r.random()) if t > 0.2 else PAL["stone_grey"][0]
            P.lay(mf, col)
            # polished lit top-left crown (cel shape)
            top = np.stack([cx - rx * 0.25 + np.cos(ang) * rx * 0.55, cy - ry * 0.25 + np.sin(ang) * ry * 0.5], 1)
            tm = np.zeros((res, res), np.uint8)
            P.wrap_fill(tm, top, 255)
            P.lay(tm.astype(np.float32) / 255.0 * mf, c[3], 0.65)
            # shadow side crescent + ink on the lower edge only
            P.wrap_poly(ink, pts[1:6], 255, max(1, round(res / 600)))
            x += L
        y0 += h
    P.ink_lines(ink, amount=0.85)
    P.grain(0.03)
    P.save(name, out)


# ---------------------------------------------------------------- plaster (intonaco)
def paint_plaster(res, out, name="drawn_plaster.png", seed=41, tile_m=3.0):
    """Lime plaster over rubble: flat warm base, large cel patches of wash, spalled holes showing the
    stone underneath (ink on their upper/shadow lip only), hairline cracks, rain streaks: 3 m tile."""
    P = Painter(res, seed)
    r = P.rng
    pxm = res / tile_m
    base, sh, deep, light = hexc("#c9b593"), hexc("#a8936f"), hexc("#6e5c46"), hexc("#e0cfaa")
    P.img[:] = base
    # big wash patches (2 tones, hard brushed edges) - kept low-contrast so it reads as lime wash,
    # not camouflage (critique r1)
    P.lay(P.brushy(P.fbm(3, seed + 1), 0.60, seed + 2, 0.06, 10), light, 0.30)
    P.lay(P.brushy(P.fbm(3, seed + 3), 0.66, seed + 4, 0.06, 10), sh, 0.28)
    ink = np.zeros((res, res), np.uint8)
    # spalls: plaster fallen off -> stone patch, ink on top edge (few, irregular, wider than tall)
    st = PAL["stone"]
    for i in range(int(r.integers(2, 4))):
        cx, cy = r.uniform(0, res), r.uniform(0, res)
        rx, ry = r.uniform(0.22, 0.40) * pxm, r.uniform(0.09, 0.16) * pxm
        ang = np.linspace(0, np.pi * 2, 14, endpoint=False)
        pr = r.uniform(0.6, 1.15, 14)
        pts = np.stack([cx + np.cos(ang) * rx * pr, cy + np.sin(ang) * ry * pr], 1)
        m = np.zeros((res, res), np.uint8)
        P.wrap_fill(m, pts, 255)
        mf = m.astype(np.float32) / 255.0
        P.lay(mf, st[1])
        # a few stone joints inside the spall
        jm = np.zeros((res, res), np.uint8)
        for k in range(3):
            y = cy + (k - 1) * ry * 0.6
            P.wrap_poly(jm, np.array([[cx - rx, y], [cx + rx, y + r.uniform(-3, 3)]]), 255, max(1, res // 500))
        P.lay((jm.astype(np.float32) / 255.0) * mf, st[2], 0.9)
        # ink on the upper lip (shadow side of the plaster edge)
        P.wrap_poly(ink, pts[8:14], 255, max(1, round(res / 420)))
    # hairline cracks: short tapering polylines
    for i in range(int(r.integers(5, 9))):
        x, y = r.uniform(0, res), r.uniform(0, res)
        pts = [[x, y]]
        a = r.uniform(0, np.pi * 2)
        for k in range(int(r.integers(4, 8))):
            a += r.uniform(-0.6, 0.6)
            x += np.cos(a) * r.uniform(0.04, 0.10) * pxm
            y += np.sin(a) * r.uniform(0.04, 0.10) * pxm
            pts.append([x, y])
        P.wrap_poly(ink, np.array(pts), 160, 1)
    P.ink_lines(ink, amount=0.85)
    P.streaks(0.10, seed + 9, vertical=True)
    P.grain(0.03)
    P.save(name, out)


# ---------------------------------------------------------------- wood: planks, doors, shutters
def paint_wood(res, out, name="drawn_wood.png", seed=51, tile_m=1.6):
    """Vertical oak planks: plank colour shapes, 1-2 grain strokes per plank, inked plank gaps, a few
    knots, darker weathered foot. 1.6 m tile."""
    P = Painter(res, seed)
    r = P.rng
    pxm = res / tile_m
    base, sh, deep, light = hexc("#6b4a30"), hexc("#553a26"), hexc("#35241a"), hexc("#8c6744")
    P.img[:] = base
    ink = np.zeros((res, res), np.uint8)
    x = 0.0
    while x < res - 1:
        w = min(r.uniform(0.16, 0.26) * pxm, res - x)
        tone = r.random()
        col = light if tone > 0.75 else (sh if tone < 0.3 else base)
        m = np.zeros((res, res), np.float32)
        m[:, int(x):int(x + w)] = 1.0
        P.lay(m, col, 0.7)
        # lit left edge sliver
        m2 = np.zeros((res, res), np.float32)
        m2[:, int(x) + 2:int(x + max(3, w * 0.12))] = 1.0
        P.lay(m2, light, 0.45)
        # grain strokes
        for g in range(int(r.integers(1, 3))):
            gx = x + r.uniform(0.25, 0.75) * w
            ys = np.linspace(0, res, 24)
            xs = gx + np.sin(ys / res * np.pi * 2 * r.integers(1, 3) + r.uniform(0, 6)) * w * 0.08
            P.wrap_poly(ink, np.stack([xs, ys], 1), 110, 1)
        # knot
        if r.random() < 0.5:
            kx, ky = x + r.uniform(0.3, 0.7) * w, r.uniform(0, res)
            cv2.ellipse(ink, (int(kx), int(ky)), (int(w * 0.12), int(w * 0.2)), 0, 0, 360, 200, max(1, res // 600), cv2.LINE_AA)
        # gap ink
        P.wrap_poly(ink, np.array([[x, 0], [x, res]]), 255, max(2, round(res / 300)))
        x += w
    P.lay(P.brushy(P.fbm(5, seed + 3), 0.72, seed + 4, 0.08), deep, 0.22)
    P.ink_lines(ink, amount=0.9)
    P.streaks(0.10, seed + 7, vertical=True)
    P.grain(0.03)
    P.save(name, out)


# ---------------------------------------------------------------- roof: coppi (cotto)
def paint_roof(res, out, name="drawn_roof_coppi.png", seed=61, tile_m=2.0):
    """Coppi rows seen from above/side: alternating convex tile rows with a lit crown, shadowed
    trough and an inked lower lip on every course; a few replaced paler tiles and lichen. 2 m tile."""
    P = Painter(res, seed)
    r = P.rng
    pxm = res / tile_m
    base, sh, deep, light = hexc("#9a5a3a"), hexc("#7a432c"), hexc("#4a2a1e"), hexc("#c27a50")
    P.img[:] = sh
    ink = np.zeros((res, res), np.uint8)
    col_w = 0.24 * pxm
    n_cols = max(4, int(round(res / col_w)))
    col_w = res / n_cols
    course = 0.36 * pxm
    n_rows = max(2, int(round(res / course)))
    course = res / n_rows
    for j in range(n_rows):
        y0 = j * course
        row_k = r.uniform(0.9, 1.06)
        for i in range(n_cols):
            x0 = i * col_w + (col_w * 0.5 if j % 2 else 0.0) + r.uniform(-0.04, 0.04) * col_w
            c = base * r.uniform(0.92, 1.06) * row_k
            if r.random() < 0.06:
                c = hexc("#b98060")   # replaced tile
            # convex coppo: rounded top end, slightly tapering
            ang = np.linspace(np.pi, 0, 9)
            top = np.stack([x0 + col_w * 0.5 + np.cos(ang) * col_w * 0.44, y0 + 2 - np.sin(ang) * course * 0.10], 1)
            pts = np.concatenate([top, [[x0 + col_w * 0.97, y0 + course * 1.02], [x0 + col_w * 0.03, y0 + course * 1.02]]])
            m = np.zeros((res, res), np.uint8)
            P.wrap_fill(m, pts, 255)
            mf = m.astype(np.float32) / 255.0
            P.lay(mf, c)
            # lit crown (key light from upper left) and shadowed right flank
            crown = np.array([[x0 + col_w * 0.18, y0 + 3], [x0 + col_w * 0.46, y0 + 3], [x0 + col_w * 0.50, y0 + course], [x0 + col_w * 0.22, y0 + course]])
            cm = np.zeros((res, res), np.uint8)
            P.wrap_fill(cm, crown, 255)
            P.lay(cm.astype(np.float32) / 255.0, light, 0.55)
            flank = np.array([[x0 + col_w * 0.72, y0 + 3], [x0 + col_w * 0.92, y0 + 3], [x0 + col_w * 0.97, y0 + course], [x0 + col_w * 0.76, y0 + course]])
            fm = np.zeros((res, res), np.uint8)
            P.wrap_fill(fm, flank, 255)
            P.lay(fm.astype(np.float32) / 255.0, sh, 0.7)
            P.wrap_poly(ink, np.array([[x0 + col_w * 0.97, y0 + 2], [x0 + col_w * 0.98, y0 + course]]), 170, max(1, res // 700))
        # inked lower lip of the course above + shadow band
        band = np.zeros((res, res), np.float32)
        band[int(y0):int(y0 + course * 0.12)] = 1.0
        P.lay(band, deep, 0.55)
        P.wrap_poly(ink, np.array([[0, y0 + 1], [res, y0 + 1]]), 255, max(2, round(res / 340)))
    P.lay(P.brushy(P.fbm(5, seed + 3), 0.70, seed + 4, 0.12), PAL["lichen"][1], 0.45)
    P.ink_lines(ink, amount=0.85)
    P.grain(0.03)
    P.save(name, out)


def paint_door(res, out, name="drawn_door.png", seed=71):
    """One whole board leaf (NOT tileable; mapped once per door leaf / shutter via drawn_local): vertical
    oak planks with inked gaps and grain, three ledges (lit top edge, ink beneath), iron strap hinges
    with nail heads, a weathered darker foot and an ink border. Painted on a square canvas, saved
    at 1:2 (leaves are ~1:3; the shader stretches it over the leaf)."""
    P = Painter(res, seed)
    r = P.rng
    base, sh, deep, light = hexc("#6b4a30"), hexc("#553a26"), hexc("#35241a"), hexc("#8c6744")
    iron, iron_l = hexc("#2a2626"), hexc("#5a5450")
    P.img[:] = base
    ink = np.zeros((res, res), np.uint8)
    n_pl = int(r.integers(4, 6))
    xs = np.linspace(0, res, n_pl + 1)
    for i in range(n_pl):
        x0, x1 = xs[i], xs[i + 1]
        w = x1 - x0
        tone = r.random()
        m = np.zeros((res, res), np.float32)
        m[:, int(x0):int(x1)] = 1.0
        P.lay(m, light if tone > 0.78 else (sh if tone < 0.35 else base), 0.65)
        m2 = np.zeros((res, res), np.float32)
        m2[:, int(x0) + 3:int(x0 + max(6, w * 0.1))] = 1.0
        P.lay(m2, light, 0.4)
        for g in range(int(r.integers(1, 3))):
            gx = x0 + r.uniform(0.3, 0.7) * w
            ys = np.linspace(0, res, 24)
            gxs = gx + np.sin(ys / res * np.pi * 2 * r.integers(1, 3) + r.uniform(0, 6)) * w * 0.07
            cv2.polylines(ink, [np.stack([gxs, ys], 1).astype(np.int32)], False, 110, 2, cv2.LINE_AA)
        if i > 0:
            cv2.line(ink, (int(x0), 0), (int(x0), res), 255, max(4, res // 160), cv2.LINE_AA)
    # ledges (battens) across the back show as raised boards on the face
    for yc in (0.13, 0.5, 0.86):
        y0, y1 = int((yc - 0.035) * res), int((yc + 0.035) * res)
        m = np.zeros((res, res), np.float32)
        m[y0:y1, :] = 1.0
        P.lay(m, sh, 0.9)
        m[:] = 0
        m[y0:y0 + max(3, res // 120), :] = 1.0
        P.lay(m, light, 0.7)
        cv2.line(ink, (0, y1), (res, y1), 255, max(3, res // 200), cv2.LINE_AA)
        # strap hinge from the hinge side, tapering to a rounded end, nails along it
        hy = (y0 + y1) // 2
        L = int(res * r.uniform(0.55, 0.7))
        hw = (y1 - y0) * 0.32
        pts = np.array([[0, hy - hw], [L, hy - hw * 0.55], [L + hw * 0.6, hy], [L, hy + hw * 0.55], [0, hy + hw]], np.int32)
        hm = np.zeros((res, res), np.uint8)
        cv2.fillPoly(hm, [pts], 255, cv2.LINE_AA)
        P.lay(hm.astype(np.float32) / 255.0, iron, 1.0)
        lm = np.zeros((res, res), np.float32)
        lm[int(hy - hw):int(hy - hw * 0.6), 0:L] = 1.0
        P.lay(lm, iron_l, 0.6)
        cv2.polylines(ink, [pts], True, 200, 2, cv2.LINE_AA)
        for nx in np.linspace(res * 0.06, L * 0.95, 5):
            cv2.circle(ink, (int(nx), hy), max(3, res // 170), 255, -1, cv2.LINE_AA)
        # clinched nail heads along the ledge on the other planks
        for nx in xs[1:-1] + (xs[1] - xs[0]) * 0.5:
            if nx > L + hw:
                cv2.circle(ink, (int(nx), hy), max(3, res // 190), 230, -1, cv2.LINE_AA)
    # weathered foot: rain splash and rot, dry-brushed
    foot = np.zeros((res, res), np.float32)
    foot[int(res * 0.9):, :] = 1.0
    P.lay(foot * P.brushy(P.fbm(6, seed + 9), 0.35, seed + 10, 0.2), deep, 0.55)
    P.lay(P.brushy(P.fbm(5, seed + 3), 0.74, seed + 4, 0.08), deep, 0.2)
    P.ink_lines(ink, amount=0.9)
    P.streaks(0.10, seed + 7, vertical=True)
    # ink border round the whole leaf
    b = max(6, res // 90)
    bm = np.zeros((res, res), np.float32)
    bm[:b, :] = bm[-b:, :] = 1.0
    bm[:, :b] = bm[:, -b:] = 1.0
    P.lay(bm, INK, 0.85)
    P.grain(0.03)
    a = (np.clip(P.img, 0, 1) * 255 + 0.5).astype(np.uint8)
    a = cv2.resize(a, (res // 2, res), interpolation=cv2.INTER_AREA)
    p = os.path.join(out, name)
    Image.fromarray(a).save(p)
    print("PAINTED", p, a.shape)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--res", type=int, default=1024)
    ap.add_argument("--only", default="wall,tower,ground,cobble,plaster,wood,roof,door")
    ap.add_argument("--out", default=OUT)
    a = ap.parse_args()
    os.makedirs(a.out, exist_ok=True)
    only = a.only.split(",")
    if "wall" in only:
        paint_wall(a.res, a.out)
    if "tower" in only:
        # towers / town wall: greyer travertine-limestone mix, bigger courses
        paint_wall(a.res, a.out, "drawn_wall_town.png", "stone", seed=13, tile_m=3.6)
    if "ground" in only:
        paint_ground(a.res, a.out)
    if "cobble" in only:
        paint_cobble(a.res, a.out)
    if "plaster" in only:
        paint_plaster(a.res, a.out)
    if "wood" in only:
        paint_wood(a.res, a.out)
    if "roof" in only:
        paint_roof(a.res, a.out)
    if "door" in only:
        paint_door(a.res, a.out)


if __name__ == "__main__":
    main()
