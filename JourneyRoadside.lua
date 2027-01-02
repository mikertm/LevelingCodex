-- JourneyRoadside.lua: the small firsts of the road (J.roadside, Rs; after JourneyWeather.lua).
--   knack   the first time you use one of your class's signature arts (Rs.KNACKS: a druid's forms,
--           a warlock's demons, a mage's first teleport, a shaman's Ghost Wolf...), and only for an art
--           the journal saw you learn (journey.learned, JourneyExplore.lua), so an old character's
--           first cast after installing the Codex is never called a first
--   tame    a hunter's new pet: Tame Beast, then a new pet within Rs.TAME_WAIT seconds
--           (journey.tames, the newest Rs.TAMES_KEPT)
--   repair  the first repair bill, then a new dearest bill of at least Rs.REPAIR_MIN copper, told at most
--           every Rs.REPAIR_GAP seconds (GetRepairAllCost at MERCHANT_SHOW against MERCHANT_CLOSED;
--           journey.repairs = { n, total, best, told })
-- Chapters also get the road: miles walked at that level from the trail (roadLong / roadShort / roadRecord,
-- Rs.chapterYards; steps over J.FLY_STEP_YD left out).
-- The Codex's own repairs come through ns.vendor.onRepaired (wrapped at start).
-- English spell names only: another language matches nothing and writes nothing. Chapters, Today's
-- entry and Trophies (TRICKS OF THE TRADE) tell them. ASCII, our own wording, all pcall'd.
local _, ns = ...
local Q = ns.quests
local J = ns.journey
if not J then return end
local function try(...) return Q.try(...) end

local Rs = {}
J.roadside = Rs

Rs.REPAIR_MIN = 2000          -- copper: a dearest bill under 20s is no story
Rs.REPAIR_GAP = 3 * 86400     -- a new dearest bill is told at most every three days
Rs.TAME_WAIT = 40             -- seconds after Tame Beast for the new pet to answer
Rs.TAMES_KEPT = 20

J.ICON.knack = "INV_Misc_Book_11"
J.ICON.tame = "Ability_Hunter_BeastTaming"
J.ICON.repair = "Trade_BlackSmithing"
J.KEEP.knack = true
J.KEEP.tame = true

local function plain(s) return Q.plain(tostring(s or "")) end
local function now() return J.now() end
local function n0(v) return tonumber(v) or 0 end
local function journal()
  local j = J.data()
  if type(j.knacks) ~= "table" then j.knacks = {} end
  if type(j.tames) ~= "table" then j.tames = {} end
  if type(j.repairs) ~= "table" then j.repairs = { n = 0, total = 0, best = 0 } end
  return j
end
local function zone()
  local _, land = J.here()
  return land and plain(land) or "the wilds"
end
local function pick(lines, seed, kind, vars)
  if J.fresh then return J.fresh(lines, seed, kind, vars) end
  return J.fill(J.pick(lines, seed), vars)
end
local function money(c)
  return ns.money and ns.money(c) or (tostring(c) .. "c")
end

----------------------------------------------------------------------------
-- The arts worth a line the first time (English names; "Teleport" and "Portal" cover every city)
----------------------------------------------------------------------------
Rs.KNACKS = {
  ["Summon Voidwalker"] = { icon = "Spell_Shadow_SummonVoidWalker",
    "Called up your first Voidwalker in %zone%. It loomed, sighed and got to work",
    "A Voidwalker answered your summons for the first time, in %zone%. It did not look pleased to be there" },
  ["Summon Succubus"] = { icon = "Spell_Shadow_SummonSuccubus",
    "Summoned a Succubus for the first time, in %zone%. She had opinions about your armour",
    "Your first Succubus stepped out of the shadows in %zone%, whip already in hand" },
  ["Summon Felhunter"] = { icon = "Spell_Shadow_SummonFelHunter",
    "Bound your first Felhunter in %zone%. It sniffed the air for magic and found yours",
    "A Felhunter came to heel for the first time, in %zone%" },
  ["Ritual of Summoning"] = { icon = "Spell_Shadow_Twilight",
    "Opened your first summoning portal in %zone%. Somebody owes you a favour now",
    "Pulled a friend across the world for the first time, from %zone%" },
  ["Bear Form"] = { icon = "Ability_Racial_BearForm",
    "Took the shape of the bear for the first time, in %zone%. Everything looked smaller, and tastier",
    "Fur, claws and a growl you didn't know you had: your first Bear Form, in %zone%" },
  ["Cat Form"] = { icon = "Ability_Druid_CatForm",
    "Went on four soft feet for the first time, in %zone%. Cat Form suits you",
    "Your first Cat Form, in %zone%. You resisted the urge to knock something off a table" },
  ["Aquatic Form"] = { icon = "Ability_Druid_AquaticForm",
    "Slipped into the water of %zone% as a seal for the first time",
    "Your first Aquatic Form, in %zone%: no more holding your breath" },
  ["Travel Form"] = { icon = "Ability_Druid_TravelForm",
    "Ran as the cheetah for the first time, across %zone%",
    "Your first Travel Form carried you over %zone% faster than any boots" },
  ["Moonkin Form"] = { icon = "Spell_Nature_ForceOfNature",
    "Became the moonkin for the first time, in %zone%. Dignity is overrated",
    "Feathers, antlers and starlight: your first Moonkin Form, in %zone%" },
  ["Ghost Wolf"] = { icon = "Spell_Nature_SpiritWolf",
    "Ran as a spirit wolf for the first time, through %zone%",
    "Your first Ghost Wolf, in %zone%. The road felt shorter at once" },
  ["Reincarnation"] = { icon = "Spell_Nature_Reincarnation",
    "Refused to stay dead for the first time, in %zone%: Reincarnation",
    "Stood back up from your own death in %zone%, by your own power. A first" },
  ["Astral Recall"] = { icon = "Spell_Nature_AstralRecal",
    "Stepped between the winds for the first time, from %zone% back home",
    "Your first Astral Recall carried you out of %zone% in a gust of spirit" },
  ["Defensive Stance"] = { icon = "Ability_Warrior_DefensiveStance",
    "Set your feet and raised your shield in Defensive Stance for the first time, in %zone%",
    "Learned to stand like a wall: your first Defensive Stance, in %zone%" },
  ["Berserker Stance"] = { icon = "Ability_Racial_Avatar",
    "Let the fury out in Berserker Stance for the first time, in %zone%",
    "Your first Berserker Stance, in %zone%. Thinking got simpler" },
  ["Feign Death"] = { icon = "Ability_Rogue_FeignDeath",
    "Played dead for the first time in %zone%. Convincingly",
    "Dropped to the ground in %zone% and fooled everyone: your first Feign Death" },
  ["Aspect of the Cheetah"] = { icon = "Ability_Mount_JungleTiger",
    "Took the Aspect of the Cheetah for the first time, and %zone% flew by",
    "Your first run as the cheetah's aspect, across %zone%" },
  ["Eyes of the Beast"] = { icon = "Ability_EyeOfTheOwl",
    "Looked out through your pet's eyes for the first time, in %zone%",
    "Saw %zone% from knee height for the first time: Eyes of the Beast" },
  ["Divine Shield"] = { icon = "Spell_Holy_DivineIntervention",
    "Wrapped yourself in Divine Shield for the first time, in %zone%. Nothing could touch you",
    "The Light shielded you completely for the first time, in %zone%" },
  ["Lay on Hands"] = { icon = "Spell_Holy_LayOnHands",
    "Poured all of yourself into Lay on Hands for the first time, in %zone%",
    "Your first Lay on Hands, in %zone%. Somebody is alive because of it" },
  ["Polymorph"] = { icon = "Spell_Nature_Polymorph",
    "Turned your first foe into a sheep, in %zone%. It looked baffled",
    "Your first Polymorph, in %zone%. One less problem, one more sheep" },
  ["Evocation"] = { icon = "Spell_Nature_Purge",
    "Drew in the raw arcane for the first time with Evocation, in %zone%",
    "Your first Evocation, in %zone%: empty, then full again" },
  ["Teleport"] = { icon = "Spell_Arcane_TeleportStormWind",
    "Folded the world for the first time: a teleport out of %zone%",
    "Your first teleport, out of %zone% in a flash. No more long walks home" },
  ["Portal"] = { icon = "Spell_Arcane_PortalStormWind",
    "Opened your first portal in %zone%, and friends stepped through it",
    "Tore a doorway through the world for the first time, in %zone%" },
  ["Vanish"] = { icon = "Ability_Vanish",
    "Vanished in a puff of smoke for the first time, in %zone%",
    "Your first Vanish, in %zone%. Now you see you, now you don't" },
  ["Blind"] = { icon = "Spell_Shadow_MindSteal",
    "Threw blinding powder for the first time, in %zone%. Rude, effective",
    "Your first Blind, in %zone%. Somebody is still rubbing their eyes" },
  ["Pick Lock"] = { icon = "Spell_Nature_MoonKey",
    "Picked your first lock, in %zone%. It gave with a satisfying click",
    "A locked box met your picks for the first time, in %zone%" },
  ["Mind Control"] = { icon = "Spell_Shadow_ShadowWordDominate",
    "Took hold of another mind for the first time, in %zone%",
    "Your first Mind Control, in %zone%. They will not remember it fondly" },
  ["Levitate"] = { icon = "Spell_Holy_LayOnHands",
    "Floated for the first time, in %zone%. Gravity, briefly, was optional",
    "Your first Levitate, in %zone%: a gentle step onto thin air" },
  ["Mind Vision"] = { icon = "Spell_Holy_MindVision",
    "Saw through another's eyes for the first time, in %zone%",
    "Your first Mind Vision, in %zone%. Everyone looks different from the inside" },
}
-- "Teleport: Ironforge" -> "Teleport"
function Rs.knackKey(name)
  if type(name) ~= "string" then return nil end
  if name:find("^Teleport:") then return "Teleport" end
  if name:find("^Portal:") then return "Portal" end
  if Rs.KNACKS[name] then return name end
end
-- the journal watched you learn it (any teleport or portal for those two)
local function learnedHere(j, key)
  if type(j.learned) ~= "table" then return false end
  if key == "Teleport" or key == "Portal" then
    for name in pairs(j.learned) do
      if type(name) == "string" and name:find("^" .. key .. ":") then return true end
    end
    return false
  end
  return j.learned[key] ~= nil
end

function Rs.knack(name)
  local key = Rs.knackKey(name)
  if not key then return end
  local j = journal()
  if j.knacks[key] then return end
  if not learnedHere(j, key) then
    j.knacks[key] = { t = now(), l = J.level and J.level() or nil, old = true }
    return
  end
  local z = zone()
  local def = Rs.KNACKS[key]
  local text = pick(def, "knack" .. key, "knack", { zone = z })
  j.knacks[key] = { t = now(), l = J.level and J.level() or nil, z = z }
  return J.add("knack", text, "First time: " .. key, { who = key })
end

----------------------------------------------------------------------------
-- Taming
----------------------------------------------------------------------------
local TAME_FIRST = { "Tamed your first beast in %zone%: %pet%, %afam% who decided you'd do",
  "Your first companion beast, %pet% the %fam%, followed you out of %zone%",
  "Held out a hand to a wild %fam% in %zone%, and %pet% took it. Your first pet" }
local TAME = { "Tamed %pet%, %afam% of %zone%", "A new friend from %zone%: %pet% the %fam%",
  "Won over a wild %fam% in %zone%. You called it %pet%", "%pet% the %fam% joined you in %zone% after a long, patient stare",
  "Calmed %afam% in %zone% and named it %pet%" }
local TAME_KIND = {
  Cat = { "Tamed %pet%, a %fam% of %zone%, all claws and purring", "%pet% the %fam% padded out of %zone% at your heel" },
  Wolf = { "%pet% the %fam% joined your pack in %zone%", "Tamed a wolf in %zone%; %pet% howled about it" },
  Bear = { "Tamed %pet%, a bear of %zone%, and gained a very large friend", "%pet% the %fam% lumbered out of %zone% behind you" },
  Boar = { "Tamed %pet%, a boar of %zone%, mostly tusk and temper", "%pet% the %fam% snorted, and followed you out of %zone%" },
  Raptor = { "Tamed %pet%, a raptor of %zone%, and counted your fingers afterwards", "%pet% the %fam% chose you in %zone%. Lucky you" },
  Owl = { "Tamed %pet%, an owl of %zone%, who sees everything", "%pet% the owl settled on your shoulder in %zone%" },
  Crab = { "Tamed %pet%, a crab of %zone%. It walks sideways and so, now, do you", "%pet% the crab clicked its claws and joined you in %zone%" },
  Turtle = { "Tamed %pet%, a turtle of %zone%. Slow and steady", "%pet% the turtle came along from %zone%, eventually" },
  Spider = { "Tamed %pet%, a spider of %zone%. Some of your friends have stopped visiting",
    "%pet% the spider skittered after you out of %zone%" },
  Gorilla = { "Tamed %pet%, a gorilla of %zone%, and won the argument by a whisker", "%pet% the gorilla beat its chest and followed you out of %zone%" },
}
Rs.TAME_KIND = TAME_KIND
function Rs.tamed(pet, fam)
  pet = plain(pet)
  if pet == "" then return end
  fam = plain(fam)
  if fam == "" then fam = "beast" end
  local j = journal()
  local z = zone()
  local first = #j.tames == 0 and type(j.learned) == "table" and j.learned["Tame Beast"] ~= nil
  local pool = first and TAME_FIRST or TAME_KIND[fam] and (n0(#j.tames) % 2 == 0) and TAME_KIND[fam] or TAME
  local text = pick(pool, "tame" .. pet .. now(), "tame", { pet = pet, fam = fam:lower(), zone = z,
    afam = (fam:lower():match("^[aeiou]") and "an " or "a ") .. fam:lower() })
  table.insert(j.tames, { t = now(), l = J.level and J.level() or nil, name = pet, fam = fam, z = z })
  while #j.tames > Rs.TAMES_KEPT do table.remove(j.tames, 1) end
  j.tameN = n0(j.tameN) + 1
  return J.add("tame", text, pet .. " the " .. fam, { who = pet })
end
local taming
local function petGUID() return try(UnitGUID, "pet") end
local function watchTame()
  if not taming then return end
  local guid = petGUID()
  if guid and guid ~= taming.guid and try(UnitExists, "pet") then
    taming = nil
    return Rs.tamed(try(UnitName, "pet"), try(ns.creatureFamily, "pet"))
  end
  if GetTime() - taming.at > Rs.TAME_WAIT then taming = nil; return end
  ns.after(2, function() pcall(watchTame) end)
end
function Rs.cast(name)
  if name == "Tame Beast" then
    taming = { at = GetTime(), guid = petGUID() }
    ns.after(2, function() pcall(watchTame) end)
    return
  end
  return Rs.knack(name)
end

----------------------------------------------------------------------------
-- Repair bills
----------------------------------------------------------------------------
local REPAIR_FIRST = { "Paid a smith in %zone% to beat the dents out of your armour for the first time: %bill%",
  "Your first repair bill, in %zone%: %bill%. Adventuring is hard on the gear",
  "Handed your battered kit to a smith in %zone% for the first time. %bill%, and it looked new" }
local REPAIR_BIG = { "The dearest repair bill yet, in %zone%: %bill%. The smith smiled for once",
  "Paid %bill% in %zone% to put your armour back together. Something has been hitting you very hard",
  "A record repair in %zone%: %bill%. The smith asked what you'd been fighting",
  "%bill% to the smith of %zone%. Your armour had seen better days, and worse fights" }
local repairBefore
local function repairCost()
  local c = try(GetRepairAllCost)
  return n0(c)
end
function Rs.merchantShow() repairBefore = repairCost() end
function Rs.merchantClosed()
  local before = repairBefore
  repairBefore = nil
  if not before or before <= 0 then return end
  local after = repairCost()
  local bill = before - after
  if bill <= 0 or after > 0 then return end
  return Rs.repaired(bill)
end
function Rs.repaired(bill)
  bill = n0(bill)
  if bill <= 0 then return end
  local j = journal()
  local r = j.repairs
  r.n = n0(r.n) + 1
  r.total = n0(r.total) + bill
  local z = zone()
  local vars = { zone = z, bill = money(bill) }
  if r.n == 1 then
    r.best = bill
    r.told = now()
    return J.add("repair", pick(REPAIR_FIRST, "repair1", "repair", vars), "First repair: " .. money(bill), { n = bill })
  end
  if bill > n0(r.best) then
    r.best = bill
    if bill >= Rs.REPAIR_MIN and now() - n0(r.told) >= Rs.REPAIR_GAP then
      r.told = now()
      return J.add("repair", pick(REPAIR_BIG, "repair" .. bill, "repair", vars), "Dearest repair yet: " .. money(bill), { n = bill })
    end
  end
end

----------------------------------------------------------------------------
-- What a chapter, the day and the trophies say
----------------------------------------------------------------------------
local Vo = J.voice
if Vo and Vo.M and Vo.noticers then
  local NEW = {
    rsKnack = {
      chronicle = { "For the first time %name% used %art%.", "The record marks a first: %art%.", "%Art% was used for the first time in this chapter." },
      fireside = { "And you tried out %art% for the first time. How did it feel?", "First go at %art%. You'll be doing it in your sleep soon.",
        "You finally got to use %art%. About time." },
      bard = { "There was a new art to try, and the hero tried it: %art%.", "For the first time the hero worked %art%.", "%Art% was called upon for the first time in this chapter." } },
    rsTame = {
      chronicle = { "A beast was tamed: %pet% the %fam%.", "%Pet% the %fam% joined %name% in this chapter.",
        "The company grew by one %fam%, %pet% by name." },
      fireside = { "And you tamed %pet%, %afam%. Feed them well.", "%Pet% the %fam% came along this time. Good choice.",
        "You made a friend with fur, or scales: %pet% the %fam%." },
      bard = { "A wild %fam% bent its head to the hero: %pet%.", "%Pet% the %fam% joined the song, tamed by a patient hand.",
        "From the wild came %pet%, and stayed." } },
    rsRepair = {
      chronicle = { "The smiths were paid %bill% to mend what the road had broken.", "Repairs this chapter cost %name% %bill%.",
        "Battered armour went to the anvil, at %bill%." },
      fireside = { "Your armour took a beating; the smith charged %bill% to fix it.", "%Bill% on repairs. The smiths of Azeroth thank you.",
        "You paid %bill% to the smith. That's what you get for standing in front of things." },
      bard = { "Dented steel rang on the anvil, and %bill% was the price.", "The smith's hammer sang, and the purse paid %bill%.",
        "The hero's battered gear was mended, for %bill%." } },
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
  Vo.noticers[#Vo.noticers + 1] = function(c)
    local knack, tame, bill
    for _, e in ipairs(c.events) do
      if e.k == "knack" and type(e.who) == "string" then knack = knack or e.who
      elseif e.k == "tame" and type(e.who) == "string" then tame = e
      elseif e.k == "repair" and n0(e.n) > 0 then bill = math.max(n0(bill), n0(e.n)) end
    end
    if knack then c.add(4, 4, "rsKnack", { art = knack, Art = capital(knack) }) end
    if tame then
      local fam = type(tame.d) == "string" and tame.d:match(" the (.+)$") or "beast"
      c.add(5, 5, "rsTame", { pet = tame.who, Pet = capital(tame.who), fam = fam:lower(), afam = (fam:lower():match("^[aeiou]") and "an " or "a ") .. fam:lower() })
    end
    if bill then
      local b = money(bill)
      c.add(2, 8, "rsRepair", { bill = b, Bill = capital(b) })
    end
  end
end

----------------------------------------------------------------------------
-- The road: miles walked in a chapter, from the trail (no flights, no jumps)
----------------------------------------------------------------------------
local roadCache = {}
function Rs.chapterYards(level)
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

do
  local Vo = J.voice
  if Vo and Vo.M and Vo.noticers then
  local ROAD = {
    roadLong = {
      chronicle = { "By the trail's measure, %name% walked some %mi% miles in this chapter.", "The road of this chapter ran to about %mi% miles on foot." },
      fireside = { "About %mi% miles on foot this level. Your boots have opinions.", "You walked roughly %mi% miles for this one. No wonder you were hungry." },
      bard = { "Some %mi% miles of road went under the hero's boots in this verse.", "Mile on mile, %mi% in all, the road sang beneath the hero." } },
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
    local yd = Rs.chapterYards(c.l)
    local mi = yd / 1760
    if mi >= 2 then
      local best = true
      for l = 1, c.l - 1 do if Rs.chapterYards(l) >= yd then best = false; break end end
      local text = string.format("%.1f", mi):gsub("%.0$", "")
      if best and c.l >= 6 then c.add(3, 6.5, "roadRecord", { mi = text })
      else c.add(1.8, 6.5, "roadLong", { mi = text }) end
    elseif yd > 0 and mi < 1 and #c.events >= 6 then
      c.add(1.2, 6.5, "roadShort", {})
    end
  end
end
end

local function todayWrap()
  if not (J.tales and J.tales.todayLines) or Rs.wrappedToday then return end
  Rs.wrappedToday = true
  local today = J.tales.todayLines
  J.tales.todayLines = function(since)
    local out = today(since)
    local knack, tame
    for _, e in ipairs(J.data().events) do
      if n0(e.t) >= n0(since) then
        if e.k == "knack" and type(e.who) == "string" then knack = e.who
        elseif e.k == "tame" and type(e.who) == "string" then tame = e.who end
      end
    end
    if tame then out[#out + 1] = "You tamed " .. tame .. " today." end
    if knack then out[#out + 1] = "A first today: " .. knack .. "." end
    return out
  end
end

local function tricksCard(V, y)
  local U, C, W = V.U, V.C, V.W
  local j = journal()
  local arts = {}
  for key, rec in pairs(j.knacks) do
    if type(rec) == "table" and not rec.old then arts[#arts + 1] = { key = key, t = n0(rec.t), l = rec.l } end
  end
  local r = j.repairs
  if #arts == 0 and #j.tames == 0 and n0(r.n) == 0 then return y end
  table.sort(arts, function(a, b) return a.t < b.t end)
  y = y + U.sectionTitle("TRICKS OF THE TRADE", y, #arts > 0 and (#arts == 1 and "1 first" or (#arts .. " firsts")) or nil)
  for i, a in ipairs(arts) do
    if i > 8 then
      y = y + U.T("... and " .. (#arts - 8) .. " more.", 10, y, W - 20, "small", C.dim) + 4
      break
    end
    local def = Rs.KNACKS[a.key]
    U.icon(def and def.icon or J.ICON.knack, 10, y - 1, 16, a.key, "First used at level " .. tostring(a.l or "?") .. ".")
    U.T(a.key, 32, y, W - 110, "small", C.ink)
    U.T(a.l and ("level " .. a.l) or "", W - 90, y, 80, "small", C.inkSoft, "RIGHT")
    y = y + 20
  end
  if #j.tames > 0 then
    y = y + 4
    U.T("BEASTS TAMED", 10, y, W - 20, "label", C.inkSoft)
    y = y + 18
    for i = #j.tames, math.max(1, #j.tames - 4), -1 do
      local t = j.tames[i]
      U.T(plain(t.name) .. " the " .. plain(t.fam):lower(), 10, y, W - 110, "small", C.ink)
      U.T(t.z and plain(t.z) or "", W - 150, y, 140, "small", C.inkSoft, "RIGHT")
      y = y + 18
    end
  end
  if n0(r.n) > 0 then
    y = y + 4
    local line = "The smiths have been paid " .. money(n0(r.total)) .. " over " .. (n0(r.n) == 1 and "one repair" or (n0(r.n) .. " repairs"))
      .. "; the dearest bill was " .. money(n0(r.best)) .. "."
    y = y + U.T(line, 10, y, W - 20, "small", C.inkSoft) + 6
  end
  return y + 6
end
J.moreTrophies = J.moreTrophies or {}
J.moreTrophies[#J.moreTrophies + 1] = tricksCard

do
  local F = J.FILTER_KINDS
  if type(F) == "table" and F[4] then F[4].knack = true; F[4].tame = true; F[4].repair = true end
  for _, lay in ipairs(type(J.LAYERS) == "table" and J.LAYERS or {}) do
    if lay.key == "fortunes" and lay.kinds then lay.kinds.knack = true; lay.kinds.tame = true; lay.kinds.repair = true end
  end
  local Lr = J.lore
  if Lr and type(Lr.CARD_KINDS) == "table" then
    Lr.CARD_KINDS.knack = "A first"
    Lr.CARD_KINDS.tame = "A new companion"
  end
end

----------------------------------------------------------------------------
-- Start
----------------------------------------------------------------------------
local frame
local function spellName(id)
  local name = C_Spell and try(C_Spell.GetSpellName, id)
  if not name then name = try(GetSpellInfo, id) end
  return type(name) == "string" and ns.enSpell(name, id) or nil
end
function ns.startJourneyRoadside()
  if frame then return end
  journal()
  todayWrap()
  -- the Codex's own repair at a vendor can come before this frame hears MERCHANT_SHOW
  local V = ns.vendor
  if V and type(V.onRepaired) == "function" and not Rs.wrappedRepair then
    Rs.wrappedRepair = true
    local repaired = V.onRepaired
    V.onRepaired = function(copper)
      repaired(copper)
      repairBefore = nil
      local ok, err = pcall(Rs.repaired, copper)
      if not ok and not Rs.errored then Rs.errored = true; ns.sayAs("journey", "journey roadside error: " .. plain(err)) end
    end
  end
  frame = CreateFrame("Frame")
  for _, ev in ipairs({ "UNIT_SPELLCAST_SUCCEEDED", "MERCHANT_SHOW", "MERCHANT_CLOSED" }) do
    if ev == "UNIT_SPELLCAST_SUCCEEDED" and frame.RegisterUnitEvent then
      pcall(frame.RegisterUnitEvent, frame, ev, "player")
    else
      pcall(frame.RegisterEvent, frame, ev)
    end
  end
  if ns.perfWatch then ns.perfWatch(frame, "JourneyRoadside.lua") end
  frame:SetScript("OnEvent", function(_, event, a, _, c)
    local ok, err = pcall(function()
      if event == "UNIT_SPELLCAST_SUCCEEDED" then
        if a ~= "player" then return end
        return Rs.cast(spellName(c))
      elseif event == "MERCHANT_SHOW" then return Rs.merchantShow()
      elseif event == "MERCHANT_CLOSED" then return Rs.merchantClosed() end
    end)
    if not ok and not Rs.errored then Rs.errored = true; ns.sayAs("journey", "journey roadside error: " .. plain(err)) end
  end)
end

function ns.journeyRoadsideDebugLines()
  local j = journal()
  local k = 0
  for _ in pairs(j.knacks) do k = k + 1 end
  return { string.format("journey roadside: %d arts seen, %d tames, %d repairs%s", k, #j.tames, n0(j.repairs.n),
    Rs.errored and " (an error was reported)" or "") }
end
