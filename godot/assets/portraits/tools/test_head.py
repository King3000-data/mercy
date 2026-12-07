import sys
from inkdraw import Canvas, hexc
from people import Head, pal, fist, hooked_hand, open_hand

out = sys.argv[1]
cv = Canvas(800, 600, S=2)
p = pal(stubble="#3a4660")
xs = [130, 330, 530]
for x, ex in zip(xs, ["neutral", "anger", "grief"]):
    h = Head(cv, x, 200, 0.95, p, ex)
    h.neck()
    h.draw_face()
fist(cv, 120, 480, 1.3, 0, p)
hooked_hand(cv, 330, 470, 1.3, 0, p)
open_hand(cv, 560, 490, 1.3, 0, p)
cv.texture()
im = cv.image()
from PIL import Image
bg = Image.new("RGBA", im.size, (70, 62, 58, 255))
bg.alpha_composite(im)
bg.save(out)
print("ok", out)
