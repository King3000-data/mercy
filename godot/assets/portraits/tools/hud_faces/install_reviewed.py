"""Install only the explicitly reviewed 32-image young set; run from the scratch generation workspace."""
from pathlib import Path
from PIL import Image
import hashlib,json,shutil
REPO=Path('C:/Projects/Personal/Games/mercy/godot')
DEST=REPO/'assets/portraits/elias/hud/young'
looks=('light','neutral','dark','penitent');tiers=('healthy','strained','distressed','critical')
expected={f'{p}_{t}{s}' for p in looks for t in tiers for s in ('','_ouch')}
approved=set(Path('approved.txt').read_text().splitlines())
assert approved==expected, 'Require exactly all 32 reviewed frames before install'
manifest=[]
for n in sorted(approved):
 src=Path('fit')/(n+'.png')
 with Image.open(src) as im:
  assert im.size==(256,256) and im.mode=='RGBA',n
 look,rest=n.split('_',1)
 dst=DEST/look/(rest+'.png');dst.parent.mkdir(parents=True,exist_ok=True)
 shutil.copy2(src,dst)
 manifest.append({'name':n,'file':str(dst.relative_to(REPO)).replace('\\','/'),'sha256':hashlib.sha256(dst.read_bytes()).hexdigest()})
for src,dst in [('neutral_healthy','hud'),('neutral_healthy_ouch','hud_hurt')]:
 shutil.copy2(Path('fit')/(src+'.png'),REPO/'assets/portraits/elias'/(dst+'.png'))
Path('installed_manifest.json').write_text(json.dumps({'age':'young','year':1295,'count':len(manifest),'images':manifest},indent=2))
print('INSTALLED',len(manifest),'young portraits + 2 legacy fallback copies')
