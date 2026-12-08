"""Face-zoom review with source-coordinate grid, four images per sheet."""
import sys
from PIL import Image,ImageDraw
names=sys.argv[2:]
W,H=700,650
out=Image.new('RGB',(W*2,(H+30)*((len(names)+1)//2)),(40,40,40))
for i,n in enumerate(names):
 im=Image.open('out/'+n+'.png').convert('RGB')
 # All generated sources are 1254 square. Crop face at native pixel resolution.
 im=im.crop((300,180,1000,830))
 d=ImageDraw.Draw(im)
 for x in range(350,1000,50):
  d.line([(x-300,0),(x-300,H)],fill=(90,110,90),width=1)
  d.text((x-298,5),str(x),fill=(255,255,50))
 for y in range(200,830,50):
  d.line([(0,y-180),(W,y-180)],fill=(90,110,90),width=1)
  d.text((2,y-178),str(y),fill=(255,255,50))
 px,py=i%2*W,i//2*(H+30)
 out.paste(im,(px,py+30));ImageDraw.Draw(out).text((px+10,py+8),n,fill='white')
out.save(sys.argv[1])
