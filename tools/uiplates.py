"""Draw the journal's engravings: four small adventure scenes in ink lines, white on clear so the game can
tint them (sepia on a page, gold leaf on leather).

    python tools/uiplates.py            writes media/plates.tga (1024 x 512: road, camp / signpost, company)
    python tools/uiplates.py --sheet F  also saves them as they look on paper and on leather to F

Everything is drawn here from lines and hatching; no game art, no photos. ns.art.PLATES (Art.lua) names the
cells in the same order. Needs Pillow and numpy.
"""
import argparse
import math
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


CELLS = (("road", road), ("camp", camp), ("signpost", signpost), ("company", company))


def build(sheet_out=None):
    alpha = Image.new("L", (W * 2, H * 2))
    for i, (_, fn) in enumerate(CELLS):
        alpha.paste(fn(), (i % 2 * W, i // 2 * H))
    white = Image.new("L", alpha.size, 255)
    Image.merge("RGBA", (white, white, white, alpha)).save(os.path.join(ROOT, "media", "plates.tga"))
    if sheet_out:
        out = Image.new("RGB", (W * 2, H * 4))
        for k, (tile, ink, a) in enumerate((("vellum", (56, 36, 18), 0.6), ("hide", (226, 184, 104), 0.5))):
            t = Image.open(os.path.join(ROOT, "media", tile + ".tga")).convert("RGB")
            if tile == "hide":
                t = Image.merge("RGB", [c.point(lambda v, m=m: int(v * m)) for c, m in zip(t.split(), (0.20, 0.40, 0.45))])
            for x in range(0, W * 2, 512):
                out.paste(t, (x, k * H * 2))
            out.paste(Image.new("RGB", alpha.size, ink), (0, k * H * 2), alpha.point(lambda v: int(v * a)))
        out.save(sheet_out)


if __name__ == "__main__":
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--sheet")
    build(ap.parse_args().sheet)
