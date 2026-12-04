-- JourneyHonours.lua: titles you choose to wear, and band superlatives (J.honours, Ho).
--
-- Titles: every trait the journal sees in you (JourneyVoice's Vo.traits) earns its epithets, a few at
-- first and more as the trait grows; deeds (Ho.DEEDS) earn titles of their own. Earned titles stay
-- yours (journey.titlesSeen[source] = how many of that source's titles are unlocked). journey.title =
-- the title you wear (a string), false = none, nil = let the journal choose (Vo.epithet as before).
-- A new title writes a `title` moment (and JourneyLore's card). The Trophies page gets TITLES.
--
-- Superlatives: the chosen fellowship's page (JourneySocialPage) asks Ho.superlativesCard for awards
-- among the band's members, from journey.people / fellows / pals, plus one "by popular vote".
local _, ns = ...
local J = ns.journey
if not J then return end
local Q = ns.quests
local Ho = {}
J.honours = Ho

local function try(...) return Q.try(...) end
local function plain(s) return Q.plain(tostring(s or "")) end
local function n0(v) return tonumber(v) or 0 end
local function now() return J.now() end
local function hashOf(s)
  local h = 0
  s = (J.salt or "") .. tostring(s)
  for i = 1, #s do h = (h * 31 + s:byte(i)) % 2147483647 end
  return h
end

J.ICON.title = "INV_Scroll_03"
J.KEEP.title = true

Ho.CHECK = 30 -- seconds between two looks for a new title

----------------------------------------------------------------------------
-- Titles
----------------------------------------------------------------------------
Ho.TRAIT_LABEL = { wanderer = "The wanderer", unbroken = "The unbroken", undaunted = "The undaunted", friend = "Good company",
  lone = "The loner", gatherer = "The gatherer", angler = "The angler", artisan = "The artisan", merchant = "The merchant",
  delver = "The delver", warbound = "The warbound", dutiful = "The dutiful", restless = "The restless", newcomer = "The newcomer",
  nightowl = "The night owl", jester = "The jester", survivor = "The survivor", camper = "The camper", skyfarer = "The skyfarer",
  socialite = "The sociable", rarehunter = "The rare hunter" }

-- counts by moment kind, cached by the journal's version
local cache = { v = -1 }
local function counts(j)
  local v = J.version or 0
  if cache.v == v and cache.j == j then return cache.c end
  local c = {}
  for _, e in ipairs(j.events or {}) do if e.k then c[e.k] = (c[e.k] or 0) + 1 end end
  cache.v, cache.j, cache.c = v, j, c
  return c
end
local function totals()
  local st = ns.stats and ns.stats.data and select(2, ns.stats.data())
  if ns.settingsLost or not st then st = ns.stats and ns.stats.data and (ns.stats.data()) end
  return st and st.totals or {}
end
local function tally(j, key) return type(j.tally) == "table" and n0(j.tally[key]) or 0 end

-- Titles for deeds: { key, title, tip, test(j, c) }
Ho.DEEDS = {
  { "seasoned", "the Seasoned", "Reach level 60.", function() return n0(J.level()) >= 60 end },
  { "bosses", "Boss-Breaker", "Defeat 10 bosses.", function(j, c) return n0(c.boss) >= 10 end },
  { "quests", "the Hundred-Quest Hero", "Hand in 100 quests.",
    function(j, c) return math.max(n0(totals().quests), n0(c.quest)) >= 100 end },
  { "kills", "the Thousand-Slayer", "Defeat 1,000 foes.", function() return n0(totals().kills) >= 1000 end },
  { "fallen", "the Fifty-Times-Fallen", "Die 50 times. It happens.", function(j) return n0(j.deaths) >= 50 end },
  { "fools", "Keeper of Fools", "Have 10 funny moments written down.", function(j, c) return n0(c.mirth) >= 10 end },
  { "founder", "Founder of Bands", "Form a fellowship.", function(j)
    for _, g in pairs(type(j.fellowships) == "table" and j.fellowships or {}) do if type(g) == "table" and g.formed then return true end end
  end },
  { "wipes", "Wipe-Weathered", "Wipe on a boss 10 times.", function(j, c) return math.max(n0(c.wipe), tally(j, "wipes")) >= 10 end },
  { "duels", "the Duellist", "Win 5 duels.", function(j) return tally(j, "duelsWon") >= 5 end },
  { "camps", "Hearth-Without-Walls", "Sit at 25 camps.", function(j) return tally(j, "camps") >= 25 end },
  { "lands", "Far-Flung", "Set foot in 15 lands.", function(j) return J.landCount and n0(J.landCount(j)) >= 15 end },
  { "rares", "Hunter of the Rare", "Defeat 5 rare foes.", function(j, c) return n0(c.rare) >= 5 end },
}

-- More deeds (2026-12-04): the road, the deep, fortune and craft. A deed's 5th field is its group on the Trophies page.
do
  local function n(t) local k = 0; for _ in pairs(type(t) == "table" and t or {}) do k = k + 1 end; return k end
  local function wild(j, kind) local w = type(j.wilds) == "table" and j.wilds[kind]; return type(w) == "table" and n0(w.n) or 0 end
  local function topStanding(j)
    local best = 0
    for _, tier in pairs(type(j.standing) == "table" and j.standing or {}) do best = math.max(best, n0(tier)) end
    return best
  end
  local function holidays(j)
    local k = 0
    for _, r in pairs(type(j.holidays) == "table" and j.holidays or {}) do
      if type(r) == "table" and (n(r.seen) > 0 or n0(r.quests) > 0 or n0(r.visits) > 0) then k = k + 1 end
    end
    return k
  end
  local MORE = {
    { "halfway", "the Halfway Hero", "Reach level 30.", function() return n0(J.level()) >= 30 end, "Milestones" },
    { "forty", "the Seasoned Rider", "Reach level 40 and ride a mount of your own.",
      function(j) return n0(J.level()) >= 40 and j.mounted and true end, "Milestones" },
    { "tireless", "the Tireless", "Hand in 250 quests.",
      function(j, c) return math.max(n0(totals().quests), n0(c.quest)) >= 250 end, "Milestones" },
    { "questwright", "Questwright", "Hand in 500 quests.",
      function(j, c) return math.max(n0(totals().quests), n0(c.quest)) >= 500 end, "Milestones" },
    { "unrelenting", "the Unrelenting", "Defeat 5,000 foes.", function() return n0(totals().kills) >= 5000 end, "Milestones" },
    { "unscathed", "the Untouchable", "Reach level 20 without dying once.",
      function(j) return n0(J.level()) >= 20 and n0(j.deaths) == 0 end, "Feats" },
    { "dodger", "Death-Dodger", "Survive 10 close calls.", function(j) return n0(j.closeCalls) >= 10 end, "Feats" },
    { "delver", "Delver of the Deep", "Finish 10 dungeon runs.",
      function(j, c) return math.max(n0(c.run), tally(j, "runs"), n0(totals().dungeons)) >= 10 end, "Feats" },
    { "dungeonlord", "Bane of the Deep", "Defeat 25 bosses.", function(j, c) return math.max(n0(c.boss), n0(totals().bosses)) >= 25 end, "Feats" },
    { "victor", "the Victor", "Win 10 battlegrounds.", function(j) return tally(j, "bgWon") >= 10 end, "Feats" },
    { "honoured", "Bearer of Honour", "Earn 100 honorable kills.", function(j) return tally(j, "honor") >= 100 end, "Feats" },
    { "pathfinder", "the Pathfinder", "Discover 50 places.", function(j) return n0(j.placeN) >= 50 end, "The road" },
    { "cartographer", "the Cartographer", "Discover 150 places.", function(j) return n0(j.placeN) >= 150 end, "The road" },
    { "skyrider", "Sky-Rider", "Take 25 flights.", function() return n0(totals().flights) >= 25 end, "The road" },
    { "festive", "the Festive", "Take part in 3 holidays.", function(j) return holidays(j) >= 3 end, "The road" },
    { "exalted", "Friend of the Realm", "Become Exalted with a faction.", function(j) return topStanding(j) >= 8 end, "Fortune and craft" },
    { "revered", "the Well-Regarded", "Become Revered with a faction.", function(j) return topStanding(j) >= 7 end, "Fortune and craft" },
    { "angler", "the Patient Angler", "Catch 100 fish.", function(j) return wild(j, "fish") >= 100 end, "Fortune and craft" },
    { "harvester", "Root-and-Ore", "Gather 250 times from veins and herbs.",
      function(j) return wild(j, "mine") + wild(j, "herb") >= 250 end, "Fortune and craft" },
    { "maker", "the Maker of Things", "Craft 100 items.", function(j) return tally(j, "crafted") >= 100 end, "Fortune and craft" },
    { "merchant", "Merchant of Renown", "Sell 50 auctions.", function(j) return tally(j, "sold") >= 50 end, "Fortune and craft" },
    { "befriended", "Friend to Many", "Spend time grouped with 10 people.", function(j) return n(j.pals) >= 10 end, "Fortune and craft" },
  }
  for _, d in ipairs(MORE) do Ho.DEEDS[#Ho.DEEDS + 1] = d end
end

-- Still more deeds (2026-12-04, round C): every corner of the book can earn a title.
do
  local function n(t) local k = 0; for _, v in pairs(type(t) == "table" and t or {}) do if v then k = k + 1 end end; return k end
  local function wild(j, kind) local w = type(j.wilds) == "table" and j.wilds[kind]; return type(w) == "table" and n0(w.n) or 0 end
  local function ev(c, k, at) return n0(c[k]) >= at end
  local function lvl(at) return function() return n0(J.level()) >= at end end
  local function holidays(j)
    local k = 0
    for _, r in pairs(type(j.holidays) == "table" and j.holidays or {}) do
      if type(r) == "table" and (n(r.seen) > 0 or n0(r.quests) > 0 or n0(r.visits) > 0) then k = k + 1 end
    end
    return k
  end
  local MORE = {
    { "fledgling", "the Fledgling", "Reach level 10.", lvl(10), "Milestones" },
    { "veteran", "the Veteran", "Reach level 50.", lvl(50), "Milestones" },
    { "endless", "Errand-Without-End", "Hand in 1,000 quests.",
      function(j, c) return math.max(n0(totals().quests), n0(c.quest)) >= 1000 end, "Milestones" },
    { "myriad", "the Myriad-Slayer", "Defeat 10,000 foes.", function() return n0(totals().kills) >= 10000 end, "Milestones" },
    { "chapters", "Keeper of Fifty Chapters", "Fill fifty chapters of this book.", lvl(51), "Milestones" },
    { "standing", "the Last One Standing", "Win 3 boss fights with most of the party down.",
      function(j, c) return ev(c, "clutch", 3) end, "Feats" },
    { "stubborn", "the Unyielding", "Beat a boss after 3 or more wipes on it.", function(j, c) return ev(c, "atlast", 1) end, "Feats" },
    { "flawless", "the Flawless", "Clear 5 dungeon runs where nobody falls.", function(j, c) return ev(c, "spotless", 5) end, "Feats" },
    { "deepwalker", "Deep-Walker", "Go deeper into a dungeon than ever before, 5 times.",
      function(j, c) return ev(c, "deeper", 5) end, "Feats" },
    { "avenger", "the Avenger", "Take revenge on a player who killed you.", function(j, c) return ev(c, "revenge", 1) end, "Feats" },
    { "rampager", "the Rampager", "Win a rampage: 3 honorable kills in 3 minutes.", function(j, c) return ev(c, "rampage", 1) end, "Feats" },
    { "unstoppable", "the Unstoppable", "Go on a winning streak.", function(j, c) return ev(c, "streak", 1) end, "Feats" },
    { "lifegiver", "the Lifegiver", "Raise 10 fallen party members.", function(j, c) return ev(c, "raised", 10) end, "Feats" },
    { "breadth", "the Narrow Escape", "Survive 50 close calls.", function(j) return n0(j.closeCalls) >= 50 end, "Feats" },
    { "regular", "Old Friend of the Spirit Healer", "Die 100 times. They save you a seat.", function(j) return n0(j.deaths) >= 100 end, "Feats" },
    { "longwalker", "the Long-Walker", "Walk 100 miles.", function(j) return n0(j.walked) >= 176000 end, "The road" },
    { "gryphons", "Friend of Gryphons", "Take 100 flights.", function() return n0(totals().flights) >= 100 end, "The road" },
    { "worldwalker", "the World-Walker", "Set foot in 30 lands.", function(j) return J.landCount and n0(J.landCount(j)) >= 30 end, "The road" },
    { "rootless", "the Rootless", "Change your hearthstone 5 times.", function(j, c) return ev(c, "home", 5) end, "The road" },
    { "innfriend", "the Innkeeper's Favourite", "Rest at inns 20 times.", function(j, c) return ev(c, "rest", 20) end, "The road" },
    { "everyfeast", "Keeper of Every Feast", "Take part in 8 holidays.", function(j) return holidays(j) >= 8 end, "The road" },
    { "beastfriend", "Beast-Friend", "Tame 3 beasts.", function(j, c) return ev(c, "tame", 3) end, "Fortune and craft" },
    { "allarts", "Jack of All Arts", "Use 10 arts for the first time.", function(j, c) return ev(c, "knack", 10) end, "Fortune and craft" },
    { "smithfriend", "the Smith's Best Customer", "Pay for 50 repairs.",
      function(j) return type(j.repairs) == "table" and n0(j.repairs.n) >= 50 end, "Fortune and craft" },
    { "welldressed", "the Well-Dressed", "Upgrade your gear 25 times.", function(j, c) return ev(c, "upgrade", 25) end, "Fortune and craft" },
    { "stonebreaker", "Stonebreaker", "Mine 200 veins.", function(j) return wild(j, "mine") >= 200 end, "Fortune and craft" },
    { "greenhand", "Green-Handed", "Gather 200 herbs.", function(j) return wild(j, "herb") >= 200 end, "Fortune and craft" },
    { "tanner", "the Tanner", "Skin 200 beasts.", function(j) return wild(j, "skin") >= 200 end, "Fortune and craft" },
    { "masterangler", "Master of the Line", "Catch 500 fish.", function(j) return wild(j, "fish") >= 500 end, "Fortune and craft" },
    { "artisan", "Master of Two Crafts", "Reach a profession cap twice.", function(j, c) return ev(c, "cap", 2) end, "Fortune and craft" },
    { "jester", "Court Jester", "Have 25 funny moments written down.", function(j, c) return ev(c, "mirth", 25) end, "Company" },
    { "liked", "the Well-Liked", "Grow 5 bonds.", function(j, c) return ev(c, "bond", 5) end, "Company" },
    { "autographs", "Collector of Signatures", "Have 5 players sign your journal.", function(j) return n(j.signatures) >= 5 end, "Company" },
    { "toastmaster", "Toastmaster", "Raise or receive 10 toasts.", function(j, c) return ev(c, "toast", 10) end, "Company" },
    { "gracious", "the Gracious", "Thank or be thanked 10 times.", function(j, c) return ev(c, "thanks", 10) end, "Company" },
    { "expressive", "the Expressive", "Share 25 emotes with other players.", function(j, c) return ev(c, "emote", 25) end, "Company" },
    { "knownface", "the Known Face", "Meet 25 people on the road.", function(j) return n(j.people) >= 25 end, "Company" },
    { "cheerful", "the Cheerful", "Cheer 10 party members' level-ups.", function(j, c) return ev(c, "cheer", 10) end, "Company" },
    { "welcoming", "the Welcoming", "Group with 5 strangers who invited you.", function(j, c) return ev(c, "invite", 5) end, "Company" },
    { "fivestrong", "Five Strong", "Fill a whole party.", function(j, c) return ev(c, "party", 1) end, "Company" },
    { "rememberer", "Keeper of Memories", "Trade 3 memories with friends.", function(j, c) return ev(c, "memory", 3) end, "Company" },
    { "reunited", "the Returning Friend", "Meet 5 old friends again.", function(j, c) return ev(c, "reunion", 5) end, "Company" },
  }
  for _, d in ipairs(MORE) do Ho.DEEDS[#Ho.DEEDS + 1] = d end
end

local function journal()
  local j = J.data()
  if type(j.titlesSeen) ~= "table" then j.titlesSeen = {} end
  return j
end
-- how many of a trait's epithets its score unlocks: two at once, one more per point of score
local function unlocks(key, score)
  local list = J.voice and J.voice.TRAITS[key] and J.voice.TRAITS[key].epithets or {}
  return math.max(0, math.min(#list, 2 + math.floor(n0(score))))
end

-- What the journal sees now: { [source] = number of titles }, source = "trait:<key>" or "deed:<key>".
function Ho.current(j)
  j = j or journal()
  local out = {}
  local Vo = J.voice
  if Vo and Vo.traits then
    for _, t in ipairs(Vo.traits(j)) do out["trait:" .. t[1]] = unlocks(t[1], t[2]) end
  end
  local c = counts(j)
  for _, d in ipairs(Ho.DEEDS) do
    local ok, yes = pcall(d[4], j, c)
    if ok and yes then out["deed:" .. d[1]] = 1 end
  end
  return out
end

-- Every title you have earned: { { title, source, group, tip } } (groups in order: traits, then deeds).
function Ho.earned(j)
  j = j or journal()
  local seen = type(j.titlesSeen) == "table" and j.titlesSeen or {}
  local now0 = Ho.current(j)
  local have = {}
  for k, n in pairs(seen) do have[k] = math.max(n0(n), have[k] or 0) end
  for k, n in pairs(now0) do have[k] = math.max(n0(n), have[k] or 0) end
  local out = {}
  local Vo = J.voice
  local keys = {}
  for src in pairs(have) do if src:sub(1, 6) == "trait:" then keys[#keys + 1] = src:sub(7) end end
  table.sort(keys)
  for _, key in ipairs(keys) do
    local list = Vo and Vo.TRAITS[key] and Vo.TRAITS[key].epithets or {}
    for i = 1, math.min(#list, have["trait:" .. key]) do
      out[#out + 1] = { list[i], "trait:" .. key, Ho.TRAIT_LABEL[key] or key, "From the journal's view of you: " .. (Ho.TRAIT_LABEL[key] or key):lower() .. "." }
    end
  end
  for _, d in ipairs(Ho.DEEDS) do
    if have["deed:" .. d[1]] then out[#out + 1] = { d[2], "deed:" .. d[1], d[5] or "Deeds", d[3] } end
  end
  return out, have
end
-- The deed titles still to earn.
function Ho.locked(j)
  local _, have = Ho.earned(j)
  local out = {}
  for _, d in ipairs(Ho.DEEDS) do if not have["deed:" .. d[1]] then out[#out + 1] = { d[2], d[3] } end end
  return out
end
function Ho.isEarned(title, j)
  for _, t in ipairs((Ho.earned(j))) do if t[1] == title then return true end end
  return false
end
-- Wear a title: a string you have earned, false = none, nil = the journal's choice.
function Ho.wear(title)
  local j = journal()
  if title == nil or title == "" then j.title = nil; return true end
  if title == false then j.title = false; return true end
  if not Ho.isEarned(title, j) then return false, "You haven't earned that title yet." end
  j.title = title
  return true
end
function Ho.worn(j)
  j = j or journal()
  return j.title
end

-- Vo.epithet: the title you wear while it's earned, none when you chose none.
if J.voice and J.voice.epithet then
  local base = J.voice.epithet
  J.voice.epithet = function(j)
    j = j or J.data()
    if j.title == false then return nil end
    if type(j.title) == "string" then
      local ok, yes = pcall(Ho.isEarned, j.title, j)
      if ok and yes then return j.title end
    end
    return base(j)
  end
end

Ho.NEW = {
  "The journal has started calling you %title%. It suits you",
  "Word got round, and now they call you %title%",
  "A new title for the cover: %title%. Wear it with pride, or at least with a straight face",
  "Somebody in a tavern called you %title%, and it stuck",
  "Earned the name %title%. The bards have been told",
  "You are now, officially, %title%. The paperwork is in the post",
}
-- Looks for new titles; the first look only notes what you have.
local lastLevel, holdUntil
function Ho.check(force)
  -- a level-up has its own banner: a new title waits a little after one
  local lvl, t = J.level(), GetTime()
  if not force then
    if lastLevel and lvl ~= lastLevel then holdUntil = t + 20 end
    lastLevel = lvl
    if holdUntil and t < holdUntil then return end
  end
  local j = journal()
  local cur = Ho.current(j)
  local seeded = j.titlesSeeded
  -- a deed added by a newer Codex that this journal already meets is earned quietly, not as a burst of cards
  if type(j.titlesDeeds) ~= "table" then j.titlesDeeds = {} end
  for _, d in ipairs(Ho.DEEDS) do
    if not j.titlesDeeds[d[1]] then
      j.titlesDeeds[d[1]] = true
      local src = "deed:" .. d[1]
      if seeded and cur[src] then j.titlesSeen[src] = math.max(n0(j.titlesSeen[src]), n0(cur[src])) end
    end
  end
  local found
  for src, n in pairs(cur) do
    local was = n0(j.titlesSeen[src])
    if n > was then
      j.titlesSeen[src] = n
      if seeded and was == 0 then found = found or src end
    end
  end
  j.titlesSeeded = true
  if not found then return end
  local title
  if found:sub(1, 6) == "trait:" then
    local list = J.voice.TRAITS[found:sub(7)] and J.voice.TRAITS[found:sub(7)].epithets
    local n = math.min(list and #list or 0, n0(j.titlesSeen[found]))
    title = n > 0 and list[hashOf("newtitle" .. found) % n + 1] or nil
  else
    for _, d in ipairs(Ho.DEEDS) do if "deed:" .. d[1] == found then title = d[2] end end
  end
  if not title then return end
  Ho.lastNew = title
  return J.add("title", J.fill(J.pick(Ho.NEW, "title" .. found), { title = title }), "A new title", { n = title })
end

-- The Trophies page: TITLES
local function titlesCard(V, y)
  local U, C, W = V.U, V.C, V.W
  local j = journal()
  local list = Ho.earned(j)
  local worn = j.title
  local shown = J.voice and J.voice.epithet(j)
  y = y + U.sectionTitle("TITLES", y, worn == false and "Wearing no title"
    or (shown and ("Wearing: " .. plain(shown) .. (worn == nil and " (the journal's choice)" or "")) or "No title yet"))
  y = y + U.T("Click a title to wear it on your cover and in the journals of the people you meet.", 10, y, W - 20, "small", C.inkSoft) + 8
  local half = math.floor((W - 26) / 2)
  local b = U.btn("Let the journal choose", 10, y, half, function() Ho.wear(nil); ns.ui.refresh() end, worn == nil,
    "The journal picks a title from what it sees in you, and changes it as you change.")
  if b then b.codexLabel = "Title auto" end
  b = U.btn("Wear no title", 16 + half, y, half, function() Ho.wear(false); ns.ui.refresh() end, worn == false,
    "Your name alone on the cover.")
  if b then b.codexLabel = "Title none" end
  y = y + 32
  if #list == 0 then
    y = y + U.T("No titles yet. Keep going: the journal is watching what kind of hero you are.", 10, y, W - 20, "small", C.inkSoft) + 8
  end
  -- one fold row per group; one group open at a time (the one you wear from, until you pick another)
  local groups, byGroup = {}, {}
  for _, t in ipairs(list) do
    if not byGroup[t[3]] then byGroup[t[3]] = {}; groups[#groups + 1] = t[3] end
    table.insert(byGroup[t[3]], t)
  end
  local wornGroup
  for _, t in ipairs(list) do if t[1] == (type(worn) == "string" and worn or shown) then wornGroup = t[3] end end
  if Ho.openGroup == nil then Ho.openGroup = wornGroup or false end
  local cw = math.floor((W - 20) / 2)
  local function foldRow(label, count, open, key, tip, onClick, mark)
    U.rect(10, y + 20, W - 20, 1, C.inkSoft or C.dim)
    U.fold(open, 10, y + 2)
    U.T(label, 32, y + 3, W - 140, "small", C.gold)
    U.T(mark and (mark .. "  -  " .. count) or count, W - 160, y + 3, 150, "small", C.inkSoft or C.dim, "RIGHT")
    U.hit(10, y, W - 20, 20, label, tip, onClick, key)
    y = y + 24
  end
  for _, g in ipairs(groups) do
    local items = byGroup[g]
    local open = Ho.openGroup == g
    foldRow(g:upper(), #items == 1 and "1 title" or (#items .. " titles"), open, "Titles " .. g,
      open and "Click to fold these titles away." or "Click to see these titles.",
      function() Ho.openGroup = (Ho.openGroup ~= g) and g or false; ns.ui.refresh() end,
      g == wornGroup and "wearing one" or nil)
    if open then
      local col = 0
      for _, t in ipairs(items) do
        local x = 10 + col * cw
        local on = worn == t[1]
        U.T((on and "> " or "") .. plain(t[1]), x + 22, y, cw - 26, "small", on and C.gold or (C.ink or C.light))
        U.hit(x + 18, y - 3, cw - 18, 19, plain(t[1]), t[4] .. (on and "\nYou wear it now." or "\nClick to wear it."),
          function() Ho.wear(t[1]); ns.ui.refresh() end, "Title " .. plain(t[1]))
        col = col + 1
        if col == 2 then col = 0; y = y + 20 end
      end
      if col == 1 then y = y + 20 end
      y = y + 4
    end
  end
  local locked = Ho.locked(j)
  if #locked > 0 then
    local open = Ho.openLocked == true
    foldRow("NOT YET EARNED", #locked .. " to earn", open, "Titles not yet earned",
      open and "Click to fold these away." or "Titles for deeds still ahead of you.",
      function() Ho.openLocked = not open; ns.ui.refresh() end)
    if open then
      local col = 0
      for _, t in ipairs(locked) do
        local x = 10 + col * cw
        U.T(plain(t[1]), x + 22, y, cw - 26, "small", C.dim)
        U.hit(x + 18, y - 3, cw - 18, 19, plain(t[1]), t[2], nil, "Locked " .. plain(t[1]))
        col = col + 1
        if col == 2 then col = 0; y = y + 20 end
      end
      if col == 1 then y = y + 20 end
    end
  end
  return y + 8
end
J.moreTrophies = J.moreTrophies or {}
table.insert(J.moreTrophies, 1, titlesCard)

----------------------------------------------------------------------------
-- The Trophies page: RECORDS AND CURIOSITIES (figures read from the journal and Stats' record)
----------------------------------------------------------------------------
local function charStats()
  local ok, a, b = pcall(function() return ns.stats.data() end)
  if not ok then return nil end
  if ns.settingsLost then return a end
  return b or a
end
local function span(seconds)
  local d = J.draw and J.draw.duration
  if d then local ok, t = pcall(d, seconds); if ok and t then return t end end
  return math.floor(n0(seconds) / 60) .. " min"
end
local function commas(v) return ns.thousands and ns.thousands(math.floor(n0(v) + 0.5)) or tostring(math.floor(n0(v) + 0.5)) end

-- { { label, value, note } } : the facts worth telling, strongest first.
function Ho.facts(j)
  j = j or J.data()
  local out = {}
  local function add(label, value, note) out[#out + 1] = { label, value, note } end
  local st = charStats() or {}
  local levels = type(st.levels) == "table" and st.levels or {}
  local tot = type(st.totals) == "table" and st.totals or {}
  -- quickest and longest levels (whole levels only: a record counted from part-way is left out)
  local quick, slow, played, xp = nil, nil, 0, 0
  for l, r in pairs(levels) do
    if type(r) == "table" and n0(r.seconds) > 0 then
      played, xp = played + n0(r.seconds), xp + n0(r.xp)
      if not r.fromPct and n0(l) >= 2 and n0(l) < n0(J.level()) then
        if not quick or r.seconds < quick[2] then quick = { l, r.seconds } end
        if not slow or r.seconds > slow[2] then slow = { l, r.seconds } end
      end
    end
  end
  if quick then add("Quickest level", "Level " .. quick[1], "in " .. span(quick[2])) end
  if slow and slow[1] ~= (quick and quick[1]) then add("Longest level", "Level " .. slow[1], span(slow[2]) .. " on it") end
  if played >= 600 and xp > 0 then add("Experience per hour", commas(xp * 3600 / played), "across every level counted") end
  -- busiest day, and the days on the road
  local days, busiest, dayCount = {}, nil, 0
  local dayOf = J.draw and J.draw.dayOf
  for _, e in ipairs(j.events or {}) do
    local d = dayOf and dayOf(j, e.t) or math.floor(n0(e.t) / 86400)
    if not days[d] then days[d] = 0; dayCount = dayCount + 1 end
    days[d] = days[d] + 1
    if not busiest or days[d] > days[busiest] then busiest = d end
  end
  if busiest and days[busiest] >= 5 then add("Busiest day", "Day " .. busiest, days[busiest] .. " moments written") end
  if dayCount >= 2 then
    local run, best, list = 0, 0, {}
    for d in pairs(days) do list[#list + 1] = d end
    table.sort(list)
    for i, d in ipairs(list) do
      run = (i > 1 and d == list[i - 1] + 1) and run + 1 or 1
      best = math.max(best, run)
    end
    add("Days on the road", tostring(dayCount), best >= 2 and ("longest run " .. best .. " days in a row") or "and counting")
  end
  -- the land of most quests, and where the time went
  local byLand, topLand = {}, nil
  for _, e in ipairs(j.events or {}) do
    if e.k == "quest" and e.m then
      local _, name = J.zoneOf(e.m)
      if name then
        byLand[name] = (byLand[name] or 0) + 1
        if not topLand or byLand[name] > byLand[topLand] then topLand = name end
      end
    end
  end
  if topLand and byLand[topLand] >= 5 then add("Most quests in one land", plain(topLand), byLand[topLand] .. " quests") end
  local zones = type(st.zones) == "table" and st.zones or {}
  local home
  for _, z in pairs(zones) do
    if type(z) == "table" and n0(z.seconds) > 0 and (not home or z.seconds > home.seconds) then home = z end
  end
  if home and home.name and home.seconds >= 600 then add("Where the time went", plain(home.name), span(home.seconds) .. " there") end
  -- fighting
  local kills, deaths = n0(tot.kills), math.max(n0(tot.deaths), n0(j.deaths))
  if kills >= 20 then
    add("Foes per fall", deaths > 0 and commas(kills / deaths) or "No falls", deaths > 0 and (commas(kills) .. " foes, " .. deaths .. " falls") or (commas(kills) .. " foes and never a fall"))
  end
  local D = J.deeds
  local ok, nem = pcall(function() return D and D.nemeses and D.nemeses()[1] end)
  if ok and nem and n0(nem.n) >= 2 then add("Deadliest foe", plain(nem.name), "felled you " .. nem.n .. " times") end
  -- the road
  local miles = n0(j.walked) / 1760
  if miles >= 1 then
    add("Miles walked", string.format("%.1f", miles), n0(J.level()) > 1 and (string.format("%.1f", miles / n0(J.level())) .. " a level") or "and counting")
  end
  if n0(tot.flights) > 0 then add("Time in the sky", span(n0(tot.flightSeconds)), n0(tot.flights) .. " flights") end
  -- hour of the day
  if type(date) == "function" then
    local hours, top = {}, nil
    for _, e in ipairs(j.events or {}) do
      local okd, d = pcall(date, "*t", n0(e.t))
      if okd and type(d) == "table" and d.hour then
        hours[d.hour] = (hours[d.hour] or 0) + 1
        if not top or hours[d.hour] > hours[top] then top = d.hour end
      end
    end
    if top and hours[top] >= 5 then
      local h12 = top % 12 == 0 and 12 or top % 12
      local when = top < 5 and "the small hours" or top < 12 and "the morning" or top < 18 and "the afternoon" or top < 22 and "the evening" or "late at night"
      add("Favourite hour", h12 .. (top < 12 and " am" or " pm"), "most of your story happens in " .. when)
    end
  end
  -- gold
  local gin = 0
  for _, v in pairs(type(tot.goldIn) == "table" and tot.goldIn or {}) do gin = gin + n0(v) end
  if gin >= 10000 then add("Gold earned", ns.money and ns.money(gin) or tostring(gin), "everything that came into the purse") end
  -- people
  local pals = 0
  for _ in pairs(type(j.pals) == "table" and j.pals or {}) do pals = pals + 1 end
  if pals > 0 then add("Fellow adventurers", tostring(pals), "people who shared the road a while") end
  return out
end

local function factsCard(V, y)
  local U, C, W = V.U, V.C, V.W
  local ok, facts = pcall(Ho.facts)
  if not ok then Ho.lastError = facts; facts = {} end
  y = y + U.sectionTitle("RECORDS AND CURIOSITIES", y, #facts > 0 and (#facts .. " facts") or nil)
  if #facts == 0 then
    return y + U.T("Quickest levels, busiest days, deadliest foes and the long roads you walked are kept here as the story grows.",
      10, y, W - 20, "small", C.inkSoft) + 8
  end
  for _, f in ipairs(facts) do
    U.T(f[1], 10, y, math.floor(W * 0.45), "small", C.inkSoft)
    U.T(f[2], math.floor(W * 0.45), y, W - math.floor(W * 0.45) - 10, "small", C.gold, "RIGHT")
    y = y + 15
    y = y + U.T(f[3], 18, y, W - 28, "small", C.ink or C.light) + 6
  end
  return y + 4
end
table.insert(J.moreTrophies, 2, factsCard)

----------------------------------------------------------------------------
-- Band superlatives
----------------------------------------------------------------------------
local function people(j, n) return type(j.people) == "table" and type(j.people[n]) == "table" and j.people[n] or {} end
local function fellow(j, n) return type(j.fellows) == "table" and type(j.fellows[n]) == "table" and j.fellows[n] or {} end
local function pal(j, n) return type(j.pals) == "table" and type(j.pals[n]) == "table" and j.pals[n] or {} end

-- { award, why, icon, value(j, name) } : the one member with the clear lead wins it
Ho.SUPERLATIVES = {
  { "Longest at your side", "the most time with you", "pal", function(j, n) return n0(pal(j, n).seconds) end },
  { "Founding member", "met you first", "fellowship", function(j, n)
    local t = n0(fellow(j, n).met)
    return t > 0 and (4000000000 - t) or 0
  end },
  { "Most likely to pick you up", "raised you or tried to save you", "rez",
    function(j, n) return n0(people(j, n).rez) + n0(people(j, n).saved) end },
  { "Front-row seat at your falls", "saw you fall the most", "death", function(j, n) return n0(people(j, n).witness) end },
  { "Chattiest", "the most whispered talks", "whisper", function(j, n) return n0(people(j, n).whispers) end },
  { "Best trading partner", "the most trades", "trade", function(j, n) return n0(people(j, n).trades) end },
  { "First to raise a glass", "the most toasts", "toast", function(j, n) return n0(people(j, n).toasts) end },
  { "Fastest climber", "the most levels since you met", "level", function(j, n)
    local f = fellow(j, n)
    return math.max(0, n0(f.lastLevel) - n0(f.theirLevel))
  end },
  { "Boss magnet", "the most bosses with you", "boss", function(j, n) return n0(fellow(j, n).bosses) end },
  { "Quest machine", "the most quests with you", "quest", function(j, n) return n0(fellow(j, n).quests) end },
}
Ho.VOTES = {
  "Most likely to pull the whole room", "Best hat, every time", "Most likely to need on everything", "Most likely to be AFK at the boss",
  "First to the mailbox", "Loudest eater at the campfire", "Most likely to stand in the fire", "Most likely to say 'one more'",
  "Worst sense of direction", "Most likely to jump off something high", "Best dancer, by a mile", "Most likely to forget the quest item",
  "Most likely to start a duel at the inn", "Most likely to feed the murlocs", "Keeper of the snacks", "Most likely to get the band lost",
}

-- Awards for a band: { { award, who, why, icon, vote } }. names = the members (not you).
function Ho.superlatives(key, names, roll)
  local j = journal()
  local out = {}
  if type(names) ~= "table" or #names == 0 then return out end
  if #names >= 2 then
    for _, s in ipairs(Ho.SUPERLATIVES) do
      local best, bestV, second = nil, 0, 0
      for _, n in ipairs(names) do
        local ok, v = pcall(s[4], j, n)
        v = ok and n0(v) or 0
        if v > bestV then best, second, bestV = n, bestV, v
        elseif v > second then second = v end
      end
      if best and bestV > second then out[#out + 1] = { s[1], best, s[2], s[3] } end
    end
  end
  -- one award by popular vote, for everyone in the band including you
  local folk = { "You" }
  for _, n in ipairs(names) do folk[#folk + 1] = n end
  local seed = tostring(key) .. ":" .. tostring(roll or 0)
  out[#out + 1] = { Ho.VOTES[hashOf("vote" .. seed) % #Ho.VOTES + 1], folk[hashOf("who" .. seed) % #folk + 1], "by popular vote", "emote", true }
  return out
end

-- The card on a fellowship's page (R = its column view, f = { key, names, g }).
function Ho.superlativesCard(R, f, y)
  local list = Ho.superlatives(f.key, f.names, f.g and f.g.roll)
  if #list == 0 then return y end
  local U, C, W = R.U, R.C, R.W
  local S = J.social
  local top = y
  y = J.draw.cardTitle(R, "BAND SUPERLATIVES", 0, y, W, tostring(#list))
  for i = 1, math.min(7, #list) do
    local a = list[i]
    local who = a[2] == "You" and "You" or (S and S.nameText and S.nameText(a[2]) or plain(a[2]))
    U.icon(J.ICON[a[4]] or J.ICON.fellowship, 14, y, 22, a[1], nil)
    U.T(plain(a[1]), 44, y, W - 58, "small", C.gold)
    U.T(who .. "  -  " .. a[3], 44, y + 13, W - 58, "small", C.ink or C.light)
    U.hit(10, y - 2, W - 20, 30, plain(a[1]), who .. (a[5] and " won this one by popular vote. The vote was rigged."
      or (": " .. a[3] .. ".")), nil, "Superlative " .. plain(a[1]))
    y = y + 32
  end
  y = y + 4
  U.box(0, top, W, y - top, C.panel, C.edge)
  return y + 12
end

----------------------------------------------------------------------------
-- Start
----------------------------------------------------------------------------
local started
function ns.startJourneyHonours()
  if started then return end
  started = true
  journal()
  ns.every(Ho.CHECK, function()
    local ok, err = pcall(Ho.check)
    if not ok and not Ho.errored then Ho.errored = true; Ho.lastError = tostring(err); ns.sayAs("journey", "journey titles error: " .. plain(err)) end
  end)
end

function ns.journeyHonoursDebugLines()
  local j = journal()
  local list = Ho.earned(j)
  return { "journey titles: " .. #list .. " earned, wearing " .. (j.title == false and "none" or j.title and plain(j.title) or "the journal's choice")
    .. (Ho.lastNew and (", newest " .. plain(Ho.lastNew)) or "") .. (Ho.lastError and (", error " .. Ho.lastError) or "") }
end
