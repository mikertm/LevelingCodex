-- Alliance route, levels 30-40. Source notes: tools/audits/2026-11-10-alliance-30-40.md.
-- Shared 30-60 travel data and helpers live here; QuestData4050.lua and QuestData5060.lua reuse them.
local B = LevelingCodexQuests.build
local route = LevelingCodexQuests.ALLIANCE
local M = B.maps

-- A step for a quest the game locks once another one is turned in (exclusiveTo): skipped after that.
function B.skipOnceDone(step, questID)
  step.unlessDone = questID
  return step
end

-- UiMap IDs and world sizes (yards) from UiMapAssignment in the Forever client reference.
local zones = {
  stv = { 1434, 6381.25, 4254.166, 1 }, arathi = { 1417, 3600, 2400, 1 }, alterac = { 1416, 2800, 1866.667, 1 },
  hillsbrad = { 1424, 3200, 2133.333, 1 }, needles = { 1441, 4400, 2933.333, 2 }, dustwallow = { 1445, 5250, 3500, 2 },
  desolace = { 1443, 4495.833, 2997.917, 2 }, swamp = { 1435, 2293.75, 1529.167, 1 }, badlands = { 1418, 2487.5, 1658.333, 1 },
  tanaris = { 1446, 6900, 4600, 2 }, feralas = { 1444, 6950, 4633.333, 2 }, hinterlands = { 1425, 3850, 2566.667, 1 },
  searing = { 1427, 2231.25, 1487.5, 1 }, blasted = { 1419, 3350, 2233.334, 1 }, steppes = { 1428, 2929.167, 1952.083, 1 },
  wpl = { 1422, 4300, 2866.667, 1 }, epl = { 1423, 4302.084, 2866.667, 1 }, felwood = { 1448, 5750, 3833.333, 2 },
  winterspring = { 1452, 7100, 4733.333, 2 }, azshara = { 1447, 5070.833, 3381.25, 2 }, ungoro = { 1449, 3700, 2466.667, 2 },
  silithus = { 1451, 3483.334, 2322.916, 2 }, moonglade = { 1450, 2308.333, 1539.583, 2 },
  riverglades = { 2548, 4850, 3233.334, 1 }, shendralas = { 2652, 2050, 1366.666, 2 }, hyjal = { 2482, 3472.918, 2314.583, 2 },
  deadwind = { 1430, 2500, 1666.667, 1 }, barrens = { 1413, 10133.333, 6756.25, 2 }, ashenvale = { 1440, 5766.666, 3843.75, 2 },
  stonetalon = { 1442, 4883.333, 3256.25, 2 }, tirisfal = { 1420, 4518.75, 3012.5, 1 }, silverpine = { 1421, 4200, 2800, 1 },
}
for name, z in pairs(zones) do
  M[name] = z[1]
  route.extents[z[1]] = { z[2], z[3] }
  route.flightNetwork[z[1]] = route.flightNetwork[z[1]] or z[4]
end
route.flightNetwork[M.dunMorogh] = route.flightNetwork[M.dunMorogh] or 1
route.flightNetwork[M.elwynn] = route.flightNetwork[M.elwynn] or 1

-- A place on a 30-60 map: B.on.stv("Name", x, y).
B.on = {}
for name, id in pairs(M) do
  B.on[name] = function(npc, x, y) return B.at(npc, x, y, id) end
end

-- One leveling section (a reference chapter's worth of quests in one or two zones).
function B.section(id, title, zone, low, high, sources, steps, extra)
  local section = { id = id, title = title, zone = zone, levels = { low, high }, verified = false,
    sources = sources, steps = steps }
  for key, value in pairs(extra or {}) do section[key] = value end
  route.sections[#route.sections + 1] = section
  return section
end

-- Shown only while its quest is in your log (a quest carried in from another guide).
function B.optional(step)
  step.optional = true
  return step
end

function B.note(step, text)
  step.uncertain = text
  return step
end

-- Boats and roads the arrow uses when no known flight path connects two maps.
-- `seconds` = the wait and the ride, when they differ from most boats' (QuestTravel.lua's BOAT).
function B.road(from, to, waypoint, label, seconds)
  route.roadTo[to] = route.roadTo[to] or {}
  route.roadTo[to][from] = route.roadTo[to][from] or { waypoint = waypoint, label = label, seconds = seconds }
end

do
  local road, on = B.road, B.on
  -- The Theramore ship uses the south pier (5.08, 63.40 on Forever); the north pier is the Southshore and Auberdine ship.
  local menethilPier = on.wetlands(nil, 5.08, 63.40)
  local theramorePier = on.dustwallow(nil, 71.5, 56.3)
  local bootyPier = on.stv(nil, 25.8, 73.1)
  local ratchetPier = B.at(nil, 63.7, 38.6, M.barrens)
  local auberdineSouth = on.darkshore("Thamarian", 32.67, 42.11)
  local stormwindPier = on.stormwind(nil, 21.8, 56.8)
  -- Ships between the continents.
  road(M.wetlands, M.dustwallow, menethilPier, "Take the Theramore ship from Menethil's south pier")
  road(M.dustwallow, M.wetlands, theramorePier, "Take the Menethil ship from the Theramore docks")
  road(M.stv, M.barrens, bootyPier, "Take the Ratchet boat from the Booty Bay docks")
  road(M.barrens, M.stv, ratchetPier, "Take the Booty Bay boat from the Ratchet dock")
  road(M.darkshore, M.stormwind, auberdineSouth, "Take the Stormwind ship from Auberdine's south pier")
  road(M.stormwind, M.dustwallow, stormwindPier, "Take the Auberdine ship, then fly south to Theramore")
  road(M.stormwind, M.darkshore, stormwindPier, "Take the Auberdine ship from Stormwind Harbor")
  -- The Deeprun Tram: a minute's ride, one about every 70 seconds.
  local tram = 120
  local stormwindTram, ironforgeTram = on.stormwind(nil, 69.1, 30.8), on.ironforge(nil, 73.0, 50.2)
  for _, to in ipairs({ M.ironforge, M.dunMorogh, M.lochModan }) do
    road(M.stormwind, to, stormwindTram, "Take the Deeprun Tram to Ironforge", tram)
  end
  for _, to in ipairs({ M.stormwind, M.elwynn, M.westfall, M.redridge, M.duskwood }) do
    road(M.ironforge, to, ironforgeTram, "Take the Deeprun Tram to Stormwind", tram)
  end
  -- The Teldrassil ferry (Rut'theran is reached from Darnassus by its portal only).
  local ruttheranPier, auberdineNorth = on.teldrassil(nil, 54.8, 97.2), on.darkshore(nil, 33.3, 39.8)
  road(M.darkshore, M.teldrassil, auberdineNorth, "Take the Rut'theran ferry from Auberdine's north pier")
  road(M.darkshore, M.darnassus, auberdineNorth, "Take the Rut'theran ferry from Auberdine's north pier")
  road(M.teldrassil, M.darkshore, ruttheranPier, "Take the Auberdine ferry from Rut'theran Village, below Darnassus's portal")
  road(M.darnassus, M.darkshore, ruttheranPier, "Take the portal in the Temple Gardens to Rut'theran Village for the Auberdine ferry")
  -- The skyboat between Dalaran and Zephras Isle (open to every race).
  road(M.alterac, M.zephras, on.alterac(nil, 12.8, 51.2), "Take the skyboat to Zephras Isle from Dalaran's north dock")
  road(M.zephras, M.alterac, on.zephras(nil, 65.9, 83.5), "Take the skyboat to Dalaran from Valanaar's eastern pier")
  -- Overland legs out of the Alliance towns.
  road(M.westfall, M.stv, on.westfall(nil, 68, 63), "Take the east bridge into Duskwood, then follow the south road to Stranglethorn")
  road(M.westfall, M.duskwood, on.westfall(nil, 68, 63), "Take the east bridge into Duskwood")
  road(M.duskwood, M.stv, on.duskwood(nil, 44.7, 87.5), "Follow the road south into Stranglethorn")
  road(M.stv, M.duskwood, on.stv(nil, 40.6, 3.5), "Follow the road north into Duskwood")
  road(M.duskwood, M.deadwind, on.duskwood(nil, 87.7, 41.1), "Take the east road out of Darkshire into Deadwind Pass")
  road(M.deadwind, M.swamp, on.deadwind(nil, 60.5, 41.4), "Follow the road east into the Swamp of Sorrows")
  road(M.duskwood, M.swamp, on.duskwood(nil, 87.7, 41.1), "Take the east road through Deadwind Pass to the Swamp of Sorrows")
  road(M.swamp, M.blasted, on.swamp(nil, 34.2, 66.4), "Take the road south from the Swamp into the Blasted Lands")
  road(M.redridge, M.riverglades, on.redridge(nil, 76.0, 35.5), "Take the hill path east of the cave in Galadell Valley into the Riverglades")
  road(M.swamp, M.riverglades, on.swamp(nil, 72.47, 3.46), "Follow the northeast Swamp shore into the Riverglades")
  road(M.tanaris, M.riverglades, on.tanaris(nil, 68.6, 23.0), "Take the barge from Steamwheedle Port to Powderfuse Port")
  road(M.riverglades, M.tanaris, on.riverglades(nil, 80.6, 54.6), "Take the barge from Powderfuse Port to Steamwheedle Port")
  road(M.wetlands, M.arathi, on.wetlands(nil, 50.2, 13.6), "Cross Thandol Span north into Arathi")
  road(M.arathi, M.wetlands, on.arathi(nil, 43.4, 92.1), "Cross Thandol Span south into the Wetlands")
  road(M.hillsbrad, M.arathi, on.hillsbrad(nil, 87.36, 49.62), "Take the east road out of Hillsbrad into Arathi")
  road(M.arathi, M.hillsbrad, on.arathi(nil, 17.1, 35.3), "Take the west road into Hillsbrad")
  road(M.hillsbrad, M.alterac, on.hillsbrad(nil, 54.6, 40.9), "Climb the north road into the Alterac Mountains")
  road(M.hillsbrad, M.hinterlands, on.hillsbrad(nil, 86.4, 32.0), "Take the northeast pass into the Hinterlands")
  road(M.lochModan, M.badlands, on.lochModan(nil, 47.2, 79.0), "Take the south road out of Loch Modan into the Badlands")
  road(M.redridge, M.steppes, on.redridge(nil, 19.3, 16.4), "Take the north road out of Redridge into the Burning Steppes")
  road(M.barrens, M.needles, B.at(nil, 44.4, 91.5, M.barrens), "Follow the Barrens road south through the Great Lift")
  road(M.barrens, M.dustwallow, B.at(nil, 56.4, 63.6, M.barrens), "Take the east road out of the Barrens into Dustwallow")
  road(M.needles, M.tanaris, on.needles(nil, 75.5, 96.9), "Follow the Shimmering Flats road south into Tanaris")
  road(M.tanaris, M.ungoro, on.tanaris(nil, 27.8, 56.9), "Go west through the ridge path into Un'Goro")
  road(M.ungoro, M.silithus, on.ungoro(nil, 29.5, 22.3), "Take the northwest ramp out of Un'Goro into Silithus")
  road(M.stonetalon, M.desolace, on.stonetalon(nil, 29.2, 90.5), "Take the south road out of Stonetalon into Desolace")
  road(M.desolace, M.feralas, on.desolace(nil, 43.9, 95.6), "Follow the road south out of Desolace into Feralas")
  road(M.feralas, M.desolace, on.feralas(nil, 44.9, 1.6), "Follow the road north into Desolace")
  road(M.ashenvale, M.felwood, on.ashenvale(nil, 55.6, 18.6), "Take the north road out of Ashenvale into Felwood")
  road(M.ashenvale, M.azshara, on.ashenvale(nil, 94.6, 47.8), "Take the east road out of Ashenvale into Azshara")
  road(M.felwood, M.winterspring, on.felwood(nil, 64.6, 8.2), "Go through Timbermaw Hold to Winterspring")
  road(M.hillsbrad, M.wpl, on.hillsbrad(nil, 54.6, 40.9), "Climb through Alterac to the Western Plaguelands")
  road(M.wpl, M.epl, on.wpl(nil, 69.4, 49.6), "Take the east road into the Eastern Plaguelands")
  -- (Tarren Mill and Durnhold lie north of these crossroads: from there Alterac is straight ahead)
  route.roadTo[M.alterac][M.hillsbrad].across, route.roadTo[M.wpl][M.hillsbrad].across = true, true
  -- The ways back.
  road(M.epl, M.wpl, on.epl(nil, 7.2, 60.9), "Ride west along the road into the Western Plaguelands")
  road(M.alterac, M.hillsbrad, on.hillsbrad(nil, 54.6, 40.9), "Ride south out of the Alterac hills into Hillsbrad")
  route.roadTo[M.hillsbrad][M.alterac].across = true
  road(M.blasted, M.swamp, on.blasted(nil, 52.7, 3.1), "Ride north along the road into the Swamp of Sorrows")
  road(M.tanaris, M.needles, on.tanaris(nil, 51.3, 20.3), "Ride north out of Gadgetzan into the Shimmering Flats")
  road(M.ungoro, M.tanaris, on.ungoro(nil, 71.6, 76.0), "Leave Un'Goro by the south-east path into Tanaris")
  road(M.silithus, M.ungoro, on.silithus(nil, 88.9, 24.0), "Take the ramp east of Valor's Rest down into Un'Goro Crater")
  road(M.winterspring, M.felwood, on.winterspring(nil, 27.8, 34.6), "Go back through Timbermaw Hold into Felwood")
  road(M.winterspring, M.moonglade, on.winterspring(nil, 27.8, 34.6), "Go into Timbermaw Hold and take the Moonglade tunnel")
  road(M.felwood, M.moonglade, on.felwood(nil, 64.6, 8.2), "Go through Timbermaw Hold and take the Moonglade tunnel")
  road(M.moonglade, M.felwood, on.moonglade(nil, 35.8, 71.9), "Take the tunnel back through Timbermaw Hold into Felwood")
  road(M.moonglade, M.winterspring, on.moonglade(nil, 35.8, 71.9), "Take the tunnel back through Timbermaw Hold into Winterspring")
end

local at, q, quest = B.at, B.q, B.quest
local accept, finish, action, taxi = B.accept, B.finish, B.action, B.taxi
local objective, withItem, along, breadcrumb = B.objectiveAt, B.withItem, B.along, B.breadcrumb
local forDungeon, withGuide, note = B.forDungeon, B.withGuide, B.note
local on, section = B.on, B.section

-- Ghostmaw (WANTED: Ghostmaw, both factions) swims the middle river of the Riverglades: from the
-- waterfall above Rog'mar (63.4, 37.2) past Sunnyglade and south to Wheeler's Grange, then back
-- (conquestcapped and Icy Veins guides; Zygor marks him in the river at 42.5-49.6, 65-69; the
-- quest database's spawn clusters 53.7, 41.7 and 47.2, 56.7). Michael searched Sunnyglade's
-- south edge for him in vain (2026-12-05). The step's arrow sweeps the river down and back up.
B.GHOSTMAW_RIVER = {
  { 63.4, 37.2 }, { 58.6, 39.4 }, { 53.7, 41.7 }, { 50.4, 49.2 }, { 47.2, 56.7 }, { 43.9, 58.6 },
  { 42.5, 64.9 }, { 45.1, 68.8 }, { 49.6, 67.9 }, { 51.3, 75.3 },
  { 49.6, 67.9 }, { 45.1, 68.8 }, { 42.5, 64.9 }, { 43.9, 58.6 }, { 47.2, 56.7 }, { 50.4, 49.2 },
  { 53.7, 41.7 }, { 58.6, 39.4 },
}

-- Darkshire at 30: the worgen and Night Watch chains, Mor'Ladim and the first Nesingwary hunts.
do
  local dw = on.duskwood
  local viktori = dw("Viktori Prism'Antras", 79.8, 48.0)
  local calor = dw("Calor", 75.3, 48.0)
  local althea = dw("Commander Althea Ebonlocke", 73.6, 46.9)
  local trelayne = dw("Innkeeper Trelayne", 73.9, 44.4)
  local sirra = dw("Sirra Von'Indi", 72.6, 47.6)
  local ello = dw("Lord Ello Ebonlocke", 71.9, 46.4)
  local ladimore = dw("Watcher Ladimore", 74.5, 46.1)
  local abercrombie = dw("Abercrombie", 28.1, 31.5)
  local sven = dw("Sven Yorgen", 7.8, 34.1)
  local grave = dw("A Weathered Grave", 17.73, 29.08)
  local felicia = dw("Felicia Maline", 77.5, 44.3)
  local ajeck = on.stv("Ajeck Rouack", 35.62, 10.62)
  local erlgadin = on.stv("Sir S. J. Erlgadin", 35.55, 10.55)
  local barnil = on.stv("Barnil Stonepot", 35.7, 10.8)
  local darkshire = { bind = "Darkshire" }

  q(538, "Southshore", 38, 20, 337)
  q(225, "The Weathered Grave", 35, 28)
  q(227, "Morgan Ladimore", 35, 28, 225)
  q(228, "Mor'Ladim", 35, 28, 227)
  q(229, "The Daughter Who Lived", 35, 28, 228)
  q(253, "Bride of the Embalmer", 30, 20, 252)
  q(55, "Morbent Fel", 32, 20, 325)
  q(215, "Jungle Secrets", 33, 30)
  q(583, "Welcome to the Jungle", 30, 28)
  q(185, "Tiger Mastery", 31, 28, 583)
  q(190, "Panther Mastery", 31, 28, 583)
  q(690, "Malin's Request", 32, 30)
  q(1301, "James Hyal", 35, 30)
  -- Elite targets: the route asks at the pickup whether to take them (Take it / Skip).
  B.elite(55, "Morbent Fel")
  B.elite(228, "Mor'Ladim")
  B.elite(253, "Eliza")

  section("darkshire-30", "Darkshire: Mor'Ladim and the Worgen", M.duskwood, 30, 32, {
    "https://www.wowhead.com/forever/zone=10/duskwood",
    "https://bindonforever.com/zones/duskwood",
    "Cached quest records (revision 0f7d8ad)",
  }, {
    -- The ship is for players finishing the Wetlands delivery in Auberdine.
    action("boat", on.darkshore("Thamarian", 32.67, 42.11),
      "Take the Stormwind ship from Auberdine's south pier. Check the guide when it docks.",
      { name = "Auberdine - Stormwind Harbor", skipOn = { M.stormwind, M.westfall, M.duskwood, M.stv,
        M.elwynn, M.redridge, M.ironforge, M.dunMorogh, M.lochModan, M.wetlands } }),
    action("note", nil, "Clean out your quest log. If you never ran the Deadmines, abandon its quests now: they are grey and the 30s need the room.",
      { name = "Quest log", drop = { 166, 167, 168, 214, 2040, 92753 } }),
    accept(538, at("Milton Sheaf", 77.07, 30.21, M.stormwind),
      "Milton Sheaf in the Stormwind Keep library offers this once you have returned his old history book. Use Next if he has nothing."),
    taxi("fly", B.at("Felicia Maline", 77.49, 44.29, 1431), "Darkshire, Duskwood", "Fly to Darkshire."),
    accept(181, viktori, "Viktori, in the house at the east end of town, has one more task now that Mary's looking glass is home."),
    accept(173, calor), accept(58, althea, "Commander Althea has the last Night Watch assignment."),
    action("sethearth", trelayne, "Bind at the Scarlet Raven Tavern. You will come back here twice.", darkshire),
    objective(173, dw(nil, 63.6, 41.2), "Hunt Nightbane Shadow Weavers in Brightwood Grove, just west of town. Avoid pulling the worgen in pairs.",
      "6 Nightbane Shadow Weavers"),
    finish(173, calor), accept(221, calor),
    objective(221, dw(nil, 61.4, 41.2), "Go back to the same woods for Nightbane Dark Runners.", "12 Nightbane Dark Runners"),
    action("goto", dw(nil, 23.6, 34.6), "Follow the main road west to Raven Hill and enter the cemetery."),
    objective(58, dw(nil, 24.3, 32.9), "Kill Plague Spreaders among the graves north of the road. Pull them one at a time near the crypt.",
      "20 Plague Spreaders"),
    accept(134, abercrombie, "Walk east to Abercrombie's shack, at the edge of the cemetery."),
    accept(225, grave, "Read the weathered grave in the hills west of the cemetery."),
    finish(325, sven, "Keep west to Sven's camp at the edge of the forest and give him Morbent's Bane."),
    accept(55, sven, "Morbent Fel is level 32 and hits hard. Weaken him with the bane before you fight."),
    withItem(281145, accept(79363, nil, "Use Silvia's Sword if a Lost Defender dropped it. The ghost haunts Sven's old farm and the Rotting Orchard.")),
    withItem(281142, accept(96138, nil, "Use Merrick's Bow if a Lost Watcher dropped it on the way south.")),
    action("goto", dw(nil, 34.6, 74.8), "Go south across the forest to the Vul'Gol Ogre Mound."),
    along(objective(96138, dw(nil, 34.4, 75.5), "If you have Merrick's quest, kill Splinter Fist Warriors and Taskmasters around the mound.",
      "8 Splinter Fist Warriors", "4 Splinter Fist Taskmasters"), 134, 181),
    along(objective(134, dw("Abercrombie's Crate", 33.4, 76.4), "Take Abercrombie's crate from the ogres' camp in front of the mound.",
      "Abercrombie's Crate"), 181),
    along(note(objective(181, dw("Zzarc' Vul", 36.8, 83.8),
      "Zzarc' Vul guards the back of the mound. Clear the room first and pull him alone. Use Next if he is too strong.", "Ogre's Monocle"),
      "Check whether Forever changed Zzarc' Vul's level."), 134),
    objective(79363, dw(nil, 21.8, 69.9), "If you have Silvia's quest, clear Defias Night Blades and Enchanters at Addle's Stead.",
      "7 Defias Night Blades", "7 Defias Enchanters"),
    finish(134, abercrombie, "Take the crate north to Abercrombie."), accept(160, abercrombie),
    action("hearth", trelayne, "Hearth back to Darkshire.", darkshire),
    finish(58, althea),
    finish(160, ello, "Lord Ello Ebonlocke is in the town hall."), accept(251, ello),
    finish(251, sirra), accept(401, sirra), finish(401, sirra, "Wait while Sirra translates, then speak to her again."),
    accept(252, sirra), finish(252, ello), accept(253, ello, "Ello sends you after Eliza, the Embalmer's bride, at Raven Hill."),
    finish(225, sirra), accept(227, sirra), finish(227, althea), accept(228, althea),
    finish(79363, sirra), finish(96138, sirra),
    finish(221, calor), accept(222, calor),
    finish(181, viktori),
    objective(222, dw(nil, 71.9, 72.1), "Go south of town for Nightbane Vile Fangs and Tainted Ones. Pull from the edge of the camp.",
      "8 Nightbane Vile Fangs", "8 Nightbane Tainted Ones"),
    action("grind", dw(nil, 64.1, 68.5), "Keep killing worgen south of town until you are level 31. Mor'Ladim and Eliza are much easier then.",
      { level = 31 }),
    action("goto", dw(nil, 23.6, 34.6), "Return west to Raven Hill Cemetery."),
    note(objective(253, dw(nil, 28.9, 30.8), "Eliza waits in the crypt grounds with her ghouls. Clear the ghouls first and fight her with a partner if you can.",
      "The Embalmer's Heart"), "Eliza summons ghouls during the fight. Group size varies; check in game."),
    withItem(7297, objective(55, dw("Morbent Fel", 16.9, 33.4),
      "Use Morbent's Bane on Morbent Fel at the hill west of the cemetery to strip his shield, then kill him.", "Morbent Fel")),
    note(objective(228, dw("Mor'Ladim", 19.6, 37.3),
      "Mor'Ladim, a level 35 elite, walks the cemetery paths. He hits hard but moves slowly: bring help.", "Mor'Ladim's Skull"),
      "Patrol path and difficulty need an in-game check."),
    finish(55, sven, "Ride back west to Sven for the Morbent Fel turn-in."),
    action("goto", on.stv(nil, 40.6, 3.5),
      "Ride back east along the main road, then take the road south into Stranglethorn Vale to the Rebel Camp."),
    accept(215, on.stv("Private Thorsen", 37.98, 3.41),
      "Follow the road south into Stranglethorn Vale to the Rebel Camp. Private Thorsen walks between the camp and the road to the south-east: if he isn't there, look around 40.3, 8.4."),
    finish(215, on.stv("Lieutenant Doren", 38.04, 3.01)),
    accept(583, barnil, "Follow the road south to Nesingwary's Expedition, west of the road."),
    finish(583, at("Hemet Nesingwary", 35.66, 10.81, M.stv)),
    accept(185, ajeck), accept(190, erlgadin),
    along(objective(185, on.stv(nil, 35.4, 12.5), "Hunt Young Stranglethorn Tigers around the camp.", "10 Young Stranglethorn Tigers"), 190),
    along(objective(190, on.stv(nil, 41.5, 12.0), "Young Panthers prowl east of the camp, across the road.", "10 Young Panthers"), 185),
    finish(185, ajeck), finish(190, erlgadin),
    action("hearth", trelayne, "Hearth back to Darkshire.", darkshire),
    finish(228, althea), accept(229, althea), finish(229, ladimore, "Watcher Ladimore stands just outside the town hall."),
    finish(253, ello),
    finish(222, calor), accept(223, calor), finish(223, dw("Jonathan Carevin", 75.3, 49.0)),
    taxi("fly", B.at("Dungar Longdrink", 71, 72.5, 1453), "Stormwind, Elwynn", "Fly to Stormwind."),
    accept(690, at("Archmage Malin", 50.5, 87.47, M.stormwind), "Archmage Malin, in the Wizard's Sanctum, asks you to find his contact in Arathi."),
    accept(1301, at("Connor Rivers", 51.12, 95.52, M.stormwind), "Connor Rivers, at the Mage Quarter's south end, has a message for Menethil Harbor."),
  }, { suggest = { "stv-30", "theramore-33" } })
end

-- Ironforge errands, then Southshore, the Alterac foothills and Refuge Pointe.
do
  local hb, ar, al, ifg = on.hillsbrad, on.arathi, on.alterac, on.ironforge
  local magni = ifg("King Magni Bronzebeard", 39.09, 56.2)
  local marblesten = ifg("Grand Mason Marblesten", 39.04, 88.05)
  local farren = hb("Lieutenant Farren Orinelle", 51.46, 58.39)
  local redpath = hb("Marshal Redpath", 49.47, 58.73)
  local maleb = hb("Magistrate Henry Maleb", 48.14, 59.11)
  local dibbs = hb("Loremaster Dibbs", 50.57, 57.09)
  local darren = hb("Darren Malvew", 52.42, 55.96)
  local bartolo = hb("Bartolo Ginsetti", 49.43, 55.53)
  local jessen = hb("Chef Jessen", 51.89, 58.68)
  local micha = hb("Micha Yance", 48.9, 55.0)
  local anderson = hb("Innkeeper Anderson", 51.2, 58.9)
  local nials = ar("Captain Nials", 45.83, 47.56)
  local quae = ar("Quae", 60.18, 53.85)
  local documents = al("Syndicate Documents", 58.32, 67.92)
  local southshore = { bind = "Southshore" }

  q(683, "Sara Balloo's Plea", 30, 25, 637)
  q(686, "A King's Tribute", 30, 25, 683)
  q(689, "A King's Tribute", 31, 25, 686)
  q(1179, "The Brassbolts Brothers", 30, 28)
  q(1302, "James Hyal", 35, 30, 1301)
  q(564, "Costly Menace", 34, 30)
  q(659, "Hints of a New Plague?", 33, 30)
  q(658, "Hints of a New Plague?", 36, 30, 659)
  q(505, "Syndicate Assassins", 33, 26)
  q(563, "Reassignment", 32, 25, 562)
  q(565, "Bartolo's Yeti Fur Cloak", 34, 29)
  q(555, "Soothing Turtle Bisque", 31, 28)
  q(510, "Foreboding Plans", 34, 26)
  q(511, "Encrypted Letter", 34, 30)
  q(514, "Letter to Stormpike", 34, 30, 511)
  q(681, "Northfold Manor", 31, 30)
  q(700, "A King's Tribute", 31, 25, 689)
  q(1453, "Reclaimers' Business in Desolace", 33, 30)
  q(98463, "Talk of the Town", 33, nil, nil, true)
  q(92432, "An Alarming Request", 33, nil, nil, true)

  section("hillsbrad-32", "Southshore, Alterac and Refuge Pointe", M.hillsbrad, 31, 34, {
    "https://www.wowhead.com/forever/zone=267/hillsbrad-foothills",
    "https://www.wowhead.com/forever/zone=45/arathi-highlands",
    "https://bindonforever.com/zones/hillsbrad-foothills",
    "Cached quest records (revision 0f7d8ad)",
  }, {
    withGuide("dungeon-gnomeregan", action("goto", B.on.stormwind(nil, 69.1, 30.8),
      "Take the Deeprun Tram from Stormwind's Dwarven District to Ironforge. The tram stops in Tinker Town, where the Gnomeregan quests are.",
      { name = "Deeprun Tram to Ironforge", skipOn = M.ironforge })),
    accept(683, ifg("Sara Balloo", 63.5, 67.3), "Sara Balloo in the Mystic Ward has a plea for the king."),
    finish(683, magni, "Bring her note to King Magni in the High Seat."), accept(686, magni),
    action("collect", ifg("Auctioneer Lympkin", 25.8, 75.5),
      "Bartolo in Southshore will want a Hillman's Cloak and a Bolt of Woolen Cloth. Buy them at the Auction House if a leatherworker or tailor can't make them for you. Use Next to skip.",
      { items = { { 3719, 1 }, { 2997, 1 } }, name = "Hillman's Cloak and Bolt of Woolen Cloth" }),
    finish(686, marblesten, "Grand Mason Marblesten works in the Great Forge's south hall."),
    accept(689, marblesten, "He wants Alterac Granite. You will find it in the hills of Hillsbrad and Alterac."),
    accept(1179, ifg("Pilot Longbeard", 72.73, 94.01), "Pilot Longbeard, by the Ironforge gate, needs a crate carried to the Shimmering Flats later on."),
    taxi("fly", B.at("Shellei Brondir", 9.5, 59.7, 1437), "Menethil Harbor, Wetlands", "Fly to Menethil Harbor."),
    withGuide("missing-diplomat", finish(1301, on.wetlands("Vincent Hyal", 8.39, 61.75),
      "Vincent Hyal is in the inn. Mikhail, in the same inn, carries on the Missing Diplomat chain.")),
    accept(1302, on.wetlands("Vincent Hyal", 8.39, 61.75), "Take Vincent's message for Theramore. You will go there after Arathi."),
    taxi("fly", B.at("Darla Harris", 49.34, 52.27, 1424), "Southshore, Hillsbrad", "Fly to Southshore."),
    accept(564, darren, "Darren Malvew stands at the north end of town."),
    finish(538, dibbs, "Find Loremaster Dibbs just north of the Southshore inn."),
    accept(659, hb("Phin Odelic", 50.3, 59.0), "Phin Odelic, outside the inn, wants word sent to Arathi."),
    B.optional(finish(98219, farren, "If Lord Grayson sent you, report to Lieutenant Farren Orinelle on the dock road.")),
    accept(536, farren), accept(505, maleb),
    forDungeon(withGuide("dungeon-city-of-dalaran", accept(92432, hb("Emissary Jacques", 48.34, 60.04),
      "Emissary Jacques, a few steps from Magistrate Maleb, sends City of Dalaran runners to Archmage Modera's image outside the city.")), "dungeon-city-of-dalaran"),
    accept(565, bartolo, "Bartolo wants a Bolt of Woolen Cloth, Fine Thread, a Hillman's Cloak and yeti fur."),
    accept(555, jessen, "Chef Jessen wants Turtle Meat from the Snapjaws in Alterac and his Soothing Spices."),
    action("sethearth", anderson, "Bind at the Southshore inn.", southshore),
    -- Carried from the Wetlands 26-30 route's Arathi shore (optional there): Bilger is by the inn.
    B.optional(finish(647, hb("Brewmeister Bilger", 52.13, 58.74), "If Foggy MacKreel gave you his moonshine, Brewmeister Bilger beside the inn takes it.")),
    action("buy", micha, "Buy Fine Thread and Soothing Spices from Micha Yance at the general store.",
      { items = { { 2321, 1 }, { 3713, 1 } } }),
    objective(536, hb(nil, 44.7, 67.2), "Walk west from the docks along the Western Strand. Pull Tidehunters and Oracles back onto dry land.",
      "10 Torn Fin Tidehunters", "10 Torn Fin Oracles"),
    finish(536, farren), accept(559, farren),
    objective(559, hb(nil, 33.2, 69.1), "Go farther west on the Strand for Murloc Heads. Muckdwellers and Coastrunners are easier than the Oracles.",
      "10 Murloc Heads"),
    finish(559, farren), accept(560, farren), finish(560, redpath), accept(561, redpath), finish(561, farren),
    accept(562, farren),
    objective(562, hb(nil, 57.0, 67.0), "Follow the beach east of the docks for Daggerspine naga. Pull Sirens alone.",
      "10 Daggerspine Shorehunters", "10 Daggerspine Sirens"),
    finish(562, farren), accept(563, farren, "Keep Farren's report for Major Samuelson in Stormwind Keep."),
    action("goto", hb(nil, 55.0, 40.0), "Take the road north out of town and climb toward the Alterac foothills."),
    along(objective(689, hb(nil, 44.5, 29.7), "Kill ogres and loot granite in the foothills and the Alterac hills above them.", "5 Alterac Granite"),
      555, 565),
    along(objective(505, al(nil, 48.0, 82.0), "Clear Syndicate Footpads and Thieves on the road and in Strahnbrad.",
      "12 Syndicate Footpads", "8 Syndicate Thieves"), 564),
    along(objective(565, al(nil, 31.2, 52.8), "Go north-west through the hills to Growless Cave and hunt the yetis around it for Yeti Fur.", "10 Yeti Fur"), 564),
    along(objective(555, al(nil, 39.7, 42.7), "Go north-east to the lake and kill Snapjaws for Turtle Meat.", "10 Turtle Meat"), 689, 565),
    accept(510, documents, "Go south-east to Strahnbrad and open the Syndicate Documents. Accept Foreboding Plans. Check that it appears in your quest log before leaving."),
    accept(511, documents, "Accept Encrypted Letter at the Syndicate Documents as a separate quest. Bring the letter to Loremaster Dibbs."),
    objective(564, al(nil, 61.8, 35.7), "Finish the Mountain Lions on the hills north of Strahnbrad and along the climb.",
      "8 Mountain Lions", "10 Hulking Mountain Lions"),
    taxi("getfp", on.wpl("Bibilfaz Featherwhistle", 42.9, 85.1), "Chillwind Camp, Western Plaguelands",
      "Follow the road north-east out of the Alterac Mountains to Chillwind Camp and learn its flight path. Stay out of the Plaguelands for now."),
    taxi("fly", B.at("Darla Harris", 49.34, 52.27, 1424), "Southshore, Hillsbrad", "Fly back to Southshore."),
    finish(565, bartolo), finish(511, dibbs), accept(514, dibbs, "Keep the letter for Prospector Stormpike in Ironforge."),
    finish(555, jessen),
    accept(98463, hb("Barkeep Kelly", 51.57, 58.57), "Barkeep Kelly, behind the inn's bar, has gossip for a barkeep in Booty Bay. You get there at 36."),
    finish(505, maleb), finish(510, maleb), finish(564, darren),
    action("goto", hb(nil, 87.36, 49.62), "Take the east road out of Hillsbrad through Thoradin's Wall into Arathi."),
    taxi("getfp", ar("Cedrik Prose", 45.7, 46.1), "Refuge Pointe, Arathi", "Follow the road to Refuge Pointe and learn its flight path."),
    accept(681, nials), finish(690, ar("Skuerto", 46.65, 47.01)),
    finish(659, quae, "Quae hides in the farmhouse ruins east of Refuge Pointe."), accept(658, quae),
    note(objective(658, ar("Forsaken Courier", 52.5, 61.5),
      "Go back to the main road, south-west of the farm. The Forsaken Courier walks the road between Hillsbrad and Hammerfall with two guards. Watch the road and take the folder.", "Sealed Folder"),
      "Courier route from the classic data; check where she walks in Forever."),
    finish(658, quae),
    along(objective(681, ar(nil, 31.1, 29.5), "Ride north-west past Refuge Pointe to Northfold Manor and clear the Syndicate around it.",
      "10 Syndicate Highwaymen", "6 Syndicate Mercenaries"), 658),
    finish(681, nials),
    taxi("fly", B.at("Gryth Thurden", 55.5, 47.7, 1455), "Ironforge, Dun Morogh", "Fly to Ironforge for the turn-ins."),
    finish(514, ifg("Prospector Stormpike", 74.64, 11.74), "Prospector Stormpike is in the Hall of Explorers."),
    accept(1453, ifg("Roetten Stonehammer", 69.95, 21.26), "Roetten Stonehammer, also in the Hall of Explorers, sends you to Desolace."),
    finish(689, marblesten), accept(700, marblesten), finish(700, magni),
    taxi("fly", B.at("Shellei Brondir", 9.5, 59.7, 1437), "Menethil Harbor, Wetlands", "Fly to Menethil Harbor for the Theramore ship."),
  }, { suggest = { "theramore-33", "stv-30" } })
end

-- Theramore, the trek south through Thousand Needles and the Shimmering Flats races.
do
  local dm, tn, rb = on.dustwallow, on.needles, on.barrens
  local vimes = dm("Captain Garran Vimes", 68.21, 48.62)
  local fiora = dm("Fiora Longears", 66.46, 45.15)
  local janene = dm("Innkeeper Janene", 66.6, 45.2)
  local jarl = dm("\"Swamp Eye\" Jarl", 55.44, 26.27)
  local shadyRest = dm("Shady Rest Inn", 29.7, 47.8)
  local kravel = tn("Kravel Koalbeard", 77.79, 77.27)
  local fizzle = tn("Fizzle Brassbolts", 78.06, 77.13)
  local wizzle = tn("Wizzle Brassbolts", 78.14, 77.12)
  local pozzik = tn("Pozzik", 80.18, 75.88)
  local zherin = tn("Trackmaster Zherin", 81.63, 77.95)
  local flats = tn(nil, 77.6, 85.0)
  local theramore = { bind = "Theramore Isle" }

  q(1282, "They Call Him Smiling Jim", 35, 30)
  q(1135, "Highperch Venom", 30, 25)
  q(1218, "Soothing Spices", 35, 30)
  q(1219, "The Orc Report", 35, 30)
  q(1220, "Captain Vimes", 35, 30, 1219)
  q(1284, "Suspicious Hoofprints", 35, 30)
  q(1253, "The Black Shield", 35, 30)
  q(1319, "The Black Shield", 35, 30, 1253)
  q(1320, "The Black Shield", 35, 30, 1319)
  q(1059, "Reclaiming the Charred Vale", 27, 20, 1057)
  q(1100, "Lonebrow's Journal", 34, 29)
  quest[1100].startItem = 5791
  q(1110, "Rocket Car Parts", 31, 28)
  q(1104, "Salt Flat Venom", 30, 28)
  q(1105, "Hardened Shells", 30, 28)
  q(1176, "Load Lightening", 30, 29)
  q(1175, "A Bump in the Road", 33, 28)
  q(1178, "Goblin Sponsorship", 37, 29, 1176)
  q(1111, "Wharfmaster Dizzywig", 36, 30)
  q(5762, "Hemet Nesingwary", 31, 28)

  section("needles-33", "Theramore and the Shimmering Flats", M.needles, 33, 35, {
    "https://www.wowhead.com/forever/zone=15/dustwallow-marsh",
    "https://www.wowhead.com/forever/zone=400/thousand-needles",
    "Cached quest records (revision 0f7d8ad)",
  }, {
    action("boat", on.wetlands(nil, 5.08, 63.40), "Take the Theramore ship from Menethil's south pier. Check the guide when it docks.",
      { name = "Menethil Harbor - Theramore Isle", skipOn = M.dustwallow }),
    action("note", nil, "Clean out your quest log: abandon the Blackfathom Deeps, Excavation Site and City of Dalaran quests unless you still plan to run them. All three dungeons are grey or nearly so at 33.",
      { name = "Quest log", drop = { 971, 1275, 95646, 95647, 98815, 92432 } }),
    taxi("getfp", dm("Baldruc", 67.5, 51.3), "Theramore, Dustwallow Marsh", "Learn the Theramore flight path from Baldruc by the docks."),
    withGuide("missing-diplomat", finish(1302, dm("Clerk Lendry", 67.88, 48.24),
      "Clerk Lendry is in Foothold Citadel. Commander Samaul, in the same keep, finishes the Missing Diplomat.")),
    B.skipOnceDone(accept(1282, dm("Guard Byron", 66.15, 46.07), "Guard Byron by the inn has a message for Captain Vimes."), 1302),
    B.skipOnceDone(finish(1282, vimes, "Captain Vimes is on the citadel's top floor."), 1302),
    accept(1135, fiora, "Find Fiora Longears inside the inn on the north side of Theramore. She wants venom sacs from the Highperch wyverns in Thousand Needles."),
    action("sethearth", janene, "Bind at the Theramore inn, north of the docks. You come back here after the Shimmering Flats.", theramore),
    action("buy", dm("Helenia Olden", 66.4, 51.5), "Buy 3 Soothing Spices from Helenia Olden, the trade supplier by the docks, for Swamp Eye Jarl.",
      { item = 3713, count = 3 }),
    action("goto", dm(nil, 55.0, 27.5), "Leave Theramore by the causeway and follow the northern road to Swamp Eye Jarl's shack."),
    accept(1218, jarl, "Swamp Eye Jarl is a hermit by the north road. Hand him the spices at once."),
    finish(1218, jarl),
    accept(1219, dm("Loose Dirt", 55.44, 25.92), "Search the loose dirt beside Jarl's shack."),
    action("goto", shadyRest, "Follow the road west to the burned Shady Rest Inn."),
    accept(1284, dm("Suspicious Hoofprint", 29.7, 47.64), "Look at the hoofprints by the inn."),
    accept(1253, dm("Black Shield", 29.63, 48.62), "Take the black shield lying near the inn."),
    action("goto", rb(nil, 44.4, 91.5), "Take the road west into the Barrens, then south through Camp Taurajo's outskirts to the Great Lift into Thousand Needles. Avoid the Horde camp itself."),
    withItem(5791, accept(1100, nil, "If Henrig Lonebrow's Journal dropped from a centaur, read it to start the quest.")),
    taxi("getfp", on.feralas("Thyssiana", 89.5, 45.9), "Thalanaar, Feralas",
      "Follow the canyon road west to Thalanaar on the Feralas border and learn its flight path."),
    withGuide("dungeon-razorfen-kraul", finish(1100, on.feralas("Falfindel Waywarder", 89.64, 46.57),
      "Give Falfindel Waywarder the journal. His next task leads into Razorfen Kraul.")),
    B.optional(finish(1059, on.feralas("Falfindel Waywarder", 89.64, 46.57),
      "If you carried Keeper Albagorm's charred vale report from Stonetalon, hand it to Falfindel too.")),
    objective(1135, tn(nil, 11.1, 35.6), "Climb to Highperch, west of the canyon road, and kill wyverns for their venom sacs.", "10 Highperch Venom Sacs"),
    action("goto", flats, "Follow the canyon road east through Freewind Post's lower roads to the Shimmering Flats. Keep to the road past the centaur camps."),
    accept(1110, kravel, "Kravel Koalbeard is on the west side of the Mirage Raceway, just north."), accept(1111, kravel, "Kravel also wants parts picked up from Ratchet's wharfmaster."),
    accept(5762, kravel, "He also has a crate for Hemet Nesingwary in Stranglethorn. Keep it until you reach Hemet's camp at 36."),
    finish(1179, wizzle, "Hand the crash helmets to Wizzle Brassbolts."), accept(1105, wizzle), accept(1104, fizzle),
    accept(1176, pozzik, "Pozzik runs the goblin camp just east of the gnomes."), accept(1175, zherin),
    along(objective(1110, flats, "Rocket car wreckage lies all over the salt flats. Pick up parts while you hunt.", "30 Rocket Car Parts"),
      1104, 1105, 1176, 1175),
    along(objective(1104, tn(nil, 80.0, 86.0), "Scorpid Reavers and Terrors in the south of the flats carry the venom.", "6 Salty Scorpid Venom"),
      1105, 1110, 1176, 1175),
    along(objective(1176, tn(nil, 78.0, 88.0), "Salt Flats Vultures and Scavengers drop hollow bones.", "10 Hollow Vulture Bones"),
      1104, 1105, 1110, 1175),
    along(objective(1175, tn(nil, 70.0, 77.0), "Saltstone basilisks sit on the flats west of the camps.", "10 Saltstone Basilisks",
      "10 Saltstone Crystalhides", "10 Saltstone Gazers"), 1104, 1105, 1110, 1176),
    along(objective(1105, tn(nil, 76.4, 58.2), "Ride north past the raceway. Sparkleshell Tortoises and Snappers drop hardened shells.", "9 Hardened Tortoise Shells"),
      1104, 1110, 1176, 1175),
    finish(1175, zherin), finish(1176, pozzik), accept(1178, pozzik, "Pozzik sends you to Gazlowe in Ratchet."),
    finish(1104, fizzle), finish(1105, wizzle), finish(1110, kravel),
    taxi("getfp", on.tanaris("Bera Stonehammer", 51.0, 29.3), "Gadgetzan, Tanaris",
      "Take the road south out of the flats into Tanaris and learn the Gadgetzan flight path. You will be back here in the forties."),
    action("hearth", janene, "Hearth to Theramore.", theramore),
    finish(1135, fiora),
    finish(1219, dm("Theramore Lieutenant", 67.07, 53.22), "The Theramore Lieutenant stands at the docks entrance."), accept(1220, dm("Theramore Lieutenant", 67.07, 53.22)),
    finish(1220, vimes), finish(1284, vimes),
    finish(1253, vimes), accept(1319, vimes),
    finish(1319, dm("Caz Twosprocket", 64.75, 50.43), "Caz Twosprocket works in the smithy near the docks."), accept(1320, dm("Caz Twosprocket", 64.75, 50.43)),
    finish(1320, vimes),
  }, { suggest = { "theramore-33", "stv-30" } })
end

-- Riverglades (Forever): two alternates around Farholde Keep and the Twilight's Shroud.
-- Facts from the Wowhead Forever quest pages (givers, enders, map points, series); objectives
-- the pages don't spell out are marked for an in-game check.
do
  local rg = on.riverglades
  local brant = rg("Demar Brant", 66.6, 81.0)
  local ashe = rg("Ashe Amberhall", 66.6, 81.0)
  local ember = rg("Ember Bladewhisper", 66.0, 79.6)
  local rowland = rg("Sister Rowland", 61.8, 83.2)
  local lowley = rg("Brother Lowley", 65.4, 79.0)
  local cassandra = rg("Cassandra Wheeler", 64.6, 82.8)
  local benjy = rg("Benjy Wheeler", 54.8, 73.0)
  local halligan = rg("Halligan Turner", 41.0, 63.0)
  local dalton = rg("Cedric Dalton", 39.4, 74.6)
  local cornelius = rg("Watcher Cornelius", 59.4, 63.8)
  local friz = rg("Friz Frazzlespark", 77.0, 52.8)
  local whizzbuzz = rg("Wharfmaster Whizzbuzz", 79.4, 52.8)
  local fimbo = rg("Fimbo Greasemitz", 79.0, 54.2)
  local zizplink = rg("Innkeeper Zizplink", 78.8, 54.0)
  local argo = rg("Argo Brinewhistle", 79.8, 52.4)
  local elbrim = rg("Farmer Elbrim", 52.8, 42.4)
  local claire = rg("Apprentice Claire", 47.71, 47.36)
  local fuzzle = rg("Fuzzle", 47.31, 51.41)
  local riftan = rg("Sergeant Riftan", 30.6, 49.0)
  local ryan = rg("Marshal Ryan", 26.2, 40.8)
  local dunston = rg("Dunston Willis", 68.74, 12.54)
  local gelinda = rg("Gelinda Coppergleam", 30.2, 69.0)
  local tessa = rg("Tessa Dawnbright", 63.8, 82.2)
  local bertrand = rg("Bertrand Ironbrow", 63.5, 80.6)
  local marla = rg("Marla Bell", 62.2, 86.0)
  local sleebo = rg("Sleebo Fizzlespout", 68.2, 48.6)
  local mudfin = rg(nil, 49.6, 78.8)
  local eleanor = rg("Eleanor Holmsby", 43.4, 82.4)
  local robbie = rg("Robbie Holmsby", 43.4, 82.7)
  -- The Twilight cultists hold the farm buildings of Sunnyglade itself (Zygor's Forever guide pins 46.5-49.2,
  -- 44.7-50.2; forevertavern's Raider 46.1, 48.5, Shadowmancer 45.7, 47.8, Neophyte 50.3, 46.0), not the slope south of it.
  local twilight = rg(nil, 47.8, 48.6)
  local farholdeFlight = "Farholde Keep, Riverglades"
  local sources = {
    "https://www.wowhead.com/forever/zone=16591/riverglades",
    "https://www.wowhead.com/forever/guide/riverglades-zone-overview",
    "https://polestar.guide/guides/alliance/40-50/01b-riverglades",
    "https://warcraft.wiki.gg/wiki/Riverglades",
    "https://warcraft.wiki.gg/wiki/Farholde_Keep",
    "https://www.icy-veins.com/wow-forever/news/new-leveling-zones-in-wow-forever-riverglades-mount-hyjal/",
  }
  local function rq(id, name, level, min, pre) q(id, name, level, min, pre, true) end
  -- Breadcrumbs from other guides, including Biggs's shipment on the later Swamp visit in stv-41.
  rq(95315, "The Riverglades Report", 38, 36)
  rq(94929, "Deliver the Second Shipment", 38, 36, 1398)
  rq(93443, "Lost Shipping Crate", 36, 36)
  rq(94841, "Lost Shipping Crate", 38, 36)
  rq(95144, "Overseas Delivery", 38, 36)
  rq(97332, "Twice Misplaced Trust", 41, nil)
  rq(95327, "All's Well That Ends Well", 40, 36, 95326)
  quest[97332].optional, quest[95327].optional = true, true
  rq(95147, "The Lost Scout", 37, 36)
  -- Chains below follow a published Forever guide's Alliance Riverglades order (2026-11-14 audit):
  -- Dalton's report waits for the gnolls, Benjy's horses for Foal Play, Halligan's saplings for the plant
  -- food, and Cornelius's camp tasks for Hunting the Hunters (not for Out in the Field).
  rq(95148, "Southern Watch Gnoll Report", 37, 36, { 95147, 94678 })
  rq(94678, "Gnoll Infestation", 38, 36)
  rq(94679, "Snargl's Snout", 40, 36)
  rq(94999, "Eyes for the Watchman", 36, 36)
  rq(94857, "If a Tree Falls, and No One Hears...", 39, 36)
  rq(94861, "Helping Hands", 39, 36, 94857)
  rq(94842, "Unsavory Plant Food", 38, 36)
  rq(94843, "From Seed to Sprout", 38, 36, 94842)
  rq(94931, "Stolen Saws", 38, 36)
  rq(95330, "Love Thy Neighbor", 37, 36)
  rq(94613, "My Kingdom for a Horse", 38, 36)
  rq(94614, "Freshwater Fiends", 38, 36)
  rq(94615, "Foal Play", 38, 36, 94613)
  rq(94617, "Coyote Huntin'", 38, 36, 94615)
  rq(94618, "Wheeler's Fleeing Steeds", 38, 36, 94615)
  rq(94992, "Rescue Roundup", 38, 36, 94618)
  rq(95329, "Out in the Field", 38, 36)
  rq(95603, "Bats in the Belfry", 38, 36)
  rq(95613, "Keeping the Light On", 38, 36, 95603)
  rq(95615, "In Memoriam", 38, 36, 95613)
  rq(96081, "Wound Dressings", 40, 36, 94877)
  rq(96082, "Doctor's Orderly", 40, 36, 96081)
  rq(96083, "Clerical Quarantine", 40, 36, 96082)
  rq(96084, "Something's in the Water", 40, 36, 96083)
  rq(94924, "Hunting the Hunters", 39, 36)
  rq(94925, "A Fur Trade", 39, 36)
  rq(94928, "A Few Furs for Friz", 39, 36, 94925)
  rq(95064, "Preventative Measures", 39, 36, 94924)
  rq(95426, "Rog'mar Supplies", 39, 36, 94924)
  rq(95066, "The Rog'mar Situation", 39, 36, { 95064, 95426 })
  rq(95983, "A Feast for Buzzards", 38, 36)
  rq(95984, "Song of the Strider", 39, 36, 95983)
  rq(95986, "King of the Wild Plains", 41, 36, 95984)
  rq(95059, "Frazzlespark's Crate", 36, 36)
  rq(95118, "Saltwater Savages", 41, 36)
  rq(95121, "A Taste of the Sea", 40, 36)
  rq(95988, "Goes Down Smooth", 38, 36)
  rq(95254, "WANTED: Trapclaw", 42, 36)
  -- Added 2026-11-14 from a published Forever guide's Alliance Riverglades chapter (IDs, order and
  -- positions) and the Horde route's Sleebo data; levels from the Horde file or the quest pages.
  rq(95156, "Stun 'Em and Stick 'Em", 38, 36)
  rq(95943, "Foreman's Plight", 38, 36)
  rq(95561, "Apple of My Eye", 38, 36, 94877)
  rq(95913, "Fit for a Princess", 38, 36, 95561)
  rq(96063, "Gaseous Gold", 38, 36)
  -- Added 2026-11-25 (tools/audits/2026-11-25-riverglades.md).
  rq(94923, "Hats Off", 38, 36)
  rq(95184, "The Sharpest of Blades", 38, 36, 95156)
  rq(96009, "High Stakes", 38, 36, 95943)
  -- Brother Lowley's chain starts with 20 Mageweave Cloth (Wound Dressings): optional, like the sharpening stones.
  for _, id in ipairs({ 96081, 96082, 96083, 96084, 95184 }) do quest[id].optional = true end
  rq(96067, "Rock 'em and Sock 'em", 40, 36, 96063)
  B.elite(94679, "Snargl")
  B.elite(95986, "Ombassa")

  section("riverglades-farholde", "Riverglades: Farholde Keep and the Plains", M.riverglades, 36, 41, sources, {
    action("goto", rg(nil, 20.5, 69.5),
      "From Lakeshire, take the hill path east of the cave around 76.0, 35.5 in Galadell Valley. From the Swamp, follow the northeast shore. From Tanaris, take the Steamwheedle barge.",
      { skipOn = M.riverglades }),
    accept(95147, rg("Scout Bolain", 23.6, 67.8), "Scout Bolain hides near the pass, east of the gnoll hills."),
    finish(95147, dalton, "Follow the road east to Southern Watch and find Captain Dalton."),
    accept(94678, dalton), accept(94679, dalton),
    accept(94857, rg("Curly", 46.0, 71.0), "Ride north-east and find Curly by the fallen trees."),
    finish(94857, rg("Hurley", 41.4, 64.4), "Hurley is at Turner's Logging Camp, to the north."), accept(94861, rg("Hurley", 41.4, 64.4)),
    finish(94861, halligan, "Walk with Hurley to Halligan Turner in the camp."),
    accept(94842, halligan, "Halligan wants plant food: crawfish shells, fresh manure and murloc heads. All three are south of here."),
    accept(94931, halligan, "His stolen saws are in crates at the gnoll camps in the Bristle Hills."),
    B.objectivePart(94842, 1, rg(nil, 42.6, 66.4), "Kill Jumbo Crawfish along the stream south of the camp for their shells.",
      "Jumbo Crawfish Shells"),
    accept(94614, benjy, "Ride east to Wheeler's Grange. Benjy Wheeler wants the Mudfin murlocs on the river thinned."),
    B.objectivePart(94842, 2, rg(nil, 45.6, 80.7), "Ride south-west to the Meadowsbrook farm and pick up fresh manure around it.", "Fresh Manure"),
    accept(94999, eleanor, "Eleanor Holmsby is inside the farmhouse."),
    accept(94923, robbie, "Her son Robbie lost his hat in the river."),
    action("goto", mudfin, "Ride east to the Mudfin murlocs along the river."),
    along(objective(94923, rg("Hollow Clam Shell", 49.3, 78.7), "Robbie's hat is in a hollow clam shell on the riverbank.", "Robbie's Hat"), 94614, 94842),
    along(B.objectivePart(94842, 3, mudfin, "Kill Mudfin murlocs for their heads.", "Mudfin Murloc Heads"), 94614, 94923),
    along(objective(94614, mudfin, "Kill Mudfin Oracles and Warriors for Benjy.", "8 Mudfin Oracles", "8 Mudfin Warriors"), 94842, 94923),
    finish(94923, robbie, "Ride back west to the farm and give Robbie his hat."),
    finish(94999, rg("Watcher Fredericks", 36.4, 75.8), "Take Eleanor's delivery to Watcher Fredericks just west of Southern Watch."),
    action("goto", rg(nil, 20.0, 71.0), "Ride west into the Bristle Hills, where the gnolls camp."),
    along(objective(94678, rg(nil, 17.4, 71.8), "Clear Redridge Brutes, Mystics and Trappers in the gnoll camps.",
      "8 Redridge Mystics", "8 Redridge Trappers", "6 Redridge Brutes"), 94931, 94679),
    along(objective(94931, rg("Stolen Tools", 18.6, 69.8), "Open Stolen Tools in the western gnoll camps for Halligan's saw blades.", "8 Saw Blades"), 94678),
    objective(94679, rg("Snargl", 16.1, 73.4), "Snargl, an elite, leads the gnolls from a cave at the west end of the hills. Kill him for his snout.",
      "Snargl's Snout"),
    finish(94678, dalton, "Ride back east to Captain Dalton at Southern Watch."), finish(94679, dalton),
    accept(95148, dalton, "Dalton's report on the gnolls goes to Demar Brant at Farholde Keep."),
    finish(94842, halligan, "Ride north to Turner's Logging Camp."), finish(94931, halligan), accept(94843, halligan),
    objective(94843, rg("Loamy Soil", 39.7, 62.9), "Plant Halligan's saplings in the patches of loamy soil around the camp.", "5 Saplings Planted"),
    finish(94843, halligan),
    finish(94614, benjy, "Ride east to Wheeler's Grange and tell Benjy the murlocs are dealt with."),
    action("goto", brant, "Follow the road east to Farholde Keep."),
    finish(95148, brant, "Knight Commander Demar Brant holds the keep's hall."),
    B.optional(finish(94929, brant, "Give Demar Brant the Shipment to Farholde Keep from Watcher Biggs.")),
    B.optional(finish(95315, brant, "Give Demar Brant Captain Nials's correspondence from Refuge Pointe.")),
    accept(94613, brant),
    accept(95156, ember, "Ember Bladewhisper, in the courtyard, wants hay from Wheeler's Grange."),
    accept(95943, bertrand, "Bertrand Ironbrow lost a foreman's crate on the plains north of Wheeler's Grange."),
    accept(95330, cassandra, "Cassandra Wheeler has farm goods for Halligan Turner. You will pass his camp again later."),
    taxi("getfp", rg("Gretchen Mayberry", 60.6, 81.6), farholdeFlight, "Learn the Farholde Keep flight path from Gretchen Mayberry at the west gate."),
    accept(95603, rowland, "Sister Rowland tends the chapel south of the keep."),
    objective(95603, rg(nil, 61.34, 84.84), "Kill the Roosting Duskbats in the chapel's bell tower.", "5 Roosting Duskbats"),
    finish(95603, rowland), accept(95613, rowland),
    action("buy", marla, "Buy 5 Holy Candles from Marla Bell, just south of the chapel.", { item = 17028, count = 5, name = "Holy Candle", forQuest = 95613 }),
    finish(95613, rowland), accept(95615, rowland),
    objective(95615, rg("Burned Memorial Candle", 61.97, 83.67), "Replace the memorial candles on the graves in the chapel yard.", "3 Candles Placed"),
    finish(95615, rowland),
    finish(94613, benjy, "Ride west to Wheeler's Grange and find Benjy Wheeler."),
    accept(94615, benjy),
    along(objective(94615, rg(nil, 54.3, 77.9), "Search south of the Wheeler stables for signs of the missing horses.", "Evidence Found"), 95156),
    along(objective(95156, rg("Hay Bale", 54.85, 75.86), "Take three Bundles of Hay from the hay bales around the grange for Ember.", "3 Bundles of Hay"), 94615),
    finish(94615, benjy), accept(94617, benjy), accept(94618, benjy),
    along(objective(94617, rg("Sootfur", 54.25, 85.82), "Sootfur, a coyote, lairs in a small cave in the hills south of the farm. "
      .. "Kill it inside and take its pelt.", "Sootfur's Pelt"), 95913),
    finish(94618, rg("Lost Horse", 53.8, 66.4), "Find the lost horse north of the farm and give it Benjy's feed."),
    accept(94992, rg("Lost Horse", 53.8, 66.4)),
    note(objective(94992, rg("Lost Horse", 53.8, 66.4), "Lead the horse home. Coyote Prowlers come for it on the way: fight them off.", "Horse Rescued"),
      "Coyote Prowlers from a published guide's route; the objective wording needs an in-game check."),
    finish(94617, benjy), finish(94992, benjy),
    accept(94924, cornelius, "Ride north to Terral's Watch. Watcher Cornelius wants the Rog'mar poachers stopped."), accept(94925, cornelius),
    accept(95983, rg("Picked Carcass", 61.6, 58.9), "Look at the picked carcass just north of the watchtower."),
    objective(95983, rg(nil, 61.6, 58.9), "Kill the Low Plains Buzzards picking at the carcass.", "Low Plains Buzzards"),
    finish(95983, cornelius), accept(95984, cornelius),
    along(objective(94925, rg(nil, 60.1, 53.0), "Hunt Wildplains lions north of the tower for their hides.", "8 Lion Hides"), 94924, 95984),
    along(objective(94924, rg(nil, 61.0, 50.0), "Kill Rog'mar Poachers on the plains farther north.", "12 Rog'mar Poachers"), 94925, 95984),
    along(objective(95984, rg(nil, 57.4, 58.5), "Find a Roving Tallstrider on the plains west of the tower.", "Tallstrider Song"), 94924, 94925),
    objective(95943, rg("Foreman's Crate", 51.1, 57.2), "Ride west to the broken wheelbarrow and take Bertrand's crate from it.", "Foreman's Crate"),
    finish(94924, cornelius, "Ride back to Watcher Cornelius at Terral's Watch."), finish(94925, cornelius), finish(95984, cornelius),
    accept(95064, cornelius), accept(95426, cornelius), accept(94928, cornelius), accept(95986, cornelius),
    withItem(271779, objective(95986, rg("Ombassa", 59.4, 53.9),
      "On the hill north of the tower, use the Tallstrider Call to bring out Ombassa, an elite lion, and defeat it.", "Ombassa")),
    action("goto", rg(nil, 59.0, 35.5), "Go north toward Rog'mar. Keep clear of the Horde town itself."),
    along(objective(95064, rg(nil, 59.0, 35.5), "Kill Rog'mar Trainees at the training camps north of the plains.", "12 Rog'mar Trainees"), 95426),
    along(objective(95426, rg(nil, 60.0, 33.0), "Take Horde supply shipments from the training camps.", "8 Horde Supply Shipments"), 95064),
    finish(95064, cornelius, "Ride back south to Cornelius."), finish(95426, cornelius), finish(95986, cornelius),
    accept(95066, cornelius, "Keep his report on Rog'mar for Demar Brant."),
    action("goto", sleebo, "Ride north-east along the road to Sleebo Fizzlespout's camp."),
    accept(96063, sleebo, "Sleebo wants marsh gas from the pools on the plains."),
    objective(96063, rg(nil, 61.96, 58.18), "Loot Marsh Gas Vials from the vents beside the pools southwest of Sleebo.", "8 Marsh Gas Vials"),
    finish(96063, sleebo, "Ride back to Sleebo's camp on the road to Powderfuse Port."), accept(96067, sleebo),
    note(objective(96067, rg("G45-B4G", 68.3, 48.7), "Fight Sleebo's machine, G45-B4G, beside his camp.", "G45-B4G tested"),
      "Spot from the Horde route's published guide data; the objective text is not published."),
    finish(96067, sleebo),
    action("goto", friz, "Follow the road east to Powderfuse Port on the coast."),
    finish(94928, friz, "Friz Frazzlespark buys the lion hides."), B.optional(finish(93443, friz, "Hand over the lost crate from Stranglethorn.")),
    B.optional(finish(94841, friz, "Hand over the lost crate from Nijel's Point.")),
    B.optional(finish(95144, friz, "Deliver Fizzgrimble's crate from Gadgetzan.")),
    finish(95327, friz, "If you recovered Ruzzgot's shipment in Stranglethorn, bring Friz the news."),
    finish(97332, whizzbuzz, "Give Wharfmaster Whizzbuzz the replacement package from Booty Bay."),
    accept(95059, friz, "Friz has a crate for Demar Brant."),
    accept(95118, whizzbuzz), accept(95121, fimbo),
    accept(95988, zizplink, "Innkeeper Zizplink wants the makings of a drink: crawler spittle, and three goods from the port's merchants that you buy once you have it."),
    accept(95254, rg("WANTED!", 78.5, 53.9), "Read the wanted poster by the inn."),
    along(B.objectivePart(95988, 1, rg(nil, 82.0, 47.0), "Kill Shore Crawlers on the beach north-east of the port for their spittle.", "3 Crawler Spittle"), 95121, 95254),
    along(B.objectivePart(95121, 2, rg(nil, 82.0, 47.0), "Loot Sand Crawler Meat from crawlers along the beach.", "6 Sand Crawler Meat"), 95988),
    action("buy", rg("Krikshank", 76.8, 51.1), "Walk back into the port on your way south and buy Expired Poison from Krikshank on the north side.", { item = 271654, count = 1, name = "Expired Poison", forQuest = 95988 }),
    action("buy", rg("Kor'gar", 77.7, 51.2), "Buy Goblin Degreaser from Kor'gar next to him.", { item = 271653, count = 1, name = "Goblin Degreaser", forQuest = 95988 }),
    action("buy", rg("Gritta Chumwater", 78.4, 55.0), "Buy Fresh Chum from Gritta Chumwater beside the inn.", { item = 271657, count = 1, name = "Fresh Chum", forQuest = 95988 }),
    finish(95988, zizplink, "Hand Zizplink the spittle and the three goods now, so they don't ride along to the murloc camps."),
    along(B.objectivePart(95121, 1, rg(nil, 74.2, 67.2), "Go south along the shore to the murloc camps and loot their eyes.", "12 Murloc Eyes"), 95118),
    along(objective(95118, rg(nil, 72.4, 69.5), "Kill the murloc oracles and warriors in the same camps.", "8 Murloc Oracles", "8 Murloc Warriors"), 95121),
    along(objective(95254, rg("Trapclaw", 84.4, 51.1), "On the way back, look for Trapclaw, a big red crab that walks the sea floor "
      .. "east of the port. Swim out and kill it under water.", "Trapclaw's Claw"), 95121),
    finish(95254, fimbo), finish(95118, whizzbuzz), finish(95121, fimbo),
    action("goto", brant, "Ride southwest along the road from Powderfuse Port to Farholde Keep."),
    finish(95059, brant), finish(95066, brant), finish(95156, ember),
    B.ifItems({ { 7964, 8 } }, accept(95184, ember, "You carry 8 Solid Sharpening Stones: Ember has a quick quest for them.")),
    B.ifReady(finish(95184, ember)),
    finish(95943, bertrand), accept(96009, bertrand, "Bertrand now wants wood bundles from Turner's Logging Camp."),
    finish(95330, halligan, "Ride west to Turner's Logging Camp and give Halligan the farm goods."),
    objective(96009, rg("Bundle of Wood", 39.2, 61.7), "Pick up the bundles of wood around the logging camp.", "10 Wood Bundles"),
  }, { alternate = true, suggest = { "riverglades-shroud", "dustwallow-40" } })

  rq(94829, "What We Lost", 40, 36)
  rq(94858, "All That's Left", 40, 36, 94829)
  rq(94877, "Saving Sunnyglade", 40, 36)
  rq(94881, "Curious Trinkets", 38, 36)
  rq(94885, "Field Marshal's Log", 40, 36)
  rq(94887, "Saving Marshal Ryan", 47, 36, 94885)
  rq(94892, "Dying Wish", 47, 36, 94887)
  rq(94893, "Delivering Closure", 47, 36, 94892)
  rq(94884, "An Unsettling Discovery", 41, 36, 95562)
  rq(95562, "Cut Off the Heads", 41, 36, { 95642, 95643 })
  rq(95642, "Abominable Magics", 40, 36)
  rq(95643, "Indiscriminate Purge", 40, 36)
  rq(94961, "Biting the Hand", 40, 36)
  rq(94963, "Biting the Hand", 40, 36, 94961)
  rq(94886, "The Western Front", 44, 38, 94879)
  rq(94888, "No Soldier Left Behind", 44, 38, 94886)
  rq(94889, "Carving a Path", 44, 38, 94886)
  rq(96015, "A Miner Problem", 43, 38, 94886)
  rq(94890, "Bring Me His Head", 46, 38, { 94888, 94889 })
  B.elite(94890, "Overlord Kilgar")
  rq(94891, "News to Farholde", 46, 38, 94890)
  rq(94907, "A Small Favor", 44, 36, 94881)
  rq(94983, "Twilight Mementos", 42, 38, 94890)
  rq(94984, "Tome of Twilight", 44, 39, 94907)
  rq(94982, "Eye of Mugg", 45, 40, 94891)
  rq(94894, "The Twilight Threat", 45, 38)
  rq(96125, "In Need of Relief", 43, 38, { 94924, 94925, 95984 })
  rq(96126, "An Ogre's Captive", 44, 38, 96125)
  rq(94927, "Dunston Checks Out", 44, 38, 96126)
  rq(94926, "Drop the Hammer", 45, 38)
  quest[94926].startItem = 266889
  rq(95912, "WANTED: Blademaster Kaijo", 42, 38)
  B.elite(95912, "Blademaster Kaijo")
  rq(95991, "WANTED: Ghostmaw", 42, 38)
  rq(95119, "Unfriendly Competition", 43, 38)
  rq(95122, "Unchecked Expansion", 44, 38, 95119)
  rq(95123, "A Blast Ye Scurvy Dogs!", 44, 38, 95119)
  rq(95165, "See Ya, Scallywags!", 44, 38, { 95122, 95123 })
  rq(95124, "Admiral Lamora", 45, 38, { 95122, 95123 })
  rq(95288, "Smuggler's Paradise", 43, 38)
  rq(95293, "Smuggler's Special", 42, 38, 95288)
  rq(95294, "Smuggler's Bargain", 42, 38, 95293)
  rq(94879, "Scraps of Knowledge", 40, 36)
  rq(95934, "Proof of Profit", 42, 36)
  rq(95935, "Hail the Dragonslayer", 43, 36)
  quest[95935].startItem = 271612
  quest[94885].startItem = 266427
  B.elite(95562, "Chogg'Zac")
  B.elite(95991, "Ghostmaw")
  rq(95260, "Terrors From the Deep", 42, 38)
  rq(95261, "It Takes Guts", 42, 38, 95260)
  rq(95267, "The Monster Surfaces", 42, 38, 95261)
  rq(95120, "WANTED: Old Rot-Chum", 42, 36)
  B.elite(95120, "Old Rot-Chum")
  rq(95792, "Clear 'em Out", 42, 36)
  local krol = "dungeon-krol-dok-stronghold"
  local function relief(step) return B.with({ ifDone = 95984 }, step) end
  -- Claire stands in the lower cave under Sunnyglade, right below the farm (Zygor's Forever guide:
  -- down the stairs at 49.9, 46.1, then the hole at 47.7, 49.4). The arrow leads that way in.
  local function underground(step, deep)
    local way = { { 49.89, 46.06 } }
    if deep then way[2] = { 47.70, 49.42 } end
    return B.with({ path = way }, step)
  end

  section("riverglades-shroud", "Riverglades: Sunnyglade and the Twilight's Shroud", M.riverglades, 40, 46, sources, {
    taxi("fly", B.at(nil, 60.6, 81.6, 2548), farholdeFlight, "Fly to Farholde Keep."),
    B.optional(finish(96009, bertrand, "Give Bertrand Ironbrow the wood bundles from the logging camp.")),
    accept(94877, brant, "Knight Commander Demar Brant wants Sunnyglade freed from the Twilight's Hammer."),
    accept(94881, ashe), accept(94879, ashe, "Ashe Amberhall also wants the Twilight's pages from Sunnyglade."),
    accept(95912, rg("Wanted", 65.9, 81.1), "Read the wanted poster in the keep's courtyard."),
    accept(95991, rg("WANTED!", 65.6, 80.9)),
    -- Cornelius offers In Need of Relief only after Hunting the Hunters, A Fur Trade and Song of the Strider
    -- (the Farholde chapter hands them in together); without them the Dunston chain is left out.
    relief(accept(96125, cornelius, "Stop at Terral's Watch on the way north.")),
    action("goto", elbrim, "Ride north to the farms at Sunnyglade."),
    accept(94829, elbrim, "Farmer Elbrim waits outside his ruined farm."),
    along(objective(94829, rg("Loose Soil", 47.9, 44.4), "Dig in the loose soil around the farm and kill the Twilight Raiders nearby.", "5 Lost Belongings"),
      94877, 94881),
    finish(94829, elbrim), accept(94858, elbrim),
    objective(94858, rg("Converted Farmer", 53.4, 45.0), "Look for what is left of Elbrim's family among the converted farmers east of the farm.", "Converted Farmer"),
    finish(94858, elbrim),
    accept(94961, fuzzle, "Find Fuzzle in the cage at the south end of Sunnyglade."),
    along(objective(94877, twilight, "Defeat Twilight Shadowmancers, Neophytes and Raiders around Sunnyglade.",
      "8 Twilight Shadowmancers", "8 Twilight Neophytes", "8 Twilight Raiders"), 94881, 94961, 94885),
    along(objective(94881, twilight, "Loot trinkets from the Twilight cultists.", "25 Twilight Trinkets"), 94877, 94961),
    along(objective(94961, twilight, "Loot Twilight Finger Bones from the cultists for Fuzzle.", "20 Twilight Finger Bones"), 94877, 94881),
    along(objective(94879, twilight, "Pick up five Twilight Pages around the cultists' camps for Ashe.", "5 Twilight Pages"), 94877, 94881),
    withItem(266427, accept(94885, nil, "A cultist carries the Field Marshal's log. Read it when it drops.")),
    -- The cave under Sunnyglade in one visit (Michael, 2026-12-05: the guide sent him down to Claire,
    -- then straight back out to Fuzzle and down again, twice): every cave step first, then Fuzzle, whose
    -- cage stands right above the cave, on the way out. A character already in the cave with Fuzzle's
    -- quest still open finishes the cave first too.
    underground(accept(95642, claire, "Now the cave. Apprentice Claire is in the cave under Sunnyglade: go down the stairs east of the farm, "
      .. "then jump down the hole inside the cave. She stands on the lower level."), true),
    underground(accept(95643, claire), true),
    along(underground(objective(95643, rg(nil, 47.19, 51.31), "Kill the Empowered Brutes and Twilight Ritualists in the cave.",
      "5 Empowered Brutes", "5 Twilight Ritualists")), 95642),
    along(underground(objective(95642, rg(nil, 47.19, 51.31), "Use Claire's Crystal Catalyst near their corpses and on the purple "
      .. "ritual circles on the cave floor.", "Fill the Crystal Catalyst 25 times")), 95643),
    underground(finish(95642, claire, "Follow the cave path back up and jump down the hole to Claire."), true),
    underground(finish(95643, claire), true), underground(accept(95562, claire, "Claire now wants Chogg'Zac's heads."), true),
    underground(objective(95562, rg("Chogg'Zac", 44.8, 51.2), "Chogg'Zac, an elite two-headed ogre, lurks in the caves beneath Sunnyglade. Bring a partner.",
      "Chogg'Zac's Heads")),
    underground(finish(95562, claire, "Take Chogg'Zac's heads back to Claire."), true),
    underground(accept(94884, claire, "Claire's findings go to Ashe Amberhall at Farholde Keep."), true),
    finish(94961, fuzzle, "Back up the stairs: Fuzzle's cage is at the south end of Sunnyglade, right above the cave."), accept(94963, fuzzle),
    objective(94963, rg("Fuzzle's Treasure", 41.7, 47.7), "Follow Fuzzle to its hidden treasure. At the stash Fuzzle turns on you with "
      .. "two friends: kill them.", "Fuzzle's Treasure"),
    finish(94963, rg("Fuzzle's Treasure", 41.7, 47.7)),
    objective(95912, rg("Blademaster Kaijo", 57.4, 36.6), "Blademaster Kaijo trains warriors north of Sunnyglade. Kill him for the bounty.", "Kaijo's Blade"),
    B.optional(action("collect", rg("Komuk", 68.6, 34.5),
      "Komuk is elite. With a group, look for him patrolling the hills between Rog'mar and Bolder'ok and loot his warmaul. Use Next to skip.",
      { item = 266889, count = 1, name = "Komuk's Warmaul", unlessDone = 94926 })),
    withItem(266889, accept(94926, nil, "Read Komuk's Warmaul to start the quest.")),
    action("goto", rg(nil, 66.0, 22.0), "Ride north to the ogre camp at Bolder'ok."),
    relief(finish(96125, dunston, "Find Dunston Willis, held by the ogres in a small cave at the north end of Bolder'ok.")), relief(accept(96126, dunston)),
    relief(objective(96126, rg("Gronok the Butcher", 67.6, 19.2), "Kill Gronok the Butcher and take the key to Dunston's shackles.", "Shackle Key")),
    relief(finish(96126, dunston)), relief(accept(94927, dunston)),
    relief(objective(94927, dunston, "Escort Dunston out of the cave and south out of Bolder'ok. Fight off the ogres that chase you.", "Dunston Escorted")),
    -- Ghostmaw on the way south (Michael, 2026-12-05: hunting him before the cave sent him back up to
    -- Sunnyglade): his river runs from the waterfall above Rog'mar down to Wheeler's Grange, by the keep.
    B.with({ points = B.GHOSTMAW_RIVER, mobs = { "Ghostmaw" } }, objective(95991, rg("Ghostmaw", 63.4, 37.2),
      "On the way back south, hunt Ghostmaw, an elite white crocolisk. He swims the middle river from the waterfall above "
      .. "Rog'mar down past Sunnyglade to Wheeler's Grange and back: follow the river south and the arrow sweeps it. Bring a partner.",
      "Ghostmaw's Fang")),
    relief(finish(94927, cornelius, "Report to Watcher Cornelius at Terral's Watch.")),
    -- Left over from the Farholde chapter (Michael, 2026-12-05: at 43 his log still held Foal Play, Freshwater
    -- Fiends, Stun 'Em and Stick 'Em and Gnoll Infestation): each step shows only while the quest is in your
    -- log, where this chapter already passes. The river leg ends at Wheeler's Grange, the gnolls by Gelinda.
    B.optional(objective(94615, rg(nil, 54.3, 77.9), "Still carrying Foal Play? Search south of the Wheeler stables for signs of the missing horses.",
      "Evidence Found")),
    B.optional(objective(95156, rg("Hay Bale", 54.85, 75.86), "Still carrying Stun 'Em and Stick 'Em? Take three Bundles of Hay from the hay bales around the grange.",
      "3 Bundles of Hay")),
    B.optional(objective(94614, mudfin, "Still carrying Freshwater Fiends? Kill Mudfin Oracles and Warriors along the river just south-west of the grange.",
      "8 Mudfin Oracles", "8 Mudfin Warriors")),
    B.optional(finish(94615, benjy, "Give Benjy Wheeler what you found.")), B.optional(finish(94614, benjy)),
    action("goto", brant, "Ride south to Farholde Keep."),
    finish(94877, brant),
    finish(94926, brant, "Show Komuk's warmaul to Demar Brant."),
    finish(94885, brant), accept(94887, brant),
    finish(94881, ashe), finish(94879, ashe), finish(94884, ashe), accept(94907, ashe),
    B.with({ ifDone = 94879 }, accept(94886, brant, "Now that Ashe has the Twilight pages, Brant sends you west to Sergeant Riftan.")),
    finish(95912, ember, "Ember Bladewhisper stands by the keep: claim Kaijo's bounty now."),
    B.with({ ifDone = 94877 }, B.ifItems({ { 4338, 20 } }, accept(96081, lowley,
      "Brother Lowley needs 20 Mageweave Cloth for wound dressings."))),
    B.ifReady(finish(96081, lowley)),
    B.with({ ifDone = 96081 }, accept(96082, lowley)),
    objective(96082, lowley, "Bandage the wounded soldiers around Brother Lowley.", "3 Wounded Soldiers Bandaged"),
    finish(96082, lowley), B.with({ ifDone = 96082 }, accept(96083, lowley)),
    finish(96083, rowland), B.with({ ifDone = 96083 }, accept(96084, rowland)),
    B.with({ ifDone = 94877 }, accept(95561, tessa, "Tessa wants fresh apples from the chapel grounds.")),
    objective(95561, rg(nil, 62.6, 83.0), "Pick up fresh apples around the chapel.", "6 Fresh Apples"),
    finish(95561, tessa), B.with({ ifDone = 95561 }, accept(95913, tessa)),
    objective(95913, rg(nil, 54.86, 84.63), "Hunt the Plains Coyotes on the hills west of the chapel.", "3 Coyote Pelts"),
    finish(95913, tessa),
    B.optional(finish(95156, ember)), finish(95991, rg("Wheatley", 63.6, 85.0)),
    action("goto", riftan, "Ride west to the Twilight's Shroud and find Sergeant Riftan at the edge of the fog."),
    finish(94886, riftan), accept(94888, riftan), accept(94889, riftan), accept(96015, riftan),
    along(objective(94889, rg(nil, 29.6, 44.2), "Fight through the Twilight Fanatics, Corrupters and Champions in the Shroud.",
      "8 Twilight Fanatics", "8 Twilight Corrupters", "8 Twilight Champions"), 94888, 94907, 96015),
    along(objective(94888, rg(nil, 28.5, 43.1), "Free the captured Farholde Scouts: open the metal cages that hold them in the Shroud.",
      "5 Farholde Scouts"), 94889, 96015),
    along(objective(94907, rg(nil, 26.6, 47.8),
      "Climb to the top of the tower and use the conduit there to summon a Twilight Thrall. Weaken it, then use Amberhall's Soulstone before it dies.", "Twilight Thrall captured"), 94889),
    B.with({ path = { { 27.52, 36.51 } } }, objective(96015, rg(nil, 27.0, 35.6), "Defeat the Ogre Miners and their Twilight Subjugators "
      .. "inside the Forlorn Pit, the mine in the north of the Shroud. Its entrance is at 27.5, 36.5.",
      "5 Ogre Miners", "5 Twilight Subjugators")),
    objective(94887, ryan, "Find Marshal Ryan deep in the Shroud.", "Marshal Ryan"),
    finish(94887, ryan), accept(94892, ryan),
    finish(94888, riftan), finish(94889, riftan), finish(96015, riftan), accept(94890, riftan),
    note(objective(94890, rg("Overlord Kilgar", 26.6, 44.8), "Overlord Kilgar commands the Shroud. Bring a group or come back at 46.", "Kilgar's Head"),
      "Likely a group fight; check in game."),
    finish(94890, riftan), accept(94891, riftan),
    forDungeon(B.with({ ifDone = 94890 }, accept(94983, riftan, "Riftan now wants bangles from the Twilight's Hammer inside Krol'dok.")), krol),
    action("goto", brant, "Ride back east to Farholde Keep."),
    finish(94891, ashe), finish(94892, brant), finish(94907, ashe),
    forDungeon(accept(94984, ashe, "Ashe's next task, Nar'gurk, is inside Krol'dok Stronghold."), krol),
    accept(94893, brant),
    accept(94894, brant, "Brant also wants Highlord Bolvar warned. Keep the report until you fly to Stormwind at the end."),
    withGuide("dungeon-krol-dok-stronghold", forDungeon(B.with({ ifDone = 94891 }, accept(94982, brant,
      "After News to Farholde, Brant wants the Eye of Mugg from Krol'dok Stronghold.")), krol)),
    action("goto", friz, "Ride northeast along the road to Powderfuse Port for the pirates on the east coast."),
    B.with({ ifDone = 94928 }, accept(95288, friz, "After A Few Furs for Friz, pick up her errand to recover smuggled goods.")),
    accept(95120, rg("WANTED!", 78.5, 53.9), "Read the wanted poster by the inn: Old Rot-Chum, an elite, swims the south shore."),
    accept(95119, whizzbuzz, "Wharfmaster Whizzbuzz wants the Eastsea pirates' crews thinned out."),
    accept(95260, rg("Painted Hide", 72.3, 61.8), "Ride south along the shore and look at the painted hide on the beach."),
    objective(95120, rg("Old Rot-Chum", 77.4, 72.2), "Old Rot-Chum roams the south shore beyond the hide. Bring a partner.", "Proof of Old Rot-Chum"),
    finish(95260, argo, "Ride back to Powderfuse Port and show the hide to Argo Brinewhistle on the docks."), accept(95261, argo),
    finish(95120, whizzbuzz),
    along(objective(95119, rg(nil, 85.4, 37.9), "Kill Eastsea Buccaneers and Musketeers along the pirate shore farther north.",
      "10 Eastsea Buccaneers", "10 Eastsea Musketeers"), 95288),
    B.with({ ifDone = 94928 }, along(objective(95288, rg(nil, 85.4, 37.9), "Loot smuggled goods from the same pirates.", "8 Smuggled Goods"), 95119)),
    finish(95119, whizzbuzz, "Ride back to Whizzbuzz at the port."), accept(95122, whizzbuzz), accept(95123, whizzbuzz),
    B.with({ ifDone = 94928 }, finish(95288, friz)), B.with({ ifDone = 95288 }, accept(95293, friz,
      "Friz has a special delivery for Captain Bentcoin. You pass him at the pirate shore later.")),
    along(B.with({ path = { { 81.35, 41.54 } } }, objective(95122, rg(nil, 78.5, 34.5), "Take the path up the mountain north of the port and "
      .. "over it to Windstead. Kill the Eastsea Raiders and Bombardiers there.",
      "8 Eastsea Raiders", "8 Eastsea Bombardiers")), 95123, 95261),
    along(objective(95123, rg(nil, 79.5, 32.9), "Take Eastsea Powder Kegs around Windstead. Check the basement under the roofless house.",
      "5 Eastsea Powder Kegs"), 95122),
    B.objectivePart(95261, 1, rg(nil, 69.0, 26.0), "If you still need entrails, hunt the paletusks or prowlers west of Windstead.",
      "15 Beast Entrails"),
    B.objectivePart(95261, 2, rg(nil, 76.8, 26.7), "Enter the ogre cave northwest of Windstead and pick Rotflesh Mushrooms inside.",
      "8 Rotflesh Mushrooms"),
    finish(95122, whizzbuzz, "Ride back over the mountain path to the port."), finish(95123, whizzbuzz), accept(95165, whizzbuzz), accept(95124, whizzbuzz),
    finish(95261, argo), accept(95267, argo),
    B.with({ ifDone = 95288 }, finish(95293, rg("Captain Bentcoin", 91.3, 39.7), "Ride north-east along the shore and deliver Friz's special to Captain Bentcoin "
      .. "on the top deck of the ship.")),
    B.with({ ifDone = 95293 }, accept(95294, rg("Captain Haynes", 91.2, 39.8), "Captain Haynes, beside him on the top deck, has an offer for Friz.")),
    note(B.objectivePart(95165, 3, rg(nil, 91.1, 39.4), "One Eastsea boat lies right here. Board it and plant a charge on the cannon ammunition on its middle deck.", "Third charge planted"),
      "Boat spots from the published guides' routes; the objective names are not published."),
    along(note(B.objectivePart(95165, 2, rg(nil, 90.6, 29.6), "Ride north to the boat by Lamora's camp and plant a charge on its middle deck.", "Second charge planted"),
      "Boat spot from the published guides' routes."), 95124),
    note(objective(95124, rg("Admiral Lamora", 90.6, 29.2), "Kill Admiral Lamora on the top deck of his ship and take his key. Open the Admiral's Treasure Chest on the bottom deck.",
      "Admiral Lamora", "Lamora's Loot"), "Group size needed is unknown; check in game."),
    note(B.objectivePart(95165, 1, rg(nil, 88.3, 25.8), "Plant your last charge on the middle deck of the boat farther north-west along the shore.", "First charge planted"),
      "Boat spot from the published guides' routes."),
    finish(95165, whizzbuzz, "Ride back to Powderfuse Port."), finish(95124, whizzbuzz),
    B.with({ ifDone = 95293 }, finish(95294, friz)),
    withItem(268647, objective(95267, rg("Monstrous Threshadon", 74.4, 72.2),
      "Ride south and use Argo's bait in the water by the wreckage, then kill the Monstrous Threshadon.", "Monstrous Threshadon")),
    finish(95267, argo, "Ride back to Argo with the sea monster's head."),
    finish(96084, rowland, "Give Sister Rowland the water sample, over at the chapel."),
    accept(95792, gelinda, "Ride west past Southern Watch. Gelinda Coppergleam, south-west of it, wants the dragon whelps cleared."),
    accept(95934, gelinda, "She also wants a piece of Cubic Draconia from the same hills."),
    along(B.with({ path = { { 30.29, 69.49 } } }, objective(95792, rg(nil, 29.6, 71.4), "Kill Cinderscale Whelps and Warriors in the cave "
      .. "whose mouth is right beside her camp.", "8 Cinderscale Whelps", "4 Cinderscale Warriors")), 95934),
    along(B.with({ path = { { 30.29, 69.49 }, { 29.36, 73.01 } } }, objective(95934, rg(nil, 30.12, 73.33), "Follow the cave path up "
      .. "to its upper level and take the piece of Cubic Draconia there.", "Cubic Draconia")), 95792),
    B.optional(note(B.with({ path = { { 30.29, 69.49 } } }, action("collect", rg("Scaldaron", 31.5, 73.2), "Scaldaron, an elite dragon, waits in the cave just east of the whelps. "
      .. "With a group, kill him for his head. He respawns only about every 2 hours: if he isn't up, use Next to skip him unless you want to wait.", { item = 271612, name = "Head of Scaldaron" }),
      "Elite from the Horde route's published data; spot from the published guides' routes."))),
    withItem(271612, accept(95935, nil, "If you took the Head of Scaldaron, read it. Captain Dalton at Southern Watch wants it.")),
    finish(95792, gelinda), finish(95934, gelinda),
    B.optional(objective(94678, rg(nil, 17.4, 71.8), "Still carrying Gnoll Infestation? The gnoll camps of the Bristle Hills are just west of here: "
      .. "clear Redridge Mystics, Trappers and Brutes.", "8 Redridge Mystics", "8 Redridge Trappers", "6 Redridge Brutes")),
    B.optional(finish(94678, dalton, "Ride east to Captain Dalton at Southern Watch.")),
    finish(95935, dalton, "Ride back east to Southern Watch and give Captain Dalton the Head of Scaldaron."),
    taxi("fly", B.at("Dungar Longdrink", 71, 72.5, 1453), "Stormwind, Elwynn", "Ride back to Farholde Keep and fly to Stormwind."),
    finish(94893, at("Abigail Lawson", 50.2, 51.8, M.stormwind), "Deliver Marshal Ryan's last words to Abigail Lawson near the Cathedral."),
    finish(94894, at("Highlord Bolvar Fordragon", 80.21, 38.35, M.stormwind), "Report the Twilight threat to Highlord Bolvar in Stormwind Keep."),
  }, { alternate = true, suggest = { "feralas-44", "searing-gorge", "shendralas" } })
end


-- Desolace from Nijel's Point: the Reclaimers, the Malem family, the centaur war and the kodo graveyard.
do
  local ds = on.desolace
  local kreldig = ds("Kreldig Ungor", 66.2, 9.63)
  local vahlarriel = ds("Vahlarriel Demonslayer", 66.44, 11.82)
  local anton = ds("Brother Anton", 66.52, 7.91)
  local melkins = ds("Corporal Melkins", 66.74, 10.87)
  local pentigast = ds("Captain Pentigast", 66.66, 10.93)
  local lyshaerya = ds("Innkeeper Lyshaerya", 66.3, 6.6)
  local azore = ds("Azore Aldamort", 38.88, 27.16)
  local dalinda = ds("Dalinda Malem", 54.86, 26.13)
  local bibbly = ds("Bibbly F'utzbuckle", 62.33, 38.99)
  local smeed = ds("Smeed Scrabblescrew", 60.86, 61.86)
  local chest = ds("Karnitol's Chest", 36.11, 30.45)
  local graveyard = ds(nil, 52.5, 58.6)
  local thunderAxe = ds(nil, 55.5, 28.5)
  local nijels = { bind = "Nijel's Point" }

  q(1458, "Reagents for Reclaimers Inc.", 33, 30, 1453)
  q(1459, "Reagents for Reclaimers Inc.", 35, 30, 1458)
  q(1454, "The Karnitol Shipwreck", 39, 30, 1453)
  q(1455, "The Karnitol Shipwreck", 39, 30, 1454)
  q(1456, "The Karnitol Shipwreck", 39, 30, 1455)
  q(1457, "The Karnitol Shipwreck", 39, 30, 1456)
  q(1437, "Vahlarriel's Search", 33, 30)
  q(1465, "Vahlarriel's Search", 33, 30, 1437)
  q(1438, "Vahlarriel's Search", 33, 30, 1465)
  q(1439, "Search for Tyranis", 33, 30, 1438)
  q(1440, "Return to Vahlarriel", 33, 30, 1439)
  q(97284, "Vahlarriel's Vengeance", 36, 30, nil, true)
  q(5741, "Sceptre of Light", 33, 30)
  q(6027, "Book of the Ancients", 38, 30, 5741)
  q(6161, "Claim Rackmore's Treasure!", 36, 30)
  q(261, "Down the Scarlet Path", 39, 34)
  q(1052, "Down the Scarlet Path", 40, 34, 261)
  q(1387, "Centaur Bounty", 31, 30)
  q(1382, "Strange Alliance", 35, 30)
  q(5501, "Bone Collector", 39, 33)
  q(5561, "Kodo Roundup", 34, 30)
  q(93224, "Carved Centaur Totems", 40, 30, nil, true)
  q(79229, "Highway Robbery", 40, nil, nil, true)
  q(79235, "On the Lam", 40, nil, 79229, true)
  q(79236, "Cherry for Your Thoughts?", 40, nil, 79235, true)
  for _, id in ipairs({ 79229, 79235, 79236 }) do quest[id].optional = true end

  section("desolace-35", "Desolace: Nijel's Point", M.desolace, 35, 37, {
    "https://www.wowhead.com/forever/zone=405/desolace",
    "Cached quest records (revision 0f7d8ad)",
  }, {
    taxi("fly", B.at("Thyssiana", 89.5, 45.9, 1444), "Thalanaar, Feralas", "Fly from Theramore to Thalanaar."),
    action("goto", on.feralas(nil, 44.9, 4.0), "Follow the road west across Feralas, then take the north fork into Desolace. Stay on the road past the ogre ruins."),
    action("goto", kreldig, "Keep north on the Desolace road to Nijel's Point, high on the eastern ridge."),
    taxi("getfp", ds("Baritanas Skyriver", 64.7, 10.5), "Nijel's Point, Desolace", "Learn the Nijel's Point flight path."),
    action("sethearth", lyshaerya, "Bind at the Nijel's Point inn.", nijels),
    accept(261, anton, "Brother Anton stands just south of the inn."),
    finish(1453, kreldig, "Kreldig Ungor runs the Reclaimers' camp."), accept(1458, kreldig), accept(1454, kreldig),
    accept(1437, vahlarriel), accept(1387, melkins), accept(1382, pentigast),
    accept(93224, pentigast, "Pentigast also wants carved totems from centaur of any clan."),
    objective(1458, ds(nil, 72.5, 17.9), "Go east to the satyr grounds at Sargeron and loot claws and horns from the Hatefury satyrs.",
      "10 Hatefury Claws", "10 Hatefury Horns"),
    finish(1458, kreldig), accept(1459, kreldig),
    finish(1437, ds("Malem Chest", 56.52, 17.84), "Ride west to the burned Malem wagon and search the chest."),
    accept(1465, ds("Malem Chest", 56.52, 17.84)),
    accept(5741, azore, "Follow the road west to Azore Aldamort's tower at Ethel Rethor."),
    finish(1454, chest, "Walk down to the Karnitol shipwreck on the coast and open Karnitol's chest."), accept(1455, chest),
    accept(6161, ds("Rackmore's Log", 36.07, 30.41), "Read Rackmore's log beside the chest."),
    B.objectivePart(6161, 1, ds(nil, 33.2, 31.6), "Kill the Drysnap crabs along the shore for Rackmore's Silver Key.", "Rackmore's Silver Key"),
    action("hearth", lyshaerya, "Hearth to Nijel's Point.", nijels),
    finish(1455, kreldig), accept(1456, kreldig),
    finish(1465, vahlarriel), accept(1438, vahlarriel),
    accept(97284, vahlarriel, "Vahlarriel also wants the Burning Blade at Thunder Axe Fortress punished."),
    action("goto", thunderAxe, "Ride southwest to Thunder Axe Fortress."),
    along(objective(5741, ds("Burning Blade Seer", 55.2, 30.1), "Kill the Burning Blade Seer inside the fortress for the Sceptre of Light.", "Sceptre of Light"),
      97284, 1459),
    along(objective(97284, thunderAxe, "Clear the Burning Blade Augurs, Reavers and the rest of the fortress garrison.",
      "Burning Blade Augurs", "Burning Blade Reavers"), 5741),
    finish(1438, dalinda, "Dalinda Malem is held in the fortress's north building."), accept(1439, dalinda),
    objective(1439, ds("Tyranis Malem", 53.0, 29.1), "Find Tyranis Malem in the fortress. He has turned to the Burning Blade: kill him.", "Tyranis' Pendant"),
    finish(1439, dalinda), accept(1440, dalinda),
    objective(1440, dalinda, "Escort Dalinda out of the fortress. Clear the way first and stay close to her.", "Dalinda escorted"),
    accept(5501, bibbly, "Bibbly F'utzbuckle waits at Kormek's Hut, east of the road south."),
    action("goto", ds(nil, 69.4, 73.4), "Ride south to the Magram centaur village in the southeast."),
    along(objective(1387, ds(nil, 69.4, 73.4), "Go to the Magram village in the southeast of Desolace and kill Magram centaurs for their ears. Every kill also raises your standing with the Gelkis.", "15 Centaur Ears"), 1382, 93224),
    along(objective(93224, ds(nil, 69.0, 69.2), "The same Magram drop the carved totems.", "5 Carved Centaur Totems"), 1387, 1382),
    action("goto", ds(nil, 64.0, 91.7), "Take the road south from the Magram village into Shen'dralas through the Valley of Bones.",
      { ifOnQuest = 261, skipOn = M.shendralas }),
    objective(261, on.shendralas(nil, 32.09, 28.08), "Kill Undead Ravagers around the giant skeletons in the Valley of Bones.", "30 Undead Ravagers"),
    accept(5561, smeed, "Go north to the Kodo Graveyard. Smeed Scrabblescrew camps beside it."),
    along(withItem(13892, objective(5561, graveyard, "Use the Kodo Kombobulator on one Ancient or Dying Kodo, lead it to Smeed and wait for his acknowledgement. Talk to that Tamed Kodo to get credit before fetching the next; repeat five times.",
      "5 Tamed Kodos")), 5501, 1459),
    along(objective(5501, graveyard, "Pick up kodo bones from the ground in the graveyard.", "10 Kodo Bones"), 5561, 1459),
    along(objective(1459, ds(nil, 52.2, 57.5), "Kill Scorpashi scorpids around the graveyard for venom, and Aged Kodos for their hides.",
      "7 Scorpashi Venom", "3 Aged Kodo Hides"), 5561, 5501),
    finish(5561, smeed),
    accept(79229, ds("Extinguished Campfire", 47.52, 54.61), "Check the extinguished campfire just west of the Kodo Graveyard."),
    action("goto", ds(nil, 40.0, 75.0), "Ride west across the south of Desolace toward the Gelkis village."),
    finish(1382, ds("Uthek the Wise", 36.22, 79.25), "Once the Gelkis are Friendly, find Uthek the Wise in their village."),
    action("goto", bibbly, "Ride back northeast to Kormek's Hut."),
    finish(5501, bibbly), finish(79229, bibbly), accept(79235, bibbly, "Follow Bibbly's lead to Tokal in Booty Bay."),
    finish(5741, azore, "Bring the Sceptre to Azore at Ethel Rethor."), accept(6027, azore),
    objective(6027, ds("Lord Kragaru", 28.2, 6.7), "Go north along the coast to the Ranazjar Isle ogres. Lord Kragaru carries the Book of the Ancients.",
      "Book of the Ancients"),
    along(objective(1456, ds(nil, 30.8, 8.0), "Kill Slitherblade naga at the northern shore until Karnitol's Satchel drops.", "Karnitol's Satchel"), 6161),
    along(B.objectivePart(6161, 2, ds(nil, 30.8, 8.0), "The Slitherblade naga also carry Rackmore's Golden Key.", "Rackmore's Golden Key"), 1456),
    finish(6161, ds("Rackmore's Chest", 30.0, 8.71), "Open Rackmore's chest on the small isle off the coast."),
    finish(6027, azore),
    action("hearth", lyshaerya, "Hearth to Nijel's Point.", nijels),
    finish(1456, kreldig), accept(1457, kreldig, "Keep the satchel for Roetten Stonehammer in Ironforge."),
    finish(1459, kreldig), finish(261, anton), accept(1052, anton, "Keep Anton's letter for Raleigh the Devout in Southshore."),
    finish(1387, melkins), finish(93224, pentigast), finish(1440, vahlarriel), finish(97284, vahlarriel),
    taxi("fly", B.at("Baldruc", 67.5, 51.3, 1445), "Theramore, Dustwallow Marsh", "Fly to Theramore."),
  }, { suggest = { "riverglades-farholde", "theramore-33" } })
end

-- Stranglethorn at 36-38: Booty Bay, the Rebel Camp, the Kurzen compound and the Nesingwary hunts, in two loops.
do
  local st = on.stv
  local krazek = st("Krazek", 26.94, 77.21)
  local kebok = st("Kebok", 27.0, 77.13)
  local revilgaz = st("Baron Revilgaz", 27.23, 76.87)
  local crank = st("Crank Fizzlebub", 27.12, 77.21)
  local lozgil = st("Wharfmaster Lozgil", 26.35, 73.56)
  local ruzzgot = st("Caravaneer Ruzzgot", 27.37, 74.08)
  local skindle = st("Innkeeper Skindle", 27.0, 77.3)
  local gyll = st("Gyll", 27.5, 77.8)
  local yohwa = st("Sergeant Yohwa", 38.02, 3.33)
  local doren = st("Lieutenant Doren", 38.04, 3.01)
  local thorsen = st("Private Thorsen", 37.98, 3.41)
  local nimetz = st("Brother Nimetz", 37.83, 3.56)
  local hemet = st("Hemet Nesingwary", 35.66, 10.81)
  local ajeck = st("Ajeck Rouack", 35.62, 10.62)
  local erlgadin = st("Sir S. J. Erlgadin", 35.55, 10.55)
  local wendel = st("Wendel Mathers", 44.3, 7.9)
  local zimmix = st("Zimmix Sputterspark", 23.5, 12.8)
  local kurzen = st(nil, 44.9, 10.2)
  local stockpile = st(nil, 45.82, 8.18)
  local records = st("Bookie Herod's Records", 43.67, 9.37)
  local strongbox = st("Bookie Herod's Strongbox", 49.62, 7.56)
  local bloodscalp = st(nil, 25.5, 9.4)
  local bootyBay = { bind = "Booty Bay" }
  local diz = on.barrens("Wharfmaster Dizzywig", 63.35, 38.45)
  local daltry = on.duskwood("Clerk Daltry", 72.54, 46.87)
  local carevin = on.duskwood("Jonathan Carevin", 75.32, 49.02)
  local tokal = st("Tokal", 26.98, 77.29)
  local nixxrax = st("Nixxrax Fillamug", 27.04, 77.17)

  q(1040, "Passage to Booty Bay", 30, 25, 1039)
  q(1041, "The Caravan Road", 30, 25, 1040)
  q(1042, "The Carevin Family", 30, 25, 1041)
  q(1043, "The Scythe of Elune", 30, 25, 1042)
  q(1044, "Answered Questions", 30, 25, 1043)
  for id = 1040, 1044 do
    quest[id].optional, quest[id].ifDone = true, id - 1
  end
  q(1180, "Goblin Sponsorship", 37, 29, 1178)
  q(1181, "Goblin Sponsorship", 37, 29, 1180)
  q(1182, "Goblin Sponsorship", 37, 29, 1181)
  q(605, "Singing Blue Shards", 35, 30)
  q(213, "Hostile Takeover", 36, 31)
  q(198, "Supplies to Private Thorsen", 32, 30)
  q(201, "Investigate the Camp", 32, 28)
  q(616, "The Haunted Isle", 37, 32)
  q(578, "The Stone of the Tides", 37, 32, 616)
  q(601, "Water Elementals", 37, 32, 578)
  q(602, "Magical Analysis", 37, 32, 601)
  q(203, "The Second Rebellion", 33, 30)
  q(204, "Bad Medicine", 34, 30)
  q(574, "Special Forces", 38, 30, { 203, 204 })
  q(207, "Kurzen's Mystery", 38, 30, { 203, 204 })
  q(200, "Bookie Herod", 35, 30, 215)
  q(328, "The Hidden Key", 37, 30, 200)
  q(329, "The Spy Revealed!", 37, 30, 328)
  q(330, "Patrol Schedules", 37, 30, 329)
  q(331, "Report to Doren", 37, 30, 330)
  q(210, "Krazek's Cookery", 37, 32)
  q(627, "Favor for Krazek", 37, 32, 210)
  q(622, "Return to Corporal Kaleb", 37, 32, 627)
  quest[627].optional, quest[622].optional = true, true
  q(189, "Bloodscalp Ears", 35, 30)
  q(186, "Tiger Mastery", 33, 28, 185)
  q(187, "Tiger Mastery", 35, 28, 186)
  q(188, "Tiger Mastery", 37, 28, 187)
  q(191, "Panther Mastery", 33, 28, 190)
  q(192, "Panther Mastery", 38, 28, 191)
  q(194, "Raptor Mastery", 34, 28, 583)
  q(195, "Raptor Mastery", 36, 28, 194)
  q(97047, "The Cook in the Cage", 38, 30, nil, true)
  q(97048, "Returning to Port", 38, 30, 97047, true)
  q(97328, "Anything of Value", 35, 30, nil, true)
  q(97329, "Where's the Key?", 35, 30, nil, true)
  q(97331, "Zimmix's Great Escape", 35, 30, 97329, true)
  quest[97332].ifDone = 97331
  q(575, "Supply and Demand", 31, 26)
  q(577, "Some Assembly Required", 36, 31, 575)
  q(628, "Excelsior", 38, 31, 577)
  B.elite(628, "Elder Saltwater Crocolisk")
  q(95789, "Shady Saltseers", 40, 34, nil, true)
  q(95791, "The Saltseer Captain", 40, 34, nil, true)
  q(97130, "Ancient Gurubashi Secrets", 40, 34, nil, true)
  q(635, "Crystal in the Mountains", 35, 30)
  quest[635].startItem = 4614
  -- Picked up here for the 41-43 Stranglethorn chapter (QuestData4050.lua does them): the route is at
  -- their givers now and only comes back to the Rebel Camp and Nesingwary's camp at the end of that chapter.
  q(193, "Panther Mastery", 40, 28, 192)
  q(196, "Raptor Mastery", 41, 28, 195)
  q(202, "Colonel Kurzen", 40, 30, 574)
  q(205, "Troll Witchery", 40, 30, 207)
  q(1183, "Goblin Sponsorship", 37, 29, 1182)
  B.elite(193, "Bhag'thera")
  B.elite(202, "Colonel Kurzen")
  local drizzlik = st("Drizzlik", 28.29, 77.59)

  section("stv-36", "Stranglethorn: Rebels, Kurzen and Nesingwary", M.stv, 36, 38, {
    "https://www.wowhead.com/forever/zone=33/stranglethorn-vale",
    "https://polestar.guide/guides/alliance/30-40/04-stranglethorn-vale",
    "https://github.com/Questie/QuestieDB/tree/0f37b70d070470d50560b1f7d035136ed8a9666f",
    "Cached quest records (revision 0f7d8ad)",
  }, {
    action("goto", on.barrens(nil, 62.6, 37.0), "Leave Theramore west and follow the Barrens road north to Ratchet on the coast."),
    taxi("getfp", on.barrens("Bragok", 63.1, 37.2), "Ratchet, The Barrens", "Learn the Ratchet flight path."),
    finish(1178, on.barrens("Gazlowe", 62.68, 36.23), "Gazlowe has his office above the docks."),
    accept(1180, on.barrens("Gazlowe", 62.68, 36.23), "Gazlowe sends you on to Booty Bay."),
    finish(1111, diz), finish(1039, diz), accept(1040, diz),
    action("boat", on.barrens(nil, 63.7, 38.6), "Take the boat from Ratchet's dock to Booty Bay. Check the guide when it docks.",
      { name = "Ratchet - Booty Bay", skipOn = M.stv }),
    finish(1180, lozgil, "Wharfmaster Lozgil stands on the docks where the boat comes in."), accept(1181, lozgil),
    finish(1040, ruzzgot), accept(1041, ruzzgot),
    accept(605, crank, "Crank Fizzlebub waits on the inn's lower floor."),
    action("sethearth", skindle, "Bind at the Salty Sailor Tavern.", bootyBay),
    finish(98463, nixxrax, "Pass Barkeep Kelly's gossip to Nixxrax Fillamug at the tavern's bar."),
    finish(79235, tokal), accept(79236, tokal, "If you followed Bibbly's lead, Tokal wants a Cherry Grog before answering."),
    action("buy", nixxrax, "Buy one Cherry Grog from Nixxrax at the bar.", { item = 4600, count = 1, ifOnQuest = 79236 }),
    finish(79236, tokal),
    accept(198, krazek, "Krazek is inside on the top floor of the Booty Bay inn. He has supplies for the Rebel Camp."), accept(201, krazek), accept(616, krazek),
    withGuide("dungeon-drowned-city", action("note", krazek,
      "Krazek has two quests for The Drowned City. Open the dungeon checklist to plan the pickups and follow the Alliance lead-in.",
      { name = "The Drowned City" })),
    accept(213, kebok, "Kebok stands beside Krazek."), accept(189, kebok),
    finish(616, revilgaz, "Baron Revilgaz looks over the bay from the top floor of the inn."), accept(578, revilgaz),
    finish(1181, revilgaz), accept(1182, revilgaz),
    accept(575, drizzlik, "Drizzlik, a few doors east of the inn, wants two crocolisk skins from the river by Nesingwary's camp."),
    taxi("getfp", gyll, "Booty Bay, Stranglethorn", "Learn the Booty Bay flight path from Gyll, up the ramps above the inn."),
    taxi("fly", B.at("Felicia Maline", 77.49, 44.29, 1431), "Darkshire, Duskwood", "Fly to Darkshire."),
    finish(1041, daltry), accept(1042, daltry), finish(1042, carevin), accept(1043, carevin),
    objective(1043, on.duskwood(nil, 73.54, 79.13), "Look for evidence of the Scythe in Roland's Doom, south of Darkshire.",
      "Find evidence of the Scythe of Elune"),
    finish(1043, carevin, "Return to Carevin after finding the evidence. Take Answered Questions if you plan to visit Thyn'tel in Darnassus."),
    action("goto", st(nil, 38.0, 3.5), "Take the road south out of Duskwood into Stranglethorn and climb to the Rebel Camp."),
    finish(198, thorsen), accept(200, doren), accept(203, yohwa), accept(204, yohwa),
    objective(201, hemet, "Walk down to Nesingwary's Expedition: you have found the hunters' camp for Krazek.", "Hunters' Camp Found"),
    finish(5762, hemet, "Give Hemet the crate from Kravel."),
    accept(186, ajeck), accept(191, erlgadin), accept(194, hemet),
    objective(575, st(nil, 38.0, 11.6), "River Crocolisks swim in the stream east of the camp, on your way to the compound. Kill them until you have two skins.",
      "2 Large River Crocolisk Skins"),
    finish(200, records, "Read the records inside the building on the west side of the compound."),
    accept(328, records, "Take the Small Brass Key. Open the strongbox on the next pass through the Stockpile."),
    along(objective(203, kurzen, "Clear the Kurzen Jungle Fighters around the compound. Kill Medicine Men along the way.", "15 Kurzen Jungle Fighters"), 204),
    along(B.objectivePart(204, 1, kurzen, "Kurzen Medicine Men drop the remedies. The Auction House may have them too.", "7 Jungle Remedies"), 203),
    along(B.objectivePart(204, 2, st("Kurzen Supplies", 44.1, 9.6), "Open the Kurzen Supplies in the compound's buildings for the extract.",
      "Venom Fern Extract"), 203),
    finish(203, yohwa, "Return to Sergeant Yohwa before entering the Stockpile."), finish(204, yohwa),
    accept(574, yohwa), accept(207, nimetz, "Take Brother Nimetz's tablet quest for the west coast."),
    accept(210, st("Corporal Kaleb", 37.74, 3.3), "Take Kaleb's crock pot for Krazek in Booty Bay."),
    accept(97047, wendel, "Find Wendel in the building on the north side of the compound before entering the Stockpile."),
    along(objective(574, stockpile, "Enter the Stockpile cave. Kill the stealthed Commandos and Headshrinkers on the upper level.",
      "10 Kurzen Commandos", "6 Kurzen Headshrinkers"), 97047, 328),
    along(B.objectivePart(97047, 1, stockpile, "On the lower level, loot the Compound Cage Key from Kurzen Elites or Subchiefs.",
      "Compound Cage Key"), 574, 328),
    along(B.objectivePart(97047, 2, st("Kurzen Supply Crate", 49.62, 7.74), "Take the uniform from the Kurzen Supply Crate, east on the lower level of the cave.",
      "Kurzen Fighter's Uniform"), 574, 328),
    finish(328, strongbox, "Use the Small Brass Key on the strongbox beside the supply crate."), accept(329, strongbox),
    finish(97047, wendel, "Leave the cave and give Wendel the key and uniform."), accept(97048, wendel),
    objective(605, st(nil, 48.5, 8.8), "Kill Crystal Spine Basilisks east of the compound for Singing Crystal Shards.", "10 Singing Crystal Shards"),
    objective(186, st(nil, 46.7, 15.8), "Hunt Stranglethorn Tigers in the jungle south of the compound.", "10 Stranglethorn Tigers"),
    along(objective(213, st(nil, 45.6, 18.8), "Kill Venture Co. Geologists at the dig south of the tigers for Tumbled Crystals.", "8 Tumbled Crystals"), 1182),
    along(B.objectivePart(1182, 1, st("Foreman Cozzle's Footlocker", 43.34, 20.34),
      "Kill Foreman Cozzle up the platform around 42.7, 18.4 for his key. Open his footlocker in the hut to the south for the blueprints.",
      "Fuel Regulator Blueprints"), 213),
    finish(574, doren, "Report to Doren at Rebel Camp before heading west."),
    finish(329, doren), accept(330, doren), finish(330, st("Corporal Sethman", 37.66, 3.39)), accept(331, st("Corporal Sethman", 37.66, 3.39)),
    finish(331, doren),
    finish(186, ajeck), accept(187, ajeck),
    accept(97328, st("Thoroughly Scavenged Supplies", 31.55, 12.95), "Search the scavenged supplies west of Nesingwary's camp."),
    along(objective(191, st(nil, 28.8, 14.1), "Panthers prowl the jungle west of the camp.", "10 Panthers"), 187, 194),
    along(objective(187, st(nil, 33.5, 18.4), "Elder Stranglethorn Tigers prowl the hills south-west of the camp.", "10 Elder Stranglethorn Tigers"), 191, 194),
    B.objectivePart(207, 1, st("Moon Over the Vale", 29.48, 19.15), "Read the tablet on the hill above the elder tigers, south-west of Nesingwary's camp.", "The First Troll Legend"),
    along(objective(194, st(nil, 25.8, 16.1), "Stranglethorn Raptors hunt near the western coast.", "10 Stranglethorn Raptors"), 191, 187, 207),
    B.objectivePart(207, 2, st("Gri'lek the Wanderer", 24.75, 22.84), "Read the submerged tablet at the Ruins of Aboraz. Watch for elite murlocs.",
      "The Second Troll Legend"),
    objective(578, st(nil, 21.33, 21.93), "Swim to the Haunted Isle and go ashore until the discovery registers.", "Haunted Island located"),
    accept(97329, zimmix, "Zimmix Sputterspark is caged near the Bloodscalp camp on the coast."),
    B.objectivePart(207, 3, st("Fall of Gurubashi", 22.95, 12.02), "Read the troll tablet in the Ruins of Zul'Kunda on the north-west coast, beside Zimmix's cage.", "The Third Troll Legend"),
    along(objective(189, bloodscalp, "Kill Bloodscalp trolls along the coast for their ears.", "15 Bloodscalp Ears"), 97329, 97328),
    along(objective(97329, bloodscalp, "A Bloodscalp troll carries Zimmix's Primitive Key.", "Primitive Key"), 189),
    B.objectivePart(207, 4, st("The Emperor's Tomb", 24.70, 8.93), "Read the tablet on the upper path north of the Bloodscalp camp.", "The Fourth Troll Legend"),
    note(withItem(4614, accept(635, nil, "If a Bloodscalp dropped a Pendant of Myzrael, use it to start the quest. The crystal it shows waits in Arathi.")),
      "The pendant's drop rate is unknown; it also drops from the Skullsplitters later."),
    along(objective(97328, st(nil, 26.0, 13.0), "Pick up the stolen shipments scattered around the Bloodscalp camps.", "8 Stolen Shipments"), 189),
    finish(97329, zimmix), accept(97331, zimmix),
    objective(97331, zimmix, "Help Zimmix out of the troll camp.", "Zimmix Escaped"),
    finish(191, erlgadin), finish(187, ajeck), finish(194, hemet), accept(195, hemet), accept(188, ajeck), accept(192, erlgadin),
    finish(207, nimetz, "Ride north to Rebel Camp. Brother Nimetz takes the four troll tablets."),
    B.optional(accept(93443, st("Lost Shipping Crate", 38.0, 3.01),
      "Take the lost crate at Rebel Camp if you plan to quest in the Riverglades.")),
    action("hearth", skindle, "Hearth to Booty Bay.", bootyBay),
    finish(605, crank, "Crank Fizzlebub waits on the inn's lower floor."),
    finish(201, krazek), finish(210, krazek),
    -- Favor for Krazek asks for four Lesser Bloodstone Ore (miners in Arathi's Drywhisker Gorge, or the
    -- Auction House). The route never sends you for them, so it only shows when you already carry them.
    B.ifItems({ { 4278, 4 } }, accept(627, krazek, "You carry four Lesser Bloodstone Ore: Krazek trades a favor for them.")),
    B.ifReady(finish(627, krazek, "Hand Krazek the four Lesser Bloodstone Ore.")), accept(622, krazek, "Krazek gives you Kaleb's repaired crock pot."),
    finish(213, kebok), finish(189, kebok),
    finish(1182, revilgaz), accept(1183, revilgaz, "Revilgaz sends the blueprints on to Pozzik in the Shimmering Flats. Keep them: the route is back there at 40."),
    finish(578, revilgaz), accept(601, revilgaz),
    finish(575, drizzlik), accept(577, drizzlik, "Drizzlik now wants Snapjaw Crocolisk skins from Lake Nazferiti."),
    finish(97048, st("Captain Aransas", 27.7, 76.6)),
    finish(97328, lozgil, "Walk back along the docks to Wharfmaster Lozgil, by the tunnel out of town."), finish(97331, lozgil),
    action("goto", st(nil, 37.6, 36.4), "Follow the road north out of Booty Bay toward the middle of the vale."),
    objective(192, st(nil, 37.6, 36.4), "Shadowmaw Panthers stalk unseen in the jungle around Mistvale Valley. Watch for stealth; a Catseye Elixir from the Auction House helps you spot them.", "10 Shadowmaw Panthers"),
    objective(577, st(nil, 40.8, 24.3), "Ride north to Lake Nazferiti. Snapjaw Crocolisks line its shores.", "5 Snapjaw Crocolisk Skins"),
    objective(195, st(nil, 34.5, 24.0), "Lashtail Raptors run in packs west of the lake, just north of the orc camp at Grom'gol: keep clear of its guards.", "10 Lashtail Raptors"),
    objective(601, st(nil, 21.2, 23.3), "Ride west to the coast and swim to the Haunted Isle. Kill Lesser Water Elementals around it for their bracers.", "6 Water Elemental Bracers"),
    objective(188, st("Sin'Dall", 32.2, 17.4), "On the way back, Sin'Dall, a big white tiger, prowls the hill above the elder tigers.", "Paw of Sin'Dall"),
    finish(195, hemet), accept(196, hemet, "Hemet's last raptor hunt is for later: the Jungle Stalkers roam farther south, a fight for 40."),
    finish(188, ajeck),
    finish(192, erlgadin), accept(193, erlgadin, "Erlgadin's last panther, Bhag'thera, is a level 40 elite. Keep the quest for your next Stranglethorn visit."),
    accept(205, nimetz, "Go to the Rebel Camp. Brother Nimetz wants fetishes from the Skullsplitter trolls in the south: keep it until you go there at 41."),
    accept(202, doren, "Lieutenant Doren wants Colonel Kurzen dead. He hides in the compound's cave with his elite guard: keep it for your return at 41."),
    finish(622, st("Corporal Kaleb", 37.74, 3.3), "Give Kaleb the repaired crock pot from Krazek."),
    action("hearth", skindle, "Hearth to Booty Bay. If it isn't ready yet, ride south or fly from Darkshire.", bootyBay),
    finish(601, revilgaz), accept(602, revilgaz, "Keep the bracers for Archmage Ansirem in Dalaran, in the Alterac Mountains."),
    finish(577, drizzlik),
  }, { suggest = { "stv-30", "riverglades-farholde" } })
end

-- Stormwind errands, the Swamp of Sorrows and Nethergarde Keep.
do
  local sw, sm = on.stormwind, on.swamp
  local biggs = sm("Watcher Biggs", 26.74, 59.83)
  local magtoor = sm("Magtoor", 25.98, 31.4)
  local karana = sm("Karana", 25.9, 32.5)
  local pelluk = sm("Pelluk", 26.50, 30.38)
  local galen = sm("Galen Goodward", 65.47, 18.16)
  local brohann = sw("Brohann Caskbelly", 69.45, 40.4)
  local dellis = sw("Acolyte Dellis", 51.4, 73.81)

  q(1363, "Mazen's Behest", 41, 37)
  q(1364, "Mazen's Behest", 41, 37, 1363)
  q(1448, "In Search of The Temple", 43, 38)
  q(1449, "To The Hinterlands", 43, 38, 1448)
  q(543, "The Perenolde Tiara", 40, 30)
  B.elite(543, "Grel'borg the Miser")
  q(1396, "Encroaching Wildlife", 37, 30)
  q(1421, "The Lost Caravan", 35, 30, 1396)
  q(1392, "Noboru the Cudgel", 39, 29)
  quest[1392].startItem = 6196
  q(1389, "Draenethyst Crystals", 35, 30)
  q(1393, "Galen's Escape", 38, 30)
  q(93585, "This Light of Mine", 34, 30, nil, true)
  q(93429, "Blood of My Blood", 35, 30, nil, true)
  q(93430, "Taking the Bait Back", 35, 30, nil, true)

  section("swamp-38", "Swamp of Sorrows and Nethergarde", M.swamp, 38, 39, {
    "https://www.wowhead.com/forever/zone=8/swamp-of-sorrows",
    "https://www.wowhead.com/forever/quest=93585/this-light-of-mine",
    "https://www.wowhead.com/forever/quest=93429/blood-of-my-blood",
    "https://forever-xp.com/quests/93430/",
    "Cached quest records (revision 0f7d8ad)",
  }, {
    taxi("fly", B.at("Dungar Longdrink", 71, 72.5, 1453), "Stormwind, Elwynn", "Fly to Stormwind."),
    accept(1363, sw("Mazen Mac'Nadir", 51.8, 74.24), "Find Mazen Mac'Nadir inside the library by the Mage Quarter canal, near the Stockade."),
    finish(1363, dellis, "Go upstairs in the library to find Acolyte Dellis."), accept(1364, dellis, "Dellis wants Khadgar's lost essays found in the swamp and taken to Nethergarde Keep."),
    accept(1448, brohann, "Brohann Caskbelly in the Dwarven District is looking for a lost temple in the swamp."),
    finish(563, sw("Major Samuelson", 75.83, 36.72), "In Stormwind Keep, give Major Samuelson Farren's report from Southshore."),
    accept(543, sw("Count Remington Ridgewell", 76.94, 47.83), "Count Remington Ridgewell, also in the keep, wants the Perenolde Tiara from Alterac. Keep it for later."),
    taxi("fly", B.at("Felicia Maline", 77.49, 44.29, 1431), "Darkshire, Duskwood", "Fly to Darkshire."),
    action("goto", sm(nil, 3.0, 61.0), "Take the east road out of Darkshire through Deadwind Pass into the Swamp of Sorrows.",
      { skipOn = M.swamp }),
    accept(1396, biggs, "Watcher Biggs camps by the road at the swamp's western edge."),
    accept(93585, sm("Father Tuttle", 22.34, 50.42), "Father Tuttle, north-west of Biggs, wants to reach the draenei refuge at the Harborage. His quest is an escort."),
    objective(93585, magtoor, "Escort Father Tuttle north to the Harborage on the swamp's northwest shore. Stay close and fight off what attacks him.",
      "Father Tuttle escorted"),
    finish(93585, magtoor, "Magtoor waits at the Harborage."),
    accept(1389, magtoor, "Magtoor also wants Draenethyst crystals from the Lost One villages."),
    B.optional(accept(93429, karana, "Karana wants the Lost Ones at Fallow Sanctuary cleared out. Do this with the crystals and caravan chest.")),
    B.optional(accept(93430, pelluk, "Pelluk's missing lure is carried by Lost One Fishermen. Pick it up on your way back to the Harborage.")),
    objective(1364, sm(nil, 15.0, 37.3), "Swampwalkers and Tangled Horrors around the western pools carry Khadgar's essays.",
      "Khadgar's Essays on Dimensional Convergence"),
    objective(1396, sm(nil, 27.02, 47.87), "Hunt Young Sawtooth Crocolisks, Sorrow Spinners and Swamp Jaguars around the pools north of Biggs.",
      "8 Young Sawtooth Crocolisks", "10 Sorrow Spinners", "10 Swamp Jaguars"),
    finish(1396, biggs), accept(1421, biggs),
    action("goto", sm(nil, 63.0, 47.0), "Ride east across the swamp to the lake at its centre-east."),
    objective(1448, sm(nil, 66.68, 49.62), "Swim toward the temple ruins in the Pool of Tears until you get discovery credit.",
      "Temple of Atal'Hakkar found"),
    action("goto", sm(nil, 60.5, 23.2), "Ride north to the Lost One villages on the north shore."),
    along(objective(1389, sm(nil, 60.5, 23.2), "Pick up the glowing Draenethyst crystals around the Lost One villages.", "6 Draenethyst Crystals"), 1421, 93429),
    along(B.optional(objective(93429, sm(nil, 61.57, 23.35), "Kill Lost Ones inside Fallow Sanctuary while gathering the crystals.",
      "10 Lost Ones slain")), 1389, 1421),
    along(objective(1421, sm("Caravan Chest", 64.5, 18.3), "Open the caravan chest in the Fallow Sanctuary for the Wizards' Reagents.", "Wizards' Reagents"), 1389, 93429),
    accept(1393, galen, "Galen Goodward is caged nearby. Free him and accept his escort."),
    objective(1393, sm(nil, 53.05, 29.64), "Stay with Galen as he heads southwest out of the sanctuary. Fight off the Lost Ones until he reaches safety.", "Galen escorted"),
    B.optional(objective(93430, sm(nil, 55.0, 30.8), "Loot the Lucky Lure from Lost One Fishermen along the shore near Galen's escort endpoint.", "Lucky Lure")),
    withItem(6196, accept(1392, nil, "If Noboru the Cudgel dropped his cudgel, use it from your bags before returning to Magtoor.")),
    finish(1393, sm("Galen's Strongbox", 47.81, 39.76), "Open Galen's strongbox at his camp in the middle of the swamp."),
    finish(1389, magtoor, "Ride north-west to the Harborage and give Magtoor the crystals."),
    finish(1392, magtoor),
    B.optional(finish(93429, karana)), B.optional(finish(93430, pelluk)),
    finish(1421, biggs),
    action("goto", on.blasted(nil, 60.0, 15.0), "Take the road south from the swamp into the Blasted Lands and follow it to Nethergarde Keep."),
    taxi("getfp", on.blasted("Alexandra Constantine", 65.5, 24.3), "Nethergarde Keep, Blasted Lands", "Learn the Nethergarde Keep flight path."),
    finish(1364, on.blasted("Watcher Mahar Ba", 67.65, 19.17), "Watcher Mahar Ba stands at the top of the Nethergarde tower."),
    taxi("fly", B.at("Dungar Longdrink", 71, 72.5, 1453), "Stormwind, Elwynn", "Fly to Stormwind."),
    finish(1448, brohann), accept(1449, brohann, "Keep the introduction for Falstad Wildhammer in the Hinterlands."),
  }, { suggest = { "riverglades-farholde" } })
end

-- Arathi's binding stones and Faldir's Cove, Southshore's Alterac bounties, and Aerie Peak.
do
  local ar, hb, al, ifg = on.arathi, on.hillsbrad, on.alterac, on.ironforge
  local kryten = ar("Apprentice Kryten", 46.2, 47.75)
  local skuerto = ar("Skuerto", 46.65, 47.01)
  local nials = ar("Captain Nials", 45.83, 47.56)
  local quae = ar("Quae", 60.18, 53.85)
  local kinelory = ar("Kinelory", 60.24, 53.92)
  local shards = ar("Iridescent Shards", 84.31, 30.95)
  local inner = ar("Stone of Inner Binding", 36.23, 57.38)
  local keystone = ar("Keystone", 36.08, 58.09)
  local obreen = ar("Shakes O'Breen", 32.28, 81.38)
  local nilzlix = ar("First Mate Nilzlix", 32.8, 81.48)
  local steelgut = ar("Captain Steelgut", 34.0, 80.8)
  local draxlegauge = ar("Doctor Draxlegauge", 33.86, 80.45)
  local maleb = hb("Magistrate Henry Maleb", 48.14, 59.11)
  local dibbs = hb("Loremaster Dibbs", 50.57, 57.09)
  local redpath = hb("Marshal Redpath", 49.47, 58.73)
  local anderson = hb("Innkeeper Anderson", 51.2, 58.9)
  local ansirem = al("Archmage Ansirem Runeweaver", 14.15, 59.72)
  local falstad = on.hinterlands("Falstad Wildhammer", 11.81, 46.76)
  local southshore = { bind = "Southshore" }

  q(525, "Further Mysteries", 34, 30, 514)
  q(691, "Worth Its Weight in Gold", 36, 30, 690)
  q(693, "Wand over Fist", 39, 30, 691)
  q(694, "Trelane's Defenses", 39, 30, 693)
  q(695, "An Apprentice's Enchantment", 39, 30, 694)
  q(684, "Wanted!  Marez Cowl", 39, 30)
  q(685, "Wanted!  Otto and Falconcrest", 40, 30)
  q(657, "Hints of a New Plague?", 36, 30, 658)
  q(660, "Hints of a New Plague?", 37, 30, 657)
  q(661, "Hints of a New Plague?", 37, 30, 660)
  q(642, "The Princess Trapped", 37, 30)
  q(651, "Stones of Binding", 38, 30, 642)
  q(652, "Breaking the Keystone", 42, 30, 651)
  q(653, "Myzrael's Allies", 40, 30, 652)
  q(663, "Land Ho!", 35, 35)
  q(662, "Deep Sea Salvage", 40, 35, 663)
  q(664, "Drowned Sorrows", 40, 35)
  q(665, "Sunken Treasure", 40, 35)
  q(666, "Sunken Treasure", 40, 35, 665)
  q(668, "Sunken Treasure", 40, 35, 666)
  q(500, "Crushridge Bounty", 36, 30)
  q(537, "Dark Council", 40, 30, 525)
  q(512, "Noble Deaths", 36, 26, 510)
  q(540, "Preserving Knowledge", 38, 20, 538)
  B.elite(540, "the ogre guarding the Worn Leather Book")
  q(542, "Return to Milton", 38, 20, 540)
  q(551, "The Ensorcelled Parchment", 40, 30)
  quest[551].startItem = 3706
  q(554, "Stormpike's Deciphering", 40, 28, 551)
  q(1450, "Gryphon Master Talonaxe", 43, 38, 1449)
  q(1451, "Rhapsody Shindigger", 43, 38, 1450)
  q(1053, "In the Name of the Light", 40, 34, 1052)
  q(1050, "Mythology of the Titans", 38, 28)
  q(79624, "Anyone Can Cook", 40, nil, nil, true)
  quest[79624].startItem = 213422
  -- Picked up here for the 40-50 chapters (QuestData4050.lua hands them in).
  q(603, "Ansirem's Key", 37, 32, 602)
  q(669, "Sunken Treasure", 40, 35, 668)
  q(1452, "Rhapsody's Kalimdor Kocktail", 43, 38, 1451)
  -- Elite targets: the route asks at the pickup whether to take them (Take it / Skip).
  B.elite(652, "Fozruk")
  B.elite(684, "Marez Cowl")
  B.elite(685, "Otto and Lord Falconcrest")
  B.elite(694, "Boulderfist Shamans")

  section("arathi-39", "Arathi Highlands, Alterac and Aerie Peak", M.arathi, 39, 40, {
    "https://www.wowhead.com/forever/zone=45/arathi-highlands",
    "https://www.wowhead.com/forever/zone=36/alterac-mountains",
    "https://forever-xp.com/quests/602/",
    "Cached quest records (revision 0f7d8ad)",
  }, {
    action("goto", B.on.stormwind(nil, 69.1, 30.8), "Take the Deeprun Tram from Stormwind's Dwarven District to Ironforge.", { skipOn = M.ironforge }),
    finish(1457, ifg("Roetten Stonehammer", 69.95, 21.26), "Give Karnitol's satchel to Roetten Stonehammer in the Hall of Explorers."),
    accept(525, ifg("Prospector Stormpike", 74.64, 11.74), "Prospector Stormpike has decoded the Syndicate letter. Take it to Southshore."),
    action("collect", ifg("Auctioneer Lympkin", 25.8, 75.5),
      "Without a water breathing spell, buy a Draught of Water Breathing at the Auction House. Faldir's Cove's wrecks lie deep. Use Next to skip.",
      { item = 5996, count = 1, name = "Draught of Water Breathing" }),
    B.optional(action("collect", ifg("Auctioneer Lympkin", 25.8, 75.5),
      "If one is cheap, buy a Moonsteel Broadsword too: Swamp Eye Jarl in Dustwallow has a quest for it at 40. Use Next to skip.",
      { item = 3853, count = 1, name = "Moonsteel Broadsword" })),
    taxi("fly", B.at("Cedrik Prose", 45.7, 46.1, 1417), "Refuge Pointe, Arathi", "Fly to Refuge Pointe."),
    accept(691, kryten, "Apprentice Kryten wants troll goods for Skuerto's research."),
    accept(685, ar("Wanted Board", 46.04, 47.76), "Read the wanted board: Otto and Lord Falconcrest hide in Stromgarde."),
    accept(684, ar("Wanted Board", 46.04, 47.76), "Read the second notice on the same board. Marez Cowl is also in Stromgarde."),
    accept(657, quae, "Quae, at the farm east of Refuge Pointe, sends you to Kinelory."),
    finish(657, kinelory), accept(660, kinelory),
    objective(660, kinelory, "Protect Kinelory while she raids the Hammerfall supply. Let her pull ahead and stay close.", "Kinelory protected"),
    finish(660, quae), accept(661, quae, "Keep Quae's report for Phin Odelic in Southshore."),
    finish(635, ar("Shards of Myzrael", 62.5, 33.73), "Ride north to the glowing shards beside the Drywhisker Gorge path: they are the crystal from your Pendant of Myzrael."),
    accept(642, ar("Shards of Myzrael", 62.5, 33.73), "Ride north to the glowing shards beside the Drywhisker Gorge path."),
    objective(642, ar(nil, 80.0, 35.0), "Ride east into Drywhisker Gorge and kill the kobolds for Motes of Myzrael.", "12 Motes of Myzrael"),
    finish(642, shards, "Bring the motes to the Iridescent Shards deep in the gorge."), accept(651, shards),
    B.objectivePart(651, 2, ar("Stone of East Binding", 66.7, 29.7), "Take the Cresting Key from the Stone of East Binding, west of the gorge. Its guardian appears when you touch it.",
      "Cresting Key"),
    objective(691, ar(nil, 68.2, 79.5), "Ride south to Witherbark Village and loot tusks, medicine pouches and a Shadow Hunter Knife from the trolls.",
      "10 Witherbark Tusks", "4 Witherbark Medicine Pouches", "Shadow Hunter Knife"),
    B.objectivePart(651, 3, ar("Stone of Outer Binding", 52.0, 50.7), "Take the Thundering Key from the Stone of Outer Binding, northwest of the village on the way back.",
      "Thundering Key"),
    finish(691, kryten), accept(693, skuerto),
    objective(693, ar("Kor'gresh Coldrage", 54.8, 81.9), "Kor'gresh Coldrage, an ogre mage, holds Trelane's wand in the cave south of Witherbark.",
      "Trelane's Wand of Invocation"),
    withItem(213422, accept(79624, ar(nil, 53.8, 74.6), "If an Illegible Recipe dropped from the Boulderfist ogres by the cave, use it from your bags: an ogre who can read waits nearby.")),
    note(finish(79624, ar("Skonk", 57.7, 74.7), "Follow the path east of the ogre camp to Skonk and give him the recipe."),
      "Skonk and the recipe's drop have no quest database record; the spots come from a published guide."),
    finish(693, skuerto), accept(694, skuerto),
    action("goto", ar(nil, 25.5, 30.1), "Ride northwest past Northfold Manor."),
    B.objectivePart(651, 1, ar("Stone of West Binding", 25.5, 30.1), "Take the Burning Key from the Stone of West Binding.", "Burning Key"),
    objective(694, ar(nil, 20.2, 67.2), "Go south to the Boulderfist ogres near Stromgarde. The Boulderfist Shamans are level 39 elites: pull one at a time until the Azure Agate drops.",
      "Azure Agate"),
    objective(685, ar(nil, 26.0, 65.7), "Otto and Lord Falconcrest, both elites, hide in the Stromgarde ruins with the Syndicate. Bring a group.",
      "Otto's Head", "Falconcrest's Head"),
    objective(684, ar("Marez Cowl", 29.6, 63.0), "Look for the elite mage Marez Cowl in the Syndicate-held ruins east of the keep. Loot her head.",
      "Marez's Head"),
    finish(651, inner, "Bring the three keys to the Stone of Inner Binding on the hill east of Stromgarde."), accept(652, inner),
    note(objective(652, ar(nil, 44.5, 58.8), "Fozruk, a level 42 elite giant with a kobold escort, walks a long loop around Arathi. Wait for him on his path east of the stone and pull him away from the kobolds.",
      "Rod of Order"), "Patrol line from a published guide; quest database spawns him at 67.7, 37.6 near the Stone of East Binding."),
    finish(652, keystone, "Place the rod at the Keystone beside the stone."), accept(653, keystone, "Keep the message for Gerrig Bonegrip in Ironforge."),
    accept(663, ar("Lolo the Lookout", 31.78, 82.68),
      "Follow the mountain path south from Stromgarde to the tunnel at 21.6, 75.6. Go through to Faldir's Cove and find Lolo on the cliff."),
    finish(663, obreen), accept(662, nilzlix), accept(664, steelgut), accept(665, ar("Professor Phizzlethorpe", 33.87, 80.55)),
    objective(665, ar(nil, 33.9, 80.4), "Escort Professor Phizzlethorpe to the cave on the shore and back. Fight off the surge elemental there.", "Phizzlethorpe escorted"),
    finish(665, draxlegauge), accept(666, draxlegauge),
    along(withItem(5996, B.objectivePart(662, 1, ar(nil, 23.04, 84.51),
      "Use a water breathing spell or draught if you have one. Dive to the Maiden's Folly wreck for its charts.", "Maiden's Folly Charts")), 664, 666),
    along(withItem(5996, B.objectivePart(662, 2, ar(nil, 23.41, 85.10),
      "Search the same wreck for the Maiden's Folly log.", "Maiden's Folly Log")), 664, 666),
    along(withItem(5996, B.objectivePart(662, 3, ar(nil, 20.45, 85.60),
      "Swim west to the Spirit of Silverpine wreck for its charts.", "Spirit of Silverpine Charts")), 664, 666),
    along(withItem(5996, B.objectivePart(662, 4, ar(nil, 20.65, 85.10),
      "Search the same wreck for the Spirit of Silverpine log.", "Spirit of Silverpine Log")), 664, 666),
    along(objective(664, ar(nil, 21.51, 87.72), "Kill Daggerspine Raiders and Sorceresses around the reef.", "10 Daggerspine Raiders", "3 Daggerspine Sorceresses"),
      662, 666),
    along(objective(666, ar(nil, 22.7, 88.6), "Wear the Goggles of Gem Hunting and gather Elven Gems from the clams on the reef.", "10 Elven Gems"), 662, 664),
    finish(662, nilzlix), finish(664, steelgut), finish(666, draxlegauge), accept(668, draxlegauge), finish(668, obreen),
    accept(669, obreen, "Shakes O'Breen sends a sample gem to Fleet Master Seahorn in Booty Bay. Keep it: you are back there at 41."),
    finish(694, kryten), accept(695, kryten), finish(695, skuerto), finish(685, nials), finish(684, nials),
    taxi("fly", B.at("Darla Harris", 49.34, 52.27, 1424), "Southshore, Hillsbrad", "Fly from Refuge Pointe to Southshore."),
    finish(661, hb("Phin Odelic", 50.35, 59.05)),
    finish(1052, hb("Raleigh the Devout", 51.47, 58.35), "Find Raleigh the Devout upstairs inside the Southshore inn."),
    forDungeon(accept(1053, hb("Raleigh the Devout", 51.47, 58.35), "Upstairs inside the Southshore inn, ask Raleigh about the four Scarlet Monastery leaders."),
      "dungeon-scarlet-monastery-cathedral"),
    finish(525, maleb), accept(537, maleb), accept(512, maleb),
    accept(500, redpath), accept(540, dibbs),
    action("sethearth", anderson, "Bind at the Southshore inn.", southshore),
    finish(602, ansirem, "Follow the road west from Southshore to Dalaran. Find Archmage Ansirem at 14.2, 59.7 on the Alterac map."),
    accept(603, ansirem, "Ansirem's key goes to Catelyn the Blade in Booty Bay. Keep it for your next Stranglethorn visit."),
    along(objective(543, al("Grel'borg the Miser", 35.6, 54.4), "Ride east to the Ruins of Alterac. Grel'borg the Miser, a level 39 elite ogre, walks the road between here and the ruined keep with the Perenolde Tiara. Pull him alone.",
      "Perenolde Tiara"), 540),
    along(objective(540, al(nil, 38.4, 46.4), "Pick up Recovered Tomes from the Syndicate and ogres in the ruins. The Worn Leather Book is in the keep.",
      "5 Recovered Tomes", "Worn Leather Book"), 543, 500),
    along(objective(500, al(nil, 48.5, 40.7), "Kill Crushridge ogres east of the ruins for Dirty Knucklebones.", "9 Dirty Knucklebones"), 540),
    along(objective(512, al(nil, 61.94, 43.47), "Loot Alterac Signet Rings from the Syndicate southeast of the Ruins of Alterac.", "7 Alterac Signet Rings"), 537),
    along(B.objectivePart(537, 1, al(nil, 61.94, 43.47), "Kill the Argus Shadow Mages at the same camp.", "4 Argus Shadow Mages"), 512),
    B.objectivePart(537, 2, al("Nagaz", 39.22, 14.31), "Find Nagaz in the Syndicate house near the north shore of Lordamere Lake and loot his head.",
      "Head of Nagaz"),
    action("collect", al("Worn Wooden Chest", 39.18, 14.66), "Open the Worn Wooden Chest next to Nagaz for the Ensorcelled Parchment.",
      { name = "Ensorcelled Parchment", item = 3706, count = 1, unlessDone = 551 }),
    withItem(3706, accept(551, nil, "Read the Ensorcelled Parchment from your bags.")),
    action("goto", hb(nil, 86.4, 32.0), "Ride back down through Hillsbrad and take the northeast pass into the Hinterlands."),
    finish(1449, falstad, "Climb up to Aerie Peak and find High Thane Falstad Wildhammer."), accept(1450, falstad),
    taxi("getfp", on.hinterlands("Guthrum Thunderfist", 11.1, 46.2), "Aerie Peak, The Hinterlands", "Learn the Aerie Peak flight path."),
    finish(1450, on.hinterlands("Gryphon Master Talonaxe", 9.75, 44.47), "Gryphon Master Talonaxe is inside the aviary."),
    accept(1451, on.hinterlands("Gryphon Master Talonaxe", 9.75, 44.47)),
    finish(1451, on.hinterlands("Rhapsody Shindigger", 26.94, 48.59), "Follow the road east to Rhapsody Shindigger's camp."),
    accept(1452, on.hinterlands("Rhapsody Shindigger", 26.94, 48.59), "His kocktail needs gizzards and livers from Tanaris and Feralas beasts. Keep it for the 40s."),
    action("hearth", anderson, "Hearth to Southshore.", southshore),
    finish(500, redpath), finish(512, maleb), finish(537, maleb),
    finish(551, dibbs), accept(554, dibbs), finish(540, dibbs), accept(542, dibbs),
    taxi("fly", B.at("Gryth Thurden", 55.5, 47.7, 1455), "Ironforge, Dun Morogh", "Fly to Ironforge."),
    finish(554, ifg("Prospector Stormpike", 74.64, 11.74)),
    forDungeon(accept(1050, ifg("Librarian Mae Paledust", 74.97, 12.48), "Librarian Mae Paledust, beside Stormpike, wants a book from the Scarlet Monastery library."),
      "dungeon-scarlet-monastery-library"),
    finish(653, ifg("Gerrig Bonegrip", 50.83, 5.62), "Gerrig Bonegrip is in the Forlorn Cavern."),
    action("goto", ifg(nil, 73.0, 50.2), "Take the Deeprun Tram from Tinker Town to Stormwind.", { skipOn = M.stormwind }),
    finish(543, at("Count Remington Ridgewell", 76.94, 47.83, M.stormwind)),
    finish(542, at("Milton Sheaf", 77.07, 30.21, M.stormwind)),
  }, { suggest = { "riverglades-farholde", "riverglades-shroud" } })
end

-- Dustwallow at 40: Morgan Stern's soup, Swamp Eye Jarl, Stinky and Mudcrush, then the Razorfen Downs camp.
do
  local dm = on.dustwallow
  local stern = dm("Morgan Stern", 66.34, 45.47)
  local jarl = dm("\"Swamp Eye\" Jarl", 55.44, 26.27)
  local mudcrush = dm("Mudcrush Durtfeet", 35.15, 38.26)
  local janene = dm("Innkeeper Janene", 66.6, 45.2)
  local myriam = on.barrens("Myriam Moonsinger", 49.01, 94.94)
  local rfd = "dungeon-razorfen-downs"

  q(1260, "Morgan Stern", 38, 33)
  q(1204, "Mudrock Soup and Bugs", 38, 33, 1260)
  q(1206, "Jarl Needs Eyes", 35, 30, 1218)
  q(1222, "Stinky's Escape", 37, 30)
  q(1177, "Hungry!", 36, 32)
  q(6626, "A Host of Evil", 35, 28)
  q(3636, "Bring the Light", 42, 39)
  q(1258, "... and Bugs", 40, 33, 1204)
  -- Jarl's blade quest shows only while a Moonsteel Broadsword (a blacksmith's sword, sold at the
  -- Auction House) is in your bags.
  q(1203, "Jarl Needs a Blade", 35, 30, 1206)
  quest[1203].startItem = 3853

  section("dustwallow-40", "Dustwallow Marsh and Razorfen Downs", M.dustwallow, 40, 41, {
    "https://www.wowhead.com/forever/zone=15/dustwallow-marsh",
    "Cached quest records (revision 0f7d8ad)",
  }, {
    forDungeon(accept(3636, at("Archbishop Benedictus", 50.31, 45.47, M.stormwind),
      "Archbishop Benedictus, in the Cathedral of Light, wants Amnennar the Coldbringer of Razorfen Downs destroyed. Take it now if you might run the dungeon: it is only offered here."), rfd),
    accept(1260, at("Angus Stern", 51.79, 93.64, M.stormwind), "Angus Stern, by the Mage Quarter's south gate, has a letter for his brother in Theramore."),
    taxi("fly", B.at("Shellei Brondir", 9.5, 59.7, 1437), "Menethil Harbor, Wetlands", "Fly to Menethil Harbor."),
    action("boat", on.wetlands(nil, 5.08, 63.40), "Take the Theramore ship from Menethil's south pier. Check the guide when it docks.",
      { name = "Menethil Harbor - Theramore Isle", skipOn = M.dustwallow }),
    action("sethearth", janene, "Bind at the Theramore inn, north of the docks.", { bind = "Theramore Isle" }),
    finish(1260, stern, "Morgan Stern runs the inn's kitchen."), accept(1204, stern),
    B.with({ ifDone = 1218 }, accept(1206, jarl, "Ride north to Swamp Eye Jarl's shack again.")),
    accept(1177, mudcrush, "Follow the road west to Mudcrush Durtfeet, a friendly ogre by the road."),
    objective(1206, dm(nil, 34.5, 22.1), "Go to the Darkmist Cavern in the northwest of the marsh and kill the spiders for unpopped eyes.", "40 Unpopped Darkmist Eyes"),
    accept(1222, dm("\"Stinky\" Ignatz", 46.88, 17.52), "\"Stinky\" Ignatz is gathering in the northern bog."),
    objective(1222, dm(nil, 48.8, 24.5), "Escort Stinky while he gathers. Fight off the attackers.", "Stinky escorted"),
    along(objective(1204, dm(nil, 60.2, 17.0), "Kill Mudrock turtles along the north shore for forked tongues.", "8 Forked Mudrock Tongues"), 1177),
    along(objective(1177, dm(nil, 58.59, 17.70), "Kill Mirefin murlocs on the same shore for their heads.", "12 Mirefin Heads"), 1204),
    finish(1206, jarl),
    B.with({ ifDone = 1206 }, B.optional(accept(1203, jarl, "If you carry a Moonsteel Broadsword, Jarl wants it for one more quest."))),
    B.optional(finish(1203, jarl, "Give Jarl the broadsword.")),
    action("hearth", janene, "Hearth to Theramore.", { bind = "Theramore Isle" }),
    finish(1204, stern), accept(1258, stern, "Morgan Stern's soup also wants crawler legs from the Swamp of Sorrows coast. Keep it for your next Swamp visit."),
    finish(1222, stern),
    action("goto", mudcrush, "Ride west along the road toward the Barrens."),
    finish(1177, mudcrush, "Hand Mudcrush his murloc heads on the way past."),
    action("goto", myriam, "Take the road into the Barrens and ride south past Camp Taurajo's outskirts to the thorny mounds of Razorfen Downs."),
    withGuide("dungeon-razorfen-downs", accept(6626, myriam, "Myriam Moonsinger waits outside Razorfen Downs.")),
    objective(6626, on.barrens(nil, 48.2, 92.3), "Kill Razorfen Battleguards, Thornweavers and Death's Head Cultists around the dungeon's entrance.",
      "8 Razorfen Battleguards", "8 Razorfen Thornweavers", "8 Death's Head Cultists"),
    finish(6626, myriam),
    action("hearth", janene, "Hearth to Theramore: the next chapter flies on to Desolace from there. If it isn't ready, take the Great Lift into Thousand Needles and ride west to Thalanaar.",
      { bind = "Theramore Isle" }),
  }, { suggest = { "riverglades-shroud" } })
end

-- 30-35 alternates: an early Stranglethorn run from Duskwood, and Theramore on its own.
do
  local st, dm = on.stv, on.dustwallow
  local yohwa = st("Sergeant Yohwa", 38.02, 3.33)
  local doren = st("Lieutenant Doren", 38.04, 3.01)
  local nimetz = st("Brother Nimetz", 37.83, 3.56)
  local hemet = st("Hemet Nesingwary", 35.66, 10.81)
  local ajeck = st("Ajeck Rouack", 35.62, 10.62)
  local erlgadin = st("Sir S. J. Erlgadin", 35.55, 10.55)
  local kurzen = st(nil, 44.9, 10.2)
  local darkshire = { bind = "Darkshire" }

  section("stv-30", "Stranglethorn Early: Rebel Camp and Nesingwary", M.stv, 30, 35, {
    "https://www.wowhead.com/forever/zone=33/stranglethorn-vale",
    "Cached quest records (revision 0f7d8ad)",
  }, {
    action("sethearth", on.duskwood("Innkeeper Trelayne", 73.9, 44.4), "Bind in Darkshire. This run starts and ends there.", darkshire),
    action("goto", st(nil, 38.0, 3.5), "Climb to the Rebel Camp."),
    accept(215, st("Private Thorsen", 37.98, 3.41), "Check the Rebel Camp. If Thorsen is out on patrol, look along the road around 40.3, 8.4."),
    finish(215, doren), accept(203, yohwa), accept(204, yohwa), accept(200, doren),
    accept(583, st("Barnil Stonepot", 35.7, 10.8), "Walk down to Nesingwary's Expedition."),
    finish(583, hemet), B.optional(finish(5762, hemet, "If you carry Kravel's crate from the Shimmering Flats, give it to Hemet.")),
    accept(185, ajeck), accept(190, erlgadin), accept(194, hemet),
    along(objective(185, st(nil, 35.4, 12.5), "Hunt Young Stranglethorn Tigers around the camp.", "10 Young Stranglethorn Tigers"), 190),
    along(objective(190, st(nil, 41.5, 12.0), "Young Panthers prowl east of the camp, across the road.", "10 Young Panthers"), 185),
    finish(185, ajeck), finish(190, erlgadin), accept(186, ajeck), accept(191, erlgadin),
    along(objective(203, kurzen, "Go east to the Kurzen compound and clear the Jungle Fighters.", "15 Kurzen Jungle Fighters"), 204, 200),
    along(objective(204, kurzen, "Medicine Men carry Jungle Remedies. For the Venom Fern Extract, open the Kurzen Supplies in the compound's buildings around 44.1, 9.6.",
      "7 Jungle Remedy", "Venom Fern Extract"), 203, 200),
    finish(200, st("Bookie Herod's Records", 43.67, 9.37), "Read Bookie Herod's records in the compound."),
    accept(328, st("Bookie Herod's Records", 43.67, 9.37), "Keep the Small Brass Key for the Stockpile cave on the 36-38 return."),
    objective(186, st(nil, 46.7, 15.8), "Hunt Stranglethorn Tigers in the jungle south of the compound.", "10 Stranglethorn Tigers"),
    finish(203, yohwa), finish(204, yohwa),
    accept(207, nimetz, "Brother Nimetz has the troll tablets for later. Keep the quest for your next Stranglethorn visit."),
    finish(186, ajeck), accept(187, ajeck),
    along(objective(187, st(nil, 33.5, 18.4), "Elder Stranglethorn Tigers prowl the hills south of the camp.", "10 Elder Stranglethorn Tigers"), 191, 194),
    along(objective(194, st(nil, 25.8, 16.1), "Stranglethorn Raptors hunt near the western coast.", "10 Stranglethorn Raptors"), 191, 187),
    along(objective(191, st(nil, 28.8, 14.1), "Panthers prowl the jungle on the way back east to the camp.", "10 Panthers"), 187, 194),
    finish(191, erlgadin), finish(187, ajeck), finish(194, hemet),
    action("hearth", on.duskwood("Innkeeper Trelayne", 73.9, 44.4), "Hearth to Darkshire.", darkshire),
  }, { alternate = true, suggest = { "needles-33", "theramore-33", "stv-36" } })

  local vimes = dm("Captain Garran Vimes", 68.21, 48.62)
  local tesoran = dm("Adjutant Tesoran", 68.05, 48.11)
  local jarl = dm("\"Swamp Eye\" Jarl", 55.44, 26.27)
  local janene = dm("Innkeeper Janene", 66.6, 45.2)
  local theramore = { bind = "Theramore Isle" }
  q(1252, "Lieutenant Paval Reethe", 40, 30)
  q(1259, "Lieutenant Paval Reethe", 40, 30, 1252)
  q(1285, "Daelin's Men", 38, 30, 1259)
  q(1286, "The Deserters", 38, 30, 1285)
  q(1287, "The Deserters", 38, 30, 1286)

  section("theramore-33", "Dustwallow: Theramore and the Marsh", M.dustwallow, 33, 37, {
    "https://www.wowhead.com/forever/zone=15/dustwallow-marsh",
    "Cached quest records (revision 0f7d8ad)",
  }, {
    action("boat", on.wetlands(nil, 5.08, 63.40), "Take the Theramore ship from Menethil's south pier. Check the guide when it docks.",
      { name = "Menethil Harbor - Theramore Isle", skipOn = M.dustwallow }),
    taxi("getfp", dm("Baldruc", 67.5, 51.3), "Theramore, Dustwallow Marsh", "Learn the Theramore flight path from Baldruc by the docks."),
    action("sethearth", janene, "Bind at the Theramore inn, north of the docks.", theramore),
    B.skipOnceDone(accept(1282, dm("Guard Byron", 66.15, 46.07), "Guard Byron by the inn has a message for Captain Vimes."), 1302),
    B.skipOnceDone(finish(1282, vimes, "Captain Vimes is on the citadel's top floor."), 1302),
    action("buy", dm("Helenia Olden", 66.4, 51.5), "Buy 3 Soothing Spices from Helenia Olden by the docks for Swamp Eye Jarl.",
      { item = 3713, count = 3 }),
    accept(1218, jarl, "Ride north to Swamp Eye Jarl's shack and hand him the spices."), finish(1218, jarl),
    accept(1206, jarl), accept(1219, dm("Loose Dirt", 55.44, 25.92), "Search the loose dirt beside the shack."),
    accept(1222, dm("\"Stinky\" Ignatz", 46.88, 17.52), "\"Stinky\" Ignatz gathers in the northern bog."),
    objective(1222, dm(nil, 48.8, 24.5), "Escort Stinky while he gathers.", "Stinky escorted"),
    objective(1206, dm(nil, 34.5, 22.1), "Go to the Darkmist Cavern in the northwest of the marsh and kill the spiders for unpopped eyes.", "40 Unpopped Darkmist Eyes"),
    accept(1177, dm("Mudcrush Durtfeet", 35.15, 38.26), "Ride south to Mudcrush Durtfeet by the road."),
    action("goto", dm("Shady Rest Inn", 29.7, 47.8), "Follow the road southwest to the burned Shady Rest Inn."),
    accept(1284, dm("Suspicious Hoofprint", 29.7, 47.64), "Inspect the Suspicious Hoofprint at the burned inn and accept its quest."),
    accept(1252, dm("Theramore Guard Badge", 29.83, 48.24), "Inspect the Theramore Guard Badge at the burned inn and accept Lieutenant Paval Reethe."),
    accept(1253, dm("Black Shield", 29.63, 48.62), "Inspect the Black Shield at the burned inn and accept its quest."),
    action("goto", dm(nil, 57.0, 13.0), "Ride back north-east across the marsh to the north shore."),
    objective(1177, dm(nil, 58.59, 17.70), "Kill Mirefin murlocs along the shore for their heads.", "12 Mirefin Heads"),
    finish(1206, jarl),
    B.with({ ifDone = 1206 }, B.optional(accept(1203, jarl, "If you carry a Moonsteel Broadsword, Jarl wants it for one more quest."))),
    B.optional(finish(1203, jarl, "Give Jarl the broadsword.")),
    action("hearth", janene, "Hearth to Theramore.", theramore),
    finish(1222, dm("Morgan Stern", 66.34, 45.47), "Stinky's escape ends with Morgan Stern in the inn's kitchen."),
    finish(1219, dm("Theramore Lieutenant", 67.07, 53.22)), accept(1220, dm("Theramore Lieutenant", 67.07, 53.22)),
    finish(1220, vimes), finish(1284, vimes), finish(1252, vimes), accept(1259, vimes),
    finish(1259, tesoran), accept(1285, tesoran), finish(1285, vimes), accept(1286, vimes),
    finish(1253, vimes), accept(1319, vimes),
    finish(1319, dm("Caz Twosprocket", 64.75, 50.43)), accept(1320, dm("Caz Twosprocket", 64.75, 50.43)),
    action("goto", dm("Balos Jacken", 36.09, 54.31), "Ride back west past the Shady Rest to Balos Jacken's camp."),
    finish(1286, dm("Balos Jacken", 36.09, 54.31)), accept(1287, dm("Balos Jacken", 36.09, 54.31)),
    finish(1177, dm("Mudcrush Durtfeet", 35.15, 38.26), "Hand Mudcrush his heads on the way back."),
    action("hearth", janene, "Hearth or ride back to Theramore.", theramore),
    finish(1287, vimes), finish(1320, vimes, "Give Captain Vimes, on the citadel's top floor, what Caz said about the shield."),
  }, { alternate = true, suggest = { "desolace-35", "stv-36", "riverglades-farholde" } })
end
