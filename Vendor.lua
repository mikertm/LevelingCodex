-- Vendor.lua: at a vendor, the Codex sells your grey items (one every 0.15 s, keeping anything a
-- guide step names and the Hearthstone), then repairs your gear with your own money. Neither starts
-- in combat or while Alt is held when the vendor opens (Settings > Vendor turns each off). A card
-- beside the vendor lists what your coming steps need that this vendor sells, with one Buy button
-- (nothing is bought until you click it). Every call is guarded: a client without the container or
-- merchant calls just gets nothing.
local _, ns = ...
local Q = ns.quests
local function try(...) return Q.try(...) end

local V = { selling = false }
ns.vendor = V

local HEARTHSTONE = 6948
local STEP = 0.15 -- seconds between two sales, and before the first
local merchantOpen = false
local run -- this visit's selling run: { queue, sold, total, visit }
local seen = { visits = 0, sold = 0, total = 0 } -- for /codex debug
local visit -- the last visit, for /codex debug: { at, window, note, greys, sold, total, stopped, repair }
local WINDOW_WAIT = 3 -- seconds a visit waits for the vendor window after MERCHANT_SHOW
local events

-- Hook points: Stats.lua files the money these announce (called just before it moves).
function V.onSold(copper) if ns.stats then ns.stats.expect("junk", copper) end end
function V.onRepaired(copper) if ns.stats then ns.stats.expect("repair", copper) end end
function V.onBought(copper) if ns.stats then ns.stats.expect("buys", copper) end end

local function numSlots(bag)
  local C = C_Container
  local n
  if C and type(C.GetContainerNumSlots) == "function" then n = try(C.GetContainerNumSlots, bag)
  else n = try(GetContainerNumSlots, bag) end
  return tonumber(n) or 0
end

-- itemID, count, quality, noValue, locked, link of a bag slot (nil when empty or unreadable).
local function slotInfo(bag, slot)
  local C = C_Container
  if C and type(C.GetContainerItemInfo) == "function" then
    local info = try(C.GetContainerItemInfo, bag, slot)
    if type(info) ~= "table" then return end
    return info.itemID, info.stackCount or 1, info.quality, info.hasNoValue, info.isLocked, info.hyperlink
  end
  if type(GetContainerItemInfo) == "function" then
    local _, count, locked, quality, _, _, link, _, noValue, id = try(GetContainerItemInfo, bag, slot)
    return id, count or 1, quality, noValue, locked, link
  end
end

local function useItem(bag, slot)
  local C = C_Container
  if C and type(C.UseContainerItem) == "function" then return try(C.UseContainerItem, bag, slot) end
  return try(UseContainerItem, bag, slot)
end

-- Items to keep even when grey: the Hearthstone, anything a route step names, vendor-only quest items.
local shopItems
local function kept(id)
  if id == HEARTHSTONE or Q.routeItems()[id] then return true end
  if not shopItems and type(ns.questShop) == "table" then
    shopItems = {}
    for _, list in pairs(ns.questShop) do
      for _, pair in ipairs(list) do shopItems[pair[1]] = true end
    end
  end
  return shopItems and shopItems[id] or false
end
V.kept = kept

-- Grey items with a sell price, in bag order.
local function scan()
  local queue = {}
  for _, bag in ipairs(ns.bagIDs()) do
    for slot = 1, numSlots(bag) do
      local id, count, quality, noValue, locked, link = slotInfo(bag, slot)
      if id and not locked and not kept(id) then
        local name, _, q, _, _, _, _, _, _, _, price = ns.itemInfo(link or id)
        quality = quality or q
        price = (noValue and 0) or tonumber(price) or 0
        if name and quality == 0 and price > 0 then
          queue[#queue + 1] = { bag = bag, slot = slot, id = id, count = count, value = price * count }
        end
      end
    end
  end
  return queue
end

local function isOpen()
  if not merchantOpen then return false end
  local frame = MerchantFrame
  return not (type(frame) == "table" and type(frame.IsShown) == "function") or frame:IsShown() and true or false
end

local function noteRepair(text) if visit then visit.repair = text end end

-- After the junk money is in: repair everything, if this vendor repairs and you can pay for it.
local function repair()
  if ns.db().noAutoRepair then noteRepair("repair off"); return end
  local can = try(CanMerchantRepair)
  if can ~= true and can ~= 1 then noteRepair("no repair here (CanMerchantRepair " .. tostring(can) .. ")"); return end
  local cost = tonumber((try(GetRepairAllCost))) or 0
  if cost <= 0 then noteRepair("nothing to repair"); return end
  local money = tonumber(try(GetMoney)) or 0
  if money < cost then
    noteRepair("not enough money for " .. ns.money(cost))
    ns.sayAs("helpers", "Not enough money to repair (" .. ns.money(cost) .. ").")
    return
  end
  V.onRepaired(cost)
  try(RepairAllItems)
  noteRepair("repaired for " .. ns.money(cost))
  ns.sayAs("helpers", "Repaired for " .. ns.money(cost) .. ".")
end

-- The junk money comes after a server round trip: when only that money makes the repair
-- affordable, the repair waits for PLAYER_MONEY (or 3 s, then says what's short).
local pendingRepair
local function repairWhenPaid(total)
  local cost = tonumber((try(GetRepairAllCost))) or 0
  local money = tonumber(try(GetMoney)) or 0
  if total <= 0 or cost <= money or cost > money + total then repair(); return end
  noteRepair("waiting for the junk money")
  local token = {}
  pendingRepair = token
  ns.after(3, function()
    if pendingRepair ~= token then return end
    pendingRepair = nil
    if isOpen() then repair() end
  end)
end

local function moneyArrived()
  if not (pendingRepair and isOpen()) then return end
  local cost = tonumber((try(GetRepairAllCost))) or 0
  if (tonumber(try(GetMoney)) or 0) >= cost then
    pendingRepair = nil
    repair()
  end
end

local function finish(stopped)
  local r = run
  if not r then return end
  run, V.selling = nil, false
  seen.sold, seen.total = seen.sold + r.sold, seen.total + r.total
  if r.visit then r.visit.sold, r.visit.total, r.visit.stopped = r.sold, r.total, stopped end
  if r.sold > 0 then
    ns.sayAs("helpers", "Sold " .. r.sold .. " grey item" .. (r.sold == 1 and "" or "s") .. " for " .. ns.money(r.total)
      .. (stopped and " (the vendor closed)" or "") .. ".")
  end
  if not stopped then repairWhenPaid(r.total) end
end

local function sellNext(r)
  if run ~= r then return end
  if not isOpen() then finish(true); return end
  local item = table.remove(r.queue, 1)
  if item then
    -- The bag may have changed since the scan: only sell the same item and count.
    local id, count = slotInfo(item.bag, item.slot)
    if id == item.id and count == item.count then
      V.onSold(item.value)
      useItem(item.bag, item.slot)
      r.sold, r.total = r.sold + 1, r.total + item.value
    end
  end
  if #r.queue == 0 then finish(false) else ns.after(STEP, function() sellNext(r) end) end
end

----------------------------------------------------------------------------
-- What your coming steps need: pending rows from the current step to the end of the next section.
-- Buy and collect steps count their items; quests with vendor-only items (QuestShopData.lua) count
-- theirs, from the quest log's objective once you have the quest. Per item the larger of the two
-- totals counts (a buy step and the quest it buys for name the same spices), less what you carry.
----------------------------------------------------------------------------

local function windowRows()
  local rows = Q.rows()
  local _, i = Q.current()
  local out = {}
  if not i then return out end
  local seenSections, last = 0, nil
  for n = i, #rows do
    local row = rows[n]
    if row.section ~= last then
      last, seenSections = row.section, seenSections + 1
      if seenSections > 2 then break end
    end
    if row.state == "pending" then out[#out + 1] = row end
  end
  return out
end

-- How many of `item` the quest still asks for: its log objective naming the item (0 once finished),
-- else the generated count.
local function questWants(id, name, generated)
  local entry = Q.log(id)
  if not entry then return generated end
  for _, obj in ipairs(entry.objectives or {}) do
    local text = type(obj.text) == "string" and obj.text
    if text and name and text:lower():find(name:lower(), 1, true) then
      if obj.finished == true or obj.finished == 1 then return 0 end
      return tonumber(obj.numRequired) or tonumber(text:match("%d+%s*/%s*(%d+)")) or generated
    end
  end
  return generated
end

local function itemName(item, names)
  local name = names and names[item]
  if name then return name end
  name = ns.itemInfo(item)
  return type(name) == "string" and name or nil
end

-- { { item, need, forText }, ... } in route order, then your profession steps' supplies.
-- names: item -> name (the vendor's list). wantAll = item -> { n, forText }: what the route ahead
-- wants in all, before your bags (Quick Sell keeps that many back).
function V.needs(names, wantAll)
  local steps, quests, order, forText, counted, turnins = {}, {}, {}, {}, {}, {}
  local function note(item, text, better)
    if not forText[item] then order[#order + 1] = item; forText[item] = text
    elseif better and forText[item] == "a step ahead" then forText[item] = text end
  end
  local rows = windowRows()
  for _, row in ipairs(rows) do
    local s = row.step
    if s.type == "turnin" and s.quest and s.npc then turnins[s.quest] = turnins[s.quest] or s.npc end
  end
  for _, row in ipairs(rows) do
    local s = row.step
    if s.type == "buy" or s.type == "collect" then
      if s.item then steps[s.item] = (steps[s.item] or 0) + (s.count or 1); note(s.item, "a step ahead") end
      for _, pair in ipairs(type(s.items) == "table" and s.items or {}) do
        steps[pair[1]] = (steps[pair[1]] or 0) + (pair[2] or 1)
        note(pair[1], "a step ahead")
      end
    end
    local shop = s.quest and not counted[s.quest] and type(ns.questShop) == "table" and ns.questShop[s.quest]
    if shop then
      counted[s.quest] = true
      local who = turnins[s.quest] or s.name or (Q.log(s.quest) or {}).title or "a quest ahead"
      for _, pair in ipairs(shop) do
        local item = pair[1]
        quests[item] = (quests[item] or 0) + questWants(s.quest, itemName(item, names), pair[2] or 1)
        note(item, who, true)
      end
    end
  end
  -- Profession supplies (Professions.lua) come by name: only what this vendor sells can be matched.
  local prof, profName = {}, {}
  if names and not ns.db().noProfShop and ns.profSupplies then
    local idOf = {}
    for id, name in pairs(names) do idOf[ns.enItem(name, id)] = id end
    for _, row in ipairs(ns.profSupplies()) do
      local id = idOf[row.name]
      if id then
        prof[id], profName[id] = (prof[id] or 0) + row.n, row.name
        note(id, row.label)
      end
    end
  end
  if wantAll then
    local out = {}
    for _, item in ipairs(order) do
      local n = math.max(steps[item] or 0, quests[item] or 0)
      if n > 0 then out[item] = { n = n, forText = Q.plain(forText[item]) } end
    end
    return out
  end
  local out = {}
  for _, item in ipairs(order) do
    local have = Q.itemCount(item)
    if profName[item] then have = math.max(have, Q.itemCount(profName[item])) end
    local need = math.max(steps[item] or 0, quests[item] or 0) + (prof[item] or 0) - have
    if need > 0 then out[#out + 1] = { item = item, need = need, forText = Q.plain(forText[item]) } end
  end
  return out
end
function V.wanted() return V.needs(nil, true) end

----------------------------------------------------------------------------
-- The shopping card
----------------------------------------------------------------------------

local card, place = nil, {}
local ROWS = 6
local CONFIRM = 5 -- seconds a purchase waits for its items before it's called failed
-- The last purchase until its items reach your bags: { rows = { { id, name, n, cost, before } } }.
-- Until then the card says Buying... and another click buys nothing.
local buying

local function goods()
  local list, names = {}, {}
  for i = 1, tonumber(try(GetMerchantNumItems)) or 0 do
    local id = try(GetMerchantItemID, i)
    if not id then
      local link = try(GetMerchantItemLink, i)
      id = type(link) == "string" and tonumber(link:match("item:(%d+)"))
    end
    local name, icon, price, per, stock, _, _, extended = try(GetMerchantItemInfo, i)
    if name == nil and type(C_MerchantFrame) == "table" and type(C_MerchantFrame.GetItemInfo) == "function" then
      local info = try(C_MerchantFrame.GetItemInfo, i)
      if type(info) == "table" then
        name, icon, price, per, stock, extended = info.name, info.texture, info.price, info.stackCount,
          info.numAvailable, info.hasExtendedCost
      end
    end
    price = tonumber(price)
    if id and type(name) == "string" and price and not extended and not list[id] then
      list[id] = { id = id, index = i, name = name, icon = icon, price = price, per = math.max(1, tonumber(per) or 1),
        stock = tonumber(stock) or -1 }
      names[id] = name
    end
  end
  return list, names
end

-- The rows the card shows: needed items this vendor sells, capped by its stock.
local function shopping()
  local list, names = goods()
  local rows, total = {}, 0
  for _, want in ipairs(V.needs(names)) do
    local g = list[want.item]
    if g and #rows < ROWS then
      local n = want.need
      local short = g.stock ~= -1 and g.stock < n
      if short then n = g.stock end
      if n > 0 then
        local cost = g.per == 1 and g.price * n or g.price * math.ceil(n / g.per)
        rows[#rows + 1] = { good = g, n = n, cost = cost, forText = want.forText, short = short }
        total = total + cost
      end
    end
  end
  return rows, total
end

local SNIPE_ROWS = 6
local snipeWatch

-- One pass over your bags (the reagent bag too): id -> count, and for ids in `want` (nil = none) the first name and
-- vendor price seen. Watching 250 Codex buys called a whole bag walk per item, on every coin a
-- sale moved: a 35-98 ms frame per sale (2026-12-10).
local function bagCounts(want)
  local counts, vendorOf, nameOf = {}, {}, {}
  for _, bag in ipairs(ns.bagIDs()) do
    for slot = 1, numSlots(bag) do
      local id, count, _, noValue, _, link = slotInfo(bag, slot)
      if id then
        counts[id] = (counts[id] or 0) + (tonumber(count) or 1)
        if want and want[id] and (vendorOf[id] == nil or nameOf[id] == nil) and vendorOf[id] ~= false then
          local name, _, _, _, _, _, _, _, _, _, price = ns.itemInfo(link or id)
          if name and not nameOf[id] then nameOf[id] = name end
          price = (noValue and 0) or tonumber(price)
          if price and price > 0 then vendorOf[id] = price elseif nameOf[id] then vendorOf[id] = false end
        end
      end
    end
  end
  for id, v in pairs(vendorOf) do if v == false then vendorOf[id] = nil end end
  return counts, vendorOf, nameOf
end

local function equippedCounts()
  local n = {}
  if type(GetInventoryItemLink) ~= "function" then return n end
  for s = 1, 19 do
    local link = try(GetInventoryItemLink, "player", s)
    local id = type(link) == "string" and tonumber(link:match("item:(%d+)"))
    if id then n[id] = (n[id] or 0) + 1 end
  end
  return n
end

-- Snapshots bag counts of any item the Codex bought on the AH so selling them to a vendor (either
-- manually by right-clicking or with the Sell snipes button) logs a completed trade win/loss.
local function snapshotSnipes()
  if not (ns.auctionTrade and ns.auctionMarket and ns.auctionMarket.record) then snipeWatch = nil; return end
  local open = (ns.auctionMarket.held or ns.auctionMarket.record)().openByID or {}
  local paid = ns.auctionTrade.notes and ns.auctionTrade.notes().paid or {}
  local ids = {}
  for id in pairs(open) do ids[id] = true end
  for id in pairs(paid) do if tonumber(id) then ids[tonumber(id)] = true end end
  local counts, vendorOf, nameOf = bagCounts(ids)
  local worn = equippedCounts()
  local watch, any = {}, false
  for id in pairs(ids) do
    local h, p = open[id], paid[id]
    local bagN = counts[id] or 0
    -- the vendor price is looked up for what you hold now; one arriving later takes the bag's price
    do
      local v = vendorOf[id] or (h and h.vendor) or (type(p) == "table" and p.vendor)
      if not v and bagN > 0 and ns.auctionTrade.vendorPrice then
        v = ns.auctionTrade.vendorPrice(id, ns.auction and ns.auction.price(id))
      end
      watch[id] = {
        bag = bagN,
        eq = worn[id] or 0,
        name = nameOf[id] or (h and h.name) or (type(p) == "table" and p.name),
        vendor = ns.auction.vendorValue(id, v),
      }
      any = true
    end
  end
  snipeWatch = any and watch or nil
end

-- A Sell snipes run says one summary line; its sales stay quiet unless Settings > Helpers > VENDOR
-- "A chat line per sniped item" (db.vendorSnipeLines) asks for a line each (then no summary).
local snipeRun
local snipeQuietUntil = 0
local function checkSnipeSales()
  if not snipeWatch or not (ns.auctionTrade and ns.auctionTrade.recordVendorSale) then return end
  local quiet = not ns.db().vendorSnipeLines and (snipeRun ~= nil or GetTime() < snipeQuietUntil)
  local counts, vendorOf, nameOf = bagCounts(snipeWatch)
  local worn = equippedCounts()
  for id, w in pairs(snipeWatch) do
    local nowBag, seenVendor, seenName = counts[id] or 0, vendorOf[id], nameOf[id]
    local nowEq = worn[id] or 0
    if seenVendor and seenVendor > 0 and not w.vendor then w.vendor = seenVendor end
    if seenName and not w.name then w.name = seenName end
    if nowBag > w.bag then
      w.bag, w.eq = nowBag, nowEq
    elseif nowBag < w.bag then
      local eqDelta = math.max(0, nowEq - w.eq)
      local soldQty = (w.bag - nowBag) - eqDelta
      w.bag, w.eq = nowBag, nowEq
      if soldQty > 0 and w.vendor and w.vendor > 0 then
        ns.auctionTrade.recordVendorSale(id, w.name, soldQty, w.vendor, quiet)
      end
    else
      w.eq = nowEq
    end
  end
end

-- Finds sniped under-vendor items currently in your bags for the vendor card's 1-click Sell snipes button.
-- Never sold as a snipe: soulbound items, quest items, and items a quest in your log asks for
-- (a player's cloak bought for a quest went with the snipes of the same kind).
local function boundAt(bag, slot)
  local C = C_Container
  if C and type(C.GetContainerItemInfo) == "function" then
    local info = try(C.GetContainerItemInfo, bag, slot)
    return type(info) == "table" and info.isBound and true or false
  end
  return false
end
local function questWanted()
  local names = {}
  local log = Q.logEntries and Q.logEntries()
  if type(log) ~= "table" then return names end
  for _, entry in pairs(log) do
    for _, o in ipairs(type(entry) == "table" and type(entry.objectives) == "table" and entry.objectives or {}) do
      local text = type(o) == "table" and type(o.text) == "string" and o.text or ""
      text = text:gsub("^%s*%d+%s*/%s*%d+%s*", ""):gsub("[:%s]*%d+%s*/%s*%d+%s*$", ""):gsub("^%s+", ""):gsub("%s+$", "")
      if text ~= "" then names[text:lower()] = true end
    end
  end
  return names
end
V.snipeSkipped = {}
local function notSnipe(bag, slot, name, classID, itemType, wanted)
  if boundAt(bag, slot) then return "soulbound" end
  if classID == 12 or itemType == "Quest" then return "a quest item" end
  if name and wanted[name:lower()] then return "a quest in your log needs it" end
end

local function snipeBagQueue()
  if not (ns.auctionTrade and ns.auctionMarket and ns.auctionMarket.record) then return {}, {}, 0, 0, 0 end
  local wanted = questWanted()
  V.snipeSkipped = {}
  local open = (ns.auctionMarket.held or ns.auctionMarket.record)().openByID or {}
  local paid = ns.auctionTrade.notes and ns.auctionTrade.notes().paid or {}
  local rows, byID, slots = {}, {}, {}
  local leftByID = {}
  local grossTotal, profitTotal, totalCount = 0, 0, 0
  for _, bag in ipairs(ns.bagIDs()) do
    for slot = 1, numSlots(bag) do
      local id, count, quality, noValue, locked, link = slotInfo(bag, slot)
      count = tonumber(count) or 1
      if id and not locked and not noValue and not kept(id) then
        local h, p = open[id], paid[id]
        if h or type(p) == "table" then
          local name, _, q, _, _, itemType, _, _, _, icon, sell, classID = ns.itemInfo(link or id)
          quality = quality or q or 1
          local v = tonumber(sell) or (h and h.vendor) or (type(p) == "table" and p.vendor)
            or (ns.auction and ns.auction.price(id) and ns.auction.price(id).vendor)
          v = ns.auction.vendorValue(id, v) or 0
          local eachPaid = (h and h.each) or (type(p) == "table" and tonumber(p.each)) or 0
          -- only what was bought as an under-vendor deal: a flip or any other Codex buy that
          -- happens to sit under its vendor price stays yours
          local isVendorSnipe = (h and h.kind == "vendor") or (type(p) == "table" and p.kind == "vendor")
          local why = isVendorSnipe and notSnipe(bag, slot, name, tonumber(classID), itemType, wanted)
          if why then
            V.snipeSkipped[#V.snipeSkipped + 1] = (name or ("item " .. id)) .. ": " .. why
          elseif quality >= 1 and v > 0 and isVendorSnipe then
            if leftByID[id] == nil then
              local held = (h and h.qty) or (type(p) == "table" and tonumber(p.qty)) or count
              local vq = type(p) == "table" and tonumber(p.vendorQty)
              leftByID[id] = vq and math.min(held, vq) or held
            end
            if leftByID[id] >= count and leftByID[id] > 0 then
              leftByID[id] = leftByID[id] - count
              local gross = v * count
              local profit = (v - eachPaid) * count
              slots[#slots + 1] = { bag = bag, slot = slot, id = id, count = count, value = gross }
              local r = byID[id]
              if not r then
                r = { id = id, name = name or (h and h.name) or ("item " .. id),
                  icon = icon or (ns.auction and ns.auction.iconOf(id)), n = 0, gross = 0, profit = 0 }
                byID[id] = r
                rows[#rows + 1] = r
              end
              r.n, r.gross, r.profit = r.n + count, r.gross + gross, r.profit + profit
              grossTotal, profitTotal, totalCount = grossTotal + gross, profitTotal + profit, totalCount + count
            end
          end
        end
      end
    end
  end
  -- the most valuable first: the card shows SNIPE_ROWS of them and sums the rest
  table.sort(rows, function(a, b)
    if a.gross ~= b.gross then return a.gross > b.gross end
    return a.id < b.id
  end)
  return rows, slots, grossTotal, profitTotal, totalCount
end

local function makeCard()
  local A, C = ns.art, ns.C
  local h = A.frame("Frame", "LevelingCodexShopCard", UIParent)
  h:SetSize(300, 100)
  h:SetFrameStrata("FULLSCREEN_DIALOG")
  h:SetClampedToScreen(true)
  h:EnableMouse(true)
  h:Hide()
  A.cardChrome(h) -- the tooltip border, flat edges, or external UI's panel behind it (painted in refreshCard)
  h.label = h:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  h.label.codexHead = 12
  h.label:SetPoint("TOPLEFT", 12, -10)
  h.label:SetText("FOR YOUR GUIDE")
  h.rows = {}
  for i = 1, ROWS do
    local r = {}
    local top = -26 - (i - 1) * 30
    r.icon = h:CreateTexture(nil, "ARTWORK")
    r.icon:SetSize(20, 20)
    r.icon:SetPoint("TOPLEFT", 12, top)
    r.name = h:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    r.name:SetPoint("TOPLEFT", 38, top)
    r.name:SetWidth(190)
    r.name:SetJustifyH("LEFT")
    r.price = h:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    r.price:SetPoint("TOPRIGHT", -12, top)
    r.price:SetJustifyH("RIGHT")
    r.sub = h:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    r.sub:SetPoint("TOPLEFT", 38, top - 13)
    r.sub:SetWidth(250)
    r.sub:SetJustifyH("LEFT")
    h.rows[i] = r
  end
  h.buy = A.button(h, 276, 22)
  h.buy:SetScript("OnClick", function() V.buy() end)
  h.snipeHead = h:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  h.snipeHead.codexHead = 12
  h.snipeHead:SetText("SNIPED FOR VENDOR")
  h.snipeRows = {}
  for i = 1, SNIPE_ROWS do
    local r = {}
    r.icon = h:CreateTexture(nil, "ARTWORK")
    r.icon:SetSize(20, 20)
    r.name = h:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    r.name:SetWidth(180)
    r.name:SetJustifyH("LEFT")
    r.name:SetWordWrap(false) -- a long name ran into the profit line under it
    r.price = h:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    r.price:SetJustifyH("RIGHT")
    r.sub = h:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    r.sub:SetWidth(250)
    r.sub:SetJustifyH("LEFT")
    r.sub:SetWordWrap(false)
    h.snipeRows[i] = r
  end
  h.snipeTotal = h:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  h.snipeTotal:SetJustifyH("RIGHT")
  h.snipeMore = h:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  h.snipeMore:SetWidth(276)
  h.snipeMore:SetJustifyH("LEFT")
  h.snipeMore:SetWordWrap(false)
  h.sellSnipes = A.button(h, 276, 22)
  h.sellSnipes:SetScript("OnClick", function() V.sellSnipes() end)
  -- Never attached to the controller (ns.gamepad): the card shows up by itself at every vendor, and
  -- as a controller popup it took the focus from the vendor window, so A bought its items.
  return h
end

local function hideCard()
  if card then card:Hide() end
  place.edgeRoot = nil
end

local function refreshCard()
  if ns.db().noShopCard or not isOpen() then hideCard(); return end
  local rows, total = shopping()
  local snipes, _, snipeGross, snipeProfit, snipeCount = snipeBagQueue()
  if #rows == 0 and #snipes == 0 then hideCard(); return end
  if not card then card = makeCard() end
  ns.art.paintCard(card)
  local y = 10
  card.label:SetShown(#rows > 0)
  for i, r in ipairs(card.rows) do
    local row = rows[i]
    local shown = row ~= nil
    r.icon:SetShown(shown); r.name:SetShown(shown); r.price:SetShown(shown); r.sub:SetShown(shown)
    if row then
      local top = -(y + 16 + (i - 1) * 30)
      r.icon:ClearAllPoints(); r.icon:SetPoint("TOPLEFT", 12, top)
      r.name:ClearAllPoints(); r.name:SetPoint("TOPLEFT", 38, top)
      r.price:ClearAllPoints(); r.price:SetPoint("TOPRIGHT", -12, top)
      r.sub:ClearAllPoints(); r.sub:SetPoint("TOPLEFT", 38, top - 13)
      ns.setIcon(r.icon, row.good.icon or "INV_Misc_Bag_10")
      r.name:SetText(Q.plain(row.n .. " x " .. row.good.name))
      r.price:SetText(ns.money(row.cost))
      r.sub:SetText(Q.plain("for " .. row.forText .. (row.short and ("  (only " .. row.n .. " in stock)") or "")))
    end
  end
  if #rows > 0 then
    local money = tonumber(try(GetMoney)) or 0
    local label = money >= total and ("Buy for " .. ns.money(total)) or ("Need " .. ns.money(total - money) .. " more")
    if buying then label = "Buying..." end
    card.buy:SetLabel(label)
    card.buy.codexLabel = label
    card.buy:ClearAllPoints()
    card.buy:SetPoint("TOPLEFT", 12, -(y + 20 + #rows * 30))
    card.buy:Show()
    y = y + 20 + #rows * 30 + 28
  else
    card.buy:Hide()
  end
  card.snipeHead:SetShown(#snipes > 0)
  if #snipes > 0 then
    card.snipeHead:ClearAllPoints()
    card.snipeHead:SetPoint("TOPLEFT", 12, -y)
    card.snipeHead:SetText("SNIPED FOR VENDOR")
    card.snipeTotal:ClearAllPoints()
    card.snipeTotal:SetPoint("TOPRIGHT", -12, -y)
    card.snipeTotal:SetText(Q.plain((snipeProfit >= 0 and "+" or "-") .. ns.money(math.abs(snipeProfit)) .. " profit"))
    if snipeProfit >= 0 then card.snipeTotal:SetTextColor(0.3, 0.9, 0.35) else card.snipeTotal:SetTextColor(1, 0.4, 0.35) end
    card.snipeTotal:Show()
    local showN = math.min(#snipes, SNIPE_ROWS)
    -- a full card leaves its last row to say what else the button sells
    local extra = #snipes - showN
    if extra > 0 then showN = SNIPE_ROWS - 1; extra = #snipes - showN end
    for i, r in ipairs(card.snipeRows) do
      local s = i <= showN and snipes[i] or nil
      local shown = s ~= nil
      r.icon:SetShown(shown); r.name:SetShown(shown); r.price:SetShown(shown); r.sub:SetShown(shown)
      if s then
        local top = -(y + 16 + (i - 1) * 30)
        r.icon:ClearAllPoints(); r.icon:SetPoint("TOPLEFT", 12, top)
        r.name:ClearAllPoints(); r.name:SetPoint("TOPLEFT", 38, top)
        r.price:ClearAllPoints(); r.price:SetPoint("TOPRIGHT", -12, top)
        r.sub:ClearAllPoints(); r.sub:SetPoint("TOPLEFT", 38, top - 13)
        ns.setIcon(r.icon, s.icon or "INV_Misc_Coin_01")
        r.name:SetText(Q.plain(s.n .. " x " .. s.name))
        r.price:SetText(ns.money(s.gross))
        local paid = s.gross - s.profit
        r.sub:SetText(Q.plain((s.profit >= 0 and "+" or "-") .. ns.money(math.abs(s.profit)) .. " profit"
          .. (paid > 0 and ("  (paid " .. ns.money(paid) .. ")") or "")))
        if s.profit >= 0 then r.sub:SetTextColor(0.3, 0.9, 0.35) else r.sub:SetTextColor(1, 0.4, 0.35) end
      end
    end
    local moreH = 0
    if extra > 0 then
      local g, n = 0, 0
      for i = showN + 1, #snipes do g, n = g + snipes[i].gross, n + snipes[i].n end
      card.snipeMore:ClearAllPoints()
      card.snipeMore:SetPoint("TOPLEFT", 12, -(y + 18 + showN * 30))
      card.snipeMore:SetText(Q.plain("and " .. extra .. (extra == 1 and " more item" or " more items") .. " (" .. n .. " in all, "
        .. ns.money(g) .. ")"))
      card.snipeMore:Show()
      moreH = 16
    else
      card.snipeMore:Hide()
    end
    local slabel = "Sell " .. snipeCount .. (snipeCount == 1 and " snipe for " or " snipes for ") .. ns.money(snipeGross)
      .. (snipeProfit > 0 and (" (+" .. ns.money(snipeProfit) .. ")") or "")
    if V.sellingSnipes and V.sellingSnipes() then slabel = "Selling snipes..." end
    card.sellSnipes:SetLabel(slabel)
    card.sellSnipes.codexLabel = "Sell snipes"
    card.sellSnipes:ClearAllPoints()
    card.sellSnipes:SetPoint("TOPLEFT", 12, -(y + 20 + showN * 30 + moreH))
    card.sellSnipes:Show()
    y = y + 20 + showN * 30 + moreH + 28
  else
    for _, r in ipairs(card.snipeRows) do r.icon:Hide(); r.name:Hide(); r.price:Hide(); r.sub:Hide() end
    card.sellSnipes:Hide()
    card.snipeTotal:Hide()
    card.snipeMore:Hide()
  end
  card:SetHeight(y + 6)
  local root = MerchantFrame
  if type(root) == "table" and type(root.IsShown) == "function" then
    ns.placeByWindow(card, root, place)
    -- Follow the vendor window closing with our own OnUpdate, never a hook on Blizzard's frame.
    if not place.watching then
      place.watching = true
      local wait = 0
      card:HookScript("OnUpdate", function(self, elapsed)
        wait = wait + (elapsed or 0)
        if wait < 0.2 then return end
        wait = 0
        local up = root:IsShown()
        if up then self.sawWindow = true elseif self.sawWindow then self.sawWindow = nil; hideCard() end
      end)
      card:HookScript("OnHide", function(self) self.sawWindow = nil end)
    end
  else
    card:ClearAllPoints()
    card:SetPoint("TOP", UIParent, "TOP", 0, -100)
  end
  card:Show()
end
V.refreshCard = function() refreshCard() end

-- Whether the client can count your bags; without it a purchase is taken on trust.
local function canCount()
  return type(C_Item) == "table" and type(C_Item.GetItemCount) == "function" or type(GetItemCount) == "function"
end

-- Say what the last purchase brought once it's in your bags. `final` (the wait is over): what never
-- came is called failed (the game says why: full bags, ...).
local function settle(final)
  if not buying then return end
  local waiting = {}
  for _, r in ipairs(buying.rows) do
    local got = canCount() and Q.itemCount(r.id) - r.before or r.n
    if got >= r.n then
      ns.sayAs("helpers", Q.plain("Bought " .. r.n .. " " .. r.name .. " for " .. ns.money(r.cost) .. "."))
    elseif final and got > 0 then
      ns.sayAs("helpers", Q.plain("Bought " .. got .. " of " .. r.n .. " " .. r.name .. "."))
    elseif final then
      ns.sayAs("helpers", Q.plain("Couldn't buy " .. r.n .. " " .. r.name .. "."))
    else
      waiting[#waiting + 1] = r
    end
  end
  buying.rows = waiting
  if final or #waiting == 0 then buying = nil end
end

-- Buy everything the card lists (only when you can pay for all of it).
-- Sells the snipes one slot every STEP (all in one frame, the game dropped some: three were left
-- on the card in game), each slot read again first; a pass that leaves some looks again, up to
-- SNIPE_PASSES times. onDone(sold, gross) when it ends. Returns how many it will try to sell.
local SNIPE_PASSES = 3
function V.sellSnipes(onDone, auto)
  if not isOpen() then hideCard(); return 0 end
  if snipeRun then return 0 end
  snapshotSnipes()
  local _, slots = snipeBagQueue()
  if #slots == 0 then refreshCard(); return 0 end
  local r = { slots = slots, i = 0, pass = 1, visit = visit }
  snipeRun = r
  local total = 0
  for _, sl in ipairs(slots) do total = total + sl.count end
  local _, _, startGross, startProfit = snipeBagQueue()
  local function done()
    -- sales the server confirms a moment later stay quiet too
    snipeQuietUntil = GetTime() + 5
    checkSnipeSales()
    if snipeRun == r then snipeRun = nil end
    refreshCard()
    -- what really left the bags (a dropped sale stays, unlocked, and is still listed)
    local _, _, leftGross, leftProfit, leftCount = snipeBagQueue()
    local sold = math.max(0, total - (leftCount or 0))
    local gross = math.max(0, (startGross or 0) - (leftGross or 0))
    local profit = (startProfit or 0) - (leftProfit or 0)
    if sold > 0 and not ns.db().vendorSnipeLines then
      ns.sayAs("helpers", "Sold " .. sold .. (sold == 1 and " snipe for " or " snipes for ") .. ns.money(gross)
        .. (profit > 0 and (" (+" .. ns.money(profit) .. ")") or "") .. "."
        .. (auto and " Hold Alt at the vendor to keep them." or ""))
    end
    if onDone then onDone(sold, gross) end
  end
  local step
  step = function()
    if snipeRun ~= r or visit ~= r.visit or not isOpen() then done(); return end
    r.i = r.i + 1
    local sl = r.slots[r.i]
    if not sl then
      -- what's still there (a sale the game dropped) gets another pass; the sales so far are filed
      -- first (the money events that do it wait for the run), so what they used up isn't sold twice
      checkSnipeSales()
      local _, again = snipeBagQueue()
      if #again > 0 and r.pass < SNIPE_PASSES then
        r.pass, r.slots, r.i = r.pass + 1, again, 0
        V.snipePasses = (V.snipePasses or 0) + 1
        ns.after(STEP * 2, step)
      else
        done()
      end
      return
    end
    local id, count, _, _, locked = slotInfo(sl.bag, sl.slot)
    if id == sl.id and count == sl.count and not locked then
      V.onSold(sl.value)
      useItem(sl.bag, sl.slot)
    end
    ns.after(STEP, step)
  end
  step()
  refreshCard()
  return total
end
function V.sellingSnipes() return snipeRun ~= nil end
function V.isOpen() return merchantOpen end

function V.buy()
  if not isOpen() then hideCard(); return end
  -- the items arrive after a server round trip: until then another click must not buy them again
  if buying then return end
  local rows, total = shopping()
  if #rows == 0 or (tonumber(try(GetMoney)) or 0) < total then refreshCard(); return end
  V.onBought(total)
  local this = { rows = {} }
  for _, row in ipairs(rows) do
    local g = row.good
    this.rows[#this.rows + 1] = { id = g.id, name = g.name, n = row.n, cost = row.cost, before = Q.itemCount(g.id) }
  end
  buying = this
  for _, row in ipairs(rows) do
    local g = row.good
    if g.per == 1 then
      local chunk = math.max(1, tonumber(try(GetMerchantItemMaxStack, g.index)) or 20)
      local left = row.n
      while left > 0 do
        local k = math.min(chunk, left)
        try(BuyMerchantItem, g.index, k)
        left = left - k
      end
    else
      for _ = 1, math.ceil(row.n / g.per) do try(BuyMerchantItem, g.index) end
    end
  end
  settle(false)
  ns.after(CONFIRM, function()
    if buying == this then settle(true); if isOpen() then refreshCard() end end
  end)
  refreshCard()
end

-- Settings > Helpers > VENDOR "Sell sniped items at vendors" (db.vendorSellSnipes, off by default):
-- the items the Sniped for vendor card lists are sold as the window shows, like Sell snipes.
local function autoSellSnipes(v)
  if not ns.db().vendorSellSnipes then return end
  ns.after(STEP, function()
    if visit ~= v or not isOpen() then return end
    local _, _, _, _, count = snipeBagQueue()
    if (count or 0) <= 0 then return end
    V.sellSnipes(function(sold)
      if sold > 0 then v.snipes = sold end
    end, true)
  end)
end

-- The window is there: sell the greys, then repair.
local function begin(v)
  autoSellSnipes(v)
  local r = { queue = ns.db().noAutoSell and {} or scan(), sold = 0, total = 0, visit = v }
  v.greys = ns.db().noAutoSell and "selling off" or #r.queue
  if #r.queue == 0 then repair(); return end
  run, V.selling = r, true
  ns.after(STEP, function() sellNext(r) end)
end

-- Forever fires MERCHANT_SHOW before the vendor window shows (reference guide B's Forever build says so too),
-- and a run that started then found the window "closed" and stopped before its first sale: the
-- visit waits for the window (up to WINDOW_WAIT), then sells and repairs. Alt and combat are read
-- as the vendor opens.
local function onShow()
  merchantOpen = true
  place.side = nil -- the card picks its side afresh each visit, then keeps it
  seen.visits = seen.visits + 1
  snapshotSnipes()
  if run then finish(true) end
  local v = { at = GetTime() }
  visit = v
  if try(InCombatLockdown) then v.note = "held back (combat)"; return end
  if try(IsAltKeyDown) then v.note = "held back (Alt)"; return end
  local function wait()
    if visit ~= v or not merchantOpen then return end
    if isOpen() then
      v.window = GetTime() - v.at
      begin(v)
      if v.window > 0 then refreshCard() end
      return
    end
    if GetTime() - v.at >= WINDOW_WAIT then v.note = "the vendor window never showed"; return end
    ns.after(0.1, wait)
  end
  wait()
end

-- A purchase still on its way is kept: its items can arrive after the window closes.
local function onClose()
  checkSnipeSales()
  snipeWatch = nil
  merchantOpen, pendingRepair = false, nil
  if visit and not visit.window and not visit.note then visit.note = "closed before its window showed" end
  finish(true)
  hideCard()
end

-- Money and bag events come in pairs for every coin a sale moves (and a grey run sells one item
-- every STEP): they are folded into one look at the snipes and one card redraw, REFRESH_GAP after
-- the first, REFRESH_RUN while a selling run goes.
V.REFRESH_GAP, V.REFRESH_RUN = 0.1, 0.6
local refreshPending
local function refreshSoon()
  if refreshPending then return end
  refreshPending = true
  ns.after((run or snipeRun) and V.REFRESH_RUN or V.REFRESH_GAP, function()
    refreshPending = nil
    if merchantOpen then checkSnipeSales(); refreshCard() end
  end)
end

function ns.startVendor()
  if events then return end
  events = CreateFrame("Frame")
  for _, ev in ipairs({ "MERCHANT_SHOW", "MERCHANT_CLOSED", "MERCHANT_UPDATE", "BAG_UPDATE_DELAYED", "PLAYER_MONEY" }) do
    pcall(events.RegisterEvent, events, ev)
  end
  if ns.perfWatch then ns.perfWatch(events, "Vendor.lua") end
  events:SetScript("OnEvent", function(_, event)
    if event == "MERCHANT_SHOW" then
      onShow()
      refreshCard()
      -- the window can open just after the event: place the card against it once it's there
      ns.after(0.3, function() if isOpen() then refreshCard() end end)
    elseif event == "MERCHANT_CLOSED" then
      onClose()
    elseif event == "PLAYER_MONEY" then
      if merchantOpen then refreshSoon() end
      moneyArrived()
    else
      if event == "BAG_UPDATE_DELAYED" then settle(false) end
      if merchantOpen then refreshSoon() end
    end
  end)
end

local function visitLine()
  local v = visit
  if not v then return "vendor: last visit: none this session" end
  local parts = {}
  if v.window then parts[#parts + 1] = string.format("window %.1f s after MERCHANT_SHOW", v.window) end
  if v.note then parts[#parts + 1] = v.note end
  if v.greys == 0 then parts[#parts + 1] = "no greys to sell"
  elseif type(v.greys) == "string" then parts[#parts + 1] = v.greys end
  if v.sold then
    parts[#parts + 1] = "sold " .. v.sold .. " grey item" .. (v.sold == 1 and "" or "s") .. " for "
      .. ns.money(v.total) .. (v.stopped and " (stopped: the window closed)" or "")
  end
  if v.repair then parts[#parts + 1] = v.repair end
  return "vendor: last visit: " .. (#parts > 0 and table.concat(parts, "; ") or "nothing done yet")
end

function ns.vendorDebugLines()
  return { "vendor: " .. seen.visits .. " visits this session, sold " .. seen.sold .. " grey items for "
    .. ns.money(seen.total) .. (V.selling and ", selling now" or ""), visitLine(),
    "snipes kept from the vendor: " .. (#(V.snipeSkipped or {}) > 0 and table.concat(V.snipeSkipped, "; ") or "none") }
end

-- The key binding's button (CLICK LevelingCodexShopBuy:LeftButton): the shopping card's Buy, for the
-- controller (the card never takes the pad: it took the vendor window's focus once).
do
  local b = CreateFrame("Button", "LevelingCodexShopBuy", UIParent)
  b:Hide()
  b:SetScript("OnClick", function()
    local card = _G.LevelingCodexShopCard
    if card and card:IsShown() and card.buy and card.buy:IsShown() then card.buy:Click() end
  end)
end
