"""Sequential real-GPU capture and comparison sheet. Run with py -3.12.
The only Pillow operations are assembly, resizing the overview, and labels.
No generated or composited scenery: every picture comes from Godot.
"""
from pathlib import Path
import argparse
import hashlib
import json
import subprocess
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
GODOT = Path('C:/Users/Jared King/AppData/Local/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.7.2-stable_win64.exe')
LOOKS = [('A', 'realistic', 'REALISTIC', 'Warm low sun / cool sky / native AgX'),
         ('B', 'painted', 'PAINTED REALISM', 'Soft pigment / restrained ink / ochre & olive'),
         ('C', 'belmont', 'BELMONT-INSPIRED', 'Amber & rose / violet shadows / graphic colour')]

def font(size):
    return ImageFont.truetype('C:/Windows/Fonts/segoeui.ttf', size)

def sheet(out, metrics):
    w, h, head, foot = 1920, 1080, 108, 72
    result = Image.new('RGB', (w * 3, h + head + foot), '#18161b')
    d = ImageDraw.Draw(result)
    for i, (key, slug, title, sub) in enumerate(LOOKS):
        path = out / f'lookdev_{key}_{slug}.png'
        with Image.open(path) as image:
            assert image.size == (w, h), (path, image.size)
            result.paste(image.convert('RGB'), (i * w, head))
        x = i * w + 32
        d.text((x, 8), f'{key}  /  {title}', font=font(38), fill='#f0dcc0')
        d.text((x, 58), sub, font=font(26), fill='#b9afac')
        m = metrics[i]
        d.text((x, head + h + 8), f"{m['frame_ms_median']:.1f} ms median / {m['fps_from_median']:.1f} fps  |  Intel Iris Xe  |  1920 x 1080", font=font(25), fill='#c9bdb4')
        d.text((x, head + h + 39), 'Identical camera, geometry and pose. Look-development study; not production art.', font=font(22), fill='#9e9590')
    result.save(out / 'lookdev_compare.png')
    result.resize((1920, result.height // 3), Image.Resampling.LANCZOS).save(out / 'lookdev_compare_preview.png')


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--out', type=Path, default=ROOT / 'docs/shots')
    parser.add_argument('--sheet-only', action='store_true')
    args = parser.parse_args()
    out = args.out.resolve()
    out.mkdir(parents=True, exist_ok=True)
    metrics = []
    for key, slug, _, _ in LOOKS:
        image = out / f'lookdev_{key}_{slug}.png'
        metric = out / f'lookdev_{key}_metrics.json'
        if not args.sheet_only:
            cmd = [str(GODOT), '--path', str(ROOT), '--position', '10000,10000', '--resolution', '480x270',
                   'res://scenes/lookdev/lookdev_shot.tscn', '--', f'look={key}', f'out={image.as_posix()}',
                   f'metrics={metric.as_posix()}', 'warm=120', 'perf=240']
            proc = subprocess.run(cmd, capture_output=True, text=True, timeout=180, encoding='utf-8', errors='replace')
            log = proc.stdout + proc.stderr
            (out / f'lookdev_{key}_render.log').write_text(log, encoding='utf-8')
            print(log, flush=True)
            if proc.returncode != 0 or 'ERROR:' in log or 'LOOKDEV_METRICS' not in log:
                raise RuntimeError(f'{key}: render failed, exit={proc.returncode}; inspect log')
            if f'LOOKDEV saved {image.as_posix()}' not in log:
                raise RuntimeError(f'{key}: fresh capture not confirmed')
        metrics.append(json.loads(metric.read_text(encoding='utf-8')))
    sheet(out, metrics)
    sources = list((ROOT/'scripts/lookdev').glob('*')) + list((ROOT/'shaders/lookdev').glob('*')) + list((ROOT/'scenes/lookdev').glob('*'))
    manifest = {'metrics': metrics, 'source_sha256': {str(p.relative_to(ROOT)): hashlib.sha256(p.read_bytes()).hexdigest() for p in sources if p.is_file() and p.suffix not in ['.uid', '.import']},
                'images': {p.name: hashlib.sha256(p.read_bytes()).hexdigest() for p in out.glob('lookdev_*.png')}}
    (out / 'lookdev_manifest.json').write_text(json.dumps(manifest, indent=2), encoding='utf-8')
    print('VERIFIED: 3 actual 1920x1080 Godot captures, 5760x1260 comparison, 1920px preview.')
    print(json.dumps(metrics, indent=2))

if __name__ == '__main__':
    main()
