-- AuctionFarms.lua: Gold farms for your level (the Auction Codex's Farms tab and a card on the Gold
-- tab). Read-only. GoldFarmData.lua lists Forever farms (mobs, ore, herbs, fish) with mob levels,
-- drops per kill and kills (or nodes) an hour; this prices every drop from your own scans and gives
-- gold an hour: the drops as the Net worth figures them (the usual price, never more than the lowest
-- listing, after the 5% cut, or what a vendor pays when that's more), plus coin and grey items
-- estimated by mob level, plus a hide a kill with Skinning. Stats.lua's zone record (coin looted and
-- the time spent there) is shown beside it as a check on the estimate.
local _, ns = ...
local GF = {}
ns.auctionFarms = GF

local function A() return ns.auction end
local function try(f, ...) if type(f) ~= "function" then return end; local ok, a, b, c = pcall(f, ...); if ok then return a, b, c end end

GF.KINDS = {
  { "All", "all", "Every kind of farm." },
  { "Mobs", "mobs", "Killing for drops, coin and greys." },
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
local function myLevel() return tonumber((try(UnitLevel, "player"))) or 1 end

-- Coin and grey items a kill, in copper (an estimate by mob level: drop money for humanoids,
-- grey items for every mob unless the farm lists its greys as drops, `greys = true`, which would
-- count them twice). Classic's averages, rounded down.
function GF.coinPerKill(f)
  if f.kind ~= "mobs" then return 0 end
  local L = ((tonumber(f.lo) or 1) + (tonumber(f.hi) or 1)) / 2
  local coin = f.humanoid and 0.3 * L * L or 0
  local grey = f.greys and 0 or 0.12 * L * L
  return math.floor(coin + grey)
end

-- The leathers a skin gives (their IDs, so a name another item shares never prices them).
GF.SKIN_IDS = { ["Light Leather"] = 2318, ["Medium Leather"] = 2319, ["Heavy Leather"] = 4234,
  ["Thick Leather"] = 4304, ["Rugged Leather"] = 8170 }

-- The Skinning skill a mob of level L needs: Classic's rule (level x 10 - 100 up to 20, then x 5).
function GF.skinSkill(L)
  L = tonumber(L) or 1
  if L <= 10 then return 1 end
  if L <= 20 then return (L - 10) * 10 end
  return L * 5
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
  if NW and NW.each then v, how = NW.each(id) end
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

-- The gold an hour of one farm: { perHour, drops = { { name, id, units, each, how, total } }, coin,
-- skin = { name, id, each, total, have }, missing = { names }, needs = "Needs Mining 125" or nil }
function GF.rate(f)
  local out = { drops = {}, missing = {}, perHour = 0 }
  local kills = tonumber(f.kills) or 90
  for _, d in ipairs(f.drops or {}) do
    local units = kills * (tonumber(d[2]) or 0)
    local each, how, id = GF.each(d[1], d[3])
    local row = { name = d[1], id = id, units = units, each = each, how = how }
    if each then row.total = math.floor(units * each + 0.5); out.perHour = out.perHour + row.total
    else out.missing[#out.missing + 1] = d[1] end
    out.drops[#out.drops + 1] = row
  end
  out.coin = GF.coinPerKill(f) * kills
  out.perHour = out.perHour + out.coin
  if f.skin then
    local each, how, id = GF.each(f.skin, GF.SKIN_IDS[f.skin])
    local need = GF.skinSkill(f.lo)
    local rank = skillFor("SKINNING")
    local have = rank ~= nil and rank >= need
    out.skin = { name = f.skin, id = id, each = each, how = how, total = each and math.floor(kills * each + 0.5) or nil,
      have = have, skill = need, rank = rank }
    if have and out.skin.total then out.perHour = out.perHour + out.skin.total end
  end
  if f.prof then
    local rank, unknown = skillFor(f.prof)
    local P = ns.P and ns.P[f.prof]
    local pname = P and P.name or f.prof
    if not rank then
      if not unknown then out.needs = "Needs " .. pname end
    elseif rank < (tonumber(f.skill) or 1) then out.needs = "Needs " .. pname .. " " .. f.skill .. " (you have " .. rank .. ")" end
  end
  local priced = #f.drops - #out.missing
  out.priced = priced
  out.unpriced = #out.missing
  return out
end

-- Does a farm suit level L? true, or false with why ("too low", "outleveled")
function GF.fits(f, L)
  L = L or myLevel()
  if L < (tonumber(f.lo) or 1) - GF.LEVEL_BELOW then return false, "low" end
  if L > (tonumber(f.hi) or 60) + GF.LEVEL_ABOVE then return false, "high" end
  return true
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
  if L <= hi + GF.LEVEL_ABOVE then return "Easy: mobs " .. (L - hi) .. " levels below you", "easy" end
  return "Grey to you: drops still count, coin less", "grey"
end

-- Where the gold an hour comes from: { { label, copper, key } } (drops, coin, skin), biggest first.
function GF.sources(r)
  local out, drops = {}, 0
  for _, d in ipairs(r.drops) do drops = drops + (d.total or 0) end
  if drops > 0 then out[#out + 1] = { "Drops", drops, "drops" } end
  if (r.coin or 0) > 0 then out[#out + 1] = { "Coin", r.coin, "coin" } end
  if r.skin and r.skin.have and (r.skin.total or 0) > 0 then out[#out + 1] = { "Skin", r.skin.total, "skin" } end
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
  if r.skin and r.skin.have and r.skin.total then look(r.skin.id) end
  return oldest
end

----------------------------------------------------------------------------
-- Farm runs: time a farm yourself. A run keeps your money and the bag counts of the farm's drops
-- (and its leather) when it starts; while it runs, what you gained is the new drops at the same
-- prices as the estimate plus the money you made (coin looted, greys sold, minus repairs). Only time
-- you're online counts (a 1 s tick), so logging off pauses it. Runs of 2 minutes or more are kept
-- per farm in LevelingCodexDB.farmLog (runs, time, value, best, last); the run in progress in the
-- character's saved variables, so a /reload carries on.
----------------------------------------------------------------------------
GF.MIN_RUN = 120
GF.RECENT = 5        -- runs kept per farm for YOUR RUNS
GF.AWAY_STOP = 1800  -- a run left outside the farm's zone this long stops itself
GF.AWAY_GRACE = 300  -- time away under this still counts (a trip to a vendor)
local function charDB() return ns.charDB() end
local function itemsOf(f)
  local out = {}
  for _, d in ipairs(f.drops or {}) do
    local id = GF.idOf(d[1], d[3])
    if id then out[#out + 1] = { id = id, name = d[1] } end
  end
  if f.skin then
    local id = GF.idOf(f.skin, GF.SKIN_IDS[f.skin])
    if id then out[#out + 1] = { id = id, name = f.skin } end
  end
  return out
end
local function count(id) return tonumber((ns.itemCount and ns.itemCount(id))) or 0 end
local function money() return tonumber((try(GetMoney))) or 0 end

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

-- true = you're in one of the farm's zones, false = elsewhere, nil = the game didn't say.
function GF.inZone(f)
  local here = try(GetRealZoneText) or try(GetZoneText)
  if type(here) ~= "string" or here == "" then return nil end
  here = here:lower():gsub("^the ", "")
  for _, part in ipairs(zoneParts(f)) do
    if here:find(part, 1, true) or part:find(here, 1, true) then return true end
  end
  return false
end

function GF.run()
  local r = charDB().farmRun
  if type(r) ~= "table" or not r.key or not GF.find(r.key) then return nil end
  return r
end

-- The live figures of the run: { farm, seconds, items = { { name, id, n, each, total } }, itemValue,
-- coin, value, perHour (after a minute) }
function GF.runFigures()
  local r = GF.run()
  if not r then return nil end
  local f = GF.find(r.key)
  local away = tonumber(r.away) or 0
  local secs = tonumber(r.secs) or 0
  local lost = (tonumber(r.lost) or 0) + (away >= GF.AWAY_GRACE and away or 0)
  secs = math.max(0, secs - lost)
  local out = { farm = f, key = r.key, seconds = secs, away = away, lost = lost, items = {}, itemValue = 0 }
  for _, it in ipairs(itemsOf(f)) do
    local n = math.max(0, count(it.id) - (tonumber(r.bags and r.bags[it.id]) or 0))
    local each = n > 0 and GF.each(it.name, it.id) or nil
    local total = each and math.floor(n * each + 0.5) or 0
    out.items[#out.items + 1] = { name = it.name, id = it.id, n = n, each = each, total = total }
    out.itemValue = out.itemValue + total
  end
  out.coin = money() - (tonumber(r.money) or money())
  out.value = out.itemValue + out.coin
  if out.seconds >= 60 then out.perHour = math.floor(out.value * 3600 / out.seconds + 0.5) end
  return out
end

function GF.startRun(key)
  local f = GF.find(key)
  if not f then return false end
  if GF.run() then GF.stopRun() end
  local bags = {}
  for _, it in ipairs(itemsOf(f)) do bags[it.id] = count(it.id) end
  charDB().farmRun = { key = key, at = tonumber((try(time))) or 0, secs = 0, money = money(), bags = bags }
  ns.sayAs("auction", "Timing a run at " .. f.name .. ". Farm as usual; Stop run in Auction Codex > Farms (or /codex farm stop) gives your real gold an hour.")
  return true
end

-- Ends the run: kept in the farm's record when it ran 2 minutes or more. Returns the figures.
function GF.stopRun(why)
  local fig = GF.runFigures()
  charDB().farmRun = nil
  if not fig then return nil end
  if fig.seconds >= GF.MIN_RUN then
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
    ns.sayAs("auction", (why and (why .. " ") or "") .. fig.farm.name .. ": " .. ns.money(math.max(0, fig.value)) .. " in " .. math.floor(fig.seconds / 60 + 0.5)
      .. " min, about " .. ns.money(math.max(0, ph)) .. " an hour.")
  else
    ns.sayAs("auction", (why and (why .. " ") or "") .. "Run stopped. Runs under " .. (GF.MIN_RUN / 60) .. " minutes aren't kept.")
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

function GF.tick(dt)
  local r = GF.run()
  if not r then return end
  if try(UnitIsDeadOrGhost, "player") then return end
  local step = math.min(5, dt or 1)
  r.secs = (tonumber(r.secs) or 0) + step
  local inside = GF.inZone(GF.find(r.key))
  if inside == false then
    r.away = (tonumber(r.away) or 0) + step
    if r.away >= GF.AWAY_STOP then
      GF.stopRun("You left the farm " .. math.floor(GF.AWAY_STOP / 60) .. " minutes ago, so the run stopped itself (time away not counted).")
      local P = ns.auctionPanel
      if P and P.shown and P.shown() and P.page() == "farms" then P.refresh() end
      return
    end
  elseif inside then
    local away = tonumber(r.away) or 0
    if away >= GF.AWAY_GRACE then r.lost = (tonumber(r.lost) or 0) + away end
    r.away = 0
  end
  if math.floor(r.secs) % 5 == 0 then
    local P = ns.auctionPanel
    if P and P.shown and P.shown() and P.page() == "farms" then P.refresh() end
    if ns.refreshTab then ns.refreshTab("gold") end
  end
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
  if fig then
    ns.sayAs("auction", "Timing " .. fig.farm.name .. ": " .. math.floor(fig.seconds / 60) .. " min, " .. ns.money(math.max(0, fig.value))
      .. (fig.perHour and (", about " .. ns.money(math.max(0, fig.perHour)) .. " an hour") or "") .. ". /codex farm stop ends it.")
  else
    ns.sayAs("auction", "No farm run is being timed: pick a farm in Auction Codex > Farms and press Start run.")
  end
end

-- The farms for a choice, best gold an hour first: rows { f, r, fits, why }, info { shown, unpriced,
-- best, mine }. opts = { scope = "level"/"all", kind = "all"/"mobs"/"gather" }.
local cache = { key = nil, at = 0 }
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
    local facOK = f.faction == "AH" or f.faction == fac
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
-- or nil (perHour only after 10 minutes counted).
function GF.yours(f)
  local S = ns.stats
  if not S or not S.zoneNamed or type(f.zone) ~= "string" then return end
  local best
  for part in (f.zone:gsub(" or ", ", ") .. ","):gmatch("%s*(.-),") do
    local z = part ~= "" and S.zoneNamed(part)
    if z then
      local secs = math.max(0, (tonumber(z.seconds) or 0) - (tonumber(z.lootFrom) or 0))
      local loot = tonumber(z.loot) or 0
      local e = { zone = z.name, seconds = secs, loot = loot, total = tonumber(z.seconds) or 0 }
      if secs >= 600 then e.perHour = math.floor(loot * 3600 / secs + 0.5) end
      if not best or e.seconds > best.seconds then best = e end
    end
  end
  return best
end

-- Names to search for fresh prices: the items of the farms at the top, then any without a price.
function GF.searchList(rows, n)
  local out, seen = {}, {}
  local function add(name) if name and not seen[name] and #out < (n or 15) then seen[name] = true; out[#out + 1] = name end end
  for i, row in ipairs(rows or {}) do
    if i > 6 then break end
    for _, d in ipairs(row.f.drops or {}) do add(d[1]) end
    if row.f.skin then add(row.f.skin) end
  end
  for _, row in ipairs(rows or {}) do for _, name in ipairs(row.r.missing) do add(name) end end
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
    U.T("Timing " .. fig.farm.name .. ": " .. math.floor(fig.seconds / 60) .. " min, " .. ns.money(math.max(0, fig.value))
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
      U.T(f.name .. "  -  " .. f.zone, 14, y, W - 28 - 120, "body", C.light)
      local rec = GF.record(f.key)
      U.T((r.perHour > 0 and ("about " .. ns.money(r.perHour) .. " an hour") or "no prices yet"), W - 14 - 160, y, 160, "small",
        C.gold, "RIGHT")
      y = y + 16
      local items = {}
      for _, d in ipairs(r.drops) do items[#items + 1] = d.name end
      y = y + U.T("Levels " .. f.lo .. "-" .. f.hi .. ", " .. f.where .. ". " .. table.concat(items, ", ") .. "."
        .. (rec and (" Your runs: " .. ns.money(math.max(0, rec.perHour)) .. " an hour.") or ""), 14, y, W - 28, "small", C.dim) + 6
    end
  end
  if shown == 0 then
    y = y + U.T("No farm on the list suits your level yet: killing farms start at level 11, gathering loops sooner with the profession.", 14, y, W - 28, "small", C.dim) + 6
  end
  y = y + U.T("Prices come from your auction scans. The auction house's Farms tab lists every farm with its drops, what each is worth and how your own time there compares.",
    14, y, W - 28, "small", C.light) + 8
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
    ns.every(1, function() GF.tick(1) end)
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
