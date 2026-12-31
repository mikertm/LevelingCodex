-- Working side by side with quest tracker: its settings decide who auto-accepts and turns in,
-- and its hold-back key stops the Codex too. Everything is read at call time and never errors:
-- quest tracker may be missing, still loading, or a version with other settings.
local _, ns = ...
local M = {}
ns.questSupport = M

local function profile()
  local q = _G.Questie
  local db = type(q) == "table" and q.db
  local p = type(db) == "table" and db.profile
  if type(p) == "table" then return p end
end

function M.loaded() return profile() ~= nil end

function M.autoAccept()
  local p = profile()
  if not p then return false end
  if type(p.autoAccept) == "table" then return p.autoAccept.enabled == true end
  return p.autoaccept == true
end

function M.autoComplete()
  local p = profile()
  return p ~= nil and p.autocomplete == true
end

-- quest tracker's own party chat lines: "objectives" (an objective finished) or "items" (an item that
-- starts a quest), said in a party when its announce channel is "party" or "both" and it isn't shut up.
local ANNOUNCE = { objectives = "questAnnounceObjectives", items = "questAnnounceItems",
  accepted = "questAnnounceAccepted", turnedIn = "questAnnounceCompleted" }

function M.announces(kind)
  local p = profile()
  if not p or p.questieShutUp == true or not ANNOUNCE[kind] then return false end
  local channel = p.questAnnounceChannel
  return (channel == "party" or channel == "both") and p[ANNOUNCE[kind]] == true
end

local KEYS = { shift = { "Shift", "IsShiftKeyDown" }, ctrl = { "Ctrl", "IsControlKeyDown" }, alt = { "Alt", "IsAltKeyDown" } }

local function key()
  local p = profile()
  return p and type(p.autoModifier) == "string" and KEYS[p.autoModifier]
end

-- quest tracker's key when it isn't Alt (Alt already holds the Codex back).
function M.keyName()
  local k = key()
  if k and k[1] ~= "Alt" then return k[1] end
end

function M.modifierHeld()
  local k = key()
  if not k then return false end
  local ok, down = ns.try(_G[k[2]])
  return ok and down ~= nil and down ~= false -- older clients return 1/nil
end

local function scaleOf(frame)
  local ok, s = ns.try(frame.GetEffectiveScale, frame)
  return ok and type(s) == "number" and s > 0 and s or 1
end

-- external quest tracker, when shown and laid out, and which side of it the step window goes:
-- "left" for a tracker on the right half of the screen, else "right".
function M.trackerSide()
  local tracker = _G.Questie_BaseFrame
  if type(tracker) ~= "table" or type(tracker.IsShown) ~= "function" then return end
  local ok, shown = ns.try(tracker.IsShown, tracker)
  if not ok or not shown then return end
  local cok, cx = ns.try(tracker.GetCenter, tracker)
  local wok, width = ns.try(UIParent.GetWidth, UIParent)
  if not cok or type(cx) ~= "number" or not wok or type(width) ~= "number" then return end
  local onRight = cx * scaleOf(tracker) > width * scaleOf(UIParent) / 2
  return tracker, onRight and "left" or "right"
end

-- quest database, through its public quest data API API. The check runs once per quest data API table
-- (a /reload makes a new one); a failure, or a later read error, turns it off for good.
local db -- { lib, ok, reason, zones, zoneCount }
M.arrowState = "waiting"

-- A Lua source string returning AreaId -> UiMapID, run with nothing in its environment.
local function zoneTable(src)
  if type(src) ~= "string" or type(loadstring) ~= "function" then return end
  local fn = loadstring(src)
  if not fn then return end
  if type(setfenv) == "function" then setfenv(fn, {}) end
  local ok, t = pcall(fn)
  if not ok or type(t) ~= "table" then return end
  local out = {}
  for area, map in pairs(t) do
    if type(area) == "number" and type(map) == "number" then out[area] = map end
  end
  return out
end

local function check(lib)
  local state = { lib = lib }
  local ok, passed = ns.try(lib.RequireContract, 1)
  if not ok or passed ~= true then
    state.reason = "contract check failed"
    return state
  end
  local support = type(lib.Support) == "table" and lib.Support
  local gok, zoneDB = ns.try(support and support.Get, "ZoneDB")
  local private = gok and type(zoneDB) == "table" and type(zoneDB.private) == "table" and zoneDB.private
  local zones = private and zoneTable(private.areaIdToUiMapId)
  if zones then
    for area, map in pairs(zoneTable(private.areaIdToUiMapIdOverride) or {}) do zones[area] = map end
    local count = 0
    for area, map in pairs(zones) do
      if map == 0 then zones[area] = nil else count = count + 1 end
    end
    state.zones, state.zoneCount = zones, count
  end
  if not state.zoneCount or state.zoneCount == 0 then
    state.reason = "no zone table"
    return state
  end
  state.ok = true
  return state
end

local function now()
  local ok, t = ns.try(GetTime)
  return ok and type(t) == "number" and t or 0
end

-- A failed check or read error gets one more try 10 s later (quest database may still be starting).
local RETRY = 10

function M.usable()
  local lib = _G.LibQuestieDB
  if type(lib) ~= "table" then return false, "not installed" end
  if not db or db.lib ~= lib then
    db = check(lib)
    if not db.ok then db.retryAt = now() + RETRY end
    M.arrowState = "waiting"
  elseif not db.ok and db.retryAt and now() >= db.retryAt then
    db = check(lib)
    db.retried = true
    M.arrowState = "waiting"
  end
  return db.ok == true, db.reason
end

function M.mapFor(area)
  if M.usable() then return db.zones[area] end
end

function M.disable(reason)
  if M.usable() then
    db.ok, db.reason = false, reason
    if not db.retried then db.retryAt = now() + RETRY end
  end
end

-- The last-mile arrow: once you reach a kill/collect step's camp, the nearest spawn of
-- something you still need. Distances in yards; first guesses, tuned in game.
local CAMP_ENTER, CAMP_LEAVE, SPAWN_RANGE = 200, 300, 400
local VISITED_FOR = 90 -- a spawn you stood at is skipped this long (its mob is likely dead)
local EMPTY_RETRY = 5  -- an empty spawn list is looked up again after this long
local campStep, inCamp
local buildJob
local cacheKey, candidates, builtAt
local visited = {}

-- Matching uses the client's own text (lower-cased), not ns.plain: on a Cyrillic or Asian
-- client ns.plain would strip the names to nothing. Only display goes through ns.plain.
local function lower(s) return type(s) == "string" and s:lower() or "" end

local function finished(obj) return obj.finished == true or obj.finished == 1 end

local function text(s) if type(s) == "string" and s ~= "" then return s end end

-- quest database's objectives for a quest as { name, sources = { { kind, id } } }.
local function entries(lib, quest)
  local out = {}
  local groups = lib.Quest.objectives(quest)
  if type(groups) ~= "table" then return out end
  local function add(name, sources)
    if type(name) == "string" and name ~= "" and #sources > 0 then out[#out + 1] = { name = name, sources = sources } end
  end
  for _, row in ipairs(type(groups[1]) == "table" and groups[1] or {}) do
    add(text(row[2]) or lib.Npc.name(row[1]), { { "npc", row[1] } })
  end
  for _, row in ipairs(type(groups[2]) == "table" and groups[2] or {}) do
    add(text(row[2]) or lib.Object.name(row[1]), { { "object", row[1] } })
  end
  for _, row in ipairs(type(groups[3]) == "table" and groups[3] or {}) do
    local sources = {}
    for _, id in ipairs(lib.Item.npcDrops(row[1]) or {}) do sources[#sources + 1] = { "npc", id } end
    for _, id in ipairs(lib.Item.objectDrops(row[1]) or {}) do sources[#sources + 1] = { "object", id } end
    add(text(row[2]) or lib.Item.name(row[1]), sources)
  end
  for _, row in ipairs(type(groups[5]) == "table" and groups[5] or {}) do
    local sources = {}
    for _, id in ipairs(type(row[1]) == "table" and row[1] or {}) do sources[#sources + 1] = { "npc", id } end
    add(text(row[3]) or lib.Npc.name(row[2]), sources)
  end
  return out
end

local function names(entry, lines)
  local name = lower(entry.name)
  if name == "" then return false end
  for _, line in ipairs(lines) do
    if line:find(name, 1, true) then return true end
  end
  return false
end

-- The entries the unfinished log objectives name. When a line matches none (another client
-- language, a renamed objective) or the log gives no lines at all, every entry counts except
-- those a finished line names.
local function needed(list, texts, doneTexts, noLines)
  if noLines then return list end
  local picked = {}
  for _, text in ipairs(texts) do
    local found = false
    for _, entry in ipairs(list) do
      if names(entry, { text }) then found = true end
    end
    if not found then
      local wide = {}
      for _, entry in ipairs(list) do
        if not names(entry, doneTexts) then wide[#wide + 1] = entry end
      end
      return wide
    end
  end
  for _, entry in ipairs(list) do
    if names(entry, texts) then picked[#picked + 1] = entry end
  end
  return picked
end

-- Read in slices (2026-12-10: a quest with many droppers was a 69 ms frame right after accepting it):
-- inside M.BUILD_MS of the clock a frame, the rest on the next frames; the arrow points at the step
-- meanwhile.
M.BUILD_MS = 2
local sliceStart
local function pause(sliced)
  if sliced and sliceStart and debugprofilestop() - sliceStart >= M.BUILD_MS then
    coroutine.yield()
    sliceStart = debugprofilestop()
  end
end

local function build(step, texts, doneTexts, noLines, sliced)
  local lib, Q = _G.LibQuestieDB, ns.quests
  local spots = {}
  for _, entry in ipairs(needed(entries(lib, step.quest), texts, doneTexts, noLines)) do
    for _, source in ipairs(entry.sources) do
      pause(sliced)
      local entity = source[1] == "npc" and lib.Npc or lib.Object
      local spawns = entity.spawns(source[2])
      if type(spawns) == "table" then
        local plain, phased = {}, {}
        for area, list in pairs(spawns) do
          if M.mapFor(area) == step.map and type(list) == "table" then
            for i, at in ipairs(list) do
              if i % 50 == 0 then pause(sliced) end
              if type(at) == "table" and type(at[1]) == "number" and type(at[2]) == "number" then
                local into = (type(at[3]) == "number" and at[3] ~= 0) and phased or plain
                into[#into + 1] = at
              end
            end
          end
        end
        local name = ns.plain(text(entity.name(source[2])) or "")
        if name == "" then name = ns.plain(entry.name) end
        if name == "" then name = "Objective" end
        for _, at in ipairs(#plain > 0 and plain or phased) do
          local spot = { map = step.map, x = at[1], y = at[2], name = name }
          local _, fromCamp = Q.vector(step, step.map, spot.x, spot.y)
          if fromCamp and fromCamp <= SPAWN_RANGE then spots[#spots + 1] = spot end
        end
      end
    end
  end
  return spots
end

function M.nearest(step, map, x, y)
  if not M.usable() then return end
  if ns.db().noNearestSpawn then
    M.arrowState = "setting off"
    return
  end
  local Q = ns.quests
  local entry = step and step.quest and Q.log(step.quest)
  -- atSpot: you summon the creature at the step's own spot, so its recorded spawn doesn't matter.
  if step and step.atSpot then
    campStep, inCamp = nil, false
    M.arrowState = "step's own spot"
    return
  end
  if not (entry and not entry.ready and step.type == "complete" and step.map and step.x and step.y and map == step.map) then
    campStep, inCamp = nil, false -- coming back to a step starts outside its camp
    M.arrowState = "waiting"
    return
  end
  if step ~= campStep then campStep, inCamp = step, false end
  local _, fromCamp = Q.vector(step, map, x, y)
  if not fromCamp then
    M.arrowState = "no map scale"
    return
  end
  if inCamp then inCamp = fromCamp <= CAMP_LEAVE else inCamp = fromCamp <= CAMP_ENTER end
  if not inCamp then
    M.arrowState = "outside the camp"
    return
  end
  local open, texts, doneTexts = {}, {}, {}
  local rows = entry.objectives or {}
  for i, obj in ipairs(rows) do
    if finished(obj) then
      doneTexts[#doneTexts + 1] = lower(obj.text)
    elseif not step.objectiveIndex or step.objectiveIndex == i then
      open[#open + 1] = i
      texts[#texts + 1] = lower(obj.text)
    end
  end
  local noLines = #rows == 0 and not step.objectiveIndex
  -- Counts change with every kill; only the names and which objectives are open matter.
  local labels = (table.concat(texts, "|") .. "#" .. table.concat(doneTexts, "|")):gsub("%d", "")
  local key = tostring(step) .. ":" .. table.concat(open, ",") .. ":" .. labels
  local t = now()
  if key ~= cacheKey or (#candidates == 0 and t - builtAt >= EMPTY_RETRY) then
    local sliced = type(debugprofilestop) == "function" and coroutine and coroutine.create and true or false
    if not sliced then
      local ok, result = pcall(build, step, texts, doneTexts, noLines)
      if not ok then
        M.disable("read failed: " .. tostring(result):sub(1, 80))
        return
      end
      if key ~= cacheKey then visited = {} end
      cacheKey, candidates, builtAt = key, result, t
    else
      if not (buildJob and buildJob.key == key) then
        buildJob = { key = key, co = coroutine.create(function() return build(step, texts, doneTexts, noLines, true) end) }
      end
      local job = buildJob
      local ok, result
      if job.result then
        ok, result = true, job.result
      elseif coroutine.status(job.co) == "dead" then
        ok, result = true, {}
      else
        sliceStart = debugprofilestop()
        ok, result = coroutine.resume(job.co)
        sliceStart = nil
        if ok and coroutine.status(job.co) == "dead" then job.result = result or {} end
      end
      if buildJob ~= job then return end
      if not ok then
        buildJob = nil
        M.disable("read failed: " .. tostring(result):sub(1, 80))
        return
      end
      if not job.result then
        M.arrowState = "reading spawns"
        -- the next slices run a frame apart; the paint after the last one takes the list
        if not job.ticking and ns.after then
          job.ticking = true
          local function more()
            if buildJob ~= job or coroutine.status(job.co) == "dead" then return end
            sliceStart = debugprofilestop()
            local fine, res = coroutine.resume(job.co)
            sliceStart = nil
            if buildJob ~= job then return end
            if not fine then buildJob = nil; M.disable("read failed: " .. tostring(res):sub(1, 80)); return end
            if coroutine.status(job.co) == "dead" then job.result = res or {}; return end
            ns.after(0, more)
          end
          ns.after(0, more)
        end
        return
      end
      buildJob = nil
      if key ~= cacheKey then visited = {} end
      cacheKey, candidates, builtAt = key, result or {}, t
    end
  end
  -- The nearest spawn, skipping ones you stood at in the last VISITED_FOR seconds (unless
  -- you're still standing there, or every spawn was visited).
  local best, bestYards, any, anyYards
  for _, spot in ipairs(candidates) do
    local _, yards = Q.vector(spot, map, x, y)
    if yards then
      local here = yards <= Q.arrived("spawn")
      if here then visited[spot] = t end
      if not anyYards or yards < anyYards then any, anyYards = spot, yards end
      local fresh = here or not visited[spot] or t - visited[spot] >= VISITED_FOR
      if fresh and (not bestYards or yards < bestYards) then best, bestYards = spot, yards end
    end
  end
  best = best or any
  if not best then
    M.arrowState = "inside the camp, no spawns"
    return
  end
  M.arrowState = "inside the camp, " .. #candidates .. " spawns, nearest " .. best.name
  return best, best.name
end

local function onOff(on) return on and "on" or "off" end

function ns.questSupportDebugLines()
  local lines = {}
  if M.loaded() then
    local meta = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
    local ok, version = ns.try(meta, "Questie", "Version")
    local k = key()
    lines[#lines + 1] = "quest tracker: loaded (version " .. (ok and version and tostring(version) or "?") .. "), auto-accept "
      .. onOff(M.autoAccept()) .. ", auto-complete " .. onOff(M.autoComplete()) .. ", key " .. (k and k[1] or "none")
  else
    lines[#lines + 1] = "quest tracker: not loaded"
  end
  if ns.questViewerPlacement then lines[#lines + 1] = "Step window: " .. ns.questViewerPlacement() end
  local usable, reason = M.usable()
  if usable then
    local lib = _G.LibQuestieDB
    lines[#lines + 1] = "quest database: contract " .. tostring(lib.contractVersion) .. " (" .. tostring(lib.readMode) .. "), "
      .. db.zoneCount .. " zone maps, arrow: " .. M.arrowState
  elseif reason == "not installed" then
    lines[#lines + 1] = "quest database: not installed"
  else
    lines[#lines + 1] = "quest database: off (" .. tostring(reason) .. ")"
  end
  return lines
end
