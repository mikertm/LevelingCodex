-- Optional routes that start at an existing quest hub.
local Q = LevelingCodexQuests
local B, H = Q.build, Q.build.horde
local M, on = B.maps, B.on
local q, accept, finish = B.q, B.accept, B.finish
local action, objective = B.action, B.objectiveAt

local function suggest(route, from, to)
  for _, section in ipairs(route.sections) do
    if section.id == from then
      section.suggest = section.suggest or {}
      section.suggest[#section.suggest + 1] = to
      return
    end
  end
end

-- The Tanaris branch starts after the Friz and Haynes chain in either Riverglades route.
do
  local rg, tan = on.riverglades, on.tanaris
  local friz = rg("Friz Frazzlespark", 77.1, 52.9)
  local wharfmaster = tan("Wharfmaster Steamfizzle", 67.6, 23.1)
  local tazzik = tan("Tazzik", 67.3, 24.0)
  local fizbuz = tan("Fizbuz Mithril", 51.6, 27.9)
  q(95296, "Shipping and Handling", 40, 36, 95294, true)
  q(95383, "Shipping and Handling", 40, 36, 95296, true)
  q(95312, "Coming to Collect", 40, 36, 95383, true)
  q(95321, "Tazzik's Dues", 40, 36, 95312, true)
  q(95472, "Consolation Prize", 40, 36, 95321, true)

  local id = "powderfuse-shipping"
  local sources = {
    "https://db.icy-veins.com/wow-forever/quests/95296",
    "https://www.playermanual.com/games/world-of-warcraft/forever/leveling-quests/shipping-and-handling-customs/",
    "https://www.playermanual.com/games/world-of-warcraft/forever/leveling-quests/tazziks-dues-consolation-prize/",
  }
  local function steps()
    local result = {
      accept(95296, friz, "Get Friz's crate at Powderfuse Port. Bring 10 silver for Tanaris customs."),
      action("boat", rg(nil, 80.6, 54.6), "Take the ship from Powderfuse Port to Steamwheedle Port.",
        { name = "Powderfuse Port - Steamwheedle Port", ifOnQuest = 95296, skipOn = M.tanaris }),
      finish(95296, wharfmaster, "Hand over the shipment and pay Wharfmaster Steamfizzle 10 silver to clear customs."),
      accept(95383, wharfmaster, "Speak to the wharfmaster again and take the cleared crate."),
      finish(95383, tazzik, "Give the crate to Tazzik on the dock."), accept(95312, tazzik),
      finish(95312, fizbuz, "Ride west to Gadgetzan and speak to Fizbuz beside the arena."), accept(95321, fizbuz),
      objective(95321, tazzik, "Return to the dock. Ask Tazzik about Friz's money and fight him until he yields. If he is fighting another player, wait until he resets.",
        "Tazzik confronted"),
      finish(95321, tazzik), accept(95472, tazzik, "Take Tazzik's shirt back to Friz."),
      action("boat", tan(nil, 68.6, 23.0), "Take the ship from Steamwheedle Port to Powderfuse Port.",
        { name = "Steamwheedle Port - Powderfuse Port", ifOnQuest = 95472, skipOn = M.riverglades }),
      finish(95472, friz),
    }
    for _, step in ipairs(result) do step.ifDone = 95294 end
    table.insert(result, 1, action("note", nil, "Finish Smuggler's Bargain for Friz in the Riverglades first.",
      { unlessDone = 95294, name = "Smuggler's Bargain" }))
    return result
  end

  B.section(id, "Powderfuse Shipping: Friz and Tazzik", M.riverglades, 40, 47, sources, steps(),
    { alternate = true, manual = true, suggest = { "tanaris-43", "riverglades-shroud" } })
  H.alternate(id, "Powderfuse Shipping: Friz and Tazzik", M.riverglades, 40, 47, sources,
    { "tanaris-46", "riverglades-eastsea" }, steps()).manual = true
  suggest(Q.ALLIANCE, "riverglades-shroud", id)
  suggest(Q.HORDE, "riverglades-eastsea", id)
end

-- Offer the Gelkis trip separately since it crosses continents twice. Both factions: the Horde
-- comes from Gelkis Alliance (1368), the Alliance from Strange Alliance (1382) and Raid on the Kolkar.
do
  local ds, swamp, sh = on.desolace, on.swamp, on.shendralas
  local uthek = ds("Uthek the Wise", 36.22, 79.25)
  local nerlokh = sh("Nerlokh", 20.93, 22.71)
  local outcasts = sh(nil, 32.09, 28.08)
  q(1370, "Stealing Supplies", 35, 30, 1368)
  q(1384, "Raid on the Kolkar", 32, 30, 1382)
  q(93034, "Valley of Bones", 38, 35, 1373, true)
  q(93035, "Ravaging Ravagers", 38, 35, 93034, true)
  q(93037, "Outing Outcasts", 40, 35, 93034, true)
  q(93041, "Facing the Truth", 38, 35, { 93035, 93037 }, true)
  q(93044, "A Cleansing Cry", 38, 35, 93041, true)
  q(93045, "Test Your Theory", 38, 35, 93044, true)
  q(93058, "Saving Our Own", 42, 35, 93045, true)
  q(93062, "Bone Burying", 42, 35, 93045, true)
  q(93122, "Checking Things Out", 43, 35, { 93058, 93062 }, true)
  q(93125, "Going Home", 43, 35, 93122, true)
  q(93128, "Khan Jehn", 42, 35, 93122, true)

  -- The chain from Stealing Supplies on. toEast/back = the boat legs to and from the Swamp of Sorrows.
  local function gelkisSteps(toEast, back)
    return {
      accept(1370, uthek, "Ask Uthek for his next task."),
      objective(1370, ds(nil, 72.7, 75.2), "Take the sacks of meat among the Magram tents and bring them back to Uthek.",
        "6 Crudely Dried Meat"),
      finish(1370, uthek),
      accept(1373, uthek, "Uthek wants a shard from Ongeku in the Swamp of Sorrows."),
      action("boat", B.at(nil, 63.7, 38.6, M.barrens), toEast,
        { name = "Ratchet - Booty Bay", ifOnQuest = 1373, skipOn = { M.stv, M.swamp } }),
      objective(1373, swamp("Ongeku", 65.1, 22.0), "Go to Fallow Sanctuary. Kill Ongeku near the cauldron and take the shard.",
        "Draenethyst Shard"),
      action("boat", on.stv(nil, 25.8, 73.1), back,
        { name = "Booty Bay - Ratchet", ifOnQuest = 1373, skipOn = { M.barrens, M.desolace } }),
      finish(1373, uthek, "Return to Uthek in Gelkis Village."),
      accept(93034, uthek, "Ask about Nerlokh. This hand-in and the later chain require Honored with Gelkis. Gain standing by fighting Magram or use Next and return when Honored."),
      finish(93034, nerlokh, "Take the southern road into Shen'dralas. Nerlokh is at the entrance to the Valley of Bones."),
      accept(93035, nerlokh), accept(93037, nerlokh),
      objective(93035, outcasts, "Let the Outcast Necromancers summon their skeletons, then defeat six Undead Ravagers.", "6 Undead Ravager"),
      objective(93037, outcasts, "Kill Outcast Necromancers until one drops Necromantic Garb.", "Necromantic Garb"),
      finish(93035, nerlokh), finish(93037, nerlokh), accept(93041, nerlokh),
      objective(93041, sh("Accursed Skull", 31.49, 24.19), "Pick up the Accursed Skull north of the outcasts. Nerlokh supplied the garb.", "Accursed Skull"),
      finish(93041, uthek), accept(93044, uthek),
      B.objectivePart(93044, 1, ds("Mulara", 38.90, 95.50), "In the cave south of Gelkis Village, ask Mulara for the Tears of Theradras.", "Speak with Mulara"),
      B.objectivePart(93044, 2, ds(nil, 38.74, 95.08), "Gather three Tears from the blue crystals nearby.", "3 Tear of Theradras"),
      finish(93044, uthek), accept(93045, uthek),
      B.objectivePart(93045, 1, ds("Uthek's Staff", 42.28, 82.15),
        "Take Uthek's staff from the stand by the pond and use it to combine it with the Draenethyst Crystal.", "Uthek's Draenethyst Staff"),
      B.withItem(256061, B.objectivePart(93045, 2, ds("Accursed Skull", 42.48, 82.05),
        "Use the charged staff at the skull beside the ritual site.", "Dispel the Accursed Skull")),
      finish(93045, nerlokh), accept(93058, nerlokh), accept(93062, nerlokh),
      objective(93058, sh(nil, 46.37, 30.29), "Open the shackles on five Gelkis captives east of Nerlokh.", "5 Gelkis Captive rescued"),
      B.withItem(258661, objective(93062, sh(nil, 46.37, 30.29),
        "Use the staff on the skeletal arms sticking out of the ground. Be ready for an ambush.", "8 Haggard Bones laid to rest")),
      finish(93058, nerlokh), finish(93062, nerlokh), accept(93122, nerlokh),
      B.objectivePart(93122, 1, sh(nil, 60.72, 52.26), "Approach the Magram Front in eastern Shen'dralas.", "Investigate the Magram Front"),
      B.objectivePart(93122, 2, sh(nil, 34.64, 75.81), "Visit the Outcast Hideaway to the south-west.", "Investigate the Outcast Hideaway"),
      accept(93125, sh("Rokren", 34.2, 77.9), "Rokren is a captive inside a tent in the hideaway. If he isn't there, wait for him to come back."),
      objective(93125, sh(nil, 48.6, 47.6), "Follow Rokren out of the hideaway and keep the outcasts off him until he is clear.",
        "Rokren escorted"),
      finish(93122, nerlokh), finish(93125, nerlokh), accept(93128, nerlokh),
      objective(93128, ds("Khan Jehn", 66.39, 80.08), "Return to Desolace and defeat Khan Jehn near the large tent in the Magram village.", "Khan Jehn"),
      finish(93128, uthek),
    }
  end
  local gelkisSources = {
    "https://www.wowhead.com/forever/quest=1370/stealing-supplies",
    "https://www.wowhead.com/forever/quest=1373/ongeku",
    "https://db.icy-veins.com/wow-forever/quests/93044",
    "https://www.wowhead.com/forever/quest=93128/khan-jehn",
    "https://foreverdb.net/quest/93125",
  }

  local steps = gelkisSteps(
    "Fly to Ratchet and take the ship to Booty Bay. If you are already in the Eastern Kingdoms, travel to Stoneard instead.",
    "After getting the shard, return to Booty Bay and take the ship to Ratchet, then fly to Shadowprey Village.")
  for _, step in ipairs(steps) do step.ifDone = 1368 end
  table.insert(steps, 1, action("note", nil, "Finish Gelkis Alliance with Uthek in Desolace first.",
    { unlessDone = 1368, name = "Gelkis Alliance" }))
  local id = "desolace-gelkis"
  H.alternate(id, "Gelkis Village and the Valley of Bones", M.desolace, 37, 45, gelkisSources,
    { "swamp-41", "desolace-41" }, steps).manual = true
  suggest(Q.HORDE, "desolace-34", id)
  suggest(Q.HORDE, "swamp-41", id)

  -- The Alliance comes in through Raid on the Kolkar; Stealing Supplies follows either raid.
  B.quest[1370].chain = { 1384 }
  local kolkar = ds(nil, 72.3, 45.0)
  local alliance = {
    accept(1384, uthek, "Uthek wants proof you will fight the Kolkar."),
    action("goto", kolkar, "Ride east across Desolace to the Kolkar village."),
    objective(1384, kolkar, "Kill Kolkar centaurs in their village in eastern Desolace for Crude Charms.", "10 Crude Charm"),
    action("goto", ds(nil, 40.0, 79.0), "Ride back west to the Gelkis village."),
    finish(1384, uthek),
  }
  for _, step in ipairs(gelkisSteps(
    "Fly to Ratchet and take the ship to Booty Bay, then travel north through Stranglethorn and Duskwood to the Swamp of Sorrows.",
    "After getting the shard, return to Booty Bay and take the ship to Ratchet, then fly to Nijel's Point.")) do
    alliance[#alliance + 1] = step
  end
  for _, step in ipairs(alliance) do step.ifDone = 1382 end
  table.insert(alliance, 1, action("note", nil, "Finish Strange Alliance with Uthek in Desolace first: the Gelkis must be Friendly.",
    { unlessDone = 1382, name = "Strange Alliance" }))
  B.section(id, "Gelkis Village and the Valley of Bones", M.desolace, 37, 45, gelkisSources, alliance,
    { alternate = true, manual = true, suggest = { "desolace-40", "shendralas" } })
  suggest(Q.ALLIANCE, "desolace-35", id)
  suggest(Q.ALLIANCE, "desolace-40", id)
end

-- A single self-contained loop after Collie unlocks the pylons.
do
  local ug = on.ungoro
  local collie = ug("J.D. Collie", 41.92, 2.70)
  q(4284, "Crystals of Power", 53, 47)
  local id = "ungoro-pylons"
  H.alternate(id, "Un'Goro: J.D. Collie and the Three Pylons", M.ungoro, 53, 59, {
    "https://www.wowhead.com/forever/quest=4284/crystals-of-power",
    "https://questing.wiki/wow-forever/quests/4284/",
  }, { "ungoro-alt", "winterspring-55" }, {
    accept(4284, collie, "Find J.D. Collie in the cave at Marshal's Refuge."),
    objective(4284, ug(nil, 64.0, 54.0), "Gather the four colors of Power Crystals from ground spawns around the crater. Collect them while doing other Un'Goro quests if you are still short.",
      "7 Red Power Crystal", "7 Yellow Power Crystal", "7 Green Power Crystal", "7 Blue Power Crystal"),
    finish(4284, collie),
    accept(4285, collie), accept(4287, collie), accept(4288, collie),
    objective(4285, ug("Northern Crystal Pylon", 56.52, 12.54), "Follow the cliffs east from Marshal's Refuge and examine the Northern Crystal Pylon.",
      "Northern Pylon"),
    objective(4287, ug("Eastern Crystal Pylon", 77.16, 49.98), "Follow the outside of the crater south and examine the Eastern Crystal Pylon.",
      "Eastern Pylon"),
    objective(4288, ug("Western Crystal Pylon", 23.86, 59.19), "Swing around Fire Plume Ridge. Examine the Western Crystal Pylon at the crater's west edge.",
      "Western Pylon"),
    finish(4285, collie), finish(4287, collie), finish(4288, collie),
    accept(4321, collie), finish(4321, collie, "Wait for Collie to finish her reading, then speak to her again."),
  }).manual = true
  suggest(Q.HORDE, "ungoro-54", id)
  suggest(Q.HORDE, "ungoro-alt", id)
end
