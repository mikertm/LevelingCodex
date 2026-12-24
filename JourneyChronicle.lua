-- JourneyChronicle.lua: the Journey's summaries, told with more variety (J.chronicle, Ch; after
-- JourneyMoments.lua). It replaces three of them and adds a fourth:
--   Today's entry (Ov.today)  every moment kind of the session can earn a sentence in the narrator's
--            voice (dungeons by name, bosses, rares, the workbench, the auction house, campfires, new
--            lands, places found, letters, rolls, titles, companions...); the middle sentences are picked
--            by weight with a seeded jitter (Ch.TODAY_MID at most) and told in the order they happened;
--            a closing line by the hour, and now and then a line from the old pages (a moment from an
--            earlier day: Ch.oldPage). The old Ov.today stays as Ch.oldToday for a failure.
--   The tale so far (Ov.tale)  candidates from the whole journal (work, the deep, falls and the
--            nemesis, companions and fellowships, crafts, the auction house, battlegrounds, gathering,
--            campfires, miles, places, the first mount, home, the greatest moment, where the road runs
--            now), the strongest Ch.TALE_BODY by weight plus a daily jitter, then a closing line.
--   The recap (Lr.recap)  "Last time on your journey" in the narrator's voice: who, where, how high,
--            which bosses, who with, and where the last page left you (r.ending).
--   Chapter titles (J.chapterTitle)  "In which Edwin VanCleef falls" / "The one where..." / "The fall
--            of...": the chapter's weightiest moment named on its page, in the contents' tooltip and in
--            the copied story.
-- Everything is read at call time and pcall'd; ASCII, our own wording.
local _, ns = ...
local Q = ns.quests
local J = ns.journey
if not J or not J.overview or not J.deeds then return end

local Ch = {}
J.chronicle = Ch
local Ov, D = J.overview, J.deeds

Ch.TODAY_MID = 5
Ch.TALE_BODY = 5

local function now() return J.now() end
local function n0(v) return tonumber(v) or 0 end
local function plain(s) return Q.plain(tostring(s or "")) end
local function say(n) return J.lore and J.lore.say and J.lore.say(n) or tostring(n) end
local function capital(s) return (tostring(s or ""):gsub("^%l", string.upper)) end
local function count(n, one, many)
  n = n0(n)
  return (n <= 12 and say(n) or ns.thousands(n)) .. " " .. (n == 1 and one or (many or (one .. "s")))
end
local function times(n)
  n = n0(n)
  return n == 1 and "once" or n == 2 and "twice" or ((n <= 12 and say(n) or ns.thousands(n)) .. " times")
end
local function list(names)
  if #names == 0 then return nil end
  if #names == 1 then return names[1] end
  return table.concat(names, ", ", 1, #names - 1) .. " and " .. names[#names]
end
local function hash(s)
  local h = 0
  s = (J.salt or "") .. tostring(s or "")
  for i = 1, #s do h = (h * 31 + s:byte(i)) % 1000003 end
  return h
end
local function voiced(lines, seed, vars)
  if J.voice and J.voice.voiced then return J.voice.voiced(lines, seed, vars) end
  return J.fill(J.pick(lines.fireside, seed), vars or {})
end
local function style() return J.voice and J.voice.style and J.voice.style() or "fireside" end
local function nameText(s)
  return J.companions and J.companions.nameText and J.companions.nameText(s) or plain(s)
end
local function hourNow()
  if type(date) ~= "function" then return nil end
  local ok, d = pcall(date, "*t")
  return ok and type(d) == "table" and tonumber(d.hour) or nil
end
local function weekday()
  if type(date) ~= "function" then return nil end
  local ok, d = pcall(date, "%A")
  return ok and type(d) == "string" and d:match("^%a+$") and d or nil
end
local function landOf(e) return e and e.m and J.landOf and J.landOf(e.m) and plain(J.landOf(e.m)) or nil end
local function strip(s) return (plain(s):gsub("[%.!%s]+$", "")) end
-- a name inside a sentence: "The Stockade" reads "the Stockade"
local function mid(s) return (plain(s):gsub("^The ", "the ")) end

----------------------------------------------------------------------------
-- Today's entry
----------------------------------------------------------------------------
Ch.TODAY = {
  weekday = {
    chronicle = { "Let the record show a %day%, and a full one.", "The entry is dated %day%.", "%Day%, and the road was open." },
    fireside = { "Ah, %day%. Good day for it.", "%Day%, then. Let's see what you got up to.", "It's %day%, and you're out here. Naturally." },
    bard = { "On a %day% the verse was sung.", "%Day% dawned, and the song with it.", "Of a %day%, this verse tells." } },
  runs = {
    chronicle = { "%name% went into %dungeon%%with%.", "The deep halls of %dungeon% were entered%with%.", "A run through %dungeon% is recorded%with%." },
    fireside = { "You went down into %dungeon%%with%.", "%Dungeon% today%with%. Bring a torch next time.", "A trip into %dungeon%%with%. Brave, or bored." },
    bard = { "Into %dungeon% the hero went%with%.", "The dark of %dungeon% opened%with%.", "%Dungeon% swallowed the hero%with%, and gave them back." } },
  bosses = {
    chronicle = { "%Bosses% fell before %name%.", "The record names the fallen: %bosses%.", "Brought down today: %bosses%." },
    fireside = { "And %bosses% went down. Remember the look on their faces.", "You took down %bosses%. Not a bad haul.", "%Bosses%: down. You're welcome, everyone." },
    bard = { "Fallen the mighty: %bosses%.", "%Bosses% met the hero, and the meeting was their last.", "Sing of %bosses%, laid low." } },
  wipes = {
    chronicle = { "The party fell together %w%, and rose again.", "%W% the whole party lay on the stones." },
    fireside = { "The whole group went down %w%. These things happen. A lot, apparently.", "%W% everyone died at once. Character building." },
    bard = { "%W% the band fell as one, and as one they rose.", "The stones were strewn with heroes %w%." } },
  rare = {
    chronicle = { "%Who%, seldom seen, was found and slain.", "The rare %who% crossed %name%'s path, briefly." },
    fireside = { "You found %who%, and %who% won't be found again for a while.", "%Who% today. A rare one, and now a dead one." },
    bard = { "Rare %who% stepped from the wild, and did not step back.", "The rare %who% was met and mastered." } },
  newLand = {
    chronicle = { "%name% set foot in %land% for the first time.", "%Land% entered the record today.", "The road reached %land%, new to these pages." },
    fireside = { "First time in %land% today. How was it?", "You wandered into %land%. New smells, new trouble.", "%Land%! Never been before. Now you have." },
    bard = { "A new land rose to meet the hero: %land%.", "%Land% heard the hero's step for the first time.", "The map unrolled into %land%." } },
  places = {
    chronicle = { "New places went on the map: %p%%more%.", "The map gained %p%%more%." },
    fireside = { "You found %p%%more%. The map's getting crowded.", "New spots on the map: %p%%more%." },
    bard = { "The map grew: %p%%more%.", "To %p% the road wound%more%." } },
  pvp = {
    chronicle = { "Steel was crossed with other players: %what%.", "%name% fought other players today: %what%." },
    fireside = { "You traded blows with real people today: %what%.", "Other players got in your way: %what%." },
    bard = { "Hero met hero in battle: %what%.", "The clash of rivals rang out: %what%." } },
  rez = {
    chronicle = { "%Who% raised %name% from the dead.", "Death was undone by %who%'s hand." },
    fireside = { "%Who% brought you back from the dead. Buy them a drink.", "You died, and %who% said no. Good friend." },
    bard = { "From the grey road %who% called the hero back.", "%Who% spoke, and death let go." } },
  rezAnon = {
    chronicle = { "Another's hand raised %name% from the dead.", "Death was undone by a kind stranger." },
    fireside = { "Somebody brought you back from the dead. Kind of them.", "A stranger picked you up off the floor. Literally." },
    bard = { "A kind voice called the hero back from the grey.", "Death let go, at another's word." } },
  craft = {
    chronicle = { "%name% spent time at the workbench%late%.", "The day's record includes work at the anvil and bench%late%." },
    fireside = { "You put in some hours at the workbench%late%.", "Crafting today%late%. Your fingers smell of %smell%." },
    bard = { "At the bench the hero laboured%late%.", "Hammer and needle sang%late%." } },
  skill = {
    chronicle = { "%Prof% rose to %n%.", "In %prof%, %name% reached %n%." },
    fireside = { "Your %prof% went up to %n%. Steady hands.", "%n% in %prof% now. You're getting good at this." },
    bard = { "In %prof% the hero's craft climbed to %n%.", "The hero's skill in %prof% rose to %n%." } },
  auction = {
    chronicle = { "The auction house saw %name% at its counters%sold%.", "Business was done at the auction house%sold%." },
    fireside = { "You did some business at the auction house%sold%.", "The auctioneer saw you again today%sold%." },
    bard = { "In the halls of trade the hero bargained%sold%.", "The hero's coin and goods changed hands at the auction house%sold%." } },
  camp = {
    chronicle = { "A campfire was made in %where%, and %name% rested beside it.", "Night or day, %name% stopped by a fire in %where%." },
    fireside = { "You sat by a campfire in %where% and let your feet stop aching.", "A fire in %where%, a bit of quiet. Lovely." },
    bard = { "In %where% a small fire burned, and the hero rested.", "Flame and quiet in %where%: a pause in the song." } },
  abandon = {
    chronicle = { "%Q% left unfinished.", "%name% gave up on %q%." },
    fireside = { "You dropped %q%. Life's too short.", "%Q% abandoned. No regrets. Some regrets." },
    bard = { "%Q% left behind on the road.", "Not every promise was kept: %q% abandoned." } },
  gather = {
    chronicle = { "From the land: %what%.", "%name% gathered %what%." },
    fireside = { "You gathered %what% along the way.", "And the bags filled up: %what%." },
    bard = { "The land gave up its riches: %what%.", "From hill and stream: %what%." } },
  letter = {
    chronicle = { "A letter arrived from %who%.", "The post brought word from %who%." },
    fireside = { "%Who% wrote to you. Nice to be thought of.", "There was a letter from %who% in the box." },
    bard = { "Word came by post from %who%.", "A letter, from the hand of %who%." } },
  roll = {
    chronicle = { "On the dice: %what%.", "Fortune's dice spoke: %what%." },
    fireside = { "The dice: %what%.", "Dice news: %what%." },
    bard = { "The dice tumbled: %what%.", "Fortune rolled: %what%." } },
  broken = {
    chronicle = { "Some of %name%'s gear broke beyond use today.", "%Item% broke in the field." },
    fireside = { "Your %item% broke. See a smith, please.", "Gear broke today. You're held together by hope." },
    bard = { "Armour gave way under the long road.", "%Item% was worn right through, and broke." } },
  breath = {
    chronicle = { "%name% nearly drowned, and surfaced at the last.", "The water came close to keeping %name% today." },
    fireside = { "You nearly drowned. Stay out of the deep end.", "Too long under water today. Breathe, please." },
    bard = { "The deep water almost kept the hero.", "Under the waves the breath ran out, and still the hero rose." } },
  talent = {
    chronicle = { "A turn in the talents: %what%.", "The talents changed today: %what%." },
    fireside = { "Talent news: %what%.", "You fiddled with your talents: %what%." },
    bard = { "The hero's talents grew: %what%.", "There was news among the hero's talents: %what%." } },
  title = {
    chronicle = { "A new title was earned: %what%.", "The record grants %name% a new title: %what%." },
    fireside = { "New title: %what%. Wear it with pride.", "They're calling you %what% now." },
    bard = { "The hero has earned a new title: %what%.", "The song has a new title for the hero: %what%." } },
  upgrade = {
    chronicle = { "Better gear was found: %what%.", "%name% was better equipped by day's end: %what%." },
    fireside = { "Shiny new gear: %what%.", "You upgraded: %what%. Looking sharp." },
    bard = { "New steel for the hero: %what%.", "The hero was arrayed anew: %what%." } },
  pals = {
    chronicle = { "%Who% kept %name% company on the road.", "The day was shared with %who%." },
    fireside = { "You had company today: %who%.", "%Who% came along. Nice to have someone to talk to." },
    bard = { "Beside the hero walked %who%.", "%Who% shared the road and the song." } },
  mount = {
    chronicle = { "%name% rode a mount of their own for the first time.", "The first mount: the record notes it with pride." },
    fireside = { "You got your first mount! Your feet are retiring.", "First ride on your own mount. Grinning yet?" },
    bard = { "The hero rode at last, and the road grew short.", "Hooves on the road, and the hero in the saddle." } },
  home = {
    chronicle = { "%name% made %place% a new home.", "The hearthstone was bound to %place%." },
    fireside = { "%Place% is home now. Nice inn?", "You set your hearth at %place%." },
    bard = { "A new hearth was chosen: %place%.", "The hearthstone was set at %place%, and that is home for now." } },
  standing = {
    chronicle = { "%name% is %tier% with %f% now.", "%f% count %name% as %tier%." },
    fireside = { "You're %tier% with %f% now.", "The %f% like you: %tier%." },
    bard = { "With %f% the hero now stands at %tier%.", "%f% raised a cup to the hero, who is %tier% with them now." } },
  holiday = {
    chronicle = { "%Hol% is on across Azeroth.", "The calendar marks %hol%." },
    fireside = { "%Hol% is on, in case you hadn't noticed.", "It's %hol%. Treat yourself." },
    bard = { "%Hol% rings across the land.", "The world keeps %hol%, and so does the hero." } },
  missed = {
    chronicle = { "%Who% has not been seen in %days% days.", "No word of %who% for %days% days." },
    fireside = { "You haven't seen %who% in %days% days. Maybe send a letter?", "%Who%? %Days% days now. Wonder how they're doing." },
    bard = { "%Days% days it has been since %who% walked beside the hero.", "The road misses %who%: %days% days." } },
  mirth = {
    chronicle = { "Also set down: %what%.", "A lighter note: %what%." },
    fireside = { "Oh, and %what%.", "Also, and I'm not making this up: %what%." },
    bard = { "And a lighter verse: %what%.", "In between the great deeds, there was this: %what%." } },
  closeDay = {
    chronicle = { "The day is not yet done, and neither is the record.", "Here the entry pauses, the ink still wet.", "More may follow; the page is left open." },
    fireside = { "Plenty of day left. Probably.", "That's the story so far. Kettle's on.", "And the day's not over yet, is it?" },
    bard = { "The verse waits for its next line.", "The song pauses, and does not end.", "Here the lute rests, but not for long." } },
  closeNight = {
    chronicle = { "It is late; the record advises sleep.", "The candle burns low over this entry." },
    fireside = { "Get some sleep, will you?", "It's very late. The innkeeper is giving you a look." },
    bard = { "Night deepens; even heroes dream.", "The hour is late, and the hero should rest." } },
  oldPage = {
    chronicle = { "From an older page, %ago%: %what%.", "The record recalls %ago%: %what%." },
    fireside = { "Remember %ago%? %What%.", "Funny to think, %ago%: %what%." },
    bard = { "An older verse returns, from %ago%: %what%.", "The song remembers %ago%, and how it went: %what%." } },
}

-- a short, lower-cased clause from a moment's text
local function clause(e)
  local s = strip(e and e.s or "")
  if s == "" then return nil end
  if #s > 110 then return nil end
  if not s:match("^%u%l") or s:match("^[A-Z][a-z]+ [A-Z]") then return s end -- keep names as they are
  return (s:gsub("^%u", string.lower))
end

function Ch.oldPage(j, seed)
  local events = j.events or {}
  local cut = now() - 3 * 86400
  local pool = {}
  for _, e in ipairs(events) do
    local t = n0(e.t)
    if t > 0 and t < cut and J.HIGHLIGHT and n0(J.HIGHLIGHT[e.k]) >= 5 and clause(e) then pool[#pool + 1] = e end
  end
  if #pool == 0 then return nil end
  local e = pool[hash(seed) % #pool + 1]
  local days = math.floor((now() - n0(e.t)) / 86400)
  local ago = days >= 365 and "a year ago and more" or days >= 60 and (say(math.floor(days / 30)) .. " months ago")
    or days >= 14 and (say(math.floor(days / 7)) .. " weeks ago") or (say(days) .. " days ago")
  local land = landOf(e)
  local what = clause(e)
  if land and not what:find(land, 1, true) then what = what .. ", in " .. land end
  return { ago = ago, what = what, What = capital(what), e = e }
end

Ch.oldToday = Ov.today
function Ch.today()
  local j = J.data()
  local since = D.sessionStart or 0
  local T, X = Ov.TODAY, Ch.TODAY
  local seed = "today" .. math.floor(since / 3600)
  local out = {}
  local function add(text) if type(text) == "string" and text ~= "" then out[#out + 1] = capital(text) end end
  local events, c, lands, landSeen = {}, {}, {}, {}
  local lo, hi
  for _, e in ipairs(j.events or {}) do
    if n0(e.t) >= since then
      events[#events + 1] = e
      c[e.k] = (c[e.k] or 0) + 1
      local zn = landOf(e)
      if zn and not landSeen[zn] then landSeen[zn] = true; lands[#lands + 1] = zn end
      if e.k == "level" then
        local l = n0(e.l)
        lo, hi = math.min(lo or l - 1, l - 1), math.max(hi or l, l)
      end
    end
  end
  local session = ns.stats and ns.stats.data()
  local totals = type(session) == "table" and type(session.totals) == "table" and session.totals or {}
  local levels = type(session) == "table" and type(session.levels) == "table" and session.levels or {}
  local secs = math.max(0, now() - since)
  local h = hourNow()
  local mood = h and ((h >= 5 and h < 9) and "dawn" or (h >= 9 and h < 17) and "day" or (h >= 17 and h < 22) and "dusk" or "night")
  local quests = n0(c.quest) + n0(c.chain) + n0(c.elite)
  local kills = n0(totals.kills)
  local busy = quests + kills + n0(c.level) > 0
  -- the opening: the hour, or now and then the day of the week
  local wd = weekday()
  if wd and busy and hash(seed .. "wd") % 3 == 0 then
    add(voiced(X.weekday, seed .. "wd", { day = wd, Day = wd }))
  elseif mood and (busy or mood == "night") then
    add(voiced(T[mood], seed .. "open"))
  end
  if secs >= 300 then
    local span = J.voice and J.voice.span and J.voice.span(secs) or (math.floor(secs / 60) .. " minutes")
    local where = list(lands)
    add(voiced(T.span, seed .. "span", { span = span, Span = capital(span), range = "",
      where = #lands == 1 and (", all of it in " .. lands[1]) or where and (", through " .. where) or "" }))
  end
  if hi and lo then
    if hi > lo + 1 then add(voiced(T.levels, seed .. "lv", { a = lo, b = hi }))
    else add(voiced(T.single, seed .. "lv", { b = hi })) end
  end
  local deeds = {}
  if quests > 0 then deeds[#deeds + 1] = count(quests, "quest") .. " finished" end
  if kills > 0 then deeds[#deeds + 1] = count(kills, "foe") .. " felled" end
  if #deeds > 0 then add(voiced(T.deeds, seed .. "deeds", { d = list(deeds) })) end
  -- the middle: one candidate per kind of thing that happened
  local picks = {}
  local function cand(pri, t, text) if type(text) == "string" and text ~= "" then picks[#picks + 1] = { pri = pri, t = n0(t), text = text } end end
  local by = {}
  for _, e in ipairs(events) do
    by[e.k] = by[e.k] or {}
    table.insert(by[e.k], e)
  end
  local function last(k) local l = by[k]; return l and l[#l] end
  local function withText(e)
    local w = type(e and e.with) == "string" and e.with or nil
    if not w then return "" end
    local names = {}
    for n in w:gmatch("[^,]+") do if #names < 3 then names[#names + 1] = nameText(n) end end
    return #names > 0 and (", with " .. list(names)) or ""
  end
  if by.dungeon or by.run then
    local e = last("dungeon") or last("run")
    local dn = type(e.who) == "string" and mid(e.who) or "a dungeon"
    cand(7, e.t, voiced(X.runs, seed .. "run", { dungeon = dn, Dungeon = capital(dn), with = withText(e) }))
  end
  if by.boss then
    local names, seen = {}, {}
    for _, e in ipairs(by.boss) do
      local n = type(e.who) == "string" and plain(e.who)
      if n and not seen[n] and #names < 3 then seen[n] = true; names[#names + 1] = n end
    end
    if #names > 0 then
      local b = list(names)
      if #by.boss > #names then b = b .. " and " .. count(#by.boss - #names, "other") end
      cand(9, last("boss").t, voiced(X.bosses, seed .. "boss", { bosses = b, Bosses = capital(b) }))
    end
  end
  do
    -- a quest or two by name: chain ends and elites first, else the latest
    local names, seen = {}, {}
    for _, k in ipairs({ "chain", "elite", "quest" }) do
      for i = #(by[k] or {}), 1, -1 do
        local e = by[k][i]
        local qn = type(e.d) == "string" and e.d:match("^Quest: (.+)$")
        if qn and not seen[qn] and #names < 2 then seen[qn] = true; names[#names + 1] = plain(qn) end
      end
    end
    if #names > 0 and quests >= 2 then
      local qn = list(names)
      local tq = 0
      for _, k in ipairs({ "chain", "elite", "quest" }) do if by[k] then tq = math.max(tq, n0(by[k][#by[k]].t)) end end
      cand((by.chain or by.elite) and 5 or 3, tq, voiced(#names > 1 and X.questNames or X.questName, seed .. "qn", { q = qn, Q = capital(qn) }))
    end
  end
  if by.death then
    local e = last("death")
    if type(e.who) == "string" and e.who ~= "" and not e.pvp then
      local w = mid(e.who)
      cand(3, e.t, voiced(X.killer, seed .. "kill", { who = w, Who = capital(w) }))
    end
  end
  if by.wipe then cand(5, last("wipe").t, voiced(X.wipes, seed .. "wipe", { w = times(#by.wipe), W = capital(times(#by.wipe)) })) end
  if by.rare and type(last("rare").who) == "string" then
    local w = plain(last("rare").who)
    cand(8, last("rare").t, voiced(X.rare, seed .. "rare", { who = w, Who = capital(w) }))
  end
  if by.zone then
    local e = last("zone")
    local land = landOf(e) or (type(e.who) == "string" and plain(e.who))
    if land then cand(7, e.t, voiced(X.newLand, seed .. "land", { land = land, Land = capital(land) })) end
  end
  if by.discover then
    local e = last("discover")
    local p = type(e.who) == "string" and plain(e.who)
    if p then
      local n = #by.discover
      cand(3, e.t, voiced(X.places, seed .. "places", { p = p, n = capital(say(n)), more = n > 1 and (" and " .. count(n - 1, "more")) or "" }))
    end
  end
  do
    local what = {}
    local tlast = 0
    if by.bg then
      local won, lost = 0, 0
      for _, e in ipairs(by.bg) do
        if type(e.d) == "string" and e.d:find("^Victory") then won = won + 1 elseif type(e.d) == "string" and e.d:find("^Defeat") then lost = lost + 1 end
        tlast = math.max(tlast, n0(e.t))
      end
      if won > 0 then what[#what + 1] = count(won, "battleground") .. " won" end
      if lost > 0 then what[#what + 1] = count(lost, "battleground") .. " lost" end
    end
    if by.duel then what[#what + 1] = count(#by.duel, "duel"); tlast = math.max(tlast, n0(last("duel").t)) end
    if by.pvp then what[#what + 1] = count(#by.pvp, "honorable fight"); tlast = math.max(tlast, n0(last("pvp").t)) end
    if #what > 0 then cand(6, tlast, voiced(X.pvp, seed .. "pvp", { what = list(what) })) end
  end
  if by.rez or by.raised then
    local e = last("rez") or last("raised")
    local who = type(e.who) == "string" and nameText(e.who)
    if who and e.k == "rez" then cand(6, e.t, voiced(X.rez, seed .. "rez", { who = who, Who = capital(who) }))
    elseif e.k == "rez" then cand(5, e.t, voiced(X.rezAnon, seed .. "rez")) end
  end
  if by.craft then
    local late = J.tales and J.tales.lateNight and J.tales.lateNight() and ", late into the night" or ""
    local smells = { "solder", "leather", "linen dust", "herbs", "copper", "flux" }
    cand(4, last("craft").t, voiced(X.craft, seed .. "craft", { late = late, smell = smells[hash(seed) % #smells + 1] }))
  end
  if by.skill or by.cap then
    local e = last("cap") or last("skill")
    local d, prof, n = type(e.d) == "string" and e.d or "", nil, nil
    if e.k == "skill" then prof, n = d:match("^(.-) (%d+)$")
    else
      local tier
      tier, prof = d:match("^(%a+) (.+)$")
      for v, word in pairs(type(D.TIERS) == "table" and D.TIERS or {}) do if word == tier then n = tostring(v) end end
    end
    if prof and n then cand(e.k == "cap" and 7 or 4, e.t, voiced(X.skill, seed .. "skill", { prof = plain(prof), Prof = capital(plain(prof)), n = n })) end
  end
  if by.auction or by.sold then
    local sold = by.sold and #by.sold or 0
    cand(3, (last("sold") or last("auction")).t, voiced(X.auction, seed .. "ah", {
      sold = sold > 0 and (", and buyers took " .. (sold == 1 and "a lot" or (say(sold) .. " lots")) .. " of your wares") or "" }))
  end
  if by.camp then
    local e = last("camp")
    cand(4, e.t, voiced(X.camp, seed .. "camp", { where = landOf(e) or "the wilds" }))
  end
  if by.abandon then
    local q = count(#by.abandon, "quest")
    cand(2, last("abandon").t, voiced(X.abandon, seed .. "ab", { q = q, Q = capital(q) }))
  end
  if by.mine or by.herb or by.skin or by.fish then
    local kinds, tl = {}, 0
    for _, k in ipairs({ { "mine", "ore" }, { "herb", "herbs" }, { "skin", "hides" }, { "fish", "fish" } }) do
      if by[k[1]] then kinds[#kinds + 1] = k[2]; tl = math.max(tl, n0(last(k[1]).t)) end
    end
    cand(2, tl, voiced(X.gather, seed .. "gather", { what = list(kinds) }))
  end
  if by.letter and type(last("letter").who) == "string" then
    local w = nameText(last("letter").who)
    cand(5, last("letter").t, voiced(X.letter, seed .. "letter", { who = w, Who = capital(w) }))
  end
  if by.roll then
    local e = last("roll")
    local what = type(e.d) == "string" and e.d:find("^Lost") and ("lost " .. plain(e.who) .. " to " .. (e.d:match("to (.+)$") or "another"))
      or type(e.d) == "string" and e.d:find("^Won") and ("won " .. plain(e.who))
      or n0(e.n) == 100 and ("a perfect hundred for " .. plain(e.who)) or n0(e.n) == 1 and ("a one, for " .. plain(e.who)) or nil
    if what then cand(4, e.t, voiced(X.roll, seed .. "roll", { what = what })) end
  end
  if by.broken then
    local item = type(last("broken").who) == "string" and plain(last("broken").who) or "armour"
    cand(3, last("broken").t, voiced(X.broken, seed .. "broken", { item = item, Item = capital(item) }))
  end
  if by.breath then cand(5, last("breath").t, voiced(X.breath, seed .. "breath")) end
  if by.talent then
    local e = last("talent")
    local what = n0(e.n) == 0 and "every point unlearned, ready to choose again" or n0(e.n) == 1 and ("the first point, in " .. plain(e.who))
      or n0(e.n) == 31 and ("thirty-one points in " .. plain(e.who)) or ("the deepest talent of its tree, " .. plain(e.who))
    cand(6, e.t, voiced(X.talent, seed .. "talent", { what = what }))
  end
  if by.title and type(last("title").n) == "string" then
    cand(6, last("title").t, voiced(X.title, seed .. "title", { what = plain(last("title").n) }))
  end
  if by.upgrade or by.loot then
    local e = last("loot") or last("upgrade")
    local what = clause(e)
    if what then cand(3, e.t, voiced(X.upgrade, seed .. "up", { what = what })) end
  end
  if by.pal or by.joined or by.party then
    local names, seen = {}, {}
    for _, k in ipairs({ "pal", "joined", "party" }) do
      for _, e in ipairs(by[k] or {}) do
        local n = type(e.who) == "string" and e.who or nil
        if n and not seen[n] and #names < 3 then seen[n] = true; names[#names + 1] = nameText(n) end
      end
    end
    if #names > 0 then cand(4, 0, voiced(X.pals, seed .. "pals", { who = list(names), Who = capital(list(names)) })) end
  end
  if by.mount then cand(9, last("mount").t, voiced(X.mount, seed .. "mount")) end
  if by.home and j.home then
    local p = plain(j.home)
    cand(4, last("home").t, voiced(X.home, seed .. "home", { place = p, Place = capital(p) }))
  end
  if by.standing then
    local e = last("standing")
    local tier = J.explore and J.explore.TIERS and J.explore.TIERS[n0(e.n)]
    if tier and type(e.who) == "string" and n0(e.n) >= 5 then cand(4, e.t, voiced(X.standing, seed .. "st", { tier = tier, f = plain(e.who) })) end
  end
  for _, k in ipairs({ "jubilee", "first", "milestone", "tame", "knack", "streak", "revenge", "rampage", "clutch", "record", "fellowship", "bond", "signed", "toast", "reunion",
    "crossing", "homecoming", "stand", "giant", "unbroken", "stride", "vigil", "ghostwalk", "reading", "beast",
    "wonder", "audience", "payback", "boon", "feast", "leap", "resumed" }) do
    if by[k] then
      local e = by[k][#by[k]]
      local s = strip(e.s or "")
      if s ~= "" and #s <= 140 then cand(J.HIGHLIGHT and n0(J.HIGHLIGHT[k]) or 4, e.t, s .. ".") end
    end
  end
  if by.mirth then
    local w = clause(last("mirth"))
    if w then cand(3, last("mirth").t, voiced(X.mirth, seed .. "mirth", { what = w })) end
  end
  if J.holidays and J.holidays.activeKey then
    local ok, key = pcall(J.holidays.activeKey)
    local ev = ok and key and J.holidays.EVENTS and J.holidays.EVENTS[key]
    if ev and ev.the then cand(4, 0, voiced(X.holiday, seed .. "hol", { hol = ev.the, Hol = capital(ev.the) })) end
  end
  if J.social and J.social.missed then
    local ok, m = pcall(J.social.missed)
    if ok and type(m) == "table" and m[1] and m[1].name then
      local w = nameText(m[1].name)
      cand(2, 0, voiced(X.missed, seed .. "miss", { who = w, Who = capital(w), days = n0(m[1].days), Days = n0(m[1].days) }))
    end
  end
  -- the strongest, with a jitter that turns over with the session, told in the order they happened
  for i, m in ipairs(picks) do m.score = m.pri + (hash(seed .. i .. m.text:sub(1, 12)) % 100) / 40 end
  table.sort(picks, function(a, b) return a.score > b.score end)
  local chosen = {}
  for i = 1, math.min(Ch.TODAY_MID, #picks) do chosen[i] = picks[i] end
  table.sort(chosen, function(a, b) if a.t ~= b.t then return a.t < b.t end return a.pri > b.pri end)
  for _, m in ipairs(chosen) do add(m.text) end
  local xp = 0
  for _, rec in pairs(levels) do xp = xp + n0(type(rec) == "table" and rec.xp) end
  if xp > 0 and #chosen < 3 then add(voiced(T.xp, seed .. "xp", { xp = ns.thousands(xp), Xp = ns.thousands(xp) })) end
  local function sum(t)
    local n = 0
    for _, v in pairs(type(t) == "table" and t or {}) do n = n + n0(v) end
    return n
  end
  local net = sum(totals.goldIn) - sum(totals.goldOut)
  if net >= 100 or net <= -100 then
    add(voiced(T.purse, seed .. "gold", { money = ns.money(math.abs(net)), way = net > 0 and "heavier" or "lighter" }))
  end
  local flights = n0(totals.flights)
  if flights > 0 then
    local fl = count(flights, "flight")
    add(voiced(T.flights, seed .. "fly", { flights = fl, Flights = capital(fl) }))
  end
  if n0(c.close) > 0 then
    local cl = count(c.close, "fight")
    add(voiced(T.close, seed .. "close", { close = cl, Close = capital(cl) }))
  end
  if n0(c.death) > 0 then
    add(voiced(T.fell, seed .. "fell", { times = times(c.death), Times = capital(times(c.death)) }))
  elseif secs >= 600 then
    add(voiced(T.clean, seed .. "clean"))
  end
  local recap = J.recap and (J.recap.lastRecap or J.recap.pendingRecap)
  if #out <= 3 and quests == 0 and not hi and recap and recap.sentence then
    out[#out + 1] = voiced(T.lastTime, seed .. "last", { recap = recap.sentence })
  elseif not busy and #chosen == 0 and #out <= 2 then
    add(voiced(T.young, seed .. "young"))
  else
    -- now and then, a line from the old pages; else a closing line
    local old = hash(seed .. "old") % 3 == 0 and Ch.oldPage(j, seed)
    if old then add(voiced(X.oldPage, seed .. "oldp", old))
    elseif #out >= 4 then add(voiced(mood == "night" and X.closeNight or X.closeDay, seed .. "close2")) end
  end
  return table.concat(out, " ")
end
Ov.today = Ch.today

----------------------------------------------------------------------------
-- The tale so far
----------------------------------------------------------------------------
Ch.TALE = {
  craft = {
    chronicle = { "At the workbench %name% has become %arank% of %prof%, at %n%.", "In %prof% the record shows a skill of %n%." },
    fireside = { "And your %prof% is up to %n%. Not bad at all.", "You've got %n% in %prof%. Those hands know a thing or two." },
    bard = { "The hero's skill in %prof% has climbed to %n%.", "Hammer or needle, pot or pick: in %prof% the hero has come as far as %n%." } },
  merchant = {
    chronicle = { "The auction house has made %name% %money% richer, all told.", "Trading has netted %name% %money%." },
    fireside = { "Your auction house dealings come out %money% ahead. A nose for a bargain.", "The auction house owes you %money%, roughly. You'd know." },
    bard = { "In the halls of trade the hero's purse grew by %money%.", "The auction house has made the hero %money% richer, and the coins sing about it." } },
  merchantLoss = {
    chronicle = { "The auction house has cost %name% %money% so far.", "Trading stands %money% short." },
    fireside = { "The auction house is %money% up on you. For now.", "Trading's been rough: %money% down. Lessons learned." },
    bard = { "The market has taken %money% from the hero, and will be asked for it back.", "The auction house has cost the hero %money% so far, and says it is sorry." } },
  warbound = {
    chronicle = { "On the battlefields %name% has won %won% and lost %lost%.", "The battlegrounds record %won% won." },
    fireside = { "Battlegrounds: %won% won, %lost% lost. The other side remembers you.", "You've won %won% on the battlefields. Loud ones, too." },
    bard = { "Upon the fields of war: %won% won, %lost% lost.", "The war-horns know the hero: %won% won." } },
  honor = {
    chronicle = { "%Hk% honorable kills stand to %name%'s name.", "The honor rolls count %hk% kills." },
    fireside = { "You've racked up %hk% honorable kills. Somebody's busy.", "%Hk% honorable kills. The other faction has noticed." },
    bard = { "%Hk% foes of the other banner have fallen to the hero.", "The rival banner counts %hk% losses to the hero." } },
  wilds = {
    chronicle = { "From the land %name% has gathered %what%.", "The wilds have given %name% %what%." },
    fireside = { "You've pulled %what% out of the ground and the water.", "Count it up: %what%. Your bags never stood a chance." },
    bard = { "The land gave the hero %what%.", "From hill and stream: %what%." } },
  camps = {
    chronicle = { "%Camps% campfires have warmed %name% along the way.", "The record counts %camps% camps." },
    fireside = { "You've sat by %camps% campfires. Each one a bit of peace.", "%Camps% campfires, and a few good stories at each." },
    bard = { "%Camps% fires burned beside the road for the hero.", "By %camps% fires the hero rested." } },
  miles = {
    chronicle = { "%name% has walked %miles% miles on foot.", "The trail counts %miles% miles walked." },
    fireside = { "That's %miles% miles on foot, by the way. Your boots want a word.", "You've walked %miles% miles. Feet hurt yet?" },
    bard = { "%Miles% miles have passed beneath the hero's boots.", "The road has run %miles% miles under the hero." } },
  places = {
    chronicle = { "%n% places have been found and set on the map.", "The map holds %n% places %name% found." },
    fireside = { "You've found %n% places on the map. Nosy, and proud of it.", "%N% places discovered. The cartographers send their thanks." },
    bard = { "%N% places the hero's feet first found.", "The map bears %n% of the hero's finds." } },
  mount = {
    chronicle = { "Since level %l% %name% has ridden a mount of their own.", "The first mount came at level %l%." },
    fireside = { "You've had your own mount since level %l%. Your feet are grateful.", "Riding since level %l%. Good times." },
    bard = { "Since level %l% the hero has ridden.", "At level %l% the hero took the saddle." } },
  mountNo = {
    chronicle = { "%name% still walks; no mount is yet recorded.", "No mount of their own yet: %name% goes on foot." },
    fireside = { "Still on foot, though. Saving up?", "No mount yet. Your boots are doing all the work." },
    bard = { "On foot the hero walks, the saddle still a dream.", "No steed yet, only the long road and two good legs." } },
  home = {
    chronicle = { "The hearthstone was set at %place%, and that is home for now.", "The hearthstone points to %place%." },
    fireside = { "Home's %place% these days.", "Your hearth's at %place%. Cozy?" },
    bard = { "The hero's hearth burns at %place%.", "Home is %place%, for now." } },
  best = {
    chronicle = { "Of all the moments in these pages, one stands out: %what%.", "If one moment is remembered, it will be this: %what%." },
    fireside = { "Best bit so far? Easy: %what%.", "The one you'll tell your friends about: %what%." },
    bard = { "Of every verse, this one rings loudest: %what%.", "Sing it again: %what%." } },
  now = {
    chronicle = { "These days the road runs through %land%.", "The latest pages are set in %land%." },
    fireside = { "These days you're mostly in %land%.", "You're knocking about %land% lately." },
    bard = { "Now the song is sung in %land%.", "In %land% the verse goes on." } },
  fellowship = {
    chronicle = { "With %band% %name% has shared the most of the road.", "%Band% is the fellowship of record." },
    fireside = { "And there's %band%, your little band. Where would you be without them?", "%Band%: your people." },
    bard = { "And %band% rode with the hero, banners high.", "Sing too of %band%, the hero's company." } },
  rares = {
    chronicle = { "%N% rare creatures have fallen to %name%, %who% among them.", "Rare creatures slain: %n%, with %who% the first of them." },
    fireside = { "You've bagged %n% rares. %Who% was the first. Lucky you.", "%N% rare kills, starting with %who%." },
    bard = { "%N% rare beasts met the hero; %who% was the first.", "From %who% on, %n% rare foes have fallen." } },
  dungeonsNamed = {
    chronicle = { "The halls of %dungeons% know the sound of %name%'s step.", "%Dungeons%: all entered, all survived." },
    fireside = { "You've been through %dungeons%. Bring snacks next time.", "%Dungeons%. Dark places, all of them." },
    bard = { "%Dungeons%: the deep places, sung one by one.", "Through %dungeons% the hero passed." } },
  closing = {
    chronicle = { "The record continues.", "More pages remain to be written.", "The tale is not finished; it is only begun." },
    fireside = { "And that's where we are. More to come.", "So that's the story so far. Stick around.", "Not bad, for now. Let's see what's next." },
    bard = { "And the song goes on.", "The verse is not yet ended.", "Turn the page, and listen." } },
}

local PROF_RANK = { { 300, "master" }, { 225, "artisan" }, { 150, "expert" }, { 75, "journeyman" }, { 0, "apprentice" } }
local function bestProfession()
  if not (ns.PROF_ORDER and ns.profSkill) then return nil end
  local best, bestN
  for _, key in ipairs(ns.PROF_ORDER) do
    local ok, s = pcall(ns.profSkill, key)
    s = ok and tonumber(s) or nil
    if s and s >= 50 and (not bestN or s > bestN) then
      local p = ns.P and ns.P[key]
      best, bestN = p and p.name or key, s
    end
  end
  if not best then return nil end
  local rank = "apprentice"
  for _, r in ipairs(PROF_RANK) do if bestN >= r[1] then rank = r[2]; break end end
  return plain(best), bestN, rank
end

Ch.oldTale = Ov.tale
local function daysText(j)
  local first
  for _, e in ipairs(j.events or {}) do if tonumber(e.t) then first = tonumber(e.t); break end end
  local d = first and math.floor((now() - first) / 86400) or 0
  if d <= 0 then return "only today", 0 end
  if d == 1 then return "a day", 1 end
  return (d <= 12 and say(d) or ns.thousands(d)) .. " days", d
end
function Ch.tale(j)
  j = j or J.data()
  local T, X = Ov.TALE, Ch.TALE
  -- the wording turns over once a day, so the tale doesn't read the same every visit
  local seed = "tale" .. tostring(#(j.events or {}) > 0 and j.events[1].t or 0) .. ":" .. math.floor(now() / 86400)
  local head = {}
  local function lead(text) if type(text) == "string" and text ~= "" then head[#head + 1] = capital(text) end end
  local start
  for _, e in ipairs(j.events or {}) do
    if e.k == "start" then start = landOf(e) or (type(e.s) == "string" and e.s:match("begins in (.+)$")); break end
  end
  start = start and strip(start) or "the wide world"
  local days, d = daysText(j)
  lead(voiced(d == 0 and T.beganToday or T.began, seed .. "b", { start = start, days = days, Days = capital(days) }))
  local lvl = J.level and J.level() or 1
  local lands = J.landCount and J.landCount(j) or 0
  if lvl >= 60 then lead(voiced(T.summit, seed .. "s"))
  elseif lvl > 1 or lands > 1 then lead(voiced(T.reach, seed .. "r", { l = lvl, lands = count(lands, "land") })) end
  local cands = {}
  local function cand(pri, order, text) if type(text) == "string" and text ~= "" then cands[#cands + 1] = { pri = pri, order = order, text = capital(text) } end end
  local st = ns.stats and ns.stats.data and ns.stats.data()
  local totals = type(st) == "table" and type(st.totals) == "table" and st.totals or {}
  local quests, deaths, runs, bosses = 0, 0, 0, 0
  for _, e in ipairs(j.events or {}) do
    if e.k == "quest" or e.k == "chain" or e.k == "elite" then quests = quests + 1
    elseif e.k == "death" then deaths = deaths + 1
    elseif e.k == "dungeon" then runs = runs + 1
    elseif e.k == "boss" then bosses = bosses + 1 end
  end
  quests = math.max(quests, n0(totals.quests))
  deaths = math.max(deaths, n0(j.deaths), n0(totals.deaths))
  runs = math.max(runs, n0(totals.dungeons))
  bosses = math.max(bosses, n0(totals.bosses))
  local kills = n0(totals.kills)
  if quests + kills > 0 then
    local q, f = count(quests, "quest"), count(kills, "foe")
    cand(6, 3, voiced(quests == 0 and T.workF or kills > 0 and T.work or T.workQ, seed .. "w", { q = q, Q = capital(q), f = f }))
  end
  if runs > 0 then
    local r = times(runs)
    if bosses > 0 then
      local b = count(bosses, "boss", "bosses")
      cand(5 + runs / 5, 4, voiced(T.deep, seed .. "d", { runs = r, Runs = capital(r), bosses = b, Bosses = capital(b) }))
    else
      cand(4, 4, voiced(T.deepNoBoss, seed .. "d", { runs = r, Runs = capital(r) }))
    end
  end
  if deaths > 0 then
    local nem = D.nemeses and D.nemeses()[1]
    if nem and nem.n >= 2 then
      local who = plain(nem.name)
      cand(5.5, 8, voiced(T.falls, seed .. "f", { times = times(deaths), Times = capital(times(deaths)), nem = who, Nem = capital(who) }))
    else
      cand(4, 8, voiced(T.fallsPlain, seed .. "f", { times = times(deaths), Times = capital(times(deaths)) }))
    end
  elseif lvl >= 5 then
    cand(5, 8, voiced(T.unbroken, seed .. "u"))
  end
  local bestPal, bestSecs
  for name, rec in pairs(type(j.pals) == "table" and j.pals or {}) do
    local s = type(rec) == "table" and n0(rec.seconds) or 0
    if s >= 300 and (not bestSecs or s > bestSecs) and not (J.isForgotten and J.isForgotten(name)) then bestPal, bestSecs = name, s end
  end
  if bestPal then
    local who = nameText(bestPal)
    local time = J.voice and J.voice.span and J.voice.span(bestSecs) or (math.floor(bestSecs / 60) .. " minutes")
    cand(5, 7, voiced(T.friend, seed .. "p", { pal = who, Pal = who, time = time, Time = capital(time) }))
  elseif lvl >= 10 then
    cand(3, 7, voiced(T.alone, seed .. "a"))
  end
  local known
  local ep = J.voice and J.voice.epithet and J.voice.epithet(j)
  if type(ep) == "string" and ep ~= "" and lvl >= 10 then known = capital(voiced(T.known, seed .. "k", { ep = ep, Ep = capital(ep) })) end
  local tal = j.tally or {}
  local prof, skill, rank = bestProfession()
  if prof then cand(3 + skill / 100, 6, voiced(X.craft, seed .. "craft", { prof = prof, Prof = capital(prof), n = skill, rank = rank,
    arank = (rank:match("^[aeiou]") and "an " or "a ") .. rank })) end
  if ns.auctionMarket and ns.auctionMarket.record then
    local ok, r = pcall(ns.auctionMarket.record)
    local p = ok and type(r) == "table" and n0(r.profit) or 0
    if p >= 10000 then cand(4, 7, voiced(X.merchant, seed .. "ah", { money = ns.money(p) }))
    elseif p <= -10000 then cand(3, 7, voiced(X.merchantLoss, seed .. "ah", { money = ns.money(-p) })) end
  end
  local won, lost = n0(tal.bgWon), n0(tal.bgLost)
  if won + lost >= 2 then cand(4 + won / 5, 5, voiced(X.warbound, seed .. "bg", { won = count(won, "battle"), lost = count(lost, "battle") })) end
  local hk = n0(tal.honor)
  if hk >= 10 then cand(3 + hk / 100, 5, voiced(X.honor, seed .. "hk", { hk = ns.thousands(hk), Hk = ns.thousands(hk) })) end
  if J.wilds and J.wilds.count then
    local parts = {}
    for _, k in ipairs({ { "mining", "vein" }, { "herbalism", "herb" }, { "skinning", "hide" }, { "fishing", "catch", "catches" } }) do
      local n = n0(J.wilds.count(k[1]))
      if n >= 10 then parts[#parts + 1] = count(n, k[2], k[3]) end
    end
    if #parts > 0 then cand(3, 6, voiced(X.wilds, seed .. "wild", { what = list(parts) })) end
  end
  if J.honours and J.honours.earned then
    local ok, list0 = pcall(J.honours.earned, j)
    local nt = ok and type(list0) == "table" and #list0 or 0
    if nt >= 3 then cand(2.5 + nt / 10, 9, voiced(X.titles, seed .. "titles", { n = say(nt), N = capital(say(nt)) })) end
  end
  local letters = type(j.mtally) == "table" and n0(j.mtally.letters) or 0
  if letters >= 3 then cand(2.5, 7, voiced(X.letters, seed .. "letters", { n = say(letters), N = capital(say(letters)) })) end
  if type(j.standing) == "table" and J.explore and J.explore.TIERS then
    local bestF, bestT
    for f, tier in pairs(j.standing) do
      tier = n0(tier)
      if tier >= 6 and (not bestT or tier > bestT or (tier == bestT and tostring(f) < tostring(bestF))) then bestF, bestT = f, tier end
    end
    if bestF then cand(2.5 + bestT / 4, 7, voiced(X.standing, seed .. "stand", { f = plain(bestF), tier = J.explore.TIERS[bestT] })) end
  end
  if lvl >= 20 and ns.talentPath then
    local ok, p = pcall(ns.talentPath)
    if ok and type(p) == "table" and p.key ~= "custom" and type(p.spec) == "string" and p.spec ~= "" then
      cand(2, 3, voiced(X.path, seed .. "path", { spec = plain(p.spec) }))
    end
  end
  local camps = n0(tal.camps)
  if camps >= 3 then cand(3, 6, voiced(X.camps, seed .. "camp", { camps = say(camps), Camps = capital(say(camps)) })) end
  local miles = math.floor(n0(j.walked) / 1760)
  if miles >= 3 then cand(2.5 + miles / 50, 2, voiced(X.miles, seed .. "mi", { miles = ns.thousands(miles), Miles = ns.thousands(miles) })) end
  if J.explore and J.explore.placeCount then
    local ok, n = pcall(J.explore.placeCount)
    n = ok and n0(n) or 0
    if n >= 5 then cand(2.5, 2, voiced(X.places, seed .. "pl", { n = say(n), N = capital(say(n)) })) end
  end
  local lvl = J.level and J.level() or 1
  local mountAt
  for _, e in ipairs(j.events or {}) do if e.k == "mount" then mountAt = n0(e.l); break end end
  if mountAt and mountAt > 0 then cand(3, 3, voiced(X.mount, seed .. "mt", { l = mountAt }))
  elseif lvl >= 42 then cand(3, 3, voiced(X.mountNo, seed .. "mt")) end
  if type(j.home) == "string" and j.home ~= "" then
    local p = plain(j.home)
    cand(1.5, 8, voiced(X.home, seed .. "home", { place = p, Place = capital(p) }))
  end
  -- the greatest moment: the weightiest of the whole book, newest on a tie
  local best, bestW
  for _, e in ipairs(j.events or {}) do
    local w = J.HIGHLIGHT and n0(J.HIGHLIGHT[e.k]) or 0
    if w >= 7 and clause(e) and (not bestW or w >= bestW) then best, bestW = e, w end
  end
  if best then
    local what = clause(best)
    local land = landOf(best)
    if land and not what:find(land, 1, true) then what = what .. ", in " .. land end
    cand(3.5, 9, voiced(X.best, seed .. "best", { what = what }))
  end
  -- named dungeons
  do
    local names, seen = {}, {}
    for _, e in ipairs(j.events or {}) do
      if e.k == "dungeon" and type(e.who) == "string" and not seen[e.who] then seen[e.who] = true; names[#names + 1] = mid(e.who) end
    end
    if #names >= 2 then
      local shown = {}
      for i = math.max(1, #names - 2), #names do shown[#shown + 1] = names[i] end
      local d = list(shown)
      cand(3, 4, voiced(X.dungeonsNamed, seed .. "dn", { dungeons = d, Dungeons = capital(d) }))
    end
  end
  do
    local n, firstRare = 0, nil
    for _, e in ipairs(j.events or {}) do
      if e.k == "rare" then n = n + 1; firstRare = firstRare or (type(e.who) == "string" and plain(e.who)) end
    end
    if n >= 2 and firstRare then cand(3, 5, voiced(X.rares, seed .. "rare", { n = say(n), N = capital(say(n)), who = firstRare, Who = capital(firstRare) })) end
  end
  if type(j.fellowships) == "table" and J.social and J.social.fellowshipName then
    local bestG, bestKey, bestSecs
    for key, g in pairs(j.fellowships) do
      if type(g) == "table" and g.formed then
        local s = 0
        for _, v in pairs(type(g.zones) == "table" and g.zones or {}) do s = s + n0(v) end
        if not bestSecs or s > bestSecs then bestG, bestKey, bestSecs = g, key, s end
      end
    end
    if bestG then
      local ok, name = pcall(J.social.fellowshipName, bestG, bestKey)
      if ok and type(name) == "string" and name ~= "" then
        cand(4.5, 7, voiced(X.fellowship, seed .. "band", { band = name, Band = capital(name) }))
      end
    end
  end
  do
    local lastLand
    for i = #(j.events or {}), 1, -1 do
      lastLand = landOf(j.events[i])
      if lastLand then break end
    end
    if lastLand and lvl >= 6 then cand(2, 10, voiced(X.now, seed .. "now", { land = lastLand })) end
  end
  -- the strongest body lines, a daily jitter, then put in the telling's order
  for i, c in ipairs(cands) do c.score = c.pri + (hash(seed .. i .. c.text:sub(1, 10)) % 100) / 30 end
  table.sort(cands, function(a, b) return a.score > b.score end)
  local chosen = {}
  for i = 1, math.min(Ch.TALE_BODY, #cands) do chosen[i] = cands[i] end
  table.sort(chosen, function(a, b) if a.order ~= b.order then return a.order < b.order end return a.score > b.score end)
  local out = {}
  for _, h in ipairs(head) do out[#out + 1] = h end
  for _, c in ipairs(chosen) do out[#out + 1] = c.text end
  if known then out[#out + 1] = known
  elseif #out >= 4 then out[#out + 1] = voiced(X.closing, seed .. "close") end
  return table.concat(out, " ")
end
Ov.tale = function(j)
  local ok, text = pcall(Ch.tale, j)
  if ok and type(text) == "string" and text ~= "" then return text end
  Ch.lastError = not ok and tostring(text) or Ch.lastError
  return Ch.oldTale(j)
end

----------------------------------------------------------------------------
-- The recap
----------------------------------------------------------------------------
Ch.RECAP = {
  opening = {
    chronicle = { "Last time in the chronicle", "As the record last stood", "The previous entry, in brief", "When last the record was kept" },
    fireside = { "Last time on your journey", "Previously, in your story", "When last we left you", "Right, where were we" },
    bard = { "When last the song was sung", "The verse, as it last ran", "Hear again the last verse", "Before the song paused" } },
  subject = { chronicle = { "%name%" }, fireside = { "you" }, bard = { "the hero" } },
  ending = {
    chronicle = { "The last page left %name% in %land%.", "The record broke off in %land%.", "The entry closed in %land%." },
    fireside = { "You left off in %land%.", "Last we saw you, you were in %land%.", "You logged off somewhere in %land%. Remember?" },
    bard = { "The song fell quiet in %land%.", "In %land% the verse paused.", "%Land% held the hero when the music stopped." } },
  endingCamp = {
    chronicle = { "%name% made camp in %land% at the end of it.", "The last entry finds %name% by a fire in %land%." },
    fireside = { "You ended it by a campfire in %land%. Good choice.", "Last thing you did: sat by a fire in %land%." },
    bard = { "The verse ended by a fire in %land%.", "In %land% the fire burned low as the song paused." } },
}
local function verbBits(s, summary)
  local bits = {}
  if #summary.lands > 0 then
    local shown = {}
    for i = 1, math.min(3, #summary.lands) do shown[i] = summary.lands[i] end
    if #summary.lands > 3 then shown[#shown + 1] = count(#summary.lands - 3, "other land") end
    bits[#bits + 1] = "walked " .. list(shown)
  end
  if summary.lo and summary.hi and summary.hi > summary.lo then bits[#bits + 1] = "rose from level " .. summary.lo .. " to " .. summary.hi end
  if #summary.bosses > 0 then bits[#bits + 1] = "brought down " .. list(summary.bosses) end
  if summary.quests > 0 then bits[#bits + 1] = "finished " .. count(summary.quests, "quest") end
  if summary.deaths > 0 then bits[#bits + 1] = "fell " .. times(summary.deaths) end
  return bits
end
function Ch.recapVoice(r, s)
  if type(r) ~= "table" or type(s) ~= "table" then return r end
  local summary = { lands = {}, bosses = {}, quests = 0, deaths = 0 }
  local landSeen, pals, palSeen = {}, {}, {}
  local lastLand, lastCamp
  for _, e in ipairs(s.events) do
    local land = landOf(e)
    if land then
      lastLand = land
      if not landSeen[land] then landSeen[land] = true; summary.lands[#summary.lands + 1] = land end
    end
    if e.k == "quest" or e.k == "chain" or e.k == "elite" then summary.quests = summary.quests + 1 end
    if e.k == "death" then summary.deaths = summary.deaths + 1 end
    if e.k == "boss" and type(e.who) == "string" and #summary.bosses < 2 then summary.bosses[#summary.bosses + 1] = plain(e.who) end
    if type(e.with) == "string" then
      for n in e.with:gmatch("[^,]+") do if not palSeen[n] and #pals < 2 then palSeen[n] = true; pals[#pals + 1] = nameText(n) end end
    end
    local l = tonumber(e.l)
    if l then summary.lo, summary.hi = math.min(summary.lo or l, l), math.max(summary.hi or l, l) end
    lastCamp = e.k == "camp" and e or (e.k ~= "camp" and n0(e.t) > n0(lastCamp and lastCamp.t) + 1800 and nil or lastCamp)
  end
  local seed = "recap" .. tostring(s.to)
  local bits = verbBits(s, summary)
  if #bits == 0 then return r end
  local who = voiced(Ch.RECAP.subject, seed .. "who")
  local sentence = capital(who .. " " .. list(bits)) .. (#pals > 0 and (", with " .. list(pals) .. " alongside") or "") .. "."
  r.opening = voiced(Ch.RECAP.opening, seed .. "open")
  r.sentence = sentence
  if lastLand then
    r.ending = voiced(lastCamp and Ch.RECAP.endingCamp or Ch.RECAP.ending, seed .. "end", { land = lastLand, Land = capital(lastLand) })
  end
  return r
end
do
  local Lr = J.recap
  if Lr and Lr.recap and not Lr.voicedRecap then
    Lr.voicedRecap = true
    local recap = Lr.recap
    Lr.recap = function(j)
      local r = recap(j)
      if not r then return r end
      local ok, out = pcall(function() return Ch.recapVoice(r, Lr.lastSession(j)) end)
      if not ok then Ch.lastError = tostring(out) end
      return r
    end
    -- the chat line and the card carry the ending too
    local show = Lr.showRecap
    Lr.showRecap = function()
      local r = Lr.pendingRecap
      if r and r.ending and not r.endingJoined then
        r.endingJoined = true
        local sentence = r.sentence
        r.sentence = sentence .. " " .. r.ending
        show()
        r.sentence = sentence
        return
      end
      return show()
    end
  end
end

----------------------------------------------------------------------------
-- Chapter titles
----------------------------------------------------------------------------
Ch.TITLES = {
  boss = { chronicle = { "In which %who% falls", "In which %who% is brought down", "Of the fall of %who%" },
    fireside = { "The one where %who% goes down", "The one with %who%", "That time you beat %who%" },
    bard = { "The fall of %who%", "A song for %who%'s ending", "%Who% laid low" } },
  rare = { chronicle = { "In which %who% is found", "In which a rare beast is met" },
    fireside = { "The one where you found %who%", "%Who%, of all things" },
    bard = { "The hunt for %who%", "%Who%, seldom seen" } },
  nemesis = { chronicle = { "In which %who% has the last word", "Of %who%, and a grudge" },
    fireside = { "The one where %who% kept winning", "You versus %who%" },
    bard = { "The shadow of %who%", "A grudge against %who%" } },
  dungeon = { chronicle = { "In which %name% goes below", "Into %who%" },
    fireside = { "The one in %who%", "Down into %who%" },
    bard = { "The deeps of %who%", "A descent into %who%" } },
  mount = { chronicle = { "In which %name% rides", "Of the first mount" },
    fireside = { "The one where you got your mount", "Hooves, at last" },
    bard = { "The first ride", "Saddle and song" } },
  fellowship = { chronicle = { "In which a fellowship is formed", "Of %who%" },
    fireside = { "The one where the band came together", "Meeting %who%" },
    bard = { "The forming of %who%", "A fellowship sung" } },
  newLand = { chronicle = { "In which the road leads to %who%", "Of the coming to %who%" },
    fireside = { "The one where you reached %who%", "Hello, %who%" },
    bard = { "The road to %who%", "%Who% awaits" } },
  death = { chronicle = { "In which %name% falls and rises", "Of a hard road" },
    fireside = { "The one where it went wrong", "A rough patch" },
    bard = { "A verse of falling", "The hero stumbles" } },
  pvp = { chronicle = { "In which steel meets steel", "Of the fields of war" },
    fireside = { "The one with the battlegrounds", "Picking fights with real people" },
    bard = { "The war-horns", "A song of the battlefield" } },
  craft = { chronicle = { "In which the workbench is kept busy", "Of hammer and needle" },
    fireside = { "The one at the workbench", "Making things" },
    bard = { "A verse of the forge", "The bench and the flame" } },
  camp = { chronicle = { "In which a fire is lit", "Of rest by the road" },
    fireside = { "The one by the campfire", "Feet up, finally" },
    bard = { "A fire on the road", "The quiet verse" } },
  talent = { chronicle = { "In which a path is chosen", "Of %who%" },
    fireside = { "The one where you picked your talents", "%Who%" },
    bard = { "The path of %who%", "A gift chosen" } },
  quests = { chronicle = { "In which many tasks are done", "Of errands and promises", "In which %name% keeps busy" },
    fireside = { "The busy one", "So many errands", "The one with all the quests" },
    bard = { "A verse of labours", "Promises kept", "The working song" } },
  land = { chronicle = { "In %who%", "Of days in %who%", "In which %name% stays in %who%" },
    fireside = { "The %who% one", "Still in %who%", "Knocking about %who%" },
    bard = { "Songs of %who%", "The %who% verse", "Under the skies of %who%" } },
  quiet = { chronicle = { "In which little happens", "A quiet chapter" },
    fireside = { "The quiet one", "Not much to report" },
    bard = { "A soft verse", "The quiet song" } },
  current = { chronicle = { "In which the ink is still wet", "The page being written" },
    fireside = { "The one you're in right now", "Still happening" },
    bard = { "The verse now sung", "This very song" } },
}
function J.chapterTitle(l, events, current)
  events = type(events) == "table" and events or {}
  local T = Ch.TITLES
  local seed = "ctitle" .. tostring(l)
  -- each kind turns one line per level (Vo.tell), so two neighbouring "In Westfall" chapters read differently
  local function t(kind, who)
    who = who and mid(who) or nil
    local vars = { who = who or "", Who = capital(who or "") }
    if J.voice and J.voice.tell then
      local text = J.voice.tell(T[kind], "ctitle" .. kind, l, vars)
      if text then return text end
    end
    return voiced(T[kind], seed .. kind, vars)
  end
  local by, n = {}, 0
  for _, e in ipairs(events) do
    by[e.k] = by[e.k] or {}
    table.insert(by[e.k], e)
    if e.k ~= "level" and e.k ~= "start" then n = n + 1 end
  end
  if current and n < 4 then return t("current") end
  local function first(k) return by[k] and by[k][1] end
  local b = first("boss")
  if b and type(b.who) == "string" then return t("boss", b.who) end
  if first("mount") then return t("mount") end
  local r = first("rare")
  if r and type(r.who) == "string" then return t("rare", r.who) end
  -- a foe that killed you twice in the chapter
  local deaths, foe = {}, nil
  for _, e in ipairs(by.death or {}) do
    if type(e.who) == "string" then
      deaths[e.who] = (deaths[e.who] or 0) + 1
      if deaths[e.who] >= 2 then foe = e.who end
    end
  end
  if foe then return t("nemesis", foe) end
  local f = first("fellowship")
  if f and type(f.with) == "string" and J.social and J.social.fellowshipName then
    local g = type(J.data().fellowships) == "table" and J.data().fellowships[f.with]
    local ok, name = pcall(J.social.fellowshipName, type(g) == "table" and g or {}, f.with)
    if ok and type(name) == "string" and name ~= "" then return t("fellowship", name) end
  end
  local d = first("dungeon")
  if d and type(d.who) == "string" then return t("dungeon", d.who) end
  local tl = first("talent")
  if tl and type(tl.who) == "string" and n0(tl.n) >= 1 then return t("talent", tl.who) end
  if by.bg or by.pvp or by.duel then return t("pvp") end
  local z = first("zone")
  local zl = landOf(z) or (z and type(z.who) == "string" and z.who)
  if zl then return t("newLand", zl) end
  if (by.death and #by.death >= 3) then return t("death") end
  if by.camp then return t("camp") end
  if by.craft or by.cap or by.skill then return t("craft") end
  local q = #(by.quest or {}) + #(by.chain or {})
  if q >= 8 and hash(seed) % 2 == 0 then return t("quests") end
  local land
  for _, e in ipairs(events) do land = land or landOf(e) end
  if land then return t("land", land) end
  if q >= 3 then return t("quests") end
  return t("quiet")
end
Ch.chapterTitle = J.chapterTitle

function ns.journeyChronicleDebugLines()
  return { "journey chronicle: " .. (Ch.lastError and ("last error " .. Ch.lastError) or "ok") }
end
