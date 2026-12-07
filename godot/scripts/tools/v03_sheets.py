"""v0.3 report sheets: glitch before/after (release-v02c vs new autotest shots) + drawn world A/B.
   py -3.12 v03_sheets.py <new_shots_dir> <look_dir> <out_dir>"""
import os
import sys
from PIL import Image, ImageDraw

new, look, out = sys.argv[1:4]
REL = os.path.join(os.path.dirname(__file__), '..', '..', 'docs', 'shots', 'release-v02c')
os.makedirs(out, exist_ok=True)


def label(dr, x, y, t):
    dr.rectangle((x, y, x + 8 + 7 * len(t), y + 22), fill=(0, 0, 0))
    dr.text((x + 5, y + 5), t, fill=(255, 255, 255))


rows = ['slice_02_tomas_dialogue.png', 'slice_05_remnant_fight.png', 'slice_07_demon_manifestation.png']
W, H = 800, 450
s = Image.new('RGB', (W * 2, H * len(rows)), 'white')
dr = ImageDraw.Draw(s)
for i, f in enumerate(rows):
    for j, (d, t) in enumerate(((REL, 'v0.2c'), (new, 'v0.3'))):
        p = os.path.join(d, f)
        if os.path.exists(p):
            s.paste(Image.open(p).convert('RGB').resize((W, H)), (j * W, i * H))
        label(dr, j * W, i * H, f'{t}  {f[:-4]}')
s.save(os.path.join(out, 'glitch_before_after.png'))
print('SHEET glitch_before_after.png')

st = ['a_gate', 'b_porta', 'c_street', 'd_tomas', 'e_piazza', 'f_lane', 'g_wall']
cols = [c for c in sys.argv[4:]] or ['painted', 'drawn_r4']
s = Image.new('RGB', (W * len(cols), H * len(st)), 'white')
dr = ImageDraw.Draw(s)
for i, k in enumerate(st):
    for j, c in enumerate(cols):
        p = os.path.join(look, c, k + '.png')
        if os.path.exists(p):
            s.paste(Image.open(p).convert('RGB').resize((W, H)), (j * W, i * H))
        label(dr, j * W, i * H, f'{c}  {k}')
s.save(os.path.join(out, 'drawn_world_before_after.png'))
print('SHEET drawn_world_before_after.png')
