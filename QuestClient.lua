-- Client quest and map reads shared by independently loaded features.
local _, ns = ...
local Q = {}
ns.quests = Q

local function result(ok, ...)
  if ok then return ... end
  return nil -- a missing or failing API reads as nil (tonumber(try(...)) stays safe)
end

function Q.try(fn, ...) return result(ns.try(fn, ...)) end
local try = Q.try
function Q.itemCount(item)
  -- ns.itemCount: C_Item first, and an item named by text is counted by its ID too
  -- (Forever's count by name can say 0 for what is in your bags)
  return ns.itemCount(item) or 0
end

function Q.plain(value)
  if not ns.english then return ns.plain(value) end -- the client's own names, in letters its font has
  return (ns.plain(value):gsub("[\128-\255]", ""))
end
-- Inside a dungeon or raid the client's map position isn't on the maps the route's spots use (Forever's
-- Krol'dok Stronghold, 2026-12-11: the minimap arrow spun every way while walking inside), so the arrow,
-- the minimap pins and the map pin step aside there. Every step inside a dungeon has no spot anyway.
local INSTANCED = { party = true, raid = true, scenario = true }
function Q.inInstanceMap()
  local _, kind = try(GetInstanceInfo)
  return INSTANCED[kind] == true
end
function Q.inFlight()
  local taxi = try(UnitOnTaxi, "player")
  return taxi == true or taxi == 1
end

-- Read once a frame: the arrow, the minimap pins, the step window's tick and the trail all ask, and
-- each read makes the client build a new position table (GetTime is the same all through a frame;
-- tests/run.py turns this off, since scenarios move you without moving the clock).
Q.POSITION_CACHE = true
local posAt, posMap, posX, posY
local function readPosition()
  local map = try(C_Map and C_Map.GetBestMapForUnit, "player")
  if type(map) ~= "number" or map <= 0 then return end
  local pos = try(C_Map.GetPlayerMapPosition, map, "player")
  local x, y = pos and pos.x, pos and pos.y
  if pos and type(pos.GetXY) == "function" then x, y = try(pos.GetXY, pos) end
  if type(x) == "number" and type(y) == "number" and x >= 0 and x <= 1 and y >= 0 and y <= 1
      and (x ~= 0 or y ~= 0) then
    return map, x * 100, y * 100
  end
  return map
end
function Q.position()
  local t = Q.POSITION_CACHE and type(GetTime) == "function" and GetTime() or nil
  if t and t == posAt then return posMap, posX, posY end
  posMap, posX, posY = readPosition()
  posAt = t
  return posMap, posX, posY
end

function Q.vector(step, map, x, y, size)
  if not (step and x and y and step.x and step.y and step.map == map) then return end
  local width, height
  if size then width, height = size[1], size[2]
  else width, height = try(C_Map and C_Map.GetMapWorldSize, map) end
  -- The client's own table (QuestFlightData.lua) when the route and the API don't know the map.
  local w = not (type(width) == "number" and width > 0) and ns.questWorld and ns.questWorld[map]
  if w then width, height = w[5], w[4] end
  if not (type(width) == "number" and width > 0 and type(height) == "number" and height > 0) then return end
  local east, north = (step.x - x) * width / 100, (y - step.y) * height / 100
  return math.atan2(east, north), math.sqrt(east * east + north * north)
end

local function classicObjectives(i)
  local count = try(GetNumQuestLeaderBoards, i)
  if type(count) ~= "number" then return end
  local rows = {}
  for n = 1, count do
    local label, kind, done = try(GetQuestLogLeaderBoard, n, i)
    if type(label) == "string" then
      local have, need = label:match("(%d+)%s*/%s*(%d+)")
      rows[#rows + 1] = { text = label, finished = done == true or done == 1, type = type(kind) == "string" and kind or nil,
        numFulfilled = tonumber(have), numRequired = tonumber(need) }
    else
      rows[#rows + 1] = {} -- Keep objective indices aligned when a leaderboard row is unavailable.
    end
  end
  return rows
end

function Q.readLog(removed, questNames)
  local newLog = {}
  local modern = try(C_QuestLog and C_QuestLog.GetNumQuestLogEntries)
  local classic = try(GetNumQuestLogEntries) or 0
  for i = 1, math.max(modern or 0, classic) do
    local info = try(C_QuestLog and C_QuestLog.GetInfo, i)
    local id, title, questLevel, done
    if type(info) == "table" and not info.isHeader then
      id = info.questID or try(C_QuestLog.GetQuestIDForLogIndex, i)
      title, questLevel, done = info.title, info.level, info.isComplete
    elseif info == nil and i <= classic then
      local _, header, questID
      title, questLevel, _, header, _, done, _, questID = try(GetQuestLogTitle, i)
      if not header then id = questID end
    elseif info == nil and i <= (modern or 0) then
      id = try(C_QuestLog.GetQuestIDForLogIndex, i)
    end
    if type(id) == "number" and id > 0 and not removed[id] then
      local objectives = try(C_QuestLog and C_QuestLog.GetQuestObjectives, id)
      if type(objectives) ~= "table" or #objectives == 0 then objectives = classicObjectives(i) end
      local complete, readyForTurnIn
      local ready = done == true or done == 1
      if not ready then
        complete = try(C_QuestLog and C_QuestLog.IsComplete, id)
        if complete ~= true then readyForTurnIn = try(C_QuestLog and C_QuestLog.ReadyForTurnIn, id) end
        ready = complete == true or readyForTurnIn == true
      end
      if not ready and objectives and #objectives > 0 then
        ready = true
        for _, row in ipairs(objectives) do
          if row.finished ~= true and row.finished ~= 1 then ready = false; break end
        end
      end
      -- A failed quest (an escort who died, a timer that ran out): -1 in the classic log, else its own call.
      local failed = done == -1 or try(C_QuestLog and C_QuestLog.IsFailed, id) == true
      if failed then ready = false end
      local readyKnown = done ~= nil or complete ~= nil or readyForTurnIn ~= nil or (objectives and #objectives > 0)
      newLog[id] = { title = title or questNames[id], level = questLevel, objectives = objectives or {},
        ready = ready, readyKnown = readyKnown, failed = failed or nil, index = i }
    end
  end
  return newLog
end

function Q.logCapacity()
  local count = 0
  for _ in pairs(Q.logEntries()) do count = count + 1 end
  local max = try(C_QuestLog and C_QuestLog.GetMaxNumQuestsCanAccept)
  if type(max) ~= "number" or max <= 0 then
    max = type(MAX_QUESTLOG_QUESTS) == "number" and MAX_QUESTLOG_QUESTS or nil
  end
  return count, max
end

-- Quests in your log that no guide of yours uses, then grey ones not yet finished (little XP
-- left), for the library's cleanup list.
function Q.abandon(id)
  local entry = Q.log(id)
  if not entry then return false end
  id = entry.realID or id -- the version of a same-named quest you hold (Q.SAME_QUESTS)
  local L = C_QuestLog
  if L and type(L.SetSelectedQuest) == "function" and type(L.SetAbandonQuest) == "function"
      and type(L.AbandonQuest) == "function" then
    try(L.SetSelectedQuest, id)
    try(L.SetAbandonQuest)
    try(L.AbandonQuest)
    return true
  end
  if entry.index and type(SelectQuestLogEntry) == "function" and type(SetAbandonQuest) == "function"
      and type(AbandonQuest) == "function" then
    try(SelectQuestLogEntry, entry.index)
    try(SetAbandonQuest)
    try(AbandonQuest)
    return true
  end
  return false
end


local log, completed, removed = {}, {}, {}
local empty = {}
function Q.rows() return empty, empty, empty, UnitLevel("player") or 1, nil, empty end
function Q.routeItems() return empty end
function Q.pins() return empty end
function Q.current() end
function Q.questMatch() end
function Q.section() end
function Q.chainInfo() end
function Q.eliteName() end
function Q.questName(id) return (log[id] or {}).title or try(C_QuestLog and C_QuestLog.GetTitleForQuestID, id) end
function Q.log(id) return log[id] end
function Q.logEntries() return log end
function Q.guidanceMode() return "off" end
function Q.guideEnabled() return false end
function Q.turnedIn(id)
  if completed[id] then return true end
  local done = try(C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted, id)
  if done ~= true and done ~= 1 then done = try(IsQuestFlaggedCompleted, id) end
  return done == true or done == 1
end

function Q.startClient()
  local function update(event, a, b)
    if event == "QUEST_ACCEPTED" then
      local id = tonumber(b) or tonumber(a)
      if id then removed[id] = nil end
    elseif event == "QUEST_TURNED_IN" or event == "QUEST_REMOVED" then
      local id = tonumber(a)
      if id then
        removed[id] = true
        if event == "QUEST_TURNED_IN" then completed[id] = true end
      end
    end
    log = Q.readLog(removed, empty)
    if ns.refreshTab then ns.refreshTab("prep") end
  end
  local frame = CreateFrame("Frame")
  for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "QUEST_LOG_UPDATE", "QUEST_ACCEPTED", "QUEST_REMOVED", "QUEST_TURNED_IN", "QUEST_QUERY_COMPLETE" }) do
    pcall(frame.RegisterEvent, frame, event)
  end
  if ns.perfWatch then ns.perfWatch(frame, "QuestClient.lua") end
  frame:SetScript("OnEvent", function(_, ...) update(...) end)
  update()
  try(QueryQuestsCompleted)
end
