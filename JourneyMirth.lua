-- JourneyMirth.lua: the lighter side of the journal (J.mirth, Mi; after JourneyOverview.lua).
--   mirth   a small funny moment, now and then, while you go about your day: a still minute, a swim,
--           the inn, the city, the small hours, your ghost walk, your class, the land's weather, or one
--           of your own emotes (/dance, /chicken, /flex, /sleep, /train, /cheer). Rare on purpose:
--           Mi.CHANCE per quiet minute, Mi.GAP between two, Mi.DAY_MAX a day. journey.mirth =
--           { n, last, day, dayN, used = { [line key] = true } } (a line is told once until the pool runs dry).
--   More titles (Vo.TRAITS epithets and new traits: nightowl, jester, survivor, camper, skyfarer,
--   socialite, rarehunter, graveyard), funnier and more death lines (first death, milestone deaths,
--   died again within minutes, a critter, in town, in the water, falls with no killer), more quest
--   lines (QL.LINES, QL.SITUATIONS, QL.GIVE_UP) and the Quest Log page's margin notes (Mi.margin),
--   fellowship deed milestones (quests, bosses, runs, falls, wipes together: Mi.BAND_DEEDS) and more
--   storybook lines for the chapters and the Overview.
-- ASCII, our own wording, every handler pcall'd.
local _, ns = ...
local Q = ns.quests
local J = ns.journey
if not J then return end
local function try(...) return Q.try(...) end

local Mi = {}
J.mirth = Mi

Mi.TICK = 60        -- seconds between two looks for a funny moment
Mi.CHANCE = 90      -- one quiet minute in this many writes one
Mi.GAP = 7200       -- at least this long between two
Mi.DAY_MAX = 2      -- and at most this many a day
Mi.STILL = 300      -- standing this long in one spot counts as standing still
Mi.EMOTE_CHANCE = 3 -- one of your own emotes in this many is written down (once a day per kind)

J.ICON.mirth = "INV_Misc_Toy_07"

local function plain(s) return Q.plain(tostring(s or "")) end
local function now() return J.now() end
local function n0(v) return tonumber(v) or 0 end
local function hashOf(s)
  if J.voice and J.voice.hashOf then return J.voice.hashOf(s) end
  local h = 0
  s = tostring(s or "")
  for i = 1, #s do h = (h * 31 + s:byte(i)) % 2147483647 end
  return h
end
local function zone()
  local _, land = J.here()
  return plain(land or J.zoneName() or "the wilds")
end
local function hour(t)
  if J.voice and J.voice.hourOf then return J.voice.hourOf(t or now()) end
  local ok, d = pcall(date, "*t", t or now())
  return ok and type(d) == "table" and d.hour or nil
end
-- A line whose %vars% are all known, starting where the seed points and passing an opening
-- (first word) one of the last six moments of that kind already used.
local function choose(list, seed, vars, kind)
  local ok = {}
  for _, line in ipairs(list or {}) do
    local good = true
    for key in line:gmatch("%%(%w+)%%") do if vars[key] == nil or vars[key] == "" then good = false; break end end
    if good then ok[#ok + 1] = line end
  end
  if #ok == 0 then return nil end
  return J.fresh(ok, seed, kind or "mirth", vars)
end
local function append(to, lines) for _, l in ipairs(lines) do to[#to + 1] = l end end
-- Adds lines to voiced pools: pools[slot][voice] gets each list.
local function addVoiced(pools, new)
  if type(pools) ~= "table" then return end
  for slot, voices in pairs(new) do
    pools[slot] = pools[slot] or {}
    for voice, list in pairs(voices) do
      pools[slot][voice] = pools[slot][voice] or {}
      append(pools[slot][voice], list)
    end
  end
end

----------------------------------------------------------------------------
-- The funny moments
----------------------------------------------------------------------------
Mi.LINES = {
  any = {
    "Spent ten minutes in %zone% deciding whether a rock was a rock or a very still kobold. It was a rock",
    "A squirrel in %zone% stared at you for a long, uncomfortable moment. You blinked first",
    "Tripped over absolutely nothing in %zone%, then looked around to see if anyone noticed",
    "Found a perfectly good boot by the road in %zone%. Just the one",
    "Waved at a friendly face in %zone%. It was a mailbox",
    "Got thoroughly lost in %zone% and decided to call it exploring",
    "Opened your bags in %zone% and found three things you don't remember picking up",
    "Argued with a signpost in %zone%. The signpost won",
    "Sneezed at exactly the wrong moment in %zone%. Everything within forty yards heard it",
    "A crow followed you across %zone% for a mile and said nothing. Ominous",
    "Ate a ration in %zone% that was older than some of the locals",
    "Discovered in %zone% that your cloak had been on inside out all day",
    "Tried to pet a critter in %zone%. It had opinions about that",
    "Struck a heroic pose on a hilltop in %zone%. Nobody saw. Probably",
    "Was overtaken on the road in %zone% by a very determined turtle",
    "Hummed a tune in %zone% that stayed stuck in your head for the rest of the day",
    "Picked a flower in %zone% for nobody in particular",
    "Got a pebble in your boot in %zone% and walked funny for an hour",
    "Wondered, in %zone%, who keeps lighting all the candles in these caves",
    "A chicken in %zone% looked at you as if it knew something",
    "Found a copper on the road in %zone% and spent the next mile looking for another",
    "Lost a staring contest with a sheep in %zone%",
    "Stepped in something in %zone%. The journal will leave it there",
    "Read every notice on a board in %zone%, including the one about a lost goat",
    "Stood at a crossroads in %zone% for ages, then went the wrong way anyway",
    "Got halfway up a hill in %zone% before forgetting why. You never did remember",
    "Neatly stepped around a puddle in %zone%, and straight into the next one",
    "Swore a bush in %zone% moved. It did. It was a druid",
    "Paused in %zone% to wonder where all these bears keep coming from",
    "Practised a battle cry in %zone%. A bird left",
    "Got the hiccups in %zone% at the worst possible moment",
    "A butterfly landed on your helmet in %zone% and stayed for an entire fight",
    "Tried to whistle in %zone% and produced a sound no one should hear",
    "Spent a happy minute in %zone% kicking a pine cone along the road",
    "Gave a passing traveller in %zone% a nod so dignified it surprised you both",
    "Counted your money in %zone%, twice, hoping it would be more the second time",
    "Tried to read a map upside down in %zone%, which explains a great deal",
    "Was briefly convinced in %zone% that you'd left the stove on at the inn",
    "Found a very nice stick in %zone%. Kept it. Obviously",
    "Saluted a guard in %zone%. The guard did not salute back. Rude",
    "Wrote 'was here' on a rock in %zone%. The rock seemed unimpressed",
    "Heard your stomach growl in %zone% loud enough to pull a wolf",
  },
  swim = {
    "Swam across the water in %zone% with great style, then forgot which shore you wanted",
    "Went for a swim in %zone% and swallowed a fair amount of it",
    "Was sure something brushed your foot in the water of %zone%. You did not look down",
    "Floated on your back in %zone% for a while. The quests could wait",
    "Climbed out of the water in %zone% with a small fish in your boot",
    "Doggy-paddled through %zone% in full armour. Heroically. Slowly",
  },
  mounted = {
    "Your mount stopped to eat a flower in %zone% and would not be hurried",
    "Galloped across %zone% at full speed, then got off to pick up a single copper",
    "Your mount sneezed on a quest giver in %zone%. Nobody mentioned it",
    "Rode a full circle around %zone% looking for the road you were already on",
    "Your mount gave you a look in %zone% that said 'again?'",
  },
  inn = {
    "Ordered 'the usual' at the inn in %zone%. The innkeeper had never seen you before",
    "Lost a game of cards at the inn in %zone% to someone who was very clearly cheating",
    "Sang along at the inn in %zone%. Badly, with feeling",
    "Dozed off in a chair at the inn in %zone% and woke with a moustache drawn on",
    "Tried the inn's mystery stew in %zone%. The mystery remains unsolved",
    "Told a tall tale at the inn in %zone%. It got taller with every round",
  },
  city = {
    "Got lost in %zone% looking for the bank. Again",
    "Stood in %zone% for ages watching people jump on the mailbox",
    "Was asked the way in %zone% and confidently gave the wrong directions",
    "Window-shopped in %zone% for gear you can't wear yet",
    "Spotted someone in %zone% wearing the exact same outfit. Awkward",
    "Fed the pigeons in %zone%. They told their friends",
  },
  night = {
    "Made a wish in %zone% in the small hours. It was for better loot",
    "Heard something howl in the dark of %zone% and decided it was the wind",
    "Long past midnight in %zone%, you started talking to your weapon. It's a good listener",
    "Yawned so hard in %zone% in the small hours that you missed a whole fight",
  },
  still = {
    "Stood so still in %zone% that a bird considered nesting on your head",
    "Didn't move for five whole minutes in %zone%. A passing critter took you for a statue",
    "Stood about in %zone% so long the locals started using you to give directions",
    "Gazed into the middle distance in %zone% for a while. Very mysterious. Very heroic",
  },
  ghost = {
    "Walked back to your body as a ghost in %zone% and briefly considered staying see-through",
    "Tried to scare a squirrel as a ghost in %zone%. It did not care",
    "Floated through %zone% as a spirit, enjoying the view and the total lack of danger",
    "Your ghost took the scenic route across %zone%",
  },
  Snow = { "Tried to make a snow angel in %zone% and got stuck", "Got snow down the back of your armour in %zone%. It stayed there",
    "Breathed out in the cold of %zone% and pretended to be a dragon" },
  Desert = { "Found sand in places sand should never be, all thanks to %zone%", "Saw an oasis shimmer in %zone%. It was another rock",
    "Wrung a cupful of sweat out of your boots in %zone%" },
  Dark = { "Jumped at your own shadow in %zone%. Twice", "Heard whispers in the gloom of %zone% and whispered back. They stopped",
    "Lit a torch in %zone% and immediately wished you hadn't seen what was there" },
  Forest = { "Walked straight into a low branch in %zone%. The tree wins this round", "Hugged a tree in %zone%. It seemed like the thing to do",
    "Got a leaf stuck to your forehead in %zone% and wore it for an hour before anyone said" },
  Plains = { "Chased a runaway hat across the open fields of %zone%", "Lay down in the long grass of %zone% for a minute and forgot what you were doing",
    "Raced a hare across %zone% and lost with dignity" },
  Swamp = { "Lost a boot in the mud of %zone%, then found someone else's", "Was bitten by every insect %zone% has to offer, in alphabetical order",
    "Stepped in something in %zone%. It stepped back",
    "Swatted a mosquito in %zone% the size of a small dog" },
  Coast = { "Got splashed by a wave in %zone% exactly as you said 'what a lovely day'", "Built a sandcastle in %zone%. A crab moved in",
    "Chased a seagull along the shore of %zone% for no good reason",
    "Got sand in your boots in %zone%. It will be there forever" },
  WARRIOR = { "Charged a training dummy in %zone% that turned out to be a farmer. Apologies were made",
    "Shouted a battle shout at nothing in particular in %zone%. Felt great",
    "Hit a tree in %zone% just to keep your rage up. The tree had done nothing" },
  PALADIN = { "Polished your armour in %zone% until it blinded a passing gnoll", "Put up a bubble in %zone% out of pure habit. Nothing was there",
    "Gave a very long speech about the Light in %zone%. To a cow" },
  HUNTER = { "Your pet ran off after a butterfly in %zone% and came back very pleased with itself",
    "Gave a squirrel in %zone% a name. Didn't tame it. Thought about it", "Fed your pet in %zone% and it looked at you as if you'd short-changed it" },
  ROGUE = { "Snuck past a guard in %zone% who was asleep anyway", "Picked your own pocket in %zone%, just to stay in practice",
    "Stealthed through %zone% for an hour and realised there was nobody to hide from" },
  PRIEST = { "Blessed a sandwich in %zone%. It was an excellent sandwich", "Healed a scratch on a stranger in %zone% who hadn't asked",
    "Shielded yourself in %zone% against a falling leaf" },
  SHAMAN = { "Dropped a totem in %zone% and forgot to pick it up. It'll be fine", "Asked the spirits of %zone% for advice. They said 'left'",
    "Called the lightning in %zone% to light a pipe. Overdid it" },
  MAGE = { "Conjured water in %zone% and somehow made it fizzy", "Turned a hostile chicken into a sheep in %zone%, just to see",
    "Blinked into %zone% facing the wrong way" },
  WARLOCK = { "Your demon complained the whole way across %zone%", "Used a soul shard as a paperweight in %zone%. It whispered",
    "Summoned your minion in %zone% purely to hold your bags" },
  DRUID = { "Turned into a bear in %zone% purely to scratch your back on a tree", "Spent a minute as a cat in %zone% knocking things off a table",
    "Rooted a rabbit in %zone% to have a word with it" },
}
Mi.EMOTES = {
  dance = { "Danced in %zone% with more enthusiasm than talent", "Broke into a dance in %zone%. A nearby critter joined in, sort of",
    "Danced like nobody was watching in %zone%. Somebody was watching" },
  chicken = { "Did your best chicken in %zone%. A real chicken was unimpressed", "Flapped your arms and clucked in %zone%. Bold choice",
    "Clucked at a guard in %zone%. The guard wrote something down" },
  flex = { "Flexed in %zone%. The mountains were unmoved", "Showed %zone% your muscles. %zone% has seen bigger",
    "Flexed at a passing adventurer in %zone%. They flexed back. Draw" },
  sleep = { "Took a quick nap on the side of the road in %zone%", "Curled up for forty winks in %zone%, armour and all",
    "Fell asleep mid-sentence in %zone%. The sentence was about sleep" },
  train = { "Made train noises in %zone%. Choo choo. Nobody knows why", "Did the train in %zone%, for reasons lost to history",
    "Choo-chooed through %zone% with great conviction" },
  cheer = { "Cheered loudly in %zone% at nothing much. Good for morale", "Gave %zone% a rousing cheer. %zone% did not cheer back",
    "Cheered so loudly in %zone% that a bird fell off a branch" },
}
local EMOTE_WORDS = { dance = "dance", chicken = "chicken", flex = "flex", sleep = "sleep", train = "train", cheer = "cheer" }

local function journal()
  local j = J.data()
  if type(j.mirth) ~= "table" then j.mirth = { n = 0, used = {} } end
  if type(j.mirth.used) ~= "table" then j.mirth.used = {} end
  return j, j.mirth
end
-- The next line of a pool not told yet (the pool starts over when every line is used).
local function fresh(pool, key, seed, vars)
  local _, m = journal()
  local ok = {}
  for i, line in ipairs(pool) do
    if not m.used[key .. ":" .. i] then ok[#ok + 1] = i end
  end
  if #ok == 0 then
    for i in ipairs(pool) do m.used[key .. ":" .. i] = nil; ok[#ok + 1] = i end
  end
  local i = ok[hashOf(seed) % #ok + 1]
  m.used[key .. ":" .. i] = true
  return J.fill(pool[i], vars)
end

local function classToken()
  local _, token = try(UnitClass, "player")
  return type(token) == "string" and token or nil
end
local function climate(z)
  local St = J.story
  return St and St.CLIMATE and St.CLIMATE[z] or nil
end
local still = { at = nil, x = nil, y = nil }
-- What is going on now: situations with lines, strongest first.
function Mi.situations()
  local out = {}
  local z = zone()
  local hol = Mi.holiday and Mi.holiday()
  if hol then out[#out + 1] = hol end
  if try(UnitIsGhost, "player") then out[#out + 1] = "ghost" end
  if try(IsSwimming) then out[#out + 1] = "swim" end
  if try(IsMounted) and not try(UnitOnTaxi, "player") then out[#out + 1] = "mounted" end
  local c = climate(z)
  if try(IsResting) then out[#out + 1] = c == "City" and "city" or "inn" end
  if still.at and now() - still.at >= Mi.STILL then out[#out + 1] = "still" end
  local h = hour()
  if h and h < 5 then out[#out + 1] = "night" end
  if c and Mi.LINES[c] then out[#out + 1] = c end
  local cls = classToken()
  if cls and Mi.LINES[cls] then out[#out + 1] = cls end
  return out
end

-- Writes a funny moment now (the scenarios call it with a situation; nil = what fits).
function Mi.trigger(sit)
  local j, m = journal()
  local z = zone()
  local t = now()
  if not sit then
    local list = Mi.situations()
    -- two times in three the moment fits what you're doing; else any of the general ones
    if #list > 0 and hashOf("mirth" .. t) % 3 ~= 0 then sit = list[hashOf("sit" .. t) % #list + 1] end
  end
  local pool = Mi.LINES[sit or "any"] or Mi.LINES.any
  local text = fresh(pool, sit or "any", z .. t .. n0(m.n), { zone = z })
  m.n = n0(m.n) + 1
  m.last = t
  local day = math.floor(t / 86400)
  if m.day ~= day then m.day, m.dayN = day, 0 end
  m.dayN = n0(m.dayN) + 1
  return J.add("mirth", text, "A funny thing happened", { n = sit or "any" })
end

local function allowed(t)
  local _, m = journal()
  if m.last and t - n0(m.last) < Mi.GAP then return false end
  local day = math.floor(t / 86400)
  if m.day == day and n0(m.dayN) >= Mi.DAY_MAX then return false end
  return true
end
local function quiet()
  if try(InCombatLockdown) or try(UnitAffectingCombat, "player") then return false end
  if try(UnitOnTaxi, "player") then return false end
  if J.inInstance and J.inInstance() then return false end
  if try(UnitIsDeadOrGhost, "player") and not try(UnitIsGhost, "player") then return false end
  return true
end
-- a roll from the clock, so a /reload doesn't reroll the same minute
Mi.roll = function(n) return hashOf("mirthroll" .. math.floor(now() / 60)) % n + 1 end
-- still.at = when you arrived at this spot (within 0.2% of the map): Mi.STILL seconds there is standing still
local function tick()
  local _, _, map, x, y = J.here()
  if map and x and y then
    if not (still.map == map and still.x and math.abs(still.x - x) < 0.002 and math.abs(still.y - y) < 0.002) then
      still.map, still.x, still.y, still.at = map, x, y, now()
    end
  end
  if not quiet() or not allowed(now()) then return end
  if Mi.roll(Mi.CHANCE) == 1 then Mi.trigger() end
end
-- still.at = when you arrived at this spot: standing there Mi.STILL seconds is standing still
Mi.stillSince = function() return still.at end

-- Your own emotes: CHAT_MSG_TEXT_EMOTE from you ("You dance.").
local emoteDay = {}
function Mi.emote(text, sender)
  if type(text) ~= "string" then return end
  local me = try(UnitName, "player")
  if not me or not sender or plain(sender):match("^(%S+)") ~= plain(me):match("^(%S+)") then return end
  local low = text:lower()
  local kind
  for k, word in pairs(EMOTE_WORDS) do if low:find(word, 1, true) then kind = k; break end end
  if not kind then return end
  local day = math.floor(now() / 86400)
  if emoteDay[kind] == day then return end
  if Mi.roll(Mi.EMOTE_CHANCE) ~= 1 then return end
  emoteDay[kind] = day
  local z = zone()
  return J.add("mirth", fresh(Mi.EMOTES[kind], "emote" .. kind, z .. now(), { zone = z }), "A funny thing happened", { n = "emote" })
end

----------------------------------------------------------------------------
-- Special moments: full bags, stepping away, /played, the time of year
----------------------------------------------------------------------------
Mi.SPECIAL = {
  bags = { "Tried to pick up one more thing in %zone%. Your bags said no, firmly",
    "Ran out of bag space in %zone% and stood there deciding which rock to throw away",
    "Your bags gave up in %zone%. Somewhere in there is a grey item from level three",
    "Full bags in %zone%. You considered wearing the loot instead",
    "Bags full in %zone%. A wiser hero would visit a vendor. You kept looting",
    "Every bag full in %zone%, and a perfectly good linen shirt left lying in the grass" },
  afk = { "Left your body standing in the road in %zone% and went to make tea",
    "Stepped away from the keyboard in %zone%. A squirrel watched over you",
    "Went quiet in %zone%. Passers-by assumed you were meditating",
    "Stood perfectly still in %zone% for a while. The locals started using you as a landmark",
    "Wandered off for a snack, leaving your hero to stare into the middle distance of %zone%",
    "Left your hero in %zone% to guard an empty patch of road. It was very well guarded" },
  played = { "%days% of your life now spent in Azeroth, says /played. Nobody tell your family",
    "/played says %days%. You checked twice. It still says %days%",
    "Asked the game how long you've played: %days%. The game didn't judge. Much",
    "%days% played. Somewhere, a pile of laundry has been waiting that long too",
    "%days% on /played. That is a lot of corpse runs, and you regret none of them" },
  questlog = { "Tried to take one more quest in %zone%. The quest log said no. The quest log is full",
    "Your quest log burst at the seams in %zone%. Time to finish something, or forget something",
    "Nodded along to a quest giver in %zone%, then found there was no room to write it down",
    "A quest giver in %zone% offered work. Your quest log offered a polite refusal" },
  broke = { "Reached for your purse in %zone% and found it lighter than your hopes",
    "Tried to pay in %zone% and came up short. The merchant's smile went thin",
    "Not enough coin in %zone%. You counted it twice; it didn't grow",
    "Discovered in %zone% that adventuring is cheaper in theory than in practice" },
  tipsy = { "Had a few too many in %zone%. The road has started leaning to the left",
    "Felt the drink in %zone%. Everyone suddenly looked very friendly",
    "Enjoyed the local brew in %zone% a little too thoroughly. The map is spinning",
    "Raised one cup too many in %zone% and tried to mount a fence post" },
}
Mi.HOLIDAY = {
  winter = { "Hung a sock on a signpost in %zone%. Winter Veil is coming, probably",
    "Hummed a winter song all the way across %zone%, badly", "Threw a snowball at a stranger in %zone%. They threw one back",
    "Wished a guard in %zone% a merry Winter Veil. The guard did not blink" },
  hallow = { "Wore a bucket on your head in %zone% and called it a costume",
    "Knocked on a door in %zone% for treats. A murloc answered",
    "Carved a face into a pumpkin in %zone%. It looked a bit like the spirit healer" },
  love = { "Handed a flower to a stranger in %zone%. They looked deeply confused",
    "Wrote a love poem to your mount in %zone%. It rhymed, mostly" },
  fools = { "Told a guard in %zone% their shoelace was undone. They don't have shoelaces",
    "Swapped two signposts round in %zone%. Pure chaos", "Hid a whoopee cushion on a bench in %zone%. Classic" },
}
Mi.PLAYED_DAYS = { 1, 2, 3, 5, 7, 10, 14, 20, 30, 50, 75, 100 }
-- month and day now (the scenarios replace it)
Mi.today = function()
  local ok, d = pcall(date, "*t")
  if ok and type(d) == "table" then return d.month, d.day end
end
-- "winter", "hallow", "love", "fools" or nil
function Mi.holiday()
  local mo, d = Mi.today()
  mo, d = tonumber(mo), tonumber(d)
  if not mo or not d then return nil end
  if (mo == 12 and d >= 15) or (mo == 1 and d <= 2) then return "winter" end
  if (mo == 10 and d >= 18) or (mo == 11 and d == 1) then return "hallow" end
  if mo == 2 and d >= 13 and d <= 15 then return "love" end
  if mo == 4 and d == 1 then return "fools" end
end
for k, v in pairs(Mi.HOLIDAY) do Mi.LINES[k] = v end

-- A special moment: once a day each, never in combat, not within 10 minutes of another funny one.
function Mi.special(kind, vars, force)
  local _, m = journal()
  local t = now()
  local day = math.floor(t / 86400)
  if type(m.specialDay) ~= "table" then m.specialDay = {} end
  if not force then
    if m.specialDay[kind] == day then return end
    if try(InCombatLockdown) then return end
    if m.last and t - n0(m.last) < 600 then return end
  end
  m.specialDay[kind] = day
  local z = zone()
  vars = vars or {}
  vars.zone = vars.zone or z
  local text = fresh(Mi.SPECIAL[kind], "sp" .. kind, z .. t, vars)
  m.n = n0(m.n) + 1
  m.last = t
  return J.add("mirth", text, "A funny thing happened", { n = kind })
end
function Mi.errorMessage(a1, a2)
  local msg = type(a2) == "string" and a2 or a1
  if type(msg) ~= "string" then return end
  local low = msg:lower()
  if msg == ERR_INV_FULL or low:find("inventory is full", 1, true) then return Mi.special("bags") end
  if msg == ERR_QUEST_LOG_FULL or low:find("quest log is full", 1, true) then return Mi.special("questlog") end
  if msg == ERR_NOT_ENOUGH_MONEY or low:find("enough money", 1, true) then return Mi.special("broke") end
end
-- "You feel drunk." / "You feel completely smashed." (the client's DRUNK_MESSAGE_SELF3/4, English fallback)
function Mi.system(msg)
  if type(msg) ~= "string" then return end
  local low = msg:lower()
  if msg == DRUNK_MESSAGE_SELF3 or msg == DRUNK_MESSAGE_SELF4 or low:find("you feel drunk", 1, true)
    or low:find("completely smashed", 1, true) then
    return Mi.special("tipsy")
  end
end
function Mi.flags(unit)
  if unit ~= nil and unit ~= "player" then return end
  if not try(UnitIsAFK, "player") then return end
  if J.inInstance and J.inInstance() then return end
  return Mi.special("afk")
end
-- /played: a line when it passes 1, 2, 3, 5... days (the first reading only notes where you are)
function Mi.played(total)
  total = tonumber(total)
  if not total then return end
  local _, m = journal()
  local days = total / 86400
  local passed = 0
  for _, d in ipairs(Mi.PLAYED_DAYS) do if days >= d then passed = d end end
  if m.played == nil then m.played = passed; return end
  if passed <= n0(m.played) then return end
  m.played = passed
  local say = J.lore and J.lore.say
  local words = (say and say(passed) or tostring(passed)) .. (passed == 1 and " day" or " days")
  return Mi.special("played", { days = words }, true)
end

----------------------------------------------------------------------------
-- Titles: more epithets for every trait, and new traits
----------------------------------------------------------------------------
local Vo = J.voice
if Vo and Vo.TRAITS then
  local MORE = {
    wanderer = { "Map-Wearer", "the Footloose", "Boots-of-Many-Roads", "the Signpost-Reader", "Never-Home" },
    unbroken = { "the Careful", "Spirit-Healer's Stranger", "the Unscathed", "Not-Yet-Dead" },
    undaunted = { "Graveyard Regular", "the Frequently Deceased", "Corpse-Runner", "Spirit-Healer's Favourite", "Up-Again" },
    friend = { "the Well-Met", "Everybody's Mate", "the Party Animal", "Never-Alone", "the Good Sort" },
    lone = { "the Quiet One", "No-Party", "the Self-Sufficient", "Solo-and-Proud" },
    gatherer = { "Herb-Sniffer", "Ore-Botherer", "the Bag-Filler", "Pick-and-Sickle", "the Forager" },
    angler = { "Bait-Wiggler", "the Wet-Booted", "Lord of the Lake", "the One That Got Away" },
    artisan = { "the Tinkerer", "Busy-Hands", "the Workbench Hero", "Anvil-Friend" },
    merchant = { "the Haggler", "Buy-Low-Sell-High", "the Auctioneer", "Coin-Purse" },
    delver = { "Torch-Bearer", "the Spelunker", "Boss-Botherer", "Dark-Eyed" },
    warbound = { "the Battle-Scarred", "Honour-Bound", "the Bannered", "Sword-for-Hire" },
    dutiful = { "the Errand-Runner", "Notice-Board's Delight", "the Helpful", "Always-Says-Yes" },
    restless = { "the Distractible", "Ooh-Shiny", "the Undecided", "Changes-Her-Mind" },
    newcomer = { "the Wide-Eyed", "the Green", "Just-Arrived", "Still-Learning" },
  }
  -- "Changes-Her-Mind" would guess a pronoun: keep titles neutral
  MORE.restless[4] = "Changes-Their-Mind"
  for key, list in pairs(MORE) do
    if Vo.TRAITS[key] then append(Vo.TRAITS[key].epithets, list) end
  end
  local NEW = {
    nightowl = { epithets = { "the Night Owl", "Moon-Walker", "Candle-Burner", "the Sleepless", "Up-Too-Late" },
      aside = { chronicle = { "As ever, much of it happened by night." }, fireside = { "And as usual, most of this was well past bedtime." },
        bard = { "The late hours, those old friends, kept the hero company." } } },
    jester = { epithets = { "the Jester", "the Ridiculous", "Trips-Over-Nothing", "the Comic Relief", "Pebble-in-Boot" },
      aside = { chronicle = { "Even here, a little foolishness found its way into the record." },
        fireside = { "And of course, something daft happened. It always does with you." },
        bard = { "A jester's note crept into the song, as it always does." } } },
    survivor = { epithets = { "the Survivor", "Hair's-Breadth", "the Barely-Standing", "Last-Sliver", "Close-Shave" },
      aside = { chronicle = { "Once more, %name% walked the very edge and did not fall." },
        fireside = { "Close calls again. You do like to cut it fine." }, bard = { "Again it came down to a sliver of health, and again the hero stood." } } },
    camper = { epithets = { "the Camper", "Fire-Keeper", "Sleeps-Under-Stars", "the Bedroll", "Kindling-Carrier" },
      aside = { chronicle = { "The campfires of this chapter were many." }, fireside = { "And the campfires, of course. Always the campfires." },
        bard = { "Sparks rose from many a fire along the way." } } },
    skyfarer = { epithets = { "the Skyfarer", "Gryphon-Rider", "Frequent Flyer", "Cloud-Hopper", "the Air-Mile Hero" },
      aside = { chronicle = { "Much of the road was travelled by air." }, fireside = { "You spent half of this in the sky, as usual." },
        bard = { "On borrowed wings the hero crossed the land again." } } },
    socialite = { epithets = { "the Sociable", "Name-Rememberer", "Knows-Everyone", "the Friendly Face", "Waves-Back" },
      aside = { chronicle = { "New names joined the record, as they tend to." }, fireside = { "And more people to remember. You collect them." },
        bard = { "And faces, many faces, filled the verse." } } },
    rarehunter = { epithets = { "Rare-Hunter", "the Lucky", "Finder-of-Rare-Things", "the Silver-Dragon Slayer" },
      aside = { chronicle = { "A rare quarry crossed the path again." }, fireside = { "Another rare one. You have a nose for them." },
        bard = { "Rare beasts came to the hero like moths to a flame." } } },
  }
  for key, t in pairs(NEW) do Vo.TRAITS[key] = Vo.TRAITS[key] or t end
  local cache = { v = -1 }
  local function counts(j)
    local v = J.version or 0
    if cache.v == v and cache.j == j then return cache end
    local c = { night = 0, total = 0, mirth = 0, rare = 0, people = 0 }
    for _, e in ipairs(j.events or {}) do
      c.total = c.total + 1
      local h = tonumber(e.t) and hour(e.t)
      if h and h < 5 then c.night = c.night + 1 end
      if e.k == "mirth" then c.mirth = c.mirth + 1 end
      if e.k == "rare" then c.rare = c.rare + 1 end
    end
    for _ in pairs(type(j.people) == "table" and j.people or {}) do c.people = c.people + 1 end
    c.v, c.j = v, j
    cache = c
    return c
  end
  local baseTraits = Vo.traits
  function Vo.traits(j)
    j = j or J.data()
    local out = baseTraits(j)
    local ok, err = pcall(function()
      local c = counts(j)
      local tally = type(j.tally) == "table" and j.tally or {}
      local function add(key, score) if score > 0 then out[#out + 1] = { key, score } end end
      add("nightowl", (c.total >= 40 and c.night >= 15 and c.night / c.total >= 0.3) and (c.night / c.total) * 4 or 0)
      add("jester", c.mirth >= 3 and c.mirth / 2 or 0)
      add("survivor", n0(j.closeCalls) >= 5 and n0(j.closeCalls) / 4 or 0)
      add("camper", n0(tally.camps) >= 10 and n0(tally.camps) / 10 or 0)
      local st = ns.stats and ns.stats.data and select(2, ns.stats.data())
      local flights = st and st.totals and n0(st.totals.flights) or 0
      add("skyfarer", flights >= 25 and flights / 25 or 0)
      add("socialite", c.people >= 15 and c.people / 15 or 0)
      add("rarehunter", c.rare >= 3 and c.rare / 2 or 0)
      -- the newcomer gives way to any real trait
      if #out > 1 then
        for i = #out, 1, -1 do if out[i][1] == "newcomer" then table.remove(out, i) end end
      end
      table.sort(out, function(a, b) return a[2] > b[2] end)
    end)
    if not ok then Mi.lastError = tostring(err) end
    return out
  end
end

----------------------------------------------------------------------------
-- Deaths: more of them, and funnier
----------------------------------------------------------------------------
Mi.DEATH = {
  first = { "Died for the first time, to %killer% in %zone%. Welcome to the club; the spirit healer will see you now",
    "The first death of the journey: %killer%, in %zone%. Everyone remembers their first",
    "Met the spirit healer for the first time, thanks to %killer% in %zone%. Lovely wings",
    "Your first death, in %zone%. The graveyard was quieter than you'd imagined",
    "Died for the very first time in %zone%. It won't be the last, but it's the one you'll remember" },
  milestone = { "Death number %n%, courtesy of %killer% in %zone%. The spirit healer has started saving you a seat",
    "The %nth% death: %killer% in %zone%. The graveyard keeper waves now", "%N% deaths. %killer% in %zone% made it a round number",
    "Your %nth% fall, in %zone%. Somewhere, a spirit healer is putting the kettle on",
    "Death number %n% in %zone%. At this point you should be getting a loyalty discount",
    "The %nth% trip to the graveyard, in %zone%. You could do the walk back blindfolded",
    "%N% deaths and counting, the latest in %zone%. The journal has stopped looking surprised" },
  again = { "Died again in %zone%, %mins% after the last time. %killer% had been waiting",
    "Back from the dead for %mins%, then %killer% in %zone% sent you straight back",
    "%killer% in %zone%, %mins% after the last fall. The corpse run had barely cooled",
    "Ran back to your body, stood up, and met %killer% again in %zone%. %Mins% of freedom" },
  critter = { "Killed by %killer% in %zone%. Yes. A critter. The journal is sworn to secrecy",
    "Was defeated by %killer% in %zone%, which is a sentence nobody should have to write",
    "%killer% in %zone% claimed a hero today. The critters will sing of it",
    "%killer% in %zone% has your name on its very small list now" },
  town = { "Died to %killer% in the middle of %zone%, with the guards watching. Awkward",
    "Fell to %killer% in %zone%, within sight of the inn. So close to a nice sit-down",
    "Died to %killer% in %zone%, and a passing merchant tutted",
    "Fell to %killer% in the streets of %zone%. Someone will be telling that story at the inn" },
  water = { "Fell to %killer% in the waters of %zone%. Fighting while swimming is not your strength",
    "%killer% got you in the water of %zone%. It's their home ground, to be fair",
    "Went under to %killer% in %zone%. Next time, fight on dry land",
    "%killer% dragged you down in the water of %zone%. Glub" },
  funny = { "%killer% won in %zone%. You'd like it noted that you were winning, briefly",
    "Lost to %killer% in %zone%. In your defence, there was a pebble in your boot",
    "%killer% in %zone% has a story to tell the others tonight, and it's about you",
    "Died to %killer% in %zone% mid-sentence. The sentence was 'I've got this'",
    "Fell to %killer% in %zone%. The plan was good. The execution was not",
    "%killer% in %zone% sent you to the spirit healer with a spring in their step",
    "Lay face down in %zone% for a while, thinking about what %killer% did",
    "%killer% in %zone%: one, you: nil. The rematch is pencilled in",
    "Went down to %killer% in %zone% and called it a strategic rest",
    "Was flattened by %killer% in %zone%. Your armour has a new dent shaped like a lesson",
    "Lost a fair fight to %killer% in %zone%. Well, fair-ish",
    "%killer% in %zone% got the last word. It was a rude word",
    "Was sent to the graveyard by %killer% in %zone%. The graveyard sent you straight back",
    "Died to %killer% in %zone% while reaching for a potion. It was in the other bag",
    "%killer% in %zone% caught you looking at the map. Never look at the map",
    "Underestimated %killer% in %zone%. Just the once. Well, this once" },
  fall = { "Discovered gravity in %zone%. Gravity won", "Took the quick way down in %zone%. Too quick",
    "Misjudged a ledge in %zone%. The ground did not misjudge you", "Stepped off something high in %zone% with great confidence and no plan",
    "Found the bottom of a cliff in %zone% the fast way", "Died in %zone% and the journal isn't sure how. Neither are you",
    "Tried to jump down in %zone% and land like a hero. Landed like a sack of potatoes" },
  drown = { "Forgot to breathe in the water of %zone%", "Swam a little too far in %zone% and ran out of air",
    "Went looking for something on the bottom in %zone% and stayed there" },
}
local MILESTONE_DEATHS = { [10] = true, [25] = true, [50] = true, [100] = true, [150] = true, [200] = true, [250] = true, [500] = true }
local ORD = { "first", "second", "third", "fourth", "fifth", "sixth", "seventh", "eighth", "ninth", "tenth" }
local function ordinal(n)
  if ORD[n] then return ORD[n] end
  local s = tostring(n)
  local last, last2 = n % 10, n % 100
  local suffix = (last2 >= 11 and last2 <= 13) and "th" or (last == 1 and "st" or last == 2 and "nd" or last == 3 and "rd" or "th")
  return s .. suffix
end
local function words(n) return J.lore and J.lore.say and J.lore.say(n) or tostring(n) end
local function lastDeathBefore(t)
  local events = J.data().events
  for i = #events, 1, -1 do
    local e = events[i]
    if e.k == "death" and tonumber(e.t) and tonumber(e.t) <= t then return e end
  end
end
-- (pool, vars) or nil: the first death and milestones always; the rest some of the time.
function Mi.deathSituation(who, pvp)
  local j = J.data()
  local n = n0(j.deaths)
  local z = zone()
  local vars = { killer = who, zone = z, n = tostring(n), N = tostring(n), nth = ordinal(n) }
  if pvp then return nil end -- another player's kill keeps its own line, with who they were
  if n == 1 then return "first", vars end
  if MILESTONE_DEATHS[n] then return "milestone", vars end
  local t = now()
  local last = lastDeathBefore(t)
  if who and last and tonumber(last.t) and t - tonumber(last.t) <= 300 and t - tonumber(last.t) >= 20 then
    local mins = math.max(1, math.floor((t - tonumber(last.t)) / 60 + 0.5))
    vars.mins = mins == 1 and "a minute" or (words(mins) .. " minutes")
    vars.Mins = (vars.mins:gsub("^%l", string.upper))
    return "again", vars
  end
  if who then
    local kind = try(ns.creatureType, "target")
    local tname = plain(try(ns.unitName, "target") or "")
    if kind == "Critter" and tname == who then return "critter", vars end
    if try(IsSwimming) then return "water", vars end
    if try(IsResting) then return "town", vars end
    return nil, vars
  end
  if try(IsSwimming) then return "drown", vars end
  -- no foe to blame is often a fall, but not always: half the time the plain line stays
  if hashOf("fall" .. n .. t) % 2 == 0 then return "fall", vars end
  return nil, vars
end
do
  local baseRetell = J.retell
  function J.retell(kind, text, extra)
    if kind == "death" and not (extra and extra.prep) then
      extra = extra or {}
      local who = type(extra.who) == "string" and extra.who ~= "" and plain(extra.who) or nil
      local ok, sit, vars = pcall(Mi.deathSituation, who, extra.pvp)
      if ok and not extra.pvp and (sit == "first" or sit == "milestone") then
        local told = choose(Mi.DEATH[sit], (who or "") .. sit .. n0(J.data().deaths), vars, "death")
        if told then Mi.lastDeath = sit; return told end
      end
      local told = baseRetell and baseRetell(kind, text, extra)
      if told then return told end
      if ok and sit then
        local line = choose(Mi.DEATH[sit], (who or "") .. sit .. now(), vars, "death")
        if line then Mi.lastDeath = sit; return line end
      end
      -- a killer and no situation: a funny line one time in three
      if ok and who and not extra.pvp and vars and hashOf("funnydeath" .. who .. now()) % 3 == 0 then
        local line = choose(Mi.DEATH.funny, who .. "funny" .. now(), vars, "death")
        if line then Mi.lastDeath = "funny"; return line end
      end
      return nil
    end
    return baseRetell and baseRetell(kind, text, extra)
  end
end
-- More lines for JourneyStory's death situations.
if J.story and J.story.DEATH_SIT then
  local more = {
    weakling = { "%killer% in %zone% will be telling this one for years", "Beaten by %killer% in %zone%. Let's say you slipped",
      "%killer% in %zone% punched well above its weight, and you were the weight" },
    elite = { "%killer% in %zone% had a gold dragon on its portrait. You had optimism", "Tried to solo %killer% in %zone%. Bold. Wrong",
      "%killer% in %zone% didn't even look winded" },
    freshLevel = { "Level %lvl% for about a minute. %killer% in %zone% saw to that", "The ding was still echoing when %killer% got you in %zone%" },
    badDay = { "Death number %n% today, %killer% in %zone%. Maybe have a sit-down", "%killer% in %zone%: the %nth% today. Is somebody keeping count?" },
    dungeon = { "%killer% caught you in %zone% while you were looking at the loot", "Fell to %killer% in %zone%; the healer swears they were on it" },
    party = { "Fell to %killer% in %zone%. The party will be bringing this up for a while",
      "%killer% in %zone% got you while the party was busy looting" },
    night = { "%killer% got you in %zone% at an hour when honest heroes sleep" },
  }
  for sit, lines in pairs(more) do
    if J.story.DEATH_SIT[sit] then append(J.story.DEATH_SIT[sit], lines) end
  end
end

----------------------------------------------------------------------------
-- Quests: more lines, situations and give-ups, and the Quest Log's margin notes
----------------------------------------------------------------------------
local QL = J.questLines
if QL and QL.LINES then
  local more = {
    wanted = { "Took down %target% in %zone%. The poster's drawing was not a good likeness",
      "Collected on %target%. %giver% counted the coins slowly, as if hoping you'd leave" },
    slay = { "Met %target% in %zone% and settled it the old-fashioned way", "%target% had a bad day in %zone%, and you were it" },
    kill = { "Took %giver%'s list of %foes% in %zone% and went down it, thoroughly", "Explained to the %foes% of %zone% that they had to go. Firmly",
      "Gave the %foes% of %zone% cause to reconsider their life choices", "Did a bit of pest control in %zone%: the %foes%, %n% of them",
      "Counted the %foes% of %zone% down from %n%, and checked your sums twice" },
    loot = { "Wondered why only some of the %foes% in %zone% carried %items%, then stopped wondering and kept going",
      "Ninety per cent of the %foes% in %zone% had none. The rest had %items%. You found them all",
      "Prised %count% off the %foes% of %zone%; they weren't using them any more" },
    gather = { "Picked up %count% in %zone% and tried not to think about what %giver% wants them for",
      "Wandered %zone% bent double for %count%; your back will be writing to you about it",
      "Filled a sack with %items% in %zone%. The sack had seen better days. So had you" },
    cook = { "Brought %giver% %count%. The kitchen smelled wonderful; you were not offered any", "Fetched %items% for %giver%'s pot and kept a respectful distance from the stew" },
    find = { "Found %count% in %zone%, exactly where nobody said it would be", "Brought %count% back to %giver%, who looked surprised you'd found it at all" },
    buy = { "Bought %count% for %giver%. Receipts are available on request", "Went shopping for %count%; the merchant saw you coming" },
    escort = { "Matched %ward%'s stately pace step for step across %zone%", "Escorted %ward% through %zone%. They stopped to chat with every ambush" },
    scout = { "Peeked at %place% in %zone%, made a note, and left before anyone noticed", "Went to %place% for %giver%, looked around, and wished you hadn't" },
    deliver = { "Delivered %title% to %giver%. You did not read the letter. You thought about it", "Ran the post for %giver%; the seal is only a little bent" },
    errand = { "Did %giver% a favour in %zone%. %giver% will owe you one, in theory", "Helped %giver% out in %zone%; the thanks were heartfelt and the reward was copper",
      "Fixed %giver%'s little problem in %zone%. It was not little", "Saw to %title% for %giver%, who could probably have done it themselves" },
  }
  for kind, lines in pairs(more) do
    if QL.LINES[kind] then append(QL.LINES[kind], lines) end
  end
  if QL.SITUATIONS then
    local sits = {
      overdue = { "%title%: in the log for %held%. %giver% had started to give up on you", "Finally did %title%, %held% late. Fashionably" },
      swift = { "%title%: in, out, done, and %giver% hadn't even sat back down" },
      grey = { "Did %title% long after it mattered. %giver% appreciated the gesture" },
      hard = { "%title% was rated for stronger folk. Nobody told the quest" },
      party = { "%title%, with the party. Many hands, one quest, a lot of arguing about the way" },
      night = { "Handed in %title% in the middle of the night; %giver% answered in a nightcap" },
    }
    for sit, lines in pairs(sits) do if QL.SITUATIONS[sit] then append(QL.SITUATIONS[sit], lines) end end
  end
  if QL.GIVE_UP and QL.GIVE_UP.any then
    append(QL.GIVE_UP.any, { "Dropped %title% in %zone%. It wasn't you, it was the quest", "Abandoned %title%; the quest log breathed a sigh of relief",
      "Let %title% go with a small wave. It knows what it did", "Binned %title%. %giver% may never know" })
  end
end
-- A note scribbled in the margin of the Quest Log page: by the quest's state and kind.
Mi.MARGIN = {
  ready = { "Done. Go and collect, before they change their mind.", "Finished. Don't forget to actually hand it in this time.",
    "All done. The walk back is the hardest part.", "Ready. Practise your modest face for the thank-you." },
  red = { "Bring friends. Then bring more friends.", "This is a terrible idea. Do it anyway, carefully.",
    "Too high for you. That has never stopped you before.", "Check the healer is paying attention." },
  grey = { "A level-5 rabbit could do this now. Off you go.", "Easy work. Don't get cocky.", "Old business. Clean it up.",
    "Five minutes, tops." },
  overdue = { "This has been in here a while. It's starting to smell.", "Still here. It's practically furniture now.",
    "At this point it pays rent." },
  kill = { "Count twice, swing once.", "They won't kill themselves. Probably.", "Leave a few for the next hero. Or don't.",
    "Pull one at a time. Remember last time." },
  loot = { "Not every one will have it. That's the rule.", "The drop rate is a state of mind.", "Check the corpses. All of them." },
  gather = { "Mind your back when bending.", "Look down. Keep looking down.", "Bigger bags would help." },
  escort = { "They will walk slower than you think. Slower than that.", "Keep them alive. Easier said.",
    "Walk ahead. Not too far ahead.",
    "Pack patience. Then pack more." },
  deliver = { "Do not read the letter. (You will want to read the letter.)", "Don't drop it in a river.", "Straight there, no detours. Ha.",
    "Smile when you hand it over." },
  find = { "It's always in the last place you look.", "Try under things.",
    "Check the obvious places, then the silly ones.",
    "If it were easy, they'd have done it themselves." },
  cook = { "Don't eat the ingredients.", "Someone's dinner depends on you.",
    "Wash your hands. Monsters are dirty.",
    "Ask for the recipe. They won't give it." },
  errand = { "Small job. Probably. Famous last words.", "Be nice to them. They're having a day.", "Another favour for the book.",
    "They'll have another one after this. They always do." },
  any = { "Do it today and it's done.", "One more for the journal.", "The world won't save itself.", "Sharpen the blade first.",
    "Read the quest text this time. Go on.", "Hand-in first, shopping after.", "Someone out there is counting on you. Probably." },
}
function Mi.margin(id, entry, diffName)
  local pool, key
  local taken = J.tales and J.tales.taken and J.tales.taken(id)
  if entry and entry.ready then pool, key = Mi.MARGIN.ready, "ready"
  elseif diffName == "Far too hard" or diffName == "Hard" then pool, key = Mi.MARGIN.red, "red"
  elseif diffName == "Trivial" then pool, key = Mi.MARGIN.grey, "grey"
  elseif taken and tonumber(taken.t) and now() - tonumber(taken.t) >= 2 * 86400 then pool, key = Mi.MARGIN.overdue, "overdue"
  else
    local ok, k = pcall(function() return QL and QL.classify and (QL.classify(id, entry and entry.title or "")) end)
    local kind = ok and k or nil
    if kind == "wanted" or kind == "slay" or kind == "proof" then kind = "kill" end
    pool, key = Mi.MARGIN[kind or "any"] or Mi.MARGIN.any, kind or "any"
  end
  return J.pick(pool, "margin" .. tostring(id) .. key)
end

----------------------------------------------------------------------------
-- Fellowships: milestones for what a band does together
----------------------------------------------------------------------------
Mi.BAND_DEEDS = {
  { field = "quests", marks = { 10, 25, 50, 100, 200 }, label = "quests",
    lines = { "%name% handed in quest number %n% together. %Giver% has started recognising the lot of you",
      "%n% quests done as %name%. The notice boards of Azeroth tremble", "%name% reached %n% quests together, and argued about the route for every one" } },
  { field = "bosses", marks = { 5, 10, 25, 50 }, label = "bosses",
    lines = { "%name% has now put %n% bosses on the floor together", "%n% bosses down for %name%. The dungeons have started locking their doors",
      "%name% toasted their %nth% boss together, in a cave, with stale bread" } },
  { field = "runs", marks = { 3, 10, 25 }, label = "runs",
    lines = { "%name% finished their %nth% dungeon run together", "%n% runs as %name%. Nobody can remember who pulled first on any of them" } },
  { field = "deaths", marks = { 5, 10, 25 }, label = "falls",
    lines = { "%name% has fallen %n% times together. The spirit healer has a special bench for you", "%n% falls as %name%. Teamwork, of a kind",
      "%name% reached %n% deaths together. Nobody is blaming the tank. Out loud" } },
  { field = "wipes", marks = { 3, 10, 25 }, label = "wipes",
    lines = { "%name% wiped together for the %nth% time. Ready check, anyone?", "%n% wipes as %name%. The repair bills are framed on the wall",
      "%name% hit %n% wipes. Every single one was somebody else's fault" } },
}
function Mi.bandDeeds(e)
  if type(e) ~= "table" or type(e.with) ~= "string" or e.with == "" then return end
  local S = J.social
  if not S or not S.groupKey then return end
  local list = {}
  for n in e.with:gmatch("[^,]+") do list[#list + 1] = n end
  local key = S.groupKey(list)
  local g = key and J.data().fellowships and J.data().fellowships[key]
  if type(g) ~= "table" or not g.formed then return end
  if type(g.deedMarks) ~= "table" then
    -- an older fellowship starts from where it stands
    g.deedMarks = {}
    for _, d in ipairs(Mi.BAND_DEEDS) do g.deedMarks[d.field] = n0(g[d.field]) end
    return
  end
  for _, d in ipairs(Mi.BAND_DEEDS) do
    local v, was = n0(g[d.field]), n0(g.deedMarks[d.field])
    local hit
    for _, m in ipairs(d.marks) do if v >= m and was < m then hit = m end end
    g.deedMarks[d.field] = v
    if hit then
      local fname = S.fellowshipName and S.fellowshipName(g, key) or "The fellowship"
      local vars = { name = fname, n = tostring(hit), nth = ordinal(hit), giver = "every quest giver" }
      local m = J.add("fellowship", J.fill(J.pick(d.lines, key .. d.field .. hit), vars), "Fellowship milestone", nil)
      if type(m) == "table" then m.with = key end
      if S.card then S.card("A FELLOWSHIP MILESTONE", fname .. ": " .. hit .. " " .. d.label .. " together",
        { { J.ICON.fellowship, "With", S.listText and S.listText(list) or e.with } }) end
      return
    end
  end
end
do
  local add = J.add
  J.add = function(kind, text, detail, extra)
    local e = add(kind, text, detail, extra)
    if type(e) == "table" and e.k ~= "fellowship" then
      local ok, err = pcall(Mi.bandDeeds, e)
      if not ok then Mi.lastError = tostring(err) end
    end
    return e
  end
end

----------------------------------------------------------------------------
-- The chapters and the Overview: more lines
----------------------------------------------------------------------------
if Vo and Vo.L then
  addVoiced(Vo.L, {
    newLand = { chronicle = { "%a% appears in the record for the first time, and %name% with it." },
      fireside = { "%a%, then. You got lost twice before the first quest.", "New land: %a%. You stood at the edge of it like a tourist." },
      bard = { "A fresh page for a fresh land: %a%." } },
    clean = { chronicle = { "No grave was visited in this chapter." },
      fireside = { "Not one death. Somebody's been eating their vegetables.", "Deathless. The spirit healer wondered where you'd got to." },
      bard = { "Not once did the spirit healer have the hero for a guest." } },
    oneFall = { fireside = { "One death. One. The journal is choosing to call it a learning experience." } },
    falls = { fireside = { "%N% falls. The graveyard keeper asked if you wanted the usual.", "You died %n% times. In fairness, some of them were funny." } },
    open = { fireside = { "And the story isn't finished. Go on, then.", "That's the chapter so far. Kettle's on." },
      bard = { "The last line of this verse is still unsung." } },
  })
end
if Vo and Vo.M and Vo.noticers then
  addVoiced(Vo.M, {
    -- the mood and time-of-day openers live in M (they sat in L, where nothing reads them, until v0.37.4)
    moodQuiet = { fireside = { "A gentle level. You even had time to admire the scenery." } },
    moodBusy = { fireside = { "This one was a blur of quest givers and exclamation marks." } },
    moodWander = { fireside = { "This level was mainly walking. Your boots have filed a complaint." } },
    night = { fireside = { "Most of it was after midnight, which explains a few of the decisions." } },
    morning = { fireside = { "Plenty of this happened before breakfast. Show-off." } },
    mirth = {
      chronicle = { "The record also notes %n% moment of foolishness, which this account will not dwell upon.",
        "Not every entry was grave: %m%." },
      fireside = { "And then there was the time you %m%. Classic you.", "Oh, and %m%. Don't pretend that didn't happen.",
        "Somewhere in all that, %m%. The journal saw." },
      bard = { "And a merry note in the verse: %m%.", "Let it be sung, with a grin: %m%." } },
    mirthAlso = {
      chronicle = { "Also recorded, for completeness: %M%.", "The record notes one lighter moment: %M%." },
      fireside = { "Oh, and this: %M%. You know it's true.", "And the best bit: %M%." },
      bard = { "A merry note slipped into the verse: %M%.", "And the song will not forget: %M%." } },
  })
  -- lines that open with a noun ("A crow...", "Your mount...") can't follow "the time you"
  local NOT_VERB = { A = true, An = true, The = true, Your = true, Long = true }
  Vo.noticers[#Vo.noticers + 1] = function(c)
    local fun
    for _, e in ipairs(c.events) do if e.k == "mirth" and type(e.s) == "string" then fun = e end end
    if fun then
      -- "Tripped over nothing in Elwynn" reads as "you tripped over nothing in Elwynn"
      local M = fun.s:gsub("%.%s.*$", "")
      local first = M:match("^(%a+)") or ""
      if NOT_VERB[first] then
        c.add(4, 6, "mirthAlso", { M = (M:gsub("^%u", string.lower)) })
      else
        c.add(4, 6, "mirth", { m = (M:gsub("^%u", string.lower)), n = "a" })
      end
    end
  end
end
local Ov = J.overview
if Ov and Ov.TODAY then
  addVoiced(Ov.TODAY, {
    dawn = { fireside = { "Out the door before breakfast was even a thought." } },
    day = { fireside = { "Right then, today. Sit down, this might take a while.", "So here's how today went, more or less." },
      chronicle = { "What follows is the day, set down plainly." } },
    dusk = { fireside = { "Evening, and you're still going. Of course you are." } },
    night = { fireside = { "It's very late. The journal is writing this in its pyjamas." } },
    young = { fireside = { "Barely started. Have a stretch, then go and do something." } },
    clean = { fireside = { "No deaths today. Write that on the wall." } },
    fell = { fireside = { "%Times% to the spirit healer. You know the way by now." } },
  })
end
if Ov and Ov.TALE then
  addVoiced(Ov.TALE, {
    unbroken = { fireside = { "And not once have you died. Not once. Touch wood." } },
    falls = { fireside = { "Down %times%, and %nem% the worst of it. The graveyards of Azeroth know your footsteps." } },
    fallsPlain = { fireside = { "You've died %times% along the way. The graveyards of Azeroth know your footsteps." } },
  })
end

----------------------------------------------------------------------------
-- Start
----------------------------------------------------------------------------
local frame
function ns.startJourneyMirth()
  if frame then return end
  journal()
  frame = CreateFrame("Frame")
  for _, ev in ipairs({ "CHAT_MSG_TEXT_EMOTE", "UI_ERROR_MESSAGE", "PLAYER_FLAGS_CHANGED", "TIME_PLAYED_MSG", "CHAT_MSG_SYSTEM" }) do
    pcall(frame.RegisterEvent, frame, ev)
  end
  if ns.perfWatch then ns.perfWatch(frame, "JourneyMirth.lua") end
  frame:SetScript("OnEvent", function(_, event, a1, a2)
    local fn = event == "UI_ERROR_MESSAGE" and Mi.errorMessage or event == "PLAYER_FLAGS_CHANGED" and Mi.flags
      or event == "TIME_PLAYED_MSG" and Mi.played or event == "CHAT_MSG_SYSTEM" and Mi.system or Mi.emote
    local ok, err = pcall(fn, a1, a2)
    if not ok and not Mi.errored then Mi.errored = true; ns.sayAs("journey", "journey mirth error: " .. plain(err)) end
  end)
  ns.every(Mi.TICK, function()
    local ok, err = pcall(tick)
    if not ok and not Mi.errored then Mi.errored = true; ns.sayAs("journey", "journey mirth error: " .. plain(err)) end
  end)
  -- Today's entry: the funny moment of the day
  if J.tales and J.tales.todayLines and not Mi.wrappedToday then
    Mi.wrappedToday = true
    local today = J.tales.todayLines
    J.tales.todayLines = function(since)
      local out = today(since)
      local events = J.data().events
      for i = #events, 1, -1 do
        local e = events[i]
        if n0(e.t) < n0(since) then break end
        if e.k == "mirth" and type(e.s) == "string" then out[#out + 1] = "Also today: " .. e.s:gsub("^%u", string.lower) .. "."; break end
      end
      return out
    end
  end
end

function ns.journeyMirthDebugLines()
  local _, m = journal()
  return { "journey mirth: " .. n0(m.n) .. " funny moments" .. (m.last and (", the last " .. math.floor((now() - n0(m.last)) / 60) .. " min ago") or "")
    .. (Mi.lastDeath and (", last death line " .. Mi.lastDeath) or "") .. (Mi.lastError and (", error " .. Mi.lastError) or "") }
end
