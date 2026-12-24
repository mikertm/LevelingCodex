-- Forever dungeon detours, with faction pickups and shared encounters.
local routes = LevelingCodexQuests
local B = routes.build
local M, on = B.maps, B.on
local at, q, accept, finish, action = B.at, B.q, B.accept, B.finish, B.action
local objective, tip, enter = B.objectiveAt, B.dungeon.tip, B.dungeon.enter
local ALLIANCE, HORDE = routes.ALLIANCE, routes.HORDE

local function add(route, dungeon, prepare, inside, after)
  local section = {
    id = dungeon.id, title = dungeon.title, zone = dungeon.zone, levels = dungeon.levels,
    instanceID = dungeon.instanceID, bosses = dungeon.bosses, sources = dungeon.sources,
    side = true, category = "dungeon", verified = false, steps = {},
  }
  for _, group in ipairs({ { "prepare", prepare }, { "inside", inside }, { "after", after } }) do
    for _, step in ipairs(group[2]) do
      local row = { phase = group[1] }
      for key, value in pairs(step) do row[key] = value end
      section.steps[#section.steps + 1] = row
    end
  end
  route.sections[#route.sections + 1] = section
end

local function join(...)
  local steps = {}
  for _, group in ipairs({ ... }) do
    for _, step in ipairs(group) do steps[#steps + 1] = step end
  end
  return steps
end

local function register(rows)
  for _, row in ipairs(rows) do
    if not B.quest[row[1]] then q(row[1], row[2], row[3], row[4], row[5], true, row[6]) end
  end
end

local function named(name)
  -- These targets are inside the instance and have no verified UiMap coordinates.
  return { name = name }
end

local function boss(encounter, name, tipText, abilities, optional)
  return { encounter = encounter, name = name, tip = tipText, abilities = abilities, optional = optional }
end

do
  local name = "Alcaz Prison"
  local door = on.dustwallow(name, 75.5, 13.7)
  local shaw = on.stormwind("Master Mathias Shaw", 78.4, 70.8)
  local sullyInn = on.dustwallow("Sully McCleary", 66.2, 45.2)
  local sully = on.dustwallow("Sully McCleary", 63.5, 42.5)
  local eitrigg = at("Eitrigg", 34.3, 39.4, M.orgrimmar)
  local thrall = at("Thrall", 31.7, 37.8, M.orgrimmar)
  local nazeer = on.dustwallow("Nazeer Bloodpike", 35.2, 30.7)
  local ulka = on.dustwallow("Sergeant Ulka", 70.3, 19.0)
  local landalock = on.alterac("Archmage Lan'dalock", 15.4, 73.9)
  local folkar, mason = named("Commander Folkar"), named("Mason Connery")
  local note = named("Perfumed Note")
  local treasure = on.westfall("Mason Connery's Treasure", 43.4, 67.8)

  register({
    { 95194, "Our Man in Theramore", 53, 48 },
    { 95196, "Watch Yer Back", 53, 48, 95194 },
    { 95198, "The Return of the King?", 53, 48, 95196 },
    { 96381, "A Bit of Wet Work", 53, 48, 95198 },
    { 95262, "The Secret Prison", 53, 48, 95198 },
    { 95263, "Somber News", 53, 48, 95262 },
    { 95264, "Shaw Needs To Know", 53, 48, 95263 },
    { 95283, "The Missing Kor'kron", 53, 48 },
    { 95284, "The Elite of the Elite", 53, 48, 95283 },
    { 95285, "Right Place, Wrong Time", 53, 48, 95284 },
    { 96332, "A Little Payback", 53, 48, 95285 },
    { 96334, "Blood Red Bandanas", 53, 48, 95285 },
    { 95309, "No Orc Left Behind", 53, 48, 95285 },
    { 95454, "The Honor of the Kor'kron", 53, 48, 95309 },
    { 96369, "Bad News for Folkar", 53, 48, 95454 },
    { 95483, "Thrall Needs to Know", 53, 48, 96369 },
    { 96772, "The Dragon's Journal", 53, 46 },
    { 96335, "The Man in the Iron Chains", 53, 48 },
    { 96337, "More Valuable Than Gold", 53, 48, 96335 },
  })

  local dungeon = {
    id = "dungeon-alcaz-prison", title = name, zone = M.dustwallow, levels = { 48, 53 }, instanceID = 2994,
    sources = {
      "https://www.method.gg/wow-forever/dungeons/alcaz-prison",
      "https://foreverdb.net/guide/alcaz-prison",
      "https://foreverspec.com/dungeons/alcaz-prison/quests/",
    },
    bosses = {
      boss(3410, "Tidemistress Ca'zass", "Control her two enchantresses and loot her head. Leave The Questioner alive for Mason's quest.",
        { { "Frostbolt Volley", "Rotate interrupts to prevent party damage." },
          { "Frost Nova and Blizzard", "Dispel roots and move out of the storm around the boss." } }),
      boss(3403, "Overseer Wrex", "Clear the central area and its three side rooms before pulling Wrex. Loot the Overseer's Keyring.",
        { { "Linked rooms", "Pull packs into the entrance corridor while Wrex patrols another room." },
          { "Mortal Strike", "Use a tank defensive while Mortal Strike reduces healing." } }),
      boss(3418, "Katerina the Cleaner", "Control or interrupt the two Alcaz Chaplains before focusing Katerina.",
        { { "Deadly Poison", "Cleanse the tank." },
          { "Grievous Garrote", "Heal the affected player above 90% to remove the bleed." } }),
      boss(3409, "Blazeroar", "Push Zarla Ober to 30% to trigger dragon form. After the kill, check for the Perfumed Note and have everyone take Mason's quest.",
        { { "Flamestrike", "Use a pillar to draw Zarla out of the fire if melee cannot stay on her." },
          { "Flame Breath and Thrash", "Zarla becomes a dragon at 30% health. Tank: face her away from the party and save a defensive for the burst." },
          { "Searing Scales and Fear", "Heal the ticking party damage and use fear protection for the group." } }),
      boss(3415, "The Questioner", "For Mason's quest, fight this boss after the group accepts The Man in the Iron Chains.",
        { { "Drain Life and Rend", "Stop Drain Life with an interrupt or dispel. Keep healing the tank through Rend." } }),
    },
  }
  local warning = tip("Mason Connery", "Leave The Questioner alive on the way in. The group can take Mason's quest after Blazeroar, then return to the Questioner for the key.")
  local secret = {
    accept(96335, mason, "Speak to Mason Connery after Blazeroar. Have everyone accept before returning for the key."),
    objective(96335, nil, "Backtrack to The Questioner and loot the Ornate Shackle Key.", "Ornate Shackle Key"),
    finish(96335, mason, "Free Mason from his cage by the final boss, then hand in to him there or at the dungeon entrance, where he goes next."),
    accept(96337, mason, "Take Mason's follow-up before he leaves."),
  }
  local buried = {
    objective(96337, treasure, "Read Mason's Note and look for his hidden treasure in Westfall.", "Mason Connery's Treasure"),
    finish(96337, treasure, "Open the buried treasure and turn in the quest."),
  }
  add(ALLIANCE, dungeon, {
    accept(96772, landalock), accept(95194, shaw),
    finish(95194, sullyInn, "Find Sully in the Theramore inn. You can take the boat from Menethil Harbor."),
    accept(95196, sullyInn),
    objective(95196, sully, "Meet Sully at the lookout northwest of Theramore.", "Speak with Sully"),
    finish(95196, sully),
    accept(95198, sully),
    B.withItem("SI:7 Disguise Kit", objective(95198, nil, "Use Sully's disguise kit, relieve Jaina's guard at the mage tower in Theramore, and listen to the meeting.", "Eavesdrop on Lady Proudmoore")),
    finish(95198, sully), accept(96381, sully), accept(95262, sully),
    warning,
    enter(name, door, "Swim north from Theramore to Alcaz Island, follow the road up to the keep and descend to the prison cells."),
  }, join({
    objective(96381, nil, "Kill Strashaz Soldiers and Enchantresses, then loot the head from Tidemistress Ca'zass.", "Strashaz Soldiers", "Strashaz Enchantresses", "Ca'zass's Head"),
    objective(96772, nil, "Loot Zarla's Journal from Blazeroar.", "Zarla's Journal"),
    objective(95262, nil, "Explore the prison and read the Perfumed Note in the final cell after Blazeroar.", "Explore Alcaz Prison", "Learn what became of Varian Wrynn"),
    finish(95262, note, "Click the Perfumed Note in the final cell, past Blazeroar, to hand in the quest."),
    accept(95263, note, "Click the note again to take the next quest."),
  }, secret), join({
    finish(96381, sully), finish(95263, sully), accept(95264, sully), finish(95264, shaw), finish(96772, landalock),
  }, buried))

  add(HORDE, dungeon, {
    accept(95283, eitrigg),
    finish(95283, nazeer), accept(95284, nazeer),
    action("goto", ulka, "Ride east to the Dustwallow coast and swim to Alcaz Island."),
    finish(95284, ulka, "Find the wounded Kor'kron sergeant on the island."),
    accept(95285, ulka),
    objective(95285, ulka, "Speak with Sergeant Ulka about the Kor'kron raid.", "Speak with Sergeant Ulka"),
    finish(95285, ulka), accept(96332, ulka), accept(96334, ulka), accept(95309, ulka),
    warning,
    enter(name, door, "Follow the road up to the keep and descend to the prison cells."),
  }, join({
    objective(96332, nil, "Kill 15 Strashaz Soldiers and eight Enchantresses, then loot the head from Tidemistress Ca'zass.", "Strashaz Soldiers", "Strashaz Enchantresses", "Ca'zass's Head"),
    objective(96334, nil, "Loot eight Blood Red Bandanas from the human guards as you clear the prison.", "Blood Red Bandanas"),
    finish(95309, folkar, "Find Commander Folkar inside the prison."),
    accept(95454, folkar, "Take his next quest in the prison before you move on."),
    objective(95454, nil, "Push through the prison and read the Perfumed Note in the final cell after Blazeroar.", "Explore Alcaz Prison", "Learn what became of Varian Wrynn"),
    finish(95454, note, "Click the Perfumed Note in the final cell, past Blazeroar, to hand in the quest."),
    accept(96369, note, "Click the note again to take the next quest."),
    finish(96369, folkar, "Go back through the prison to Commander Folkar."), accept(95483, folkar, "Take Commander Folkar's last quest before you leave the prison."),
  }, secret), join({
    finish(96332, ulka), finish(96334, eitrigg), finish(95483, thrall),
  }, buried))
end
do
  local name = "Blackmaw Hold"
  local az = on.azshara
  local gate = az("Blackmaw Hold gate", 38.5, 33.3)
  local door = az(name, 35.0, 23.4)
  local truesong = az("Commander Truesong", 11.8, 78.4)
  local bearwalker = on.darnassus("Mathrengyl Bearwalker", 35.4, 8.4)
  local timear = on.alterac("Archmage Timear", 15.4, 74.0)
  local jediga = az("Jediga", 22.6, 51.4)
  local nara = at("Nara Wildmane", 75.6, 31.2, M.thunderBluff)
  local muln = at("Muln Earthfury", 33.4, 22.5, M.mulgore)
  local ogtinc = az("Ogtinc", 42.4, 42.7)
  local ekkal = az("Ekkal", 42.0, 38.9)
  local nok = az("Lorekeeper Nok", 41.4, 20.0)
  local rageroar = az("Gatekeeper Rageroar", 42.3, 20.3)
  local korsa = az("Korsa", 63.0, 21.4)
  local unele = az("Unele", 43.2, 18.1)
  local gorn = on.felwood("Gorn One Eye", 65.2, 2.7)
  local memento = named("Feathered Charm Necklace")
  local knight = on.tirisfal("Knight of Mourning", 17.7, 67.5)

  register({
    { 92345, "Beneath Nordrassil", 55, 45 },
    { 92344, "Get to the Roots of It", 55, 45, 92345 },
    { 97173, "Blackmaw Magic", 59, 52 },
    { 92346, "Beneath Nordrassil", 55, 45 },
    { 92343, "Get to the Roots of It", 55, 45, 92346 },
    { 97198, "Blackmaw Magic", 59, 52 },
    { 92069, "Claws That Rend, Tusks that Gore", 58, 45 },
    { 97327, "Blackmaw Pouches", 60, 55 },
    { 92070, "A Lost Memento", 55, 47 },
    { 92066, "The Twin Bears", 55, 47 },
    { 86746, "The Legashi Threat", 53, 47 },
    { 86752, "Report to Rageroar", 53, 47, 86746 },
    { 86791, "Missing Blackmaw Scouts", 53, 47, 86752 },
    { 86777, "Master Feardred", 53, 47, 86791 },
    { 86797, "Return to Rageroar", 53, 47, 86777 },
    { 86798, "Timbermaw Reinforcements", 55, 47, 86797 },
    { 87346, "Chieftain Bloodmaw", 55, 47, 86798 },
    { 86814, "Blackmaw Counter-Offensive", 55, 47, 87346 },
    { 92065, "Blackmaw Reclamation", 60, 47, 86814 },
    { 93030, "The Knight of Mourning", 58, 50, nil, "PALADIN" },
    { 99187, "The Reliquary of Tyr", 58, 50, 93030, "PALADIN" },
  })
  B.quest[92070].startItem = 249698

  local impaan = boss(3316, "Impaan the Imprisoner", "Clear the outdoor packs near the entrance and pick up his imps.",
    { { "Shadowbolts", "Interrupt Impaan's Shadowbolt casts even when the spell name changes." } })
  local bonesnout = boss(3322, "Bonesnout the Unbroken", "Kill the four Legashi Ritualists around his thicket before pulling.",
    { { "Profane Bulwark", "Kill the four Legashi Ritualists around the thicket before pulling. Each removes a stack of damage reduction." },
      { "Trample and Stomp", "Keep ranged players out of melee and heal the stunned tank." } })
  local withermaw = boss(3315, "Withermaw", "Fight in a cleared part of the Festering Grotto.",
    { { "Intimidating Roar", "Protect the healer from fear or break it quickly if it lands." },
      { "Maul", "Keep the tank topped up and use a tank defensive for Maul." } })
  local bloodmane = boss(3327, "Elder Shaman Bloodmane", "Clear his room before the pull and loot the Blackmaw Ritual Totem afterward.",
    { { "Feral Spirit", "Let the tank pick up both spirits before using area damage." },
      { "Chain Lightning", "Spread out and interrupt the cast." } })
  local behemoth = boss(3323, "Blackmaw Behemoth", "Pick up both enemies and focus Clawbert first.",
    { { "Clawbert", "Tank: pick up both enemies. Everyone else: focus Clawbert first." },
      { "Whirlwind", "Move out of melee during the spin, especially after Clawbert dies." },
      { "Bestial Roar and Thunder Roar", "Interrupt the roar in both phases." } })
  behemoth.targets = { "Blackmaw Behemoth", "Clawbert" }
  local spirit = boss(3336, "Unbound Spirit", "Speak with Elder Bramblesnap to start the encounter.",
    { { "Profane Totems", "Attack the totem Bramblesnap channels on. The other totems are shielded." },
      { "Adds and Fire Nova", "Tank: pick up enemies attacking Bramblesnap. Healers: heal the party through the pulses." },
      { "Fireball", "After all three totems fall, focus the Spirit and interrupt Fireball." } })
  local varrox = boss(3334, "Varrox Bleakhoof", "Tank Varrox near the room edge and leave room for the targeted player to move away.",
    { { "Nightmare Detonation and Crimson Wrest", "If you're targeted, run away from the group. Everyone else, move clear of the target." },
      { "Fear and Shadow Bolt Volley", "Rotate interrupts on both casts." } })
  local wanderer = boss(nil, "Moontouched Wanderer", "Check the southeast of Bonesnout's Thicket for the rare owlbeast.",
    { { "Moonfire and Enrage", "Dispel Moonfire and stun the rare when it enrages." } }, "rare")
  wanderer.npc = 269104
  local matriarch = boss(nil, "Tunnelweb Matriarch", "Watch for a stealthed rare spider while clearing the hold.",
    { { "Poison and Web", "Cleanse poisoned players and dispel roots if available." } }, "rare")
  matriarch.npc = 250034
  local gortek = boss(nil, "Gortek the Apprentice", "Clear nearby packs before pulling this rare caster.",
    { { "Lightning Bolt and Earth Shock", "Interrupt Lightning Bolt and expect Earth Shock on the tank." } }, "rare")
  gortek.npc = 269111
  local mopes = boss(nil, "Mopes", "An imp rare that may be present. Clear nearby packs before pulling.",
    { { "Shadow Bolt", "Interrupt the cast to spare its target the damage." } }, "rare")
  mopes.npc = 247412

  local dungeon = {
    id = "dungeon-blackmaw-hold", title = name, zone = M.azshara, levels = { 55, 60 }, instanceID = 2974,
    sources = {
      "https://www.method.gg/wow-forever/dungeons/blackmaw-hold",
      "https://www.playermanual.com/games/world-of-warcraft/forever/dungeons-raids/blackmaw-hold-root-caps-and-ritual-totem/",
      "https://www.playermanual.com/games/world-of-warcraft/forever/dungeons-raids/ekkals-legashi-threat-and-missing-blackmaw-scouts/",
      "https://wowforeveratlas.com/blackmaw-hold-guide",
    },
    bosses = { impaan, bonesnout, wanderer, withermaw, matriarch, bloodmane, behemoth, spirit, varrox, gortek, mopes },
  }

  local preparation = {
    accept(92069, ogtinc), accept(97327, ekkal),
    tip("Timbermaw Hold reputation", "Reach Neutral to take The Twin Bears and the Blackmaw Reclamation chain. Grazle in southern Felwood offers a quest against the Deadwood that earns Timbermaw standing."),
    accept(92066, nok, "At Neutral with Timbermaw Hold, accept from Lorekeeper Nok in Ursolan."),
    tip("Blackmaw Reclamation lead-in", "The following outdoor chain unlocks Varrox's quest. You can also get Return to Rageroar after Thinning Their Forces or Later, Satyr."),
    accept(86746, ekkal),
    objective(86746, nil, "Clear the Legashi camps northeast of Ekkal. Kill five Satyrs, five Rogues and five Hellcallers.", "Legashi Satyrs", "Legashi Rogues", "Legashi Hellcallers"),
    finish(86746, ekkal), accept(86752, ekkal),
    action("goto", rageroar, "Ride north to the Blackmaw refugees in Ursolan."),
    finish(86752, rageroar), accept(86791, rageroar),
    action("goto", korsa, "Find Korsa east of Ursolan, outside the Legashi Stronghold."),
    finish(86791, korsa), accept(86777, korsa),
    objective(86777, az("Master Feardred", 61.7, 24.8), "Kill Master Feardred in the camp to the south and loot his amulet.", "Feardred's Amulet"),
    finish(86777, korsa), accept(86797, korsa),
    action("goto", rageroar, "Ride west to Ursolan and report to Rageroar."),
    finish(86797, rageroar), accept(86798, rageroar),
    finish(86798, gorn, "Find Gorn One Eye inside Timbermaw Hold at the north end of Felwood and ask for reinforcements."),
    accept(87346, gorn),
    objective(87346, on.felwood("Chieftain Bloodmaw", 62.8, 7.6), "Kill Chieftain Bloodmaw in Felpaw Village, south of Timbermaw Hold in Felwood.", "Bloodmaw's Basher"),
    finish(87346, gorn), accept(86814, gorn),
    objective(86814, az("Prince Halanox", 66.8, 18.8), "Plant the Timbermaw War Banner at the Legashi Stronghold and kill Prince Halanox.", "Prince Halanox"),
    finish(86814, rageroar), accept(92065, rageroar),
  }
  local inside = {
    objective(92069, nil, "Loot the Tusks of the Unbroken from Bonesnout and the Claws of the Great Bear from Withermaw.", "Claws of the Great Bear", "Tusks of the Unbroken"),
    objective(97327, nil, "Loot five Blackmaw Pouches as you clear the Blackmaw and Legashi in the hold.", "Blackmaw Pouch"),
    accept(92070, memento, "If a Feathered Charm Necklace drops from a satyr or imp, use it to start the quest. The hand-in requires Neutral with Timbermaw Hold."),
    objective(92066, nil, "Find the Totem of Ursol opposite Elder Shaman Bloodmane and the Totem of Ursoc before the Behemoth's room.", "Totem of Ursoc", "Totem of Ursol"),
    objective(92065, nil, "After defeating Varrox Bleakhoof, loot his head.", "Head of Varrox Bleakhoof"),
  }
  local handins = {
    finish(92069, ogtinc), finish(97327, ekkal), finish(92066, nok), finish(92070, unele),
    finish(92065, rageroar),
  }
  local entrance = {
    action("goto", gate, "Ride south-west to the carved bear-head gate. It is north-east of Talrendis Point and Valormok."),
    enter(name, door, "Follow the tunnel north and uphill to the portal."),
  }

  add(ALLIANCE, dungeon, join({
    accept(92345, truesong), finish(92345, bearwalker), accept(92344, bearwalker), accept(97173, timear),
  }, preparation, entrance), join({
    objective(92344, nil, "Gather ten Nordrassil Root Caps growing inside the hold.", "Nordrassil Root Cap"),
    objective(97173, nil, "Loot the Blackmaw Ritual Totem from Elder Shaman Bloodmane.", "Blackmaw Ritual Totem"),
  }, inside), join(handins, { finish(92344, bearwalker), finish(97173, timear) }))

  local function forsaken(step)
    step.race = "SCOURGE"
    return step
  end
  add(HORDE, dungeon, join({
    accept(92346, jediga), finish(92346, nara), accept(92343, nara), accept(97198, muln),
    forsaken(accept(93030, knight, "Find the Knight of Mourning in Tirisfal Glades and hear his story.")),
    forsaken(objective(93030, nil, "Finish listening to the Knight of Mourning.", "Listen to the Knight's Tale")),
    forsaken(finish(93030, knight)), forsaken(accept(99187, knight)),
  }, preparation, entrance), join({
    objective(92343, nil, "Gather ten Nordrassil Root Caps growing inside the hold.", "Nordrassil Root Cap"),
    objective(97198, nil, "Loot the Blackmaw Ritual Totem from Elder Shaman Bloodmane.", "Blackmaw Ritual Totem"),
    forsaken(objective(99187, nil, "Loot the Reliquary of Tyr from Elder Shaman Bloodmane.", "Reliquary of Tyr")),
  }, inside), join(handins, { finish(92343, nara), finish(97198, muln), forsaken(finish(99187, knight)) }))
end
do
  local name = "The Shaper's Terrace"
  local trail = on.ungoro("Northern Crystal Pylon trail", 56.0, 12.0)
  local door = on.ungoro(name, 48.2, 5.7)
  local thorius = on.ironforge("Curator Thorius", 71.5, 15.7)
  local mayena = at("Mayena Earthseeker", 34.8, 22.0, M.mulgore)
  local fuely = at("Chemist Fuely", 48.0, 72.2, M.undercity)
  local faranell = at("Master Apothecary Faranell", 48.6, 69.6, M.undercity)

  register({
    { 95924, "Panic at the Digsite", 60, 55 },
    { 95925, "Mapping the Way Forward", 60, 55 },
    { 95790, "Digestible Research", 60, 55 },
    { 95928, "Crystalline Elements", 60, 55 },
    { 97049, "Essence of Seeping Slimes", 60, 55 },
    { 95926, "The Dark Crystal", 60, 55 },
  })

  local hunters = boss(3499, "Ravasaur Hunters", "Control one raptor while the group kills the other.",
    { { "Izha'Rel and Tor'Rel", "Control one raptor with Hibernate, Freezing Trap or roots. Keep area damage away from that raptor." } })
  hunters.targets = { "Izha'Rel", "Tor'Rel" }
  local king = boss(3504, "King Op", "A rare white gorilla. Clear the surrounding packs and let the tank establish threat.", {
    { "Pull", "Clear nearby packs first. Wait for the tank to establish threat before attacking." },
  }, "rare")
  local dungeon = {
    id = "dungeon-shapers-terrace", title = name, zone = M.ungoro, levels = { 58, 60 }, instanceID = 3001,
    sources = {
      "https://mobalytics.gg/wow-forever/dungeons/the-shapers-terrace-guide",
      "https://www.wowhead.com/forever/guide/the-shapers-terrace-dungeon-overview-location-rewards",
      "https://wowbocho.com/forever/dungeon/shapers-terrace/?ui=en",
      "https://www.hardcorehelper.com/forever/guides/shapers-terrace-dungeon-guide",
    },
    bosses = {
      boss(3498, "Titanosaur", "Clear nearby packs before pulling and fight from the sides.",
        { { "Fear", "Use Fear Ward or Tremor Totem if available." },
          { "Tail knockback", "Stay clear of the tail so it cannot send you into another pack." } }),
      hunters,
      boss(3500, "Thunderhoof", "Keep the party away from nearby patrols.",
        { { "Lightning", "Interrupt the lightning cast." },
          { "Thunderclap", "Ranged players stay out of melee range." } }),
      boss(3501, "Venomridge", "Look for Venomridge near the yellow crystals and tar pools.",
        { { "Poison Volley", "Cleanse poison across the group." },
          { "Stomp", "Stay out of melee when you can." } }),
      boss(3507, "Direhorn Matriarch", "Clear space near the eastern edge of the terrace.",
        { { "Puncture", "Save a tank defensive as the bleed builds." },
          { "Tail Lash and Trihorn Charge", "Fight to the side, clear of her tail and the charge target." } }),
      king,
      boss(3503, "Cinder", "Clear the fire elementals, then use 15 Red Power Crystals at the red panel along the south wall.",
        { { "Frontal fire", "Face the boss away from the group." },
          { "Conflagration", "When Conflagration disables the tank, be ready to heal the next player Cinder attacks." } }),
      boss(3597, "Snowtalon", "Use 15 Blue Power Crystals at the panel behind the left waterfall. Move the fight away from the large blue crystals.",
        { { "Frost Nova and Howling Blast", "Ranged players: stay back. Healers: cover melee players rooted near the boss." },
          { "Crystal silence", "Keep casters away from the large crystals so they can keep healing and casting." } }),
      boss(3505, "Bolt", "Use 15 Yellow Power Crystals at the yellow panel.",
        { { "Chain Lightning", "Spread out to limit jumps. Switch spell schools if Nature spells have no effect." } }),
      boss(3600, "Vitrix", "Use 15 Green Power Crystals at the green panel.",
        { { "Poison Shock", "Ranged players stay beyond the pulse. Stun Vitrix to reduce incoming damage when possible." } }),
      boss(3502, "Nanaya", "Defeat all four panel bosses, then return to the Pillar of Assimilation.",
        { { "Elemental transitions", "Expect a new element near each quarter of her health. Save mitigation and healing cooldowns for later phases." } }),
    },
  }
  local preparation = {
    tip("Power Crystals", "For Nanaya, bring at least 15 Power Crystals of each color. One player needs all 15 of a color to activate its panel. You can gather missing crystals inside."),
    action("goto", trail, "From Marshal's Refuge, ride east to the trail by the Northern Crystal Pylon and follow it up to the temple."),
    enter(name, door, "Enter the portal at the top of the trail."),
  }
  local panels = tip("Open the way to Nanaya", "Use red for Cinder, blue for Snowtalon, yellow for Bolt and green for Vitrix. Once all four bosses are down, head to the Pillar of Assimilation.")

  add(ALLIANCE, dungeon, join({
    accept(95924, thorius),
    accept(95925, thorius, "Each player working on Mapping the Way Forward should get the cartographer's kit from Curator Thorius."),
  }, preparation), {
    accept(95790, named("Shaper's Terrace entrance"), "Look for the Digestible Research pickup just inside the entrance."),
    objective(95924, nil, "Kill six Ravasaur Matriarchs, nine Ironhide Ravasaurs and Venomridge near the tar pools.", "Ravasaur Matriarchs", "Ironhide Ravasaurs", "Venomridge"),
    objective(95790, nil, "Loot 15 Partially Digested Journal Pages from creatures in the dungeon.", "Partially Digested Journal Page"),
    B.withItem(271770, objective(95925, nil,
      "Survey the Pillar of Assimilation, Achromatic Crystal, Western Gates, Regrowth Vestibule and Unearthed Stone Watcher with the kit.",
      "Pillar of Assimilation", "Achromatic Crystal", "Western Gates", "Regrowth Vestibule", "Unearthed Stone Watcher")),
    panels,
  }, { finish(95924, thorius), finish(95925, thorius), finish(95790, thorius) })

  add(HORDE, dungeon, join({
    accept(97049, fuely), accept(95926, faranell), accept(95928, mayena),
  }, preparation), {
    objective(97049, nil, "Loot eight Seeping Slime Essences from slimes near the tar pools.", "Seeping Slime Essence"),
    objective(95926, nil, "Gather a Drained Crystal Fragment near the Achromatic Crystal at the tar pools.", "Drained Crystal Fragment"),
    objective(95928, nil, "Collect the Moist, Charged, Noxious and Fiery Crystals as you clear the terrace. These are separate from the Power Crystals used at the panels.", "Moist Crystal", "Charged Crystal", "Noxious Crystal", "Fiery Crystal"),
    panels,
  }, { finish(95928, mayena), finish(97049, fuely), finish(95926, faranell) })
end
