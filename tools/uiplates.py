"""Draw the journal's engravings: small adventure scenes in ink lines, white on clear so the game can tint
them (sepia on a page, gold leaf on leather).

    python tools/uiplates.py              writes media/plates.tga, lands.tga and scenes.tga
    python tools/uiplates.py --sheet DIR  also saves each as it looks on paper and on leather
    python tools/uiplates.py --only FILE  draws one of them

plates.tga is 1024 x 512 (the page scenes), lands.tga and scenes.tga 1024 x 1024 (a scene a climate, and the
pages' own). Everything is drawn here from lines and hatching; no game art, no photos. ns.art.PLATES (Art.lua)
names the cells in the same order as SHEETS below. Needs Pillow and numpy.
"""
import argparse
import math
import multiprocessing
import os
import random

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
W, H = 512, 256
S = 4  # drawing pixels a picture pixel


class Plate:
    """Ink on one cell. Things are drawn back to front: a shape first wipes what stands behind it."""

    def __init__(self, seed):
        self.im = Image.new("L", (W * S, H * S), 0)
        self.d = ImageDraw.Draw(self.im)
        self.r = random.Random(seed)

    def pts(self, p):
        return [(x * S, y * S) for x, y in p]

    def line(self, p, w=1.0, ink=255, wobble=0.0):
        """A pen stroke: thin where it starts and ends."""
        q = []
        for (ax, ay), (bx, by) in zip(p, p[1:]):
            n = max(1, int(math.hypot(bx - ax, by - ay) / 3))
            q += [(ax + (bx - ax) * i / n, ay + (by - ay) * i / n) for i in range(n)]
        q.append(p[-1])
        if wobble:
            q = [(x + self.r.gauss(0, wobble), y + self.r.gauss(0, wobble)) for x, y in q]
        q = self.pts(q)
        n = len(q) - 1
        for i in range(n):
            t = min(i + 1, n - i) / max(1, n) * 6
            width = max(2, int(w * S * min(1, 0.45 + t)))
            self.d.line((q[i], q[i + 1]), fill=ink, width=width)
            if width > 3:
                x, y = q[i + 1]
                h = width / 2 - 0.5
                self.d.ellipse((x - h, y - h, x + h, y + h), fill=ink)

    def shape(self, p, w=1.0, fill=0, ink=255, wobble=0.0):
        self.d.polygon(self.pts(p), fill=fill)
        if w:
            self.line(list(p) + [p[0]], w, ink, wobble)

    def hatch(self, p, angle, gap, w=0.7, ink=200, skip=0.0):
        """Parallel strokes kept inside the shape p."""
        mask = Image.new("L", self.im.size, 0)
        ImageDraw.Draw(mask).polygon(self.pts(p), fill=255)
        over = Plate(self.r.random())
        xs, ys = [a for a, _ in p], [b for _, b in p]
        cx, cy = (min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2
        reach = math.hypot(max(xs) - min(xs), max(ys) - min(ys)) / 2 + 2
        dx, dy = math.cos(math.radians(angle)), math.sin(math.radians(angle))
        o = -reach
        while o < reach:
            if self.r.random() >= skip:
                a, b = -reach * self.r.uniform(0.75, 1), reach * self.r.uniform(0.75, 1)
                over.line([(cx + dx * a - dy * o, cy + dy * a + dx * o), (cx + dx * b - dy * o, cy + dy * b + dx * o)], w, ink)
            o += gap * self.r.uniform(0.8, 1.2)
        lit = ImageChops.multiply(over.im, mask)
        self.im = ImageChops.lighter(self.im, lit)
        self.d = ImageDraw.Draw(self.im)

    # ---- the things of the world

    def sun(self, x, y, r, rays=40, reach=70):
        for i in range(rays):
            a = 2 * math.pi * i / rays
            r0 = r + 5
            r1 = r0 + reach * (1.0 if i % 2 == 0 else 0.55) * self.r.uniform(0.85, 1.05)
            self.line([(x + math.cos(a) * r0, y + math.sin(a) * r0), (x + math.cos(a) * r1, y + math.sin(a) * r1)], 0.7, 150)
        self.shape([(x + math.cos(t / 20 * math.pi) * r, y + math.sin(t / 20 * math.pi) * r) for t in range(40)], 1.2)

    def ridge(self, peaks, base, w=1.3, shade=True, ink=255):
        """Mountains: a crest through the peaks (x, y), each with its dark side hatched."""
        crest = []
        for (ax, ay), (bx, by) in zip(peaks, peaks[1:]):
            n = max(2, int(abs(bx - ax) / 7))
            for i in range(n):
                t = i / n
                crest.append((ax + (bx - ax) * t + (self.r.uniform(-1.4, 1.4) if i else 0),
                              ay + (by - ay) * t + (self.r.uniform(-2.2, 2.2) if i else 0)))
        crest.append(peaks[-1])
        self.d.polygon(self.pts(crest + [(crest[-1][0], base), (crest[0][0], base)]), fill=0)
        if shade:
            for i in range(1, len(peaks) - 1):
                (ax, ay), (px, py), (bx, by) = peaks[i - 1], peaks[i], peaks[i + 1]
                if py < ay and py < by:
                    # the ridge line running down from the summit, and the shadow right of it
                    spine, x, y = [(px, py)], px, py
                    foot = min(base, by + (by - py) * 0.25)
                    while y < foot:
                        y += 7
                        x += self.r.uniform(-4.5, 5.5)
                        spine.append((x, y))
                    dark = spine + [(bx, by)] + [p for p in reversed(crest) if px < p[0] < bx]
                    self.hatch(dark, 62, 3.4, 0.7, int(ink * 0.75))
                    self.line(spine, 0.9, ink)
                    for k in range(1, len(spine) - 1, 2):
                        sx, sy = spine[k]
                        ln = self.r.uniform(6, 15)
                        self.line([(sx, sy), (sx - ln, sy + ln * 0.9)], 0.6, int(ink * 0.65))
        self.line(crest, w, ink)

    def hill(self, x0, x1, y, rise, ink=255, w=1.2, base=H):
        p = [(x0 + (x1 - x0) * i / 40, y - rise * math.sin(math.pi * i / 40) + self.r.uniform(-0.5, 0.5)) for i in range(41)]
        self.d.polygon(self.pts(p + [(x1, base), (x0, base)]), fill=0)
        self.line(p, w, ink)
        return p

    def pine(self, x, y, h, ink=255):
        w = h * 0.40
        self.d.polygon(self.pts([(x, y - h - 1), (x + w / 2 + 1, y), (x - w / 2 - 1, y)]), fill=0)
        self.line([(x, y - h), (x, y + h * 0.10)], 1.1, ink)
        n = max(5, int(h / 4.2))
        for i in range(1, n + 1):
            t = i / n
            half = w / 2 * t * self.r.uniform(0.85, 1.12)
            yy = y - h + h * t
            self.line([(x, yy - h * 0.10), (x - half * 0.6, yy - h * 0.02), (x - half, yy)], 0.8, ink)
            self.line([(x, yy - h * 0.10), (x + half * 0.6, yy - h * 0.02), (x + half, yy)], 1.4, ink)
            self.line([(x + half * 0.15, yy - h * 0.05), (x + half * 0.8, yy)], 1.1, ink)

    def grass(self, x0, x1, y, n, h=6, ink=190):
        for _ in range(n):
            x = self.r.uniform(x0, x1)
            yy = y + self.r.uniform(-3, 5)
            for k in (-1, 0, 1):
                self.line([(x + k * 1.6, yy), (x + k * 3.4, yy - h * self.r.uniform(0.6, 1.1))], 0.7, ink)

    def bird(self, x, y, s):
        self.line([(x - s, y - s * 0.35), (x - s * 0.45, y - s * 0.6), (x, y)], 0.9)
        self.line([(x, y), (x + s * 0.45, y - s * 0.6), (x + s, y - s * 0.35)], 0.9)

    def ground(self, x0, x1, y, n=26, ink=150, depth=26):
        for _ in range(n):
            x, yy = self.r.uniform(x0, x1), y + self.r.uniform(4, depth)
            ln = self.r.uniform(8, 34)
            self.line([(x - ln / 2, yy), (x + ln / 2, yy + self.r.uniform(-0.8, 0.8))], 0.6, ink)

    def done(self):
        """The cell as alpha: the edges run out into the paper."""
        im = self.im.resize((W, H), Image.LANCZOS)
        y, x = np.mgrid[0:H, 0:W]
        u, v = (x + 0.5) / W * 2 - 1, (y + 0.5) / H * 2 - 1
        away = (np.abs(u) ** 2.6 + np.abs(v) ** 3.4)
        fade = np.clip((1.0 - away) / 0.42, 0, 1)
        fade = fade * fade * (3 - 2 * fade)
        a = np.asarray(im).astype(np.float32) * fade
        return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))


def road():
    """The road ahead: over the hills to a keep under the mountains."""
    p = Plate(7)
    p.sun(330, 92, 20, 44, 80)
    p.ridge([(-10, 150), (50, 96), (88, 122), (140, 52), (186, 108), (222, 84), (268, 134), (300, 118), (352, 140), (404, 74), (442, 112), (480, 82), (530, 140)], 190)
    p.ridge([(-10, 172), (60, 138), (120, 164), (200, 142), (270, 166), (350, 150), (430, 164), (530, 146)], 200, 1.0, False, 210)
    p.hill(150, 400, 186, 34, 255, 1.2)
    # the keep on its hill
    kx, ky = 268, 153
    for ox, w, h in ((-22, 11, 30), (24, 12, 34), (0, 20, 44)):
        x0, x1, top = kx + ox - w / 2, kx + ox + w / 2, ky - h
        p.shape([(x0, ky + 4), (x0, top), (x1, top), (x1, ky + 4)], 1.1)
        p.hatch([(x0 + w * 0.55, ky + 3), (x0 + w * 0.55, top), (x1, top), (x1, ky + 3)], 90, 2.0, 0.6, 210)
        p.shape([(x0 - 2, top), (x0 + w / 2, top - w * 1.05), (x1 + 2, top)], 1.1)
        p.hatch([(x0 + w / 2, top), (x0 + w / 2, top - w), (x1 + 2, top)], 60, 1.7, 0.6, 230)
    p.shape([(kx - 22, ky + 5), (kx - 22, ky - 13), (kx + 24, ky - 13), (kx + 24, ky + 5)], 1.0)
    for i in range(7):
        x = kx - 20 + i * 6.4
        p.line([(x, ky - 13), (x, ky - 16), (x + 3, ky - 16), (x + 3, ky - 13)], 0.8)
    p.shape([(kx - 4, ky + 5), (kx - 4, ky - 4), (kx, ky - 8), (kx + 4, ky - 4), (kx + 4, ky + 5)], 0.9, 235)
    p.line([(kx, ky - 65), (kx, ky - 78)], 0.9)
    p.shape([(kx, ky - 78), (kx + 13, ky - 75), (kx, ky - 71)], 0.8, 200)
    p.hill(-60, 250, 204, 26)
    p.hill(220, 580, 208, 30)
    p.hill(-40, 560, 232, 20)
    # the road: two banks winding down from the gate, wider as it nears
    mid = [(268, 158), (276, 168), (258, 178), (222, 187), (210, 198), (238, 210), (276, 222), (270, 240), (236, 262)]
    wide = [2, 2.6, 4, 6, 9, 13, 18, 26, 40]
    fine, fw = [], []
    for i in range(len(mid) - 1):
        a, b, c, d = mid[max(0, i - 1)], mid[i], mid[i + 1], mid[min(len(mid) - 1, i + 2)]
        for k in range(8):
            t = k / 8
            fine.append(tuple(0.5 * (2 * b[j] + (c[j] - a[j]) * t + (2 * a[j] - 5 * b[j] + 4 * c[j] - d[j]) * t * t
                                     + (3 * b[j] - a[j] - 3 * c[j] + d[j]) * t ** 3) for j in (0, 1)))
            fw.append(wide[i] + (wide[i + 1] - wide[i]) * t)
    left = [(x - w, y) for (x, y), w in zip(fine, fw)]
    right = [(x + w, y) for (x, y), w in zip(fine, fw)]
    p.d.polygon(p.pts(left + right[::-1]), fill=0)
    p.line(left, 1.2, 255, 0.2)
    p.line(right, 1.2, 255, 0.2)
    for (x, y), w in list(zip(fine, fw))[18::3]:
        o = p.r.uniform(-0.5, 0.4) * w
        p.line([(x + o, y), (x + o + w * 0.4, y + 0.6)], 0.7, 170)
    for x, y, h in ((60, 214, 58), (84, 222, 74), (36, 224, 66), (112, 214, 44), (134, 208, 34), (404, 212, 48), (430, 220, 68),
                    (458, 226, 82), (382, 206, 34), (484, 222, 60), (166, 196, 22), (180, 194, 18), (344, 190, 20), (358, 192, 24)):
        p.pine(x, y, h)
    p.grass(90, 200, 232, 12)
    p.grass(310, 430, 232, 12)
    p.ground(60, 210, 222, 14)
    p.ground(310, 460, 222, 14)
    for x, y, s in ((186, 46, 8), (206, 38, 6), (222, 50, 5)):
        p.bird(x, y, s)
    return p.done()


def camp():
    """A camp for the night: the tent, the kettle over the fire, the pack against a log."""
    p = Plate(11)
    r = p.r
    for _ in range(34):
        x, y = r.uniform(50, 462), r.uniform(16, 92)
        s = r.choice((0.9, 1.2, 2.6))
        if s > 2:
            p.line([(x - s, y), (x + s, y)], 0.6, 220)
            p.line([(x, y - s), (x, y + s)], 0.6, 220)
        else:
            p.d.ellipse((x * S - s * 2, y * S - s * 2, x * S + s * 2, y * S + s * 2), fill=200)
    # the moon
    moon = [(388 + 19 * math.cos(math.radians(a)), 50 + 19 * math.sin(math.radians(a))) for a in range(40, 321, 8)]
    moon += [(397 + 15.5 * math.cos(math.radians(a)), 50 + 15.5 * math.sin(math.radians(a))) for a in range(308, 51, -8)]
    p.shape(moon, 1.1)
    p.hatch(moon, 70, 2.6, 0.6, 170)
    p.ridge([(-10, 170), (70, 116), (120, 148), (190, 104), (250, 150), (320, 122), (380, 156), (450, 118), (530, 164)], 200, 1.1, True, 200)
    p.hill(-60, 580, 202, 16)
    for x, y, h in ((58, 204, 92), (88, 200, 70), (32, 208, 74), (112, 198, 46), (424, 200, 66), (450, 206, 96), (480, 208, 80), (400, 196, 44)):
        p.pine(x, y, h)
    # the tent
    peak, l, rr, back = (182, 128), (132, 208), (222, 212), (262, 196)
    top2 = (236, 122)
    p.shape([peak, top2, back, rr], 1.4)
    p.hatch([peak, top2, back, rr], 66, 3.0, 0.7, 190)
    p.shape([peak, l, rr], 1.5)
    p.shape([(182, 140), (166, 210), (200, 211)], 1.1, 0)
    p.hatch([(182, 140), (166, 210), (200, 211)], 88, 1.6, 0.9, 240)
    p.line([(182, 140), (160, 209)], 1.1)
    p.line([peak, (181, 118)], 1.2)
    p.line([top2, (237, 113)], 1.2)
    for a, b in ((peak, (112, 212)), (top2, (284, 204))):
        p.line([a, b], 0.7, 210)
        p.line([(b[0] - 2, b[1] - 5), (b[0] + 1, b[1] + 3)], 1.4)
    for y in (160, 178, 194):
        t = (y - 128) / 82
        p.line([(182 - 50 * t + 3, y), (182 - 50 * t + 15, y + 2)], 0.6, 170)
    # the fire under its tripod
    fx, fy = 322, 212
    glow = [(fx + math.cos(a) * 1.0, fy - 12 + math.sin(a)) for a in (0,)]
    for i in range(26):
        a = math.pi + math.pi * i / 25
        r0, r1 = 46 + 4 * (i % 2), 58 + 12 * (i % 2)
        p.line([(glow[0][0] + math.cos(a) * r0, glow[0][1] + math.sin(a) * r0), (glow[0][0] + math.cos(a) * r1, glow[0][1] + math.sin(a) * r1)], 0.6, 130)
    p.line([(fx - 26, fy + 4), (fx + 3, fy - 62)], 1.4)
    p.line([(fx + 28, fy + 3), (fx - 3, fy - 62)], 1.4)
    p.line([(fx, fy - 58), (fx, fy - 42)], 0.8)
    p.shape([(fx - 12, fy - 40), (fx + 12, fy - 40), (fx + 11, fy - 30), (fx + 6, fy - 25), (fx - 6, fy - 25), (fx - 11, fy - 30)], 1.3)
    p.hatch([(fx, fy - 40), (fx + 12, fy - 40), (fx + 11, fy - 30), (fx + 6, fy - 25), (fx, fy - 25)], 90, 1.7, 0.8, 230)
    p.line([(fx - 12, fy - 40), (fx - 6, fy - 47), (fx + 6, fy - 47), (fx + 12, fy - 40)], 0.8)

    def flame(cx, cy, w, h, ink, lw):
        q = [(0, 1), (-0.8, 0.72), (-1, 0.42), (-0.62, 0.12), (-0.7, -0.2), (-0.25, 0.0), (-0.12, -0.5), (0.05, -1), (0.38, -0.45),
             (0.42, -0.1), (0.72, -0.35), (0.72, 0.05), (1, 0.4), (0.8, 0.74)]
        p.shape([(cx + a * w, cy + b * h) for a, b in q], lw, 0, ink)
    flame(fx, fy - 9, 14, 15, 255, 1.4)
    flame(fx + 1, fy - 4, 7, 9, 230, 1.0)
    for a, b in (((fx - 20, fy + 4), (fx + 17, fy - 2)), ((fx - 16, fy - 3), (fx + 21, fy + 5))):
        p.line([a, b], 3.2)
        p.line([(a[0] + 3, a[1]), (b[0] - 3, b[1])], 0.8, 0)
    for i in range(11):
        a = math.pi * i / 10
        p.d.ellipse(((fx - 27 * math.cos(a) - 3.4) * S, (fy + 5 + 7 * math.sin(a) - 2.4) * S, (fx - 27 * math.cos(a) + 3.4) * S,
                     (fy + 5 + 7 * math.sin(a) + 2.4) * S), fill=0, outline=255, width=4)
    smoke = [(fx + 4 + 9 * math.sin(i / 3.0) * (i / 16), fy - 66 - i * 4.6) for i in range(18)]
    p.line(smoke, 0.9, 170)
    p.line([(x + 6 + i * 0.3, y + 5) for i, (x, y) in enumerate(smoke[2:])], 0.7, 130)
    # a log, a sword stood in the earth and a pack
    p.shape([(364, 214), (418, 210), (420, 221), (366, 226)], 1.3)
    p.shape([(364 + 4 * math.cos(t / 8 * math.pi), 220 + 6 * math.sin(t / 8 * math.pi)) for t in range(16)], 1.1)
    p.line([(376, 217), (412, 214)], 0.7, 190)
    p.line([(372, 222), (408, 218)], 0.7, 190)
    p.shape([(386, 214), (383, 194), (388, 184), (404, 183), (410, 192), (410, 212)], 1.3)
    p.line([(384, 196), (396, 201), (410, 194)], 1.0)
    p.shape([(393, 198), (400, 198), (400, 204), (393, 204)], 0.9)
    p.hatch([(402, 184), (410, 192), (410, 212), (400, 212)], 80, 2.0, 0.7, 200)
    p.shape([(381, 184), (381, 176), (412, 174), (414, 182)], 1.2)
    p.line([(356, 172), (352, 216)], 2.2)
    p.line([(348, 177), (364, 179)], 1.6)
    p.line([(356, 176), (357, 164)], 1.8)
    p.grass(120, 300, 222, 14)
    p.grass(350, 440, 228, 8)
    p.ground(110, 440, 216, 30)
    return p.done()


def signpost():
    """A crossroads: which way next?"""
    p = Plate(23)
    p.sun(150, 116, 17, 36, 60)
    p.ridge([(-10, 176), (60, 130), (110, 158), (176, 122), (240, 162), (310, 112), (356, 146), (410, 92), (468, 140), (530, 112)], 205, 1.1, True, 210)
    p.hill(-60, 300, 206, 20)
    p.hill(230, 600, 208, 26)
    p.hill(-60, 580, 228, 14)
    for x, y, h in ((56, 212, 70), (82, 218, 52), (34, 220, 58), (420, 206, 58), (446, 214, 80), (474, 218, 64), (396, 202, 34), (356, 196, 22)):
        p.pine(x, y, h)
    # two roads parting
    for pts in ([(196, 262), (232, 232), (214, 214), (160, 204), (120, 199)], [(330, 262), (292, 232), (318, 214), (366, 203), (398, 198)]):
        p.line(pts, 1.1, 230, 0.4)
    p.line([(256, 236), (226, 216), (178, 205), (134, 199)], 1.1, 230, 0.4)
    p.line([(270, 236), (300, 214), (352, 201), (386, 196)], 1.1, 230, 0.4)
    # the post
    x = 262
    p.shape([(x - 5, 236), (x - 4, 58), (x, 52), (x + 5, 58), (x + 6, 236)], 1.5)
    p.hatch([(x + 1, 236), (x + 1, 58), (x + 5, 58), (x + 6, 236)], 90, 1.8, 0.8, 220)
    for y in (100, 150, 190):
        p.line([(x - 3, y), (x - 1, y + 14)], 0.6, 190)

    def board(x0, x1, y, h, tilt, right):
        a, b = min(x0, x1), max(x0, x1)

        def at(u, v):
            return a + (b - a) * u, y + v * h + tilt * (u - 0.5) * (b - a)
        q = [at(0, 0), at(0.86, 0), at(1, 0.5), at(0.86, 1), at(0, 1), at(0.03, 0.5)] if right else \
            [at(1, 0), at(0.14, 0), at(0, 0.5), at(0.14, 1), at(1, 1), at(0.97, 0.5)]
        p.shape(q, 1.6)
        for v in (0.24, 0.80):
            s = p.r.uniform(0.1, 0.3)
            p.line([at(0.16 + s * 0.3, v), at(0.80 - s * 0.4, v + 0.02)], 0.6, 170)
        # runes: words nobody needs to read
        u = 0.22
        while u < 0.76:
            p.line([at(u, 0.36), at(u, 0.66)], 1.1, 235)
            k = p.r.choice((0, 1, 2, 3))
            if k == 1: p.line([at(u, 0.36), at(u + 0.045, 0.5)], 1.0, 235)
            if k == 2: p.line([at(u, 0.66), at(u + 0.045, 0.45)], 1.0, 235)
            if k == 3: p.line([at(u - 0.02, 0.44), at(u + 0.03, 0.56)], 1.0, 235)
            u += p.r.uniform(0.055, 0.10)
        for u in (0.46, 0.54):
            cx, cy = at(u, 0.14)
            p.d.ellipse((cx * S - 4, cy * S - 4, cx * S + 4, cy * S + 4), fill=255)
    board(236, 356, 70, 25, 0.05, True)
    board(166, 290, 101, 25, 0.045, False)
    board(240, 336, 133, 23, -0.05, True)
    # a lantern on an iron arm
    p.line([(x - 4, 64), (232, 60), (224, 64)], 1.6)
    p.line([(224, 64), (224, 72)], 0.9)
    p.shape([(217, 76), (224, 70), (231, 76)], 1.1, 200)
    p.shape([(218, 76), (230, 76), (228, 92), (220, 92)], 1.2)
    p.shape([(224, 80), (227, 87), (224, 90), (221, 87)], 0.8, 230)
    p.grass(228, 300, 238, 14, 9)
    p.grass(70, 200, 230, 10)
    p.grass(330, 450, 230, 10)
    p.ground(80, 230, 222, 12)
    p.ground(300, 450, 222, 12)
    for bx, by, s in ((372, 52, 8), (392, 44, 6), (408, 56, 5)):
        p.bird(bx, by, s)
    return p.done()


def company():
    """Five friends on a hilltop, looking out over the lands ahead."""
    p = Plate(31)
    p.sun(256, 118, 30, 52, 96)
    p.ridge([(-10, 172), (54, 124), (104, 156), (158, 118), (206, 160), (256, 146), (312, 162), (360, 114), (408, 152), (462, 116), (530, 168)], 205, 1.1, True, 200)
    p.hill(20, 492, 226, 34, 255, 1.6)
    base = 196

    def person(x, y, h, cloak=True, hood=False, wide=1.0):
        w = h * 0.23 * wide
        head = h * 0.095 * (1 + (wide - 1) * 0.35)
        p.shape([(x - w * 0.35, y), (x - w * 0.42, y - h * 0.40), (x + w * 0.42, y - h * 0.40), (x + w * 0.35, y)], 0, 255)
        p.d.line(p.pts([(x, y), (x, y - h * 0.30)]), fill=0, width=5)
        body = [(x - w * 0.50, y - h * 0.80), (x + w * 0.50, y - h * 0.80), (x + w * 0.46, y - h * 0.38), (x - w * 0.46, y - h * 0.38)]
        if cloak:
            body = [(x - w * 0.42, y - h * 0.83), (x + w * 0.42, y - h * 0.83), (x + w * 0.70, y - h * 0.45), (x + w * 0.84, y - h * 0.10),
                    (x + w * 0.2, y - h * 0.06), (x - w * 0.3, y - h * 0.09), (x - w * 0.74, y - h * 0.08), (x - w * 0.62, y - h * 0.45)]
        p.shape(body, 1.0, 255)
        if cloak:
            for k in (-0.38, -0.08, 0.25, 0.5):
                p.line([(x + w * k * 0.5, y - h * 0.72), (x + w * k * 1.2, y - h * 0.14)], 0.8, 0)
        cy = y - h * 0.83 - head
        p.d.ellipse(((x - head) * S, (cy - head) * S, (x + head) * S, (cy + head * 1.2) * S), fill=255)
        if hood:
            p.shape([(x - head * 1.5, cy + head * 1.7), (x - head * 1.15, cy - head * 0.4), (x + head * 0.1, cy - head * 1.8), (x + head * 1.2, cy - head * 0.3),
                     (x + head * 1.5, cy + head * 1.7)], 0.8, 255)
        return cy

    # the archer: bow across the back, arrows over the shoulder
    x = 150
    person(x, base + 11, 62, True, True)
    bow = [(x + 9 + 13 * math.sin(math.pi * t / 14), base + 10 - 58 * t / 14 * 1.0) for t in range(15)]
    p.line(bow, 1.7)
    p.line([bow[0], bow[-1]], 0.6, 220)
    for k in range(4):
        p.line([(x - 4 + k * 2, base - 32), (x - 9 + k * 2.2, base - 53 - k)], 0.9)
        p.line([(x - 10 + k * 2.2, base - 50 - k), (x - 7 + k * 2.2, base - 53 - k)], 0.8)
    # the dwarf: broad, an axe on the shoulder
    x = 201
    person(x, base + 4, 50, True, False, 1.75)
    p.line([(x - 5, base - 45), (x - 10, base - 47), (x - 13, base - 55)], 2.0)
    p.line([(x + 5, base - 45), (x + 10, base - 47), (x + 13, base - 55)], 2.0)
    p.line([(x + 9, base - 18), (x + 26, base - 60)], 2.0)
    p.shape([(x + 22, base - 60), (x + 26, base - 63), (x + 39, base - 63), (x + 36, base - 54), (x + 33, base - 47), (x + 24, base - 54)], 1, 255)
    # you, in the middle, with the banner
    x = 256
    p.line([(x + 17, base + 1), (x + 17, base - 118)], 1.9)
    flag = [(x + 18, base - 115)] + [(x + 18 + 48 * t / 12, base - 114 + 4 * math.sin(t / 12 * 7)) for t in range(1, 13)] + \
           [(x + 55, base - 98)] + [(x + 18 + 48 * t / 12, base - 82 + 4 * math.sin(t / 12 * 7)) for t in range(12, -1, -1)]
    p.shape(flag, 1.4)
    p.hatch([(x + 18, base - 90), (x + 66, base - 88), (x + 66, base - 78), (x + 18, base - 80)], 0, 2.4, 0.6, 180)
    cx, cy = x + 37, base - 98
    star = [(cx + (9 if i % 2 == 0 else 3.4) * math.sin(math.pi * i / 4), cy - (9 if i % 2 == 0 else 3.4) * math.cos(math.pi * i / 4)) for i in range(8)]
    p.shape(star, 0.8, 255)
    p.shape([(x + 14, base - 118), (x + 17, base - 126), (x + 20, base - 118)], 0.8, 255)
    person(x, base, 74)
    p.line([(x + 6, base - 48), (x + 16, base - 44)], 2.4)
    p.line([(x - 11, base - 57), (x + 9, base - 16)], 1.6, 0)
    p.line([(x - 13, base - 61), (x - 17, base - 69)], 2.2)
    p.line([(x - 18, base - 60), (x - 9, base - 64)], 1.7)
    # the mage: hood and staff
    x = 318
    person(x, base + 4, 68, True, True)
    p.line([(x + 17, base + 6), (x + 15, base - 78)], 1.8)
    p.line([(x + 15, base - 78), (x + 8, base - 84), (x + 10, base - 93), (x + 19, base - 94), (x + 23, base - 86)], 1.5)
    p.d.ellipse(((x + 11.5) * S, (base - 90) * S, (x + 18.5) * S, (base - 83) * S), fill=255)
    for i in range(8):
        a = i * math.pi / 4
        p.line([(x + 15 + math.cos(a) * 14, base - 87 + math.sin(a) * 14), (x + 15 + math.cos(a) * 19, base - 87 + math.sin(a) * 19)], 0.8, 200)
    p.line([(x + 7, base - 42), (x + 16, base - 38)], 2.2)
    # the shield bearer and the wolf at heel
    x = 372
    person(x, base + 11, 68)
    sh = [(x - 2, base - 32), (x + 9, base - 37), (x + 20, base - 32), (x + 19, base - 12), (x + 9, base + 1), (x - 1, base - 12)]
    p.shape(sh, 1.7)
    p.line([(x + 9, base - 35), (x + 9, base - 1)], 0.9)
    p.line([(x - 1, base - 22), (x + 19, base - 22)], 0.9)
    p.line([(x - 10, base - 28), (x - 16, base + 8)], 1.7)
    p.line([(x - 15, base - 26), (x - 5, base - 25)], 1.4)
    wx, wy = 418, base + 17
    p.shape([(wx - 16, wy - 24), (wx - 11, wy - 30), (wx - 9, wy - 37), (wx - 6, wy - 31), (wx - 3, wy - 36), (wx - 1, wy - 28), (wx + 3, wy - 20), (wx + 9, wy - 9),
             (wx + 11, wy), (wx + 19, wy - 3), (wx + 23, wy - 9), (wx + 22, wy + 1), (wx + 12, wy + 4), (wx - 7, wy + 4), (wx - 6, wy - 12), (wx - 9, wy - 20), (wx - 15, wy - 20)], 0.8, 255)
    p.grass(120, 420, 214, 30, 7)
    p.ground(110, 410, 216, 26)
    for bx, by, s in ((118, 60, 8), (138, 50, 6), (400, 64, 6)):
        p.bird(bx, by, s)
    return p.done()


# ---- the lands: one scene a climate (JourneyStory.lua's St.CLIMATE), and the plates of the Journey's pages

def leafy(p, x, y, h, spread=0.62, ink=255):
    """A broad old tree: a forked trunk and a crown of leaf clumps, its right side in shade."""
    r, w = p.r, h * 0.085
    p.shape([(x - w * 1.7, y), (x - w, y - h * 0.12), (x - w * 0.8, y - h * 0.5), (x + w * 0.8, y - h * 0.5), (x + w, y - h * 0.12), (x + w * 1.9, y)], 1.2, 0, ink)
    p.hatch([(x, y - 1), (x + w * 0.1, y - h * 0.5), (x + w * 0.8, y - h * 0.5), (x + w, y - h * 0.12), (x + w * 1.6, y - 1)], 88, 2.0, 0.8, 210)
    cs = h * spread
    clumps = [(-0.55, -0.60, 0.30), (0.55, -0.62, 0.30), (-0.30, -0.78, 0.33), (0.32, -0.80, 0.32), (0.0, -0.92, 0.30), (0.02, -0.64, 0.34)]
    for cx, cy, cr in clumps:
        cx, cy, cr = x + cx * cs, y + cy * h, cr * cs
        n = max(9, int(cr / 1.9))
        ring = []
        for i in range(n * 4):
            a = 2 * math.pi * i / (n * 4)
            k = cr * (0.92 + 0.11 * abs(math.sin(a * n / 2)))
            ring.append((cx + math.cos(a) * k, cy + math.sin(a) * k * 0.82))
        p.shape(ring, 1.0, 0, ink)
        p.hatch([(cx + math.cos(a) * cr * 0.9, cy + math.sin(a) * cr * 0.74) for a in [math.radians(d) for d in range(-50, 121, 10)]] + [(cx + cr * 0.15, cy + cr * 0.2)],
                55, 2.6, 0.7, 190)
        for _ in range(int(cr / 2.2)):
            a, k = r.uniform(2.0, 5.0), r.uniform(0.15, 0.7)
            lx, ly = cx + math.cos(a) * cr * k, cy + math.sin(a) * cr * k * 0.8
            p.line([(lx - 2.4, ly), (lx - 1.2, ly + 1.6), (lx, ly), (lx + 1.2, ly + 1.6), (lx + 2.4, ly)], 0.6, 170)


def bare(p, x, y, h, lean=0.0, ink=255, seed=1):
    """A dead tree: a twisting trunk and branches like claws."""
    r = random.Random(seed)

    def limb(ax, ay, a, ln, w, deep):
        n, pts = 5, [(ax, ay)]
        for _ in range(n):
            a += r.uniform(-0.24, 0.24)
            ax, ay = ax + math.cos(a) * ln / n, ay + math.sin(a) * ln / n
            pts.append((ax, ay))
        p.line(pts, w, ink)
        if deep > 0:
            for k in range(3 if deep > 1 else 2):
                bx, by = pts[-1 - k] if k < len(pts) - 1 else pts[-1]
                limb(bx, by, a + (0.75 if k % 2 else -0.7) * r.uniform(0.6, 1.25), ln * r.uniform(0.5, 0.74), max(0.6, w * 0.58), deep - 1)
    w = h * 0.055
    p.shape([(x - w * 2.4, y + 2), (x - w, y - h * 0.10), (x - w * 0.8 + lean * h * 0.3, y - h * 0.44), (x + w * 0.8 + lean * h * 0.3, y - h * 0.44), (x + w * 1.1, y - h * 0.10),
             (x + w * 2.8, y + 2)], 1.2, ink, ink)
    for k in (-0.35, 0.15, 0.55):  # the grain of the bark
        q = [(x + k * w * 1.5 + lean * h * 0.3 * u + r.uniform(-0.5, 0.5), y - h * 0.42 * u) for u in (0.06, 0.25, 0.45, 0.65, 0.85)]
        p.d.line(p.pts(q), fill=0, width=3)
    tx, ty = x + lean * h * 0.3, y - h * 0.42
    limb(tx, ty, -math.pi / 2 + lean, h * 0.36, w * 1.1, 2)
    limb(tx - w * 0.4, ty + h * 0.04, -math.pi * 0.78, h * 0.30, w * 0.75, 2)
    limb(tx + w * 0.4, ty + h * 0.02, -math.pi * 0.22, h * 0.32, w * 0.75, 2)


def palm(p, x, y, h, lean=0.18, ink=255):
    top = (x + lean * h, y - h)
    trunk = [(x + lean * h * (t / 12) ** 1.6, y - h * t / 12) for t in range(13)]
    w = h * 0.035
    p.shape([(a - w * (1.5 - i / 14), b) for i, (a, b) in enumerate(trunk)] + [(a + w * (1.5 - i / 14), b) for i, (a, b) in reversed(list(enumerate(trunk)))], 1.0, 0, ink)
    for a, b in trunk[1:]:
        p.line([(a - w, b + 1), (a, b + 2.4), (a + w, b + 1)], 0.6, 200)
    for a in (-165, -140, -112, -78, -45, -18, 8, 172):
        d, ln = math.radians(a), h * p.r.uniform(0.40, 0.5)
        rib = [(top[0] + math.cos(d) * ln * t / 8, top[1] + math.sin(d) * ln * t / 8 + ln * 0.62 * (t / 8) ** 2) for t in range(9)]
        p.line(rib, 1.1, ink)
        for i, (bx, by) in enumerate(rib[1:], 1):
            f = ln * 0.17 * math.sin(math.pi * min(1, i / 8.5))
            p.line([(bx, by), (bx + math.cos(d) * 3, by + f)], 0.8, 225)
            p.line([(bx, by), (bx + math.cos(d) * 4.5, by - f * 0.35)], 0.7, 200)


def moon(p, x, y, r, full=False):
    if full:
        p.shape([(x + r * math.cos(t / 24 * math.pi), y + r * math.sin(t / 24 * math.pi)) for t in range(48)], 1.2)
        for a, b, c in ((-0.35, -0.2, 0.22), (0.3, 0.25, 0.28), (0.25, -0.45, 0.14), (-0.3, 0.45, 0.13)):
            q = [(x + a * r + c * r * math.cos(t), y + b * r + c * r * math.sin(t)) for t in [i * math.pi / 8 for i in range(16)]]
            p.shape(q, 0.6, 0, 170)
            p.hatch(q, 60, 1.8, 0.5, 130)
        return
    q = [(x + r * math.cos(math.radians(a)), y + r * math.sin(math.radians(a))) for a in range(40, 321, 8)]
    q += [(x + r * 0.47 + r * 0.82 * math.cos(math.radians(a)), y + r * 0.82 * math.sin(math.radians(a))) for a in range(308, 51, -8)]
    p.shape(q, 1.1)
    p.hatch(q, 70, 2.6, 0.6, 170)


def cloud(p, x, y, w, ink=170):
    pts = [(x + w * t / 24, y - w * 0.11 * abs(math.sin(t / 24 * math.pi * 3.5)) - w * 0.07 * math.sin(t / 24 * math.pi)) for t in range(25)]
    p.line(pts, 0.8, ink)
    p.line([(x + w * 0.08, y + 3), (x + w * 0.6, y + 3)], 0.6, int(ink * 0.75))
    p.line([(x + w * 0.35, y + 6), (x + w * 0.9, y + 6)], 0.6, int(ink * 0.6))


def water(p, x0, x1, y0, y1, n, ink=180):
    for _ in range(n):
        x, y = p.r.uniform(x0, x1), p.r.uniform(y0, y1)
        ln = 7 + (y - y0) / max(1, y1 - y0) * 22
        p.line([(x - ln, y), (x - ln / 2, y - 1.2), (x, y), (x + ln / 2, y - 1.2), (x + ln, y)], 0.7, ink)


def block(p, x0, x1, y0, y1, shade=0.62, w=1.1, bricks=0):
    """A wall or a tower's side seen flat, its right part in shade."""
    p.shape([(x0, y0), (x1, y0), (x1, y1), (x0, y1)], w)
    m = x0 + (x1 - x0) * shade
    p.hatch([(m, y0), (x1, y0), (x1, y1), (m, y1)], 90, 2.2, 0.7, 200)
    for _ in range(bricks):
        x, y = p.r.uniform(x0 + 2, m - 6), p.r.uniform(y0 + 4, y1 - 3)
        p.line([(x, y), (x + 5, y)], 0.6, 160)


def crenels(p, x0, x1, y, n, h=4):
    s = (x1 - x0) / (2 * n - 1)
    for i in range(n):
        a = x0 + i * 2 * s
        p.shape([(a, y + 1), (a, y - h), (a + s, y - h), (a + s, y + 1)], 0.9)


def stones(p, spots):
    for x, y, s in spots:
        q = [(x - s, y), (x - s * 0.8, y - s * 0.55), (x - s * 0.1, y - s * 0.8), (x + s * 0.7, y - s * 0.5), (x + s, y)]
        p.shape(q, 1.0)
        p.hatch([(x + s * 0.1, y), (x, y - s * 0.75), (x + s * 0.7, y - s * 0.5), (x + s, y)], 60, 1.9, 0.6, 200)


def forest():
    p = Plate(41)
    p.sun(262, 104, 17, 36, 58)
    p.ridge([(-10, 170), (80, 126), (150, 156), (230, 118), (300, 150), (370, 120), (440, 152), (530, 128)], 205, 1.0, True, 170)
    p.hill(-60, 580, 200, 14, 220)
    for x, y, h in ((210, 200, 34), (226, 202, 42), (300, 201, 38), (316, 203, 30), (196, 203, 26), (332, 200, 24)):
        p.pine(x, y, h, 210)
    # a cottage at the edge of the trees, smoke from its chimney
    p.shape([(246, 204), (246, 184), (278, 184), (278, 204)], 1.1)
    p.shape([(240, 186), (250, 166), (274, 166), (284, 186)], 1.2)
    p.hatch([(240, 186), (250, 166), (274, 166), (284, 186)], 74, 2.4, 0.7, 200)
    p.shape([(258, 204), (258, 192), (265, 192), (265, 204)], 0.9, 200)
    p.shape([(269, 189), (274, 189), (274, 195), (269, 195)], 0.8)
    p.shape([(268, 168), (268, 158), (273, 158), (273, 168)], 1.0)
    p.line([(270 + 4 * math.sin(i / 2.4) * i / 12, 156 - i * 3.4) for i in range(14)], 0.8, 170)
    p.hill(-60, 580, 218, 12)
    leafy(p, 112, 226, 128)
    leafy(p, 408, 228, 138)
    leafy(p, 58, 232, 92, 0.6)
    leafy(p, 462, 232, 96, 0.6)
    for a, b in (((250, 206), (214, 262)), ((272, 206), (284, 262))):
        p.line([a, ((a[0] + b[0]) / 2 + 9, (a[1] + b[1]) / 2 - 4), b], 1.0, 230, 0.3)
    # a stag watching the road
    sx, sy = 338, 226
    p.shape([(sx - 14, sy - 17), (sx - 4, sy - 19), (sx + 8, sy - 18), (sx + 13, sy - 27), (sx + 18, sy - 31), (sx + 25, sy - 27), (sx + 19, sy - 24), (sx + 15, sy - 14), (sx + 8, sy - 10),
             (sx - 10, sy - 9), (sx - 15, sy - 11)], 0.8, 255)
    for lx in (-12, -8, 6, 10):
        p.line([(sx + lx, sy - 11), (sx + lx + 0.5, sy)], 1.3)
    for k in (-1, 1):
        p.line([(sx + 18, sy - 31), (sx + 18 + k * 6, sy - 38), (sx + 18 + k * 7, sy - 46)], 1.0)
        p.line([(sx + 18 + k * 5, sy - 37), (sx + 18 + k * 11, sy - 41)], 0.9)
    p.grass(90, 420, 230, 34)
    p.ground(110, 400, 222, 20)
    for x, y, s in ((300, 46, 7), (318, 38, 5), (334, 50, 5)):
        p.bird(x, y, s)
    return p.done()


def snow():
    p = Plate(43)
    r = p.r
    p.ridge([(-10, 160), (46, 86), (84, 116), (150, 34), (206, 104), (240, 78), (300, 128), (352, 52), (408, 110), (456, 66), (530, 140)], 196, 1.4, True, 240)
    p.hill(-60, 300, 194, 18, 230)
    p.hill(200, 580, 196, 24, 230)
    # a hall half under the snow, its windows lit
    hx, hy = 262, 206
    p.shape([(hx - 34, hy), (hx - 34, hy - 22), (hx + 34, hy - 22), (hx + 34, hy)], 1.2)
    p.shape([(hx - 42, hy - 20), (hx - 24, hy - 52), (hx + 26, hy - 52), (hx + 42, hy - 20)], 1.4)
    p.line([(hx - 40, hy - 22), (hx - 30, hy - 26), (hx - 14, hy - 22), (hx + 4, hy - 27), (hx + 20, hy - 22), (hx + 38, hy - 25)], 0.9, 220)
    p.shape([(hx - 6, hy), (hx - 6, hy - 13), (hx, hy - 17), (hx + 6, hy - 13), (hx + 6, hy)], 1.0, 220)
    for wx in (-24, 17):
        p.shape([(hx + wx, hy - 7), (hx + wx, hy - 15), (hx + wx + 8, hy - 15), (hx + wx + 8, hy - 7)], 1.0, 230)
        p.d.line(p.pts([(hx + wx + 4, hy - 15), (hx + wx + 4, hy - 7)]), fill=0, width=4)
    p.shape([(hx + 14, hy - 50), (hx + 14, hy - 66), (hx + 22, hy - 66), (hx + 22, hy - 50)], 1.1)
    p.line([(hx + 18 + 6 * math.sin(i / 2.6) * i / 12, hy - 68 - i * 4) for i in range(14)], 0.9, 170)
    p.hill(-60, 580, 218, 10)
    for x, y, h in ((60, 224, 86), (92, 220, 60), (34, 228, 62), (124, 216, 38), (420, 222, 78), (452, 226, 96), (394, 216, 44), (482, 228, 66), (174, 210, 24), (344, 210, 28), (360, 212, 22)):
        p.pine(x, y, h)
        for k in (0.35, 0.62, 0.9):  # snow lying on the boughs
            p.line([(x - h * 0.18 * k, y - h * (1 - k) + 1), (x + h * 0.05, y - h * (1 - k) - 1)], 1.8, 0)
    # tracks leading to the door
    for i in range(12):
        t = i / 11
        x, y = hx - 2 - 46 * t * t, hy + 6 + 40 * t
        p.d.ellipse(((x + (3 if i % 2 else -3) * (0.6 + t)) * S - 4 - 6 * t, y * S - 3, (x + (3 if i % 2 else -3) * (0.6 + t)) * S + 4 + 6 * t, y * S + 3 + 4 * t), fill=200)
    for _ in range(90):
        x, y, s = r.uniform(30, 482), r.uniform(12, 214), r.choice((0.7, 0.9, 1.3))
        p.d.ellipse((x * S - s * 2.4, y * S - s * 2.4, x * S + s * 2.4, y * S + s * 2.4), fill=190)
    p.ground(80, 430, 222, 14, 110)
    return p.done()


def gloom():
    p = Plate(47)
    moon(p, 300, 66, 30, True)
    cloud(p, 306, 84, 74, 200)
    cloud(p, 226, 60, 60, 160)
    p.ridge([(-10, 176), (70, 140), (140, 166), (220, 146), (300, 168), (390, 138), (460, 164), (530, 146)], 205, 1.0, False, 170)
    p.hill(130, 420, 200, 26)
    # a chapel on the hill, its spire leaning a little
    cx, cy = 262, 178
    block(p, cx - 26, cx + 14, cy - 22, cy + 4, 0.6, 1.2, 5)
    p.shape([(cx - 31, cy - 21), (cx - 20, cy - 42), (cx + 10, cy - 42), (cx + 18, cy - 21)], 1.2)
    p.hatch([(cx - 31, cy - 21), (cx - 20, cy - 42), (cx + 10, cy - 42), (cx + 18, cy - 21)], 78, 2.4, 0.7, 200)
    block(p, cx + 12, cx + 28, cy - 50, cy + 4, 0.55, 1.2, 4)
    p.shape([(cx + 9, cy - 49), (cx + 22, cy - 86), (cx + 31, cy - 49)], 1.2)
    p.hatch([(cx + 21, cy - 49), (cx + 22, cy - 84), (cx + 31, cy - 49)], 80, 1.8, 0.7, 230)
    p.line([(cx + 22, cy - 86), (cx + 22, cy - 97)], 1.2)
    p.line([(cx + 18, cy - 93), (cx + 26, cy - 93)], 1.0)
    p.shape([(cx + 17, cy - 34), (cx + 17, cy - 41), (cx + 20, cy - 45), (cx + 23, cy - 41), (cx + 23, cy - 34)], 0.8, 240)
    p.shape([(cx - 12, cy + 4), (cx - 12, cy - 9), (cx - 7, cy - 14), (cx - 2, cy - 9), (cx - 2, cy + 4)], 0.9, 210)
    p.hill(-60, 300, 212, 18)
    p.hill(240, 600, 214, 20)
    # the graves
    for x, y, s, kind in ((168, 214, 15, 0), (196, 208, 12, 1), (222, 216, 14, 0), (314, 212, 13, 1), (342, 216, 16, 0), (290, 222, 15, 2), (250, 224, 13, 0), (150, 228, 14, 1), (372, 228, 14, 0)):
        t = p.r.uniform(-2, 2)
        if kind == 1:
            p.line([(x, y), (x + t, y - s * 1.7)], 2.2)
            p.line([(x - s * 0.5 + t, y - s * 1.15), (x + s * 0.5 + t, y - s * 1.2)], 2.0)
            continue
        q = [(x - s * 0.5, y)] + [(x + t + s * 0.5 * math.cos(a), y - s - s * 0.42 * math.sin(a)) for a in [math.pi - i * math.pi / 8 for i in range(9)]] + [(x + s * 0.5, y)]
        p.shape(q, 1.2)
        p.hatch([(x + s * 0.1, y), (x + s * 0.12 + t, y - s * 1.3), (x + s * 0.5 + t, y - s), (x + s * 0.5, y)], 84, 1.7, 0.7, 220)
        p.line([(x - s * 0.25 + t, y - s * 0.9), (x + t, y - s * 0.9)], 0.7, 190)
        p.line([(x - s * 0.25 + t, y - s * 0.65), (x + t * 0.8, y - s * 0.65)], 0.7, 170)
    bare(p, 84, 226, 150, 0.12, seed=5)
    bare(p, 434, 230, 164, -0.14, seed=9)
    bare(p, 488, 224, 90, -0.1, 210, 14)
    # crows and an iron fence
    for x in range(110, 150, 8):
        p.line([(x, 238), (x, 220), (x + 0.1, 217)], 1.1)
    p.line([(106, 225), (150, 225)], 0.9)
    p.line([(106, 234), (150, 234)], 0.9)
    for x, y, s in ((196, 40, 8), (214, 52, 6), (180, 58, 6), (362, 110, 6)):
        p.bird(x, y, s)
    for y in (206, 219, 232):
        for _ in range(5):
            x = p.r.uniform(100, 420)
            p.line([(x + i * 6, y + 1.6 * math.sin(i / 2.0)) for i in range(int(p.r.uniform(6, 13)))], 0.6, 130)
    p.grass(120, 400, 234, 22)
    return p.done()


def plains():
    p = Plate(53)
    p.sun(176, 112, 24, 44, 78)
    cloud(p, 268, 58, 86)
    cloud(p, 356, 84, 62, 140)
    p.ridge([(-10, 178), (90, 156), (180, 168), (270, 150), (370, 164), (450, 148), (530, 166)], 200, 1.0, True, 160)
    p.hill(-60, 330, 196, 12, 220)
    p.hill(200, 600, 200, 18, 230)
    # a windmill over the fields
    mx, my = 338, 188
    p.shape([(mx - 15, my + 4), (mx - 9, my - 46), (mx + 9, my - 46), (mx + 15, my + 4)], 1.4)
    p.hatch([(mx + 3, my + 4), (mx + 2, my - 46), (mx + 9, my - 46), (mx + 15, my + 4)], 88, 2.1, 0.7, 210)
    p.shape([(mx - 12, my - 45), (mx, my - 62), (mx + 12, my - 45)], 1.3)
    p.shape([(mx - 4, my + 4), (mx - 4, my - 9), (mx + 4, my - 9), (mx + 4, my + 4)], 1.0, 210)
    hub = (mx, my - 48)
    for a in (22, 112, 202, 292):
        d = math.radians(a)
        ux, uy, vx, vy = math.cos(d), math.sin(d), -math.sin(d), math.cos(d)
        q = [(hub[0] + ux * a1 + vx * b1, hub[1] + uy * a1 + vy * b1) for a1, b1 in ((10, 0), (44, 0), (44, 9), (12, 9))]
        p.shape(q, 0.9)
        for k in range(1, 6):
            s = 10 + 34 * k / 6
            p.line([(hub[0] + ux * s, hub[1] + uy * s), (hub[0] + ux * s + vx * 9, hub[1] + uy * s + vy * 9)], 0.6, 210)
        p.line([hub, (hub[0] + ux * 46, hub[1] + uy * 46)], 1.5)
    p.d.ellipse(((hub[0] - 3) * S, (hub[1] - 3) * S, (hub[0] + 3) * S, (hub[1] + 3) * S), fill=255)
    # a barn and its fence
    p.shape([(386, 200), (386, 182), (418, 182), (418, 200)], 1.1)
    p.shape([(381, 184), (392, 166), (412, 166), (423, 184)], 1.2)
    p.hatch([(381, 184), (392, 166), (412, 166), (423, 184)], 80, 2.2, 0.7, 210)
    p.hill(-60, 580, 222, 14)
    # rows of wheat running to the horizon
    for i in range(15):
        x = 60 + i * 26
        p.line([(256 + (x - 256) * 0.45, 211), (256 + (x - 256) * 1.2, 248)], 0.7, 170)
    for _ in range(120):
        y = p.r.uniform(216, 244)
        x = p.r.uniform(80, 432)
        h = 5 + (y - 214) * 0.32
        p.line([(x, y), (x + 1.4, y - h)], 0.8, 230)
        for k in range(3):
            p.line([(x + 1.2, y - h * (0.6 + k * 0.17)), (x + 3.4, y - h * (0.74 + k * 0.17))], 0.7, 230)
            p.line([(x + 1.2, y - h * (0.6 + k * 0.17)), (x - 0.8, y - h * (0.74 + k * 0.17))], 0.7, 230)
    # a scarecrow keeping watch
    sx, sy = 122, 232
    p.line([(sx, sy), (sx, sy - 58)], 2.0)
    p.line([(sx - 24, sy - 42), (sx + 24, sy - 44)], 1.8)
    p.shape([(sx - 22, sy - 46), (sx + 22, sy - 48), (sx + 19, sy - 37), (sx + 9, sy - 38), (sx + 12, sy - 16), (sx + 4, sy - 20), (sx, sy - 14), (sx - 5, sy - 19), (sx - 12, sy - 15), (sx - 9, sy - 37),
             (sx - 19, sy - 35)], 1.2)
    p.hatch([(sx, sy - 47), (sx + 9, sy - 38), (sx + 12, sy - 16), (sx, sy - 14)], 82, 2.2, 0.7, 200)
    p.d.ellipse(((sx - 6) * S, (sy - 62) * S, (sx + 6) * S, (sy - 48) * S), fill=0, outline=255, width=5)
    p.shape([(sx - 12, sy - 58), (sx - 5, sy - 60), (sx - 1, sy - 73), (sx + 6, sy - 60), (sx + 12, sy - 57)], 1.1, 200)
    for x, y, s in ((92, 74, 7), (108, 62, 6), (72, 92, 5)):
        p.bird(x, y, s)
    return p.done()


def desert():
    p = Plate(59)
    p.sun(346, 86, 26, 52, 86)

    def mesa(x0, x1, top, base, ink=255):
        w = x1 - x0
        q = [(x0 - w * 0.22, base), (x0 - w * 0.06, base - (base - top) * 0.45), (x0, top + 6), (x0 + w * 0.05, top), (x0 + w * 0.4, top - 2), (x0 + w * 0.7, top + 2), (x1 - w * 0.03, top), (x1, top + 7),
             (x1 + w * 0.08, base - (base - top) * 0.42), (x1 + w * 0.26, base)]
        p.shape(q, 1.3, 0, ink)
        for k in range(int(w / 6)):
            x = x0 + 3 + k * 6 + p.r.uniform(-1.5, 1.5)
            p.line([(x, top + p.r.uniform(5, 10)), (x + p.r.uniform(-1.5, 1.5), top + (base - top) * p.r.uniform(0.3, 0.55))], 0.7, int(ink * 0.75))
        p.hatch([(x0 + w * 0.62, top + 3), (x1, top + 7), (x1 + w * 0.08, base - (base - top) * 0.42), (x1 + w * 0.26, base), (x0 + w * 0.76, base)], 70, 2.7, 0.7, int(ink * 0.8))
        for t in (0.24, 0.42):
            y = top + (base - top) * t
            p.line([(x0 - w * 0.03, y), (x0 + w * 0.3, y + 1.5), (x0 + w * 0.6, y - 0.5)], 0.6, int(ink * 0.65))
    mesa(44, 116, 96, 192)
    mesa(150, 182, 122, 190, 220)
    mesa(410, 462, 118, 194)
    mesa(218, 300, 142, 192, 190)
    p.hill(-60, 300, 204, 16)
    p.hill(200, 600, 208, 18)
    p.hill(-60, 580, 228, 14)
    # a road of bones: ribs of something very old
    for i in range(7):
        x, h = 300 + i * 11, 30 * math.sin(math.pi * (i + 1.2) / 8.6)
        p.line([(x, 226), (x - 6, 226 - h * 0.7), (x + 1, 226 - h * 1.15), (x + 9, 226 - h * 1.05)], 2.2)
    p.line([(292, 227), (384, 224)], 1.8)
    p.shape([(272, 228), (270, 218), (277, 211), (288, 213), (293, 221), (290, 228), (282, 227), (279, 231)], 1.4)
    p.d.ellipse((279 * S, 216 * S, 284.5 * S, 222 * S), fill=235)
    p.line([(275, 211), (270, 203), (262, 201)], 1.6)

    def cactus(x, y, h):
        w = h * 0.10

        def limb(pts, lw):
            p.line(pts, lw + 1.6, 255)
            p.line(pts, lw - 1.0, 0)
            p.line(pts, 0.7, 200)
        limb([(x, y - h * 0.42), (x - h * 0.24, y - h * 0.44), (x - h * 0.25, y - h * 0.74)], w * 1.3)
        limb([(x, y - h * 0.30), (x + h * 0.25, y - h * 0.34), (x + h * 0.26, y - h * 0.62)], w * 1.3)
        limb([(x, y), (x, y - h)], w * 2)
    cactus(128, 236, 78)
    cactus(438, 236, 60)
    cactus(196, 214, 26)
    stones(p, ((92, 238, 11), (160, 240, 8), (412, 238, 8), (238, 236, 6)))
    for i in range(9):
        y = 212 + i * 4
        x = p.r.uniform(130, 360)
        p.line([(x + k * 8, y + 1.5 * math.sin(k)) for k in range(int(p.r.uniform(5, 10)))], 0.6, 150)
    for x, y, s in ((222, 62, 9), (244, 74, 7), (206, 80, 6)):
        p.bird(x, y, s)
    return p.done()


def jungle():
    p = Plate(61)
    p.sun(256, 78, 18, 40, 60)
    p.ridge([(-10, 170), (60, 132), (130, 160), (210, 140), (300, 158), (380, 128), (460, 156), (530, 140)], 205, 1.0, False, 170)
    # a stepped temple with a stair up its face
    cx, base = 256, 206
    for i, (w, h) in enumerate(((96, 20), (74, 18), (54, 17), (36, 16))):
        y = base - sum((20, 18, 17, 16)[:i])
        block(p, cx - w, cx + w, y - h, y, 0.66, 1.2, 8)
        p.line([(cx - w - 3, y - h), (cx + w + 3, y - h)], 1.6)
    y = base - 71
    block(p, cx - 20, cx + 20, y - 20, y, 0.66, 1.2)
    p.shape([(cx - 25, y - 19), (cx - 19, y - 28), (cx + 19, y - 28), (cx + 25, y - 19)], 1.2)
    p.shape([(cx - 6, y), (cx - 6, y - 13), (cx + 6, y - 13), (cx + 6, y)], 1.0, 230)
    p.shape([(cx - 9, y), (cx + 9, y), (cx + 17, base), (cx - 17, base)], 1.2)
    for i in range(17):
        t = i / 17
        w = 9 + 8 * t
        p.line([(cx - w, y + (base - y) * t), (cx + w, y + (base - y) * t)], 0.7, 220)
    # vines down the steps
    for x, y0, n in ((178, 186, 6), (206, 168, 8), (322, 168, 8), (340, 186, 5), (292, 151, 7)):
        p.line([(x + 2.4 * math.sin(i), y0 + i * 3.4) for i in range(n)], 1.0, 230)
        for i in range(1, n, 2):
            p.line([(x + 2.4 * math.sin(i), y0 + i * 3.4), (x + 5 + 2 * math.sin(i), y0 + i * 3.4 + 2)], 1.2, 230)
    p.hill(-60, 580, 222, 10)
    palm(p, 92, 230, 124, 0.22)
    palm(p, 52, 236, 88, -0.10)
    palm(p, 420, 230, 130, -0.20)
    palm(p, 470, 236, 92, 0.08)
    palm(p, 136, 222, 66, 0.12, 220)
    palm(p, 372, 222, 62, -0.14, 220)

    def fern(x, y, h):
        for a in (-158, -130, -105, -76, -50, -24):
            d = math.radians(a)
            rib = [(x + math.cos(d) * h * t / 7, y + math.sin(d) * h * t / 7 + h * 0.4 * (t / 7) ** 2) for t in range(8)]
            p.line(rib, 1.0)
            for i, (bx, by) in enumerate(rib[1:], 1):
                f = h * 0.16 * (1 - i / 9)
                p.line([(bx, by), (bx + math.cos(d) * 2 - 1, by + f)], 0.8, 230)
                p.line([(bx, by), (bx + math.cos(d) * 2 + 1, by - f * 0.7)], 0.8, 230)
    for x, y, h in ((150, 240, 26), (196, 238, 20), (318, 240, 22), (366, 242, 28), (110, 246, 24), (404, 246, 24)):
        fern(x, y, h)
    p.ground(180, 340, 216, 12)
    for x, y, s in ((330, 58, 8), (350, 48, 6), (182, 66, 7)):
        p.bird(x, y, s)
    return p.done()


def swamp():
    p = Plate(67)
    moon(p, 352, 62, 18)
    cloud(p, 170, 56, 80, 130)
    p.ridge([(-10, 172), (110, 152), (220, 166), (330, 150), (430, 164), (530, 154)], 190, 0.9, False, 130)
    for x, h in ((190, 34), (208, 44), (232, 30), (276, 40), (296, 32), (330, 36)):
        bare(p, x, 186, h, p.r.uniform(-0.2, 0.2), 150, int(x))
    p.line([(30, 188), (482, 188)], 0.8, 170)
    water(p, 60, 450, 194, 244, 46)
    # a hut on stilts, a lamp by its door, a plank walk
    hx, hy = 262, 176
    for x in (-30, -12, 10, 28):
        p.line([(hx + x, hy), (hx + x * 1.12, hy + 34)], 2.0)
    p.line([(hx - 30, hy + 8), (hx + 6, hy + 28)], 1.0)
    p.shape([(hx - 40, hy), (hx + 40, hy), (hx + 40, hy + 5), (hx - 40, hy + 5)], 1.2)
    p.shape([(hx - 28, hy), (hx - 26, hy - 28), (hx + 26, hy - 28), (hx + 28, hy)], 1.2)
    p.hatch([(hx + 10, hy), (hx + 10, hy - 28), (hx + 26, hy - 28), (hx + 28, hy)], 90, 2.0, 0.7, 210)
    p.shape([(hx - 40, hy - 22), (hx - 10, hy - 56), (hx + 8, hy - 58), (hx + 40, hy - 22), (hx + 22, hy - 26), (hx, hy - 23), (hx - 20, hy - 26)], 1.4)
    p.hatch([(hx - 38, hy - 23), (hx - 10, hy - 55), (hx + 8, hy - 57), (hx + 38, hy - 23), (hx, hy - 25)], 76, 2.3, 0.8, 205)
    p.shape([(hx - 6, hy), (hx - 6, hy - 17), (hx + 5, hy - 17), (hx + 5, hy)], 1.0, 200)
    p.shape([(hx - 21, hy - 9), (hx - 21, hy - 17), (hx - 13, hy - 17), (hx - 13, hy - 9)], 0.9, 235)
    p.line([(hx + 34, hy), (hx + 34, hy - 26), (hx + 42, hy - 26)], 1.2)
    p.shape([(hx + 39, hy - 24), (hx + 45, hy - 24), (hx + 45, hy - 16), (hx + 39, hy - 16)], 1.0, 225)
    for i in range(8):
        a = i * math.pi / 4
        p.line([(hx + 42 + 8 * math.cos(a), hy - 20 + 8 * math.sin(a)), (hx + 42 + 12 * math.cos(a), hy - 20 + 12 * math.sin(a))], 0.6, 170)
    # a punt tied under it
    p.shape([(304, 216), (314, 226), (352, 226), (366, 214), (350, 219), (316, 219)], 1.4)
    p.hatch([(330, 219), (330, 226), (352, 226), (366, 214)], 70, 1.8, 0.7, 210)
    p.line([(340, 218), (354, 186)], 1.4)

    def drowned(x, y, h, lean, seed):
        bare(p, x, y, h, lean, 255, seed)
        for a in (-1, -0.5, 0.5, 1):  # roots into the water
            p.line([(x + a * h * 0.05, y - h * 0.10), (x + a * h * 0.13, y - h * 0.03), (x + a * h * 0.17, y + 5)], 1.6)
        q = random.Random(seed + 1)
        for _ in range(12):  # moss
            mx, my = x + lean * h * 0.3 + q.uniform(-h * 0.34, h * 0.34), y - h * q.uniform(0.56, 0.80)
            p.line([(mx + math.sin(k) * 0.8, my + k * 2.4) for k in range(q.randint(4, 9))], 0.8, 190)
    drowned(96, 224, 170, 0.12, 21)
    drowned(432, 228, 176, -0.10, 33)
    for x0, x1, y in ((130, 190, 240), (380, 420, 242), (52, 84, 240), (206, 236, 246)):
        for _ in range(9):  # reeds and cattails
            x, h = p.r.uniform(x0, x1), p.r.uniform(18, 34)
            t = p.r.uniform(-3, 3)
            p.line([(x, y), (x + t * 0.4, y - h * 0.6), (x + t, y - h)], 0.9)
            if p.r.random() < 0.45:
                p.line([(x + t * 0.7, y - h * 0.82), (x + t, y - h)], 2.8)
    return p.done()


def city():
    p = Plate(71)
    p.sun(256, 88, 20, 48, 78)
    p.ridge([(-10, 160), (60, 110), (120, 146), (180, 104), (256, 140), (330, 100), (396, 144), (456, 106), (530, 156)], 205, 1.0, True, 150)

    def spire(x, w, h, base, roof, flag=False):
        block(p, x - w, x + w, base - h, base, 0.58, 1.2, 5)
        p.shape([(x - w - 3, base - h + 1), (x, base - h - roof), (x + w + 3, base - h + 1)], 1.2)
        p.hatch([(x, base - h), (x, base - h - roof + 2), (x + w + 3, base - h + 1)], 72, 1.9, 0.7, 230)
        p.shape([(x - 2, base - h * 0.62), (x - 2, base - h * 0.76), (x, base - h * 0.82), (x + 2, base - h * 0.76), (x + 2, base - h * 0.62)], 0.8, 230)
        if flag:
            top = base - h - roof
            p.line([(x, top), (x, top - 14)], 1.0)
            p.shape([(x, top - 14), (x + 14, top - 11), (x, top - 6)], 0.9, 210)
    for x, w, h, roof in ((150, 9, 40, 22), (362, 9, 44, 22), (190, 10, 56, 26), (322, 10, 58, 26), (226, 11, 70, 30), (288, 11, 72, 30)):
        spire(x, w, h, 192, roof, x in (190, 322))
    spire(257, 16, 84, 192, 40, True)
    for x in range(120, 400, 21):  # roofs behind the wall
        h = p.r.uniform(8, 18)
        p.shape([(x - 11, 186), (x - 11, 186 - h), (x, 178 - h), (x + 11, 186 - h), (x + 11, 186)], 1.0)
        p.hatch([(x, 186), (x, 178 - h), (x + 11, 186 - h), (x + 11, 186)], 76, 2.4, 0.6, 180)
    # the wall and its gate
    block(p, 60, 452, 180, 216, 0.985, 1.4, 60)
    crenels(p, 60, 452, 180, 27, 6)
    for x in (92, 420):
        block(p, x - 18, x + 18, 156, 220, 0.6, 1.4, 8)
        crenels(p, x - 20, x + 20, 156, 4, 7)
        p.shape([(x - 3, 190), (x - 3, 178), (x, 173), (x + 3, 178), (x + 3, 190)], 0.9, 235)
    for x in (222, 290):
        block(p, x - 15, x + 15, 148, 222, 0.6, 1.5, 7)
        crenels(p, x - 17, x + 17, 148, 4, 7)
        p.shape([(x - 7, 166), (x + 7, 166), (x + 7, 190), (x, 198), (x - 7, 190)], 1.1)
        p.shape([(x, 172), (x + 4, 179), (x, 187), (x - 4, 179)], 0.8, 235)
    q = [(238, 222), (238, 196)] + [(256 - 18 * math.cos(math.pi * i / 10), 196 - 18 * math.sin(math.pi * i / 10)) for i in range(1, 10)] + [(274, 196), (274, 222)]
    p.shape(q, 1.5)
    p.hatch(q, 90, 3.6, 0.9, 210)
    p.hatch(q, 0, 4.6, 0.8, 190)
    p.shape([(238, 222), (274, 222), (312, 262), (200, 262)], 1.1)
    for i in range(1, 7):
        t = i / 7
        p.line([(238 - 38 * t, 222 + 40 * t), (274 + 38 * t, 222 + 40 * t)], 0.7, 170)
    for x, y, h in ((44, 228, 46), (134, 226, 30), (376, 226, 32), (466, 228, 48), (152, 228, 22)):
        p.pine(x, y, h)
    p.grass(90, 200, 230, 14)
    p.grass(316, 430, 230, 14)
    for x, y, s in ((120, 62, 8), (140, 52, 6), (396, 66, 7), (412, 56, 5)):
        p.bird(x, y, s)
    return p.done()


def coast():
    p = Plate(73)
    p.sun(196, 118, 24, 48, 84)
    cloud(p, 300, 60, 84, 150)
    p.d.rectangle((0, 134 * S, W * S, H * S), fill=0)
    p.line([(20, 134), (490, 134)], 0.9, 200)
    for i in range(12):
        w = 26 - i * 1.2
        p.line([(196 - w + p.r.uniform(-4, 4), 138 + i * 4), (196 + w + p.r.uniform(-4, 4), 138 + i * 4)], 0.7, 180)
    water(p, 60, 420, 140, 214, 44, 150)
    # a ship under sail
    sx, sy = 254, 176
    p.shape([(sx - 40, sy - 14), (sx - 30, sy + 8), (sx + 28, sy + 8), (sx + 46, sy - 18), (sx + 28, sy - 10), (sx - 26, sy - 9)], 1.5)
    p.hatch([(sx - 34, sy - 2), (sx - 30, sy + 8), (sx + 28, sy + 8), (sx + 36, sy - 3)], 4, 2.4, 0.7, 220)
    p.line([(sx + 44, sy - 18), (sx + 64, sy - 28)], 1.4)
    for x, h, w in ((-20, 58, 15), (2, 74, 19), (25, 56, 14)):
        p.line([(sx + x, sy - 9), (sx + x, sy - h - 6)], 1.5)
        for k, (a, b, s) in enumerate(((0.16, 0.56, 1.0), (0.60, 0.94, 0.74))):
            y1, y0 = sy - h * a - 6, sy - h * b
            q = [(sx + x - w * s, y0), (sx + x + w * s, y0), (sx + x + w * s * 1.25 + 3, (y0 + y1) / 2), (sx + x + w * s * 1.1, y1), (sx + x - w * s * 1.0, y1), (sx + x - w * s * 0.75 + 3, (y0 + y1) / 2)]
            p.shape(q, 1.1)
            p.hatch([q[1], q[2], q[3], (sx + x + 3, y1), (sx + x + 4, y0)], 84, 2.4, 0.6, 180)
        p.shape([(sx + x, sy - h - 6), (sx + x + 10, sy - h - 9), (sx + x, sy - h - 12)], 0.8, 220)
    p.line([(sx + 25, sy - 60), (sx + 62, sy - 27)], 0.8, 200)
    p.line([(sx - 20, sy - 62), (sx - 40, sy - 14)], 0.8, 200)
    for x in (-24, -10, 4, 18):
        p.line([(sx + x - 12, sy + 12), (sx + x, sy + 10), (sx + x + 12, sy + 13)], 0.8, 210)
    # the headland and its light
    cliff = [(520, 118), (452, 120), (412, 130), (392, 152), (398, 176), (372, 196), (366, 214), (340, 226), (330, 246), (520, 256)]
    p.shape(cliff, 1.5)
    p.hatch([(392, 152), (412, 130), (430, 150), (424, 190), (400, 236), (334, 246), (340, 226), (366, 214), (372, 196), (398, 176)], 74, 3.2, 0.8, 190)
    lx, ly = 440, 124
    p.shape([(lx - 13, ly), (lx - 8, ly - 62), (lx + 8, ly - 62), (lx + 13, ly)], 1.5)
    for a, b in ((0.14, 0.32), (0.5, 0.68)):
        w0, w1 = 13 - 5 * a, 13 - 5 * b
        p.shape([(lx - w0, ly - 62 * a), (lx - w1, ly - 62 * b), (lx + w1, ly - 62 * b), (lx + w0, ly - 62 * a)], 0.8, 150)
    p.shape([(lx - 11, ly - 62), (lx + 11, ly - 62), (lx + 11, ly - 66), (lx - 11, ly - 66)], 1.1)
    p.shape([(lx - 6, ly - 66), (lx - 6, ly - 77), (lx + 6, ly - 77), (lx + 6, ly - 66)], 1.1, 240)
    p.shape([(lx - 9, ly - 77), (lx, ly - 88), (lx + 9, ly - 77)], 1.2)
    for s in (-1, 1):
        for a in (-12, -4, 4, 12):
            d = math.radians(a)
            p.line([(lx + s * 14 * math.cos(d), ly - 71 + 14 * math.sin(d)), (lx + s * 52 * math.cos(d), ly - 71 + 52 * math.sin(d))], 0.7, 160)
    # the near shore
    p.hill(-80, 230, 244, 34)
    stones(p, ((150, 240, 13), (178, 244, 9), (122, 236, 9), (300, 244, 10)))
    palm(p, 74, 232, 92, 0.24)
    palm(p, 50, 238, 64, -0.16)
    p.grass(60, 170, 234, 14)
    for x, y, s in ((322, 92, 8), (344, 82, 6), (128, 70, 7), (146, 80, 5)):
        p.bird(x, y, s)
    return p.done()


def fire():
    p = Plate(79)
    # a burning mountain, its smoke bent over the land
    for k in range(5):
        pts = []
        for i in range(26):
            t = i / 25
            pts.append((262 + (k - 2) * 7 * (1 + t) + 150 * t ** 1.6 + 8 * math.sin(i * 0.9 + k), 70 - 58 * t ** 0.7 + 4 * math.cos(i * 0.8 + k * 2) + (k - 2) * 6 * t))
        p.line(pts, 1.0 if k % 2 else 1.4, 200 - 18 * abs(k - 2))
    for i in range(16):
        x, y = 262 + 22 * i / 3 * 1.9 + 8, 52 - i * 1.6
        s = 7 + i * 0.7
        p.line([(x + s * math.cos(a), y + s * 0.8 * math.sin(a)) for a in [j * 0.5 for j in range(-7, 2)]], 1.0, 190)
    p.ridge([(-10, 178), (60, 130), (112, 158), (170, 112), (210, 140), (244, 74), (252, 77), (262, 73), (272, 78), (282, 74), (326, 136), (372, 110), (418, 152), (464, 122), (530, 170)], 206, 1.5, True, 240)
    for a, b, sd in ((250, 0.10, 1), (262, -0.05, 2), (274, 0.18, 3)):  # lava down its sides
        r = random.Random(sd)
        x, y, q = a, 76, []
        while y < 176:
            q.append((x, y))
            x += r.uniform(-5, 5) + (a - 262) * 0.35 * 1.2
            y += 7
        p.line(q, 3.4)
        p.line(q, 1.4, 0)
    for i in range(18):
        a = math.radians(-150 + i * 7)
        r0, r1 = p.r.uniform(18, 26), p.r.uniform(32, 58)
        p.line([(262 + r0 * math.cos(a), 72 + r0 * math.sin(a)), (262 + r1 * math.cos(a), 74 + r1 * math.sin(a))], 0.8, 200)
    p.hill(-60, 300, 206, 16)
    p.hill(220, 580, 208, 14)
    # a dark iron gate in the rock, chains and a bridge over the fire
    gx, gy = 256, 214
    p.shape([(gx - 44, gy + 4), (gx - 38, gy - 34), (gx - 20, gy - 48), (gx + 22, gy - 48), (gx + 40, gy - 34), (gx + 46, gy + 4)], 1.5)
    p.hatch([(gx + 12, gy + 4), (gx + 14, gy - 48), (gx + 22, gy - 48), (gx + 40, gy - 34), (gx + 46, gy + 4)], 78, 2.3, 0.8, 210)
    q = [(gx - 16, gy + 4), (gx - 16, gy - 20), (gx, gy - 34), (gx + 16, gy - 20), (gx + 16, gy + 4)]
    p.shape(q, 1.6, 225)
    p.d.line(p.pts([(gx, gy - 33), (gx, gy + 3)]), fill=0, width=5)
    for y in (-18, -6):
        p.d.line(p.pts([(gx - 15, gy + y), (gx + 15, gy + y)]), fill=0, width=4)
    for x in (-29, 30):
        p.line([(gx + x, gy + 4), (gx + x, gy - 20)], 2.2)
        p.shape([(gx + x - 7, gy - 20), (gx + x + 7, gy - 20), (gx + x + 4, gy - 13), (gx + x - 4, gy - 13)], 1.0, 220)
        p.shape([(gx + x - 5, gy - 21), (gx + x - 3, gy - 30), (gx + x, gy - 26), (gx + x + 2, gy - 36), (gx + x + 6, gy - 24), (gx + x + 4, gy - 20)], 0.9)
    p.shape([(gx - 15, gy + 4), (gx + 15, gy + 4), (gx + 34, 262), (gx - 40, 262)], 1.2)
    for i in range(1, 9):
        t = i / 9
        p.line([(gx - 15 - 25 * t, gy + 4 + 44 * t), (gx + 15 + 19 * t, gy + 4 + 44 * t)], 0.7, 180)
    for x0, x1 in ((90, 208), (304, 430)):
        for _ in range(12):
            x, y = p.r.uniform(x0, x1), p.r.uniform(222, 242)
            p.line([(x - 9, y), (x - 3, y - 2.5), (x + 2, y + 1), (x + 9, y - 1.5)], 1.0, 190)
    bare(p, 82, 232, 84, 0.16, 240, 8)
    bare(p, 446, 234, 92, -0.16, 240, 12)
    stones(p, ((128, 230, 14), (386, 232, 16), (160, 240, 10), (352, 242, 9), (414, 242, 9)))
    return p.done()


def blight():
    p = Plate(83)
    cloud(p, 120, 50, 100, 170)
    cloud(p, 262, 38, 110, 150)
    cloud(p, 338, 70, 80, 130)
    p.ridge([(-10, 172), (70, 138), (150, 160), (240, 130), (330, 158), (420, 134), (530, 162)], 205, 1.0, True, 170)
    p.hill(-60, 580, 204, 16, 230)
    # a ruined tower and broken walls
    tx, ty = 250, 206
    q = [(tx - 20, ty), (tx - 19, ty - 74), (tx - 13, ty - 80), (tx - 8, ty - 70), (tx - 2, ty - 84), (tx + 5, ty - 66), (tx + 11, ty - 58), (tx + 16, ty - 44), (tx + 20, ty - 40), (tx + 21, ty)]
    p.shape(q, 1.5)
    p.hatch([(tx + 6, ty), (tx + 5, ty - 66), (tx + 11, ty - 58), (tx + 20, ty - 40), (tx + 21, ty)], 88, 2.2, 0.8, 210)
    for _ in range(12):
        x, y = p.r.uniform(tx - 17, tx + 2), p.r.uniform(ty - 62, ty - 4)
        p.line([(x, y), (x + 6, y)], 0.7, 170)
    p.shape([(tx - 8, ty - 40), (tx - 8, ty - 50), (tx - 4, ty - 55), (tx, ty - 50), (tx, ty - 40)], 0.9, 230)
    p.shape([(tx - 7, ty), (tx - 7, ty - 16), (tx - 1, ty - 22), (tx + 5, ty - 16), (tx + 5, ty)], 1.0, 230)
    p.shape([(tx + 21, ty), (tx + 21, ty - 26), (tx + 32, ty - 22), (tx + 40, ty - 27), (tx + 50, ty - 14), (tx + 62, ty - 16), (tx + 68, ty)], 1.3)
    p.hatch([(tx + 40, ty), (tx + 40, ty - 26), (tx + 50, ty - 14), (tx + 62, ty - 16), (tx + 68, ty)], 84, 2.4, 0.7, 190)
    p.shape([(tx - 20, ty), (tx - 20, ty - 20), (tx - 34, ty - 14), (tx - 46, ty - 18), (tx - 54, ty)], 1.3)
    p.hill(-60, 580, 224, 14)

    def shroom(x, y, h, w):
        p.shape([(x - w * 0.13, y), (x - w * 0.10, y - h * 0.8), (x + w * 0.10, y - h * 0.8), (x + w * 0.16, y)], 1.2)
        p.hatch([(x, y), (x, y - h * 0.8), (x + w * 0.1, y - h * 0.8), (x + w * 0.16, y)], 88, 1.8, 0.7, 210)
        cap = [(x + w / 2 * math.cos(a), y - h * 0.74 - h * 0.34 * math.sin(a)) for a in [math.pi - i * math.pi / 14 for i in range(15)]]
        p.shape(cap + [(x + w * 0.3, y - h * 0.68), (x, y - h * 0.65), (x - w * 0.3, y - h * 0.68)], 1.5)
        p.hatch([(x + w * 0.1, y - h * 0.7), (x + w * 0.16, y - h * 1.04), (x + w * 0.38, y - h * 0.94), (x + w * 0.5, y - h * 0.74)], 60, 2.0, 0.7, 210)
        for a, b, c in ((-0.22, 0.90, 0.045), (0.02, 0.97, 0.05), (-0.05, 0.82, 0.035)):
            p.d.ellipse(((x + a * w - c * w) * S, (y - h * b - c * w * 0.7) * S, (x + a * w + c * w) * S, (y - h * b + c * w * 0.7) * S), fill=0, outline=230, width=4)
        for k in range(-3, 4):
            p.line([(x + k * w * 0.11, y - h * 0.73), (x + k * w * 0.05, y - h * 0.66)], 0.6, 190)
    shroom(118, 234, 92, 70)
    shroom(156, 238, 50, 42)
    shroom(400, 236, 104, 78)
    shroom(362, 240, 46, 40)
    shroom(84, 240, 40, 34)
    shroom(440, 242, 44, 36)
    bare(p, 52, 230, 96, 0.14, 220, 17)
    bare(p, 474, 232, 104, -0.12, 220, 25)
    for _ in range(46):  # spores on the air
        x, y, s = p.r.uniform(80, 440), p.r.uniform(90, 214), p.r.choice((1.6, 2.4, 3.4))
        p.d.ellipse((x * S - s, y * S - s, x * S + s, y * S + s), fill=180)
    stones(p, ((204, 236, 10), (322, 236, 9)))
    p.ground(150, 380, 220, 18)
    return p.done()


def armory():
    """The Arms page: a suit of plate on its stand between racks of steel."""
    p = Plate(89)
    p.shape([(60, 222), (452, 222), (486, 246), (26, 246)], 1.1, 0, 200)
    for x in range(66, 460, 34):
        p.line([(x, 222), (256 + (x - 256) * 1.18, 246)], 0.7, 150)

    def sword(x, y, ln, a, w=4.2):
        d = math.radians(a)
        ux, uy, vx, vy = math.cos(d), math.sin(d), -math.sin(d), math.cos(d)

        def at(u, v):
            return (x + ux * u + vx * v, y + uy * u + vy * v)
        p.shape([at(0, -w), at(ln * 0.9, -w * 0.8), at(ln, 0), at(ln * 0.9, w * 0.8), at(0, w)], 1.2)
        p.line([at(4, 0), at(ln * 0.86, 0)], 0.8, 210)
        p.shape([at(-3, -14), at(2, -13), at(2, 13), at(-3, 14)], 1.2, 220)
        p.line([at(-3, 0), at(-20, 0)], 3.4)
        c = at(-23, 0)
        p.d.ellipse(((c[0] - 4) * S, (c[1] - 4) * S, (c[0] + 4) * S, (c[1] + 4) * S), fill=0, outline=255, width=6)
    # racks
    for x0, x1 in ((66, 176), (336, 446)):
        for y in (120, 188):
            p.shape([(x0, y), (x1, y), (x1, y + 6), (x0, y + 6)], 1.1)
        for x in (x0 + 3, x1 - 9):
            p.shape([(x, 98), (x + 6, 98), (x + 6, 224), (x, 224)], 1.2)
            p.hatch([(x + 3, 98), (x + 6, 98), (x + 6, 224), (x + 3, 224)], 90, 1.4, 0.7, 210)
    sword(98, 92, 122, 90)
    sword(124, 82, 134, 90, 3.4)
    p.line([(152, 220), (152, 62)], 2.4)  # an axe
    p.shape([(152, 66), (164, 58), (176, 62), (180, 78), (174, 94), (163, 92), (152, 86)], 1.4)
    p.hatch([(166, 60), (176, 62), (180, 78), (174, 94), (166, 92)], 84, 1.9, 0.7, 220)
    p.shape([(152, 68), (143, 64), (138, 76), (143, 88), (152, 84)], 1.2)
    p.line([(362, 222), (362, 48)], 1.8)  # a spear
    p.shape([(362, 26), (369, 44), (362, 54), (355, 44)], 1.3)
    p.line([(362, 30), (362, 52)], 0.8)
    p.line([(388, 222), (388, 60)], 2.0)  # a staff
    p.line([(388, 60), (380, 52), (382, 40), (392, 38), (398, 46)], 1.8)
    p.d.ellipse((384.5 * S, 43 * S, 393.5 * S, 52 * S), fill=230)
    p.line([(418, 220), (418, 78)], 2.6)  # a hammer
    p.shape([(403, 60), (433, 60), (436, 66), (436, 78), (433, 84), (403, 84), (400, 78), (400, 66)], 1.4)
    p.hatch([(420, 60), (433, 60), (436, 66), (436, 78), (433, 84), (420, 84)], 88, 2.0, 0.7, 220)
    # the suit
    x = 256
    p.line([(x, 222), (x, 60)], 2.4, 220)
    p.shape([(x - 30, 226), (x + 30, 226), (x + 24, 218), (x - 24, 218)], 1.2)
    p.shape([(x - 36, 158), (x + 36, 158), (x + 42, 198), (x + 22, 206), (x, 200), (x - 22, 206), (x - 42, 198)], 1.4)  # tassets
    for k in (-0.62, -0.2, 0.2, 0.62):
        p.line([(x + k * 34, 160), (x + k * 40, 202)], 0.9, 210)
    p.shape([(x - 37, 92), (x - 18, 84), (x, 90), (x + 18, 84), (x + 37, 92), (x + 34, 132), (x + 28, 160), (x - 28, 160), (x - 34, 132)], 1.6)
    p.hatch([(x + 10, 88), (x + 18, 85), (x + 37, 92), (x + 34, 132), (x + 28, 160), (x + 10, 160)], 70, 2.6, 0.8, 200)
    p.line([(x, 92), (x, 158)], 1.0)
    p.line([(x - 31, 128), (x - 12, 136), (x, 132), (x + 12, 136), (x + 31, 128)], 1.0)
    p.shape([(x - 30, 150), (x + 30, 150), (x + 31, 160), (x - 31, 160)], 1.2)
    p.shape([(x - 6, 149), (x + 6, 149), (x + 6, 161), (x - 6, 161)], 1.0, 220)
    star = [(x + (9 if i % 2 == 0 else 3.6) * math.sin(math.pi * i / 4), 112 - (9 if i % 2 == 0 else 3.6) * math.cos(math.pi * i / 4)) for i in range(8)]
    p.shape(star, 0.9, 245)
    for s in (-1, 1):  # pauldrons
        for k, (r0, dy) in enumerate(((22, 0), (18, 9), (14, 17))):
            q = [(x + s * 44 + r0 * math.cos(a), 98 + dy + r0 * 0.72 * math.sin(a)) for a in [math.pi + i * math.pi / 12 for i in range(13)]]
            p.shape(q + [(x + s * 44 + r0 * 0.8, 104 + dy), (x + s * 44 - r0 * 0.8, 104 + dy)], 1.3)
        p.shape([(x + s * 44, 80), (x + s * 54, 58), (x + s * 50, 84)], 1.2)
    p.shape([(x - 17, 78), (x - 19, 50), (x - 11, 34), (x, 29), (x + 11, 34), (x + 19, 50), (x + 17, 78), (x + 6, 84), (x, 78), (x - 6, 84)], 1.6)  # the helm
    p.hatch([(x + 6, 32), (x + 11, 34), (x + 19, 50), (x + 17, 78), (x + 8, 82)], 80, 2.0, 0.8, 215)
    p.shape([(x - 14, 54), (x - 2, 58), (x - 2, 63), (x - 13, 60)], 0.8, 240)
    p.shape([(x + 14, 54), (x + 2, 58), (x + 2, 63), (x + 13, 60)], 0.8, 240)
    p.line([(x, 58), (x, 80)], 1.1)
    p.line([(x, 30), (x + 3, 18), (x + 14, 10), (x + 30, 12), (x + 42, 24)], 1.6)
    for i in range(10):
        t = i / 9
        px, py = x + 4 + 36 * t, 17 - 7 * math.sin(math.pi * t) + 8 * t
        p.line([(px, py), (px + 3, py + 10)], 1.0, 220)
    # a shield against the stand
    sx, sy = 306, 196
    q = [(sx - 20, sy - 28), (sx, sy - 33), (sx + 20, sy - 28), (sx + 19, sy + 2), (sx + 10, sy + 20), (sx, sy + 29), (sx - 10, sy + 20), (sx - 19, sy + 2)]
    p.shape(q, 1.8)
    p.shape([(sx + (a - sx) * 0.8, sy + (b - sy) * 0.8 - 0.4) for a, b in q], 0.9)
    p.hatch([(sx, sy - 26), (sx + 16, sy - 23), (sx + 15, sy + 1), (sx + 8, sy + 16), (sx, sy + 23)], 66, 2.4, 0.7, 200)
    p.line([(sx, sy - 26), (sx, sy + 22)], 1.1)
    p.line([(sx - 15, sy - 6), (sx + 15, sy - 6)], 1.1)
    p.ground(90, 430, 226, 12, 120, 16)
    return p.done()


def trophies():
    """The Trophies page: a dragon's skull over crossed blades, a cup, a chest of coins and a crown."""
    p = Plate(97)
    p.shape([(52, 212), (460, 212), (460, 221), (52, 221)], 1.4)
    p.hatch([(54, 216), (458, 216), (458, 221), (54, 221)], 0, 2.0, 0.7, 180)
    for x in (92, 420):
        p.shape([(x - 7, 221), (x + 7, 221), (x + 5, 234), (x, 240), (x - 5, 234)], 1.2)

    def blade(x0, y0, x1, y1):
        dx, dy = x1 - x0, y1 - y0
        ln = math.hypot(dx, dy)
        ux, uy = dx / ln, dy / ln
        vx, vy = -uy, ux

        def at(u, v):
            return (x0 + ux * u + vx * v, y0 + uy * u + vy * v)
        p.shape([at(24, -4), at(ln - 12, -3.2), at(ln, 0), at(ln - 12, 3.2), at(24, 4)], 1.2)
        p.line([at(28, 0), at(ln - 14, 0)], 0.8, 200)
        p.shape([at(20, -13), at(25, -12), at(25, 12), at(20, 13)], 1.2, 220)
        p.line([at(2, 0), at(21, 0)], 3.2)
    blade(146, 190, 352, 22)
    blade(366, 190, 160, 22)
    # the skull
    x, y = 256, 104
    for s in (-1, 1):
        horn = [(x + s * 26, y - 28), (x + s * 48, y - 46), (x + s * 74, y - 50), (x + s * 96, y - 40), (x + s * 108, y - 22), (x + s * 92, y - 32), (x + s * 72, y - 36), (x + s * 50, y - 28), (x + s * 34, y - 10)]
        p.shape(horn, 1.5)
        for t in (0.2, 0.4, 0.6, 0.78):
            i = t * 4
            a = horn[int(i)]
            b = horn[8 - int(i)]
            p.line([a, b], 0.8, 200)
    p.shape([(x - 32, y - 26), (x - 14, y - 36), (x, y - 33), (x + 14, y - 36), (x + 32, y - 26), (x + 36, y - 6), (x + 26, y + 12), (x + 21, y + 40), (x + 15, y + 62), (x, y + 70), (x - 15, y + 62),
             (x - 21, y + 40), (x - 26, y + 12), (x - 36, y - 6)], 1.7)
    p.hatch([(x + 12, y - 34), (x + 32, y - 26), (x + 36, y - 6), (x + 26, y + 12), (x + 21, y + 40), (x + 15, y + 62), (x + 9, y + 64), (x + 11, y + 20)], 74, 2.3, 0.8, 200)
    for s in (-1, 1):
        p.shape([(x + s * 9, y + 2), (x + s * 14, y - 9), (x + s * 26, y - 14), (x + s * 27, y - 3), (x + s * 18, y + 6)], 1.1, 240)
        p.shape([(x + s * 4, y + 50), (x + s * 9, y + 42), (x + s * 11, y + 51), (x + s * 7, y + 57)], 0.9, 235)
        p.line([(x + s * 5, y - 28), (x + s * 7, y + 4), (x + s * 5, y + 36)], 0.9, 210)
        for k, h in ((20, 9), (16.5, 13), (12, 8), (7, 9)):
            p.shape([(x + s * (k + 2), y + 62 - (k - 7) * 1.4), (x + s * k, y + 62 + h - (k - 7) * 1.2), (x + s * (k - 2.4), y + 63 - (k - 7) * 1.2)], 1.0)
    # the cup
    x = 110
    p.shape([(x - 22, 148), (x + 22, 148), (x + 19, 168), (x + 9, 182), (x + 4, 186), (x + 4, 198), (x + 14, 206), (x + 16, 212), (x - 16, 212), (x - 14, 206), (x - 4, 198), (x - 4, 186), (x - 9, 182), (x - 19, 168)], 1.5)
    p.hatch([(x + 4, 150), (x + 21, 150), (x + 19, 168), (x + 9, 182), (x + 4, 186)], 80, 2.0, 0.8, 215)
    p.line([(x - 22, 153), (x + 22, 153)], 0.9)
    for s in (-1, 1):
        p.line([(x + s * 21, 154), (x + s * 34, 152), (x + s * 35, 165), (x + s * 26, 173), (x + s * 17, 172)], 1.6)
    p.shape([(x, 158), (x + 3, 164), (x + 9, 165), (x + 4, 169), (x + 5, 175), (x, 172), (x - 5, 175), (x - 4, 169), (x - 9, 165), (x - 3, 164)], 0.8, 235)
    # the chest
    x = 392
    p.shape([(x - 34, 212), (x - 34, 184), (x + 34, 184), (x + 34, 212)], 1.5)
    p.hatch([(x + 8, 212), (x + 8, 184), (x + 34, 184), (x + 34, 212)], 90, 2.4, 0.7, 200)
    lid = [(x - 34, 176)] + [(x + 34 * math.cos(a), 164 - 22 * math.sin(a)) for a in [math.pi - i * math.pi / 12 for i in range(13)]] + [(x + 34, 176)]
    p.shape(lid, 1.5)
    for k in range(20):
        cx, cy = x - 30 + (k % 10) * 6.6 + p.r.uniform(-1, 1), 182 - (k // 10) * 5
        p.d.ellipse(((cx - 5) * S, (cy - 3.4) * S, (cx + 5) * S, (cy + 3.4) * S), fill=0, outline=255, width=4)
    p.shape([(x - 34, 184), (x + 34, 184), (x + 34, 189), (x - 34, 189)], 1.1)
    for k in (-26, 21):
        p.shape([(x + k, 184), (x + k + 6, 184), (x + k + 6, 212), (x + k, 212)], 1.0)
    p.shape([(x - 5, 187), (x + 5, 187), (x + 5, 198), (x, 202), (x - 5, 198)], 1.1, 220)
    for cx, cy in ((346, 208), (338, 210), (352, 211), (436, 210)):
        p.d.ellipse(((cx - 5) * S, (cy - 2.4) * S, (cx + 5) * S, (cy + 2.4) * S), fill=0, outline=255, width=4)
    # the crown on its cushion
    x = 176
    p.shape([(x - 24, 212), (x - 28, 203), (x - 20, 198), (x + 20, 198), (x + 28, 203), (x + 24, 212)], 1.3)
    p.hatch([(x, 212), (x, 198), (x + 20, 198), (x + 28, 203), (x + 24, 212)], 70, 2.2, 0.7, 200)
    p.shape([(x - 17, 198), (x - 20, 176), (x - 10, 186), (x - 6, 170), (x, 184), (x + 6, 170), (x + 10, 186), (x + 20, 176), (x + 17, 198)], 1.5)
    p.line([(x - 17, 192), (x + 17, 192)], 0.9)
    for a, b in ((-20, 174), (-6, 168), (6, 168), (20, 174)):
        p.d.ellipse(((x + a - 2.4) * S, (b - 2.4) * S, (x + a + 2.4) * S, (b + 2.4) * S), fill=255)
    return p.done()


def desk():
    """Then and Now, and the contents: the open journal, a quill in its ink, a candle and an hourglass."""
    p = Plate(101)
    p.line([(40, 226), (472, 226)], 1.4)
    p.line([(56, 234), (456, 234)], 0.8, 170)
    # the book
    x, y = 256, 210
    for s in (-1, 1):
        top = [(x, y - 26)] + [(x + s * 92 * t / 10, y - 26 - 13 * math.sin(math.pi * min(1, t / 10 * 1.15) * 0.86)) for t in range(1, 11)]
        page = top + [(x + s * 104, y + 8)] + [(x + s * 104 * t / 10, y + 8 - 13 * math.sin(math.pi * min(1, t / 10 * 1.15) * 0.86)) for t in range(9, -1, -1)]
        for k in (6, 4, 2):
            p.shape([(a + s * k * 0.7, b + k) for a, b in page], 0.9, 0, 210)
        p.shape(page, 1.5)
        for i in range(7):
            t = (i + 1) / 8.6
            q = []
            for j in range(1, 9):
                u = 0.12 + 0.72 * j / 9
                a = u * (92 + 12 * t)
                q.append((x + s * a, y - 26 + 34 * t - 13 * math.sin(math.pi * min(1, u * 1.15) * 0.86) + p.r.uniform(-0.5, 0.5)))
            if s == 1 and i < 4:
                q = q[:5]
            p.line(q, 0.8, 190, 0.35)
        p.hatch([(x, y - 26), (x + s * 14, y - 32), (x + s * 15, y + 2), (x, y + 8)], 88, 2.2, 0.7, 190)
    star = [(x + 74 + (12 if i % 2 == 0 else 4) * math.sin(math.pi * i / 4), y - 24 - (8 if i % 2 == 0 else 3) * math.cos(math.pi * i / 4)) for i in range(8)]
    p.shape(star, 0.9, 210)
    p.shape([(x - 3, y + 6), (x + 5, y + 6), (x + 9, y + 34), (x + 3, y + 28), (x - 3, y + 34)], 1.2, 190)
    # ink and quill
    ix, iy = 392, 226
    p.shape([(ix - 17, iy), (ix - 19, iy - 14), (ix - 12, iy - 24), (ix + 12, iy - 24), (ix + 19, iy - 14), (ix + 17, iy)], 1.5)
    p.hatch([(ix + 2, iy), (ix + 3, iy - 24), (ix + 12, iy - 24), (ix + 19, iy - 14), (ix + 17, iy)], 84, 1.9, 0.8, 220)
    p.shape([(ix - 9, iy - 24), (ix - 9, iy - 31), (ix + 9, iy - 31), (ix + 9, iy - 24)], 1.3, 200)
    rib = [(ix - 2, iy - 26), (ix + 8, iy - 62), (ix + 26, iy - 104), (ix + 56, iy - 146)]
    fine = []
    for i in range(31):
        t = i / 30
        fine.append(tuple((1 - t) ** 3 * rib[0][j] + 3 * (1 - t) ** 2 * t * rib[1][j] + 3 * (1 - t) * t * t * rib[2][j] + t ** 3 * rib[3][j] for j in (0, 1)))
    left, right = [], []
    for i in range(8, 31):
        (ax, ay), (bx, by) = fine[i - 1], fine[i]
        d = math.hypot(bx - ax, by - ay)
        nx, ny = -(by - ay) / d, (bx - ax) / d
        w = 14 * math.sin(math.pi * min(1, (i - 7) / 24) ** 0.7)
        left.append((bx - nx * w * 1.1 - 2, by - ny * w * 1.1))
        right.append((bx + nx * w * 0.8, by + ny * w * 0.8))
    p.shape(left + right[::-1], 1.2)
    for i in range(9, 30):
        p.line([fine[i], (left[i - 8][0], left[i - 8][1] - 2)], 0.7, 200)
        p.line([fine[i], (right[i - 8][0], right[i - 8][1] - 3)], 0.7, 170)
    p.line(fine, 1.6)
    # the candle
    cx, cy = 114, 226
    p.shape([(cx - 22, cy), (cx - 24, cy - 6), (cx + 24, cy - 6), (cx + 22, cy)], 1.4)
    p.line([(cx + 23, cy - 4), (cx + 34, cy - 9), (cx + 32, cy - 17), (cx + 22, cy - 14)], 1.5)
    p.shape([(cx - 9, cy - 6), (cx - 9, cy - 58), (cx - 4, cy - 61), (cx + 3, cy - 58), (cx + 9, cy - 60), (cx + 9, cy - 6)], 1.4)
    p.hatch([(cx + 2, cy - 6), (cx + 2, cy - 58), (cx + 9, cy - 60), (cx + 9, cy - 6)], 90, 1.9, 0.7, 210)
    p.line([(cx - 9, cy - 54), (cx - 11, cy - 44), (cx - 9, cy - 36)], 1.2)
    p.line([(cx, cy - 60), (cx + 0.5, cy - 66)], 1.2)
    p.shape([(cx, cy - 64), (cx - 6, cy - 72), (cx - 3, cy - 82), (cx + 1, cy - 94), (cx + 5, cy - 80), (cx + 6, cy - 71)], 1.3)
    p.shape([(cx, cy - 66), (cx - 2, cy - 72), (cx + 1, cy - 80), (cx + 2.6, cy - 71)], 0.8, 230)
    for i in range(24):
        a = 2 * math.pi * i / 24
        r0, r1 = 24, 34 + 12 * (i % 2)
        p.line([(cx + r0 * math.cos(a), cy - 78 + r0 * math.sin(a)), (cx + r1 * math.cos(a), cy - 78 + r1 * math.sin(a))], 0.7, 150)
    # the hourglass
    hx, hy = 164, 226
    for a in (hy - 5, hy - 60):
        p.shape([(hx - 15, a), (hx + 15, a), (hx + 15, a + 5), (hx - 15, a + 5)], 1.2)
    for s in (-1, 1):
        p.line([(hx + s * 13, hy - 5), (hx + s * 13, hy - 55)], 1.3)
    p.shape([(hx - 10, hy - 55), (hx + 10, hy - 55), (hx + 9, hy - 43), (hx + 1.5, hy - 30), (hx + 9, hy - 17), (hx + 10, hy - 5), (hx - 10, hy - 5), (hx - 9, hy - 17), (hx - 1.5, hy - 30), (hx - 9, hy - 43)], 1.2)
    p.shape([(hx - 7, hy - 42), (hx + 7, hy - 42), (hx, hy - 32)], 0.7, 200)
    p.shape([(hx - 9, hy - 6), (hx, hy - 17), (hx + 9, hy - 6)], 0.7, 200)
    p.line([(hx, hy - 32), (hx, hy - 16)], 0.8)
    # a compass rose fading behind it all
    for i in range(16):
        a = 2 * math.pi * i / 16
        ln = 74 if i % 4 == 0 else (52 if i % 2 == 0 else 30)
        cx0, cy0 = 256, 92
        w = 7 if i % 4 == 0 else 5
        if i % 2 == 0:
            tip = (cx0 + ln * math.sin(a), cy0 - ln * math.cos(a))
            for s in (-1, 1):
                b = a + s * math.pi / 8
                q = [(cx0, cy0), tip, (cx0 + w * 1.8 * math.sin(b), cy0 - w * 1.8 * math.cos(b))]
                p.shape(q, 0.8, 0, 170)
                if s == 1:
                    p.hatch(q, 60, 1.8, 0.6, 160)
    return p.done()


def tavern():
    """Companions: a table in the inn, tankards raised by the hearth."""
    p = Plate(103)
    # the hearth
    x = 256
    p.shape([(x - 78, 206), (x - 78, 84), (x + 78, 84), (x + 78, 206)], 1.3)
    for row in range(9):
        y = 90 + row * 13
        p.line([(x - 77, y), (x + 77, y)], 0.6, 150)
        for k in range(8):
            bx = x - 74 + k * 20 + (10 if row % 2 else 0)
            if bx < x + 76:
                p.line([(bx, y), (bx, y + 12)], 0.6, 140)
    p.shape([(x - 90, 72), (x + 90, 72), (x + 84, 85), (x - 84, 85)], 1.5)
    q = [(x - 48, 206), (x - 48, 136)] + [(x - 48 * math.cos(math.pi * i / 12), 136 - 26 * math.sin(math.pi * i / 12)) for i in range(1, 12)] + [(x + 48, 136), (x + 48, 206)]
    p.shape(q, 1.7)
    for a, b, c, d in ((x - 34, 200, x + 24, 192), (x - 26, 191, x + 34, 201)):
        p.line([(a, b), (c, d)], 4.4)
        p.line([(a + 4, b - 0.4), (c - 4, d)], 1.2, 0)

    def flame(cx, cy, w, h, ink, lw, fill=0):
        z = [(0, 1), (-0.8, 0.72), (-1, 0.42), (-0.62, 0.12), (-0.7, -0.2), (-0.25, 0.0), (-0.12, -0.5), (0.05, -1), (0.38, -0.45), (0.42, -0.1), (0.72, -0.35), (0.72, 0.05), (1, 0.4), (0.8, 0.74)]
        p.shape([(cx + a * w, cy + b * h) for a, b in z], lw, fill, ink)
    flame(x, 166, 28, 30, 255, 1.6)
    flame(x + 1, 176, 15, 18, 230, 1.1)
    flame(x + 1, 183, 7, 9, 220, 0.8, 200)
    # over the mantel: a shield and two axes
    for s in (-1, 1):
        p.line([(x - s * 36, 66), (x + s * 34, 20)], 2.0)
        p.shape([(x + s * 28, 14), (x + s * 40, 8), (x + s * 50, 18), (x + s * 44, 34), (x + s * 36, 26)], 1.2)
    p.shape([(x + 21 * math.cos(t / 14 * math.pi), 42 + 21 * math.sin(t / 14 * math.pi)) for t in range(28)], 1.6)
    p.shape([(x + 15 * math.cos(t / 14 * math.pi), 42 + 15 * math.sin(t / 14 * math.pi)) for t in range(28)], 0.8)
    p.shape([(x + 5 * math.cos(t / 8 * math.pi), 42 + 5 * math.sin(t / 8 * math.pi)) for t in range(16)], 1.0, 220)
    # beams, a window, barrels
    p.line([(40, 52), (160, 52)], 1.0, 190)
    p.line([(352, 52), (472, 52)], 1.0, 190)
    p.line([(40, 60), (156, 60)], 0.8, 150)
    p.line([(356, 60), (472, 60)], 0.8, 150)
    wx = 112
    p.shape([(wx - 24, 142), (wx - 24, 92), (wx, 78), (wx + 24, 92), (wx + 24, 142)], 1.4)
    p.line([(wx, 80), (wx, 142)], 1.0)
    p.line([(wx - 24, 112), (wx + 24, 112)], 1.0)
    moon(p, wx + 12, 98, 7)

    def barrel(bx, by, w, h):
        p.shape([(bx - w * 0.8, by), (bx - w, by - h / 2), (bx - w * 0.8, by - h), (bx + w * 0.8, by - h), (bx + w, by - h / 2), (bx + w * 0.8, by)], 1.4)
        for t in (0.2, 0.8):
            p.line([(bx - w * 0.93, by - h * t), (bx, by - h * t + 2), (bx + w * 0.93, by - h * t)], 1.6)
        for k in (-0.5, -0.17, 0.17, 0.5):
            p.line([(bx + k * w * 1.5, by - 1), (bx + k * w * 1.8, by - h / 2), (bx + k * w * 1.5, by - h + 1)], 0.7, 190)
        p.hatch([(bx + w * 0.4, by), (bx + w * 0.5, by - h), (bx + w * 0.8, by - h), (bx + w, by - h / 2), (bx + w * 0.8, by)], 88, 1.9, 0.7, 190)
    barrel(392, 210, 22, 54)
    barrel(432, 212, 21, 50)
    barrel(412, 158, 20, 42)
    # the table and the tankards
    p.shape([(96, 214), (416, 214), (440, 228), (72, 228)], 1.6)
    p.shape([(72, 228), (440, 228), (438, 235), (74, 235)], 1.4)
    for y in (218, 223):
        p.line([(104, y), (400, y)], 0.6, 160)

    def tankard(tx, ty, s, side):
        p.line([(tx + side * 12 * s, ty - 24 * s), (tx + side * 22 * s, ty - 23 * s), (tx + side * 22 * s, ty - 9 * s), (tx + side * 12 * s, ty - 6 * s)], 1.9)
        p.shape([(tx - 13 * s, ty), (tx - 11.5 * s, ty - 30 * s), (tx + 11.5 * s, ty - 30 * s), (tx + 13 * s, ty)], 1.5)
        p.hatch([(tx + 3 * s, ty), (tx + 3 * s, ty - 30 * s), (tx + 11.5 * s, ty - 30 * s), (tx + 13 * s, ty)], 90, 2.0, 0.7, 210)
        for t in (0.16, 0.8):
            p.line([(tx - 12.6 * s, ty - 30 * s * t), (tx + 12.6 * s, ty - 30 * s * t)], 1.3)
        foam = [(tx + k * s, ty - 30 * s - (3 + 3 * abs(math.sin(k * 0.55))) * s) for k in range(-13, 14)]
        p.shape(foam + [(tx + 12 * s, ty - 29 * s), (tx + 13 * s, ty - 22 * s), (tx + 8 * s, ty - 27 * s), (tx - 12 * s, ty - 28 * s)], 1.1)
    tankard(150, 222, 1.05, -1)
    tankard(196, 219, 0.95, 1)
    tankard(318, 222, 1.05, 1)
    # a map, dice and a loaf
    p.shape([(224, 217), (286, 217), (294, 226), (218, 226)], 1.1)
    p.line([(230, 223), (244, 219), (256, 224), (270, 220)], 0.9, 200)
    p.line([(274, 219), (280, 223)], 1.2)
    p.line([(280, 219), (274, 223)], 1.2)
    for a, b in ((354, 224), (364, 222)):
        p.shape([(a - 4, b), (a - 4, b - 8), (a + 4, b - 8), (a + 4, b)], 1.1)
        p.d.ellipse(((a - 1.2) * S, (b - 5.2) * S, (a + 1.2) * S, (b - 2.8) * S), fill=255)
    return p.done()


# file -> its cells, two across; ns.art.PLATES (Art.lua) names the same cells
SHEETS = {
    "plates.tga": (("road", road), ("camp", camp), ("signpost", signpost), ("company", company)),
    "lands.tga": (("forest", forest), ("snow", snow), ("gloom", gloom), ("plains", plains),
                  ("desert", desert), ("jungle", jungle), ("swamp", swamp), ("city", city)),
    "scenes.tga": (("coast", coast), ("fire", fire), ("blight", blight), ("armory", armory),
                   ("trophies", trophies), ("desk", desk), ("tavern", tavern)),
}


def draw(job):
    name, i = job
    return name, i, SHEETS[name][i][1]()


def build(sheet_out=None, only=None):
    names = [only] if only else list(SHEETS)
    jobs = [(n, i) for n in names for i in range(len(SHEETS[n]))]
    with multiprocessing.Pool() as pool:
        cells = pool.map(draw, jobs, chunksize=1)
    for name in names:
        rows = 2 if len(SHEETS[name]) <= 4 else 4
        alpha = Image.new("L", (W * 2, H * rows))
        for n, i, cell in cells:
            if n == name:
                alpha.paste(cell, (i % 2 * W, i // 2 * H))
        white = Image.new("L", alpha.size, 255)
        Image.merge("RGBA", (white, white, white, alpha)).save(os.path.join(ROOT, "media", name))
        if sheet_out:
            preview(alpha, os.path.join(sheet_out, name.replace(".tga", ".png")))


def preview(alpha, path):
    """The sheet on paper and, under it, on leather."""
    w, h = alpha.size
    out = Image.new("RGB", (w, h * 2))
    for k, (tile, ink, a) in enumerate((("vellum", (56, 36, 18), 0.6), ("hide", (226, 184, 104), 0.5))):
        t = Image.open(os.path.join(ROOT, "media", tile + ".tga")).convert("RGB")
        if tile == "hide":
            t = Image.merge("RGB", [c.point(lambda v, m=m: int(v * m)) for c, m in zip(t.split(), (0.20, 0.40, 0.45))])
        for y in range(0, h, 512):
            for x in range(0, w, 512):
                out.paste(t, (x, k * h + y))
        out.paste(Image.new("RGB", alpha.size, ink), (0, k * h), alpha.point(lambda v: int(v * a)))
    out.save(path)


if __name__ == "__main__":
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--sheet", metavar="DIR", help="also save previews there")
    ap.add_argument("--only", metavar="FILE", choices=list(SHEETS), help="draw one file")
    a = ap.parse_args()
    build(a.sheet, a.only)
