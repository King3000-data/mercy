"""Contact sheet of every texture in godot/assets/textures (albedo over checker) -> PNG.
    py godot/blender/environment/scripts/texture_contact_sheet.py [out.png] [pack ...]
"""
import glob, os, sys
from PIL import Image, ImageDraw

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", ".."))
T = os.path.join(ROOT, "assets", "textures")
out = sys.argv[1] if len(sys.argv) > 1 and sys.argv[1].endswith(".png") else os.path.join(ROOT, "docs", "shots", "env_texture_packs.png")
packs = [a for a in sys.argv[1:] if not a.endswith(".png")] or sorted(os.listdir(T))
items = []
for p in packs:
    for d in sorted(glob.glob(os.path.join(T, p, "*"))):
        if not os.path.isdir(d):
            continue
        f = (glob.glob(os.path.join(d, "*_albedo.*")) or glob.glob(os.path.join(d, "*_emit.*")))
        if f:
            items.append((p, os.path.basename(d), f[0]))
C, cols = 192, 8
rows = (len(items) + cols - 1) // cols
sheet = Image.new("RGB", (cols * C, rows * (C + 18)), (24, 24, 26))
dr = ImageDraw.Draw(sheet)
chk = Image.new("RGB", (C, C))
cd = ImageDraw.Draw(chk)
for y in range(0, C, 16):
    for x in range(0, C, 16):
        cd.rectangle([x, y, x + 15, y + 15], fill=(90, 90, 90) if (x + y) // 16 % 2 else (140, 140, 140))
for i, (p, n, f) in enumerate(items):
    im = Image.open(f)
    im = im.convert("RGBA").resize((C, C), Image.LANCZOS)
    tile = chk.copy()
    tile.paste(im, (0, 0), im)
    x, y = (i % cols) * C, (i // cols) * (C + 18)
    sheet.paste(tile, (x, y))
    dr.text((x + 3, y + C + 3), f"{p[:10]}/{n}"[:31], fill=(230, 230, 230))
os.makedirs(os.path.dirname(out), exist_ok=True)
sheet.save(out)
print(out, len(items))
