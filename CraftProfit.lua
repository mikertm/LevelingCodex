-- CraftProfit.lua: beside the crafting window, is the recipe you have selected worth making? The
-- item's auction price after the house's 5% cut against what its materials cost now (their
-- cheapest listing from your scans, the vendor's price for vendor goods), and the profit or loss
-- per craft. Read-only like the crafting guide: it never selects, scrolls or clicks in the window.

local _, ns = ...
local C, rgba, plain = ns.C, ns.rgba, ns.plain

local CP = {}
ns.craftProfit = CP
CP.CUT = 0.05 -- the auction house keeps 5% of a sale
CP.WIDTH, CP.INSET, CP.ROWS = 300, 12, 6

local WINDOWS = { "TradeSkillFrame", "ProfessionsFrame" }
local state = {}

local function try(fn, ...)
  if type(fn) ~= "function" then return nil end
  local r = { pcall(fn, ...) }
  if not r[1] then return nil end
  return unpack(r, 2)
end
local function A() return ns.auction end
local function coins(c)
  local a = A()
  if a and a.coins then return a.coins(c) end
  return ns.money(c)
end
local function shown(f) return f and f.IsVisible and select(2, pcall(f.IsVisible, f)) == true end

local function window()
  for _, name in ipairs(WINDOWS) do
    local f = _G[name]
    if shown(f) then return f end
  end
end

----------------------------------------------------------------------------
-- Vendor prices: what a merchant asks, seen at every vendor (account-wide, by item name)
----------------------------------------------------------------------------

local function vendorStore()
  local db = ns.db()
  if type(db.vendorCosts) ~= "table" then db.vendorCosts = {} end
  return db.vendorCosts
end

function CP.readMerchant()
  local store = vendorStore()
  local n = 0
  for i = 1, tonumber(try(GetMerchantNumItems)) or 0 do
    local name, _, price, per, _, _, _, extended = try(GetMerchantItemInfo, i)
    if name == nil and type(C_MerchantFrame) == "table" then
      local info = try(C_MerchantFrame.GetItemInfo, i)
      if type(info) == "table" then name, price, per, extended = info.name, info.price, info.stackCount, info.hasExtendedCost end
    end
    price, per = tonumber(price), math.max(1, tonumber(per) or 1)
    if type(name) == "string" and price and price > 0 and not extended then
      store[name] = math.floor(price / per + 0.5)
      n = n + 1
    end
  end
  return n
end

-- What a vendor charges for one: seen at a vendor, else about four times what a vendor pays for it
-- (the game's usual mark-up), marked as a guess. nil when the item isn't a vendor good we know.
function CP.vendorCost(name, id)
  local seen = vendorStore()[name]
  if seen then return seen, false end
  local shop = ns.auctionShop
  if not (shop and shop.VENDOR_SOLD and shop.VENDOR_SOLD[name]) then return end
  local sell = tonumber((select(11, ns.itemInfo(id or name))))
  if sell and sell > 0 then return sell * 4, true end
  return nil, true
end

----------------------------------------------------------------------------
-- The selected recipe: name, product, how many one craft makes and its materials
----------------------------------------------------------------------------

local function bookEntry(name)
  for _, r in ipairs(ns.recipeBook or {}) do
    if r.name == name then return r end
  end
end

local function linkID(link) return type(link) == "string" and tonumber(link:match("item:(%d+)")) or nil end

-- { name, product, productID, made, mats = { { name, n, id } } } or nil.
function CP.selected()
  local rec
  -- the classic window
  local i = tonumber(try(GetTradeSkillSelectionIndex))
  if i and i > 0 then
    local name, kind = try(GetTradeSkillInfo, i)
    if type(name) == "string" and kind ~= "header" then
      rec = { name = name, index = i }
      local link = try(GetTradeSkillItemLink, i)
      rec.productID = linkID(link)
      local lo, hi = try(GetTradeSkillNumMade, i)
      lo, hi = tonumber(lo), tonumber(hi)
      if lo and lo > 0 then rec.made = (lo + (hi or lo)) / 2 end
      local count = tonumber(try(GetTradeSkillNumReagents, i))
      if count and count > 0 then
        rec.mats = {}
        for r = 1, count do
          local mname, _, need = try(GetTradeSkillReagentInfo, i, r)
          if type(mname) == "string" and tonumber(need) then
            rec.mats[#rec.mats + 1] = { name = mname, n = tonumber(need), id = linkID(try(GetTradeSkillReagentItemLink, i, r)) }
          end
        end
        if #rec.mats == 0 then rec.mats = nil end
      end
    end
  end
  -- retail's window
  if not rec and type(ProfessionsFrame) == "table" then
    local form = ProfessionsFrame.CraftingPage and ProfessionsFrame.CraftingPage.SchematicForm
    local info = form and form.GetRecipeInfo and try(form.GetRecipeInfo, form)
    if type(info) == "table" and type(info.name) == "string" then
      rec = { name = info.name }
      local s = C_TradeSkillUI and info.recipeID and try(C_TradeSkillUI.GetRecipeSchematic, info.recipeID, false)
      if type(s) == "table" then
        rec.productID = tonumber(s.outputItemID)
        local lo, hi = tonumber(s.quantityMin), tonumber(s.quantityMax)
        if lo and lo > 0 then rec.made = (lo + (hi or lo)) / 2 end
        local mats = {}
        for _, slot in ipairs(type(s.reagentSlotSchematics) == "table" and s.reagentSlotSchematics or {}) do
          local first = type(slot.reagents) == "table" and slot.reagents[1]
          local id = first and tonumber(first.itemID)
          if id and (slot.reagentType == nil or slot.reagentType == 1) then
            local mname = ns.itemInfo(id) or (A() and A().nameOf and A().nameOf(id))
            if mname then mats[#mats + 1] = { name = mname, n = tonumber(slot.quantityRequired) or 1, id = id } end
          end
        end
        if #mats > 0 then rec.mats = mats end
      end
    end
  end
  if not rec then return end
  -- the game reference fills what the client didn't say
  local book = bookEntry(rec.name)
  if book then
    if book.makes == 0 then rec.enchant = true end
    rec.made = rec.made or book.makes
    rec.icon = book.icon
    local product = book.product
    local pid = type(product) == "string" and tonumber(product:match("^item (%d+)$"))
    rec.product = pid and nil or product
    rec.productID = rec.productID or pid
    if not rec.mats then
      rec.mats = {}
      for _, m in ipairs(book.mats) do rec.mats[#rec.mats + 1] = { name = m[1], n = m[2] } end
    end
  end
  if rec.productID and not rec.product then rec.product = ns.itemInfo(rec.productID) end
  rec.product = rec.product or rec.name
  rec.made = (rec.made and rec.made > 0) and rec.made or 1
  rec.mats = rec.mats or {}
  return rec
end

----------------------------------------------------------------------------
-- Prices: the cheapest listing now (your scans), else the usual price
----------------------------------------------------------------------------

-- price each, where ("ah"/"usual"/"vendor"/"guess"), age (the reading's time)
function CP.priceOf(name, id)
  local a = A()
  id = id or (a and a.idFor and a.idFor(name))
  local p = a and id and a.price(id)
  local vend, guess = CP.vendorCost(name, id)
  if vend and not guess then return vend, "vendor" end
  if type(p) == "table" then
    if (p.n or 0) > 0 and tonumber(p.low) then return tonumber(p.low), "ah", p.at, id end
    if tonumber(p.usual) then return tonumber(p.usual), "usual", p.at, id end
  end
  if vend then return vend, "guess" end
end

-- The sum: { value, net, cost, profit, pct, missing = { names }, rows = { { name, n, each, total, how } } }
function CP.figures(rec)
  local out = { rows = {}, missing = {}, cost = 0 }
  for _, m in ipairs(rec.mats) do
    local each, how = CP.priceOf(m.name, m.id)
    local row = { name = m.name, n = m.n, each = each, how = how }
    if each then
      row.total = each * m.n
      out.cost = out.cost + row.total
    else
      out.missing[#out.missing + 1] = m.name
    end
    out.rows[#out.rows + 1] = row
  end
  local each, how, at = CP.priceOf(rec.product, rec.productID)
  if how == "vendor" or how == "guess" then each = nil end -- the product sells at the auction house
  out.each, out.how, out.at = each, how, at
  if each then
    out.value = math.floor(each * rec.made + 0.5)
    out.net = math.floor(out.value * (1 - CP.CUT) + 0.5)
    if #out.missing == 0 then
      out.profit = out.net - out.cost
      out.pct = out.cost > 0 and math.floor(out.profit * 100 / out.cost + 0.5) or nil
    end
  end
  return out
end

----------------------------------------------------------------------------
-- The card
----------------------------------------------------------------------------

local function make()
  local Art = ns.art
  local h = Art.frame("Frame", "LevelingCodexCraftProfit", UIParent)
  h:SetSize(CP.WIDTH, 100)
  h:SetFrameStrata("FULLSCREEN_DIALOG")
  h:SetClampedToScreen(true)
  h:EnableMouse(false) -- text only: nothing for the controller to land on
  h:Hide()
  Art.cardChrome(h)
  h.title = h:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  h.title:SetPoint("TOPLEFT", CP.INSET, -10)
  h.title:SetText("CRAFT IT OR SELL THE MATERIALS?")
  h.name = h:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  h.name:SetPoint("TOPLEFT", h.title, "BOTTOMLEFT", 0, -3)
  h.name:SetWidth(CP.WIDTH - 2 * CP.INSET); h.name:SetJustifyH("LEFT"); h.name:SetWordWrap(false)
  h.rule = h:CreateTexture(nil, "ARTWORK")
  h.rule:SetHeight(1)
  h.left, h.right = {}, {}
  for i = 1, CP.ROWS + 6 do
    local l = h:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    l:SetJustifyH("LEFT"); l:SetWordWrap(false)
    local r = h:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    r:SetJustifyH("RIGHT"); r:SetWordWrap(false)
    h.left[i], h.right[i] = l, r
  end
  h.note = h:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  h.note:SetWidth(CP.WIDTH - 2 * CP.INSET); h.note:SetJustifyH("LEFT"); h.note:SetWordWrap(true)
  return h
end

local GREEN, RED, DIM = { 0.3, 0.9, 0.35 }, { 1, 0.38, 0.32 }, { 0.62, 0.62, 0.62 }

local function age(at)
  local a = A()
  return at and a and a.age and a.age(at) or nil
end

-- Lines: { left, right, colour } then a note. Returns lines, note, name.
function CP.lines(rec, f)
  local out = {}
  local function add(l, r, col) out[#out + 1] = { l, r, col } end
  local made = rec.made ~= 1 and (" (makes " .. (math.floor(rec.made * 10 + 0.5) / 10) .. ")") or ""
  if f.each then
    add("Sells for" .. made, coins(f.value), nil)
    add("After the 5% auction cut", coins(f.net), DIM)
  else
    add("Sells for" .. made, "no price yet", DIM)
  end
  for i, r in ipairs(f.rows) do
    if i > CP.ROWS then
      add("... and " .. (#f.rows - CP.ROWS) .. " more", "", DIM)
      break
    end
    local label = r.n .. " " .. plain(r.name)
    if r.how == "vendor" then label = label .. " (vendor)"
    elseif r.how == "guess" then label = label .. " (vendor, about)" end
    add("  " .. label, r.total and coins(r.total) or "no price", r.total and nil or DIM)
  end
  add("Materials", coins(f.cost) .. (#f.missing > 0 and " +" or ""), nil)
  local note
  if f.profit then
    if f.profit >= 0 then
      add("Profit a craft", "+" .. coins(f.profit) .. (f.pct and ("  (" .. f.pct .. "%)") or ""), GREEN)
      note = "Crafting it is worth " .. ns.money(f.profit) .. " more than selling the materials."
    else
      add("Loss a craft", "-" .. coins(-f.profit), RED)
      note = "Selling the materials gets you " .. ns.money(-f.profit) .. " more than crafting it."
    end
    local when = age(f.at)
    if when then note = note .. " Item price from " .. when .. "." end
  elseif not f.each then
    note = "Scan the auction house to price " .. plain(rec.product) .. "."
  else
    note = "No price yet for " .. plain(table.concat(f.missing, ", ")) .. ": scan the auction house."
  end
  return out, note
end

local function hide()
  if state.card then state.card:Hide() end
  state.key, state.edgeRoot = nil, nil
end

function CP.tick()
  local root = window()
  if not root or ns.db().noCraftProfit or not A() then hide(); return end
  local rec = CP.selected()
  if not rec or rec.enchant then hide(); return end
  local f = CP.figures(rec)
  local h = state.card or make()
  state.card = h
  local lines, note = CP.lines(rec, f)
  local key = rec.name .. "|" .. (f.value or "-") .. "|" .. f.cost .. "|" .. #f.missing .. "|" .. tostring(ns.themeVersion)
  if key ~= state.key or not h:IsShown() then
    state.key = key
    ns.art.paintCard(h)
    local a = C.accent
    h.rule:SetColorTexture(a[1], a[2], a[3], 0.35)
    h.title:SetTextColor(rgba(C.gold or C.accent))
    h.name:SetTextColor(rgba(C.titleInk or C.light))
    h.name:SetText(plain(rec.product))
    local y = 44
    h.rule:ClearAllPoints()
    h.rule:SetPoint("TOPLEFT", CP.INSET, -y); h.rule:SetPoint("TOPRIGHT", -CP.INSET, -y)
    y = y + 6
    for i = 1, #h.left do
      local l, r, line = h.left[i], h.right[i], lines[i]
      l:SetShown(line ~= nil); r:SetShown(line ~= nil)
      if line then
        l:ClearAllPoints(); l:SetPoint("TOPLEFT", CP.INSET, -y)
        r:ClearAllPoints(); r:SetPoint("TOPRIGHT", -CP.INSET, -y)
        l:SetText(line[1]); r:SetText(line[2])
        local col = line[3] or C.light
        l:SetTextColor(rgba(line[3] or C.light)); r:SetTextColor(rgba(col))
        y = y + 15
      end
    end
    h.note:SetShown(note ~= nil)
    if note then
      h.note:ClearAllPoints(); h.note:SetPoint("TOPLEFT", CP.INSET, -(y + 3))
      h.note:SetText(note); h.note:SetTextColor(rgba(C.dim))
      y = y + 3 + h.note:GetStringHeight()
    end
    h:SetHeight(y + 10)
  end
  -- below the window: the crafting guide's card sits above it
  state.side, state.sideRoot = "below", root
  ns.placeByWindow(h, root, state)
  h:Show()
end

function ns.craftProfitDebugLines()
  local rec = window() and CP.selected()
  if not rec then return { "craft profit: no recipe selected" } end
  local f = CP.figures(rec)
  return { "craft profit: " .. plain(rec.name) .. ", value " .. tostring(f.value) .. ", materials " .. f.cost
    .. ", profit " .. tostring(f.profit) .. (#f.missing > 0 and (", unpriced " .. #f.missing) or "") }
end

function ns.startCraftProfit()
  if state.ticker then return end
  local ev = CreateFrame("Frame")
  for _, e in ipairs({ "MERCHANT_SHOW", "TRADE_SKILL_CLOSE" }) do pcall(ev.RegisterEvent, ev, e) end
  ev:SetScript("OnEvent", function(_, event)
    if event == "MERCHANT_SHOW" then
      -- the vendor window fills a moment after the event
      for _, s in ipairs({ 1, 3 }) do ns.after(s, function() pcall(CP.readMerchant) end) end
    else
      hide()
    end
  end)
  state.ticker = ns.every(0.5, function()
    local ok, err = pcall(CP.tick)
    if not ok and not state.errored then
      state.errored = true
      ns.sayAs("auction", "crafting profit error: " .. plain(err))
    end
  end)
end
