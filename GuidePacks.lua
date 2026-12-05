-- The public guide pack API (GUIDE_PACK_API.md). Other addons register guides with
-- LevelingCodexAPI.RegisterGuidePack before PLAYER_LOGIN; the route engine reads copies of the
-- validated data through ns.guidePacks. Only LevelingCodexAPI and its documented fields are public.
local _, ns = ...

local API_VERSION = 2
local MAX_GUIDES, MAX_STEPS, MAX_ERRORS = 200, 1000, 25

local packs, packOrder, guides, rejected, locked = {}, {}, {}, {}, false
local callbacks = { GUIDE_STARTED = {}, GUIDE_FINISHED = {} }

-- Step kinds and what each needs. quest = questID and title; point = a waypoint; then extra fields.
local KINDS = {
  accept = { quest = true }, complete = { quest = true }, turnin = { quest = true },
  ["goto"] = { point = true }, note = {}, train = {},
  fly = { point = true, flight = true }, getfp = { point = true, flight = true },
  sethearth = { bind = true }, hearth = { bind = true },
  grind = { level = true }, collect = { item = true }, buy = { item = true },
  abandon = { quest = true },
}
local KIND_LIST = "accept, complete, turnin, goto, note, train, fly, getfp, sethearth, hearth, grind, collect, buy, abandon"
local PREFIX = { accept = "Accept: ", complete = "Objectives: ", turnin = "Turn in: ", abandon = "Abandon: " }

local CLASSES = {}
for token in ("WARRIOR PALADIN HUNTER ROGUE PRIEST SHAMAN MAGE WARLOCK DRUID"):gmatch("%S+") do CLASSES[token] = true end
local RACES = { UNDEAD = "SCOURGE" }
for token in ("HUMAN DWARF NIGHTELF GNOME ORC TROLL TAUREN SCOURGE SKYBORNE"):gmatch("%S+") do RACES[token] = token end

local PACK_FIELDS, GUIDE_FIELDS, STEP_FIELDS = {}, {}, {}
for f in ("apiVersion title guides author version website notes automation"):gmatch("%S+") do PACK_FIELDS[f] = true end
for f in ("id title mapID minLevel maxLevel faction class race prep summary group next steps"):gmatch("%S+") do GUIDE_FIELDS[f] = true end
for f in ("kind text questID title npc mapID x y flight bind level xp itemID count mobs ifOnQuest ifDone unlessDone maxLevel class race")
    :gmatch("%S+") do STEP_FIELDS[f] = true end

-- ---------------------------------------------------------------------------
-- Checks. Each returns nil when the value is fine, else why (finished by the caller with the field).
-- ---------------------------------------------------------------------------

local function show(v)
  if type(v) == "string" then
    local s = #v > 24 and (v:sub(1, 24) .. "...") or v
    return '"' .. s:gsub("[^ -~]", "?"):gsub("|", "?") .. '"'
  end
  if type(v) == "number" or type(v) == "boolean" then return tostring(v) end
  return "a " .. type(v)
end

local function identifier(value)
  return type(value) == "string" and #value <= 64 and value:match("^[%a][%w_%-]*$") ~= nil
end

local function badText(value, limit)
  if type(value) ~= "string" then return "must be text, got " .. show(value) end
  if not value:find("%S") then return "is empty" end
  if #value > limit then return "is " .. #value .. " characters long (up to " .. limit .. ")" end
  local at = value:find("[^ -~]")
  if at then return "has a character WoW's font can't draw at position " .. at .. " (use plain ASCII: straight quotes, -, ->)" end
  if value:find("|", 1, true) then return "has a | (WoW keeps it for text colours and links)" end
end

local function badInteger(value, low, high)
  if type(value) ~= "number" or value % 1 ~= 0 then return "must be a whole number, got " .. show(value) end
  if value < low or value > high then return "must be from " .. low .. " to " .. high .. ", got " .. value end
end

local function badArray(value, max)
  if type(value) ~= "table" or getmetatable(value) then return "must be a list (a table), got " .. show(value) end
  local size = #value
  if size == 0 then return "is empty" end
  if size > max then return "has " .. size .. " entries (up to " .. max .. ")" end
  for k in pairs(value) do
    if type(k) ~= "number" or k % 1 ~= 0 or k < 1 or k > size then
      return "must be a plain list numbered 1 to " .. size .. " (found key " .. show(k) .. ")"
    end
  end
end

-- A class or race rule: one token or a list of them. Returns the stored value, or nil, why.
local function tokens(value, known, label)
  local list = type(value) == "table" and value or { value }
  if type(value) == "table" and (getmetatable(value) or #value == 0 or #value > 9) then
    return nil, "must be a " .. label .. " token or a list of 1-9 of them"
  end
  local out = {}
  for i, token in ipairs(list) do
    local key = type(token) == "string" and token:upper():gsub("[%s_]", "") or nil
    local got = key and (known == RACES and RACES[key] or known[key] and key)
    if not got then return nil, "has " .. show(token) .. ", not a " .. label .. " token" end
    out[i] = got
  end
  return #out == 1 and out[1] or out
end

local function reporter(errors)
  return function(where, field, why)
    if #errors < MAX_ERRORS then errors[#errors + 1] = where .. (field and (field .. " ") or "") .. why
    elseif #errors == MAX_ERRORS then errors[#errors + 1] = "(more problems not listed)" end
  end
end

local function unknownFields(t, allowed, where, warnings)
  for k in pairs(t) do
    if type(k) ~= "number" and not allowed[k] and #warnings < MAX_ERRORS then
      warnings[#warnings + 1] = where .. "unknown field " .. show(k) .. " is ignored"
    end
  end
end

-- ---------------------------------------------------------------------------
-- Reading a pack into route sections
-- ---------------------------------------------------------------------------

local function readStep(step, where, fail, warnings)
  if type(step) ~= "table" or getmetatable(step) then fail(where, nil, "must be a table, got " .. show(step)); return end
  unknownFields(step, STEP_FIELDS, where, warnings)
  local kind = step.kind
  local rules = KINDS[kind]
  if not rules then fail(where, "kind", "is " .. show(kind) .. "; use one of " .. KIND_LIST); return end
  local function check(field, why) if why then fail(where, field, why) return true end end
  local bad = check("text", badText(step.text, 1000))
  local out = { type = kind, text = step.text, npc = step.npc }
  if rules.quest or step.questID ~= nil then
    bad = check("questID", badInteger(step.questID, 1, 2147483647)) or bad
    if rules.quest or step.title ~= nil then bad = check("title", badText(step.title, 100)) or bad end
    out.quest = step.questID
  elseif step.title ~= nil then
    bad = check("title", badText(step.title, 100)) or bad
  end
  out.name = step.title
  if step.npc ~= nil then bad = check("npc", badText(step.npc, 100)) or bad end
  local hasPoint = step.mapID ~= nil or step.x ~= nil or step.y ~= nil
  if hasPoint or rules.point then
    local missing = rules.point and not hasPoint
    if missing then bad = check("mapID", "is missing: a " .. kind .. " step needs mapID, x and y") or bad
    else
      bad = check("mapID", badInteger(step.mapID, 1, 2147483647)) or bad
      for _, axis in ipairs({ "x", "y" }) do
        local v = step[axis]
        if type(v) ~= "number" or v < 0 or v > 100 then
          bad = check(axis, "must be a map coordinate from 0 to 100, got " .. show(v)) or bad
        end
      end
    end
    out.map, out.x, out.y = step.mapID, step.x, step.y
  end
  if rules.flight then bad = check("flight", badText(step.flight, 80)) or bad end
  if rules.bind then bad = check("bind", badText(step.bind, 80)) or bad end
  if step.flight ~= nil and not rules.flight then bad = check("flight", badText(step.flight, 80)) or bad end
  out.flight, out.bind = step.flight, step.bind
  if rules.level then bad = check("level", badInteger(step.level, 2, 60)) or bad end
  out.level = step.level
  if step.xp ~= nil then
    if type(step.xp) ~= "number" or step.xp <= 0 or step.xp >= 1 then
      bad = check("xp", "must be a share of the level between 0 and 1 (0.5 = halfway), got " .. show(step.xp)) or bad
    end
    out.xp = step.xp
  end
  if rules.item or step.itemID ~= nil then bad = check("itemID", badInteger(step.itemID, 1, 2147483647)) or bad end
  out.item = step.itemID
  if step.count ~= nil then bad = check("count", badInteger(step.count, 1, 1000)) or bad end
  out.count = step.count
  if step.mobs ~= nil then
    local why = badArray(step.mobs, 6)
    if not why then
      for _, name in ipairs(step.mobs) do why = why or badText(name, 60) end
    end
    bad = check("mobs", why) or bad
    if not why then out.mobs = {}; for i, name in ipairs(step.mobs) do out.mobs[i] = name end end
  end
  for _, gate in ipairs({ "ifOnQuest", "ifDone", "unlessDone" }) do
    if step[gate] ~= nil then bad = check(gate, badInteger(step[gate], 1, 2147483647)) or bad end
    out[gate] = step[gate]
  end
  if step.maxLevel ~= nil then bad = check("maxLevel", badInteger(step.maxLevel, 1, 60)) or bad end
  out.maxLevel = step.maxLevel
  for _, rule in ipairs({ { "class", CLASSES }, { "race", RACES } }) do
    local value = step[rule[1]]
    if value ~= nil then
      local got, why = tokens(value, rule[2], rule[1])
      if not got then bad = check(rule[1], why) or bad end
      out[rule[1]] = got
    end
  end
  if not bad then return out end
end

local function qualify(packID, ref)
  local pack, guide = ref:match("^([^:]+):(.+)$")
  return "pack:" .. (pack or packID):lower() .. ":" .. (guide or ref):lower()
end

local function readGuide(packID, spec, guide, where, fail, warnings)
  if type(guide) ~= "table" or getmetatable(guide) then fail(where, nil, "must be a table, got " .. show(guide)); return end
  unknownFields(guide, GUIDE_FIELDS, where, warnings)
  local bad
  local function check(field, why) if why then fail(where, field, why); bad = true end end
  if not identifier(guide.id) then
    check("id", "must be 1-64 letters, digits, - or _, starting with a letter, got " .. show(guide.id))
  end
  check("title", badText(guide.title, 80))
  check("mapID", badInteger(guide.mapID, 1, 2147483647))
  check("minLevel", badInteger(guide.minLevel, 1, 60))
  local top = 60
  if guide.maxLevel ~= nil then
    check("maxLevel", badInteger(guide.maxLevel, type(guide.minLevel) == "number" and guide.minLevel or 1, 60))
    top = guide.maxLevel
  end
  if guide.faction ~= nil and guide.faction ~= "Alliance" and guide.faction ~= "Horde" then
    check("faction", "must be \"Alliance\" or \"Horde\" (or left out for both), got " .. show(guide.faction))
  end
  if guide.prep ~= nil and type(guide.prep) ~= "boolean" then check("prep", "must be true or false, got " .. show(guide.prep)) end
  if guide.summary ~= nil then check("summary", badText(guide.summary, 360)) end
  if guide.group ~= nil then check("group", badText(guide.group, 40)) end
  local rules = {}
  for _, rule in ipairs({ { "class", CLASSES }, { "race", RACES } }) do
    if guide[rule[1]] ~= nil then
      local got, why = tokens(guide[rule[1]], rule[2], rule[1])
      if not got then check(rule[1], why) end
      rules[rule[1]] = got
    end
  end
  local nextIDs
  if guide.next ~= nil then
    local list = type(guide.next) == "table" and guide.next or { guide.next }
    local why = type(guide.next) == "table" and badArray(guide.next, 10) or nil
    nextIDs = {}
    for _, ref in ipairs(why and {} or list) do
      -- not `type(ref) == "string" and ref:match(...)`: `and` keeps only the first capture
      local pack, id
      if type(ref) == "string" then pack, id = ref:match("^([^:]+):(.+)$") end
      if not (identifier(id or ref) and (not pack or identifier(pack))) then
        why = why or ("has " .. show(ref) .. "; use a guide id from this pack, or \"OtherPack:guide-id\"")
      else
        nextIDs[#nextIDs + 1] = qualify(packID, ref)
      end
    end
    check("next", why)
  end
  local stepsWhy = badArray(guide.steps, MAX_STEPS)
  check("steps", stepsWhy)
  if bad and stepsWhy then return end

  local id = identifier(guide.id) and ("pack:" .. packID:lower() .. ":" .. guide.id:lower()) or "?"
  local section = { id = id, title = guide.title, zone = guide.mapID, levels = { guide.minLevel, top },
    side = true, category = "special", pack = spec.title, packID = packID:lower(), packGuide = guide.id,
    packAutomation = spec.apiVersion >= 2 and spec.automation ~= false or nil,
    faction = guide.faction, class = rules.class, start = rules.race, group = guide.group,
    summary = guide.summary, nextIDs = nextIDs, steps = {} }
  local task = guide.prep and { id = id, guide = id, title = guide.title, level = guide.minLevel,
    priority = spec.title, summary = guide.summary or guide.title, steps = {} }
  for i, source in ipairs(stepsWhy and {} or guide.steps) do
    local step = readStep(source, where .. "step " .. i .. ": ", fail, warnings)
    if not step then bad = true
    elseif not bad then
      section.steps[i] = step
      if task then
        local label = step.name or (step.type == "goto" and "Travel") or (step.flight and ("Flight: " .. step.flight))
          or (step.type == "note" and "Note") or (step.type:gsub("^%l", string.upper))
        task.steps[i] = { (PREFIX[step.type] or "") .. label, step.text, step.quest, step.type }
      end
    end
  end
  if bad then return end
  section.prep = task or nil
  return section
end

-- Validates a whole pack. Returns the sections, or nil; plus the error and warning lists.
local function readPack(id, spec)
  local errors, warnings = {}, {}
  local fail = reporter(errors)
  if not identifier(id) then
    fail("", "pack id", "must be 1-64 letters, digits, - or _, starting with a letter, got " .. show(id))
  end
  if type(spec) ~= "table" or getmetatable(spec) then
    fail("", "the pack", "must be a table, got " .. show(spec))
    return nil, errors, warnings
  end
  unknownFields(spec, PACK_FIELDS, "", warnings)
  if spec.apiVersion ~= 1 and spec.apiVersion ~= 2 then
    fail("", "apiVersion", "must be 1 or 2 (this Codex supports up to " .. API_VERSION .. "), got " .. show(spec.apiVersion))
  end
  local why = badText(spec.title, 64)
  if why then fail("", "title", why) end
  for _, field in ipairs({ { "author", 64 }, { "version", 32 }, { "website", 120 }, { "notes", 360 } }) do
    if spec[field[1]] ~= nil then
      why = badText(spec[field[1]], field[2])
      if why then fail("", field[1], why) end
    end
  end
  if spec.automation ~= nil and type(spec.automation) ~= "boolean" then
    fail("", "automation", "must be true or false, got " .. show(spec.automation))
  end
  why = badArray(spec.guides, MAX_GUIDES)
  if why then fail("", "guides", why) end
  if #errors > 0 or not identifier(id) then return nil, errors, warnings end
  local sections, seen = {}, {}
  for i, guide in ipairs(spec.guides) do
    local label = type(guide) == "table" and type(guide.id) == "string" and ("guide " .. i .. " (" .. show(guide.id) .. ") ")
      or ("guide " .. i .. " ")
    local section = readGuide(id, spec, guide, label, fail, warnings)
    if section then
      if seen[section.id] then fail(label, "id", "is used by guide " .. seen[section.id] .. " too (ids ignore case)")
      else seen[section.id], sections[#sections + 1] = i, section end
    end
  end
  for _, section in ipairs(sections) do
    for _, ref in ipairs(section.nextIDs or {}) do
      if ref:match("^pack:([^:]+):") == id:lower() and not seen[ref] then
        warnings[#warnings + 1] = "guide " .. show(section.packGuide) .. " next: no guide " .. show(ref:match(":([^:]+)$")) .. " in this pack"
      end
    end
  end
  if #errors > 0 then return nil, errors, warnings end
  return sections, errors, warnings
end

-- ---------------------------------------------------------------------------
-- Public API
-- ---------------------------------------------------------------------------

LevelingCodexAPI = { GUIDE_PACK_API_VERSION = API_VERSION }
local API = LevelingCodexAPI

local function copyList(list)
  local out = {}
  for i, v in ipairs(list or {}) do out[i] = v end
  return out
end

-- Register a pack: true, or false, the first problem, every problem (a list).
function API.RegisterGuidePack(id, spec)
  local key = type(id) == "string" and id:lower() or tostring(id)
  local title = type(spec) == "table" and type(spec.title) == "string" and spec.title or key
  local function refuse(errors, warnings)
    rejected[#rejected + 1] = { id = key, title = title, errors = errors, warnings = warnings or {} }
    return false, errors[1], copyList(errors)
  end
  if locked then return refuse({ "registration closed: register while your addon loads, before PLAYER_LOGIN" }) end
  if identifier(id) and packs[key] then return refuse({ "a pack with the id " .. show(id) .. " is already registered" }) end
  local sections, errors, warnings = readPack(id, spec)
  if not sections then return refuse(errors, warnings) end
  local pack = { id = key, title = spec.title, author = spec.author, version = spec.version, website = spec.website,
    notes = spec.notes, apiVersion = spec.apiVersion, guides = {}, warnings = warnings }
  packs[key], packOrder[#packOrder + 1] = pack, pack
  for _, section in ipairs(sections) do
    guides[#guides + 1] = section
    pack.guides[#pack.guides + 1] = section
  end
  return true
end

-- Check a pack without registering it (works any time): ok, errors, warnings.
function API.ValidateGuidePack(id, spec)
  local sections, errors, warnings = readPack(id, spec)
  return sections ~= nil, copyList(errors), copyList(warnings)
end

function API.GetGuideID(packID, guideID)
  if identifier(packID) and identifier(guideID) then return qualify(packID, guideID) end
end

-- The packs Codex knows: { id, title, author, version, website, guides (count), loaded, problems }.
function API.GetPacks()
  local out = {}
  for _, pack in ipairs(packOrder) do
    out[#out + 1] = { id = pack.id, title = pack.title, author = pack.author, version = pack.version,
      website = pack.website, guides = #pack.guides, loaded = true, problems = copyList(pack.warnings) }
  end
  for _, bad in ipairs(rejected) do
    out[#out + 1] = { id = bad.id, title = bad.title, guides = 0, loaded = false, problems = copyList(bad.errors) }
  end
  return out
end

local function quests()
  local Q = ns.quests
  if not (Q and Q.rows and Q.jump and Q.section) or not ns.startQuestGuide then return nil end
  return Q
end

-- The guide you follow now: id, title, packID (nil for Codex's own guides). nil without one.
function API.GetCurrentGuide()
  local Q = quests()
  if not Q then return nil end
  local ok, _, _, _, _, section = pcall(Q.rows)
  if ok and type(section) == "table" then return section.id, section.title, section.packID end
end

function API.GetGuideProgress(guideID)
  local Q = quests()
  local section = Q and Q.section(guideID)
  if not section then return nil end
  local done, total = Q.stepProgress(section)
  return done, total, Q.sectionStatus(section)
end

-- Start a guide by its full id (GetGuideID): true, or false and why.
function API.StartGuide(guideID)
  local Q = quests()
  if not Q then return false, "the Quest Guide module isn't loaded" end
  if not ns.started then return false, "Codex hasn't started yet (wait for PLAYER_LOGIN)" end
  local section = Q.section(guideID)
  if not section then return false, "no guide " .. show(guideID) .. " for this character" end
  local minimum = Q.guideMinimum(section)
  if minimum then return false, "it starts at level " .. minimum end
  if not Q.guideEnabled() then return false, "the Codex quest guide is off (Settings > Questing)" end
  Q.jump(section)
  if ns.questRefresh then pcall(ns.questRefresh) end
  local _, _, _, _, current = Q.rows()
  if current ~= section then return false, "nothing left to do in it" end
  return true
end

-- Events: GUIDE_STARTED(guideID), GUIDE_FINISHED(guideID).
function API.RegisterCallback(event, fn)
  if not callbacks[event] or type(fn) ~= "function" then return false end
  local list = callbacks[event]
  list[#list + 1] = fn
  return true
end

-- The palette in use: { theme, version, colors = { name = { r, g, b, a } } } (copies).
function API.GetTheme()
  local colors = {}
  for name, c in pairs(ns.C or {}) do
    if type(c) == "table" then colors[name] = { c[1], c[2], c[3], c[4] } end
  end
  return { theme = ns.themeKey, version = ns.themeVersion or 0, colors = colors }
end

-- ---------------------------------------------------------------------------
-- For the route engine and the UI
-- ---------------------------------------------------------------------------

ns.guidePacks = {}
local GP = ns.guidePacks

function GP.lock()
  locked = true
  table.sort(guides, function(a, b) return a.id < b.id end)
end

function GP.sections(faction)
  local list = {}
  for _, section in ipairs(guides) do
    if not section.faction or section.faction == faction then list[#list + 1] = section end
  end
  return list
end

function GP.packs() return packOrder end
function GP.rejected() return rejected end
function GP.pack(id) return id and packs[id] end

-- Other public APIs (AddonAPI.lua) add their own events to RegisterCallback.
function GP.addEvent(name) callbacks[name] = callbacks[name] or {} end

GP.lastError = nil
function GP.fire(event, ...)
  for _, fn in ipairs(callbacks[event] or {}) do
    local ok, err = pcall(fn, event, ...)
    if not ok then GP.lastError = tostring(err) end
  end
end

-- /codex packs
function GP.report(say)
  if #packOrder == 0 and #rejected == 0 then
    say("no guide packs are installed. Authors: see GUIDE_PACK_API.md at github.com/mikertm/LevelingCodex.")
    return
  end
  for _, pack in ipairs(packOrder) do
    say(ns.plain(pack.title) .. (pack.version and (" " .. pack.version) or "") .. ": " .. #pack.guides
      .. " guides (Quests > Packs)" .. (#pack.warnings > 0 and (", " .. #pack.warnings .. " warnings") or ""))
    for i = 1, math.min(5, #pack.warnings) do say("   " .. pack.warnings[i]) end
  end
  for _, bad in ipairs(rejected) do
    say("|cffff6060" .. ns.plain(bad.title) .. " was not loaded:|r")
    for i = 1, math.min(8, #bad.errors) do say("   " .. bad.errors[i]) end
    if #bad.errors > 8 then say("   ...and " .. (#bad.errors - 8) .. " more") end
  end
end
