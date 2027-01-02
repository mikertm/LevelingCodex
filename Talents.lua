-- Talents.lua: the talent path you follow. The Codex guide's own plan (Data.lua), a recommended path
-- for each spec (TalentPaths.lua) or a custom path of your own, checked against the game's tree
-- (TalentTreeData.lua). ns.talentAt (Guide.lua) reads ns.talentPlan(), so every talent display follows
-- the choice: This Level, the level-up banner and chat, the minimap tooltip, the talent-window trace.
--
-- Saved per character: LevelingCodexCharDB.talentPath (a key) and .customTalents (talent names, the
-- first one at level 10), plus named snapshots in .talentPresets. Forever may not load
-- SavedVariables back, so with no saved key the Codex
-- picks the spec path that the talents you already spent follow.

local _, ns = ...

ns.talentVersion = 0
local FIRST, LAST, MAX_POINTS = 10, 60, 51

local function bump() ns.talentVersion = ns.talentVersion + 1 end

local function classToken()
  local _, t = UnitClass("player")
  return t
end

function ns.talentTree()
  local t = classToken()
  return t and ns.talentTrees and ns.talentTrees[t] or nil
end

-- name -> talent and name -> position in the tree's list, built once per tree
local indexes = {}
local function index(tree)
  if not tree then return {}, {} end
  local x = indexes[tree]
  if not x then
    x = { byName = {}, pos = {}, byLower = {} }
    for i, t in ipairs(tree.talents) do
      x.byName[t.name], x.pos[t.name], x.byLower[string.lower(t.name)] = t, i, t
    end
    indexes[tree] = x
  end
  return x.byName, x.pos, x.byLower
end

----------------------------------------------------------------------------
-- The paths
----------------------------------------------------------------------------

local CUSTOM = { key = "custom", spec = "Custom", role = "Your own build",
  note = "Place every point yourself: click the tree in level order.", custom = true }

local pathsCache = {}
function ns.talentPaths()
  local D = ns.D
  if not D then return {} end
  if pathsCache.D == D and pathsCache.tree == ns.talentTree() then return pathsCache.list end
  local list, hasGuide = {}, false
  for _, p in ipairs((ns.TALENT_PATHS or {})[classToken()] or {}) do
    if p.key == "guide" then
      list[#list + 1] = { key = "guide", spec = p.spec or D.spec, role = p.role or "", note = p.note or "", plan = D.plan, guide = true }
      hasGuide = true
    elseif p.plan then
      list[#list + 1] = p
    end
  end
  if not hasGuide then table.insert(list, 1, { key = "guide", spec = D.spec, role = "", note = "", plan = D.plan, guide = true }) end
  if ns.talentTree() then list[#list + 1] = CUSTOM end
  pathsCache = { D = D, tree = ns.talentTree(), list = list }
  return list
end

local function pathByKey(key)
  if not key then return nil end
  for _, p in ipairs(ns.talentPaths()) do
    if p.key == key then return p end
  end
end

-- A plan's points as talent names in level order (index 1 = level 10).
local function pointsOf(plan)
  local points = {}
  for _, p in ipairs(plan or {}) do
    for l = p.from, p.to do points[l - FIRST + 1] = p.name end
  end
  local out = {}
  for i = 1, MAX_POINTS do
    if not points[i] then break end
    out[i] = points[i]
  end
  return out
end

----------------------------------------------------------------------------
-- The game's rules
----------------------------------------------------------------------------

-- Can the next point (after `points`, a list of names) go into `name`? ok, or false and why.
function ns.talentCanAdd(points, name)
  local tree = ns.talentTree()
  local byName = index(tree)
  local t = byName[name]
  if not t then return false, "Not a talent" end
  if #points >= MAX_POINTS then return false, "All " .. MAX_POINTS .. " points placed" end
  local ranks, inTab = {}, 0
  for _, n in ipairs(points) do
    ranks[n] = (ranks[n] or 0) + 1
    local o = byName[n]
    if o and o.tab == t.tab then inTab = inTab + 1 end
  end
  if (ranks[name] or 0) >= t.max then
    return false, t.max == 1 and "Already taken" or ("All " .. t.max .. " ranks taken")
  end
  if inTab < t.req then
    return false, "Needs " .. t.req .. " points in " .. tree.tabs[t.tab] .. " (has " .. inTab .. ")"
  end
  if #t.prereq > 0 then
    local need = {}
    for _, pn in ipairs(t.prereq) do
      local pt = byName[pn]
      local max = pt and pt.max or 1
      if (ranks[pn] or 0) >= max then return true end
      need[#need + 1] = pn .. " " .. max .. "/" .. max
    end
    return false, "Needs " .. table.concat(need, " or ")
  end
  return true
end

----------------------------------------------------------------------------
-- The custom path
----------------------------------------------------------------------------

local function saveCustom(points)
  LevelingCodexCharDB = LevelingCodexCharDB or {}
  LevelingCodexCharDB.customTalents = points
  bump()
end

-- Your custom path's points, checked: a save from before a game patch is cut at its first point
-- that no longer fits (and the cut list is saved).
function ns.customPoints()
  local saved = ns.charDB().customTalents
  if type(saved) ~= "table" or not ns.talentTree() then return {} end
  local out = {}
  for _, name in ipairs(saved) do
    if type(name) ~= "string" or not ns.talentCanAdd(out, name) then break end
    out[#out + 1] = name
  end
  if #out < #saved then
    for i = #saved, #out + 1, -1 do saved[i] = nil end
  end
  return out
end

function ns.customAdd(name)
  local points = ns.customPoints()
  local ok, why = ns.talentCanAdd(points, name)
  if not ok then return false, why end
  points[#points + 1] = name
  saveCustom(points)
  return true
end

function ns.customUndo()
  local points = ns.customPoints()
  if #points == 0 then return false, "Nothing to undo" end
  points[#points] = nil
  saveCustom(points)
  return true
end

function ns.customClear()
  saveCustom({})
  return true
end

-- Start the custom path from a path's points.
function ns.customFrom(key)
  local p = pathByKey(key)
  if not p or p.custom then return false, "No such path" end
  local points = {}
  for _, name in ipairs(pointsOf(p.plan)) do
    if not ns.talentCanAdd(points, name) then break end
    points[#points + 1] = name
  end
  saveCustom(points)
  return true
end

-- Start the custom path from the talents you have now, in an order the game allows (row by row).
function ns.customFromLive()
  local ranks = ns.traitRanks and ns.traitRanks()
  if not ranks then return false, "Your talents can't be read here" end
  local tree = ns.talentTree()
  if not tree then return false, "No talent tree for your class" end
  local have = {}
  for _, t in ipairs(tree.talents) do
    local r = ranks[string.lower(t.name)]
    if r and r > 0 then have[#have + 1] = { t = t, rank = math.min(r, t.max) } end
  end
  if #have == 0 then return false, "You haven't spent a talent point yet" end
  table.sort(have, function(a, b)
    if a.t.row ~= b.t.row then return a.t.row < b.t.row end
    if a.t.tab ~= b.t.tab then return a.t.tab < b.t.tab end
    return a.t.col < b.t.col
  end)
  local points = {}
  for _, h in ipairs(have) do
    for _ = 1, h.rank do
      if ns.talentCanAdd(points, h.t.name) then points[#points + 1] = h.t.name end
    end
  end
  saveCustom(points)
  return true
end

local function planFrom(points)
  local tree = ns.talentTree()
  local byName = index(tree)
  local plan, last = {}, nil
  for i, name in ipairs(points) do
    local level = FIRST + i - 1
    if last and last.name == name then
      last.to = level
    else
      local t = byName[name]
      last = { name = name, tree = tree.tabs[t.tab], icon = t.icon, max = t.max, from = level, to = level,
        why = t.tip or "", more = "" }
      plan[#plan + 1] = last
    end
  end
  return plan
end

----------------------------------------------------------------------------
-- Which path: saved, matched from the talents you spent, or the guide
----------------------------------------------------------------------------

local match = { version = -1 }

local function computeMatch()
  local ranks = ns.traitRanks and ns.traitRanks()
  if not ranks then return "guide", "default", true end -- can't read them (yet): look again later
  local spent = 0
  for _, r in pairs(ranks) do spent = spent + r end
  -- none spent yet; from 10 that may be the trees still loading at login, so look again
  if spent == 0 then return "guide", "default", (UnitLevel("player") or 0) >= 10 end
  local best, bestScore
  for _, p in ipairs(ns.talentPaths()) do
    if p.plan then
      local want = {}
      local points = pointsOf(p.plan)
      for i = 1, math.min(spent, #points) do want[points[i]] = (want[points[i]] or 0) + 1 end
      local overlap = 0
      for name, n in pairs(want) do overlap = overlap + math.min(n, ranks[string.lower(name)] or 0) end
      local score = overlap / spent
      if not bestScore or score > bestScore then best, bestScore = p.key, score end
    end
  end
  if bestScore and bestScore >= 0.6 then return best, "matched" end
  return "guide", "default"
end

-- The chosen path's key and how it was picked: "saved", "matched" (no saved choice: your spent talents
-- follow it) or "default" (the Codex guide).
function ns.talentPathKey()
  local saved = ns.charDB().talentPath
  if saved and pathByKey(saved) then return saved, "saved" end
  local now = GetTime and GetTime() or 0
  if match.version ~= ns.talentVersion or match.D ~= ns.D or (match.retry and now >= match.retry) then
    local key, how, retry = computeMatch()
    match = { version = ns.talentVersion, D = ns.D, key = key, how = how, retry = retry and now + 5 or nil }
  end
  return match.key, match.how
end

function ns.talentPath()
  return pathByKey((ns.talentPathKey()))
end

-- The window's title: "Fury Warrior" on the Fury path (the guide's spec on the guide path or a custom one).
function ns.headerTitle()
  if not ns.D then return ns.CLASS_NAME or "" end
  local path = ns.talentPath()
  local spec = (path and not path.guide and not path.custom and path.spec) or ns.D.spec
  return ns.plain(spec) .. " " .. (ns.CLASS_NAME or "")
end

function ns.setTalentPath(key, customPoints)
  if not pathByKey(key) then return false end
  local before = ns.pathMacros()
  if key == "custom" and customPoints then saveCustom(customPoints) end
  LevelingCodexCharDB = LevelingCodexCharDB or {}
  LevelingCodexCharDB.talentPath = key
  bump()
  -- the macros follow the path: switch the ones the Codex made to this path's versions
  local now, from = ns.pathMacros()
  if now ~= before and ns.D then
    local spec = from and from.spec or ns.D.spec
    local MB = ns.macroBars
    if MB and MB.auto() and not ns.db().noAutoMacros and ns.setupMacros then
      -- bars kept set up: the whole switch in one go, told in one line
      local _, updated = ns.setupMacros(true, true)
      MB.afterPathSwitch(spec, updated)
    else
      if not ns.db().noAutoMacros and ns.setupMacros then ns.setupMacros(true) end
      local retired = ns.retiredMacros and ns.retiredMacros() or {}
      ns.sayAs("talents", "your macros now follow the " .. spec .. " path. " .. ns.WHITE ..
        "Set up bars|r on the Macros tab makes any new ones and puts them on your buttons" ..
        (#retired > 0 and (", " .. ns.WHITE .. "/codex macros tidy|r deletes the " .. #retired ..
        " this path doesn't use.") or "."))
    end
  end
  if ns.questRefresh then ns.questRefresh() end -- Auto's dungeon role follows the path
  return true
end

function ns.talentPresets()
  local saved = ns.charDB().talentPresets
  return type(saved) == "table" and saved or {}
end

function ns.saveTalentPreset(text)
  local name = ns.plain(text):gsub("[^ -~]", " "):gsub("|", " "):match("^%s*(.-)%s*$")
  if name == "" then return false, "Enter a preset name." end
  if #name > 28 then return false, "Use 28 characters or fewer." end
  local points = ns.customPoints()
  if #points == 0 then return false, "Place at least one point first." end
  local presets = ns.talentPresets()
  for _, preset in ipairs(presets) do
    if preset.name:lower() == name:lower() then return false, "That preset name is already in use." end
  end
  presets[#presets + 1] = { name = name, points = points }
  ns.charDB().talentPresets = presets
  return true
end

function ns.loadTalentPreset(preset)
  local points = {}
  for _, name in ipairs(preset.points) do
    local ok, why = ns.talentCanAdd(points, name)
    if not ok then return false, "Level " .. (FIRST + #points) .. ": " .. why end
    points[#points + 1] = name
  end
  return ns.setTalentPath("custom", points)
end

function ns.deleteTalentPreset(preset)
  local presets = ns.talentPresets()
  for i, saved in ipairs(presets) do
    if saved == preset then table.remove(presets, i); return end
  end
end

----------------------------------------------------------------------------
-- Macros follow the path (PathMacros.lua; the guide's own set is Data.lua's)
----------------------------------------------------------------------------

-- The path whose macros you get: the one you follow, or for Custom the path whose plan shares the most
-- points with yours (the guide when none does, or on a tie).
function ns.macroPath()
  local p = ns.talentPath()
  if not (p and p.custom) then return p end
  local have = {}
  for _, n in ipairs(ns.customPoints()) do have[n] = (have[n] or 0) + 1 end
  local best, bestScore = pathByKey("guide"), 0
  for _, q in ipairs(ns.talentPaths()) do
    if q.plan and not q.custom then
      local want = {}
      for _, n in ipairs(pointsOf(q.plan)) do want[n] = (want[n] or 0) + 1 end
      local overlap = 0
      for n, c in pairs(want) do overlap = overlap + math.min(c, have[n] or 0) end
      if overlap > bestScore then best, bestScore = q, overlap end
    end
  end
  return best
end

-- The macro set you get (a path's own, else the guide's) and the path it belongs to.
-- A set with PathMacros.lua's COMMON_MACROS for your class added (the smart Potion and Eat & drink), made once
-- per set.
local withCommon = setmetatable({}, { __mode = "k" })
local function addCommon(set)
  if not set then return set end
  local cls = classToken()
  local cached = withCommon[set]
  if cached and cached.cls == cls then return cached.list end
  local list = {}
  for i, m in ipairs(set) do list[i] = m end
  for _, m in ipairs(ns.COMMON_MACROS or {}) do
    if not m.classes or m.classes[cls] then list[#list + 1] = m end
  end
  list = ns.localMacros(list) -- in the client's language (Names.lua)
  withCommon[set] = { cls = cls, list = list }
  return list
end
ns.withCommonMacros = addCommon

function ns.pathMacros()
  if not ns.D then return {} end
  local p = ns.macroPath()
  local sets = (ns.PATH_MACROS or {})[classToken()]
  local own = p and not p.guide and sets and sets[p.key]
  if own then return addCommon(own), p end
  return addCommon(ns.D.macros), pathByKey("guide")
end

-- Every macro set of your class, the guide's first: a macro the Codex made on any path is still its own.
function ns.classMacroSets()
  local out = {}
  if ns.D then out[1] = addCommon(ns.D.macros) end
  local sets = (ns.PATH_MACROS or {})[classToken()] or {}
  for _, p in ipairs(ns.talentPaths()) do
    if sets[p.key] then out[#out + 1] = addCommon(sets[p.key]) end
  end
  return out
end

-- Bodies the Codex shipped before under a macro name (PathMacros.lua's OLD_MACRO_BODIES).
function ns.oldMacroBodies(name)
  return ((ns.OLD_MACRO_BODIES or {})[classToken()] or {})[name]
end

local planCache = { version = -1 }
function ns.talentPlan()
  local key = ns.talentPathKey()
  local custom = ns.charDB().customTalents
  if planCache.version == ns.talentVersion and planCache.key == key and planCache.D == ns.D
    and planCache.custom == custom and planCache.n == (type(custom) == "table" and #custom or 0) then
    return planCache.plan
  end
  local p = pathByKey(key)
  local plan = (p and p.custom) and planFrom(ns.customPoints()) or (p and p.plan) or (ns.D and ns.D.plan) or {}
  custom = ns.charDB().customTalents
  planCache = { version = ns.talentVersion, key = key, D = ns.D, custom = custom,
    n = type(custom) == "table" and #custom or 0, plan = plan }
  return plan
end

-- A custom path with no point for this level yet (the displays say "plan it" instead of a talent).
function ns.talentUnplanned(level)
  local p = ns.talentPath()
  return (p and p.custom and level >= FIRST and level <= LAST and level - FIRST + 1 > #ns.customPoints()) and true or false
end

-- Points per tree (in the tree's order) a plan has by `level` (60 when nil).
function ns.talentSplit(plan, level)
  local tree = ns.talentTree()
  local out = { 0, 0, 0 }
  if not tree then return out end
  level = level or LAST
  for _, p in ipairs(plan or {}) do
    for i, tab in ipairs(tree.tabs) do
      if tab == p.tree then out[i] = out[i] + math.max(0, math.min(p.to, level) - p.from + 1) end
    end
  end
  return out
end

----------------------------------------------------------------------------
-- Share codes: LC1-<CLASS>-<tree check>-<runs of (talent, count)>
----------------------------------------------------------------------------

local B36 = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ"
local function b36(n, width)
  local s = ""
  for _ = 1, width do
    local d = n % 36
    s = B36:sub(d + 1, d + 1) .. s
    n = math.floor(n / 36)
  end
  return s
end
local function unb36(s)
  local n = 0
  for i = 1, #s do
    local d = B36:find(s:sub(i, i), 1, true)
    if not d then return nil end
    n = n * 36 + d - 1
  end
  return n
end

-- Four characters that change when the class's talents change, so an old code is refused, not misread.
local function treeCheck(tree)
  local h = 0
  for _, t in ipairs(tree.talents) do
    for i = 1, #t.name do h = (h * 31 + t.name:byte(i)) % 1679616 end
  end
  return b36(h, 4)
end

local function className(token)
  local names = type(LOCALIZED_CLASS_NAMES_MALE) == "table" and LOCALIZED_CLASS_NAMES_MALE
  return (names and names[token]) or (token:sub(1, 1) .. token:sub(2):lower())
end

function ns.talentCode()
  local tree = ns.talentTree()
  if not tree then return nil end
  local _, pos = index(tree)
  local points, runs, i = ns.customPoints(), {}, 1
  while i <= #points do
    local j = i
    while j < #points and points[j + 1] == points[i] and j - i + 1 < 35 do j = j + 1 end
    runs[#runs + 1] = b36(pos[points[i]], 2) .. b36(j - i + 1, 1)
    i = j + 1
  end
  return "LC1-" .. classToken() .. "-" .. treeCheck(tree) .. "-" .. table.concat(runs)
end

-- Read a pasted code into your custom path (and choose it). ok, or false and why (nothing changes).
function ns.readTalentCode(text)
  local tree = ns.talentTree()
  if not tree then return false, "No talent tree for your class" end
  local s = string.upper((string.gsub(tostring(text or ""), "%s", "")))
  local cls, check, runs = s:match("^LC1%-(%u+)%-(%w%w%w%w)%-(%w*)$")
  if not cls or #runs % 3 ~= 0 then return false, "Not a Talent Codex code" end
  if cls ~= classToken() then return false, "This code is for a " .. className(cls) end
  if check ~= treeCheck(tree) then return false, "This code was made for other talent trees" end
  local points = {}
  for k = 1, #runs, 3 do
    local idx, n = unb36(runs:sub(k, k + 1)), unb36(runs:sub(k + 2, k + 2))
    local t = idx and tree.talents[idx]
    if not t or not n or n < 1 then return false, "Not a Talent Codex code" end
    for _ = 1, n do
      local ok, why = ns.talentCanAdd(points, t.name)
      if not ok then return false, "Level " .. (FIRST + #points) .. ": " .. why end
      points[#points + 1] = t.name
    end
  end
  return ns.setTalentPath("custom", points)
end

----------------------------------------------------------------------------
-- The trainer list for your path
----------------------------------------------------------------------------

-- Spells in the trainer list that no trainer sells: a class quest gives them, a book that drops teaches
-- them, or (unsure) the records don't say which. They stay in the list with a note, but never count as
-- "to train". Sources: tools/audits/2026-12-23-talent-builds.md, third pass.
local SOURCES = {
  DRUID = {
    quest = {
      "Bear Form", "Maul (Rank 1)", "Growl", "Teleport: Moonglade", "Cure Poison", "Aquatic Form", "Cat Form",
      "Claw (Rank 1)", "Rip (Rank 1)", "Prowl (Rank 1)",
    },
    book = {
      "Gift of the Wild (Rank 1)", "Gift of the Wild (Rank 2)", "Starfire (Rank 7)", "Healing Touch (Rank 11)",
      "Rejuvenation (Rank 11)", "Ferocious Bite (Rank 6)",
    },
  },
  HUNTER = {
    quest = {
      "Tame Beast", "Beast Training",
    },
    book = {
      "Serpent Sting (Rank 9)", "Aspect of the Hawk (Rank 7)", "Tranquilizing Shot",
    },
  },
  MAGE = {
    quest = {
      "Conjure Water (Rank 7)",
    },
    book = {
      "Arcane Brilliance", "Frostbolt (Rank 11)", "Fireball (Rank 12)", "Arcane Missiles (Rank 8)",
      "Frost Ward (Rank 5)", "Conjure Food (Rank 7)",
    },
    unsure = {
      "Teleport: Dalaran",
    },
  },
  PALADIN = {
    quest = {
      "Redemption (Rank 1)",
    },
    book = {
      "Blessing of Wisdom (Rank 6)", "Blessing of Might (Rank 7)", "Holy Light (Rank 9)",
    },
  },
  PRIEST = {
    quest = {
      "Chastise (Rank 1)", "Dark Sacrifice (Rank 1)", "Desperate Prayer (Rank 1)", "Elune's Grace",
      "Feedback (Rank 1)", "Hex of Weakness (Rank 1)", "Shadowguard (Rank 1)", "Starshards (Rank 1)",
      "Touch of Weakness (Rank 1)",
    },
    book = {
      "Prayer of Fortitude (Rank 1)", "Prayer of Fortitude (Rank 2)", "Prayer of Shadow Protection",
      "Greater Heal (Rank 5)", "Renew (Rank 10)", "Prayer of Healing (Rank 5)",
    },
    unsure = {
      "Confounding Flash", "Contingency Plan (Rank 1)", "Divine Grace (Rank 1)",
    },
  },
  ROGUE = {
    book = {
      "Backstab (Rank 9)", "Feint (Rank 5)", "Eviscerate (Rank 9)", "Deadly Poison V",
    },
  },
  SHAMAN = {
    quest = {
      "Stoneskin Totem (Rank 1)", "Searing Totem (Rank 1)", "Healing Stream Totem (Rank 1)",
    },
    book = {
      "Healing Wave (Rank 10)", "Strength of Earth Totem (Rank 5)", "Grace of Air Totem (Rank 3)",
      "Flame Shock (Rank 6)",
    },
  },
  WARLOCK = {
    quest = {
      "Summon Imp", "Summon Voidwalker", "Summon Succubus", "Summon Felhunter", "Inferno", "Ritual of Doom",
    },
    book = {
      "Shadow Bolt (Rank 10)", "Immolate (Rank 8)", "Corruption (Rank 7)", "Shadow Ward (Rank 4)",
    },
  },
  WARRIOR = {
    quest = {
      "Defensive Stance", "Taunt", "Berserker Stance",
    },
    book = {
      "Heroic Strike (Rank 9)", "Battle Shout (Rank 7)", "Revenge (Rank 6)",
    },
  },
}

-- A Priest's race spells and a Mage's city teleports and portals: only yours are listed.
local RACE_SPELLS = {
  ["Desperate Prayer"] = "Dwarf", ["Chastise"] = "Dwarf",
  ["Divine Grace"] = "Human", ["Feedback"] = "Human",
  ["Confounding Flash"] = "Gnome", ["Contingency Plan"] = "Gnome",
  ["Starshards"] = "NightElf", ["Elune's Grace"] = "NightElf",
  ["Hex of Weakness"] = "Troll", ["Shadowguard"] = "Troll",
  ["Touch of Weakness"] = "Scourge", ["Dark Sacrifice"] = "Scourge",
}
local CITIES = { Stormwind = "Alliance", Ironforge = "Alliance", Darnassus = "Alliance",
  Orgrimmar = "Horde", Undercity = "Horde", ["Thunder Bluff"] = "Horde" }

local sourceOf, sourceClass
-- Where a trainer line really comes from: "quest", "book" or "unsure", or nil for a trainer's spell.
function ns.spellSource(line)
  local _, class = UnitClass("player")
  if sourceClass ~= class or not sourceOf then
    sourceClass, sourceOf = class, {}
    for kind, spells in pairs(SOURCES[class] or {}) do
      for _, s in ipairs(spells) do sourceOf[s] = kind end
    end
  end
  return sourceOf[line]
end

-- A visit's spells by where they come from: the trainer's, a class quest's, a book's. The ones the
-- records aren't sure about count with the trainer's.
function ns.trainSplit(visit)
  local out = { trainer = {}, quest = {}, book = {} }
  for _, s in ipairs(visit and visit.spells or {}) do
    local list = out[ns.spellSource(s) or "trainer"] or out.trainer
    list[#list + 1] = s
  end
  return out
end

-- false for another race's Priest spell or the other faction's city.
local function yours(base, race, faction)
  local only = RACE_SPELLS[base]
  if only then return race == nil or race == only end
  local city = base:match("^Teleport: (.+)$") or base:match("^Portal: (.+)$")
  local side = city and CITIES[city]
  return not side or not (faction == "Alliance" or faction == "Horde") or side == faction
end

-- Data.lua's trainer visits with talent spells your path never takes removed, and the ranks of talent
-- spells it takes added or moved to when the path has the talent (the later of the rank's level and
-- the level you take the talent), and other races' or the other faction's spells left out. spells,
-- notes and icons stay parallel. Read-only: the list is kept until your path changes.
local trainCache = {}
function ns.trainVisits()
  local D = ns.D
  if not D then return {} end
  local tree = ns.talentTree()
  local plan = tree and ns.talentPath() and ns.talentPlan() or nil
  local _, race = UnitRace("player")
  local faction = UnitFactionGroup("player")
  if trainCache.list and trainCache.plan == plan and trainCache.D == D and trainCache.race == race
      and trainCache.faction == faction then
    return trainCache.list
  end
  -- without the talent tree or a path every talent spell stays where Data.lua has it
  local byName = plan and index(tree) or {}
  local first, order = {}, {}
  for _, e in ipairs(plan or {}) do
    if not first[e.name] then order[#order + 1] = e.name end
    first[e.name] = math.min(first[e.name] or e.from, e.from)
  end
  local byLevel, levels, present = {}, {}, {}
  local function add(level, spell, note, icon)
    local v = byLevel[level]
    if not v then
      v = { level = level, spells = {}, notes = {}, icons = {} }
      byLevel[level] = v
      levels[#levels + 1] = level
    end
    v.spells[#v.spells + 1], v.notes[#v.notes + 1], v.icons[#v.icons + 1] = spell, note or "", icon or "inv_misc_questionmark"
    present[spell] = true
  end
  for _, visit in ipairs(D.train) do
    for k, spell in ipairs(visit.spells) do
      local base, rank = spell:match("^(.-)%s*%(Rank (%d+)%)%s*$")
      base, rank = base or spell, tonumber(rank)
      local t, level = byName[base], visit.level
      if t then
        local at = first[base]
        if at then
          local want = at
          for _, r in ipairs(t.spell) do
            if rank and r[1] == rank then want = math.max(r[2], at) end
          end
          add(math.max(level, want), spell, visit.notes and visit.notes[k], visit.icons and visit.icons[k])
        end
      elseif yours(base, race, faction) then
        add(level, spell, visit.notes and visit.notes[k], visit.icons and visit.icons[k])
      end
    end
  end
  for _, name in ipairs(order) do
    local t = byName[name]
    if t and #t.spell > 0 then
      local at = first[name]
      local r1 = name .. " (Rank 1)"
      if not present[r1] and not present[name] then add(at, r1, "From your talent point.", t.icon) end
      for _, r in ipairs(t.spell) do
        local s = name .. " (Rank " .. r[1] .. ")"
        if not present[s] then add(math.max(r[2], at), s, "New rank of your " .. name .. " talent.", t.icon) end
      end
    end
  end
  table.sort(levels)
  local list = {}
  for _, l in ipairs(levels) do list[#list + 1] = byLevel[l] end
  trainCache = { plan = plan, D = D, race = race, faction = faction, list = list }
  return list
end

----------------------------------------------------------------------------
-- Talent changes in the game: match the path again (only matters without a saved choice)
----------------------------------------------------------------------------

local watcher = CreateFrame("Frame")
for _, ev in ipairs({ "TRAIT_CONFIG_UPDATED", "CHARACTER_POINTS_CHANGED", "PLAYER_TALENT_UPDATE" }) do
  pcall(watcher.RegisterEvent, watcher, ev)
end

-- A saved path your spent talents don't follow (Michael, 2026-12-04: a Protection warrior on a saved Arms-like
-- custom path got Mortal Strike in Fight and on the trainer). Returns the path your talents follow, the path
-- your macros follow now and the share of your points that path holds; nil while they agree, without a saved
-- choice, or under 5 points spent.
function ns.talentPathMismatch()
  local key, how = ns.talentPathKey()
  if how ~= "saved" or not ns.D then return nil end
  local ranks = ns.traitRanks and ns.traitRanks()
  if not ranks then return nil end
  local spent = 0
  for _, r in pairs(ranks) do spent = spent + r end
  if spent < 5 then return nil end
  local function score(plan)
    local want, points = {}, pointsOf(plan)
    for i = 1, math.min(spent, #points) do want[points[i]] = (want[points[i]] or 0) + 1 end
    local overlap = 0
    for name, n in pairs(want) do overlap = overlap + math.min(n, ranks[string.lower(name)] or 0) end
    return overlap / spent
  end
  local best, bestScore
  for _, p in ipairs(ns.talentPaths()) do
    if p.plan and not p.custom then
      local sc = score(p.plan)
      if not bestScore or sc > bestScore then best, bestScore = p, sc end
    end
  end
  local mine = ns.macroPath()
  if not (best and mine) or best.key == mine.key or bestScore < 0.6 then return nil end
  local p = pathByKey(key)
  local mineScore = (p and p.custom) and score(ns.talentPlan()) or (mine.plan and score(mine.plan)) or 0
  if mineScore >= 0.4 then return nil end
  return best, mine, mineScore
end

local told = {}
local function checkMismatch()
  local best, mine = ns.talentPathMismatch()
  if not best or told[best.key .. ">" .. mine.key] then return end
  told[best.key .. ">" .. mine.key] = true
  local p = ns.talentPath()
  local set = (p and p.custom) and ("Custom (" .. (mine.spec or "?") .. " macros)") or (mine.spec or "?")
  ns.sayAs("talents", "your talents follow the " .. (best.spec or "?") .. " path, but the Codex is set to " .. set ..
    ", so your macros and trainer list follow that. Click the card or pick a path in " .. ns.WHITE .. "/codex talents|r.")
  if ns.showCard then
    ns.showCard("YOUR TALENTS FOLLOW " .. string.upper(best.spec or "?"), "The Codex is set to " .. set,
      { { "Interface\\Icons\\INV_Misc_Book_11", "Macros and trainer", "follow " .. (mine.spec or "?") .. " now" } },
      function() ns.setTalentPath(best.key) end, { tab = "talents" },
      "Click to switch to the " .. (best.spec or "?") .. " path  -  right-click to dismiss")
  end
end
ns.checkTalentMismatch = checkMismatch

local pendingCheck
local function laterCheck(delay)
  if pendingCheck or not ns.after then return end
  pendingCheck = true
  ns.after(delay, function() pendingCheck = nil; checkMismatch() end)
end
pcall(watcher.RegisterEvent, watcher, "PLAYER_ENTERING_WORLD")
if ns.perfWatch then ns.perfWatch(watcher, "Talents.lua") end
watcher:SetScript("OnEvent", function(_, ev)
  if ev == "PLAYER_ENTERING_WORLD" then laterCheck(15) return end
  bump()
  laterCheck(3)
end)

-- For /codex debug.
function ns.talentPathDebugLines()
  local key, how = ns.talentPathKey()
  return { "talent path: " .. tostring(key) .. " (" .. tostring(how) .. "), custom points: " .. #ns.customPoints() }
end
