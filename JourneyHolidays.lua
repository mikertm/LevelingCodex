-- JourneyHolidays.lua: Azeroth's holidays and world events in the Journey (J.holidays, Hd; after JourneyExplore.lua).
--   holiday  a holiday or world event arriving (once per occurrence: the Lunar Festival, Love is in the Air,
--            Noblegarden, Children's Week, Midsummer, the Harvest Festival, Brewfest, Hallow's End, the Day
--            of the Dead, Pilgrim's Bounty, Winter Veil, the New Year, the Darkmoon Faire, the fishing
--            extravaganza) and a walk among the Darkmoon Faire's tents (its subzone, once per month)
--   A quest handed in while an event is on whose title has that event's words gets the event's own line
--   (e.hol = the key) and counts in journey.holidays[key] = { seen[occurrence] = t, quests, visits, levels }.
--   A level reached during an event gets a festive line one time in two; JourneyMirth's funny moments use
--   the event's pool; chapters, Today's entry and Trophies (FEASTS AND FESTIVALS) tell them.
-- Which events are on: the game's calendar (C_Calendar holidays of today) once it has answered, else
-- Hd.DATES (the fixed-date events only). English names; ASCII, our own wording, all pcall'd.
local _, ns = ...
local Q = ns.quests
local J = ns.journey
if not J then return end
local function try(...) return Q.try(...) end

local Hd = {}
J.holidays = Hd

Hd.TICK = 30          -- seconds between looks at the calendar and the subzone
Hd.LEVEL_CHANCE = 2   -- one level in this many gets a festive line while an event is on

J.ICON.holiday = "INV_Misc_Gift_01"
J.KEEP.holiday = true

local function plain(s) return Q.plain(tostring(s or "")) end
local function now() return J.now() end
local function n0(v) return tonumber(v) or 0 end
local function hash(s)
  local h = 0
  s = tostring(s or "")
  for i = 1, #s do h = (h * 31 + s:byte(i)) % 2147483647 end
  return h
end
local function journal()
  local j = J.data()
  if type(j.holidays) ~= "table" then j.holidays = {} end
  return j
end
local function rec(key)
  local j = journal()
  local r = j.holidays[key]
  if type(r) ~= "table" then r = { seen = {} }; j.holidays[key] = r end
  if type(r.seen) ~= "table" then r.seen = {} end
  return r
end
local function zone()
  local _, land = J.here()
  return land and plain(land) or "the wide world"
end
local function pick(lines, seed, vars)
  if J.fresh then return J.fresh(lines, seed, "holiday", vars) end
  return J.fill(J.pick(lines, seed), vars)
end

----------------------------------------------------------------------------
-- The events
----------------------------------------------------------------------------
-- match = words of the calendar's title (lower case); words = words of its quests' titles.
Hd.EVENTS = {
  lunar = { name = "Lunar Festival", the = "the Lunar Festival", icon = "INV_Misc_ElvenCoins", match = { "lunar festival" },
    words = { "elder", "lunar", "omen", "lantern" },
    arrive = { "The Lunar Festival came to Azeroth, and lanterns went up over %zone%",
      "The elders woke for the Lunar Festival while you were in %zone%", "Moonglade glowed for the Lunar Festival; you heard of it in %zone%",
    "Red lanterns and firecrackers: the Lunar Festival reached %zone%" },
    quest = { "Paid respects to an elder for the Lunar Festival in %zone% (%quest%)", "Lunar Festival business in %zone%: %quest%",
      "Earned a coin of ancestry the Lunar Festival way, %quest% in %zone%" },
    level = { "Reached level %n% under the Lunar Festival's lanterns in %zone%",
    "Level %n% in %zone%, and the elders say it is a lucky year",
    "Reached level %n% in %zone% with a Lunar Festival lantern still lit" } },
  love = { name = "Love is in the Air", the = "Love is in the Air", icon = "INV_ValentinesCandy", match = { "love is in the air" },
    words = { "love", "crush", "cologne", "perfume", "lovely", "heart", "valentine" },
    arrive = { "Love is in the Air: the capitals smelled of perfume, even from %zone%",
      "Pink paper hearts went up all over Azeroth; you were in %zone% when you noticed",
    "Lovers' lanterns in every capital: Love is in the Air reached %zone%" },
    quest = { "Did a good turn for Love is in the Air in %zone% (%quest%)", "Love is in the Air errand in %zone%: %quest%",
    "Played cupid in %zone% for Love is in the Air (%quest%)" },
    level = { "Reached level %n% in %zone% with love, apparently, in the air",
    "Level %n% in %zone%, and somebody sent you a card about it",
    "Level %n% in %zone%. Somewhere, someone wrote it in a heart-shaped card" } },
  noble = { name = "Noblegarden", the = "Noblegarden", icon = "INV_Egg_03", match = { "noblegarden" },
    words = { "noblegarden", "egg", "spring", "bunny" },
    arrive = { "Noblegarden came round, and painted eggs turned up in the grass near %zone%",
      "Spring came to Azeroth with Noblegarden; you were in %zone%",
    "Noblegarden: rabbits, eggs and too much chocolate, from the capitals to %zone%" },
    quest = { "Hunted Noblegarden eggs in %zone% (%quest%)", "A Noblegarden errand in %zone%: %quest%",
    "Noblegarden in %zone%: %quest%, and chocolate on your gloves" },
    level = { "Reached level %n% in %zone% with grass stains from egg hunting",
    "Reached level %n% in %zone% during Noblegarden, a basket of eggs on your arm",
    "Level %n% in %zone%, with a painted egg tucked in your bag for luck" } },
  children = { name = "Children's Week", the = "Children's Week", icon = "INV_Misc_Toy_01", match = { "children's week", "childrens week" },
    words = { "orphan", "children", "matron", "child" },
    arrive = { "Children's Week came, and the orphanages looked for kind adventurers. You were in %zone%",
      "The matrons sent word of Children's Week while you were in %zone%",
    "Children's Week began, and small faces looked up at every hero in %zone%" },
    quest = { "Showed an orphan the world for Children's Week (%quest%, %zone%)", "Children's Week in %zone%: %quest%. Small hands, big eyes",
    "Kept a promise to an orphan for Children's Week (%quest%, %zone%)" },
    level = { "Reached level %n% in %zone% with an orphan watching, very impressed",
    "Level %n% in %zone%, and the orphan at your side clapped the loudest",
    "Level %n% in %zone%; the orphan asked if you could fly now" } },
  midsummer = { name = "Midsummer Fire Festival", the = "the Midsummer Fire Festival", icon = "Spell_Fire_Fireball", match = { "midsummer" },
    words = { "flame", "fire festival", "bonfire", "midsummer", "torch" },
    arrive = { "The Midsummer Fire Festival lit its bonfires; the nearest smoke rose over %zone%",
      "Bonfires for Midsummer across Azeroth, and you in %zone% to see them",
    "The longest days came, and Midsummer bonfires burned near %zone%" },
    quest = { "Honoured the flame for Midsummer in %zone% (%quest%)", "Midsummer fire and %quest% in %zone%",
    "Fed a Midsummer bonfire in %zone% (%quest%)" },
    level = { "Reached level %n% in %zone% in the warm light of Midsummer",
    "Level %n% under the long Midsummer light of %zone%",
    "Level %n% in %zone%, with the Midsummer bonfires burning" } },
  harvest = { name = "Harvest Festival", the = "the Harvest Festival", icon = "INV_Misc_Food_33", match = { "harvest festival" },
    words = { "harvest", "fallen", "heroes" },
    arrive = { "The Harvest Festival came, a time to remember the fallen; you were in %zone%",
      "Harvest tables were laid out across Azeroth while you were in %zone%",
    "Harvest tables and quiet remembrance: the Harvest Festival reached %zone%" },
    quest = { "Remembered the fallen for the Harvest Festival (%quest%, %zone%)",
    "Laid an offering at the Harvest Festival (%quest%, %zone%)",
    "Left something for the fallen at the Harvest Festival (%quest%, %zone%)" },
    level = { "Reached level %n% in %zone% with the harvest in",
    "Level %n% in %zone% as the harvest was gathered",
    "Level %n% in %zone%, with a full belly from the harvest table" } },
  brewfest = { name = "Brewfest", the = "Brewfest", icon = "INV_Drink_04", match = { "brewfest" },
    words = { "brew", "keg", "ram", "barleybrew", "thunderbrew", "drunken", "dark iron" },
    arrive = { "Brewfest opened its taps; the smell of hops reached you in %zone%",
      "The dwarves rolled out the Brewfest kegs while you were in %zone%",
    "Kegs, sausages and dwarven songs: Brewfest reached %zone%" },
    quest = { "Did Brewfest's bidding in %zone% (%quest%), mostly sober", "Brewfest in %zone%: %quest%. Hic",
    "Hauled kegs for Brewfest in %zone% (%quest%), and only dropped one" },
    level = { "Reached level %n% in %zone% with a Brewfest stein in hand",
    "Level %n% in %zone%, raised a stein to yourself for Brewfest",
    "Level %n% in %zone%, and the Brewfest crowd sang a song about it, badly" } },
  hallow = { name = "Hallow's End", the = "Hallow's End", icon = "INV_Misc_Bag_28_Halloween", match = { "hallow's end", "hallows end" },
    words = { "candy", "bucket", "hallow", "wickerman", "headless", "pumpkin", "stink", "costume", "trick" },
    arrive = { "Hallow's End came, the Forsaken's festival; candy buckets appeared at every inn near %zone%",
      "Pumpkins grinned from the inns as Hallow's End began; you were in %zone%",
    "Hallow's End began: masks, candy and a headless rumour on the wind near %zone%" },
    quest = { "Hallow's End mischief in %zone%: %quest%", "Did a Hallow's End deed in %zone% (%quest%). Spooky",
    "Raided a candy bucket and did a good deed for Hallow's End in %zone% (%quest%)" },
    level = { "Reached level %n% in %zone% in the Hallow's End dark, pumpkins watching",
    "Level %n% in %zone% on a dark Hallow's End night",
    "Level %n% in %zone%, and the pumpkins seemed to grin a little wider" } },
  dead = { name = "Day of the Dead", the = "the Day of the Dead", icon = "INV_Misc_Bone_HumanSkull_01", match = { "day of the dead" },
    words = { "dead", "catrina", "marigold" },
    arrive = { "The Day of the Dead came, and marigolds were left for the departed near %zone%",
    "Skeleton dancers and candles for the lost: the Day of the Dead reached %zone%",
    "Candles and marigolds lined the graveyards near %zone%: the Day of the Dead had come" },
    quest = { "Remembered the departed on the Day of the Dead (%quest%, %zone%)",
    "Danced for the departed on the Day of the Dead (%quest%, %zone%)",
    "Kept the Day of the Dead with an offering in %zone% (%quest%)" },
    level = { "Reached level %n% in %zone% on the Day of the Dead",
    "Level %n% in %zone%, with the departed watching kindly",
    "Level %n% in %zone%, on the one day the departed come to visit" } },
  pilgrim = { name = "Pilgrim's Bounty", the = "Pilgrim's Bounty", icon = "INV_Misc_Food_15", match = { "pilgrim's bounty", "pilgrims bounty" },
    words = { "pilgrim", "turkey", "bounty", "feast", "cranberr", "pie", "stuffing" },
    arrive = { "Pilgrim's Bounty set its tables, and the smell of pie drifted all the way to %zone%",
    "The bounty tables went up for Pilgrim's Bounty, and %zone% smelled of roast turkey",
    "Long tables and longer queues: Pilgrim's Bounty reached %zone%" },
    quest = { "Helped with the Pilgrim's Bounty feast in %zone% (%quest%)", "Pilgrim's Bounty in %zone%: %quest%. Seconds, please",
    "Carried food for the Pilgrim's Bounty tables in %zone% (%quest%)" },
    level = { "Reached level %n% in %zone% after a Pilgrim's Bounty feast",
    "Level %n% in %zone%, too full of pie to celebrate properly",
    "Level %n% in %zone%, and the bounty table set an extra plate for you" } },
  winter = { name = "Feast of Winter Veil", the = "the Feast of Winter Veil", icon = "INV_Holiday_Christmas_Present_01",
    match = { "winter veil" },
    words = { "winter veil", "greatfather", "metzen", "smokywood", "snow", "treats", "gift", "presents" },
    arrive = { "The Feast of Winter Veil began: Greatfather Winter's tree went up in Ironforge and Orgrimmar, and you were in %zone%",
      "Winter Veil came to Azeroth, with snowmen and gifts; you were out in %zone%",
    "Garlands on the doors and gifts under the tree: Winter Veil reached %zone%" },
    quest = { "Spread Winter Veil cheer in %zone% (%quest%)", "A Winter Veil good deed in %zone%: %quest%",
      "Winter Veil in %zone%: %quest%, and a mug of something warm after" },
    level = { "Reached level %n% in %zone% with Winter Veil bells ringing in the capitals", "A Winter Veil gift to yourself: level %n%, in %zone%",
    "Level %n% in %zone%, a gift you didn't have to wait for" } },
  newyear = { name = "New Year", the = "the New Year", icon = "INV_Misc_Bomb_04", match = { "new year" },
    words = { "new year", "firework" },
    arrive = { "The old year ended with fireworks over the capitals; you saw it in from %zone%",
    "A new year began in Azeroth, and you greeted it in %zone%",
    "Fireworks lit the sky over the capitals; from %zone% you saw the old year out" },
    quest = { "Welcomed the New Year in %zone% (%quest%)",
    "A New Year's deed in %zone%: %quest%",
    "Started the year as you mean to go on, in %zone%: %quest%" },
    level = { "Reached level %n% in %zone% as the New Year began",
    "A new year, a new level: %n%, in %zone%",
    "The first level of the new year: %n%, in %zone%" } },
  darkmoon = { name = "Darkmoon Faire", the = "the Darkmoon Faire", icon = "INV_Misc_Ticket_Darkmoon_01", match = { "darkmoon" },
    words = { "darkmoon", "faire", "carnie", "tonk", "deck" },
    arrive = { "The Darkmoon Faire's wagons rolled in; word of it reached you in %zone%",
      "Silas Darkmoon's Faire came to town, and you heard the music from %zone%",
    "Music, lights and the smell of fried food: the Darkmoon Faire set up while you were in %zone%" },
    visit = { "Wandered among the tents of the Darkmoon Faire", "Spent an hour at the Darkmoon Faire, mostly losing tickets",
      "Rode the steam tonks and ate something on a stick at the Darkmoon Faire", "Had your fortune read at the Darkmoon Faire. It was vague" },
    quest = { "Earned Darkmoon tickets (%quest%)", "Did a turn for the Darkmoon Faire: %quest%",
    "Traded favours for tickets at the Darkmoon Faire: %quest%" },
    level = { "Reached level %n% with the Darkmoon Faire's music in your ears",
    "Level %n%, with a Darkmoon Faire ticket stub still in your pocket",
    "Level %n%, celebrated with a candied apple from the Darkmoon Faire" } },
  fishing = { name = "Fishing Extravaganza", the = "the Stranglethorn Fishing Extravaganza", icon = "INV_Fishingpole_02",
    match = { "fishing extravaganza", "fishing tournament" }, words = { "tasty fish", "extravaganza", "riggle" },
    arrive = { "The Stranglethorn Fishing Extravaganza began; every angler in Azeroth went south. You were in %zone%",
    "Every rod in Azeroth pointed south: the fishing contest began, and you were in %zone%",
    "The great fishing contest began, and you were in %zone% with an itchy casting arm" },
    quest = { "Fished for glory at the Extravaganza (%quest%)",
    "Cast for the prize in the fishing contest (%quest%)",
    "Brought a fine catch to the judges of the fishing contest (%quest%)" },
    level = { "Reached level %n% in %zone% during the fishing contest",
    "Level %n% in %zone%, smelling faintly of fish",
    "Level %n% in %zone% while every angler in the world was out on the water" } },
}
Hd.ORDER = { "lunar", "love", "noble", "children", "midsummer", "fishing", "harvest", "brewfest", "hallow", "dead", "pilgrim",
  "darkmoon", "winter", "newyear" }
-- Fixed-date events, used only until the game's calendar answers: { from month, day, to month, day }.
Hd.DATES = {
  love = { 2, 7, 2, 20 }, midsummer = { 6, 21, 7, 4 }, brewfest = { 9, 20, 10, 6 }, hallow = { 10, 18, 10, 31 },
  dead = { 11, 1, 11, 2 }, winter = { 12, 15, 1, 2 }, newyear = { 12, 31, 1, 1 },
}

-- month, day, year (local), or nil
function Hd.today()
  if J.mirth and J.mirth.today then
    local mo, d = J.mirth.today()
    if tonumber(mo) and tonumber(d) then
      local ok, t = false, nil
      if type(date) == "function" then ok, t = pcall(date, "*t") end
      return tonumber(mo), tonumber(d), ok and type(t) == "table" and tonumber(t.year) or nil
    end
  end
  if type(date) ~= "function" then return nil end
  local ok, t = pcall(date, "*t")
  if not ok or type(t) ~= "table" then return nil end
  return tonumber(t.month), tonumber(t.day), tonumber(t.year)
end
local function inRange(mo, d, r)
  local a, b, x = r[1] * 100 + r[2], r[3] * 100 + r[4], mo * 100 + d
  if a <= b then return x >= a and x <= b end
  return x >= a or x <= b -- across the turn of the year
end
-- The year an occurrence belongs to: Winter Veil and the New Year that spill into January count with December.
local function season(key, mo, y)
  if y and mo == 1 and (key == "winter" or key == "newyear") then return y - 1 end
  return y
end

-- The game's calendar: the holidays of today, or nil before it answers.
Hd.calendarSeen = false
function Hd.calendar()
  if not (C_Calendar and C_Calendar.GetNumDayEvents and C_Calendar.GetDayEvent) then return nil end
  local t = C_DateAndTime and C_DateAndTime.GetCurrentCalendarTime and try(C_DateAndTime.GetCurrentCalendarTime)
  if type(t) ~= "table" or not tonumber(t.monthDay) then return nil end
  local off = 0
  local info = C_Calendar.GetMonthInfo and try(C_Calendar.GetMonthInfo, 0)
  if type(info) == "table" and tonumber(info.month) and tonumber(info.year) and tonumber(t.month) and tonumber(t.year) then
    off = (t.year - info.year) * 12 + (t.month - info.month)
  end
  local n = tonumber((try(C_Calendar.GetNumDayEvents, off, t.monthDay))) or 0
  local out = {}
  for i = 1, n do
    local e = try(C_Calendar.GetDayEvent, off, t.monthDay, i)
    if type(e) == "table" and type(e.title) == "string" and (e.calendarType == "HOLIDAY" or e.calendarType == nil) then
      out[#out + 1] = e.title
    end
  end
  if #out > 0 and ns.english then Hd.calendarSeen = true end -- other languages go by the dates: their titles aren't read
  return out
end

function Hd.keyFor(title)
  title = plain(title):lower()
  for _, key in ipairs(Hd.ORDER) do
    for _, m in ipairs(Hd.EVENTS[key].match) do
      if title:find(m, 1, true) then return key end
    end
  end
end

-- The events on today: { key = true }. Cached for Hd.TICK seconds.
local cache, cacheAt, cacheDay
function Hd.active(fresh)
  local mo, d = Hd.today()
  local stamp = (mo or 0) * 100 + (d or 0)
  if cache and not fresh and cacheDay == stamp and GetTime() - (cacheAt or 0) < Hd.TICK then return cache end
  local out = {}
  local titles = Hd.calendar()
  if titles then for _, t in ipairs(titles) do local k = Hd.keyFor(t); if k then out[k] = true end end end
  if not Hd.calendarSeen then
    if mo and d then
      for key, r in pairs(Hd.DATES) do if inRange(mo, d, r) then out[key] = true end end
    end
  end
  cache, cacheAt, cacheDay = out, GetTime(), stamp
  return out
end
-- One event on today (the first in the year's order), for the funny lines and the level lines.
function Hd.activeKey()
  local a = Hd.active()
  for _, key in ipairs(Hd.ORDER) do if a[key] then return key end end
end

----------------------------------------------------------------------------
-- Moments
----------------------------------------------------------------------------
function Hd.arrive(key)
  local ev = Hd.EVENTS[key]
  if not ev then return end
  local mo, d, y = Hd.today()
  local occ
  if key == "darkmoon" then occ = tostring(y or 0) .. "-" .. tostring(mo or 0)
  else occ = tostring(season(key, mo, y) or 0) end
  local r = rec(key)
  if r.seen[occ] then return end
  r.seen[occ] = now()
  J.add("holiday", pick(ev.arrive, key .. occ, { zone = zone() }), ev.name, { who = ev.name })
end

function Hd.visitFaire()
  local mo, _, y = Hd.today()
  local occ = tostring(y or 0) .. "-" .. tostring(mo or 0)
  local r = rec("darkmoon")
  if type(r.visited) ~= "table" then r.visited = {} end
  if r.visited[occ] then return end
  r.visited[occ] = now()
  r.visits = n0(r.visits) + 1
  local ev = Hd.EVENTS.darkmoon
  J.add("holiday", pick(ev.visit, occ .. r.visits, { zone = zone() }), r.visits > 1 and ("Visit " .. r.visits .. " to the Faire") or "The Darkmoon Faire",
    { who = ev.name })
end

function Hd.tick()
  for key in pairs(Hd.active(true)) do Hd.arrive(key) end
  local sub = try(ns.subZoneText)
  if type(sub) == "string" and sub:lower():find("darkmoon", 1, true) and not J.inInstance() then Hd.visitFaire() end
end

-- A quest of the event: its title has the event's words.
function Hd.questKey(title)
  title = plain(title):lower()
  if title == "" then return nil end
  for key in pairs(Hd.active()) do
    for _, w in ipairs(Hd.EVENTS[key].words) do
      if title:find(w, 1, true) then return key end
    end
  end
end

do
  local add = J.add
  J.add = function(kind, text, detail, extra)
    local key
    if kind == "quest" and type(detail) == "string" then
      local title = detail:match("^Quest: (.+)$")
      local ok, k = pcall(Hd.questKey, title)
      if ok and k then
        key = k
        local ev = Hd.EVENTS[k]
        text = pick(ev.quest, (title or "") .. k, { quest = plain(title), zone = zone() })
      end
    end
    local e = add(kind, text, detail, extra)
    if key and type(e) == "table" then
      e.hol = key
      local r = rec(key)
      r.quests = n0(r.quests) + 1
    end
    return e
  end
end

if J.retell then
  local retell = J.retell
  J.retell = function(kind, text, extra)
    local told = retell(kind, text, extra)
    if kind ~= "level" then return told end
    local key = Hd.activeKey()
    local n = extra and tonumber(extra.l) or J.level()
    if not key or not n or n % 10 == 0 then return told end
    if hash(key .. n) % Hd.LEVEL_CHANCE ~= 0 then return told end
    local r = rec(key)
    r.levels = n0(r.levels) + 1
    return pick(Hd.EVENTS[key].level, key .. n, { n = tostring(n), zone = zone() })
  end
end

----------------------------------------------------------------------------
-- The funny moments, chapters, today and trophies
----------------------------------------------------------------------------
local Mi = J.mirth
if Mi and Mi.LINES then
  local MORE = {
    lunar = { "Lit a lantern in %zone% for the Lunar Festival and immediately set your sleeve on fire",
      "Asked an elder in %zone% for wisdom. They told you to eat more vegetables",
    "Bowed to an elder in %zone% and nearly fell over" },
    love = { "Got sprayed with cologne by a stranger in %zone%. You smell like a gnome's idea of romance",
      "Found a love letter in %zone%. It was addressed to a murloc",
    "A stranger in %zone% handed you a box of chocolates and ran" },
    noble = { "Found a Noblegarden egg in %zone%. It was a rock painted yellow", "Got turned into a rabbit in %zone%. It was a long hour",
    "Hid a Noblegarden egg in %zone% and then forgot where" },
    children = { "An orphan asked you in %zone% why you have so many bags. You had no good answer",
      "Carried an orphan on your shoulders across %zone%. They kicked the whole way",
    "Your Children's Week orphan in %zone% asked to hold your sword. Absolutely not" },
    midsummer = { "Jumped over a Midsummer bonfire in %zone%. Mostly over it", "Singed your eyebrows at a bonfire in %zone%. Festive",
    "Danced around a Midsummer bonfire in %zone% until you were dizzy" },
    brewfest = { "Rode a Brewfest ram in %zone%. Or it rode you. Unclear", "Drank one Brewfest sample too many and saluted a tree in %zone%",
    "Lost a Brewfest drinking contest in %zone% to a gnome half your size" },
    harvest = { "Ate so much at the Harvest Festival in %zone% that your armour needed new holes",
    "Fell asleep at the Harvest Festival table in %zone% with a drumstick in hand",
    "Raised a cup at the Harvest Festival in %zone% to absent friends" },
    dead = { "Danced with a skeleton in %zone% for the Day of the Dead. It led",
    "Lit a candle in %zone% for the Day of the Dead and burned your thumb",
    "Wore a skull mask through %zone% and scared yourself in a puddle" },
    pilgrim = { "Ate a whole Pilgrim's Bounty pie in %zone% and had to sit down", "Fought a turkey in %zone%. The turkey won on points",
    "Passed the stuffing in %zone% and nobody passed it back" },
    darkmoon = { "Lost every ticket at the Darkmoon Faire's ring toss. The ring toss is rigged", "Tried to pet the Faire's bear. The bear declined",
    "Won a prize at the Darkmoon Faire. It was a smaller prize than the tickets cost" },
    newyear = { "Set off a firework in %zone% facing the wrong way",
    "Made a New Year's resolution in %zone%: fewer deaths. It lasted an hour",
    "Counted down to the new year in %zone% and got the numbers wrong" },
    fishing = { "Caught a boot during the fishing contest. It was the best catch of your day",
    "Waited all day in the fishing contest for a bite. A crab bit you instead",
    "Told everyone in %zone% about the fish that got away. It grows every time" },
  }
  for k, v in pairs(MORE) do
    Mi.LINES[k] = Mi.LINES[k] or {}
    for _, line in ipairs(v) do table.insert(Mi.LINES[k], line) end
  end
  if Mi.holiday then
    local holiday = Mi.holiday
    Mi.holiday = function()
      local ok, k = pcall(Hd.activeKey)
      if ok and k and Mi.LINES[k] then return k end
      return holiday()
    end
  end
end

local Vo = J.voice
if Vo and Vo.M and Vo.noticers then
  local NEW = {
    hdChapter = {
      chronicle = { "These were the days of %h%, and %name% kept them.", "The chapter fell in the days of %h%." },
      fireside = { "It was %h% all through this one, and you joined in.", "%H% was on, and you found time for it between the fighting." },
      bard = { "Sing of %h%, when the world put down its swords a while.", "In the days of %h% this verse was sung." } },
    hdFaire = {
      chronicle = { "The Darkmoon Faire was visited, and tickets spent.", "%name% walked the Darkmoon Faire." },
      fireside = { "You went to the Darkmoon Faire. You lost all your tickets. Worth it.", "There was a trip to the Faire, of course." },
      bard = { "Under the Faire's bright tents the hero laughed a while." } },
  }
  for slot, voices in pairs(NEW) do
    Vo.M[slot] = Vo.M[slot] or {}
    for voice, list in pairs(voices) do
      local to = Vo.M[slot][voice] or {}
      Vo.M[slot][voice] = to
      for _, line in ipairs(list) do to[#to + 1] = line end
    end
  end
  Vo.noticers[#Vo.noticers + 1] = function(c)
    local key, faire, quests = nil, false, 0
    for _, e in ipairs(c.events) do
      if type(e.hol) == "string" then key = key or e.hol; quests = quests + 1 end
      if e.k == "holiday" and type(e.who) == "string" then
        local k = Hd.keyFor(e.who)
        if k == "darkmoon" and e.d ~= "Darkmoon Faire" then faire = true
        elseif k then key = key or k end
      end
    end
    if key and Hd.EVENTS[key] then
      local h = Hd.EVENTS[key].the
      c.add(quests > 0 and 5 or 3, 2, "hdChapter", { h = h, H = (h:gsub("^%l", string.upper)) })
    end
    if faire then c.add(4, 6, "hdFaire", {}) end
  end
end

local function todayWrap()
  if not (J.tales and J.tales.todayLines) or Hd.wrappedToday then return end
  Hd.wrappedToday = true
  local today = J.tales.todayLines
  J.tales.todayLines = function(since)
    local out = today(since)
    local key = Hd.activeKey()
    if key then
      local n = 0
      for _, e in ipairs(J.data().events) do if n0(e.t) >= n0(since) and e.hol == key then n = n + 1 end end
      local h = Hd.EVENTS[key].the:gsub("^%l", string.upper)
      out[#out + 1] = h .. " is on across Azeroth" .. (n == 1 and ", and you did one of its quests." or n > 1 and (", and you did " .. n .. " of its quests.") or ".")
    end
    return out
  end
end

local function festivalsCard(V, y)
  local U, C, W = V.U, V.C, V.W
  local j = journal()
  local rows = {}
  for _, key in ipairs(Hd.ORDER) do
    local r = j.holidays[key]
    if type(r) == "table" then
      local years = 0
      for _ in pairs(type(r.seen) == "table" and r.seen or {}) do years = years + 1 end
      if years > 0 or n0(r.quests) > 0 or n0(r.visits) > 0 then rows[#rows + 1] = { key = key, r = r, years = years } end
    end
  end
  y = y + U.sectionTitle("FEASTS AND FESTIVALS", y, #rows > 0 and (#rows == 1 and "1 holiday" or (#rows .. " holidays")) or nil)
  local on = Hd.activeKey()
  if on then
    y = y + U.T(Hd.EVENTS[on].the:gsub("^%l", string.upper) .. " is on right now.", 10, y, W - 20, "small", C.gold) + 6
  end
  if #rows == 0 then
    return y + U.T("Winter Veil, Hallow's End, the Darkmoon Faire and every other holiday you take part in are kept here.", 10, y,
      W - 20, "small", C.inkSoft) + 8
  end
  for _, row in ipairs(rows) do
    local ev, r = Hd.EVENTS[row.key], row.r
    local bits = {}
    if row.key == "darkmoon" then
      if n0(r.visits) > 0 then bits[#bits + 1] = n0(r.visits) == 1 and "1 visit" or (n0(r.visits) .. " visits") end
    elseif row.years > 1 then bits[#bits + 1] = row.years .. " years" end
    if n0(r.quests) > 0 then bits[#bits + 1] = n0(r.quests) == 1 and "1 quest" or (n0(r.quests) .. " quests") end
    U.icon(ev.icon, 10, y, 20, ev.name, nil)
    U.T(ev.name, 38, y + 3, W - 150, "small", row.key == on and C.gold or C.ink)
    U.T(#bits > 0 and table.concat(bits, ", ") or "celebrated", W - 120, y + 3, 110, "small", C.inkSoft, "RIGHT")
    y = y + 24
  end
  return y + 6
end
J.moreTrophies = J.moreTrophies or {}
J.moreTrophies[#J.moreTrophies + 1] = festivalsCard

do
  local F = J.FILTER_KINDS
  if type(F) == "table" and F[4] then F[4].holiday = true end
  for _, lay in ipairs(type(J.LAYERS) == "table" and J.LAYERS or {}) do
    if lay.key == "fortunes" and lay.kinds then lay.kinds.holiday = true end
  end
  local Lr = J.lore
  if Lr and type(Lr.CARD_KINDS) == "table" then Lr.CARD_KINDS.holiday = "A holiday" end
end

----------------------------------------------------------------------------
-- Start
----------------------------------------------------------------------------
local started
function ns.startJourneyHolidays()
  if started then return end
  started = true
  journal()
  todayWrap()
  if C_Calendar and C_Calendar.OpenCalendar then pcall(C_Calendar.OpenCalendar) end
  local function run()
    local ok, err = pcall(Hd.tick)
    if not ok and not Hd.errored then Hd.errored = true; ns.sayAs("journey", "journey holidays error: " .. plain(err)) end
  end
  ns.after(20, run)
  ns.every(Hd.TICK, run)
end

function ns.journeyHolidaysDebugLines()
  local on = {}
  for key in pairs(Hd.active()) do on[#on + 1] = Hd.EVENTS[key].name end
  table.sort(on)
  return { "journey holidays: " .. (#on > 0 and table.concat(on, ", ") or "none on today")
    .. (Hd.calendarSeen and " (from the calendar)" or " (from the date)") }
end
