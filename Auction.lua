-- Auction.lua: the auction tools. Prices from your own scans (a full scan, and quick searches for
-- what your guide needs and what's in your bags), a price history per realm with a trend, and the
-- price block on item tooltips. The Codex tab at the auction house is AuctionPanel.lua.
-- This file never buys, bids or posts: AuctionTrade.lua's buttons do that, one click each.
-- Built for the modern C_AuctionHouse API (what other Forever add-ons use), with the classic
-- QueryAuctionItems calls as a fallback. Saved prices may not load back on Forever: everything
-- works with an empty history, and the Gold tab says so.
local _, ns = ...
local Q = ns.quests
local try = Q.try

local A = {}
ns.auction = A

A.FULL_COOLDOWN = 15 * 60 -- seconds between full scans (the server throttles them too)
A.DAYS = 14               -- days of history kept per item
A.FRESH = 30 * 60         -- a price younger than this isn't searched again
local SEARCH_GAP, SEARCH_WAIT = 1.5, 5

local function now() return tonumber(time and time()) or 0 end
local function today(t) return math.floor((t or now()) / 86400) end
local function realm()
  local r = try(GetRealmName)
  return type(r) == "string" and r ~= "" and r or "Realm"
end
local function api() return type(C_AuctionHouse) == "table" and C_AuctionHouse or nil end
local function has(t, name) return type(t) == "table" and type(t[name]) == "function" end

----------------------------------------------------------------------------
-- Auctionator: when it is loaded, the Codex reads its prices through its public External API
-- (Auctionator.API.v1, the only calls it supports for other add-ons) and leaves the auction house's
-- searches to it, so the two never send queries over each other.
----------------------------------------------------------------------------

A.CALLER = "LevelingCodex"
local ator = { reads = 0, found = 0, searches = 0 }

-- Auctionator's API table while it is loaded, else nil.
function A.auctionator()
  local a = type(Auctionator) == "table" and Auctionator
  local v1 = a and type(a.API) == "table" and a.API.v1
  if has(v1, "GetAuctionPriceByItemID") then return v1 end
end

-- Auctionator's price for an item: copper, and its age in days when it says (nil = unknown).
function A.auctionatorPrice(id)
  local v1 = A.auctionator()
  id = tonumber(id)
  if not v1 or not id then return end
  ator.reads = ator.reads + 1
  local ok, v = pcall(v1.GetAuctionPriceByItemID, A.CALLER, id)
  v = ok and tonumber(v) or nil
  if not v or v <= 0 then return end
  ator.found = ator.found + 1
  local days
  if has(v1, "GetAuctionAgeByItemID") then
    local okAge, d = pcall(v1.GetAuctionAgeByItemID, A.CALLER, id)
    days = okAge and tonumber(d) or nil
  end
  return v, days
end

-- Shows the names in Auctionator's search results (the auction house must be open).
function A.searchAuctionator(names)
  local v1 = A.auctionator()
  if not has(v1, "MultiSearch") or type(names) ~= "table" or #names == 0 then return false end
  local own = {}
  for i, name in ipairs(names) do own[i] = ns.localItem(name) or name end
  local ok, err = pcall(v1.MultiSearch, A.CALLER, own)
  ator.searches = ator.searches + 1
  ator.last = ok and (#names .. (#names == 1 and " item" or " items")) or ("failed: " .. tostring(err))
  return ok
end

----------------------------------------------------------------------------
-- The price store: LevelingCodexDB.auction.realms[realm] = { fullAt, items = { [itemID] =
-- { name, low, med, high, n, at, days = { [day] = { low, med } } } } }
----------------------------------------------------------------------------

local nameIndex, indexFor -- lower(name) -> itemID, for the store it was built from

function A.store()
  local db = ns.db()
  if type(db.auction) ~= "table" or db.auction.version ~= 1 or type(db.auction.realms) ~= "table" then
    db.auction = { version = 1, realms = {} }
  end
  local key = realm()
  local s = db.auction.realms[key]
  if type(s) ~= "table" or type(s.items) ~= "table" then
    s = { items = {} }
    db.auction.realms[key] = s
  end
  return s
end

local function index()
  local s = A.store()
  if indexFor ~= s then
    nameIndex, indexFor = {}, s
    for id, it in pairs(s.items) do
      if type(it) == "table" and type(it.name) == "string" then nameIndex[it.name:lower()] = id end
    end
  end
  return nameIndex
end

local function linkID(link) return type(link) == "string" and tonumber(link:match("item:(%d+)")) or nil end

-- The item ID for a name: the price store, else the client's item cache.
function A.idFor(name)
  if type(name) ~= "string" then return end
  local id = index()[name:lower()]
  if id then return id end
  for i, known in ipairs(ns.itemIDs(name)) do -- an English name on a client in another language (Names.lua)
    if i == 1 then id = known end
    if A.store().items[known] then return known end
  end
  if id then return id end
  local _, link = ns.itemInfo(name)
  return linkID(link)
end

function A.count()
  local n = 0
  for _ in pairs(A.store().items) do n = n + 1 end
  return n
end

-- Recent readings for the market view (AuctionMarket.lua), oldest first, at most A.TICKS readings;
-- a reading within A.TICK_GAP of the newest one replaces its price and quantity, so two readings
-- are always that far apart (a move "since the last scan"); the same price within A.TICK_SAME adds
-- none; readings older than A.TICK_KEEP go.
-- Kept as one string, it.tk = "t,low,n;t,low,n;..." in base 36 (2026-12-04: as a table of numbers
-- the readings were 12.9 MB of a 23 MB saved file, and as many tables in memory). An older table
-- { t, low, n, t, low, n, ... } still reads, and is rewritten as a string at its next reading or
-- by A.compactStore.
A.TICK_GAP, A.TICKS, A.TICK_SAME, A.TICK_KEEP = 60, 40, 30 * 60, 7 * 86400
local B36 = "0123456789abcdefghijklmnopqrstuvwxyz"
local function b36(n)
  n = math.floor(tonumber(n) or 0)
  if n <= 0 then return "0" end
  local s = ""
  while n > 0 do
    local r = n % 36
    s = B36:sub(r + 1, r + 1) .. s
    n = (n - r) / 36
  end
  return s
end
A.b36 = b36
-- a scan files thousands of readings within the same second: its time is encoded once
local lastT36, lastT36s
-- a sniper page re-reading a listing unchanged within this many seconds only moves its time
A.SNIPE_SAME = 900
local function tickEntry(t, low, n)
  if t ~= lastT36 then lastT36, lastT36s = t, b36(t) end
  return lastT36s .. "," .. b36(low) .. "," .. b36(n) .. ";"
end
local function ticksToString(tk)
  if type(tk) == "string" then return tk end
  if type(tk) ~= "table" then return nil end
  local parts = {}
  for i = 1, #tk - 2, 3 do
    local t, low, n = tonumber(tk[i]), tonumber(tk[i + 1]), tonumber(tk[i + 2])
    if t and low then parts[#parts + 1] = tickEntry(t, low, n or 0) end
  end
  return table.concat(parts)
end
A.ticksToString = ticksToString
-- where the entry ending at stop (a ";") starts: the byte after the ";" before it, else 1
local SEMI = 59
local function entryStart(s, stop)
  for i = stop - 1, 1, -1 do
    if s:byte(i) == SEMI then return i + 1 end
  end
  return 1
end
local function readEntry(s, from, to)
  local _, e, a, b, c = s:find("^(%w+),(%w+),(%w+);", from)
  if not a or e ~= to then return end
  return tonumber(a, 36), tonumber(b, 36), tonumber(c, 36)
end
-- The newest two readings of an item without reading the rest: aT, aLow, aN, bT, bLow, bN (b the
-- newest; a nil when there is only one).
function A.lastTicks(it)
  local tk = type(it) == "table" and it.tk
  if type(tk) == "table" then
    local k = #tk
    if k < 3 then return end
    local bT, bLow, bN = tonumber(tk[k - 2]), tonumber(tk[k - 1]), tonumber(tk[k])
    if k < 6 then return nil, nil, nil, bT, bLow, bN end
    return tonumber(tk[k - 5]), tonumber(tk[k - 4]), tonumber(tk[k - 3]), bT, bLow, bN
  end
  if type(tk) ~= "string" or #tk < 6 then return end
  local L = #tk
  local p = entryStart(tk, L)
  local bT, bLow, bN = readEntry(tk, p, L)
  if not bT or p <= 1 then return nil, nil, nil, bT, bLow, bN end
  local q = entryStart(tk, p - 1)
  local aT, aLow, aN = readEntry(tk, q, p - 1)
  return aT, aLow, aN, bT, bLow, bN
end
local function tick(it, low, n)
  local tk = ticksToString(it.tk) or ""
  local t = now()
  low, n = math.floor(low), math.floor(tonumber(n) or 0)
  local L = #tk
  local p = L > 0 and entryStart(tk, L) or nil
  local lastT, lastLow, lastN
  if p then lastT, lastLow, lastN = readEntry(tk, p, L) end
  if not lastT then p = nil end
  -- the same price and count again within A.TICK_GAP: nothing to write (every rewrite is a new
  -- string of the whole history: the sniper re-reads the same listings all the time)
  if p and lastLow == low and lastN == n and t - lastT < A.TICK_GAP and not A.recordAt then
    if type(it.tk) ~= "string" then it.tk = tk end
    return
  end
  local two = p and p > 1 -- an earlier reading before the newest
  local appended = false
  -- a price shared by another player (AuctionShare.lua) is placed at the time it was read, never
  -- before the newest reading (the list stays oldest first)
  if A.recordAt then t = math.max(math.min(tonumber(A.recordAt) or t, t), lastT or 0) end
  if two and lastLow == low and t - lastT < 2 * 3600 then
    -- already have an earlier reading to compare against: refresh time & supply without erasing the last price move
    tk = tk:sub(1, p - 1) .. tickEntry(t, low, n)
  elseif p and lastLow == low and t - lastT < A.TICK_SAME then
    tk = tk:sub(1, p - 1) .. tickEntry(lastT, low, n) -- the same price again soon: the reading stands, its count follows
  elseif two and t - lastT < A.TICK_GAP then
    -- a reading soon after the last replaces it (time too), as long as an earlier one stays to compare with
    tk = tk:sub(1, p - 1) .. tickEntry(t, low, n)
  else
    tk = tk .. tickEntry(t, low, n)
    appended = true
  end
  -- only a new reading can take the count over A.TICKS or leave the oldest past A.TICK_KEEP (an
  -- entry is 6 bytes at least, so a short string can't be over the count)
  if appended and #tk > A.TICKS * 6 then
    local _, count = tk:gsub(";", ";")
    while count > A.TICKS do
      local cut = tk:find(";", 1, true)
      tk, count = tk:sub(cut + 1), count - 1
    end
  end
  while appended do
    local first = tk:find(";", 1, true)
    local second = first and tk:find(";", first + 1, true)
    if not second or second == #tk then break end -- two readings always stay
    local t1 = tonumber(tk:match("^(%w+),"), 36)
    if not t1 or t - t1 <= A.TICK_KEEP then break end
    tk = tk:sub(first + 1)
  end
  it.tk = tk
end

-- The recent readings, oldest first: { { t, low, n } }.
function A.ticks(id)
  local it = tonumber(id) and A.store().items[tonumber(id)]
  local out = {}
  local tk = type(it) == "table" and it.tk
  if type(tk) == "table" then
    for i = 1, #tk - 2, 3 do
      local t, low, n = tonumber(tk[i]), tonumber(tk[i + 1]), tonumber(tk[i + 2])
      if t and low then out[#out + 1] = { t = t, low = low, n = n or 0 } end
    end
  elseif type(tk) == "string" then
    for a, b, c in tk:gmatch("(%w+),(%w+),(%w+);") do
      local t, low, n = tonumber(a, 36), tonumber(b, 36), tonumber(c, 36)
      if t and low then out[#out + 1] = { t = t, low = low, n = n or 0 } end
    end
  end
  return out
end

-- Blizzard's November 2026 Forever hotfixes. Correct pre-hotfix readings from
-- saved scans and the client cache, while accepting other current client values.
local vendorHotfixes = {
  [4390] = { old = 500, current = 125 }, -- Iron Grenade
  [247754] = { old = 25, current = 5 }, -- Minor Arcane Elixir
}

function A.vendorValue(id, value)
  local copper = tonumber(value)
  local hotfix = vendorHotfixes[tonumber(id)]
  if hotfix and (copper == nil or copper == hotfix.old) then return hotfix.current end
  return copper
end

-- Files a reading. med/high only when the reading had every listing (a full scan or a search page).
A.version = 0 -- bumped by every change to the prices (for caches)
A.recordVersion = 0 -- bumped by A.record / A.absorb / A.fillVendors so direct store edits fall back to full rebuild
A.liveUpdates = 0
A.lastLiveAt = nil
A.dirtyIDs = {}
A.dealDirtyIDs = {}
A.dirtyFull = true
A.dealDirtyFull = true
function A.liveStats() return A.liveUpdates or 0, A.lastLiveAt end
-- One item's record changed outside A.record (a buy lowered its count): only it is redone, never a
-- full pass of the market rows and deals.
function A.touch(id)
  A.version = A.version + 1
  A.recordVersion = A.version
  id = tonumber(id)
  if not id then A.dirtyFull, A.dealDirtyFull = true, true; return end
  if not A.dirtyFull then A.dirtyIDs[id] = true end
  if not A.dealDirtyFull then A.dealDirtyIDs[id] = true end
end
function A.markAllDirty()
  A.dirtyFull, A.dealDirtyFull = true, true
  A.dirtyIDs, A.dealDirtyIDs = {}, {}
  if ns.after and not A.scanning() then ns.after(0.5, function() A.warm() end) end
end

-- Warming up (2026-12-09, no hitch): the market rows and the deals are a pass over every priced
-- item (7,000+ on a busy realm, 100-400 ms in one go). They are built in slices of A.WARM_MS a
-- frame 30 s after login, when the auction house opens and after a scan, so a page finds them
-- ready. Until then a page shows the last ones it had; with none at all it finishes the warm-up.
A.WARM_MS = 2
local warmJob, warmAt
A.warmStats = { runs = 0, slices = 0, settled = 0 }
-- The item IDs of the store, read once: a pass that hands the frame back can't walk the table
-- with next() while prices for new items arrive.
function A.idList(items)
  if not (warmJob and coroutine.running() == warmJob) then return nil end
  local ids, n = {}, 0
  for id in pairs(items) do n = n + 1; ids[n] = id end
  return ids
end
function A.warmPoint(i)
  if warmJob and i % 2 == 0 and coroutine.running() == warmJob and debugprofilestop() - warmAt > A.WARM_MS then
    A.warmStats.slices = A.warmStats.slices + 1
    coroutine.yield()
  end
end
-- Sort a list; inside the warm-up a merge sort that hands the frame back with A.warmPoint (table.sort
-- can't: a sort of 2,000+ deals with a Lua comparator was a 20-50 ms frame at each redraw).
function A.sort(list, less)
  local n = #list
  if not (warmJob and coroutine.running() == warmJob) or n < 64 then table.sort(list, less); return list end
  local a, b, width, moves = list, {}, 1, 0
  while width < n do
    local i = 1
    while i <= n do
      local mid, hi = math.min(i + width, n + 1), math.min(i + 2 * width, n + 1)
      local l, r, k = i, mid, i
      while l < mid and r < hi do
        if less(a[r], a[l]) then b[k] = a[r]; r = r + 1 else b[k] = a[l]; l = l + 1 end
        k, moves = k + 1, moves + 1
        A.warmPoint(moves)
      end
      while l < mid do b[k] = a[l]; l, k = l + 1, k + 1 end
      while r < hi do b[k] = a[r]; r, k = r + 1, k + 1 end
      i = i + 2 * width
    end
    a, b = b, a
    width = width * 2
  end
  if a ~= list then for i = 1, n do list[i] = a[i] end end
  return list
end
-- true while a warm-up runs (inside it: false, so its own passes run)
function A.warming() return warmJob ~= nil and coroutine.running() ~= warmJob end
function A.inWarm() return warmJob ~= nil and coroutine.running() == warmJob end
function A.canWarm() return type(debugprofilestop) == "function" and type(coroutine) == "table" and coroutine.create ~= nil end
local warmTasks, warmKeys = {}, {}
local function warmStep()
  local co = warmJob
  if not co then return end
  warmAt = debugprofilestop()
  local ok, err = coroutine.resume(co)
  if warmJob ~= co then return end
  if not ok or coroutine.status(co) == "dead" then
    warmJob = nil
    if not ok then A.warmStats.error = tostring(err) end
    if #warmTasks > 0 then ns.after(0, function() A.warm("next") end) end
    return
  end
  ns.after(0, warmStep)
end
-- A.warm(): the market rows, the deals and the store's health. A.warm(key, fn): one more task (a
-- market list gone out of date), run after the others; a key already waiting isn't added twice.
-- Quiet (2026-12-10, round 8: the warm-up ran 5,830 times in six minutes of sniping): while the
-- sniper runs, the market lists and deals aren't rebuilt in the background. A list is worked out
-- again only while a page draws it (A.pageDraw, set by AuctionPanel.lua around the page), each at
-- most every A.QUIET_GAP seconds; the ticker keeps its last moves. Price sharing's tasks still run.
A.QUIET_GAP = 10
A.warmStats.dropped = 0
local quietRan = {}
function A.quiet()
  if A.sniper and A.sniper.on then return "snipe" end
  return nil
end
-- -> false when the task was left out (quiet), true otherwise
function A.warm(key, fn)
  if key ~= "next" and type(debugprofilestop) == "function" and not (key and key:find("^share:")) then
    local q = A.quiet()
    if q then
      local k = key or "base"
      local t = tonumber(GetTime and GetTime()) or 0
      if not A.pageDraw or (quietRan[k] and t - quietRan[k] < A.QUIET_GAP) then
        A.warmStats.dropped = A.warmStats.dropped + 1
        return false
      end
      quietRan[k] = t
    end
  end
  if key and fn then
    if not warmKeys[key] then
      warmKeys[key] = true
      warmTasks[#warmTasks + 1] = { key, fn }
    end
  elseif not key and not warmKeys.base then
    warmKeys.base = true
    table.insert(warmTasks, 1, { "base", function()
      local M, T = ns.auctionMarket, ns.auctionTrade
      if M and M.rows then
        M.rows()
        -- the lists the Codex, Market and ticker show (each a pass over the rows)
        for _, f in ipairs({ "gainers", "losers", "hot", "signals", "topSellers", "salesMovers" }) do
          if M[f] then M[f](15) end
        end
        if M.counts then M.counts() end
        if M.ticker then M.ticker(16) end
      end
      if T and T.allDeals then T.allDeals(A.sniper and A.sniper.kind or "vendor") end
      if ns.auctionPanel and ns.auctionPanel.recountHealth then ns.auctionPanel.recountHealth() end
    end })
  end
  if warmJob or #warmTasks == 0 then return true end
  if type(debugprofilestop) ~= "function" or not coroutine or not coroutine.create then
    -- no frame clock: run them now, as before
    local list = warmTasks
    warmTasks, warmKeys = {}, {}
    for _, t in ipairs(list) do pcall(t[2]) end
    return true
  end
  if A.scanning() then ns.after(1, function() A.warm("next") end); return true end
  A.warmStats.runs = A.warmStats.runs + 1
  warmJob = coroutine.create(function()
    while #warmTasks > 0 do
      local t = table.remove(warmTasks, 1)
      warmKeys[t[1]] = nil
      t[2]()
    end
  end)
  warmStep()
  return true
end
-- Finish the warm-up now (a page needs the lists and has none to show).
function A.settleWarm()
  if not warmJob or coroutine.running() == warmJob then return end
  A.warmStats.settled = A.warmStats.settled + 1
  local keep = A.WARM_MS
  A.WARM_MS = math.huge
  while warmJob do
    local co = warmJob
    warmStep()
    if warmJob == co and coroutine.status(co) == "dead" then warmJob = nil end
  end
  A.WARM_MS = keep
end

-- Gear variants ("of the Bear", "of the Monkey"): random-enchant items share one item ID, so their
-- prices are kept apart by suffix. A flip on a variant is valued by that variant's own usual price.
-- it.vars[suffix] = "low,n,at,ilvl;day,low;day,low;..." in base 36 (2026-12-04: as tables they were
-- 10 MB of a 23 MB saved file); an older table { low, n, at, ilvl, days = { [day] = lowest } } still
-- reads. A variant not seen for A.VARIANT_DAYS goes, and an item keeps its A.VARIANT_MAX newest.
A.VARIANT_DAYS, A.VARIANT_MAX = 14, 16
local function readVariant(v)
  if type(v) == "table" then return v end
  if type(v) ~= "string" then return end
  local a, b, c, d = v:match("^(%w+),(%w+),(%w+),(%w+);")
  if not a then return end
  local out = { low = tonumber(a, 36), n = tonumber(b, 36), at = tonumber(c, 36), days = {} }
  local ilvl = tonumber(d, 36)
  if ilvl and ilvl > 0 then out.ilvl = ilvl end
  local rest = v:sub(#a + #b + #c + #d + 5)
  for day, low in rest:gmatch("(%w+),(%w+);") do out.days[tonumber(day, 36)] = tonumber(low, 36) end
  return out
end
local function variantAt(v)
  if type(v) == "table" then return tonumber(v.at) end
  if type(v) == "string" then local _, _, c = v:match("^(%w+),(%w+),(%w+),"); return c and tonumber(c, 36) end
end
local function writeVariant(v)
  local parts = { b36(v.low) .. "," .. b36(v.n) .. "," .. b36(v.at) .. "," .. b36(v.ilvl or 0) .. ";" }
  local d0 = today()
  for day, low in pairs(type(v.days) == "table" and v.days or {}) do
    if tonumber(day) and tonumber(low) and tonumber(day) >= d0 - A.VARIANT_DAYS then
      parts[#parts + 1] = b36(day) .. "," .. b36(low) .. ";"
    end
  end
  return table.concat(parts)
end
-- Old variants out (not seen for A.VARIANT_DAYS), then the oldest past A.VARIANT_MAX.
local function pruneVariants(it, t)
  local vars = it.vars
  if type(vars) ~= "table" then return end
  local count, oldestK, oldestAt = 0, nil, nil
  for k, v in pairs(vars) do
    local at = variantAt(v)
    if at and t - at > A.VARIANT_DAYS * 86400 then vars[k] = nil
    else
      at = at or 0
      count = count + 1
      if not oldestAt or at < oldestAt then oldestK, oldestAt = k, at end
    end
  end
  while count > A.VARIANT_MAX and oldestK do
    vars[oldestK], count = nil, count - 1
    oldestK, oldestAt = nil, nil
    for k, v in pairs(vars) do
      local at = variantAt(v) or 0
      if not oldestAt or at < oldestAt then oldestK, oldestAt = k, at end
    end
  end
  if next(vars) == nil then it.vars = nil end
end
function A.recordVariant(id, suffix, ilvl, low, qty)
  id, suffix, low = tonumber(id), tonumber(suffix) or 0, tonumber(low)
  if not id or suffix == 0 or not low or low <= 0 then return end
  local it = A.store().items[id]
  if type(it) ~= "table" then return end
  it.vars = type(it.vars) == "table" and it.vars or {}
  local raw, t = it.vars[suffix], now()
  -- the same listing as the last look today, within A.SNIPE_SAME: nothing to rewrite (a sweep
  -- reads each variant every lap; parsing and writing it again was ~1.7 KB of garbage a row)
  local lastAt = type(raw) == "string" and variantAt(raw)
  if lastAt and t - lastAt < (A.SNIPE_SAME or 900) and today(lastAt) == today(t) then
    local a, b = raw:match("^(%w+),(%w+),")
    if tonumber(a, 36) == math.floor(low) and tonumber(b, 36) == math.floor(tonumber(qty) or 1) then return end
  end
  local v = readVariant(raw) or {}
  v.low, v.n, v.at = math.floor(low), math.floor(tonumber(qty) or v.n or 1), t
  if tonumber(ilvl) and tonumber(ilvl) > 0 then v.ilvl = tonumber(ilvl) end
  v.days = type(v.days) == "table" and v.days or {}
  local d = today()
  v.days[d] = v.days[d] and math.min(v.days[d], v.low) or v.low
  it.vars[suffix] = writeVariant(v)
  -- old variants go when one is new or first seen today (not at every reading of a sweep)
  if not lastAt or today(lastAt) ~= d then pruneVariants(it, v.at) end
end
-- An item with gear variants on record (it.vars).
function A.hasVariants(id)
  local it = A.store().items[tonumber(id) or 0]
  return type(it) == "table" and type(it.vars) == "table" and next(it.vars) ~= nil
end
-- One variant's price: { low, n, at, ilvl, usual (median of its days before today, else of all), days }.
-- Kept per item and suffix until its saved string (or the day) changes (2026-12-10: every deals pass
-- parsed every variant twice, ~4 KB of tables and strings each: 160 MB a pass with 19,000 variants).
-- The table handed out is never changed afterwards: a new reading makes a new one.
local varMemo = setmetatable({}, { __mode = "k" })
local varLows = {}
local function variantUsual(days, d0)
  local n, all = 0, 0
  for _ = 1, 2 do
    n = 0
    for day, low in pairs(days) do
      low = tonumber(low)
      if low and (all == 1 or day ~= d0) then n = n + 1; varLows[n] = low end
    end
    if n > 0 or all == 1 then break end
    all = 1
  end
  for i = 2, n do -- insertion sort: a variant keeps at most A.VARIANT_DAYS days
    local v, j = varLows[i], i - 1
    while j >= 1 and varLows[j] > v do varLows[j + 1] = varLows[j]; j = j - 1 end
    varLows[j + 1] = v
  end
  local usual = n > 0 and varLows[math.floor((n + 1) / 2)] or nil
  for i = n, 1, -1 do varLows[i] = nil end
  return usual
end
function A.variantPrice(id, suffix)
  local it = A.store().items[tonumber(id) or 0]
  suffix = tonumber(suffix) or 0
  local raw = type(it) == "table" and type(it.vars) == "table" and it.vars[suffix]
  if not raw then return nil end
  local d0 = today()
  local m = varMemo[it]
  local c = m and m[suffix]
  if c and c.raw == raw and c.d0 == d0 then return c.out end
  local v = readVariant(raw)
  if type(v) ~= "table" then return nil end
  local days = type(v.days) == "table" and v.days or {}
  local count = 0
  for _, low in pairs(days) do if tonumber(low) then count = count + 1 end end
  local out = { low = v.low, n = v.n, at = v.at, ilvl = v.ilvl, usual = variantUsual(days, d0), days = count, suffix = suffix }
  if not m then m = {}; varMemo[it] = m end
  if c then c.raw, c.d0, c.out = raw, d0, out else m[suffix] = { raw = raw, d0 = d0, out = out } end
  return out
end

local volPruned = setmetatable({}, { __mode = "k" })
local daysPruned = setmetatable({}, { __mode = "k" })
function A.record(id, name, low, n, med, high)
  id = tonumber(id)
  if not id then return end
  A.version = A.version + 1
  A.recordVersion = A.version
  if A.scanning() then
    A.dirtyFull, A.dealDirtyFull = true, true
  else
    if not A.dirtyFull then A.dirtyIDs[id] = true end
    if not A.dealDirtyFull then A.dealDirtyIDs[id] = true end
    A.liveUpdates = (A.liveUpdates or 0) + 1
    A.lastLiveAt = now()
  end
  local s = A.store()
  local it = s.items[id]
  if type(it) ~= "table" then it = {}; s.items[id] = it end
  if type(it.days) ~= "table" then it.days = {} end
  if type(name) == "string" and name ~= "" then
    it.name = name
    if indexFor == s then nameIndex[name:lower()] = id end
  end
  local oldLow, oldAt, oldN = tonumber(it.low), tonumber(it.at), tonumber(it.n)
  local d0 = today()
  it.n, it.at, it.ator = tonumber(n) or 0, A.recordAt or now(), nil
  -- the vendor price and quality, kept for the deal finder and market filters;
  -- a full scan or wide page sweep leaves uncached items for later (A.recordFast)
  if not A.recordFast then
    local _, _, q, _, _, _, _, _, _, _, v = ns.itemInfo(id)
    if q ~= nil then it.q = q end
    it.vendor = A.vendorValue(id, v or it.vendor)
  else
    it.vendor = A.vendorValue(id, it.vendor)
  end
  local d = today()
  -- a price from another Codex user (AuctionShare.lua) joins the daily history only once two players agree
  local intoDays = not A.recordShared or A.recordDays
  -- estimated sales: listings that vanish between two of your own readings (a day apart at most:
  -- auctions run 12-48 h) count as likely sold; a cancel looks the same, so it stays an estimate
  if not A.recordShared and not A.recordAt then
    local newN = tonumber(n) or 0
    if low or newN == 0 then
      local vol = type(it.vol) == "table" and it.vol or {}
      it.vol = vol
      local rec = vol[d0]
      if type(rec) ~= "table" then rec = { g = 0, r = 0 }; vol[d0] = rec end
      rec.r = rec.r + 1
      if oldN and oldAt and newN < oldN and now() - oldAt <= 86400 then rec.g = rec.g + (oldN - newN) end
      if volPruned[vol] ~= d0 then
        volPruned[vol] = d0
        for k in pairs(vol) do if type(k) ~= "number" or k <= d0 - A.VOL_DAYS then vol[k] = nil end end
      end
    end
  end
  if low then
    -- an item priced before the readings were kept: its last price is the first reading
    if it.tk == nil and oldLow and oldAt and oldAt < now() then
      it.tk = tickEntry(oldAt, oldLow, oldN or 0)
    end
    tick(it, low, tonumber(n) or 0)
    it.low, it.med, it.high = low, med or it.med, high or it.high
  end
  if low and intoDays then
    local rec = it.days[d]
    if type(rec) ~= "table" then rec = {}; it.days[d] = rec end
    if rec.ator then rec.low, rec.med, rec.ator = nil, nil, nil end -- the Codex's own reading wins the day
    rec.low = rec.low and math.min(rec.low, low) or low
    rec.last = low
    if med then rec.med = med end
  end
  -- a day's "last" reading only matters today (the live point on charts); older days drop it
  -- (once a day per record, not at every reading)
  if daysPruned[it.days] ~= d then
    daysPruned[it.days] = d
    for k, rec in pairs(it.days) do
      if type(k) ~= "number" or k <= d - A.DAYS then it.days[k] = nil
      elseif k ~= d and type(rec) == "table" then rec.last = nil end
    end
  end
  A.forgetUsual(it)
  if low and not A.recordShared and ns.auctionShare then ns.auctionShare.queue(id) end
end

-- Auctionator's prices in the history: once a session per item, its last scanned price is filed
-- for the day Auctionator scanned it (its age when it says, else today), never over a day the
-- Codex read itself. An item the Codex never scanned takes that price (ator = true, source
-- "Auctionator") until a scan of its own. Only the public API: Auctionator hands over no history.
local absorbed = {}
function A.absorb(id)
  id = tonumber(id)
  if not id or absorbed[id] or not A.auctionator() then return end
  absorbed[id] = true
  local v, age = A.auctionatorPrice(id)
  if not v then return end
  age = math.max(0, math.floor(tonumber(age) or 0))
  local s = A.store()
  local it = s.items[id]
  if type(it) ~= "table" then
    local name = ns.itemInfo(id)
    it = { name = name, n = 1, ator = true, days = {} }
    s.items[id] = it
    if type(name) == "string" and indexFor == s then nameIndex[name:lower()] = id end
  end
  if type(it.days) ~= "table" then it.days = {} end
  local d = today() - age
  local rec = it.days[d]
  if type(rec) ~= "table" then it.days[d] = { low = v, med = v, ator = true }
  elseif rec.ator then rec.low, rec.med = v, v end
  A.forgetUsual(it)
  if it.ator then it.low, it.at = v, now() - age * 86400 end
  local _, _, q, _, _, _, _, _, _, _, vendor = ns.itemInfo(id)
  if q ~= nil then it.q = q end
  it.vendor = A.vendorValue(id, tonumber(vendor) or it.vendor)
  for k in pairs(it.days) do
    if type(k) ~= "number" or k <= today() - A.DAYS then it.days[k] = nil end
  end
  ator.filed = (ator.filed or 0) + 1
  if not A.dirtyFull then A.dirtyIDs[id] = true end
  if not A.dealDirtyFull then A.dealDirtyIDs[id] = true end
  A.version = A.version + 1
  A.recordVersion = A.version
end

-- Estimated sales a day: what vanished between readings over the last A.VOL_DAYS days, per day
-- with two readings or more. nil without such a day. -> perDay, days
A.VOL_DAYS = 7
function A.volume(id)
  local it = tonumber(id) and A.store().items[tonumber(id)]
  if type(it) ~= "table" or type(it.vol) ~= "table" then return nil end
  local gone, days = 0, 0
  for day, rec in pairs(it.vol) do
    if type(day) == "number" and type(rec) == "table" and (tonumber(rec.r) or 0) >= 2 then
      gone, days = gone + (tonumber(rec.g) or 0), days + 1
    end
  end
  if days == 0 then return nil end
  return gone / days, days
end
-- How sales move: the newest day with two readings or more against the average of the earlier
-- such days, in percent (nil under two days or with no earlier sales). -> trend, newest, earlier
function A.volumeTrend(id)
  local it = tonumber(id) and A.store().items[tonumber(id)]
  if type(it) ~= "table" or type(it.vol) ~= "table" then return nil end
  local newestDay, newest
  for day, rec in pairs(it.vol) do
    if type(day) == "number" and type(rec) == "table" and (tonumber(rec.r) or 0) >= 2 and (not newestDay or day > newestDay) then
      newestDay, newest = day, tonumber(rec.g) or 0
    end
  end
  if not newestDay then return nil end
  local sum, n = 0, 0
  for day, rec in pairs(it.vol) do
    if type(day) == "number" and day ~= newestDay and type(rec) == "table" and (tonumber(rec.r) or 0) >= 2 then
      sum, n = sum + (tonumber(rec.g) or 0), n + 1
    end
  end
  if n == 0 or sum <= 0 then return nil end
  local earlier = sum / n
  return math.floor((newest - earlier) * 100 / earlier + 0.5), newest, earlier
end
-- "~12 sold a day" (estimated), nil without readings
function A.volumeText(id)
  local v = A.volume(id)
  if not v then return nil end
  if v < 0.05 then return "none sold lately" end
  local n = v >= 10 and ns.thousands(v) or (string.format("%.1f", v):gsub("%.0$", ""))
  return "~" .. n .. " sold a day"
end

-- What the history says about an item: { name, low, med, high, n, at, usual, trend, days }.
-- usual = the median of the daily values (median, else lowest); trend = the last day against the
-- usual of the days before it, in percent (two days or more).
-- Without a record of your own, Auctionator's price stands in ({ source = "Auctionator" }).
-- The usual price of an item record without making tables: usual (median of the daily values),
-- base (the median of the days before the newest), days, last (the newest day's value).
-- A.price runs for every tooltip, deal row, market row, sniper result and shared price, so it
-- sorts one reused list.
local scratch, scratchN = {}, 0
-- Each record's answer is kept until its price changes (A.record sets `at`; A.absorb clears it):
-- a page asks it of every item several times (market rows, deals, store health), 7,000+ items.
local usualMemo = setmetatable({}, { __mode = "k" })
local usualOfNow
local function usualOf(it)
  local m = usualMemo[it]
  if m and m[1] == (it.at or false) and m[6] == it.days then return m[2], m[3], m[4], m[5] end
  local usual, base, n, last = usualOfNow(it)
  -- the item's memo is filled again in place (a new one per price change: 1 MB a pass)
  if m then m[1], m[2], m[3], m[4], m[5], m[6] = it.at or false, usual, base, n, last, it.days
  else usualMemo[it] = { it.at or false, usual, base, n, last, it.days } end
  return usual, base, n, last
end
A.forgetUsual = function(it)
  local m = usualMemo[it]
  if m then m[1] = nil end -- stale: m[1] never equals a time or false
end
usualOfNow = function(it)
  local days = type(it.days) == "table" and it.days or nil
  local n, lastDay, last = 0, nil, nil
  if days then
    for d, rec in pairs(days) do
      local v = type(rec) == "table" and (rec.med or rec.low)
      v = tonumber(v)
      if v then
        n = n + 1
        scratch[n] = v
        if not lastDay or d > lastDay then lastDay, last = d, v end
      end
    end
  end
  for i = n + 1, scratchN do scratch[i] = nil end
  scratchN = n
  if n == 0 then return nil, nil, 0, nil end
  table.sort(scratch)
  local usual = scratch[math.ceil(n / 2)]
  local base
  if n >= 2 then
    -- the median without the newest day: the k-th of the rest is the k-th or the (k+1)-th of all
    local k, pos = math.ceil((n - 1) / 2), n
    for i = 1, n do if scratch[i] == last then pos = i; break end end
    base = pos > k and scratch[k] or scratch[k + 1]
  end
  return usual, base, n, last
end
A.usualOf = usualOf

-- What the history says about an item: { name, low, med, high, n, at, usual, trend, days }.
-- usual = the median of the daily values (median, else lowest); trend = the last day against the
-- usual of the days before it, in percent (two days or more).
-- Without a record of your own, Auctionator's price stands in ({ source = "Auctionator" }).
-- into: a table to fill instead of a new one (a pass over every priced item made one table per
-- item, ~0.7 KB each: 5 MB of garbage per pass, 2026-12-10). Only for a caller that copies what it
-- needs and keeps nothing of it.
function A.price(id, into)
  if tonumber(id) and A.auctionator() then A.absorb(id) end
  local it = tonumber(id) and A.store().items[tonumber(id)]
  if type(it) ~= "table" then
    local v, days = A.auctionatorPrice(id)
    if not v then return end
    return { name = (ns.itemInfo(tonumber(id))), low = v, usual = v, n = 1, days = 0, source = "Auctionator",
      at = days and (now() - days * 86400) or nil, vendor = A.vendorValue(id) }
  end
  local usual, base, days, last = usualOf(it)
  local current = ((tonumber(it.n) or 0) > 0 and tonumber(it.low)) or last
  local trend = base and base > 0 and current and math.floor((current - base) * 100 / base + 0.5) or nil
  if into then
    for k in pairs(into) do into[k] = nil end
    into.name, into.low, into.med, into.high, into.n, into.at = it.name, it.low, it.med, it.high, tonumber(it.n) or 0, it.at
    into.usual, into.trend, into.days, into.vendor = usual, trend, days, A.vendorValue(id, it.vendor)
    into.source = it.ator and "Auctionator" or nil
    into.shared = it.shAt ~= nil and it.shAt == it.at or nil
    return into
  end
  return { name = it.name, low = it.low, med = it.med, high = it.high, n = tonumber(it.n) or 0, at = it.at,
    usual = usual, trend = trend, days = days, vendor = A.vendorValue(id, it.vendor), source = it.ator and "Auctionator" or nil,
    shared = it.shAt ~= nil and it.shAt == it.at or nil }
end

function A.age(t)
  t = tonumber(t)
  if not t then return "never" end
  local s = math.max(0, now() - t)
  if s < 90 then return "just now" end
  if s < 3600 then return math.floor(s / 60 + 0.5) .. " min ago" end
  if s < 86400 * 2 then return math.floor(s / 3600 + 0.5) .. " h ago" end
  return math.floor(s / 86400 + 0.5) .. " days ago"
end

-- The age in a few characters for the tooltip: "now", "22m", "3h", "2d".
function A.shortAge(t)
  t = tonumber(t)
  if not t then return "never" end
  local s = math.max(0, now() - t)
  if s < 90 then return "now" end
  if s < 3600 then return math.floor(s / 60 + 0.5) .. "m" end
  if s < 86400 * 2 then return math.floor(s / 3600 + 0.5) .. "h" end
  return math.floor(s / 86400 + 0.5) .. "d"
end

function A.trendText(p)
  if not p or not p.trend then return end
  if math.abs(p.trend) <= 5 then return "steady" end
  return (p.trend > 0 and "up " or "down ") .. math.abs(p.trend) .. "%"
end

function A.forget()
  local db = ns.db()
  if type(db.auction) == "table" and type(db.auction.realms) == "table" then db.auction.realms[realm()] = nil end
  indexFor = nil
  absorbed = {}
  A.markAllDirty()
  A.version = A.version + 1
end

-- low, median (by quantity), high (90th percentile: one silly listing doesn't count) and quantity
-- from { { unitPrice, quantity }, ... }.
-- e = { q = { [price] = quantity }, prices = { distinct prices } }: one table per item, not one
-- per listing (a full scan has ~200,000 listings: a table each made the garbage collector stall)
local function summary(e)
  local prices, q = e.prices, e.q
  if not prices or #prices == 0 then return end
  table.sort(prices)
  local n = 0
  for _, pr in ipairs(prices) do n = n + q[pr] end
  if n == 0 then return end
  local med, high, run = nil, nil, 0
  for _, pr in ipairs(prices) do
    run = run + q[pr]
    if not med and run >= n / 2 then med = pr end
    if not high and run >= n * 0.9 then high = pr end
  end
  return prices[1], n, med, high or prices[#prices]
end

----------------------------------------------------------------------------
-- Scanning
----------------------------------------------------------------------------

local open, root = false, nil
local job               -- { kind = "full"/"search", ... } while the auction house is busy for us
local queue, searched = {}, {} -- names to search; names searched this visit
local last = {}         -- what the last scan and search did, for the Gold tab and /codex debug
local refreshCard

function A.isOpen() return open end
function A.busy() return job end
-- A full or paged scan is running: the market and deal lists keep their last answer until it ends.
function A.scanning() return job and (job.kind == "full" or job.kind == "paged") and true or false end

local function finished(kind)
  if kind == "full" and ns.refreshTab then ns.refreshTab("gold") end
  if refreshCard then refreshCard() end
end

-- Whether a full scan can start now: ok, reason.
function A.canFullScan()
  if not open then return false, "Open the auction house first." end
  if A.scanning() then return false, "Scanning..." end
  if job or (ns.auctionTrade and ns.auctionTrade.busyBuying()) then
    return false, "Waiting for the current auction action."
  end
  -- the cooldown runs from the last scan that was asked for, answered or not: the server counts
  -- the request (another addon's too), so asking again sooner only gets no answer
  local s = A.store()
  local fullAt = math.max(tonumber(s.fullAt) or 0, tonumber(s.fullTriedAt) or 0)
  if fullAt == 0 then fullAt = nil end
  local wait = fullAt and fullAt + A.FULL_COOLDOWN - now()
  if wait and wait > 0 then return false, "Next full scan in " .. math.max(1, math.ceil(wait / 60)) .. " min" end
  local C = api()
  if has(C, "ReplicateItems") then return true end
  if type(QueryAuctionItems) == "function" then
    local _, all = try(CanSendAuctionQuery)
    if all == false then return false, "The auction house allows one full scan every 15 min." end
    return true
  end
  return false, "This client has no full scan."
end

-- A replicate row: the client gives the name first and the item ID last; the link (slow: it
-- builds a hyperlink and can load the item) only when the ID is missing.
local function readModern(i)
  local C = api()
  local ok, name, _, count, _, _, _, _, _, _, buyout, _, _, _, _, _, _, itemID = pcall(C.GetReplicateItemInfo, i)
  if not ok then return end
  if not itemID and has(C, "GetReplicateItemLink") then
    local link = try(C.GetReplicateItemLink, i)
    itemID = linkID(link)
    if type(name) ~= "string" and type(link) == "string" then name = link:match("%[(.-)%]") end
  end
  return itemID, name, count, buyout
end
local function readClassic(i)
  local name, _, count, _, _, _, _, _, _, buyout, _, _, _, _, _, _, itemID = try(GetAuctionItemInfo, "list", i)
  return itemID or linkID(try(GetAuctionItemLink, "list", i)), name, count, buyout
end

-- How much of a frame a full scan may use, in milliseconds (Scan > Scan speed: Smooth, Balanced,
-- Fast). Without debugprofilestop it reads A.ROWS_NO_CLOCK rows a frame.
A.SPEEDS = { { "Smooth", 4 }, { "Balanced", 8 }, { "Fast", 16 } }
A.ROWS_NO_CLOCK = 250
A.SLOW_FRAME, A.MIN_BUDGET = 40, 1.5 -- ms: a client frame this long cuts the next slice to MIN_BUDGET
A.CAP_START, A.CAP_MIN, A.CAP_MAX = 300, 50, 20000
A.BREATHER = 0.1 -- s without reading after a slow client frame -- rows per slice, adapted to how the client keeps up
function A.budget()
  local want = ns.db().auctionScanSpeed
  for _, e in ipairs(A.SPEEDS) do if e[2] == want then return e[2] end end
  return 8
end
local function clock() return type(debugprofilestop) == "function" and debugprofilestop() or nil end

-- One row into acc[itemID] = { name, list }.
local function collectRow(acc, id, name, count, buyout)
  id, count, buyout = tonumber(id), math.max(1, tonumber(count) or 1), tonumber(buyout)
  if id and buyout and buyout > 0 then
    local e = acc[id]
    if not e then e = { q = {}, prices = {} }; acc[id] = e end
    if not e.name and type(name) == "string" and name ~= "" then e.name = name end
    local unit = math.floor(buyout / count + 0.5)
    local had = e.q[unit]
    if had then e.q[unit] = had + count else e.q[unit] = count; e.prices[#e.prices + 1] = unit end
  end
end
local function collect(acc, read, from, to)
  for i = from, to do collectRow(acc, read(i)) end
end

-- A list of rows filed as prices: every item gets its low/median/high; a full scan also marks
-- items it didn't see as none listed.
local function file(acc, full)
  local items = 0
  for id, e in pairs(acc) do
    local low, n, med, high = summary(e)
    if low then
      A.record(id, e.name or ns.itemInfo(id), low, n, med, high)
      items = items + 1
    end
  end
  if full then
    for id, it in pairs(A.store().items) do
      if not acc[id] and type(it) == "table" then it.n, it.at, it.ator = 0, now(), nil end
    end
  end
  return items
end

-- Runs step(i) for i = from..to a frame at a time inside the time budget, then done().
local function spread(j, from, to, step, done)
  local i = from
  local lastEnd
  local function frame()
    if job ~= j then return end
    j.beat, j.resume = GetTime and GetTime() or now(), frame
    local start, budget = clock(), A.budget()
    -- the time between our slices is the client's own frame; reading rows makes it load item data,
    -- and when that frame runs long (over A.SLOW_FRAME ms) the next slice is cut to A.MIN_BUDGET,
    -- so the game keeps drawing
    if start and lastEnd then
      local gap = start - lastEnd
      j.gap = gap
      j.gapSum, j.gapN = (j.gapSum or 0) + gap, (j.gapN or 0) + 1
      if gap > (j.worstGap or 0) then j.worstGap = gap end
      if gap > A.SLOW_FRAME then
        budget = A.MIN_BUDGET
        j.slow = (j.slow or 0) + 1
        j.cap = math.max(A.CAP_MIN, math.floor((j.cap or A.CAP_START) / 2))
        -- and a breather: the client still has the item data our rows asked for to load
        if not j.rested then
          j.rested = true
          lastEnd = nil
          ns.after(A.BREATHER, frame)
          return
        end
      elseif gap < A.SLOW_FRAME / 2 then
        j.cap = math.min(A.CAP_MAX, math.floor((j.cap or A.CAP_START) * 1.25))
      end
    end
    -- rows a slice may read: halved after every slow client frame, grown again while frames are quick
    local cap = start and (j.cap or A.CAP_START) or A.ROWS_NO_CLOCK
    local rows = 0
    while i <= to do
      -- one row or item that errors is skipped, never the end of the scan (an error here once left
      -- a scan stuck at "Saving prices 4,025 of 6,900")
      local ok, err = pcall(step, i)
      if not ok then
        j.errors = (j.errors or 0) + 1
        if not j.firstError then j.firstError = "row " .. i .. ": " .. tostring(err) end
        last.scanError = j.firstError
      end
      i, rows = i + 1, rows + 1
      if rows >= cap then break end
      if start then
        -- the clock every row: one row that loads an item can take a millisecond or more
        if clock() - start >= budget then break end
      elseif rows >= A.ROWS_NO_CLOCK then break end
    end
    j.rested = nil
    lastEnd = clock()
    if start then
      local took = lastEnd - start
      if took > (j.worstSlice or 0) then j.worstSlice = took end
    end
    if i <= to then
      j.frames = (j.frames or 0) + 1
      -- the scan's progress (pcall'd: an error in a redraw stopped the chain and left the scan
      -- "Reading" forever)
      if refreshCard and j.frames % 15 == 1 then pcall(refreshCard) end
      ns.after(0, frame)
    else
      local ok, err = pcall(done)
      if not ok then
        -- the end of a scan must still let go of the job, or every later scan waits on it
        last.scanError = "finishing: " .. tostring(err)
        if job == j then job = nil end
        A.recordFast = nil
        ns.sayAs("auction", "The scan hit an error while finishing; the prices read so far are kept.")
        finished("full")
      end
    end
  end
  frame()
end

-- A full scan: wait until the row count stops growing (the rows arrive over several updates),
-- read the rows a slice of each frame, then file the items a slice of each frame (vendor prices
-- are left for later, so the item cache isn't asked thousands of times at once).
local function readFull()
  local j = job
  -- rows that arrive with no scan of ours running: another addon's full scan (Auctionator's),
  -- read and filed all the same
  if not j and open and has(api(), "GetNumReplicateItems") then
    local n = tonumber(try(api().GetNumReplicateItems)) or 0
    local lp = last.passive
    if n > 0 and not (lp and lp.n == n and now() - lp.at < 300) then
      last.passive = { n = n, at = now() }
      j = { kind = "full", started = now(), modern = true, passive = true, loads0 = ns.loot and ns.loot.itemEvents or 0 }
      job = j
    end
  end
  if not j or j.kind ~= "full" or j.reading then return end
  j.reading = true
  local function count()
    if j.modern then return tonumber(try(api().GetNumReplicateItems)) or 0 end
    return tonumber(try(GetNumAuctionItems, "list")) or 0
  end
  local seen, still, waited = count(), 0, 0
  local function settle()
    if job ~= j then return end
    local n = count()
    if n == seen then still = still + 1 else seen, still = n, 0 end
    waited = waited + 1
    j.total = n
    if still < 2 and waited < 40 then ns.after(0.25, settle); return end
    local total = n
    local first = j.modern and 0 or 1
    local acc, read = {}, j.modern and readModern or readClassic
    j.phase = "reading"
    spread(j, first, j.modern and total - 1 or total, function(i)
      collectRow(acc, read(i))
      j.done = i - first + 1
    end, function()
      local ids = {}
      for id in pairs(acc) do ids[#ids + 1] = id end
      j.phase, j.filing, j.filed = "filing", #ids, 0
      local items = 0
      A.recordFast = true
      spread(j, 1, #ids, function(k)
        local e = acc[ids[k]]
        local low, qty, med, high = summary(e)
        if low then A.record(ids[k], e.name, low, qty, med, high); items = items + 1 end
        j.filed = k
      end, function()
        A.recordFast = nil
        for id, it in pairs(A.store().items) do
          if not acc[id] and type(it) == "table" then it.n, it.at, it.ator = 0, now(), nil end
        end
        A.markAllDirty()
        A.store().fullAt = now()
        job = nil
        last.full = { at = now(), listings = total, items = items, seconds = now() - (j.started or now()), frames = j.frames or 0,
          slow = j.slow or 0, worstSlice = j.worstSlice, worstGap = j.worstGap,
          avgGap = j.gapN and j.gapN > 0 and j.gapSum / j.gapN or nil,
          passive = j.passive, how = j.how,
          loads = ns.loot and ns.loot.itemEvents and (ns.loot.itemEvents - (j.loads0 or 0)) or nil }
        ns.sayAs("auction", (j.passive and "Read another addon's full scan: " or "Full scan: ") .. ns.thousands(total) .. " listings, "
          .. ns.thousands(items) .. " items priced.")
        finished("full")
        A.fillVendors()
        ns.after(SEARCH_GAP, A.pump)
      end)
    end)
  end
  settle()
end

A.FULL_WAIT = 60 -- seconds the instant scan waits for an answer before the paged scan takes over

-- A watchdog: a scan whose frame chain stopped (nothing read for A.STALL seconds) starts again
-- where it was, so a scan can't sit at "Reading" for good.
A.STALL = 8
function A.watchdog()
  local j = job
  if not (j and j.resume and j.beat) then return end
  local t = GetTime and GetTime() or now()
  if t - j.beat >= A.STALL then
    j.stalls = (j.stalls or 0) + 1
    last.stall = "a scan stopped for " .. math.floor(t - j.beat) .. " s and was restarted (" .. tostring(j.phase) .. ", row " .. (j.done or 0) .. ")"
    j.beat = t
    j.resume()
  end
end
if ns.every then ns.every(2, function() pcall(A.watchdog) end) end

function A.fullScan()
  local ok, why = A.canFullScan()
  if not ok then ns.sayAs("auction", why); return false end
  local C = api()
  local j = { kind = "full", started = now(), modern = has(C, "ReplicateItems"), polls = 0, loads0 = ns.loot and ns.loot.itemEvents or 0 }
  job = j
  local before = j.modern and tonumber(try(C.GetNumReplicateItems)) or 0
  local sent
  if j.modern then sent = pcall(C.ReplicateItems)
  else sent = pcall(QueryAuctionItems, "", nil, nil, 0, nil, nil, true, false) end
  if not sent then
    job = nil
    last.full = { at = now(), failed = "refused" }
    ns.sayAs("auction", "The auction house refused the full scan.")
    finished("full")
    return false
  end
  A.store().fullTriedAt = now()
  ns.sayAs("auction", "Full scan started: the auction house can take a minute to answer.")
  -- the answer is REPLICATE_ITEM_LIST_UPDATE, but the client doesn't always send it: the row count
  -- is checked every second too (a new count = the answer)
  local function poll()
    if job ~= j or j.reading then return end
    j.polls = j.polls + 1
    local n = j.modern and tonumber(try(C.GetNumReplicateItems)) or 0
    if n > 0 and n ~= before then j.how = "polled"; readFull(); return end
    if now() - j.started < A.FULL_WAIT then ns.after(1, poll); return end
    job = nil
    last.full = { at = now(), failed = "no answer in " .. A.FULL_WAIT .. " s (" .. j.polls .. " checks, " .. n .. " rows)" }
    last.instantFailed = last.full
    finished("full")
    if A.canPagedScan() then
      ns.sayAs("auction", "The full scan got no answer (the server allows one every 15 min, and other addons' scans count). Reading page by page instead.")
      A.pagedScan()
    else
      ns.sayAs("auction", "The full scan got no answer from the auction house. Try again in a few minutes.")
    end
  end
  ns.after(1, poll)
  finished("start")
  return true
end

-- The paged scan (what Scan all does while the instant scan cools down, like Auctioneer's
-- repeatable scan): a browse search for everything, page after page (RequestMoreBrowseResults until
-- HasFullBrowseResults), each page filed a slice of a frame. A browse row has the lowest price and
-- how many are listed for each item, so the median and high stay from the last instant scan. No
-- cooldown; it takes longer than the instant scan.
function A.canPagedScan()
  local C = api()
  if not open then return false, "Open the auction house first." end
  if A.scanning() then return false, "Scanning..." end
  if job or (ns.auctionTrade and ns.auctionTrade.busyBuying()) then
    return false, "Waiting for the current auction action."
  end
  if not (has(C, "SendBrowseQuery") and has(C, "RequestMoreBrowseResults")) then return false, "This client has no paged scan." end
  return true
end

-- No page for A.PAGE_RETRY seconds (a busy or throttled server drops a request without a word):
-- ask again, up to A.PAGE_TRIES times, before giving up.
A.PAGE_RETRY, A.PAGE_TRIES = 6, 3
local function browseQuery(text, order)
  return { searchString = text, sorts = { { sortOrder = order, reverseSort = false } }, filters = {}, itemClassFilters = {} }
end
local function pagedTimeout(j)
  local asked = j.asked or 0
  ns.after(A.PAGE_RETRY, function()
    if job ~= j or (j.asked or 0) ~= asked or (j.pages > 0 and not j.waiting) then return end
    if now() - (j.lastPage or j.started) < A.PAGE_RETRY then return end
    if (j.retries or 0) >= A.PAGE_TRIES then
      job = nil
      last.full = { at = now(), failed = "the auction house stopped answering after " .. j.pages .. " pages", paged = true }
      ns.sayAs("auction", "The paged scan stopped: the auction house didn't answer. Prices so far are kept.")
      finished("full")
      ns.after(SEARCH_GAP, A.pump)
      return
    end
    j.retries = (j.retries or 0) + 1
    j.asked = (j.asked or 0) + 1
    local C = api()
    if j.pages == 0 then
      pcall(C.SendBrowseQuery, browseQuery("", j.order))
    else
      j.waiting = true
      pcall(C.RequestMoreBrowseResults)
    end
    pagedTimeout(j)
  end)
end
function A.pagedScan()
  local ok, why = A.canPagedScan()
  if not ok then ns.sayAs("auction", why); return false end
  queue = {}
  local C = api()
  local order = type(Enum) == "table" and type(Enum.AuctionHouseSortOrder) == "table" and Enum.AuctionHouseSortOrder.Name or 1
  local j = { kind = "paged", started = now(), pages = 0, done = 0, seen = {}, items = 0, order = order }
  job = j
  if not pcall(C.SendBrowseQuery, browseQuery("", order)) then
    job = nil
    ns.sayAs("auction", "The auction house refused the paged scan.")
    finished("full")
    return false
  end
  ns.sayAs("auction", "Paged scan started: the Codex reads the auction house page by page.")
  pagedTimeout(j)
  finished("start")
  return true
end

-- Scan all: the instant scan when the server allows one, else the paged scan.
-- Scan all's kind (db.auctionScanAll, Settings on the Scan page): "paged" (the default: smooth,
-- no cooldown) or "instant" (the instant scan when the server allows one, else the paged one).
function A.scanAllKind() return ns.db().auctionScanAll == "instant" and "instant" or "paged" end
function A.scanAll()
  if A.scanAllKind() == "instant" and A.canFullScan() then return A.fullScan() end
  return A.pagedScan()
end
function A.canScanAll()
  local ok, why = A.canFullScan()
  if ok and A.scanAllKind() == "instant" then return true, "instant" end
  if A.scanAllKind() == "paged" then
    local okPaged, whyPaged = A.canPagedScan()
    if okPaged then return true, "paged" end
    return false, nil, whyPaged
  end
  local okPaged = A.canPagedScan()
  if okPaged then return true, "paged", why end
  return false, nil, why
end

-- The newest scan of either kind.
function A.lastScanAt()
  local s = A.store()
  local a, b = tonumber(s.fullAt), tonumber(s.pagedAt)
  if a and b then return math.max(a, b) end
  return a or b
end

-- Pages are read as they come: the next page is asked for A.PAGE_ASK s after one arrives (not after
-- it is filed), and the pages wait in j.buffer for one filing chain, a slice of each frame.
A.PAGE_ASK = 0.1
local function pagedFinish(j)
  for id, it in pairs(A.store().items) do
    if not j.seen[id] and type(it) == "table" then it.n, it.at, it.ator = 0, now(), nil end
  end
  A.markAllDirty()
  A.store().pagedAt = now()
  job = nil
  last.full = { at = now(), listings = j.done, items = j.items, seconds = now() - j.started, frames = j.frames or 0, paged = true,
    pages = j.pages, slow = j.slow or 0, worstSlice = j.worstSlice, worstGap = j.worstGap,
    avgGap = j.gapN and j.gapN > 0 and j.gapSum / j.gapN or nil }
  ns.sayAs("auction", "Paged scan: " .. ns.thousands(j.items) .. " items priced in " .. j.pages .. (j.pages == 1 and " page." or " pages."))
  finished("full")
  A.fillVendors()
  ns.after(SEARCH_GAP, A.pump)
end
local pagedPump
local function askMore(j)
  if job ~= j or j.waiting or not j.more then return end
  -- the server's message throttle: wait for it instead of having the request dropped
  local C = api()
  if has(C, "IsThrottledMessageSystemReady") then
    local ok, ready = pcall(C.IsThrottledMessageSystemReady)
    if ok and not ready then ns.after(0.1, function() askMore(j) end); return end
  end
  j.waiting, j.retries = true, 0
  j.asked = (j.asked or 0) + 1
  if not pcall(C.RequestMoreBrowseResults) then j.stuck = true end
  pagedTimeout(j)
end
function pagedPump(j)
  if job ~= j or j.reading then return end
  local rows = table.remove(j.buffer, 1)
  if not rows then
    if not j.more and not j.waiting then pagedFinish(j) end
    return
  end
  local C = api()
  j.reading = true
  spread(j, 1, #rows, function(i)
    local r = rows[i]
    local key = type(r) == "table" and r.itemKey
    local id = type(key) == "table" and tonumber(key.itemID)
    local low = tonumber(r and r.minPrice)
    if id and low and low > 0 and not j.seen[id] then
      j.seen[id] = true
      local it = A.store().items[id]
      local name = type(it) == "table" and it.name or nil
      if not name and has(C, "GetItemKeyInfo") then
        local info = try(C.GetItemKeyInfo, key)
        name = type(info) == "table" and info.itemName or nil
      end
      A.recordFast = true
      A.record(id, name, low, tonumber(r.totalQuantity) or 1)
      A.recordFast = nil
      j.items = j.items + 1
    end
    j.done = j.done + 1
  end, function()
    A.recordFast = nil
    j.reading = false
    if job ~= j then return end
    if refreshCard then refreshCard() end
    pagedPump(j)
  end)
end
local function readPage(rows)
  local j = job
  if not j or j.kind ~= "paged" then return end
  -- one reading per page: the client may send both UPDATED and ADDED for it
  if j.pages > 0 and not j.waiting then return end
  local C = api()
  j.waiting, j.lastPage = false, now()
  j.pages = j.pages + 1
  j.buffer = j.buffer or {}
  j.buffer[#j.buffer + 1] = type(rows) == "table" and rows or {}
  j.more = has(C, "HasFullBrowseResults") and try(C.HasFullBrowseResults) == false or false
  if j.more then ns.after(A.PAGE_ASK, function() askMore(j) end) end
  pagedPump(j)
end

-- Quick searches: one name at a time, respecting C_AuctionHouse.IsThrottledMessageSystemReady when
-- available, else a short gap between them.
A.FAST_GAP = 0.25
local function serverReady()
  local C = api()
  if not has(C, "IsThrottledMessageSystemReady") then return nil end
  local ok, r = pcall(C.IsThrottledMessageSystemReady)
  return ok and r and true or false
end
local function nextGap(fast)
  local r = serverReady()
  if r ~= nil then return fast and A.FAST_GAP or 0.35 end
  return fast and 0.6 or SEARCH_GAP
end

function A.search(name, front)
  if type(name) ~= "string" or searched[name:lower()] then return end
  for i, n in ipairs(queue) do
    if n == name then
      if front and i > 1 then table.remove(queue, i); table.insert(queue, 1, name) end
      return
    end
  end
  if front then table.insert(queue, 1, name) else queue[#queue + 1] = name end
end

local function sendSearch(name)
  local C = api()
  name = ns.localItem(name) -- the server knows the client's own names; nil = the item is still loading
  if not name then return nil end
  if has(C, "SendBrowseQuery") then
    local r = serverReady()
    if r == false then return nil end
    local order = type(Enum) == "table" and type(Enum.AuctionHouseSortOrder) == "table" and Enum.AuctionHouseSortOrder.Price or 0
    return pcall(C.SendBrowseQuery, browseQuery(name, order)), true
  end
  if type(QueryAuctionItems) == "function" then
    if try(CanSendAuctionQuery) == false then return nil end
    return pcall(QueryAuctionItems, name, nil, nil, 0, nil, nil, false, true), false
  end
  return false
end

-- The deal sniper (Deals > Snipe deals): three modes (snipe.mode):
--   "watch"  searches the items on its smart watch list (pinned targets first, then active deals,
--            proven past winners, realistic near-floor items, and high-turnover trade goods);
--   "newest" walks the first A.NEWEST_PAGES pages of newest and cheapest server listings, catching
--            brand-new 12h/24h/48h under-vendor and flip posts;
--   "sweep"  walks continuously page by page through the entire auction house (RequestMoreBrowseResults),
--            finding snipes on every page and updating market price histories as it goes.
-- Buying always stays a click; while you check or buy a deal, the sniper yields so its queries
-- never step on your search or purchase.
A.SNIPE_GAP, A.SNIPE_NEWEST_GAP, A.SNIPE_PAGE_GAP, A.SNIPE_SIZE, A.NEWEST_PAGES = 0.55, 1.8, 0.35, 250, 4
local snipe = {
  on = false, mode = "watch", list = {}, i = 0, checked = 0, laps = 0, kind = "vendor",
  page = 0, priced = 0, verify = {}, seen = {}, seenPage = {},
}
A.sniper = snipe
local function clk() return GetTime and GetTime() or now() end

-- This session's sniper record (not saved): time it ran, searches, live alerts, verified checks,
-- and what its deals bought (AuctionTrade.lua's boughtFor files buys via A.snipeNote).
local session = { run = 0, searches = 0, alerts = 0, checks = 0, buys = 0, spent = 0, est = 0, bestEst = 0 }
local function setSnipeOn(on)
  if on and not session.onAt then session.onAt = clk()
  elseif not on and session.onAt then
    session.run = session.run + math.max(0, clk() - session.onAt)
    session.onAt = nil
  end
  snipe.on = on and true or false
end
function A.snipeNote(key, n, extra)
  session[key] = (session[key] or 0) + (tonumber(n) or 1)
  if key == "est" and extra and (tonumber(n) or 0) > session.bestEst then session.bestEst, session.bestName = tonumber(n), extra end
end
-- { run (seconds), searches, alerts, checks, buys, spent, est, perHour, hitRate (% of alerts bought), bestEst, bestName }
function A.snipeSession()
  local out = {}
  for k, v in pairs(session) do out[k] = v end
  out.run = session.run + (session.onAt and math.max(0, clk() - session.onAt) or 0)
  out.perHour = out.run >= 60 and math.floor(out.est * 3600 / out.run) or nil
  out.perMin = out.run >= 30 and math.floor(out.searches * 60 / out.run + 0.5) or nil
  out.resting = A.snipeResting and A.snipeResting() or 0
  out.hitRate = out.alerts > 0 and math.floor(math.min(out.buys, out.alerts) * 100 / out.alerts + 0.5) or nil
  return out
end

-- Smart Watch List builder: prioritizes (1) user-starred items, (2) active deals on the board,
-- (3) proven past snipe/flip winners from your trade log, (4) items whose market price actually
-- trades near vendor/flip range, and (5) high-volume items, while demoting 100g epics that never
-- drop near vendor price.
function A.snipeList()
  local T = ns.auctionTrade
  local notes = T and T.notes and T.notes() or {}
  local hidden = notes.hidden or {}
  local watched = notes.watch or {}
  local kind, minProfit = snipe.kind, T and T.minProfit() or 0
  local active, pastWins = {}, {}
  for _, d in ipairs(T and T.deals and T.deals(kind) or {}) do active[d.id] = d.profit end
  for _, e in ipairs(notes.log or {}) do
    local id = tonumber(e.id)
    if id then
      if e.k == "buy" then pastWins[id] = (pastWins[id] or 0) + 1000
      elseif e.k == "vendor" or e.k == "sold" then pastWins[id] = (pastWins[id] or 0) + 5000 + (tonumber(e.each) or 0) end
    end
  end
  local rows = {}
  for id, it in pairs(A.store().items) do
    if type(it) == "table" and type(it.name) == "string" and not hidden[id]
      and (not T or not T.dealVendorBlocked(id)) then
      local days = 0
      for _ in pairs(type(it.days) == "table" and it.days or {}) do days = days + 1 end
      local vendor = A.vendorValue(id, it.vendor or (watched[id] and (select(11, ns.itemInfo(id))) or nil))
      vendor = vendor and vendor > 0 and vendor or nil
      local usual = days >= 2 and tonumber(it.med or it.low) or nil
      local worth
      if kind == "vendor" then worth = vendor
      elseif kind == "flip" then worth = usual and math.floor(usual * 0.95)
      else worth = math.max(vendor or 0, usual and math.floor(usual * 0.95) or 0) end
      if watched[id] and (vendor or (kind ~= "vendor" and usual)) then
        rows[#rows + 1] = { it.name, 2e12 + (active[id] or worth or usual or vendor or 1) }
      elseif (vendor or (kind ~= "vendor" and usual)) and worth and worth > minProfit then
        local low = tonumber(it.low)
        local vol = math.min(100, tonumber(it.n) or 0)
        local score
        if active[id] then
          score = 1e12 + active[id]
        elseif pastWins[id] then
          score = 5e9 + pastWins[id] + worth
        elseif low and low > 0 and low <= worth * 2.5 then
          score = 1e8 + math.floor(worth * 100 / math.max(1, low)) * 1000 + vol * 250
        elseif low and low > worth * 8 then
          score = math.max(1, math.floor(worth / 20)) + vol * 10
        else
          score = worth + vol * 120
        end
        rows[#rows + 1] = { it.name, score }
      end
    end
  end
  table.sort(rows, function(a, b) if a[2] ~= b[2] then return a[2] > b[2] end return a[1] < b[1] end)
  local out, seen = {}, {}
  for _, r in ipairs(rows) do
    if #out >= A.SNIPE_SIZE then break end
    if not seen[r[1]] then seen[r[1]] = true; out[#out + 1] = r[1] end
  end
  return out
end

-- Watch-list learning: per item name, how many searches in a row found nothing near a deal
-- (snipe.idle[name] = { streak, rest }). Every A.SNIPE_REST_AFTER misses in a row it sits out one
-- more lap, up to A.SNIPE_REST_MAX; a deal (or a pinned item, or a filter change) clears it.
A.SNIPE_REST_AFTER, A.SNIPE_REST_MAX = 3, 3
function A.snipeRests(name)
  local idle = snipe.idle and snipe.idle[name]
  if not idle or (idle.rest or 0) <= 0 then return false end
  local T = ns.auctionTrade
  local id = A.idFor(name)
  if id and T and ((T.isWatched and T.isWatched(id)) or (T.isLive and T.isLive(id))) then return false end
  idle.rest = idle.rest - 1
  session.rested = (session.rested or 0) + 1
  return true
end
function A.noteSnipeResult(name, found)
  if type(name) ~= "string" then return end
  snipe.idle = snipe.idle or {}
  if found then
    snipe.idle[name] = nil
    session.hits = (session.hits or 0) + 1
    return
  end
  local idle = snipe.idle[name] or { streak = 0, rest = 0 }
  idle.streak = idle.streak + 1
  idle.rest = math.min(A.SNIPE_REST_MAX, math.floor(idle.streak / A.SNIPE_REST_AFTER))
  snipe.idle[name] = idle
end
-- How many watch-list items are resting right now.
function A.snipeResting()
  local n = 0
  for _, idle in pairs(snipe.idle or {}) do if (idle.rest or 0) > 0 then n = n + 1 end end
  return n
end

-- The sniper holds its searches while it couldn't buy anything it finds: this visit's budget
-- (Deals > Budget) is used up, or your gold is under the cheapest deal it knows of (1c with none).
-- -> reason ("budget"/"gold"), amount left, cheapest; nil while it can buy. Read at most every 2 s.
A.SNIPE_HOLD_CHECK = 2
function A.snipeHold()
  local T = ns.auctionTrade
  if not T then return nil end
  -- Quick Sell's live price checks go first: the sniper waits while they run (they only run while
  -- Quick Sell is open)
  if T.sellCheckActive and T.sellCheckActive() then return "quicksell" end
  local t = clk()
  local h = snipe.holdRead
  if h and t - h.at < A.SNIPE_HOLD_CHECK then return h.reason, h.left, h.cheapest end
  -- the cheapest deal the sniper has live (never the whole deal list: that rebuilt every 2 s)
  local cheapest
  for id in pairs(T.live or {}) do
    local b = T.buying and T.buying[id]
    local low = b and b.deal and tonumber(b.deal.low)
    if low and low > 0 and T.isLive(id) and (not cheapest or low < cheapest) then cheapest = low end
  end
  local need = cheapest or 1
  local reason, left
  local budgetLeft = T.budgetLeft and T.budgetLeft()
  local money = tonumber(GetMoney and GetMoney())
  if budgetLeft and budgetLeft < need then reason, left = "budget", budgetLeft
  elseif money and money < need then reason, left = "gold", money end
  snipe.holdRead = { at = t, reason = reason, left = left, cheapest = cheapest }
  return reason, left, cheapest
end
-- Words for the Deals deck and chat: "Paused: this visit's budget is spent" ...
function A.snipeHoldText(reason, left, cheapest)
  if reason == "budget" then
    return (left or 0) > 0 and ("Paused: " .. ns.money(left) .. " of budget left, under the cheapest deal (" .. ns.money(cheapest or 1) .. ")")
      or "Paused: this visit's budget is spent"
  elseif reason == "gold" then
    return "Paused: your gold (" .. ns.money(left or 0) .. ") can't cover the cheapest deal (" .. ns.money(cheapest or 1) .. ")"
  elseif reason == "quicksell" then
    return "Paused while Quick Sell checks your prices"
  end
end

function A.snipeAvailable() return has(api(), "SendBrowseQuery") end

local function normalizeSnipeMode(m)
  if m == "newest" or m == "sweep" then return m end
  return "watch"
end

function A.setSnipeMode(mode)
  snipe.pending, snipe.moreMode, snipe.verify, snipe.page = nil, nil, {}, 0
  snipe.seen, snipe.verifiedAt = {}, {}
  snipe.mode = normalizeSnipeMode(mode)
  ns.db().auctionSnipeMode = snipe.mode ~= "watch" and snipe.mode or nil
  if snipe.on then
    snipe.list, snipe.i = A.snipeList(), 0
    A.pump()
  end
  refreshCard()
end

function A.snipeMode()
  snipe.mode = normalizeSnipeMode(ns.db().auctionSnipeMode or snipe.mode)
  return snipe.mode
end

function A.toggleSnipe(on)
  if on == nil then on = not snipe.on end
  if not on then
    setSnipeOn(false)
    snipe.pending, snipe.moreMode, snipe.verify = nil, nil, {}
    -- the lists kept still while it ran catch up now
    A.warm()
    refreshCard()
    return false
  end
  if not open or not A.snipeAvailable() then ns.sayAs("auction", "Open the auction house first."); return false end
  local mode = A.snipeMode()
  snipe.list, snipe.i, snipe.checked, snipe.laps, snipe.found = A.snipeList(), 0, 0, 0, 0
  snipe.idle, snipe.paused, snipe.holdRead = {}, nil, nil
  snipe.page, snipe.priced, snipe.moreMode, snipe.verify, snipe.seen, snipe.verifiedAt, snipe.seenPage = 0, 0, nil, {}, {}, {}, {}
  if mode == "watch" and #snipe.list == 0 then
    ns.sayAs("auction", "Nothing to watch yet: press Scan all first, or set the sniper to Newest or Pages.")
    return false
  end
  setSnipeOn(true)
  if mode == "sweep" then
    ns.sayAs("auction", "Sniping deals: reading every auction house page in turn. Buying stays your click.")
  elseif mode == "newest" then
    ns.sayAs("auction", "Sniping deals: reading the newest and cheapest listings. Buying stays your click.")
  else
    ns.sayAs("auction", "Sniping deals: watching " .. #snipe.list .. " items. Buying stays your click.")
  end
  A.pump()
  refreshCard()
  return true
end

-- A choice on the Deals page changed (kind, Worth at least, Flip at, hiding): a running sniper
-- watches the new list from its start.
-- Under vendor or Flips only: "All deals" let new players buy flips by accident (Michael, 2026-11-26),
-- so anything else is Under vendor.
function A.retarget(kind)
  kind = kind == "flip" and "flip" or "vendor"
  snipe.kind, snipe.pending, snipe.seen, snipe.verifiedAt = kind, nil, {}, {}
  snipe.idle, snipe.holdRead = {}, nil -- other choices: every item gets a fresh look
  if not snipe.on then return end
  snipe.list, snipe.i = A.snipeList(), 0
  if snipe.mode == "watch" and #snipe.list == 0 then
    setSnipeOn(false)
    ns.sayAs("auction", "Sniper stopped: nothing matches those choices yet.")
  end
  refreshCard()
end

local function sendBrowseSweep(mode)
  local C = api()
  if not has(C, "SendBrowseQuery") then return false end
  local r = serverReady()
  if r == false then return nil end
  local enum = type(Enum) == "table" and type(Enum.AuctionHouseSortOrder) == "table" and Enum.AuctionHouseSortOrder
  local byPrice
  if mode == "sweep" then
    byPrice = ((snipe.laps or 0) % 2) == 0
  else
    byPrice = ((snipe.checked or 0) % 3) == 2
  end
  local order, reverse
  if byPrice then
    order, reverse = (enum and enum.Price) or 0, false
  else
    order, reverse = (enum and (enum.TimeRemaining or enum.Price)) or 4, true
  end
  local q = { searchString = "", sorts = { { sortOrder = order, reverseSort = reverse } }, filters = {}, itemClassFilters = {} }
  return pcall(C.SendBrowseQuery, q), byPrice and "cheapest" or "newest"
end

local function stepSniperVerify()
  if not open or not snipe.on then snipe.verify = {}; return end
  local T = ns.auctionTrade
  if job or (T and T.busyBuying and T.busyBuying()) then
    ns.after(0.25, stepSniperVerify)
    return
  end
  local c = table.remove(snipe.verify, 1)
  if not c then
    ns.after(0.15, A.pump)
    return
  end
  session.checks = session.checks + 1
  local ok = T and T.check(c.deal, false, c.key, function(id, bAfter)
    snipe.verifiedAt = snipe.verifiedAt or {}
    if bAfter and bAfter.stage ~= "ready" then
      snipe.seen[id] = { low = c.low, at = clk() }
      snipe.verifiedAt[id] = { low = c.low, at = clk() }
    elseif id then
      snipe.seen[id] = nil
      snipe.verifiedAt[id] = { low = c.low, at = clk() }
    end
    ns.after(0.2, stepSniperVerify)
  end)
  if not ok then ns.after(0.05, stepSniperVerify) end
end

function A.pump()
  if not open or job then return end
  local T = ns.auctionTrade
  if T and T.busyBuying and T.busyBuying() then
    ns.after(0.4, A.pump)
    return
  end
  if snipe.on and #queue == 0 and #snipe.verify > 0 then
    stepSniperVerify()
    return
  end
  local fromSniper = false
  if #queue == 0 then
    if not snipe.on then return end
    -- nothing it finds could be bought: wait (and say so once) instead of searching
    local hold, left, cheapest = A.snipeHold()
    if hold then
      if snipe.paused ~= hold then
        local was = snipe.paused
        snipe.paused = hold
        if hold ~= "quicksell" then
          session.pauses = (session.pauses or 0) + 1
          if was ~= "budget" and was ~= "gold" then
            ns.sayAs("auction", "Sniper " .. A.snipeHoldText(hold, left, cheapest):lower() .. ". It carries on by itself once you can buy again.")
          end
        end
        refreshCard()
      end
      if not snipe.holdTimer then
        snipe.holdTimer = true
        ns.after(hold == "quicksell" and 0.5 or A.SNIPE_HOLD_CHECK, function() snipe.holdTimer = nil; A.pump() end)
      end
      return
    elseif snipe.paused then
      local was = snipe.paused
      snipe.paused = nil
      if was ~= "quicksell" then ns.sayAs("auction", "Sniper back on: you can buy again.") end
      refreshCard()
    end
    local mode = A.snipeMode()
    if mode == "newest" or mode == "sweep" then
      local C = api()
      -- Advance to the next page of the active multi-page sweep when more results remain
      if snipe.moreMode == mode and has(C, "RequestMoreBrowseResults")
        and has(C, "HasFullBrowseResults") and try(C.HasFullBrowseResults) == false then
        if serverReady() == false then ns.after(0.25, A.pump); return end
        snipe.moreMode = nil
        if pcall(C.RequestMoreBrowseResults) then
          local nextP = (snipe.page or 1) + 1
          snipe.current = (snipe.sortTag or "page") .. " p." .. nextP
          local j = { kind = "search", name = "", morePage = true, sweep = mode == "sweep", newest = mode == "newest", modern = true, at = now() }
          job = j
          ns.after(2.8, function()
            if job == j then
              job = nil
              snipe.page = 0
              finished("search")
              ns.after(0.3, A.pump)
            end
          end)
          refreshCard()
          return
        end
      end
      if mode == "sweep" and (snipe.page or 0) > 0 then
        snipe.laps = (snipe.laps or 0) + 1
      end
      local sent, sortTag = sendBrowseSweep(mode)
      if sent == nil then ns.after(0.3, A.pump); return end
      if not sent then ns.after(A.SNIPE_NEWEST_GAP, A.pump); return end
      snipe.page, snipe.seenPage, snipe.moreMode, snipe.sortTag = 0, {}, nil, sortTag
      snipe.checked = snipe.checked + 1
      session.searches = session.searches + 1
      snipe.current = sortTag .. " p.1"
      local j = { kind = "search", name = "", sweep = mode == "sweep", newest = mode == "newest", modern = true, at = now() }
      job = j
      ns.after(SEARCH_WAIT, function()
        if job == j then
          job = nil
          last.search = { name = mode == "sweep" and "page sweep" or "newest listings", at = now(), failed = "no answer" }
          finished("search")
          ns.after(A.SNIPE_NEWEST_GAP, A.pump)
        end
      end)
      return
    end
    if not snipe.pending then
      -- items that keep coming back with nothing near a deal rest for a lap or few (A.snipeRests),
      -- so the searches go to the ones that do find deals; one full pass never rests everything
      for _ = 1, math.max(1, #snipe.list) do
        snipe.i = snipe.i % math.max(1, #snipe.list) + 1
        if snipe.i == 1 and snipe.checked > 0 then snipe.list, snipe.laps = A.snipeList(), snipe.laps + 1 end
        local name = snipe.list[snipe.i]
        if not name or not A.snipeRests(name) then snipe.pending = name; break end
      end
      if not snipe.pending then snipe.pending = snipe.list[snipe.i] end
      if not snipe.pending then setSnipeOn(false); refreshCard(); return end
    end
    fromSniper = true
  end
  local name = fromSniper and snipe.pending or queue[1]
  local sent, modern = sendSearch(name)
  if sent == nil then -- retry without moving a watch query into the ordinary refresh queue
    ns.after(0.35, A.pump)
    return
  end
  if fromSniper then
    snipe.pending = nil
    snipe.checked, snipe.current = snipe.checked + 1, name
    session.searches = session.searches + 1
  else
    table.remove(queue, 1)
  end
  searched[name:lower()] = true
  if not sent then ns.after(nextGap(true), A.pump); return end
  local j = { kind = "search", name = name, modern = modern, snipe = fromSniper, at = now() }
  job = j
  ns.after(SEARCH_WAIT, function()
    if job == j then
      job = nil
      last.search = { name = name, at = now(), failed = "no answer" }
      if not j.snipe then A.searchCount = A.searchCount + 1 end
      finished("search")
      ns.after(nextGap(false), A.pump)
    end
  end)
end

local function searchDone(results, exactMatch)
  local j = job
  job = nil
  local isSniper = j.snipe or j.newest or j.sweep
  if not isSniper then A.searchCount = A.searchCount + 1 end
  last.search = { name = j.sweep and ("page " .. (snipe.page or 1)) or (j.newest and "newest listings" or j.name), at = now(), results = results }
  -- searched by name and no exact match came back: the item is known and there is none for sale
  if not (j.newest or j.sweep) then
    local id = A.idFor(j.name)
    if id and (results == 0 or exactMatch == false) then
      A.record(id, ns.english and j.name or A.nameOf(id) or j.name, nil, 0)
      if j.snipe and ns.auctionTrade then ns.auctionTrade.clearLiveDeal(id) end
    end
  end
  finished("search")
  if snipe.on and #queue == 0 and #snipe.verify > 0 then
    ns.after(0.1, stepSniperVerify)
  elseif snipe.on and #queue == 0 and snipe.moreMode then
    ns.after(A.SNIPE_PAGE_GAP, A.pump)
  elseif j.newest then
    ns.after(snipe.on and #queue == 0 and A.SNIPE_NEWEST_GAP or nextGap(true), A.pump)
  elseif j.sweep then
    ns.after(snipe.on and #queue == 0 and 0.8 or nextGap(true), A.pump)
  elseif snipe.on and #queue == 0 then
    ns.after(serverReady() ~= nil and A.SNIPE_GAP or 1, A.pump)
  else
    ns.after(nextGap(#queue > 0), A.pump)
  end
end

-- A row's key on this sweep's pages: a number when the parts fit in one (no string per row), else
-- a string (a battle pet, an odd suffix); the two never collide.
local function variantRowKey(key, id)
  if type(key) ~= "table" then return id end
  local ilvl, suffix, pet = tonumber(key.itemLevel) or 0, tonumber(key.itemSuffix) or 0, tonumber(key.battlePetSpeciesID) or 0
  if pet == 0 and id >= 0 and id < 2097152 and ilvl >= 0 and ilvl < 1024 and suffix >= 0 and suffix < 65536
    and ilvl % 1 == 0 and suffix % 1 == 0 and id % 1 == 0 then
    return (suffix * 1024 + ilvl) * 2097152 + id
  end
  return id .. ":" .. ilvl .. ":" .. suffix .. ":" .. pet
end

-- A browse row that can't be a deal of the sniper's kind, told from the saved record alone (no item
-- cache, no price table): under vendor needs a listing under the vendor price; a flip needs two days
-- of history and a listing at Flip at under the usual. Gear variants and live deals always go to
-- AuctionTrade.lua's own check. A sweep page has hundreds of rows: most stop here.
local function cannotBeDeal(st, low, suffix, T)
  if type(st) ~= "table" or suffix ~= 0 then return false end
  local kind = snipe.kind
  local vendor = tonumber(st.vendor)
  if kind == "vendor" then
    return vendor ~= nil and low >= vendor
  elseif kind == "flip" then
    if vendor and vendor > low then return false end -- the deal check decides (it is an under-vendor one)
    local usual, _, days = usualOf(st)
    if not usual or days < 2 then return true end
    local pctOff = T.flipPct and tonumber(T.flipPct()) or nil
    return pctOff ~= nil and low > usual * (100 - pctOff) / 100
  end
  return false
end

A.SWEEP_SLICE = 150
A.SWEEP_MS = 2
local function readBrowse(added)
  if job and job.kind == "paged" then
    -- the first page arrives as UPDATED (the whole list), later pages as ADDED (only the new rows)
    readPage(added or try(api().GetBrowseResults))
    return
  end
  local j = job
  if not j or j.kind ~= "search" or not j.modern then return end
  local C = api()
  local list = (j.morePage and type(added) == "table" and #added > 0) and added or try(C.GetBrowseResults)
  local n, exact = 0, false
  local T = ns.auctionTrade
  local wideSweep = j.newest or j.sweep
  local sniperSearch = j.snipe or wideSweep
  local candidates, byItem, variantRows = {}, {}, {}
  local needVendors = false
  local want = not wideSweep and type(j.name) == "string" and (ns.localItem(j.name) or j.name):lower() or nil
  local asked = want and j.name:lower() -- a price saved on a client in another language keeps that name
  if wideSweep then
    snipe.page = (snipe.page or 0) + 1
    snipe.current = (snipe.sortTag or "page") .. " p." .. snipe.page
  end
  local seenPage = wideSweep and (snipe.seenPage or {}) or nil
  local nowClk = clk()
  local storeItems = A.store().items
  for _, r in ipairs(type(list) == "table" and list or {}) do
    local key = type(r) == "table" and r.itemKey
    local id = type(key) == "table" and tonumber(key.itemID)
    local low = tonumber(r and r.minPrice)
    local qty = tonumber(r and r.totalQuantity) or 0
    local vKey = id and variantRowKey(key, id)
    if id and not (seenPage and seenPage[vKey]) then
      if seenPage then seenPage[vKey] = true end
      local saved = storeItems[id]
      local name = type(saved) == "table" and saved.name or nil
      if not name and has(C, "GetItemKeyInfo") then
        local info = try(C.GetItemKeyInfo, key)
        name = type(info) == "table" and info.itemName
      end
      if not name then
        name = ns.itemInfo(id) or (not wideSweep and A.nameOf(id) or nil)
      end
      local matches = want and type(name) == "string" and (name:lower() == want or name:lower() == asked)
      if matches then exact = true end
      local suffix = type(key) == "table" and tonumber(key.itemSuffix) or 0
      if low and low > 0 and qty > 0 and suffix ~= 0 then
        local v = #variantRows -- five values a row, no table each
        variantRows[v + 1], variantRows[v + 2], variantRows[v + 3], variantRows[v + 4], variantRows[v + 5] = id, suffix, key.itemLevel or 0, low, qty
      end
      if low and low > 0 and qty > 0 then
        local agg = byItem[id]
        if not agg then
          agg = { name = name, low = low, qty = qty }
          byItem[id] = agg
        else
          agg.low = math.min(agg.low, low)
          agg.qty = agg.qty + qty
          if not agg.name and name then agg.name = name end
        end
        if sniperSearch then
          local inspect = snipe.on and T and (wideSweep or matches)
          if inspect and not (T.live and T.live[id]) and cannotBeDeal(storeItems[id], low, suffix, T) then
            inspect = false
            snipe.skipped = (snipe.skipped or 0) + 1
          end
          local deal = inspect and T.sniperCandidate(id, name, low, qty, suffix ~= 0 and key or nil) or nil
          local seenFalse = snipe.seen and snipe.seen[id]
          if seenFalse and (nowClk - seenFalse.at) >= 45 then
            snipe.seen[id], seenFalse = nil, nil
          end
          local ver = wideSweep and snipe.verifiedAt and snipe.verifiedAt[id]
          if ver and (nowClk - ver.at) >= 25 then
            snipe.verifiedAt[id], ver = nil, nil
          end
          if deal then
            agg.candidate = true
            if not T.isLive(id) and seenFalse and low >= seenFalse.low then
              deal = nil -- skip re-checking known bid-bait on this sweep
            elseif wideSweep and ver and low >= ver.low then
              deal = nil -- already verified within the last 25s: keep advancing pages
            end
          end
          if deal then
            local previous = T.buying[id]
            local at = previous and previous.at or -1
            candidates[#candidates + 1] = { deal = deal, key = key, low = low, at = at }
          end
        end
        n = n + 1
      elseif qty == 0 and matches then
        A.record(id, name, nil, 0)
        if sniperSearch and T then T.clearLiveDeal(id) end
      end
    end
  end
  -- Record aggregated prices per itemID into the price history database so charts, movers,
  -- tooltips and the LIVE ticker update in real time without letting unverified bid-bait overwrite buyouts.
  local fast = type(list) == "table" and #list > 25 or nil
  local toFile = {}
  for id, agg in pairs(byItem) do
    if sniperSearch then
      local seenFalse = snipe.seen and snipe.seen[id]
      if not agg.candidate and not (seenFalse and agg.low <= seenFalse.low)
        and not (T and (T.isLive(id) or T.buying[id])) then
        toFile[#toFile + 1] = id
      end
    else
      A.record(id, agg.name, agg.low, agg.qty)
    end
  end
  -- a sniper page is filed A.SWEEP_SLICE items a frame: a big page in one go hitched the game
  local uncachedIDs, variantsFrom
  local function fileFrom(i)
    local stop = math.min(#toFile, i + A.SWEEP_SLICE - 1)
    local t0 = clock()
    local tNow = now()
    for k = i, stop do
      local id = toFile[k]
      local agg = byItem[id]
      local st0 = storeItems[id]
      if type(st0) == "table" and tonumber(st0.low) == agg.low and tonumber(st0.n) == agg.qty
        and tNow - (tonumber(st0.at) or 0) < A.SNIPE_SAME then
        -- the same listings as the last look: only the time moves (no new version, nothing for the
        -- market lists or deals to redo, no history string rewritten)
        st0.at = tNow
        A.snipeSame = (A.snipeSame or 0) + 1
      else
        A.recordFast = fast
        A.record(id, agg.name, agg.low, agg.qty)
        A.recordFast = nil
      end
      snipe.priced = (snipe.priced or 0) + 1
      local st = storeItems[id]
      if type(st) == "table" and st.vendor == nil then
        if not uncachedIDs then uncachedIDs = {} end
        uncachedIDs[#uncachedIDs + 1] = id
      end
      -- and A.SWEEP_MS of the clock a frame (an item that loads data can take a millisecond)
      if t0 and k < stop and clock() - t0 >= A.SWEEP_MS then stop = k; break end
    end
    if stop < #toFile then
      A.sweepSlices = (A.sweepSlices or 0) + 1
      ns.after(0, function() fileFrom(stop + 1) end)
    else
      if uncachedIDs then ns.after(0.4, function() A.fillVendors(0, uncachedIDs) end) end
      -- each gear variant's own price, after the item is on record, in its own frames (the same
      -- clock budget): in the last filing slice they made it 8-12 ms (2026-12-10)
      if #variantRows > 0 then
        ns.after(0, function() variantsFrom(1) end)
      elseif refreshCard and #toFile > 0 then
        refreshCard()
      end
    end
  end
  function variantsFrom(i)
    local t0 = clock()
    local rows = #variantRows / 5
    local stop = rows
    for k = i, rows do
      local v = (k - 1) * 5
      A.recordVariant(variantRows[v + 1], variantRows[v + 2], variantRows[v + 3], variantRows[v + 4], variantRows[v + 5])
      if t0 and k < rows and clock() - t0 >= A.SWEEP_MS then stop = k; break end
    end
    if stop < rows then
      ns.after(0, function() variantsFrom(stop + 1) end)
    elseif refreshCard then
      refreshCard()
    end
  end
  fileFrom(1)
  if wideSweep and snipe.on then
    local hasMore = has(C, "HasFullBrowseResults") and try(C.HasFullBrowseResults) == false
    if j.sweep and hasMore then
      snipe.moreMode = "sweep"
    elseif j.newest and hasMore and (snipe.page or 1) < A.NEWEST_PAGES then
      snipe.moreMode = "newest"
    else
      snipe.moreMode = nil
    end
  end
  if j.snipe and snipe.on then
    local near = #candidates > 0
    for _, agg in pairs(byItem) do if agg.candidate then near = true end end
    A.noteSnipeResult(j.name, near)
  end
  if #candidates > 0 and snipe.on then
    table.sort(candidates, function(a, b)
      if a.at ~= b.at then return a.at < b.at end
      return a.deal.profit > b.deal.profit
    end)
    local cap, usedID = math.min(#candidates, 6), {}
    for i = 1, #candidates do
      if #snipe.verify >= cap then break end
      local cid = candidates[i].deal.id
      if not usedID[cid] then
        usedID[cid] = true
        snipe.verify[#snipe.verify + 1] = candidates[i]
      end
    end
  end
  searchDone(n, want == nil or exact)
end

local function readClassicSearch()
  local j = job
  if not j or j.kind ~= "search" or j.modern then return end
  local acc = {}
  collect(acc, readClassic, 1, tonumber(try(GetNumAuctionItems, "list")) or 0)
  searchDone(file(acc, false))
end

----------------------------------------------------------------------------
-- What your guide needs, priced
----------------------------------------------------------------------------

-- { { id, name, need, forText, prof } }: your route's buy/collect items and quest items (Vendor.lua's
-- list) and your profession steps' materials (Settings > Vendor > Include profession supplies).
function A.needs()
  local names, extra = {}, {}
  if not ns.db().noProfShop and ns.profSupplies then
    for _, row in ipairs(ns.profSupplies()) do
      local id = A.idFor(row.name)
      if id then names[id] = row.name else extra[#extra + 1] = row end
    end
  end
  local out = {}
  local V = ns.vendor
  for _, w in ipairs(V and V.needs and V.needs(names) or {}) do
    local p = A.price(w.item)
    local name = names[w.item] or (p and p.name) or ns.itemInfo(w.item)
    if type(name) == "string" then
      out[#out + 1] = { id = w.item, name = name, need = w.need, forText = w.forText, prof = names[w.item] ~= nil }
    end
  end
  for _, row in ipairs(extra) do
    local need = row.n - Q.itemCount(row.name)
    if need > 0 then out[#out + 1] = { name = row.name, need = need, forText = Q.plain(row.label), prof = true } end
  end
  return out
end

-- The rows worth showing: profession materials, and route items the auction house has had.
local function pricedNeeds()
  local rows = {}
  for _, w in ipairs(A.needs()) do
    local id = w.id or A.idFor(w.name)
    local p = id and A.price(id)
    if w.prof or (p and (p.n > 0 or p.usual)) or (not p and open and (A.auctionator() or not searched[w.name:lower()])) then
      w.id, w.p = id, p
      rows[#rows + 1] = w
    end
  end
  return rows
end
A.pricedNeeds = pricedNeeds

-- The price line for a row: "12s each, usual 14s" / "none listed, usual 14s" / "searching" / "not seen yet".
local function rowPrice(w)
  local p = w.p
  if not p then
    if open and not ns.db().noAuctionSearch and not A.auctionator() and not searched[w.name:lower()] then return "searching" end
    return A.auctionator() and "not in Auctionator yet" or "not seen yet"
  end
  local s
  if p.source == "Auctionator" then
    return ns.money(p.low) .. " each (Auctionator" .. (p.at and (", " .. A.age(p.at)) or "") .. ")"
  end
  if p.n > 0 and p.low then s = ns.money(p.low) .. " each" else s = "none listed" end
  if p.usual and p.usual ~= p.low then s = s .. ", usual " .. ns.money(p.usual) end
  local t = A.trendText(p)
  if t then s = s .. ", " .. t end
  return s
end
A.rowPrice = rowPrice

local function queueNeeds()
  if ns.db().noAuctionSearch or A.auctionator() then return end
  for _, w in ipairs(A.needs()) do
    local id = w.id or A.idFor(w.name)
    local p = id and A.price(id)
    if not (p and p.at and now() - p.at < A.FRESH) then A.search(w.name) end
  end
  A.pump()
end

----------------------------------------------------------------------------
-- For the Codex tab
----------------------------------------------------------------------------

-- The price to ask each: one copper under the lowest listing, else the usual price.
function A.suggest(id)
  local p = A.price(id)
  if not p then return end
  local price = p.n > 0 and p.low and p.low - 1 or p.usual
  if price and price >= 1 then return price end
end

-- The searches still waiting, and the one running: n, name.
-- A quick refresh's progress (the header buttons: Update, Recheck deals, Reprice bags...):
-- A.startBatch(key) after the click queued its searches; A.batchProgress(key) -> done, total,
-- finished (true once nothing it queued is waiting or running, nor an undercut check).
A.searchCount = 0
local function stampNow() return GetTime and GetTime() or now() end
function A.startBatch(key, extra)
  local waiting = #queue + (job and job.kind == "search" and not (job.snipe or job.newest or job.sweep) and 1 or 0) + (tonumber(extra) or 0)
  A.batch = { key = key, base = A.searchCount, total = waiting, at = stampNow() }
  return A.batch
end
function A.batchProgress(key)
  local b = A.batch
  if not b or b.key ~= key then return end
  local T = ns.auctionTrade
  local checkLeft, checkDone = 0, 0
  if T and T.recheckState then checkDone, checkLeft = T.recheckState() end
  local running = job and job.kind == "search" and not (job.snipe or job.newest or job.sweep)
  local busy = #queue > 0 or running or checkLeft > 0 or (T and T.mine and T.mine.checking)
  local done = math.min(b.total, (A.searchCount - b.base) + checkDone)
  if not busy and not b.doneAt then b.doneAt = stampNow() end
  if b.doneAt and busy then b.doneAt = nil end
  return done, b.total, b.doneAt ~= nil, b.doneAt
end
function A.endBatch() A.batch = nil end

function A.queued()
  return #queue, job and job.kind == "search" and job.name or nil
end
-- Vendor prices for the items the store doesn't know one for, 40 every 0.1 s (a full scan files
-- thousands of items: asking the item cache for all of them at once stutters the game). 0 = the
-- item sells for nothing; an item the cache hasn't loaded is asked again next time.
local filling
-- An item's name: the store's, else the item cache's (kept once it loads), else nil. A page-by-page
-- scan or another addon's scan files items by ID only, so their names come from here.
function A.nameOf(id)
  id = tonumber(id)
  local it = id and A.store().items[id]
  if type(it) == "table" and type(it.name) == "string" and it.name ~= "" then return it.name end
  local name = id and ns.itemInfo(id)
  if type(name) == "string" and name ~= "" then
    if type(it) == "table" then it.name = name end
    if indexFor == A.store() then nameIndex[name:lower()] = id end
    return name
  end
  if id and type(C_Item) == "table" and type(C_Item.RequestLoadItemDataByID) == "function" then
    pcall(C_Item.RequestLoadItemDataByID, id)
  end
end

-- An item's icon without waiting for the item cache (GetItemIconByID knows every item).
function A.iconOf(id)
  id = tonumber(id)
  if not id then return end
  local f = type(C_Item) == "table" and C_Item.GetItemIconByID or GetItemIconByID
  local icon = type(f) == "function" and try(f, id) or nil
  if icon then return icon end
  local _, _, _, _, _, _, _, _, _, path = ns.itemInfo(id)
  return path
end

function A.fillVendors(again, idsList)
  if filling then return end
  local ids = idsList or {}
  if not idsList then
    for id, it in pairs(A.store().items) do
      if type(it) == "table" and (it.vendor == nil or not it.name) then ids[#ids + 1] = id end
    end
  end
  if #ids == 0 then return end
  filling = true
  local k, missing, changed = 0, 0, false
  local function step()
    for _ = 1, 25 do
      k = k + 1
      local id = ids[k]
      if not id then
        filling = nil
        if changed then
          A.version = A.version + 1
          A.recordVersion = A.version
          refreshCard()
        end
        -- items the cache was asked to load: their names come a moment later
        again = (again or 0) + 1
        if missing > 0 and again <= 2 and not snipe.on then ns.after(5, function() A.fillVendors(again) end) end
        return
      end
      local it = A.store().items[id]
      if type(it) == "table" then
        local name, _, q, _, _, _, _, _, _, _, v = ns.itemInfo(id)
        if q ~= nil then it.q = q end
        local nv = A.vendorValue(id, v or it.vendor)
        if nv ~= it.vendor then
          it.vendor, changed = nv, true
          if not A.dirtyFull then A.dirtyIDs[id] = true end
          if not A.dealDirtyFull then A.dealDirtyIDs[id] = true end
        end
        if not it.name then
          if type(name) == "string" and name ~= "" then
            it.name, changed = name, true
            if not A.dirtyFull then A.dirtyIDs[id] = true end
            if not A.dealDirtyFull then A.dealDirtyIDs[id] = true end
            if indexFor == A.store() then nameIndex[name:lower()] = id end
          elseif not snipe.on then
            missing = missing + 1
            A.nameOf(id)
          end
        end
      end
    end
    ns.after(0.12, step)
  end
  step()
end

-- done, total, phase ("reading" / "filing"; nil while the auction house hasn't answered).
function A.fullProgress()
  if job and job.kind == "full" then
    if job.phase == "filing" then return job.filed or 0, job.filing, "filing" end
    return job.done or 0, job.total, job.phase
  end
  if job and job.kind == "paged" then return job.items, nil, "paged", job.pages end
end

local function queueNames(names, front)
  local n = 0
  for i = front and #names or 1, front and 1 or #names, front and -1 or 1 do
    local name = names[i]
    searched[name:lower()] = nil
    local before = #queue
    A.search(name, front)
    if #queue > before then n = n + 1 end
  end
  A.pump()
  if refreshCard then refreshCard() end
  return n
end

-- Searches every item in your bags you could sell whose price is older than 30 minutes.
-- Returns how many it queued.
-- force = every one of them, however fresh (the page Refresh buttons).
function A.scanBags(force)
  if not open then return 0 end
  local names = {}
  local T = ns.auctionTrade
  for _, row in ipairs(T and T.sellable(true, true) or {}) do
    local p = A.price(row.id)
    if force or not (p and not p.source and p.at and now() - p.at < A.FRESH) then names[#names + 1] = row.name end
  end
  return queueNames(names)
end

-- Searches these names again now (the Market and Deals Refresh buttons). Returns how many it queued.
function A.searchNames(names, front)
  if not open then return 0 end
  return queueNames(names or {}, front)
end

-- Searches what your guide needs now, even with Auctionator loaded. Returns how many it queued.
function A.scanNeeds()
  if not open then return 0 end
  local names = {}
  for _, w in ipairs(A.needs()) do names[#names + 1] = w.name end
  return queueNames(names)
end

-- One item now (the Scan page's look-up, or refreshing a single row).
function A.searchNow(name)
  if not open or type(name) ~= "string" or name == "" then return false end
  return queueNames({ name }, true) > 0 or (job and job.kind == "search" and job.name == name) or false
end

-- Drops the searches still waiting (a running one finishes).
function A.stopSearches() queue = {}; if refreshCard then refreshCard() end end

-- The daily values, oldest first: { { day, low, med, last } } (up to A.DAYS).
function A.history(id)
  local it = tonumber(id) and A.store().items[tonumber(id)]
  local out = {}
  if type(it) ~= "table" or type(it.days) ~= "table" then return out end
  local dToday = today()
  local cur = (tonumber(it.n) or 0) > 0 and tonumber(it.low) or nil
  for d, rec in pairs(it.days) do
    if type(d) == "number" and type(rec) == "table" and (rec.low or rec.med) then
      local med = rec.med
      if d == dToday and (cur or rec.last) then
        -- Today's live point reflects the latest sniper/search reading rather than a frozen morning median
        med = cur or rec.last
      end
      out[#out + 1] = { day = d, low = rec.low, med = med, last = rec.last }
    end
  end
  table.sort(out, function(a, b) return a.day < b.day end)
  return out
end

-- An item by link, ID or (part of a) name: id, name.
function A.find(text)
  if type(text) ~= "string" then return end
  text = text:gsub("^%s+", ""):gsub("%s+$", "")
  if text == "" then return end
  local fromLink = linkID(text)
  if fromLink then return fromLink, (text:match("%[(.-)%]")) or ns.itemInfo(fromLink) end
  local id = tonumber(text) or A.idFor(text)
  if id then
    local p = A.price(id)
    return id, (p and p.name) or ns.itemInfo(id) or text
  end
  local lower, best, bestName = text:lower(), nil, nil
  for iid, it in pairs(A.store().items) do
    if type(it) == "table" and type(it.name) == "string" and it.name:lower():find(lower, 1, true)
      and (not bestName or #it.name < #bestName) then
      best, bestName = iid, it.name
    end
  end
  return best, bestName
end

-- The Codex tab redraws when prices change.
-- Prices arrive a search at a time (the sniper: one a second), so the redraws they ask for are
-- folded into one 0.2 s later; a click still redraws at once (AuctionPanel.lua's buttons).
local redrawDue = false
-- (2026-12-10: a page redraw is 5-12 ms; once a second while sniping was a steady stutter)
A.SNIPE_REDRAW, A.SNIPE_REDRAW_MARKET = 2, 3
refreshCard = function()
  if redrawDue or not ns.auctionPanel then return end
  redrawDue = true
  -- the sniper files a page every second or so: one redraw every 2 s (the Market page, the heaviest,
  -- every 3 s) keeps the game smooth; a click still redraws at once
  local P = ns.auctionPanel
  local sniping = snipe.on and #queue == 0
  local delay = A.scanning() and 2
    or (sniping and ((P.page and P.page() == "market") and A.SNIPE_REDRAW_MARKET or A.SNIPE_REDRAW)) or 0.2
  ns.after(delay, function() redrawDue = false; ns.auctionPanel.refresh() end)
end
A.refresh = function() refreshCard() end

----------------------------------------------------------------------------
-- Item tooltips
----------------------------------------------------------------------------

-- The tooltip's price block: { { left, right, lc, rc } } (right nil = one line across).
-- A gold heading with its age, the lowest price now, the usual one, the trend as a coloured
-- percentage with the last days as small bars, what a vendor pays, and a one-line verdict.
-- Shift adds low / median / high and how many were listed.
local GOLD, SOFT, INK = { 1, 0.82, 0 }, { 0.62, 0.62, 0.62 }, { 0.92, 0.88, 0.78 }
local GREEN, RED, ORANGE = { 0.3, 0.9, 0.35 }, { 1, 0.38, 0.32 }, { 1, 0.6, 0.2 }
local BAR = "Interface\\Buttons\\WHITE8X8"

-- Coin icons where the client draws them (the game's own sell price line), else coloured text.
-- Coins as the game's Sell Price line draws them: each amount followed by its coin icon
-- ("42 [silver] 73 [copper]"). Forever's GetCoinTextureString didn't answer (the tooltip showed
-- "37s 1c" text), so the icons are drawn inline here.
local COIN_ICONS = { "Interface\\MoneyFrame\\UI-GoldIcon", "Interface\\MoneyFrame\\UI-SilverIcon", "Interface\\MoneyFrame\\UI-CopperIcon" }
function A.coins(copper)
  copper = math.max(0, math.floor(tonumber(copper) or 0))
  local g, sv, c = math.floor(copper / 10000), math.floor(copper / 100) % 100, copper % 100
  local parts = {}
  local function put(n, i) parts[#parts + 1] = n .. "|T" .. COIN_ICONS[i] .. ":0:0:2:0|t" end
  if g > 0 then put(ns.thousands(g), 1) end
  if sv > 0 then put(sv, 2) end
  if c > 0 or #parts == 0 then put(c, 3) end
  return table.concat(parts, " ")
end

-- The last days as little bars (inline textures, the newest gold): nil with fewer than two days.
-- The tooltip no longer draws it (Michael, 2026-11-27: bars without a scale said nothing); the
-- Market page's charts carry the shape, and the tooltip says the trend and the week's range in words.
function A.sparkline(id, days)
  local hist = A.history(id)
  local from = math.max(1, #hist - (days or 7) + 1)
  local vals = {}
  for i = from, #hist do vals[#vals + 1] = hist[i].med or hist[i].low end
  if #vals < 2 then return end
  local lo, hi = math.huge, 0
  for _, v in ipairs(vals) do lo, hi = math.min(lo, v), math.max(hi, v) end
  local parts, top = {}, 12
  for i, v in ipairs(vals) do
    local h = hi > lo and math.floor(3 + (top - 3) * (v - lo) / (hi - lo) + 0.5) or 7
    local c = i == #vals and { 255, 209, 0 } or { 110, 190, 180 }
    parts[#parts + 1] = string.format("|T%s:%d:4:0:%d:8:8:0:8:0:8:%d:%d:%d|t", BAR, h, math.floor((h - top) / 2), c[1], c[2], c[3])
  end
  return table.concat(parts, " ")
end

-- A small gauge for the tooltip: GAUGE_CELLS cells from lo to hi, the cell holding `mark` taller
-- and gold (cheap end left). Inline textures, so it sits between the two prices on one line.
A.GAUGE_CELLS = 10
function A.gauge(lo, hi, mark)
  local cells = A.GAUGE_CELLS
  local at
  if mark and hi > lo then at = math.max(1, math.min(cells, math.floor((mark - lo) * (cells - 1) / (hi - lo) + 1.5))) end
  local parts = {}
  for i = 1, cells do
    local on = i == at
    local h = on and 12 or 6
    local c = on and { 255, 209, 0 } or { 70, 150, 140 }
    parts[#parts + 1] = string.format("|T%s:%d:%d:0:0:8:8:0:8:0:8:%d:%d:%d|t", BAR, h, on and 4 or 5, c[1], c[2], c[3])
  end
  return table.concat(parts, "")
end

-- The usual price over the last days: lowest and highest daily value, how many days (nil under two).
function A.weekRange(id, days)
  local hist = A.history(id)
  local from = math.max(1, #hist - (days or 7) + 1)
  local lo, hi, n = nil, nil, 0
  for i = from, #hist do
    local v = tonumber(hist[i].med or hist[i].low)
    if v and v > 0 then
      n = n + 1
      lo, hi = math.min(lo or v, v), math.max(hi or v, v)
    end
  end
  if n < 2 then return end
  return lo, hi, n
end

-- An up or down arrow in a colour, as inline text (nil when the client hasn't the art).
local ARROW = { up = "Interface\\Buttons\\Arrow-Up-Up", down = "Interface\\Buttons\\Arrow-Down-Up" }
local function arrow(dir, c)
  local path = ARROW[dir]
  if not (path and ns.art and ns.art.hasFile(path)) then return "" end
  return string.format("|T%s:14:14:0:%d:32:32:0:32:0:32:%d:%d:%d|t ", path, dir == "up" and -3 or 3,
    math.floor(c[1] * 255), math.floor(c[2] * 255), math.floor(c[3] * 255))
end

-- The trend in words: text, colour ("Holding steady", "Rising: 12% over earlier days", "Falling: ...").
function A.trendWords(p)
  if not p or not p.trend then return end
  local t = p.trend
  if math.abs(t) <= 5 then return "Holding steady", SOFT end
  if t > 0 then return arrow("up", GREEN) .. "Rising: " .. t .. "% over earlier days", GREEN end
  return arrow("down", RED) .. "Falling: " .. math.abs(t) .. "% under earlier days", RED
end

-- How the lowest price now stands against the usual one: "5% above usual", "right at usual".
local function againstUsual(low, usual)
  local pct = math.floor((low - usual) * 100 / usual + 0.5)
  if math.abs(pct) <= 2 then return "at its usual price", pct end
  return math.abs(pct) .. "% " .. (pct > 0 and "above" or "under") .. " usual", pct
end

-- The verdict line for an item with a price: text, colour. Concrete, with the numbers it compares
-- (Michael, 2026-12-01: "they pay more than buyers here, who are the buyers?"): the AH is the
-- auction house, and a sale there is counted after its 5% cut.
function A.verdict(p, vendor, coins)
  coins = coins or ns.money
  local low = p.n > 0 and p.low or nil
  if vendor and vendor > 0 and low and vendor >= math.floor(low * 0.95) then
    return "Better to vendor: " .. coins(vendor) .. " vs " .. coins(math.floor(low * 0.95)) .. " AH", RED
  end
  if p.n == 0 then return "None on the AH right now: you can set the price", GOLD end
  if p.usual and p.usual > 0 and p.days and p.days >= 2 and low then
    local words, pct = againstUsual(low, p.usual)
    if pct >= 10 then return "AH price " .. words .. ": a good time to sell", GREEN end
    if pct <= -30 then return "AH price " .. words .. ": cheap to buy, keep yours for later", ORANGE end
    if p.trend and p.trend <= -10 then return "AH price down " .. math.abs(p.trend) .. "% from earlier days: sell soon", ORANGE end
    if pct >= -2 and pct <= 2 then return "AH price " .. words, SOFT end
    return "AH price " .. words .. ": a normal price", SOFT
  end
end

-- Another addon that draws vendor prices in the tooltip (Auctionator, Auctioneer): the Codex
-- leaves its vendor line out then.
function A.otherShowsVendor()
  return A.auctionator() ~= nil or type(_G.AucAdvanced) == "table"
end

-- The tooltip lines, compact (Michael, 2026-12-01): no heading or blank line; the vendor price
-- first, right under the game's Sell Price (as Auctioneer and Auctionator place theirs, and left
-- out while one of them runs), then the auction lines, the first carrying how old the price is.
-- The tooltip already shows a vendor price: the game's "Sell Price" line (only at a vendor and on
-- some compare tooltips), or another addon's "Vendor" line.
function A.tipHasVendorLine(tip)
  local okN, name = pcall(tip.GetName, tip)
  local okL, n = pcall(tip.NumLines, tip)
  if not (okN and type(name) == "string" and okL and tonumber(n)) then return false end
  local sell = (type(SELL_PRICE) == "string" and SELL_PRICE or "Sell Price"):lower()
  for i = 1, n do
    local fs = _G[name .. "TextLeft" .. i]
    local ok, t = pcall(function() return fs and fs:GetText() end)
    if ok and type(t) == "string" then
      local l = t:lower()
      if l:find(sell, 1, true) or l:find("^vendor") then return true end
    end
  end
  return false
end

function A.tooltipLines(id, shift, count, vendorLine)
  -- Styled like the game's own "Sell Price: 2s 50c" line (Michael, 2026-12-01: "quick and clear
  -- instantly"): white, the label then the coins on the left, one fact per line.
  local out = {}
  local p = A.price(id)
  local vendor = A.vendorValue(id, (select(11, ns.itemInfo(id))))
  -- Auctionator draws its own auction and vendor lines: the Codex leaves out the vendor line and,
  -- when the price is Auctionator's, the lowest price; it adds the usual price, the trend and the
  -- verdict from the history (which Auctionator's scans feed too)
  local fromAtor = p and p.source == "Auctionator"
  local WHITE = { 1, 1, 1 }
  local GREY = "|cff9e9e9e"
  local function add(l, lc) out[#out + 1] = { l, nil, lc or WHITE, WHITE } end
  -- the game's Sell Price line already gives the vendor price (for the whole stack), so the
  -- Auction line comes right under it, for the stack too when the tooltip is a bag stack
  count = tonumber(count) or 1
  local function each(c)
    if count > 1 then return A.coins(c * count) .. GREY .. "  (" .. count .. " x " .. ns.money(c) .. ")|r" end
    return A.coins(c)
  end
  -- the vendor price when nothing in the tooltip gives it (Michael, 2026-12-02: gear on the AH, to
  -- see what a replaced piece vendors for)
  if not vendor and p and tonumber(p.vendor) then vendor = tonumber(p.vendor) end
  if vendorLine and vendor and vendor > 0 then add("Vendor: " .. each(vendor)) end
  if p then
    -- the price's age (and where it came from) rides on the first auction line, in grey
    local stamp = A.shortAge(p.at) .. (fromAtor and ", Auctionator" or (p.shared and ", shared" or ""))
    local function stamped(line)
      if not stamp then return line end
      local l = line .. "  " .. GREY .. "(" .. stamp .. ")|r"
      stamp = nil
      return l
    end
    -- one Auction line: the price, the last days' range as a small gauge (the price marked on it),
    -- and the age (Michael, 2026-12-02: no Usual or Last 7 days lines, the verdict says the rest)
    local lo, hi = A.weekRange(id)
    local gauge = ""
    if lo and hi and hi > lo then
      local mark = (not fromAtor and p.n > 0 and p.low) or p.usual
      gauge = A.coins(lo) .. " " .. A.gauge(lo, hi, mark) .. " " .. A.coins(hi)
    end
    -- the price (with its age) on the Auction line, the last days' range on its own line under it
    -- (Michael, 2026-12-02: on one line the tooltip grew too wide)
    -- the age goes on the Range line, right of the gauge (Michael, 2026-12-02), else on Auction
    local function onAuction(line) return gauge ~= "" and line or stamped(line) end
    if fromAtor then -- Auctionator shows the price
    elseif p.n > 0 and p.low then add(onAuction("Auction: " .. each(p.low)))
    else add(onAuction("Auction: none listed")) end
    if gauge ~= "" then add(stamped("Range: " .. gauge)) end
    local v, vc = A.verdict(p, vendor, A.coins)
    if v then
      local dir = p.trend and (p.trend > 5 and "up" or (p.trend < -5 and "down")) or nil
      add((dir and arrow(dir, vc) or "") .. v, vc)
    elseif p.trend then
      local words, c = A.trendWords(p)
      add(stamped("Trend: " .. words), c)
    end
    if shift and p.low and p.n > 0 then
      add("Listed: " .. ns.thousands(p.n) .. ", up to " .. A.coins(p.high or p.low), SOFT)
    end
  elseif shift and not A.auctionator() then
    add("Auction: not seen yet. Scan at the auction house.", SOFT)
  end
  return out
end

-- How many are in the stack the tooltip shows, when it is a bag slot (the owner button knows its
-- bag and slot); nil otherwise.
function A.tipStackCount(tip)
  local ok, owner = pcall(tip.GetOwner, tip)
  if not ok or type(owner) ~= "table" then return nil end
  -- the bag from the button (modern bags) or its ContainerFrameN parent (classic bags); any other
  -- button with an ID (a vendor's, the mail's) isn't a bag slot
  local bag = has(owner, "GetBagID") and select(2, pcall(owner.GetBagID, owner))
  if not bag and has(owner, "GetParent") then
    local par = owner:GetParent()
    local okN, pname = pcall(function() return par and par.GetName and par:GetName() end)
    if okN and type(pname) == "string" and pname:match("^ContainerFrame%d+$") and has(par, "GetID") then
      bag = select(2, pcall(par.GetID, par))
    end
  end
  local slot = has(owner, "GetID") and select(2, pcall(owner.GetID, owner))
  bag, slot = tonumber(bag), tonumber(slot)
  if not (bag and slot) or bag < 0 or bag > 4 then return nil end
  local C = type(C_Container) == "table" and C_Container
  if C and type(C.GetContainerItemInfo) == "function" then
    local okI, info = pcall(C.GetContainerItemInfo, bag, slot)
    if okI and type(info) == "table" then return tonumber(info.stackCount) end
  end
  return nil
end

local hooked = {}
local function annotate(tip, ref)
  if ns.db().noPriceTooltip or not tip then return end
  local _, link = try(tip.GetItem, tip)
  link = link or ref
  local id = linkID(link) or tonumber(link)
  if not id then return end
  local key = tostring(link)
  if tip.codexPriceKey == key then return end
  tip.codexPriceKey = key
  local lines = A.tooltipLines(id, IsShiftKeyDown and IsShiftKeyDown() and true or false, A.tipStackCount(tip),
    not A.tipHasVendorLine(tip))
  if #lines == 0 then return end
  for _, e in ipairs(lines) do
    local l, r, lc, rc = e[1], e[2], e[3], e[4]
    if r and has(tip, "AddDoubleLine") then
      tip:AddDoubleLine(l, r, lc[1], lc[2], lc[3], rc[1], rc[2], rc[3])
    else
      tip:AddLine(r and (l .. "  " .. r) or l, lc[1], lc[2], lc[3])
    end
  end
  if has(tip, "Show") then pcall(tip.Show, tip) end -- resizes it to the new lines
end

local function hookTip(tip)
  if type(tip) ~= "table" or hooked[tip] then return end
  hooked[tip] = true
  local function clear(self) self.codexPriceKey = nil end
  if has(tip, "HookScript") then
    pcall(tip.HookScript, tip, "OnTooltipSetItem", function(self) pcall(ns.perfRun, "Auction.lua tooltip", annotate, self) end)
    pcall(tip.HookScript, tip, "OnTooltipCleared", clear)
    pcall(tip.HookScript, tip, "OnHide", clear)
  end
  if type(hooksecurefunc) == "function" then
    for _, method in ipairs({ "SetBagItem", "SetInventoryItem", "SetHyperlink", "SetLootItem", "SetLootRollItem",
      "SetQuestItem", "SetQuestLogItem", "SetMerchantItem", "SetTradeSkillItem", "SetCraftItem",
      "SetAuctionItem", "SetAuctionSellItem" }) do
      if has(tip, method) then pcall(hooksecurefunc, tip, method, function(self) pcall(ns.perfRun, "Auction.lua tooltip", annotate, self) end) end
    end
  end
end

----------------------------------------------------------------------------
-- Events
----------------------------------------------------------------------------

-- Scan on open (db.auctionAutoScan, Scan page > SETTINGS and the game options): Scan all once the
-- house opens, when the last scan of either kind is A.FULL_COOLDOWN (15 min) old or more. A quick
-- search or a buy in progress holds it back for up to A.AUTO_TRIES tries, A.AUTO_GAP s apart.
A.AUTO_DELAY, A.AUTO_GAP, A.AUTO_TRIES = 2, 2, 8
A.autoScans = 0
function A.autoScanDue()
  local last = A.lastScanAt()
  return not last or now() - last >= A.FULL_COOLDOWN
end
local function autoScan(try)
  if not open or not ns.db().auctionAutoScan or A.scanning() or not A.autoScanDue() then return end
  if A.canScanAll() then
    A.autoScans = A.autoScans + 1
    ns.sayAs("auction", "Scanning the auction house (Scan on open; again in 15 min).")
    A.scanAll()
    if refreshCard then refreshCard() end
  elseif (try or 1) < A.AUTO_TRIES then
    ns.after(A.AUTO_GAP, function() autoScan((try or 1) + 1) end)
  end
end
A.autoScan = autoScan

local function onShow()
  open = true
  queue, searched = {}, {}
  root = (type(AuctionHouseFrame) == "table" and AuctionHouseFrame) or (type(AuctionFrame) == "table" and AuctionFrame) or nil
  A.warm()
  if ns.auctionPanel then ns.auctionPanel.onShow(root) end
  ns.after(1, function() if open then queueNeeds(); refreshCard() end end)
  ns.after(3, function() if open then A.fillVendors() end end)
  ns.after(A.AUTO_DELAY, function() autoScan(1) end)
end

local function onClose()
  open = false
  job, queue = nil, {}
  setSnipeOn(false)
  snipe.pending, snipe.moreMode, snipe.verify = nil, nil, {}
  if ns.auctionPanel then ns.auctionPanel.onClose() end
end

-- Older saved prices into the compact shapes (readings and variants as strings, no "last" on past
-- days, old variants out), a slice of a frame at a time, once a session; it waits while a scan runs.
-- Done item by item, so nothing is lost if the session ends halfway.
A.COMPACT_MS, A.COMPACT_ROWS = 2, 60
local compacting
A.compactStats = { done = 0, changed = 0 }
function A.compactStore()
  if compacting then return end
  local s = A.store()
  local ids = {}
  for id in pairs(s.items) do ids[#ids + 1] = id end
  if #ids == 0 then return end
  compacting = true
  local k, d0, t = 0, today(), now()
  local stats = A.compactStats
  stats.total, stats.done, stats.changed, stats.startedAt = #ids, 0, 0, t
  local step
  local function slice()
    if A.scanning() then return "wait" end
    if A.store() ~= s then return false end -- forgotten meanwhile
    local start, rows = clock(), 0
    while k < #ids do
      k = k + 1
      local it = s.items[ids[k]]
      if type(it) == "table" then
        local changed = false
        if type(it.tk) == "table" then it.tk = ticksToString(it.tk); changed = true end
        if type(it.vars) == "table" then
          for suffix, v in pairs(it.vars) do
            if type(v) == "table" then it.vars[suffix] = writeVariant(v); changed = true end
          end
          pruneVariants(it, t)
        end
        if type(it.days) == "table" then
          for day, rec in pairs(it.days) do
            if day ~= d0 and type(rec) == "table" and rec.last ~= nil then rec.last = nil; changed = true end
          end
        end
        if changed then stats.changed = stats.changed + 1 end
      end
      stats.done = k
      rows = rows + 1
      if start then
        if clock() - start >= A.COMPACT_MS then break end
      elseif rows >= A.COMPACT_ROWS then break end
    end
    return k < #ids
  end
  -- an error stops the pass (said in /codex debug), never the game
  function step()
    local ok, more = pcall(slice)
    if not ok then compacting = nil; stats.error = tostring(more); return end
    if more == "wait" then ns.after(1, step)
    elseif more then ns.after(0, step)
    else compacting = nil; stats.finishedAt = now() end
  end
  step()
end

local events
function ns.startAuction()
  if ns.gold then ns.gold.addSection(10, A.renderGoldSection) end
  if events then return end
  ns.after(20, function() pcall(A.compactStore) end)
  ns.after(30, function() A.warm() end)
  hookTip(GameTooltip)
  hookTip(ItemRefTooltip)
  if type(TooltipDataProcessor) == "table" and has(TooltipDataProcessor, "AddTooltipPostCall")
    and type(Enum) == "table" and type(Enum.TooltipDataType) == "table" then
    pcall(TooltipDataProcessor.AddTooltipPostCall, Enum.TooltipDataType.Item, function(tip, data)
      pcall(ns.perfRun, "Auction.lua tooltip", annotate, tip, data and data.id)
    end)
  end
  events = CreateFrame("Frame")
  for _, ev in ipairs({ "AUCTION_HOUSE_SHOW", "AUCTION_HOUSE_CLOSED", "REPLICATE_ITEM_LIST_UPDATE",
    "AUCTION_HOUSE_BROWSE_RESULTS_UPDATED", "AUCTION_HOUSE_BROWSE_RESULTS_ADDED", "AUCTION_ITEM_LIST_UPDATE",
    "AUCTION_HOUSE_THROTTLED_SYSTEM_READY", "AUCTION_HOUSE_BROWSE_FAILURE", "BAG_UPDATE_DELAYED" }) do
    pcall(events.RegisterEvent, events, ev)
  end
  if ns.perfWatch then ns.perfWatch(events, "Auction.lua") end
  events:SetScript("OnEvent", function(_, event, arg)
    if event == "AUCTION_HOUSE_SHOW" then onShow()
    elseif event == "AUCTION_HOUSE_CLOSED" then onClose()
    elseif not open then return
    elseif event == "REPLICATE_ITEM_LIST_UPDATE" then if job then job.how = job.how or "event" end; readFull()
    elseif event == "AUCTION_HOUSE_BROWSE_RESULTS_UPDATED" then readBrowse()
    elseif event == "AUCTION_HOUSE_BROWSE_RESULTS_ADDED" then
      if job and (job.kind == "paged" or job.morePage) then readBrowse(arg) end
    elseif event == "AUCTION_HOUSE_THROTTLED_SYSTEM_READY" then
      if not job and (#queue > 0 or snipe.on) then ns.after(0.05, A.pump) end
    elseif event == "AUCTION_HOUSE_BROWSE_FAILURE" then
      if job and job.kind == "search" then
        local j = job
        job = nil
        last.search = { name = j.sweep and "page sweep" or (j.newest and "newest listings" or j.name), at = now(), failed = "browse failure" }
        if not (j.snipe or j.newest or j.sweep) then A.searchCount = A.searchCount + 1 end
        finished("search")
        ns.after(SEARCH_GAP, A.pump)
      end
    elseif event == "AUCTION_ITEM_LIST_UPDATE" then
      if job and job.kind == "full" and not job.modern then readFull() else readClassicSearch() end
    elseif event == "BAG_UPDATE_DELAYED" then refreshCard()
    end
  end)
end

function ns.auctionDebugLines()
  local out = {}
  local C = api()
  out[#out + 1] = "auction: " .. (has(C, "ReplicateItems") and "C_AuctionHouse" or type(QueryAuctionItems) == "function"
    and "classic QueryAuctionItems" or "no auction API") .. ", " .. A.count() .. " prices on " .. realm()
    .. ", full scan " .. A.age(A.store().fullAt) .. ", paged scan " .. A.age(A.store().pagedAt) .. (open and ", open" or "")
  local ms = ns.auctionMarket and ns.auctionMarket.memoStats
  out[#out + 1] = "auction load: market lists " .. (ms and (ms.builds .. " built, " .. ms.hits .. " reused") or "n/a")
    .. ", sniper pages split over " .. (A.sweepSlices or 0) .. " extra frames"
  if A.auctionator() then
    out[#out + 1] = "auction: Auctionator loaded, " .. ator.found .. " of " .. ator.reads .. " price reads answered, "
      .. ator.searches .. " searches sent" .. (ator.last and (" (last " .. ator.last .. ")") or "")
      .. ", " .. (ator.filed or 0) .. " prices filed into the history"
  end
  if snipe.on or snipe.checked > 0 then
    out[#out + 1] = "auction sniper: " .. (snipe.on and ("on (" .. A.snipeMode() .. ")") or "off") .. ", " .. #snipe.list .. " watched, " .. snipe.checked
      .. " searches, " .. (snipe.found or 0) .. " deals, " .. (snipe.skipped or 0) .. " rows passed over from the saved prices"
      .. (A.auctionator() and "; the Codex's automatic startup searches are off" or "")
  end
  local cs = A.compactStats
  if cs.total then
    out[#out + 1] = "auction saved prices: compact pass " .. (cs.error and ("stopped: " .. ns.plain(cs.error))
      or cs.finishedAt and "done" or ("at " .. cs.done .. " of " .. cs.total)) .. ", " .. cs.changed .. " items rewritten"
  end
  if last.scanError then out[#out + 1] = "auction scan error: " .. ns.plain(tostring(last.scanError)) end
  if last.stall then out[#out + 1] = "auction scan watchdog: " .. last.stall end
  if last.full then
    out[#out + 1] = "auction " .. (last.full.paged and "paged" or "full") .. " scan: " .. (last.full.failed or (last.full.listings .. " listings, " .. last.full.items .. " items, "
      .. (last.full.frames or 0) .. " frames (" .. (last.full.slow or 0) .. " slow), " .. (last.full.seconds or 0) .. " s"
      .. (last.full.worstSlice and string.format("; longest slice %d ms, game frames %d ms on average, longest %d ms",
        last.full.worstSlice, last.full.avgGap or 0, last.full.worstGap or 0) or "")
      .. (last.full.loads and ("; " .. last.full.loads .. " item data loads") or "")
      .. (last.full.pages and (", " .. last.full.pages .. " pages") or "")
      .. (last.full.passive and ", another addon's scan" or last.full.how and (", answer by " .. last.full.how) or "")))
  end
  if A.store().fullTriedAt then
    out[#out + 1] = "auction full scan last asked for " .. A.age(A.store().fullTriedAt)
      .. (last.instantFailed and last.instantFailed ~= last.full and ("; the last unanswered one: " .. last.instantFailed.failed .. ", " .. A.age(last.instantFailed.at)) or "")
  end
  if job and (job.kind == "full" or job.kind == "paged") then
    local secs = now() - (job.started or now())
    out[#out + 1] = "auction scan running: " .. job.kind .. ", " .. secs .. " s, "
      .. (job.kind == "paged" and (job.pages .. " pages, " .. (job.retries or 0) .. " retries") or ((job.polls or 0) .. " checks, phase " .. tostring(job.phase)))
      .. string.format(", %d rows, %d frames (%d slow), %d rows a slice now, %d restarts",
        job.done or 0, job.frames or 0, job.slow or 0, job.cap or A.CAP_START, job.stalls or 0)
  end
  if last.search then
    out[#out + 1] = "auction search: " .. Q.plain(last.search.name) .. " - " .. (last.search.failed or (last.search.results .. " results"))
  end
  return out
end

----------------------------------------------------------------------------
-- The Gold tab's AUCTION HOUSE card
----------------------------------------------------------------------------

local forgetAt
function A.renderGoldSection(y)
  local U, C = ns.ui, ns.C
  local W = U.W
  local db = ns.db()
  local top = y
  y = y + 10
  local K = ns.art and ns.art.book and ns.art.book.kit
  if K then K.label(U, "AUCTION HOUSE", 14, y, W - 28) else U.T("AUCTION HOUSE", 14, y, W - 28, "label", C.gold) end
  local count, fullAt = A.count(), A.lastScanAt()
  U.T(fullAt and ("Last scan " .. A.age(fullAt)) or "", 14, y, W - 28, "small", C.light, "RIGHT")
  y = y + 22
  if count == 0 and A.auctionator() then
    y = y + U.T("Auctionator is loaded: the Codex reads its prices, and Scan all adds a history of your own for the trend.",
      14, y, W - 28, "small", C.light) + 6
  elseif count == 0 then
    y = y + U.T("No price history yet: open the auction house and press Scan all to start. Prices come from your own scans.",
      14, y, W - 28, "small", C.dim) + 6
  else
    local note = ns.thousands(count) .. (count == 1 and " item" or " items") .. " priced on " .. Q.plain(realm()) .. "."
    if ns.settingsLost then note = note .. " Counting since you logged in: Forever didn't load your saved prices." end
    y = y + U.T(note, 14, y, W - 28, "small", C.light) + 6
  end
  -- what your guide needs, with today's price
  local rows = pricedNeeds()
  if #rows > 0 then
    U.T("FOR YOUR GUIDE", 14, y, W - 28, "small", C.gold)
    y = y + 16
    local total, unknown = 0, 0
    for i, w in ipairs(rows) do
      if i > 8 then break end
      U.T(Q.plain(w.need .. " x " .. w.name), 14, y, 220, "body", C.light)
      U.T(Q.plain(rowPrice(w)), 240, y, W - 254, "small", C.dim)
      local each = w.p and ((w.p.n > 0 and w.p.low) or w.p.usual)
      if each then total = total + each * w.need else unknown = unknown + 1 end
      y = y + 18
    end
    if total > 0 then
      y = y + U.T("About " .. ns.money(total) .. " at the auction house" .. (unknown > 0 and (", " .. unknown .. " not priced yet") or "") .. ".",
        14, y, W - 28, "small", C.light) + 4
    end
    y = y + 4
  end
  -- settings
  local function tick(label, on, flip, tip)
    U.check(label, 14, y, on, function() flip(); U.refresh() end, tip)
    y = y + 24
  end
  tick("Price lines on item tooltips", not db.noPriceTooltip, function() db.noPriceTooltip = not db.noPriceTooltip end,
    "The lowest price seen, the usual price with the last days' range, the vendor price and how the price stands against usual. Hold Shift for how many are listed.")
  tick("Add the Codex tabs to the auction house", not db.noAuctionTabs, function()
    db.noAuctionTabs = not db.noAuctionTabs
    if ns.auctionPanel and open then ns.auctionPanel.onShow(root) end
  end, "Its tabs: Codex, Market, Deals, Shopping, Crafting, Farms, Quick Sell and Scan.")
  tick("Search for my guide's items when I open it", not db.noAuctionSearch, function() db.noAuctionSearch = not db.noAuctionSearch end,
    "Quick searches for what your guide needs, one at a time, when you open the auction house.")
  if A.auctionator() then
    y = y + U.T("With Auctionator loaded the Codex leaves searching to it: use Search in Auctionator on the Codex tab.",
      14, y, W - 28, "small", C.dim) + 6
  end
  if count > 0 then
    local armed = forgetAt and now() - forgetAt < 5
    local b = U.btn(armed and "Click again to forget" or "Forget prices", 14, y + 4, 180, function()
      if forgetAt and now() - forgetAt < 5 then A.forget(); forgetAt = nil else forgetAt = now() end
      U.refresh()
    end, false, "Forget this realm's price history.")
    b.codexLabel = "Forget prices"
    y = y + 34
  end
  y = y + 10
  U.box(0, top, W, y - top, C.panel, C.edge)
  return y + 12
end
