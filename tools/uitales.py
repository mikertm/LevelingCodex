"""Draw the storybook's woodcuts: scenes of what happened, the bestiary's portraits, the class crests, the
illuminated letters and the borders of the lands. White on clear like tools/uiplates.py's engravings, so the
game tints them (sepia on a page, gold leaf on leather).

    python tools/uitales.py              writes media/tales.tga, deeds.tga, beasts.tga, crests.tga, letters.tga, borders.tga
    python tools/uitales.py --sheet DIR  also saves each as it looks on paper and on leather
    python tools/uitales.py --only FILE  draws one of them

tales.tga and deeds.tga are 1024 x 1024 (2 x 4 scenes each), beasts.tga and crests.tga 1024 x 1024 (4 x 4),
letters.tga 1024 x 512 (8 x 4: A to Z, then plain ornaments), borders.tga 1024 x 1024 (a band a row, 16 rows).
Everything is drawn here; no game art, no photos. ns.art.PLATES, BEASTS, CRESTS and BORDERS (Art.lua) name the
cells in the same order as the lists below. Needs Pillow and numpy.
"""
import argparse
import math
import multiprocessing
import os

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFont, ImageOps

import uiplates
from uiplates import H, ROOT, S, W, Plate

TAU = 2 * math.pi


def spline(p, closed=True, n=10):
    """A smooth curve through the points (Catmull-Rom)."""
    m = len(p)
    out = []
    for i in range(m if closed else m - 1):
        if closed:
            a, b, c, d = p[(i - 1) % m], p[i], p[(i + 1) % m], p[(i + 2) % m]
        else:
            a, b, c, d = p[max(0, i - 1)], p[i], p[i + 1], p[min(m - 1, i + 2)]
        for k in range(n):
            t = k / n
            out.append(tuple(0.5 * (2 * b[j] + (c[j] - a[j]) * t + (2 * a[j] - 5 * b[j] + 4 * c[j] - d[j]) * t * t
                                    + (3 * b[j] - a[j] - 3 * c[j] + d[j]) * t ** 3) for j in (0, 1)))
    if not closed:
        out.append(tuple(p[-1]))
    return out


class Cut(Plate):
    """A woodcut: solid masses of ink with the light carved out of them."""

    def __init__(self, seed, w=W, h=H):
        super().__init__(seed)
        self.w, self.h = w, h
        self.im = Image.new("L", (w * S, h * S), 0)
        self.d = ImageDraw.Draw(self.im)

    def hatch(self, p, angle, gap, w=0.7, ink=200, skip=0.0):
        mask = Image.new("L", self.im.size, 0)
        ImageDraw.Draw(mask).polygon(self.pts(p), fill=255)
        over = Cut(self.r.random(), self.w, self.h)
        xs, ys = [a for a, _ in p], [b for _, b in p]
        cx, cy = (min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2
        reach = math.hypot(max(xs) - min(xs), max(ys) - min(ys)) / 2 + 2
        dx, dy = math.cos(math.radians(angle)), math.sin(math.radians(angle))
        o = -reach
        while o < reach:
            if self.r.random() >= skip:
                a, b = -reach * self.r.uniform(0.75, 1), reach * self.r.uniform(0.75, 1)
                over.line([(cx + dx * a - dy * o, cy + dy * a + dx * o), (cx + dx * b - dy * o, cy + dy * b + dx * o)], w, 255)
            o += gap * self.r.uniform(0.85, 1.15)
        lit = ImageChops.multiply(over.im, mask)
        self.im = Image.composite(Image.new("L", self.im.size, ink), self.im, lit)
        self.d = ImageDraw.Draw(self.im)

    def mass(self, p, ink=255, smooth=True, halo=1.4):
        """A solid shape; halo keeps a line of clear paper round it, so it stands off what is behind."""
        q = spline(p) if smooth else list(p)
        if halo:
            z = self.pts(q)
            self.d.line(z + [z[0], z[1]], fill=0, width=int(halo * 2 * S), joint="curve")
        self.d.polygon(self.pts(q), fill=ink)
        return q

    def limb(self, joints, ink=255, halo=1.2):
        """A tapering limb through (x, y, radius) joints."""
        longest = max(math.hypot(b[0] - a[0], b[1] - a[1]) for a, b in zip(joints, joints[1:]))
        n = max(14, int(longest))
        path = spline([(x, y) for x, y, _ in joints], False, n)
        rad = []
        for (_, _, a), (_, _, b) in zip(joints, joints[1:]):
            rad += [a + (b - a) * k / n for k in range(n)]
        rad.append(joints[-1][2])
        for grow, colour in ([(halo, 0)] if halo else []) + [(0, ink)]:
            for (x, y), r in zip(path, rad):
                r = (r + grow) * S
                self.d.ellipse((x * S - r, y * S - r, x * S + r, y * S + r), fill=colour)

    def disc(self, x, y, r, ink=255, ry=None):
        ry = ry or r
        self.d.ellipse(((x - r) * S, (y - ry) * S, (x + r) * S, (y + ry) * S), fill=ink)

    def ring(self, x, y, r, w=1.2, ink=255, ry=None):
        ry = ry or r
        self.d.ellipse(((x - r) * S, (y - ry) * S, (x + r) * S, (y + ry) * S), outline=ink, width=max(2, int(w * S)))

    def carve(self, p, w=1.0, smooth=True):
        self.line(spline(p, False) if smooth else p, w, 0)

    def pen(self, p, w=1.0, ink=255, smooth=True):
        self.line(spline(p, False) if smooth else p, w, ink)

    def fur(self, path, ln, gap=3.0, lean=0.4, ink=255, w=1.2, side=1):
        """Tufts growing out from a path."""
        q = spline(path, False, 12)
        last = None
        for (ax, ay), (bx, by) in zip(q, q[1:]):
            if last and math.hypot(ax - last[0], ay - last[1]) < gap:
                continue
            last = (ax, ay)
            d = math.hypot(bx - ax, by - ay) or 1
            tx, ty = (bx - ax) / d, (by - ay) / d
            nx, ny = ty * side, -tx * side
            k = ln * self.r.uniform(0.65, 1.15)
            ex, ey = ax + (nx + tx * lean) * k, ay + (ny + ty * lean) * k
            self.d.polygon(self.pts([(ax - tx * gap * 0.8, ay - ty * gap * 0.8), (ex, ey), (ax + tx * gap * 0.8, ay + ty * gap * 0.8)]), fill=ink)

    def shade(self, p, angle=60, gap=3.0, w=0.8, smooth=True):
        """Light carved into a mass."""
        self.hatch(spline(p) if smooth else p, angle, gap, w, 0)

    def rays(self, x, y, r0, r1, n=36, a0=0, a1=TAU, ink=170, w=0.8):
        for i in range(n):
            a = a0 + (a1 - a0) * (i + 0.5) / n
            r = r0 + (r1 - r0) * (1 if i % 2 == 0 else 0.6) * self.r.uniform(0.88, 1.05)
            self.line([(x + math.cos(a) * r0, y + math.sin(a) * r0), (x + math.cos(a) * r, y + math.sin(a) * r)], w, ink)

    def mirror(self):
        """The left half, and the same again facing it."""
        w, h = self.im.size
        left = self.im.crop((0, 0, w // 2, h))
        self.im.paste(ImageOps.mirror(left), (w - w // 2, 0))
        self.d = ImageDraw.Draw(self.im)

    # ---- people, seen from behind or in profile

    def cloak(self, x, y, h, staff=None, sword=False, shield=False, lean=0.0, hood=False, ink=255):
        """Someone in a travelling cloak from behind; (x, y) is where they stand."""
        u = h / 10.0
        lx = lambda dy: x + lean * dy * u
        if staff:
            sx = x + 3.4 * u * staff
            self.pen([(sx + 0.4 * u, y), (sx, y - 11.5 * u)], max(0.9, u * 0.42), ink, False)
            self.disc(sx, y - 11.7 * u, u * 0.62, ink)
        if sword:
            self.pen([(x + 2.2 * u, y - 4.4 * u), (x + 5.6 * u, y - 10.4 * u)], max(0.9, u * 0.5), ink, False)
            self.pen([(x + 2.2 * u, y - 6.3 * u), (x + 4.3 * u, y - 5.1 * u)], max(0.8, u * 0.45), ink, False)
        self.limb([(x - 0.9 * u, y - 3 * u, 0.75 * u), (x - 1.0 * u, y, 0.6 * u)], ink, 0)
        self.limb([(x + 0.9 * u, y - 3 * u, 0.75 * u), (x + 1.1 * u, y, 0.6 * u)], ink, 0)
        self.mass([(lx(8.1) - 0.7 * u, y - 8.1 * u), (lx(7.2) - 2.1 * u, y - 7.1 * u), (x - 2.4 * u, y - 4.5 * u), (x - 3.0 * u, y - 1.3 * u),
                   (x - 1.2 * u, y - 1.7 * u), (x + 0.3 * u, y - 1.2 * u), (x + 1.6 * u, y - 1.8 * u), (x + 3.1 * u, y - 1.2 * u),
                   (x + 2.4 * u, y - 4.5 * u), (lx(7.2) + 2.1 * u, y - 7.1 * u), (lx(8.1) + 0.7 * u, y - 8.1 * u)], ink, True, 0.9)
        hx = lx(9.1)
        if hood:
            self.mass([(hx, y - 10.6 * u), (hx - 1.3 * u, y - 9.4 * u), (hx - 1.4 * u, y - 7.8 * u), (hx + 1.4 * u, y - 7.8 * u), (hx + 1.3 * u, y - 9.4 * u)], ink, True, 0)
        else:
            self.disc(hx, y - 9.1 * u, 1.05 * u, ink, 1.2 * u)
        if u > 2:
            for k in (-1.2, 0.0, 1.2):
                self.carve([(x + k * 0.5 * u, y - 6.4 * u), (x + k * 0.9 * u, y - 4 * u), (x + k * 1.25 * u, y - 2.3 * u)], max(0.5, u * 0.16))
        if shield:
            sx = x - 2.5 * u
            q = [(sx - 1.6 * u, y - 6.8 * u), (sx + 1.6 * u, y - 6.8 * u), (sx + 1.5 * u, y - 4.2 * u), (sx, y - 2.6 * u), (sx - 1.5 * u, y - 4.2 * u)]
            self.mass(q, ink, False, 1.0)
            self.carve([(sx, y - 6.3 * u), (sx, y - 3.2 * u)], max(0.5, u * 0.2), False)
            self.carve([(sx - 1.2 * u, y - 5.2 * u), (sx + 1.2 * u, y - 5.2 * u)], max(0.5, u * 0.2), False)

    def flame(self, x, y, h, ink=255):
        self.mass([(x, y), (x - h * 0.24, y - h * 0.22), (x - h * 0.12, y - h * 0.55), (x + h * 0.04, y - h), (x + h * 0.10, y - h * 0.6),
                   (x + h * 0.25, y - h * 0.3)], ink, True, 0)
        self.carve([(x, y - h * 0.08), (x - h * 0.05, y - h * 0.28), (x + h * 0.03, y - h * 0.5)], max(0.5, h * 0.09))

    def torch(self, x, y, h):
        self.pen([(x, y), (x, y - h * 0.62)], max(1.2, h * 0.09), 255, False)
        self.flame(x, y - h * 0.55, h * 0.5)
        self.rays(x, y - h * 0.8, h * 0.42, h * 0.75, 14, ink=130, w=0.6)

    def banner(self, x, y, h, w, side=1, ink=255):
        self.pen([(x, y), (x, y - h)], 1.4, ink, False)
        self.disc(x, y - h - 1.5, 1.8, ink)
        t = y - h + 3
        q = [(x, t), (x + side * w * 0.5, t + 3), (x + side * w, t - 1), (x + side * w * 0.8, t + h * 0.17), (x + side * w * 1.02, t + h * 0.34),
             (x + side * w * 0.5, t + h * 0.37), (x, t + h * 0.33)]
        self.mass(q, ink, False, 0.8)
        self.carve([(x + side * w * 0.2, t + h * 0.18), (x + side * w * 0.66, t + h * 0.17)], 1.2, False)
        self.carve([(x + side * w * 0.42, t + h * 0.08), (x + side * w * 0.42, t + h * 0.28)], 1.2, False)

    def wave(self, x0, x1, y, amp, step, ink=200, w=0.9):
        x = x0
        while x < x1:
            self.pen([(x, y), (x + step * 0.3, y - amp), (x + step * 0.6, y - amp * 0.3), (x + step, y)], w, ink)
            x += step

    def block(self):
        """The dark picture's own edge: the ragged border of a carved block (for done(square=True))."""
        n, q = 220, []
        for i in range(n):
            a = TAU * i / n
            c, s = math.cos(a), math.sin(a)
            r = (abs(c) ** 7 + abs(s) ** 7) ** (-1 / 7)
            q.append((self.w / 2 + c * r * (self.w / 2 - 7) + self.r.uniform(-1.6, 1.6), self.h / 2 + s * r * (self.h / 2 - 7) + self.r.uniform(-1.6, 1.6)))
        mask = Image.new("L", self.im.size, 0)
        ImageDraw.Draw(mask).polygon(self.pts(q), fill=255)
        self.im = ImageChops.multiply(self.im, mask)
        self.d = ImageDraw.Draw(self.im)

    def done(self, square=False):
        im = self.im.resize((self.w, self.h), Image.LANCZOS)
        if square:
            return im
        y, x = np.mgrid[0:self.h, 0:self.w]
        u, v = (x + 0.5) / self.w * 2 - 1, (y + 0.5) / self.h * 2 - 1
        away = np.abs(u) ** 2.8 + np.abs(v) ** 5
        fade = np.clip((1.0 - away) / 0.36, 0, 1)
        fade = fade * fade * (3 - 2 * fade)
        return Image.fromarray(np.clip(np.asarray(im).astype(np.float32) * fade, 0, 255).astype(np.uint8))


# ---- the scenes ------------------------------------------------------------------------------------

def boss():
    p = Cut(11)
    # a hall of pillars running back into the dark
    p.hatch([(120, 14), (392, 14), (392, 210), (120, 210)], 90, 3.2, 0.8, 120)
    for x, w, top in ((40, 30, 4), (104, 22, 14), (408, 22, 14), (472, 30, 4)):
        p.shape([(x - w / 2, top), (x + w / 2, top), (x + w / 2, 214), (x - w / 2, 214)], 1.2)
        side = [(x + (w / 2 - 7 if x < 256 else -w / 2), top), (x + (w / 2 if x < 256 else -w / 2 + 7), top),
                (x + (w / 2 if x < 256 else -w / 2 + 7), 214), (x + (w / 2 - 7 if x < 256 else -w / 2), 214)]
        p.hatch(side, 90, 1.8, 0.9, 255)
        p.shape([(x - w / 2 - 4, 206), (x + w / 2 + 4, 206), (x + w / 2 + 7, 218), (x - w / 2 - 7, 218)], 1.1)
    # the thing on the far side of it
    b = [(256, 58), (236, 60), (222, 74), (196, 84), (172, 100), (158, 130), (150, 168), (150, 204), (362, 204), (362, 168), (354, 130), (340, 100),
         (316, 84), (290, 74), (276, 60)]
    p.mass(b, 255, True, 3)
    for s in (-1, 1):
        p.limb([(256 + s * 14, 62, 5.5), (256 + s * 38, 52, 4.6), (256 + s * 50, 32, 3.2), (256 + s * 42, 12, 0.6)])
        p.limb([(256 + s * 82, 108, 17), (256 + s * 110, 140, 14), (256 + s * 104, 180, 11), (256 + s * 88, 200, 9)])
        for k in range(4):
            p.limb([(256 + s * (98 - k * 7), 198, 3), (256 + s * (99 - k * 8), 212, 0.7)], 255, 0.8)
        p.carve([(256 + s * 20, 100), (256 + s * 50, 104), (256 + s * 66, 124)], 2.2)
        p.carve([(256 + s * 10, 128), (256 + s * 32, 134), (256 + s * 46, 150)], 2.0)
        p.carve([(256 + s * 8, 152), (256 + s * 26, 158), (256 + s * 36, 172)], 1.8)
        p.shade([(256 + s * 74, 92), (256 + s * 96, 112), (256 + s * 108, 140), (256 + s * 92, 132), (256 + s * 78, 112)], 50, 3.4, 1.0)
        p.d.polygon(p.pts([(256 + s * 5, 82), (256 + s * 16, 75), (256 + s * 15, 83)]), fill=0)
    p.carve([(244, 94), (256, 90), (268, 94)], 1.6)
    p.limb([(256, 200, 1), (256, 206, 1)], 0, 0)
    # the floor, and the one who came
    p.d.polygon(p.pts([(0, 212), (512, 212), (512, 256), (0, 256)]), fill=0)
    p.pen([(20, 213), (492, 213)], 1.2, 255, False)
    for i in range(-8, 9):
        p.pen([(256 + i * 26, 214), (256 + i * 62, 256)], 0.7, 150, False)
    p.pen([(30, 226), (482, 226)], 0.7, 130, False)
    p.cloak(256, 248, 58, sword=True, shield=True)
    return p.done()


def fallen():
    p = Cut(12)
    p.ring(372, 62, 30, 1.2)
    p.hatch([(372 + math.cos(a / 20 * TAU) * 28, 62 + math.sin(a / 20 * TAU) * 28) for a in range(20)], 20, 5, 0.6, 120)
    for y, x0, x1 in ((40, 60, 200), (56, 90, 250), (78, 290, 460), (30, 400, 480)):
        p.pen([(x0, y), ((x0 + x1) / 2, y - 6), (x1, y)], 0.8, 130)
    p.hill(0, 300, 178, 26, 170, 0.9)
    p.hill(230, 512, 184, 34, 170, 0.9)
    # crosses of older roads
    for x, y, h in ((92, 176, 20), (124, 170, 15), (430, 168, 18), (460, 178, 22)):
        p.pen([(x, y), (x + 1, y - h)], 1.6, 200, False)
        p.pen([(x - h * 0.3, y - h * 0.7), (x + h * 0.32, y - h * 0.68)], 1.5, 200, False)
    q = p.hill(120, 400, 224, 40, 255, 1.6)
    p.shade([(150, 226), (256, 188), (370, 226), (256, 250)], 20, 6, 0.6)
    p.hatch([(260, 190), (392, 226), (392, 250), (260, 250)], 24, 3.8, 0.8, 190)
    for x, y in ((214, 194), (232, 188), (250, 191), (270, 187), (290, 193), (240, 198), (262, 198), (281, 200)):
        p.shape(spline([(x - 9, y), (x - 6, y - 6), (x + 3, y - 7), (x + 9, y - 1), (x + 4, y + 5), (x - 6, y + 4)]), 1.1)
    # the sword that marks it, and the helm hung on it
    p.d.polygon(p.pts([(251, 190), (253, 100), (257, 100), (259, 190)]), fill=255)
    p.carve([(255, 188), (255, 104)], 0.8, False)
    p.limb([(234, 98, 2.4), (255, 95, 3.2), (276, 98, 2.4)])
    p.limb([(255, 94, 2.2), (255, 74, 2.2)])
    p.disc(255, 69, 4.6)
    p.mass([(262, 84), (258, 100), (266, 116), (282, 117), (290, 103), (284, 86), (272, 78)], 255, True, 1.4)
    p.carve([(265, 100), (276, 98), (287, 101)], 2.2)
    p.carve([(276, 99), (277, 114)], 1.6)
    p.pen([(272, 78), (284, 66), (300, 70), (306, 82)], 2.2)
    # a cloth in the wind
    p.mass([(236, 98), (222, 104), (206, 100), (188, 108), (196, 114), (184, 122), (206, 120), (224, 118), (240, 106)], 255, True, 1)
    p.carve([(230, 106), (212, 108), (198, 113)], 1)
    p.bird(150, 72, 8); p.bird(174, 60, 6); p.bird(314, 40, 6)
    p.grass(130, 390, 222, 40, 8, 220)
    return p.done()


def descent():
    p = Cut(13)
    # the mountainside
    p.hatch([(30, 40), (150, 10), (256, 2), (362, 10), (482, 40), (500, 230), (12, 230)], 74, 5.2, 0.9, 150)
    for pts in ([(20, 230), (40, 150), (30, 90), (70, 40)], [(110, 230), (104, 170), (120, 110), (112, 60), (140, 20)],
                [(492, 230), (470, 150), (484, 96), (440, 40)], [(402, 230), (410, 168), (392, 110), (402, 56), (370, 20)]):
        p.pen(pts, 1.4)
    # the gate
    arch = [(176, 216)] + [(256 + math.cos(math.pi + i / 24 * math.pi) * 80, 110 + math.sin(math.pi + i / 24 * math.pi) * 80) for i in range(25)] + [(336, 216)]
    p.shape(arch, 1.6)
    for i in range(13):
        a = math.pi + i / 12 * math.pi
        p.line([(256 + math.cos(a) * 60, 110 + math.sin(a) * 60), (256 + math.cos(a) * 80, 110 + math.sin(a) * 80)], 1.0)
    for y in range(126, 216, 18):
        p.line([(176, y), (196, y)], 1.0); p.line([(316, y), (336, y)], 1.0)
    inner = [(196, 216)] + [(256 + math.cos(math.pi + i / 24 * math.pi) * 60, 110 + math.sin(math.pi + i / 24 * math.pi) * 60) for i in range(25)] + [(316, 216)]
    p.d.polygon(p.pts(inner), fill=255)
    p.mass([(246, 26), (256, 20), (266, 26), (268, 40), (261, 50), (251, 50), (244, 40)], 255, True, 2.4)
    p.disc(251, 36, 2.6, 0); p.disc(261, 36, 2.6, 0)
    p.carve([(252, 46), (260, 46)], 1.2, False)
    # the stairs, each lit by the torches
    for i in range(9):
        t = i / 9
        y, half = 214 - t * 82, 58 - t * 40
        p.carve([(256 - half, y), (256 + half, y)], 2.4 - t * 1.7, False)
    p.torch(210, 176, 40); p.torch(302, 176, 40)
    for x in (210, 302):
        p.disc(x, 143, 9, 0); p.flame(x, 152, 20)
        p.carve([(x, 176), (x, 154)], 2, False)
    p.d.polygon(p.pts([(0, 216), (512, 216), (512, 256), (0, 256)]), fill=0)
    p.pen([(40, 217), (472, 217)], 1.2, 255, False)
    p.ground(60, 450, 218, 34, 150, 30)
    for x, h, kw in ((196, 38, dict(staff=-1, hood=True)), (232, 42, dict(sword=True)), (278, 44, dict(shield=True)), (316, 36, dict(hood=True)), (350, 31, dict(staff=1))):
        p.cloak(x, 248, h, **kw)
    return p.done()


def gryphon(p, x, y, k, ink=255):
    """A gryphon with its rider, flying right."""
    f = lambda a, b: (x + a * k, y + b * k)
    j = lambda *q: [(x + a * k, y + b * k, r * k) for a, b, r in q]
    # the far wing
    p.mass([f(8, -6), f(2, -40), f(-16, -70), f(10, -62), f(26, -36), f(24, -8)], int(ink * 0.72), True, 1)
    # body, tail, legs
    p.limb(j((-34, 4, 4), (-52, 0, 2.6), (-66, 8, 2), (-78, 2, 1.4)), ink)
    p.mass([f(-78, 2), f(-88, -6), f(-92, 4), f(-84, 8)], ink, True, 0)
    p.limb(j((-28, 6, 9), (-44, 16, 5), (-60, 14, 2.6), (-70, 18, 2)), ink)
    p.limb(j((-24, 8, 8), (-36, 22, 5), (-52, 24, 2.6), (-60, 29, 2)), ink)
    p.limb(j((-34, 2, 11), (-10, 2, 12), (16, 0, 13), (30, -8, 9), (40, -18, 7)), ink)
    p.limb(j((16, 8, 7), (26, 20, 4), (20, 30, 2.6), (28, 34, 1.8)), ink)
    p.limb(j((22, 6, 6), (36, 16, 3.8), (32, 26, 2.4), (40, 29, 1.6)), ink)
    # head and beak
    p.mass([f(34, -26), f(42, -31), f(52, -28), f(62, -20), f(60, -13), f(54, -16), f(48, -11), f(38, -10)], ink, True, 0.6)
    p.disc(*f(48, -22), 1.6 * k, 0)
    p.limb(j((40, -28, 2.4), (32, -38, 0.6)), ink, 0)
    # the near wing, its feathers cut apart
    wing = [f(12, -4), f(-4, -30), f(-30, -58), f(-64, -78), f(-60, -62), f(-74, -58), f(-60, -46), f(-68, -36), f(-50, -30), f(-54, -18), f(-34, -16),
            f(-34, -4), f(-14, 2)]
    p.mass(wing, ink, True, 1.6)
    for a, b, c in (((-2, -14), (-26, -38), (-58, -68)), ((-4, -10), (-30, -30), (-62, -54)), ((-6, -7), (-28, -20), (-56, -36)), ((-8, -4), (-26, -11), (-44, -20))):
        p.carve([f(*a), f(*b), f(*c)], 1.3 * k)
    p.fur([f(20, -14), f(30, -20), f(36, -28)], 5 * k, 3 * k, 0.2, ink)
    # the rider
    p.limb(j((8, -12, 5), (10, -26, 5), (14, -34, 3.4)), ink, 1)
    p.disc(*f(16, -41), 4.6 * k, ink)
    p.mass([f(6, -34), f(-12, -28), f(-26, -30), f(-20, -22), f(-30, -16), f(-8, -16), f(6, -14)], ink, True, 0.8)
    p.pen([f(12, -30), f(24, -24), f(36, -20)], 2 * k, ink)


def flight():
    p = Cut(14)
    p.sun(392, 74, 22, 40, 44)
    p.ridge([(0, 214), (52, 176), (92, 200), (150, 152), (206, 204), (258, 172), (318, 210), (372, 160), (430, 206), (470, 184), (512, 212)], 256, 1.1, True, 180)
    uiplates.cloud(p, 100, 82, 110, 150); uiplates.cloud(p, 420, 130, 90, 150)
    gryphon(p, 238, 112, 1.42)
    uiplates.cloud(p, 120, 216, 170, 230); uiplates.cloud(p, 300, 232, 220, 230); uiplates.cloud(p, 440, 214, 130, 210)
    p.bird(84, 128, 8); p.bird(112, 142, 6)
    return p.done()


def horse(p, x, y, k, ink=255, rider=True):
    """A horse at the gallop with its rider; (x, y) is the ground under its middle."""
    f = lambda a, b: (x + a * k, y + b * k)
    j = lambda *q: [(x + a * k, y + b * k, r * k) for a, b, r in q]
    # legs: far ones first
    far = int(ink * 0.8)
    p.limb(j((-26, -44, 6), (-40, -28, 4), (-36, -14, 2.4), (-52, -6, 2.4)), far, 0.8)
    p.limb(j((26, -44, 6), (46, -36, 4), (56, -22, 2.4), (68, -24, 2.4)), far, 0.8)
    p.limb(j((-28, -46, 9), (-24, -26, 4.6), (-42, -16, 2.6), (-50, 0, 2.8)), ink, 1)
    p.limb(j((24, -44, 8), (40, -28, 4.4), (34, -12, 2.6), (46, -4, 2.8)), ink, 1)
    # tail
    p.mass([f(-36, -58), f(-52, -66), f(-74, -58), f(-92, -62), f(-80, -50), f(-90, -42), f(-66, -44), f(-46, -48)], ink, True, 0.8)
    # barrel, neck, head
    p.limb(j((-28, -52, 13), (-6, -50, 12), (18, -52, 13), (34, -66, 9), (46, -82, 6.4)), ink, 1)
    p.mass([f(40, -92), f(48, -93), f(58, -84), f(70, -72), f(68, -66), f(62, -66), f(54, -72), f(44, -76)], ink, True, 0)
    p.limb(j((44, -91, 2.2), (43, -100, 0.6)), ink, 0)
    p.disc(*f(54, -83), 1.1 * k, 0)
    p.fur([f(20, -66), f(32, -80), f(42, -93)], 13 * k, 4 * k, -0.9, ink)
    p.carve([f(-30, -44), f(-8, -40), f(16, -42)], 1.0 * k)
    p.carve([f(26, -62), f(34, -58), f(34, -48)], 1.0 * k)
    if rider:
        p.limb(j((2, -62, 5.4), (12, -46, 3.6), (4, -32, 3)), ink, 1)
        p.carve([f(6, -58), f(14, -46), f(7, -34)], 0.8 * k)
        p.limb(j((-2, -62, 6.4), (2, -78, 7), (6, -88, 4.4)), ink, 1)
        p.disc(*f(9, -96), 5.4 * k, ink)
        p.mass([f(0, -88), f(-18, -86), f(-40, -92), f(-58, -84), f(-46, -78), f(-56, -68), f(-30, -68), f(-8, -62)], ink, True, 0.8)
        p.carve([f(-6, -80), f(-26, -80), f(-44, -83)], 0.9 * k)
        p.pen([f(6, -80), f(18, -74), f(30, -78)], 2.4 * k, ink)
        p.pen([f(30, -78), f(58, -74)], 0.8 * k, ink)


def ride():
    p = Cut(15)
    p.sun(180, 96, 34, 48, 66)
    p.ridge([(240, 190), (300, 142), (352, 176), (404, 118), (460, 170), (512, 150)], 256, 1.0, True, 170)
    p.hill(-40, 300, 196, 24, 180, 0.9)
    p.d.polygon(p.pts(spline([(0, 214), (120, 206), (256, 212), (400, 204), (512, 212)], False) + [(512, 256), (0, 256)]), fill=0)
    p.pen([(0, 214), (120, 206), (256, 212), (400, 204), (512, 212)], 1.6)
    horse(p, 262, 212, 1.42)
    p.grass(20, 500, 220, 70, 9, 230)
    p.ground(20, 500, 222, 30, 170, 30)
    for x, y in ((166, 206), (150, 198), (176, 194), (140, 208)):
        p.ring(x, y, 7, 0.8, 170, 4)
    p.bird(330, 60, 9); p.bird(356, 74, 6); p.bird(300, 76, 5)
    return p.done()


def forge():
    p = Cut(16)
    # the hearth behind
    arch = [(56, 216)] + [(130 + math.cos(math.pi + i / 20 * math.pi) * 74, 110 + math.sin(math.pi + i / 20 * math.pi) * 74) for i in range(21)] + [(204, 216)]
    p.shape(arch, 1.6)
    inner = [(78, 200)] + [(130 + math.cos(math.pi + i / 20 * math.pi) * 52, 118 + math.sin(math.pi + i / 20 * math.pi) * 52) for i in range(21)] + [(182, 200)]
    p.d.polygon(p.pts(inner), fill=255)
    for i in range(11):
        a = math.pi + i / 10 * math.pi
        p.line([(130 + math.cos(a) * 53, 114 + math.sin(a) * 53), (130 + math.cos(a) * 74, 110 + math.sin(a) * 74)], 1.0)
    for y in (140, 160, 180, 200):
        p.line([(57, y), (78, y)], 1); p.line([(182, y), (203, y)], 1)
    for x, h in ((100, 34), (118, 56), (138, 64), (158, 42)):
        p.d.polygon(p.pts(spline([(x, 198), (x - h * .2, 198 - h * .25), (x - h * .08, 198 - h * .6), (x + h * .05, 198 - h), (x + h * .1, 198 - h * .55), (x + h * .2, 198 - h * .25)])), fill=0)
        p.flame(x, 198, h * 0.55)
    # the anvil on its block
    p.shape([(262, 236), (270, 186), (366, 186), (374, 236)], 1.5)
    p.hatch([(330, 188), (364, 188), (372, 236), (330, 236)], 90, 3, 1, 220)
    for y in (198, 216): p.pen([(268, y), (368, y)], 1, 200, False)
    p.mass([(218, 122), (256, 118), (390, 118), (390, 138), (358, 142), (340, 154), (344, 172), (364, 178), (366, 188), (270, 188), (272, 178), (292, 172), (296, 156),
            (276, 144), (244, 138)], 255, False, 2)
    p.carve([(236, 126), (262, 124), (382, 124)], 1.4, False)
    p.shade([(300, 150), (336, 150), (340, 176), (296, 176)], 70, 4, 0.8, False)
    # the blade on it, the hammer over it
    p.d.polygon(p.pts([(276, 116), (420, 104), (432, 108), (420, 113), (276, 119)]), fill=255)
    p.carve([(290, 116.5), (420, 108)], 0.7, False)
    p.limb([(330, 76, 3), (392, 40, 3.2), (440, 14, 3.6)])
    c, s = math.cos(math.radians(60)), math.sin(math.radians(60))
    head = [(-30, -13), (30, -13), (30, 13), (-30, 13)]
    p.mass([(326 + a * c - b * s, 78 + a * s + b * c) for a, b in head], 255, False, 1.6)
    p.carve([(326 + a * c - b * s, 78 + a * s + b * c) for a, b in ((-24, -8), (24, -8))], 1.2, False)
    # sparks
    for i in range(38):
        a = p.r.uniform(math.pi * 1.02, math.pi * 1.98)
        r0, ln = p.r.uniform(14, 66), p.r.uniform(3, 13)
        x, y = 340 + math.cos(a) * r0, 112 + math.sin(a) * r0 * 0.8
        p.line([(x, y), (x + math.cos(a) * ln, y + math.sin(a) * ln)], 1.1)
    p.pen([(20, 237), (492, 237)], 1.3, 255, False)
    p.ground(30, 480, 236, 22, 150, 16)
    # the tongs and pail by the wall
    p.shape([(424, 198), (468, 198), (462, 236), (430, 236)], 1.4)
    p.hatch([(446, 200), (466, 200), (461, 236), (446, 236)], 90, 3, 1, 230)
    p.pen([(424, 198), (446, 176), (468, 198)], 1.2)
    p.pen([(440, 206), (450, 160)], 2, 255, False); p.pen([(454, 206), (444, 160)], 2, 255, False)
    return p.done()


def angler():
    p = Cut(17)
    p.sun(120, 80, 24, 38, 46)
    p.hill(-60, 260, 146, 34, 180, 0.9); p.hill(200, 560, 146, 26, 180, 0.9)
    for x in range(20, 200, 15): p.pine(x, 142 - 24 * math.sin(math.pi * (x + 60) / 320), 20 + (x * 7) % 9, 190)
    p.d.polygon(p.pts([(0, 146), (512, 146), (512, 256), (0, 256)]), fill=0)
    p.pen([(10, 147), (500, 147)], 0.9, 200, False)
    for i in range(70):
        x, y = p.r.uniform(10, 500), 150 + p.r.random() ** 1.3 * 100
        ln = 8 + (y - 148) * 0.35
        p.pen([(x - ln / 2, y), (x, y - 1), (x + ln / 2, y)], 0.8, 150)
    for k in range(7):
        p.pen([(108 - k * 3, 152 + k * 8), (132 + k * 3, 152 + k * 8)], 1.3, 220, False)
    # the pier
    for x in (332, 392, 452):
        p.mass([(x - 5, 186), (x + 5, 186), (x + 5, 244), (x - 5, 244)], 255, False, 1)
        p.carve([(x - 1, 190), (x - 1, 240)], 0.8, False)
    p.shape([(300, 176), (512, 170), (512, 186), (300, 190)], 1.6)
    for x in range(318, 512, 22): p.line([(x, 176), (x + 1, 189)], 1.0)
    p.hatch([(300, 184), (512, 178), (512, 186), (300, 190)], 0, 2, 0.8, 230)
    # the one sitting at its end, feet over the water
    p.limb([(332, 168, 7), (314, 172, 5), (306, 192, 3.6), (298, 204, 3.6)])
    p.mass([(330, 118), (320, 126), (318, 148), (316, 172), (352, 175), (354, 150), (346, 126), (338, 118)], 255, True, 1.4)
    p.disc(328, 110, 8.6)
    p.mass([(308, 108), (318, 104), (322, 94), (334, 94), (340, 103), (352, 107), (340, 111), (320, 112)], 255, True, 1)
    p.carve([(336, 128), (342, 148), (342, 168)], 1.1)
    p.limb([(330, 130, 4.4), (314, 142, 3.4), (300, 136, 2.8)])
    p.pen([(318, 146), (290, 130), (206, 62)], 2.0, 255)
    p.pen([(206, 62), (200, 110), (198, 176)], 0.7, 230)
    p.disc(198, 178, 3.4); p.ring(198, 180, 12, 0.9, 220, 3.4); p.ring(198, 180, 24, 0.8, 170, 6.5)
    # the pail with the day's luck in it
    p.mass([(382, 150), (410, 150), (406, 174), (386, 174)], 255, False, 1)
    p.pen([(384, 150), (396, 136), (408, 150)], 1.2)
    p.pen([(390, 150), (386, 138), (380, 134)], 2.4); p.pen([(400, 150), (404, 138), (411, 136)], 2.4)
    # reeds
    for x in (30, 40, 48, 60, 72, 84):
        h = p.r.uniform(50, 86)
        p.pen([(x, 252), (x + 3, 252 - h * 0.6), (x + 8, 252 - h)], 1.4)
        p.limb([(x + 8, 252 - h, 2.6), (x + 9, 252 - h - 13, 2.6)], 255, 0.6)
    return p.done()


def fighter(p, x, y, k, side, ink=255, axe=False):
    """Someone mid-lunge, facing `side`; (x, y) is the ground under them."""
    f = lambda a, b: (x + side * a * k, y + b * k)
    j = lambda *q: [(x + side * a * k, y + b * k, r * k) for a, b, r in q]
    p.mass([f(-4, -66), f(-20, -58), f(-40, -44), f(-48, -26), f(-36, -30), f(-30, -20), f(-14, -34), f(-2, -44)], ink, True, 1)
    p.carve([f(-12, -54), f(-28, -44), f(-38, -32)], 0.9 * k)
    p.limb(j((-6, -36, 7), (-20, -18, 5), (-34, -2, 3.6), (-28, 0, 2.6)), ink)
    p.limb(j((2, -36, 7), (20, -26, 5.2), (22, -4, 3.6), (31, -1, 2.6)), ink)
    p.limb(j((-3, -38, 8), (0, -52, 9.4), (4, -64, 7)), ink)
    p.disc(*f(9, -75), 6.4 * k, ink, 7 * k)
    p.mass([f(1, -76), f(4, -86), f(14, -86), f(18, -76), f(10, -78)], ink, True, 0)
    p.carve([f(8, -76), f(17, -75)], 1.3 * k, False)
    p.carve([f(-8, -44), f(2, -41), f(11, -45)], 1.4 * k)
    p.carve([f(-6, -62), f(2, -54), f(12, -58)], 1.0 * k)
    p.limb(j((4, -61, 5), (20, -58, 3.8), (31, -68, 3)), ink)
    if axe:
        p.pen([f(26, -56), f(48, -98)], 2.6 * k, ink, False)
        p.mass([f(42, -92), f(56, -100), f(64, -88), f(58, -76), f(48, -84)], ink, True, 0.8)
    else:
        p.d.polygon(p.pts([f(31, -71), f(66, -99), f(69, -99), f(68, -96), f(34, -67)]), fill=ink)
        p.pen([f(28, -76), f(38, -62)], 2.4 * k, ink, False)


def duel():
    p = Cut(18)
    p.hill(-40, 280, 176, 34, 160, 0.9); p.hill(230, 560, 176, 44, 160, 0.9)
    p.rays(256, 100, 46, 130, 44, math.pi * 1.0, math.pi * 2.0, 150)
    p.d.polygon(p.pts([(0, 200), (512, 200), (512, 256), (0, 256)]), fill=0)
    p.ring(256, 226, 168, 1.0, 170, 18)
    p.banner(256, 214, 84, 34, 1)
    fighter(p, 152, 224, 1.24, 1); fighter(p, 360, 224, 1.24, -1, axe=True)
    p.ground(40, 470, 214, 34, 170, 32)
    p.grass(30, 480, 226, 44, 7, 220)
    # who came to watch
    for x, h in ((36, 26), (54, 30), (72, 25), (440, 28), (460, 31), (480, 25)):
        p.cloak(x, 202, h, ink=150, hood=x % 4 == 0)
    return p.done()


# ---- deeds.tga

def market():
    p = Cut(21)
    # the stall
    p.shape([(60, 100), (452, 100), (452, 112), (60, 112)], 1.2)
    n = 10
    for i in range(n):
        x0, x1 = 48 + i * 41.6, 48 + (i + 1) * 41.6
        t0, t1 = 82 + i * 34.8, 82 + (i + 1) * 34.8
        q = [(t0, 34), (t1, 34), (x1, 88), ((x0 + x1) / 2, 100), (x0, 88)]
        if i % 2: p.mass(q, 255, False, 0.6)
        else: p.shape(q, 1.3)
    p.pen([(80, 33), (432, 33)], 2, 255, False)
    for x in (72, 440): p.pen([(x, 96), (x, 240)], 3, 255, False)
    p.shape([(52, 186), (460, 186), (460, 198), (52, 198)], 1.5)
    p.shape([(64, 198), (448, 198), (448, 244), (64, 244)], 1.3)
    for x in range(88, 448, 24): p.pen([(x, 199), (x, 244)], 0.9, 200, False)
    p.hatch([(64, 226), (448, 226), (448, 244), (64, 244)], 0, 3.4, 0.7, 170)
    # the scales
    p.pen([(256, 184), (256, 124)], 3, 255, False); p.disc(256, 121, 4)
    p.mass([(240, 186), (246, 176), (266, 176), (272, 186)], 255, False, 0)
    p.pen([(196, 140), (256, 130), (316, 124)], 2.4)
    for x, y in ((196, 140), (316, 124)):
        p.pen([(x, y), (x - 18, y + 32)], 0.8, 230, False); p.pen([(x, y), (x + 18, y + 32)], 0.8, 230, False)
        p.mass([(x - 21, y + 31), (x + 21, y + 31), (x + 12, y + 41), (x - 12, y + 41)], 255, True, 0)
    for a, b in ((188, 168), (198, 168), (206, 169), (193, 163), (202, 163)): p.shape(spline([(a - 5, b), (a, b - 3), (a + 5, b), (a, b + 3)]), 0.8)
    p.mass([(306, 154), (310, 144), (318, 140), (326, 146), (328, 154)], 255, True, 0)
    # coins in stacks, a bale, a flask, a blade
    for x, n in ((92, 5), (112, 8), (132, 3)):
        for i in range(n):
            y = 183 - i * 5
            p.shape(spline([(x - 10, y), (x, y - 3.4), (x + 10, y), (x, y + 3.4)]), 1.1)
            p.pen([(x - 10, y), (x - 10, y + 4)], 0.9); p.pen([(x + 10, y), (x + 10, y + 4)], 0.9)
    p.mass([(362, 185), (358, 166), (372, 154), (372, 140), (382, 140), (382, 154), (396, 166), (392, 185)], 255, True, 1)
    p.carve([(366, 168), (378, 171), (390, 167)], 1.3)
    p.shape(spline([(402, 185), (400, 164), (416, 158), (434, 164), (434, 185)]), 1.5)
    p.hatch([(402, 160), (434, 160), (434, 185), (402, 185)], 45, 4, 0.8, 220)
    p.pen([(416, 158), (418, 185)], 1.6)
    for x in (150, 362):
        p.pen([(x, 100), (x, 112)], 1)
        p.mass([(x - 7, 114), (x + 7, 114), (x + 9, 130), (x, 135), (x - 9, 130)], 255, True, 1)
        p.disc(x, 124, 3, 0)
        p.rays(x, 124, 14, 24, 12, ink=140, w=0.6)
    return p.done()


def treasure():
    p = Cut(22)
    p.rays(256, 140, 60, 190, 60, math.pi * 1.02, math.pi * 1.98, 170, 1.0)
    # lid thrown back
    p.mass([(166, 126), (172, 88), (200, 64), (256, 56), (312, 64), (340, 88), (346, 126)], 255, True, 2)
    p.d.polygon(p.pts(spline([(180, 122), (188, 94), (212, 78), (256, 72), (300, 78), (324, 94), (332, 122)])), fill=0)
    p.hatch(spline([(180, 122), (188, 94), (212, 78), (256, 72), (300, 78), (324, 94), (332, 122)]), 90, 5, 0.9, 170)
    # what shines
    p.d.polygon(p.pts([(168, 150), (170, 126), (342, 126), (344, 150)]), fill=0)
    p.r.seed(5)
    for i in range(54):
        x = 256 + p.r.gauss(0, 36)
        x = max(182, min(330, x))
        y = 150 - (1 - abs(x - 256) / 84) * p.r.uniform(2, 38)
        p.shape(spline([(x - 8, y), (x, y - 4.4), (x + 8, y), (x, y + 4.4)]), 1.1)
    for x, y, r in ((222, 118, 10), (290, 122, 9)):
        q = [(x - r, y - r * .3), (x - r * .5, y - r), (x + r * .5, y - r), (x + r, y - r * .3), (x, y + r)]
        p.mass(q, 255, False, 1.6); p.carve([(x - r * .8, y - r * .3), (x + r * .8, y - r * .3)], 0.9, False)
        p.carve([(x - r * .3, y - r * .3), (x, y + r * .8), (x + r * .3, y - r * .3)], 0.8, False)
    # a crown on top of it all
    p.mass([(236, 118), (230, 92), (243, 104), (256, 84), (269, 104), (282, 92), (276, 118)], 255, False, 1.6)
    p.carve([(238, 112), (274, 112)], 1.2, False)
    for x, y in ((230, 91), (256, 83), (282, 91)): p.disc(x, y, 2.6)
    # the chest
    p.mass([(160, 148), (352, 148), (346, 224), (166, 224)], 255, False, 2)
    for y in (168, 188, 206): p.carve([(168, y), (344, y)], 1.6, False)
    for x in (190, 322):
        p.d.polygon(p.pts([(x - 8, 148), (x + 8, 148), (x + 7, 224), (x - 7, 224)]), fill=0)
        p.pen([(x - 8, 149), (x - 7, 224)], 1.4, 255, False); p.pen([(x + 8, 149), (x + 7, 224)], 1.4, 255, False)
        for y in (158, 178, 198, 216): p.disc(x, y, 2)
    p.d.polygon(p.pts([(240, 146), (272, 146), (272, 182), (256, 190), (240, 182)]), fill=0)
    p.pen([(240, 146), (272, 146), (272, 182), (256, 190), (240, 182), (240, 146)], 1.6, 255, False)
    p.disc(256, 162, 4.4); p.d.polygon(p.pts([(254, 164), (258, 164), (260, 177), (252, 177)]), fill=255)
    p.pen([(60, 226), (452, 226)], 1.2, 255, False)
    p.hatch([(120, 226), (392, 226), (420, 240), (92, 240)], 0, 3, 0.8, 200)
    for x, y in ((120, 222), (136, 224), (384, 221), (402, 224), (370, 225)):
        p.shape(spline([(x - 8, y), (x, y - 4), (x + 8, y), (x, y + 4)]), 1.1)
    for x, y in ((112, 96), (400, 88), (140, 52), (372, 46)):
        p.pen([(x - 8, y), (x + 8, y)], 1.2, 255, False); p.pen([(x, y - 11), (x, y + 11)], 1.2, 255, False)
    return p.done()


def summit():
    p = Cut(23)
    p.sun(256, 84, 40, 56, 74)
    p.ridge([(0, 200), (60, 150), (108, 184), (160, 140), (200, 180)], 256, 0.9, True, 150)
    p.ridge([(312, 180), (356, 132), (400, 178), (450, 144), (512, 196)], 256, 0.9, True, 150)
    p.ridge([(90, 256), (160, 210), (204, 178), (252, 120), (286, 158), (330, 186), (380, 226), (420, 256)], 256, 1.8)
    p.pen([(180, 240), (214, 226), (200, 208), (232, 190), (226, 172), (246, 150), (250, 126)], 1.5, 220)
    p.banner(262, 122, 66, 38, 1)
    p.cloak(246, 124, 36, sword=False)
    uiplates.cloud(p, 70, 212, 150, 230); uiplates.cloud(p, 446, 214, 150, 230); uiplates.cloud(p, 250, 246, 220, 220)
    p.bird(130, 66, 10); p.bird(156, 82, 7); p.bird(392, 58, 9)
    return p.done()


def battle():
    p = Cut(24)
    p.rays(256, 196, 90, 210, 56, math.pi * 1.05, math.pi * 1.95, 110)
    p.hill(-60, 260, 170, 30, 160, 0.9); p.hill(250, 570, 170, 30, 160, 0.9)
    p.r.seed(3)
    for side in (-1, 1):
        for row, (y, h, ink) in enumerate(((186, 28, 150), (204, 36, 200), (230, 48, 255))):
            for i in range(9 - row * 2):
                x = 256 + side * (62 + row * 6 + i * (20 + row * 8) + p.r.uniform(-3, 3))
                lean = p.r.uniform(0.02, 0.12)
                p.pen([(x + side * 6, y), (x - side * h * lean * 5, y - h * 1.75)], 1.2 + row * 0.3, ink, False)
                tx, ty = x - side * h * lean * 5, y - h * 1.75
                p.d.polygon(p.pts([(tx - 2.4 - row * .5, ty), (tx, ty - 8 - row * 2), (tx + 2.4 + row * .5, ty)]), fill=ink)
                p.cloak(x, y, h, shield=(i % 2 == 0 and row == 2), ink=ink)
        p.banner(256 + side * 120, 196, 110, 36, side)
        p.banner(256 + side * 196, 190, 92, 30, side, 210)
    fighter(p, 222, 240, 0.86, 1); fighter(p, 292, 240, 0.86, -1)
    p.rays(256, 164, 6, 22, 12, ink=255, w=1.2)
    p.ground(20, 490, 236, 30, 200, 18)
    return p.done()


def library():
    p = Cut(25)
    # what the page gives up when you read it
    p.rays(256, 130, 70, 176, 56, math.pi * 1.0, math.pi * 2.0, 120)
    p.ridge([(150, 142), (186, 100), (216, 124), (258, 66), (296, 112), (326, 92), (362, 142)], 146, 1.2)
    p.d.polygon(p.pts([(286, 134), (286, 98), (292, 98), (292, 92), (298, 92), (298, 98), (304, 98), (304, 92), (310, 92), (310, 98), (316, 98), (316, 134)]), fill=255)
    p.d.polygon(p.pts([(297, 134), (297, 122), (301, 117), (305, 122), (305, 134)]), fill=0)
    for x, h in ((166, 20), (178, 27), (192, 21), (338, 24), (350, 18), (270, 18)): p.pine(x, 142, h)
    p.pen([(256, 158), (244, 146), (268, 138), (300, 134)], 1.6)
    p.ring(196, 52, 11, 1.2); p.disc(201, 49, 9.6, 0)
    p.bird(230, 50, 7); p.bird(250, 40, 5)
    # the book
    for s in (-1, 1):
        f = lambda a, b: (256 + s * a, b)
        p.mass([f(0, 168), f(60, 146), f(150, 150), f(176, 158), f(176, 222), f(150, 214), f(60, 212), f(0, 234)], 255, False, 2)
        for k in range(3):
            o = 4 + k * 4
            p.d.polygon(p.pts(spline([f(1, 164 - k * 3), f(36, 146 - k * 3), f(84, 141 - k * 3), f(166 - k * 2, 150 - k * 3)], False)
                              + spline([f(166 - k * 2, 210 - k * 3), f(84, 200 - k * 3), f(36, 205 - k * 3), f(1, 224 - k * 3)], False)), fill=0)
            p.pen([f(1, 164 - k * 3), f(36, 146 - k * 3), f(84, 141 - k * 3), f(166 - k * 2, 150 - k * 3)], 0.9, 255)
            p.pen([f(166 - k * 2, 210 - k * 3), f(84, 200 - k * 3), f(36, 205 - k * 3), f(1, 224 - k * 3)], 0.9, 255)
            p.pen([f(166 - k * 2, 150 - k * 3), f(166 - k * 2, 210 - k * 3)], 1.0, 255, False)
        for i in range(6):
            y = 158 + i * 7.6
            end = 150 if i != 5 else 96
            p.pen([f(16, y + 4), f(46, y - 7), f(86, y - 9), f(end, y - 5)], 1.0, 190)
    p.pen([(256, 158), (256, 232)], 1.8, 255, False)
    p.mass([(268, 158), (276, 154), (277, 240), (272, 234), (267, 243)], 255, False, 1)
    # a candle on either side
    for x in (52, 460):
        p.shape([(x - 8, 176), (x + 8, 176), (x + 8, 226), (x - 8, 226)], 1.4)
        p.hatch([(x, 178), (x + 8, 178), (x + 8, 226), (x, 226)], 90, 2.4, 0.9, 230)
        p.mass([(x - 20, 226), (x + 20, 226), (x + 14, 236), (x - 14, 236)], 255, False, 1)
        p.pen([(x, 176), (x, 170)], 1.2); p.flame(x, 172, 26); p.rays(x, 158, 20, 36, 18, ink=140, w=0.6)
    return p.done()


def ship():
    p = Cut(26)
    p.sun(110, 92, 26, 40, 50)
    uiplates.cloud(p, 420, 60, 120, 160); uiplates.cloud(p, 230, 34, 90, 130)
    p.ridge([(360, 170), (400, 146), (430, 160), (470, 138), (512, 166)], 176, 0.8, True, 140)
    # masts and sails
    for x, top, w in ((216, 40, 58), (278, 20, 74), (336, 52, 50)):
        p.pen([(x, 178), (x, top - 6)], 2.2, 255, False)
        h = 178 - top
        for k, (a, b, m) in enumerate(((0.04, 0.34, 0.66), (0.38, 0.80, 1.0))):
            y0, y1, hw = top + h * a, top + h * b, w * m / 2
            q = spline([(x - hw * .86, y0), (x, y0 + 2), (x + hw * .86, y0)], False) + spline([(x + hw * .86, y0), (x + hw * 1.16, (y0 + y1) / 2), (x + hw, y1)], False) \
                + spline([(x + hw, y1), (x, y1 - 7), (x - hw, y1)], False) + spline([(x - hw, y1), (x - hw * .72, (y0 + y1) / 2), (x - hw * .86, y0)], False)
            p.shape(q, 1.4)
            p.hatch([(x + hw * .3, y0), (x + hw * 1.2, y0), (x + hw * 1.2, y1), (x + hw * .4, y1 - 4)], 84, 3, 0.9, 210)
            for t in (-0.4, 0.05): p.pen([(x + hw * t, y0 + 2), (x + hw * (t + .12), (y0 + y1) / 2), (x + hw * t, y1 - 5)], 0.7, 170)
            p.pen([(x - hw * .95, y0), (x + hw * .95, y0)], 1.8, 255, False)
        p.mass([(x, top - 8), (x + 12, top - 11), (x + 26, top - 6), (x + 14, top - 2), (x, top - 1)], 255, True, 0)
    for a, b in (((184, 176), (216, 40)), ((248, 176), (278, 22)), ((376, 178), (336, 52)), ((430, 158), (336, 54)), ((430, 158), (336, 96))): p.pen([a, b], 0.7, 200, False)
    p.pen([(384, 178), (434, 156)], 2.4, 255, False)
    # the hull
    hull = [(166, 156), (182, 158), (186, 176), (370, 178), (398, 170), (380, 204), (356, 220), (206, 220), (182, 204)]
    p.mass(hull, 255, False, 2)
    for y, a, b in ((186, 184, 384), (196, 188, 376), (207, 200, 364)): p.carve([(a, y), ((a + b) / 2, y + 3), (b, y - 1)], 1.2)
    for x in range(212, 360, 24): p.d.rectangle([x * S, 188 * S, (x + 7) * S, 194 * S], fill=0)
    p.d.polygon(p.pts([(172, 163), (179, 164), (181, 172), (174, 171)]), fill=0)
    # the sea
    for y, amp, step, ink, w in ((214, 7, 30, 255, 1.4), (226, 8, 36, 230, 1.2), (239, 9, 44, 210, 1.1)):
        q = []
        x = -20 - (y * 7) % 23
        while x < 540:
            q += [(x, y), (x + step * .45, y - amp), (x + step * .72, y - amp * .5)]
            x += step
        q = spline(q, False, 5)
        p.d.polygon(p.pts(q + [(560, 256), (-20, 256)]), fill=0)
        p.line(q, w, ink)
    for k in range(36):
        x, y = p.r.uniform(10, 500), p.r.uniform(228, 252)
        p.pen([(x, y), (x + 9, y - 2), (x + 18, y)], 0.7, 150)
    for x, y, s in ((60, 60, 8), (430, 110, 9), (452, 98, 6), (150, 134, 6), (128, 146, 5)): p.bird(x, y, s)
    return p.done()


def lode():
    p = Cut(27)
    # inside the cave: the mouth is a ring of rock
    p.d.rectangle([0, 0, W * S, H * S], fill=235)
    p.r.seed(9)
    inside = spline([(110, 232), (92, 176), (112, 110), (160, 62), (230, 40), (300, 44), (366, 76), (410, 128), (424, 190), (404, 236)])
    p.d.polygon(p.pts(inside), fill=0)
    p.line(inside + [inside[0]], 1.8)
    for i in range(46):
        a = p.r.uniform(0, TAU); r = p.r.uniform(1.12, 1.6)
        x, y = 258 + math.cos(a) * 168 * r, 140 + math.sin(a) * 104 * r
        p.carve([(x, y), (x + p.r.uniform(-14, 14), y + p.r.uniform(4, 18)), (x + p.r.uniform(-10, 22), y + p.r.uniform(18, 30))], 1.2)
    for x, h in ((172, 26), (206, 40), (250, 22), (320, 34), (352, 24)):
        t = 58 - 18 * math.sin(math.pi * (x - 140) / 240)
        p.mass([(x - 9, t), (x + 9, t), (x + 1, t + h), (x - 1, t + h)], 255, False, 0); p.carve([(x - 2, t + 2), (x - 1, t + h * .7)], 0.8, False)
    # crystals
    def gem(x, y, h, lean, w=0.2):
        tx = x + lean * h
        hw = h * w
        p.mass([(x - hw, y), (tx - hw, y - h * .8), (tx, y - h), (tx + hw, y - h * .8), (x + hw, y)], 255, False, 1.6)
        p.d.polygon(p.pts([(x - hw * .55, y - 2), (tx - hw * .6, y - h * .78), (tx - hw * .05, y - h * .78), (x - hw * .1, y - 2)]), fill=0)
    p.rays(326, 176, 40, 88, 34, math.pi * .95, math.pi * 2.05, 150)
    for a in ((300, 226, 60, -.35), (356, 226, 58, .35), (338, 228, 80, .1), (316, 230, 92, -.08), (290, 230, 34, -.5), (372, 230, 34, .5), (328, 232, 46, 0)): gem(*a)
    # the pick against the rock, a lamp and the cart
    p.limb([(180, 232, 3), (212, 142, 3)])
    p.mass([(170, 142), (190, 128), (214, 128), (238, 140), (254, 160), (234, 150), (212, 144), (190, 144)], 255, True, 1.4)
    p.mass([(134, 232), (124, 196), (178, 196), (168, 232)], 255, False, 1.6)
    p.carve([(130, 204), (172, 204)], 1.2, False)
    for x, y, r in ((136, 190, 9), (150, 186, 11), (165, 190, 9)): p.shape(spline([(x - r, y + 5), (x - r * .6, y - r * .7), (x + r * .5, y - r * .8), (x + r, y + 5)]), 1.3)
    p.disc(140, 236, 7); p.disc(162, 236, 7); p.disc(140, 236, 2.4, 0); p.disc(162, 236, 2.4, 0)
    p.pen([(250, 232), (250, 206), (262, 206), (262, 232)], 1.4, 255, False); p.disc(256, 220, 4); p.rays(256, 220, 9, 20, 12, ink=200)
    p.pen([(100, 240), (416, 240)], 1.3, 255, False)
    p.ground(110, 410, 238, 20, 180, 14)
    p.block()
    return p.done(True)


def hearthlight():
    p = Cut(28)
    # night cut out of the block, the stars left in it
    p.d.rectangle([0, 0, W * S, 160 * S], fill=225)
    p.r.seed(4)
    for i in range(52):
        x, y = p.r.uniform(16, 496), p.r.uniform(8, 120)
        r = p.r.choice((0.9, 1.1, 1.6))
        p.disc(x, y, r, 0)
        if r > 1.5: p.carve([(x - 5, y), (x + 5, y)], 0.7, False); p.carve([(x, y - 6), (x, y + 6)], 0.7, False)
    p.disc(400, 48, 22, 0); p.disc(409, 43, 19, 225)
    p.hill(-50, 250, 150, 40, 255, 1.2); p.hill(200, 560, 156, 34, 255, 1.2)
    p.d.polygon(p.pts([(0, 152), (512, 152), (512, 256), (0, 256)]), fill=0)
    # the house with its lights on
    p.shape([(176, 206), (176, 124), (330, 124), (330, 206)], 1.6)
    p.hatch([(176, 124), (250, 124), (250, 206), (176, 206)], 90, 7, 0.7, 150)
    for x in (176, 214, 252, 292, 330): p.pen([(x, 124), (x, 206)], 2.2, 255, False)
    for a, b in (((176, 164), (330, 164)), ((176, 164), (214, 124)), ((292, 164), (330, 124))): p.pen([a, b], 2, 255, False)
    p.mass([(158, 128), (196, 66), (310, 66), (348, 128)], 255, False, 2)
    for y in (80, 94, 108, 120):
        t = (y - 66) / 62
        a, b = 196 - 38 * t, 310 + 38 * t
        p.carve([(a + 5, y), (b - 5, y)], 1.0, False)
        for i in range(int((b - a) / 11)): p.carve([(a + 8 + i * 11 + (y % 3) * 2, y), (a + 8 + i * 11 + (y % 3) * 2, y + 10)], 0.7, False)
    p.mass([(282, 74), (282, 40), (302, 40), (302, 80)], 255, False, 1.6); p.carve([(284, 50), (300, 50)], 1, False); p.carve([(284, 62), (300, 62)], 1, False)
    p.carve([(292, 36), (298, 24), (288, 14), (298, 2)], 3.2)
    for x, y in ((195, 180), (311, 180), (233, 142), (272, 142)):
        p.d.rectangle([(x - 11) * S, (y - 10) * S, (x + 11) * S, (y + 10) * S], fill=0)
        p.pen([(x - 11, y - 10), (x + 11, y - 10), (x + 11, y + 10), (x - 11, y + 10), (x - 11, y - 10)], 1.5, 255, False)
        p.pen([(x, y - 10), (x, y + 10)], 1.1, 255, False); p.pen([(x - 11, y), (x + 11, y)], 1.1, 255, False)
        p.rays(x, y, 16, 24, 14, ink=130, w=0.6)
    p.mass([(238, 206), (238, 176), (252, 168), (266, 176), (266, 206)], 255, False, 0)
    p.d.polygon(p.pts([(243, 206), (243, 179), (252, 173), (261, 179), (261, 206)]), fill=0)
    p.cloak(252, 206, 24)
    # the sign, the path, the traveller coming up it
    p.pen([(366, 210), (366, 136), (398, 136)], 2.6, 255, False)
    p.mass([(374, 144), (400, 144), (400, 168), (387, 174), (374, 168)], 255, False, 1)
    p.d.polygon(p.pts([(381, 150), (391, 150), (390, 163), (382, 163)]), fill=0); p.carve([(391, 153), (396, 156), (391, 160)], 1.2)
    p.pen([(240, 208), (212, 222), (222, 238), (170, 256)], 1.5); p.pen([(266, 208), (250, 222), (274, 238), (262, 256)], 1.5)
    p.cloak(236, 250, 44, staff=1)
    p.pine(94, 214, 80); p.pine(64, 224, 96); p.pine(124, 208, 56); p.pine(432, 212, 78); p.pine(462, 222, 96)
    p.grass(30, 490, 226, 44, 7, 200)
    p.block()
    return p.done(True)


SCENE_SHEETS = {
    "tales.tga": (("boss", boss), ("fallen", fallen), ("descent", descent), ("flight", flight),
                  ("ride", ride), ("forge", forge), ("angler", angler), ("duel", duel)),
    "deeds.tga": (("market", market), ("treasure", treasure), ("summit", summit), ("battle", battle),
                  ("library", library), ("ship", ship), ("lode", lode), ("hearthlight", hearthlight)),
}


# ---- the bestiary: faces, each cut as one half and folded over ----------------------------------------

def portrait(seed):
    p = Cut(seed, 256, 256)
    return p


def framed(p):
    """The portrait's medallion: a double ring with a leaf cut at each quarter."""
    # shoulders end where the frame does
    keep = Image.new("L", p.im.size, 0)
    k = ImageDraw.Draw(keep)
    k.rectangle([0, 0, 256 * S, 170 * S], fill=255)
    k.ellipse([15 * S, 15 * S, 241 * S, 241 * S], fill=255)
    p.im = ImageChops.multiply(p.im, keep)
    p.d = ImageDraw.Draw(p.im)
    p.ring(128, 128, 121, 1.6); p.ring(128, 128, 116, 0.8, 200)
    for k in range(48):
        a = TAU * k / 48
        if k % 12:
            p.pen([(128 + math.cos(a) * 117, 128 + math.sin(a) * 117), (128 + math.cos(a) * 120.5, 128 + math.sin(a) * 120.5)], 0.9, 220, False)
        else:
            x, y = 128 + math.cos(a) * 119, 128 + math.sin(a) * 119
            p.mass([(x + math.cos(a + TAU * i / 4) * 7, y + math.sin(a + TAU * i / 4) * 7) for i in range(4)], 255, False, 1.6)
            p.disc(x, y, 1.6, 0)
    return p.done(True)


def eye(p, x, y, w, slant=0.3, pupil=True):
    p.d.polygon(p.pts(spline([(x - w, y - w * slant), (x, y - w * 0.55), (x + w, y + w * slant), (x, y + w * 0.5)])), fill=0)
    if pupil:
        p.disc(x + w * 0.1, y, w * 0.26, 255, w * 0.4)


def wolf():
    p = portrait(31)
    p.mass([(128, 78), (108, 74), (92, 80), (76, 34), (62, 62), (60, 96), (46, 118), (56, 124), (44, 146), (60, 150), (54, 172), (74, 172), (80, 194), (96, 188), (108, 212), (128, 218)], 255, True, 0)
    p.d.rectangle([110 * S, 80 * S, 132 * S, 216 * S], fill=255)
    p.carve([(78, 52), (74, 74), (86, 90)], 3)
    p.shade([(72, 60), (68, 90), (84, 92), (82, 66)], 80, 3, 1)
    eye(p, 100, 116, 11, 0.45)
    p.carve([(84, 104), (100, 102), (118, 116)], 2.4)
    p.carve([(112, 122), (108, 150), (112, 168)], 2)
    p.carve([(74, 126), (84, 150), (100, 168)], 2.6); p.carve([(66, 134), (76, 158), (90, 176)], 1.8)
    p.carve([(118, 92), (116, 108)], 1.6); p.carve([(108, 84), (104, 96)], 1.6); p.carve([(96, 86), (90, 98)], 1.6)
    p.d.polygon(p.pts([(128, 160), (112, 160), (106, 166), (114, 176), (128, 180)]), fill=0)
    p.mass([(130, 163), (116, 163), (111, 167), (118, 174), (130, 177)], 255, True, 0)
    p.carve([(128, 178), (127, 188), (112, 194), (98, 184)], 2.2)
    p.d.polygon(p.pts([(108, 192), (113, 192), (111, 205)]), fill=0)
    p.fur([(60, 96), (44, 126), (52, 152), (68, 176), (92, 196), (112, 214)], 15, 6, 0.6, 255, side=-1)
    p.mirror()
    return framed(p)


def dragon():
    p = portrait(32)
    p.limb([(92, 78, 9), (66, 52, 7), (54, 26, 4), (62, 12, 0.6)]); p.limb([(80, 104, 7), (50, 92, 5), (30, 68, 0.6)]); p.limb([(78, 124, 5.4), (52, 124, 3.4), (34, 110, 0.6)])
    p.mass([(130, 60), (110, 64), (92, 78), (78, 104), (76, 128), (88, 146), (98, 176), (106, 206), (130, 222)], 255, True, 1.5)
    p.d.rectangle([112 * S, 66 * S, 132 * S, 214 * S], fill=255)
    for k in range(4): p.carve([(66 - k * 3 - 6, 58 - k * 9), (74 - k * 4 - 6, 50 - k * 9)], 1.4)
    eye(p, 100, 116, 13, 0.5, False); p.d.polygon(p.pts([(100, 109), (103, 117), (100, 124), (97, 116)]), fill=255)
    p.carve([(80, 104), (98, 102), (120, 120)], 2.6)
    p.carve([(120, 74), (117, 96)], 1.8); p.carve([(108, 78), (104, 94)], 1.8)
    for k in range(5):
        y = 128 + k * 10
        p.carve([(128, y - 4), (118, y), (110 + k, y - 5)], 1.5)
    p.d.polygon(p.pts(spline([(112, 184), (118, 180), (122, 188), (116, 192)])), fill=0)
    p.carve([(96, 168), (102, 196), (116, 206), (128, 206)], 2)
    for x, y in ((102, 192), (110, 202), (120, 206)): p.d.polygon(p.pts([(x - 3, y), (x + 3, y + 1), (x, y + 11)]), fill=0)
    p.carve([(84, 130), (94, 144), (98, 160)], 1.8)
    for k in range(6): p.disc(86 + (k % 3) * 7, 132 + (k // 3) * 8 + (k % 3) * 3, 1.3, 0)
    p.fur([(80, 128), (90, 150), (98, 178), (108, 208)], 14, 9, 0.5, 255, side=-1)
    p.mirror()
    return framed(p)


def demon():
    p = portrait(33)
    p.limb([(92, 74, 11), (62, 66, 9), (40, 40, 5), (46, 18, 0.6)])
    p.mass([(130, 54), (104, 60), (86, 80), (80, 112), (64, 98), (68, 124), (84, 138), (92, 168), (110, 196), (130, 226)], 255, True, 1.5)
    p.d.rectangle([112 * S, 60 * S, 132 * S, 212 * S], fill=255)
    for k in range(5): p.carve([(78 - k * 8, 76 - k * 7), (82 - k * 8, 60 - k * 7)], 1.6)
    eye(p, 102, 116, 13, 0.55, False)
    p.carve([(84, 100), (104, 102), (122, 120)], 3)
    p.carve([(122, 70), (118, 92), (124, 104)], 1.8); p.carve([(106, 74), (102, 90)], 1.8)
    p.carve([(118, 128), (112, 146), (122, 150)], 2)
    p.d.polygon(p.pts(spline([(130, 162), (108, 160), (96, 152), (102, 174), (116, 184), (130, 184)])), fill=0)
    for x, y, h in ((104, 160, 14), (113, 163, 9), (121, 164, 9)): p.d.polygon(p.pts([(x - 3.6, y - 3), (x + 3.6, y - 1), (x, y + h)]), fill=255)
    for x, y, h in ((108, 178, 10), (117, 183, 8), (125, 184, 8)): p.d.polygon(p.pts([(x - 3, y + 1), (x + 3, y + 2), (x, y - h)]), fill=255)
    p.carve([(88, 128), (94, 142), (92, 154)], 1.8)
    p.carve([(120, 196), (124, 212)], 1.6)
    p.mirror()
    p.mass([(128, 74), (122, 86), (128, 98), (134, 86)], 0, True, 0)
    return framed(p)


def elemental():
    p = portrait(34)
    p.mass([(130, 30), (112, 58), (106, 34), (90, 72), (74, 56), (74, 92), (52, 90), (64, 122), (42, 134), (62, 152), (54, 178), (78, 182), (84, 206), (108, 206), (130, 226)], 255, True, 0)
    p.d.rectangle([110 * S, 70 * S, 132 * S, 206 * S], fill=255)
    p.d.polygon(p.pts(spline([(130, 72), (116, 92), (100, 88), (90, 112), (78, 128), (88, 150), (86, 172), (106, 180), (130, 200)])), fill=0)
    p.mass([(130, 84), (118, 100), (104, 100), (96, 120), (88, 132), (98, 150), (98, 166), (112, 172), (130, 188)], 255, True, 0)
    p.d.rectangle([116 * S, 96 * S, 132 * S, 172 * S], fill=255)
    p.d.polygon(p.pts([(98, 122), (122, 134), (118, 142), (102, 138)]), fill=0)
    p.d.polygon(p.pts([(130, 156), (118, 154), (106, 158), (112, 166), (122, 163), (130, 170)]), fill=0)
    p.carve([(118, 60), (112, 76)], 2); p.carve([(92, 84), (82, 96)], 2); p.carve([(66, 110), (74, 122)], 2); p.carve([(62, 166), (74, 168)], 2)
    for x, y in ((40, 104), (52, 70), (90, 40), (36, 168), (60, 200)): p.mass([(x, y - 6), (x - 4, y), (x, y + 6), (x + 4, y)], 255, True, 0)
    p.mirror()
    return framed(p)


def giant():
    p = portrait(35)
    p.mass([(130, 196), (96, 194), (66, 204), (44, 222), (52, 236), (130, 242)], 255, True, 0)
    p.mass([(130, 52), (106, 54), (86, 68), (78, 92), (76, 120), (62, 112), (60, 132), (76, 146), (80, 176), (98, 200), (130, 208)], 255, True, 2)
    p.d.rectangle([110 * S, 58 * S, 132 * S, 204 * S], fill=255)
    p.disc(63, 134, 6, 0); p.ring(61, 142, 7, 2.4)
    p.carve([(84, 104), (104, 102), (124, 112)], 5)
    p.disc(105, 115, 6.4, 0); p.disc(107, 115, 2.4)
    p.carve([(94, 126), (106, 128), (114, 124)], 1.4)
    p.carve([(122, 116), (112, 142), (120, 148), (128, 144)], 2.4)
    p.carve([(94, 166), (112, 160), (128, 164)], 3)
    p.d.polygon(p.pts([(98, 166), (107, 164), (103, 142), (98, 152)]), fill=0); p.pen([(98, 166), (98, 152), (103, 142), (107, 164)], 1.2, 255)
    p.carve([(88, 136), (86, 158), (96, 180)], 2); p.carve([(108, 184), (128, 188)], 2)
    p.carve([(122, 70), (124, 90)], 2); p.carve([(104, 72), (112, 90)], 2); p.carve([(96, 80), (100, 92)], 1.6)
    p.mirror()
    p.limb([(128, 54, 6), (126, 38, 7), (140, 24, 5), (152, 34, 0.8)])
    p.carve([(120, 48), (138, 48)], 1.6)
    p.carve([(80, 222), (128, 212), (176, 222)], 3)
    for x in range(88, 172, 12): p.d.polygon(p.pts([(x, 217), (x + 7, 217), (x + 3, 228)]), fill=0)
    return framed(p)


def undead():
    p = portrait(36)
    p.mass([(130, 42), (98, 46), (72, 66), (62, 98), (68, 126), (78, 138), (80, 158), (94, 164), (98, 178), (130, 180)], 255, True, 0)
    p.d.rectangle([104 * S, 48 * S, 132 * S, 178 * S], fill=255)
    p.d.polygon(p.pts(spline([(84, 112), (100, 104), (116, 112), (118, 130), (104, 140), (88, 134)])), fill=0)
    p.disc(102, 124, 3.4)
    p.d.polygon(p.pts([(130, 138), (124, 138), (117, 156), (124, 158), (130, 152)]), fill=0)
    for x in (102, 111, 120, 129): p.carve([(x, 164), (x, 180)], 2, False)
    p.carve([(94, 164), (110, 166), (130, 166)], 2)
    p.mass([(130, 188), (100, 186), (92, 176), (86, 180), (92, 204), (108, 218), (130, 220)], 255, True, 1.4)
    p.d.rectangle([112 * S, 188 * S, 132 * S, 216 * S], fill=255)
    for x in (106, 115, 124): p.carve([(x, 186), (x, 197)], 2, False)
    p.carve([(74, 128), (84, 146), (90, 160)], 2)
    p.shade([(70, 76), (66, 104), (76, 118), (84, 84)], 60, 3.4, 1)
    p.mirror()
    p.carve([(142, 44), (136, 60), (146, 70), (140, 86), (146, 94)], 1.8, False)
    p.carve([(146, 70), (158, 76)], 1.4, False)
    return framed(p)


def outlaw():
    p = portrait(37)
    p.mass([(130, 34), (98, 44), (74, 76), (66, 118), (74, 160), (52, 182), (34, 212), (44, 236), (130, 244)], 255, True, 0)
    p.d.polygon(p.pts(spline([(130, 68), (106, 76), (94, 100), (92, 128), (98, 152), (130, 168)])), fill=0)
    p.d.rectangle([110 * S, 78 * S, 132 * S, 156 * S], fill=0)
    p.mass([(130, 72), (108, 80), (98, 102), (96, 112), (130, 116)], 255, True, 0); p.d.rectangle([112 * S, 78 * S, 132 * S, 113 * S], fill=255)
    p.d.polygon(p.pts([(100, 112), (124, 116), (124, 124), (106, 124)]), fill=255); p.disc(113, 118.6, 3.4, 0); p.disc(113, 119, 1.4)
    p.mass([(130, 134), (112, 130), (94, 126), (98, 154), (112, 176), (130, 188)], 255, True, 1.6); p.d.rectangle([112 * S, 135 * S, 132 * S, 180 * S], fill=255)
    p.carve([(102, 138), (116, 148), (128, 148)], 1.8); p.carve([(104, 152), (118, 162), (128, 163)], 1.8)
    p.carve([(118, 42), (96, 56), (82, 86), (78, 124), (86, 160)], 2.2)
    p.carve([(84, 172), (64, 194), (54, 224)], 2.2); p.carve([(98, 178), (88, 202), (84, 232)], 2.2)
    p.mirror()
    # the blades over the shoulders
    for s in (-1, 1):
        f = lambda a, b: (128 + s * a, b)
        p.mass([f(66, 168), f(94, 92), f(100, 72), f(102, 94), f(76, 172)], 255, False, 1.6); p.carve([f(74, 160), f(98, 86)], 1.0, False)
        p.pen([f(58, 164), f(86, 176)], 4, 255, False)
    return framed(p)


def machine():
    p = portrait(38)
    p.mass([(130, 70), (84, 70), (72, 84), (72, 154), (84, 166), (130, 166)], 255, False, 0)
    p.d.polygon(p.pts([(130, 80), (88, 80), (82, 88), (82, 128), (130, 128)]), fill=0)
    p.disc(108, 104, 15); p.disc(108, 104, 11, 0); p.disc(108, 104, 6.4); p.disc(105, 101, 2, 0)
    for y in (140, 148, 156): p.carve([(92, y), (130, y)], 3, False)
    for x in (100, 114): p.carve([(x, 138), (x, 158)], 1.4, False)
    for x, y in ((78, 90), (78, 150), (88, 160)): p.disc(x, y, 2, 0)
    # a gear for an ear
    for k in range(12):
        a = TAU * k / 12
        p.limb([(50 + math.cos(a) * 15, 118 + math.sin(a) * 15, 3.4), (50 + math.cos(a) * 21, 118 + math.sin(a) * 21, 2.8)], 255, 0)
    p.disc(50, 118, 17); p.disc(50, 118, 9, 0); p.disc(50, 118, 4)
    p.pen([(58, 118), (74, 118)], 5, 255, False)
    p.mass([(130, 172), (96, 172), (86, 182), (58, 194), (50, 222), (72, 236), (130, 240)], 255, False, 0)
    for x, y in ((66, 204), (64, 220), (84, 196)): p.disc(x, y, 2.6, 0)
    p.carve([(96, 184), (92, 236)], 1.6, False)
    p.mirror()
    p.disc(128, 210, 18, 0); p.ring(128, 210, 18, 2); p.pen([(128, 210), (138, 198)], 2, 255, False); p.disc(128, 210, 3)
    for k in range(9): a = math.pi + math.pi * k / 8; p.pen([(128 + math.cos(a) * 13, 210 + math.sin(a) * 13), (128 + math.cos(a) * 16, 210 + math.sin(a) * 16)], 1.2, 255, False)
    p.mass([(108, 70), (112, 44), (144, 44), (148, 70)], 255, False, 1.6); p.carve([(112, 54), (144, 54)], 1.6, False)
    for x, y, r in ((130, 34, 6), (140, 24, 8), (126, 16, 5)): p.ring(x, y, r, 1.4)
    return framed(p)


def murloc():
    p = portrait(39)
    p.mass([(130, 36), (118, 22), (112, 46), (98, 34), (98, 58), (82, 54), (86, 74), (130, 80)], 255, True, 0)
    p.mass([(96, 146), (62, 128), (38, 104), (44, 134), (28, 146), (46, 158), (36, 180), (62, 176), (92, 172)], 255, True, 0)
    for a in (((88, 152), (62, 142), (44, 122)), ((88, 158), (60, 156), (40, 150)), ((88, 164), (62, 168), (46, 172))): p.carve(list(a), 1.6)
    p.mass([(130, 66), (100, 72), (80, 98), (74, 132), (76, 168), (92, 200), (130, 212)], 255, True, 1.4)
    p.d.rectangle([104 * S, 72 * S, 132 * S, 206 * S], fill=255)
    p.disc(92, 98, 25, 0); p.disc(92, 98, 22); p.disc(92, 98, 19, 0); p.disc(95, 100, 10); p.disc(91, 95, 3.4, 0)
    p.d.polygon(p.pts(spline([(130, 142), (104, 146), (82, 160), (90, 182), (108, 192), (130, 194)])), fill=0)
    p.d.rectangle([110 * S, 145 * S, 132 * S, 192 * S], fill=0)
    for k in range(6): x = 88 + k * 8; p.d.polygon(p.pts([(x - 4, 158 - k * 2.6), (x + 4, 156 - k * 2.6), (x, 172 - k * 2)]), fill=255)
    for k in range(5): x = 94 + k * 8.4; p.d.polygon(p.pts([(x - 4, 186 + min(k, 2) * 3), (x + 4, 188 + min(k, 2) * 3), (x, 174 + k)]), fill=255)
    p.carve([(122, 126), (118, 132)], 2.4)
    for x, y, r in ((112, 84, 2.4), (122, 94, 1.8), (120, 78, 1.6), (118, 108, 2)): p.disc(x, y, r, 0)
    p.carve([(96, 202), (112, 208), (128, 208)], 1.6)
    p.mirror()
    for x, y in ((106, 48), (128, 40), (150, 48)): p.carve([(x, y), (128 + (x - 128) * .8, 64)], 1.6)
    return framed(p)


def kobold():
    p = portrait(40)
    p.mass([(92, 112), (66, 84), (38, 72), (28, 96), (42, 124), (70, 140), (92, 142)], 255, True, 0)
    p.d.polygon(p.pts(spline([(80, 114), (62, 94), (44, 86), (42, 102), (56, 120), (76, 130)])), fill=0)
    p.shade([(80, 114), (62, 94), (44, 86), (42, 102), (56, 120), (76, 130)], 40, 3, 1); p.hatch(spline([(80, 114), (62, 94), (44, 86), (42, 102), (56, 120), (76, 130)]), 35, 4, 1, 255)
    p.mass([(130, 82), (104, 86), (86, 104), (80, 130), (92, 152), (106, 164), (112, 196), (130, 206)], 255, True, 1.6)
    p.d.rectangle([110 * S, 86 * S, 132 * S, 200 * S], fill=255)
    p.disc(104, 122, 9.4, 0); p.disc(107, 122, 4.6); p.disc(105, 120, 1.4, 0)
    p.carve([(90, 110), (104, 108), (118, 114)], 2.4)
    p.carve([(120, 128), (116, 156), (118, 176)], 1.8)
    p.d.polygon(p.pts(spline([(130, 168), (116, 170), (114, 178), (130, 184)])), fill=0); p.mass([(130, 170), (119, 172), (118, 177), (130, 181)], 255, True, 0)
    p.d.polygon(p.pts([(130, 188), (120, 188), (121, 201), (130, 201)]), fill=0); p.pen([(120, 188), (121, 201), (128, 201)], 1.4, 255, False)
    for k in range(3): p.pen([(112, 176 + k * 3), (88, 170 + k * 8), (70, 172 + k * 10)], 1.1, 255)
    p.fur([(82, 134), (92, 154), (108, 168)], 9, 5, 0.6, 255, side=-1)
    p.mass([(130, 212), (104, 206), (78, 218), (66, 240), (130, 244)], 255, True, 0)
    p.mirror()
    # you no take it
    p.mass([(116, 88), (118, 54), (138, 54), (140, 88)], 255, False, 1.6)
    p.d.polygon(p.pts([(120, 84), (121, 57), (130, 57), (130, 84)]), fill=0)
    p.mass([(104, 92), (112, 82), (144, 82), (152, 92), (128, 98)], 255, True, 1); p.carve([(112, 89), (144, 89)], 1.4)
    p.pen([(128, 54), (128, 48)], 1.4); p.flame(128, 50, 24); p.rays(128, 38, 18, 32, 16, ink=220)
    return framed(p)


def gnoll():
    p = portrait(41)
    p.mass([(130, 40), (116, 24), (112, 48), (100, 34), (98, 60), (130, 80)], 255, True, 0)
    p.mass([(130, 60), (106, 64), (88, 78), (62, 46), (52, 76), (62, 104), (78, 116), (80, 142), (94, 160), (100, 194), (116, 212), (130, 214)], 255, True, 1)
    p.d.rectangle([108 * S, 66 * S, 132 * S, 208 * S], fill=255)
    p.shade([(66, 60), (60, 80), (72, 102), (82, 88)], 50, 3, 1.2)
    eye(p, 101, 112, 11, 0.4)
    p.carve([(84, 100), (102, 98), (120, 112)], 2.6)
    p.d.polygon(p.pts(spline([(130, 142), (112, 144), (110, 154), (120, 160), (130, 160)])), fill=0); p.mass([(130, 145), (115, 147), (114, 153), (122, 157), (130, 157)], 255, True, 0)
    p.d.polygon(p.pts(spline([(130, 170), (110, 168), (96, 160), (106, 186), (118, 198), (130, 200)])), fill=0)
    for x, y, h in ((104, 166, 15), (113, 169, 9), (121, 170, 9)): p.d.polygon(p.pts([(x - 3.4, y - 3), (x + 3.4, y), (x + .5, y + h)]), fill=255)
    for x, y, h in ((112, 192, 9), (121, 198, 9)): p.d.polygon(p.pts([(x - 3, y + 1), (x + 3, y + 1), (x, y - h)]), fill=255)
    for x, y, r in ((90, 128, 3), (98, 136, 3.4), (88, 140, 2.4), (106, 82, 3.2), (118, 90, 2.6), (96, 88, 2.4), (100, 148, 2.4)): p.disc(x, y, r, 0)
    p.fur([(80, 122), (84, 146), (96, 166), (102, 196), (118, 214)], 13, 6, 0.6, 255, side=-1)
    p.ring(56, 96, 6, 2.2)
    p.mirror()
    for x in (112, 128, 144): p.carve([(x, 42), (128 + (x - 128) * .7, 62)], 1.6)
    return framed(p)


def spider():
    p = portrait(42)
    for q in ([(108, 120, 5), (76, 78, 4.4), (56, 60, 3.6), (30, 104, 0.8)], [(104, 132, 5), (64, 112, 4.4), (42, 112, 3.4), (26, 158, 0.8)],
              [(104, 146, 5), (70, 150, 4.4), (50, 160, 3.4), (44, 206, 0.8)], [(110, 154, 5), (88, 178, 4), (76, 194, 3.2), (84, 230, 0.8)]):
        p.limb(q)
        p.fur([(x, y) for x, y, _ in q], 6, 7, 0.4, 255, side=-1)
    p.mass([(130, 26), (102, 34), (86, 60), (90, 90), (108, 110), (130, 116)], 255, True, 1.6); p.d.rectangle([106 * S, 32 * S, 132 * S, 112 * S], fill=255)
    p.mass([(130, 112), (108, 116), (98, 136), (104, 158), (118, 168), (130, 168)], 255, True, 2); p.d.rectangle([110 * S, 118 * S, 132 * S, 166 * S], fill=255)
    for x, y, r in ((118, 142, 5.4), (107, 136, 3.4), (110, 148, 2.6), (122, 130, 2.8)): p.disc(x, y, r, 0); p.disc(x, y, r * .35)
    p.limb([(120, 162, 5), (114, 178, 4), (122, 194, 0.8)])
    p.carve([(98, 58), (112, 46), (128, 44)], 2); p.carve([(100, 74), (114, 64), (128, 62)], 2)
    p.mirror()
    p.d.polygon(p.pts([(128, 74), (118, 84), (128, 94), (138, 84)]), fill=0); p.d.polygon(p.pts([(128, 94), (118, 104), (138, 104)]), fill=0)
    return framed(p)


def boar():
    p = portrait(43)
    p.mass([(130, 54), (108, 58), (92, 72), (66, 52), (54, 74), (66, 98), (74, 104), (68, 136), (76, 170), (98, 200), (130, 212)], 255, True, 0)
    p.d.rectangle([106 * S, 60 * S, 132 * S, 208 * S], fill=255)
    p.shade([(70, 64), (62, 76), (72, 94), (84, 82)], 40, 3, 1.2)
    p.fur([(70, 104), (66, 136), (74, 170), (96, 200)], 13, 5, 0.5, 255, side=-1)
    p.fur([(94, 70), (110, 56), (130, 52)], 14, 5, 0.1, 255)
    eye(p, 98, 112, 9, 0.45)
    p.carve([(82, 100), (98, 98), (114, 112)], 2.6)
    p.carve([(110, 118), (106, 142)], 2)
    p.d.polygon(p.pts(spline([(130, 142), (108, 146), (100, 164), (108, 182), (130, 188)])), fill=0); p.d.rectangle([112 * S, 145 * S, 132 * S, 186 * S], fill=0)
    p.mass([(130, 147), (111, 150), (105, 164), (111, 178), (130, 183)], 255, True, 0); p.d.rectangle([114 * S, 149 * S, 132 * S, 181 * S], fill=255)
    p.disc(118, 164, 5, 0, 7)
    p.carve([(96, 178), (112, 194), (128, 197)], 2.2)
    q = [(100, 186), (88, 184), (74, 166), (72, 142), (80, 160), (92, 170), (106, 174)]
    p.mass(q, 0, True, 0); p.line(spline(q) + [q[0]], 1.4, 255)
    for k in range(5): p.carve([(118 - k * 5, 74 + k * 5), (114 - k * 5, 90 + k * 4)], 1.5)
    p.mirror()
    return framed(p)


def bird_of_prey():
    p = portrait(44)
    p.mass([(130, 46), (106, 48), (84, 60), (72, 40), (70, 74), (60, 104), (56, 140), (50, 190), (66, 236), (130, 246)], 255, True, 0)
    p.d.rectangle([100 * S, 52 * S, 132 * S, 244 * S], fill=255)
    p.disc(98, 100, 25, 0); p.disc(98, 100, 21.5); p.disc(98, 100, 17, 0); p.disc(100, 100, 10); p.disc(96, 96, 3, 0)
    p.carve([(74, 78), (98, 74), (126, 96)], 4)
    for k in range(9): a = TAU * k / 9 + .3; p.carve([(98 + math.cos(a) * 27, 100 + math.sin(a) * 27), (98 + math.cos(a) * 34, 100 + math.sin(a) * 34)], 1.5, False)
    for r in range(6):
        for c in range(6):
            x, y = 70 + c * 13 + (r % 2) * 6, 152 + r * 15
            if x < 134: p.carve([(x - 5, y - 4), (x, y + 3), (x + 5, y - 4)], 1.8)
    p.mirror()
    p.mass([(128, 94), (114, 106), (118, 124), (128, 142), (138, 124), (142, 106)], 0, True, 0); p.mass([(128, 98), (118, 107), (121, 122), (128, 136), (135, 122), (138, 107)], 255, True, 0)
    p.carve([(128, 104), (128, 128)], 1.2); p.disc(123.5, 110, 1.4, 0); p.disc(132.5, 110, 1.4, 0)
    return framed(p)


def bear():
    p = portrait(45)
    p.disc(76, 70, 20); p.disc(76, 70, 11, 0); p.hatch([(64, 58), (88, 58), (88, 82), (64, 82)], 45, 3.4, 1, 255)
    p.mass([(130, 58), (100, 62), (78, 82), (64, 112), (58, 144), (70, 176), (94, 202), (130, 214)], 255, True, 0); p.d.rectangle([100 * S, 64 * S, 132 * S, 208 * S], fill=255)
    p.fur([(66, 104), (56, 142), (70, 178), (96, 204), (128, 216)], 13, 5.5, 0.5, 255, side=-1)
    eye(p, 98, 118, 8.6, 0.25)
    p.carve([(82, 106), (98, 102), (114, 112)], 2.6)
    p.d.polygon(p.pts(spline([(130, 132), (110, 136), (96, 154), (100, 178), (114, 190), (130, 192)])), fill=0); p.d.rectangle([110 * S, 136 * S, 132 * S, 190 * S], fill=0)
    p.mass([(130, 138), (112, 140), (109, 150), (120, 160), (130, 162)], 255, True, 0); p.d.rectangle([116 * S, 139 * S, 132 * S, 160 * S], fill=255)
    p.carve([(114, 146), (120, 144)], 1.8)
    p.pen([(130, 162), (128, 172), (114, 180), (102, 170)], 2.4)
    p.hatch([(98, 156), (110, 150), (112, 170), (102, 176)], 60, 3.4, 0.9, 255)
    for k in range(5): p.carve([(124 - k * 8, 76 + k * k * .7), (122 - k * 8, 92 + k * k * .7)], 1.7)
    p.carve([(74, 132), (80, 156), (92, 174)], 2); p.carve([(66, 142), (72, 164), (82, 180)], 1.8)
    p.mirror()
    return framed(p)


def ooze():
    p = portrait(46)
    p.mass([(130, 52), (108, 54), (92, 70), (84, 98), (74, 130), (54, 158), (38, 188), (50, 208), (130, 214)], 255, True, 0); p.d.rectangle([100 * S, 58 * S, 132 * S, 212 * S], fill=255)
    p.carve([(102, 66), (92, 92), (84, 126)], 4); p.disc(82, 140, 3, 0)
    p.disc(108, 116, 13, 0); p.disc(111, 117, 6.4); p.disc(109, 114, 2, 0)
    p.d.polygon(p.pts(spline([(130, 148), (106, 146), (92, 150), (104, 172), (130, 182)])), fill=0); p.d.rectangle([116 * S, 149 * S, 132 * S, 178 * S], fill=0)
    p.limb([(112, 144, 4), (112, 170, 2.6), (112, 184, 0.8)], 255, 0)
    for x, y, r in ((70, 176, 6), (84, 196, 4), (58, 192, 3.6), (100, 196, 3)): p.disc(x, y, r, 0); p.disc(x, y, r - 1.6); p.disc(x - r * .3, y - r * .3, r * .24, 0)
    p.pen([(30, 214), (128, 220)], 1.6)
    p.mass([(40, 218), (60, 214), (84, 220), (64, 226)], 255, True, 0)
    p.mirror()
    p.carve([(140, 92), (150, 88)], 0.1)
    for x, y, r in ((74, 60, 5), (62, 82, 3.4), (182, 54, 6), (196, 84, 4)): p.ring(x, y, r, 1.6)
    # what it had for dinner
    p.d.polygon(p.pts([(140, 208), (143, 208), (150, 190), (147, 189)]), fill=0)
    return framed(p)


BEASTS = (("beast", wolf), ("dragonkin", dragon), ("demon", demon), ("elemental", elemental), ("giant", giant), ("undead", undead),
          ("humanoid", outlaw), ("mechanical", machine), ("murloc", murloc), ("kobold", kobold), ("gnoll", gnoll), ("spider", spider),
          ("boar", boar), ("bird", bird_of_prey), ("bear", bear), ("ooze", ooze))


# ---- crests: a shield for each class, then an emblem for each part of the book --------------------------

def shield(p):
    q = spline([(128, 26), (160, 34), (206, 30)], False) + spline([(206, 30), (208, 100), (190, 160), (128, 216)], False) \
        + spline([(128, 216), (66, 160), (48, 100), (50, 30)], False) + spline([(50, 30), (96, 34), (128, 26)], False)
    p.mass(q, 255, False, 0)
    c = lambda k: [(128 + (x - 128) * k, 112 + (y - 112) * k) for x, y in q]
    p.line(c(0.93) + [c(0.93)[0]], 1.6, 0)
    p.line(c(0.885) + [c(0.885)[0]], 0.8, 0)


def scroll(p):
    """The ribbon under a crest."""
    for s in (-1, 1):
        f = lambda a, b: (128 + s * a, b)
        p.mass([f(66, 206), f(104, 196), f(94, 210), f(108, 224), f(66, 232)], 255, False, 2)
    p.shape(spline([(56, 204), (92, 214), (128, 217), (164, 214), (200, 204)], False) + spline([(200, 230), (164, 240), (128, 243), (92, 240), (56, 230)], False), 1.8)
    p.pen([(66, 212), (128, 222), (190, 212)], 0.8, 200); p.pen([(66, 227), (128, 237), (190, 227)], 0.8, 200)
    for k in range(-3, 4): p.mass([(128 + k * 14, 225 - abs(k) * 1.4), (132 + k * 14, 229 - abs(k) * 1.4), (128 + k * 14, 233 - abs(k) * 1.4), (124 + k * 14, 229 - abs(k) * 1.4)], 255, False, 0)


def light(p, q, smooth=False):
    p.d.polygon(p.pts(spline(q) if smooth else q), fill=0)


def lit_limb(p, joints):
    p.limb(joints, 0, 0)


def blade(p, x0, y0, x1, y1, w=6):
    """A sword from the pommel to the point, in paper."""
    d = math.hypot(x1 - x0, y1 - y0); ux, uy = (x1 - x0) / d, (y1 - y0) / d; nx, ny = -uy, ux
    at = lambda t, o: (x0 + ux * d * t + nx * o, y0 + uy * d * t + ny * o)
    p.line([at(0, 0), at(1.0, 0)], w * 1.0 + 4, 255)
    light(p, [at(.24, -w / 2), at(.24, w / 2), at(.9, w / 2 * .8), at(1, 0), at(.9, -w / 2 * .8)])
    p.line([at(.28, 0), at(.88, 0)], 0.9, 255)
    p.line([at(.2, -w * 2.6), at(.2, w * 2.6)], w * .62, 0); p.line([at(.02, 0), at(.2, 0)], w * .55, 0); p.disc(*at(0, 0), w * .55, 0)


def c_warrior():
    p = Cut(51, 256, 256); shield(p)
    blade(p, 176, 166, 84, 52, 9); blade(p, 80, 166, 172, 52, 9)
    p.disc(128, 112, 22); p.ring(128, 112, 20, 2.4, 0); p.ring(128, 112, 14, 1.2, 0); p.disc(128, 112, 6, 0)
    for k in range(8): a = TAU * k / 8; p.disc(128 + math.cos(a) * 17, 112 + math.sin(a) * 17, 1.2, 0)
    scroll(p); return p.done(True)


def c_paladin():
    p = Cut(52, 256, 256); shield(p)
    p.rays(128, 88, 26, 58, 32, ink=0, w=1.6)
    light(p, [(123, 82), (133, 82), (133, 182), (123, 182)]); p.disc(128, 184, 7, 0)
    for y in (132, 142, 152, 162): p.line([(122, y), (134, y + 5)], 1.6, 255)
    p.mass([(94, 66), (162, 66), (166, 74), (166, 100), (162, 108), (94, 108), (90, 100), (90, 74)], 255, False, 0)
    light(p, [(96, 68), (160, 68), (164, 75), (164, 99), (160, 106), (96, 106), (92, 99), (92, 75)])
    p.line([(108, 68), (108, 106)], 1.6, 255); p.line([(148, 68), (148, 106)], 1.6, 255)
    p.mass([(128, 74), (134, 87), (128, 100), (122, 87)], 255, False, 0); p.pen([(114, 87), (142, 87)], 2, 255, False)
    scroll(p); return p.done(True)


def c_hunter():
    p = Cut(53, 256, 256); shield(p)
    b = spline([(150, 44), (112, 60), (88, 92), (92, 112), (88, 132), (112, 164), (150, 180)], False)
    p.line(b, 7, 0); p.line([(150, 44), (150, 180)], 1.3, 0)
    p.line([(82, 104), (82, 120)], 9, 0)
    p.line([(64, 112), (178, 112)], 9, 255); p.line([(72, 112), (178, 112)], 3.2, 0)
    light(p, [(54, 112), (76, 103), (71, 112), (76, 121)])
    for x in (164, 172, 180): p.line([(x, 112), (x + 9, 102)], 2.4, 0); p.line([(x, 112), (x + 9, 122)], 2.4, 0)
    # a paw above, a paw below
    for y, k in ((64, .62), (160, .62)):
        light(p, [(178 - 11 * k, y + 8 * k), (178, y - 4 * k), (178 + 11 * k, y + 8 * k), (178 + 6 * k, y + 14 * k), (178 - 6 * k, y + 14 * k)], True)
        for a, h in ((-14, -2), (-5, -11), (5, -11), (14, -2)): p.disc(178 + a * k, y + h * k, 4 * k, 0, 5 * k)
    scroll(p); return p.done(True)


def c_rogue():
    p = Cut(54, 256, 256); shield(p)
    blade(p, 92, 58, 112, 176, 8); blade(p, 164, 58, 144, 176, 8)
    p.mass([(128, 64), (150, 70), (164, 92), (158, 122), (128, 146), (98, 122), (92, 92), (106, 70)], 255, True, 0)
    light(p, [(128, 70), (147, 75), (159, 94), (153, 118), (128, 138), (103, 118), (97, 94), (109, 75)], True)
    for s in (-1, 1): p.mass([(128 + s * 6, 98), (128 + s * 16, 92), (128 + s * 27, 95), (128 + s * 18, 104)], 255, True, 0)
    p.mass([(104, 112), (128, 118), (152, 112), (150, 121), (128, 137), (106, 121)], 255, False, 0)
    p.line([(108, 119), (128, 125), (148, 119)], 1, 0)
    scroll(p); return p.done(True)


def c_priest():
    p = Cut(55, 256, 256); shield(p)
    p.rays(128, 78, 20, 48, 28, math.pi * .98, math.pi * 2.02, ink=0, w=1.6)
    p.mass([(116, 100), (140, 100), (140, 60), (116, 60)], 255, False, 0)
    light(p, [(119, 122), (137, 122), (137, 80), (119, 80)]); p.flame(128, 80, 28, 0); p.pen([(128, 78), (128, 66)], 1.4, 255)
    for s in (-1, 1):
        f = lambda a, b: (128 + s * a, b)
        light(p, [f(2, 128), f(30, 116), f(54, 121), f(50, 160), f(30, 160), f(2, 172)])
        for k in range(4): p.pen([f(10, 134 + k * 8), f(30, 125 + k * 8.4), f(46, 128 + k * 7.6)], 1.4, 255)
        p.line([f(52, 166), f(28, 166), f(3, 178)], 1.8, 0)
    scroll(p); return p.done(True)


def c_shaman():
    p = Cut(56, 256, 256); shield(p)
    light(p, [(108, 178), (108, 64), (148, 64), (148, 178)])
    light(p, [(108, 68), (72, 50), (66, 66), (78, 84), (108, 92)], True); light(p, [(148, 68), (184, 50), (190, 66), (178, 84), (148, 92)], True)
    for s in (-1, 1): p.line([(128 + s * 24, 78), (128 + s * 54, 62)], 1.6, 255); p.line([(128 + s * 24, 86), (128 + s * 46, 78)], 1.6, 255)
    p.line([(108, 102), (148, 102)], 2.4, 255); p.line([(108, 140), (148, 140)], 2.4, 255)
    for s in (-1, 1):
        p.disc(128 + s * 9, 80, 4.6); p.disc(128 + s * 9, 118, 3.8)
    p.mass([(122, 86), (134, 86), (128, 96)], 255, False, 0); p.mass([(114, 128), (142, 128), (136, 135), (120, 135)], 255, False, 0)
    for x in (119, 128, 137): light(p, [(x - 2, 128), (x + 2, 128), (x, 133)])
    p.pen([(116, 152), (128, 166), (140, 152)], 2.6, 255, False); p.pen([(116, 162), (128, 176), (140, 162)], 2.6, 255, False)
    for s in (-1, 1): light(p, [(128 + s * 46, 100), (128 + s * 32, 126), (128 + s * 41, 126), (128 + s * 31, 152), (128 + s * 56, 118), (128 + s * 46, 118), (128 + s * 55, 100)])
    scroll(p); return p.done(True)


def star(x, y, r, n=5, inner=.42, turn=-math.pi / 2):
    return [(x + math.cos(turn + math.pi * k / n) * (r if k % 2 == 0 else r * inner), y + math.sin(turn + math.pi * k / n) * (r if k % 2 == 0 else r * inner)) for k in range(2 * n)]


def c_mage():
    p = Cut(57, 256, 256); shield(p)
    p.ring(128, 84, 36, 1.6, 0); p.ring(128, 84, 31, 0.8, 0)
    p.line([(128, 60), (128, 186)], 12, 255); p.line([(128, 98), (128, 186)], 5, 0)
    light(p, star(128, 84, 26, 8, .4)); p.disc(128, 84, 6.4); p.disc(126, 82, 2, 0)
    for s in (-1, 1): p.pen([(128 + s * 3, 116), (128 + s * 18, 108), (128 + s * 22, 122)], 3, 0)
    for x, y, r in ((78, 128, 9), (178, 128, 9), (90, 156, 6), (166, 156, 6), (74, 62, 5.4), (182, 62, 5.4), (100, 134, 3.6), (156, 134, 3.6)): light(p, star(x, y, r, 4, .3))
    scroll(p); return p.done(True)


def c_warlock():
    p = Cut(58, 256, 256); shield(p)
    for s in (-1, 1): lit_limb(p, [(128 + s * 20, 86, 9), (128 + s * 46, 82, 7), (128 + s * 60, 62, 4.6), (128 + s * 50, 42, 0.6)])
    light(p, [(128, 66), (152, 70), (164, 92), (158, 114), (147, 122), (145, 140), (111, 140), (109, 122), (98, 114), (92, 92), (104, 70)], True)
    for s in (-1, 1): p.mass([(128 + s * 6, 104), (128 + s * 14, 93), (128 + s * 27, 92), (128 + s * 22, 107)], 255, True, 0)
    p.mass([(128, 108), (133, 119), (123, 119)], 255, False, 0)
    for x in (118, 125, 131, 138): p.line([(x, 127), (x, 140)], 1.6, 255)
    for x, h in ((92, 26), (110, 34), (128, 42), (146, 34), (164, 26)): p.flame(x, 186 - abs(x - 128) * .4, h, 0)
    scroll(p); return p.done(True)


def c_druid():
    p = Cut(59, 256, 256); shield(p)
    for s in (-1, 1):
        f = lambda a, b, r: (128 + s * a, b, r)
        lit_limb(p, [f(8, 104, 4), f(28, 88, 4), f(44, 66, 3), f(44, 44, 0.8)]); lit_limb(p, [f(30, 86, 3), f(52, 82, 2.6), f(66, 66, 0.8)])
        lit_limb(p, [f(18, 94, 3), f(18, 74, 2.6), f(24, 56, 0.8)])
        light(p, [(128 + s * 14, 110), (128 + s * 34, 102), (128 + s * 38, 112), (128 + s * 18, 120)], True)
    light(p, [(128, 98), (142, 102), (146, 120), (140, 146), (136, 162), (128, 168), (120, 162), (116, 146), (110, 120), (114, 102)], True)
    for s in (-1, 1): p.disc(128 + s * 9, 124, 2.8, 255, 3.4)
    p.mass([(120, 153), (136, 153), (128, 163)], 255, True, 0); p.pen([(128, 106), (128, 142)], 1.6, 255, False)
    for s in (-1, 1):
        for a, b, t in ((40, 140, .5), (52, 126, .9), (30, 156, .2)):
            x, y = 128 + s * a, b; dx, dy = s * math.sin(t) * 13, -math.cos(t) * 13
            light(p, [(x - dx, y - dy), (x + dy * .5, y - dx * .5), (x + dx, y + dy), (x - dy * .5, y + dx * .5)], True); p.line([(x - dx, y - dy), (x + dx * .7, y + dy * .7)], 1.1, 255)
    scroll(p); return p.done(True)


def roundel(p):
    p.disc(128, 124, 88); p.ring(128, 124, 83, 1.8, 0); p.ring(128, 124, 78, 0.8, 0)
    for k in range(16):
        a = TAU * (k + .5) / 16
        p.mass([(128 + math.cos(a - .1) * 91, 124 + math.sin(a - .1) * 91), (128 + math.cos(a) * 101, 124 + math.sin(a) * 101), (128 + math.cos(a + .1) * 91, 124 + math.sin(a + .1) * 91)], 255, False, 0)


def e_lantern():
    p = Cut(61, 256, 256); roundel(p)
    p.rays(128, 128, 44, 72, 32, ink=0, w=1.6)
    p.mass([(100, 92), (156, 92), (160, 168), (96, 168)], 255, False, 4)
    p.pen([(112, 78), (116, 60), (140, 60), (144, 78)], 2.6, 0); light(p, [(106, 92), (118, 78), (138, 78), (150, 92)]); light(p, [(102, 95), (154, 95), (156, 101), (100, 101)])
    light(p, [(106, 104), (150, 104), (150, 154), (106, 154)]); p.flame(128, 150, 40); light(p, [(98, 157), (158, 157), (162, 168), (94, 168)])
    return p.done(True)


def e_compass():
    p = Cut(62, 256, 256); roundel(p)
    p.ring(128, 124, 58, 2, 0); p.ring(128, 124, 50, 0.8, 0)
    for k in range(32): a = TAU * k / 32; p.line([(128 + math.cos(a) * 51, 124 + math.sin(a) * 51), (128 + math.cos(a) * 57, 124 + math.sin(a) * 57)], 1.1, 0)
    light(p, star(128, 124, 44, 4, .3, -math.pi / 4)); p.mass(star(128, 124, 74, 4, .2), 255, False, 2); light(p, star(128, 124, 72, 4, .2))
    for k in range(4):
        a = TAU * k / 4 - math.pi / 2
        p.d.polygon(p.pts([(128, 124), (128 + math.cos(a) * 66, 124 + math.sin(a) * 66), (128 + math.cos(a + TAU / 8) * 13, 124 + math.sin(a + TAU / 8) * 13)]), fill=255)
    p.disc(128, 124, 5, 0)
    return p.done(True)


def e_sword():
    p = Cut(63, 256, 256); roundel(p)
    for s in (-1, 1):
        q = spline([(128 + s * 10, 192), (128 + s * 46, 172), (128 + s * 60, 130), (128 + s * 48, 82)], False)
        p.line(q, 2, 0)
        for i in range(4, len(q) - 1, 4):
            (x, y), (x2, y2) = q[i], q[i + 1]; a = math.atan2(y2 - y, x2 - x)
            for t in (-.7, .7):
                dx, dy = math.cos(a + t), math.sin(a + t)
                light(p, [(x, y), (x + dx * 8 - dy * 3.4, y + dy * 8 + dx * 3.4), (x + dx * 16, y + dy * 16), (x + dx * 8 + dy * 3.4, y + dy * 8 - dx * 3.4)], True)
    blade(p, 128, 60, 128, 198, 11)
    return p.done(True)


def e_tower():
    p = Cut(64, 256, 256); roundel(p)
    light(p, [(100, 182), (104, 98), (96, 92), (96, 72), (106, 72), (106, 82), (117, 82), (117, 72), (128, 72), (139, 72), (139, 82), (150, 82), (150, 72), (160, 72), (160, 92), (152, 98), (156, 182)])
    p.mass([(116, 182), (116, 158), (128, 146), (140, 158), (140, 182)], 255, False, 0); p.mass([(123, 122), (128, 112), (133, 122), (133, 132), (123, 132)], 255, False, 0)
    for y in range(104, 180, 11):
        for x in range(106 + (y % 2) * 8, 152, 16):
            if not (112 < x < 142 and y > 140) and not (118 < x < 136 and 108 < y < 134): p.line([(x, y), (x + 8, y)], 1.2, 255)
    p.pen([(128, 72), (128, 46)], 1.8, 0, False); light(p, [(128, 46), (152, 52), (128, 60)])
    for s in (-1, 1): light(p, star(128 + s * 50, 96, 7, 4, .3)); light(p, star(128 + s * 54, 136, 5, 4, .3))
    p.pen([(62, 184), (194, 184)], 2, 0, False)
    return p.done(True)


def e_wyrm():
    p = Cut(65, 256, 256); roundel(p)
    lit_limb(p, [(128 + math.cos(a) * r, 126 + math.sin(a) * r * .96, w) for a, r, w in ((-.9, 50, 1), (-.3, 52, 4), (.4, 52, 8), (1.2, 52, 10), (2.1, 52, 11), (3.0, 52, 10), (3.8, 50, 8), (4.4, 47, 7))])
    light(p, [(108, 74), (120, 64), (140, 62), (158, 74), (166, 84), (148, 86), (134, 92), (118, 88)], True); p.disc(138, 73, 2.6)
    p.pen([(142, 82), (162, 82)], 1.6, 255, False)
    lit_limb(p, [(120, 68, 3), (108, 56, 2.2), (92, 54, 0.6)]); lit_limb(p, [(130, 64, 2.6), (124, 52, 1.8), (110, 44, 0.6)])
    for k in range(13):
        a = .6 + k * .27; x, y = 128 + math.cos(a) * 52, 126 + math.sin(a) * 50
        p.pen([(x - math.cos(a) * 7, y - math.sin(a) * 7), (x + math.cos(a + .14) * 6, y + math.sin(a + .14) * 6)], 1.3, 255, False)
    p.flame(128, 158, 62, 0); p.flame(128, 156, 30)
    return p.done(True)


def e_crown():
    p = Cut(66, 256, 256); roundel(p)
    p.rays(128, 128, 56, 74, 40, ink=0, w=1.4)
    p.mass([(80, 160), (72, 88), (100, 118), (128, 72), (156, 118), (184, 88), (176, 160)], 255, False, 5)
    light(p, [(84, 150), (76, 96), (102, 124), (128, 82), (154, 124), (180, 96), (172, 150)]); light(p, [(84, 155), (172, 155), (170, 170), (86, 170)])
    for x, y in ((76, 91), (128, 76), (180, 91)): p.disc(x, y, 6, 0)
    p.mass([(128, 108), (137, 124), (128, 140), (119, 124)], 255, False, 0)
    for s in (-1, 1): p.disc(128 + s * 32, 136, 5)
    for x in range(94, 168, 12): p.disc(x, 162.5, 2.6)
    return p.done(True)


def e_quill():
    p = Cut(67, 256, 256); roundel(p)
    light(p, [(92, 176), (100, 140), (124, 92), (166, 62), (176, 60), (172, 84), (150, 126), (112, 160)], True)
    p.pen([(80, 188), (104, 150), (166, 70)], 2, 255); p.line([(80, 188), (98, 160)], 3, 0)
    for a, b in (((118, 128), (130, 146)), ((134, 108), (152, 122)), ((146, 92), (164, 102)), ((112, 118), (112, 136))): p.pen([a, b], 1.4, 255, False)
    p.pen([(76, 188), (100, 182), (122, 190), (146, 182), (172, 188)], 2, 0)
    return p.done(True)


CRESTS = (("WARRIOR", c_warrior), ("PALADIN", c_paladin), ("HUNTER", c_hunter), ("ROGUE", c_rogue), ("PRIEST", c_priest), ("SHAMAN", c_shaman),
          ("MAGE", c_mage), ("WARLOCK", c_warlock), ("DRUID", c_druid), ("lantern", e_lantern), ("compass", e_compass), ("sword", e_sword),
          ("tower", e_tower), ("wyrm", e_wyrm), ("crown", e_crown), ("quill", e_quill))


# ---- illuminated letters ------------------------------------------------------------------------------

def vine(p, seed, x0, y0, a, n, step, bend, depth=0):
    """A stem curling through the letter's ground, with leaves and berries, in half light."""
    r = p.r
    q = [(x0, y0)]
    for i in range(n):
        a += bend * (0.6 + 0.9 * i / n)
        q.append((q[-1][0] + math.cos(a) * step, q[-1][1] + math.sin(a) * step))
        if depth < 2 and i in (n // 4, n // 2) and r.random() < .95:
            vine(p, seed, *q[-1], a - math.copysign(0.9, bend), int(n * .7), step * .9, -bend * 1.25, depth + 1)
        if i % 3 == 2 and i < n - 2:
            for t in (-1, 1):
                b = a + t * 0.9
                x, y = q[-1]
                dx, dy = math.cos(b), math.sin(b)
                p.d.polygon(p.pts(spline([(x, y), (x + dx * 4 - dy * 2.4, y + dy * 4 + dx * 2.4), (x + dx * 9, y + dy * 9), (x + dx * 4 + dy * 2.4, y + dy * 4 - dx * 2.4)])), fill=70)
    p.line(q, 1.7, 70)
    p.disc(*q[-1], 2.6, 70)


def letter(i):
    p = Cut(200 + i, 128, 128)
    p.d.rectangle([5 * S, 5 * S, 123 * S, 123 * S], fill=245)
    r = p.r
    flip = 1 if i % 2 else -1
    for x, y, a in ((14, 114, -math.pi / 2), (114, 14, math.pi / 2), (114, 114, math.pi), (14, 14, 0)):
        vine(p, i, x, y, a + r.uniform(-.2, .2), 17, 6.0, flip * r.uniform(.17, .24))
    m = Image.new("L", p.im.size, 0)
    ImageDraw.Draw(m).rectangle([11 * S, 11 * S, 117 * S, 117 * S], fill=255)
    p.im = Image.composite(p.im, Image.new("L", p.im.size, 0).point(lambda v: 0), m)
    p.d = ImageDraw.Draw(p.im)
    p.d.rectangle([8 * S, 8 * S, 120 * S, 120 * S], outline=255, width=2 * S + 2)
    p.d.rectangle([3 * S, 3 * S, 125 * S, 125 * S], outline=230, width=S + 2)
    if i < 26:
        font = ImageFont.truetype(os.path.join(ROOT, "media", "codex-title.ttf"), 104 * S)
        glyph = Image.new("L", p.im.size, 0)
        g = ImageDraw.Draw(glyph)
        ch = chr(65 + i)
        box = g.textbbox((0, 0), ch, font=font)
        k = min(1, 88 * S / (box[2] - box[0]), 92 * S / (box[3] - box[1]))
        if k < 1:
            font = ImageFont.truetype(os.path.join(ROOT, "media", "codex-title.ttf"), int(104 * S * k))
            box = g.textbbox((0, 0), ch, font=font)
        at = (64 * S - (box[0] + box[2]) / 2, 64 * S - (box[1] + box[3]) / 2)
        halo = Image.new("L", p.im.size, 0)
        ImageDraw.Draw(halo).text(at, ch, font=font, fill=255, stroke_width=int(4.2 * S), stroke_fill=255)
        g.text(at, ch, font=font, fill=255, stroke_width=S // 2, stroke_fill=255)
        full = Image.new("L", p.im.size, 255)
        p.im = Image.composite(full, p.im, halo)
        p.im = Image.composite(Image.new("L", p.im.size, 0), p.im, glyph)
    else:
        p.mass(star(64, 64, 34, 8, .5), 255, False, 3); light(p, star(64, 64, 26, 8, .5)); p.disc(64, 64, 6)
    return p.done(True)


# ---- borders: a band for each kind of land --------------------------------------------------------------

BW, BH = 1024, 64


def leaf(p, x, y, a, ln, w=.3, ink=255, vein=True):
    dx, dy = math.cos(a) * ln, math.sin(a) * ln
    p.mass([(x, y), (x + dx * .4 - dy * w, y + dy * .4 + dx * w), (x + dx, y + dy), (x + dx * .4 + dy * w, y + dy * .4 - dx * w)], ink, True, 0.6)
    if vein: p.carve([(x + dx * .12, y + dy * .12), (x + dx * .8, y + dy * .8)], 1.4, False)


def stem(p, amp, wave, w=2.6, y=32, x0=0, x1=512):
    q = [(x, y + math.sin((512 - x) / wave * TAU) * amp) for x in range(x0, x1 + 1, 4)]
    p.line(q, w, 255)
    return lambda x: (y + math.sin((512 - x) / wave * TAU) * amp, math.atan(-math.cos((512 - x) / wave * TAU) * amp / wave * TAU))


def b_forest(p):
    f = stem(p, 9, 120)
    for i, x in enumerate(range(24, 476, 30)):
        y, a = f(x); s = 1 if math.sin((512 - x) / 120 * TAU) > 0 else -1
        if i % 2: leaf(p, x, y, a - s * 1.1, 27, .36); leaf(p, x, y, a - s * 2.0, 20, .36)
        else:
            p.pen([(x, y), (x + 5, y + s * 9)], 1.6); p.disc(x + 6, y + s * 15, 5.4, 255, 6.6); p.carve([(x, y + s * 11), (x + 12, y + s * 11)], 1.6, False)


def b_snow(p):
    p.pen([(0, 32), (512, 32)], 2, 255, False)
    for x in range(10, 480, 9): p.pen([(x, 32), (x - 9, 21)], 2, 255, False); p.pen([(x, 32), (x - 9, 43)], 2, 255, False)
    for x in (70, 190, 310, 430):
        p.disc(x, 32, 27, 0)
        for k in range(6):
            a = TAU * k / 6 + .52; p.pen([(x, 32), (x + math.cos(a) * 24, 32 + math.sin(a) * 24)], 2.6, 255, False)
            for t in (-.6, .6): p.pen([(x + math.cos(a) * 13, 32 + math.sin(a) * 13), (x + math.cos(a) * 13 + math.cos(a + t) * 9, 32 + math.sin(a) * 13 + math.sin(a + t) * 9)], 2, 255, False)
        p.disc(x, 32, 4)


def b_gloom(p):
    f = stem(p, 11, 150, 3.4); g = stem(p, -11, 150, 2.4)
    for i, x in enumerate(range(10, 480, 19)):
        y, a = f(x); s = 1 if i % 2 else -1
        p.d.polygon(p.pts([(x - 5, y), (x + 5, y), (x - 5, y + s * 14)]), fill=255)
    for x in (92, 242, 392):
        p.disc(x + 7, 32, 17, 0); p.disc(x + 7, 32, 15); p.carve([(x + 7, 32), (x + 12, 29), (x + 10, 38), (x, 36), (x + 1, 24), (x + 14, 21), (x + 19, 34)], 2)
        leaf(p, x + 22, 32, -.7, 17); leaf(p, x - 8, 32, math.pi + .7, 17)


def b_plains(p):
    for x0 in range(20, 480, 92):
        p.pen([(x0 - 26, 46), (x0 + 20, 40), (x0 + 74, 20)], 2.2)
        for k in range(8):
            t = k / 8; x, y = x0 + 14 + t * 56, 41 - t * 19
            for s in (-1, 1): leaf(p, x, y, -.36 + s * .7, 15, .3, 255, False)
            p.pen([(x + 6, y - 4), (x + 18, y - 17)], 1.0, 220, False) if k % 2 else None
        p.pen([(x0 - 18, 45), (x0 - 4, 30), (x0 + 8, 28)], 2)


def b_desert(p):
    p.pen([(0, 6), (512, 6)], 2.4, 255, False); p.pen([(0, 58), (512, 58)], 2.4, 255, False)
    for x in range(0, 470, 78):
        for k in range(4): p.d.rectangle([(x + k * 8) * S, (50 - k * 11) * S, (x + 62 - k * 8) * S, (54.5 - k * 11 + 6) * S if k == 0 else (61 - k * 11) * S], fill=255)
        p.disc(x + 31, 44, 5, 0)
        p.d.polygon(p.pts([(x + 63, 12), (x + 77, 12), (x + 70, 26)]), fill=255)


def b_jungle(p):
    f = stem(p, 6, 200, 3)
    for x in range(6, 480, 11):
        y, a = f(x)
        for s in (-1, 1):
            ln = 23 + 4 * math.sin(x * .4); leaf(p, x, y, math.pi + s * 2.15, ln, .17, 255, False)


def b_swamp(p):
    for x in range(26, 480, 64):
        p.pen([(x - 26, 56), (x - 8, 52), (x + 4, 30), (x + 22, 16), (x + 34, 24), (x + 26, 34), (x + 18, 28)], 2.8)
        p.limb([(x - 14, 34, 4.2), (x - 11, 14, 4.2)], 255, 0); p.pen([(x - 20, 56), (x - 14, 34)], 2); p.pen([(x - 11, 12), (x - 10, 4)], 1.6)
        p.mass([(x + 6, 52), (x + 20, 47), (x + 36, 52), (x + 20, 57)], 255, True, .6); light(p, [(x + 20, 52), (x + 34, 46), (x + 36, 52)])


def b_city(p):
    for y in (8, 56): p.pen([(0, y), (512, y)], 2.6, 255, False)
    for x in range(-10, 480, 48):
        for s in (-1, 1): p.line([(x + k, 32 + s * 15 * math.sin(k / 48 * TAU)) for k in range(0, 49, 2)], 5.4, 0); p.line([(x + k, 32 + s * 15 * math.sin(k / 48 * TAU)) for k in range(0, 49, 2)], 3.2, 255)
        p.mass([(x + 12, 26), (x + 17, 32), (x + 12, 38), (x + 7, 32)], 255, False, 0); p.mass([(x + 36, 26), (x + 41, 32), (x + 36, 38), (x + 31, 32)], 255, False, 0)


def b_coast(p):
    p.d.rectangle([0, 50 * S, 512 * S, 57 * S], fill=255)
    for x in range(-20, 490, 54):
        q = spline([(x, 50), (x + 14, 26), (x + 32, 10), (x + 50, 14), (x + 54, 28), (x + 45, 36), (x + 37, 30), (x + 41, 23)], False)
        p.line(q, 3.8, 255); p.mass([(x, 51), (x + 10, 34), (x + 22, 19), (x + 24, 34), (x + 34, 46), (x + 52, 51)], 255, True, 0)
        p.disc(x + 55, 7, 2.4); p.disc(x + 62, 15, 1.7)


def b_fire(p):
    p.pen([(0, 57), (512, 57)], 3, 255, False)
    for i, x in enumerate(range(8, 484, 26)):
        h = (46, 32, 52, 28)[i % 4]; p.flame(x, 57, h)
        p.disc(x + 13, 12 + (i * 7) % 16, 1.8)


def b_blight(p):
    for x in range(0, 480, 124):
        p.limb([(x + 6, 40, 3.2), (x + 58, 24, 3.2)], 255, 0)
        for a, b in ((3, 36), (6, 45), (57, 19), (62, 26)): p.disc(x + a, b, 4.8)
        p.limb([(x + 6, 24, 3.2), (x + 58, 40, 3.2)], 255, 1.6)
        for a, b in ((3, 28), (6, 19), (57, 45), (62, 38)): p.disc(x + a, b, 4.8)
        c = x + 93
        p.mass([(c - 16, 28), (c - 12, 13), (c, 8), (c + 12, 13), (c + 16, 28), (c + 9, 38), (c + 8, 50), (c - 8, 50), (c - 9, 38)], 255, True, 0)
        for s in (-1, 1): p.disc(c + s * 6.4, 28, 4.4, 0)
        light(p, [(c, 34), (c + 3, 40), (c - 3, 40)])
        for k in (-4, 0, 4): p.carve([(c + k, 44), (c + k, 50)], 1.6, False)


def b_road(p):
    for x in range(-30, 480, 60):
        for s in (-1, 1):
            q = [(x + k, 32 + s * 13 * math.cos(k / 60 * TAU)) for k in range(0, 61, 2)]
            p.line(q, 9, 0); p.line(q, 6, 255); p.line(q, 2, 0)
        p.mass([(x + 30, 25), (x + 37, 32), (x + 30, 39), (x + 23, 32)], 255, False, 1)


def b_chain(p):
    for x in range(0, 480, 58):
        p.ring(x + 18, 32, 20, 5, 255, 13); p.d.rectangle([(x + 34) * S, 28.6 * S, (x + 61) * S, 35.4 * S], fill=0); p.pen([(x + 33, 32), (x + 61, 32)], 6, 255, False)


def b_laurel(p):
    f = stem(p, 3, 260, 2.6)
    for i, x in enumerate(range(8, 470, 17)):
        y, a = f(x)
        for s in (-1, 1): leaf(p, x, y, s * .85, 25, .27)
        if i % 3 == 1: p.disc(x + 9, y - 22, 3.2); p.disc(x + 9, y + 22, 3.2)


def b_stars(p):
    p.pen([(0, 32), (512, 32)], 1.4, 220, False)
    for i, x in enumerate(range(20, 480, 44)):
        r = (22, 11, 16, 9)[i % 4]; p.disc(x, 32, r * .8, 0); p.mass(star(x, 32, r, 4 if i % 2 else 8, .36), 255, False, 1); p.disc(x + 22, 18 if i % 2 else 46, 2)


def b_ink(p):
    for x in range(0, 470, 116):
        p.pen([(x, 32), (x + 20, 14), (x + 44, 16), (x + 52, 32), (x + 40, 44), (x + 28, 36), (x + 36, 27)], 3)
        p.pen([(x + 52, 32), (x + 62, 50), (x + 88, 50), (x + 104, 40), (x + 98, 24), (x + 84, 26), (x + 86, 36)], 3); p.pen([(x + 104, 40), (x + 116, 32)], 3)


def band(fn, seed):
    """A band: one half drawn, the other facing it, and a jewel where they meet."""
    p = Cut(seed, BW, BH)
    fn(p)
    p.d.rectangle([484 * S, 0, 512 * S, BH * S], fill=0)
    p.mirror()
    p.mass([(512, 5), (536, 32), (512, 59), (488, 32)], 255, False, 0); light(p, [(512, 13), (529, 32), (512, 51), (495, 32)]); p.mass([(512, 20), (522, 32), (512, 44), (502, 32)], 255, False, 0)
    for s in (-1, 1): p.disc(512 + s * 33, 32, 3.6)
    im = p.done(True)
    # it thins away at both ends
    ramp = np.clip(np.minimum(np.arange(BW), np.arange(BW)[::-1]) / 90.0, 0, 1) ** 0.8
    return Image.fromarray((np.asarray(im) * ramp[None, :]).astype(np.uint8))


BORDERS = (("forest", b_forest), ("snow", b_snow), ("gloom", b_gloom), ("plains", b_plains), ("desert", b_desert), ("jungle", b_jungle),
           ("swamp", b_swamp), ("city", b_city), ("coast", b_coast), ("fire", b_fire), ("blight", b_blight), ("road", b_road),
           ("chain", b_chain), ("laurel", b_laurel), ("stars", b_stars), ("ink", b_ink))

FILES = {  # file: (cells across, down, width, height of a cell)
    "tales.tga": (2, 4, 512, 256), "deeds.tga": (2, 4, 512, 256), "beasts.tga": (4, 4, 256, 256), "crests.tga": (4, 4, 256, 256),
    "letters.tga": (8, 4, 128, 128), "borders.tga": (1, 16, 1024, 64),
}


def draw(job):
    name, i = job
    if name in SCENE_SHEETS:
        return SCENE_SHEETS[name][i][1]()
    if name == "beasts.tga":
        return BEASTS[i][1]()
    if name == "crests.tga":
        return CRESTS[i][1]()
    if name == "letters.tga":
        return letter(i)
    return band(BORDERS[i][1], 300 + i)


def build(sheet_out=None, only=None):
    names = [only] if only else list(FILES)
    jobs = [(n, i) for n in names for i in range(FILES[n][0] * FILES[n][1])]
    with multiprocessing.Pool() as pool:
        cells = dict(zip(jobs, pool.map(draw, jobs, chunksize=1)))
    for name in names:
        cols, rows, w, h = FILES[name]
        alpha = Image.new("L", (cols * w, rows * h))
        for i in range(cols * rows):
            alpha.paste(cells[(name, i)], (i % cols * w, i // cols * h))
        white = Image.new("L", alpha.size, 255)
        Image.merge("RGBA", (white, white, white, alpha)).save(os.path.join(ROOT, "media", name))
        if sheet_out:
            uiplates.preview(alpha, os.path.join(sheet_out, name.replace(".tga", ".png")))


if __name__ == "__main__":
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--sheet", metavar="DIR", help="also save previews there")
    ap.add_argument("--only", metavar="FILE", choices=list(FILES), help="draw one file")
    a = ap.parse_args()
    build(a.sheet, a.only)
