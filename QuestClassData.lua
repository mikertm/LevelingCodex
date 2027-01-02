-- Alliance class quests through level 30. See the class quest notes under tools/audits.
-- Short class quests on the way are inserted into the route's sections (`inline`); longer
-- chains are side sections (`side = true`, `class = TOKEN`): listed in the Quests tab and
-- under Missed quests, never the current step unless you pick them.
local B = LevelingCodexQuests.build
LevelingCodexQuests.build = nil
local route = LevelingCodexQuests.ALLIANCE

-- Insert steps into a section after the step that matches (type and quest), or at its end.
local function inline(sectionId, afterType, afterQuest, steps)
  for _, section in ipairs(route.sections) do
    if section.id == sectionId then
      local at = not afterType and #section.steps
      if afterType then
        for i, step in ipairs(section.steps) do
          if step.type == afterType and step.quest == afterQuest then at = i; break end
        end
      end
      assert(at, "class quests: insertion point missing in " .. sectionId)
      for n, step in ipairs(steps) do table.insert(section.steps, at + n, step) end
      return
    end
  end
  error("class quests: no section " .. tostring(sectionId))
end

local function side(section)
  section.side, section.verified = true, false
  route.sections[#route.sections + 1] = section
end

-- Keep a required starter with its class chain so it can be recovered after leveling.
local function takeIntro(sectionId, id)
  for _, section in ipairs(route.sections) do
    if section.id == sectionId then
      local intro, i = {}, 1
      while i <= #section.steps do
        if section.steps[i].quest == id then
          intro[#intro + 1] = table.remove(section.steps, i)
        else
          i = i + 1
        end
      end
      assert(#intro == 2 and intro[1].type == "accept" and intro[2].type == "turnin",
        "class quests: expected an introduction for " .. id)
      return intro
    end
  end
  error("class quests: no section " .. sectionId)
end

-- First demons: pick up at the trainer, do the objective on the existing loop.
do
  local m, at = B.maps, B.at
  local drusilla = at("Drusilla La Salle", 49.87, 42.65, m.elwynn)
  local alamar = at("Alamar Grimm", 28.65, 66.14, m.dunMorogh)
  B.q(1598, "The Stolen Tome", 4, 1, nil, nil, "WARLOCK")
  B.q(1599, "Beginnings", 4, 1, nil, nil, "WARLOCK")
  B.quest[1599].race = "GNOME"
  inline("northshire", "turnin", 3105, { B.accept(1598, drusilla) })
  inline("northshire", "complete", 6, {
    B.objectiveAt(1598, at("Stolen Books", 56.7, 44.0, m.elwynn),
      "Search the stolen books in the Defias camp north of the vineyard.", "Powers of the Void"),
  })
  inline("northshire", "turnin", 6, {
    B.finish(1598, drusilla, "Return the tome to Drusilla in the abbey to learn Summon Imp."),
  })
  inline("coldridge", "turnin", 3115, { B.accept(1599, alamar) })
  inline("coldridge", "complete", 218, {
    B.objectiveAt(1599, at(nil, 30.2, 81.2, m.dunMorogh),
      "While in the troll cave, kill Frostmane Novices until you have all three charms.", "3 Feather Charms"),
  })
  inline("coldridge", "turnin", 3361, {
    B.finish(1599, alamar, "Bring the charms to Alamar inside Anvilmar to learn Summon Imp."),
  })
end

-- Warrior and Paladin
do
  local m, at, q = B.maps, B.at, B.q
  local accept, finish, goal, withItem, action = B.accept, B.finish, B.objectiveAt, B.withItem, B.action
  local warrior, paladin = "WARRIOR", "PALADIN"
  local human, dwarf, gnome, nightElf, skyborne = "HUMAN", "DWARF", "GNOME", "NIGHTELF", "SKYBORNE"
  local dwarfGnome, paladinRaces = { dwarf, gnome }, { human, dwarf }
  local barrens, ashenvale, thousandNeedles = 1413, 1440, 1441
  local extents = LevelingCodexQuests.ALLIANCE.extents
  extents[barrens] = { 10133.333, 6756.25 }
  extents[ashenvale] = { 5766.666, 3843.75 }
  extents[thousandNeedles] = { 4400.0, 2933.333 }

  local warriorSources = {
    "https://www.icy-veins.com/wow-forever/warrior-class-quests",
    "https://questing.wiki/wow-forever/classes/warrior/",
  }
  local paladinSources = {
    "https://www.icy-veins.com/wow-forever/paladin-class-quests",
    "https://questing.wiki/wow-forever/classes/paladin/",
  }
  local function w(id, name, level, min, prev, race)
    q(id, name, level, min, prev, nil, warrior)
    B.quest[id].race = race
  end
  local function p(id, name, level, min, prev, race, forever)
    q(id, name, level, min, prev, forever, paladin)
    B.quest[id].race = race
  end

  local lyria = at("Lyria Du Lac", 41.09, 65.77, m.elwynn)
  local harry = at("Harry Burlguard", 77.13, 53.26, m.stormwind)
  local bartleby = at("Bartleby", 76.76, 52.55, m.stormwind)
  local haggard = at("Marshal Haggard", 84.61, 69.38, m.elwynn)
  w(1638, "A Warrior's Training", 10, 10, nil, human)
  w(1639, "Bartleby the Drunk", 10, 10, 1638, human)
  w(1640, "Beat Bartleby", 10, 10, 1639, human)
  w(1665, "Bartleby's Mug", 10, 10, 1640, human)
  w(1666, "Marshal Haggard", 10, 10, 1665, human)
  w(1667, "Dead-tooth Jack", 10, 10, 1666, human)
  side({ id = "warrior-defense-human", title = "Warrior: Defensive Stance (Human)", zone = m.stormwind,
    levels = { 10, 12 }, class = warrior, start = human, sources = warriorSources, steps = {
      accept(1638, lyria, "Get A Warrior's Training from Lyria at Goldshire or Ilsa Corbin in the Old Town barracks."),
      finish(1638, harry, "Find Harry in the Pig and Whistle Tavern in Stormwind's Old Town."),
      accept(1639, harry),
      finish(1639, bartleby, "Speak to Bartleby in the same tavern."),
      accept(1640, bartleby, "Heal up, then accept Beat Bartleby to begin the fight."),
      goal(1640, bartleby, "Fight until Bartleby yields. Speak to him after he turns friendly.", "Beat Bartleby"),
      finish(1640, bartleby),
      accept(1665, bartleby),
      finish(1665, harry, "Give Harry the mug to learn Defensive Stance, Taunt and Sunder Armor."),
    } })
  side({ id = "warrior-haggards-weapon", title = "Warrior: Haggard's Weapon", zone = m.elwynn,
    levels = { 10, 12 }, class = warrior, start = human, sources = warriorSources, steps = {
      accept(1666, harry, "After Bartleby's Mug, take Harry's referral to Eastvale Logging Camp."),
      finish(1666, haggard),
      accept(1667, haggard),
      goal(1667, at("Dead-tooth's Strongbox", 89.33, 78.88, m.elwynn),
        "Head southeast to the camp. Kill Dead-tooth Jack for his key, then open the nearby strongbox for the badge.",
        "Marshal Haggard's Badge"),
      finish(1667, haggard, "Return the badge and choose a weapon you can use."),
    } })

  local granis = at("Granis Swiftaxe", 47.36, 52.65, m.dunMorogh)
  local muren = at("Muren Stormpike", 70.77, 90.27, m.ironforge)
  local tormus = at("Tormus Deepforge", 48.64, 42.48, m.ironforge)
  w(1679, "Muren Stormpike", 10, 10, nil, dwarfGnome)
  w(1678, "Vejrek", 11, 10, 1679, dwarfGnome)
  w(1680, "Tormus Deepforge", 11, 10, 1678, dwarfGnome)
  w(1681, "Ironband's Compound", 11, 10, 1680, dwarfGnome)
  w(1682, "Grey Iron Weapons", 10, 10, 1681, dwarfGnome)
  side({ id = "warrior-defense-ironforge", title = "Warrior: Defensive Stance (Ironforge)", zone = m.ironforge,
    levels = { 10, 12 }, class = warrior, start = dwarfGnome, sources = warriorSources, steps = {
      accept(1679, granis, "Take Granis Swiftaxe's referral in Kharanos."),
      finish(1679, muren, "Find Muren Stormpike in the Military Ward."),
      accept(1678, muren),
      goal(1678, at("Vejrek", 27.8, 58.0, m.dunMorogh),
        "Find Vejrek by his hut in the hills just south of Frostmane Hold. Loot his head.",
        "Vejrek's Head"),
      finish(1678, muren, "Bring Vejrek's head to Muren to learn Defensive Stance, Taunt and Sunder Armor."),
    } })
  side({ id = "warrior-grey-iron-weapons", title = "Warrior: Grey Iron Weapons", zone = m.ironforge,
    levels = { 10, 12 }, class = warrior, start = dwarfGnome, sources = warriorSources, steps = {
      accept(1680, muren, "After Vejrek, take Muren's referral to the Great Forge."),
      finish(1680, tormus),
      accept(1681, tormus),
      goal(1681, at("Ironband's Strongbox", 77.96, 62.16, m.dunMorogh),
        "Head to the Dark Iron camp south of Helm's Bed Lake. Loot the strongbox near Captain Beld for Umbral Ore.",
        "Umbral Ore"),
      finish(1681, tormus),
      accept(1682, tormus),
      finish(1682, tormus, "Talk to Tormus again and choose a weapon you can use."),
    } })

  -- Valanaar covers Skyborne (94003). Keep the Night Elf trainer referral with the chain.
  local elanariaIntro = takeIntro("teldrassil", 1684)
  local elanaria = at("Elanaria", 57.3, 34.61, m.darnassus)
  local mathiel = at("Mathiel", 59.51, 45.38, m.darnassus)
  w(1683, "Vorlus Vilehoof", 10, 10, 1684, nightElf)
  w(1686, "The Shade of Elura", 10, 10, 1683, nightElf)
  w(1692, "Smith Mathiel", 10, 10, 1686, nightElf)
  w(1693, "Weapons of Elunite", 10, 10, 1692, nightElf)
  side({ id = "warrior-defense-nightelf", title = "Warrior: Defensive Stance (Night Elf)", zone = m.darnassus,
    levels = { 10, 12 }, class = warrior, start = nightElf, sources = warriorSources, steps = {
      elanariaIntro[1], elanariaIntro[2],
      accept(1683, elanaria, "Accept from Elanaria on the Warrior's Terrace."),
      goal(1683, at("Vorlus Vilehoof", 47.25, 63.6, m.teldrassil),
        "Approach Ban'ethil Hollow from the east. Kill Vorlus Vilehoof and loot his horn.", "Horn of Vorlus"),
      finish(1683, elanaria, "Bring Elanaria the horn to learn Defensive Stance, Taunt and Sunder Armor."),
    } })
  side({ id = "warrior-weapons-of-elunite", title = "Warrior: Weapons of Elunite", zone = m.darnassus,
    levels = { 10, 13 }, class = warrior, start = nightElf, sources = warriorSources, steps = {
      accept(1686, elanaria, "After Vorlus Vilehoof, take Elanaria's assignment in Darkshore."),
      goal(1686, at("Shade of Elura", 31.64, 44.86, m.darkshore),
        "Take the Rut'theran boat to Auberdine. Swim to the wreck south of the docks, kill the Shade for her medallion, and open submerged crates for 8 Elunite Ore. Surface for air between dives.",
        "8 Elunite Ore", "Elura's Medallion"),
      finish(1686, elanaria),
      accept(1692, elanaria),
      finish(1692, mathiel, "Take the elunite to Mathiel on the Craftsmen's Terrace."),
      accept(1693, mathiel),
      finish(1693, mathiel, "Talk to Mathiel again and choose a weapon you can use."),
    } })

  local wu = at("Wu Shen", 80.55, 59.87, m.stormwind)
  local yorus = at("Yorus Barleybrew", 21.49, 44.72, m.redridge)
  local furen = at("Furen Longbeard", 64.62, 37.23, m.stormwind)
  w(1698, "Yorus Barleybrew", 20, 20)
  w(1699, "The Rethban Gauntlet", 22, 20, 1698)
  w(1702, "The Shieldsmith", 22, 20, 1699)
  w(1701, "Fire Hardened Mail", 28, 20, 1702)
  w(1782, "Furen's Armor", 28, 20, 1701)
  side({ id = "warrior-furens-favor", title = "Warrior: Furen's Favor", zone = m.redridge,
    levels = { 20, 22 }, class = warrior, sources = warriorSources, steps = {
      accept(1698, wu, "Take Wu Shen's referral from the Old Town barracks."),
      finish(1698, yorus, "Find Yorus in Lakeshire."),
      accept(1699, yorus, "Start the timed trial when you are ready to head straight to Rethban Caverns."),
      goal(1699, at(nil, 14.05, 24.71, m.redridge),
        "Head into Rethban Caverns northwest of Lakeshire. Fight past the gnolls to the first fork for credit. Return to Yorus before the hour runs out and avoid dying and releasing.",
        "Enter the Rethban Caverns"),
      finish(1699, yorus),
      accept(1702, yorus),
      finish(1702, furen, "Deliver the cask to Furen in Stormwind's Dwarven District for Furen's Favor."),
    } })
  side({ id = "warrior-fire-hardened-mail", title = "Warrior: Fire Hardened Hauberk", zone = m.stormwind,
    levels = { 25, 30 }, class = warrior, sources = warriorSources, steps = {
      accept(1701, furen, "After The Shieldsmith, ask Furen how to make the hauberk. Plan a Razorfen Kraul group before the Kalimdor leg."),
      goal(1701, nil,
        "In Wetlands, kill Leech and Cave Stalkers around 50, 62 for 50 fangs. At the Charred Vale in Stonetalon, get 12 horns from young or fledgling chimaeras and the Galvanized Horn from the matriarch. Loot the vial from Roogug in Razorfen Kraul.",
        "50 Scorched Spider Fangs", "12 Charred Horns", "Galvanized Horn", "Vial of Phlogiston"),
      finish(1701, furen),
      accept(1782, furen),
      finish(1782, furen, "Collect the Fire Hardened Hauberk from Furen."),
    } })
  -- Thelgen Rock's Leech and Cave Stalkers drop the hauberk's Scorched Spider Fangs (quest database:
  -- item 6838 from Leech Stalkers around 54, 64 and 47, 62) as well as Alchemical Hazards' gland,
  -- so a Warrior carrying Fire Hardened Mail fills the fangs right after the gland. `logOnly`:
  -- the step shows only while the quest is in the log, so Warriors without it never see it.
  local function thelgenFangs(x, y)
    return B.logOnlyPart(1701, 1, at(nil, x, y, m.wetlands),
      "Warriors with Fire Hardened Mail: the Leech and Cave Stalkers in Thelgen Rock also drop Scorched Spider Fangs. Stay until you have all 50.",
      "50 Scorched Spider Fangs")
  end
  inline("wetlands-early", "complete", 98282, { thelgenFangs(52.6, 62.9) })
  inline("wetlands", "complete", 98282, { thelgenFangs(48.7, 62.4) })

  local humanGnome = { human, gnome }
  local grimand = at("Grimand Elmore", 59.73, 33.78, m.stormwind)
  local klockmort = at("Klockmort Spannerspan", 67.92, 46.1, m.ironforge)
  w(1700, "Grimand Elmore", 28, 20, 1701, humanGnome)
  w(1705, "Burning Blood", 28, 20, 1700, humanGnome)
  w(1706, "Grimand's Armor", 30, 20, 1705, humanGnome)
  w(1704, "Klockmort Spannerspan", 28, 20, 1701, dwarfGnome)
  w(1708, "Iron Coral", 29, 20, 1704, dwarfGnome)
  w(1709, "Klockmort's Creation", 30, 20, 1708, dwarfGnome)
  w(1703, "Mathiel", 28, 20, 1701, nightElf)
  w(1710, "Sunscorched Shells", 30, 20, 1703, nightElf)
  w(1711, "Mathiel's Armor", 30, 20, 1710, nightElf)
  side({ id = "warrior-fire-hardened-coif", title = "Warrior: Fire Hardened Coif", zone = m.stormwind,
    levels = { 28, 30 }, class = warrior, start = humanGnome, sources = warriorSources, steps = {
      accept(1700, furen, "After Fire Hardened Mail, take Furen's referral to Grimand."),
      finish(1700, grimand),
      accept(1705, grimand),
      goal(1705, at("Gutspill", 73.89, 77.17, m.duskwood),
        "In the Rotting Orchard, kill Nightbane worgen for 20 Burning Blood and Gutspill for the Burning Rock.",
        "20 Burning Blood", "Burning Rock"),
      finish(1705, grimand),
      accept(1706, grimand),
      finish(1706, grimand, "Collect the Fire Hardened Coif."),
    } })
  side({ id = "warrior-fire-hardened-gauntlets", title = "Warrior: Fire Hardened Gauntlets", zone = m.ironforge,
    levels = { 28, 30 }, class = warrior, start = dwarfGnome, sources = warriorSources, steps = {
      accept(1704, furen, "After Fire Hardened Mail, take Furen's referral to Klockmort."),
      finish(1704, klockmort, "Find Klockmort in Ironforge's Tinker Town."),
      accept(1708, klockmort),
      goal(1708, at(nil, 9.08, 71.76, m.wetlands),
        "Dive along the coast south of Menethil Harbor and gather Iron Coral deposits for 20 Searing Coral. Surface for air between dives.",
        "20 Searing Coral"),
      finish(1708, klockmort),
      accept(1709, klockmort),
      finish(1709, klockmort, "Collect the Fire Hardened Gauntlets."),
    } })
  side({ id = "warrior-fire-hardened-leggings", title = "Warrior: Fire Hardened Leggings", zone = m.darnassus,
    levels = { 28, 30 }, class = warrior, start = nightElf, sources = warriorSources, steps = {
      accept(1703, furen, "After Fire Hardened Mail, take Furen's referral to Mathiel."),
      finish(1703, mathiel),
      accept(1710, mathiel),
      goal(1710, at(nil, 13.47, 37.05, thousandNeedles),
        "Gather 20 Sunscorched Shells off the ground around the Highperch wyvern nests in western Thousand Needles.",
        "20 Sunscorched Shells"),
      finish(1710, mathiel),
      accept(1711, mathiel),
      finish(1711, mathiel, "Collect the Fire Hardened Leggings."),
    } })

  local klannoc = at("Klannoc Macleod", 68.62, 49.16, barrens)
  w(1718, "The Islander", 30, 30)
  w(1719, "The Affray", 30, 30, 1718)
  side({ id = "warrior-berserker-stance", title = "Warrior: Berserker Stance", zone = barrens,
    levels = { 30, 30 }, class = warrior, start = { human, dwarf, gnome, nightElf, skyborne },
    sources = {
      "https://db.icy-veins.com/wow-forever/quests/1719",
      "https://bindonforever.com/quest/1719",
      "https://www.60.tools/quests/1718-the-islander",
    }, steps = {
      accept(1718, wu, "Take The Islander from Wu Shen in Stormwind, Kelv Sternhammer in Ironforge, or Darnath Bladesinger in Darnassus."),
      finish(1718, klannoc,
        "Take the boat from Booty Bay to Ratchet if coming from the Eastern Kingdoms. Follow the shore south to the Merchant Coast and cross the shallows to Fray Island. Avoid Northwatch Hold."),
      accept(1719, klannoc, "Heal up before accepting from Klannoc. You have 10 minutes for the trial and turn-in."),
      goal(1719, at(nil, 68.6, 48.72, barrens),
        "Step on the grate just north of Klannoc. Fight the challengers as they enter, then defeat Big Will. Stay in the arena until you have credit.",
        "Big Will slain"),
      finish(1719, klannoc, "Turn in The Affray to learn Berserker Stance and Intercept."),
    } })

  local divinity = "The Tome of Divinity"
  local duthorian = at("Duthorian Rall", 50.48, 47.49, m.stormwind)
  local stephanie = at("Stephanie Turner", 63.84, 72.21, m.stormwind)
  local gazin = at("Gazin Tenorm", 49.53, 44.99, m.stormwind)
  local henze = at("Henze Faulk", 72.6, 51.41, m.elwynn)
  p(1642, divinity, 12, 12, nil, human)
  p(1643, divinity, 12, 12, 1642, human)
  p(1644, divinity, 13, 12, 1643, human)
  p(1780, divinity, 13, 12, 1644, human)
  p(1781, divinity, 13, 12, 1780, human)
  p(1786, divinity, 13, 12, 1781, human)
  p(1787, divinity, 13, 12, 1786, human)
  p(1788, divinity, 13, 12, 1787, human)
  -- The trainer referrals; their classic follow-ups (1641, 1645) aren't in the Forever client.
  p(2998, "Tome of Divinity", 12, 12, nil, human)
  B.breadcrumb(2998, 1642)
  side({ id = "paladin-redemption-human", title = "Paladin: Redemption (Human)", zone = m.stormwind,
    levels = { 12, 14 }, class = paladin, start = human, sources = paladinSources, steps = {
      accept(2998, at("Brother Wilhelm", 41.1, 66.0, m.elwynn), "Brother Wilhelm, your Goldshire trainer, sends you to Duthorian Rall."),
      finish(2998, duthorian, "Find Duthorian in the Cathedral of Light in Stormwind."),
      withItem(6775, accept(1642, duthorian,
        "Bring 10 Linen Cloth. Speak to Duthorian in the Cathedral of Light for the Tome of Divinity. Complete his introductory errand if offered, then use the book to accept this quest.")),
      finish(1642, duthorian),
      accept(1643, duthorian),
      finish(1643, stephanie, "Speak to Stephanie Turner in the Trade District."),
      accept(1644, stephanie),
      action("collect", stephanie, "Bring 10 Linen Cloth: Defias in Elwynn drop it, or buy it at the Auction House.", { item = 2589, count = 10, quest = 1644 }),
      finish(1644, stephanie, "Give Stephanie the 10 Linen Cloth."),
      accept(1780, stephanie),
      finish(1780, duthorian),
      accept(1781, duthorian),
      finish(1781, gazin, "Take the Symbol of Life to Gazin inside the cathedral."),
      accept(1786, gazin),
      withItem(6866, goal(1786, henze,
        "Find Henze Faulk's body on the island in Stone Cairn Lake. Clear nearby Defias, target Henze, and use the Symbol of Life.",
        "Revive Henze Faulk")),
      finish(1786, henze, "Speak to Henze while he is awake."),
      accept(1787, henze, "Take the follow-up from Henze before leaving the island."),
      goal(1787, henze, "Kill Defias Rogue Wizards around Henze's island for the Defias Script.", "Defias Script"),
      finish(1787, gazin),
      accept(1788, gazin),
      finish(1788, duthorian, "Return to Duthorian to learn Redemption."),
    } })

  local tiza = at("Tiza Battleforge", 27.63, 12.18, m.ironforge)
  local john = at("John Turner", 23.34, 61.86, m.ironforge)
  local muiredon = at("Muiredon Battleforge", 23.54, 8.3, m.ironforge)
  local narm = at("Narm Faulk", 78.32, 58.09, m.dunMorogh)
  p(1646, divinity, 12, 12, nil, dwarf)
  p(1647, divinity, 12, 12, 1646, dwarf)
  p(1648, divinity, 13, 12, 1647, dwarf)
  p(1778, divinity, 13, 12, 1648, dwarf)
  p(1779, divinity, 13, 12, 1778, dwarf)
  p(1783, divinity, 13, 12, 1779, dwarf)
  p(1784, divinity, 13, 12, 1783, dwarf)
  p(1785, divinity, 13, 12, 1784, dwarf)
  p(2999, "Tome of Divinity", 12, 12, nil, dwarf)
  B.breadcrumb(2999, 1646)
  side({ id = "paladin-redemption-dwarf", title = "Paladin: Redemption (Dwarf)", zone = m.ironforge,
    levels = { 12, 14 }, class = paladin, start = dwarf, sources = paladinSources, steps = {
      accept(2999, at("Brandur Ironhammer", 23.1, 6.1, m.ironforge), "Brandur Ironhammer, the paladin trainer in the Mystic Ward, sends you to Tiza."),
      finish(2999, tiza, "Tiza Battleforge is a few steps south-east in the Mystic Ward."),
      withItem(6916, accept(1646, tiza,
        "Bring 10 Linen Cloth. Speak to Tiza in the Mystic Ward for the Tome of Divinity. Complete her introductory errand if offered, then use the book to accept this quest.")),
      finish(1646, tiza),
      accept(1647, tiza),
      finish(1647, john, "Find John Turner in the Commons."),
      accept(1648, john),
      action("collect", john, "Bring 10 Linen Cloth: troggs in Dun Morogh drop it, or buy it at the Auction House.", { item = 2589, count = 10, quest = 1648 }),
      finish(1648, john, "Give John the 10 Linen Cloth."),
      accept(1778, john),
      finish(1778, tiza),
      accept(1779, tiza),
      finish(1779, muiredon, "Take the Symbol of Life to Muiredon in the Mystic Ward."),
      accept(1783, muiredon),
      withItem(6866, goal(1783, narm,
        "Find Narm Faulk's body south of Helm's Bed Lake. Clear nearby Dark Iron dwarves, target Narm, and use the Symbol of Life.",
        "Revive Narm Faulk")),
      finish(1783, narm, "Speak to Narm while he is awake."),
      accept(1784, narm, "Take the follow-up from Narm before leaving."),
      goal(1784, at(nil, 77.6, 61.5, m.dunMorogh), "Kill nearby Dark Iron Spies for the Dark Iron Script.", "Dark Iron Script"),
      finish(1784, muiredon),
      accept(1785, muiredon),
      finish(1785, tiza, "Return to Tiza to learn Redemption."),
    } })

  local valor, righteousness = "The Tome of Valor", "The Test of Righteousness"
  local daphne = at("Daphne Stilwell", 41.69, 89.24, m.westfall)
  local jordan = at("Jordan Stilwell", 52.49, 36.92, m.dunMorogh)
  p(1649, valor, 20, 20, nil, paladinRaces)
  p(1650, valor, 23, 20, 1649, paladinRaces)
  p(1651, valor, 25, 20, 1650, paladinRaces)
  p(1652, valor, 25, 20, 1651, paladinRaces)
  p(1653, righteousness, 21, 20, 1652, paladinRaces)
  p(1654, righteousness, 22, 20, 1653, paladinRaces)
  p(1806, righteousness, 22, 20, 1654, paladinRaces)
  side({ id = "paladin-sense-undead", title = "Paladin: Sense Undead", zone = m.westfall,
    levels = { 20, 25 }, class = paladin, start = paladinRaces, sources = paladinSources, steps = {
      withItem(6776, accept(1649, duthorian,
        "Ask Duthorian in the Cathedral of Light for the Tome of Valor. Brandur Ironhammer in Ironforge is another book source. Use the tome to accept the quest.")),
      finish(1649, duthorian),
      accept(1650, duthorian),
      finish(1650, daphne, "Find Daphne at her house on the southern edge of Westfall, above the Deadmines back exit."),
      accept(1651, daphne, "Start the defense with full health and mana. Bring a friend if the waves are too much alone."),
      goal(1651, daphne,
        "Stay with Daphne and fight the waves of Defias Raiders. Heal her as needed. If she dies, wait for her to respawn and take the defense again.",
        "Protect Daphne Stilwell"),
      finish(1651, daphne),
      accept(1652, daphne),
      finish(1652, duthorian, "Report to Duthorian for Sense Undead and the Bastion of Stormwind."),
    } })
  side({ id = "paladin-verigans-fist", title = "Paladin: Verigan's Fist", zone = m.dunMorogh,
    levels = { 22, 28 }, class = paladin, start = paladinRaces, sources = {
      "https://db.icy-veins.com/wow-forever/quests/1654",
      "https://db.icy-veins.com/wow-forever/quests/1806",
      "https://forg.gg/en/forever/tips/verigans-fist",
    }, steps = {
      accept(1653, duthorian, "After the final Tome of Valor turn-in, take Duthorian's referral to Jordan."),
      finish(1653, jordan, "Find Jordan just outside the Ironforge gate on the Dun Morogh map."),
      accept(1654, jordan, "Get Jordan's weapon list before visiting the dungeons. Bring a group for the dungeon runs."),
      goal(1654, nil,
        "Lumber: loot Goblin Woodcarvers near Sneed in Deadmines. Hammer: open Jordan's Hammer in the Shadowfang Keep courtyard stables. Ore: ask Bailor in Thelsamar for his errand, loot the shipment at Mo'grosh Stronghold (71.6, 21.6), and return it to him. Gem: get Thundris Windweaver's errand in Auberdine, kill naga in the Blackfathom Deeps entrance tunnels, then return to Thundris to purify the gem.",
        "Whitestone Oak Lumber", "Jordan's Smithing Hammer", "Jordan's Refined Ore Shipment", "Purified Kor Gem"),
      finish(1654, jordan),
      accept(1806, jordan, "Accept the last quest and wait by the anvil while Jordan forges the mace."),
      finish(1806, jordan, "Talk to Jordan when he finishes to claim Verigan's Fist."),
    } })

  local orb = at("Strange Orb", 56.22, 26.45, m.darkshore)
  local delgren = at("Delgren the Purifier", 26.2, 38.7, ashenvale)
  local katherine = at("Katherine the Pure", 48.48, 49.09, m.stormwind)
  local ursula = at("Ursula Deline", 39.89, 84.19, m.stormwind)
  local spear = at("Spear of Mannoroth", 89, 77, ashenvale)
  local shattered = at("Shattered Orb", 89, 77, ashenvale)
  p(78088, "A Strange Artifact", 30, 22, nil, paladinRaces, true)
  p(78089, "Advice From Stormwind", 30, 22, 78088, paladinRaces, true)
  p(78090, "A Second Opinion", 30, 22, 78089, paladinRaces, true)
  p(78091, "Earning Your Salt", 30, 22, 78090, paladinRaces, true)
  p(78092, "It Must Be Destroyed", 30, 22, 78091, paladinRaces, true)
  p(78093, "Return to Delgren", 30, 22, 78092, paladinRaces, true)
  side({ id = "paladin-divine-storm-cloak", title = "Paladin: Cloak of the Divine Storm", zone = m.darkshore,
    levels = { 25, 30 }, class = paladin, start = paladinRaces, sources = {
      "https://www.icy-veins.com/wow-forever/paladin-class-quests",
      "https://forg.gg/en/forever/tips/cloak-of-the-divine-storm",
      "https://db.icy-veins.com/wow-forever/quests/78093",
    }, steps = {
      accept(78088, orb, "Climb the Tower of Althalaxx in northern Darkshore. Loot the Strange Orb at the top and accept the quest."),
      finish(78088, delgren, "Take the orb to Delgren at Maestra's Post in Ashenvale."),
      accept(78089, delgren),
      finish(78089, katherine, "Bring the orb to Katherine in Stormwind's Cathedral of Light."),
      accept(78090, katherine),
      finish(78090, ursula, "Enter the Slaughtered Lamb in the Mage Quarter and take the stairs down to Ursula."),
      accept(78091, ursula),
      goal(78091, at(nil, 38.8, 19.6, m.redridge),
        "Kill Blackrock Summoners in northern Redridge until you have 14 Summoner's Salt.",
        "14 Summoner's Salt"),
      finish(78091, ursula),
      accept(78092, ursula),
      goal(78092, at(nil, 78, 83.9, ashenvale),
        "Kill demons in Demon Fall Canyon in southeastern Ashenvale for 12 Motes of Mannoroth. Keep the orb in your bags.",
        "12 Motes of Mannoroth"),
      finish(78092, spear, "Use the Spear of Mannoroth deeper in the canyon to shatter the orb."),
      accept(78093, shattered, "Click the Shattered Orb that appears at the spear."),
      B.action("goto", delgren, "Leave Demon Fall Canyon and head west across Ashenvale to Maestra's Post."),
      finish(78093, delgren, "Bring the fragments to Delgren for the Cloak of the Divine Storm."),
    } })
end

-- Hunter and Rogue
do
  local at, q, accept, finish = B.at, B.q, B.accept, B.finish
  local objective, withItem = B.objectiveAt, B.withItem
  local maps = B.maps
  local hunterSource = "https://questing.wiki/wow-forever/classes/hunter/"
  local petSource = "https://www.zockify.com/forever/hunter/feed-pet/"
  local rogueSource = "https://www.icy-veins.com/wow-forever/rogue-class-quests"
  local lockSource = "https://www.zockify.com/forever/rogue/lockpicking/"
  local poisonSource = "https://www.zockify.com/forever/rogue/poison-quest/"

  local grif = at("Grif Wildheart", 45.81, 53.04, maps.dunMorogh)
  local belia = at("Belia Thundergranite", 70.86, 85.83, maps.ironforge)
  q(6064, "Taming the Beast", 10, 10, nil, nil, "HUNTER")
  q(6084, "Taming the Beast", 10, 10, 6064, nil, "HUNTER")
  q(6085, "Taming the Beast", 10, 10, 6084, nil, "HUNTER")
  q(6086, "Training the Beast", 10, 10, 6085, nil, "HUNTER")
  side({ id = "hunter-taming-dwarf", title = "Hunter: Taming in Dun Morogh",
    zone = maps.dunMorogh, levels = { 10, 12 }, class = "HUNTER", start = "DWARF",
    sources = { hunterSource, "https://www.icy-veins.com/wow-forever/hunter-class-quests", petSource },
    steps = {
      accept(6064, grif, "Find Grif by the forge uphill from the Kharanos inn. If you took The Hunter's Path, hand it in to him first."),
      withItem(15911, objective(6064, at("Large Crag Boar", 45.8, 45.3, maps.dunMorogh),
        "Look north of Kharanos for a Large Crag Boar. Use the Taming Rod from range and stand still until the channel ends.", "Tame a Large Crag Boar")),
      finish(6064, grif),
      accept(6084, grif),
      withItem(15913, objective(6084, at("Snow Leopard", 48.7, 61.8, maps.dunMorogh),
        "Look south-east of Kharanos for a Snow Leopard. Wait for the previous trial pet to leave if it is still active, then use the new rod.", "Tame a Snow Leopard")),
      finish(6084, grif),
      accept(6085, grif),
      withItem(15908, objective(6085, at("Ice Claw Bear", 35.2, 43.9, maps.dunMorogh),
        "Go north-west of Kharanos toward Brewnall Village. Find an Ice Claw Bear away from other mobs and tame it with the new rod.", "Tame an Ice Claw Bear")),
      finish(6085, grif, "Turn in to Grif for Tame Beast and the basic pet commands."),
      accept(6086, grif),
      finish(6086, belia, "Follow the road into Ironforge and find Belia in the Hall of Arms. Learn pet feeding and training before taming a pet to keep."),
    },
  })

  local josephine = at("Josephine Carson", 41.2, 66.2, maps.elwynn)
  local isaac = at("Isaac Chan", 41.79, 66.38, maps.elwynn)
  q(94792, "Taming the Beast", 10, 10, nil, true, "HUNTER")
  q(94863, "Taming the Beast", 10, 10, 94792, true, "HUNTER")
  q(94864, "Taming the Beast", 10, 10, 94863, true, "HUNTER")
  q(94793, "Training the Beast", 10, 10, 94864, true, "HUNTER")
  side({ id = "hunter-taming-human", title = "Hunter: Taming in Elwynn",
    zone = maps.elwynn, levels = { 10, 12 }, class = "HUNTER", start = "HUMAN",
    sources = { hunterSource, petSource },
    steps = {
      accept(94792, josephine, "Find Josephine near the Goldshire inn and take the first Taming Rod."),
      withItem(266158, objective(94792, at("Rockhide Boar", 45.5, 83.8, maps.elwynn),
        "Find a Rockhide Boar near the Maclure farm. Use the rod from range and stand still until the channel ends.", "Tame a Rockhide Boar")),
      finish(94792, josephine),
      accept(94863, josephine),
      withItem(266253, objective(94863, at("Gray Forest Wolf", 59.3, 65.9, maps.elwynn),
        "Look east of Crystal Lake for a Gray Forest Wolf. Wait for the previous trial pet to leave if it is still active, then use the new rod.", "Tame a Gray Forest Wolf")),
      finish(94863, josephine),
      accept(94864, josephine),
      withItem(266254, objective(94864, at("Young Forest Bear", 47.2, 77.3, maps.elwynn),
        "Look south-east of Goldshire, on the way to the Maclure farm. Use the third rod on a Young Forest Bear away from other mobs.", "Tame a Young Forest Bear")),
      finish(94864, josephine, "Turn in to Josephine for Tame Beast and the basic pet commands."),
      accept(94793, josephine),
      finish(94793, isaac, "Find Isaac nearby in Goldshire. Learn pet feeding and training before taming a pet to keep."),
    },
  })

  local keryn = at("Keryn Sylvius", 43.87, 65.94, maps.elwynn)
  local shaw = at("Master Mathias Shaw", 78.31, 70.74, maps.stormwind)
  local hogral = at("Hogral Bakkan", 47.56, 52.61, maps.dunMorogh)
  local hulfdan = at("Hulfdan Blackbeard", 51.96, 14.84, maps.ironforge)
  local onin = at("Onin MacHammar", 25.16, 44.45, maps.dunMorogh)
  local syurna = at("Syurna", 36.99, 21.91, maps.darnassus)
  local dwarvesAndGnomes = { "DWARF", "GNOME" }

  q(2205, "Seek out SI: 7", 10, 10, nil, nil, "ROGUE")
  q(2206, "Snatch and Grab", 10, 10, 2205, nil, "ROGUE")
  side({ id = "rogue-blade-human", title = "Rogue: Snatch and Grab",
    zone = maps.elwynn, levels = { 10, 12 }, class = "ROGUE", start = "HUMAN", sources = { rogueSource },
    steps = {
      accept(2205, keryn, "Find Keryn upstairs at the Goldshire inn. Learn Pick Pocket if you still need it."),
      finish(2205, shaw, "Take Keryn's package to Mathias Shaw upstairs at SI:7 in Old Town."),
      accept(2206, shaw),
      objective(2206, at("Defias Dockmaster", 48.1, 87.0, maps.elwynn),
        "Go south to Jerod's Landing. Stealth past the campfire and use Pick Pocket on the Defias Dockmaster for his schedule.", "Defias Shipping Schedule"),
      finish(2206, shaw, "Bring the schedule back to Shaw for the Blade of Cunning."),
    },
  })

  q(2218, "Road to Salvation", 10, 10, nil, nil, "ROGUE")
  q(2238, "Simple Subterfugin'", 10, 10, 2218, nil, "ROGUE")
  q(2239, "Onin's Report", 10, 10, 2238, nil, "ROGUE")
  side({ id = "rogue-blade-dun-morogh", title = "Rogue: Road to Salvation",
    zone = maps.dunMorogh, levels = { 10, 12 }, class = "ROGUE", start = dwarvesAndGnomes, sources = { rogueSource },
    steps = {
      accept(2218, hogral),
      finish(2218, hulfdan, "Follow the road to Ironforge and find Hulfdan in the Forlorn Cavern."),
      accept(2238, hulfdan),
      finish(2238, onin, "Head west to Gnomeregan. Follow the ramp that wraps around the tall pillar outside to find Onin at the top."),
      accept(2239, onin),
      finish(2239, hulfdan, "Take the report back to Hulfdan for the Blade of Cunning."),
    },
  })

  local syurnaIntro = takeIntro("teldrassil", 2241)
  q(2242, "Destiny Calls", 10, 10, 2241, nil, "ROGUE")
  side({ id = "rogue-blade-night-elf", title = "Rogue: Destiny Calls",
    zone = maps.teldrassil, levels = { 10, 12 }, class = "ROGUE", start = "NIGHTELF", sources = { rogueSource },
    steps = {
      syurnaIntro[1], syurnaIntro[2],
      accept(2242, syurna, "Speak to Syurna again in the Cenarion Enclave. Learn Pick Pocket if you still need it."),
      objective(2242, at("Sethir the Ancient", 37.1, 22.8, maps.teldrassil),
        "Find Sethir among the harpies north of the Oracle Glade. Approach in Stealth and pickpocket his journal. Try at level 12 if he spots you.", "Sethir's Journal"),
      finish(2242, syurna, "Take the journal to Syurna for the Blade of Cunning."),
    },
  })

  local renzik = at('Renzik "The Shiv"', 78.29, 71.14, maps.stormwind)
  local jannok = at("Jannok Breezesong", 56.38, 60.14, maps.teldrassil)
  local erion = at("Erion Shadewhisper", 34.52, 25.93, maps.darnassus)
  local lucius = at("Lucius", 22.97, 52.04, maps.redridge)
  q(2300, "SI:7", 16, 16, 2205, nil, "ROGUE")
  B.quest[2300].race = "HUMAN"
  q(2299, "To Hulfdan!", 16, 16, 2218, nil, "ROGUE")
  B.quest[2299].race = dwarvesAndGnomes
  q(2298, "Kingly Shakedown", 16, 16, 2299, nil, "ROGUE")
  B.quest[2298].race = dwarvesAndGnomes
  q(2259, "Erion Shadewhisper", 16, 16, 2241, nil, "ROGUE")
  B.quest[2259].race = "NIGHTELF"
  q(2260, "Erion's Behest", 16, 16, 2259, nil, "ROGUE")
  B.quest[2260].race = "NIGHTELF"
  q(2281, "Redridge Rendezvous", 16, 16, nil, nil, "ROGUE")
  q(2282, "Alther's Mill", 20, 16, 2281, nil, "ROGUE")
  for _, id in ipairs({ 2300, 2299, 2298, 2259, 2260 }) do B.breadcrumb(id, 2281) end
  side({ id = "rogue-lockpicking", title = "Rogue: Lockpicking",
    zone = maps.redridge, levels = { 16, 20 }, class = "ROGUE",
    sources = { lockSource, "https://www.foreverwisp.com/guides/wow-forever-alliance-skyborne-leveling-guide" },
    steps = {
      accept(2300, keryn, "After Seek out SI: 7, take Keryn's referral. If you are already in Stormwind, check Renzik for Redridge Rendezvous first."),
      finish(2300, renzik),
      accept(2299, hogral, "After Road to Salvation, take Hogral's referral. If you are already in Stormwind, check Renzik for Redridge Rendezvous first."),
      finish(2299, hulfdan),
      accept(2298, hulfdan),
      finish(2298, renzik, "Take the Deeprun Tram from Ironforge to Stormwind and find Renzik in the SI:7 barracks."),
      accept(2259, jannok, "After The Apple Falls, take Jannok's referral. If you are already on the mainland, check Renzik for Redridge Rendezvous first."),
      finish(2259, erion),
      accept(2260, erion),
      finish(2260, renzik, "Take the Alliance route to Stormwind and find Renzik in the SI:7 barracks in Old Town."),
      accept(2281, renzik, "Take Renzik's assignment at SI:7 in Old Town. Train Pick Lock with a Rogue trainer before leaving Stormwind."),
      finish(2281, lucius, "Find Lucius on the dock just west of the Lakeshire bridge."),
      accept(2282, lucius, "Take the quest and check that you have Thieves' Tools. Keep them in your bags."),
      objective(2282, at("Lucius's Lockbox", 46.95, 44.69, maps.redridge),
        "Cast Pick Lock on the practice boxes at Alther's Mill. At skill 25, open Lucius's Lockbox for the token.", "Token of Thievery"),
      finish(2282, lucius, "Bring Lucius the token. Aim for skill 80 before the poison job. If the practice boxes go grey early, use Heavy Bronze Lockboxes from skill 25 and Waterlogged Footlockers in Lake Everstill from 70."),
    },
  })

  local kearnen = at("Agent Kearnen", 68.49, 70.08, maps.westfall)
  local doc = at("Doc Mixilpixil", 80.06, 69.9, maps.stormwind)
  q(2360, "Mathias and the Defias", 20, 20, nil, nil, "ROGUE")
  q(2359, "Klaven's Tower", 24, 20, 2360, nil, "ROGUE")
  q(2607, "The Touch of Zanzil", 20, 20, 2359, nil, "ROGUE")
  q(2608, "The Touch of Zanzil", 20, 20, 2607, nil, "ROGUE")
  q(2609, "The Touch of Zanzil", 20, 20, 2608, nil, "ROGUE")
  side({ id = "rogue-poisons", title = "Rogue: Poisons and the Zanzil Cure",
    zone = maps.westfall, levels = { 20, 26 }, class = "ROGUE", sources = { poisonSource, rogueSource, lockSource },
    steps = {
      accept(2360, shaw, "Accept from Shaw upstairs at SI:7. Before leaving, train Pick Pocket and Pick Lock, carry Thieves' Tools and aim for Lockpicking 80."),
      finish(2360, kearnen, "Look for the stealthed agent by a tree south of the Westfall road into Duskwood."),
      accept(2359, kearnen, "Take the tower assignment. Read Kearnen's Journal for clues and bring help if the guards are too strong."),
      objective(2359, at("Duskwood Chest", 70.41, 73.93, maps.westfall),
        "Pickpocket the Malformed Defias Drone outside for the Defias Tower Key. Sneak upstairs and use Pick Lock on the Duskwood Chest for Klaven's journal. Sap Klaven if you can approach safely, or clear the room with help.",
        "Defias Tower Key", "Klaven Mortwake's Journal"),
      finish(2359, shaw, "Take the key and journal back to Shaw. This unlocks Poisons and awards the Thistle Tea recipe."),
      accept(2607, shaw, "Take Shaw's follow-up to cure the Touch of Zanzil. If already cured, use Next to skip the cure chain."),
      finish(2607, doc, "Find the Doc in the cellar of the SI:7 barracks."),
      accept(2608, doc),
      objective(2608, doc, "Target Doc Mixilpixil and type /lay so he can examine you. Wait for the quest to complete.", "Examination"),
      finish(2608, doc),
      accept(2609, doc),
      objective(2609, at("The Finest Thread", 50.77, 60.38, maps.stormwind),
        "Loot the thread at The Finest Thread in the Mage Quarter. Buy flowers from Bernard or Felicia Gump and a Leaded Vial from Jasper Fel at SI:7. Ask an engineer or check the Auction House for a Bronze Tube.",
        "Simple Wildflowers", "Leaded Vial", "Bronze Tube", "Spool of Light Chartreuse Silk Thread"),
      finish(2609, doc, "Turn in the four supplies and use the Eau de Mixilpixil to clear the poison."),
    },
  })

  -- These maps are outside the main route. The arrow uses the client's world extents.
  local alterac, tirisfal, silverpine, hillsbrad, stonetalon = 1416, 1420, 1421, 1424, 1442
  route.extents[alterac] = { 2800.0, 1866.667 }
  route.extents[tirisfal] = { 4518.75, 3012.5 }
  route.extents[silverpine] = { 4200.0, 2800.0 }
  route.extents[hillsbrad] = { 3200.0, 2133.333 }
  route.extents[stonetalon] = { 4883.333, 3256.25 }
  local deadDrop = at("Dead Drop", 47.12, 70.99, silverpine)
  local sfk = at("Shadowfang Keep", 44.8, 67.8, silverpine)
  local sfkSource = "https://www.zockify.com/forever/dungeons/shadowfang-keep/"
  local smSource = "https://www.zockify.com/forever/dungeons/scarlet-monastery/"

  q(78261, "The Horn of Xelthos", 23, 20, nil, true, "ROGUE")
  q(78307, "The Horn of Xelthos", 23, 20, 78261, true, "ROGUE")
  side({ id = "rogue-horn-of-xelthos", title = "Rogue: The Horn of Xelthos",
    zone = silverpine, levels = { 20, 26 }, class = "ROGUE",
    sources = { sfkSource, "https://www.icy-veins.com/wow-forever/shadowfang-keep-quests/",
      "https://www.wowhead.com/forever/quest=78270/goblin-lockpicks" },
    steps = {
      accept(78261, deadDrop, "Check your mail for C's letter. Find the Dead Drop in a hut near Pyrewood Village, below the road to Shadowfang Keep. This is a solo job."),
      B.action("collect", at("Veenix", 58.22, 51.74, stonetalon),
        "Speak to Veenix about Goblin Lockpicks in Windshear Crag, Stonetalon Mountains. Pickpocket Venture Co. workers for a Work Order and give it to him for a Breaching Charge.",
        { item = 210186, quest = 78261, name = "Breaching Charge" }),
      withItem(210186, objective(78261, sfk,
        "Enter Shadowfang Keep alone. Use the Breaching Charge at the locked courtyard gate. Pickpocket Gemela in the dining hall and Gefell up the stairs past it for the two half-keys. Use Next once you have both.")),
      objective(78261, nil,
        "Combine the half-keys somewhere safe. This breaks Stealth. Return to the courtyard stables and open the locked chest with the Twin Key.", "Horn of Xelthos"),
      finish(78261, deadDrop),
      accept(78307, deadDrop, "Visit an Alliance capital and wait for C's payment letter. Return to the Dead Drop and accept the payment quest."),
      finish(78307, deadDrop, "Collect the Pyrewood Signet Ring from the Dead Drop."),
    },
  })

  local fahrad = at("Fahrad", 84.45, 80.32, alterac)
  q(6681, "The Manor, Ravenholdt", 24, 24, nil, nil, "ROGUE")
  side({ id = "rogue-ravenholdt-manor", title = "Rogue: Ravenholdt Invitation",
    zone = alterac, levels = { 24, 30 }, class = "ROGUE",
    sources = { "https://senseos.gg/wiki/wow-forever/quests/6681/the-manor-ravenholdt/", "https://forg.gg/en/forever/tips/rogue-quests" },
    steps = {
      withItem(17126, accept(6681, { name = "Elegant Letter" },
        "Check your mail from level 24. Open the Elegant Letter and accept its quest. Keep the Seal of Ravenholdt.")),
      objective(6681, at("Ravenholdt cave", 78.6, 17.8, hillsbrad),
        "Take the uphill trail north of Durnholde Keep. In the cave, use Detect Traps or approach the chest in Stealth. Leave the trapped chest closed and continue through until you get credit.", "Rite of Cunning"),
      finish(6681, fahrad, "Follow the trail to Ravenholdt Manor and give Fahrad the seal."),
    },
  })

  local myrokos = at("Myrokos Silentform", 84.93, 80.38, alterac)
  q(96779, "Syndicate Sabotage", 24, 24, nil, true, "ROGUE")
  side({ id = "rogue-syndicate-sabotage", title = "Rogue: Syndicate Sabotage",
    zone = alterac, levels = { 24, 30 }, class = "ROGUE",
    sources = { "https://azeroth.wiki/forever/quests/syndicate-sabotage" },
    steps = {
      accept(96779, myrokos, "Find Myrokos Silentform at Ravenholdt Manor. Reach the manor through the cave north of Durnholde Keep."),
      objective(96779, at("Lord Tomas", 79.4, 46.2, hillsbrad),
        "Enter Durnholde Keep in Hillsbrad. Find Lord Tomas inside and kill him. Clear nearby Syndicate guards if needed.", "Lord Tomas slain"),
      finish(96779, myrokos),
    },
  })

  q(78676, "The Eye of Bhossca", 35, 30, 78307, true, "ROGUE")
  q(78699, "The Eye of Bhossca", 35, 30, 78676, true, "ROGUE")
  side({ id = "rogue-eye-of-bhossca", title = "Rogue: The Eye of Bhossca",
    zone = silverpine, levels = { 30, 30 }, class = "ROGUE",
    sources = { smSource, "https://www.wowhead.com/forever/quest=78676/the-eye-of-bhossca" },
    steps = {
      accept(78676, deadDrop, "After collecting the Horn job's payment, check your mail at level 30. Take C's new solo job at the Pyrewood Dead Drop."),
      B.action("collect", at("Scarlet Monastery stables", 81.2, 32.1, tirisfal),
        "Go behind Scarlet Monastery and loot the Scarlet Initiate's Uniform from the Supply Locker in the stables.",
        { item = 210955, quest = 78676, name = "Scarlet Initiate's Uniform" }),
      withItem(210955, objective(78676, nil,
        "Enter the Graveyard wing alone. Pickpocket a Scarlet Scryer for the Scryer's Key. Enter the Library in disguise and open the Personal Letterbox for the Confidential Message. Stealth and attacks drop the disguise. Use Next after reading the message.")),
      objective(78676, nil,
        "Return to the Graveyard and /sit on both benches by the statues. Listen for the clicks and moving stone. Find the Stone Coffer in the north mausoleum and loot the Reliquary Key. Use Next when you have it."),
      withItem(210955, objective(78676, nil,
        "Put the disguise back on and return to the Library. Open the locked reliquary in the small side room on the left with the Reliquary Key.", "Eye of Bhossca")),
      finish(78676, deadDrop),
      accept(78699, deadDrop, "Visit an Alliance capital and wait for C's payment letter. Then take the payment quest at the Dead Drop."),
      finish(78699, deadDrop, "Collect the Ruby-Adorned Blade from the Dead Drop."),
    },
  })
end

-- Priest, Mage and Warlock
do
  local m, at = B.maps, B.at
  local function garments(sectionId, zone, races, referral, trial, teacher, trainer, patient, source)
    B.q(referral, "In Favor of the Light", 4, 5, nil, nil, "PRIEST")
    B.q(trial, "Garments of the Light", 4, 5, referral, nil, "PRIEST")
    side({ id = sectionId, title = "Priest: Garments of the Light", zone = zone, levels = { 5, 6 },
      class = "PRIEST", start = races, sources = { source, "https://www.icy-veins.com/wow-forever/priest-class-quests" },
      steps = {
        B.accept(referral, teacher),
        B.finish(referral, trainer),
        B.accept(trial, trainer, "Train Lesser Heal (Rank 2) and Power Word: Fortitude before you leave."),
        B.objectiveAt(trial, patient, "Target " .. patient.name ..
          ". Cast Lesser Heal (Rank 2) and then Power Word: Fortitude.", "Heal and fortify " .. patient.name),
        B.finish(trial, trainer, "Return for your Friar's Robes of the Light."),
      },
    })
  end
  garments("priest-garments-elwynn", m.elwynn, "HUMAN", 5623, 5624,
    at("Priestess Anetta", 49.81, 39.49, m.elwynn), at("Priestess Josetta", 43.28, 65.72, m.elwynn),
    at("Guard Roberts", 48.1, 68.0, m.elwynn), "https://bindonforever.com/quest/5624")
  garments("priest-garments-dun-morogh", m.dunMorogh, { "DWARF", "GNOME" }, 5626, 5625,
    at("Branstock Khalder", 28.6, 66.39, m.dunMorogh), at("Maxan Anvol", 47.34, 52.19, m.dunMorogh),
    at("Mountaineer Dolf", 45.8, 54.4, m.dunMorogh), "https://questing.wiki/wow-forever/quests/5625/")
end

-- Alliance class quests for Priest, Mage and Warlock, levels 10-30.
do
  local at, q, accept, finish = B.at, B.q, B.accept, B.finish
  local objective, withItem = B.objectiveAt, B.withItem
  local m = B.maps

  -- Additional waypoint maps and their yard extents from Forever's UiMapAssignment.
  local barrens, arathi, tirisfal = 1413, 1417, 1420
  local hillsbrad, ashenvale, needles, dustwallow = 1424, 1440, 1441, 1445
  route.extents[barrens] = { 10133.333, 6756.25 }
  route.extents[arathi] = { 3600.0, 2400.0 }
  route.extents[tirisfal] = { 4518.75, 3012.5 }
  route.extents[hillsbrad] = { 3200.0, 2133.333 }
  route.extents[ashenvale] = { 5766.666, 3843.75 }
  route.extents[needles] = { 4400.0, 2933.333 }
  route.extents[dustwallow] = { 5250.0, 3500.0 }

  local priest = "PRIEST"
  local laurena = at("High Priestess Laurena", 49.53, 44.6, m.stormwind)
  local rohan = at("High Priest Rohan", 24.73, 8.16, m.ironforge)
  local mims = at("High Priestess Mims", 24.59, 10, m.ironforge)
  local alathea = at("Priestess Alathea", 39.52, 81.2, m.darnassus)
  local priestSources = {
    "https://news.blizzard.com/en-us/article/24301514/world-of-warcraft-forever-class-deep-dives-priest-and-warrior",
    "https://www.icy-veins.com/wow-forever/priest-class-quests",
  }

  q(94773, "Divine Grace", 10, 10, nil, true, priest)
  -- Josetta's referral (94774) is on the Elwynn route; it and Laurena's own copy exclude each other.
  q(94774, "Divine Grace", 10, 10, nil, true, priest)
  B.quest[94774].race = "HUMAN"
  B.breadcrumb(94773, 94774)
  inline("elwynn", "accept", 1097, {
    accept(94774, at("Priestess Josetta", 43.28, 65.72, m.elwynn), "Priestess Josetta upstairs in the inn refers you to High Priestess Laurena in Stormwind."),
  })
  inline("elwynn", "turnin", 97923, {
    finish(94774, laurena, "Go west to the Cathedral of Light and speak with Laurena to learn Divine Grace."),
  })
  side({ id = "priest-divine-grace", title = "Priest: Divine Grace", zone = m.stormwind,
    levels = { 10, 10 }, class = priest, start = "HUMAN", sources = priestSources, steps = {
      accept(94773, laurena, "Find Laurena inside the Cathedral of Light. If you have a Divine Grace referral from another trainer, hand it in here."),
      finish(94773, laurena, "Speak with Laurena to learn Divine Grace."),
    },
  })

  q(5676, "Arcane Feedback", 20, 20, nil, nil, priest)
  side({ id = "priest-feedback", title = "Priest: Feedback", zone = m.stormwind,
    levels = { 20, 20 }, class = priest, start = "HUMAN", sources = priestSources, steps = {
      B.note(accept(5676, at("Brother Joshua", 49.53, 45.2, m.stormwind),
        "Ask Brother Joshua in the Cathedral of Light for the Feedback referral. If he has no offer, check with Laurena nearby."),
        "Quest records list Joshua as the giver. A Forever guide takes the quest directly from Laurena."),
      finish(5676, laurena, "Speak with Laurena in the cathedral to learn Feedback."),
    },
  })

  q(5639, "Desperate Prayer", 10, 10, nil, true, priest)
  side({ id = "priest-desperate-prayer", title = "Priest: Desperate Prayer", zone = m.ironforge,
    levels = { 10, 10 }, class = priest, start = "DWARF", sources = priestSources, steps = {
      accept(5639, rohan, "Find Rohan in the Hall of Mysteries in Ironforge's Mystic Ward. If you have a Desperate Prayer referral, hand it in here."),
      finish(5639, rohan, "Speak with Rohan to learn Desperate Prayer."),
    },
  })

  q(5641, "Chastise", 20, 20, nil, true, priest)
  side({ id = "priest-chastise", title = "Priest: Chastise", zone = m.ironforge,
    levels = { 20, 20 }, class = priest, start = "DWARF",
    sources = { "https://questing.wiki/wow-forever/quests/5641/", "https://db.icy-veins.com/wow-forever/quests/5641" },
    steps = {
      accept(5641, rohan, "Speak with Rohan in the Hall of Mysteries. If you already have a Chastise referral, hand it in to him."),
      finish(5641, rohan, "Speak with Rohan to learn Chastise. Ask your trainer about Fear Ward during the same visit."),
    },
  })

  q(94817, "Confounding Flash", 10, 10, nil, true, priest)
  side({ id = "priest-confounding-flash", title = "Priest: Confounding Flash", zone = m.ironforge,
    levels = { 10, 10 }, class = priest, start = "GNOME", sources = priestSources, steps = {
      accept(94817, mims, "Find Mims in the Hall of Mysteries. If you took a Confounding Flash referral from Maxan or another trainer, hand it in here."),
      finish(94817, mims, "Speak with Mims to learn Confounding Flash."),
    },
  })

  q(94818, "Contingency Plan", 20, 20, nil, true, priest)
  side({ id = "priest-contingency-plan", title = "Priest: Contingency Plan", zone = m.ironforge,
    levels = { 20, 20 }, class = priest, start = "GNOME", sources = priestSources, steps = {
      accept(94818, mims, "Return to Mims in the Hall of Mysteries. If you have a Contingency Plan referral, hand it in here."),
      finish(94818, mims, "Speak with Mims to learn Contingency Plan."),
    },
  })

  q(5627, "Stars of Elune", 10, 10, 5629, nil, priest)
  B.quest[5627].race = "NIGHTELF"
  inline("teldrassil", "turnin", 5629, {
    accept(5627, alathea, "Take Stars of Elune while you are at the Temple of the Moon."),
    finish(5627, alathea, "Speak with Alathea again to learn Starshards."),
  })

  q(5674, "Elune's Grace", 20, 20, nil, nil, priest)
  side({ id = "priest-elunes-grace", title = "Priest: Elune's Grace", zone = m.darnassus,
    levels = { 20, 20 }, class = priest, start = "NIGHTELF", sources = priestSources, steps = {
      accept(5674, at("Astarii Starseeker", 38.33, 80.95, m.darnassus),
        "From Stormwind Harbor, sail to Auberdine and change boats for Rut'theran. Take the pink portal to Darnassus and find Astarii in the Temple of the Moon."),
      finish(5674, alathea, "Speak with Alathea in the same temple to learn Elune's Grace."),
    },
  })

  local mage = "MAGE"
  local allianceMages = { "HUMAN", "GNOME", "SKYBORNE" }
  local jennea = at("Jennea Cannon", 49.56, 85.8, m.stormwind)
  local bink = at("Bink", 27.25, 8.3, m.ironforge)
  local wynne = at("Wynne Larson", 51.84, 83.51, m.stormwind)
  local andromath = at("High Sorcerer Andromath", 48.71, 87.62, m.stormwind)
  local tabetha = at("Tabetha", 46.06, 57.09, dustwallow)
  local tirth = at("Magus Tirth", 78.29, 75.7, needles)
  local garion = at("Garion Wendell", 48.96, 86.52, m.stormwind)
  local mageSources = { "https://www.icy-veins.com/wow-forever/mage-class-quests" }

  q(1860, "Speak with Jennea", 10, 10, nil, nil, mage)
  q(1861, "Mirror Lake", 10, 10, 1860, nil, mage)
  side({ id = "mage-mirror-lake", title = "Mage: Mirror Lake", zone = m.elwynn,
    levels = { 10, 10 }, class = mage, start = "HUMAN", sources = mageSources, steps = {
      accept(1860, at("Zaldimar Wefhellt", 43.25, 66.19, m.elwynn), "Take the referral upstairs in the Goldshire inn."),
      finish(1860, jennea, "Go to the Wizard's Sanctum at the top of the Mage Tower in Stormwind."),
      accept(1861, jennea, "Take Jennea's Flask and head back out to western Elwynn Forest."),
      withItem(7207, objective(1861, at("Mirror Lake waterfall", 28.6, 61.4, m.elwynn),
        "Stand at the base of the waterfall at Mirror Lake and fill Jennea's Flask.", "Mirror Lake Water Sample")),
      finish(1861, jennea, "Bring the water sample back to Jennea and choose a weapon or off-hand."),
    },
  })

  q(1879, "Speak with Bink", 10, 10, nil, nil, mage)
  q(1880, "Mage-tastic Gizmonitor", 10, 10, 1879, nil, mage)
  side({ id = "mage-gizmonitor", title = "Mage: Mage-tastic Gizmonitor", zone = m.dunMorogh,
    levels = { 10, 10 }, class = mage, start = "GNOME", sources = mageSources, steps = {
      accept(1879, at("Magis Sparkmantle", 47.5, 52.08, m.dunMorogh), "Take the referral from Magis in Kharanos."),
      finish(1879, bink, "Find Bink in the Mystic Ward in Ironforge."),
      accept(1880, bink, "Take Bink's recovery job before heading west to Gnomeregan."),
      objective(1880, at("Bink's Toolbox", 27.72, 36.42, m.dunMorogh),
        "North of Gnomeregan, check the toolbox in the right-hand hut. Clear the leper gnomes one at a time, or Polymorph an extra before looting.",
        "Mage-tastic Gizmonitor"),
      finish(1880, bink, "Take the gizmonitor back to Bink and choose a weapon or off-hand."),
    },
  })

  q(1920, "Investigate the Blue Recluse", 16, 15, nil, nil, mage)
  q(1921, "Gathering Materials", 15, 15, 1920, nil, mage)
  q(1941, "Manaweave Robe", 15, 15, 1921, nil, mage)
  side({ id = "mage-manaweave-robe", title = "Mage: Manaweave Robe", zone = m.stormwind,
    levels = { 15, 17 }, class = mage, start = allianceMages, sources = mageSources, steps = {
      accept(1920, jennea, "Take the quest and pick up the Cantation of Manifestation and Chest of Containment Coffers behind Jennea."),
      withItem(7308, objective(1920, at("The Blue Recluse", 51.2, 94, m.stormwind),
        "Use the Cantation inside the Blue Recluse. Fight a Rift Spawn until it falls stunned. Use the Chest on it, then loot the coffer that appears. Capture three.",
        "3 Filled Containment Coffers")),
      finish(1920, jennea),
      accept(1921, jennea, "Keep 10 Linen Cloth from humanoid drops or buy it. The gems are in Loch Modan."),
      objective(1921, at("Silver Stream Mine", 35.26, 21.97, m.lochModan),
        "Take the tram to Ironforge and head to northern Loch Modan. Search the Miners' League Crates in Silver Stream Mine for 6 gems.",
        "6 Charged Rift Gems", "10 Linen Cloth"),
      finish(1921, wynne, "Take the gems and cloth to Larson Clothiers in Stormwind's Mage Quarter."),
      accept(1941, wynne),
      finish(1941, wynne, "Speak to Wynne again to collect your Manaweave Robe."),
    },
  })

  q(79093, "Rumi of Gnomeregan: The Collected Works", 20, 1, nil, true, mage)
  q(97286, "Research Access", 20, 1, nil, true, mage)
  B.breadcrumb(79093, 97286)
  side({ id = "mage-research-access", title = "Mage: Study", zone = m.westfall,
    levels = { 15, 20 }, class = mage, start = allianceMages,
    sources = {
      "https://www.warcrafttavern.com/forever/guides/library-books",
      "https://www.wowhead.com/forever/quest=97286/research-access",
      "https://news.blizzard.com/en-gb/article/24315281/wow-forever-hotfixes-november-6-2026",
    },
    steps = {
      accept(79093, at("Gnomish Tome", 52.7, 53.8, m.westfall),
        "Loot the Gnomish Tome inside the Sentinel Hill inn. The same book is upstairs at Thelsamar's inn. If you have donated a library book already, take Research Access from Garion first."),
      finish(79093, garion, "Turn in the book to Garion inside the Wizard's Sanctum in Stormwind's Mage Quarter."),
      accept(97286, garion, "After donating any library book, ask Garion for Research Access."),
      finish(97286, garion, "Complete Research Access to learn Study."),
    },
  })

  q(1939, "High Sorcerer Andromath", 26, 26, nil, nil, mage)
  q(1938, "Ur's Treatise on Shadow Magic", 28, 26, 1939, nil, mage)
  q(1940, "Pristine Spider Silk", 26, 26, 1938, nil, mage)
  q(1942, "Astral Knot Garment", 26, 26, 1940, nil, mage)
  side({ id = "mage-astral-knot", title = "Mage: Astral Knot Garment", zone = m.stormwind,
    levels = { 26, 30 }, class = mage, start = allianceMages, sources = mageSources, steps = {
      accept(1939, jennea),
      finish(1939, andromath, "Find Andromath on the spiral ramp just outside the portal room of the Mage Tower."),
      accept(1938, andromath),
      objective(1938, at("Tower of Ilgalar", 73.77, 47.61, m.redridge),
        "Enter the Tower of Ilgalar in eastern Redridge. Pull the gnolls and hounds carefully and take the book from the upper floor. You can leave Morganth alone.",
        "Ur's Treatise on Shadow Magic"),
      finish(1938, andromath),
      accept(1940, andromath),
      objective(1940, at("Raven Hill Cemetery", 22.2, 37.9, m.duskwood),
        "Collect 8 silk from Carrion Recluses in the cemetery or Black Widow Hatchlings on the slopes to the east. Give Mor'Ladim room.",
        "8 Pristine Spider Silk"),
      finish(1940, wynne, "Bring the silk to Larson Clothiers in Stormwind's Mage Quarter."),
      accept(1942, wynne),
      finish(1942, wynne, "Speak to Wynne again and choose the Astral Knot Robe or Blouse."),
    },
  })

  q(1947, "Journey to the Marsh", 38, 30, nil, nil, mage)
  q(1948, "Items of Power", 40, 30, 1947, nil, mage)
  q(1949, "Hidden Secrets", 38, 30, 1947, nil, mage)
  q(1950, "Get the Scoop", 30, 30, 1949, nil, mage)
  q(1951, "Rituals of Power", 40, 30, 1950, nil, mage)
  q(1952, "Mage's Wand", 40, 30, { 1948, 1951 }, nil, mage)
  side({ id = "mage-wand", title = "Mage: Mage's Wand", zone = m.stormwind,
    levels = { 30, 30 }, class = mage, start = allianceMages, sources = mageSources, steps = {
      accept(1947, jennea, "This opens at 30. Bring help for enemies in the high 30s and the Scarlet Monastery Library. Bring 1 Jade or buy it before leaving."),
      finish(1947, tabetha, "Take the Menethil Harbor ship to Theramore. Follow the road inland and approach Tabetha's hut from the west."),
      accept(1948, tabetha, "Take Tabetha's Instructions. You will gather the Jade and charged bramble on the Eastern Kingdoms leg."),
      accept(1949, tabetha),
      finish(1949, tirth, "Find Magus Tirth at the Mirage Raceway in the Shimmering Flats."),
      accept(1950, tirth),
      objective(1950, at('"Plucky" Johnson', 79.61, 75.63, needles),
        "Find the chicken by the racetrack tower. Target it, type /beckon, then ask the human who appears for the phrase.",
        "Find the strongbox phrase"),
      finish(1950, tirth),
      accept(1951, tirth),
      objective(1948, at("Witherbark Village", 65.3, 65.2, arathi),
        "Get 10 Witherbark Totem Sticks in Arathi. Use them on the central stone at the Circle of Outer Binding (52, 50). Loot the bramble after the strike and keep 1 Jade.",
        "Bolt Charged Bramble", "Jade"),
      objective(1951, at("Scarlet Monastery", 85, 32, tirisfal),
        "Enter the Library wing with a group. Loot Rituals of Power from the left bookshelf at the start of the long hall before Arcanist Doan.",
        "Rituals of Power"),
      finish(1948, tabetha, "Return to Tabetha in Dustwallow Marsh with the bramble and Jade."),
      finish(1951, tabetha),
      accept(1952, tabetha),
      finish(1952, tabetha, "Wait for Tabetha to finish her ritual, then talk to her and choose your wand."),
    },
  })

  local warlock = "WARLOCK"
  local allianceWarlocks = { "HUMAN", "GNOME" }
  local gakin = at("Gakin the Darkbinder", 39.22, 85.23, m.stormwind)
  local lago = at("Lago Blackwrench", 47.63, 9.26, m.ironforge)
  local circle = at("Summoning Circle", 39, 84.5, m.stormwind)
  local takar = at("Takar the Seer", 49.31, 57.1, barrens)
  local strahad = at("Strahad Farsan", 62.63, 35.5, barrens)
  local krom = at("Krom Stoutarm", 74.19, 9.39, m.ironforge)
  local zardeth = at("Zardeth of the Black Claw", 40.14, 85.31, m.stormwind)
  local warlockSources = { "https://www.icy-veins.com/wow-forever/warlock-class-quests" }

  q(1685, "Gakin's Summons", 10, 10, nil, nil, warlock)
  q(1715, "The Slaughtered Lamb", 10, 10, nil, nil, warlock)
  q(1688, "Surena Caledon", 10, 10, nil, nil, warlock)
  q(1689, "The Binding", 10, 10, 1688, nil, warlock)
  B.quest[1685].race = "HUMAN"
  B.quest[1715].race = "GNOME"
  B.breadcrumb(1685, 1688)
  B.breadcrumb(1715, 1688)
  side({ id = "warlock-voidwalker", title = "Warlock: Voidwalker", zone = m.stormwind,
    levels = { 10, 12 }, class = warlock, start = allianceWarlocks, sources = warlockSources, steps = {
      accept(1685, at("Remen Marcot", 44.49, 66.27, m.elwynn), "Take the referral from Remen in the basement of the Goldshire inn."),
      finish(1685, gakin, "Go downstairs in the Slaughtered Lamb in Stormwind's Mage Quarter."),
      accept(1715, lago, "Find Lago in Ironforge's Forlorn Cavern and take his referral."),
      finish(1715, gakin, "Take the Deeprun Tram to Stormwind and find Gakin below the Slaughtered Lamb in the Mage Quarter."),
      accept(1688, gakin),
      objective(1688, at("Surena Caledon", 71.01, 80.77, m.elwynn),
        "Go to the Brackwell Pumpkin Patch in southeast Elwynn. Clear nearby Defias, defeat Surena and loot her choker.", "Surena's Choker"),
      finish(1688, gakin),
      accept(1689, gakin, "Take the Bloodstone Choker. Heal and have your Imp ready before you go down to the circle."),
      withItem(6928, objective(1689, circle, "Follow the passage down from Gakin. Use the Bloodstone Choker on the summoning circle and defeat the Voidwalker.",
        "Summoned Voidwalker")),
      finish(1689, gakin, "Return to Gakin to learn Summon Voidwalker. Use Drain Soul on an enemy that grants experience to get a Soul Shard for the summon."),
    },
  })

  q(1717, "Gakin's Summons", 20, 20, nil, nil, warlock)
  q(1716, "Devourer of Souls", 20, 20, nil, nil, warlock)
  q(1738, "Heartswood", 20, 20, 1716, nil, warlock)
  q(1739, "The Binding", 20, 20, 1738, nil, warlock)
  q(65602, "What Is Love?", 20, 20, 1716, true, warlock)
  q(65603, "The Binding", 20, 20, 65602, true, warlock)
  B.quest[1717].race = "GNOME"
  B.breadcrumb(1717, 1716)
  side({ id = "warlock-sayaad", title = "Warlock: Succubus and Incubus", zone = m.stormwind,
    levels = { 20, 24 }, class = warlock, start = allianceWarlocks,
    sources = {
      "https://www.icy-veins.com/wow-forever/warlock-class-quests",
      "https://www.wowhead.com/forever/quest=1739/the-binding",
      "https://db.icy-veins.com/wow-forever/quests/65602",
      "https://conquestcapped.com/guides/wow-forever/wow-forever-warlock-quests/",
      "https://wowforeverclasses.com/articles/wow-forever-boats-zeppelins-flight-paths",
    },
    steps = {
      accept(1717, lago, "Take Lago's referral in the Forlorn Cavern if you are starting in Ironforge. If you are already in Stormwind, pick up Devourer of Souls directly from Gakin."),
      finish(1717, gakin, "Take the tram to Stormwind. Gakin is below the Slaughtered Lamb in the Mage Quarter."),
      accept(1716, gakin, "Take Devourer of Souls. A hearthstone set to Stormwind saves the return crossing."),
      finish(1716, takar, "Sail from Stormwind Harbor to Auberdine. In Ashenvale take Talondeep Path (42, 71) to Stonetalon, then the southeast road into the Barrens. Takar camps east of Camp Taurajo. Give Horde posts a wide berth."),
      accept(1738, takar, "Take Heartswood to unlock the Succubus. If you only want the Incubus, use Next on this pickup."),
      accept(65602, takar, "Take What Is Love? to unlock the Incubus. Wait for Takar to finish speaking if needed. Use Next here if you only want the Succubus."),
      objective(1738, at("Heartswood", 31.53, 31.52, ashenvale),
        "Head back into northwest Ashenvale. At Ordil'Aran, collect the Heartswood from the roots of the tree among the ruins. Watch for Dark Strand Excavators.",
        "Heartswood"),
      objective(65602, at("Wooden Figurine", 26, 22, ashenvale),
        "Go north past Maestra's Post to the house. Take the Unlit Torch from the table outside, light it at a campfire and burn the cart. Loot the figurine upstairs while the occupants are out.",
        "Wooden Figurine"),
      finish(1738, gakin, "Hearth to Stormwind if bound there, or return via Auberdine. Give the Heartswood to Gakin under the Slaughtered Lamb."),
      accept(1739, gakin),
      withItem(6913, objective(1739, circle,
        "Use the Heartswood Core at the circle in the crypt below Gakin and defeat the summoned Succubus.", "Summoned Succubus")),
      finish(1739, gakin, "Speak with Gakin to learn Summon Succubus."),
      finish(65602, gakin, "Give Gakin the Wooden Figurine at the Slaughtered Lamb in Stormwind."),
      accept(65603, gakin),
      withItem("Wooden Figurine", objective(65603, circle,
        "Use the Wooden Figurine at the circle in the crypt below Gakin and defeat the summoned Incubus.", "Summoned Incubus")),
      finish(65603, gakin, "Speak with Gakin to learn Summon Incubus."),
    },
  })

  q(1798, "Seeking Strahad", 30, 30, nil, nil, warlock)
  q(1758, "Tome of the Cabal", 30, 30, 1798, nil, warlock)
  q(1802, "Tome of the Cabal", 30, 30, 1758, nil, warlock)
  q(1804, "Tome of the Cabal", 30, 30, 1802, nil, warlock)
  q(1795, "The Binding", 30, 30, 1804, nil, warlock)
  side({ id = "warlock-felhunter", title = "Warlock: Felhunter", zone = m.stormwind,
    levels = { 30, 30 }, class = warlock, start = allianceWarlocks, sources = warlockSources, steps = {
      accept(1798, gakin, "Take the referral from Gakin below the Slaughtered Lamb in Stormwind."),
      finish(1798, strahad, "Take the Booty Bay boat to Ratchet. Learn the Ratchet flight path and find Strahad uphill behind the town."),
      accept(1758, strahad),
      finish(1758, krom, "Return to the Eastern Kingdoms and find Krom in Ironforge's Hall of Explorers."),
      accept(1802, krom),
      objective(1802, at("Moldy Tome", 27.78, 72.79, hillsbrad),
        "Loot the Moldy Tome from the murloc huts west of Southshore. In Thousand Needles, enter Splithoof Hold (44, 37), keep right and loot the Damaged Chest for the Tattered Manuscript.",
        "Moldy Tome", "Tattered Manuscript"),
      finish(1802, krom, "Take both book pieces to Krom in Ironforge before hunting for the rods."),
      accept(1804, krom),
      objective(1804, at("Dragonmaw camp", 47.7, 46.1, m.wetlands),
        "Keep the Reconstructed Tome. Kill Dragonmaw Bonewarders or Shadowwarders in the Wetlands for 3 Rods of Channeling.",
        "3 Rods of Channeling"),
      finish(1804, strahad, "Bring the rods and reconstructed tome to Strahad in Ratchet."),
      accept(1795, strahad),
      withItem(6999, objective(1795, strahad,
        "Follow Strahad and wait for his acolytes to complete the circle. Use the Tome of the Cabal inside it and defeat the summoned Felhunter.",
        "Summoned Felhunter")),
      finish(1795, strahad, "Wait for Strahad to return to his spot, then speak with him to learn Summon Felhunter."),
    },
  })

  q(1740, "The Orb of Soran'ruk", 25, 20, nil, nil, warlock)
  local doan = at("Doan Karhan", 49.31, 57.21, barrens)
  side({ id = "warlock-orb-of-soranruk", title = "Warlock: The Orb of Soran'ruk", zone = barrens,
    levels = { 20, 28 }, class = warlock, start = allianceWarlocks, sources = warlockSources, steps = {
      accept(1740, doan, "Find Doan at the camp east of Camp Taurajo. Pick this up when you visit Takar if you plan to run both dungeons."),
      objective(1740, at("Blackfathom Deeps", 14, 14, ashenvale),
        "Loot 3 small fragments from Twilight Acolytes in Blackfathom Deeps. Loot the large fragment from Shadowfang Darksouls past the courtyard in Shadowfang Keep (Silverpine 45, 68).",
        "3 Soran'ruk Fragments", "Large Soran'ruk Fragment"),
      finish(1740, doan, "Bring all four fragments back to Doan and choose a staff or off-hand."),
    },
  })

  q(335, "A Noble Brew", 30, 25, nil, nil, warlock)
  q(336, "A Noble Brew", 30, 25, 335, nil, warlock)
  q(397, "You Have Served Us Well", 30, 25, 336, nil, warlock)
  side({ id = "warlock-dread-mage-hat", title = "Warlock: Dread Mage Hat", zone = m.stormwind,
    levels = { 25, 30 }, class = warlock, start = allianceWarlocks,
    sources = { "https://senseos.gg/wiki/wow-forever/quests/335/a-noble-brew/", "https://polestar.guide/guides/class/warlock/dread-mage-hat" },
    steps = {
      accept(335, zardeth, "Find Zardeth downstairs in the Slaughtered Lamb in Stormwind's Mage Quarter."),
      objective(335, at("Tear of Tilloa", 78.35, 35.95, m.duskwood),
        "Pick the Tear of Tilloa from the garden at Manor Mistmantle north of Darkshire. Then find the Musquash Root at the base of Stonewrought Dam in the Wetlands (64.8, 75.3).",
        "Tear of Tilloa", "Musquash Root"),
      finish(335, zardeth),
      accept(336, zardeth),
      finish(336, at("Lord Baurles K. Wishock", 77.88, 48.95, m.stormwind),
        "Take the Black Claw Stout to Lord Wishock in the Hall of Petitioners in Stormwind Keep."),
      accept(397, zardeth, "Return to Zardeth at the Slaughtered Lamb for your reward."),
      finish(397, at("Zggi", 40.21, 85.31, m.stormwind), "Speak with Zggi beside Zardeth to receive the Dread Mage Hat."),
    },
  })
end

-- Druid and Shaman
do
  local at, q = B.at, B.q
  local accept, finish, objectiveAt = B.accept, B.finish, B.objectiveAt
  local action, withItem = B.action, B.withItem
  local maps = B.maps
  local moonglade, ashenvale = 1450, 1440
  route.extents[moonglade] = { 2308.333, 1539.583 }
  route.extents[ashenvale] = { 5766.666, 3843.75 }

  local mathrengyl = at("Mathrengyl Bearwalker", 35.37, 8.40, maps.darnassus)
  local dendrite = at("Dendrite Starblaze", 56.21, 30.64, moonglade)
  local shrine = at(nil, 36.0, 41.42, moonglade)
  local tajarri = at("Tajarri", 36.52, 40.10, moonglade)
  local silva = at("Silva Fil'naveth", 44.1, 45.2, moonglade)
  local druid = "DRUID"
  local nightElf, allianceDruids = "NIGHTELF", { "NIGHTELF", "SKYBORNE" }

  -- Heeding the Call (5923) is already in Teldrassil. Start at its destination.
  q(5921, "Moonglade", 10, 10, nil, nil, druid)
  q(5929, "Great Bear Spirit", 10, 10, 5921, nil, druid)
  q(5931, "Back to Darnassus", 10, 10, 5929, nil, druid)
  q(6001, "Body and Heart", 10, 10, 5931, nil, druid)
  side({ id = "druid-bear-form", title = "Druid: Bear Form", zone = maps.darnassus,
    levels = { 10, 12 }, class = druid, start = nightElf,
    sources = { "quest database Forever 0f7d8ad", "https://bindonforever.com/quest/6001" },
    steps = {
      accept(5921, mathrengyl, "See Mathrengyl upstairs in the Cenarion Enclave. If you have Heeding the Call, hand it in first."),
      finish(5921, dendrite, "Cast Teleport: Moonglade. Find Dendrite upstairs in Nighthaven."),
      accept(5929, dendrite),
      objectiveAt(5929, at("Great Bear Spirit", 39.1, 27.5, moonglade),
        "Follow the north shore west of Nighthaven. Speak with the Great Bear Spirit and finish its dialogue.",
        "Speak with the Great Bear Spirit"),
      finish(5929, dendrite, "Cast Teleport: Moonglade again or walk back to Dendrite."),
      accept(5931, dendrite),
      action("goto", silva, "Find Silva southwest of Nighthaven for the Druid flight to Rut'theran Village."),
      finish(5931, mathrengyl, "Take Silva's flight to Rut'theran, then go through the pink portal to Darnassus."),
      accept(6001, mathrengyl),
      withItem(15208, objectiveAt(6001, at(nil, 43.5, 45.97, maps.darkshore),
        "Take the Rut'theran boat to Auberdine. In the cave near Bashal'Aran, use Cenarion Moondust at the Moonkin Stone. Defeat Lunaclaw and speak to his spirit.",
        "Speak with Lunaclaw's spirit")),
      finish(6001, mathrengyl, "Take the Auberdine boat back to Rut'theran and return to Mathrengyl to learn Bear Form."),
    },
  })

  -- Skyborne druids get their Moonglade call from Sheldras in Stormwind, right after Child of
  -- Nature. Pick it up on the route; the teleport and hand-in wait for a side trip.
  q(94914, "Moonglade", 10, 10, nil, true, druid)
  B.quest[94914].race = "SKYBORNE"
  inline("valanaar", "turnin", 94912, {
    accept(94914, at("Sheldras Moontree", 35.84, 67.38, maps.stormwind), "Take Sheldras's next task while you are here."),
  })
  side({ id = "druid-moonglade-skyborne", title = "Druid: Moonglade (Skyborne)", zone = moonglade,
    levels = { 10, 12 }, class = druid, start = "SKYBORNE",
    sources = { "quest database Forever 0f7d8ad", "https://www.wowhead.com/forever/quest=94914/moonglade" },
    steps = {
      finish(94914, dendrite,
        "Cast Teleport: Moonglade and find Dendrite upstairs in Nighthaven. Ask him about the next lesson before you leave."),
    },
  })

  -- Forever captures identify 26 as Alliance. The pinned quest database swaps 26 and 27.
  q(26, "A Lesson to Learn", 16, 16, nil, nil, druid)
  q(29, "Trial of the Lake", 16, 16, 26, nil, druid)
  q(272, "Trial of the Sea Lion", 16, 16, 29, nil, druid)
  q(5061, "Aquatic Form", 16, 16, 272, nil, druid)
  side({ id = "druid-aquatic-form", title = "Druid: Aquatic Form", zone = maps.darnassus,
    levels = { 16, 18 }, class = druid, start = allianceDruids,
    sources = { "quest database Forever 0f7d8ad", "https://efficient.games/wowf/quests/id5061",
      "https://bindonforever.com/quest/26" },
    steps = {
      accept(26, mathrengyl,
        "Accept upstairs in the Cenarion Enclave. From Stormwind, take the harbor boat to Auberdine, then the Rut'theran boat and the pink portal."),
      finish(26, dendrite,
        "Cast Teleport: Moonglade and find Dendrite upstairs. If you lack the spell, check the Druid trainer. Sheldras Moontree in Stormwind can help Skyborne."),
      accept(29, dendrite, "Accept the lake trial when ready to dive. The bauble expires shortly after you loot it."),
      action("collect", at(nil, 54.15, 50.2, moonglade),
        "Dive for a Bauble Container on the lake bed and loot the Shrine Bauble. If this spot is empty, search nearby from the surface.",
        { item = 15877, quest = 29, name = "Shrine Bauble" }),
      withItem(15877, objectiveAt(29, shrine,
        "Go straight to the Shrine of Remulos on the west shore and use the bauble by the shrine tree.",
        "Use the Shrine Bauble")),
      finish(29, tajarri),
      accept(272, tajarri),
      action("goto", silva, "Go to Silva southwest of Nighthaven and take her Druid flight to Rut'theran."),
      action("collect", at(nil, 48.87, 11.32, maps.darkshore),
        "Take the boat to Auberdine, then head north along the coast. Dive to the Strange Lockbox between rock pillars. Loot the Half Pendant of Aquatic Agility and surface.",
        { item = 15883, quest = 272, name = "Half Pendant of Aquatic Agility" }),
      action("collect", at(nil, 17.94, 33.18, maps.westfall),
        "Take the Auberdine boat to Stormwind. In Westfall, swim west-northwest from Gold Coast Quarry. Loot the Half Pendant of Aquatic Endurance by the bubbling fissure and surface.",
        { item = 15882, quest = 272, name = "Half Pendant of Aquatic Endurance" }),
      withItem(15883, objectiveAt(272, shrine,
        "With both halves, teleport to Moonglade. Use the Half Pendant of Aquatic Agility at the Shrine of Remulos to join them.",
        "Pendant of the Sea Lion")),
      finish(272, dendrite, "Take the joined pendant to Dendrite in Nighthaven."),
      accept(5061, dendrite),
      action("goto", silva, "Go back to Silva for the Druid flight to Rut'theran Village."),
      finish(5061, mathrengyl, "Go through the Rut'theran portal to Darnassus. Show Mathrengyl the pendant to learn Aquatic Form."),
    },
  })

  local dwarf, shaman = "DWARF", "SHAMAN"
  local teo = at("Teo Hammerstorm", 28.79, 66.18, maps.dunMorogh)
  local ingrid = at("Ingrid Dunwald", 47.54, 51.96, maps.dunMorogh)
  local eldrun = at("Eldrun Stormbreaker", 47.10, 13.79, maps.ironforge)
  local earth = at("Minor Manifestation of Earth", 24.9, 61.9, maps.dunMorogh)
  local bruegs = at("Bruegs Kindleborn", 87.94, 44.80, maps.dunMorogh)
  local braldir = at("Braldir Ashmantle", 32.17, 65.97, maps.lochModan)
  local fire = at("Brazier of the Dormant Flame", 31.8, 64.5, maps.lochModan)
  local norric = at("Norric Lochthane", 41.76, 19.05, maps.lochModan)
  local hervdana = at("Hervdana Saegrund", 65.76, 76.52, maps.wetlands)
  local forgotten = at("Forgotten Shrine", 45.6, 59.88, maps.westfall)
  local water = at("Minor Manifestation of Water", 46.4, 59.3, maps.westfall)
  local totemGuide = "https://www.warcrafttavern.com/forever/guides/dwarf-shaman-totem-quests/"
  local function call(id, element, level, min, prior)
    q(id, "Call of " .. element, level, min, prior, true, shaman)
  end

  call(94373, "Earth", 4, 4)
  call(94374, "Earth", 4, 4, 94373)
  call(94375, "Earth", 4, 4, 94374)
  side({ id = "shaman-earth-totem", title = "Shaman: Earth Totem", zone = maps.dunMorogh,
    levels = { 4, 6 }, class = shaman, start = dwarf,
    sources = { "quest database Forever 0f7d8ad", totemGuide, "https://bindonforever.com/quest/94374" },
    steps = {
      accept(94373, teo, "Find Teo inside Anvilmar. If Ingrid or Eldrun sent you back to Teo, hand in that introduction first."),
      objectiveAt(94373, at(nil, 27.4, 80.8, maps.dunMorogh),
        "Kill Frostmane Troll Whelps and Frostmane Novices in southern Coldridge Valley. Loot two Iceclaw Bear Pendants.", "Iceclaw Bear Pendant (2)"),
      finish(94373, teo),
      accept(94374, teo),
      action("goto", at(nil, 25.8, 69.3, maps.dunMorogh), "Find the uphill trail southwest of Anvilmar."),
      withItem(6635, finish(94374, earth,
        "Follow the hill trail to the Spirit Stone. Drink the Earth Sapta there, then speak with the Minor Manifestation of Earth.")),
      accept(94375, earth),
      finish(94375, teo, "Bring the Rough Quartz back to Teo for your Earth Totem."),
    },
  })

  call(94449, "Fire", 10, 10)
  call(94465, "Fire", 11, 10, 94449)
  call(94466, "Fire", 14, 10, 94465)
  call(94467, "Fire", 14, 10, 94466)
  call(94468, "Fire", 14, 10, 94467)
  side({ id = "shaman-fire-totem", title = "Shaman: Fire Totem", zone = maps.dunMorogh,
    levels = { 10, 14 }, class = shaman, start = dwarf,
    sources = { "quest database Forever 0f7d8ad", totemGuide, "https://bindonforever.com/quest/94467" },
    steps = {
      accept(94449, ingrid, "Accept from Ingrid in Kharanos, Teo in Anvilmar or Eldrun in Ironforge. The reagent mobs are level 12-14, so bring help or come back around 14."),
      action("goto", at(nil, 86.7, 47.0, maps.dunMorogh),
        "Take the east road toward the north tunnel to Loch Modan. Find the uphill path behind the farm before the tunnel."),
      finish(94449, bruegs, "Follow the path up to Bruegs in the cave."),
      accept(94465, bruegs),
      finish(94465, braldir, "Cross into Loch Modan. South of Thelsamar, take the stone-marked uphill trail above Stonesplinter Valley to Braldir."),
      accept(94466, braldir),
      B.objectivePart(94466, 1, at(nil, 35.6, 20.2, maps.lochModan),
        "Go to Silver Stream Mine in northern Loch Modan. Loot one Fire Tar from a Tunnel Rat Geomancer.", "Fire Tar"),
      B.objectivePart(94466, 2, at(nil, 34.7, 85.3, maps.lochModan),
        "Head south to Stonesplinter Valley. Loot one Reagent Pouch from a Stonesplinter Seer.", "Reagent Pouch"),
      finish(94466, braldir),
      accept(94467, braldir),
      withItem(6636, objectiveAt(94467, fire,
        "Go uphill to the stone beside the brazier. Drink the Fire Sapta, defeat the Minor Manifestation of Fire and loot its Glowing Ember.", "Glowing Ember")),
      finish(94467, fire, "Place the Glowing Ember in the brazier."),
      accept(94468, fire),
      finish(94468, bruegs, "Return through the north tunnel to Bruegs' cave for your Fire Totem."),
    },
  })

  call(94494, "Water", 20, 20)
  call(94495, "Water", 22, 20, 94494)
  call(94497, "Water", 22, 20, 94495)
  call(94499, "Water", 22, 20, 94497)
  call(94500, "Water", 23, 20, 94499)
  call(94501, "Water", 23, 20, 94500)
  call(94502, "Water", 23, 20, 94501)
  call(94503, "Water", 23, 20, 94502)
  call(94505, "Water", 23, 20, 94503)
  side({ id = "shaman-water-totem", title = "Shaman: Water Totem", zone = maps.ironforge,
    levels = { 20, 23 }, class = shaman, start = dwarf,
    sources = { "quest database Forever 0f7d8ad", totemGuide, "https://forg.gg/en/forever/tips/shaman-totems" },
    steps = {
      accept(94494, eldrun, "Find Eldrun in Ironforge's Mystic Ward."),
      finish(94494, norric, "Find Norric at his hut on the northwest shore of Loch Modan, just south of Stonewrought Dam."),
      accept(94495, norric),
      finish(94495, hervdana, "Take the northern road through Dun Algaz into the Wetlands. At the falls by Thelgen Rock, follow the ramp up to Hervdana's cave."),
      accept(94497, hervdana),
      withItem(265732, objectiveAt(94497, at(nil, 64.8, 74.8, maps.wetlands),
        "Go down the ramp and use the Unfilled Brown Waterskin in the pool at the foot of the falls.", "Full Brown Waterskin")),
      finish(94497, hervdana),
      accept(94499, hervdana),
      withItem(265747, objectiveAt(94499, at(nil, 73.7, 61.6, maps.redridge),
        "Travel to Lakeshire. Follow Lake Everstill's south shore east to Stonewatch Falls. Use the Unfilled Red Waterskin in the water near the Nightcrawler Murlocs.",
        "Full Red Waterskin")),
      finish(94499, hervdana, "Take the filled red skin back to Hervdana in the Wetlands."),
      accept(94500, hervdana),
      withItem(265772, objectiveAt(94500, at(nil, 37.0, 51.6, ashenvale),
        "Take the Menethil boat to Auberdine via Southshore. From Auberdine follow the road south into Ashenvale to Astranaar. Use the Unfilled Blue Waterskin in the lake by town.",
        "Full Blue Waterskin")),
      finish(94500, hervdana, "Return to Auberdine for the Menethil boat, then take the blue skin back to Hervdana."),
      accept(94501, hervdana),
      finish(94501, norric, "Carry the Vial of Purest Water back to Norric in Loch Modan."),
      accept(94502, norric),
      withItem(6637, objectiveAt(94502, forgotten,
        "Go to Westfall. At Stendel's Pond near Moonbrook, drink the Water Sapta. Kill the corrupt water manifestation and loot its bracers.",
        "Corrupt Manifestation's Bracers")),
      finish(94502, forgotten, "Offer the bracers and Remaining Drops of Purest Water at the Forgotten Shrine by the pond."),
      accept(94503, forgotten),
      finish(94503, water, "Speak to the cleansed Minor Manifestation of Water in the pond."),
      accept(94505, water),
      finish(94505, norric, "Take the Shard of Water back to Norric in Loch Modan for your Water Totem."),
    },
  })
end

-- Additional Druid and Shaman unlocks
do
  local at, q, accept, finish, goal = B.at, B.q, B.accept, B.finish, B.objectiveAt
  local m, glade = B.maps, 1450
  local druid, shaman = "DRUID", "SHAMAN"
  local mathrengyl = at("Mathrengyl Bearwalker", 35.37, 8.4, m.darnassus)
  local dendrite = at("Dendrite Starblaze", 56.21, 30.64, glade)
  local alanndarian = at("Alanndarian Nightsong", 37.69, 40.66, m.darkshore)
  local toDarnassus = "Take Silva's flight from Nighthaven to Rut'theran. Use the pink portal to enter Darnassus and go upstairs in the Cenarion Enclave."
  q(6121, "Lessons Anew", 14, 14, nil, nil, druid)
  q(6122, "The Principal Source", 14, 14, 6121, nil, druid)
  q(6123, "Gathering the Cure", 14, 14, 6122, nil, druid)
  q(6124, "Curing the Sick", 14, 14, 6123, nil, druid)
  q(6125, "Power over Poison", 14, 14, 6124, nil, druid)
  side({ id = "druid-cure-poison", title = "Druid: Cure Poison", zone = m.darnassus,
    levels = { 14, 16 }, class = druid, start = { "NIGHTELF", "SKYBORNE" },
    sources = { "https://polestar.guide/guides/class/druid/cure-poison", "https://pd.zroot.it/forever/quests/6121" },
    steps = {
      accept(6121, mathrengyl, "Find Mathrengyl upstairs in the Cenarion Enclave. Bring 5 Earthroot for a later step."),
      finish(6121, dendrite, "Teleport to Moonglade and meet Dendrite upstairs in Nighthaven."),
      accept(6122, dendrite),
      B.withItem(15844, goal(6122, at("Cliffspring Falls", 55, 33.5, m.darkshore),
        "Fly to Darkshore. Climb to the cave above Cliffspring Falls, clear nearby naga, and use the sampler at the cave mouth. Be ready for an ambush.",
        "Filled Cliffspring Falls Sampler")),
      finish(6122, alanndarian, "Bring the sample to Alanndarian at the north end of Auberdine."),
      accept(6123, alanndarian),
      goal(6123, nil, "Gather Lunar Fungus from fungal blooms in moonkin caves east of Auberdine. Gather or buy Earthroot if you did not bring it.",
        "12 Lunar Fungus", "5 Earthroot"),
      finish(6123, alanndarian),
      accept(6124, alanndarian),
      B.withItem(15826, goal(6124, nil, "Look for living Sickly Deer along the road outside Auberdine. Use a dose of the salve on each deer to cure it.",
        "10 Sickly Deer cured")),
      finish(6124, dendrite, "Teleport to Moonglade and report to Dendrite."),
      accept(6125, dendrite),
      finish(6125, mathrengyl, toDarnassus .. " Turn in to learn Cure Poison."),
    },
  })

  local function catForm(race, spirit, intro, trial, blessing)
    local windborne = race == "SKYBORNE"
    local title = windborne and "The Great Windborne Cat Spirit" or "The Great Cat Spirit"
    q(98393, "The Great Cat Spirit", 20, 20, nil, true, druid)
    q(intro, title, 20, 20, 98393, true, druid)
    q(trial, title, 20, 20, intro, true, druid)
    q(blessing, windborne and "Blessings of the Great Windborne Cat Spirit" or "Blessings of the Great Cat Spirit",
      20, 20, trial, true, druid)
    q(98397, "To Darnassus", 20, 20, blessing, true, druid)
    side({ id = windborne and "druid-cat-skyborne" or "druid-cat-night-elf",
      title = "Druid: Cat Form", zone = m.darnassus, levels = { 20, 22 }, class = druid, start = race,
      sources = { "https://polestar.guide/guides/class/druid/cat-form", "https://warcraft.wiki.gg/wiki/To_Darnassus_(Forever)" },
      steps = {
        accept(98393, mathrengyl, "Find Mathrengyl upstairs in the Cenarion Enclave."),
        finish(98393, dendrite, "Teleport to Moonglade and meet Dendrite upstairs in Nighthaven."),
        accept(intro, dendrite),
        finish(intro, spirit, "Follow the path around the lake to the spirit on the southern hills."),
        accept(trial, spirit),
        goal(trial, at(nil, 72.4, 66.0, glade),
          "Enter the Stormrage Barrow Dens from the east side of the lake. Leave shapeshift and use the statue near the entrance to hide from the spirits. Search the alcoves past the bridge for the three relics. Return to the entrance statue if your stealth runs out.",
          "Relic of the Fang", "Relic of the Claw", "Relic of the Silent Shadow"),
        finish(trial, spirit, "Take all three relics back to the spirit in southern Moonglade."),
        accept(blessing, spirit),
        finish(blessing, dendrite, "Teleport back to Nighthaven and hand in to Dendrite upstairs."),
        accept(98397, dendrite),
        finish(98397, mathrengyl, toDarnassus .. " Turn in to learn Cat Form."),
      },
    })
  end
  catForm("NIGHTELF", at("Great Cat Spirit", 58.39, 73.52, glade), 98394, 98396, 98731)
  catForm("SKYBORNE", at("Avatar of Saeyleenan", 43.92, 73.44, glade), 98341, 98404, 98738)

  q(94789, "Call of Air", 30, 30, nil, true, shaman)
  side({ id = "shaman-air-totem", title = "Shaman: Air Totem", zone = m.ironforge,
    levels = { 30, 30 }, class = shaman, start = "DWARF",
    sources = { "https://db.icy-veins.com/wow-forever/quests/94789",
      "https://urgametips.com/wow-forever/quest-guides/call-air-alliance-veyric-thunderhame-arathi-totem/" },
    steps = {
      accept(94789, at("Eldrun Stormbreaker", 47.10, 13.79, m.ironforge), "Find Eldrun in Ironforge's Mystic Ward."),
      finish(94789, at("Veyric Thunderhame", 59.84, 27.57, 1417),
        "Take the northern road through the Wetlands and cross the Thandol Span. Follow the road into Arathi Highlands, then head into the northern hills to meet Veyric for your Air Totem."),
    },
  })
end

-- Levels 30-60. Source notes: tools/audits/2026-11-10-class-30-60.md.
-- A class chain that ends inside a dungeon is listed on that dungeon's guide, so the library
-- recommends the run to that class.
local function linkRun(dungeonId, sectionIds)
  for _, section in ipairs(route.sections) do
    if section.id == dungeonId then
      section.links = section.links or {}
      for _, id in ipairs(sectionIds) do section.links[#section.links + 1] = id end
      return
    end
  end
  error("class quests: no dungeon guide " .. dungeonId)
end

-- Warrior: the Whirlwind weapon from Bath'rah in Alterac, then the Fallen Hero's chain at 50.
do
  local m, at, q = B.maps, B.at, B.q
  local accept, finish, goal, part, note = B.accept, B.finish, B.objectiveAt, B.objectivePart, B.note
  local warrior = "WARRIOR"
  local qdb = "quest database Forever 0f7d8ad"

  local klannoc = at("Klannoc Macleod", 68.62, 49.16, m.barrens)
  local bathrah = at("Bath'rah the Windwatcher", 80.5, 66.92, m.alterac)
  local cauldron = at("Bath'rah's Cauldron", 79.32, 66.8, m.alterac)
  q(1791, "The Windwatcher", 30, 30, 1719, nil, warrior)
  q(1712, "Cyclonian", 40, 30, 1791, nil, warrior)
  q(1713, "The Summoning", 40, 30, 1712, nil, warrior)
  q(1792, "Whirlwind Weapon", 40, 30, 1713, nil, warrior)
  side({ id = "warrior-whirlwind-weapon", title = "Warrior: Whirlwind Weapon", zone = m.alterac,
    levels = { 30, 40 }, class = warrior, start = { "HUMAN", "DWARF", "GNOME", "NIGHTELF", "SKYBORNE" },
    sources = { qdb, "https://www.wowhead.com/forever/quest=1712", "https://www.wowhead.com/forever/quest=1713" },
    steps = {
      accept(1791, klannoc, "After The Affray, ask Klannoc on Fray Island about the Windwatcher. Keep it until you reach Alterac."),
      finish(1791, bathrah,
        "Bath'rah camps beside his cauldron in the south-east hills of Alterac, a short climb from the Hillsbrad and Arathi roads."),
      accept(1712, bathrah, "Take Cyclonian. Bath'rah's Parchment lists a Liferoot, 30 Bloodscalp Tusks and the Essence of the Exile."),
      part(1712, 2, at(nil, 24.8, 11.7, m.stv),
        "In northern Stranglethorn, kill Bloodscalp trolls in the coastal camps for 30 tusks. Stranglethorn's Bloodscalp Ears stop uses the same camps.",
        "30 Bloodscalp Tusk"),
      part(1712, 1, nil,
        "Pick a Liferoot from a herb node by a stream or lake, or buy one from the Auction House or an herb vendor.", "Liferoot"),
      note(B.action("collect", at("Burning Exile", 25.6, 30.4, m.arathi),
        "In Arathi, kill Exile elementals until each charm drops: Burning Exiles in the north-west hills, Thundering Exiles in the middle (52, 50) and Cresting Exiles in the north-east (67, 30). Drywhisker kobolds in the eastern gorge drop all three.",
        { items = { { 4479, 1 }, { 4480, 1 }, { 4481, 1 } }, quest = 1712, name = "Burning, Thundering and Cresting Charm" }),
        "Charm drop sources are classic data; check them in game."),
      note(part(1712, 3, cauldron,
        "Take the three charms to Bath'rah's Cauldron beside him and combine them there for the Essence of the Exile.",
        "Essence of the Exile"),
        "The cauldron's own quest (Essence of the Exile, 1714) is not in the Forever client. Check how the essence is made."),
      finish(1712, bathrah),
      accept(1713, bathrah, "Accept when you are ready to fight. Cyclonian is a level 40 elite, so bring a friend or two."),
      note(goal(1713, bathrah,
        "Kill Cyclonian when it is summoned near Bath'rah and loot the Whirlwind Heart.", "Whirlwind Heart"),
        "Check where Cyclonian appears and whether Bath'rah starts the summoning."),
      finish(1713, bathrah),
      accept(1792, bathrah),
      finish(1792, bathrah, "Speak with Bath'rah again and choose your Whirlwind weapon."),
    } })

  local wu = at("Wu Shen", 80.55, 59.87, m.stormwind)
  local hero = at("Fallen Hero of the Horde", 34.29, 66.14, m.swamp)
  local temple = at("Temple of Atal'Hakkar", 69.7, 53.5, m.swamp)
  q(8417, "A Troubled Spirit", 50, 50, nil, nil, warrior)
  q(8423, "Warrior Kinship", 52, 50, 8417, nil, warrior)
  q(8424, "War on the Shadowsworn", 52, 50, 8423, nil, warrior)
  q(8425, "Voodoo Feathers", 52, 50, 8424, nil, warrior)
  side({ id = "warrior-voodoo-feathers", title = "Warrior: Voodoo Feathers", zone = m.swamp,
    levels = { 52, 54 }, class = warrior, links = { "dungeon-sunken-temple" },
    sources = { qdb, "https://www.wowhead.com/forever/quest=8425" },
    steps = {
      accept(8417, wu,
        "From level 50, Wu Shen in Stormwind's Old Town has A Troubled Spirit. Kelv Sternhammer in Ironforge and Darnath Bladesinger in Darnassus give the same quest."),
      finish(8417, hero, "The Fallen Hero kneels by the road where the Swamp of Sorrows meets the Blasted Lands."),
      accept(8423, hero),
      goal(8423, at(nil, 52.0, 54.0, m.blasted), "Ride south into the Blasted Lands and kill Helboars in the middle of the zone.", "7 Helboar"),
      finish(8423, hero),
      accept(8424, hero),
      goal(8424, at(nil, 65.0, 34.0, m.blasted),
        "Clear the Shadowsworn camps south of Nethergarde Keep: adepts, cultists and thugs.",
        "Shadowsworn Adepts", "Shadowsworn Cultists", "Shadowsworn Thugs"),
      finish(8424, hero),
      accept(8425, hero, "Voodoo Feathers needs a Sunken Temple group."),
      goal(8425, temple,
        "Inside the Sunken Temple, kill the six troll minibosses on the upper ring for two Amber, two Blue and two Green feathers.",
        "2 Amber Voodoo Feather", "2 Blue Voodoo Feather", "2 Green Voodoo Feather"),
      finish(8425, hero, "Bring the feathers back to the Fallen Hero for your reward."),
    } })
end

-- Paladin: the warhorse at 40 on the route's Stormwind visit, the Mightstone chain at 50.
do
  local m, at, q = B.maps, B.at, B.q
  local accept, finish, goal, note, optional = B.accept, B.finish, B.objectiveAt, B.note, B.optional
  local paladin, races = "PALADIN", { "HUMAN", "DWARF" }
  local qdb = "quest database Forever 0f7d8ad"
  local function p(id, name, level, min, prev)
    q(id, name, level, min, prev, nil, paladin)
    B.quest[id].race = races
  end

  local duthorian = at("Duthorian Rall", 50.48, 47.49, m.stormwind)
  p(4485, "The Tome of Nobility", 40, 40)
  p(4486, "The Tome of Nobility", 40, 40)
  p(1661, "The Tome of Nobility", 40, 40)
  -- The trainers' referrals (Arthur the Faithful, Brandur Ironhammer) lead to Duthorian.
  B.breadcrumb(4485, 1661)
  B.breadcrumb(4486, 1661)
  inline("stv-41", "goto", nil, {
    optional(finish(4485, duthorian, "Hand Arthur's Tome of Nobility referral to Duthorian Rall in the Cathedral of Light.")),
    optional(finish(4486, duthorian, "Hand Brandur's Tome of Nobility referral to Duthorian Rall in the Cathedral of Light.")),
    accept(1661, duthorian, "Paladins: from level 40, Duthorian Rall in the Cathedral of Light has The Tome of Nobility."),
    note(finish(1661, duthorian, "Speak with Duthorian again to learn Summon Warhorse."),
      "Check that the quest still teaches the warhorse in Forever."),
  })

  local grayson = at("Lord Grayson Shadowbreaker", 48.43, 50.22, m.stormwind)
  local ashlam = at("Commander Ashlam Valorfist", 42.7, 84.03, m.wpl)
  local thelDanis = at("High Priest Thel'danis", 52.05, 83.27, m.wpl)
  p(8415, "Chillwind Point", 52, 50)
  p(8414, "Dispelling Evil", 52, 50, 8415)
  p(8416, "Inert Scourgestones", 52, 50, 8414)
  p(8418, "Forging the Mightstone", 52, 50, 8416)
  side({ id = "paladin-mightstone", title = "Paladin: Forging the Mightstone", zone = m.wpl,
    levels = { 52, 54 }, class = paladin, start = races, links = { "dungeon-sunken-temple" },
    sources = { qdb, "https://www.wowhead.com/forever/quest=8418" },
    steps = {
      accept(8415, grayson, "From level 50, Lord Grayson Shadowbreaker in the Cathedral of Light sends you to Chillwind Camp."),
      finish(8415, ashlam, "Fly to Chillwind Camp in the Western Plaguelands. Commander Ashlam stands in the middle of the camp."),
      accept(8414, ashlam),
      goal(8414, at(nil, 49.0, 80.0, m.wpl),
        "Kill skeletons in the graveyard hills east of Chillwind Camp, or around Andorhal, for 20 Minion's Scourgestones.",
        "20 Minion's Scourgestone"),
      finish(8414, thelDanis, "High Priest Thel'danis waits a short ride east of Chillwind Camp."),
      accept(8416, thelDanis),
      finish(8416, ashlam, "Take the Inert Scourgestone back to Commander Ashlam."),
      accept(8418, ashlam, "Forging the Mightstone needs a Sunken Temple group."),
      goal(8418, at("Temple of Atal'Hakkar", 69.7, 53.5, m.swamp),
        "Inside the Sunken Temple, kill the six troll minibosses on the upper ring for two Amber, two Blue and two Green feathers.",
        "2 Amber Voodoo Feather", "2 Blue Voodoo Feather", "2 Green Voodoo Feather"),
      finish(8418, ashlam, "Bring the feathers to Commander Ashlam for your reward."),
    } })
end

-- Hunter and Priest: Ogtinc on the Azshara cliffs, ending with Morphaz in the Sunken Temple.
do
  local m, at, q = B.maps, B.at, B.q
  local accept, finish, goal = B.accept, B.finish, B.objectiveAt
  local qdb = "quest database Forever 0f7d8ad"
  local ogtinc = at("Ogtinc", 42.4, 42.62, m.azshara)
  local coursers = at(nil, 40.0, 70.0, m.azshara)
  local temple = at("Temple of Atal'Hakkar", 69.7, 53.5, m.swamp)
  local ogtincText = "Ogtinc lives on the clifftop above the Ruins of Eldarath in Azshara. Fly to Talrendis Point and ride north-east."

  local hunter = "HUNTER"
  q(8151, "The Hunter's Charm", 52, 50, nil, nil, hunter)
  q(8153, "Courser Antlers", 52, 50, 8151, nil, hunter)
  q(8231, "Wavethrashing", 52, 50, 8153, nil, hunter)
  q(8232, "The Green Drake", 52, 50, 8231, nil, hunter)
  side({ id = "hunter-green-drake", title = "Hunter: The Green Drake", zone = m.azshara,
    levels = { 52, 54 }, class = hunter, links = { "dungeon-sunken-temple" },
    sources = { qdb, "https://www.wowhead.com/forever/quest=8232" },
    steps = {
      accept(8151, at("Ulfir Ironbeard", 67.59, 35.78, m.stormwind),
        "From level 50, any Alliance Hunter trainer has The Hunter's Charm: Ulfir Ironbeard in Stormwind's Dwarven District, Olmin Burningbeard in Ironforge or Dorion in Darnassus."),
      finish(8151, ogtinc, ogtincText),
      accept(8153, ogtinc),
      goal(8153, coursers, "Hunt Mosshoof Coursers in the forests of southern Azshara until a pair of perfect antlers drops.", "Perfect Courser Antlers"),
      finish(8153, ogtinc),
      accept(8231, ogtinc),
      goal(8231, at(nil, 88.0, 30.0, m.azshara), "Ride to the eastern coast and kill Wavethrashers in the surf for their scales.",
        "6 Wavethrasher Scales"),
      finish(8231, ogtinc),
      accept(8232, ogtinc, "The Green Drake needs a Sunken Temple group."),
      goal(8232, temple, "Inside the Sunken Temple, kill the green dragon Morphaz for his tooth.", "Tooth of Morphaz"),
      finish(8232, ogtinc, "Bring the tooth back to Ogtinc in Azshara."),
    } })

  local priest = "PRIEST"
  q(8254, "Cenarion Aid", 52, 50, nil, nil, priest)
  q(8255, "Of Coursers We Know", 52, 50, 8254, nil, priest)
  q(8256, "The Ichor of Undeath", 52, 50, 8255, nil, priest)
  q(8257, "Blood of Morphaz", 52, 50, 8256, nil, priest)
  side({ id = "priest-blood-of-morphaz", title = "Priest: Blood of Morphaz", zone = m.azshara,
    levels = { 52, 54 }, class = priest, links = { "dungeon-sunken-temple" },
    sources = { qdb, "https://www.wowhead.com/forever/quest=8257" },
    steps = {
      accept(8254, at("High Priestess Laurena", 49.53, 44.6, m.stormwind),
        "From level 50, High Priestess Laurena in the Cathedral of Light has Cenarion Aid. High Priest Rohan in Ironforge and the priestesses in Darnassus give it too."),
      finish(8254, ogtinc, ogtincText),
      accept(8255, ogtinc),
      goal(8255, coursers, "Hunt Mosshoof Coursers in the forests of southern Azshara for healthy glands.", "4 Healthy Courser Gland"),
      finish(8255, ogtinc),
      accept(8256, ogtinc),
      goal(8256, at(nil, 49.0, 80.0, m.wpl),
        "Kill skeletons in the Western Plaguelands, around Andorhal or east of Chillwind Camp, until an Ichor of Undeath drops. Zanzil's zombies in Stranglethorn drop it too.",
        "Ichor of Undeath"),
      finish(8256, ogtinc),
      accept(8257, ogtinc, "Blood of Morphaz needs a Sunken Temple group. It is handed in at the Emerald Sanctuary in Felwood."),
      goal(8257, temple, "Inside the Sunken Temple, kill the green dragon Morphaz for his blood.", "Blood of Morphaz"),
      finish(8257, at("Greta Mosshoof", 51.21, 82.11, m.felwood),
        "Bring the blood to Greta Mosshoof at the Emerald Sanctuary in southern Felwood."),
    } })
end

-- Rogue and Mage: Archmage Xylem's errands in Azshara, ending with Morphaz in the Sunken Temple.
do
  local m, at, q = B.maps, B.at, B.q
  local accept, finish, goal, note = B.accept, B.finish, B.objectiveAt, B.note
  local qdb = "quest database Forever 0f7d8ad"
  local xylem = at("Archmage Xylem", 29.25, 40.21, m.azshara)
  local sanath = at("Sanath Lim-yo", 28.11, 50.09, m.azshara)
  local temple = at("Temple of Atal'Hakkar", 69.7, 53.5, m.swamp)
  local passage = "Check what Sanath Lim-yo asks before he sends you up to Xylem."

  local rogue = "ROGUE"
  local jorach = at("Lord Jorach Ravenholdt", 86.02, 78.88, m.alterac)
  q(8233, "A Simple Request", 52, 50, nil, nil, rogue)
  q(8234, "Sealed Azure Bag", 52, 50, 8233, nil, rogue)
  q(8235, "Encoded Fragments", 52, 50, 8234, nil, rogue)
  q(8236, "The Azure Key", 52, 50, 8235, nil, rogue)
  side({ id = "rogue-azure-key", title = "Rogue: The Azure Key", zone = m.azshara,
    levels = { 52, 54 }, class = rogue, links = { "dungeon-sunken-temple" },
    sources = { qdb, "https://www.wowhead.com/forever/quest=8236" },
    steps = {
      accept(8233, at("Lord Tony Romano", 80.28, 68.58, m.stormwind),
        "From level 50, Lord Tony Romano at SI:7 has A Simple Request. Ormyr Flinteye in Ironforge and Anishar in Darnassus give it too."),
      finish(8233, jorach, "Lord Jorach waits in Ravenholdt Manor. Take the cave trail north of Durnholde Keep in Hillsbrad."),
      accept(8234, jorach),
      goal(8234, at(nil, 44.0, 23.0, m.azshara), "In northern Azshara, kill Timbermaw Shamans until the Sealed Azure Bag drops.",
        "Sealed Azure Bag"),
      note(finish(8234, xylem,
        "Archmage Xylem's tower stands on the western cliffs of Azshara. Ask Sanath Lim-yo, at its foot, for passage up."), passage),
      accept(8235, xylem),
      goal(8235, at(nil, 52.0, 25.0, m.azshara), "Kill Thunderhead hippogryphs across Azshara for their encoded fragments.",
        "10 Encoded Fragment"),
      finish(8235, xylem),
      accept(8236, xylem, "The Azure Key needs a Sunken Temple group."),
      goal(8236, temple, "Inside the Sunken Temple, kill the green dragon Morphaz for the Azure Key.", "Azure Key"),
      finish(8236, jorach, "Take the key back to Lord Jorach at Ravenholdt Manor."),
    } })

  local mage = "MAGE"
  q(8250, "Magecraft", 52, 50, nil, nil, mage)
  q(8251, "Magic Dust", 52, 50, 8250, nil, mage)
  q(8252, "The Siren's Coral", 52, 50, 8251, nil, mage)
  q(8253, "Destroy Morphaz", 52, 50, 8252, nil, mage)
  side({ id = "mage-destroy-morphaz", title = "Mage: Destroy Morphaz", zone = m.azshara,
    levels = { 52, 54 }, class = mage, links = { "dungeon-sunken-temple" },
    sources = { qdb, "https://www.wowhead.com/forever/quest=8253" },
    steps = {
      accept(8250, at("Elsharin", 48.21, 87.22, m.stormwind),
        "From level 50, Elsharin in Stormwind's Mage Quarter has Magecraft. Juli Stormkettle in Ironforge gives it too."),
      finish(8250, sanath, "Sanath Lim-yo stands at the foot of Archmage Xylem's tower on the western cliffs of Azshara."),
      note(accept(8251, xylem, "Ask Sanath for passage up the tower, then take Magic Dust from Xylem."), passage),
      goal(8251, at(nil, 57.0, 28.0, m.azshara), "Kill blood elves at their camp in northern Azshara for glittering dust.",
        "10 Glittering Dust"),
      finish(8251, xylem),
      accept(8252, xylem),
      goal(8252, at(nil, 39.0, 54.0, m.azshara), "Kill Spitelash Sirens around the Ruins of Eldarath for enchanted coral.",
        "6 Enchanted Coral"),
      finish(8252, xylem),
      accept(8253, xylem, "Destroy Morphaz needs a Sunken Temple group."),
      goal(8253, temple, "Inside the Sunken Temple, kill the green dragon Morphaz for the Arcane Shard.", "Arcane Shard"),
      finish(8253, xylem, "Bring the shard back to Archmage Xylem."),
    } })

  local tabetha = at("Tabetha", 46.06, 57.09, m.dustwallow)
  q(1953, "Return to the Marsh", 40, 35, nil, nil, mage)
  q(1954, "The Infernal Orb", 40, 35, 1953, nil, mage)
  q(1955, "The Exorcism", 40, 35, 1954, nil, mage)
  q(1956, "Power in Uldaman", 40, 35, 1955, nil, mage)
  q(1957, "Mana Surges", 40, 35, 1956, nil, mage)
  q(1958, "Celestial Power", 40, 35, 1957, nil, mage)
  side({ id = "mage-celestial-power", title = "Mage: Celestial Power", zone = m.dustwallow,
    levels = { 38, 42 }, class = mage, links = { "dungeon-uldaman" },
    sources = { qdb, "https://www.wowhead.com/forever/quest=1958" },
    steps = {
      accept(1953, at("Jennea Cannon", 49.56, 85.8, m.stormwind),
        "From level 35, Jennea Cannon in the Wizard's Sanctum sends you back to Tabetha. Bink in Ironforge gives the same quest."),
      finish(1953, tabetha, "Take the Menethil ship to Theramore and follow the road west to Tabetha's hut."),
      accept(1954, tabetha),
      goal(1954, at(nil, 53.0, 78.0, m.desolace),
        "In Desolace, kill Burning Blade Summoners at Mannoroc Coven or in Shadowbreak Ravine until an Infernal Orb drops.",
        "Infernal Orb"),
      finish(1954, tabetha),
      accept(1955, tabetha, "Heal up first: Tabetha calls out the Demon of the Orb, a level 40 elite."),
      goal(1955, tabetha, "Kill the Demon of the Orb beside Tabetha's hut, then speak with her.", "Demon of the Orb slain"),
      finish(1955, tabetha),
      accept(1956, tabetha, "Power in Uldaman needs an Uldaman group."),
      goal(1956, at("Uldaman entrance", 42.4, 12.9, m.badlands), "Inside Uldaman, kill the Obsidian Sentinel for its power source.",
        "Obsidian Power Source"),
      finish(1956, tabetha),
      accept(1957, tabetha, "The Mana Surges come at once and the quest is timed. Start with full mana."),
      goal(1957, tabetha, "Kill the Mana Surges around Tabetha's hut before the timer runs out.", "12 Mana Surge"),
      finish(1957, tabetha),
      accept(1958, tabetha),
      finish(1958, tabetha, "Speak with Tabetha again and choose your reward."),
    } })
end

-- Warlock: the felsteed at 40 on the route, the Orb of Orahil, and Impsy's chains in Felwood.
do
  local m, at, q = B.maps, B.at, B.q
  local accept, finish, goal, note, optional, withItem = B.accept, B.finish, B.objectiveAt, B.note, B.optional, B.withItem
  local warlock = "WARLOCK"
  local qdb = "quest database Forever 0f7d8ad"
  local strahad = at("Strahad Farsan", 62.63, 35.5, m.barrens)
  local menara = at("Menara Voidrender", 62.51, 35.45, m.barrens)
  local demisette = at("Demisette Cloyce", 39.24, 84.96, m.stormwind)
  local tabetha = at("Tabetha", 46.06, 57.09, m.dustwallow)

  -- Briarthorn (Ironforge) and Demisette (Stormwind) give the same letter for Strahad.
  q(4487, "Summon Felsteed", 40, 40, nil, nil, warlock)
  q(4488, "Summon Felsteed", 40, 40, nil, nil, warlock)
  q(4490, "Summon Felsteed", 40, 40, nil, nil, warlock)
  B.breadcrumb(4487, 4490)
  B.breadcrumb(4488, 4490)
  -- Briarthorn's letter (4487) is only a pointer: Strahad offers 4490 without it, and carrying it through the
  -- Badlands put a warlock's log at 21 (tools/audits/2026-11-25-horde-36-40-alliance-41-45.md).
  inline("stv-41", nil, nil, {
    optional(finish(4488, strahad, "Give Demisette's letter to Strahad Farsan, uphill behind Ratchet.")),
    optional(finish(4487, strahad, "If you carry Briarthorn's letter, give it to Strahad Farsan.")),
    accept(4490, strahad, "Warlocks: from level 40, climb the hill behind Ratchet to Strahad Farsan. He teaches Summon Felsteed; no letter is needed."),
    finish(4490, strahad, "Speak with Strahad again to learn Summon Felsteed."),
  })

  q(4965, "Knowledge of the Orb of Orahil", 35, 35, nil, nil, warlock)
  q(4968, "Knowledge of the Orb of Orahil", 35, 35, nil, nil, warlock)
  q(1799, "Fragments of the Orb of Orahil", 40, 35, nil, nil, warlock)
  q(4962, "Shard of a Felhound", 40, 35, nil, nil, warlock)
  q(4961, "Cleansing of the Orb of Orahil", 40, 35, 1799, nil, warlock)
  q(4976, "Returning the Cleansed Orb", 40, 35, 4961, nil, warlock)
  q(4964, "The Completed Orb of Dar'Orahil", 40, 35, 4976, nil, warlock)
  B.breadcrumb(4965, 1799)
  B.breadcrumb(4968, 1799)
  side({ id = "warlock-orb-of-orahil", title = "Warlock: The Orb of Orahil", zone = m.barrens,
    levels = { 38, 41 }, class = warlock,
    sources = { qdb, "https://www.wowhead.com/forever/quest=1799", "https://www.wowhead.com/forever/quest=4964" },
    steps = {
      accept(4968, demisette,
        "From level 35, Demisette Cloyce below the Slaughtered Lamb has Knowledge of the Orb of Orahil. Briarthorn in Ironforge gives the same referral."),
      optional(finish(4965, menara, "Give Briarthorn's referral to Menara Voidrender above Ratchet.")),
      finish(4968, menara, "Take the Booty Bay boat to Ratchet. Menara Voidrender stands beside Strahad, uphill behind the town."),
      accept(1799, menara),
      note(accept(4962, at("Acolyte Wytula", 62.64, 35.3, m.barrens),
        "Speak with Menara's acolytes. This guide takes Acolyte Wytula's felhound path; Acolyte Magaz offers an infernal one instead."),
        "Check which orb each acolyte's path leads to."),
      withItem(12647, goal(4962, at(nil, 56.0, 75.0, m.desolace),
        "In Desolace, use the Felhas Ruby on a felhound (Mage Hunters and Mana Eaters) at Mannoroc Coven.",
        "Imprisoned Felhound Spirit")),
      goal(1799, at(nil, 53.0, 78.0, m.desolace), "Kill Burning Blade Summoners at Mannoroc Coven until an Infernal Orb drops.",
        "Infernal Orb"),
      finish(1799, tabetha, "Fly to Theramore and follow the road west to Tabetha's hut."),
      accept(4961, tabetha, "Heal up first: Tabetha calls out the Demon of the Orb, a level 40 elite."),
      goal(4961, tabetha, "Kill the Demon of the Orb beside Tabetha's hut, then speak with her.", "Demon of the Orb slain"),
      finish(4961, tabetha),
      accept(4976, tabetha),
      finish(4962, menara, "Take the cleansed orb, the ruby and the spirit back to Menara above Ratchet."),
      finish(4976, menara),
      accept(4964, menara),
      finish(4964, menara, "Wait while Menara completes the orb, then speak with her again for the Orb of Dar'Orahil."),
    } })

  local impsy = at("Impsy", 41.36, 45.02, m.felwood)
  local niby = at("Niby the Almighty", 41.38, 44.85, m.felwood)
  q(8419, "An Imp's Request", 52, 50, nil, nil, warlock)
  q(8420, "Hot and Itchy", 52, 50, nil, nil, warlock)
  -- Either An Imp's Request or Impsy's own Hot and Itchy opens The Wrong Stuff.
  q(8421, "The Wrong Stuff", 52, 50, nil, nil, warlock)
  q(8422, "Trolls of a Feather", 52, 50, 8421, nil, warlock)
  side({ id = "warlock-trolls-of-a-feather", title = "Warlock: Trolls of a Feather", zone = m.felwood,
    levels = { 52, 54 }, class = warlock, links = { "dungeon-sunken-temple" },
    sources = { qdb, "https://www.wowhead.com/forever/quest=8422" },
    steps = {
      accept(8419, demisette,
        "From level 50, Demisette Cloyce below the Slaughtered Lamb has An Imp's Request. If you are already in Felwood, use Next and take Hot and Itchy from Impsy: same task, same follow-up."),
      goal(8419, nil,
        "Get a piece of Felcloth: Legashi satyrs in north-east Azshara and the Felguard Sentries by the Dark Portal drop it, or buy one.", "Felcloth"),
      finish(8419, impsy, "Impsy floats beside Niby the Almighty, west of the road through Felwood."),
      B.ifReady(optional(finish(8420, impsy, "Give Impsy the Felcloth for Hot and Itchy."))),
      accept(8421, impsy),
      B.objectivePart(8421, 2, at(nil, 42.4, 47.0, m.felwood),
        "Kill Tainted Oozes along the Bloodvenom river just south of Impsy for the essence.", "4 Bloodvenom Essence"),
      B.objectivePart(8421, 1, at(nil, 49.8, 23.2, m.felwood),
        "Ride north to the Irontree Woods and kill Irontree Stompers for Rotting Wood.", "10 Rotting Wood"),
      finish(8421, impsy),
      accept(8422, impsy, "Trolls of a Feather needs a Sunken Temple group."),
      goal(8422, at("Temple of Atal'Hakkar", 69.7, 53.5, m.swamp),
        "Inside the Sunken Temple, kill the six troll minibosses on the upper ring for two Amber, two Blue and two Green feathers.",
        "2 Amber Voodoo Feather", "2 Blue Voodoo Feather", "2 Green Voodoo Feather"),
      finish(8422, impsy, "Bring the feathers back to Impsy in Felwood."),
    } })

  q(7601, "What Niby Commands", 50, 50, nil, nil, warlock)
  q(7602, "Flawless Fel Essence", 55, 50, 7601, nil, warlock)
  q(7603, "Kroshius' Infernal Core", 55, 50, 7602, nil, warlock)
  side({ id = "warlock-kroshius", title = "Warlock: Kroshius' Infernal Core", zone = m.felwood,
    levels = { 54, 56 }, class = warlock,
    sources = { qdb, "https://www.wowhead.com/forever/quest=7603" },
    steps = {
      accept(7601, niby, "Niby the Almighty and his imp Impsy stand west of the road through central Felwood."),
      finish(7601, impsy),
      accept(7602, impsy),
      B.objectivePart(7602, 2, at(nil, 37.6, 53.6, m.felwood),
        "Three demons each hold a Flawless Fel Essence. Start here: kill Jaedenar Legionnaires in Jaedenar.",
        "Flawless Fel Essence (Jaedenar)"),
      B.objectivePart(7602, 1, at(nil, 61.4, 25.1, 1447),
        "Travel to north-east Azshara and kill the Legashi satyrs.",
        "Flawless Fel Essence (Azshara)"),
      B.objectivePart(7602, 3, at(nil, 59.4, 51.1, 1419),
        "Travel to the Blasted Lands and kill the Felguard Sentries by the Dark Portal.",
        "Flawless Fel Essence (Dark Portal)"),
      finish(7602, impsy),
      accept(7603, impsy, "Kroshius is a level 55 elite infernal. Bring help if you need it."),
      withItem(18626, goal(7603, at("Kroshius' Remains", 45.7, 34.76, m.felwood),
        "Go to Shatter Scar Vale and use the Fel Fire beside Kroshius' remains. Kill Kroshius when he wakes and take his core.",
        "Kroshius' Infernal Core")),
      finish(7603, niby, "Bring the core back to Niby the Almighty."),
    } })
end

-- Druid: Torwa Pathfinder's poison in Un'Goro, ending at the bottom of the Sunken Temple.
do
  local m, at, q = B.maps, B.at, B.q
  local accept, finish, goal, withItem = B.accept, B.finish, B.objectiveAt, B.withItem
  local druid = "DRUID"
  local torwa = at("Torwa Pathfinder", 71.64, 75.96, m.ungoro)
  q(9063, "Torwa Pathfinder", 52, 50, nil, nil, druid)
  q(9052, "Bloodpetal Poison", 52, 50, 9063, nil, druid)
  q(9051, "Toxic Test", 52, 50, 9052, nil, druid)
  q(9053, "A Better Ingredient", 52, 50, 9051, nil, druid)
  side({ id = "druid-better-ingredient", title = "Druid: A Better Ingredient", zone = m.ungoro,
    levels = { 52, 54 }, class = druid, links = { "dungeon-sunken-temple" },
    sources = { "quest database Forever 0f7d8ad", "https://www.wowhead.com/forever/quest=9053" },
    steps = {
      accept(9063, at("Mathrengyl Bearwalker", 35.37, 8.4, m.darnassus),
        "From level 50, Mathrengyl upstairs in the Cenarion Enclave sends you to Torwa. Sheldras Moontree in Stormwind and Loganaar in Moonglade give it too."),
      finish(9063, torwa, "Torwa Pathfinder camps just inside Un'Goro Crater's south-east entrance from Tanaris."),
      accept(9052, torwa),
      B.objectivePart(9052, 1, at(nil, 51.4, 75.5, m.ungoro),
        "Kill Gorishi wasps and workers at the hive in southern Un'Goro for their stings. Pick Bloodcaps from any red Bloodpetal sprout you pass.", "8 Gorishi Sting"),
      B.with({ points = { { 47.3, 69.4 }, { 53.3, 70.4 }, { 56.9, 67.2 }, { 66.9, 67.9 }, { 68.7, 74.9 }, { 63.3, 75.2 } } },
        B.objectivePart(9052, 2, at(nil, 53.3, 70.4, m.ungoro),
        "Pick the rest of the Bloodcaps from the red Bloodpetal sprouts between the hive and Torwa.", "8 Bloodcap")),
      finish(9052, torwa),
      accept(9051, torwa),
      withItem(22432, goal(9051, at("Devilsaur", 41.0, 27.5, m.ungoro),
        "Find a Devilsaur and use the Devilsaur Barb on it. Devilsaurs are elite: get clear once you have stabbed it.",
        "Stab a Devilsaur")),
      finish(9051, torwa),
      accept(9053, torwa, "A Better Ingredient needs a Sunken Temple group."),
      goal(9053, at("Temple of Atal'Hakkar", 69.7, 53.5, m.swamp),
        "Kill Atal'alarion, the guardian at the bottom of the Sunken Temple, for the Putrid Vine.", "Putrid Vine"),
      finish(9053, torwa, "Bring the vine back to Torwa in Un'Goro Crater."),
    } })
end

linkRun("dungeon-sunken-temple", { "warrior-voodoo-feathers", "paladin-mightstone", "hunter-green-drake",
  "priest-blood-of-morphaz", "rogue-azure-key", "mage-destroy-morphaz", "warlock-trolls-of-a-feather",
  "druid-better-ingredient" })
linkRun("dungeon-uldaman", { "mage-celestial-power" })

-- Class objectives the route passes anyway (both factions), from the class quest audit
-- (tools/audits/2026-11-11-class-quest-audit.md: reference guide A and reference guide B pairings checked against
-- quest database and our route). Every step is `logOnly`: only that class, only while the quest is in
-- the log. Sources per pairing: tools/audits/2026-11-11-class-pairings.md.
do
  local m, at, part, stop, withItem = B.maps, B.at, B.logOnlyPart, B.logOnlyGoto, B.withItem
  local function handIn(id, npc, text)
    local step = B.finish(id, npc, text)
    step.logOnly = true
    return step
  end

  -- Alliance, Eastern Kingdoms
  inline("coldridge", "complete", 3361, {
    part(94373, 1, at(nil, 27.5, 80.9, m.dunMorogh),
      "Shamans with Call of Earth: the Frostmane Troll Whelps and Novices in this cave also drop Iceclaw Bear Pendants. Collect two on your way in to Grik'nir.",
      "2 Iceclaw Bear Pendants"),
  })
  inline("loch-modan", "turnin", 267, {
    handIn(94465, at("Braldir Ashmantle", 32.17, 65.97, m.lochModan),
      "Shamans with Call of Fire: Braldir waits up the stone-marked trail north-east of this tower. Give him the torch and take Call of Fire before you go north."),
  })
  inline("loch-modan", "complete", 307, {
    part(94466, 1, at(nil, 35.8, 23.8, m.lochModan),
      "Shamans with Call of Fire: the Tunnel Rat Geomancers in this mine drop Fire Tar. Kill them until you have one.",
      "Fire Tar"),
  })
  inline("loch-modan", "complete", 237, {
    part(94466, 2, at(nil, 34.7, 85.3, m.lochModan),
      "Shamans with Call of Fire: the Stonesplinter Seers you hunt here also drop the Reagent Pouch. Keep at them until one drops.",
      "Reagent Pouch"),
  })
  inline("westfall", "accept", 65, {
    part(1688, 1, at(nil, 71.0, 80.8, m.elwynn),
      "Warlocks with Surena Caledon: the walk east to Redridge passes Brackwell Pumpkin Patch, just south of the road before the Eastvale bridge. Defeat Surena among the Defias there and loot her choker.",
      "Surena's Choker"),
  })
  inline("redridge-late", "complete", 169, {
    withItem(265747, part(94499, 1, at(nil, 73.7, 61.6, m.redridge),
      "Shamans with Call of Water: Stonewatch Falls is a short way east of the keep. Use the Unfilled Red Waterskin in the water by the Nightcrawler Murlocs.",
      "Full Red Waterskin")),
  })
  local function altherBox()
    return part(2282, 1, at("Lucius's Lockbox", 46.95, 44.69, m.redridge),
      "Rogues with Alther's Mill: Lucius's Lockbox and the practice lockboxes are at this mill. Pick the practice boxes until your Lockpicking reaches 25, then open Lucius's Lockbox for the token.",
      "Token of Thievery")
  end
  inline("lakeshire", "accept", 127, {
    handIn(2281, at("Lucius", 22.97, 52.04, m.redridge),
      "Rogues with Redridge Rendezvous: Lucius waits on the dock just west of the bridge. Hand in Renzik's orders and take Alther's Mill."),
  })
  inline("lakeshire", "complete", 98386, { altherBox() })
  inline("redridge-late", "complete", 150, { altherBox() })
  inline("duskwood", "accept", 268, {
    handIn(2360, at("Agent Kearnen", 68.49, 70.08, m.westfall),
      "Rogues: follow the road south-west out of Raven Hill into Westfall. Agent Kearnen waits in Stealth by a tree south of the road. Take Klaven's Tower too."),
    part(2359, nil, at(nil, 70.41, 73.93, m.westfall),
      "Rogues: Pick Pocket the Malformed Defias Drone outside the tower for the key, then pick the lock on the Duskwood Chest upstairs for Klaven's journal.",
      "Klaven Mortwake's Journal"),
  })

  -- Alliance, Kalimdor (and the Westfall coast for Druids)
  inline("darkshore", "turnin", 2078, {
    stop(272, at("Strange Lockbox", 48.87, 11.32, m.darkshore),
      "Druids with Trial of the Sea Lion: swim west along the shore to the Strange Lockbox between the rock pillars north of the rock spire for the Half Pendant of Aquatic Agility, then go on to the spire."),
  })
  inline("westfall", "turnin", 104, {
    stop(272, at("Strange Lockbox", 17.94, 33.18, m.westfall),
      "Druids with Trial of the Sea Lion: follow the coast north past Gold Coast Quarry and dive to the Strange Lockbox for the Half Pendant of Aquatic Endurance."),
  })
  inline("darkshore", "complete", 947, {
    withItem(15844, part(6122, 1, at(nil, 54.92, 33.31, m.darkshore),
      "Druids with The Principal Source: use the Empty Cliffspring Falls Sampler at the mouth of this same cave to draw the water sample for Alanndarian.",
      "Filled Cliffspring Falls Sampler")),
  })
  inline("darkshore", "accept", 4740, {
    part(6123, 2, at(nil, 44.4, 51.5, m.darkshore),
      "Druids with Gathering the Cure: on the way south, stop at the moonkin caves east of the road (44.4, 51.5 and 44.5, 46.9) and pick 12 Lunar Fungus from the fungal blooms.",
      "12 Lunar Fungus"),
  })
  local function lunaclaw(text)
    return withItem(15208, part(6001, nil, at("Moonkin Stone", 43.5, 45.97, m.darkshore), text,
      "Speak with Lunaclaw's spirit"))
  end
  inline("teldrassil", "accept", 6343, { lunaclaw(
    "Druids with Body and Heart: the Moonkin Stone is in the moonkin cave a short run east of Auberdine. Use the Cenarion Moondust there, defeat Lunaclaw and speak to his spirit before you fly back.") })
  inline("darkshore", "complete", 4811, { lunaclaw(
    "Druids with Body and Heart: the Moonkin Stone is in the moonkin cave just west of the red crystal. Use the Cenarion Moondust there, defeat Lunaclaw and speak to his spirit.") })
  inline("teldrassil", "accept", 940, {
    part(2242, 1, at("Sethir the Ancient", 37.1, 22.8, m.teldrassil),
      "Rogues with Destiny Calls: Sethir the Ancient is just north of the Oracle Glade, a short detour on the way to Wellspring Lake. Approach in Stealth and pickpocket Sethir's Journal.",
      "Sethir's Journal"),
  })
  inline("ashenvale-early", "accept", 1010, {
    part(1738, 1, at("Heartswood", 31.53, 31.52, 1440),
      "Warlocks with Heartswood: the Heartswood lies at the roots of the tree in the ruins north-east of the post, among the Dark Strand Excavators. Loot it as you reach the ruins.",
      "Heartswood"),
  })

  -- Horde
  B.hordeInline("northern-durotar", "complete", 835, {
    part(1525, 2, at(nil, 52.4, 25.5, m.durotar),
      "Shamans with Call of Fire: the Burning Blade Cultists in Dustwind Cave, just south-west of these harpies, drop the Reagent Pouch. Kill them until one drops.",
      "Reagent Pouch"),
  })
  B.hordeInline("crossroads", "complete", 871, {
    part(1525, 1, at(nil, 54.9, 26.1, m.barrens),
      "Shamans with Call of Fire: the Razormane Water Seekers and Thornweavers here also drop Fire Tar. Keep killing them until one drops.",
      "Fire Tar"),
  })
  B.hordeInline("northern-durotar", "complete", 97282, {
    part(1498, 1, at(nil, 39.6, 27.8, m.durotar),
      "Warriors with Path of Defense: the Lightning Hides here and the Thunder Lizards just south of them also drop Singed Scales. Stay until you have all 5.",
      "5 Singed Scales"),
  })
  B.hordeInline("camp-taurajo", "complete", 97250, {
    part(1824, 1, at(nil, 45.1, 70.8, m.barrens),
      "Warriors: kill Silithid Creepers, Grubs and Swarmers at the Egg Hunt mounds for antennae. They decay after 15 minutes: hand them to Ruga Ragetotem in Camp Taurajo right away.",
      "5 Twitching Antennae"),
  })
  B.hordeInline("barrens-south", "accept", 1069, {
    withItem(7970, part(2381, 1, at("The Jewel of the Southsea", 64.95, 45.44, m.barrens),
      "Rogues: board the Tide Razor off the pirate camps. Below deck, pick the Buccaneer's Strongboxes for Lockpicking, open The Jewel of the Southsea, use the E.C.A.C. on Polly and kill her.",
      "Southsea Treasure")),
  })
  B.hordeInline("hillsbrad", "accept", 501, {
    withItem(7768, part(1536, 1, at(nil, 62.17, 20.82, m.hillsbrad),
      "Shamans with Call of Water: use the Empty Red Waterskin at the town well, a few steps from Lydon.",
      "Filled Red Waterskin")),
  })
  B.hordeInline("ashenvale-splintertree", "accept", 23, {
    withItem(7767, part(1534, 1, at(nil, 33.5, 67.5, m.ashenvale),
      "Shamans with Call of Water: from Ursangous, ride west to the Ruins of Stardust south of Astranaar and use the Empty Blue Waterskin in the pool among the ruins. Watch for Alliance guards.",
      "Filled Blue Waterskin")),
  })
  B.hordeInline("sepulcher", "turnin", 264, {
    stop(30, at("Strange Lockbox", 29.6, 29.2, m.silverpine),
      "Druids with Trial of the Sea Lion: go north-west from the graveyard to the coast and swim to the bubbling fissure. The Strange Lockbox beside it holds the Half Pendant of Aquatic Endurance."),
  })
end

-- Class objectives the Alliance 30-60 route passes anyway (the Horde block in QuestHordeClass3060.lua
-- does the same): copies of the class guides' objective steps, shown only to that class and only
-- while the quest is in the log (`logOnly`), after the closest step on the same map in that chapter,
-- or before it when that saves 50 yd or more. List: tools/audits/2026-11-14-alliance-1-60-audit.md.
do
  local sections = {}
  for _, s in ipairs(route.sections) do sections[s.id] = s end
  local plural = { WARRIOR = "Warriors", HUNTER = "Hunters", ROGUE = "Rogues", PRIEST = "Priests",
    SHAMAN = "Shamans", MAGE = "Mages", WARLOCK = "Warlocks", DRUID = "Druids", PALADIN = "Paladins" }
  local function classStep(quest, index)
    for _, s in ipairs(route.sections) do
      if s.side and s.class then
        for _, step in ipairs(s.steps) do
          if step.type == "complete" and step.quest == quest and step.objectiveIndex == index and step.map then
            return step
          end
        end
      end
    end
    error("Alliance class objectives: no class step for " .. quest .. " objective " .. tostring(index))
  end
  local function passing(routeId, quest, index)
    local found = classStep(quest, index)
    local section = assert(sections[routeId], "Alliance class objectives: no section " .. routeId)
    local best, bestD
    for i, step in ipairs(section.steps) do
      if step.map == found.map and step.x and not step.logOnly then
        local d = (step.x - found.x) ^ 2 + (step.y - found.y) ^ 2
        if not bestD or d < bestD then best, bestD = i, d end
      end
    end
    assert(best, "Alliance class objectives: " .. routeId .. " never visits that map")
    local size = route.extents[found.map] or { 100, 100 }
    local function yards(a, b)
      if not (a and b and a.map == found.map and b.map == found.map and a.x and b.x) then return nil end
      return math.sqrt(((a.x - b.x) * size[1] / 100) ^ 2 + ((a.y - b.y) * size[2] / 100) ^ 2)
    end
    local function detour(prev, nxt)
      local inA, outB, direct = yards(prev, found), yards(found, nxt), yards(prev, nxt)
      return (inA or 0) + (outB or 0) - ((inA and outB and direct) or 0)
    end
    -- The route's own neighbours: another class's objective placed here earlier doesn't count.
    local function neighbour(i, d)
      i = i + d
      while section.steps[i] and section.steps[i].logOnly do i = i + d end
      return section.steps[i], i
    end
    local here = section.steps[best]
    local prev, prevAt = neighbour(best, -1)
    if detour(prev, here) + 50 < detour(here, (neighbour(best, 1))) then best = prevAt end
    local copy = {}
    for k, v in pairs(found) do copy[k] = v end
    copy.logOnly, copy.phase, copy.guide, copy.sticky = true, nil, nil, nil
    local class = type(found.class) == "string" and found.class or nil
    copy.text = (class and (plural[class] .. " with " .. found.name .. ": ") or "") .. found.text
    table.insert(section.steps, best + 1, copy)
  end
  passing("stv-36", 1712, 2)           -- Warrior: Bloodscalp tusks for Cyclonian
  passing("desolace-40", 1954, nil)   -- Mage: the Infernal Orb at Mannoroc Coven
  passing("desolace-40", 1799, nil)   -- Warlock: Fragments of the Orb of Orahil
  passing("desolace-40", 4962, nil)   -- Warlock: the Felhas Ruby at Mannoroc Coven
  passing("blasted-51", 8423, nil)     -- Warrior: Helboars
  passing("blasted-51", 8424, nil)     -- Warrior: the Shadowsworn
  passing("azshara-53", 8153, nil)     -- Hunter: courser antlers
  passing("azshara-53", 8255, nil)     -- Priest: courser glands
  passing("azshara-53", 8251, nil)     -- Mage: blood elf dust
  passing("azshara-53", 8252, nil)     -- Mage: siren coral
  passing("azshara-53", 8234, nil)     -- Rogue: the Sealed Azure Bag
  passing("azshara-53", 8235, nil)     -- Rogue: encoded fragments
  passing("plaguelands-57", 8256, nil) -- Priest: Ichor of Undeath (after Azshara's glands)
end

-- What finishing a special chain or a class guide gives you, shown under its title in Quests >
-- Guides and on its page. In our own words, from each guide's final steps, the audit notes and the
-- game reference: tools/audits/2026-11-13-guide-rewards.md (UNKNOWN there = no line). A guide's
-- own `reward` wins. ASCII, at most 60 characters, no closing period (the harness checks).
do
  local REWARDS = {
    ["seeking-caitlin"] = "Leads to Caitlin's Excavation Site dungeon quest",
    ["onyxia-attunement"] = "The Drakefire Amulet: opens Onyxia's Lair",
    ["ubrs-seal"] = "The Seal of Ascension: opens Upper Blackrock Spire",
    ["molten-core-attunement"] = "Opens Molten Core; Lothos can teleport you straight in",
    ["scholomance-key"] = "The Skeleton Key: opens Scholomance",
    ["shadowforge-key"] = "The Shadowforge Key: opens doors deep in Blackrock Depths",
    ["attunement-onyxia-horde"] = "The Drakefire Amulet: opens Onyxia's Lair",
    ["ubrs-seal-horde"] = "The Seal of Ascension: opens Upper Blackrock Spire",
    ["molten-core-attunement-horde"] = "Opens Molten Core; Lothos can teleport you straight in",
    ["shadowforge-key-horde"] = "The Shadowforge Key: opens doors deep in Blackrock Depths",
    ["scholomance-key-horde"] = "The Skeleton Key: opens Scholomance",
    ["warrior-defense-human"] = "Teaches Defensive Stance, Taunt and Sunder Armor",
    ["warrior-haggards-weapon"] = "A weapon of your choice from Marshal Haggard",
    ["warrior-defense-ironforge"] = "Teaches Defensive Stance, Taunt and Sunder Armor",
    ["warrior-grey-iron-weapons"] = "A weapon of your choice from Tormus Deepforge",
    ["warrior-defense-nightelf"] = "Teaches Defensive Stance, Taunt and Sunder Armor",
    ["warrior-weapons-of-elunite"] = "An Elunite weapon of your choice",
    ["warrior-furens-favor"] = "Furen's Favor, a shield; opens Fire Hardened Mail",
    ["warrior-fire-hardened-mail"] = "Fire Hardened Hauberk (mail chest); opens more armor",
    ["warrior-fire-hardened-coif"] = "The Fire Hardened Coif, a mail helm",
    ["warrior-fire-hardened-gauntlets"] = "The Fire Hardened Gauntlets, mail gloves",
    ["warrior-fire-hardened-leggings"] = "The Fire Hardened Leggings, mail leg armor",
    ["warrior-berserker-stance"] = "Teaches Berserker Stance and Intercept",
    ["paladin-redemption-human"] = "Teaches Redemption: bring a dead player back to life",
    ["paladin-redemption-dwarf"] = "Teaches Redemption: bring a dead player back to life",
    ["paladin-sense-undead"] = "Teaches Sense Undead, plus the Bastion of Stormwind shield",
    ["paladin-verigans-fist"] = "Verigan's Fist, a two-handed mace",
    ["paladin-divine-storm-cloak"] = "The Cloak of the Divine Storm",
    ["hunter-taming-dwarf"] = "Teaches Tame Beast and the basic pet commands",
    ["hunter-taming-human"] = "Teaches Tame Beast and the basic pet commands",
    ["rogue-blade-human"] = "The Blade of Cunning, a dagger",
    ["rogue-blade-dun-morogh"] = "The Blade of Cunning, a dagger",
    ["rogue-blade-night-elf"] = "The Blade of Cunning, a dagger",
    ["rogue-poisons"] = "Teaches Poisons and Thistle Tea; cures Touch of Zanzil",
    ["rogue-horn-of-xelthos"] = "The Pyrewood Signet Ring; opens The Eye of Bhossca",
    ["rogue-eye-of-bhossca"] = "The Ruby-Adorned Blade, a one-hand sword",
    ["priest-garments-elwynn"] = "Friar's Robes of the Light, a cloth robe",
    ["priest-garments-dun-morogh"] = "Friar's Robes of the Light, a cloth robe",
    ["priest-divine-grace"] = "Teaches Divine Grace: instant heal for an ally under 50%",
    ["priest-feedback"] = "Teaches Feedback: spells cast at you burn the caster's mana",
    ["priest-desperate-prayer"] = "Teaches Desperate Prayer: an instant self-heal",
    ["priest-chastise"] = "Teaches Chastise: Holy damage, roots a humanoid briefly",
    ["priest-confounding-flash"] = "Teaches Confounding Flash: briefly confuses enemies",
    ["priest-contingency-plan"] = "Teaches Contingency Plan: shields an ally who drops low",
    ["priest-elunes-grace"] = "Teaches Elune's Grace: fewer melee and ranged hits on you",
    ["mage-mirror-lake"] = "A weapon or off-hand of your choice",
    ["mage-gizmonitor"] = "A weapon or off-hand of your choice",
    ["mage-manaweave-robe"] = "The Manaweave Robe, a cloth robe",
    ["mage-research-access"] = "Teaches Study: research at a library for scrolls",
    ["mage-astral-knot"] = "Astral Knot Robe or Blouse (cloth), your choice",
    ["mage-wand"] = "A wand of your choice from Tabetha",
    ["warlock-voidwalker"] = "Teaches Summon Voidwalker",
    ["warlock-sayaad"] = "Teaches Summon Succubus and Summon Incubus",
    ["warlock-felhunter"] = "Teaches Summon Felhunter",
    ["warlock-orb-of-soranruk"] = "The Orb or the Staff of Soran'ruk, your choice",
    ["warlock-dread-mage-hat"] = "The Dread Mage Hat, a cloth hat",
    ["druid-bear-form"] = "Teaches Bear Form",
    ["druid-aquatic-form"] = "Teaches Aquatic Form: swim faster, breathe underwater",
    ["shaman-earth-totem"] = "Your Earth Totem item",
    ["shaman-fire-totem"] = "Your Fire Totem item",
    ["shaman-water-totem"] = "Your Water Totem item",
    ["druid-cure-poison"] = "Teaches Cure Poison",
    ["druid-cat-night-elf"] = "Teaches Cat Form",
    ["druid-cat-skyborne"] = "Teaches Cat Form",
    ["shaman-air-totem"] = "Your Air Totem item",
    ["shaman-tempests-weapons"] = "Rage of the Storm, Lightning's Grasp or Tidebringer's Claw",
    ["warrior-whirlwind-weapon"] = "A two-handed Whirlwind Axe, Sword or Warhammer",
    ["warlock-orb-of-orahil"] = "The Orb of Dar'Orahil, an off-hand orb",
    ["warrior-defense-barrens"] = "Teaches Defensive Stance",
    ["warrior-forged-steel"] = "A weapon of your choice from Thun'grim",
    ["warrior-agamand-heirlooms"] = "An Heirloom weapon of your choice",
    ["warrior-field-of-giants"] = "Opens Thun'grim's Brutal Armor quests",
    ["warrior-brutal-hauberk"] = "Brutal Hauberk (mail chest); opens more Brutal armor",
    ["warrior-brutal-gauntlets"] = "The Brutal Gauntlets, mail gloves",
    ["warrior-brutal-helm"] = "The Brutal Helm, a mail helm",
    ["warrior-brutal-legguards"] = "The Brutal Legguards, mail leg armor",
    ["paladin-redemption-undead"] = "Teaches Redemption: bring a dead player back to life",
    ["paladin-lumina-windsinger"] = "Opens the Wolfsbane weapon quests",
    ["paladin-wolfsbane"] = "The Moonsilver Blade (two-hand sword), then Wolfsbane",
    ["rogue-poisons-horde"] = "Teaches Poisons and Thistle Tea; cures Touch of Zanzil",
    ["rogue-horn-of-xelthos-horde"] = "The Pyrewood Signet Ring; opens The Eye of Bhossca",
    ["rogue-eye-of-bhossca-horde"] = "The Ruby-Adorned Blade, a one-hand sword",
    ["mage-ju-ju-heaps"] = "An orb or a staff of your choice",
    ["mage-study-horde"] = "Teaches Study: research at a library for scrolls",
    ["mage-spellfire-robes"] = "The Lesser Spellfire Robes, a cloth robe",
    ["mage-nether-lace"] = "Nether-lace Robe or Tunic (cloth), your choice",
    ["mage-wand-horde"] = "A wand of your choice from Tabetha",
    ["warlock-sayaad-horde"] = "Teaches Summon Succubus and Summon Incubus",
    ["warlock-orb-horde"] = "The Orb or the Staff of Soran'ruk, your choice",
    ["warlock-felhunter-horde"] = "Teaches Summon Felhunter",
    ["druid-bear-form-tauren"] = "Teaches Bear Form",
    ["druid-cure-poison-horde"] = "Teaches Cure Poison",
    ["druid-aquatic-form-horde"] = "Teaches Aquatic Form: swim faster, breathe underwater",
    ["druid-cat-form-tauren"] = "Teaches Cat Form",
    ["druid-cat-form-skyborne-horde"] = "Teaches Cat Form",
    ["shaman-fire-totem-horde"] = "Your Fire Totem item",
    ["shaman-water-totem-horde"] = "Your Water Totem item",
    ["shaman-air-totem-horde"] = "Your Air Totem item",
    ["warrior-whirlwind-weapon-horde"] = "A two-handed Whirlwind Axe, Sword or Warhammer",
    ["warlock-felsteed-horde"] = "Teaches Summon Felsteed",
    ["warlock-orb-of-orahil-horde"] = "The Orb of Dar'Orahil, an off-hand orb",
    ["shaman-tempests-weapons-horde"] = "Rage of the Storm, Lightning's Grasp or Tidebringer's Claw",
  }
  for _, faction in ipairs({ "ALLIANCE", "HORDE" }) do
    for _, section in ipairs(LevelingCodexQuests[faction].sections) do
      section.reward = section.reward or REWARDS[section.id]
    end
  end
end

-- Ways into caves, mines and crypts the reference guides lead through (2026-12-05 navigation
-- audit, tools/audits/2026-12-05-navigation-forever-audit.md). Each entry puts a `path` on every
-- step of both routes that matches its map, quest, kinds and objective, unless the step has one.
-- Only steps inside (objectives, and hand-ins to an NPC or object inside) get one: never a hub
-- turn-in you reach from outside.
do
  local WAYS = {
    -- Arathi Highlands: the Iridescent Shards at the back of Drywhisker Gorge.
    { map = 1417, quest = 642, kinds = { turnin = true }, path = { { 80.9, 39.96 }, { 82.66, 36.16 } } },
    { map = 1417, quest = 651, kinds = { accept = true }, path = { { 80.9, 39.96 }, { 82.66, 36.16 } } },
    -- Arathi Highlands: Kor'gresh Coldrage's cave.
    { map = 1417, quest = 693, kinds = { complete = true }, path = { { 53.75, 77.37 } } },
    -- Duskwood: Zzarc' Vul's mound.
    { map = 1431, quest = 181, kinds = { complete = true }, path = { { 34.08, 77.02 } } },
    -- Dun Morogh: the Grizzled Den.
    { map = 1426, quest = 98319, kinds = { complete = true }, path = { { 42.2, 54.13 } } },
    -- Darkshore: the path up to the Den Mother's cave.
    { map = 1439, quest = 2139, kinds = { complete = true }, path = { { 52.4, 35.94 } } },
    -- Northshire: the Echo Ridge Mine.
    { map = 1429, quest = 91752, kinds = { complete = true }, path = { { 47.68, 31.81 } } },
    -- Elwynn Forest: Fargodeep Mine.
    { map = 1429, quest = 62, kinds = { complete = true }, path = { { 38.97, 82.33 } } },
    -- Teldrassil: Fel Rock.
    { map = 1438, quest = 932, kinds = { complete = true }, path = { { 54.65, 52.45 } } },
    -- Feralas: the Writhing Deep (the pod and its captive).
    { map = 1444, quest = 4135, kinds = { turnin = true }, path = { { 73.17, 63.88 }, { 72.69, 64.56 } } },
    { map = 1444, quest = 4265, kinds = { accept = true, complete = true }, path = { { 73.17, 63.88 }, { 72.69, 64.56 } } },
    -- Feralas: Lord Shalzaru's cave on the isle.
    { map = 1444, quest = 2870, kinds = { complete = true }, path = { { 26.09, 67.26 } } },
    -- Un'Goro Crater: Scrimshank's gear in the silithid tunnels.
    { map = 1446, quest = 10, kinds = { complete = true }, path = { { 55.78, 68.91 }, { 57.61, 70.67 } } },
    -- Un'Goro Crater: the Gorishi hive's hatchery.
    { map = 1449, quest = 3883, kinds = { complete = true }, path = { { 49.95, 81.7 } } },
    -- Un'Goro Crater: U'cha upstairs in Fungal Rock.
    { map = 1449, quest = 4301, kinds = { complete = true }, path = { { 63.88, 16.44 }, { 69.07, 17.62 } } },
    -- Felwood: Shadow Hold above Jaedenar.
    { map = 1448, quest = 5165, kinds = { complete = true }, path = { { 38.4, 59.74 }, { 35.41, 58.69 } } },
    -- Stranglethorn Vale: the Kurzen Stockpile's lower level.
    { map = 1434, quest = 97047, kinds = { complete = true }, path = { { 45.82, 8.18 } } },
    -- Durotar: Skull Rock, the Burning Blade Coven, Dustwind Cave.
    { map = 1411, quest = 1501, kinds = { complete = true }, path = { { 54.98, 9.67 } } },
    { map = 1411, quest = 6394, kinds = { complete = true }, path = { { 45.34, 56.36 } } },
    { map = 1411, quest = 1525, objective = 2, kinds = { complete = true }, path = { { 52.82, 28.82 }, { 53.07, 27.09 } } },
    -- Dustwallow Marsh: the Den of Flame (Mok'Morokk's strongbox).
    { map = 1445, quest = 1166, objective = 3, kinds = { complete = true }, path = { { 38.41, 66.04 } } },
    -- Thousand Needles: Splithoof Hold.
    { map = 1441, quest = 1197, kinds = { complete = true }, path = { { 44.05, 37.34 }, { 42.06, 34.68 } } },
    { map = 1441, quest = 1803, objective = 2, kinds = { complete = true }, path = { { 44.09, 37.29 } } },
    -- Desolace: Mulara's cave south of Gelkis Village.
    { map = 1443, quest = 93044, kinds = { complete = true }, path = { { 38.05, 85.17 }, { 38.58, 91.3 }, { 37.98, 95.26 } } },
    -- Hillsbrad Foothills: Azel (top floor) and Veraz (downstairs) in the Darrow Hill cave.
    { map = 1424, quest = 553, objective = 1, kinds = { complete = true }, path = { { 46.21, 31.86 }, { 44.11, 28.54 } } },
    { map = 1424, quest = 553, objective = 2, kinds = { complete = true }, path = { { 46.21, 31.86 }, { 45.0, 28.07 } } },
    -- Swamp of Sorrows: Stagalbog Cave, up to the Swamp Talker.
    { map = 1435, quest = 2623, kinds = { complete = true }, path = { { 66.37, 76.54 }, { 64.07, 87.93 } } },
    -- Tirisfal Glades: the Shadowvale crypt.
    { map = 1420, quest = 99153, kinds = { complete = true }, path = { { 12.9, 65.73 } } },
    { map = 1420, quest = 91316, kinds = { complete = true }, path = { { 12.9, 65.73 } } },
    -- Thunder Bluff: the Pools of Vision under Spirit Rise.
    { map = 1456, npc = "Apothecary Zamah", path = { { 29.84, 29.88 } } },
    { map = 1456, npc = "Clarice Foster", path = { { 29.84, 29.88 } } },
  }
  local function fits(way, step)
    if step.path or step.map ~= way.map or not step.x then return false end
    if way.npc then return step.npc == way.npc end
    return step.quest == way.quest and way.kinds[step.type]
      and (not way.objective or step.objectiveIndex == way.objective)
  end
  for _, faction in ipairs({ "ALLIANCE", "HORDE" }) do
    for _, section in ipairs(LevelingCodexQuests[faction].sections) do
      for _, step in ipairs(section.steps or {}) do
        for _, way in ipairs(WAYS) do
          if fits(way, step) then step.path = way.path break end
        end
      end
    end
  end
end

-- Hunt hints (2026-12-05, after Michael searched Sunnyglade for Ghostmaw in vain): leveling targets
-- that walk a patrol or spawn in one of several spots. The arrow loops through `points` (starting at
-- the one nearest you, Quests.lua's Q.waypoint) and the step text gets a short hint. Spots compared
-- with Zygor's Forever 1-60 guides (its patrol paths and spawn markers; our own wording) and
-- tools/audits/2026-12-05-hunt-hints.md. Both routes: matched by quest and objective index.
-- { quest, objective index (nil = every step of the quest, false = only a step for the whole quest), points, hint, replacement text or nil }
do
  local HUNTS = {
    { 94481, nil, { { 55.9, 38.7 }, { 58.9, 40.1 }, { 59.8, 36.7 } }, "Trainees also spar on the east side of the training grounds." },
    { 94532, nil, { { 16.6, 70.8 }, { 17.8, 71.1 }, { 30.3, 69.2 }, { 30.0, 66.0 } }, "The Trappers and Brutes also hold the eastern camps, near 30, 68." },
    { 932, nil, { { 51.8, 50.4 }, { 51.2, 50.8 }, { 51.4, 49.4 }, { 52.6, 49.4 }, { 51.6, 51.6 } },
      "He can stand in any of the cave's chambers: check each one." },
    { 2518, nil, { { 44.2, 25.5 }, { 46.2, 24.4 }, { 48.0, 25.2 }, { 41.0, 25.6 }, { 39.2, 25.4 } },
      "She wanders the north shore of the lake, from 39, 25 east to 48, 25." },
    { 98025, nil, nil, "Jai'vhanel flies over the slope, so look up." },
    { 142, nil, { { 44.3, 28.0 }, { 41.2, 33.1 }, { 37.7, 37.4 }, { 36.9, 42.3 }, { 33.0, 42.9 }, { 37.8, 45.6 },
      { 41.7, 50.3 }, { 43.1, 54.3 }, { 43.5, 59.1 }, { 44.7, 64.1 }, { 45.5, 68.9 } },
      "He walks the road between Jangolode Mine and Moonbrook, past the Gold Coast Quarry." },
    { 104, nil, { { 26.0, 66.4 }, { 28.0, 72.8 }, { 29.4, 77.0 }, { 30.4, 82.6 }, { 34.0, 84.6 }, { 30.4, 82.6 },
      { 29.4, 77.0 }, { 28.0, 72.8 } }, "He walks the whole beach, from 26, 66 down to 34, 85." },
    { 1009, nil, { { 7.2, 13.0 }, { 6.8, 11.4 }, { 5.2, 11.4 }, { 5.0, 14.0 }, { 4.8, 16.0 }, { 6.0, 17.2 }, { 6.4, 14.8 } },
      "Ruuzel circles the island's shore." },
    { 126, nil, { { 22.6, 21.4 }, { 21.1, 22.6 }, { 23.7, 23.2 }, { 23.7, 26.0 }, { 26.3, 21.8 } },
      "Yowler moves between the gnoll camps here: check each one." },
    { 1373, nil, { { 65.1, 22.0 }, { 64.2, 20.8 }, { 60.2, 20.0 }, { 59.8, 23.6 }, { 61.3, 23.3 }, { 63.0, 24.6 } },
      "Ongeku walks around Fallow Sanctuary, from 60, 20 to 64, 25." },
    { 193, nil, { { 47.1, 28.5 }, { 49.8, 24.7 }, { 49.0, 20.7 } }, "She moves between 47, 28, 50, 25 and 49, 21." },
    { 628, nil, { { 21.4, 15.8 }, { 22.4, 19.0 }, { 25.2, 19.2 }, { 29.2, 22.4 }, { 29.4, 25.2 }, { 33.6, 32.6 } },
      "They share spawns with the ordinary crocolisks: check every one from 21, 16 to 29, 25." },
    { 2781, nil, { { 63.8, 31.9 }, { 61.9, 33.4 }, { 58.7, 38.2 }, { 59.5, 41.2 }, { 62.3, 37.8 }, { 63.3, 37.2 } },
      "He walks a wide loop through the camps between 59, 41 and 64, 32, with two stealthed guards." },
    { 197, nil, { { 28.8, 45.8 }, { 27.0, 44.0 }, { 28.2, 42.4 }, { 30.4, 40.6 }, { 31.4, 43.4 } },
      "Tethis roams between 27, 44 and 31, 41: check each spot." },
    { 208, nil, nil, "At half health he calls two panthers to help." },
    { 88809, 2, { { 37.1, 56.7 }, { 34.4, 57.4 }, { 39.2, 55.2 } }, "Lord Sarthiss walks between 34, 57 and 39, 55." },
    { 7731, nil, { { 75.6, 61.6 }, { 73.2, 63.4 }, { 73.6, 64.6 }, { 74.4, 62.4 }, { 75.2, 60.4 }, { 77.0, 61.6 }, { 78.0, 62.6 } },
      nil, "Stinglasher, a big green wasp, flies around the hive, mostly outside it. Kill it for its glands." },
    { 7816, nil, { { 81.4, 47.2 }, { 81.4, 51.2 }, { 79.4, 56.2 }, { 77.2, 59.4 }, { 75.4, 62.2 }, { 76.8, 65.0 }, { 77.4, 68.4 },
      { 75.2, 71.0 }, { 75.4, 74.2 }, { 75.2, 71.0 }, { 77.4, 68.4 }, { 76.8, 65.0 }, { 75.4, 62.2 }, { 77.2, 59.4 },
      { 79.4, 56.2 }, { 81.4, 51.2 } }, "She walks the coast from 81, 47 south to 75, 74." },
    { 1886, nil, { { 47.5, 39.8 }, { 50.7, 35.1 }, { 49.7, 32.3 }, { 50.6, 25.3 }, { 53.1, 20.6 }, { 55.5, 15.3 }, { 59.1, 11.8 },
      { 64.6, 8.9 }, { 67.8, 4.9 }, { 64.6, 8.9 }, { 59.1, 11.8 }, { 55.5, 15.3 }, { 53.1, 20.6 }, { 50.6, 25.3 }, { 49.7, 32.3 },
      { 50.7, 35.1 } }, "He walks between the Sepulcher (47, 40) and Brill: follow the road." },
    { 1205, nil, { { 47.1, 51.4 }, { 47.6, 53.3 }, { 46.4, 54.2 }, { 47.8, 55.9 }, { 45.9, 61.7 }, { 44.7, 62.3 }, { 48.9, 57.1 },
      { 50.9, 54.1 }, { 49.9, 52.7 } }, "He swims a wide loop around the lake: follow the shore." },
    { 1131, nil, { { 17.6, 19.5 }, { 17.2, 18.9 }, { 18.7, 24.8 }, { 18.2, 26.6 }, { 17.2, 29.6 }, { 14.7, 30.8 }, { 11.1, 22.6 },
      { 13.3, 19.8 } }, "He walks a big loop between 11, 23 and 18, 31." },
    { 852, nil, { { 45.0, 39.4 }, { 46.0, 36.4 }, { 46.4, 38.0 }, { 47.4, 39.2 }, { 48.8, 39.8 }, { 47.6, 41.2 }, { 46.2, 41.4 } },
      "Hezrul walks around the oasis with two guards." },
    { 895, nil, { { 62.4, 49.4 }, { 63.4, 49.2 }, { 64.2, 47.2 } }, "He can be at 62, 49, 63, 49 or 64, 47." },
    { 879, 1, { { 45.1, 80.1 }, { 45.6, 80.2 }, { 44.0, 81.6 }, { 42.8, 79.6 } }, "Kuz walks around the camp." },
    { 1068, 1, { { 64.1, 46.4 }, { 65.8, 45.2 }, { 67.3, 46.6 }, { 68.8, 47.6 }, { 71.4, 46.0 }, { 71.2, 43.8 }, { 70.6, 48.8 },
      { 67.2, 49.2 }, { 65.2, 48.6 }, { 63.4, 46.8 }, { 63.4, 44.8 } }, "XT:4 wanders a wide area from 63, 45 to 71, 49." },
    { 1068, 2, { { 70.6, 56.1 }, { 69.0, 57.6 }, { 66.6, 56.8 }, { 66.4, 54.8 }, { 64.6, 56.4 }, { 62.2, 56.0 }, { 60.0, 54.6 },
      { 59.8, 51.2 } }, "XT:9 wanders a wide area from 60, 51 to 71, 58." },
    { 96130, nil, { { 39.4, 66.0 }, { 38.8, 62.2 }, { 39.4, 67.2 } }, "Chakuyak roams between 39, 62 and 39, 67." },
    { 527, 4, { { 35.2, 37.5 }, { 36.7, 39.4 }, { 35.2, 40.4 } }, "Farmer Getz can be in the house or out in the field." },
    { 529, 1, { { 32.2, 45.3 }, { 31.0, 44.8 }, { 31.2, 47.4 } }, "Verringtan sometimes steps inside the smithy." },
    { 567, 2, { { 32.6, 39.8 }, { 34.2, 38.7 }, { 35.5, 38.7 }, { 36.5, 39.5 }, { 32.6, 38.1 }, { 32.6, 36.0 }, { 32.5, 42.6 },
      { 31.1, 41.7 }, { 30.6, 40.6 }, { 32.5, 44.7 } }, "He walks the paths between the buildings." },
    { 567, 4, { { 35.9, 46.6 }, { 34.4, 45.8 }, { 36.4, 45.2 }, { 36.4, 47.6 } }, "She walks around the field." },
    { 498, 2, { { 79.8, 39.7 }, { 79.2, 40.6 }, { 77.8, 40.4 }, { 77.6, 39.2 }, { 78.8, 42.0 }, { 76.6, 46.5 } },
      "Jailor Marlgen walks around inside the keep." },
    { 1365, nil, { { 73.4, 41.6 }, { 72.9, 46.7 }, { 74.7, 48.8 } }, "He can be inside any of the buildings from 73, 42 to 75, 49." },
    { 503, nil, { { 63.1, 43.4 }, { 62.7, 40.1 }, { 60.6, 43.9 } }, "He can be in any of the buildings here, upstairs too." },
    { 566, nil, { { 47.8, 17.1 }, { 53.4, 20.4 }, { 56.0, 26.2 }, { 58.2, 29.4 }, { 60.2, 43.4 } },
      "He can be in the ruins here, on the road east, or in the cellar of a house in Strahnbrad (60, 43)." },
    { 586, nil, nil, "Ana'thek walks the ruins with two guards, from 44, 44 to 46, 41, or stands in a small cave there." },
    -- 2026-12-22, from the quest database's Forever spawns (tools/audits/2026-12-22-felwood-winterspring-50-60.md)
    { 3463, nil, { { 44.0, 60.9 }, { 35.7, 60.7 }, { 33.3, 54.5 }, { 50.1, 54.7 } } },
    { 7728, 2, { { 52.1, 58.0 }, { 40.9, 62.1 }, { 33.9, 58.8 }, { 33.1, 53.4 } } },
    { 4501, 2, { { 22.9, 60.4 }, { 23.2, 40.2 }, { 33.4, 37.9 }, { 39.0, 39.5 }, { 39.5, 48.6 } } },
    { 5082, nil, { { 32.3, 36.3 }, { 41.0, 43.0 } } },
    { 5087, nil, { { 28.1, 35.1 }, { 28.5, 39.3 }, { 30.3, 42.5 }, { 35.5, 42.0 }, { 40.0, 41.0 }, { 44.4, 39.9 }, { 49.0, 38.4 }, { 52.5, 35.5 } } },
    { 92859, nil, { { 57.8, 43.9 }, { 57.9, 35.5 }, { 62.6, 33.8 }, { 62.7, 44.9 } } },
    { 5542, 1, { { 38.6, 61.2 }, { 49.2, 69.5 }, { 22.8, 53.0 }, { 16.0, 58.5 }, { 13.9, 67.6 } } },
    { 5542, 3, { { 41.9, 29.1 }, { 48.5, 26.9 }, { 57.3, 27.1 } } },
    { 5543, nil, { { 38.4, 61.0 }, { 39.0, 71.6 }, { 49.0, 69.3 }, { 30.8, 60.3 }, { 23.8, 58.5 }, { 14.6, 60.2 } } },
    { 5544, nil, { { 43.5, 49.3 }, { 50.2, 47.0 }, { 31.5, 60.5 }, { 15.4, 65.2 } } },
    { 6042, 1, { { 42.2, 51.6 }, { 49.7, 48.3 }, { 58.7, 50.9 } } },
    { 6042, 2, { { 42.0, 29.9 }, { 43.2, 20.2 }, { 51.6, 25.1 }, { 57.2, 26.9 }, { 43.0, 34.7 } } },
    { 5903, nil, { { 38.1, 26.9 }, { 31.0, 27.3 }, { 32.3, 19.1 }, { 22.3, 26.7 }, { 21.0, 17.6 } } },
    { 5901, nil, { { 38.1, 26.9 }, { 31.0, 27.3 }, { 32.3, 19.1 }, { 22.3, 26.7 }, { 21.0, 17.6 } } },
    { 8278, 2, { { 40.0, 60.6 }, { 41.0, 51.6 }, { 49.2, 61.0 } } },
    { 4145, 2, { { 40.0, 51.0 }, { 32.3, 39.5 }, { 39.5, 26.5 } } },
    { 4145, 3, { { 59.1, 49.2 }, { 51.1, 62.6 }, { 48.7, 68.8 } } },
    { 8279, 2, { { 16.1, 86.4 }, { 16.4, 84.4 }, { 18.0, 86.0 }, { 16.6, 88.0 } }, "Exeter walks around the camp." },
    -- 2026-12-24, targets that stand well away from the step's one spot (tools/audits/2026-12-24-step-wording.md)
    { 52, false, { { 81.0, 69.0 }, { 78.4, 62.7 }, { 75.8, 67.5 }, { 76.2, 76.0 }, { 80.6, 78.8 } } },
    { 14, false, { { 52.7, 78.4 }, { 50.5, 78.8 }, { 52.4, 73.2 } } },
    { 98013, false, { { 58.8, 23.6 }, { 60.3, 22.3 }, { 61.7, 20.0 }, { 60.1, 18.8 } } },
    { 2098, false, { { 54.0, 18.4 }, { 55.8, 16.6 }, { 55.0, 12.5 }, { 58.4, 14.2 }, { 61.2, 14.9 } },
      "Murlocs are near 55, 13, striders near 60, 12." },
    { 1054, false, { { 39.6, 36.3 }, { 37.7, 34.7 } }, "He is usually near 37.7, 34.7, in the north-west of the village." },
    { 1025, false, { { 53.0, 63.0 }, { 54.2, 61.4 }, { 54.1, 63.9 }, { 50.2, 60.2 } } },
    { 1057, false, { { 33.4, 65.0 }, { 34.7, 68.0 }, { 37.0, 69.0 }, { 30.2, 69.6 }, { 30.0, 61.9 } } },
    { 6282, false, { { 32.8, 64.2 }, { 34.7, 68.0 }, { 37.0, 69.0 }, { 30.2, 69.6 }, { 30.0, 61.9 } } },
    { 745, false, { { 36.5, 65.1 }, { 34.3, 64.2 }, { 32.8, 64.5 } }, "The Poachers are in the west part of the camp." },
    { 833, false, { { 57.9, 32.7 }, { 58.5, 31.0 } } },
    { 99080, false, { { 60.6, 61.7 }, { 62.8, 60.8 }, { 64.3, 65.4 } } },
    { 878, false, { { 51.1, 54.7 }, { 51.1, 57.4 }, { 52.6, 53.5 }, { 53.4, 53.9 } } },
    { 1482, false, { { 31.6, 15.6 }, { 33.9, 10.2 }, { 28.6, 6.6 } } },
    { 555, false, { { 30.8, 36.4 }, { 34.3, 25.9 }, { 25.2, 42.3 } }, "They swim along the shore of Lordamere Lake, in the west." },
    { 564, false, { { 56.2, 32.7 }, { 53.6, 31.6 }, { 51.8, 23.7 }, { 64.7, 48.6 } } },
    { 1175, false, { { 70.7, 67.7 }, { 69.0, 77.7 }, { 72.9, 87.9 }, { 76.9, 89.4 }, { 79.4, 87.2 } },
      nil,
      "The Saltstone Basilisks are on the flats to the north, around 71, 68. The Crystalhides and Gazers are south, around 77, 89." },
    { 1459, false, { { 52.2, 57.5 }, { 56.0, 64.7 }, { 58.5, 54.4 } } },
    { 662, false, { { 23.1, 84.5 }, { 20.5, 85.4 } } },
    { 1168, false, { { 44.7, 65.5 }, { 42.5, 67.0 }, { 39.2, 66.0 }, { 37.8, 67.3 } }, nil,
      "Kill Firemane Scouts and Ash Tails around the Wyrmbog. The Scalebanes stand by the dragon caves, west around 38, 67 and east around 53, 72." },
    { 1691, false, { { 62.3, 35.0 }, { 63.7, 39.6 }, { 65.2, 38.0 }, { 60.7, 33.0 }, { 60.6, 38.6 } } },
    { 2980, false, { { 60.0, 66.4 }, { 59.4, 64.4 }, { 58.4, 67.0 }, { 59.1, 69.8 } } },
    { 2982, false, { { 60.8, 57.5 }, { 61.7, 54.4 }, { 60.0, 63.3 }, { 60.0, 66.4 } }, "The Shamans stand farther south, from 60, 63 to 60, 66." },
    { 621, false, { { 39.6, 58.6 }, { 34.8, 51.4 } } },
    { 608, false, { { 29.3, 88.3 }, { 30.6, 90.6 }, { 32.9, 88.2 } } },
    { 573, false, { { 25.1, 63.7 }, { 27.0, 60.6 }, { 29.0, 61.9 } }, "The spring is at 29, 62." },
    { 699, false, { { 84.0, 64.8 }, { 86.7, 56.2 } } },
    { 1426, false, { { 86.0, 84.9 }, { 84.0, 90.0 }, { 88.1, 78.2 }, { 91.5, 67.4 } } },
    { 1428, false, { { 66.4, 76.5 }, { 63.0, 80.9 }, { 62.6, 88.0 } } },
    { 5863, false, { { 42.4, 53.2 }, { 40.6, 54.2 }, { 41.3, 56.6 }, { 41.5, 57.8 } }, "Gor'marok stands at the south end, at 41.5, 57.8." },
    { 1172, false, { { 53.6, 72.6 }, { 56.7, 75.4 }, { 56.0, 81.9 }, { 48.5, 73.6 } } },
    { 2995, false, { { 32.0, 46.8 }, { 29.6, 48.7 }, { 28.6, 46.1 } } },
    { 7828, false, { { 67.4, 51.5 }, { 63.2, 49.1 }, { 60.2, 55.3 }, { 50.5, 58.9 }, { 46.8, 59.5 } },
      "The Howlers are farther west, around 50, 59 and 47, 59." },
    { 7862, false, { { 65.0, 75.8 }, { 64.6, 70.5 }, { 61.4, 72.9 }, { 62.9, 77.8 }, { 66.4, 80.6 } } },
    { 6004, false, { { 50.5, 41.1 }, { 51.6, 44.3 }, { 53.0, 37.5 } } },
    { 4906, false, { { 39.3, 21.8 }, { 41.2, 20.5 }, { 42.7, 15.9 } } },
    { 4182, false, { { 90.5, 45.2 }, { 90.4, 38.4 }, { 88.9, 37.6 }, { 90.5, 52.3 } } },
  }
  local byQuest = {}
  for _, h in ipairs(HUNTS) do
    byQuest[h[1]] = byQuest[h[1]] or {}
    table.insert(byQuest[h[1]], h)
  end
  for _, faction in ipairs({ "ALLIANCE", "HORDE" }) do
    for _, section in ipairs(LevelingCodexQuests[faction].sections) do
      for _, step in ipairs(section.steps) do
        for _, h in ipairs(step.type == "complete" and byQuest[step.quest] or {}) do
          if h[2] == nil or h[2] == (step.objectiveIndex or false) then
            if h[3] and not step.points and not step.path then step.points = h[3] end
            if h[5] then step.text = h[5]
            elseif h[4] and step.text and not step.text:find(h[4], 1, true) then step.text = step.text .. " " .. h[4] end
          end
        end
      end
    end
  end
end

-- Escorts: the giver walks off with whoever took the quest and is slow to come back. ESCORTS[quest] = the
-- name for the step window's "Skip <name>" (Quests.lua Q.awayGiver). Every pickup and hand-in at that giver up
-- to the escort itself gets it. Not here: givers who stay put while you guard them (Piznik, Kanati, Aynasha)
-- and escorts inside dungeons, which nobody else can take.
do
  local ESCORTS = {
    -- Alliance
    [99053] = "Lynessa", [938] = "Mist", [155] = "the Defias Traitor", [731] = "Remtravel", [995] = "Volcor",
    [945] = "Therylune", [5321] = "Kerlonian", [219] = "Keeshan", [94992] = "the Lost Horse", [94927] = "Dunston",
    [1440] = "Dalinda", [93585] = "Father Tuttle", [660] = "Kinelory", [1222] = "Stinky", [3367] = "Dorius",
    [88857] = "Keldara", [2845] = "Shay", [4261] = "Arei", [4901] = "Ranshalla",
    -- Horde
    [99123] = "Pal'juh", [98430] = "Perith", [99144] = "Bareth", [435] = "Erland", [863] = "Wizzlecrank",
    [6523] = "Kaya", [6641] = "Muglash", [6544] = "Torek", [6482] = "Ruul", [4770] = "Pao'ka", [4904] = "Lakota",
    [1273] = "Ogron", [1270] = "Stinky", [1560] = "Tooga", [2742] = "Rin'ji", [94556] = "Jom-jom",
    -- both
    [97331] = "Zimmix", [94963] = "Fuzzle", [1393] = "Galen", [665] = "Phizzlethorpe", [6132] = "Melizza",
    [2767] = "OOX-22/FE", [836] = "OOX-09/HL", [648] = "OOX-17/TN", [4245] = "A-Me 01", [4491] = "Ringo",
    [5203] = "Arko'narin", [93125] = "Rokren", [96959] = "Yashiro",
  }
  for _, faction in ipairs({ "ALLIANCE", "HORDE" }) do
    for _, section in ipairs(LevelingCodexQuests[faction].sections) do
      if not section.side then
        for i, step in ipairs(section.steps) do
          local name = step.type == "accept" and ESCORTS[step.quest]
          for j = i, name and 1 or i + 1, -1 do
            local at = section.steps[j]
            if at.npc == step.npc and (at.type == "turnin" or at.type == "accept" and not at.startItem) then
              at.away = name -- (a pickup from an item in your bags needs nobody)
            end
          end
        end
      end
    end
  end
end

-- Reputation locks: pickups and hand-ins the NPC refuses below a standing. LOCKS[quest] = { step type, faction
-- key, standing (4 Neutral, 5 Friendly, 6 Honored) }, set as the step's `needRep` (Quests.lua Q.repLock): it says
-- why and offers "Skip until <standing>". The reputation guides earn the standing first and need none.
do
  local FACTIONS = {
    timbermaw = { 576, "Timbermaw Hold", "Killing Deadwood and Winterfall furbolgs raises it." },
    gelkis = { 92, "Gelkis Clan Centaur", "Killing Magram centaurs raises it." },
    ironforge = { 47, "Ironforge", "Quests for the dwarves raise it." },
  }
  local LOCKS = {
    [8470] = { "turnin", "timbermaw", 4 }, [8471] = { "turnin", "timbermaw", 4 }, [92070] = { "turnin", "timbermaw", 4 },
    [92066] = { "accept", "timbermaw", 4 }, [6031] = { "accept", "timbermaw", 5 },
    [94873] = { "turnin", "gelkis", 4 }, [1368] = { "turnin", "gelkis", 5 }, [1370] = { "turnin", "gelkis", 5 },
    [1373] = { "turnin", "gelkis", 5 }, [1374] = { "turnin", "gelkis", 5 }, [1380] = { "turnin", "gelkis", 5 },
    [1382] = { "turnin", "gelkis", 5 }, [1384] = { "turnin", "gelkis", 5 }, [93034] = { "accept", "gelkis", 6 },
    [484] = { "accept", "ironforge", 6 },
  }
  for _, faction in ipairs({ "ALLIANCE", "HORDE" }) do
    for _, section in ipairs(LevelingCodexQuests[faction].sections) do
      for _, step in ipairs(section.rep and {} or section.steps) do
        local lock = LOCKS[step.quest]
        if lock and lock[1] == step.type then
          local f = FACTIONS[lock[2]]
          step.needRep = { faction = f[1], name = f[2], how = f[3], standing = lock[3] }
        end
      end
    end
  end
end

-- Every buy and collect step lists its items with their icon and count (`needs`, QuestGuide.lua Q.needGoals).
-- ITEMS = their names, where the step's own name isn't the item's. A new item without either fails the audit.
do
  local ITEMS = {
    [1179] = "Ice Cold Milk", [2321] = "Fine Thread", [2589] = "Linen Cloth", [2665] = "Stormwind Seasoning Herbs",
    [2799] = "Gorilla Fang", [2997] = "Bolt of Woolen Cloth", [3404] = "Buzzard Wing", [3575] = "Iron Bar",
    [3703] = "Southshore Stout", [3713] = "Soothing Spices", [3719] = "Hillman's Cloak", [3829] = "Frost Oil",
    [4304] = "Thick Leather", [4306] = "Silk Cloth", [4389] = "Gyrochronatom", [4457] = "Barbecued Buzzard Wing",
    [4479] = "Burning Charm", [4480] = "Thundering Charm", [4481] = "Cresting Charm", [4589] = "Long Elegant Feather",
    [4595] = "Junglevine Wine", [4600] = "Cherry Grog", [4611] = "Blue Pearl", [5075] = "Blood Shard",
    [7228] = "Tigule and Foror's Strawberry Ice Cream", [7666] = "Shattered Necklace", [8391] = "Snickerfang Jowl",
    [8392] = "Blasted Boar Lung", [8393] = "Scorpok Pincer", [8394] = "Basilisk Brain", [8396] = "Vulture Gizzard",
    [9259] = "Troll Tribal Necklace", [10561] = "Mithril Casing", [11141] = "Bait", [11242] = "Evoroot",
    [12359] = "Thorium Bar", [17197] = "Gingerbread Cookie", [17757] = "Amulet of Spirits",
    [20490] = "Ironforge Mint", [20491] = "Undercity Mint", [20492] = "Stormwind Nougat", [20493] = "Orgrimmar Nougat",
    [20494] = "Gnomeregan Gumdrop", [20495] = "Darkspear Gumdrop", [20496] = "Darnassus Marzipan",
    [20497] = "Thunder Bluff Marzipan", [21557] = "Small Red Rocket", [21558] = "Small Blue Rocket",
    [21571] = "Blue Rocket Cluster", [21576] = "Red Rocket Cluster", [21815] = "Love Token",
    [21829] = "Perfume Bottle", [21833] = "Cologne Bottle", [255667] = "Coalesced Mana Crystal",
    [258734] = "Unfinished Masterwork Sword",
  }
  for _, faction in ipairs({ "ALLIANCE", "HORDE" }) do
    for _, section in ipairs(LevelingCodexQuests[faction].sections) do
      for _, step in ipairs(section.steps) do
        if step.type == "collect" or step.type == "buy" then
          local needs = {}
          for _, pair in ipairs(step.items or { step.item and { step.item, step.count } }) do
            needs[#needs + 1] = { pair[1], pair[2] or 1, ITEMS[pair[1]] or not step.items and step.name or nil }
          end
          step.needs = needs[1] and needs or nil
        end
      end
    end
  end
end

-- Where the giver, hand-in or trainer stands (QuestWhereData.lua), on every step whose text only names them.
do
  local function whereIs(step)
    local places = B.WHERE[step.map]
    local found = places and places[step.npc]
    if type(found) ~= "table" then return found end
    local best, nearest
    for _, spot in ipairs(found) do
      local dx, dy = spot[1] - step.x, spot[2] - step.y
      if not nearest or dx * dx + dy * dy < nearest then best, nearest = spot[3], dx * dx + dy * dy end
    end
    return best
  end
  for _, faction in ipairs({ "ALLIANCE", "HORDE" }) do
    for _, section in ipairs(LevelingCodexQuests[faction].sections) do
      for _, step in ipairs(section.steps) do
        local npc, text = step.npc, step.text
        local where = npc and text and whereIs(step)
        local object = npc and B.WHERE_OBJECTS[npc]
        if where and step.type == "accept" and text == "Accept from " .. npc .. "." then
          step.text = object and ("Click " .. object .. ", " .. where .. ", to take the quest.")
            or ("Accept from " .. npc .. ", " .. where .. ".")
        elseif where and step.type == "turnin" and text == "Turn in to " .. npc .. "." then
          step.text = object and ("Click " .. object .. ", " .. where .. ", to hand in the quest.")
            or ("Turn in to " .. npc .. ", " .. where .. ".")
        elseif where and step.type == "train" and text == "Visit " .. npc .. " to train for level" then
          step.text = "Visit " .. npc .. ", " .. where .. ", to train for level"
        end
      end
    end
  end
end
