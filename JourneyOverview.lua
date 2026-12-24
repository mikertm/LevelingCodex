-- JourneyOverview.lua: the storybook voice of the Journey's Overview. It retells Today's entry in the
-- narrator's voice (Chronicler, Fireside or Bard: J.voice.style()) instead of a list of numbers, and
-- adds THE TALE SO FAR, a paragraph of the whole journey (where it began, how far it has come, who
-- shared it, what hurt and what it is known for), under Today's entry on the left page.
-- J.deeds.today is replaced; the old wording stays as Ov.plainToday for a failure.
-- Everything is read at call time and pcall'd; nothing here may break the rest of the add-on.
local _, ns = ...
local Q = ns.quests
local J = ns.journey
if not J or not J.deeds then return end

local Ov = {}
J.overview = Ov
local D = J.deeds
local function now() return time and time() or 0 end
local function say(n) return J.lore and J.lore.say and J.lore.say(n) or tostring(n) end
local function capital(s) return (tostring(s or ""):gsub("^%l", string.upper)) end
local function plain(s) return Q.plain(tostring(s or "")) end
local function count(n, one, many)
  n = tonumber(n) or 0
  return say(n) .. " " .. (n == 1 and one or (many or (one .. "s")))
end
local function list(names)
  if #names == 0 then return nil end
  if #names == 1 then return names[1] end
  return table.concat(names, ", ", 1, #names - 1) .. " and " .. names[#names]
end
local function voiced(lines, seed, vars)
  if J.voice and J.voice.voiced then return J.voice.voiced(lines, seed, vars) end
  return J.fill(J.pick(lines.fireside, seed), vars or {})
end
local function hourNow()
  if type(date) ~= "function" then return nil end
  local ok, d = pcall(date, "*t")
  return ok and type(d) == "table" and tonumber(d.hour) or nil
end

----------------------------------------------------------------------------
-- Today's entry
----------------------------------------------------------------------------
Ov.TODAY = {
  -- how the day opens, by the hour and how long you have been out
  dawn = {
    chronicle = { "The entry for this day begins early, with the light still grey.", "%name% was abroad before most of the world had stirred.",
    "The day was entered at first light, before the town criers had cleared their throats.",
    "Dew still lay on the grass when %name% took up the road." },
    fireside = { "You were up with the birds today, boots on before breakfast.", "An early start: the fires in town were still banked when you set out.",
    "Up before the roosters today. Even the roosters were impressed." },
    bard = { "Before the dawn had found its colour, the road was already underfoot.", "The hour was early when the day's verse began.",
    "The world was barely awake, and the hero already walking.",
    "Grey light, cold air, and the first line of a new verse." } },
  day = {
    chronicle = { "Here is set down the day's work, in the order it came.", "The day's record follows, as it was lived.",
    "The work of the day is set down here, plainly and in order." },
    fireside = { "So, today. Let me tell you how it went.", "Pull up a stool, because today had a bit of everything.",
    "Right then, today. There's a fair bit to get through." },
    bard = { "Hear now the verse of a single day.", "The hours climbed, and so did the tale.",
    "A full day of it, and a page for every step.",
    "Through the middle of the day the road ran on, and so does this verse." } },
  dusk = {
    chronicle = { "The day's entry is written in the long light of evening.", "As evening drew in, %name% was still at work.",
    "The light was failing as this day's entry took shape." },
    fireside = { "The lamps were coming on by the time you were done, mostly.", "Evening now, and the day has a story worth telling.",
    "Supper time, near enough. Here's how the day went." },
    bard = { "In the gold of evening the day's verse is sung.", "The shadows lengthened over a full day's road.",
    "The day burned down to embers, and became a tale.",
    "Evening bells, and the last light on the road." } },
  night = {
    chronicle = { "This entry is written by candlelight, long after sensible folk had gone to bed.", "The night watch saw %name% still on the road.",
    "The hour is late; the record is kept regardless." },
    fireside = { "It's late, and you're still out here. Of course you are.", "Midnight oil again. The innkeeper has stopped asking.",
    "The owls are out, and so are you. Here's the day so far." },
    bard = { "Deep in the night, the road went on.", "The night was deep, and the verse would not end.",
    "When the lamps of the world went dark, the hero's lantern did not.",
    "Night wrapped the land, and the verse kept walking." } },
  -- the length of the day so far
  span = {
    chronicle = { "The road has run %span% since %name% set out%range%%where%.", "%name% has been on the road %span% today%where%.",
    "The day's road has run %span%%range%%where%.",
    "%Span% has passed on the road today%where%." },
    fireside = { "You've been at it %span% now%range%%where%.", "%Span% on the road so far%range%%where%.",
    "%Span% out here today%range%%where%. Stretch your legs.",
    "That's %span% you've been going%where%." },
    bard = { "For %span% the road unrolled%range%%where%.", "%Span% of road%range%%where%, and the day not done.",
    "%Span% the song has run today%where%.",
    "The hourglass turned %span%%range%%where%." } },
  young = {
    chronicle = { "The page is still mostly blank: the day is young.", "Little is yet written for this day; the ink is barely wet.",
    "The day has only begun; this entry will grow." },
    fireside = { "Not much to tell yet. Give it time.", "You've only just set out, so the page is waiting." },
    bard = { "The day's verse has barely begun, and there is little in it yet.", "The hero has a blank page, and a whole day to fill it.",
    "The quill is dipped, and the hero has only just set out." } },
  deeds = {
    chronicle = { "Accomplished: %d%.", "The tally of the day stands at %d%.",
    "Set down for the day: %d%.",
    "So far the day counts %d%." },
    fireside = { "So far that's %d%.", "Not bad going: %d%.",
    "Tally so far: %d%. Not that anyone's counting.",
    "You've managed %d% already." },
    bard = { "Sing of %d%.", "And the deeds of the day: %d%.",
    "Count them out: %d%.",
    "The day's verse holds %d%." } },
  clean = {
    chronicle = { "No fall is recorded today.", "Death has not yet found %name% today.",
    "The day passes without a single fall." },
    fireside = { "And not a single fall. Keep it that way.", "Nobody has had to drag you to a spirit healer yet today.",
    "Still standing. Nice work." },
    bard = { "No grave was visited, and the light held.", "Unbroken the day, and unbroken the hero.",
    "Not once did the hero kneel to the grave today.",
    "The spirit healers waited in vain." } },
  fell = {
    chronicle = { "%name% fell %times% today, and rose again.", "%name% stood before the spirit healer %times% today.",
    "The day records %times% at the spirit healer." },
    fireside = { "You fell %times%, but you got back up. That's what counts.", "Down %times%, up %times%. The day goes on.",
    "%Times% down today. The graveyard knows your footsteps." },
    bard = { "%Times% the hero fell, and %times% rose again.", "The ground took the hero %times%, but never kept them.",
    "The earth claimed the hero %times%, and gave them back.",
    "%Times% the light went out, and %times% it was lit again." } },
  close = {
    chronicle = { "%Close% came far too close to the end.", "The record notes %close% fought at the very edge.",
    "%Close% ended with %name% barely on their feet." },
    fireside = { "%Close% got far too close for comfort.", "And %close% where you were sure that was it.",
    "%Close% had you checking where the graveyard was." },
    bard = { "In %close%, death passed a hair's width away.", "Near the edge the hero danced in %close%.",
    "%Close% left the hero with almost nothing to spare." } },
  levels = {
    chronicle = { "Today %name% rose from level %a% to %b%.", "The day carried %name% from level %a% to level %b%.",
    "Between morning and now, %name% climbed from %a% to %b%." },
    fireside = { "You went from %a% to %b% today. Go on, admire it.", "Level %a% this morning, level %b% now. Busy.",
    "%a% to %b% in one day. Somebody's been busy." },
    bard = { "From %a% to %b% the hero climbed today.", "Level upon level, %a% to %b%.",
    "The ladder of the day ran from %a% to %b%." } },
  single = {
    chronicle = { "A new level was won today: %b%.", "Today %name% reached level %b%.",
    "Level %b% was reached in the course of the day." },
    fireside = { "You hit level %b% today, and right on time too.", "Level %b% came along today, right on time.",
    "Level %b% today. Small steps, and they add up." },
    bard = { "Today the hero rose to %b%.", "A step upward: level %b%.",
    "One rung higher today: level %b%." } },
  purse = {
    chronicle = { "The purse closed the day %money% %way%.", "The accounts show the purse %money% %way%.",
    "By the day's reckoning the purse stands %money% %way%." },
    fireside = { "Your purse is %money% %way% than it was this morning.", "Money-wise: %money% %way%.",
    "Count your coins: %money% %way% than this morning." },
    bard = { "The purse is %money% %way% for the day's song.", "Coin came and coin went, and the hero's purse is %money% %way% for it.",
    "By the end of the day's song the purse is %money% %way%." } },
  xp = {
    chronicle = { "Experience gained: %xp%.", "%Xp% experience was earned on the road.",
    "The day's experience comes to %xp%." },
    fireside = { "That's %xp% experience in the bag.", "%Xp% experience, if you're counting. I am.",
    "%Xp% experience today. Every bit of it earned." },
    bard = { "%Xp% experience was won today, and all of it the hard way.", "And %xp% experience, sung into the hero's bones.",
    "%Xp% experience gathered like gold dust." } },
  flights = {
    chronicle = { "%Flights% by gryphon or wyvern are recorded.", "%name% took %flights% today.",
    "The flight masters record %flights% for %name% today." },
    fireside = { "%Flights% today. Your legs thank the flight masters.", "You took %flights%, which is the sensible way to cross a map.",
    "%Flights% today. You're on first-name terms with the gryphons now." },
    bard = { "%Flights% carried the hero across the sky today.", "Wings carried the hero on %flights%.",
    "The wind bore the hero on %flights%." } },
  lastTime = {
    chronicle = { "Last time: %recap%", "When last we left %name%: %recap%",
    "The previous entry ends thus: %recap%" },
    fireside = { "Last time: %recap%", "Last time you were out here: %recap%",
    "Where were we? Ah yes: %recap%" },
    bard = { "Last time: %recap%", "Last time the verse ran thus: %recap%",
    "The verse picks up where it left off: %recap%" } },
}

-- The plain wording, kept for a failure.
Ov.plainToday = D.today

local function dayFacts()
  local since = D.sessionStart or 0
  local f = { c = {}, zones = {}, firsts = {} }
  local seen = {}
  for _, e in ipairs(J.data().events) do
    if (tonumber(e.t) or 0) >= since then
      f.c[e.k] = (f.c[e.k] or 0) + 1
      local zn = e.m and J.landOf(e.m)
      if zn and not seen[zn] then seen[zn] = true; f.zones[#f.zones + 1] = zn end
      if e.k == "first" and type(e.s) == "string" then f.firsts[#f.firsts + 1] = e end
      if e.k == "level" then
        local l = tonumber(e.l) or 1
        f.low = math.min(f.low or l - 1, l - 1)
        f.high = math.max(f.high or l, l)
      end
    end
  end
  local session = ns.stats and ns.stats.data()
  f.totals = type(session) == "table" and type(session.totals) == "table" and session.totals or {}
  f.levels = type(session) == "table" and type(session.levels) == "table" and session.levels or {}
  f.secs = math.max(0, now() - since)
  f.since = since
  return f
end

function Ov.today()
  local f = dayFacts()
  local c, T = f.c, Ov.TODAY
  local seed = "today" .. math.floor(f.since / 3600)
  local out = {}
  local function add(text) if type(text) == "string" and text ~= "" then out[#out + 1] = capital(text) end end
  local h = hourNow()
  local mood = h and ((h >= 5 and h < 9) and "dawn" or (h >= 9 and h < 17) and "day" or (h >= 17 and h < 22) and "dusk" or "night")
  local quests = (c.quest or 0) + (c.chain or 0) + (c.elite or 0)
  local kills = tonumber(f.totals.kills) or 0
  local busy = quests + kills + (c.level or 0) > 0
  if mood and (busy or mood == "night") then add(voiced(T[mood], seed .. "open")) end
  local span = J.voice and J.voice.span and J.voice.span(f.secs) or (math.floor(f.secs / 60) .. " minutes")
  local where = list(f.zones)
  local range = ""
  add(voiced(T.span, seed .. "span", { span = span, Span = capital(span), range = range,
    where = #f.zones == 1 and (", all of it in " .. f.zones[1]) or where and (", through " .. where) or "" }))
  if f.high and f.low then
    if f.high > f.low + 1 then add(voiced(T.levels, seed .. "lv", { a = f.low, b = f.high }))
    else add(voiced(T.single, seed .. "lv", { b = f.high })) end
  end
  local deeds = {}
  if quests > 0 then deeds[#deeds + 1] = count(quests, "quest") .. " finished" end
  if kills > 0 then deeds[#deeds + 1] = (kills <= 12 and say(kills) or ns.thousands(kills)) .. (kills == 1 and " foe felled" or " foes felled") end
  if (c.boss or 0) > 0 then deeds[#deeds + 1] = count(c.boss, "boss", "bosses") .. " brought down" end
  if (c.rare or 0) > 0 then deeds[#deeds + 1] = count(c.rare, "rare") .. " slain" end
  if (c.loot or 0) > 0 then deeds[#deeds + 1] = count(c.loot, "fine find") .. " from the deep" end
  if #deeds > 0 then add(voiced(T.deeds, seed .. "deeds", { d = list(deeds) })) end
  for _, e in ipairs(f.firsts) do add((e.s:gsub("[%.!]*$", ".")) ) end
  if J.tales and J.tales.todayLines then
    local ok, lines = pcall(J.tales.todayLines, f.since)
    if ok and type(lines) == "table" then for _, l in ipairs(lines) do add(l) end end
  end
  local xp = 0
  for _, rec in pairs(f.levels) do xp = xp + (tonumber(type(rec) == "table" and rec.xp) or 0) end
  if xp > 0 then add(voiced(T.xp, seed .. "xp", { xp = ns.thousands(xp), Xp = ns.thousands(xp) })) end
  local function sum(t)
    local n = 0
    for _, v in pairs(type(t) == "table" and t or {}) do n = n + (tonumber(v) or 0) end
    return n
  end
  local net = sum(f.totals.goldIn) - sum(f.totals.goldOut)
  if net >= 100 or net <= -100 then
    add(voiced(T.purse, seed .. "gold", { money = ns.money(math.abs(net)), way = net > 0 and "heavier" or "lighter" }))
  end
  local flights = tonumber(f.totals.flights) or 0
  if flights > 0 then
    local fl = count(flights, "flight")
    add(voiced(T.flights, seed .. "fly", { flights = fl, Flights = capital(fl) }))
  end
  if (c.close or 0) > 0 then
    local cl = count(c.close, "fight")
    add(voiced(T.close, seed .. "close", { close = cl, Close = capital(cl) }))
  end
  local deaths = c.death or 0
  if deaths > 0 then
    local times = deaths == 1 and "once" or deaths == 2 and "twice" or (say(deaths) .. " times")
    add(voiced(T.fell, seed .. "fell", { times = times, Times = capital(times) }))
  elseif f.secs >= 600 then
    add(voiced(T.clean, seed .. "clean"))
  end
  -- a short day so far: what happened last time, so the page isn't bare
  local recap = J.recap and (J.recap.lastRecap or J.recap.pendingRecap)
  if #out <= 3 and quests == 0 and not f.high and recap and recap.sentence then
    out[#out + 1] = voiced(T.lastTime, seed .. "last", { recap = (recap.sentence:gsub("^%u", string.lower)) })
  elseif not busy and #f.firsts == 0 and #out <= 2 then
    add(voiced(T.young, seed .. "young"))
  end
  return table.concat(out, " ")
end

D.today = function()
  local ok, text = pcall(Ov.today)
  if ok and type(text) == "string" and text ~= "" then return text end
  Ov.lastError = not ok and tostring(text) or Ov.lastError
  return Ov.plainToday()
end

----------------------------------------------------------------------------
-- The tale so far
----------------------------------------------------------------------------
Ov.TALE = {
  beganToday = {
    chronicle = { "The journey of %name% began today, in %start%.", "This record opens today, with %name% setting out from %start%.",
    "Today %name% took the first step out of %start%; the record is new." },
    fireside = { "It all started today, in %start%. Fresh boots, fresh sword, no idea what's coming.", "You only stepped out into %start% today, green as grass.",
    "Today's the day you left %start%. Everyone remembers their first day." },
    bard = { "Today, in %start%, the song began.", "The first verse is sung today, in %start%.",
    "A new name rides out of %start% today, and the ink is wet." } },
  began = {
    chronicle = { "The journey of %name% began in %start%, %days% ago.", "It is %days% since %name% first set out from %start%.",
    "The record of %name% opens in %start%, %days% past.",
    "%Days% have passed since the first page was written in %start%." },
    fireside = { "It all started in %start%, %days% back. Seems longer, doesn't it?", "%Days% ago you stepped out into %start%, green as grass.",
    "Remember %start%? That was %days% ago. Look at you now.",
    "You left %start% %days% back, and you've barely stopped since." },
    bard = { "In %start% the song began, %days% ago.", "%Days% have turned since %start% first knew the hero's step.",
    "It is %days% since %start% sent the hero forth.",
    "From %start% the tale set out, %days% ago." } },
  reach = {
    chronicle = { "Since then %name% has reached level %l% and walked %lands%.", "The road has led through %lands%, and to level %l%.",
    "Level %l% has been reached, and %lands% walked.",
    "The record now shows level %l%, across %lands%." },
    fireside = { "Now you're level %l%, and you've seen %lands%.", "Level %l% now, with %lands% under your boots.",
    "Level %l%, %lands% explored. Not bad for someone who started with a stick.",
    "You're level %l% with %lands% behind you." },
    bard = { "Level %l% now, and %lands% sung through.", "Through %lands% the hero has come, to level %l%.",
    "Across %lands% the road has wound, to level %l%.",
    "Level %l%, and the hero's step has rung through %lands%." } },
  summit = {
    chronicle = { "%name% stands at level 60, the summit of the road.", "The road to 60 is walked; what remains is the wider world.",
    "The climb is complete: %name% has reached level 60." },
    fireside = { "Sixty. You actually did it. Every step of it.", "Level 60, and the view from up here is something.",
    "Level 60. The road's not over, it just got wider." },
    bard = { "The summit reached, the song turns to legend.", "Sixty, and the long climb sung complete.",
    "The mountain is climbed; the peak is sung." } },
  workQ = {
    chronicle = { "Along the way %name% has finished %q%, most of them without a blade drawn.", "In all, %name% has completed %q%.",
    "The quest books show %q% completed, with little blood spilled." },
    fireside = { "Along the way you've handed in %q%, and talked your way through most of them.", "You've done %q% so far, give or take.",
    "%Q% done, and hardly a scratch on your sword." },
    bard = { "%Q% kept, and the blade mostly sheathed.", "%Q% the hero has finished, each one kept like a promise.",
    "%Q%, and words did the work of blades." } },
  work = {
    chronicle = { "Along the way %name% has finished %q% and defeated %f%.", "In all: %q%, and %f% overcome.",
    "The ledger counts %q% finished and %f% defeated.",
    "%Q% completed; %f% put to rest." },
    fireside = { "Along the way: %q% handed in and %f% sent packing.", "You've done %q% and put down %f%, give or take.",
    "You've done %q% and seen off %f%. Hard work, honestly earned.",
    "Count it up: %q%, and %f% that won't trouble anyone again." },
    bard = { "%Q% finished and %f% beaten, and the song has room for more.", "The song has counted them all: %q% finished, and %f% beaten.",
    "Promises kept, %q%; foes laid low, %f%.",
    "There was %q% to finish and %f% to fight, and the hero did both." } },
  workF = {
    chronicle = { "No quest yet stands to %name%'s name; the sword has done the talking, %f% so far.", "The quest board can wait: %f% defeated so far.",
    "%f% defeated, and not one quest yet turned in." },
    fireside = { "Not a single quest handed in, but %f% put down. Straight to business.", "No quests yet. Just %f%, and a sword arm that's getting the idea.",
    "Who needs quests? You've got %f% to your name already." },
    bard = { "No quests sung yet, but %f% laid low.", "Before any promise was kept, %f% fell to the hero.",
    "No quest yet kept, but %f% fallen." } },
  deep = {
    chronicle = { "%Runs% into the dungeons of the world are recorded, %bosses% among them.", "The deep places know %name%: %runs%, %bosses%.",
    "Below the earth %name% went %runs%, and %bosses% did not survive the meeting." },
    fireside = { "%Runs% down in the dark, and %bosses% who'll not be getting up.", "You've been underground %runs%, and taken %bosses% with you.",
    "You've been into the dungeons %runs%. %Bosses% wish you hadn't." },
    bard = { "Into the deep %runs%, and %bosses% laid low.", "%Runs% the hero has gone into the dungeons, and %bosses% did not come out.",
    "%Runs% into darkness, and %bosses% left in it." } },
  deepNoBoss = {
    chronicle = { "%name% has gone into the dungeons of the world %runs%; no master of those halls has fallen yet.", "The deep places have seen %name% %runs%, and still keep their masters.",
    "%Runs% %name% has gone below; the lords of the deep remain." },
    fireside = { "You've been down in the dark %runs%. The big ones are still waiting for you.", "%Runs% underground so far, and the bosses down there are still breathing.",
    "Into the dungeons %runs%, and back out with your boots. The bosses can wait." },
    bard = { "Into the deep %runs% the hero went; its lords still sleep.", "%Runs% the dark was entered, its masters yet unbowed.",
    "%Runs% the hero knocked at the dark's door, and the masters within did not answer." } },
  falls = {
    chronicle = { "Death has taken %name% %times%, %nem% more than any other.", "%Times% the road ended at a spirit healer; %nem% was most to blame.",
    "%Times% %name% has fallen; %nem% claims the most of those." },
    fireside = { "You've died %times%, and %nem% did it more than anyone. Grudge noted.", "Down %times% so far. %Nem% has a lot to answer for.",
    "%Times% down, and %nem% is top of the list. You know what to do.",
    "%Nem% keeps getting you. %Times% you've fallen, all told." },
    bard = { "%Times% the hero fell, and %nem% most of all struck the blow.", "%Nem% is the shadow that hounds the song: %times% the hero fell.",
    "%Times% fallen; %nem%'s name is written darkest." } },
  fallsPlain = {
    chronicle = { "Death has taken %name% %times% along the way.", "%Times% the record shows a fall.",
    "The record counts %times% fallen, and as many risen." },
    fireside = { "You've died %times%. It happens.", "%Times% down, and you kept going every time.",
    "%Times% at the spirit healer. They know your name by now." },
    bard = { "%Times% the hero fell and rose.", "Falls there were, %times%, and none of them final.",
    "%Times% the hero fell; %times% the hero rose." } },
  unbroken = {
    chronicle = { "In all that road, %name% has not yet died.", "No death stains the record yet.",
    "Not one fall is recorded in all the road so far." },
    fireside = { "And you haven't died once. Not once. Don't jinx it.", "Not a single death so far. The spirit healers don't know your face.",
    "Still no deaths. Knock on wood. Twice." },
    bard = { "Death has sought the hero and not yet found them.", "Unbroken still, the song goes on.",
    "The grave has not yet learned the hero's name." } },
  friend = {
    chronicle = { "Of all who shared the road, %pal% walked longest beside %name%: %time%.", "The truest companion of the journey is %pal%, %time% together.",
    "Most steadfast at %name%'s side has been %pal%, %time% in all." },
    fireside = { "%Pal% has been with you the longest, %time% all told.", "If anyone knows this story as well as you, it's %pal%: %time% together.",
    "%Pal%, though. %Time% together. That's a friend." },
    bard = { "Beside the hero walked %pal%, for %time%.", "%Pal% shares the longest stretch of song: %time%.",
    "%Pal% has stood with the hero longest, with %time% of road shared between them." } },
  alone = {
    chronicle = { "%name% has walked the road alone so far.", "No companion is yet recorded.",
    "The road has been walked without a companion." },
    fireside = { "You've done it all on your own so far. Impressive, or stubborn.", "Nobody's joined you on the road yet. Their loss.",
    "Solo all the way so far. A party might be fun, you know." },
    bard = { "Alone the hero walks, and alone the song is sung.", "One voice, one road, so far.",
    "A lone figure on a long road: such is the song so far." } },
  known = {
    chronicle = { "Those who know the tale call %name% %ep%.", "In the record %name% is %ep%.",
    "The name %ep% is now attached to %name% in the record." },
    fireside = { "Folk have started calling you %ep%. It suits you.", "%Ep%, they call you now. You've earned it.",
    "Some are calling you %ep% now. Try not to let it go to your head." },
    bard = { "And so the song names the hero %ep%.", "%Ep% the verses call the hero.",
    "%Ep%, the taverns call the hero now." } },
}

local function daysText(j)
  local first
  for _, e in ipairs(j.events or {}) do
    if tonumber(e.t) then first = tonumber(e.t); break end
  end
  local d = first and math.floor((now() - first) / 86400) or 0
  if d <= 0 then return "only today", 0 end
  if d == 1 then return "a day", 1 end
  return (d <= 12 and say(d) or tostring(d)) .. " days", d
end

-- The whole journey in a paragraph, in the narrator's voice.
function Ov.tale(j)
  j = j or J.data()
  local T, out = Ov.TALE, {}
  -- the wording turns over once a day, so the tale doesn't read the same every visit
  local seed = "tale" .. tostring(#(j.events or {}) > 0 and j.events[1].t or 0) .. ":" .. math.floor(now() / 86400)
  local function add(text) if type(text) == "string" and text ~= "" then out[#out + 1] = capital(text) end end
  local start
  for _, e in ipairs(j.events or {}) do
    if e.k == "start" then start = e.m and J.landOf(e.m) or (type(e.s) == "string" and e.s:match("begins in (.+)$")); break end
  end
  start = start and plain(start):gsub("[%.!]+$", "") or "the wide world"
  local days, d = daysText(j)
  add(voiced(d == 0 and T.beganToday or T.began, seed .. "b", { start = start, days = days, Days = capital(days) }))
  local lvl = J.level and J.level() or 1
  local lands = J.landCount and J.landCount(j) or 0
  if lvl >= 60 then add(voiced(T.summit, seed .. "s"))
  elseif lvl > 1 or lands > 1 then
    add(voiced(T.reach, seed .. "r", { l = lvl, lands = count(lands, "land") }))
  end
  local totals = ns.stats and ns.stats.data and ns.stats.data()
  totals = type(totals) == "table" and type(totals.totals) == "table" and totals.totals or {}
  local quests, deaths, runs, bosses = 0, 0, 0, 0
  for _, e in ipairs(j.events or {}) do
    if e.k == "quest" or e.k == "chain" or e.k == "elite" then quests = quests + 1
    elseif e.k == "death" then deaths = deaths + 1
    elseif e.k == "dungeon" then runs = runs + 1
    elseif e.k == "boss" then bosses = bosses + 1 end
  end
  quests = math.max(quests, tonumber(totals.quests) or 0)
  deaths = math.max(deaths, tonumber(j.deaths) or 0, tonumber(totals.deaths) or 0)
  runs = math.max(runs, tonumber(totals.dungeons) or 0)
  bosses = math.max(bosses, tonumber(totals.bosses) or 0)
  local kills = tonumber(totals.kills) or 0
  if quests + kills > 0 then
    local q = quests <= 12 and count(quests, "quest") or (ns.thousands(quests) .. " quests")
    local f = kills <= 12 and count(kills, "foe") or (ns.thousands(kills) .. " foes")
    add(voiced(quests == 0 and T.workF or kills > 0 and T.work or T.workQ, seed .. "w", { q = q, Q = capital(q), f = f }))
  end
  if runs > 0 then
    local r = runs == 1 and "once" or runs == 2 and "twice" or (say(runs) .. " times")
    if bosses > 0 then
      add(voiced(T.deep, seed .. "d", { runs = r, Runs = capital(r), bosses = count(bosses, "boss", "bosses"), Bosses = capital(count(bosses, "boss", "bosses")) }))
    else
      add(voiced(T.deepNoBoss, seed .. "d", { runs = r, Runs = capital(r) }))
    end
  end
  if deaths > 0 then
    local times = deaths == 1 and "once" or deaths == 2 and "twice" or (say(deaths) .. " times")
    local nem = D.nemeses and D.nemeses()[1]
    if nem and nem.n >= 2 then
      local who = plain(nem.name)
      add(voiced(T.falls, seed .. "f", { times = times, Times = capital(times), nem = who, Nem = capital(who) }))
    else
      add(voiced(T.fallsPlain, seed .. "f", { times = times, Times = capital(times) }))
    end
  elseif lvl >= 5 then
    add(voiced(T.unbroken, seed .. "u"))
  end
  local best, bestSecs
  for name, rec in pairs(type(j.pals) == "table" and j.pals or {}) do
    local s = type(rec) == "table" and tonumber(rec.seconds) or 0
    if s >= 300 and (not bestSecs or s > bestSecs) and not (J.isForgotten and J.isForgotten(name)) then best, bestSecs = name, s end
  end
  if best then
    local who = J.companions and J.companions.nameText and J.companions.nameText(best) or plain(best)
    local time = J.voice and J.voice.span and J.voice.span(bestSecs) or (math.floor(bestSecs / 60) .. " minutes")
    add(voiced(T.friend, seed .. "p", { pal = who, Pal = who, time = time, Time = capital(time) }))
  elseif lvl >= 10 then
    add(voiced(T.alone, seed .. "a"))
  end
  local ep = J.voice and J.voice.epithet and J.voice.epithet(j)
  if type(ep) == "string" and ep ~= "" and lvl >= 10 then
    add(voiced(T.known, seed .. "k", { ep = ep, Ep = capital(ep) }))
  end
  return table.concat(out, " ")
end

-- The card on the Overview's left page, under Today's entry.
function Ov.taleCard(V, y)
  local U, C, W = V.U, V.C, V.W
  local ok, text = pcall(Ov.tale, V.j)
  if not ok then Ov.lastError = tostring(text); return y end
  if type(text) ~= "string" or text == "" then return y end
  local top = y
  U.icon("INV_Misc_Book_09", 14, y + 12, 30, "The tale so far", "Your whole journey in a few lines, in your narrator's voice.")
  U.T("THE TALE SO FAR", 54, y + 12, W - 68, "label", C.inkSoft)
  local h = J.draw.initialed(U, C, text, 54, y + 30, W - 68, "body", C.ink)
  y = y + 30 + math.max(h, 18) + 14
  J.draw.page(U, C, 0, top, W, y - top)
  return y + 12
end

function ns.journeyOverviewDebugLines()
  return { "journey overview: " .. (Ov.lastError and ("last error " .. Ov.lastError) or "ok") }
end
