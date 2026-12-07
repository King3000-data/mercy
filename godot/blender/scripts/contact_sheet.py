import sys, os
from PIL import Image
R = r"C:/Projects/Personal/Games/mercy/godot/blender/renders"
char = sys.argv[1]; suf = sys.argv[2] if len(sys.argv) > 2 else ""
views = ["front", "q34", "side", "back"]
ims = [Image.open(os.path.join(R, f"{char}{suf}_{v}.png")).convert("RGB") for v in views]
faces = [Image.open(os.path.join(R, f"{char}_{n}{suf}.png")).convert("RGB") for n in ("face", "face_side")]
H = 900
ims = [i.resize((int(i.width * H / i.height), H)) for i in ims]
faces = [f.resize((H // 2, H // 2)) for f in faces]
W = sum(i.width for i in ims) + H // 2
sheet = Image.new("RGB", (W, H), (10, 10, 10))
x = 0
for i in ims:
    sheet.paste(i, (x, 0)); x += i.width
sheet.paste(faces[0], (x, 0)); sheet.paste(faces[1], (x, H // 2))
out = os.path.join(R, f"{char}{suf}_sheet.png")
sheet.save(out); print(out)
