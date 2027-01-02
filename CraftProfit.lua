-- CraftProfit.lua: in the crafting window, under the selected recipe's reagents, is it worth making?
-- The item's auction price after the house's 5% cut against what its materials cost now (their
-- cheapest listing from your scans, the vendor's price for vendor goods), and the profit or loss
-- per craft. A window without reagent frames we know gets the same figures as a card below it.
-- Read-only like the crafting guide: it never selects, scrolls, clicks or moves anything in the
-- window; the block is a frame of our own anchored under the last reagent, with no mouse.

local _, ns = ...
local C, rgba, plain = ns.C, ns.rgba, ns.plain

local CP = {}
ns.craftProfit = CP
CP.CUT = 0.05 -- the auction house keeps 5% of a sale
CP.WIDTH, CP.INSET, CP.ROWS = 300, 12, 6
CP.STALE = 86400 -- an item price older than a day asks for a fresh scan
CP.INLINE_W = 285 -- the classic window's two reagent columns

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
  if ns.professionOverviewShown() then return nil end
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

local function linkID(link) return type(link) == "string" and tonumber(link:match("item:(%d+)")) or nil end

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
      local id = try(GetMerchantItemID, i) or linkID(try(GetMerchantItemLink, i))
      store[ns.enItem(name, id)] = math.floor(price / per + 0.5)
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

-- { name, product, productID, made, mats = { { name, n, id } } } or nil.
function CP.selected()
  local rec
  -- the classic window
  local i = tonumber(try(GetTradeSkillSelectionIndex))
  if i and i > 0 then
    local name, kind, avail = try(GetTradeSkillInfo, i)
    if type(name) == "string" and kind ~= "header" then
      rec = { name = ns.enSpell(name), index = i, canMake = tonumber(avail) }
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
            local mid = linkID(try(GetTradeSkillReagentItemLink, i, r))
            rec.mats[#rec.mats + 1] = { name = ns.enItem(mname, mid), n = tonumber(need), id = mid }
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
      rec = { name = ns.enSpell(info.name, info.recipeID), canMake = tonumber(info.numAvailable) }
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
            if mname then mats[#mats + 1] = { name = ns.enItem(mname, id), n = tonumber(slot.quantityRequired) or 1, id = id } end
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
  if not rec.icon and rec.productID and A() and A().iconOf then rec.icon = A().iconOf(rec.productID) end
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
  -- what a vendor pays for what one craft makes: the floor under any sale
  local sell = tonumber((select(11, ns.itemInfo(rec.productID or rec.product))))
  if sell and sell > 0 then out.vendor = math.floor(sell * rec.made + 0.5) end
  if each then
    out.value = math.floor(each * rec.made + 0.5)
    out.net = math.floor(out.value * (1 - CP.CUT) + 0.5)
  end
  -- the better way to sell it
  if out.net and (not out.vendor or out.net >= out.vendor) then
    out.best, out.via = out.net, "ah"
  elseif out.vendor then
    out.best, out.via = out.vendor, "vendor"
  end
  if out.best and #out.missing == 0 then
    out.profit = out.best - out.cost
    out.pct = out.cost > 0 and math.floor(out.profit * 100 / out.cost + 0.5) or nil
  end
  local clock = tonumber(time and time())
  out.stale = (at and clock and (clock - at) > CP.STALE) and true or false
  return out
end

----------------------------------------------------------------------------
-- The card
----------------------------------------------------------------------------

local ICON = 30

local function make()
  local Art = ns.art
  local h = Art.frame("Frame", "LevelingCodexCraftProfit", UIParent)
  h:SetSize(CP.WIDTH, 100)
  h:SetFrameStrata("FULLSCREEN_DIALOG")
  h:SetClampedToScreen(true)
  h:EnableMouse(false) -- text only: nothing for the controller to land on
  h:Hide()
  Art.cardChrome(h)
  local inner = CP.WIDTH - 2 * CP.INSET
  h.title = h:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  h.title:SetPoint("TOPLEFT", CP.INSET, -10)
  h.title:SetText("CRAFT IT OR SELL THE MATERIALS?")
  h.icon = h:CreateTexture(nil, "ARTWORK")
  h.icon:SetSize(ICON, ICON)
  h.icon:SetPoint("TOPLEFT", h.title, "BOTTOMLEFT", 0, -5)
  h.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  h.iconEdge = h:CreateTexture(nil, "BORDER")
  h.iconEdge:SetPoint("TOPLEFT", h.icon, -1, 1); h.iconEdge:SetPoint("BOTTOMRIGHT", h.icon, 1, -1)
  h.name = h:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  h.name:SetPoint("TOPLEFT", h.icon, "TOPRIGHT", 8, -1)
  h.name:SetWidth(inner - ICON - 8); h.name:SetJustifyH("LEFT"); h.name:SetWordWrap(false)
  h.sub = h:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  h.sub:SetPoint("TOPLEFT", h.name, "BOTTOMLEFT", 0, -3)
  h.sub:SetWidth(inner - ICON - 8); h.sub:SetJustifyH("LEFT"); h.sub:SetWordWrap(false)
  h.rule = h:CreateTexture(nil, "ARTWORK")
  h.rule:SetHeight(1)
  h.rule2 = h:CreateTexture(nil, "ARTWORK")
  h.rule2:SetHeight(1)
  h.left, h.right = {}, {}
  for i = 1, CP.ROWS + 6 do
    local l = h:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    l:SetJustifyH("LEFT"); l:SetWordWrap(false)
    local r = h:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    r:SetJustifyH("RIGHT"); r:SetWordWrap(false)
    h.left[i], h.right[i] = l, r
  end
  h.verdict = h:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  h.verdict:SetJustifyH("LEFT"); h.verdict:SetWordWrap(false)
  h.verdictValue = h:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  h.verdictValue:SetJustifyH("RIGHT"); h.verdictValue:SetWordWrap(false)
  h.note = h:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  h.note:SetWidth(inner); h.note:SetJustifyH("LEFT"); h.note:SetWordWrap(true)
  return h
end

local GREEN, RED, DIM, GOLD = { 0.3, 0.9, 0.35 }, { 1, 0.38, 0.32 }, { 0.62, 0.62, 0.62 }, { 1, 0.82, 0.2 }

local function age(at)
  local a = A()
  return at and a and a.age and a.age(at) or nil
end

local function count(n)
  n = math.floor(n * 10 + 0.5) / 10
  return tostring(n)
end

-- The card's text. Returns rows ({ left, right, colour }), the verdict ({ left, right, colour } or nil),
-- the sub-line under the item's name and the note.
function CP.lines(rec, f)
  local out = {}
  local function add(l, r, col) out[#out + 1] = { l, r, col } end
  if f.each then
    local label = f.how == "usual" and "Sells for (usual price)" or "Sells for"
    add(label, coins(f.value), nil)
    add("After the 5% auction cut", coins(f.net), DIM)
  else
    add("Sells for", "no auction price", DIM)
  end
  if f.vendor and f.via == "vendor" then add("A vendor pays", coins(f.vendor), GOLD) end
  for i, r in ipairs(f.rows) do
    if i > CP.ROWS then
      add("  ... and " .. (#f.rows - CP.ROWS) .. " more", "", DIM)
      break
    end
    local label = r.n .. " x " .. plain(r.name)
    if r.how == "vendor" then label = label .. " (vendor)"
    elseif r.how == "guess" then label = label .. " (vendor, about)"
    elseif r.how == "usual" then label = label .. " (usual)" end
    add("  " .. label, r.total and coins(r.total) or "no price", r.total and nil or DIM)
  end
  add("Materials", coins(f.cost) .. (#f.missing > 0 and " +" or ""), nil)

  local verdict, note
  local made = rec.made ~= 1 and (count(rec.made) .. " per craft") or nil
  local sub = made or "1 per craft"
  if rec.canMake and rec.canMake > 0 then sub = sub .. ", your bags make " .. rec.canMake end

  if f.profit then
    local pct = f.pct and ("  (" .. (f.profit >= 0 and "+" or "") .. f.pct .. "%)") or ""
    local where = f.via == "vendor" and "selling it to a vendor" or "selling it at the auction house"
    if f.profit > 0 then
      verdict = { "Craft it", "+" .. coins(f.profit) .. pct, GREEN }
      note = "Crafting it and " .. where .. " gets you " .. ns.money(f.profit) .. " more a craft than selling the materials."
    elseif f.profit < 0 then
      verdict = { "Sell the materials", "-" .. coins(-f.profit) .. pct, RED }
      note = "Selling the materials gets you " .. ns.money(-f.profit) .. " more a craft than crafting it and " .. where .. "."
    else
      verdict = { "Break even", coins(0), GOLD }
      note = "Crafting it and " .. where .. " comes out the same as selling the materials."
    end
    if rec.canMake and rec.canMake > 1 and f.profit ~= 0 then
      local all = math.abs(f.profit) * rec.canMake
      note = note .. " For all " .. rec.canMake .. " your bags make: " .. (f.profit > 0 and "+" or "-") .. ns.money(all) .. "."
    end
    if f.via == "vendor" and f.net then
      note = note .. " A vendor pays more than the auction house after its cut."
    elseif f.via == "vendor" then
      note = note .. " No auction price yet: scan the auction house to compare."
    end
    if f.stale then
      note = note .. " Its auction price is from " .. age(f.at) .. ": scan for today's."
    elseif f.at then
      note = note .. " Auction price: " .. age(f.at) .. "."
    end
  elseif not f.best then
    note = "Scan the auction house to price " .. plain(rec.product) .. "."
  else
    note = "No price yet for " .. plain(table.concat(f.missing, ", ")) .. ": scan the auction house."
  end
  return out, verdict, sub, note
end

local function hide()
  if state.card then state.card:Hide() end
  if state.inline then state.inline:Hide() end
  state.key, state.edgeRoot = nil, nil
end

-- Where the block goes inside the window: under the last reagent shown (the classic window lays
-- them out two to a row, so it hangs under that row's left one), or under the retail form's
-- reagents. Returns parent, anchor frame, width; nil = no reagents we can find (the card instead).
function CP.anchor(root)
  if root == _G.TradeSkillFrame then
    local last
    for i = 1, 8 do
      if shown(_G["TradeSkillReagent" .. i]) then last = i end
    end
    if last then
      local left = _G["TradeSkillReagent" .. (last % 2 == 1 and last or last - 1)] or _G["TradeSkillReagent" .. last]
      local parent = _G.TradeSkillDetailScrollChildFrame or try(left.GetParent, left) or root
      return parent, left, CP.INLINE_W
    end
    return nil
  end
  local page = root.CraftingPage
  local form = page and page.SchematicForm
  local reagents = form and form.Reagents
  if shown(reagents) then
    local w = tonumber(try(reagents.GetWidth, reagents)) or CP.INLINE_W
    return form, reagents, math.max(220, math.min(w, 320))
  end
end

local function makeInline(parent)
  local h = CreateFrame("Frame", "LevelingCodexCraftProfitInline", parent)
  h:SetSize(CP.INLINE_W, 60)
  h:EnableMouse(false) -- text only: nothing for the mouse or the controller
  h:Hide()
  h.rule = h:CreateTexture(nil, "ARTWORK")
  h.rule:SetHeight(1)
  h.rule:SetPoint("TOPLEFT", 0, 0); h.rule:SetPoint("TOPRIGHT", 0, 0)
  h.title = h:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  h.title:SetPoint("TOPLEFT", 0, -5)
  h.title:SetText("CRAFT IT OR SELL THE MATERIALS?")
  h.left, h.right = {}, {}
  for i = 1, 4 do
    local l = h:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    l:SetJustifyH("LEFT"); l:SetWordWrap(false)
    local r = h:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    r:SetJustifyH("RIGHT"); r:SetWordWrap(false)
    h.left[i], h.right[i] = l, r
  end
  h.verdict = h:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  h.verdict:SetJustifyH("LEFT"); h.verdict:SetWordWrap(false)
  h.verdictValue = h:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  h.verdictValue:SetJustifyH("RIGHT"); h.verdictValue:SetWordWrap(false)
  h.note = h:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  h.note:SetJustifyH("LEFT"); h.note:SetWordWrap(true)
  return h
end

-- The short form for inside the window: the window already lists the reagents, so three figures,
-- the verdict and one line of advice.
function CP.inlineLines(rec, f)
  local out = {}
  local made = rec.made and rec.made ~= 1 and (" (" .. count(rec.made) .. ")") or ""
  if f.each then
    -- the better of the two sale lines is white, the other dim
    local label = (f.how == "usual" and "Sells for" .. made .. " (usual), after the 5% cut" or "Sells for" .. made .. ", after the 5% cut")
    out[#out + 1] = { label, coins(f.net), f.via == "vendor" and DIM or nil }
  else
    out[#out + 1] = { "Sells for" .. made, "no auction price", DIM }
  end
  if f.vendor and f.via == "vendor" then out[#out + 1] = { "A vendor pays" .. made, coins(f.vendor) } end
  local unpriced = #f.missing
  out[#out + 1] = { unpriced > 0 and ("Materials (" .. unpriced .. " not priced)") or "Materials", coins(f.cost) .. (unpriced > 0 and " +" or "") }
  local verdict, note
  if f.profit then
    local pct = f.pct and ("  (" .. (f.profit >= 0 and "+" or "") .. f.pct .. "%)") or ""
    if f.profit > 0 then verdict = { "Craft it", "+" .. coins(f.profit) .. pct, GREEN }
    elseif f.profit < 0 then verdict = { "Sell the materials", "-" .. coins(-f.profit) .. pct, RED }
    else verdict = { "Break even", coins(0), GOLD } end
    local bits = {}
    if rec.canMake and rec.canMake > 1 and f.profit ~= 0 then
      bits[#bits + 1] = "For all " .. rec.canMake .. " your bags make: " .. (f.profit > 0 and "+" or "-") .. ns.money(math.abs(f.profit) * rec.canMake) .. "."
    end
    if f.via == "vendor" and not f.net then
      bits[#bits + 1] = "No auction price yet: judged against the vendor."
    elseif f.via == "vendor" then
      bits[#bits + 1] = "A vendor pays more than the auction house after its cut."
    end
    if f.stale then
      bits[#bits + 1] = "Its auction price is from " .. age(f.at) .. ": scan for today's."
    elseif f.at and #bits < 2 then
      bits[#bits + 1] = "Auction price: " .. age(f.at) .. "."
    end
    note = #bits > 0 and table.concat(bits, " ") or nil
  elseif not f.best then
    note = "Scan the auction house to price " .. plain(rec.product) .. "."
  else
    note = "No price yet for " .. plain(table.concat(f.missing, ", ")) .. ": scan the auction house."
  end
  return out, verdict, note
end

local function paintInline(h, rec, f, w)
  local rows, verdict, note = CP.inlineLines(rec, f)
  h:SetWidth(w)
  h.rule:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 0.3) -- the game's own window: its gold, not the theme's
  local y = 5 + 14
  for i = 1, #h.left do
    local l, r, line = h.left[i], h.right[i], rows[i]
    l:SetShown(line ~= nil); r:SetShown(line ~= nil)
    if line then
      l:ClearAllPoints(); l:SetPoint("TOPLEFT", 0, -y)
      r:ClearAllPoints(); r:SetPoint("TOPRIGHT", 0, -y)
      l:SetText(line[1]); r:SetText(line[2])
      -- the label gets what the figure leaves
      local rw = tonumber(try(r.GetStringWidth, r)) or 80
      l:SetWidth(math.max(60, w - rw - 8))
      local col = line[3] or { 1, 1, 1 }
      l:SetTextColor(col[1], col[2], col[3]); r:SetTextColor(col[1], col[2], col[3])
      y = y + 13
    end
  end
  h.verdict:SetShown(verdict ~= nil); h.verdictValue:SetShown(verdict ~= nil)
  if verdict then
    y = y + 2
    h.verdict:ClearAllPoints(); h.verdict:SetPoint("TOPLEFT", 0, -y)
    h.verdictValue:ClearAllPoints(); h.verdictValue:SetPoint("TOPRIGHT", 0, -y)
    h.verdict:SetText(verdict[1]); h.verdictValue:SetText(verdict[2])
    h.verdict:SetTextColor(verdict[3][1], verdict[3][2], verdict[3][3])
    h.verdictValue:SetTextColor(verdict[3][1], verdict[3][2], verdict[3][3])
    y = y + 15
  end
  h.note:SetShown(note ~= nil)
  if note then
    h.note:ClearAllPoints(); h.note:SetPoint("TOPLEFT", 0, -(y + 1)); h.note:SetWidth(w)
    h.note:SetText(note)
    y = y + 1 + h.note:GetStringHeight()
  end
  h:SetHeight(y + 2)
end

local function iconOf(rec)
  local icon = rec.icon
  if icon == nil or icon == "" then return ns.QUESTION_ICON end
  return icon
end

function CP.tick()
  local root = window()
  if root and ns.auctionCraft then ns.auctionCraft.readKnownSoon() end
  if not root or ns.db().noCraftProfit or not A() then hide(); return end
  local rec = CP.selected()
  if not rec or rec.enchant then hide(); return end
  local f = CP.figures(rec)
  local parent, under, w = CP.anchor(root)
  local parts = { rec.name, f.value or "-", f.best or "-", f.cost, #f.missing, rec.canMake or "-",
    f.stale and "s" or "", tostring(ns.themeVersion) }
  for _, r in ipairs(f.rows) do parts[#parts + 1] = r.total or "-" end
  parts[#parts + 1] = parent and ("in" .. w) or "card"
  local key = table.concat(parts, "|")
  if parent then
    -- inside the window, under the reagents
    if state.card then state.card:Hide() end
    local h = state.inline
    if not h then h = makeInline(parent); state.inline = h
    elseif h:GetParent() ~= parent then h:SetParent(parent) end
    if key ~= state.key or not h:IsShown() then
      state.key = key
      paintInline(h, rec, f, w)
    end
    h:ClearAllPoints()
    h:SetPoint("TOPLEFT", under, "BOTTOMLEFT", 2, -6)
    h:Show()
    return
  end
  if state.inline then state.inline:Hide() end
  local h = state.card or make()
  state.card = h
  local lines, verdict, sub, note = CP.lines(rec, f)
  if key ~= state.key or not h:IsShown() then
    state.key = key
    ns.art.paintCard(h)
    local a = C.accent
    h.rule:SetColorTexture(a[1], a[2], a[3], 0.35)
    h.rule2:SetColorTexture(a[1], a[2], a[3], 0.35)
    h.iconEdge:SetColorTexture(a[1], a[2], a[3], 0.6)
    h.title:SetTextColor(rgba(C.gold or C.accent))
    h.name:SetTextColor(rgba(C.titleInk or C.light))
    h.name:SetText(plain(rec.product))
    h.sub:SetText(sub); h.sub:SetTextColor(rgba(C.dim))
    ns.setIcon(h.icon, iconOf(rec))
    local y = 10 + 14 + 5 + ICON + 6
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
        l:SetTextColor(rgba(line[3] or C.light)); r:SetTextColor(rgba(line[3] or C.light))
        y = y + 15
      end
    end
    h.rule2:SetShown(verdict ~= nil)
    h.verdict:SetShown(verdict ~= nil); h.verdictValue:SetShown(verdict ~= nil)
    if verdict then
      y = y + 3
      h.rule2:ClearAllPoints()
      h.rule2:SetPoint("TOPLEFT", CP.INSET, -y); h.rule2:SetPoint("TOPRIGHT", -CP.INSET, -y)
      y = y + 6
      h.verdict:ClearAllPoints(); h.verdict:SetPoint("TOPLEFT", CP.INSET, -y)
      h.verdictValue:ClearAllPoints(); h.verdictValue:SetPoint("TOPRIGHT", -CP.INSET, -y)
      h.verdict:SetText(verdict[1]); h.verdictValue:SetText(verdict[2])
      h.verdict:SetTextColor(rgba(verdict[3])); h.verdictValue:SetTextColor(rgba(verdict[3]))
      y = y + 18
    end
    h.note:SetShown(note ~= nil)
    if note then
      h.note:ClearAllPoints(); h.note:SetPoint("TOPLEFT", CP.INSET, -(y + 3))
      h.note:SetText(note); h.note:SetTextColor(rgba(C.dim))
      y = y + 3 + h.note:GetStringHeight()
    end
    h:SetHeight(y + 10)
  end
  -- no reagent frames we know: below the window (the crafting guide's card sits above it)
  state.side, state.sideRoot = "below", root
  ns.placeByWindow(h, root, state)
  h:Show()
end

function ns.craftProfitDebugLines()
  local rec = window() and CP.selected()
  if not rec then return { "craft profit: no recipe selected" } end
  local f = CP.figures(rec)
  return { "craft profit: " .. plain(rec.name) .. ", value " .. tostring(f.value) .. ", materials " .. f.cost
    .. ", best " .. tostring(f.best) .. " (" .. tostring(f.via) .. "), profit " .. tostring(f.profit) .. (#f.missing > 0 and (", unpriced " .. #f.missing) or "") }
end

function ns.startCraftProfit()
  if state.ticker then return end
  local ev = CreateFrame("Frame")
  for _, e in ipairs({ "MERCHANT_SHOW", "TRADE_SKILL_CLOSE" }) do pcall(ev.RegisterEvent, ev, e) end
  if ns.perfWatch then ns.perfWatch(ev, "CraftProfit.lua") end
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
