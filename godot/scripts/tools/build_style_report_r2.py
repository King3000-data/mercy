"""Round-2 comparison sheets: Belmont's Curse reference | v0.2 (rejected) | v0.2b, plus a 4-shot grid.
References are internal criticism only (copyright KONAMI); never shipped in the game."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
root = Path(__file__).resolve().parents[2]
shots = root / 'docs/shots'
refs = Path('C:/Users/Jared King/AppData/Local/hermes/cache/scratch/style-belmont/refs')
font = ImageFont.truetype('C:/Windows/Fonts/arial.ttf', 20)
small = ImageFont.truetype('C:/Windows/Fonts/arial.ttf', 16)
W, H = 640, 360


def tile(path):
    im = Image.open(path).convert('RGB')
    im.thumbnail((W, H), Image.Resampling.LANCZOS)
    t = Image.new('RGB', (W, H), '#0d0b10')
    t.paste(im, ((W - im.width) // 2, (H - im.height) // 2))
    return t


rows = [
    ('gs_cv_1.jpg', 'style_gate_final.png', 'style_gate_r2.png', 'Gate approach: low lens, foreground lip, vista'),
    ('gs_cv_2.jpg', 'style_piazza_final.png', 'style_piazza_r2.png', 'Town: facade life, value range'),
    ('gs_whip_1.jpg', 'style_combat_final.png', 'style_combat_r2.png', 'Combat (real encounter, Remnant at the piazza)'),
    ('gs_boss_1.jpg', 'style_wallwalk_final.png', 'style_wallwalk_r2.png', 'Wall-walk: masonry wall top'),
]
heads = ["REFERENCE  Belmont's Curse (KONAMI)", 'MERCY v0.2 (rejected)', 'MERCY v0.2b (Round 2)']
out = Image.new('RGB', (W * 3 + 40, 50 + len(rows) * (H + 40) + 40), '#17131d')
d = ImageDraw.Draw(out)
for c, h in enumerate(heads):
    d.text((10 + c * (W + 10), 14), h, font=font, fill='#e8d9b0')
for r, (ref, old, new, label) in enumerate(rows):
    y = 50 + r * (H + 40)
    d.text((10, y), label, font=small, fill='#c9b98f')
    for c, p in enumerate([refs / ref, shots / old, shots / new]):
        out.paste(tile(p), (10 + c * (W + 10), y + 24))
d.text((10, out.height - 30), 'References copyright their owners; internal comparison only, excluded from the game. Real renderer captures from the exported v0.2b build.', font=small, fill='#9a8f80')
out.save(shots / 'style_vs_bc_r2.png')
grid = Image.new('RGB', (1600, 900), '#000')
for i, n in enumerate(['gate', 'piazza', 'combat', 'wallwalk']):
    im = Image.open(shots / f'style_{n}_r2.png').convert('RGB').resize((800, 450), Image.Resampling.LANCZOS)
    grid.paste(im, ((i % 2) * 800, (i // 2) * 450))
grid.save(shots / 'style_four_shots_r2.png')
print('wrote', shots / 'style_vs_bc_r2.png', shots / 'style_four_shots_r2.png')
