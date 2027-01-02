-- Quest state comes from the game. Only manual acknowledgements need SavedVariables.
local _, ns = ...
local Q = ns.quests
local try = Q.try

local log, turnedIn, liveDone, removed = {}, {}, {}, {}
local rawLog = log -- the log as the game lists it; `log` is the route's view (Q.SAME_QUESTS)
local knownFlights, flightHubs, flightLinks = {}, {}, {}
local oldFlights = {} -- flight paths an older Codex saved (see moveOldFlights)
local visited, selected, review = {}, nil, nil
local sideSection, prepDetour, pendingNext -- pendingNext: a pack guide's next guide, waiting for its level
local sideFrom, sideResumeAt, sidePrepare
local history, sideHistory, sideSkips = {}, {}, {}
local route, race, class
local sections, sectionsById, steps, missed, ready = {}, {}, {}, {}, {}
local startItems = {}
local collectItems = {} -- item -> last count, for collect and buy steps
local routeItems = {} -- every item a route step names (Q.routeItems: the vendor keeps them)
local runOwn = {} -- run -> quests a route step ties to it (forDungeon): the ones that need the dungeon
local eliteQuests, elitePrior = {}, {} -- quest -> its elite's name (leveling steps); quest -> the earlier quest with that elite
local bossResults, bossRows = {}, {} -- results by row key, ordered boss rows by section
local inInstance, lastInstance, dungeonOptOut
local questNames = {}
local greyRows = {} -- outleveled pickups this pass
local chainBefore, chainAfter, runQuests, questRun = {}, {}, {}, {}
local index, level, resumeAt
local inWorld = true
local lastZone, checkLocalOnLog
local RADIUS = 35
local READY_HERE = 25 -- a ready hand-in this close to you is done before the current step
-- How near a Fly step's flight master counts as being in its town already: the farthest inn the
-- route binds at from its town's flight master is Ironforge's (about 300 yd).
local FLY_TOWN = 350
-- Capital cities: the whole map is the town. A Fly or Hearth step there is passed anywhere in the
-- city, however you came (a mage's teleport or portal lands far from the flight master and the inn).
local CITY = { [1453] = true, [1454] = true, [1455] = true, [1456] = true, [1457] = true, [1458] = true }
local ARRIVAL = { ["goto"] = true, fly = true, hearth = true }
local PHASE = { prepare = 1, inside = 2, after = 3 }

local clientPosition = Q.position
function Q.position()
  if inWorld then return clientPosition() end
end

-- Your corpse while you are a ghost: { map, x, y } on your current map, {} when the client
-- doesn't say where it is (or it's on another map), nil while alive.
-- `inside` = you fell under a roof (nil: not seen), for the walking map's storey.
do local fellInside
local function corpseOn(map)
  local pos = map and try(C_DeathInfo and C_DeathInfo.GetCorpseMapPosition, map)
  local x, y = type(pos) == "table" and pos.x, type(pos) == "table" and pos.y
  if type(pos) == "table" and type(pos.GetXY) == "function" then x, y = try(pos.GetXY, pos) end
  if type(x) == "number" and type(y) == "number" and (x > 0 or y > 0) then
    return { map = map, x = x * 100, y = y * 100, inside = fellInside }
  end
end
function Q.corpse()
  local ghost = try(UnitIsGhost, "player")
  if ghost ~= true and ghost ~= 1 then
    local dead = try(UnitIsDead, "player")
    if dead == true or dead == 1 then
      local roof = try(IsIndoors)
      fellInside = roof == true or roof == 1
    elseif fellInside ~= nil then
      fellInside = nil
    end
    return
  end
  local map = Q.position()
  local corpse = corpseOn(map)
  -- the graveyard can lie over the zone's border: the continent's map still knows the spot
  if not corpse and map then
    local here = ns.questWorld and ns.questWorld[map]
    for id, w in pairs(here and ns.questWorld or {}) do
      if w[6] and w[1] == here[1] and not corpse then corpse = corpseOn(id) end
    end
  end
  return corpse or {}
end
end

local clientVector = Q.vector
function Q.vector(step, map, x, y)
  return clientVector(step, map, x, y, route and route.extents and route.extents[map])
end

-- One quest the game gives under several IDs, one per giver: "A Call to Arms: The Plaguelands!" is
-- Crier Goodman's in Stormwind (5066), Courier Hammerfall's in Ironforge (5090) and Herald
-- Moonstalker's in Darnassus (5091); the Horde's come from Orgrimmar, Undercity and Thunder Bluff.
-- You can hold only one, and every version leads to the same follow-up. To the route any of them
-- counts as each: holding or handing in one finishes the others' pickups and their hand-in takes
-- the one you hold. (2026-12-18: Michael took Stormwind's call and was sent to Ironforge for it.)
Q.SAME_QUESTS = {
  { 5066, 5090, 5091 },
  { 5093, 5094, 5095 },
  { 5249, 5250 }, -- Wynd Nightchaser in Winterspring: Ivy Leafrunner's To Winterspring! (Felwood), Daryn's Starfall
  { 5142, 5601 }, -- to Pamela in Darrowshire: Marlene's Little Pamela, Jessica's Sister Pamela
  { 1015, 1019, 1047 }, { 1000, 1004, 1018 }, -- The New Frontier
  { 3763, 3789, 3790 }, { 936, 3762, 3784 }, -- Assisting Arch Druid Staghelm / Runetotem
  { 235, 742, 6382 }, { 6541, 6542 }, -- The Ashenvale Hunt, Report to Kadrak
  { 5923, 5924, 5925 }, { 5926, 5927, 5928 }, -- druid: Heeding the Call
  { 2998, 3681 }, { 2997, 2999, 3000 }, -- paladin: Tome of Divinity
  { 1522, 1523, 2983, 2984 }, { 1528, 1529, 2985, 2986 }, { 1531, 1532 }, -- shaman: Call of Fire, Water, Air
  { 2996, 3001 }, { 3631, 4487, 4488, 4489 }, { 4965, 4967, 4968, 4969 }, -- warlock: Strahad, Felsteed, Orb of Orahil
  -- priest: Returning Home, Desperate Prayer, A Lack of Fear, Shadowguard, Devouring Plague, Hex of
  -- Weakness, Touch of Weakness, Elune's Grace, Arcane Feedback
  { 5628, 5629, 5630, 5631, 5632, 5633 }, { 5634, 5635, 5636, 5637, 5638, 5639 }, { 5641, 5645, 5647 },
  { 5642, 5643, 5680 }, { 5644, 5646, 5679 }, { 5652, 5654, 5655, 5656, 5657 },
  { 5658, 5660, 5661, 5662, 5663 }, { 5672, 5673, 5674, 5675 }, { 5676, 5677 },
  { 5237, 5238 }, -- Mission Accomplished!: one per faction (Forever: 5237 Alliance, 5238 Horde)
}
local sameGroup
local function sameQuestGroups()
  if not sameGroup then
    sameGroup = {}
    for _, group in ipairs(Q.SAME_QUESTS) do
      for _, id in ipairs(group) do sameGroup[id] = group end
    end
  end
  return sameGroup
end

-- The route's view of the log: a version you hold also stands under the other IDs of its group
-- (`alias` = the ID it stands in for, `realID` = the one the game knows). The same table when none.
local function sameQuestView(raw)
  local view
  for _, group in ipairs(Q.SAME_QUESTS) do
    local held
    for _, id in ipairs(group) do
      if raw[id] then held = id; break end
    end
    if held then
      for _, id in ipairs(group) do
        if not raw[id] then
          if not view then
            view = {}
            for k, v in pairs(raw) do view[k] = v end
          end
          local entry = {}
          for k, v in pairs(raw[held]) do entry[k] = v end
          entry.alias, entry.realID = id, held
          view[id] = entry
        end
      end
    end
  end
  return view or raw
end

-- Turned in one version = turned in all of them.
local function sameQuestDone()
  for _, group in ipairs(Q.SAME_QUESTS) do
    local done
    for _, id in ipairs(group) do
      if turnedIn[id] then done = true; break end
    end
    if done then
      for _, id in ipairs(group) do turnedIn[id] = true end
    end
  end
end

-- The ID the game knows for a quest the route names (the version you hold).
function Q.realQuest(id)
  local entry = log[id]
  return entry and entry.realID or id
end

Q.FLAG_AGAIN = 600
local freshFlags
local EMPTY_LOG = {}
local function readCompleted()
  turnedIn = {}
  if #steps == 0 then return end
  local completed = {}
  local ids = try(C_QuestLog and C_QuestLog.GetAllCompletedQuestIDs)
  Q.completedN = type(ids) == "table" and #ids or nil
  if type(ids) == "table" then
    for key, value in pairs(ids) do
      local id = (value == true or (value == 1 and type(key) == "number" and key > 1)) and tonumber(key)
        or (type(value) == "number" and value)
      if id then completed[id] = true end
    end
  end
  local legacy = {}
  local value = try(GetQuestsCompleted, legacy)
  if type(value) == "table" then legacy = value end
  -- Each quest's own flag is asked only while the client's list can't answer: a quest it doesn't list
  -- reads "not done" until the list changes length (a turn-in, or the list filling in after login).
  -- Asking two flag APIs for every unfinished route quest at every accept and turn-in was a tenth of it.
  -- A "no" is kept until the game could have changed it: a quest is only ever turned in by you, and
  -- QUEST_TURNED_IN marks it (liveDone), which every check reads first; the list counts it too.
  -- The noes are asked again after entering the world, a completed-quest query, the list appearing
  -- or shrinking, and at most every Q.FLAG_AGAIN seconds. (2026-12-10: forgetting them at every
  -- turn-in, or at every update when Forever gives no list, asked ~3,300 flags in one go: a 15 ms
  -- frame every few kills while questing.)
  local listed = Q.completedN and Q.completedN > 0
  local nowT = tonumber(GetTime and GetTime()) or 0
  -- which quests the log holds: an accept, a turn-in or an abandon changes it (a kill never does)
  local held, sum, sq = 0, 0, 0
  for id in pairs(log or EMPTY_LOG) do held = held + 1; sum = sum + id; sq = (sq + id * id) % 1000003 end
  local members = held .. ":" .. sum .. ":" .. sq
  if members ~= Q.flagMembers then freshFlags = true; Q.flagMembers = members end
  if not Q.flagNo or (listed and true or false) ~= Q.flagListed or (listed and Q.completedN < (Q.flagNoFor or 0))
      or freshFlags or nowT - (Q.flagAt or 0) > Q.FLAG_AGAIN then
    Q.flagNo, Q.flagAt, Q.flagListed = {}, nowT, listed and true or false
  end
  Q.flagNoFor = listed and Q.completedN or nil
  freshFlags = nil
  local flagNo = Q.flagNo
  local modernFlag = type(C_QuestLog) == "table" and type(C_QuestLog.IsQuestFlaggedCompleted) == "function" and C_QuestLog.IsQuestFlaggedCompleted or nil
  local legacyFlag = type(IsQuestFlaggedCompleted) == "function" and IsQuestFlaggedCompleted or nil
  local function check(id)
    if not id or turnedIn[id] ~= nil then return end
    if liveDone[id] or completed[id] or legacy[id] then turnedIn[id], liveDone[id] = true, true; return end
    if flagNo[id] then turnedIn[id] = false; return end
    Q.flagReads = (Q.flagReads or 0) + 1
    -- the game's call straight under pcall (Q.try -> ns.try -> pcall cost three calls a quest)
    local done
    if modernFlag then
      local ok, v = pcall(modernFlag, id)
      if ok then done = v end
    end
    if done == nil and legacyFlag then
      local ok, v = pcall(legacyFlag, id)
      if ok then done = v end
    end
    turnedIn[id] = done == true or done == 1
    if turnedIn[id] then liveDone[id] = true else flagNo[id] = true end
  end
  -- every quest the route names, once (built with the route: 6,000 rows name far fewer quests)
  if Q.namedFor ~= steps or Q.namedCount ~= #steps then
    local seen, list = {}, {}
    local function add(id) if id and not seen[id] then seen[id] = true; list[#list + 1] = id end end
    for _, row in ipairs(steps) do
      local s = row.step
      add(s.quest); add(s.breadcrumb); add(s.ifDone); add(s.unlessDone)
      for _, id in ipairs(s.chain or {}) do add(id) end
    end
    for _, group in ipairs(Q.SAME_QUESTS) do
      local named
      for _, id in ipairs(group) do if seen[id] then named = true end end
      if named then for _, id in ipairs(group) do add(id) end end
    end
    Q.namedQuests, Q.namedFor, Q.namedCount = list, steps, #steps
  end
  for _, id in ipairs(Q.namedQuests) do check(id) end
  sameQuestDone()
end

local EMPTY = {} -- `ipairs(list or EMPTY)` in the route's loops: `or {}` made a table per row

local function matches(rule, token)
  if type(rule) == "table" then
    for _, v in ipairs(rule) do if v == token then return true end end
    return false
  end
  return not rule or rule == token
end

local function sideHidden(section)
  return section.side and not section.category and ns.db().noClassQuests
end

-- Dungeon plans (you choose your dungeons): a route step tagged
-- `dungeon = "<detour id>"` shows only while that run is planned. `db.questDungeons`
-- plans every run; a per-dungeon choice overrides it. Without SavedVariables nothing is planned.
local function planTable()
  local db = ns.db()
  if type(db.questDungeonPlan) ~= "table" then db.questDungeonPlan = {} end
  return db.questDungeonPlan
end

function Q.planned(id)
  local choice = planTable()[id]
  if choice ~= nil then return choice == true end
  return ns.db().questDungeons == true
end

function Q.setPlanned(id, on)
  planTable()[id] = on and true or false
end

-- You chose for this run (planned or skipped it), or Plan every dungeon run is on.
function Q.planDecided(id)
  return planTable()[id] ~= nil or ns.db().questDungeons == true
end

-- Elite quests: a leveling quest whose objective needs an elite (`elite` = its name, on every step
-- of the quest). Before its pickup the route asks whether to take it ("elite" row); skipping it
-- passes the quest and every quest that needs it. Settings > Elite quests: Ask (default), Always
-- take or Always skip (`db.questEliteMode`). Choices are kept per character (`charDB.questElite`);
-- without SavedVariables the guide asks again.
local function eliteTable()
  local db = ns.charDB()
  if type(db.questElite) ~= "table" then db.questElite = {} end
  return db.questElite
end

function Q.eliteMode()
  local mode = ns.db().questEliteMode
  return (mode == "take" or mode == "skip") and mode or "ask"
end

-- The Elite quests choice as a row of segments (Settings and the setup card).
Q.ELITE_LABELS = { "Ask", "Always take", "Always skip" }
Q.ELITE_TIPS = { "At each elite quest's pickup the step window asks: Take it or Skip.",
  "Take every elite quest without asking (bring a group).",
  "Skip every elite quest and the quests that need it, without asking." }
function Q.eliteModeIndex()
  local mode = Q.eliteMode()
  return mode == "take" and 2 or mode == "skip" and 3 or 1
end
function Q.setEliteMode(i)
  ns.db().questEliteMode = i == 2 and "take" or i == 3 and "skip" or nil
end

-- true = take it, false = skip it, nil = not chosen yet (the route asks). A follow-up that needs the
-- same elite again follows the choice made for the quest before it.
function Q.eliteChoice(id)
  local mode = Q.eliteMode()
  if mode == "take" then return true elseif mode == "skip" then return false end
  local choices, seen = eliteTable(), {}
  while id and not seen[id] do
    seen[id] = true
    if choices[id] ~= nil then return choices[id] == true end
    id = elitePrior[id]
  end
end

function Q.setElite(id, take)
  if id then eliteTable()[id] = take and true or false end
end

function Q.clearElite(id)
  if id then eliteTable()[id] = nil end
end

function Q.eliteName(id) return eliteQuests[id] end
function Q.questName(id) return questNames[id] end

-- Optional steps: dungeon pickups follow the plan, the rest (profession intros, errands) a setting.
-- `logOnly` steps (work on a quest picked up elsewhere) show only while it is in the log.
-- An optional objective or turn-in needs the quest: one you don't have (a carried breadcrumb
-- such as Unrequited Love, or a pickup you skipped) never shows, whatever the setting.
local function included(step)
  if step.logOnly then return step.quest ~= nil and log[step.quest] ~= nil end
  if not step.optional or (step.quest and log[step.quest]) then return true end
  if step.quest and (step.type == "turnin" or step.type == "complete") and not turnedIn[step.quest] then
    return false
  end
  if step.dungeon then return Q.planned(step.dungeon) end
  return ns.db().questOptional == true
end

local LEAD_IN = { ["goto"] = true, fly = true, getfp = true, boat = true }
local strandedTravel -- below Q.reason

-- Keep the dungeon's quest walkthrough in order. Auto-opening the dungeon can start at its
-- first encounter, where inside quest objectives also appear as "On the way" goals.
local function addBossRows(section, first)
  local lastInside, firstAfter
  for i = first, #steps do
    local s = steps[i].step
    if s.phase == "inside" then lastInside = i end
    if s.phase == "after" and not firstAfter then firstAfter = i end
    if s.phase == "inside" and s.type == "complete" then steps[i].sticky = true end
  end
  local at = lastInside and lastInside + 1 or firstAfter or #steps + 1
  local pos = steps[at - 1] and steps[at - 1].section == section and steps[at - 1].pos or 0
  local rows = {}
  bossRows[section] = rows
  for n, boss in ipairs(section.bosses) do
    -- Older dungeon guides put the rare/optional qualifier in the name.
    local qualifier = boss.name:match(" %((%a+)[^()]*%)$")
    local optional = boss.optional or (qualifier == "rare" or qualifier == "optional") and qualifier
    local row = { section = section, pos = pos, key = section.id .. ":boss:" .. n,
      step = { type = "boss", name = boss.name, text = boss.tip, npc = boss.npc, encounter = boss.encounter,
        finishName = boss.finishName, targets = boss.targets, skipBossTip = boss.skip,
        abilities = boss.abilities, roles = boss.roles, where = boss.where, optionalBoss = optional, phase = "inside" } }
    rows[n] = row
    table.insert(steps, at + n - 1, row)
  end
end

Q.repeatable = {}
-- The quest database's vendor goods for a quest (QuestShopData.lua) include one of the errand's items.
local function shopWants(quest, s)
  local list = type(ns.questShop) == "table" and ns.questShop[quest]
  if not list then return false end
  local want = {}
  for _, pair in ipairs(list) do want[pair[1]] = true end
  if s.item and want[s.item] then return true end
  for _, pair in ipairs(type(s.items) == "table" and s.items or {}) do
    if type(pair) == "table" and want[pair[1]] then return true end
  end
  return false
end

local function buildRoute()
  local faction = try(UnitFactionGroup, "player")
  local _, raceToken = try(UnitRace, "player")
  local _, classToken = UnitClass("player")
  race, class = (raceToken or ""):upper(), classToken
  route = LevelingCodexQuests and LevelingCodexQuests[(faction or ""):upper()]
  Q.evorootStep = nil
  sections, sectionsById, steps, startItems, flightHubs, collectItems = {}, {}, {}, {}, {}, {}
  bossRows = {}
  routeItems = {}
  Q.errandsFor = {} -- quest -> the buy/collect steps that gather its hand-in items
  questNames, chainBefore, chainAfter, runQuests, questRun = {}, {}, {}, {}, {}
  eliteQuests, elitePrior = {}, {}
  if not route then return end
  local available = {}
  for _, section in ipairs(route.sections) do
    available[#available + 1] = section
    if section.id == "mount-hyjal" then
      local detour = {}
      for key, value in pairs(section) do detour[key] = value end
      detour.id, detour.side, detour.category = "prep-mount-hyjal", true, "special"
      detour.prepAlias = true
      available[#available + 1] = detour
    end
  end
  for _, section in ipairs(ns.guidePacks.sections(faction)) do available[#available + 1] = section end
  for _, section in ipairs(available) do
    -- start: nil = shared, a race token or a list; class: side sections for one class
    if matches(section.start, race) and matches(section.class, class) then
      sections[#sections + 1] = section
      sectionsById[section.id] = section
      local occurrences, arrived = {}, false
      local first = #steps + 1
      for n, step in ipairs(section.steps) do
        if matches(step.class, class) and matches(step.race, race) then
          if step.quest and step.name and (not section.pack or not questNames[step.quest]) then
            questNames[step.quest] = step.name
          end
          if step.quest and type(step.elite) == "string" and not section.side then eliteQuests[step.quest] = step.elite end
          if step.quest and step.repeatable then Q.repeatable[step.quest] = true end
          if step.quest then
            -- A story chain: links where a quest has exactly one prerequisite and one follow-up.
            local pre = step.chain and #step.chain == 1 and step.chain[1]
            if pre and pre ~= step.quest and chainBefore[step.quest] == nil then
              chainBefore[step.quest] = pre
              local after = chainAfter[pre]
              if after == nil then chainAfter[pre] = step.quest
              elseif after ~= step.quest then chainAfter[pre] = false end
            end
            local run = step.dungeon or (section.category == "dungeon" and section.id)
            if run then
              runQuests[run] = runQuests[run] or {}
              runQuests[run][step.quest] = true
              questRun[step.quest] = questRun[step.quest] or run
            end
          end
          if step.startItem then startItems[step.startItem] = false; routeItems[step.startItem] = true end
          if step.item then routeItems[step.item] = true end
          for _, pair in ipairs(type(step.items) == "table" and step.items or {}) do
            if type(pair) == "table" and pair[1] then routeItems[pair[1]] = true end
          end
          -- ifItems ({ { itemID, count } }) gates an accept on your bags: count them like collect items.
          for _, pair in ipairs(type(step.ifItems) == "table" and step.ifItems or {}) do
            if type(pair) == "table" and pair[1] then collectItems[pair[1]] = -1 end
          end
          if step.type == "collect" or step.type == "buy" then
            if step.item == 11242 then
              Q.evorootStep = step
              collectItems[11243] = -1 -- Videre Elixir
            end
            if step.item then collectItems[step.item] = -1 end
            for _, pair in ipairs(type(step.items) == "table" and step.items or {}) do
              if type(pair) == "table" and pair[1] then collectItems[pair[1]] = -1 end
            end
          end
          if step.type == "getfp" and step.map then flightHubs[step.map] = step end
          local action = step.type .. ":" .. (step.quest or n)
          occurrences[action] = (occurrences[action] or 0) + 1
          arrived = arrived or step.map == section.zone
          -- Travel before the section's first step in its own zone: the way there.
          local leadIn = not arrived and not step.quest and LEAD_IN[step.type]
          steps[#steps + 1] = { section = section, step = step, leadIn = leadIn, pos = n,
            key = section.id .. ":" .. action .. ":" .. occurrences[action] }
        end
      end
      -- A shopping or gathering errand for a quest you hold: the hand-in right after it names the
      -- quest (`forQuest`), so a later step of the chapter done earlier never passes it while that
      -- quest still waits for the items (Holy Candles for Keeping the Light On, 2026-12-06).
      for i = first, #steps do
        local s = steps[i].step
        if (s.type == "buy" or s.type == "collect") and not s.quest and s.forQuest then
          -- named in the data: the goods Goes Down Smooth needs, bought before its crawler hunt
          steps[i].forQuest = s.forQuest
          local list = Q.errandsFor[s.forQuest] or {}
          list[#list + 1] = s
          Q.errandsFor[s.forQuest] = list
        elseif (s.type == "buy" or s.type == "collect") and not s.quest and not s.ifOnQuest then
          for j = i + 1, math.min(i + 3, #steps) do
            local t = steps[j].step
            if t.type == "buy" or t.type == "collect" then break end
            -- only when the quest database says that quest takes the item: a hand-in of another quest
            -- right after an "if it's cheap" buy must not hold the buy (2026-12-06 audit)
            if t.type == "turnin" and t.quest and shopWants(t.quest, s) then
              steps[i].forQuest = t.quest
              local list = Q.errandsFor[t.quest] or {}
              list[#list + 1] = s
              Q.errandsFor[t.quest] = list
              break
            end
          end
        end
      end
      if section.category == "dungeon" and type(section.bosses) == "table" and #section.bosses > 0 then
        addBossRows(section, first)
      end
    end
  end
  -- Dungeon ahead: before the route's first step for a run (a step tagged for it, or the pickup
  -- of a quest a tagged step finishes inside), a step asks whether to plan the run (Q.planText).
  -- Lead-in chains the run's checklist also lists (the Defias Brotherhood) don't count.
  runOwn = {}
  for _, row in ipairs(steps) do
    local s = row.step
    if s.dungeon and s.quest and not row.section.side then
      runOwn[s.dungeon] = runOwn[s.dungeon] or {}
      runOwn[s.dungeon][s.quest] = true
    end
  end
  -- A follow-up that needs the same elite again (its prerequisite carries the same name) follows the
  -- choice made for that prerequisite.
  for _, row in ipairs(steps) do
    local s = row.step
    local name = s.quest and eliteQuests[s.quest]
    if name and s.type == "accept" and not elitePrior[s.quest] then
      for _, pre in ipairs(s.chain or {}) do
        if eliteQuests[pre] == name then elitePrior[s.quest] = pre end
      end
    end
  end
  local asked, withChoices = {}, {}
  local eliteAsked = {}
  for _, row in ipairs(steps) do
    local s = row.step
    -- Elite quest ahead: before a leveling pickup of an elite quest, a step asks whether to take it.
    local eliteKey = s.type == "accept" and s.quest and eliteQuests[s.quest] and not row.section.side
      and row.section.id .. ":elite:" .. s.quest
    if eliteKey and not eliteAsked[eliteKey] then
      eliteAsked[eliteKey] = true
      withChoices[#withChoices + 1] = { section = row.section, pos = row.pos, key = eliteKey, target = row,
        step = { type = "elite", eliteQuest = s.quest, elite = eliteQuests[s.quest], name = s.name or questNames[s.quest],
          npc = s.npc, map = s.map, x = s.x, y = s.y, path = s.path, min = s.min,
          text = "Elite quest ahead: take it or skip it." } }
    end
    local run = s.dungeon
    if not run and s.type == "accept" then
      for id, quests in pairs(runOwn) do
        if quests[s.quest] then run = id end
      end
    end
    run = not row.section.side and run
    local runSection = run and sectionsById[run]
    if runSection and runSection.category == "dungeon" and not asked[run] then
      asked[run] = true
      withChoices[#withChoices + 1] = { section = row.section, pos = row.pos, key = row.section.id .. ":plan:" .. run,
        step = { type = "plan", dungeon = run, name = runSection.title, map = s.map, x = s.x, y = s.y } }
    end
    withChoices[#withChoices + 1] = row
  end
  steps = withChoices
  -- An optional step for a quest its chapter never picks up (a carried hand-in, or a leftover from an
  -- earlier chapter of the same zone that this one finishes on the way) doesn't make that chapter the
  -- one you're on: login and zone catch-up look past it.
  local picked = {}
  for _, row in ipairs(steps) do
    if row.step.type == "accept" and row.step.quest then picked[row.section.id .. ":" .. row.step.quest] = true end
  end
  for _, row in ipairs(steps) do
    local s = row.step
    row.away = s.optional and s.quest and not picked[row.section.id .. ":" .. s.quest] or nil
  end
end

local function levelFits(section)
  return level >= section.levels[1] and level <= section.levels[2]
end

-- An alternate is an opt-in route with its own end. Shared sections keep their
-- existing sequence, and an explicit catch-up prerequisite can cross routes.
local function follows(section, start)
  if section.side then return false end
  if start and start.alternate then return section == start end
  return not section.alternate
end

local function chooseSection()
  if selected then return end
  local map = Q.position()
  local active, progressed = {}, {}
  for _, row in ipairs(steps) do
    local s = row.step
    if s.quest and included(s) and not row.away then
      if log[s.quest] then active[row.section] = true end
      if s.type == "accept" and turnedIn[s.quest] then progressed[row.section] = true end
    end
  end
  -- Forever reports a corner of one zone as another map (the Valley of Bones' south as
  -- Shen'dralas, a 40-46 alternate): inside a chapter's zone with its quests in your log,
  -- that map's alternate doesn't take over.
  local _, x, y = Q.position()
  local inside
  for section in pairs(active) do
    if not section.side and not section.alternate and section.zone ~= map and x and Q.onMap
        and select(3, Q.onMap(section.zone, map, x, y)) then inside = true end
  end
  local best
  for _, section in ipairs(sections) do
    -- A chapter with its quests in your log still counts up to three levels past its range: coming to
    -- a zone late and starting it from the top (Riverglades' 36-41 Farholde chapter at 43) must not
    -- land on the zone's later chapter at the next login without a saved place. A chapter that fits
    -- your level wins a tie.
    local fits = levelFits(section)
    local late = not fits and active[section] and level >= section.levels[1] and level <= section.levels[2] + 3
    if not section.side and (fits or late) and
        (not section.alternate or active[section] or (not section.manual and section.zone == map and not inside)) then
      local score = (section.zone == map and 4 or 0) + (active[section] and 2 or 0)
        + (progressed[section] and 1 or 0) + (fits and 0.5 or 0)
      if not best or score > best then
        selected, best = section, score
      end
    end
  end
  if selected and level == 1 and route.starts[race] then
    for _, section in ipairs(sections) do
      if section.id == route.starts[race] then selected = section; return end
    end
  end
end

local function skipTable()
  local db = ns.charDB()
  db.questSkips = db.questSkips or {}
  return db.questSkips
end

local function gameDone(step)
  local id = step.quest
  local entry = id and log[id]
  local objective = entry and step.objectiveIndex and entry.objectives[step.objectiveIndex]
  return id and (turnedIn[id] or (step.type == "accept" and entry)
    or (step.type == "complete" and entry and (entry.ready or
      (objective and (objective.finished == true or objective.finished == 1)))))
end

local function prerequisitesMet(step)
  for _, id in ipairs(step.chain or EMPTY) do
    if not turnedIn[id] then return false end
  end
  return true
end

-- A raid guide without an instanceID (the client's tables miss Forever's new raids) is known by the
-- English name, or once one of its bosses is pulled: raidMaps[section] = that instance's map ID.
local raidMaps = {}
local function inDungeon(section)
  if not (section.instanceID or section.raid) then return false end
  local name, kind, _, _, _, _, _, instanceID = try(ns.instanceInfo)
  if kind ~= (section.raid and "raid" or "party") then return false end
  local known = section.instanceID or raidMaps[section]
  if known and type(instanceID) == "number" and instanceID > 0 then return instanceID == known end
  return type(name) == "string" and (name == section.instance or name == section.title)
end

local function awaitingObjectives(step, entry)
  return entry and entry.readyKnown and not entry.ready and step.phase == "after" and step.type == "turnin"
end

function Q.awaitingPickup(step)
  local id = step.quest
  return id and (step.type == "complete" or step.type == "turnin") and not log[id] and not turnedIn[id]
end

-- The town your hearthstone is set to (GetBindLocation), nil when the client doesn't say.
function Q.bindLocation()
  local bind = try(ns.bindText)
  return type(bind) == "string" and bind ~= "" and bind or nil
end

local function boundTo(town)
  local bind = Q.bindLocation()
  return bind and town and bind:lower() == town:lower()
end
Q.boundTo = boundTo

-- Your XP into this level, the level's total and rested XP (nil when the client doesn't say).
function Q.xp()
  local cur, max = tonumber(try(UnitXP, "player")), tonumber(try(UnitXPMax, "player"))
  if cur and max and max > 0 then return cur, max, tonumber(try(GetXPExhaustion)) or 0 end
end

-- A grind step's `xp` is a share of its level (0.4 = level 15 and 40%). Without XP from the
-- client, reaching the level counts.
local function grindReached(step)
  if not step.xp then return true end
  local cur, max = Q.xp()
  return not cur or cur / max >= step.xp
end

-- Step gates: `maxLevel` (skipped above it), `profession` + optional `skill` (filtered without the
-- profession, blocked below the skill), `ifOnQuest` (only while that quest is in your log),
-- `ifDone` (only once it's turned in) and `unlessDone` (skipped once it's turned in).
-- Reputation: standings 1 (Hated) to 8 (Exalted) and where each starts, counted from Neutral.
Q.STANDINGS = { "Hated", "Hostile", "Unfriendly", "Neutral", "Friendly", "Honored", "Revered", "Exalted" }
Q.STANDING_BASE = { -42000, -6000, -3000, 0, 3000, 9000, 21000, 42000 }
Q.STANDING_SIZE = { 36000, 3000, 3000, 3000, 6000, 12000, 21000, 1000 }

local function standingFrom(name, standing, total)
  standing, total = tonumber(standing), tonumber(total)
  if not standing or standing < 1 or standing > 8 then return nil end
  local base = Q.STANDING_BASE[standing]
  total = total or base
  return { name = name, standing = standing, label = Q.STANDINGS[standing], total = total,
    value = math.max(0, total - base), size = Q.STANDING_SIZE[standing] }
end

-- Your standing with a faction (its ID, else its name in the reputation list): { name, standing,
-- label, total (from Neutral), value (into the standing), size }, or nil when the client can't say.
-- Read once per faction until the next UPDATE_FACTION (Q.factionsChanged): calculate() asks for every
-- reputation step, and the name fallback walks the whole reputation list each time.
local standingCache = {}
function Q.factionsChanged() standingCache = {} end
local readStanding
function Q.standing(faction, factionName)
  local key = faction or factionName
  if key == nil then return nil end
  local hit = standingCache[key]
  if hit then return hit end
  hit = readStanding(faction, factionName)
  if hit then standingCache[key] = hit end
  return hit
end

-- Does the step you're on follow your reputation (a reputation guide's step)? Only then does a
-- reputation change recalculate the route: a kill can change six factions at once.
function Q.repWatching()
  local row = Q.current()
  local section = row and row.section
  if not section then return false end
  if section.rep then return true end
  local s = row.step
  return s and (s.faction or s.untilStanding or s.needRep) and true or false
end

-- `needRep` on an accept or turn-in (QuestClassData.lua LOCKS): the NPC won't deal with you below that
-- standing. Returns the lock and your standing (nil = the client can't say) while it isn't reached.
function Q.repLock(step)
  local lock = step and step.needRep
  if not lock then return nil end
  local st = Q.standing(lock.faction, lock.name)
  if Q.repReached(st, lock.standing) then return nil end
  return lock, st
end

-- The step window's and Quests > Step's "Skip until Neutral" while that lock holds the step up.
function Q.repSkip(row)
  if not row or row.state ~= "pending" or Q.lookingAt() then return nil end
  local lock = Q.repLock(row.step)
  return lock and "Skip until " .. Q.STANDINGS[lock.standing] or nil
end

-- Steps skipped because of such a lock come back once the standing is there and you're near the NPC
-- again: never from across the zone, which would turn you round in the middle of the next stop.
-- Q.repSkipped: rows of the last plan; called on the position tick.
Q.REP_NEAR = 250
Q.repSkipped = {}
function Q.repReturns(map, x, y)
  for _, row in ipairs(Q.repSkipped) do
    local s = row.step
    if row.state == "skipped" and s.map == map and not Q.repLock(s) and (s.type ~= "turnin" or log[s.quest]) then
      local _, dist = Q.vector(s, map, x, y)
      if dist and dist <= Q.REP_NEAR then return row end
    end
  end
end

function readStanding(faction, factionName)
  if faction and C_Reputation and type(C_Reputation.GetFactionDataByID) == "function" then
    local d = try(C_Reputation.GetFactionDataByID, faction)
    if type(d) == "table" and d.reaction and d.name then
      local total = tonumber(d.currentStanding)
      return standingFrom(d.name, d.reaction, total)
    end
  end
  if faction and type(GetFactionInfoByID) == "function" then
    local ok, name, _, standing, _, _, value = pcall(GetFactionInfoByID, faction)
    if ok and name and standing then return standingFrom(name, standing, value) end
  end
  if factionName and type(GetNumFactions) == "function" and type(GetFactionInfo) == "function" then
    for i = 1, tonumber(try(GetNumFactions)) or 0 do
      local ok, name, _, standing, _, _, value = pcall(GetFactionInfo, i)
      if ok and name == factionName then return standingFrom(name, standing, value) end
    end
  end
end

-- Has `st` (Q.standing) reached `standing` (1-8), `value` into it?
function Q.repReached(st, standing, value)
  if not st or not standing then return false end
  local want = (Q.STANDING_BASE[standing] or 0) + (value or 0)
  return st.total >= want
end

-- Reputation still to earn for a rep step (nil when the standing can't be read).
-- Holiday guides (QuestHolidayData.lua): is the section's event on today? true, false, or nil when
-- the game's calendar hasn't answered and the event has no fixed dates. The Journey's reader
-- (JourneyHolidays.lua) is used when it loads; this one covers the Quest Codex on its own.
Q.HOLIDAY_NAMES = { lunar = "the Lunar Festival", love = "Love is in the Air", children = "Children's Week",
  midsummer = "the Midsummer Fire Festival", harvest = "the Harvest Festival", hallow = "Hallow's End",
  winter = "the Feast of Winter Veil", darkmoon = "the Darkmoon Faire" }
Q.HOLIDAY_ORDER = { "lunar", "love", "children", "midsummer", "harvest", "hallow", "winter", "darkmoon" }
Q.HOLIDAY_ICONS = { lunar = "INV_Misc_ElvenCoins", love = "INV_ValentinesCandy", children = "INV_Misc_Toy_01",
  midsummer = "Spell_Fire_Fireball", harvest = "INV_Misc_Food_33", hallow = "INV_Misc_Bag_28_Halloween",
  winter = "INV_Holiday_Christmas_Present_01", darkmoon = "INV_Misc_Ticket_Darkmoon_01" }
local HOLIDAY_MATCH = { lunar = "lunar festival", love = "love is in the air", children = "children", midsummer = "midsummer",
  harvest = "harvest festival", hallow = "hallow", winter = "winter veil", darkmoon = "darkmoon" }
-- Fixed dates (month, day, month, day), used only while the calendar names no holiday.
local HOLIDAY_DATES = { love = { 2, 7, 2, 20 }, midsummer = { 6, 21, 7, 4 }, hallow = { 10, 18, 10, 31 }, winter = { 12, 15, 1, 2 } }
local holidayCache, holidayAt, calendarSeen, calendarAnswers, calendarOpened
function Q.calendarTitles()
  if not (C_Calendar and C_Calendar.GetNumDayEvents and C_Calendar.GetDayEvent) then return nil end
  if not calendarOpened then calendarOpened = true; try(C_Calendar.OpenCalendar) end
  local t = C_DateAndTime and C_DateAndTime.GetCurrentCalendarTime and try(C_DateAndTime.GetCurrentCalendarTime)
  if type(t) ~= "table" or not tonumber(t.monthDay) then return nil end
  local off = 0
  local info = C_Calendar.GetMonthInfo and try(C_Calendar.GetMonthInfo, 0)
  if type(info) == "table" and tonumber(info.month) and tonumber(info.year) and tonumber(t.month) and tonumber(t.year) then
    off = (t.year - info.year) * 12 + (t.month - info.month)
  end
  local out = {}
  for i = 1, tonumber((try(C_Calendar.GetNumDayEvents, off, t.monthDay))) or 0 do
    local e = try(C_Calendar.GetDayEvent, off, t.monthDay, i)
    if type(e) == "table" and type(e.title) == "string" and (e.calendarType == "HOLIDAY" or e.calendarType == nil) then
      out[#out + 1] = Q.plain(e.title):lower()
    end
  end
  if #out > 0 and ns.english then calendarSeen = true end -- other languages: once a title is one we know
  return out
end
-- { key = true or "where" } for the holidays on today; where = a Darkmoon site the calendar names.
function Q.holidaysOn()
  local now = GetTime()
  if holidayCache and now - holidayAt < 30 then return holidayCache end
  local out = {}
  local titles = Q.calendarTitles()
  calendarAnswers = titles ~= nil and ns.english
  for _, title in ipairs(titles or {}) do
    for key, match in pairs(HOLIDAY_MATCH) do
      if title:find(match, 1, true) then
        out[key] = out[key] or true
        calendarSeen = calendarSeen or not ns.english
        if key == "darkmoon" then
          if title:find("elwynn", 1, true) or title:find("goldshire", 1, true) then out[key] = "elwynn"
          elseif title:find("mulgore", 1, true) then out[key] = "mulgore" end
        end
      end
    end
  end
  local journey = ns.journey and ns.journey.holidays
  if journey and journey.active then
    local ok, active = pcall(journey.active)
    if ok and type(active) == "table" then
      for key in pairs(HOLIDAY_MATCH) do if active[key] and not out[key] then out[key] = true end end
    end
  end
  if not calendarSeen and type(date) == "function" then
    local ok, d = pcall(date, "*t")
    if ok and type(d) == "table" and d.month and d.day then
      local x = d.month * 100 + d.day
      for key, r in pairs(HOLIDAY_DATES) do
        local a, b = r[1] * 100 + r[2], r[3] * 100 + r[4]
        if (a <= b and x >= a and x <= b) or (a > b and (x >= a or x <= b)) then out[key] = out[key] or true end
      end
    end
  end
  holidayCache, holidayAt = out, now
  return out
end
function Q.holidayOn(section)
  local key = section and section.holiday
  if not key then return nil end
  local on = Q.holidaysOn()[key]
  if on then
    if type(on) == "string" and section.holidayWhere and section.holidayWhere ~= on then return false end
    return true
  end
  if calendarSeen or calendarAnswers or HOLIDAY_DATES[key] then return false end
  return nil
end

function Q.repToGo(step)
  local st = Q.standing(step.faction, step.factionName)
  if not st or not step.standing then return nil, st end
  local want = (Q.STANDING_BASE[step.standing] or 0) + (step.value or 0)
  return math.max(0, want - st.total), st
end

local function gated(s)
  if s.untilStanding and s.faction and Q.repReached(Q.standing(s.faction, s.factionName), s.untilStanding, s.untilValue) then
    return "skipped"
  end
  if s.maxLevel and level > s.maxLevel then return "skipped" end
  if s.profession and ns.profSkill then
    local skill, _, unseen = ns.profSkill(s.profession)
    if not unseen then
      if not skill then return "filtered" end
      if s.skill and skill < s.skill then return "blocked" end
    end
  end
  if s.ifOnQuest and not log[s.ifOnQuest] then return "filtered" end
  if s.ifDone and not turnedIn[s.ifDone] then return "filtered" end
  if s.unlessDone and turnedIn[s.unlessDone] then return "skipped" end
end

-- A skipped elite quest (Skip at its pickup, or Always skip) passes, and so does every quest that
-- needs it, unless you have them anyway.
local function eliteSkipped(s)
  if eliteQuests[s.quest] and not turnedIn[s.quest] and Q.eliteChoice(s.quest) == false then return true end
  for _, id in ipairs(s.chain or EMPTY) do
    if eliteQuests[id] and not turnedIn[id] and not log[id] and Q.eliteChoice(id) == false then return true end
  end
  return false
end

-- Every { itemID, count } pair of a list in your bags.
local function haveItemList(list)
  for _, pair in ipairs(list) do
    if type(pair) == "table" and pair[1] and Q.itemCount(pair[1]) < (pair[2] or 1) then return false end
  end
  return true
end

-- Items a collect or buy step wants: done once your bags hold `count` (default 1) of `item` and
-- every `items` pair ({ itemID, count }).
local function haveItems(s)
  if not (s.item or s.items) then return false end
  -- by its ID, else by the step's own name (a Forever item whose ID the data has wrong)
  if s.item and Q.itemCount(s.item) < (s.count or 1)
      and not (s.name and Q.itemCount(s.name) >= (s.count or 1)) then return false end
  for _, pair in ipairs(type(s.items) == "table" and s.items or {}) do
    if Q.itemCount(pair[1]) < (pair[2] or 1) then return false end
  end
  return true
end

-- Vendor errands whose items route quests hand in (ns.questShop): done only once one of those quests is
-- turned in. nil = no quest takes the item, so the caller falls back to "a later step is done" (an
-- unrelated later step, such as a turn-in you finished long ago, must not skip the errand).
local shopByItem
local function shopUsedUp(s)
  local shop = ns.questShop
  if type(shop) ~= "table" then return nil end
  if not shopByItem or shopByItem.source ~= shop then
    shopByItem = { source = shop, items = {} }
    for id, list in pairs(shop) do
      for _, pair in ipairs(list) do
        local quests = shopByItem.items[pair[1]]
        if not quests then quests = {}; shopByItem.items[pair[1]] = quests end
        quests[#quests + 1] = id
      end
    end
  end
  local found = false
  local function check(item)
    for _, id in ipairs(shopByItem.items[item] or {}) do
      if turnedIn[id] ~= nil then found = true end -- only quests this route knows (the other faction's don't count)
      if turnedIn[id] then return true end
    end
  end
  if s.item and check(s.item) then return true end
  for _, pair in ipairs(type(s.items) == "table" and s.items or {}) do
    if type(pair) == "table" and pair[1] and check(pair[1]) then return true end
  end
  if found then return false end
  return nil
end

local function state(row, skips, blockedQuests, later, map, x, y)
  local s = row.step
  if s.type == "plan" then
    -- Asked until you choose, unless you're already past it here, did the run or outleveled it.
    local run = sectionsById[s.dungeon]
    if Q.planDecided(s.dungeon) or later or not run or sideHidden(run) or level > run.levels[2] then
      return "filtered"
    end
    for id in pairs(runOwn[s.dungeon] or {}) do
      if turnedIn[id] then return "filtered" end
    end
    return "pending"
  end
  if s.type == "elite" then
    -- Asked until you choose (Settings > Elite quests can choose for every quest), never for a quest
    -- you already have or have done. calculate() also hides it while its pickup isn't the next thing.
    local id = s.eliteQuest
    if Q.eliteChoice(id) ~= nil or log[id] or turnedIn[id] then return "filtered" end
    return "pending"
  end
  if row.section.category ~= "dungeon" and not included(s) then return "filtered" end
  if sideHidden(row.section) then return "filtered" end
  if s.type == "boss" then
    -- The result remains available to the dungeon page after leaving the instance.
    local result = bossResults[row.key]
    if result then return result == "skipped" and "skipped" or "done" end
    return inDungeon(row.section) and "pending" or "filtered"
  end
  local gate = gated(s)
  if gate then return gate end
  if s.type == "abandon" and not (s.quest and log[s.quest]) then return "done" end
  -- A reputation step: done once your standing reaches it (and stays done: standing only moves on).
  if s.type == "rep" then
    local toGo = Q.repToGo(s)
    if toGo == 0 then visited[row.key] = true; return "done" end
    if visited[row.key] then return "done" end
    return "pending"
  end
  if (s.type == "collect" or s.type == "buy") and (s.item or s.items) then
    -- Items get handed in and used up: once a later step of its guide is done (a reload after the
    -- hand-in finds empty bags), the errand is behind you.
    local used = shopUsedUp(s)
    if used == nil then used = later and not s.ifDone and not s.ifOnQuest end
    -- `keepFor`: a bag check before a trip. Only the items or that quest's hand-in finish it, never a
    -- later step done long ago (Un'Goro's flight path, learned on the first visit; 2027-01-02).
    if s.keepFor then used = turnedIn[s.keepFor] and true or false end
    local holding = row.forQuest and log[row.forQuest]
    if used and holding then used = false end
    local have = haveItems(s)
    -- the quest log says its goal for this item is met (or the quest is ready): bought, whatever the bags say
    if not have and holding then
      local e = log[row.forQuest]
      if e.ready and #(e.objectives or {}) > 0 then have = true end
      local want = s.name and Q.plain(s.name):lower()
      for _, o in ipairs(want and e.objectives or {}) do
        if (o.finished == true or o.finished == 1) and type(o.text) == "string" and Q.plain(o.text):lower():find(want, 1, true) then
          have = true
        end
      end
    end
    -- The quest it shops for is in your log and your bags lack the items: still to do, whatever was
    -- remembered (taken again after abandoning it, or passed before you took it; 2026-12-06).
    if holding and not have and not turnedIn[row.forQuest] and not skips[row.key] then
      visited[row.key] = nil
      return "pending"
    end
    if (s.quest and turnedIn[s.quest]) or have or used then
      -- keep it done when the items get used up later (not for an errand whose quest you haven't taken)
      if not (row.forQuest and not turnedIn[row.forQuest] and not have) then visited[row.key] = true end
      return "done"
    end
  end
  if s.type == "sethearth" then
    if ns.db().questSkipBind then return "filtered" end
    if boundTo(s.bind) then return "done" end
  end
  if s.type == "getfp" and (knownFlights[s.flight] or oldFlights[s.flight]) then return "done" end
  -- A trainer visit is behind you once you trained there, your spellbook already has it all, or a
  -- later step of its guide is done (you went on questing without it: the Trainer tab still lists it).
  if s.type == "train" and (later or Q.trainedFor(s.level) == true) then
    visited[row.key] = true
    return "done"
  end
  if s.type == "dungeon" and row.section.category == "dungeon" and inDungeon(row.section) then return "done" end
  -- a later step of its guide is done: you've been inside (perhaps before the guide could see it)
  if s.type == "dungeon" and later then return "done" end
  if s.quest then
    local entry = log[s.quest]
    if row.gameDone then return "done" end
    if awaitingObjectives(s, entry) then return "blocked" end
    if not entry and not row.section.side and eliteSkipped(s) then return "skipped" end
    local follow = s.breadcrumb
    if follow and not entry and (log[follow] or turnedIn[follow]) then return "skipped" end
    -- `ifItems` on an accept: a "bring me these" quest the route never has you gather for. It shows
    -- only while your bags hold the items, so nobody takes it (and then waits at its turn-in) without them.
    if s.ifItems and s.type == "accept" and not entry and not haveItemList(s.ifItems) then
      blockedQuests[s.quest] = "filtered"
      return "filtered"
    end
    -- an optional pickup the NPC won't offer at your standing isn't shown at all
    if s.needRep and s.optional and s.type == "accept" and not entry then
      local lock, st = Q.repLock(s)
      if lock and st then
        blockedQuests[s.quest] = "filtered"
        return "filtered"
      end
    end
    -- `ifReady` on a turn-in: the hand-in only shows once the quest log says it is ready, so a quest
    -- whose items you never found doesn't hold the route up (its follow-ups wait with it).
    if s.ifReady and s.type == "turnin" and entry and entry.readyKnown and not entry.ready then
      blockedQuests[s.quest] = "filtered"
      return "filtered"
    end
    if s.startItem and not entry and not startItems[s.startItem] then
      local unavailable = row.section.category and "blocked" or "filtered"
      blockedQuests[s.quest] = unavailable
      return unavailable
    end
    if blockedQuests[s.quest] then return blockedQuests[s.quest] end
    if not entry then
      if row.section.category and s.min and level < s.min then return "blocked" end
      for _, id in ipairs(s.chain or EMPTY) do
        if blockedQuests[id] and not turnedIn[id] then
          blockedQuests[s.quest] = blockedQuests[id]
          return blockedQuests[id]
        end
      end
      if row.section.category and s.type == "accept" and not prerequisitesMet(s) then
        blockedQuests[s.quest] = "blocked"
        return "blocked"
      end
      if row.section.category and s.type ~= "accept" then return "blocked" end
    end
  end
  -- A note (the quest log clean-ups at the start of a band) is read once: Next keeps it passed
  -- (saved with the skips), and so does a later step of its section the game has finished, so a
  -- reload without SavedVariables doesn't put it back in front of you either. A note gated on a
  -- quest (ifDone, ifOnQuest) only shows up when that happens, so a later step doesn't pass it.
  if s.type == "note" and (skips[row.key] or (later and not s.ifDone and not s.ifOnQuest)) then return "done" end
  if skips[row.key] then
    if skips[row.key] == "rep" then Q.repSkipped[#Q.repSkipped + 1] = row end
    return "skipped"
  end
  -- Once the active guide is reached, keep its inbound travel skipped on trips out of the zone.
  if row.leadIn then
    if visited[row.key] == "alreadyThere" then return "skipped" end
    if not visited[row.key] and map == row.section.zone then
      if row.section == (sideSection or selected) and not Q.inFlight() then visited[row.key] = "alreadyThere" end
      return "skipped"
    end
  end
  if visited[row.key] then return "done" end
  if s.type == "grind" and s.level and (level > s.level or (level == s.level and grindReached(s))) then
    return "done"
  end
  -- (a step on another map is neither reached nor in its town: no distance to measure)
  if (s.type == "goto" or s.type == "fly" or s.type == "hearth") and s.map == map then
    local _, dist = Q.vector(s, map, x, y)
    -- In a Fly step's town without its flight path: it waits until you've learned it (Q.checkPosition).
    if dist and (dist <= RADIUS or Q.inTown(s, map, x, y, dist)) and s.type == "fly" and Q.flightUnlearned and Q.flightUnlearned(s) then
      return "pending"
    end
    if dist and dist <= (s.type == "goto" and Q.ARRIVAL.goto or RADIUS) then
      visited[row.key] = true
      return "done"
    end
    -- A Fly step sits at its destination's flight master, a Hearth step at its inn: anywhere in
    -- that town (the inn you logged out at, a hearth, a portal or teleport there) you have already
    -- arrived, so it's passed too.
    if Q.inTown(s, map, x, y, dist) then
      visited[row.key] = true
      return "done"
    end
  end
  if (s.type == "goto" or s.type == "fly") and later then return "done" end
  return "pending"
end

-- Keep earlier pickups only if a remaining quest needs them. Reverse route
-- order visits a quest before its prerequisites and follows whole chains, but only within a
-- zone: a prerequisite picked up in another zone is kept only if you could take it now. A chain
-- you skipped elsewhere is cut (with everything after it) instead of sending you back there.
local function catchup(skips)
  local needed, deferred, cut = {}, {}, {}
  if not resumeAt then return needed, deferred, cut end
  local start = steps[resumeAt].section
  local pickup, ahead = {}, {}
  for i, row in ipairs(steps) do
    local s = row.step
    if not row.section.side and s.type == "accept" and s.quest and not pickup[s.quest] then pickup[s.quest] = row end
    -- the chapter you resume gives this quest itself, further on (an alternate copies its quests from
    -- the main chapters, which sit earlier in the route: their copies are neither needed nor passed)
    if row.section == start and i >= resumeAt and s.type == "accept" and s.quest and not ahead[s.quest] then ahead[s.quest] = i end
  end
  local function takeable(id)
    local from = pickup[id]
    if not from then return false end
    for _, pre in ipairs(from.step.chain or EMPTY) do
      if not turnedIn[pre] and not log[pre] then return false end
    end
    return true
  end
  for i = #steps, 1, -1 do
    local row = steps[i]
    local step = row.step
    if not row.section.side and step.type == "accept" and not gameDone(step) then
      if ((i >= resumeAt and follows(row.section, start)) or needed[step.quest]) and not skips[row.key]
          and included(step) then
        for _, id in ipairs(step.chain or EMPTY) do
          if not turnedIn[id] and not (ahead[id] and ahead[id] < i) then
            local from = pickup[id]
            if log[id] or (from and (from.section.zone == row.section.zone or takeable(id))) then
              needed[id] = needed[id] or step
            else
              cut[step.quest] = true
            end
          end
        end
      elseif i < resumeAt and not needed[step.quest] and not ahead[step.quest] and not Q.retake[step.quest] then
        deferred[step.quest] = true
      end
    end
  end
  -- Whatever follows a cut quest is cut too, and a cut quest isn't needed any more.
  for _, row in ipairs(steps) do
    local s = row.step
    if not row.section.side and s.type == "accept" and not log[s.quest] and not turnedIn[s.quest] then
      for _, id in ipairs(s.chain or EMPTY) do
        if cut[id] and not turnedIn[id] and not log[id] then cut[s.quest] = true end
      end
    end
  end
  for id in pairs(cut) do needed[id] = nil end
  return needed, deferred, cut
end

-- Route planning in slices (2026-12-09: no hitch on quest events). After a quest event the route plan
-- runs as a coroutine (`job`) that hands the frame back once it has used Q.SLICE_MS of it, and goes on
-- next frame: the plan's ~6,400 rows took 25-30 ms in one go. Until it ends the step window keeps the
-- last plan (index, missed and ready change only at its end) and doesn't redraw; a newer update
-- replaces it, a plain calculate() finishes it at once. Without debugprofilestop it runs whole.
Q.SLICE_MS = 3
Q.SLICE_WAIT = 0.5 -- an update replaced again and again runs whole once it has waited this long
local job, jobTail, jobAt
local sliceFrame, sliceSpent = nil, 0
local function slice(i)
  if job and i % 16 == 0 and coroutine.running() == job and debugprofilestop() - jobAt > Q.SLICE_MS then
    Q.slices = (Q.slices or 0) + 1
    coroutine.yield()
  end
end

-- Catch-up without a saved position: a quest you never picked up counts as
-- passed (Missed quests) once you have turned in a quest the route picks up after it in the
-- same section, unless a quest still ahead of you needs it. Walking the route backwards sees
-- what is still needed before reaching its prerequisites. Earlier setup can be reviewed too.
-- A quest two leveling sections pick up counts as progress only for the lower-level one: the
-- 20-25 Wetlands chapter turns in quests the 26-30 route also has, which says you walked the
-- early chapter, not the 26-30 route's own earlier pickups.
local function markPassed(map)
  local progress, needs, passed = {}, {}, {}
  -- which section owns each pickup only changes with the route (kept per steps table)
  if Q.ownerFor ~= steps or Q.ownerCount ~= #steps then
    local owners = {}
    for _, row in ipairs(steps) do
      local s, sec = row.step, row.section
      if not sec.side and s.type == "accept" and s.quest then
        local had = owners[s.quest]
        if not had or (sec.levels and had.levels and sec.levels[1] < had.levels[1]) then owners[s.quest] = sec end
      end
    end
    -- visits: a chapter's steps in a row on one map (one stay in Un'Goro, one trip through Darnassus)
    local visits, visit, section, at = {}, 0, nil, nil
    for i, row in ipairs(steps) do
      local m = row.step.map
      if row.section ~= section or (m and at and m ~= at) then visit, section, at = visit + 1, row.section, nil end
      at = at or m
      visits[i] = visit
    end
    Q.visitOf = visits
    Q.questOwner, Q.ownerFor, Q.ownerCount = owners, steps, #steps
  end
  local owner, visitOf = Q.questOwner, Q.visitOf
  -- A quest turned in from another stop of the chapter (Darnassus, done ahead of Un'Goro) says nothing
  -- about the pickups of a stop you're still working on: only later quests of that same stop do.
  -- You're still on it with a quest of it in your log, or standing there on one of its steps.
  -- Michael, 2026-12-31: Torwa's Uncanny Crystal was passed after Morrowgrain Research in Darnassus.
  local working, progressAt = {}, {}
  for i, row in ipairs(steps) do
    local s = row.step
    if row.state == "pending" and (s.type == "complete" or s.type == "turnin") and s.quest and log[s.quest] then
      working[visitOf[i]] = true
    end
  end
  if index and steps[index] and map and steps[index].step.map == map then working[visitOf[index]] = true end
  for i = #steps, 1, -1 do
    slice(i)
    local row = steps[i]
    local s, sec = row.step, row.section
    local visit = visitOf[i]
    if not sec.side and row.state == "pending" and progress[sec] and (progressAt[visit] or not working[visit]) then
      if s.type == "accept" and not log[s.quest] and not needs[s.quest] and not Q.retake[s.quest] then
        passed[sec] = passed[sec] or {}
        row.state, passed[sec][s.quest] = "deferred", true
      elseif s.type == "sethearth" or s.type == "hearth" or s.type == "train"
          or (sec.alternate and s.type == "getfp") then
        row.state = "deferred"
      end
    end
    if not sec.side and row.state == "pending" and s.quest then
      for _, id in ipairs(s.chain or EMPTY) do
        if not turnedIn[id] then needs[id] = true end
      end
    end
    if s.type == "accept" and not s.optional and turnedIn[s.quest] and owner[s.quest] == sec then
      progress[sec], progressAt[visit] = true, true
    end
  end
  if not next(passed) then return end
  for _, row in ipairs(steps) do
    local s = row.step
    local skippedHere = passed[row.section]
    if skippedHere and row.state == "pending" and s.quest and skippedHere[s.quest] and not log[s.quest] then
      row.state = "deferred"
    end
  end
end

-- Outleveled pickups: a leveling pickup that has gone
-- grey leaves the route, with the rest of its steps, unless a quest still ahead needs it. Walking
-- backwards sees every later quest's prerequisites before reaching them. Settings > Keep grey
-- quests in the route turns this off.
local function markGrey(grey)
  greyRows = {}
  if ns.db().questKeepGrey or not level then
    for _, row in ipairs(Q.greyMarked or EMPTY) do row.grey = nil end
    Q.greyMarked = nil
    return
  end
  local candidate, needs, dropped = {}, {}, {}
  for _, row in ipairs(steps) do
    local s = row.step
    if not row.section.side and s.type == "accept" and row.state == "pending" and s.level
        and s.level <= level - grey and not log[s.quest] and not turnedIn[s.quest] then
      candidate[s.quest] = true
    end
  end
  for i = #steps, 1, -1 do
    slice(i)
    local row = steps[i]
    local s = row.step
    if not row.section.side and s.quest and (row.state == "pending" or row.state == "deferred") then
      if candidate[s.quest] and not needs[s.quest] then
        dropped[s.quest] = true
      elseif row.state == "pending" then
        for _, id in ipairs(s.chain or EMPTY) do
          if not turnedIn[id] then needs[id] = true end
        end
      end
    end
  end
  -- only rows of dropped quests turn grey: the rest just lose the mark they had
  for _, row in ipairs(Q.greyMarked or EMPTY) do row.grey = nil end
  local marked = {}
  if next(dropped) then
    for _, row in ipairs(steps) do
      local s = row.step
      if dropped[s.quest] and not row.section.side and (row.state == "pending" or row.state == "deferred") then
        row.state, row.grey = "deferred", true
        marked[#marked + 1] = row
        if s.type == "accept" then greyRows[#greyRows + 1] = row end
      end
    end
  end
  Q.greyMarked = marked
end

local function leaveSide()
  pendingNext = nil
  if review and steps[review].section == sideSection then review = nil end
  sideSection, sideFrom, sideResumeAt, sidePrepare, sideHistory, sideSkips = nil, nil, nil, nil, {}, {}
  prepDetour = nil
end

-- How far below your level a quest goes grey (the client's own range when it says).
local function greyRange()
  return try(GetQuestGreenRange) or (level < 40 and 5 + math.floor(level / 10) or 9)
end

-- Where you are in the guide, kept per character (charDB.questPlace) so a login, a /reload or a new
-- version carries on from the last step played. Without it the guide works your place out again
-- from the quest log and where you stand, and at login that could jump to a later quest of the zone
-- (or back to the chapter that fits your map) instead of the step you left off on. Saved after every
-- calculate() that moved something; restored once, at the first update after login, before any zone
-- catch-up. `visited` (arrivals, Next on travel steps) is session state, saved with it.
-- `wait`: the saved place while the quest log is still arriving. At a cold login the client can say your
-- log is empty, or name quests without their objectives; planned from that, your goals look like quests
-- you never took, so the chapter (or a class or dungeon guide) read as finished, the guide went on to
-- another one and saved that over your place (Michael, 2026-12-24). Until the log holds what it held when
-- the place was saved (at most `WAIT` seconds) the guide stays on the saved step and saves nothing.
local place = { restored = false, hold = false, last = nil, WAIT = 30 }
local PLACE_VISITED_MAX = 400

-- A section's shape: an update that adds or removes steps changes it, and then a saved key of a
-- step without a quest (numbered by position) may name another step.
local function sectionShape(section)
  local n, len = 0, 0
  for _, row in ipairs(steps) do
    if row.section == section then n, len = n + 1, len + #row.key end
  end
  return n .. ":" .. len
end

local function describeRow(row)
  if not row then return nil end
  return { key = row.key, section = row.section.id, quest = row.step.quest, type = row.step.type, pos = row.pos }
end

-- The row a saved description names: its key while the section kept its shape (or the step has a
-- quest), else the same quest and kind in that section, else the step nearest its old position.
local function findRow(d, shapes)
  if type(d) ~= "table" or type(d.section) ~= "string" then return nil end
  local section = sectionsById[d.section]
  if not section then return nil end
  local sameShape = type(shapes) == "table" and shapes[d.section] == sectionShape(section)
  local byQuest, nearest, gap
  for i, row in ipairs(steps) do
    if row.section == section then
      if row.key == d.key and (sameShape or row.step.quest) then return i end
      if d.quest and row.step.quest == d.quest and row.step.type == d.type and not byQuest then byQuest = i end
      if type(d.pos) == "number" and row.pos then
        local g = math.abs(row.pos - d.pos)
        if not gap or g < gap then nearest, gap = i, g end
      end
    end
  end
  return byQuest or nearest
end

local function savePlace()
  if not place.restored or place.wait or not route then return end
  local row, resume = index and steps[index], resumeAt and steps[resumeAt]
  local count = 0
  for _ in pairs(visited) do count = count + 1 end
  local held, ids = {}, {} -- the quest log this place belongs to: quest -> how many objectives
  for id, entry in pairs(log) do held[id], ids[#ids + 1] = #(entry.objectives or {}), id end
  table.sort(ids)
  for i, id in ipairs(ids) do ids[i] = id .. "=" .. held[id] end
  -- a step you were looking at (Back, or picked in the route list); not a friend's you help with
  local look = review and review ~= index and not (ns.partyHelping and ns.partyHelping()) and steps[review] or nil
  local sig = table.concat({ table.concat(ids, ","), look and look.key or "-", Q.returnKey or "-", row and row.key or "-", resume and resume.key or "-", selected and selected.id or "-",
    sideSection and sideSection.id or "-", tostring(sideFrom), tostring(sidePrepare), tostring(sideResumeAt), tostring(prepDetour), count }, "|")
  if sig == place.last then return end
  place.last = sig
  local db = ns.charDB()
  if not (row or selected) then return end
  local main = row and not row.section.side and row or nil
  local saved = { v = 1, at = try(time), level = level, step = describeRow(row), main = describeRow(main),
    resume = describeRow(resume), look = describeRow(look), log = held, back = Q.returnKey,
    section = selected and selected.id, shapes = {}, visited = {} }
  if selected then saved.shapes[selected.id] = sectionShape(selected) end
  if sideSection then
    saved.side = { id = sideSection.id, from = sideFrom, prepare = sidePrepare or nil, prep = prepDetour or nil,
      resume = sideResumeAt and sideResumeAt > 0 and describeRow(steps[sideResumeAt]) or nil }
    saved.shapes[sideSection.id] = sectionShape(sideSection)
  end
  if look then saved.shapes[look.section.id] = sectionShape(look.section) end
  if main and main.section ~= selected then saved.shapes[main.section.id] = sectionShape(main.section) end
  local n = 0
  for key, value in pairs(visited) do
    if n >= PLACE_VISITED_MAX then break end
    if type(key) == "string" then saved.visited[key], n = value, n + 1 end
  end
  db.questPlace = saved
end

-- Pickups the game won't offer yet. A leveling pickup whose prerequisite (`chain`) you haven't
-- turned in and can't get from this route any more (its own pickup isn't for you, was skipped or
-- the route never has it) is passed instead of sending you to an NPC with nothing to say; its
-- other steps follow it. A quest step whose pickup was passed or isn't for you (a gate such as
-- `ifDone`, an optional errand you don't show) waits with it instead of sending you to hand in a
-- quest you never took.
local UNAVAILABLE = { filtered = true, skipped = true, levelwait = true }
local function unavailablePickup(row, s, blocked, pickupState)
  if s.type == "accept" then
    if row.state == "pending" then
      for _, id in ipairs(s.chain or EMPTY) do
        local p = pickupState[id]
        if not turnedIn[id] and not log[id] and (p == nil or UNAVAILABLE[p]) then
          row.state, row.levelWait = "skipped", p == "levelwait" or nil
          row.passedWhy = "Passed: it needs " .. (questNames[id] or ("quest " .. id)) .. " first, which you haven't done."
          blocked[s.quest] = blocked[s.quest] or "skipped"
          break
        end
      end
    end
    -- A leveling pickup you're still too low for: the giver doesn't offer it yet (the game shows a
    -- grey "!"), so the route doesn't stop there and its other steps follow (2026-12-19: The Sunken
    -- Temple needs 46, Feathermoon comes at 44-48). Only in a guide whose levels you've reached, so
    -- a later guide doesn't look half done; it comes back once you have the level.
    if row.state == "pending" and s.min and level and level > 0 and level < s.min and not log[s.quest]
      and not row.section.category and level >= ((row.section.levels or EMPTY)[1] or 0) then
      row.state, row.levelWait = "skipped", true
      row.passedWhy = "Passed: " .. (s.npc and ns.plain(s.npc) or "the giver") .. " offers it from level " .. s.min
        .. " (you are " .. level .. ")."
      blocked[s.quest] = blocked[s.quest] or "skipped"
    end
    if pickupState[s.quest] == nil then pickupState[s.quest] = row.levelWait and "levelwait" or row.state end
  elseif (s.type == "complete" or s.type == "turnin") and row.state == "pending" then
    local p = pickupState[s.quest]
    if p == "levelwait" then
      row.state, row.levelWait = "skipped", true
    elseif p and UNAVAILABLE[p] then
      row.state = p
    end
  end
end

-- A quest whose log lists no objectives ("Required items: Holy Candle x5" on Forever) reads as
-- complete from the moment you take it. When the route gathers its hand-in items in an errand, it is
-- ready only once your bags hold them (2026-12-06: Keeping the Light On went straight to its hand-in).
local function errandReadiness()
  for id, list in pairs(Q.errandsFor or {}) do
    local e = log[id]
    if e and #(e.objectives or {}) == 0 then
      if e.apiReady == nil then e.apiReady = e.ready and true or false end
      local short = false
      for _, s in ipairs(list) do
        if (s.item or s.items) and not haveItems(s) then short = true end
      end
      e.ready = e.apiReady and not short
      if short then e.readyKnown = true end
    end
  end
end

-- A goal or hand-in waiting for a pickup that isn't coming: every leveling pickup of the quest is
-- passed (missed, skipped, outleveled or not for you), or the only ones still open sit in an earlier
-- chapter you've gone past. It would wait forever and keep its chapter from ever finishing.
-- Michael, 2026-12-11: Feralas waited on Tanaris pickups (Handle With Care, Screecher Spirits) from
-- a Tanaris chapter he had skipped, so it never read as done and Start this route fell through to
-- the Hinterlands. Picking the quest up later brings the steps back.
local function pickupPassed(id, i, section)
  if not Q.sectionRows then return false end
  Q.sectionRows(nil)
  local any
  for _, r in ipairs(Q.acceptRowsByQuest and Q.acceptRowsByQuest[id] or EMPTY) do
    if not r.section.side then
      if (r.state == "pending" or r.state == "blocked") and (r.section == section or (Q.rowAt[r] or 0) > i) then
        return false
      end
      any = true
    end
  end
  return any or false
end

local chainChapter -- set after followSection: a chapter that just ended moves on to the route's next one
local lastMain -- the chapter of the last main step shown (only a chapter that was being played chains on)
local function plan()
  errandReadiness()
  if review and sideHidden(steps[review].section) then review = nil end
  if sideSection and sideHidden(sideSection) then leaveSide() end
  local map, x, y = Q.position()
  if Q.inFlight() then x, y = nil, nil end
  local later, laterSeen = {}, {}
  for i = #steps, 1, -1 do
    slice(i)
    local row = steps[i]
    later[i] = laterSeen[row.section]
    local done = gameDone(row.step) -- kept for state() below (the log doesn't change in between)
    row.gameDone = done and true or nil
    if done and not row.step.optional then laterSeen[row.section] = true end
  end
  local skips, blockedQuests, sectionBlocked, reached, seen = skipTable(), {}, {}, false, {}
  Q.repSkipped = {}
  local needed, deferred, cut = catchup(skips)
  local fromSection = resumeAt and steps[resumeAt].section or selected
  local grey = greyRange()
  local newMissed, newReady = {}, {} -- index, missed and ready change together at the plan's end
  local pickupState = {} -- quest -> the state of its first leveling pickup this pass
  local levelWaits = {} -- quests whose pickup waits for your level, and those that follow them
  for i, row in ipairs(steps) do
    slice(i)
    if row.section == fromSection then reached = true end
    local blocked = blockedQuests
    if row.section.side or row.section.alternate then
      sectionBlocked[row.section] = sectionBlocked[row.section] or {}
      blocked = sectionBlocked[row.section]
    end
    row.passedWhy, row.levelWait = nil, nil
    row.state = state(row, row.section.side and sideSkips or skips, blocked, later[i], map, x, y)
    local s = row.step
    local entry = s.quest and log[s.quest]
    row.deferredByOtherGuide = nil
    row.requiredFor = resumeAt and i < resumeAt and needed[s.quest] or nil
    if s.quest and row.state == "skipped" then
      blocked[s.quest] = "skipped"
      -- waiting on a level (its own pickup or the one it follows): not a step you're past
      if levelWaits[s.quest] then row.levelWait = true end
      for _, id in ipairs(s.chain or EMPTY) do
        if levelWaits[id] then row.levelWait = true end
      end
    end
    -- an errand for a quest in your log (row.forQuest) stays on the route like that quest's own steps
    local errandFor = not s.quest and row.forQuest and log[row.forQuest]
    if not row.section.side and row.state == "pending" and resumeAt and not errandFor and (deferred[s.quest] or
        (i < resumeAt and not needed[s.quest] and not (reached and (entry or Q.retake[s.quest])))) then
      row.state = "deferred"
      row.deferredByOtherGuide = row.section ~= fromSection or nil
    end
    row.cut = nil
    if cut[s.quest] and not row.section.side and not entry and not turnedIn[s.quest]
        and (row.state == "pending" or row.state == "deferred") then
      row.state, row.cut = "deferred", true
    end
    if s.quest and not row.section.side and not entry and not turnedIn[s.quest] then
      unavailablePickup(row, s, blocked, pickupState)
    end
    if row.levelWait and s.quest then levelWaits[s.quest] = true end
  end
  markPassed(map)
  markGrey(grey)
  -- An explicitly marked pickup can still be done in place after a route reordering or join.
  -- Keep the normal catch-up rules once the player leaves its giver.
  local nearbyPickup
  if x and y and not sideSection then
    for i, row in ipairs(steps) do
      local s = row.step
      if row.section == fromSection and s.recoverNearby and row.state == "deferred" and not row.cut
          and not row.grey and level >= (s.min or 1) and prerequisitesMet(s)
          and (ns.db().questKeepGrey or not s.level or s.level > level - grey) then
        local _, distance = Q.vector(s, map, x, y)
        if distance and distance <= RADIUS then
          row.state, nearbyPickup = "pending", i
          break
        end
      end
    end
  end
  -- An elite quest's question waits for its pickup: none while the pickup is done, skipped, missed,
  -- grey or not for you yet.
  for _, row in ipairs(steps) do
    if row.step.type == "elite" and row.state ~= "filtered" and row.target and row.target.state ~= "pending" then
      row.state = "filtered"
    end
  end
  reached = false
  local mainIndex, sideIndex, away, open
  local readySeen = {}
  -- A kept prerequisite in another zone waits until the route reaches the quest that needs it.
  local function here(row)
    return not map or row.step.map == map or (not row.step.map and row.section.zone == map)
  end
  -- Rows the route walks past instead of stopping at: a sticky goal (it shows beside the steps
  -- after it) and a step whose `skipOn` map you're already on (it counts as done from then on).
  local function passOver(row, i)
    row.passedWhy = nil
    if row.step.sticky or row.sticky then return true end
    if row.step.skipOn and map and matches(row.step.skipOn, map) then
      visited[row.key], row.state = true, "done"
      return true
    end
    -- A boat you don't need: you're already on the continent it sails to, away from its dock's
    -- (in Ironforge with the Booty Bay flight path, the Ratchet boat to Booty Bay). The route goes
    -- on to the first step over there, and the arrow finds the way by flight or road.
    if Q.boatNotNeeded(row.step, map) then
      row.state, row.passedWhy = "skipped", "Passed: you're already on the continent this boat sails to."
      return true
    end
    -- A flight or hearth to the map you're already on: walk on to the next step instead (a Fly
    -- step whose flight path you don't have still leads you to learn it).
    -- Travel on another continent that only leads to work on yours (Ratchet's flight path and
    -- dock, when the next thing to do is in Booty Bay and you stand in Ironforge): passed too.
    if i and strandedTravel(i, map) then
      row.state, row.passedWhy = "skipped", "Passed: it leads over the sea to work that's on your side of it."
      return true
    end
  end
  for i, row in ipairs(steps) do
    slice(i)
    if row.section == fromSection then reached = true end
    local s = row.step
    local entry = s.quest and log[s.quest]
    -- Apply this after catch-up and grey filtering so missed work keeps its progress status.
    row.waitingForPickup = row.state == "pending" and Q.awaitingPickup(s) or nil
    row.pickupMissed = nil
    if row.waitingForPickup then
      row.state = "blocked"
      if pickupPassed(s.quest, i, row.section) then
        row.waitingForPickup, row.state, row.pickupMissed = nil, "skipped", true
        row.passedWhy = "Passed: you didn't pick up " .. (questNames[s.quest] or ("quest " .. s.quest)) .. "."
      end
    end
    if row.state == "pending" then
      if row.section.side then
        if row.section == sideSection and not sideIndex and i >= sideResumeAt and (PHASE[s.phase] or 1) >= sideFrom
            and (not sidePrepare or (s.phase == "prepare" and s.type ~= "dungeon"))
            and not passOver(row, i) then
          sideIndex = i
        end
      elseif not mainIndex then
        local onRoute = reached and follows(row.section, fromSection)
        local early = resumeAt and i < resumeAt
        if onRoute and not early then
          if not passOver(row, i) then
            mainIndex = (away and s.type == "accept" and not entry and not prerequisitesMet(s)) and away or i
          end
        elseif (needed[s.quest] or onRoute) and not s.sticky then
          if here(row) then mainIndex = i else away = away or i end
          if entry and row.section == fromSection then open = open or i end
        end
      end
    end
    if s.type == "turnin" and entry and entry.ready and not turnedIn[s.quest] and row.state ~= "filtered"
        and not readySeen[s.quest] then
      newReady[#newReady + 1] = row
      readySeen[s.quest] = true
    end
    local side = row.section.side
    local elsewhere = side and row.section ~= sideSection or not side and fromSection
      and (not reached or row.state == "deferred" or (row.requiredFor and not here(row)))
    if elsewhere and s.type == "accept" and not turnedIn[s.quest] and not row.cut
        and not entry and row.state ~= "filtered" and not seen[s.quest] and level >= (s.min or 1)
        and (not side or (not row.section.category and row.state == "pending" and not seen[row.section] and prerequisitesMet(s)))
        and (side or not s.level or s.level > level - grey) then
      newMissed[#newMissed + 1], seen[s.quest] = row, true
      if side then seen[row.section] = true end
    end
  end
  -- A guide pack's guide waiting for its level (its previous guide ended below it).
  if not sideSection and pendingNext and not Q.guideMinimum(pendingNext) then
    local waiting = pendingNext
    pendingNext = nil
    if Q.guidanceMode() == "normal" and not sideHidden(waiting) and Q.hasPending(waiting) then
      Q.startSide(waiting)
      ns.sayAs("quests", "starting the next guide: " .. Q.plain(waiting.title) .. ".")
      return plan()
    end
  end
  if sideSection and not sideIndex and not place.wait then
    local ended, wasPrep = sideSection, prepDetour
    leaveSide()
    ns.guidePacks.fire("GUIDE_FINISHED", ended.id)
    -- (a guide that ends as soon as it starts passes on, but never more than 10 in one go)
    local depth = Q.chainDepth or 0
    local nextGuide = depth < 10 and (wasPrep or Q.guidanceMode() == "normal") and Q.nextGuide(ended)
    if nextGuide then
      local minimum = Q.guideMinimum(nextGuide)
      if minimum then
        pendingNext = nextGuide
        ns.sayAs("quests", "next guide: " .. Q.plain(nextGuide.title) .. ". It starts by itself at level " .. minimum .. ".")
      else
        Q.startSide(nextGuide, wasPrep)
        ns.sayAs("quests", "starting the next guide: " .. Q.plain(nextGuide.title) .. ".")
        Q.chainDepth = depth + 1
        plan()
        Q.chainDepth = depth
        return
      end
    end
    return plan() -- restore temporarily skipped rows to the browser and pickup queue
  end
  mainIndex = nearbyPickup or mainIndex
  -- Back to the step you were on. Zone catch-up moved the guide forward in the same chapter (landing in
  -- Booty Bay on the Un'Goro bloodpetals with Stoley's message ready, Michael 2026-12-13): once the work
  -- here is done and the next step would take you away, the guide returns to that step instead of
  -- walking on from the late hand-ins (which ended the chapter and chained to the next one).
  if Q.returnKey and not sideIndex then
    local back
    for i, row in ipairs(steps) do
      if row.key == Q.returnKey then back = i; break end
    end
    local row = back and steps[back]
    if not row or row.section ~= fromSection or (row.state ~= "pending" and row.state ~= "deferred")
        or row.cut or row.grey then
      Q.returnKey = nil
    elseif not mainIndex or (resumeAt and back < resumeAt and steps[mainIndex].step.map ~= map) then
      Q.returnKey, resumeAt = nil, back
      return plan()
    end
  end
  -- A chapter isn't finished while one of its steps before your place is still open (work on a quest
  -- in your log): go back to it rather than on into the next chapter.
  if open and not sideIndex and (not mainIndex or steps[mainIndex].section ~= fromSection) and not Q.backToOpen then
    resumeAt, Q.backToOpen = open, true
    plan()
    Q.backToOpen = nil
    return
  end
  -- A ready hand-in of this chapter whose NPC you stand beside comes first: hand it in now rather
  -- than carry its items to the next camp and back (Goes Down Smooth at Zizplink, 2026-12-06).
  if mainIndex and not sideIndex and x and y and steps[mainIndex].step.type ~= "turnin" then
    local section = steps[mainIndex].section
    for i, row in ipairs(steps) do
      local s = row.step
      if row.section == section and i ~= mainIndex and s.type == "turnin" and row.state == "pending"
          and not row.waitingForPickup and not s.sticky and not row.sticky then
        local entry = log[s.quest]
        if entry and entry.ready and not turnedIn[s.quest] and s.map == map then
          local _, distance = Q.vector(s, map, x, y)
          if distance and distance <= READY_HERE then
            mainIndex = i
            break
          end
        end
      end
    end
  end
  index, missed, ready = sideIndex or mainIndex, newMissed, newReady
  if mainIndex then selected = steps[mainIndex].section; lastMain = selected end
  if place.wait then
    -- the quest log is still arriving: stay on the step you left off on
    local want = findRow(place.wait.step, place.wait.shapes)
    local row = want and steps[want]
    if row and not (row.step.quest and turnedIn[row.step.quest]) and not sideHidden(row.section) then index = want end
  elseif not mainIndex and chainChapter and chainChapter() then
    return
  end
  savePlace()
end

-- calculate(): the plan now. An update still being planned in slices is dropped (this plan reads the
-- same game state) and its follow-up work runs after this one.
local syncDepth = 0 -- inside a plan run whole (calcSoon then plans whole too)
local function calculate()
  if job and coroutine.running() ~= job then
    local tail = jobTail
    job, jobTail = nil, nil
    syncDepth = syncDepth + 1
    plan()
    Q.finishUpdate(tail)
    syncDepth = syncDepth - 1
    ns.after(0, function() if ns.questRefresh then ns.questRefresh() end end)
    return
  end
  if job then plan(); return end
  syncDepth = syncDepth + 1
  plan()
  syncDepth = syncDepth - 1
end

-- calcSoon(): the plan after a click or a lone event (a guide picked, a boss down, the flight map,
-- the hearthstone bound) in slices like the quest events, so it never costs one frame 25-60 ms.
-- Inside a plan (a chapter chaining on, resumeLocal after an update) it plans there and then.
local function calcSoon()
  if syncDepth > 0 or (job and coroutine.running() == job) then calculate(); return end
  Q.replan(nil, true)
end

-- Sticky goals (`sticky = true`) the route has passed in the current step's section and that
-- aren't done yet: they show under the current step until they finish or the section ends. So does
-- a bag check (`keepFor`) you're past without the item, e.g. when you joined the chapter midway.
function Q.stickies()
  local result = {}
  local i = review or index
  local row = i and steps[i]
  if not row then return result end
  for n = 1, i - 1 do
    local other = steps[n]
    if other.section == row.section and ((other.step.sticky or other.sticky) and other.state == "pending"
        or other.step.keepFor and (other.state == "pending" or other.state == "deferred")) then
      result[#result + 1] = other
    end
  end
  return result
end

-- Seconds until the Hearthstone is ready: 0 = ready, nil = the client doesn't say.
function Q.itemCooldown(item)
  local start, duration = try(C_Item and C_Item.GetItemCooldown, item)
  if type(start) ~= "number" then start, duration = try(GetItemCooldown, item) end
  if type(start) ~= "number" or type(duration) ~= "number" then return end
  return start, duration
end

-- Train steps finish on their own: a class trainer visited at that level or later (QuestGuide.lua
-- calls Q.trainerVisited at TRAINER_CLOSED), or a spellbook that already holds every spell the
-- trainer visits up to that level list (Window.lua's ns.knownSpells / ns.spellLearned). The
-- spellbook is read at most every 2 s.
local trainedAt = 0
local trainRead = { at = -10, results = {} }
function Q.trainerVisited(at)
  at = tonumber(at) or level or 0
  if at > trainedAt then trainedAt = at end
end

-- The trainer visit a train step stands for: the latest one at or below its level (a class
-- with nothing new at that level still has the earlier visit to catch up on), else the next.
function Q.trainVisit(step)
  local want = tonumber(step and step.level) or level
  if not want or type(ns.trainVisits) ~= "function" or not ns.D then return end
  local ok, visits = pcall(ns.trainVisits)
  if not ok or type(visits) ~= "table" then return end
  local best, after
  for _, visit in ipairs(visits) do
    local l = tonumber(visit.level)
    if l and l <= want and (not best or l > best.level) then best = visit end
    if l and l > want and (not after or l < after.level) then after = visit end
  end
  return best or after
end

-- The step's title: "Level 4 spells", named after the visit it stands for.
function Q.trainTitle(step)
  local visit = Q.trainVisit(step)
  local l = visit and visit.level or tonumber(step and step.level)
  return l and ("Level " .. l .. " spells") or nil
end

function Q.trainedFor(want)
  want = tonumber(want) or level
  if not want or not level or level < want then return false end
  if trainedAt >= want then return true end
  if type(ns.trainVisits) ~= "function" or type(ns.knownSpells) ~= "function"
      or type(ns.spellLearned) ~= "function" then
    return nil
  end
  local now = (type(GetTime) == "function" and GetTime()) or 0
  if now - trainRead.at >= 2 or trainRead.level ~= level then
    -- one spellbook read every 2 s, shared by every train row of the pass
    local ok, visits = pcall(ns.trainVisits)
    local okBook, known = pcall(ns.knownSpells)
    trainRead.at, trainRead.level, trainRead.results = now, level, {}
    trainRead.visits = ok and type(visits) == "table" and visits or nil
    trainRead.known = okBook and known or nil
  end
  local cached = trainRead.results[want]
  if cached ~= nil then return cached end
  local result
  if trainRead.visits and trainRead.known then
    result = true
    for _, visit in ipairs(trainRead.visits) do
      if (tonumber(visit.level) or 99) <= want then
        for _, spell in ipairs(visit.spells or {}) do
          -- a spell from a book or a class quest is nothing a trainer visit can finish
          if not ns.spellSource(spell) and ns.spellLearned(trainRead.known, spell) ~= true then result = false end
        end
      end
    end
  end
  -- false = not yet, or the spellbook can't tell (a class trainer visit still finishes it)
  trainRead.results[want] = result == true
  return result == true
end

function Q.hearthCooldown()
  local start, duration = Q.itemCooldown(6948)
  if not start then return end
  if start <= 0 or duration <= 0 then return 0 end
  return math.max(0, start + duration - GetTime())
end

-- The flight the current Fly step wants. A Fly step sits at the destination's flight master,
-- so it stays current until you land there.
function Q.flightStep()
  local row = not review and index and steps[index]
  if row and row.step.type == "fly" and row.step.flight and not Q.inFlight() then return row.step end
end

local function activeGoal(row, entry)
  local kind = row.step.type
  return entry and (row.state == "pending" or row.state == "deferred")
    and ((kind == "complete" and not entry.ready) or (kind == "turnin" and entry.ready))
end

local function hasSectionWork(section, map)
  for _, row in ipairs(steps) do
    local s = row.step
    if row.section == section and (row.state == "pending" or row.state == "deferred") and s.quest and not row.grey
        and (not map or not s.map or s.map == map)
        and (log[s.quest] or (s.type == "accept" and level >= (s.min or 1) and prerequisitesMet(s))) then
      return true
    end
  end
end

local function activeStep(section, localMap)
  local map = localMap or Q.position()
  local best, score
  -- Passing through the zone of a chapter you've outleveled (a ship into Theramore at 48 with the
  -- 40-41 Dustwallow chapter's Mirefin heads still in the log, 2026-12-13) doesn't take you off the
  -- chapter you follow while it has work left.
  local holding = localMap and selected and not selected.side and hasSectionWork(selected)
  for i, row in ipairs(steps) do
    local s = row.step
    local entry = s.quest and log[s.quest]
    -- Automatic zone catch-up should not start an outleveled alternate. An
    -- alternate already being followed and manual resume still use its active quests.
    local outleveledAlternate = row.section ~= selected and level > row.section.levels[2]
      and (row.section.alternate or holding)
    if not row.section.side and not (localMap and row.away) and (not section or row.section == section) and activeGoal(row, entry)
        and (not localMap or (not outleveledAlternate and (row.section.zone == map or row.section == selected)
          and (not s.map or s.map == map)
          and (entry.ready or #entry.objectives > 0))) then
      -- A guide that fits your level wins: the 31-34 Hillsbrad guide works Arathi quests too, and
      -- a later Arathi guide (39-40) must not take over at login just because it sits in that zone.
      local rank = (map and s.map == map and 4 or 0)
        + (map and row.section.zone == map and 2 or 0) + (row.section == selected and 1 or 0)
        + (localMap and levelFits(row.section) and 8 or 0)
      if not score or rank > score then best, score = i, rank end
    end
  end
  return best
end


-- A leveling chapter (not an alternate) whose zone you stand inside although the client
-- names another map, with work left (see chooseSection): one with quests in your log first,
-- then one that fits your level.
local function containingSection(map, x, y)
  if not (Q.onMap and x) then return end
  local inLog = {}
  for _, row in ipairs(steps) do
    if row.step.quest and log[row.step.quest] and row.state ~= "done" and not row.away then inLog[row.section] = true end
  end
  local best, bestScore
  for _, section in ipairs(sections) do
    if not section.side and not section.alternate and not section.manual and section.zone ~= map
        and (inLog[section] or (level >= section.levels[1] - 1 and level <= section.levels[2]))
        and select(3, Q.onMap(section.zone, map, x, y)) and hasSectionWork(section) then
      local score = (inLog[section] and 2 or 0) + (levelFits(section) and 1 or 0)
      if not bestScore or score > bestScore then best, bestScore = section, score end
    end
  end
  return best
end

local function alternateMap(map)
  for _, section in ipairs(sections) do
    if section.alternate and not section.side and section.zone == map then return true end
  end
end

local function localSection(map)
  local early
  local _, x, y = Q.position()
  for _, section in ipairs(sections) do
    if not section.side and not section.manual and section.zone == map and level <= section.levels[2]
        and hasSectionWork(section, map)
        and not (section.alternate and containingSection(map, x, y)) then
      if levelFits(section) then return section end
      -- The first pickups can open before the section's recommended level, but only a level
      -- ahead: a zone visited twice (Duskwood at 24 and 30, Hillsbrad at 23 and 30) must not
      -- pull a level 28 into its later chapter past the route's own next section.
      if level + 1 >= section.levels[1] then early = early or section end
    end
  end
  return early
end

-- A chapter you haven't started (none of its pickups in your log or turned in) is joined at its first
-- open step on the map of the step you'd go to, not at a quest you carry into it from an earlier chapter:
-- landing in Gadgetzan with The Sunken Temple in the log opened the Tanaris chapter at that hand-in
-- and passed the pickups before it, the two WANTED posters among them (Michael, 2026-12-13).
-- A chapter you've started keeps the usual catch-up (its active quest).
local function freshStart(i)
  local section, map = steps[i].section, steps[i].step.map
  if section.side then return i end
  local first
  for j, row in ipairs(steps) do
    if row.section == section then
      local s = row.step
      if s.type == "accept" and s.quest and (log[s.quest] or turnedIn[s.quest]) then return i end
      if not first and j < i and row.state == "pending" and (not s.map or s.map == map) then first = j end
    end
  end
  return first or i
end

-- Catching up to a quest you're working on starts at the stop where you took it, when that stop is
-- on the same map and only a few steps back: the pickups the route gives on the same visit stay on
-- it. Resuming Slay the Spitelash at Talrendis Point passed Berdun's Home on the Range and Gettin'
-- Buzzed and Keldara's escort, all given at the same camp before the Spitelash camp (Michael,
-- 2026-12-19). A pickup further back, or on another map, stays passed as before.
Q.VISIT_ROWS = 24
local function visitStart(i)
  local row = steps[i]
  local s, section = row.step, row.section
  if section.side or not s.quest or s.type == "accept" then return i end
  local map = s.map or section.zone
  local open = false -- a pickup of this stop you haven't taken
  for j = i - 1, math.max(1, i - Q.VISIT_ROWS), -1 do
    local other = steps[j]
    if other.section ~= section then return i end
    local o = other.step
    if o.map and o.map ~= map then return i end
    if o.type == "accept" and o.quest == s.quest then return open and j or i end
    if o.type == "accept" and o.quest and not log[o.quest] and not turnedIn[o.quest] then open = true end
  end
  return i
end

local function followFrom(i)
  selected, resumeAt, review, history = steps[i].section, i, nil, {}
  Q.returnKey = nil
  calcSoon()
end

local function followSection(section)
  selected, resumeAt, review, history = section, nil, nil, {}
  Q.returnKey = nil
  calcSoon()
end

-- The chapter after one that just ended, by the route rather than by level alone (Michael plays a
-- zone's chapters from the start even when outleveled: the Riverglades' Farholde chapter at 43 goes
-- on to Sunnyglade, 40-46). Chapters you have outleveled by more than 3 or with no work left drop out.
-- 1. The first `suggest` not yet done, when you're no more than two levels under it (Farholde ->
--    Sunnyglade). A done one is passed over; one still too high for you stops the list.
-- 2. Else the main route where it is at your level: an alternate rejoins it wherever it fits (an
--    alternate sits at the end of the chapter list, not at its place in the route); a main chapter
--    only goes forward. A first suggestion still too high for you never slides to a later one on
--    another continent (Loch Modan at 17 goes to Westfall, not Ashenvale).
-- 3. Else the first later suggestion you're no more than two levels under.
local function nextChapter(section)
  local function open(s)
    return s and s ~= section and not s.side and level <= s.levels[2] + 3 and hasSectionWork(s)
  end
  local candidates = {}
  for _, id in ipairs(section.suggest or {}) do
    local s = sectionsById[id]
    if s and s ~= section and not s.side and level <= s.levels[2] + 3 then
      local near = level + 2 >= s.levels[1]
      if hasSectionWork(s) then
        if near and #candidates == 0 then return s end
        candidates[#candidates + 1] = s
      elseif not near then
        candidates[#candidates + 1] = s -- still above you (its quests not open yet): the main route first
      end
    end
  end
  local after = section.alternate
  for _, s in ipairs(sections) do
    if after and not s.alternate and not s.manual and levelFits(s) and open(s) then return s end
    if s == section then after = true end
  end
  for _, s in ipairs(candidates) do
    if level + 2 >= s.levels[1] and open(s) then return s end
  end
end
Q.nextChapter = nextChapter

-- The chapter you were playing has no step left (an alternate such as Farholde ends there; the main
-- route walks on by itself): follow the next one at once, no click. Not while you look back at a
-- step, outside normal guidance, at 60, or while a step of the chapter waits (a start item, a skill).
local chaining
chainChapter = function()
  local ended = selected
  -- (At 60 the leveling route is over: its end card stays.)
  if chaining or review or not ended or ended.side or lastMain ~= ended or level >= 60
      or Q.guidanceMode() ~= "normal" then return end
  for _, row in ipairs(steps) do
    if row.section == ended and row.state == "blocked" then return end
  end
  local nextSection = nextChapter(ended)
  if not nextSection then return end
  chaining, lastMain = true, nil
  local i = activeStep(nextSection)
  -- Start at the chapter's first open step, not at a quest you already carry into it: the Tanaris
  -- chapter began at the Sunken Temple turn-in (pos 6) and passed the Gadgetzan pickups before it,
  -- the WANTED posters among them (Michael, 2026-12-13).
  if i then i = freshStart(i) end
  if i then followFrom(i) else followSection(nextSection) end
  chaining = nil
  ns.sayAs("quests", Q.plain(ended.title .. " is done: on to " .. nextSection.title .. "."))
  return true
end

-- Does the quest log hold what it held when this place was saved? Every quest it had is there (or handed
-- in since) with its objectives. A place saved by an older Codex names no quests: any log will do.
function place.logArrived(saved)
  if type(saved.log) ~= "table" then
    local id = type(saved.step) == "table" and saved.step.quest
    return next(log) ~= nil or (id and turnedIn[id]) and true or false -- (a finished step is nothing to hold)
  end
  for id, count in pairs(saved.log) do
    local entry = log[id]
    if not entry and not turnedIn[id] then return false end
    if entry and type(count) == "number" and #(entry.objectives or {}) < count then return false end
  end
  return true
end

-- Back to a saved place (see savePlace). A step the game has since finished passes as usual, and a
-- place the route no longer has (an update removed the chapter) is dropped.
function place.apply(saved)
  local shapes = type(saved.shapes) == "table" and saved.shapes or {}
  local byKey, sameShape = {}, {}
  for _, row in ipairs(steps) do byKey[row.key] = row end
  for id, shape in pairs(shapes) do
    local section = sectionsById[id]
    sameShape[id] = section and sectionShape(section) == shape or false
  end
  for key, value in pairs(type(saved.visited) == "table" and saved.visited or {}) do
    local row = type(key) == "string" and byKey[key]
    if row and (value == true or value == "alreadyThere") and (row.step.quest or sameShape[row.section.id]) then
      visited[key] = value
    end
  end
  local section = type(saved.section) == "string" and sectionsById[saved.section]
  -- (a chapter you finished just before a /reload still goes on to the next one)
  if section and not section.side and not sideHidden(section) then selected, lastMain = section, section end
  local r = findRow(saved.resume, shapes)
  if r and not steps[r].section.side then resumeAt = r end
  local side = type(saved.side) == "table" and type(saved.side.id) == "string" and sectionsById[saved.side.id]
  if side and side.side and not sideHidden(side) and not Q.guideMinimum(side) then
    sideSection, sideHistory, sideSkips = side, {}, {}
    sidePrepare = saved.side.prepare == true
    prepDetour = saved.side.prep == true or nil
    sideFrom = tonumber(saved.side.from) or PHASE.prepare
    sideResumeAt = findRow(saved.side.resume, shapes) or 0
  end
  if not (selected or sideSection) then place.wait = nil; return end
  -- the step zone catch-up was going to take you back to (see plan)
  local back = type(saved.back) == "string" and byKey[saved.back]
  if back and (back.step.quest or sameShape[back.section.id]) then Q.returnKey = saved.back end
  calculate()
  -- Session state that wasn't saved can leave the guide on another step: start from the saved one.
  local want = findRow(saved.step, shapes)
  local row = want and steps[want]
  if row and want ~= index and row.state ~= "done" and row.state ~= "filtered" then
    if row.section.side then
      if row.section == sideSection then sideResumeAt = want end
    else
      selected, resumeAt = row.section, want
    end
    calculate()
  end
  -- The step you were looking at, unless the game has finished it since.
  local look = index and findRow(saved.look, shapes)
  if look and look ~= index and not sideHidden(steps[look].section) and steps[look].state ~= "filtered"
      and not gameDone(steps[look].step) then
    review = look
  end
  if index then
    place.hold = true
    place.note = "restored " .. tostring(type(saved.step) == "table" and saved.step.key) .. " -> " .. steps[index].key
  elseif not place.wait then
    selected, resumeAt = nil, nil
    leaveSide()
  end
end

-- The quest log is here (or you did something in the guide, or it never came): the saved place again,
-- from the start, now that the plan can read your quests.
function place.settle()
  local saved = place.wait
  if not saved then return end
  place.wait, place.hold = nil, false
  leaveSide()
  selected, resumeAt, review, history, index = nil, nil, nil, {}, nil
  Q.returnKey, lastMain = nil, nil
  for key in pairs(visited) do visited[key] = nil end
  place.apply(saved)
end
Q.placeSettle = place.settle
function Q.placeWaiting() return place.wait ~= nil end

local function restorePlace(event)
  if not route then return end
  if place.restored then
    if place.wait and (event == "QUEST_ACCEPTED" or event == "QUEST_TURNED_IN"
        or GetTime() >= place.waitUntil or place.logArrived(place.wait)) then
      place.settle()
    end
    return
  end
  place.restored = true
  local saved = ns.charDB().questPlace
  place.note = "none saved"
  if type(saved) ~= "table" or saved.v ~= 1 then return end
  place.note = "saved step not in the route any more"
  if not place.logArrived(saved) then
    place.wait, place.waitUntil = saved, GetTime() + place.WAIT
    ns.after(place.WAIT + 0.1, function() if place.wait then Q.update(nil, nil, nil, true) end end)
  end
  place.apply(saved)
end

local guidedFlight

function Q.startGuidedFlight()
  if index and not review and not sideSection then guidedFlight = { step = steps[index].step } end
end

-- Where you were when you left each map this session: a short trip (a city, a ride along the border) can
-- move the guide to the other zone's work, and coming back goes on from the step you left instead of
-- catching up all over again (2026-12-24: Westfall to Elwynn and back stayed on Elwynn's chapter, and a
-- pickup you were walking to was passed for an objective further on). Quests taken in the other
-- chapter mean you've moved there; a chapter you pick yourself forgets it all.
Q.leftAt, Q.commits = {}, 0
-- The step you're on, as something to come back to.
function Q.hereNow()
  local row = index and not sideSection and not review and steps[index]
  if not row or row.section.side then return nil end
  return { key = row.key, step = row.step, section = row.section, resume = resumeAt and steps[resumeAt].key or nil,
    commits = Q.commits }
end
-- `was` = the step before this update: the new map can already have moved the plan on.
function Q.rememberLeft(from, was)
  if sideSection or review then return end
  Q.leftAt[from] = was and not gameDone(was.step) and was or Q.hereNow()
end
-- true = the guide is (back) on the step you left this map with
function Q.backHome(map)
  local left = Q.leftAt[map]
  Q.leftAt[map] = nil
  if not left or (left.section ~= selected and left.commits ~= Q.commits) then return false end
  local at, resume
  for i, row in ipairs(steps) do
    if row.key == left.key then at = i end
    if row.key == left.resume then resume = i end
  end
  local row = at and steps[at]
  if not row or sideHidden(row.section) or gameDone(row.step) or visited[row.key] or skipTable()[row.key] then
    return false
  end
  if index ~= at then
    if selected ~= row.section then history = {} end
    selected, resumeAt, Q.returnKey = row.section, resume, nil
    calcSoon()
  end
  return true
end

local function resumeLocal(event, previous, left)
  local map, x, y = Q.position()
  if not (map and x) or Q.inFlight() then return end
  -- Logging in on a restored place: carry on from the step you left off on, wherever you stand.
  -- Later zone changes catch up as usual.
  if place.wait then return end
  if place.hold then
    place.hold, lastZone, checkLocalOnLog = false, map, false
    return
  end
  local changed = map ~= lastZone
  local cameBack = changed and lastZone ~= nil
  if cameBack then Q.rememberLeft(lastZone, left) end
  lastZone = map
  local arrivedByFlight = guidedFlight and guidedFlight.started and guidedFlight.step == previous
  if changed or event == "PLAYER_CONTROL_GAINED" then guidedFlight = nil end
  if not changed and not checkLocalOnLog then return end
  -- The first log update can arrive after the player's position is available.
  checkLocalOnLog = event ~= "QUEST_LOG_UPDATE" or next(log) == nil
  local row = index and steps[index]
  local arrivedByBoat = previous and previous.type == "boat" and previous.skipOn and matches(previous.skipOn, map)
  if cameBack and not (arrivedByBoat or arrivedByFlight or sideSection or review) and Q.backHome(map) then
    checkLocalOnLog = false
    return
  end
  if arrivedByBoat or arrivedByFlight or sideSection or review or (row and ((row.requiredFor and row.step.map == map) or
      (row.step.map == map and row.section.zone ~= map))) then
    checkLocalOnLog = false
    return
  end
  -- Still inside the chapter's own zone (Forever reports the Valley of Bones' south as Shen'dralas,
  -- a 40-46 chapter): a map change there doesn't move you out of a chapter with work left.
  local home = selected and not selected.side and selected.zone ~= map and Q.onMap
    and select(3, Q.onMap(selected.zone, map, x, y)) and hasSectionWork(selected)
  local best = next(log) and activeStep(nil, map)
  if home and (not best or steps[best].section ~= selected) then
    checkLocalOnLog = false
    return
  end
  -- The chapter you follow is in this zone and has work left here: coming back into the zone never
  -- hands you to another chapter of it, even one that fits your level better (Michael, 2026-12-06:
  -- started the Riverglades' Farholde chapter at 44 and a ride along the zone's edge put him on the
  -- Sunnyglade chapter, whose quests were also in his log).
  -- (Not at login: the first pick there is only a guess until the quest log arrives.)
  if cameBack and best and selected and not selected.side and selected.zone == map and steps[best].section ~= selected
      and hasSectionWork(selected, map) then
    checkLocalOnLog = false
    return
  end
  -- Logging in there: the log arrives after the first pick, so move to the chapter you stand in
  -- (only on an alternate's map, where Forever's new areas overlap an older zone).
  if not best and next(log) and not home then
    local inside = alternateMap(map) and containingSection(map, x, y)
    if inside and inside ~= selected then
      checkLocalOnLog = false
      local i = activeStep(inside)
      if i then followFrom(i) else followSection(inside) end
      return
    end
  end
  if best then
    checkLocalOnLog = false
    -- The guide already has a step in that same chapter here, before the active quest: stay on it
    -- (a login in Thelsamar with Grenhild's jar quest in the log jumped past Brock's errands).
    -- Only when that step is past every pickup of the chapter you have taken (your progress there),
    -- so a fresh catch-up start at the chapter's top still goes to the active quest.
    local here = row and not row.section.side and steps[best].section == row.section and index < best
      and (row.step.map == map or (not row.step.map and row.section.zone == map))
    if here then
      for i, r in ipairs(steps) do
        local q = r.step.quest
        if i > index and r.section == row.section and r.step.type == "accept" and q and (log[q] or turnedIn[q]) then
          here = false
          break
        end
      end
    end
    if not here and (not row or steps[best].section ~= row.section) then best = freshStart(best) end
    if best ~= index and not here then
      -- Work further on in the chapter you're on (ready hand-ins where you landed): remember the step
      -- you were on, so the guide comes back to it afterwards (see plan).
      local back = row and not row.section.side and row.section == steps[best].section and index < best
        and row.state == "pending" and row.key
      followFrom(visitStart(best))
      Q.returnKey = back or nil
    end
  elseif changed and (not selected or selected.zone ~= map) then
    local section = localSection(map)
    if section then followSection(section) end
  end
end

-- Known flight paths. The classic client only lists them while the flight map is
-- open, so remember what it showed (charDB, if it loads back). Check the world-map
-- API at startup and after learning a route when Forever has it.
local function flightStore()
  local db = ns.charDB()
  db.questFlights = db.questFlights or {}
  return db.questFlights
end

-- Flight paths a flight map showed you don't have (the client's list of flight paths on Forever
-- names some you never learned, 2026-12-12: Thorium Point): kept so the list can't bring them back.
local function flightsMissing()
  local db = ns.charDB()
  db.questFlightsNo = db.questFlightsNo or {}
  return db.questFlightsNo
end

local flightVersion = 0 -- bumps whenever what we know about flights changes (travel plans cache on it)
local learnedAt, flightMapAt = {}, {} -- the version a flight path was learned at, and a flight map read at
-- `how` says what proved a new one ("learned there", "on Everlook's flight map"), for /codex debug.
local function rememberFlight(name, known, how)
  if knownFlights[name] ~= (known or nil) then
    flightVersion = flightVersion + 1
    learnedAt[name] = known and flightVersion or nil
  end
  local db = ns.charDB()
  db.questFlightsHow = type(db.questFlightsHow) == "table" and db.questFlightsHow or {}
  if not known then
    db.questFlightsHow[name] = nil
  elseif not knownFlights[name] then
    db.questFlightsHow[name] = how
  end
  knownFlights[name] = known or nil
  flightStore()[name] = known or nil
  if known then flightsMissing()[name] = nil end
  if known == false then
    oldFlights[name] = nil
    local old = ns.charDB().questFlightsOld
    if type(old) == "table" then old[name] = nil end
  end
end

-- What QuestTravel.lua plans with: flight points you know, what a flight map you opened said
-- (name -> "CURRENT"/"REACHABLE"/...), whether the client listed your flights, and the version.
function Q.knownFlight(name) return knownFlights[name] == true end
function Q.flightMapFrom(name) return flightLinks[name] end
function Q.flightVersion() return flightVersion end
function Q.flightLearnedAt(name) return learnedAt[name] end
function Q.flightMapAt(name) return flightMapAt[name] end

-- The client's list (C_TaxiMap) only ever takes a flight path away: on Forever it names flight paths
-- you never learned as known (Thorium Point 2026-12-12, Feathermoon and Thalanaar 2026-12-16, every
-- flight point on a fresh character), so a flight path counts as yours only once a flight map showed
-- it or you learned it (NEW_TAXI_PATH at its flight master).
local CONTINENTS = { 1415, 1414 }
local probed, probeCount

-- Flight paths saved before v0.38.23 (2026-12-17): earlier Codex versions saved whatever the client's
-- list named, so a character kept flight paths it never learned (Aerie Peak to a player who rode in
-- from Refuge Pointe: "Fly to Aerie Peak" until a flight map was opened right beside it). They only
-- finish a "learn this flight path" step now; flights are planned with what a flight map showed
-- or you learned since. Saves from v0.38.23 on (1, 2) are trusted: v0.38.23 to v0.38.25 also counted
-- a flight map's DISTANT, so one may be wrong, but the first flight map beside it takes that away,
-- while dropping the whole list hid real flight paths (Talonbranch Glade, which Michael does have,
-- 2026-12-24). A list still kept apart is said under THE WAY THERE (Q.flightsUnread).
local FLIGHT_TRUST = 2
local function moveOldFlights()
  local db = ns.charDB()
  if db.questFlightsTrusted == FLIGHT_TRUST or db.questFlightsTrusted == 1 then
    db.questFlightsTrusted = FLIGHT_TRUST
    return
  end
  db.questFlightsOld = type(db.questFlightsOld) == "table" and db.questFlightsOld or {}
  for name, known in pairs(flightStore()) do
    if known == true then db.questFlightsOld[name] = true end
  end
  db.questFlights, db.questFlightMaps, db.questFlightsTrusted = {}, nil, FLIGHT_TRUST
end

function Q.oldFlight(name) return oldFlights[name] == true and not knownFlights[name] end

local function probeFlights()
  probed = true
  moveOldFlights()
  local db = ns.charDB()
  for name in pairs(type(db.questFlightsOld) == "table" and db.questFlightsOld or {}) do
    if not flightsMissing()[name] then oldFlights[name] = true end
  end
  for name in pairs(flightStore()) do knownFlights[name] = true end
  flightVersion = flightVersion + 1
  local api = C_TaxiMap and C_TaxiMap.GetTaxiNodesForMap
  if type(api) ~= "function" then return end
  probeCount = 0
  for _, map in ipairs(CONTINENTS) do
    local nodes = try(api, map)
    for _, node in ipairs(type(nodes) == "table" and nodes or {}) do
      if type(node) == "table" and type(node.name) == "string" then
        probeCount = probeCount + 1
        if node.isUndiscovered == true then rememberFlight(ns.enTaxi(node.name), false) end
      end
    end
  end
end

function Q.flightDebug()
  local n = 0
  for _ in pairs(knownFlights) do n = n + 1 end
  local old = 0
  for name in pairs(oldFlights) do if not knownFlights[name] then old = old + 1 end end
  return n, probeCount, old
end

-- What proved a flight path yours (nil: it isn't, or it was saved before this was kept).
function Q.flightProof(name)
  local how = ns.charDB().questFlightsHow
  return knownFlights[name] and type(how) == "table" and how[name] or nil
end

-- How many flight points the client's list named (for /codex debug; not trusted as known).
function Q.flightsListed() return (probeCount or 0) > 0 end

-- The continents you opened a flight map on (kept per character): it shows every flight path you
-- have there, so what it leaves out you don't have.
function Q.flightMapContinents()
  local db = ns.charDB()
  db.questFlightMaps = type(db.questFlightMaps) == "table" and db.questFlightMaps or {}
  return db.questFlightMaps
end

local function readStartItems()
  local changed = false
  for item, hadItem in pairs(startItems) do
    local hasItem = Q.itemCount(item) > 0
    if hasItem ~= hadItem then
      startItems[item], changed = hasItem, true
    end
  end
  -- collect and buy steps count their items: any change can finish one
  for item, had in pairs(collectItems) do
    local count = Q.itemCount(item)
    if count ~= had then
      collectItems[item], changed = count, true
    end
  end
  return changed
end

function Q.bagsChanged()
  if not readStartItems() then return false end
  calcSoon()
  return true
end

-- The same check spread out (2026-12-10: 155 GetItemCount calls at every bag change, ~4 ms, and a
-- vendor visit sends one per sale): Q.BAG_DELAY after the first of a burst, then Q.BAG_CHUNK items
-- a frame. onDone(changed) once the walk ends; a bag change during the walk walks again after it.
-- tests/run.py sets BAG_DELAY 0 (at once, as before).
Q.BAG_DELAY, Q.BAG_CHUNK = 0.2, 40
local bagWalk, bagKeys, bagKeysFor = nil, nil, nil
local function bagItemKeys()
  if bagKeysFor ~= collectItems or bagKeys.starts ~= startItems then
    bagKeys, bagKeysFor = { starts = startItems }, collectItems
    for item in pairs(startItems) do bagKeys[#bagKeys + 1] = item end
    bagKeys.nStart = #bagKeys
    for item in pairs(collectItems) do bagKeys[#bagKeys + 1] = item end
  end
  return bagKeys
end
function Q.bagsChangedSoon(onDone)
  if (tonumber(Q.BAG_DELAY) or 0) <= 0 or not ns.after then onDone(Q.bagsChanged()); return end
  if bagWalk then bagWalk.onDone = onDone; if bagWalk.started then bagWalk.again = true end; return end
  local w = { onDone = onDone, i = 0, changed = false }
  bagWalk = w
  local step
  step = function()
    if bagWalk ~= w then return end
    w.started = true
    local keys = bagItemKeys()
    if w.keys ~= keys then w.keys, w.i = keys, 0 end
    local stop = math.min(#keys, w.i + (tonumber(Q.BAG_CHUNK) or 40))
    for k = w.i + 1, stop do
      local item = keys[k]
      if k <= keys.nStart then
        local had = startItems[item]
        if had ~= nil then
          local hasItem = Q.itemCount(item) > 0
          if hasItem ~= had then startItems[item], w.changed = hasItem, true end
        end
      else
        local had = collectItems[item]
        if had ~= nil then
          local count = Q.itemCount(item)
          if count ~= had then collectItems[item], w.changed = count, true end
        end
      end
    end
    w.i = stop
    if stop < #keys then ns.after(0, step); return end
    if w.again then
      -- the bags changed while it walked: once more from the start (what changed stays changed)
      w.again, w.i = nil, 0
      ns.after(0, step)
      return
    end
    bagWalk = nil
    if w.changed then calcSoon() end
    w.onDone(w.changed)
  end
  ns.after(Q.BAG_DELAY, step)
end

function Q.guidanceMode()
  local db = ns.db()
  if db.noQuestGuide then return "off" end
  return db.questPrepOnly and "prep" or "normal"
end

Q.GUIDANCE_LABELS = { "Leveling and Prep", "Prep only", "Off" }
Q.GUIDANCE_TIPS = {
  "Follow Codex leveling routes and start Prep guides.",
  "Open the step window only when you start a Prep guide. Use another addon for leveling.",
  "Browse route previews and checklists without live Codex guidance.",
}

function Q.guidanceIndex()
  local mode = Q.guidanceMode()
  return mode == "normal" and 1 or mode == "prep" and 2 or 3
end

function Q.guideEnabled()
  local mode = Q.guidanceMode()
  return mode == "normal" or (mode == "prep" and prepDetour == true)
end

-- Guide packs from API version 2 use Codex's quest and travel automation; a version 1 pack's guides
-- leave it to the pack (TrepGuides does its own, and steps aside when this says Codex does it).
function Q.questAutomationAllowed()
  return Q.guidanceMode() == "normal" and not (sideSection and sideSection.pack and not sideSection.packAutomation)
end

function Q.followingPrep(section) return prepDetour == true and sideSection == section end

-- What a quest event changes besides the recalculation (cheap, so a deferred event keeps it).
Q.failedSeen = {} -- quests the log called failed (the log may drop one before QUEST_REMOVED names it)
Q.retake = {} -- quests that failed and were abandoned this session
function Q.failed(step)
  local entry = step and step.quest and log[step.quest]
  return entry and entry.failed and true or false
end
function Q.noteEvent(event, id)
  -- A repeatable quest (a reputation guide's hand-in) can be taken again: it never counts as done.
  if event == "QUEST_TURNED_IN" and id and not Q.repeatable[id] then liveDone[id] = true end
  -- A handed-in quest has left the log, whatever the client still lists before QUEST_REMOVED: the
  -- update after the turn-in's burst then reads the same log and needn't plan the route again.
  if event == "QUEST_TURNED_IN" and id then removed[id] = true end
  if event == "QUEST_REMOVED" and id then
    removed[id] = true
    -- a failed quest you abandoned is there to take again: its pickup comes back (markPassed, catchup)
    if Q.failedSeen[id] and not liveDone[id] then Q.retake[id] = true end
    Q.failedSeen[id] = nil
    for _, row in ipairs(steps) do
      if row.step.quest == id then visited[row.key] = nil end
    end
  end
  if event == "QUEST_ACCEPTED" and id then removed[id], Q.failedSeen[id], Q.retake[id] = nil, nil, nil end
  if event == "QUEST_ACCEPTED" and id and selected then
    for _, row in ipairs(Q.acceptRowsByQuest and Q.acceptRowsByQuest[id] or EMPTY) do
      if row.section == selected then Q.commits = Q.commits + 1; break end
    end
  end
end

-- A turn-in fires QUEST_TURNED_IN, QUEST_REMOVED and two or three QUEST_LOG_UPDATEs in one
-- frame, and every full update reads the log and recalculates the route: a hitch. Within
-- Q.BURST of a turn-in's update, Q.burst keeps the event's bookkeeping and runs one update later.
-- Other log updates still run at once (an objective that moves on shows straight away).
-- What the route reads from the quest log: the quests held, ready, and each objective's finished flag
-- (not its count), plus your level.
function Q.logSignature(entries, lvl)
  local ids = {}
  for id in pairs(entries) do ids[#ids + 1] = id end
  table.sort(ids)
  local parts = { tostring(lvl) }
  for _, id in ipairs(ids) do
    local e = entries[id]
    local flags = {}
    for i, o in ipairs(e.objectives or {}) do flags[i] = (o.finished == true or o.finished == 1) and "1" or "0" end
    parts[#parts + 1] = id .. (e.ready and "r" or "") .. (e.failed and "f" or "") .. (e.readyKnown and "k" or "") .. table.concat(flags)
  end
  return table.concat(parts, ",")
end
-- A quest log update can skip the route: the log reads as it did at the last full update, you're on the
-- map that update saw, no catch-up waits for the log, and the step isn't one that bags or XP finish.
local BAG_STEPS = { collect = true, buy = true, grind = true }
function Q.canSkipLog(sig)
  if not Q.fullSig or sig ~= Q.fullSig or checkLocalOnLog or not route then return false end
  local map = Q.position()
  if map ~= lastZone then return false end
  local row = index and steps[index]
  if row and BAG_STEPS[row.step.type] then return false end
  -- the client's list of turned-in quests grew (it can arrive after the first log updates at login)
  if Q.completedN then
    local ids = try(C_QuestLog and C_QuestLog.GetAllCompletedQuestIDs)
    if type(ids) == "table" and #ids ~= Q.completedN then return false end
  end
  return true
end
Q.BURST = 0.3
local lastFull, trailing
function Q.burst(event, id, run)
  local now = GetTime()
  if not (lastFull and now - lastFull < Q.BURST) then return false end
  if event ~= "QUEST_REMOVED" and event ~= "QUEST_LOG_UPDATE" then return false end
  Q.noteEvent(event, id)
  if not trailing then
    trailing = true
    ns.after(lastFull + Q.BURST - now + 0.01, function() trailing = false; run() end)
  end
  return true
end

local update
-- While the hitch recorder runs (/codex perf) the update's own part (the log and completed reads,
-- the first slice) is timed as "quest update" next to the timers.
function Q.update(...)
  local P = ns.perf
  if P and P.on() then return P.timed("Quest update", update, ...) end
  return update(...)
end
update = function(event, id, newLevel, soon)
  if event == "PLAYER_LEAVING_WORLD" then inWorld = false; if not job then savePlace() end; return end
  if event == "PLAYER_ENTERING_WORLD" then inWorld = true end
  if event == "QUEST_TURNED_IN" then lastFull = GetTime() end
  if not route then buildRoute() end
  if not probed or event == "NEW_TAXI_PATH" then probeFlights() end
  -- A flight path learned at the current Fly or flight path step's flight master: that one, even
  -- when the client has no list of your flight paths to read it from.
  if event == "NEW_TAXI_PATH" then
    local row = not review and index and steps[index]
    local s = row and row.step
    if s and (s.type == "fly" or s.type == "getfp") and s.flight and not knownFlights[s.flight] then
      local _, d = Q.vector(s, Q.position())
      if d and d <= RADIUS * 2 then rememberFlight(s.flight, true, "learned there") end
    end
    -- else the flight master you stand by (the client's list can't be trusted to say which)
    local map, x, y = Q.position()
    local near = Q.flightNodeNear and Q.flightNodeNear(map, x, y, 80)
    if near and not knownFlights[near] then rememberFlight(near, true, "learned there") end
  end
  level = newLevel or UnitLevel("player") or 1
  Q.noteEvent(event, id)
  -- A step you're looking at (Back, or picked in the route list) that the game now finishes
  -- (Smeed hands you Kodo Roundup) moves the look on to the next thing to do in its guide.
  local looking = review and steps[review]
  local openLook = looking and looking.state ~= "done" and looking.key
  rawLog = Q.readLog(removed, questNames)
  for held, entry in pairs(rawLog) do
    if entry.failed then Q.failedSeen[held] = true end
  end
  log = sameQuestView(rawLog)
  -- The game sends QUEST_LOG_UPDATE many times a minute (every kill that counts for a quest, loot,
  -- party members' progress). A kill moving "Wolves slain: 4/8" to 5/8 changes nothing the route
  -- reads (which quests you hold, which are ready, which objectives are finished), so recalculating
  -- the whole route there was a 20-50 ms hitch on every kill. Only the step window's counts redraw.
  local sig = Q.logSignature(log, level)
  if event == "QUEST_LOG_UPDATE" and Q.canSkipLog(sig) then
    errandReadiness()
    Q.logSkips = (Q.logSkips or 0) + 1
    return
  end
  -- A newer update replaces one still being planned: the game state it read is out of date, and
  -- its follow-up work (resumeLocal, the review moves, the dungeon check) joins this one's.
  local tail = jobTail or { turned = {}, since = GetTime() }
  job, jobTail = nil, nil
  Q.fullSig = sig
  if not event or event == "PLAYER_ENTERING_WORLD" or event == "QUEST_QUERY_COMPLETE" then freshFlags = true end
  readCompleted()
  readStartItems()
  restorePlace(event)
  if Q.guidanceMode() ~= "prep" or not selected then chooseSection() end
  tail.previous = tail.previous or (index and steps[index].step) or nil
  tail.left = tail.left or Q.hereNow()
  tail.openLook = tail.openLook or openLook or nil
  if not event or event == "PLAYER_ENTERING_WORLD" or event == "ZONE_CHANGED_NEW_AREA" or event == "QUEST_LOG_UPDATE"
      or event == "QUEST_QUERY_COMPLETE" or event == "PLAYER_CONTROL_GAINED" then
    tail.resume = tail.resume or event or "none"
  end
  if event == "QUEST_TURNED_IN" and id then tail.turned[id] = true end
  if event == "PLAYER_ENTERING_WORLD" or event == "ZONE_CHANGED_NEW_AREA" then tail.dungeon = true end
  if place.dungeon and not place.wait then tail.dungeon, place.dungeon = true, nil end
  Q.replan(tail, soon or Q.SLICED[event])
end

-- What an update does after its plan: catch up to where you stand, move a look the game finished on.
function Q.finishUpdate(tail)
  if not tail then return end
  if tail.resume and Q.guidanceMode() == "normal" then
    resumeLocal(tail.resume ~= "none" and tail.resume or nil, tail.previous, tail.left)
  end
  if review then
    local row = steps[review]
    if row.step.quest and tail.turned[row.step.quest] then review = nil end
  end
  if tail.openLook and review and steps[review].key == tail.openLook and steps[review].state == "done" then
    local row, i = steps[review], review + 1
    while steps[i] and steps[i].section == row.section and steps[i].state ~= "pending" do i = i + 1 end
    review = steps[i] and steps[i].section == row.section and i ~= index and i or nil
  end
  -- Looking back at a finished step while the route moves on without it: the look ends, so the window
  -- doesn't stay on a step you did long ago.
  local was = review and tail.previous
  if was and index and steps[index].step ~= was and steps[review].state == "done"
      and not (ns.partyHelping and ns.partyHelping()) then
    review = nil
  end
  if tail.dungeon then
    -- (a login inside a dungeon: its guide opens once your place is back)
    if place.wait then place.dungeon = true else Q.enteredDungeon() end
  end
  for _, fn in ipairs(tail.after or EMPTY) do fn() end
end

-- Events whose plan runs in slices (the step window waits a few frames for it).
Q.SLICED = { QUEST_ACCEPTED = true, QUEST_TURNED_IN = true, QUEST_LOG_UPDATE = true, QUEST_REMOVED = true,
  PLAYER_LEVEL_UP = true, QUEST_QUERY_COMPLETE = true, ZONE_CHANGED_NEW_AREA = true, PLAYER_ENTERING_WORLD = true,
  NEW_TAXI_PATH = true, TAXIMAP_OPENED = true, HEARTHSTONE_BOUND = true, PLAYER_BIND_CHANGED = true,
  UPDATE_FACTION = true, PLAYER_CONTROL_GAINED = true }

function Q.busy() return job ~= nil end

-- Plan the route, then the tail: in slices when `sliced` and the client has a frame clock, else now.
function Q.replan(tail, sliced)
  tail = tail or { turned = {}, since = GetTime() }
  if job then -- an arrival during a sliced update: that one's tail comes along
    local old = jobTail or {}
    for k, v in pairs(old) do if tail[k] == nil then tail[k] = v end end
    tail.turned = tail.turned or {}
    for qid in pairs(old.turned or EMPTY) do tail.turned[qid] = true end
    tail.since = math.min(tail.since or GetTime(), old.since or GetTime())
    if old.after then
      local list = {}
      for _, fn in ipairs(old.after) do list[#list + 1] = fn end
      for _, fn in ipairs(tail.after or EMPTY) do list[#list + 1] = fn end
      tail.after = list
    end
    job, jobTail = nil, nil
  end
  if not sliced or type(debugprofilestop) ~= "function" or not coroutine or not coroutine.create
      or (GetTime() - (tail.since or GetTime())) > Q.SLICE_WAIT then
    syncDepth = syncDepth + 1
    plan()
    Q.finishUpdate(tail)
    syncDepth = syncDepth - 1
    return
  end
  job, jobTail = coroutine.create(function() plan(); Q.finishUpdate(tail) end), tail
  Q.stepJob()
end

-- Finish a plan still running in slices, now.
function Q.settle()
  if not job then return end
  local keep = Q.SLICE_MS
  Q.SLICE_MS = math.huge
  local ok, err = pcall(Q.stepJob)
  Q.SLICE_MS = keep
  if not ok then error(err, 0) end
end

-- One slice of the plan; the next frame gets the next. At the end the step window redraws.
function Q.stepJob()
  local co = job
  if not co then return end
  -- The budget is per frame: a plan replaced by another in the same frame (the flight map's update,
  -- then the flight paths it lists) leaves the new one only what is left of it.
  local now = GetTime()
  if now ~= sliceFrame then sliceFrame, sliceSpent = now, 0 end
  local start = debugprofilestop()
  jobAt = start - sliceSpent
  local ok, err = coroutine.resume(co)
  sliceSpent = sliceSpent + debugprofilestop() - start
  if job ~= co then return end
  if not ok then
    job, jobTail = nil, nil
    error(debug and debug.traceback and debug.traceback(co, tostring(err)) or err, 0)
  end
  if coroutine.status(co) == "dead" then
    job, jobTail = nil, nil
    Q.plans = (Q.plans or 0) + 1
    -- the redraw next frame: this one has had its slice
    ns.after(0, function()
      if ns.questRefresh then ns.questRefresh() end
      if ns.refreshTab then ns.refreshTab("quests") end
    end)
  else
    ns.after(0, Q.stepJob)
  end
end

local function followDungeon(section)
  if not Q.guideEnabled() or ns.db().noDungeonOpen or dungeonOptOut then return end
  if prepDetour and sideSection ~= section then return end
  if sideSection == section and sideFrom >= PHASE.inside then return end
  local bosses = bossRows[section]
  Q.jump(section, nil, "inside", bosses and bosses[1], prepDetour)
  if sideSection == section then
    ns.sayAs("quests", Q.plain(section.title .. ": the step window follows its guide, boss by boss. Return to leveling takes you back."))
    return true
  end
end

-- Separate wings can share a Map ID. Prefer an explicit wing name or a guide the player
-- already chose. If the client only reports the parent dungeon, a boss event identifies the wing.
function Q.enteredDungeon()
  local name, kind, _, _, _, _, _, instanceID = try(ns.instanceInfo)
  if kind ~= "party" and kind ~= "raid" then inInstance = nil; return end
  local here = (type(instanceID) == "number" and instanceID > 0) and instanceID or name
  if here == inInstance then return end
  inInstance, dungeonOptOut = here, nil
  if here ~= lastInstance then
    bossResults = {}
    if kind == "party" and ns.stats then ns.stats.count("dungeons") end
  end
  lastInstance = here
  if kind == "raid" then
    -- The lockout may arrive after you do: ask for it, then read it again.
    Q.readRaidLock()
    if type(RequestRaidInfo) == "function" then try(RequestRaidInfo) end
    ns.after(3, function() if Q.readRaidLock() then calcSoon() end end)
  end
  if not Q.guideEnabled() or ns.db().noDungeonOpen then return end
  if prepDetour then
    if inDungeon(sideSection) then return followDungeon(sideSection) end
    return
  end
  local subzone = try(ns.subZoneText)
  local candidate, count, followed = nil, 0, nil
  for _, section in ipairs(sections) do
    if section.category == "dungeon" and inDungeon(section) and not sideHidden(section) then
      local wing = section.title:match(": (.+)$")
      if name == section.title or subzone == section.title or (wing and subzone == wing) then
        return followDungeon(section)
      end
      if section == sideSection then followed = section end
      candidate, count = section, count + 1
    end
  end
  if followed or count == 1 then return followDungeon(followed or candidate) end
  if count > 1 and name then
    ns.sayAs("quests", Q.plain(name .. " has multiple guides. Choose your wing in Quests > Dungeons, or begin a boss encounter."))
  end
end

-- Bosses your raid lockout already has down (a second raid night, or a /reload): marked defeated, so
-- the guide opens at the next one. Returns whether anything changed.
function Q.readRaidLock()
  local name, kind, difficulty, _, _, _, _, instanceID = try(ns.instanceInfo)
  if kind ~= "raid" then return false end
  local killed, changed = {}, false
  if type(GetSavedInstanceEncounterInfo) == "function" then
    for i = 1, tonumber((try(GetNumSavedInstances))) or 0 do
      local lock, _, _, _, locked, _, _, _, _, _, encounters = try(GetSavedInstanceInfo, i)
      if ns.enArea(lock) == name and locked then
        for n = 1, tonumber(encounters) or 0 do
          local boss, _, down = try(GetSavedInstanceEncounterInfo, i, n)
          if down == true and type(boss) == "string" then killed[Q.plain(boss):lower()] = true end
        end
      end
    end
  end
  local complete = C_RaidLocks and C_RaidLocks.IsEncounterComplete
  for section, rows in pairs(bossRows) do
    if section.raid and inDungeon(section) then
      for _, row in ipairs(rows) do
        local s = row.step
        if bossResults[row.key] ~= "defeated" and (killed[(s.finishName or s.name):lower()]
            or s.encounter and complete and try(complete, instanceID, s.encounter, difficulty) == true) then
          bossResults[row.key], changed = "defeated", true
        end
      end
    end
  end
  return changed
end

local function dungeonBoss(encounter, name, npc)
  name = ns.enEncounter(name, encounter)
  local wanted = type(name) == "string" and Q.plain(name):lower()
  local _, kind, _, _, _, _, _, instanceID = try(ns.instanceInfo)
  if encounter and kind == "raid" and type(instanceID) == "number" and instanceID > 0 then
    for section, rows in pairs(bossRows) do
      if section.raid and not section.instanceID and raidMaps[section] ~= instanceID then
        for _, row in ipairs(rows) do
          if row.step.encounter == encounter then raidMaps[section] = instanceID end
        end
      end
    end
  end
  local byName
  for section, rows in pairs(bossRows) do
    if inDungeon(section) then
      for _, row in ipairs(rows) do
        local s = row.step
        if encounter and s.encounter == encounter then return row end
        local bossName = s.finishName or s.name:gsub(" %(.*$", "")
        if wanted == bossName:lower() or (npc and s.npc == npc) then byName = row end
      end
    end
  end
  return byName
end

function Q.bossStarted(encounter, name)
  local row = dungeonBoss(encounter, name)
  if not row then return end
  local followed = followDungeon(row.section)
  -- Raid wings can be cleared in any order: turn to the fight that just started.
  if row.section.raid and sideSection == row.section and bossResults[row.key] ~= "defeated" then
    Q.jump(row.section, row)
    if ns.questRefreshSoon then ns.questRefreshSoon() end
    return true
  end
  return followed
end

-- Only a completed encounter counts. BOSS_KILL and ENCOUNTER_END can report the same fight.
function Q.bossDown(encounter, name, npc)
  local row = dungeonBoss(encounter, name, npc)
  if not row or bossResults[row.key] == "defeated" then return false end
  bossResults[row.key] = "defeated"
  if review and steps[review] == row then review = nil end
  if not followDungeon(row.section) then calcSoon() end
  if ns.stats then ns.stats.count("bosses") end
  return true
end

function Q.bossRows(section) return bossRows[section] end

-- Inside a dungeon the step window keeps to the step and the boss tactics (Settings > Keep the
-- step window short in dungeons, `db.noDungeonFocus`): a boss step, any step while you stand in a
-- party instance, and a dungeon guide's inside steps.
function Q.inDungeon(section) return section and inDungeon(section) or false end

function Q.dungeonFocus(row)
  if not row or ns.db().noDungeonFocus then return false end
  if row.step.type == "boss" then return true end
  local _, kind = try(ns.instanceInfo)
  if kind == "party" or kind == "raid" then return true end
  return row.section.category == "dungeon" and row.step.phase == "inside"
end

function Q.bossProgress(section)
  local done, total = 0, 0
  for _, row in ipairs(bossRows[section] or {}) do
    if not row.step.optionalBoss then
      total = total + 1
      if row.state == "done" then done = done + 1 end
    end
  end
  return done, total
end

function Q.current()
  local i = review or index
  return i and steps[i], i
end

-- Where you really are in the route (not a step you went Back to look at), for the party.
function Q.routeRow() return index and steps[index], index end

-- A quest of your route you have turned in.
function Q.turnedIn(id) return turnedIn[id] == true end

function Q.greyPickups() return greyRows end

-- Items any step of your route names (`item`, `items`, `startItem`): the vendor never sells them.
function Q.routeItems() return routeItems end

-- The route's roads and boats: roadTo[toMap][fromMap] = { waypoint, label } (QuestTravel.lua's boats).
function Q.roads() return route and route.roadTo end

-- The route's quest-starting items: item ID -> in your bags (as of the last bag read).
function Q.starterItems() return startItems end

-- A guide's turn-ins: quests turned in out of the quests it turns in (the step bar's tooltip).
function Q.turninProgress(section)
  local total, done, seen = 0, 0, {}
  for _, row in ipairs(steps) do
    local s = row.step
    if row.section == section and s.type == "turnin" and not seen[s.quest] and row.state ~= "filtered" then
      seen[s.quest] = true
      total = total + 1
      if turnedIn[s.quest] then done = done + 1 end
    end
  end
  return done, total
end

-- The step window's completion bar: the section's steps you're past (done, skipped or missed) out
-- of its steps that count for you (not filtered, outleveled or cut from a chain).
-- Resuming in another guide can bypass this section for navigation. Its bypassed steps remain
-- in the total and only count as passed once there's progress on those steps.
-- A guide counts nothing until one of its quest steps is passed: steps the client can finish before
-- you get there (a flight path Forever already lists as known, a lead-in ride skipped because you
-- stand on that map) would otherwise give a fresh level 1 a few percent of guides it hasn't seen.
-- Rows by section and accept rows by quest, rebuilt when the route is (the step window, the guide
-- list and the dungeon button ask for a section's progress many times a refresh: walking every
-- route row for each was most of a refresh).
local function indexRows()
  if Q.indexedSteps == steps and Q.indexedCount == #steps then return end
  local bySection, accepts, at = {}, {}, {}
  for i, row in ipairs(steps) do
    at[row] = i
    local list = bySection[row.section]
    if not list then list = {}; bySection[row.section] = list end
    list[#list + 1] = row
    local q = row.step.type == "accept" and row.step.quest
    if q then
      accepts[q] = accepts[q] or {}
      table.insert(accepts[q], row)
    end
  end
  Q.rowsBySection, Q.acceptRowsByQuest, Q.rowAt = bySection, accepts, at
  Q.indexedSteps, Q.indexedCount = steps, #steps
end
function Q.sectionRows(section)
  indexRows()
  return Q.rowsBySection[section] or {}
end

function Q.stepProgress(section, rows)
  local passed, total, started = 0, 0, false
  for _, row in ipairs(rows or Q.sectionRows(section)) do
    if row.section == section and row.state ~= "filtered" and not row.grey and not row.cut then
      total = total + 1
      if (row.state == "done" or (row.state == "skipped" and not row.levelWait))
        or (row.state == "deferred" and not row.deferredByOtherGuide) then
        passed = passed + 1
        if row.step.quest and not row.pickupMissed then started = true end
      end
    end
  end
  return started and passed or 0, total
end

-- A guide's progress everywhere (the guide list, band headers, the step bar): its steps.
function Q.sectionProgress(section) return Q.stepProgress(section) end

-- "current", "done", "outleveled", "suggested", "later" or "open", with the step counts.
function Q.sectionStatus(section, suggested, rows)
  local done, total = Q.stepProgress(section, rows)
  local lvl = level or 1
  if section == (sideSection or selected) then return "current", done, total end
  if total > 0 and done == total then return "done", done, total end
  if lvl > section.levels[2] then return "outleveled", done, total end
  if suggested and suggested[section] then return "suggested", done, total end
  if lvl < section.levels[1] then return "later", done, total end
  return "open", done, total
end
function Q.rows() return steps, sections, missed, level or UnitLevel("player"), sideSection or selected, ready end
function Q.log(id) return log[id] end
function Q.logEntries() return rawLog end
function Q.incomplete(id)
  local entry = log[id]
  if entry and not entry.ready and not turnedIn[id] then return entry end
end
-- How close counts as "there", by what the arrow leads to (Michael, 2026-12-05: 35 yd felt too wide).
-- npc = a step's NPC, object or spot (the arrow's "Arrived"); goto = a travel stop that finishes when
-- reached; spawn = a nearest-spawn spot (mobs move); leg = a flight master or road gate on the way;
-- point = a looping patrol point; corpse = your corpse (the game revives you within about 40 yd).
-- No kind = the older, wider reach that a Fly/Hearth step and the catch-up checks still use.
Q.ARRIVAL = { npc = 8, goto = 15, spawn = 20, leg = 12, point = 15, corpse = 25 }
function Q.arrived(kind) return kind and Q.ARRIVAL[kind] or RADIUS end
Q.FLY_TOWN = FLY_TOWN

function Q.section(id)
  local section = sectionsById[id]
  return section and not sideHidden(section) and section or nil
end

function Q.relatedGuide()
  local row = Q.current()
  return row and row.step.guide and Q.section(row.step.guide)
end

function Q.guideMinimum(section)
  local minimum = section.minimum or (section.category == "special" and section.levels[1])
  if minimum and (level or UnitLevel("player") or 1) < minimum then return minimum end
end

-- Where a quest sits in its story chain: part, length and the
-- dungeon checklist the chain feeds, if any. Only chains of three or more quests count.
function Q.chainInfo(id)
  if not id then return end
  local first, part = id, 1
  while chainBefore[first] and part < 40 do first, part = chainBefore[first], part + 1 end
  local length, cur, run = part, id, questRun[id]
  while chainAfter[cur] and length < 80 do
    cur, length = chainAfter[cur], length + 1
    run = run or questRun[cur]
  end
  if length < 3 then return end
  return part, length, run and Q.section(run)
end

-- A planned run's quests in your log, and pickups for it you could still take now.
function Q.runReadiness(section)
  local quests = runQuests[section.id]
  if not quests then return 0, 0 end
  local later = {}
  for _, s in ipairs(section.steps) do
    if s.type == "accept" and s.phase and s.phase ~= "prepare" then later[s.quest] = true end
  end
  local inLog, left = 0, 0
  for id in pairs(quests) do
    if log[id] and not turnedIn[id] then inLog = inLog + 1 end
  end
  indexRows()
  for id in pairs(quests) do
    if not log[id] and not turnedIn[id] and not later[id] then
      for _, row in ipairs(Q.acceptRowsByQuest[id] or {}) do
        local s = row.step
        if (s.phase == nil or s.phase == "prepare") and row.state ~= "filtered" and row.state ~= "skipped"
            and (s.phase == "prepare" or (not s.item and not s.startItem)) then
          left = left + 1
          break
        end
      end
    end
  end
  return inLog, left
end

-- Runs you set aside ("Not now" on the dungeon button) stay out of the find-a-group
-- suggestions until you gain Q.RUN_REST_LEVELS levels. Per character; lost SavedVariables only bring them back.
Q.RUN_REST_LEVELS = 2
local function restTable()
  local db = ns.charDB()
  if type(db.questRunRest) ~= "table" then db.questRunRest = {} end
  return db.questRunRest
end
function Q.runRested(id)
  local at = restTable()[id]
  return type(at) == "number" and (level or 0) < at + Q.RUN_REST_LEVELS and at + Q.RUN_REST_LEVELS or nil
end
function Q.restRun(id)
  restTable()[id] = level or UnitLevel("player") or 1
end

-- How well a run fits you now: inside its level range scores best, nearer its middle better,
-- each level past its top costs a lot (an outleveled run sinks under the ones that fit),
-- and each of its quests in your log adds a little.
function Q.runScore(section, inLog)
  local lo, hi = section.levels[1], section.levels[2]
  local lvl = level or lo
  local past = lvl > hi and lvl - hi or (lvl < lo and lo - lvl or 0)
  return 10 + (inLog or 0) * 1.5 - past * 4 - math.abs(lvl - (lo + hi) / 2) * 0.5
end

-- The "find a group" moments: planned runs in your level range whose outdoor pickups are done,
-- best fit first ({ section, inLog, score }). Empty while preparing a detour.
function Q.readyRuns()
  local result = {}
  if sideSection or not level then return result end
  for _, section in ipairs(sections) do
    if section.category == "dungeon" and not section.raid and Q.planned(section.id) and level >= section.levels[1]
        and level <= section.levels[2] + 3 and not sideHidden(section) and not Q.runRested(section.id) then
      local inLog, left = Q.runReadiness(section)
      if inLog > 0 and left == 0 then
        result[#result + 1] = { section = section, inLog = inLog, score = Q.runScore(section, inLog) }
      end
    end
  end
  table.sort(result, function(a, b)
    if a.score ~= b.score then return a.score > b.score end
    return a.section.levels[1] > b.section.levels[1]
  end)
  return result
end

-- The best ready run, its quests in your log, and every ready run (ranked).
function Q.readyRun()
  local runs = Q.readyRuns()
  local best = runs[1]
  if best then return best.section, best.inLog, runs end
end

-- Every dungeon guide that fits your level now (not outleveled, not finished), best fit first:
-- { section, inLog, left, planned, ready, rested, score } for the dungeon button's tooltip and the Quests tab.
function Q.dungeonOptions()
  local result = {}
  if not level then return result end
  for _, section in ipairs(sections) do
    if section.category == "dungeon" and not section.raid and not sideHidden(section) and level >= section.levels[1] - 1
        and level <= section.levels[2] then
      local done, total = Q.stepProgress(section)
      if not (total > 0 and done == total) then
        local inLog, left = Q.runReadiness(section)
        local planned = Q.planned(section.id)
        result[#result + 1] = { section = section, inLog = inLog, left = left, planned = planned,
          ready = planned and inLog > 0 and left == 0 and level >= section.levels[1],
          rested = Q.runRested(section.id), score = Q.runScore(section, inLog) }
      end
    end
  end
  table.sort(result, function(a, b)
    if a.score ~= b.score then return a.score > b.score end
    return a.section.levels[1] > b.section.levels[1]
  end)
  return result
end

-- Plans the runs worth doing for this character: ones near the route, or tied to a class
-- quest of yours, still in reach of your level.
function Q.recommendedRuns()
  local near, result = {}, {}
  for _, section in ipairs(sections) do
    if not section.category then near[section.zone] = true end
  end
  for map in pairs(route and route.flightNetwork or {}) do near[map] = true end
  for _, section in ipairs(sections) do
    if section.category == "dungeon" and not section.raid and (level or 1) <= section.levels[2] then
      local classLink = false
      for _, id in ipairs(section.links or {}) do
        local linked = sectionsById[id]
        if linked and linked.class then classLink = true end
      end
      local count = 0
      for _ in pairs(runQuests[section.id] or {}) do count = count + 1 end
      if classLink or (near[section.zone] and count >= 3) then result[#result + 1] = section end
    end
  end
  return result
end

-- The dungeon guides, or with `raids` the raid guides (never part of the dungeon plan).
function Q.dungeons(raids)
  local result = {}
  for _, section in ipairs(sections) do
    if section.category == "dungeon" and (section.raid ~= nil) == (raids == true) then result[#result + 1] = section end
  end
  return result
end

-- Why a quest in your log is worth keeping although it is grey or no guide uses it: a later
-- quest of your route needs it first (its `chain`), it belongs to a dungeon, attunement, class or
-- other special guide, or it is ready to turn in. nil = nothing needs it (Abandon all takes it).
function Q.questKeepReason(id, entry)
  entry = entry or log[id]
  if entry and entry.ready then return "ready to turn in" end
  for _, row in ipairs(steps) do
    local s, section = row.step, row.section
    if row.state ~= "filtered" then
      if s.quest == id then
        if section.category == "dungeon" then return section.raid and "a raid guide uses it" or "a dungeon guide uses it" end
        if section.class then return "a class quest" end
        if section.category == "special" then return Q.plain(section.title) .. " needs it" end
      elseif s.quest and not row.grey and not turnedIn[s.quest] and s.chain then
        for _, pre in ipairs(s.chain) do
          if pre == id then
            return "it leads to " .. Q.plain(s.name or questNames[s.quest] or ("quest " .. s.quest))
          end
        end
      end
    end
  end
  return nil
end

-- The quests Abandon all takes: listed by Q.unusedQuests and needed by nothing.
function Q.abandonAllList()
  local list = {}
  for _, quest in ipairs(Q.unusedQuests()) do
    if not quest.keep then list[#list + 1] = quest end
  end
  return list
end

-- Quests in your log and the most the game lets you hold (nil when the client doesn't say).
function Q.unusedQuests()
  local used, result = {}, {}
  for _, row in ipairs(steps) do
    if row.step.quest then used[row.step.quest] = true end
  end
  for id, group in pairs(sameQuestGroups()) do
    if used[id] then for _, other in ipairs(group) do used[other] = true end end
  end
  local grey = level and greyRange()
  for id, entry in pairs(rawLog) do
    local reason
    if not used[id] then
      reason = "Not in your guides"
    elseif grey and entry.level and not entry.ready and entry.level <= level - grey then
      reason = "Grey"
    end
    if reason then
      local keep = Q.questKeepReason(id, entry)
      result[#result + 1] = { id = id, reason = reason, keep = keep,
        title = entry.title or questNames[id] or ("Quest " .. id) }
    end
  end
  table.sort(result, function(a, b)
    if a.reason ~= b.reason then return a.reason > b.reason end
    return a.id < b.id
  end)
  return result
end

-- Abandons a quest in your log (the modern calls, else the classic ones by log index).
function Q.find(query)
  local foundSections, foundRows, seen = {}, {}, {}
  query = (query or ""):lower():match("^%s*(.-)%s*$")
  if query == "" then return foundSections, foundRows end
  local id = tonumber(query)
  for _, section in ipairs(sections) do
    if not section.prepAlias and not sideHidden(section) and section.title:lower():find(query, 1, true) then
      foundSections[#foundSections + 1] = section
    end
  end
  for _, row in ipairs(steps) do
    local s = row.step
    local key = s.quest and row.section.id .. ":" .. s.quest
    if key and not seen[key] and not row.section.prepAlias and not sideHidden(row.section)
        and (s.quest == id or (s.name and s.name:lower():find(query, 1, true))) then
      foundRows[#foundRows + 1], seen[key] = row, true
    end
  end
  return foundSections, foundRows
end

function Q.questMatch(id)
  local best, bestScore
  for _, row in ipairs(steps) do
    if row.step.quest == id and not sideHidden(row.section) and row.state ~= "filtered" then
      local score = (activeGoal(row, log[id]) and 8 or 0) + (row.state == "pending" and 4 or 0)
        + (row.section == (sideSection or selected) and 2 or 0) + (not row.section.side and 1 or 0)
      if not bestScore or score > bestScore then best, bestScore = row, score end
    end
  end
  return best
end

function Q.followQuest(row)
  if not activeGoal(row, log[row.step.quest]) then
    Q.jump(row.section, row)
  elseif row.section.side then
    Q.jump(row.section, nil, row.step.phase, row)
  else
    leaveSide()
    for i, candidate in ipairs(steps) do
      if candidate == row then followFrom(i); return end
    end
  end
end

-- A boat step whose destination (its `skipOn` maps) lies on your continent while its dock is on
-- another: you have no reason to cross the sea twice.
function Q.boatNotNeeded(step, map)
  if not (step and step.type == "boat" and step.skipOn and step.map and map and Q.sameContinent) then return false end
  if Q.sameContinent(step.map, map) then return false end
  local targets = type(step.skipOn) == "table" and step.skipOn or { step.skipOn }
  for _, target in ipairs(targets) do
    if Q.sameContinent(target, map) then return true end
  end
  return false
end

-- A travel row (goto, fly, getfp or boat, no quest) on another continent from you, when the next
-- thing its guide still has for you there is on your continent, or a boat you don't need: going
-- over only to come back would be the whole point of it.
local function travelOnly(s) return not s.quest and LEAD_IN[s.type] end
strandedTravel = function(i, map)
  local row = steps[i]
  local s = row and row.step
  if not (s and travelOnly(s) and s.map and map and Q.sameContinent) then return false end
  if Q.sameContinent(s.map, map) or not ns.questWorld or not ns.questWorld[s.map] or not ns.questWorld[map] then
    return false
  end
  for n = i + 1, #steps do
    local later = steps[n]
    if later.section ~= row.section then return false end
    local t = later.step
    if later.state == "pending" then
      if t.type == "boat" and Q.boatNotNeeded(t, map) then return true end
      if not (travelOnly(t) and t.map and Q.sameContinent(t.map, s.map)) then
        return t.map ~= nil and Q.sameContinent(t.map, map)
      end
    end
  end
  return false
end

-- Why a route row isn't (or is) where the route stops, for the route list's tooltips.
function Q.reason(row)
  local s, st = row.step, row.state
  local function named(id) return questNames[id] or ("quest " .. id) end
  if st == "done" then
    if s.quest and turnedIn[s.quest] then return "Done: turned in." end
    if s.type == "accept" and s.quest and log[s.quest] then return "Done: it's in your quest log." end
    if s.skipOn and visited[row.key] then return "Done: you were already there." end
    return "Done."
  elseif st == "skipped" then
    if row.passedWhy then return row.passedWhy end
    if row.levelWait then return "Passed for now: its quest needs a higher level. It comes back when you reach it." end
    if s.breadcrumb and (log[s.breadcrumb] or turnedIn[s.breadcrumb]) then
      return "Skipped: you already have its follow-up, " .. named(s.breadcrumb) .. "."
    end
    if s.maxLevel and level > s.maxLevel then return "Skipped: you're past level " .. s.maxLevel .. "." end
    if s.type == "accept" and s.min and level < s.min then
      return "Passed: the giver offers it from level " .. s.min .. " (you are " .. level .. ")."
    end
    if s.unlessDone and turnedIn[s.unlessDone] then return "Skipped: not needed once " .. named(s.unlessDone) .. " is done." end
    if row.leadIn then return "Skipped: you've already reached this guide's zone." end
    if s.quest and not row.section.side and eliteSkipped(s) then
      if Q.eliteMode() == "skip" then return "Skipped: Settings > Elite quests is set to Always skip." end
      return "Skipped: you chose Skip for this elite quest (or the one it needs)."
    end
    if Q.repLock(s) then
      return "Skipped until you reach " .. Q.STANDINGS[s.needRep.standing] .. " with " .. s.needRep.name .. ". Back brings it back."
    end
    return "Skipped: you passed it with Next. Back brings it back."
  elseif st == "deferred" then
    if row.grey then return "Left out: it's grey for your level. Missed quests > Outleveled lists it." end
    if row.cut then return "Left out: it needs a quest chain you skipped in another zone." end
    return "Earlier: you've moved past it in this guide. Missed quests lists it."
  elseif st == "filtered" and s.ifItems and s.type == "accept" then
    return "Hidden: it shows once your bags hold the items it asks for."
  elseif st == "filtered" and s.needRep and s.optional and s.type == "accept" and Q.repLock(s) then
    return "Hidden: it needs " .. Q.STANDINGS[s.needRep.standing] .. " with " .. s.needRep.name .. "."
  elseif st == "filtered" and s.ifReady and s.type == "turnin" then
    return "Hidden: it shows once the quest log says it is ready to turn in."
  elseif st == "blocked" then
    if s.skill and s.profession then return "Waiting: needs " .. s.profession:lower() .. " skill " .. s.skill .. "." end
    return "Waiting: " .. (s.quest and Q.questStatus(row) or "not available yet") .. "."
  elseif st == "pending" and row.requiredFor then
    return "Kept: required for " .. row.requiredFor.name .. "."
  end
end

function Q.questStatus(row)
  local step = row.step
  local entry = log[step.quest]
  if turnedIn[step.quest] then return "Done" end
  if awaitingObjectives(step, entry) then return "Objectives incomplete" end
  if entry then return entry.ready and "Ready to turn in" or "In log" end
  if step.min and level < step.min then return "Requires level " .. step.min end
  if row.state == "skipped" then
    local follow = step.breadcrumb
    return follow and (log[follow] or turnedIn[follow]) and "Follow-up already started" or "Skipped"
  end
  local missing = {}
  for _, id in ipairs(step.chain or {}) do
    if not turnedIn[id] then missing[#missing + 1] = questNames[id] or ("quest " .. id) end
  end
  if #missing > 0 then return "Requires " .. table.concat(missing, ", ") end
  if step.startItem and not startItems[step.startItem] then return "Starter item needed" end
  if step.type ~= "accept" then return "Pick up quest first" end
  if step.phase == "inside" then return "Starts inside" end
  return "Available"
end

local function pinTable()
  local db = ns.charDB()
  if type(db.questPins) ~= "table" then db.questPins = {} end
  return db.questPins
end

function Q.pins()
  local result = {}
  for _, id in ipairs(pinTable()) do
    if Q.incomplete(id) then result[#result + 1] = id end
  end
  return result
end

function Q.togglePin(id)
  local pins = pinTable()
  for i = #pins, 1, -1 do
    if pins[i] == id then table.remove(pins, i); return true end
    if not Q.incomplete(pins[i]) then table.remove(pins, i) end
  end
  if not Q.incomplete(id) or #pins >= 3 then return false end
  pins[#pins + 1] = id
  return true
end

function Q.suggestions(browse)
  local choices, seen = {}, {}
  if sideSection or review then return choices end
  local row = index and steps[index]
  local suggestions = row and row.step.suggest or (not row and selected and selected.suggest)
  local function offer(section)
    if not section or section == selected or section.side or seen[section] or not levelFits(section) then return end
    if hasSectionWork(section) then
      choices[#choices + 1], seen[section] = section, true
    end
  end
  for _, id in ipairs(suggestions or {}) do offer(sectionsById[id]) end
  local map = not Q.inFlight() and Q.position()
  -- A chapter can send you into another zone for its own steps.
  if map and selected and selected.zone ~= map and (not row or row.step.map ~= map) then
    for _, section in ipairs(sections) do
      if section.zone == map then offer(section) end
    end
  end
  if browse then
    for _, section in ipairs(sections) do offer(section) end
  end
  return choices
end

-- The leveling chapters that suit you now, for the step window's route list (QuestRouteMenu.lua):
-- the chapter you follow first, then chapters on the map you stand on, then by level. A chapter fits
-- from one level under it to its top, one you have started up to 3 over its top (as login keeps
-- them), and only while it has quest work left. Side guides (dungeons, class, special) stay out.
-- Each entry: { section, current, started, here, done, total }.
function Q.levelRoutes(limit)
  local lvl = level or UnitLevel("player") or 1
  local map = not Q.inFlight() and Q.position()
  local list, seen = {}, {}
  local function add(s, current)
    if not s or seen[s] or s.side or s.prepAlias or sideHidden(s) then return end
    if not current and not (lvl + 1 >= s.levels[1] and lvl <= s.levels[2] + 3) then return end
    local done, total = Q.stepProgress(s)
    local started = done > 0
    if not current then
      local fits = lvl + 1 >= s.levels[1] and lvl <= s.levels[2] + (started and 3 or 0)
      if not (fits and hasSectionWork(s)) then return end
    end
    seen[s] = true
    list[#list + 1] = { section = s, current = current or nil, started = started, done = done, total = total,
      here = (map and s.zone == map) or nil, order = #list }
  end
  add(selected, true)
  for _, s in ipairs(sections) do add(s) end
  table.sort(list, function(a, b)
    if (a.current and 1 or 0) ~= (b.current and 1 or 0) then return a.current ~= nil end
    if (a.here and 1 or 0) ~= (b.here and 1 or 0) then return a.here ~= nil end
    if a.section.levels[1] ~= b.section.levels[1] then return a.section.levels[1] < b.section.levels[1] end
    return a.order < b.order
  end)
  local more = 0
  if limit and #list > limit then
    more = #list - limit
    for i = #list, limit + 1, -1 do list[i] = nil end
  end
  return list, more
end

-- A step with `points` ({ {x, y}, ... } on its map) leads through them in turn and loops, or
-- with `nearest = true` to whichever is closest. A loop starts at the point closest to you; reaching
-- a point moves on to the next one.
-- Returns where to go now (a step-like table) and the point's number.
local pointAt = setmetatable({}, { __mode = "k" })
local PATH_RADIUS, PATH_JOIN, PATH_LOST = 15, 60, 150

-- Yards to a spot, across a zone border too (inside tunnels the client may report the continent).
local function yardsTo(spot, map, x, y)
  local _, d = Q.vector(spot, map, x, y)
  if not d and Q.worldVector then _, d = Q.worldVector(spot, map, x, y) end
  return d
end

-- Way-in points walked through this session ("map:x:y"), shared by every step whose path names
-- them: once you went down the stairs into a cave for one step, the next step in the same cave
-- (the Sunnyglade cave's Claire steps) doesn't lead you back up to them. Forgotten, with the
-- step's own progress, once you are PATH_FORGET yd from all of a path's points (you left the area).
local pathPassed = {}
local PATH_FORGET = 400
local function pathKey(step, i)
  local p = step.path[i]
  return (p[3] or step.map) .. ":" .. p[1] .. ":" .. p[2]
end

-- A step with `path` ({ {x, y [, map]}, ... }): the way in through tunnels or a cave. The arrow
-- leads through the points in order, then to the step's own spot. You join it at the closest
-- point within 60 yd (else the first, or past the points you already walked through), and
-- wandering 150 yd from the point you're on starts over.
local function pathWaypoint(step)
  local map, x, y = Q.position()
  local count = #step.path
  local function spot(i)
    local p = step.path[i]
    return { map = p[3] or step.map, x = p[1], y = p[2], world = true, type = "goto" }
  end
  if x and (pathPassed[pathKey(step, 1)] or (pointAt[step] or 1) > 1) then
    local near
    for i = 1, count do
      local d = yardsTo(spot(i), map, x, y)
      if d and d <= PATH_FORGET then near = true break end
    end
    if not near then
      for i = 1, count do pathPassed[pathKey(step, i)] = nil end
      pointAt[step] = nil
    end
  end
  local n = pointAt[step]
  if n and n <= count and x then
    local d = yardsTo(spot(n), map, x, y)
    if d and d > PATH_LOST and n > 1 then n = nil end
  end
  if not n and x then
    local best, bestDist = 1, nil
    for i = 1, count do
      local d = yardsTo(spot(i), map, x, y)
      if d and d <= PATH_JOIN and (not bestDist or d < bestDist) then best, bestDist = i, d end
    end
    local walked = 0
    while walked < count and pathPassed[pathKey(step, walked + 1)] do walked = walked + 1 end
    n = math.max(best, walked + 1)
    -- Already inside (a login or a hearth into the cave): standing indoors closer to the step
    -- than to any point of its way in, the step is the goal. Outdoors a spot above a cave
    -- (Sunnyglade over Claire) is close on the map too, so it needs the indoor flag.
    if Q.try(IsIndoors) then
      local d = yardsTo(step, map, x, y)
      if d and d <= PATH_JOIN and (not bestDist or d < bestDist) then
        for i = 1, count do pathPassed[pathKey(step, i)] = true end
        n = count + 1
      end
    end
  end
  n = n or 1
  while n <= count and x do
    local d = yardsTo(spot(n), map, x, y)
    if d and d <= PATH_RADIUS then
      if n == 1 or pathPassed[pathKey(step, n - 1)] then pathPassed[pathKey(step, n)] = true end
      n = n + 1
    else
      break
    end
  end
  pointAt[step] = n
  if n > count then return step end
  return spot(n), n, count, "way in"
end

-- The rest of a step's way in after the point the arrow leads to now, then the step itself (the
-- minimap's line bends through them); {} without a path or once you're past its points.
function Q.pathRest(step)
  if not (step and step.path and step.map and #step.path > 0) then return {} end
  local n, count = pointAt[step], #step.path
  if not n or n > count then return {} end
  local out = {}
  for i = n + 1, count do
    local p = step.path[i]
    out[#out + 1] = { map = p[3] or step.map, x = p[1], y = p[2], world = true }
  end
  out[#out + 1] = step
  return out
end

-- Resuming on the elixir objective can bypass both unnumbered errands.
-- Keep the temple targeted while the player loots after consuming the Bait.
function Q.videreErrand(step)
  if not (step and step.quest == 3909 and step.type == "complete" and Q.evorootStep) then return end
  if collectItems[11242] > 0 or collectItems[11243] > 0 then return end
  if (collectItems[11141] or 0) > 0 then return Q.evorootStep end
  local _, yards = Q.vector(Q.evorootStep, Q.position())
  if yards and yards < 100 then return Q.evorootStep end
  return step
end

function Q.waypoint(step)
  local errand = Q.videreErrand(step)
  if errand then return errand end
  if step and step.path and step.map and #step.path > 0 then return pathWaypoint(step) end
  if not (step and step.points and step.map and #step.points > 0) then return step end
  local map, x, y = Q.position()
  local n = pointAt[step]
  local here = map == step.map and x
  local function spot(i) return { map = step.map, x = step.points[i][1], y = step.points[i][2] } end
  -- A loop joins at its closest point (a patrol such as Ghostmaw's river), then goes on in order.
  if here and (step.nearest or not n) then
    local best, bestDist
    for i in ipairs(step.points) do
      local _, d = Q.vector(spot(i), map, x, y)
      if d and (not bestDist or d < bestDist) then best, bestDist = i, d end
    end
    n = best or n or 1
  elseif here then
    local _, d = Q.vector(spot(n), map, x, y)
    if d and d <= (tonumber(step.reach) or Q.ARRIVAL.point) then n = n % #step.points + 1 end
  end
  n = n or 1
  pointAt[step] = n
  local target = spot(n)
  target.type, target.bind, target.flight = step.type, step.bind, step.flight
  return target, n, #step.points, "spot"
end

-- The zones' flight hubs (a route's flight-path steps): from your map's hub to the step map's hub,
-- both known and on one network. Returns the hub to walk to and the flight to take there. The arrow
-- uses it when no trip through flight masters is planned (QuestTravel.lua), and so does the flight map.
-- Never straight back along the flight you just took while the step is still in the zone you flew
-- away from (`Q.lastFlight`, set at landing in QuestGuide.lua): the trip planner flew you from
-- Darkshire to Sentinel Hill for Sven's Camp to walk the rest, and the hub flight then said "Fly to
-- Darkshire". The trip planner (Q.travelLeg) still plans a flight back when one pays.
local function flyingBack(target, step)
  local back = Q.lastFlight
  return back ~= nil and back.map == step.map and Q.plain(target.flight or "") == back.from
end

function Q.hubFlight(step, map)
  if not (route and step and step.map and map) or step.map == map then return end
  local network = route.flightNetwork
  local origin, target = flightHubs[map], flightHubs[step.map]
  local links = origin and flightLinks[origin.flight]
  if origin and target and network and network[map] and network[map] == network[step.map]
      and (not links or links[target.flight] == "REACHABLE" or Q.flightOpen(origin.flight, target.flight))
      and knownFlights[origin.flight] and knownFlights[target.flight] and not flyingBack(target, step) then
    return origin, target.flight
  end
end

-- A step on another map that is still only a short walk away: a subzone or neighbouring map the
-- client reports where the step's own map also lies (the Scarlet camp at the Valley of Bones reported
-- "Travel to Desolace 271 yd" while the player stood in Desolace). Returns the yards, else nil.
Q.NEAR_OTHER_MAP = 500
function Q.nearOtherMap(spot, map, x, y)
  if not (spot and spot.map and map and spot.map ~= map and x and Q.worldVector) then return end
  if not (Q.sameContinent and Q.sameContinent(spot.map, map)) then return end
  local _, yards = Q.worldVector(spot, map, x, y)
  if yards and yards <= Q.NEAR_OTHER_MAP then return yards end
end

-- A road leg reached once leads on to the step (its waypoint is a gate, a bridge or a lift top:
-- standing there the arrow used to say only the road's label until the client changed the map).
-- Keyed by the step's spot and the road's waypoint, for the session.
local roadsPassed = {}
local function spotKey(s) return tostring(s.map) .. ":" .. tostring(s.x) .. ":" .. tostring(s.y) end

local ROAD_LOST = 400 -- yards: this far from it on the step's map, a passed road counts again

-- A boat, zeppelin, transporter or flight rather than a road: read off its caption once.
local RIDES = { "zeppelin", "ship", "boat", "barge", "transporter", "flight", "stay aboard", "deeprun tram", "ferry" }
function Q.isRide(road)
  if road.ride == nil then
    local label = road.label:lower()
    road.ride = false
    for _, word in ipairs(RIDES) do
      if label:find(word, 1, true) then road.ride = true end
    end
  end
  return road.ride
end

-- The road entry from your map to a step's, when it is the way from where you stand. An entry may
-- carry `class` (only theirs: the druids' flight), `special` (needs an item: never planned as a
-- trip), `seconds` (a ride that takes longer or shorter than most) and `across = true` (a road north
-- or south that only helps while you and the step are on different sides of its waypoint: the
-- Hillsbrad crossroads on the way up to Alterac).
local function roadLeg(step, map, x, y, direct)
  local roads = route.roadTo and route.roadTo[step.map]
  local road = roads and roads[map]
  if not road or (road.class and road.class ~= select(2, try(UnitClass, "player"))) then return end
  local wp = road.waypoint
  if not (wp and wp.map and Q.sameContinent and Q.sameContinent(wp.map, map) and Q.sameContinent(step.map, map)) then
    return road -- a boat or a portal: the other continent is its own matter
  end
  -- on the pier or the tower the arrow keeps saying what you wait for
  if Q.isRide(road) then return road end
  if Q.walkCovers(step, map, x, y) then return end -- the walking map finds its own way
  if road.across then
    local _, mine = Q.onMap(wp.map, map, x, y)
    local _, theirs = Q.onMap(wp.map, step.map, step.x, step.y)
    if mine and theirs and (mine < wp.y) == (theirs < wp.y) then return end
  end
  local key = spotKey(step)
  if roadsPassed[key] == wp then return end
  local _, toRoad = Q.vector(wp, map, x, y)
  if not toRoad and Q.worldVector then _, toRoad = Q.worldVector(wp, map, x, y) end
  if toRoad and toRoad <= RADIUS then
    roadsPassed[key] = wp
    return
  end
  -- A road behind you that is farther away than the step itself isn't the way there.
  local onward = Q.worldYards and Q.worldYards(wp, step)
  if toRoad and direct and onward and toRoad > direct and toRoad + onward > direct * 2 then return end
  return road
end
Q.roadLeg = roadLeg

-- Well into the step's map the road there has done its job: coming back later (a death, a trip to
-- town) you take it again.
local function roadDone(step, map, x, y)
  local wp = roadsPassed[spotKey(step)]
  if not (wp and x) then return end
  local _, yards = Q.worldVector(wp, map, x, y)
  if yards and yards > ROAD_LOST then roadsPassed[spotKey(step)] = nil end
end

-- A zone hub's flight is offered when it can beat walking: the walk to the hub, the flight
-- (straight yards at 25 a second, plus 20 s on the ground) and the walk from the step's hub, against
-- the straight walk times HUB_DETOUR (a straight line runs over the mountains a real walk goes
-- around: Ironforge to Menethil Harbor). Without it the hub flight sent you back across your own
-- zone to fly to a step just over the border.
Q.HUB_DETOUR = 1.6
local function hubPays(origin, step, map, x, y, direct)
  if not (direct and Q.worldYards) then return true end
  local target = flightHubs[step.map]
  local here = { map = map, x = x, y = y }
  local toHub, flown, fromHub = Q.worldYards(here, origin), target and Q.worldYards(origin, target),
    target and Q.worldYards(target, step)
  if not (toHub and flown and fromHub) then return true end
  local speed = Q.walkSpeed and Q.walkSpeed() or 7
  return toHub / speed + flown / 25 + 20 + fromHub / speed < direct / speed * Q.HUB_DETOUR
end

function Q.destination(step, map)
  if not (step and step.map and map) then return step end
  local _, x, y = Q.position()
  local inside, direct
  -- Quests > Nearest flight master: that's what the player asked for.
  if Q.pointedLeg then
    local leg, label = Q.pointedLeg(map)
    if leg then return leg, label end
  end
  if step.map == map then roadDone(step, map, x, y) end
  if step.map ~= map then
    if Q.nearOtherMap(step, map, x, y) then
      return { map = step.map, x = step.x, y = step.y, leg = true, type = step.type, bind = step.bind, npc = step.npc }
    end
    if Q.onMap then inside = select(3, Q.onMap(step.map, map, x, y)) end
    if x and Q.worldVector then direct = select(2, Q.worldVector(step, map, x, y)) end
  end
  if step.map ~= map and step.type == "hearth" and boundTo(step.bind) and (Q.hearthCooldown() or 0) < 60 then
    return nil, "Hearth to " .. step.bind
  end
  -- A way in's points (`world`) are walked straight to once you're close: from another zone the trip
  -- there is planned like any other.
  if ((step.world and step.map == map) or (Q.continentMap and Q.continentMap(map)))
      and Q.sameContinent and Q.sameContinent(step.map, map) then
    return step
  end
  -- Your Hearthstone or a mage's teleport, when it lands you closer than walking, flying or a
  -- boat gets you there (QuestTravel.lua): the arrow names it and the item button offers it.
  if Q.shortcut then
    local spot, label = Q.shortcut(step, map)
    if label then return spot, label end
  end
  -- Another continent: the quickest boat or zeppelin and the way to its dock, not just the one
  -- written for this pair of maps (a zeppelin along your own continent too, when it wins).
  if Q.boatLeg then
    local boat, label = Q.boatLeg(step, map)
    if boat then return boat, label end
  end
  -- A long trip goes through a flight master when that's quicker (QuestTravel.lua), and a flight
  -- path you don't have close to the way there is learned on the way.
  if Q.travelLeg then
    local leg, label = Q.travelLeg(step, map)
    if leg then
      -- the flight master stands in another zone: the pass there first
      local pass, road = Q.passLeg(leg, map, x, y)
      if pass then
        pass.flight, pass.to = leg.flight, leg.to
        label = label:gsub(", then .*", ""):gsub(" from .*", "")
        return pass, road .. ", then " .. label:sub(1, 1):lower() .. label:sub(2)
      end
      return leg, label
    end
  end
  if step.map == map then
    local pass, way = Q.passLeg(step, map, x, y) -- a place cut off from the rest of its map
    if pass then return pass, way end
    return step
  end
  local road = roadLeg(step, map, x, y, direct)
  -- A zone hub's flight only pays for a step well away, with the hub nearer than the step: by the
  -- border of the step's zone it sent you back across your own zone to fly.
  -- Not once you've come through the pass or the gate that leads there either.
  local origin, flight
  if not roadsPassed[spotKey(step)] then origin, flight = Q.hubFlight(step, map) end
  if origin and hubPays(origin, step, map, x, y, direct) then return origin, "Fly to " .. flight:match("^[^,]+") end
  if road then return road.waypoint, road.label end
  -- No road written for these two zones: the passes between them, however many (QuestRoads.lua).
  local pass, way = Q.passLeg(step, map, x, y)
  if pass then return pass, way end
  -- Standing inside the step's zone (the client reported a subzone or a neighbour) the arrow just
  -- points at it with its distance, as on the step's own map. Only here: zone rectangles overlap
  -- (Ironforge lies inside the Wetlands' one), so flights and roads above don't look at it.
  if inside and direct then
    return { map = step.map, x = step.x, y = step.y, leg = true, type = step.type, bind = step.bind, npc = step.npc }
  end
  local info = try(C_Map and C_Map.GetMapInfo, step.map)
  local name = type(info) == "table" and info.name or step.flight
  local label = name and ("Travel to " .. Q.plain(name)) or "Objective in another zone"
  -- A Fly step whose flight path you don't have: no flight gets you there, so ride and learn it.
  if step.type == "fly" and step.flight and Q.flightUnlearned and Q.flightUnlearned(step) then
    label = "Ride to " .. step.flight:match("^[^,]+") .. ": learn the flight path"
  end
  -- On your continent with no flight or road to take, the arrow points across the border with its
  -- distance (Sentinel Hill to Sven's Camp) instead of only naming the zone.
  if direct then
    return { map = step.map, x = step.x, y = step.y, leg = true, type = step.type, bind = step.bind }, label
  end
  return step, label
end

function Q.upcoming(i, count)
  local result = {}
  local current = steps[i]
  local section = current.section
  local start = resumeAt and steps[resumeAt].section or section
  -- Preview work from a pickup in this sequence, even before the player accepts it.
  -- An earlier pickup brought back for catch-up isn't part of that sequence.
  local pickups = {}
  if current.step.type == "accept" and current.state == "pending" and not current.requiredFor then
    pickups[current.step.quest] = true
  end
  for n = i + 1, #steps do
    local row = steps[n]
    local s = row.step
    if section.side and row.section ~= section then break end
    if (row.state == "pending" or (row.waitingForPickup and pickups[s.quest])) and not s.sticky and not row.sticky
        and (not sidePrepare or (s.phase == "prepare" and s.type ~= "dungeon")) and (row.section == section or
        follows(row.section, start) or row.requiredFor) then
      result[#result + 1] = row
      if s.type == "accept" and not row.requiredFor and prerequisitesMet(s) then pickups[s.quest] = true end
      if #result == (count or 2) then break end
    end
  end
  return result
end

local function hasMoreObjectives(row, i)
  if row.step.type ~= "complete" then return false end
  for n = i + 1, #steps do
    local nextRow = steps[n]
    if nextRow.section ~= row.section then return false end
    if nextRow.step.quest and nextRow.state ~= "filtered" then
      return nextRow.step.quest == row.step.quest and nextRow.step.type == "complete"
    end
  end
  return false
end

function Q.next(skipBoss)
  place.settle()
  Q.settle() -- a second press acts on the step the first one led to
  local row, i = Q.current()
  if not row then return end
  local manual = not review
  if review then
    repeat i = i + 1 until not steps[i] or steps[i].state ~= "filtered"
    local sameSection = steps[i] and steps[i].section == row.section
    review = index and i < index and (sameSection or (not row.section.side and not sideSection
      and follows(steps[i].section, selected))) and i or nil
  elseif hasMoreObjectives(row, i) then
    visited[row.key] = true
  elseif row.step.type == "plan" then
    Q.setPlanned(row.step.dungeon, false) -- Next on Dungeon ahead skips the run
    ns.sayAs("quests", Q.plain(row.step.name .. " is skipped: Quests > Guides > Dungeons can plan it later."))
  elseif row.step.type == "elite" then
    Q.setElite(row.step.eliteQuest, false) -- Next on an elite quest skips it and the quests that need it
    ns.sayAs("quests", Q.plain((row.step.name or "The quest") .. " is skipped (" .. (row.step.elite or "an elite")
      .. " is elite). Back asks again."))
  elseif row.step.type == "boss" then
    bossResults[row.key] = skipBoss and row.step.optionalBoss and "skipped" or "manual"
  elseif row.step.quest or row.step.type == "dungeon" or row.step.type == "getfp" or row.step.type == "sethearth"
      or row.step.type == "note" or row.forQuest then
    -- (a shopping errand too: while its quest is in the log and the bags are empty, `visited` is
    -- forgotten, so Next only passes it as a skip)
    local skips = row.section.side and sideSkips or skipTable()
    skips[row.key] = Q.repLock(row.step) and "rep" or true -- "rep": back once the standing is there (Q.repReturns)
  else
    visited[row.key] = true
  end
  -- planned in slices like a quest event (Next is pressed a lot: no hitch); the step window
  -- shows the new step when the plan ends
  Q.replan({ turned = {}, after = { function()
    if manual and (not row.section.side or sideSection) then
      local trail = sideSection and sideHistory or history
      trail[#trail + 1] = { from = i, to = index }
    end
  end } }, true)
end

-- `away` on a step = an escort giver who is gone while another player walks them, and slow to come
-- back (Ringo): their name, while the step is still to do. ESCORTS in QuestClassData.lua sets it. The step window and
-- Quests > Step then offer "Skip <name>" (ns.skipAwayGiver, the same as Next).
function Q.awayGiver(row)
  if not row or row.state ~= "pending" or Q.lookingAt() then return nil end
  return row.step.away
end

-- A step you passed with Next yourself (saved), not one the guide left out. Back stops at it, and
-- the step window offers Do this step while you look at one.
function Q.skippedByYou(row)
  if not row or row.state ~= "skipped" then return false end
  local skips = row.section.side and sideSkips or skipTable()
  return skips[row.key] and true or false
end

-- Do this step: take your skip back and stay on the step until the game finishes it.
function Q.bringBack(row)
  if not Q.skippedByYou(row) then return false end
  place.settle()
  Q.settle()
  local skips = row.section.side and sideSkips or skipTable()
  skips[row.key], visited[row.key] = nil, nil
  for i, candidate in ipairs(steps) do
    if candidate == row then review = i; break end
  end
  Q.replan({ turned = {}, after = { function() if review == index then review = nil end end } }, true)
  return true
end

-- How many levels short of its chapter you are, when it's enough to matter (a leveling chapter follows
-- the one before it whatever your level: skipped quests and dungeons can leave you behind).
Q.LEVELS_BEHIND = 3
function Q.levelsBehind(row)
  local levels = row and not row.section.side and row.section.levels
  local short = levels and level and level > 0 and levels[1] - level or 0
  return short >= Q.LEVELS_BEHIND and short or nil
end

-- The step on screen when it isn't the one your route is on (Back, or picked in a list), and why.
function Q.lookingAt()
  local row = review and review ~= index and steps[review]
  if not row then return nil end
  if row.state == "done" then return row, "You're looking back: this step is done." end
  if Q.skippedByYou(row) then return row, "You skipped this step with Next." end
  if row.state == "pending" and not row.requiredFor then
    return row, (index and review > index) and "You're looking ahead: your route isn't here yet." or nil
  end
  return row, Q.reason(row)
end

function Q.back()
  place.settle()
  Q.settle()
  if review and (sideSection or steps[review].section.side) and steps[review].section ~= sideSection then
    review = nil
    return
  end
  local i = (review or index or (#steps + 1)) - 1
  local trail = sideSection and sideHistory or history
  local previous = trail[#trail]
  if not review and previous and previous.to == index then
    i = previous.from
    table.remove(trail)
  else
    local start = resumeAt and steps[resumeAt].section or selected
    while steps[i] and (steps[i].state == "filtered" or (steps[i].state == "skipped" and not Q.skippedByYou(steps[i])) or
        (not sideSection and not follows(steps[i].section, start) and not steps[i].requiredFor)) do i = i - 1 end
  end
  local row = steps[i]
  if sideSection and (not row or row.section ~= sideSection) then return end
  if row and row.section.side and row.section ~= sideSection then return end
  if row then
    local skips = row.section.side and sideSkips or skipTable()
    skips[row.key], visited[row.key] = nil, nil
    if row.step.type == "boss" and bossResults[row.key] ~= "defeated" then bossResults[row.key] = nil end
    -- Back to an elite quest's question asks it again.
    if row.step.type == "elite" and Q.eliteMode() == "ask" then Q.clearElite(row.step.eliteQuest) end
    if not sideSection then selected = row.section end
    review = i
    Q.replan({ turned = {}, after = { function() if review == index then review = nil end end } }, true)
  end
end

-- A guide with something left to do (a pending step).
function Q.hasPending(section)
  for _, row in ipairs(steps) do
    if row.section == section and row.state == "pending" then return true end
  end
  return false
end

-- A guide pack guide's `next`: the first of its next guides this character has; one with nothing
-- left to do passes on to its own next (up to 20 guides on).
function Q.nextGuide(section)
  local seen = {}
  for _ = 1, 20 do
    local found
    for _, id in ipairs(section.nextIDs or {}) do
      local candidate = sectionsById[id]
      if candidate and not sideHidden(candidate) then found = candidate; break end
    end
    if not found or seen[found] then return nil end
    seen[found] = true
    if Q.guideMinimum(found) or Q.hasPending(found) then return found end
    section = found
  end
end

-- Follow a side guide from its first step (Q.jump's side branch; no calculate()).
function Q.startSide(section, fromPrep)
  sideSection, review, sideHistory, sideSkips = section, nil, {}, {}
  prepDetour = fromPrep or nil
  sidePrepare, sideResumeAt = false, 0
  sideFrom = (section.category == "dungeon" and inDungeon(section) and PHASE.inside) or PHASE.prepare
  ns.guidePacks.fire("GUIDE_STARTED", section.id)
end

function Q.jump(section, row, phase, resumeRow, fromPrep)
  if sideHidden(section) then return end
  place.settle()
  if not row then pendingNext, Q.leftAt = nil, {} end
  if Q.guidanceMode() == "prep" and not fromPrep and not Q.followingPrep(section) then return end
  checkLocalOnLog = false
  if row then
    for i, candidate in ipairs(steps) do
      if candidate == row then review = i ~= index and i or nil; return end
    end
  elseif section.side then
    if Q.guideMinimum(section) then return end
    sideSection, review, sideHistory, sideSkips = section, nil, {}, {}
    prepDetour = fromPrep or Q.followingPrep(section) or nil
    sidePrepare = phase == "prepareOnly"
    sideFrom = PHASE[phase] or (section.category == "dungeon" and inDungeon(section) and PHASE.inside) or PHASE.prepare
    sideResumeAt = 0
    ns.guidePacks.fire("GUIDE_STARTED", section.id)
    if resumeRow then
      for i, candidate in ipairs(steps) do
        if candidate == resumeRow then sideResumeAt = i; break end
      end
    end
    calcSoon()
  elseif sideSection and section == selected then
    Q.returnToRoute()
  else
    leaveSide()
    followSection(section)
  end
end

function Q.returnToRoute()
  place.settle()
  if inInstance and sideSection and inDungeon(sideSection) then dungeonOptOut = true end
  leaveSide()
  review = nil
  calcSoon()
end

-- Leave a step you went Back to (the route's current step shows again).
function Q.leaveReview()
  review = nil
  calcSoon()
end

function Q.resumeActive(section)
  place.settle()
  local best = activeStep(section)
  if not best then return end
  Q.leftAt = {}
  checkLocalOnLog = false
  followFrom(visitStart(best))
  return true
end

-- Find my place (/codex resync, Quests > Step): forget the saved place and the steps passed this
-- session, and work out where you are again from the quest log and where you stand, as a first login
-- does. Your own skips (Next on quest steps) stay.
function Q.placeDebug()
  local saved = ns.charDB().questPlace
  return "guide place at login: " .. tostring(place.note or "not read yet")
    .. (place.wait and " (waiting for the quest log)" or "") .. "; saved now: "
    .. tostring(type(saved) == "table" and type(saved.step) == "table" and saved.step.key or "nothing")
end

function Q.resync()
  leaveSide()
  Q.leftAt = {}
  selected, resumeAt, review, history, index = nil, nil, nil, {}, nil
  Q.returnKey = nil
  for key in pairs(visited) do visited[key] = nil end
  place.hold, place.last, place.restored, place.wait = false, nil, true, nil
  ns.charDB().questPlace = nil
  place.note = "found again with Find my place"
  lastZone, checkLocalOnLog, guidedFlight = nil, true, nil
  Q.update()
  local row = index and steps[index]
  return row
end

function Q.autoStep()
  if not Q.guideEnabled() then return end
  local row = not review and index and steps[index]
  return row and row.step
end

function Q.acknowledge(kind, matchesStep)
  local row = index and steps[index]
  if not review and row and row.step.type == kind and matchesStep(row.step) then
    visited[row.key] = true
    calcSoon()
  end
end

function Q.learnFlights(nodes)
  flightVersion = flightVersion + 1
  local current
  for name, state in pairs(nodes) do
    if state == "CURRENT" then current = name end
  end
  local how = "on the flight map at " .. tostring(current)
  for name, state in pairs(nodes) do
    if state == "CURRENT" then flightLinks[name] = nodes end
    -- Only CURRENT and REACHABLE prove a flight path is yours. Forever's flight map marks flight paths
    -- you never learned DISTANT (Chillwind Camp from Ironforge and Aerie Peak, 2026-12-19, though both
    -- fly there straight), so DISTANT confirms nothing (Q.flightsMissingFrom judges it).
    if state == "CURRENT" or state == "REACHABLE" then rememberFlight(name, true, how) end
  end
  local continent = current and Q.flightContinent and Q.flightContinent(current)
  if continent then Q.flightMapContinents()[continent] = true end
  -- A flight map shows the flight paths you have: one it leaves out right beside a flight it
  -- offers you don't have, whatever the client's list said (Forever listed Thorium Point to a
  -- character who never went there, and the guide kept saying to fly to it).
  for _, name in ipairs(current and Q.flightsMissingFrom and Q.flightsMissingFrom(nodes) or {}) do
    rememberFlight(name, false)
    flightsMissing()[name] = true
  end
  if current then flightMapAt[current] = flightVersion end
  calcSoon()
end

-- Already in a Fly or Hearth step's town: near its flight master or inn, or anywhere in its city.
function Q.inTown(s, map, x, y, dist)
  if not (s and (s.type == "fly" or s.type == "hearth") and map and x) or Q.inFlight() then return false end
  if s.map == map and CITY[map] then return true end
  if dist == nil then dist = select(2, Q.vector(s, map, x, y)) end
  return dist ~= nil and dist <= FLY_TOWN
end

function Q.checkPosition()
  if not Q.guideEnabled() or job then return end
  if Q.inFlight() then
    if guidedFlight then guidedFlight.started = true end
    return
  end
  local map, x, y = Q.position()
  -- The map can still show the previous zone when the zone event fires.
  if x and map ~= lastZone then
    Q.update("ZONE_CHANGED_NEW_AREA")
    return true
  end
  local back = not review and x and Q.repSkipped[1] and Q.repReturns(map, x, y)
  if back then
    local skips = back.section.side and sideSkips or skipTable()
    skips[back.key] = nil
    Q.replan(nil, true)
    return true
  end
  local row = not review and index and steps[index]
  -- walking up to the NPC of a ready hand-in of this chapter: it comes first (see calculate)
  if row and not sideSection and row.step.type ~= "turnin" and x then
    for _, r in ipairs(ready) do
      if r ~= row and r.section == row.section and r.state == "pending" and r.step.map == map
          and not r.step.sticky and not r.sticky then
        local _, dist = Q.vector(r.step, map, x, y)
        if dist and dist <= READY_HERE then
          Q.replan(nil, true)
          return true
        end
      end
    end
  end
  if row and ARRIVAL[row.step.type] then
    local _, dist = Q.vector(row.step, map, x, y)
    local waiting = row.step.type == "fly" and Q.flightUnlearned and Q.flightUnlearned(row.step)
    local reach = row.step.type == "goto" and Q.ARRIVAL.goto or RADIUS
    if ((dist and dist <= reach) or Q.inTown(row.step, map, x, y, dist)) and not waiting then
      visited[row.key] = true
      Q.replan(nil, true)
      return true
    end
  end
end

-- The Dungeon ahead step: what the run is and what planning it does.
function Q.planText(step)
  local run = sectionsById[step.dungeon]
  if not run then return "" end
  local count = 0
  for _ in pairs(runOwn[step.dungeon] or {}) do count = count + 1 end
  local recommended = false
  for _, section in ipairs(Q.recommendedRuns()) do
    if section == run then recommended = true end
  end
  return run.title .. " (levels " .. run.levels[1] .. "-" .. run.levels[2] .. ") is a dungeon for a group of five."
    .. (count > 0 and (" " .. count .. (count == 1 and " quest" or " quests") .. " on your route need it.") or "")
    .. (recommended and " Recommended for you: it's close to your route or a class quest needs it." or "")
    .. "\nPlan it: the run and its quests join your route, and the guide says when to find a group."
    .. "\nSkip it: the run stays out of your route. Quests > Guides > Dungeons can change this later."
end

-- The elite quest step: what the quest needs and what each choice does.
-- In a party, the elite step says so: the best time to take one.
local function partyLine()
  if not (ns.partyInParty and ns.partyInParty()) then return "" end
  local n = tonumber(try(GetNumSubgroupMembers)) or 0
  if n < 1 then return "\nYou're in a party: a good time to take it." end
  return "\nYou're in a party of " .. (n + 1) .. ": a good time to take it."
end

function Q.eliteText(step)
  local name = step.name or "This quest"
  local after = 0
  for _, row in ipairs(steps) do
    local s = row.step
    if s.type == "accept" and s.quest ~= step.eliteQuest and not row.section.side then
      for _, id in ipairs(s.chain or {}) do
        if id == step.eliteQuest then after = after + 1 end
      end
    end
  end
  return name .. " means fighting " .. (step.elite and (step.elite .. " (elite)") or "an elite")
    .. ": bring a group or a strong partner."
    .. partyLine()
    .. "\nTake it: the quest stays on your route."
    .. "\nSkip it: the guide passes it" .. (after > 0 and " and the quests that need it" or "") .. ". Back asks again."
end

function Q.text(step)
  local errand = Q.videreErrand(step)
  if errand == step then
    return "Buy one Bait from Gregan. Ride north to the temple at 44.6, 10.2. Place the Bait in front of Miblon Snarltooth, then rush through the open door and loot the Evoroot."
  elseif errand then
    return errand.text
  end
  local instructions = step.text
  if step.type == "fly" and step.flight then
    local gap = Q.flightGap and Q.flightGap(step)
    local way, why = "fly", nil
    if Q.flyWay then way, why = Q.flyWay(step) end
    -- no flight on the way: the guide's "Fly back to X." would contradict the arrow, so only the
    -- sentences without a flight stay (its riding advice)
    if way ~= "fly" and why ~= "across" then
      local kept = {}
      for sentence in (instructions .. " "):gmatch("(.-[.!?])%s+") do
        local low = sentence:lower()
        if not (low:find("%f[%a]fly%f[%A]") or low:find("%f[%a]flight%f[%A]") or low:find("gryphon", 1, true) or low:find("hippogryph", 1, true)) then
          kept[#kept + 1] = sentence
        end
      end
      instructions = table.concat(kept, " ")
    end
    -- on another continent: cross first (the arrow takes the boat), then the step as written
    local land
    if Q.flightAcross then land = select(2, Q.flightAcross(step)) end
    if land then
      local first = step.flight:match("^[^,]+") .. " is in " .. land .. ": follow the arrow there first. "
      if gap then return first .. gap.text end
      if Q.knownFlight(step.flight) then
        return first .. "Then talk to a flight master there and choose " .. step.flight .. "."
      end
      return first .. "Then: " .. instructions
    end
    local lead = instructions ~= "" and (instructions .. " ") or ""
    if gap then return lead .. gap.text end
    if why == "unseen" then
      return lead .. "Follow the arrow to " .. step.flight:match("^[^,]+")
        .. ". If you already have its flight path, open the flight map at any flight master once and the guide will use it."
    end
    if why == "quicker" then
      return lead .. "Follow the arrow to " .. step.flight:match("^[^,]+") .. ": from here riding is about as quick as flying."
    end
    return instructions .. " Talk to the flight master and choose " .. step.flight .. "."
  end
  if step.type == "hearth" then
    for i, row in ipairs(steps) do
      if row.step == step then
        local nextRow = steps[i + 1]
        if nextRow and nextRow.step.type == "fly" and Q.flightUnlearned and Q.flightUnlearned(nextRow.step) then
          instructions = instructions .. " You don't have the " .. nextRow.step.flight:match("^[^,]+")
            .. " flight path yet: the next step shows the way there."
        elseif nextRow and nextRow.step.type == "fly" and nextRow.step.flight and not Q.knownFlight(nextRow.step.flight) then
          instructions = instructions .. " Then on to " .. nextRow.step.flight:match("^[^,]+") .. ": the next step shows the way."
        elseif nextRow and nextRow.step.type == "fly" then
          instructions = instructions .. " Next, talk to the flight master and fly to " .. nextRow.step.flight .. "."
        end
        break
      end
    end
  end
  if step.type == "elite" then return Q.eliteText(step) end
  if step.type == "getfp" then return step.text .. " Use Next to skip this flight path." end
  if step.quest == 95998 and step.type == "complete" then
    local mining = ns.P and ns.P.MINING
    local first = mining and mining.camp and mining.camp[1]
    if first then
      return step.text .. " Miners can learn " .. first.name .. " at skill " .. first.skill .. " (Professions tab)."
    end
  end
  if step.type == "sethearth" or step.type == "hearth" then
    local bind = Q.bindLocation()
    if not step.bind then return instructions end
    local atTarget = bind and bind:lower() == step.bind:lower()
    if step.type == "sethearth" then
      if atTarget then return "Your hearthstone is already set to " .. bind .. "." end
      local current = bind and (" Your hearthstone is set to " .. bind .. ".") or ""
      return instructions .. current .. " Use Next to keep your current bind."
    end
    if atTarget then
      local wait = Q.hearthCooldown()
      if wait and wait >= 60 then
        return instructions .. " Your hearthstone is ready in " .. math.ceil(wait / 60) .. " min: travel there instead."
      end
      return instructions .. (wait and " Use your hearthstone: it's ready." or " Use your hearthstone if it's ready.")
    end
    if not bind then return instructions .. " Use your hearthstone if you're bound there and it's ready." end
    return instructions .. " Your hearthstone is set to " .. bind .. "."
  end
  if (step.type == "accept" or step.type == "complete") and type(step.elite) == "string"
    and not tostring(step.text or ""):lower():find("elite", 1, true) then
    return (step.text or "") .. " Elite: " .. step.elite .. ". Bring a group or a strong partner."
  end
  if step.away then
    return (step.text or "") .. " Not there? Another player has the escort: wait, or use Skip " .. step.away .. "."
  end
  local lock, st = Q.repLock(step)
  if lock then
    local need = Q.STANDINGS[lock.standing]
    return (step.text or "") .. "\n" .. (step.npc or "The NPC") .. (step.type == "accept" and " only offers this at " or " only takes this at ")
      .. need .. " with " .. lock.name .. "."
      .. (st and (" You're " .. st.label .. ", " .. ns.thousands(Q.STANDING_BASE[lock.standing] - st.total) .. " reputation to go.") or "")
      .. " " .. lock.how .. " Or use Skip until " .. need .. ": the step returns when you're back here with enough."
  end
  if step.type ~= "train" then return step.text end
  local visit = Q.trainVisit(step)
  if not visit then return step.text .. " " .. tostring(step.level or level) .. "." end
  return ns.plain(step.text .. " " .. visit.level .. ": " .. table.concat(visit.spells, ", "))
end
