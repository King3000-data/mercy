"""v0.4 image tools for AI-generated art (all local, PIL+numpy).
  key   <in> <out> [--trim]           magenta (#FF00FF) background -> alpha, despill, optional trim
  tile  <in> <out> [size]             make a texture seamless (half-offset + edge cross-fade), resize
  sky   <in> <out>                    keep as RGB, resize to 4096 wide (no alpha)
  split <in> <outprefix> [minarea]    split a keyed sheet into separate alpha sprites by connected parts
"""
import sys
import numpy as np
from PIL import Image, ImageFilter


def key(src, dst, trim=False):
    im = Image.open(src).convert("RGB")
    a = np.asarray(im).astype(np.float32) / 255.0
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    # magenta-ness: r and b high, g low
    m = np.clip(np.minimum(r, b) - g, 0, 1)
    alpha = 1.0 - np.clip((m - 0.18) / 0.30, 0, 1)
    # despill: pull r,b toward g where partially magenta
    spill = np.clip(np.minimum(r, b) - g, 0, 1) * (1 - alpha * 0.0)
    lim = g + (np.maximum(r, b) - g) * 0.0
    r2 = np.where(alpha < 0.999, np.minimum(r, np.maximum(g, lim) + (r - g) * alpha * 0.6), r)
    b2 = np.where(alpha < 0.999, np.minimum(b, np.maximum(g, lim) + (b - g) * alpha * 0.6), b)
    out = np.dstack([r2, g, b2, alpha])
    img = Image.fromarray((out * 255).astype(np.uint8), "RGBA")
    # 1 px erosion of alpha removes the magenta fringe
    al = img.getchannel("A").filter(ImageFilter.MinFilter(3))
    img.putalpha(al)
    if trim:
        bb = img.getchannel("A").point(lambda v: 255 if v > 8 else 0).getbbox()
        if bb:
            img = img.crop(bb)
    img.save(dst)
    print("KEY", dst, img.size, "opaque%%=%.1f" % (100 * (np.asarray(img.getchannel("A")) > 128).mean()))


def _cut_wrap_x(a, B):
    """Make a (H,W,3) image wrap left-right: drop the first B columns and merge the last B columns
    with them along the minimum-error vertical path (image quilting); returns (H, W-B, 3)."""
    H, W, _ = a.shape
    o = a[:, B:].copy()
    L = a[:, W - B:]          # continues the content on its left (inside o)
    R = a[:, :B]              # continues into o's first column across the wrap
    e = ((L - R) ** 2).sum(-1)
    cost = e.copy()
    for y in range(1, H):
        prev = cost[y - 1]
        best = np.minimum(prev, np.minimum(np.r_[prev[1:], np.inf], np.r_[np.inf, prev[:-1]]))
        cost[y] += best
    path = np.zeros(H, int)
    path[-1] = int(np.argmin(cost[-1]))
    for y in range(H - 2, -1, -1):
        x = path[y + 1]
        lo, hi = max(0, x - 1), min(B, x + 2)
        path[y] = lo + int(np.argmin(cost[y, lo:hi]))
    xs = np.arange(B)[None, :]
    w = np.clip((xs - path[:, None]) / 3.0 + 0.5, 0, 1)[..., None]   # 3 px feather across the cut
    o[:, W - 2 * B:] = L * (1 - w) + R * w
    return o


def tile(src, dst, size=1024):
    im = Image.open(src).convert("RGB")
    s = min(im.size)
    im = im.crop(((im.width - s) // 2, (im.height - s) // 2, (im.width - s) // 2 + s, (im.height - s) // 2 + s))
    a = np.asarray(im).astype(np.float32)
    B = s // 8
    a = _cut_wrap_x(a, B)
    a = _cut_wrap_x(a.transpose(1, 0, 2), B).transpose(1, 0, 2)
    out = a
    img = Image.fromarray(np.clip(out, 0, 255).astype(np.uint8)).resize((size, size), Image.LANCZOS)
    img.save(dst)
    # seam check: mean abs diff across the wrap vs inside
    o = np.asarray(img).astype(np.float32)
    wrap = np.abs(o[:, 0] - o[:, -1]).mean() + np.abs(o[0] - o[-1]).mean()
    inner = np.abs(o[:, size // 2] - o[:, size // 2 - 1]).mean() + np.abs(o[size // 2] - o[size // 2 - 1]).mean()
    print("TILE", dst, img.size, "wrap_diff=%.1f inner_diff=%.1f" % (wrap, inner))


def sky(src, dst):
    im = Image.open(src).convert("RGB")
    w = 4096
    im = im.resize((w, int(im.height * w / im.width)), Image.LANCZOS)
    im.save(dst)
    print("SKY", dst, im.size)


def split(src, prefix, minarea=4000):
    from collections import deque
    img = Image.open(src).convert("RGBA")
    al = np.asarray(img.getchannel("A")) > 40
    # dilate so leaves of one plant join
    small = Image.fromarray((al * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(15))
    m = np.asarray(small) > 0
    lab = np.zeros(m.shape, np.int32)
    n = 0
    H, W = m.shape
    boxes = []
    for y in range(0, H, 2):
        for x in range(0, W, 2):
            if m[y, x] and lab[y, x] == 0:
                n += 1
                q = deque([(y, x)])
                lab[y, x] = n
                x0 = x1 = x
                y0 = y1 = y
                cnt = 0
                while q:
                    cy, cx = q.popleft()
                    cnt += 1
                    x0, x1, y0, y1 = min(x0, cx), max(x1, cx), min(y0, cy), max(y1, cy)
                    for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                        ny, nx = cy + dy, cx + dx
                        if 0 <= ny < H and 0 <= nx < W and m[ny, nx] and lab[ny, nx] == 0:
                            lab[ny, nx] = n
                            q.append((ny, nx))
                if cnt >= minarea:
                    boxes.append((x0, y0, x1 + 1, y1 + 1, n))
    boxes.sort()
    for i, (x0, y0, x1, y1, k) in enumerate(boxes):
        sub = img.crop((x0, y0, x1, y1))
        mask = Image.fromarray(((lab[y0:y1, x0:x1] == k) * 255).astype(np.uint8))
        a = Image.fromarray(np.minimum(np.asarray(sub.getchannel("A")), np.asarray(mask)))
        sub.putalpha(a)
        p = "%s_%d.png" % (prefix, i)
        sub.save(p)
        print("PART", p, sub.size)


def grade(src, dst, sat=0.75, val=0.92):
    from PIL import ImageEnhance
    im = Image.open(src)
    mode = im.mode
    rgb = im.convert("RGB")
    rgb = ImageEnhance.Color(rgb).enhance(sat)
    rgb = ImageEnhance.Brightness(rgb).enhance(val)
    if mode == "RGBA":
        rgb.putalpha(im.getchannel("A"))
    rgb.save(dst)
    print("GRADE", dst, sat, val)


if __name__ == "__main__":
    c = sys.argv[1]
    if c == "grade":
        grade(sys.argv[2], sys.argv[3], float(sys.argv[4]), float(sys.argv[5]))
    elif c == "key":
        key(sys.argv[2], sys.argv[3], "--trim" in sys.argv)
    elif c == "tile":
        tile(sys.argv[2], sys.argv[3], int(sys.argv[4]) if len(sys.argv) > 4 else 1024)
    elif c == "sky":
        sky(sys.argv[2], sys.argv[3])
    elif c == "split":
        split(sys.argv[2], sys.argv[3], int(sys.argv[4]) if len(sys.argv) > 4 else 4000)
