-- Window.lua: the /codex window in Blizzard frame art: the dialog border and gold title banner,
-- a round class portrait, character-sheet tabs, red panel buttons, check boxes, and cards with
-- the tooltip border (parchment or dark). Morpheus headings and the theme's accent colour stay.
-- Every piece of art falls back to the flat Codex look when the client lacks it (Art.lua). In the
-- external UI theme (skin adapter) the window is external UI's shell on a backing frame, the inside
-- the flat look in its colours and font.

local _, ns = ...
local C, rgba, plain, padText = ns.C, ns.rgba, ns.plain, ns.padText
local A = ns.art

local FONT_HEAD = "head" -- Morpheus, or the external UI font in its theme (ns.headFont)
local FONT_MONO = "Fonts\\ARIALN.TTF"
local WIDTH_PRESETS = { 870, 1000, 1160 }
local WIDTH_KEYS = { "compact", "standard", "wide" }
local DEFAULT_WIDTH, MIN_WIDTH = WIDTH_PRESETS[2], WIDTH_PRESETS[1]
local W = DEFAULT_WIDTH -- shared content width, set before each tab draws
local PAGE_BOTTOM, SCROLL_PADDING, TAB_GAP = 48, 10, 3
ns.WINDOW_WIDTH_LABELS = { "Compact", "Standard", "Wide" }
ns.WINDOW_WIDTH_TIPS = {
  "Use less screen space and keep the same width across tabs.",
  "Use the default width on every tab.",
  "Make more room for columns, cards, and longer titles.",
}

local frame, scroll, content, tabs, levelText, nowBtn, listBar
local subBar, subButtons, page -- the sub-tab strip above the page (a group with more than one tab)
local viewLevel -- the level the window is showing (defaults to yours)
local activeTab = "level"
local scrollPos, shownTab = {}, nil -- scroll offset per tab, and the tab currently drawn
local refresh   -- defined below; the renderers' click handlers call it

----------------------------------------------------------------------------
-- Pools of reusable widgets inside the scrolling content
----------------------------------------------------------------------------

local pools = {}
local function take(kind, make)
  local p = pools[kind]
  if not p then
    p = { list = {}, used = 0, shown = 0, make = make }
    p.lazy = kind:find("^tex") or kind:find("^fs") or kind:find("^slice")
    pools[kind] = p
  end
  p.used = p.used + 1
  local w = p.list[p.used]
  if not w then w = p.make(); p.list[p.used] = w end
  w:ClearAllPoints()
  w:Show()
  return w
end
-- Before a page is drawn every widget goes back to its pool. Text and textures (most of a page: a nine
-- slice alone is nine) stay shown for the new page to take over, and hideSpare hides those it left.
local function releaseAll()
  for _, p in pairs(pools) do
    p.shown = math.max(p.shown, p.used)
    if not p.lazy then
      for i = 1, p.shown do p.list[i]:Hide() end
      p.shown = 0
    end
    p.used = 0
  end
end
local function hideSpare()
  for _, p in pairs(pools) do
    for i = p.used + 1, p.shown do p.list[i]:Hide() end
    p.shown = p.used
  end
end

-- Layers inside the scroll child: Blizzard-bordered cards are frames, so text, icons and
-- buttons live on an overlay frame above them (a parent's own regions draw under its children).
-- `top` sits above the icons, for things drawn on them (controller glyphs, rank badges, hotkeys).
local overlay, top
local function newFS() return overlay:CreateFontString(nil, "OVERLAY", "GameFontHighlight") end
local function newTex() return overlay:CreateTexture(nil, "BACKGROUND") end
local function newTexB() return overlay:CreateTexture(nil, "BORDER") end
local function newFSTop() return top:CreateFontString(nil, "OVERLAY", "GameFontHighlight") end
local function newTexTop() return top:CreateTexture(nil, "ARTWORK") end

----------------------------------------------------------------------------
-- Drawing helpers (x, y are offsets from the content's top-left; y grows downwards)
----------------------------------------------------------------------------

-- The face, size and flags of one of the game's font objects (so SetFont can set it exactly).
local fontCache = {}
local function fontOf(objName, size)
  if not fontCache[objName] then
    local o = _G[objName]
    local path, sz, flags
    if type(o) == "table" and o.GetFont then
      local ok, p, s, f = pcall(o.GetFont, o)
      if ok and type(p) == "string" then path, sz, flags = p, s, f end
    end
    fontCache[objName] = { path or "Fonts\\FRIZQT__.TTF", sz or size or 12, flags or "" }
  end
  local f = fontCache[objName]
  return f[1], f[2], f[3]
end

-- Text styles. Every style sets its font explicitly: pooled font strings are reused across tabs,
-- and a font set with SetFont sticks through SetFontObject (that's how Morpheus leaked into notes).
local STYLES = {
  title = { "GameFontNormalHuge", FONT_HEAD, 24 },
  head  = { "GameFontNormalLarge", FONT_HEAD, 18 },
  label = { "GameFontNormalSmall" },
  small = { "GameFontHighlightSmall" },
  reading = { "GameFontHighlight", nil, 14 },
  mono  = { "GameFontHighlight", FONT_MONO, 13 },
  body  = { "GameFontHighlight" },
}

local function styleFS(fs, kind)
  local st = STYLES[kind] or STYLES.body
  fs:SetFontObject(st[1])
  local path, size, flags = fontOf(st[1], 12)
  local face, fl = st[2] or path, (st[2] and "") or flags or ""
  if face == FONT_HEAD then face = ns.headFont() end
  local eui, euiFlags = ns.skinSupport.font()
  if eui and kind ~= "mono" then face, fl = eui, euiFlags end -- code keeps Arial Narrow
  fs:SetFont(face, st[3] or size, fl)
  local sh = (kind == "head" or kind == "title" or kind == "label") and 1 or 0
  fs:SetShadowOffset(sh, -sh)
  fs:SetSpacing((kind == "mono" or kind == "reading") and 3 or 2)
  fs:SetWordWrap(true)
  fs:SetJustifyV("TOP")
end

-- Place text at (x, y) in content; returns its height and the font string.
local function T(str, x, y, width, kind, color, justify, onTop)
  local fs = onTop and take("fsTop", newFSTop) or take("fs", newFS)
  fs.codexLabel = nil
  styleFS(fs, kind)
  color = color or C.light
  fs:SetTextColor(rgba(color))
  -- ink on paper casts no shadow: a black one under dark letters reads as a smear
  if color[1] + color[2] + color[3] < 1.35 then fs:SetShadowOffset(0, 0) end
  fs:SetWidth(width)
  fs:SetJustifyH(justify or "LEFT")
  if fs.SetWordWrap then fs:SetWordWrap(true) end -- a pooled string may have been kept to one line
  fs:SetPoint("TOPLEFT", content, "TOPLEFT", x, -y)
  fs:SetText(str)
  return fs:GetStringHeight(), fs
end

-- A solid rectangle. `kind` keeps textures that get a fade ("fade") or a rotation ("gem") in their
-- own pools: the client keeps a gradient or rotation through SetColorTexture, so a plain rect must
-- never reuse one (that's what turned macro chips into faded strips and diagonal bars).
local function rect(x, y, w, h, color, layer, sub, kind, onTop)
  local t
  if onTop then
    t = take("texTop" .. (kind or ""), newTexTop)
    t:SetDrawLayer("ARTWORK", sub or 0)
  else
    t = take((layer == "border" and "texB" or "tex") .. (kind or ""), layer == "border" and newTexB or newTex)
    if layer == "border" then t:SetDrawLayer("BORDER", sub or 0) else t:SetDrawLayer("BACKGROUND", sub or 0) end
  end
  t:SetColorTexture(rgba(color))
  t:SetPoint("TOPLEFT", content, "TOPLEFT", x, -y)
  t:SetSize(w, h)
  return t
end

-- One of the Codex's art pieces as nine slices round (x, y, w, h) (Art.lua): colour tints it, `layer`
-- "border" or nil (background), `sub` its sublevel, `scale` its margins. nil without the art.
local function newSlice() return A.newSlice(overlay) end
local function newSliceTop() return A.newSlice(top, "ARTWORK") end
local WHITE = { 1, 1, 1, 1 }
local FLAT = { pill = true, track = true, fill = true } -- drawn as two ends and a middle when small
local function slice(x, y, w, h, piece, color, layer, sub, scale, onTop)
  if not A.kit() then return nil end
  local s = take(onTop and "sliceTop" or "slice", onTop and newSliceTop or newSlice)
  s:SetDrawLayer(onTop and "ARTWORK" or layer == "border" and "BORDER" or "BACKGROUND", sub or 0)
  s:SetPiece(piece, FLAT[piece] and h <= 24)
  s:SetColor(color or WHITE)
  s:Place(content, x, y, w, h, scale)
  return s
end

-- The arrow of a row or card that opens something, centred in `w` where a ">" would stand.
local function chev(x, y, w, color)
  if not A.kit() then return T(">", x, y, w, "body", color or C.gold, "CENTER") end
  local t = rect(x + (w - 12) / 2, y, 12, 12, WHITE, "border", 3, "kit")
  A.setPiece(t, "chev", color or C.gold)
  return 12
end

-- A straight line from (x1, y1) to (x2, y2) on the overlay (the client's Line where it has one, else
-- squares every 3 px); `sub` is its BORDER sublevel. Returns the line, or nil when drawn in squares.
local function line(x1, y1, x2, y2, color, thick, sub)
  thick = thick or 2
  if overlay.CreateLine then
    local l = take("line", function() return overlay:CreateLine(nil, "BORDER") end)
    l:SetDrawLayer("BORDER", sub or 0)
    l:SetStartPoint("TOPLEFT", content, x1, -y1)
    l:SetEndPoint("TOPLEFT", content, x2, -y2)
    l:SetThickness(thick)
    l:SetColorTexture(rgba(color))
    return l
  end
  local dx, dy = x2 - x1, y2 - y1
  local steps = math.max(1, math.floor(math.sqrt(dx * dx + dy * dy) / 3))
  for i = 0, steps do
    rect(x1 + dx * i / steps - thick / 2, y1 + dy * i / steps - thick / 2, thick, thick, color, "border", sub)
  end
end

-- Card frames with the game's tooltip border; parchment cards get the quest-log paper.
local function newCard()
  local f = A.frame("Frame", nil, content)
  f.paper = f:CreateTexture(nil, "BORDER")
  f.paper:SetPoint("TOPLEFT", 4, -4); f.paper:SetPoint("BOTTOMRIGHT", -4, 4)
  f.shade = f:CreateTexture(nil, "BORDER", nil, 1)
  f.shade:SetPoint("TOPLEFT", 4, -4); f.shade:SetPoint("BOTTOMRIGHT", -4, 4)
  -- the theme's wash rising from the bottom edge (Forever: the teal of its quest parchment)
  f.glow = f:CreateTexture(nil, "BORDER", nil, 2)
  f.glow:SetPoint("BOTTOMLEFT", 4, 4); f.glow:SetPoint("BOTTOMRIGHT", -4, 4)
  f.blizz = A.backdrop(f, "tooltip")
  f.hasPaper = A.set(f.paper, "parchment", { 0, 0.586, 0, 0.655 })
  return f
end

-- The guide's flat card (when the client has no backdrops): fill, aged shade, double border. In the
-- external UI theme its panel: the fill and a 1 px border, nothing else.
local function flatBox(x, y, w, h, fill, edge)
  rect(x, y, w, h, fill)
  if C.eui then
    edge = edge or C.edge
    rect(x, y, w, 1, edge, "border"); rect(x, y + h - 1, w, 1, edge, "border")
    rect(x, y, 1, h, edge, "border"); rect(x + w - 1, y, 1, h, edge, "border")
    return
  end
  local shade = rect(x, y, w, h, { 1, 1, 1, 1 }, nil, 1, "fade")
  if fill == C.parch then ns.fade(shade, "VERTICAL", 0.5, 0.35, 0.15, 0.22, 0)
  else ns.fade(shade, "VERTICAL", 0.6, 0.45, 0.2, 0, 0.12) end
  edge = edge or C.edge
  rect(x, y, w, 1, edge, "border"); rect(x, y + h - 1, w, 1, edge, "border")
  rect(x, y, 1, h, edge, "border"); rect(x + w - 1, y, 1, h, edge, "border")
  local e2 = { edge[1], edge[2], edge[3], 0.35 }
  rect(x + 4, y + 4, w - 8, 1, e2, "border"); rect(x + 4, y + h - 5, w - 8, 1, e2, "border")
  rect(x + 4, y + 4, 1, h - 8, e2, "border"); rect(x + w - 5, y + 4, 1, h - 8, e2, "border")
end

-- A card: parchment (fill == C.parch) or dark. Drawn under the overlay.
-- Tabs bound like the Journey (BOOK_TABS): refresh sets bookMode while one draws and lays the leather
-- under it; their cards are then the book kit's tooled panels and paper sheets (Art.lua), never the card
-- frames, which would sit under the leather.
local bookMode = false
local function box(x, y, w, h, fill, edge)
  if w < 24 or h < 16 then return flatBox(x, y, w, h, fill, edge) end
  if bookMode or A.kit() then return A.book.kit.box(ns.ui, x, y, w, h, fill, edge) end
  local f = take("card", newCard)
  if not f.blizz then f:Hide(); return flatBox(x, y, w, h, fill, edge) end
  f:SetPoint("TOPLEFT", content, "TOPLEFT", x, -y)
  f:SetSize(w, h)
  edge = edge or C.edge
  f.shade:Show()
  if fill == C.parch then
    f:SetBackdropColor(rgba(C.parch))
    f:SetBackdropBorderColor(0.55, 0.42, 0.24, 1)
    f.paper:SetShown(f.hasPaper)
    if f.hasPaper then f.paper:SetVertexColor(1, 0.98, 0.93) end
    ns.fade(f.shade, "VERTICAL", 0.45, 0.3, 0.12, 0.12, 0)
    local g = C.parchGlow or C.accent
    f.glow:SetHeight(math.max(12, math.min(140, (h - 8) * 0.42)))
    ns.fade(f.glow, "VERTICAL", g[1], g[2], g[3], 0.62, 0)
    f.glow:Show()
  else
    f:SetBackdropColor(0, 0, 0, 0.62)
    f:SetBackdropBorderColor(edge[1], edge[2], edge[3], 0.9)
    f.paper:Hide()
    ns.fade(f.shade, "VERTICAL", C.glow[1], C.glow[2], C.glow[3], 0, 0.1)
    f.glow:Hide()
  end
end

-- A small filled plate with a thin border (controller badges, keycaps, rank tags), under the overlay.
local function plate(x, y, w, h, bg, edge)
  local f = not bookMode and not A.kit() and take("card", newCard)
  if not (f and f.blizz) then
    if f then f:Hide() end
    rect(x, y, w, h, bg, "border", 1)
    rect(x, y, w, 1, edge, "border", 2); rect(x, y + h - 1, w, 1, edge, "border", 2)
    rect(x, y, 1, h, edge, "border", 2); rect(x + w - 1, y, 1, h, edge, "border", 2)
    return
  end
  f:SetPoint("TOPLEFT", content, "TOPLEFT", x, -y)
  f:SetSize(w, h)
  f:SetBackdropColor(rgba(bg))
  f:SetBackdropBorderColor(rgba(edge))
  f.paper:Hide(); f.shade:Hide(); f.glow:Hide()
end

-- Loot uses standalone illustrations over solid UI surfaces.
-- Every file can fall back to a plain surface without a missing-texture square.
local function picture(path, x, y, w, h, coords, color, sublevel)
  if not A.hasFile(path) then return false end
  local t = take("picture", newTex)
  t:SetDrawLayer("BACKGROUND", sublevel or 2)
  t:SetTexture(path)
  if coords then t:SetTexCoord(unpack(coords)) else t:SetTexCoord(0, 1, 0, 1) end
  if color then t:SetVertexColor(rgba(color)) else t:SetVertexColor(1, 1, 1, 1) end
  t:SetPoint("TOPLEFT", content, "TOPLEFT", x, -y); t:SetSize(w, h)
  return true
end
local function surface(x, y, w, h, bg, edge)
  rect(x,y,w,h,bg)
  edge = edge or C.edgeSoft
  rect(x,y,w,1,edge,"border"); rect(x,y+h-1,w,1,edge,"border")
  rect(x,y,1,h,edge,"border"); rect(x+w-1,y,1,h,edge,"border")
end
local function newFolio()
  local f=CreateFrame("Frame",nil,content)
  f:SetFrameLevel(content:GetFrameLevel()+1)
  f.paper=f:CreateTexture(nil,"BACKGROUND");f.paper:SetAllPoints(f)
  return f
end
local function folio(h,bg,w)
  local f=take("folio",newFolio)
  f:SetPoint("TOPLEFT",content,"TOPLEFT",0,0);f:SetSize(w or W,h)
  f.paper:SetColorTexture(rgba(bg))
end

local showTip, hideTip = A.showTip, A.hideTip

-- Spell icons the way the game draws them: a black edge with a thin gold rim.
local function newIcon()
  local f = CreateFrame("Button", nil, overlay)
  f.ring = f:CreateTexture(nil, "BORDER"); f.ring:SetPoint("TOPLEFT", -1, 1); f.ring:SetPoint("BOTTOMRIGHT", 1, -1)
  f.ring:SetColorTexture(0.72, 0.58, 0.3, 0.9)
  f.edge = f:CreateTexture(nil, "BORDER", nil, 1); f.edge:SetAllPoints(); f.edge:SetColorTexture(0, 0, 0, 1)
  f.tex = f:CreateTexture(nil, "ARTWORK")
  f.tex:SetPoint("TOPLEFT", 1, -1); f.tex:SetPoint("BOTTOMRIGHT", -1, 1)
  f.tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  if A.kit() then
    -- a brass rim over the icon's edge; the ring under it shows only a colour a page asks for
    f.rim = A.newSlice(f, "OVERLAY", 0)
    f.rimSmall = f:CreateTexture(nil, "OVERLAY")
    f.ring:SetPoint("TOPLEFT", -2, 2); f.ring:SetPoint("BOTTOMRIGHT", 2, -2)
  end
  local hl = f:CreateTexture(nil, "HIGHLIGHT"); hl:SetAllPoints()
  if A.hasFile(A.FILES.squareGlow) then hl:SetTexture(A.FILES.squareGlow); hl:SetBlendMode("ADD")
  else hl:SetColorTexture(1, 1, 1, 0.12) end
  f:SetScript("OnEnter", showTip); f:SetScript("OnLeave", hideTip)
  return f
end

local function icon(name, x, y, size, title, text)
  local f = take("icon", newIcon)
  f:SetSize(size, size)
  f:SetPoint("TOPLEFT", content, "TOPLEFT", x, -y)
  f:EnableMouse(true) -- a decorative use may have made this pooled icon passive
  ns.setIcon(f.tex, name)
  f.tex:SetDesaturated(false)
  f.tex:SetAlpha(1)
  f.tex:SetVertexColor(1, 1, 1)
  if f.wholeArt then f.wholeArt = nil; f.tex:SetTexCoord(0.08, 0.92, 0.08, 0.92) end
  if f.rim then
    local small = size < A.RIM_WHOLE
    f.rim:SetShown(not small)
    f.rimSmall:SetShown(small and size >= 16)
    if small then
      if f.rimFor ~= size or f.rimTheme ~= ns.themeVersion then
        f.rimFor, f.rimTheme = size, ns.themeVersion
        A.setRim(f.rimSmall, f, size)
      end
    else
      f.rim:SetPiece("icon")
      f.rim:Fit(f, 1)
    end
    f.ring:SetColorTexture(0, 0, 0, 0.9)
  else
    f.ring:SetColorTexture(0.72, 0.58, 0.3, 0.9)
  end
  f:SetScript("OnClick", nil)
  f.tipTitle, f.tipText, f.codexLabel = title, text, nil
  return f
end

-- A round icon for the journal's pages: the icon under a thin round rim that covers its corners (a mask
-- would lock a pooled texture's coords). SetTint(color) = a silver rim in that colour, nil = brass.
local TOKEN_OUT, TOKEN_IN = 1.22, 0.79 -- the rim's and the icon's share of the size asked for
local function newToken()
  local f = CreateFrame("Button", nil, overlay)
  f.tex = f:CreateTexture(nil, "ARTWORK")
  f.tex:SetPoint("CENTER")
  f.tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  f.rim = f:CreateTexture(nil, "OVERLAY")
  f.rim:SetPoint("CENTER")
  function f:SetTint(color) A.setPiece(self.rim, color and "tokenTint" or "token", color) end
  f:SetScript("OnEnter", showTip); f:SetScript("OnLeave", hideTip)
  return f
end
local function token(name, x, y, size, title, text)
  if not A.kit() then return nil end
  local f = take("token", newToken)
  f:SetSize(size, size)
  f:SetPoint("TOPLEFT", content, "TOPLEFT", x, -y)
  f:EnableMouse(title ~= nil)
  f.tex:SetSize(size * TOKEN_IN, size * TOKEN_IN)
  f.rim:SetSize(size * TOKEN_OUT, size * TOKEN_OUT)
  ns.setIcon(f.tex, name)
  f.tex:SetDesaturated(false)
  f.tex:SetAlpha(1)
  f.tex:SetVertexColor(1, 1, 1)
  f:SetTint(nil)
  f.tipTitle, f.tipText, f.codexLabel = title, text, nil
  return f
end

local function newBtn() return A.button(overlay, 100, 22) end
local function newThemedBtn() return A.button(overlay, 100, 22, true) end

local function btn(label, x, y, w, onClick, on, tip, themed)
  local b = take(themed and "themedBtn" or "btn", themed and newThemedBtn or newBtn)
  b:SetSize(w, 22)
  b:SetPoint("TOPLEFT", content, "TOPLEFT", x, -y)
  b:SetLabel(label)
  b:SetLook(on)
  b:SetScript("OnClick", onClick)
  b.tipTitle, b.tipText = tip and label or nil, tip
  b.codexLabel = nil -- a caller may name it (steppers); a reused button forgets the old name
  return b
end

-- A row of choices with one lit (A.segment): equal widths, 4 px apart, 24 px tall. `lit` is the
-- chosen index (nil: none), `onPick(i)` runs on a click, `tips[i]` is that choice's tooltip.
local function newSegment() return A.segment(overlay) end
local function segments(x, y, w, labels, lit, onPick, tips)
  local n = #labels
  local each = math.floor((w - 4 * (n - 1)) / n)
  for i, label in ipairs(labels) do
    local b = take("segment", newSegment)
    b:SetSize(each, 24)
    b:SetPoint("TOPLEFT", content, "TOPLEFT", x + (i - 1) * (each + 4), -y)
    b:SetLabel(label)
    b.codexLabel, b.codexOn = label, i == lit
    b.codexPaper = ns.ui.onPaper
    b:SetLook(i == lit)
    b:SetScript("OnClick", function() onPick(i) end)
    b.tipTitle, b.tipText = tips and tips[i] and label or nil, tips and tips[i] or nil
  end
  return 24
end

-- A check box with its label (for on/off settings).
local function newCheck() return A.check(overlay) end
local function check(label, x, y, on, onClick, tip, color, labelWidth)
  local cb = take("check", newCheck)
  cb:SetPoint("TOPLEFT", content, "TOPLEFT", x, -y)
  cb.label:SetWidth(labelWidth or 0)
  cb.label:SetJustifyH("LEFT")
  cb:SetLabel(label)
  if labelWidth and cb.SetHitRectInsets then
    cb:SetHitRectInsets(0, -math.min(labelWidth + 4, cb.label:GetStringWidth() + 8), 0, 0)
  end
  cb.label:SetTextColor(rgba(color or ns.ui.onPaper and C.ink or C.light))
  if cb.SetPaper then cb:SetPaper(ns.ui.onPaper) end
  cb:SetLook(on)
  cb:SetScript("OnClick", onClick)
  cb.tipTitle, cb.tipText = tip and label or nil, tip
  return cb
end

-- An invisible clickable strip (for talent rows).
local function newHit()
  local f = CreateFrame("Button", nil, overlay)
  local hl = f:CreateTexture(nil, "HIGHLIGHT"); hl:SetAllPoints(); hl:SetColorTexture(C.accent[1], C.accent[2], C.accent[3], 0.1)
  f:SetScript("OnEnter", showTip); f:SetScript("OnLeave", hideTip)
  return f
end

local function goldRuleAt(y)
  local half = (W - 20) / 2
  local l = rect(0, y, half, 1, { 1, 1, 1, 1 }, "border", nil, "fade"); ns.fadeAccent(l, "HORIZONTAL", 0, 0.8)
  local r = rect(half + 20, y, half, 1, { 1, 1, 1, 1 }, "border", nil, "fade"); ns.fadeAccent(r, "HORIZONTAL", 0.8, 0)
  local g = rect(W / 2 - 4, y - 3, 7, 7, C.gem, "border", nil, "gem")
  if g.SetRotation then g:SetRotation(math.rad(45)) end
end

local function sectionTitle(str, y, sub)
  if bookMode then
    -- a bound page's heading: gold, a diamond where its faint rule starts
    local g = C.gold
    if A.kit() then return A.book.kit.heading(ns.ui, str, 0, y, W, sub) end
    local h = T(str, 0, y, W, "head", C.gold)
    if sub then T(sub, 0, y + 4, W, "small", C.dim, "RIGHT") end
    rect(12, y + h + 6, W - 12, 1, { g[1], g[2], g[3], 0.3 }, "border")
    local gem = rect(1, y + h + 3, 6, 6, { g[1], g[2], g[3], 0.8 }, "border", 1, "gem")
    if gem.SetRotation then gem:SetRotation(math.rad(45)) end
    return h + 16
  end
  local h = T(str, 0, y, W, "head", C.gold)
  if sub then T(sub, 0, y + 4, W, "small", C.dim, "RIGHT") end
  goldRuleAt(y + h + 6)
  return h + 16
end

local function testBanner(level)
  ns.showToast(level, true, true)
  if PlaySound then pcall(PlaySound, 888) end
end

----------------------------------------------------------------------------
-- Controller and keyboard drawing: glyphs like Forever's gamepad UI, keycaps like a keyboard
----------------------------------------------------------------------------

-- A filled circle (the game makes any texture round with SetPortraitToTexture), else a square.
local function newDisc() return top:CreateTexture(nil, "ARTWORK") end
-- (SetPortraitToTexture can't round a plain white texture in Forever, so it's a round white file.)
local round = nil
local function disc(cx, cy, size, color, sub)
  local t = take("disc", newDisc)
  t:SetDrawLayer("ARTWORK", sub or 0)
  if round == nil then
    round = A.hasFile(A.FILES.circle)
    A.report["round shapes"] = round and "ok" or "square"
  end
  if round then
    t:SetTexture(A.FILES.circle)
    t:SetTexCoord(0, 1, 0, 1)
    t:SetVertexColor(color[1], color[2], color[3])
    t:SetAlpha(color[4] or 1)
  else
    t:SetColorTexture(rgba(color))
    t:SetAlpha(1)
  end
  t:SetSize(size, size)
  t:SetPoint("CENTER", content, "TOPLEFT", cx, -cy)
  return t
end

-- A straight stroke centred on (cx, cy), turned `deg` degrees anticlockwise.
local canTurn = nil
local function bar(cx, cy, len, thick, deg, color, sub)
  local t = take("texTopbar", newTexTop)
  t:SetDrawLayer("ARTWORK", sub or 3)
  t:SetColorTexture(rgba(color))
  t:SetPoint("CENTER", content, "TOPLEFT", cx, -cy)
  if canTurn == nil then canTurn = t.SetRotation ~= nil end
  deg = deg or 0
  if deg == 90 or deg == -90 then
    t:SetSize(thick, len) -- upright strokes need no rotation
    deg = 0
  else
    t:SetSize(len, thick)
  end
  if canTurn then t:SetRotation(math.rad(deg)) end
  return t
end

-- Where each face button sits (by its Xbox letter) and its colour on each controller.
local FACE_POS = { Y = { 0, -1 }, X = { -1, 0 }, B = { 1, 0 }, A = { 0, 1 } }
local DPAD_POS = { Up = { 0, -1 }, Left = { -1, 0 }, Right = { 1, 0 }, Down = { 0, 1 } }
local XBOX_INK = { A = { 0.45, 0.82, 0.3, 1 }, B = { 0.92, 0.32, 0.26, 1 }, X = { 0.3, 0.58, 0.98, 1 }, Y = { 1, 0.82, 0.22, 1 } }
local PS_INK = { Cross = { 0.55, 0.72, 1, 1 }, Circle = { 1, 0.42, 0.46, 1 }, Square = { 1, 0.58, 0.86, 1 }, Triangle = { 0.38, 0.88, 0.66, 1 } }

local function padKind() return ns.db().pad or "xbox" end
local function padNames() return ns.PADS[padKind()] or ns.PADS.xbox end

-- A binding's note in brackets, e.g. "1 (in Bear Form)" -> "1", "in Bear Form".
local function splitNote(raw)
  raw = plain(raw)
  local note = raw:match("%((.-)%)")
  return (raw:gsub("%s*%b()", ""):gsub("^%s+", ""):gsub("%s+$", "")), note
end

-- Split a guide binding like "RT+A" or "LT+RT+(left arrow)" into modifiers and a button.
local function parsePad(raw)
  local out = { mods = {} }
  local body, note = splitNote(raw)
  out.note = note
  for token in (body .. "+"):gmatch("(.-)%+") do
    local t = plain(token):gsub("^%s+", ""):gsub("%s+$", "")
    if t == "LT" then out.mods[#out.mods + 1] = "L"
    elseif t == "RT" then out.mods[#out.mods + 1] = "R"
    elseif FACE_POS[t] then out.face = t
    elseif DPAD_POS[t] then out.dir = t
    elseif t ~= "" then out.other = (out.other and (out.other .. "+") or "") .. t end
  end
  return out
end

-- One face button: a dark disc with a rim, holding the letter or PlayStation shape.
local function faceGlyph(cx, cy, size, letter, dim)
  local a = dim and 0.4 or 1
  disc(cx, cy, size, { 0.62, 0.55, 0.42, a }, 0)
  disc(cx, cy, size - 3, { 0.07, 0.07, 0.08, dim and 0.7 or 1 }, 1)
  local name = padNames()[letter]
  local kind = padKind()
  local th = math.max(2, math.floor(size / 9 + 0.5))
  if kind == "ps" and canTurn ~= false and PS_INK[name] then
    local ink = PS_INK[name]
    ink = { ink[1], ink[2], ink[3], a }
    local s = size * 0.5
    if name == "Cross" then
      bar(cx, cy, s, th, 45, ink); bar(cx, cy, s, th, -45, ink)
    elseif name == "Square" then
      local h = s * 0.42
      bar(cx, cy - h, s * 0.84 + th, th, 0, ink); bar(cx, cy + h, s * 0.84 + th, th, 0, ink)
      bar(cx - h, cy, s * 0.84, th, 90, ink); bar(cx + h, cy, s * 0.84, th, 90, ink)
    elseif name == "Triangle" then
      local L = s * 1.05
      local hh = L * 0.866
      bar(cx, cy + hh / 3, L, th, 0, ink)
      bar(cx - L / 4, cy - hh / 6, L, th, 60, ink)
      bar(cx + L / 4, cy - hh / 6, L, th, -60, ink)
    else -- Circle: a ring of short strokes (round textures may not exist, rotation does)
      local R, n = s * 0.5, 12
      local seg = 2 * R * math.sin(math.pi / n) + 1.5
      for i = 0, n - 1 do
        local a = (i + 0.5) * 2 * math.pi / n
        bar(cx + R * math.cos(a), cy - R * math.sin(a), seg, th, math.deg(a) + 90, ink)
      end
    end
    return
  end
  local ink = kind == "xbox" and XBOX_INK[letter] or { 0.95, 0.95, 0.95, 1 }
  local _, fs = T(kind == "ps" and (name or letter):sub(1, 1) or (name or letter), cx - size / 2, cy - 7, size, "label",
    { ink[1], ink[2], ink[3], a }, "CENTER", true)
  return fs
end

-- A d-pad with the pressed direction lit.
local function dpadGlyph(cx, cy, size, dir, dim)
  local a = dim and 0.4 or 1
  disc(cx, cy, size, { 0.62, 0.55, 0.42, a }, 0)
  disc(cx, cy, size - 3, { 0.07, 0.07, 0.08, dim and 0.7 or 1 }, 1)
  local arm, th = size * 0.62, size * 0.22
  bar(cx, cy, arm, th, 0, { 0.45, 0.45, 0.47, a }, 2)
  bar(cx, cy, arm, th, 90, { 0.45, 0.45, 0.47, a }, 2)
  local p = DPAD_POS[dir]
  if p then
    local off = size * 0.19
    bar(cx + p[1] * off, cy + p[2] * off, arm * 0.4, th, p[1] ~= 0 and 0 or 90, { C.accent[1], C.accent[2], C.accent[3], a }, 4)
  end
end

local function glyph(cx, cy, size, b, dim)
  if b.face then faceGlyph(cx, cy, size, b.face, dim)
  elseif b.dir then dpadGlyph(cx, cy, size, b.dir, dim) end
end

-- A modifier badge (LT/RT, L2/R2, ZL/ZR) in the style of Forever's on-screen R1 / R2 tags.
local function padBadge(text, x, y)
  local _, fs = T(text, x, y + 4, 200, "label", { 1, 1, 1, 1 }, "LEFT")
  local w = math.max(26, fs:GetStringWidth() + 14)
  fs:SetWidth(w); fs:SetJustifyH("CENTER"); fs:ClearAllPoints(); fs:SetPoint("TOPLEFT", content, "TOPLEFT", x, -(y + 4))
  plate(x, y, w, 20, { 0.14, 0.12, 0.1, 0.96 }, { 0.66, 0.58, 0.44, 1 })
  return w
end

-- A whole controller binding, e.g.  [R2] + (X)  - returns its width.
local function padCombo(raw, x, y)
  local b = parsePad(raw)
  local P = padNames()
  local cx = x
  for i, m in ipairs(b.mods) do
    if i > 1 then T("+", cx + 1, y + 3, 12, "label", C.dim, "LEFT"); cx = cx + 12 end
    cx = cx + padBadge(P[m], cx, y) + 3
  end
  if b.face or b.dir then
    if #b.mods > 0 then T("+", cx + 1, y + 3, 12, "label", C.dim, "LEFT"); cx = cx + 12 end
    glyph(cx + 11, y + 10, 22, b)
    cx = cx + 24
  end
  if b.other then
    if cx > x then T("+", cx + 1, y + 3, 12, "label", C.dim, "LEFT"); cx = cx + 12 end
    cx = cx + padBadge(b.other, cx, y) + 3
  end
  if b.note then
    local _, fs = T(b.note, cx + 4, y + 4, 140, "small", C.dim, "LEFT")
    cx = cx + 8 + fs:GetStringWidth()
  end
  return cx - x
end

-- A keyboard key: a light keycap with a dark legend. Combos like "Shift+2" become two caps.
local function keycap(text, x, y)
  local _, fs = T(text, x, y + 4, 200, "label", { 0.1, 0.09, 0.08, 1 }, "LEFT")
  local w = math.max(24, fs:GetStringWidth() + 14)
  fs:SetWidth(w); fs:SetJustifyH("CENTER"); fs:ClearAllPoints(); fs:SetPoint("TOPLEFT", content, "TOPLEFT", x, -(y + 4))
  fs:SetShadowOffset(0, 0)
  plate(x, y, w, 20, { 0.84, 0.82, 0.76, 1 }, { 0.32, 0.3, 0.27, 1 })
  -- the key's face, painted directly (a tinted tooltip background comes out dark in Forever)
  rect(x + 2, y + 2, w - 4, 16, { 0.86, 0.84, 0.78, 1 }, "border", 2)
  rect(x + 2, y + 2, w - 4, 3, { 0.96, 0.95, 0.91, 1 }, "border", 3) -- light top edge
  rect(x + 2, y + 15, w - 4, 3, { 0.6, 0.58, 0.53, 1 }, "border", 3)  -- the key's front edge
  return w
end

local function keyCombo(raw, x, y)
  local cx = x
  local parts = {}
  local body, note = splitNote(raw)
  for token in (body .. "+"):gmatch("(.-)%+") do
    token = token:gsub("^%s+", ""):gsub("%s+$", "")
    if token ~= "" then parts[#parts + 1] = token end
  end
  for i, k in ipairs(parts) do
    if i > 1 then T("+", cx + 1, y + 3, 12, "label", C.dim, "LEFT"); cx = cx + 12 end
    cx = cx + keycap(k, cx, y) + 2
  end
  if note then
    local _, fs = T(note, cx + 4, y + 4, 140, "small", C.dim, "LEFT")
    cx = cx + 8 + fs:GetStringWidth()
  end
  return cx - x
end

local function macroTip(m)
  return m.tips and padText(table.concat(m.tips, "\n")) or nil
end

-- The controller mock-up: one panel per modifier set (R2, L2, L2 + R2 ...), the d-pad on the left
-- and the face buttons on the right, with each macro's icon on the button it goes on.
local function controllerMock(list, y)
  local groups, order = {}, {}
  for _, m in ipairs(list) do
    if m.pad ~= "" then
      local b = parsePad(m.pad)
      if b.face or b.dir then
        local key = table.concat(b.mods, "+")
        if not groups[key] then
          groups[key] = { mods = b.mods, face = {}, dir = {} }
          order[#order + 1] = key
        end
        local g = groups[key]
        local slots = b.face and g.face or g.dir
        local at = b.face or b.dir
        -- one button can carry several macros (a druid's cat and bear Fight, used in different forms)
        slots[at] = slots[at] or {}
        table.insert(slots[at], m)
      end
    end
  end
  if #order == 0 then return 0 end
  -- laid out like the controller: L2 on the left, R2 on the right, then combos (L2 + R2) and
  -- unmodified buttons centred underneath, one row each
  local rank = { L = 1, R = 2, ["L+R"] = 3, [""] = 4 }
  table.sort(order, function(a, b) return (rank[a] or 9) < (rank[b] or 9) end)
  local P = padNames()
  local pw, ph, gap = (W - 40) / 2, 166, 8
  local slots, row = {}, 0
  local sides = groups.L or groups.R
  for _, key in ipairs(order) do
    if key == "L" then slots[key] = { 14, 0 }
    elseif key == "R" then slots[key] = { 14 + pw + gap, 0 }
    else
      row = row + 1
      slots[key] = { math.floor((W - pw) / 2), sides and row or row - 1 }
    end
  end
  local rows = (sides and 1 or 0) + row
  for _, key in ipairs(order) do
    local g = groups[key]
    local px = slots[key][1]
    local py = y + slots[key][2] * (ph + gap)
    g.px = px
    -- header: "Hold [L2] + [R2]"
    local hx = px + 10
    T(#g.mods > 0 and "HOLD" or "PRESS", hx, py + 12, 60, "label", C.dim, "LEFT")
    hx = hx + 44
    for k, mod in ipairs(g.mods) do
      if k > 1 then T("+", hx + 1, py + 11, 12, "label", C.dim, "LEFT"); hx = hx + 12 end
      hx = hx + padBadge(P[mod], hx, py + 8) + 3
    end
    -- the two diamonds
    local cyD = py + 100
    local sets = {}
    if next(g.dir) then sets[#sets + 1] = { pos = DPAD_POS, slots = g.dir, isDir = true } end
    if next(g.face) then sets[#sets + 1] = { pos = FACE_POS, slots = g.face } end
    for k, set in ipairs(sets) do
      -- one diamond: centred; two: d-pad on the left, face buttons on the right
      set.cx = px + pw * (#sets == 1 and 0.5 or (k == 1 and 0.26 or 0.74))
    end
    for _, set in ipairs(sets) do
      for name, p in pairs(set.pos) do
        local sx, sy = set.cx + p[1] * 40, cyD + p[2] * 40
        local ms = set.slots[name]
        local b = set.isDir and { dir = name } or { face = name }
        if ms and #ms > 1 then
          -- shared button (a druid's caster, Bear and Cat Fight, used in different forms): up to three
          -- icons, overlapped, the first on top, each with its own tooltip
          local n = math.min(#ms, 3)
          local size, step = n == 2 and 25 or 21, n == 2 and 10 or 7
          for k = n, 1, -1 do
            local m = ms[k]
            local f = icon(m.icon, sx - 17 + (k - 1) * step, sy - 17 + (k - 1) * step, size, m.name, macroTip(m))
            f:SetFrameLevel(overlay:GetFrameLevel() + 1 + (n - k))
          end
          glyph(sx + 13, sy + 13, 16, b)
        elseif ms then
          local m = ms[1]
          icon(m.icon, sx - 17, sy - 17, 34, m.name, macroTip(m))
          glyph(sx + 13, sy + 13, 16, b)
        else
          rect(sx - 17, sy - 17, 34, 34, { 0.3, 0.27, 0.22, 0.8 }, "border", 1)
          rect(sx - 16, sy - 16, 32, 32, { 0.03, 0.03, 0.04, 0.85 }, "border", 2)
          glyph(sx, sy, 20, b, true)
        end
      end
    end
  end
  ns.controllerLayout = groups -- where each button set was drawn (px), for /codex debug and tests
  return rows * ph + (rows - 1) * gap
end

-- The keyboard mock-up: an action bar with each macro on its key (hotkey in the corner,
-- like the game's own bars) and the keycap under it.
local function keyboardMock(list, y)
  local keys = {}
  for _, m in ipairs(list) do
    if m.kb ~= "" then keys[#keys + 1] = m end
  end
  if #keys == 0 then return 0 end
  table.sort(keys, function(a, b)
    local ka, kb = splitNote(a.kb), splitNote(b.kb)
    local na, nb = tonumber(ka), tonumber(kb)
    if na and nb then return na < nb end
    if na or nb then return na ~= nil end
    return ka < kb
  end)
  local slot, step = 40, 78
  local perRow = math.floor((W - 28) / step)
  local rows = math.ceil(#keys / perRow)
  for i, m in ipairs(keys) do
    local col, row = (i - 1) % perRow, math.floor((i - 1) / perRow)
    local cx = 14 + col * step + step / 2
    local sy = y + row * 84
    -- the bar's empty slot art behind the button
    rect(cx - slot / 2 - 3, sy - 3, slot + 6, slot + 6, { 0.22, 0.2, 0.17, 0.9 }, "border", 0)
    icon(m.icon, cx - slot / 2, sy, slot, m.name, macroTip(m))
    -- hotkey text as the game's bars write it: Shift+1 -> s-1
    local hot = splitNote(m.kb):gsub("Shift%+", "s-"):gsub("Ctrl%+", "c-"):gsub("Alt%+", "a-")
    T(hot, cx - slot / 2, sy + 2, slot - 3, "small", { 0.9, 0.9, 0.9, 1 }, "RIGHT", true)
    -- the macro's name under its button
    local _, fs = T(m.name, cx - step / 2, sy + slot + 8, step, "small", C.light, "CENTER")
    fs:SetWordWrap(false)
  end
  return rows * 84 - 18
end

----------------------------------------------------------------------------
-- Tabs
----------------------------------------------------------------------------

-- Spells in two columns. Each row is as tall as its tallest entry, so long notes that wrap
-- push the next row (and the card's bottom edge) down instead of running over them.
local function spellIconsGrid(t, y, x0, width, light)
  local col = (width - 8) / 2
  local rowTop, rowH = y, 0
  for k, s in ipairs(t.spells) do
    local i = k - 1
    if i > 0 and i % 2 == 0 then rowTop, rowH = rowTop + rowH + 8, 0 end
    local cx = x0 + (i % 2) * col
    icon(t.icons and t.icons[k], cx, rowTop, 32, plain(s), t.notes and plain(t.notes[k]) or nil)
    local h = T(plain(s), cx + 40, rowTop + 1, col - 48, "body", light and C.light or C.ink)
    if t.notes and t.notes[k] and t.notes[k] ~= "" then
      h = h + 3 + T(plain(t.notes[k]), cx + 40, rowTop + h + 4, col - 48, "small", light and C.dim or C.inkSoft)
    end
    rowH = math.max(rowH, 32, h + 2)
  end
  if #t.spells == 0 then return 0 end
  return rowTop + rowH - y + 4
end

local renderers = {}
-- The tabs drawn as bound pages (see box): the Leveling group, Stats and Gold, Settings.
local BOOK_TABS = { level = true, talents = true, trainer = true, macros = true, tips = true, settings = true,
  stats = true, gold = true, characters = true, loot = true }
function ns.isBookTab(key) return BOOK_TABS[key] and A.book.kit.on() or false end

-- The pace card's pieces: durations, counts and the colours of the XP bar and the XP sources.
local XP_FILL, RESTED_FILL, BAR_TRACK = { 0.58, 0.31, 0.75, 1 }, { 0.25, 0.4, 0.85, 1 }, { 0.05, 0.05, 0.08, 0.9 }
local SOURCE_COLORS = { { 0.88, 0.7, 0.29, 1 }, { 0.77, 0.33, 0.29, 1 }, { 0.36, 0.45, 0.46, 1 } }
local function duration(seconds)
  local minutes = math.floor((tonumber(seconds) or 0) / 60 + 0.5)
  if minutes < 60 then return minutes .. " min" end
  return math.floor(minutes / 60) .. " h " .. (minutes % 60) .. " min"
end
local function plural(n, word) return n .. " " .. word .. (n == 1 and "" or "s") end

-- YOUR PACE for level V: on your own level the XP bar (rested in blue) and the time to the next
-- level at this session's rate; the time spent on V, its XP by source and the last three levels.
local function paceCard(V, y)
  local S, me = ns.stats, tonumber(UnitLevel("player")) or 1
  local top = y
  y = y + 12
  A.book.kit.label(ns.ui, "YOUR PACE", 16, y, 300)
  y = y + 22
  if ns.settingsLost then y = y + T("Counting since you logged in.", 16, y, W - 32, "small", C.dim) + 4 end
  local rate = ns.paceRate and ns.paceRate()
  if V == me then
    local cur, max = tonumber(ns.quests.try(UnitXP, "player")), tonumber(ns.quests.try(UnitXPMax, "player"))
    if cur and max and max > 0 then
      T("Level " .. V .. ": " .. ns.thousands(cur) .. " / " .. ns.thousands(max) .. " XP", 16, y, W / 2, "small", C.light)
      if rate and rate > 0 and max > cur and V < 60 then
        T("Level " .. (V + 1) .. " in about " .. duration((max - cur) / rate * 3600), W / 2, y, W / 2 - 16, "small",
          C.light, "RIGHT")
      end
      y = y + 16
      local bw = W - 32
      local done = math.min(1, math.max(0, cur / max))
      local rested = tonumber(ns.quests.try(GetXPExhaustion)) or 0
      if A.kit() then slice(14, y - 2, bw + 4, 16, "track", nil, nil, 0) else rect(16, y, bw, 12, BAR_TRACK) end
      local restedPart = math.min(1 - done, rested / max)
      if restedPart * bw >= 1 then rect(16 + done * bw, y, restedPart * bw, 12, RESTED_FILL, nil, 1) end
      if done * bw >= 1 then rect(16, y, done * bw, 12, XP_FILL, nil, 2) end
      if A.kit() then A.book.kit.gloss(ns.ui, 16, y, bw * math.min(1, done + restedPart), 12)
      else
        local g = C.gold
        A.book.frame(ns.ui, 15, y - 1, bw + 2, 14, { g[1], g[2], g[3], 0.4 }, 3)
      end
      y = y + 20
    end
  end
  local rec = S and S.levelRecord(V)
  if not rec then
    y = y + T("No stats for level " .. V .. " yet.", 16, y, W - 32, "body", C.dim) + 6
  else
    y = y + T(duration(rec.seconds) .. " on this level " .. (ns.settingsLost and "since you logged in" or "(all sessions)")
      .. (rec.fromPct and (" (counted from " .. rec.fromPct .. "%)") or ""), 16, y, W - 32, "body", C.light) + 4
    if V == me and rate then
      y = y + T(ns.thousands(rate) .. " XP per hour this session"
        .. ((rec.rested or 0) > 0 and (", " .. ns.thousands(rec.rested) .. " rested XP on this level") or ""), 16, y,
        W - 32, "small",
        C.light) + 6
    end
    local other = (rec.xp or 0) - (rec.questXP or 0) - (rec.killXP or 0)
    local chips = { "Quests " .. ns.thousands(rec.questXP) .. " XP, " .. (rec.quests or 0) .. " turned in",
      "Kills " .. ns.thousands(rec.killXP) .. " XP, " .. plural(rec.kills or 0, "kill") }
    if other > 0 then chips[3] = "Other " .. ns.thousands(other) .. " XP" end
    local cw = math.floor((W - 32) / 3)
    for i, text in ipairs(chips) do
      local x = 16 + (i - 1) * cw
      rect(x, y + 3, 9, 9, SOURCE_COLORS[i])
      T(text, x + 14, y, cw - 18, "small", C.light)
    end
    y = y + 20
  end
  local earlier = S and S.earlierLevels(math.min(V, me), 3) or {}
  if #earlier > 0 then
    y = y + 4
    A.book.kit.label(ns.ui, "LAST LEVELS", 16, y, 300, C.goldDim)
    y = y + 20
    local longest = 1
    for _, e in ipairs(earlier) do longest = math.max(longest, tonumber(e.record.seconds) or 0) end
    for _, e in ipairs(earlier) do
      local r = e.record
      T("Level " .. e.level, 16, y, 70, "small", C.light)
      A.book.kit.bar(ns.ui, 90, y + 3, 140, math.min(tonumber(r.seconds) or 0, longest - 0.01), longest, C.accent, 8)
      T(duration(r.seconds) .. ", " .. plural(r.quests or 0, "quest") .. ", " .. plural(r.kills or 0, "kill")
        .. ((r.deaths or 0) > 0 and (", " .. plural(r.deaths, "death")) or "")
        .. (r.fromPct and (" (counted from " .. r.fromPct .. "%)") or ""), 240, y, W - 256, "small", C.light)
      y = y + 18
    end
  end
  y = y + 8
  box(0, top, W, y - top, C.panel, C.edge)
  return y
end

----------------------------------------------------------------------------
-- The Leveling tabs are bound like the Journey (refresh lays the leather under them, and box()
-- draws the kit's tooled cards and sheets): a page header, framed icons, gold card labels.
----------------------------------------------------------------------------

local function kit() return A.book.kit end

-- A page's opening (the kit's header: a gold label, the title and a flourished rule).
local function pageHeader(label, title, tag, tagColor)
  return kit().header(ns.ui, W, label, title, nil, nil, tag, tagColor)
end

-- A gold diamond label inside a card; returns its height.
local function cardLabel(text, x, y, w, color)
  return kit().label(ns.ui, text, x, y, w or (W - x - 16), color)
end

-- An icon (with its tooltip) in a thin gold frame, the same seal the other book tabs use.
local function sealIcon(name, x, y, size, title, text)
  local g = C.gold
  rect(x - 3, y - 3, size + 6, size + 6, { 0, 0, 0, 0.35 }, "border")
  A.book.frame(ns.ui, x - 3, y - 3, size + 6, size + 6, { g[1], g[2], g[3], 0.55 }, 2)
  return icon(name, x, y, size, title, text)
end

-- THE ROAD AHEAD: the shown level and the six around it as cards (its talent, a trainer visit, new
-- macros); a click opens that level.
local function roadStrip(V, y)
  local me = tonumber(UnitLevel("player")) or 1
  local first = math.max(1, math.min(V - 1, 54))
  local last = math.min(60, first + 6)
  local n = last - first + 1
  local gap = 6
  local cw = math.floor((W - gap * (n - 1)) / n)
  local ch = 96
  y = y + cardLabel("THE ROAD AHEAD", 0, y, W - 120)
  T("click a level to open it", 0, y - 18, W, "small", C.dim, "RIGHT")
  y = y + 4
  for i = 0, n - 1 do
    local l = first + i
    local x = i * (cw + gap)
    local here = l == V
    box(x, y, cw, ch, C.panel, here and C.gold or C.edgeSoft)
    if here and A.kit() then
      -- lamplight behind the level you are looking at and a brass rim round it
      local g = C.gold
      A.piece(ns.ui, "glow", x + 4, y - 8, cw - 8, ch + 8, { g[1], g[2], g[3], 0.30 }, nil, 1)
      slice(x, y, cw, ch, "halo", { g[1], g[2], g[3], 1 }, "border", 1)
    elseif here then
      local a = C.accent or C.gold
      rect(x + 1, y + 1, cw - 2, ch - 2, { a[1], a[2], a[3], 0.16 })
      rect(x + 1, y + 1, cw - 2, 3, C.gold)
      rect(x + 1, y + ch - 4, cw - 2, 3, C.gold)
    elseif l == me then
      rect(x + 1, y + 1, cw - 2, 2, C.gold)
    end
    local ink = (here and C.light) or (l < me and C.dim or C.light)
    T((l == me and "YOU  " or "") .. "LEVEL " .. l, x + 4, y + 8, cw - 8, "label",
      (here or l == me) and C.gold or C.dim, "CENTER")
    local tip = {}
    local h, r = ns.talentAt(l)
    local t = ns.trainAt(l)
    local function headline(file, text)
      if file then kit().seal(ns.ui, file, x + math.floor(cw / 2) - 12, y + 26, 24) end
      local _, fs = T(text, x + 6, y + (file and 54 or 38), cw - 12, "small", ink, "CENTER")
      if fs and fs.SetWordWrap then fs:SetWordWrap(false) end
    end
    if l >= 10 and h then
      headline(h.icon, plain(h.name))
      tip[#tip + 1] = "Talent: " .. h.name .. " " .. r .. "/" .. h.max
    elseif l >= 10 and ns.talentUnplanned(l) then
      headline(nil, "No point planned")
      tip[#tip + 1] = "Your custom path has no point here yet."
    elseif t and #t.spells > 0 then
      headline(t.icons and t.icons[1], plain(((t.spells[1] or ""):gsub("%s*%(Rank %d+%)", ""))))
    else
      headline(nil, "Nothing new")
    end
    local marks = {}
    if t and #t.spells > 0 then
      marks[#marks + 1] = { "TRAIN", C.gold }
      tip[#tip + 1] = "Trainer: " .. plain(table.concat(t.spells, ", "))
    end
    local fresh = 0
    for _, m in ipairs(ns.macrosFor(l)) do if m.lo == l then fresh = fresh + 1 end end
    if fresh > 0 then
      marks[#marks + 1] = { "MACRO", C.green }
      tip[#tip + 1] = plural(fresh, "macro") .. " change here"
    end
    local mw = math.min(52, math.floor((cw - 12 - 4 * (#marks - 1)) / math.max(1, #marks)))
    local mx = x + math.floor((cw - (#marks * mw + 4 * (#marks - 1))) / 2)
    for k, mk in ipairs(marks) do kit().pill(ns.ui, mk[1], mx + (k - 1) * (mw + 4), y + ch - 22, mw, mk[2], 16) end
    ns.ui.hit(x, y, cw, ch, "Level " .. l, #tip > 0 and table.concat(tip, "\n") or "Nothing new at this level.",
      function() ns.ui.openLevel(l) end, "Road level " .. l)
  end
  return y + ch + 14
end

renderers.level = function(V)
  local me = tonumber(UnitLevel("player")) or 1
  local path = ns.talentPath and ns.talentPath()
  local y = pageHeader(V == me and "THIS LEVEL  -  YOUR LEVEL" or (V < me and "THIS LEVEL  -  BEHIND YOU" or "THIS LEVEL  -  COMING UP"),
    "Level " .. V .. ((ns.D and ns.D.guide) and ("  -  " .. plain(ns.D.guide)) or ""),
    path and path.spec and plain(path.spec):upper() or nil, C.gold)
  y = roadStrip(V, y)

  -- Talent card (parchment)
  local top = y
  y = y + 16
  if V >= 10 then
    local hit, rank, text = ns.talentAt(V)
    T("YOUR TALENT POINT", 18, y, 300, "label", C.inkSoft)
    T("Level " .. V, 18, y, W - 36, "label", C.inkSoft, "RIGHT")
    y = y + 20
    if hit then
      sealIcon(hit.icon, 20, y, 46, hit.name, plain(hit.why))
      local h = T(hit.name .. "  " .. rank .. "/" .. hit.max, 80, y + 2, W - 104, "head", C.ink)
      T(hit.tree, 80, y + h + 4, W - 104, "small", C.inkSoft)
      y = y + math.max(54, h + 22)
      y = y + T(plain(text), 18, y, W - (C.eui and 36 or 220), "body", C.ink) + 16
    elseif ns.talentUnplanned(V) then
      y = y + T("Your custom path has no point for level " .. V .. " yet. Plan it on the Talents tab.", 18, y, W - 36, "body", C.ink) + 16
    end
  else
    T("YOUR TALENT POINT", 18, y, 300, "label", C.inkSoft)
    y = y + 20
    y = y + T("Talents start at level 10. Until then, train every new spell and rank.", 18, y, W - 36, "body", C.ink) + 16
  end
  if y - top >= 96 and not C.eui then -- arms on the wall, in the sheet's free corner
    A.book.plate(ns.ui, "armory", W - 196, y - 94, 176, { C.ink[1], C.ink[2], C.ink[3], 0.4 })
  end
  box(0, top, W, y - top, C.parch, C.edge)
  y = y + 14

  -- Trainer card (dark)
  top = y
  y = y + 14
  local t = ns.trainAt(V)
  local n = ns.nextTrain(V)
  if t then
    y = y + cardLabel("AT YOUR TRAINER NOW", 16, y) + 6
    y = y + spellIconsGrid(t, y, 18, W - 36, true)
  elseif n then
    y = y + cardLabel("NEXT TRAINER VISIT  -  LEVEL " .. n.level, 16, y) + 6
    y = y + spellIconsGrid(n, y, 18, W - 36, true)
  else
    y = y + cardLabel("TRAINER", 16, y) + 4
    y = y + T("Nothing left to train on your path.", 18, y, W - 36, "body", C.dim) + 6
  end
  y = y + 8
  box(0, top, W, y - top, C.panel, C.edge)
  y = y + 14

  -- Macros card
  top = y
  y = y + 14
  local list = ns.macrosFor(V)
  cardLabel("YOUR MACROS AT LEVEL " .. V, 16, y, W - 190)
  btn("Set up macros", W - 156, y - 4, 140, function() ns.setupMacros(false) end, true,
    "Creates or updates this character's macros for your current level.")
  y = y + 28
  local rule = C.edgeSoft or C.edge
  for mi, m in ipairs(list) do
    sealIcon(m.icon, 20, y, 26, m.name, macroTip(m))
    T(m.name, 56, y + 6, 170, "body", C.light)
    local x = 236
    if m.pad ~= "" then x = x + padCombo(m.pad, x, y + 3) + 22 end
    if m.kb ~= "" then x = math.max(x, 406) + keyCombo(m.kb, math.max(x, 406), y + 3) + 16 end
    local tx = math.max(x, 470)
    if m.lo == V then
      kit().pill(ns.ui, "NEW", tx, y + 6, 38, C.green, 16)
      tx = tx + 46
    end
    local what = (m.title and m.title ~= "" and m.title) or (m.tips and m.tips[1]) or ""
    if what ~= "" and tx < W - 80 then
      local _, fs = T(plain(what), tx, y + 8, W - 16 - tx, "small", C.dim)
      if fs and fs.SetWordWrap then fs:SetWordWrap(false) end
    end
    if mi < #list then rect(16, y + 31, W - 32, 1, { rule[1], rule[2], rule[3], 0.35 }) end
    y = y + 34
  end
  if #list == 0 then y = y + T("No macros yet at this level.", 18, y, W - 36, "body", C.dim) + 6 end
  y = y + 6
  box(0, top, W, y - top, C.panel, C.edge)

  -- Pace card: the shown level's record from Stats.lua (all sessions), with your XP bar and this
  -- session's rate on your own level, XP by source and the levels before it
  y = paceCard(V, y + 14)
  return y + 10
end

----------------------------------------------------------------------------
-- Talents: the path cards, the game's tree and every point (TalentTab.lua)
----------------------------------------------------------------------------

renderers.talents = function(V) return ns.renderTalents(V) end

-- Trainer visits as a timeline: a gold line down the left, a medallion with each visit's level, the
-- visit at the shown level lit in the accent, the ones behind you folded and dimmed.
-- What your spellbook holds: lower(name) -> highest rank seen (0 = the book gives no rank), or nil
-- when the client can't list it. Modern C_SpellBook first, then the classic tab calls.
local WARM = { 1, 0.62, 0.25, 1 }

local function knownSpells()
  local seen, any = {}, false
  local function note(name, sub, id)
    name = ns.enSpell(name, id)
    if type(name) ~= "string" or name == "" then return end
    any = true
    local key = name:lower()
    local r = type(sub) == "string" and tonumber(sub:match("(%d+)")) or 0
    if (seen[key] or -1) < r then seen[key] = r end
  end
  local SB = C_SpellBook
  if SB and SB.GetNumSpellBookSkillLines and SB.GetSpellBookSkillLineInfo and SB.GetSpellBookItemName then
    local bank = (Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player) or 0
    local ok, n = pcall(SB.GetNumSpellBookSkillLines)
    for l = 1, (ok and tonumber(n)) or 0 do
      local ok2, info = pcall(SB.GetSpellBookSkillLineInfo, l)
      if ok2 and type(info) == "table" then
        local off, cnt = tonumber(info.itemIndexOffset) or 0, tonumber(info.numSpellBookItems) or 0
        for i = off + 1, off + cnt do
          local ok3, name, sub, id = pcall(SB.GetSpellBookItemName, i, bank)
          if ok3 then note(name, sub, id) end
        end
      end
    end
  end
  if not any and GetNumSpellTabs and GetSpellTabInfo and GetSpellBookItemName then
    local ok, n = pcall(GetNumSpellTabs)
    for tab = 1, (ok and tonumber(n)) or 0 do
      local ok2, _, _, off, cnt = pcall(GetSpellTabInfo, tab)
      off, cnt = tonumber(off) or 0, tonumber(cnt) or 0
      if ok2 then
        for i = off + 1, off + cnt do
          local ok3, name, sub, id = pcall(GetSpellBookItemName, i, BOOKTYPE_SPELL or "spell")
          if ok3 then note(name, sub, id) end
        end
      end
    end
  end
  return any and seen or nil
end
ns.knownSpells = knownSpells

-- One trainer line against the spellbook: true = learned, false = not yet, nil = can't tell (no
-- spellbook, or a book that shows no ranks for a rank above 1).
local REPLACED = { ["bear form"] = "dire bear form" } -- the later form takes the earlier one's place in the book
local function spellLearned(known, line)
  if not known then return nil end
  local name, rank = plain(line):match("^(.-)%s*%(Rank (%d+)%)%s*$")
  name = (name or plain(line)):lower()
  rank = tonumber(rank)
  local have = known[name] or known[REPLACED[name] or ""]
  if have == nil then
    -- a spell the book lists under another heading or hides (some passives): asking by name only
    -- answers for spells you know
    local byName = ns.localSpell((plain(line):gsub("%s*%(Rank %d+%)%s*$", "")))
    local function ask(fn) if type(fn) ~= "function" then return nil end local ok, v = pcall(fn, byName) return ok and v or nil end
    if not (ask(C_Spell and C_Spell.GetSpellInfo) or ask(GetSpellInfo)) then return false end
    have = 0
  end
  if not rank or rank <= 1 or have >= rank then return true end
  if have == 0 then return nil end
  return false
end

ns.spellLearned = spellLearned

-- Where a spell you haven't learned comes from, when that isn't the trainer (ns.spellSource).
local SOURCE_TAGS = { quest = " (quest)", book = " (book)", unsure = "" }

-- A folded visit's spell: its name, with "(book)" or "(quest)" while you don't have it.
local function foldName(t, k, sp)
  return plain(sp) .. (type(t.state[k]) == "string" and t.state[k] or "")
end

renderers.trainer = function(V)
  local me = tonumber(UnitLevel("player")) or 1
  local list = {}
  for _, t in ipairs(ns.trainVisits()) do list[#list + 1] = t end
  table.sort(list, function(a, b) return a.level < b.level end)
  local known = knownSpells()
  local left, spells, nextAt, owed = 0, 0, nil, 0
  for _, t in ipairs(list) do
    t.state = {}
    if t.level > me then
      left = left + 1
      spells = spells + #t.spells
      nextAt = nextAt or t.level
    else
      for k, sp in ipairs(t.spells) do
        t.state[k] = spellLearned(known, sp)
        -- a book or class quest spell you don't have is no trainer visit you owe
        if t.state[k] == false and ns.spellSource(sp) then t.state[k] = SOURCE_TAGS[ns.spellSource(sp)] end
        if t.state[k] == false then owed = owed + 1 end
      end
    end
  end
  local tag, tagColor = nextAt and ("NEXT: LV " .. nextAt) or "ALL TRAINED", nextAt and C.gold or C.green
  if owed > 0 then tag, tagColor = owed .. " TO TRAIN", C.orange or WARM end
  local y = pageHeader("TRAINER VISITS", "Every new spell and rank, by level", tag, tagColor)
  -- three figures
  local tiles = {
    { "VISITS AHEAD", tostring(left), "on your path" },
    { "SPELLS AND RANKS", tostring(spells + owed), owed > 0 and (owed .. " you can train now") or "still to learn" },
    owed > 0 and { "NEXT VISIT", "Now", "your level has new ranks" }
      or { "NEXT VISIT", nextAt and ("Level " .. nextAt) or "-", nextAt and (nextAt - me == 1 and "at your next level" or ("in " .. (nextAt - me) .. " levels")) or "nothing left" },
  }
  local tw = math.floor((W - 16) / 3)
  for i, tile in ipairs(tiles) do
    local x = (i - 1) * (tw + 8)
    box(x, y, tw, 58, C.panel, C.edgeSoft)
    T(tile[1], x + 12, y + 9, tw - 24, "label", C.gold)
    T(tile[2], x + 12, y + 24, tw - 24, "head", C.light)
    T(tile[3], x + tw - 12 - 160, y + 30, 160, "small", C.dim, "RIGHT")
  end
  y = y + 72
  if not known then
    y = y + T("Levels you have reached show as Reached: the game didn't list your spellbook, so the Codex can't tell what you trained.",
      0, y, W, "small", C.dim) + 10
  end
  local lineX = 22
  local first = y
  for _, t in ipairs(list) do
    local here = t.level == V
    local reached = t.level <= me
    local missing = 0
    for k = 1, #t.spells do if t.state[k] == false then missing = missing + 1 end end
    local unsure = false
    for k = 1, #t.spells do if reached and t.state[k] == nil then unsure = true end end
    local trained = reached and missing == 0 and not unsure
    local fold = reached and not here and missing == 0
    local top = y
    local cx = 50
    y = y + 12
    local status = here and "  -  THIS LEVEL" or (trained and "  -  trained" or (fold and "  -  reached" or ""))
    T("LEVEL " .. t.level .. status, cx + 14, y, W - cx - 28, "label",
      here and C.gold or (fold and C.dim or C.gold))
    if missing > 0 then kit().pill(ns.ui, missing .. " TO TRAIN", W - 106, y - 3, 90, C.orange or WARM, 18)
    elseif trained then kit().pill(ns.ui, "TRAINED", W - 86, y - 3, 70, C.green, 18)
    elseif reached then kit().pill(ns.ui, "REACHED", W - 86, y - 3, 70, C.dim, 18)
    elseif t.level == nextAt then kit().pill(ns.ui, "NEXT", W - 86, y - 3, 70, C.gold, 18) end
    y = y + 20
    if fold then
      -- a visit behind you folds to one line of what it taught (hover for the notes)
      local h
      if A.kit() then
        -- each spell's icon and name, one after the other, on as many lines as they need
        local nx, ny, right = cx + 16, y - 2, W - 16
        for k, sp in ipairs(t.spells) do
          local _, fs = T(foldName(t, k, sp), nx + 24, ny + 5, 0, "small", C.dim)
          local need = 24 + (tonumber(fs:GetStringWidth()) or 0)
          if nx > cx + 16 and nx + need > right then
            nx, ny = cx + 16, ny + 24
            fs:SetPoint("TOPLEFT", content, "TOPLEFT", nx + 24, -(ny + 5))
          end
          local seal = kit().glyph(ns.ui, t.icons and t.icons[k] or ns.QUESTION_ICON, nx, ny, 19)
          if seal then seal:SetTexCoord(0.08, 0.92, 0.08, 0.92); seal:SetVertexColor(0.86, 0.86, 0.86) end
          nx = nx + need + 18
        end
        h = ny + 22 - y
      else
        local names = {}
        for k, sp in ipairs(t.spells) do names[#names + 1] = foldName(t, k, sp) end
        h = T(table.concat(names, ",  "), cx + 16, y, W - cx - 32, "small", C.dim)
      end
      local notes = {}
      for k, sp in ipairs(t.spells) do
        notes[#notes + 1] = plain(sp) .. ((t.notes and t.notes[k] and t.notes[k] ~= "") and (": " .. plain(t.notes[k])) or "")
      end
      ns.ui.hit(cx, top, W - cx, h + 42, "Level " .. t.level .. (trained and " (trained)" or " (reached)"), table.concat(notes, "\n"))
      y = y + h + 10
    else
      y = y + spellIconsGrid(t, y, cx + 16, W - cx - 32, true) + 6
    end
    -- the shown level: a dark card lit in the theme's accent with a gold edge (paper read as a white
    -- block on these small cards); a visit you still owe gets an orange edge
    local edge = here and C.gold or (missing > 0 and (C.orange or WARM) or C.edgeSoft)
    box(cx, top, W - cx, y - top, C.panel, edge)
    if here then
      local a = C.accent or C.gold
      rect(cx + 1, top + 1, W - cx - 2, y - top - 2, { a[1], a[2], a[3], 0.12 }, "border", 1)
      rect(cx + 1, top + 1, 3, y - top - 2, C.gold, "border", 2)
    end
    -- the medallion on the line
    local mc = here and C.gold or (fold and C.dim or C.goldDim or C.gold)
    local my = top + 10
    if A.kit() then
      -- a brass stud on the line, lit round the level you are looking at
      mc = here and C.gold or (fold and C.dim or C.light)
      if here then A.piece(ns.ui, "glow", lineX - 34, my - 20, 68, 68, { C.gold[1], C.gold[2], C.gold[3], 0.55 }, "border", 1) end
      A.piece(ns.ui, "disc", lineX - 19, my - 5, 38, 38, fold and { 0.62, 0.62, 0.62, 1 } or nil, "border", 2)
    else
      rect(lineX - 14, my, 28, 28, { 0, 0, 0, 0.75 }, "border", 2)
      A.book.frame(ns.ui, lineX - 14, my, 28, 28, { mc[1], mc[2], mc[3], 0.9 }, 3)
    end
    T(tostring(t.level), lineX - 14, my + 8, 28, "small", mc, "CENTER")
    y = y + 10
  end
  if #list == 0 then
    y = y + T("No trainer visits in this guide.", 0, y, W, "body", C.dim) + 10
  else
    local g = C.gold
    rect(lineX - 1, first, 2, math.max(0, y - first - 10), { g[1], g[2], g[3], 0.35 }, "border", 1)
  end
  return y
end

----------------------------------------------------------------------------
-- Macros: where each one goes on your controller and keyboard, then each macro in full
----------------------------------------------------------------------------

local PAD_NAMES = { xbox = "Xbox", ps = "PlayStation", switch = "Switch" }

renderers.macros = function(V)
  local list = ns.macrosFor(V)
  local path = ns.talentPath()
  local _, from = ns.pathMacros()
  local y = pageHeader("MACROS  -  HOVER A BUTTON FOR HOW IT WORKS", "Macros for level " .. V,
    plural(#list, "macro"):upper(), C.gold)
  -- the macros follow your talent path: its own set, or the guide's when it has none
  if path and path.custom then
    y = y + T("Your custom path uses the " .. ((from and from.spec) or ns.D.spec) ..
      " macros: that path shares the most points with yours.", 0, y, W, "small", C.gold) + 6
  elseif path and not path.guide then
    y = y + T(from and not from.guide and ("Built for the " .. path.spec .. " path.")
      or ("These macros are built for the " .. ns.D.spec .. " guide."), 0, y, W, "small", C.gold) + 6
  end
  local MB = ns.macroBars
  local h = T("Set up bars makes the macros and puts each on the controller button and keyboard key shown below, " ..
    "out of combat. Undo puts your old buttons back. Set up macros only makes them (Esc > Macros, character tab).",
    0, y, W, "small", C.dim)
  y = y + h + 10
  if MB then
    btn("Set up bars", 0, y, 130, function() MB.confirming = true; ns.refresh() end, true,
      "Makes this character's macros for level " .. UnitLevel("player") .. " and puts each on its controller button " ..
      "(page 1 of your controller bars) and keyboard key. What those buttons held before is kept for Undo.")
    btn("Set up macros", 138, y, 130, function() ns.setupMacros(false) end, false,
      "Only creates or updates this character's macros for your current level (" .. UnitLevel("player") .. ").")
  else
    btn("Set up macros", 0, y, 130, function() ns.setupMacros(false) end, true,
      "Creates or updates this character's macros for your current level (" .. UnitLevel("player") .. ").")
  end
  -- (the bars' own buttons follow in the same row)
  if MB then
    local x = 276
    local undoOn = MB.canUndo()
    if undoOn then
      btn("Undo bars", x, y, 110, function() MB.undo() end, false,
        "Puts back what your bar buttons and keys held before Set up bars.")
      x = x + 118
    end
    local loose = MB.unboundKeys()
    if #loose > 0 then
      local names = {}
      for i, u in ipairs(loose) do names[i] = u.label .. " (" .. u.name .. (u.was and (", now " .. u.was:lower()) or "") .. ")" end
      btn("Bind keys", x, y, 110, function() MB.bindKeys() end, false,
        "These keys press no action bar button, so Set up bars can't fill them: " .. table.concat(names, ", ") ..
        ". Bind keys binds each straight to its macro (no bar icon). Undo bars unbinds them.")
      x = x + 118
    end
    if undoOn or MB.auto() then
      if x + 206 > W then x, y = 0, y + 30 end
      check("Keep my bars set up", x + 4, y + 1, MB.auto(), function() MB.setAuto(not MB.auto()); ns.refresh() end,
        "After a level-up or a talent path switch, new macros go on their buttons by themselves (only ones on no bar yet).",
        nil, 200)
    end
  end
  y = y + 34
  if MB and MB.confirming then
    -- a second step, so a stray click (or an A press) never rearranges the bars
    local top = y
    y = y + 10
    y = y + T("Put your level " .. UnitLevel("player") .. " macros on your bars? This replaces what those controller " ..
      "buttons and keyboard keys hold now. Undo bars can put it back.", 14, y, W - 28, "small", C.light) + 8
    btn("Yes, set up my bars", 14, y, 170, function() MB.confirming = nil; MB.place(false) end, true,
      "Makes the macros and puts each on its button and key.")
    btn("Cancel", 192, y, 100, function() MB.confirming = nil; ns.refresh() end, false, "Leaves your bars as they are.")
    y = y + 32
    box(0, top, W, y - top, C.panel, C.edge)
    y = y + 12
  end
  if #list == 0 then
    y = y + T("No macros yet at this level.", 0, y, W, "body", C.dim) + 10
  else
    -- controller
    local top = y
    y = y + 14
    cardLabel("ON YOUR CONTROLLER", 16, y, 300)
    T((PAD_NAMES[padKind()] or "Xbox") .. " buttons  -  change in Settings", 16, y, W - 32, "small", C.dim, "RIGHT")
    y = y + 24
    local ch = controllerMock(list, y)
    if ch == 0 then y = y + T("None of these macros has a controller button.", 16, y, W - 32, "small", C.dim) + 4 end
    y = y + ch + 12
    box(0, top, W, y - top, C.panel, C.edge)
    y = y + 12
    -- keyboard
    top = y
    y = y + 14
    cardLabel("ON YOUR KEYBOARD", 16, y, 300)
    T("action bar keys", 16, y, W - 32, "small", C.dim, "RIGHT")
    y = y + 28
    local kh = keyboardMock(list, y)
    if kh == 0 then y = y + T("None of these macros has a key.", 16, y, W - 32, "small", C.dim) + 4 end
    y = y + kh + 14
    box(0, top, W, y - top, C.panel, C.edge)
    y = y + 14
  end
  -- each macro in full
  for _, m in ipairs(list) do
    local top = y
    y = y + 14
    sealIcon(m.icon, 18, y, 36, m.name, macroTip(m))
    T(plain(m.title or m.name), 66, y, 300, "head", C.gold)
    local details = "Levels " .. m.lo .. "-" .. m.hi
    if m.title and m.title ~= m.name then details = details .. "  -  Esc > Macros: " .. m.name end
    T(details, 66, y + 22, W - 160, "small", C.dim)
    btn("Copy", W - 82, y + 6, 64, function() ns.showMacroCopy(m) end, false,
      "Shows the macro text ready to copy, for making it yourself in Esc > Macros.")
    y = y + 48
    local bx = 18
    if m.pad ~= "" then
      T("CONTROLLER", bx, y + 5, 90, "label", C.dim)
      bx = bx + 84
      bx = bx + padCombo(m.pad, bx, y) + 24
    end
    if m.kb ~= "" then
      T("KEY", bx, y + 5, 40, "label", C.dim)
      keyCombo(m.kb, bx + 32, y)
    end
    if m.pad ~= "" or m.kb ~= "" then y = y + 30 end
    local codeTop = y
    local ch = T(m.body, 26, y + 8, W - 52, "mono", C.codeInk)
    rect(18, codeTop, W - 36, ch + 16, C.code, nil, 3)
    local g = C.gold
    A.book.frame(ns.ui, 18, codeTop, W - 36, ch + 16, { g[1], g[2], g[3], 0.25 }, 3)
    y = y + ch + 24
    for _, line in ipairs(m.tips or {}) do
      y = y + T("-  " .. padText(line), 26, y, W - 52, "small", C.light) + 4
    end
    y = y + 10
    box(0, top, W, y - top, C.panel, C.edge)
    y = y + 12
  end
  local soon = ns.comingMacros(V)
  if #soon > 0 then
    local s = {}
    for i = 1, math.min(#soon, 6) do s[#s + 1] = soon[i].name .. " at " .. soon[i].lo end
    y = y + T("Coming up:  " .. table.concat(s, ",  "), 0, y, W, "small", C.dim) + 6
  end
  return y
end

-- Tips: the chapter for the shown level on paper (its intro, then each step with its icon and
-- number), then the guide's other chapters as a contents list that opens their level.
renderers.tips = function(V)
  local b = ns.bracketFor(V)
  if not b then return T("No tips for this level yet.", 0, 0, W, "body", C.dim) end
  local y = pageHeader("TIPS  -  " .. plain(b.range):upper(), plain(b.title), "LEVEL " .. V, C.gold)
  local top = y
  y = y + 18
  T(plain(b.range):upper(), 22, y, W - 44, "label", C.inkSoft)
  y = y + 18
  y = y + T(plain(b.title), 22, y, W - 44, "title", C.ink) + 12
  y = y + T(padText(b.intro), 22, y, W - 44, "body", C.ink) + 16
  local ink = C.ink
  for i, step in ipairs(b.steps) do
    rect(22, y + 2, 22, 22, { ink[1], ink[2], ink[3], 0.12 }, "border", 1)
    A.book.frame(ns.ui, 22, y + 2, 22, 22, { ink[1], ink[2], ink[3], 0.45 }, 2)
    T(tostring(i), 22, y + 7, 22, "small", C.inkSoft, "CENTER")
    if b.stepIcons and b.stepIcons[i] then icon(b.stepIcons[i], 52, y, 26, nil, nil) end
    local h = T(padText(step), 88, y + 4, W - 112, "body", C.ink)
    y = y + math.max(32, h + 12)
  end
  y = y + 10
  box(0, top, W, y - top, C.parch, C.edge)
  y = y + 16

  -- the other chapters
  local chapters = {}
  for _, c in ipairs(ns.D and ns.D.br or {}) do chapters[#chapters + 1] = c end
  table.sort(chapters, function(a, c) return a.level < c.level end)
  if #chapters > 1 then
    top = y
    y = y + 14
    y = y + cardLabel("EVERY CHAPTER OF THE GUIDE", 16, y) + 6
    local per = W >= 700 and 2 or 1
    local cw = math.floor((W - 32 - 8 * (per - 1)) / per)
    for i, c in ipairs(chapters) do
      local x = 16 + ((i - 1) % per) * (cw + 8)
      local ry = y + math.floor((i - 1) / per) * 30
      local on = c == b
      local slip = on and A.kit() and A.book.kit.slip(ns.ui, x, ry, cw, 26)
      if slip then
      elseif on then rect(x, ry, cw, 26, C.btnOn, "border") ; rect(x, ry, 3, 26, C.gold, "border", 1) end
      if c.icon then icon(c.icon, x + 6, ry + 3, 20, nil, nil) end
      local _, fs = T(plain(c.range) .. "  -  " .. plain(c.title), x + 32, ry + 7, cw - 40, "small", slip and C.slipInk or on and C.btnOnInk or C.light)
      if fs and fs.SetWordWrap then fs:SetWordWrap(false) end
      ns.ui.hit(x, ry, cw, 26, plain(c.title), plain(c.range) .. ": open this chapter.",
        function() ns.ui.openLevel(c.level) end, "Chapter " .. plain(c.range))
    end
    y = y + math.ceil(#chapters / per) * 30 + 8
    box(0, top, W, y - top, C.panel, C.edgeSoft)
    y = y + 10
  end
  return y + 10
end

-- Shared by Settings and Quests > Guide setup. Sliders update only the secure buttons,
-- so dragging a thumb never rebuilds the setup card under the mouse. +/- buttons offer
-- the same offsets to controller users.
local function newOffsetSlider()
  local slider = CreateFrame("Slider", nil, overlay)
  slider:SetOrientation("HORIZONTAL")
  slider:SetValueStep(1)
  ns.try(slider.SetObeyStepOnDrag, slider, true)
  slider.track = slider:CreateTexture(nil, "BACKGROUND")
  slider.track:SetPoint("LEFT", 0, 0)
  slider.track:SetPoint("RIGHT", 0, 0)
  slider.track:SetHeight(4)
  slider.thumb = slider:CreateTexture(nil, "ARTWORK")
  slider.thumb:SetSize(12, 20)
  slider:SetThumbTexture(slider.thumb)
  return slider
end

local function questButtonOptions(y, x, w) -- on a dark card
  local db = ns.db()
  local ink, soft = C.light, C.dim
  btn(ns.questButtonsUnlocked() and "Lock button dragging" or "Unlock button dragging", x, y, 190, function()
    ns.toggleQuestButtonDragging()
    refresh()
  end, ns.questButtonsUnlocked(), "Show drag handles for both buttons, even when this step has no quest item. Drag outside combat, then lock them here.")
  local h = T("Unlock, drag the Item and Target handles, then lock. Dragging pauses in combat.",
    x + 202, y + 3, w - 202, "small", soft)
  y = y + math.max(30, h + 8)
  local choices = { { "left", "Left" }, { "right", "Right" }, { "top", "Top" }, { "bottom", "Bottom" } }
  local function draw(kind, name, toggleLabel, offKey, tip)
    check(toggleLabel, x, y, not db[offKey], function()
      db[offKey] = not db[offKey]
      ns.placeQuestButtons()
      refresh()
    end, tip .. " Changes wait until you leave combat.")
    btn("Reset position", x + w - 116, y, 116, function()
      ns.resetQuestButtonLayout(kind)
      refresh()
    end, false, "Return this button to the left of the step window with no offsets.").codexLabel = "Reset " .. name:lower() .. " position"
    y = y + 30
    local side = ns.questButtonLayout(kind)
    T("Position", x, y + 5, 86, "body", ink)
    local each = math.floor((w - 92 - 12) / 4)
    for i, choice in ipairs(choices) do
      btn(choice[2], x + 92 + (i - 1) * (each + 4), y, each, function()
        local _, dx, dy = ns.questButtonLayout(kind)
        ns.setQuestButtonLayout(kind, choice[1], dx, dy)
        refresh()
      end, side == choice[1], "Place the " .. name:lower() .. " button at the " .. choice[1] .. " of the step window.").codexLabel = name .. " position: " .. choice[2]
    end
    y = y + 30
    local function offset(axis, label)
      local _, dx, dy = ns.questButtonLayout(kind)
      local value = axis == "x" and dx or dy
      T(label, x, y + 4, 86, "small", ink)
      local _, amount = T(value .. " px", x + w - 124, y + 4, 54, "small", ink, "CENTER")
      local slider = take("offsetSlider", newOffsetSlider)
      slider:SetPoint("TOPLEFT", content, "TOPLEFT", x + 98, -y)
      slider:SetSize(w - 238, 24)
      local own = ns.art.kit()
      if own then
        slice(x + 98, y + 8, w - 238, 8, "track")
        slider.track:SetColorTexture(0, 0, 0, 0)
        slider.thumb:SetSize(20, 20)
        ns.art.setPiece(slider.thumb, "disc")
      else
        slider.track:SetColorTexture(rgba(C.edge))
        slider.thumb:SetSize(12, 20)
        slider.thumb:SetTexCoord(0, 1, 0, 1)
        slider.thumb:SetVertexColor(1, 1, 1, 1)
        slider.thumb:SetColorTexture(rgba(C.gold))
      end
      slider.codexLabel = name .. " " .. label:lower() .. " offset"
      slider:SetScript("OnValueChanged", nil)
      local limit = ns.questButtonOffsetLimit()
      slider:SetMinMaxValues(-limit, limit)
      slider:SetValue(value)
      local function change(n)
        n = math.floor(math.max(-limit, math.min(limit, n)) + 0.5)
        local currentSide, currentX, currentY = ns.questButtonLayout(kind)
        ns.setQuestButtonLayout(kind, currentSide, axis == "x" and n or currentX, axis == "y" and n or currentY)
        amount:SetText(n .. " px")
      end
      slider:SetScript("OnValueChanged", function(_, n) change(n) end)
      for i, delta in ipairs({ -5, 5 }) do
        local symbol = delta < 0 and "-" or "+"
        btn(symbol, x + w - 64 + (i - 1) * 34, y, 30, function()
          local _, currentX, currentY = ns.questButtonLayout(kind)
          change((axis == "x" and currentX or currentY) + delta)
          refresh()
        end, false, "Move the button by 5 pixels.").codexLabel = slider.codexLabel .. " " .. symbol
      end
      y = y + 30
    end
    offset("x", "Horizontal")
    offset("y", "Vertical")
    y = y + 8
  end
  draw("item", "Quest item", "Show the quest item button", "noQuestItem", "Use the current step's quest item.")
  draw("target", "Target", "Show the target button", "noQuestTarget", "Target the step's quest giver or creatures. Key Bindings > AddOns can give it a key.")
  y = y + T("Offsets: positive horizontal moves right; positive vertical moves up. Button changes wait until you leave combat.",
    x, y, w, "small", soft) + 12
  return y
end

-- Settings come in pages, picked by the strip at the top (kept for the session).
local SETTINGS_PAGES = { "General", "Questing", "Map and arrow", "Group", "Helpers" }
local settingsPage = "General"
local function settingsPageIndex()
  for i, name in ipairs(SETTINGS_PAGES) do if name == settingsPage then return i end end
  return 1
end

-- Settings is a bound book too: a spine of its pages on the left (General, Questing, Map and arrow,
-- Group, Helpers), the page right of it, each section in its own tooled card with a gold label.
local SETTINGS_RAIL = 124
local SETTINGS_SPINE = {
  General = { "INV_Misc_Gear_01", "Window, theme", "The window, its look, the level-up banner, messages and journey cards." },
  Questing = { "INV_Misc_Book_08", "Route and helpers", "How the quest guide plans your route, and what it does for you at NPCs." },
  ["Map and arrow"] = { "INV_Misc_Map_01", "Arrow, map, step", "The arrow, map pins and lines, and the step window." },
  Group = { "Ability_Warrior_BattleShout", "Party play", "Party steps, quest sharing and party chat lines." },
  Helpers = { "INV_Misc_Bag_08", "Vendors and mail", "Trainers, professions, vendors, the mailbox, loot and price sharing." },
}

renderers.settings = function()
  local db = LevelingCodexDB
  local toast = ns.getToast()
  local K = A.book.kit
  local PX = SETTINGS_RAIL + 14
  local PW = W - PX
  local V = K.view(ns.ui, PX, 0, PW)
  local spine = SETTINGS_SPINE[settingsPage] or {}
  local y = K.header(V, PW, "SETTINGS  -  " .. (spine[2] or ""):upper(), settingsPage, nil, nil, "PAGE " .. settingsPageIndex() .. " OF " .. #SETTINGS_PAGES)
  if ns.settingsLost then
    local top = y
    y = y + 14
    y = y + T("Your settings from last time didn't load. WoW: Forever doesn't always load addon settings yet, so the defaults are in use. Set them again here if you like; the Codex works the same either way, and your macros still update.",
      PX + 18, y, PW - 36, "small", C.ink) + 14
    box(PX, top, PW, y - top, C.parch, C.edge)
    y = y + 14
  end
  local left, width = PX + 16, PW - 32
  local drawText, drawButton, drawCheck = T, btn, check
  local function T(str, x, ...) return drawText(str, left + x, ...) end
  local function btn(label, x, ...) return drawButton(label, left + x, ...) end
  local function row(label, x, w, on, fn, tip) return btn(label, x, y, w, function() fn(); refresh() end, on, tip) end
  local function tick(label, on, fn, tip)
    local cb = drawCheck(label, left, y, on, function() fn(); refresh() end, tip, nil, width - 30)
    y = y + math.max(28, cb.label:GetStringHeight() + 10)
  end
  -- Each section draws on one page of Settings (the strip at the top picks the page).
  local sections = {}
  sections[#sections + 1] = { "WINDOW WIDTH", "General", function()
    local selected = ns.windowWidthIndex()
    local each = math.min(136, math.floor((width - 16) / 3))
    for i, label in ipairs(ns.WINDOW_WIDTH_LABELS) do
      btn(label, (i - 1) * (each + 8), y, each, function() ns.setWindowWidthIndex(i) end, i == selected, ns.WINDOW_WIDTH_TIPS[i])
    end
    y = y + 38
  end }
  sections[#sections + 1] = { "POSITION LOCKS", "General", function()
    tick("Lock the Codex window", db.windowLocked, function() db.windowLocked = not db.windowLocked end,
      "Keeps the main Codex window from being dragged by its header.")
    if ns.moduleAvailable("QuestGuide") then
      tick("Lock the quest step window", db.questLocked, function() db.questLocked = not db.questLocked end,
        "Keeps the quest step window from being dragged.")
      tick("Lock the arrow", db.questArrowLocked, function() db.questArrowLocked = not db.questArrowLocked end,
        "Keeps the quest arrow from being dragged. Ctrl and the mouse wheel over it still change its size.")
    end
  end }
  sections[#sections + 1] = { "THEME", "General", function()
    local th = ns.themeKey or "forever"
    local each = math.min(150, math.floor((width - 12) / 3))
    row("Forever (teal)", 0, each, th == "forever", function() ns.setTheme("forever") end,
      "WoW: Forever's logo teal for the accents and highlights.")
    row("Codex (gold)", each + 6, each, th == "codex", function() ns.setTheme("codex") end,
      "The guide site's gold for the accents and highlights.")
    if ns.skinSupport.available() then
      row("External skin", 2 * (each + 6), each, th == "ellesmere", function() ns.setTheme("ellesmere") end,
        "Use your installed UI skin's panels, accent colour and font. Its skin settings can turn this off for the Codex.")
    end
    y = y + 40
  end }
  sections[#sections + 1] = { "CONTROLLER BUTTON NAMES", "General", function()
    local p = db.pad or "xbox"
    row("Xbox", 0, 120, p == "xbox", function() db.pad = "xbox" end)
    row("PlayStation", 126, 120, p == "ps", function() db.pad = "ps" end)
    row("Switch", 252, 120, p == "switch", function() db.pad = "switch" end)
    y = y + 40
  end }
  sections[#sections + 1] = { "LEVEL-UP BANNER", "General", function()
    tick("Show the level-up banner", not db.noToast, function() db.noToast = not db.noToast end,
      "A banner on each level-up with what the level brings: talent point, trainer spells and new macros.")
    row("Test level-up", 0, 120, toast and toast.testing, function()
      local t = ns.getToast()
      if t and t.unlocked then ns.setToastUnlocked(false) end
      testBanner(viewLevel or UnitLevel("player"))
    end, "Plays a level-up for the level shown in the header and keeps the banner up: drag it where you want it, change its size below, right-click it to close.")
    local unlocked = toast and toast.unlocked
    row(unlocked and "Lock banner" or "Move banner", 126, 120, unlocked, function()
      local t = ns.getToast()
      ns.setToastUnlocked(not (t and t.unlocked))
    end, "Shows the banner so you can drag it anywhere. Press again to lock it there.")
    row("Reset", 252, 80, false, function() db.toastPos = nil; db.toastScale = 1; ns.placeToast() end)
    y = y + 32
    T("Scale", 0, y + 4, 60, "body", C.light)
    row("-", 60, 28, false, function() db.toastScale = math.max(0.5, (db.toastScale or 1) - 0.1); ns.placeToast() end)
    T(math.floor((db.toastScale or 1) * 100 + 0.5) .. "%", 92, y + 4, 50, "body", C.gold, "CENTER")
    row("+", 146, 28, false, function() db.toastScale = math.min(2, (db.toastScale or 1) + 0.1); ns.placeToast() end)
    y = y + 40
  end }
  sections[#sections + 1] = { "MESSAGES AND MACROS", "General", function()
    tick("Level-up messages in chat", not db.quiet, function() db.quiet = not db.quiet end,
      "A few chat lines on each level-up: the talent to take, what to train and which macros changed.")
    tick("Keep my Codex macros up to date", not db.noAutoMacros, function() db.noAutoMacros = not db.noAutoMacros end,
      "After a level-up, macros the Codex made switch to the right version for your new level. Your own macros are never touched.")
    y = y + 12
  end }
  sections[#sections + 1] = { "JOURNEY POP-UPS", "General", function()
    tick("Show a card when the journal writes a big moment", not db.noJourneyCards,
      function() db.noJourneyCards = not db.noJourneyCards or nil end,
      "The \"A new line in your journey\" card at the top of the screen. The moment is still written in the Journey.")
    tick("Show \"Last time on your journey...\" when I log in", not db.noJourneyRecap,
      function() db.noJourneyRecap = not db.noJourneyRecap or nil end,
      "The recap card and chat line after a break.")
    tick("Show a card when a friend is near, a bond grows or a fellowship forms", not db.noSocialCards,
      function() db.noSocialCards = not db.noSocialCards or nil end,
      "Reunions, bonds, fellowships, signatures and toasts. They are still written in the Journey.")
    tick("Swap journal titles and signatures with other Codex players", not db.noJourneyShare,
      function() db.noJourneyShare = not db.noJourneyShare or nil end,
      "In a party, Codex players see each other's journal title and can sign each other's journals and raise toasts.")
    tick("Show my journal and notes on player tooltips", not db.noJourneyTooltip,
      function() db.noJourneyTooltip = not db.noJourneyTooltip or nil end,
      "Hover a player you know and the tooltip adds your bond, time together and your note about them.")
    tick("Remind me when Well-Rested or Camp Benefits is about to fade", not db.noCampNudge,
      function() db.noCampNudge = not db.noCampNudge or nil end,
      "A chat line about five minutes before your camp's buffs run out, so you can sit by a fire or unroll the bag again.")
    tick("Take a screenshot for each group portrait", db.journeyScreenshots,
      function() db.journeyScreenshots = not db.journeyScreenshots or nil end,
      "When a level or a boss is framed with your party, the game saves a screenshot too (in your Screenshots folder).")
    y = y + 8
  end }
  sections[#sections + 1] = { "TALENT WINDOW GUIDE", "Helpers", function()
    tick("Trace my talent in the talent window", not db.noTalentGuide, function() db.noTalentGuide = not db.noTalentGuide end,
      "When you have a talent point to spend and open your talent window, the Codex traces the talent to take and shows a card above the window.")
    tick("Offer a Learn button for my path's points", not db.noTalentLearn, function() db.noTalentLearn = not db.noTalentLearn end,
      "On the talent window's card and the Talents tab: one click spends your unspent points on your path, in level order. Never in combat.")
    y = y + 12
  end }
  sections[#sections + 1] = { "CLASS TRAINERS", "Helpers", function()
    tick("Show what to train at my class trainer", not db.noTrainerGuide, function() db.noTrainerGuide = not db.noTrainerGuide end,
      "At your class trainer, a card above the window lists the guide's spells you can learn now and what they cost. The Codex never buys anything for you.")
  end }
  sections[#sections + 1] = { "PROFESSION TRAINERS", "Helpers", function()
    tick("Show what to learn at profession trainers", not db.noProfTrainer, function() db.noProfTrainer = not db.noProfTrainer end,
      "At a profession trainer, a card lists the next rank when you can train it and the recipes your route needs from this trainer, and names the trainer or vendor for one it doesn't teach.")
    y = y + 12
  end }
  sections[#sections + 1] = { "PROFESSIONS", "Helpers", function()
    tick("Show profession hints", not db.noCraftGuide, function() db.noCraftGuide = not db.noCraftGuide end,
      "Show your current step in the profession book and profession windows. Crafting hints outline the recommended recipe.")
    tick("Profession skill-up cards", not db.noProfCards, function() db.noProfCards = not db.noProfCards end,
      "Shows a card for new steps, training or skill caps in every profession the Codex guides. Mining and Herbalism also announce new nodes.")
    tick("Show craft profit in the crafting window", not db.noCraftProfit, function() db.noCraftProfit = not db.noCraftProfit end,
      "Under the reagents in the crafting window, compares the selected item's auction price after the 5% cut with what its materials cost, from your auction scans and vendor prices.")
    y = y + 12
  end }
  sections[#sections + 1] = { "GATHERING", "Helpers", function()
    tick("Keep Find Herbs / Find Minerals on", not db.noAutoTrack, function()
      db.noAutoTrack = not db.noAutoTrack
      if not db.noAutoTrack then ns.restoreTracking() end
    end, "WoW: Forever turns gathering tracking off when you log in, zone or die. The Codex turns the one you had back on (out of combat), unless you picked another tracking such as Track Beasts.")
    y = y + 12
  end }
  sections[#sections + 1] = { "QUEST OBJECTS AND NPCS", "Helpers", function()
    local providerKey = ns.questSupport and ns.questSupport.keyName()
    if ns.applyQuestSparkle then
      tick("Pick the guide's dialogue options", not db.noAutoGossip, function() db.noAutoGossip = not db.noAutoGossip end,
        "At the step's NPC the Codex picks the dialogue the guide needs, and on a talk-to step it clicks through the NPC's one chat option until the objective is done. It never picks when there are two to choose from, and never a vendor, trainer or flight option. Hold Alt" .. (providerKey and (" or " .. providerKey) or "") .. " to stop it.")
      tick("Make quest objects sparkle", not db.noQuestSparkle, function() db.noQuestSparkle = not db.noQuestSparkle; ns.applyQuestSparkle(true) end,
        "Quest objects and things you can loot sparkle in the world, by the game's own loot effect (its outline effect is turned off meanwhile). Turning this off gives your outline setting back.")
    end
    if ns.applyQuestSparkle then
      tick("Mark what the target button targets", not db.noTargetMark, function() db.noTargetMark = not db.noTargetMark end,
        "A click on the target button also marks what it targets: a skull on an enemy, a star on a friendly NPC. Not in a raid unless you lead or assist.")
    end
    y = y + 12
  end }
  sections[#sections + 1] = { "VENDOR", "Helpers", function()
    tick("Sell grey items at vendors", not db.noAutoSell, function() db.noAutoSell = not db.noAutoSell end,
      "When you open a vendor, grey items with a sell price are sold one by one. Items a guide step needs and your Hearthstone are kept. Hold Alt to stop it.")
    tick("Repair at vendors", not db.noAutoRepair, function() db.noAutoRepair = not db.noAutoRepair end,
      "Repairs all your gear with your own money when you open a vendor that repairs. Hold Alt to stop it.")
    tick("Sell sniped items at vendors", db.vendorSellSnipes, function() db.vendorSellSnipes = not db.vendorSellSnipes end,
      "When you open a vendor, the items the Codex sniped on the auction house to sell to a vendor are sold for you, like the Sell snipes button. Hold Alt to keep them.")
    tick("A chat line per sniped item sold", db.vendorSnipeLines, function() db.vendorSnipeLines = not db.vendorSnipeLines end,
      "Off: selling snipes says one short line, \"Sold 38 snipes for 5g 58s (+28s).\" On: one line per item with its profit instead.")
    tick("Show what to buy for the guide", not db.noShopCard, function() db.noShopCard = not db.noShopCard end,
      "At a vendor, a card lists items your coming steps need that this vendor sells, with one button to buy them. Nothing is bought until you click it.")
    tick("Include profession supplies", not db.noProfShop, function() db.noProfShop = not db.noProfShop end,
      "The card also lists the thread, vials, flux, dye, spices, tools and rods your current profession steps need, when this vendor sells them.")
    y = y + 12
  end }
  sections[#sections + 1] = { "MAILBOX", "Helpers", function()
    tick("Show Take all at the mailbox", not db.noMailCard, function() db.noMailCard = not db.noMailCard end,
      "At a mailbox, a card shows the items and gold in your inbox with one button that takes them all, mail by mail. Cash on Delivery mail is left for you. You can bind it to a key or controller button: Esc > Options > Keybindings > AddOns > Take all mail.")
    tick("Take all as the mailbox opens", db.mailAutoTake, function() db.mailAutoTake = not db.mailAutoTake end,
      "Empties your inbox by itself every time you open a mailbox (Cash on Delivery mail is left alone). Click Stop on the card to stop it.")
    y = y + 12
  end }
  sections[#sections + 1] = { "CONTROLLER", "Helpers", function()
    tick("Join the controller's window cycle (L2/R2)", db.padCycle == true, function()
      if ns.padNative then ns.padNative.set(not db.padCycle) else db.padCycle = not db.padCycle or nil end
    end, "Off by default, while it's being tried. With the game's controller interface, the step window, the Codex window and the auction pages join the windows Previous / Next Frame (L2/R2) cycle through: the D-pad moves between their buttons, A presses, B leaves. The step window joins once a window has the controller (or press the binding Controller: move into the quest step window). If the game says a Codex folder was blocked, turn this off.")
    y = y + 12
  end }
  sections[#sections + 1] = { "BAGS", "Helpers", function()
    tick("Clean up my bags by themselves", not db.noBagSort, function() db.noBagSort = not db.noBagSort end,
      "Runs the game's Clean Up Bags when you close your bags, a few seconds after you stop looting, and when you leave a vendor or a mailbox. Never in combat (it waits until the fight ends) and never while a vendor, mailbox, bank, trade or auction window is open. /codex sort cleans up now.")
    if ns.belongings then
      tick("Say which of my characters has an item", not db.noHeldTooltip, function() db.noHeldTooltip = not db.noHeldTooltip or nil end,
        "Item tooltips add one line when your other characters have some, or when yours are in the bank, the mail or on auction. Hold Shift for where each one keeps them.")
    end
    y = y + 12
  end }
  sections[#sections + 1] = { "AUCTION HOUSE", "Helpers", function()
    tick("Add the Codex tabs to the auction house", not db.noAuctionTabs, function() db.noAuctionTabs = not db.noAuctionTabs end,
      "Codex, Market, Deals, Shopping, Crafting, Farms, Quick Sell and Scan, next to Buy, Sell and Auctions. Takes effect the next time you open the auction house.")
    tick("Price lines on item tooltips", not db.noPriceTooltip, function() db.noPriceTooltip = not db.noPriceTooltip end,
      "The lowest price seen, the usual price, what a vendor pays and how today's price stands against usual. Hold Shift for how many are listed.")
    tick("Search for my guide's items when I open it", not db.noAuctionSearch, function() db.noAuctionSearch = not db.noAuctionSearch end,
      "Quick searches for what your guide needs, one at a time, when you open the auction house.")
    tick("Scan when the auction house opens", db.auctionAutoScan, function() db.auctionAutoScan = not db.auctionAutoScan end,
      "Starts Scan all as you open the auction house, when the last scan is 15 minutes old or more.")
    tick("Show a pop-up for live snipe deals", not db.noSnipePopup, function()
      db.noSnipePopup = not db.noSnipePopup
      if ns.auctionTrade and ns.auctionTrade.refreshPopup then pcall(ns.auctionTrade.refreshPopup) end
    end, "While the deal sniper runs, the best live deal shows beside the auction house with Buy and Skip.")
    tick("Chime when the sniper finds a deal", not db.noSnipeSound, function() db.noSnipeSound = not db.noSnipeSound end,
      "Plays a soft chime once for each new live deal the sniper finds.")
    y = y + 12
  end }
  sections[#sections + 1] = { "PRICE SHARING", "Helpers", function()
    local Sh = ns.auctionShare
    if not Sh then return end
    tick("Share auction prices with other Codex users", Sh.on(), function() Sh.setOn(not Sh.on()) end,
      "Your auction house scans and searches go out over a hidden channel, and other Codex users' prices keep your tooltips and deals fresh. Your own scans always win, odd prices wait for a second player, and every buy is still checked live.")
    for _, line in ipairs(Sh.fieldLines()) do
      y = y + T(line, 24, y, width - 24, "small", C.dim) + 2
    end
    y = y + 12
  end }
  sections[#sections + 1] = { "QUEST GUIDE", "Questing", function()
    local Q = ns.quests
    T("Quest guidance", 0, y + 5, 110, "body", C.light)
    y = y + segments(left + 116, y, width - 116, Q.GUIDANCE_LABELS, Q.guidanceIndex(), function(i)
      ns.setQuestGuidanceIndex(i)
      refresh()
    end, Q.GUIDANCE_TIPS) + 8
    tick("Plan every dungeon run", db.questDungeons, function() db.questDungeons = not db.questDungeons; ns.updateQuestSettings() end,
      "Every dungeon's quest pickups join your route (such as the Deadmines run in Westfall). Quests > Guides > Dungeons plans runs one by one, which overrides this.")
    tick("Keep grey quests in the route", db.questKeepGrey, function() db.questKeepGrey = not db.questKeepGrey; ns.updateQuestSettings() end,
      "Off: pickups that have gone grey for your level leave the route (unless a later quest needs them) and are listed under Quests > Missed quests > Outleveled.")
    tick("Show optional quests", db.questOptional, function() db.questOptional = not db.questOptional; ns.updateQuestSettings() end,
      "Side errands the route can skip, such as Forever's Camping 101 profession introductions.")
    -- Elite quests: ask at each pickup (default), or take or skip them all.
    T("Elite quests", 0, y + 5, 110, "body", C.light)
    y = y + segments(left + 116, y, width - 116, Q.ELITE_LABELS, Q.eliteModeIndex(), function(i)
      Q.setEliteMode(i)
      ns.updateQuestSettings()
      refresh()
    end, Q.ELITE_TIPS) + 8
    tick("Skip hearthstone binding steps", db.questSkipBind, function()
      db.questSkipBind = not db.questSkipBind
      ns.updateQuestSettings()
    end, "Keep your hearthstone where it is. Bind steps tick off by themselves when your hearthstone is already set to that inn; hearth steps say where yours is set.")
    tick("Play a sound when a step completes", not db.questNoSound, function() db.questNoSound = not db.questNoSound end,
      "The map ping on the Master channel, so it plays even with game effects turned down.")
    tick("Show class quests", not db.noClassQuests, function() db.noClassQuests = not db.noClassQuests; ns.updateQuestSettings() end,
      "Your class's quest chains (pets, forms, totems, class spells) as their own sections in the Quests tab. They also show under Missed quests when you reach their level.")
    y = questButtonOptions(y, left, width)
  end }
  sections[#sections + 1] = { "ARROW AND PORTRAIT", "Map and arrow", function()
    tick("Show the quest arrow", not db.noQuestArrow, function() db.noQuestArrow = not db.noQuestArrow; ns.questRefresh() end,
      "The arrow above the step window that points to the current step, with the distance and time to get there.")
    tick("Show the NPC portrait", not db.noQuestPortrait, function()
      db.noQuestPortrait = not db.noQuestPortrait
      ns.questRefresh()
    end, "A small 3D portrait of the quest giver, the one you turn in to, or the creature to hunt, beside the step's title.")
    tick("Colour the arrow by direction", not db.noArrowColor, function()
      db.noArrowColor = not db.noArrowColor
      ns.questRefresh()
    end, "Green when you're heading for the step, gold when it's off to your side, red when it's behind you.")
    tick("Animate the arrow on arrival", not db.noArrowBounce, function() db.noArrowBounce = not db.noArrowBounce end,
      "When you reach the step's spot (or its mob or object), the arrow turns into the step's icon, bobbing gently over a gold ring that pulses once.")
    tick("Lock the arrow", db.questArrowLocked, function() db.questArrowLocked = not db.questArrowLocked end,
      "Drag the arrow to put it anywhere on screen; Ctrl+mouse wheel over it changes its size. Locked, it stays where it is.")
    T("Arrow size", 0, y + 4, 90, "body", C.light)
    local function arrowSize(step)
      db.questArrowScale = math.floor(math.max(0.6, math.min(2, (tonumber(db.questArrowScale) or 1) + step)) * 10 + 0.5) / 10
      ns.placeQuestArrow()
    end
    row("-", 90, 28, false, function() arrowSize(-0.1) end)
    T(math.floor((tonumber(db.questArrowScale) or 1) * 100 + 0.5) .. "%", 122, y + 4, 50, "body", C.gold, "CENTER")
    row("+", 176, 28, false, function() arrowSize(0.1) end)
    row("Reset arrow", 216, 120, false, function()
      db.questArrowPos, db.questArrowScale = nil, nil
      ns.placeQuestArrow()
    end, "Puts the arrow back above the step window at its normal size.")
    y = y + 36
    if ns.questSupport.usable() then
      tick("Point the arrow at the nearest objective", not db.noNearestSpawn, function()
        db.noNearestSpawn = not db.noNearestSpawn
        ns.questRefresh()
      end, "Near a kill or collect step's camp, the arrow leads to the closest mob or object you still need using your installed quest-data provider.")
    end
    tick("Track the step's quest in the quest tracker", not db.noQuestWatch, function() db.noQuestWatch = not db.noQuestWatch; ns.questRefresh() end,
      "Adds the current step's quest to the game's objective tracker. Quests you track yourself are left alone.")
    tick("Warn about elites and rares near the step", not db.noDangerWarnings, function() db.noDangerWarnings = not db.noDangerWarnings; ns.questRefresh() end,
      "The step window names hostile elites and rares close to the current step until you outlevel them.")
    tick("Keep the step window short in dungeons", not db.noDungeonFocus, function() db.noDungeonFocus = not db.noDungeonFocus; ns.questRefresh() end,
      "Inside a dungeon the step window shows only the step and the boss tactics: no party list, steps ahead, tracked quests or other quests nearby.")
    y = y + 6
  end }
  sections[#sections + 1] = { "PARTY", "Group", function()
    tick("Show my party's steps", not db.noPartySteps, function() db.noPartySteps = not db.noPartySteps; ns.questRefresh() end,
      "The step window lists your party: who is on your step (with their kill or loot count), how many steps ahead or behind the others are, and who isn't sharing a step. Party members need the Codex to share theirs.")
    tick("Share guide quests with my party", ns.questSharing(), ns.toggleQuestSharing,
      "On by default. When you accept a quest from your guide, the Codex offers it to party members who don't have it yet.")
    tick("Say my flights in party chat", db.questAnnounceFlights, function() db.questAnnounceFlights = not db.questAnnounceFlights end,
      "Off by default. Taking a flight says where you're flying in party chat, with the time once that flight has been timed.")
    tick("Say steps I finish in party chat", db.questAnnounceSteps, function() db.questAnnounceSteps = not db.questAnnounceSteps end,
      "Off by default. Icons and clickable quest links mark accepted quests, finished objectives and turn-ins. Next and Back stay quiet.")
    tick("Say quest items I pick up", db.questAnnounceItems, function() db.questAnnounceItems = not db.questAnnounceItems end,
      "Off by default. Quest loot goes to party chat with your progress count and quest link. An item that starts a quest includes its item link when available.")
    tick("Say quest progress in party chat", db.questAnnounceProgress, function() db.questAnnounceProgress = not db.questAnnounceProgress end,
      "Off by default. Finished objectives and quests ready to turn in use distinct status messages and quest links. At most a line a second, never in a raid.")
    tick("Ping when the party is together on my step", not db.noPartyPing, function() db.noPartyPing = not db.noPartyPing end,
      "A sound when the last party member reaches your step (or you reach theirs). Quests > Party shows everyone's step, counts and quests.")
    btn("Preview quest announcements", 0, y, 260, ns.previewQuestAnnouncements, false, "Show sample icons, links and progress privately. Nothing is sent to the party.")
    y = y + 28
    -- the ping's sound: picking one plays it, so you can hear it (Sound Effects volume)
    T("Ping sound", 0, y + 5, 110, "body", C.light)
    local pingLabels, pingTips = {}, {
      "A quiet chime (the game's friend-online sound).",
      "The game's party invite sound.",
      "The game's ready-check sound: the loudest.",
    }
    for i, sound in ipairs(ns.PARTY_PINGS) do pingLabels[i] = sound[1] end
    y = y + segments(left + 116, y, width - 116, pingLabels, ns.partyPingIndex(), function(i)
      db.partyPingSound = i
      ns.playPartyPing(i)
      refresh()
    end, pingTips) + 8
    if ns.setDungeonRole then
      T("My dungeon role", 0, y + 5, 110, "body", C.light)
      y = y + segments(left + 116, y, width - 116, ns.DUNGEON_ROLE_LABELS, ns.dungeonRoleIndex(), function(i)
        ns.setDungeonRole(i)
        refresh()
      end, ns.DUNGEON_ROLE_TIPS) + 8
      if ns.dungeonRoleIndex() == 1 then
        local auto = ns.dungeonRoleText and ns.dungeonRoleText()
        y = y - 4 + T(auto and ("Auto picks " .. auto .. ".") or "Auto has no role yet: boss steps show every role.",
          116, y - 4, width - 116, "small", C.dim) + 6
      end
    end
    if ns.questSupport.announces("objectives") or ns.questSupport.announces("items") then
      y = y - 4 + T("Your quest tracker already announces finished objectives and quest-starting items, so the Codex avoids repeating them.",
        28, y - 4, width - 28, "small", C.dim) + 6
    end
  end }
  sections[#sections + 1] = { "STEP WINDOW AND MAP", "Map and arrow", function()
    T("Steps shown ahead", 0, y + 4, 150, "body", C.light)
    row("-", 150, 28, false, function() ns.setQuestPreview(ns.questPreviewCount() - 1) end,
      "Fewer of the next steps the step window lists under the current one.")
    T(tostring(ns.questPreviewCount()), 182, y + 4, 30, "body", C.gold, "CENTER")
    row("+", 216, 28, false, function() ns.setQuestPreview(ns.questPreviewCount() + 1) end,
      "More of the next steps the step window lists under the current one (0-10). The list runs on into the next section.")
    y = y + 36
    tick("Pin the current step on the map", not db.noQuestMapPin, function() db.noQuestMapPin = not db.noQuestMapPin; ns.questRefresh() end,
      "Puts the game's own map waypoint on the current step, so it shows on your world map and minimap. A waypoint you placed yourself is never replaced.")
    tick("Show the completion bar", not db.noStepBar, function() db.noStepBar = not db.noStepBar; ns.questRefresh() end,
      "A thin bar under the step's title fills as you get through the guide; hover it for the counts, click it for the route.")
    tick("Show steps on the minimap", not db.noMinimapSteps, function() db.noMinimapSteps = not db.noMinimapSteps; ns.questRefresh() end,
      "The current step's icon on the minimap (an arrow on its edge when it's farther), and small numbered pins for the next two steps.")
    tick("Show steps on the world map", not db.noWorldMapSteps, function() db.noWorldMapSteps = not db.noWorldMapSteps; ns.questRefresh() end,
      "Pins for the current step and the next two on your world map; hover one for its step.")
    tick("Route line on the minimap", not db.noMinimapLine, function() db.noMinimapLine = not db.noMinimapLine end,
      "Gold dots on the minimap run from you to the current step, through a cave or tunnel's way in.")
    tick("Route line on the world map", not db.noWorldMapLine, function()
      db.noWorldMapLine = not db.noWorldMapLine
      ns.questRefresh()
    end, "The same gold dots on your world map, from you to the current step, on the map you're on.")
    tick("Lock the quest step window", db.questLocked, function() db.questLocked = not db.questLocked end,
      "Keeps the quest step window from being dragged.")
    row("Reset step window position", 0, 200, false, function() ns.resetQuestViewerPosition() end,
      "Puts the step window back beside your quest tracker, or on the right of the screen, if you dragged it somewhere awkward.")
    y = y + 36
    -- The step window's size (down to half for small screens) and background, as steppers.
    local function stepper(label, value, change)
      T(label, 0, y + 4, 150, "body", C.light)
      btn("-", 156, y, 28, function() change(-0.1); refresh() end, false).codexLabel = label .. " -"
      T(math.floor(value * 100 + 0.5) .. "%", 188, y + 4, 46, "body", C.gold, "CENTER")
      btn("+", 238, y, 28, function() change(0.1); refresh() end, false).codexLabel = label .. " +"
      y = y + 30
    end
    stepper("Step window size", tonumber(db.questViewerScale) or 1, ns.setQuestViewerScale)
    stepper("Step window background", tonumber(db.questViewerAlpha) or 1, ns.setQuestViewerAlpha)
    T("Ctrl+mouse wheel over the step window also changes its size.", 0, y - 2, width, "small", C.dim)
    y = y + 18
    tick("Fade the step window in combat", not db.noQuestFade, function() db.noQuestFade = not db.noQuestFade end,
      "In combat the step window drops to 30% so it's out of your way; the mouse over it brings it back.")
    tick("Compact step window", db.questCompact, function() db.questCompact = not db.questCompact; ns.questRefresh() end,
      "Only the step's title, a thin progress bar and the buttons: for small screens. The corner button switches it too.")
    tick("Show the Find button", not db.noServiceButton, function() db.noServiceButton = not db.noServiceButton; ns.questRefresh() end,
      "A small button beside Quests on the step window: the arrow leads to the nearest repair, vendor, innkeeper, mailbox, trainer, bank... and back to your step. /codex find works too.")
    tick("Say when a holiday is on", not db.noHolidayNote, function() db.noHolidayNote = not db.noHolidayNote end,
      "After you log in, one chat line names the holidays on today that have a guide in Quests > Guides > Holidays. /codex holidays asks any time.")
  end }
  sections[#sections + 1] = { "QUEST HELPERS", "Questing", function()
    local providerKey = ns.questSupport.keyName()
    local holdBack = "Hold Alt" .. (providerKey and (" or " .. providerKey) or "") .. " to stop it."
    local function providerNote(on, text)
      if on then y = y - 4 + T(text, 28, y - 4, width - 28, "small", C.dim) + 6 end
    end
    tick("Auto-accept the current guide quest", db.questAutoAccept, function() db.questAutoAccept = not db.questAutoAccept end,
      "Off by default, so you can read each quest. On: accepts only the guide's current quest, also from an NPC's gossip list. " .. holdBack)
    providerNote(ns.questSupport.autoAccept(), "Your quest tracker's auto-accept is on and handles quest pickups.")
    tick("Auto-turn in the current guide quest", db.questAutoTurnin, function() db.questAutoTurnin = not db.questAutoTurnin end,
      "Off by default. On: turns in only the guide's current quest, out of combat, when there is no reward to choose. " .. holdBack)
    providerNote(ns.questSupport.autoComplete(), "Your quest tracker's auto-complete is on and handles quest turn-ins.")
    tick("Mark the best-selling quest reward", not db.noRewardHint, function() db.noRewardHint = not db.noRewardHint end,
      "When a quest offers a choice of rewards, a coin marks the one that sells for the most and chat names it. The Codex never picks a reward for you.")
    tick("Open a dungeon's guide when you enter it", not db.noDungeonOpen, function() db.noDungeonOpen = not db.noDungeonOpen end,
      "Zoning into a dungeon the Codex has a guide for switches the step window to it, boss by boss, even if you didn't press Run. Return to leveling takes you back.")
    tick("Plan trips through flight masters", not db.noFlightPlans, function() db.noFlightPlans = not db.noFlightPlans; ns.questRefresh() end,
      "For a long trip the arrow leads to a flight master when flying is quicker, and the flight map marks the flight to take. It only uses flight paths you have.")
    tick("Follow walking paths", not db.noWalkMap, function()
      db.noWalkMap = not db.noWalkMap
      if ns.walk then ns.walk.forget() end
      ns.questRefresh()
    end, "The arrow and the lines on both maps lead along ground you can walk: round mountains, over bridges, through doors and caves. Off: straight lines and the passes between zones.")
    tick("Hearth, teleport and sail when quicker", not db.noTravelShortcuts, function() db.noTravelShortcuts = not db.noTravelShortcuts; ns.questRefresh() end,
      "When your Hearthstone (or a mage's teleport) lands you closer to the step than walking or flying gets you, the arrow says so and the item button offers it. A step on another continent takes the boat. It never uses the Hearthstone when your guide plans one soon.")
    tick("Show the way there, leg by leg", not db.noTripPlan, function() db.noTripPlan = not db.noTripPlan; ns.questRefresh() end,
      "For a step far away the step window lists the whole trip under its text: each pass, flight and boat with about how long it takes.")
    tick("Lead me to flight paths I don't have", not db.noFlightLearn, function() db.noFlightLearn = not db.noFlightLearn; ns.questRefresh() end,
      "When a flight master you haven't talked to is close to the way, the arrow stops there first so you learn the flight path. Works once the game has listed your flight paths, or you opened a flight map this session.")
    tick("Auto-fly: take the guide's flights and binds", db.questAutoTravel, function() db.questAutoTravel = not db.questAutoTravel end,
      "Off by default. On: at a flight master the Codex takes the flight the guide marks (a Fly step's, or the one the arrow names), and at the step's innkeeper during a bind step it picks the bind option (accept the game's popup yourself: addons may not). Hold Alt to stop it.")
    y = y + 12
  end }
  sections[#sections + 1] = { "LOOT", "Helpers", function()
    tick("Upgrade advice on gear tooltips",not db.noLootHints,function() db.noLootHints=not db.noLootHints end,
      "Gear tooltips say whether an item beats what you wear, scored by your loot profile (Loot > Profiles).")
    tick("Mark gear upgrade rewards",not db.noLootRewards,function() db.noLootRewards=not db.noLootRewards end,
      "When a quest offers a choice, a plus marks the clearest gear upgrade. The coin still marks the one that sells for the most.")
    tick("Show the tracked items panel",not db.noLootTracker,function() db.noLootTracker=not db.noLootTracker;if ns.loot then ns.loot.refreshTracker() end end,
      "A small panel lists your tracked items. Drag it to move it.")
    tick("Say when I get a tracked item or an upgrade",db.lootNotifications,function() db.lootNotifications=not db.lootNotifications end,
      "Off by default. One chat line when a tracked item reaches your bags, or a clear upgrade lands in them.")
    tick("Offer gear upgrades from your bags",not db.noEquipCard,function() db.noEquipCard=not db.noEquipCard;if ns.loot and ns.loot.equip then ns.loot.equip.refresh() end end,
      "A card offers each clear gear upgrade in your bags with an Equip button (/codex equip).")
    tick("Equip upgrades by themselves",db.equipAuto,function() db.equipAuto=not db.equipAuto;if ns.loot and ns.loot.equip then ns.loot.equip.refresh() end end,
      "Off by default. A clear upgrade is put on as soon as it lands in your bags, out of combat. Gear that binds when equipped still waits on the card for you.")
  end }
  sections[#sections + 1] = { "MINIMAP BUTTON", "General", function()
    tick("Minimap button", not db.noMinimap, function() db.noMinimap = not db.noMinimap; ns.updateMini() end,
      "Drag the Level 60 badge around the edge of the minimap to put it where you like; it remembers the spot. The Codex is also in the addons button under the clock.")
    row("Reset position", 0, 140, false, function() db.minimapAngle = nil; ns.updateMini() end)
    y = y + 40
  end }
  sections[#sections + 1] = { "GAME OPTIONS", "General", function()
    y = y + T("These settings are also in Esc > Options > AddOns: Leveling Codex for the window, and each module under its own name (Quest Codex, Auction Codex, Journey Codex...).",
      0, y, width, "small", C.dim) + 8
    row("Open in Options > AddOns", 0, 220, false, function() ns.options.open(settingsPage) end,
      "Opens the game's Options at this page of the Codex's settings.")
    y = y + 40
  end }
  sections[#sections + 1] = { "THIS WINDOW", "General", function()
    T("Size", 0, y + 4, 60, "body", C.light)
    row("-", 60, 28, false, function() db.windowScale = math.max(0.6, (db.windowScale or 1) - 0.1); ns.placeWindow() end)
    T(math.floor((db.windowScale or 1) * 100 + 0.5) .. "%", 92, y + 4, 50, "body", C.gold, "CENTER")
    row("+", 146, 28, false, function() db.windowScale = math.min(1.6, (db.windowScale or 1) + 0.1); ns.placeWindow() end)
    row("Reset position", 186, 140, false, function() db.windowPos = nil; ns.placeWindow() end)
    y = y + 34
    T("Height", 0, y + 4, 60, "body", C.light)
    local hNow = ns.windowHeight()
    local hb = row("-", 60, 28, false, function() db.windowHeight = math.max(ns.WINDOW_MIN_H, ns.windowHeight() - 80); ns.placeWindow() end)
    if hb then hb.codexLabel = "Height -" end
    T(hNow .. " px", 92, y + 4, 50, "body", C.gold, "CENTER")
    hb = row("+", 146, 28, false, function() db.windowHeight = ns.windowHeight() + 80; ns.placeWindow() end)
    if hb then hb.codexLabel = "Height +" end
    y = y + 30
    row("Default", 0, 70, db.windowHeight == nil, function() db.windowHeight = nil; ns.placeWindow() end,
      "All tabs use the default height of " .. ns.WINDOW_H .. " px, within the available screen space.")
    row("Fit the screen", 78, 108, db.windowHeight == ns.WINDOW_FIT, function() db.windowHeight = ns.WINDOW_FIT; ns.placeWindow() end,
      "Every tab as tall as your screen allows.")
    row("Short", 194, 64, db.windowHeight == ns.WINDOW_SHORT_H, function() db.windowHeight = ns.WINDOW_SHORT_H; ns.placeWindow() end,
      "Every tab " .. ns.WINDOW_SHORT_H .. " px tall.")
    btn("Fit page", 266, y, 90, ns.fitWindowToPage, ns.windowFitsPage(),
      "Let the window shrink to match short pages. Longer pages scroll.")
    y = y + 34
    y = y + T("Drag the lower-right grip to change height. Scale changes the size of text and controls.", 0, y, width, "small", C.dim) + 12
  end }
  -- each section in its own card: the gold label, the controls, a little room at the foot
  local function card(section)
    local top = y
    y = y + 14
    y = y + K.label(ns.ui, section[1], left, y, width) + 6
    section[3]()
    y = y + 6
    box(left - 16, top, width + 32, y - top, C.panel, C.edgeSoft)
    y = y + 12
  end
  local function drawSections(windowControls)
    local currentPage = SETTINGS_PAGES[settingsPageIndex()]
    for _, section in ipairs(sections) do
      local name = section[1]
      local windowGroup = name == "WINDOW WIDTH" or name == "POSITION LOCKS" or name == "THIS WINDOW"
        or name == "THEME" or name == "CONTROLLER BUTTON NAMES"
      if section[2] == currentPage and (windowControls == nil or windowControls == windowGroup)
          and ns.settingsSectionAvailable(currentPage, name) then
        card(section)
      end
    end
  end
  if settingsPage == "General" and PW >= 760 then
    -- two columns: the window's own controls on the left, the rest on the right
    local start = y
    local cw = math.floor((PW - 12) / 2)
    width = cw - 32
    left = PX + 16
    drawSections(true)
    local bottomLeft = y
    left, y = PX + cw + 12 + 16, start
    drawSections(false)
    y = math.max(bottomLeft, y)
  else
    drawSections()
  end
  -- the spine: one entry per page
  local entries = {}
  for _, name in ipairs(SETTINGS_PAGES) do
    local sp = SETTINGS_SPINE[name] or {}
    entries[#entries + 1] = { name, name, sp[1], name, sp[3], nil, nil, sp[2] }
  end
  local _, viewport = ns.ui.canvasSize()
  K.spine(ns.ui, math.max(470, y + 8, ns.windowFitsPage() and 0 or (viewport or 0)), "SETTINGS", entries, settingsPage, function(name)
    settingsPage = name
    scroll:SetVerticalScroll(0)
    refresh()
  end, SETTINGS_RAIL)
  return math.max(y, 470), y, PX
end

----------------------------------------------------------------------------
-- Frame
----------------------------------------------------------------------------

local TABS = {
  { "level", "This Level" }, { "talents", "Talents" }, { "trainer", "Trainer" },
  { "macros", "Macros" }, { "tips", "Tips" }, { "settings", "Settings" },
}

-- Another file adds its own tab (before Settings): renderer(viewLevel) draws with ns.ui and
-- returns the content height. The renderer reads the shared canvas width from ns.ui.W.
function ns.addTab(key, label, renderer)
  renderers[key] = renderer
  for _, t in ipairs(TABS) do if t[1] == key then return end end
  table.insert(TABS, #TABS, { key, label })
end

-- The stock class tabs share layout code with the window. Keep them out of the tab bar
-- when the independently loaded class guide is absent.
function ns.configureFeatureTabs()
  if ns.D then return end
  for i = #TABS, 1, -1 do
    local key = TABS[i][1]
    if key == "level" or key == "talents" or key == "trainer" or key == "macros" or key == "tips" then
      table.remove(TABS, i)
    end
  end
  activeTab = "settings"
end

-- The tabs under the window are groups: a group of several tabs shows them as a strip of choices
-- above the page and opens the one you used last. A tab no group names (a new file's) stands alone,
-- in TOP_ORDER's place when it has one, else before Settings.
local GROUPS = {
  leveling = { label = "Leveling", tabs = { "level", "talents", "trainer", "macros", "tips" } },
  stats = { label = "Stats", tabs = { "stats", "gold", "characters" } },
  loot = { label = "Loot", tabs = { "loot", "items" } },
  addons = { label = "Add-ons", tabs = {} }, -- other addons' tabs (AddonAPI.lua): one shows under its own name
}
local TOP_ORDER = { "leveling", "quests", "prep", "journey", "professions", "loot", "stats", "addons", "settings" }
local groupOf = {}
for key, g in pairs(GROUPS) do
  g.key = key
  for _, tab in ipairs(g.tabs) do groupOf[tab] = g end
end
local lastInGroup = {}

-- Another addon's tab (AddonAPI.lua): it joins the Add-ons group. Registered after the window was
-- built, the window is built again so the tab row and the strip include it.
local rebuildWindow
function ns.addAddonTab(key, label, renderer)
  local known = renderers[key] ~= nil
  ns.addTab(key, label, renderer)
  if known then return end
  local list = GROUPS.addons.tabs
  list[#list + 1] = key
  groupOf[key] = GROUPS.addons
  if frame then rebuildWindow() end
end

local function tabLabel(key)
  for _, t in ipairs(TABS) do if t[1] == key then return t[2] end end
end

-- The registered tabs of a group, in its order.
local function groupTabs(g)
  local out = {}
  for _, key in ipairs(g.tabs) do if tabLabel(key) then out[#out + 1] = key end end
  return out
end

local function topKey(tab) return groupOf[tab] and groupOf[tab].key or tab end

-- The tab row: { key, label, first tab } in TOP_ORDER, then anything else before Settings.
local function topTabs()
  local out, seen = {}, {}
  local function add(key)
    if seen[key] then return end
    local g = GROUPS[key]
    if g then
      local list = groupTabs(g)
      if #list > 0 then
        seen[key] = true
        out[#out + 1] = { key, #list > 1 and g.label or tabLabel(list[1]), list[1] }
      end
    elseif tabLabel(key) and not groupOf[key] then
      seen[key] = true
      out[#out + 1] = { key, tabLabel(key), key }
    end
  end
  for _, key in ipairs(TOP_ORDER) do if key ~= "settings" then add(key) end end
  for _, t in ipairs(TABS) do add(topKey(t[1])) end
  add("settings")
  -- Settings last, whatever came after it
  for i, t in ipairs(out) do
    if t[1] == "settings" and i < #out then table.remove(out, i); out[#out + 1] = t; break end
  end
  return out
end

-- An invisible row button with a tooltip (route rows and the like). `label` names it for the
-- controller and the harness (codexLabel); nil leaves it unnamed.
local function hit(x, y, w, h, tipTitle, tipText, onClick, label)
  local hb = take("hit", newHit)
  hb:SetPoint("TOPLEFT", content, "TOPLEFT", x, -y); hb:SetSize(w, h)
  hb.tipTitle, hb.tipText = tipTitle, tipText
  -- A previous use may have installed a native item tooltip (the Loot browser).
  hb:SetScript("OnEnter", showTip); hb:SetScript("OnLeave", hideTip)
  hb.codexLabel = label
  hb:SetScript("OnClick", onClick)
  hb:SetFrameLevel(overlay:GetFrameLevel() + 1)
  return hb
end

-- The quest log's fold button (plus folded, minus open), 16 px; "+" / "-" without the art.
local function newFoldTex() return overlay:CreateTexture(nil, "ARTWORK") end
local function fold(open, x, y)
  local path = open and A.FILES.minusUp or A.FILES.plusUp
  if A.hasFile(path) then
    local t = take("fold", newFoldTex)
    t:SetTexture(path)
    t:SetSize(16, 16)
    t:SetPoint("TOPLEFT", content, "TOPLEFT", x, -y)
    return
  end
  T(open and "-" or "+", x + 4, y, 12, "body", C.gold)
end

local function questSearch(x, y, w, value, onChange, onSubmit)
  local edit = take("edit", function()
    local box = CreateFrame("EditBox", "LevelingCodexQuestSearch", overlay, "InputBoxTemplate")
    if C.eui then ns.skinSupport.call("EditBox", box) end -- its near-black box, the template art gone
    box:SetAutoFocus(false)
    box:SetMaxLetters(80)
    box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    box:SetScript("OnHide", function(self) self:ClearFocus() end)
    return box
  end)
  edit:SetPoint("TOPLEFT", content, "TOPLEFT", x, -y)
  edit:SetSize(w, 22)
  A.dressEdit(edit)
  if edit:GetText() ~= value then edit:SetText(value) end
  A.ghost(edit, "Search guides, quests or a quest ID", true)
  edit:SetScript("OnTextChanged", function(self) A.ghost(self); onChange(self:GetText()) end)
  edit:SetScript("OnEnterPressed", function(self) self:ClearFocus(); onSubmit() end)
end

local GHOSTS = { -- what an empty box is for
  ItemBookSearch = "Search an effect, a name or an item ID", LootSearch = "Search by item name or ID",
  LootInventorySearch = "Search your bags", HeldSearch = "Find an item on any of your characters", LootItem = "Item link or ID", LootProfileCode = "Paste a profile code",
}
local function entry(key,x,y,w,value,onChange,onSubmit,maxBytes)
  local edit=take("input:"..key,function()
    local e=CreateFrame("EditBox","LevelingCodex"..key,overlay,"InputBoxTemplate")
    e:SetAutoFocus(false)
    e:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
    e:SetScript("OnHide",function(self) self:ClearFocus() end)
    return e
  end)
  edit:SetScript("OnTextChanged",nil)
  edit:SetPoint("TOPLEFT",content,"TOPLEFT",x,-y); edit:SetSize(w,22)
  edit:SetMaxLetters(maxBytes or 2048); edit.codexLabel=key
  A.dressEdit(edit)
  if edit:GetText()~=value then edit:SetText(value or "") end
  if GHOSTS[key] then A.ghost(edit,GHOSTS[key],key:find("Search",1,true)~=nil) end
  edit:SetScript("OnTextChanged",function(self) A.ghost(self); if onChange then onChange(self:GetText()) end end)
  edit:SetScript("OnEnterPressed",function(self) self:ClearFocus(); if onSubmit then onSubmit(self:GetText()) end end)
  return edit
end

-- A static portrait avoids inheriting the player's animations, mounts, and camera.
local function playerPortrait(x,y,size,class,live)
  local tex=take("playerPortrait",function() return overlay:CreateTexture(nil,"ARTWORK") end)
  tex:SetPoint("TOPLEFT",content,"TOPLEFT",x,-y)
  tex:SetSize(size,size)
  tex:SetTexCoord(0,1,0,1)
  if live then
    local ok,result=ns.try(SetPortraitTexture,tex,"player")
    if ok and result~=false then return end
  end
  ns.setIcon(tex,"classicon_"..class:lower())
end
local function interactivePoolKinds()
  local kinds={"icon","btn","themedBtn","check","hit","edit"}
  for kind in pairs(pools) do if kind:sub(1,6)=="input:" then kinds[#kinds+1]=kind end end
  return kinds
end

-- More of the page above or below: its edge sinks into shadow there. `veil` lies over the scrolling
-- content; each edge's alpha follows how far there is to go and is only set when it changes.
local VEIL = 30
local function paintVeil()
  local v = scroll and scroll.veil
  if not v then return end
  local at = scroll:GetVerticalScroll() or 0
  local range = scroll.GetVerticalScrollRange and scroll:GetVerticalScrollRange() or 0
  local above, below = math.max(0, math.min(1, at / VEIL)), math.max(0, math.min(1, (range - at) / VEIL))
  if v.above ~= above then v.above = above; v.top:SetAlpha(above) end
  if v.below ~= below then v.below = below; v.foot:SetAlpha(below) end
end
local function makeVeil()
  if not A.kit() then return end
  local v = CreateFrame("Frame", nil, scroll)
  v:SetAllPoints(scroll)
  v:SetFrameLevel(scroll:GetFrameLevel() + 40)
  v:EnableMouse(false)
  local dark = A.hideTint("cover")
  for side, point in pairs({ top = "TOP", foot = "BOTTOM" }) do
    local t = v:CreateTexture(nil, "OVERLAY")
    t:SetPoint(point .. "LEFT", 0, 0)
    t:SetPoint(point .. "RIGHT", 0, 0)
    t:SetHeight(VEIL)
    ns.fade(t, "VERTICAL", dark[1] * 0.3, dark[2] * 0.3, dark[3] * 0.3, side == "top" and 0 or 0.92, side == "top" and 0.92 or 0)
    t:SetAlpha(0)
    v[side] = t
  end
  v.above, v.below = 0, 0
  scroll.veil = v
  if scroll.HookScript then
    pcall(scroll.HookScript, scroll, "OnVerticalScroll", paintVeil)
    pcall(scroll.HookScript, scroll, "OnScrollRangeChanged", paintVeil)
  end
end

-- The drawing helpers for tabs that live in other files.
local function pageChrome()
  return (frame.pageTop or 100) + PAGE_BOTTOM + 2 * SCROLL_PADDING + (listBar:IsShown() and 30 or 0)
end
ns.ui = { W = W, T = T, rect = rect, chev = chev, line = line, box = box, plate = plate, surface = surface, picture = picture, folio = folio, icon = icon, token = token, btn = btn, check = check, hit = hit,
  canvasSize = function()
    local height = frame.fitLayoutHeight or frame:GetHeight()
    return content:GetWidth(), math.max(0, height - pageChrome())
  end,
  entry = entry, playerPortrait = playerPortrait,
  scrollTo = function(y)
    if scroll and y then
      local range = scroll.GetVerticalScrollRange and scroll:GetVerticalScrollRange() or y
      scroll:SetVerticalScroll(math.max(0, math.min(y, range)))
    end
  end,
  pageFrame = function() return page end,
  hideScroll = function() if scroll then scroll:Hide() end end,
  shownTab = function() return frame and frame:IsShown() and shownTab or nil end,
  segments = segments, fold = fold, questButtonOptions = questButtonOptions,
  slice = slice, questSearch = questSearch, sectionTitle = sectionTitle, goldRuleAt = goldRuleAt, refresh = function() refresh() end,
  scrollOffset = function() return scroll:GetVerticalScroll() end,
  pinListAction = function(label, action)
    listBar:SetLabel(label)
    listBar.codexLabel = label
    listBar:SetScript("OnClick", action)
    listBar:Show()
    scroll:SetPoint("TOPLEFT", page, "TOPLEFT", 12, -40)
  end,
  openLevel = function(l) viewLevel = l; activeTab = "level"; refresh() end,
  refreshTop = function() if scroll then scroll:SetVerticalScroll(0) end; refresh() end }

-- Redraws the window when it shows that tab (an event-driven tab such as Gold).
function ns.refreshTab(key)
  if frame and frame:IsShown() and activeTab == key then refresh() end
end

-- The window's height: db.windowHeight (Settings > This window, or the corner grip), kept on screen.
ns.WINDOW_H, ns.WINDOW_SHORT_H, ns.WINDOW_MIN_H, ns.WINDOW_FIT = 800, 620, 460, 9999
function ns.windowWidthIndex()
  local saved = ns.db().windowWidth
  for i, key in ipairs(WIDTH_KEYS) do if key == saved then return i end end
  return 2
end

function ns.setWindowWidthIndex(i)
  if not WIDTH_KEYS[i] then return end
  ns.db().windowWidth = WIDTH_KEYS[i]
  if frame and frame:IsShown() then refresh() else ns.placeWindow() end
end

local function windowGeometry()
  local scale = tonumber(ns.db().windowScale) or 1
  local screenWidth, screenHeight = UIParent:GetWidth(), UIParent:GetHeight()
  local preferred = WIDTH_PRESETS[ns.windowWidthIndex()]
  if ns.wideTabs and ns.wideTabs[activeTab] then preferred = math.max(preferred, WIDTH_PRESETS[#WIDTH_PRESETS]) end
  local available = screenWidth and screenWidth > 32 and math.floor((screenWidth - 32) / scale) - 72 or preferred
  local width = math.max(MIN_WIDTH, math.min(preferred, available)) + 72
  if screenWidth and screenWidth > 32 then scale = math.min(scale, (screenWidth - 32) / width) end
  if screenHeight and screenHeight > 200 then scale = math.min(scale, (screenHeight - 70) / ns.WINDOW_MIN_H) end
  return width, scale
end
local function screenRoom(scale)
  local h = tonumber(UIParent:GetHeight())
  if not h or h < 200 then return nil end
  return math.floor((h - 70) / (scale or 1)) -- the banner above and the tabs below stay on screen
end
function ns.windowFitsPage() return ns.db().windowHeight == "page" end

function ns.fitWindowToPage()
  ns.db().windowHeight = "page"
  if frame and frame:IsShown() then refresh() end
end

function ns.windowHeight(scale, measured)
  local want = tonumber(ns.db().windowHeight) or ns.WINDOW_H
  if ns.windowFitsPage() then
    want = math.min(ns.WINDOW_H, measured or (frame and frame:GetHeight()) or ns.WINDOW_H)
  end
  local room = screenRoom(scale or (frame and frame:GetScale()) or 1)
  if ns.tallTabs and ns.tallTabs[activeTab] and not measured then want = math.max(want, room or want) end
  if room then want = math.min(want, room) end
  return math.floor(math.max(ns.WINDOW_MIN_H, want))
end

function ns.placeWindow()
  if not frame then return end
  local p = ns.db().windowPos
  local width, scale = windowGeometry()
  frame:SetWidth(width)
  frame:SetScale(scale)
  frame:SetHeight(ns.windowHeight(scale))
  frame:ClearAllPoints()
  if p then frame:SetPoint(p[1], UIParent, p[2], p[3], p[4]) else frame:SetPoint("CENTER") end
end

-- The header's progress bar, repainted when your experience moves while the window is open (Pace.lua).
function ns.paintHeaderProgress()
  if frame and frame:IsShown() and frame.progress then frame.progress.Paint(tonumber(frame:GetWidth()) or 0) end
end

-- A page turned to fades in over the leather instead of snapping: PAGE_FADE seconds, one alpha a frame.
local PAGE_FADE = 0.16
local fader
local function turnPage()
  fader = fader or CreateFrame("Frame")
  local view, t = scroll, 0
  view:SetAlpha(0.2)
  fader:SetScript("OnUpdate", function(self, dt)
    -- the frame that built the page was long: it counts as one ordinary frame
    t = t + math.min(tonumber(dt) or 0.016, 0.034)
    local p = math.min(1, t / PAGE_FADE)
    view:SetAlpha(0.2 + 0.8 * (1 - (1 - p) * (1 - p)))
    if p >= 1 then self:SetScript("OnUpdate", nil) end
  end)
end

refresh = function(professionSnapshot)
  if not (frame and frame:IsShown()) then return end
  local me = UnitLevel("player")
  local outerWidth, scale = windowGeometry()
  if frame:GetWidth() ~= outerWidth or math.abs(frame:GetScale() - scale) > 0.001
      or math.abs(frame:GetHeight() - ns.windowHeight(scale)) > 1 then
    ns.placeWindow()
  end
  W = outerWidth - 72
  ns.ui.W = W
  content:SetWidth(W)
  if frame.tabRowWidth ~= outerWidth and #tabs > 0 then
    local available = outerWidth - 28 - TAB_GAP * (#tabs - 1)
    for i, tab in ipairs(tabs) do
      tab:SetWidth(math.floor(available * i / #tabs) - math.floor(available * (i - 1) / #tabs))
    end
    frame.tabRowWidth = outerWidth
  end
  viewLevel = viewLevel or me
  if viewLevel < 1 then viewLevel = 1 elseif viewLevel > 60 then viewLevel = 60 end
  levelText:SetText("Level " .. viewLevel)
  if frame.kicker then
    -- the adventurer whose journal it is: their name, then who they have become
    local voice = ns.journey and ns.journey.voice
    local ok, name = ns.try(voice and voice.fullName)
    if not ok or type(name) ~= "string" or name == "" then ok, name = ns.try(UnitName, "player") end
    local jok, epithet = ns.try(voice and voice.epithet, ns.charDB().journey)
    frame.specLine:SetText(ok and type(name) == "string" and name or "The Leveling Codex")
    frame.kicker:SetText("Level " .. me .. " " .. (ns.headerTitle and ns.headerTitle() or ns.CLASS_NAME or "")
      .. (jok and type(epithet) == "string" and epithet ~= "" and ("  -  " .. epithet) or ""))
    frame.portrait.Paint()
    frame.progress.Paint(outerWidth)
  elseif frame.specLine and ns.headerTitle then frame.specLine:SetText(ns.headerTitle()) end
  nowBtn:SetLook(viewLevel == me)
  nowBtn:SetLabel(viewLevel == me and "You" or "Back to " .. me)
  if A.kit() then nowBtn:SetLook(viewLevel ~= me) end
  for _, t in ipairs(tabs) do t:SetSelected(t.key == topKey(activeTab)) end
  local g = groupOf[activeTab]
  if g then lastInGroup[g.key] = activeTab end
  local list = g and groupTabs(g) or {}
  local strip = #list > 1
  for _, b in pairs(subButtons) do b:Hide() end
  if strip then
    local each = math.floor(((tonumber(frame:GetWidth()) or 0) - 32 - 4 * (#list - 1)) / #list)
    for i, key in ipairs(list) do
      local b = subButtons[key]
      b.order = i
      b:ClearAllPoints()
      b:SetPoint("TOPLEFT", subBar, "TOPLEFT", (i - 1) * (each + 4), 0)
      b:SetSize(each, 24)
      b.codexOn = key == activeTab
      b:SetLook(b.codexOn)
      b:Show()
    end
  end
  subBar:SetShown(strip)
  frame.pageTop = strip and 130 or 100
  page:ClearAllPoints()
  page:SetPoint("TOPLEFT", 14, -frame.pageTop)
  page:SetPoint("BOTTOMRIGHT", -14, PAGE_BOTTOM)
  -- remember where the tab we're leaving (or redrawing) was scrolled to
  if shownTab then scrollPos[shownTab] = scroll:GetVerticalScroll() or 0 end
  local edit = pools.edit and pools.edit.list[1]
  local keepSearchFocus = edit and edit:IsShown() and edit:HasFocus()
  local keepEntryFocus
  for kind, pool in pairs(pools) do
    if kind:sub(1,6) == "input:" then
      for i = 1, pool.used do
        local entry = pool.list[i]
        if entry:IsShown() and entry:HasFocus() then keepEntryFocus = entry; break end
      end
    end
  end
  releaseAll()
  listBar:Hide()
  scroll:Show() -- a canvas tab (AddonAPI.lua) hides it while it shows
  scroll:SetPoint("TOPLEFT", page, "TOPLEFT", 12, -10)
  if ns.onTabDraw then ns.onTabDraw(activeTab) end
  if ns.windowFitsPage() then frame.fitLayoutHeight = math.min(ns.WINDOW_H, screenRoom(scale) or ns.WINDOW_H) end
  bookMode = BOOK_TABS[activeTab] and A.book.kit.on() or false
  local turned = shownTab ~= activeTab
  -- a renderer may also return where its writing ends, the x its page starts at and a scene's name
  local h, foot, footX, footScene = renderers[activeTab](viewLevel, professionSnapshot)
  h = h or 0
  if A.kit() and (bookMode or foot) then
    -- a page with room left under its writing closes with an engraving tooled in the leather
    local _, viewport = ns.ui.canvasSize()
    local x, g = footX or 0, C.gold
    A.book.scene(ns.ui, footScene or (activeTab == "professions" and "camp" or "road"), x, foot or h, W - x,
      math.max(h, viewport or 0) - 6, { g[1], g[2], g[3], 0.34 })
  end
  if bookMode then
    local _, viewport = ns.ui.canvasSize()
    A.book.leather(ns.ui, C, 0, 0, W, math.max(h, viewport or 0))
  end
  bookMode = false
  hideSpare()
  frame.fitLayoutHeight = nil
  if ns.windowFitsPage() then frame:SetHeight(ns.windowHeight(scale, h + pageChrome())) end
  content:SetHeight(math.max(h, 10))
  shownTab = activeTab
  if scroll.UpdateScrollChildRect then scroll:UpdateScrollChildRect() end
  local want = scrollPos[activeTab] or 0
  local range = scroll.GetVerticalScrollRange and scroll:GetVerticalScrollRange() or want
  local kept = math.max(0, math.min(want, range or 0))
  scroll:SetVerticalScroll(kept)
  if want > kept and ns.after then
    -- the client can report the old (or no) scroll range until it lays the new page out: try again next frame,
    -- so a redraw (a To 300 switch on the Professions tab) doesn't drop you at the top
    local tab = activeTab
    ns.after(0, function()
      if shownTab ~= tab or scroll:GetVerticalScroll() ~= kept then return end
      if scroll.UpdateScrollChildRect then scroll:UpdateScrollChildRect() end
      local r = scroll.GetVerticalScrollRange and scroll:GetVerticalScrollRange() or 0
      scroll:SetVerticalScroll(math.max(0, math.min(want, r or 0)))
      scrollPos[tab] = scroll:GetVerticalScroll() or kept
    end)
  end
  -- the controller's tags, from what each widget is now (pooled widgets change role between tabs,
  -- and some get their click after the helper drew them): padSkip = nothing to press, padX/padY =
  -- its centre in content coordinates
  for _, kind in ipairs(interactivePoolKinds()) do
    local p = pools[kind]
    for i = 1, p and p.used or 0 do
      local w = p.list[i]
      w.padSkip = (kind ~= "edit" and kind:sub(1,6) ~= "input:" and w:GetScript("OnClick") == nil) or nil
      local _, rel, _, x, y = w:GetPoint(1)
      if rel == content and x and y then
        w.padX, w.padY = x + (w:GetWidth() or 0) / 2, -y + (w:GetHeight() or 0) / 2
      end
    end
  end
  if ns.gamepad then ns.gamepad.refresh(frame) end
  paintVeil()
  if turned then turnPage() end
  if keepSearchFocus and edit:IsShown() then edit:SetFocus() end
  if keepEntryFocus and keepEntryFocus:IsShown() then keepEntryFocus:SetFocus() end
end
ns.refresh = refresh
local lootRefreshQueued
function ns.refreshLootTab(background)
  if not (frame and frame:IsShown() and activeTab=="loot") then return end
  if background then
    local ok,down=ns.try(IsMouseButtonDown,"LeftButton")
    down=ok and down==true
    local hits=pools.hit
    if not down and hits then
      for i=1,hits.used do
        local button=hits.list[i]
        local supported,state=ns.try(button.GetButtonState,button)
        if supported and state=="PUSHED" then down=true;break end
      end
    end
    -- The renderer hides and reuses pooled buttons. Keep a pressed button intact
    -- until its mouse-up can finish before applying delayed item/bag updates.
    if down then
      if not lootRefreshQueued then
        lootRefreshQueued=true
        ns.after(0.08,function()
          lootRefreshQueued=nil
          ns.refreshLootTab(true)
        end)
      end
      return
    end
  end
  refresh()
end
function ns.refreshQuestTab()
  if frame and frame:IsShown() and activeTab == "quests" then refresh() end
end

function ns.refreshProfessionTab(snapshot)
  if frame and frame:IsShown() and activeTab == "professions" then refresh(snapshot) end
end

-- LB/RB on a controller: the next or previous tab, wrapping around.
local function cycleTab(delta)
  local i = 1
  for k, t in ipairs(TABS) do if t[1] == activeTab then i = k end end
  i = (i - 1 + delta) % #TABS + 1
  activeTab = TABS[i][1]
  refresh()
end

-- What the controller can focus, at logical positions (content coordinates, y down): the content's
-- buttons, ticks and clickable strips, the header above it and the tabs below it.
local function listFocusables()
  local out = {}
  for _, kind in ipairs(interactivePoolKinds()) do
    local p = pools[kind]
    for i = 1, p and p.used or 0 do
      local w = p.list[i]
      if w:IsShown() and not w.padSkip then out[#out + 1] = { frame = w, x = w.padX or 0, y = w.padY or 0 } end
    end
  end
  local chrome = frame.padChrome or {}
  local width = content:GetWidth()
  for _, c in ipairs({ { chrome.prev, width * 0.6 }, { chrome.now, width * 0.75 }, { chrome.next, width * 0.9 }, { chrome.close, width + 20 } }) do
    if c[1] and c[1]:IsShown() then out[#out + 1] = { frame = c[1], x = c[2], y = -40, fixed = true } end
  end
  local h = content:GetHeight() or 0
  if listBar:IsShown() then out[#out + 1] = { frame = listBar, x = 75, y = -16, fixed = true } end
  for i, t in ipairs(tabs) do out[#out + 1] = { frame = t, x = i * W / #tabs, y = h + 40, fixed = true } end
  local shown = {}
  for _, b in pairs(subButtons or {}) do if b:IsShown() then shown[#shown + 1] = b end end
  table.sort(shown, function(a, b) return (a.order or 0) < (b.order or 0) end)
  for i, b in ipairs(shown) do out[#out + 1] = { frame = b, x = i * width / (#shown + 1), y = -20, fixed = true } end
  return out
end

-- The flat Codex chrome (when the client has no dialog border): leather, glow, double border.
local function doubleBorder(f)
  local function line(p1, p2, horiz, inset, a)
    local t = f:CreateTexture(nil, "BORDER")
    t:SetColorTexture(C.edge[1], C.edge[2], C.edge[3], a)
    t:SetPoint(p1, inset * (p1:find("LEFT") and 1 or -1), inset * (p1:find("TOP") and -1 or 1))
    t:SetPoint(p2, inset * (p2:find("LEFT") and 1 or -1), inset * (p2:find("TOP") and -1 or 1))
    if horiz then t:SetHeight(1) else t:SetWidth(1) end
  end
  for _, inset in ipairs({ 0, 5 }) do
    local a = inset == 0 and 1 or 0.4
    line("TOPLEFT", "TOPRIGHT", true, inset, a); line("BOTTOMLEFT", "BOTTOMRIGHT", true, inset, a)
    line("TOPLEFT", "BOTTOMLEFT", false, inset, a); line("TOPRIGHT", "BOTTOMRIGHT", false, inset, a)
  end
end

local function flatChrome(f)
  local bg = f:CreateTexture(nil, "BACKGROUND"); bg:SetAllPoints(); bg:SetColorTexture(rgba(C.bg))
  local rock = f:CreateTexture(nil, "BACKGROUND", nil, -1)
  rock:SetAllPoints()
  if rock:SetTexture("Interface\\FrameGeneral\\UI-Background-Rock", "REPEAT", "REPEAT") ~= false then
    if rock.SetHorizTile then rock:SetHorizTile(true); rock:SetVertTile(true) end
    rock:SetVertexColor(rgba(C.rock))
    bg:SetColorTexture(rgba(C.wash))
  else
    rock:Hide()
  end
  local glow = f:CreateTexture(nil, "BACKGROUND", nil, 1)
  glow:SetPoint("TOPLEFT"); glow:SetPoint("TOPRIGHT"); glow:SetHeight(140)
  ns.fade(glow, "VERTICAL", C.glow[1], C.glow[2], C.glow[3], 0, 0.3)
  doubleBorder(f)
end

-- The game's dialog border and background, with a faint theme-coloured glow under the header;
-- external UI's window shell in its theme.
local function chrome(f, glowHeight, main)
  if ns.skinSupport.backing(f, "Shell") then return true end
  if A.kit() then
    -- the Codex's binding: tooled leather, and on the main window brass corner fittings
    A.skin(f, main and "window" or "frame", { tile = A.hideTint(main and "cover" or "note"), tileInset = 4 })
    return true
  end
  if A.backdrop(f, "dialog") then
    -- the dialog background is see-through: darken it so names and effects in the world
    -- don't show through the text
    local fill = f:CreateTexture(nil, "BACKGROUND", nil, 0)
    fill:SetPoint("TOPLEFT", 11, -12); fill:SetPoint("BOTTOMRIGHT", -12, 11)
    fill:SetColorTexture(0.035, 0.035, 0.045, 0.88)
    local glow = f:CreateTexture(nil, "BACKGROUND", nil, 1)
    glow:SetPoint("TOPLEFT", 12, -12); glow:SetPoint("TOPRIGHT", -12, -12); glow:SetHeight(glowHeight or 110)
    ns.fade(glow, "VERTICAL", C.glow[1], C.glow[2], C.glow[3], 0, 0.22)
    return true
  end
  flatChrome(f)
  return false
end

-- A dark inset (the tooltip border) to hold scrolling content or a text box; external UI's darker
-- inset panel in its theme.
local function inset(parent)
  local f = A.frame("Frame", nil, parent)
  if ns.skinSupport.backing(f, "Panel", { inset = true }) then return f end
  if A.kit() then A.skin(f, "card"); return f end
  if not A.backdrop(f, "tooltip", { 0, 0, 0, 0.5 }, { C.edgeSoft[1], C.edgeSoft[2], C.edgeSoft[3], 1 }) then
    local bg = f:CreateTexture(nil, "BACKGROUND"); bg:SetAllPoints(); bg:SetColorTexture(0, 0, 0, 0.35)
  end
  return f
end

-- Escape closes a Codex window through an override binding of ESCAPE, set while it shows, to a
-- hidden button of ours. Never through UISpecialFrames: the game's CloseSpecialWindows (Escape and
-- the pad's B, at a gossip or vendor window too) reads every name there, an addon's entry runs it
-- tainted, and Forever then forbids SetPreferredGamepadInteractTarget ("LevelingCodex_Journey has
-- been blocked"). Override bindings are protected in combat: a change then waits for
-- PLAYER_REGEN_ENABLED.
local escapes = {} -- frame -> its button
local escapeWait = {} -- frames whose binding waits for the end of combat
local escapeEvents
local function escapeBind(f)
  if InCombatLockdown and InCombatLockdown() then
    escapeWait[f] = true
    if escapeEvents then return end
    escapeEvents = CreateFrame("Frame")
    escapeEvents:RegisterEvent("PLAYER_REGEN_ENABLED")
    if ns.perfWatch then ns.perfWatch(escapeEvents, "Window.lua") end
    escapeEvents:SetScript("OnEvent", function()
      local list = escapeWait
      escapeWait = {}
      for frame in pairs(list) do escapeBind(frame) end
    end)
    return
  end
  if type(ClearOverrideBindings) ~= "function" or type(SetOverrideBindingClick) ~= "function" then return end
  pcall(ClearOverrideBindings, f)
  if f:IsShown() then pcall(SetOverrideBindingClick, f, true, "ESCAPE", escapes[f]:GetName(), "LeftButton") end
end
local function closeWithEsc(f)
  if escapes[f] then return end
  local name = f:GetName() .. "Escape"
  local b = _G[name] or CreateFrame("Button", name, UIParent) -- a rebuilt window reuses it (no size: never seen)
  b:SetScript("OnClick", function() if f:IsShown() then f:Hide() end end)
  escapes[f] = b
  f:HookScript("OnShow", escapeBind)
  f:HookScript("OnHide", escapeBind)
  if f:IsShown() then escapeBind(f) end
end
ns.closeWithEsc = closeWithEsc -- other popups (ServiceFinder.lua's menu)

local function makeFrame()
  frame = A.frame("Frame", "LevelingCodexFrame", UIParent)
  frame:SetSize(DEFAULT_WIDTH + 72, ns.WINDOW_H)
  frame:SetFrameStrata("DIALOG")
  frame:SetMovable(true)
  frame:EnableMouse(true)
  frame:SetClampedToScreen(true)
  if frame.SetClampRectInsets then pcall(frame.SetClampRectInsets, frame, 0, 0, 30, -34) end -- keep banner and tabs on screen
  frame:Hide()
  shownTab = nil -- a new scroll frame: keep the saved offsets, don't read the empty one

  chrome(frame, 110, true)
  A.header(frame, "The Leveling Codex", 330)

  -- header (drag here to move): portrait, spec, level picker
  local header = CreateFrame("Frame", nil, frame)
  header:SetPoint("TOPLEFT", 12, -12); header:SetPoint("TOPRIGHT", -12, -12); header:SetHeight(84)
  header:EnableMouse(true)
  header:RegisterForDrag("LeftButton")
  header:SetScript("OnDragStart", function()
    if ns.db().windowLocked then return end
    header.moving = true
    frame:StartMoving()
  end)
  header:SetScript("OnDragStop", function()
    if not header.moving then return end
    header.moving = nil
    frame:StopMovingOrSizing()
    local p1, _, p2, x, y = frame:GetPoint(1)
    ns.db().windowPos = { p1, p2, x, y }
  end)

  local _, token = UnitClass("player")
  local own = A.kit()
  local portrait = own and A.medallion(header, 84, token) or A.portrait(header, 54, token)
  if own then portrait:SetPoint("TOPLEFT", 20, 2) else portrait:SetPoint("TOPLEFT", 6, -12) end
  frame.portrait = portrait

  local spec = header:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
  spec:SetPoint("TOPLEFT", portrait, "TOPRIGHT", own and 6 or 10, own and -20 or -10)
  spec:SetFont(ns.headFont(), 24, "")
  spec.codexHead = 24
  spec:SetTextColor(rgba(C.titleInk))
  spec:SetShadowOffset(1, -1)
  spec:SetText(ns.headerTitle and ns.headerTitle() or (ns.D and (ns.D.spec .. " " .. ns.CLASS_NAME) or (ns.CLASS_NAME or "")))
  frame.specLine = spec
  local kicker = header:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  kicker:SetPoint("TOPLEFT", spec, "BOTTOMLEFT", 1, -3)
  kicker:SetTextColor(rgba(C.goldDim))
  for _, fs in ipairs({ spec, kicker }) do fs:SetJustifyH("LEFT"); fs:SetWordWrap(false) end
  kicker:SetText("WOW: FOREVER  -  LEVELING 1-60")
  frame.kicker = own and kicker or nil

  local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
  close:SetPoint("TOPRIGHT", own and -12 or -6, own and -12 or -6)
  A.dressClose(close)
  if C.eui then ns.skinSupport.call("CloseButton", close) end

  -- level picker: view any level, with the spellbook's page arrows
  local nextB = A.arrow(header, "next"); nextB:SetPoint("TOPRIGHT", own and -44 or -36, own and -16 or -22)
  levelText = header:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  levelText:SetFont(ns.headFont(), 20, "")
  levelText.codexHead = 20
  if C.eui then levelText:SetTextColor(1, 1, 1) else levelText:SetTextColor(rgba(C.gold)) end
  levelText:SetShadowOffset(1, -1)
  levelText:SetWidth(96); levelText:SetJustifyH("CENTER")
  levelText:SetPoint("RIGHT", nextB, "LEFT", -2, 0)
  local prevB = A.arrow(header, "prev"); prevB:SetPoint("RIGHT", levelText, "LEFT", -2, 0)
  nowBtn = A.button(header, 96, 22); nowBtn:SetPoint("TOP", levelText, "BOTTOM", 0, -6)
  nowBtn:SetLabel("You")
  prevB:SetScript("OnClick", function() viewLevel = math.max(1, (viewLevel or 1) - 1); refresh() end)
  nextB:SetScript("OnClick", function() viewLevel = math.min(60, (viewLevel or 1) + 1); refresh() end)
  nowBtn:SetScript("OnClick", function() viewLevel = UnitLevel("player"); refresh() end)
  prevB.tipTitle, prevB.tipText = "Previous level", "Browse the guide at any level."
  nextB.tipTitle, nextB.tipText = "Next level", "Browse the guide at any level."
  frame.padChrome = { prev = prevB, now = nowBtn, next = nextB, close = close }

  -- between them: the chapter you are living and how far it has come
  if own then
    local bar = CreateFrame("Frame", nil, header)
    bar:SetSize(210, 34)
    bar:SetPoint("TOP", header, "TOP", 0, -36)
    local track = A.newSlice(bar, "ARTWORK", 0)
    local fill = A.newSlice(bar, "ARTWORK", 1)
    local function label(point, color)
      local fs = bar:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
      fs:SetPoint(point, bar, point, 0, 0)
      fs:SetTextColor(rgba(color))
      return fs
    end
    local chapter, ahead = label("TOPLEFT", C.gold), label("TOPRIGHT", C.goldDim)
    bar.chapter, bar.ahead = chapter, ahead
    function bar.Paint(outer)
      -- a narrow window keeps the room for your name
      bar:SetShown(outer >= 860)
      spec:SetWidth(outer >= 860 and outer / 2 - 105 - 118 or 0)
      kicker:SetWidth(outer >= 860 and outer / 2 - 105 - 118 or 0)
      if outer < 860 then return end
      local lvl = tonumber(UnitLevel("player")) or 1
      local xok, xp = ns.try(UnitXP, "player")
      local mok, most = ns.try(UnitXPMax, "player")
      xp, most = xok and tonumber(xp) or 0, mok and tonumber(most) or 0
      local share = lvl >= 60 and 1 or most > 0 and math.min(1, xp / most) or 0
      local rok, numeral = ns.try(ns.journey and ns.journey.draw and ns.journey.draw.roman, lvl)
      chapter:SetText("CHAPTER " .. (rok and type(numeral) == "string" and numeral or lvl))
      ahead:SetText(lvl >= 60 and "the summit reached"
        or most <= 0 and "level " .. (lvl + 1) .. " ahead" or math.floor(share * 100) .. "% to level " .. (lvl + 1))
      track:SetPiece("track")
      track:Place(bar, 0, 17, 210, 11)
      fill:SetPiece("fill", true)
      fill:SetColor(C.accent)
      fill:Place(bar, 1, 18, math.max(9, 208 * share), 9)
      fill:SetShown(share > 0)
    end
    frame.progress = bar
  end

  -- the page: a dark inset with the scrolling content
  page = inset(frame)
  ns.ui.boundPage = nil
  if own then
    -- the page itself is leather, so its scroll bar's margin is too
    local hide = page:CreateTexture(nil, "BACKGROUND", nil, -8)
    hide:SetPoint("TOPLEFT", 1, -1); hide:SetPoint("BOTTOMRIGHT", -1, 1)
    local function size()
      A.setTile(hide, "hide", A.hideTint(), tonumber(page:GetWidth()) or 700, tonumber(page:GetHeight()) or 600)
    end
    size()
    hide.codexTile = 256
    if page.HookScript then pcall(page.HookScript, page, "OnSizeChanged", size) end
    A.skin(page, "well")
    ns.ui.boundPage = true
  end
  page:SetPoint("TOPLEFT", 14, -100)
  page:SetPoint("BOTTOMRIGHT", -14, PAGE_BOTTOM)
  -- the grip in the bottom right corner: drag it to make the window taller or shorter
  local grip = CreateFrame("Button", "LevelingCodexSizeGrip", frame)
  grip:SetSize(16, 16)
  grip:SetPoint("BOTTOMRIGHT", -4, PAGE_BOTTOM - 5)
  grip:SetFrameLevel(frame:GetFrameLevel() + 30)
  local gt = grip:CreateTexture(nil, "OVERLAY")
  gt:SetAllPoints(grip)
  if own then gt:SetAlpha(0.6) end
  if gt:SetTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up") == false then gt:SetColorTexture(0.8, 0.7, 0.4, 0.6) end
  grip.tipTitle, grip.tipText = "Window height", "Drag up or down to make the window shorter or taller."
  grip.codexLabel = "Size grip"
  grip:SetScript("OnMouseDown", function()
    local _, cy = GetCursorPosition()
    grip.from, grip.startH = cy, frame:GetHeight()
  end)
  grip:SetScript("OnMouseUp", function()
    if grip.from then grip.from = nil; refresh() end
  end)
  grip:SetScript("OnUpdate", function()
    if not grip.from then return end
    local _, cy = GetCursorPosition()
    local s = (frame.GetEffectiveScale and frame:GetEffectiveScale()) or frame:GetScale() or 1
    ns.db().windowHeight = math.floor(grip.startH + (grip.from - cy) / (s > 0 and s or 1))
    -- the top stays put while the bottom follows the cursor
    if not ns.db().windowPos then
      local left, topEdge = frame:GetLeft(), frame:GetTop()
      if left and topEdge then ns.db().windowPos = { "TOPLEFT", "BOTTOMLEFT", left, topEdge } end
    end
    ns.placeWindow()
  end)
  scroll = CreateFrame("ScrollFrame", nil, page, "UIPanelScrollFrameTemplate")
  frame.codexView = function() return scroll end
  scroll:SetPoint("TOPLEFT", page, "TOPLEFT", 12, -10)
  scroll:SetPoint("BOTTOMRIGHT", -24, 10)
  listBar = A.button(page, 150, 22)
  listBar:SetPoint("TOPLEFT", 8, -10)
  listBar:Hide()
  ns.skinSupport.scrollBar(scroll)
  A.dressScroll(scroll)
  makeVeil()
  content = CreateFrame("Frame", nil, scroll)
  content:SetSize(W, 10)
  scroll:SetScrollChild(content)
  overlay = CreateFrame("Frame", nil, content)
  overlay:SetAllPoints(content)
  overlay:SetFrameLevel(content:GetFrameLevel() + 5)
  top = CreateFrame("Frame", nil, content)
  top:SetAllPoints(content)
  top:SetFrameLevel(content:GetFrameLevel() + 20) -- above the icons (overlay + 1)

  -- Equal-width tabs sit inside the footer and follow the page's edges.
  tabs = {}
  local prev
  for i, t in ipairs(topTabs()) do
    local b = A.dockedTab(frame, t[2])
    if i == 1 then b:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 14, 13)
    else b:SetPoint("LEFT", prev, "RIGHT", TAB_GAP, 0) end
    b.key = t[1]
    b:SetScript("OnClick", function()
      local last = lastInGroup[t[1]]
      activeTab = (last and renderers[last]) and last or t[3]
      refresh()
    end)
    tabs[#tabs + 1] = b
    prev = b
  end
  -- the strip of a group's tabs, between the header and the page
  subBar = CreateFrame("Frame", nil, frame)
  subBar:SetPoint("TOPLEFT", 16, -100)
  subBar:SetPoint("TOPRIGHT", -16, -100)
  subBar:SetHeight(24)
  subBar:Hide()
  subButtons = {}
  for _, g in pairs(GROUPS) do
    for _, key in ipairs(groupTabs(g)) do
      local b = A.segment(subBar)
      b:SetLabel(tabLabel(key))
      b.codexLabel = tabLabel(key)
      b:SetScript("OnClick", function() activeTab = key; refresh() end)
      b:Hide()
      subButtons[key] = b
    end
  end
  ns.skinSupport.fonts(frame) -- the title, kicker and tabs (the pooled text sets its own: styleFS)
  frame:SetScript("OnShow", function() viewLevel = viewLevel or UnitLevel("player"); refresh() end)
  frame:SetScript("OnHide", function() if ns.onTabDraw then ns.onTabDraw(nil) end end)
  -- after OnShow is set: Escape and the controller (Gamepad.lua) hook it
  closeWithEsc(frame)
  ns.gamepad.attach(frame, { main = true, scroll = scroll, focusables = listFocusables, onTab = cycleTab })
  ns.placeWindow()
end

----------------------------------------------------------------------------
-- Copy a macro: the body in a text box, already selected, for when CreateMacro fails
-- (slots full, combat lockdown) or the player wants to make it themselves.
----------------------------------------------------------------------------

local copy

local function makeCopy()
  copy = A.frame("Frame", "LevelingCodexCopy", UIParent)
  copy:SetSize(480, 330)
  copy:SetFrameStrata("FULLSCREEN_DIALOG")
  copy:SetMovable(true)
  copy:EnableMouse(true)
  copy:SetClampedToScreen(true)
  copy:RegisterForDrag("LeftButton")
  copy:SetScript("OnDragStart", function(self) self:StartMoving() end)
  copy:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
  copy:SetPoint("CENTER", UIParent, "CENTER", 0, 60)
  copy:Hide()
  closeWithEsc(copy)

  chrome(copy, 80)
  local _, title = A.header(copy, "Copy a macro", 300)
  copy.title = title

  copy.help = copy:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  copy.help:SetPoint("TOPLEFT", 24, -34)
  copy.help:SetWidth(432); copy.help:SetJustifyH("LEFT"); copy.help:SetWordWrap(true)
  copy.help:SetTextColor(rgba(C.light))
  copy.macroHelp = "The text is selected: press Ctrl+C (Cmd+C on a Mac). Then in Esc > Macros click New, " ..
    "choose the character tab, name it, and paste with Ctrl+V into the macro box."

  local well = inset(copy)
  well:SetPoint("TOPLEFT", 18, -76); well:SetPoint("BOTTOMRIGHT", -18, 50)

  local eb = CreateFrame("EditBox", nil, well)
  eb:SetMultiLine(true)
  eb:SetAutoFocus(false)
  eb:SetFontObject("GameFontHighlight")
  pcall(eb.SetFont, eb, FONT_MONO, 13, "")
  if eb.SetTextColor then eb:SetTextColor(rgba(C.codeInk)) end
  eb:SetPoint("TOPLEFT", 10, -10)
  eb:SetSize(424, 180)
  eb:SetMaxLetters(0)
  local function reselect(self) self:SetFocus(); self:HighlightText() end
  eb:SetScript("OnEscapePressed", function() copy:Hide() end)
  eb:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
  -- read-only: typing puts the macro back, still selected (a paste box keeps what you type)
  eb:SetScript("OnTextChanged", function(self, userInput)
    if copy.paste then return end
    if userInput and copy.body and self:GetText() ~= copy.body then self:SetText(copy.body); self:HighlightText() end
  end)
  eb:SetScript("OnMouseUp", reselect)
  copy.edit = eb

  copy.count = copy:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  copy.count:SetPoint("BOTTOMLEFT", 24, 24)
  copy.count:SetWidth(210) -- clear of the buttons at the bottom right (a refused code's reason wraps)
  copy.count:SetJustifyH("LEFT")
  copy.count:SetWordWrap(true)
  copy.count:SetTextColor(rgba(C.dim))

  local function button(label, w, onClick)
    local b = A.button(copy, w, 22)
    b:SetLabel(label)
    b:SetScript("OnClick", onClick)
    return b
  end
  copy.done = button("Done", 90, function() copy:Hide() end)
  copy.done:SetPoint("BOTTOMRIGHT", -20, 18)
  copy.nextB = button("Next", 70, function() ns.showMacroCopy(nil, nil, 1) end)
  copy.nextB:SetPoint("RIGHT", copy.done, "LEFT", -6, 0)
  copy.prevB = button("Back", 70, function() ns.showMacroCopy(nil, nil, -1) end)
  copy.prevB:SetPoint("RIGHT", copy.nextB, "LEFT", -6, 0)
  -- paste mode: hand the text to the entry's onAccept; a refusal says why and keeps the box open
  copy.useB = button("Use this code", 120, function()
    local cur = copy.list and copy.list[copy.index]
    if not (cur and cur.onAccept) then return end
    local ok, why = cur.onAccept(copy.edit:GetText())
    if ok then copy:Hide() else copy.count:SetText(why or "") end
  end)
  copy.useB.codexLabel = "Use this code"
  copy.useB:SetPoint("RIGHT", copy.done, "LEFT", -6, 0)
  eb:SetScript("OnEnterPressed", function()
    if copy.singleLine and copy.useB:IsShown() then copy.useB:Click() end
  end)
  local close = CreateFrame("Button", nil, copy, "UIPanelCloseButton")
  close:SetPoint("TOPRIGHT", -6, -6)
  A.dressClose(close)
  if C.eui then ns.skinSupport.call("CloseButton", close) end
  ns.skinSupport.fonts(copy) -- the title, help and count (the macro text keeps Arial Narrow)
  copy:HookScript("OnHide", function(self) self.edit:ClearFocus() end) -- give the keyboard back
  -- the controller: the text first, then the box's buttons along one row
  ns.gamepad.attach(copy, { focusables = function()
    local out = { { frame = copy.edit, x = 0, y = 0, fixed = true } }
    local i = 0
    for _, k in ipairs({ copy:GetChildren() }) do
      if k:IsShown() and k:GetObjectType() == "Button" then
        i = i + 1
        out[#out + 1] = { frame = k, x = 100 * i, y = 0, fixed = true }
      end
    end
    return out
  end })
end

-- Show one macro (m), optionally as part of a list (the ones that couldn't be made);
-- step = 1 / -1 moves through that list.
function ns.showMacroCopy(m, list, step)
  if not copy then makeCopy() end
  if m then
    copy.list = list or { m }
    copy.index = 1
    for i, x in ipairs(copy.list) do if x == m then copy.index = i end end
  elseif step and copy.list then
    copy.index = (copy.index - 1 + step) % #copy.list + 1
  end
  local cur = copy.list and copy.list[copy.index]
  if not cur then return end
  local many = #copy.list > 1
  copy.title:SetText(cur.copyTitle or (cur.recording and "Copy quest recorder log" or ("Copy the " .. cur.name .. " macro")))
  copy.help:SetText(cur.help or (cur.recording and "Press Ctrl+C to copy the selected log, then paste it into a text file." or copy.macroHelp))
  copy.count:SetText(many and ("Macro " .. copy.index .. " of " .. #copy.list .. " to make yourself") or "")
  copy.nextB:SetShown(many); copy.prevB:SetShown(many)
  copy.paste = cur.paste and true or false
  copy.singleLine = cur.singleLine and true or false
  copy:SetHeight(copy.singleLine and 168 or 330)
  copy.edit:SetMultiLine(not copy.singleLine)
  copy.edit:SetHeight(copy.singleLine and 22 or 180)
  copy.useB:SetShown(copy.paste)
  -- a paste box names its own action ("Save note"); Done then reads Cancel, since it keeps nothing
  local use = cur.acceptLabel or "Use this code"
  copy.useB:SetLabel(use)
  copy.useB.codexLabel = use
  copy.done:SetLabel(copy.paste and cur.acceptLabel and "Cancel" or "Done")
  copy.body = cur.body or ""
  copy:Show()
  copy.edit:SetText(copy.body)
  copy.edit:SetFocus()
  if not copy.paste then copy.edit:HighlightText() end
end

function ns.toggleWindow()
  if not tabLabel(activeTab) then activeTab = "settings" end
  if not frame then makeFrame() end
  if frame:IsShown() then frame:Hide(); return end
  -- opened within a minute of a banner: open what it was about (once)
  local b = ns.lastBanner
  ns.lastBanner = nil
  if b and GetTime() - b.at <= 60 and renderers[b.tab] then
    activeTab = b.tab
    if b.level then viewLevel = b.level end
    if b.key and ns.profTabShow then ns.profTabShow(b.key) end
  end
  frame:Show()
end

-- Theme change: rebuild the window (and drop the banner) in the new colours. A closed window stays
-- closed (external UI's accent changes rebuild too).
function ns.rebuildForTheme()
  ns.useTheme(ns.themeName())
  if ns.questRefresh then ns.questRefresh() end
  if ns.loot then ns.loot.refreshTracker() end
  ns.dropToast()
  if copy then copy:Hide(); copy = nil end
  rebuildWindow()
  if ns.addonTabsThemeChanged then ns.addonTabsThemeChanged() end
end

-- Build the window again (a theme switch, or another addon's tab registered late).
rebuildWindow = function()
  if not frame then return end
  local shown = frame:IsShown()
  frame:Hide(); frame = nil -- hiding first releases the controller highlight
  for _, p in pairs(pools) do for i = 1, #p.list do p.list[i]:Hide() end end
  pools = {}
  shownTab = nil
  makeFrame()
  if shown then frame:Show() end
end

function ns.hasTab(key) return tabLabel(key) ~= nil end

function ns.openTab(tab, atTop)
  if not tabLabel(tab) then return end
  ns.lastBanner = nil -- a banner click (or any direct opening) has used it
  if not frame then makeFrame() end
  if atTop then
    scrollPos[tab] = 0
    if shownTab == tab then scroll:SetVerticalScroll(0) end
  end
  activeTab = tab
  if frame:IsShown() then refresh() else frame:Show() end
end
