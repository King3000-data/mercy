"""Build A/B sheets from look_ab.sh captures: rows = stations, columns = worlds/rounds.
   py -3.12 look_sheet.py <lookdir> <out_prefix> <colA> <colB> [...]"""
import sys, os
from PIL import Image, ImageDraw
d, pref, cols = sys.argv[1], sys.argv[2], sys.argv[3:]
st = ['a_gate', 'b_porta', 'c_street', 'd_tomas', 'e_piazza', 'f_lane', 'g_wall']
W, H = 800, 450
for part, rows in (('top', st[:4]), ('bot', st[4:])):
    s = Image.new('RGB', (W * len(cols), H * len(rows)), 'white')
    dr = ImageDraw.Draw(s)
    for i, k in enumerate(rows):
        for j, c in enumerate(cols):
            p = os.path.join(d, c, k + '.png')
            if os.path.exists(p):
                s.paste(Image.open(p).convert('RGB').resize((W, H)), (j * W, i * H))
            dr.rectangle((j * W, i * H, j * W + 200, i * H + 22), fill=(0, 0, 0))
            dr.text((j * W + 6, i * H + 5), f'{c} / {k}', fill=(255, 255, 255))
    s.save(f'{pref}_{part}.png')
    print('SHEET', f'{pref}_{part}.png')
