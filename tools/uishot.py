"""Draw the add-on's windows to PNG from the test client, to judge the look without the game.

    python tools/uishot.py OUT_DIR [NAME ...] [--theme codex] [--scale 1.5] [--icons DIR]

It runs the add-on in tests/wowmock.lua, records what each frame, texture and font string was told,
solves the anchors like the client does and paints the result with Pillow. The Codex's own files in
media/ are drawn as they are. Blizzard's files aren't on this machine: borders, red buttons and icons
are plain stand-ins (--icons: a folder of SVGs to stand in for spell icons), and the game's fonts are
the closest free ones. Use it for layout, colour, contrast and materials, never as proof of what
Blizzard's art looks like. Needs lupa, pillow and numpy.
"""
import argparse
import hashlib
import json
import math
import os
import re
import sys

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path.insert(0, os.path.join(ROOT, "tests"))
import run as harness  # noqa: E402

FONT_DIRS = ["/usr/share/fonts/truetype/dejavu", "/usr/share/fonts/truetype/liberation", "C:/Windows/Fonts"]
STAND_INS = {  # the game's font -> free ones that look or run about the same
    "frizqt__.ttf": ["LiberationSerif-Bold.ttf", "timesbd.ttf", "DejaVuSerif-Bold.ttf"],
    "morpheus.ttf": ["LiberationSerif-Italic.ttf", "timesi.ttf", "DejaVuSerif-Bold.ttf"],
    "arialn.ttf": ["LiberationSans-Regular.ttf", "arialn.ttf", "DejaVuSans.ttf"],
}
FONT_OVERRIDES = {}  # file name -> path, from --font

RECORDER = r"""
do
  local host = CreateFrame("Frame")
  local function classOf(o) return getmetatable(o).__index end
  local classes = {}
  for _, kind in ipairs({ "Frame", "Button", "ScrollFrame", "EditBox", "Slider", "CheckButton", "PlayerModel" }) do
    local ok, f = pcall(CreateFrame, kind, nil, host)
    if ok then classes[classOf(f)] = true end
  end
  local Tex, Fs = classOf(host:CreateTexture()), classOf(host:CreateFontString())
  local serial = 0
  local FONT = {}
  for name, size in pairs({ GameFontNormal = 12, GameFontNormalSmall = 10, GameFontNormalLarge = 16, GameFontNormalHuge = 20,
    GameFontHighlight = 12, GameFontHighlightSmall = 10, GameFontDisableSmall = 10, ChatFontNormal = 14 }) do FONT[name] = size end
  local GOLD = { 1, 0.82, 0, 1 }
  for class in pairs(classes) do
    local ct, cf, cl = class.CreateTexture, class.CreateFontString, class.CreateLine
    class.CreateTexture = function(self, name, layer, template, sub)
      local t = ct(self, name, layer, template, sub)
      serial = serial + 1
      t._serial, t._layer, t._sub = serial, layer or "ARTWORK", sub or 0
      return t
    end
    class.CreateLine = function(self, name, layer, template, sub)
      local t = cl(self, name, layer)
      t._layer, t._sub = layer or "ARTWORK", sub or 0
      return t
    end
    class.CreateFontString = function(self, name, layer, template)
      local t = cf(self, name, layer, template)
      serial = serial + 1
      t._serial, t._layer, t._sub = serial, layer or "ARTWORK", 0
      t._size = FONT[template] or 12
      if template and template:find("Normal") then t._base = GOLD end
      return t
    end
    class.SetBackdropColor = function(self, r, g, b, a) self._bdc = { r, g, b, a or 1 } end
    class.SetBackdropBorderColor = function(self, r, g, b, a) self._bdb = { r, g, b, a or 1 } end
  end
  local st, sd, sg, sct = Tex.SetTexture, Tex.SetDrawLayer, Tex.SetGradient, Tex.SetColorTexture
  Tex.SetTexture = function(self, path, h, v)
    self._tileX, self._tileY = h and h ~= "CLAMP", v and v ~= "CLAMP"
    self._path = nil
    local r = st(self, path)
    self._serialTex = path
    return r
  end
  Tex.SetHorizTile = function(self, on) self._tileX = on end
  Tex.SetVertTile = function(self, on) self._tileY = on end
  Tex.SetColorTexture = function(self, ...) self._path = nil; return sct(self, ...) end
  Tex.SetDrawLayer = function(self, layer, sub) sd(self, layer, sub); self._sub = sub or 0 end
  Tex.SetGradient = function(self, o, c1, c2) sg(self, o, c1, c2); self._gradient = { o, c1, c2 } end
  Tex.SetBlendMode = function(self, m) self._blend = m end
  Tex.SetMask = function(self, file) self._mask = file end
  Fs.SetDrawLayer = function(self, layer, sub) self._layer, self._sub = layer, sub or 0 end
  Fs.SetFont = function(self, path, size, flags) self._font, self._size, self._flags, self._fontStale = path, size, flags, false; return true end
  Fs.GetFont = function(self) return self._font or "Fonts\\FRIZQT__.TTF", self._size or 12, self._flags or "" end
  local so = Fs.SetFontObject
  Fs.SetFontObject = function(self, o)
    so(self, o)
    if type(o) == "string" then self._size = FONT[o] or self._size; self._base = o:find("Normal") and GOLD or nil end
  end
  Fs.SetJustifyH = function(self, j) self._jh = j end
  Fs.SetJustifyV = function(self, j) self._jv = j end
  Fs.SetSpacing = function(self, n) self._spacing = n end
  Fs.SetMaxLines = function(self, n) self._maxLines = n end
  Fs.SetShadowOffset = function(self, x, y) self._shadow = { x, y } end
  Fs.SetShadowColor = function(self, r, g, b, a) self._shadowColor = { r, g, b, a or 1 } end
  local function plainOf(t) return ((t or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", "WW")) end
  Fs.GetStringWidth = function(self)
    if (self._text or "") == "" then return 0 end
    local w = UISHOT.width(self._font or "", self._size or 12, plainOf(self._text))
    if self._w and self._w > 0 and self._wrap ~= false and w > self._w then return self._w end
    return w
  end
  Fs.GetUnboundedStringWidth = function(self) return UISHOT.width(self._font or "", self._size or 12, plainOf(self._text)) end
  Fs.GetStringHeight = function(self)
    if (self._text or "") == "" then return 0 end
    return UISHOT.height(self._font or "", self._size or 12, plainOf(self._text),
      self._wrap ~= false and self._w and self._w > 0 and self._w or 0, self._spacing or 0, self._maxLines or 0)
  end
end
"""

DUMP = r"""
return function(roots)
  local memo = {}
  local FX = { LEFT = 0, RIGHT = 1, CENTER = 0.5, TOP = 0.5, BOTTOM = 0.5, TOPLEFT = 0, BOTTOMLEFT = 0, TOPRIGHT = 1, BOTTOMRIGHT = 1 }
  local FY = { LEFT = 0.5, RIGHT = 0.5, CENTER = 0.5, TOP = 0, BOTTOM = 1, TOPLEFT = 0, BOTTOMLEFT = 1, TOPRIGHT = 0, BOTTOMRIGHT = 1 }
  local function scaleOf(f)
    local s = 1
    while f do s = s * ((f._isFrame and f._scale) or 1); f = f._parent end
    return s
  end
  local rect
  rect = function(r)
    if r == UIParent or r == WorldFrame then return 0, 0, UIParent._w, UIParent._h end
    local m = memo[r]
    if m == "busy" then return 0, 0, 0, 0 end
    if m then return m[1], m[2], m[3], m[4] end
    memo[r] = "busy"
    local s = scaleOf(r)
    local w, h = (r._w or 0) * s, (r._h or 0) * s
    if r._type == "FontString" then
      if w == 0 then w = r:GetStringWidth() * s end
      if h == 0 then h = r:GetStringHeight() * s end
    end
    local xs, ys = {}, {}
    local pts = r._points
    if #pts == 0 and r._parent and r._parent._child == r then
      local l, t = rect(r._parent)
      pts = {}
      xs[1], ys[1] = { 0, l }, { 0, t - (r._parent._scroll or 0) * s }
    elseif #pts == 0 and not r._isFrame and r._parent then
      pts = { { "TOPLEFT", r._parent, "TOPLEFT", 0, 0 }, { "BOTTOMRIGHT", r._parent, "BOTTOMRIGHT", 0, 0 } }
      if r._isLine then memo[r] = { 0, 0, 0, 0 }; return 0, 0, 0, 0 end
    end
    for _, p in ipairs(pts) do
      local l, t, rr, b = rect(p[2] or UIParent)
      xs[#xs + 1] = { FX[p[1]], l + (rr - l) * FX[p[3]] + p[4] * s }
      ys[#ys + 1] = { FY[p[1]], t + (b - t) * FY[p[3]] - p[5] * s }
    end
    local function solve(list, size, center)
      if #list == 0 then return 0, size end
      local lo, hi, mid
      for _, e in ipairs(list) do
        if e[1] == 0 then lo = lo or e[2] elseif e[1] == 1 then hi = hi or e[2] else mid = mid or e[2] end
      end
      if lo and hi then return lo, hi end
      if lo then return lo, lo + size end
      if hi then return hi - size, hi end
      return mid - size / 2, mid + size / 2
    end
    local l, rr = solve(xs, w)
    local t, b = solve(ys, h)
    memo[r] = { l, t, rr, b }
    return l, t, rr, b
  end
  local out = {}
  local function num(v) return string.format("%.3f", tonumber(v) or 0) end
  local function str(s) return '"' .. tostring(s):gsub('[%c"\\]', function(c) return string.format("\\u%04x", c:byte()) end) .. '"' end
  local function list(t)
    if not t then return "null" end
    local o = {}
    for i = 1, #t do o[i] = num(t[i]) end
    return "[" .. table.concat(o, ",") .. "]"
  end
  local STRATA = { BACKGROUND = 1, LOW = 2, MEDIUM = 3, HIGH = 4, DIALOG = 5, FULLSCREEN = 6, FULLSCREEN_DIALOG = 7, TOOLTIP = 8 }
  local LAYER = { BACKGROUND = 1, BORDER = 2, ARTWORK = 3, OVERLAY = 4, HIGHLIGHT = 5 }
  local function strataOf(f) while f do if f._strata then return STRATA[f._strata] or 3 end; f = f._parent end return 3 end
  local function walk(f, alpha, clip)
    if not f._shown then return end
    alpha = alpha * (f._alpha or 1)
    local l, t, r, b = rect(f)
    local s = scaleOf(f)
    local key = string.format("%d,%d,%d", strataOf(f), f:GetFrameLevel(), f._idx or 0)
    local function emit(kind, region, layer, sub, serial, body)
      local rl, rt, rr, rb = rect(region)
      out[#out + 1] = "{" .. table.concat({ '"k":' .. str(kind), '"o":[' .. key .. "," .. layer .. "," .. sub .. "," .. serial .. "]",
        '"r":' .. list({ rl, rt, rr, rb }), '"a":' .. num(alpha * (region == f and 1 or region._alpha or 1)), '"s":' .. num(s), '"clip":' .. list(clip) }, ",") .. body .. "}"
    end
    if f._backdrop then
      emit("backdrop", f, 1, -9, 0, ',"edge":' .. str(f._backdrop.edgeFile) .. ',"bc":' .. list(f._bdc) .. ',"ec":' .. list(f._bdb))
    end
    if f._fs and (f._text or "") ~= "" then -- a panel button's own text
      emit("text", f, 4.5, 0, 0, ',"t":' .. str(f._text) .. ',"font":"","size":12,"c":' .. list(f._fs._color or { 1, 0.82, 0, 1 })
        .. ',"jh":"CENTER","jv":"MIDDLE","wrap":false,"sp":0,"lines":0,"sh":[1,-1],"fl":""')
    end
    if (f._type == "EditBox") and (f._text or "") ~= "" then
      emit("text", f, 4.5, 0, 0, ',"t":' .. str(f._text) .. ',"font":"","size":12,"c":[1,1,1,1],"jh":"LEFT","jv":"MIDDLE","wrap":false,"sp":0,"lines":0,"sh":null,"fl":""')
    end
    if f._type == "PlayerModel" then emit("model", f, 1, 0, 0, "") end
    for i, g in ipairs(f._regions) do
      if g._shown and (g._alpha or 1) > 0 and LAYER[g._layer] ~= 5 then
        local layer, sub, serial = LAYER[g._layer] or 3, g._sub or 0, g._serial or i
        if g._type == "FontString" then
          if (g._text or "") ~= "" then
            emit("text", g, layer + 0.5, sub, serial, ',"t":' .. str(g._text) .. ',"font":' .. str(g._font or "") .. ',"size":' .. num(g._size or 12)
              .. ',"c":' .. list(g._color or g._base or { 1, 1, 1, 1 }) .. ',"jh":' .. str(g._jh or "CENTER") .. ',"jv":' .. str(g._jv or "MIDDLE")
              .. ',"wrap":' .. ((g._wrap ~= false and g._w and g._w > 0) and "true" or "false") .. ',"sp":' .. num(g._spacing or 0)
              .. ',"cut":' .. ((g._wrap == false and g._w and g._w > 0) and "true" or "false")
              .. ',"lines":' .. num(g._maxLines or 0) .. ',"sh":' .. list(g._shadow) .. ',"fl":' .. str(g._flags or ""))
          end
        elseif g._isLine then
          if g._start and g._finish then
            local function pt(p) local a, c, d, e = rect(p[2] or f); return a + (d - a) * FX[p[1]] + p[3] * s, c + (e - c) * FY[p[1]] - p[4] * s end
            local x1, y1 = pt(g._start); local x2, y2 = pt(g._finish)
            emit("line", g, layer, sub, serial, ',"p":' .. list({ x1, y1, x2, y2 }) .. ',"th":' .. num((g._thick or 1) * s) .. ',"c":' .. list(g._color) .. ',"v":' .. list(g._vertex))
          end
        elseif g._tex then
          local gr = g._gradient and g._grad and not (g._tex == "color" and false) and g._gradient or nil
          local c = g._coords
          emit("tex", g, layer, sub, serial, ',"path":' .. (g._path and str(g._path) or g._atlas and str("atlas:" .. g._atlas) or "null")
            .. ',"c":' .. (g._tex == "color" and list(g._color) or "null") .. ',"v":' .. list(g._vertex)
            .. ',"tc":' .. list(c) .. ',"tx":' .. tostring(g._tileX and true or false) .. ',"ty":' .. tostring(g._tileY and true or false)
            .. ',"rot":' .. num(g._rot or 0) .. ',"ds":' .. tostring(g._desat and true or false) .. ',"add":' .. tostring(g._blend == "ADD")
            .. ',"mask":' .. tostring((g._mask or g._masked) and true or false)
            .. (gr and (',"g":[' .. str(gr[1]) .. "," .. list({ gr[2].r, gr[2].g, gr[2].b, gr[2].a or 1 }) .. "," .. list({ gr[3].r, gr[3].g, gr[3].b, gr[3].a or 1 }) .. "]") or ""))
        end
      end
    end
    local inner = clip
    if f._type == "ScrollFrame" or f._clips then
      inner = { l, t, r, b }
      if clip then inner = { math.max(l, clip[1]), math.max(t, clip[2]), math.min(r, clip[3]), math.min(b, clip[4]) } end
    end
    for _, c in ipairs(f._children) do walk(c, alpha, inner) end
  end
  for _, r in ipairs(roots) do walk(r, 1, nil) end
  return "[" .. table.concat(out, ",\n") .. "]"
end
"""


# ---------------------------------------------------------------- fonts

_fonts = {}


def font_path(name):
    base = name.replace("\\", "/").rsplit("/", 1)[-1].lower() or "frizqt__.ttf"
    if base in FONT_OVERRIDES:
        return FONT_OVERRIDES[base]
    if "levelingcodex" in name.lower():
        p = os.path.join(ROOT, "media", name.replace("\\", "/").split("/media/", 1)[-1])
        if os.path.exists(p):
            return p
    if base not in STAND_INS and "frizqt__.ttf" in FONT_OVERRIDES:  # a font object the mock doesn't name
        return FONT_OVERRIDES["frizqt__.ttf"]
    for cand in STAND_INS.get(base, STAND_INS["frizqt__.ttf"]):
        for d in FONT_DIRS:
            p = os.path.join(d, cand)
            if os.path.exists(p):
                return p
    return None


def font(name, px):
    key = (name, round(px * 4))
    if key not in _fonts:
        p = font_path(name)
        _fonts[key] = ImageFont.truetype(p, max(1, px)) if p else ImageFont.load_default()
    return _fonts[key]


def u(b):
    return b.decode("utf-8", "replace") if isinstance(b, bytes) else b


def wrap(text, f, width):
    out = []
    for para in text.split("\n"):
        line = ""
        for word in para.split(" "):
            trial = word if line == "" else line + " " + word
            if line and f.getlength(trial) > width:
                out.append(line)
                line = word
            else:
                line = trial
        out.append(line)
    return out


def text_width(name, size, text):
    f = font(u(name), size * 4)
    return max(f.getlength(t) for t in u(text).split("\n")) / 4


def text_height(name, size, text, width, spacing, max_lines):
    f = font(u(name), size * 4)
    n = len(wrap(u(text), f, width * 4 + 1)) if width else u(text).count("\n") + 1
    if max_lines:
        n = min(n, int(max_lines))
    return n * size + (n - 1) * spacing


# ---------------------------------------------------------------- painting

class Painter:
    def __init__(self, box, scale, icons=None, backdrop=(46, 58, 44)):
        self.x0, self.y0, x1, y1 = box
        self.k = scale
        self.w, self.h = int((x1 - self.x0) * scale), int((y1 - self.y0) * scale)
        self.im = Image.new("RGBA", (self.w, self.h), backdrop + (255,))
        self.files = {}
        self.icons = icons or []
        self.iconcache = {}

    def load(self, path):
        if path in self.files:
            return self.files[path]
        im = None
        m = re.search(r"levelingcodex[^\\/]*[\\/]+media[\\/]+(.+)$", path, re.I)
        if m:
            for ext in ("", ".tga", ".png"):
                p = os.path.join(ROOT, "media", m[1].replace("\\", "/") + ext)
                if os.path.exists(p):
                    im = Image.open(p).convert("RGBA")
                    break
        self.files[path] = im
        return im

    def stand_in(self, path):
        """A plain picture for a Blizzard file: an icon, a map tile, a glyph."""
        if path in self.iconcache:
            return self.iconcache[path]
        low = path.lower()
        name = re.split(r"[\\/]", low)[-1]
        seed = int(hashlib.md5(name.encode()).hexdigest(), 16)
        im = None
        if "tempportraitalphamask" in low:
            im = Image.new("RGBA", (128, 128), (255, 255, 255, 0))
            ImageDraw.Draw(im).ellipse((1, 1, 126, 126), fill=(255, 255, 255, 255))
        elif "white8x8" in low:
            im = Image.new("RGBA", (8, 8), (255, 255, 255, 255))
        elif "statusbar" in low:
            y = np.linspace(-1, 1, 64)
            v = np.clip(235 - 90 * np.abs(y) ** 1.5, 0, 255).astype(np.uint8)
            im = Image.fromarray(np.dstack([np.tile(v[:, None], (1, 64))] * 3)).convert("RGBA")
        elif "ui-panel-button" in low:
            y = np.linspace(0, 1, 32)[:, None, None]
            a = (np.array([150, 22, 14]) * (1 - y) + np.array([74, 8, 6]) * y).repeat(8, axis=1).astype(np.uint8)
            im = Image.fromarray(a).convert("RGBA")
            ImageDraw.Draw(im).line([(0, 0), (7, 0)], fill=(150, 130, 110, 255)); ImageDraw.Draw(im).line([(0, 31), (7, 31)], fill=(20, 10, 8, 255))
        elif "dialogbox-header" in low:
            im = Image.new("RGBA", (256, 64)); ImageDraw.Draw(im).rounded_rectangle((60, 4, 196, 38), 6, fill=(92, 88, 82, 255), outline=(170, 150, 100, 255), width=3)
        elif "classes-circles" in low:
            im = Image.new("RGBA", (1024, 1024))
            yy, xx = np.mgrid[0:256, 0:256] / 255.0
            d = np.clip(np.hypot(xx - 0.4, yy - 0.3), 0, 1)[..., None]
            one = Image.fromarray((np.array([150, 116, 84]) * (1 - d) + np.array([30, 26, 30]) * d).astype(np.uint8)).convert("RGBA")
            for i in self.icons[-1:]:
                g = Image.open(next((p for p in self.icons if "helm" in p or "shield" in p), i)).convert("RGBA").resize((160, 160), Image.LANCZOS)
                hi = Image.new("RGBA", g.size, (240, 226, 196, 255)); hi.putalpha(g.getchannel("A")); one.alpha_composite(hi, (48, 48))
            m = Image.new("L", (256, 256)); ImageDraw.Draw(m).ellipse((4, 4, 251, 251), fill=255); one.putalpha(m)
            for i in range(16):
                im.paste(one, (i % 4 * 256, i // 4 * 256))
        elif "icons" in low or "icon" in name or "atlas:" in low or "button" in low or "cursor" in low or "gossip" in low or "raidtarget" in low or "classes" in low:
            hue = (seed % 360) / 360
            import colorsys
            c0 = [int(255 * v) for v in colorsys.hsv_to_rgb(hue, 0.55, 0.62)]
            c1 = [int(255 * v) for v in colorsys.hsv_to_rgb((hue + 0.07) % 1, 0.75, 0.2)]
            yy, xx = np.mgrid[0:64, 0:64] / 63.0
            d = np.clip(np.hypot(xx - 0.35, yy - 0.3), 0, 1)[..., None]
            a = (np.array(c0) * (1 - d) + np.array(c1) * d).astype(np.uint8)
            im = Image.fromarray(a).convert("RGBA")
            if self.icons:
                g = Image.open(self.icons[seed % len(self.icons)]).convert("RGBA").resize((50, 50), Image.LANCZOS)
                sh = Image.new("RGBA", (50, 50), (0, 0, 0, 160)); sh.putalpha(g.getchannel("A").point(lambda v: v * 6 // 10))
                im.alpha_composite(sh, (8, 9))
                hi = Image.new("RGBA", (50, 50), (244, 232, 205, 255)); hi.putalpha(g.getchannel("A"))
                im.alpha_composite(hi, (7, 7))
            else:
                ImageDraw.Draw(im).ellipse((18, 18, 46, 46), outline=(240, 230, 200, 255), width=4)
        elif "worldmap" in low:
            rng = np.random.default_rng(seed % 2**32)
            n = Image.fromarray(rng.integers(0, 255, (9, 9), dtype=np.uint8)).resize((256, 256), Image.BICUBIC)
            a = np.asarray(n)[..., None] / 255.0
            im = Image.fromarray((np.array([188, 160, 108]) * a + np.array([116, 122, 76]) * (1 - a)).astype(np.uint8)).convert("RGBA")
        elif "questbg" in low or "parchment" in low:
            im = Image.new("RGBA", (64, 64), (214, 190, 146, 255))
        self.iconcache[path] = im
        return im

    def paste(self, src, x, y, clip, alpha=1.0, add=False):
        """src (RGBA) at pixel x, y, inside the clip rectangle."""
        x, y = int(round(x)), int(round(y))
        l, t, r, b = max(0, x), max(0, y), min(self.w, x + src.width), min(self.h, y + src.height)
        if clip:
            l, t = max(l, int(round((clip[0] - self.x0) * self.k))), max(t, int(round((clip[1] - self.y0) * self.k)))
            r, b = min(r, int(round((clip[2] - self.x0) * self.k))), min(b, int(round((clip[3] - self.y0) * self.k)))
        if r <= l or b <= t:
            return
        src = src.crop((l - x, t - y, r - x, b - y))
        if alpha < 0.999:
            src.putalpha(src.getchannel("A").point(lambda v: int(v * alpha)))
        if add:
            base = self.im.crop((l, t, r, b)).convert("RGB")
            a = src.getchannel("A")
            lit = ImageChops.multiply(src.convert("RGB"), Image.merge("RGB", (a, a, a)))
            self.im.paste(ImageChops.add(base, lit), (l, t))
        else:
            self.im.alpha_composite(src, (l, t))

    def rect(self, e):
        l, t, r, b = e["r"]
        return (l - self.x0) * self.k, (t - self.y0) * self.k, (r - self.x0) * self.k, (b - self.y0) * self.k

    def tint(self, im, c):
        if not c or all(abs(v - 1) < 0.004 for v in c[:4]):
            return im
        r, g, b, a = im.split()
        f = [max(0, v) for v in c] + [1] * (4 - len(c))
        return Image.merge("RGBA", (r.point(lambda v: min(255, int(v * f[0]))), g.point(lambda v: min(255, int(v * f[1]))),
                                    b.point(lambda v: min(255, int(v * f[2]))), a.point(lambda v: min(255, int(v * f[3])))))

    def gradient(self, g, w, h):
        orient, a, b = g
        n = h if orient == "VERTICAL" else w
        t = np.linspace(0, 1, max(1, n))[:, None]
        if orient == "VERTICAL":
            t = t[::-1]  # the first colour is at the bottom
        ramp = np.clip((np.array(a) * (1 - t) + np.array(b) * t) * 255, 0, 255).astype(np.uint8)
        arr = np.repeat(ramp[:, None, :], w, axis=1) if orient == "VERTICAL" else np.repeat(ramp[None, :, :], h, axis=0)
        return Image.fromarray(arr, "RGBA")

    def tex(self, e):
        l, t, r, b = self.rect(e)
        w, h = int(round(r) - round(l)), int(round(b) - round(t))
        thin = e["r"][2] - e["r"][0] > 0 and e["r"][3] - e["r"][1] > 0
        if thin:
            w, h = max(1, w), max(1, h)
        if w <= 0 or h <= 0:
            return
        if e["c"]:
            if e.get("g"):
                im = self.gradient(e["g"], w, h)
                im = self.tint(im, e["c"])
            else:
                c = e["c"]
                v = e["v"] or [1, 1, 1, 1]
                im = Image.new("RGBA", (w, h), tuple(min(255, int(255 * c[i] * v[i])) for i in range(4)))
        else:
            path = e["path"] or ""
            src = self.load(path) or self.stand_in(path)
            if src is None:
                self.unknown = getattr(self, "unknown", set()); self.unknown.add(path)
                return
            tc = e["tc"] or [0, 1, 0, 1]
            if len(tc) == 8:
                ulx, uly, llx, lly, urx, ury, lrx, lry = tc
                q = [ulx * src.width, uly * src.height, llx * src.width, lly * src.height, lrx * src.width, lry * src.height, urx * src.width, ury * src.height]
                im = src.transform((w, h), Image.QUAD, q, Image.BILINEAR)
            else:
                x0, x1, y0, y1 = tc[0] * src.width, tc[1] * src.width, tc[2] * src.height, tc[3] * src.height
                flipx, flipy = x1 < x0, y1 < y0
                x0, x1, y0, y1 = min(x0, x1), max(x0, x1), min(y0, y1), max(y0, y1)
                if x1 - x0 < 0.01 or y1 - y0 < 0.01:
                    return
                if e["tx"] or e["ty"] or x1 > src.width + 0.5 or y1 > src.height + 0.5:
                    if (e["tx"] or e["ty"]) and not e["tc"]:  # SetHorizTile: one texel a unit
                        x1, y1 = w / self.k, h / self.k
                    cw, ch = int(math.ceil(x1 - x0)), int(math.ceil(y1 - y0))
                    big = Image.new("RGBA", (max(1, cw), max(1, ch)))
                    for yy in range(-int(y0) % src.height - src.height, ch, src.height):
                        for xx in range(-int(x0) % src.width - src.width, cw, src.width):
                            big.paste(src, (xx, yy))
                    im = big.resize((w, h), Image.BILINEAR if w > cw else Image.LANCZOS)
                else:
                    down = (x1 - x0) > w * 1.3
                    im = src.resize((w, h), Image.LANCZOS if down else Image.BILINEAR, box=(x0, y0, x1, y1))
                if flipx:
                    im = im.transpose(Image.FLIP_LEFT_RIGHT)
                if flipy:
                    im = im.transpose(Image.FLIP_TOP_BOTTOM)
            if e["ds"]:
                a = im.getchannel("A")
                im = im.convert("L").convert("RGBA"); im.putalpha(a)
            if e.get("g"):
                im = ImageChops.multiply(im, self.gradient(e["g"], w, h))
            else:
                im = self.tint(im, e["v"])
            if e["mask"]:
                m = Image.new("L", (w, h), 0); ImageDraw.Draw(m).ellipse((0, 0, w - 1, h - 1), fill=255)
                im.putalpha(ImageChops.multiply(im.getchannel("A"), m))
        if abs(e["rot"]) > 0.001:
            big = Image.new("RGBA", (w, h)); big.paste(im)
            im = im.rotate(math.degrees(e["rot"]), Image.BICUBIC, expand=True)
            l, t = (l + r) / 2 - im.width / 2, (t + b) / 2 - im.height / 2
        self.paste(im, l, t, e["clip"], e["a"], e["add"])

    def backdrop(self, e):
        l, t, r, b = self.rect(e)
        w, h = int(r - l), int(b - t)
        if w < 4 or h < 4:
            return
        k = self.k
        im = Image.new("RGBA", (w, h))
        d = ImageDraw.Draw(im)
        if "dialogbox-border" in e["edge"].lower():
            d.rectangle((8 * k, 8 * k, w - 8 * k, h - 8 * k), fill=(20, 20, 24, 215))
            for i, c in enumerate([(30, 28, 26), (92, 88, 82), (150, 145, 134), (118, 112, 102), (70, 66, 60), (28, 26, 24)]):
                o = 5 * k + i * 1.2 * k
                d.rounded_rectangle((o, o, w - 1 - o, h - 1 - o), radius=6 * k, outline=c + (255,), width=max(1, int(1.6 * k)))
        else:
            bc = e["bc"] or [0.04, 0.04, 0.06, 0.92]
            ec = e["ec"] or [0.75, 0.75, 0.75, 1]
            d.rounded_rectangle((3 * k, 3 * k, w - 1 - 3 * k, h - 1 - 3 * k), radius=4 * k, fill=tuple(int(255 * v) for v in bc))
            d.rounded_rectangle((2 * k, 2 * k, w - 1 - 2 * k, h - 1 - 2 * k), radius=5 * k, outline=tuple(int(255 * v) for v in ec), width=max(1, int(1.6 * k)))
        self.paste(im, l, t, e["clip"], e["a"])

    def line(self, e):
        x1, y1, x2, y2 = e["p"]
        k = self.k
        pad = e["th"] * k + 2
        x1, y1, x2, y2 = (x1 - self.x0) * k, (y1 - self.y0) * k, (x2 - self.x0) * k, (y2 - self.y0) * k
        l, t = min(x1, x2) - pad, min(y1, y2) - pad
        w, h = int(abs(x1 - x2) + 2 * pad) + 1, int(abs(y1 - y2) + 2 * pad) + 1
        c = e["c"] or e["v"] or [1, 1, 1, 1]
        im = Image.new("RGBA", (w * 2, h * 2), tuple(int(255 * v) for v in c[:3]) + (0,))
        ImageDraw.Draw(im).line([(x1 - l) * 2, (y1 - t) * 2, (x2 - l) * 2, (y2 - t) * 2], fill=tuple(int(255 * v) for v in c), width=max(1, int(e["th"] * k * 2)))
        self.paste(im.resize((w, h), Image.BILINEAR), l, t, e["clip"], e["a"])

    def text(self, e):
        l, t, r, b = self.rect(e)
        px = e["size"] * e["s"] * self.k
        f = font(e["font"], px)
        runs_src = re.sub(r"\|T.*?\|t", "\u25cf", e["t"])
        plain = re.sub(r"\|c[0-9a-fA-F]{8}|\|r", "", runs_src)
        lines = wrap(plain, f, r - l + 1.5) if e["wrap"] else plain.split("\n")
        if e.get("cut") and len(lines) == 1 and f.getlength(plain) > r - l + 1.5:  # one line, cut like the client's
            n = len(plain)
            while n and f.getlength(plain[:n].rstrip() + "...") > r - l:
                n -= 1
            lines = [plain[:n].rstrip() + "..."]
        if e["lines"]:
            lines = lines[:int(e["lines"])]
        # colour of each character, from the escape codes
        colors, cur, i = [], None, 0
        while i < len(runs_src):
            m = re.match(r"\|c([0-9a-fA-F]{8})", runs_src[i:])
            if m:
                cur = tuple(int(m[1][j:j + 2], 16) for j in (2, 4, 6)); i += 10; continue
            if runs_src.startswith("|r", i):
                cur = None; i += 2; continue
            colors.append(cur); i += 1
        base = tuple(min(255, max(0, int(255 * v))) for v in e["c"][:3])
        alpha = e["a"] * (e["c"][3] if len(e["c"]) > 3 else 1)
        step = px + e["sp"] * e["s"] * self.k
        total = step * len(lines) - e["sp"] * e["s"] * self.k
        y = t if e["jv"] == "TOP" or total > b - t + 2 else (b - total if e["jv"] == "BOTTOM" else (t + b - total) / 2)
        asc, desc = f.getmetrics()
        dy = (px - (asc + desc)) / 2
        pos = 0
        w = max([f.getlength(s) for s in lines] + [1])
        im = Image.new("RGBA", (int(w) + 8, int(total + px) + 8))
        d = ImageDraw.Draw(im)
        ox = l
        if e["jh"] == "RIGHT":
            ox = r - w
        elif e["jh"] == "CENTER":
            ox = (l + r) / 2 - w / 2
        for n, s in enumerate(lines):
            lw = f.getlength(s)
            x = 3 + (w - lw if e["jh"] == "RIGHT" else (w - lw) / 2 if e["jh"] == "CENTER" else 0)
            yy = 3 + n * step + dy
            sh = e["sh"]
            if sh and (sh[0] or sh[1]):
                d.text((x + sh[0] * self.k, yy - sh[1] * self.k), s, font=f, fill=(0, 0, 0, 255))
            if "OUTLINE" in e["fl"]:
                d.text((x, yy), s, font=f, fill=(0, 0, 0, 255), stroke_width=max(1, int(self.k)), stroke_fill=(0, 0, 0, 255))
            while pos < len(plain) and plain[pos] in " \n" and s[:1] != plain[pos]:
                pos += 1
            j = 0
            while j < len(s):
                c = colors[pos + j] if pos + j < len(colors) else None
                j2 = j
                while j2 < len(s) and (colors[pos + j2] if pos + j2 < len(colors) else None) == c:
                    j2 += 1
                d.text((x + f.getlength(s[:j]), yy), s[j:j2], font=f, fill=(c or base) + (255,))
                j = j2
            pos += len(s)
        self.paste(im, ox - 3, y - 3, e["clip"], alpha)

    def model(self, e):
        l, t, r, b = self.rect(e)
        im = Image.new("RGBA", (max(1, int(r - l)), max(1, int(b - t))), (24, 30, 34, 255))
        d = ImageDraw.Draw(im)
        w, h = im.size
        d.ellipse((w * .32, h * .16, w * .68, h * .58), fill=(150, 118, 92, 255))
        d.ellipse((w * .1, h * .6, w * .9, h * 1.4), fill=(86, 72, 60, 255))
        self.paste(im, l, t, e["clip"], e["a"])

    def draw(self, entries):
        for e in sorted(entries, key=lambda e: e["o"]):
            if e["r"][2] < self.x0 or e["r"][3] < self.y0:
                if e["k"] != "line":
                    continue
            getattr(self, e["k"])(e)


# ---------------------------------------------------------------- the pictures

HELPERS = r"""
SHOT = {}
local function labelOf(b) return b.codexLabel or (b.label and b.label._text) or b._text end
function SHOT.click(text, root)
  for _, b in ipairs(MOCK.buttons(root or LevelingCodexFrame)) do
    if labelOf(b) == text then b:Click(); return true end
  end
  return false
end
function SHOT.find(pattern, root)
  for _, b in ipairs(MOCK.buttons(root or LevelingCodexFrame)) do
    local l = labelOf(b)
    if l and tostring(l):find(pattern) then b:Click(); return true end
  end
  return false
end
function SHOT.tab(key)
  MOCK.ns.openTab(key)
  if not LevelingCodexFrame:IsShown() then LevelingCodexFrame:Show() end
  MOCK.ns.refresh()
  MOCK.advance(0.5) -- the page has faded in
end
function SHOT.close() if LevelingCodexFrame then LevelingCodexFrame:Hide() end end
function SHOT.auction(name)
  if not (AuctionHouseFrame and AuctionHouseFrame:IsShown()) then SHOT.close(); SHOT.bags() end
  SHOT.click(name, LevelingCodexAHTabStrip); MOCK.advance(1)
end
"""


SEED = r"""
MOCK.level, MOCK.xp, MOCK.xpMax, MOCK.rested, MOCK.money = 24, 9800, 21000, 4200, 184532
MOCK.mapInfo = MOCK.mapInfo or {}
for id, name in pairs({ [1429] = "Elwynn Forest", [1436] = "Westfall", [1433] = "Redridge Mountains", [1431] = "Duskwood", [1437] = "Wetlands", [1432] = "Loch Modan" }) do
  MOCK.mapInfo[id] = { name = name, mapType = 3, parentMapID = 1415 }
end
MOCK.mapInfo[1415] = { name = "Eastern Kingdoms", mapType = 2 }
MOCK.questMap, MOCK.questX, MOCK.questY = 1431, 74, 46
if C_Map then
  C_Map.GetMapArtLayers = function() return { { layerWidth = 1002, layerHeight = 668, tileWidth = 256, tileHeight = 256 } } end
  C_Map.GetMapArtLayerTextures = function(map)
    local t = {}
    for i = 1, 12 do t[i] = "Interface\\WorldMap\\Zone" .. map .. "\\Tile" .. i end
    return t
  end
end
"""

JOURNAL = r"""
local J = MOCK.ns.journey
local j = LevelingCodexCharDB and LevelingCodexCharDB.journey
if not (J and j) then return end
local now = time()
local n = 0
local lands = { { 1429, 1, 9 }, { 1436, 10, 16 }, { 1433, 17, 20 }, { 1431, 21, 24 } }
local function landAt(l) for _, z in ipairs(lands) do if l <= z[3] then return z[1] end end return 1431 end
local function rnd(k) return (math.sin(k * 12.9898) * 43758.5453) % 1 end
j.events, j.order, j.zones, j.trail, j.started = {}, {}, {}, {}, now - 21 * 86400
local texts = {
  quest = { "Brought the wolves of the wood to heel, and slept easier for it.", "Carried a sealed letter through the rain to the watch captain.",
    "Drove the kobolds out of the mine, one candle at a time.", "Gathered what the farmers had lost, basket by basket." },
  boss = { "Edwin VanCleef fell on his own deck, and the brotherhood with him." }, rare = { "Tracked down Lupos, the shadowed one, by the river road." },
  death = { "Fell to Stitches on the road to Darkshire." }, close = { "Walked away from Mor'Ladim with a breath to spare." },
  pal = { "Met Annika on the road, and the road was shorter for it." }, camp = { "Sat a while by the fire at Raven Hill." },
  flight = { "Took wing from Sentinel Hill for the first time." }, dungeon = { "Went down into the Deadmines with four friends." },
}
for l = 1, 24 do
  local m = landAt(l)
  local base = now - (24 - l) * 80000 - 40000
  local function put(k, i, s, d, extra)
    n = n + 1
    local e = { t = base + i * 1500, k = k, l = l, m = m, x = 20 + 60 * rnd(n), y = 22 + 56 * rnd(n + 77), s = s, d = d }
    for a, b in pairs(extra or {}) do e[a] = b end
    j.events[#j.events + 1] = e
  end
  if not j.zones[m] then
    j.zones[m] = { name = MOCK.mapInfo[m].name, first = base, level = l }; j.order[#j.order + 1] = m
    put("zone", 0, "Set foot in " .. MOCK.mapInfo[m].name .. " for the first time.")
  end
  if l > 1 then put("level", 1, J.levelLine and J.levelLine(l, MOCK.mapInfo[m].name) or ("Reached level " .. l .. "."), "Level " .. l) end
  for i = 1, 3 + l % 3 do local t = texts.quest; put("quest", 2 + i, t[(l + i) % #t + 1], "Quest: The Night Watch", { q = 56 + i }) end
  for _, k in ipairs({ "boss", "rare", "death", "close", "pal", "camp", "flight", "dungeon" }) do
    if rnd(l * 31 + #k * 7) > 0.62 then put(k, 9, texts[k][1], nil, (k == "boss" and { who = "Edwin VanCleef" }) or (k == "pal" and { who = "Annika" }) or (k == "death" and { who = "Stitches" }) or nil) end
  end
  local runs = j.trail[m] or {}; j.trail[m] = runs
  local x, y, p = 15 + 60 * rnd(l), 20 + 55 * rnd(l + 9), {}
  for i = 1, 60 do
    x = math.max(6, math.min(94, x + 3 * math.cos(i / 6 + l) + rnd(i * l) - 0.5)); y = math.max(8, math.min(92, y + 3 * math.sin(i / 5 + l * 2) + rnd(i + l) - 0.5))
    p[#p + 1] = string.format("%03d%03d", x * 10, y * 10)
  end
  runs[#runs + 1] = { l = l, p = table.concat(p) }
  j.points = (j.points or 0) + 60
end
j.walked, j.deaths = 96000, 7
j.trials = { run = 143, best = 261, stand = 6, giant = 5, giantName = "Mor'Ladim", stride = 5, sitting = 17000, walk = 380, returns = 3, books = 7 }
j.shores = { [0] = now - 40 * 86400, [1] = now - 9 * 86400, last = 0, n = 6 }
j.library = { ["The Old Hatreds"] = { t = now - 86400, l = 23, z = "Westfall" }, ["Ode to the Grey Coast"] = { t = now - 5 * 86400, l = 20, z = "Darkshore" },
  ["A Miner's Letter Home"] = { t = now - 9 * 86400, l = 18, z = "Loch Modan" }, ["On the Keeping of Bees"] = { t = now - 12 * 86400, l = 16, z = "Elwynn Forest" } }
if J.bestiary then
  local hist = J.add; J.add = function() end
  for name, n in pairs({ ["Defias Pillager"] = 74, ["Defias Trapper"] = 51, ["Defias Looter"] = 38, ["Defias Highwayman"] = 22, ["Venture Co. Laborer"] = 9, ["Young Wolf"] = 41,
    ["Coyote Packleader"] = 26, ["Goretusk Boar"] = 33, ["Murloc Coastrunner"] = 47, ["Murloc Tidehunter"] = 12, ["Kobold Vermin"] = 36, ["Kobold Tunneler"] = 21,
    ["Riverpaw Gnoll"] = 29, ["Skeletal Warrior"] = 44, ["Rotting Zombie"] = 18, ["Black Widow Hatchling"] = 23, ["Harvest Golem"] = 31, ["Fleshripper Vulture"] = 14,
    ["Black Bear Patriarch"] = 8, ["Splinter Fist Ogre"] = 6 }) do for _ = 1, n do J.bestiary.killed(name) end end
  J.add = hist
end
j.pals = { Annika = { seconds = 21600, class = "PRIEST", first = now - 12 * 86400, level = 24 }, Borin = { seconds = 9200, class = "HUNTER", first = now - 8 * 86400, level = 23 },
  Thessaly = { seconds = 5400, class = "MAGE", first = now - 5 * 86400, level = 25 }, Garrick = { seconds = 1900, class = "ROGUE", first = now - 2 * 86400, level = 22 } }
j.fellows = {}
for name, p in pairs(j.pals) do
  j.fellows[name] = { met = p.first, myLevel = 14, theirLevel = 13, metZone = "Westfall", metAt = 1436, last = now - 3600, lastZone = "Duskwood", lastLevel = p.level,
    zones = { Westfall = p.seconds / 2, Duskwood = p.seconds / 3 }, quests = 18, kills = 240, bosses = 5, dungeons = 2, runs = 2, wipes = 1, deaths = 3, levels = 4, rares = 1, close = 2, bgs = 0 }
end
-- worn gear, firsts, foes that won, a fellowship and the levels' snapshots, so no page is bare
j.gear, j.retired = {}, {}
for slot, it in pairs({ [1] = { "Cap of the Watch", 2, 22 }, [5] = { "Defias Leather Vest", 3, 23 }, [7] = { "Leggings of the Fang", 3, 23 },
    [8] = { "Boots of the Road", 2, 20 }, [10] = { "Miner's Gloves", 1, 17 }, [15] = { "Cloak of Raven Hill", 2, 24 }, [16] = { "Cruel Barb", 3, 24 } }) do
  j.gear[slot] = { name = it[1], q = it[2], il = it[3], t = now - (24 - slot) * 40000, l = 24 - slot % 6, src = { k = "boss", w = "Edwin VanCleef" }, k0 = 400 }
end
j.retired[1] = { slot = 16, name = "Militia Shortsword", q = 1, il = 9, t = now - 18 * 86400, l = 5, off = now - 9 * 86400, offL = 14, by = "Cruel Barb", kills = 611 }
j.firsts = { bag = { t = now - 20 * 86400, l = 2, n = "Kobold Mining Bag", iq = 1 }, green = { t = now - 15 * 86400, l = 9, n = "Cap of the Watch", iq = 2 },
  blue = { t = now - 6 * 86400, l = 18, n = "Cruel Barb", iq = 3 } }
j.fellowships = { ["Annika,Borin"] = { n = 3, secs = 14800, t = now - 11 * 86400, formed = now - 11 * 86400, last = now - 7200, quests = 31, bosses = 6, runs = 3, wipes = 1, deaths = 4,
  zones = { Westfall = 8200, Duskwood = 6100 }, fz = "Westfall", fl = 14, name = "The Raven Hill Lanterns" } }
j.snaps, j.snapFirst = {}, { t = now - 21 * 86400, l = 1, g = 0, il = 2, k = 0, q = 0, d = 0, yd = 0, lands = 1 }
for l = 2, 24 do j.snaps[l] = { t = now - (24 - l) * 80000, l = l, g = 40 * l * l, il = 2 + l * 0.9, k = 80 * l, q = 5 * l, d = math.floor(l / 4), yd = 4000 * l, lands = 1 + math.floor(l / 7) } end
local function goal(text, have, need) return { text = have .. "/" .. need .. " " .. text, numFulfilled = have, numRequired = need, finished = have >= need } end
MOCK.questLog = {
  { questID = 57, title = "The Night Watch", level = 24, objectives = { goal("Skeletal Warrior slain", 9, 15), goal("Skeletal Mage slain", 6, 6) } },
  { questID = 101, title = "The Totem of Infliction", level = 25, objectives = { goal("Ghoul Fang", 4, 10), goal("Skeleton Finger", 10, 10), goal("Vial of Spider Venom", 1, 5) } },
  { questID = 163, title = "Raven Hill", level = 20, isComplete = true, objectives = {} },
  { questID = 93, title = "Dusky Crab Cakes", level = 20, objectives = { goal("Gooey Spider Leg", 2, 6) } },
}
MOCK.event("QUEST_LOG_UPDATE")
MOCK.advance(1)
local st = LevelingCodexCharDB.stats
if st and st.levels then
  for l = 1, 24 do
    st.levels[l] = { seconds = 1500 + l * 420 * (0.7 + 0.6 * rnd(l + 3)), xp = 400 * l * (0.4 + l / 9), questXP = 230 * l * (0.4 + l / 9), killXP = 150 * l * (0.4 + l / 9), rested = 60 * l,
      quests = 4 + l % 4, kills = 30 + 5 * l, deaths = l % 7 == 0 and 1 or 0, goldIn = 90 * l * l, goldOut = 40 * l * l }
  end
  for id, k in pairs({ [1429] = 6, [1436] = 9, [1433] = 5, [1431] = 7 }) do
    st.zones[id] = { name = MOCK.mapInfo[id].name, seconds = 5200 * k, xp = 9000 * k, quests = 5 * k, goldIn = 9000 * k, goldOut = 3500 * k }
  end
  st.totals = st.totals or {}
  for k, v in pairs({ quests = 131, kills = 2140, deaths = 7, flights = 38, hearths = 21, dungeons = 6, bosses = 14 }) do st.totals[k] = v end
end
"""


def make(cls="WARRIOR", theme=None, pre="", steps=()):
    """A logged-in client with the recorder on. -> lua, shot(roots) -> entries"""
    full = 'UISHOT = { width = function() return 0 end, height = function() return 0 end }\n' + RECORDER + SEED + pre
    files, _ = harness.toc_files()
    lua, err = harness.new_state(cls, False, files, full)
    if err:
        raise SystemExit(err)
    g = lua.globals()
    g[b"UISHOT"][b"width"] = text_width
    g[b"UISHOT"][b"height"] = text_height
    lua.execute((HELPERS + BAGS).encode())
    if theme:
        lua.execute(("LevelingCodexDB = LevelingCodexDB or {}; LevelingCodexDB.theme = %r" % theme).encode())
    run = lua.eval(b"function(name, ...) return MOCK.try(SCENARIOS[name], ...) end")
    for step in steps:
        parts = step.split(":")
        e = run(parts[0].encode(), *[p.encode() for p in parts[1:]])
        if e:
            print("  %s: %s" % (step, e.decode("utf-8", "replace")[:300]))
    e = lua.eval(b"function(code) return MOCK.try(assert(loadstring(code))) end")(JOURNAL.encode())
    if e:
        print("  journal: " + e.decode("utf-8", "replace")[:300])
    dump = lua.execute(DUMP.encode())
    table = lua.eval(b"function(...) return { ... } end")

    def shot(*names):
        roots = [lua.eval(n.encode()) for n in names]
        return json.loads(dump(table(*[r for r in roots if r is not None])).decode("utf-8", "replace"))
    return lua, shot


def bounds(entries, pad=14):
    rs = [e["r"] for e in entries if e["k"] != "line" and not e["clip"] and e["r"][2] - e["r"][0] < 1900]
    return (min(r[0] for r in rs) - pad, min(r[1] for r in rs) - pad, max(r[2] for r in rs) + pad, max(r[3] for r in rs) + pad)


def paint(entries, out, scale=1.5, icons=None, box=None):
    p = Painter(box or bounds(entries), scale, icons)
    p.draw(entries)
    p.im.convert("RGB").save(out)
    if getattr(p, "unknown", None):
        print("  not drawn:", ", ".join(sorted(p.unknown)))
    return p


PAGES = {  # name -> the Lua that opens it; every page of the window
    "level": 'SHOT.tab("level")', "talents": 'SHOT.tab("talents")', "trainer": 'SHOT.tab("trainer")',
    "macros": 'SHOT.tab("macros")', "tips": 'SHOT.tab("tips")', "settings": 'SHOT.tab("settings")',
    "stats": 'SHOT.tab("stats")', "gold": 'SHOT.tab("gold")', "characters": 'SHOT.tab("characters")', "character": 'SHOT.tab("characters") SHOT.click("Character Brannoc")', "belongings": 'MOCK.ns.belongings.slash("cloth")', "professions": 'SHOT.tab("professions")',
    "loot": 'SHOT.tab("loot")', "loot-best": 'SHOT.tab("loot") SHOT.click("Best upgrades") MOCK.advance(1)',
    "loot-places": 'SHOT.tab("loot") SHOT.click("Best upgrades") SHOT.click("By place") MOCK.advance(1)',
    "prep": 'SHOT.tab("prep")', "items": 'SHOT.tab("items")',
    "quests": 'SHOT.tab("quests")', "quest-step": 'SHOT.tab("quests") SHOT.click("Step")',
    "quest-log": 'SHOT.tab("quests") SHOT.click("Quest log")', "quest-guides": 'SHOT.tab("quests") SHOT.click("Guides")',
    "journey": 'SHOT.tab("journey") SHOT.click("Overview")', "journey-story": 'SHOT.tab("journey") SHOT.click("Story")',
    "journey-contents": 'SHOT.tab("journey") SHOT.click("Story") SHOT.click("Contents")',
    "journey-early": 'SHOT.tab("journey") SHOT.click("Story") MOCK.ns.journey.openChapter(12) MOCK.advance(1)',
    "journey-prologue": 'SHOT.tab("journey") SHOT.click("Story") MOCK.ns.journey.openChapter(0.5) MOCK.advance(1)',
    "journey-interlude": 'SHOT.tab("journey") SHOT.click("Story") MOCK.ns.journey.openChapter(19.5) MOCK.advance(1)',
    "journey-bestiary": 'SHOT.tab("journey") SHOT.click("Bestiary")',
    "journey-map": 'SHOT.tab("journey") SHOT.click("Map")', "journey-log": 'SHOT.tab("journey") SHOT.click("Quest Log")',
    "journey-trophies": 'SHOT.tab("journey") SHOT.click("Trophies")', "journey-companions": 'SHOT.tab("journey") SHOT.click("Companions")',
    "journey-arms": 'SHOT.tab("journey") SHOT.click("Arms")', "journey-then": 'SHOT.tab("journey") SHOT.click("Then and Now")',
    "journey-fellowships": 'SHOT.tab("journey") SHOT.click("Fellowships")',
    "quest-dungeons": 'SHOT.tab("quests") SHOT.click("Dungeons")', "quest-farms": 'SHOT.tab("quests") SHOT.click("Farms")',
    "quest-party": 'SHOT.tab("quests") SHOT.click("Party")', "quest-options": 'SHOT.tab("quests") SHOT.click("Options")',
}


AUCTION = r"""
local t, day = 1700000000, math.floor(1700000000 / 86400)
local function rnd(k) return (math.sin(k * 12.9898) * 43758.5453) % 1 end
local items = {}
for i, it in ipairs({ { 2589, "Linen Cloth", 110, 13 }, { 2592, "Wool Cloth", 240, 33 }, { 4306, "Silk Cloth", 900, 150 }, { 4338, "Mageweave Cloth", 1600, 250 },
  { 2840, "Copper Bar", 210, 10 }, { 2841, "Bronze Bar", 460, 50 }, { 3575, "Iron Bar", 1200, 200 }, { 3860, "Mithril Bar", 2900, 400 }, { 2770, "Copper Ore", 150, 5 },
  { 2771, "Tin Ore", 340, 25 }, { 2836, "Coarse Stone", 90, 15 }, { 2447, "Peacebloom", 60, 10 }, { 765, "Silverleaf", 70, 10 }, { 785, "Mageroyal", 260, 20 },
  { 2450, "Briarthorn", 380, 25 }, { 2453, "Bruiseweed", 520, 25 }, { 3356, "Kingsblood", 650, 30 }, { 2318, "Light Leather", 130, 15 }, { 2319, "Medium Leather", 310, 50 },
  { 4234, "Heavy Leather", 720, 150 }, { 929, "Healing Potion", 850, 75 }, { 1206, "Moss Agate", 2100, 400 }, { 1705, "Lesser Moonstone", 3300, 600 } }) do
  local days, base = {}, it[3]
  for d = 1, 12 do local v = math.floor(base * (0.85 + 0.35 * rnd(i * 17 + d) + (i % 3 - 1) * d * 0.012)); days[day - 13 + d] = { low = v, med = v } end
  local low = math.floor(base * (0.6 + 0.9 * rnd(i * 5 + 3))); days[day] = { low = low, med = low }
  items[it[1]] = { name = it[2], low = low, med = low, n = 4 + i * 7, at = t - 400, vendor = it[4], days = days,
    tk = { t - 7200, math.floor(base * 0.9), 30, t - 3600, math.floor(base), 22, t - 400, low, 4 + i * 7 } }
end
LevelingCodexDB = LevelingCodexDB or {}
LevelingCodexDB.auction = { version = 1, realms = { Mockrealm = { items = items, fullAt = t - 400 } } }
MOCK.money = 384215
MOCK.auctions = { { id = 4338, name = "Mageweave Cloth", count = 3, buyout = 600 }, { id = 2589, name = "Linen Cloth", count = 30, buyout = 4500 },
  { id = 4306, name = "Silk Cloth", count = 5, buyout = 4100, mine = true }, { id = 2592, name = "Wool Cloth", count = 10, buyout = 2600, mine = true } }
"""

ALTS = r"""
do
MOCK.equipped[5], MOCK.equipped[6], MOCK.equipped[11] = "item:2866", "item:4697", "item:12052"
local t = 1700000000
local function gear(list) local g = {} for slot, id in pairs(list) do g[slot] = "item:" .. id end return g end
LevelingCodexDB = LevelingCodexDB or {}
LevelingCodexDB.characters = { Mockrealm = {
  Brannoc = { class = "PALADIN", race = "Dwarf", faction = "Alliance", level = 42, xp = 61000, xpMax = 118000, rested = 90000, resting = true, gold = 1834210, zone = "Ironforge",
    at = t - 3 * 86400, gear = gear({ [5] = 2864, [6] = 5750, [11] = 4998, [7] = 1943 }), profs = { MINING = { 212, 225 }, BLACKSMITHING = { 198, 225 } }, spec = "Retribution", profileKey = "guide" },
  Sylwen = { class = "DRUID", race = "Night Elf", faction = "Alliance", level = 18, xp = 9000, xpMax = 19000, rested = 2000, resting = true, gold = 42310, zone = "Darnassus",
    at = t - 8 * 3600, gear = gear({ [11] = 12052 }), profs = { HERBALISM = { 88, 150 } }, spec = "Balance", profileKey = "guide" },
  Pip = { class = "MAGE", race = "Gnome", faction = "Alliance", level = 60, xp = 0, xpMax = 0, gold = 9120055, zone = "Winterspring", at = t - 12 * 86400, gear = {}, profs = {} } } }
LevelingCodexDB.holdings = { Mockrealm = {
  Brannoc = { bags = "6948:0:1:b;2592:0:34;4306:0:12;3486:0:8;2838:0:22;2840:0:16;3860:0:9;929:0:5;4338:0:3", bagsAt = t - 3 * 86400,
    bank = "2589:0:60;2592:0:80;2770:0:40;2771:0:33;2772:0:20;1206:0:3;1210:0:2;3577:0:4;2836:0:18;2835:0:44;1529:0:2;818:0:3;774:0:9;5635:0:4;4306:0:40", bankAt = t - 6 * 86400,
    mail = "4338:0:20", mailAt = t - 3 * 86400, mailEnds = t + 2.4 * 86400 },
  Sylwen = { bags = "6948:0:1:b;2589:0:17;765:0:11;2447:0:6", bagsAt = t - 8 * 3600 },
  Pip = { bags = "6948:0:1:b;14047:0:48;4338:0:20", bagsAt = t - 12 * 86400, bank = "14047:0:160;14256:0:6", bankAt = t - 12 * 86400 } } }
C_Item.GetItemIconByID = function(id) return "Interface\\Icons\\item_" .. id end
LevelingCodexDB.holdingNames = { ["6948:0"] = "1Hearthstone", ["2589:0"] = "1Linen Cloth", ["2592:0"] = "1Wool Cloth", ["4306:0"] = "1Silk Cloth", ["4338:0"] = "1Mageweave Cloth", ["14047:0"] = "1Runecloth", ["14256:0"] = "2Felcloth" }
if LevelingCodexDB.auction then
  local items = LevelingCodexDB.auction.realms.Mockrealm.items
  for id, it in pairs({ [2864] = { "Runed Copper Breastplate", 2100, 2 }, [2989] = { "Burnished Tunic", 8400, 1 }, [3306] = { "Brackwater Vest", 1900, 3 }, [2857] = { "Runed Copper Belt", 1500, 2 },
    [5425] = { "Runescale Girdle", 5200, 1 }, [1943] = { "Goblin Mail Leggings", 3900, 1 }, [2990] = { "Burnished Leggings", 4400, 1 }, [4998] = { "Blood Ring", 21000, 1 },
    [1189] = { "Overseer's Ring", 9900, 1 }, [12052] = { "Ring of the Moon", 12000, 1 }, [1218] = { "Heavy Gnoll War Club", 8800, 1 }, [1220] = { "Lupine Axe", 6100, 1 }, [9788] = { "Raider's Belt", 700, 1 } }) do
    items[id] = { name = it[1], low = it[2], med = it[2], n = it[3], at = t - 400, days = {} }
  end
end
end
"""

BAGS = r"""
function SHOT.bags()
for i, it in ipairs({ { 2589, "Linen Cloth", 13, 18 }, { 4306, "Silk Cloth", 150, 9 }, { 2771, "Tin Ore", 25, 14 }, { 1206, "Moss Agate", 400, 2 }, { 2319, "Medium Leather", 50, 11 } }) do
  MOCK.bagItems[i] = { name = it[2], id = it[1], quality = 1, level = 1, sell = it[3], count = it[4], item = true, class = "Trade Goods" }
end
AuctionHouseFrame:SetSize(900, 560); MOCK.openAuction(); MOCK.advance(8)
end
"""

AH_PAGES = {"ah-codex": "Codex", "ah-market": "Market", "ah-deals": "Deals", "ah-shopping": "Shopping", "ah-crafting": "Crafting",
            "ah-farms": "Farms", "ah-upgrades": "Upgrades", "ah-sell": "Quick Sell", "ah-scan": "Scan"}
CARDS = {  # small things on screen: the Lua that shows one, then its frame's name
    "banner": ('MOCK.ns.showToast(24, true, true) MOCK.advance(1)', "LevelingCodexToast"),
    "card": ('MOCK.ns.showCard("A NEW LINE IN YOUR JOURNEY", "Chapter 24", { { "inv_misc_book_11", "DUSKWOOD", "Fell to Stitches on the road to Darkshire." } }) MOCK.advance(1)', "LevelingCodexToast"),
    "step-window": ('SHOT.close() local v = LevelingCodexQuestViewer; if not v:IsShown() then MOCK.ns.toggleQuestViewer() end MOCK.advance(1)', "LevelingCodexQuestViewer"),
    "step-window-faded": ('SHOT.close() local v = LevelingCodexQuestViewer; if not v:IsShown() then MOCK.ns.toggleQuestViewer() end MOCK.event("PLAYER_REGEN_DISABLED") MOCK.advance(1)', "LevelingCodexQuestViewer"),
    "find": ('SHOT.close() local v = LevelingCodexQuestViewer; if not v:IsShown() then MOCK.ns.toggleQuestViewer() end v.findButton:Click()', "LevelingCodexServiceMenu"),
    "routes": ('SHOT.close() local v = LevelingCodexQuestViewer; if not v:IsShown() then MOCK.ns.toggleQuestViewer() end MOCK.ns.routeMenu.toggle(v.findButton)', "LevelingCodexRouteMenu"),
    "vendor": ('SHOT.close() MOCK.money = 5000 MOCK.openMerchant({ items = { { id = 2320, name = "Coarse Thread", price = 10 }, { id = 2880, name = "Weak Flux", price = 100 }, { id = 2605, name = "Green Dye", price = 100 } }, canRepair = true, repairCost = 0 }) MOCK.advance(2)', "LevelingCodexShopCard"),
    "mail": ('MOCK.openMail({ { sender = "Annika", subject = "Wool", items = { { 2592, "Wool Cloth", 10 } }, money = 1200 } }) MOCK.advance(1)', "LevelingCodexMailCard"),
    "trainer-card": ('MOCK.trainer = { { name = "Rend", rank = "Rank 3", category = "available", cost = 900 }, { name = "Cleave", rank = "Rank 1", category = "available", cost = 800 } } MOCK.event("TRAINER_SHOW") MOCK.advance(1)', "LevelingCodexTrainerHint"),
}


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("out")
    ap.add_argument("names", nargs="*")
    ap.add_argument("--theme")
    ap.add_argument("--cls", default="WARRIOR")
    ap.add_argument("--scale", type=float, default=1.5)
    ap.add_argument("--tall", type=int, metavar="PIXELS", help="a screen this tall, to see a long page whole")
    ap.add_argument("--icons", help="a folder of PNGs to stand in for spell icons")
    ap.add_argument("--font", action="append", default=[], metavar="GAME.TTF=FILE", help="a better stand-in for a game font")
    a = ap.parse_args()
    for f in a.font:
        k, v = f.split("=", 1)
        FONT_OVERRIDES[k.lower()] = v
    icons = sorted(os.path.join(a.icons, f) for f in os.listdir(a.icons)) if a.icons else None
    os.makedirs(a.out, exist_ok=True)
    ah = any(n in AH_PAGES for n in a.names)
    lua, shot = make(a.cls, a.theme, (AUCTION if ah else "") + ALTS, steps=["skills:BS;87;150,MI;140;225:professions", "login"])
    if a.tall:
        lua.execute(("UIParent:SetSize(1920, %d) UIParent._top = %d MOCK.screenHeight = %d LevelingCodexDB.windowHeight = %d" % (a.tall, a.tall, a.tall, a.tall)).encode())
    for name in a.names or list(PAGES) + ["step-window"]:
        print(name)
        if name in AH_PAGES or name in CARDS:
            code, frame = ('SHOT.auction("%s")' % AH_PAGES[name], None) if name in AH_PAGES else CARDS[name]
            err = lua.eval(b"function(code) return MOCK.try(assert(loadstring(code))) end")(code.encode())
            if err:
                print("  " + err.decode("utf-8", "replace")[:300])
            frames = [frame] if frame else ["LevelingCodexAHPanel", "LevelingCodexAHTabStrip", "LevelingCodexAHTabRail"]
            got = shot(*frames)
            if got:
                paint(got, os.path.join(a.out, name + ".png"), a.scale * (1.4 if frame else 1), icons)
            else:
                print("  nothing drawn")
            continue
        if name == "step-window":
            lua.execute(b"LevelingCodexFrame:Hide() if not LevelingCodexQuestViewer:IsShown() then MOCK.ns.toggleQuestViewer() end")
            paint(shot("LevelingCodexQuestViewer", "LevelingCodexQuestArrow"), os.path.join(a.out, name + ".png"), a.scale * 1.4, icons)
            continue
        err = lua.eval(b"function(code) return MOCK.try(assert(loadstring(code))) end")(PAGES[name].encode())
        if err:
            print("  " + err.decode("utf-8", "replace")[:300])
        paint(shot("LevelingCodexFrame"), os.path.join(a.out, name + ".png"), a.scale, icons)


if __name__ == "__main__":
    main()
