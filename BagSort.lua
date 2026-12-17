-- BagSort.lua: automatic bag clean-up (Michael, 2026-12-05).
-- Runs the game's own Clean Up Bags (C_Container.SortBags, else the old global SortBags) by itself:
-- when you close your bags, a few seconds after looting stops, and when you leave a vendor or a
-- mailbox. Never in combat (it waits for PLAYER_REGEN_ENABLED), never while a vendor, mailbox,
-- auction house, bank, trade or crafting window is open, while the cursor holds an item, while a
-- bag item is locked (an item on its way somewhere), while the Codex's own selling, mail taking or
-- buying runs, or more often than every B.GAP seconds.
-- Only the game's sort call: no hooks on Blizzard's bag frames, and bag closing is read by a 0.5 s
-- poll of the bag frames' IsShown alone. Never call IsBagOpen (or any other bag function the game
-- writes in Lua): on Forever's bags it builds the bag frames' cache, and built from add-on code that
-- taints every bag click, so opening a box or drinking a potion got "Helper Codex has been blocked"
-- (2026-12-13).
-- Settings > Helpers > BAGS: db.noBagSort (on by default), `/codex sort` sorts now.
local _, ns = ...
local B = {}
ns.bagSort = B

B.DELAY = 1.5       -- seconds after a trigger before sorting (later triggers push it back)
B.LOOT_DELAY = 3    -- seconds after looting stops
B.GAP = 10          -- seconds between two automatic sorts
B.POLL = 0.5

local pending, due, lastAt, why = false, 0, nil, nil
local stats = { sorts = 0, held = nil, last = nil }

local function try(f, ...)
  if type(f) ~= "function" then return nil end
  local ok, a, b = pcall(f, ...)
  if ok then return a, b end
end

function B.sortFn()
  if type(C_Container) == "table" and type(C_Container.SortBags) == "function" then return C_Container.SortBags end
  if type(SortBags) == "function" then return SortBags end
end

function B.enabled() return not ns.db().noBagSort and B.sortFn() ~= nil end

local function shown(name)
  local f = _G[name]
  return type(f) == "table" and type(f.IsShown) == "function" and f:IsShown() and true or false
end

-- Are any of your bags open? The bag frames' visibility only (C methods: they write nothing).
local BAG_FRAMES = { "ContainerFrameCombinedBags" }
for i = 1, 13 do BAG_FRAMES[#BAG_FRAMES + 1] = "ContainerFrame" .. i end
function B.bagsOpen()
  for _, name in ipairs(BAG_FRAMES) do if shown(name) then return true end end
  return false
end

local WINDOWS = { "MerchantFrame", "MailFrame", "AuctionHouseFrame", "AuctionFrame", "BankFrame",
  "TradeFrame", "GuildBankFrame", "TradeSkillFrame", "ProfessionsFrame", "CraftFrame", "LootFrame" }

-- Why not now (nil = go ahead).
function B.blocked()
  if try(InCombatLockdown) or try(UnitAffectingCombat, "player") then return "combat" end
  if try(UnitIsDeadOrGhost, "player") then return "dead" end
  for _, name in ipairs(WINDOWS) do if shown(name) then return name end end
  if ns.vendor and (ns.vendor.selling or (ns.vendor.sellingSnipes and ns.vendor.sellingSnipes())) then return "selling" end
  if ns.mailbox and ns.mailbox.running and ns.mailbox.running() then return "taking mail" end
  if ns.vendor and ns.vendor.isOpen and ns.vendor.isOpen() then return "vendor open" end
  if ns.mailbox and ns.mailbox.isOpen and ns.mailbox.isOpen() then return "mailbox open" end
  if ns.loot and ns.loot.equip and ns.loot.equip.pending then return "equipping an upgrade" end
  if try(GetCursorInfo) then return "cursor holds something" end
  local C = type(C_Container) == "table" and C_Container or nil
  if C and type(C.GetContainerNumSlots) == "function" and type(C.GetContainerItemInfo) == "function" then
    for _, bag in ipairs(ns.bagIDs()) do
      for slot = 1, try(C.GetContainerNumSlots, bag) or 0 do
        local info = try(C.GetContainerItemInfo, bag, slot)
        if type(info) == "table" and info.isLocked then return "an item is moving" end
      end
    end
  end
end

-- Sort now. auto = a trigger (keeps the gap); false = `/codex sort`.
function B.sort(auto)
  local fn = B.sortFn()
  if not fn then return false, "this client has no Clean Up Bags" end
  local held = B.blocked()
  if held then return false, held end
  local now = GetTime()
  if auto and lastAt and now - lastAt < B.GAP then return false, "sorted moments ago" end
  local ok = pcall(fn)
  if not ok then return false, "the game refused" end
  lastAt = now
  stats.sorts = stats.sorts + 1
  stats.last = why or "by hand"
  return true
end

local function tick()
  if not pending or GetTime() < due then return end
  if not B.enabled() then pending = false; return end
  local held = B.blocked()
  if held then
    stats.held = held
    -- combat waits for PLAYER_REGEN_ENABLED; a window or a moving item is looked at again
    if held ~= "combat" then due = GetTime() + 1 end
    return
  end
  pending = false
  stats.held = nil
  B.sort(true)
end

-- Ask for a sort in `delay` seconds; a newer request pushes it back (looting mob after mob).
function B.request(reason, delay)
  if not B.enabled() then return end
  pending, why = true, reason
  due = GetTime() + (delay or B.DELAY)
end

local events, poller, wasOpen, wasVendor, wasMail
local function vendorOpen() return ns.vendor and ns.vendor.isOpen and ns.vendor.isOpen() or false end
local function mailOpen() return ns.mailbox and ns.mailbox.isOpen and ns.mailbox.isOpen() or false end
function ns.startBagSort()
  if events then return end
  events = CreateFrame("Frame")
  for _, ev in ipairs({ "LOOT_OPENED", "LOOT_CLOSED", "MERCHANT_CLOSED", "MAIL_CLOSED", "PLAYER_REGEN_ENABLED" }) do
    pcall(events.RegisterEvent, events, ev)
  end
  if ns.perfWatch then ns.perfWatch(events, "BagSort.lua") end
  events:SetScript("OnEvent", function(_, event)
    if event == "LOOT_OPENED" then
      if pending then due = math.max(due, GetTime() + B.LOOT_DELAY) end
    elseif event == "LOOT_CLOSED" then
      B.request("loot", B.LOOT_DELAY)
    elseif event == "MERCHANT_CLOSED" then
      B.request("vendor")
    elseif event == "MAIL_CLOSED" then
      B.request("mailbox")
    elseif event == "PLAYER_REGEN_ENABLED" then
      if pending then due = math.max(due, GetTime() + 1) end
    end
  end)
  wasOpen = B.bagsOpen()
  poller = ns.every(B.POLL, function()
    local open = B.bagsOpen()
    if wasOpen and not open then B.request("bags closed") end
    wasOpen = open
    -- the controller's mail window doesn't always send MAIL_CLOSED: Mailbox.lua's own close counts
    local v, m = vendorOpen(), mailOpen()
    if wasVendor and not v then B.request("vendor") end
    if wasMail and not m then B.request("mailbox") end
    wasVendor, wasMail = v, m
    tick()
  end)
end

function B.slash()
  local ok, held = B.sort(false)
  if ok then ns.sayAs("helpers", "bags cleaned up.")
  else ns.sayAs("helpers", "can't clean up the bags now: " .. tostring(held) .. ".") end
end

function ns.bagSortDebugLines()
  return { string.format("bag clean-up: %s, %d this session, last %s%s",
    ns.db().noBagSort and "off" or (B.sortFn() and "on" or "no sort API"), stats.sorts, stats.last or "none",
    pending and (", waiting (" .. (stats.held or why or "?") .. ")") or "") }
end
