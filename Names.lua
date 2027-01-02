-- Names.lua: clients in another language (GitHub issue 8, 2027-01-02). The guides know items, spells,
-- places and people by their English name; the game answers in the player's language. So every name
-- the game gives is turned into its English one where it comes in (ns.en...), and into the player's
-- language where it goes out to the game: a macro, an auction search, a target line (ns.local...).
-- The pairs come from the client itself: NameData.lua holds each English name's IDs, and the client
-- says what it calls them. On an English client every call returns what it was given.

local _, ns = ...
local N = {}
ns.names = N

local function call(fn, ...)
  if type(fn) ~= "function" then return end
  local ok, a, b = pcall(fn, ...)
  if ok then return a, b end
end
local function secret(v) return type(issecretvalue) == "function" and issecretvalue(v) or false end
local function text(v) if type(v) == "string" and not secret(v) and v ~= "" then return v end end

N.locale = text(call(GetLocale)) or "enUS"
ns.english = N.locale:sub(1, 2) == "en"

-- What the client calls an ID -------------------------------------------------

local function spellName(id)
  return text(call(C_Spell and C_Spell.GetSpellName, id)) or text((call(GetSpellInfo, id)))
end
local function areaName(id) return text(call(C_Map and C_Map.GetAreaInfo, id)) end
local function mapName(id)
  local info = call(C_Map and C_Map.GetMapInfo, id)
  return type(info) == "table" and text(info.name) or nil
end
local function instanceName(id) return text(call(GetRealZoneText, id)) end

local asked = {}
local function itemName(id)
  local name = text(call(C_Item and C_Item.GetItemNameByID, id)) or text((ns.itemInfo(id)))
  if not name and not asked[id] then
    asked[id] = true
    call(C_Item and C_Item.RequestLoadItemDataByID, id)
  end
  return name
end

local npcNames = {}
local function npcName(id)
  if npcNames[id] then return npcNames[id] end
  local tip = call(C_TooltipInfo and C_TooltipInfo.GetHyperlink, ("unit:Creature-0-0-0-0-%d-0000000000"):format(id))
  local line = type(tip) == "table" and type(tip.lines) == "table" and tip.lines[1]
  local name = type(line) == "table" and text(line.leftText)
  -- a creature the client hasn't read yet has no name, or its own word for that
  if name and name ~= RETRIEVING_DATA and name ~= RETRIEVING_ITEM_INFO and name ~= UNKNOWN then npcNames[id] = name end
  return npcNames[id]
end

-- The tables, read on first use -------------------------------------------------

local tables = {}
-- { ids = { [English name] = "1,2" }, names = { [id] = English name } }
local function data(kind)
  local t = tables[kind]
  if t then return t end
  t = { ids = {}, names = {} }
  for name, ids in ((ns.nameData or {})[kind] or ""):gmatch("([^\n]+)=([%d,]+)\n") do
    t.ids[name] = ids
    for id in ids:gmatch("%d+") do
      id = tonumber(id)
      t.names[id] = t.names[id] or name
    end
  end
  if kind == "npcs" then
    -- everyone the route sends you to, by the quest they give or take
    for _, route in pairs(type(LevelingCodexQuests) == "table" and LevelingCodexQuests or {}) do
      for _, section in ipairs(type(route) == "table" and type(route.sections) == "table" and route.sections or {}) do
        for _, s in ipairs(type(section.steps) == "table" and section.steps or {}) do
          local rec = type(s.npc) == "string" and s.quest and (ns.questNPCs or {})[s.quest]
          local id = rec and ((rec.by or {})[s.npc] or (s.type == "accept" and rec.start) or (s.type == "turnin" and rec.finish))
          if id and not t.names[id] then
            t.names[id] = s.npc
            t.ids[s.npc] = (t.ids[s.npc] and t.ids[s.npc] .. "," or "") .. id
          end
        end
      end
    end
  end
  tables[kind] = t
  return t
end

-- lower(the client's name) -> the English one, for the kinds the client names without loading anything
local back = {}
local function reverse(key, list)
  local r = back[key]
  if r then return r end
  r = {}
  for _, row in ipairs(list) do
    local names = {}
    for name in pairs(data(row[1]).ids) do names[#names + 1] = name end
    table.sort(names) -- two names one word apart: the same one wins at every login
    for _, name in ipairs(names) do
      for id in data(row[1]).ids[name]:gmatch("%d+") do
        local own = row[2](tonumber(id))
        if own then r[own:lower()] = r[own:lower()] or name end
      end
    end
  end
  back[key] = r
  return r
end

local function firstOf(kind, name, ask)
  local ids = data(kind).ids[name]
  for id in (ids or ""):gmatch("%d+") do
    local own = ask(tonumber(id))
    if own then return own, tonumber(id) end
  end
end

-- In: the client's name -> English ----------------------------------------------

function ns.enSpell(name, id)
  if ns.english or secret(name) or secret(id) or (type(name) ~= "string" and not id) then return name end
  local byID = id and data("spells").names[tonumber(id)]
  if byID then return byID end
  return name and (reverse("spells", { { "spells", spellName } })[name:lower()] or name)
end

-- Items go by ID: a name alone is asked of the client, which knows what you carry or just looked at.
function ns.enItem(name, id)
  if ns.english or secret(name) or secret(id) or (type(name) ~= "string" and not id) then return name end
  if not tonumber(id) then
    local _, link = ns.itemInfo(name)
    id = type(link) == "string" and link:match("item:(%d+)")
    if not id then id = call((C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant, name) end
  end
  return id and data("items").names[tonumber(id)] or name
end

-- A zone, subzone, inn or dungeon.
function ns.enArea(name)
  if ns.english or type(name) ~= "string" then return name end
  return reverse("areas", { { "maps", mapName }, { "areas", areaName }, { "instances", instanceName } })[name:lower()] or name
end
function ns.enMap(name, id)
  if ns.english then return name end
  return id and data("maps").names[tonumber(id)] or ns.enArea(name)
end
-- GetInstanceInfo with the name in English.
function ns.instanceInfo()
  if ns.english then return GetInstanceInfo() end
  local name, a, b, c, d, e, f, id = GetInstanceInfo()
  return ns.enInstance(name, id), a, b, c, d, e, f, id
end
-- An instance's name, by its map ID (GetInstanceInfo's 8th return).
function ns.enInstance(name, id)
  if ns.english then return name end
  return id and data("instances").names[tonumber(id)] or ns.enArea(name)
end
-- GetZoneText & co. as the guides write them.
function ns.zoneText() return ns.enArea(call(GetZoneText)) end
function ns.realZoneText() return ns.enArea(call(GetRealZoneText)) end
function ns.subZoneText() return ns.enArea(call(GetSubZoneText)) end
function ns.bindText() return ns.enArea(call(GetBindLocation)) end

-- A flight point ("Sentinel Hill, Westfall"): the client lists them with their node IDs; one it
-- leaves out is put together from its two places.
local taxi, taxiRead
function ns.enTaxi(name)
  if ns.english or type(name) ~= "string" then return name end
  local key = name:lower()
  if taxi and taxi[key] then return taxi[key] end
  local now = type(GetTime) == "function" and GetTime() or 0
  if not taxi or now - taxiRead > 5 then
    taxi, taxiRead = taxi or {}, now
    for _, get in ipairs({ C_TaxiMap and C_TaxiMap.GetTaxiNodesForMap or false, C_TaxiMap and C_TaxiMap.GetAllTaxiNodes or false }) do
      for _, map in ipairs({ 1415, 1414, 947 }) do
        local nodes = call(get, map)
        for _, node in ipairs(type(nodes) == "table" and nodes or {}) do
          local known = type(node) == "table" and (ns.questFlightNodes or {})[node.nodeID]
          if known and text(node.name) then taxi[node.name:lower()] = known[1] end
        end
      end
    end
    for _, node in pairs(ns.questFlightNodes or {}) do
      local place, zone = node[1]:match("^(.-), (.+)$")
      local a, b = ns.localArea(place or node[1]), zone and ns.localArea(zone)
      if a and (b or not zone) then
        local own = (zone and a .. ", " .. b or a):lower()
        taxi[own] = taxi[own] or node[1]
      end
    end
  end
  return taxi[key] or name
end

-- "Rang 2", "2 (rank)" ... -> "Rank 2"; a text without a number stays.
function ns.enRank(rank)
  if ns.english or type(rank) ~= "string" then return rank end
  local n = rank:match("%d+")
  return n and "Rank " .. n or rank
end

-- A profession's rank as a trainer writes it ("Compagnon") -> "Journeyman": Blacksmithing's four rank
-- spells carry the client's words for them.
local tiers
function ns.enTier(rank)
  if ns.english or type(rank) ~= "string" then return rank end
  if not tiers then
    tiers = {}
    local n, english = 0, { "Apprentice", "Journeyman", "Expert", "Artisan" }
    for _, id in ipairs({ 2018, 3100, 3538, 9785 }) do
      local own = text(call((C_Spell and C_Spell.GetSpellSubtext) or GetSpellSubtext, id))
      n = n + 1
      if own then tiers[own:lower()] = english[n] end
    end
  end
  return tiers[rank:lower()] or ns.enRank(rank)
end

-- The name of a profession or its skill line, by its skill line's ID.
local profs
function ns.enProfession(name, skillLine)
  if ns.english then return name end
  if not profs then
    profs = { own = {}, id = {} }
    for _, P in pairs(type(LevelingCodexProfessions) == "table" and LevelingCodexProfessions or {}) do
      if type(P) == "table" and P.skillLine then
        profs.id[P.skillLine] = P.name
        local own = text(call(C_TradeSkillUI and C_TradeSkillUI.GetTradeSkillDisplayName, P.skillLine))
        if own then profs.own[own:lower()] = P.name end
      end
    end
  end
  if profs.id[tonumber(skillLine)] then return profs.id[tonumber(skillLine)] end
  return type(name) == "string" and (profs.own[name:lower()] or ns.enSpell(name)) or name
end

-- People, by the ID in their GUID.
local function unitID(unit)
  local guid = call(UnitGUID, unit)
  if secret(guid) then return end
  return type(guid) == "string" and tonumber(guid:match("^%a+%-%d+%-%d+%-%d+%-%d+%-(%d+)%-")) or nil
end
local met = {} -- the client's name -> English, for everyone read off a unit: a kill line has no ID
function ns.enNPC(name, id)
  if ns.english then return name end
  return id and data("npcs").names[tonumber(id)] or type(name) == "string" and met[name] or name
end
-- A boss by its encounter's ID, as the dungeon guides name them.
local encounters
function ns.enEncounter(name, id)
  if ns.english then return name end
  if not encounters then
    encounters = {}
    for _, route in pairs(type(LevelingCodexQuests) == "table" and LevelingCodexQuests or {}) do
      for _, section in ipairs(type(route) == "table" and type(route.sections) == "table" and route.sections or {}) do
        for _, b in ipairs(type(section.bosses) == "table" and section.bosses or {}) do
          if b.encounter then encounters[b.encounter] = (b.name:gsub(" %(.*$", "")) end
        end
      end
    end
  end
  return encounters[tonumber(id)] or ns.enNPC(name)
end
-- UnitName, English for a creature the guides know (a player keeps their name).
function ns.unitName(unit)
  local name = call(UnitName, unit)
  if ns.english or secret(name) or type(name) ~= "string" then return name end
  local english = ns.enNPC(name, unitID(unit))
  if english ~= name then met[name] = english end
  return english
end

local TYPES = { "Beast", "Dragonkin", "Demon", "Elemental", "Giant", "Undead", "Humanoid", "Critter", "Mechanical",
  "Not specified", "Totem" }
local FAMILIES = { [1] = "Wolf", [2] = "Cat", [3] = "Spider", [4] = "Bear", [5] = "Boar", [6] = "Crocolisk",
  [7] = "Carrion Bird", [8] = "Crab", [9] = "Gorilla", [11] = "Raptor", [12] = "Tallstrider", [15] = "Felhunter",
  [16] = "Voidwalker", [17] = "Succubus", [19] = "Doomguard", [20] = "Scorpid", [21] = "Turtle", [23] = "Imp",
  [24] = "Bat", [25] = "Hyena", [26] = "Owl", [27] = "Wind Serpent" }
local kinds = {}
local function creature(key, list, get, name)
  if ns.english or secret(name) or type(name) ~= "string" then return name end
  local r = kinds[key]
  if not r then
    r = {}
    for id, english in pairs(list) do
      local info = call(get, id)
      local own = type(info) == "table" and text(info.name)
      if own then r[own:lower()] = english end
    end
    kinds[key] = r
  end
  return r[name:lower()] or name
end
function ns.creatureType(unit)
  local name, id = call(UnitCreatureType, unit)
  if not ns.english and TYPES[tonumber(id)] then return TYPES[tonumber(id)] end
  return creature("type", TYPES, C_CreatureInfo and C_CreatureInfo.GetCreatureTypeInfo, name)
end
function ns.creatureFamily(unit)
  local name, id = call(UnitCreatureFamily, unit)
  if not ns.english and FAMILIES[tonumber(id)] then return FAMILIES[tonumber(id)] end
  return creature("family", FAMILIES, C_CreatureInfo and C_CreatureInfo.GetCreatureFamilyInfo, name)
end

-- Out: English -> the client's name -----------------------------------------------

function ns.localSpell(name)
  if ns.english or type(name) ~= "string" then return name end
  return firstOf("spells", name, spellName) or name
end
function ns.localArea(name)
  if ns.english or type(name) ~= "string" then return name end
  return firstOf("areas", name, areaName) or firstOf("maps", name, mapName) or firstOf("instances", name, instanceName)
end
-- nil while the client hasn't loaded the item (asked for: a moment later it has).
local waiting = {}
function ns.localItem(name)
  if ns.english or type(name) ~= "string" then return name end
  if not data("items").ids[name] then return name end
  local own = firstOf("items", name, itemName)
  if own then return own end
  local now = type(GetTime) == "function" and GetTime() or 0
  waiting[name] = waiting[name] or now
  return now - waiting[name] > 3 and name or nil -- an item the client never answers for
end
-- The item's ID by its English name, nil when the guides have none (on an English client the game finds it by name).
function ns.itemID(name)
  if ns.english or type(name) ~= "string" then return end
  return tonumber((data("items").ids[name] or ""):match("%d+"))
end
-- Every ID the English name has (the copies of one item): for counting bags.
function ns.itemIDs(name)
  local out = {}
  if ns.english or type(name) ~= "string" then return out end
  for id in (data("items").ids[name] or ""):gmatch("%d+") do out[#out + 1] = tonumber(id) end
  return out
end
-- A creature's name by ID or English name; nil when the client can't say (yet).
function ns.localNPC(name, id)
  if ns.english then return name end
  return id and npcName(id) or type(name) == "string" and firstOf("npcs", name, npcName) or nil
end

-- Macros: the English body the guides hold, in the client's language. Commands and conditions such as
-- [harm] are the same everywhere; spell names, weapon kinds and channelled spells are not. Items go by
-- their ID. Over the game's 255 letters (other languages are longer) the tooltip's spell goes first,
-- then the trinket lines, then the last line.
local SUBCLASS = { ["Shields"] = { 4, 6 }, ["Wands"] = { 2, 19 }, ["One-Handed Axes"] = { 2, 0 }, ["One-Handed Maces"] = { 2, 4 },
  ["One-Handed Swords"] = { 2, 7 }, ["Daggers"] = { 2, 15 }, ["Staves"] = { 2, 10 } }
local function subclass(name)
  local s = SUBCLASS[name]
  return s and text(call((C_Item and C_Item.GetItemSubClassInfo) or GetItemSubClassInfo, s[1], s[2])) or name
end
local function condition(list)
  return (list:gsub("(%a+):([^,%]]+)", function(word, values)
    local to = word:find("channeling$") and ns.localSpell or word:find("equipped$") and subclass
      or word:find("worn$") and subclass
    if not to then return end
    local out = {}
    for v in (values .. "/"):gmatch("(.-)/") do out[#out + 1] = to(v) end
    return word .. ":" .. table.concat(out, "/")
  end))
end
local function action(name)
  local lead, core, tail = name:match("^(%s*!?)(.-)(%s*)$")
  if core == "" or core == "null" or core:find("^[%d%s]+$") or core:find("^item:") then return name end
  local bare, rank = core:match("^(.-)%(Rank (%d+)%)$")
  local spell = bare or core
  if not data("spells").ids[spell] then
    local id = ns.itemID(spell)
    return id and lead .. "item:" .. id .. tail or name
  end
  if rank then
    for id in data("spells").ids[spell]:gmatch("%d+") do
      local sub = text(call((C_Spell and C_Spell.GetSpellSubtext) or GetSpellSubtext, tonumber(id)))
      if sub and sub:match("%d+") == rank then return lead .. ns.localSpell(spell) .. "(" .. sub .. ")" .. tail end
    end
  end
  return lead .. ns.localSpell(spell) .. tail
end
local function actions(rest)
  return (rest:gsub("[^,;]+", function(piece)
    local reset, name = piece:match("^(%s*reset=%S+%s+)(.+)$")
    return reset and reset .. action(name) or action(piece)
  end))
end
-- A line of an item's tooltip with the words the gear code looks for in English ("Utilise :" -> "Use:").
local lineWords
local function template(global)
  local s = text(global)
  return s and (s:gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0"):gsub("%%%%%d*%%?%$?[sd]", "(.+)")) or nil
end
function ns.enItemLine(line)
  if ns.english or type(line) ~= "string" then return line end
  if not lineWords then
    lineWords = { start = {}, whole = {}, classes = {} }
    for _, w in ipairs({ { ITEM_SPELL_TRIGGER_ONUSE, "Use:" }, { ITEM_SPELL_TRIGGER_ONEQUIP, "Equip:" },
      { ITEM_SPELL_TRIGGER_ONPROC, "Chance on hit:" }, { text(ITEM_SET_BONUS) and ITEM_SET_BONUS:gsub("%%s.*$", "") or nil, "Set:" } }) do
      if text(w[1]) then lineWords.start[#lineWords.start + 1] = { (w[1]:gsub("%s+$", "")), w[2] } end
    end
    for _, w in ipairs({ { ITEM_MIN_LEVEL, "Requires Level %s" }, { ITEM_CLASSES_ALLOWED, "Classes: %s" },
      { DPS_TEMPLATE, "(%s damage per second)" }, { ITEM_REQ_SKILL, "Requires %s" }, { ITEM_REQ_REPUTATION, "Requires %s" } }) do
      local p = template(w[1])
      if p then lineWords.whole[#lineWords.whole + 1] = { "^" .. p .. "$", w[2] } end
    end
    for _, names in ipairs({ LOCALIZED_CLASS_NAMES_MALE or {}, LOCALIZED_CLASS_NAMES_FEMALE or {} }) do
      for token, own in pairs(names) do lineWords.classes[own] = token end
    end
  end
  for _, w in ipairs(lineWords.start) do
    local s, e = line:find(w[1], 1, true)
    if s and (s == 1 or w[2] == "Set:") then return line:sub(1, s - 1) .. w[2] .. line:sub(e + 1) end
  end
  for _, w in ipairs(lineWords.whole) do
    local value = line:match(w[1])
    if value then
      if w[2]:find("Classes", 1, true) then
        value = value:gsub("[^,]+", function(c)
          local own = c:gsub("^%s+", ""):gsub("%s+$", "")
          return lineWords.classes[own] or own
        end)
      elseif w[2]:find("damage", 1, true) then value = value:gsub(",", ".") end
      return (w[2]:gsub("%%s", function() return value end))
    end
  end
  local speed = text(SPEED)
  if speed and line:sub(1, #speed) == speed then return "Speed " .. line:sub(#speed + 1):gsub("^%s+", ""):gsub(",", ".") end
  return line
end
-- Who unfinished kill objectives ask for, in the client's words: "Loup gris tués: 3/8" -> "Loup gris".
function N.killTargets(objectives)
  local out = {}
  local p = template(QUEST_MONSTERS_KILLED)
  for _, o in ipairs(type(objectives) == "table" and objectives or {}) do
    if o.type == "monster" and not o.finished and text(o.text) then
      local name = p and o.text:match("^" .. p .. "$")
      if not name then
        name = o.text:gsub("%d+%s*/%s*%d+", ""):gsub("%s*:%s*$", ""):gsub("\239\188\154%s*$", ""):gsub("^%s*:", "")
      end
      name = name:gsub("\194\160", " "):gsub("^%s+", ""):gsub("%s+$", "")
      if name ~= "" then out[#out + 1] = name end
    end
  end
  return out
end

local function length(s) return select(2, s:gsub("[^\128-\191]", "")) end

local bodies = {}
function ns.localBody(body)
  if ns.english or type(body) ~= "string" then return body end
  if bodies[body] then return bodies[body] end
  local lines = {}
  for line in (body .. "\n"):gmatch("(.-)\n") do
    local word, rest = line:match("^(%S+)(%s.*)$")
    if word and (word:find("^#show") or word == "/cast" or word == "/castsequence" or word == "/use" or word == "/cancelaura") then
      -- the [conditions] and what stands between them, each in turn
      local out, at = {}, 1
      while at <= #rest do
        local a, b = rest:find("%b[]", at)
        out[#out + 1] = actions(rest:sub(at, (a or #rest + 1) - 1))
        if not a then break end
        out[#out + 1] = condition(rest:sub(a, b))
        at = b + 1
      end
      line = word .. table.concat(out)
    elseif word then
      line = word .. rest:gsub("%b[]", condition)
    end
    lines[#lines + 1] = line
  end
  local function whole() return table.concat(lines, "\n") end
  if length(whole()) > 255 then
    lines[1] = lines[1]:gsub("^(#show%a*) .*$", "%1")
    for i = #lines, 2, -1 do
      if length(whole()) > 255 and lines[i]:find("^/use 1[34]$") then table.remove(lines, i) end
    end
    while length(whole()) > 255 and #lines > 2 do table.remove(lines) end
  end
  bodies[body] = whole()
  return bodies[body]
end

-- A macro set with the client's words; each macro keeps its guide text in `english`.
local sets = setmetatable({}, { __mode = "k" })
function ns.localMacros(set)
  if ns.english or type(set) ~= "table" then return set end
  local out = {}
  for i, m in ipairs(set) do
    local copy = sets[m]
    if not copy then
      copy = {}
      for k, v in pairs(m) do copy[k] = v end
      if not m.smart then copy.body, copy.english = ns.localBody(m.body), m.body end
      sets[m] = copy
    end
    out[i] = copy
  end
  return out
end

-- For /codex debug, and tests.
function N.debugLine()
  if ns.english then return "client language: " .. N.locale end
  local n = 0
  for _ in pairs(reverse("spells", { { "spells", spellName } })) do n = n + 1 end
  return ("client language: %s, %d spell names read, Copper Bar = %s"):format(N.locale, n, tostring(ns.localItem("Copper Bar")))
end
