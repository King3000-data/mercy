"""Matte a gold-on-near-black logo to RGBA with a dark ink halo.
usage: logo_matte.py in.png out.png [width]
"""
import sys
import numpy as np
from PIL import Image, ImageFilter

src, dst = sys.argv[1], sys.argv[2]
width = int(sys.argv[3]) if len(sys.argv) > 3 else 2048
im = Image.open(src).convert("RGB")
a = np.asarray(im).astype(np.float32) / 255.0
h, w, _ = a.shape
# background estimate: median of border pixels
border = np.concatenate([a[:8].reshape(-1, 3), a[-8:].reshape(-1, 3), a[:, :8].reshape(-1, 3), a[:, -8:].reshape(-1, 3)])
bg = np.median(border, axis=0)
d = np.sqrt(((a - bg) ** 2).sum(-1))
alpha = np.clip((d - 0.035) / 0.16, 0, 1)
# un-mix the background from semi-transparent edge pixels
safe = np.maximum(alpha, 1e-3)[..., None]
col = np.clip((a - bg * (1 - alpha[..., None])) / safe, 0, 1)
col = np.where(alpha[..., None] > 0.02, col, 0.0)
# ink halo: dilated alpha in dark warm brown under the art
m = Image.fromarray((alpha * 255).astype(np.uint8))
halo = np.asarray(m.filter(ImageFilter.MaxFilter(7)).filter(ImageFilter.GaussianBlur(3))).astype(np.float32) / 255.0
halo = np.clip(halo * 0.85, 0, 1)
ink = np.array([0.07, 0.04, 0.03], np.float32)
out_a = alpha + halo * (1 - alpha)
out_c = (col * alpha[..., None] + ink * (halo * (1 - alpha))[..., None]) / np.maximum(out_a, 1e-3)[..., None]
rgba = np.dstack([np.clip(out_c, 0, 1), out_a])
img = Image.fromarray((rgba * 255).astype(np.uint8), "RGBA")
bb = img.getchannel("A").point(lambda v: 255 if v > 8 else 0).getbbox()
img = img.crop((max(bb[0] - 12, 0), max(bb[1] - 12, 0), min(bb[2] + 12, w), min(bb[3] + 12, h)))
img = img.resize((width, round(img.height * width / img.width)), Image.LANCZOS)
img.save(dst)
print("LOGO", dst, img.size, "bg", bg)
