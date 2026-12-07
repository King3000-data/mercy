"""Painted strip texture for hair_drawn.glb (v = root -> tip along each lock, u = around it).
Root dark, a broken cool sheen band a third of the way down (one band across the whole head, BC-style),
tips a touch warmer/lighter where the rim catches them.   py -3.12 make_hair_tex.py <out.png>"""
import sys
import numpy as np
from PIL import Image

W, H = 64, 256
base = np.array([0x2a, 0x21, 0x24], np.float32) / 255
root = np.array([0x14, 0x0e, 0x12], np.float32) / 255
sheen = np.array([0x5a, 0x55, 0x72], np.float32) / 255
tip = np.array([0x3a, 0x2c, 0x2c], np.float32) / 255
v = (np.arange(H, dtype=np.float32) + 0.5) / H
u = (np.arange(W, dtype=np.float32) + 0.5) / W
V, U = np.meshgrid(v, u, indexing="ij")
img = np.empty((H, W, 3), np.float32)
img[:] = base
r = np.clip((0.2 - V) / 0.14, 0, 1)[..., None]
img = img * (1 - r) + root * r
# sheen: hard-edged band, broken by a few strand gaps across u
gap = (np.sin(U * np.pi * 2 * 3 + 0.7) > 0.75)
band = (V > 0.30) & (V < 0.40) & ~gap
img[band] = img[band] * 0.25 + sheen * 0.75
thin = (V > 0.42) & (V < 0.45) & (np.sin(U * np.pi * 2 * 2) > 0.3)
img[thin] = img[thin] * 0.5 + sheen * 0.5
t = np.clip((V - 0.8) / 0.15, 0, 1)[..., None]
img = img * (1 - t * 0.6) + tip * t * 0.6
Image.fromarray((np.clip(img, 0, 1) * 255 + 0.5).astype(np.uint8)).save(sys.argv[1])
print("saved", sys.argv[1])
