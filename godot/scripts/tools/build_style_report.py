"""Assemble evidence, never alter gameplay-image contents or invent measurements."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
import json,re,shutil,hashlib
root=Path(__file__).resolve().parents[2]; shots=root/'docs/shots'
refs=Path('C:/Users/Jared King/AppData/Local/hermes/cache/scratch/style-belmont/refs')
font=ImageFont.truetype('C:/Windows/Fonts/arial.ttf',23)
small=ImageFont.truetype('C:/Windows/Fonts/arial.ttf',17)
shutil.copy2(shots/'release-v02/slice_05_remnant_fight.png',shots/'style_combat_final.png')
final=['style_gate_final.png','style_piazza_final.png','style_wallwalk_final.png','style_combat_final.png']
def sheet(name,panels,footer):
 rows=(len(panels)+1)//2
 out=Image.new('RGB',(1600,rows*500+50),'#17131d');draw=ImageDraw.Draw(out)
 for i,(path,label) in enumerate(panels):
  im=Image.open(path).convert('RGB');im.thumbnail((800,450),Image.Resampling.LANCZOS)
  x=(i%2)*800;y=(i//2)*500
  draw.text((x+12,y+9),label,fill='#e5c995',font=font)
  out.paste(im,(x+(800-im.width)//2,y+45+(450-im.height)//2))
 draw.text((12,rows*500+12),footer,fill='#c8bdcf',font=small)
 out.save(shots/name)
sheet('style_four_shots.png',[(shots/f,l) for f,l in zip(final,['MERCY v0.2 | Gate / running pose','MERCY v0.2 | Piazza / running pose','MERCY v0.2 | Playable wall-walk spur','MERCY v0.2 | Real input-driven combat'])],'1600x900 native Windows renders. No paint-over. Static poses and real combat are labeled separately.')
sheet('style_vs_bc.png',[(refs/'gs_cv_1.jpg',"REFERENCE | Belmont's Curse publicity"),(shots/'style_wallwalk_final.png','MERCY | Layering + wall-walk'),(refs/'gs_whip_1.jpg','REFERENCE | Combat readability'),(shots/'style_combat_final.png','MERCY | Actual combat, not a posed comparison'),(refs/'gs_cv_2.jpg','REFERENCE | Architectural detail hierarchy'),(shots/'style_piazza_final.png','MERCY | Painted masonry / dusk')],"References copyright their owners (KONAMI / Evil Empire / Motion Twin). Internal criticism only; excluded from game. Not parity.")
sheet('style_before_after.png',[(shots/'release/slice_02_tomas_dialogue.png','BEFORE | v0.1 released dialogue'),(shots/'release-v02/slice_02_tomas_dialogue.png','AFTER | v0.2 exported dialogue'),(shots/'lookdev_C_belmont.png','BEFORE | Prior Belmont-filter lookdev'),(shots/'style_piazza_final.png','AFTER | Side-on scene/material pass')],'Different gameplay moments, not a controlled pixel diff. Original screenshots resized only; no retouching.')
sheet('style_portraits_verified.png',[(root/'assets/ui/portraits'/f'{n}.png',f'Final renderer portrait | {n}') for n in ['elias','tomas','corrado']],'Project character renders; original credited human bases. Tomas UV-atlas mismatch corrected.')
logs=['style-v02-verified.log','style-fork-input-release.log','style-gate-final.log','style-piazza-final.log','style-wallwalk-final.log','style-export-v02.log']
report={'images':{},'logs':{},'binaries':{}}
for f in final:
 p=shots/f;im=Image.open(p)
 assert im.size==(1600,900),(f,im.size)
 report['images'][f]={'size':list(im.size),'sha256':hashlib.sha256(p.read_bytes()).hexdigest()}
for f in logs:
 text=(root/'docs'/f).read_text(encoding='utf8')
 errors=[s for s in text.splitlines() if s.startswith(('ERROR:','SCRIPT ERROR:','SHADER ERROR:'))]
 assert not errors,(f,errors[:3])
 report['logs'][f]=[s for s in text.splitlines() if s.startswith(('PERF','PHYSICS','COMPLETE','STYLE_CAPTURE','FORK_'))]
for p in (root/'builds/windows-v0.2').iterdir():
 if p.suffix in ['.exe','.pck','.dll']:
  report['binaries'][p.name]={'bytes':p.stat().st_size,'sha256':hashlib.sha256(p.read_bytes()).hexdigest()}
assert len(report['images'])==4
(root/'docs/style-v02-evidence.json').write_text(json.dumps(report,indent=2),encoding='utf8')
print(json.dumps(report,indent=2))
