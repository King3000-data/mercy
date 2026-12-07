"""Portrait contact sheet over a mid-grey: python portrait_sheet.py <char>"""
import sys, os
from PIL import Image, ImageDraw
char = sys.argv[1]
d = rf"C:/Projects/Personal/Games/mercy/godot/assets/characters/{char}/portraits"
ex = ["neutral", "grief", "anger", "fear", "resolve", "prayer"]
S = 400
sheet = Image.new("RGB", (S * 6, S + 20), (70, 66, 62))
dr = ImageDraw.Draw(sheet)
for i, e in enumerate(ex):
    p = os.path.join(d, e + ".png")
    if not os.path.exists(p):
        continue
    im = Image.open(p).convert("RGBA").resize((S, S))
    sheet.paste(im, (i * S, 0), im)
    dr.text((i * S + 6, S + 4), e, fill=(255, 255, 255))
out = rf"C:/Projects/Personal/Games/mercy/godot/blender/renders/{char}_portraits_sheet.png"
sheet.save(out); print(out)
