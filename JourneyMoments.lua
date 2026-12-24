-- JourneyMoments.lua: more of the small and large things of a life on the road (J.moments, Mo; after
-- JourneyVerse.lua). Every kind is a real event the client reports; nothing is guessed.
--   jubilee  the journal's own anniversaries: a week, a month, a hundred days, a year... since the first
--            page (Mo.JUBILEES; journey.jubilee[days] = t; marks already passed when first read are
--            seeded silently, unless passed within Mo.JUBILEE_LATE days)
--   letter   a letter from another player in your mailbox (GetInboxHeaderInfo: canReply, not a GM, not
--            the auction house; your own characters get their own lines through the auction sharing's
--            alt list); the first read only seeds (journey.letters = { seeded, keys[sender|subject] = t });
--            at most Mo.LETTERS_DAY a day
--   broken   a worn piece of gear hits 0 durability (UPDATE_INVENTORY_DURABILITY, GetInventoryItemDurability;
--            once a day, journey.brokenDay)
--   breath   you came up for air with under Mo.BREATH_SHARE of your breath left (MIRROR_TIMER_START /
--            STOP with "BREATH", GetMirrorTimerProgress polled while it runs), alive; Mo.BREATH_GAP apart
--   talent   the first talent point, the deepest talent of a tree (its last row in ns.talentTrees), a
--            tree's 31st point, and a fresh start (Mo.RESPEC_DROP points gone at once); ns.traitRanks();
--            the first good read seeds journey.talentSeen silently
--   roll     loot rolls: a Need you lost to someone else (blue and up; one green a day), a natural 100 or
--            a 1 on your own roll (once a day each), and a roll you won outside dungeons (green and up;
--            JourneyDungeons.lua tells the ones inside); the client's own LOOT_ROLL_* formats
-- Chapters (Vo.noticers, slots moLetter/moBroken/moBreath/moTalent/moCapstone/moRoll/moJubilee) and
-- Trophies (SMALL MERCIES AND MISFORTUNES) tell them; JourneyChronicle.lua puts them in Today's entry.
-- ASCII, our own wording, all pcall'd.
local _, ns = ...
local Q = ns.quests
local J = ns.journey
if not J then return end
local function try(...) return Q.try(...) end

local Mo = {}
J.moments = Mo

Mo.JUBILEES = { 7, 30, 100, 182, 365, 500, 730, 1000, 1095 }
Mo.JUBILEE_LATE = 3
Mo.LETTERS_DAY = 3
Mo.BREATH_SHARE = 0.15
Mo.BREATH_GAP = 600
Mo.RESPEC_DROP = 5
Mo.ROLL_WAIT = 180

J.ICON.jubilee = "INV_Misc_PocketWatch_01"
J.ICON.letter = "INV_Letter_15"
J.ICON.broken = "INV_Hammer_20"
J.ICON.breath = "Spell_Shadow_DemonBreath"
J.ICON.talent = "Spell_Holy_PowerInfusion"
J.ICON.roll = "INV_Misc_Dice_02"
J.KEEP.jubilee = true
J.KEEP.talent = true

local function plain(s) return Q.plain(tostring(s or "")) end
local function now() return J.now() end
local function n0(v) return tonumber(v) or 0 end
local function capital(s) return (tostring(s or ""):gsub("^%l", string.upper)) end
local function say(n) return J.lore and J.lore.say and J.lore.say(n) or tostring(n) end
local function today() return math.floor(now() / 86400) end
local function journal()
  local j = J.data()
  if type(j.jubilee) ~= "table" then j.jubilee = {} end
  if type(j.letters) ~= "table" then j.letters = { keys = {} } end
  if type(j.letters.keys) ~= "table" then j.letters.keys = {} end
  if type(j.mtally) ~= "table" then j.mtally = {} end
  return j
end
local function tally(key, n)
  local t = journal().mtally
  t[key] = n0(t[key]) + (n or 1)
  return t[key]
end
Mo.tally = function(key) return n0(journal().mtally[key]) end
local function zone()
  local _, land = J.here()
  return land and plain(land) or "the wilds"
end
local function pick(lines, seed, kind, vars)
  if J.fresh then return J.fresh(lines, seed, kind, vars) end
  return J.fill(J.pick(lines, seed), vars)
end
local function itemName(link)
  if type(link) ~= "string" then return nil end
  local name = link:match("%[(.-)%]") or link
  name = plain(name)
  return name ~= "" and name or nil
end
local function itemQuality(link)
  if type(link) ~= "string" or not ns.itemInfo then return nil end
  local _, _, q = ns.itemInfo(link)
  return tonumber(q)
end

----------------------------------------------------------------------------
-- Journal anniversaries
----------------------------------------------------------------------------
local JUBILEE = {
  "A week on the road today: level %level%, %lands% and the ink still fresh",
  "Seven days since the first page. Level %level% now, and %lands% behind you",
  "One week in. The boots are broken in and the book is filling",
}
local JUBILEE_MONTH = {
  "A month since the first page was written. Level %level%, %lands%, and no sign of stopping",
  "Thirty days on the road. The first page feels like another life",
  "A month of this journal today. Look how far the road has run",
}
local JUBILEE_LONG = {
  "%Days% since the journey began. Level %level%, %lands%, and every page of it yours",
  "The journal is %days% old today. It has grown thick with roads and names",
  "%Days% on the road. Somewhere, the first page still smells of the starting zone",
  "A long road: %days% since the book was opened",
}
local JUBILEE_YEAR = {
  "A year since the first page. Whatever comes next, this year was yours",
  "One whole year of this journal today. Raise a cup to the road",
  "The book is a year old today. The first page is soft with turning",
}
function Mo.firstDay(j)
  for _, e in ipairs(j.events or {}) do
    if tonumber(e.t) then return tonumber(e.t) end
  end
end
local function jubileeName(d)
  if d == 7 then return "a week" end
  if d == 30 then return "a month" end
  if d == 182 then return "half a year" end
  if d == 365 then return "a year" end
  if d == 730 then return "two years" end
  if d == 1095 then return "three years" end
  return ns.thousands(d) .. " days"
end
function Mo.checkJubilee()
  local j = journal()
  local first = Mo.firstDay(j)
  if not first then return end
  local days = math.floor((now() - first) / 86400)
  local seeded = j.jubilee.seeded
  for _, d in ipairs(Mo.JUBILEES) do
    if days >= d and not j.jubilee[d] then
      j.jubilee[d] = now()
      if not seeded and days - d > Mo.JUBILEE_LATE then
        -- passed long before the Codex could see it
      elseif days - d <= Mo.JUBILEE_LATE then
        local lands = J.landCount and J.landCount(j) or 0
        local vars = { level = tostring(J.level and J.level() or 1), lands = say(lands) .. (lands == 1 and " land" or " lands"),
          days = jubileeName(d), Days = capital(jubileeName(d)) }
        local lines = d == 7 and JUBILEE or d == 30 and JUBILEE_MONTH or (d == 365 or d == 730 or d == 1095) and JUBILEE_YEAR or JUBILEE_LONG
        J.add("jubilee", pick(lines, "jubilee" .. d, "jubilee", vars), "The journal is " .. jubileeName(d) .. " old",
          { n = d, who = jubileeName(d) })
      end
    end
  end
  j.jubilee.seeded = true
end

----------------------------------------------------------------------------
-- Letters from other players
----------------------------------------------------------------------------
local LETTER = {
  "A letter from %who% was waiting at the mailbox in %zone%",
  "%Who% wrote to you. The letter found you in %zone%",
  "Mail from %who%: somebody out there thinks of you",
  "The post brought a letter from %who%, and you read it twice",
}
local LETTER_GIFT = {
  "A letter from %who% arrived with %gift% tucked inside",
  "%Who% sent word, and %gift% with it. Friends like that are rare",
  "The mailbox in %zone% held a letter from %who%, and %gift% besides",
}
local LETTER_ALT = {
  "A parcel from %who%, your other self. You do take care of you",
  "%Who% sent you something. Keeping it in the family",
  "Mail from %who%: one of your own, passing things down the line",
}
local LETTER_SUBJECT = {
  "%Who% wrote to you about \"%subject%\"",
  "A letter from %who%, headed \"%subject%\"",
}
local function isAlt(name)
  local Sh = ns.auctionShare
  if Sh and type(Sh.isAlt) == "function" then
    local ok, r = pcall(Sh.isAlt, name)
    if ok and r then return true end
  end
  return false
end
function Mo.readInbox()
  local j = journal()
  local L = j.letters
  local n = try(GetInboxNumItems)
  if type(n) ~= "number" or not GetInboxHeaderInfo then return end
  local seeding = not L.seeded
  local day = today()
  if L.day ~= day then L.day, L.n = day, 0 end
  for i = 1, math.min(n, 50) do
    local ok, _, _, sender, subject, money, cod, _, items, _, returned, _, canReply, gm = pcall(GetInboxHeaderInfo, i)
    if ok and type(sender) == "string" and sender ~= "" then
      local key = plain(sender) .. "|" .. plain(subject)
      if not L.keys[key] then
        L.keys[key] = now()
        local player = (canReply == true or canReply == 1) and not gm and not returned and not sender:find("Auction")
        if player and not seeding and n0(L.n) < Mo.LETTERS_DAY and not (J.isMe and J.isMe(sender)) then
          L.n = n0(L.n) + 1
          local who = J.companions and J.companions.nameText and J.companions.nameText(sender) or plain(sender)
          local gift
          if n0(money) > 0 and n0(cod) == 0 then gift = ns.money(n0(money)) end
          if n0(items) > 0 and n0(cod) == 0 then gift = gift and (gift .. " and a parcel") or (n0(items) == 1 and "a parcel" or "a few parcels") end
          local vars = { who = who, Who = capital(who), zone = zone(), gift = gift or "", subject = plain(subject) }
          local lines = isAlt(sender) and LETTER_ALT or gift and LETTER_GIFT
            or (#plain(subject) >= 3 and #plain(subject) <= 40 and n0(L.n) % 2 == 0 and LETTER_SUBJECT) or LETTER
          J.add("letter", pick(lines, key, "letter", vars), gift and ("Sent " .. gift) or "A letter", { who = sender })
          tally("letters")
          if J.social and J.social.inBook and J.social.inBook(sender) and type(j.people) == "table" then
            local p = j.people[sender]
            if type(p) == "table" then p.letters = n0(p.letters) + 1 end
          end
        end
      end
    end
  end
  L.seeded = true
  -- keep the newest 200 keys
  local keys = {}
  for k, t in pairs(L.keys) do keys[#keys + 1] = { k, n0(t) } end
  if #keys > 200 then
    table.sort(keys, function(a, b) return a[2] > b[2] end)
    for i = 201, #keys do L.keys[keys[i][1]] = nil end
  end
end

----------------------------------------------------------------------------
-- Broken gear
----------------------------------------------------------------------------
local BROKEN = {
  "%item% gave out at last, in %zone%. Red on the paper doll, and a long walk to a smith",
  "Your %item% broke in %zone%. It had been warning you for a while",
  "Somewhere in %zone%, %item% finally fell apart. The smiths will be pleased",
  "%Item% is broken. You fought on in %zone% looking a little more ragged",
}
local BROKEN_MANY = {
  "%n% pieces of your gear broke at once in %zone%. You were holding it together with string by the end",
  "Half your kit gave out in %zone%: %n% broken pieces. Time for the smith, past time really",
  "%N% pieces of armour broke in %zone%. You looked like a scarecrow and fought like one",
}
local wasBroken = {}
function Mo.checkDurability()
  if not GetInventoryItemDurability then return end
  local j = journal()
  local new, count, name = 0, 0, nil
  for slot = 1, 18 do
    local ok, cur, max = pcall(GetInventoryItemDurability, slot)
    cur, max = ok and tonumber(cur) or nil, ok and tonumber(max) or nil
    local broken = cur and max and max > 0 and cur <= 0
    if broken then
      count = count + 1
      if not wasBroken[slot] then
        new = new + 1
        name = name or itemName(try(GetInventoryItemLink, "player", slot))
      end
    end
    wasBroken[slot] = broken or nil
  end
  local first = not Mo.durabilitySeen
  Mo.durabilitySeen = true
  if first or new == 0 or j.brokenDay == today() then return end -- what was already broken at login is no news
  j.brokenDay = today()
  tally("broken", new)
  local vars = { zone = zone(), item = name or "a piece of your armour", Item = capital(name or "a piece of your armour"),
    n = say(count), N = capital(say(count)) }
  J.add("broken", pick(count >= 3 and BROKEN_MANY or BROKEN, "broken" .. now(), "broken", vars),
    count >= 3 and (count .. " pieces broken") or "Broken gear", { who = name })
end

----------------------------------------------------------------------------
-- Out of breath
----------------------------------------------------------------------------
local BREATH = {
  "Came up for air in %zone% with a heartbeat to spare. The water nearly kept you",
  "Broke the surface in %zone% gasping, the last of your breath gone. Too close",
  "Your lungs were burning by the time you found the surface in %zone%",
  "Nearly drowned in %zone%. Whatever you were after down there, it wasn't worth that",
}
local breath
function Mo.breathStart(timer, value, max)
  if timer ~= "BREATH" then return end
  value, max = n0(value), n0(max)
  if max <= 0 then return end
  breath = { max = max, min = value }
end
function Mo.breathTick()
  if not breath then return end
  local v = GetMirrorTimerProgress and try(GetMirrorTimerProgress, "BREATH")
  v = tonumber(v)
  if v and not (issecretvalue and issecretvalue(v)) then breath.min = math.min(breath.min, v) end
end
function Mo.breathStop(timer)
  if timer ~= "BREATH" or not breath then return end
  local b = breath
  breath = nil
  if b.min / b.max > Mo.BREATH_SHARE then return end
  if try(UnitIsDeadOrGhost, "player") then return end
  local j = journal()
  if now() - n0(j.breathAt) < Mo.BREATH_GAP then return end
  j.breathAt = now()
  tally("breath")
  J.add("breath", pick(BREATH, "breath" .. now(), "breath", { zone = zone() }), "A close call under water")
end

----------------------------------------------------------------------------
-- Talents
----------------------------------------------------------------------------
local TALENT_FIRST = {
  "Spent your first talent point, on %t%. The road forks here, and you chose",
  "Your first talent point went into %t%. Every legend starts with one",
  "%T%: your first talent. Small, but entirely yours",
}
local TALENT_CAP = {
  "Reached the deepest talent of %tree%: %t%. A long climb down one road",
  "%T% learned, the last talent of the %tree% tree. The path is chosen, and walked to its end",
  "The heart of %tree% is yours now: %t%",
}
local TALENT_31 = {
  "Thirty-one points in %tree%. There is no doubt now what kind of hero you are",
  "%Tree% has thirty-one of your points. A specialist, through and through",
}
local TALENT_RESPEC = {
  "Unlearned your talents and started over. A new road, chosen with older eyes",
  "Paid the trainer to forget it all. Sometimes the second path is the right one",
  "Your talents were wiped clean today. %N% points, waiting to be spent again",
}
function Mo.readTalents()
  local ranks = ns.traitRanks and ns.traitRanks()
  local _, class = try(UnitClass, "player")
  local tree = ns.talentTrees and class and ns.talentTrees[class]
  if type(ranks) ~= "table" or type(tree) ~= "table" or type(tree.talents) ~= "table" then return nil end
  local total, perTab, deepest, deepestRow, firstName = 0, {}, {}, {}, nil
  for _, t in ipairs(tree.talents) do
    deepestRow[t.tab] = math.max(deepestRow[t.tab] or 0, n0(t.row))
  end
  for _, t in ipairs(tree.talents) do
    local r = n0(ranks[(t.name or ""):lower()])
    if r > 0 then
      total = total + r
      perTab[t.tab] = n0(perTab[t.tab]) + r
      firstName = firstName or t.name
      if n0(t.row) == deepestRow[t.tab] then deepest[t.tab] = t.name end
    end
  end
  return { total = total, perTab = perTab, deepest = deepest, tabs = tree.tabs or {}, any = firstName }
end
function Mo.checkTalents()
  local r = Mo.readTalents()
  if not r then return end
  local j = journal()
  local seen = j.talentSeen
  if type(seen) ~= "table" then
    -- the first good read: what is already spent is old news
    seen = { total = r.total, first = r.total > 0 or nil, caps = {}, t31 = {} }
    for tab, name in pairs(r.deepest) do seen.caps[tab] = name end
    for tab, n in pairs(r.perTab) do if n >= 31 then seen.t31[tab] = true end end
    j.talentSeen = seen
    return
  end
  seen.caps = type(seen.caps) == "table" and seen.caps or {}
  seen.t31 = type(seen.t31) == "table" and seen.t31 or {}
  local before = n0(seen.total)
  if before - r.total >= Mo.RESPEC_DROP then
    tally("respecs")
    local n = say(before)
    J.add("talent", pick(TALENT_RESPEC, "respec" .. now(), "talent", { n = n, N = capital(n) }), "A fresh start", { n = 0 })
    seen.caps, seen.t31 = {}, {}
  elseif not seen.first and r.total > 0 and r.any then
    seen.first = true
    J.add("talent", pick(TALENT_FIRST, "talentfirst", "talent", { t = r.any, T = capital(r.any) }), "First talent point", { who = r.any, n = 1 })
  end
  for tab, name in pairs(r.deepest) do
    if not seen.caps[tab] then
      seen.caps[tab] = name
      local treeName = plain(r.tabs[tab] or "your tree")
      J.add("talent", pick(TALENT_CAP, "talentcap" .. name, "talent", { t = name, T = capital(name), tree = treeName }),
        "The deepest talent of " .. treeName, { who = name, n = 2 })
    end
  end
  for tab, n in pairs(r.perTab) do
    if n >= 31 and not seen.t31[tab] then
      seen.t31[tab] = true
      local treeName = plain(r.tabs[tab] or "one tree")
      J.add("talent", pick(TALENT_31, "talent31" .. tab, "talent", { tree = treeName, Tree = capital(treeName) }),
        "31 points in " .. treeName, { who = treeName, n = 31 })
    end
  end
  seen.total = r.total
end

----------------------------------------------------------------------------
-- Loot rolls
----------------------------------------------------------------------------
local ROLL_LOST = {
  "Rolled Need on %item% and watched %who% win it. The dice owe you one",
  "%Who% took %item% from under your nose on the roll. You smiled. Mostly",
  "Lost %item% to %who% on the dice. It would have looked better on you",
  "Needed %item%, rolled, and lost it to %who%. There will be other drops. Probably",
}
local ROLL_WON = {
  "Won %item% on the roll in %zone%. The dice were kind",
  "The dice came up for you: %item%, won in %zone%",
  "Rolled for %item% in %zone% and won it fair and square",
}
local ROLL_HUNDRED = {
  "Rolled a perfect hundred for %item%. Nobody argued",
  "A hundred on the dice for %item%. Somebody up there likes you",
}
local ROLL_ONE = {
  "Rolled a one for %item%. A one. The party was very kind about it",
  "The dice gave you a single, lonely one for %item%",
}
local rolled = {} -- item name -> { t, need }
local function rollDay(key)
  local j = journal()
  j.rollDays = type(j.rollDays) == "table" and j.rollDays or {}
  if j.rollDays[key] == today() then return false end
  j.rollDays[key] = today()
  return true
end
function Mo.lootLine(text)
  local R = J.tales and J.tales.read
  if type(text) ~= "string" or not R then return end
  local a = R(text, "LOOT_ROLL_NEED_SELF", "You have selected Need for: %s")
  if a and a[1] then rolled[itemName(a[1]) or "?"] = { t = now(), need = true }; return end
  a = R(text, "LOOT_ROLL_GREED_SELF", "You have selected Greed for: %s")
  if a and a[1] then rolled[itemName(a[1]) or "?"] = { t = now(), need = false }; return end
  a = R(text, "LOOT_ROLL_ROLLED_NEED", "Need Roll - %d for %s by %s") or R(text, "LOOT_ROLL_ROLLED_GREED", "Greed Roll - %d for %s by %s")
  if a and a[1] and a[3] and J.isMe and J.isMe(a[3]) then
    local n, item = tonumber((tostring(a[1]):gsub("[,%.]", ""))), itemName(a[2])
    if item and (n == 100 or n == 1) and rollDay("roll" .. n) then
      tally(n == 100 and "hundreds" or "ones")
      J.add("roll", pick(n == 100 and ROLL_HUNDRED or ROLL_ONE, "roll" .. n .. now(), "roll", { item = item }),
        n == 100 and "A perfect roll" or "Rolled a one", { who = item, n = n })
    end
    return
  end
  a = R(text, "LOOT_ROLL_YOU_WON", "You won: %s")
  if a and a[1] then
    local item, q = itemName(a[1]), itemQuality(a[1])
    rolled[item or "?"] = nil
    if item and not (J.inInstance and J.inInstance()) and (q or 2) >= 2 then
      tally("rollsWon")
      J.add("roll", pick(ROLL_WON, "rollwon" .. item, "roll", { item = item, zone = zone() }), "Won on a roll", { who = item, iq = q })
    end
    return
  end
  a = R(text, "LOOT_ROLL_WON", "%s won: %s")
  if a and a[1] and a[2] and not (J.isMe and J.isMe(a[1])) then
    local item, q = itemName(a[2]), itemQuality(a[2])
    local mine = item and rolled[item]
    rolled[item or "?"] = nil
    if mine and mine.need and now() - mine.t <= Mo.ROLL_WAIT and ((q or 2) >= 3 or rollDay("lost")) then
      local who = J.companions and J.companions.nameText and J.companions.nameText(a[1]) or plain(a[1])
      tally("rollsLost")
      J.add("roll", pick(ROLL_LOST, "rolllost" .. item, "roll", { item = item, who = who, Who = capital(who) }),
        "Lost the roll to " .. who, { who = item, iq = q })
    end
  end
end

----------------------------------------------------------------------------
-- Filters, layers, cards, chapters, trophies
----------------------------------------------------------------------------
do
  local F = J.FILTER_KINDS
  if type(F) == "table" then
    if F[3] then F[3].breath = true; F[3].roll = true end
    if F[4] then F[4].jubilee = true; F[4].talent = true; F[4].broken = true; F[4].roll = true end
    if F[5] then F[5].letter = true; F[5].roll = true end
    if F[6] then F[6].jubilee = true end
    if F[7] then F[7].breath = true; F[7].broken = true end
  end
  for _, lay in ipairs(type(J.LAYERS) == "table" and J.LAYERS or {}) do
    if lay.kinds then
      if lay.key == "fortunes" then lay.kinds.jubilee = true; lay.kinds.talent = true; lay.kinds.broken = true; lay.kinds.roll = true end
      if lay.key == "fellowship" then lay.kinds.letter = true end
      if lay.key == "falls" then lay.kinds.breath = true end
    end
  end
  local Lr = J.lore
  if Lr and type(Lr.CARD_KINDS) == "table" then
    Lr.CARD_KINDS.jubilee = "An anniversary of the road"
    Lr.CARD_KINDS.letter = "A letter"
    Lr.CARD_KINDS.talent = "A turn in the road"
  end
  if type(J.HIGHLIGHT) == "table" then
    J.HIGHLIGHT.jubilee, J.HIGHLIGHT.talent, J.HIGHLIGHT.letter = 6, 5, 4
    J.HIGHLIGHT.breath, J.HIGHLIGHT.roll, J.HIGHLIGHT.broken = 4, 3, 3
  end
end

local Vo = J.voice
if Vo and Vo.M and Vo.noticers then
  local NEW = {
    moLetter = {
      chronicle = { "Word came by post from %who%, and %name% kept the letter.", "A letter from %who% reached %name% in this chapter.",
        "The mail brought %name% a letter from %who%." },
      fireside = { "And %who% wrote to you. A real letter, at a real mailbox.", "You got mail from %who% this level. Somebody was thinking of you.",
        "There was a letter from %who% in the box. You pretended not to be pleased." },
      bard = { "A letter crossed the land to find the hero, from the hand of %who%.", "From %who% came a letter, carried mile on mile.",
        "Ink from a friend: %who% wrote, and the hero read." } },
    moBroken = {
      chronicle = { "The gear of %name% was worn past mending: %item% broke.", "Hard use told: %item% gave out before the chapter's end.",
        "The record notes %item% broken in the field." },
      fireside = { "And your %item% fell apart. You'd been ignoring the smith, hadn't you?", "Your %item% broke. Red, all of it, and you kept going anyway.",
        "Something had to give, and it was the %item%." },
      bard = { "The armour wore thin as the road was long, and %item% broke at last.", "Even steel tires: the %item% gave way.",
        "The %item% fell to pieces, worn through by the song." } },
    moBreath = {
      chronicle = { "Under the water %name% nearly drowned, and surfaced with nothing to spare.", "The water nearly claimed %name%; the surface came just in time." },
      fireside = { "And you nearly drowned. The water doesn't care how high your level is.", "Remember the bit under the water? You were one bubble from the graveyard." },
      bard = { "The deep water held the hero close, and let go at the last.", "Down in the dark water the breath ran out, and still the hero rose." } },
    moTalent = {
      chronicle = { "The first talent of %name% was chosen: %t%.", "At level ten the road forked, and %name% chose %t%." },
      fireside = { "Your first talent point went into %t%. A big moment, honestly.", "You picked %t% for your very first talent. Good call." },
      bard = { "The first gift of the talents: %t%, chosen and kept.", "The hero's first talent was chosen, and it was %t%." } },
    moCapstone = {
      chronicle = { "%name% reached the deepest talent of %tree%: %t%.", "The %tree% tree was climbed to its root: %t%." },
      fireside = { "And you got %t%, the very bottom of the %tree% tree. All that waiting paid off.",
        "%t% at last. You've been eyeing that since level ten." },
      bard = { "Deep in the %tree% tree the last talent waited, and the hero claimed it: %t%.", "The hero followed the %tree% talents to their very end, and there was %t%." } },
    moRespec = {
      chronicle = { "%name% unlearned every talent and chose again.", "The talents were wiped clean, and the choosing began anew." },
      fireside = { "You paid to forget your talents and start over. Brave, or indecisive.", "A fresh start on the talents. No shame in it." },
      bard = { "The old talents were let go, and new ones chosen in their place.", "The hero unlearned every talent and chose them all again." } },
    moRoll = {
      chronicle = { "On the dice %name% lost %item% to %who%.", "%who% won %item% where %name% had needed it." },
      fireside = { "And %who% won %item% off you on the roll. Still sore about that one?", "You lost %item% to %who% on the dice. It happens. It still stings." },
      bard = { "The dice turned against the hero, and %item% went with %who%.", "Fortune favoured %who% that day: %item% was theirs." } },
    moRollWon = {
      chronicle = { "On the dice %name% won %item%.", "Fortune gave %name% %item% on a roll." },
      fireside = { "And you won %item% on the roll. The dice do like you sometimes.", "The dice handed you %item%. Don't let it go to your head." },
      bard = { "The dice spun, and %item% fell to the hero.", "Fortune smiled, and %item% was won." } },
    moJubilee = {
      chronicle = { "In this chapter the journal marked %days% on the road.", "The record turned %days% old during this chapter." },
      fireside = { "And somewhere in here, the book turned %days% old. Happy anniversary to you.", "This was the level the journal turned %days% old." },
      bard = { "%Days% the song had run, and the verse paused to mark it.", "The book grew %days% old, and the song did not slow." } },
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
    local letter, broken, breathe, first, cap, respec, lost, won, jub
    for _, e in ipairs(c.events) do
      if e.k == "letter" and type(e.who) == "string" then letter = letter or e
      elseif e.k == "broken" then broken = broken or e
      elseif e.k == "breath" then breathe = breathe or e
      elseif e.k == "talent" then
        if n0(e.n) == 1 then first = e elseif n0(e.n) == 2 then cap = e elseif e.n == 0 then respec = e end
      elseif e.k == "roll" and type(e.who) == "string" then
        if type(e.d) == "string" and e.d:find("^Lost") then lost = lost or e
        elseif type(e.d) == "string" and e.d:find("^Won") then won = won or e end
      elseif e.k == "jubilee" then jub = e end
    end
    local function nm(s)
      return J.companions and J.companions.nameText and J.companions.nameText(s) or plain(s)
    end
    if letter then c.add(3, 6, "moLetter", { who = nm(letter.who) }) end
    if broken then
      local item = type(broken.who) == "string" and plain(broken.who) or "armour"
      c.add(2, 5, "moBroken", { item = item })
    end
    if breathe then c.add(4, 5, "moBreath", {}) end
    if first and type(first.who) == "string" then c.add(5, 3, "moTalent", { t = plain(first.who) }) end
    if cap and type(cap.who) == "string" then
      local tree = type(cap.d) == "string" and cap.d:match("of (.+)$") or "its tree"
      c.add(7, 3, "moCapstone", { t = plain(cap.who), tree = plain(tree) })
    end
    if respec then c.add(5, 3, "moRespec", {}) end
    if lost then
      local who = type(lost.d) == "string" and lost.d:match("to (.+)$") or "another"
      c.add(3, 6, "moRoll", { item = plain(lost.who), who = plain(who) })
    elseif won then
      c.add(2, 6, "moRollWon", { item = plain(won.who) })
    end
    if jub and type(jub.who) == "string" then
      local d = plain(jub.who)
      c.add(6, 8, "moJubilee", { days = d, Days = capital(d) })
    end
  end
end

-- Trophies: SMALL MERCIES AND MISFORTUNES
local function mercies(V, y)
  local U, C, W = V.U, V.C, V.W
  local j = journal()
  local t = j.mtally
  local rows = {}
  local function row(icon, label, value) if n0(value) > 0 then rows[#rows + 1] = { icon, label, value } end end
  row(J.ICON.letter, "Letters from friends", t.letters)
  row(J.ICON.roll, "Rolls won outside dungeons", t.rollsWon)
  row(J.ICON.roll, "Needs lost to others", t.rollsLost)
  row(J.ICON.roll, "Perfect hundreds", t.hundreds)
  row(J.ICON.roll, "Rolled a one", t.ones)
  row(J.ICON.broken, "Pieces of gear worn to nothing", t.broken)
  row(J.ICON.breath, "Near drownings", t.breath)
  row(J.ICON.talent, "Talents unlearned and chosen again", t.respecs)
  local jubs = {}
  for _, d in ipairs(Mo.JUBILEES) do if j.jubilee[d] then jubs[#jubs + 1] = d end end
  if #rows == 0 and #jubs == 0 then return y end
  y = y + U.sectionTitle("SMALL MERCIES AND MISFORTUNES", y)
  for _, r in ipairs(rows) do
    U.icon(r[1], 10, y, 18)
    U.T(r[2], 34, y + 2, W - 110, "small", C.ink)
    U.T(ns.thousands(n0(r[3])), W - 80, y + 2, 70, "small", C.gold, "RIGHT")
    y = y + 22
  end
  if #jubs > 0 then
    local first = Mo.firstDay(j)
    local age = first and math.floor((now() - first) / 86400) or 0
    y = y + U.T("The journal is " .. (age == 1 and "one day" or (ns.thousands(age) .. " days")) .. " old"
      .. (#jubs > 0 and (", and has marked " .. jubileeName(jubs[#jubs]) .. " on the road.") or "."), 10, y + 4, W - 20, "small", C.inkSoft) + 10
  end
  return y + 6
end
J.moreTrophies = J.moreTrophies or {}
J.moreTrophies[#J.moreTrophies + 1] = mercies

----------------------------------------------------------------------------
-- Start
----------------------------------------------------------------------------
local frame
function ns.startJourneyMoments()
  if frame then return end
  journal()
  frame = CreateFrame("Frame")
  for _, ev in ipairs({ "MAIL_SHOW", "MAIL_INBOX_UPDATE", "UPDATE_INVENTORY_DURABILITY", "MIRROR_TIMER_START", "MIRROR_TIMER_STOP",
    "CHARACTER_POINTS_CHANGED", "TRAIT_CONFIG_UPDATED", "PLAYER_LEVEL_UP", "CHAT_MSG_LOOT" }) do
    pcall(frame.RegisterEvent, frame, ev)
  end
  if ns.perfWatch then ns.perfWatch(frame, "JourneyMoments.lua") end
  frame:SetScript("OnEvent", function(_, event, a, b, c)
    local ok, err = pcall(function()
      if event == "MAIL_SHOW" or event == "MAIL_INBOX_UPDATE" then return Mo.readInbox()
      elseif event == "UPDATE_INVENTORY_DURABILITY" then return Mo.checkDurability()
      elseif event == "MIRROR_TIMER_START" then return Mo.breathStart(a, b, c)
      elseif event == "MIRROR_TIMER_STOP" then return Mo.breathStop(a)
      elseif event == "CHAT_MSG_LOOT" then return Mo.lootLine(a)
      elseif event == "PLAYER_LEVEL_UP" then ns.after(3, function() pcall(Mo.checkTalents) end)
      else ns.after(1, function() pcall(Mo.checkTalents) end) end
    end)
    if not ok and not Mo.errored then Mo.errored = true; ns.sayAs("journey", "journey moments error: " .. plain(err)) end
  end)
  ns.after(6, function()
    pcall(Mo.checkJubilee)
    pcall(Mo.checkTalents)
    pcall(Mo.checkDurability)
  end)
  ns.every(0.5, function() if breath then pcall(Mo.breathTick) end end)
  ns.every(300, function() pcall(Mo.checkJubilee) end)
end

function ns.journeyMomentsDebugLines()
  local j = journal()
  local parts = {}
  for k, v in pairs(j.mtally) do parts[#parts + 1] = k .. " " .. tostring(v) end
  table.sort(parts)
  local seen = j.talentSeen
  return { "journey moments: " .. (#parts > 0 and table.concat(parts, ", ") or "nothing yet")
    .. ", talents " .. (type(seen) == "table" and (n0(seen.total) .. " points seen") or "not read")
    .. ", letters " .. (j.letters.seeded and "read" or "not read yet") .. (Mo.errored and " (an error was reported)" or "") }
end
