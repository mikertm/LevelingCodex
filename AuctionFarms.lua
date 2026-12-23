-- AuctionFarms.lua: Gold farms for your level (the Auction Codex's Farms tab and a card on the Gold
-- tab). Read-only. GoldFarmData.lua lists Forever farms (mobs, ore, herbs, fish) with mob levels,
-- drops per kill and kills (or nodes) an hour; this prices every drop from your own scans and gives
-- gold an hour: the drops as the Net worth figures them (the usual price, never more than the lowest
-- listing, after the 5% cut, or what a vendor pays when that's more), plus the coin the mobs carry and
-- what a vendor pays for the rest of their loot, plus their hides with Skinning. Stats.lua's zone record (coin looted and
-- the time spent there) is shown beside it as a check on the estimate.
local _, ns = ...
local GF = {}
ns.auctionFarms = GF

local function A() return ns.auction end
local function try(f, ...) if type(f) ~= "function" then return end; local ok, a, b, c = pcall(f, ...); if ok then return a, b, c end end

GF.KINDS = {
  { "All", "all", "Every kind of farm." },
  { "Mobs", "mobs", "Killing for drops, coin and vendor loot." },
  { "Gathering", "gather", "Mining, herb and fishing loops (needs the profession)." },
}
GF.SCOPES = {
  { "Your level", "level", "Farms whose mobs suit your level, and gathering loops for your skill." },
  { "All levels", "all", "Every farm, best gold an hour first." },
}
GF.SORTS = {
  { "Gold", "gold", "Best gold an hour first, by your scans' prices." },
  { "Level", "level", "The farms whose mobs are closest to your level first." },
  { "Your runs", "mine", "Farms you've timed first, by your real gold an hour." },
}
GF.LEVEL_BELOW = 1   -- a farm opens at its lowest mob level - 1
GF.LEVEL_ABOVE = 8   -- and stays on your list until its highest mob level + 8
GF.CUT = 0.05

local function myFaction()
  local f = try(UnitFactionGroup, "player")
  return f == "Horde" and "H" or "A"
end
-- Maps only one faction farms (their guards and towns are the other's trouble); any other is for both.
GF.MAP_SIDE = { [1429] = "A", [1426] = "A", [1438] = "A", [1436] = "A", [1439] = "A", [1432] = "A", [1433] = "A",
  [1411] = "H", [1412] = "H", [1420] = "H", [1413] = "H", [1421] = "H" }
function GF.mapOK(map)
  local side = GF.MAP_SIDE[map]
  return not side or side == myFaction()
end
function GF.factionOK(f) return f.faction == "AH" or f.faction == myFaction() end
-- A farm's zones as your faction farms them ("Durotar, Mulgore or Tirisfal Glades" for a Horde miner).
function GF.zoneText(f)
  return type(f.sides) == "table" and f.sides[myFaction()] or f.zone
end
local function myLevel() return tonumber((try(UnitLevel, "player"))) or 1 end

-- Copper a kill beside the listed drops: the coin the mobs carry and what a vendor pays for the rest
-- of their loot (greys, food, green gear), both averages from their loot tables (GoldFarmData.lua).
function GF.coinPerKill(f)
  if f.kind ~= "mobs" then return 0 end
  return (tonumber(f.coin) or 0) + (tonumber(f.loot) or 0)
end

-- The Skinning skill a mob of level L needs: Classic's rule (level x 10 - 100 up to 20, then x 5).
function GF.skinSkill(L)
  L = tonumber(L) or 1
  if L <= 10 then return 1 end
  if L <= 20 then return (L - 10) * 10 end
  return L * 5
end
-- The share of a farm's mobs you can skin at a skill (1 = all of them), and the highest level of them.
function GF.skinShare(f, rank)
  local lo, hi = tonumber(f.lo) or 1, tonumber(f.hi) or 60
  local top
  for L = lo, hi do if rank and rank >= GF.skinSkill(L) then top = L end end
  return top and (top - lo + 1) / (hi - lo + 1) or 0, top
end

-- The item's ID: the data's (checked against the game's database), else the name in your scans.
function GF.idOf(name, hint)
  if hint then return hint end
  local a = A()
  return a and a.idFor and a.idFor(name) or nil
end

-- What one unit fetches: copper, how ("ah"/"vendor"), or nil without a price.
function GF.each(name, hint)
  local id = GF.idOf(name, hint)
  if not id then return nil, nil, nil end
  local NW = ns.auctionWorth
  local v, how
  if NW and NW.each then
    -- greys and gear bound to you only go to a vendor, whatever somebody once asked for one
    local quality = tonumber((select(3, ns.itemInfo(id))))
    local bind = tonumber((select(14, ns.itemInfo(id))))
    v, how = NW.each(id, quality == 0 or bind == 1)
  end
  if not v or v <= 0 then return nil, nil, id end
  return v, how, id
end

-- Your skill in a profession: rank, or nil when not learned; the second value is true when the
-- game didn't say (a closed heading in the skill list, or no skill API): unknown, not missing.
local function skillFor(prof)
  if type(ns.profSkill) ~= "function" then return nil, true end
  local rank, _, hidden, unavailable = ns.profSkill(prof)
  rank = tonumber(rank)
  if rank then return rank end
  return nil, (hidden or unavailable) and true or false
end
GF.skillFor = skillFor

-- How many an hour as text: "38", or "0.4" for a drop that doesn't come every hour.
function GF.unitText(n)
  n = tonumber(n) or 0
  if n > 0 and n < 0.95 then return string.format("%.1f", math.max(0.1, n)) end
  return tostring(math.floor(n + 0.5))
end

-- The gold an hour of one farm: { perHour, drops = { { name, id, per, units, each, how, total, needs } }
-- (`per` = from one kill or node, with what a higher skill adds (the data's `up`); `needs` = the skill
-- a node takes that you don't have yet: not counted), coin (coin and vendor loot), carries (the mobs
-- carry coin), skin = { items = { { name, id, units, each, how, total } }, total, have, skill, rank, share, top, full } (you skin `share` of the mobs, up to level `top`; `full` = the skill for all),
-- missing = { names }, needs = "Needs Mining 125" or nil }
function GF.rate(f)
  local out = { drops = {}, missing = {}, perHour = 0 }
  local kills = tonumber(f.kills) or 90
  local prank, punknown
  if f.prof then prank, punknown = skillFor(f.prof) end
  for _, d in ipairs(f.drops or {}) do
    local per = tonumber(d[2]) or 0
    if d.up and not (prank and prank < d.up[1]) then per = d.up[2] end
    local units = kills * per
    local each, how, id = GF.each(d[1], d[3])
    local row = { name = d[1], id = id, per = per, units = units, each = each, how = how }
    if d[4] and prank and prank < d[4] then row.needs = d[4]
    elseif each then row.total = math.floor(units * each + 0.5); out.perHour = out.perHour + row.total
    else out.missing[#out.missing + 1] = d[1] end
    out.drops[#out.drops + 1] = row
  end
  out.coin, out.carries = GF.coinPerKill(f) * kills, f.coin ~= nil
  out.perHour = out.perHour + out.coin
  if f.skins then
    local need = GF.skinSkill(f.lo)
    local rank = skillFor("SKINNING")
    local share, top = GF.skinShare(f, rank)
    local have = share > 0
    out.skin = { items = {}, have = have, skill = need, rank = rank, share = share, top = top, full = GF.skinSkill(f.hi) }
    for _, s in ipairs(f.skins) do
      local each, how, id = GF.each(s[1], s[3])
      local units = kills * (tonumber(s[2]) or 0) * (have and share or 1)
      local total = each and math.floor(units * each + 0.5) or nil
      out.skin.items[#out.skin.items + 1] = { name = s[1], id = id, units = units, each = each, how = how, total = total }
      if total then out.skin.total = (out.skin.total or 0) + total end
    end
    if have and out.skin.total then out.perHour = out.perHour + out.skin.total end
  end
  if f.prof then
    local P = ns.P and ns.P[f.prof]
    local pname = P and P.name or f.prof
    local rank = prank
    if not rank then
      if not punknown then out.needs = "Needs " .. pname end
    elseif rank < (tonumber(f.skill) or 1) then out.needs = "Needs " .. pname .. " " .. f.skill .. " (you have " .. rank .. ")" end
  end
  local priced = #f.drops - #out.missing
  out.priced = priced
  out.unpriced = #out.missing
  return out
end

-- Does a farm suit level L? true, or false with why ("low", "high"). A gathering loop your skill
-- already covers never outlevels you: ore and herbs sell the same at 60.
function GF.fits(f, L)
  L = L or myLevel()
  if L < (tonumber(f.lo) or 1) - GF.LEVEL_BELOW then return false, "low" end
  if L > (tonumber(f.hi) or 60) + GF.LEVEL_ABOVE then
    local rank = f.prof and skillFor(f.prof)
    if not (rank and rank >= (tonumber(f.skill) or 1)) then return false, "high" end
  end
  return true
end

-- The highest mob level that gives a level L character no XP (the client's own table).
function GF.greyLevel(L)
  if L <= 5 then return 0 end
  if L < 40 then return L - 5 - math.floor(L / 10) end
  if L < 60 then return L - 1 - math.floor(L / 5) end
  return L - 9
end

-- How a farm sits against level L: text, colour key ("good"/"easy"/"hard"/"grey"/"gather").
function GF.fitText(f, L)
  L = L or myLevel()
  if f.kind ~= "mobs" then
    local P = ns.P and f.prof and ns.P[f.prof]
    return (P and P.name or "Gathering") .. " " .. (tonumber(f.skill) or 1) .. "+", "gather"
  end
  local lo, hi = tonumber(f.lo) or 1, tonumber(f.hi) or 60
  if L < lo - GF.LEVEL_BELOW then return "Mobs " .. (lo - L) .. " levels above you", "hard" end
  if L < lo then return "Mobs a level above you", "hard" end
  if L <= hi + 2 then return "Right for your level", "good" end
  if hi > GF.greyLevel(L) then return "Easy: mobs " .. (L - hi) .. " levels under you", "easy" end
  return "Grey to you: no XP, but the loot is the same", "grey"
end

-- Where the gold an hour comes from: { { label, copper, key } } (drops, coin, skin), biggest first.
function GF.sources(r)
  local out, drops = {}, 0
  for _, d in ipairs(r.drops) do drops = drops + (d.total or 0) end
  if drops > 0 then out[#out + 1] = { "Drops", drops, "drops" } end
  if (r.coin or 0) > 0 then out[#out + 1] = { r.carries and "Coin and loot" or "Vendor loot", r.coin, "coin" } end
  if r.skin and r.skin.have and (r.skin.total or 0) > 0 then out[#out + 1] = { "Skins", r.skin.total, "skin" } end
  table.sort(out, function(a, b) return a[2] > b[2] end)
  return out
end

-- The age in seconds of the oldest price a farm's figure uses, or nil when none is priced.
function GF.priceAge(r)
  local a = A()
  if not a or not a.price then return nil end
  local now, oldest = tonumber((try(time))) or 0, nil
  local function look(id)
    if not id then return end
    local p = a.price(id)
    local at = p and tonumber(p.at)
    if at and at > 0 then oldest = math.max(oldest or 0, now - at) end
  end
  for _, d in ipairs(r.drops) do if d.total then look(d.id) end end
  if r.skin and r.skin.have then for _, s in ipairs(r.skin.items) do if s.total then look(s.id) end end end
  return oldest
end

----------------------------------------------------------------------------
-- Farm runs: time a farm yourself. While a run goes, everything that lands in your bags counts once
-- as it arrives (the farm's drops and any other loot, at the same prices as the estimate) and so does
-- the coin you loot, less repairs. So selling greys, mailing drops or banking them on the way changes
-- nothing, and money that isn't the farm's never counts: nothing is read as loot while a mailbox,
-- auction house, bank, trade, trainer, vendor, flight map, crafting or quest hand-in window is open.
-- A run started away from the farm waits until you get there. Only time online counts (a 1 s tick), a
-- walk back from a graveyard included. Runs of 2 minutes or more are kept per farm in
-- LevelingCodexDB.farmLog (runs, time, value, best, last); the run in progress in the character's
-- saved variables, so a /reload carries on.
----------------------------------------------------------------------------
GF.MIN_RUN = 120
GF.RECENT = 5        -- runs kept per farm for YOUR RUNS
GF.AWAY_STOP = 1800  -- a run left outside the farm's zone this long stops itself
GF.AWAY_GRACE = 300  -- time away under this still counts (a trip to a vendor)
GF.SETTLE = 2        -- seconds after a window closes: its last money and items arrive late
GF.LOAD = 5          -- seconds after a loading screen: the bags may read empty first
local function charDB() return ns.charDB() end
local function itemsOf(f)
  local out, seen = {}, {}
  local function add(d)
    local id = GF.idOf(d[1], d[3])
    if id and not seen[id] then -- a Turtle Scale is both looted and skinned
      seen[id] = true
      out[#out + 1] = { id = id, name = d[1] }
    end
  end
  for _, d in ipairs(f.drops or {}) do add(d) end
  for _, s in ipairs(f.skins or {}) do add(s) end
  return out
end
local function count(id) return tonumber((ns.itemCount and ns.itemCount(id))) or 0 end
local function money() return tonumber((try(GetMoney))) or 0 end
local function clock() return tonumber((try(GetTime))) or 0 end

-- What you carry and wear: { [id] = count } (worn gear too, so putting an item on or off is no loot),
-- or only the farm's own items when the client has no bag calls.
local function held(f)
  local out = {}
  local C = type(C_Container) == "table" and C_Container
  if C and type(C.GetContainerNumSlots) == "function" and type(C.GetContainerItemInfo) == "function" then
    for _, bag in ipairs(ns.bagIDs()) do
      for slot = 1, tonumber((try(C.GetContainerNumSlots, bag))) or 0 do
        local info = try(C.GetContainerItemInfo, bag, slot)
        local id = type(info) == "table" and tonumber(info.itemID)
        if id then out[id] = (out[id] or 0) + (tonumber(info.stackCount) or 1) end
      end
    end
    for slot = 1, 23 do
      local link = try(GetInventoryItemLink, "player", slot)
      local id = type(link) == "string" and tonumber(link:match("item:(%d+)"))
      if id then out[id] = (out[id] or 0) + 1 end
    end
  else
    for _, it in ipairs(itemsOf(f)) do out[it.id] = count(it.id) end
  end
  return out
end

-- The farm's zone names, lower case without a leading "the": "Arathi Highlands, Hillsbrad or the
-- Wetlands" -> { "arathi highlands", "hillsbrad", "wetlands" }.
local function zoneParts(f)
  local out = {}
  local text = (f.zone or ""):lower():gsub(" or ", ",")
  for part in text:gmatch("[^,]+") do
    part = part:gsub("^%s+", ""):gsub("%s+$", ""):gsub("^the ", "")
    if part ~= "" then out[#out + 1] = part end
  end
  return out
end

-- The maps a farm's spawn spots are on (GoldFarmSpots.lua): { [uiMap] = true }.
local mapsOf = {}
local function farmMaps(f)
  local out = mapsOf[f.key]
  if not out then
    out = {}
    for _, s in ipairs(ns.GOLD_FARM_SPOTS and ns.GOLD_FARM_SPOTS[f.key] or {}) do out[s[1]] = true end
    mapsOf[f.key] = out
  end
  return out
end

-- true = you're in one of the farm's zones, false = elsewhere, nil = the game didn't say. By map (a
-- cave's or camp's own map counts as its zone's), so it works in every client language; by the zone's
-- English name too, for a corner of a zone the game reports as its neighbour's map.
function GF.inZone(f)
  local maps = farmMaps(f)
  local q = ns.quests
  local map = q and q.position and q.position()
  local known = map ~= nil
  for _ = 1, 4 do
    if not map then break end
    if maps[map] then return true end
    local info = type(C_Map) == "table" and try(C_Map.GetMapInfo, map)
    map = type(info) == "table" and tonumber(info.mapType) and info.mapType > 3 and info.parentMapID or nil
  end
  local here = try(GetRealZoneText) or try(GetZoneText)
  if type(here) ~= "string" or here == "" then
    if known then return false end
    return nil
  end
  here = here:lower():gsub("^the ", "")
  for _, part in ipairs(zoneParts(f)) do
    if here:find(part, 1, true) or part:find(here, 1, true) then return true end
  end
  return false
end

function GF.run()
  local r = charDB().farmRun
  if type(r) ~= "table" or not r.key then return nil end
  local f = GF.find(r.key)
  if not f then return nil end
  if type(r.gained) ~= "table" then
    -- a run an older version started: what it had gained so far, by its own bag counts and money
    r.gained = {}
    for _, it in ipairs(itemsOf(f)) do
      local n = count(it.id) - (tonumber(r.bags and r.bags[it.id]) or 0)
      if n > 0 then r.gained[it.id] = n end
    end
    r.coin = money() - (tonumber(r.money) or money())
    r.bags, r.money = nil, nil
  end
  return r
end

-- Windows whose money and items aren't loot: open[kind] = true while one shows; `settle` = the time
-- until which what arrives still belongs to one that closed.
local open, settle, lootUntil, repairCost = {}, 0, 0, nil
local base, dirty -- { bags, money } as last read

local function blocked()
  local t = clock()
  if t < (open.loadUntil or 0) then return true end
  if t <= lootUntil then return false end -- a corpse, node or catch being looted is always loot
  return t < settle or next(open.windows or {}) ~= nil
end

-- Reads the bags and the money and files what's new since the last read under the run.
local function observe()
  dirty = false
  local r = GF.run()
  if not r then base = nil; return end
  local bags, m = held(GF.find(r.key)), money()
  local old = base
  base = { bags = bags, money = m }
  if not old or r.waiting or blocked() or (tonumber(r.away) or 0) >= GF.AWAY_GRACE then return end
  -- what comes in away from the farm is kept apart: it goes again if you stay away
  local out = (tonumber(r.away) or 0) > 0 and (type(r.out) == "table" and r.out or { coin = 0, gained = {} }) or nil
  r.out = out
  if clock() <= lootUntil then
    -- a clam or a box opened from the bags: it became what was in it
    for id, n in pairs(old.bags) do
      local d = n - (bags[id] or 0)
      if d > 0 and r.gained[id] then
        r.gained[id] = math.max(0, (tonumber(r.gained[id]) or 0) - d)
        if out and out.gained[id] then out.gained[id] = math.max(0, out.gained[id] - d) end
      end
    end
  end
  for id, n in pairs(bags) do
    local d = n - (old.bags[id] or 0)
    if d > 0 then
      r.gained[id] = (tonumber(r.gained[id]) or 0) + d
      if out then out.gained[id] = (tonumber(out.gained[id]) or 0) + d end
    end
  end
  if m > old.money then
    r.coin = (tonumber(r.coin) or 0) + m - old.money
    if out then out.coin = (tonumber(out.coin) or 0) + m - old.money end
  end
end

-- Away past the grace: that time isn't counted, so neither is what came in during it.
local function dropAway(r)
  local out = r.out
  r.out = nil
  if type(out) ~= "table" then return end
  for id, n in pairs(out.gained or {}) do r.gained[id] = math.max(0, (tonumber(r.gained[id]) or 0) - (tonumber(n) or 0)) end
  r.coin = (tonumber(r.coin) or 0) - (tonumber(out.coin) or 0)
end
local silent = false -- the client lacks the money or bag event: every flush reads
local function flush() if dirty or silent then observe() end end

local WINDOWS = {
  MAIL_SHOW = "mail", MAIL_CLOSED = "-mail", AUCTION_HOUSE_SHOW = "auction", AUCTION_HOUSE_CLOSED = "-auction",
  BANKFRAME_OPENED = "bank", BANKFRAME_CLOSED = "-bank", GUILDBANKFRAME_OPENED = "guildbank", GUILDBANKFRAME_CLOSED = "-guildbank",
  TRADE_SHOW = "trade", TRADE_CLOSED = "-trade", TRAINER_SHOW = "trainer", TRAINER_CLOSED = "-trainer",
  TAXIMAP_OPENED = "taxi", TAXIMAP_CLOSED = "-taxi", MERCHANT_SHOW = "merchant", MERCHANT_CLOSED = "-merchant",
  TRADE_SKILL_SHOW = "craft", TRADE_SKILL_CLOSE = "-craft", QUEST_COMPLETE = "quest", QUEST_FINISHED = "-quest",
}

function GF.onEvent(event)
  open.windows = open.windows or {}
  local kind = WINDOWS[event]
  if event == "PLAYER_ENTERING_WORLD" then
    open.windows, open.loadUntil, base, lootUntil = {}, clock() + GF.LOAD, nil, 0
  elseif event == "PLAYER_REGEN_DISABLED" then
    -- walking off can close a window without its event; a fight says none of them is open
    if next(open.windows) then
      if dirty or not base then observe() end
      local craft = open.windows.craft
      open.windows = { craft = craft }
    end
  elseif event == "LOOT_OPENED" then
    if GF.run() then flush() end -- what came before, under the rules of that moment
    lootUntil = math.huge
  elseif event == "LOOT_CLOSED" then
    lootUntil = clock() + 1
  elseif event == "QUEST_TURNED_IN" then
    settle = math.max(settle, clock() + GF.SETTLE)
  elseif kind and kind:sub(1, 1) ~= "-" then
    if GF.run() then flush() end
    lootUntil = 0 -- a corpse the game never said was closed is, once you talk to somebody
    open.windows[kind] = true
    if kind == "merchant" then repairCost = tonumber((try(GetRepairAllCost))) end
  elseif kind then
    if open.windows[kind:sub(2)] then settle = math.max(settle, clock() + GF.SETTLE) end
    open.windows[kind:sub(2)] = nil
    if kind == "-merchant" then repairCost = nil end
  elseif GF.run() then -- PLAYER_MONEY, BAG_UPDATE_DELAYED
    if open.windows.merchant and repairCost then
      local cost = tonumber((try(GetRepairAllCost))) or repairCost
      local r = GF.run()
      if cost < repairCost and base and money() < base.money and not r.waiting then
        r.coin = (tonumber(r.coin) or 0) - math.min(repairCost - cost, base.money - money())
        repairCost = cost
      end
    end
    dirty = true
    if blocked() then observe() end
  end
end

local function startWatch()
  local frame = CreateFrame("Frame")
  if ns.perfWatch then ns.perfWatch(frame, "AuctionFarms.lua") end
  frame:SetScript("OnEvent", function(_, event) GF.onEvent(event) end)
  for event in pairs(WINDOWS) do pcall(frame.RegisterEvent, frame, event) end
  for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_DISABLED", "LOOT_OPENED", "LOOT_CLOSED", "QUEST_TURNED_IN",
    "PLAYER_MONEY", "BAG_UPDATE_DELAYED" }) do
    local ok = pcall(frame.RegisterEvent, frame, event)
    if not ok and (event == "PLAYER_MONEY" or event == "BAG_UPDATE_DELAYED") then silent = true end
  end
end

-- The live figures of the run: { farm, seconds, waiting, items = { { name, id, n, each, total } },
-- itemValue, other (the other loot's worth), coin (looted, less repairs), value, perHour (after a minute) }
function GF.runFigures()
  local r = GF.run()
  if not r then return nil end
  flush()
  local f = GF.find(r.key)
  local away = tonumber(r.away) or 0
  local secs = tonumber(r.secs) or 0
  local lost = (tonumber(r.lost) or 0) + (away >= GF.AWAY_GRACE and away or 0)
  secs = math.max(0, secs - lost)
  local out = { farm = f, key = r.key, seconds = secs, away = away, lost = lost, waiting = r.waiting, items = {}, itemValue = 0, other = 0 }
  local own = {}
  for _, it in ipairs(itemsOf(f)) do
    own[it.id] = true
    local n = tonumber(r.gained[it.id]) or 0
    local each = n > 0 and GF.each(it.name, it.id) or nil
    local total = each and math.floor(n * each + 0.5) or 0
    out.items[#out.items + 1] = { name = it.name, id = it.id, n = n, each = each, total = total }
    out.itemValue = out.itemValue + total
  end
  for id, n in pairs(r.gained) do
    if not own[id] then out.other = out.other + math.floor((tonumber(n) or 0) * (GF.each(nil, id) or 0) + 0.5) end
  end
  out.coin = tonumber(r.coin) or 0
  out.value = out.itemValue + out.other + out.coin
  if out.seconds >= 60 then out.perHour = math.floor(out.value * 3600 / out.seconds + 0.5) end
  return out
end

function GF.startRun(key)
  local f = GF.find(key)
  if not f then return false end
  if GF.run() then GF.stopRun() end
  local waiting = GF.inZone(f) == false or nil
  charDB().farmRun = { key = key, at = tonumber((try(time))) or 0, secs = 0, coin = 0, gained = {}, waiting = waiting }
  base = nil
  observe()
  ns.sayAs("auction", waiting
    and ("The run at " .. f.name .. " starts by itself when you reach " .. GF.zoneText(f) .. ".")
    or ("Timing a run at " .. f.name .. ". Farm as usual; Stop run in Auction Codex > Farms (or /codex farm stop) gives your real gold an hour."))
  return true
end

-- Ends the run: kept in the farm's record when it ran 2 minutes or more. Returns the figures.
function GF.stopRun(why)
  local fig = GF.runFigures()
  charDB().farmRun = nil
  base = nil
  GF.dropRows()
  if not fig then return nil end
  why = why and (why .. " ") or ""
  if fig.waiting then
    ns.sayAs("auction", why .. "Run dropped: it hadn't started, since you weren't at " .. fig.farm.name .. " yet.")
  elseif fig.seconds >= GF.MIN_RUN then
    local db = ns.db()
    db.farmLog = type(db.farmLog) == "table" and db.farmLog or {}
    local rec = type(db.farmLog[fig.key]) == "table" and db.farmLog[fig.key] or {}
    rec.runs = (tonumber(rec.runs) or 0) + 1
    rec.seconds = (tonumber(rec.seconds) or 0) + fig.seconds
    rec.value = (tonumber(rec.value) or 0) + fig.value
    local ph = math.floor(fig.value * 3600 / fig.seconds + 0.5)
    rec.best = math.max(tonumber(rec.best) or ph, ph)
    rec.last = { at = tonumber((try(time))) or 0, seconds = fig.seconds, value = fig.value, perHour = ph }
    local recent = type(rec.recent) == "table" and rec.recent or {}
    table.insert(recent, 1, rec.last)
    while #recent > GF.RECENT do table.remove(recent) end
    rec.recent = recent
    db.farmLog[fig.key] = rec
    ns.sayAs("auction", why .. fig.farm.name .. ": " .. ns.money(math.max(0, fig.value)) .. " in " .. math.floor(fig.seconds / 60 + 0.5)
      .. " min, about " .. ns.money(math.max(0, ph)) .. " an hour.")
  else
    ns.sayAs("auction", why .. "Run stopped. Runs under " .. (GF.MIN_RUN / 60) .. " minutes aren't kept.")
  end
  return fig
end

-- Your record at a farm: { runs, seconds, value, best, last, perHour } or nil.
function GF.record(key)
  local db = ns.db()
  local rec = type(db.farmLog) == "table" and db.farmLog[key]
  if type(rec) ~= "table" or not tonumber(rec.seconds) or rec.seconds <= 0 then return nil end
  rec.perHour = math.floor((tonumber(rec.value) or 0) * 3600 / rec.seconds + 0.5)
  return rec
end

-- Your runs at a farm, newest first: { { at, seconds, value, perHour } } (the last run alone for a
-- record kept before the list existed).
function GF.recent(key)
  local rec = GF.record(key)
  if not rec then return {} end
  if type(rec.recent) == "table" and #rec.recent > 0 then return rec.recent end
  return type(rec.last) == "table" and { rec.last } or {}
end

-- Forgets your runs at one farm.
function GF.forget(key)
  local db = ns.db()
  if type(db.farmLog) == "table" and db.farmLog[key] then
    db.farmLog[key] = nil
    GF.dropRows()
    local f = GF.find(key)
    ns.sayAs("auction", "Forgot your runs at " .. (f and f.name or key) .. ".")
    return true
  end
  return false
end

-- The best of your own records: key, record (by gold an hour).
function GF.bestRecord()
  local db = ns.db()
  local bk, br
  for key in pairs(type(db.farmLog) == "table" and db.farmLog or {}) do
    local rec = GF.find(key) and GF.record(key)
    if rec and (not br or rec.perHour > br.perHour) then bk, br = key, rec end
  end
  return bk, br
end

-- Every second: the time since the last tick (at most 5 s: a loading screen isn't farming).
local lastTick, lastDraw = nil, 0
local function drawRun(now)
  lastDraw = now
  local P = ns.auctionPanel
  if P and P.shown and P.shown() and P.page() == "farms" then P.refresh() end
  if ns.refreshTab then
    ns.refreshTab("gold")
    if GF.boardOpen then ns.refreshTab("quests") end
  end
end
function GF.tick()
  local now = clock()
  local step = math.max(0, math.min(5, now - (lastTick or now - 1)))
  lastTick = now
  local r = GF.run()
  if not r then return end
  if not base then
    if now >= (open.loadUntil or 0) then observe() end
  else
    flush()
  end
  local f = GF.find(r.key)
  local inside = GF.inZone(f)
  -- (a flight over the farm's zone isn't there yet)
  if r.waiting and inside ~= false and not try(UnitOnTaxi, "player") then
    r.waiting, r.away = nil, 0
    observe()
    ns.sayAs("auction", "You're at the farm: timing " .. f.name .. " from now.")
    drawRun(now)
    return
  end
  if not r.waiting then r.secs = (tonumber(r.secs) or 0) + step end
  if inside == false then
    local before = tonumber(r.away) or 0
    r.away = before + step
    if before < GF.AWAY_GRACE and r.away >= GF.AWAY_GRACE and not r.waiting then dropAway(r) end
    if r.away >= GF.AWAY_STOP then
      GF.stopRun(r.waiting and (math.floor(GF.AWAY_STOP / 60) .. " minutes have passed.")
        or "You left the farm " .. math.floor(GF.AWAY_STOP / 60) .. " minutes ago, so the run stopped itself (time away not counted).")
      drawRun(now)
      return
    end
  elseif inside then
    local away = tonumber(r.away) or 0
    if away >= GF.AWAY_GRACE then r.lost = (tonumber(r.lost) or 0) + away end
    r.away, r.out = 0, nil
  end
  if now - lastDraw >= 5 then drawRun(now) end
end

function GF.slash(rest)
  rest = (rest or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
  if rest == "way" or rest:find("^way ") then
    if GF.wayslash then GF.wayslash(rest:sub(4)) end
    return
  end
  if rest == "stop" then
    if not GF.stopRun() then ns.sayAs("auction", "No farm run is being timed.") end
    return
  end
  local fig = GF.runFigures()
  if fig and fig.waiting then
    ns.sayAs("auction", "The run at " .. fig.farm.name .. " starts when you reach " .. GF.zoneText(fig.farm) .. ". /codex farm stop drops it.")
  elseif fig then
    ns.sayAs("auction", "Timing " .. fig.farm.name .. ": " .. math.floor(fig.seconds / 60) .. " min, " .. ns.money(math.max(0, fig.value))
      .. (fig.perHour and (", about " .. ns.money(math.max(0, fig.perHour)) .. " an hour") or "") .. ". /codex farm stop ends it.")
  else
    ns.sayAs("auction", "No farm run is being timed: pick a farm in Auction Codex > Farms and press Start run.")
  end
end

-- The farms for a choice, best gold an hour first: rows { f, r, fits, why }, info { shown, unpriced,
-- best, mine }. opts = { scope = "level"/"all", kind = "all"/"mobs"/"gather" }.
local cache = { key = nil, at = 0 }
function GF.dropRows() cache.key = nil end
function GF.rows(opts)
  opts = opts or {}
  local scope, kind, sort = opts.scope or "level", opts.kind or "all", opts.sort or "gold"
  local L, fac = myLevel(), myFaction()
  local a = A()
  local key = scope .. "/" .. kind .. "/" .. sort .. "/" .. L .. "/" .. fac .. "/" .. tostring(a and a.version or 0)
  local t = GetTime and GetTime() or 0
  if cache.key == key and t - cache.at < 5 then return cache.rows, cache.info end
  local rows, info = {}, { shown = 0, unpriced = 0, level = L }
  for _, f in ipairs(ns.GOLD_FARMS or {}) do
    local facOK = GF.factionOK(f)
    local kindOK = kind == "all" or (kind == "mobs" and f.kind == "mobs") or (kind == "gather" and f.kind ~= "mobs")
    local fits, why = GF.fits(f, L)
    if facOK and kindOK and (scope == "all" or fits) then
      local r = GF.rate(f)
      -- at your level a gathering loop counts only with the profession (others go last, dimmed)
      rows[#rows + 1] = { f = f, r = r, fits = fits, why = why, key = f.key }
      if r.unpriced > 0 then info.unpriced = info.unpriced + 1 end
    end
  end
  table.sort(rows, function(x, y)
    local xa, ya = (x.r.needs == nil) and x.fits, (y.r.needs == nil) and y.fits
    if xa ~= ya then return xa end
    if sort == "level" then
      local dx = math.abs(L - ((tonumber(x.f.lo) or 1) + (tonumber(x.f.hi) or 1)) / 2)
      local dy = math.abs(L - ((tonumber(y.f.lo) or 1) + (tonumber(y.f.hi) or 1)) / 2)
      if dx ~= dy then return dx < dy end
    elseif sort == "mine" then
      local rx, ry = GF.record(x.f.key), GF.record(y.f.key)
      if (rx ~= nil) ~= (ry ~= nil) then return rx ~= nil end
      if rx and ry and rx.perHour ~= ry.perHour then return rx.perHour > ry.perHour end
    end
    if x.r.perHour ~= y.r.perHour then return x.r.perHour > y.r.perHour end
    return x.f.key < y.f.key
  end)
  info.shown = #rows
  for _, row in ipairs(rows) do
    if not row.r.needs and row.fits then info.best = info.best or row end
    if not row.r.needs and row.fits and row.f.kind == "mobs" then info.bestMobs = info.bestMobs or row end
    if not row.r.needs and row.fits and row.f.kind ~= "mobs" then info.bestGather = info.bestGather or row end
  end
  cache.key, cache.at, cache.rows, cache.info = key, t, rows, info
  return rows, info
end
function GF.find(key)
  for _, f in ipairs(ns.GOLD_FARMS or {}) do if f.key == key then return f end end
end

-- Your own figures there (Stats.lua): { zone, seconds, loot, perHour } from the zones a farm names,
-- or nil (perHour only after 10 minutes counted). Read by map, so any client language finds them;
-- by name for a zone the record filed under another map.
function GF.yours(f)
  local S = ns.stats
  if not S or not S.data or not S.zoneNamed or type(f.zone) ~= "string" then return end
  local best
  local function look(z)
    if type(z) ~= "table" then return end
    local secs = math.max(0, (tonumber(z.seconds) or 0) - (tonumber(z.lootFrom) or 0))
    local loot = tonumber(z.loot) or 0
    local e = { zone = z.name, seconds = secs, loot = loot, total = tonumber(z.seconds) or 0 }
    if secs >= 600 then e.perHour = math.floor(loot * 3600 / secs + 0.5) end
    if not best or e.seconds > best.seconds then best = e end
  end
  local session, saved = S.data()
  local zones = (saved or session or {}).zones
  for map in pairs(farmMaps(f)) do look(type(zones) == "table" and zones[map]) end
  if not best then for _, part in ipairs(zoneParts(f)) do look(S.zoneNamed(part) or S.zoneNamed("the " .. part)) end end
  return best
end

-- "Killing farms start at level 12": the first level one of your faction's suits.
function GF.startText()
  local first = 60
  for _, f in ipairs(ns.GOLD_FARMS or {}) do
    if f.kind == "mobs" and GF.factionOK(f) then first = math.min(first, (tonumber(f.lo) or 60) - GF.LEVEL_BELOW) end
  end
  return "killing farms start at level " .. first
end

-- Names to search for fresh prices: the items of the farm you're looking at (`key`), those of the
-- farms at the top, then any without a price.
-- In the client's language (the auction house only finds those), else the data's English name.
function GF.searchList(rows, n, key)
  local out, seen = {}, {}
  local a = A()
  local function named(name, id) return id and a and a.nameOf and a.nameOf(id) or name end
  local function add(name) if name and not seen[name] and #out < (n or 15) then seen[name] = true; out[#out + 1] = name end end
  local function farm(row)
    for _, d in ipairs(row.f.drops or {}) do add(named(d[1], d[3])) end
    for _, s in ipairs(row.f.skins or {}) do add(named(s[1], s[3])) end
  end
  for _, row in ipairs(rows or {}) do if row.key == key then farm(row) end end
  for i, row in ipairs(rows or {}) do
    if i > 6 then break end
    farm(row)
  end
  for _, row in ipairs(rows or {}) do
    for _, d in ipairs(row.r.drops) do if not d.each then add(named(d.name, d.id)) end end
  end
  return out
end

-- The Gold tab's card: the three best farms for your level.
function GF.renderGoldSection(y)
  local U, C = ns.ui, ns.C
  local W = U.W
  local top = y
  y = y + 10
  local K = ns.art and ns.art.book and ns.art.book.kit
  local title = "GOLD FARMS FOR LEVEL " .. myLevel()
  if K then K.label(U, title, 14, y, W - 28) else U.T(title, 14, y, W - 28, "label", C.gold) end
  y = y + 20
  local fig = GF.runFigures()
  if fig then
    U.T(fig.waiting and ("Your run at " .. fig.farm.name .. " starts when you get there.")
      or "Timing " .. fig.farm.name .. ": " .. math.floor(fig.seconds / 60) .. " min, " .. ns.money(math.max(0, fig.value))
      .. (fig.perHour and (", about " .. ns.money(math.max(0, fig.perHour)) .. " an hour") or ""), 14, y, W - 28, "body", C.gold)
    y = y + 18
  end
  local rows = GF.rows({ scope = "level", kind = "all" })
  local shown = 0
  for _, row in ipairs(rows) do
    if shown >= 3 then break end
    if not row.r.needs then
      shown = shown + 1
      local f, r = row.f, row.r
      -- (each farm on a line of its own under the last)
      if shown > 1 and ns.art.kit() then U.rect(14, y - 1, W - 28, 1, C.edgeSoft, "border"); y = y + 6 end
      U.T(f.name, 14, y, W - 28 - 170, "body", C.light)
      local rec = GF.record(f.key)
      U.T((r.perHour > 0 and ("about " .. ns.money(r.perHour) .. " an hour") or "no prices yet"), W - 14 - 160, y, 160, "small",
        C.gold, "RIGHT")
      y = y + 16
      local items = {}
      for _, d in ipairs(r.drops) do items[#items + 1] = d.name end
      y = y + U.T(GF.zoneText(f) .. ", levels " .. f.lo .. "-" .. f.hi .. ". " .. f.where .. ". " .. table.concat(items, ", ") .. "."
        .. (rec and (" Your runs: " .. ns.money(math.max(0, rec.perHour)) .. " an hour.") or ""), 14, y, W - 28, "small", C.dim) + 6
    end
  end
  if shown == 0 then
    y = y + U.T("No farm on the list suits your level yet: " .. GF.startText() .. ", gathering loops sooner with the profession.", 14, y, W - 28, "small", C.dim) + 6
  end
  y = y + U.T("Prices come from your auction scans. The auction house's Farms tab lists every farm with its drops, what each is worth and how your own time there compares.",
    14, y, W - 28, "small", C.dim) + 14
  U.box(0, top, W, y - top, C.panel, C.edge)
  return y + 12
end

function ns.startAuctionFarms()
  if ns.gold and ns.gold.addSection and not GF.added then
    GF.added = true
    ns.gold.addSection(5, GF.renderGoldSection)
  end
  if not GF.ticking and ns.every then
    GF.ticking = true
    startWatch()
    ns.every(1, GF.tick)
    if GF.restoreWay then
      ns.after(1, GF.restoreWay)
      local out = CreateFrame("Frame")
      if ns.perfWatch then ns.perfWatch(out, "AuctionFarms.lua") end
      pcall(out.RegisterEvent, out, "PLAYER_LOGOUT") -- a /reload too
      out:SetScript("OnEvent", function()
        local way = ns.charDB().farmWay
        if type(way) == "table" then way.at = time() end
      end)
    end
  end
end

function ns.auctionFarmsDebugLines()
  local rows, info = GF.rows({ scope = "level", kind = "all" })
  local b = info.best
  local fig = GF.runFigures()
  return { "gold farms: " .. #(ns.GOLD_FARMS or {}) .. " in the data, " .. info.shown .. " for level " .. info.level
    .. (b and (", best " .. b.f.key .. " " .. ns.money(b.r.perHour) .. "/h") or "") .. ", " .. info.unpriced .. " with unpriced items"
    .. (fig and (", timing " .. fig.key .. " " .. math.floor(fig.seconds) .. " s, " .. fig.value .. "c") or "") }
end
