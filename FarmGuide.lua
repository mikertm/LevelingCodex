-- FarmGuide.lua: the gold farms as guides. Where each farm's mobs or nodes spawn (GoldFarmSpots.lua),
-- the arrow led round them as a loop (ns.pointArrowTo with `points`), and the Quests tab's Farms page:
-- the farms for your level with their gold an hour and best drops after the auction cut, each with a
-- page that loads it as navigation. Reads AuctionFarms.lua (GF); draws with the Quests tab's book kit.
local _, ns = ...
local GF = ns.auctionFarms
if not GF then return end

local function try(f, ...) if type(f) ~= "function" then return end; local ok, a, b, c = pcall(f, ...); if ok then return a, b, c end end
local function Q() return ns.quests end

GF.SPOT_REACH = 45 -- yards from a spawn spot before the arrow moves on to the next
GF.QUEST_PAGE = 7  -- farms a page on the Quests tab

function GF.spots(key) return (ns.GOLD_FARM_SPOTS and ns.GOLD_FARM_SPOTS[key]) or {} end

-- A map's name for the farm's spots on it (the game's, else the farm's zone text).
function GF.mapName(map, f)
  local info = type(C_Map) == "table" and try(C_Map.GetMapInfo, map)
  if type(info) == "table" and type(info.name) == "string" and info.name ~= "" then return info.name end
  return f and GF.zoneText(f) or ("map " .. tostring(map))
end

-- The maps a farm's spots are on, in the order they first appear (busiest first per map): your
-- faction's and the contested ones, or every map when none is left (the other faction's farm).
function GF.spotMaps(key)
  local out, seen = {}, {}
  local mine = false
  for _, s in ipairs(GF.spots(key)) do mine = mine or GF.mapOK(s[1]) end
  for _, s in ipairs(GF.spots(key)) do
    if mine and not GF.mapOK(s[1]) then
      -- the other faction's zone: never the way there
    elseif not seen[s[1]] then
      seen[s[1]] = { map = s[1], spots = {}, n = 0 }
      out[#out + 1] = seen[s[1]]
    end
    local m = seen[s[1]]
    if m then
      m.spots[#m.spots + 1] = s
      m.n = m.n + (tonumber(s[4]) or 0)
    end
  end
  return out
end

-- The map to farm: the one you stand on, else the one with the closest spot on your continent,
-- else the first.
function GF.pickMap(key)
  local maps = GF.spotMaps(key)
  if #maps == 0 then return end
  local q = Q()
  local map, x, y
  if q and q.position then map, x, y = q.position() end
  for _, m in ipairs(maps) do if m.map == map then return m end end
  local best, bestD
  if map and x and q and q.worldYards then
    for _, m in ipairs(maps) do
      for _, s in ipairs(m.spots) do
        local d = q.worldYards({ map = map, x = x, y = y }, { map = s[1], x = s[2], y = s[3] })
        if d and (not bestD or d < bestD) then best, bestD = m, d end
      end
    end
  end
  return best or maps[1]
end

-- Which farm the arrow leads round now, or nil.
function GF.guiding()
  local e = ns.questErrand and ns.questErrand()
  return e and e.farm or nil, e
end

-- Lead the arrow, the minimap and the map pin round a farm's spawn spots on one map (`map`, else
-- GF.pickMap), a spot at a time: the closest first, then on in a loop. The same farm again stops.
-- `quiet` says nothing (after a /reload).
function GF.showWay(key, map, quiet)
  local f = GF.find(key)
  if not f then return false end
  if not ns.pointArrowTo then
    ns.sayAs("auction", "the farm guide needs the Quest Codex for its arrow.")
    return false
  end
  local current, e = GF.guiding()
  if current == key and (not map or (e and e.map == map)) then
    ns.pointArrowTo(nil) -- back to your step
    GF.refreshPages()
    return true
  end
  local m
  for _, entry in ipairs(GF.spotMaps(key)) do if entry.map == map then m = entry end end
  m = m or GF.pickMap(key)
  if not m then
    ns.sayAs("auction", "the Codex doesn't know where " .. f.name .. "'s spawns are.")
    return false
  end
  local points = {}
  for _, s in ipairs(m.spots) do points[#points + 1] = { s[2], s[3] } end
  local zone = GF.mapName(m.map, f)
  local place = { name = f.name, map = m.map, x = points[1][1], y = points[1][2], zone = zone, points = points,
    reach = GF.SPOT_REACH, stay = true, farm = key, label = f.name,
    hint = #points > 1 and (" (" .. #points .. " spawn spots in a loop)") or nil,
    back = " Pick it again to go back to your step." }
  ns.pointArrowTo(place, f.kind == "mobs" and "gold farm" or "gathering loop", quiet)
  GF.refreshPages()
  return true
end

-- The farm the arrow leads round is kept per character, so a /reload or a short break doesn't lose
-- it: taken up again quietly when you were gone under GF.WAY_KEEP seconds, or while a farm run is
-- still being timed. (QuestGuide.lua calls this at every change of the side trip.)
GF.WAY_KEEP = 1800

function ns.farmWayChanged(e)
  ns.charDB().farmWay = e and { key = e.farm, map = e.map, at = time() } or nil
end

function GF.restoreWay()
  local saved = ns.charDB().farmWay
  if type(saved) ~= "table" or not ns.pointArrowTo or (ns.questErrand and ns.questErrand()) then return false end
  local run = ns.charDB().farmRun
  local gone = time() - (tonumber(saved.at) or 0)
  local f = GF.find(saved.key)
  local q = Q()
  if not f or not (q and q.guideEnabled and q.guideEnabled())
    or (gone > GF.WAY_KEEP and not (type(run) == "table" and run.key == saved.key)) then
    ns.charDB().farmWay = nil
    return false
  end
  return GF.showWay(f.key, saved.map, true)
end

function GF.stopWay()
  local current, e = GF.guiding()
  if not current then return false end
  ns.pointArrowTo(nil)
  GF.refreshPages()
  return true
end

function GF.refreshPages()
  local P = ns.auctionPanel
  if P and P.shown and P.shown() and P.page and P.page() == "farms" and P.refresh then P.refresh() end
  if ns.refreshTab then ns.refreshTab("quests") end
end

----------------------------------------------------------------------------
-- Quests > Farms
----------------------------------------------------------------------------
local view = { key = nil, scope = "level", kind = "all", page = 1 }
GF.questView = view

function GF.questOpen() view.key, view.page = nil, 1 end

local function itemIcon(id)
  local a = ns.auction
  return (id and a and a.iconOf and a.iconOf(id)) or "INV_Misc_QuestionMark"
end

local KIND_ICON = { mobs = "Ability_DualWield", ore = "Trade_Mining", herbs = "Trade_Herbalism", fish = "Trade_Fishing" }

local function farmIcon(f, r)
  for _, d in ipairs(r.drops) do if d.id then return itemIcon(d.id) end end
  return "Interface\\Icons\\" .. (KIND_ICON[f.kind] or "INV_Misc_Coin_02")
end

-- The drops worth most an hour after the cut, as "Name 1g 2s" parts.
local function bestDrops(r, n)
  local list = {}
  for _, d in ipairs(r.drops) do if d.total and d.total > 0 then list[#list + 1] = d end end
  table.sort(list, function(a, b) return a.total > b.total end)
  local out = {}
  for i = 1, math.min(n, #list) do out[#out + 1] = list[i].name .. " " .. ns.money(list[i].total) end
  return out, list
end

local function oneLine(h, fs)
  if fs and fs.SetWordWrap then fs:SetWordWrap(false) end
  return h, fs
end

local function farmList(U, W, K, C, y)
  local rows, info = GF.rows({ scope = view.scope, kind = view.kind })
  local guiding = GF.guiding()
  y = y + U.segments(0, y, W / 2 - 6, { "Your level", "All levels" }, view.scope == "all" and 2 or 1, function(i)
    view.scope, view.page = i == 2 and "all" or "level", 1; U.refreshTop()
  end) + 0
  local kinds = { "all", "mobs", "gather" }
  local lit = 1
  for i, k in ipairs(kinds) do if view.kind == k then lit = i end end
  U.segments(W / 2 + 6, y - 24, W / 2 - 6, { "All", "Mobs", "Gathering" }, lit, function(i)
    view.kind, view.page = kinds[i], 1; U.refreshTop()
  end)
  y = y + 10
  if guiding then
    local f = GF.find(guiding)
    if f then
      U.box(0, y, W, 40, C.panel, C.accent)
      U.T("THE ARROW LEADS YOU ROUND", 14, y + 6, W - 150, "label", C.gold)
      U.T(f.name .. "  -  " .. GF.zoneText(f), 14, y + 20, W - 150, "small", C.light)
      local b = U.btn("Stop", W - 124, y + 7, 110, function() GF.stopWay() end)
      b.codexLabel = "Stop farm guide"
      y = y + 48
    end
  end
  U.T("Gold an hour uses your auction prices after the 5% cut, plus coin and vendor loot. Pick a farm to see its drops and load it as navigation.",
    0, y, W, "small", C.dim)
  y = y + 30
  if #rows == 0 then
    U.box(0, y, W, 56, C.panel, C.edgeSoft)
    U.T(view.scope == "level" and "No farm suits your level yet." or "No farms of this kind.", 14, y + 12, W - 28, "body", C.light)
    U.T(GF.startText():gsub("^k", "K") .. "; gathering loops need the profession.", 14, y + 30, W - 28, "small", C.dim)
    return y + 64
  end
  local pages = math.max(1, math.ceil(#rows / GF.QUEST_PAGE))
  view.page = math.min(math.max(1, view.page), pages)
  local first = (view.page - 1) * GF.QUEST_PAGE + 1
  local top = rows[1].r.perHour
  for i = first, math.min(#rows, first + GF.QUEST_PAGE - 1) do
    local row = rows[i]
    local f, r = row.f, row.r
    local h = 54
    local dim = r.needs or not row.fits
    if ns.art.kit() then
      U.slice(0, y, W, h, "slot", nil, "border", -2)
      if guiding == f.key then U.rect(3, y + 3, 3, h - 6, C.gold, "border", 1) end
      K.seal(U, farmIcon(f, r), 11, y + 13, 28)
    else
      U.rect(0, y, W, h, i % 2 == 0 and C.panel or C.wash)
      U.rect(0, y + h - 1, W, 1, C.edgeSoft, "border")
      if guiding == f.key then U.rect(0, y, 3, h, C.gold, "border", 1) end
      K.glyph(U, farmIcon(f, r), 10, y + 9, 26)
    end
    oneLine(U.T(i .. ". " .. f.name, 46, y + 6, W - 250, "body", dim and C.dim or C.light))
    local fit = GF.fitText(f)
    oneLine(U.T(GF.zoneText(f) .. "  -  levels " .. f.lo .. "-" .. f.hi .. "  -  " .. (r.needs or fit), 46, y + 22, W - 250, "small", C.dim))
    local best = bestDrops(r, 2)
    oneLine(U.T(#best > 0 and ("Best: " .. table.concat(best, ", ") .. " an hour") or "No drop prices yet: scan the auction house",
      46, y + 36, W - 190, "small", #best > 0 and C.light or C.dim))
    U.T(r.perHour > 0 and ns.money(r.perHour) or "-", W - 196, y + 8, 170, "body", r.perHour > 0 and C.gold or C.dim, "RIGHT")
    U.T(guiding == f.key and "guiding you there" or "an hour", W - 196, y + 24, 170, "small", guiding == f.key and C.accent or C.dim, "RIGHT")
    if top and top > 0 and r.perHour > 0 then K.bar(U, W - 120, y + 40, 94, r.perHour, top, C.gold) end
    U.chev(W - 18, y + 18, 12, C.gold)
    U.hit(0, y, W, h, f.name, f.where .. ".", function() view.key = f.key; U.refreshTop(); U.scrollTo(0) end, "Farm guide " .. f.name)
    y = y + h + (ns.art.kit() and 5 or 2)
  end
  if pages > 1 then
    y = y + 6
    if view.page > 1 then U.btn("<", 0, y, 28, function() view.page = view.page - 1; U.refreshTop() end).codexLabel = "Previous farms" end
    U.T("Page " .. view.page .. " / " .. pages, 36, y + 5, W - 72, "small", C.dim, "CENTER")
    if view.page < pages then U.btn(">", W - 28, y, 28, function() view.page = view.page + 1; U.refreshTop() end).codexLabel = "Next farms" end
    y = y + 30
  end
  if info.unpriced > 0 then
    y = y + 4 + U.T(info.unpriced .. (info.unpriced == 1 and " farm has" or " farms have")
      .. " items without a price: the auction house's Farms tab has Check prices.", 0, y + 4, W, "small", C.dim)
  end
  return y + 8
end

local function farmPage(U, W, K, C, y, f)
  local r = GF.rate(f)
  local guiding, e = GF.guiding()
  local here = guiding == f.key
  -- what it is and what it pays, on one card with the land's engraving at the right
  local fit, fk = GF.fitText(f)
  local gold, pw = C.gold, 232
  local land = ns.journey and ns.journey.landPlate
  local art = land and W >= 520 and ns.art.book.plate(U, land(GF.mapName((GF.spotMaps(f.key)[1] or {}).map, f)) or "road",
    W - pw - 8, y + 8, pw, { gold[1], gold[2], gold[3], 0.8 }, "border", 0)
  local tw = art and W - pw - 44 or W - 32
  local cy = y + 14
  cy = cy + U.T(fit .. "  -  levels " .. f.lo .. "-" .. f.hi .. "  -  " .. GF.zoneText(f), 16, cy, tw, "small",
    (fk == "good" and C.green) or (fk == "hard" and gold) or C.light) + 8
  cy = cy + U.T(r.perHour > 0 and ns.money(r.perHour) or "no prices yet", 16, cy, tw, "head", r.perHour > 0 and gold or C.dim) + 3
  cy = cy + K.label(U, "GOLD AN HOUR, AFTER THE AUCTION CUT", 16, cy, tw, C.dim) + 6
  local parts = {}
  for _, s in ipairs(GF.sources(r)) do parts[#parts + 1] = s[1] .. " " .. ns.money(s[2]) end
  cy = cy + U.T(#parts > 0 and table.concat(parts, "  -  ") or "Scan the auction house to price the drops.", 16, cy, tw, "small", C.light) + 6
  cy = cy + U.T(f.where .. "." .. (f.note and (" " .. f.note) or ""), 16, cy, tw, "small", C.dim) + 6
  if r.needs then cy = cy + U.T(r.needs .. ": the figures are what it pays once you have it.", 16, cy, tw, "small", gold) + 6 end
  cy = math.max(cy + 8, y + (art and pw / 2 + 16 or 0))
  U.box(0, y, W, cy - y, C.panel, C.edgeSoft)
  cy = cy + 10
  -- load it
  local fig = GF.runFigures()
  local timing = fig and fig.key == f.key
  local list = {
    { here and "Stop guiding" or "Guide me there", function() GF.showWay(f.key) end, not here,
      here and "The arrow goes back to your quest step." or "The arrow, minimap and map pin lead you to the spawns, then round them in a loop.",
      here and "Stop farm guide" or "Load farm " .. f.name },
    { timing and "Stop run" or "Start run", function() if timing then GF.stopRun() else GF.startRun(f.key) end; U.refreshTop() end,
      false, timing and "Ends the run and keeps it in this farm's record." or "Times what this farm really pays you: the loot and coin as they come in. It starts by itself when you get there.",
      timing and "Stop farm run" or "Start farm run" },
  }
  cy = cy + K.actions(U, W, cy, list) + 4
  if here and e then
    cy = cy + U.T("Guiding you round " .. #(e.points or {}) .. " spawn spots in " .. GF.mapName(e.map, f) .. ".", 0, cy, W, "small", C.accent) + 4
  end
  if timing then
    cy = cy + U.T(fig.waiting and "The run starts by itself when you get there." or "Timing: " .. math.floor(fig.seconds / 60) .. " min, " .. ns.money(math.max(0, fig.value))
      .. (fig.perHour and (", about " .. ns.money(math.max(0, fig.perHour)) .. " an hour") or "") .. ".", 0, cy, W, "small", C.gold) + 4
  end
  cy = cy + 8
  -- best drops after the cut
  K.label(U, "BEST DROPS AFTER THE CUT", 0, cy, W)
  cy = cy + 20
  local _, sorted = bestDrops(r, 99)
  local unpriced = {}
  for _, d in ipairs(r.drops) do if not d.total then unpriced[#unpriced + 1] = d end end
  local function dropRow(name, id, units, each, total, how, needs)
    U.rect(0, cy, W, 30, C.wash)
    local ic = U.icon(itemIcon(id), 6, cy + 4, 22, name,
      (each and (ns.money(each) .. " each after the cut" .. (how == "vendor" and " (a vendor pays more)" or "")) or "No price yet"))
    ic.codexLabel = "Drop " .. name
    U.T(name .. (needs and (" (" .. needs .. ")") or ""), 36, cy + 8, W - 330, "body", total and C.light or C.dim)
    U.T(units and (GF.unitText(units) .. " an hour") or "", W - 290, cy + 9, 90, "small", C.dim, "RIGHT")
    U.T(each and (ns.money(each) .. " each") or "no price", W - 196, cy + 9, 90, "small", C.dim, "RIGHT")
    U.T(total and ns.money(total) or "-", W - 100, cy + 8, 92, "body", total and C.gold or C.dim, "RIGHT")
    cy = cy + 32
  end
  for _, d in ipairs(sorted) do dropRow(d.name, d.id, d.units, d.each, d.total, d.how) end
  for _, d in ipairs(unpriced) do dropRow(d.name, d.id, d.units, d.each, nil, d.how, d.needs and ("skill " .. d.needs)) end
  if r.skin then
    local s = r.skin
    for _, it in ipairs(s.items) do
      dropRow(it.name, it.id, it.units, it.each, s.have and it.total or nil, it.how, s.have and (s.share < 1 and ("skinned, to level " .. s.top) or "skinned") or ("Skinning " .. s.skill))
    end
  end
  if (r.coin or 0) > 0 then
    U.T((f.coin and "Coin, greys and other loot sold to a vendor: about " or "Greys and other loot sold to a vendor: about ")
      .. ns.money(r.coin) .. " an hour.", 0, cy + 2, W, "small", C.dim)
    cy = cy + 20
  end
  cy = cy + 8
  -- where they spawn
  local maps = GF.spotMaps(f.key)
  K.label(U, f.kind == "mobs" and "WHERE THE MOBS ARE" or f.kind == "fish" and "WHERE THE SCHOOLS ARE" or "WHERE THE NODES ARE", 0, cy, W)
  cy = cy + 20
  if #maps == 0 then
    cy = cy + U.T("The Codex has no spawn spots for this farm.", 0, cy, W, "small", C.dim) + 6
  end
  for _, m in ipairs(maps) do
    local name = GF.mapName(m.map, f)
    local on = here and e and e.map == m.map
    local coords = {}
    for _, s in ipairs(m.spots) do coords[#coords + 1] = string.format("%.0f, %.0f", s[2], s[3]) end
    U.rect(0, cy, W, 34, on and C.panel or C.wash)
    if on then U.rect(0, cy, 3, 34, C.gold, "border", 1) end
    U.T(name .. "  -  " .. #m.spots .. (#m.spots == 1 and " spot" or " spots") .. ", " .. m.n .. " spawns", 12, cy + 3, W - 150, "body", C.light)
    U.T(table.concat(coords, "  /  "), 12, cy + 19, W - 150, "small", C.dim)
    if #maps > 1 then
      local b = U.btn(on and "Guiding" or "Go here", W - 120, cy + 5, 112, function() GF.showWay(f.key, m.map) end, on)
      b.codexLabel = "Farm zone " .. name
    end
    cy = cy + 36
  end
  cy = cy + 6
  local rec = GF.record(f.key)
  if rec then
    K.label(U, "YOUR RUNS", 0, cy, W)
    cy = cy + 20
    cy = cy + U.T(ns.money(math.max(0, rec.perHour)) .. " an hour over " .. rec.runs .. (rec.runs == 1 and " run" or " runs")
      .. ", best " .. ns.money(math.max(0, tonumber(rec.best) or 0)) .. " an hour.", 0, cy, W, "small", C.light) + 6
  end
  return cy + 8
end

-- Quests > Farms. Returns the page's height.
function GF.questBoard(U, W)
  local K = ns.art.book.kit
  local C = ns.C
  local f = view.key and GF.find(view.key)
  if not f then view.key = nil end
  local guiding = GF.guiding()
  if f then
    local y = K.header(U, W, "GOLD FARM", f.name, "All farms", function() view.key = nil; U.refreshTop() end,
      guiding == f.key and "Guiding" or nil)
    return farmPage(U, W, K, C, y, f)
  end
  local L = tonumber((try(UnitLevel, "player"))) or 1
  local y = K.header(U, W, "GOLD FARMS", view.scope == "all" and "Farms for every level" or ("Farms for level " .. L))
  return farmList(U, W, K, C, y)
end

-- The farm a typed name means: its key or a word of its name before a piece of one ("roc" = the Rocs,
-- not the Blackrock orcs), then its zone or drops; your faction's and your level's first.
function GF.search(text)
  local want = (text or ""):lower()
  if want == "" then return end
  local word = want:gsub("%p", "%%%0")
  local best, bestScore
  for _, f in ipairs(ns.GOLD_FARMS or {}) do
    local name = " " .. f.name:lower()
    local score
    if f.key == want or name == " " .. want then score = 100
    elseif name:find("%f[%w]" .. word .. "s?%f[%W]") then score = 90
    elseif name:find("%f[%w]" .. word) then score = 70
    elseif name:find(want, 1, true) or f.key:find(want, 1, true) then score = 40
    elseif GF.zoneText(f):lower():find(want, 1, true) or f.where:lower():find(want, 1, true) then score = 30
    else
      for _, d in ipairs(f.drops) do if d[1]:lower():find(want, 1, true) then score = 20 end end
    end
    if score then
      if not GF.factionOK(f) then score = score - 60 end
      if GF.fits(f) then score = score + 5 end
      if not bestScore or score > bestScore then best, bestScore = f, score end
    end
  end
  return best
end

function GF.wayslash(rest)
  rest = (rest or ""):gsub("^%s+", ""):gsub("%s+$", "")
  if rest == "" then
    local current = GF.guiding()
    if current then GF.stopWay(); return end
    local _, info = GF.rows({ scope = "level", kind = "all" })
    if info.best then GF.showWay(info.best.f.key)
    else ns.sayAs("auction", "no farm suits your level yet: see Quests > Farms.") end
    return
  end
  local f = GF.search(rest)
  if f then GF.showWay(f.key); return end
  ns.sayAs("auction", "no farm called " .. rest .. ": see Quests > Farms.")
end
