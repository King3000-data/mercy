"""Grid of retarget screenshots: python shot_grid.py <dir> <prefix> <out.png>"""
import sys, os, glob
from PIL import Image, ImageDraw
d, prefix, out = sys.argv[1:4]
fs = sorted(glob.glob(os.path.join(d, prefix + "_*.png")))
ims = [Image.open(f).convert("RGB") for f in fs]
S = 360
cols = 5
rows = (len(ims) + cols - 1) // cols
th = [im.resize((S, int(im.height * S / im.width))) for im in ims]
h = th[0].height if th else S
sheet = Image.new("RGB", (cols * S, rows * (h + 18)), (0, 0, 0))
dr = ImageDraw.Draw(sheet)
for i, (im, f) in enumerate(zip(th, fs)):
    x, y = (i % cols) * S, (i // cols) * (h + 18)
    sheet.paste(im, (x, y))
    dr.text((x + 4, y + h + 2), os.path.basename(f)[len(prefix) + 1:-4], fill=(255, 255, 255))
sheet.save(out)
print(out, len(ims))
