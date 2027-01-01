-- QuestRoads.lua: the ways between zones on foot. Mountains close most zone borders, so a straight
-- line to a step two zones away runs into a cliff. Each pass below is a tunnel, bridge, gate or road
-- where two zones meet; from any zone the guide works out which passes lead to any other, the arrow
-- points at the next one (Quests.lua's Q.destination), and trips are timed along them
-- (QuestTravel.lua). Rides (boats, trams, zeppelins) are the routes' own `roadTo` entries.
local _, ns = ...
local Q = ns.quests

local M = { durotar = 1411, mulgore = 1412, barrens = 1413, alterac = 1416, arathi = 1417, badlands = 1418,
  blasted = 1419, tirisfal = 1420, silverpine = 1421, wpl = 1422, epl = 1423, hillsbrad = 1424,
  hinterlands = 1425, dunMorogh = 1426, gorge = 1427, steppes = 1428, elwynn = 1429, deadwind = 1430,
  duskwood = 1431, lochModan = 1432, redridge = 1433, stv = 1434, swamp = 1435, westfall = 1436,
  wetlands = 1437, teldrassil = 1438, darkshore = 1439, ashenvale = 1440, needles = 1441,
  stonetalon = 1442, desolace = 1443, feralas = 1444, dustwallow = 1445, tanaris = 1446, azshara = 1447,
  felwood = 1448, ungoro = 1449, moonglade = 1450, silithus = 1451, winterspring = 1452,
  stormwind = 1453, orgrimmar = 1454, ironforge = 1455, thunderBluff = 1456, darnassus = 1457,
  undercity = 1458, hyjal = 2482, ruttheran = -1438, riverglades = 2548, shendralas = 2652 }

-- Places cut off from the rest of their zone's map, as zones of their own: { map, west, north, east,
-- south }. Rut'theran Village lies under Teldrassil's crown and only Darnassus's portal reaches it.
local REGIONS = { [M.ruttheran] = { M.teldrassil, 45, 85, 70, 100 } }
local regionsOn = { [M.teldrassil] = { M.ruttheran } }

-- { zone, x, y, zone, x, y, the way into the second, the way back into the first, open }
-- The two spots are the pass's two ends, each on its own zone's map (nil = one spot for both). `open`
-- = a border you can also cross beside the road, so the road only counts when it isn't a long way round.
-- A tenth value = a portal: no distance between its ends.
local PASSES = {
  -- Eastern Kingdoms, south
  { M.stormwind, 69.2, 82.7, M.elwynn, 32.0, 49.2, "Leave Stormwind by the front gate", "Take the road into Stormwind" },
  { M.elwynn, 21.0, 79.6, M.westfall, nil, nil, "Take the west road across the bridge into Westfall", "Cross the bridge north-east into Elwynn Forest", true },
  { M.elwynn, 95.0, 72.0, M.redridge, nil, nil, "Take the east road into Redridge", "Take the road west into Elwynn Forest" },
  { M.redridge, 1.5, 90.0, M.duskwood, nil, nil, "Take the road south from Three Corners across the bridge into Duskwood", "Take the north-east road across the bridge into Redridge" },
  { M.redridge, 19.3, 16.4, M.steppes, nil, nil, "Take the north road out of Redridge into the Burning Steppes", "Take the south pass down into Redridge" },
  { M.redridge, 76.0, 35.5, M.riverglades, nil, nil, "Take the hill path east of Galadell Valley into the Riverglades", "Take the hill path west into Redridge" },
  { M.westfall, 68.0, 63.0, M.duskwood, nil, nil, "Take the east bridge into Duskwood", "Take the west road across the bridge into Westfall", true },
  { M.duskwood, 44.7, 87.5, M.stv, 40.6, 3.5, "Follow the road south into Stranglethorn", "Follow the road north into Duskwood" },
  { M.duskwood, 87.7, 41.1, M.deadwind, nil, nil, "Take the east road out of Darkshire into Deadwind Pass", "Take the road west into Duskwood" },
  { M.deadwind, 60.5, 41.4, M.swamp, nil, nil, "Follow the road east into the Swamp of Sorrows", "Take the west road into Deadwind Pass" },
  { M.swamp, 34.2, 66.4, M.blasted, 52.7, 3.1, "Take the road south into the Blasted Lands", "Ride north along the road into the Swamp of Sorrows" },
  { M.swamp, 72.47, 3.46, M.riverglades, nil, nil, "Follow the northeast Swamp shore into the Riverglades", "Follow the shore south into the Swamp of Sorrows" },
  -- through Blackrock Mountain and the gorge to the north
  { M.steppes, 28.4, 17.3, M.gorge, 34.8, 84.0, "Go through Blackrock Mountain into the Searing Gorge", "Go through Blackrock Mountain into the Burning Steppes" },
  { M.gorge, 70.0, 54.0, M.badlands, 5.0, 61.0, "Take the east pass into the Badlands", "Take the west pass into the Searing Gorge" },
  { M.lochModan, 47.2, 79.0, M.badlands, nil, nil, "Take the south road out of Loch Modan into the Badlands", "Take the road north into Loch Modan" },
  { M.dunMorogh, 86.28, 48.81, M.lochModan, 22.07, 73.13, "Take the tunnel at South Gate Outpost into Loch Modan", "Take the tunnel at the Valley of Kings into Dun Morogh" },
  { M.ironforge, 14.9, 87.1, M.dunMorogh, nil, nil, "Leave Ironforge by the front gate", "Take the road up into Ironforge" },
  { M.lochModan, 25.44, 10.38, M.wetlands, nil, nil, "Take the north road through Dun Algaz into the Wetlands", "Take the road south through Dun Algaz into Loch Modan" },
  { M.wetlands, 50.2, 13.6, M.arathi, 43.4, 92.1, "Cross Thandol Span north into Arathi", "Cross Thandol Span south into the Wetlands" },
  -- north
  { M.hillsbrad, 83.5, 57.2, M.arathi, nil, nil, "Take the east road out of Hillsbrad into Arathi", "Take the west road into Hillsbrad" },
  { M.hillsbrad, 54.6, 40.9, M.alterac, nil, nil, "Climb the north road into the Alterac Mountains", "Ride south out of the hills into Hillsbrad", true },
  { M.hillsbrad, 86.4, 32.0, M.hinterlands, nil, nil, "Take the northeast pass into the Hinterlands", "Take the west pass down into Hillsbrad" },
  { M.hillsbrad, 13.5, 44.5, M.silverpine, nil, nil, "Take the west road into Silverpine Forest", "Take the south-east road into Hillsbrad" },
  { M.alterac, 80.0, 32.0, M.wpl, nil, nil, "Take the north-east road past Strahnbrad into the Western Plaguelands", "Take the road south past Chillwind Camp into Alterac" },
  { M.hinterlands, 20.0, 48.0, M.wpl, 65.0, 86.0, "Take the Plaguemist Ravine path north into the Western Plaguelands", "Take the Plaguemist Ravine path south into the Hinterlands" },
  { M.wpl, 69.4, 49.6, M.epl, nil, nil, "Take the east road into the Eastern Plaguelands", "Ride west along the road into the Western Plaguelands" },
  { M.tirisfal, 83.0, 70.0, M.wpl, 26.5, 56.0, "Take the east road past the Bulwark into the Western Plaguelands", "Ride west past the Bulwark into Tirisfal Glades" },
  { M.tirisfal, 53.2, 75.8, M.silverpine, nil, nil, "Follow the road south into Silverpine Forest", "Follow the road north into Tirisfal Glades" },
  { M.tirisfal, 61.9, 64.9, M.undercity, nil, nil, "Go into the ruins of Lordaeron and take the elevator down", "Take the elevator up and leave through the ruins of Lordaeron" },
  -- Kalimdor, north
  { M.darnassus, 82.0, 36.0, M.teldrassil, 35.91, 54.35, "Leave Darnassus by the east gate", "Cross the bridge into Darnassus" },
  { M.darnassus, 30.3, 41.4, M.ruttheran, 55.9, 89.5, "Take the portal in the Temple Gardens down to Rut'theran Village", "Take the portal up into Darnassus", nil, true },
  { M.darkshore, 43.05, 93.5, M.ashenvale, nil, nil, "Follow the south road into Ashenvale", "Follow the road north into Darkshore" },
  { M.ashenvale, 42.27, 71.09, M.stonetalon, 78.3, 42.5, "Walk through Talondeep Path to Stonetalon", "Return through Talondeep Path to Ashenvale" },
  { M.ashenvale, 55.6, 18.6, M.felwood, nil, nil, "Take the north road out of Ashenvale into Felwood", "Take the road south into Ashenvale" },
  { M.ashenvale, 94.6, 47.8, M.azshara, nil, nil, "Take the east road out of Ashenvale into Azshara", "Take the west road into Ashenvale" },
  { M.felwood, 64.6, 8.2, M.winterspring, 27.8, 34.6, "Go through Timbermaw Hold to Winterspring", "Go back through Timbermaw Hold into Felwood" },
  { M.felwood, 64.6, 8.2, M.moonglade, 35.8, 71.9, "Go through Timbermaw Hold and take the Moonglade tunnel", "Take the tunnel back through Timbermaw Hold into Felwood" },
  { M.winterspring, 27.8, 34.6, M.moonglade, 35.8, 71.9, "Go into Timbermaw Hold and take the Moonglade tunnel", "Take the tunnel back through Timbermaw Hold into Winterspring" },
  { M.winterspring, 51.0, 83.5, M.hyjal, 86.7, 74.3, "Take the Darkwhisper Gorge tunnel into Mount Hyjal", "Take the eastern tunnel back to Winterspring" },
  -- middle
  { M.barrens, 48.12, 5.42, M.ashenvale, nil, nil, "Go north past the Mor'shan Rampart into Ashenvale", "Take the south road past the Mor'shan Rampart into the Barrens" },
  { M.barrens, 63.3, 19.3, M.durotar, 34.6, 42.6, "Cross the Southfury bridge into Durotar", "Cross the Southfury bridge into the Barrens", true },
  { M.orgrimmar, 49.3, 94.5, M.durotar, 45.5, 12.2, "Leave Orgrimmar by the south gate", "Go into Orgrimmar by the south gate" },
  { M.barrens, 41.0, 58.5, M.mulgore, 65.1, 63.6, "Take the west road into Mulgore", "Take the east road into the Barrens" },
  { M.mulgore, 37.3, 38.4, M.thunderBluff, 35.33, 63.32, "Ride the lift up to Thunder Bluff", "Ride the lift down to Mulgore" },
  { M.barrens, 35.26, 27.88, M.stonetalon, 80.6, 90.0, "Take the western pass into Stonetalon", "Take the pass down into the Barrens" },
  { M.barrens, 56.4, 63.6, M.dustwallow, nil, nil, "Take the east road out of the Barrens into Dustwallow", "Take the road west into the Barrens" },
  { M.mulgore, 31.79, 22.56, M.desolace, 77.87, 38.08, "Take the path west from Skywatcher Plateau down into Desolace", "Take the path up to Skywatcher Plateau in Mulgore" },
  { M.stonetalon, 29.2, 90.5, M.desolace, nil, nil, "Take the south road out of Stonetalon into Desolace", "Take the north road into Stonetalon" },
  { M.desolace, 43.9, 95.6, M.feralas, 44.9, 1.6, "Follow the road south out of Desolace into Feralas", "Follow the road north into Desolace" },
  { M.desolace, 58.6, 88.8, M.shendralas, nil, nil, "Go through the Valley of Bones into Shen'dralas", "Go back through the Valley of Bones into Desolace", true },
  -- south
  { M.barrens, 44.4, 91.5, M.needles, nil, nil, "Take the Great Lift down into Thousand Needles", "Take the Great Lift up into the Barrens" },
  { M.needles, 8.0, 11.0, M.feralas, 89.6, 41.5, "Take the west road into Feralas", "Take the east road into Thousand Needles" },
  { M.needles, 75.5, 96.9, M.tanaris, 51.3, 20.3, "Follow the Shimmering Flats road south into Tanaris", "Ride north out of Gadgetzan into the Shimmering Flats" },
  { M.tanaris, 27.8, 56.9, M.ungoro, 71.6, 76.0, "Go west through the ridge path into Un'Goro", "Leave Un'Goro by the south-east path into Tanaris" },
  { M.ungoro, 29.5, 22.3, M.silithus, 88.9, 24.0, "Take the northwest ramp out of Un'Goro into Silithus", "Take the ramp east of Valor's Rest down into Un'Goro Crater" },
}
ns.questPasses = PASSES

-- The lowest level a zone is comfortable at: a road through one far above you is a last resort.
local LOW = { [M.steppes] = 50, [M.gorge] = 43, [M.badlands] = 35, [M.deadwind] = 50, [M.swamp] = 35,
  [M.blasted] = 45, [M.wpl] = 51, [M.epl] = 53, [M.hinterlands] = 40, [M.alterac] = 30, [M.arathi] = 30,
  [M.stv] = 30, [M.duskwood] = 18, [M.redridge] = 14, [M.wetlands] = 20, [M.hillsbrad] = 20,
  [M.felwood] = 48, [M.winterspring] = 53, [M.azshara] = 48, [M.desolace] = 30, [M.feralas] = 40,
  [M.needles] = 25, [M.tanaris] = 40, [M.ungoro] = 48, [M.silithus] = 55, [M.dustwallow] = 35,
  [M.ashenvale] = 18, [M.stonetalon] = 15, [M.shendralas] = 40, [M.riverglades] = 35 }
local OVER = 8          -- levels under that ...
local RISK = 3          -- ... make a road through the zone count this many times its length
local REACH = 45        -- yards: a pass this close is behind you
local FORGET = 400      -- yards: this far away again, it isn't
local ROUND = 1.6       -- an open border's road may be this much longer than the straight line
local BESIDE = 1.3      -- crossing beside it is timed at this much of the straight line

-- Every end of a pass is a node: { map, x, y, wx, wy, c, other = the pass's other end, label = the way
-- to `other`'s zone, length }. A pass with one spot for both zones has two nodes in one place.
local ends, zones, riskLevel
local cost, yards, via -- between every two ends: weighed cost, real yards, the next end

local function dist(ax, ay, bx, by)
  local dx, dy = ax - bx, ay - by
  return math.sqrt(dx * dx + dy * dy)
end

local function build()
  ends, zones = {}, {}
  local W = ns.questWorld or {}
  local function node(map, spotMap, x, y, label)
    spotMap = REGIONS[spotMap] and REGIONS[spotMap][1] or spotMap
    local w = W[spotMap]
    if not w or not (W[map] or REGIONS[map]) then return end
    local n = { zone = map, map = spotMap, x = x, y = y, c = w[1], label = label,
      wx = w[2] - y / 100 * w[4], wy = w[3] - x / 100 * w[5] }
    return n
  end
  for _, p in ipairs(PASSES) do
    local a = node(p[1], p[1], p[2], p[3], p[7])
    local b = p[5] and node(p[4], p[4], p[5], p[6], p[8]) or node(p[4], p[1], p[2], p[3], p[8])
    if a and b and a.c == b.c then
      a.other, b.other, a.open, b.open = b, a, p[9], p[9]
      a.length = p[10] and 0 or dist(a.wx, a.wy, b.wx, b.wy)
      b.length = a.length
      for _, n in ipairs({ a, b }) do
        ends[#ends + 1] = n
        n.id = #ends
        zones[n.zone] = zones[n.zone] or {}
        table.insert(zones[n.zone], n)
      end
    end
  end
end

-- The shortest ways between all passes (Floyd-Warshall, about 100 ends: worked out one start at a
-- time, when asked for, so no frame pays for them all).
local function from(id)
  if cost[id] then return end
  local C, Y, V, open = { [id] = 0 }, { [id] = 0 }, {}, { [id] = true }
  while true do
    local at
    for i in pairs(open) do if not at or C[i] < C[at] then at = i end end
    if not at then break end
    open[at] = nil
    local n = ends[at]
    local function try(m, d, weight)
      local total = C[at] + d * weight
      if not C[m.id] or total < C[m.id] - 0.001 then
        C[m.id], Y[m.id], V[m.id], open[m.id] = total, Y[at] + d, at, true
      end
    end
    try(n.other, n.length, 1)
    local low = LOW[n.zone]
    local weight = low and type(riskLevel) == "number" and riskLevel < low - OVER and RISK or 1
    for _, m in ipairs(zones[n.zone]) do
      if m ~= n then try(m, dist(n.wx, n.wy, m.wx, m.wy), weight) end
    end
  end
  cost[id], yards[id], via[id] = C, Y, V
end

local function ready()
  if not ends then build() end
  local level = tonumber(Q.try(UnitLevel, "player")) or 60
  Q.passRiskLevel(level)
end

-- The ways are kept per level: the risk of zones far above you counts in them.
local kept = {}
function Q.passRiskLevel(level)
  if riskLevel == level then return end
  local k = kept[level]
  if not k then k = { {}, {}, {} }; kept[level] = k end
  riskLevel, cost, yards, via = level, k[1], k[2], k[3]
end

-- The zone a world spot on a map counts as: the map, or a cut off place on it.
local function zoneAt(map, wx, wy)
  for _, id in ipairs(regionsOn[map] or {}) do
    local r, w = REGIONS[id], ns.questWorld[map]
    local x, y = (w[3] - wy) / w[5] * 100, (w[2] - wx) / w[4] * 100
    if x >= r[2] and x <= r[4] and y >= r[3] and y <= r[5] then return id end
  end
  return map
end

-- The way on foot between two world spots in two zones: its yards and the first and last pass, or nil
-- for a zone no pass names, or false when no road joins them (Teldrassil and Kalimdor).
local function way(ax, ay, amap, bx, by, bmap, keep)
  if amap == bmap and not regionsOn[amap] then return end
  amap, bmap = zoneAt(amap, ax, ay), zoneAt(bmap, bx, by)
  if amap == bmap then return end
  if not keep then ready() end
  local A, B = zones[amap], zones[bmap]
  if not (A and B) then return end
  local best, bestYards, first, last
  for _, a in ipairs(A) do
    if a.c == B[1].c then
      local head = dist(ax, ay, a.wx, a.wy)
      if not best or head < best then
        from(a.id)
        for _, b in ipairs(B) do
          local C = cost[a.id][b.id]
          if C then
            local tail = dist(b.wx, b.wy, bx, by)
            local total = head + C + tail
            if not best or total < best then
              best, bestYards, first, last = total, head + yards[a.id][b.id] + tail, a, b
            end
          end
        end
      end
    end
  end
  if not best then return false end
  return bestYards, first, last
end

-- Yards on foot between two world spots of one continent; nil when the passes don't know.
function Q.footYards(ax, ay, amap, bx, by, bmap)
  local d, first, last = way(ax, ay, amap, bx, by, bmap)
  if d and first.other == last and first.open then d = math.min(d, dist(ax, ay, bx, by) * BESIDE) end
  return d
end

-- The ends you go through in order, from your zone to the other.
local function chain(first, last)
  local list, id = { last }, last.id
  while id ~= first.id do
    id = via[first.id][id]
    table.insert(list, 1, ends[id])
  end
  return list
end

-- Would the shortest way on foot lead through a zone far above your level, where the passes go round?
-- (The walking map knows the ground, not who lives there: then the passes lead.)
local risk = {}
function Q.passRisk(step, map, x, y)
  local W = ns.questWorld
  local a, b = W and W[map], W and step and step.x and W[step.map]
  if not (a and b and x) or a[1] ~= b[1] or map == step.map then return false end
  local now = GetTime()
  if risk.map == map and risk.to == step.map and risk.x == step.x and risk.y == step.y and now - risk.at < 5 then return risk.yes end
  local px, py = a[2] - y / 100 * a[4], a[3] - x / 100 * a[5]
  local tx, ty = b[2] - step.y / 100 * b[4], b[3] - step.x / 100 * b[5]
  local careful = way(px, py, map, tx, ty, step.map)
  local yes = false
  if careful then
    local level = riskLevel
    Q.passRiskLevel("none")
    local short = way(px, py, map, tx, ty, step.map, true)
    Q.passRiskLevel(level)
    yes = short and short < careful - 50 or false
  end
  risk.map, risk.to, risk.x, risk.y, risk.at, risk.yes = map, step.map, step.x, step.y, now, yes
  return yes
end

local behind = {} -- the ends you came through or stand at: "out" of a zone or "in" to one

-- The pass the arrow leads to for a step in another zone: a waypoint, its caption and the passes
-- after it; nil when nothing stands between (or nothing is known).
function Q.passLeg(step, map, x, y)
  local W = ns.questWorld
  local a, b = W and W[map], W and step and step.x and W[step.map]
  if not (a and b and x) or a[1] ~= b[1] or (map == step.map and not regionsOn[map])
      or Q.nearOtherMap(step, map, x, y) or Q.walkCovers(step, map, x, y) then return end
  local px, py = a[2] - y / 100 * a[4], a[3] - x / 100 * a[5]
  local tx, ty = b[2] - step.y / 100 * b[4], b[3] - step.x / 100 * b[5]
  local total, first, last = way(px, py, map, tx, ty, step.map)
  if not total then return end
  if first.open and first.other == last and total > dist(px, py, tx, ty) * ROUND then return end
  for n in pairs(behind) do
    if dist(px, py, n.wx, n.wy) > FORGET then behind[n] = nil end
  end
  local list = chain(first, last)
  local i, label = 1, nil
  while list[i] do
    local n = list[i]
    -- an end's label is the way on into the next zone; the far end of a tunnel keeps the caption
    if list[i + 1] == n.other then label = n.label end
    local role = list[i + 1] == n.other and "out" or "in" -- turning back makes the way in a way out
    if behind[n] == role or dist(px, py, n.wx, n.wy) <= REACH then
      behind[n] = role
      i = i + 1
    else
      break
    end
  end
  local n = list[i]
  if not n then return end
  local rest = {}
  for k = i, #list do rest[#rest + 1] = list[k] end
  return { map = n.map, x = n.x, y = n.y, leg = true, pass = true, type = "goto" }, label or n.label, rest
end

-- The passes between two world spots, for the trip's list of legs: { { label, yards }, ... } and the
-- yards left after the last one.
function Q.passList(ax, ay, amap, bx, by, bmap)
  local total, first, last = way(ax, ay, amap, bx, by, bmap)
  if not total then return end
  local out, px, py, run = {}, ax, ay, 0
  local list = chain(first, last)
  for i, n in ipairs(list) do
    run = run + (list[i - 1] == n.other and n.length or dist(px, py, n.wx, n.wy))
    px, py = n.wx, n.wy
    if list[i + 1] == n.other then
      out[#out + 1] = { label = n.label, yards = run }
      run = 0
    end
  end
  return out, run + dist(px, py, bx, by)
end
