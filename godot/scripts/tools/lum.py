"""Luminance stats for gameplay shots. usage: lum.py img...  (prints per image + mean)"""
import sys
import numpy as np
from PIL import Image

rows = []
for p in sys.argv[1:]:
    a = np.asarray(Image.open(p).convert("RGB")).astype(np.float32)
    y = 0.299 * a[..., 0] + 0.587 * a[..., 1] + 0.114 * a[..., 2]
    h = y.shape[0]
    r = (y.mean(), (y < 30).mean() * 100, (y < 60).mean() * 100, y[int(h * 0.66):].mean(), y[: int(h * 0.18)].mean())
    rows.append(r)
    print("%-40s mean=%5.1f  <30=%4.1f%%  <60=%4.1f%%  lower3rd=%5.1f  top18%%=%5.1f" % ((p.replace("\\", "/").split("/")[-1],) + r))
m = np.mean(np.array(rows), axis=0)
print("%-40s mean=%5.1f  <30=%4.1f%%  <60=%4.1f%%  lower3rd=%5.1f  top18%%=%5.1f" % (("ALL",) + tuple(m)))
