-- JourneyExplore.lua: the corners of the map, the factions and the arts (J.explore, Ex; after JourneyHonours.lua).
--   discover  a place found for the first time ("Discovered: Goldshire", the client's ERR_ZONE_EXPLORED(_XP)
--             lines from UI_INFO_MESSAGE or CHAT_MSG_SYSTEM); every 10th/25th/50th... gets its own line
--   standing  a new standing with a faction ("You are now Honored with Stormwind.", FACTION_STANDING_CHANGED)
--   learned   new abilities from a trainer visit ("You have learned a new spell: Cleave."), first ranks only,
--             gathered for Ex.LEARN_GAP seconds into one moment
--   journey.places[land][place] = { t, l }, journey.placeN, journey.standing[faction] = tier (1-8),
--   journey.learned[spell] = level. The Map page lists a land's places (Ex.placesOn), Trophies gets
--   CORNERS OF THE MAP and STANDING AMONG THE FACTIONS, chapters and Today's entry tell them.
-- Client lines are read through their own format strings (J.tales.read); ASCII, our own wording, all pcall'd.
local _, ns = ...
local Q = ns.quests
local J = ns.journey
if not J then return end
local function try(...) return Q.try(...) end

local Ex = {}
J.explore = Ex

Ex.LEARN_GAP = 8       -- seconds of "You have learned" lines that make one trainer visit
Ex.QUIET = 10          -- the first seconds after start are a baseline (a new character learns its first spells)
Ex.MARKS = { 10, 25, 50, 100, 150, 200, 300, 400, 500 }
Ex.TIERS = { "Hated", "Hostile", "Unfriendly", "Neutral", "Friendly", "Honored", "Revered", "Exalted" }

J.ICON.discover = "INV_Misc_Map_01"
J.ICON.standing = "INV_Misc_Note_02"
J.ICON.learned = "INV_Misc_Book_09"
J.KEEP.standing = true

local function plain(s) return Q.plain(tostring(s or "")) end
local function now() return J.now() end
local function n0(v) return tonumber(v) or 0 end
local function journal()
  local j = J.data()
  if type(j.places) ~= "table" then j.places = {} end
  if type(j.standing) ~= "table" then j.standing = {} end
  if type(j.learned) ~= "table" then j.learned = {} end
  return j
end
local function zone()
  local _, land = J.here()
  return land and plain(land) or nil
end
local function pick(lines, seed, kind, vars)
  if J.fresh then return J.fresh(lines, seed, kind, vars) end
  return J.fill(J.pick(lines, seed), vars)
end
local function ordinal(n)
  local s = tostring(n)
  local last2, last = n % 100, n % 10
  if last2 >= 11 and last2 <= 13 then return s .. "th" end
  return s .. (last == 1 and "st" or last == 2 and "nd" or last == 3 and "rd" or "th")
end
-- a chat line's text without colours and links ("|cff..|Hspell:..|h[Cleave]|h|r" -> "Cleave")
local function clean(s)
  s = tostring(s or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|H.-|h(.-)|h", "%1")
  return (s:gsub("^%[(.*)%]$", "%1"))
end
local function read(text, global, fallback)
  if J.tales and J.tales.read then return J.tales.read(text, global, fallback) end
end

----------------------------------------------------------------------------
-- The words
----------------------------------------------------------------------------
local DISCOVER = { "Found %place% in %zone%", "Came upon %place%, out in %zone%", "Marked %place% on the map of %zone%",
  "Wandered into %place% and wrote it on the map of %zone%", "Stumbled on %place% in %zone%", "First steps into %place%, %zone%",
  "Crested a rise in %zone% and there was %place%", "Added %place% to the map of %zone%", "Followed the road in %zone% to %place%",
  "Saw %place% for the first time, there in %zone%" }
local DISCOVER_LOST = { "Found %place%, wherever this is", "Came upon %place%", "Marked %place% on the map",
    "Found a new place: %place%",
    "Wrote %place% on the map" }
local DISCOVER_MARK = { "The %nth% place on your map: %place%, in %zone%", "%place% in %zone% makes %n% places discovered",
  "%n% corners of the world found, the latest %place% in %zone%", "With %place% in %zone%, the map holds %n% places of yours",
    "Another dot on the map, the %nth%: %place% in %zone%",
    "%place% in %zone%: %n% places found, and the map keeps growing" }
local RISE = {
  [5] = { "The folk of %faction% count you as a friend now", "Friendly with %faction% now: the guards nod as you pass",
    "The people of %faction% have warmed to you. Friendly, they say", "Earned the friendship of %faction%" },
  [6] = { "Honored by %faction%", "The people of %faction% speak your name with respect now: Honored",
    "Honored by %faction%. The merchants have started to smile", "Rose to Honored with %faction%" },
  [7] = { "Revered by %faction%", "In %faction% they hold you in reverence now", "Revered by %faction%: they tell stories about you there",
    "Rose to Revered with %faction%. Few get this far" },
  [8] = { "Exalted with %faction%. There is no higher honour to give", "The people of %faction% have made you one of their own: Exalted",
    "Exalted with %faction%. Every door in their halls is open to you",
    "Exalted with %faction%. Your name is carved somewhere in their halls now" },
}
local FALL = { "%tier% with %faction% now. Bridges, burned", "Fell to %tier% with %faction%. They will remember",
  "%tier% with %faction% now. Best not to visit for a while",
    "Lost standing with %faction%: %tier% now",
    "%tier% with %faction%. Not every deed makes friends" }
local NEUTRAL = { "Back to Neutral with %faction%. A fresh start, of sorts", "The glares from %faction% have stopped: Neutral again",
    "Neutral with %faction% again. Old grudges, slowly fading",
    "Neutral with %faction% once more. Not friends, but not enemies" }
local LEARN_ONE = { "Learned %spells% in %zone%", "A new art: %spells%, learned in %zone%", "Took up %spells% at the trainer in %zone%",
  "Practised %spells% until it came naturally, there in %zone%",
    "Picked up %spells% from the trainer in %zone%",
    "Added %spells% to your arsenal in %zone%" }
local LEARN_MANY = { "Learned %spells% in %zone%", "New arts from the trainer in %zone%: %spells%",
  "Came away from the trainer in %zone% with %spells%", "Studied hard in %zone% and learned %spells%",
    "The trainer in %zone% had a full lesson: %spells%",
    "Spent your coin wisely in %zone%: %spells%" }

----------------------------------------------------------------------------
-- Places
----------------------------------------------------------------------------
-- Every place discovered so far, and how many.
function Ex.placeCount()
  local j = journal()
  if tonumber(j.placeN) then return tonumber(j.placeN) end
  local n = 0
  for _, list in pairs(j.places) do
    if type(list) == "table" then for _ in pairs(list) do n = n + 1 end end
  end
  j.placeN = n
  return n
end
-- The places of one land, oldest first: { { name, t, l } }
function Ex.placesOn(land)
  local j = journal()
  local list = land and j.places[plain(land)]
  local out = {}
  for name, rec in pairs(type(list) == "table" and list or {}) do
    out[#out + 1] = { name = name, t = type(rec) == "table" and n0(rec.t) or 0, l = type(rec) == "table" and rec.l or nil }
  end
  table.sort(out, function(a, b) if a.t ~= b.t then return a.t < b.t end return a.name < b.name end)
  return out
end

function Ex.discover(place)
  place = plain(clean(place)):gsub("^%s+", ""):gsub("[%s%.!]+$", "")
  if place == "" then return end
  local j = journal()
  local land = zone()
  local key = land or "Elsewhere"
  if type(j.places[key]) ~= "table" then j.places[key] = {} end
  if j.places[key][place] then return end
  local n = Ex.placeCount() + 1
  j.places[key][place] = { t = now(), l = J.level() }
  j.placeN = n
  local mark
  for _, m in ipairs(Ex.MARKS) do if m == n then mark = true end end
  local vars = { place = place, zone = land or "the wilds", n = tostring(n), nth = ordinal(n) }
  local text
  if mark and land then text = pick(DISCOVER_MARK, place .. n, "discover", vars)
  elseif land then text = pick(DISCOVER, place .. key, "discover", vars)
  else text = pick(DISCOVER_LOST, place, "discover", vars) end
  J.add("discover", text, mark and (n .. " places discovered") or nil, { who = place, n = n })
end

----------------------------------------------------------------------------
-- Factions
----------------------------------------------------------------------------
local function tierOf(name)
  name = plain(name):lower()
  for i = 1, 8 do
    local g = _G["FACTION_STANDING_LABEL" .. i]
    if (type(g) == "string" and plain(g):lower() == name) or Ex.TIERS[i]:lower() == name then return i end
  end
end
Ex.tierOf = tierOf

-- "the Stormwind" reads badly: a faction name gets its own article only when it's a people
-- ("Darnassus" stays bare, "Timbermaw Hold" too); we keep the client's name and add nothing.
function Ex.standing(tierName, faction)
  local tier = tierOf(tierName)
  faction = plain(clean(faction)):gsub("[%s%.!]+$", "")
  if not tier or faction == "" then return end
  local j = journal()
  local was = tonumber(j.standing[faction])
  j.standing[faction] = tier
  if was == tier then return end
  local vars = { faction = faction, tier = Ex.TIERS[tier] }
  local text
  if tier >= 5 and (not was or tier > was) then text = pick(RISE[tier], faction .. tier, "standing", vars)
  elseif tier == 4 and was and was < 4 then text = pick(NEUTRAL, faction, "standing", vars)
  elseif tier <= 3 and (not was or tier < was) then text = pick(FALL, faction .. tier, "standing", vars) end
  if text then J.add("standing", text, Ex.TIERS[tier] .. " with " .. faction, { who = faction, n = tier }) end
end

----------------------------------------------------------------------------
-- New arts
----------------------------------------------------------------------------
local started, learning = nil, nil
local function names(list)
  if #list == 1 then return list[1] end
  if #list <= 4 then return table.concat(list, ", ", 1, #list - 1) .. " and " .. list[#list] end
  return table.concat(list, ", ", 1, 3) .. " and " .. (#list - 3) .. " more"
end
function Ex.flushLearned()
  local l = learning
  learning = nil
  if not l or #l.list == 0 then return end
  local land = zone() or "the wilds"
  local vars = { spells = names(l.list), zone = land }
  J.add("learned", pick(#l.list == 1 and LEARN_ONE or LEARN_MANY, l.list[1] .. land, "learned", vars),
    #l.list > 1 and (#l.list .. " new abilities") or nil, { who = table.concat(l.list, ","), n = #l.list })
end
function Ex.learn(spell)
  spell = plain(clean(spell)):gsub("[%s%.!]+$", "")
  local rank = tonumber(spell:match("%(Rank (%d+)%)$"))
  if rank and rank > 1 then return end
  spell = spell:gsub("%s*%(Rank %d+%)$", "")
  if spell == "" then return end
  local j = journal()
  if j.learned[spell] then return end
  j.learned[spell] = J.level()
  if started and GetTime() - started < Ex.QUIET then return end
  learning = learning or { list = {} }
  learning.list[#learning.list + 1] = spell
  learning.at = GetTime()
  local stamp = learning.at
  ns.after(Ex.LEARN_GAP, function()
    if learning and learning.at == stamp then
      local ok, err = pcall(Ex.flushLearned)
      if not ok and not Ex.errored then Ex.errored = true; ns.sayAs("journey", "journey explore error: " .. plain(err)) end
    end
  end)
end

----------------------------------------------------------------------------
-- Reading the client's lines
----------------------------------------------------------------------------
local lastPlace, lastPlaceAt
function Ex.line(text)
  if type(text) ~= "string" then return end
  if type(issecretvalue) == "function" and issecretvalue(text) then return end
  local a = read(text, "ERR_ZONE_EXPLORED_XP", "Discovered %s: %d experience gained")
    or read(text, "ERR_ZONE_EXPLORED", "Discovered: %s")
  if a and a[1] then
    -- the same discovery arrives both as an info message and in chat
    if lastPlace == a[1] and GetTime() - (lastPlaceAt or 0) < 5 then return true end
    lastPlace, lastPlaceAt = a[1], GetTime()
    Ex.discover(a[1])
    return true
  end
  a = read(text, "FACTION_STANDING_CHANGED", "You are now %s with %s.")
  if a and a[1] and a[2] then Ex.standing(a[1], a[2]); return true end
  a = read(text, "ERR_LEARN_SPELL_S", "You have learned a new spell: %s.")
    or read(text, "ERR_LEARN_ABILITY_S", "You have learned a new ability: %s.")
  if a and a[1] then Ex.learn(a[1]); return true end
end

----------------------------------------------------------------------------
-- What a chapter, the day and the trophies say
----------------------------------------------------------------------------
local Vo = J.voice
if Vo and Vo.M and Vo.noticers then
  local NEW = {
    exPlaces = {
      chronicle = { "%name% put %n% new places on the map, %p% among them.", "The map grew by %n% places, %p% the first of them." },
      fireside = { "You found %n% new places this time round, starting with %p%. The map's filling up.",
        "%N% new spots on the map, %p% included. Nosy, aren't you?" },
      bard = { "%N% new places the hero's feet first knew, and %p% the first of them.", "The map widened: %p%, and %n% places more besides." } },
    exPlace = {
      chronicle = { "%p% was found and set down on the map.", "%name% came upon %p% for the first time." },
      fireside = { "And you found %p%. Worth the walk.", "You came across %p% for the first time." },
      bard = { "To %p% the road wound, and the map took it in.", "%P% was found, and named in the song." } },
    exStanding = {
      chronicle = { "In the eyes of %f%, %name% rose to %tier%.", "%name% was counted %tier% by %f%." },
      fireside = { "The folk of %f% decided they like you: %tier% now.", "You're %tier% with %f% now. They'll give you the good prices." },
      bard = { "In %f% the cups were raised to you: %tier%.", "In the halls of %f% the hero's name rose to %tier%." } },
    exLearned = {
      chronicle = { "New arts were learned: %s%.", "At the trainer, %name% learned %s%." },
      fireside = { "You picked up %s% at the trainer. Remember to put it on your bars.", "New tricks this level: %s%." },
      bard = { "New arts were taught, and the hero learned %s%.", "To the hero's hands came %s%." } },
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
    local places, firstPlace, standing, learned = 0, nil, nil, {}
    for _, e in ipairs(c.events) do
      if e.k == "discover" and type(e.who) == "string" then
        places = places + 1
        firstPlace = firstPlace or e.who
      elseif e.k == "standing" and type(e.who) == "string" and n0(e.n) >= 5 and (not standing or n0(e.n) >= n0(standing.n)) then
        standing = e
      elseif e.k == "learned" and type(e.who) == "string" then
        for s in e.who:gmatch("[^,]+") do if #learned < 3 then learned[#learned + 1] = s end end
      end
    end
    if places >= 3 then
      local n = say(places)
      c.add(3, 7, "exPlaces", { n = n, N = capital(n), p = firstPlace, P = capital(firstPlace) })
    elseif places >= 1 then
      c.add(2, 7, "exPlace", { p = firstPlace, P = capital(firstPlace) })
    end
    if standing then
      local tier = Ex.TIERS[n0(standing.n)] or "Friendly"
      c.add(n0(standing.n) >= 7 and 7 or 4, 6, "exStanding", { f = standing.who, F = capital(standing.who), tier = tier })
    end
    if #learned > 0 then
      local s = #learned == 1 and learned[1] or (table.concat(learned, ", ", 1, #learned - 1) .. " and " .. learned[#learned])
      c.add(3, 3, "exLearned", { s = s })
    end
  end
end

-- Today's entry: the places found and any new standing.
local function todayWrap()
  if not (J.tales and J.tales.todayLines) or Ex.wrappedToday then return end
  Ex.wrappedToday = true
  local today = J.tales.todayLines
  J.tales.todayLines = function(since)
    local out = today(since)
    local places, last, standing = 0, nil, nil
    for _, e in ipairs(J.data().events) do
      if n0(e.t) >= n0(since) then
        if e.k == "discover" and type(e.who) == "string" then places, last = places + 1, e.who
        elseif e.k == "standing" and type(e.who) == "string" and n0(e.n) >= 5 then standing = e end
      end
    end
    if places == 1 then out[#out + 1] = "You found " .. last .. " today."
    elseif places > 1 then out[#out + 1] = places .. " new places went on the map today, the last of them " .. last .. "." end
    if standing then out[#out + 1] = "You are " .. (Ex.TIERS[n0(standing.n)] or "Friendly") .. " with " .. standing.who .. " now." end
    return out
  end
end

local function placesCard(V, y)
  local U, C, W = V.U, V.C, V.W
  local j = journal()
  local total = Ex.placeCount()
  y = y + U.sectionTitle("CORNERS OF THE MAP", y, total > 0 and (ns.thousands(total) .. (total == 1 and " place" or " places") .. " discovered") or nil)
  if total == 0 then
    return y + U.T("Every village, camp and ruin you come upon for the first time is written down here.", 10, y, W - 20, "small", C.inkSoft) + 8
  end
  local lands = {}
  for land, list in pairs(j.places) do
    local n = 0
    for _ in pairs(type(list) == "table" and list or {}) do n = n + 1 end
    if n > 0 then lands[#lands + 1] = { land = land, n = n } end
  end
  table.sort(lands, function(a, b) if a.n ~= b.n then return a.n > b.n end return a.land < b.land end)
  local most = lands[1] and lands[1].n or 1
  for i, r in ipairs(lands) do
    if i > 6 then
      y = y + U.T("... and " .. (#lands - 6) .. " more lands.", 10, y, W - 20, "small", C.dim) + 4
      break
    end
    U.T(r.land, 10, y, W - 90, "small", C.ink)
    U.T(r.n == 1 and "1 place" or (r.n .. " places"), W - 90, y, 80, "small", C.inkSoft, "RIGHT")
    U.rect(10, y + 15, math.max(2, math.floor((W - 20) * r.n / most)), 3, { C.gold[1], C.gold[2], C.gold[3], 0.6 })
    y = y + 22
  end
  return y + 6
end

local function standingCard(V, y)
  local U, C, W = V.U, V.C, V.W
  local j = journal()
  local list = {}
  for faction, tier in pairs(j.standing) do
    if tonumber(tier) then list[#list + 1] = { faction = faction, tier = tonumber(tier) } end
  end
  if #list == 0 then return y end
  table.sort(list, function(a, b) if a.tier ~= b.tier then return a.tier > b.tier end return a.faction < b.faction end)
  y = y + U.sectionTitle("STANDING AMONG THE FACTIONS", y, #list == 1 and "1 faction" or (#list .. " factions"))
  for i, r in ipairs(list) do
    if i > 8 then break end
    local good = r.tier >= 5
    local col = good and { 0.25, 0.5, 0.15, 1 } or r.tier == 4 and C.inkSoft or { 0.55, 0.12, 0.08, 1 }
    U.T(r.faction, 10, y, W - 110, "small", C.ink)
    U.T(Ex.TIERS[r.tier] or "?", W - 110, y, 100, "small", col, "RIGHT")
    U.rect(10, y + 15, W - 20, 3, { 0, 0, 0, 0.1 })
    U.rect(10, y + 15, math.max(2, math.floor((W - 20) * r.tier / 8)), 3, { col[1], col[2], col[3], 0.7 })
    y = y + 22
  end
  return y + 6
end
J.moreTrophies = J.moreTrophies or {}
J.moreTrophies[#J.moreTrophies + 1] = placesCard
J.moreTrophies[#J.moreTrophies + 1] = standingCard

-- The Story filters and the map layers know the new kinds (JourneyBook.lua's exports).
do
  local F = J.FILTER_KINDS
  if type(F) == "table" then
    if F[6] then F[6].discover = true end
    if F[4] then F[4].standing = true; F[4].learned = true end
  end
  for _, lay in ipairs(type(J.LAYERS) == "table" and J.LAYERS or {}) do
    if lay.key == "travels" and lay.kinds then lay.kinds.discover = true end
    if lay.key == "fortunes" and lay.kinds then lay.kinds.standing = true; lay.kinds.learned = true end
  end
  local Lr = J.lore
  if Lr and type(Lr.CARD_KINDS) == "table" then Lr.CARD_KINDS.standing = "A new standing" end
end

----------------------------------------------------------------------------
-- Start
----------------------------------------------------------------------------
local frame
function ns.startJourneyExplore()
  if frame then return end
  started = GetTime()
  journal()
  todayWrap()
  frame = CreateFrame("Frame")
  for _, ev in ipairs({ "UI_INFO_MESSAGE", "CHAT_MSG_SYSTEM" }) do pcall(frame.RegisterEvent, frame, ev) end
  if ns.perfWatch then ns.perfWatch(frame, "JourneyExplore.lua") end
  frame:SetScript("OnEvent", function(_, event, a, b)
    local text = event == "UI_INFO_MESSAGE" and (type(b) == "string" and b or a) or a
    local ok, err = pcall(Ex.line, text)
    if not ok and not Ex.errored then Ex.errored = true; ns.sayAs("journey", "journey explore error: " .. plain(err)) end
  end)
end

function ns.journeyExploreDebugLines()
  local j = journal()
  local f, l = 0, 0
  for _ in pairs(j.standing) do f = f + 1 end
  for _ in pairs(j.learned) do l = l + 1 end
  return { "journey explore: " .. Ex.placeCount() .. " places, " .. f .. " factions, " .. l .. " abilities learned"
    .. (learning and (", " .. #learning.list .. " waiting") or "") }
end
