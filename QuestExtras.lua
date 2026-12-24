-- Quests and guides added after the bands, class, dungeon and holiday files were written, placed
-- into both factions' routes by the step they follow (insert below): the first-mount guide of every
-- race, Forever side quests the bands passed by without taking, and the Alliance shaman's weapon
-- chain. Loads before QuestWhereData.lua and QuestClassData.lua (which takes `build` away).
-- Positions come from the Forever quest database and pins players recorded; the wording is our own.
-- What was compared and what was left out: tools/audits/2026-12-24-reference-1.6.37902.md.
local B = LevelingCodexQuests.build
local M, at, on = B.maps, B.at, B.on
local accept, finish, goal, part, action = B.accept, B.finish, B.objectiveAt, B.objectivePart, B.action
local withItem, with, along, optional = B.withItem, B.with, B.along, B.optional

-- Registers a quest unless an earlier file has.
local function need(id, ...)
  if not B.quest[id] then B.q(id, ...) end
end

-- Puts steps right after a section's first step of that kind and quest (or before it).
local function insert(faction, sectionId, kind, quest, steps, before)
  for _, section in ipairs(LevelingCodexQuests[faction].sections) do
    if section.id == sectionId then
      for index, step in ipairs(section.steps) do
        if step.type == kind and step.quest == quest then
          if before then index = index - 1 end
          for n, new in ipairs(steps) do table.insert(section.steps, index + n, new) end
          return
        end
      end
      error("extras: no " .. kind .. " " .. quest .. " in " .. sectionId)
    end
  end
  error("extras: no section " .. sectionId)
end
local function alliance(...) insert("ALLIANCE", ...) end
local function horde(...) insert("HORDE", ...) end

-- Adds quests to work on during an existing objective step.
local function also(faction, sectionId, quest, ...)
  for _, section in ipairs(LevelingCodexQuests[faction].sections) do
    if section.id == sectionId then
      for _, step in ipairs(section.steps) do
        if step.type == "complete" and step.quest == quest then
          step.also = step.also or {}
          for _, id in ipairs({ ... }) do step.also[#step.also + 1] = id end
          return
        end
      end
    end
  end
  error("extras: no objective of " .. quest .. " in " .. sectionId)
end

-- Your first mount -----------------------------------------------------------------------------
-- Forever gives every race two quests at 40: learn Apprentice Riding, then look over the vendor's
-- mounts and keep one.
do
  local darnassus, zephras = M.darnassus, M.zephras
  local function mounts(race, factions, map, learn, choose, trainer, vendor, look, points, title, where, city)
    need(learn, "Learning to Ride", 40, 40, nil, true)
    need(choose, title, 40, 40, learn, true)
    trainer, vendor = at(trainer[1], trainer[2], trainer[3], map), at(vendor[1], vendor[2], vendor[3], map)
    local id = "first-mount-" .. race:lower()
    for _, faction in ipairs(factions) do
      local sections = LevelingCodexQuests[faction].sections
      sections[#sections + 1] = { id = id, title = "Your First Mount", zone = map, levels = { 40, 60 }, minimum = 40,
        side = true, category = "special", start = race, verified = false,
        reward = "Your first mount",
        sources = { "https://foreverdb.net/quest/" .. learn, "https://foreverdb.net/quest/" .. choose },
        steps = {
          accept(learn, trainer, where .. " Your race's riding quest starts here at level 40, and it ends with a mount you don't pay for."),
          goal(learn, trainer, "Learn Apprentice Riding from " .. trainer.name .. ". It costs up to about 100 gold, less the better you stand with "
            .. city .. ".", "Apprentice Riding"),
          finish(learn, vendor, "Tell " .. vendor.name .. ", a few steps away, that you can ride."),
          accept(choose, vendor),
          with({ points = points }, goal(choose, at(nil, points[1][1], points[1][2], map), look, "Look at each mount")),
          finish(choose, vendor, "Go back to " .. vendor.name .. " and choose the mount you want to keep. You only get one, so pick the colour you like best."),
        } }
    end
    return id
  end

  local A, H = { "ALLIANCE" }, { "HORDE" }
  mounts("HUMAN", A, M.elwynn, 97170, 97045, { "Randal Hunter", 84.3, 65.0 }, { "Katie Hunter", 84.1, 65.4 },
    "Look at the pinto and the brown horse outside, then the chestnut mare inside the stable.",
    { { 83.99, 64.84 }, { 84.26, 64.51 }, { 84.73, 64.75 } }, "Your First Horse",
    "Go to the Eastvale Logging Camp in eastern Elwynn Forest.", "Stormwind")
  mounts("DWARF", A, M.dunMorogh, 97018, 97017, { "Ultham Ironhorn", 63.9, 50.2 }, { "Veron Amberstill", 63.5, 50.6 },
    "Look at the white, brown and gray rams in the pens.",
    { { 63.98, 50.5 }, { 64.1, 50.2 }, { 64.3, 50.2 } }, "Your First Riding Ram",
    "Go to Amberstill Ranch in Dun Morogh, east of Ironforge's gate on the road to Loch Modan.", "Ironforge")
  mounts("GNOME", A, M.dunMorogh, 97188, 97046, { "Binjy Featherwhistle", 49.2, 48.1 }, { "Milli Featherwhistle", 49.1, 48.0 },
    "Look at the four mechanostriders parked beside the workshop.",
    { { 49.0, 48.1 }, { 49.1, 48.2 }, { 49.2, 48.25 } }, "Your First Mechanostrider",
    "Go to Steelgrill's Depot in Dun Morogh, down the road from Ironforge's gate.", "Gnomeregan")
  mounts("NIGHTELF", A, darnassus, 97074, 95511, { "Jartsam", 38.4, 16.0 }, { "Lelanai", 38.0, 15.5 },
    "Look at the four sabers resting around the terrace.",
    { { 38.7, 15.2 }, { 38.9, 15.3 }, { 39.1, 15.5 }, { 39.2, 15.8 } }, "Your First Feline Friend",
    "Go to the Cenarion Enclave in the north-west of Darnassus.", "Darnassus")
  mounts("SKYBORNE", { "ALLIANCE", "HORDE" }, zephras, 97205, 96996, { "Genn Fairweather", 53.8, 81.3 }, { "Genn Fairweather", 53.8, 81.3 },
    "Look at the galestriders standing beside Genn.",
    { { 53.6, 81.4 }, { 53.7, 81.4 } }, "Your First Riding Galestrider",
    "Go back to Zephras Isle, to the south of the island.", "your people")
  mounts("ORC", H, M.orgrimmar, 97194, 96994, { "Kildar", 69.2, 13.4 }, { "Ogunaro Wolfrunner", 69.3, 12.5 },
    "Look at the wolves tied up around the lodge.",
    { { 69.6, 12.5 }, { 69.6, 12.0 }, { 69.9, 11.6 }, { 69.5, 12.9 } }, "Your First Riding Wolf",
    "Go to the north end of the Valley of Honor in Orgrimmar.", "Orgrimmar")
  mounts("TROLL", H, M.durotar, 97200, 96989, { "Xar'Ti", 55.2, 75.5 }, { "Zjolnir", 55.2, 75.6 },
    "Look at the raptors standing beside Zjolnir.",
    { { 55.2, 75.3 }, { 55.2, 75.5 }, { 55.2, 75.8 } }, "Your First Riding Raptor",
    "Go to Sen'jin Village on the coast of southern Durotar.", "the Darkspear Trolls")
  mounts("TAUREN", H, M.mulgore, 97204, 96982, { "Kar Stormsinger", 46.8, 61.9 }, { "Harb Clawhoof", 46.7, 62.0 },
    "Look at the kodos standing beside Harb.",
    { { 46.8, 62.0 }, { 46.9, 62.0 } }, "Your First Riding Kodo",
    "Go to Bloodhoof Village in Mulgore.", "Thunder Bluff")
  mounts("SCOURGE", H, M.tirisfal, 97203, 96997, { "Velma Warnam", 60.1, 52.5 }, { "Zachariah Post", 59.9, 52.6 },
    "Look at the skeletal horses standing beside Zachariah.",
    { { 60.0, 52.7 }, { 59.9, 52.9 }, { 59.8, 52.5 }, { 59.9, 52.3 } }, "A Steed in Death as They Were in Life",
    "Go to Brill in Tirisfal Glades.", "the Undercity")

  -- Undead paladins call a warhorse instead of paying for a mount.
  need(97022, "Report to Danitha", 40, 40, nil, true, "PALADIN")
  need(94971, "A Paladin's Steed", 40, 40, 97022, true, "PALADIN")
  local danitha = at("Danitha Morr", 22.1, 44.7, M.tirisfal)
  B.hordeSide({ id = "paladin-steed-horde", title = "Paladin: A Paladin's Steed", zone = M.tirisfal, levels = { 40, 60 },
    minimum = 40, class = "PALADIN", start = "SCOURGE", reward = "Summon Warhorse",
    sources = { "https://foreverdb.net/quest/97022", "https://foreverdb.net/quest/94971" },
    steps = {
      accept(97022, at("Garen Largo", 47.5, 14.9, M.undercity), "Garen Largo, in the north of the Undercity, sends paladins to Danitha at level 40."),
      finish(97022, danitha, "Ride west across Tirisfal to Bandarion Keep. Danitha Morr is upstairs."),
      accept(94971, danitha),
      goal(94971, danitha, "Learn to summon your warhorse from Danitha.", "Summon Warhorse"),
      finish(94971, danitha),
    } })

  -- The level 40 stops name the guide of your race.
  local function offer(race, text)
    return B.only(B.withGuide("first-mount-" .. race:lower(), action("note", nil, text, { name = "Riding at 40" })), { race = race })
  end
  local cost = " Learning to ride costs up to about 100 gold and the mount itself is free, so come back later if your purse is still too light."
  alliance("dustwallow-40", "accept", 1260, {
    offer("HUMAN", "Your first mount waits at the Eastvale Logging Camp in Elwynn Forest, a short ride east of Stormwind." .. cost),
    offer("DWARF", "Your first mount waits at Amberstill Ranch in Dun Morogh, east of Ironforge." .. cost),
    offer("GNOME", "Your first mount waits at Steelgrill's Depot in Dun Morogh, below Ironforge's gate." .. cost),
    offer("NIGHTELF", "Your first mount waits in the Cenarion Enclave in Darnassus." .. cost),
    offer("SKYBORNE", "Your first mount waits with Genn Fairweather on Zephras Isle." .. cost),
  }, true)
  for _, section in ipairs(LevelingCodexQuests.HORDE.sections) do
    if section.id == "stv-40" then
      for index, step in ipairs(section.steps) do
        if step.name == "Riding at 40" then table.remove(section.steps, index) break end
      end
    end
  end
  horde("stv-40", "accept", 2981, {
    offer("ORC", "Your first mount waits at the north end of the Valley of Honor, right here in Orgrimmar." .. cost),
    offer("TROLL", "Your first mount waits in Sen'jin Village, south of Orgrimmar in Durotar." .. cost),
    offer("TAUREN", "Your first mount waits in Bloodhoof Village in Mulgore. You pass Thunder Bluff at 42." .. cost),
    offer("SCOURGE", "Your first mount waits in Brill, outside the Undercity. Paladins get a warhorse from their own quest instead." .. cost),
    offer("SKYBORNE", "Your first mount waits with Genn Fairweather on Zephras Isle." .. cost),
  })
end

-- Both factions --------------------------------------------------------------------------------
do
  -- The Old Key, on the mountain east of Camp Mojache.
  need(95599, "The Old Key", 42, 35, nil, true)
  local crate = on.feralas("Old Crate", 76.6, 47.98)
  local function oldKey(way)
    return {
      action("collect", crate, way .. " Take the path up at 75, 51 and open the Old Crate on the mountain for the Old Key.",
        { item = 221497, count = 1, name = "Old Key", forQuest = 95599, path = { { 75.39, 51.4 } } }),
      withItem(221497, accept(95599, nil, "Use the Old Key to start its quest.")),
      finish(95599, on.feralas("Old Chest", 79.22, 49.44),
        "The Old Chest lies under water to the east. Heal up before you open it: three level 41 enemies attack when you do."),
    }
  end
  horde("feralas-43", "accept", 7731, oldKey("On the way south from Camp Mojache, look for the climb east of the road."))
  alliance("feralas-44", "accept", 2972, oldKey("The mountain rises just south-east of the Horde's Camp Mojache, so give its guards a wide berth."))

  -- Venture Co. thieves: Tokal's bird-thief job, from Booty Bay to the Arathi coast.
  need(79242, "No Honor Among Thieves", 40, 30, 79236, true)
  B.quest[79242].optional = true
  local tokal = on.stv("Tokal", 26.98, 77.29)
  local nixxrax = on.stv("Nixxrax Fillamug", 27.04, 77.17)
  local bibbly = on.desolace("Bibbly F'utzbuckle", 62.33, 38.99)
  local cache = on.arathi("Illari's Loot Cache", 94.0, 69.5)
  local theft = "If you took Tokal's job, ride to the far east coast of Arathi. Illari Duskfeather hides at 93.8, 71.4: deal with the thief, then open the loot cache just north."
  local take = "Tokal points you to Illari Duskfeather on the east coast of Arathi Highlands."
  alliance("stv-36", "turnin", 79236, { accept(79242, tokal, take) })
  alliance("arathi-39", "complete", 691, { finish(79242, cache, theft) })
  -- The Horde's quest log is full on the way from Desolace to Stranglethorn, so there it is a guide.
  local sections = LevelingCodexQuests.HORDE.sections
  local thieves = { id = "highway-robbery", title = "Highway Robbery", zone = M.desolace, levels = { 37, 45 }, minimum = 30,
    side = true, category = "special", verified = false, sources = { "https://foreverdb.net/quest/79229", "https://foreverdb.net/quest/79242" },
    steps = {
      accept(79229, on.desolace("Extinguished Campfire", 47.52, 54.61), "Look at the cold campfire just west of the Kodo Graveyard in Desolace."),
      finish(79229, bibbly), accept(79235, bibbly, "Bibbly's lead goes to Tokal in Booty Bay."),
      finish(79235, tokal), accept(79236, tokal, "Tokal wants a Cherry Grog before saying more."),
      action("buy", nixxrax, "Buy one Cherry Grog from Nixxrax at the bar.", { item = 4600, count = 1, ifOnQuest = 79236, name = "Cherry Grog" }),
      finish(79236, tokal), accept(79242, tokal, take),
      finish(79242, cache, "Ride to the far east coast of Arathi. Illari Duskfeather hides at 93.8, 71.4: deal with the thief, then open the loot cache just north."),
    } }
  for _, step in ipairs(thieves.steps) do step.optional = nil end
  sections[#sections + 1] = thieves

  -- Azshara: Korsa's demons, on the hills north of the Legashi satyrs.
  need(86792, "Thinning Their Forces", 54, 47, nil, true)
  local korsa = on.azshara("Korsa", 63.0, 21.5)
  local function forces()
    return {
      accept(86792, korsa, "Korsa stands on the hillside just east of the Legashi camps and wants the demons to the north thinned."),
      with({ points = { { 60.5, 17.5 }, { 63.0, 16.5 }, { 66.0, 17.0 } } }, goal(86792, on.azshara(nil, 63.0, 16.5),
        "Kill Hellraisers, Soulstealers and two Blackguards on the hills north of Korsa.", "Demons slain")),
      finish(86792, korsa),
    }
  end
  horde("azshara-52", "complete", 86746, forces())
  alliance("azshara-53", "complete", 86746, forces())

  -- Tidefury Cove in Dustwallow: three jobs from the goblins at the edge of the dragon swamp.
  need(98231, "Active Ingredient", 44, 39, nil, true)
  need(98205, "Whelps are the Worst!", 44, 39, nil, true)
  need(98215, "Dragon Scales, Post Burnt Tails", 44, 39, nil, true)
  local gizzix = on.dustwallow("Gizzix Grimegurgle", 40.97, 75.67)
  local drazzit = on.dustwallow("Drazzit Dripvalve", 41.01, 75.73)
  local function goblins(dragons)
    return {
      accept(98231, gizzix, "Ride south-west to the goblins' camp. Gizzix Grimegurgle pays for Wyrmtail."),
      accept(98205, drazzit, "Drazzit Dripvalve, beside Gizzix, wants the Searing dragonkin around the camp thinned."),
      accept(98215, drazzit, "Take Drazzit's second job too: the scales lie where the whelps are."),
      with({ points = { { 41.7, 75.3 }, { 42.1, 70.8 }, { 45.1, 73.7 } } }, along(goal(98205, on.dustwallow(nil, 42.1, 70.8),
        "Kill 8 Searing Hatchlings and 8 Searing Whelps around the camp, and pick up every Shed Dark Dragonscale you see on the ground.",
        "Hatchlings and whelps"), 98215, 98231, dragons)),
      with({ points = { { 44.6, 72.0 }, { 47.4, 75.7 } } }, along(goal(98231, on.dustwallow(nil, 47.4, 75.7),
        "Pull 10 Wyrmtail out of the ground. They look like green balls of roots.", "10 Wyrmtail"), 98205, 98215, dragons)),
    }
  end
  local function goblinsDone()
    return {
      with({ points = { { 41.7, 75.3 }, { 42.1, 70.8 } } }, goal(98215, on.dustwallow(nil, 41.7, 75.3),
        "Pick up the rest of the 20 Shed Dark Dragonscales on the way back to the camp.", "20 Shed Dark Dragonscale")),
      finish(98231, gizzix), finish(98205, drazzit), finish(98215, drazzit),
    }
  end
  for _, id in ipairs({ "dustwallow-40" }) do
    horde(id, "complete", 1169, goblins(1169), true)
    horde(id, "complete", 1169, goblinsDone())
  end
  local all = goblins()
  for _, step in ipairs(goblinsDone()) do all[#all + 1] = step end
  alliance("tanaris-43", "turnin", 625, all, true)
end

-- Alliance -------------------------------------------------------------------------------------
do
  local rg = on.riverglades
  local tessa, gray, zizplink = rg("Tessa Dawnbright", 63.8, 82.2), rg("Gray Dawnbright", 78.85, 54.23), rg("Innkeeper Zizplink", 78.8, 54.0)
  local friz, cornelius = rg("Friz Frazzlespark", 77.0, 52.8), rg("Watcher Cornelius", 59.4, 63.8)
  need(95961, "Stepped Out", 40, 36, 95913, true)
  need(95957, "Drink Up!", 40, 36, nil, true)
  B.quest[95957].ifDone = 95988
  need(95975, "Her World", 41, 36, 95957, true)
  need(95219, "From Port to Port", 41, 40, nil, true)
  need(95329, "Out in the Field", 40, 36, nil, true)
  B.quest[95219].optional = true

  alliance("riverglades-shroud", "turnin", 94877, {
    accept(95329, rg("Demar Brant", 66.6, 81.0), "Demar has a delivery for Watcher Cornelius at Terral's Watch. You ride past there after the port."),
  })
  alliance("riverglades-shroud", "turnin", 95913, {
    accept(95961, tessa, "Tessa's brother Gray is at the inn in Powderfuse Port, where you go soon."),
  })
  alliance("riverglades-shroud", "accept", 95288, {
    finish(95961, gray, "Gray Dawnbright sits inside the inn at Powderfuse Port."),
    accept(95957, zizplink, "Innkeeper Zizplink has a drink for Gray once you have brought the makings of Goes Down Smooth."),
    finish(95957, gray, "Carry the drink across the room to Gray."),
    accept(95975, gray, "Gray wants wildflowers taken home to Tessa. Pick any yellow flowers you ride past from now on."),
  })
  alliance("riverglades-shroud", "turnin", 95294, {
    accept(95219, friz, "Friz has a cask for Mardrack Greenwell in Feathermoon Stronghold. The Feralas chapter starts there."),
  })
  alliance("riverglades-shroud", "turnin", 95267, {
    with({ points = { { 70.4, 58.0 }, { 65.9, 53.2 }, { 65.1, 55.0 } } }, goal(95975, rg(nil, 70.4, 58.0),
      "Ride west out of the port and pick 20 Wildflowers, the yellow ones in the grass.", "20 Wildflower")),
    withItem(281229, goal(96084, rg(nil, 62.0, 56.5), "On the ride back, use Rowland's vial at the stream north of Terral's Watch.", "Water Sample")),
    finish(95329, cornelius, "Watcher Cornelius is at Terral's Watch, on your way back to Farholde."),
    finish(95975, tessa, "Bring Tessa the wildflowers in Farholde."),
  })
  alliance("feralas-44", "accept", 2821, {
    finish(95219, on.feralas("Mardrack Greenwell", 31.0, 43.2), "If you carry Friz's cask, Mardrack Greenwell takes it inside the inn at Feathermoon Stronghold."),
  }, true)

  need(97536, "Gnomish Garbage", 45, 40, nil, true)
  local jhordy = on.tanaris("Jhordy Lapforge", 52.3, 26.9)
  alliance("tanaris-43", "turnin", 2864, {
    accept(97536, jhordy, "Jhordy Lapforge, in the same row of workshops, needs radioactive refuse dumped outside the town."),
    withItem(278194, with({ points = { { 50.88, 24.74 }, { 51.13, 22.58 }, { 51.27, 21.1 } } }, goal(97536, on.tanaris(nil, 50.88, 24.74),
      "Leave by the north gate and use the Crate of Radioactive Refuse at five dump spots along the sand north of the wall.", "Refuse dumped"))),
    finish(97536, jhordy),
  })

  -- Shaman: the weapon chain that follows Call of Air (the Horde's is in QuestHordeClass3060.lua).
  local shaman = "SHAMAN"
  local veyric = on.arathi("Veyric Thunderhame", 59.83, 27.59)
  local climb = "Climb the hill from 60.4, 35.8 and follow the track north to Veyric, beside the runic stone at the top."
  local function hill(step) return with({ path = { { 60.37, 35.75 }, { 60.61, 30.5 } } }, step) end
  need(96264, "Elemental Aid", 33, 30, nil, true, shaman)
  B.quest[96264].ifDone = 94789
  need(79358, "Storm, Earth, and Fire", 38, 30, 96264, true, shaman)
  need(96135, "Heed My Call", 40, 30, 79358, true, shaman)
  need(96016, "The Tempest's Weapons", 40, 30, 96135, true, shaman)
  local route = LevelingCodexQuests.ALLIANCE
  route.sections[#route.sections + 1] = { id = "shaman-tempests-weapons", title = "Shaman: The Tempest's Weapons",
    zone = M.arathi, levels = { 35, 40 }, minimum = 30, class = shaman, side = true, verified = false,
    sources = { "https://foreverdb.net/quest/96264", "https://foreverdb.net/quest/79358", "https://foreverdb.net/quest/96135" },
    steps = {
      hill(accept(96264, veyric, climb .. " Once you have your Air Totem, he sends you to the end of Razorfen Kraul, so plan a group.")),
      B.withGuide("dungeon-razorfen-kraul", goal(96264, at("Razorfen Kraul approach", 42.9, 90.2, M.barrens),
        "Travel to Razorfen Kraul at the southern end of the Barrens. Defeat Charlga Razorflank at the end and loot the Tattered Note.", "Tattered Note")),
      hill(finish(96264, veyric, "Take the note back to Arathi. " .. climb)),
      accept(79358, veyric, "The four kinds of Twisted Totem only drop while you have this quest, in four zones."),
      part(79358, 3, on.badlands(nil, 66.23, 23.33),
        "Kill Dustbelcher ogres in the north-east of the Badlands for 5 Twisted Fire Totems. The Stonevault troggs in the south (50, 70) drop them too.",
        "5 Twisted Fire Totem"),
      part(79358, 2, on.swamp(nil, 56.03, 27.42),
        "Ride into the Swamp of Sorrows and kill Lost Ones around their huts in the north for 5 Twisted Earth Totems.", "5 Twisted Earth Totem"),
      part(79358, 1, on.dustwallow(nil, 57.17, 21.3),
        "Sail to Theramore and ride up the coast to the Mirefin murlocs in the north-east of Dustwallow Marsh for 5 Twisted Water Totems.",
        "5 Twisted Water Totem"),
      with({ path = { { 38.45, 61.15 } } }, part(79358, 4, on.desolace(nil, 33.7, 54.52),
        "Travel to Desolace and kill the Maraudine centaurs in the west for 5 Twisted Air Totems.", "5 Twisted Air Totem")),
      hill(finish(79358, veyric, "Return to Arathi. " .. climb)),
      accept(96135, veyric, "The next part ends in a fight with an elite quilboar and the elite Ravaging Tempest. Bring friends."),
      withItem(268582, goal(96135, on.needles("Ravaging Tempest", 36.54, 38.98),
        "Go to the summoning circle on the canyon floor of Thousand Needles, west of Freewind Post. Use the Corrupted Totems beside it, defeat what comes, and loot the Eye of the Tempest.",
        "Eye of the Tempest")),
      hill(finish(96135, veyric, "Bring the Eye back to Arathi. " .. climb)),
      accept(96016, veyric, "Veyric sends you to Bath'rah the Windwatcher, who makes the weapon."),
      finish(96016, on.alterac("Bath'rah the Windwatcher", 80.49, 66.92),
        "Bath'rah lives on the east side of the Alterac Mountains, above the river. Choose the weapon that suits you."),
    } }
end

-- Horde ----------------------------------------------------------------------------------------
do
  need(6541, "Report to Kadrak", 19, 17)
  horde("camp-taurajo", "turnin", 906, {
    accept(6541, at("Thork", 51.5, 30.87, M.barrens), "Thork also has a report for Kadrak at Mor'shan Rampart, which you pass on the way into Ashenvale."),
  })
  horde("ashenvale-splintertree", "turnin", 3513, {
    finish(6541, at("Kadrak", 48.12, 5.42, M.barrens), "Ride north from the Crossroads to Mor'shan Rampart. Kadrak is in the watch tower beside the gate."),
  }, true)

  -- Desolace: satyrs on the way back to Shadowprey Village.
  need(97265, "Hate the Hatefury", 33, 30, nil, true)
  local akarai = on.desolace("Aka'rai", 25.3, 67.1)
  horde("desolace-34", "accept", 5381, { accept(97265, akarai, "Aka'rai, inside the lodge at Shadowprey Village, wants the Hatefury satyrs in the north-east cut down.") })
  horde("desolace-34", "turnin", 5501, {
    with({ points = { { 74.9, 24.7 }, { 74.9, 28.7 }, { 72.6, 23.3 }, { 72.8, 17.6 } } }, goal(97265, on.desolace(nil, 74.9, 24.7),
      "Ride north-east to Sargeron and kill two of each kind of Hatefury satyr: rogues, tricksters, felsworn, shadowstalkers and hellcallers.",
      "Two of each Hatefury satyr")),
  })
  horde("desolace-34", "turnin", 5381, { finish(97265, akarai, "Aka'rai is inside the lodge.") }, true)

  -- Swamp of Sorrows: the Lost Ones stand where the crystals are.
  local karana = on.swamp("Karana", 25.9, 32.5)
  horde("swamp-41", "accept", 93430, { accept(93429, karana, "Karana walks around the draenei camp and wants 10 Lost Ones killed. They stand around the crystals you need anyway.") })
  horde("swamp-41", "complete", 1389, { goal(93429, on.swamp(nil, 61.57, 23.35), "Finish the 10 Lost Ones before you leave the huts.", "10 Lost Ones") })
  also("HORDE", "swamp-41", 1389, 93429)
  horde("swamp-41", "turnin", 93430, { finish(93429, karana) }, true)

  -- Booty Bay to Powderfuse Port.
  local lozgil, ruzzgot = on.stv("Wharfmaster Lozgil", 26.35, 73.56), on.stv("Caravaneer Ruzzgot", 27.4, 74.1)
  local ledger = on.stv("Venture Co. Ledger", 42.77, 18.54)
  local rg = on.riverglades
  -- Tanaris.
  need(97534, "Gritty Business", 45, 40, nil, true)
  local quinn = on.tanaris("Quinn", 51.2, 27.9)
  horde("tanaris-41", "accept", 1707, {
    accept(97534, quinn, "Quinn, on the west side of Gadgetzan, wants the sand cleared out of town."),
    with({ points = { { 51.6, 28.6 }, { 52.4, 27.6 }, { 53.3, 29.1 } } }, goal(97534, on.tanaris(nil, 52.4, 28.2),
      "Clear 7 piles of Desert Debris inside the town walls.", "7 Desert Debris")),
    finish(97534, quinn),
  })
  local bilgewhizzle = on.tanaris("Security Chief Bilgewhizzle", 67.06, 23.89)
  horde("tanaris-46", "accept", 8366, { accept(97530, bilgewhizzle, "Take the Security Chief's bounty on the Dunemaul ogres too: you hunt them on this loop.") })
  horde("tanaris-46", "complete", 5863, {
    goal(97530, on.tanaris(nil, 40.4, 54.8), "Keep killing Dunemaul ogres until one drops the Brilliantly Polished Bangle. Any of them can.", "Brilliantly Polished Bangle"),
  })
  also("HORDE", "tanaris-46", 5863, 97530)
  horde("tanaris-46", "turnin", 8366, { finish(97530, bilgewhizzle) })

  -- Un'Goro: the ravasaurs' scale, as on the Alliance route.
  local torwa = on.ungoro("Torwa Pathfinder", 71.64, 75.96)
  horde("feralas-49", "complete", 4291, {
    withItem(280459, accept(87494, nil, "If a ravasaur dropped a Crystal Infused Scale, use it.")),
  })
  horde("feralas-49", "turnin", 4291, { finish(87494, torwa) })

  -- The Hinterlands: Ti'ik, west of the green pyramid you visit for Oran's bottles.
  need(98203, "Witch Doctor Ti'ik", 49, 45, nil, true)
  local qujo = on.hinterlands("Qujo", 77.9, 77.9)
  horde("hinterlands-48", "turnin", 7816, { accept(98203, qujo, "Qujo, a short walk up from the beach at Revantusk Village, wants the head of Witch Doctor Ti'ik.") })
  horde("hinterlands-48", "complete", 2934, {
    goal(98203, on.hinterlands("Witch Doctor Ti'ik", 24.6, 65.5), "Ti'ik hides in a small cave in the hills to the west. Kill the witch doctor and take the head.", "Ti'ik's Head"),
  }, true)
  horde("hinterlands-48", "turnin", 7849, { finish(98203, qujo) })

  -- Two errands whose hand-ins lie too far from the route to carry (the quest log is full there with
  -- every dungeon planned): short special guides instead.
  local function special(section)
    section.side, section.category, section.verified = true, "special", false
    local sections = LevelingCodexQuests.HORDE.sections
    sections[#sections + 1] = section
  end
  need(97378, "Mirrorscale", 50, 45, nil, true)
  B.quest[97378].ifDone = 1205
  local melor = at("Melor Stonehoof", 61.54, 80.92, M.thunderBluff)
  special({ id = "mirrorscale", title = "Mirrorscale", zone = M.feralas, levels = { 45, 52 }, minimum = 45,
    sources = { "https://foreverdb.net/quest/97378" }, steps = {
      accept(97378, melor, "Once you have brought Melor the tooth of Deadmire, he names his next hunt on Hunter Rise in Thunder Bluff."),
      goal(97378, on.feralas("Mirrorscale", 48.8, 46.2),
        "Fly to Camp Mojache and ride west across Feralas to the cliffs above the coast. Mirrorscale lairs below them, so jump down where there is water under you and take the chimaera's wing.",
        "Mirrorscale's Wing"),
      finish(97378, melor, "Bring the wing back to Melor in Thunder Bluff."),
    } })
  need(97884, "Armory of Sunnyglade", 40, 36, nil, true)
  local mirelle = at("Mirelle Tremayne", 61.6, 28.9, M.undercity)
  special({ id = "armory-of-sunnyglade", title = "Armory of Sunnyglade", zone = M.riverglades, levels = { 38, 46 }, minimum = 36,
    sources = { "https://foreverdb.net/quest/97884" }, steps = {
      accept(97884, mirelle, "Mirelle Tremayne in the Undercity wants a book from the Riverglades. Take this one before you quest around Bolder'ok."),
      with({ path = { { 45.72, 51.17 } } }, goal(97884, rg(nil, 46.95, 49.84),
        "Ride to the ruins of Sunnyglade in the middle of the Riverglades, go down the stairs into the crypt and take the blue book.", "The blue book")),
      finish(97884, mirelle, "Bring the book back to the Undercity."),
    } })
  local shipment = { id = "ruzzgots-shipment", title = "Ruzzgot's Shipment", zone = M.stv, levels = { 41, 48 }, minimum = 40,
    sources = { "https://foreverdb.net/quest/95325", "https://foreverdb.net/quest/95326", "https://foreverdb.net/quest/95327" }, steps = {
      accept(95325, ruzzgot, "Once you have brought Ruzzgot word from Powderfuse Port, ask about the robbed caravan. The thieves are in northern Stranglethorn."),
      finish(95325, ledger, "Ride north to the Venture Co. camp. The ledger is inside the building, at the top of the platform."),
      accept(95326, ledger),
      goal(95326, on.stv("Venture Co. Agent", 43.4, 20.4), "Find the Venture Co. Agent in the building to the south and take back Ruzzgot's Shipment.", "Ruzzgot's Shipment"),
      finish(95326, ruzzgot), accept(95327, ruzzgot),
      optional(accept(97332, lozgil, "If you helped Lozgil by the dock before, take the package for Whizzbuzz too: it goes to the same port.")),
      finish(95327, rg("Friz Frazzlespark", 77.1, 52.9)),
      optional(finish(97332, rg("Wharfmaster Whizzbuzz", 79.5, 52.7))),
    } }
  shipment.steps[1].chain = nil -- its ifDone says the same; the quest before it is on the main route
  special(shipment)
end
