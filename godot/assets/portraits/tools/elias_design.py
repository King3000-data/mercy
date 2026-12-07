"""Elias design constants + hair, shared by the portrait, the turnaround and the texture painter."""
from inkdraw import hexc, INK

C = dict(
    cloak=hexc("#3b5a93"), cloak_sh=hexc("#26396b"), cloak_dp=hexc("#18224a"), cloak_hi=hexc("#5f81bb"),
    lining=hexc("#b8a684"), lining_sh=hexc("#857356"),
    tunic=hexc("#8a5532"), tunic_sh=hexc("#5f3522"), tunic_dp=hexc("#41231a"), tunic_hi=hexc("#b07446"),
    shirt=hexc("#e4dcc8"), shirt_sh=hexc("#a9a08e"),
    hose=hexc("#4a4636"), hose_sh=hexc("#2f2c22"), hose_hi=hexc("#6a6550"),
    leather=hexc("#4c2f1e"), leather_sh=hexc("#2e1c13"), leather_hi=hexc("#7a5034"),
    purse=hexc("#71492a"), purse_sh=hexc("#4a2e1a"),
    bead=hexc("#8f6a3e"), cord=hexc("#3a2a1c"), metal=hexc("#a49a86"),
    rim=hexc("#ff9a45"),
)


def hair(h, part):
    """h: people.Head. part 'back' (before face) or 'front' (after face)."""
    p = h.p
    if part == "back":
        m = h.poly([(-62, -70), (-56, -112), (-20, -142), (30, -141), (70, -116), (93, -72), (98, -20), (94, 30),
                    (88, 70, 'c'), (72, 58), (64, 94, 'c'), (48, 74), (30, 62), (0, 0)])
        pr = h.cv.part(m, p["hair_sh"], ink=3.4 * h.s)
        pr.rim(p["rim"], d=4 * h.s, dirv=(1, -0.2), inset=0)
        return m
    pts = [(-62, -58, 'c'), (-64, -96), (-42, -128), (0, -143), (42, -137), (72, -112), (86, -80), (86, -44, 'c'),
           (70, -58), (64, -12, 'c'), (50, -50), (40, 4, 'c'), (28, -52), (16, -64), (8, -48, 'c'), (-4, -72),
           (-18, -50, 'c'), (-28, -76), (-44, -52, 'c'), (-50, -76)]
    m = h.poly(pts)
    pr = h.cv.part(m, p["hair"], ink=3.4 * h.s)
    # cel: big shadow mass on the back/near side; blue sheen band on the crown
    pr.band(p["hair_sh"], h.T([(8, -150), (90, -120), (92, -30), (64, -10), (50, -50), (40, 4), (26, -60),
                              (40, -90), (20, -124)]), soft=1)
    pr.band(p["hair_hi"], h.T([(-50, -102), (-20, -128), (20, -134), (6, -122), (-22, -112), (-44, -88)]), soft=1)
    for a, b, c in (((-30, -128), (-40, -100), (-46, -62)), ((0, -134), (-6, -100), (-20, -58)),
                    ((30, -126), (22, -98), (10, -56)), ((56, -112), (56, -80), (48, -42))):
        h.stroke([a, b, c], 0.4, 1.8, 0.3, col=INK, clip=m)
    for a, b, c in (((-38, -114), (-46, -96), (-52, -78)), ((-8, -126), (-16, -104), (-24, -84))):
        h.stroke([a, b, c], 0.3, 2.2, 0.3, col=p["hair_hi"], clip=m)
    pr.rim(p["rim"], d=4 * h.s, dirv=(1, -0.3), inset=0)
    return m
