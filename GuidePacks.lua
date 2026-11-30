-- This is the public guide-pack contract. The route engine consumes copies
-- of validated data. Only this table and its documented fields are public.
local _, ns = ...
local packs, guides, locked = {}, {}, false
local actions = { accept = true, complete = true, turnin = true, goto = true, note = true }
local questActions = { accept = true, complete = true, turnin = true }

local function identifier(value)
  return type(value) == "string" and #value <= 64 and value:match("^[%a][%w_%-]*$")
end

local function text(value, limit)
  return type(value) == "string" and #value <= limit and value:find("%S") and not value:find("[^ -~]")
    and not value:find("|", 1, true)
end

local function integer(value, low, high)
  return type(value) == "number" and value >= low and value <= high and value % 1 == 0
end

local function coordinate(value)
  return type(value) == "number" and value >= 0 and value <= 100
end

local function array(value, max)
  if type(value) ~= "table" or getmetatable(value) or #value == 0 or #value > max then return false end
  local size = #value
  for k in pairs(value) do if not integer(k, 1, size) then return false end end
  for i = 1, size do if rawget(value, i) == nil then return false end end
  return true
end

local function readStep(step)
  if type(step) ~= "table" or getmetatable(step) or not actions[step.kind]
      or not text(step.text, 1000) then return nil, "invalid kind or text" end
  if questActions[step.kind] then
    if not integer(step.questID, 1, 2147483647) or not text(step.title, 100) then
      return nil, "quest steps require questID and title"
    end
  elseif step.questID ~= nil or (step.title ~= nil and not text(step.title, 100)) then
    return nil, "invalid travel or note fields"
  end
  if step.npc ~= nil and not text(step.npc, 100) then return nil, "invalid npc" end
  local hasPoint = step.mapID ~= nil or step.x ~= nil or step.y ~= nil
  if (hasPoint or step.kind == "goto") and (not integer(step.mapID, 1, 2147483647)
      or not coordinate(step.x) or not coordinate(step.y)) then
    return nil, "waypoints require mapID, x and y"
  end
  return { type = step.kind, quest = step.questID, name = step.title, text = step.text,
    map = step.mapID, x = step.x, y = step.y, npc = step.npc }
end

local function readGuide(packID, packTitle, guide)
  if type(guide) ~= "table" or getmetatable(guide) or not identifier(guide.id)
      or not text(guide.title, 80) or not integer(guide.mapID, 1, 2147483647)
      or not integer(guide.minLevel, 1, 60) or not array(guide.steps, 250) then
    return nil, "invalid guide id, title, mapID, minLevel or steps"
  end
  if guide.faction ~= nil and guide.faction ~= "Alliance" and guide.faction ~= "Horde" then
    return nil, "faction must be Alliance or Horde"
  end
  if guide.prep ~= nil and type(guide.prep) ~= "boolean" then return nil, "prep must be a boolean" end
  if guide.summary ~= nil and not text(guide.summary, 360) then return nil, "invalid summary" end

  local id = "pack:" .. packID:lower() .. ":" .. guide.id:lower()
  local section = { id = id, title = guide.title, zone = guide.mapID, levels = { guide.minLevel, 60 },
    side = true, category = "special", pack = packTitle, faction = guide.faction, steps = {} }
  local task = guide.prep and { id = id, guide = id, title = guide.title, level = guide.minLevel,
    priority = packTitle, summary = guide.summary or guide.title, steps = {} }
  for i, source in ipairs(guide.steps) do
    local step, reason = readStep(source)
    if not step then return nil, "step " .. i .. ": " .. reason end
    section.steps[i] = step
    if task then
      local label = step.name or (step.type == "goto" and "Travel" or "Note")
      local prefix = ({ accept = "Accept: ", complete = "Objectives: ", turnin = "Turn in: " })[step.type]
      task.steps[i] = { (prefix or "") .. label, step.text, step.quest, step.type }
    end
  end
  section.prep = task or nil
  return section
end

LevelingCodexAPI = { GUIDE_PACK_API_VERSION = 1 }

function LevelingCodexAPI.RegisterGuidePack(id, spec)
  if locked then return false, "registration is closed after login" end
  if not identifier(id) then return false, "invalid pack id" end
  id = id:lower()
  if packs[id] then return false, "pack already registered" end
  if type(spec) ~= "table" or getmetatable(spec) or spec.apiVersion ~= 1
      or not text(spec.title, 64) or not array(spec.guides, 50) then
    return false, "invalid API version, pack title or guides"
  end
  local pending, seen = {}, {}
  for i, guide in ipairs(spec.guides) do
    local section, reason = readGuide(id, spec.title, guide)
    if not section then return false, "guide " .. i .. ": " .. reason end
    if seen[section.id] then return false, "duplicate guide id" end
    seen[section.id], pending[i] = true, section
  end
  packs[id] = true
  for _, section in ipairs(pending) do guides[#guides + 1] = section end
  return true
end

ns.guidePacks = {}
function ns.guidePacks.lock()
  locked = true
  table.sort(guides, function(a, b) return a.id < b.id end)
end

function ns.guidePacks.sections(faction)
  local list = {}
  for _, section in ipairs(guides) do
    if not section.faction or section.faction == faction then list[#list + 1] = section end
  end
  return list
end
