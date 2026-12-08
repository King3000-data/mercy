"""Painted texture for cowl_drawn.glb (u around the neck roll, v around the tube; the hood bag uses the middle).
Woad-navy outer wool (bible #2b3249 family) with painted fold shadows and a few ink fold lines, oatmeal undyed
lining (#bfa983) showing on the rolled edge.   py -3.12 make_cowl_tex.py <out.png>"""
import sys
import numpy as np
from PIL import Image

W, H = 512, 256
u = (np.arange(W, dtype=np.float32) + 0.5) / W
v = (np.arange(H, dtype=np.float32) + 0.5) / H
V, U = np.meshgrid(v, u, indexing="ij")
V = 1.0 - V     # glTF flips v: image rows run opposite to the Blender UV v the mesh script writes
hx = lambda s: np.array([int(s[i:i + 2], 16) for i in (1, 3, 5)], np.float32) / 255
outer, shade, light, lining, lin_sh, ink = (hx("#33406a"), hx("#262f50"), hx("#4c5f86"), hx("#2a3354"),
                                            hx("#1c2238"), hx("#14141c"))
img = np.empty((H, W, 3), np.float32)
img[:] = outer
# lining on the rolled-over edge (top/inner part of the tube)
lin = (V > 0.10) & (V < 0.38) & (np.abs(U - 0.5) < 0.17)
img[lin] = lining
img[lin & (np.sin(U * np.pi * 2 * 9) > 0.55)] = lin_sh
# painted fold shadows: broad flat shapes, not noise
fold = np.sin(U * np.pi * 2 * 7 + np.sin(V * 6) * 0.6)
img[~lin & (fold > 0.45)] = shade
img[~lin & (fold < -0.75) & (V > 0.55) & (V < 0.8)] = light
# sparse ink fold lines
inkm = ~lin & (np.abs(fold - 0.45) < 0.035) & (V > 0.45)
img[inkm] = ink
img[(V > 0.93) & ~lin] = ink                      # dark ink hem on the shoulder drape
img[(U > 0.96) & (V < 0.06)] = hx("#8d8a86")      # iron clasp (sampled by the clasp ring)
edge = ((np.abs(V - 0.10) < 0.008) | (np.abs(V - 0.38) < 0.008)) & (np.abs(U - 0.5) < 0.17)
img[edge] = ink
Image.fromarray((np.clip(img, 0, 1) * 255 + 0.5).astype(np.uint8)).save(sys.argv[1])
print("saved", sys.argv[1])
