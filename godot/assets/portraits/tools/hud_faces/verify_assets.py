"""Release gate for the 32 young HUD portraits; never substitutes fixtures for art."""
from pathlib import Path
import json
import sys
from PIL import Image
ROOT = Path(__file__).resolve().parents[2] / 'elias' / 'hud' / 'young'
# Optional explicit root makes the gate usable from scratch.
if len(sys.argv) > 1:
    ROOT = Path(sys.argv[1])
rows = []
for look in ('light', 'neutral', 'dark', 'penitent'):
    for tier in ('healthy', 'strained', 'distressed', 'critical'):
        for suffix in ('', '_ouch'):
            p = ROOT / look / (tier + suffix + '.png')
            entry = {'path': str(p), 'present': p.is_file(), 'valid': False}
            if p.is_file():
                with Image.open(p) as im:
                    entry.update(size=list(im.size), mode=im.mode, valid=im.size == (256,256) and im.mode == 'RGBA')
            rows.append(entry)
print(json.dumps({'expected': 32, 'present': sum(x['present'] for x in rows), 'valid': sum(x['valid'] for x in rows), 'files': rows}, indent=2))
sys.exit(0 if all(x['valid'] for x in rows) else 1)
