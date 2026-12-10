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

-- Worst first; the best one you carry wins. Item IDs, so any client language works.
local HEALTHSTONES = { 5512, 19004, 19005, 5511, 19006, 19007, 5509, 19008, 19009, 5510, 19010, 19011, 9421, 19012, 19013 }
-- Forever's own copies count too (the game reference, 2026-12-08): Perishable and level-1 restocked potions,
-- the Discolored ones, Healing and Mana Draughts, the Rejuvenation Potions (health and mana).
local HEAL_POTIONS = { 118, 268881, 287966, 2456, 4596, 282011, 858, 268882, 287967, 247239, 929, 268883, 247240,
  1710, 223914, 287977, 247241, 3928, 288896, 17349, 18839, 247242, 13446, 223913, 17348, 241650, 18253 }
local MANA_POTIONS = { 2455, 287968, 2456, 3385, 287969, 282013, 3827, 6149, 13443, 288897, 17352, 18841, 13444,
  17351, 18253 }
local FALLBACK = { potion = 118, food = 4540, drink = 159, feed = 117 }
-- Bandages, worst first, with the First Aid skill each needs.
local BANDAGES = { { 1251, 1 }, { 2581, 40 }, { 3530, 80 }, { 3531, 115 }, { 6450, 150 }, { 6451, 180 },
  { 8544, 210 }, { 8545, 240 }, { 14529, 260 }, { 14530, 290 } }
-- What a pet food is, from its name (English; Forever's items are). Checked in this order, so "Crab Cake" is
-- fish and "Tough Hunk of Bread" is bread, not meat.
local PET_FOOD = {
  { "Fish", { "Fish", "Snapper", "Salmon", "Catfish", "Mackerel", "Trout", "Grouper", "Mightfish", "Squid", "Eel",
    "Yellowtail", "Lobster", "Clam", "Crab", "Bass", "Mudfish", "Sagefish", "Sardine", "Smallfish", "Rockscale" } },
  { "Bread", { "Bread", "Muffin", "Biscuit", "Roll", "Cornbread", "Cake", "Pie", "Pastry", "Strudel", "Bun" } },
  { "Cheese", { "Cheese", "Cheddar", "Brie", "Swiss", "Gouda" } },
  { "Fungus", { "Mushroom", "Morel", "Fungus", "Truffle", " Cap" } },
  { "Fruit", { "Apple", "Banana", "Melon", "Peach", "Grape", "Plantain", "Fruit", "Cherry", "Berry", "Pear" } },
  { "Meat", { "Meat", "Jerky", "Haunch", "Mutton", "Steak", "Ham", "Shank", "Chop", "Ribs", "Venison", "Sausage",
    "Flank", "Loin", "Wing", "Leg", "Quail", "Bacon", "Kabob", "Chunk", "Snout", "Flesh", "Tender", "Boar", "Wolf" } },
}
local NOT_PET_FOOD = { "Water", "Juice", "Milk", "Nectar", "Dew", "Elixir", "Potion", "Oil", "Recipe", "Pattern" }
local NO_MANA = { WARRIOR = true, ROGUE = true }
local POTIONS = {}
for _, list in ipairs({ HEALTHSTONES, HEAL_POTIONS, MANA_POTIONS }) do
  for _, id in ipairs(list) do POTIONS[id] = true end
end

local bagVersion, scanCache = 0, {}

-- itemID -> count in bags 0-4 (empty without the bag API).
local function readBagCounts()
  local C = C_Container
  local slotsFn = (C and C.GetContainerNumSlots) or GetContainerNumSlots
  local counts = {}
  if type(slotsFn) ~= "function" then return counts end
  for bag = 0, 4 do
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
  local ok, name = pcall(f, id)
  if ok and type(name) == "string" then return name end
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

local function bestOf(list, counts, level)
  local best
  for _, id in ipairs(list) do
    if (counts[id] or 0) > 0 then
      local _, minLevel = itemFacts(id)
      if (minLevel or 0) <= level then best = id end
    end
  end
  return best
end

-- The best food and drink in your bags for your level: the highest required level, conjured first on a tie.
local function bestMeal(counts, level)
  local food, drink, fs, ds
  for id in pairs(counts) do
    if not POTIONS[id] then
      local isFood, isDrink = itemMeal(id)
      if isFood or isDrink then
        local name, minLevel, ilvl = itemFacts(id)
        if name and minLevel <= level then
          local score = minLevel * 1000 + (name:find("^Conjured") and 500 or 0) + ilvl * 2 + (id % 2)
          if isFood and (not fs or score > fs) then food, fs = id, score end
          if isDrink and (not ds or score > ds) then drink, ds = id, score end
        end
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
local function bestBandage(counts)
  local skill = ns.profSkill and ns.profSkill("FIRST_AID")
  local best
  for _, b in ipairs(BANDAGES) do
    if (counts[b[1]] or 0) > 0 and (not skill or skill >= b[2]) then best = b[1] end
  end
  return best
end

-- What kind of pet food an item is by its name, or nil.
local function petFoodKind(name)
  for _, w in ipairs(NOT_PET_FOOD) do
    if name:find(w, 1, true) then return end
  end
  for _, kind in ipairs(PET_FOOD) do
    for _, w in ipairs(kind[2]) do
      if name:find(w, 1, true) then return kind[1] end
    end
  end
end

-- The diet of your pet ("Meat", "Fish", ...; "Raw Meat" counts as Meat): nil when the client can't say.
local function petDiet()
  if type(GetPetFoodTypes) ~= "function" then return end
  local ok, a, b, c, d, e, f = pcall(GetPetFoodTypes)
  if not ok or not a then return end
  local diet = {}
  for _, t in ipairs({ a, b, c, d, e, f }) do
    if type(t) == "string" then diet[(t:gsub("^Raw ", ""))] = true end
  end
  return diet
end

-- The best food in your bags your pet eats: the highest item level you can use (raw meat and fish count).
local function bestPetFood(counts, level)
  local diet = petDiet()
  local best, bs
  for id in pairs(counts) do
    if not POTIONS[id] and not select(2, itemMeal(id)) then
      local name, minLevel, ilvl = itemFacts(id)
      local kind = name and petFoodKind(name)
      if kind and (not diet or diet[kind]) and minLevel <= level then
        local score = ilvl * 2 + (id % 2)
        if not bs or score > bs then best, bs = id, score end
      end
    end
  end
  return best
end

-- The body a smart macro has with what is in your bags now.
function ns.smartBody(kind)
  local level = UnitLevel("player") or 1
  local key = kind .. ":" .. bagVersion .. ":" .. level
  if scanCache[key] then return scanCache[key] end
  local counts, lines = bagCounts(), { "#showtooltip" }
  local cls = classToken()
  if kind == "feed" then
    lines[1] = "#showtooltip Feed Pet"
    lines[2] = "/cast Feed Pet"
    lines[3] = "/use item:" .. (bestPetFood(counts, level) or FALLBACK.feed)
  elseif kind == "potion" then
    local hs, hp = bestOf(HEALTHSTONES, counts, level), bestOf(HEAL_POTIONS, counts, level)
    if hs then lines[#lines + 1] = "/use item:" .. hs end
    if hp then lines[#lines + 1] = "/use item:" .. hp end
    if not hs and not hp then lines[#lines + 1] = "/use item:" .. FALLBACK.potion end
  else
    local mana = not NO_MANA[cls]
    if cls == "DRUID" then lines[#lines + 1] = "/cancelform [nocombat]" end
    local mp = mana and bestOf(MANA_POTIONS, counts, level)
    if mp then lines[#lines + 1] = "/use [combat] item:" .. mp end
    -- rage and energy: no mana potion, so in combat the button bandages you
    local bandage = not mana and bestBandage(counts)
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
  scanCache = { [key] = body } -- one reading at a time; a bag change bumps the version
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

-- A body the smart macros write: only #showtooltip, /cancelform [nocombat] and /use item:N lines.
function ns.isSmartBody(body)
  if type(body) ~= "string" or body == "" then return false end
  local any = false
  for line in (body .. "\n"):gmatch("(.-)\n") do
    line = line:gsub("%s+$", "")
    if line ~= "#showtooltip" and line ~= "#showtooltip Feed Pet" and line ~= "/cast Feed Pet"
      and line ~= "/cancelform [nocombat]" and not line:match("^/use item:%d+$")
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

-- A body the Codex made under this name: any version in any of your class's macro sets (the guide's and
-- every talent path's, so switching paths still updates them), or one an older Codex shipped.
local function matchesGuideBody(name, body)
  if not body or not ns.D then return false end
  body = trim(body)
  if smartName(name) and ns.isSmartBody(body) then return true end
  for _, set in ipairs(ns.classMacroSets()) do
    for _, m in ipairs(set) do
      if m.name == name and trim(m.body) == body then return true end
    end
  end
  local legacy = ns.D == LevelingCodexData.WARRIOR and warriorLegacyBodies[name]
  for _, list in ipairs({ legacy or {}, ns.oldMacroBodies(name) or {} }) do
    for _, oldBody in ipairs(list) do
      if trim(oldBody) == body then return true end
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
function ns.setupMacros(onlyExisting)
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
        if current and trim(current) == trim(m.body) then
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
    if updated > 0 then ns.sayAs("talents", "updated " .. updated .. " macro(s) for level " .. level .. ".") end
    return made, updated, failed
  end
  ns.sayAs("talents", ns.GREEN .. made .. " created|r, " .. updated .. " updated" ..
    (same > 0 and (", " .. same .. " already up to date") or "") .. " for level " .. level ..
    ". Open " .. ns.WHITE .. "Esc > Macros|r (character tab) and drag them onto your bars - /codex shows where.")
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
      if i and i > 0 and matchesGuideBody(name, macroBody(i)) then out[#out + 1] = { name = name, index = i } end
    end
  end
  table.sort(out, function(a, b) return a.name < b.name end)
  return out
end

-- /codex macros tidy: delete them (never in combat; the highest index first, so the others keep theirs).
function ns.tidyMacros()
  if InCombatLockdown() then
    ns.sayAs("talents", "you're in combat - type /codex macros tidy again when the fight ends.")
    return 0
  end
  local list = ns.retiredMacros()
  if #list == 0 then
    ns.sayAs("talents", "no old Codex macros to tidy: every Codex macro you have belongs to your path.")
    return 0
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
  ns.sayAs("talents", "deleted " .. #done .. " old Codex macro(s): " .. table.concat(done, ", ") .. ".")
  return #done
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

local function queueSmart()
  bagVersion = bagVersion + 1
  if smartQueued then return end
  smartQueued = true
  if ns.after then ns.after(1, refreshSmart) else refreshSmart() end
end

local smartEvents = CreateFrame("Frame")
for _, ev in ipairs({ "BAG_UPDATE_DELAYED", "PLAYER_REGEN_ENABLED", "PLAYER_LEVEL_UP", "PLAYER_ENTERING_WORLD" }) do
  pcall(smartEvents.RegisterEvent, smartEvents, ev)
end
if ns.perfWatch then ns.perfWatch(smartEvents, "Macros.lua") end
smartEvents:SetScript("OnEvent", queueSmart)
