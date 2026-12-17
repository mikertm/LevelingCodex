-- AuctionWorth.lua: your net worth (ns.auctionWorth, NW), read-only.
-- What each character on the realm is worth: gold, what its bags and bank would fetch (an item's
-- usual price after the auction house's 5% cut, or what a vendor pays when that's more or when the
-- item is soulbound), its auctions (their buyout after the cut) and the mail on the way (money in
-- the inbox and the Codex's buys that haven't been taken yet). One figure per character per day,
-- kept 120 days, so the Market's Net worth view can chart it. The bank only counts while you have
-- it open (the client tells nothing else), so its last reading is kept; auctions likewise come from
-- the last time the auction house listed them.
local _, ns = ...

local NW = {}
ns.auctionWorth = NW
NW.CUT = 0.05
NW.KEEP_DAYS = 120
NW.GAP = 20 -- a snapshot at most this often after money or bag changes
NW.TOP = 10 -- most valuable items kept per character
local HEARTHSTONE = 6948

local function try(fn, ...)
  if type(fn) ~= "function" then return nil end
  local r = { pcall(fn, ...) }
  if not r[1] then return nil end
  return unpack(r, 2)
end
local function now() return tonumber(time and time()) or 0 end
local function today() return math.floor(now() / 86400) end
local function A() return ns.auction end
local function T() return ns.auctionTrade end

local function realm()
  local ok, r = pcall(GetRealmName)
  return ok and type(r) == "string" and r ~= "" and r or "?"
end
function NW.me()
  local t = T()
  if t and t.charKey then return t.charKey() end
  local ok, n = pcall(UnitName, "player")
  return ok and n or "?"
end

-- db.netWorth[realm][char] = { gold, bags, bank, listed, mail, at, bankAt, listedAt, mailAt, top, days = { [day] = total } }
function NW.store()
  local d = ns.db()
  if type(d.netWorth) ~= "table" then d.netWorth = {} end
  local r = realm()
  if type(d.netWorth[r]) ~= "table" then d.netWorth[r] = {} end
  return d.netWorth[r]
end
local function mine()
  local s = NW.store()
  local k = NW.me()
  if type(s[k]) ~= "table" then s[k] = { days = {} } end
  if type(s[k].days) ~= "table" then s[k].days = {} end
  return s[k]
end
NW.mine = mine

----------------------------------------------------------------------------
-- What an item would fetch
----------------------------------------------------------------------------

-- each (copper), how ("ah"/"vendor"/nil) for n of an item; bound items only sell to a vendor.
function NW.each(id, bound)
  id = tonumber(id)
  if not id then return 0 end
  local vendor = tonumber((select(11, ns.itemInfo(id)))) or 0
  local a = A()
  if not bound and a and a.price then
    local p = a.price(id)
    if type(p) == "table" then
      -- the usual price, but never more than the lowest listing now (what a sale today would fetch)
      local v = tonumber(p.usual) or tonumber(p.low)
      if tonumber(p.low) and (tonumber(p.n) or 0) > 0 and v then v = math.min(v, tonumber(p.low)) end
      if v and v > 0 then
        local net = math.floor(v * (1 - NW.CUT) + 0.5)
        if net >= vendor then return net, "ah" end
      end
    end
  end
  if vendor > 0 then return vendor, "vendor" end
  return 0
end

-- The bags (with the reagent bag) or the bank (-1 and its bags): total, { [id] = { id, name, n, value, bound } }
local function readBags(bags)
  local C = type(C_Container) == "table" and C_Container
  if not (C and type(C.GetContainerNumSlots) == "function" and type(C.GetContainerItemInfo) == "function") then return nil end
  local total, items = 0, {}
  for _, bag in ipairs(bags) do
    for slot = 1, tonumber(try(C.GetContainerNumSlots, bag)) or 0 do
      local info = try(C.GetContainerItemInfo, bag, slot)
      local id = type(info) == "table" and tonumber(info.itemID)
      if id and id ~= HEARTHSTONE then
        local n = tonumber(info.stackCount) or 1
        local key = id .. (info.isBound and "b" or "")
        local e = items[key]
        if not e then
          local name = ns.itemInfo(id) or (type(info.hyperlink) == "string" and info.hyperlink:match("%[(.-)%]")) or ("item " .. id)
          e = { id = id, name = name, n = 0, bound = info.isBound and true or nil }
          items[key] = e
        end
        e.n = e.n + n
      end
    end
  end
  for _, e in pairs(items) do
    e.value = NW.each(e.id, e.bound) * e.n
    total = total + e.value
  end
  return total, items
end
-- read at call time: ns.bagIDs() / ns.bankBagIDs() (the reagent bag moves the bank bags up one)

----------------------------------------------------------------------------
-- Snapshots
----------------------------------------------------------------------------

local bankOpen, topBags = false, {}

-- the n most valuable entries of a { [key] = { id, name, n, value, bound } } list, as saved rows
local function best(items, n)
  local out = {}
  for _, e in pairs(items) do if (e.value or 0) > 0 then out[#out + 1] = e end end
  table.sort(out, function(a, b) if a.value ~= b.value then return a.value > b.value end return a.name < b.name end)
  local keep = {}
  for i = 1, math.min(n, #out) do
    local e = out[i]
    keep[i] = { id = e.id, name = ns.plain(e.name), n = e.n, v = e.value, b = e.bound }
  end
  return keep
end

local function topOf(rec)
  local all = {}
  local bank = {}
  for i, e in ipairs(type(rec.bankItems) == "table" and rec.bankItems or {}) do
    bank[i] = { id = e.id, name = e.name or "?", n = e.n or 1, value = e.v or 0, bound = e.b }
  end
  for _, src in ipairs({ topBags, bank }) do
    for _, e in pairs(src) do
      if e.value > 0 then
        local k = tostring(e.id)
        local x = all[k]
        if x then x.n, x.value = x.n + e.n, x.value + e.value
        else all[k] = { id = e.id, name = e.name, n = e.n, value = e.value, bound = e.bound } end
      end
    end
  end
  rec.top = best(all, NW.TOP)
end

-- What a character's figure adds up to.
function NW.total(rec)
  if type(rec) ~= "table" then return 0 end
  return (tonumber(rec.gold) or 0) + (tonumber(rec.bags) or 0) + (tonumber(rec.bank) or 0)
    + (tonumber(rec.listed) or 0) + (tonumber(rec.mail) or 0)
end

-- Read everything this character holds now and file today's figure.
function NW.snap()
  local rec = mine()
  rec.gold = tonumber(try(GetMoney)) or rec.gold or 0
  local bags, items = readBags(ns.bagIDs())
  if bags then rec.bags, topBags = bags, items end
  if bankOpen then
    local bank, bitems = readBags(ns.bankBagIDs())
    if bank then rec.bank, rec.bankAt, rec.bankItems = bank, now(), best(bitems, NW.TOP) end
  end
  -- auctions: the auction house's last list of yours
  local t = T()
  if t and t.mine and t.mine.at and type(t.mine.list) == "table" then
    local listed = 0
    for _, row in ipairs(t.mine.list) do
      local each = tonumber(row.unit) or NW.each(row.id)
      listed = listed + math.floor(each * (row.qty or 1) * (1 - NW.CUT) + 0.5)
    end
    rec.listed, rec.listedAt, rec.listedN = listed, t.mine.at, #t.mine.list
  end
  -- the mail: Codex buys on the way, plus the inbox's money when it was last open
  local onWay = 0
  local Sp = ns.auctionShop
  if Sp and Sp.onWay then
    local d = ns.db()
    local k = realm() .. "/" .. NW.me()
    local m = type(d.shopMail) == "table" and d.shopMail[k]
    if type(m) == "table" then
      local a = A()
      for name in pairs(m) do
        local n = Sp.onWay(name)
        local id = a and a.idFor and a.idFor(name)
        if n > 0 and id then onWay = onWay + NW.each(id) * n end
      end
    end
  end
  rec.mail = onWay + (tonumber(rec.inbox) or 0)
  if bags then topOf(rec) end
  rec.at = now()
  local day = today()
  rec.days[day] = NW.total(rec)
  for d in pairs(rec.days) do
    if type(d) ~= "number" or day - d > NW.KEEP_DAYS then rec.days[d] = nil end
  end
  NW.version = (NW.version or 0) + 1
  return rec
end

-- A snapshot unless the last one is under s seconds old (the pages call this as they draw).
function NW.snapIfOld(s)
  if now() - (tonumber(mine().at) or 0) >= (s or 10) then pcall(NW.snap) end
end

local pending
function NW.snapSoon(wait)
  if pending then return end
  pending = true
  ns.after(wait or NW.GAP, function()
    pending = nil
    pcall(NW.snap)
  end)
end

----------------------------------------------------------------------------
-- Readers
----------------------------------------------------------------------------

-- { { name, rec, total, me } } for every character on the realm, richest first.
function NW.characters()
  local out, me = {}, NW.me()
  for name, rec in pairs(NW.store()) do
    if type(rec) == "table" and rec.at then
      out[#out + 1] = { name = name, rec = rec, total = NW.total(rec), me = name == me or nil }
    end
  end
  table.sort(out, function(a, b) if a.total ~= b.total then return a.total > b.total end return a.name < b.name end)
  return out
end

-- Every character together now.
function NW.all()
  local sum = 0
  for _, c in ipairs(NW.characters()) do sum = sum + c.total end
  return sum
end

-- The realm's total on a day: each character's figure that day, else its last one before it
-- (a character you didn't play still holds what it held). nil before any figure.
local function onDay(rec, day)
  local best, bestDay
  for d, v in pairs(rec.days or {}) do
    if type(d) == "number" and d <= day and (not bestDay or d > bestDay) then best, bestDay = v, d end
  end
  return best
end
function NW.allOn(day, char)
  local sum, any = 0, false
  for name, rec in pairs(NW.store()) do
    if type(rec) == "table" and (not char or char == name) then
      local v = onDay(rec, day)
      if v then sum, any = sum + v, true end
    end
  end
  return any and sum or nil
end

-- The change over the last n days: amount, percent (nil without a figure that far back).
function NW.change(n, char)
  local d = today()
  local nowV = char and NW.total(NW.store()[char]) or NW.all()
  local before = NW.allOn(d - n, char)
  if not before then return nil end
  return nowV - before, before > 0 and math.floor((nowV - before) * 100 / before + 0.5) or nil
end

-- Chart points over the last n days (only days with a figure), oldest first: { { v, label, sub } }.
function NW.series(n, char)
  local d, pts = today(), {}
  local first
  for _, rec in pairs(NW.store()) do
    for day in pairs(type(rec) == "table" and rec.days or {}) do
      if type(day) == "number" and (not first or day < first) then first = day end
    end
  end
  if not first then return pts end
  for day = math.max(first, d - n + 1), d do
    local v = NW.allOn(day, char)
    if v then
      local ago = d - day
      pts[#pts + 1] = { v = day == d and (char and NW.total(NW.store()[char]) or NW.all()) or v,
        label = ago == 0 and "today" or (ago == 1 and "yesterday" or (ago .. " days ago")) }
    end
  end
  return pts
end

-- This character's parts: { { label, value, note } }.
function NW.parts(rec)
  rec = rec or mine()
  local a = A()
  local function age(at) return at and a and a.age and a.age(at) or nil end
  return {
    { "Gold", tonumber(rec.gold) or 0, "in your bags" },
    { "Bags", tonumber(rec.bags) or 0, "what your items would fetch" },
    { "Bank", tonumber(rec.bank) or 0, rec.bankAt and ("seen " .. age(rec.bankAt)) or "open your bank once to count it" },
    { "Auctions", tonumber(rec.listed) or 0, rec.listedAt and ((rec.listedN or 0) .. " listed, read " .. age(rec.listedAt)) or "read at the auction house" },
    { "Mail", tonumber(rec.mail) or 0, "money and buys waiting in the mailbox" },
  }
end

----------------------------------------------------------------------------
-- Events
----------------------------------------------------------------------------

local frame
function ns.startAuctionWorth()
  if frame then return end
  frame = CreateFrame("Frame")
  for _, ev in ipairs({ "PLAYER_MONEY", "BAG_UPDATE_DELAYED", "BANKFRAME_OPENED", "BANKFRAME_CLOSED",
    "PLAYERBANKSLOTS_CHANGED", "MAIL_SHOW", "MAIL_INBOX_UPDATE", "MAIL_CLOSED", "OWNED_AUCTIONS_UPDATED",
    "AUCTION_HOUSE_CLOSED", "PLAYER_LOGOUT" }) do
    pcall(frame.RegisterEvent, frame, ev)
  end
  if ns.perfWatch then ns.perfWatch(frame, "AuctionWorth.lua") end
  frame:SetScript("OnEvent", function(_, event)
    if event == "BANKFRAME_OPENED" then
      bankOpen = true
      NW.snapSoon(1)
    elseif event == "BANKFRAME_CLOSED" then
      pcall(NW.snap)
      bankOpen = false
    elseif event == "PLAYERBANKSLOTS_CHANGED" then
      if bankOpen then NW.snapSoon(2) end
    elseif event == "MAIL_SHOW" or event == "MAIL_INBOX_UPDATE" then
      local M = ns.mailbox
      local s = M and M.summary and try(M.summary)
      if type(s) == "table" then mine().inbox = tonumber(s.money) or 0 end
      NW.snapSoon(2)
    elseif event == "OWNED_AUCTIONS_UPDATED" then
      NW.snapSoon(1)
    elseif event == "PLAYER_LOGOUT" or event == "AUCTION_HOUSE_CLOSED" or event == "MAIL_CLOSED" then
      pcall(NW.snap)
    else
      NW.snapSoon()
    end
  end)
  ns.after(8, function() pcall(NW.snap) end)
end

function ns.auctionWorthDebugLines()
  local rec = mine()
  local chars = NW.characters()
  return { "net worth: " .. ns.money(NW.all()) .. " across " .. #chars .. " character(s); you " .. ns.money(NW.total(rec))
    .. " (gold " .. ns.money(rec.gold or 0) .. ", bags " .. ns.money(rec.bags or 0) .. ", bank " .. ns.money(rec.bank or 0)
    .. (rec.bankAt and "" or " never seen") .. ", auctions " .. ns.money(rec.listed or 0) .. ", mail " .. ns.money(rec.mail or 0) .. ")" }
end
