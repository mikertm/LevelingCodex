"""Draw the storybook's second set of woodcuts: the foes that made a chapter, a second look at the scenes
that come round most often, the wonders of the world, and the halls the dungeon and raid guides lead to. White on clear, tinted by the game, in the hand of
tools/uitales.py (its Cut pen, its people, its gryphon).

    python tools/uisagas.py              writes media/foes.tga, sagas.tga, wonders.tga, marvels.tga and halls.tga
    python tools/uisagas.py --sheet DIR  also saves each as it looks on paper and on leather
    python tools/uisagas.py --only FILE  draws one of them

Each file is 1024 x 1024, 2 x 4 scenes of 512 x 256; ns.art.PLATES (Art.lua) names the cells in the order of
SHEETS below. Everything is drawn here; no game art, no photos. Needs Pillow and numpy.
"""
import argparse
import math
import multiprocessing
import os

from PIL import Image

import uiplates
import uitales
from uiplates import H, ROOT, S, W
from uitales import TAU, Cut, spline


def arc(cx, cy, r, a0, a1, n=24, ry=None):
    ry = ry or r
    return [(cx + math.cos(math.radians(a0 + (a1 - a0) * i / n)) * r, cy + math.sin(math.radians(a0 + (a1 - a0) * i / n)) * ry) for i in range(n + 1)]


def clear(p, q, smooth=False):
    p.d.polygon(p.pts(spline(q) if smooth else q), fill=0)


def fire(p, x, y, h):
    """A tongue of fire that stands on black as well as on paper."""
    clear(p, [(x, y), (x - h * .3, y - h * .3), (x - h * .12, y - h * .7), (x + h * .06, y - h * 1.15), (x + h * .16, y - h * .6), (x + h * .3, y - h * .3)], True)
    p.flame(x, y, h * .8)


def shrink(p, k):
    """The whole picture a little smaller, standing on the same ground: room for what is tall."""
    w, h = p.im.size
    small = p.im.resize((int(w * k), int(h * k)), Image.LANCZOS)
    p.im = Image.new("L", (w, h))
    p.im.paste(small, ((w - small.width) // 2, h - small.height - int(h * (1 - k) * .15)))
    return p


def floor(p, y, n=30, ink=170):
    clear(p, [(0, y), (W, y), (W, H), (0, H)])
    p.ground(30, 482, y - 2, n, ink, H - y - 4)


def moon(p, x, y, r, rays=True):
    if rays:
        p.rays(x, y, r + 6, r + 40, 44, ink=130, w=0.7)
    p.shape(arc(x, y, r, 0, 360, 48)[:-1], 1.3)
    for a, b, c in ((-.3, -.2, .22), (.3, .25, .16), (.05, .45, .1), (.35, -.35, .1)):
        p.ring(x + a * r, y + b * r, c * r, 0.8, 170)


def stars(p, n, y1, seed=2):
    p.r.seed(seed)
    for _ in range(n):
        x, y, r = p.r.uniform(20, 492), p.r.uniform(8, y1), p.r.choice((0.8, 1.0, 1.4))
        p.disc(x, y, r, 200)


# ---------------------------------------------------------------- foes.tga

def wyrm():
    p = Cut(41)
    p.ridge([(0, 190), (50, 140), (96, 176), (140, 128), (190, 180), (250, 150)], 256, 0.9, True, 140)
    p.ridge([(330, 170), (390, 120), (440, 160), (480, 130), (512, 170)], 256, 0.9, True, 140)
    # the far wing, then the near one
    p.mass([(322, 128), (300, 78), (262, 30), (318, 26), (372, 48), (384, 96), (360, 128)], 190, True, 2)
    wing = [(352, 132), (366, 74), (340, 12), (410, 14), (474, 36), (508, 92), (474, 86), (468, 116), (440, 102), (428, 136), (404, 120), (388, 148)]
    p.mass(wing, 255, True, 2)
    for q in (((360, 122), (376, 66), (344, 16)), ((368, 124), (404, 66), (410, 18)), ((374, 128), (430, 74), (470, 40)), ((380, 134), (440, 96), (500, 90))):
        p.carve(q, 1.7)
    for q in (((372, 70), (390, 84), (408, 66)), ((404, 70), (420, 94), (440, 74)), ((380, 100), (396, 112), (414, 100))):
        p.carve(q, 0.9)
    # tail, body, legs
    p.limb([(396, 190, 17), (446, 206, 12), (486, 200, 8), (500, 178, 5), (484, 166, 2)])
    p.mass([(484, 170), (470, 158), (488, 152), (496, 164)], 255, False, 0)
    p.limb([(300, 172, 20), (344, 164, 28), (386, 178, 26), (408, 196, 17)])
    p.limb([(388, 192, 16), (412, 214, 10), (392, 230, 7), (414, 238, 5)])
    p.limb([(318, 184, 13), (304, 212, 8), (312, 232, 6), (292, 238, 4)])
    # the neck and head, low and forward
    p.limb([(314, 164, 19), (284, 128, 14), (274, 92, 11), (246, 82, 10)])
    p.mass([(262, 68), (242, 66), (224, 76), (196, 84), (188, 92), (204, 97), (224, 95), (240, 98), (258, 96)], 255, True, 1.6)
    p.mass([(238, 97), (218, 104), (200, 106), (206, 113), (228, 113), (252, 104)], 255, True, 0)
    p.mass([(256, 72), (276, 50), (300, 44), (280, 62), (268, 78)], 255, True, 0)
    p.mass([(248, 68), (256, 46), (272, 34), (264, 54), (260, 70)], 255, True, 0)
    p.d.polygon(p.pts([(231, 80), (243, 76), (241, 83)]), fill=0)
    for x in (202, 212, 222): p.d.polygon(p.pts([(x, 97), (x + 5, 97), (x + 2.5, 103)]), fill=0)
    p.fur([(268, 72), (292, 92), (304, 126), (326, 140)], 11, 9, 0.3, 255)
    for i in range(7):
        t = i / 6
        p.carve([(292 - 22 * (1 - t) + 14 * t, 100 + t * 56), (284 + 22 * t, 108 + t * 58), (290 + 26 * t, 116 + t * 60)], 1.3)
    for k in range(8): p.carve([(320 + k * 10, 178 + (k % 3) * 3), (326 + k * 10, 186 + (k % 2) * 4), (332 + k * 10, 180)], 1.0)
    # its breath, broken on a shield
    for i in range(26):
        a = math.radians(150 + i * 1.7 - 14)
        r0, r1 = 14 + p.r.uniform(0, 26), 96 + p.r.uniform(-14, 26)
        p.pen([(194 + math.cos(a) * r0, 100 - math.sin(a) * -r0), (194 + math.cos(a) * r1 * .6, 100 + math.sin(a) * r1 * .6 + 6), (194 + math.cos(a) * r1, 100 + math.sin(a) * r1 + 14)], 1.5)
    p.d.polygon(p.pts([(0, 226), (300, 230), (300, 256), (0, 256)]), fill=0)
    p.pen([(20, 230), (170, 226), (330, 236), (492, 232)], 1.4)
    p.cloak(96, 231, 50, sword=True)
    p.mass([(120, 188), (134, 184), (136, 204), (127, 217), (117, 206)], 255, True, 1.6); p.carve([(126, 188), (126, 212)], 1.2, False)
    p.ground(30, 480, 232, 26, 170, 18)
    return shrink(p, 0.95).done()


def lich():
    p = Cut(42)
    # a hall of tombs, and the throne at the end of it
    p.d.rectangle([0, 0, W * S, 214 * S], fill=235)
    clear(p, [(140, 214)] + arc(256, 122, 116, 180, 360, 30, 112) + [(372, 214)])
    for r in (124, 132): p.d.line(p.pts(arc(256, 122, r, 180, 360, 40, r - 4)), fill=0, width=5)
    for x in (30, 86, 426, 482):
        clear(p, [(x - 17, 214)] + arc(x, 110, 17, 180, 360, 12, 26) + [(x + 17, 214)])
        p.mass([(x - 10, 206), (x - 9, 150), (x - 6, 134), (x, 128), (x + 6, 134), (x + 9, 150), (x + 10, 206)], 200, True, 0)
        p.disc(x, 122, 8, 200); p.disc(x - 3, 122, 1.7, 0); p.disc(x + 3, 122, 1.7, 0)
    p.rays(256, 92, 52, 108, 40, math.pi, TAU, 120)
    # throne
    p.mass([(206, 210), (212, 40), (222, 66), (232, 28), (244, 58), (256, 12), (268, 58), (280, 28), (290, 66), (300, 40), (306, 210)], 255, False, 1)
    clear(p, [(220, 200), (224, 84), (256, 62), (288, 84), (292, 200)])
    p.hatch([(220, 200), (224, 84), (256, 62), (288, 84), (292, 200)], 90, 5, 0.8, 110)
    # the king: crown, skull, robe
    p.mass([(256, 108), (228, 116), (214, 140), (206, 176), (196, 214), (222, 208), (240, 216), (256, 209), (274, 216), (292, 208), (316, 214), (306, 176), (298, 140), (284, 116)], 255, True, 2)
    p.mass([(241, 90), (244, 74), (256, 68), (268, 74), (271, 90), (265, 98), (263, 107), (249, 107), (247, 98)], 255, True, 2)
    for s in (-1, 1): p.disc(256 + s * 6.4, 89, 4, 0)
    p.d.polygon(p.pts([(256, 94), (259, 100), (253, 100)]), fill=0)
    for k in (-4, 0, 4): p.carve([(256 + k, 102), (256 + k, 107)], 1, False)
    p.mass([(238, 80), (232, 54), (244, 66), (250, 46), (256, 62), (262, 46), (268, 66), (280, 54), (274, 80)], 255, False, 1.4)
    for q in (((244, 118), (238, 160), (226, 206)), ((256, 116), (256, 160), (256, 204)), ((268, 118), (274, 160), (286, 206))): p.carve(q, 1.6)
    p.limb([(226, 132, 6), (206, 158, 4.4), (194, 148, 3)]); p.limb([(286, 132, 6), (308, 156, 4.4), (320, 146, 3)])
    for s, x in ((-1, 194), (1, 320)):
        for k in (-1, 0, 1): p.pen([(x, 148), (x + s * 5 + k * 3, 139)], 1.5, 255, False)
    p.pen([(328, 212), (322, 146), (318, 62)], 3, 255, False)
    p.shape(arc(318, 52, 10, 0, 360)[:-1], 1.6); p.rays(318, 52, 14, 28, 18, ink=230, w=1)
    # steps, candles and the one who came
    for i, (a, b) in enumerate(((176, 336), (160, 352), (142, 370))):
        p.shape([(a, 212 + i * 7), (b, 212 + i * 7), (b, 219 + i * 7), (a, 219 + i * 7)], 1.3)
    floor(p, 233, 16)
    for x, h in ((112, 26), (124, 16), (392, 22), (404, 30), (416, 14)):
        p.shape([(x - 3.6, 234 - h), (x + 3.6, 234 - h), (x + 3.6, 236), (x - 3.6, 236)], 1.2); fire(p, x, 234 - h, 13)
    p.cloak(256, 249, 42, staff=1)
    return p.done()


def packlord():
    p = Cut(43)
    stars(p, 26, 110)
    moon(p, 300, 84, 58)
    for x, h in ((26, 120), (54, 150), (84, 104), (446, 138), (474, 164), (498, 120), (418, 96)): p.pine(x, 214, h, 170)
    # the rock, and the wolf that owns it
    p.mass([(150, 234), (176, 196), (212, 184), (252, 172), (330, 172), (372, 186), (392, 206), (424, 234)], 255, False, 2)
    for q in (((196, 196), (188, 214), (204, 232)), ((262, 180), (250, 204), (266, 230)), ((334, 180), (346, 204), (332, 232)), ((304, 184), (300, 206), (310, 222))): p.carve(q, 1.4)
    p.limb([(338, 126, 19), (320, 122, 21), (290, 116, 22), (272, 104, 17), (258, 84, 11)])
    p.limb([(346, 134, 15), (362, 150, 8), (350, 164, 5), (358, 173, 4)]); p.limb([(330, 136, 13), (336, 154, 7), (326, 166, 4.6), (334, 174, 4)])
    p.limb([(284, 126, 12), (280, 152, 7), (282, 172, 4.6)]); p.limb([(266, 114, 10), (256, 142, 6), (260, 172, 4.4)])
    p.mass([(268, 90), (256, 64), (240, 38), (232, 24), (228, 40), (236, 58), (240, 78), (248, 98)], 255, True, 1)
    p.mass([(243, 66), (228, 58), (226, 50), (240, 56)], 255, True, 0)
    p.mass([(256, 70), (276, 60), (284, 50), (276, 74), (266, 84)], 255, False, 0)
    p.d.polygon(p.pts([(245, 56), (250, 58), (247, 62)]), fill=0)
    p.limb([(350, 124, 9), (376, 128, 9), (396, 146, 7), (404, 166, 3)])
    p.fur([(258, 74), (276, 88), (300, 94), (334, 104), (352, 112)], 9, 5, 0.7)
    p.fur([(376, 122), (396, 138), (408, 162)], 8, 5, 0.7)
    p.fur([(248, 96), (254, 118), (270, 132)], 9, 5, 0.6, 255, 1.2, -1)
    for q in (((280, 108), (290, 118), (296, 128)), ((298, 110), (308, 120), (312, 130)), ((316, 114), (324, 124), (326, 133))): p.carve(q, 1.3)
    # the rest of the pack: eyes and ears in the dark
    for x, y, k in ((98, 214, 1), (136, 222, .8), (420, 222, .9), (456, 212, 1.05)):
        p.mass([(x - 13 * k, y - 4 * k), (x - 12 * k, y - 19 * k), (x - 4 * k, y - 9 * k), (x + 4 * k, y - 9 * k), (x + 12 * k, y - 19 * k), (x + 13 * k, y - 4 * k),
                (x + 17 * k, y + 5 * k), (x + 8 * k, y + 7 * k), (x + 4 * k, y + 17 * k), (x - 4 * k, y + 17 * k), (x - 8 * k, y + 7 * k), (x - 17 * k, y + 5 * k)], 255, False, 1.6)
        for s in (-1, 1): p.d.polygon(p.pts([(x + s * 3 * k, y + 2 * k), (x + s * 10 * k, y - 3 * k), (x + s * 8 * k, y + 3 * k)]), fill=0)
        p.carve([(x - 2 * k, y + 12 * k), (x + 2 * k, y + 12 * k)], 1.4, False)
    floor(p, 232, 20)
    p.pen([(40, 233), (472, 233)], 1.2)
    p.cloak(212, 246, 42, sword=True)
    return p.done()


def weaver():
    p = Cut(44)
    # the web, from corner to corner
    cx, cy = 262, 98
    ang = [TAU * i / 18 + 0.1 for i in range(18)]
    for a in ang: p.pen([(cx, cy), (cx + math.cos(a) * 270, cy + math.sin(a) * 190)], 0.9, 190, False)
    for k in range(1, 10):
        r = 14 + k * k * 1.6 + k * 7
        for a, b in zip(ang, ang[1:] + ang[:1]):
            if b < a: b += TAU
            m = (a + b) / 2
            p.pen([(cx + math.cos(a) * r, cy + math.sin(a) * r * .72), (cx + math.cos(m) * r * .92, cy + math.sin(m) * r * .66), (cx + math.cos(b) * r, cy + math.sin(b) * r * .72)], 0.8, 170)
    # legs, each a high knee and a long point
    for s in (-1, 1):
        for a, b, c in (((14, -10), (62, -64), (104, -6)), ((18, -4), (84, -38), (138, 34)), ((18, 4), (78, 0), (124, 78)), ((12, 12), (50, 34), (72, 104))):
            p.limb([(cx + s * a[0], cy + a[1], 6), (cx + s * b[0], cy + b[1], 5), (cx + s * (b[0] + c[0]) / 2 + s * 8, cy + (b[1] + c[1]) / 2, 3.4), (cx + s * c[0], cy + c[1], 1.2)])
            p.fur([(cx + s * a[0], cy + a[1]), (cx + s * b[0], cy + b[1])], 5, 6, 0.3, 255, 1, s)
    p.disc(cx, cy - 34, 35, 0, 40); p.disc(cx, cy - 34, 33, 255, 38)
    clear(p, [(cx - 9, cy - 58), (cx + 9, cy - 58), (cx, cy - 42)]); clear(p, [(cx - 9, cy - 18), (cx + 9, cy - 18), (cx, cy - 38)])
    for s in (-1, 1):
        for k in range(3): p.carve([(cx + s * 14, cy - 60 + k * 15), (cx + s * 24, cy - 54 + k * 15), (cx + s * 28, cy - 44 + k * 13)], 1.2)
    p.disc(cx, cy + 10, 23, 0, 20); p.disc(cx, cy + 10, 21, 255, 18)
    for x, y, r in ((-6, 14, 3), (6, 14, 3), (-13, 9, 2.1), (13, 9, 2.1), (-3.6, 6, 1.7), (3.6, 6, 1.7), (-9, 3, 1.4), (9, 3, 1.4)): p.disc(cx + x, cy + y, r, 0)
    for s in (-1, 1): p.mass([(cx + s * 3, cy + 24), (cx + s * 11, cy + 24), (cx + s * 9, cy + 36), (cx + s * 3, cy + 46), (cx + s * 4, cy + 34)], 255, True, 1)
    # those who came before
    for x, y, h in ((90, 0, 96), (420, 0, 82), (454, 0, 120)):
        p.pen([(x, y), (x, h - 34)], 1, 220, False)
        p.mass([(x, h - 40), (x - 11, h - 22), (x - 13, h + 2), (x - 6, h + 26), (x, h + 30), (x + 6, h + 26), (x + 13, h + 2), (x + 11, h - 22)], 255, True, 1.6)
        for k in range(6): p.carve([(x - 11, h - 20 + k * 8), (x, h - 15 + k * 8), (x + 11, h - 22 + k * 8)], 1.0)
    floor(p, 222, 24)
    p.pen([(60, 224), (250, 218), (452, 224)], 1.3)
    for x, y, r in ((120, 226, 7), (134, 229, 5), (392, 226, 6)):
        p.disc(x, y, r); p.disc(x - r * .3, y - r * .1, r * .25, 0); p.disc(x + r * .35, y - r * .1, r * .25, 0)
    # one with a torch
    p.cloak(258, 242, 46)
    p.pen([(268, 218), (284, 200)], 2.6, 255, False); fire(p, 285, 200, 20); p.rays(285, 190, 15, 27, 16, ink=230, w=.9)
    return p.done()


def colossus():
    p = Cut(45)
    p.ridge([(0, 150), (50, 96), (96, 140), (150, 90), (200, 140)], 256, 0.9, True, 140)
    p.ridge([(320, 140), (380, 84), (430, 130), (476, 92), (512, 140)], 256, 0.9, True, 140)
    def rock(q, cracks=()):
        p.mass(q, 255, False, 2.2)
        for c in cracks: p.carve(c, 1.5)
    # legs, body, arms and a head of stones
    rock([(196, 236), (192, 192), (208, 172), (236, 174), (244, 200), (240, 236)], (((204, 190), (222, 200), (216, 226)),))
    rock([(272, 236), (268, 200), (278, 174), (306, 172), (320, 194), (316, 236)], (((284, 186), (300, 200), (292, 226)),))
    rock([(182, 116), (196, 74), (236, 56), (284, 58), (322, 78), (332, 118), (314, 160), (284, 180), (230, 180), (200, 160)],
         (((196, 100), (226, 108), (216, 140), (236, 170)), ((318, 96), (290, 108), (302, 134), (284, 168)), ((226, 108), (258, 96), (290, 108))))
    clear(p, [(248, 118), (258, 110), (268, 118), (266, 134), (258, 142), (250, 134)])
    p.rays(258, 126, 3, 12, 10, ink=255, w=1.2)
    rock([(232, 58), (230, 34), (244, 22), (268, 20), (282, 32), (282, 58), (266, 66), (246, 66)], (((236, 32), (256, 36), (276, 30)),))
    clear(p, [(238, 44), (252, 48), (240, 51)]); clear(p, [(276, 44), (262, 48), (274, 51)])
    rock([(186, 78), (160, 70), (140, 86), (136, 112), (156, 124), (182, 116)], (((150, 84), (164, 98), (156, 114)),))
    rock([(148, 124), (128, 120), (110, 136), (112, 160), (132, 168), (150, 152)], (((122, 134), (136, 146), (130, 160)),))
    rock([(128, 170), (104, 164), (86, 180), (90, 204), (112, 212), (132, 196)], (((98, 180), (112, 188)), ((104, 196), (118, 200))))
    # the other arm lifted, a boulder in it
    rock([(326, 80), (352, 60), (374, 66), (378, 90), (356, 106), (332, 104)], (((344, 72), (356, 86), (350, 98)),))
    rock([(364, 62), (366, 36), (386, 26), (402, 40), (396, 62), (380, 70)], (((376, 38), (386, 50)),))
    rock([(372, 28), (360, 4), (386, -8), (422, -4), (430, 16), (410, 32), (388, 32)], (((384, 4), (400, 14), (396, 28)),))
    for x, y, r in ((420, 70, 5), (436, 104, 7), (412, 126, 4), (444, 148, 5), (166, 40, 4), (150, 54, 3)):
        p.mass([(x - r, y), (x - r * .3, y - r), (x + r, y - r * .4), (x + r * .6, y + r)], 255, False, 1)
        p.pen([(x, y - r * 2.2), (x, y - r * 4)], .8, 170, False)
    floor(p, 234, 22)
    p.pen([(40, 236), (190, 232), (330, 234), (480, 236)], 1.4)
    for x, r in ((174, 8), (186, 5), (332, 7), (346, 5), (70, 6)):
        p.mass([(x - r, 238), (x - r * .5, 238 - r * 1.3), (x + r * .6, 238 - r), (x + r, 238)], 255, False, 1)
    p.cloak(404, 244, 44, staff=1); p.cloak(438, 240, 38, shield=True)
    return shrink(p, 0.9).done()


def captain():
    p = Cut(46)
    moon(p, 400, 60, 30)
    stars(p, 18, 90, 5)
    # mast, yard, rigging, a black flag
    p.mass([(248, 214), (250, -4), (262, -4), (264, 214)], 255, False, 1.6); p.carve([(254, 4), (254, 206)], 1, False)
    p.mass([(130, 34), (256, 28), (382, 34), (382, 40), (256, 36), (130, 40)], 255, False, 1)
    p.shape(spline([(140, 40), (152, 90), (140, 128)], False) + spline([(140, 128), (196, 112), (246, 124)], False) + [(247, 40)], 1.3)
    p.hatch([(140, 40), (200, 40), (190, 116), (140, 128)], 80, 6, 0.8, 130)
    p.shape([(265, 40)] + spline([(372, 40), (386, 84), (374, 126)], False) + spline([(374, 126), (320, 112), (265, 124)], False), 1.3)
    p.hatch([(320, 40), (372, 40), (384, 84), (374, 126), (330, 114)], 100, 4, 0.8, 170)
    for x0, x1, y1 in ((46, 246, 4), (76, 247, 10), (466, 265, 4), (436, 265, 10)): p.pen([(x0, 200), (x1, y1)], 0.9, 190, False)
    for s in (0, 1):
        for i in range(8):
            y = 186 - i * 19
            t = (200 - y) / 196
            a, b = (46 + 200 * t, 76 + 171 * t) if s == 0 else (466 - 201 * t, 436 - 171 * t)
            p.pen([(a, y), (b, y)], 0.8, 170, False)
    # the deck and its rail
    p.pen([(20, 186), (492, 186)], 2.6, 255, False)
    for x in range(30, 492, 18): p.pen([(x, 187), (x, 206)], 1.7, 230, False)
    clear(p, [(0, 206), (512, 206), (512, 256), (0, 256)])
    for i, y in enumerate((207, 215, 226, 240)): p.pen([(10, y), (502, y)], 1.3, 255 - i * 25, False)
    for x in range(-60, 580, 48): p.pen([(256 + (x - 256) * .82, 207), (256 + (x - 256) * 1.3, 254)], 0.8, 150, False)
    for x, y in ((66, 212), (446, 212)):
        p.mass([(x - 15, y + 12), (x - 18, y - 4), (x - 15, y - 20), (x + 15, y - 20), (x + 18, y - 4), (x + 15, y + 12)], 255, True, 2)
        p.carve([(x - 17, y - 11), (x + 17, y - 11)], 1.8, False); p.carve([(x - 17, y + 3), (x + 17, y + 3)], 1.8, False)
    # the captain: hat and plume, long coat, cutlass up
    f = lambda a, b: (320 + a, 236 + b)
    p.mass([f(-4, -92), f(-22, -84), f(-26, -58), f(-32, -22), f(-42, -8), f(-16, -14), f(0, -8), f(18, -14), f(44, -4), f(32, -30), f(24, -60), f(20, -84), f(6, -92)], 255, True, 2)
    p.limb([(*f(-10, -22), 7), (*f(-15, -8), 6), (*f(-20, 4), 5), (*f(-30, 6), 3)]); p.limb([(*f(12, -22), 7), (*f(15, -8), 6), (*f(16, 4), 5), (*f(8, 6), 3)])
    p.carve([f(-6, -84), f(-4, -58), f(-8, -16)], 1.6); p.carve([f(-24, -52), f(-4, -48), f(24, -52)], 2.2)
    p.disc(*f(-2, -51), 4, 0); p.disc(*f(-2, -51), 1.8)
    for k in range(3): p.disc(*f(2, -78 + k * 9), 1.4, 0)
    p.disc(*f(-2, -102), 9.4, 0); p.disc(*f(-2, -102), 8.4)
    p.mass([f(-9, -98), f(3, -96), f(-4, -82), f(-10, -88)], 255, True, 0)
    p.mass([f(-32, -106), f(-14, -112), f(-10, -124), f(8, -124), f(12, -112), f(26, -108), f(10, -106), f(-14, -104)], 255, True, 1.4)
    p.mass([f(8, -118), f(24, -134), f(44, -130), f(32, -122), f(12, -112)], 255, True, 1)
    p.limb([(*f(-18, -80), 6.4), (*f(-40, -76), 5), (*f(-54, -94), 4)])
    p.line(spline([f(-54, -96), f(-74, -118), f(-82, -146)], False), 4.6, 255); p.pen([f(-62, -92), f(-48, -104)], 2.6, 255, False)
    p.limb([(*f(18, -80), 6.4), (*f(34, -62), 5), (*f(26, -48), 4)])
    # and the one across the deck
    uitales.fighter(p, 176, 240, 1.12, 1)
    return p.done()


def sorcerer():
    p = Cut(47)
    # a round window, and a circle on the floor
    p.d.rectangle([0, 0, W * S, 190 * S], fill=225)
    p.disc(256, 84, 78, 0)
    for r in (84, 90): p.ring(256, 84, r, 1.4, 0)
    for a in range(0, 360, 45): p.pen([(256, 84), (256 + 78 * math.cos(math.radians(a)), 84 + 78 * math.sin(math.radians(a)))], 1.2, 130, False)
    p.ring(256, 84, 40, 1.2, 130)
    for x in (46, 116, 396, 466):
        clear(p, [(x - 25, 190), (x - 25, 16), (x + 25, 16), (x + 25, 190)])
        for y in (52, 96, 140, 184):
            p.pen([(x - 25, y), (x + 25, y)], 2, 255, False)
            q = x - 22
            while q < x + 18:
                w, h = p.r.uniform(4, 8), p.r.uniform(22, 32)
                p.shape([(q, y), (q, y - h), (q + w, y - h), (q + w, y)], 1.1, 255 if p.r.random() < .5 else 0)
                q += w + 1
    floor(p, 190, 0)
    p.pen([(0, 191), (512, 191)], 1.4, 255, False)
    for rx, ry, w in ((150, 26, 2), (134, 22, 1.2), (84, 13, 1.2)): p.ring(256, 222, rx, w, 230, ry)
    for i in range(14):
        a = TAU * i / 14
        x, y = 256 + math.cos(a) * 142, 222 + math.sin(a) * 24
        p.pen([(x - 3, y + 3), (x, y - 3), (x + 3, y + 2)], 1.2, 255, False)
    for i in range(5):
        a, b = TAU * i / 5 - .9, TAU * (i + 2) / 5 - .9
        p.pen([(256 + math.cos(a) * 132, 222 + math.sin(a) * 22), (256 + math.cos(b) * 132, 222 + math.sin(b) * 22)], .9, 200, False)
    # the robe, the hood, both hands up and what is between them
    p.mass([(256, 64), (238, 74), (226, 100), (224, 140), (212, 184), (200, 222), (226, 216), (244, 226), (262, 217), (284, 226), (312, 220), (298, 184), (288, 140), (286, 100), (274, 74)], 255, True, 2.4)
    for q in (((244, 104), (238, 150), (222, 206)), ((256, 120), (256, 160), (254, 210)), ((268, 104), (274, 150), (290, 206))): p.carve(q, 1.7)
    p.carve([(230, 128), (256, 135), (282, 128)], 2.4)
    p.mass([(256, 42), (240, 54), (236, 78), (244, 94), (256, 100), (268, 94), (276, 78), (272, 54)], 255, True, 2)
    p.disc(256, 76, 11, 0, 14)
    for s in (-1, 1):
        p.d.polygon(p.pts([(256 + s * 2.4, 76), (256 + s * 9, 72), (256 + s * 7.6, 78)]), fill=255)
        p.mass([(256 + s * 24, 86), (256 + s * 50, 78), (256 + s * 70, 48), (256 + s * 80, 56), (256 + s * 78, 92), (256 + s * 56, 112), (256 + s * 30, 116)], 255, True, 2)
        p.carve([(256 + s * 38, 100), (256 + s * 60, 90), (256 + s * 72, 64)], 1.4)
        for k in (-1, 0, 1): p.limb([(256 + s * 74, 48, 2.6), (256 + s * (76 + k * 5), 36 - abs(k) * -2, 1.4)], 255, 0)
    for s in (-1, 1):
        x = 256 + s * 78
        for n in range(3):
            q = [(x, 34)]
            while q[-1][1] > -10: q.append((q[-1][0] - s * p.r.uniform(2, 20), q[-1][1] - p.r.uniform(6, 14)))
            p.pen(q, 1.5, 255, False)
    for s, y in ((-1, 150), (1, 138), (-1, 60), (1, 20)):
        x = 256 + s * (118 if y > 100 else 100)
        p.mass([(x, y), (x - 12, y - 4), (x - 13, y - 13), (x, y - 8), (x + 13, y - 13), (x + 12, y - 4)], 255, False, 1.6)
    p.cloak(170, 246, 44, shield=True)
    return p.done()


def fiend():
    p = Cut(48)
    p.rays(256, 170, 60, 230, 60, math.pi * 1.03, math.pi * 1.97, 130, 1.0)
    # a gate of broken stone behind it
    for s in (-1, 1):
        p.mass([(256 + s * 176, 222), (256 + s * 172, 96), (256 + s * 164, 48), (256 + s * 200, 30), (256 + s * 216, 90), (256 + s * 220, 222)], 200, False, 2)
        for y in (84, 120, 156, 190): p.carve([(256 + s * 170, y), (256 + s * 220, y - 5)], 1.4, False)
    # wings
    for s in (-1, 1):
        g = lambda a, b: (256 + s * a, b)
        p.mass([g(20, 96), g(48, 52), g(84, 14), g(128, 24), g(158, 60), g(168, 118), g(144, 104), g(132, 134), g(112, 116), g(94, 146), g(76, 124), g(52, 146), g(30, 130)], 255, True, 2)
        for q in ((g(28, 104), g(64, 66), g(86, 18)), (g(34, 110), g(88, 84), g(152, 62)), (g(36, 116), g(82, 108), g(126, 128)), (g(36, 120), g(66, 122), g(88, 140))): p.carve(q, 1.7)
        p.mass([g(82, 18), g(78, -2), g(92, 12)], 255, False, 0)
    # hooves, thighs, chest
    for s in (-1, 1):
        g = lambda a, b, r: (256 + s * a, b, r)
        p.limb([g(12, 150, 17), g(34, 176, 13), g(24, 200, 7), g(34, 226, 6)])
        p.mass([(256 + s * 24, 236), (256 + s * 26, 222), (256 + s * 42, 222), (256 + s * 48, 236)], 255, False, 1)
        p.fur([(256 + s * 30, 150), (256 + s * 46, 178), (256 + s * 34, 200)], 7, 5, .7, 255, 1, s)
    p.mass([(256, 72), (222, 78), (206, 96), (214, 124), (232, 144), (236, 164), (256, 170), (276, 164), (280, 144), (298, 124), (306, 96), (290, 78)], 255, True, 2)
    p.carve([(256, 92), (256, 154)], 1.6, False)
    for s in (-1, 1):
        p.carve([(256 + s * 4, 112), (256 + s * 22, 114), (256 + s * 38, 100)], 1.7)
        for k in range(3): p.carve([(256 + s * 4, 126 + k * 11), (256 + s * 18, 127 + k * 11)], 1.4, False)
    # head, horns, the burning in it
    p.mass([(256, 42), (242, 48), (238, 64), (246, 80), (256, 88), (266, 80), (274, 64), (270, 48)], 255, True, 2)
    for s in (-1, 1):
        p.mass([(256 + s * 10, 48), (256 + s * 34, 42), (256 + s * 42, 16), (256 + s * 26, 0), (256 + s * 31, 18), (256 + s * 24, 30), (256 + s * 8, 38)], 255, True, 1.4)
        p.d.polygon(p.pts([(256 + s * 3, 63), (256 + s * 14, 56), (256 + s * 12, 65)]), fill=0)
    p.carve([(248, 76), (256, 73), (264, 76)], 2)
    # arms: a great sword down, a hand of fire up
    p.limb([(214, 92, 12), (188, 116, 9), (196, 146, 7)]); p.limb([(298, 92, 12), (328, 106, 9), (338, 78, 7)])
    p.d.polygon(p.pts([(190, 158), (204, 156), (176, 236), (164, 240), (162, 228)]), fill=0)
    p.d.polygon(p.pts([(193, 160), (201, 158), (175, 232), (167, 236), (165, 228)]), fill=255); p.pen([(180, 152), (214, 160)], 3.6, 255, False); p.pen([(198, 156), (204, 138)], 3, 255, False)
    fire(p, 340, 74, 42); fire(p, 330, 76, 24); fire(p, 350, 76, 26)
    floor(p, 236, 16)
    p.pen([(70, 237), (442, 237)], 1.3)
    for i, x in enumerate(range(86, 440, 24)):
        if abs(x - 256) > 66: fire(p, x, 240, (26, 15, 21)[i % 3])
    p.cloak(256, 252, 38, sword=True)
    return shrink(p, 0.93).done()


# ---------------------------------------------------------------- sagas.tga

def chasm():
    """A bridge of rope over nothing, and the lights on the other side."""
    p = Cut(51)
    p.d.rectangle([0, 0, W * S, H * S], fill=235)
    p.r.seed(8)
    inside = spline([(-20, 120), (40, 66), (110, 40), (200, 18), (300, 14), (400, 36), (480, 70), (540, 130), (540, 178), (420, 180), (396, 256), (116, 256), (92, 180), (-20, 178)])
    clear(p, inside); p.line(inside + [inside[0]], 1.6)
    for x, h, w in ((96, 44, 12), (134, 66, 14), (190, 34, 10), (238, 52, 12), (318, 40, 11), (362, 74, 15), (408, 42, 11)):
        t = 18 + abs(x - 256) * .16
        p.mass([(x - w, t - 12), (x + w, t - 12), (x + 1.5, t + h), (x - 1.5, t + h)], 255, False, 1.4); p.carve([(x - w * .3, t), (x - 1, t + h * .7)], 1, False)
    # the far doors
    p.rays(256, 104, 26, 74, 40, math.pi, TAU, 150)
    p.shape([(232, 142), (232, 104)] + arc(256, 104, 24, 180, 360, 14) + [(280, 142)], 1.8); p.pen([(256, 80), (256, 142)], 1.2, 255, False)
    for x in (240, 272): p.pen([(x, 92), (x, 142)], .9, 200, False)
    p.pen([(210, 143), (302, 143)], 1.6, 255, False)
    for x in (218, 294): p.pen([(x, 143), (x, 122)], 2, 255, False); fire(p, x, 122, 14)
    # the two cliffs
    for s in (-1, 1):
        for k in range(12):
            y = 188 + k * 6
            x = 256 + s * (170 - k * 2.4)
            p.carve([(x + s * 4, y), (x + s * p.r.uniform(18, 60), y + p.r.uniform(-3, 5))], 1.3)
    # the bridge sags toward us
    top = lambda t, w: (256 + w * (1 - t) ** 1.0, 142 + 96 * (1 - t) ** 1.6)
    for w, dy, lw in ((46, 0, 2), (-46, 0, 2), (56, -34, 1.6), (-56, -34, 1.6)):
        p.pen([(256 + w * (0.24 + .76 * (1 - t / 12)), 142 + 100 * (1 - t / 12) ** 1.5 + dy * (.3 + .7 * (1 - t / 12))) for t in range(13)], lw)
    for i in range(15):
        t = i / 15
        u = 1 - t
        y, hw = 142 + 100 * u ** 1.5, 46 * (.24 + .76 * u)
        if i not in (5, 9): p.shape([(256 - hw, y), (256 + hw, y), (256 + hw, y + 5 * u + 1), (256 - hw, y + 5 * u + 1)], 1.2, 255 if i % 2 else 0)
        for s in (-1, 1): p.pen([(256 + s * hw, y), (256 + s * hw * 1.2, y - 34 * (.3 + .7 * u))], .8, 210, False)
    for x, y, h in ((250, 172, 20), (262, 184, 25), (246, 200, 32)): p.cloak(x, y, h, hood=x == 262, staff=1 if x == 246 else None)
    for i in range(24):
        x, y = p.r.uniform(150, 362), p.r.uniform(200, 252)
        if abs(x - 256) > 56: p.pen([(x, y), (x, y + p.r.uniform(6, 20))], .7, 110, False)
    return p.done()


def doors():
    """Two doors taller than a house, one of them open."""
    p = Cut(52)
    p.d.rectangle([0, 0, W * S, 222 * S], fill=230)
    p.r.seed(6)
    for y in range(8, 222, 20):
        p.carve([(0, y), (512, y)], 1.2, False)
        for x in range((y // 20 % 2) * 22 - 20, 520, 46): p.carve([(x + p.r.uniform(-3, 3), y), (x, y + 20)], 1.1, False)
    clear(p, [(168, 224), (168, 98)] + arc(256, 98, 88, 180, 360, 26) + [(344, 224)])
    p.pen([(168, 224), (168, 98)] + arc(256, 98, 88, 180, 360, 26) + [(344, 224)], 2.6, 255, False)
    p.pen([(156, 224), (156, 98)] + arc(256, 98, 100, 180, 360, 26) + [(356, 224)], 4, 0, False)
    # what is coming out of it
    p.rays(300, 226, 24, 150, 34, math.pi * 1.22, math.pi * 1.62, 200, 1.2)
    # the shut leaf, with its bands and a face for a knocker
    leaf = [(170, 224), (170, 98)] + arc(256, 98, 86, 180, 270, 16) + [(256, 224)]
    p.mass(leaf, 255, False, 2)
    for x in (190, 212, 234): p.carve([(x, 222), (x, 98 - 82 * math.sin(math.acos(max(-1, min(1, (x - 256) / 86)))) + 4)], 1.4, False)
    for y in (84, 146, 200):
        clear(p, [(174, y - 6), (252, y - 6), (252, y + 6), (174, y + 6)]); p.pen([(174, y - 6), (252, y - 6)], 1.2, 255, False); p.pen([(174, y + 6), (252, y + 6)], 1.2, 255, False)
        for x in (184, 200, 216, 232, 246): p.disc(x, y, 2.4)
    p.disc(236, 116, 11, 0); p.disc(236, 114, 8.6); p.disc(233, 112, 1.6, 0); p.disc(239, 112, 1.6, 0); p.ring(236, 125, 7, 2.2)
    # the open leaf, seen on its edge
    p.mass([(342, 224), (342, 98), (332, 62), (314, 86), (314, 236)], 255, False, 2)
    for y in (100, 150, 204): p.carve([(315, y + 5), (341, y)], 2.4, False)
    for s in (-1, 1): # guardians on plinths
        x = 256 + s * 150
        clear(p, [(x - 30, 224), (x - 30, 94), (x + 30, 94), (x + 30, 224)])
        p.shape([(x - 24, 224), (x - 20, 194), (x + 20, 194), (x + 24, 224)], 1.6)
        p.mass([(x - 13, 194), (x - 18, 160), (x - 16, 132), (x, 126), (x + 16, 132), (x + 18, 160), (x + 13, 194)], 255, True, 0)
        p.disc(x, 118, 9, 255, 11); p.pen([(x + s * -20, 194), (x + s * -20, 100)], 2.6, 255, False)
        p.mass([(x + s * -20, 88), (x + s * -20 - 5, 102), (x + s * -20 + 5, 102)], 255, False, 0)
        p.carve([(x - 5, 117), (x + 5, 117)], 2, False); p.carve([(x, 132), (x, 190)], 1.4, False); p.carve([(x - 14, 152), (x + 14, 152)], 1.4, False)
    floor(p, 224, 22)
    p.pen([(20, 225), (492, 225)], 1.4)
    for x, h, kw in ((250, 40, dict(sword=True)), (284, 36, dict(hood=True, staff=1)), (222, 34, dict(hood=True))): p.cloak(x, 248, h, **kw)
    return p.done()


def healer():
    """The spirit among the stones, and the one she sends back."""
    p = Cut(53)
    moon(p, 256, 74, 50)
    for x, h in ((40, 84), (66, 104), (92, 70), (424, 78), (450, 108), (478, 86)): p.pine(x, 206, h, 130)
    p.hill(-40, 552, 214, 18, 220, 1.2)
    # her wings, feather by feather
    for s in (-1, 1):
        for i in range(9):
            a = math.radians(-78 + i * 17)
            ln = 104 - i * 7
            x0, y0 = 256 + s * 10, 96 + i * 3
            x1, y1 = x0 + s * math.cos(a) * ln, y0 + math.sin(a) * ln
            nx, ny = -math.sin(a) * 8, math.cos(a) * 8
            p.mass([(x0, y0), ((x0 + x1) / 2 + s * nx, (y0 + y1) / 2 + ny), (x1, y1), ((x0 + x1) / 2 - s * nx, (y0 + y1) / 2 - ny)], 255, True, 1.5)
            p.carve([(x0, y0), (x1 - s * math.cos(a) * 12, y1 - math.sin(a) * 12)], .9, False)
    p.mass([(256, 88), (242, 96), (240, 126), (234, 170), (224, 212), (244, 206), (256, 214), (270, 206), (288, 212), (278, 170), (272, 126), (270, 96)], 255, True, 2.2)
    for q in (((250, 120), (246, 160), (238, 200)), ((262, 120), (266, 160), (274, 200))): p.carve(q, 1.4)
    p.disc(256, 80, 10, 0, 12); p.disc(256, 80, 8.6, 255, 10); p.ring(256, 62, 14, 1.6, 255, 4)
    p.limb([(268, 106, 4.6), (286, 124, 3.6), (300, 136, 2.6)]); p.limb([(244, 106, 4.6), (228, 126, 3.6), (220, 144, 2.6)])
    # stones, leaning
    for x, y, h, t in ((104, 226, 44, -.08), (152, 234, 34, .1), (386, 230, 40, .07), (430, 224, 34, -.12), (62, 222, 28, .1)):
        q = [(x - h * .36, y), (x - h * .36, y - h * .7)] + arc(x, y - h * .7, h * .36, 180, 360, 10) + [(x + h * .36, y)]
        q = [(a + (y - b) * t, b) for a, b in q]
        p.shape(q, 1.7); p.hatch([q[len(q) // 2], *q[len(q) // 2:], (x, y)], 80, 3, .8, 200)
        p.pen([(x - h * .16 + h * .5 * t, y - h * .62), (x + h * .16 + h * .5 * t, y - h * .62)], 1.4, 255, False); p.pen([(x + h * .55 * t, y - h * .8), (x + h * .3 * t, y - h * .36)], 1.4, 255, False)
    # the shade, drawn only in outline
    f = lambda a, b: (330 + a, 238 + b)
    ghost = spline([f(-7, -40), f(-13, -30), f(-16, -8), f(-10, 2), f(-3, -4), f(4, 3), f(11, -4), f(16, -8), f(12, -30), f(6, -40)])
    clear(p, ghost); p.line(ghost + [ghost[0]], 1.2, 220); p.disc(*f(0, -47), 7.4, 0); p.ring(*f(0, -47), 7, 1.2, 220)
    p.hatch(ghost, 90, 4, .7, 130)
    for i in range(16):
        x, y = p.r.uniform(296, 366), p.r.uniform(176, 236)
        p.disc(x, y, 1, 200)
    p.grass(40, 470, 236, 50, 8, 200); p.ground(50, 460, 236, 16, 150, 16)
    return shrink(p, 0.94).done()


def marchers():
    """The company along a ridge at evening."""
    p = Cut(54)
    p.rays(300, 150, 76, 230, 72, math.pi, TAU, 150, 1.0)
    p.shape(arc(300, 158, 66, 180, 360, 36), 1.6)
    for y in (120, 134, 146): p.pen([(300 - math.sqrt(max(0, 66 ** 2 - (158 - y) ** 2)) + 3, y), (300 + math.sqrt(max(0, 66 ** 2 - (158 - y) ** 2)) - 3, y)], .9, 150, False)
    p.ridge([(0, 186), (46, 158), (90, 178), (140, 150), (190, 176)], 256, .9, True, 130)
    p.ridge([(400, 176), (440, 146), (476, 168), (512, 150)], 256, .9, True, 130)
    crest = spline([(-20, 214), (60, 204), (140, 186), (230, 176), (330, 172), (420, 184), (532, 208)], False)
    p.d.polygon(p.pts(crest + [(540, 260), (-20, 260)]), fill=0)
    q = crest + [(540, 236), (400, 214), (300, 206), (180, 214), (60, 240), (-20, 250)]
    p.d.polygon(p.pts(q), fill=255)
    for i in range(34):
        x, y = p.r.uniform(20, 490), p.r.uniform(188, 236)
        p.carve([(x, y), (x + p.r.uniform(10, 30), y + p.r.uniform(-3, 3))], 1.0)
    at = lambda x: min(crest, key=lambda c: abs(c[0] - x))[1] + 2
    # side on, walking right
    def walker(x, h, what=None, ink=255):
        y = at(x); u = h / 10
        p.limb([(x, y - 4 * u, .9 * u), (x - 1.5 * u, y - 2 * u, .7 * u), (x - 2.2 * u, y, .55 * u)], ink, 0); p.limb([(x, y - 4 * u, .9 * u), (x + 1.4 * u, y - 2.2 * u, .7 * u), (x + 1.3 * u, y, .55 * u)], ink, 0)
        p.mass([(x + .5 * u, y - 8.2 * u), (x + 1.4 * u, y - 6.4 * u), (x + 1.2 * u, y - 3.4 * u), (x - 1.4 * u, y - 2.6 * u), (x - 3.6 * u, y - 2.4 * u), (x - 2 * u, y - 6 * u), (x - .8 * u, y - 8.2 * u)], ink, True, 1)
        p.disc(x + .5 * u, y - 9.2 * u, 1.1 * u, ink, 1.25 * u)
        if what == "staff": p.pen([(x + 2.6 * u, y), (x + 2.2 * u, y - 11.6 * u)], .5 * u, ink, False); p.disc(x + 2.2 * u, y - 12 * u, .8 * u, ink)
        if what == "spear": p.pen([(x - 1.8 * u, y - 3 * u), (x + 3.4 * u, y - 13 * u)], .45 * u, ink, False)
        if what == "bow": p.pen(arc(x - .6 * u, y - 7 * u, 4 * u, 100, 250, 12), .5 * u, ink)
        if what == "pack": p.mass([(x - .9 * u, y - 8.4 * u), (x - 3 * u, y - 8.2 * u), (x - 3.2 * u, y - 5 * u), (x - 1 * u, y - 4.8 * u)], ink, True, .8)
        if what == "banner":
            p.pen([(x + 1.8 * u, y - 4 * u), (x + 2.2 * u, y - 17 * u)], .5 * u, ink, False)
            p.mass([(x + 2.2 * u, y - 17 * u), (x - 1.5 * u, y - 16.4 * u), (x - 5.4 * u, y - 17 * u), (x - 4 * u, y - 14.8 * u), (x - 5.6 * u, y - 12.8 * u), (x - 1.6 * u, y - 13 * u), (x + 2.1 * u, y - 12.4 * u)], ink, True, .8)
    for x, h, w in ((136, 42, "pack"), (188, 52, "bow"), (246, 46, "staff"), (302, 54, "spear"), (368, 54, "banner")): walker(x, h, w)
    # a dog, because there is always a dog
    y = at(416)
    p.limb([(404, y - 11, 4), (420, y - 12, 4.4)]); p.limb([(422, y - 14, 3), (430, y - 20, 3.4), (437, y - 18, 1.8)]); p.pen([(402, y - 13), (393, y - 22)], 2)
    for a, b in ((404, 400), (407, 410), (419, 416), (422, 426)): p.pen([(a, y - 9), (b, y)], 2, 255, False)
    for x, y, s in ((120, 70, 9), (146, 84, 7), (96, 92, 6), (430, 74, 8)): p.bird(x, y, s)
    return p.done()


def bridge():
    """One traveller on an old stone bridge."""
    p = Cut(55)
    p.sun(120, 74, 22, 40, 50)
    p.ridge([(180, 150), (236, 96), (284, 134), (340, 78), (396, 130), (450, 96), (512, 140)], 200, 1.0, True, 160)
    p.hill(-60, 230, 162, 30, 190, 1); p.hill(300, 580, 160, 28, 190, 1)
    for x, h in ((24, 60), (48, 78), (76, 58), (100, 42), (424, 48), (452, 66), (482, 82)): p.pine(x, 156, h, 210)
    # water
    clear(p, [(0, 178), (512, 178), (512, 256), (0, 256)])
    # the span: three arches
    deck = spline([(40, 172), (130, 150), (256, 138), (382, 150), (472, 172)], False)
    p.d.polygon(p.pts(deck + [(472, 214), (40, 214)]), fill=0)
    p.d.polygon(p.pts(deck + [(472, 214), (40, 214)]), fill=235)
    for cx, r, ry in ((148, 38, 44), (256, 48, 58), (364, 38, 44)):
        clear(p, arc(cx, 216, r, 180, 360, 24, ry))
        p.d.line(p.pts(arc(cx, 216, r + 7, 180, 360, 24, ry + 7)), fill=0, width=5)
        for a in range(190, 360, 17): p.carve([(cx + r * math.cos(math.radians(a)), 216 + ry * math.sin(math.radians(a))), (cx + (r + 7) * math.cos(math.radians(a)), 216 + (ry + 7) * math.sin(math.radians(a)))], 1.1, False)
    for x in range(56, 470, 22): p.carve([(x, 176 + (x % 3) * 3), (x + 13, 176 + (x % 3) * 3)], 1, False)
    for cx in (202, 310): p.mass([(cx - 10, 224), (cx - 7, 186), (cx + 7, 186), (cx + 10, 224)], 255, False, 1.4)
    par = [(x, y - 9) for x, y in deck]
    p.d.polygon(p.pts(par + deck[::-1]), fill=0); p.line(par, 2.2); p.line(deck, 1.2)
    for i in range(3, len(deck) - 2, 3): p.pen([par[i], deck[i]], 1.2, 255, False)
    # reflections, reeds, a boat
    for i in range(60):
        x, y = p.r.uniform(10, 500), p.r.uniform(218, 252)
        ln = 10 + (y - 210) * .5
        p.pen([(x - ln / 2, y), (x, y - 1), (x + ln / 2, y)], .9, 170)
    p.mass([(388, 226), (396, 236), (440, 236), (452, 224), (436, 229), (404, 230)], 255, True, 1.6); p.cloak(420, 230, 26, hood=True); p.pen([(412, 212), (384, 242)], 1.4, 255, False)
    y = 129
    p.cloak(268, y + 2, 46, staff=1)
    p.mass([(258, y - 34), (268, y - 38), (278, y - 34), (277, y - 18), (259, y - 18)], 255, True, 1.4); p.carve([(260, y - 27), (276, y - 27)], 1.4, False)
    for x, yy, s in ((200, 60, 8), (222, 72, 6), (184, 80, 5)): p.bird(x, yy, s)
    return p.done()


def maptable():
    """The whole tale pinned out on a table by candlelight."""
    p = Cut(56)
    p.rays(256, 66, 30, 150, 50, 0, TAU, 110)
    # the lamp over it
    p.pen([(256, 0), (256, 34)], 1.4, 255, False)
    p.mass([(230, 58), (242, 38), (256, 32), (270, 38), (282, 58)], 255, True, 1.6); p.shape([(236, 58), (276, 58), (271, 76), (241, 76)], 1.4); fire(p, 256, 76, 15)
    # the table in perspective, the map over its edge
    p.shape([(116, 136), (396, 136), (486, 226), (26, 226)], 1.8); p.mass([(26, 226), (486, 226), (486, 240), (26, 240)], 255, False, 0)
    p.carve([(34, 233), (478, 233)], 1, False)
    m = [(142, 142), (372, 142), (430, 214), (420, 220), (84, 220), (92, 212)]
    p.shape(m, 1.8); p.hatch([(84, 220), (92, 212), (430, 214), (420, 220)], 90, 3, 1, 230)
    at = lambda u, v: (256 + (u - .5) * (230 + 108 * v), 143 + 70 * v)
    coast = spline([at(*q) for q in ((.12, .2), (.24, .1), (.36, .2), (.33, .42), (.42, .6), (.3, .86), (.14, .76), (.08, .5))])
    p.shape(coast, 1.3); p.hatch(coast, 30, 7, .6, 110)
    coast2 = spline([at(*q) for q in ((.62, .16), (.78, .1), (.9, .28), (.92, .6), (.8, .9), (.66, .8), (.7, .52), (.58, .36))])
    p.shape(coast2, 1.3); p.hatch(coast2, 30, 7, .6, 110)
    for u, v in ((.2, .34), (.24, .3), (.28, .36), (.8, .3), (.84, .36), (.76, .7)):
        x, y = at(u, v); p.pen([(x - 6, y + 4), (x, y - 5), (x + 6, y + 4)], 1.2, 255, False)
    path = [at(*q) for q in ((.2, .72), (.27, .52), (.36, .34), (.5, .42), (.64, .3), (.76, .5), (.82, .74))]
    q = spline(path, False, 14)
    for i in range(0, len(q) - 3, 5): p.pen([q[i], q[i + 2]], 2, 255, False)
    for x, y in path[::2]: # pins with their threads
        p.pen([(x, y), (x + 3, y - 16)], 1.3, 255, False); p.disc(x + 4, y - 19, 4)
    x, y = path[-1]; p.pen([(x - 5, y + 9), (x + 7, y + 17)], 2.6, 255, False); p.pen([(x + 7, y + 9), (x - 5, y + 17)], 2.6, 255, False)
    # a compass, a dagger through the corner, sealed letters, a mug
    x, y = at(.5, .82); p.ring(x, y, 17, 1.8, 255, 8); p.mass([(x, y - 7), (x + 3, y), (x, y + 7), (x - 3, y)], 255, False, 0)
    p.d.polygon(p.pts([(388, 172), (394, 170), (398, 120), (392, 116), (386, 120)]), fill=255); p.carve([(392, 124), (391, 166)], 1, False); p.pen([(376, 118), (408, 118)], 3.4, 255, False); p.pen([(392, 116), (392, 98)], 4, 255, False); p.disc(392, 95, 4)
    for dx, dy in ((0, 0), (7, -7)):
        p.shape([(58 + dx, 196 + dy), (100 + dx, 190 + dy), (108 + dx, 208 + dy), (62 + dx, 214 + dy)], 1.4); p.pen([(58 + dx, 196 + dy), (84 + dx, 204 + dy), (100 + dx, 190 + dy)], 1, 230, False); p.disc(84 + dx, 205 + dy, 4)
    p.mass([(436, 176), (460, 176), (458, 208), (438, 208)], 255, True, 1.6); p.ring(464, 191, 8, 3); p.carve([(439, 183), (458, 183)], 1.3, False)
    # those bent over it
    for x, h, s in ((158, 100, 1), (354, 104, -1)):
        p.mass([(x - 30, 136), (x - 28, 104), (x - 14, 88), (x, 84), (x + 14, 88), (x + 28, 104), (x + 30, 136)], 255, True, 2)
        p.disc(x + s * 5, 70, 12, 0, 14); p.disc(x + s * 5, 70, 11, 255, 13)
        p.limb([(x + s * 20, 104, 7), (x + s * 38, 128, 5.4), (x + s * 52, 148, 3.4)]); p.carve([(x - 12, 100), (x - 8, 130)], 1.3); p.carve([(x + 10, 100), (x + 8, 130)], 1.3)
    p.mass([(144, 62), (150, 50), (168, 48), (178, 60), (176, 66), (150, 68)], 255, True, 1)
    p.mass([(334, 74), (346, 88), (360, 78), (352, 98), (340, 96)], 255, True, 0)
    p.shape([(60, 240), (72, 240), (76, 256), (62, 256)], 1.4, 255); p.shape([(440, 240), (452, 240), (450, 256), (436, 256)], 1.4, 255)
    return p.done()


def gavel():
    """Going once."""
    p = Cut(57)
    for x in (74, 438):
        p.mass([(x - 15, 216), (x - 12, 30), (x + 12, 30), (x + 15, 216)], 255, False, 1.4); p.mass([(x - 20, 30), (x - 16, 16), (x + 16, 16), (x + 20, 30)], 255, False, 1)
        for k in (-5, 1, 7): p.carve([(x + k, 38), (x + k, 210)], 1.2, False)
    # drapes and the banner with the scales
    for s in (-1, 1): p.shape(spline([(256 + s * 164, 14), (256 + s * 110, 50), (256 + s * 40, 22)], False) + [(256 + s * 40, 10), (256 + s * 164, 6)], 1.4); p.hatch([(256 + s * 164, 14), (256 + s * 110, 50), (256 + s * 40, 22)], 80, 6, .9, 180)
    p.rays(256, 92, 60, 120, 40, math.pi, TAU, 130)
    p.mass([(224, 12), (288, 12), (288, 62), (256, 78), (224, 62)], 255, False, 2)
    p.carve([(256, 20), (256, 60)], 2, False); p.carve([(238, 30), (274, 30)], 2, False)
    for x in (238, 274): p.carve([(x, 30), (x - 6, 44), (x + 6, 44), (x, 30)], 1.3, False); p.d.pieslice([(x - 7) * S, 38 * S, (x + 7) * S, 50 * S], 0, 180, fill=0)
    # the desk, and the auctioneer behind it
    p.mass([(256, 110), (238, 114), (228, 132), (226, 164), (286, 164), (284, 132), (274, 114)], 255, True, 2); p.carve([(256, 118), (256, 160)], 1.4, False)
    p.disc(256, 98, 12, 0, 14); p.disc(256, 98, 10.6, 255, 12.4); p.mass([(238, 92), (246, 88), (246, 72), (266, 72), (266, 88), (274, 92)], 255, False, 1.4); p.carve([(247, 85), (265, 85)], 1.4, False)
    p.limb([(280, 124, 6), (304, 116, 5), (312, 92, 4)]); p.limb([(232, 126, 6), (212, 142, 5), (222, 156, 4)])
    p.pen([(312, 94), (318, 70)], 3, 255, False); p.mass([(300, 60), (304, 50), (338, 60), (334, 72)], 255, False, 1.4); p.carve([(309, 53), (306, 63)], 1.2, False); p.carve([(331, 59), (328, 69)], 1.2, False)
    p.rays(322, 58, 26, 38, 14, math.pi * 1.1, math.pi * 1.9, 230, 1.2)
    p.shape([(178, 158), (334, 158), (340, 168), (172, 168)], 1.8, 255); p.shape([(184, 168), (328, 168), (328, 222), (184, 222)], 1.8)
    for x in (196, 246, 296): p.shape([(x - 4, 176), (x + 26, 176), (x + 26, 214), (x - 4, 214)], 1.2); p.hatch([(x + 8, 176), (x + 26, 176), (x + 26, 214), (x + 8, 214)], 90, 3, .8, 170)
    # what is for sale: a sword on a stand, a helm, a bottle
    p.pen([(120, 160), (166, 116)], 3, 255, False); p.pen([(152, 116), (168, 132)], 2.6, 255, False); p.shape([(112, 168), (166, 168), (166, 176), (112, 176)], 1.4, 255); p.shape([(120, 176), (158, 176), (158, 222), (120, 222)], 1.4)
    p.shape([(346, 168), (400, 168), (400, 176), (346, 176)], 1.4, 255); p.shape([(354, 176), (392, 176), (392, 222), (354, 222)], 1.4)
    p.mass([(358, 168), (358, 144), (372, 132), (386, 144), (386, 168), (378, 168), (376, 154), (368, 154), (366, 168)], 255, True, 1.4); p.mass([(370, 134), (374, 116), (392, 122), (382, 134)], 255, True, 0)
    floor(p, 222, 0)
    p.pen([(30, 223), (482, 223)], 1.4, 255, False)
    # the crowd, hands up
    p.r.seed(12)
    for i, x in enumerate(range(60, 470, 34)):
        h = 48 + (i * 7) % 12
        p.cloak(x + p.r.uniform(-5, 5), 268, h, hood=i % 3 == 1)
        if i % 3 == 0:
            p.limb([(x + 9, 232, 3.6), (x + 16, 214, 3), (x + 14, 200, 2.6)]); p.shape([(x + 6, 184), (x + 24, 184), (x + 24, 198), (x + 6, 198)], 1.5)
    return p.done()


def eyrie():
    """The flight master's tower, and the world below it."""
    p = Cut(58)
    p.sun(380, 66, 20, 40, 46)
    p.ridge([(150, 210), (210, 170), (260, 200), (320, 158), (380, 200), (440, 166), (512, 206)], 256, .9, True, 150)
    for x in range(200, 512, 15): p.pine(x + (x * 3) % 6, 246 - (x * 7) % 12, 15 + (x * 5) % 9, 170)
    p.pen([(512, 226), (440, 236), (360, 228), (290, 244), (230, 238)], 2, 230)
    uiplates.cloud(p, 300, 150, 130, 210); uiplates.cloud(p, 450, 122, 110, 200)
    # the tower of rough posts, its roof and landing
    for a, b in (((64, 256), (78, 126)), ((150, 256), (136, 126))): p.pen([a, b], 6, 255, False)
    for y0, y1 in ((250, 204), (204, 162), (162, 128)):
        t0, t1 = (256 - y0) / 130, (256 - y1) / 130
        p.pen([(64 + 14 * t0, y0), (150 - 14 * t1, y1)], 2.6, 255, False); p.pen([(150 - 14 * t0, y0), (64 + 14 * t1, y1)], 2.6, 255, False); p.pen([(64 + 14 * t1, y1), (150 - 14 * t1, y1)], 2.6, 255, False)
    p.mass([(34, 122), (214, 122), (222, 114), (222, 130), (34, 130)], 255, False, 1.4)
    for x in range(48, 214, 15): p.carve([(x, 122), (x, 130)], 1.2, False)
    for x in (52, 126): p.pen([(x, 122), (x, 58)], 3.4, 255, False)
    p.mass([(28, 66), (88, 24), (150, 66), (140, 70), (88, 40), (38, 70)], 255, False, 1.6)
    p.hatch([(38, 68), (88, 38), (140, 68)], 40, 5, 1, 220); p.pen([(88, 24), (88, 6)], 1.6, 255, False); p.mass([(88, 7), (112, 11), (88, 18)], 255, True, 0)
    p.mass([(58, 122), (56, 108), (70, 102), (84, 108), (82, 122)], 255, True, 1)
    p.cloak(104, 122, 34, staff=-1)
    # a beast waiting on the edge, and one already gone
    f = lambda a, b: (186 + a, 118 + b)
    p.limb([(*f(-26, -12), 9), (*f(-6, -18), 11), (*f(8, -30), 8), (*f(16, -44), 6)])
    p.mass([f(10, -48), f(18, -54), f(28, -50), f(36, -42), f(32, -38), f(24, -38), f(12, -38)], 255, True, 0); p.disc(*f(23, -46), 1.4, 0)
    p.mass([f(-4, -28), f(-18, -46), f(-46, -54), f(-60, -42), f(-52, -28), f(-40, -18), f(-14, -14)], 255, True, 1.6)
    for q in ((f(-8, -24), f(-28, -38), f(-52, -42)), (f(-10, -20), f(-28, -28), f(-48, -30))): p.carve(q, 1.5)
    p.limb([(*f(-28, -10), 5), (*f(-34, 0), 3), (*f(-26, 4), 2.4)]); p.limb([(*f(2, -10), 4), (*f(4, 0), 2.6), (*f(12, 4), 2)]); p.limb([(*f(-34, -14), 3), (*f(-54, -8), 2), (*f(-66, 0), 1.6)])
    uitales.gryphon(p, 356, 92, .56)
    for x, y, s in ((262, 44, 7), (282, 56, 5), (440, 40, 6)): p.bird(x, y, s)
    return shrink(p, 0.95).done()


# ---------------------------------------------------------------- wonders.tga: every traveller's

def tower(p, x, y, w, h, roof=1.0, ink=255, windows=True, crown=False):
    """A round stone tower standing on y."""
    p.shape([(x - w / 2, y), (x - w * .44, y - h), (x + w * .44, y - h), (x + w / 2, y)], 1.5, 0, ink)
    p.hatch([(x + w * .06, y), (x + w * .06, y - h), (x + w * .44, y - h), (x + w / 2, y)], 90, 2.6, .9, int(ink * .85))
    if crown:
        p.shape([(x - w * .56, y - h), (x - w * .56, y - h - w * .3), (x + w * .56, y - h - w * .3), (x + w * .56, y - h)], 1.4, 0, ink)
        for i in range(4): p.d.rectangle([(x - w * .56 + i * w * .31) * S, (y - h - w * .5) * S, (x - w * .56 + i * w * .31 + w * .17) * S, (y - h - w * .3) * S], fill=ink)
    if roof:
        p.mass([(x - w * .62, y - h), (x, y - h - w * 1.5 * roof), (x + w * .62, y - h)], ink, False, 1.2)
        p.carve([(x - w * .12, y - h - w * .1), (x, y - h - w * 1.3 * roof)], .9, False)
    if windows:
        for k in range(int(h // 26)): p.d.rectangle([(x - w * .2) * S, (y - h + 12 + k * 26) * S, (x - w * .04) * S, (y - h + 21 + k * 26) * S], fill=ink)


def w_portal():
    p = Cut(61)
    p.ridge([(0, 176), (50, 110), (96, 160), (140, 118), (190, 176)], 256, 1, True, 150); p.ridge([(330, 176), (380, 112), (420, 156), (464, 104), (512, 170)], 256, 1, True, 150)
    for x0, y0, d in ((72, 6, 1), (440, 4, -1)):  # lightning, forked
        q, k = [(x0, y0)], 1
        while q[-1][1] < 96: q.append((q[-1][0] + d * k * p.r.uniform(6, 15), q[-1][1] + p.r.uniform(10, 18))); k = -k * .8 if k > 0 else 1
        p.pen(q, 2, 230, False); p.pen([q[3], (q[3][0] - d * 14, q[3][1] + 12), (q[3][0] - d * 11, q[3][1] + 26)], 1.2, 210, False)
    # frame
    p.mass([(148, 220), (156, 56), (356, 56), (364, 220)], 255, False, 2.2); p.mass([(136, 58), (142, 32), (370, 32), (376, 58)], 255, False, 1.6)
    p.mass([(222, 34), (232, 10), (256, 2), (280, 10), (290, 34)], 255, False, 1); p.disc(247, 20, 3.4, 0); p.disc(265, 20, 3.4, 0); p.carve([(248, 29), (264, 29)], 1.6, False)
    clear(p, [(190, 222), (190, 84), (322, 84), (322, 222)])
    # what turns in it
    for k in range(5):
        q = [(256 + math.cos(a / 9 + k * TAU / 5) * (4 + a * 1.35), 152 + math.sin(a / 9 + k * TAU / 5) * (4 + a * 1.4)) for a in range(0, 46)]
        p.line([(max(193, min(319, x)), max(87, min(219, y))) for x, y in q], 2, 255)
    for i in range(30):
        x, y = p.r.uniform(196, 316), p.r.uniform(90, 216); p.disc(x, y, 1, 200)
    # two hooded figures of stone
    for s in (-1, 1):
        g = lambda a, b: (256 + s * a, b)
        p.mass([g(84, 220), g(78, 150), g(80, 108), g(92, 88), g(108, 90), g(116, 112), g(122, 150), g(124, 220)], 255, True, 2.4)
        p.mass([g(82, 104), g(84, 82), g(96, 72), g(108, 84), g(110, 106), g(96, 110)], 255, True, 2); p.disc(*g(94, 94), 6, 0, 8); p.disc(*g(92, 93), 1.3)
        p.pen([g(74, 220), g(74, 96)], 3.4, 255, False); p.mass([g(74, 74), g(69, 100), g(79, 100)], 255, False, 1)
        for k in (92, 104, 114): p.carve([g(k, 118), g(k + 2, 214)], 1.3, False)
        for y in (80, 116, 152, 188): p.carve([g(54 + 20, y), g(66, y)], 1.6, False)
    for i, (a, b) in enumerate(((150, 362), (134, 378), (116, 396), (96, 416))): p.shape([(a, 218 + i * 7), (b, 218 + i * 7), (b, 225 + i * 7), (a, 225 + i * 7)], 1.3)
    p.cloak(256, 240, 32, sword=True); p.cloak(232, 243, 28, staff=-1)
    p.ground(20, 120, 232, 8, 170, 18); p.ground(400, 500, 232, 8, 170, 18)
    return shrink(p, 0.94).done()


def w_span():
    p = Cut(62)
    p.rays(256, 60, 30, 120, 40, 0, TAU, 90); uiplates.cloud(p, 96, 50, 120, 170); uiplates.cloud(p, 424, 40, 110, 160)
    p.ridge([(150, 170), (200, 132), (256, 156), (310, 126), (370, 168)], 200, .9, True, 130)
    # cliffs
    for s in (-1, 1):
        g = lambda a, b: (256 + s * a, b)
        p.mass([g(270, 106), g(210, 108), g(176, 116), g(168, 150), g(150, 180), g(158, 214), g(140, 256), g(270, 256)], 235, False, 1.6)
        for k in range(14): x, y = p.r.uniform(172, 250), p.r.uniform(130, 246); p.carve([g(x, y), g(x - 6, y + 14), g(x - 2, y + 26)], 1.4)
    # the great deck on two piers as tall as hills
    for x in (196, 316):
        p.mass([(x - 20, 256), (x - 15, 118), (x + 15, 118), (x + 20, 256)], 255, False, 2)
        for y in range(136, 250, 14): p.carve([(x - 17, y), (x + 17, y)], 1.1, False); p.carve([(x - 6 + (y % 4) * 4, y), (x - 6 + (y % 4) * 4, y + 14)], 1, False)
    deck = [(56, 100), (456, 100), (456, 120), (56, 120)]
    p.mass(deck, 255, False, 2)
    for a, b in ((100, 176), (216, 296), (336, 412)): clear(p, arc((a + b) / 2, 124, (b - a) / 2, 180, 360, 20, 13))
    p.carve([(60, 106), (452, 106)], 1.3, False)
    for x in range(64, 452, 15): p.d.rectangle([x * S, 92 * S, (x + 8) * S, 101 * S], fill=255)
    # gate towers, and the gap somebody blew in the far one
    for x in (112, 400):
        p.mass([(x - 22, 100), (x - 20, 48), (x + 20, 48), (x + 22, 100)], 255, False, 1.8); clear(p, [(x - 9, 100), (x - 9, 78)] + arc(x, 78, 9, 180, 360, 10) + [(x + 9, 100)])
        for i in range(4): p.d.rectangle([(x - 23 + i * 13) * S, 38 * S, (x - 15 + i * 13) * S, 49 * S], fill=255)
        p.carve([(x - 19, 60), (x + 19, 60)], 1.3, False); p.pen([(x, 38), (x, 14)], 1.4, 255, False); p.mass([(x, 15), (x + 22, 19), (x, 27)], 255, True, 0)
    for x, h in ((226, 20), (250, 24), (278, 21), (300, 18)): p.cloak(x, 98, h, staff=1 if x == 250 else None, hood=x == 278)
    for i in range(40):
        x, y = p.r.uniform(214, 298) if i % 2 else p.r.uniform(110, 400), p.r.uniform(216, 252); p.pen([(x - 8, y), (x, y - 1.4), (x + 8, y)], .9, 170)
    for x, y, s in ((250, 176, 7), (272, 190, 5), (236, 196, 5)): p.bird(x, y, s)
    return p.done()


def w_bay():
    p = Cut(63)
    p.sun(256, 62, 20, 36, 40)
    # the ring of cliffs with houses stacked up both sides
    for s in (-1, 1):
        g = lambda a, b: (256 + s * a, b)
        p.mass([g(270, 40), g(220, 22), g(180, 48), g(150, 40), g(120, 74), g(92, 96), g(74, 140), g(80, 180), g(270, 200)], 225, False, 1.6)
        for k in range(12): x, y = p.r.uniform(110, 250), p.r.uniform(60, 170); p.carve([g(x, y), g(x - 5, y + 12), g(x + 2, y + 24)], 1.2)
        for x, y, w, h in ((206, 96, 40, 24), (156, 92, 34, 20), (232, 142, 44, 28), (180, 138, 40, 26), (130, 140, 36, 24), (104, 172, 34, 22), (200, 178, 46, 26), (150, 180, 40, 22)):
            cx, cy = g(x, y)
            p.d.rectangle([(cx - w / 2 - 3) * S, (cy - h - 13) * S, (cx + w / 2 + 3) * S, (cy + 2) * S], fill=0)
            p.shape([(cx - w / 2, cy), (cx - w / 2, cy - h), (cx + w / 2, cy - h), (cx + w / 2, cy)], 1.3); p.mass([(cx - w / 2 - 5, cy - h + 2), (cx - w * .3, cy - h - 13), (cx + w * .3, cy - h - 13), (cx + w / 2 + 5, cy - h + 2)], 255, False, 1)
            for k in (-1, 1): p.d.rectangle([(cx + k * w * .24 - 3) * S, (cy - h * .72) * S, (cx + k * w * .24 + 3) * S, (cy - h * .38) * S], fill=255)
    clear(p, [(0, 186), (512, 186), (512, 256), (0, 256)])
    # a jaw of a great fish over the way in
    p.mass(arc(256, 96, 48, 180, 360, 20, 44) + arc(256, 96, 38, 360, 180, 20, 30), 255, False, 2)
    for a in range(196, 350, 17):
        x, y = 256 + 39 * math.cos(math.radians(a)), 96 + 31 * math.sin(math.radians(a)); p.d.polygon(p.pts([(x - 3.4, y), (x + 3.4, y), (x + (256 - x) * .16, y + 10)]), fill=255)
    for x in (208, 304): p.mass([(x - 6, 188), (x - 5, 96), (x + 5, 96), (x + 6, 188)], 255, False, 1.4)
    # planks on posts, a ship tied up
    for s in (-1, 1):
        g = lambda a, b: (256 + s * a, b)
        p.shape([g(270, 186), g(70, 186), g(56, 194), g(270, 198)], 1.6)
        for x in range(74, 262, 24): p.pen([g(x, 196), g(x, 222)], 3, 255, False)
        for x in range(66, 262, 11): p.pen([g(x, 187), g(x - 3, 196)], .8, 200, False)
    p.mass([(204, 200), (212, 216), (290, 216), (306, 196), (290, 204), (220, 206)], 255, True, 2); p.pen([(250, 206), (250, 116)], 2.2, 255, False)
    p.shape(spline([(222, 130), (250, 126), (278, 130)], False) + spline([(278, 130), (286, 158), (276, 184)], False) + spline([(276, 184), (250, 177), (224, 184)], False) + spline([(224, 184), (232, 156), (222, 130)], False), 1.5)
    p.hatch([(256, 128), (280, 130), (286, 158), (276, 184), (258, 178)], 84, 3.4, .9, 210); p.mass([(250, 112), (272, 116), (250, 123)], 255, True, 0)
    for i in range(52): x, y = p.r.uniform(10, 502), p.r.uniform(214, 252); p.pen([(x - 10, y), (x, y - 1.6), (x + 10, y)], .9, 180)
    p.cloak(116, 187, 24); p.cloak(392, 187, 26, hood=True); p.bird(180, 26, 7); p.bird(330, 30, 6); p.bird(312, 18, 5)
    return p.done()


def w_karazhan():
    p = Cut(64)
    moon(p, 344, 58, 36)
    stars(p, 20, 90, 9)
    p.ridge([(0, 190), (70, 140), (130, 180), (190, 146), (330, 170), (400, 136), (460, 172), (512, 150)], 256, .9, True, 130)
    # the crooked tower
    body = [(196, 232), (206, 170), (200, 158), (212, 120), (206, 108), (218, 66), (212, 54), (222, 40), (288, 40), (298, 54), (290, 66), (300, 108), (308, 120), (302, 158), (314, 170), (322, 232)]
    p.mass(body, 255, False, 2.4)
    for y, a, b in ((54, 214, 298), (66, 219, 290), (108, 208, 300), (120, 213, 307), (158, 202, 303), (170, 207, 313)): p.carve([(a, y), (b, y)], 1.8, False)
    for x, y, h in ((236, 100, 22), (256, 100, 26), (276, 100, 22), (232, 150, 20), (256, 150, 24), (280, 150, 20), (228, 200, 20), (286, 200, 20)):
        clear(p, [(x - 5, y), (x - 5, y - h * .7), (x, y - h), (x + 5, y - h * .7), (x + 5, y)]); p.pen([(x, y - h + 3), (x, y)], 1, 255, False)
    p.mass([(210, 42), (232, 20), (244, -14), (258, -16), (270, 16), (300, 42)], 255, False, 1.6); p.carve([(240, 34), (250, -6)], 1.2, False); p.carve([(272, 36), (262, 4)], 1.2, False)
    for x, y, h in ((196, 158, 40), (316, 158, 46), (204, 108, 34), (308, 108, 30)): tower(p, x, y + 4, 18, h, 1.1, 255, False)
    clear(p, [(244, 234), (244, 210)] + arc(257, 210, 13, 180, 360, 12) + [(270, 234)]); p.pen([(257, 198), (257, 232)], 1.2, 255, False)
    # dead trees, crows, a broken wall
    for x, h, s in ((92, 92, 1), (430, 100, -1), (394, 60, 1), (136, 56, -1)):
        p.limb([(x, 236, 5), (x + s * 4, 236 - h * .5, 3.4), (x - s * 2, 236 - h, 1.2)])
        for t, a, ln in ((.4, .9, .4), (.55, -.9, .42), (.7, .8, .3), (.82, -.7, .24)):
            yy = 236 - h * t; p.limb([(x + s * 2, yy, 2), (x + s * 2 + math.sin(a) * h * ln, yy - math.cos(a) * h * ln, .7)], 255, 0)
            p.pen([(x + s * 2 + math.sin(a) * h * ln * .6, yy - math.cos(a) * h * ln * .6), (x + s * 2 + math.sin(a * 1.6) * h * ln, yy - h * ln * .4)], 1, 255, False)
    floor(p, 232, 22); p.pen([(30, 234), (482, 234)], 1.4)
    for x in range(150, 200, 13): p.shape([(x, 240), (x, 228 - (x % 5) * 2), (x + 11, 228 - (x % 4) * 2), (x + 11, 240)], 1.2)
    p.cloak(256, 250, 30, hood=True, staff=1)
    for x, y, s in ((160, 60, 7), (140, 76, 6), (176, 84, 5), (336, 120, 6), (356, 132, 5)): p.bird(x, y, s)
    return shrink(p, 0.88).done()


def w_blackrock():
    p = Cut(65)
    p.rays(256, 60, 24, 170, 60, math.pi * 1.04, math.pi * 1.96, 140, 1.0)
    p.mass([(20, 236), (76, 196), (110, 160), (150, 140), (184, 92), (208, 72), (226, 48), (240, 54), (256, 62), (274, 52), (290, 46), (308, 76), (330, 96), (360, 140), (404, 166), (440, 200), (494, 236)], 255, False, 2)
    p.shade([(280, 60), (310, 90), (360, 150), (450, 214), (400, 232), (330, 190), (290, 120)], 62, 6, 1.1, False)
    # rivers of fire down its face
    for q, w in (([(250, 58), (244, 84), (258, 108), (246, 138), (228, 162), (232, 196), (212, 236)], 5), ([(258, 106), (284, 130), (290, 164), (312, 196), (318, 236)], 4), ([(262, 58), (268, 78), (262, 100)], 4), ([(230, 160), (196, 182), (170, 214), (160, 236)], 3)):
        p.carve(q, w); p.pen(q, w * .3, 255)
    # smoke
    for k, (dx, w) in enumerate(((-26, 26), (0, 34), (30, 26))):
        for i in range(5): p.shape(spline([(256 + dx * (1 + i * .5) + math.cos(a) * (w * .5 + i * 6), 40 - i * 14 + math.sin(a) * (10 + i * 2)) for a in [j / 9 * TAU for j in range(9)]]), 1.2)
    p.fur([(218, 58), (240, 58), (256, 64), (276, 56), (296, 52)], 8, 8, 0)
    # the iron door in its side, chains across the gulf
    clear(p, [(118, 236), (118, 206)] + arc(140, 206, 22, 180, 360, 14) + [(162, 236)]); p.pen([(118, 236), (118, 206)] + arc(140, 206, 22, 180, 360, 14) + [(162, 236)], 2, 255, False)
    for x in (128, 140, 152): p.pen([(x, 190), (x, 236)], 2, 255, False)
    p.pen([(120, 212), (160, 212)], 2, 255, False)
    for x, y in ((366, 178), (384, 188), (402, 196), (350, 166)): p.d.rectangle([x * S, y * S, (x + 5) * S, (y + 8) * S], fill=0)
    floor(p, 235, 26); p.pen([(20, 236), (492, 236)], 1.4)
    for x, r in ((60, 7), (90, 5), (420, 8), (448, 5), (380, 5)): p.mass([(x - r, 244), (x - r * .4, 244 - r * 1.4), (x + r * .7, 244 - r), (x + r, 244)], 255, False, 1)
    p.cloak(206, 252, 30, sword=True); p.cloak(232, 250, 26); p.cloak(182, 250, 24, hood=True)
    return shrink(p, 0.93).done()


def w_lift():
    p = Cut(66)
    p.sun(330, 84, 22, 40, 60)
    # needles far off
    for x, w, top in ((250, 20, 120), (300, 26, 96), (356, 18, 130), (404, 30, 88), (456, 22, 116), (492, 26, 100)):
        p.shape([(x - w * .7, 232), (x - w * .4, top + 30), (x - w * .55, top), (x + w * .5, top - 3), (x + w * .4, top + 34), (x + w * .75, 232)], 1.2)
        p.hatch([(x, 232), (x + w * .1, top), (x + w * .5, top - 3), (x + w * .4, top + 34), (x + w * .75, 232)], 84, 3.4, .8, 170)
    # the wall
    p.mass([(-10, 46), (60, 40), (128, 46), (150, 54), (142, 90), (152, 130), (144, 176), (156, 236), (-10, 236)], 255, False, 2)
    for x in range(14, 146, 17): p.carve([(x, 58 + x % 9), (x + 5, 110), (x - 3, 160), (x + 4, 228)], 1.5)
    for y in (92, 140, 188): p.carve([(6, y), (60, y + 5), (142, y - 2)], 1.2)
    # the gantry on its lip, wheel, ropes, cage
    p.pen([(120, 46), (120, 8)], 5, 255, False); p.pen([(76, 46), (120, 10)], 3.4, 255, False); p.mass([(84, 8), (214, 2), (222, 8), (214, 14), (84, 16)], 255, False, 1.6)
    p.disc(196, 10, 11, 0); p.ring(196, 10, 10, 2.4); p.disc(196, 10, 2.6); p.pen([(120, 34), (170, 12)], 2.6, 255, False)
    for x in (186, 206): p.pen([(x, 12), (x, 128)], 1.6, 255, False)
    p.mass([(164, 128), (196, 114), (228, 128)], 255, False, 1.6)
    p.d.rectangle([168 * S, 128 * S, 224 * S, 172 * S], fill=0)
    for x in (170, 222): p.pen([(x, 128), (x, 176)], 3, 255, False)
    p.mass([(160, 172), (232, 172), (228, 182), (164, 182)], 255, False, 1.2)
    p.cloak(186, 172, 32, sword=False); p.cloak(208, 172, 28, hood=True, staff=1)
    p.pen([(170, 156), (222, 156)], 1.6, 255, False)
    for x in (178, 214): p.pen([(x, 182), (x, 236)], 1, 190, False)
    # banners and those below
    p.banner(48, 42, 54, 26, 1)
    floor(p, 234, 26); p.pen([(10, 236), (502, 236)], 1.4)
    p.cloak(272, 247, 24); p.mass([(300, 244), (306, 230), (322, 226), (338, 232), (342, 244)], 255, True, 1); p.pen([(340, 234), (352, 224)], 3)
    for x, y, s in ((250, 50, 8), (270, 62, 6), (420, 44, 7), (438, 54, 5)): p.bird(x, y, s)
    return p.done()


def w_chapel():
    p = Cut(67)
    p.rays(262, 96, 40, 220, 70, math.pi, TAU, 150, 1.0)
    p.ridge([(0, 200), (60, 164), (130, 196), (200, 172), (330, 192), (400, 160), (460, 190), (512, 170)], 256, .8, True, 120)
    # sick trees leaning in
    for x, h, s in ((52, 110, 1), (96, 78, 1), (424, 92, -1), (468, 124, -1)):
        p.limb([(x, 232, 6), (x + s * 8, 232 - h * .5, 4), (x + s * 26, 232 - h, 2)])
        cx, cy, w = x + s * 26, 232 - h, h * .36
        p.mass([(cx - w, cy + 8), (cx - w * .7, cy - w * .35), (cx, cy - w * .62), (cx + w * .7, cy - w * .35), (cx + w, cy + 8), (cx, cy + 3)], 255, True, 2)
        for a, b, r in ((-.45, -.12, .11), (.02, -.34, .13), (.46, -.1, .1)): p.disc(cx + a * w, cy + b * w, r * w, 0)
        for k in (-.7, -.35, .35, .7): p.pen([(cx + k * w, cy + 7), (cx + k * w, cy + 13 + (abs(k) * 9))], 1, 210, False)
    # the little church
    p.shape([(206, 226), (206, 142), (336, 142), (336, 226)], 1.8); p.hatch([(206, 142), (336, 142), (336, 226), (206, 226)], 0, 11, .7, 120)
    p.mass([(194, 146), (214, 100), (330, 100), (350, 146)], 255, False, 2)
    for y in (112, 124, 136): p.carve([(208 - (y - 112) * .4, y), (336 + (y - 112) * .4, y)], 1.3, False)
    p.shape([(180, 228), (180, 96), (232, 96), (232, 228)], 1.9); p.hatch([(208, 96), (232, 96), (232, 228), (208, 228)], 90, 3, .9, 200)
    p.mass([(172, 98), (206, 28), (240, 98)], 255, False, 2); p.carve([(200, 90), (206, 40)], 1.2, False)
    p.pen([(206, 28), (206, 4)], 2.2, 255, False); p.pen([(197, 12), (215, 12)], 2.2, 255, False)
    clear(p, [(196, 130), (196, 116)] + arc(206, 116, 10, 180, 360, 10) + [(216, 130)]); p.pen([(196, 130), (196, 116)] + arc(206, 116, 10, 180, 360, 10) + [(216, 130), (196, 130)], 1.4, 255, False); p.mass([(201, 126), (203, 116), (209, 116), (211, 126)], 255, True, 0)
    clear(p, [(192, 228), (192, 188)] + arc(206, 188, 14, 180, 360, 12) + [(220, 228)]); p.pen([(192, 228), (192, 188)] + arc(206, 188, 14, 180, 360, 12) + [(220, 228)], 1.8, 255, False)
    p.rays(206, 206, 3, 12, 12, ink=230, w=1)
    for x in (258, 286, 314):
        q = [(x - 8, 200), (x - 8, 172)] + arc(x, 172, 8, 180, 360, 10) + [(x + 8, 200)]
        p.d.polygon(p.pts(q), fill=255); p.carve([(x, 166), (x, 200)], 1.6, False); p.carve([(x - 8, 184), (x + 8, 184)], 1.6, False)
    floor(p, 227, 22); p.pen([(30, 228), (482, 228)], 1.4)
    for x in (352, 376, 398): p.shape([(x - 7, 236), (x - 7, 220)] + arc(x, 220, 7, 180, 360, 8) + [(x + 7, 236)], 1.5)
    for x, h, kw in ((160, 34, dict(shield=True)), (134, 36, dict(sword=True)), (244, 34, dict(staff=1, hood=True))): p.cloak(x, 246, h, **kw)
    p.banner(118, 240, 96, 34, -1)
    return shrink(p, 0.95).done()


def w_crater():
    p = Cut(68)
    # the wall of the crater all round, the cone in the middle
    p.ridge([(-10, 120), (40, 60), (84, 78), (130, 50), (176, 74), (220, 58), (300, 66), (346, 48), (392, 76), (440, 52), (520, 110)], 150, 1.1, True, 160)
    p.rays(256, 84, 14, 62, 30, math.pi * 1.1, math.pi * 1.9, 170)
    p.mass([(168, 176), (214, 116), (240, 86), (256, 90), (274, 85), (300, 118), (348, 176)], 255, False, 2)
    for q in ([(250, 90), (244, 116), (228, 144), (220, 176)], [(262, 90), (272, 124), (296, 150), (300, 176)]): p.carve(q, 4); p.pen(q, 1.2)
    for i in range(4): p.shape(spline([(262 + i * 12 + math.cos(a) * (12 + i * 5), 72 - i * 15 + math.sin(a) * (8 + i * 2)) for a in [j / 9 * TAU for j in range(9)]]), 1.2)
    # jungle floor
    p.r.seed(4)
    for y, n, ink in ((178, 26, 170), (190, 22, 210)):
        for i in range(n):
            x = 10 + i * (500 / n) + p.r.uniform(-6, 6); r = p.r.uniform(8, 14)
            p.d.ellipse(((x - r) * S, (y - r) * S, (x + r) * S, (y + r) * S), fill=0); p.d.line(p.pts(arc(x, y, r, 190, 350, 12)), fill=ink, width=5)
            for k in range(3): p.pen(arc(x + p.r.uniform(-4, 4), y + p.r.uniform(-4, 3), 3, 200, 340, 6), .9, ink)
    clear(p, [(0, 196), (512, 196), (512, 256), (0, 256)])
    # the great lizard: head, body, tail
    p.limb([(394, 160, 20), (430, 168, 16), (470, 186, 8), (506, 188, 3)]); p.limb([(330, 128, 15), (350, 146, 21), (384, 158, 23)])
    p.limb([(382, 174, 15), (396, 200, 9), (380, 222, 6), (396, 236, 5), (380, 238, 3.6)]); p.limb([(360, 170, 13), (352, 198, 8), (362, 218, 5.4), (346, 236, 4.6), (334, 238, 3)])
    p.mass([(336, 110), (320, 100), (296, 104), (268, 116), (262, 126), (284, 130), (306, 130), (324, 138), (340, 130)], 255, True, 2)
    p.mass([(318, 136), (296, 140), (274, 138), (276, 146), (300, 150), (326, 148)], 255, True, 0)
    for x in range(270, 306, 7): p.d.polygon(p.pts([(x, 130), (x + 5, 130), (x + 2.5, 136)]), fill=255)
    p.disc(310, 113, 2.8, 0); p.limb([(336, 156, 4), (322, 166, 2.8), (316, 160, 1.6)], 255, 1)
    for i in range(9): p.carve([(346 + i * 13, 134 + i * 4.6), (352 + i * 13, 146 + i * 4)], 1.8, False)
    # ferns in front, and somebody very still among them
    for x, h in ((36, 60), (92, 74), (150, 46), (448, 52), (490, 66), (232, 36)):
        for a in range(-70, 71, 23):
            q = [(x + math.sin(math.radians(a)) * h * t * (1 + .3 * t), 250 - math.cos(math.radians(a)) * h * t + h * .5 * t * t * abs(math.sin(math.radians(a)))) for t in [k / 7 for k in range(8)]]
            p.pen(q, 1.4)
            for k in range(2, 8): p.pen([q[k], (q[k][0] - 5, q[k][1] + 6)], 1, 230, False); p.pen([q[k], (q[k][0] + 5, q[k][1] + 6)], 1, 230, False)
    p.cloak(196, 248, 40, sword=True)
    p.ground(60, 480, 232, 18, 170, 20)
    return p.done()


# ---------------------------------------------------------------- marvels.tga: Alliance, then Horde

def w_heroes():
    p = Cut(71)
    for s in (-1, 1): uiplates.cloud(p, 256 + s * 190, 40, 110, 150)
    # the gate at the end of the bridge
    p.shape([(150, 200), (150, 74), (362, 74), (362, 200)], 1.6); p.hatch([(150, 74), (362, 74), (362, 200), (150, 200)], 0, 12, .7, 110)
    for x in (160, 352): tower(p, x, 200, 46, 142, 1.1)
    for i in range(12): p.d.rectangle([(186 + i * 12) * S, 64 * S, (193 + i * 12) * S, 75 * S], fill=255)
    clear(p, [(216, 200), (216, 138)] + arc(256, 138, 40, 180, 360, 22) + [(296, 200)]); p.pen([(216, 200), (216, 138)] + arc(256, 138, 40, 180, 360, 22) + [(296, 200)], 2.6, 255, False)
    for x in range(224, 294, 12): p.pen([(x, 138 - math.sqrt(max(0, 1600 - (x - 256) ** 2)) + 2), (x, 150)], 2, 255, False); p.d.polygon(p.pts([(x - 2.4, 150), (x + 2.4, 150), (x, 157)]), fill=255)
    p.mass([(238, 82), (274, 82), (274, 104), (256, 118), (238, 104)], 255, False, 1.6)
    p.carve([(246, 90), (256, 86), (266, 90), (262, 102), (256, 108), (250, 102), (246, 90)], 1.6, False)
    # keep roofs behind
    for x, h in ((210, 40), (256, 58), (300, 44)): p.mass([(x - 11, 66), (x, 66 - h), (x + 11, 66)], 230, False, 1.2)
    # statues on their piers, larger as they near
    for s in (-1, 1):
        for dx, y, h in ((78, 214, 74), (138, 228, 108), (216, 250, 158)):
            x = 256 + s * dx; u = h / 10
            clear(p, [(x - 2.6 * u, y), (x - 2.6 * u, y - h), (x + 2.6 * u, y - h), (x + 2.6 * u, y)])
            p.shape([(x - 2.3 * u, y), (x - 2 * u, y - 3 * u), (x + 2 * u, y - 3 * u), (x + 2.3 * u, y)], 1.6); p.hatch([(x, y - 3 * u), (x + 2 * u, y - 3 * u), (x + 2.3 * u, y), (x, y)], 90, 3, .9, 200)
            p.mass([(x - 2.2 * u, y - 3 * u), (x - 2 * u, y - 3.7 * u), (x + 2 * u, y - 3.7 * u), (x + 2.2 * u, y - 3 * u)], 255, False, 0)
            p.mass([(x - 1.2 * u, y - 3.7 * u), (x - 1.5 * u, y - 6 * u), (x - 1.5 * u, y - 7.8 * u), (x - .5 * u, y - 8.4 * u), (x + .5 * u, y - 8.4 * u), (x + 1.5 * u, y - 7.8 * u), (x + 1.5 * u, y - 6 * u), (x + 1.2 * u, y - 3.7 * u)], 255, True, 1.4)
            p.disc(x, y - 9.1 * u, .72 * u, 255, .85 * u)
            p.pen([(x, y - 7.2 * u), (x, y - 3.7 * u)], .34 * u, 0, False); p.pen([(x, y - 7 * u), (x, y - 3.8 * u)], .2 * u, 255, False); p.carve([(x - .8 * u, y - 6.9 * u), (x + .8 * u, y - 6.9 * u)], .3 * u, False)
            p.carve([(x - .9 * u, y - 5.4 * u), (x - .9 * u, y - 3.9 * u)], .14 * u, False); p.carve([(x + .9 * u, y - 5.4 * u), (x + .9 * u, y - 3.9 * u)], .14 * u, False)
    # the bridge under your feet
    clear(p, [(218, 201), (294, 201), (392, 256), (120, 256)]); p.pen([(218, 201), (120, 256)], 2.2, 255, False); p.pen([(294, 201), (392, 256)], 2.2, 255, False)
    for i in range(1, 7): t = (i / 7) ** 1.5; p.pen([(218 - 98 * t, 201 + 55 * t), (294 + 98 * t, 201 + 55 * t)], .9, 170, False)
    p.cloak(256, 244, 42, sword=True); p.cloak(276, 212, 18); p.cloak(236, 210, 16, hood=True)
    return shrink(p, 0.95).done()


def w_forge():
    p = Cut(72)
    p.d.rectangle([0, 0, W * S, H * S], fill=235)
    # a hall in the mountain's heart
    clear(p, [(60, 256), (76, 120)] + arc(256, 120, 180, 180, 360, 40, 116) + [(436, 120), (452, 256)])
    for r in (190, 200): p.d.line(p.pts(arc(256, 120, r, 180, 360, 40, r * .645)), fill=0, width=5)
    for s in (-1, 1): # dwarven columns
        for dx, w, top in ((150, 26, 48), (104, 18, 40)):
            x = 256 + s * dx
            p.mass([(x - w / 2, 214), (x - w / 2, top + 14), (x + w / 2, top + 14), (x + w / 2, 214)], 255, False, 2); p.mass([(x - w * .8, top + 14), (x - w * .5, top), (x + w * .5, top), (x + w * .8, top + 14)], 255, False, 1); p.mass([(x - w * .8, 222), (x - w * .6, 208), (x + w * .6, 208), (x + w * .8, 222)], 255, False, 1)
            for y in range(int(top + 30), 200, 28): p.carve([(x - w * .3, y), (x, y - 8), (x + w * .3, y), (x, y + 8), (x - w * .3, y)], 1.4, False)
    # the great cauldrons and the pour
    p.rays(256, 150, 40, 128, 56, math.pi * .98, math.pi * 2.02, 190, 1.0)
    p.pen([(256, 6), (256, 44)], 4, 255, False)
    for x in (222, 290): p.pen([(256, 40), (x, 66)], 2.6, 255, False)
    p.mass([(208, 64), (304, 64), (296, 96), (276, 108), (236, 108), (216, 96)], 255, True, 2.2); p.carve([(212, 73), (300, 73)], 2, False); p.disc(256, 88, 7, 0); p.mass([(250, 84), (262, 84), (256, 94)], 255, False, 0)
    p.d.polygon(p.pts([(250, 106), (262, 106), (260, 186), (252, 186)]), fill=0); p.pen([(256, 106), (256, 186)], 3.4, 255, False)
    p.mass([(196, 186), (316, 186), (306, 222), (206, 222)], 255, False, 2.2); clear(p, [(206, 190), (306, 190), (302, 197), (210, 197)])
    for x in range(214, 304, 12): fire(p, x, 197, 13 + (x % 5) * 2)
    p.mass([(230, 202), (282, 202), (278, 216), (234, 216)], 0, False, 0); p.pen([(236, 209), (246, 204), (256, 212), (266, 204), (276, 209)], 2, 255, False)
    p.r.seed(3)
    for i in range(50): a, r = p.r.uniform(math.pi, TAU), p.r.uniform(12, 70); x, y = 256 + math.cos(a) * r, 184 + math.sin(a) * r * .8; p.pen([(x, y), (x + math.cos(a) * 6, y + math.sin(a) * 6)], 1.1, 255, False)
    clear(p, [(56, 222), (456, 222), (470, 256), (42, 256)]); p.pen([(56, 223), (456, 223)], 1.6, 255, False)
    for i in range(-7, 8): p.pen([(256 + i * 28, 224), (256 + i * 40, 256)], .9, 170, False)
    p.pen([(48, 238), (464, 238)], .9, 170, False)
    # smiths, short and broad, and a visitor
    for x, s in ((150, 1), (364, -1)):
        p.mass([(x - 10, 242), (x - 12, 222), (x - 8, 210), (x + 8, 210), (x + 12, 222), (x + 10, 242)], 255, True, 1.8); p.disc(x, 203, 7); p.mass([(x - 6, 206), (x + 6, 206), (x + 3, 222), (x - 3, 222)], 255, False, 1)
        p.limb([(x + s * 9, 214, 3.4), (x + s * 20, 204, 3)]); p.pen([(x + s * 20, 210), (x + s * 26, 186)], 2.4, 255, False); p.mass([(x + s * 18, 188), (x + s * 20, 178), (x + s * 34, 182), (x + s * 32, 192)], 255, False, 1)
        p.mass([(x + s * 26, 242), (x + s * 28, 230), (x + s * 22, 224), (x + s * 48, 224), (x + s * 42, 230), (x + s * 44, 242)], 255, False, 1.6)
    p.cloak(256, 252, 36, staff=1)
    p.block()
    return p.done(True)


def w_moonwell():
    p = Cut(73)
    p.d.rectangle([0, 0, W * S, 170 * S], fill=225)
    p.r.seed(2)
    for i in range(44): x, y = p.r.uniform(10, 502), p.r.uniform(8, 120); p.disc(x, y, p.r.choice((.9, 1.2, 1.7)), 0)
    p.disc(256, 52, 36, 0)
    p.ring(256, 52, 42, 1.2, 0); p.disc(266, 46, 28, 60)
    # boughs over it
    for s in (-1, 1):
        g = lambda a, b, r: (256 + s * a, b, r)
        p.limb([g(236, 256, 34), g(214, 170, 26), g(222, 90, 20), g(190, 34, 14), g(130, 6, 8), g(80, 12, 4)]); p.limb([g(218, 80, 12), g(250, 40, 9), g(262, 0, 6)])
        for k in range(5): p.carve([(256 + s * (206 + k * 11), 250), (256 + s * (200 + k * 8), 180), (256 + s * (212 + k * 4), 100)], 1.5)
        for i in range(24):
            t = i / 23; x, y = 256 + s * (214 - 140 * t), 40 - 36 * t + 12 * math.sin(t * 5); uitales.leaf(p, x, y + 6, math.pi / 2 + p.r.uniform(-.9, .9), 16, .3)
        for dx, ln in ((150, 44), (110, 34), (184, 60)): # lanterns
            x = 256 + s * dx; clear(p, [(x - 8, ln + 14), (x + 8, ln + 14), (x + 8, ln + 40), (x - 8, ln + 40)]); p.pen([(x, 14), (x, ln + 16)], 1.2, 0, False)
            p.shape([(x - 6, ln + 18), (x + 6, ln + 18), (x + 5, ln + 34), (x - 5, ln + 34)], 1.6); p.mass([(x - 8, ln + 19), (x, ln + 11), (x + 8, ln + 19)], 255, False, 0); p.disc(x, ln + 26, 3)
    clear(p, [(70, 170), (442, 170), (460, 256), (50, 256)])
    # the temple: slim columns, a shallow roof
    clear(p, [(162, 172), (162, 110), (256, 78), (350, 110), (350, 172)])
    p.mass([(158, 116), (256, 80), (354, 116), (346, 122), (166, 122)], 255, False, 2); p.disc(256, 104, 7, 0); p.disc(259, 102, 5.4)
    for x in (174, 206, 238, 274, 306, 338): p.shape([(x - 5, 172), (x - 4, 124), (x + 4, 124), (x + 5, 172)], 1.5); p.pen([(x + 1.6, 126), (x + 1.6, 170)], 1.4, 220, False)
    # she who holds the bowl
    p.mass([(256, 126), (249, 134), (248, 152), (242, 174), (270, 174), (264, 152), (263, 134)], 255, True, 1.6); p.disc(256, 124, 4.6); p.limb([(251, 136, 2), (246, 124, 1.8), (250, 114, 1.6)], 255, 0); p.limb([(261, 136, 2), (266, 124, 1.8), (262, 114, 1.6)], 255, 0); p.mass([(244, 110), (268, 110), (262, 117), (250, 117)], 255, True, .8)
    for x in (247, 256, 265): p.pen([(x, 112), (x + (x - 256) * .5, 172)], .9, 0, False)
    # the pool
    for r, ry, w in ((130, 30, 2.4), (118, 25, 1.3)): p.ring(256, 204, r, w, 255, ry)
    for i in range(20): x, y = 256 + p.r.uniform(-92, 92), 204 + p.r.uniform(-16, 16); p.pen([(x - 9, y), (x + 9, y)], .9, 190)
    p.disc(256, 205, 17, 255, 5); p.disc(260, 203.6, 13, 0, 3.6)
    p.pen([(150, 173), (362, 173)], 1.6, 255, False)
    p.cloak(214, 246, 38, staff=-1); p.cloak(300, 244, 34, hood=True)
    p.grass(80, 440, 240, 30, 7, 210)
    return p.done()


def w_harbor():
    p = Cut(74)
    p.rays(180, 60, 8, 260, 5, math.radians(-14), math.radians(30), 160, 1.2)
    stars(p, 20, 60, 14)
    p.ridge([(330, 170), (380, 130), (430, 156), (480, 124), (512, 160)], 200, .9, True, 130)
    # the lighthouse on its rock
    p.mass([(120, 216), (136, 192), (168, 182), (206, 184), (232, 200), (246, 216)], 255, False, 1.6)
    p.shape([(154, 186), (164, 82), (196, 82), (206, 186)], 1.8)
    for y0, y1 in ((168, 146), (124, 104)): p.d.polygon(p.pts([(154 + (186 - y0) * .096, y0), (154 + (186 - y1) * .096, y1), (206 - (186 - y1) * .096, y1), (206 - (186 - y0) * .096, y0)]), fill=255)
    p.mass([(156, 82), (204, 82), (200, 74), (160, 74)], 255, False, 0); p.shape([(166, 74), (166, 50), (194, 50), (194, 74)], 1.6); p.disc(180, 62, 7); p.rays(180, 62, 9, 13, 10, ink=255, w=1.2); p.mass([(160, 52), (180, 30), (200, 52)], 255, True, 1.4)
    for k in range(3): p.pen([(196, 58 + k * 5), (420, 40 + k * 32)], 1, 170, False)
    # a wall and a keep behind it, white against the marsh
    p.shape([(262, 204), (262, 150), (500, 150), (500, 204)], 1.6); p.hatch([(262, 150), (500, 150), (500, 204), (262, 204)], 0, 10, .7, 130)
    for i in range(16): p.d.rectangle([(264 + i * 15) * S, 142 * S, (272 + i * 15) * S, 151 * S], fill=255)
    for x, h in ((276, 78), (360, 118), (452, 84)): tower(p, x, 204, 36, h, 1.1)
    clear(p, [(306, 204), (306, 184)] + arc(318, 184, 12, 180, 360, 10) + [(330, 204)]); p.pen([(306, 204), (306, 184)] + arc(318, 184, 12, 180, 360, 10) + [(330, 204)], 1.6, 255, False)
    # quay and water, a ship coming in
    clear(p, [(0, 206), (512, 206), (512, 256), (0, 256)]); p.mass([(240, 204), (512, 204), (512, 213), (240, 213)], 255, False, 1.2)
    for x in range(254, 512, 26): p.pen([(x, 212), (x, 234)], 3.4, 255, False)
    p.mass([(30, 206), (42, 226), (106, 226), (120, 202), (104, 211), (46, 213)], 255, True, 2)
    for x, t, w in ((60, 118, 34), (88, 136, 28)):
        p.pen([(x, 212), (x, t - 6)], 2, 255, False); p.shape(spline([(x - w * .4, t), (x + w * .5, t)], False) + spline([(x + w * .5, t), (x + w * .8, t + 34), (x + w * .5, t + 66)], False) + spline([(x + w * .5, t + 66), (x, t + 60), (x - w * .5, t + 66)], False), 1.5); p.hatch([(x + w * .2, t), (x + w * .5, t), (x + w * .8, t + 34), (x + w * .5, t + 66), (x + w * .2, t + 62)], 86, 3, .9, 210)
    for i in range(56): x, y = p.r.uniform(10, 500), p.r.uniform(222, 252); p.pen([(x - 10, y), (x, y - 1.6), (x + 10, y)], .9, 180)
    p.cloak(286, 205, 24); p.cloak(306, 205, 27, staff=1); p.bird(110, 60, 7); p.bird(126, 74, 5)
    return p.done()


def spikes(p, x, y, h, lean, w=5):
    p.mass([(x - w, y), (x + lean * h, y - h), (x + w, y)], 255, False, 1.2)


def w_orgrimmar():
    p = Cut(75)
    p.sun(256, 40, 22, 40, 60)
    # red cliffs left and right
    for s in (-1, 1):
        g = lambda a, b: (256 + s * a, b)
        p.mass([g(270, 10), g(226, 22), g(200, 14), g(176, 44), g(160, 62), g(150, 110), g(156, 170), g(146, 232), g(270, 232)], 235, False, 1.6)
        for x in (166, 184, 204, 226, 244): p.carve([g(x, 60 + (x % 7) * 4), g(x - 5, 120), g(x + 3, 170), g(x - 2, 226)], 1.5)
        for y in (84, 132, 184): p.carve([g(156, y), g(200, y + 5), g(256, y - 2)], 1.1)
    # the wall of iron-bound logs
    for i in range(17):
        x = 122 + i * 16.7; top = 92 - (i * 5) % 9
        p.mass([(x - 7.6, 224), (x - 7.6, top), (x, top - 20), (x + 7.6, top), (x + 7.6, 224)], 255, False, 1)
        p.carve([(x - 2, top + 4), (x - 2, 218)], .9, False)
    for y in (116, 196): clear(p, [(112, y - 5), (400, y - 5), (400, y + 5), (112, y + 5)]); p.pen([(112, y - 5), (400, y - 5)], 1.6, 255, False); p.pen([(112, y + 5), (400, y + 5)], 1.6, 255, False); [p.disc(x, y, 2.2) for x in range(120, 400, 14)]
    # towers with hide roofs and horns
    for s in (-1, 1):
        g = lambda a, b: (256 + s * a, b)
        p.mass([g(98, 224), g(92, 60), g(52, 60), g(46, 224)], 255, False, 2.2)
        for y in (88, 150, 180): p.carve([g(94, y), g(50, y)], 1.8, False)
        clear(p, [g(82, 132), g(82, 106), g(62, 106), g(62, 132)])
        p.mass([g(108, 62), g(72, 16), g(36, 62)], 255, False, 2)
        for k in (92, 72, 54): p.carve([g(k, 58), g(72, 24)], 1.2, False)
        for a, b, c in ((106, 60, 1), (38, 60, -1)): p.mass([g(a - 3, 64), g(a + c * 16, 54), g(a + c * 20, 30), g(a + c * 9, 46), g(a - 2, 54)], 255, True, 1)
    # the way in, dark, with the mark over it
    clear(p, [(214, 226), (214, 138), (228, 116), (284, 116), (298, 138), (298, 226)]); p.pen([(214, 226), (214, 138), (228, 116), (284, 116), (298, 138), (298, 226)], 3, 255, False)
    for s in (-1, 1):
        for y, h in ((212, 26), (182, 24), (154, 20)): p.mass([(256 + s * 42, y), (256 + s * (42 - h), y - 7), (256 + s * 42, y - 11)], 255, False, 0)
    p.disc(256, 88, 25, 0); p.ring(256, 88, 23, 3)
    p.mass([(256, 70), (262, 84), (276, 80), (268, 94), (270, 106), (256, 99), (242, 106), (244, 94), (236, 80), (250, 84)], 255, False, 0)
    for x in (196, 316): p.pen([(x, 226), (x, 190)], 3, 255, False); fire(p, x, 190, 26)
    floor(p, 226, 26); p.pen([(20, 227), (492, 227)], 1.4)
    p.cloak(256, 246, 40, sword=True); p.cloak(222, 236, 26); p.cloak(292, 238, 28, staff=1)
    return p.done()


def w_bluffs():
    p = Cut(76)
    p.sun(410, 56, 22, 40, 50)
    p.hill(-60, 580, 226, 14, 200, 1.1)
    # three mesas and the bridges between them
    for x, w, top in ((110, 92, 122), (270, 136, 92), (422, 84, 134)):
        q = [(x - w * .42, 236), (x - w * .36, top + 40), (x - w * .5, top + 14), (x - w * .5, top), (x + w * .5, top - 2), (x + w * .5, top + 14), (x + w * .37, top + 42), (x + w * .44, 236)]
        p.mass(q, 255, False, 2)
        for i in range(int(w / 11)):
            a = x - w * .34 + i * 10.6; p.carve([(a, top + 26 + (i % 3) * 5), (a + 3, top + 70), (a - 2, 226)], 1.4)
        p.carve([(x - w * .46, top + 15), (x + w * .46, top + 14)], 1.6, False)
    def lodge(x, y, k):
        p.mass([(x - 24 * k, y), (x - 4 * k, y - 34 * k), (x + 4 * k, y - 34 * k), (x + 24 * k, y)], 255, False, 1.8)
        clear(p, [(x - 6 * k, y), (x, y - 18 * k), (x + 6 * k, y)]); p.carve([(x - 14 * k, y - 10 * k), (x - 8 * k, y - 14 * k)], 1.3, False); p.carve([(x + 14 * k, y - 10 * k), (x + 8 * k, y - 14 * k)], 1.3, False)
        for d in (-7, -2, 3, 8): p.pen([(x + d * .3 * k, y - 32 * k), (x + d * k, y - 46 * k)], 1.4, 255, False)
    lodge(88, 122, .8); lodge(128, 121, .7); lodge(222, 92, .9); lodge(324, 90, .8); lodge(414, 134, .8); lodge(444, 133, .55)
    # the totem that holds the sky up
    x = 272
    p.mass([(x - 11, 92), (x - 10, 14), (x + 10, 14), (x + 11, 92)], 255, False, 2)
    p.mass([(x - 9, 30), (x - 44, 16), (x - 58, 26), (x - 42, 32), (x - 50, 40), (x - 30, 40), (x - 10, 46)], 255, True, 1.4); p.mass([(x + 9, 30), (x + 44, 16), (x + 58, 26), (x + 42, 32), (x + 50, 40), (x + 30, 40), (x + 10, 46)], 255, True, 1.4)
    p.mass([(x - 13, 16), (x - 8, 2), (x + 8, 2), (x + 13, 16)], 255, True, 1)
    for y in (12, 54, 78): p.disc(x - 4.4, y, 2.6, 0); p.disc(x + 4.4, y, 2.6, 0); p.carve([(x - 6, y + 8), (x, y + 6), (x + 6, y + 8)], 1.8)
    for y in (26, 44, 68): p.carve([(x - 11, y), (x + 11, y)], 1.6, False)
    for a, b in (((154, 124), (204, 96)), ((336, 94), (382, 136))): # rope bridges
        q = [(a[0] + (b[0] - a[0]) * t / 10, a[1] + (b[1] - a[1]) * t / 10 + 9 * math.sin(math.pi * t / 10)) for t in range(11)]
        p.pen(q, 2.2); p.pen([(x0, y0 - 8) for x0, y0 in q], 1.1)
        for x0, y0 in q: p.pen([(x0, y0), (x0, y0 - 8)], .9, 255, False)
    # the lift, a windmill, kites
    p.pen([(188, 236), (188, 100)], 1.3, 230, False); p.pen([(198, 236), (198, 100)], 1.3, 230, False); p.mass([(182, 178), (204, 178), (201, 185), (185, 185)], 255, False, 1); p.cloak(193, 178, 18)
    p.grass(20, 490, 238, 60, 8, 220); p.ground(30, 480, 236, 16, 160, 16)
    p.cloak(352, 250, 38, staff=1)
    for x0, y0, s in ((60, 60, 9), (86, 72, 6), (176, 46, 6), (460, 96, 6)): p.bird(x0, y0, s)
    return shrink(p, 0.93).done()


def w_ruins():
    p = Cut(77)
    moon(p, 140, 56, 28)
    for s, x in ((1, 360), (1, 420)): uiplates.cloud(p, x, 40, 120, 140)
    # broken towers of the old capital
    p.mass([(150, 220), (150, 128), (164, 120), (176, 130), (200, 112), (232, 118), (262, 104), (286, 116), (312, 108), (340, 126), (362, 120), (362, 220)], 235, False, 1.8)
    for y in range(136, 220, 13): p.carve([(152, y), (360, y)], 1, False); [p.carve([(x + (y % 2) * 12, y), (x + (y % 2) * 12, y + 13)], .9, False) for x in range(158, 356, 26)]
    for x, w, top, br in ((178, 38, 46, 1), (256, 52, 18, 0), (334, 40, 62, -1)):
        q = [(x - w / 2, 222), (x - w * .46, top + 16)]
        q += [(x - w * .3, top + (4 if br >= 0 else 24)), (x - w * .1, top + 14), (x + w * .08, top - (4 if br else 0)), (x + w * .22, top + 10), (x + w * .46, top + (30 if br >= 0 else 2))] + [(x + w / 2, 222)]
        p.mass(q, 255, False, 2.2)
        for y in range(top + 36, 216, 15): p.carve([(x - w * .46, y), (x + w * .46, y)], 1, False)
        for y in range(top + 40, 200, 40): clear(p, [(x - 5, y + 18), (x - 5, y + 6), (x, y), (x + 5, y + 6), (x + 5, y + 18)])
        p.shade([(x + w * .1, top + 34), (x + w * .46, top + 34), (x + w * .5, 220), (x + w * .1, 220)], 90, 5, 1, False)
    # the gate and the dark stair under it
    clear(p, [(228, 224), (228, 186)] + arc(256, 186, 28, 180, 360, 18) + [(284, 224)]); p.pen([(228, 224), (228, 186)] + arc(256, 186, 28, 180, 360, 18) + [(284, 224)], 2.6, 255, False)
    for i in range(4): p.pen([(233 + i * 3, 220 - i * 7), (279 - i * 3, 220 - i * 7)], 1.5, 230 - i * 40, False)
    p.mass([(247, 172), (249, 162), (263, 162), (265, 172), (261, 180), (251, 180)], 255, True, 1); p.disc(252, 171, 2, 0); p.disc(260, 171, 2, 0)
    for s in (-1, 1): # ragged banners and green lamps
        x = 256 + s * 46; p.d.polygon(p.pts([(x - 9, 134), (x + 9, 134), (x + 9, 178), (x + 4, 170), (x, 182), (x - 4, 172), (x - 9, 180)]), fill=0); p.shape([(x - 7, 136), (x + 7, 136), (x + 7, 172), (x + 3, 166), (x, 176), (x - 3, 167), (x - 7, 174)], 1.4); p.disc(x, 150, 4)
        x = 256 + s * 66; p.pen([(x, 226), (x, 196)], 2.6, 0, False); p.pen([(x, 226), (x, 198)], 1.6, 255, False); fire(p, x, 198, 18)
    # dead wood
    for x, h, s in ((60, 110, 1), (108, 70, -1), (404, 84, 1), (452, 118, -1)):
        p.limb([(x, 230, 6), (x + s * 6, 230 - h * .5, 4), (x - s * 2, 230 - h, 1.4)])
        for t, a, ln in ((.42, .9, .4), (.55, -.9, .42), (.7, .8, .3), (.82, -.7, .24)):
            yy = 230 - h * t; p.limb([(x + s * 3, yy, 2.4), (x + s * 3 + math.sin(a) * h * ln, yy - math.cos(a) * h * ln, .8)], 255, 0)
    floor(p, 225, 26); p.pen([(20, 226), (492, 226)], 1.4)
    for x in (130, 384): p.shape([(x - 8, 238), (x - 8, 216)] + arc(x, 216, 8, 180, 360, 8) + [(x + 8, 238)], 1.6); p.pen([(x - 4, 219), (x + 4, 219)], 1.2, 255, False)
    p.cloak(256, 248, 36, hood=True, staff=1)
    for x, y, s in ((210, 34, 7), (300, 30, 6), (318, 42, 5)): p.bird(x, y, s)
    return p.done()


def w_crossroads():
    p = Cut(78)
    p.sun(120, 80, 28, 44, 66)
    p.ridge([(300, 160), (350, 128), (384, 152), (440, 120), (512, 156)], 200, .9, True, 140)
    clear(p, [(0, 176), (512, 176), (512, 256), (0, 256)]); p.pen([(0, 177), (512, 175)], 1.2, 220)
    # trees of the plain, flat as tables
    for x, y, k in ((46, 184, 1.1), (470, 186, 1.2), (400, 176, .6)):
        p.limb([(x, y, 4 * k), (x + 3 * k, y - 22 * k, 3 * k), (x - 2 * k, y - 40 * k, 2 * k)]); p.pen([(x + 2 * k, y - 24 * k), (x + 20 * k, y - 42 * k)], 2.4 * k, 255, False); p.pen([(x + 2 * k, y - 28 * k), (x - 18 * k, y - 42 * k)], 2.2 * k, 255, False)
        p.mass([(x - 36 * k, y - 42 * k), (x - 20 * k, y - 54 * k), (x + 6 * k, y - 58 * k), (x + 28 * k, y - 52 * k), (x + 40 * k, y - 41 * k), (x, y - 38 * k)], 255, True, 1.4); p.shade([(x - 30 * k, y - 44 * k), (x + 30 * k, y - 44 * k), (x + 8 * k, y - 54 * k)], 20, 5, .8)
    # the burning tower, the round hall, tents
    for a, b in (((206, 212), (216, 104)), ((256, 212), (246, 104))): p.pen([a, b], 5, 255, False)
    for y0, y1 in ((206, 172), (172, 138), (138, 108)):
        t0, t1 = (212 - y0) / 108 * 10, (212 - y1) / 108 * 10; p.pen([(206 + t0, y0), (256 - t1, y1)], 2.4, 255, False); p.pen([(256 - t0, y0), (206 + t1, y1)], 2.4, 255, False)
    p.mass([(200, 106), (262, 106), (258, 96), (204, 96)], 255, False, 1.4)
    for x, l in ((206, -.4), (256, .4)): spikes(p, x, 98, 22, l, 4)
    p.mass([(200, 74), (231, 40), (262, 74), (255, 78), (207, 78)], 255, False, 1.6); [p.pen([(x, 76), (x, 98)], 2.4, 255, False) for x in (210, 252)]; p.cloak(231, 97, 20)
    p.pen([(231, 40), (231, 22)], 1.6, 255, False); p.mass([(231, 23), (254, 28), (231, 35)], 255, True, 0)
    p.shape([(300, 212), (300, 168), (376, 168), (376, 212)], 1.6); p.hatch([(300, 168), (376, 168), (376, 212), (300, 212)], 90, 6, .9, 190); p.mass([(288, 172), (316, 136), (338, 126), (360, 136), (388, 172)], 255, True, 2)
    for x in (308, 326, 350, 368): p.carve([(338 + (x - 338) * 1.2, 168), (338 + (x - 338) * .3, 132)], 1.2, False)
    clear(p, [(328, 212), (328, 186), (338, 178), (348, 186), (348, 212)]); p.pen([(328, 212), (328, 186), (338, 178), (348, 186), (348, 212)], 1.8, 255, False)
    for s in (-1, 1): p.mass([(338 + s * 44, 168), (338 + s * 62, 154), (338 + s * 62, 134), (338 + s * 52, 148), (338 + s * 40, 160)], 255, True, 1)
    p.mass([(124, 212), (148, 168), (152, 168), (178, 212)], 255, False, 1.8); clear(p, [(144, 212), (150, 188), (157, 212)]); p.pen([(148, 170), (142, 158)], 1.6, 255, False); p.pen([(152, 170), (158, 158)], 1.6, 255, False)
    # palisade, the two roads, and everyone on them
    for i, x in enumerate(range(74, 122, 9)): spikes(p, x, 216, 26 + i % 3 * 3, .02, 4)
    for i, x in enumerate(range(396, 452, 9)): spikes(p, x, 216, 26 + i % 3 * 3, -.02, 4)
    for q in ([(0, 228), (180, 220), (300, 222), (512, 234)], [(0, 246), (190, 232), (320, 234), (512, 254)], [(196, 220), (120, 256)], [(318, 222), (380, 256)]): p.pen(q, 1.3, 230)
    p.pen([(278, 226), (278, 178)], 3.2, 255, False); p.mass([(256, 180), (298, 176), (306, 182), (298, 189), (256, 188)], 255, False, 1.2); p.mass([(300, 194), (262, 192), (254, 198), (262, 204), (300, 203)], 255, False, 1.2)
    p.cloak(238, 246, 40, sword=True); p.cloak(186, 232, 24, hood=True); p.cloak(352, 236, 26, staff=1)
    p.mass([(92, 240), (96, 222), (114, 214), (134, 218), (142, 230), (150, 226), (156, 234), (146, 240)], 255, True, 1.6) # a kodo resting
    p.grass(20, 490, 244, 40, 8, 220)
    for x, y, s in ((60, 40, 7), (420, 60, 8), (444, 74, 6)): p.bird(x, y, s)
    return p.done()


# ---------------------------------------------------------------- halls.tga

def cave(p, mouth, teeth, seed=3):
    """Rock all round, a hollow in the middle of it."""
    p.d.rectangle([0, 0, W * S, H * S], fill=235)
    p.r.seed(seed)
    clear(p, mouth, True)
    p.pen(mouth + [mouth[0]], 1.8)
    for x, y, h, w in teeth:
        p.mass([(x - w, y - 14), (x + w, y - 14), (x + 1.4, y + h), (x - 1.4, y + h)], 255, False, 1.4)
        p.carve([(x - w * .3, y), (x - 1, y + h * .7)], 1, False)
    for i in range(30):
        x, y = p.r.uniform(6, 506), p.r.uniform(4, 252)
        if abs(x - 256) > 190 or y < 14: p.carve([(x - 14, y + p.r.uniform(-6, 6)), (x, y), (x + 14, y + p.r.uniform(-6, 6))], 1.1)


def egg(p, x, y, r):
    p.mass([(x, y - r * 1.5), (x - r * .8, y - r * .8), (x - r, y), (x, y + r * .4), (x + r, y), (x + r * .8, y - r * .8)], 255, True, 1.6)
    p.carve([(x - r * .5, y - r * .9), (x - r * .1, y - r * .5), (x - r * .45, y - r * .1)], 1.1)
    p.disc(x + r * .35, y - r * .6, r * .16, 0)


def h_lair():
    p = Cut(81)
    cave(p, [(10, 200), (30, 110), (90, 40), (180, 16), (256, 10), (332, 16), (422, 40), (482, 110), (502, 200), (470, 262), (42, 262)],
         [(84, 48, 40, 10), (128, 32, 62, 12), (172, 24, 30, 9), (340, 24, 34, 9), (386, 34, 58, 12), (430, 52, 38, 10)])
    # fire light behind her
    p.rays(256, 150, 60, 150, 60, math.pi * 1.02, math.pi * 1.98, 130)
    for s in (-1, 1): # wings, folded half open
        g = lambda a, b: (256 + s * a, b)
        p.mass([g(20, 150), g(44, 96), g(70, 46), g(98, 62), g(150, 76), g(186, 118), g(160, 122), g(150, 150), g(120, 142), g(104, 176), g(76, 160), g(54, 192)], 255, True, 2.4)
        for q in ((g(38, 140), g(66, 100), g(72, 54)), (g(46, 146), g(100, 110), g(144, 84)), (g(50, 152), g(110, 134), g(176, 118)), (g(50, 164), g(82, 158), g(104, 170))): p.carve(q, 1.7)
        for q in ((g(74, 78), g(94, 92), g(112, 80)), (g(116, 100), g(130, 112), g(152, 98)), (g(94, 124), g(106, 134), g(124, 128))): p.carve(q, .9)
    # the body heaped on the floor, the tail round it
    p.limb([(330, 206, 20), (396, 214, 14), (438, 200, 8), (452, 176, 4), (440, 160, 1.4)])
    p.mass([(256, 134), (210, 150), (180, 186), (176, 218), (210, 228), (302, 228), (336, 218), (332, 186), (302, 150)], 255, True, 2.4)
    for i in range(6): p.carve([(224 + i * 2, 162 + i * 10), (256, 170 + i * 10), (288 - i * 2, 162 + i * 10)], 1.5)
    for s in (-1, 1): # scales down her flanks
        for i in range(5):
            for k in range(3): p.carve(arc(256 + s * (42 + i * 7 - k * 3), 158 + k * 9 + i * 3, 4.2, 20, 160, 6, 3.4), 1.1)
    for i in range(7): t = i / 6; p.carve(arc(334 + 84 * t, 200 + 8 * math.sin(t * 3), 6.4 * (1 - t * .5), 100, 260, 6), 1.2)
    for s in (-1, 1):
        p.limb([(256 + s * 52, 190, 17), (256 + s * 72, 210, 11), (256 + s * 60, 226, 7)])
        for k in range(3): p.limb([(256 + s * (50 + k * 9), 226, 3), (256 + s * (46 + k * 11), 236, .8)], 255, .9)
    # the neck and the head looking down at whoever came
    p.limb([(256, 168, 21), (272, 128, 16), (262, 96, 13), (250, 80, 12)])
    for i in range(6): p.carve([(262 + (i % 3) * 2, 104 + i * 9), (270, 108 + i * 9), (280, 104 + i * 9)], 1.2)
    for s in (-1, 1):
        p.limb([(252 + s * 8, 66, 5), (252 + s * 24, 52, 3.4), (252 + s * 30, 32, .7)])
        p.limb([(252 + s * 12, 74, 3.4), (252 + s * 28, 70, 2), (252 + s * 36, 60, .6)])
    p.mass([(252, 58), (236, 66), (232, 82), (240, 98), (244, 116), (252, 121), (260, 116), (264, 98), (272, 82), (268, 66)], 255, True, 2)
    for s in (-1, 1): p.d.polygon(p.pts([(252 + s * 4, 86), (252 + s * 14, 78), (252 + s * 13, 86)]), fill=0); p.disc(252 + s * 4, 111, 1.6, 0)
    p.carve([(252, 66), (252, 100)], 1.2)
    # eggs, and three who should have knocked
    for x, y, r in ((74, 226, 13), (98, 236, 15), (54, 240, 11), (124, 226, 10), (398, 238, 14), (424, 230, 12), (448, 240, 13), (372, 240, 10)): egg(p, x, y, r)
    p.pen([(40, 246), (190, 240), (330, 242), (472, 248)], 1.3)
    p.cloak(218, 252, 24, staff=-1); p.cloak(248, 254, 27, sword=True, shield=True); p.cloak(280, 252, 24, hood=True)
    return p.done()


def h_barrow():
    p = Cut(82)
    moon(p, 398, 46, 24); stars(p, 46, 100, 5)
    p.ridge([(0, 120), (70, 78), (130, 108), (200, 70), (300, 104), (370, 82), (450, 112), (512, 92)], 200, .9, True, 130)
    for x, h in ((26, 90), (52, 110), (80, 78), (438, 84), (466, 112), (492, 92)): p.pine(x, 190, h, 190)
    # the mound
    hill = [(40, 230), (90, 176), (150, 130), (214, 106), (256, 100), (300, 106), (364, 130), (424, 176), (474, 230)]
    p.mass(hill, 240, True, 2.4)
    p.r.seed(4)
    for i in range(80):
        a = p.r.uniform(math.pi * 1.04, math.pi * 1.96); r = p.r.uniform(.62, .96)
        x, y = 256 + math.cos(a) * 206 * r, 232 + math.sin(a) * 124 * r
        p.carve([(x, y), (x + p.r.uniform(-4, 4), y - p.r.uniform(6, 11))], 1.1)
    p.fur([(70, 200), (150, 132), (256, 101), (364, 132), (444, 200)], 9, 6, .2, 255, 1)
    # the old tree on it, whose roots hold the door
    p.limb([(256, 128, 20), (252, 92, 14), (262, 58, 9), (254, 30, 5)])
    for q in (((254, 80, 7), (222, 54, 5), (196, 48, 3), (172, 26, 1)), ((258, 72, 6), (292, 50, 4), (322, 48, 3), (344, 28, 1)), ((258, 48, 4), (280, 26, 2.4), (284, 8, .8)), ((222, 54, 3), (210, 30, 2), (214, 10, .7)), ((256, 40, 4), (238, 22, 2), (234, 6, .8))): p.limb(q)
    for i in range(70):
        a, r = p.r.uniform(math.pi, TAU), p.r.uniform(.6, 1)
        x, y = 256 + math.cos(a) * 98 * r, 48 + math.sin(a) * 40 * r
        uitales.leaf(p, x, y, p.r.uniform(0, TAU), 9, .4, 255, False)
    for s in (-1, 1):
        g = lambda a, b, r: (256 + s * a, b, r)
        p.limb([g(6, 116, 13), g(40, 118, 12), g(70, 150, 11), g(76, 196, 10), g(104, 234, 6), g(140, 240, 2)])
        p.limb([g(50, 126, 8), g(100, 146, 7), g(118, 190, 6), g(152, 226, 3), g(170, 232, 1)])
        for k in range(3): p.carve([(256 + s * (34 + k * 4), 118 + k * 3), (256 + s * (66 + k * 4), 152), (256 + s * (74 + k * 3), 200)], 1.1)
    # the round door, an owl's eyes over it
    p.disc(256, 190, 53, 0); p.disc(256, 190, 49, 255); p.disc(256, 190, 42, 0)
    for i in range(18):
        a = i / 18 * TAU; p.carve([(256 + math.cos(a) * 42, 190 + math.sin(a) * 42), (256 + math.cos(a) * 50, 190 + math.sin(a) * 50)], 1.4, False)
    p.rays(256, 200, 6, 38, 34, math.pi, TAU, 150)
    p.disc(256, 172, 15, 255); p.disc(263, 168, 13, 0)
    for i in range(4): p.pen([(222 + i * 5, 226 - i * 7), (290 - i * 5, 226 - i * 7)], 1.7, 255 - i * 40, False)
    for s in (-1, 1): p.disc(256 + s * 11, 134, 8.4, 0); p.disc(256 + s * 11, 134, 6.4, 255); p.disc(256 + s * 11, 134, 2.6, 0)
    p.mass([(256, 136), (251, 143), (256, 151), (261, 143)], 255, False, 1.4)
    floor(p, 234, 26); p.pen([(24, 235), (488, 235)], 1.3)
    for s in (-1, 1): p.disc(256 + s * 92, 203, 15, 0); p.pen([(256 + s * 92, 238), (256 + s * 92, 212)], 4.6, 0, False); p.pen([(256 + s * 92, 240), (256 + s * 92, 212)], 2.4, 255, False); fire(p, 256 + s * 92, 213, 20)
    p.cloak(238, 252, 34, hood=True); p.cloak(272, 254, 37, sword=True)
    p.grass(30, 210, 240, 18, 7); p.grass(310, 482, 240, 18, 7)
    return p.done()


def h_summit():
    p = Cut(83)
    stars(p, 60, 120, 9)
    # the world tree: a crown wide as weather
    p.rays(256, 78, 60, 170, 70, math.pi * .92, math.pi * 2.08, 110)
    p.r.seed(12)
    crown = [(110, 104), (92, 80), (120, 56), (150, 58), (168, 30), (206, 32), (230, 10), (268, 8), (300, 24), (340, 24), (356, 50), (394, 56), (420, 82), (400, 106), (360, 100), (330, 116), (290, 104), (256, 114), (222, 104), (184, 116), (150, 100)]
    p.mass(crown, 255, True, 3)
    for row in range(8):
        y = 22 + row * 12
        half = 150 * math.sqrt(max(.1, 1 - ((y - 62) / 56) ** 2))
        x = 256 - half + p.r.uniform(0, 10)
        while x < 256 + half - 6:
            k = p.r.uniform(8, 13)
            p.carve(arc(x, y + p.r.uniform(-3, 3), k, 185, 355, 8, k * .75), 1.4)
            if p.r.random() < .4: p.carve(arc(x, y + 4, k * .5, 200, 340, 6, k * .4), 1)
            x += k * p.r.uniform(1.7, 2.3)
    p.mass([(232, 112), (240, 150), (228, 186), (196, 206), (316, 206), (284, 186), (272, 150), (282, 112), (268, 104), (256, 118), (244, 104)], 255, True, 2.4)
    for q in (((246, 112), (250, 150), (240, 192)), ((258, 118), (260, 156), (262, 196)), ((270, 110), (266, 150), (280, 190))): p.carve(q, 1.5)
    for s in (-1, 1): p.limb([(256 + s * 12, 122, 7), (256 + s * 40, 102, 5), (256 + s * 78, 96, 3)])
    # the mountain it stands on
    p.mass([(20, 256), (70, 226), (104, 206), (140, 210), (176, 186), (206, 192), (232, 180), (280, 180), (304, 192), (338, 184), (372, 208), (410, 204), (446, 228), (494, 256)], 240, False, 2.4)
    for q in ([(176, 190), (160, 220), (150, 256), (196, 256), (188, 222)], [(338, 188), (350, 218), (340, 256), (384, 256), (372, 220)], [(104, 210), (96, 232), (70, 256), (118, 256), (112, 232)], [(410, 208), (424, 232), (410, 256), (450, 256), (436, 234)]): p.shade(q, 66, 4, 1.4, False)
    # the way up, and the camp fires along it
    way = [(286, 262), (240, 244), (288, 228), (240, 214), (272, 200), (256, 184)]
    p.carve(way, 6); p.pen(way, 1.1, 170)
    for x, y, h in ((226, 236, 15), (302, 222, 13), (224, 206, 11)): p.disc(x, y - h * .5, h * .7, 0); fire(p, x, y, h)
    for x, y, h in ((262, 250, 18), (274, 247, 17), (252, 230, 13)): p.disc(x, y - h * .5, h * .6, 0); p.cloak(x, y, h)
    # what came for it: riders of the storm
    for x, y, k in ((74, 58, 13), (102, 40, 10), (436, 44, 14), (462, 66, 10)):
        p.mass([(x, y), (x - k * .8, y - k * .6), (x - k * 1.8, y - k * .3), (x - k, y + k * .1), (x, y + k * .7), (x + k, y + k * .1), (x + k * 1.8, y - k * .3), (x + k * .8, y - k * .6)], 230, True, 1)
    for q in ([(60, 104), (84, 132), (74, 136), (96, 172)], [(452, 104), (430, 134), (442, 138), (418, 174)]): p.pen(q, 1.7, 230, False)
    for x in (40, 128, 384, 470): uiplates.cloud(p, x, 118 + (x % 3) * 14, 90, 140)
    return p.done()


def h_crypt():
    p = Cut(84)
    p.d.rectangle([0, 0, W * S, 214 * S], fill=235)
    p.r.seed(3)
    for y in range(10, 214, 17):
        p.carve([(0, y), (512, y)], 1.1, False)
        for x in range((y // 17 % 2) * 20 - 20, 520, 42): p.carve([(x, y), (x, y + 17)], 1, False)
    # vaults one behind another
    for r, base in ((112, 110), (84, 116), (56, 122), (30, 126)):
        clear(p, [(256 - r * 1.25, 216), (256 - r * 1.25, base)] + arc(256, base, r * 1.25, 180, 360, 30, r) + [(256 + r * 1.25, 216)])
        p.pen([(256 - r * 1.25, 216), (256 - r * 1.25, base)] + arc(256, base, r * 1.25, 180, 360, 30, r) + [(256 + r * 1.25, 216)], 1 + r / 40, 255, False)
        if r > 30: p.pen([(256 - r * 1.12, 214), (256 - r * 1.12, base + 4)] + arc(256, base + 4, r * 1.12, 180, 360, 30, r * .9) + [(256 + r * 1.12, 214)], .9, 170, False)
    p.rays(256, 170, 6, 46, 30, math.pi, TAU, 170)
    p.mass([(236, 200), (240, 176), (272, 176), (276, 200)], 255, False, 1.4)
    p.mass([(245, 164), (244, 150), (249, 141), (256, 138), (263, 141), (268, 150), (267, 164), (262, 175), (250, 175)], 255, True, 1.4)
    for s in (-1, 1): p.disc(256 + s * 5, 157, 3.2, 0); p.limb([(256 + s * 11, 146, 2.6), (256 + s * 20, 136, 1.8), (256 + s * 19, 126, .5)], 255, 0)
    for s in (-1, 1): # shelves of the dead in the walls
        for y in (52, 104, 156):
            x = 256 + s * 196
            clear(p, [(x - 40, y + 34), (x - 40, y + 8), (x - 26, y), (x + 26, y), (x + 40, y + 8), (x + 40, y + 34)])
            for k in (-26, -9, 8, 25):
                p.disc(x + k, y + 21, 7.4, 230, 7); p.mass([(x + k - 4, y + 25), (x + k + 4, y + 25), (x + k + 3, y + 32), (x + k - 3, y + 32)], 230, False, 0)
                p.disc(x + k - 2.7, y + 21, 1.9, 0); p.disc(x + k + 2.7, y + 21, 1.9, 0)
    p.d.polygon(p.pts([(0, 214), (512, 214), (512, 256), (0, 256)]), fill=0); p.pen([(16, 215), (496, 215)], 1.4, 255, False)
    for i in range(-7, 8): p.pen([(256 + i * 24, 216), (256 + i * 58, 256)], .7, 140, False)
    # two tombs with their owners in stone
    for s in (-1, 1):
        g = lambda a, b: (256 + s * a, b)
        p.mass([g(66, 226), g(156, 236), g(158, 204), g(70, 198)], 255, False, 2.4); p.mass([g(62, 200), g(164, 208), g(166, 198), g(66, 190)], 255, False, 1.4)
        p.mass([g(76, 192), g(84, 183), g(150, 187), g(158, 198)], 255, True, 1.2); p.disc(256 + s * 80, 184, 6)
        for k in range(4): p.carve([g(80 + k * 21, 206 + k * 1.6), g(80 + k * 21, 224 + k * 2)], 1.6, False)
        p.pen([(256 + s * 50, 236), (256 + s * 50, 206)], 2.4, 255, False); fire(p, 256 + s * 50, 206, 20); p.pen([(256 + s * 50 - 7, 236), (256 + s * 50 + 7, 236)], 2, 255, False)
    p.cloak(256, 250, 40, hood=True, staff=1)
    return p.done()


def h_drowned():
    p = Cut(85)
    p.r.seed(8)
    # light coming down through the water
    for x0, x1, a in ((120, 60, 90), (190, 150, 120), (262, 262, 140), (330, 372, 120), (400, 462, 90)):
        p.hatch([(x0 - 16, 26), (x0 + 16, 26), (x1 + 42, 214), (x1 - 42, 214)], 90 + (256 - x0) * .16, 5, .8, a)
    clear(p, [(0, 0), (512, 0), (512, 24), (0, 24)])
    p.wave(0, 512, 26, 7, 30, 255, 1.6); p.wave(14, 512, 36, 4, 24, 160, .9)
    # the temple: a stepped front, its face a serpent's
    p.mass([(136, 214), (146, 150), (172, 150), (178, 116), (200, 116), (206, 86), (306, 86), (312, 116), (334, 116), (340, 150), (366, 150), (376, 214)], 255, False, 2.6)
    for y, a, b in ((116, 178, 334), (150, 146, 366), (182, 142, 370)): p.carve([(a, y), (b, y)], 2, False)
    for x in range(160, 360, 16): p.carve([(x, 158), (x + 8, 158), (x + 8, 166), (x + 3, 166)], 1.3, False)
    for s in (-1, 1): # the serpent's eyes, slit and slanting
        x = 256 + s * 38
        clear(p, [(x - s * 17, 142), (x - s * 4, 126), (x + s * 17, 121), (x + s * 9, 138)], True); p.disc(x + s * 1, 131, 6.4, 255, 7.4); p.disc(x + s * 1, 131, 1.5, 0, 6)
        p.carve([(x - s * 22, 138), (x - s * 2, 119), (x + s * 24, 113 + 6)], 2)
    for s in (-1, 1): p.disc(256 + s * 8, 146, 2.2, 0)
    for x in range(214, 304, 12): p.carve([(x, 94), (x + 6, 108), (x + 12, 94)], 1.4, False)
    clear(p, [(226, 216), (230, 162), (282, 162), (286, 216)]); p.rays(256, 214, 6, 42, 20, math.pi, TAU, 170)
    for x in range(234, 282, 9): p.d.polygon(p.pts([(x, 162), (x + 8, 162), (x + 4, 173)]), fill=255)
    # broken columns
    for x, top, w, lean in ((56, 96, 15, 4), (104, 132, 13, -2), (412, 118, 14, 3), (462, 84, 16, -5)):
        p.mass([(x - w, 216), (x - w + lean, top + 6), (x - w * .3 + lean, top - 4), (x + w * .3 + lean, top + 8), (x + w + lean, top), (x + w, 216)], 255, False, 2)
        for k in (-.5, 0, .5): p.carve([(x + k * w * 1.1, 212), (x + k * w * 1.1 + lean, top + 14)], 1.3, False)
        p.mass([(x - w - 5, 218), (x - w - 5, 208), (x + w + 5, 208), (x + w + 5, 218)], 255, False, 1)
    floor(p, 217, 30); p.pen([(14, 218), (498, 218)], 1.3)
    # weed, fish, something longer than a fish
    for x, h in ((30, 60), (80, 42), (128, 34), (388, 38), (436, 52), (488, 66), (150, 26), (364, 28)):
        for k in (-5, 0, 5): p.pen([(x + k, 226), (x + k * 1.6 + 5, 226 - h * .4), (x + k - 4, 226 - h * .7), (x + k * 2 + 3, 226 - h * (1 - abs(k) * .04))], 1.8, 230)
    for x, y, k in ((160, 66, 1), (178, 74, 1), (150, 80, 1), (352, 62, -1), (370, 72, -1), (402, 58, -1)):
        p.mass([(x + 8 * k, y), (x, y - 3.4), (x - 7 * k, y), (x - 12 * k, y - 4), (x - 12 * k, y + 4), (x - 7 * k, y), (x, y + 3.4)], 255, True, 1.2)
    p.limb([(76, 60, 1), (106, 76, 4), (128, 100, 6), (98, 118, 6.4), (78, 104, 5), (96, 88, 5), (140, 122, 6), (168, 118, 7)])
    p.mass([(162, 110), (178, 110), (190, 118), (178, 125), (162, 125)], 255, True, 1); p.disc(178, 116, 1.6, 0)
    for x, y, r in ((214, 60, 3), (220, 50, 2), (210, 44, 1.6), (300, 70, 2.6), (306, 58, 2), (302, 46, 1.4)): p.ring(x, y, r, 1)
    p.cloak(246, 246, 30, staff=-1); p.cloak(270, 247, 32, sword=True)
    return p.done()


def bramble(p, joints, n, ln, side=0):
    """A stem thick as a tower, and its thorns."""
    p.limb(joints, 255, 2)
    path = spline([(x, y) for x, y, _ in joints], False, 14)
    m = len(path) - 1
    for i in range(n):
        k = int((i + .6) / n * m)
        (ax, ay), (bx, by) = path[k], path[min(m, k + 1)]
        d = math.hypot(bx - ax, by - ay) or 1
        tx, ty = (bx - ax) / d, (by - ay) / d
        f = k / m * (len(joints) - 1); j = min(len(joints) - 2, int(f)); r = joints[j][2] + (joints[j + 1][2] - joints[j][2]) * (f - j)
        s = side or (1 if i % 2 else -1)
        nx, ny, q = -ty * s, tx * s, ln * (.6 + r / 26)
        p.d.polygon(p.pts([(ax + nx * r * .7 - tx * q * .24, ay + ny * r * .7 - ty * q * .24), (ax + nx * (r + q) + tx * q * .7, ay + ny * (r + q) + ty * q * .7), (ax + nx * r * .7 + tx * q * .3, ay + ny * r * .7 + ty * q * .3)]), fill=255)
    for o in (-.4, .3): p.carve([(x + o * joints[min(len(joints) - 1, i)][2], y) for i, (x, y, _) in enumerate(joints)], 1.3)


def h_thorns():
    p = Cut(86)
    p.sun(256, 104, 26, 50, 90)
    p.ridge([(60, 176), (130, 140), (190, 164), (250, 146), (330, 166), (400, 138), (460, 176)], 210, .9, True, 130)
    # huts of hide and tusk at the end of the way
    for x, y, k in ((226, 204, 1), (290, 206, 1.1)):
        p.mass([(x - 24 * k, y), (x - 16 * k, y - 22 * k), (x, y - 34 * k), (x + 16 * k, y - 22 * k), (x + 24 * k, y)], 255, True, 1.8)
        clear(p, [(x - 7 * k, y), (x - 5 * k, y - 14 * k), (x + 5 * k, y - 14 * k), (x + 7 * k, y)])
        for s in (-1, 1): p.pen([(x, y - 30 * k), (x + s * 10 * k, y - 44 * k)], 2, 255, False)
    floor(p, 206, 30, 150)
    p.pen([(150, 206), (362, 206)], 1.2)
    # the brambles, meeting overhead
    bramble(p, [(96, 262, 24), (74, 190, 21), (96, 112, 17), (160, 54, 13), (238, 38, 8), (290, 52, 3), (300, 74, .8)], 17, 16)
    bramble(p, [(420, 262, 26), (446, 180, 22), (420, 96, 17), (352, 40, 13), (270, 22, 8), (212, 30, 4), (196, 56, .8)], 18, 16)
    bramble(p, [(14, 262, 20), (24, 170, 17), (4, 90, 14), (50, 20, 10), (120, 4, 6)], 11, 15)
    bramble(p, [(502, 262, 20), (492, 170, 17), (510, 90, 14), (466, 24, 10), (400, 6, 6)], 11, 15)
    bramble(p, [(128, 260, 12), (150, 206, 10), (128, 160, 8), (150, 120, 5), (182, 118, 1)], 9, 11)
    bramble(p, [(388, 260, 12), (362, 212, 10), (384, 166, 8), (360, 128, 5), (330, 128, 1)], 9, 11)
    # tusk totems and the ones who go in
    for x in (196, 322):
        p.pen([(x, 236), (x, 186)], 3, 255, False)
        p.mass([(x - 9, 192), (x - 8, 178), (x, 172), (x + 8, 178), (x + 9, 192), (x, 200)], 255, True, 1.6); p.disc(x - 3.4, 184, 1.8, 0); p.disc(x + 3.4, 184, 1.8, 0)
        for s in (-1, 1): p.limb([(x + s * 6, 194, 2), (x + s * 14, 190, 1.6), (x + s * 15, 180, .5)], 255, 0)
    p.cloak(244, 250, 36, sword=True); p.cloak(274, 252, 34, hood=True, staff=1)
    p.grass(150, 370, 240, 22, 7, 200)
    return p.done()


def h_bars():
    p = Cut(87)
    p.d.rectangle([0, 0, W * S, H * S], fill=235)
    vx, vy = 256, 112
    def at(x, y, t): return (vx + (x - vx) * t, vy + (y - vy) * t)
    # floor, far wall
    clear(p, [at(60, 262, 1), at(452, 262, 1), at(452, 262, .24), at(60, 262, .24)])
    clear(p, [at(20, -30, .24), at(492, -30, .24), at(492, 262, .24), at(20, 262, .24)])
    p.pen([at(20, -30, .24), at(492, -30, .24), at(492, 262, .24), at(20, 262, .24), at(20, -30, .24)], 1.4, 255, False)
    clear(p, [(238, 146), (238, 108)] + arc(256, 108, 18, 180, 360, 12) + [(274, 146)]); p.rays(256, 118, 4, 26, 20, 0, TAU, 170); p.mass([(246, 146), (246, 112)] + arc(256, 112, 10, 180, 360, 10) + [(266, 146)], 255, False, 0)
    for x in (251, 256, 261): p.carve([(x, 104), (x, 144)], 1.2, False)
    # courses of stone on both walls and the vault
    for s in (-1, 1):
        wall = lambda y, t: at(256 + s * 236, y, t)
        for y in range(-30, 263, 32): p.carve([wall(y, 1.1), wall(y, .24)], 1.3, False)
        for t, off in ((.94, 0), (.72, 1), (.55, 0), (.42, 1), (.33, 0)):
            for j, y in enumerate(range(-30, 230, 32)):
                if (j + off) % 2: p.carve([wall(y, t), wall(y + 32, t)], 1.1, False)
        # the cells
        for t0, t1 in ((1.0, .72), (.62, .46), (.4, .31)):
            q = [wall(238, t0), wall(20, t0), wall(20, t1), wall(238, t1)]
            clear(p, q); p.pen(q + [q[0]], 2.6 * t0, 255, False)
            n = 6
            for i in range(1, n):
                t = t0 + (t1 - t0) * i / n; p.pen([wall(20, t), wall(238, t)], 3.4 * t, 255, False)
            for y in (84, 164): p.pen([wall(y, t0), wall(y, t1)], 2.6 * t0, 255, False)
            t = t0 + (t1 - t0) * .34; x, y = wall(142, t); p.mass([(x - 6 * t, y - 9 * t), (x + 6 * t, y - 9 * t), (x + 6 * t, y + 9 * t), (x - 6 * t, y + 9 * t)], 255, False, 1.6); p.disc(x, y, 2 * t, 0)
        # hands at the nearest bars
        for y in (118, 128):
            x, yy = wall(y, .9); p.disc(x, yy, 4.4, 255); p.pen([(x, yy), (x - s * 16, yy + 5)], 3, 255, False)
    for i in range(12):
        t = .24 + .76 * (i / 11) ** 1.7; a, b = at(60, 262, t), at(452, 262, t); p.pen([a, b], .6 + t, 120, False)
    for x in (120, 188, 256, 324, 392): p.pen([at(x, 262, .24), at(x, 262, 1)], .8, 120, False)
    # the lamp on its chain
    clear(p, [(236, 0), (276, 0), (280, 70), (232, 70)]); p.rays(256, 52, 18, 40, 26, 0, TAU, 150)
    p.pen([(256, 0), (256, 34)], 1.8, 255, False); p.mass([(244, 40), (256, 30), (268, 40)], 255, False, 0); p.shape([(246, 41), (266, 41), (264, 62), (248, 62)], 1.8); p.disc(256, 53, 5); p.pen([(244, 63), (268, 63)], 2.6, 255, False)
    p.cloak(240, 236, 58, sword=True, shield=True); p.cloak(282, 228, 48, hood=True)
    return p.done()


def h_ziggurat():
    p = Cut(88)
    p.sun(388, 62, 26, 48, 80)
    for q in ([(0, 176), (90, 158), (180, 172), (300, 160), (400, 170), (512, 156)],): p.pen(q, 1, 150)
    # the steps of it
    tiers = ((92, 420, 218, 186), (122, 390, 186, 156), (152, 360, 156, 128), (180, 332, 128, 102), (204, 308, 102, 80))
    for a, b, y0, y1 in tiers:
        p.mass([(a, y0), (a + 9, y1), (b - 9, y1), (b, y0)], 255, False, 1.8)
        p.carve([(a + 6, y1 + 7), (b - 6, y1 + 7)], 1.6, False)
        n = int((b - a) / 20)
        for i in range(n):
            x = a + 14 + i * 20
            if abs(x + 5 - 256) > 30: p.carve([(x, y0 - 5), (x, y1 + 13), (x + 9, y1 + 13), (x + 9, y0 - 9), (x + 4, y0 - 9), (x + 4, y1 + 18)], 1.1, False)
        p.shade([(256 + (b - 256) * .55, y1), (b - 9, y1), (b, y0), (256 + (b - 256) * .55, y0)], 74, 4.4, .9, False)
    # the shrine on top, with a face for a door
    p.mass([(222, 80), (226, 48), (286, 48), (290, 80)], 255, False, 1.8); p.mass([(214, 50), (222, 36), (290, 36), (298, 50)], 255, False, 1.4)
    for s in (-1, 1): p.limb([(256 + s * 36, 40, 4), (256 + s * 52, 32, 3), (256 + s * 54, 16, .7)]); p.disc(256 + s * 13, 59, 5, 0); p.disc(256 + s * 13, 59, 2)
    clear(p, [(244, 80), (247, 67), (265, 67), (268, 80)])
    for k in range(4): p.d.polygon(p.pts([(247 + k * 5, 67), (251 + k * 5, 67), (249 + k * 5, 73)]), fill=255)
    # the stair
    clear(p, [(226, 220), (242, 80), (270, 80), (286, 220)])
    p.mass([(230, 219), (244, 82), (268, 82), (282, 219)], 255, False, 0)
    for i in range(24):
        t = (i / 24) ** .9; y = 84 + 134 * t; h = 12 + 13 * t; p.carve([(256 - h, y), (256 + h, y)], 1.1 + t * .8, False)
    for s in (-1, 1):
        for y, d in ((214, 44), (182, 40), (152, 36)):
            x = 256 + s * d; p.disc(x, y - 12, 8, 0); p.pen([(x, y), (x, y - 12)], 2.4, 255, False); fire(p, x, y - 11, 13)
    # sand, bones, palms, and the way in
    p.r.seed(5)
    p.d.polygon(p.pts([(0, 210)] + [(x, 218 + 6 * math.sin(x / 46)) for x in range(0, 513, 16)] + [(512, 256), (0, 256)]), fill=0)
    p.pen([(x, 218 + 6 * math.sin(x / 46)) for x in range(0, 513, 16)], 1.5)
    for k in range(9): p.pen([(x, 226 + k * 4 + 5 * math.sin(x / 40 + k)) for x in range(20 + k * 13 % 60, 490 - k * 17 % 70, 18)], .8, 130)
    for x, y, h, l in ((58, 226, 92, .2), (84, 230, 70, -.12), (456, 228, 86, -.2)): uiplates.palm(p, x, y, h, l)
    p.mass([(116, 236), (118, 224), (130, 219), (141, 226), (140, 236), (128, 240)], 255, True, 1.4); p.disc(124, 230, 2.6, 0); p.disc(134, 230, 2.6, 0)
    for k in range(4): p.pen([(152 + k * 9, 239), (154 + k * 9, 226), (162 + k * 9, 221)], 1.8, 230)
    p.cloak(238, 246, 34, staff=-1); p.cloak(264, 249, 37, sword=True, shield=True); p.cloak(290, 246, 33, hood=True)
    for x, y, s in ((120, 54, 7), (142, 44, 6), (108, 78, 5)): p.bird(x, y, s)
    return p.done()


SHEETS = {
    "foes.tga": (("wyrm", wyrm), ("lich", lich), ("packlord", packlord), ("weaver", weaver),
                 ("colossus", colossus), ("captain", captain), ("sorcerer", sorcerer), ("fiend", fiend)),
    "sagas.tga": (("chasm", chasm), ("doors", doors), ("healer", healer), ("marchers", marchers),
                  ("bridge", bridge), ("maptable", maptable), ("gavel", gavel), ("eyrie", eyrie)),
    "wonders.tga": (("portal", w_portal), ("span", w_span), ("bay", w_bay), ("oldtower", w_karazhan),
                    ("firemount", w_blackrock), ("lift", w_lift), ("chapel", w_chapel), ("crater", w_crater)),
    "marvels.tga": (("heroes", w_heroes), ("greatforge", w_forge), ("moonwell", w_moonwell), ("harbor", w_harbor),
                    ("warcity", w_orgrimmar), ("bluffs", w_bluffs), ("ruins", w_ruins), ("crossroads", w_crossroads)),
    "halls.tga": (("lair", h_lair), ("barrow", h_barrow), ("worldtree", h_summit), ("crypt", h_crypt),
                  ("drowned", h_drowned), ("thorns", h_thorns), ("cells", h_bars), ("ziggurat", h_ziggurat)),
}


def draw(job):
    name, i = job
    return SHEETS[name][i][1]()


def build(sheet_out=None, only=None):
    names = [only] if only else list(SHEETS)
    jobs = [(n, i) for n in names for i in range(8)]
    with multiprocessing.Pool() as pool:
        cells = dict(zip(jobs, pool.map(draw, jobs, chunksize=1)))
    for name in names:
        alpha = Image.new("L", (2 * W, 4 * H))
        for i in range(8):
            alpha.paste(cells[(name, i)], (i % 2 * W, i // 2 * H))
        white = Image.new("L", alpha.size, 255)
        Image.merge("RGBA", (white, white, white, alpha)).save(os.path.join(ROOT, "media", name))
        if sheet_out:
            uiplates.preview(alpha, os.path.join(sheet_out, name.replace(".tga", ".png")))


if __name__ == "__main__":
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--sheet", metavar="DIR", help="also save previews there")
    ap.add_argument("--only", metavar="FILE", choices=list(SHEETS), help="draw one file")
    a = ap.parse_args()
    build(a.sheet, a.only)
