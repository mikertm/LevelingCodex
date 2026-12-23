"""Paint the Codex's own interface art: the adventurer's journal (tooled leather, aged brass,
parchment, vellum slips, wax). Everything is drawn here from shapes and noise; no game art, no photos.

    python tools/uiart.py            writes media/kit-forever.tga, media/kit-codex.tga, media/hide.tga,
                                     media/vellum.tga and ArtAtlas.lua (where each piece sits)
    python tools/uiart.py --sheet F  also saves a contact sheet of the pieces to F

Every piece is painted at 2 px a unit (4 while drawing) so it stays sharp when the game scales the
interface up. A piece's `m` is its nine-slice margin in units: its corners keep their size, its edges
stretch (so an edge never carries detail along its length) and its middle fills. `out` is how far the
piece reaches past the box it frames (a drop shadow). Needs Pillow and numpy.
"""
import argparse
import math
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MEDIA = os.path.join(ROOT, "media")
PX = 2          # atlas pixels a unit
SS = 2          # drawing pixels an atlas pixel
D = PX * SS     # drawing pixels a unit
SIZE = 1024
PAD = 4         # atlas pixels of repeated edge round each piece, against bleeding

THEMES = {
    "forever": dict(hide=(0.085, 0.205, 0.235), hide_hi=(0.17, 0.36, 0.40), deep=(0.022, 0.060, 0.075)),
    "codex": dict(hide=(0.225, 0.135, 0.075), hide_hi=(0.40, 0.26, 0.15), deep=(0.070, 0.040, 0.022)),
}
BRASS = np.array([(0.10, 0.065, 0.03), (0.33, 0.225, 0.105), (0.62, 0.45, 0.22), (0.86, 0.69, 0.39), (1.0, 0.93, 0.72)])
VELLUM = np.array((0.86, 0.765, 0.585))


# ------------------------------------------------------------------ shapes and light

def grid(w, h):
    """Unit coordinates of each drawing pixel's centre."""
    y, x = np.mgrid[0:int(h * D), 0:int(w * D)]
    return (x + 0.5) / D, (y + 0.5) / D


def box(x, y, x0, y0, x1, y1, r=0.0):
    """Signed distance to a rounded box (negative inside)."""
    cx, cy, hw, hh = (x0 + x1) / 2, (y0 + y1) / 2, (x1 - x0) / 2, (y1 - y0) / 2
    qx, qy = np.abs(x - cx) - hw + r, np.abs(y - cy) - hh + r
    return np.hypot(np.maximum(qx, 0), np.maximum(qy, 0)) + np.minimum(np.maximum(qx, qy), 0) - r


def notched(x, y, x0, y0, x1, y1, r):
    """A box whose corners are bitten out by a circle: the tooled frame of an old binding."""
    d = box(x, y, x0, y0, x1, y1)
    for cx in (x0, x1):
        for cy in (y0, y1):
            d = np.maximum(d, r - np.hypot(x - cx, y - cy))
    return d


def circle(x, y, cx, cy, r):
    return np.hypot(x - cx, y - cy) - r


def seg(x, y, ax, ay, bx, by, r=0.0):
    vx, vy = bx - ax, by - ay
    t = np.clip(((x - ax) * vx + (y - ay) * vy) / max(1e-9, vx * vx + vy * vy), 0, 1)
    return np.hypot(x - ax - t * vx, y - ay - t * vy) - r


def curve(x, y, pts, r):
    """A stroke through pts whose half-width runs through the list r."""
    d = np.full(x.shape, 1e9)
    n = len(pts) - 1
    for i in range(n):
        d = np.minimum(d, seg(x, y, *pts[i], *pts[i + 1]) - (r[i] if isinstance(r, (list, tuple)) else r))
    return d


def spiral(cx, cy, r0, r1, a0, a1, n=26):
    return [(cx + (r0 + (r1 - r0) * i / n) * math.cos(a0 + (a1 - a0) * i / n),
             cy + (r0 + (r1 - r0) * i / n) * math.sin(a0 + (a1 - a0) * i / n)) for i in range(n + 1)]


def cover(d):
    """Coverage of a distance field, one drawing pixel soft."""
    return np.clip(0.5 - d * D, 0, 1)


def smooth(a, b, v):
    t = np.clip((v - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def noise(w, h, cell, seed, octaves=3):
    """Soft value noise, -1..1 (cell = units a blotch)."""
    rng = np.random.default_rng(seed)
    out, amp, tot = np.zeros((int(h * D), int(w * D))), 1.0, 0.0
    for o in range(octaves):
        c = max(1, cell * D / 2 ** o)
        gw, gh = int(w * D / c) + 3, int(h * D / c) + 3
        im = Image.fromarray((rng.random((gh, gw)) * 255).astype(np.uint8))
        im = im.resize((int(gw * c), int(gh * c)), Image.BICUBIC).crop((0, 0, out.shape[1], out.shape[0]))
        out += amp * (np.asarray(im) / 127.5 - 1)
        tot += amp
        amp *= 0.55
    return out / tot


LIGHT = np.array((-0.42, -0.68, 0.60))
LIGHT = LIGHT / np.linalg.norm(LIGHT)


def lit(height, k=1.0):
    """How the surface `height` (units) takes the light from the top left: diffuse, highlight."""
    gy, gx = np.gradient(height * D * k)
    n = 1 / np.sqrt(gx * gx + gy * gy + 1)
    diff = np.clip((-gx * LIGHT[0] - gy * LIGHT[1] + LIGHT[2]) * n, 0, 1)
    hx, hy, hz = LIGHT[0], LIGHT[1], LIGHT[2] + 1
    hl = math.sqrt(hx * hx + hy * hy + hz * hz)
    spec = np.clip((-gx * hx - gy * hy + hz) / hl * n, 0, 1)
    return diff, spec


class Layer:
    """An RGBA picture in straight alpha floats, painted from the bottom up."""

    def __init__(self, w, h):
        self.w, self.h = w, h
        self.x, self.y = grid(w, h)
        self.rgb = np.zeros(self.x.shape + (3,))
        self.a = np.zeros(self.x.shape)

    def put(self, rgb, a):
        a = np.clip(a, 0, 1)
        rgb = np.broadcast_to(np.asarray(rgb, dtype=float), self.rgb.shape)
        out = a + self.a * (1 - a)
        safe = np.where(out > 1e-6, out, 1)
        self.rgb = (rgb * a[..., None] + self.rgb * (self.a * (1 - a))[..., None]) / safe[..., None]
        self.a = out
        return self

    def shadow(self, d, blur, alpha, dy=0.0):
        """A soft shadow of the shape d (a function of x, y)."""
        v = d(self.x, self.y - dy)
        return self.put((0, 0, 0), alpha * (1 - smooth(-blur * 0.35, blur, v)) ** 1.5)

    def brass(self, d, bevel=1.0, wear=0.10, seed=1, polish=1.0):
        """The shape d in aged brass: a rounded edge, patina in the low places, light on the high ones."""
        n = noise(self.w, self.h, 9, seed)
        inside = np.clip(-d, 0, bevel) / bevel
        height = bevel * np.sqrt(np.clip(1 - (1 - inside) ** 2, 0, 1)) + 0.05 * n * wear * 10 * 0.2
        diff, spec = lit(height)
        t = 0.16 + 0.60 * diff + wear * n - 0.18 * (1 - smooth(0, bevel * 0.8, -d))
        t = np.clip(t * polish, 0, 0.93) + 0.5 * spec ** 24
        idx = np.clip(t, 0, 1) * (len(BRASS) - 1)
        i = np.clip(idx.astype(int), 0, len(BRASS) - 2)
        f = (idx - i)[..., None]
        return self.put(BRASS[i] * (1 - f) + BRASS[i + 1] * f, cover(d))

    def image(self):
        a = np.dstack([np.clip(self.rgb, 0, 1), np.clip(self.a, 0, 1)])
        # down to atlas pixels, colour weighted by coverage
        h, w = a.shape[0] // SS, a.shape[1] // SS
        a = a[:h * SS, :w * SS].reshape(h, SS, w, SS, 4)
        al = a[..., 3].sum(axis=(1, 3))
        rgb = (a[..., :3] * a[..., 3:]).sum(axis=(1, 3)) / np.where(al > 1e-6, al, 1)[..., None]
        rgb = np.where((al > 1e-6)[..., None], rgb, 0)
        out = np.dstack([rgb, al / (SS * SS)])
        out = (np.clip(out, 0, 1) * 255 + 0.5).astype(np.uint8)
        return Image.fromarray(bleed(out), "RGBA")


def bleed(a):
    """Give clear pixels their neighbours' colour, so scaling doesn't pull in black."""
    a = a.copy()
    for _ in range(4):
        clear = a[..., 3] == 0
        empty = clear & (a[..., :3].sum(axis=2) == 0)
        if not empty.any():
            break
        acc, n = np.zeros(a.shape[:2] + (3,)), np.zeros(a.shape[:2])
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            s = np.roll(a, (dy, dx), (0, 1))
            ok = (s[..., 3] > 0) | (s[..., :3].sum(axis=2) > 0)
            acc += s[..., :3] * ok[..., None]
            n += ok
        fill = empty & (n > 0)
        a[fill, :3] = (acc[fill] / n[fill][:, None]).astype(np.uint8)
    return a


# ------------------------------------------------------------------ the pieces

def leather_face(L, d, t, height=None, seed=3, light=1.0, still=None):
    """A leather surface over the shape d; `height` adds relief to it. still = (left, right): the span
    that stretches in the game, kept free of grain so it doesn't smear."""
    n, fine = noise(L.w, L.h, 14, seed), noise(L.w, L.h, 1.1, seed + 9, 2)
    if still:
        calm = 1 - smooth(still[0] - 5, still[0], L.x) * (1 - smooth(still[1], still[1] + 5, L.x))
        n, fine = n * calm, fine * calm
    h = 0.10 * fine + (height if height is not None else 0)
    diff, spec = lit(h)
    k = np.clip((diff - LIGHT[2]) * 1.5 + 0.42 + 0.13 * n, 0, 1.3) * light
    rgb = np.array(t["hide"]) * (0.55 + 0.9 * k)[..., None] + (np.array(t["hide_hi"]) * (0.55 * np.clip(k - 0.45, 0, 1) + 0.25 * spec ** 14)[..., None])
    L.put(rgb, cover(d))


def vellum_face(L, d, edge=2.5, seed=5, tone=1.0):
    """A slip of parchment: fibres, a browned rim, a little cockle."""
    n, f = noise(L.w, L.h, 10, seed), noise(L.w, L.h, 0.9, seed + 4, 2)
    base = VELLUM * tone * (1 + 0.045 * n + 0.03 * f)[..., None]
    burn = (1 - smooth(0, edge, -d))[..., None]
    L.put(base * (1 - burn * np.array((0.30, 0.42, 0.58))), cover(d))


def window(t):
    """The binding round every Codex window: rolled leather, a brass fillet, brass corner fittings."""
    w = h = 112
    L = Layer(w, h)
    x, y = L.x, L.y
    o = 6
    outer = box(x, y, o, o, w - o, h - o, 7)
    L.shadow(lambda a, b: box(a, b, o, o, w - o, h - o, 7), 6, 0.75, 1.5)
    band = 11
    inner = box(x, y, o + band, o + band, w - o - band, h - o - band, 2.5)
    ring = np.maximum(outer, -inner)
    prof = np.clip(-outer / band, 0, 1)
    leather_face(L, ring, t, 2.4 * np.sqrt(np.clip(1 - (2 * prof - 1) ** 2, 0, 1)), 11, 0.92)
    L.a *= 1 - cover(inner + 0.5)
    # the crease between the binding and the board, and the fillet tooled along it
    L.put((0, 0, 0), 0.75 * (1 - smooth(0, 1.6, np.abs(inner))))
    L.brass(np.abs(inner + 0.2) - 0.8, 0.8, 0.12, 21)
    L.brass(np.abs(outer + 1.4) - 0.45, 0.45, 0.12, 22, 0.8)
    # corner fittings: a shaped plate, a raised rim, a scroll and a rivet
    for sx in (0, 1):
        for sy in (0, 1):
            u = (w - x if sx else x) - o + 1.6
            v = (h - y if sy else y) - o + 1.6
            s = 31
            arm = 13.5
            plate = np.maximum(box(u, v, 0, 0, s, s, 5), arm - 0.4 - np.hypot(np.maximum(s + 3 - u, 0) * 0 + (s + 1.5 - u), (s + 1.5 - v)) + 9)
            plate = np.maximum(plate, -circle(u, v, s + 3.0, s + 3.0, 21.5))
            tip = np.minimum(circle(u, v, s - 0.5, 5.8, 3.6), circle(u, v, 5.8, s - 0.5, 3.6))
            plate = np.minimum(plate, tip)
            L.put((0, 0, 0), 0.55 * (1 - smooth(-0.5, 2.6, plate)))
            L.brass(plate, 1.3, 0.13, 31 + 2 * sx + sy)
            groove = np.abs(plate + 2.5) - 0.32
            L.put(BRASS[0], 0.80 * cover(groove))
            L.put(BRASS[4], 0.30 * cover(np.abs(plate + 3.15) - 0.22))
            sp = curve(u, v, spiral(10.8, 10.8, 5.0, 0.8, math.radians(225), math.radians(225 + 560)), 0.42)
            for ax, ay in ((1, 0), (0, 1)):
                p, q = (u, v) if ax else (v, u)
                sp = np.minimum(sp, curve(p, q, [(14.5, 7.2), (18.5, 5.4), (23, 5.8), (26.2, 7.0)], [0.55, 0.5, 0.35]))
            L.put(BRASS[0], 0.72 * cover(sp) * cover(plate + 3.4))
            for cx, cy, r in ((10.8, 10.8, 2.1), (s - 0.5, 5.8, 1.35), (5.8, s - 0.5, 1.35)):
                L.put((0, 0, 0), 0.5 * (1 - smooth(-0.3, 1.1, circle(u, v, cx, cy, r))))
                L.brass(circle(u, v, cx, cy, r), r, 0.06, 41, 1.15)
    return L.image(), 42, 6


def frame(t):
    """The thin binding of the small cards and the step window: a brass rim, a rolled edge, capped corners.
    Its middle is open: the leather tile lies under it."""
    w = h = 72
    L = Layer(w, h)
    x, y = L.x, L.y
    o = 6
    outer = box(x, y, o, o, w - o, h - o, 5)
    L.shadow(lambda a, b: box(a, b, o, o, w - o, h - o, 5), 6, 0.80, 1.8)
    L.a *= 1 - cover(outer)
    inner = box(x, y, o + 6.4, o + 6.4, w - o - 6.4, h - o - 6.4, 2)
    L.put((0, 0, 0), 0.60 * cover(inner) * (1 - smooth(0, 9, -inner)))
    prof = np.clip(-outer / 6.4, 0, 1)
    leather_face(L, np.maximum(outer, -inner), t, 1.5 * np.sqrt(np.clip(1 - (2 * prof - 1) ** 2, 0, 1)), 13, 0.88)
    L.put((0, 0, 0), 0.7 * (1 - smooth(0, 1.1, np.abs(inner))))
    L.brass(np.abs(inner) - 0.42, 0.42, 0.10, 23, 0.95)
    L.brass(np.maximum(outer, -box(x, y, o + 1.5, o + 1.5, w - o - 1.5, h - o - 1.5, 4)), 0.8, 0.12, 24, 0.98)
    for sx in (0, 1):
        for sy in (0, 1):
            u = (w - x if sx else x) - o + 0.7
            v = (h - y if sy else y) - o + 0.7
            plate = np.maximum(box(u, v, 0, 0, 14.5, 14.5, 4.6), -circle(u, v, 16.4, 16.4, 9.6))
            L.put((0, 0, 0), 0.5 * (1 - smooth(-0.4, 1.7, plate)))
            L.brass(plate, 1.0, 0.12, 25 + sx + 2 * sy)
            L.put(BRASS[0], 0.6 * cover(np.abs(plate + 1.7) - 0.26))
            L.put((0, 0, 0), 0.45 * (1 - smooth(-0.3, 0.9, circle(u, v, 6.0, 6.0, 1.4))))
            L.brass(circle(u, v, 6.0, 6.0, 1.4), 1.3, 0.05, 29, 1.15)
    return L.image(), 24, 6


def card(t):
    """A tooled panel sunk into the leather: a dark middle, a notched brass fillet, a lit lower lip."""
    w = h = 56
    L = Layer(w, h)
    x, y = L.x, L.y
    d = box(x, y, 1, 1, w - 1, h - 1, 3)
    L.put(np.array(t["hide_hi"]) * 1.1, 0.55 * cover(np.abs(box(x, y, 1, 1.6, w - 1, h - 0.4, 3)) - 0.5) * smooth(h * 0.45, h - 2, y))
    L.put(np.array(t["deep"]) * 0.75, 0.80 * cover(d))
    L.put((0, 0, 0), 0.62 * cover(d) * (1 - smooth(0, 7, -d)) * (0.55 + 0.45 * (1 - smooth(0, h * 0.7, y))))
    fil = notched(x, y, 4, 4, w - 4, h - 4, 5)
    L.put((0, 0, 0), 0.55 * cover(np.abs(fil - 0.3) - 0.75))
    L.brass(np.abs(fil) - 0.42, 0.42, 0.10, 51, 0.92)
    for cx in (6.2, w - 6.2):
        for cy in (6.2, h - 6.2):
            L.brass(circle(x, y, cx, cy, 1.15), 1.1, 0.05, 52, 1.05)
    return L.image(), 14, 0


def well(t):
    """The page set into the cover: a deep lip all round, a brass fillet, open in the middle."""
    w = h = 72
    L = Layer(w, h)
    x, y = L.x, L.y
    d = box(x, y, 1, 1, w - 1, h - 1, 4)
    L.put(np.array(t["hide_hi"]) * 1.2, 0.6 * cover(np.abs(box(x, y, 1, 1.4, w - 1, h - 0.3, 4)) - 0.5) * smooth(h * 0.45, h - 2, y))
    L.put((0, 0, 0), 0.85 * cover(d) * (1 - smooth(0, 13, -d)) ** 1.7)
    L.put((0, 0, 0), 0.6 * cover(np.abs(d + 2.4) - 1.0))
    L.brass(np.abs(d + 2.2) - 0.5, 0.5, 0.10, 57, 0.95)
    return L.image(), 18, 0


def slot(t):
    """A small sunk plate for rows and tiles: no fillet, a fine brass hairline."""
    w = h = 28
    L = Layer(w, h)
    d = box(L.x, L.y, 0.6, 0.6, w - 0.6, h - 0.6, 2)
    L.put(np.array(t["deep"]) * 0.8, 0.72 * cover(d))
    L.put((0, 0, 0), 0.5 * cover(d) * (1 - smooth(0, 4, -d)))
    L.put(BRASS[2], 0.50 * cover(np.abs(d + 0.35) - 0.35))
    return L.image(), 7, 0


def page(t):
    """A sheet's edge: the shadow it throws, a browned rim, a hand-cut corner."""
    w = h = 88
    L = Layer(w, h)
    x, y = L.x, L.y
    o = 8
    L.shadow(lambda a, b: box(a, b, o, o, w - o, h - o, 3), 7, 0.70, 2.2)
    d = box(x, y, o, o, w - o, h - o, 1.4)
    inside = cover(d)
    corner = np.minimum(np.minimum(x, w - x), 40) + np.minimum(np.minimum(y, h - y), 40)
    # punch the sheet's own area clear, then lay the browning over the paper drawn beneath
    L.a *= 1 - inside
    n = noise(w, h, 7, 61)
    near = np.clip(1 - (corner - 2 * o) / 34, 0, 1)
    reach = 7 + 11 * near * (1 + 0.5 * n)
    burn = (1 - smooth(0, 1, -d / reach))
    L.put((0.30, 0.165, 0.06), inside * (0.50 * burn ** 1.6))
    L.put((0.16, 0.08, 0.03), inside * 0.62 * (1 - smooth(0, 1.3, -d)))
    L.put((1, 0.95, 0.82), inside * 0.38 * cover(np.abs(d + 1.7) - 0.35) * (1 - smooth(h * 0.3, h * 0.6, y)))
    return L.image(), 30, 8


def shade(t):
    """A plain soft shadow."""
    w = h = 48
    L = Layer(w, h)
    L.shadow(lambda a, b: box(a, b, 9, 9, w - 9, h - 9, 3), 9, 0.8, 1)
    return L.image(), 20, 9


def button(t, face="hide", state="up"):
    """hide: leather in a brass rim; brass: a polished plate; slip: a vellum label; quiet: a sunk plate."""
    w = h = 32
    L = Layer(w, h)
    x, y = L.x, L.y
    d = box(x, y, 1, 1, w - 1, h - 1, 3.2)
    if face in ("hide", "brass"):
        L.shadow(lambda a, b: box(a, b, 1.2, 1.2, w - 1.2, h - 1.2, 3), 1.6, 0.7, 0.8)
    body = box(x, y, 1, 1, w - 1, h - 1.6, 3.2)
    if face == "hide":
        L.brass(body, 1.2, 0.10, 71, 1.12 if state == "over" else 0.95)
        f = box(x, y, 2.5, 2.5, w - 2.5, h - 3.1, 2.2)
        prof = np.clip(-f / 3.0, 0, 1)
        sunk = state == "down"
        leather_face(L, f, t, (1.5 if not sunk else -1.2) * np.sqrt(np.clip(1 - (1 - prof) ** 2, 0, 1)), 73,
                     1.28 if state == "over" else 0.72 if sunk else 1.0, (9, w - 9))
        sheen = 1 - smooth(2.5, h * 0.55, y)
        L.put(np.array(t["hide_hi"]) * 1.5, cover(f) * (0.05 if sunk else 0.30 if state == "over" else 0.20) * sheen)
        L.put((0, 0, 0), 0.55 * cover(np.abs(f) - 0.42))
    elif face == "brass":
        L.brass(body, 1.3, 0.07, 75, 0.82)
        f = box(x, y, 2.4, 2.4, w - 2.4, h - 3.0, 2.2)
        g = np.clip((y - 2.4) / (h - 5.4), 0, 1)
        top, mid, low = np.array((0.97, 0.83, 0.55)), np.array((0.83, 0.64, 0.33)), np.array((0.61, 0.43, 0.19))
        if state == "down":
            top, mid, low = low * 0.92, mid * 0.86, mid * 0.95
        c = np.where(g[..., None] < 0.45, top + (mid - top) * (g / 0.45)[..., None], mid + (low - mid) * ((g - 0.45) / 0.55)[..., None])
        c = c * (1 + 0.035 * noise(w, h, 6, 76)[..., None] * 0.3) * (1.10 if state == "over" else 1)
        L.put(c, cover(f))
        L.put((0.25, 0.15, 0.05), 0.60 * cover(np.abs(f) - 0.4))
        L.put((1, 0.97, 0.82), 0.55 * cover(np.abs(box(x, y, 3.2, 3.3, w - 3.2, h, 2.0)) - 0.32) * (1 - smooth(3.5, 9, y)))
    elif face == "slip":
        L.shadow(lambda a, b: box(a, b, 1.2, 1.2, w - 1.2, h - 1.2, 2), 1.8, 0.7, 0.8)
        f = box(x, y, 1, 1, w - 1, h - 1.6, 2.2)
        vellum_face(L, f, 3.2, 77, 1.03)
        L.put((0.42, 0.25, 0.10), 0.55 * cover(np.abs(box(x, y, 3.3, 3.3, w - 3.3, h - 3.9, 1.0)) - 0.30))
        L.put((1, 0.97, 0.88), 0.45 * cover(np.abs(f + 0.9) - 0.3) * (1 - smooth(3, 8, y)))
    else:
        f = box(x, y, 1, 1, w - 1, h - 1, 2.6)
        a = {"up": 0.42, "over": 0.30}[state]
        L.put(np.array(t["deep"]), a * cover(f))
        L.put((0, 0, 0), 0.45 * cover(f) * (1 - smooth(0, 3.5, -f)) * (1 - smooth(0, h * 0.8, y)))
        L.put(BRASS[3 if state == "over" else 1], (0.85 if state == "over" else 0.70) * cover(np.abs(f + 0.3) - 0.32))
    return L.image(), 9, 0


def plate(on):
    """The auction console's key: a bevelled plate in greys, tinted to the button's colour in game."""
    def draw(t):
        w = h = 28
        L = Layer(w, h)
        x, y = L.x, L.y
        L.shadow(lambda a, b: box(a, b, 1.2, 1.2, w - 1.2, h - 1.6, 2.4), 1.5, 0.75, 0.8)
        d = box(x, y, 1, 1, w - 1, h - 1.6, 2.6)
        g = np.clip((y - 1) / (h - 2.6), 0, 1)[..., None]
        L.put(np.array((0.92,) * 3) * (1 - 0.42 * g), cover(d))                    # the rim, lit from above
        f = box(x, y, 2, 2, w - 2, h - 2.6, 1.9)
        hi, lo = (0.50, 0.20) if on else (0.27, 0.12)
        L.put(np.array((1.0,) * 3) * (hi + (lo - hi) * np.clip(g * 1.15, 0, 1)), cover(f))
        L.put((0, 0, 0), 0.55 * cover(np.abs(f) - 0.35))
        L.put((1, 1, 1), (0.34 if on else 0.20) * cover(np.abs(box(x, y, 2.8, 2.9, w - 2.8, h, 1.4)) - 0.3) * (1 - smooth(3.4, 7, y)))
        return L.image(), 7, 0
    return draw


def deck(t):
    """The auction console's board: smoked glass let into the desk, a brass hairline, screwed corners."""
    w = h = 60
    L = Layer(w, h)
    x, y = L.x, L.y
    L.shadow(lambda a, b: box(a, b, 1, 1, w - 1, h - 1, 3), 2.5, 0.6, 0.6)
    d = box(x, y, 1, 1, w - 1, h - 1, 3)
    g = np.clip(y / 40, 0, 1)[..., None]
    L.put(np.array((0.075, 0.095, 0.125)) * (1 - g) + np.array((0.030, 0.041, 0.058)) * g, 0.97 * cover(d))
    L.put((0, 0, 0), 0.45 * cover(d) * (1 - smooth(0, 6, -d)))
    L.brass(np.abs(d + 0.7) - 0.55, 0.55, 0.10, 91, 0.86)
    L.put((0.75, 0.88, 1), 0.10 * cover(np.abs(box(x, y, 2.6, 2.7, w - 2.6, h, 2)) - 0.35) * (1 - smooth(4, 14, y)))
    for cx in (5.4, w - 5.4):
        for cy in (5.4, h - 5.4):
            L.put((0, 0, 0), 0.6 * cover(circle(x, y, cx, cy + 0.3, 1.9)))
            L.brass(circle(x, y, cx, cy, 1.35), 1.2, 0.05, 92, 1.0)
    return L.image(), 13, 0


def cell(t):
    """A figure's window on the board: black glass, a lit lower lip."""
    w = h = 28
    L = Layer(w, h)
    x, y = L.x, L.y
    d = box(x, y, 0.6, 0.6, w - 0.6, h - 1.2, 2)
    L.put((0.55, 0.66, 0.78), 0.30 * cover(np.abs(box(x, y, 0.6, 1.2, w - 0.6, h - 0.5, 2)) - 0.4) * smooth(h * 0.4, h - 2, y))
    L.put((0.012, 0.018, 0.028), 0.90 * cover(d))
    L.put(BRASS[2], 0.55 * cover(np.abs(box(x, y, 1.3, 1.3, w - 1.3, h - 1.9, 1.6)) - 0.35))
    L.put((0, 0, 0), 0.8 * cover(np.abs(d + 0.6) - 0.6))
    L.put((0.6, 0.75, 0.9), 0.055 * cover(d + 2) * (1 - smooth(2, h * 0.5, y)))
    return L.image(), 7, 0


def tab(t, on):
    """The index tabs along the foot of the book: leather, or a vellum one pulled forward."""
    w, h = 48, 36
    L = Layer(w, h)
    x, y = L.x, L.y
    shape = np.maximum(box(x, y, 1, -8, w - 1, h - (1.5 if on else 4), 6), -y + (0 if on else 2))
    L.shadow(lambda a, b: np.maximum(box(a, b, 1.5, -8, w - 1.5, h - (2 if on else 4.5), 6), -b), 2.4, 0.75, 0.9)
    if on:
        vellum_face(L, shape, 5, 81, 1.03)
        inner = np.maximum(box(x, y, 3.6, -8, w - 3.6, h - 4.2, 4.2), -y - 9)
        L.put((0.42, 0.25, 0.10), 0.55 * cover(np.abs(inner) - 0.32))
        L.put((0, 0, 0), 0.35 * cover(shape) * (1 - smooth(0, 5, y)))
    else:
        L.brass(shape, 1.0, 0.10, 82, 0.72)
        f = np.maximum(box(x, y, 2.1, -8, w - 2.1, h - 5.1, 5), -y + 3)
        prof = np.clip(-box(x, y, 2.1, -8, w - 2.1, h - 5.1, 5) / 3, 0, 1)
        leather_face(L, f, t, 1.3 * np.sqrt(np.clip(1 - (1 - prof) ** 2, 0, 1)), 83, 0.86)
        L.put((0, 0, 0), 0.62 * cover(f) * (1 - smooth(2, 13, y)))
    return L.image(), (13, 13, 9, 13), 0


def ribbon(t):
    """The chosen entry of a rail: a vellum marker with a cut tail, pinned on the left."""
    w, h = 72, 40
    L = Layer(w, h)
    x, y = L.x, L.y

    def shape(a, b):
        d = box(a, b, 1.5, 2, w - 1.5, h - 2.6, 1.6)
        tail = (a - (w - 1.5)) * 0.80 + 7.6 - np.abs(b - h / 2 + 0.3) * 0.44 * 1.0
        return np.maximum(d, tail * 0.75)
    L.shadow(shape, 2.4, 0.75, 1.2)
    d = shape(x, y)
    vellum_face(L, d, 3.6, 91, 1.03)
    L.put((0.42, 0.25, 0.10), 0.55 * cover(np.abs(d + 2.3) - 0.32))
    return L.image(), (12, 18, 12, 12), 0


def pill(t):
    """A stamped tag; white, tinted by its status."""
    w = h = 20
    L = Layer(w, h)
    d = box(L.x, L.y, 0.8, 0.8, w - 0.8, h - 0.8, 3.2)
    L.put((1, 1, 1), 0.17 * cover(d))
    L.put((1, 1, 1), 0.85 * cover(np.abs(d + 0.4) - 0.42))
    L.put((1, 1, 1), 0.30 * cover(np.abs(d + 2.0) - 0.25))
    return L.image(), 6, 0


def track(t):
    """The groove a progress bar runs in."""
    w, h = 24, 10
    L = Layer(w, h)
    d = box(L.x, L.y, 0.4, 0.4, w - 0.4, h - 0.4, 4.2)
    L.put(BRASS[2], 0.85 * cover(d))
    f = box(L.x, L.y, 1.2, 1.2, w - 1.2, h - 1.2, 3.5)
    L.put((0.028, 0.030, 0.032), cover(f))
    L.put((0, 0, 0), 0.7 * cover(f) * (1 - smooth(1, 5, L.y)))
    return L.image(), 4.8, 0


def fill(t):
    """What fills it; white, tinted."""
    w, h = 24, 10
    L = Layer(w, h)
    d = box(L.x, L.y, 1.4, 1.4, w - 1.4, h - 1.4, 3.2)
    g = np.clip((L.y - 1.4) / (h - 2.8), 0, 1)
    v = 0.98 - 0.45 * g + 0.30 * np.exp(-((g - 0.24) / 0.13) ** 2)
    L.put(np.dstack([v, v, v]), cover(d))
    return L.image(), 4.8, 0


def iconframe(t):
    """The brass rim round an icon."""
    w = h = 40
    L = Layer(w, h)
    x, y = L.x, L.y
    L.shadow(lambda a, b: box(a, b, 3, 3, w - 3, h - 3, 2), 3, 0.75, 0.8)
    o, i = box(x, y, 2, 2, w - 2, h - 2, 2.2), box(x, y, 4.4, 4.4, w - 4.4, h - 4.4, 0.8)
    L.brass(np.maximum(o, -i), 1.1, 0.11, 101)
    L.put((0, 0, 0), 0.85 * cover(np.abs(i) - 0.45))
    L.a *= 1 - cover(i + 0.45)
    L.put((0, 0, 0), 0.45 * cover(i + 0.4) * (1 - smooth(0, 2.4, -i)))
    return L.image(), 8, 4.2


def medallion(t):
    """The round frame of your portrait."""
    s = 92
    L = Layer(s, s)
    x, y = L.x, L.y
    c = s / 2
    r = np.hypot(x - c, y - c)
    a = np.arctan2(y - c, x - c)
    L.shadow(lambda p, q: circle(p, q, c, c, 40), 5, 0.8, 1.5)
    L.brass(np.maximum(r - 40.5, 31 - r), 2.4, 0.12, 111)
    # a ring of beads between two fillets
    L.put(BRASS[0], 0.75 * cover(np.abs(r - 35.6) - 2.5))
    k = 44
    ang = (np.mod(a, 2 * math.pi / k) - math.pi / k) * 35.6
    bead = np.hypot(ang, r - 35.6) - 1.55
    L.brass(bead, 1.5, 0.05, 112, 1.1)
    L.put((0, 0, 0), 0.9 * cover(np.abs(r - 30.8) - 0.6))
    L.a *= 1 - cover(r - 30.4)
    L.put((0, 0, 0), 0.55 * cover(r - 30.6) * smooth(25, 31, r))
    for i in range(4):
        q = i * math.pi / 2
        px, py = c + 40 * math.cos(q), c + 40 * math.sin(q)
        dia = (np.abs(x - px) + np.abs(y - py)) - 5.2
        L.put((0, 0, 0), 0.5 * (1 - smooth(-0.4, 1.6, dia)))
        L.brass(dia, 2.6, 0.08, 113, 1.08)
    return L.image(), 0, 0


def plaque(t):
    """The title plate on the top edge: brass, engraved, with pointed ends."""
    w, h = 168, 46
    L = Layer(w, h)
    x, y = L.x, L.y
    cy = 22

    def shape(a, b):
        d = box(a, b, 17, 5, w - 17, 39, 2)
        lobe = np.minimum(circle(a, b, 17, cy, 9.5), circle(a, b, w - 17, cy, 9.5))
        tip = np.minimum((np.abs(a - 7.5) * 0.9 + np.abs(b - cy)) - 6.2, (np.abs(a - (w - 7.5)) * 0.9 + np.abs(b - cy)) - 6.2)
        return np.minimum(np.minimum(d, lobe), tip * 0.72)
    L.shadow(shape, 5, 0.85, 2)
    d = shape(x, y)
    L.brass(d, 1.7, 0.10, 121)
    f = box(x, y, 20, 8.4, w - 20, 35.6, 1.4)
    leather_face(L, f, t, None, 122, 0.70)
    L.put((0, 0, 0), 0.62 * cover(f) * (1 - smooth(0, 6, -f)))
    L.put((0, 0, 0), 0.85 * cover(np.abs(f) - 0.5))
    L.brass(np.abs(notched(x, y, 23, 11.2, w - 23, 32.8, 3)) - 0.36, 0.36, 0.08, 123, 0.9)
    for px in (17 - 3.4, w - 17 + 3.4):
        L.put((0, 0, 0), 0.5 * (1 - smooth(-0.3, 1.1, circle(x, y, px, cy, 2.1))))
        L.brass(circle(x, y, px, cy, 2.1), 2, 0.05, 124, 1.15)
    return L.image(), (32, 32, 14, 14), 0


def rule(t):
    """The flourish under a heading; white, tinted gold on leather and ink on paper."""
    w, h = 250, 20
    L = Layer(w, h)
    x, y = L.x, L.y
    c, m = w / 2, h / 2
    u = np.abs(x - c)
    d = np.abs(y - m) - np.clip(0.55 * (1 - (u - 24) / 98), 0.02, 0.55)
    d = np.maximum(d, np.maximum(24 - u, u - 121))
    d = np.minimum(d, curve(u, y, spiral(30, m - 3.8, 3.9, 0.5, math.radians(90), math.radians(90 - 470)), 0.38))
    d = np.minimum(d, curve(u, y, spiral(41, m + 3.3, 3.3, 0.5, math.radians(-90), math.radians(-90 + 440)), 0.34))
    d = np.minimum(d, curve(u, y, [(24, m), (19, m + 2.2), (14.5, m + 2.0), (11, m)], [0.5, 0.6, 0.45]))
    d = np.minimum(d, curve(u, y, [(24, m), (19, m - 2.2), (14.5, m - 2.0), (11, m)], [0.5, 0.6, 0.45]))
    star = np.minimum(np.abs(x - c) * 0.42 + np.abs(y - m) - 2.9, np.abs(x - c) + np.abs(y - m) * 0.42 - 2.9)
    star = np.minimum(star, np.abs(np.hypot(x - c, y - m) - 6.0) - 0.42)
    d = np.minimum(d, star)
    d = np.minimum(d, np.minimum(circle(u, y, 52, m + 2.6, 0.75), (np.abs(u - 121) + np.abs(y - m)) - 1.9))
    L.put((1, 1, 1), cover(d))
    return L.image(), 0, 0


def corner(t):
    """A page's corner flourish in ink; white, tinted (top left; the others are mirrored)."""
    s = 44
    L = Layer(s, s)
    x, y = L.x, L.y
    d = np.full(x.shape, 1e9)
    for p, q in ((x, y), (y, x)):
        d = np.minimum(d, curve(p, q, [(7, 3), (20, 3), (42, 3)], [0.55, 0.28]))
        d = np.minimum(d, curve(p, q, [(12, 6.4), (24, 6.4), (32, 6.4)], [0.38, 0.2]))
        d = np.minimum(d, curve(p, q, spiral(15.5, 12.2, 4.6, 0.6, math.radians(-115), math.radians(-115 + 480)), 0.42))
        d = np.minimum(d, curve(p, q, [(13.6, 8.0), (19, 9.2), (24, 12.4), (27.6, 11.0)], [0.55, 0.45, 0.22]))
        d = np.minimum(d, circle(p, q, 29.4, 9.8, 0.85))
    d = np.minimum(d, (np.abs(x - 5.2) + np.abs(y - 5.2)) - 2.7)
    d = np.minimum(d, curve(x, y, [(6.5, 6.5), (10.5, 10.5)], 0.4))
    L.put((1, 1, 1), cover(d))
    return L.image(), 0, 0


def compass(t):
    """The compass rose tooled into the leather; white, laid on faintly."""
    s = 150
    L = Layer(s, s)
    x, y = L.x, L.y
    c = s / 2
    r, a = np.hypot(x - c, y - c), np.arctan2(y - c, x - c)
    d = np.minimum(np.abs(r - 71) - 0.7, np.abs(r - 67.5) - 0.3)
    d = np.minimum(d, np.minimum(np.abs(r - 50) - 0.45, np.abs(r - 20) - 0.4))
    k = 72
    tick = np.abs((np.mod(a + math.pi / k, 2 * math.pi / k) - math.pi / k) * r) - 0.3
    d = np.minimum(d, np.maximum(tick, np.maximum(62 - r, r - 67)))
    out = 0.75 * cover(d)
    for n, (size, wide, off, dim) in enumerate(((47, 7.0, math.pi / 4, 0.55), (65, 10.0, 0, 1.0))):
        for i in range(4):
            q = off + i * math.pi / 2
            p = (x - c) * math.cos(q) + (y - c) * math.sin(q)
            s2 = -(x - c) * math.sin(q) + (y - c) * math.cos(q)
            base = wide
            half = np.where(p < base, p, base * (size - p) / (size - base))
            in_ = np.abs(s2) - half
            tri = np.maximum(in_, np.maximum(-p, p - size)) * 0.9
            out = np.where(cover(tri) > 0, np.maximum(out * (1 - cover(tri)), cover(tri) * np.where(s2 < 0, 1.0, 0.32) * dim), out)
            out = np.maximum(out, cover(np.abs(tri) - 0.3) * dim)
    out = out * (1 - cover(circle(x, y, c, c, 4.6))) + cover(np.abs(circle(x, y, c, c, 3.6)) - 0.7)
    L.put((1, 1, 1), np.clip(out, 0, 1))
    return L.image(), 0, 0


def wax(t):
    """A wax seal's disc, grey, tinted: a run edge, a pressed well for the icon."""
    s = 60
    L = Layer(s, s)
    x, y = L.x, L.y
    c = s / 2
    r, a = np.hypot(x - c, y - c), np.arctan2(y - c, x - c)
    edge = 25.5 + 1.0 * np.sin(3 * a + 0.6) + 0.8 * np.sin(5 * a + 2.1) + 0.45 * np.sin(9 * a + 1)
    d = r - edge
    L.shadow(lambda p, q: np.hypot(p - c, q - c) - 25.5, 3.4, 0.6, 1.6)
    h = 3.4 * np.sqrt(np.clip(1 - (1 - np.clip(-d / 5.5, 0, 1)) ** 2, 0, 1))
    h -= 1.6 * (1 - smooth(18.0, 20.4, r))
    h += 0.10 * noise(s, s, 6, 131)
    diff, spec = lit(h)
    v = 0.30 + 0.62 * diff + 0.05 * noise(s, s, 12, 132)
    v = v * (0.80 + 0.20 * smooth(0, 4, -d))
    v = np.clip(v, 0, 1) + 0.55 * spec ** 30
    L.put(np.dstack([v, v, v]), cover(d))
    L.put((0, 0, 0), 0.28 * cover(np.abs(r - 18.4) - 0.5))
    return L.image(), 0, 0


def ring(t):
    """A round brass rim whose band hides the corners of the square icon under it."""
    s = 40
    L = Layer(s, s)
    x, y = L.x, L.y
    r = np.hypot(x - 20, y - 20)
    L.shadow(lambda a, b: circle(a, b, 20, 20, 17.2), 2.6, 0.75, 0.9)
    L.brass(np.maximum(r - 17.6, 11.4 - r), 2.2, 0.10, 161)
    L.put((0, 0, 0), 0.5 * cover(np.abs(r - 14.4) - 0.45))
    L.put((0, 0, 0), 0.9 * cover(np.abs(r - 11.4) - 0.5))
    L.a *= 1 - cover(r - 11.2)
    L.put((0, 0, 0), 0.5 * cover(r - 11.4) * smooth(8, 11.6, r))
    return L.image(), 0, 8.0


def token(tinted):
    """A thin round rim for the journal's small icons: it covers the corners of a square icon 25.8 across.
    Brass, or silver to be tinted (an item's quality, a fall)."""
    def draw(t):
        s = 40
        L = Layer(s, s)
        x, y = L.x, L.y
        r = np.hypot(x - 20, y - 20)
        L.shadow(lambda a, b: circle(a, b, 20, 20, 18.2), 1.8, 0.55, 0.7)
        band = np.maximum(r - 18.6, 13.9 - r)
        if tinted:
            h = 2.2 * np.sqrt(np.clip(1 - (1 - np.clip(-band / 2.3, 0, 1)) ** 2, 0, 1)) + 0.10 * noise(s, s, 6, 171)
            diff, spec = lit(h)
            v = np.clip(0.34 + 0.62 * diff, 0, 1) + 0.5 * spec ** 26
            L.put(np.dstack([v, v, v]), cover(band))
        else:
            L.brass(band, 2.3, 0.10, 171)
        L.put((0, 0, 0), 0.55 * cover(np.abs(r - 18.5) - 0.35))
        L.a *= 1 - cover(r - 13.7)
        L.put((0.05, 0.03, 0.01), 0.96 * cover(r - 14.2) * smooth(11.6, 13.1, r))
        return L.image(), 0, 0
    return draw


def cloth_shape(a, b):
    """The hanging cloth of a banner, 96 across, cut to three points at the foot."""
    foot = 92 + 13 * np.abs(np.sin((a - 18) / 96 * 3 * math.pi)) ** 0.8
    return np.maximum(box(a, b, 18, 9, 114, 130), (b - foot) * 0.8)


def cloth(t):
    """A fellowship's banner: woven cloth in soft folds; grey, tinted in the band's colour."""
    w, h = 132, 116
    L = Layer(w, h)
    x, y = L.x, L.y
    L.shadow(cloth_shape, 3.0, 0.5, 1.6)
    d = cloth_shape(x, y)
    # the folds hang from the rod and open toward the foot
    drop = np.clip((y - 9) / 90, 0, 1)
    u = (x - 66) * (1 - 0.07 * drop)
    fold = 1.5 * np.sin(u / 7.6 + 0.6) + 0.8 * np.sin(u / 3.9 + 2.1 + 0.5 * drop)
    height = fold * (0.45 + 0.55 * drop) + 0.05 * noise(w, h, 1.2, 311, 2)
    diff, spec = lit(height)
    weave = 0.025 * (np.sin(x * 2 * math.pi / 1.5) * np.sin(y * 2 * math.pi / 1.5))
    v = 0.30 + 0.72 * diff + weave + 0.05 * noise(w, h, 22, 312) + 0.10 * spec ** 10
    v *= 1 - 0.38 * (1 - smooth(9, 17, y)) - 0.10 * drop
    v = np.clip(v, 0, 1)
    L.put(np.dstack([v, v, v]), cover(d))
    L.put((0, 0, 0), 0.45 * cover(np.abs(d + 0.4) - 0.5))
    return L.image(), 0, 0


def clothtrim(t):
    """What goes over the banner's cloth: the brass rod and its finials, the gold thread, the tassels."""
    w, h = 132, 116
    L = Layer(w, h)
    x, y = L.x, L.y
    d = cloth_shape(x, y)
    under = cover(d)
    thread = 0.80 + 0.20 * np.sin((x + y) * 2 * math.pi / 1.7)
    gold = np.dstack([0.93 * thread, 0.72 * thread, 0.33 * thread])
    L.put(gold, 0.95 * cover(np.abs(d + 4.2) - 0.75) * smooth(12, 15, y) * under)
    L.put(gold, 0.55 * cover(np.abs(d + 7.0) - 0.28) * smooth(14, 17, y) * under)
    for i in range(3):
        cx = 18 + 16 + 32 * i
        L.brass(circle(x, y, cx, 105.4, 2.0), 1.6, 0.1, 320 + i)
        tail = np.maximum(np.abs(x - cx) - 1.3 - 0.09 * (y - 107), np.maximum(107 - y, y - 114))
        L.put(gold * (0.75 + 0.25 * np.sin(x * 5))[..., None], cover(tail))
    rod = lambda a, b: box(a, b, 8, 4.6, 124, 10.2, 2.8)
    L.shadow(rod, 2.0, 0.6, 1.4)
    L.brass(rod(x, y), 2.8, 0.12, 330)
    for cx, side in ((8, -1), (124, 1)):
        knob = np.minimum(circle(x, y, cx, 7.4, 4.6), circle(x, y, cx + side * 5.2, 7.4, 2.0))
        L.brass(knob, 3.4, 0.10, 332)
    return L.image(), 0, 0


def waxring(t):
    """The wax seal poured round an icon: the same run edge, open in the middle; grey, tinted."""
    s = 60
    L = Layer(s, s)
    x, y = L.x, L.y
    c = s / 2
    r, a = np.hypot(x - c, y - c), np.arctan2(y - c, x - c)
    edge = 25.5 + 1.0 * np.sin(3 * a + 0.6) + 0.8 * np.sin(5 * a + 2.1) + 0.45 * np.sin(9 * a + 1)
    d = np.maximum(r - edge, 15.6 - r)
    L.shadow(lambda p, q: np.hypot(p - c, q - c) - 25.5, 3.4, 0.6, 1.6)
    h = 3.6 * np.sqrt(np.clip(1 - (1 - np.clip(-d / 4.6, 0, 1)) ** 2, 0, 1)) + 0.10 * noise(s, s, 6, 131)
    diff, spec = lit(h)
    v = np.clip((0.30 + 0.62 * diff + 0.05 * noise(s, s, 12, 132)) * (0.78 + 0.22 * smooth(0, 3, -d)), 0, 1) + 0.55 * spec ** 30
    L.put(np.dstack([v, v, v]), cover(d))
    L.a *= 1 - cover(r - 15.4)
    L.put((0, 0, 0), 0.6 * cover(r - 15.7) * smooth(11.5, 15.8, r))
    return L.image(), 0, 14.0


def mark(t):
    """The bookmark hanging from the page; white, tinted by your level band."""
    w, h = 22, 72
    L = Layer(w, h)
    x, y = L.x, L.y

    def shape(a, b):
        return np.maximum(box(a, b, 3, -6, w - 3, h - 4), (b - (h - 4)) * 0.75 + 6.0 - np.abs(a - w / 2) * 0.80)
    L.shadow(shape, 2.6, 0.6, 1.4)
    d = shape(x, y)
    fold = 0.86 + 0.10 * np.sin((x - 3) / (w - 6) * math.pi * 3) + 0.03 * noise(w, h, 1, 141, 1)
    fold = fold * (1 - 0.45 * (1 - smooth(0, 9, y)))
    L.put(np.dstack([fold] * 3), cover(d))
    for e in (5.0, w - 5.0):
        L.put((1, 1, 1), 0.5 * cover(np.abs(x - e) - 0.35) * cover(d + 1.6))
    return L.image(), 0, 0


def gem(t):
    s = 12
    L = Layer(s, s)
    d = (np.abs(L.x - 6) + np.abs(L.y - 6)) * 0.72 - 3.4
    v = np.where(L.x + L.y < 12, 1.0, 0.66) * np.where(L.x < L.y, 0.92, 1.0)
    L.put((0, 0, 0), 0.5 * (1 - smooth(-0.3, 1.2, d)))
    L.put(np.dstack([v] * 3), cover(d))
    return L.image(), 0, 0


def chev(t):
    """The arrow that says "this opens": a plain chevron, white, tinted in the game."""
    L = Layer(12, 12)
    x, y = L.x, L.y
    d = np.minimum(seg(x, y, 4.1, 2.4, 7.9, 6, 1.0), seg(x, y, 7.9, 6, 4.1, 9.6, 1.0))
    L.put((1, 1, 1), cover(d))
    return L.image(), 0, 0


def lens(t):
    """The magnifier in an empty search box, white, tinted in the game."""
    L = Layer(16, 16)
    x, y = L.x, L.y
    L.put((1, 1, 1), cover(np.abs(circle(x, y, 6.6, 6.6, 4.3)) - 0.75))
    L.put((1, 1, 1), 0.16 * cover(circle(x, y, 6.6, 6.6, 3.8)))
    L.put((1, 1, 1), cover(seg(x, y, 10.0, 10.0, 13.6, 13.6, 1.15)))
    return L.image(), 0, 0


def disc(t):
    """A brass stud: the count beside a rail entry, a page's button."""
    s = 32
    L = Layer(s, s)
    x, y = L.x, L.y
    L.shadow(lambda a, b: circle(a, b, 16, 16, 13), 2.6, 0.75, 1)
    L.brass(circle(x, y, 16, 16, 13.4), 2.4, 0.09, 151)
    f = circle(x, y, 16, 16, 10.6)
    leather_face(L, f, t, 1.0 * np.sqrt(np.clip(1 - (np.hypot(x - 16, y - 16) / 11) ** 2, 0, 1)), 152, 0.9)
    L.put((0, 0, 0), 0.7 * cover(np.abs(f) - 0.45))
    return L.image(), 0, 0


def stud_glyph(kind):
    def draw(t):
        L = Layer(32, 32)
        im = disc(t)[0].resize((int(32 * D), int(32 * D)), Image.LANCZOS)
        a = np.asarray(im) / 255.0
        L.rgb, L.a = a[..., :3].copy(), a[..., 3].copy()
        x, y = L.x, L.y
        if kind == "close":
            d = np.minimum(seg(x, y, 12, 12, 20, 20, 1.15), seg(x, y, 20, 12, 12, 20, 1.15))
        elif kind in ("prev", "next"):
            u = 32 - x if kind == "next" else x
            d = np.minimum(seg(u, y, 18.6, 10.8, 12.9, 16, 1.2), seg(u, y, 12.9, 16, 18.6, 21.2, 1.2))
        elif kind in ("plus", "minus"):
            d = seg(x, y, 11.4, 16, 20.6, 16, 1.1)
            if kind == "plus":
                d = np.minimum(d, seg(x, y, 16, 11.4, 16, 20.6, 1.1))
        L.put((0, 0, 0), 0.7 * (1 - smooth(-0.2, 1.3, d)))
        L.brass(d, 1.1, 0.04, 161, 1.28)
        return L.image(), 0, 0
    return draw


def checkbox(on, paper=False):
    """A box to tick: brass round dark leather, or (paper) a sepia square ticked in ink."""
    def draw(t):
        L = Layer(26, 26)
        x, y = L.x, L.y
        if paper:
            ink = (0.24, 0.15, 0.08)
            r = box(x, y, 5, 5, 21, 21, 1.4)
            wob = 0.35 * noise(26, 26, 6, 173)
            L.put((1.0, 0.95, 0.82), 0.45 * cover(r))
            L.put(ink, 0.14 * cover(r) * (1 - smooth(0, 5, np.minimum(x, y) - 5)))
            L.put(ink, 0.85 * cover(np.abs(r + 0.7 + wob * 0.4) - 0.6))
            L.put(ink, 0.35 * cover(np.abs(r + 2.8) - 0.3))
            if on:
                k = np.minimum(seg(x, y, 8.6, 12.4, 12.2, 17.2, 1.5), seg(x, y, 12.2, 17.2, 21.6, 4.6, 1.2))
                L.put((0.45, 0.10, 0.06), 0.95 * cover(k + wob * 0.5))
            return L.image(), 0, 0
        d = box(x, y, 4, 4, 22, 22, 2.4)
        L.shadow(lambda a, b: box(a, b, 4, 4, 22, 22, 2.4), 1.8, 0.6, 0.6)
        L.brass(d, 1.1, 0.09, 171)
        f = box(x, y, 5.8, 5.8, 20.2, 20.2, 1.2)
        L.put(np.array(t["deep"]) * 0.7, cover(f))
        L.put((0, 0, 0), 0.6 * cover(f) * (1 - smooth(0, 4, y - 5.8)))
        if on:
            k = np.minimum(seg(x, y, 9.0, 13.2, 12.2, 16.8, 1.25), seg(x, y, 12.2, 16.8, 20.2, 6.2, 1.25))
            L.put((0, 0, 0), 0.7 * (1 - smooth(-0.2, 1.6, k)))
            L.brass(k, 1.2, 0.03, 172, 1.35)
        return L.image(), 0, 0
    return draw


def thumb(t):
    """The scroll bar's thumb: a brass bar with a leather grip."""
    w, h = 14, 40
    L = Layer(w, h)
    x, y = L.x, L.y
    L.shadow(lambda a, b: box(a, b, 2.4, 1.5, w - 2.4, h - 1.8, 4), 1.4, 0.6, 0.5)
    L.brass(box(x, y, 2.2, 1, w - 2.2, h - 1.4, 4.4), 2.6, 0.08, 181)
    return L.image(), (0, 0, 9, 9), 0


def groove(t):
    w, h = 14, 32
    L = Layer(w, h)
    d = box(L.x, L.y, 3.2, 1, w - 3.2, h - 1, 3.6)
    L.put((0, 0, 0), 0.60 * cover(d))
    L.put(np.array(t["hide_hi"]), 0.55 * cover(np.abs(box(L.x, L.y, 3.6, 1, w - 2.6, h - 0.6, 3.6)) - 0.3) * smooth(w * 0.4, w * 0.8, L.x))
    return L.image(), (0, 0, 8, 8), 0


def glow(t):
    s = 64
    L = Layer(s, s)
    r = np.hypot(L.x - s / 2, L.y - s / 2) / (s / 2)
    L.put((1, 1, 1), np.clip(1 - r, 0, 1) ** 1.8)
    return L.image(), 0, 0


def halo(t):
    """A soft lit rim laid over a hovered or chosen box; white, added."""
    w = h = 32
    L = Layer(w, h)
    d = box(L.x, L.y, 1, 1, w - 1, h - 1, 3)
    L.put((1, 1, 1), cover(d) * (0.10 + 0.55 * (1 - smooth(0, 7, -d)) ** 2))
    return L.image(), 11, 0


PIECES = [
    ("window", window), ("frame", frame), ("page", page), ("compass", compass), ("rule", rule), ("plaque", plaque), ("medallion", medallion),
    ("card", card), ("well", well), ("slot", slot), ("shade", shade),
    ("btn", lambda t: button(t, "hide")), ("btnOver", lambda t: button(t, "hide", "over")), ("btnDown", lambda t: button(t, "hide", "down")),
    ("gold", lambda t: button(t, "brass")), ("goldOver", lambda t: button(t, "brass", "over")), ("goldDown", lambda t: button(t, "brass", "down")),
    ("slip", lambda t: button(t, "slip")), ("quiet", lambda t: button(t, "quiet")), ("quietOver", lambda t: button(t, "quiet", "over")),
    ("tabOn", lambda t: tab(t, True)), ("tabOff", lambda t: tab(t, False)), ("ribbon", ribbon), ("pill", pill),
    ("track", track), ("fill", fill), ("icon", iconframe), ("corner", corner), ("wax", wax), ("ring", ring), ("waxring", waxring), ("token", token(False)), ("tokenTint", token(True)), ("cloth", cloth), ("clothTrim", clothtrim), ("mark", mark), ("gem", gem),
    ("disc", disc), ("close", stud_glyph("close")), ("prev", stud_glyph("prev")), ("next", stud_glyph("next")),
    ("plus", stud_glyph("plus")), ("minus", stud_glyph("minus")), ("checkOff", checkbox(False)), ("checkOn", checkbox(True)),
    ("tickOff", checkbox(False, True)), ("tickOn", checkbox(True, True)),
    ("thumb", thumb), ("groove", groove), ("glow", glow), ("halo", halo),
    ("plate", plate(False)), ("plateOn", plate(True)), ("deck", deck), ("cell", cell),
    ("chev", chev), ("lens", lens),
]


def pack(images):
    """Shelf-pack the pictures, tallest first. -> { name: (x, y) }"""
    x = y = PAD
    shelf, at = 0, {}
    for name, im in sorted(images.items(), key=lambda kv: (-kv[1].height, kv[0])):
        if x + im.width + PAD > SIZE:
            x, y, shelf = PAD, y + shelf + 2 * PAD, 0
        if y + im.height + PAD > SIZE:
            raise SystemExit("the atlas is full at " + name)
        at[name] = (x, y)
        x += im.width + 2 * PAD
        shelf = max(shelf, im.height)
    return at


def extrude(sheet, im, x, y):
    a = np.asarray(im)
    sheet.paste(Image.fromarray(np.pad(a, ((PAD, PAD), (PAD, PAD), (0, 0)), "edge")), (x - PAD, y - PAD))


# ------------------------------------------------------------------ the two tiles

def spectrum(n, seed, lo, hi):
    """Seamless noise with its detail between lo and hi waves a tile, -1..1-ish."""
    rng = np.random.default_rng(seed)
    f = np.fft.fft2(rng.standard_normal((n, n)))
    k = np.hypot(np.fft.fftfreq(n)[:, None], np.fft.fftfreq(n)[None, :]) * n
    a = np.real(np.fft.ifft2(f * np.exp(-(k / hi) ** 2) * (1 - np.exp(-(k / lo) ** 2))))
    return a / (a.std() * 2.2)


def hide(n=512):
    """Worn leather, grey, tinted in the game: pebbled grain, creases, rubbed high places. Seamless."""
    rng = np.random.default_rng(7)
    cells = 46
    px = (np.arange(cells)[:, None] + rng.random((cells, cells))) * n / cells
    py = (np.arange(cells)[None, :] + rng.random((cells, cells))) * n / cells
    yy, xx = np.mgrid[0:n, 0:n].astype(np.float32)
    warp = 5 * spectrum(n, 8, 3, 14)
    xx, yy = xx + warp, yy + 5 * spectrum(n, 9, 3, 14)
    f1, f2 = np.full((n, n), 1e9, np.float32), np.full((n, n), 1e9, np.float32)
    gi, gj = (xx * cells / n).astype(int), (yy * cells / n).astype(int)
    for di in (-1, 0, 1):
        for dj in (-1, 0, 1):
            i, j = np.mod(gi + di, cells), np.mod(gj + dj, cells)
            dx = np.abs(px[i, j] - np.mod(xx, n)); dx = np.minimum(dx, n - dx)
            dy = np.abs(py[i, j] - np.mod(yy, n)); dy = np.minimum(dy, n - dy)
            d = np.hypot(dx, dy)
            f2 = np.where(d < f1, f1, np.minimum(f2, d)); f1 = np.minimum(f1, d)
    crack = np.clip((f2 - f1) / 3.2, 0, 1)
    worn = spectrum(n, 10, 1.2, 5)
    height = 1.15 * crack ** 0.6 * (1 - 0.35 * np.clip(worn, 0, 1)) + 0.35 * spectrum(n, 11, 30, 120)
    crease = np.abs(spectrum(n, 12, 2, 9))
    height -= 0.9 * np.exp(-(crease / 0.035) ** 2) * np.clip(0.4 + worn, 0, 1)
    gx = np.roll(height, -1, 1) - np.roll(height, 1, 1)
    gy = np.roll(height, -1, 0) - np.roll(height, 1, 0)
    v = 0.56 - 0.11 * gx * LIGHT[0] * -1.0 - 0.11 * gy * LIGHT[1] * -1.0
    v = v + 0.085 * worn + 0.03 * spectrum(n, 13, 3, 12) - 0.05 * (1 - crack)
    v = np.clip(v, 0, 1)
    rgb = np.dstack([v * 1.02, v, v * 0.985])
    return Image.fromarray((np.clip(rgb, 0, 1) * 255).astype(np.uint8))


def vellum(n=512):
    """Parchment, already warm, tinted lightly in the game: fibres, foxing, uneven tone. Seamless."""
    rng = np.random.default_rng(17)
    tone = 0.026 * spectrum(n, 18, 1, 3.5) + 0.016 * spectrum(n, 19, 4, 16) + 0.020 * spectrum(n, 20, 60, 200)
    im = Image.new("L", (n * 2, n * 2), 128)
    d = ImageDraw.Draw(im)
    for _ in range(1500):
        x, y, a = rng.random() * n, rng.random() * n, rng.normal(0, 0.5) + (math.pi / 2 if rng.random() < 0.18 else 0)
        ln, bend = 8 + rng.random() * 34, rng.normal(0, 0.5)
        pts = [(x + math.cos(a + bend * s) * ln * s, y + math.sin(a + bend * s) * ln * s) for s in np.linspace(0, 1, 6)]
        c = 128 + int(rng.choice((-1, 1)) * (8 + rng.random() * 26))
        for ox in (0, n, -n):
            for oy in (0, n, -n):
                d.line([((px + ox) * 1 + n * 0.5, (py + oy) + n * 0.5) for px, py in pts], fill=c, width=1)
    fib = np.asarray(im).astype(float)[n // 2:n // 2 + n, n // 2:n // 2 + n] / 128 - 1
    tone = tone + 0.17 * fib
    fox = np.clip(spectrum(n, 21, 2, 9) - 0.7, 0, 1) * 0.10
    base = np.array((0.880, 0.790, 0.620))
    rgb = base * (1 + tone)[..., None] * (1 - fox[..., None] * np.array((0.20, 0.32, 0.46)))
    return Image.fromarray((np.clip(rgb, 0, 1) * 255).astype(np.uint8))


# ------------------------------------------------------------------ output

LUA = '''-- ArtAtlas.lua: GENERATED by tools/uiart.py. Where each piece of the Codex's own art sits.
-- media/kit-<theme>.tga is %d px square at %d px a unit. ns.artAtlas[piece] = { x, y, w, h (atlas px),
-- left, right, top, bottom (nine-slice margins in units, 0 = drawn whole), out (units it reaches past
-- the box it frames), hollow (nothing in its middle) }.
local _, ns = ...
ns.artAtlas = {
%s
}
ns.artAtlasSize, ns.artAtlasScale = %d, %d
'''


def build(sheet_out=None, media=MEDIA, lua_out=os.path.join(ROOT, "ArtAtlas.lua")):
    at = meta = None
    sheets = []
    for theme, t in THEMES.items():
        images, info = {}, {}
        for name, fn in PIECES:
            im, m, out = fn(t)
            images[name] = im
            info[name] = (m if isinstance(m, tuple) else (m,) * 4, out)
        at, meta = pack(images), info
        sheet = Image.new("RGBA", (SIZE, SIZE))
        for name, im in images.items():
            extrude(sheet, im, *at[name])
        sheet.save(os.path.join(media, "kit-%s.tga" % theme))
        sheets.append(sheet)
        sizes = {n: im.size for n, im in images.items()}
        hollow = {n for n, im in images.items() if im.getpixel((im.width // 2, im.height // 2))[3] == 0}
    hide().save(os.path.join(media, "hide.tga"))
    vellum().save(os.path.join(media, "vellum.tga"))
    rows = []
    for name, _ in PIECES:
        (l, r, tp, b), out = meta[name]
        rows.append("  %s = { %d, %d, %d, %d, %g, %g, %g, %g, %g%s }," % ((name,) + at[name] + sizes[name] + (l, r, tp, b, out) + (", true" if name in hollow else "",)))
    with open(lua_out, "w", encoding="utf-8", newline="\n") as f:
        f.write(LUA % (SIZE, PX, "\n".join(rows), SIZE, PX))
    if sheet_out:
        im = Image.new("RGB", (SIZE * 2, SIZE + 512), (70, 78, 74))
        for i, s in enumerate(sheets):
            im.paste(s, (i * SIZE, 0), s)
        im.paste(Image.open(os.path.join(media, "hide.tga")), (0, SIZE)); im.paste(Image.open(os.path.join(media, "vellum.tga")), (520, SIZE))
        im.save(sheet_out)


if __name__ == "__main__":
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--sheet")
    build(ap.parse_args().sheet)
