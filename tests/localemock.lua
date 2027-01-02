-- A client in another language (pre-step `locale:frFR`, `locale:ruRU`; see run_sequence). Every name the
-- mocked game gives is put into an invented language, and it only understands names in that language:
-- a scenario written in English then runs on a client that never says an English name. Loaded after
-- wowmock.lua and scenarios.lua, before the addon.
local TABLES = {}
assert(loadfile(MOCK_ROOT .. "/NameData.lua"))("LevelingCodex", TABLES)
assert(loadfile(MOCK_ROOT .. "/QuestFlightData.lua"))("LevelingCodex", TABLES)

local CYRILLIC = { "а", "б", "в", "г", "д", "е", "ж", "з", "и", "й", "к", "л", "м", "н", "о", "п", "р", "с", "т", "у",
  "ф", "х", "ц", "ч", "ш", "щ" }
-- One English name in the invented language: the same letters moved on, so lengths stay lifelike.
local function invent(s)
  if MOCK.locale == "ruRU" then
    return (s:gsub("%a", function(c) return CYRILLIC[c:lower():byte() - 96] end))
  end
  return (s:gsub("%a", function(c)
    local base = c:lower() == c and 97 or 65
    return string.char((c:byte() - base + 7) % 26 + base)
  end):gsub("h", "é"))
end

function MOCK.setLocale(code)
  MOCK.locale = code
  function GetLocale() return code end

  local ids, names, own, english = {}, {}, {}, {}
  for kind, text in pairs(TABLES.nameData) do
    ids[kind], names[kind] = {}, {}
    for name, list in text:gmatch("([^\n]+)=([%d,]+)\n") do
      ids[kind][name] = tonumber(list:match("%d+"))
      for id in list:gmatch("%d+") do names[kind][tonumber(id)] = names[kind][tonumber(id)] or name end
      own[name] = invent(name)
    end
  end
  for _, name in pairs(MOCK.spells) do own[name] = own[name] or invent(name) end
  local profs = { [164] = "Blacksmithing", [186] = "Mining", [197] = "Tailoring", [333] = "Enchanting", [182] = "Herbalism",
    [393] = "Skinning", [165] = "Leatherworking", [171] = "Alchemy", [202] = "Engineering", [129] = "First Aid",
    [185] = "Cooking", [356] = "Fishing" }
  local lines = {}
  for id, name in pairs(profs) do own[name] = invent(name); lines[name] = id end
  for i = 1, 20 do own["Rank " .. i] = code == "ruRU" and "Уровень " .. i or "Rang " .. i end
  for _, tier in ipairs({ "Apprentice", "Journeyman", "Expert", "Artisan" }) do own[tier] = invent(tier) end
  for _, node in pairs(TABLES.questFlightNodes) do own[node[1]] = invent(node[1]) end
  own["Hearthstone"] = invent("Hearthstone")
  for name, other in pairs(own) do english[other] = name end

  -- tr(name) -> the client's name (a name the game tables don't have stays: players, invented test items)
  function MOCK.tr(s)
    if type(s) ~= "string" then return s end
    if own[s] then return own[s] end
    return (s:gsub("|h%[(.-)%]|h", function(n) return "|h[" .. (own[n] or n) .. "]|h" end))
  end
  local function back(s)
    if type(s) ~= "string" then return s end
    if english[s] then return english[s] end
    if own[s] then return "\1" .. s end -- English: this client has never heard of it
    return (s:gsub("|h%[(.-)%]|h", function(n) return "|h[" .. (english[n] or n) .. "]|h" end))
  end
  local function out(v, depth)
    if type(v) == "string" then return MOCK.tr(v) end
    if type(v) ~= "table" or depth > 3 or getmetatable(v) then return v end
    local copy = {}
    for k, x in pairs(v) do copy[k] = out(x, depth + 1) end
    return copy
  end
  local function pack(...) return { n = select("#", ...), ... } end
  local function wrap(t, key)
    local fn = t and t[key]
    if type(fn) ~= "function" then return end
    t[key] = function(...)
      local a = pack(...)
      for i = 1, a.n do a[i] = back(a[i]) end
      local r = pack(fn(unpack(a, 1, a.n)))
      for i = 1, r.n do r[i] = out(r[i], 1) end
      return unpack(r, 1, r.n)
    end
  end
  local function byID(t, key, kind, make)
    local fn = t and t[key]
    if not t then return end
    t[key] = function(id, ...)
      local name = type(id) == "number" and names[kind][id]
      if name then return make and make(MOCK.tr(name), id) or MOCK.tr(name) end
      if fn then return fn(id, ...) end
    end
  end

  for _, key in ipairs({ "GetSpellInfo", "GetSpellBookItemName", "GetProfessionInfo", "GetSkillLineInfo", "GetTradeSkillLine",
    "GetTradeSkillInfo", "GetTradeSkillReagentInfo", "GetItemInfo", "GetItemCount", "GetItemSpell", "GetMerchantItemInfo",
    "GetMerchantItemLink", "GetTrainerServiceInfo", "GetTrainerServiceSkillReq", "TaxiNodeName", "GetBindLocation",
    "GetSubZoneText", "GetRealZoneText", "GetZoneText", "GetInstanceInfo", "UnitName", "GetInventoryItemLink",
    "GetSavedInstanceInfo", "GetQuestItemLink", "GetQuestItemInfo" }) do wrap(_G, key) end
  for _, t in ipairs({ C_Item or false, C_Spell or false, C_Container or false, C_AuctionHouse or false, C_TaxiMap or false,
    C_SpellBook or false }) do
    if t then
      local keys = {}
      for k in pairs(t) do keys[#keys + 1] = k end
      for _, k in ipairs(keys) do wrap(t, k) end
    end
  end
  if C_Spell then -- MOCK.spellIDs is keyed by what the addon asked for, in the client's words
    C_Spell.GetSpellIDForSpellIdentifier = function(name) return (MOCK.spellIDs or {})[tostring(name)] end
  end
  -- the fixtures count bags by name: an ID the game tables name counts there, once per item
  for _, t in ipairs({ _G, C_Item or nil }) do
    local count = t.GetItemCount
    if count then
      t.GetItemCount = function(item, bank)
        if type(item) == "number" then
          local name = names.items[item]
          if name and ids.items[name] == item and MOCK.bags[item] == nil and MOCK.bank[item] == nil then item = MOCK.tr(name) end
        end
        return count(item, bank)
      end
    end
    if count and t == C_Item then t.GetItemCount = GetItemCount end
    local about = t.GetItemInfo
    if about then
      t.GetItemInfo = function(item)
        local id = tonumber(item) or type(item) == "string" and tonumber(item:match("item:(%d+)"))
        local r = pack(about(item))
        if r[1] or not (id and names.items[id]) then return unpack(r, 1, r.n) end
        local known = MOCK.itemIDs[names.items[id]]
        if known then return about(MOCK.tr(names.items[id])) end
      end
    end
  end
  -- the auction house is searched in the client's words: an English name finds nothing
  local browse = C_AuctionHouse and C_AuctionHouse.SendBrowseQuery
  if browse then
    C_AuctionHouse.SendBrowseQuery = function(query)
      local copy = {}
      for k, v in pairs(query) do copy[k] = v end
      copy.searchString = back(copy.searchString)
      return browse(copy)
    end
  end

  byID(C_Spell, "GetSpellName", "spells")
  byID(_G, "GetSpellInfo", "spells")
  byID(C_Item, "GetItemNameByID", "items")
  byID(C_Map, "GetAreaInfo", "areas")
  byID(_G, "GetRealZoneText", "instances")
  local mapInfo = C_Map and C_Map.GetMapInfo
  if C_Map then
    C_Map.GetMapInfo = function(id)
      local info = mapInfo and mapInfo(id) or nil
      local name = names.maps[id]
      if not (info or name) then return end
      local copy = {}
      for k, v in pairs(info or {}) do copy[k] = v end
      copy.name = MOCK.tr(name or copy.name)
      return copy
    end
    local sub = { [2018] = "Apprentice", [3100] = "Journeyman", [3538] = "Expert", [9785] = "Artisan" }
    C_Spell.GetSpellSubtext = function(id) return MOCK.tr(sub[id] or (MOCK.spellRanks or {})[id]) end
    C_TradeSkillUI = C_TradeSkillUI or {}
    C_TradeSkillUI.GetTradeSkillDisplayName = function(line) return MOCK.tr(profs[line]) end
  end
  -- GetProfessionInfo's 7th return is the skill line on every client
  local info = GetProfessionInfo
  if info then
    GetProfessionInfo = function(i)
      local a = pack(info(i))
      if a[1] then a[7] = lines[english[a[1]]] or 0 end
      return unpack(a, 1, a.n)
    end
  end
  -- the client's flight points, with their node IDs (questFlightListedWrong and its like bring their own)
  if C_Map then
    C_TaxiMap = { GetTaxiNodesForMap = function(map)
      local list = {}
      for id, node in pairs(TABLES.questFlightNodes) do
        if map == 1414 or map == 1415 then list[#list + 1] = { nodeID = id, name = MOCK.tr(node[1]) } end
      end
      return list
    end }
  end
  -- a creature's ID is in its GUID, as in the game
  local guid = UnitGUID
  function UnitGUID(unit)
    local have = guid(unit)
    if have then return have end
    local name = UnitName(unit)
    local id = name and ids.npcs[english[name] or ""]
    return id and ("Creature-0-1-2-3-%d-0000000001"):format(id) or nil
  end
  local link = C_TooltipInfo and C_TooltipInfo.GetHyperlink
  if link then
    C_TooltipInfo.GetHyperlink = function(ref)
      local id = tostring(ref):match("^unit:Creature%-0%-0%-0%-0%-(%d+)%-")
      if not id then return link(ref) end
      local name = names.npcs[tonumber(id)]
      return name and { lines = { { leftText = MOCK.tr(name) } } } or nil
    end
  end
end
