-- Art.lua: Blizzard frame art with safe fallbacks.
--
-- Everything here uses art the game has shipped since vanilla (dialog borders, the gold title
-- banner, red panel buttons, check boxes, character-sheet tabs, tooltip borders). Forever's
-- texture list isn't documented and a missing texture renders green, so every file is probed
-- first (SetTexture returns false for a missing file) and each piece falls back to the flat
-- Codex look. /codex debug lists what loaded (ns.art.report).

local _, ns = ...
local C, rgba = ns.C, ns.rgba

local A = { report = {} }
ns.art = A

A.FILES = {
  dialogEdge  = "Interface\\DialogFrame\\UI-DialogBox-Border",
  dialogBg    = "Interface\\DialogFrame\\UI-DialogBox-Background",
  dialogDark  = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
  header      = "Interface\\DialogFrame\\UI-DialogBox-Header",
  tipEdge     = "Interface\\Tooltips\\UI-Tooltip-Border",
  tipBg       = "Interface\\Tooltips\\UI-Tooltip-Background",
  tabActive   = "Interface\\PaperDollInfoFrame\\UI-Character-ActiveTab",
  tabInactive = "Interface\\PaperDollInfoFrame\\UI-Character-InActiveTab",
  tabGlow     = "Interface\\PaperDollInfoFrame\\UI-Character-Tab-Highlight",
  prevUp      = "Interface\\Buttons\\UI-SpellbookIcon-PrevPage-Up",
  prevDown    = "Interface\\Buttons\\UI-SpellbookIcon-PrevPage-Down",
  nextUp      = "Interface\\Buttons\\UI-SpellbookIcon-NextPage-Up",
  nextDown    = "Interface\\Buttons\\UI-SpellbookIcon-NextPage-Down",
  squareGlow  = "Interface\\Buttons\\ButtonHilight-Square",
  slot        = "Interface\\Buttons\\UI-Quickslot2",
  white       = "Interface\\Buttons\\WHITE8X8",
  classCircles = "Interface\\TargetingFrame\\UI-Classes-Circles",
  circle      = "Interface\\CHARACTERFRAME\\TempPortraitAlphaMask", -- a white disc
  parchment   = "Interface\\QuestFrame\\QuestBG",
  checkTick   = "Interface\\Buttons\\UI-CheckBox-Check",
  plusUp      = "Interface\\Buttons\\UI-PlusButton-Up",
  minusUp     = "Interface\\Buttons\\UI-MinusButton-Up",
  questBook   = "Interface\\QuestFrame\\UI-QuestLog-BookIcon",
  findUp      = "Interface\\Minimap\\Tracking\\None",
  closeUp     = "Interface\\Buttons\\UI-Panel-MinimizeButton-Up",
  -- the Codex's own art (tools/uiart.py): a sheet of pieces per theme, two tiles, two heading faces
  kitForever  = "Interface\\AddOns\\LevelingCodex\\media\\kit-forever.tga",
  kitCodex    = "Interface\\AddOns\\LevelingCodex\\media\\kit-codex.tga",
  hide        = "Interface\\AddOns\\LevelingCodex\\media\\hide.tga",
  vellum      = "Interface\\AddOns\\LevelingCodex\\media\\vellum.tga",
  plates      = "Interface\\AddOns\\LevelingCodex\\media\\plates.tga",
  lands       = "Interface\\AddOns\\LevelingCodex\\media\\lands.tga",
  scenes      = "Interface\\AddOns\\LevelingCodex\\media\\scenes.tga",
  tales       = "Interface\\AddOns\\LevelingCodex\\media\\tales.tga",
  deeds       = "Interface\\AddOns\\LevelingCodex\\media\\deeds.tga",
  foes        = "Interface\\AddOns\\LevelingCodex\\media\\foes.tga",
  sagas       = "Interface\\AddOns\\LevelingCodex\\media\\sagas.tga",
  thumbs      = "Interface\\AddOns\\LevelingCodex\\media\\thumbs.tga",
  wonders     = "Interface\\AddOns\\LevelingCodex\\media\\wonders.tga",
  marvels     = "Interface\\AddOns\\LevelingCodex\\media\\marvels.tga",
  halls       = "Interface\\AddOns\\LevelingCodex\\media\\halls.tga",
  beasts      = "Interface\\AddOns\\LevelingCodex\\media\\beasts.tga",
  crests      = "Interface\\AddOns\\LevelingCodex\\media\\crests.tga",
  letters     = "Interface\\AddOns\\LevelingCodex\\media\\letters.tga",
  borders     = "Interface\\AddOns\\LevelingCodex\\media\\borders.tga",
}
-- The engraved scenes (tools/uiplates.py): { file, column, row, rows in the file }, two across.
A.PLATES = {
  road = { "plates", 0, 0, 2 }, camp = { "plates", 1, 0, 2 }, signpost = { "plates", 0, 1, 2 }, company = { "plates", 1, 1, 2 },
  forest = { "lands", 0, 0, 4 }, snow = { "lands", 1, 0, 4 }, gloom = { "lands", 0, 1, 4 }, plains = { "lands", 1, 1, 4 },
  desert = { "lands", 0, 2, 4 }, jungle = { "lands", 1, 2, 4 }, swamp = { "lands", 0, 3, 4 }, city = { "lands", 1, 3, 4 },
  coast = { "scenes", 0, 0, 4 }, fire = { "scenes", 1, 0, 4 }, blight = { "scenes", 0, 1, 4 }, armory = { "scenes", 1, 1, 4 },
  trophies = { "scenes", 0, 2, 4 }, desk = { "scenes", 1, 2, 4 }, tavern = { "scenes", 0, 3, 4 },
  -- the storybook's woodcuts (tools/uitales.py): what happened, not where
  boss = { "tales", 0, 0, 4 }, fallen = { "tales", 1, 0, 4 }, descent = { "tales", 0, 1, 4 }, flight = { "tales", 1, 1, 4 },
  ride = { "tales", 0, 2, 4 }, forge = { "tales", 1, 2, 4 }, angler = { "tales", 0, 3, 4 }, duel = { "tales", 1, 3, 4 },
  market = { "deeds", 0, 0, 4 }, treasure = { "deeds", 1, 0, 4 }, summit = { "deeds", 0, 1, 4 }, battle = { "deeds", 1, 1, 4 },
  library = { "deeds", 0, 2, 4 }, ship = { "deeds", 1, 2, 4 }, lode = { "deeds", 0, 3, 4 }, hearthlight = { "deeds", 1, 3, 4 },
  -- tools/uisagas.py: a foe of each shape, second pictures for the everyday scenes, the wonders of the world
  wyrm = { "foes", 0, 0, 4 }, lich = { "foes", 1, 0, 4 }, packlord = { "foes", 0, 1, 4 }, weaver = { "foes", 1, 1, 4 },
  colossus = { "foes", 0, 2, 4 }, captain = { "foes", 1, 2, 4 }, sorcerer = { "foes", 0, 3, 4 }, fiend = { "foes", 1, 3, 4 },
  chasm = { "sagas", 0, 0, 4 }, doors = { "sagas", 1, 0, 4 }, healer = { "sagas", 0, 1, 4 }, marchers = { "sagas", 1, 1, 4 },
  bridge = { "sagas", 0, 2, 4 }, maptable = { "sagas", 1, 2, 4 }, gavel = { "sagas", 0, 3, 4 }, eyrie = { "sagas", 1, 3, 4 },
  portal = { "wonders", 0, 0, 4 }, span = { "wonders", 1, 0, 4 }, bay = { "wonders", 0, 1, 4 }, oldtower = { "wonders", 1, 1, 4 },
  firemount = { "wonders", 0, 2, 4 }, lift = { "wonders", 1, 2, 4 }, chapel = { "wonders", 0, 3, 4 }, crater = { "wonders", 1, 3, 4 },
  heroes = { "marvels", 0, 0, 4 }, greatforge = { "marvels", 1, 0, 4 }, moonwell = { "marvels", 0, 1, 4 }, harbor = { "marvels", 1, 1, 4 },
  warcity = { "marvels", 0, 2, 4 }, bluffs = { "marvels", 1, 2, 4 }, ruins = { "marvels", 0, 3, 4 }, crossroads = { "marvels", 1, 3, 4 },
  -- the halls the dungeon and raid guides lead to
  lair = { "halls", 0, 0, 4 }, barrow = { "halls", 1, 0, 4 }, worldtree = { "halls", 0, 1, 4 }, crypt = { "halls", 1, 1, 4 },
  drowned = { "halls", 0, 2, 4 }, thorns = { "halls", 1, 2, 4 }, cells = { "halls", 0, 3, 4 }, ziggurat = { "halls", 1, 3, 4 },
}
-- media/thumbs.tga (tools/uithumbs.py): the plates in small, 8 x 16 cells, each file's from this one on. A list
-- of small pictures then needs one file and not nine of 4 MB. `under` = the widest one drawn from it.
A.THUMBS = { under = 96, down = 16, tales = 0, deeds = 8, foes = 16, sagas = 24, wonders = 32, marvels = 40, scenes = 48, plates = 56, halls = 60, lands = 68 }
-- The other sheets of tools/uitales.py: { cells across, cells down, the cells in order }.
A.SHEETS = {
  beasts = { 4, 4, { "beast", "dragonkin", "demon", "elemental", "giant", "undead", "humanoid", "mechanical", "murloc", "kobold",
    "gnoll", "spider", "boar", "bird", "bear", "ooze" } },
  crests = { 4, 4, { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID", "lantern", "compass",
    "sword", "tower", "wyrm", "crown", "quill" } },
  letters = { 8, 4, { "A", "B", "C", "D", "E", "F", "G", "H", "I", "J", "K", "L", "M", "N", "O", "P", "Q", "R", "S", "T", "U", "V",
    "W", "X", "Y", "Z", "star" } },
  borders = { 1, 16, { "forest", "snow", "gloom", "plains", "desert", "jungle", "swamp", "city", "coast", "fire", "blight", "road",
    "chain", "laurel", "stars", "ink" } },
}
A.FONTS = {
  head  = "Interface\\AddOns\\LevelingCodex\\media\\codex-head.ttf",
  title = "Interface\\AddOns\\LevelingCodex\\media\\codex-title.ttf",
}

-- Does the client have this file? (cached; probed on a hidden texture)
local probeTex
local known = {}
function A.hasFile(path)
  if not path then return false end
  if known[path] == nil then
    if not probeTex then
      local f = CreateFrame("Frame")
      f:Hide()
      probeTex = f:CreateTexture()
    end
    local ok, r = pcall(probeTex.SetTexture, probeTex, path)
    known[path] = (ok and r ~= false) and true or false
  end
  return known[path]
end

function A.hasAtlas(name)
  if not (C_Texture and C_Texture.GetAtlasInfo) then return false end
  local ok, info = pcall(C_Texture.GetAtlasInfo, name)
  return ok and info ~= nil
end

local function note(role, state) A.report[role] = state end

-- Put a role's file on a texture. Returns true if the art was used.
function A.set(tex, role, coords)
  local path = A.FILES[role]
  if A.hasFile(path) and tex:SetTexture(path) ~= false then
    if coords then tex:SetTexCoord(unpack(coords)) else tex:SetTexCoord(0, 1, 0, 1) end
    note(role, "ok")
    return true
  end
  note(role, "missing")
  return false
end

----------------------------------------------------------------------------
-- The Codex's own pieces: brass, leather and vellum cut from one sheet (ArtAtlas.lua says where each
-- sits, tools/uiart.py paints them), drawn as nine slices so corners keep their size at any width.
----------------------------------------------------------------------------

-- The theme's sheet, or nil: the external UI theme and a client without the file keep the older look.
function A.kit()
  if C.eui or not C.kit or not ns.artAtlas then return nil end
  local path = A.FILES[C.kit]
  if A.hasFile(path) and A.hasFile(A.FILES.hide) and A.hasFile(A.FILES.vellum) then return path end
  return nil
end

-- A piece's texture coordinates on the sheet (left, right, top, bottom).
function A.pieceCoords(name)
  local p, n = ns.artAtlas[name], ns.artAtlasSize
  return p[1] / n, (p[1] + p[3]) / n, p[2] / n, (p[2] + p[4]) / n
end

-- Put a whole piece (a stud, a seal, the compass) on one texture. Returns true if it was drawn.
function A.setPiece(tex, name, color)
  local file = A.kit()
  if not file then return false end
  tex:SetTexture(file)
  tex:SetTexCoord(A.pieceCoords(name))
  if color then tex:SetVertexColor(rgba(color)) else tex:SetVertexColor(1, 1, 1, 1) end
  return true
end

-- The brass rim round a small square icon as one texture (a big one takes the nine slices, or its
-- brass would grow with it). `size` = the icon's.
A.RIM_WHOLE = 40
function A.rimOver(size) -- how far the rim reaches past the icon
  local p = ns.artAtlas.icon
  return size * p[9] / (p[3] / ns.artAtlasScale - 2 * p[9])
end
function A.setRim(tex, icon, size)
  local over = A.rimOver(size)
  tex:ClearAllPoints()
  tex:SetPoint("TOPLEFT", icon, "TOPLEFT", -over, over)
  tex:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", over, -over)
  return A.setPiece(tex, "icon")
end

-- One of the two tiles over a texture w x h units (a 512 px file covers 256 units).
function A.setTile(tex, which, color, w, h)
  tex:SetTexture(A.FILES[which], "REPEAT", "REPEAT")
  tex:SetTexCoord(0, (w or 256) / 256, 0, (h or 256) / 256)
  tex:SetVertexColor(rgba(color))
end

-- Nine textures drawing one piece. Two ways to lay them out: Fit(owner) follows a frame's edges, and
-- Place(x, y, w, h) sits at an offset in the window's scrolling content.
local Slice = {}
Slice.__index = Slice

function A.newSlice(parent, layer, sub)
  return setmetatable({ parent = parent, layer = layer or "BACKGROUND", sub = sub or 0, tex = {}, shown = true }, Slice)
end

-- The nine cells in reading order: column and row (1 near edge, 2 middle, 3 far edge).
local function cell(self, i)
  local t = self.tex[i]
  if not t then
    t = self.parent:CreateTexture(nil, self.layer, nil, self.sub)
    self.tex[i] = t
  end
  return t
end

function Slice:SetDrawLayer(layer, sub)
  if self.layer == layer and self.sub == sub then return end
  self.layer, self.sub = layer, sub
  for _, t in pairs(self.tex) do t:SetDrawLayer(layer, sub) end
end

-- Which piece it shows; only the texture coordinates change when both pieces have the same margins.
-- `three`: only its two ends and the middle, each the piece's full height (a tag or a bar no taller
-- than it was painted: a long list of them is a third of the textures).
function Slice:SetPiece(name, three)
  three = three and true or false
  if self.piece == name and self.three == three and self.version == ns.themeVersion then return end
  local file = A.kit()
  self.version = ns.themeVersion
  if not file then self.piece = nil; self:Hide(); self.missing = true; return end
  if self.missing then self.missing = nil; self.shown = false; self:Show() end
  self.piece, self.three = name, three
  local p, n, k = ns.artAtlas[name], ns.artAtlasSize, ns.artAtlasScale
  local l, r, tp, b = p[5] * k, p[6] * k, p[7] * k, p[8] * k
  local xs = { p[1], p[1] + l, p[1] + p[3] - r, p[1] + p[3] }
  local ys = { p[2], p[2] + tp, p[2] + p[4] - b, p[2] + p[4] }
  if three then ys = { p[2], p[2], p[2] + p[4], p[2] + p[4] } end
  for i = 1, 9 do
    local c, row = (i - 1) % 3 + 1, math.floor((i - 1) / 3) + 1
    local empty = xs[c + 1] <= xs[c] or ys[row + 1] <= ys[row] or (i == 5 and p[10])
    if empty then
      if self.tex[i] then self.tex[i]:Hide() end
    else
      local t = cell(self, i)
      t:SetTexture(file)
      t:SetTexCoord(xs[c] / n, xs[c + 1] / n, ys[row] / n, ys[row + 1] / n)
      if self.color then t:SetVertexColor(rgba(self.color)) end
      t:SetShown(self.shown)
    end
    self.empty = self.empty or {}
    self.empty[i] = empty and true or false
  end
end

-- (the colour is remembered by value: a theme switch changes its palette tables in place)
function Slice:SetColor(c)
  local r, g, b, a = rgba(c)
  local q = self.tint
  if not q then q = {}; self.tint = q end
  if self.color and q[1] == r and q[2] == g and q[3] == b and q[4] == a then self.color = c; return end
  q[1], q[2], q[3], q[4] = r, g, b, a
  self.color = c
  for i, t in pairs(self.tex) do if not self.empty[i] then t:SetVertexColor(rgba(c)) end end
end

function Slice:SetShown(on)
  on = on and true or false
  if self.shown == on and not self.missing then return end
  self.shown = on
  for i, t in pairs(self.tex) do t:SetShown(on and not self.missing and not (self.empty and self.empty[i])) end
end
function Slice:Show() self:SetShown(true) end
function Slice:Hide() self:SetShown(false) end
function Slice:IsShown() return self.shown and not self.missing end
function Slice:SetAlpha(a)
  self.tint = nil -- a texture keeps one alpha for both: the next SetColor sets it again
  for _, t in pairs(self.tex) do t:SetAlpha(a) end
end
function Slice:SetDesaturated(on) for _, t in pairs(self.tex) do if t.SetDesaturated then t:SetDesaturated(on) end end end
function Slice:SetBlendMode(mode) for _, t in pairs(self.tex) do t:SetBlendMode(mode) end end
function Slice:ClearAllPoints() end -- the pool clears points; Place sets every one it moves

-- Follow a frame's edges. `scale` shrinks the margins (a card shorter than its corners).
function Slice:Fit(owner, scale, x, y)
  local p = ns.artAtlas[self.piece]
  if not p then return self end
  scale, x, y = scale or 1, x or 0, y or 0
  local l, r, tp, b, out = p[5] * scale, p[6] * scale, p[7] * scale, p[8] * scale, p[9] * scale
  if self.three then tp, b = 0, 0 end
  local ex, ey = out + x, out + y
  local function at(i, w, h, ...)
    if self.empty[i] then return end
    local t = cell(self, i)
    t:ClearAllPoints()
    if w then t:SetWidth(w) end
    if h then t:SetHeight(h) end
    for _, a in ipairs({ ... }) do t:SetPoint(a[1], owner, a[1], a[2], a[3]) end
  end
  at(1, l, tp, { "TOPLEFT", -ex, ey })
  at(2, nil, tp, { "TOPLEFT", l - ex, ey }, { "TOPRIGHT", ex - r, ey })
  at(3, r, tp, { "TOPRIGHT", ex, ey })
  at(4, l, nil, { "TOPLEFT", -ex, ey - tp }, { "BOTTOMLEFT", -ex, b - ey })
  at(5, nil, nil, { "TOPLEFT", l - ex, ey - tp }, { "BOTTOMRIGHT", ex - r, b - ey })
  at(6, r, nil, { "TOPRIGHT", ex, ey - tp }, { "BOTTOMRIGHT", ex, b - ey })
  at(7, l, b, { "BOTTOMLEFT", -ex, -ey })
  at(8, nil, b, { "BOTTOMLEFT", l - ex, -ey }, { "BOTTOMRIGHT", ex - r, -ey })
  at(9, r, b, { "BOTTOMRIGHT", ex, -ey })
  return self
end

-- At (x, y, w, h) from `anchor`'s top left (y down); nothing moves when nothing changed.
function Slice:Place(anchor, x, y, w, h, scale)
  local p = ns.artAtlas[self.piece]
  if not p then return self end
  local q = self.at
  if q and q[1] == x and q[2] == y and q[3] == w and q[4] == h and q[5] == self.piece and q[6] == scale and q[7] == self.three then return self end
  if not q then q = {}; self.at = q end
  q[1], q[2], q[3], q[4], q[5], q[6], q[7] = x, y, w, h, self.piece, scale, self.three
  local k = scale or 1
  local out = p[9] * k
  x, y, w, h = x - out, y - out, w + 2 * out, h + 2 * out
  local l, r, tp, b = p[5] * k, p[6] * k, p[7] * k, p[8] * k
  local fx, fy = l + r > w and w / (l + r) or 1, tp + b > h and h / (tp + b) or 1
  local f = math.min(fx, fy)
  l, r, tp, b = l * f, r * f, tp * f, b * f
  if self.three then tp, b = 0, 0 end
  local xs, ys = { x, x + l, x + w - r, x + w }, { y, y + tp, y + h - b, y + h }
  for i = 1, 9 do
    if not self.empty[i] then
      local c, row = (i - 1) % 3 + 1, math.floor((i - 1) / 3) + 1
      local t = cell(self, i)
      local tw, th = xs[c + 1] - xs[c], ys[row + 1] - ys[row]
      t:ClearAllPoints()
      t:SetPoint("TOPLEFT", anchor, "TOPLEFT", xs[c], -ys[row])
      t:SetSize(math.max(0.01, tw), math.max(0.01, th))
    end
  end
  return self
end

-- Leave a skin's border and leather out from under a title plate on its top edge: a window that fades
-- draws each piece see-through, so whatever lies behind the plate shows in it. notch = { rim, body,
-- depth }: the top edge stops `rim` units in from either side (at the plate's points), the leather
-- `body` units in, down to `depth`.
local function notchTop(frame, s, notch, inset)
  local p, k = ns.artAtlas[s.piece], ns.artAtlasScale
  local n, out, side = ns.artAtlasSize, p[9], p[5] - p[9]
  local edge = s.tex[2]
  if not (edge and s.tile) then return end
  local right = cell(s, 10) -- one of the slice's own, so it shows, hides and fades with the others
  local file = A.kit()
  right:SetTexture(file)
  right:SetTexCoord((p[1] + p[5] * k) / n, (p[1] + p[3] - p[6] * k) / n, p[2] / n, (p[2] + p[7] * k) / n)
  right:SetShown(s.shown)
  for t, dir in pairs({ [edge] = 1, [right] = -1 }) do
    t:ClearAllPoints()
    local corner = dir == 1 and "TOPLEFT" or "TOPRIGHT"
    t:SetPoint(corner, frame, corner, dir * side, out)
    t:SetSize(math.max(0.01, notch.rim - side), p[7])
  end
  if not s.strips then
    s.strips = {}
    for i = 1, 2 do s.strips[i] = frame:CreateTexture(nil, s.layer, nil, s.sub - 1) end
  end
  for i, t in ipairs(s.strips) do
    local dir, corner = i == 1 and 1 or -1, i == 1 and "TOPLEFT" or "TOPRIGHT"
    t:ClearAllPoints()
    t:SetPoint(corner, frame, corner, dir * inset, -inset)
    t:SetSize(notch.body - inset, notch.depth - inset)
  end
  s.tile:SetPoint("TOPLEFT", inset, -notch.depth)
  s.sizeTile = function()
    local w = math.max(1, (tonumber(frame:GetWidth()) or 256) - 2 * inset) / 256
    local h = math.max(1, (tonumber(frame:GetHeight()) or 256) - 2 * inset) / 256
    local strip, top = (notch.body - inset) / 256, (notch.depth - inset) / 256
    s.tile:SetTexCoord(0, w, top, math.max(top, h))
    s.strips[1]:SetTexCoord(0, strip, 0, top)
    s.strips[2]:SetTexCoord(w - strip, w, 0, top)
  end
end

-- Dress a frame in a piece (kept on frame.codexSkins[key]; nil without the art, and hidden then).
-- opts: key, layer, sub, scale, x, y (grow it), color, tile = the leather's tint under it (inset by
-- `tileInset` units), notch = see notchTop.
function A.skin(frame, piece, opts)
  opts = opts or {}
  local key = opts.key or "main"
  frame.codexSkins = frame.codexSkins or {}
  local s = frame.codexSkins[key]
  if not A.kit() then
    if s then
      s:Hide()
      if s.tile then s.tile:Hide() end
      for _, t in ipairs(s.strips or {}) do t:Hide() end
    end
    return nil
  end
  if not s then
    s = A.newSlice(frame, opts.layer or "BACKGROUND", opts.sub or -6)
    frame.codexSkins[key] = s
    if opts.tile then
      local t = frame:CreateTexture(nil, opts.layer or "BACKGROUND", nil, (opts.sub or -6) - 1)
      local i = opts.tileInset or 0
      t:SetPoint("TOPLEFT", i, -i)
      t:SetPoint("BOTTOMRIGHT", -i, i)
      s.tile = t
      local function size()
        t:SetTexCoord(0, math.max(1, (tonumber(frame:GetWidth()) or 256) - 2 * i) / 256,
          0, math.max(1, (tonumber(frame:GetHeight()) or 256) - 2 * i) / 256)
      end
      s.sizeTile = size
      if frame.HookScript then pcall(frame.HookScript, frame, "OnSizeChanged", function() s.sizeTile() end) end
    end
  end
  s:SetPiece(piece)
  s:Fit(frame, opts.scale, opts.x, opts.y)
  if opts.color then s:SetColor(opts.color) end
  s:Show()
  if opts.notch then notchTop(frame, s, opts.notch, opts.tileInset or 0) end
  for _, t in ipairs(s.strips or {}) do
    A.setTile(t, opts.tileArt or "hide", opts.tile)
    t:Show()
  end
  if s.tile then
    A.setTile(s.tile, opts.tileArt or "hide", opts.tile)
    s.tile.codexTile = 256
    s.sizeTile()
    s.tile:Show()
  end
  return s
end

-- A text box as a slot cut in the leather, its rim lit while you type. Called at each draw, so the
-- theme in use decides; without the art the template's own border shows.
function A.dressEdit(eb)
  if not eb then return end
  local own = A.kit() ~= nil
  local name = eb.GetName and eb:GetName()
  for _, side in ipairs({ "Left", "Middle", "Right", "Mid" }) do
    local art = eb[side] or (name and _G[name .. side])
    if type(art) == "table" and art.SetAlpha then art:SetAlpha(own and 0 or 1) end
  end
  if C.eui then return end
  A.skin(eb, "slot", { x = 6, y = 0 })
  if not own then
    if eb.codexSkins and eb.codexSkins.focus then eb.codexSkins.focus:Hide() end
    return
  end
  local gold = C.gold
  local lit = A.skin(eb, "halo", { key = "focus", sub = -5, x = 6, y = 0, color = { gold[1], gold[2], gold[3], 0.9 } })
  lit:SetShown(eb.HasFocus and eb:HasFocus() and true or false)
  if not eb.codexDressed and eb.HookScript then
    eb.codexDressed = true
    local function on(shown) return function(self)
      local s = self.codexSkins and self.codexSkins.focus
      if s then s:SetShown(shown and A.kit() ~= nil) end
    end end
    pcall(eb.HookScript, eb, "OnEditFocusGained", on(true))
    pcall(eb.HookScript, eb, "OnEditFocusLost", on(false))
  end
end

-- What an empty text box is for, in faint ink behind the cursor, and a magnifier at its right end when
-- it searches. Call it after each draw and from the box's OnTextChanged (without words: the last ones).
function A.ghost(eb, words, search)
  if words then
    eb.codexGhost, eb.codexSearch = words, search or false
    if not eb.ghost then
      eb.ghost = eb:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
      eb.ghost:SetPoint("LEFT", 1, 0)
      eb.ghost:SetPoint("RIGHT", -18, 0)
      eb.ghost:SetJustifyH("LEFT")
      eb.ghost:SetWordWrap(false)
      eb.lens = eb:CreateTexture(nil, "ARTWORK")
      eb.lens:SetSize(14, 14)
      eb.lens:SetPoint("RIGHT", 1, 0)
    end
    eb.ghost:SetText(words)
    eb.ghost:SetTextColor(C.dim[1], C.dim[2], C.dim[3], 0.75)
    eb.lens:SetShown(eb.codexSearch and A.setPiece(eb.lens, "lens", { C.gold[1], C.gold[2], C.gold[3], 0.7 }))
  end
  if eb.ghost then eb.ghost:SetShown(eb.codexGhost ~= nil and (eb:GetText() or "") == "") end
end

-- The leather's tints: the binding, the page inside it, the small cards.
function A.hideTint(kind)
  local t = C.leather or C.bg
  local k = kind == "cover" and 0.62 or kind == "note" and 0.70 or 1
  return { t[1] * k, t[2] * k, t[3] * k, 1 }
end

-- Can the client draw with this font file? A face it refuses, or measures as nothing where the game's
-- own font has a width, draws blank text. A yes or a refusal is kept; no width yet is asked again.
local fontProbe
local faces = {}
local function drawsFont(kind)
  local f = faces[kind] or {}
  faces[kind] = f
  if f.known ~= nil then return f.known end
  local now = type(GetTime) == "function" and GetTime() or 0
  if f.at and now - f.at < 1 then return false end
  f.at = now
  if not fontProbe then
    local holder = CreateFrame("Frame")
    holder:Hide()
    fontProbe = holder:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  end
  local function width(path)
    local ok, took = pcall(fontProbe.SetFont, fontProbe, path, 14, "")
    if not ok or took == false then return nil end
    fontProbe:SetText("Leveling Codex")
    local read, w = pcall(fontProbe.GetStringWidth, fontProbe)
    return read and tonumber(w) or 0
  end
  local own = width(A.FONTS[kind])
  if own and own <= 0 and (width("Fonts\\MORPHEUS.TTF") or 0) > 0 then
    note("font " .. kind, "no width yet, using the game's")
    return false
  end
  f.known = own ~= nil
  note("font " .. kind, f.known and "ok" or "refused, using the game's")
  return f.known
end

-- The heading faces, where the player's language has its letters in them (nil = keep the game's font).
local ownLetters
function A.font(kind)
  if C.eui or not C.kit then return nil end
  if ownLetters == nil then
    local loc = type(GetLocale) == "function" and GetLocale() or "enUS"
    ownLetters = loc ~= "koKR" and loc ~= "zhCN" and loc ~= "zhTW" and A.kit() ~= nil
  end
  if not ownLetters or (kind == "title" and type(GetLocale) == "function" and GetLocale() == "ruRU") then return nil end
  return drawsFont(kind) and A.FONTS[kind] or nil
end

----------------------------------------------------------------------------
-- Frames with Blizzard borders
----------------------------------------------------------------------------

-- Modern clients only allow SetBackdrop on frames made with BackdropTemplate.
function A.frame(kind, name, parent)
  if BackdropTemplateMixin then
    local ok, f = pcall(CreateFrame, kind, name, parent, "BackdropTemplate")
    if ok and f then return f end
  end
  return CreateFrame(kind, name, parent)
end

local BACKDROPS = {
  -- the stone-and-gold dialog border (Game Menu, popups)
  dialog = { bgFile = A.FILES.dialogBg, edgeFile = A.FILES.dialogEdge, tile = true, tileSize = 32, edgeSize = 32,
    insets = { left = 11, right = 12, top = 12, bottom = 11 } },
  -- the tooltip border (thin, takes a tint)
  tooltip = { bgFile = A.FILES.tipBg, edgeFile = A.FILES.tipEdge, tile = true, tileSize = 16, edgeSize = 16,
    insets = { left = 4, right = 4, top = 4, bottom = 4 } },
}

-- The external UI theme (skin adapter) draws no Blizzard art: the Codex's flat look in its colours,
-- with external UI's own pieces on the windows' backing frames.
local function eui() return ns.skinSupport and ns.skinSupport.on() end

-- Returns true when the Blizzard border was applied. In the external UI theme it takes off a border
-- it put on earlier (a frame made before a theme switch) and returns false.
function A.backdrop(f, kind, bg, edge, notch, pad)
  if eui() then
    if f.codexBackdrop and f.SetBackdrop then pcall(f.SetBackdrop, f, nil) end
    f.codexBackdrop = nil
    A.skin(f, "frame")
    return false
  end
  -- the Codex's own binding: a brass rim over dark leather
  if A.kit() then
    if f.codexBackdrop and f.SetBackdrop then pcall(f.SetBackdrop, f, nil) end
    f.codexBackdrop = nil
    pad = pad or 0
    A.skin(f, "frame", { tile = A.hideTint("note"), tileInset = 3 - pad, notch = notch, x = pad, y = pad })
    note("backdrop " .. kind, "Codex")
    return true
  end
  local b = BACKDROPS[kind]
  if not (b and f.SetBackdrop and A.hasFile(b.edgeFile) and A.hasFile(b.bgFile)) then
    note("backdrop " .. kind, "missing")
    return false
  end
  if not pcall(f.SetBackdrop, f, b) then
    note("backdrop " .. kind, "failed")
    return false
  end
  if bg and f.SetBackdropColor then f:SetBackdropColor(rgba(bg)) end
  if edge and f.SetBackdropBorderColor then f:SetBackdropBorderColor(rgba(edge)) end
  f.codexBackdrop = kind
  note("backdrop " .. kind, "ok")
  return true
end

-- A card's frame (the trainer, talent, crafting and vendor cards, the talent trace's tag): the tooltip
-- border, else a flat fill with 1 px edges (h.bg, h.edges: always made, so painting them is safe); in
-- the external UI theme its panel on a backing frame instead. Call it again before each paint: it
-- follows a theme switch (h.blizz = the tooltip border is on) and puts the card's text in the theme's
-- fonts (a heading marks itself with fs.codexHead = its size). The Codex's own rim is wider than the
-- old borders, so it is drawn A.CARD_PAD units outside the card: every card's text keeps clear of it.
A.CARD_PAD = 7
function A.cardChrome(h)
  if h.chromeFor ~= ns.themeVersion then
    h.chromeFor = ns.themeVersion
    local skinned = ns.skinSupport.backing(h, "Panel")
    local pad = A.kit() and A.CARD_PAD or 0
    h.blizz = A.backdrop(h, "tooltip", nil, nil, nil, pad)
    h.codexPad = pad -- (ns.placeByWindow leaves room for it)
    if h.SetClampRectInsets then h:SetClampRectInsets(-pad, pad, pad, -pad) end
    if not h.bg then
      h.bg = h:CreateTexture(nil, "BACKGROUND"); h.bg:SetAllPoints()
      h.edges = {}
      for i = 1, 4 do h.edges[i] = h:CreateTexture(nil, "BORDER") end
      h.edges[1]:SetPoint("TOPLEFT"); h.edges[1]:SetPoint("TOPRIGHT"); h.edges[1]:SetHeight(1)
      h.edges[2]:SetPoint("BOTTOMLEFT"); h.edges[2]:SetPoint("BOTTOMRIGHT"); h.edges[2]:SetHeight(1)
      h.edges[3]:SetPoint("TOPLEFT"); h.edges[3]:SetPoint("BOTTOMLEFT"); h.edges[3]:SetWidth(1)
      h.edges[4]:SetPoint("TOPRIGHT"); h.edges[4]:SetPoint("BOTTOMRIGHT"); h.edges[4]:SetWidth(1)
    end
    local flat = not h.blizz and not skinned
    h.bg:SetShown(flat)
    for _, e in ipairs(h.edges) do e:SetShown(flat) end
  end
  ns.skinSupport.fonts(h)
end

-- Paint a card in the theme (A.cardChrome first): its border or flat edges, the theme's glow along the
-- top (h.glow), the gold rim round its icon (h.ring) and its kicker (h.label). The external UI theme:
-- its panel, no glow, a black icon edge, the kicker in the accent. `fill`: the tooltip border's fill.
function A.paintCard(h, fill)
  A.cardChrome(h)
  if h.blizz then
    if h.SetBackdropColor and not A.kit() then
      h:SetBackdropColor(rgba(fill or { 0.03, 0.03, 0.05, 0.94 }))
      h:SetBackdropBorderColor(rgba(C.edge))
    end
  else
    h.bg:SetColorTexture(rgba(C.bg))
    for _, e in ipairs(h.edges) do e:SetColorTexture(rgba(C.edge)) end
  end
  if h.glow then
    h.glow:SetShown(not C.eui and not A.kit())
    ns.fade(h.glow, "VERTICAL", C.glow[1], C.glow[2], C.glow[3], 0, 0.25)
  end
  if h.ring then
    if C.eui then h.ring:SetColorTexture(0, 0, 0, 1) else h.ring:SetColorTexture(0.72, 0.58, 0.3, 0.95) end
  end
  if h.label then
    if C.eui then h.label:SetTextColor(rgba(C.accent)) else h.label:SetTextColor(rgba(C.gold)) end
  end
end

-- The gold title banner across the top edge of a dialog, with its title text. In the external UI
-- theme: no banner, the title in white in the window's top bar.
function A.header(parent, text, width)
  local h = parent:CreateTexture(nil, "ARTWORK")
  local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  if eui() then
    h:Hide()
    fs:SetPoint("TOP", 0, -6)
    fs:SetTextColor(1, 1, 1)
  elseif A.kit() then
    -- the brass title plate, engraved
    h:Hide()
    local plate = A.newSlice(parent, "ARTWORK", 0)
    local holder = CreateFrame("Frame", nil, parent)
    holder:SetSize(width or 320, 46)
    holder:SetPoint("TOP", 0, 24)
    plate.parent = holder
    plate:SetPiece("plaque")
    plate:Fit(holder)
    h.plate, h.holder = plate, holder
    fs = holder:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    fs:SetPoint("CENTER", holder, "CENTER", 0, 1)
    fs.codexHead, fs.codexFace = 15, "title"
    fs:SetFont(A.font("title") or ns.headFont(), 15, "")
    fs:SetTextColor(rgba(C.titleInk))
    fs:SetShadowOffset(1, -1)
    holder:EnableMouse(false)
  elseif A.set(h, "header") then
    h:SetSize(width or 320, 64)
    h:SetPoint("TOP", 0, 12)
    fs:SetPoint("TOP", h, "TOP", 0, -14)
    fs:SetTextColor(1, 0.82, 0)
  else
    h:Hide()
    fs:SetPoint("TOP", 0, -10)
    fs:SetTextColor(rgba(C.titleInk))
  end
  fs:SetText(text)
  return h, fs
end

----------------------------------------------------------------------------
-- Tooltips on hover
----------------------------------------------------------------------------

-- The Codex's own tooltip for its own words (an item, a spell or a player keeps the game's): the game's
-- template on a card of leather with a gold line. Without the art, or without the template, the game's.
local codexTip
function A.tip()
  if not A.kit() then return GameTooltip end
  if codexTip == nil then
    codexTip = false
    local ok, t = pcall(CreateFrame, "GameTooltip", "LevelingCodexTooltip", UIParent, "GameTooltipTemplate")
    if ok and type(t) == "table" and t.AddLine and t.SetOwner then
      codexTip = t
      if type(t.NineSlice) == "table" and t.NineSlice.SetAlpha then t.NineSlice:SetAlpha(0) end
      if t.SetBackdrop then pcall(t.SetBackdrop, t, nil) end
      t:SetFrameStrata("TOOLTIP")
    end
  end
  local t = codexTip
  if not t then return GameTooltip end
  if t.codexTheme ~= ns.themeVersion then
    t.codexTheme = ns.themeVersion
    A.skin(t, "card", { tile = A.hideTint("cover"), tileInset = 1 })
  end
  return t
end

-- The Codex's tooltip on `owner`, its title in the heading face: add lines, then Show.
function A.openTip(owner, anchor, title)
  local t = A.tip()
  t:SetOwner(owner, anchor or "ANCHOR_RIGHT")
  t:SetText(title, 1, 0.82, 0)
  if t == codexTip then
    local fs = t.TextLeft1 or _G.LevelingCodexTooltipTextLeft1
    if type(fs) == "table" and fs.SetFont then fs:SetFont(A.font("head") or ns.headFont(), 15, "") end
  end
  return t
end

function A.showTip(self)
  if not self.tipTitle or not GameTooltip then return end
  local GameTooltip = A.openTip(self, "ANCHOR_RIGHT", self.tipTitle)
  if self.tipText and self.tipText ~= "" then GameTooltip:AddLine(self.tipText, 1, 1, 1, true) end
  -- label / value rows: { left, right, leftColour, rightColour }, or { left } for a wrapped note
  for _, r in ipairs(self.tipRows or {}) do
    local lc, rc = r[3] or { 0.82, 0.82, 0.82 }, r[4] or { 1, 1, 1 }
    if r[2] and GameTooltip.AddDoubleLine then
      GameTooltip:AddDoubleLine(r[1], r[2], lc[1], lc[2], lc[3], rc[1], rc[2], rc[3])
    else
      GameTooltip:AddLine(r[2] and (r[1] .. "  " .. r[2]) or r[1], lc[1], lc[2], lc[3], true)
    end
  end
  GameTooltip:Show()
end
function A.hideTip()
  if codexTip then codexTip:Hide() end
  if GameTooltip then GameTooltip:Hide() end
end

local function hoverTips(b)
  if b.HookScript then
    b:HookScript("OnEnter", A.showTip)
    b:HookScript("OnLeave", A.hideTip)
  else
    b:SetScript("OnEnter", A.showTip); b:SetScript("OnLeave", A.hideTip)
  end
end

----------------------------------------------------------------------------
-- Buttons
----------------------------------------------------------------------------

-- The flat Codex button (fallback when the Blizzard template is missing).
function A.flatButton(b)
  b.bg = b:CreateTexture(nil, "BACKGROUND"); b.bg:SetAllPoints()
  b.edges = {}
  for i = 1, 4 do b.edges[i] = b:CreateTexture(nil, "BORDER") end
  b.edges[1]:SetPoint("TOPLEFT"); b.edges[1]:SetPoint("TOPRIGHT"); b.edges[1]:SetHeight(1)
  b.edges[2]:SetPoint("BOTTOMLEFT"); b.edges[2]:SetPoint("BOTTOMRIGHT"); b.edges[2]:SetHeight(1)
  b.edges[3]:SetPoint("TOPLEFT"); b.edges[3]:SetPoint("BOTTOMLEFT"); b.edges[3]:SetWidth(1)
  b.edges[4]:SetPoint("TOPRIGHT"); b.edges[4]:SetPoint("BOTTOMRIGHT"); b.edges[4]:SetWidth(1)
  -- external UI's buttons: a subtle white hover, a white label
  local hl = b:CreateTexture(nil, "HIGHLIGHT"); hl:SetAllPoints()
  if C.eui then hl:SetColorTexture(1, 1, 1, 0.1) else hl:SetColorTexture(C.accent[1], C.accent[2], C.accent[3], 0.16) end
  b.label = b:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  b.label:SetPoint("CENTER")
  b.SetLabel = function(self, s) self.label:SetText(s) end
  b.SetLook = function(self, on)
    self.bg:SetColorTexture(rgba(on and C.btnOn or C.btnOff))
    for _, e in ipairs(self.edges) do e:SetColorTexture(rgba(C.edge)) end
    self.label:SetTextColor(rgba(on and C.btnOnInk or (C.eui and C.light or C.gold)))
  end
  b:SetLook(false)
  ns.skinSupport.fonts(b)
  return b
end

-- The Codex's own button: tooled leather in a brass rim (hover lights it, a press sinks it); a lit one
-- (a chosen option, a page's main action) is polished brass with dark ink. b.look = { up, over, down }.
local LOOKS = {
  hide  = { "btn", "btnOver", "btnDown" },
  gold  = { "gold", "goldOver", "goldDown" },
  slip  = { "slip", "slip", "slip" },
  quiet = { "quiet", "quietOver", "quiet" },
}
local function paintState(b)
  local look = LOOKS[b.codexLook or "hide"]
  local i = b.codexHeld and 3 or b.codexOver and 2 or 1
  b.skin:SetPiece(look[i])
  local ink = b.codexInk
  if ink then b.label:SetTextColor(rgba(ink)) end
  if ink and b.chevron then b.chevron:SetVertexColor(rgba(ink)) end
end

-- "Next >", "< Back" and a bare ">" on one of the Codex's buttons: the arrow is drawn, not typed.
-- b.codexText keeps the words as they were written.
local function setLabel(b, s)
  b.codexText = nil
  local text, dir = s, nil
  if type(s) == "string" then
    if s == ">" or s:sub(-2) == " >" then text, dir = s:sub(1, -3), 1
    elseif s == "<" or s:sub(1, 2) == "< " then text, dir = s:sub(3), -1 end
  end
  local c = b.chevron
  if not dir then
    if c then c:Hide() end
    b.label:SetPoint("CENTER")
    b.label:SetText(s)
    return
  end
  if not c then
    c = b:CreateTexture(nil, "OVERLAY")
    c:SetSize(11, 11)
    b.chevron = c
  end
  b.codexText = s
  A.setPiece(c, "chev", b.codexInk)
  if dir < 0 then
    local l, r, t, d = A.pieceCoords("chev")
    c:SetTexCoord(r, l, t, d)
  end
  b.label:SetPoint("CENTER", text == "" and 0 or -7 * dir, 0)
  b.label:SetText(text)
  c:ClearAllPoints()
  if text == "" then c:SetPoint("CENTER", b, "CENTER", 0, 0)
  else c:SetPoint(dir > 0 and "LEFT" or "RIGHT", b.label, dir > 0 and "RIGHT" or "LEFT", 4 * dir, 0) end
  c:Show()
end
function A.setLook(b, look, ink)
  b.codexLook, b.codexInk = look, ink
  paintState(b)
end
function A.kitButton(parent, w, h, label)
  local b = CreateFrame("Button", nil, parent)
  b:SetSize(w or 100, h or 22)
  b.skin = A.newSlice(b, "BACKGROUND", 0)
  b.skin:SetPiece("btn")
  b.skin:Fit(b)
  b.label = b:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  b.label:SetPoint("CENTER")
  if b.SetFontString then pcall(b.SetFontString, b, b.label) end
  b.SetLabel = setLabel
  b.SetText = setLabel
  b.GetText = function(self) return self.codexText or self.label:GetText() end
  b.GetFontString = function(self) return self.label end
  b.SetLook = function(self, on)
    self.codexOver, self.codexHeld = nil, nil
    if on then A.setLook(self, "gold", C.brassInk) else A.setLook(self, "hide", C.btnInk) end
  end
  b:SetScript("OnEnter", function(self) self.codexOver = true; paintState(self) end)
  b:SetScript("OnLeave", function(self) self.codexOver, self.codexHeld = nil, nil; paintState(self) end)
  b:SetScript("OnMouseDown", function(self)
    if self.IsEnabled and not self:IsEnabled() then return end
    self.codexHeld = true; paintState(self)
  end)
  b:SetScript("OnMouseUp", function(self) self.codexHeld = nil; paintState(self) end)
  b:SetScript("OnDisable", function(self) self.skin:SetDesaturated(true); self.label:SetAlpha(0.45); if self.chevron then self.chevron:SetAlpha(0.45) end end)
  b:SetScript("OnEnable", function(self) self.skin:SetDesaturated(false); self.label:SetAlpha(1); if self.chevron then self.chevron:SetAlpha(1) end end)
  b:SetLook(false)
  if label then b:SetLabel(label) end
  return b
end

-- The red Blizzard panel button (the flat button in the external UI theme). SetLabel(text);
-- SetLook(on) keeps a chosen option lit.
function A.button(parent, w, h, themed)
  if A.kit() then
    note("panel button", "Codex")
    local b = A.kitButton(parent, w, h)
    hoverTips(b)
    return b
  end
  local ok, b = false, nil
  if not themed and not eui() then ok, b = pcall(CreateFrame, "Button", nil, parent, "UIPanelButtonTemplate") end
  if ok and b then
    note("panel button", "ok")
    b.SetLabel = function(self, s) self:SetText(s) end
    b.SetLook = function(self, on)
      if on and self.LockHighlight then self:LockHighlight() elseif self.UnlockHighlight then self:UnlockHighlight() end
      local fs = self.GetFontString and self:GetFontString()
      if fs then
        if on then fs:SetTextColor(1, 1, 1) else fs:SetTextColor(1, 0.82, 0) end
      end
    end
  else
    if not themed then note("panel button", eui() and "external UI" or "fallback") end
    b = A.flatButton(CreateFrame("Button", nil, parent))
  end
  b:SetSize(w or 100, h or 22)
  hoverTips(b)
  return b
end

-- One choice in a row of segments (Window.lua's U.segments). SetLook(true): the red panel button,
-- kept lit, with a 1 px gold inner edge, a gold label and the check box's tick at its left;
-- SetLook(false): a flat dim plate (C.btnOff) with a soft grey label, so it never reads as a
-- disabled button. Where the template has no Left/Middle/Right art to hide, unlit is dimmed.
function A.segment(parent)
  if A.kit() then
    -- the Codex's own: a sunk leather label, and the chosen one a slip of vellum written in ink
    local b = A.button(parent, 100, 24)
    b.panelArt, b.goldEdges = {}, {}
    b.SetLook = function(self, on)
      self.codexOver, self.codexHeld = nil, nil
      local paper = self.codexPaper -- on a sheet: the choices are slips in ink, the chosen one leather
      self.skin:SetAlpha(paper and not on and 0.5 or 1)
      if paper then
        if on then A.setLook(self, "hide", C.btnInk) else A.setLook(self, "slip", C.slipInk) end
        if self.label.SetShadowOffset then self.label:SetShadowOffset(on and 1 or 0, on and -1 or 0) end
        return
      end
      if on then A.setLook(self, "slip", C.slipInk) else A.setLook(self, "quiet", C.light) end
      if self.label.SetShadowOffset then self.label:SetShadowOffset(on and 0 or 1, on and 0 or -1) end
    end
    b:SetLook(false)
    return b
  end
  local b = A.button(parent, 100, 24)
  local base = b.SetLook
  b.panelArt = {}
  for _, k in ipairs({ "Left", "Middle", "Right" }) do
    if type(b[k]) == "table" and b[k].SetAlpha then b.panelArt[#b.panelArt + 1] = b[k] end
  end
  if #b.panelArt > 0 then
    b.plate = b:CreateTexture(nil, "BACKGROUND", nil, 1)
    b.plate:SetPoint("TOPLEFT", 1, -1)
    b.plate:SetPoint("BOTTOMRIGHT", -1, 1)
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    hl:SetColorTexture(C.accent[1], C.accent[2], C.accent[3], 0.16)
  elseif b.bg then
    b.plate = b.bg -- the flat button: its fill is the plate (C.btnOff unlit, C.btnOn lit)
  end
  -- the lit choice's inner edge and label: gold, or the accent in the external UI theme (no tick there)
  local litInk = C.eui and { C.accent[1], C.accent[2], C.accent[3], 1 } or { 1, 0.82, 0, 1 }
  b.goldEdges = {}
  for i = 1, 4 do
    local e = b:CreateTexture(nil, "OVERLAY")
    e:SetColorTexture(rgba(litInk))
    e:Hide()
    b.goldEdges[i] = e
  end
  local e = b.goldEdges
  e[1]:SetPoint("TOPLEFT", 2, -2); e[1]:SetPoint("TOPRIGHT", -2, -2); e[1]:SetHeight(1)
  e[2]:SetPoint("BOTTOMLEFT", 2, 2); e[2]:SetPoint("BOTTOMRIGHT", -2, 2); e[2]:SetHeight(1)
  e[3]:SetPoint("TOPLEFT", 2, -2); e[3]:SetPoint("BOTTOMLEFT", 2, 2); e[3]:SetWidth(1)
  e[4]:SetPoint("TOPRIGHT", -2, -2); e[4]:SetPoint("BOTTOMRIGHT", -2, 2); e[4]:SetWidth(1)
  if not C.eui and A.hasFile(A.FILES.checkTick) then
    b.tick = b:CreateTexture(nil, "OVERLAY")
    b.tick:SetSize(14, 14)
    b.tick:SetPoint("LEFT", 4, 0)
    b.tick:SetTexture(A.FILES.checkTick)
    b.tick:Hide()
  end
  b.SetLook = function(self, on)
    base(self, on)
    if #self.panelArt > 0 then
      for _, t in ipairs(self.panelArt) do t:SetAlpha(on and 1 or 0) end
      self.plate:SetColorTexture(rgba(C.btnOff))
      self.plate:SetShown(not on)
      self:SetAlpha(1)
    else
      self:SetAlpha((on or self.plate) and 1 or 0.6)
    end
    local fs = self.label or (self.GetFontString and self:GetFontString())
    -- the tick only when the label still fits beside it: a narrow choice ("Auto", "1m") keeps its
    -- label centred inside the button and shows it lit by the gold edge alone
    local roomy = self.tick and true or false
    if roomy and fs and fs.GetStringWidth then
      local bw = tonumber(self.GetWidth and self:GetWidth()) or 0
      local sw = tonumber(fs:GetStringWidth()) or 0
      roomy = bw <= 0 or sw + 2 * 20 <= bw
    end
    if fs then
      if on then fs:SetTextColor(litInk[1], litInk[2], litInk[3]) else fs:SetTextColor(0.75, 0.75, 0.75) end
      -- clear of the tick, which sits at the left edge of a lit choice
      if fs.ClearAllPoints and fs.SetPoint then
        fs:ClearAllPoints()
        fs:SetPoint("CENTER", self, "CENTER", (on and roomy) and 9 or 0, 0)
      end
    end
    for _, edge in ipairs(self.goldEdges) do edge:SetShown(on and true or false) end
    if self.tick then self.tick:SetShown((on and roomy) and true or false) end
  end
  b:SetLook(false)
  return b
end

-- The step window's buttons, in the theme's colours (Repaint() after a theme switch).
-- A small icon button: Blizzard's art alone (it has its own frame) with a hover glow; without the
-- art, a short label on a flat dark plate.
-- In the external UI theme the back arrow and the close art are external UI's page and close buttons.
function A.iconButton(parent, file, fallback)
  local b = CreateFrame("Button", nil, parent)
  b:SetSize(28, 24)
  local skin = eui() and ((file == A.FILES.prevUp and "PageButton") or (file == A.FILES.closeUp and "CloseButton"))
  if skin and ns.skinSupport.call(skin, b, "<") then
    hoverTips(b)
    b.Repaint = function() end
    return b
  end
  local stud = A.kit() and ((file == A.FILES.prevUp and "prev") or (file == A.FILES.nextUp and "next")
    or (file == A.FILES.closeUp and "close") or (file == A.FILES.minusUp and "minus") or (file == A.FILES.plusUp and "plus"))
  if stud then
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetSize(24, 24)
    b.icon:SetPoint("CENTER")
    A.setPiece(b.icon, stud)
    b.codexStud = true
  elseif A.hasFile(file) then
    if A.kit() then
      b.skin = A.newSlice(b, "BACKGROUND", 0)
      b.skin:SetPiece("btn")
      b.skin:Fit(b)
    end
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetSize(18, 18)
    b.icon:SetPoint("CENTER")
    b.icon:SetTexture(file)
  else
    b.bg = b:CreateTexture(nil, "BACKGROUND")
    b.bg:SetAllPoints()
    b.label = b:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    b.label:SetPoint("CENTER")
    b.label:SetText(fallback)
  end
  local hl = b:CreateTexture(nil, "HIGHLIGHT")
  hl:SetAllPoints()
  if A.kit() then A.setPiece(hl, "glow", { 1, 0.9, 0.65, 0.35 }); hl:SetBlendMode("ADD")
  else hl:SetColorTexture(1, 1, 1, 0.12) end
  -- the plus and minus of a switch, the arrow: the art of the state it shows (a file role)
  b.SetArt = function(self, role)
    local piece = role == "plusUp" and "plus" or role == "minusUp" and "minus"
    if self.codexStud and piece then A.setPiece(self.icon, piece)
    elseif self.icon and A.hasFile(A.FILES[role]) then self.icon:SetTexture(A.FILES[role]) end
  end
  b.Repaint = function(self)
    if self.skin then self.skin:SetPiece("btn") end
    if self.bg then self.bg:SetColorTexture(rgba(C.btnOff)) end
    if self.label then self.label:SetTextColor(rgba(C.gold)) end
  end
  b:Repaint()
  hoverTips(b)
  return b
end

-- A raised face for the step window's Next step and its offers. SetLabel(text, arrow) can add a ">".
function A.primaryButton(parent)
  if A.kit() then
    local b = A.kitButton(parent, 120, 24)
    b.SetLabel = function(self, text, arrow) setLabel(self, arrow and (text .. " >") or text) end
    b.Repaint = function(self)
      if not A.kit() then self.skin:SetPiece("gold") end
      self:SetLook(true)
      ns.skinSupport.fonts(self)
    end
    b:Repaint()
    hoverTips(b)
    return b
  end
  local b = CreateFrame("Button", nil, parent)
  b:SetSize(120, 24)
  b.rim = b:CreateTexture(nil, "BACKGROUND")
  b.rim:SetAllPoints()
  b.fill = b:CreateTexture(nil, "BORDER")
  b.fill:SetPoint("TOPLEFT", 1, -1)
  b.fill:SetPoint("BOTTOMRIGHT", -1, 2)
  b.shade = b:CreateTexture(nil, "ARTWORK")
  b.shade:SetAllPoints(b.fill)
  ns.fade(b.shade, "VERTICAL", 0, 0, 0, 0.28, 0)
  b.bevel = b:CreateTexture(nil, "ARTWORK", nil, 1)
  b.bevel:SetPoint("TOPLEFT", 1, -1)
  b.bevel:SetPoint("TOPRIGHT", -1, -1)
  b.bevel:SetHeight(1)
  b.bevel:SetColorTexture(1, 1, 1, 0.35)
  b.label = b:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  b.label:SetPoint("CENTER")
  local hl = b:CreateTexture(nil, "HIGHLIGHT")
  hl:SetAllPoints(b.fill)
  hl:SetColorTexture(1, 1, 1, 0.12)
  local pressed = b:CreateTexture(nil, "ARTWORK", nil, 2)
  pressed:SetAllPoints(b.fill)
  pressed:SetColorTexture(0, 0, 0, 0.24)
  pressed:Hide()
  ns.try(b.SetPushedTexture, b, pressed)
  b.SetLabel = function(self, text, arrow) self.label:SetText(arrow and (text .. " >") or text) end
  b.Repaint = function(self)
    self.rim:SetColorTexture(rgba(C.edgeSoft))
    self.fill:SetColorTexture(rgba(C.btnOn))
    self.label:SetTextColor(rgba(C.btnOnInk))
    ns.skinSupport.fonts(self)
  end
  b:Repaint()
  hoverTips(b)
  return b
end

-- Spellbook page arrows (prev / next), or a small panel button with < / >; external UI's page buttons
-- in its theme.
function A.arrow(parent, dir)
  local up, down = A.FILES[dir .. "Up"], A.FILES[dir .. "Down"]
  if eui() then
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(26, 22)
    if ns.skinSupport.call("PageButton", b, dir == "prev" and "<" or ">") then
      b.codexLabel = dir == "prev" and "<" or ">"
      note("page arrows", "external UI")
      hoverTips(b)
      return b
    end
    b:Hide()
  elseif A.kit() then
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(28, 28)
    b.tex = b:CreateTexture(nil, "ARTWORK"); b.tex:SetAllPoints(); A.setPiece(b.tex, dir)
    local glow = b:CreateTexture(nil, "HIGHLIGHT"); glow:SetAllPoints()
    A.setPiece(glow, "glow", { 1, 0.9, 0.65, 0.4 }); glow:SetBlendMode("ADD")
    b:SetScript("OnMouseDown", function(self) self.tex:SetVertexColor(0.7, 0.7, 0.7) end)
    b:SetScript("OnMouseUp", function(self) self.tex:SetVertexColor(1, 1, 1) end)
    b.codexLabel = dir == "prev" and "<" or ">"
    note("page arrows", "Codex")
    hoverTips(b)
    return b
  elseif A.hasFile(up) and A.hasFile(down) then
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(28, 28)
    b.tex = b:CreateTexture(nil, "ARTWORK"); b.tex:SetAllPoints(); b.tex:SetTexture(up)
    local glow = b:CreateTexture(nil, "HIGHLIGHT"); glow:SetAllPoints()
    if A.hasFile(A.FILES.squareGlow) then glow:SetTexture(A.FILES.squareGlow); glow:SetBlendMode("ADD")
    else glow:SetColorTexture(1, 1, 1, 0.15) end
    b:SetScript("OnMouseDown", function(self) self.tex:SetTexture(down) end)
    b:SetScript("OnMouseUp", function(self) self.tex:SetTexture(up) end)
    b.codexLabel = dir == "prev" and "<" or ">"
    note("page arrows", "ok")
    hoverTips(b)
    return b
  end
  note("page arrows", "missing")
  local b = A.button(parent, 26, 22)
  b:SetLabel(dir == "prev" and "<" or ">")
  b.codexLabel = dir == "prev" and "<" or ">"
  return b
end

-- The game's close button in the Codex's brass (it keeps the template's own click).
function A.dressClose(b)
  if not A.kit() or not b then return end
  b:SetSize(26, 26)
  for _, get in ipairs({ "GetNormalTexture", "GetPushedTexture", "GetHighlightTexture", "GetDisabledTexture" }) do
    local ok, t = ns.try(b[get], b)
    if ok and type(t) == "table" and t.SetAlpha then t:SetAlpha(0) end
  end
  local t = b:CreateTexture(nil, "ARTWORK"); t:SetAllPoints(); A.setPiece(t, "close")
  local glow = b:CreateTexture(nil, "HIGHLIGHT"); glow:SetAllPoints()
  A.setPiece(glow, "glow", { 1, 0.9, 0.65, 0.45 }); glow:SetBlendMode("ADD")
end

-- A scroll frame's bar in the Codex's look: a groove in the leather, a brass thumb, no arrow art. Only
-- the art changes; the template's bar and its scripts stay.
function A.dressScroll(scroll)
  if not A.kit() or type(scroll) ~= "table" then return end
  local bar = scroll.ScrollBar
  if type(bar) ~= "table" or not bar.CreateTexture then return end
  local function clear(b)
    for _, get in ipairs({ "GetNormalTexture", "GetPushedTexture", "GetDisabledTexture", "GetHighlightTexture" }) do
      local ok, t = ns.try(b[get], b)
      if ok and type(t) == "table" and t.SetAlpha then t:SetAlpha(0) end
    end
  end
  for _, key in ipairs({ "ScrollUpButton", "ScrollDownButton" }) do
    if type(bar[key]) == "table" then clear(bar[key]) end
  end
  local groove = A.newSlice(bar, "BACKGROUND", 0)
  groove:SetPiece("groove")
  groove:Fit(bar)
  local ok, thumb = ns.try(bar.GetThumbTexture, bar)
  if ok and type(thumb) == "table" and thumb.SetTexture then
    thumb:SetSize(14, 40)
    A.setPiece(thumb, "thumb")
  end
end

-- A check box with its label on the right (the whole label is clickable).
function A.check(parent)
  local ok, cb = false, nil
  if not A.kit() then ok, cb = pcall(CreateFrame, "CheckButton", nil, parent, "UICheckButtonTemplate") end
  if A.kit() then
    note("check box", "Codex")
    cb = CreateFrame("CheckButton", nil, parent)
    cb.box = cb:CreateTexture(nil, "BACKGROUND"); cb.box:SetAllPoints(); A.setPiece(cb.box, "checkOff")
    cb.mark = cb:CreateTexture(nil, "ARTWORK"); cb.mark:SetAllPoints(); A.setPiece(cb.mark, "checkOn")
    if cb.SetCheckedTexture then pcall(cb.SetCheckedTexture, cb, cb.mark) end
    local hl = cb:CreateTexture(nil, "HIGHLIGHT"); hl:SetAllPoints()
    A.setPiece(hl, "glow", { 1, 0.9, 0.65, 0.35 }); hl:SetBlendMode("ADD")
    cb.SetLook = function(self, on)
      if self.SetChecked then self:SetChecked(on and true or false) end
      self.mark:SetShown(on and true or false)
    end
    -- on a sheet of paper the box is drawn in ink
    cb.SetPaper = function(self, paper)
      paper = paper and true or false
      if self.onPaper == paper then return end
      self.onPaper = paper
      A.setPiece(self.box, paper and "tickOff" or "checkOff")
      A.setPiece(self.mark, paper and "tickOn" or "checkOn")
    end
  elseif ok and cb then
    note("check box", "ok")
    for _, k in ipairs({ "text", "Text" }) do
      if type(cb[k]) == "table" and cb[k].SetText then cb[k]:SetText("") end
    end
    cb.SetLook = function(self, on) self:SetChecked(on and true or false) end
    if eui() then ns.skinSupport.call("Checkbox", cb) end -- its dark box and accent tick
  else
    note("check box", "fallback")
    cb = CreateFrame("CheckButton", nil, parent)
    cb.box = cb:CreateTexture(nil, "BACKGROUND"); cb.box:SetPoint("TOPLEFT", 4, -4); cb.box:SetPoint("BOTTOMRIGHT", -4, 4)
    cb.box:SetColorTexture(rgba(C.btnOff))
    cb.mark = cb:CreateTexture(nil, "ARTWORK"); cb.mark:SetPoint("TOPLEFT", 8, -8); cb.mark:SetPoint("BOTTOMRIGHT", -8, 8)
    cb.mark:SetColorTexture(rgba(C.eui and C.accent or C.btnOn))
    cb.SetLook = function(self, on)
      if self.SetChecked then self:SetChecked(on and true or false) end
      self.mark:SetShown(on and true or false)
    end
  end
  cb:SetSize(26, 26)
  cb.label = cb:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  cb.label:SetPoint("LEFT", cb, "RIGHT", 2, 1)
  cb.SetLabel = function(self, s)
    self.label:SetText(s)
    if self.SetHitRectInsets then pcall(self.SetHitRectInsets, self, 0, -(self.label:GetStringWidth() + 8), 0, 0) end
  end
  ns.skinSupport.fonts(cb)
  hoverTips(cb)
  return cb
end

-- A character-sheet tab hanging below a frame. SetSelected(on).
-- The inactive art fills its 32 px file; the active art is the top 35 of a 64 px file and sits
-- 3 px lower, as in the game's CharacterFrameTabButtonTemplate.
local TAB_X = { { 0, 0.15625 }, { 0.15625, 0.84375 }, { 0.84375, 1 } }
local TAB_BOTTOM = { inactive = 1, active = 0.546875 }
-- The Codex footer uses full-width plates without the character-sheet art's transparent ends.
function A.dockedTab(parent, text)
  local b = CreateFrame("Button", nil, parent)
  b:SetHeight(28)
  b.label = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  b.label:SetPoint("CENTER")
  b.label:SetText(text)

  if A.kit() then
    -- an index tab hanging from the page's foot: leather, the open one vellum pulled forward
    b.skin = A.newSlice(b, "BACKGROUND", 0)
    b.skin:SetPiece("tabOff")
    b.skin:Fit(b)
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    A.setPiece(hl, "glow", { 1, 0.9, 0.65, 0.22 }); hl:SetBlendMode("ADD")
    function b:SetSelected(on)
      self.skin:SetPiece(on and "tabOn" or "tabOff")
      self.skin:Fit(self, 1, 0, on and 1 or 0)
      self.label:SetTextColor(rgba(on and C.slipInk or C.gold))
      self.label:SetShadowOffset(on and 0 or 1, on and 0 or -1)
    end
    return b
  end
  local bg = b:CreateTexture(nil, "BACKGROUND")
  bg:SetAllPoints()
  local line = b:CreateTexture(nil, "ARTWORK")
  line:SetPoint("TOPLEFT")
  line:SetPoint("TOPRIGHT")
  line:SetHeight(2)
  local hover = b:CreateTexture(nil, "HIGHLIGHT")
  hover:SetAllPoints()
  hover:SetColorTexture(1, 1, 1, 0.10)
  function b:SetSelected(on)
    bg:SetColorTexture(rgba(on and C.btnOn or C.panel))
    line:SetColorTexture(rgba(on and C.accent or C.edgeSoft))
    b.label:SetTextColor(rgba(on and C.btnOnInk or C.light))
  end
  return b
end

function A.tab(parent, text)
  local b = CreateFrame("Button", nil, parent)
  b:SetHeight(32)
  b.label = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  b.label:SetText(text)
  local w = math.max(64, b.label:GetStringWidth() + 36)
  b:SetWidth(w)
  local art = A.hasFile(A.FILES.tabActive) and A.hasFile(A.FILES.tabInactive)
  if eui() then
    -- external UI's tab: a flat plate, the accent underlined under the chosen one, a white hover
    note("tabs", "external UI")
    ns.skinSupport.fonts(b)
    b.plate = b:CreateTexture(nil, "BACKGROUND")
    b.plate:SetPoint("TOPLEFT", 1, -6); b.plate:SetPoint("BOTTOMRIGHT", -1, 0)
    b.plate:SetColorTexture(rgba(C.btnOff))
    b.line = b:CreateTexture(nil, "ARTWORK")
    b.line:SetPoint("BOTTOMLEFT", 1, 0); b.line:SetPoint("BOTTOMRIGHT", -1, 0); b.line:SetHeight(2)
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetPoint("TOPLEFT", 1, -6); hl:SetPoint("BOTTOMRIGHT", -1, 0)
    hl:SetColorTexture(1, 1, 1, 0.08)
    b.SetSelected = function(self, on)
      self.line:SetColorTexture(rgba(C.accent))
      self.line:SetShown(on and true or false)
      self.plate:SetAlpha(on and 1 or 0.75)
      self.label:ClearAllPoints(); self.label:SetPoint("CENTER", self, "CENTER", 0, -3)
      self.label:SetTextColor(rgba(on and C.light or C.dim))
    end
  elseif art then
    note("tabs", "ok")
    b.parts = {}
    for i = 1, 3 do b.parts[i] = b:CreateTexture(nil, "BACKGROUND") end
    -- hover glow: a band around the label (as in the game's tab template), never on the selected tab
    local glow = b:CreateTexture(nil, "HIGHLIGHT")
    glow:SetPoint("LEFT", b.label, "LEFT", -12, 0); glow:SetPoint("RIGHT", b.label, "RIGHT", 12, 0)
    glow:SetHeight(26)
    if A.hasFile(A.FILES.tabGlow) then glow:SetTexture(A.FILES.tabGlow); glow:SetBlendMode("ADD")
    else glow:SetColorTexture(1, 0.82, 0, 0.12) end
    b.glow = glow
    b.SetSelected = function(self, on)
      self.glow:SetShown(not on)
      local L, M, R = self.parts[1], self.parts[2], self.parts[3]
      local file = on and A.FILES.tabActive or A.FILES.tabInactive
      local bottom = on and TAB_BOTTOM.active or TAB_BOTTOM.inactive
      for i, t in ipairs(self.parts) do
        t:SetTexture(file)
        t:SetTexCoord(TAB_X[i][1], TAB_X[i][2], 0, bottom)
        t:ClearAllPoints()
      end
      local dy, h = on and -3 or 0, on and 35 or 32
      L:SetSize(20, h); L:SetPoint("BOTTOMLEFT", self, "BOTTOMLEFT", 0, dy)
      R:SetSize(20, h); R:SetPoint("BOTTOMRIGHT", self, "BOTTOMRIGHT", 0, dy)
      M:SetPoint("TOPLEFT", L, "TOPRIGHT"); M:SetPoint("BOTTOMRIGHT", R, "BOTTOMLEFT")
      self.label:ClearAllPoints()
      self.label:SetPoint("CENTER", self, "CENTER", 0, on and -3 or 2)
      if on then self.label:SetTextColor(1, 1, 1) else self.label:SetTextColor(1, 0.82, 0) end
    end
  else
    note("tabs", "fallback")
    b.line = b:CreateTexture(nil, "ARTWORK")
    b.line:SetPoint("TOPLEFT", 6, 0); b.line:SetPoint("TOPRIGHT", -6, 0); b.line:SetHeight(2)
    local hl = b:CreateTexture(nil, "HIGHLIGHT"); hl:SetAllPoints(); hl:SetColorTexture(C.accent[1], C.accent[2], C.accent[3], 0.08)
    b.SetSelected = function(self, on)
      self.line:SetColorTexture(rgba(C.edge))
      self.line:SetShown(on)
      self.label:ClearAllPoints(); self.label:SetPoint("CENTER")
      self.label:SetTextColor(rgba(on and C.gold or C.dim))
    end
  end
  b:SetSelected(false)
  return b
end

----------------------------------------------------------------------------
-- Portrait: the class icon in a round gold-rimmed frame, like the game's own windows.
----------------------------------------------------------------------------

local function disc(parent, layer, sub, size, r, g, b)
  local t = parent:CreateTexture(nil, layer, nil, sub)
  t:SetSize(size, size)
  if SetPortraitToTexture and A.hasFile(A.FILES.white) and pcall(SetPortraitToTexture, t, A.FILES.white) then
    t:SetVertexColor(r, g, b)
    return t, true
  end
  t:SetColorTexture(r, g, b, 1)
  return t, false
end

-- Your face in a brass medallion (the class icon where the client can't draw it): `size` across.
function A.medallion(parent, size, token)
  if not A.kit() then return A.portrait(parent, size, token) end
  local holder = CreateFrame("Frame", nil, parent)
  holder:SetSize(size, size)
  local back = holder:CreateTexture(nil, "BACKGROUND")
  back:SetSize(size * 0.70, size * 0.70); back:SetPoint("CENTER")
  if A.hasFile(A.FILES.circle) then back:SetTexture(A.FILES.circle); back:SetVertexColor(0.05, 0.07, 0.08) else back:SetColorTexture(0.05, 0.07, 0.08) end
  local icon = holder:CreateTexture(nil, "ARTWORK")
  icon:SetSize(size * 0.68, size * 0.68); icon:SetPoint("CENTER")
  holder.icon = icon
  local coords = type(CLASS_ICON_TCOORDS) == "table" and CLASS_ICON_TCOORDS[string.upper(token or "WARRIOR")]
  local function paint()
    if type(SetPortraitTexture) == "function" and pcall(SetPortraitTexture, icon, "player") then
      icon:SetTexCoord(0, 1, 0, 1)
    elseif coords and A.hasFile(A.FILES.classCircles) then
      icon:SetTexture(A.FILES.classCircles)
      icon:SetTexCoord(coords[1] + 0.02, coords[2] - 0.02, coords[3] + 0.02, coords[4] - 0.02)
    else
      icon:SetSize(size * 0.5, size * 0.5)
      ns.setIcon(icon, "classicon_" .. string.lower(token or "warrior"))
      icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    end
  end
  holder.Paint = paint
  paint()
  local ring = holder:CreateTexture(nil, "OVERLAY")
  ring:SetAllPoints()
  A.setPiece(ring, "medallion")
  note("portrait", "medallion")
  return holder
end

function A.portrait(parent, size, token)
  token = string.upper(token or "WARRIOR")
  local holder = CreateFrame("Frame", nil, parent)
  holder:SetSize(size + 8, size + 8)
  local icon = holder:CreateTexture(nil, "ARTWORK")
  holder.icon = icon
  -- 1. the game's round class icons (with their own ring), as on the character select screen
  local coords = type(CLASS_ICON_TCOORDS) == "table" and CLASS_ICON_TCOORDS[token]
  if coords and A.set(icon, "classCircles", { coords[1], coords[2], coords[3], coords[4] }) then
    icon:SetSize(size + 8, size + 8); icon:SetPoint("CENTER")
    note("portrait", "class circle")
    return holder
  end
  -- 2. the class icon made round, on a gold disc
  local path = "Interface\\Icons\\classicon_" .. string.lower(token)
  local rim, round = disc(holder, "BORDER", 0, size + 6, 0.95, 0.76, 0.26)
  local inner = disc(holder, "BORDER", 1, size + 2, 0.08, 0.05, 0.02)
  rim:SetPoint("CENTER"); inner:SetPoint("CENTER")
  icon:SetSize(size, size); icon:SetPoint("CENTER")
  if round and A.hasFile(path) and pcall(SetPortraitToTexture, icon, path) then
    note("portrait", "round icon")
    return holder
  end
  -- 3. a square icon with the same thin gold rim and black edge as every other icon
  rim:SetColorTexture(0.72, 0.58, 0.3, 0.95); rim:SetSize(size + 2, size + 2)
  inner:SetColorTexture(0, 0, 0, 1); inner:SetSize(size, size)
  icon:SetSize(size - 2, size - 2)
  ns.setIcon(icon, "classicon_" .. string.lower(token))
  icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  note("portrait", "square icon")
  return holder
end

-- Lines for /codex debug.
function A.reportLines()
  local keys = {}
  for k in pairs(A.report) do keys[#keys + 1] = k end
  table.sort(keys)
  local out = {}
  for _, k in ipairs(keys) do out[#out + 1] = k .. ": " .. A.report[k] end
  return out
end

-- Book artwork shared by Journey and Max Level Prep.
do
  local ART = "Interface\\AddOns\\LevelingCodex\\media\\"

  -- Draw layers inside the book (BACKGROUND sublevels; the pages' own drawing sits at 0 and above):
  local L_LEATHER, L_GRAIN, L_STACK, L_PAPER, L_FIBRE, L_SHADE = -8, -7, -6, -5, -4, -3

  -- One of the book's art files at (x, y, w, h), tinted; false (and hidden) when the file is missing.
  -- tile repeats a 256 px file at its own size; coords = { l, r, t, b }.
  local function art(U, file, x, y, w, h, color, sub, tile, coords)
    if ns.C.eui then return false end
    local t = U.rect(x, y, w, h, color, nil, sub, "journeyArt")
    local ok = t:SetTexture(ART .. file, tile and "REPEAT" or nil, tile and "REPEAT" or nil)
    if ok == false then t:Hide(); return false end
    if tile then t:SetTexCoord(0, w / 256, 0, h / 256)
    elseif coords then t:SetTexCoord(coords[1], coords[2], coords[3], coords[4])
    else t:SetTexCoord(0, 1, 0, 1) end
    t:SetVertexColor(color[1], color[2], color[3], color[4] or 1)
    return t
  end

  -- A 1 px frame round (x, y, w, h).
  local function frame(U, x, y, w, h, c, sub)
    U.rect(x, y, w, 1, c, "border", sub); U.rect(x, y + h - 1, w, 1, c, "border", sub)
    U.rect(x, y, 1, h, c, "border", sub); U.rect(x + w - 1, y, 1, h, c, "border", sub)
  end

  -- The page's inks: what a dark card wrote in light colours writes in ink on parchment. external UI's
  -- "parchment" is a dark panel with light ink, so there the light colours stay.
  local function palette(C)
    local P = setmetatable({ book = true }, { __index = C })
    local ink, soft = C.ink or C.light, C.inkSoft or C.dim
    if not C.eui then
      -- every theme's book is old paper in sepia ink, so the pages read as a journal and not a form
      P.parch = { 0.92, 0.85, 0.7, 1 }
      ink, soft = { 0.22, 0.14, 0.07 }, { 0.43, 0.31, 0.18 }
      P.ink, P.inkSoft = ink, soft
      P.gold = { 0.50, 0.28, 0.06, 1 }
      P.green = { 0.12, 0.42, 0.12 }
      P.accent = { 0.45, 0.2, 0.1, 1 }
    end
    P.light, P.dim = ink, soft
    P.edge = { ink[1], ink[2], ink[3], 0.45 }
    P.edgeSoft = { ink[1], ink[2], ink[3], 0.22 }
    P.wash = { ink[1], ink[2], ink[3], 0.1 }
    return P
  end

  -- The flourish under a heading, centred in w (a rule and a diamond without the art).
  -- A whole piece at (x, y, w, h) in the page, tinted; flips = mirror it (corners). nil without the art.
  local function piece(U, name, x, y, w, h, color, layer, sub, flipX, flipY)
    if not A.kit() then return nil end
    local t = U.rect(x, y, w, h, color or { 1, 1, 1, 1 }, layer, sub, "kit")
    A.setPiece(t, name, color)
    if flipX or flipY then
      local l, r, tp, b = A.pieceCoords(name)
      if flipX then l, r = r, l end
      if flipY then tp, b = b, tp end
      t:SetTexCoord(l, r, tp, b)
    end
    return t
  end
  A.piece = piece

  -- An engraved scene in ink (or gold on leather), `w` wide and half as tall; top and bottom (0 to 1) keep
  -- only that band of it. nil without the art.
  local function plate(U, name, x, y, w, color, layer, sub, top, bottom)
    local at = A.PLATES[name]
    if not at or not A.kit() then return nil end
    top, bottom = top or 0, bottom or 1
    local first = w <= A.THUMBS.under and A.THUMBS[at[1]]
    if first and A.hasFile(A.FILES.thumbs) then
      local i = first + at[3] * 2 + at[2]
      local t = U.rect(x, y, w, w / 2 * (bottom - top), color, layer, sub or L_SHADE + 1, "engraving")
      t:SetTexture(A.FILES.thumbs)
      local row, down = math.floor(i / 8), A.THUMBS.down
      t:SetTexCoord(i % 8 / 8, (i % 8 + 1) / 8, (row + top) / down, (row + bottom) / down)
      t:SetVertexColor(ns.rgba(color))
      return t
    end
    if not A.hasFile(A.FILES[at[1]]) then return nil end
    local t = U.rect(x, y, w, w / 2 * (bottom - top), color, layer, sub or L_SHADE + 1, "engraving")
    if t:SetTexture(A.FILES[at[1]]) == false then t:Hide(); return nil end
    t:SetTexCoord(at[2] / 2, (at[2] + 1) / 2, (at[3] + top) / at[4], (at[3] + bottom) / at[4])
    t:SetVertexColor(ns.rgba(color))
    return t
  end

  -- One cell of a storybook sheet (A.SHEETS: beasts, crests, letters, borders) at (x, y, w, h), tinted.
  -- nil without the art, so the caller keeps its plain drawing.
  local cellAt = {}
  local function cell(U, sheet, name, x, y, w, h, color, layer, sub, onTop)
    local s = A.SHEETS[sheet]
    if not s or ns.C.eui or not A.kit() or not A.hasFile(A.FILES[sheet]) then return nil end
    if not cellAt[sheet] then
      cellAt[sheet] = {}
      for i, n in ipairs(s[3]) do cellAt[sheet][n] = i - 1 end
    end
    local i = cellAt[sheet][name]
    if not i then return nil end
    local t = U.rect(x, y, w, h, color, layer, sub or L_SHADE + 1, "engraving", onTop)
    if t:SetTexture(A.FILES[sheet]) == false then t:Hide(); return nil end
    local col, row = i % s[1], math.floor(i / s[1])
    t:SetTexCoord(col / s[1], (col + 1) / s[1], row / s[2], (row + 1) / s[2])
    t:SetVertexColor(ns.rgba(color))
    return t
  end

  -- The scene at the foot of a page whose writing ends early: in the room from y to `bottom`, centred
  -- in (x, w). Nothing in under SCENE_MIN, so a nearly full page stays as it is.
  local SCENE_MIN, SCENE_MAX_W = 130, 420
  local function scene(U, name, x, y, w, bottom, color)
    local room = bottom - y - 16
    if room < SCENE_MIN then return nil end
    local sw = math.floor(math.min(SCENE_MAX_W, w - 24, room * 2))
    -- it stands on the foot of the page, or a little above the middle of a mostly empty one
    local sy = bottom - sw / 2 - math.max(0, (room - sw / 2) * 0.35)
    return plate(U, name, math.floor(x + (w - sw) / 2), math.floor(sy), sw, color)
  end

  local function ornament(U, P, x, y, w)
    local ow = math.min(w, 340)
    local ink = P.ink or P.light
    if A.kit() then
      local rw = math.min(w, 250)
      piece(U, "rule", x + (w - rw) / 2, y, rw, rw * 0.08, { ink[1], ink[2], ink[3], 0.75 }, nil, L_SHADE)
      return math.ceil(rw * 0.08)
    end
    local c = { ink[1], ink[2], ink[3], 0.7 }
    if art(U, "journey-ornament.tga", x + (w - ow) / 2, y, ow, math.floor(ow * 38 / 512), c, L_SHADE, false,
        { 0, 1, 0.2, 0.8 }) then
      return math.floor(ow * 38 / 512)
    end
    U.rect(x + (w - ow) / 2, y + 8, ow, 1, { ink[1], ink[2], ink[3], 0.4 }, "border")
    local g = U.rect(x + w / 2 - 4, y + 5, 7, 7, c, "border", nil, "gem")
    if g.SetRotation then g:SetRotation(math.rad(45)) end
    return 18
  end

  -- A sheet on its own or on one side of a spread.
  local function sheet(U, P, x, y, w, h, side)
    local parch = P.parch
    if A.kit() then
      -- the edges of the pages beneath it, along the outer side and the bottom
      for i = side and 3 or 0, 1, -1 do
        local shade = 0.62 - i * 0.09
        local sx = side == "left" and (x - i * 2) or x
        U.rect(sx, y + i, w + i * 2, h, { 0.86 * shade, 0.76 * shade, 0.58 * shade, 1 }, nil, L_STACK)
      end
      local t = U.rect(x, y, w, h, parch, nil, L_PAPER, "kitTile")
      A.setTile(t, "vellum", C.vellum or { 1, 1, 1, 1 }, w, h)
      if side then
        local shade = U.rect(side == "left" and (x + w - 40) or x, y, 40, h, { 1, 1, 1, 1 }, nil, L_FIBRE, "fade")
        if side == "left" then ns.fade(shade, "HORIZONTAL", 0.12, 0.06, 0.02, 0, 0.42)
        else ns.fade(shade, "HORIZONTAL", 0.12, 0.06, 0.02, 0.46, 0) end
      end
      U.slice(x, y, w, h, "page", nil, nil, L_SHADE, h < 70 and math.max(0.45, h / 100) or 1)
      if w >= 220 and h >= 240 then
        local ink = P.ink or P.light
        local c = { ink[1], ink[2], ink[3], 0.42 }
        local s = 34
        piece(U, "corner", x + 5, y + 5, s, s, c, nil, L_SHADE + 1)
        piece(U, "corner", x + w - 5 - s, y + 5, s, s, c, nil, L_SHADE + 1, true)
        piece(U, "corner", x + 5, y + h - 5 - s, s, s, c, nil, L_SHADE + 1, false, true)
        piece(U, "corner", x + w - 5 - s, y + h - 5 - s, s, s, c, nil, L_SHADE + 1, true, true)
      end
      return
    end
    -- the edges of the pages beneath it, along the outer side and the bottom
    for i = 3, 1, -1 do
      local shade = 0.86 - i * 0.07
      local sx = side == "left" and (x - i * 2) or x
      U.rect(sx, y + i, side and w + i * 2 or w, h, { parch[1] * shade, parch[2] * shade, parch[3] * shade, 1 }, nil, L_STACK)
    end
    U.rect(x, y, w, h, parch, nil, L_PAPER)
    art(U, "journey-paper.tga", x, y, w, h, { parch[1], parch[2], parch[3], 1 }, L_FIBRE)
    if side then
      -- the curve into the spine
      local shade = U.rect(side == "left" and (x + w - 34) or x, y, 34, h, { 1, 1, 1, 1 }, nil, L_SHADE, "fade")
      if side == "left" then ns.fade(shade, "HORIZONTAL", 0, 0, 0, 0, 0.22)
      else ns.fade(shade, "HORIZONTAL", 0, 0, 0, 0.26, 0) end
    end
    local ink = P.ink or P.light
    frame(U, x, y, w, h, { ink[1], ink[2], ink[3], 0.35 }, -6)
    -- page corners
    local c = { ink[1], ink[2], ink[3], 0.4 }
    local s = math.min(36, math.floor((h - 12) / 2))
    art(U, "journey-corner.tga", x + 6, y + 6, s, s, c, L_SHADE, false, { 0, 1, 0, 1 })
    art(U, "journey-corner.tga", x + w - 6 - s, y + 6, s, s, c, L_SHADE, false, { 1, 0, 0, 1 })
    art(U, "journey-corner.tga", x + 6, y + h - 6 - s, s, s, c, L_SHADE, false, { 0, 1, 1, 0 })
    art(U, "journey-corner.tga", x + w - 6 - s, y + h - 6 - s, s, s, c, L_SHADE, false, { 1, 0, 1, 0 })
  end

  -- The cover under the text and paper.
  local function leather(U, C, x, y, w, h)
    if A.kit() then
      -- the window's page is bound in leather itself (Window.lua); a view of its own lays its own
      if U.boundPage then return end
      local t = U.rect(x, y, w, h, C.bg, nil, L_LEATHER, "kitTile")
      A.setTile(t, "hide", A.hideTint(), w, h)
      return
    end
    local base = C.bg or C.panel
    local hide = { math.min(1, base[1] * 1.6 + 0.04), math.min(1, base[2] * 1.4 + 0.03), math.min(1, base[3] * 1.3 + 0.02), 1 }
    U.rect(x, y, w, h, hide, nil, L_LEATHER)
    art(U, "journey-leather.tga", x, y, w, h, { math.min(1, hide[1] * 1.35), math.min(1, hide[2] * 1.35), math.min(1, hide[3] * 1.35), 1 },
      L_GRAIN, true)
    local edge = U.rect(x, y, w, 14, { 1, 1, 1, 1 }, nil, L_STACK, "fade")
    ns.fade(edge, "VERTICAL", 0, 0, 0, 0, 0.35)
    frame(U, x, y, w, h, { 0, 0, 0, 0.8 }, -8)
  end

  local function gutter(U, x, y, w, h)
    local half = w / 2
    local s1 = U.rect(x, y, half, h, { 1, 1, 1, 1 }, nil, L_STACK, "fade")
    ns.fade(s1, "HORIZONTAL", 0, 0, 0, 0.15, 0.6)
    local s2 = U.rect(x + half, y, half, h, { 1, 1, 1, 1 }, nil, L_STACK, "fade")
    ns.fade(s2, "HORIZONTAL", 0, 0, 0, 0.6, 0.15)
  end

  A.book = { art = art, frame = frame, palette = palette, ornament = ornament, sheet = sheet, leather = leather, gutter = gutter,
    piece = piece, plate = plate, scene = scene, cell = cell,
    paperLayer = L_PAPER, fibreLayer = L_FIBRE }
end

-- The bound-book page kit shared by the Quests and Professions tabs: leather under everything, dark
-- cards tooled in gold, the current item on a sheet of the Journey's paper, flourished headings, status
-- tags and a spine rail. Every function takes the view to draw with (Window.lua's ns.ui, or one made by
-- K.view), so a tab can shift its page right of the rail. external UI keeps its own cards and flat rail.
do
  local B = A.book
  local K = {}
  local L_PANEL = -2
  local function C() return ns.C end
  function K.on() return not ns.C.eui end

  -- A card at (x, y, w, h): parchment (fill == C.parch) is a sheet with the theme's wash along the
  -- bottom; anything else a darkened panel with a sheen and a thin gold frame inside its edge.
  function K.box(U, x, y, w, h, fill, edge)
    local c = C()
    if not K.on() or w < 24 or h < 16 then return U.box(x, y, w, h, fill, edge) end
    edge = edge or c.edge
    if A.kit() then
      if fill == c.parch then
        B.sheet(U, { parch = c.parch, ink = c.ink or c.light }, x, y, w, h)
      elseif w >= 60 and h >= 56 then
        U.slice(x, y, w, h, "card", nil, nil, L_PANEL)
      else
        U.slice(x, y, w, h, "slot", nil, nil, L_PANEL)
      end
      if fill and fill == c.btnOn then K.chosen(U, x, y, w, h); return end
      -- a card that asks for its own edge colour (a rarity, a state) gets a thin line of it inside
      if fill ~= c.parch and edge ~= c.edge and edge ~= c.edgeSoft then
        B.frame(U, x + 2, y + 2, w - 4, h - 4, { edge[1], edge[2], edge[3], 0.55 }, -7)
      end
      return
    end
    if fill == c.parch then
      B.sheet(U, { parch = c.parch, ink = c.ink or c.light }, x, y, w, h)
      local g = c.parchGlow or c.accent
      local gh = math.max(12, math.min(90, math.floor((h - 8) * 0.35)))
      local glow = U.rect(x + 1, y + h - 1 - gh, w - 2, gh, { 1, 1, 1, 1 }, nil, -3, "fade")
      ns.fade(glow, "VERTICAL", g[1], g[2], g[3], 0.38, 0)
      return
    end
    local fillC = fill or c.panel
    U.rect(x, y, w, h, { fillC[1] * 0.55, fillC[2] * 0.55, fillC[3] * 0.55, 0.88 }, nil, L_PANEL)
    local glow = c.glow or c.accent
    local sheen = U.rect(x + 1, y + 1, w - 2, math.min(46, h - 2), { 1, 1, 1, 1 }, nil, L_PANEL + 1, "fade")
    ns.fade(sheen, "VERTICAL", glow[1], glow[2], glow[3], 0, 0.1)
    B.frame(U, x, y, w, h, { edge[1], edge[2], edge[3], 0.9 }, -7)
    if w >= 60 and h >= 40 then
      local gold = c.gold
      B.frame(U, x + 3, y + 3, w - 6, h - 6, { gold[1], gold[2], gold[3], 0.14 }, -7)
    end
  end

  -- The row or card you picked: lamplight from its left edge and a brass line round it.
  function K.chosen(U, x, y, w, h)
    local g = C().gold
    local wash = U.rect(x + 1, y + 1, w - 2, h - 2, { 1, 1, 1, 1 }, nil, 0, "fade")
    ns.fade(wash, "HORIZONTAL", g[1], g[2] * 0.92, g[3] * 0.8, 0.34, 0.06)
    B.frame(U, x, y, w, h, { g[1], g[2], g[3], 0.75 }, 1)
  end

  -- The entry you are on, as a slip of vellum: write on it in C.slipInk. False without the art.
  function K.slip(U, x, y, w, h)
    return U.slice(x, y, w, h, "slip", nil, "border", 0, h < 28 and 0.75 or 1) ~= nil
  end

  -- An icon set in a round rim: "ring" (brass) or "waxring" (sealing wax, tinted). `size` is the
  -- opening. The rim is laid over the icon's corners (a mask would lock a pooled texture's coords).
  function K.round(U, file, cx, cy, size, rim, color)
    local wax = rim == "waxring"
    local t = U.rect(cx - size / 2, cy - size / 2, size, size, { 1, 1, 1, 1 }, "border", 1, "roundIcon")
    ns.setIcon(t, file)
    t:SetVertexColor(1, 1, 1, 1)
    t:SetTexCoord(0.1, 0.9, 0.1, 0.9)
    local out = size * (wax and 60 / 30.8 or 40 / 22.4)
    B.piece(U, wax and "waxring" or "ring", cx - out / 2, cy - out / 2, out, out, color, "border", 2)
    return t
  end

  -- Light along the top of a flat bar and shade along its foot, so it reads as a filled groove.
  function K.gloss(U, x, y, w, h)
    if not A.kit() or w < 2 then return end
    local top = U.rect(x, y, w, h / 2, { 1, 1, 1, 1 }, "border", 2, "fade")
    ns.fade(top, "VERTICAL", 1, 1, 1, 0.02, 0.30)
    local foot = U.rect(x, y + h / 2, w, h / 2, { 1, 1, 1, 1 }, "border", 2, "fade")
    ns.fade(foot, "VERTICAL", 0, 0, 0, 0.42, 0.02)
  end

  -- A view of U shifted by (x, y) with its own width: cards are K.box, sectionTitle has the gold diamond.
  function K.view(U, x, y, width)
    local out = {}
    for key, value in pairs(U) do out[key] = value end
    out.W = width
    out.T = function(s, a, b, ...) return U.T(s, x + a, y + b, ...) end
    for _, key in ipairs({ "rect", "plate", "hit", "segments", "slice", "chev" }) do
      local method = U[key]
      if method then out[key] = function(a, b, ...) return method(x + a, y + b, ...) end end
    end
    out.box = function(a, b, w, h, fill, edge) return K.box(U, x + a, y + b, w, h, fill, edge) end
    out.surface = out.box
    if U.picture then out.picture = function(path, a, b, ...) return U.picture(path, x + a, y + b, ...) end end
    for _, key in ipairs({ "icon", "btn", "check", "fold" }) do
      local method = U[key]
      if method then out[key] = function(s, a, b, ...) return method(s, x + a, y + b, ...) end end
    end
    if U.entry then out.entry = function(k, a, b, ...) return U.entry(k, x + a, y + b, ...) end end
    if U.scrollTo then out.scrollTo = function(b) return U.scrollTo(b and (y + b)) end end
    out.goldRuleAt = function(b) U.rect(x, y + b, width, 1, ns.C.edgeSoft, "border") end
    out.sectionTitle = function(s, b, note)
      local c = C()
      if A.kit() then
        local used = K.heading(U, ns.plain(s), x, y + b, width)
        if note then used = used + U.T(note, x, y + b + used - 4, width, "small", c.dim) + 4 end
        return used
      end
      local h = U.T(ns.plain(s), x, y + b, width, "head", c.gold)
      if note then h = h + U.T(note, x, y + b + h + 4, width, "small", c.dim) + 4 end
      local gold = c.gold
      U.rect(x + 10, y + b + h + 6, width - 10, 1, { gold[1], gold[2], gold[3], 0.3 }, "border")
      local gem = U.rect(x + 1, y + b + h + 3, 6, 6, { gold[1], gold[2], gold[3], 0.8 }, "border", 1, "gem")
      if gem.SetRotation then gem:SetRotation(math.rad(45)) end
      return h + 16
    end
    return out
  end

  -- A badge: a framed plate with its word centred (paper = the theme's lit button colours).
  function K.badge(U, text, x, y, w, color, paper)
    local c = C()
    color = color or c.accent
    if A.kit() then
      if paper then U.slice(x, y, w, 20, "slip", nil, "border", 0)
      else
        U.rect(x + 2, y + 2, w - 4, 16, { 0.02, 0.05, 0.06, 0.72 }, "border", -1)
        U.slice(x, y, w, 20, "pill", { color[1], color[2], color[3], 0.9 }, "border", 0)
      end
      U.T(text, x + 4, y + 4, w - 8, "small", paper and c.slipInk or color, "CENTER")
      return
    end
    local edge = paper and c.btnOn or color
    U.rect(x, y, w, 20, paper and c.btnOn or c.panel, "border")
    U.rect(x, y, w, 1, edge, "border", 1)
    U.rect(x, y + 19, w, 1, edge, "border", 1)
    U.rect(x, y, 1, 20, edge, "border", 1)
    U.rect(x + w - 1, y, 1, 20, edge, "border", 1)
    U.T(text, x + 4, y + 4, w - 8, "small", paper and c.btnOnInk or color, "CENTER")
  end

  -- A section's heading on leather: the title, a fine rule under it closed by a diamond. Returns the space
  -- it takes.
  function K.heading(U, text, x, y, w, sub)
    local c = C()
    local g = c.gold
    local h = U.T(text, x, y, w, "head", g)
    if sub then U.T(sub, x, y + 5, w, "small", c.dim, "RIGHT") end
    if A.kit() then
      local line = U.rect(x + 9, y + h + 5, w - 9, 1, { 1, 1, 1, 1 }, "border", nil, "fade")
      ns.fade(line, "HORIZONTAL", g[1], g[2], g[3], 0.75, 0.05)
      local dark = U.rect(x + 9, y + h + 6, w - 9, 1, { 1, 1, 1, 1 }, "border", nil, "fade")
      ns.fade(dark, "HORIZONTAL", 0, 0, 0, 0.6, 0)
      B.piece(U, "gem", x - 2, y + h, 11, 11, { g[1], g[2], g[3], 1 }, "border", 1)
      return h + 16
    end
    U.rect(x + 12, y + h + 6, w - 12, 1, { g[1], g[2], g[3], 0.3 }, "border")
    local gem = U.rect(x + 1, y + h + 3, 6, 6, { g[1], g[2], g[3], 0.8 }, "border", 1, "gem")
    if gem.SetRotation then gem:SetRotation(math.rad(45)) end
    return h + 16
  end

  -- A status tag: a soft wash of its colour, a thin edge and the word centred.
  function K.pill(U, text, x, y, w, color, h, paper)
    color, h = color or C().dim, h or 18
    if paper and A.kit() then color = { color[1] * 0.62, color[2] * 0.62, color[3] * 0.62 } end -- ink, not light
    local r, g, b = color[1], color[2], color[3]
    if A.kit() then
      U.slice(x, y, w, h, "pill", { r, g, b, 0.85 }, "border", 0)
      local th, fs = U.T(text, x + 3, y + math.floor((h - 10) / 2), w - 6, "small", color, "CENTER")
      if fs and fs.SetWordWrap then fs:SetWordWrap(false) end
      return math.min(th, 14), fs
    end
    U.rect(x, y, w, h, { r, g, b, 0.16 }, "border")
    local edge = { r, g, b, 0.55 }
    U.rect(x, y, w, 1, edge, "border", 1)
    U.rect(x, y + h - 1, w, 1, edge, "border", 1)
    U.rect(x, y, 1, h, edge, "border", 1)
    U.rect(x + w - 1, y, 1, h, edge, "border", 1)
    return U.T(text, x + 3, y + math.floor((h - 10) / 2), w - 6, "small", color, "CENTER")
  end

  -- Decorative art as a texture (no hit target): a full path, or an icon name.
  function K.glyph(U, file, x, y, size)
    if not file then return end
    file = ns.iconPath(file)
    local texture = U.rect(x, y, size, size, C().accent, "border", 3, "questIcon")
    if texture:SetTexture(file) == false then texture:SetTexture(ns.QUESTION_ICON) end
    texture:SetTexCoord(0, 1, 0, 1)
    texture:SetVertexColor(1, 1, 1)
    return texture
  end

  -- The heads and marks of a page's frame: a count on a small stud.
  function K.count(U, n, x, y, color)
    if A.kit() then
      B.piece(U, "disc", x - 3, y - 3, 21, 21, nil, "border", 5)
      U.T(n, x - 3, y + 2, 21, "small", color or C().gold, "CENTER")
      return true
    end
  end

  -- An icon in a small gold frame, the same seal on every list.
  function K.seal(U, file, x, y, size)
    if not file then return end
    local gold = C().gold
    if A.kit() then
      local t = K.glyph(U, file, x, y, size)
      if size < A.RIM_WHOLE then
        local over = A.rimOver(size)
        B.piece(U, "icon", x - over, y - over, size + 2 * over, size + 2 * over, nil, "border", 4)
      else U.slice(x, y, size, size, "icon", nil, "border", 4, 1) end
      return t
    end
    U.rect(x - 3, y - 3, size + 6, size + 6, { 0, 0, 0, 0.35 }, "border")
    B.frame(U, x - 3, y - 3, size + 6, size + 6, { gold[1], gold[2], gold[3], 0.55 }, 2)
    return K.glyph(U, file, x, y, size)
  end

  -- A thin progress bar on a dark track: green once full.
  K.BAR_TRACK = { 0.14, 0.21, 0.23, 1 }
  function K.bar(U, x, y, w, done, total, color, h)
    local c = C()
    h = h or 4
    if A.kit() then
      if h < 7 then y, h = y - math.floor((7 - h) / 2), 7 end
      U.slice(x, y, w, h, "track", nil, nil, 1)
      if total and total > 0 and done > 0 then
        U.slice(x, y, math.max(h, w * math.min(1, done / total)), h, "fill", done >= total and c.green or color or c.accent, nil, 2)
      end
      return
    end
    U.rect(x, y, w, h, K.BAR_TRACK)
    if total and total > 0 and done > 0 then
      U.rect(x, y, math.max(2, w * math.min(1, done / total)), h, done >= total and c.green or color or c.accent)
    end
  end

  -- A page's opening: a gold label, the heading and a flourished rule; on the right a tag and/or the
  -- way back (150 px). Returns where content starts.
  K.BACK_W = 150
  function K.header(U, W, label, title, back, onBack, tag, tagColor)
    local c = C()
    local right = (back and K.BACK_W + 8 or 0) + (tag and 108 or 0)
    U.T(label, 0, 0, W - right, "label", c.gold)
    local h = U.T(ns.plain(title), 0, 17, W - right, "head", c.light)
    if back then U.btn(back, W - K.BACK_W, 6, K.BACK_W, onBack) end
    if tag then K.badge(U, tag, W - 100 - (back and K.BACK_W + 8 or 0), 7, 100, tagColor) end
    local rule = math.max(40, 17 + h + 6)
    local gold = c.gold
    local line = { gold[1], gold[2], gold[3], 0.35 }
    local ow = math.min(220, W - 40)
    local oh = math.floor(ow * 38 / 512 * 0.6)
    if A.kit() then
      local rw = math.min(250, W - 40)
      local ry = rule + 2
      B.piece(U, "rule", (W - rw) / 2, ry - rw * 0.04, rw, rw * 0.08, { gold[1], gold[2], gold[3], 0.95 }, nil, -3)
      local side = (W - rw) / 2 + 2
      if side > 10 then
        local a = U.rect(0, ry, side, 1, { 1, 1, 1, 1 }, "border", nil, "fade")
        ns.fade(a, "HORIZONTAL", gold[1], gold[2], gold[3], 0.05, 0.55)
        local b = U.rect(W - side, ry, side, 1, { 1, 1, 1, 1 }, "border", nil, "fade")
        ns.fade(b, "HORIZONTAL", gold[1], gold[2], gold[3], 0.55, 0.05)
      end
      return ry + 14
    end
    if K.on() and B.art(U, "journey-ornament.tga", (W - ow) / 2, rule - math.floor(oh / 2), ow, oh,
        { gold[1], gold[2], gold[3], 0.9 }, -3, false, { 0, 1, 0.2, 0.8 }) then
      U.rect(0, rule, (W - ow) / 2 + 6, 1, line, "border")
      U.rect((W + ow) / 2 - 6, rule, (W - ow) / 2 + 6, 1, line, "border")
    else
      U.rect(0, rule, W, 1, line, "border")
      local gem = U.rect(W / 2 - 4, rule - 3, 7, 7, gold, "border", 1, "gem")
      if gem.SetRotation then gem:SetRotation(math.rad(45)) end
    end
    return rule + 8
  end

  -- A small heading inside a card: gold capitals after a diamond, a faint rule to the right.
  function K.label(U, text, x, y, w, color)
    local c = C()
    local gold = color or c.gold
    if A.kit() then
      B.piece(U, "gem", x - 1, y + 1, 10, 10, { gold[1], gold[2], gold[3], 1 }, "border", 1)
      U.T(text, x + 13, y, w - 13, "label", gold)
      return 18
    end
    local gem = U.rect(x + 1, y + 3, 6, 6, { gold[1], gold[2], gold[3], 0.85 }, "border", 1, "gem")
    if gem.SetRotation then gem:SetRotation(math.rad(45)) end
    U.T(text, x + 13, y, w - 13, "label", gold)
    return 18
  end

  -- A row of buttons sharing the width evenly, 8 px apart: { label, onClick, on, tip, codexLabel }.
  function K.actions(U, W, y, list, x)
    x = x or 0
    local each = (W - 8 * (#list - 1)) / #list
    for i, a in ipairs(list) do
      local b = U.btn(a[1], x + (i - 1) * (each + 8), y, each, a[2], a[3], a[4])
      if a[5] then b.codexLabel = a[5] end
    end
    return 30
  end

  -- The book's spine down the left: a darker strip of the leather tooled in gold (a flat panel in
  -- external UI), a title with a diamond, and entries { key, label, icon, codexLabel, tip, count,
  -- countColor, sub } of 36 px. Returns the y under the last entry.
  K.RAIL_W = 94
  function K.spine(U, height, title, entries, active, onPick, width)
    local c = C()
    local gold = c.gold
    local RW = width or K.RAIL_W
    local own = A.kit()
    if own then
      U.slice(0, 0, RW, height, "card", nil, nil, L_PANEL)
    elseif K.on() then
      U.rect(0, 0, RW, height, { 0, 0, 0, 0.38 }, nil, L_PANEL)
      B.frame(U, 3, 3, RW - 6, height - 6, { gold[1], gold[2], gold[3], 0.3 }, -6)
      B.frame(U, 6, 6, RW - 12, height - 12, { gold[1], gold[2], gold[3], 0.12 }, -6)
      U.rect(RW, 0, 1, height, { 0, 0, 0, 0.8 }, "border")
    else
      U.rect(0, 0, RW, height, c.panel)
      U.rect(RW, 0, 1, height, c.edgeSoft, "border")
    end
    U.T(title, 8, 10, RW - 16, "label", gold, "CENTER")
    if own then
      B.piece(U, "gem", RW / 2 - 5, 24, 10, 10, { gold[1], gold[2], gold[3], 1 }, "border", 1)
    else
      local gem = U.rect(RW / 2 - 3, 25, 6, 6, { gold[1], gold[2], gold[3], 0.8 }, "border", 1, "gem")
      if gem.SetRotation then gem:SetRotation(math.rad(45)) end
    end
    local bottom = 35
    local lw = RW - 38
    for i, entry in ipairs(entries) do
      local y = 35 + (i - 1) * 42
      bottom = y + 38
      local on = active == entry[1]
      local lit = own and c.slipInk or c.btnOnInk
      if on and own then
        U.slice(-3, y, RW + 10, 36, "ribbon", nil, "border", 0)
      elseif on then
        U.rect(4, y, RW - 8, 36, c.btnOn, "border")
        U.rect(4, y, 3, 36, c.gold, "border", 1)
      end
      if own then K.seal(U, entry[3], 9, y + 9, 18) else K.glyph(U, entry[3], 10, y + 10, 16) end
      local function line(text, ty, color)
        local _, fs = U.T(text, 32, ty, lw, "small", color)
        if fs and fs.SetWordWrap then fs:SetWordWrap(false) end
      end
      if entry[8] then
        line(entry[2], y + 7, on and lit or c.light)
        line(entry[8], y + 20, on and lit or c.dim)
      else
        line(entry[2], y + 11, on and lit or c.light)
      end
      local n = entry[6]
      if n and n ~= 0 and n ~= "" and K.count(U, type(n) == "number" and (n > 9 and "9+" or tostring(n)) or n, 4, y - 1, entry[7]) then
        n = nil
      end
      if n and n ~= 0 and n ~= "" then
        local t = U.rect(19, y + 2, 15, 15, entry[7] or c.accent, "border", 2, "questDisc")
        local file = A.FILES.circle
        if A.hasFile(file) and t:SetTexture(file) ~= false then
          t:SetTexCoord(0, 1, 0, 1)
          t:SetVertexColor(ns.rgba(entry[7] or c.accent))
        end
        U.T(type(n) == "number" and (n > 9 and "9+" or tostring(n)) or n, 19, y + 4, 15, "small", { 0.05, 0.05, 0.05, 1 }, "CENTER")
      end
      U.hit(4, y, RW - 8, 36, entry[2], entry[5], function() onPick(entry[1]) end, entry[4] or entry[2])
    end
    return bottom
  end

  A.book.kit = K
end
