-- JourneyWeather.lua: the sky over the story (J.weather, Wx; after JourneyHolidays.lua).
-- The game tells add-ons nothing about its weather, so the journal pictures the sky from what it can know: the
-- land's climate (JourneyStory's St.CLIMATE), the season (the computer's date) and the hour. One sky per land per
-- quarter of a day (a hash), so a day reads the same wherever it is told.
--   e.sky = the sky's key, stamped on outdoor moments of the Wx.STAMP kinds
--   A quest moment gets the sky as its tail ("..., in the falling snow") one time in Wx.QUEST_CHANCE, a level-up
--   one time in Wx.LEVEL_CHANCE (lines without other punctuation only).
--   Chapters also get the road: miles walked at that level from the trail (roadLong / roadShort / roadRecord).
--   Chapters (wxChapter: the chapter's commonest sky, wxWet / wxNight when one kind of sky ran through it),
--   Today's entry and Trophies (UNDER EVERY SKY) tell it. ASCII, our own wording, all pcall'd.
local _, ns = ...
local Q = ns.quests
local J = ns.journey
if not J then return end

local Wx = {}
J.weather = Wx

Wx.QUEST_CHANCE = 5   -- one quest moment in this many carries its sky
Wx.LEVEL_CHANCE = 3   -- and one level-up in this many
Wx.STAMP = { quest = true, level = true, camp = true, death = true, boss = true, discover = true, mirth = true,
  rare = true, close = true, mine = true, herb = true, skin = true, fish = true, mount = true, flight = true }

local function plain(s) return Q.plain(tostring(s or "")) end
local function n0(v) return tonumber(v) or 0 end
local function hash(s)
  local h = 0
  s = tostring(s or "")
  for i = 1, #s do h = (h * 31 + s:byte(i)) % 2147483647 end
  return h
end

----------------------------------------------------------------------------
-- The skies: clause (past tense, for chapters and today), tail (after a quest line), label (Trophies)
----------------------------------------------------------------------------
Wx.SKIES = {
  snow = { "snow came down soft and steady", "in the falling snow", "Snow" },
  blizzard = { "a blizzard howled down off the peaks", "through a howling blizzard", "Blizzard" },
  frost = { "a hard frost silvered every branch", "in the biting frost", "Hard frost" },
  coldclear = { "the sky was hard, blue and bitterly cold", "under a cold, clear sky", "Cold and clear" },
  thaw = { "the snow was melting into slush and running water", "through the slush of the thaw", "Thaw" },
  rain = { "rain came down in grey sheets", "in the pouring rain", "Rain" },
  drizzle = { "a thin drizzle never quite stopped", "in a thin, endless drizzle", "Drizzle" },
  mist = { "mist lay low between the trees", "through the morning mist", "Mist" },
  fog = { "fog rolled in thick enough to lose a horse in", "in a fog you could cut with a knife", "Fog" },
  sun = { "the sun shone warm and golden", "under a warm sun", "Sunshine" },
  dappled = { "sunlight came down green through the leaves", "in the green light under the leaves", "Green shade" },
  leaves = { "red and gold leaves drifted down on the wind", "with leaves falling all around", "Falling leaves" },
  thunder = { "thunder grumbled and lightning split the sky", "with thunder rolling overhead", "Thunderstorm" },
  wind = { "a strong wind bent the grass flat", "with the wind tugging at your cloak", "High wind" },
  heat = { "the heat beat down like a smith's hammer", "in the blazing heat", "Blazing heat" },
  sandstorm = { "a sandstorm turned the sky the colour of rust", "through a stinging sandstorm", "Sandstorm" },
  dust = { "a dry wind kicked up dust devils", "with dust in your teeth", "Dust" },
  downpour = { "a warm downpour drummed on the leaves", "in a warm, drumming downpour", "Downpour" },
  steam = { "the air hung hot, thick and dripping", "in air thick enough to drink", "Steaming heat" },
  ash = { "ash drifted down from a red sky", "under the falling ash", "Ash" },
  smoke = { "smoke hung low and the air tasted of cinders", "through the smoke and cinders", "Smoke" },
  sickfog = { "a sickly green fog clung to the ground", "through a sickly green fog", "Plague fog" },
  greyrain = { "a cold grey rain fell without end", "in the cold grey rain", "Cold rain" },
  spray = { "the sea wind carried salt spray far inland", "with salt spray on the wind", "Sea spray" },
  squall = { "a squall blew in off the sea", "as a squall blew in off the sea", "Squall" },
  stars = { "the stars came out, bright and beyond counting", "under a sky full of stars", "Starlight" },
  moon = { "the moon rode high and silver", "by the light of the moon", "Moonlight" },
  moonless = { "the night was black and moonless", "in the black of a moonless night", "Moonless night" },
  cobbles = { "rain shone on the cobbles and the gutters ran", "with rain on the cobbles", "Rain on the streets" },
  chimney = { "chimney smoke hung over the rooftops", "under the chimney smoke", "Chimney smoke" },
}
Wx.WET = { rain = true, drizzle = true, downpour = true, greyrain = true, thunder = true, squall = true, cobbles = true }
Wx.NIGHT = { stars = true, moon = true, moonless = true }

-- climate -> season -> skies (winter, spring, summer, autumn); one list = every season
local ALL = function(list) return { list, list, list, list } end
Wx.CLIMATES = {
  Snow = { { "snow", "blizzard", "frost", "coldclear", "snow" }, { "thaw", "coldclear", "snow", "mist" },
    { "coldclear", "wind", "snow", "sun" }, { "frost", "snow", "coldclear", "wind" } },
  Forest = { { "frost", "mist", "rain", "coldclear" }, { "rain", "mist", "dappled", "sun" },
    { "sun", "dappled", "thunder", "dappled" }, { "leaves", "mist", "rain", "leaves" } },
  Dark = { { "fog", "frost", "greyrain", "drizzle" }, { "fog", "drizzle", "mist", "greyrain" },
    { "fog", "drizzle", "thunder", "mist" }, { "fog", "leaves", "greyrain", "drizzle" } },
  Plains = { { "wind", "frost", "greyrain", "coldclear" }, { "rain", "sun", "wind", "drizzle" },
    { "sun", "thunder", "dust", "sun" }, { "wind", "leaves", "rain", "sun" } },
  Desert = { { "dust", "wind", "sun", "coldclear" }, { "heat", "dust", "sandstorm", "sun" },
    { "heat", "heat", "sandstorm", "dust" }, { "dust", "heat", "wind", "sandstorm" } },
  Swamp = ALL({ "fog", "rain", "drizzle", "steam", "mist" }),
  Jungle = ALL({ "downpour", "steam", "heat", "thunder", "dappled" }),
  Fire = ALL({ "ash", "smoke", "heat", "ash" }),
  Blight = ALL({ "sickfog", "greyrain", "fog", "sickfog" }),
  Hills = { { "snow", "wind", "frost", "coldclear" }, { "mist", "rain", "wind", "sun" },
    { "sun", "wind", "thunder", "sun" }, { "mist", "wind", "leaves", "rain" } },
  Coast = { { "squall", "greyrain", "wind", "spray" }, { "spray", "sun", "rain", "wind" },
    { "sun", "spray", "squall", "sun" }, { "squall", "spray", "wind", "rain" } },
  City = { { "chimney", "cobbles", "frost", "chimney" }, { "cobbles", "sun", "drizzle", "chimney" },
    { "sun", "cobbles", "thunder", "sun" }, { "cobbles", "chimney", "leaves", "drizzle" } },
}
Wx.NO_NIGHT = { Fire = true, Blight = true, City = true }

-- The climate of a land (JourneyStory's table), Plains when it isn't listed.
function Wx.climate(land)
  local St = J.story
  local c = St and type(St.CLIMATE) == "table" and St.CLIMATE[land]
  return Wx.CLIMATES[c] and c or "Plains"
end

local function clock(t)
  if type(date) ~= "function" then return nil end
  local ok, d = pcall(date, "*t", t)
  if ok and type(d) == "table" then return tonumber(d.month), tonumber(d.hour), tonumber(d.yday) or tonumber(d.day) end
end
-- Season index: 1 winter (Dec-Feb), 2 spring, 3 summer, 4 autumn.
function Wx.season(month)
  month = n0(month)
  if month == 12 or month <= 2 then return 1 elseif month <= 5 then return 2 elseif month <= 8 then return 3 end
  return 4
end
Wx.SEASON_NAMES = { "winter", "spring", "summer", "autumn" }

-- The sky over a land at time t (a key of Wx.SKIES), nil without a land.
function Wx.sky(land, t)
  land = plain(land)
  if land == "" then return nil end
  t = tonumber(t) or J.now()
  local month, hour, day = clock(t)
  if Wx.today and not month then month = Wx.today() end
  local clim = Wx.climate(land)
  local list = Wx.CLIMATES[clim][Wx.season(month)]
  local quarter = math.floor(n0(hour) / 6)
  local seed = hash(land .. ":" .. n0(day) .. ":" .. quarter)
  local night = hour and (hour >= 22 or hour < 5)
  if night and not Wx.NO_NIGHT[clim] and seed % 2 == 0 then
    local nights = clim == "Dark" and { "moonless", "moon" } or { "stars", "moon", "stars" }
    return nights[math.floor(seed / 2) % #nights + 1]
  end
  return list[seed % #list + 1]
end
function Wx.today()
  if J.mirth and J.mirth.today then
    local ok, mo = pcall(J.mirth.today)
    if ok then return tonumber(mo) end
  end
end

-- The sky where you stand now (nil indoors or nowhere).
function Wx.here()
  if J.inInstance() then return nil end
  local _, land = J.here()
  if not land then return nil end
  return Wx.sky(land), plain(land)
end
function Wx.clause(key) return Wx.SKIES[key] and Wx.SKIES[key][1] end
function Wx.tail(key) return Wx.SKIES[key] and Wx.SKIES[key][2] end
function Wx.label(key) return Wx.SKIES[key] and Wx.SKIES[key][3] end

----------------------------------------------------------------------------
-- Moments: stamp the sky, and tell it on some quests
----------------------------------------------------------------------------
do
  local add = J.add
  J.add = function(kind, text, detail, extra)
    local e = add(kind, text, detail, extra)
    if type(e) ~= "table" or not Wx.STAMP[kind] then return e end
    local ok, key = pcall(Wx.here)
    if not ok or not key then return e end
    e.sky = key
    local chance = kind == "quest" and Wx.QUEST_CHANCE or kind == "level" and Wx.LEVEL_CHANCE or nil
    if chance and not e.hol and type(e.s) == "string" and #e.s < 110 and not e.s:find("[%.%?!:;,]")
      and hash(e.s .. n0(e.t)) % chance == 0 then
      e.s = e.s .. ", " .. Wx.tail(key)
    end
    return e
  end
end

----------------------------------------------------------------------------
-- Chapters
----------------------------------------------------------------------------
local Vo = J.voice
if Vo and Vo.M and Vo.noticers then
  local NEW = {
    wxChapter = {
      chronicle = { "In %z% %sky%, and the record went on regardless.", "The weather of %z% is noted: %sky%.",
        "Of the weather in %z%, it is written that %sky%.", "As for %z%, %sky%." },
      fireside = { "And the weather in %z%? %Sky%. Typical.", "You'll remember %z% for this: %sky%.",
        "In %z% %sky%, and you got on with it anyway.", "Weather report from %z%: %sky%. Bring a cloak." },
      bard = { "Over %z% %sky%, and the verse went on beneath it.", "In %z% %sky%, and still the hero walked.",
        "Sing of %z%, where %sky%.", "The sky of %z% kept its own song: %sky%." } },
    wxHere = {
      chronicle = { "Of the weather there, it is written that %sky%.", "As for the weather, %sky%.",
        "The weather is noted: %sky%." },
      fireside = { "And the weather? %Sky%. Typical.", "Weather-wise, %sky%, and you got on with it anyway.",
        "Oh, and %sky%. Bring a cloak next time." },
      bard = { "Overhead %sky%, and the verse went on beneath it.", "And all the while %sky%.",
        "The sky kept its own song: %sky%." } },
    wxWet = {
      chronicle = { "Rain followed %name% through most of this chapter.", "It was a wet chapter; the ink ran in places." },
      fireside = { "It rained. It rained a lot. Your boots never dried out this level.", "A soggy level, this one. Everything smelled of wet wool." },
      bard = { "Rain on the road, rain on the shield, rain on every line of this verse.", "A rain-soaked verse, sung through dripping hair." } },
    wxNight = {
      chronicle = { "Much of this chapter was written under the night sky.", "The stars watched over most of this chapter." },
      fireside = { "A lot of this level happened under the stars. Night owl.", "The moon saw more of this level than the sun did." },
      bard = { "By starlight and by moonlight this verse was sung.", "The night sky leaned close to hear this verse." } },
    wxSeason = {
      chronicle = { "The chapter falls in the %season%.", "It was %season% while this chapter was written." },
      fireside = { "%Season% in Azeroth, this one.", "It was %season%, and you could feel it in the air." },
      bard = { "A %season% verse, coloured by its season.", "In the %season% of the year this verse was sung." } },
  }
  for slot, voices in pairs(NEW) do
    Vo.M[slot] = Vo.M[slot] or {}
    for voice, list in pairs(voices) do
      local to = Vo.M[slot][voice] or {}
      Vo.M[slot][voice] = to
      for _, line in ipairs(list) do to[#to + 1] = line end
    end
  end
  local function cap(s) return (tostring(s or ""):gsub("^%l", string.upper)) end
  Vo.noticers[#Vo.noticers + 1] = function(c)
    local count, land, total, wet, night = {}, {}, 0, 0, 0
    for _, e in ipairs(c.events) do
      if type(e.sky) == "string" and Wx.SKIES[e.sky] then
        count[e.sky] = (count[e.sky] or 0) + 1
        total = total + 1
        if Wx.WET[e.sky] then wet = wet + 1 end
        if Wx.NIGHT[e.sky] then night = night + 1 end
        if not land[e.sky] and e.m then
          local _, name = J.zoneOf(e.m)
          if name then land[e.sky] = plain(name) end
        end
      end
    end
    if total == 0 then return end
    if total >= 4 and wet * 2 > total then
      c.add(3, 1.7, "wxWet", {})
    elseif total >= 4 and night * 2 > total then
      c.add(3, 1.7, "wxNight", {})
    else
      local best, n = nil, 0
      for key, k in pairs(count) do if k > n or (k == n and best and key < best) then best, n = key, k end end
      if best and land[best] then
        local sky = Wx.clause(best)
        local here = c.main and plain(c.main) == land[best]
        c.add(2.5, 1.7, here and "wxHere" or "wxChapter", { sky = sky, Sky = cap(sky), z = land[best] })
      end
    end
    local first = c.events[1]
    local month = first and clock(first.t)
    if month and hash("season" .. n0(first.t)) % 3 == 0 then
      local s = Wx.SEASON_NAMES[Wx.season(month)]
      c.add(1.5, 1.8, "wxSeason", { season = s, Season = cap(s) })
    end
  end
end

----------------------------------------------------------------------------
-- The road: miles walked in a chapter, from the trail (no flights, no jumps)
----------------------------------------------------------------------------
local roadCache = {}
function Wx.chapterYards(level)
  level = tonumber(level)
  if not level then return 0 end
  local key = level .. ":" .. tostring(J.trailVersion or 0)
  if roadCache[key] then return roadCache[key] end
  local total, j = 0, J.data()
  local maxStep = tonumber(J.FLY_STEP_YD) or 58
  for map, runs in pairs(type(j.trail) == "table" and j.trail or {}) do
    local world = ns.questWorld and ns.questWorld[map]
    if world and type(runs) == "table" then
      for _, r in ipairs(runs) do
        if type(r) == "table" and r.l == level and type(r.p) == "string" and J.unpack then
          local pts = J.unpack(r.p)
          for i = 2, #pts do
            local a, b = pts[i - 1], pts[i]
            local yd = J.yards(world, (b[1] or b.x or 0) - (a[1] or a.x or 0), (b[2] or b.y or 0) - (a[2] or a.y or 0))
            if yd and yd <= maxStep then total = total + yd end
          end
        end
      end
    end
  end
  roadCache[key] = total
  return total
end

if Vo and Vo.M and Vo.noticers then
  local ROAD = {
    roadLong = {
      chronicle = { "By the trail's measure, %name% walked some %mi% miles in this chapter.", "The road of this chapter ran to about %mi% miles on foot." },
      fireside = { "About %mi% miles on foot this level. Your boots have opinions.", "You walked roughly %mi% miles for this one. No wonder you were hungry." },
      bard = { "Some %mi% miles of road went under your boots in this verse.", "Mile on mile, %mi% in all, the road sang beneath you." } },
    roadShort = {
      chronicle = { "%name% hardly travelled in this chapter: under a mile on foot.", "The trail of this chapter is short: the work was close at hand." },
      fireside = { "You barely moved this level. Everything you needed was right there.", "Hardly any walking this time. The quests came to you, more or less." },
      bard = { "A short road, this verse: the deeds lay close together.", "Few were the steps and many the deeds." } },
    roadRecord = {
      chronicle = { "No chapter before it covered as much ground on foot: %mi% miles.", "This is the longest walk in the record so far, %mi% miles." },
      fireside = { "Your longest walk of any level yet: %mi% miles. Legs of iron.", "A record: %mi% miles in one level. Who needs a mount?" },
      bard = { "Never had a verse walked so far: %mi% miles, the longest road yet.", "The longest road of all the song so far: %mi% miles." } },
  }
  for slot, voices in pairs(ROAD) do
    Vo.M[slot] = Vo.M[slot] or {}
    for voice, list in pairs(voices) do
      local to = Vo.M[slot][voice] or {}
      Vo.M[slot][voice] = to
      for _, line in ipairs(list) do to[#to + 1] = line end
    end
  end
  Vo.noticers[#Vo.noticers + 1] = function(c)
    if c.current or not c.l then return end
    local yd = Wx.chapterYards(c.l)
    local mi = yd / 1760
    if mi >= 2 then
      local best = true
      for l = 1, c.l - 1 do if Wx.chapterYards(l) >= yd then best = false; break end end
      local text = string.format("%.1f", mi):gsub("%.0$", "")
      if best and c.l >= 6 then c.add(3, 6.5, "roadRecord", { mi = text })
      else c.add(1.8, 6.5, "roadLong", { mi = text }) end
    elseif yd > 0 and mi < 1 and #c.events >= 6 then
      c.add(1.2, 6.5, "roadShort", {})
    end
  end
end

----------------------------------------------------------------------------
-- Today's entry
----------------------------------------------------------------------------
Wx.TODAY = { "In %z% today, %sky%.", "The sky over %z% today: %sky%.", "Outside in %z%, %sky%." }
local function todayWrap()
  if not (J.tales and J.tales.todayLines) or Wx.wrappedToday then return end
  Wx.wrappedToday = true
  local today = J.tales.todayLines
  J.tales.todayLines = function(since)
    local out = today(since)
    local ok, key, land = pcall(Wx.here)
    if ok and key and land then
      out[#out + 1] = J.fill(J.pick(Wx.TODAY, "wx" .. land .. key), { z = land, sky = Wx.clause(key) })
    end
    return out
  end
end

----------------------------------------------------------------------------
-- Trophies: UNDER EVERY SKY
----------------------------------------------------------------------------
local function skiesCard(V, y)
  local U, C, W = V.U, V.C, V.W
  local count, n = {}, 0
  for _, e in ipairs(J.data().events) do
    if type(e.sky) == "string" and Wx.SKIES[e.sky] then
      if not count[e.sky] then n = n + 1 end
      count[e.sky] = (count[e.sky] or 0) + 1
    end
  end
  y = y + U.sectionTitle("UNDER EVERY SKY", y, n > 0 and (n == 1 and "1 kind of weather" or (n .. " kinds of weather")) or nil)
  local okNow, key, land = pcall(Wx.here)
  if okNow and key and land then
    y = y + U.T("Over " .. land .. " right now: " .. Wx.clause(key) .. ".", 10, y, W - 20, "small", C.gold) + 6
  end
  if n == 0 then
    return y + U.T("Snow in the mountains, rain on the road, stars over the camp: the weather of your moments is kept here.",
      10, y, W - 20, "small", C.inkSoft) + 8
  end
  local rows = {}
  for k, v in pairs(count) do rows[#rows + 1] = { k = k, n = v } end
  table.sort(rows, function(a, b) if a.n ~= b.n then return a.n > b.n end return a.k < b.k end)
  local cw = math.floor((W - 20) / 2)
  local col = 0
  for i = 1, math.min(#rows, 10) do
    local r = rows[i]
    local x = 10 + col * cw
    U.T(Wx.label(r.k), x + 4, y, cw - 50, "small", C.ink or C.light)
    U.T(tostring(r.n), x + cw - 44, y, 36, "small", C.inkSoft, "RIGHT")
    col = col + 1
    if col == 2 then col = 0; y = y + 18 end
  end
  if col == 1 then y = y + 18 end
  y = y + 4
  y = y + U.T("The game keeps its weather to itself, so the journal pictures it from the land, the season and the hour.",
    10, y, W - 20, "small", C.inkSoft) + 8
  return y
end
J.moreTrophies = J.moreTrophies or {}
J.moreTrophies[#J.moreTrophies + 1] = skiesCard

----------------------------------------------------------------------------
-- Start
----------------------------------------------------------------------------
local started
function ns.startJourneyWeather()
  if started then return end
  started = true
  todayWrap()
end

function ns.journeyWeatherDebugLines()
  local ok, key, land = pcall(Wx.here)
  return { "journey weather: " .. ((ok and key) and (Wx.label(key) .. " over " .. land) or "no sky here") }
end
