-- AuctionPanel.lua: the Codex tabs in the auction house's tab row (ns.auctionPanel, P).
-- Five tab buttons after the last tab hanging under the auction house (Blizzard's, Auctionator's):
-- Codex (the overview), Market (movers, hot items, charts, your trades), Deals, Quick Sell and Scan,
-- each showing its page on a panel over the auction house's content. The header carries the
-- page's quick refresh, Scan all and the ticker on every page.
-- Taint: the Codex never calls Blizzard's SetDisplayMode, never hides Blizzard's frames and never
-- joins its Tabs list. Clicking another tab (an OnClick hook) or the auction house changing mode
-- (hooksecurefunc on SetDisplayMode) hides the panel. Every post, purchase and cancel is one click
-- on a button here (AuctionTrade.lua); nothing runs by itself.
local _, ns = ...
local Q = ns.quests
local try = Q.try

local P = {}
ns.auctionPanel = P

P.PAGES = {
  { "overview", "Codex", "Your visit, market data and what your guide needs." },
  { "market", "Market", "Biggest movers, hot items, price charts and your wins and losses." },
  { "deals", "Deals", "Listings under vendor price or far under their usual price, and the deal sniper." },
  { "upgrades", "Upgrades", "Better gear listed right now, for you or any of your characters, ranked by the Codex's gear scores." },
  { "shopping", "Shopping", "Materials for your profession routes and any recipe you add: what to buy, what it costs, one click each." },
  { "crafting", "Crafting", "Every recipe you can make, ranked by profit after the auction cut: what to craft and sell today." },
  { "farms", "Farms", "Where to farm gold at your level: every farm's drops priced from your scans, in gold an hour." },
  { "selling", "Quick Sell", "Post your bags at the right price, and watch your auctions for undercuts." },
  { "scan", "Scan", "Full and paged scans, quick searches, settings and item look-up." },
}
local page, reopen, picked = "overview", false, false
local root, panel, body, lookupBox, minBox, shopBox
local numBoxes = {}
local tabs, ours = {}, {}
local placedAfter, shows = nil, 0 -- tabs[i] = the button for P.PAGES[i]; ours[button] = true
local hooked = {}
local offsets, wheelKey = {}, nil
local view = { deals = "vendor", hidden = false, lookup = nil, market = nil, marketMode = "movers" }
local ticker
local forgetAt
local GREEN, RED, ORANGE = { 0.3, 0.9, 0.35 }, { 1, 0.38, 0.32 }, { 1, 0.6, 0.2 }
local CYAN, MINT = { 0.35, 0.84, 0.92 }, { 0.45, 0.96, 0.58 }
local ORNAMENT = "Interface\\AddOns\\LevelingCodex\\media\\loot-ornament.tga"
local QUAL_RING = {
  [0] = { 0.52, 0.52, 0.52, 0.7 },
  [1] = { 0.78, 0.80, 0.84, 0.65 },
  [2] = { 0.20, 0.88, 0.28, 0.85 },
  [3] = { 0.12, 0.52, 1.00, 0.90 },
  [4] = { 0.68, 0.28, 0.96, 0.92 },
  [5] = { 1.00, 0.52, 0.08, 0.95 },
}
local function M() return ns.auctionMarket end

local function has(t, name) return type(t) == "table" and type(t[name]) == "function" end
local function now() return tonumber(time and time()) or 0 end
local function A() return ns.auction end
local function T() return ns.auctionTrade end

function P.enabled() return not ns.db().noAuctionTabs end
function P.shown() return panel ~= nil and panel:IsShown() and root ~= nil and root:IsShown() and true or false end
function P.page() return page end

----------------------------------------------------------------------------
-- The tab button
----------------------------------------------------------------------------

-- Tab buttons hanging under the auction house: its Tabs list, named children with "Tab", and any
-- button in the row under it, however deep (Auctionator puts its tabs on a frame of its own, so
-- they were missed and drew over the Codex tabs).
local function inRow(r, b)
  local bottom = tonumber((try(r.GetBottom, r)))
  local t = has(b, "GetTop") and tonumber((try(b.GetTop, b)))
  if not (bottom and t) then return nil end
  return t >= bottom - 40 and t <= bottom + 12
end

local function tabsOf(r)
  local list, seen = {}, {}
  local function add(b)
    if type(b) == "table" and not ours[b] and not seen[b] and has(b, "IsShown") then seen[b] = true; list[#list + 1] = b end
  end
  if type(r.Tabs) == "table" then for _, b in ipairs(r.Tabs) do add(b) end end
  local function walk(f, depth)
    if not has(f, "GetChildren") or depth > 3 then return end
    for _, c in ipairs({ f:GetChildren() }) do
      if not ours[c] and c ~= panel then
        local name = has(c, "GetName") and c:GetName()
        local kind = has(c, "GetObjectType") and c:GetObjectType()
        local button = kind == "Button" or kind == "CheckButton"
        local named = type(name) == "string" and name:lower():find("tab", 1, true) and not name:find("^LevelingCodex")
        if button and ((depth == 1 and named) or inRow(r, c)) then add(c)
        elseif not button and has(c, "IsShown") and c:IsShown() then walk(c, depth + 1) end
      end
    end
  end
  walk(r, 1)
  return list
end

local function edges(b)
  local l = tonumber((try(b.GetLeft, b)))
  if not l then return end
  local r = has(b, "GetRight") and tonumber((try(b.GetRight, b)))
  return l, r or (l + (tonumber((try(b.GetWidth, b))) or 0))
end

-- Side tabs: with Auctionator's tabs the row is full, so the Codex tabs stand in a rail fixed to
-- the auction house's right edge (the dialog's gold border, its left edge over the window's), each
-- a full-width plate with an icon and its label; the open one lit with a gold bar. The bottom-tab
-- art (A.tab's) is faded out while they're side tabs and back when they return to the row.
local SIDE_ICONS = { overview = ns.ADDON_ICON, market = "INV_Scroll_03", deals = "INV_Misc_Coin_01",
  selling = "INV_Misc_Bag_10", scan = "INV_Misc_Spyglass_03", shopping = "INV_Misc_Note_01",
  crafting = "Trade_BlackSmithing", farms = "INV_Misc_Coin_02", upgrades = "INV_Chest_Chain_05" }
local SIDE_W, SIDE_H, SIDE_GAP, SIDE_PAD = 128, 28, 3, 13
local rail
local strip -- LevelingCodexAHTabStrip, the tabs' parent (makeTabs)
local function sideParts(tab, i)
  if tab.side then return tab.side end
  local sd = {}
  sd.bg = tab:CreateTexture(nil, "BACKGROUND")
  sd.bg:SetAllPoints()
  sd.edge = tab:CreateTexture(nil, "BORDER")
  sd.edge:SetPoint("BOTTOMLEFT", tab, "BOTTOMLEFT", 0, 0)
  sd.edge:SetPoint("BOTTOMRIGHT", tab, "BOTTOMRIGHT", 0, 0)
  sd.edge:SetHeight(1)
  sd.bar = tab:CreateTexture(nil, "ARTWORK")
  sd.bar:SetPoint("TOPLEFT", tab, "TOPLEFT", 0, 0)
  sd.bar:SetPoint("BOTTOMLEFT", tab, "BOTTOMLEFT", 0, 0)
  sd.bar:SetWidth(3)
  sd.icon = tab:CreateTexture(nil, "ARTWORK")
  sd.icon:SetSize(18, 18)
  sd.icon:SetPoint("LEFT", tab, "LEFT", 8, 0)
  ns.setIcon(sd.icon, SIDE_ICONS[P.PAGES[i][1]] or ns.ADDON_ICON)
  sd.hl = tab:CreateTexture(nil, "HIGHLIGHT")
  sd.hl:SetAllPoints()
  sd.hl:SetColorTexture(1, 0.82, 0, 0.1)
  tab.side = sd
  return sd
end
local function sideStyle(tab, i, side, on)
  local own = {}
  if tab.side then for _, t in pairs(tab.side) do own[t] = true end end
  for _, r in ipairs(tab.artRegions or {}) do
    if has(r, "SetAlpha") then r:SetAlpha(side and 0 or 1) end
  end
  if not side then
    if tab.side then for _, t in pairs(tab.side) do t:Hide() end end
    tab.label:SetShadowOffset(1, -1)
    return
  end
  local sd = sideParts(tab, i)
  for _, t in pairs(sd) do t:Show() end
  local C = ns.C
  tab.label:ClearAllPoints()
  tab.label:SetPoint("LEFT", tab, "LEFT", 32, 0)
  sd.icon:SetDesaturated(not on)
  sd.icon:SetAlpha(on and 1 or 0.75)
  if ns.art.kit() then
    -- the Codex's own labels: the open page a vellum slip, the others leather
    sd.bg:Hide(); sd.edge:Hide(); sd.bar:Hide()
    if not sd.skin then sd.skin = ns.art.newSlice(tab, "BACKGROUND", 0) end
    sd.skin:SetPiece(on and "slip" or "btn")
    sd.skin:Fit(tab)
    sd.skin:Show()
    tab.label:SetTextColor(ns.rgba(on and C.slipInk or C.gold))
    tab.label:SetShadowOffset(on and 0 or 1, on and 0 or -1)
    return
  end
  if sd.skin then sd.skin:Hide() end
  sd.bg:SetColorTexture(on and 0.2 or 0.06, on and 0.16 or 0.05, on and 0.08 or 0.04, on and 0.95 or 0.9)
  sd.edge:SetColorTexture(C.gold[1], C.gold[2], C.gold[3], 0.25)
  sd.bar:SetColorTexture(C.gold[1], C.gold[2], C.gold[3], 1)
  sd.bar:SetShown(on and true or false)
  if on then tab.label:SetTextColor(1, 1, 1) else tab.label:SetTextColor(1, 0.82, 0) end
end
-- The Codex's tabs, rail and panel sit on UIParent, anchored to the auction house in its strata and
-- scale, never inside it: Forever's controller UI walks the auction house's own children, and Codex
-- frames among them ran its code tainted (blocked actions when B closed the window). Hidden when the
-- auction house closes (P.onClose, and a watch in case that event never comes).
local function follow(f)
  if not (f and root) then return end
  local ok, strata = pcall(root.GetFrameStrata, root)
  if ok and strata and has(f, "SetFrameStrata") then pcall(f.SetFrameStrata, f, strata) end
  local rs, us = tonumber((try(root.GetEffectiveScale, root))), tonumber((try(UIParent.GetEffectiveScale, UIParent)))
  if rs and us and us > 0 and has(f, "SetScale") then pcall(f.SetScale, f, rs / us) end
end
P.follow = follow
-- The Codex's own frames at the auction house (tabs, rail, panel): what the harness reaches.
function P.frames()
  local out = {}
  for _, t in ipairs(tabs) do out[#out + 1] = t end
  if strip then out[#out + 1] = strip end
  if rail then out[#out + 1] = rail end
  if panel then out[#out + 1] = panel end
  return out
end

local function makeRail()
  if rail then return rail end
  rail = ns.art.frame("Frame", "LevelingCodexAHTabRail", UIParent)
  follow(rail)
  rail.fill = rail:CreateTexture(nil, "BACKGROUND")
  rail.fill:SetPoint("TOPLEFT", rail, "TOPLEFT", 4, -4)
  rail.fill:SetPoint("BOTTOMRIGHT", rail, "BOTTOMRIGHT", -4, 4)
  rail.fill:SetColorTexture(0.03, 0.03, 0.03, 0.96)
  rail.border = ns.art.backdrop(rail, "dialog", { 0, 0, 0, 0 }, { 1, 1, 1, 1 })
  if not rail.border then
    rail.edges = {}
    for k = 1, 4 do rail.edges[k] = rail:CreateTexture(nil, "BORDER") end
    rail.edges[1]:SetPoint("TOPLEFT"); rail.edges[1]:SetPoint("TOPRIGHT"); rail.edges[1]:SetHeight(2)
    rail.edges[2]:SetPoint("BOTTOMLEFT"); rail.edges[2]:SetPoint("BOTTOMRIGHT"); rail.edges[2]:SetHeight(2)
    rail.edges[3]:SetPoint("TOPRIGHT"); rail.edges[3]:SetPoint("BOTTOMRIGHT"); rail.edges[3]:SetWidth(2)
    rail.edges[4]:SetPoint("TOPLEFT"); rail.edges[4]:SetPoint("BOTTOMLEFT"); rail.edges[4]:SetWidth(2)
    for _, e in ipairs(rail.edges) do e:SetColorTexture(ns.C.gold[1], ns.C.gold[2], ns.C.gold[3], 0.8) end
  end
  return rail
end

-- The first Codex tab right of the rightmost shown tab, with the same gap as the two before it;
-- the others in a row after it.
local placedBelow -- true while the tabs sit in their own row under the others
local function place()
  local tab = tabs[1]
  if not tab or not root then return end
  -- only buttons in the row under the auction house (a stray "*Tab*" button elsewhere would
  -- carry the Codex tabs off with it)
  local shown, level = {}, 0
  for _, b in ipairs(tabsOf(root)) do
    local visible = has(b, "IsVisible") and b:IsVisible() or (not has(b, "IsVisible") and b:IsShown())
    if visible and inRow(root, b) ~= false then
      local l, r = edges(b)
      if l and r then shown[#shown + 1] = { b = b, l = l, r = r } end
      level = math.max(level, tonumber((try(b.GetFrameLevel, b))) or 0)
    end
  end
  table.sort(shown, function(a, b) return a.r < b.r end)
  placedAfter = shown[#shown] and shown[#shown].b or nil
  -- above every other tab, so nothing that lands on the row later can cover them
  for _, t in ipairs(tabs) do if has(t, "SetFrameLevel") then pcall(t.SetFrameLevel, t, level + 2) end end
  tab:ClearAllPoints()
  local last, prev = shown[#shown], shown[#shown - 1]
  -- a row too long to take them (Auctionator adds four tabs): a column on the auction house's
  -- right edge, up from its bottom right corner
  local width = 0
  for i, t in ipairs(tabs) do width = width + (tonumber((try(t.GetWidth, t))) or 90) - (i > 1 and 8 or 0) end
  local rootRight, rootBottom = tonumber((try(root.GetRight, root))), tonumber((try(root.GetBottom, root)))
  local rowBottom
  for _, e in ipairs(shown) do
    local b = tonumber((try(e.b.GetBottom, e.b)))
    if b then rowBottom = math.min(rowBottom or b, b) end
  end
  placedBelow = nil
  if last and rootRight and rootBottom and rowBottom and last.r + 10 + width > rootRight + 4 then
    -- a column up the auction house's right edge from its bottom corner, Codex on top
    placedBelow = true
    local n = #tabs
    local r = makeRail()
    r:ClearAllPoints()
    r:SetSize(SIDE_W + 2 * SIDE_PAD, n * SIDE_H + (n - 1) * SIDE_GAP + 2 * SIDE_PAD)
    r:SetPoint("BOTTOMLEFT", root, "BOTTOMRIGHT", -7, 0)
    pcall(r.SetFrameLevel, r, level + 1)
    r:Show()
    for i = 1, n do
      tabs[i]:ClearAllPoints()
      tabs[i]:SetSize(SIDE_W, SIDE_H)
      tabs[i]:SetPoint("TOPLEFT", r, "TOPLEFT", SIDE_PAD, -SIDE_PAD - (i - 1) * (SIDE_H + SIDE_GAP))
      sideStyle(tabs[i], i, true, tabs[i].lit)
    end
    return
  end
  if rail then rail:Hide() end
  for i, t in ipairs(tabs) do
    if t.side then
      t:SetSize(t.rowW or 90, 32)
      sideStyle(t, i, false)
      t:SetSelected(t.lit or false)
    end
  end
  if last then
    local gap = prev and math.max(-20, math.min(10, last.l - prev.r)) or 0
    tab:SetPoint("LEFT", last.b, "RIGHT", gap, 0)
  else
    tab:SetPoint("TOPLEFT", root, "BOTTOMLEFT", 12, 2)
  end
  for i = 2, #tabs do
    tabs[i]:ClearAllPoints()
    tabs[i]:SetPoint("LEFT", tabs[i - 1], "RIGHT", -8, 0)
  end
end

local function hookTabs()
  local blizzard = {}
  if type(root.Tabs) == "table" then for _, b in ipairs(root.Tabs) do blizzard[b] = true end end
  for _, b in ipairs(tabsOf(root)) do
    -- Blizzard's own tabs are left alone: their clicks call SetDisplayMode (hooked below), and a hook
    -- of ours inside their click ran tainted in the controller's path. Other add-ons' tabs (Auctionator)
    -- don't call it, so they keep a hook.
    if not hooked[b] and not blizzard[b] and has(b, "HookScript") then
      hooked[b] = true
      pcall(b.HookScript, b, "OnClick", function(self) picked = true; P.close(self) end)
    end
  end
  if not hooked[root] and has(root, "SetDisplayMode") and type(hooksecurefunc) == "function" then
    hooked[root] = true
    pcall(hooksecurefunc, root, "SetDisplayMode", function() P.close() end)
  end
end

-- The tabs hang on one strip (on UIParent, following the auction house's strata and scale): with
-- Settings > Helpers > CONTROLLER on, the strip is one window of the controller's L2/R2 cycle.
local function makeTabs()
  strip = strip or CreateFrame("Frame", "LevelingCodexAHTabStrip", UIParent)
  strip:SetSize(1, 1)
  follow(strip)
  if root then strip:ClearAllPoints(); strip:SetPoint("TOP", root, "BOTTOM", 0, 0) end
  if ns.padNative then ns.padNative.add(strip, "side", nil, { deferGuard = true }) end
  for i, pg in ipairs(P.PAGES) do
    local tab = ns.art.tab(strip, pg[2])
    tab.codexLabel = pg[2]
    tab.tipTitle = i == 1 and ns.moduleName("auction") or ("Codex: " .. pg[2])
    tab.tipText = pg[3]
    tab:SetScript("OnClick", function() picked = true; P.open(pg[1]) end)
    if has(tab, "HookScript") then
      tab:HookScript("OnEnter", ns.art.showTip)
      tab:HookScript("OnLeave", ns.art.hideTip)
    end
    tab.artRegions = {}
    for _, r in ipairs({ tab:GetRegions() }) do
      if r ~= tab.label then tab.artRegions[#tab.artRegions + 1] = r end
    end
    tab.rowW = tonumber((try(tab.GetWidth, tab))) or 90
    tabs[i], ours[tab] = tab, true
  end
end

-- Lights the tab of the page showing (none when the panel is closed).
local function lightTabs(on)
  for i, tab in ipairs(tabs) do
    tab.lit = on and P.PAGES[i][1] == page or false
    tab:SetSelected(tab.lit)
    if placedBelow then sideStyle(tab, i, true, tab.lit) end
  end
end

----------------------------------------------------------------------------
-- The panel and its pooled widgets
----------------------------------------------------------------------------

local pools = {}
local function take(kind, make)
  local p = pools[kind]
  if not p then
    p = { list = {}, used = 0, shown = 0, make = make }
    p.lazy = kind:find("^fs:") or kind:find("^rect:") or kind == "slice"
    pools[kind] = p
  end
  p.used = p.used + 1
  local w = p.list[p.used]
  if not w then w = p.make(); p.list[p.used] = w end
  w:ClearAllPoints()
  w:Show()
  return w
end
-- Text, flat colours and slices stay shown for the new page to take over (P.hideSpare hides the rest).
local function releaseAll()
  for _, p in pairs(pools) do
    p.shown = math.max(p.shown, p.used)
    if not p.lazy then
      for i = 1, p.shown do p.list[i]:Hide() end
      p.shown = 0
    end
    p.used = 0
  end
  if lookupBox then lookupBox:Hide() end
  if minBox then minBox:Hide() end
  -- hiding an edit box drops its focus: the shopping box stays up while you type into it
  if shopBox and page ~= "shopping" then shopBox:Hide() end
  if page ~= "shopping" then for _, b in pairs(numBoxes) do b:Hide() end end
end

function P.hideSpare()
  for _, p in pairs(pools) do
    for i = p.used + 1, p.shown do p.list[i]:Hide() end
    p.shown = p.used
  end
end

local FONTS = { title = "GameFontNormalLarge", head = "GameFontNormal", body = "GameFontHighlight",
  small = "GameFontHighlightSmall", dim = "GameFontDisableSmall" }

-- Text at x, y (y grows down) in width w; returns its height.
local function text(s, x, y, w, kind, color, justify, wrap)
  local font = FONTS[kind] or FONTS.small
  local face = (kind == "title" or kind == "head") and ns.art.font("head") or nil -- the Codex's heading face
  local f = take("fs:" .. font .. (face and "+" or ""), function()
    local made = body:CreateFontString(nil, "OVERLAY", font)
    if face and made:SetFont(face, kind == "title" and 19 or 14, "") == false then made:SetFontObject(font) end
    return made
  end)
  f:SetPoint("TOPLEFT", body, "TOPLEFT", x, -y)
  f:SetWidth(w or 0)
  f:SetJustifyH(justify or "LEFT")
  f:SetWordWrap(wrap and true or false)
  f:SetText(s or "")
  local c = color or ns.C.light
  f:SetTextColor(c[1], c[2], c[3], c[4] or 1)
  return wrap and math.max(12, tonumber(f:GetStringHeight()) or 12) or 14, f
end

local function rect(x, y, w, h, color, layer)
  local t = take("rect:" .. (layer or "BACKGROUND"), function() return body:CreateTexture(nil, layer or "BACKGROUND") end)
  t:SetPoint("TOPLEFT", body, "TOPLEFT", x, -y)
  t:SetSize(math.max(1, w), math.max(1, h))
  t:SetColorTexture(ns.rgba(color))
  return t
end

-- One of the console's painted pieces (Art.lua's nine slices) on the page, tinted; nil without the art.
function P.slice(piece, x, y, w, h, color, layer, sub, scale)
  if not ns.art.kit() then return nil end
  local s = take("slice", function() return ns.art.newSlice(body) end)
  s:SetDrawLayer(layer or "BACKGROUND", sub or 0)
  s:SetPiece(piece)
  s:SetColor(color or P.WHITE)
  s:Place(body, x, y, w, h, scale)
  return s
end
P.WHITE = { 1, 1, 1, 1 }
-- A whole small piece (a gem) on the page.
function P.piece(piece, x, y, size, color)
  local t = take("piece", function() return body:CreateTexture(nil, "ARTWORK", nil, 2) end)
  t:SetPoint("TOPLEFT", body, "TOPLEFT", x, -y)
  t:SetSize(size, size)
  ns.art.setPiece(t, piece, color)
  return t
end
-- A window for figures: black glass on the board, or a flat dark box.
function P.cell(x, y, w, h)
  return P.slice("cell", x, y, w, h, nil, "BORDER", -2) or P.cell(x, y, w, h)
end

-- An engraving low on an empty board (or in the room under a short list), so it doesn't read as a page
-- that failed to load. Nothing without the art or the room.
function P.scene(name, x, y, w, h)
  local wide = math.min(300, w - 40)
  if not ns.art.kit() or h < wide / 2 + 16 or wide < 120 then return end
  local at = ns.art.PLATES[name]
  local file = at and ns.art.FILES[at[1]]
  if not file or not ns.art.hasFile(file) then return end
  local t = take("scene", function() return body:CreateTexture(nil, "ARTWORK", nil, -1) end)
  t:SetTexture(file)
  t:SetTexCoord(at[2] / 2, (at[2] + 1) / 2, at[3] / at[4], (at[3] + 1) / at[4])
  local g = ns.C.gold
  t:SetVertexColor(g[1], g[2], g[3], 0.22)
  t:SetPoint("TOPLEFT", body, "TOPLEFT", x + (w - wide) / 2, -(y + (h - wide / 2) / 2))
  t:SetSize(wide, wide / 2)
  return t
end

-- A card: a filled box with a 1 px edge and a heading.
local function card(x, y, w, h, title, right)
  rect(x, y, w, h, ns.C.panel)
  local e = ns.C.edge
  local edge = { e[1], e[2], e[3], 0.55 }
  rect(x, y, w, 1, edge, "BORDER"); rect(x, y + h - 1, w, 1, edge, "BORDER")
  rect(x, y, 1, h, edge, "BORDER"); rect(x + w - 1, y, 1, h, edge, "BORDER")
  if title then
    text(title, x + 12, y + 10, w - 24, "head", ns.C.gold)
    if right then text(right, x + 12, y + 11, w - 24, "dim", ns.C.dim, "RIGHT") end
  end
end

local function icon(path, x, y, size)
  local t = take("icon", function() return body:CreateTexture(nil, "ARTWORK") end)
  t:SetPoint("TOPLEFT", body, "TOPLEFT", x, -y)
  t:SetSize(size, size)
  ns.setIcon(t, path or "INV_Misc_QuestionMark")
  return t
end

-- A button: label, codexLabel (what tests and the controller name it), tooltip, enabled.
local function button(label, x, y, w, onClick, opts)
  opts = opts or {}
  local b = take("btn", function() return ns.art.button(body, 80, 22) end)
  b:SetSize(w, opts.h or 22)
  b:SetPoint("TOPLEFT", body, "TOPLEFT", x, -y)
  b:SetLabel(label)
  b.codexLabel = opts.label or label
  b.tipTitle, b.tipText = opts.tip, opts.tipText
  b:SetEnabled(opts.enabled ~= false)
  if b.SetLook then b:SetLook(opts.lit and true or false) end
  b:SetScript("OnClick", function() onClick(); P.refresh() end)
  return b
end

-- A row of choices; returns the height used.
local function segments(x, y, w, labels, lit, onPick, prefix)
  local n = #labels
  local bw = math.floor((w - (n - 1) * 4) / n)
  for i, label in ipairs(labels) do
    local b = take("seg", function() return ns.art.segment(body) end)
    b:SetSize(bw, 22)
    b:SetPoint("TOPLEFT", body, "TOPLEFT", x + (i - 1) * (bw + 4), -y)
    b:SetLabel(label)
    b.codexLabel = (prefix or "") .. label
    b.codexOn = i == lit or nil
    b.tipTitle, b.tipText = nil, nil
    b:SetEnabled(true)
    b:SetLook(i == lit)
    b:SetScript("OnClick", function() onPick(i); P.refresh() end)
  end
  return 22
end

local function check(label, x, y, on, onClick, tip)
  local cb = take("check", function() return ns.art.check(body) end)
  cb:SetPoint("TOPLEFT", body, "TOPLEFT", x, -y)
  cb:SetLabel(label)
  cb.codexLabel = label
  cb.tipTitle, cb.tipText = label, tip
  cb:SetLook(on)
  cb:SetScript("OnClick", function() onClick(); P.refresh() end)
  return 26, cb
end

-- A bar: the share pct of w filled.
local function bar(x, y, w, h, pct, color)
  if h >= 4 and ns.art.kit() then
    if h < 7 then y, h = y - math.floor((7 - h) / 2), 7 end
    P.slice("track", x, y, w, h, nil, "BORDER", 1)
    if pct > 0 then P.slice("fill", x, y, math.max(h, w * math.min(1, pct)), h, color or ns.C.accent, "BORDER", 2) end
    return
  end
  rect(x, y, w, h, { 0, 0, 0, 0.5 })
  if pct > 0 then rect(x, y, math.max(1, math.floor(w * math.min(1, pct))), h, color or ns.C.accent, "BORDER") end
end

-- A line from x1, y1 to x2, y2 (y grows down): the client's Line where it has one, else dots.
local function seg(x1, y1, x2, y2, color, thick)
  local r, g, b, a = color[1], color[2], color[3], color[4] or 1
  if has(body, "CreateLine") then
    local l = take("line", function() return body:CreateLine(nil, "ARTWORK") end)
    l:SetStartPoint("TOPLEFT", body, x1, -y1)
    l:SetEndPoint("TOPLEFT", body, x2, -y2)
    l:SetThickness(thick or 2)
    l:SetColorTexture(r, g, b, a)
    return
  end
  local dx, dy = x2 - x1, y2 - y1
  local steps = math.max(1, math.floor(math.sqrt(dx * dx + dy * dy) / 2))
  for i = 0, steps do
    rect(math.floor(x1 + dx * i / steps), math.floor(y1 + dy * i / steps), thick or 2, thick or 2, { r, g, b, a }, "ARTWORK")
  end
end

-- An invisible button over x, y, w, h: a tooltip, and a click when onClick is given.
local function hit(x, y, w, h, title, tipText, onClick, label)
  local b = take("hit", function()
    local f = CreateFrame("Button", nil, body)
    f:SetScript("OnEnter", ns.art.showTip)
    f:SetScript("OnLeave", ns.art.hideTip)
    return f
  end)
  b:SetPoint("TOPLEFT", body, "TOPLEFT", x, -y)
  b:SetSize(math.max(1, w), math.max(1, h))
  b:SetFrameLevel(body:GetFrameLevel() + 3)
  b.tipTitle, b.tipText, b.codexLabel, b.tipRows = title, tipText, label, nil
  b:SetScript("OnClick", onClick and function()
    onClick(); P.refresh()
    -- a filter choice changes which live deals the snipe pop-up may offer
    local trade = T()
    if trade and trade.refreshPopup then trade.refreshPopup() end
  end or nil)
  return b
end

-- An item's own tooltip on hover (bag slot, else item ID; the Codex's price lines join it through
-- the tooltip hooks), then tipText under a blank line; a click when onClick is given.
local function itemTipEnter(self)
  if not GameTooltip then return end
  GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
  local shown = false
  if self.bag and self.slot and GameTooltip.SetBagItem then
    shown = pcall(GameTooltip.SetBagItem, GameTooltip, self.bag, self.slot)
  end
  if self.link and GameTooltip.SetHyperlink then shown = pcall(GameTooltip.SetHyperlink, GameTooltip, self.link) end
  if not shown and self.itemID and GameTooltip.SetItemByID then
    shown = pcall(GameTooltip.SetItemByID, GameTooltip, self.itemID)
  end
  if not shown then GameTooltip:SetText(self.tipTitle or "", 1, 0.82, 0) end
  if self.tipText and self.tipText ~= "" then
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine(self.tipText, 0.62, 0.9, 1, true)
  end
  GameTooltip:Show()
end
local function itemHit(x, y, w, h, row, tipText, onClick, label)
  local b = take("itemhit", function()
    local f = CreateFrame("Button", nil, body)
    f:SetScript("OnEnter", itemTipEnter)
    f:SetScript("OnLeave", ns.art.hideTip)
    return f
  end)
  b:SetPoint("TOPLEFT", body, "TOPLEFT", x, -y)
  b:SetSize(math.max(1, w), math.max(1, h))
  b:SetFrameLevel(body:GetFrameLevel() + 3)
  b.itemID, b.bag, b.slot, b.link = row.id, row.bag, row.slot, row.itemKey
  b.tipTitle, b.tipText, b.codexLabel = row.name, tipText, label
  b:SetScript("OnClick", onClick and function() onClick(); P.refresh() end or nil)
  return b
end

-- A tag: text on a faint plate of its colour, w wide (centred).
local function pill(s, x, y, w, color)
  local c = color or ns.C.accent
  if P.slice("pill", x, y, w, 16, { c[1], c[2], c[3], 0.8 }, "BORDER", 1) then
    text(s, x + 3, y + 2, w - 6, "dim", c, "CENTER")
    return
  end
  rect(x, y, w, 16, { c[1], c[2], c[3], 0.16 }, "BORDER")
  rect(x, y, 2, 16, { c[1], c[2], c[3], 0.9 }, "ARTWORK")
  text(s, x + 3, y + 2, w - 4, "dim", c, "CENTER")
end

-- Graphical console surface with gradient wash, top accent rule, inner bevel and subtle ornament.
local function surfaceDeck(x, y, w, h, accent, withOrnament)
  local ac = accent or ns.C.accent
  if P.slice("deck", x, y, w, h, nil, "BACKGROUND", -4) then
    -- smoked glass let into the desk, a glow of the board's colour from its top edge
    if ac ~= ns.C.gold then
      local wash = take("wash", function() return body:CreateTexture(nil, "BORDER", nil, -4) end)
      wash:SetPoint("TOPLEFT", body, "TOPLEFT", x + 3, -(y + 3))
      wash:SetSize(math.max(1, w - 6), math.max(1, math.min(h - 6, 40)))
      ns.fade(wash, "VERTICAL", ac[1], ac[2], ac[3], 0.0, 0.16)
    end
    return
  end
  rect(x, y, w, h, { 0.04, 0.06, 0.09, 0.95 })
  local wash = take("wash", function() return body:CreateTexture(nil, "BORDER") end)
  wash:SetPoint("TOPLEFT", body, "TOPLEFT", x + 1, -(y + 1))
  wash:SetSize(math.max(1, w - 2), math.min(h - 2, 36))
  ns.fade(wash, "VERTICAL", ac[1], ac[2], ac[3], 0.0, 0.12)
  if withOrnament and ns.art.hasFile(ORNAMENT) then
    local orn = take("orn", function() return body:CreateTexture(nil, "BORDER") end)
    if orn:SetTexture(ORNAMENT) ~= false then
      orn:SetPoint("TOPRIGHT", body, "TOPRIGHT", -(body:GetWidth() > 0 and (body:GetWidth() - x - w + 2) or 18), -(y + 2))
      orn:ClearAllPoints()
      orn:SetPoint("TOPLEFT", body, "TOPLEFT", x + w - math.min(w - 4, 180), -(y + 2))
      orn:SetSize(math.min(w - 4, 178), math.min(h - 4, 28))
      orn:SetVertexColor(ac[1], ac[2], ac[3], 0.11)
    else
      orn:Hide()
    end
  end
  local e = { ac[1], ac[2], ac[3], 0.45 }
  rect(x, y, w, 2, { ac[1], ac[2], ac[3], 0.78 }, "ARTWORK")
  rect(x, y + h - 1, w, 1, e, "BORDER")
  rect(x, y, 1, h, e, "BORDER")
  rect(x + w - 1, y, 1, h, e, "BORDER")
  rect(x + 1, y + 2, w - 2, 1, { 1, 1, 1, 0.06 }, "ARTWORK")
end

-- Quality-rimmed icon slot for professional item presentation.
local function framedIcon(id, path, x, y, size)
  local q = id and tonumber((select(3, ns.itemInfo(id))))
  local ring = (q and QUAL_RING[q]) or { ns.C.gold[1], ns.C.gold[2], ns.C.gold[3], 0.55 }
  if ns.art.kit() then
    rect(x, y, size, size, { 0.02, 0.03, 0.05, 0.96 }, "BORDER")
    P.slice("icon", x, y, size, size, q and q ~= 1 and QUAL_RING[q] or nil, "OVERLAY", -1, size < 26 and 0.6 or 0.9)
    return icon(path, x, y, size)
  end
  rect(x - 2, y - 2, size + 4, size + 4, { 0.02, 0.03, 0.05, 0.96 }, "BORDER")
  rect(x - 2, y - 2, size + 4, 1, ring, "ARTWORK")
  rect(x - 2, y + size + 1, size + 4, 1, ring, "ARTWORK")
  rect(x - 2, y - 2, 1, size + 4, ring, "ARTWORK")
  rect(x + size + 1, y - 2, 1, size + 4, ring, "ARTWORK")
  return icon(path, x, y, size)
end

-- Sleek beveled custom button ("emerald", "gold", "radar", "pill", "ghost", "danger") so sniper
-- controls look like a dedicated trading terminal rather than generic red UI buttons.
local PRO_STYLES = {
  emerald = { key = { 0.34, 0.86, 0.50 }, bright = true, bg = { 0.05, 0.24, 0.14, 0.96 }, sheen = { 0.22, 0.90, 0.48, 0.22 }, edge = { 0.28, 0.88, 0.45, 0.95 }, fg = { 0.94, 1.0, 0.96 }, bar = { 0.35, 0.98, 0.52, 1 } },
  gold    = { key = { 0.95, 0.76, 0.40 }, bg = { 0.14, 0.11, 0.05, 0.95 }, sheen = { 1.00, 0.82, 0.22, 0.18 }, edge = { 0.92, 0.76, 0.22, 0.85 }, fg = { 1.0, 0.86, 0.26 }, bar = { 1.0, 0.82, 0.18, 0.95 } },
  radar   = { key = { 0.36, 0.78, 0.92 }, bg = { 0.05, 0.16, 0.22, 0.96 }, sheen = { 0.28, 0.82, 0.95, 0.18 }, edge = { 0.32, 0.78, 0.90, 0.85 }, fg = { 0.92, 0.98, 1.0 }, bar = { 0.35, 0.85, 0.95, 0.95 } },
  radarOn = { key = { 0.36, 0.95, 0.56 }, bright = true, bg = { 0.05, 0.26, 0.16, 0.97 }, sheen = { 0.28, 0.95, 0.52, 0.26 }, edge = { 0.32, 0.95, 0.50, 1.00 }, fg = { 0.95, 1.0, 0.96 }, bar = { 0.35, 1.0, 0.55, 1 } },
  pillOn  = { key = { 0.42, 0.80, 0.90 }, bg = { 0.10, 0.22, 0.29, 0.96 }, sheen = { 0.35, 0.82, 0.95, 0.20 }, edge = { 0.96, 0.80, 0.24, 0.90 }, fg = { 1.0, 0.95, 0.80 }, bottom = { 0.98, 0.80, 0.46, 1 } },
  pill    = { key = { 0.42, 0.50, 0.58 }, bg = { 0.04, 0.06, 0.09, 0.90 }, sheen = { 0.40, 0.55, 0.70, 0.06 }, edge = { 0.24, 0.33, 0.42, 0.52 }, fg = { 0.76, 0.82, 0.88 } },
  ghost   = { key = { 0.50, 0.58, 0.66 }, bg = { 0.06, 0.08, 0.11, 0.92 }, sheen = { 0.55, 0.65, 0.78, 0.07 }, edge = { 0.28, 0.36, 0.45, 0.58 }, fg = { 0.86, 0.90, 0.94 } },
  danger  = { key = { 0.95, 0.42, 0.36 }, bg = { 0.22, 0.06, 0.06, 0.94 }, sheen = { 1.00, 0.35, 0.30, 0.16 }, edge = { 0.92, 0.36, 0.32, 0.85 }, fg = { 1.0, 0.86, 0.84 } },
}

local function proBtn(label, x, y, w, h, style, onClick, opts)
  opts = opts or {}
  local b = take("pbtn", function()
    local f = CreateFrame("Button", nil, body)
    f.bg = f:CreateTexture(nil, "BACKGROUND")
    f.bg:SetAllPoints()
    f.sheen = f:CreateTexture(nil, "BORDER")
    f.sheen:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -1)
    f.sheen:SetPoint("TOPRIGHT", f, "TOPRIGHT", -1, -1)
    f.bevel = f:CreateTexture(nil, "ARTWORK")
    f.bevel:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -1)
    f.bevel:SetPoint("TOPRIGHT", f, "TOPRIGHT", -1, -1)
    f.bevel:SetHeight(1)
    f.eT = f:CreateTexture(nil, "BORDER"); f.eT:SetPoint("TOPLEFT"); f.eT:SetPoint("TOPRIGHT"); f.eT:SetHeight(1)
    f.eB = f:CreateTexture(nil, "BORDER"); f.eB:SetPoint("BOTTOMLEFT"); f.eB:SetPoint("BOTTOMRIGHT"); f.eB:SetHeight(1)
    f.eL = f:CreateTexture(nil, "BORDER"); f.eL:SetPoint("TOPLEFT"); f.eL:SetPoint("BOTTOMLEFT"); f.eL:SetWidth(1)
    f.eR = f:CreateTexture(nil, "BORDER"); f.eR:SetPoint("TOPRIGHT"); f.eR:SetPoint("BOTTOMRIGHT"); f.eR:SetWidth(1)
    f.accent = f:CreateTexture(nil, "OVERLAY")
    f.skin = ns.art.newSlice(f, "BORDER", 2)
    f.hl = f:CreateTexture(nil, "HIGHLIGHT")
    f.hl:SetAllPoints()
    f.hl:SetColorTexture(1, 1, 1, 0.09)
    f.fs = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    f.fs:SetPoint("LEFT", f, "LEFT", 4, 0)
    f.fs:SetPoint("RIGHT", f, "RIGHT", -4, 0)
    f.fs:SetJustifyH("CENTER")
    f.fs:SetWordWrap(false)
    f.label = f.fs
    function f:SetLabel(t) self._text = t; self.fs:SetText(t or "") end
    function f:GetText() return self._text or self.fs:GetText() end
    f:SetScript("OnEnter", ns.art.showTip)
    f:SetScript("OnLeave", ns.art.hideTip)
    return f
  end)
  h = h or 22
  b:SetSize(w, h)
  b:SetPoint("TOPLEFT", body, "TOPLEFT", x, -y)
  b:SetFrameLevel(body:GetFrameLevel() + 4)
  local key = style or "ghost"
  if key == "pill" and opts.lit then key = "pillOn"
  elseif key == "radar" and opts.lit then key = "radarOn" end
  local st = PRO_STYLES[key] or PRO_STYLES.ghost
  local enabled = opts.enabled ~= false
  b:SetEnabled(enabled)
  local alpha = enabled and 1 or 0.42
  b.bg:SetColorTexture(st.bg[1], st.bg[2], st.bg[3], st.bg[4] * alpha)
  b.sheen:SetHeight(math.max(4, math.floor(h * 0.55)))
  ns.fade(b.sheen, "VERTICAL", st.sheen[1], st.sheen[2], st.sheen[3], 0.0, st.sheen[4] * alpha)
  b.bevel:SetColorTexture(1, 1, 1, 0.09 * alpha)
  for _, ed in ipairs({ b.eT, b.eB, b.eL, b.eR }) do
    ed:SetColorTexture(st.edge[1], st.edge[2], st.edge[3], st.edge[4] * alpha)
  end
  b.accent:ClearAllPoints()
  if st.bar and enabled then
    b.accent:SetPoint("TOPLEFT", b, "TOPLEFT", 1, -1)
    b.accent:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 1, 1)
    b.accent:SetWidth(2)
    b.accent:SetColorTexture(st.bar[1], st.bar[2], st.bar[3], st.bar[4])
    b.accent:Show()
  elseif st.bottom and enabled then
    b.accent:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 2, 1)
    b.accent:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -2, 1)
    b.accent:SetHeight(2)
    b.accent:SetColorTexture(st.bottom[1], st.bottom[2], st.bottom[3], st.bottom[4])
    b.accent:Show()
  else
    b.accent:Hide()
  end
  -- the console's bevelled key in the button's colour, over the flat plate's place
  local kit = ns.art.kit() and true or false
  for _, t in ipairs({ b.bg, b.sheen, b.bevel, b.eT, b.eB, b.eL, b.eR }) do t:SetShown(not kit) end
  b.skin:SetShown(kit)
  if kit then
    b.skin:SetPiece((st.bright or opts.lit) and "plateOn" or "plate")
    if not b.skinFit then b.skin:Fit(b); b.skinFit = true end
    local e = st.key or st.edge
    b.skin:SetColor({ e[1], e[2], e[3], enabled and 1 or 0.45 })
    b.accent:SetShown(st.bottom ~= nil and enabled)
    if st.bottom then b.accent:SetHeight(2); b.accent:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 6, 3); b.accent:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -6, 3) end
  end
  b:SetLabel(label)
  b.fs:SetTextColor(st.fg[1], st.fg[2], st.fg[3], alpha)
  b.codexLabel = opts.label or label
  b.codexOn = opts.lit and true or nil
  b.tipTitle, b.tipText, b.tipRows = opts.tip, opts.tipText, opts.tipRows
  b:SetScript("OnClick", onClick and function()
    onClick(); P.refresh()
    -- a filter choice changes which live deals the snipe pop-up may offer
    local trade = T()
    if trade and trade.refreshPopup then trade.refreshPopup() end
  end or nil)
  return b
end

local function proPills(x, y, w, h, labels, lit, onPick, prefix, tips, enabled)
  local n = #labels
  local gap = 3
  local bw = math.floor((w - (n - 1) * gap) / n)
  for i, label in ipairs(labels) do
    local w2 = i == n and (w - (n - 1) * (bw + gap)) or bw
    proBtn(label, x + (i - 1) * (bw + gap), y, w2, h or 20, "pill", function() onPick(i) end,
      { label = (prefix or "") .. label, lit = i == lit, enabled = enabled, tip = tips and tips[i] and label or nil, tipText = tips and tips[i] or nil })
  end
  return h or 20
end

-- The other pages share the Deals and Quick Sell look: cards are console decks with a gold
-- heading rule, buttons are proBtn plates (gold, or opts.style), choice rows are pills.
card = function(x, y, w, h, title, right, accent)
  surfaceDeck(x, y, w, h, accent or ns.C.gold, false)
  if title then
    if ns.art.kit() then P.piece("gem", x + 8, y + 10, 11, accent or ns.C.gold)
    else rect(x + 10, y + 9, 3, 14, accent or ns.C.gold, "ARTWORK") end
    text(title, x + (ns.art.kit() and 23 or 18), y + 9, w - 34, "head", ns.C.gold)
    if right then text(right, x + 12, y + 11, w - 24, "dim", ns.C.dim, "RIGHT") end
    rect(x + 10, y + 28, w - 20, 1, { ns.C.gold[1], ns.C.gold[2], ns.C.gold[3], 0.22 }, "ARTWORK")
  end
end
button = function(label, x, y, w, onClick, opts)
  opts = opts or {}
  return proBtn(label, x, y, w, opts.h or 22, opts.style or (opts.lit and "pill" or "gold"), onClick,
    { label = opts.label or label, enabled = opts.enabled, lit = opts.lit, tip = opts.tip, tipText = opts.tipText })
end
segments = function(x, y, w, labels, lit, onPick, prefix)
  return proPills(x, y, w, 22, labels, lit, onPick, prefix)
end

-- A figure tile: a dark plate with a coloured edge, a small label, the value and a line under it.
local function statTile(x, y, w, h, label, value, sub, color, tip, onClick)
  local col = color or ns.C.light
  P.cell(x, y, w, h)
  if not ns.art.kit() then
    rect(x, y, 2, h, col, "ARTWORK")
    rect(x, y, w, 1, { col[1], col[2], col[3], 0.35 }, "ARTWORK")
  end
  -- three lines need 46 px: a tile a little shorter closes them up
  local tight = sub and h >= 40 and h < 46
  text(label, x + 8, y + (tight and 2 or 4), w - 12, "dim", ns.C.dim)
  local _, vf = text(value, x + 8, y + (tight and 14 or 17), w - 12, "body", col)
  if sub then
    if h < 40 then
      -- a short tile: the note after the figure, only where it fits beside it (else in the tooltip)
      local function width(f)
        if not f then return 0 end
        local m = f.GetUnboundedStringWidth or f.GetStringWidth
        return tonumber(m and m(f)) or 0
      end
      local vw = math.ceil(width(vf))
      local room = w - 12 - vw - 8
      local _, sf = text(sub, x + 8 + vw + 8, y + 19, math.max(1, room), "dim", ns.C.dim)
      local sw = width(sf)
      if sw > room then
        sf:SetText("")
        tip = tip and (tip .. " (" .. Q.plain(sub) .. ")") or nil
      end
    else text(sub, x + 8, y + h - (tight and 14 or 15), w - 12, "dim", ns.C.dim) end
  end
  if tip or onClick then hit(x, y, w, h, label, tip, onClick, "Tile " .. label) end
end

-- A row of n figure tiles across w; tiles = { { label, value, sub, color, tip } }.
local function statStrip(x, y, w, h, tiles)
  local n = #tiles
  local tw = math.floor((w - (n - 1) * 6) / n)
  for i, t in ipairs(tiles) do
    local tx = x + (i - 1) * (tw + 6)
    statTile(tx, y, i == n and (x + w - tx) or tw, h, t[1], t[2], t[3], t[4], t[5], t[6])
  end
  return h
end

-- A line chart of points = { { v, label, sub } } (oldest first) in x, y, w, h.
-- opts: usual (a dashed line), mini (no labels, grid or hover), color, title (hover heading).
local function lineChart(points, x, y, w, h, opts)
  opts = opts or {}
  local n = #points
  if not opts.mini then P.cell(x, y, w, h) end
  if n < 2 then
    if not opts.mini then text(opts.empty or (n == 1 and "One reading so far: scan again later to draw a line." or "No prices recorded yet."),
      x + 8, y + h / 2 - 6, w - 16, "dim", ns.C.dim, "CENTER") end
    return
  end
  local lo, hi = math.huge, 0
  for _, pt in ipairs(points) do lo, hi = math.min(lo, pt.v), math.max(hi, pt.v) end
  if opts.usual then lo, hi = math.min(lo, opts.usual), math.max(hi, opts.usual) end
  if hi == lo then hi, lo = hi + math.max(1, hi * 0.05), math.max(0, lo - math.max(1, lo * 0.05)) end
  local padL, padR, padT, padB = 4, opts.mini and 4 or 66, opts.mini and 2 or 10, opts.mini and 2 or 18
  local cw, chh = w - padL - padR, h - padT - padB
  local function px(i) return x + padL + math.floor(cw * (i - 1) / (n - 1) + 0.5) end
  local function py(v) return y + padT + math.floor(chh * (hi - v) / (hi - lo) + 0.5) end
  local up = points[n].v >= points[1].v
  local color = opts.color or (up and GREEN or RED)
  if not opts.mini then
    -- grid and price labels
    for k = 0, 3 do
      local gy = y + padT + math.floor(chh * k / 3 + 0.5)
      rect(x + padL, gy, cw, 1, { 1, 1, 1, 0.06 }, "BORDER")
      text(ns.money(math.floor(hi - (hi - lo) * k / 3 + 0.5)), x + w - padR + 6, gy - 6, padR - 8, "dim", ns.C.dim)
    end
    -- the area under the line
    -- (columns that follow the line, brighter under it and gone at the foot)
    local base, step = y + padT + chh, math.max(3, math.ceil(cw / 110))
    for dx = 0, cw - 1, step do
      local at = (dx + step / 2) / cw * (n - 1) + 1
      local i = math.max(1, math.min(n - 1, math.floor(at)))
      local top = py(points[i].v + (points[i + 1].v - points[i].v) * math.min(1, at - i))
      local t = take("area", function() return body:CreateTexture(nil, "BORDER", nil, 1) end)
      t:SetPoint("TOPLEFT", body, "TOPLEFT", x + padL + dx, -top)
      t:SetSize(math.min(step, cw - dx), math.max(1, base - top))
      ns.fade(t, "VERTICAL", color[1], color[2], color[3], 0.02, 0.26)
    end
  end
  if opts.usual then
    local uy = py(opts.usual)
    for dx = 0, cw - 6, 10 do rect(x + padL + dx, uy, 6, 1, { 1, 0.82, 0, opts.mini and 0.35 or 0.55 }, "ARTWORK") end
    if not opts.mini then text("usual", x + padL + 4, uy - 12, 60, "dim", ns.C.gold) end
  end
  for i = 2, n do seg(px(i - 1), py(points[i - 1].v), px(i), py(points[i].v), color, opts.mini and 1.5 or 2) end
  if opts.mini then return end
  for i = 1, n do
    local last = i == n
    local sz = last and 6 or 4
    if last and ns.art.kit() then P.piece("gem", px(i) - 6, py(points[i].v) - 6, 12, ns.C.gold)
    else rect(px(i) - sz / 2, py(points[i].v) - sz / 2, sz, sz, last and ns.C.gold or color, "OVERLAY") end
    local slot = math.max(6, math.floor(cw / (n - 1)))
    hit(px(i) - slot / 2, y, slot, h, points[i].label, ns.money(points[i].v) .. (points[i].sub and ("\n" .. points[i].sub) or ""))
  end
  text(points[1].label or "", x + padL, y + h - 14, 120, "dim", ns.C.dim)
  text(points[n].label or "", x + w - padR - 124, y + h - 14, 120, "dim", ns.C.dim, "RIGHT")
end

-- An item's points for a chart: its days (two or more), else its readings since the first scan.
local function daysAgo(day)
  local d = math.floor(now() / 86400) - day
  return d <= 0 and "today" or (d == 1 and "yesterday" or (d .. " days ago"))
end
-- The chart's intervals, like a trading chart's: each point is the last price seen in that slice
-- of time (the newest slices, up to 30); 1d reads the daily history. Auto = days once there are
-- two, else every reading.
P.INTERVALS = { { "Auto" }, { "1m", 60 }, { "5m", 300 }, { "15m", 900 }, { "1h", 3600 }, { "12h", 43200 }, { "1d", 86400 } }
local function spanText(sec)
  if sec < 3600 then return math.floor(sec / 60 + 0.5) .. " min" end
  if sec < 86400 * 2 then return math.floor(sec / 3600 + 0.5) .. " h" end
  return math.floor(sec / 86400 + 0.5) .. " days"
end
local function chartPoints(id, interval)
  local hist, pts = A().history(id), {}
  if interval == 86400 or (not interval and #hist >= 2) then
    for _, d in ipairs(hist) do
      pts[#pts + 1] = { v = d.med or d.low, label = daysAgo(d.day),
        sub = d.low and d.med and d.low ~= d.med and ("lowest " .. ns.money(d.low)) or nil }
    end
    return pts, "days"
  end
  local ticks = A().ticks(id)
  -- the price on file now counts as the newest reading
  local it = A().store().items[id]
  local at, low = type(it) == "table" and tonumber(it.at), type(it) == "table" and tonumber(it.low)
  if at and low and (tonumber(it.n) or 0) > 0 and (#ticks == 0 or ticks[#ticks].t < at) then
    ticks[#ticks + 1] = { t = at, low = low, n = tonumber(it.n) or 0 }
  end
  if not interval then
    for _, t in ipairs(ticks) do
      pts[#pts + 1] = { v = t.low, label = A().age(t.t), sub = t.n and (ns.thousands(t.n) .. " listed") or nil }
    end
    return pts, "scans"
  end
  local nowB = math.floor(now() / interval)
  local byB = {}
  for _, t in ipairs(ticks) do
    local b = math.floor(t.t / interval)
    if nowB - b < 30 then byB[b] = t end -- the last reading in the slice is its price
  end
  for b = nowB - 29, nowB do
    local t = byB[b]
    if t then pts[#pts + 1] = { v = t.low, label = A().age(t.t), sub = t.n and (ns.thousands(t.n) .. " listed") or nil } end
  end
  return pts, "interval"
end

-- A wheel zone over a paged list: the mouse wheel over it scrolls that list (rows'
-- buttons don't take the wheel, so it reaches the zone under them). Outside every zone
-- the panel's own wheel scrolls the page's main list (the last one drawn with more rows than fit).
local function wheelZone(key, x, y, w, h, fit, total)
  local z = take("wheel", function()
    local f = CreateFrame("Frame", nil, body)
    f:EnableMouseWheel(true)
    f:SetScript("OnMouseWheel", function(self, delta)
      local k = self.codexKey
      if not k then return end
      local most = math.max(0, (self.codexTotal or 0) - (self.codexFit or 1))
      offsets[k] = math.max(0, math.min(most, (offsets[k] or 0) - delta * 3))
      P.refresh()
    end)
    return f
  end)
  z:SetPoint("TOPLEFT", body, "TOPLEFT", x, -y)
  z:SetSize(math.max(1, w), math.max(1, h))
  z:SetFrameLevel(body:GetFrameLevel() + 1)
  z.codexKey, z.codexFit, z.codexTotal = key, fit, total
  return z
end

-- A paged list: rows from offsets[key], as many as fit in height; returns the height used.
local function list(key, rows, x, y, w, rowH, height, draw)
  local fit = math.max(1, math.floor((height - 26) / rowH))
  if #rows <= math.floor(height / rowH) then fit = #rows end
  local first = math.max(0, math.min(offsets[key] or 0, math.max(0, #rows - fit)))
  offsets[key] = first
  for i = 1, fit do
    local r = rows[first + i]
    if not r then break end
    local ry = y + (i - 1) * rowH
    if i % 2 == 0 then rect(x, ry, w, rowH - 2, { 1, 1, 1, 0.03 }) end
    draw(r, x, ry, w, first + i)
  end
  local used = math.min(#rows, fit) * rowH
  if #rows > fit then
    wheelKey = key
    wheelZone(key, x, y, w, used + 26, fit, #rows)
    local py = y + fit * rowH + 2
    button("<", x, py, 26, function() offsets[key] = math.max(0, first - fit) end,
      { label = "Previous " .. key, enabled = first > 0 })
    button(">", x + 30, py, 26, function() offsets[key] = first + fit end,
      { label = "Next " .. key, enabled = first + fit < #rows })
    text((first + 1) .. "-" .. math.min(#rows, first + fit) .. " of " .. #rows .. "  (mouse wheel scrolls)", x + 64, py + 4, w - 64, "dim", ns.C.dim)
    used = used + 26
  end
  return used
end

local function wheel(delta)
  if not wheelKey then return end
  offsets[wheelKey] = math.max(0, (offsets[wheelKey] or 0) - delta * 3)
  P.refresh()
end

local drawTicker

local function makePanel()
  panel = CreateFrame("Frame", "LevelingCodexAHPanel", UIParent)
  follow(panel)
  panel:SetPoint("TOPLEFT", root, "TOPLEFT", 4, -24)
  panel:SetPoint("BOTTOMRIGHT", root, "BOTTOMRIGHT", -4, 26)
  panel:SetFrameLevel((tonumber((try(root.GetFrameLevel, root))) or 1) + 100)
  panel:EnableMouse(true)
  panel:EnableMouseWheel(true)
  panel:SetScript("OnMouseWheel", function(_, delta) wheel(delta) end)
  panel.base = panel:CreateTexture(nil, "BACKGROUND")
  panel.base:SetAllPoints()
  panel.base:SetDrawLayer("BACKGROUND", -8)
  panel.base:SetColorTexture(0, 0, 0, 0.97)
  body = CreateFrame("Frame", nil, panel)
  body:SetAllPoints()
  body.tint = body:CreateTexture(nil, "BACKGROUND")
  body.tint:SetAllPoints()
  -- the ticker: a market strip across the whole panel (edge to edge), the biggest moves scrolling
  -- past as icon, name, price, arrow and change; hovering it stops it, a click charts the item.
  -- Clipped where the client can clip a frame, else it stands still and shows what fits.
  ticker = CreateFrame("Frame", nil, body)
  ticker:SetHeight(24)
  ticker:SetFrameLevel(body:GetFrameLevel() + 2)
  ticker.base = ticker:CreateTexture(nil, "BACKGROUND")
  ticker.base:SetAllPoints()
  ticker.base:SetColorTexture(0.02, 0.02, 0.03, 0.92)
  ticker.lineT = ticker:CreateTexture(nil, "BORDER")
  ticker.lineT:SetPoint("TOPLEFT", ticker, "TOPLEFT", 0, 0)
  ticker.lineT:SetPoint("TOPRIGHT", ticker, "TOPRIGHT", 0, 0)
  ticker.lineT:SetHeight(1)
  ticker.lineB = ticker:CreateTexture(nil, "BORDER")
  ticker.lineB:SetPoint("BOTTOMLEFT", ticker, "BOTTOMLEFT", 0, 0)
  ticker.lineB:SetPoint("BOTTOMRIGHT", ticker, "BOTTOMRIGHT", 0, 0)
  ticker.lineB:SetHeight(1)
  ticker.plate = ticker:CreateTexture(nil, "BORDER")
  ticker.plate:SetPoint("TOPLEFT", ticker, "TOPLEFT", 0, -1)
  ticker.plate:SetPoint("BOTTOMLEFT", ticker, "BOTTOMLEFT", 0, 1)
  ticker.plate:SetWidth(84)
  ticker.plateEdge = ticker:CreateTexture(nil, "ARTWORK")
  ticker.plateEdge:SetPoint("TOPLEFT", ticker, "TOPLEFT", 84, -1)
  ticker.plateEdge:SetPoint("BOTTOMLEFT", ticker, "BOTTOMLEFT", 84, 1)
  ticker.plateEdge:SetWidth(2)
  ticker.dot = ticker:CreateTexture(nil, "OVERLAY")
  ticker.dot:SetSize(7, 7)
  ticker.dot:SetPoint("LEFT", ticker, "LEFT", 9, 0)
  ticker.label = ticker:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  ticker.label:SetPoint("LEFT", ticker, "LEFT", 21, 0)
  ticker.label:SetText("MARKET")
  ticker.strip = CreateFrame("Frame", nil, ticker)
  ticker.strip:SetPoint("TOPLEFT", ticker, "TOPLEFT", 90, -1)
  ticker.strip:SetPoint("BOTTOMRIGHT", ticker, "BOTTOMRIGHT", -2, 1)
  if has(ticker.strip, "SetClipsChildren") and pcall(ticker.strip.SetClipsChildren, ticker.strip, true) then ticker.clips = true end
  -- the items slide out from under a shadow at each end instead of being cut
  if ns.art.kit() then
    local over = CreateFrame("Frame", nil, ticker)
    over:SetAllPoints(ticker.strip)
    over:SetFrameLevel((ticker.strip:GetFrameLevel() or 1) + 4)
    if over.EnableMouse then over:EnableMouse(false) end
    for i, side in ipairs({ "LEFT", "RIGHT" }) do
      local t = over:CreateTexture(nil, "OVERLAY")
      t:SetPoint("TOP" .. side); t:SetPoint("BOTTOM" .. side); t:SetWidth(26)
      ns.fade(t, "HORIZONTAL", 0.01, 0.02, 0.03, i == 1 and 0.95 or 0, i == 1 and 0 or 0.95)
    end
  end
  ticker.empty = ticker.strip:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  ticker.empty:SetPoint("LEFT", ticker.strip, "LEFT", 6, 0)
  ticker.empty:SetWordWrap(false)
  ticker.tracks = {}
  for i = 1, 2 do
    local t = CreateFrame("Frame", nil, ticker.strip)
    t:SetHeight(22)
    t.items = {}
    ticker.tracks[i] = t
  end
  ticker.off = 0
  ticker:SetScript("OnUpdate", function(self, elapsed)
    local tnow = tonumber(GetTime and GetTime()) or 0
    -- the live dot breathes (drawn from the clock, never a looping animation)
    if self.live then
      self.dot:SetAlpha(0.45 + 0.55 * (0.5 + 0.5 * math.cos(tnow * 3)))
    else
      self.dot:SetAlpha(0.6)
    end
    local over = false
    if self.strip.IsMouseOver then
      local ok, r = pcall(self.strip.IsMouseOver, self.strip)
      over = ok and r and true or false
    end
    self.paused = over
    -- Real-time ticker update: whenever the sniper or searches file new prices, update the track in place
    if not over and self.lastW and tnow - (self.lastCheck or 0) >= 1.5 then
      self.lastCheck = tnow
      local sniperOn = A().sniper and A().sniper.on
      -- while the sniper runs prices change every second: redraw at most every 6 s (each redraw
      -- walks every priced item)
      local since = tnow - (self.lastRebuild or 0)
      if not A().scanning() and ((sniperOn and since >= 6)
        or (not sniperOn and (A().version or 0) ~= self.seenVersion)) then
        self.lastRebuild = tnow
        pcall(drawTicker, 40, self.lastW)
      end
    end
    if not self.wide or not self.clips or over then return end
    self.off = ((self.off or 0) + (tonumber(elapsed) or 0) * 34) % self.wide
    local a, b = self.tracks[1], self.tracks[2]
    a:ClearAllPoints(); a:SetPoint("LEFT", self.strip, "LEFT", -self.off, 0)
    b:ClearAllPoints(); b:SetPoint("LEFT", self.strip, "LEFT", self.wide - self.off, 0)
  end)
  panel:Hide()
end

----------------------------------------------------------------------------
-- Pieces the pages share
----------------------------------------------------------------------------


local function money(c) return ns.coins(c) end

-- How old the last scan (instant or paged) is, and its colour.
local function scanAge()
  local at = A().lastScanAt()
  if not at then return "never", RED end
  local s = now() - at
  return A().age(at), s < 3600 and GREEN or (s < 86400 and ns.C.gold or ORANGE)
end

-- The Scan all button: the instant scan when the server allows one, else the paged scan.
local function scanAllButton(label, x, y, w)
  local ok, how, why = A().canScanAll()
  local tipText = A().scanAllKind() == "paged"
    and "Reads the auction house page by page: smooth, no cooldown. Change it on the Scan tab (Scan all uses)."
    or how == "paged"
    and ("The instant scan is cooling down (" .. tostring(why or "") .. "). This reads the auction house page by page instead: no cooldown, a little slower.")
    or "Reads every listing at once. The server allows that once every 15 minutes; in between, Scan all reads page by page."
  if not label then label = ok and ((how == "paged" and A().scanAllKind() == "instant") and "Scan all (paged)" or "Scan all") or why end
  button(label, x, y, w, function() A().scanAll() end, { label = "Scan all", enabled = ok, tip = "Scan all", tipText = tipText })
end

local function itemIcon(id)
  return A().iconOf(id) or "INV_Misc_QuestionMark"
end

----------------------------------------------------------------------------
-- Overview
----------------------------------------------------------------------------

local pages = {}

local function signed(c)
  c = math.floor(tonumber(c) or 0)
  if c == 0 then return ns.money(0) end -- no "+0c" / "-0c"
  return (c < 0 and "-" or "+") .. ns.money(math.abs(c))
end
-- Money for a small tile: the two largest coins only ("2g 5s", "15s 3c"), so it fits.
local function shortMoney(c)
  c = math.floor(math.abs(tonumber(c) or 0))
  local g, sv, cp = math.floor(c / 10000), math.floor(c / 100) % 100, c % 100
  if g >= 100 then return ns.thousands(g) .. "g" end
  if g > 0 then return g .. "g" .. (sv > 0 and (" " .. sv .. "s") or "") end
  if sv > 0 then return sv .. "s" .. (cp > 0 and (" " .. cp .. "c") or "") end
  return cp .. "c"
end
local function shortSigned(c)
  c = math.floor(tonumber(c) or 0)
  if c == 0 then return shortMoney(0) end
  return (c < 0 and "-" or "+") .. shortMoney(c)
end

-- Opens the Market page with an item charted.
local function chartItem(id, mode)
  view.market = id
  if mode then view.marketMode = mode end
  P.open("market")
end

-- A mover's tooltip: now, usual, the change and its basis, supply, the signal, and live freshness.
local function moverTip(r)
  local lines = { "Now " .. ns.money(r.last) .. (r.usual and (", usual " .. ns.money(r.usual)) or "") }
  if r.live then lines[#lines + 1] = "LIVE SNIPE DEAL: verified buyout ready on Deals tab" end
  if r.at then lines[#lines + 1] = "Updated: " .. A().age(r.at) end
  if r.trend then lines[#lines + 1] = "Against earlier days: " .. M().pctText(r.trend) end
  if r.move then lines[#lines + 1] = "Since the reading " .. A().age(now() - (r.moveAge or 0)):gsub(" ago$", "") .. " before: " .. M().pctText(r.move) end
  lines[#lines + 1] = ns.thousands(r.n) .. " listed" .. (r.supply and (" (" .. M().pctText(r.supply) .. ")") or "")
  if r.sold then
    lines[#lines + 1] = "Sold a day (estimate): about " .. (r.sold >= 10 and ns.thousands(r.sold) or (string.format("%.1f", r.sold):gsub("%.0$", "")))
      .. ", " .. ns.money(math.floor(r.soldGold or 0)) .. (r.soldTrend and (", " .. M().pctText(r.soldTrend) .. " against earlier days") or "")
  end
  local sig = M().SIGNALS[r.signal]
  if sig then lines[#lines + 1] = sig[1] .. ": " .. sig[3] end
  lines[#lines + 1] = "Click to chart it."
  return table.concat(lines, "\n")
end

-- One mover: icon, name, a little line, the price and the change as a tag (22 px).
-- estimated sales a day (Auction.lua's A.volume): "12", "2.5"
local function volShort(v)
  if v >= 10 then return ns.thousands(v) end
  return (string.format("%.1f", v):gsub("%.0$", ""))
end
local VOL_TIP = "Listings that vanished between your price readings, per day: most were bought, though a cancelled"
  .. " or expired auction looks the same, so it's an estimate. It needs two readings in a day (Scan all, the sniper or a search)."

local function moverRow(r, x, y, w, opts)
  opts = opts or {}
  local sel = view.market == r.id and P.page() == "market"
  if sel then
    rect(x, y, w, 21, { ns.C.accent[1], ns.C.accent[2], ns.C.accent[3], 0.14 }, "BORDER")
    rect(x, y, 2, 21, ns.C.gold, "ARTWORK")
  end
  framedIcon(r.id, itemIcon(r.id), x + 5, y + 3, 15)
  local right = opts.compact and 56 or 196
  text(Q.plain(r.name), x + 24, y + 4, w - 24 - right, "small", sel and ns.C.gold or ns.C.light)
  if not opts.compact then
    lineChart((chartPoints(r.id)), x + w - 190, y + 3, 58, 15, { mini = true })
    if not opts.sold then text(ns.money(r.last), x + w - 126, y + 4, 70, "small", ns.C.light, "RIGHT") end
  end
  if opts.sold then
    -- top sellers: what a day's sales come to, and how many
    if not opts.compact then text(ns.money(math.floor(r.soldGold or 0)) .. "/day", x + w - 126, y + 4, 70, "small", ns.C.light, "RIGHT") end
    pill("~" .. volShort(r.sold or 0) .. "/d", x + w - 52, y + 3, 50, ns.C.gold)
  elseif opts.soldTrend then
    pill(M().pctText(r.soldTrend), x + w - 52, y + 3, 50, M().pctColor(r.soldTrend))
  elseif opts.tag then
    local sig = M().SIGNALS[r.signal] or M().SIGNALS.new
    pill(sig[1], x + w - 52, y + 3, 50, sig[2])
  else
    pill(M().pctText(r.change), x + w - 52, y + 3, 50, M().pctColor(r.change))
  end
  hit(x, y, w, 21, r.name, moverTip(r), function() chartItem(r.id) end, "Chart " .. r.name)
end

local KIND_TAGS = {
  buy = { "BOUGHT", { 0.35, 0.8, 0.85 } },
  post = { "POSTED", { 0.85, 0.85, 0.85 } },
  sold = { "SOLD", GREEN },
  vendor = { "VENDORED", MINT },
  clear = { "CLEARED", { 0.55, 0.58, 0.62 } },
  expired = { "EXPIRED", ORANGE },
  cancel = { "CANCELLED", RED },
}

function pages.overview(W, top, H)
  local lw = math.floor((W - 48) / 2)
  local lx, rx = 16, 16 + lw + 16
  local L = T().ledger()
  local rec = M().record()
  local deals = T().deals("vendor")
  local sells = T().sellable()
  local worth = 0
  for _, r in ipairs(sells) do if not r.sell.blocked and not r.kept then worth = worth + r.sell.price * r.count end end
  local haul = 0
  for i, d in ipairs(deals) do
    if i > 60 then break end
    haul = haul + (tonumber((T().potential(d))) or d.profit or 0)
  end
  -- the scoreboard: five figures across the page, each opening its page
  local gold = tonumber(try(GetMoney)) or 0
  local fund = ns.gold and ns.gold.fund and ns.gold.fund() or nil
  local NW = ns.auctionWorth
  local worthAll, worthDay
  if NW then
    NW.snapIfOld(10)
    worthAll = NW.all()
    worthDay = NW.change(1)
  end
  local closed = rec.wins + rec.losses
  local made = rec.made or rec.winAmount or 0
  local lost = rec.lossAmount or 0
  local y = top
  statStrip(16, y, W - 32, 46, {
    { "NET WORTH", worthAll and shortMoney(worthAll) or ns.money(gold), worthDay and (shortSigned(worthDay) .. " today") or ("gold " .. shortMoney(gold)),
      worthDay and (worthDay >= 0 and GREEN or RED) or ns.C.gold,
      "Gold " .. ns.money(gold) .. ", plus what your bags, bank, auctions and mail would fetch, for every character on this realm."
        .. (fund and fund.goal and (" Mount fund: " .. ns.money(fund.have or gold) .. " of " .. ns.money(fund.goal) .. ".") or "") .. " Click for Net worth.",
      function() view.marketMode = "worth"; P.open("market") end },
    { "THIS VISIT", L.posts .. " posted, " .. L.buys .. " bought",
      L.buys > 0 and ("spent " .. ns.money(L.spent) .. ", est. " .. signed(L.est or 0)) or ("deposits " .. ns.money(L.deposits)),
      (L.est or 0) > 0 and GREEN or ns.C.light,
      "Since you opened the auction house: posted " .. money(L.posted) .. " (" .. money(L.deposits) .. " deposits), bought " .. L.buys
        .. " for " .. money(L.spent) .. (L.buys > 0 and (", est. " .. signed(L.est or 0) .. " after resale") or "") .. "." },
    { "TO SELL", #sells > 0 and ns.money(worth) or "--", #sells .. (#sells == 1 and " item in your bags" or " items in your bags"), MINT,
      "Your sellable bag items at their Quick Sell prices. Click for Quick Sell.", function() P.open("selling") end },
    { "DEALS", #deals > 0 and (#deals .. (#deals == 1 and " deal" or " deals")) or "none yet", #deals > 0 and ("+" .. ns.money(haul) .. " potential") or "Scan all to find some",
      #deals > 0 and GREEN or ns.C.dim, "Items listed under what a vendor pays for them. Click for Deals (flips are there too).", function() P.open("deals") end },
    { "NET PROFIT", shortSigned(rec.net), closed > 0 and (rec.wins .. " - " .. rec.losses .. " (" .. rec.winRate .. "%)") or "no trade closed yet",
      rec.net >= 0 and GREEN or RED, "Gold actually made from what the Codex bought: made +" .. ns.money(made) .. ", lost -" .. ns.money(lost)
        .. ". Unsold buys and your own items sold here aren't counted. Click for your trades.",
      function() view.marketMode = "trades"; P.open("market") end },
  })
  y = y + 54
  local colTop = y
  -- market data
  local age, ageColor = scanAge()
  card(lx, y, lw, 96, "MARKET DATA", Q.plain(GetRealmName and GetRealmName() or ""))
  text(ns.thousands(A().count()) .. " items priced", lx + 14, y + 32, lw - 28, "small")
  local liveN, liveAt = 0, nil
  if A().liveStats then liveN, liveAt = A().liveStats() end
  local scanSummary = age .. ((liveN > 0 and liveAt) and ("  |  +" .. ns.thousands(liveN) .. " from searches (" .. A().age(liveAt) .. ")") or "")
  text("Last scan:", lx + 14, y + 49, 80, "small", ns.C.dim)
  text(scanSummary, lx + 90, y + 49, lw - 104, "small", (liveN > 0 and liveAt and now() - liveAt < 120) and GREEN or ageColor)
  scanAllButton(nil, lx + 14, y + 68, math.floor((lw - 36) / 2))
  button("Scan my bags", lx + 22 + math.floor((lw - 36) / 2), y + 68, math.floor((lw - 36) / 2), function()
    ns.sayAs("auction", "Searching " .. A().scanBags() .. " items from your bags.")
  end, { tip = "Scan my bags", tipText = "Searches each item you could sell whose price is older than 30 minutes." })
  -- your trades: the profit line and the last few trades
  y = y + 104
  local th = top + H - y
  card(lx, y, lw, th, "YOUR TRADES", rec.best and ("best " .. Q.plain(rec.best.name):sub(1, 18) .. " " .. signed(rec.best.profit)) or nil)
  button("See trades", lx + lw - 104, y + 30, 92, function() view.marketMode = "trades"; P.open("market") end, { label = "See trades" })
  local ty = y + 34
  if #T().notes().log == 0 then
    text("Your buys from Deals, posts from Quick Sell and what sells (here or at a vendor) show up here, with what you made or lost.",
      lx + 14, ty, lw - 130, "small", ns.C.dim, nil, true)
  else
    text("Made " .. signed(made), lx + 14, ty, lw - 130, "small", made > 0 and GREEN or ns.C.dim)
    text("Lost " .. signed(-lost) .. (#rec.holdings > 0 and ("  |  holding " .. signed(rec.unrealized)) or ""), lx + 14, ty + 14, lw - 130, "small",
      lost > 0 and ORANGE or ns.C.dim)
    ty = ty + 34
    local pts, run = {}, 0
    for i = #rec.flips, 1, -1 do
      run = run + rec.flips[i].profit
      pts[#pts + 1] = { v = run }
    end
    if #pts >= 2 then
      local base = 0
      for _, pt in ipairs(pts) do base = math.min(base, pt.v) end
      for _, pt in ipairs(pts) do pt.v = pt.v - base end
      lineChart(pts, lx + 14, ty, lw - 28, 26, { mini = true, color = run >= 0 and GREEN or RED })
      ty = ty + 32
    end
    local recent = M().recent(8)
    for _, e in ipairs(recent) do
      if ty + 18 > y + th - 4 then break end
      local tag = KIND_TAGS[e.k] or KIND_TAGS.post
      pill(tag[1], lx + 12, ty, 66, tag[2])
      text(Q.plain((e.qty or 1) .. " x " .. (e.name or "?")), lx + 84, ty + 1, lw - 84 - 80, "small")
      text(A().age(e.t), lx + lw - 86, ty + 1, 74, "dim", ns.C.dim, "RIGHT")
      ty = ty + 19
    end
  end
  -- money to make
  y = colTop
  card(rx, y, lw, 98, "MONEY TO MAKE")
  local oy = y + 34
  if #deals > 0 then
    text(#deals .. (#deals == 1 and " deal" or " deals") .. ": best +" .. ns.money(deals[1].profit) .. " each on " .. Q.plain(deals[1].name),
      rx + 14, oy, lw - 120, "small", GREEN)
  else
    text("No deals in your prices yet.", rx + 14, oy, lw - 120, "small", ns.C.dim)
  end
  button("Deals", rx + lw - 100, oy - 4, 86, function() P.open("deals") end, { label = "See deals", style = "emerald", h = 20 })
  oy = oy + 21
  if #sells > 0 then
    text(#sells .. (#sells == 1 and " item" or " items") .. " to sell, about " .. ns.money(worth), rx + 14, oy, lw - 120, "small")
  else
    text("Nothing priced to sell in your bags.", rx + 14, oy, lw - 120, "small", ns.C.dim)
  end
  button("Quick Sell", rx + lw - 100, oy - 4, 86, function() P.open("selling") end, { label = "See selling", h = 20 })
  oy = oy + 21
  local mine, under = T().mine.list, T().undercutCount()
  if #mine > 0 then
    text(#mine .. " of yours listed" .. (under > 0 and (", " .. under .. " undercut") or ""), rx + 14, oy, lw - 120, "small", under > 0 and RED or ns.C.light)
  else
    text("You have nothing listed.", rx + 14, oy, lw - 120, "small", ns.C.dim)
  end
  button("Undercuts", rx + lw - 100, oy - 4, 86, function() P.open("selling"); T().checkUndercuts() end,
    { label = "Check undercuts", enabled = #mine > 0, style = under > 0 and "danger" or nil, h = 20 })
  -- market movers
  y = y + 106
  card(rx, y, lw, 104, "MARKET MOVERS")
  button("Market", rx + lw - 100, y + 4, 86, function() view.marketMode = "movers"; P.open("market") end, { label = "See market", h = 20 })
  local half = math.floor((lw - 34) / 2)
  local ups, downs = M().gainers(3), M().losers(3)
  if #ups == 0 and #downs == 0 then
    text("Nothing moving yet: a price moves here once it has been scanned twice. Scan all, and again later.",
      rx + 14, y + 36, lw - 28, "small", ns.C.dim, nil, true)
  else
    text("UP", rx + 14, y + 32, half, "dim", GREEN)
    text("DOWN", rx + 20 + half, y + 32, half, "dim", RED)
    for i, r in ipairs(ups) do moverRow(r, rx + 10, y + 44 + (i - 1) * 19, half, { compact = true }) end
    for i, r in ipairs(downs) do moverRow(r, rx + 20 + half, y + 44 + (i - 1) * 19, half, { compact = true }) end
  end
  y = y + 112
  local needs = A().pricedNeeds()
  local gh = top + H - y
  card(rx, y, lw, gh, "FOR YOUR GUIDE")
  local gy = y + 34
  if #needs == 0 then
    text("Your guide needs nothing from the auction house right now.", rx + 14, gy, lw - 28, "small", ns.C.dim, nil, true)
  else
    local total, unknown = 0, 0
    for _, w in ipairs(needs) do
      local each = w.p and ((w.p.n > 0 and w.p.low) or w.p.usual)
      if each then total = total + each * w.need else unknown = unknown + 1 end
    end
    local room = gh - 30 - 50
    for _, w in ipairs(needs) do
      if gy + 26 > y + 30 + room then break end
      icon(w.id and itemIcon(w.id) or "INV_Misc_Bag_10", rx + 14, gy, 20)
      text(Q.plain(w.need .. " x " .. w.name), rx + 40, gy, lw - 54, "small")
      text(Q.plain(A().rowPrice(w)), rx + 40, gy + 12, lw - 54, "dim", ns.C.dim)
      gy = gy + 26
    end
    if total > 0 then
      text("About " .. ns.money(total) .. " in all" .. (unknown > 0 and (", " .. unknown .. " not priced yet") or ""), rx + 14, gy, lw - 28, "small", ns.C.gold)
      gy = gy + 16
    end
    local v1 = A().auctionator()
    if v1 and has(v1, "MultiSearch") then
      button("Search in Auctionator", rx + 14, gy, lw - 28, function()
        local names = {}
        for _, w in ipairs(needs) do names[#names + 1] = w.name end
        if A().searchAuctionator(names) then
          ns.sayAs("auction", "Searching Auctionator for " .. #names .. (#names == 1 and " item" or " items") .. " your guide needs.")
        end
      end)
    else
      button("Search them now", rx + 14, gy, lw - 28, function()
        ns.sayAs("auction", "Searching " .. A().scanNeeds() .. " items your guide needs.")
      end)
    end
  end
end

----------------------------------------------------------------------------
-- Market
----------------------------------------------------------------------------

local MARKET_VIEWS = { { "movers", "Movers" }, { "hot", "Hot and signals" }, { "sales", "Sales" }, { "trades", "Your trades" }, { "worth", "Net worth" } }

-- The chart card: the item, its signal, a line of its days (or readings), and its numbers.
local function chartCard(x, y, w, h, id)
  card(x, y, w, h, "PRICE CHART")
  if not id then
    text("Click an item on the left to chart it.", x + 14, y + 36, w - 28, "small", ns.C.dim, nil, true)
    return
  end
  local p = A().price(id)
  local r = M().row(id)
  icon(itemIcon(id), x + 14, y + 30, 28)
  local name = (p and p.name) or A().nameOf(id) or (r and r.name) or ("item " .. id)
  text(Q.plain(name), x + 50, y + 30, w - 150, "body", ns.C.gold)
  local sig = M().SIGNALS[r and r.signal or "new"]
  pill(sig[1], x + w - 92, y + 30, 78, sig[2])
  hit(x + w - 92, y + 30, 78, 16, sig[1], sig[3])
  local now1 = r and r.last or (p and p.low)
  text((now1 and ("Now " .. ns.money(now1)) or "None listed") .. (p and p.usual and ("  -  usual " .. ns.money(p.usual)) or "")
    .. (p and ("  -  " .. ns.thousands(p.n) .. " listed") or ""), x + 50, y + 46, w - 64, "dim", ns.C.dim)
  -- the interval, like a trading chart's
  local labels, lit, sec = {}, 1, nil
  for k, e in ipairs(P.INTERVALS) do labels[k] = e[1]; if e[2] == view.interval then lit = k end end
  sec = view.interval
  segments(x + 12, y + 64, w - 24, labels, lit, function(k) view.interval = P.INTERVALS[k][2] end, "Interval ")
  local pts, kind = chartPoints(id, sec)
  local ch = math.max(60, h - 94 - 120)
  local empty = sec and sec < 86400 and ("Fewer than two prices in the last " .. spanText(sec * 30)
    .. ": Search it now, again a little later, or pick a longer interval.") or nil
  lineChart(pts, x + 12, y + 94, w - 24, ch, { usual = p and p.days and p.days >= 2 and p.usual or nil, empty = empty })
  local sy = y + 94 + ch + 8
  local col = math.floor((w - 28) / 2)
  local i = 0
  local function stat(label, value, color)
    local cx = x + 14 + (i % 2) * col
    local cy = sy + math.floor(i / 2) * 16
    text(label, cx, cy, 86, "dim", ns.C.dim)
    text(value, cx + 86, cy, col - 90, "small", color or ns.C.light)
    i = i + 1
  end
  local lo, hi
  for _, pt in ipairs(pts) do lo, hi = math.min(lo or pt.v, pt.v), math.max(hi or pt.v, pt.v) end
  stat("Against days", r and r.trend and M().pctText(r.trend) or "needs 2 days", r and r.trend and M().pctColor(r.trend) or ns.C.dim)
  -- "Since last look" and "Listed" compare the last two readings (a search or a scan each);
  -- "Swings" is how far the daily prices spread, from two days of prices on
  stat("Since last look", r and r.move and M().pctText(r.move) or "needs 2 looks", r and r.move and M().pctColor(r.move) or ns.C.dim)
  local listed = r and r.wasN and ((r.wasN .. " -> " .. (r.n or 0)) .. (r.supply and r.supply ~= 0 and (" (" .. M().pctText(r.supply) .. ")") or ""))
    or (p and p.n and (p.n .. " now")) or "--"
  stat("Listed", listed, r and r.supply and (r.supply <= -10 and ORANGE or ns.C.light))
  stat("Swings", r and r.vol and (math.floor(r.vol * 100 + 0.5) .. "%") or "needs 2 days", r and r.vol and (r.vol >= 0.25 and ns.C.accent or ns.C.light) or ns.C.dim)
  stat(kind == "days" and "Range (days)" or (kind == "interval" and ("Range (" .. spanText(sec * 30) .. ")")) or "Range (scans)",
    lo and (ns.money(lo) .. " - " .. ns.money(hi)) or "--")
  local vendor = p and p.vendor
  stat("Vendor pays", vendor and vendor > 0 and ns.money(vendor) or "--")
  -- listings that vanished between your readings: likely sold (a cancel looks the same)
  local vol = A().volumeText(id)
  stat("Sold a day", vol and (vol:gsub(" sold a day", "") .. " (est.)") or "needs 2 looks", vol and ns.C.light or ns.C.dim)
  local by = sy + 4 * 16 + 4
  local bw = math.floor((w - 32) / 2)
  button("Search it now", x + 12, by, bw, function()
    if A().searchNow(name) then ns.sayAs("auction", "Searching " .. Q.plain(name) .. ".") end
  end, { label = "Search " .. name, enabled = A().isOpen(), tip = "Search it now", tipText = "A fresh price, added to its line." })
  local deal
  for _, d in ipairs(T().deals()) do if d.id == id then deal = d end end
  local mineHas = false
  for _, row in ipairs(T().sellable()) do if row.id == id then mineHas = true end end
  if deal then
    button("Deal: +" .. ns.money(deal.profit) .. " each", x + 20 + bw, by, bw, function() P.open("deals") end, { label = "See deal " .. name })
  elseif mineHas then
    button("Sell yours", x + 20 + bw, by, bw, function() P.open("selling") end, { label = "Sell " .. name })
  end
end

-- A card listing rows of movers, paged by key.
-- the Market page's mover lists page through the 100 biggest: a full list sorted every redraw
-- (thousands of rows twice a second) hitched the game while the sniper ran
local MOVER_CAP = 100
local function moverCard(key, title, sub, rows, x, y, w, h, opts)
  card(x, y, w, h, title, sub)
  if #rows == 0 then
    text(opts and opts.empty or "Nothing yet.", x + 14, y + 34, w - 28, "small", ns.C.dim, nil, true)
    P.scene("market", x, y + 62, w, h - 66)
    return
  end
  list(key, rows, x + 6, y + 30, w - 12, 22, h - 36, function(r, rx2, ry, rw) moverRow(r, rx2, ry, rw, opts) end)
end

local function tile(x, y, w, h, label, value, sub, color)
  local col = color or ns.C.accent
  P.cell(x, y, w, h)
  if not ns.art.kit() then
    rect(x, y, 2, h, col, "ARTWORK")
    rect(x, y, w, 1, { col[1], col[2], col[3], 0.35 }, "ARTWORK")
  end
  text(label, x + 10, y + 6, w - 16, "dim", ns.C.dim)
  text(value, x + 10, y + 20, w - 16, "title", color or ns.C.light)
  if sub then text(sub, x + 10, y + h - 15, w - 16, "dim", ns.C.dim) end
end


local function tradesView(W, y, bottom)
  local x, w = 16, W - 32
  -- the record from before it was kept per character: one character claims it
  local legacy = T().legacyRecord and T().legacyRecord()
  if legacy then
    local who = Q.plain(T().charKey())
    P.cell(x, y, w, 30)
    text("Your record is now kept per character. " .. legacy.trades .. (legacy.trades == 1 and " older trade isn't" or " older trades aren't")
      .. " tied to one: claim them on the character that made them.", x + 10, y + 8, w - 210, "small", ns.C.light)
    local armed = view.claimArmed and now() - view.claimArmed < 5
    button(armed and "Click again to claim" or ("Claim for " .. who), x + w - 190, y + 4, 182, function()
      if view.claimArmed and now() - view.claimArmed < 5 then
        view.claimArmed = nil
        if T().claimLegacy() then ns.sayAs("auction", "The earlier trade record now belongs to " .. who .. ".") end
      else
        view.claimArmed = now()
      end
    end, { label = "Claim record", tip = "Claim record",
      tipText = "Moves the trades, holdings and totals recorded before the record was per character onto " .. who .. " (two clicks). Claim them on the character that made them." })
    y = y + 38
  end
  local rec = M().record()
  local tw = math.floor((w - 24) / 4)
  local closed = rec.wins + rec.losses
  local made = rec.made or rec.winAmount or 0
  local lost = rec.lossAmount or 0
  tile(x, y, tw, 52, "NET PROFIT", signed(rec.net), (rec.pending or 0) > 0
    and (rec.pending .. (rec.pending == 1 and " sale waits" or " sales wait") .. " for its mail")
    or ("Made +" .. ns.money(made) .. " | Lost -" .. ns.money(lost)),
    rec.net >= 0 and GREEN or RED)
  local snipes, flips = (rec.snipeWins or 0) + (rec.snipeLosses or 0), (rec.flipWins or 0) + (rec.flipLosses or 0)
  tile(x + (tw + 8), y, tw, 52, "DEALS RESOLD", closed > 0 and (rec.wins .. " - " .. rec.losses) or "--",
    closed > 0 and (snipes .. " to vendors, " .. flips .. (flips == 1 and " flip" or " flips"))
      or "no snipe or flip sold yet", closed > 0 and (rec.wins >= rec.losses and GREEN or RED) or nil)
  tile(x + 2 * (tw + 8), y, tw, 52, "STILL HOLDING", #rec.holdings > 0 and signed(rec.unrealized) or "--",
    "Spent " .. ns.money(rec.spent or 0) .. " (" .. #rec.holdings .. " open)", rec.unrealized >= 0 and GREEN or RED)
  tile(x + 3 * (tw + 8), y, tw, 52, "YOUR OWN ITEMS", signed(rec.ownNet or 0),
    "sold here, not in net profit", (rec.ownNet or 0) >= 0 and MINT or ORANGE)
  y = y + 62
  -- profit over time
  local pts, run = {}, 0
  for i = #rec.flips, 1, -1 do
    local f = rec.flips[i]
    run = run + f.profit
    pts[#pts + 1] = { v = run, label = A().age(f.t), sub = Q.plain(f.name) .. " " .. signed(f.profit) .. (f.via == "vendor" and " (vendor)" or "") }
  end
  local chh = 84
  card(x, y, w, chh + 34, "PROFIT FROM FLIPS & SNIPES", rec.best and ("best " .. Q.plain(rec.best.name) .. " " .. signed(rec.best.profit)) or nil)
  if #pts >= 2 then
    local base = 0
    for _, pt in ipairs(pts) do base = math.min(base, pt.v) end
    local shifted = {}
    for i, pt in ipairs(pts) do shifted[i] = { v = pt.v - base, label = pt.label, sub = pt.sub } end
    lineChart(shifted, x + 12, y + 28, w - 24, chh, { color = run >= 0 and GREEN or RED })
  elseif #pts == 1 then
    local only = rec.flips[1]
    text("First closed trade: " .. Q.plain(only.qty .. " x " .. only.name) .. " -> " .. signed(only.profit)
      .. (only.via == "vendor" and " (vendored)" or " (AH sale)") .. ". Close one more to plot your profit curve.",
      x + 14, y + 42, w - 28, "small", only.profit >= 0 and GREEN or RED, nil, true)
  else
    text("Buy a deal and sell it, at a vendor or here: each finished trade adds to this profit line.",
      x + 14, y + 36, w - 28, "small", ns.C.dim, nil, true)
  end
  y = y + chh + 44
  local hw = math.floor((w - 16) / 2)
  local h = bottom - y
  card(x, y, hw, h, "HOLDINGS", "auto-tracks at vendors")
  if #rec.holdings == 0 then
    text("Nothing the Codex bought is waiting to sell.", x + 14, y + 34, hw - 28, "small", ns.C.dim, nil, true)
    P.scene("treasure", x, y + 56, hw, h - 60)
  else
    list("holdings", rec.holdings, x + 6, y + 30, hw - 12, 32, h - 36, function(hd, ix, iy, iw)
      framedIcon(hd.id, itemIcon(hd.id), ix + 4, iy + 5, 20)
      local actW = 78
      local pnlW = 72
      local textW = math.max(60, iw - 30 - actW - pnlW - 8)
      text(Q.plain(hd.qty .. " x " .. hd.name), ix + 30, iy + 2, textW, "small")
      local viaNote = hd.via == "vendor" and "vendor " or "worth "
      text("paid " .. ns.money(hd.each) .. (hd.worth and (", " .. viaNote .. ns.money(hd.worth)) or ""), ix + 30, iy + 16, textW, "dim", ns.C.dim)
      text(hd.pnl and signed(hd.pnl) or "--", ix + iw - actW - pnlW - 4, iy + 9, pnlW, "small", hd.pnl and (hd.pnl >= 0 and GREEN or RED) or ns.C.dim, "RIGHT")
      hit(ix, iy, iw - actW - 4, 30, hd.name, "Click to chart it.", function() chartItem(hd.id, "movers") end, "Chart " .. hd.name)
      proBtn("Vendor", ix + iw - actW, iy + 5, 52, 20, "emerald", function() T().resolveHolding(hd.id, hd.name, hd.qty, "vendor") end,
        { label = "Vendored " .. hd.name, enabled = (hd.vendor or 0) > 0, tip = "Mark as vendored",
          tipText = "Sold it to a vendor already? This records " .. hd.qty .. " x " .. Q.plain(hd.name) .. " sold at " .. ns.money(hd.vendor or 0) .. " each." })
      proBtn("x", ix + iw - 24, iy + 5, 22, 20, "ghost", function() T().resolveHolding(hd.id, hd.name, hd.qty, "clear") end,
        { label = "Clear holding " .. hd.name, tip = "Clear holding",
          tipText = "Takes it off your holdings without counting a sale (for items you equipped, learned or used)." })
    end)
  end
  local rx = x + hw + 16
  card(rx, y, hw, h, "RECENT TRADES")
  local recent = M().recent(60)
  if #recent == 0 then
    text("Nothing yet. Your buys, posts and sales show up here.",
      rx + 14, y + 34, hw - 28, "small", ns.C.dim, nil, true)
  else
    list("trades", recent, rx + 6, y + 30, hw - 12, 22, h - 36, function(e, ix, iy, iw)
      local tag = KIND_TAGS[e.k] or KIND_TAGS.post
      pill(tag[1], ix + 2, iy + 3, 72, tag[2])
      text(Q.plain((e.qty or 1) .. " x " .. (e.name or "?")), ix + 80, iy + 4, iw - 80 - 140, "small")
      text(e.each and e.each > 0 and (ns.money(e.each) .. " each") or "", ix + iw - 210, iy + 4, 120, "dim", ns.C.dim, "RIGHT")
      text(A().age(e.t), ix + iw - 86, iy + 4, 82, "dim", ns.C.dim, "RIGHT")
    end)
  end
end

-- Net worth: every character on the realm (AuctionWorth.lua): totals and changes, the chart over
-- the days, where this character's worth sits, the characters and the most valuable items.
local WORTH_SPANS = { { "7 days", 7 }, { "30 days", 30 }, { "90 days", 90 } }
local function worthView(W, y, bottom)
  local NW = ns.auctionWorth
  if not NW then
    text("Net worth isn't loaded.", 16, y + 8, W - 32, "small", ns.C.dim)
    return
  end
  NW.snapIfOld(5)
  local me = NW.me()
  local mineRec = NW.store()[me] or {}
  local all = NW.all()
  local chars = NW.characters()
  local function change(n, char)
    local amt, pct = NW.change(n, char)
    if not amt then return "--", nil, ns.C.dim end
    return shortSigned(amt), pct and ((pct >= 0 and "+" or "") .. pct .. "%") or nil, amt >= 0 and GREEN or RED
  end
  local d1, d1p, d1c = change(1)
  local d7, d7p, d7c = change(7)
  local d30, d30p, d30c = change(30)
  statStrip(16, y, W - 32, 46, {
    { "NET WORTH", shortMoney(all), #chars .. (#chars == 1 and " character" or " characters"), ns.C.gold,
      "Gold, plus what your bags, bank, auctions and mail would fetch, for every character on this realm (each as it was last seen)." },
    { "THIS CHARACTER", shortMoney(NW.total(mineRec)), Q.plain(me), MINT, "What " .. Q.plain(me) .. " is worth now." },
    { "TODAY", d1, d1p, d1c, "Against yesterday's figure." },
    { "7 DAYS", d7, d7p, d7c, "Against the figure a week ago." },
    { "30 DAYS", d30, d30p, d30c, "Against the figure 30 days ago." },
  })
  y = y + 54
  local lw = math.floor((W - 48) * 0.56)
  local rw = W - 48 - lw
  local rx = 16 + lw + 16
  -- the chart
  local span = view.worthSpan or 30
  local ch = math.max(140, math.floor((bottom - y) * 0.5))
  card(16, y, lw, ch, "NET WORTH OVER TIME", view.worthChar and Q.plain(view.worthChar) or "all characters")
  local lit
  local spanLabels = {}
  for i, s in ipairs(WORTH_SPANS) do spanLabels[i] = s[1]; if s[2] == span then lit = i end end
  proPills(16 + lw - 12 - 190, y + 6, 190, 18, spanLabels, lit, function(i) view.worthSpan = WORTH_SPANS[i][2] end, "Worth ")
  local pts = NW.series(span, view.worthChar)
  lineChart(pts, 26, y + 34, lw - 20, ch - 42,
    { color = (#pts >= 2 and pts[#pts].v < pts[1].v) and RED or GREEN,
      empty = #pts == 1 and "Today's figure is in: the line grows a point a day as you play." or "No figures yet." })
  -- where this character's worth sits
  local py = y + ch + 12
  local ph = bottom - py
  card(16, py, lw, ph, "WHERE IT IS", Q.plain(me))
  local parts = NW.parts(mineRec)
  local total = math.max(1, NW.total(mineRec))
  local colors = { ns.C.gold, MINT, CYAN, ORANGE, GREEN }
  local ry = py + 34
  for i, p in ipairs(parts) do
    if ry + 24 > py + ph then break end
    text(p[1], 28, ry, 80, "small", ns.C.light)
    text(ns.money(p[2]), 28 + 84, ry, 140, "small", colors[i], "RIGHT")
    bar(28 + 236, ry + 4, lw - 236 - 40, 6, p[2] / total, colors[i])
    text(p[3], 28 + 84, ry + 12, lw - 120, "dim", ns.C.dim)
    ry = ry + 26
  end
  -- characters
  local chh = math.min(math.floor((bottom - y) * 0.42), 36 + math.max(1, #chars) * 26 + 34)
  card(rx, y, rw, chh, "CHARACTERS", "on " .. Q.plain(GetRealmName and GetRealmName() or "this realm"))
  local top = math.max(1, chars[1] and chars[1].total or 1)
  local cy = y + 34
  if #chars == 0 then
    text("Nothing counted yet.", rx + 14, cy + 4, rw - 28, "small", ns.C.dim)
  end
  local shownChars = 0
  for _, c in ipairs(chars) do
    if cy + 26 > y + chh - 28 then break end
    shownChars = shownChars + 1
    local on = view.worthChar == c.name
    if on then rect(rx + 6, cy - 2, rw - 12, 24, { ns.C.gold[1], ns.C.gold[2], ns.C.gold[3], 0.12 }) end
    text(Q.plain(c.name) .. (c.me and "  (you)" or ""), rx + 14, cy + 2, rw * 0.45, "small", c.me and MINT or ns.C.light)
    text(ns.money(c.total), rx + rw * 0.45, cy + 2, rw * 0.55 - 20, "small", ns.C.gold, "RIGHT")
    bar(rx + 14, cy + 17, rw - 34, 3, c.total / top, c.me and MINT or ns.C.gold)
    hit(rx + 6, cy - 2, rw - 12, 24, Q.plain(c.name),
      "Gold " .. ns.money(c.rec.gold or 0) .. ", bags " .. ns.money(c.rec.bags or 0) .. ", bank " .. ns.money(c.rec.bank or 0)
        .. ", auctions " .. ns.money(c.rec.listed or 0) .. ", mail " .. ns.money(c.rec.mail or 0) .. ". Counted "
        .. (A().age and A().age(c.rec.at) or "") .. ". Click to chart this character alone.",
      function() view.worthChar = (view.worthChar ~= c.name) and c.name or nil end, "Worth " .. Q.plain(c.name))
    cy = cy + 26
  end
  if #chars > 1 then
    text("Log in on each character once to count it; the bank counts once you open it.", rx + 14, y + chh - 22, rw - 28, "dim", ns.C.dim)
  else
    text("Your other characters join this list when you log in on them.", rx + 14, y + chh - 22, rw - 28, "dim", ns.C.dim)
  end
  -- the most valuable items
  local iy = y + chh + 12
  local ih = bottom - iy
  card(rx, iy, rw, ih, "MOST VALUABLE ITEMS", "bags and bank")
  local items = type(mineRec.top) == "table" and mineRec.top or {}
  if #items == 0 then
    text("Nothing of value counted yet.", rx + 14, iy + 36, rw - 28, "small", ns.C.dim)
    return
  end
  list("worthItems", items, rx + 6, iy + 32, rw - 12, 26, ih - 38, function(e, ix, iiy, iw)
    framedIcon(e.id, itemIcon(e.id), ix + 6, iiy + 3, 18)
    text(Q.plain((e.n or 1) .. " x " .. (e.name or "?")), ix + 32, iiy + 5, iw - 32 - 110, "small", e.b and ns.C.dim or ns.C.light)
    text(ns.money(e.v or 0), ix + iw - 112, iiy + 5, 106, "small", ns.C.gold, "RIGHT")
    itemHit(ix, iiy, iw, 24, { id = e.id, name = e.name }, e.b and "Soulbound: counted at what a vendor pays." or "Counted at its usual price after the 5% cut (or what a vendor pays, when that's more).")
  end)
end

function pages.market(W, top, H)
  local db = ns.db()
  local mode = view.marketMode or "movers"
  local labels, lit = {}, 1
  for i, v in ipairs(MARKET_VIEWS) do labels[i] = v[2]; if v[1] == mode then lit = i end end
  local withMin = mode ~= "trades" and mode ~= "worth"
  segments(16, top, withMin and math.min(520, W - 32 - 250) or 520, labels, lit, function(i) view.marketMode = MARKET_VIEWS[i][1] end)
  local mins, minLit = {}, nil
  for i, e in ipairs(M().MINPRICES) do mins[i] = e[1]; if e[2] == M().minPrice() then minLit = i end end
  if withMin then
    local tips = {}
    for i in ipairs(mins) do tips[i] = "Only items priced at least this much count on this page." end
    proPills(W - 16 - 230, top, 230, 22, mins, minLit, function(i) db.auctionMarketMin = M().MINPRICES[i][2]; offsets = {} end, "Price at least ", tips)
  end
  local y = top + 30
  local bottom = top + H
  if mode == "worth" then return worthView(W, y, bottom) end
  if mode == "trades" then
    local armed = view.resetArmed and (tonumber(GetTime and GetTime()) or 0) - view.resetArmed < 5
    button(armed and "Click again to reset" or "Reset record", W - 16 - 170, top, 170, function()
      local tnow = tonumber(GetTime and GetTime()) or 0
      if view.resetArmed and tnow - view.resetArmed < 5 then
        view.resetArmed = nil
        M().resetRecord()
        ns.sayAs("auction", "Trade record reset: profit counts from now. Items you still hold from snipes keep what they cost.")
      else
        view.resetArmed = tnow
      end
    end, { label = "Reset record", tip = "Reset record",
      tipText = "Start the wins, losses and profit over from zero (two clicks). Items you still hold from snipes keep what they cost." })
    return tradesView(W, y, bottom)
  end
  -- the market's pulse: how much is tracked, which way it moves, and how fresh it is
  local counts = M().counts()
  local hotN, sigN = counts.hot, counts.sig
  local last = A().lastScanAt and A().lastScanAt() or 0
  local _, liveAt = 0, nil
  if A().liveStats then _, liveAt = A().liveStats() end
  local fresh = math.max(last or 0, liveAt or 0)
  local sniping = A().sniper and A().sniper.on
  local liveText = A().scanning() and "SCANNING" or (sniping and "SNIPING") or ((fresh > 0 and now() - fresh < 900) and "LIVE")
    or (fresh > 0 and "STALE" or "NO DATA")
  local breadth = (counts.up + counts.down) > 0 and math.floor(counts.up * 100 / (counts.up + counts.down) + 0.5) or nil
  statStrip(16, y, W - 32, 34, {
    { "TRACKED", ns.thousands(counts.rows) .. " items", nil, ns.C.gold, "Items priced at least " .. ns.money(M().minPrice()) .. " and not hidden." },
    { "RISING", tostring(counts.up), nil, GREEN, "Items up 3% or more.", function() view.marketMode = "movers" end },
    { "FALLING", tostring(counts.down), nil, RED, "Items down 3% or more.", function() view.marketMode = "movers" end },
    { "SHARE RISING", breadth and (breadth .. "% up") or "--", nil, breadth and (breadth >= 50 and GREEN or RED) or ns.C.dim,
      "Of the items that moved, the share that went up." },
    { "HOT / SIGNALS", hotN .. " / " .. sigN, nil, ORANGE, "Big moves with supply drying up / far from the usual price.", function() view.marketMode = "hot" end },
    { "DATA", liveText, fresh > 0 and A().age(fresh) or nil, (liveText == "STALE" or liveText == "NO DATA") and ORANGE or MINT,
      "How fresh the prices are: a scan, the sniper or a search in the last 15 minutes counts as live." },
  })
  y = y + 42
  local lw = math.floor((W - 48) * 0.52)
  local rw = W - 48 - lw
  local rx = 16 + lw + 16
  local h1 = math.floor((bottom - y - 12) / 2)
  local first
  if mode == "movers" then
    local ups, downs = M().gainers(MOVER_CAP), M().losers(MOVER_CAP)
    first = ups[1] or downs[1]
    moverCard("gainers", "TOP GAINERS", counts.up .. " rising", ups, 16, y, lw, h1,
      { empty = "Nothing rising yet. A price moves here once it has been read twice: Scan all now, and again later." })
    moverCard("losers", "TOP LOSERS", counts.down .. " falling", downs, 16, y + h1 + 12, lw, bottom - y - h1 - 12,
      { empty = "Nothing falling yet." })
  elseif mode == "sales" then
    local sellers, moving = M().topSellers(MOVER_CAP), M().salesMovers(MOVER_CAP)
    first = sellers[1] or moving[1]
    moverCard("sellers", "TOP SELLERS", "gold a day, estimated", sellers, 16, y, lw, h1,
      { sold = true, empty = "No sales seen yet. Sales are estimated from listings that vanish between two readings of an item in a day: Scan all now and again later, or run the sniper." })
    moverCard("salesmove", "SALES MOVING", "today against earlier days", moving, 16, y + h1 + 12, lw, bottom - y - h1 - 12,
      { soldTrend = true, empty = "No sales moves yet: these need sales seen on two days." })
  else
    local hot, sig = M().hot(MOVER_CAP), M().signals(MOVER_CAP)
    first = hot[1] or sig[1]
    moverCard("hot", "HOT RIGHT NOW", "big moves, supply drying up", hot, 16, y, lw, h1,
      { tag = true, empty = "Nothing hot yet: this needs two readings of an item. Scan all now, and again later." })
    moverCard("signals", "BUY AND SELL SIGNALS", "far from their usual price", sig, 16, y + h1 + 12, lw, bottom - y - h1 - 12,
      { tag = true, empty = "No signals yet: these need two days of prices." })
  end
  if not view.market or not A().store().items[view.market] then view.market = first and first.id or nil end
  chartCard(rx, y, rw, bottom - y, view.market)
end

----------------------------------------------------------------------------
-- Deals
----------------------------------------------------------------------------

-- no "All deals": it showed flips by default and new players lost money on them (Michael, 2026-11-26)
local KINDS = { { "Under vendor", "vendor", 100 }, { "Flips", "flip", 58 } }
local SNIPE_MODES = {
  { "Watch", "watch", "Watch list", "Searches your pinned (*) items first, then the deals already listed, items that were good buys before, and items selling close to a vendor or flip price." },
  { "Newest", "newest", "Newest", "Reads the first four pages of the newest and cheapest listings again and again, to catch a cheap listing soon after it is posted." },
  { "Pages", "sweep", "Pages", "Reads the whole auction house one page at a time, over and over: it finds deals anywhere and keeps every price fresh." },
}

local function dealTip(d)
  local b = T().buying[d.id]
  local vendor = d.kind == "vendor"
  local lines = {
    (T().isLive(d.id) and "Verified buyout: " or "Last seen: ") .. ns.money(d.low) .. " each (" .. ns.thousands(d.n) .. " seen " .. A().age(d.at) .. ")",
    vendor and ("Vendor pays: " .. ns.money(d.worth) .. " each (no AH cut)")
      or ("Usual price: " .. ns.money(d.worth) .. " (" .. ns.money(math.floor(d.worth * (1 - T().CUT))) .. " after 5% cut)"),
  }
  if not vendor and d.vendor and d.vendor > 0 then
    lines[#lines + 1] = "Vendor floor: " .. ns.money(d.vendor) .. " each"
  elseif vendor and d.usual and d.days and d.days >= 2 then
    lines[#lines + 1] = "Usual AH price: " .. ns.money(d.usual) .. " (" .. d.days .. " days)"
  end
  lines[#lines + 1] = "Profit: +" .. ns.money(d.profit) .. " each (+" .. d.pct .. "%), max buy limit " .. ns.money(T().limitFor(d)) .. " each"
  if not vendor and d.conf then
    lines[#lines + 1] = T().CONFIDENCE[d.conf][3] .. ": " .. table.concat(d.confWhy or {}, ", ")
  end
  if b and b.resale and not vendor then
    lines[#lines + 1] = "Resale: " .. (b.nextListing and ("next listing at " .. ns.money(b.nextListing) .. ", so you'd post at ")
      or "nothing left under the usual, so you'd post at ") .. ns.money(b.resale) .. " (" .. ns.money(b.resaleNet) .. " after the cut)"
    if (b.trimmed or 0) > 0 then
      lines[#lines + 1] = "Left out " .. b.trimmed .. " priced too close to that listing to keep your profit."
    end
  elseif b and b.why == "no margin" then
    lines[#lines + 1] = "No profit left: you could only resell at the next listing (" .. ns.money(b.nextListing or 0) .. "), and after the auction house cut that makes nothing."
  end
  if b and (b.stage == "ready" or b.stage == "confirm") then
    local age = T().quoteAge(d.id)
    if b.est then lines[#lines + 1] = "This click: est. " .. signed(b.est) .. (b.estAll and b.estAll ~= b.est and (" (all lots " .. signed(b.estAll) .. ")") or "") end
    if age then
      lines[#lines + 1] = T().quoteStale(d.id) and ("Quote is " .. math.floor(age) .. " s old: the next click checks it again.")
        or ("Quoted " .. math.floor(age) .. " s ago.")
    end
  end
  if b and b.stage == "ready" then
    if b.commodity == false then
      local lots = b.lots and #b.lots or 1
      lines[#lines + 1] = "Verified item auctions: " .. lots .. (lots == 1 and " listing" or " separate listings")
        .. " (" .. (b.allQty or b.qty) .. " total for " .. ns.money(b.allTotal or b.total) .. ")."
      if lots > 1 then
        lines[#lines + 1] = "WoW buys equipment/recipes/bags 1 listing per click: next click buys " .. b.qty .. " for " .. ns.money(b.total) .. "."
      end
    else
      lines[#lines + 1] = "Verified commodity stack: buying " .. b.qty .. (b.fullQty and b.qty < b.fullQty and (" of " .. b.fullQty) or "")
        .. " for " .. ns.money(b.total) .. " (up to " .. ns.money(b.maxUnit or d.low) .. " each)."
      lines[#lines + 1] = "Price lock cancels automatically if the server quotes even 1c more."
    end
  end
  lines[#lines + 1] = "Click to open its price chart."
  return table.concat(lines, "\n")
end

local function applyMinBox()
  if not minBox then return end
  local raw = minBox:GetText() or ""
  local parsed = T().parseMoney(raw)
  if parsed == nil then
    ns.sayAs("auction", "Enter a minimum profit like 50c, 5s, 25s or 1g 50s (or Any).")
  else
    T().setMinProfit(parsed)
    A().retarget(view.deals)
    offsets.deals = 0
  end
  minBox:ClearFocus()
  P.refresh()
end

local function makeMinBox()
  local eb = CreateFrame("EditBox", "LevelingCodexAHMinBox", body)
  eb:SetAutoFocus(false)
  eb:SetSize(66, 19)
  if has(eb, "SetFontObject") then pcall(eb.SetFontObject, eb, "GameFontHighlightSmall") end
  if has(eb, "SetJustifyH") then pcall(eb.SetJustifyH, eb, "CENTER") end
  if has(eb, "SetMaxLetters") then pcall(eb.SetMaxLetters, eb, 16) end
  if has(eb, "SetTextInsets") then pcall(eb.SetTextInsets, eb, 3, 3, 0, 0) end
  eb:SetScript("OnEnterPressed", function() applyMinBox() end)
  eb:SetScript("OnEscapePressed", function(self) self:ClearFocus(); P.refresh() end)
  eb.tipTitle = "Custom minimum profit"
  eb.tipText = "Type any minimum per-item profit (e.g. 25c, 5s, 35s, 1g 50s, or Any) and press Enter or Set."
  if has(eb, "HookScript") then
    eb:HookScript("OnEnter", ns.art.showTip)
    eb:HookScript("OnLeave", ns.art.hideTip)
  end
  minBox = eb
  return eb
end

function pages.deals(W, top, H)
  local x, w = 16, W - 32
  local db = ns.db()
  local rows = T().deals(view.deals, view.hidden)
  local profit = 0
  for _, d in ipairs(rows) do profit = profit + (T().potential(d)) end

  -- 1. Filter & Custom Threshold Console Deck: folded to one line by default (the kind, a summary of
  -- the limits and the deal count), opened with Filters; the choice is kept (db.auctionDealFilters)
  local filtersOpen = db.auctionDealFilters and true or false
  local deckH = filtersOpen and 80 or 32
  local curMin = T().minProfit()
  local function filterToggle(fx, fy, fh)
    proBtn(filtersOpen and "Hide filters" or "Filters", fx, fy, 88, fh, filtersOpen and "pill" or "gold", function()
      db.auctionDealFilters = not filtersOpen or nil
    end, { label = "Deal filters", lit = filtersOpen, tip = "Deal filters",
      tipText = filtersOpen and "Fold the filters into one line." or "Min profit, Flip %, Max pay, Sort, Budget and risky flips." })
  end
  surfaceDeck(x, top, w, deckH, ns.C.gold, true)
  local y1 = top + 6
  local kx = x + 8
  for _, k in ipairs(KINDS) do
    local kw = k[3] or 76
    proBtn(k[1], kx, y1, kw, 21, "pill", function()
      view.deals = k[2]; offsets.deals = 0; A().retarget(view.deals)
    end, { label = k[1], lit = k[2] == view.deals })
    kx = kx + kw + 3
  end

  if not filtersOpen then
    -- one line: what the filters are set to, the deal count, and Filters to open them
    local maxB, bud = T().maxBuy(), T().budget()
    local parts = { "Min profit " .. (curMin > 0 and ns.money(curMin) or "any") }
    if view.deals == "flip" then parts[#parts + 1] = "Flip " .. T().flipPct() .. "%" end
    parts[#parts + 1] = "Max pay " .. (maxB > 0 and ns.money(maxB) or "no cap")
    local left = T().budgetLeft()
    parts[#parts + 1] = "Budget " .. (bud > 0 and (ns.money(left or 0) .. " left") or "no cap")
    local spent = T().visit.spent or 0
    if spent > 0 then parts[#parts + 1] = "spent " .. ns.money(spent) .. ", est. " .. signed(T().visit.est or 0) end
    if view.deals == "flip" then parts[#parts + 1] = T().skipRisky() and "risky hidden" or "risky shown" end
    for _, so in ipairs(T().SORTS) do if so[2] == T().dealSort() then parts[#parts + 1] = "by " .. so[1]:lower() end end
    local sumX = kx + 8
    local badgeW = 86
    local sumW = x + w - 8 - 92 - badgeW - 6 - sumX
    text(table.concat(parts, "  |  "), sumX, y1 + 5, sumW, "small", ns.C.light)
    hit(sumX, y1, sumW, 21, "Deal filters", table.concat(parts, "\n") .. "\n\nClick to change them.", function()
      db.auctionDealFilters = true
    end, "Filter summary")
    local badgeX = x + w - 8 - 92 - badgeW - 4
    rect(badgeX, y1, badgeW, 21, #rows > 0 and { 0.06, 0.20, 0.12, 0.92 } or { 0.06, 0.08, 0.10, 0.85 }, "BORDER")
    rect(badgeX, y1, 2, 21, #rows > 0 and GREEN or ns.C.dim, "ARTWORK")
    text(#rows .. (#rows == 1 and " deal" or " deals"), badgeX + 6, y1 + 4, badgeW - 10, "small", #rows > 0 and MINT or ns.C.dim, "CENTER")
    filterToggle(x + w - 96, y1, 21)
    if minBox then minBox:Hide() end
  else
    local mins, minLit = {}, nil
    for i, e in ipairs(T().MINPROFITS) do mins[i] = e[1]; if e[2] == curMin then minLit = i end end
    text("Min", x + 244, y1 + 4, 26, "dim", ns.C.gold, "RIGHT")
    proPills(x + 274, y1, 206, 21, mins, minLit, function(i)
      T().setMinProfit(T().MINPROFITS[i][2]); offsets.deals = 0; A().retarget(view.deals)
    end, "At least ")

    -- Custom minimum profit stepper + editable coin box
    local mx = x + 486
    proBtn("-", mx, y1, 20, 21, "ghost", function() T().stepMinProfit(-1); offsets.deals = 0; A().retarget(view.deals) end,
      { label = "Min profit -", tip = "Lower min profit", tipText = "Lowers the minimum profit." })
    P.cell(mx + 22, y1, 68, 21)
    rect(mx + 22, y1, 68, 1, { ns.C.gold[1], ns.C.gold[2], ns.C.gold[3], 0.55 }, "ARTWORK")
    rect(mx + 22, y1 + 20, 68, 1, { ns.C.gold[1], ns.C.gold[2], ns.C.gold[3], 0.55 }, "ARTWORK")
    if not minBox then makeMinBox() end
    minBox:ClearAllPoints()
    minBox:SetPoint("TOPLEFT", body, "TOPLEFT", mx + 23, -(y1 + 1))
    minBox:SetSize(66, 19)
    minBox.codexLabel = "Custom min profit"
    if not (has(minBox, "HasFocus") and minBox:HasFocus()) then
      minBox:SetText(curMin > 0 and ns.money(curMin) or "Any")
    end
    minBox:Show()
    proBtn("+", mx + 92, y1, 20, 21, "ghost", function() T().stepMinProfit(1); offsets.deals = 0; A().retarget(view.deals) end,
      { label = "Min profit +", tip = "Raise min profit", tipText = "Raises the minimum profit." })
    proBtn("Set", mx + 114, y1, 32, 21, "gold", function() applyMinBox() end,
      { label = "Set min profit", tip = "Set the minimum profit", tipText = "Hides deals that make less than the amount you type (for example 25c, 5s or 2g)." })

    -- Deal count badge on top right
    local badgeX = mx + 152
    -- the badge fills the space up to the Filters button (x + w - 96); left out when there's no
    -- room for "12 deals" (a narrow auction house), the list header counts them too
    local badgeW = x + w - 100 - badgeX
    filterToggle(x + w - 96, y1, 21)
    if badgeW >= 64 then
      rect(badgeX, y1, badgeW, 21, #rows > 0 and { 0.06, 0.20, 0.12, 0.92 } or { 0.06, 0.08, 0.10, 0.85 }, "BORDER")
      rect(badgeX, y1, 2, 21, #rows > 0 and GREEN or ns.C.dim, "ARTWORK")
      text(#rows .. (#rows == 1 and " deal" or " deals"), badgeX + 6, y1 + 4, badgeW - 10, "small", #rows > 0 and MINT or ns.C.dim, "CENTER")
    end

    -- Row 2 of Filter Console: Flip %, Max Pay Cap, Sort Mode
    local y2 = top + 31
    local flips, flipLit = {}, nil
    for i, e in ipairs(T().FLIPS) do flips[i] = e[1]; if e[2] == T().flipPct() then flipLit = i end end
    -- Flip at and risky flips only matter on Flips: dimmed (still clickable) under vendor
    local onFlips = view.deals == "flip"
    text("Flip", x + 8, y2 + 3, 28, "dim", onFlips and ns.C.gold or ns.C.dim)
    proPills(x + 36, y2, 126, 19, flips, flipLit, function(i)
      db.auctionFlipPct = T().FLIPS[i][2]; offsets.deals = 0; A().retarget(view.deals)
    end, "Flip at ", { "Flips at least 20% under the usual price.", "Flips at least 30% under the usual price.",
      "Flips at least 50% under the usual price." })
    if not onFlips then
      hit(x + 8, y2, 154, 19, "Flip at", "Only used on Flips: how far under its usual price a listing must be.", function()
        view.deals = "flip"; offsets.deals = 0; A().retarget(view.deals)
      end, "Flip at (Flips only)")
    end

    local maxLabels, maxLit, curMax = {}, nil, T().maxBuy()
    for i, e in ipairs(T().MAXBUYS) do maxLabels[i] = e[1]; if e[2] == curMax then maxLit = i end end
    text("Max pay", x + 168, y2 + 3, 50, "dim", ns.C.gold, "RIGHT")
    proPills(x + 222, y2, 232, 19, maxLabels, maxLit, function(i)
      T().setMaxBuy(T().MAXBUYS[i][2]); offsets.deals = 0
    end, "Max buy ")

    local sortLabels, sortLit, curSort = {}, 1, T().dealSort()
    for i, e in ipairs(T().SORTS) do sortLabels[i] = e[1]; if e[2] == curSort then sortLit = i end end
    text("Sort", x + 460, y2 + 3, 30, "dim", ns.C.gold, "RIGHT")
    proPills(x + 494, y2, w - 502, 19, sortLabels, sortLit, function(i)
      db.auctionDealSort = T().SORTS[i][2]; offsets.deals = 0
    end, "Sort deals ")

    -- Row 3: spending budget for this visit, risky flips
    local y3 = top + 55
    local budLabels, budLit, curBud = {}, nil, T().budget()
    for i, e in ipairs(T().BUDGETS) do budLabels[i] = e[1]; if e[2] == curBud then budLit = i end end
    text("Budget", x + 8, y3 + 3, 44, "dim", ns.C.gold)
    proPills(x + 54, y3, 262, 19, budLabels, budLit, function(i) db.auctionBudget = T().BUDGETS[i][2] end, "Budget ",
      { "No spending cap.", "Buy at most 1g of deals this visit.", "Buy at most 5g of deals this visit.",
        "Buy at most 25g of deals this visit.", "Buy at most 100g of deals this visit." })
    local left = T().budgetLeft()
    local spent = T().visit.spent
    local est = T().visit.est or 0
    local estText = spent > 0 and (", est. " .. signed(est)) or ""
    local budText = left and ("Spent " .. ns.money(spent) .. " of " .. ns.money(curBud) .. estText .. (left == 0 and ": budget used up" or ""))
      or (spent > 0 and ("Spent " .. ns.money(spent) .. " this visit" .. estText) or "Spent nothing this visit")
    text(budText, x + 324, y3 + 3, w - 324 - 150, "dim", left == 0 and RED or ns.C.light)
    local risky = T().skipRisky()
    proBtn(risky and "Risky flips hidden" or "Risky flips shown", x + w - 146, y3, 138, 19, "pill", function()
      db.auctionSkipRisky = not risky or nil; offsets.deals = 0; A().retarget(view.deals)
    end, { label = "Skip risky flips", lit = risky, tip = "Risky flips",
      tipText = "Each flip gets SAFE, FAIR or RISKY from its days of prices, how many are listed and how steady the price is. Hidden: the list and the sniper leave RISKY ones out." })
  end

  -- 2. Sniper Radar, Live P&L Scoreboard & Rapid Trigger Deck
  local y = top + deckH + 4
  local sn = A().sniper
  local smode = A().snipeMode()
  local deckCol = sn.on and (sn.paused and ORANGE or GREEN) or CYAN
  surfaceDeck(x, y, w, 58, deckCol, false)
  rect(x, y, 3, 58, deckCol, "OVERLAY")

  proBtn(sn.on and "Stop sniping" or "Snipe deals", x + 8, y + 6, 132, 23, "radar", function()
    A().retarget(view.deals); A().toggleSnipe()
  end, { label = "Snipe deals", lit = sn.on, enabled = A().snipeAvailable(), tip = "Snipe deals",
    tipText = "Watch list: searches your pinned (*) items and the ones most likely to sell cheap.\nNewest: reads the first pages of new and cheapest listings.\nPages: reads every auction house page in turn.\nBuying always stays your click." })
  proBtn(db.noSnipeSound and "Mute" or "Chime", x + 143, y + 6, 37, 23, "pill", function()
    db.noSnipeSound = not db.noSnipeSound
  end, { label = "Snipe sound", lit = not db.noSnipeSound, tip = "Deal alert chime",
    tipText = db.noSnipeSound and "Sound muted. Click to chime when a live deal appears." or "Chimes once per new live deal. Click to mute." })
  local smw = math.floor((172 - 6) / #SNIPE_MODES)
  for i, m in ipairs(SNIPE_MODES) do
    local bw2 = i == #SNIPE_MODES and (172 - (i - 1) * (smw + 3)) or smw
    proBtn(m[1], x + 8 + (i - 1) * (smw + 3), y + 32, bw2, 20, "pill",
      function() A().setSnipeMode(m[2]) end,
      { label = "Snipe " .. m[3], lit = smode == m[2], tip = "Snipe mode: " .. m[3], tipText = m[4] })
  end

  -- Right Zone: Rapid 1-click Trigger
  local basket = T().basket(view.deals, view.hidden)
  local nextDeal, nextAct, nextB = T().nextDealAction(view.deals, view.hidden)
  local actionW = 186
  if A().scanning() then
    proBtn("Scanning auction house", x + w - actionW - 8, y + 6, actionW, 46, "ghost", nil,
      { label = "Next deal", enabled = false, tip = "Scanning auction house",
        tipText = "This button buys again once the scan finishes." })
  elseif nextDeal then
    local displayed = T().dealLabel(nextDeal.id)
    local itemName = Q.plain(nextDeal.name):sub(1, 22)
    local nextLabel = nextAct == "cancel" and ("Cancel quote\n" .. itemName)
      or nextAct == "confirm" and ("Confirm " .. ns.money(nextB.total) .. "\n" .. itemName)
      or (nextAct == "buy" and ((basket.n > 1 and ("Buy 1 of " .. basket.n .. ": ") or "Buy top: ") .. nextB.qty .. " for " .. ns.money(nextB.total) .. "\n" .. itemName))
      or ("Check top\n" .. itemName)
    proBtn(nextLabel, x + w - actionW - 8, y + 6, actionW, 46,
      (nextAct == "confirm" or nextAct == "buy") and "emerald" or "gold",
      function()
        local trade = T()
        if trade.buying[nextDeal.id] ~= nextB or trade.dealLabel(nextDeal.id) ~= displayed then
          trade.refresh()
          return
        end
        if nextAct == "check" then trade.check(nextDeal)
        elseif nextAct == "cancel" then trade.cancelBuy(nextDeal.id)
        else trade.buy(nextDeal.id) end
      end,
      { label = "Next deal", lit = nextAct == "confirm" or nextAct == "buy",
        tip = "Next deal: " .. Q.plain(nextDeal.name),
        tipText = nextAct == "cancel" and "Release the held quote to let scans and checks continue."
          or "Steps through your top deal: Check listings, buy at the quoted price, then confirm if asked." })
  else
    proBtn("Recheck visible", x + w - actionW - 8, y + 6, actionW, 46, "ghost", function()
      local n = T().recheckDeals(rows)
      A().startBatch("deals", n)
      -- no chat line: the header's button counts the checks ("Working n / N"); a line per click
      -- filled the chat while sniping (Michael, 2026-12-10)
    end, { label = "Next deal", enabled = #rows > 0 and A().isOpen() })
  end

  -- Center Zone: Radar Status + Live Wins/Losses & Money Made/Lost Scoreboard
  local cx = x + 188
  local cw = w - 188 - actionW - 16
  local kindName = view.deals == "vendor" and "under-vendor" or (view.deals == "flip" and "flip" or "deal")
  local hold, holdLeft, holdCheapest
  if sn.on then hold, holdLeft, holdCheapest = A().snipeHold() end
  if hold then
    local words = A().snipeHoldText(hold, holdLeft, holdCheapest)
    text(words, cx, y + 5, cw, "small", ORANGE)
    hit(cx, y + 3, cw, 16, "Sniper paused", hold == "quicksell"
      and "Quick Sell is checking what's listed for your bag items. The sniper carries on when it's done, or when you leave Quick Sell."
      or hold == "budget" and "The sniper stops searching while nothing it finds fits this visit's budget.\nRaise or clear Budget (Deal filters) and it carries on."
      or "The sniper stops searching while your gold can't buy the cheapest deal it knows.\nIt carries on once your gold covers it.", nil, "Sniper paused")
  elseif basket.n > 0 and not (sn.on and (T().sniperHaul()) > 0) then
    text("Ready to buy: " .. basket.n .. (basket.n == 1 and " deal, " or " deals, ") .. ns.money(basket.cost) .. " for est. "
      .. signed(basket.est) .. (basket.n > 1 and "  -  Next deal buys them in turn" or ""), cx, y + 5, cw, "small", MINT)
    hit(cx, y + 3, cw, 16, "Ready to buy", "Each checked deal's next click: " .. ns.money(basket.cost) .. ", est. " .. signed(basket.est)
      .. " after resale.\nEvery listing under the limits: " .. ns.money(basket.costAll) .. ", est. " .. signed(basket.estAll)
      .. ".\nA quote older than " .. T().QUOTE_TTL .. " s is checked again before it buys.", nil, "Basket")
  elseif sn.on then
    local liveN, liveTotal, liveBest = T().sniperHaul()
    if liveN > 0 then
      text(liveN .. (liveN == 1 and " live deal: +" or " live deals: +") .. ns.money(liveTotal) .. " potential profit"
        .. (liveBest and (" (best " .. Q.plain(liveBest.name):sub(1, 20) .. ")") or ""), cx, y + 5, cw, "small", ns.C.gold)
    elseif smode == "sweep" then
      local head = "Sniping every page: page " .. math.max(1, sn.page or 1) .. " (" .. (sn.sortTag or "cheapest") .. " first, "
        .. ns.thousands(sn.priced or 0) .. " prices read" .. ((sn.laps or 0) > 0 and (", lap " .. (sn.laps + 1)) or "") .. ")"
      text(head, cx, y + 5, cw, "small", GREEN)
    elseif smode == "newest" then
      local head = "Sniping " .. (sn.sortTag or "newest") .. " listings: page " .. math.max(1, sn.page or 1) .. " of " .. A().NEWEST_PAGES
        .. " (" .. ns.thousands(sn.checked) .. " sweeps, " .. ns.thousands(sn.priced or 0) .. " prices read)"
      text(head, cx, y + 5, cw, "small", GREEN)
    else
      local pinned = T().watchCount and T().watchCount() or 0
      local head = "Sniping: watching " .. #sn.list .. " " .. kindName .. " items (" .. ns.thousands(sn.checked) .. " searches"
        .. (pinned > 0 and (", " .. pinned .. " pinned") or "")
        .. (sn.current and (", now " .. Q.plain(sn.current):sub(1, 16)) or "") .. ")"
      text(head, cx, y + 5, cw, "small", GREEN)
    end
  else
    local potText = #rows > 0 and ("Potential haul: +" .. ns.money(profit) .. " across " .. #rows .. (#rows == 1 and " deal" or " deals"))
      or "Sniper off. Snipe deals searches for you; you still click to buy."
    text(potText, cx, y + 5, cw, "small", #rows > 0 and MINT or ns.C.dim)
  end

  -- 3-Tile Live P&L Scoreboard Strip (clickable -> opens Market > Your trades)
  local rec = M().record()
  local closed = rec.wins + rec.losses
  local made = rec.made or rec.winAmount or 0
  local lost = rec.lossAmount or 0
  local mw = math.floor((cw - 12) / 4)
  local function miniStat(i, titleS, valS, col)
    local sx = cx + (i - 1) * (mw + 4)
    local sy = y + 23
    P.cell(sx, sy, mw, 29)
    rect(sx, sy, 2, 29, col, "ARTWORK")
    text(titleS, sx + 6, sy + 2, mw - 8, "dim", ns.C.dim)
    text(valS, sx + 6, sy + 14, mw - 8, "small", col)
  end
  -- short figures: the tiles are a quarter of the console wide (the full ones are in the tooltip)
  miniStat(1, "DEALS RESOLD", closed > 0 and (rec.wins .. " - " .. rec.losses) or "none yet",
    closed > 0 and (rec.wins >= rec.losses and GREEN or RED) or ns.C.light)
  miniStat(2, "MADE / LOST", (made == 0 and lost == 0) and "nothing yet" or (shortSigned(made) .. " / " .. shortSigned(-lost)),
    (made == 0 and lost == 0) and ns.C.light or (made >= lost and MINT or ORANGE))
  miniStat(3, "NET PROFIT", shortSigned(rec.net), rec.net >= 0 and GREEN or RED)
  -- tooltips as label / value rows, money in coins, gains green and losses red
  local DIM = { 0.62, 0.62, 0.62 }
  local function money(c, sign)
    c = math.floor(tonumber(c) or 0)
    local s = ns.coins(math.abs(c))
    if sign then s = (c < 0 and "-" or "+") .. s end
    return s
  end
  local function gainColour(c) return (tonumber(c) or 0) >= 0 and GREEN or RED end
  local function note(t) return { t, nil, DIM } end
  -- realized gold only (Michael, 2026-12-10): your own loot sold here and what you still hold
  -- are shown under the line, never added to Made or Net profit
  local snipes, flips = (rec.snipeWins or 0) + (rec.snipeLosses or 0), (rec.flipWins or 0) + (rec.flipLosses or 0)
  local scoreRows = {
    { "Snipes sold to vendors", snipes .. "  (" .. money(rec.vendorProfit or 0, true) .. ")", nil, gainColour(rec.vendorProfit) },
    { "Flips sold here", flips .. "  (" .. money(rec.flipProfit or 0, true) .. ")", nil, flips > 0 and gainColour(rec.flipProfit) or nil },
    { "At a profit / loss", rec.wins .. " / " .. rec.losses },
    { "Made", money(made, true), nil, GREEN },
    { "Lost", "-" .. ns.coins(math.max(0, math.floor(lost))), nil, lost > 0 and RED or nil },
    { "Net profit", money(rec.net, true), nil, gainColour(rec.net) },
    { "Spent on deals", money(rec.spent or 0) },
  }
  if #rec.holdings > 0 then
    scoreRows[#scoreRows + 1] = { "Still holding (est.)", #rec.holdings .. "  (" .. money(rec.unrealized, true) .. ")", nil, gainColour(rec.unrealized) }
  end
  if (rec.income or 0) > 0 or (rec.ownLost or 0) > 0 then
    scoreRows[#scoreRows + 1] = { "Your own items sold", money(rec.ownNet or 0, true), nil, MINT }
  end
  scoreRows[#scoreRows + 1] = note("Net profit is only what Codex buys sold for, less what they cost. Holdings and your own items aren't in it.")
  scoreRows[#scoreRows + 1] = note("Click for your trade history.")
  local scoreHit = hit(cx, y + 23, 3 * (mw + 4) - 4, 29, "Flips and snipes", nil, function() view.marketMode = "trades"; P.open("market") end, "Scoreboard trades")
  scoreHit.tipRows = scoreRows
  -- this session's sniper: what it bought and its estimated profit (per hour in the tooltip: the
  -- tile is a quarter of the console wide, and "+12s 25c +1g 9s/h" didn't fit)
  local ss = A().snipeSession()
  local mins = math.floor(ss.run / 60)
  local runText = mins >= 60 and (math.floor(mins / 60) .. " h " .. (mins % 60) .. " min") or (mins .. " min")
  miniStat(4, "THIS SESSION", ss.buys > 0 and shortSigned(ss.est)
    or (ss.run > 0 and (ss.alerts .. (ss.alerts == 1 and " alert" or " alerts")) or "not run yet"),
    ss.buys > 0 and (ss.est >= 0 and GREEN or RED) or ns.C.light)
  local sessRows = {
    { "Running", runText .. (sn.on and "  (on now)" or "") },
    { "Searches", ns.thousands(ss.searches) .. (ss.perMin and ("  (" .. ss.perMin .. " a minute)") or "") },
    { "Deals found", ns.thousands(ss.alerts) .. "  (" .. ns.thousands(ss.checks) .. " checked)" },
    { "Bought", ss.buys > 0 and (ss.buys .. "  for " .. money(ss.spent)) or "nothing yet" },
  }
  if ss.buys > 0 then
    sessRows[#sessRows + 1] = { "Est. profit", money(ss.est, true), nil, gainColour(ss.est) }
    sessRows[#sessRows + 1] = { "Per hour", ss.perHour and money(ss.perHour, true) or "after a minute", nil, ss.perHour and gainColour(ss.perHour) or DIM }
    if ss.hitRate then sessRows[#sessRows + 1] = { "Deals bought", ss.hitRate .. "%" } end
    if ss.bestName then
      sessRows[#sessRows + 1] = { "Best buy", Q.plain(ss.bestName) .. "  " .. money(ss.bestEst, true), nil, gainColour(ss.bestEst) }
    end
  end
  if (ss.resting or 0) > 0 then
    sessRows[#sessRows + 1] = { "Resting", ss.resting .. (ss.resting == 1 and " item" or " items") .. " with no deal lately" }
  end
  if (ss.pauses or 0) > 0 then
    sessRows[#sessRows + 1] = { "Paused", ss.pauses .. (ss.pauses == 1 and " time" or " times") .. " (budget or gold)"
      .. (sn.paused and "  (now)" or ""), nil, sn.paused and ORANGE or nil }
  end
  sessRows[#sessRows + 1] = note("Estimates assume you resell at the deal's price.")
  local sessHit = hit(cx + 3 * (mw + 4), y + 23, mw, 29, "Sniper session", nil, nil, "Sniper session")
  sessHit.tipRows = sessRows

  -- 3. Column Header Bar + Graphical Deal Cards
  y = top + deckH + 66
  rect(x, y, w, 18, { 0.03, 0.05, 0.08, 0.94 }, "BORDER")
  rect(x, y + 17, w, 1, { ns.C.gold[1], ns.C.gold[2], ns.C.gold[3], 0.30 }, "ARTWORK")
  text("ITEM & SUPPLY" .. (#rows > 0 and ("  (" .. #rows .. (#rows == 1 and " deal)" or " deals)")) or ""), x + 10, y + 3, 220, "dim", ns.C.gold)
  text("PRICE vs WORTH", x + w - 490, y + 3, 160, "dim", ns.C.gold)
  text("PROFIT", x + w - 312, y + 3, 114, "dim", ns.C.gold, "RIGHT")
  text("BUY", x + w - 190, y + 3, 182, "dim", ns.C.gold, "CENTER")

  local listY = y + 20
  local listH = top + H - 2 - listY
  local rowH = 46
  if #rows == 0 then
    local deckH = math.min(132, listH - 30)
    surfaceDeck(x, listY + 4, w, deckH, ns.C.edge, false)
    local tall = deckH >= 120
    if tall then
      icon("INV_Misc_Coin_02", x + w / 2 - 16, listY + 18, 32)
      text("Nothing worth buying yet", x + 16, listY + 58, w - 32, "head", ns.C.gold, "CENTER")
    end
    local msg = curMin > 0
      and ("No deals worth at least " .. ns.money(curMin) .. " right now. Lower Min profit, Scan all, or start Snipe deals on Newest.")
      or "No deals in your prices yet. Scan all finds under-vendor and flip deals, or start Snipe deals on Newest."
    text(msg, x + 16, listY + (tall and 86 or 22), w - 32, "body", ns.C.dim, "CENTER", true)
    P.scene("market", x, listY + deckH + 8, w, listH - deckH - 12)
  else
    local fit = math.max(1, math.floor((listH - 26) / rowH))
    local first = math.max(0, math.min(offsets.deals or 0, math.max(0, #rows - fit)))
    offsets.deals = first
    if #rows > fit then
      wheelKey = "deals"
      wheelZone("deals", x, listY, w, fit * rowH + 26, fit, #rows)
    end
    for i = 1, fit do
      local d = rows[first + i]
      if not d then break end
      local ry = listY + (i - 1) * rowH
      local ch = rowH - 3
      local live = T().isLive(d.id)
      local b = T().buying[d.id]
      local ready = b and (b.stage == "ready" or b.stage == "confirm")
      local vendor = d.kind == "vendor"
      local accent = live and GREEN or (ready and ns.C.gold or (vendor and MINT or CYAN))

      -- Card frame + subtle vertical sheen + status bar
      rect(x, ry, w, ch, (live or ready) and { 0.05, 0.13, 0.10, 0.95 } or { 0.045, 0.068, 0.098, 0.93 })
      local rWash = take("rwash", function() return body:CreateTexture(nil, "BORDER") end)
      rWash:SetPoint("TOPLEFT", body, "TOPLEFT", x + 1, -(ry + 1))
      rWash:SetSize(w - 2, 18)
      ns.fade(rWash, "VERTICAL", accent[1], accent[2], accent[3], 0.0, (live or ready) and 0.14 or 0.05)
      local edgeCol = (live or ready) and { accent[1], accent[2], accent[3], 0.65 } or { 0.20, 0.28, 0.36, 0.55 }
      rect(x, ry, w, 1, edgeCol, "BORDER")
      rect(x, ry + ch - 1, w, 1, edgeCol, "BORDER")
      rect(x + w - 1, ry, 1, ch, edgeCol, "BORDER")
      rect(x, ry, 3, ch, accent, "ARTWORK")

      -- Col 1: Quality-rimmed icon, Name, VENDOR/FLIP + LIVE + Supply
      framedIcon(d.id, itemIcon(d.id), x + 10, ry + 7, 28)
      local col1W = math.max(150, w - 504)
      local name = Q.plain(d.name)
      text(name, x + 46, ry + 5, col1W - 44, "body", live and ns.C.gold or ns.C.light)
      pill(vendor and "VENDOR" or "FLIP", x + 46, ry + 23, 56, vendor and MINT or CYAN)
      local sx = x + 106
      local cf = not vendor and d.conf and T().CONFIDENCE[d.conf]
      if cf then
        pill(cf[1], sx, ry + 23, 46, cf[2])
        hit(sx, ry + 23, 46, 16, cf[3], "Score " .. (d.confScore or 0) .. ": " .. table.concat(d.confWhy or {}, ", ") .. ".")
        sx = sx + 50
      end
      if live then
        pill("LIVE", sx, ry + 23, 38, GREEN)
        sx = sx + 42
      end
      local stale = d.at and (now() - d.at > 600)
      local vol = A().volume(d.id); if vol and vol < 0.05 then vol = nil end
      local sup = (d.source and "Auctionator" or (ns.thousands(d.n) .. " listed"))
        .. (vol and ("  ~" .. volShort(vol) .. " sold/day") or "")
        .. (d.at and not live and ("  " .. A().age(d.at)) or "") .. (d.shared and not live and "  (shared)" or "")
      text(sup, sx, ry + 25, math.max(40, x + col1W - sx + 2), "dim", stale and ORANGE or ns.C.dim)
      if vol then
        hit(sx, ry + 23, math.max(40, x + col1W - sx + 2), 16, "Sold a day (estimate)", VOL_TIP)
      end

      -- Col 2: Side-by-side Listed vs Target + Visual Margin Meter
      local c2x = x + w - 490
      local pay = b and b.commodity == false and b.stage == "ready" and b.unit or d.low
      text("Pay " .. money(pay), c2x, ry + 4, 172, "small", ns.C.light)
      text((vendor and "Vendor " or "Usual ") .. money(d.worth), c2x, ry + 18, 172, "small", vendor and MINT or ns.C.gold)
      local margin = d.worth > 0 and math.max(0.06, math.min(1, (d.worth - pay) / d.worth)) or 0.5
      bar(c2x, ry + 34, 162, 5, margin, vendor and MINT or CYAN)

      -- Col 3: Profit + ROI % / Stack Caps / Separate Lots
      local amount, qty, exact, lots = T().potential(d)
      local c3x = x + w - 312
      text("+" .. ns.money(amount), c3x, ry + 4, 114, "body", GREEN, "RIGHT")
      if b and b.commodity and b.stage == "ready" and (b.fullQty or 0) > 1 then
        proBtn("1", c3x + 2, ry + 21, 24, 18, "pill", function() T().setDealQty(d.id, "one") end,
          { label = "Buy 1 " .. d.name, lit = b.qty == 1, tip = "Buy 1", tipText = "Buy just one." })
        proBtn("1/2", c3x + 28, ry + 21, 32, 18, "pill", function() T().setDealQty(d.id, "half") end,
          { label = "Buy half " .. d.name, lit = b.qty == math.max(1, math.floor(b.fullQty / 2)) and b.qty ~= 1 and b.qty ~= b.fullQty,
            tip = "Buy half", tipText = "Buy half of them (" .. math.max(1, math.floor(b.fullQty / 2)) .. "), the cheapest first." })
        proBtn("All " .. b.fullQty, c3x + 62, ry + 21, 52, 18, "pill", function() T().setDealQty(d.id, "all") end,
          { label = "Buy all " .. d.name, lit = b.qty == b.fullQty, tip = "Buy all",
            tipText = "Buy all " .. b.fullQty .. " listed under " .. ns.money(b.limit) .. " each: each one still makes a profit." })
      else
        local note = not exact and ("+" .. d.pct .. "% each")
          or (lots and lots > 1 and (lots .. " separate lots") or (qty .. " under limit" .. ((tonumber(d.pct) or 0) >= 1 and (" (+" .. d.pct .. "%)") or "")))
        text(note, c3x - 8, ry + 23, 122, "dim", (lots and lots > 1) and ns.C.gold or ns.C.dim, "RIGHT")
      end

      -- Hover / Chart click target across item + price area
      hit(x + 6, ry + 2, w - 200, ch - 4, d.name, dealTip(d), function() chartItem(d.id) end, "Chart " .. d.name)

      -- Col 4: Sleek Action Buttons (Primary Deal + Pin Watch + Live Refresh/Cancel + Hide)
      local c4x = x + w - 196
      local btnStyle = ready and "emerald" or ((not b or b.stage == "none") and "gold" or "ghost")
      proBtn(T().dealLabel(d.id), c4x, ry + 9, 120, 25, btnStyle, function()
        local x2 = T().buying[d.id]
        if not x2 or x2.stage == "none" then T().check(d) else T().buy(d.id) end
      end, { label = "Deal " .. d.name, enabled = not A().scanning()
          and (not b or b.stage == "ready" or b.stage == "confirm" or b.stage == "none"),
        lit = ready, tip = d.name, tipText = dealTip(d) })
      local watched = T().isWatched and T().isWatched(d.id)
      proBtn("*", c4x + 123, ry + 9, 21, 25, watched and "gold" or "ghost", function()
        T().toggleWatch(d.id, d.name, not watched)
      end, { label = (watched and "Unwatch " or "Watch ") .. d.name, lit = watched,
        tip = watched and "Pinned to Watch list" or "Pin to Watch list",
        tipText = "Starred (*) items come first on the sniper's watch list." })
      local inLock = b and (b.stage == "pricing" or b.stage == "confirm")
      proBtn(inLock and "X" or "R", c4x + 147, ry + 9, 21, 25, inLock and "danger" or "ghost", function()
        if inLock then T().cancelBuy(d.id) else T().check(d) end
      end, { label = (inLock and "Cancel " or "Refresh ") .. d.name, enabled = A().isOpen() and (not b or (b.stage ~= "search" and b.stage ~= "buying" and b.stage ~= "buyingItem")),
        tip = inLock and "Cancel purchase" or "Refresh price now",
        tipText = inLock and "Cancels this unconfirmed commodity lock." or "Re-queries the exact live listings and price for this item right now." })
      local hidden = T().isHidden(d.id)
      proBtn(hidden and "+" or "x", c4x + 171, ry + 9, 21, 25, "ghost", function()
        T().hide(d.id, not hidden); A().retarget(view.deals)
      end, { label = (hidden and "Unhide " or "Hide ") .. d.name,
        tip = hidden and "Unhide item" or "Hide item", tipText = "Leave this item out of Deals, Quick Sell and the sniper." })
    end

    -- Footer bar: Pager on left, Hidden toggle on right
    local fy = listY + math.min(#rows, fit) * rowH + 2
    if #rows > fit then
      proBtn("<", x, fy, 26, 21, "ghost", function() offsets.deals = math.max(0, first - fit) end,
        { label = "Previous deals", enabled = first > 0 })
      proBtn(">", x + 30, fy, 26, 21, "ghost", function() offsets.deals = first + fit end,
        { label = "Next deals", enabled = first + fit < #rows })
      text((first + 1) .. "-" .. math.min(#rows, first + fit) .. " of " .. #rows .. "  (mouse wheel scrolls)",
        x + 64, fy + 4, w - 220, "dim", ns.C.dim)
    end
  end

  local nHidden = T().hiddenCount()
  if nHidden > 0 or view.hidden then
    local fy = top + H - 24
    proBtn(view.hidden and "Hide hidden" or ("Show hidden (" .. nHidden .. ")"), x + w - 148, fy, 148, 21, "pill",
      function() view.hidden = not view.hidden end,
      { label = view.hidden and "Hide hidden" or "Show hidden", lit = view.hidden })
  end
end

----------------------------------------------------------------------------
-- Selling
----------------------------------------------------------------------------

local OWNED_STATES = { undercut = { "UNDERCUT", RED }, cheapest = { "CHEAPEST", GREEN }, sold = { "SOLD", { 1, 0.82, 0 } } }
local PRICING_TIPS = {
  "Post just under the cheapest listing that isn't yours.",
  "Undercut, but never under 80% of the usual price: when someone dumps, you wait for the market to come back.",
  "Post at the usual price (two days of history or more): slower, but full price.",
}

-- The tooltip of a Quick Sell row: where its price comes from and what you keep.
local function sellTip(row, s, net)
  local l = s.live
  local out = {}
  if s.blocked then out[#out + 1] = s.blocked end
  if l then
    local secs = math.max(0, math.floor((GetTime and GetTime() or 0) - (l.at or 0)))
    out[#out + 1] = "Checked live " .. (secs < 60 and "just now" or (math.floor(secs / 60) .. " min ago"))
  end
  if s.low then out[#out + 1] = "Cheapest listing: " .. ns.money(s.low) .. (s.n and s.n > 0 and (" (" .. ns.thousands(s.n) .. " listed)") or "") end
  if s.skipped then
    out[#out + 1] = "Passed over a lone listing of " .. s.skipped.qty .. " at " .. ns.money(s.skipped.price)
      .. ": it's far under the rest, so you undercut " .. ns.money(s.base) .. " instead."
  end
  if s.matched then out[#out + 1] = "You're already the cheapest at " .. ns.money(s.base) .. ": this matches your own price instead of undercutting it." end
  if s.usual then out[#out + 1] = "Usual price: " .. ns.money(s.usual) end
  if s.vendor then out[#out + 1] = "A vendor pays " .. ns.money(s.vendor) .. " each (" .. ns.money(s.vendor * row.count) .. " for all)" end
  if net then
    out[#out + 1] = "Post " .. row.count .. " at " .. ns.money(s.price) .. ": " .. ns.money(net.gross) .. ", less the 5% cut "
      .. ns.money(net.cut) .. (net.deposit and (" and the deposit " .. ns.money(net.deposit)) or "") .. " = " .. ns.money(net.net) .. " to you"
  end
  if s.paid then out[#out + 1] = "You paid " .. ns.money(s.paid) .. " each" end
  if s.mode ~= "under" then out[#out + 1] = "Pricing: " .. (s.mode == "smart" and "Smart" or "Usual") end
  return table.concat(out, "\n")
end

function pages.selling(W, top, H)
  local db = ns.db()
  local rw = 250
  local lw = W - 48 - rw
  local x, rx = 16, 16 + lw + 16
  local sellUsed
  local live = T().liveFirst()
  local clock = GetTime and GetTime() or now()
  if live and A().isOpen() and (view.sellChecked ~= shows or clock - (view.sellAutoAt or 0) > 5) then
    view.sellChecked, view.sellAutoAt = shows, clock
    ns.after(0.1, function() if P.shown() and P.page() == "selling" then T().checkBagPrices() end end)
  end
  -- 1. settings console
  surfaceDeck(x, top, lw, 54, ns.C.gold, true)
  local y1 = top + 6
  local cuts, cutLit = {}, nil
  for i, e in ipairs(T().UNDERCUTS) do cuts[i] = e[1]; if e[2] == T().undercut()[2] then cutLit = i end end
  text("Undercut", x + 8, y1 + 4, 54, "dim", ns.C.gold)
  proPills(x + 62, y1, 156, 20, cuts, cutLit, function(i) db.auctionUndercut = T().UNDERCUTS[i][2] end, "Undercut ")
  local durs, durLit = {}, nil
  for i, e in ipairs(T().DURATIONS) do durs[i] = e[1]; if e[2] == T().duration() then durLit = i end end
  text("Post for", x + 226, y1 + 4, 50, "dim", ns.C.gold)
  proPills(x + 278, y1, lw - 286, 20, durs, durLit, function(i) db.auctionDuration = T().DURATIONS[i][2] end, "Post for ")
  local y2 = top + 30
  local modes, modeLit = {}, nil
  for i, e in ipairs(T().PRICINGS) do modes[i] = e[1]; if e[2] == T().pricing() then modeLit = i end end
  text("Price", x + 8, y2 + 3, 54, "dim", ns.C.gold)
  proPills(x + 62, y2, 186, 19, modes, modeLit, function(i) db.auctionPricing = T().PRICINGS[i][2] end, "Pricing ", PRICING_TIPS)
  proBtn(live and "Live check on" or "Live check off", x + 256, y2, 104, 19, "pill", function()
    db.auctionNoLiveCheck = live and true or nil
  end, { label = "Live check", lit = live, tip = "Live price check",
    tipText = "On: Quick Sell searches what's listed right now before a post (your own listings left out), so you never undercut yourself or an old price. Off: it posts at the last price seen." })
  proBtn(T().skipLone() and "Skip lone" or "Beat all", x + 364, y2, lw - 372, 19, "pill", function()
    db.auctionKeepLone = T().skipLone() and true or nil
  end, { label = "Skip lone listings", lit = T().skipLone(), tip = "Lone cheap listings",
    tipText = "Skip lone: a few listed far under the rest (30% or more) are passed over, and you undercut the real price. Beat all: always undercut the very cheapest." })

  -- 2. what your bags are worth, and Post next
  local rows = T().sellable(false, view.hidden)
  local gross, keep, vend, posts = 0, 0, 0, 0
  for _, row in ipairs(rows) do
    if not row.sell.blocked and not row.kept then
      local n = T().sellNet(row, row.sell)
      if n then gross, keep, vend, posts = gross + n.gross, keep + n.net, vend + n.vendor, posts + 1 end
    end
  end
  local y = top + 58
  surfaceDeck(x, y, lw, 52, GREEN, false)
  local nextRow = T().nextPost()
  local aw = 176
  local cw = lw - aw - 20
  local mw = math.floor((cw - 8) / 3)
  local function miniStat(i, titleS, valS, col, tip)
    local sx = x + 8 + (i - 1) * (mw + 4)
    P.cell(sx, y + 6, mw, 40)
    rect(sx, y + 6, 2, 40, col, "ARTWORK")
    text(titleS, sx + 6, y + 9, mw - 8, "dim", ns.C.dim)
    text(valS, sx + 6, y + 24, mw - 8, "body", col)
    hit(sx, y + 6, mw, 40, titleS, tip)
  end
  miniStat(1, "SELLS FOR (" .. posts .. (posts == 1 and " ITEM)" or " ITEMS)"), ns.money(gross), ns.C.gold,
    "What the items you could post sell for at their Quick Sell prices.")
  miniStat(2, "YOU GET", ns.money(keep), MINT, "What reaches your mailbox: the sale price less the AH's 5% cut and the deposits.")
  miniStat(3, keep >= vend and "MORE THAN A VENDOR" or "LESS THAN A VENDOR", signed(keep - vend), keep >= vend and GREEN or RED,
    "A vendor would pay " .. ns.money(vend) .. " for the same items.")
  local checking = nextRow and T().needsCheck(nextRow)
  local nextLabel = nextRow and ((checking and (T().sellChecking(nextRow.id) and "Checking price" or "Check price") or "Post next")
    .. "\n" .. nextRow.count .. " " .. Q.plain(nextRow.name) .. ", " .. ns.money(nextRow.sell.price) .. " each") or "Nothing to post"
  local nb = proBtn(nextLabel, x + lw - aw - 8, y + 6, aw, 40, nextRow and (checking and "gold" or "emerald") or "ghost",
    function() T().postNext() end,
    { label = "Post next", enabled = nextRow ~= nil and T().available(), lit = nextRow ~= nil, tip = "Post next",
      tipText = "Posts the most valuable item in the list; click again for the next one. With Live check on, an item whose price isn't fresh is searched first and the next click posts it." })
  if nb.fs.SetWordWrap then nb.fs:SetWordWrap(true) end

  -- 2b. the relist run: returned auctions in your bags, one click each
  y = y + 56
  local rl = T().relistSummary()
  if rl.n > 0 or rl.vendor > 0 then
    surfaceDeck(x, y, lw, 34, CYAN, false)
    local nr = rl.next
    local head = rl.n > 0 and (rl.n .. (rl.n == 1 and " RETURNED AUCTION" or " RETURNED AUCTIONS") .. " TO RELIST") or "RETURNED AUCTIONS"
    text(head, x + 10, y + 4, lw - aw - 30, "dim", CYAN)
    local sub
    if rl.n > 0 then
      sub = "Back from the auction house. Relisted at today's price: " .. ns.money(rl.value) .. ", you get about " .. ns.money(rl.net) .. "."
    else sub = "" end
    if rl.vendor > 0 then
      sub = sub .. (sub ~= "" and " " or "") .. rl.vendor .. (rl.vendor == 1 and " is" or " are") .. " worth more to a vendor now: left out."
    end
    text(sub, x + 10, y + 18, lw - aw - 30, "small", ns.C.dim)
    local rcheck = nr and T().needsCheck(nr)
    local rlabel = nr and ((rcheck and (T().sellChecking(nr.id) and "Checking price" or "Check price") or "Relist next")
      .. ": " .. Q.plain(nr.name)) or "Nothing to relist"
    proBtn(rlabel, x + lw - aw - 8, y + 6, aw, 22, nr and (rcheck and "gold" or "emerald") or "ghost",
      function() T().relistNext() end,
      { label = "Relist next", enabled = nr ~= nil and T().available(), lit = nr ~= nil, tip = "Relist next",
        tipText = "Posts the next auction that came back to you (expired, or cancelled after an undercut), the most valuable first, at the price Quick Sell sets from what's listed now. One click each; with Live check on, an item whose price isn't fresh is searched first. Key binding: Esc > Options > Keybindings > AddOns." })
    y = y + 38
  end

  -- 3. rows
  local done, left, waiting = T().sellCheckState()
  rect(x, y, lw, 18, { 0.03, 0.05, 0.08, 0.94 }, "BORDER")
  rect(x, y + 17, lw, 1, { ns.C.gold[1], ns.C.gold[2], ns.C.gold[3], 0.30 }, "ARTWORK")
  text("ITEM", x + 10, y + 3, 160, "dim", ns.C.gold)
  local pcx = x + lw - 280
  text("PRICE EACH / YOU GET", pcx, y + 3, 150, "dim", ns.C.gold)
  if left > 0 then
    text("Checking live " .. done .. " / " .. (done + left), x + lw - 136, y + 3, 128, "dim", CYAN, "RIGHT")
  end
  y = y + 20
  if #rows == 0 then
    text("Nothing priced to sell in your bags yet. Reprice bags (top right) prices what you carry.", x + 8, y + 8, lw - 16, "small", ns.C.dim, nil, true)
  else
    sellUsed = list("selling", rows, x, y, lw, 40, top + H - 2 - y, function(row, ix, iy, iw)
      local s = row.sell
      local net = not s.blocked and T().sellNet(row, s) or nil
      local key, label, color, short = T().status(row.id, s)
      local accent = s.blocked and RED or (s.loss and ORANGE or color)
      rect(ix, iy, 3, 37, accent, "ARTWORK")
      framedIcon(row.id, row.icon or itemIcon(row.id), ix + 10, iy + 5, 28)
      local nameW = pcx - ix - 54
      text(Q.plain(row.name) .. (row.count > 1 and ("  x" .. row.count) or ""), ix + 46, iy + 3, nameW, "body")
      -- the item's own tooltip with the Codex's price lines, and how Quick Sell priced it
      itemHit(ix + 6, iy, nameW + 44, 20, row, sellTip(row, s, net) .. "\nClick to see its price chart.",
        function() chartItem(row.id) end, "Chart " .. row.name)
      local tx = ix + 46
      local function tag(t, tw, col, tipT, tipX)
        if tx + tw > pcx - 6 then return end
        pill(t, tx, iy + 21, tw, col)
        hit(tx, iy + 21, tw, 16, tipT, tipX)
        tx = tx + tw + 4
      end
      tag(short or label, 74, color, label, "What the market says about selling it now.")
      if row.kept then
        tag("NEEDED", 56, ORANGE, "Your guide needs these",
          (row.needFor ~= "" and row.needFor or "Your guide") .. " needs " .. row.need .. ": Post asks first, then posts them all.")
      elseif row.need then
        tag("KEEP " .. row.need, 64, CYAN, "Kept back",
          "You carry " .. row.have .. "; " .. (row.needFor ~= "" and row.needFor or "your guide") .. " needs " .. row.need .. ", so Quick Sell posts the other " .. row.count .. ".")
      end
      if row.relist then tag("RELIST", 46, CYAN, "Relist", "You cancelled this one after it was undercut: post it again.") end
      if s.live then tag("LIVE", 34, GREEN, "Live price", "Checked against what's listed right now.")
      elseif T().sellChecking(row.id) then tag(waiting == row.id and "..." or "QUEUED", 46, CYAN, "Checking", "A live price check is on its way.")
      elseif live then tag("OLD PRICE", 64, ORANGE, "Price from the last scan", "Not checked live yet: Post searches it first, then the next click posts it.") end
      local vol = A().volume(row.id); if vol and vol < 0.05 then vol = nil end
      if vol then tag("~" .. volShort(vol) .. "/DAY", 58, ns.C.light, "Sold a day: about " .. volShort(vol), VOL_TIP) end
      if s.matched then tag("YOURS", 44, GREEN, "Your price", "You're already the cheapest: it matches your own listing.") end
      if s.skipped then tag("LONE", 38, ORANGE, "Lone listing passed over", sellTip(row, s, nil)) end
      -- price each, and what reaches your mailbox
      local pw = 146
      if s.blocked then
        text("Vendor pays more", pcx, iy + 3, pw, "small", RED)
        text(ns.money(s.vendor) .. " each at a vendor", pcx, iy + 18, pw, "dim", RED)
      else
        text(ns.money(s.price) .. " each" .. (s.custom and " (your price)" or ""), pcx, iy + 3, pw, "small", s.custom and ns.C.gold or ns.C.light)
        if net then
          local col = net.gain < 0 and RED or (s.loss and ORANGE or MINT)
          text("you get " .. ns.money(net.net), pcx, iy + 18, pw, "dim", col)
        end
        if s.low and s.low > 0 then
          bar(pcx, iy + 32, pw - 10, 3, math.max(0.05, math.min(1, s.price / math.max(s.usual or s.low, s.low, s.price))), accent)
        end
      end
      if net then
        hit(pcx, iy, pw, 36, "Price for " .. Q.plain(row.name), (row.count > 1 and (row.count .. " at " .. ns.money(s.price) .. " each sell for " .. ns.money(net.gross) .. ".\n") or "")
          .. "You get " .. ns.money(net.net) .. " after the AH's 5% cut (" .. ns.money(net.cut) .. ") and the deposit (" .. ns.money(net.deposit) .. ")."
          .. (net.vendor > 0 and ("\nA vendor pays " .. ns.money(net.vendor) .. ": " .. (net.gain >= 0 and (signed(net.gain) .. " more here.") or (ns.money(-net.gain) .. " more at the vendor."))) or "")
          .. "\nClick to check what's listed right now.",
          function() if A().isOpen() then T().checkSellPrices({ row.id }, true) end end, "Refresh " .. row.name)
      end
      -- buttons: lower / raise, Post, hide
      local bx = ix + iw - 128
      if s.custom then
        proBtn("Auto", bx - 38, iy + 8, 34, 24, "ghost", function() T().nudge(row.id, nil) end,
          { label = "Reset " .. row.name, tip = "Auto price", tipText = "Back to the Quick Sell price." })
      end
      proBtn("-", bx, iy + 8, 18, 24, "ghost", function() T().nudge(row.id, -1) end,
        { label = "Lower " .. row.name, enabled = not s.blocked, tip = "Lower the price", tipText = "5% less each click. It never goes under what a vendor pays." })
      proBtn("+", bx + 20, iy + 8, 18, 24, "ghost", function() T().nudge(row.id, 1) end,
        { label = "Raise " .. row.name, enabled = not s.blocked, tip = "Raise the price", tipText = "5% more each click." })
      local armed = T().armed("post:" .. row.id)
      local needs = T().needsCheck(row)
      local checkingRow = T().sellChecking(row.id)
      local plabel = s.blocked and "Vendor" or (needs and (checkingRow and "..." or "Check") or (armed and "Sure?" or (row.kept and "Post all" or "Post")))
      proBtn(plabel, bx + 42, iy + 8, 60, 24, s.blocked and "ghost" or (needs and "gold" or (armed and "danger" or (row.kept and "ghost" or "emerald"))),
        function() T().post(row) end,
        { label = "Post " .. row.name, enabled = not s.blocked and T().available(), lit = armed,
          tip = s.blocked and "Sell it to a vendor" or (needs and "Check, then post" or "Post"),
          tipText = s.blocked and ("A vendor pays " .. ns.money(s.vendor) .. " each, more than you'd get on the AH after its 5% cut.")
            or needs and "Searches what's listed now; click again to post at that price."
            or ("Posts " .. row.count .. " at " .. ns.money(s.price) .. " each" .. (net and (": you get " .. ns.money(net.net)) or "") .. ".") })
      local hidden = T().isHidden(row.id)
      proBtn(hidden and "+" or "x", bx + 104, iy + 8, 20, 24, "ghost", function() T().hide(row.id, not hidden) end,
        { label = (hidden and "Unhide " or "Hide ") .. row.name, tip = hidden and "Show it again" or "Hide it", tipText = "Leave it out of Quick Sell and Deals." })
    end)
  end
  -- the footer shares the pager's line (right side), else sits under the rows
  local paged = #rows > 0 and (sellUsed or 0) % 40 ~= 0
  local fy = #rows == 0 and (y + 30) or (paged and (y + sellUsed - 24) or (y + (sellUsed or 0) + 2))
  local n = T().hiddenCount()
  if n > 0 or view.hidden then
    proBtn(view.hidden and "Hide hidden" or ("Show hidden (" .. n .. ")"), x + lw - 278, fy, 150, 21, "pill", function() view.hidden = not view.hidden end,
      { label = view.hidden and "Hide hidden" or "Show hidden", lit = view.hidden })
  end
  local unpriced = #T().sellable(true, false) - #T().sellable(false, false)
  if unpriced > 0 then
    proBtn("Scan my bags (" .. unpriced .. ")", x + lw - 120, fy, 120, 21, "gold", function()
      local k = T().checkBagPrices()
      if k == 0 then k = A().scanBags() end
      ns.sayAs("auction", "Searching " .. k .. " items from your bags.")
    end, { label = "Scan my bags", tip = "Scan my bags", tipText = unpriced .. " more " .. (unpriced == 1 and "has" or "have") .. " no price yet: this searches them." })
  end

  -- 4. your auctions
  local mine = T().mine
  card(rx, top, rw, H, "YOUR AUCTIONS")
  button(mine.checking and "Checking..." or "Check undercuts", rx + 12, top + 32, 150, function() T().checkUndercuts() end,
    { label = "Check undercuts", enabled = not mine.checking and #mine.list > 0, tip = "Check undercuts",
      tipText = "Searches each item you have listed for the cheapest listing that isn't yours." })
  button("Refresh", rx + 168, top + 32, rw - 180, function() T().queryOwned() end, { label = "Refresh auctions" })
  local under = T().undercutCount()
  local worth = 0
  for _, row in ipairs(mine.list) do if not row.sold then worth = worth + (row.unit or 0) * (row.qty or 1) end end
  text(#mine.list == 0 and (mine.at and "You have nothing listed." or "Reading your auctions...")
    or (#mine.list .. " listed, " .. ns.money(worth) .. (under > 0 and (", " .. under .. " undercut") or "")), rx + 12, top + 62, rw - 24, "small",
    under > 0 and RED or ns.C.light)
  local oy = top + 80
  if under > 0 then
    local armedW = T().cancelUndercutArmed()
    proBtn((armedW and "Cancel next undercut (" or "Cancel undercut (") .. under .. ")", rx + 12, oy, rw - 24, 22, armedW and "danger" or "gold",
      function() T().cancelNextUndercut() end,
      { label = "Cancel undercut", lit = armedW, tip = "Cancel undercut auctions",
        tipText = "One click per auction, the most valuable first: the first click arms it, then each click cancels the next. The deposit is lost and the item comes back by mail, tagged RELIST in Quick Sell." })
    oy = oy + 28
  end
  list("mine", mine.list, rx + 6, oy, rw - 12, 38, top + H - 46 - oy, function(row, ix, iy, iw)
    text(Q.plain(row.qty .. " x " .. row.name), ix + 6, iy + 4, iw - 80, "small")
    local state, cheapest = T().ownedState(row)
    local st = state and OWNED_STATES[state]
    local sub = row.unit and ("yours " .. ns.money(row.unit)) or ""
    if state == "undercut" or state == "cheapest" then sub = sub .. ", cheapest " .. ns.money(cheapest) end
    text(sub, ix + 6, iy + 20, iw - 150, "dim", ns.C.dim)
    if st then pill(st[1], ix + iw - 146, iy + 18, 76, st[2]) end
    if not row.sold then
      local armed = T().armed("cancel:" .. row.auction)
      button(armed and "Sure?" or "Cancel", ix + iw - 66, iy + 8, 62, function() T().cancel(row) end,
        { label = "Cancel " .. row.name, lit = armed, tip = "Cancel", tipText = "Two clicks. The deposit is lost; the item comes back by mail." })
    end
  end)
  do -- the room under a short list
    local used = oy + math.max(1, #mine.list) * 40
    P.scene("gavel", rx, used, rw, top + H - 26 - used)
  end
  text("A cancelled auction loses its deposit.", rx + 12, top + H - 22, rw - 24, "dim", ns.C.dim)
end

----------------------------------------------------------------------------
-- Shopping: the crafting shopping list (AuctionShop.lua)
----------------------------------------------------------------------------

local function shopAdd(textIn, asItem)
  local Sp = ns.auctionShop
  local ok, e = Sp.add(textIn, view.shopCount or 1, asItem)
  if ok then
    ns.sayAs("auction", "Shopping list: " .. e.n .. " x " .. e.name
      .. (e.kind == "recipe" and (" (" .. Sp.profName(e.prof) .. " recipe)") or " (to buy as it is)") .. ".")
    view.shopText = ""
    if shopBox then shopBox:SetText(""); shopBox:ClearFocus() end
    if view.shopSource ~= "all" then view.shopSource = "mine" end
  else
    ns.sayAs("auction", e)
  end
end

local function makeShopBox()
  local ok, eb = pcall(CreateFrame, "EditBox", "LevelingCodexAHShopBox", body, "InputBoxTemplate")
  if not ok or not eb then eb = CreateFrame("EditBox", "LevelingCodexAHShopBox", body) end
  eb:SetAutoFocus(false)
  eb:SetSize(160, 22)
  eb:SetScript("OnTextChanged", function(self, user)
    view.shopText = self:GetText() or ""
    if user then P.refresh() end
  end)
  eb:SetScript("OnEnterPressed", function(self)
    local Sp = ns.auctionShop
    local t = self:GetText() or ""
    local first = Sp.find(t, 1)[1]
    shopAdd(first and first.name or t, first == nil)
    P.refresh()
  end)
  eb:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
  shopBox = eb
  ns.art.dressEdit(eb)
  -- Shift-clicking an item while the box has focus puts its name in the box
  local function took(link)
    if type(link) == "string" and shopBox:IsVisible() and shopBox:HasFocus() then
      shopBox:SetText(link:match("%[(.-)%]") or link)
      P.refresh()
    end
  end
  if type(hooksecurefunc) == "function" then
    if type(ChatEdit_InsertLink) == "function" then pcall(hooksecurefunc, "ChatEdit_InsertLink", took) end
    if type(ChatFrameUtil) == "table" and type(ChatFrameUtil.InsertLink) == "function" then
      pcall(hooksecurefunc, ChatFrameUtil, "InsertLink", took)
    end
  end
end

-- A small box for a number you type (the shopping page's skill and budget): Enter keeps it.
-- Shown only while the page draws it (codexWant), kept while you type.
local function numBox(key, x, y, w, value, onCommit, tipTitle, tipText)
  local eb = numBoxes[key]
  if not eb then
    local name = "LevelingCodexAH" .. key .. "Box"
    local ok, b = pcall(CreateFrame, "EditBox", name, body, "InputBoxTemplate")
    if not ok or not b then b = CreateFrame("EditBox", name, body) end
    b:SetAutoFocus(false)
    b:SetSize(w, 20)
    b:SetMaxLetters(6)
    b:SetJustifyH("CENTER")
    b:SetScript("OnEnterPressed", function(self)
      local v = tonumber((self:GetText() or ""):match("%d+%.?%d*") or "")
      self:ClearFocus()
      if v and self.codexCommit then self.codexCommit(v) end
      P.refresh()
    end)
    b:SetScript("OnEscapePressed", function(self) self:ClearFocus(); P.refresh() end)
    b:SetScript("OnEnter", ns.art.showTip)
    b:SetScript("OnLeave", ns.art.hideTip)
    numBoxes[key] = b
    eb = b
  end
  eb.codexCommit, eb.tipTitle, eb.tipText = onCommit, tipTitle, tipText
  eb.codexWant = true
  ns.art.dressEdit(eb)
  eb:ClearAllPoints()
  eb:SetPoint("TOPLEFT", body, "TOPLEFT", x, -y)
  eb:SetWidth(w)
  if not eb:HasFocus() and eb:GetText() ~= tostring(value) then eb:SetText(tostring(value)) end
  eb:Show()
  return eb
end

-- Money without the copper once it's a gold or more: "14g 54s", "77s 22c".
local function shortMoney(c)
  c = math.floor(tonumber(c) or 0)
  if c >= 10000 then
    local g, sv = math.floor(c / 10000), math.floor((c % 10000) / 100)
    return sv > 0 and (ns.thousands(g) .. "g " .. sv .. "s") or (ns.thousands(g) .. "g")
  end
  return ns.money(c)
end

-- Tooltip rows for a list of { name, n, vendor }: one per item, vendor items marked.
local function itemRows(items, most)
  most = most or 14
  local rows = {}
  for i, it in ipairs(items) do
    if i > most then
      rows[#rows + 1] = { "... and " .. (#items - most) .. " more" }
      break
    end
    rows[#rows + 1] = { Q.plain(it.name), it.n .. (it.vendor and " (vendor)" or ""), nil, it.vendor and CYAN or nil }
  end
  return rows
end

local function shopRowTip(r, Sp)
  local out = {}
  out[#out + 1] = "For: " .. (r.forText ~= "" and r.forText or "your list")
  out[#out + 1] = "Need " .. r.need .. ", have " .. r.have .. ": " .. r.bags .. " in your bags"
    .. (Sp.countBank() and (", " .. r.bank .. " in your bank") or "") .. (Sp.countAlts() and (", " .. r.alts .. " on other characters") or "")
  if (r.mail or 0) > 0 then out[#out + 1] = r.mail .. " bought here and waiting in your mailbox: they count as yours." end
  if #(r.altWho or {}) > 0 then out[#out + 1] = "Other characters: " .. table.concat(r.altWho, ", ") end
  if r.via then out[#out + 1] = "Made into " .. r.via .. " first." end
  if r.vendor then out[#out + 1] = "Supply vendors sell it: the vendor card offers it at the next one you visit." end
  if r.price then out[#out + 1] = "Cheapest listing now: " .. ns.money(r.price) .. (r.usual and r.usual ~= r.price and (" (" .. ns.money(r.usual) .. " on a usual day)") or "") end
  local lim = Sp.limit(r)
  if lim < Sp.MAX_UNIT and not r.vendor then
    out[#out + 1] = "Buys only listings up to " .. ns.money(lim) .. " each: the cheapest now plus " .. Sp.pay()[1] .. " (Pay up to)."
  end
  return table.concat(out, "\n")
end

function pages.shopping(W, top, H)
  local Sp = ns.auctionShop
  if not Sp then
    text("The shopping list didn't load.", 16, top, W - 32, "small", RED)
    return
  end
  local db = ns.db()
  for _, b in pairs(numBoxes) do b.codexWant = nil end
  local rw = 250
  local lw = W - 48 - rw
  local x, rx = 16, 16 + lw + 16
  -- sources: everything, each learned profession route, your own list
  local sources = Sp.sources()
  local src = view.shopSource or "all"
  local found
  for _, s in ipairs(sources) do if s.key == src then found = s end end
  if not found then src, found = "all", sources[1] end
  view.shopSource = src
  local mode = Sp.mode()
  local prof = found.prof
  -- a budget is spent on one profession: Everything and My list shop to your caps meanwhile
  if mode == "budget" and not prof then mode = "cap" end
  local cache = {}
  local rows = Sp.rows(src, nil, cache)
  if mode ~= Sp.mode() then rows = Sp.rows(src, "cap", cache) end
  local t = Sp.totals(rows)
  local target = prof and Sp.targetFor(prof, mode, cache)
  -- once a visit: search what has no price yet, so the totals fill in
  if A().isOpen() and view.shopSearched ~= shows then
    view.shopSearched = shows
    local names = {}
    for _, r in ipairs(rows) do
      if r.buy > 0 and not r.vendor and not r.price and #names < 15 then names[#names + 1] = r.name end
    end
    if #names > 0 then ns.after(0.2, function() if A().isOpen() then A().searchNames(names) end end) end
  end

  -- 1. what to shop for, how far, how much to pay
  surfaceDeck(x, top, lw, 78, ns.C.gold, true)
  local labels, lit = {}, 1
  for i, s in ipairs(sources) do labels[i] = s.label; if s.key == src then lit = i end end
  text("For", x + 8, top + 10, 30, "dim", ns.C.gold)
  proPills(x + 38, top + 6, lw - 46, 20, labels, lit, function(i) view.shopSource = sources[i].key; offsets.shopping = 0 end, "Shop for ")
  local y2 = top + 30
  local y3 = top + 54
  if src ~= "mine" then
    local capLabel = "To your caps"
    if prof then
      local limit, which = Sp.capFor(prof)
      capLabel = limit and ("To " .. limit .. (which == "cap" and " (your cap)" or " (next cap)")) or "To your cap"
    end
    local modes = { "cap", 300, "skill", "budget" }
    local modeLit = 1
    for i, m in ipairs(modes) do if m == mode then modeLit = i end end
    text("Up to", x + 8, y2 + 3, 36, "dim", ns.C.gold)
    proPills(x + 44, y2, lw - 52, 19, { capLabel, "To 300", "To a skill", "On a budget" }, modeLit, function(i)
      if modes[i] == "budget" and not prof then
        local first = Sp.learned()[1]
        if not first then return end
        view.shopSource = first.key
      end
      Sp.setMode(modes[i])
    end, "Shop ", { "Everything you need to reach the cap you've trained (or the next one, once you're at it).",
      "Everything from your skill to 300.", "Pick the skill to shop for, like 205: the list and its cost stop there.",
      "Pick what you'll spend: the list shows how far one profession's skill gets for it at today's prices." })
    -- the target's own controls
    if mode == "skill" then
      local st = Sp.skillTarget()
      text("Skill", x + 8, y3 + 3, 36, "dim", ns.C.gold)
      local bx = x + 44
      for _, step in ipairs({ { "-25", -25 }, { "-5", -5 } }) do
        proBtn(step[1], bx, y3, 30, 19, "ghost", function() Sp.setSkillTarget(st + step[2]) end, { label = "Skill " .. step[1] })
        bx = bx + 33
      end
      numBox("ShopSkill", bx + 4, y3 - 1, 40, st, function(v) Sp.setSkillTarget(v) end,
        "Skill to shop for", "Type a skill (2-300) and press Enter.")
      bx = bx + 48
      for _, step in ipairs({ { "+5", 5 }, { "+25", 25 } }) do
        proBtn(step[1], bx, y3, 30, 19, "ghost", function() Sp.setSkillTarget(st + step[2]) end, { label = "Skill " .. step[1] })
        bx = bx + 33
      end
    elseif mode == "budget" and prof then
      local presets = { { "1g", 10000 }, { "5g", 50000 }, { "20g", 200000 } }
      local budgets, bLit = {}, nil
      for i, e in ipairs(presets) do budgets[i] = e[1]; if e[2] == Sp.budget() then bLit = i end end
      text("Spend", x + 8, y3 + 3, 36, "dim", ns.C.gold)
      local b = Sp.budget()
      local shown = b % 10000 == 0 and tostring(b / 10000) or (string.format("%.2f", b / 10000):gsub("0+$", ""))
      numBox("ShopBudget", x + 50, y3 - 1, 46, shown, function(v) Sp.setBudget(math.floor(v * 10000 + 0.5)) end,
        "Your budget in gold", "Type how much gold to spend (2.5 = 2g 50s) and press Enter.")
      text("g", x + 99, y3 + 3, 12, "small", ns.C.gold)
      proPills(x + 112, y3, 128, 19, budgets, bLit, function(i) Sp.setBudget(presets[i][2]) end, "Budget ")
    end
  else
    text("Your recipes and items, added on the right.", x + 8, y2 + 3, lw - 16, "dim", ns.C.dim)
  end
  local pays, payLit = {}, 1
  for i, e in ipairs(Sp.PAYS) do pays[i] = e[1]; if e[2] == Sp.pay()[2] then payLit = i end end
  text("Pay up to", x + 250, y3 + 3, 56, "dim", ns.C.gold)
  proPills(x + 306, y3, lw - 314, 19, pays, payLit, function(i) Sp.setPay(Sp.PAYS[i][2]) end, "Pay ",
    { "Buys only listings up to 10% over the cheapest one now, so a big order doesn't climb into dear listings.",
      "Buys only listings up to 25% over the cheapest one now.", "Buys only listings up to 50% over the cheapest one now.",
      "Buys at whatever the listings cost. Each Buy still shows its total first." })

  -- 2. totals and Buy next
  local y = top + 82
  local gold = tonumber(try(GetMoney)) or 0
  local firstTile = { "TO BUY", t.items .. (t.items == 1 and " item" or " items"), ns.thousands(t.units) .. " in all", ns.C.gold,
    "What the list still needs from the auction house, after what you hold." }
  if prof and src ~= "mine" then
    -- the skill this list gets you to
    local reach = target or 300
    local sub = mode == "budget" and (reach > prof.skill and ("for " .. shortMoney(Sp.budget())) or "not 1 point")
      or ("from " .. prof.skill)
    firstTile = { "REACHES", tostring(reach), sub, mode == "budget" and reach <= prof.skill and RED or ns.C.gold,
      mode == "budget" and ("How far " .. ns.money(Sp.budget()) .. " gets " .. prof.name .. " at today's cheapest prices, after what you hold. Items without a price, and vendor items, aren't counted.")
      or ("The list buys what " .. prof.name .. " needs from " .. prof.skill .. " to " .. reach .. ".") }
  end
  statStrip(x, y, lw, 46, {
    firstTile,
    { "COST NOW", shortMoney(t.cost), t.unpriced > 0 and (t.unpriced .. " not priced") or "cheapest now",
      t.unpriced > 0 and ORANGE or MINT, "The cheapest listing of each item times what you need. Buying a lot climbs past the cheapest: Check prices (top right) shows the exact totals." },
    { "VENDOR", t.vendor .. (t.vendor == 1 and " item" or " items"), t.vendorUnits > 0 and (ns.thousands(t.vendorUnits) .. " in all") or "none",
      CYAN, "Vials, thread, dye, flux and the like: supply vendors sell them. The vendor card offers what your current step needs." },
    { "GOLD AFTER", shortMoney(math.max(0, gold - t.cost)), gold < t.cost and ("short " .. shortMoney(t.cost - gold)) or "can afford",
      gold < t.cost and RED or GREEN, "Your gold (" .. ns.money(gold) .. ") less the cost now (" .. ns.money(t.cost) .. ")." },
  })
  y = y + 52
  local nextRow, nextLabel = Sp.nextRow(rows)
  proBtn(nextRow and ("Buy next:  " .. nextLabel .. " " .. Q.plain(nextRow.name)) or "Nothing to buy", x, y, lw, 24,
    nextRow and "emerald" or "ghost", function() if nextRow then Sp.click(nextRow) end end,
    { label = "Buy next", enabled = nextRow ~= nil and A().isOpen(), lit = nextRow ~= nil, tip = "Buy next",
      tipText = "One click at a time: the first click finds the listings, the next buys them (a stack asks you to confirm the total). Then on to the next item." })

  -- 3. the rows: materials, or (one profession) the route's steps with their cost
  y = y + 30
  local stepsView = view.shopSteps and prof and src ~= "mine"
  rect(x, y, lw, 20, { 0.03, 0.05, 0.08, 0.94 }, "BORDER")
  rect(x, y + 19, lw, 1, { ns.C.gold[1], ns.C.gold[2], ns.C.gold[3], 0.30 }, "ARTWORK")
  local pcx = x + lw - 252
  if prof and src ~= "mine" then
    proPills(x + 4, y + 1, 150, 18, { "Materials", "Steps" }, stepsView and 2 or 1, function(i) view.shopSteps = i == 2 end, "Show ")
  else
    text("MATERIAL", x + 10, y + 4, 160, "dim", ns.C.gold)
  end
  if stepsView then text("STEP / TOTAL", x + lw - 112 - 8 - 96 - 4, y + 4, 96, "dim", ns.C.gold)
  else text("PRICE EACH / TOTAL", pcx, y + 4, 140, "dim", ns.C.gold) end
  if not stepsView and (t.skipped or 0) > 0 then
    text(t.skipped .. " skipped (still listed)", x + 160, y + 4, pcx - x - 170, "dim", ns.C.dim)
  elseif not stepsView then
    text("Untick to skip an item", x + 160, y + 4, pcx - x - 170, "dim", ns.C.dim)
  end
  y = y + 22
  if stepsView then
    local steps = Sp.steps(prof, target, cache)
    if #steps == 0 then
      text("No crafting steps left on this route.", x + 8, y + 8, lw - 16, "small", ns.C.dim)
    end
    local bw = 112
    list("shopsteps", steps, x, y, lw, 48, top + H - 2 - y, function(st, ix, iy, iw)
      local col = st.within and ns.C.gold or ns.C.dim
      local pcx2 = ix + iw - bw - 8 - 96
      rect(ix, iy, 3, 45, st.within and (mode == "budget" and GREEN or ns.C.gold) or { 0.4, 0.4, 0.4, 0.6 }, "ARTWORK")
      text(st.from .. "-" .. st.to, ix + 10, iy + 3, 60, "small", col)
      text(Q.plain(st.name) .. (st.crafts and ("  (about " .. st.crafts .. (st.crafts == 1 and " craft)" or " crafts)")) or ""),
        ix + 72, iy + 3, pcx2 - ix - 80, "body", st.within and ns.C.light or ns.C.dim)
      -- what this step adds to the list, by name and count
      local buys = #st.items > 0 and ("Buys " .. Q.plain(Sp.itemsText(st.items, 3))) or "Nothing more to buy: you hold it all."
      text(buys, ix + 10, iy + 26, pcx2 - ix - 18, "dim", ns.C.dim)
      text(shortMoney(st.cost) .. (st.unpriced > 0 and " +?" or ""), pcx2, iy + 3, 92, "small", st.within and ns.C.light or ns.C.dim)
      text("total " .. shortMoney(st.cum), pcx2, iy + 26, 92, "dim", ns.C.dim)
      local h = hit(ix + 6, iy, pcx2 - ix + 90, 44, st.from .. "-" .. st.to .. " " .. st.name,
        "This step's materials, after what you hold: about " .. ns.money(st.cost) .. ". Reaching " .. st.to .. " costs "
        .. ns.money(st.cum) .. " in all." .. (st.unpriced > 0 and ("\n" .. st.unpriced .. " item(s) have no price yet and aren't counted.") or ""))
      h.tipRows = itemRows(st.items)
      local here = mode == "skill" and target == st.to
      local b = proBtn(here and "Your target" or ("Buy up to " .. st.to), ix + iw - bw - 4, iy + 11, bw, 22, here and "pill" or "gold", function()
        Sp.setMode("skill"); Sp.setSkillTarget(st.to); view.shopSteps = false
      end, { label = "Shop to " .. st.to, lit = here, tip = "Buy everything up to skill " .. st.to,
        tipText = "Sets the list to stop at " .. st.to .. " and shows its materials: " .. ns.money(st.cum)
          .. " at today's cheapest prices. Nothing is bought until you click Buy.",
        tipRows = itemRows(st.all) })
    end)
  elseif #rows == 0 then
    local msg = src == "mine" and "Your list is empty: type a recipe or item on the right, or /codex shop add <name> [count]."
      or (#Sp.learned() == 0 and "Learn a profession with a Codex route (or add recipes on the right) and its materials show here."
      or "Nothing left to buy for " .. (to == 300 and "300" or "your cap") .. ". Pick To 300 to shop further ahead.")
    text(msg, x + 8, y + 8, lw - 16, "small", ns.C.dim, nil, true)
  else
    list("shopping", rows, x, y, lw, 40, top + H - 2 - y, function(r, ix, iy, iw)
      local done = r.buy <= 0 or r.skip
      local accent = r.skip and { 0.4, 0.4, 0.4, 0.6 } or done and GREEN or (r.vendor and CYAN or (r.price and ns.C.gold or ORANGE))
      rect(ix, iy, 3, 37, accent, "ARTWORK")
      -- the tick: untick what you'll get yourself, so it leaves the totals and buying
      local _, cb = check("", ix + 4, iy + 6, not r.skip, function() Sp.toggleSkip(r.name) end,
        r.skip and "Skipped: it stays on the list for reference but isn't counted or bought. Tick it to buy it again."
          or "Untick to skip it (you have it, gather it or buy it elsewhere): it stays listed but leaves the totals and buying. The Professions tab skips it too.")
      cb.codexLabel, cb.tipTitle = "Tick " .. r.name, r.skip and "Skipped" or "Buying it"
      local ox = 28
      framedIcon(r.id, r.id and itemIcon(r.id) or "INV_Misc_QuestionMark", ix + 10 + ox, iy + 5, 28)
      local nameW = pcx - ix - 54 - ox
      ix = ix + ox
      text((done and "" or (r.buy .. "  ")) .. Q.plain(r.name), ix + 46, iy + 3, nameW, "body", done and ns.C.dim or ns.C.light)
      local held = "need " .. r.need .. ", have " .. r.have
      if r.have > 0 then
        local parts = {}
        if r.bags > 0 then parts[#parts + 1] = r.bags .. " bags" end
        if r.bank > 0 then parts[#parts + 1] = r.bank .. " bank" end
        if r.alts > 0 then parts[#parts + 1] = r.alts .. " alts" end
        if (r.mail or 0) > 0 then parts[#parts + 1] = r.mail .. " in the mail" end
        held = held .. " (" .. table.concat(parts, ", ") .. ")"
      end
      if r.skip then held = "skipped: " .. held .. ", listed for reference" end
      text(held, ix + 46, iy + 21, nameW, "dim", ns.C.dim)
      itemHit(ix + 6, iy, nameW + 44, 36, r, shopRowTip(r, Sp), nil, "Material " .. r.name)
      -- price each and the total for what's still needed
      if r.vendor then
        pill("VENDOR", pcx, iy + 4, 56, CYAN)
      elseif r.quote and (r.quote.stage == "ready" or r.quote.stage == "confirm") and r.quote.total then
        local q = r.quote
        text(ns.money(math.ceil(q.total / math.max(1, q.qty))) .. " each", pcx, iy + 3, 124, "small", MINT)
        text(q.qty .. " for " .. ns.money(q.total), pcx, iy + 19, 124, "dim", MINT)
      elseif r.price then
        text(ns.money(r.price) .. " each", pcx, iy + 3, 124, "small", ns.C.light)
        if not done then text("about " .. ns.money(r.cost), pcx, iy + 19, 124, "dim", ns.C.dim) end
      elseif not done then
        text("no price yet", pcx, iy + 3, 124, "small", ORANGE)
      end
      local label, style, what = Sp.action(r)
      if r.skip then
        proBtn("Put back", ix + iw - 124 - ox, iy + 8, 120, 24, "ghost", function() Sp.toggleSkip(r.name) end,
          { label = "Put back " .. r.name, tip = "Put it back", tipText = "Counts and buys it again." })
        return
      end
      proBtn(label, ix + iw - 124 - ox, iy + 8, 120, 24, style, function() Sp.click(r) end,
        { label = "Shop " .. r.name, enabled = what ~= nil and what ~= "wait", lit = what == "buy",
          tip = label, tipText = what == "buy" and "Buys these listings. Nothing is bought without this click."
            or what == "check" and (label:find("^Over ") and "Nothing is listed under this price: the cheapest is dearer than your Pay up to allows. Click to check again, or pick a higher Pay up to."
              or "Finds the listings within your Pay up to price (the cheapest now plus your margin); the next click buys them.")
            or what == "search" and "Searches the auction house for it, so the list knows its price."
            or r.vendor and "A supply vendor sells it." or nil })
    end)
  end

  -- 4. your list: add any recipe or item
  card(rx, top, rw, H, "ADD A RECIPE OR ITEM")
  local cy = top + 32
  text("Type a recipe or an item; pick it below. Shift-click an item to drop its name in.", rx + 12, cy, rw - 24, "dim", ns.C.dim, nil, true)
  cy = cy + 26
  if not shopBox then makeShopBox() end
  shopBox:ClearAllPoints()
  shopBox:SetPoint("TOPLEFT", body, "TOPLEFT", rx + 16, -cy)
  shopBox:SetWidth(rw - 32 - 56)
  shopBox:Show()
  button("Add", rx + rw - 64, cy, 52, function()
    local tx = shopBox:GetText() or ""
    local first = Sp.find(tx, 1)[1]
    shopAdd(first and first.name or tx, first == nil)
  end, { label = "Add to shopping list", enabled = (view.shopText or "") ~= "", tip = "Add",
    tipText = "Adds the first recipe that matches (its materials join the list), else the item itself." })
  cy = cy + 26
  local n = view.shopCount or 1
  text("How many", rx + 12, cy + 4, 60, "dim", ns.C.gold)
  proBtn("-", rx + 72, cy, 22, 20, "ghost", function() view.shopCount = math.max(1, n - (n > 10 and 5 or 1)) end, { label = "Fewer crafts" })
  text(n .. (n == 1 and " craft" or " crafts"), rx + 96, cy + 4, 60, "small", ns.C.light, "CENTER")
  proBtn("+", rx + 158, cy, 22, 20, "ghost", function() view.shopCount = math.min(999, n + (n >= 10 and 5 or 1)) end, { label = "More crafts" })
  cy = cy + 26
  -- a recipe as a row: its icon, name, profession and skill, what it makes; a click adds it
  local function recipeRow(r)
    rect(rx + 10, cy, rw - 20, 32, { 0.03, 0.05, 0.08, 0.85 }, "BORDER")
    framedIcon(nil, r.icon or "INV_Misc_QuestionMark", rx + 14, cy + 4, 24)
    text(Q.plain(r.name), rx + 44, cy + 3, rw - 100, "small", ns.C.light)
    text(Sp.profName(r.prof) .. " " .. r.yellow .. (r.makes > 0 and r.product ~= r.name and ("  -  makes " .. Q.plain(r.product)) or ""),
      rx + 44, cy + 18, rw - 100, "dim", ns.C.dim)
    pill("ADD", rx + rw - 52, cy + 8, 36, MINT)
    local mats = {}
    for _, m in ipairs(r.mats) do mats[#mats + 1] = { name = m[1], n = m[2] * n, vendor = Sp.VENDOR_SOLD[m[1]] or false } end
    local h = hit(rx + 10, cy, rw - 20, 32, r.name, "Adds " .. n .. (n == 1 and " craft" or " crafts") .. ": its materials join your list.",
      function() shopAdd(r.name) end, "Add " .. r.name)
    h.tipRows = itemRows(mats)
    cy = cy + 35
  end
  local typed = view.shopText or ""
  if #typed >= 2 then
    local hits = Sp.find(typed, 5)
    for _, r in ipairs(hits) do recipeRow(r) end
    local exact = Sp.recipe(typed)
    if not exact then
      button("Add \"" .. Q.plain(typed) .. "\" as an item", rx + 12, cy, rw - 24, function() shopAdd(typed, true) end,
        { label = "Add as an item", style = "ghost", tip = "Add as an item", tipText = "Buys the item itself, not its materials." })
      cy = cy + 24
    end
    if #hits == 0 then
      text("No recipe has that name: add it as an item, or try part of a name (\"bandage\", \"copper\").", rx + 12, cy + 2, rw - 24, "dim", ns.C.dim, nil, true)
      cy = cy + 28
    end
  else
    local ideas = Sp.ideas(4)
    if #ideas > 0 then
      text("IDEAS FOR YOUR SKILL", rx + 12, cy, rw - 24, "dim", ns.C.gold)
      cy = cy + 14
      for _, r in ipairs(ideas) do recipeRow(r) end
    end
  end
  cy = cy + 4
  rect(rx + 10, cy, rw - 20, 1, { ns.C.gold[1], ns.C.gold[2], ns.C.gold[3], 0.22 }, "ARTWORK")
  cy = cy + 6
  local entries = Sp.list()
  text("YOUR LIST", rx + 12, cy, rw - 24, "head", ns.C.gold)
  if #entries > 0 then
    proBtn(T().armed("shopclear") and "Sure?" or "Clear", rx + rw - 64, cy - 2, 52, 18, T().armed("shopclear") and "danger" or "ghost", function()
      if T().armed("shopclear") then Sp.clear() else T().armKey("shopclear") end
    end, { label = "Clear shopping list", tip = "Clear", tipText = "Two clicks: empties your list (the routes stay)." })
  end
  cy = cy + 20
  local checksH = 3 * 24 + 6
  local listBottom = top + H - checksH - 8
  if #entries == 0 then
    text("Nothing added yet. Type a recipe (Heavy Linen Bandage, Copper Chain Belt...) or an item above.", rx + 12, cy, rw - 24, "dim", ns.C.dim, nil, true)
  else
    list("shoplist", entries, rx + 6, cy, rw - 12, 24, math.max(48, listBottom - cy), function(e, ix, iy, iw, i)
      text(e.n .. " x " .. Q.plain(e.name), ix + 6, iy + 4, iw - 86, "small", e.kind == "recipe" and ns.C.light or CYAN)
      hit(ix + 6, iy, iw - 86, 22, e.name, e.kind == "recipe" and (Sp.profName(e.prof) .. " recipe: " .. e.n .. (e.n == 1 and " craft" or " crafts"))
        or ("Bought as it is: " .. e.n))
      proBtn("-", ix + iw - 76, iy + 2, 22, 20, "ghost", function()
        if e.n <= 1 then Sp.remove(i) else Sp.setCount(i, e.n - 1) end
      end, { label = "Less " .. e.name })
      proBtn("+", ix + iw - 52, iy + 2, 22, 20, "ghost", function() Sp.setCount(i, e.n + 1) end, { label = "More " .. e.name })
      proBtn("x", ix + iw - 28, iy + 2, 22, 20, "ghost", function() Sp.remove(i) end, { label = "Remove " .. e.name, tip = "Remove it" })
    end)
  end
  local ky = top + H - checksH
  check("Count my bank", rx + 12, ky, Sp.countBank(), function() db.shopNoBank = Sp.countBank() and true or nil end,
    "What your bank holds counts as had (the game knows it once you've opened your bank).")
  check("Count my other characters", rx + 12, ky + 24, Sp.countAlts(), function() db.shopNoAlts = Sp.countAlts() and true or nil end,
    "What your characters on this realm held when you last played them counts as had: mail it over.")
  check("Make the parts myself", rx + 12, ky + 48, Sp.makeParts(), function() db.shopNoParts = Sp.makeParts() and true or nil end,
    "A recipe's parts you can craft (bolts, bars you smelt) count as their materials.")
end

----------------------------------------------------------------------------
-- Scan
----------------------------------------------------------------------------

local function lookup(textIn)
  local id, name = A().find(textIn)
  view.lookup = { text = textIn, id = id, name = name or textIn }
  if id then
    -- the last few look-ups, newest first, for the empty look-up card
    local keep = { id }
    for _, old in ipairs(view.lookups or {}) do
      if old ~= id and #keep < 8 then keep[#keep + 1] = old end
    end
    view.lookups = keep
  end
end

local function makeLookupBox()
  local ok, eb = pcall(CreateFrame, "EditBox", "LevelingCodexAHLookup", body, "InputBoxTemplate")
  if not ok or not eb then eb = CreateFrame("EditBox", "LevelingCodexAHLookup", body) end
  eb:SetAutoFocus(false)
  eb:SetSize(200, 22)
  eb:SetScript("OnEnterPressed", function(self) lookup(self:GetText()); self:ClearFocus(); P.refresh() end)
  eb:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
  lookupBox = eb
  ns.art.dressEdit(eb)
  -- Shift-clicking an item while the box has focus puts it in the box (the game hands the link to
  -- chat; the Codex only reads it)
  local function took(link)
    if type(link) == "string" and lookupBox:IsVisible() and lookupBox:HasFocus() then
      lookupBox:SetText(link)
      lookup(link)
      lookupBox:ClearFocus()
      P.refresh()
    end
  end
  if type(hooksecurefunc) == "function" then
    if type(ChatEdit_InsertLink) == "function" then pcall(hooksecurefunc, "ChatEdit_InsertLink", took) end
    if type(ChatFrameUtil) == "table" and type(ChatFrameUtil.InsertLink) == "function" then
      pcall(hooksecurefunc, ChatFrameUtil, "InsertLink", took)
    end
  end
end

-- The price store's health for the Scan page: items, with two days of history, fresh, with a vendor
-- price; counted once per price change (A.version), not every redraw.
local storeStats = { version = -1 }
local healthRun
local HEALTH_CHUNK = 400 -- items a frame: a recount walks 7,000+ records, a frame of its own was 10-15 ms
local function recountHealth(now_)
  if healthRun and not now_ then return end
  local items, ids = A().store().items, {}
  for id in pairs(items) do ids[#ids + 1] = id end
  local run = { v = A().version or 0, t = now(), i = 0, n = 0, hist = 0, fresh = 0, vendor = 0, shared = 0 }
  healthRun = run
  local function step()
    if healthRun ~= run then return end
    local stop = now_ and #ids or math.min(#ids, run.i + HEALTH_CHUNK)
    for k = run.i + 1, stop do
      local it = items[ids[k]]
      if type(it) == "table" then
        run.n = run.n + 1
        local d = 0
        if type(it.days) == "table" then for _ in pairs(it.days) do d = d + 1 end end
        if d >= 2 then run.hist = run.hist + 1 end
        if tonumber(it.at) and run.t - it.at < 3600 then run.fresh = run.fresh + 1 end
        if (tonumber(it.vendor) or 0) > 0 then run.vendor = run.vendor + 1 end
        if it.shAt and it.shAt == it.at then run.shared = run.shared + 1 end
      end
    end
    run.i = stop
    if stop < #ids then ns.after(0, step); return end
    healthRun = nil
    storeStats = { version = run.v, at = run.t, n = run.n, hist = run.hist, fresh = run.fresh, vendor = run.vendor, shared = run.shared }
  end
  step()
end
P.recountHealth = function() recountHealth() end
local function storeHealth()
  local v = A().version or 0
  local age = now() - (storeStats.at or 0)
  if storeStats.version == v and age < 60 then return storeStats end
  if not storeStats.n then recountHealth(true); return storeStats end
  -- the last count while a new one runs over a few frames (at most one every 5 s)
  if age >= 5 then recountHealth() end
  return storeStats
end

-- A scan's speed: items (or rows) per second since it started, and the time left when it has a total.
local scanClock = {}
local function scanRate(done, total, phase)
  if not done then scanClock = {}; return end
  local t = (GetTime and GetTime()) or now()
  if scanClock.phase ~= phase or not scanClock.t0 or done < (scanClock.d0 or 0) then
    scanClock = { phase = phase, t0 = t, d0 = done }
    return
  end
  local secs = t - scanClock.t0
  if secs < 2 then return end
  local rate = (done - scanClock.d0) / secs
  if rate <= 0 then return end
  local eta = total and total > done and math.floor((total - done) / rate + 0.5) or nil
  return rate, eta
end

function pages.scan(W, top, H)
  local db = ns.db()
  local lw = math.floor((W - 48) / 2)
  local lx, rx = 16, 16 + lw + 16
  local st = storeHealth()
  local n = math.max(1, st.n)
  local age, ageColor = scanAge()
  local liveN, liveAt = 0, nil
  if A().liveStats then liveN, liveAt = A().liveStats() end
  local pct = function(k) return st.n > 0 and (math.floor(k * 100 / n + 0.5) .. "%") or nil end
  statStrip(16, top, W - 32, 34, {
    { "ITEMS PRICED", ns.thousands(st.n), nil, ns.C.gold, "Every item the Codex has a price for on this realm." },
    { "WITH HISTORY", ns.thousands(st.hist), pct(st.hist), MINT, "Items with prices on two days or more: these can show trends, signals and flips." },
    { "FRESH (1 H)", ns.thousands(st.fresh), pct(st.fresh), st.fresh > 0 and GREEN or ORANGE, "Items priced in the last hour." },
    { "VENDOR PRICES", ns.thousands(st.vendor), nil, ns.C.light, "Items whose vendor price is known: under-vendor deals need it." },
    { "FROM PLAYERS", st.shared > 0 and ns.thousands(st.shared) or "--", st.shared > 0 and pct(st.shared) or (db.auctionNoShare and "sharing off" or nil),
      st.shared > 0 and CYAN or ns.C.dim,
      "Items whose newest price came from another Codex user (Share prices). Your own scans replace them, and every buy is still checked live." },
    { "FROM SEARCHES", liveN > 0 and ("+" .. ns.thousands(liveN)) or "--", liveAt and A().age(liveAt) or nil, liveN > 0 and CYAN or ns.C.dim,
      "Prices this session added from searches and the sniper, outside full scans." },
    { "LAST SCAN", age, nil, ageColor, "The last full or paged scan. Scan again to refresh every price." },
  })
  top = top + 42
  H = H - 42
  -- full scan
  -- the left column has to fit the auction house's height: FULL SCAN 132, QUICK SEARCHES 84 and
  -- SETTINGS with two switches a row (Michael's screenshot, 2026-11-25: the old one ran under the tabs)
  card(lx, top, lw, 132, "FULL SCAN", age)
  text("Paged: smooth, any time. Instant: all at once, every 15 min.", lx + 14, top + 34, lw - 28, "dim", ns.C.dim)
  local done, total, phase, pages = A().fullProgress()
  local rate, eta = scanRate(done, total, phase)
  if done then
    local frac = total and total > 0 and done / total or ((pages or 0) % 10) / 10
    bar(lx + 14, top + 52, lw - 28, 8, frac, phase == "filing" and GREEN or ns.C.accent)
    if rate then
      text(ns.thousands(math.floor(rate + 0.5)) .. (phase == "paged" and " items" or (phase == "filing" and " prices" or " rows")) .. " a second"
        .. (eta and ("  -  about " .. (eta >= 60 and (math.floor(eta / 60) .. " min " .. (eta % 60) .. " s") or (eta .. " s")) .. " left") or ""),
        lx + 14, top + 63, lw - 28, "dim", ns.C.dim)
    end
  else
    local speeds, lit = {}, nil
    for i, e in ipairs(A().SPEEDS) do speeds[i] = e[1]; if e[2] == A().budget() then lit = i end end
    text("Speed", lx + 14, top + 54, 50, "dim", ns.C.dim)
    segments(lx + 64, top + 50, lw - 78, speeds, lit, function(i) db.auctionScanSpeed = A().SPEEDS[i][2] end, "Scan speed ")
  end
  local label = done and (phase == "paged" and ("Paged scan: " .. ns.thousands(done) .. " items, page " .. (pages or 0))
    or (phase == "filing" and ("Saving prices " .. ns.thousands(done) .. " of " .. ns.thousands(total or 0)))
    or (phase == "reading" and total and ("Reading " .. ns.thousands(done) .. " of " .. ns.thousands(total)))
    or "Waiting for the auction house...")
    or nil
  if label then
    scanAllButton(label, lx + 14, top + 78, lw - 28)
  else
    -- two choices: the paged scan reads a page at a time and keeps the game smooth; the instant
    -- scan gets everything in one go, but the game loads every item it lists and may hitch
    local half = math.floor((lw - 36) / 2)
    local okP, whyP = A().canPagedScan()
    button(okP and "Paged scan" or whyP, lx + 14, top + 78, half, function() A().pagedScan() end,
      { label = "Paged scan", enabled = okP, tip = "Paged scan",
        tipText = "Reads the auction house page by page. Smooth while it runs, no cooldown; takes a little longer." })
    local okF, whyF = A().canFullScan()
    button(okF and "Instant scan" or whyF, lx + 22 + half, top + 78, half, function() A().fullScan() end,
      { label = "Instant scan", enabled = okF, tip = "Instant scan",
        tipText = "Asks the server for every listing at once (once every 15 minutes). The game then loads each item it lists, so it can hitch or pause for a while. Nothing is wrong: it settles once the data is in." })
  end
  -- which scan the Scan all buttons start (the hitch warning is the Instant scan's tooltip)
  text("Scan all uses", lx + 14, top + 106, 100, "dim", ns.C.dim)
  segments(lx + 114, top + 102, lw - 128, { "Paged scan", "Instant scan" }, A().scanAllKind() == "instant" and 2 or 1,
    function(i) db.auctionScanAll = i == 2 and "instant" or nil end, "Scan all uses ")
  -- quick searches
  local y = top + 140
  local waiting, running = A().queued()
  card(lx, y, lw, 84, "QUICK SEARCHES", A().auctionator() and "only when you click (Auctionator)" or nil)
  text(running and ("Searching " .. Q.plain(running) .. ", " .. waiting .. " waiting") or (waiting > 0 and (waiting .. " waiting") or "Nothing waiting."),
    lx + 14, y + 34, lw - 28, "small", (running or waiting > 0) and ns.C.light or ns.C.dim)
  local half = math.floor((lw - 36) / 2)
  button("Scan my bags", lx + 14, y + 54, half, function() ns.sayAs("auction", "Searching " .. A().scanBags() .. " items from your bags.") end,
    { tip = "Scan my bags", tipText = "Each item you could sell whose price is older than 30 minutes, one at a time." })
  button("Scan guide items", lx + 22 + half, y + 54, half, function() ns.sayAs("auction", "Searching " .. A().scanNeeds() .. " items your guide needs.") end,
    { tip = "Scan guide items", tipText = "What your route and professions still need." })
  if waiting > 0 then button("Stop", lx + lw - 92, y + 4, 80, function() A().stopSearches() end, { label = "Stop searches" }) end
  -- settings: two switches a row, short labels, the details in their tooltips
  y = y + 92
  card(lx, y, lw, H - (y - top), "SETTINGS")
  local sy = y + 32
  local cw = math.floor((lw - 20) / 2)
  check("Price tooltips", lx + 10, sy, not db.noPriceTooltip, function() db.noPriceTooltip = not db.noPriceTooltip end,
    "A price block on item tooltips: lowest now, usual, trend, vendor price and a verdict. Hold Shift for more.")
  sy = sy + check("Search guide items", lx + 10 + cw, sy, not db.noAuctionSearch, function() db.noAuctionSearch = not db.noAuctionSearch end,
    "Search what your guide needs when you open the auction house.")
  check("Snipe pop-up", lx + 10, sy, not db.noSnipePopup, function() db.noSnipePopup = not db.noSnipePopup; T().refreshPopup() end,
    "When the sniper finds a live deal, a small card over the auction house shows it with Buy and Skip, whichever page is open.")
  local Sh = ns.auctionShare
  if Sh then
    check("Share prices", lx + 10 + cw, sy, Sh.on(), function() Sh.setOn(not Sh.on()) end,
      "Share prices with other Codex users on the realm. Your scans and searches go out over a hidden channel, and theirs keep your tooltips and deals fresh. Your own scans always win, odd prices wait for a second player, and every buy is still checked live.")
  end
  sy = sy + 26
  check("Scan on open", lx + 10, sy, db.auctionAutoScan and true or false, function() db.auctionAutoScan = not db.auctionAutoScan or nil end,
    "Starts Scan all as you open the auction house, when the last scan is 15 minutes old or more.")
  sy = sy + 26
  if Sh then
    text(Sh.summary(), lx + 14, sy + 2, lw - 28, "dim", ns.C.dim)
    sy = sy + 18
  end
  -- the scenarios check the column ends inside the page
  P.scanBottom, P.scanLimit = sy, top + H
  if A().count() > 0 then
    local armed = forgetAt and now() - forgetAt < 5
    -- in the card's title row: the settings fill the card's height below it
    button(armed and "Click again to forget" or "Forget prices", lx + lw - 14 - 170, y + 5, 170, function()
      if forgetAt and now() - forgetAt < 5 then A().forget(); forgetAt = nil; view.lookup = nil else forgetAt = now() end
    end, { label = "Forget prices", tip = "Forget prices", tipText = "Forget this realm's price history." })
  end
  -- look up an item
  card(rx, top, lw, H, "LOOK UP AN ITEM")
  if not lookupBox then makeLookupBox() end
  lookupBox:ClearAllPoints()
  lookupBox:SetPoint("TOPLEFT", body, "TOPLEFT", rx + 18, -(top + 34))
  lookupBox:SetWidth(lw - 120)
  lookupBox:Show()
  button("Look up", rx + lw - 96, top + 34, 82, function() lookup(lookupBox:GetText()) end)
  text("Type a name or Shift-click an item.", rx + 14, top + 60, lw - 28, "dim", ns.C.dim)
  local v = view.lookup
  if not v then
    -- nothing looked up yet: the recent look-ups, else your bags' most valuable items, to click
    local picks, head = {}, "RECENT LOOK-UPS"
    for _, id in ipairs(view.lookups or {}) do if A().price(id) then picks[#picks + 1] = id end end
    if #picks == 0 then
      head = "FROM YOUR BAGS"
      for _, row in ipairs(T().sellable()) do
        if #picks >= 8 then break end
        if A().price(row.id) then picks[#picks + 1] = row.id end
      end
    end
    if #picks == 0 then return end
    local ly = top + 86
    text(head, rx + 14, ly, lw - 28, "dim", ns.C.gold)
    rect(rx + 14, ly + 13, lw - 28, 1, { ns.C.gold[1], ns.C.gold[2], ns.C.gold[3], 0.22 }, "ARTWORK")
    ly = ly + 20
    for _, id in ipairs(picks) do
      if ly + 24 > top + H - 6 then break end
      local p = A().price(id)
      local nm = p.name or A().nameOf(id) or ("item " .. id)
      framedIcon(id, itemIcon(id), rx + 16, ly + 3, 16)
      text(Q.plain(nm), rx + 40, ly + 4, lw - 200, "small")
      text(p.n > 0 and p.low and ns.money(p.low) or "none listed", rx + lw - 170, ly + 4, 100, "small", ns.C.light, "RIGHT")
      local ch = p.trend and math.abs(p.trend) > 5 and p.trend or nil
      pill(ch and M().pctText(ch) or "steady", rx + lw - 64, ly + 3, 50, ch and M().pctColor(ch) or ns.C.dim)
      hit(rx + 14, ly, lw - 28, 22, nm, "Click to look it up.", function() lookup(nm) end, "Look up " .. nm)
      ly = ly + 24
    end
    return
  end
  local ly = top + 82
  if not v.id or not A().price(v.id) then
    text("Not seen yet: " .. Q.plain(v.name or ""), rx + 14, ly, lw - 28, "small", ns.C.dim)
    button("Search it now", rx + 14, ly + 20, lw - 28, function()
      if A().searchNow(v.name) then ns.sayAs("auction", "Searching " .. Q.plain(v.name) .. ".") end
    end, { enabled = A().isOpen() })
    return
  end
  local p = A().price(v.id)
  framedIcon(v.id, itemIcon(v.id), rx + 16, ly + 2, 28)
  text(Q.plain(p.name or v.name), rx + 54, ly, lw - 96, "body", ns.C.gold)
  proBtn("x", rx + lw - 36, ly, 22, 20, "ghost", function() view.lookup = nil end,
    { label = "Clear look-up", tip = "Clear", tipText = "Back to your recent look-ups." })
  text("seen " .. A().age(p.at) .. (p.source and (" (" .. p.source .. ")") or ""), rx + 54, ly + 17, lw - 68, "dim", ns.C.dim)
  ly = ly + 42
  local function row(label, value, color)
    text(label, rx + 14, ly, 130, "small", ns.C.dim)
    text(value, rx + 140, ly, lw - 154, "small", color or ns.C.light, "RIGHT")
    ly = ly + 17
  end
  row("Lowest now", p.n > 0 and p.low and money(p.low) or "none listed")
  if p.usual then row("Usual (" .. p.days .. (p.days == 1 and " day)" or " days)"), money(p.usual)) end
  if p.med or p.high then row("Median / high", ns.money(p.med or p.low or 0) .. " / " .. ns.money(p.high or p.low or 0)) end
  row("Listed", ns.thousands(p.n))
  local vendor = p.vendor or tonumber((select(11, ns.itemInfo(v.id))))
  if vendor and vendor > 0 then row("Vendor pays", money(vendor)) end
  if p.trend then
    row("Trend", math.abs(p.trend) <= 5 and "steady" or ((p.trend > 0 and "+" or "-") .. math.abs(p.trend) .. "%"),
      math.abs(p.trend) <= 5 and ns.C.dim or (p.trend > 0 and GREEN or RED))
  end
  local verdict, vc = A().verdict(p, vendor)
  if verdict then text(verdict, rx + 14, ly + 2, lw - 28, "small", vc); ly = ly + 20 end
  local ch = math.min(130, top + H - ly - 70)
  if ch > 40 then
    lineChart((chartPoints(v.id)), rx + 14, ly + 4, lw - 28, ch, { usual = p.days and p.days >= 2 and p.usual or nil })
    ly = ly + ch + 10
    button("Open in Market", rx + 14, ly, lw - 28, function() chartItem(v.id, "movers") end, { label = "Chart " .. (p.name or v.name) })
    ly = ly + 26
  end
  local halfAct = math.floor((lw - 34) / 2)
  button("Search it now", rx + 14, ly, halfAct, function()
    if A().searchNow(p.name or v.name) then ns.sayAs("auction", "Searching " .. Q.plain(p.name or v.name) .. ".") end
  end, { enabled = A().isOpen() })
  local watched = T().isWatched and T().isWatched(v.id)
  button(watched and "Pinned on Watch (*)" or "Pin to Watch list", rx + 20 + halfAct, ly, halfAct, function()
    T().toggleWatch(v.id, p.name or v.name, not watched)
  end, { label = (watched and "Unwatch " or "Watch ") .. (p.name or v.name), lit = watched,
    tip = "Sniper Watch list", tipText = "Puts this item first on the sniper's watch list." })
end

----------------------------------------------------------------------------
-- Drawing, opening and closing
----------------------------------------------------------------------------

-- Each page's quick refresh, in the header next to Scan all: { label, tooltip, run() -> chat line }.
----------------------------------------------------------------------------
-- Crafting: Craft for Profit (AuctionCraft.lua)
----------------------------------------------------------------------------

local function CF_profName(k) return ns.auctionCraft and ns.auctionCraft.profName(k) or tostring(k) end

local function craftOpts()
  local CF = ns.auctionCraft
  if not view.craftScope then view.craftScope = (#CF.mine() > 0) and "mine" or "all" end
  return { scope = view.craftScope, filter = view.craftFilter or "skill", sort = view.craftSort or "profit" }
end

local function pctTag(pct)
  if not pct then return "--", ns.C.dim end
  if pct > 999 then return ">999%", GREEN end
  return (pct >= 0 and "+" or "") .. pct .. "%", pct >= 15 and GREEN or (pct >= 0 and ns.C.gold or RED)
end

local function craftDetail(r, x, y, w, h)
  card(x, y, w, h, "THE RECIPE", r and CF_profName(r.prof) or nil)
  if not r then
    text("Pick a recipe on the left to see what it costs and what it makes.", x + 14, y + 38, w - 28, "small", ns.C.dim, nil, true)
    P.scene("greatforge", x, y + 60, w, h - 64)
    return
  end
  local f, rec = r.f, r.rec
  framedIcon(r.productID, r.icon or itemIcon(r.productID), x + 14, y + 38, 32)
  text(Q.plain(rec.product), x + 56, y + 38, w - 70, "head", ns.C.light)
  local sub = Q.plain(r.name ~= rec.product and (r.name .. ", ") or "") .. "yellow at " .. r.yellow
    .. (rec.made ~= 1 and (", makes " .. rec.made) or "")
  text(sub, x + 56, y + 56, w - 70 - 70, "dim", ns.C.dim)
  pill(r.known and "KNOWN" or (r.reach and "LEARNABLE" or ("SKILL " .. r.yellow)), x + w - 14 - 66, y + 54, 66,
    r.known and MINT or (r.reach and ns.C.gold or ORANGE))
  local cy = y + 80
  text("MATERIALS", x + 14, cy, w - 28, "dim", ns.C.gold)
  cy = cy + 16
  for _, m in ipairs(f.rows) do
    if cy + 16 > y + h - 120 then break end
    local how = m.how == "vendor" and "vendor" or (m.how == "usual" and "usual" or (m.how == "guess" and "about" or nil))
    text(Q.plain(m.n .. " x " .. m.name), x + 14, cy, w - 28 - 150, "small", ns.C.light)
    text((m.total and ns.money(m.total) or "no price") .. (how and ("  |cff9a9a9a" .. how .. "|r") or ""), x + w - 14 - 150, cy, 150, "small",
      m.total and ns.C.light or ORANGE, "RIGHT")
    cy = cy + 15
  end
  rect(x + 14, cy + 2, w - 28, 1, { ns.C.gold[1], ns.C.gold[2], ns.C.gold[3], 0.25 }, "ARTWORK")
  cy = cy + 8
  local function line(l, v, col)
    text(l, x + 14, cy, w - 28 - 150, "small", ns.C.dim)
    text(v, x + w - 14 - 150, cy, 150, "small", col or ns.C.light, "RIGHT")
    cy = cy + 15
  end
  line("Materials cost", ns.money(f.cost))
  if f.value then line("Sells for" .. (f.how == "usual" and " (usual)" or ""), ns.money(f.value)) end
  if f.net then line("After the 5% cut", ns.money(f.net)) end
  if f.vendor then line("A vendor pays", ns.money(f.vendor), f.via == "vendor" and ns.C.gold or nil) end
  cy = cy + 2
  local pt, pc = pctTag(f.pct)
  text(f.profit >= 0 and "PROFIT A CRAFT" or "LOSS A CRAFT", x + 14, cy + 3, 140, "dim", ns.C.dim)
  text(signed(f.profit) .. "  (" .. pt .. ")", x + 14 + 110, cy, w - 28 - 110, "head", f.profit >= 0 and GREEN or RED, "RIGHT")
  cy = cy + 20
  local volText = r.productID and A().volumeText and A().volumeText(r.productID)
  text((volText and ("Sales: " .. volText) or "Sales: not seen yet (scan again later)")
    .. (r.perDay and ("  |  about " .. ns.money(r.perDay) .. " a day") or "")
    .. (f.via == "vendor" and "  |  better sold to a vendor" or "")
    .. (f.stale and "  |  prices over a day old" or ""), x + 14, cy, w - 28, "dim", ns.C.dim, nil, true)
  -- buttons along the bottom
  local by = y + h - 32
  local bw = math.floor((w - 28 - 3 * 6) / 4)
  local Sp = ns.auctionShop
  local function shop(n)
    local ok, why = Sp.add(r.name, n)
    ns.sayAs("auction", ok and ("Added " .. n .. " x " .. Q.plain(r.name) .. " to your shopping list.") or Q.plain(why or ""))
  end
  button("Shop 1", x + 14, by, bw, function() shop(1) end,
    { label = "Shop 1 " .. Q.plain(r.name), tip = "Shop for one craft", tipText = "Adds this recipe's materials for one craft to the Shopping tab's list." })
  button("Shop 5", x + 14 + (bw + 6), by, bw, function() shop(5) end,
    { label = "Shop 5 " .. Q.plain(r.name), tip = "Shop for five crafts", tipText = "Adds this recipe's materials for five crafts to the Shopping tab's list." })
  button("Chart", x + 14 + 2 * (bw + 6), by, bw, function() if r.productID then chartItem(r.productID, "movers") end end,
    { label = "Chart " .. Q.plain(rec.product), enabled = r.productID ~= nil and A().store().items[r.productID] ~= nil,
      tip = "Chart it", tipText = "Opens the Market page with this item's price chart." })
  button("Shopping", x + 14 + 3 * (bw + 6), by, w - 28 - 3 * (bw + 6), function() view.shopSource = "mine"; P.open("shopping") end,
    { label = "Open Shopping", style = "ghost" })
end

function pages.crafting(W, top, H)
  local CF = ns.auctionCraft
  local bottom = top + H
  if not CF then text("Craft for Profit isn't loaded.", 16, top + 8, W - 32, "small", ns.C.dim); return end
  local opts = craftOpts()
  -- for: your professions, each of them, or all
  local profs = CF.mine()
  local scopes, labels, lit = { "mine" }, { "Mine" }, nil
  for _, p in ipairs(profs) do scopes[#scopes + 1] = p.key; labels[#labels + 1] = p.name end
  scopes[#scopes + 1] = "all"; labels[#labels + 1] = "All"
  for i, s in ipairs(scopes) do if s == opts.scope then lit = i end end
  local sw = math.min(W - 32 - 320, 96 * #labels)
  proPills(16, top, sw, 22, labels, lit, function(i) view.craftScope = scopes[i]; offsets.crafts = 0; view.craftSel = nil end, "For ",
    { "Your crafting professions together." })
  local flabels, flit, ftips = {}, nil, {}
  for i, e in ipairs(CF.FILTERS) do flabels[i] = e[1]; ftips[i] = e[3]; if e[2] == opts.filter then flit = i end end
  proPills(W - 16 - 300, top, 300, 22, flabels, flit, function(i) view.craftFilter = CF.FILTERS[i][2]; offsets.crafts = 0 end, "Show ", ftips)
  local y = top + 30
  local rows, info = CF.rows(opts)
  local best, bestDay = info.best, info.bestDay
  local knownN = CF.knownCount()
  statStrip(16, y, W - 32, 46, {
    { "RECIPES", tostring(info.recipes), info.unpriced > 0 and (info.unpriced .. " without prices") or "all priced", ns.C.gold,
      "Recipes that make an item, for this choice. Those without prices need a scan (or Check prices above)." },
    { "PROFITABLE", tostring(info.profitable), info.priced > 0 and ("of " .. info.priced .. " priced") or nil, info.profitable > 0 and GREEN or ns.C.dim,
      "Recipes whose product fetches more after the 5% cut (or from a vendor) than the materials cost now." },
    { "BEST CRAFT", best and shortSigned(best.f.profit) or "--", best and Q.plain(best.rec.product) or nil, best and GREEN or ns.C.dim,
      "The most profit per craft." , best and function() view.craftSel = best.name; view.craftSort = "profit" end },
    { "BEST A DAY", bestDay and shortSigned(bestDay.perDay) or "--", bestDay and Q.plain(bestDay.rec.product) or "needs sales seen", bestDay and MINT or ns.C.dim,
      "Profit per craft times the sales a day the Codex has seen: what the market can take.", bestDay and function() view.craftSel = bestDay.name; view.craftSort = "day" end },
    { "KNOWN", tostring(knownN), knownN == 0 and "open your crafting window" or "recipes seen", knownN > 0 and CYAN or ORANGE,
      "Recipes your crafting window has shown this character. Open each profession's window once to fill it." },
  })
  y = y + 54
  local lw = math.floor((W - 48) * 0.58)
  local rw = W - 48 - lw
  local rx = 16 + lw + 16
  card(16, y, lw, bottom - y, "WHAT TO CRAFT", nil)
  local slabels, slit, stips = {}, nil, {}
  for i, e in ipairs(CF.SORTS) do slabels[i] = e[1]; stips[i] = e[3]; if e[2] == opts.sort then slit = i end end
  proPills(16 + lw - 12 - 210, y + 6, 210, 18, slabels, slit, function(i) view.craftSort = CF.SORTS[i][2]; offsets.crafts = 0 end, "Sort ", stips)
  local sel
  for _, r in ipairs(rows) do if r.name == view.craftSel then sel = r end end
  sel = sel or rows[1]
  if #rows == 0 then
    local why
    if opts.scope == "mine" and #profs == 0 then
      why = "You have no crafting profession yet. Pick All to see what every recipe makes and what's worth learning."
    elseif info.recipes == 0 then
      why = opts.filter == "known" and "No recipes seen yet: open your crafting window once, then come back." or "No recipes for this choice."
    else
      why = "No prices for these recipes yet: Scan all, or click Check prices at the top."
    end
    text(why, 30, y + 40, lw - 28, "small", ns.C.dim, nil, true)
    P.scene("forge", 16, y + 62, lw, bottom - y - 66)
  else
    list("crafts", rows, 22, y + 32, lw - 12, 30, bottom - y - 38, function(r, ix, iy, iw)
      local on = sel and r.name == sel.name
      if on then rect(ix, iy, iw, 28, { ns.C.gold[1], ns.C.gold[2], ns.C.gold[3], 0.13 }) end
      framedIcon(r.productID, r.icon or itemIcon(r.productID), ix + 6, iy + 4, 20)
      local f = r.f
      local nameW = iw - 34 - 230
      text(Q.plain(r.rec.product) .. (r.rec.made ~= 1 and (" x" .. r.rec.made) or ""), ix + 34, iy + 2, nameW, "small", r.known and ns.C.light or ns.C.dim)
      local subText = CF_profName(r.prof) .. "  " .. r.yellow .. (r.known and "" or (r.reach and "  - learn it" or "  - needs " .. r.yellow))
      text(subText, ix + 34, iy + 15, nameW, "dim", ns.C.dim)
      text(signed(f.profit), ix + iw - 230, iy + 7, 104, "small", f.profit >= 0 and GREEN or RED, "RIGHT")
      local pt, pc = pctTag(f.pct)
      pill(pt, ix + iw - 120, iy + 6, 50, pc)
      text(r.perDay and (shortMoney(r.perDay) .. "/day") or (r.vol and "slow" or "--"), ix + iw - 66, iy + 7, 62, "dim", r.perDay and MINT or ns.C.dim, "RIGHT")
      hit(ix, iy, iw, 28, Q.plain(r.rec.product),
        "Materials " .. ns.money(f.cost) .. (f.net and (", sells for " .. ns.money(f.net) .. " after the cut") or "")
          .. (f.via == "vendor" and " (a vendor pays more)" or "") .. ". Click for the breakdown.",
        function() view.craftSel = r.name end, "Craft " .. Q.plain(r.name))
    end)
  end
  craftDetail(sel, rx, y, rw, bottom - y)
end

----------------------------------------------------------------------------
-- Upgrades: better gear listed now, for you or one of your characters (AuctionUpgrades.lua)
----------------------------------------------------------------------------
function P.upgradeOpts()
  return { slot = view.upSlot or "all", sort = view.upSort or "percent", soon = view.upSoon, best = not view.upAll }
end
do
  local function qualityColor(q)
    local c = (q or 1) ~= 1 and QUAL_RING[q]
    return c and { c[1], c[2], c[3], 1 } or ns.C.light
  end
  local function gain(r)
    if r.percent then return string.format("+%.1f%%", r.percent) end
    return "New"
  end
  -- a name as the game gives it: plain() would drop an accented name's letters
  local function who(c) return c.name:find("[\128-\255]") and c.name or Q.plain(c.name) end
  local function pick(list, value)
    local labels, tips, lit = {}, {}, nil
    for i, e in ipairs(list) do labels[i], tips[i] = e[1], e[3]; if e[2] == value then lit = i end end
    return labels, lit, tips
  end
  local function actionBtn(Up, c, r, x, y, w, h)
    local label, style, what = Up.action(c, r)
    proBtn(label, x, y, w, h, style, function() Up.click(c, r) end,
      { label = "Upgrade buy " .. r.name, enabled = (what == "check" or what == "buy") and A().isOpen(), lit = what == "buy", tip = label,
        tipText = what == "buy" and ("Buys it" .. (c.me and "." or (", to mail on to " .. who(c) .. ".")) .. " Nothing is bought without this click.")
          or what == "check" and "Looks up the listing first; the next click buys it, for at most 5% over the price shown." or nil })
  end

  local function sheet(Up, c, r, x, y, w, h)
    card(x, y, w, h, "THE UPGRADE", nil)
    if not r then
      text("Pick an upgrade on the left to see what it changes.", x + 14, y + 38, w - 28, "small", ns.C.dim, nil, true)
      return
    end
    local bottom = y + h
    framedIcon(r.id, r.icon or itemIcon(r.id), x + 14, y + 38, 32)
    text(Q.plain(r.name), x + 56, y + 37, w - 70, "head", qualityColor(r.quality))
    text(r.slotName .. (r.needs > 1 and ("  -  level " .. r.needs) or "") .. (r.level and ("  -  item level " .. r.level) or ""),
      x + 56, y + 56, w - 70, "dim", ns.C.dim)
    itemHit(x + 12, y + 36, w - 24, 36, r, nil, nil, "Upgrade item")
    local cy = y + 80
    text(gain(r), x + 14, cy, 90, "head", GREEN)
    text(r.soon and ("of the whole set, at level " .. r.soon) or (r.percent and "of the whole set's gear score" or "nothing worn to compare"),
      x + 84, cy + 3, w - 98, "dim", ns.C.dim)
    cy = cy + 22
    local held = Up.held(c, r)
    if held then text(held:sub(1, 1):upper() .. held:sub(2) .. ".", x + 14, cy, w - 28, "small", MINT); cy = cy + 16 end
    if r.fills then
      text("Fills an empty slot.", x + 14, cy, w - 28, "small", MINT); cy = cy + 16
    end
    for _, it in ipairs(r.replaces) do
      text("Replaces " .. Q.plain(it.name), x + 14, cy, w - 28, "small", qualityColor(it.quality))
      if it.key then itemHit(x + 12, cy - 1, w - 24, 15, { id = tonumber(it.key:match("item:(%d+)")), name = it.name, itemKey = it.key }, nil, nil, "Worn item") end
      cy = cy + 16
    end
    cy = cy + 4
    text("WHAT CHANGES", x + 14, cy, w - 28, "dim", ns.C.gold)
    cy = cy + 15
    local foot = bottom - 92
    local stats = Up.stats(r)
    if #stats == 0 then text("Its damage or effect: no stats differ.", x + 14, cy, w - 28, "small", ns.C.dim); cy = cy + 15 end
    for _, s in ipairs(stats) do
      if cy + 15 > foot - 16 then break end
      local n = math.abs(s.change)
      local shown = n % 1 > 0.05 and string.format("%.1f", n) or tostring(math.floor(n + 0.5))
      text(s.name, x + 14, cy, w - 28 - 60, "small", ns.C.light)
      text((s.change > 0 and "+" or "-") .. shown, x + w - 14 - 60, cy, 60, "small", s.change > 0 and GREEN or RED, "RIGHT")
      cy = cy + 15
    end
    for _, line in ipairs(r.notes) do
      if cy + 13 > foot then break end
      text(Q.plain(line), x + 14, cy, w - 28, "dim", line:find("^Train ") and ORANGE or ns.C.dim)
      cy = cy + 13
    end
    rect(x + 14, foot + 2, w - 28, 1, { ns.C.gold[1], ns.C.gold[2], ns.C.gold[3], 0.25 }, "ARTWORK")
    text("Price", x + 14, foot + 9, 60, "small", ns.C.dim)
    text(ns.money(r.price), x + 84, foot + 7, w - 98, "head", ns.C.light, "RIGHT")
    local age = A().age and A().age(r.at)
    text((r.n or 1) .. " listed" .. (age and (", seen " .. age) or ""), x + 14, foot + 26, w - 28, "dim", ns.C.dim)
    local bw = math.floor((w - 28 - 8) / 2)
    actionBtn(Up, c, r, x + 14, bottom - 46, bw, 24)
    proBtn("Price chart", x + 14 + bw + 8, bottom - 46, bw, 24, "ghost", function() chartItem(r.id, "movers") end,
      { label = "Upgrade chart", tip = "Price chart", tipText = "Opens this item on the Market tab." })
    if not c.me then text("For " .. who(c) .. ": it comes to your mailbox, then mail it on.", x + 14, bottom - 17, w - 28, "dim", CYAN) end
  end

  function pages.upgrades(W, top, H)
    local Up = ns.auctionUpgrades
    local bottom = top + H
    if not (Up and ns.characters) then
      text("Turn on the Stats Codex and Loot Codex add-ons for gear upgrades.", 16, top + 8, W - 32, "small", ns.C.dim, nil, true)
      return
    end
    local opts = P.upgradeOpts()
    -- 1. who it's for
    local c, chars = Up.character()
    local per = #chars > 6 and 6 or #chars
    local first = math.min(view.upWho or 0, math.max(0, math.floor((#chars - 1) / 6)) * 6)
    local labels, tips, lit, shown = {}, {}, nil, {}
    for i = first + 1, math.min(#chars, first + per) do
      local e = chars[i]
      shown[#shown + 1] = e
      labels[#labels + 1] = who(e)
      tips[#tips + 1] = (e.me and "You: " or "") .. "level " .. (e.rec.level or "?") .. (e.rec.spec and (", rated for " .. Q.plain(e.rec.spec)) or "") .. "."
      if c and e.key == c.key then lit = #shown end
    end
    if #chars > 6 then labels[#labels + 1] = "More"; tips[#tips + 1] = "Your other characters here." end
    text("For", 16, top + 4, 26, "dim", ns.C.gold)
    if #labels > 0 then
      proPills(44, top, math.min(W - 60, 118 * #labels), 22, labels, lit, function(i)
        if shown[i] then Up.who = shown[i].key; offsets.upgrades = 0; view.upSel = nil
        else view.upWho = first + 6 < #chars and first + 6 or 0 end
      end, "For ", tips)
    end
    if #chars == 1 then
      text("Log in to your other characters once and they join this row.", 44 + 118 + 12, top + 5, W - 190, "dim", ns.C.dim)
    end
    -- 2. which slots, levels, how many, how dear
    local y = top + 28
    local room = W - 32 - 36
    local x = 16
    local sl, sLit, sTips = pick(Up.SLOTS, opts.slot)
    local w1 = math.floor(room * 0.34)
    proPills(x, y, w1, 20, sl, sLit, function(i) view.upSlot = Up.SLOTS[i][2]; offsets.upgrades = 0 end, "Slots ", sTips)
    x = x + w1 + 12
    local w2 = math.floor(room * 0.16)
    proPills(x, y, w2, 20, { "Now", "Soon" }, opts.soon and 2 or 1, function(i) view.upSoon = i == 2 or nil; offsets.upgrades = 0 end, "Wear ",
      { "Only what can be worn at this level.", "Adds gear for the next " .. Up.AHEAD .. " levels, tagged with the level it needs." })
    x = x + w2 + 12
    local w3 = math.floor(room * 0.18)
    proPills(x, y, w3, 20, { "Best", "All" }, opts.best and 1 or 2, function(i) view.upAll = i == 2 or nil; offsets.upgrades = 0 end, "List ",
      { "Only the first in each slot.", "Every upgrade." })
    x = x + w3 + 12
    local pl, pLit = pick(Up.PRICES, ns.db().upgradePrice or "mine")
    proPills(x, y, W - 16 - x, 20, pl, pLit, function(i) ns.db().upgradePrice = Up.PRICES[i][2]; offsets.upgrades = 0 end, "Spend ",
      { "What you can pay now.", "Up to 1 gold each.", "Up to 5 gold each.", "Up to 20 gold each.", "Any price." })
    y = y + 28

    local rows, info, building = Up.rows(c, opts)
    if not rows then
      text(info, 16, y + 10, W - 32, "small", ns.C.dim, nil, true)
      P.scene("forge", 16, y + 30, W - 32, bottom - y - 34)
      return
    end
    -- 3. the figures
    local best, cheap
    for _, r in ipairs(rows) do
      if not best or (r.percent or 0) > (best.percent or 0) then best = r end
      if not cheap or r.price < cheap.price then cheap = r end
    end
    statStrip(16, y, W - 32, 46, {
      { "UPGRADES", building and "..." or tostring(#rows), opts.best and "best of each slot" or "in your price range", ns.C.gold,
        "Gear listed at the last look that scores higher than what " .. (c.me and "you wear" or (who(c) .. " wears")) .. "." },
      { "BEST", best and gain(best) or "--", best and Q.plain(best.name) or nil, best and GREEN or ns.C.dim,
        "The one that adds the most to the whole set.", best and function() view.upSel = best.key end },
      { "CHEAPEST", cheap and shortMoney(cheap.price) or "--", cheap and Q.plain(cheap.name) or nil, cheap and MINT or ns.C.dim,
        "The cheapest upgrade.", cheap and function() view.upSel = cheap.key end },
      { "TOO DEAR", tostring(info.dear), "over your limit", info.dear > 0 and ORANGE or ns.C.dim,
        "Upgrades that cost more than the Spend choice allows." },
      { "GEAR READ", tostring(info.listed), info.unknown > 0 and (info.unknown .. (info.unknown == 1 and " needs" or " need") .. " a paged scan") or "listed", CYAN,
        "Listed gear the Codex rated. Gear with a random bonus (\"of the Monkey\") is only read by a paged scan, or by Check prices: until then the Codex can't tell which bonus it has." },
    })
    y = y + 54

    -- 4. the list and the chosen one
    local lw = math.floor((W - 48) * 0.62)
    local rx, rw = 16 + lw + 16, W - 48 - lw
    card(16, y, lw, bottom - y, "FOR " .. (c.me and "YOU" or (c.name:find("[\128-\255]") and who(c) or who(c):upper())), nil)
    local tl, tLit, tTips = pick(Up.SORTS, opts.sort)
    proPills(16 + lw - 12 - 200, y + 6, 200, 18, tl, tLit, function(i) view.upSort = Up.SORTS[i][2]; offsets.upgrades = 0 end, "Sort ", tTips)
    local sel
    for _, r in ipairs(rows) do if r.key == view.upSel then sel = r end end
    sel = sel or rows[1]
    if #rows == 0 then
      local why
      if building then why = "Rating the listed gear..."
      elseif info.listed == 0 then why = "No listed gear on record yet: click Scan all at the top, then come back."
      elseif info.dear > 0 then why = "Nothing better within this price: " .. info.dear .. (info.dear == 1 and " upgrade costs" or " upgrades cost") .. " more. Pick a higher Spend."
      elseif info.total > 0 then why = "Nothing for these choices. Try All slots, or Soon for the next levels."
      else why = "Nothing listed beats what " .. (c.me and "you wear" or (who(c) .. " wears")) .. " right now." end
      text(why, 30, y + 40, lw - 28, "small", ns.C.dim, nil, true)
      P.scene("forge", 16, y + 62, lw, bottom - y - 66)
    else
      list("upgrades", rows, 22, y + 32, lw - 12, 38, bottom - y - 38, function(r, ix, iy, iw)
        if r == sel then rect(ix, iy, iw, 36, { ns.C.gold[1], ns.C.gold[2], ns.C.gold[3], 0.13 }) end
        framedIcon(r.id, r.icon or itemIcon(r.id), ix + 6, iy + 5, 26)
        local bw = 96
        local nameW = iw - 42 - 128 - bw - 8
        text(Q.plain(r.name), ix + 42, iy + 4, nameW, "small", qualityColor(r.quality))
        local have = Up.held(c, r)
        local sub = have or (r.fills and "fills an empty slot" or ("over " .. Q.plain(r.replaces[1].name)))
        text(r.slotName .. ", " .. sub, ix + 42, iy + 20, nameW, "dim", have and MINT or ns.C.dim)
        text(gain(r), ix + 42 + nameW, iy + 4, 124, "small", GREEN, "RIGHT")
        text(shortMoney(r.price) .. (r.soon and ("  |cffff9933level " .. r.soon .. "|r") or r.train and "  |cffff9933train|r" or ""),
          ix + 42 + nameW, iy + 20, 124, "dim", ns.C.light, "RIGHT")
        itemHit(ix, iy, iw - bw - 8, 36, r, "Click to see what changes.", function() view.upSel = r.key end, "Upgrade " .. r.name)
        actionBtn(Up, c, r, ix + iw - bw - 4, iy + 6, bw, 24)
      end)
    end
    sheet(Up, c, sel, rx, y, rw, bottom - y)
  end
end

-- Farms: where to farm gold at your level (AuctionFarms.lua). A trading-desk look: a strip of
-- figures (your run, the best farms, your best timed run, how fresh the prices are), the ranked list
-- with a bar against the top farm, and the farm's sheet: the estimate split by source, the drops
-- with their share, and YOUR RUNS (Start run / Stop run times a farm with your real loot).
local KIND_COLOR = { mobs = { 0.74, 0.64, 1 }, -- not red: here red is a loss
  ore = ORANGE, herbs = GREEN, fish = CYAN }
local KIND_TAG = { mobs = "MOBS", ore = "MINING", herbs = "HERBS", fish = "FISHING" }
local FIT_COLOR = { good = GREEN, easy = MINT, hard = ORANGE, grey = { 0.6, 0.6, 0.6 }, gather = CYAN }
local SOURCE_COLOR = { drops = GREEN, coin = { 1, 0.82, 0.2 }, skin = ORANGE }
local function farmOpts() return { scope = view.farmScope or "level", kind = view.farmKind or "all", sort = view.farmSort or "gold" } end
local function hexOf(c) return string.format("|cff%02x%02x%02x", math.floor(c[1] * 255), math.floor(c[2] * 255), math.floor(c[3] * 255)) end
local function spanText(s)
  s = math.floor(tonumber(s) or 0)
  if s < 60 then return s .. " s" end
  local h, m = math.floor(s / 3600), math.floor(s / 60) % 60
  if h > 0 then return h .. " h" .. (m > 0 and (" " .. m .. " min") or "") end
  return m .. " min"
end
local function ageText(s)
  if not s then return "no prices" end
  if s < 3600 then return "fresh" end
  if s < 86400 then return math.floor(s / 3600) .. " h old" end
  return math.floor(s / 86400) .. (s < 172800 and " day old" or " days old")
end
local function perUnit(each)
  if each >= 1 then return string.format("%.1f", each) end
  if each < 0.095 then return (string.format("%.1f%%", each * 100):gsub("%.0%%", "%%%%")) end
  return math.floor(each * 100 + 0.5) .. "%"
end

-- YOUR RUNS at the foot of the sheet: the live run, or your record and Start run.
local function farmRuns(f, r, x, y, w)
  local GF = ns.auctionFarms
  rect(x + 14, y, w - 28, 1, { ns.C.gold[1], ns.C.gold[2], ns.C.gold[3], 0.25 }, "ARTWORK")
  text("YOUR RUNS", x + 14, y + 8, 140, "dim", ns.C.gold)
  local mine = GF.yours(f)
  local zoneLine
  if mine and mine.perHour then
    zoneLine = "Coin you looted in " .. Q.plain(mine.zone) .. ": " .. ns.money(mine.perHour) .. " an hour over " .. spanText(mine.seconds) .. " (coin only)."
  elseif mine and mine.total > 0 then
    zoneLine = "You've spent " .. spanText(mine.total) .. " in " .. Q.plain(mine.zone) .. "; the coin you loot there counts from now on."
  end
  hit(x + 14, y + 6, 120, 14, "Your runs",
    "Start run, farm, then Stop run when you leave: the Codex counts the coin you loot and everything that lands in your bags, at the same prices as the estimate, less repairs. Mail, auctions, quest rewards and shopping never count. A run started elsewhere begins when you reach the farm."
      .. (zoneLine and ("\n\n" .. zoneLine) or ""))
  local fig = GF.runFigures()
  local bw = 110
  local tx, tw = x + 14, w - 28 - bw - 10
  if fig and fig.key == f.key and fig.waiting then
    text("Waiting", tx, y + 24, tw, "head", CYAN)
    text("The run starts by itself when you reach " .. Q.plain(GF.zoneText(f)) .. ".", tx, y + 42, tw, "dim", ns.C.light, nil, true)
    button("Drop run", x + w - 14 - bw, y + 26, bw, function() GF.stopRun() end,
      { style = "danger", label = "Stop farm run", tip = "Drop run", tipText = "Forgets the run before it starts." })
    return
  end
  if fig and fig.key == f.key then
    local ph = fig.perHour
    text((ph and (ns.money(math.max(0, ph)) .. " an hour") or "Timing...") , tx, y + 24, tw, "head", ph and (ph >= r.perHour and GREEN or ORANGE) or CYAN)
    text(spanText(fig.seconds) .. ": " .. shortMoney(math.max(0, fig.value)) .. " so far (drops " .. shortMoney(math.max(0, fig.itemValue))
      .. ", other loot " .. shortMoney(fig.other) .. ", coin " .. signed(fig.coin) .. ")", tx, y + 42, tw, "dim", ns.C.light)
    local vs = ph and r.perHour > 0 and math.floor((ph - r.perHour) * 100 / r.perHour + 0.5)
    text(vs and ((vs >= 0 and "+" or "") .. vs .. "% against the estimate") or "Figures show after a minute.", tx, y + 56, tw, "dim",
      vs and (vs >= 0 and GREEN or ORANGE) or ns.C.dim)
    if (fig.away or 0) >= 60 then
      text("Away from the farm " .. spanText(fig.away) .. ": the run stops itself after " .. math.floor(GF.AWAY_STOP / 60) .. " min away.",
        tx, y + 72, w - 28, "dim", ORANGE)
    elseif (fig.lost or 0) > 0 then
      text(spanText(fig.lost) .. " away from the farm isn't counted.", tx, y + 72, w - 28, "dim", ns.C.dim)
    end
    button("Stop run", x + w - 14 - bw, y + 26, bw, function() GF.stopRun() end,
      { style = "danger", label = "Stop farm run", tip = "Stop run", tipText = "Ends the run and keeps it in this farm's record (runs of 2 minutes or more)." })
    return
  end
  local rec = GF.record(f.key)
  if rec then
    text(ns.money(math.max(0, rec.perHour)) .. " an hour", tx, y + 24, tw, "head", rec.perHour >= r.perHour and GREEN or ORANGE)
    text(rec.runs .. (rec.runs == 1 and " run, " or " runs, ") .. spanText(rec.seconds) .. "  -  best " .. ns.money(math.max(0, tonumber(rec.best) or 0))
      .. " an hour", tx, y + 42, tw, "dim", ns.C.light)
    local vs = r.perHour > 0 and math.floor((rec.perHour - r.perHour) * 100 / r.perHour + 0.5)
    text(vs and ((vs >= 0 and "+" or "") .. vs .. "% against the estimate") or (zoneLine or ""), tx, y + 56, tw, "dim",
      vs and (vs >= 0 and GREEN or ORANGE) or ns.C.dim)
    -- the last runs, newest first, each coloured against the estimate
    local recent = GF.recent(f.key)
    if #recent > 0 then
      local parts, rows = {}, {}
      for _, run in ipairs(recent) do
        local ph2 = tonumber(run.perHour) or 0
        parts[#parts + 1] = hexOf(ph2 >= r.perHour and GREEN or ORANGE) .. shortMoney(math.max(0, ph2)) .. "|r"
        local when = type(date) == "function" and tonumber(run.at) and run.at > 0 and date("%b %d", run.at) or nil
        rows[#rows + 1] = (when and (when .. ": ") or "") .. ns.money(math.max(0, tonumber(run.value) or 0)) .. " in " .. spanText(run.seconds)
          .. ", " .. ns.money(math.max(0, ph2)) .. " an hour"
      end
      text("Last runs (an hour): " .. table.concat(parts, "  "), tx, y + 72, w - 28, "dim", ns.C.dim)
      hit(tx, y + 70, w - 28, 14, "Your last runs", table.concat(rows, "\n") .. "\n\nThe newest first; green beat the estimate.")
    end
    local tnow = tonumber(GetTime and GetTime()) or 0
    local armed = view.farmForget == f.key and tnow - (view.farmForgetAt or 0) < 5
    button(armed and "Click again" or "Forget runs", x + w - 14 - 110, y + 4, 110, function()
      if armed then GF.forget(f.key); view.farmForget = nil
      else view.farmForget, view.farmForgetAt = f.key, tnow end
    end, { style = armed and "danger" or "pill", h = 18, label = "Forget farm runs", tip = "Forget runs",
      tipText = "Clears your timed runs at this farm. Click twice within 5 seconds." })
  else
    text("Not timed yet", tx, y + 24, tw, "head", ns.C.dim)
    text("Start run to see what it really pays you: it begins when you get there.",
      tx, y + 42, tw, "dim", ns.C.dim, nil, true)
  end
  local other = fig and fig.farm
  button(other and "Time this one" or "Start run", x + w - 14 - bw, y + 26, bw, function() GF.startRun(f.key) end,
    { style = "emerald", label = "Start farm run", tip = "Start run",
      tipText = (other and ("Stops the run at " .. Q.plain(other.name) .. " first. ") or "") .. "Times a run here: the coin and the loot as they come in. Away from the farm it waits until you get there." })
end

local function farmDetail(row, x, y, w, h)
  card(x, y, w, h, "THE FARM", row and ns.auctionFarms.zoneText(row.f) or nil)
  if not row then
    text("Pick a farm on the left to see where its gold comes from, what each drop is worth and what your own runs there made.", x + 14, y + 38, w - 28, "small", ns.C.dim, nil, true)
    return
  end
  local GF = ns.auctionFarms
  local f, r = row.f, row.r
  local bottom = y + h
  text(Q.plain(f.name), x + 14, y + 36, w - 28 - 74 - 110, "head", ns.C.light)
  pill(KIND_TAG[f.kind] or "FARM", x + w - 14 - 66, y + 36, 66, KIND_COLOR[f.kind] or ns.C.gold)
  if GF.showWay then
    local on = GF.guiding() == f.key
    button(on and "Stop the way" or "Show the way", x + w - 14 - 66 - 108, y + 35, 102, function() GF.showWay(f.key) end,
      { style = on and "danger" or "pill", h = 18, label = on and "Stop farm guide" or "Way to farm", tip = on and "Stop the way" or "Show the way",
        tipText = on and "The arrow goes back to your quest step."
          or "The arrow, minimap and map pin lead you to where this farm's mobs or nodes spawn, then round them in a loop. Quests > Farms has every farm as a guide." })
  end
  local fit, fk = GF.fitText(f)
  text(fit .. "|cff9a9a9a  -  levels " .. f.lo .. "-" .. f.hi .. "|r", x + 14, y + 54, w - 28, "small", FIT_COLOR[fk] or ns.C.light)
  local cy = y + 70
  if r.needs then cy = cy + text(r.needs .. ": the estimate is what it pays once you have it.", x + 14, cy, w - 28, "dim", ORANGE, nil, true) + 2 end
  cy = cy + text(Q.plain(f.where) .. "." .. (f.note and (" " .. Q.plain(f.note)) or ""), x + 14, cy, w - 28, "dim", ns.C.dim, nil, true) + 6
  -- the figure: gold an hour, and a bar split by where it comes from
  P.cell(x + 14, cy, w - 28, 44)
  rect(x + 14, cy, 2, 44, GREEN, "ARTWORK")
  text("GOLD AN HOUR (ESTIMATE)", x + 22, cy + 5, w - 40, "dim", ns.C.dim)
  text(r.perHour > 0 and ns.money(r.perHour) or "no prices yet", x + 22, cy + 3, w - 44, "head", r.perHour > 0 and GREEN or ns.C.dim, "RIGHT")
  local src = GF.sources(r)
  local bx, bwid = x + 22, w - 44
  rect(bx, cy + 22, bwid, 6, { 0, 0, 0, 0.5 })
  local total, off = 0, 0
  for _, e in ipairs(src) do total = total + e[2] end
  local legend = {}
  for i, e in ipairs(src) do
    local pw = i == #src and (bwid - off) or math.floor(bwid * e[2] / total)
    if pw > 0 then rect(bx + off, cy + 22, pw, 6, SOURCE_COLOR[e[3]] or ns.C.accent, "BORDER") end
    off = off + pw
    legend[#legend + 1] = hexOf(SOURCE_COLOR[e[3]] or ns.C.accent) .. e[1] .. "|r " .. shortMoney(e[2])
  end
  text(#legend > 0 and table.concat(legend, "   ") or "Nothing priced yet: Check prices (top right).", bx, cy + 31, bwid, "dim", ns.C.light)
  local split = {}
  for _, e in ipairs(src) do split[#split + 1] = e[1] .. ": " .. ns.money(e[2]) .. " (" .. math.floor(e[2] * 100 / math.max(1, total) + 0.5) .. "%)" end
  hit(x + 14, cy, w - 28, 44, "Gold an hour",
    (#split > 0 and (table.concat(split, "\n") .. "\n\n") or "") .. "Drops at your scans' prices after the 5% cut (or a vendor's, when more), the coin the mobs carry, what a vendor pays for the rest of their loot, and their hides with Skinning.")
  cy = cy + 52
  -- the drops: what one kill (node, cast) gives, an hour of them, and what that's worth
  local unit = f.kind == "mobs" and "kills" or (f.kind == "fish" and "casts" or "nodes")
  local per = f.kind == "mobs" and "A KILL" or (f.kind == "fish" and "A CAST" or "A NODE")
  local runTop = bottom - 96
  text("DROP", x + 14, cy, 120, "dim", ns.C.gold)
  text(per, x + w - 14 - 168, cy, 46, "dim", ns.C.gold, "RIGHT")
  text("AN HOUR", x + w - 14 - 132, cy, 60, "dim", ns.C.gold, "RIGHT")
  text("WORTH", x + w - 14 - 68, cy, 68, "dim", ns.C.gold, "RIGHT")
  hit(x + w - 14 - 118, cy - 2, 118, 14, "An hour", "About " .. f.kills .. " " .. unit .. " an hour; worth = after the 5% auction cut, or what a vendor pays when that's more.")
  cy = cy + 15
  local drops = {}
  for _, d in ipairs(r.drops) do drops[#drops + 1] = { d = d, each = d.per } end
  table.sort(drops, function(a2, b2) return (a2.d.total or -1) > (b2.d.total or -1) end)
  local dropSum = 0
  for _, e in ipairs(drops) do dropSum = dropSum + (e.d.total or 0) end
  local extra = (r.coin > 0 and 1 or 0) + (r.skin and 1 or 0)
  for i, e in ipairs(drops) do
    if cy + 18 + extra * 15 + 16 > runTop then
      text("+ " .. (#drops - i + 1) .. " more (the list on the left counts them)", x + 14, cy, w - 28, "dim", ns.C.dim)
      cy = cy + 15
      break
    end
    local d = e.d
    if d.total and dropSum > 0 then rect(x + 14, cy - 1, math.max(1, math.floor((w - 28) * d.total / dropSum)), 17, { GREEN[1], GREEN[2], GREEN[3], 0.08 }, "BORDER") end
    framedIcon(d.id, d.id and itemIcon(d.id) or "INV_Misc_QuestionMark", x + 16, cy, 14)
    text(Q.plain(d.name), x + 36, cy + 1, w - 14 - 172 - 36, "small", ns.C.light)
    text(perUnit(e.each), x + w - 14 - 168, cy + 1, 46, "small", ns.C.dim, "RIGHT")
    text(GF.unitText(d.units), x + w - 14 - 118, cy + 1, 46, "small", ns.C.light, "RIGHT")
    text(d.total and shortMoney(d.total) or d.needs and ("skill " .. d.needs) or "no price", x + w - 14 - 68, cy + 1, 68, "small",
      d.total and ns.C.light or ORANGE, "RIGHT")
    if d.id then itemHit(x + 14, cy - 1, w - 28, 17, { id = d.id, name = Q.plain(d.name) },
      (d.each and ((d.how == "vendor" and "A vendor pays " or "Sells for about ") .. ns.money(d.each) .. " each"
        .. (d.how == "vendor" and "" or " after the 5% cut")) or "No price yet: Check prices (top right) searches it.")
        .. (d.needs and ("\nNot counted: gathering it takes skill " .. d.needs .. ".") or "") .. "\nClick to chart it.",
      function() chartItem(d.id, "movers") end, "Chart " .. Q.plain(d.name)) end
    cy = cy + 18
  end
  if r.coin > 0 then
    text(f.coin and "Coin and vendor loot" or "Other loot, to a vendor", x + 36, cy, w - 28 - 120, "small", ns.C.dim)
    text(shortMoney(r.coin), x + w - 14 - 68, cy, 68, "small", ns.C.light, "RIGHT")
    hit(x + 14, cy - 1, w - 28, 15, f.coin and "Coin and vendor loot" or "Other loot, to a vendor",
      (f.coin and ("On average a kill gives " .. ns.money(f.coin) .. " in coin and ") or "On average a kill gives ")
        .. ns.money(f.loot or 0) .. " of greys, food and green gear at a vendor's price. A green worth more at auction is a bonus.")
    cy = cy + 15
  end
  if r.skin then
    local sk = r.skin
    local names, lines = {}, {}
    for _, s in ipairs(sk.items) do
      names[#names + 1] = Q.plain(s.name)
      lines[#lines + 1] = GF.unitText(s.units) .. " " .. Q.plain(s.name) .. " an hour" .. (s.total and (": " .. ns.money(s.total)) or ": no price yet")
    end
    text((sk.have and "Skinning: " or ("Needs Skinning " .. sk.skill .. ": ")) .. table.concat(names, ", "),
      x + 36, cy, w - 28 - 120, "small", sk.have and ns.C.dim or ORANGE)
    text(sk.total and ((sk.have and "" or "+") .. shortMoney(sk.total)) or "no price", x + w - 14 - 68, cy, 68, "small", sk.have and ns.C.light or ns.C.dim, "RIGHT")
    hit(x + 14, cy - 1, w - 28, 15, "Skinning", table.concat(lines, "\n") .. "\n\n" .. (sk.have and ("One skin a corpse, counted in the estimate."
      .. (sk.share < 1 and (" Your Skinning covers the mobs to level " .. sk.top .. "; all of them take " .. sk.full .. ".") or ""))
      or ("Not counted: these mobs need Skinning " .. sk.skill .. " (" .. (sk.rank and ("you have " .. sk.rank) or "you haven't learned it")
        .. "). With it the farm pays this much more an hour.")))
    cy = cy + 15
  end
  local age = GF.priceAge(r)
  local stale = r.unpriced > 0 or not age or age >= 86400
  if cy + 14 <= runTop then
    text("Prices: " .. ageText(age) .. (r.unpriced > 0 and (", " .. r.unpriced .. " unpriced") or "")
      .. (stale and "  -  Check prices (top right)" or ""), x + 14, cy + 2, w - 28, "dim", stale and ORANGE or ns.C.dim)
    hit(x + 14, cy, w - 28, 14, "Prices", "From your own scans, priced after the 5% cut. Check prices (top right) searches this farm's drops first, then the best farms'.")
  end
  farmRuns(f, r, x, runTop, w)
end

function pages.farms(W, top, H)
  local GF = ns.auctionFarms
  local bottom = top + H
  if not GF then text("Gold farms aren't loaded.", 16, top + 8, W - 32, "small", ns.C.dim); return end
  local opts = farmOpts()
  local labels, lit, tips = {}, nil, {}
  for i, e in ipairs(GF.SCOPES) do labels[i] = e[1]; tips[i] = e[3]; if e[2] == opts.scope then lit = i end end
  proPills(16, top, 220, 22, labels, lit, function(i) view.farmScope = GF.SCOPES[i][2]; offsets.farms = 0; view.farmSel = nil end, "Farms ", tips)
  local klabels, klit, ktips = {}, nil, {}
  for i, e in ipairs(GF.KINDS) do klabels[i] = e[1]; ktips[i] = e[3]; if e[2] == opts.kind then klit = i end end
  proPills(W - 16 - 260, top, 260, 22, klabels, klit, function(i) view.farmKind = GF.KINDS[i][2]; offsets.farms = 0; view.farmSel = nil end, "Kind ", ktips)
  local y = top + 30
  local rows, info = GF.rows(opts)
  local b, bm, bg = info.best, info.bestMobs, info.bestGather
  local fig = GF.runFigures()
  local first
  if fig then
    first = { "TIMING", fig.waiting and "waiting" or fig.perHour and (shortMoney(math.max(0, fig.perHour)) .. "/h") or spanText(fig.seconds), Q.plain(fig.farm.name), CYAN,
      "Your farm run: " .. spanText(fig.seconds) .. ", " .. ns.money(math.max(0, fig.value)) .. " so far. Click to open it.",
      function() view.farmSel, view.farmScope, view.farmKind = fig.key, "all", "all" end }
  else
    first = { "YOUR LEVEL", tostring(info.level), info.shown .. (info.shown == 1 and " farm" or " farms") .. " listed", ns.C.gold,
      "Farms open from one level under their mobs and stay listed until eight levels over them. Gathering loops your skill covers always stay." }
  end
  local rk, rrec = GF.bestRecord()
  local rf = rk and GF.find(rk)
  local bAge = b and GF.priceAge(b.r)
  statStrip(16, y, W - 32, 46, {
    first,
    { "BEST FARM", b and shortMoney(b.r.perHour) .. "/h" or "--", b and Q.plain(b.f.name) or nil, b and GREEN or ns.C.dim,
      "The most gold an hour you can farm now, by your scans' prices.", b and function() view.farmSel = b.key end },
    { "BEST MOBS", bm and shortMoney(bm.r.perHour) .. "/h" or "--", bm and Q.plain(GF.zoneText(bm.f)) or nil, bm and RED or ns.C.dim,
      "The best killing farm for your level.", bm and function() view.farmSel = bm.key end },
    { "BEST GATHERING", bg and shortMoney(bg.r.perHour) .. "/h" or "--", bg and Q.plain(bg.f.name) or "needs a skill", bg and GREEN or ns.C.dim,
      "The best mining, herb or fishing loop your skills allow.", bg and function() view.farmSel = bg.key end },
    { "YOUR BEST RUN", rrec and (shortMoney(math.max(0, rrec.perHour)) .. "/h") or "--", rf and Q.plain(rf.name) or "none timed", rrec and MINT or ns.C.dim,
      "Your best timed farm, by the gold an hour your runs there made. Start run on a farm's sheet times one.",
      rk and function() view.farmSel, view.farmScope, view.farmKind = rk, "all", "all" end },
    { "PRICES", info.unpriced > 0 and (info.unpriced .. " unpriced") or ageText(bAge), info.unpriced > 0 and "Check prices" or "best farm",
      (info.unpriced > 0 or not bAge or bAge >= 86400) and ORANGE or MINT,
      "How fresh the prices behind the estimates are. Farms with unpriced drops leave those out of their gold an hour: Check prices (top right) searches them." },
  })
  y = y + 54
  local lw = math.floor((W - 48) * 0.52)
  local rw = W - 48 - lw
  local rx = 16 + lw + 16
  card(16, y, lw, bottom - y, "WHERE TO FARM", nil)
  local slabels, slit, stips = {}, nil, {}
  for i, e in ipairs(GF.SORTS) do slabels[i] = e[1]; stips[i] = e[3]; if e[2] == opts.sort then slit = i end end
  proPills(16 + lw - 12 - 186, y + 6, 186, 18, slabels, slit, function(i) view.farmSort = GF.SORTS[i][2]; offsets.farms = 0 end, "Sort ", stips)
  local sel
  for _, row in ipairs(rows) do if row.key == view.farmSel then sel = row end end
  sel = sel or rows[1]
  local topPH = 0
  for _, row in ipairs(rows) do if not row.r.needs and row.fits then topPH = math.max(topPH, row.r.perHour) end end
  if topPH == 0 then for _, row in ipairs(rows) do topPH = math.max(topPH, row.r.perHour) end end
  if #rows == 0 then
    text(opts.scope == "level" and "No farm on the list suits your level yet: " .. GF.startText() .. ", gathering loops sooner with the profession. Pick All levels to see them all." or "No farms for this choice.",
      30, y + 40, lw - 28, "small", ns.C.dim, nil, true)
  else
    list("farms", rows, 22, y + 34, lw - 12, 32, bottom - y - 40, function(row, ix, iy, iw, n)
      local f, r = row.f, row.r
      local on = sel and row.key == sel.key
      local dim = r.needs or not row.fits
      local timing = fig and fig.key == f.key
      if on then rect(ix, iy, iw, 30, { ns.C.gold[1], ns.C.gold[2], ns.C.gold[3], 0.13 }) end
      rect(ix, iy + 2, 3, 26, KIND_COLOR[f.kind] or ns.C.gold, "ARTWORK")
      text(tostring(n), ix + 5, iy + 9, 18, "dim", n <= 3 and ns.C.gold or ns.C.dim, "CENTER")
      local first = f.drops[1] and r.drops[1]
      framedIcon(first and first.id, first and first.id and itemIcon(first.id) or "INV_Misc_QuestionMark", ix + 26, iy + 5, 20)
      local nameW = iw - 54 - 172
      text(Q.plain(f.name), ix + 54, iy + 3, nameW, "small", dim and ns.C.dim or ns.C.light)
      local rec = GF.record(f.key)
      local sub = Q.plain(GF.zoneText(f)) .. "  " .. f.lo .. "-" .. f.hi
      if r.needs then sub = "|cffff9933" .. r.needs .. "|r  " .. sub
      elseif rec then sub = sub .. "  " .. hexOf(MINT) .. "you " .. shortMoney(math.max(0, rec.perHour)) .. "/h|r" end
      text(sub, ix + 54, iy + 16, nameW, "dim", ns.C.dim)
      if timing then pill("TIMING", ix + iw - 168, iy + 7, 58, CYAN)
      else pill(KIND_TAG[f.kind] or "FARM", ix + iw - 168, iy + 7, 58, KIND_COLOR[f.kind] or ns.C.gold) end
      text(r.perHour > 0 and (shortMoney(r.perHour) .. "/h") or "--", ix + iw - 104, iy + 3, 100, "small",
        r.perHour > 0 and (dim and ns.C.dim or GREEN) or ns.C.dim, "RIGHT")
      if r.perHour > 0 and topPH > 0 then bar(ix + iw - 104, iy + 20, 100, 4, r.perHour / topPH, dim and { 0.45, 0.45, 0.45 } or GREEN) end
      local fit = GF.fitText(f)
      hit(ix, iy, iw, 30, Q.plain(f.name),
        Q.plain(GF.zoneText(f)) .. ", levels " .. f.lo .. "-" .. f.hi .. ". " .. fit .. ".\nAbout " .. ns.money(r.perHour) .. " an hour"
          .. (r.unpriced > 0 and (" (" .. r.unpriced .. " drop" .. (r.unpriced == 1 and "" or "s") .. " not priced yet)") or "") .. "."
          .. (rec and ("\nYour runs: " .. ns.money(math.max(0, rec.perHour)) .. " an hour over " .. spanText(rec.seconds) .. ".") or "")
          .. "\nClick for the breakdown.",
        function() view.farmSel = row.key end, "Farm " .. Q.plain(f.name))
    end)
  end
  farmDetail(sel, rx, y, rw, bottom - y)
end

local function namesOf(rows, n)
  local out, seen = {}, {}
  for _, r in ipairs(rows) do
    if #out >= n then break end
    if r.name and not seen[r.name] then seen[r.name] = true; out[#out + 1] = r.name end
  end
  return out
end
P.REFRESH = {
  overview = { "Update", "Searches your bags and what your guide needs again, and reads your auctions.", function()
    local n = A().scanBags(true) + A().scanNeeds()
    T().queryOwned()
    return "Updating: " .. n .. " searches queued, your auctions read again."
  end },
  market = { "Recheck movers", "Searches the items on this page again now, so their lines and changes are fresh.", function()
    local rows = {}
    local lists = view.marketMode == "hot" and { M().hot(15), M().signals(15) }
      or view.marketMode == "sales" and { M().topSellers(15), M().salesMovers(15) } or { M().gainers(15), M().losers(15) }
    if view.marketMode == "trades" then
      lists = { M().record().holdings }
    end
    for _, l in ipairs(lists) do for _, r in ipairs(l) do rows[#rows + 1] = r end end
    if view.market then local p = A().price(view.market); if p and p.name then table.insert(rows, 1, { name = p.name }) end end
    return "Rechecking " .. A().searchNames(namesOf(rows, 30)) .. " items."
  end },
  deals = { "Recheck deals", "Queries exact live listings for the deals on this page: gone ones drop off, and ready deals show their exact buy total.", function()
    local listRows = T().deals(view.deals, view.hidden)
    local first = (offsets.deals or 0) + 1
    local ordered = {}
    for i = first, #listRows do ordered[#ordered + 1] = listRows[i] end
    for i = 1, first - 1 do ordered[#ordered + 1] = listRows[i] end
    local n = T().recheckDeals(ordered)
    return "Rechecking " .. n .. (n == 1 and " deal" or " deals") .. " with live listing checks.", n
  end },
  selling = { "Reprice bags", "Checks everything you could sell against what's listed now, reads your auctions and checks them for undercuts.", function()
    local n = T().checkBagPrices(true)
    if n == 0 then n = A().scanBags(true) end
    T().queryOwned()
    if #T().mine.list > 0 then ns.after(1, T().checkUndercuts) end
    return "Repricing " .. n .. " items from your bags."
  end },
  crafting = { "Check prices", "Searches the products and materials of the recipes at the top of the list, and the ones without prices, so the profits are fresh.", function()
    local CF = ns.auctionCraft
    if not CF then return "Craft for Profit isn't loaded.", 0 end
    local rows, info = CF.rows(craftOpts())
    local n = A().searchNames(CF.searchList(rows, info, 15))
    return "Checking " .. n .. (n == 1 and " item" or " items") .. " for Craft for Profit.", n
  end },
  upgrades = { "Check prices", "Searches the upgrades at the top of the list again now: new prices, and the ones already sold drop off.", function()
    local Up = ns.auctionUpgrades
    local who = Up and Up.character()
    local n = who and Up.recheck(who, P.upgradeOpts(), 20) or 0
    return "Checking " .. n .. (n == 1 and " upgrade" or " upgrades") .. ".", n
  end },
  farms = { "Check prices", "Searches the drops of the farm you picked and of the farms at the top of the list, and any without a price, so the gold an hour is fresh.", function()
    local GF = ns.auctionFarms
    if not GF then return "Gold farms aren't loaded.", 0 end
    local n = A().searchNames(GF.searchList((GF.rows(farmOpts())), 20, view.farmSel))
    return "Checking " .. n .. (n == 1 and " item" or " items") .. " for the gold farms.", n
  end },
  shopping = { "Check prices", "Searches the listings of everything on this shopping list now: each row then shows exactly what buying it costs.", function()
    local Sp = ns.auctionShop
    local n = Sp and Sp.checkAll(Sp.rows(view.shopSource or "all")) or 0
    return "Checking " .. n .. (n == 1 and " item" or " items") .. " on your shopping list.", n
  end },
  scan = { "Scan my bags", "Each item you could sell whose price is older than 30 minutes.", function()
    return "Searching " .. A().scanBags() .. " items from your bags."
  end },
}

-- The ticker's items: per move a button with the icon, the name, the price, an up or down arrow
-- and the change on a coloured tag, then a small diamond before the next one.
local ARROW_UP, ARROW_DOWN = "Interface\\Buttons\\Arrow-Up-Up", "Interface\\Buttons\\Arrow-Down-Up"
local function tickerItem(track, i)
  local it = track.items[i]
  if it then return it end
  it = CreateFrame("Button", nil, track)
  it:SetHeight(22)
  it.glow = it:CreateTexture(nil, "BACKGROUND")
  it.glow:SetAllPoints()
  it.glow:SetColorTexture(1, 1, 1, 0.08)
  it.glow:Hide()
  it.icon = it:CreateTexture(nil, "ARTWORK")
  it.icon:SetSize(16, 16)
  it.icon:SetPoint("LEFT", it, "LEFT", 4, 0)
  it.name = it:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  it.price = it:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  it.arrow = it:CreateTexture(nil, "ARTWORK")
  it.arrow:SetSize(12, 12)
  it.tag = it:CreateTexture(nil, "BORDER")
  it.tag:SetHeight(14)
  it.pct = it:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  it.sep = it:CreateTexture(nil, "ARTWORK")
  it.sep:SetSize(4, 4)
  for _, fs in ipairs({ it.name, it.price, it.pct }) do fs:SetWordWrap(false); fs:SetJustifyH("LEFT") end
  it:SetScript("OnEnter", function(self)
    self.glow:Show()
    ns.art.showTip(self)
  end)
  it:SetScript("OnLeave", function(self)
    self.glow:Hide()
    ns.art.hideTip(self)
  end)
  track.items[i] = it
  return it
end

-- Lays one copy of the moves out on a track; returns its width.
local function fillTrack(track, rows, limit)
  local x = 0
  local tnow = now()
  for _, it in ipairs(track.items) do it:Hide() end
  for i, r in ipairs(rows) do
    local it = tickerItem(track, i)
    local hasMove = r.change and r.change ~= 0
    local up = (r.change or 0) > 0
    local fresh = r.live or (r.at and (tnow - r.at <= 90))
    local c = r.live and MINT or (hasMove and M().pctColor(r.change) or CYAN)
    ns.setIcon(it.icon, itemIcon(r.id))
    it.name:SetText(Q.plain(r.name))
    if r.live then
      it.name:SetTextColor(MINT[1], MINT[2], MINT[3])
    elseif fresh then
      it.name:SetTextColor(1, 0.93, 0.62)
    else
      it.name:SetTextColor(ns.C.gold[1], ns.C.gold[2], ns.C.gold[3])
    end
    it.name:ClearAllPoints(); it.name:SetPoint("LEFT", it, "LEFT", 24, 0)
    local nw = math.min(150, tonumber(it.name:GetStringWidth()) or 60)
    it.name:SetWidth(nw)
    it.price:SetText(ns.money(r.last))
    it.price:ClearAllPoints(); it.price:SetPoint("LEFT", it, "LEFT", 24 + nw + 6, 0)
    local pw = tonumber(it.price:GetStringWidth()) or 40
    it.price:SetWidth(pw + 2)
    local ax = 24 + nw + 6 + pw + 6
    local tx = ax
    if hasMove then
      local file = up and ARROW_UP or ARROW_DOWN
      it.arrow:ClearAllPoints(); it.arrow:SetPoint("LEFT", it, "LEFT", ax, 0)
      if ns.art.hasFile(file) and it.arrow:SetTexture(file) ~= false then
        it.arrow:SetVertexColor(c[1], c[2], c[3])
        it.arrow:Show()
      else
        it.arrow:Hide()
      end
      tx = ax + 14
    else
      it.arrow:Hide()
    end
    local badge = r.live and (hasMove and ("DEAL " .. M().pctText(r.change)) or "SNIPE DEAL")
      or (hasMove and M().pctText(r.change) or "LIVE")
    it.pct:SetText(badge)
    it.pct:SetTextColor(c[1], c[2], c[3])
    local cw = (tonumber(it.pct:GetStringWidth()) or 24) + 10
    it.tag:ClearAllPoints(); it.tag:SetPoint("LEFT", it, "LEFT", tx, 0)
    it.tag:SetWidth(cw)
    it.tag:SetColorTexture(c[1], c[2], c[3], r.live and 0.28 or 0.2)
    it.pct:ClearAllPoints(); it.pct:SetPoint("LEFT", it, "LEFT", tx + 5, 0)
    it.pct:SetWidth(cw - 6)
    local w = tx + cw + 8
    it.sep:ClearAllPoints(); it.sep:SetPoint("CENTER", it, "LEFT", w + 6, 0)
    it.sep:SetColorTexture(fresh and CYAN[1] or ns.C.gold[1], fresh and CYAN[2] or ns.C.gold[2], fresh and CYAN[3] or ns.C.gold[3], fresh and 0.85 or 0.5)
    w = w + 14
    it:SetWidth(w)
    it:ClearAllPoints(); it:SetPoint("LEFT", track, "LEFT", x, 0)
    it.tipTitle, it.tipText, it.codexLabel = r.name, moverTip(r), "Ticker " .. r.name
    local id = r.id
    it:SetScript("OnClick", function() chartItem(id, "movers") end)
    if limit and x + w > limit then it:Hide() else it:Show() end
    x = x + w
  end
  track:SetWidth(math.max(1, x))
  return x
end

drawTicker = function(y, w)
  local C = ns.C
  ticker.lastW = w
  ticker.seenVersion = A().version or 0
  ticker:ClearAllPoints()
  ticker:SetPoint("TOPLEFT", body, "TOPLEFT", 0, -y)
  ticker:SetPoint("TOPRIGHT", body, "TOPRIGHT", 0, -y)
  ticker:Show()
  ticker.lineT:SetColorTexture(C.gold[1], C.gold[2], C.gold[3], 0.45)
  ticker.lineB:SetColorTexture(C.gold[1], C.gold[2], C.gold[3], 0.25)
  ticker.plate:SetColorTexture(C.gold[1], C.gold[2], C.gold[3], 0.14)
  ticker.plateEdge:SetColorTexture(C.gold[1], C.gold[2], C.gold[3], 0.6)
  -- live: a scan running, the sniper on, or prices/live updates under 15 minutes old
  local last = A().lastScanAt and A().lastScanAt() or 0
  local _, liveAt = 0, nil
  if A().liveStats then _, liveAt = A().liveStats() end
  local tnow = now()
  local live = A().scanning() or (A().sniper and A().sniper.on)
    or (liveAt and tnow - liveAt < 900) or (last > 0 and tnow - last < 900)
  ticker.live = live and true or nil
  local dc = (A().sniper and A().sniper.on) and MINT or (live and GREEN or C.dim)
  ticker.dot:SetColorTexture(dc[1], dc[2], dc[3], 1)
  ticker.label:SetText(live and "LIVE" or "MARKET")
  ticker.label:SetTextColor(live and MINT[1] or C.gold[1], live and MINT[2] or C.gold[2], live and MINT[3] or C.gold[3])
  local rows = M().ticker(16)
  local key = {}
  for _, r in ipairs(rows) do
    local freshBit = (r.at and (tnow - r.at <= 90)) and 1 or 0
    key[#key + 1] = table.concat({ r.id, r.last or 0, r.change or 0, r.live and 1 or 0, freshBit }, ":")
  end
  key = table.concat(key, ",") .. "|" .. ns.themeVersion .. "|" .. w .. "|" .. (live and 1 or 0)
  if key == ticker.key then return end
  ticker.key = key
  ticker.wide = nil
  local a, b = ticker.tracks[1], ticker.tracks[2]
  if #rows == 0 then
    fillTrack(a, {}); fillTrack(b, {})
    ticker.empty:SetText("Prices stream here as items are scanned: press Snipe deals or Scan all to start.")
    ticker.empty:Show()
    return
  end
  ticker.empty:Hide()
  local room = w - 92
  local sw = fillTrack(a, rows, not ticker.clips and room or nil)
  if ticker.clips and sw > room then
    fillTrack(b, rows)
    b:Show()
    ticker.wide = math.max(1, sw)
    ticker.off = (ticker.off or 0) % ticker.wide
    a:ClearAllPoints(); a:SetPoint("LEFT", ticker.strip, "LEFT", -ticker.off, 0)
    b:ClearAllPoints(); b:SetPoint("LEFT", ticker.strip, "LEFT", ticker.wide - ticker.off, 0)
  else
    fillTrack(b, {})
    b:Hide()
    ticker.off = 0
    a:ClearAllPoints(); a:SetPoint("LEFT", ticker.strip, "LEFT", 0, 0)
  end
end

function P.refresh()
  if not P.shown() then return end
  releaseAll()
  wheelKey = nil
  local C = ns.C
  -- the desk: near-black leather with a brass-lipped edge (the flat tint without the art)
  if ns.art.kit() then
    body.tint:Hide()
    ns.art.skin(panel, "well", { tile = ns.art.hideTint("cover"), sub = -3 })
  else
    ns.art.skin(panel, "well")
    body.tint:Show()
    body.tint:SetColorTexture(C.bg[1], C.bg[2], C.bg[3], 0.92)
  end
  local W = math.max(600, (tonumber((try(root.GetWidth, root))) or 800) - 8)
  local H = math.max(300, (tonumber((try(root.GetHeight, root))) or 538) - 50)
  -- header: the title (the page's tab), the page's refresh and Scan all; the ticker, your gold, the scan age
  framedIcon(nil, ns.ADDON_ICON, 16, 8, 24)
  local title, line = ns.moduleName("auction"):upper(), P.PAGES[1][3]
  for _, pg in ipairs(P.PAGES) do
    if pg[1] == page then
      line = pg[3]
      if pg[1] ~= "overview" then title = "CODEX " .. pg[2]:upper() end
    end
  end
  text(title, 50, 10, 214, "title", C.gold)
  hit(16, 6, 240, 26, title, line)
  -- your gold and the scan / live DB status sit in the header, so the ticker runs the whole width
  local age, ageColor = scanAge()
  local liveN, liveAt = 0, nil
  if A().liveStats then liveN, liveAt = A().liveStats() end
  local infoW = W - 262 - 16 - 270
  text(money(tonumber(try(GetMoney)) or 0), 262, 9, infoW, "small", C.light)
  local hdrLine = "Full scan: " .. age .. ((liveN > 0 and liveAt) and ("  |  +" .. ns.thousands(liveN) .. " from searches") or "")
  local hdrCol = (liveN > 0 and liveAt and now() - liveAt < 120) and GREEN or ageColor
  text(hdrLine, 262, 23, infoW, "dim", hdrCol)
  local r = P.REFRESH[page]
  if r then
    local bx = W - 16 - 116 - 6 - 140
    local bdone, btotal, bfinished, bat = A().batchProgress(page)
    local blabel = r[1]
    if bdone and not bfinished then
      blabel = btotal > 0 and ("Working " .. bdone .. " / " .. btotal) or "Working..."
    elseif bfinished then
      blabel = "Done"
    end
    button(blabel, bx, 8, 140, function()
      local said, extra = r[3]()
      A().startBatch(page, extra)
      -- said once a minute per page at most: the button itself shows the progress
      P.saidAt = P.saidAt or {}
      local t = now()
      if said and t - (P.saidAt[page] or -1e9) >= 60 then
        P.saidAt[page] = t
        ns.sayAs("auction", said)
      end
      P.refresh()
    end, { label = r[1], tip = r[1], tipText = r[2] })
    if bdone then
      -- a bar under the button: how many of the searches it queued have come back
      local frac = bfinished and 1 or (btotal > 0 and bdone / btotal or 0.1)
      bar(bx, 32, 140, 4, frac, bfinished and GREEN or C.accent)
      if bfinished and not view.batchTimer then
        view.batchTimer = true
        ns.after(4, function()
          view.batchTimer = nil
          local b = A().batch
          local clk = GetTime and GetTime() or now()
          if b and b.doneAt and clk - b.doneAt >= 3.5 then A().endBatch() end
          P.refresh()
        end)
      end
    end
  end
  local done, total, phase = A().fullProgress()
  scanAllButton(done and (phase == "filing" and "Saving..." or "Scanning...") or nil, W - 16 - 116, 8, 116)
  if done then bar(W - 16 - 116, 32, 116, 3, total and total > 0 and done / total or 0.5, phase == "filing" and GREEN or C.accent) end
  drawTicker(40, W + 8)
  local top = 74
  local draw = pages[page] or pages.overview
  -- only the page itself may have its lists worked out again while the sniper runs (Auction.lua
  -- A.quiet): the header and ticker keep what they have
  A().pageDraw = true
  local ok, err = pcall(draw, W, top, H - top - 4)
  A().pageDraw = nil
  if not ok then
    P.lastError = tostring(err)
    text("The Codex couldn't draw this page: " .. Q.plain(tostring(err)), 16, top, W - 32, "small", RED, nil, true)
  end
  P.hideSpare()
  if ns.gamepad then ns.gamepad.refresh(panel) end
end

-- Blizzard's own frames inside the auction house (the Auctions page's Auctions / Bids tabs and its
-- Cancel Auction button) sit at frame levels far above the auction house's, and drew through the
-- panel. Nothing of Blizzard's is hidden or moved (taint): the panel is raised above every frame in
-- the auction house that isn't the Codex's own, and its own frames keep their levels above it.
local STRATA = { BACKGROUND = 1, LOW = 2, MEDIUM = 3, HIGH = 4, DIALOG = 5, FULLSCREEN = 6,
  FULLSCREEN_DIALOG = 7, TOOLTIP = 8 }
local MAX_LEVEL = 9000
P.cover = { level = nil, strata = nil, raised = 0 }
local function children(f)
  if not has(f, "GetChildren") then return {} end
  local got = { pcall(f.GetChildren, f) }
  if not got[1] then return {} end
  table.remove(got, 1)
  return got
end
local function skip(f)
  if f == panel or ours[f] or f == rail then return true end
  local name = has(f, "GetName") and f:GetName()
  return type(name) == "string" and name:find("^LevelingCodex") ~= nil
end
function P.coverRoot()
  if not panel or not root then return end
  local strataOf = function(f)
    local ok, s = pcall(f.GetFrameStrata, f)
    return ok and STRATA[s] and s or nil
  end
  local mine = strataOf(panel) or "MEDIUM"
  local top, topStrata, seen = 0, mine, 0
  local function walk(f, depth)
    for _, c in ipairs(children(f)) do
      seen = seen + 1
      if seen > 4000 then return end
      if type(c) == "table" and not skip(c) then
        local s = strataOf(c)
        if s and STRATA[s] > STRATA[topStrata] then topStrata, top = s, 0 end
        if not s or s == topStrata then
          local l = tonumber((try(c.GetFrameLevel, c))) or 0
          if l > top then top = l end
        end
        if depth < 8 then walk(c, depth + 1) end
      end
    end
  end
  walk(root, 1)
  if topStrata ~= mine and has(panel, "SetFrameStrata") then pcall(panel.SetFrameStrata, panel, topStrata) end
  local current = tonumber((try(panel.GetFrameLevel, panel))) or 1
  local want = math.min(MAX_LEVEL, top + 2)
  P.cover.level, P.cover.strata = top, topStrata
  if want <= current then return end
  -- the client may or may not carry the children along: set every one explicitly
  local delta, list = want - current, {}
  local function record(f)
    for _, c in ipairs(children(f)) do
      if type(c) == "table" and has(c, "SetFrameLevel") then
        list[#list + 1] = { c, tonumber((try(c.GetFrameLevel, c))) or 1 }
        record(c)
      end
    end
  end
  record(panel)
  pcall(panel.SetFrameLevel, panel, want)
  for _, e in ipairs(list) do pcall(e[1].SetFrameLevel, e[1], math.min(MAX_LEVEL + 50, e[2] + delta)) end
  P.cover.raised = P.cover.raised + 1
end

-- With the controller UI on, the Codex never writes to the auction house's own tabs (Select/Deselect
-- set state on Blizzard's frames, which its controller code reads later: blocked actions).
local function padOn() return ns.gamepad and ns.gamepad.inUse and ns.gamepad.inUse() end

function P.open(name)
  if not root or not P.enabled() then return end
  if name then page = name end
  -- Quick Sell's live checks run only while you look at Quick Sell (and the sniper waits for them)
  if page ~= "selling" and T().sellCheckActive() then T().stopSellChecks() end
  if not panel then
    makePanel()
    -- the controller: D-pad between the page's buttons, A presses, LB/RB turn the Codex pages, the
    -- right stick pages the list, B goes back to the auction house's own pages. The ticker keeps
    -- moving, so it's left out.
    if ticker then ticker.padSkipAll = true end
    if ns.gamepad and ns.gamepad.attach then
      ns.gamepad.attach(panel, { focusables = ns.gamepad.autoFocusables(panel), wheel = wheel,
        onClose = function() P.close() end, onTab = function(d) P.turnPage(d) end })
    end
  end
  panel:Show()
  P.coverRoot()
  -- the auction house may raise a page's frames a moment after a tab switch
  ns.after(0.2, function() if P.shown() then P.coverRoot() end end)
  lightTabs(true)
  local deselect = PanelTemplates_DeselectTab
  if type(deselect) == "function" and type(root.Tabs) == "table" and not padOn() then
    for _, b in ipairs(root.Tabs) do pcall(deselect, b) end
  end
  P.refresh()
end

-- Open Scan > LOOK UP AN ITEM on an item and search it with the Codex's own query (the Item
-- Book with the controller UI on: Blizzard's search bar run from add-on code taints the
-- controller path). -> true when the panel opened.
function P.lookUp(name)
  if not root or not P.enabled() or type(name) ~= "string" or name == "" then return false end
  lookup(name)
  P.open("scan")
  if not P.shown() then return false end
  if A().searchNow then A().searchNow((view.lookup and view.lookup.name) or name) end
  P.refresh()
  return true
end

-- LB/RB on the controller: the next or previous Codex page.
function P.turnPage(d)
  local at = 1
  for i, pg in ipairs(P.PAGES) do if pg[1] == page then at = i end end
  local n = #P.PAGES
  P.open(P.PAGES[((at - 1 + (d or 1)) % n) + 1][1])
end

-- The key binding (CLICK LevelingCodexAHToggle:LeftButton): open or close the Codex pages while the
-- auction house is open (the controller can't always reach the Codex tabs).
function P.toggle()
  if not (root and root.IsShown and root:IsShown()) then
    ns.sayAs("auction", "open the auction house first.")
    return
  end
  if P.shown() then P.close() else picked = true; P.open() end
end
do
  local b = CreateFrame("Button", "LevelingCodexAHToggle", UIParent)
  b:Hide()
  b:SetScript("OnClick", function() P.toggle() end)
end

function P.close(clicked)
  if panel and panel:IsShown() then panel:Hide() end
  if T().sellCheckActive() then T().stopSellChecks() end
  lightTabs(false)
  local selectTab = PanelTemplates_SelectTab
  if clicked and type(selectTab) == "function" and type(root) == "table" and type(root.Tabs) == "table" and not padOn() then
    for _, b in ipairs(root.Tabs) do if b == clicked then pcall(selectTab, b) end end
  end
end

-- AUCTION_HOUSE_SHOW (Auction.lua): the tab, and the Codex tab again when it was open last time.
function P.onShow(r)
  root = r
  shows = shows + 1
  if type(root) ~= "table" then return end
  if not P.enabled() then
    for _, tab in ipairs(tabs) do tab:Hide() end
    P.close()
    return
  end
  if #tabs == 0 then makeTabs() end
  follow(strip)
  if strip then strip:ClearAllPoints(); strip:SetPoint("TOP", root, "BOTTOM", 0, 0); strip:Show() end
  for _, tab in ipairs(tabs) do tab:Show() end
  follow(rail)
  follow(panel)
  P.watchRoot()
  hookTabs()
  place()
  -- Auctionator and other add-ons add their tabs a moment later
  for _, wait in ipairs({ 0.3, 1, 3 }) do
    ns.after(wait, function() if root and root:IsShown() and tabs[1] then hookTabs(); place() end end)
  end
  picked = false
  if reopen then
    P.open()
    -- the auction house opens on Buy (SetDisplayMode) and may do it after this event
    ns.after(0.3, function()
      if reopen and not picked and root:IsShown() and not P.shown() then P.open() end
    end)
  else
    P.close()
  end
end

function P.onClose()
  reopen = panel ~= nil and panel:IsShown() and P.enabled()
  P.close()
  -- they sit on UIParent: they don't hide with the auction house by themselves
  for _, tab in ipairs(tabs) do tab:Hide() end
  if strip then strip:Hide() end
  if rail then rail:Hide() end
end

-- While the auction house is open, check it's still shown (a missed AUCTION_HOUSE_CLOSED would leave
-- the Codex tabs on screen). Our own frame's OnUpdate: no hook on Blizzard's frame.
local watcher
function P.watchRoot()
  watcher = watcher or CreateFrame("Frame")
  local since = 0
  watcher:SetScript("OnUpdate", function(self, elapsed)
    since = since + (tonumber(elapsed) or 0)
    if since < 0.25 then return end
    since = 0
    if not (root and root.IsShown and root:IsShown()) then
      self:SetScript("OnUpdate", nil)
      P.onClose()
    end
  end)
end

function ns.auctionPanelDebugLines()
  local where = "nowhere"
  if tabs[1] then
    local l, t = tonumber((try(tabs[1].GetLeft, tabs[1]))), tonumber((try(tabs[1].GetTop, tabs[1])))
    local name = placedAfter and has(placedAfter, "GetName") and placedAfter:GetName()
    where = (tabs[1]:IsVisible() and "visible" or "not visible") .. " at " .. (l and math.floor(l) or "?") .. ", " .. (t and math.floor(t) or "?")
      .. (placedBelow and ", in a column up the right edge from the bottom corner, on a rail fixed to the window (the tab row is full)"
        or (", after " .. (placedAfter and (name or "an unnamed tab") or "nothing (bottom left)")))
  end
  local rootName = type(root) == "table" and has(root, "GetName") and root:GetName() or (root and "unnamed frame" or "none")
  return { "auction tabs: " .. (#tabs > 0 and (#tabs .. " made, " .. where) or "not made") .. ", auction house " .. tostring(rootName)
    .. ", opened " .. shows .. "x, " .. (type(root) == "table" and #tabsOf(root) or 0) .. " tabs seen"
    .. (P.shown() and (", showing " .. page) or "")
    .. (P.enabled() and "" or ", turned off") .. (reopen and ", reopens" or "")
    .. (P.cover.level and (", covers level " .. P.cover.level .. " " .. tostring(P.cover.strata)
      .. " (panel " .. tostring(panel and try(panel.GetFrameLevel, panel)) .. ")") or "")
    .. (P.lastError and (", last error: " .. Q.plain(P.lastError)) or "") }
end
