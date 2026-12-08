"""Montage of generated images: py -3.12 montage.py out.png name1 name2 ... (from out/, 384px tiles)"""
import sys
from PIL import Image, ImageDraw
out, names = sys.argv[1], sys.argv[2:]
T = 384
cols = min(4, len(names))
rows = (len(names) + cols - 1) // cols
m = Image.new("RGB", (cols * T, rows * (T + 18)), (30, 30, 30))
d = ImageDraw.Draw(m)
for i, n in enumerate(names):
    try:
        im = Image.open(f"out/{n}.png").convert("RGB").resize((T, T), Image.LANCZOS)
    except Exception:
        continue
    x, y = (i % cols) * T, (i // cols) * (T + 18)
    m.paste(im, (x, y + 18))
    d.text((x + 4, y + 3), n, fill=(255, 255, 200))
m.save(out)
