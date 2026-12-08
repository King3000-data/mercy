"""Contact sheet of the installed HUD faces: rows = looks, columns = tier, tier ouch ... (as seen in the medallion).
py -3.12 matrix.py [src_dir=fit] [out=hud_matrix.png]"""
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont

SRC = sys.argv[1] if len(sys.argv) > 1 else "fit"
OUT = sys.argv[2] if len(sys.argv) > 2 else "hud_matrix.png"
PATHS = ["light", "neutral", "dark", "penitent"]
TIERS = ["healthy", "strained", "distressed", "critical"]
C, PAD, LW, TH = 200, 10, 110, 30
try:
    font = ImageFont.truetype("arial.ttf", 15)
except Exception:
    font = ImageFont.load_default()
W = LW + 8 * (C + PAD)
H = TH + 4 * (C + PAD)
sheet = Image.new("RGB", (W, H), (34, 30, 28))
d = ImageDraw.Draw(sheet)
yy, xx = np.mgrid[0:C, 0:C]
r = np.hypot(xx - C / 2 + 0.5, yy - C / 2 + 0.5) / C
mask = Image.fromarray((np.clip((0.5 - r) / 0.01, 0, 1) * 255).astype(np.uint8))
ground = np.zeros((C, C, 3), np.float32)
for k, (a, b) in enumerate(zip([0.05, 0.09, 0.22], [0.02, 0.03, 0.08])):
    ground[..., k] = (a + (b - a) * np.clip(r * 2, 0, 1)) * 255
ground = Image.fromarray(ground.astype(np.uint8)).convert("RGBA")
for j, t in enumerate(TIERS):
    for k, suf in enumerate(["", "_ouch"]):
        x = LW + (2 * j + k) * (C + PAD)
        d.text((x + 6, 8), t + (" OUCH" if suf else ""), fill=(240, 210, 140), font=font)
for i, p in enumerate(PATHS):
    y = TH + i * (C + PAD)
    d.text((10, y + C // 2 - 8), p, fill=(240, 210, 140), font=font)
    for j, t in enumerate(TIERS):
        for k, suf in enumerate(["", "_ouch"]):
            x = LW + (2 * j + k) * (C + PAD)
            try:
                f = Image.open(f"{SRC}/{p}_{t}{suf}.png").convert("RGBA").resize((C, C), Image.LANCZOS)
            except Exception:
                try:
                    f = Image.open(f"{SRC}/{p}/{t}{suf}.png").convert("RGBA").resize((C, C), Image.LANCZOS)
                except Exception:
                    d.rectangle([x, y, x + C, y + C], outline=(200, 40, 40), width=3)
                    d.text((x + 60, y + C // 2), "MISSING", fill=(220, 60, 60), font=font)
                    continue
            g = ground.copy()
            g.alpha_composite(f)
            sheet.paste(g.convert("RGB"), (x, y), mask)
            d.ellipse([x, y, x + C - 1, y + C - 1], outline=(200, 160, 70), width=4)
sheet.save(OUT)
print("wrote", OUT, sheet.size)
