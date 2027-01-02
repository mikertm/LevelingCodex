-- QuestTravel.lua: trips through flight masters. Every flight point and each zone's place in the
-- world come from QuestFlightData.lua (the client's own tables); which flight paths you have comes
-- from the flight map and C_TaxiMap (Quests.lua). For a long trip on one continent the arrow
-- compares walking with: walk to one of the closest flight masters, fly to the flight point you
-- have that is closest to the step, walk the rest. It never chains flights you'd have to change
-- yourself; boats, the Hearthstone and teleports are its shortcuts (below). A flight path you don't have close to the way is learned on the
-- way, the flight map marks the guide's flight, and Quests > Nearest flight master points at one.
local _, ns = ...
local Q = ns.quests
local try = Q.try

local WALK = 7          -- yards per second on foot
local FLY = 25          -- yards per second between two linked flight points as the crow flies (routes bend;
                        -- 17 Classic flight times fit 24.4 a second plus 17 s)
local OVERHEAD = 20     -- seconds to talk to the flight master, take off and land
local MIN_TRIP = 700    -- shorter trips are walked
local SAVE = 0.8        -- a flight must save a fifth of the walk
local ORIGINS = 3       -- flight masters considered as the start
local LEARN_REACH = 500 -- a flight path you don't have this close ...
local LEARN_DETOUR = 250 -- ... and at most this far out of the way is learned on the way
local ZONE_REACH = 1000 -- questing in a zone, its own flight path is worth a longer way round:
local ZONE_DETOUR = 500 -- one you'll fly back to (the step and the flight point share your map)

local nodes, byName     -- your faction's flight points
local pointing          -- Quests > Nearest flight master: the flight point the arrow leads to
local cache = {}

Q.DRUID_FLIERS = { [62] = true, [63] = true } -- Nighthaven to Rut'theran Village / Thunder Bluff

local function load()
  if nodes then return end
  nodes, byName = {}, {}
  local faction = try(UnitFactionGroup, "player")
  local letter = faction == "Alliance" and "A" or faction == "Horde" and "H"
  if not letter then nodes = nil; return end
  local druid = select(2, try(UnitClass, "player")) == "DRUID"
  for id, d in pairs(ns.questFlightNodes or {}) do
    local world = ns.questWorld and ns.questWorld[d[3]]
    -- A flight point no flight path links (Powderfuse Port in the Riverglades) has no flight master in game.
    -- The druids' own fliers in Nighthaven only take druids, and only home: for a druid they start a
    -- flight there (`only`), and nobody flies to them, learns them or changes there.
    local only = Q.DRUID_FLIERS[id]
    if d[2]:find(letter, 1, true) and (not only or druid) and world and type(d[6]) == "table" and #d[6] > 0 then
      local node = { id = id, name = d[1], map = d[3], x = d[4], y = d[5], links = d[6], continent = world[1], only = only,
        wx = world[2] - d[5] / 100 * world[4], wy = world[3] - d[4] / 100 * world[5] }
      nodes[id], byName[node.name] = node, node
    end
  end
end

-- The flight points an open flight map shows you don't have: `seen` is its name -> state. One it
-- leaves out that links straight to a flight point it lists as current or reachable would be
-- reachable if you had it. (One beyond a gap, Rut'theran past Auberdine, may simply not be shown.)
local neighbours -- every link both ways (below)

-- The continent of a flight point, by its flight map name.
function Q.flightContinent(name)
  load()
  local n = byName and type(name) == "string" and byName[Q.plain(name)]
  return n and n.continent
end

function Q.flightsMissingFrom(seen)
  load()
  if not nodes or type(seen) ~= "table" then return {} end
  local here
  for name, state in pairs(seen) do
    if state == "CURRENT" then here = byName[Q.plain(name)] end
  end
  local open, list = {}, {}
  for name, state in pairs(seen) do
    if state == "CURRENT" or state == "REACHABLE" then open[Q.plain(name)] = true end
  end
  if not here then return list end
  for id, n in pairs(nodes) do
    -- left out, or DISTANT right beside a flight it offers (a flight path you had there would be REACHABLE)
    if n.continent == here.continent and not n.only and not open[n.name] and (seen[n.name] == nil or seen[n.name] == "DISTANT") then
      for nid in pairs(neighbours(id)) do
        if open[nodes[nid].name] then list[#list + 1] = n.name; break end
      end
    end
  end
  return list
end

-- A spot's world position: continent, then yards north and west.
local function world(map, x, y)
  local w = map and x and y and ns.questWorld and ns.questWorld[map]
  if not w then return end
  return w[1], w[2] - y / 100 * w[4], w[3] - x / 100 * w[5]
end

local function dist(ax, ay, bx, by)
  local dx, dy = ax - bx, ay - by
  return math.sqrt(dx * dx + dy * dy)
end

local function short(name) return (name:match("^[^,]+")) end

-- Your faction's flight point within `reach` yards of a spot (the flight master you just learned a
-- flight path from at NEW_TAXI_PATH), nearest first.
function Q.flightNodeNear(map, x, y, reach)
  load()
  local c, px, py = world(map, x, y)
  if not nodes or not c then return end
  local best, bestYards
  for _, n in pairs(nodes) do
    if n.continent == c and not n.only then
      local d = dist(px, py, n.wx, n.wy)
      if d <= reach and (not best or d < bestYards) then best, bestYards = n, d end
    end
  end
  return best and best.name
end

-- The client reports a continent map (in some tunnels): spots on that continent are walked to.
function Q.continentMap(map)
  local w = ns.questWorld and ns.questWorld[map]
  return w ~= nil and w[6] == true
end

-- Two maps on the same continent (zones, cities or the continent map itself).
function Q.sameContinent(a, b)
  local wa, wb = ns.questWorld and ns.questWorld[a], ns.questWorld and ns.questWorld[b]
  return wa ~= nil and wb ~= nil and wa[1] == wb[1]
end

-- Heading and yards to a spot on another map of the same continent (Q.vector only works on one map).
function Q.worldVector(spot, map, x, y)
  local c, px, py = world(map, x, y)
  local tc, tx, ty = world(spot and spot.map, spot and spot.x, spot and spot.y)
  if not c or c ~= tc then return end
  local north, east = tx - px, py - ty
  return math.atan2(east, north), math.sqrt(north * north + east * east)
end

-- The walking map (Walk.lua): does it lead to this spot from here on its own? Not when its search
-- found no way, nor through zones far above your level (the passes go round those).
function Q.walkCovers(step, map, x, y)
  local W = ns.walk
  if not (W and W.follow) then return false end
  local c = world(map, x, y)
  local tc, north, west = world(step and step.map, step and step.x, step and step.y)
  if not c or c ~= tc or not W.ready(c) or not W.canReach(c, north, west) then return false end
  return not Q.passRisk(step, map, x, y)
end

-- The line on foot from you to a spot of this continent: Walk.lua's result (aim, yards, line, i,
-- link), or nil while it searches or can't say.
-- Places no walk leads to: someone takes you there. { the place, yards around it, who, what to do }
local TAKEN = {
  { map = 1447, x = 29.25, y = 40.21, reach = 110, from = { map = 1447, x = 28.1, y = 50.1 },
    link = { kind = "ask", label = "Ask Sanath Lim-yo for the way up" } }, -- Archmage Xylem's tower
}
function Q.walkLine(spot, map, x, y, inside)
  local W = ns.walk
  if not (W and W.follow) then return end
  local c, px, py = world(map, x, y)
  local tc, north, west = world(spot and spot.map, spot and spot.x, spot and spot.y)
  if not c or c ~= tc then return end
  for _, t in ipairs(TAKEN) do
    local wc, a, b = world(t.map, t.x, t.y)
    if wc == c and dist(a, b, north, west) < t.reach then
      if dist(a, b, px, py) < t.reach then return end -- up there already
      local _, n, w = world(t.from.map, t.from.x, t.from.y)
      local lead = W.follow(c, px, py, n, w, inside)
      if lead then lead.link = t.link end
      return lead
    end
  end
  return W.follow(c, px, py, north, west, inside)
end

-- Yards on foot to a spot as the walking map last measured it (from wherever you were then), put on
-- the same footing as the estimates it is weighed against: those come out a tenth short of a real walk.
local REAL = 1.1
local function measured(target, map, x, y)
  local W = ns.walk
  if not (W and W.stretch) then return end
  local c, px, py = world(map, x, y)
  local tc, north, west = world(target.map, target.x, target.y)
  local longer = c and c == tc and W.stretch(c, north, west)
  if longer and Q.walkCovers(target, map, x, y) then return dist(px, py, north, west) * longer / REAL end
end

-- Where you stand on another map of your continent, in that map's percent (the way HereBeDragons
-- translates positions): x, y and true while that is inside the map's rectangle. The client can
-- report a subzone, a city or the neighbouring zone while you stand on the step's map (the Scarlet
-- camp in Desolace reads as Shen'dralas): the arrow then decides by where you are, not by the map ID.
function Q.onMap(target, map, x, y)
  if not (target and map and x and y) then return end
  if target == map then return x, y, true end
  local c, north, west = world(map, x, y)
  local w = ns.questWorld and ns.questWorld[target]
  if not c or not w or w[1] ~= c or w[6] then return end
  local tx, ty = (w[3] - west) / w[5] * 100, (w[2] - north) / w[4] * 100
  return tx, ty, tx >= 0 and tx <= 100 and ty >= 0 and ty <= 100
end

-- Yards between two spots on one continent (nil across continents or without world data).
function Q.worldYards(a, b)
  local ca, ax, ay = world(a and a.map, a and a.x, a and a.y)
  local cb, bx, by = world(b and b.map, b and b.x, b and b.y)
  if ca and ca == cb then return dist(ax, ay, bx, by) end
end

-- Your run speed, else walking speed. Forever sometimes hides it from addons (a secret value, e.g.
-- in flight): any math on it is blocked, so check with issecretvalue first. Once you've been seen on
-- a mount this session, trips are timed at its speed on foot too: you'd mount for the ride, and
-- the arrow shouldn't change its mind every time you get off to fight.
local mountSpeed = 0
local function walkSpeed()
  local _, run = try(GetUnitSpeed, "player")
  if run == nil or (issecretvalue and issecretvalue(run)) or type(run) ~= "number" then return math.max(WALK, mountSpeed) end
  local riding = try(IsMounted)
  if not (issecretvalue and issecretvalue(riding)) and riding == true and not Q.inFlight() then mountSpeed = run end
  return math.max(WALK, run, mountSpeed)
end
Q.walkSpeed = walkSpeed

-- Lands no straight walk joins. Ironforge and Dun Morogh open only east into Loch Modan, so from
-- Stormwind's side you ride round through the Burning Steppes, Searing Gorge and the Badlands (or
-- take the Deeprun Tram); Teldrassil is an island. A walk between two such lands is timed at
-- several times its straight line, so a tram, a ferry or a flight wins.
local LANDS = {}
for land, maps in pairs({
  south = { 1429, 1453, 1436, 1433, 1431, 1430, 1434, 1435, 1419, 2548 },
  gorge = { 1427, 1428 },
  north = { 1426, 1455, 1432, 1437, 1417, 1424, 1416, 1425, 1422, 1423, 1421, 1420, 1458 },
  island = { 1438, 1457 },
}) do
  for _, map in ipairs(maps) do LANDS[map] = land end
end
local function detour(from, to)
  local a, b = LANDS[from], LANDS[to]
  if a == b then return 1 end
  if a == "island" or b == "island" then return 5 end
  if not (a and b) then return 1 end
  if a == "gorge" or b == "gorge" then return (a == "north" or b == "north") and 2.5 or 1 end
  return 3
end

-- Yards on foot between two world spots: along the passes between their zones (QuestRoads.lua), else
-- the straight line, stretched where no walk joins the two.
local function onFoot(ax, ay, amap, bx, by, bmap)
  local d = Q.footYards(ax, ay, amap, bx, by, bmap)
  return d or dist(ax, ay, bx, by) * detour(amap, bmap)
end

-- Yards along the flight paths you have from a flight point to every other: a long flight goes
-- through the flight points between, not straight there. Kept until what's known changes.
local flown = {}
local function flownYards(from, to)
  local version = Q.flightVersion()
  if flown.version ~= version then flown = { version = version } end
  local yards = flown[from.id]
  if not yards then
    yards = { [from.id] = 0 }
    flown[from.id] = yards
    local open = { [from.id] = true }
    while true do
      local id
      for i in pairs(open) do if not id or yards[i] < yards[id] then id = i end end
      if not id then break end
      open[id] = nil
      local n = nodes[id]
      for nid in pairs(neighbours(id)) do
        local m = nodes[nid]
        local d = yards[id] + dist(n.wx, n.wy, m.wx, m.wy)
        if Q.knownFlight(m.name) and (not yards[nid] or d < yards[nid]) then yards[nid], open[nid] = d, true end
      end
    end
  end
  return yards[to.id] or dist(from.wx, from.wy, to.wx, to.wy)
end

function Q.flownYards(from, to) -- by the flight points' names
  load()
  if not nodes then return end
  return byName[from] and byName[to] and flownYards(byName[from], byName[to])
end

-- A flight's length: the time you took last time, else the way there at flight speed.
local function flightSeconds(from, to)
  local times = ns.db().flightTimes
  local timed = type(times) == "table" and times[from.name .. ">" .. to.name]
  if type(timed) == "number" and timed > 0 then return timed + OVERHEAD end
  return flownYards(from, to) / FLY + OVERHEAD
end

-- A flight path learned after a flight map was opened isn't on what that map said: the flight is
-- open when one learned since links to that flight master (or to a flight it offered) and the flight
-- points you have lead on from there.
local function openedSince(from, to, seen)
  local at = Q.flightMapAt(from.name)
  if not at then return false end
  local queue, done, head = {}, { [from.id] = true }, 1
  for id, n in pairs(nodes) do
    if Q.knownFlight(n.name) and (Q.flightLearnedAt(n.name) or 0) > at then
      for nid in pairs(neighbours(id)) do
        if nid == from.id or seen[nodes[nid].name] == "REACHABLE" then
          queue[#queue + 1], done[id] = n, true
          break
        end
      end
    end
  end
  while queue[head] do
    local n = queue[head]
    head = head + 1
    if n == to then return true end
    for nid in pairs(neighbours(n.id)) do
      if not done[nid] and Q.knownFlight(nodes[nid].name) then
        done[nid] = true
        queue[#queue + 1] = nodes[nid]
      end
    end
  end
  return false
end

-- Can you fly from one flight point to another? What its flight map said when you opened it there
-- (and what you learned since), else a path through flight points you have.
local function reachable(from, to)
  if from == to or to.only then return false end
  if from.only then return from.links[1] == to.id end
  local seen = Q.flightMapFrom(from.name)
  if seen then return seen[to.name] == "REACHABLE" or openedSince(from, to, seen) end
  local queue, done, head = { from }, { [from.id] = true }, 1
  while queue[head] do
    local n = queue[head]
    head = head + 1
    for _, id in ipairs(n.links) do
      local m = nodes[id]
      if m and not done[id] and Q.knownFlight(m.name) then
        if m == to then return true end
        done[id] = true
        queue[#queue + 1] = m
      end
    end
  end
  return false
end

function Q.flightOpen(from, to)
  load()
  local a, b = byName and byName[from], byName and byName[to]
  return a ~= nil and b ~= nil and reachable(a, b)
end

-- We know which flight paths you have on a continent once you opened a flight map there (it shows
-- every flight path you have; the client's own list names ones you never learned).
local function complete(continent)
  if Q.flightMapContinents()[continent] then return true end
  for _, n in pairs(nodes) do
    if n.continent == continent and Q.flightMapFrom(n.name) then return true end
  end
  return false
end

-- True while flight paths an older Codex saved on this map's continent wait for a flight map to
-- confirm them: trips there are planned without them, so the step window says how to get them back.
function Q.flightsUnread(map)
  load()
  local w = ns.questWorld and ns.questWorld[map]
  if not (nodes and w) or complete(w[1]) then return false end
  for _, n in pairs(nodes) do
    if n.continent == w[1] and Q.oldFlight(n.name) then return true end
  end
  return false
end

-- The last choice for a spot ("walk" or "origin>to"): a new reading only changes it by a clear
-- margin (STICK), so walking along a threshold doesn't flip the arrow between walking and a flight
-- master, or between two flight masters, every few steps.
local STICK = 0.85
local STICK_REACH = 300 -- yards: a choice holds while you move on from it (a hearth or a flight jumps farther)
local lastChoice = {}

local function plan(target, map, x, y)
  local c, px, py = world(map, x, y)
  local tc, tx, ty = world(target.map, target.x, target.y)
  if not c or c ~= tc then return end
  local spotKey = target.map .. ":" .. target.x .. ":" .. target.y
  local speed = walkSpeed()
  local around = {}
  for _, n in pairs(nodes) do
    if n.continent == c then around[#around + 1] = { node = n, yards = onFoot(px, py, map, n.wx, n.wy, n.map) } end
  end
  table.sort(around, function(a, b) return a.yards < b.yards end)
  local onRoad = measured(target, map, x, y) or onFoot(px, py, map, tx, ty, target.map)
  if onRoad < MIN_TRIP then return end
  local walkTime = onRoad / speed
  local best, bestTime = nil, walkTime * SAVE
  -- What the flight maps said changed (a new flight path, a flight map opened): choose afresh.
  local version = Q.flightVersion()
  if lastChoice.version ~= version then lastChoice = { version = version } end
  -- Only a choice made close by holds: after a hearth, a flight or a long walk it is made afresh.
  local last = lastChoice[spotKey]
  local previous = last and dist(last.x, last.y, px, py) <= STICK_REACH and last.key or nil
  local kept
  local tails = {} -- seconds on foot from each flight point to the step
  for i = 1, math.min(ORIGINS, #around) do
    local origin = around[i].node
    local walkTo = around[i].yards / speed
    for _, to in pairs(nodes) do
      if to.continent == c and to ~= origin and Q.knownFlight(to.name) then
        tails[to] = tails[to] or onFoot(to.wx, to.wy, to.map, tx, ty, target.map) / speed
        local total = walkTo + flightSeconds(origin, to) + tails[to]
        local key = origin.id .. ">" .. to.id
        if (total < bestTime or (key == previous and total < walkTime)) and reachable(origin, to) then
          local trip = { origin = origin, to = to, seconds = total, key = key }
          if key == previous then kept = trip end
          if total < bestTime then best, bestTime = trip, total end
        end
      end
    end
  end
  if previous == "walk" and best and bestTime > walkTime * SAVE * STICK then best = nil end
  if kept and best ~= kept and (not best or best.seconds > kept.seconds * STICK) then best = kept end
  lastChoice[spotKey] = { key = best and best.key or "walk", x = px, y = py }
  return best
end

-- A flight path you don't have, close by and close to the way to the step.
local function learnOnTheWay(target, map, x, y)
  if ns.db().noFlightLearn then return end
  local c, px, py = world(map, x, y)
  local tc, tx, ty = world(target.map, target.x, target.y)
  if not c or c ~= tc or not complete(c) then return end
  local direct = dist(px, py, tx, ty)
  local best, bestExtra
  for _, n in pairs(nodes) do
    if n.continent == c and not n.only and not Q.knownFlight(n.name) then
      local toNode = dist(px, py, n.wx, n.wy)
      local extra = toNode + dist(n.wx, n.wy, tx, ty) - direct
      local zone = n.map == map and n.map == target.map
      if toNode <= (zone and ZONE_REACH or LEARN_REACH) and extra <= (zone and ZONE_DETOUR or LEARN_DETOUR)
          and (not best or extra < bestExtra) then
        best, bestExtra = n, extra
      end
    end
  end
  return best
end

-- Every link between flight points both ways (TaxiPath lists some one way only).
local adjacent
neighbours = function(id)
  if not adjacent then
    adjacent = {}
    for nid, n in pairs(nodes) do
      adjacent[nid] = adjacent[nid] or {}
      for _, l in ipairs(n.only and {} or n.links) do
        if nodes[l] then
          adjacent[nid][l] = true
          adjacent[l] = adjacent[l] or {}
          adjacent[l][nid] = true
        end
      end
    end
  end
  return adjacent[id] or {}
end

-- The flight path you don't have that stands between two you do: the way through the fewest
-- unknown flight points, and the first of them from `from`'s side (nil when none is missing).
local function missingLink(from, to)
  local cost, prev, open = { [from.id] = 0 }, {}, { from.id }
  while #open > 0 do
    local bi = 1
    for i = 2, #open do if cost[open[i]] < cost[open[bi]] then bi = i end end
    local id = table.remove(open, bi)
    if id == to.id then break end
    for nid in pairs(neighbours(id)) do
      local c = cost[id] + ((nid ~= to.id and not Q.knownFlight(nodes[nid].name)) and 1 or 0)
      if cost[nid] == nil or c < cost[nid] then
        cost[nid], prev[nid] = c, id
        open[#open + 1] = nid
      end
    end
  end
  if not prev[to.id] then return end
  local path, id = {}, to.id
  while id and id ~= from.id do
    table.insert(path, 1, id)
    id = prev[id]
  end
  for _, pid in ipairs(path) do
    if pid ~= to.id and not Q.knownFlight(nodes[pid].name) then return nodes[pid] end
  end
end

-- "south", "north-east": the way from one flight point to another.
local function heading(from, to)
  local north, east = to.wx - from.wx, from.wy - to.wy
  local ns_, ew = "", ""
  if math.abs(north) > math.abs(east) * 0.4 then ns_ = north > 0 and "north" or "south" end
  if math.abs(east) > math.abs(north) * 0.4 then ew = east > 0 and "east" or "west" end
  if ns_ ~= "" and ew ~= "" then return ns_ .. "-" .. ew end
  return ns_ .. ew
end

-- The flight point a Fly step names, when the guide can tell you don't have it: the list of your
-- flight paths is complete for its continent (a flight map was opened there) and it isn't on it.
-- The step is then a Ride step in every guide (Q.label, Q.text, the chip, the arrow).
function Q.flightUnlearned(step)
  load()
  local dest = nodes and step and step.type == "fly" and step.flight and byName[step.flight]
  if dest and not Q.knownFlight(dest.name) and complete(dest.continent) then return dest end
end

-- How a Fly step's way really goes, so its chip, title and text say what the arrow does:
-- "fly"; "ride" = you don't have that flight path, none of yours reaches it, or riding is about as
-- quick from here; "travel" = nothing has shown yet that you have it (no flight map opened on that
-- continent since the Codex started keeping count: the arrow plans no flight there either), or it is
-- on another continent. The second value says why: "unlearned", "link", "quicker", "unseen", "across".
function Q.flyWay(step)
  load()
  local dest = nodes and step and step.type == "fly" and step.flight and byName[step.flight]
  if not dest then return "fly" end
  if Q.flightAcross(step) then return "travel", "across" end
  if not Q.knownFlight(dest.name) then
    if complete(dest.continent) then return "ride", "unlearned" end
    return "travel", "unseen"
  end
  local gap = Q.flightGap(step)
  if gap and gap.kind == "link" then return "ride", "link" end
  -- the step the arrow leads to: riding it is when the planner found no flight worth taking
  local row = Q.current()
  if not (row and row.step == step and step.x) or Q.inFlight() or ns.db().noFlightPlans then return "fly" end
  local map = Q.position()
  if not map or Q.travelLeg(step, map) or Q.hubFlight(step, map) then return "fly" end
  return "ride", "quicker"
end

-- A Fly step whose flight point is on another continent than you: no flight map here can take you
-- there, so the step reads as a Travel step (Q.label, Q.text) and the flight map points at the boat
-- (Q.flightTarget). Returns the flight point and its continent's name.
local CONTINENTS = { [0] = "the Eastern Kingdoms", [1] = "Kalimdor" } -- ns.questWorld's continent numbers
function Q.flightAcross(step)
  load()
  local dest = nodes and step and step.type == "fly" and step.flight and byName[step.flight]
  if not dest then return end
  local c = world(Q.position())
  if not c or c == dest.continent then return end
  local name = CONTINENTS[dest.continent]
  return dest, name or "another continent"
end

-- A Fly step you can't take as written. Returns nil when you can, else
-- { kind = "unknown" | "link", dest, origin, via, gap, text }: "unknown" = you don't have the
-- destination's flight path (fly to `via`, the closest one you have, and ride on to learn it);
-- "link" = you have it, but the flight paths between are missing (`gap`, the first of them).
local gapCache = {}
function Q.flightGap(step)
  load()
  if not nodes or not step or step.type ~= "fly" or not step.flight then return end
  local dest = byName[step.flight]
  if not dest or not complete(dest.continent) then return end
  local map, x, y = Q.position()
  local key = table.concat({ step.flight, tostring(map), math.floor(x or 0), math.floor(y or 0), Q.flightVersion() }, ":")
  if gapCache[step] and gapCache[step].key == key then return gapCache[step].gap end
  local c, px, py = world(map, x, y)
  local origin, originYards
  if c == dest.continent then
    for _, n in pairs(nodes) do
      if n.continent == c and n ~= dest and Q.knownFlight(n.name) then
        local yards = dist(px, py, n.wx, n.wy)
        if not originYards or yards < originYards then origin, originYards = n, yards end
      end
    end
  end
  local gap
  local npc = step.npc and Q.plain(step.npc) or "the flight master"
  local name = short(dest.name)
  if not Q.knownFlight(dest.name) then
    gap = { kind = "unknown", dest = dest, origin = origin }
    -- the flight path you have that gets you closest, when flying there and riding on beats riding
    if origin then
      local speed = walkSpeed()
      local best = dist(px, py, dest.wx, dest.wy) / speed * detour(map, dest.map) * SAVE
      for _, n in pairs(nodes) do
        if n.continent == c and n ~= origin and Q.knownFlight(n.name) and reachable(origin, n) then
          local total = originYards / speed + flightSeconds(origin, n)
            + dist(n.wx, n.wy, dest.wx, dest.wy) / speed * detour(n.map, dest.map)
          if total < best then gap.via, best = n, total end
        end
      end
    end
    local _, yards = Q.vector(step, map, x, y)
    if yards and yards <= Q.arrived() * 2 then
      gap.text = "You don't have this flight path yet: talk to " .. npc .. " to learn it."
    elseif gap.via then
      local way = heading(gap.via, dest)
      gap.text = "You don't have the " .. name .. " flight path yet. Fly to " .. short(gap.via.name)
        .. ", the closest flight path you have, then ride" .. (way ~= "" and (" " .. way) or "") .. " to " .. name
        .. " and talk to " .. npc .. " to learn it."
    else
      gap.text = "You don't have the " .. name .. " flight path yet: " .. (origin and "ride" or "travel")
        .. " there and talk to " .. npc
        .. " to learn it. Next time you can fly."
    end
  elseif origin and origin ~= dest and not reachable(origin, dest) then
    gap = { kind = "link", dest = dest, origin = origin, gap = missingLink(origin, dest) }
    if gap.gap then
      gap.text = "No flight you have reaches " .. name .. " yet: the way there goes through "
        .. short(gap.gap.name) .. ", a flight path you don't have. Learn it on the way and the flight opens up."
    else
      gap.text = "No flight you have reaches " .. name .. " from " .. short(origin.name) .. " yet."
    end
  end
  gapCache[step] = { key = key, gap = gap }
  return gap
end

local function leg(node, to)
  return { map = node.map, x = node.x, y = node.y, leg = true, type = "goto", flight = node.name, to = to }
end

-- Quests > Nearest flight master: the way there, before anything else the arrow would say (a
-- Hearthstone, a boat). Over once you're on another continent.
function Q.pointedLeg(map)
  if not pointing then return end
  local _, x, y = Q.position()
  if not x then return end
  if not Q.sameContinent(pointing.map, map) then
    pointing = nil
    return
  end
  local _, yards = Q.worldVector(pointing, map, x, y)
  local name = short(pointing.name)
  if yards and yards <= Q.arrived("leg") then
    return leg(pointing), (Q.knownFlight(pointing.name) and "Flight master at " or "Learn the flight path at ") .. name
  end
  return leg(pointing), "Nearest flight master: " .. name
end

-- The arrow's way to a step on your continent: nil when walking straight there is best.
-- Returns a waypoint (`leg = true`: the arrow shows its distance) and the caption.
function Q.travelLeg(step, map)
  load()
  if not nodes or not step or not step.x then return end
  local _, x, y = Q.position()
  if not x then return end
  if ns.db().noFlightPlans then return end
  local key = table.concat({ step.map, step.x, step.y, map, math.floor(x), math.floor(y), Q.flightVersion(),
    ns.db().noFlightLearn and "noLearn" or "learn" }, ":")
  if cache.key ~= key then
    cache.key, cache.plan, cache.learn = key, plan(step, map, x, y), nil
    if not cache.plan and step.type ~= "getfp" then cache.learn = learnOnTheWay(step, map, x, y) end
  end
  local trip = cache.plan
  if trip then
    local to = short(trip.to.name)
    -- A Fly step whose flight path you don't have: say you ride on to learn it.
    local onward = ""
    local missing = Q.flightUnlearned(step)
    if missing and missing ~= trip.to then onward = ", then ride to " .. short(missing.name) end
    local _, yards = Q.worldVector(trip.origin, map, x, y)
    local origin = trip.origin.only or Q.knownFlight(trip.origin.name) -- (the druids' flier needs no learning)
    if yards and yards <= Q.arrived("leg") then
      return leg(trip.origin, trip.to.name), origin and ("Fly to " .. to .. ": talk to the flight master" .. onward)
        or ("Learn this flight path, then fly to " .. to .. onward)
    end
    local from = short(trip.origin.name)
    return leg(trip.origin, trip.to.name), origin and ("Fly to " .. to .. " from " .. from .. onward)
      or ("Learn the " .. from .. " flight path, then fly to " .. to .. onward)
  end
  if cache.learn then return leg(cache.learn), "Learn the " .. short(cache.learn.name) .. " flight path on the way" end
end

-- What the arrow leads to now: the side trip (a trainer, a farm) if there is one, else the step.
local function arrowStep()
  local errand = ns.questErrand and ns.questErrand()
  if errand then return errand, true end
  local row = Q.current()
  return row and row.step
end

-- The zone-hub flight the arrow names when no trip is planned ("Fly to Menethil Harbor": the trip
-- planner measures the walk as a straight line, over mountains too): the hub and the flight.
local function arrowHub()
  local step = arrowStep()
  local spot = step and Q.waypoint(step)
  local map = Q.position()
  local origin, flight = Q.hubFlight(spot, map)
  if origin and Q.destination(spot, map) == origin then return origin, flight end
end

-- The flight master the arrow leads to and the flight to take there ({ map, x, y, flight, to }).
local function arrowLeg()
  local step = arrowStep()
  local spot = step and Q.waypoint(step)
  local goal = spot and Q.destination(spot, Q.position())
  if type(goal) == "table" and goal.leg and goal.flight and goal.to then return goal end
end

-- Standing at the flight master the arrow leads to, the trip's or the zone hub's (travel automation
-- picks its taxi option).
function Q.atPlannedFlightMaster()
  local origin = arrowLeg() or arrowHub()
  if not origin or origin.pass then return false end
  local _, yards = Q.worldVector(origin, Q.position())
  return yards ~= nil and yards <= Q.arrived() * 2
end

-- The trip the arrow planned, when this flight map is its flight master's: a step across the sea
-- whose arrow says "Fly to Booty Bay: talk to the flight master, then take the boat" flies to the
-- dock (the quickest flight measures only to the step, on another continent there).
local function plannedFlight(seen)
  local goal = arrowLeg()
  if not (goal and seen) then return end
  local here, reach
  for name, state in pairs(seen) do
    if state == "CURRENT" and Q.plain(name) == Q.plain(goal.flight) then here = true end
    if state == "REACHABLE" and Q.plain(name) == Q.plain(goal.to) then reach = true end
  end
  if here and reach then return goal.to end
end

-- The best flight for the current step from the flight point you stand at (by `seen`, the open
-- flight map's nodes), when it is quicker than walking.
local function quickestFlight(seen)
  load()
  if not nodes or ns.db().noFlightPlans then return end
  local step = arrowStep()
  local spot = step and Q.waypoint(step)
  local tc, tx, ty = world(spot and spot.map, spot and spot.x, spot and spot.y)
  local here
  for name, state in pairs(seen or {}) do
    if state == "CURRENT" then here = byName[Q.plain(name)] end
  end
  if not tc or not here or here.continent ~= tc then return end
  local speed = walkSpeed()
  local best, bestTime = nil, onFoot(here.wx, here.wy, here.map, tx, ty, spot.map) / speed * SAVE
  for name, state in pairs(seen) do
    local to = state == "REACHABLE" and byName[Q.plain(name)]
    if to and to.continent == tc then
      local total = flightSeconds(here, to) + onFoot(to.wx, to.wy, to.map, tx, ty, spot.map) / speed
      if total < bestTime then best, bestTime = to, total end
    end
  end
  return best and best.name
end

-- The flight the guide wants from this flight map, the one the arrow names: the current Fly step's,
-- else the quickest from here, else the zone hub's when this map can reach it.
function Q.flightTarget(seen)
  local _, sideTrip = arrowStep()
  local fly = not sideTrip and Q.flightStep()
  if fly then
    -- The flight map shows what you can reach from here: when the Fly step's flight isn't on it
    -- (a flight path you don't have, or one past a gap), mark the closest flight instead.
    local here, reach
    for name, state in pairs(seen or {}) do
      if state == "CURRENT" then here = true end
      if state == "REACHABLE" and Q.plain(name) == fly.flight then reach = true end
    end
    if reach or not here then return fly.flight end
    local name = short(fly.flight)
    -- the flight point is across the sea: the arrow's way is a boat (and maybe a flight to its dock)
    local _, land = Q.flightAcross(fly)
    if land then
      local planned = plannedFlight(seen)
      if planned then
        return planned, ns.moduleName("quests") .. ": " .. name .. " is in " .. land .. ": fly to " .. short(planned) .. ", then take the boat"
      end
      return nil, ns.moduleName("quests") .. ": " .. name .. " is in " .. land .. ": follow the arrow to the boat"
    end
    local quick = quickestFlight(seen)
    if quick then return quick, ns.moduleName("quests") .. ": fly to " .. short(quick) .. ", then ride to " .. name end
    return nil, ns.moduleName("quests") .. ": no flight gets you to " .. name .. " yet: ride there"
  end
  local quick = quickestFlight(seen)
  if quick then return quick end
  local _, flight = arrowHub()
  if flight then
    for name, state in pairs(seen or {}) do
      if state == "REACHABLE" and Q.plain(name) == flight then return flight end
    end
  end
  return plannedFlight(seen)
end

-- The flight map: the guide's destination lights up (its node turns yellow inside a pulsing gold
-- ring) and a line names it. Drawn on the Codex's own frames over the map, never on the game's
-- buttons, and without the mouse, so the node still takes the click.
local mark
local NODE_ART = "Interface\\TaxiFrame\\UI-Taxi-Icon-Yellow"
local RING_ART = "Interface\\TaxiFrame\\UI-Taxi-Icon-Highlight"

local function makeMark(frame)
  mark = CreateFrame("Frame", "LevelingCodexTaxiMark", frame)
  mark:SetSize(10, 10)
  mark.text = mark:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  local glow = CreateFrame("Frame", "LevelingCodexTaxiGlow", mark)
  glow:SetSize(16, 16)
  glow.ring = glow:CreateTexture(nil, "ARTWORK")
  glow.ring:SetSize(44, 44)
  glow.ring:SetPoint("CENTER")
  glow.node = glow:CreateTexture(nil, "OVERLAY")
  glow.node:SetAllPoints()
  local A = ns.art
  if A.hasFile(RING_ART) then
    glow.ring:SetTexture(RING_ART)
    glow.ring:SetBlendMode("ADD")
    glow.ring:SetVertexColor(1, 0.82, 0.25)
  else
    glow.ring:Hide()
  end
  if A.hasFile(NODE_ART) then glow.node:SetTexture(NODE_ART) else glow.node:Hide() end
  -- The ring pulses from 0.35 to full and back, 1.2 s a loop, set from the clock every frame: a
  -- cosine has no seam to jump at (an Alpha looping BOUNCE could step where it turned).
  glow.pulse = function(self)
    local phase = ((GetTime() - (self.started or 0)) / 1.2) % 1
    self.ring:SetAlpha(0.35 + 0.65 * (1 - math.cos(2 * math.pi * phase)) / 2)
  end
  glow:SetScript("OnUpdate", glow.pulse)
  mark.glow = glow
end

function ns.markTaxi(want, again, note)
  pointing = nil
  if mark then mark:Hide() end
  local frame = _G.TaxiFrame or _G.FlightMapFrame
  if not Q.guideEnabled() or not (want or note) or type(frame) ~= "table" or type(frame.IsShown) ~= "function" then return end
  if not mark then makeMark(frame) end
  mark:SetParent(frame)
  mark:ClearAllPoints()
  mark:SetPoint("TOP", frame, "TOP", 0, -48)
  mark:SetFrameLevel((tonumber(try(frame.GetFrameLevel, frame)) or 1) + 10)
  mark.text:ClearAllPoints()
  mark.text:SetPoint("TOP", mark, "TOP", 0, 0)
  mark.text:SetText(Q.plain(note or (ns.moduleName("quests") .. ": fly to " .. short(want))))
  local button
  for i = 1, want and tonumber(try(NumTaxiNodes)) or 0 do
    local name = ns.enTaxi(try(TaxiNodeName, i))
    if type(name) == "string" and Q.plain(name):lower() == Q.plain(want):lower() then button = _G["TaxiButton" .. i] end
  end
  local glow = mark.glow
  glow:ClearAllPoints()
  if type(button) == "table" and type(button.GetObjectType) == "function" then
    glow:SetPoint("CENTER", button, "CENTER", 0, 0)
    glow.started = GetTime()
    glow:pulse() -- the first frame starts dim too
    glow:Show()
  else
    glow:Hide()
    if want and not again then ns.after(0.3, function() if frame:IsShown() then ns.markTaxi(want, true, note) end end) end
  end
  mark:Show()
end

-- Quests > Nearest flight master: the arrow leads to the closest flight point of your faction on
-- your continent until you open a flight map or press it again.
function ns.pointToFlightMaster()
  if not Q.guideEnabled() then return end
  if pointing then
    pointing = nil
    ns.questRefresh()
    return
  end
  load()
  local map, x, y = Q.position()
  local c, px, py = world(map, x, y)
  local best, bestYards
  for _, n in pairs(nodes or {}) do
    if n.continent == c and not n.only then
      local yards = dist(px, py, n.wx, n.wy)
      if not bestYards or yards < bestYards then best, bestYards = n, yards end
    end
  end
  if not best then
    ns.sayAs("quests", "no flight master is known for where you are.")
    return
  end
  pointing = best
  ns.sayAs("quests", Q.plain("the arrow points to the " .. short(best.name) .. " flight master"
    .. (Q.knownFlight(best.name) and "" or " (a flight path you don't have yet)") .. "."))
  ns.questRefresh()
end

function ns.pointingToFlightMaster() return pointing ~= nil end

-- Shortcuts: the Hearthstone, a mage's teleports and boats between the continents. Each is timed
-- like the flight planner times its trips: the cast and the loading screen, then the quickest walk
-- or flight from where it lands. The arrow names a shortcut only when it clearly beats what it would
-- do otherwise (the Hearthstone, with its hour of cooldown, must save three minutes), never takes the
-- Hearthstone when the guide plans its own hearth in the next few steps, and the item button offers
-- the Hearthstone or the teleport meanwhile. Where you bind is learned at the innkeeper and when you
-- land from a hearth (charDB.hearthSpot), else read from the route's bind steps.
local HEARTHSTONE, HEARTH_SPELL = 6948, 8690
local CAST = 10          -- seconds to cast the Hearthstone or a teleport
local LOADING = 12       -- the loading screen
local BOAT = 265         -- seconds waiting for and riding a boat or a zeppelin: 60 s at each dock, 75 to
                         -- 120 s between them, so half a round trip's wait and the ride (a road's own `seconds` wins)
local MIN_RIDE = 110     -- a trip shorter than this never pays for a ride
local BORDER = 1.3       -- a walk to a dock in another zone against its straight line
local HEARTH_GAIN = 180  -- seconds the Hearthstone must save
local TELEPORT_GAIN = 60 -- seconds a teleport must save
local PLANNED_AHEAD = 6  -- the guide's own hearth within this many steps keeps the Hearthstone for it
local TELEPORTS = {
  { spell = 3561, map = 1453, name = "Stormwind" },
  { spell = 3562, map = 1455, name = "Ironforge" },
  { spell = 3565, map = 1457, name = "Darnassus" },
  { spell = 3567, map = 1454, name = "Orgrimmar" },
  { spell = 3566, map = 1456, name = "Thunder Bluff" },
  { spell = 3563, map = 1458, name = "Undercity" },
}
Q.TELEPORTS = TELEPORTS

-- The quickest way between two spots on one continent, in seconds: walking, or a flight you have
-- (walking alone with flight trips turned off: the arrow won't lead to a flight then).
local function tripSeconds(c, px, py, tx, ty, map, target)
  local speed = walkSpeed()
  local yards = onFoot(px, py, map, tx, ty, target)
  local best = yards / speed
  if yards < MIN_TRIP or not nodes or ns.db().noFlightPlans then return best end
  local around, flyFrom, flyTo = {}, nil, nil
  for _, n in pairs(nodes) do
    if n.continent == c then around[#around + 1] = { node = n, yards = onFoot(px, py, map, n.wx, n.wy, n.map) } end
  end
  table.sort(around, function(a, b) return a.yards < b.yards end)
  for i = 1, math.min(ORIGINS, #around) do
    local origin = around[i].node
    local walkTo = around[i].yards / speed
    for _, to in pairs(nodes) do
      if to.continent == c and to ~= origin and Q.knownFlight(to.name) then
        local total = walkTo + flightSeconds(origin, to) + dist(to.wx, to.wy, tx, ty) / speed
        if total < best then total = total + (onFoot(to.wx, to.wy, to.map, tx, ty, target) - dist(to.wx, to.wy, tx, ty)) / speed end
        if total < best and reachable(origin, to) then best, flyFrom, flyTo = total, origin, to end
      end
    end
  end
  return best, flyFrom, flyTo
end

-- The town's spot from the route's bind steps (a hearth step lands there too).
local binds
local function routeBind(name)
  if not binds then
    local steps = Q.rows()
    if type(steps) ~= "table" or #steps == 0 then return end
    binds = {}
    for _, row in ipairs(steps) do
      local s = row.step
      if type(s.bind) == "string" and s.map and s.x and s.y and (s.type == "sethearth" or s.type == "hearth") then
        local k = s.bind:lower()
        if not binds[k] or s.type == "sethearth" then binds[k] = { map = s.map, x = s.x, y = s.y } end
      end
    end
  end
  return binds[name:lower()]
end

-- Where your Hearthstone lands you: spot, town (nil when neither you nor the route say).
function Q.hearthSpot()
  local name = Q.bindLocation()
  if not name then return end
  local saved = ns.charDB().hearthSpot
  if type(saved) == "table" and saved.name == name and saved.map and saved.x and saved.y then return saved, name end
  local spot = routeBind(name)
  if spot then return spot, name end
end

local shortcutCache, boatCache, lastPick = {}, {}, {}
local chosen -- the shortcut the arrow names now
local hearthCast

local function recordBind()
  local map, x, y = Q.position()
  local name = Q.bindLocation()
  if not (name and map and x and ns.questWorld and ns.questWorld[map]) then return end
  ns.charDB().hearthSpot = { name = name, map = map, x = math.floor(x * 10 + 0.5) / 10, y = math.floor(y * 10 + 0.5) / 10 }
  shortcutCache.key = nil
end
Q.recordBind = recordBind

local function landed()
  if hearthCast and GetTime() - hearthCast < 120 then
    hearthCast = nil
    recordBind()
  end
end

do
  local f = CreateFrame("Frame")
  for _, ev in ipairs({ "HEARTHSTONE_BOUND", "PLAYER_BIND_CHANGED", "PLAYER_ENTERING_WORLD" }) do
    pcall(f.RegisterEvent, f, ev)
  end
  if not (f.RegisterUnitEvent and pcall(f.RegisterUnitEvent, f, "UNIT_SPELLCAST_SUCCEEDED", "player")) then
    pcall(f.RegisterEvent, f, "UNIT_SPELLCAST_SUCCEEDED")
  end
  if ns.perfWatch then ns.perfWatch(f, "QuestTravel.lua") end
  f:SetScript("OnEvent", function(_, event, unit, _, spell)
    if event == "HEARTHSTONE_BOUND" or event == "PLAYER_BIND_CHANGED" then
      ns.after(1, recordBind)
    elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
      if unit == "player" and spell == HEARTH_SPELL then
        hearthCast = GetTime()
        ns.after(4, landed) -- no loading screen on the same continent
      end
    elseif event == "PLAYER_ENTERING_WORLD" and hearthCast then
      ns.after(2, landed)
    end
  end)
end

-- The quickest boat or zeppelin to the step: a route road whose dock is on your continent, to a map
-- on the step's (another continent, or a zeppelin along your own), with the way back known (its dock
-- is where you land). Several entries can name one ship: the one written for your map and the
-- step's gives the caption.
local planned = {} -- the last answer: the shortcut and the boat leg ask the same question
local function boatPlan(c, px, py, tc, tx, ty, playerMap, stepMap, limit, onward)
  local roads = Q.roads and Q.roads()
  if type(roads) ~= "table" then return end
  local key = table.concat({ px, py, tx, ty, playerMap, stepMap, limit or 0, Q.flightVersion(), walkSpeed(),
    tostring(ns.db().noFlightPlans) }, ":")
  if planned.key == key then return planned.best end
  local best
  for to, froms in pairs(roads) do
    local wt = ns.questWorld and ns.questWorld[to]
    if wt and wt[1] == tc then
      for from, road in pairs(froms) do
        local wp = Q.isRide(road) and not road.class and not road.special and road.waypoint
        local back = roads[from] and roads[from][to]
        local ap = back and back.waypoint
        local dc, dx, dy = world(wp and wp.map, wp and wp.x, wp and wp.y)
        local ac, ax, ay = world(ap and ap.map, ap and ap.x, ap and ap.y)
        local ride = road.seconds or BOAT
        -- (at 40 yards a second, quicker than any flight, it still couldn't win: not worth timing)
        local bar = best and best.seconds + 1 or limit
        if dc and dc == c and ac == tc
            and not (bar and (dist(px, py, dx, dy) + dist(ax, ay, tx, ty)) / 40 + ride > bar) then
          local toDock = tripSeconds(c, px, py, dx, dy, playerMap, wp.map)
          -- walked over a zone border: longer than the straight line (mountains, water, the one road)
          local walked = onFoot(px, py, playerMap, dx, dy, wp.map) / walkSpeed()
          if wp.map ~= playerMap and toDock >= walked and not Q.footYards(px, py, playerMap, dx, dy, wp.map) then toDock = walked * BORDER end
          local seconds = toDock + ride + tripSeconds(tc, ax, ay, tx, ty, ap.map, stepMap)
          local order = seconds + (from == playerMap and 0 or 0.2) + (to == stepMap and 0 or 0.1) + from / 1e6 + to / 1e7
          if not best or order < best.order then best = { road = road, dock = wp, arrive = ap, ride = ride, seconds = seconds, order = order } end
        end
      end
    end
  end
  -- No ride goes there from here (Zephras Isle, whose skyboats only reach one continent): the ride
  -- to a continent that has one.
  if not best and c ~= tc and not onward then
    for to, froms in pairs(roads) do
      for from, road in pairs(froms) do
        local wp = Q.isRide(road) and not road.class and not road.special and road.waypoint
        local ap = roads[from] and roads[from][to] and roads[from][to].waypoint
        local dc, dx, dy = world(wp and wp.map, wp and wp.x, wp and wp.y)
        local ac, ax, ay = world(ap and ap.map, ap and ap.x, ap and ap.y)
        if dc and dc == c and ac and ac ~= c then
          local rest = boatPlan(ac, ax, ay, tc, tx, ty, ap.map, stepMap, nil, true)
          if rest then
            local seconds = tripSeconds(c, px, py, dx, dy, playerMap, wp.map) + (road.seconds or BOAT) + rest.seconds
            local order = seconds + (from == playerMap and 0 or 0.2) + from / 1e6 + to / 1e7
            if not best or order < best.order then best = { road = road, dock = wp, arrive = ap, ride = road.seconds or BOAT, rest = rest, seconds = seconds, order = order } end
          end
        end
      end
    end
  end
  planned.key, planned.best = key, best
  return best
end

local function spellUsable(spell)
  if not try(IsPlayerSpell, spell) then return false end
  local ok = try(C_Spell and C_Spell.IsSpellUsable, spell)
  if ok == nil then ok = try(IsUsableSpell, spell) end
  return ok ~= false
end

local function cityLanding(map)
  for _, n in pairs(nodes or {}) do
    if n.map == map then return n.map, n.x, n.y end
  end
  return map, 50, 50
end

local function routeHearthSoon()
  local _, i = Q.current()
  if not i then return false end
  for _, row in ipairs(Q.upcoming(i, PLANNED_AHEAD)) do
    if row.step.type == "hearth" then return true end
  end
  return false
end

local function minutes(seconds)
  local m = math.floor(seconds / 60 + 0.5)
  return m <= 1 and "a minute" or (m .. " min")
end

local function pickShortcut(step, map, c, px, py, tc, tx, ty, hearthReady, bind, bindName)
  local current -- seconds the arrow's own way takes; nil = no known way to the step's continent
  if c == tc then
    if onFoot(px, py, map, tx, ty, step.map) < MIN_TRIP then return end
    current = tripSeconds(c, px, py, tx, ty, map, step.map)
  end
  if c ~= tc or current * SAVE > MIN_RIDE then
    local boat = boatPlan(c, px, py, tc, tx, ty, map, step.map, current and current * SAVE)
    if boat and (not current or boat.seconds < current * SAVE) then current = boat.seconds end
  end
  local options = {}
  if hearthReady and bind and not routeHearthSoon() then
    local bc, bx, by = world(bind.map, bind.x, bind.y)
    if bc and bc == tc then
      options[#options + 1] = { key = "hearth", item = HEARTHSTONE, gain = HEARTH_GAIN,
        seconds = CAST + LOADING + tripSeconds(tc, bx, by, tx, ty, bind.map, step.map), land = bind, label = "Hearth to " .. Q.plain(bindName) }
    end
  end
  if select(2, try(UnitClass, "player")) == "MAGE" then
    for _, t in ipairs(TELEPORTS) do
      local lm, cx, cy = cityLanding(t.map)
      local lc, lx, ly = world(lm, cx, cy)
      if lc and lc == tc and spellUsable(t.spell) then
        options[#options + 1] = { key = "teleport:" .. t.spell, spell = t.spell, gain = TELEPORT_GAIN,
          seconds = CAST + LOADING + tripSeconds(tc, lx, ly, tx, ty, t.map, step.map), land = { map = lm, x = cx, y = cy }, label = "Teleport to " .. t.name }
      end
    end
  end
  local spotKey = step.map .. ":" .. step.x .. ":" .. step.y
  local last = lastPick[spotKey]
  local previous = last and dist(last.x, last.y, px, py) <= STICK_REACH and last.key or nil
  local best
  for _, o in ipairs(options) do
    local beats = not current or (o.seconds < current * SAVE and current - o.seconds >= o.gain)
    if o.key == previous and current and o.seconds < current then beats = true end
    if beats and (not best or o.seconds < best.seconds) then best = o end
  end
  lastPick[spotKey] = { key = best and best.key or "none", x = px, y = py }
  if best and current then
    best.saved = current - best.seconds
    best.label = best.label .. ": saves about " .. minutes(best.saved)
  end
  return best
end

local function choose(pick)
  local was = chosen and chosen.key
  chosen = pick
  if pick then pick.at = GetTime() end
  if (pick and pick.key) ~= was and ns.placeQuestButtons then ns.after(0, ns.placeQuestButtons) end
end

-- The Hearthstone or a teleport when it beats walking, flying or a boat to the step: nil, caption.
function Q.shortcut(step, map)
  if ns.db().noTravelShortcuts or not step or not step.x or step.type == "hearth" or step.type == "sethearth"
      or step.errand then
    return choose(nil)
  end
  load()
  local _, x, y = Q.position()
  if not (x and nodes) or try(IsInInstance) == true then return choose(nil) end
  local c, px, py = world(map, x, y)
  local tc, tx, ty = world(step.map, step.x, step.y)
  if not (c and tc) then return choose(nil) end
  local cooldown = Q.hearthCooldown()
  local hearthReady = (cooldown or 0) < 30 and (ns.itemCount(HEARTHSTONE) or 1) > 0
  local bind, bindName = Q.hearthSpot()
  local key = table.concat({ step.map, step.x, step.y, map, math.floor(x), math.floor(y), Q.flightVersion(),
    tostring(hearthReady), tostring(bindName), bind and (bind.map .. ":" .. bind.x .. ":" .. bind.y) or "" }, ":")
  if shortcutCache.key ~= key then
    shortcutCache.key = key
    shortcutCache.pick = pickShortcut(step, map, c, px, py, tc, tx, ty, hearthReady, bind, bindName)
  end
  local pick = shortcutCache.pick
  choose(pick)
  if pick then return nil, pick.label end
end

-- What the item button offers for the arrow's shortcut: { item } or { spell }, while the arrow names it.
function Q.shortcutUse()
  if chosen and chosen.at and GetTime() - chosen.at < 3 then return chosen end
end

-- A step on another continent: the quickest boat or zeppelin, and the flight to its dock when that is
-- quicker than riding there, else the road to it. On your own continent too, when a zeppelin beats
-- riding and flying (Grom'gol to the Undercity), except for a Fly step.
function Q.boatLeg(step, map)
  if ns.db().noTravelShortcuts or not step or not step.x then return end
  load()
  local _, x, y = Q.position()
  if not x then return end
  local c, px, py = world(map, x, y)
  local tc, tx, ty = world(step.map, step.x, step.y)
  if not (c and tc) or (c == tc and step.type == "fly") then return end
  local key = table.concat({ step.map, step.x, step.y, map, math.floor(x), math.floor(y), Q.flightVersion(),
    tostring(ns.db().noFlightPlans) }, ":")
  if boatCache.key ~= key then
    local boat
    local own = c == tc and tripSeconds(c, px, py, tx, ty, map, step.map) * SAVE
    if not own or own > MIN_RIDE then
      boat = boatPlan(c, px, py, tc, tx, ty, map, step.map, own)
      if own and boat and boat.seconds >= own then boat = nil end
    end
    boatCache.key, boatCache.boat, boatCache.leg, boatCache.caption = key, boat, nil, nil
    if boat and not ns.db().noFlightPlans then
      local dock = { map = boat.dock.map, x = boat.dock.x, y = boat.dock.y }
      boatCache.leg, boatCache.caption = Q.travelLeg(dock, map)
    end
  end
  local boat = boatCache.boat
  if not boat then return end
  local label = boat.road.label:lower()
  local onward = ", then take the " .. (label:find("zeppelin", 1, true) and "zeppelin" or label:find("deeprun tram", 1, true) and "tram"
    or label:find("skyboat", 1, true) and "skyboat" or label:find("ferry", 1, true) and "ferry" or "boat")
  if boatCache.leg then
    local leg = boatCache.leg
    local pass, way = Q.passLeg(leg, map, x, y)
    if pass then
      pass.flight, pass.to = leg.flight, leg.to
      return pass, way .. ", then fly to " .. (leg.to and short(leg.to) or short(leg.flight))
    end
    return leg, boatCache.caption .. onward
  end
  -- the dock is in another zone: the road there
  local road = boat.dock.map ~= map and Q.roadLeg(boat.dock, map, x, y, dist(px, py, select(2, world(boat.dock.map, boat.dock.x, boat.dock.y))))
  if road then
    local ship = boat.road.label
    return road.waypoint, road.label .. (ship:find("^Take ") and (", then t" .. ship:sub(2)) or onward)
  end
  local pass, way = Q.passLeg(boat.dock, map, x, y)
  if pass then return pass, way .. onward end
  return { map = boat.dock.map, x = boat.dock.x, y = boat.dock.y, leg = true, type = "goto" }, boat.road.label
end

function ns.travelDebugLines()
  load()
  local count, known, plans = 0, 0, nil
  for _, n in pairs(nodes or {}) do
    count = count + 1
    if Q.knownFlight(n.name) then known = known + 1 end
  end
  if cache.plan then plans = short(cache.plan.origin.name) .. " > " .. short(cache.plan.to.name) end
  return { "travel: " .. count .. " flight points for your faction, " .. known .. " known"
    .. " (from flight maps)" .. ", plan: " .. (plans or "walk")
    .. (cache.learn and (", learn " .. short(cache.learn.name)) or ""),
    "travel shortcuts: " .. (ns.db().noTravelShortcuts and "off" or "on") .. ", hearth to "
    .. tostring(select(2, Q.hearthSpot()) or Q.bindLocation() or "unknown")
    .. (ns.charDB().hearthSpot and " (spot learned)" or "") .. ", now: "
    .. (Q.shortcutUse() and Q.shortcutUse().label or "none")
    .. (boatCache.boat and (", boat: " .. boatCache.boat.road.label) or "") }
end

-- The whole trip to a step as rows for the step window: { { text, seconds, kind }, ... }, the first
-- one what the arrow says now, and the seconds they add up to. `caption` is the arrow's. Nil when one
-- leg (or none) is left. Reads what the arrow just planned and changes none of its choices.
local TRIP_ROWS, TRIP_MIN = 7, 60

function Q.tripPlan(spot, map, caption, name)
  if type(caption) ~= "string" or not (spot and spot.x) or Q.inFlight() or caption:find("^Learn .+ on the way$") then return end
  load()
  local _, x, y = Q.position()
  local c, px, py = world(map, x, y)
  local tc, tx, ty = world(spot.map, spot.x, spot.y)
  if not (x and c and tc and nodes) then return end
  local rows, speed = {}, walkSpeed()
  local function add(text, seconds, kind) rows[#rows + 1] = { text = text, seconds = seconds, kind = kind } end

  local function foot(ax, ay, amap, bx, by, bmap, last)
    local list, left = Q.passList(ax, ay, amap, bx, by, bmap)
    local yards = onFoot(ax, ay, amap, bx, by, bmap)
    -- the walking map's own line from where you stand: one leg, as long as it really is
    local lead = ax == px and ay == py and ns.questArrowGoal and ns.questArrowGoal()
    local line = lead and lead.lead
    if line then
      local w = line.line.world == c and line.line
      local n = w and w.n
      if n and math.abs(w.north[n] - bx) + math.abs(w.west[n] - by) < 60 then list, yards = nil, line.yards end
    end
    -- one open border, crossed beside its road
    if list and #list == 1 and yards < list[1].yards + left - 1 then list = nil end
    for _, pass in ipairs(list or {}) do add(pass.label, pass.yards / speed, "goto") end
    yards = list and left or yards
    if yards > 25 then add(last, yards / speed, "last") end
  end

  local function fly(ax, ay, amap, origin, to, bx, by, bmap, last)
    local known = origin.only or Q.knownFlight(origin.name)
    foot(ax, ay, amap, origin.wx, origin.wy, origin.map,
      known and ("Go to the flight master at " .. short(origin.name)) or ("Learn the " .. short(origin.name) .. " flight path"))
    add("Fly to " .. short(to.name), flightSeconds(origin, to), "fly")
    foot(to.wx, to.wy, to.map, bx, by, bmap, last)
  end

  -- From where you stand it's the arrow's own flight; from a dock or an inn the quickest one.
  local function trip(ax, ay, amap, target, last, mine)
    local ac, bx, by = world(target.map, target.x, target.y)
    local origin, to
    if mine then
      if not ns.db().noFlightPlans and Q.travelLeg(target, map) and cache.plan then origin, to = cache.plan.origin, cache.plan.to end
    else
      origin, to = select(2, tripSeconds(ac, ax, ay, bx, by, amap, target.map))
    end
    if origin then fly(ax, ay, amap, origin, to, bx, by, target.map, last) else foot(ax, ay, amap, bx, by, target.map, last) end
  end

  local function ride(ax, ay, amap, boat, last, mine)
    local label = boat.road.label
    local low = label:lower()
    trip(ax, ay, amap, boat.dock, "Go to the " .. (low:find("tram", 1, true) and "tram station" or low:find("zeppelin", 1, true)
      and "zeppelin tower" or low:find("skyboat", 1, true) and "skyboat pier" or "dock"), mine)
    local ferry = label:match("for the (.+ ferry)$") -- (its label starts with the portal down to it)
    add(ferry and ("Take the " .. ferry) or label, boat.ride, "boat")
    local _, lx, ly = world(boat.arrive.map, boat.arrive.x, boat.arrive.y)
    if boat.rest then ride(lx, ly, boat.arrive.map, boat.rest, last) else trip(lx, ly, boat.arrive.map, spot, last) end
  end

  local last = "Then on to " .. (name or "the step")
  local pick = Q.shortcutUse()
  if pick and pick.land and caption == pick.label then
    add((pick.label:gsub(": saves about.*", "")), CAST + LOADING, "hearth")
    local _, lx, ly = world(pick.land.map, pick.land.x, pick.land.y)
    trip(lx, ly, pick.land.map, spot, last)
  elseif boatCache.boat and Q.boatLeg(spot, map) then
    ride(px, py, map, boatCache.boat, last, true)
  elseif c == tc then
    trip(px, py, map, spot, last, true)
  else
    return
  end

  -- The first row says what the arrow says, whichever road it named.
  local now, first = caption:gsub(", then .*", ""), rows[1]
  local flies = false
  for _, r in ipairs(rows) do if r.kind == "fly" then flies = true end end
  if not first or (now:find("^Fly to") and not flies) then return end
  if first.kind == "goto" then
    first.text = now
  elseif first.kind == "last" and first.text == last and not now:find("^Travel to") and not now:find("^Ride to")
      and not now:find("^Objective") then
    table.insert(rows, 1, { text = now, kind = "goto" })
  end
  local total = 0
  for _, r in ipairs(rows) do total = total + (r.seconds or 0) end
  if #rows < 2 or total < TRIP_MIN then return end
  while #rows > TRIP_ROWS do -- a very long way on foot: the middle in one row
    local a, b = table.remove(rows, TRIP_ROWS - 1), rows[TRIP_ROWS - 1]
    if b == rows[#rows] then rows[TRIP_ROWS - 2].seconds = (rows[TRIP_ROWS - 2].seconds or 0) + a.seconds
    else b.seconds, b.text = (b.seconds or 0) + a.seconds, "Then on through the next passes" end
  end
  return rows, total
end

-- "4 min", "40 sec"
function Q.tripTime(seconds)
  if not seconds then return "" end
  if seconds < 55 then return math.max(5, math.floor(seconds / 5 + 0.5) * 5) .. " sec" end
  return math.floor(seconds / 60 + 0.5) .. " min"
end
