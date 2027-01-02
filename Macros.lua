-- Macros.lua: creates and updates this character's macros for the current level.
--
-- Auto-update after a level-up only touches macros the Codex made. Those are recognised by
-- LevelingCodexCharDB.made OR by a body that matches one of the guide's versions, because
-- SavedVariables may not load in Forever and the feature must not depend on them.

local _, ns = ...

-- Set up while in combat: "full" (asked for by the player) or "refresh" (after a level-up).
local pending

-- Exact bodies from earlier Warrior builds (the priority update and the one-spell-per-button
-- set it was replaced by). Their names stay on existing bars.
local SA = "/startattack [harm,nodead]\n"
local warriorLegacyBodies = {
  Fight = {
    "#showtooltip Heroic Strike\n" .. SA .. "/cast [harm,nodead] Heroic Strike",
    "#showtooltip\n" .. SA .. "/cast [nocombat,stance:1,harm,nodead] Charge; [harm,nodead] Heroic Strike",
    "#showtooltip\n" .. SA .. "/cast [nocombat,stance:1,harm,nodead] Charge; [nocombat,harm,nodead] Battle Stance; " ..
      "[combat,nostance:2,known:71,harm,nodead] Defensive Stance; [harm,nodead] Sunder Armor",
    "#showtooltip\n" .. SA .. "/cast [nocombat,stance:2,known:1310317,harm,nodead][nocombat,stance:1,harm,nodead] Charge; " ..
      "[nocombat,harm,nodead] Battle Stance; [combat,nostance:2,known:71,harm,nodead] Defensive Stance; [harm,nodead] Sunder Armor",
    "#showtooltip Sunder Armor\n/startattack [harm,nodead]\n/cast [harm,nodead] Sunder Armor",
    "#showtooltip\n/startattack\n/cast [nocombat] Charge\n" ..
      "/castsequence [combat] reset=target Rend, Heroic Strike, Heroic Strike, Heroic Strike",
    "#showtooltip\n/startattack\n/cast [nocombat,nostance:1] Battle Stance\n/cast [nocombat] Charge\n" ..
      "/cast [combat,stance:1] Defensive Stance\n/castsequence [combat,stance:2] reset=target Rend, Sunder Armor, Sunder Armor",
    "#showtooltip\n/startattack\n/cast [nocombat] Charge\n/cast [nostance:2] Defensive Stance\n" ..
      "/castsequence [combat] reset=target Rend, Sunder Armor, Sunder Armor",
    "#showtooltip\n/startattack\n/cast [nocombat] Charge\n/cast [nostance:2] Defensive Stance\n" ..
      "/castsequence [combat] reset=target Shield Slam, Rend, Sunder Armor, Sunder Armor, Shield Slam, Sunder Armor, Sunder Armor, Sunder Armor",
  },
  ["Fight pack"] = {
    "#showtooltip\n/startattack\n/cast [combat,stance:1] Defensive Stance\n" ..
      "/castsequence [combat] reset=target Thunder Clap, Sunder Armor, Cleave, Sunder Armor, Sunder Armor",
    "#showtooltip Thunder Clap\n/cast Thunder Clap",
    "#showtooltip Thunder Clap\n/cast [stance:3,known:71] Defensive Stance; [stance:3] Battle Stance; Thunder Clap",
  },
  ["Block & Revenge"] = {
    "#showtooltip\n/startattack\n/castsequence reset=6/target/combat Shield Block, Revenge",
    "#showtooltip Shield Block\n/cast [stance:2] Shield Block",
    "#showtooltip Shield Block\n/cast [nostance:2,equipped:Shields] Defensive Stance; [stance:2,equipped:Shields] Shield Block",
  },
  ["Rage up"] = { "#showtooltip\n/castsequence reset=60 Bloodrage, Battle Shout" },
  Panic = { "#showtooltip\n/castsequence reset=180 Last Stand, Shield Wall", "#showtooltip\n/cast Last Stand" },
  Taunt = {
    "#showtooltip Taunt\n/cast [stance:2,harm,nodead] Taunt",
    "#showtooltip Taunt\n/cast [nostance:2,harm,nodead] Defensive Stance; [stance:2,harm,nodead] Taunt",
  },
  ["Shield Wall"] = { "#showtooltip Shield Wall\n/cast [stance:2] Shield Wall" },
  ["Rend again"] = { "#showtooltip Rend\n/startattack\n/cast Rend" },
  Hamstring = { "#showtooltip Hamstring\n/startattack\n/cast [stance:2] Battle Stance; Hamstring" },
  ["Shield Bash"] = {
    "#showtooltip Shield Bash\n/cast [harm,nodead] Shield Bash",
    "#showtooltip Shield Bash\n/cast [stance:3,equipped:Shields,harm,nodead] Battle Stance; [harm,nodead] Shield Bash",
    "#showtooltip\n/cast [stance:3,harm,nodead] Pummel; [equipped:Shields,harm,nodead] Shield Bash; " ..
      "[known:2458,harm,nodead] Berserker Stance",
  },
  Revenge = { "#showtooltip\n/startattack\n/cast Revenge" },
  ["Victory Rush"] = { "#showtooltip Victory Rush\n" .. SA .. "/cast [harm,nodead] Victory Rush" },
  ["Challenge Shout"] = { "#showtooltip Challenging Shout\n/cast Challenging Shout" },
  ["Shield Slam"] = { "#showtooltip Shield Slam\n" .. SA .. "/cast [harm,nodead] Shield Slam" },
  -- an older Arms set's pack button under its own name (no set uses the name now: /codex macros tidy)
  Cleave = { "#showtooltip Cleave\n" .. SA .. "/cast [harm,nodead] Cleave" },
}

local function trim(s) return (tostring(s or ""):gsub("%s+$", "")) end

local function macroIndex(name)
  local ok, i = ns.try(GetMacroIndexByName, name)
  return ok and i or 0
end

-- The body of a macro, or nil when the client can't tell us.
local function macroBody(index)
  local ok, _, _, body = ns.try(GetMacroInfo, index)
  if ok then return body end
end

----------------------------------------------------------------------------
-- Smart macros (PathMacros.lua's COMMON_MACROS): Potion and Eat & drink, written from your bags
----------------------------------------------------------------------------

-- What each item restores, feeds and where it works: MacroItemData.lua (tools/macroitems.py, from the client's tables).
local ITEMS = ns.macroItems
local FALLBACK = { potion = 118, food = 4540, drink = 159, feed = 117 }
local NO_MANA = { WARRIOR = true, ROGUE = true }
-- Health food restores at each required level (water about 1.4 times it): for a meal the data doesn't know yet.
local MEAL_BY_LEVEL = { { 55, 2550 }, { 45, 2148 }, { 35, 1392 }, { 25, 875 }, { 15, 552 }, { 5, 244 }, { 0, 61 } }
-- itemID -> the diet it feeds ("Meat", "Fish"...; "Raw Meat" counts as Meat)
local PET_KIND = {}
for kind, ids in pairs(ITEMS.petFood) do
  for _, id in ipairs(ids) do PET_KIND[id] = (kind:gsub("^Raw ", "")) end
end

local bagVersion, scanCache = 0, {}
-- set while a body is written from an item the client hasn't loaded: that body isn't kept (looked at again soon)
local unloaded

-- itemID -> count in your bags, the reagent bag too (empty without the bag API).
local function readBagCounts()
  local C = C_Container
  local slotsFn = (C and C.GetContainerNumSlots) or GetContainerNumSlots
  local counts = {}
  if type(slotsFn) ~= "function" then return counts end
  for _, bag in ipairs(ns.bagIDs and ns.bagIDs() or { 0, 1, 2, 3, 4 }) do
    local okN, n = pcall(slotsFn, bag)
    for slot = 1, (okN and tonumber(n)) or 0 do
      local id, count
      if C and type(C.GetContainerItemInfo) == "function" then
        local ok, info = pcall(C.GetContainerItemInfo, bag, slot)
        if ok and type(info) == "table" then id, count = info.itemID, info.stackCount end
      elseif type(GetContainerItemInfo) == "function" then
        local ok, _, c, _, _, _, _, _, _, _, i = pcall(GetContainerItemInfo, bag, slot)
        if ok then id, count = i, c end
      end
      id = tonumber(id)
      if id then counts[id] = (counts[id] or 0) + (tonumber(count) or 1) end
    end
  end
  return counts
end
local function bagCounts() return readBagCounts() end

-- The spell an item casts when used ("Food", "Nutritious Food", "Drink", "Refreshment"), or nil.
local function itemSpell(id)
  local f = (type(C_Item) == "table" and C_Item.GetItemSpell) or GetItemSpell
  if type(f) ~= "function" then return end
  local ok, name, spell = pcall(f, id)
  if ok and type(name) == "string" then return ns.enSpell(name, spell) end
end

-- Whether an item's use spell is eating, drinking or both. Forever's well-fed food and drink cast
-- "Nutritious Food" / "Nutritious Drink" (Spotted Yellowtail, 2026-12-08: the Eat macro found nothing).
local function mealKind(spell)
  if type(spell) ~= "string" then return false, false end
  local s = spell:lower()
  if s:find("refreshment", 1, true) then return true, true end
  return s:find("food", 1, true) ~= nil, s:find("drink", 1, true) ~= nil
end
ns.mealKind = mealKind

-- name, required level, item level (nil while the client hasn't loaded the item); kept per item once
-- loaded, with what its use spell is (an item doesn't change)
local factCache = {}
local function itemFacts(id)
  local f = factCache[id]
  if f then return f.name, f.minLevel, f.ilvl end
  local name, _, _, ilvl, minLevel = ns.itemInfo(id)
  if not name then return end
  f = { name = name, minLevel = tonumber(minLevel) or 0, ilvl = tonumber(ilvl) or 0 }
  factCache[id] = f
  return f.name, f.minLevel, f.ilvl
end
-- Whether an item is food, drink (mealKind of its use spell), cached with its facts once loaded.
local function itemMeal(id)
  local f = factCache[id]
  if f and f.food ~= nil then return f.food, f.drink end
  local food, drink = mealKind(itemSpell(id))
  if f or itemFacts(id) then f = factCache[id]; f.food, f.drink = food, drink end
  return food, drink
end

-- A unit number the game may hide (nil then).
local function maxOf(fn, ...)
  local ok, n = ns.try(fn, "player", ...)
  if not ok or n == nil or (type(issecretvalue) == "function" and issecretvalue(n)) then return end
  return tonumber(n)
end

-- "pvp", 489: the kind of instance you're in and its map ID (battleground-only items).
local function placeNow()
  local ok, _, kind, _, _, _, _, _, map = ns.try(GetInstanceInfo)
  if not ok then return end
  return kind, tonumber(map)
end

-- Whether an item works here: `where` = false (anywhere), "pvp" (any battleground) or one battleground's map ID.
local function worksHere(where)
  if not where then return true end
  local kind, map = placeNow()
  if where == "pvp" then return kind == "pvp" end
  return where == map
end

-- Health (column 2) or mana (column 3) an item of the data gives you: its amount or its share of your maximum.
local function restored(rec, column, max)
  return rec[column] + (rec[column + 2] or 0) / 100 * (max or 0)
end

-- The strongest item of ITEMS.potions / ITEMS.stones you carry and can use. A Discolored potion gives most of its
-- heal back over time, so it counts for half: it still beats a weaker plain potion, not one of its own tier.
-- Equal ones: the higher ID (Forever's perishable and restocked copies go before the ones you can sell).
local function bestOf(list, counts, level, column)
  local max = maxOf(column == 2 and UnitHealthMax or UnitPowerMax, column == 3 and 0 or nil)
  local best, bs
  for id, rec in pairs(list) do
    if (counts[id] or 0) > 0 and rec[1] <= level and worksHere(rec[7]) then
      local score = restored(rec, column, max)
      if rec[6] > 0 then score = score / 2 - 1 end
      if score > 0 and (not bs or score > bs or (score == bs and id > best)) then best, bs = id, score end
    end
  end
  return best
end

-- Lower-case item name -> how many the quests in your log want of it, from the game's own objective lines
-- ("Darkshore Grouper: 2/6" or "2/6 Darkshore Grouper"). Empty without the quest module.
local function questWants()
  local wants, Q = {}, ns.quests
  local log = type(Q) == "table" and type(Q.logEntries) == "function" and Q.logEntries()
  if type(log) ~= "table" then return wants end
  for _, entry in pairs(log) do
    for _, o in ipairs(type(entry) == "table" and type(entry.objectives) == "table" and entry.objectives or {}) do
      local text = type(o) == "table" and type(o.text) == "string" and o.text:gsub("\239\188\154", ":") or "" -- a Chinese colon
      local need, name = text:match("^%s*%d+%s*/%s*(%d+)%s*(.-)%s*$")
      if not need then name, need = text:match("^%s*(.-)[:%s]*%d+%s*/%s*(%d+)%s*$") end
      if need and name ~= "" then
        name = name:lower()
        wants[name] = (wants[name] or 0) + tonumber(need)
      end
    end
  end
  return wants
end

-- Whether every one of an item you carry is spoken for by a quest in your log.
local function questNeeds(wants, id, count)
  if next(wants) == nil then return false end
  local name = itemFacts(id)
  if not name then unloaded = true end
  local need = name and wants[name:lower()]
  return need ~= nil and count <= need
end

-- The best food and drink in your bags for your level: what restores most; equal ones in the order conjured (free),
-- well fed, plain. Raw cooking materials only when there is nothing else, and nothing a quest in your log wants.
local function bestMeal(counts, level)
  local health, power = maxOf(UnitHealthMax), maxOf(UnitPowerMax, 0)
  local food, drink, fs, ds
  local wants = questWants()
  local function offer(id, hp, mp, rank)
    if questNeeds(wants, id, counts[id]) then return end
    if rank == 0 then hp, mp = hp > 0 and hp / 1e5 or 0, mp > 0 and mp / 1e5 or 0 end
    if hp > 0 and (not fs or hp + rank / 10 > fs or (hp + rank / 10 == fs and id > food)) then food, fs = id, hp + rank / 10 end
    if mp > 0 and (not ds or mp + rank / 10 > ds or (mp + rank / 10 == ds and id > drink)) then drink, ds = id, mp + rank / 10 end
  end
  for id in pairs(counts) do
    local rec = ITEMS.meals[id]
    if rec then
      if rec[1] <= level and worksHere(rec[7]) then offer(id, restored(rec, 2, health), restored(rec, 3, power), rec[6]) end
    elseif not ITEMS.potions[id] and not ITEMS.stones[id] then
      local isFood, isDrink = itemMeal(id) -- an item newer than the data: by its use spell and required level
      if isFood or isDrink then
        local name, minLevel = itemFacts(id)
        if not name then
          unloaded = true
        elseif minLevel <= level then
          local amount = 0
          for _, row in ipairs(MEAL_BY_LEVEL) do
            if minLevel >= row[1] then amount = row[2] break end
          end
          offer(id, isFood and amount or 0, isDrink and amount * 1.4 or 0, ns.enItem(name, id):find("^Conjured") and 3 or 1)
        end
      elseif not itemFacts(id) then
        unloaded = true -- can't tell yet
      end
    end
  end
  return food, drink
end

local function classToken()
  local _, t = UnitClass("player")
  return t
end

-- Your best bandage for your First Aid skill (any of them while the skill can't be read).
local function bestBandage(counts, level)
  local skill = ns.profSkill and ns.profSkill("FIRST_AID")
  local best, bs
  for id, rec in pairs(ITEMS.bandages) do
    if (counts[id] or 0) > 0 and (not skill or skill >= rec[1]) and rec[2] <= level and worksHere(rec[4]) then
      if not bs or rec[3] > bs or (rec[3] == bs and id > best) then best, bs = id, rec[3] end
    end
  end
  return best
end

-- The diet of your pet ("Meat", "Fish", ...): the last one seen while no pet is out, nil when never seen.
-- The client names a diet in its own language: these are the six words (another word: every pet food counts).
local DIETS = {
  Meat = "viande fleisch carne мясо 고기 肉 肉类 肉類", Fish = "poisson fisch pescado peixe pesce рыба 생선 물고기 鱼 鱼类 魚 魚類",
  Cheese = "fromage käse queso queijo formaggio сыр 치즈 奶酪 乳酪", Bread = "pain brot pan pão pane хлеб 빵 面包 麵包",
  Fungus = "champignon champignons pilz pilze fungus hongo hongos fungo грибы гриб 버섯 蘑菇",
  Fruit = "fruit fruits obst fruta frutta фрукты 과일 水果",
}
local function dietOf(t)
  if ns.english then return (t:gsub("^Raw ", "")) end
  for kind, words in pairs(DIETS) do
    if t:lower() == kind:lower() or (" " .. words .. " "):find(" " .. t:lower() .. " ", 1, true) then return kind end
  end
end
local lastDiet
local function petDiet()
  if type(GetPetFoodTypes) ~= "function" then return lastDiet end
  local ok, a, b, c, d, e, f = pcall(GetPetFoodTypes)
  if not ok or not a then return lastDiet end
  local diet = {}
  for _, t in ipairs({ a, b, c, d, e, f }) do
    if type(t) == "string" then
      local kind = dietOf(t)
      if not kind then return nil end
      diet[kind] = true
    end
  end
  lastDiet = diet
  return diet
end

-- The best food in your bags your pet eats: the highest item level (raw meat and fish count). Only what the game
-- itself lists as pet food, so no Hammer (Ham) and no Bat Wing for a quest is ever used.
local function bestPetFood(counts, level)
  local diet = petDiet()
  local wants = questWants()
  local best, bs
  for id in pairs(counts) do
    local kind = PET_KIND[id]
    if kind and (not diet or diet[kind]) and worksHere((ITEMS.meals[id] or {})[7])
      and not questNeeds(wants, id, counts[id]) then
      local name, minLevel, ilvl = itemFacts(id)
      if not name then
        unloaded = true
        minLevel, ilvl = (ITEMS.meals[id] or { 0 })[1], 0
      end
      if minLevel <= level then
        local score = ilvl * 2 + (id % 2)
        if not bs or score > bs then best, bs = id, score end
      end
    end
  end
  return best
end

-- Seconds until an item is ready: 0 when it is, or when the client doesn't say.
local function cooldownLeft(id)
  local start, duration
  for _, f in ipairs({ (type(C_Item) == "table" and C_Item.GetItemCooldown) or false,
    (type(C_Container) == "table" and C_Container.GetItemCooldown) or false, GetItemCooldown or false }) do
    if f and type(start) ~= "number" then
      local ok, a, b = pcall(f, id)
      if ok then start, duration = a, b end
    end
  end
  if type(issecretvalue) == "function" and (issecretvalue(start) or issecretvalue(duration)) then return 0 end
  if type(start) ~= "number" or type(duration) ~= "number" or start <= 0 then return 0 end
  return math.max(0, start + duration - GetTime())
end

-- Written by the Codex for one day (2026-12-23): druids left their form for a potion. Forever's forms can use
-- potions and healthstones, so a bear must never drop its armour for one. Kept so those bodies are still ours.
local OLD_FORMS = "[form:1/2/3][form:4,known:1066]"

-- The body a smart macro has with what is in your bags now.
function ns.smartBody(kind)
  local level = UnitLevel("player") or 1
  local key = kind .. ":" .. bagVersion .. ":" .. level
  if scanCache[key] then return scanCache[key] end
  unloaded = nil
  local counts, lines = bagCounts(), { "#showtooltip" }
  local cls = classToken()
  if kind == "feed" then
    lines[1] = ns.localBody("#showtooltip Feed Pet")
    lines[2] = ns.localBody("/cast Feed Pet")
    lines[3] = "/use item:" .. (bestPetFood(counts, level) or FALLBACK.feed)
  elseif kind == "potion" then
    local hs, hp = bestOf(ITEMS.stones, counts, level, 2), bestOf(ITEMS.potions, counts, level, 2)
    local locked
    for id in pairs(counts) do locked = locked or ITEMS.stoneLocks[id] end
    local wait = hs and hp and cooldownLeft(hs) or 0
    if hs and hp and not locked and wait == 0 then
      -- Neither has a global cooldown, so two /use lines would spend both on one press. A sequence waits on a step
      -- that can't be used, and the potion must never be out of reach: with a mana gem, a rune or Thistle Tea in
      -- the bags (they share the healthstone's cooldown), or the healthstone still cooling down from the last fight,
      -- both lines stay. The potion is there five times because the sequence starts over after its last step, and by
      -- then the healthstone is gone: that would be a fight of ten minutes.
      lines[#lines + 1] = "/castsequence reset=combat item:" .. hs .. (", item:" .. hp):rep(5)
    else
      if hs then lines[#lines + 1] = "/use item:" .. hs end
      if hp then lines[#lines + 1] = "/use item:" .. hp end
      if wait > 0 and ns.smartMacrosIn then ns.smartMacrosIn(wait + 1) end
    end
    if not hs and not hp then lines[#lines + 1] = "/use item:" .. FALLBACK.potion end
  else
    local mana = not NO_MANA[cls]
    local mp = mana and bestOf(ITEMS.potions, counts, level, 3)
    if cls == "DRUID" then lines[#lines + 1] = "/cancelform [nocombat]" end -- to sit down; potions work in every form
    if mp then lines[#lines + 1] = "/use [combat] item:" .. mp end
    -- rage and energy: no mana potion, so in combat the button bandages you
    local bandage = not mana and bestBandage(counts, level)
    if bandage then lines[#lines + 1] = "/use [combat,@player] item:" .. bandage end
    local food, drink = bestMeal(counts, level)
    if not mana then drink = nil end
    if food then lines[#lines + 1] = "/use [nocombat] item:" .. food end
    if drink and drink ~= food then lines[#lines + 1] = "/use [nocombat] item:" .. drink end
    if not food and not drink then
      lines[#lines + 1] = "/use [nocombat] item:" .. (mana and FALLBACK.drink or FALLBACK.food)
    end
  end
  local body = table.concat(lines, "\n")
  if unloaded then
    if ns.retrySmartMacros then ns.retrySmartMacros() end
    return body
  end
  scanCache[key] = body -- one reading at a time; a bag change bumps the version
  return body
end

-- A copy of a smart macro with the body your bags give it.
function ns.smartMacro(m)
  local copy = {}
  for k, v in pairs(m) do copy[k] = v end
  copy.body = ns.smartBody(m.smart)
  copy.template = m.body
  return copy
end

-- A body the smart macros write: only #showtooltip, /cancelform, /use item:N and the Potion's /castsequence lines.
function ns.isSmartBody(body)
  if type(body) ~= "string" or body == "" then return false end
  local any = false
  for line in (body .. "\n"):gmatch("(.-)\n") do
    line = line:gsub("%s+$", "")
    if line ~= "#showtooltip" and line ~= "#showtooltip Feed Pet" and line ~= "/cast Feed Pet"
      and line ~= ns.localBody("#showtooltip Feed Pet") and line ~= ns.localBody("/cast Feed Pet")
      and line ~= "/cancelform [nocombat]" and line ~= "/cancelform " .. OLD_FORMS
      and line ~= "/cancelform [nocombat]" .. OLD_FORMS
      and not line:match("^/castsequence reset=combat item:%d+[%d, item:]*$") and not line:match("^/use item:%d+$")
      and not line:match("^/use %[[%w,@]+%] item:%d+$") then
      return false
    end
    if line:match("item:%d+") then any = true end
  end
  return any
end

-- A name one of your class's sets gives a smart macro (Potion, Eat & drink, a hunter's Feed pet).
local function smartName(name)
  for _, set in ipairs(ns.classMacroSets and ns.classMacroSets() or {}) do
    for _, m in ipairs(set) do
      if m.name == name and m.smart then return true end
    end
  end
  return false
end

-- Two bodies the client runs alike: the same text, but for the letter case of /castsequence lines, which
-- ns.refreshSequences changes on purpose.
local function sameBody(a, b)
  a, b = trim(a), trim(b)
  if a == b then return true end
  if (ns.english and #a ~= #b) or not a:find("/castsequence", 1, true) then return false end
  local function flat(body)
    return (body:gsub("/castsequence[^\n]*", function(line)
      line = line:lower()
      return ns.english and line or line:gsub(",%s+", ",")
    end))
  end
  return flat(a) == flat(b)
end
ns.sameMacroBody = sameBody

-- A body the Codex made under this name: any version in any of your class's macro sets (the guide's and
-- every talent path's, so switching paths still updates them), or one an older Codex shipped.
local function matchesGuideBody(name, body)
  if not body or not ns.D then return false end
  body = trim(body)
  if smartName(name) and ns.isSmartBody(body) then return true end
  for _, set in ipairs(ns.classMacroSets()) do
    for _, m in ipairs(set) do
      -- `english`: the guide's own text, which an older Codex wrote on a client in another language
      if m.name == name and (sameBody(m.body, body) or (m.english and sameBody(m.english, body))) then return true end
    end
  end
  local legacy = ns.D == LevelingCodexData.WARRIOR and warriorLegacyBodies[name]
  for _, list in ipairs({ legacy or {}, ns.oldMacroBodies(name) or {} }) do
    for _, oldBody in ipairs(list) do
      if sameBody(oldBody, body) or (not ns.english and sameBody(ns.localBody(oldBody), body)) then return true end
    end
  end
  return false
end

-- Does this existing macro look like one the Codex made?
local function isOurs(index, name)
  local made = ns.charDB().made
  if made and made[name] then return true end
  return matchesGuideBody(name, macroBody(index))
end
ns.isOurMacro = isOurs

-- How many of your class's macros (any path) exist with a current or previous Codex body.
function ns.countOurMacros()
  if not ns.D then return 0 end
  local n, seen = 0, {}
  for _, set in ipairs(ns.classMacroSets()) do
    for _, m in ipairs(set) do
      if not seen[m.name] then
        seen[m.name] = true
        local i = macroIndex(m.name)
        if i > 0 and matchesGuideBody(m.name, macroBody(i)) then n = n + 1 end
      end
    end
  end
  return n
end

-- onlyExisting = true: the after-level-up refresh, which only touches macros the Codex made.
-- A macro of the player's own with a guide macro's name is never overwritten: it is kept and
-- the Codex version is offered in the copy box. Returns made, updated, failed, kept.
function ns.setupMacros(onlyExisting, quiet)
  if not ns.D then return end
  if InCombatLockdown() then
    if onlyExisting then
      pending = pending or "refresh"
    else
      pending = "full"
      ns.sayAs("talents", "you're in combat - your macros will be set up when the fight ends.")
    end
    return
  end
  if not LevelingCodexCharDB then LevelingCodexCharDB = {} end
  LevelingCodexCharDB.made = LevelingCodexCharDB.made or {}
  local level = UnitLevel("player")
  local made, updated, same, failed, kept = 0, 0, 0, {}, {}
  for _, m in ipairs(ns.macrosFor(level)) do
    local index = macroIndex(m.name)
    if index and index > 0 then
      if not isOurs(index, m.name) then
        -- the player's own macro under the same name: never overwrite it
        if not onlyExisting then kept[#kept + 1] = m end
      else
        local current = macroBody(index)
        if current and sameBody(current, m.body) then
          LevelingCodexCharDB.made[m.name] = true -- already right: nothing to do
          same = same + 1
        else
          local ok = pcall(EditMacro, index, m.name, ns.QUESTION_ICON, m.body)
          if ok then
            updated = updated + 1
            LevelingCodexCharDB.made[m.name] = true
          else
            failed[#failed + 1] = m
          end
        end
      end
    elseif not onlyExisting then
      local ok, newIndex = pcall(CreateMacro, m.name, ns.QUESTION_ICON, m.body, true)
      if ok and newIndex then
        made = made + 1
        LevelingCodexCharDB.made[m.name] = true
      else
        failed[#failed + 1] = m
      end
    end
  end
  if onlyExisting then
    if quiet then return made, updated, failed end -- a path switch tells it all in one line (MB.afterPathSwitch)
    if updated > 0 then ns.sayAs("talents", "updated " .. updated .. " macro(s) for level " .. level .. ".") end
    -- after Set up bars: new macros at this level or path go on the bars too
    if ns.macroBars and ns.macroBars.auto() and ns.after then ns.after(1, ns.macroBars.sync) end
    return made, updated, failed
  end
  if quiet then return made, updated, failed, kept end
  ns.sayAs("talents", ns.GREEN .. made .. " created|r, " .. updated .. " updated" ..
    (same > 0 and (", " .. same .. " already up to date") or "") .. " for level " .. level ..
    ". " .. ns.WHITE .. "Set up bars|r on the Macros tab (or " .. ns.WHITE .. "/codex bars|r) puts them on your buttons and keys.")
  local function names(list)
    local out = {}
    for i, m in ipairs(list) do out[i] = m.name end
    return table.concat(out, ", ")
  end
  if #kept > 0 then
    ns.sayAs("talents", "kept your own macro(s) with the same name: " .. names(kept) .. ". The Codex version is in the copy box - rename yours to use both.")
  end
  local retired = ns.retiredMacros()
  if #failed > 0 then
    ns.sayAs("talents", "couldn't make: " .. names(failed) .. ". Your character macro slots may be full." ..
      (#retired > 0 and (" Type " .. ns.WHITE .. "/codex macros tidy|r to free " .. #retired .. ".") or ""))
  end
  if #retired > 0 then
    ns.sayAs("talents", "old Codex macros your path no longer uses: " .. names(retired) .. ". Type " .. ns.WHITE ..
      "/codex macros tidy|r to delete them and free their slots.")
  end
  -- everything the player has to make by hand, in one copy box
  local manual = {}
  for _, m in ipairs(failed) do manual[#manual + 1] = m end
  for _, m in ipairs(kept) do manual[#manual + 1] = m end
  if #manual > 0 and ns.showMacroCopy then ns.showMacroCopy(manual[1], manual) end
  return made, updated, failed, kept
end

-- PLAYER_REGEN_ENABLED: finish a setup that was asked for during combat.
function ns.flushPendingMacros()
  if not pending then return end
  local mode = pending
  pending = nil
  ns.setupMacros(mode == "refresh")
end

----------------------------------------------------------------------------
-- Old macros: Codex macros your path no longer uses (another path's, or a name a later Codex dropped)
----------------------------------------------------------------------------

-- { { name, index } } of macros that still hold a Codex body but whose name your path's set doesn't use now or
-- later. Only an unedited Codex body counts: a macro you changed stays yours.
function ns.retiredMacros()
  local out = {}
  if not ns.D then return out end
  local level = UnitLevel("player") or 1
  local keep, names = {}, {}
  for _, m in ipairs(ns.pathMacros()) do
    if m.hi >= level then keep[m.name] = true end
  end
  for _, set in ipairs(ns.classMacroSets()) do
    for _, m in ipairs(set) do names[m.name] = true end
  end
  if ns.D == LevelingCodexData.WARRIOR then
    for name in pairs(warriorLegacyBodies) do names[name] = true end
  end
  local _, cls = UnitClass("player")
  for name in pairs((ns.OLD_MACRO_BODIES or {})[cls] or {}) do names[name] = true end
  for name in pairs(names) do
    if not keep[name] then
      local i = macroIndex(name)
      local body = macroBody(i)
      -- a client that can't read bodies: the ones the Codex made (charDB.made) count
      if i and i > 0 and (matchesGuideBody(name, body) or (body == nil and (ns.charDB().made or {})[name])) then
        out[#out + 1] = { name = name, index = i }
      end
    end
  end
  table.sort(out, function(a, b) return a.name < b.name end)
  return out
end

-- /codex macros tidy: delete them (never in combat; the highest index first, so the others keep theirs).
function ns.tidyMacros(quiet)
  if InCombatLockdown() then
    if not quiet then ns.sayAs("talents", "you're in combat - type /codex macros tidy again when the fight ends.") end
    return 0, {}
  end
  local list = ns.retiredMacros()
  if #list == 0 then
    if not quiet then ns.sayAs("talents", "no old Codex macros to tidy: every Codex macro you have belongs to your path.") end
    return 0, {}
  end
  table.sort(list, function(a, b) return a.index > b.index end)
  local done = {}
  local made = ns.charDB().made
  for _, r in ipairs(list) do
    if pcall(DeleteMacro, r.index) then
      done[#done + 1] = r.name
      if made then made[r.name] = nil end
    end
  end
  table.sort(done)
  -- the buttons they sat on are empty now: free for the path's own macros
  local placedOn = ns.charDB().barPlaced
  if type(placedOn) == "table" then
    local gone = {}
    for _, n in ipairs(done) do gone[n] = true end
    for slot, rec in pairs(placedOn) do
      if type(rec) ~= "table" or gone[rec.name] then placedOn[slot] = nil end
    end
  end
  if not quiet then ns.sayAs("talents", "deleted " .. #done .. " old Codex macro(s): " .. table.concat(done, ", ") .. ".") end
  return #done, done
end

----------------------------------------------------------------------------
-- Keeping the smart macros current: after a bag change, a fight or a level-up, out of combat
----------------------------------------------------------------------------

local smartQueued
local function refreshSmart()
  smartQueued = nil
  if not ns.D or ns.db().noAutoMacros then return end
  if InCombatLockdown() then return end -- PLAYER_REGEN_ENABLED comes back here
  for _, m in ipairs(ns.macrosFor(UnitLevel("player") or 1)) do
    if m.smart then
      local index = macroIndex(m.name)
      if index > 0 and isOurs(index, m.name) then
        local current = macroBody(index)
        if not current or trim(current) ~= trim(m.body) then pcall(EditMacro, index, m.name, ns.QUESTION_ICON, m.body) end
      end
    end
  end
end
ns.refreshSmartMacros = refreshSmart

local retries = 0
local function queueSmart(_, event, unit)
  if event == "UNIT_PET" and unit ~= "player" then return end
  bagVersion, scanCache = bagVersion + 1, {}
  if event then retries = 0 end
  -- at once after a fight: the next one can start within the second, and a healthstone you used up would hold
  -- the Potion's sequence back all through it
  if event == "PLAYER_REGEN_ENABLED" and not InCombatLockdown() then return refreshSmart() end
  if smartQueued then return end
  smartQueued = true
  if ns.after then ns.after(1, refreshSmart) else refreshSmart() end
end

-- An item in the bags wasn't loaded yet (login): look again, a few times.
function ns.retrySmartMacros()
  if retries >= 5 or smartQueued then return end
  retries = retries + 1
  queueSmart()
end

-- Look again in this many seconds (a healthstone's cooldown ends); one wait at a time, the soonest one.
local waitUntil
function ns.smartMacrosIn(seconds)
  local at = GetTime() + seconds
  if waitUntil and waitUntil > GetTime() and waitUntil <= at then return end
  waitUntil = at
  ns.after(seconds, function()
    if waitUntil == at then waitUntil = nil; queueSmart() end
  end)
end

local smartEvents = CreateFrame("Frame")
if select(2, UnitClass("player")) == "HUNTER" then pcall(smartEvents.RegisterEvent, smartEvents, "UNIT_PET") end
for _, ev in ipairs({ "BAG_UPDATE_DELAYED", "PLAYER_REGEN_ENABLED", "PLAYER_LEVEL_UP", "PLAYER_ENTERING_WORLD" }) do
  pcall(smartEvents.RegisterEvent, smartEvents, ev)
end
if ns.perfWatch then ns.perfWatch(smartEvents, "Macros.lua") end
smartEvents:SetScript("OnEvent", queueSmart)

----------------------------------------------------------------------------
-- Cast sequences after training. The client (Blizzard's CastSequenceManager.lua) looks up a sequence's spell IDs
-- at its first press and keeps them for the session under the exact text of the sequence. Train a new rank or take
-- a talent and the old ID never comes back from a cast, so the sequence stays on that step until a /reload. When
-- one of its spells changes ID, the Codex writes the macro again with other capitals in a spell name: the client
-- reads names in lower case, so it casts the same, but the text is new and the IDs are looked up again.
----------------------------------------------------------------------------

local seqSeen, seqTurn = {}, 0 -- [a sequence's exact text] = its steps' IDs when it was first on a macro this session

-- fn(steps) for the step list of every clause of every /castsequence line; what it returns replaces the list.
local function eachSequence(body, fn)
  return (body:gsub("(/castsequence%s+)([^\n]*)", function(cmd, rest)
    return cmd .. rest:gsub("[^;]+", function(clause)
      local head, steps = clause:match("^(%s*%[.*%]%s*)(.*)$")
      if not head then head, steps = clause:match("^(%s*)(.*)$") end
      local reset, after = steps:match("^(reset=%S+%s*)(.*)$")
      if reset then head, steps = head .. reset, after end
      return head .. (fn(steps, reset or "") or steps)
    end)
  end))
end

-- The spell IDs the client would keep for these steps now, as text; nil for a sequence of items.
local function stepIDs(steps)
  if steps:find("item:", 1, true) then return end
  local out = {}
  for step in steps:gmatch("[^,]+") do
    step = trim(step):gsub("^%s+", ""):lower()
    local ok, id = pcall(C_Spell.GetSpellIDForSpellIdentifier, step)
    id = ok and id or 0
    -- a form or stance may put another spell in its place: the client compares the base spell too
    if id ~= 0 and C_SpellBook and C_SpellBook.FindBaseSpellByID then
      local fine, base = pcall(C_SpellBook.FindBaseSpellByID, id)
      id = fine and base or id
    end
    out[#out + 1] = tostring(id)
  end
  return table.concat(out, ",")
end

-- True when the client may hold old IDs for one of this body's sequences; notes the sequences it hasn't seen.
local function sequencesStale(body)
  local stale = false
  eachSequence(body, function(steps, reset)
    local ids, key = stepIDs(steps), reset .. trim(steps)
    if ids and seqSeen[key] and seqSeen[key] ~= ids then stale = true end
    if ids and not seqSeen[key] then seqSeen[key] = ids end
  end)
  return stale
end

-- The same body with the capitals of its sequences' letters set by turn (its bits, lowest first).
local function recased(body, turn)
  return eachSequence(body, function(steps)
    if steps:find("item:", 1, true) then return end
    local n = turn
    if not steps:find("%a") then -- Cyrillic, Chinese, Korean: no letter to change, so the space after a comma goes
      return (steps:gsub(",%s+", function(gap)
        local bit = n % 2
        n = math.floor(n / 2)
        return bit == 1 and "," or gap
      end))
    end
    return (steps:gsub("%a", function(ch)
      local bit = n % 2
      n = math.floor(n / 2)
      if bit == 1 then return ch == ch:upper() and ch:lower() or ch:upper() end
    end))
  end)
end

-- Out of combat only. Returns how many macros were written again.
function ns.refreshSequences()
  if not ns.D or ns.db().noAutoMacros or InCombatLockdown() then return 0 end
  if not (C_Spell and C_Spell.GetSpellIDForSpellIdentifier) then return 0 end
  local n = 0
  for _, m in ipairs(ns.macrosFor(UnitLevel("player") or 1)) do
    if not m.smart and m.body:find("/castsequence", 1, true) then
      local index = macroIndex(m.name)
      local current = index > 0 and macroBody(index)
      if current and sameBody(current, m.body) and sequencesStale(current) then
        local body, tries = nil, 0
        repeat
          seqTurn = seqTurn + 1
          body = recased(m.body, seqTurn)
          tries = tries + 1
        until not sequencesStale(body) or tries > 64
        -- (a text that can't be varied stays until the next login)
        if body ~= current and pcall(EditMacro, index, m.name, ns.QUESTION_ICON, body) then n = n + 1 end
      end
    end
  end
  return n
end

local seqQueued
local function queueSequences()
  if seqQueued then return end
  seqQueued = true
  -- after setupMacros' own refresh at a level-up, and one pass for a visit's worth of trained spells
  ns.after(1.5, function()
    seqQueued = nil
    ns.refreshSequences()
  end)
end

local seqEvents = CreateFrame("Frame")
for _, ev in ipairs({ "SPELLS_CHANGED", "LEARNED_SPELL_IN_SKILL_LINE", "LEARNED_SPELL_IN_TAB", "PLAYER_LEVEL_UP",
  "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED" }) do
  pcall(seqEvents.RegisterEvent, seqEvents, ev)
end
if ns.perfWatch then ns.perfWatch(seqEvents, "Macros.lua") end
seqEvents:SetScript("OnEvent", queueSequences)

----------------------------------------------------------------------------
-- Action bars: each macro onto the controller button and keyboard key the Macros tab shows, in one click
-- (out of combat). What a slot held before is kept, so Undo puts it back.
----------------------------------------------------------------------------

local MB = {}
ns.macroBars = MB

-- Forever's controller bars (Blizzard_GamepadActionBars/ActionBindingUtil.lua): a page has four bars of eight,
-- top (no trigger), left (LT), right (RT) and bottom (LT+RT), each a D-pad group (Left, Up, Right, Down) then a
-- face group (X, Y, B, A). The top bar's face buttons (page slots 5-8) are the game's own: storage skips them.
MB.PAD_BAR = { [""] = 0, LT = 8, RT = 16, ["LT+RT"] = 24, ["RT+LT"] = 24 }
MB.PAD_BUTTON = { Left = 1, Up = 2, Right = 3, Down = 4, X = 5, Y = 6, B = 7, A = 8 }
-- GamepadStanceBarOverride: which page 1 bar a stance or form bar takes over (2 left, 3 right, 4 bottom)
MB.STANCE_TAKES = { [2] = 8, [3] = 16, [4] = 24 }
-- Keyboard bars a stance or form swaps in (GetBonusBarOffset): 0 = the main bar, k = slots 72 + 12 (k - 1) + n
MB.FORM_BARS = { ["Cat Form"] = { 1, 2 }, ["Bear Form"] = { 3 }, ["Dire Bear Form"] = { 3 } }
MB.CLASS_BARS = { WARRIOR = { 0, 1, 2, 3 }, ROGUE = { 0, 1 } }
-- MULTIACTIONBAR1..7: the slot before each bar's first button
MB.MULTI = { 60, 48, 24, 36, 144, 156, 168 }

local undoSession -- the last run's backup, in case saved variables don't load

local function api(name) return type(_G[name]) == "function" and _G[name] end

-- "RT+A (in Cat Form)" -> "RT+A", "Cat Form"
function MB.splitForm(text)
  text = tostring(text or "")
  local base, form = text:match("^(.-)%s*%(in (.-)%)%s*$")
  if base then return base, form end
  return text, nil
end

-- "LT+RT+Left" -> page slot id 25, or nil
function MB.padSlotID(pad)
  local base = MB.splitForm(pad)
  local button = base:match("([^+]+)$")
  if not button or not MB.PAD_BUTTON[button] then return end
  local trig = base:sub(1, math.max(0, #base - #button - 1))
  local bar = MB.PAD_BAR[trig]
  if not bar then return end
  return bar + MB.PAD_BUTTON[button], MB.PAD_BUTTON[button]
end

-- Page 1's storage slot for a page slot id (GetGamepadStorageSlotIndexFromPageAndPageUnitSlotID).
function MB.padStorage(id)
  local G = C_GamepadUI
  if type(G) ~= "table" or type(G.GetFirstGamepadActionStorageSlotIndex) ~= "function" or not id then return end
  local ok, first = pcall(G.GetFirstGamepadActionStorageSlotIndex)
  first = ok and tonumber(first)
  if not first or (id >= 5 and id <= 8) then return end
  local slot = first + id - 1 - (id >= 5 and 4 or 0)
  if type(G.IsValidGamepadActionStorageSlotIndex) == "function" then
    local okV, valid = pcall(G.IsValidGamepadActionStorageSlotIndex, slot)
    if okV and valid == false then return end
  end
  return slot
end

-- "Shift+1" -> "SHIFT-1" (the game's binding key, modifiers in ALT-CTRL-SHIFT order)
function MB.bindingKey(kb)
  local base = MB.splitForm(kb)
  local mods, key = {}, nil
  for part in base:gmatch("[^+]+") do
    local p = part:upper():gsub("^%s+", ""):gsub("%s+$", "")
    if p == "SHIFT" or p == "CTRL" or p == "ALT" then mods[p] = true else key = p end
  end
  if not key or key == "" then return end
  return (mods.ALT and "ALT-" or "") .. (mods.CTRL and "CTRL-" or "") .. (mods.SHIFT and "SHIFT-" or "") .. key
end

-- The action slot a binding command presses: ACTIONBUTTONn -> n, "main"; MULTIACTIONBARbBUTTONn -> its slot.
function MB.commandSlot(action)
  action = tostring(action or "")
  local n = action:match("^ACTIONBUTTON(%d+)$")
  if n then return tonumber(n), "main" end
  local b, m = action:match("^MULTIACTIONBAR(%d)BUTTON(%d+)$")
  b, m = tonumber(b), tonumber(m)
  if b and MB.MULTI[b] and m then return MB.MULTI[b] + m, "multi" end
end

local function classToken() local _, c = UnitClass("player"); return c end

-- The name of the form or stance you are in, or nil.
local function currentForm()
  local getForm, info = api("GetShapeshiftForm"), api("GetShapeshiftFormInfo")
  if not getForm or not info then return end
  local ok, i = pcall(getForm)
  i = ok and tonumber(i)
  if not i or i == 0 then return end
  local okI, _, _, _, spellID = pcall(info, i)
  if not okI or not spellID then return end
  local name
  if type(C_Spell) == "table" and type(C_Spell.GetSpellName) == "function" then
    local okN, n = pcall(C_Spell.GetSpellName, spellID); if okN then name = n end
  end
  if not name and api("GetSpellInfo") then local okN, n = pcall(GetSpellInfo, spellID); if okN then name = n end end
  return ns.enSpell(name, spellID)
end

-- The active stance or form's controller bar: its first storage slot and the page 1 bar it covers (8/16/24),
-- or nil when it shows nowhere (the setting is None) or you're in no stance.
local function stanceBar()
  local G = C_GamepadUI
  if type(G) ~= "table" or type(G.GetFirstGamepadActionBarStorageSlotIndexForActiveStance) ~= "function" then return end
  local over = api("GetCVar") and tonumber((select(2, pcall(GetCVar, "GamepadStanceBarOverride"))))
  local takes = over and MB.STANCE_TAKES[over]
  if not takes then return end
  local ok, first = pcall(G.GetFirstGamepadActionBarStorageSlotIndexForActiveStance)
  first = ok and tonumber(first)
  if first then return first, takes end
end

-- Where each macro for your level goes: { { slot, name, how = "pad"/"key", label } }, the macros it can't place
-- ({ name, label, why }) and the keys bound to no action button ({ key, label, name, was }).
function MB.plan(level, stanceOnly)
  local list = ns.macrosFor and ns.macrosFor(level or UnitLevel("player") or 1) or {}
  -- a form's own macros claim their buttons on the form bar before the others are copied onto it
  local ordered = {}
  for _, m in ipairs(list) do if m.pad and select(2, MB.splitForm(m.pad)) then ordered[#ordered + 1] = m end end
  for _, m in ipairs(list) do if not (m.pad and select(2, MB.splitForm(m.pad))) then ordered[#ordered + 1] = m end end
  list = ordered
  local out, skipped, unbound, seen = {}, {}, {}, {}
  local cls = classToken()
  local function add(slot, m, how, label, stance)
    if not slot or seen[slot] then return end
    if stanceOnly and not stance then return end
    seen[slot] = true
    out[#out + 1] = { slot = slot, name = m.name, how = how, label = label, stance = stance }
  end
  local stanceFirst, stanceTakes = stanceBar()
  local form = currentForm()
  local gamepadBars = type(C_GamepadUI) == "table"
  for _, m in ipairs(list) do
    -- controller
    if gamepadBars and m.pad and m.pad ~= "" then
      local id, button = MB.padSlotID(m.pad)
      local _, wantForm = MB.splitForm(m.pad)
      if not id then
        skipped[#skipped + 1] = { name = m.name, label = m.pad, why = "not a controller bar button" }
      elseif wantForm then
        if form == wantForm and stanceFirst then
          add(stanceFirst + button - 1, m, "pad", m.pad, true)
        else
          skipped[#skipped + 1] = { name = m.name, label = m.pad, why = form == wantForm and
            "your controller settings show no bar for forms" or ("shift into " .. wantForm .. " and press it again") }
        end
      else
        add(MB.padStorage(id), m, "pad", m.pad)
        -- in a stance or form whose bar covers this trigger (Battle Stance's bar takes R2's place), on that bar
        -- too: every stance and form has a bar of its own, filled the first time you're in it (MB.fillStance)
        if stanceFirst and stanceTakes == id - button then
          add(stanceFirst + button - 1, m, "pad", m.pad, true)
        end
      end
    end
    -- keyboard
    if m.kb and m.kb ~= "" and not stanceOnly then
      local key = MB.bindingKey(m.kb)
      local _, wantForm = MB.splitForm(m.kb)
      local okA, action = pcall(api("GetBindingAction") or function() end, key or "")
      local n, kind = MB.commandSlot(okA and action)
      if not key then
        skipped[#skipped + 1] = { name = m.name, label = m.kb, why = "not a key" }
      elseif not n then
        if wantForm then
          skipped[#skipped + 1] = { name = m.name, label = m.kb, why = key .. " isn't an action bar key" }
        else
          unbound[#unbound + 1] = { key = key, label = m.kb, name = m.name, was = okA and action ~= "" and action or nil }
        end
      elseif kind == "multi" then
        add(n, m, "key", m.kb)
      else
        local bars = wantForm and MB.FORM_BARS[wantForm] or (not wantForm and (MB.CLASS_BARS[cls] or { 0 }))
        if not bars then
          skipped[#skipped + 1] = { name = m.name, label = m.kb, why = "no bar for " .. wantForm }
        else
          for _, k in ipairs(bars) do add(k == 0 and n or (72 + 12 * (k - 1) + n), m, "key", m.kb) end
        end
      end
    end
  end
  return out, skipped, unbound
end

local function slotInfo(slot)
  local f = api("GetActionInfo")
  if not f then return end
  local ok, t, id = pcall(f, slot)
  if not ok then return end
  local name
  if t == "macro" and api("GetActionText") then
    local okT, text = pcall(GetActionText, slot); if okT then name = text end
  end
  return t, id, name
end

local function holdsMacro(slot, index, name)
  local t, id, text = slotInfo(slot)
  return t == "macro" and (id == index or (text and text == name))
end

function MB.undoData()
  local saved = ns.charDB().barUndo
  if type(saved) == "table" and type(saved.slots) == "table" then return saved end
  return undoSession
end

-- Start over without putting anything back (a fresh baseline).
function MB.forgetUndo()
  undoSession = nil
  ns.charDB().barUndo = nil
end

local function newUndo()
  local u = MB.undoData()
  if not u then
    u = { at = time and time() or 0, slots = {}, binds = {} }
    undoSession = u
    LevelingCodexCharDB = LevelingCodexCharDB or {}
    LevelingCodexCharDB.barUndo = u
  end
  u.binds = u.binds or {}
  return u
end

local queued

-- Every name a Codex macro of your class can have (any path, the smart ones, older Codex names).
local function codexNames()
  local names = {}
  for _, set in ipairs(ns.classMacroSets and ns.classMacroSets() or {}) do
    for _, m in ipairs(set) do names[m.name] = true end
  end
  for _, m in ipairs(ns.COMMON_MACROS or {}) do if m.name then names[m.name] = true end end
  local _, cls = UnitClass("player")
  for name in pairs((ns.OLD_MACRO_BODIES or {})[cls] or {}) do names[name] = true end
  for name in pairs(warriorLegacyBodies) do names[name] = true end
  return names
end

-- charDB.barPlaced[slot] = { name, stance (the stance bar's first slot, for its slots) }: what Set up bars put
-- where, so a later refresh knows which buttons are still the Codex's to change and which you made your own.
local function placedRecords()
  LevelingCodexCharDB = LevelingCodexCharDB or {}
  if type(LevelingCodexCharDB.barPlaced) ~= "table" then LevelingCodexCharDB.barPlaced = {} end
  return LevelingCodexCharDB.barPlaced
end

-- May a refresh (not a Set up bars click) put a macro on this slot? Empty, or a Codex macro sits there, and
-- not a slot the Codex filled that you have since changed.
local function refreshMay(slot, names)
  local t, _, text = slotInfo(slot)
  local rec = placedRecords()[slot]
  if rec and rec.name ~= text then
    -- you changed it, unless what we put there is gone (a deleted macro leaves the button empty)
    if t or macroIndex(rec.name) > 0 then return false end
  end
  if not t then return true end
  return t == "macro" and text and names[text] and macroIndex(text) > 0 and isOurs(macroIndex(text), text) or false
end

local function backup(undo, slot)
  if undo.slots[slot] == nil then
    local t, id, text = slotInfo(slot)
    undo.slots[slot] = t and { t = t, id = id, name = text } or false
  end
end

-- Put the plan's macros on their slots. full = a Set up bars click (every planned slot), else a refresh (only
-- slots refreshMay allows). stance = the stance bar's first slot when only that bar is being done. Buttons the
-- Codex filled earlier that the plan no longer uses (a macro that moved or left your path) are emptied, when
-- they still hold what it put there. Returns placed, on the controller, on the keyboard, already there, cleared.
local function applyPlan(plan, full, stanceOnly)
  local undo = newUndo()
  local records = placedRecords()
  local names = codexNames()
  local stanceFirst = stanceBar()
  local planned = {}
  local placed, pads, keys, same, cleared = 0, 0, 0, 0, 0
  for _, p in ipairs(plan) do
    planned[p.slot] = true
    local index = macroIndex(p.name)
    if index > 0 then
      if holdsMacro(p.slot, index, p.name) then
        same = same + 1
        records[p.slot] = { name = p.name, stance = p.stance and stanceFirst or nil }
      elseif full or refreshMay(p.slot, names) then
        backup(undo, p.slot)
        ClearCursor()
        pcall(PickupMacro, index)
        pcall(PlaceAction, p.slot)
        ClearCursor()
        if holdsMacro(p.slot, index, p.name) then
          placed = placed + 1
          records[p.slot] = { name = p.name, stance = p.stance and stanceFirst or nil }
          if p.how == "pad" then pads = pads + 1 else keys = keys + 1 end
        end
      end
    end
  end
  -- stale buttons: on the bars this run covers (the keyboard and page bars, or only this stance's bar)
  for slot, rec in pairs(records) do
    local covered
    if type(rec) ~= "table" then covered = false
    elseif rec.stance then covered = rec.stance == stanceFirst
    else covered = not stanceOnly end
    if covered and not planned[slot] then
      local t, _, text = slotInfo(slot)
      if t == "macro" and text == rec.name and api("PickupAction") then
        backup(undo, slot)
        ClearCursor()
        pcall(PickupAction, slot)
        ClearCursor()
        cleared = cleared + 1
      end
      records[slot] = nil
    elseif type(rec) ~= "table" then
      records[slot] = nil
    end
  end
  return placed, pads, keys, same, cleared
end

-- Put the macros on their buttons and keys. auto = the quiet refresh after a level-up or a path switch: it
-- changes only buttons that are empty or hold Codex macros you haven't moved. quiet = say nothing (the caller
-- tells it). Returns placed, the plan's skipped and unbound lists, macros made, cleared.
function MB.place(auto, quiet)
  if not ns.D then return 0 end
  if InCombatLockdown() then
    queued = queued or (auto and "auto" or "full")
    if not auto then queued = "full"; ns.sayAs("talents", "you're in combat - your bars will be set up when the fight ends.") end
    return 0
  end
  if not (api("PickupMacro") and api("PlaceAction") and api("ClearCursor")) then
    if not auto then ns.sayAs("talents", "this client doesn't let add-ons place action buttons: drag the macros from Esc > Macros.") end
    return 0
  end
  -- the macros first (quietly after a level-up: only ones still missing)
  local made = ns.setupMacros(false, auto) or 0
  local plan, skipped, unbound = MB.plan()
  local placed, pads, keys, same, cleared = applyPlan(plan, not auto)
  LevelingCodexCharDB = LevelingCodexCharDB or {}
  LevelingCodexCharDB.barAuto = true
  local stanceFirst = stanceBar()
  local otherBars = false
  if stanceFirst then
    LevelingCodexCharDB.barStances = LevelingCodexCharDB.barStances or {}
    if not auto then LevelingCodexCharDB.barStances = {} end -- a fresh setup fills every stance bar again
    LevelingCodexCharDB.barStances[stanceFirst] = true
    otherBars = not auto and MB.hasStances()
  elseif not auto then
    LevelingCodexCharDB.barStances = nil
  end
  if quiet then
  elseif auto then
    if placed > 0 then ns.sayAs("talents", "put " .. placed .. " macro(s) on your bars. Undo is on the Macros tab.") end
  else
    local parts = {}
    if pads > 0 then parts[#parts + 1] = pads .. " on your controller" end
    if keys > 0 then parts[#parts + 1] = keys .. " on your keyboard bars" end
    ns.sayAs("talents", (placed > 0 and ("placed " .. table.concat(parts, " and ")) or "nothing to move") ..
      (same > 0 and (" (" .. same .. " already there)") or "") .. ". Undo on the Macros tab puts your old buttons back.")
    if otherBars then
      ns.sayAs("talents", "each stance or form has its own controller bar: it gets these macros the first time you switch to it out of combat.")
    end
    if #skipped > 0 then
      local s = {}
      for i = 1, math.min(#skipped, 4) do s[i] = skipped[i].name .. " (" .. skipped[i].why .. ")" end
      ns.sayAs("talents", "not placed: " .. table.concat(s, ", ") .. ".")
    end
    if #unbound > 0 then
      local s = {}
      for i, u in ipairs(unbound) do s[i] = u.label end
      ns.sayAs("talents", "these keys aren't action bar keys: " .. table.concat(s, ", ") ..
        ". Bind keys on the Macros tab binds each to its macro.")
    end
  end
  if ns.refreshTab then ns.refreshTab("macros") end
  return placed, skipped, unbound, made, cleared
end

local pathQueued
-- A talent path switch with your bars kept set up: the old path's untouched Codex macros go (their buttons
-- empty), the new path's are made and put on their buttons, and one chat line says what changed.
function MB.afterPathSwitch(spec, updated)
  if InCombatLockdown() then
    pathQueued = { spec = spec, updated = updated }
    ns.sayAs("talents", "your macros and bars follow the " .. spec .. " path when the fight ends.")
    return
  end
  pathQueued = nil
  local _, gone = ns.tidyMacros(true)
  local placed, _, _, made = MB.place(true, true)
  local bits = {}
  if (updated or 0) > 0 then bits[#bits + 1] = updated .. " updated" end
  if (made or 0) > 0 then bits[#bits + 1] = made .. " new" end
  if gone and #gone > 0 then bits[#bits + 1] = #gone .. " old removed (" .. table.concat(gone, ", ") .. ")" end
  if (placed or 0) > 0 then bits[#bits + 1] = placed .. " button(s) changed" end
  ns.sayAs("talents", "your macros and bars now follow the " .. spec .. " path" ..
    (#bits > 0 and (": " .. table.concat(bits, ", ")) or "") .. "." ..
    (stanceBar() and MB.hasStances() and " Your other stance bars catch up when you switch to them." or ""))
end

-- Bind the keys that press no action button straight to their macros (what each did before is kept for Undo).
function MB.bindKeys()
  if InCombatLockdown() then ns.sayAs("talents", "you're in combat - bind the keys when the fight ends."); return 0 end
  local setMacro, set, save = api("SetBindingMacro"), api("SetBinding"), api("SaveBindings")
  if not setMacro and not set then return 0 end
  local _, _, unbound = MB.plan()
  local undo = newUndo()
  local done = {}
  for _, u in ipairs(unbound) do
    if macroIndex(u.name) > 0 then
      if undo.binds[u.key] == nil then undo.binds[u.key] = u.was or false end
      local ok = setMacro and pcall(setMacro, u.key, u.name) or pcall(set, u.key, "MACRO " .. u.name)
      if ok then done[#done + 1] = u.label .. " = " .. u.name end
    end
  end
  if #done > 0 and save then
    local okSet, which = pcall(api("GetCurrentBindingSet") or function() return 2 end)
    pcall(save, okSet and which or 2)
  end
  ns.sayAs("talents", #done > 0 and ("bound " .. table.concat(done, ", ") .. ".") or "no keys to bind.")
  if ns.refreshTab then ns.refreshTab("macros") end
  return #done
end

function MB.unboundKeys()
  local _, _, unbound = MB.plan()
  return unbound
end

function MB.canUndo()
  local u = MB.undoData()
  return u and (next(u.slots or {}) ~= nil or next(u.binds or {}) ~= nil) or false
end

-- Put back what the bars and keys held before the Codex placed its macros.
function MB.undo()
  if InCombatLockdown() then ns.sayAs("talents", "you're in combat - undo when the fight ends."); return 0 end
  local u = MB.undoData()
  if not u then ns.sayAs("talents", "nothing to undo."); return 0 end
  local back, lost = 0, 0
  for slot, prev in pairs(u.slots or {}) do
    ClearCursor()
    if prev then
      if prev.t == "spell" and api("PickupSpell") then pcall(PickupSpell, prev.id)
      elseif prev.t == "macro" then
        local i = prev.name and macroIndex(prev.name) or 0
        pcall(PickupMacro, i > 0 and i or prev.id)
      elseif prev.t == "item" and api("PickupItem") then pcall(PickupItem, prev.id) end
      local okC, cursor = pcall(api("GetCursorInfo") or function() end)
      if okC and cursor then pcall(PlaceAction, slot); back = back + 1 else lost = lost + 1 end
    else
      if api("PickupAction") then pcall(PickupAction, slot) end
      back = back + 1
    end
    ClearCursor()
  end
  local set, save = api("SetBinding"), api("SaveBindings")
  local keys = 0
  for key, was in pairs(u.binds or {}) do
    if set then pcall(set, key, was or nil); keys = keys + 1 end
  end
  if keys > 0 and save then
    local okSet, which = pcall(api("GetCurrentBindingSet") or function() return 2 end)
    pcall(save, okSet and which or 2)
  end
  undoSession = nil
  ns.charDB().barUndo = nil
  ns.charDB().barAuto = nil
  ns.charDB().barStances = nil
  ns.charDB().barPlaced = nil
  ns.sayAs("talents", "put back " .. back .. " bar button(s)" .. (keys > 0 and (" and " .. keys .. " key(s)") or "") ..
    (lost > 0 and (", " .. lost .. " couldn't come back (a mount, toy or set)") or "") .. ".")
  if ns.refreshTab then ns.refreshTab("macros") end
  return back
end

function MB.auto() return ns.charDB().barAuto and true or false end
function MB.setAuto(on) LevelingCodexCharDB = LevelingCodexCharDB or {}; LevelingCodexCharDB.barAuto = on and true or nil end

-- After a level-up refresh or a path switch: place the new macros, when you have used Set up bars.
function MB.sync()
  if MB.auto() and not ns.db().noAutoMacros then MB.place(true) end
end

-- More than one stance or form to switch between?
function MB.hasStances()
  local n = api("GetNumShapeshiftForms")
  local ok, count = pcall(n or function() return 0 end)
  return ok and (tonumber(count) or 0) > 1
end

local stancePending
-- The stance or form you just switched to has a controller bar of its own (GetFirstGamepadActionBarStorageSlotIndex-
-- ForActiveStance): the first time you're in it after Set up bars, its bar gets the macros like the one you set up
-- in; after that only its empty buttons are filled (new macros from a level-up). Out of combat only.
function MB.fillStance()
  stancePending = nil
  if not ns.D or not MB.auto() or ns.db().noAutoMacros then return 0 end
  if InCombatLockdown() then stancePending = true; return 0 end
  if not (api("PickupMacro") and api("PlaceAction") and api("ClearCursor")) then return 0 end
  local first = stanceBar()
  if not first then return 0 end
  local done = ns.charDB().barStances or {}
  local placed = applyPlan(MB.plan(nil, true), not done[first], true)
  LevelingCodexCharDB = LevelingCodexCharDB or {}
  LevelingCodexCharDB.barStances = LevelingCodexCharDB.barStances or {}
  LevelingCodexCharDB.barStances[first] = true
  if placed > 0 then
    local form = currentForm()
    ns.sayAs("talents", "put " .. placed .. " macro(s) on your " .. (form and (form .. " ") or "") ..
      "controller bar. Undo is on the Macros tab.")
  end
  return placed
end

local barEvents = CreateFrame("Frame")
barEvents:RegisterEvent("PLAYER_REGEN_ENABLED")
for _, ev in ipairs({ "UPDATE_SHAPESHIFT_FORM", "UPDATE_BONUS_ACTIONBAR" }) do pcall(barEvents.RegisterEvent, barEvents, ev) end
if ns.perfWatch then ns.perfWatch(barEvents, "Macros.lua bars") end
local stanceTimer
barEvents:SetScript("OnEvent", function(_, event)
  if event ~= "PLAYER_REGEN_ENABLED" then
    -- a form change fires both events, sometimes twice: one look once they settle
    if MB.auto() and not stanceTimer and ns.after then
      stanceTimer = true
      ns.after(0.3, function() stanceTimer = nil; MB.fillStance() end)
    end
    return
  end
  if pathQueued then MB.afterPathSwitch(pathQueued.spec, pathQueued.updated) end
  if stancePending then MB.fillStance() end
  if not queued then return end
  local mode = queued
  queued = nil
  MB.place(mode == "auto")
end)
