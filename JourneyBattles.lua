-- JourneyBattles.lua: the field of honour (J.battles, Bt; after JourneyRoadside.lua).
-- Everything here is what the client reports: battleground entries and results (JourneyTales writes the bg
-- moments; this file wraps J.add to add to them), honorable kills (CHAT_MSG_COMBAT_HONOR_GAIN), deaths to
-- other players (Journey's pvp death moment) and duels (JourneyTales' duel moment).
--   battlegrounds  journey.field.bgs[name] = { n, won, lost, hk, quick, last }: the first visit and the first
--                  win at each field get their own words, a win after Bt.SLUMP losses is a comeback, a losing
--                  run of Bt.SLUMP or more gets a wry line, and the result's detail adds the honorable kills of
--                  the match and how long it took
--   streak         Bt.STREAKS wins in a row at battlegrounds or in duels (e.who = "battlegrounds"/"duels")
--   revenge        an honorable kill of a player who killed you since you last killed them
--   rampage        Bt.RAMPAGE_N honorable kills within Bt.RAMPAGE_SECS outside an instance (one per Bt.RAMPAGE_GAP)
--   duels          a win over someone who beat you before is a rematch (journey.field.duelists)
-- Chapters, Today's entry and Trophies (THE FIELD OF HONOUR) tell them. ASCII, our own wording, all pcall'd.
local _, ns = ...
local Q = ns.quests
local J = ns.journey
if not J then return end
local function try(...) return Q.try(...) end

local Bt = {}
J.battles = Bt

Bt.STREAKS = { [3] = true, [5] = true, [10] = true, [15] = true, [20] = true, [30] = true, [50] = true }
Bt.SLUMP = 3
Bt.RAMPAGE_N = 3
Bt.RAMPAGE_SECS = 180
Bt.RAMPAGE_GAP = 1800
Bt.QUICK = 600 -- a win in under ten minutes is a rout

J.ICON.streak = "INV_BannerPVP_02"
J.ICON.revenge = "Ability_Warrior_Revenge"
J.ICON.rampage = "Racial_Orc_BerserkerStrength"
J.KEEP.streak = true
J.KEEP.revenge = true

local function plain(s) return Q.plain(tostring(s or "")) end
local function now() return J.now() end
local function n0(v) return tonumber(v) or 0 end
local function journal()
  local j = J.data()
  local f = j.field
  if type(f) ~= "table" then f = {}; j.field = f end
  if type(f.bgs) ~= "table" then f.bgs = {} end
  if type(f.foes) ~= "table" then f.foes = {} end
  if type(f.duelists) ~= "table" then f.duelists = {} end
  return j, f
end
local function zone()
  local _, land = J.here()
  return land and plain(land) or "the wilds"
end
local function pick(lines, seed, kind, vars)
  if J.fresh then return J.fresh(lines, seed, kind, vars) end
  return J.fill(J.pick(lines, seed), vars)
end
local function first(name)
  name = plain(name)
  if J.social and J.social.firstName then return J.social.firstName(name) or name end
  return (name:match("^([^%s%-]+)") or name)
end
local function minutes(sec)
  local m = math.floor(n0(sec) / 60 + 0.5)
  if m < 60 then return m .. " min" end
  return math.floor(m / 60) .. " h " .. (m % 60) .. " min"
end
local function sides()
  local faction = try(UnitFactionGroup, "player")
  local side = faction == "Horde" and "Horde" or "Alliance"
  return side, side == "Horde" and "Alliance" or "Horde"
end

----------------------------------------------------------------------------
-- The words
----------------------------------------------------------------------------
local FIRST_IN = { "Set foot on the field at %bg% for the first time", "Your first time at %bg%: everything was loud and nothing was clear",
  "Heard the horns of %bg% for the first time and ran towards them", "New ground: the first charge across %bg%",
  "Arrived at %bg% for the first time, a little lost and very keen", "First taste of %bg%: mud, banners and shouting",
  "Walked onto %bg% for the first time and learned where the graveyards are",
  "Your first battle at %bg%. The veterans looked at you and nodded" }
local FIRST_WIN = { "Your first victory at %bg%: the %side% held the field", "Won at %bg% for the first time, and the %side% roared",
  "The first win at %bg%! The %side% will remember that one", "%bg% fell to the %side% at last, your first win there",
  "Tasted victory at %bg% for the first time, under the banner of the %side%", "Your first win at %bg%. The %side% cheered, and so did you",
  "%bg%, won at last for the %side%: the first of many, perhaps" }
local COMEBACK = { "After %n% defeats in a row, victory at %bg%", "The losing run ended at %bg%: the %side% won the day",
  "Broke a run of %n% losses with a win at %bg%", "Finally! %n% losses, then the %side% took %bg%",
  "%bg% turned the tide: a win after %n% defeats", "The %foe% had won %n% times running. At %bg%, their luck ran out" }
local SLUMP = { "Another loss at %bg%, %n% in a row now. The %foe% are having a good week",
  "%n% defeats running, the latest at %bg%. Nobody is singing on the march home",
  "Lost %bg% too. That's %n% in a row, and the queue is calling again",
  "The %foe% took %bg%: %n% losses on the trot", "%n% battles, %n% defeats, and %bg% was the latest. Chin up",
  "Beaten at %bg% again: %n% straight. The tide has to turn sometime" }
local ROUT = { "A rout at %bg%: the %side% won in %time%", "Swept the %foe% from %bg% in %time%",
  "%bg% won in %time%. The %foe% barely found their boots", "Over almost before it began: %bg% to the %side% in %time%",
  "The %foe% broke fast at %bg%: %time% and done" }
local HK_WIN = { "Took %hk% honorable kills at %bg%, and the %side% carried the day", "%hk% of the %foe% fell to you at %bg%, and the field was won",
  "Won %bg% with %hk% honorable kills to your name", "The %side% won %bg%; you saw to %hk% of the %foe% yourself",
  "%hk% honorable kills and a victory at %bg%. A good day's soldiering" }
local HK_LOSS = { "Lost %bg%, but %hk% of the %foe% went down to you first", "%hk% honorable kills at %bg%, and still the %foe% won",
  "The %foe% took %bg%, though you made %hk% of them pay", "Defeat at %bg%, with %hk% honorable kills to soften it" }
local STREAK_BG = { "%n% battlegrounds won in a row, the latest at %bg%", "A winning streak: %n% victories straight, the latest at %bg%",
  "%n% wins on the trot for the %side%; %bg% was the latest", "Unbeaten in %n% battles now. %bg% made it %n%",
  "The %foe% can't stop you: %n% battleground wins in a row", "%n% straight victories. The queue fears your name" }
local STREAK_DUEL = { "%n% duels won in a row; %name% was the latest to fall", "Unbeaten in %n% duels now, the latest against %name%",
  "%name% made it %n% duel wins in a row. Who's next?", "A duelling streak: %n% straight wins, %name% the latest",
  "%n% challengers, %n% defeats. %name% was number %n%" }
local REVENGE = { "Paid %who% back in %zone%: they killed you once, and now they know", "%who% killed you before. In %zone%, you returned the favour",
  "Revenge on %who% in %zone%, served cold", "Settled the score with %who% in %zone%",
  "Found %who% again in %zone%, and this time you won", "%who% had it coming since last time. %zone% saw it delivered",
  "An old debt paid in %zone%: %who% fell to you", "%who% remembered you. In %zone%, they'll remember you better" }
local RAMPAGE = { "Cut through %n% of the %foe% in %zone% in a few minutes", "%n% honorable kills in a single skirmish in %zone%",
  "A rampage in %zone%: %n% of the %foe% fell in a row", "The %foe% came at you in %zone%, %n% of them, and none walked away",
  "%zone% saw you at your fiercest: %n% kills, one fight", "Held the road in %zone% against %n% of the %foe%" }
local REMATCH = { "Got your rematch against %name% in %zone%, and won it", "%name% beat you once. Not this time, not in %zone%",
  "Evened the score with %name% in a duel in %zone%", "A rematch with %name% in %zone%, and the result went your way",
  "Turned the tables on %name% in %zone%: the duel was yours" }

----------------------------------------------------------------------------
-- Battlegrounds: the match from the inside
----------------------------------------------------------------------------
local match -- { name, start, hk }

local function bgName()
  local name, kind = try(GetInstanceInfo)
  if kind ~= "pvp" or type(name) ~= "string" or name == "" then return nil end
  return plain(name)
end

local function enteredWorld()
  local name = bgName()
  if match and match.name ~= name then match = nil end
  if name and not match then match = { name = name, start = now(), hk = 0 } end
end
Bt.enteredWorld = enteredWorld

local function rec(name)
  local _, f = journal()
  local r = f.bgs[name]
  if type(r) ~= "table" then r = { n = 0, won = 0, lost = 0, hk = 0 }; f.bgs[name] = r end
  return r
end

-- a streak moment for battlegrounds or duels
local function streakMoment(what, n, vars)
  if not Bt.STREAKS[n] then return end
  local lines = what == "duels" and STREAK_DUEL or STREAK_BG
  vars.n = tostring(n)
  J.add("streak", pick(lines, what .. n .. now(), "streak", vars), n .. " " .. what .. " won in a row", { who = what, n = n })
end

local function bgResult(e, won)
  local name = (match and match.name) or bgName()
  if not name then return end
  local _, f = journal()
  local r = rec(name)
  local side, foe = sides()
  local before = n0(f.streak)
  local hk = match and match.hk or 0
  local secs = match and (now() - n0(match.start)) or nil
  r.last = now()
  local vars = { bg = name, side = side, foe = foe, hk = tostring(hk), time = secs and minutes(secs) or "" }
  local text
  if won then
    r.won = n0(r.won) + 1
    f.streak = before > 0 and before + 1 or 1
    if secs and secs >= 120 and (not r.quick or secs < n0(r.quick)) then r.quick = math.floor(secs) end
    if r.won == 1 then text = pick(FIRST_WIN, name .. "firstwin", "bg", vars); e.bf = 1
    elseif before <= -Bt.SLUMP then vars.n = tostring(-before); text = pick(COMEBACK, name .. now(), "bg", vars)
    elseif secs and secs >= 120 and secs < Bt.QUICK then text = pick(ROUT, name .. now(), "bg", vars)
    elseif hk >= 10 then text = pick(HK_WIN, name .. now(), "bg", vars) end
  else
    r.lost = n0(r.lost) + 1
    f.streak = before < 0 and before - 1 or -1
    if f.streak <= -Bt.SLUMP then vars.n = tostring(-f.streak); text = pick(SLUMP, name .. now(), "bg", vars)
    elseif hk >= 8 then text = pick(HK_LOSS, name .. now(), "bg", vars) end
  end
  f.best = math.max(n0(f.best), n0(f.streak))
  f.worst = math.min(n0(f.worst), n0(f.streak))
  if text then e.s = text end
  local bits = {}
  if hk > 0 then bits[#bits + 1] = hk == 1 and "1 honorable kill" or (hk .. " honorable kills") end
  if secs and secs >= 60 then bits[#bits + 1] = minutes(secs) end
  if #bits > 0 then e.d = plain((e.d or "") .. ", " .. table.concat(bits, ", ")) end
  e.hk = hk > 0 and hk or nil
  e.bg = name
  J.version = (J.version or 0) + 1
  if won then streakMoment("battlegrounds", f.streak, vars) end
  match = nil
end

local function bgEntry(e)
  local name = bgName()
  if not name then return end
  if not match or match.name ~= name then match = { name = name, start = now(), hk = 0 } end
  local r = rec(name)
  r.n = n0(r.n) + 1
  if r.n == 1 then e.s = pick(FIRST_IN, name .. "first", "bg", { bg = name }) end
end

----------------------------------------------------------------------------
-- Honorable kills, revenge, rampages
----------------------------------------------------------------------------
local recent = {} -- times of world honorable kills
function Bt.honor(text)
  local read = J.tales and J.tales.read
  local a = read and read(text, "COMBATLOG_HONORGAIN", "%s dies, honorable kill Rank: %s (Estimated Honor Points: %d)")
  local victim = a and a[1] or (type(text) == "string" and text:match("^(.-) dies"))
  if not victim or victim == "" then return end
  victim = plain(victim)
  local _, f = journal()
  f.hk = n0(f.hk) + 1
  if match then
    match.hk = match.hk + 1
    local r = rec(match.name)
    r.hk = n0(r.hk) + 1
  end
  local key = first(victim)
  local foe = f.foes[key]
  if type(foe) == "table" then
    foe.slain = n0(foe.slain) + 1
    if foe.owed then
      foe.owed = nil
      f.revenge = n0(f.revenge) + 1
      J.add("revenge", pick(REVENGE, key .. now(), "revenge", { who = victim, zone = zone() }),
        "They had killed you " .. (n0(foe.killedMe) == 1 and "once" or (n0(foe.killedMe) .. " times")), { who = victim, pvp = true })
    end
  end
  local _, kind = try(GetInstanceInfo)
  if match or (type(kind) == "string" and kind ~= "none" and kind ~= "") then return end
  local t = now()
  recent[#recent + 1] = t
  while recent[1] and t - recent[1] > Bt.RAMPAGE_SECS do table.remove(recent, 1) end
  if #recent >= Bt.RAMPAGE_N and t - n0(f.rampageAt) > Bt.RAMPAGE_GAP then
    f.rampageAt = t
    f.rampage = n0(f.rampage) + 1
    local _, foeSide = sides()
    J.add("rampage", pick(RAMPAGE, "rampage" .. t, "rampage", { n = tostring(#recent), foe = foeSide, zone = zone() }),
      #recent .. " honorable kills in " .. minutes(t - recent[1] + 30), { n = #recent, pvp = true })
    recent = {}
  end
end

local function pvpDeath(e)
  if type(e.who) ~= "string" then return end
  local _, f = journal()
  local key = first(e.who)
  local foe = f.foes[key]
  if type(foe) ~= "table" then foe = {}; f.foes[key] = foe end
  foe.killedMe = n0(foe.killedMe) + 1
  foe.t = now()
  foe.owed = true
  -- keep the list short: the 60 most recent
  local n, oldest, oldKey = 0, nil, nil
  for k, v in pairs(f.foes) do
    n = n + 1
    if not oldest or n0(v.t) < oldest then oldest, oldKey = n0(v.t), k end
  end
  if n > 60 and oldKey then f.foes[oldKey] = nil end
end

----------------------------------------------------------------------------
-- Duels
----------------------------------------------------------------------------
local function duelResult(e, won)
  if type(e.who) ~= "string" then return end
  local _, f = journal()
  local key = first(e.who)
  local d = f.duelists[key]
  if type(d) ~= "table" then d = { won = 0, lost = 0 }; f.duelists[key] = d end
  local before = n0(f.duel)
  if won then
    if n0(d.lost) > 0 and n0(d.won) == 0 then e.s = pick(REMATCH, key .. now(), "duel", { name = plain(e.who), zone = zone() }) end
    d.won = n0(d.won) + 1
    f.duel = before > 0 and before + 1 or 1
  else
    d.lost = n0(d.lost) + 1
    f.duel = before < 0 and before - 1 or -1
  end
  d.t = now()
  f.bestDuel = math.max(n0(f.bestDuel), n0(f.duel))
  if won then streakMoment("duels", f.duel, { name = plain(e.who) }) end
end

----------------------------------------------------------------------------
-- The J.add wrapper: battleground results, deaths to players, duels
----------------------------------------------------------------------------
do
  local add = J.add
  J.add = function(kind, text, detail, extra)
    local e = add(kind, text, detail, extra)
    if type(e) == "table" then
      local ok, err = pcall(function()
        if kind == "bg" then
          if detail == "Victory" then bgResult(e, true)
          elseif detail == "Defeat" then bgResult(e, false)
          elseif detail == nil then bgEntry(e) end
        elseif kind == "death" and type(extra) == "table" and extra.pvp then pvpDeath(e)
        elseif kind == "duel" then
          if detail == "Duel won" then duelResult(e, true) elseif detail == "Duel lost" then duelResult(e, false) end
        end
      end)
      if not ok and not Bt.errored then Bt.errored = true; ns.sayAs("journey", "journey battles error: " .. plain(err)) end
    end
    return e
  end
end

----------------------------------------------------------------------------
-- What a chapter notices
----------------------------------------------------------------------------
local Vo = J.voice
if Vo and Vo.M and Vo.noticers then
  local NEW = {
    btStreak = {
      chronicle = { "%name% won %n% battles in a row.", "The record shows an unbroken run: %n% victories at the battlegrounds.",
        "In this chapter the %side% won %n% straight battles with %name% among them." },
      fireside = { "%N% wins in a row on the battlefield. The other side started queueing elsewhere.",
        "A winning streak of %n%. You stopped counting and started grinning.", "You couldn't lose: %n% battlegrounds on the trot." },
      bard = { "%N% battles in a row were fought, and all of them were won.", "A streak of %n% victories, each louder than the last.",
        "Unbroken, unbowed: %n% battles and never a defeat." } },
    btDuels = {
      chronicle = { "%name% won %n% duels in a row.", "No challenger prevailed against %name%: %n% duels, %n% victories." },
      fireside = { "%N% duels without a loss. People stopped asking.", "You won %n% duels running. Somebody's going to want a rematch." },
      bard = { "%N% duels were fought in a row, and the hero won them all.", "The duelling ground called the same winner %n% times running: the hero." } },
    btRevenge = {
      chronicle = { "%name% avenged an earlier death at the hands of %who%.", "%Who%, who had once slain %name%, was slain in turn." },
      fireside = { "And you got %who% back. You'd been waiting for that.", "Revenge on %who%. Sweet, wasn't it?",
        "%Who% killed you once. Then you found them again." },
      bard = { "The debt of blood was paid: %who% fell.", "%who% had slain the hero once; this time it was %who% who fell." } },
    btRampage = {
      chronicle = { "In a single skirmish %name% claimed %n% honorable kills.", "Once, %n% enemies fell to %name% in a few minutes." },
      fireside = { "There was that fight where %n% of them came at you and none of them got away.",
        "%N% kills in one skirmish. You were unstoppable for about three minutes." },
      bard = { "%N% foes came over the hill, and %n% foes lay still.", "A storm of steel, and %n% fell before it." } },
    btFirstWin = {
      chronicle = { "%name% won at %bg% for the first time.", "The first victory at %bg% is recorded here." },
      fireside = { "Your first win at %bg%. You'll remember that one.", "%Bg% finally went your way." },
      bard = { "At %bg% the victory banners rose, and for the first time they were the hero's.", "First victory at %bg%, sung loud." } },
    btHonor = {
      chronicle = { "%name% earned %n% honorable kills in this chapter.", "%N% enemies of the %side% fell to %name% in this chapter." },
      fireside = { "%N% honorable kills this level. The %foe% know your face now.", "You racked up %n% honorable kills. Busy hands." },
      bard = { "%N% of the %foe% met the hero in battle and fell.", "The tally of the war grew by %n%, and every one was the hero's doing." } },
    btSlump = {
      chronicle = { "The battlegrounds went poorly: %n% defeats in a row.", "A run of %n% losses on the battlefield is recorded." },
      fireside = { "%N% losses in a row. The battlefield was not kind this level.", "You lost %n% battlegrounds straight. Character building." },
      bard = { "%N% times the field was lost, and still the hero went back.", "Defeat on defeat, %n% in all, and the will held." } },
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
  local function say(n) return J.lore and J.lore.say and J.lore.say(n) or tostring(n) end
  Vo.noticers[#Vo.noticers + 1] = function(c)
    local streakBg, streakDuel, revenge, rampage, firstWin = nil, nil, nil, nil, nil
    local hk, lossRun, run = 0, 0, 0
    for _, e in ipairs(c.events) do
      if e.k == "streak" then
        if e.who == "duels" then streakDuel = math.max(n0(streakDuel), n0(e.n)) else streakBg = math.max(n0(streakBg), n0(e.n)) end
      elseif e.k == "revenge" and type(e.who) == "string" then revenge = e.who
      elseif e.k == "rampage" then rampage = math.max(n0(rampage), n0(e.n))
      elseif e.k == "bg" then
        if e.bf and type(e.bg) == "string" then firstWin = e.bg end
        hk = hk + n0(e.hk)
        if e.d and e.d:find("^Defeat") then run = run + 1; lossRun = math.max(lossRun, run)
        elseif e.d and e.d:find("^Victory") then run = 0 end
      end
    end
    local side, foe = sides()
    if streakBg then c.add(7.5, 4.3, "btStreak", { n = say(streakBg), N = capital(say(streakBg)), side = side }); c.drop("bgWins") end
    if streakDuel then c.add(5, 4.4, "btDuels", { n = say(streakDuel), N = capital(say(streakDuel)) }) end
    if revenge then c.add(7, 4.5, "btRevenge", { who = revenge, Who = capital(revenge) }); c.drop("revenge") end
    if rampage then c.add(6.5, 4.5, "btRampage", { n = say(rampage), N = capital(say(rampage)) }) end
    if firstWin and not streakBg then c.add(5.5, 4.3, "btFirstWin", { bg = firstWin, Bg = capital(firstWin) }) end
    if hk >= 5 then c.add(4, 4.6, "btHonor", { n = say(hk), N = capital(say(hk)), side = side, foe = foe }) end
    if lossRun >= Bt.SLUMP then c.add(5, 4.3, "btSlump", { n = say(lossRun), N = capital(say(lossRun)) }); c.drop("bgLosses") end
  end
end

local function todayWrap()
  if not (J.tales and J.tales.todayLines) or Bt.wrappedToday then return end
  Bt.wrappedToday = true
  local today = J.tales.todayLines
  J.tales.todayLines = function(since)
    local out = today(since)
    local streak, revenge, rampage, hk = nil, nil, nil, 0
    for _, e in ipairs(J.data().events) do
      if n0(e.t) >= n0(since) then
        if e.k == "streak" then streak = e
        elseif e.k == "revenge" and type(e.who) == "string" then revenge = e.who
        elseif e.k == "rampage" then rampage = n0(e.n)
        elseif e.k == "bg" then hk = hk + n0(e.hk) end
      end
    end
    if streak then out[#out + 1] = "On a streak: " .. n0(streak.n) .. " " .. tostring(streak.who or "wins") .. " won in a row." end
    if revenge then out[#out + 1] = "You had your revenge on " .. revenge .. "." end
    if rampage then out[#out + 1] = "One skirmish, " .. rampage .. " honorable kills." end
    if hk >= 5 then out[#out + 1] = hk .. " honorable kills on the battlefields today." end
    return out
  end
end

----------------------------------------------------------------------------
-- Trophies: THE FIELD OF HONOUR
----------------------------------------------------------------------------
local function fieldCard(V, y)
  local U, C, W = V.U, V.C, V.W
  local _, f = journal()
  local list = {}
  for name, r in pairs(f.bgs) do
    if type(r) == "table" and (n0(r.n) > 0 or n0(r.won) + n0(r.lost) > 0) then list[#list + 1] = { name = name, r = r } end
  end
  local duelists = 0
  for _ in pairs(f.duelists) do duelists = duelists + 1 end
  if #list == 0 and n0(f.hk) == 0 and duelists == 0 then return y end
  table.sort(list, function(a, b)
    local x, z = n0(a.r.won) + n0(a.r.lost), n0(b.r.won) + n0(b.r.lost)
    if x ~= z then return x > z end
    return a.name < b.name
  end)
  local won, lost = 0, 0
  for _, b in ipairs(list) do won, lost = won + n0(b.r.won), lost + n0(b.r.lost) end
  y = y + U.sectionTitle("THE FIELD OF HONOUR", y, (won + lost) > 0 and (won .. " won, " .. lost .. " lost") or nil)
  for i, b in ipairs(list) do
    if i > 6 then break end
    local r = b.r
    U.icon(J.ICON.bg or "INV_BannerPVP_02", 10, y - 1, 16, b.name,
      "Fought " .. n0(r.n) .. " times; " .. n0(r.hk) .. " honorable kills there" .. (r.quick and ("; quickest win " .. minutes(r.quick)) or "") .. ".")
    U.T(b.name, 32, y, W - 150, "small", C.ink)
    U.T(n0(r.won) .. " - " .. n0(r.lost), W - 110, y, 100, "small", C.inkSoft, "RIGHT")
    y = y + 20
  end
  local bits = {}
  if n0(f.hk) > 0 then bits[#bits + 1] = n0(f.hk) .. " honorable kills on record" end
  if n0(f.best) >= 2 then bits[#bits + 1] = "the longest winning run " .. n0(f.best) end
  if n0(f.worst) <= -2 then bits[#bits + 1] = "the longest losing run " .. (-n0(f.worst)) end
  if n0(f.revenge) > 0 then bits[#bits + 1] = n0(f.revenge) == 1 and "one revenge" or (n0(f.revenge) .. " revenges") end
  if n0(f.rampage) > 0 then bits[#bits + 1] = n0(f.rampage) == 1 and "one rampage" or (n0(f.rampage) .. " rampages") end
  if duelists > 0 then
    local dw, dl = 0, 0
    for _, d in pairs(f.duelists) do dw, dl = dw + n0(d.won), dl + n0(d.lost) end
    bits[#bits + 1] = "duels " .. dw .. " won, " .. dl .. " lost against " .. duelists .. (duelists == 1 and " rival" or " rivals")
    if n0(f.bestDuel) >= 2 then bits[#bits + 1] = "best duelling run " .. n0(f.bestDuel) end
  end
  if #bits > 0 then
    y = y + 4
    local line = table.concat(bits, "; ")
    y = y + U.T(line:sub(1, 1):upper() .. line:sub(2) .. ".", 10, y, W - 20, "small", C.inkSoft) + 6
  end
  local nemesis, most = nil, 0
  for name, foe in pairs(f.foes) do
    if n0(foe.killedMe) > most then nemesis, most = name, n0(foe.killedMe) end
  end
  if nemesis and most >= 2 then
    local foe = f.foes[nemesis]
    y = y + U.T("Your worst enemy out there: " .. nemesis .. ", who has killed you " .. most .. " times"
      .. (n0(foe.slain) > 0 and (" and fallen to you " .. n0(foe.slain)) or "") .. ".", 10, y, W - 20, "small", C.inkSoft) + 6
  end
  return y + 6
end
J.moreTrophies = J.moreTrophies or {}
J.moreTrophies[#J.moreTrophies + 1] = fieldCard

do
  local F = J.FILTER_KINDS
  if type(F) == "table" and F[3] then F[3].streak = true; F[3].revenge = true; F[3].rampage = true end
  for _, lay in ipairs(type(J.LAYERS) == "table" and J.LAYERS or {}) do
    if lay.key == "battles" and lay.kinds then lay.kinds.streak = true; lay.kinds.revenge = true; lay.kinds.rampage = true end
  end
  local Lr = J.lore
  if Lr and type(Lr.CARD_KINDS) == "table" then
    Lr.CARD_KINDS.streak = "A winning streak"
    Lr.CARD_KINDS.revenge = "Revenge"
  end
end

----------------------------------------------------------------------------
-- Start
----------------------------------------------------------------------------
local frame
function ns.startJourneyBattles()
  if frame then return end
  journal()
  todayWrap()
  frame = CreateFrame("Frame")
  for _, ev in ipairs({ "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA", "CHAT_MSG_COMBAT_HONOR_GAIN" }) do
    pcall(frame.RegisterEvent, frame, ev)
  end
  if ns.perfWatch then ns.perfWatch(frame, "JourneyBattles.lua") end
  frame:SetScript("OnEvent", function(_, event, a)
    local ok, err = pcall(function()
      if event == "CHAT_MSG_COMBAT_HONOR_GAIN" then return Bt.honor(a) end
      return enteredWorld()
    end)
    if not ok and not Bt.errored then Bt.errored = true; ns.sayAs("journey", "journey battles error: " .. plain(err)) end
  end)
  pcall(enteredWorld)
end

function ns.journeyBattlesDebugLines()
  local _, f = journal()
  local n = 0
  for _ in pairs(f.bgs) do n = n + 1 end
  return { string.format("journey battles: %d fields, %d honorable kills, streak %d, %d revenges%s%s", n, n0(f.hk), n0(f.streak),
    n0(f.revenge), match and (", in " .. match.name .. " (" .. match.hk .. " kills)") or "", Bt.errored and " (an error was reported)" or "") }
end
