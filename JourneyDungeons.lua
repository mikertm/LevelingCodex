-- JourneyDungeons.lua: what happens inside a dungeon (J.dungeons, Dg; after JourneySocialPage.lua).
-- JourneyTales tells a run when you leave it (time, bosses, wipes, who came) and Journey.lua each boss.
-- This file follows the run from the inside:
--   journey.delves[dungeon] = { runs, first, last, best, bestBosses, falls, partyFalls, flawless, clutch,
--     bosses[boss] = { k, w, fast }, finds = { { n, q, i, l, t } } (the five best, quality first) }
--   Moments: loot (a blue or better looted inside, or a roll you won), clutch (a boss down while you
--   stood among the fallen, or while you watched from the floor), left / joined (the party changing in
--   the middle of a run), record (a run quicker than every earlier one of the same dungeon, with as
--   many bosses). A boss moment gets how long the fight took ("down in 1:42", flawless when nobody
--   fell); a run moment gets who fell, flawless bosses and the best find; a wipe the last one standing.
--   The Trophies page gets DUNGEON RECORDS; chapters notice the finds, the clutch kills and the leavers.
-- Events are pcall-registered; ASCII, our own wording, all pcall'd.
local _, ns = ...
local Q = ns.quests
local J = ns.journey
if not J then return end
local function try(...) return Q.try(...) end

local Dg = {}
J.dungeons = Dg

Dg.LOOT_QUALITY = 3   -- blue or better is a find worth a line
Dg.ROLL_QUALITY = 2   -- a roll you won counts from green
Dg.CHURN_AFTER = 120  -- the party changing this many seconds into a run is a moment
Dg.FINDS = 5

J.ICON.loot = "INV_Misc_Gem_Sapphire_02"
J.ICON.clutch = "Ability_Warrior_Challange"
J.ICON.left = "Spell_Shadow_Teleport"
J.ICON.joined = "Ability_Warrior_RallyingCry"
J.ICON.record = "INV_Misc_PocketWatch_01"
J.ICON.deeper = "INV_Misc_Map_01"
J.ICON.spotless = "Spell_Holy_DivineSpirit"
J.ICON.regular = "INV_Misc_Key_03"
J.ICON.atlast = "Ability_Warrior_DecisiveStrike"
J.KEEP.atlast = true
Dg.REGULAR = { [5] = true, [10] = true, [25] = true, [50] = true, [100] = true }
Dg.ATLAST = 3 -- wipes on a boss before its first kill is a story
function Dg.nth(n)
  n = tonumber(n) or 0
  local last2, last = n % 100, n % 10
  local suffix = (last2 >= 11 and last2 <= 13) and "th" or (last == 1 and "st" or last == 2 and "nd" or last == 3 and "rd" or "th")
  return n .. suffix
end

local function plain(s) return Q.plain(tostring(s or "")) end
local function now() return J.now() end
local function n0(v) return tonumber(v) or 0 end
local function num(v)
  if type(issecretvalue) == "function" and issecretvalue(v) then return nil end
  return tonumber(v)
end
local function pick(lines, seed, vars) return J.fill(J.pick(lines, seed), vars or {}) end
local function clock(secs)
  secs = math.max(0, math.floor((tonumber(secs) or 0) + 0.5))
  if secs >= 3600 then return math.floor(secs / 3600) .. " h " .. math.floor(secs % 3600 / 60) .. " min" end
  if secs >= 600 then return math.floor(secs / 60 + 0.5) .. " min" end
  return math.floor(secs / 60) .. ":" .. string.format("%02d", secs % 60)
end
Dg.clock = clock

local function journal()
  local j = J.data()
  if type(j.delves) ~= "table" then j.delves = {} end
  return j
end
function Dg.rec(name, make)
  local d = journal().delves
  local r = d[name]
  if type(r) ~= "table" then
    if not make then return nil end
    r = { runs = 0, first = now() }
    d[name] = r
  end
  if type(r.bosses) ~= "table" then r.bosses = {} end
  if type(r.finds) ~= "table" then r.finds = {} end
  return r
end

----------------------------------------------------------------------------
-- The words
----------------------------------------------------------------------------
local LOOT = { "Pulled %item% out of %dungeon%, still warm from its last owner", "Came out of %dungeon% with %item% in your bags",
  "%dungeon% gave up %item%, and you took it gladly", "Found %item% in the depths of %dungeon%",
  "Prised %item% from %dungeon%: worth every wipe", "Walked away from a fallen foe in %dungeon% carrying %item%",
    "Carried %item% up out of %dungeon% and into the light",
    "%dungeon% paid you in %item% for your trouble",
    "%dungeon% had been hoarding %item%. Not any more",
    "Brought %item% back from %dungeon% to show off in town",
    "The best thing about %dungeon% today: %item%" }
local ROLL = { "Won the roll for %item% in %dungeon%. The dice were kind", "The dice smiled in %dungeon%: %item% is yours",
  "Rolled high in %dungeon% and took home %item%", "Need, greed, and a lucky number: %item% from %dungeon%",
    "The dice tumbled your way in %dungeon%: %item%",
    "Out-rolled the party in %dungeon% and walked off with %item%",
    "Fortune favoured you in %dungeon%: %item%, won fair and square",
    "Everyone rolled for %item% in %dungeon%. You rolled best",
    "Won %item% on a roll in %dungeon%; the party said congratulations through gritted teeth" }
local CLUTCH = { "Stood alone among the fallen as %boss% went down in %dungeon%", "Half the party on the floor, and still %boss% fell in %dungeon%",
  "Kept fighting over your friends' bodies until %boss% dropped in %dungeon%", "The last ones standing finished %boss% in %dungeon%",
    "With the healer down, you held on and %boss% fell in %dungeon%",
    "A desperate last stand in %dungeon%, and %boss% lost it",
    "Not much health left, not much party left, and %boss% fell anyway in %dungeon%",
    "Nobody left on their feet but you and a prayer, and %boss% fell in %dungeon%",
    "The party was falling fast, but %boss% fell faster in %dungeon%" }
local FLOOR = { "Watched from the floor as the party finished %boss% in %dungeon%", "Died before %boss% did, but the party won the day in %dungeon%",
  "Lay face down in %dungeon% and listened to %boss% fall. It still counts",
    "Fell before %boss% did in %dungeon%, and the party carried it home",
    "From the floor of %dungeon% you saw %boss% go down. Teamwork",
    "Saw %boss% fall in %dungeon% from a very low angle",
    "You were already dead when %boss% went down in %dungeon%. Still counts" }
local LEFT = { "%who% left the party partway through %dungeon%", "%who% walked out halfway through %dungeon%",
  "%dungeon% lost a member: %who% left mid-run", "One gap in the line in %dungeon%: %who% was gone",
    "%who% dropped out of the run in %dungeon%; the rest pressed on",
    "Somewhere in %dungeon%, %who% decided they had seen enough",
    "%who% left %dungeon% early. Their loss",
    "%who% said goodbye halfway through %dungeon%",
    "The party lost %who% somewhere in %dungeon%" }
local JOINED = { "%who% joined partway through %dungeon% to fill the gap", "A new face in %dungeon%: %who% took the empty spot",
  "%who% came running to %dungeon% to finish the run with you",
    "%who% answered the call and joined you in %dungeon%",
    "Halfway through %dungeon%, %who% arrived to help",
    "%who% caught up with you deep in %dungeon%",
    "Fresh help in %dungeon%: %who% came running" }
local DEEPER = { "Went deeper into %dungeon% than ever before: %bosses% this time", "Further than you had ever been in %dungeon%: %bosses%",
  "%dungeon% gave up more of its secrets: %bosses%, a new mark", "New ground in %dungeon%: %bosses% where before there were fewer",
  "Pressed past your old limit in %dungeon%: %bosses%", "The deeper halls of %dungeon% saw you at last: %bosses%" }
local SPOTLESS = { "Through %dungeon% without a single fall: %bosses%", "Not one death in %dungeon%, and %bosses%. The healer deserves a medal",
  "A clean run of %dungeon%: %bosses% and nobody so much as knelt", "%dungeon%, start to finish, and everyone walked out on their own feet",
  "Spotless: %bosses% in %dungeon% and not a single spirit healer visited", "The party went through %dungeon% like a knife: %bosses%, no falls" }
local REGULAR = { "Your %nth% run through %dungeon%. You know every torch by now", "%dungeon% again: run number %n%. The bosses recognise you",
  "%n% runs of %dungeon% and counting. A regular", "The %nth% trip into %dungeon%. Somebody's looking for a particular drop",
  "Run %n% in %dungeon%: you could give the tour" }
local ATLAST = { "%boss% fell at last in %dungeon%, after %n% wipes", "Finally! %boss% went down in %dungeon% on the attempt after %n% wipes",
  "%n% wipes on %boss%, and then the one that counted", "%boss% had beaten you %n% times in %dungeon%. Not this time",
  "The grudge with %boss% in %dungeon% is settled: down at last, %n% wipes later", "After %n% wipes, %boss% finally knelt in %dungeon%" }
local RECORD = { "Your quickest %dungeon% yet: %bosses% in %time%", "A new best in %dungeon%: %time% for %bosses%",
  "Through %dungeon% faster than ever before: %time%, %bosses%",
    "%dungeon% in %time%, %bosses%: your best run there yet",
    "Nobody has seen you go through %dungeon% that fast: %time%, %bosses%",
    "A new personal best in %dungeon%: %time% for %bosses%",
    "Shaved time off your best in %dungeon%: %time%, %bosses%" }

----------------------------------------------------------------------------
-- The run from the inside
----------------------------------------------------------------------------
local cur -- { name, start, falls, pfalls = { name = n }, bosses, flawless, best, roster = { name = true }, churn = {}, enc }
Dg.lastRun = nil -- { name, at, summary } for the run moment JourneyTales writes as you leave
local dead = {} -- party members dead at the last look (name -> true)

local function partyNow()
  local out = {}
  if try(IsInRaid) == true then return out end
  local n = num(try(GetNumSubgroupMembers)) or 0
  for i = 1, math.min(4, n) do
    local unit = "party" .. i
    local name = try(UnitName, unit)
    if type(name) == "string" and name ~= "" and name ~= "Unknown" and not (J.isForgotten and J.isForgotten(name)) then
      out[#out + 1] = { name = name, unit = unit }
    end
  end
  return out
end
Dg.partyNow = partyNow
local function deadCount()
  local c = try(UnitIsDeadOrGhost, "player") == true and 1 or 0
  for _, p in ipairs(partyNow()) do if try(UnitIsDeadOrGhost, p.unit) == true then c = c + 1 end end
  return c
end

local function rosterSet()
  local set = {}
  for _, p in ipairs(partyNow()) do set[p.name] = true end
  return set
end

local function summary(r)
  local bits = {}
  local fallen = {}
  for name, n in pairs(r.pfalls) do fallen[#fallen + 1] = { name, n } end
  table.sort(fallen, function(a, b) if a[2] ~= b[2] then return a[2] > b[2] end return a[1] < b[1] end)
  if r.falls > 0 then bits[#bits + 1] = "you fell " .. (r.falls == 1 and "once" or (r.falls .. " times")) end
  if fallen[1] then
    bits[#bits + 1] = plain(fallen[1][1]) .. " fell " .. (fallen[1][2] == 1 and "once" or (fallen[1][2] .. " times"))
  end
  if r.flawless > 0 then bits[#bits + 1] = r.flawless .. (r.flawless == 1 and " flawless boss" or " flawless bosses") end
  if r.best then bits[#bits + 1] = "best find " .. r.best.n end
  if #r.churn > 0 then bits[#bits + 1] = #r.churn == 1 and "one change of company" or (#r.churn .. " changes of company") end
  return table.concat(bits, "; ")
end
Dg.summary = summary

local function startRun(name)
  cur = { name = name, start = now(), falls = 0, pfalls = {}, bosses = 0, flawless = 0, roster = rosterSet(), churn = {},
    churned = {} }
  dead = {}
  for _, p in ipairs(partyNow()) do if try(UnitIsDeadOrGhost, p.unit) == true then dead[p.name] = true end end
end

local function finishRun()
  local r = cur
  cur = nil
  if not r then return end
  local secs = now() - r.start
  if r.bosses == 0 and secs < 300 then return end
  local rec = Dg.rec(r.name, true)
  rec.runs = n0(rec.runs) + 1
  rec.last = now()
  rec.falls = n0(rec.falls) + r.falls
  local pf = 0
  for _, n in pairs(r.pfalls) do pf = pf + n end
  rec.partyFalls = n0(rec.partyFalls) + pf
  rec.flawless = n0(rec.flawless) + r.flawless
  local oldBest = n0(rec.bestBosses)
  local bossText = r.bosses == 1 and "one boss down" or (r.bosses .. " bosses down")
  if rec.runs >= 2 and r.bosses > oldBest and oldBest > 0 then
    J.add("deeper", pick(DEEPER, r.name .. now(), { dungeon = r.name, bosses = bossText }), "Was " .. oldBest, { who = r.name, n = r.bosses })
  end
  if r.bosses >= 2 and r.falls == 0 and pf == 0 then
    rec.spotless = n0(rec.spotless) + 1
    J.add("spotless", pick(SPOTLESS, r.name .. now(), { dungeon = r.name, bosses = bossText }), "No falls", { who = r.name, n = r.bosses })
  end
  if Dg.REGULAR[rec.runs] then
    J.add("regular", pick(REGULAR, r.name .. rec.runs, { dungeon = r.name, n = tostring(rec.runs), nth = Dg.nth(rec.runs) }),
      "Run " .. rec.runs, { who = r.name, n = rec.runs })
  end
  -- a record: quicker than every earlier run that downed as many bosses (not on the first run)
  if r.bosses > 0 then
    local beat = rec.best and r.bosses >= n0(rec.bestBosses) and secs < n0(rec.best) * 0.95 and secs >= 120
    if beat then
      local bosses = r.bosses == 1 and "one boss" or (r.bosses .. " bosses")
      J.add("record", pick(RECORD, r.name .. now(), { dungeon = r.name, time = clock(secs), bosses = bosses }),
        "Was " .. clock(rec.best), { who = r.name, n = r.bosses })
    end
    if not rec.best or r.bosses > n0(rec.bestBosses) or (r.bosses == n0(rec.bestBosses) and secs < n0(rec.best)) then
      rec.best, rec.bestBosses = secs, r.bosses
    end
  end
  Dg.lastRun = { name = r.name, at = GetTime(), summary = summary(r), run = r }
end

-- JourneyTales writes the run moment as you leave: it gets the inside story.
do
  local add = J.add
  J.add = function(kind, text, detail, extra)
    local e = add(kind, text, detail, extra)
    if type(e) == "table" and kind == "run" then
      local r = cur and cur.name == e.who and cur or nil
      local s = r and summary(r)
      if not s and Dg.lastRun and Dg.lastRun.name == e.who and GetTime() - Dg.lastRun.at < 15 then s = Dg.lastRun.summary end
      if s and s ~= "" then e.d = plain((e.d and (e.d .. "; ") or "") .. s) end
    end
    return e
  end
end

local function enteredWorld()
  local name, kind = try(ns.instanceInfo)
  name = type(name) == "string" and name ~= "" and plain(name) or nil
  if cur and (kind ~= "party" and kind ~= "raid" or name ~= cur.name) then finishRun() end
  if (kind == "party" or kind == "raid") and name and not cur then startRun(name) end
end
Dg.enteredWorld = enteredWorld

-- The latest moment of a kind naming who, written in the last few seconds.
local function latest(kind, who)
  local events = J.data().events
  for i = #events, math.max(1, #events - 12), -1 do
    local e = events[i]
    if e.k == kind and (not who or e.who == who) and now() - n0(e.t) <= 10 then return e end
  end
end

local function encounterStart(id, boss)
  boss = ns.enEncounter(boss, id)
  if not cur or type(boss) ~= "string" then return end
  local falls = cur.falls
  for _, n in pairs(cur.pfalls) do falls = falls + n end
  cur.enc = { boss = boss, at = GetTime(), falls = falls }
end

local function encounterEnd(id, boss, _, _, success)
  boss = ns.enEncounter(boss, id)
  if not cur or type(boss) ~= "string" then return end
  local enc = cur.enc and cur.enc.boss == boss and cur.enc or nil
  cur.enc = nil
  local rec = Dg.rec(cur.name, true)
  local b = rec.bosses[boss]
  if type(b) ~= "table" then b = {}; rec.bosses[boss] = b end
  local won = success == 1 or success == true
  local falls = cur.falls
  for _, n in pairs(cur.pfalls) do falls = falls + n end
  local dur = enc and (GetTime() - enc.at) or nil
  if not won then
    b.w = n0(b.w) + 1
    -- the last one standing: you lived, everyone else didn't
    local others = partyNow()
    local down = 0
    for _, p in ipairs(others) do if try(UnitIsDeadOrGhost, p.unit) == true then down = down + 1 end end
    if #others > 0 and down == #others and try(UnitIsDeadOrGhost, "player") ~= true then
      ns.after(0.3, function()
        local e = latest("wipe", boss)
        if e and not (e.d or ""):find("last one standing", 1, true) then
          e.d = plain((e.d and (e.d .. "; ") or "") .. "you were the last one standing")
          J.version = (J.version or 0) + 1
        end
      end)
      cur.lastStanding = (cur.lastStanding or 0) + 1
      rec.lastStanding = n0(rec.lastStanding) + 1
    end
    return
  end
  cur.bosses = cur.bosses + 1
  b.k = n0(b.k) + 1
  if b.k == 1 and n0(b.w) >= Dg.ATLAST then
    J.add("atlast", pick(ATLAST, boss .. now(), { boss = plain(boss), dungeon = cur.name, n = tostring(n0(b.w)) }),
      n0(b.w) .. " wipes before", { who = plain(boss), n = n0(b.w) })
  end
  if dur and dur > 3 and (not b.fast or dur < b.fast) then b.fast = math.floor(dur + 0.5) end
  local flawless = enc and falls == enc.falls
  if flawless then cur.flawless = cur.flawless + 1 end
  -- who was still up when it fell
  local others = partyNow()
  local down = 0
  for _, p in ipairs(others) do if try(UnitIsDeadOrGhost, p.unit) == true then down = down + 1 end end
  local meDown = try(UnitIsDeadOrGhost, "player") == true
  local dungeon = cur.name
  if #others >= 2 and down >= 2 and not meDown then
    rec.clutch = n0(rec.clutch) + 1
    J.add("clutch", pick(CLUTCH, boss .. now(), { boss = plain(boss), dungeon = dungeon }), down .. " of the party down", { who = plain(boss) })
  elseif meDown and #others > 0 and down < #others then
    J.add("clutch", pick(FLOOR, boss .. now(), { boss = plain(boss), dungeon = dungeon }), "You fell; the party won", { who = plain(boss) })
  end
  -- the boss moment (Journey.lua writes it on the same event): how long it took
  if dur and dur > 3 then
    ns.after(0.3, function()
      local e = latest("boss", boss)
      if e and not e.dur then
        e.dur = math.floor(dur + 0.5)
        e.d = plain((e.d and (e.d .. ", ") or "") .. "down in " .. clock(dur) .. (flawless and ", nobody fell" or ""))
        J.version = (J.version or 0) + 1
      end
    end)
  end
end

local function playerDead()
  if cur then cur.falls = cur.falls + 1 end
end

-- A blue or better looted inside (a green or better won on a roll): a moment, and the dungeon's finds.
local function itemFrom(link)
  if type(link) ~= "string" then return nil end
  local id = tonumber(link:match("item:(%d+)"))
  local name = link:match("%[(.-)%]")
  local q
  if ns.itemInfo then
    local ok, iname, _, quality = pcall(ns.itemInfo, id or link)
    if ok then
      q = num(quality)
      name = name or iname
    end
  end
  if not name or name == "" then return nil end
  return { n = plain(name), i = id, q = q }
end
Dg.itemFrom = itemFrom

local function keepFind(rec, it)
  table.insert(rec.finds, { n = it.n, q = it.q, i = it.i, l = J.level(), t = now() })
  table.sort(rec.finds, function(a, b)
    if n0(a.q) ~= n0(b.q) then return n0(a.q) > n0(b.q) end
    return n0(a.t) > n0(b.t)
  end)
  while #rec.finds > Dg.FINDS do table.remove(rec.finds) end
end

function Dg.loot(link, won)
  if not cur then return end
  local it = itemFrom(link)
  if not it or not it.q then return end
  if it.q < (won and Dg.ROLL_QUALITY or Dg.LOOT_QUALITY) then return end
  local rec = Dg.rec(cur.name, true)
  keepFind(rec, it)
  if not cur.best or n0(it.q) > n0(cur.best.q) then cur.best = it end
  local dungeon = cur.name
  -- JourneyDeeds writes a first blue or epic from your bags: that moment tells it then
  ns.after(2, function()
    local events = J.data().events
    for i = #events, math.max(1, #events - 8), -1 do
      local e = events[i]
      if e.k == "first" and (e.i == it.i or e.n == it.n) and now() - n0(e.t) < 15 then return end
    end
    J.add("loot", pick(won and ROLL or LOOT, it.n .. now(), { item = it.n, dungeon = dungeon }),
      (won and "Won on a roll" or "Looted") .. (it.q >= 4 and ", epic" or it.q == 3 and ", rare" or ""),
      { who = dungeon, i = it.i, iq = it.q })
  end)
end

local function lootLine(text)
  if not cur or type(text) ~= "string" then return end
  local read = J.tales and J.tales.read
  if not read then return end
  local a = read(text, "LOOT_ROLL_YOU_WON", "You won: %s")
  if a then Dg.loot(a[1], true); return end
  a = read(text, "LOOT_ITEM_SELF_MULTIPLE", "You receive loot: %sx%d.")
    or read(text, "LOOT_ITEM_SELF", "You receive loot: %s.")
    or read(text, "LOOT_ITEM_PUSHED_SELF", "You receive item: %s.")
  if a then Dg.loot(a[1], false) end
end

-- The party in the middle of a run: someone leaves, someone fills the gap; and who falls.
local function rosterChanged()
  if not cur then return end
  local nowSet = rosterSet()
  local any = next(nowSet) ~= nil
  local early = now() - cur.start < Dg.CHURN_AFTER
  if any and not early then
    for name in pairs(cur.roster) do
      if not nowSet[name] and not cur.churned["l:" .. name] then
        cur.churned["l:" .. name] = true
        cur.churn[#cur.churn + 1] = name
        J.add("left", pick(LEFT, name .. cur.start, { who = plain(name), dungeon = cur.name }), "Left mid-run", { who = name })
      end
    end
    for name in pairs(nowSet) do
      if not cur.roster[name] and not cur.churned["j:" .. name] then
        cur.churned["j:" .. name] = true
        cur.churn[#cur.churn + 1] = name
        J.add("joined", pick(JOINED, name .. cur.start, { who = plain(name), dungeon = cur.name }), "Joined mid-run", { who = name })
      end
    end
  end
  -- you left the group (or it broke up): keep the last roster for the run's story
  if any then cur.roster = nowSet end
end

local function tick()
  if not cur then return end
  for _, p in ipairs(partyNow()) do
    local isDead = try(UnitIsDeadOrGhost, p.unit) == true
    if isDead and not dead[p.name] then cur.pfalls[p.name] = n0(cur.pfalls[p.name]) + 1 end
    dead[p.name] = isDead or nil
  end
end

----------------------------------------------------------------------------
-- The Trophies page: DUNGEON RECORDS
----------------------------------------------------------------------------
function Dg.list()
  local out = {}
  for name, r in pairs(journal().delves) do
    if type(r) == "table" and n0(r.runs) > 0 then out[#out + 1] = { name = name, r = r } end
  end
  table.sort(out, function(a, b)
    if n0(a.r.runs) ~= n0(b.r.runs) then return n0(a.r.runs) > n0(b.r.runs) end
    return a.name < b.name
  end)
  return out
end

local function recordsCard(V, y)
  local U, C, W = V.U, V.C, V.W
  local list = Dg.list()
  y = y + U.sectionTitle("DUNGEON RECORDS", y, #list > 0 and (#list == 1 and "One dungeon" or (#list .. " dungeons")) or "Into the deep")
  if #list == 0 then
    return y + U.T("Every dungeon you finish gets a line here: runs, bosses, your quickest time, who fell and the best thing "
      .. "you carried out.", 10, y, W - 20, "small", C.inkSoft) + 10
  end
  for i = 1, math.min(8, #list) do
    local it = list[i]
    local r = it.r
    local kills = 0
    for _, b in pairs(r.bosses) do kills = kills + n0(type(b) == "table" and b.k) end
    local top = r.finds[1]
    U.icon(top and J.draw.itemIcon(top.i, J.ICON.run) or J.ICON.run, 10, y, 22, plain(it.name), top and ("Best find: " .. top.n) or nil)
    U.T(plain(it.name), 40, y + 1, W - 160, "body", C.ink)
    U.T(r.best and ("best " .. clock(r.best)) or "", 40, y + 1, W - 50, "small", C.inkSoft, "RIGHT")
    local bits = { n0(r.runs) .. (n0(r.runs) == 1 and " run" or " runs"), kills .. (kills == 1 and " boss" or " bosses") }
    if n0(r.flawless) > 0 then bits[#bits + 1] = n0(r.flawless) .. " flawless" end
    if n0(r.falls) > 0 then bits[#bits + 1] = "you fell " .. n0(r.falls) end
    if n0(r.partyFalls) > 0 then bits[#bits + 1] = "the party fell " .. n0(r.partyFalls) end
    if n0(r.clutch) > 0 then bits[#bits + 1] = n0(r.clutch) .. " clutch" end
    local h = U.T(table.concat(bits, ", ") .. (top and (".  Best find: " .. top.n) or "."), 40, y + 18, W - 50, "small", C.inkSoft)
    y = y + math.max(38, h + 24)
  end
  if #list > 8 then y = y + U.T("... and " .. (#list - 8) .. " more.", 10, y, W - 20, "small", C.inkSoft) + 6 end
  return y + 6
end
J.moreTrophies = J.moreTrophies or {}
J.moreTrophies[#J.moreTrophies + 1] = recordsCard
J.moreTrophies[#J.moreTrophies + 1] = function(V, y)
  if not (J.tales and J.tales.momentsCard) then return y end
  return J.tales.momentsCard("IN THE DEEP", { loot = true, clutch = true, record = true, left = true, joined = true, deeper = true,
    spotless = true, regular = true, atlast = true },
    "What happened inside your runs: the finds, the clutch kills, clean runs, quickest runs, old foes beaten at last and the party coming and going.")(V, y)
end

----------------------------------------------------------------------------
-- What a chapter notices
----------------------------------------------------------------------------
local Vo = J.voice
if Vo and Vo.M and Vo.noticers then
  local NEW = {
    dgLoot = {
      chronicle = { "From %d% %name% carried out %i%.", "Among the spoils of %d% was %i%." },
      fireside = { "And you came out of %d% with %i%. Not a bad haul.", "%I% from %d%. You kept looking at it in your bags.",
        "The best bit of %d%? %I%, obviously." },
      bard = { "From the deep of %d% came %i%, bright as a promise.", "%D% gave up %i%, and the song grew richer." } },
    dgClutch = {
      chronicle = { "Once, %b% was overcome while most of the company lay fallen.", "%B% fell though the party was nearly spent." },
      fireside = { "Then there was %b%: half the party on the floor and somehow you won anyway.",
        "You'll be telling the %b% story for a while: bodies everywhere, and it still went down." },
      bard = { "Over fallen friends the fight went on, and %b% fell at the last.", "When all seemed lost, %b% was the one who fell." } },
    dgChurn = {
      chronicle = { "The company changed during the descent: %who% departed or arrived mid-run." },
      fireside = { "People came and went mid-run (%who%), the way they do.", "The party didn't stay the same all the way through: %who%." },
      bard = { "Some left the deep road and others took it up: %who%." } },
    dgDeeper = {
      chronicle = { "%name% went deeper into %d% than ever before.", "In %d% the company passed its old furthest mark." },
      fireside = { "You got further into %d% than you ever had. New rooms, new trouble.", "Deeper into %d% than last time. Progress." },
      bard = { "Past the old mark in %d% the hero went, into halls unseen.", "Deeper than before, %d% opened its doors." } },
    dgSpotless = {
      chronicle = { "A run through %d% ended without a single fall.", "In %d% the whole company lived from start to finish." },
      fireside = { "%D% without one death. Somebody buy the healer a drink.", "Not a single fall in %d%. That almost never happens.",
        "You went through %d% and nobody died. Write that down." },
      bard = { "Through %d% they passed, and death found no one.", "Not one fell in %d%; the song names every one of them." } },
    dgRegular = {
      chronicle = { "%name% made a %nth% journey into %d%.", "By this chapter %d% had been run %n% times." },
      fireside = { "Your %nth% run of %d%. The skeletons know you by name.", "%D% again, run number %n%. You know where the traps are." },
      bard = { "A %nth% time down into %d%, and the stones remembered.", "%N% times into %d%; the deep knows the hero's step." } },
    dgAtLast = {
      chronicle = { "%B% was overcome at last, after %n% failures.", "After %n% wipes the company defeated %b%." },
      fireside = { "And %b% finally went down, after %n% wipes. You earned that one.", "%N% wipes on %b%, then victory. Worth every repair bill." },
      bard = { "%N% times %b% stood over the fallen; the next, %b% fell.", "At last, at last: %b% knelt after %n% failures." } },
    dgRecord = {
      chronicle = { "A run through %d% was the quickest on record." },
      fireside = { "And a personal best in %d%. Somebody knew the way.", "Your quickest %d% yet. You barely stopped to loot." },
      bard = { "Swift as a rumour through %d% the hero went, swifter than ever before." } },
  }
  for slot, voices in pairs(NEW) do
    Vo.M[slot] = Vo.M[slot] or {}
    for voice, list in pairs(voices) do
      local to = Vo.M[slot][voice] or {}
      Vo.M[slot][voice] = to
      for _, line in ipairs(list) do to[#to + 1] = line end
    end
  end
  local function capital(s) return (tostring(s or ""):gsub("^%l", string.upper)) end
  Vo.noticers[#Vo.noticers + 1] = function(c)
    local loot, clutch, churn, record = nil, nil, {}, nil
    for _, e in ipairs(c.events) do
      if e.k == "loot" and (not loot or n0(e.iq) > n0(loot.iq)) then loot = e end
      if e.k == "clutch" and type(e.who) == "string" then clutch = e end
      if (e.k == "left" or e.k == "joined") and type(e.who) == "string" and #churn < 3 then churn[#churn + 1] = plain(e.who) end
      if e.k == "record" and type(e.who) == "string" then record = e end
    end
    if loot and loot.s then
      local item = loot.s:match("^Pulled (.-) out of") or loot.s:match("with (.-) in your bags") or loot.s:match("gave up (.-), and")
        or loot.s:match("^Found (.-) in the depths") or loot.s:match("^Prised (.-) from") or loot.s:match("carrying (.-)$")
        or loot.s:match("roll for (.-) in ") or loot.s:match(": (.-) is yours") or loot.s:match("took home (.-)$")
        or loot.s:match("number: (.-) from")
      if item and type(loot.who) == "string" then
        c.add(n0(loot.iq) >= 4 and 9 or 6, 4, "dgLoot", { i = item, I = capital(item), d = plain(loot.who), D = capital(plain(loot.who)) })
      end
    end
    if clutch then c.add(8, 4, "dgClutch", { b = plain(clutch.who), B = capital(plain(clutch.who)) }) end
    if #churn > 0 then c.add(3, 7, "dgChurn", { who = table.concat(churn, ", ") }) end
    if record then c.add(6, 4, "dgRecord", { d = plain(record.who) }) end
    local deeper, spotless, regular, atlast
    for _, e in ipairs(c.events) do
      if type(e.who) == "string" then
        if e.k == "deeper" then deeper = e elseif e.k == "spotless" then spotless = e
        elseif e.k == "regular" then regular = e elseif e.k == "atlast" then atlast = e end
      end
    end
    local say = J.lore and J.lore.say or tostring
    if atlast then
      c.add(8.8, 4.2, "dgAtLast", { b = plain(atlast.who), B = capital(plain(atlast.who)), n = say(n0(atlast.n)), N = capital(say(n0(atlast.n))) })
      c.drop("wipeThenWin")
    end
    if spotless then c.add(6.5, 4.1, "dgSpotless", { d = plain(spotless.who), D = capital(plain(spotless.who)) }) end
    if deeper then c.add(5.5, 4.1, "dgDeeper", { d = plain(deeper.who) }) end
    if regular then
      c.add(5, 4.1, "dgRegular", { d = plain(regular.who), D = capital(plain(regular.who)), n = say(n0(regular.n)),
        N = capital(say(n0(regular.n))), nth = Dg.nth(n0(regular.n)) })
      c.drop("dungeonRuns")
    end
  end
end

do
  local F = J.FILTER_KINDS
  if type(F) == "table" and F[3] then F[3].deeper = true; F[3].spotless = true; F[3].regular = true; F[3].atlast = true end
  for _, lay in ipairs(type(J.LAYERS) == "table" and J.LAYERS or {}) do
    if lay.key == "battles" and lay.kinds then
      lay.kinds.deeper = true; lay.kinds.spotless = true; lay.kinds.regular = true; lay.kinds.atlast = true
    end
  end
  local Lr = J.lore
  if Lr and type(Lr.CARD_KINDS) == "table" then Lr.CARD_KINDS.atlast = "At last" end
end

----------------------------------------------------------------------------
-- Start
----------------------------------------------------------------------------
local HANDLERS = {
  PLAYER_ENTERING_WORLD = enteredWorld,
  ZONE_CHANGED_NEW_AREA = enteredWorld,
  ENCOUNTER_START = encounterStart,
  ENCOUNTER_END = encounterEnd,
  PLAYER_DEAD = playerDead,
  CHAT_MSG_LOOT = lootLine,
  GROUP_ROSTER_UPDATE = rosterChanged,
}

local frame
function ns.startJourneyDungeons()
  if frame then return end
  journal()
  frame = CreateFrame("Frame")
  for event in pairs(HANDLERS) do pcall(frame.RegisterEvent, frame, event) end
  if ns.perfWatch then ns.perfWatch(frame, "JourneyDungeons.lua") end
  frame:SetScript("OnEvent", function(_, event, ...)
    local ok, err = pcall(HANDLERS[event], ...)
    if not ok and not Dg.errored then Dg.errored = true; ns.sayAs("journey", "journey dungeons error: " .. plain(err)) end
  end)
  pcall(enteredWorld)
  ns.every(1, function()
    local ok, err = pcall(tick)
    if not ok and not Dg.errored then Dg.errored = true; ns.sayAs("journey", "journey dungeons error: " .. plain(err)) end
  end)
end

function ns.journeyDungeonsDebugLines()
  local list = Dg.list()
  return { "journey dungeons: " .. #list .. " dungeons on record"
    .. (cur and (", in " .. cur.name .. " (" .. cur.bosses .. " bosses, " .. cur.falls .. " falls, " .. cur.flawless .. " flawless)") or "") }
end
