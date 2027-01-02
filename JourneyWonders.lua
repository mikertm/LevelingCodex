-- JourneyWonders.lua: the sights, the great and the small mercies of the road (J.wonders, Wo; after
-- JourneyFables.lua). Every kind is something the client reports; nothing is guessed.
--   wonder    one of the sights of the world, seen on foot for the first time (Wo.LIST, by the subzone or
--             zone text; never from a flight path); journey.sights[key] = { t, l }; e.pl = its woodcut
--   audience  the first time you stand before one of the great (Wo.GREAT, by the name of your target);
--             journey.greats[name] = { t, l, z }
--   payback   a foe that has killed you, killed by you (deaths counted from the journal's own falls;
--             journey.paid[name] = how many of them have been paid for)
--   boon      a class's blessing on you when no one of that class is in your party and it isn't yours: a
--             stranger's kindness; Wo.BOONS a day
--   feast     the Well Fed buff: the first meal, then every Wo.FEASTS[n]th
--   leap      a fall of Wo.FALL seconds or more that you walked away from, hurt; the first of a day or a new best
--   resumed   the book taken up again after Wo.AWAY days or more
-- Chapters (Vo.noticers), Today's entry, filters, map layers, cards and Trophies (WONDERS OF THE WORLD, IN
-- THE PRESENCE OF THE GREAT) tell them. Buff, place and people names are the English client's.
local _, ns = ...
local Q = ns.quests
local J = ns.journey
if not J then return end
local function try(...) return Q.try(...) end

local Wo = {}
J.wonders = Wo

Wo.BOONS = 2
Wo.FEASTS = { [1] = true, [10] = true, [25] = true, [50] = true, [100] = true, [200] = true }
Wo.FALL = 1.8
Wo.HURT = 0.2
Wo.AWAY = 3

for k, icon in pairs({ wonder = "INV_Misc_Spyglass_03", audience = "INV_Crown_01", payback = "Ability_DualWield", boon = "Spell_Holy_PrayerOfFortitude",
  feast = "INV_Misc_Food_15", leap = "Ability_Rogue_FeignDeath", resumed = "INV_Misc_Book_11" }) do J.ICON[k] = icon end
J.KEEP.wonder, J.KEEP.audience, J.KEEP.payback = true, true, true

local function plain(s) return Q.plain(tostring(s or "")) end
local function n0(v) return tonumber(v) or 0 end
local function now() return J.now() end
local function capital(s) return (tostring(s or ""):gsub("^%l", string.upper)) end
local function say(n) return J.lore and J.lore.say and J.lore.say(n) or tostring(n) end
local function mid(s) return (plain(s):gsub("^The ", "the ")) end
local function secret(v) return issecretvalue and issecretvalue(v) end
local function yes(v) return not secret(v) and (v == true or v == 1) end
local function journal()
  local j = J.data()
  for _, k in ipairs({ "sights", "greats", "paid", "mercies" }) do if type(j[k]) ~= "table" then j[k] = {} end end
  return j
end
local function dayKey()
  local ok, d = pcall(function() return date("%Y%m%d", now()) end)
  return ok and type(d) == "string" and d or tostring(math.floor(now() / 86400))
end
-- how many times today, this one included
local function today(key)
  local m = journal().mercies
  local d = dayKey()
  if m.day ~= d or type(m.n) ~= "table" then m.day, m.n = d, {} end
  m.n[key] = n0(m.n[key]) + 1
  return m.n[key]
end
local function add(kind, lines, seed, vars, detail, extra)
  if not vars.zone then
    local _, land = J.here()
    vars.zone = land and plain(land) or "the wilds"
  end
  return J.add(kind, J.fresh(lines, kind .. tostring(seed), kind, vars), detail, extra)
end

----------------------------------------------------------------------------
-- The words
----------------------------------------------------------------------------
-- { key, plate, name in a sentence, faction (nil = everyone's), { places as the client names them }, line }
Wo.LIST = {
  { "portal", "portal", "the Dark Portal", nil, { "The Dark Portal" }, "Stood before the Dark Portal and felt every hair stand up to look at it" },
  { "span", "span", "the Thandol Span", nil, { "Thandol Span" }, "Walked out onto the Thandol Span, over a great deal of nothing" },
  { "bay", "bay", "Booty Bay", nil, { "Booty Bay" }, "Came in under the shark's jaws to Booty Bay, one hand on the purse" },
  { "oldtower", "oldtower", "Karazhan", nil, { "Karazhan", "Morgan's Plot" }, "Saw Karazhan on its hill, with a light in a window where nobody lives" },
  { "firemount", "firemount", "Blackrock Mountain", nil, { "Blackrock Mountain" }, "Went in under Blackrock Mountain, where the chains hang over the fire" },
  { "lift", "lift", "the Great Lift", nil, { "The Great Lift" }, "Rode the Great Lift down the side of the world and only looked once" },
  { "chapel", "chapel", "Light's Hope Chapel", nil, { "Light's Hope Chapel" }, "Reached Light's Hope, the one lit window in a dead country" },
  { "crater", "crater", "Fire Plume Ridge", nil, { "Fire Plume Ridge" }, "Climbed Fire Plume Ridge, where the world is still soft in the middle" },
  { "heroes", "heroes", "the Valley of Heroes", "Alliance", { "Valley of Heroes" }, "Passed beneath the statues of the Valley of Heroes and walked a little straighter" },
  { "greatforge", "greatforge", "the Great Forge", "Alliance", { "The Great Forge" }, "Felt the heat of the Great Forge on both cheeks at once" },
  { "moonwell", "moonwell", "the Temple of the Moon", "Alliance", { "The Temple of the Moon", "Temple of the Moon", "The Temple Gardens" },
    "Stood in the Temple of the Moon and spoke in a whisper without being told to" },
  { "harbor", "harbor", "Theramore", "Alliance", { "Theramore Isle" }, "Came to Theramore, where every rope smells of somewhere else" },
  { "warcity", "warcity", "the Valley of Strength", "Horde", { "Valley of Strength" }, "Walked into the Valley of Strength, and the noise of the Horde closed over your head" },
  { "bluffs", "bluffs", "Thunder Bluff", "Horde", { "Thunder Bluff" }, "Crossed the rope bridges of Thunder Bluff and did not look between the boards" },
  { "ruins", "ruins", "the Ruins of Lordaeron", "Horde", { "Ruins of Lordaeron" }, "Walked through the Ruins of Lordaeron, where the bells have stopped and can still be heard" },
  { "crossroads", "crossroads", "the Crossroads", "Horde", { "The Crossroads" }, "Came to the Crossroads, where all the Barrens goes by in an afternoon" },
}
-- name -> what they are called here
Wo.GREAT = {
  ["Highlord Bolvar Fordragon"] = "the Regent of Stormwind", ["Lady Katrana Prestor"] = "the lady at the Regent's ear", ["Anduin Wrynn"] = "the boy king of Stormwind",
  ["King Magni Bronzebeard"] = "the King under the Mountain", ["High Tinker Mekkatorque"] = "the High Tinker of the gnomes", ["Tyrande Whisperwind"] = "the High Priestess of the Moon",
  ["Arch Druid Fandral Staghelm"] = "the Arch Druid of Darnassus", ["Lady Jaina Proudmoore"] = "the Lady of Theramore", ["Archbishop Benedictus"] = "the Archbishop of Stormwind",
  ["Master Mathias Shaw"] = "the master of the king's spies", ["Falstad Wildhammer"] = "the High Thane of the Wildhammer", ["Thrall"] = "the Warchief of the Horde",
  ["Vol'jin"] = "the chief of the Darkspear", ["Cairne Bloodhoof"] = "the High Chieftain of the tauren", ["Lady Sylvanas Windrunner"] = "the Dark Lady of the Forsaken",
  ["Varimathras"] = "the demon beside the Dark Lady's throne", ["Magatha Grimtotem"] = "the matriarch of the Grimtotem", ["Arch Druid Hamuul Runetotem"] = "the Arch Druid of Thunder Bluff",
  ["Baron Revilgaz"] = "the baron of Booty Bay", ["Lord Maxwell Tyrosus"] = "the commander at Light's Hope", ["Tirion Fordring"] = "the exile by the river",
  ["Keeper Remulos"] = "the keeper of Moonglade", ["Eitrigg"] = "the old orc who chose honour", ["Rexxar"] = "the champion with the bear at his side",
}
Wo.LINES = {
  audience = { "Stood before %who%, %what%, and remembered to take off your hat", "Met %who%, %what%. You had words ready. They left",
    "%Who%, %what%, looked at you, and for a moment you were the only other person in the room", "Bowed to %who%, %what%, not quite low enough and slightly too long",
    "Came face to face with %who%, %what%. Shorter than the statues. Everyone is", "Was seen by %who%, %what%, and will be telling people so for years" },
  payback = { "Found %who% again in %zone%. This time only one of you walked home, and it was you", "Settled an old account with %who%, in full",
    "%Who% put you in the ground once. The favour is returned", "Went back for %who%. You said you would, and you did", "%Who% did not remember you. You had not forgotten %who%",
    "Struck %who% off the list, and slept better for it" },
  boon = { "A passing %class% laid %spell% on you in %zone%, nodded, and was gone", "Somebody you will never meet again gave you %spell% on the road through %zone%",
    "Was blessed by a stranger: %spell%, and not a word said", "Turned round in %zone% to find %spell% on you and a %class% already walking away",
    "A %class% you did not know spared you %spell%. The road is kinder than they say" },
  feast = { "Sat down to a proper meal in %zone% and got up feeling twice the size", "Ate like a king in %zone%, or at least like a king's cook",
    "A hot dinner in %zone%. It is astonishing what a difference it makes", "Mopped the bowl with the bread and called it the best meal yet" },
  feasts = { "The %nth% good dinner of this journey, and not one of them regretted", "%N% proper meals now. The belt has been let out one hole",
    "Well fed again, for the %nth% time. An army marches on it, and so do you" },
  leap = { "Fell a very long way in %zone% and got up at the bottom, to general surprise", "Took the quick way down in %zone%. It was not a good way",
    "Stepped off something high in %zone% and lived to say it was on purpose", "Discovered in %zone% exactly how far you can fall. It is a little less than that",
    "Came down off a height in %zone%, bounced once, and carried on as if nobody had seen" },
  resumed = { "Took up the book again after %days% days. The road had kept your place", "%Days% days away, and your boots were where you left them",
    "Back on the road after %days% days. The pack felt heavier and the heart lighter", "Blew the dust from the page: %days% days since the last line",
    "Returned after %days% days, and %zone% carried on as though you had only gone to fetch water" },
}

----------------------------------------------------------------------------
-- Sights
----------------------------------------------------------------------------
local placeOf = {}
for _, w in ipairs(Wo.LIST) do for _, p in ipairs(w[5]) do placeOf[p] = w end end
function Wo.lookRound()
  if yes(try(UnitOnTaxi, "player")) or yes(try(UnitIsDeadOrGhost, "player")) then return end
  local j = journal()
  for _, place in ipairs({ try(ns.subZoneText) or "", try(ns.realZoneText) or try(ns.zoneText) or "" }) do
    local w = type(place) == "string" and not secret(place) and placeOf[place]
    if w and not j.sights[w[1]] then
      j.sights[w[1]] = { t = now(), l = J.level() }
      local n = 0
      for _ in pairs(j.sights) do n = n + 1 end
      J.add("wonder", w[6], "Wonder of the world, " .. say(n) .. " seen", { who = capital(w[3]), pl = w[2], n = n })
      ns.refreshTab("journey")
      return
    end
  end
end

----------------------------------------------------------------------------
-- The great
----------------------------------------------------------------------------
function Wo.readTarget()
  if yes(try(UnitIsPlayer, "target")) then return end
  local name = try(ns.unitName, "target")
  if type(name) ~= "string" or secret(name) or not Wo.GREAT[name] then return end
  local ok, attack = pcall(UnitCanAttack, "player", "target")
  if ok and yes(attack) then return end
  local j = journal()
  if j.greats[name] then return end
  local _, land = J.here()
  j.greats[name] = { t = now(), l = J.level(), z = land and plain(land) or nil }
  add("audience", Wo.LINES.audience, name, { who = plain(name), Who = plain(name), what = Wo.GREAT[name] }, "In the presence of the great", { who = plain(name) })
end

----------------------------------------------------------------------------
-- Debts
----------------------------------------------------------------------------
local owed -- name -> falls to it, read from the journal once and after each fall
function Wo.readFalls()
  owed = {}
  for _, e in ipairs(J.data().events) do
    if e.k == "death" and not e.pvp and type(e.who) == "string" and e.who ~= "" then owed[e.who] = (owed[e.who] or 0) + 1 end
  end
end
function Wo.killed(name)
  if type(name) ~= "string" then return end
  if not owed then Wo.readFalls() end
  name = plain(name)
  local n = owed[name]
  local j = journal()
  if not n or n <= n0(j.paid[name]) then return end
  j.paid[name] = n
  j.mercies.debts = n0(j.mercies.debts) + 1
  local who = mid(name)
  add("payback", Wo.LINES.payback, name .. n, { who = who, Who = capital(who) }, n == 1 and "It had killed you once" or ("It had killed you " .. n .. " times"), { who = name, n = n })
end

----------------------------------------------------------------------------
-- Buffs: a stranger's blessing, a proper meal
----------------------------------------------------------------------------
Wo.SPELLS = {
  ["Power Word: Fortitude"] = "PRIEST", ["Prayer of Fortitude"] = "PRIEST", ["Divine Spirit"] = "PRIEST", ["Mark of the Wild"] = "DRUID", ["Gift of the Wild"] = "DRUID",
  ["Thorns"] = "DRUID", ["Arcane Intellect"] = "MAGE", ["Arcane Brilliance"] = "MAGE", ["Blessing of Might"] = "PALADIN", ["Blessing of Wisdom"] = "PALADIN",
  ["Blessing of Kings"] = "PALADIN", ["Blessing of Salvation"] = "PALADIN", ["Unending Breath"] = "WARLOCK",
}
Wo.MEAL = "Well Fed"
local have -- the buffs at the last look (nil = not looked yet: the first look only seeds)
local function classNear(class)
  local units = { "player", "party1", "party2", "party3", "party4" }
  for _, u in ipairs(units) do
    local _, c = try(UnitClass, u)
    if c == class and (u == "player" or yes(try(UnitExists, u))) then return true end
  end
  return false
end
function Wo.readBuffs()
  if InCombatLockdown() or not C_UnitAuras or yes(try(UnitIsDeadOrGhost, "player")) then return end
  local got = {}
  for i = 1, 40 do
    local a = try(C_UnitAuras.GetBuffDataByIndex, "player", i)
    if type(a) ~= "table" or type(a.name) ~= "string" or secret(a.name) then break end
    local name = ns.enSpell(a.name, a.spellId)
    if Wo.SPELLS[name] or name == Wo.MEAL then got[name] = true end
  end
  local was = have
  have = got
  if not was then return end
  local j = journal()
  for spell in pairs(got) do
    if not was[spell] then
      local class = Wo.SPELLS[spell]
      if class and not (IsInRaid and yes(try(IsInRaid))) and not classNear(class) then
        j.mercies.boons = n0(j.mercies.boons) + 1
        if today("boon") <= Wo.BOONS then add("boon", Wo.LINES.boon, spell .. now(), { spell = spell, class = class:lower() }, "A stranger's kindness") end
      elseif spell == Wo.MEAL then
        j.mercies.meals = n0(j.mercies.meals) + 1
        local n = j.mercies.meals
        if n == 1 then add("feast", Wo.LINES.feast, now(), {}, "Your first proper meal", { n = 1 })
        elseif Wo.FEASTS[n] then add("feast", Wo.LINES.feasts, n, { n = say(n), N = capital(say(n)), nth = n .. "th" }, "Meal " .. n, { n = n }) end
      end
    end
  end
end

----------------------------------------------------------------------------
-- Falls from a height
----------------------------------------------------------------------------
local since, before
local function health()
  local h, m = try(UnitHealth, "player"), try(UnitHealthMax, "player")
  if secret(h) or secret(m) then return nil end
  h, m = tonumber(h), tonumber(m)
  return h and m and m > 0 and h / m or nil
end
function Wo.watchFall()
  if not IsFalling then return end
  local falling = yes(try(IsFalling))
  if falling then
    if not since then since, before = GetTime(), health() end
    return
  end
  if not since then return end
  local secs, was = GetTime() - since, before
  since, before = nil, nil
  if secs < Wo.FALL or secs > 30 or not was or yes(try(UnitOnTaxi, "player")) then return end
  -- the hurt lands a moment after the ground does
  ns.after(0.6, function()
    if yes(try(UnitIsDeadOrGhost, "player")) then return end
    local h = health()
    if not h or was - h < Wo.HURT then return end
    local m = journal().mercies
    local more = secs > n0(m.fall) + 0.3
    if secs > n0(m.fall) then m.fall = math.floor(secs * 10 + 0.5) / 10 end
    if today("leap") == 1 or more then
      add("leap", Wo.LINES.leap, now(), {}, math.floor((was - h) * 100 + 0.5) .. "% of your health, gone at the bottom", { n = math.floor(secs * 10) })
    end
  end)
end

----------------------------------------------------------------------------
-- Days away
----------------------------------------------------------------------------
function Wo.takeUp()
  local m = journal().mercies
  local last = n0(m.seen)
  m.seen = now()
  if last == 0 then return end
  local days = math.floor((now() - last) / 86400)
  if days >= Wo.AWAY then
    add("resumed", Wo.LINES.resumed, now(), { days = say(days), Days = capital(say(days)) }, "The road again", { n = days })
  end
end

----------------------------------------------------------------------------
-- Filters, layers, cards, highlights, pictures
----------------------------------------------------------------------------
do
  local F = J.FILTER_KINDS
  if type(F) == "table" then
    if F[3] then F[3].payback = true end
    if F[4] then F[4].feast, F[4].audience = true, true end
    if F[5] then F[5].boon, F[5].audience = true, true end
    if F[6] then F[6].wonder, F[6].resumed, F[6].leap = true, true, true end
  end
  for _, lay in ipairs(type(J.LAYERS) == "table" and J.LAYERS or {}) do
    if lay.kinds then
      if lay.key == "battles" then lay.kinds.payback = true end
      if lay.key == "fortunes" then lay.kinds.feast = true end
      if lay.key == "fellowship" then lay.kinds.boon, lay.kinds.audience = true, true end
      if lay.key == "travels" then lay.kinds.wonder, lay.kinds.resumed, lay.kinds.leap = true, true, true end
    end
  end
  local cards = J.lore and J.lore.CARD_KINDS
  if type(cards) == "table" then
    cards.wonder, cards.audience, cards.payback = "A wonder of the world", "In the presence of the great", "A debt repaid"
  end
  if type(J.HIGHLIGHT) == "table" then
    for k, w in pairs({ wonder = 9, audience = 7, payback = 6, resumed = 3, leap = 3, boon = 3, feast = 2 }) do J.HIGHLIGHT[k] = w end
  end
  local To = J.tome
  if To then
    for k, scene in pairs({ wonder = "summit", audience = "summit", payback = "boss", boon = "company", feast = "tavern", leap = "fallen", resumed = "signpost" }) do To.SCENE[k] = scene end
  end
end

----------------------------------------------------------------------------
-- Chapters
----------------------------------------------------------------------------
local Vo = J.voice
if Vo and Vo.M and Vo.noticers then
  local NEW = {
    woWonder = {
      chronicle = { "%Who% was seen in this chapter for the first time, and is drawn here so that %name% may be believed.", "Of everything in these pages %name% would speak longest of %who%.",
        "It was now that %name% first came to %who%." },
      fireside = { "And you saw %who%! With your own eyes! You went quiet for a whole minute.", "This is the one with %who% in it. I don't care what else happened.",
        "%Who%, though. You'd do the whole road again just for that." },
      bard = { "Then %who% stood up out of the road ahead, and the song fell to its knees.", "%Who% was there, and the hero before it, and nothing needed saying.",
        "Ring it out: the hero has looked on %who%." } },
    woGreat = {
      chronicle = { "%name% was received by %who%, or at any rate was in the same room.", "History brushed past in the shape of %who%." },
      fireside = { "You met %who%! What did you say? You said \"hello\". Oh, well.", "%Who% nodded at you. You've been nodding back ever since." },
      bard = { "Before %who% the hero stood, in boots that still had the road on them.", "%Who% looked up from great matters, and saw the hero." } },
    woPayback = {
      chronicle = { "The matter of %who%, open since an earlier fall, was closed.", "%Who% had once had the better of %name%. That entry has been corrected." },
      fireside = { "And you got %who% back. I never doubted it. I doubted it a little.", "Remember %who%? You certainly did." },
      bard = { "Long is the memory of the hero, as %who% has learned.", "%Who% won the first meeting and the hero won the second, and only the second counts." } },
    woBoon = {
      chronicle = { "A stranger gave %name% a blessing on the road and asked for nothing.", "There are kindnesses in this chapter from people whose names it cannot give." },
      fireside = { "Somebody just buffed you and walked off! There's hope for us all.", "A total stranger did you a good turn. Pass it on, will you?" },
      bard = { "A stranger raised a hand and blessed the hero, and the road was lighter.", "A stranger cast a blessing on the hero, and was gone before the thanks." } },
    woFeast = {
      chronicle = { "For once %name% ate properly, and the difference was remarked upon.", "The record notes a good dinner. It does not note enough of them." },
      fireside = { "You had a real dinner. With a plate!", "There was gravy. I want that in the history books." },
      bard = { "For once the hero set down the shield and took up the spoon.", "Full was the bowl, and full was the hero, and the drum was a well-patted belly." } },
    woLeap = {
      chronicle = { "%name% fell from a considerable height and declined to die of it.", "There was a cliff, and then there was the bottom of it, and very little between." },
      fireside = { "You jumped off WHAT?", "We don't jump off things. We've talked about this." },
      bard = { "The hero fell from a great height, was a bird for three long beats, and then was not.", "Down from a great height the hero dropped like a stone, and got up again." } },
    woResumed = {
      chronicle = { "The book had lain shut for %n% days when %name% took it up again here.", "Between two lines of this chapter lie %n% days in which nothing was written." },
      fireside = { "Oh, there you are! %N% days! I'd started talking to the furniture.", "You'd been gone %n% days. I kept your place with a biscuit." },
      bard = { "For %n% days the hero was away and the strings hung silent, and still they were in tune.", "There was a hush of %n% days, and then the hero's step on the road again." } },
  }
  for slot, voices in pairs(NEW) do Vo.M[slot] = voices end
  -- a third and fourth line for the thinnest of them
  for slot, voices in pairs({
    woBoon = {
      chronicle = { "Someone passing by did %name% a kindness, and did not stop to be thanked.",
        "A blessing was given on the road by one who owed %name% nothing." },
      fireside = { "Somebody you'd never met made you stronger, just because. Lovely.",
        "A stranger waved a hand, you glowed, and off they went. Manners!" },
      bard = { "Unasked came the blessing, unnamed went the giver, and long did the warmth of it linger.",
        "A kind word in passing, a light on the hero, and only the road to give thanks to." } },
    woFeast = {
      chronicle = { "%name% sat down to a proper meal, and rose from it a better fighter.",
        "It is written that armies march on their stomachs. So, in this chapter, did %name%." },
      fireside = { "You went back for seconds. And thirds. I respect that.",
        "Hot food, for once. You even used the fork." },
      bard = { "Pass down the platter and pour out the cup, for the hero has come to the table.",
        "Bread for the battle and broth for the bones: so was the hero made ready." } },
    woGreat = {
      chronicle = { "%name% stood before %who%, and remembered afterwards everything there had been to say.",
        "It was given to %name% in this chapter to meet %who% face to face." },
      fireside = { "%Who%! In person! You forgot how knees work.",
        "You got to see %who% up close. Shorter than the statues? Taller?" },
      bard = { "There stood %who%, out of the oldest songs, and the hero was in the same verse.",
        "Banners and guards, and there at the end of them %who%, and the hero before them all." } },
    woLeap = {
      chronicle = { "%name% took the short way down from somewhere high, and limped away from it.",
        "The ground arrived sooner than %name% had allowed for." },
      fireside = { "Whoops. That was a longer drop than it looked.",
        "You went off the edge and lived. Don't let it give you ideas." },
      bard = { "Over the edge and into the air, and down like a sack of hammers; and up again, laughing.",
        "The ground said come, and the hero came quickly, and lived to climb back up." } },
    woPayback = {
      chronicle = { "%name% met %who% a second time, and it went the other way.",
        "An old defeat was answered here: %who% fell." },
      fireside = { "You and %who% are even now. Better than even.",
        "You went back for %who%. Of course you went back." },
      bard = { "What %who% had taken the hero took back, with a little on top for the waiting.",
        "Once it was %who% who stood at the end, and once it was the hero, and there let it rest." } },
    woResumed = {
      chronicle = { "The road had been empty for %n% days. Then %name% was on it again, as if it were the next morning.",
        "After %n% days away, %name% found the pack where it had been put down." },
      fireside = { "%N% days without you! I tidied up. Then I untidied it again, so you'd feel at home.",
        "Back after %n% days. Your sword missed you. So did I, a bit." },
      bard = { "%N% days lay the harp in the corner; then in came the hero, and the first string sang.",
        "The fire had been low for %n% days, and it leapt when the hero came home to it." } },
  }) do
    for voice, list in pairs(voices) do
      for _, line in ipairs(list) do table.insert(Vo.M[slot][voice], line) end
    end
  end
  Vo.noticers[#Vo.noticers + 1] = function(c)
    local by = {}
    for _, e in ipairs(c.events) do if not by[e.k] then by[e.k] = e end end
    local function who(k) local e = by[k]; return e and type(e.who) == "string" and mid(e.who) or nil end
    if who("wonder") then c.add(9, 2, "woWonder", { who = who("wonder"), Who = capital(who("wonder")) }) end
    if who("audience") then c.add(6, 5, "woGreat", { who = who("audience") , Who = capital(who("audience")) }) end
    if who("payback") then c.add(6, 5, "woPayback", { who = who("payback"), Who = capital(who("payback")) }) end
    if by.boon then c.add(4, 6, "woBoon", {}) end
    if by.feast then c.add(3, 7, "woFeast", {}) end
    if by.leap then c.add(5, 6, "woLeap", {}) end
    if by.resumed and n0(by.resumed.n) > 0 then c.add(5, 1, "woResumed", { n = say(by.resumed.n), N = capital(say(by.resumed.n)) }) end
  end
end

----------------------------------------------------------------------------
-- Trophies: WONDERS OF THE WORLD, IN THE PRESENCE OF THE GREAT
----------------------------------------------------------------------------
-- The sights your side can visit in peace, plus any other you have seen.
function Wo.sights()
  local j = journal()
  local side = try(UnitFactionGroup, "player")
  local out, n = {}, 0
  for _, w in ipairs(Wo.LIST) do
    local got = j.sights[w[1]]
    if got then n = n + 1 end
    if got or not w[4] or w[4] == side then out[#out + 1] = { w = w, got = got } end
  end
  return out, n
end
local function wondersCard(V, y)
  local U, C, W = V.U, V.C, V.W
  local list, n = Wo.sights()
  y = y + U.sectionTitle("WONDERS OF THE WORLD", y, n .. " of " .. #list .. " seen")
  local gap = 8
  local pw = math.floor((W - 2 * gap) / 3)
  local ph = math.floor(pw / 2)
  local ink = C.ink
  local art = false
  for i, s in ipairs(list) do
    local col = (i - 1) % 3
    local x, top = col * (pw + gap), y + math.floor((i - 1) / 3) * (ph + 40)
    U.rect(x, top, pw, ph, { ink[1], ink[2], ink[3], s.got and 0.05 or 0.03 }, "background", 2)
    if C.book and ns.art.book.plate(U, s.w[2], x, top, pw, { ink[1], ink[2], ink[3], s.got and 0.86 or 0.16 }) then art = true end
    U.T(capital(s.w[3]):gsub("^The ", ""), x, top + ph + 2, pw, "small", s.got and C.ink or C.inkSoft, "CENTER")
    U.T(s.got and ("level " .. n0(s.got.l)) or "not yet", x, top + ph + 15, pw, "small", C.inkSoft, "CENTER")
    U.hit(x, top, pw, ph + 30, capital(s.w[3]), s.got and s.w[6] .. "." or "Go and see it: on foot, and slowly.", nil, "Wonder " .. s.w[1])
  end
  return y + math.ceil(#list / 3) * (ph + 40) + 8
end
Wo.SHOWN = 10
local function greatCard(V, y)
  local U, C, W = V.U, V.C, V.W
  local j = journal()
  local list = {}
  for name, g in pairs(j.greats) do if type(g) == "table" then list[#list + 1] = { name = name, t = n0(g.t), l = n0(g.l) } end end
  local m = j.mercies
  local rows = {}
  if n0(m.debts) > 0 then rows[#rows + 1] = { J.ICON.payback, "Old debts repaid", say(m.debts) } end
  if n0(m.boons) > 0 then rows[#rows + 1] = { J.ICON.boon, "Blessings from strangers", say(m.boons) } end
  if n0(m.meals) > 0 then rows[#rows + 1] = { J.ICON.feast, "Proper meals", say(m.meals) } end
  if n0(m.fall) > 0 then rows[#rows + 1] = { J.ICON.leap, "Longest fall walked away from", m.fall .. " seconds" } end
  if #list == 0 and #rows == 0 then return y end
  if #list > 0 then
    table.sort(list, function(a, b) if a.t ~= b.t then return a.t > b.t end return a.name < b.name end)
    y = y + U.sectionTitle("IN THE PRESENCE OF THE GREAT", y, #list .. " met")
    for i = 1, math.min(Wo.SHOWN, #list) do
      local g = list[i]
      U.icon(J.ICON.audience, 10, y + 2, 22)
      U.T(g.name, 40, y, W - 110, "body", C.ink)
      U.T(capital(Wo.GREAT[g.name] or "one of the great"), 40, y + 15, W - 110, "small", C.inkSoft)
      U.T("level " .. g.l, W - 74, y + 6, 64, "small", C.inkSoft, "RIGHT")
      y = y + 34
    end
    if #list > Wo.SHOWN then y = y + U.T("and " .. (#list - Wo.SHOWN) .. " more", 40, y, W - 50, "small", C.inkSoft) + 4 end
    y = y + 8
  end
  if #rows > 0 then
    y = y + U.sectionTitle("SMALL MERCIES AND OLD DEBTS", y)
    for _, r in ipairs(rows) do
      U.icon(r[1], 10, y, 18)
      U.T(r[2], 34, y + 2, W - 150, "small", C.ink)
      U.T(r[3], W - 120, y + 2, 110, "small", C.gold, "RIGHT")
      y = y + 22
    end
    y = y + 10
  end
  return y
end
J.moreTrophies = J.moreTrophies or {}
table.insert(J.moreTrophies, 1, wondersCard)
J.moreTrophies[#J.moreTrophies + 1] = greatCard

----------------------------------------------------------------------------
-- Start
----------------------------------------------------------------------------
local frame
function ns.startJourneyWonders()
  if frame then return end
  journal()
  frame = CreateFrame("Frame")
  for _, ev in ipairs({ "ZONE_CHANGED", "ZONE_CHANGED_INDOORS", "ZONE_CHANGED_NEW_AREA", "PLAYER_ENTERING_WORLD", "PLAYER_TARGET_CHANGED", "CHAT_MSG_COMBAT_XP_GAIN", "PLAYER_DEAD" }) do
    pcall(frame.RegisterEvent, frame, ev)
  end
  if ns.perfWatch then ns.perfWatch(frame, "JourneyWonders.lua") end
  local function guard(fn)
    return function(...)
      local ok, err = pcall(fn, ...)
      if not ok and not Wo.errored then Wo.errored = true; ns.sayAs("journey", "journey wonders error: " .. plain(err)) end
    end
  end
  -- one look a few seconds after the last change of place
  local looking
  local function look()
    if looking then return end
    looking = true
    ns.after(3, guard(function() looking = nil; Wo.lookRound() end))
  end
  local on = {
    ZONE_CHANGED = look, ZONE_CHANGED_INDOORS = look, ZONE_CHANGED_NEW_AREA = look, PLAYER_ENTERING_WORLD = look,
    PLAYER_TARGET_CHANGED = Wo.readTarget,
    CHAT_MSG_COMBAT_XP_GAIN = function(text)
      local name = ns.killName and ns.killName(text)
      if name then Wo.killed(name) end
    end,
    -- Journey.lua writes the fall first or just after
    PLAYER_DEAD = function() since = nil; ns.after(2, guard(Wo.readFalls)) end,
  }
  frame:SetScript("OnEvent", function(_, event, a) guard(on[event])(a) end)
  look()
  ns.after(5, guard(Wo.takeUp))
  ns.every(10, guard(Wo.readBuffs))
  if IsFalling then ns.every(0.25, guard(Wo.watchFall)) end
  ns.every(60, function() local m = journal().mercies; if m.seen then m.seen = now() end end)
end

function ns.journeyWondersDebugLines()
  local j = journal()
  local n, g = 0, 0
  for _ in pairs(j.sights) do n = n + 1 end
  for _ in pairs(j.greats) do g = g + 1 end
  local m = j.mercies
  return { "journey wonders: " .. n .. " sights, " .. g .. " of the great, debts repaid " .. n0(m.debts) .. ", strangers' blessings " .. n0(m.boons) .. ", meals " .. n0(m.meals)
    .. ", longest fall " .. n0(m.fall) .. " s, IsFalling " .. (IsFalling and "yes" or "missing") .. ", here: " .. plain(try(ns.subZoneText)) .. (Wo.errored and " (an error was reported)" or "") }
end
