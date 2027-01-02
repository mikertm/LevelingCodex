-- JourneyTrials.lua: the tests and turnings of a long road (J.trials, Tr; after JourneyTome.lua). Every
-- kind is something the client reports; nothing is guessed.
--   reading     a book, a plaque or a page read for the first time (ITEM_TEXT_READY, ItemTextGetItem; a
--               player's letter has an ItemTextGetCreator and is left alone); journey.library[title] =
--               { t, l, z }; Tr.READ_DAY moments a day, the rest are only shelved
--   crossing    your first steps on another continent (ns.questWorld's continent of your map; the first
--               one seen is home), then every tenth crossing (journey.shores = { [c] = t, last, n })
--   homecoming  back in a land you last stood in Tr.HOME_LEVELS or more levels ago (journey.landSeen[land]
--               = { l, t }, first filled from the moments already written); the land of the first page has
--               lines of its own; not from a saddle in the sky, not in a city
--   stand       Tr.STAND or more foes beaten in one fight you walked away from (kill lines between
--               PLAYER_REGEN_DISABLED and PLAYER_REGEN_ENABLED); a new best, or the first of a day
--   giant       a foe Tr.GIANT or more levels above you brought down (levels read off your target)
--   unbroken    100, 250, 500, 1000 ... foes since your last fall (journey.trials.run)
--   ghostwalk   Tr.WALK or longer as a ghost before you stood up again; once a day
--   vigil       four, then eight hours on the road at one sitting (a break under ten minutes is no break)
--   stride      the third, fifth, eighth level of one day
-- Chapters (Vo.noticers), Today's entry (JourneyChronicle.lua's strip list), the filters, the map layers,
-- the cards and Trophies (TRIALS OF THE ROAD, THE LIBRARY) tell them. ASCII, our own wording, all pcall'd.
local _, ns = ...
local Q = ns.quests
local J = ns.journey
if not J then return end
local function try(...) return Q.try(...) end

local Tr = {}
J.trials = Tr

Tr.READ_DAY = 3
Tr.HOME_LEVELS = 10
Tr.STAND = 4
Tr.GIANT = 4
Tr.WALK = 240
Tr.UNBROKEN = { 100, 250, 500, 1000, 2000, 3000, 5000 }
Tr.VIGILS = { 4, 8 }
Tr.STRIDES = { [3] = true, [5] = true, [8] = true, [12] = true }

for k, icon in pairs({ reading = "INV_Misc_Book_09", crossing = "INV_Misc_Map_01", homecoming = "INV_Misc_Rune_01",
  stand = "Ability_Warrior_Cleave", giant = "Ability_Warrior_DefensiveStance", unbroken = "INV_Shield_05",
  ghostwalk = "Spell_Shadow_Possession", vigil = "INV_Misc_Candle_01", stride = "Ability_Rogue_Sprint" }) do J.ICON[k] = icon end
J.KEEP.crossing, J.KEEP.homecoming, J.KEEP.unbroken = true, true, true

local function plain(s) return Q.plain(tostring(s or "")) end
local function n0(v) return tonumber(v) or 0 end
local function now() return J.now() end
local function capital(s) return (tostring(s or ""):gsub("^%l", string.upper)) end
local function say(n) return J.lore and J.lore.say and J.lore.say(n) or tostring(n) end
local function secret(v) return issecretvalue and issecretvalue(v) end
local function yes(v) return not secret(v) and (v == true or v == 1) end
local function journal()
  local j = J.data()
  for _, k in ipairs({ "library", "shores", "landSeen", "trials" }) do if type(j[k]) ~= "table" then j[k] = {} end end
  return j
end
local function dayKey(t)
  local ok, d = pcall(function() return date("%Y%m%d", t or now()) end)
  return ok and type(d) == "string" and d or tostring(math.floor((t or now()) / 86400))
end
-- true once a day per key
local function onceToday(key)
  local t = journal().trials
  if type(t.day) ~= "table" then t.day = {} end
  if t.day[key] == dayKey() then return false end
  t.day[key] = dayKey()
  return true
end
local function zone()
  local _, land = J.here()
  return land and plain(land) or "the wilds"
end
local function add(kind, lines, seed, vars, detail, extra)
  vars.zone = vars.zone or zone()
  return J.add(kind, J.fresh(lines, kind .. tostring(seed), kind, vars), detail, extra)
end
local function mid(s) return (plain(s):gsub("^The ", "the ")) end

----------------------------------------------------------------------------
-- The words
----------------------------------------------------------------------------
Tr.LINES = {
  reading = { "Read \"%title%\" from the first line to the last, standing up", "Sat down with \"%title%\" and let the road wait",
    "Blew the dust off \"%title%\" and learned something by it", "Found \"%title%\" in %zone%, and read it twice to be sure",
    "Turned the pages of \"%title%\". Someone took care over those words", "Lost half an hour to \"%title%\" and did not regret it",
    "\"%title%\": read, considered, and only slightly smudged", "Opened \"%title%\" out of curiosity and closed it a little wiser",
    "Read \"%title%\" in %zone%, moving your lips only at the hard words" },
  crossing = { "Stepped ashore on another continent. Everything smelled different, even the mud",
    "Crossed the sea and set foot on a new shore, legs still swaying", "Left one half of the world behind and began on the other",
    "Walked off the boards onto a land where nobody knew the name. That would change",
    "The first steps on a far shore, in %zone%, with salt still on the boots",
    "Came over the water to %zone% and found the world was twice the size you thought" },
  crossings = { "Crossed the sea for the %n%th time. The sailors nod to you now", "The %n%th crossing. You sleep through them these days",
    "Over the water once more, the %n%th time by this book's count", "%n% crossings now. The sea has stopped being an adventure and become a road" },
  homecoming = { "Came back to %zone%, %levels% levels wiser. The road there seemed shorter", "%zone% again, after all this time. The wolves gave you more room",
    "Walked through %zone% as a guest where you once walked as prey", "Back in %zone%, where every bend had a memory standing in it",
    "Returned to %zone% and found it just as you left it, and yourself not at all", "Old ground: %zone%. You knew the paths, and they knew you",
    "Passed through %zone% again and finally looked at the view", "%zone%, %levels% levels on. Somebody waved, not knowing they once saved your life" },
  hometown = { "Home. %zone%, where the first page was written, and smaller than you remembered",
    "Came back to %zone%, where all of this began. Nobody recognised the armour", "Stood again in %zone%, on the spot where the road started, and thought of everyone since",
    "Returned to %zone% %levels% levels later. The new faces stared, the way you used to", "Walked the first road again in %zone%, and it was over before you knew it" },
  stand = { "Stood in the middle of %n% foes in %zone% and was the only one who walked out", "%N% against one in %zone%. They should have brought more",
    "Turned at bay in %zone% and put down %n% before the dust settled", "Took on %n% at once in %zone%. It was not the plan. It worked",
    "Fought %n% of them back to back with nobody, and won", "%N% foes in one fight, and at the end of it one pair of boots still standing",
    "Pulled a little too much in %zone%: %n% of them. Not one got home", "Held your ground in %zone% while %n% came, and %n% fell" },
  giant = { "Brought down %who%, %gap% levels your better. Nobody had told you it couldn't be done",
    "Picked a fight with %who%, %gap% levels above you, and won it", "%Who% was %gap% levels too much for you. %Who% is dead now",
    "Felled %who% in %zone%, against all sense and %gap% levels", "Looked up at %who%, a long way up, and then down at %who%",
    "Beat %who% in %zone% with %gap% levels between you and no margin at all" },
  unbroken = { "%N% foes since the last fall, and still on your feet", "%N% in a row have tried it now. None of them managed",
    "%N% victories without a single walk back from the graveyard", "The spirit healer has begun to wonder about you: %n% foes and not one visit",
    "%N% foes between you and your last mistake", "Unbroken: %n% foes met, %n% foes beaten" },
  ghostwalk = { "Walked a long grey road back to your body in %zone%. It gives a person time to think", "%Time% a ghost in %zone%, and then the world had colour again",
    "Took the long way back from the graveyard. It is always the long way", "Wandered %zone% as a shade for %time%, and was glad to be heavy again",
    "The walk back was %time% of silence. Then breath, and all the noise of living", "Searched %zone% for yourself, and in the end you were lying where you left you" },
  vigil = { "%Hours% hours on the road without a rest. The legs have stopped complaining, which is worrying",
    "%Hours% hours at one sitting. The candle is a stub and the story is not done", "Still walking after %hours% hours. Somebody should fetch you a chair",
    "%Hours% hours straight. Eat something. The road will still be here", "Kept the road for %hours% hours together, and would not hear of stopping",
    "%Hours% hours in, and saying \"just one more\" as though it were the first time" },
  stride = { "%N% levels in a single day. The ink could hardly keep up", "The %nth% level since this morning. The boots have not caught up with you yet",
    "%N% levels today. Whatever you ate for breakfast, eat it again", "Outran the chapter: %n% levels in one day", "%N% levels between waking and now. Some take a week over that",
    "A day of giant strides: %n% levels, one after another" },
}

----------------------------------------------------------------------------
-- Reading
----------------------------------------------------------------------------
function Tr.read()
  local title = try(ItemTextGetItem)
  if type(title) ~= "string" or secret(title) then return end
  local by = try(ItemTextGetCreator)
  if by and by ~= "" then return end -- a player's letter
  title = plain(title)
  if title == "" or #title > 70 then return end
  local j = journal()
  if j.library[title] then return end
  local _, land = J.here()
  j.library[title] = { t = now(), l = J.level(), z = land and plain(land) or nil }
  local t = j.trials
  t.books = n0(t.books) + 1
  local key = dayKey()
  if t.readDay ~= key then t.readDay, t.readN = key, 0 end
  if t.readN >= Tr.READ_DAY then return end
  t.readN = t.readN + 1
  add("reading", Tr.LINES.reading, title, { title = title }, "Book " .. t.books .. " in your library", { who = title, n = t.books })
  ns.refreshTab("journey")
end

----------------------------------------------------------------------------
-- Shores and lands
----------------------------------------------------------------------------
local function flying() return yes(try(UnitOnTaxi, "player")) end

local function seedLands(j)
  if j.trials.lands then return end
  j.trials.lands = true
  for _, e in ipairs(j.events) do
    local land = e.m and J.landOf(e.m)
    if land then j.landSeen[land] = { l = n0(e.l), t = n0(e.t) } end
  end
end
-- The land the first page was written in.
function Tr.homeland(j)
  for _, e in ipairs(j.events) do
    local land = e.m and J.landOf(e.m)
    if land then return land end
  end
end
function Tr.lookRound()
  if J.inInstance and J.inInstance() then return end
  if flying() then return end
  local _, land, map = J.here()
  local j = journal()
  seedLands(j)
  local w = map and ns.questWorld and ns.questWorld[map]
  local c = type(w) == "table" and w[1] or nil
  if c then
    local s = j.shores
    if s.last == nil then
      -- an older journal may already have been over the water
      for _, e in ipairs(j.events) do
        local ew = e.m and ns.questWorld[e.m]
        if type(ew) == "table" and ew[1] ~= nil then s[ew[1]] = s[ew[1]] or n0(e.t) end
      end
      s[c] = s[c] or now()
    elseif s.last ~= c then
      s.n = n0(s.n) + 1
      if not s[c] then
        s[c] = now()
        add("crossing", Tr.LINES.crossing, "shore" .. c, {}, "A new continent", { n = s.n })
      elseif s.n % 10 == 0 then
        add("crossing", Tr.LINES.crossings, s.n, { n = tostring(s.n) }, "Crossing " .. s.n, { n = s.n })
      end
    end
    s.last = c
  end
  if land then
    land = plain(land)
    local lvl, seen = J.level(), j.landSeen[land]
    local city = J.story and J.story.CLIMATE and J.story.CLIMATE[land] == "City"
    -- (only by arriving: the land you were in at the last look is no return)
    local arrived = j.trials.at ~= nil and j.trials.at ~= land
    j.trials.at = land
    if seen and arrived and not city and lvl - n0(seen.l) >= Tr.HOME_LEVELS then
      local home = Tr.homeland(j) == land
      local gap = lvl - n0(seen.l)
      j.trials.returns = n0(j.trials.returns) + 1
      add("homecoming", home and Tr.LINES.hometown or Tr.LINES.homecoming, land .. lvl, { zone = land, levels = say(gap) },
        "Last seen at level " .. n0(seen.l), { who = land, n = gap })
    end
    if seen then seen.l, seen.t = lvl, now() else j.landSeen[land] = { l = lvl, t = now() } end
  end
end

----------------------------------------------------------------------------
-- Fights
----------------------------------------------------------------------------
local levels, levelN = {}, 0 -- name -> the level last read off a target
local fight = nil -- foes beaten in the fight now on
function Tr.readTarget()
  local ok, attack = pcall(UnitCanAttack, "player", "target")
  if not ok or not yes(attack) then return end
  if yes(try(UnitIsPlayer, "target")) then return end
  local name, lv = try(ns.unitName, "target"), try(UnitLevel, "target")
  if type(name) ~= "string" or secret(name) or secret(lv) then return end
  lv = tonumber(lv)
  if not lv or lv < 1 then return end
  if not levels[name] then
    levelN = levelN + 1
    if levelN > 200 then levels, levelN = {}, 1 end
  end
  levels[name] = lv
end
function Tr.killed(name)
  if fight then fight = fight + 1 end
  local t = journal().trials
  t.run = n0(t.run) + 1
  if t.run > n0(t.best) then t.best = t.run end
  for _, m in ipairs(Tr.UNBROKEN) do
    if t.run == m then add("unbroken", Tr.LINES.unbroken, m .. n0(J.data().deaths), { n = say(m), N = capital(say(m)) }, m .. " foes without a fall", { n = m }) end
  end
  local lv = type(name) == "string" and levels[name]
  local gap = lv and lv - J.level() or 0
  if gap >= Tr.GIANT then
    local more = gap > n0(t.giant)
    if more then t.giant, t.giantName = gap, plain(name) end
    if onceToday("giant") or more then
      local who = mid(name)
      add("giant", Tr.LINES.giant, name .. gap, { who = who, Who = capital(who), gap = say(gap) }, "Level " .. lv .. " against your " .. J.level(), { who = plain(name), n = gap })
    end
  end
end
function Tr.fightOver()
  local n = fight
  fight = nil
  if not n or n < Tr.STAND or yes(try(UnitIsDeadOrGhost, "player")) then return end
  local t = journal().trials
  local more = n > n0(t.stand)
  if more then t.stand = n end
  if onceToday("stand") or more then
    add("stand", Tr.LINES.stand, n .. now(), { n = say(n), N = capital(say(n)) }, plain(n .. " foes in one fight"), { n = n })
  end
end

----------------------------------------------------------------------------
-- Falls, long days and quick ones
----------------------------------------------------------------------------
local ghostAt
function Tr.died()
  journal().trials.run = 0
  fight = nil
end
function Tr.risen()
  local since = ghostAt
  ghostAt = nil
  if not since then return end
  local secs = GetTime() - since
  local t = journal().trials
  if secs > n0(t.walk) then t.walk = math.floor(secs) end
  if secs >= Tr.WALK and secs < 3600 and onceToday("walk") then
    local time = J.voice and J.voice.span and J.voice.span(secs) or (math.floor(secs / 60) .. " minutes")
    add("ghostwalk", Tr.LINES.ghostwalk, now(), { time = time, Time = capital(time) }, "Back among the living")
  end
end
-- once a minute: how long this sitting has lasted (a /reload or a short break doesn't end it)
function Tr.watch()
  local t = journal().trials
  if not t.sitAt or now() - n0(t.sitSeen) > 600 or now() < n0(t.sitSeen) then t.sitAt, t.sitTold = now(), 0 end
  t.sitSeen = now()
  local hours = (now() - t.sitAt) / 3600
  if hours * 3600 > n0(t.sitting) then t.sitting = math.floor(hours * 3600) end
  for i, h in ipairs(Tr.VIGILS) do
    if hours >= h and n0(t.sitTold) < i then
      t.sitTold = i
      add("vigil", Tr.LINES.vigil, h .. t.sitAt, { hours = say(h), Hours = capital(say(h)) }, say(h) .. " hours at one sitting", { n = h })
    end
  end
end
local NTH = { [3] = "third", [5] = "fifth", [8] = "eighth", [12] = "twelfth" }
function Tr.leveled()
  local t = journal().trials
  local key = dayKey()
  if t.levelDay ~= key then t.levelDay, t.levelN = key, 0 end
  t.levelN = n0(t.levelN) + 1
  if t.levelN > n0(t.stride) then t.stride = t.levelN end
  if Tr.STRIDES[t.levelN] then
    local n = t.levelN
    add("stride", Tr.LINES.stride, key .. n, { n = say(n), N = capital(say(n)), nth = NTH[n] }, n .. " levels in a day", { n = n })
  end
end

----------------------------------------------------------------------------
-- Filters, layers, cards, highlights
----------------------------------------------------------------------------
do
  local F = J.FILTER_KINDS
  if type(F) == "table" then
    if F[3] then F[3].stand, F[3].giant, F[3].unbroken = true, true, true end
    if F[4] then F[4].reading, F[4].stride, F[4].unbroken = true, true, true end
    if F[6] then F[6].crossing, F[6].homecoming, F[6].vigil = true, true, true end
    if F[7] then F[7].ghostwalk = true end
  end
  for _, lay in ipairs(type(J.LAYERS) == "table" and J.LAYERS or {}) do
    if lay.kinds then
      if lay.key == "battles" then lay.kinds.stand, lay.kinds.giant, lay.kinds.unbroken = true, true, true end
      if lay.key == "fortunes" then lay.kinds.reading, lay.kinds.stride = true, true end
      if lay.key == "travels" then lay.kinds.crossing, lay.kinds.homecoming, lay.kinds.vigil = true, true, true end
      if lay.key == "falls" then lay.kinds.ghostwalk = true end
    end
  end
  local cards = J.lore and J.lore.CARD_KINDS
  if type(cards) == "table" then
    cards.crossing, cards.homecoming, cards.unbroken = "A far shore", "An old road", "Unbroken"
    cards.stand, cards.giant = "A last stand that wasn't", "Bigger than you"
    -- (no card for stride: it is written at a level-up, and the level-up banner is the card there)
  end
  if type(J.HIGHLIGHT) == "table" then
    for k, w in pairs({ crossing = 8, giant = 7, stand = 6, unbroken = 6, homecoming = 6, stride = 5, reading = 3, vigil = 3, ghostwalk = 3 }) do J.HIGHLIGHT[k] = w end
  end
end

----------------------------------------------------------------------------
-- Chapters
----------------------------------------------------------------------------
local Vo = J.voice
if Vo and Vo.M and Vo.noticers then
  local NEW = {
    trReading = {
      chronicle = { "Among the finds of this chapter was a text, \"%title%\", which %name% read through.", "%name% is known to have read \"%title%\" at about this time.",
        "Not all of the learning was done with a blade: \"%title%\" was read here." },
      fireside = { "And you stopped to read \"%title%\". Yes, I noticed. No, I won't tell anyone.", "You read \"%title%\" in this one. All of it, or so you claim.",
        "There was a book, too: \"%title%\". You kept quoting it for days." },
      bard = { "A page lay open by the road, and the hero stopped to read it: \"%title%\".", "And in a quiet bar of the song, \"%title%\" was read by lamplight.",
        "There was a thing to read along the way, called \"%title%\", and the hero read it to the end." } },
    trBooks = {
      chronicle = { "%N% books and papers were read in the course of it.", "The library of %name% grew by %n% titles." },
      fireside = { "%N% books in one level. You're turning into a scholar.", "You read %n% different things along the way. Showing off, I think." },
      bard = { "%N% books were read along the way, and the hero remembers most of them.", "The hero read %n% books and papers in this verse, by any light there was." } },
    trCrossing = {
      chronicle = { "In this chapter %name% crossed the water for the first time, and the maps had to be redrawn.", "The sea was crossed. Few pages in this book are more important than the one on which that is written.",
        "Here the other half of the world enters the record." },
      fireside = { "And then you got on a boat, or whatever it was, and came off it somewhere completely new.", "This is the one where you found out how big the world is.",
        "You crossed the sea! I still think about your face when you saw the other side." },
      bard = { "Then over the wide salt water, and the old world sank behind.", "A new shore rose, and the song had to learn new names.", "Half of the world was sung. Here began the other half." } },
    trHome = {
      chronicle = { "The road led back to %land%, which had not changed, though %name% had.", "%name% was seen again in %land% after long absence.",
        "An old land returns to the record in this chapter: %land%." },
      fireside = { "You went back to %land%. It looked smaller, didn't it? It always does.", "And there you were in %land% again, pointing at things and saying \"I nearly died there\".",
        "Back to %land%, for old times' sake or for something you'd left behind." },
      bard = { "Round came the road to %land% again, and the hills were glad of the company.", "Old %land% heard a heavier step, and knew it all the same.", "To %land% the hero returned, and remembered being smaller there." } },
    trStand = {
      chronicle = { "On one occasion %name% faced %n% foes together, and was afterwards the only one present.", "It is recorded, with some astonishment, that %n% were fought at once and all %n% lost.",
        "One fight of this chapter was %n% against one. The one prevailed." },
      fireside = { "You took on %n% at once. On purpose? You say on purpose.", "%N% of them! At the same time! I'd have been up a tree.",
        "And there was that fight with %n% of them. You've told it better every time." },
      bard = { "%N% foes made a ring around the hero, and the ring was broken.", "Round the hero stood %n%, and then stood none.", "%N% foes stood against one hero, and only the hero was left to sing about it." } },
    trGiant = {
      chronicle = { "%Who%, by any measure too strong for %name%, was beaten regardless.", "Against advice, and against %who%, %name% won." },
      fireside = { "You beat %who%. You had no business beating %who%.", "%Who% was miles out of your league, and you went and did it anyway." },
      bard = { "%Who% was stronger by far than the hero, and it was %who% who fell.", "Small was the hero, and tall %who%, until the last note." } },
    trUnbroken = {
      chronicle = { "By now %n% foes had been met since the last fall, and none had made an end of %name%.", "The count of foes beaten without a fall reached %n% in this chapter." },
      fireside = { "%N% in a row without dying. I'm not saying anything. I don't want to jinx it.", "You'd gone %n% fights without a trip to the graveyard. Unheard of." },
      bard = { "%N% foes in a row have tried the hero, and the hero is still standing.", "The hero has beaten %n% foes without a fall, and still the drum goes on." } },
    trWalk = {
      chronicle = { "One return from the graveyard was so long that the record gives it a line of its own.", "%name% spent a good while of this chapter as a ghost, looking for the way back." },
      fireside = { "And that walk back to your body! I thought we'd lost you for good.", "You spent ages as a ghost. You said it was peaceful. You were lying." },
      bard = { "Long was the grey road, and thin the hero on it, and dear the first breath after.", "The hero's ghost went looking for its body, and was a long time finding it." } },
    trVigil = {
      chronicle = { "Much of this was done at a single sitting, and the hand that wrote it was tired.", "%name% kept the road for hours together here, and rested only when the chapter did." },
      fireside = { "You did most of this in one go. Your tea went cold. Twice.", "One long sitting, this one. I kept telling you to go to bed." },
      bard = { "Hour upon hour the hero stayed at it, and the song had to keep up.", "The hero went on for hours without a rest, and would not hear of one." } },
    trStride = {
      chronicle = { "It was one of %n% levels gained in a single day.", "The day had already seen %n% levels by the time this one was written." },
      fireside = { "That was your %n%-level day. You were unbearable about it.", "%N% levels in one day. Leave some for the rest of us." },
      bard = { "%N% levels in the turning of a single day, and this was one of them.", "In one day the hero climbed %n% levels, this one among them." } },
  }
  for slot, voices in pairs(NEW) do Vo.M[slot] = voices end
  -- a third and fourth line for the thinnest of them
  for slot, voices in pairs({
    trBooks = {
      chronicle = { "%name% read %n% texts in this chapter, and forgot only the dull ones.",
        "Among the other labors %n% books and papers were gone through, page by page." },
      fireside = { "You got through %n% bits of reading. I found crumbs in all of them.",
        "%N% things read, and an opinion on every one." },
      bard = { "Of ink there was plenty: the hero read %n% books and papers by the way.",
        "%N% times a page was turned to the last, and the road waited patiently." } },
    trGiant = {
      chronicle = { "No wager was laid on %name% against %who%. It would have paid handsomely.",
        "%Who% was the stronger by several levels. The levels were not enough." },
      fireside = { "%Who% was far too strong for you. Somebody forgot to tell you, luckily.",
        "I hid when I saw %who%. I came out for the good bit." },
      bard = { "Mighty was %who%, and mighty the fall, and light the step that walked away.",
        "The hero looked up, and up, at %who%; and then the hero looked down." } },
    trStride = {
      chronicle = { "Seldom has so much ground been covered in a day: %n% levels, of which this was one.",
        "The ink of the last level was not dry when this one was begun. That day saw %n%." },
      fireside = { "%N% levels before bed. I ran out of ink.",
        "You did %n% levels that day. I still don't know how you did it." },
      bard = { "Swift was the day that carried the hero up %n% levels, and this among them.",
        "%N% levels between waking and sleeping: the drum could hardly keep time." } },
    trUnbroken = {
      chronicle = { "The spirit healers had not seen %name% in %n% fights, and may have worried.",
        "%N% fights had been won since the last fall. The record touches wood." },
      fireside = { "%N% fights and not one fall. Quick, touch something wooden.",
        "You'd won %n% fights on the trot. Walking a bit taller, too." },
      bard = { "Count them, all %n%, the foes that came; and count the falls, and find none.",
        "%N% times the blade was lifted, and never once did the hero lie down." } },
    trVigil = {
      chronicle = { "%name% was at it for hours without a pause, and most of this chapter was the result.",
        "It was a long watch. The road grew tired before %name% did." },
      fireside = { "Hours and hours, this one. Did you remember to eat?",
        "\"One more,\" you said, for about four hours." },
      bard = { "Long was the watch, and the hero kept it to the end.",
        "No bench, no bed, no backward look: on and on went the hero." } },
    trWalk = {
      chronicle = { "The way back from the graveyard was long in this chapter, and %name% had time to reflect.",
        "For some while %name% was a pale thing on the road, asking the way of nobody." },
      fireside = { "You took the scenic way back from the graveyard, didn't you?",
        "That was the longest walk of the whole book, and you did it dead." },
      bard = { "Far lay the body and slow went the shade, over hill, over water, to find it.",
        "Long wandered the hero where color is not, and came home to it gladly." } },
  }) do
    for voice, list in pairs(voices) do
      for _, line in ipairs(list) do table.insert(Vo.M[slot][voice], line) end
    end
  end
  Vo.noticers[#Vo.noticers + 1] = function(c)
    local by = {}
    for _, e in ipairs(c.events) do by[e.k] = by[e.k] or {}; table.insert(by[e.k], e) end
    local function first(k) return by[k] and by[k][1] end
    local b = first("reading")
    if b and #by.reading > 1 then c.add(4, 6, "trBooks", { n = say(#by.reading), N = capital(say(#by.reading)) })
    elseif b and type(b.who) == "string" then c.add(4, 6, "trReading", { title = b.who }) end
    local x = first("crossing")
    if x and x.d == "A new continent" then c.add(9, 1, "trCrossing", {}) end
    local h = first("homecoming")
    if h and type(h.who) == "string" then c.add(6, 2, "trHome", { land = mid(h.who) }) end
    local function most(k)
      local top
      for _, e in ipairs(by[k] or {}) do if not top or n0(e.n) > n0(top.n) then top = e end end
      return top
    end
    local s = most("stand")
    if s and n0(s.n) > 0 then c.add(6, 4, "trStand", { n = say(s.n), N = capital(say(s.n)) }) end
    local g = most("giant")
    if g and type(g.who) == "string" then c.add(7, 4, "trGiant", { who = mid(g.who), Who = capital(mid(g.who)) }) end
    local u = most("unbroken")
    if u and n0(u.n) > 0 then c.add(5, 5, "trUnbroken", { n = say(u.n), N = capital(say(u.n)) }) end
    if first("ghostwalk") then c.add(4, 5, "trWalk", {}) end
    if first("vigil") then c.add(3, 8, "trVigil", {}) end
    local d = most("stride")
    if d and n0(d.n) > 0 then c.add(4, 8, "trStride", { n = say(d.n), N = capital(say(d.n)) }) end
  end
end

----------------------------------------------------------------------------
-- Trophies: TRIALS OF THE ROAD and THE LIBRARY
----------------------------------------------------------------------------
local function trialsCard(V, y)
  local U, C, W = V.U, V.C, V.W
  local j = journal()
  local t = j.trials
  local rows = {}
  local function row(kind, label, value) if value then rows[#rows + 1] = { J.ICON[kind], label, value } end end
  row("unbroken", "Most foes beaten without a fall", n0(t.best) >= 20 and ns.thousands(n0(t.best)))
  row("unbroken", "Foes since the last fall", n0(t.run) >= 20 and ns.thousands(n0(t.run)))
  row("stand", "Most foes beaten in one fight", n0(t.stand) > 0 and say(t.stand))
  row("giant", t.giantName and ("Biggest upset: " .. t.giantName) or "Biggest upset", n0(t.giant) > 0 and (t.giant .. " levels up"))
  row("stride", "Most levels in one day", n0(t.stride) >= 2 and say(t.stride))
  row("vigil", "Longest sitting", n0(t.sitting) >= 1800 and J.draw.duration(t.sitting))
  row("ghostwalk", "Longest walk as a ghost", n0(t.walk) >= 60 and J.draw.duration(t.walk))
  row("crossing", "Crossings between the continents", n0(j.shores.n) > 0 and ns.thousands(j.shores.n))
  row("homecoming", "Returns to an old land", n0(t.returns) > 0 and ns.thousands(t.returns))
  if #rows == 0 then return y end
  y = y + U.sectionTitle("TRIALS OF THE ROAD", y)
  for _, r in ipairs(rows) do
    U.icon(r[1], 10, y, 18)
    U.T(r[2], 34, y + 2, W - 140, "small", C.ink)
    U.T(r[3], W - 110, y + 2, 100, "small", C.gold, "RIGHT")
    y = y + 22
  end
  return y + 10
end
Tr.SHELF = 12
local function libraryCard(V, y)
  local U, C, W = V.U, V.C, V.W
  local list = {}
  for title, b in pairs(journal().library) do if type(b) == "table" then list[#list + 1] = { title = title, t = n0(b.t), l = n0(b.l), z = b.z } end end
  if #list == 0 then return y end
  table.sort(list, function(a, b) if a.t ~= b.t then return a.t > b.t end return a.title < b.title end)
  y = y + U.sectionTitle("THE LIBRARY", y, #list .. (#list == 1 and " title read" or " titles read"))
  if J.tome then y = y + J.tome.picture(V, "library", nil, #list, y, 260) end
  for i = 1, math.min(Tr.SHELF, #list) do
    local b = list[i]
    U.icon(J.ICON.reading, 10, y, 18)
    U.T(b.title, 34, y + 2, W - 160, "small", C.ink)
    U.T((b.z and (b.z .. ", ") or "") .. "level " .. b.l, W - 124, y + 2, 114, "small", C.inkSoft, "RIGHT")
    y = y + 22
  end
  if #list > Tr.SHELF then y = y + U.T("and " .. (#list - Tr.SHELF) .. " more on the shelves", 34, y + 2, W - 44, "small", C.inkSoft) + 4 end
  return y + 10
end
J.moreTrophies = J.moreTrophies or {}
J.moreTrophies[#J.moreTrophies + 1] = trialsCard
J.moreTrophies[#J.moreTrophies + 1] = libraryCard

----------------------------------------------------------------------------
-- Start
----------------------------------------------------------------------------
local frame
function ns.startJourneyTrials()
  if frame then return end
  journal()
  frame = CreateFrame("Frame")
  for _, ev in ipairs({ "ITEM_TEXT_READY", "ZONE_CHANGED_NEW_AREA", "PLAYER_ENTERING_WORLD", "PLAYER_TARGET_CHANGED", "PLAYER_REGEN_DISABLED",
    "PLAYER_REGEN_ENABLED", "CHAT_MSG_COMBAT_XP_GAIN", "PLAYER_DEAD", "PLAYER_ALIVE", "PLAYER_UNGHOST", "PLAYER_LEVEL_UP" }) do
    pcall(frame.RegisterEvent, frame, ev)
  end
  if ns.perfWatch then ns.perfWatch(frame, "JourneyTrials.lua") end
  local on = {
    ITEM_TEXT_READY = Tr.read,
    PLAYER_TARGET_CHANGED = Tr.readTarget,
    PLAYER_REGEN_DISABLED = function() fight = 0; Tr.readTarget() end,
    -- the last kill's line can follow the end of the fight
    PLAYER_REGEN_ENABLED = function() ns.after(0.5, function() if not yes(try(UnitAffectingCombat, "player")) then pcall(Tr.fightOver) end end) end,
    CHAT_MSG_COMBAT_XP_GAIN = function(text)
      local name = ns.killName and ns.killName(text)
      if name then Tr.killed(name) end
    end,
    PLAYER_DEAD = Tr.died,
    PLAYER_ALIVE = function() if yes(try(UnitIsGhost, "player")) then ghostAt = ghostAt or GetTime() end end,
    PLAYER_UNGHOST = Tr.risen,
    PLAYER_LEVEL_UP = Tr.leveled,
  }
  local function look() ns.after(4, function() pcall(Tr.lookRound) end) end
  on.ZONE_CHANGED_NEW_AREA, on.PLAYER_ENTERING_WORLD = look, look
  frame:SetScript("OnEvent", function(_, event, a)
    local ok, err = pcall(on[event], a)
    if not ok and not Tr.errored then Tr.errored = true; ns.sayAs("journey", "journey trials error: " .. plain(err)) end
  end)
  look()
  ns.every(60, function() pcall(Tr.watch); pcall(Tr.lookRound) end)
  pcall(Tr.watch)
end

function ns.journeyTrialsDebugLines()
  local j = journal()
  local t = j.trials
  return { "journey trials: " .. n0(t.run) .. " foes since the last fall (best " .. n0(t.best) .. "), stand " .. n0(t.stand) .. ", giant " .. n0(t.giant)
    .. ", books " .. n0(t.books) .. ", crossings " .. n0(j.shores.n) .. " (on continent " .. tostring(j.shores.last) .. "), returns " .. n0(t.returns)
    .. ", sitting " .. math.floor(n0(t.sitting) / 60) .. " min" .. (Tr.errored and " (an error was reported)" or "") }
end
