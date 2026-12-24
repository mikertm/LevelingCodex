-- Alliance route, levels 40-50. Source notes: tools/audits/2026-11-10-alliance-40-50.md.
-- Uses the shared 30-60 helpers and travel data from QuestData3040.lua.
local B = LevelingCodexQuests.build
local route = LevelingCodexQuests.ALLIANCE
local M = B.maps
local at, q, quest = B.at, B.q, B.quest
local accept, finish, action, taxi = B.accept, B.finish, B.action, B.taxi
local objective, withItem, along, breadcrumb = B.objectiveAt, B.withItem, B.along, B.breadcrumb
local forDungeon, withGuide, note, elite = B.forDungeon, B.withGuide, B.note, B.elite
local on, section = B.on, B.section

-- Quests carried in from the 30-40 chapters. A turn-in or objective whose pickup is not on
-- the leveling route before it shows only while the quest is in your log (optional), and a
-- pickup whose prerequisite the route never offers is left out. Once the earlier chapters
-- pick these quests up, this changes nothing.
local function carried(steps)
  local seen = {}
  for _, s in ipairs(route.sections) do
    if not s.side and not s.alternate then
      for _, step in ipairs(s.steps) do
        if step.quest and step.type == "accept" then seen[step.quest] = true end
      end
    end
  end
  local kept = {}
  for _, step in ipairs(steps) do
    local keep = true
    if step.quest and step.type == "accept" then
      for _, pre in ipairs(step.chain or {}) do
        if not seen[pre] then keep = false end
      end
      if keep then seen[step.quest] = true end
    elseif step.quest and not seen[step.quest] then
      step.optional = true
    end
    if keep then kept[#kept + 1] = step end
  end
  return kept
end

local function chapter(id, title, zone, low, high, sources, suggest, steps)
  return section(id, title, zone, low, high, sources, carried(steps), { suggest = suggest })
end

local function alternate(id, title, zone, low, high, sources, suggest, steps)
  return section(id, title, zone, low, high, sources, steps, { alternate = true, suggest = suggest })
end

local function dungeon(id, step) return forDungeon(step, "dungeon-" .. id) end

local qdb = "Cached quest records (revision 0f7d8ad)"

-- Desolace at 40: Nijel's Point, Mannoroc Coven and the Valley of Bones' spectres, with a Shimmering Flats errand.
-- The Gelkis line (Raid on the Kolkar, Stealing Supplies, Ongeku 1373 and Forever's Valley of Bones chain 93034-93128
-- behind it) is its own opt-in guide, desolace-gelkis in QuestAuditRoutes.lua: it needs Honored Gelkis and a Swamp of
-- Sorrows kill.
do
  local ds = on.desolace
  local kreldig = ds("Kreldig Ungor", 66.2, 9.63)
  local hornizz = ds("Hornizz Brimbuzzle", 47.83, 61.83)
  local inn = ds("Innkeeper Lyshaerya", 66.3, 6.6)
  local nijels = { bind = "Nijel's Point" }
  local fizzle = on.needles("Fizzle Brassbolts", 78.06, 77.13)
  local pozzik = on.needles("Pozzik", 80.18, 75.88)
  local razzeric = on.needles("Razzeric", 80.33, 76.09)

  q(1466, "Reagents for Reclaimers Inc.", 40, 30, 1459)
  q(1467, "Reagents for Reclaimers Inc.", 40, 30, 1466)
  q(6134, "Ghost-o-plasm Round Up", 39, 34)
  q(6132, "Get Me Out of Here!", 39, 34)
  q(1106, "Martek the Exiled", 35, 26)
  q(1183, "Goblin Sponsorship", 37, 29, 1182)
  q(1186, "The Eighteenth Pilot", 37, 29, 1183)
  q(1187, "Razzeric's Tweaking", 41, 29, 1186)
  -- Not on the Alliance route any more (Kravel's chain from 1115 is left out), but the Horde route
  -- (QuestHorde4050.lua) uses these registrations.
  q(1116, "Dream Dust in the Swamp", 36, 30, 1115)
  q(1117, "Rumors for Kravel", 36, 30, 1116)

  chapter("desolace-40", "Desolace: Mannoroc Coven and the Shimmering Flats", M.desolace, 40, 41, {
    "https://bindonforever.com/zones/desolace",
    "https://bindonforever.com/zones/thousand-needles",
    "https://www.60.tools/quests/6134-ghost-o-plasm-round-up",
    qdb,
  }, { "badlands-41", "shendralas" }, {
    taxi("fly", B.at("Baritanas Skyriver", 64.7, 10.5, 1443), "Nijel's Point, Desolace", "Fly from Theramore to Nijel's Point."),
    action("sethearth", inn, "Bind at the Nijel's Point inn. You come back here from the Shimmering Flats.", nijels),
    accept(1466, kreldig, "Kreldig's last reagent run sends you to the demons of Mannoroc Coven."),
    action("goto", hornizz, "Follow the road south past Kormek's Hut to the Kodo Graveyard."),
    accept(6134, hornizz, "Hornizz, the goblin on the hill west of the Kodo Graveyard, hands you a crate of ghost magnets."),
    accept(6132, ds("Melizza Brimbuzzle", 34.0, 53.5), "Ride west into the Valley of Spears. Hornizz's sister Melizza is held in the middle of the Maraudine camp."),
    objective(6132, ds("Melizza Brimbuzzle", 34.0, 53.5), "Escort Melizza out of the camp. Maraudine centaur ambush you on the way: keep her alive until she runs off.", "Melizza escorted"),
    B.objectivePart(1466, 2, ds(nil, 50.60, 71.80), "Enter Mannoroc Coven from the north and loot wings from the Nether Maidens, Sisters and Sorceresses.",
      "10 Nether Wing"),
    B.objectivePart(1466, 1, ds(nil, 54.73, 77.39), "Loot brains from Mana Eaters, Ley Hunters and Mage Hunters around the coven.",
      "10 Felhound Brain"),
    B.objectivePart(1466, 3, ds(nil, 51.46, 83.18), "At the south end of the coven, kill Doomwarder Captains for their blood.",
      "10 Doomwarder Blood"),
    action("goto", ds(nil, 64.0, 91.7), "Take the road southeast from Mannoroc Coven into Shen'dralas through the Valley of Bones.",
      { ifOnQuest = 6134, skipOn = M.shendralas }),
    withItem(15848, objective(6134, on.shendralas(nil, 32.09, 28.08),
      "Use the Crate of Ghost Magnets between the giant skeletons, then kill the spectres it draws in.",
      "8 Ghost-o-plasm")),
    finish(6134, hornizz, "Head back northwest to Hornizz in Desolace with the ghost-o-plasm."), finish(6132, hornizz),
    action("goto", ds(nil, 43.9, 95.6), "Follow the road south out of Desolace into Feralas.", { skipOn = M.feralas }),
    taxi("getfp", on.feralas("Fyldren Moonfeather", 30.2, 43.2), "Feathermoon, Feralas",
      "Take the ferry from the Forgotten Coast dock to Feathermoon Stronghold and learn the flight path."),
    taxi("fly", B.at("Bera Stonehammer", 51, 29.3, 1446), "Gadgetzan, Tanaris", "Fly to Gadgetzan."),
    action("goto", fizzle, "Ride north out of Gadgetzan to the Mirage Raceway in the Shimmering Flats."),
    accept(1106, fizzle, "Fizzle Brassbolts has a letter for his old partner Martek in the Badlands."),
    finish(1183, pozzik, "Give Pozzik, at the goblin camp east of the raceway, Revilgaz's blueprints."), accept(1186, pozzik),
    finish(1186, razzeric, "Razzeric is beside Pozzik."),
    accept(1187, razzeric, "Razzeric's seaforium booster lies in Dustwallow Marsh. You pass there in the Tanaris chapter."),
    action("hearth", inn, "Hearth back to Nijel's Point.", nijels),
    finish(1466, kreldig), accept(1467, kreldig, "Carry Leftwitch's package to Ironforge."),
    action("fly", on.dustwallow("Baldruc", 67.5, 51.3), "Fly to Theramore.",
      { flight = "Theramore, Dustwallow Marsh", skipOn = { M.wetlands, M.ironforge } }),
    action("boat", on.dustwallow(nil, 71.5, 56.3), "Take the ship from the Theramore docks to Menethil Harbor. Check the guide when it docks.",
      { name = "Theramore - Menethil Harbor", skipOn = { M.wetlands, M.ironforge } }),
    action("fly", on.ironforge("Gryth Thurden", 55.5, 47.7), "Fly to Ironforge.",
      { flight = "Ironforge, Dun Morogh", skipOn = M.ironforge }),
  })
end

-- Ironforge errands, Loch Modan and the Badlands. Uldaman's outdoor pickups are here.
do
  local bl, lm, ifg = on.badlands, on.lochModan, on.ironforge
  local roetten = ifg("Roetten Stonehammer", 69.95, 21.26)
  local stormpike = ifg("Prospector Stormpike", 74.64, 11.74)
  local mae = ifg("Librarian Mae Paledust", 74.97, 12.48)
  local gerrig = ifg("Gerrig Bonegrip", 50.8, 5.6)
  local krom = ifg("Krom Stoutarm", 74.2, 9.4)
  local ghak = lm("Ghak Healtouch", 37.07, 49.38)
  local ironband = lm("Prospector Ironband", 65.93, 65.62)
  local hearthstove = lm("Innkeeper Hearthstove", 35.5, 48.4)
  local ryedol = bl("Prospector Ryedol", 53.42, 43.39)
  local sigrun = bl("Sigrun Ironhew", 53.4, 43.4)
  local martek = bl("Martek the Exiled", 42.22, 52.69)
  local rigglefuzz = bl("Rigglefuzz", 42.39, 52.93)
  local garek = bl("Garek", 61.94, 54.26)
  local skeleton = bl("Battered Dwarven Skeleton", 50.89, 62.4)
  local theldurin = bl("Theldurin the Lost", 51.39, 76.87)
  local lotwil = bl("Lotwil Veriatus", 25.95, 44.87)
  local dorgaron = bl("Dorgaron", 54.62, 12.85)
  local thelsamar = { bind = "Thelsamar" }

  q(554, "Stormpike's Deciphering", 40, 28, 551)
  q(707, "Ironband Wants You!", 37, 30)
  q(738, "Find Agmond", 38, 30, 707)
  q(739, "Murdaloc", 42, 30, 738)
  q(653, "Myzrael's Allies", 40, 30, 652)
  q(687, "Theldurin the Lost", 40, 30, 653)
  q(692, "The Lost Fragments", 41, 30, 687)
  q(2500, "Badlands Reagent Run", 39, 36)
  q(719, "A Dwarf and His Tools", 35, 35)
  q(718, "Mirages", 38, 35)
  q(733, "Scrounging", 40, 35, 718)
  q(732, "Tremors of the Earth", 43, 40, 718)
  q(720, "A Sign of Hope", 35, 35)
  q(1108, "Indurium", 39, 28, 1106)
  q(1137, "News for Fizzle", 38, 28, 1108)
  q(703, "Barbecued Buzzard Wings", 40, 33)
  q(710, "Study of the Elements: Rock", 37, 35)
  q(711, "Study of the Elements: Rock", 39, 35, 710)
  q(712, "Study of the Elements: Rock", 42, 35, 711)
  -- Forever quest (no quest database record; Zygor's Forever Badlands guide gives Dorgaron's spot and the three
  -- objectives; the level is an estimate from the zone's other quests).
  q(97617, "Safety Checks", 40, 35, nil, true)

  chapter("badlands-41", "Badlands: Ryedol's Camp and the Rock Elementals", M.badlands, 41, 42, {
    "https://bindonforever.com/zones/badlands",
    "https://www.wowhead.com/forever/zone=3/badlands",
    qdb,
  }, { "stv-41", "searing-gorge", "riverglades-shroud" }, {
    action("note", nil, "Quest log: only the Riverglades' Farholde Keep chapter takes the Lost Shipping Crate and Deliver the Second Shipment. "
      .. "If you are heading there next, keep them; otherwise abandon them now.", { name = "Quest log", drop = { 93443, 94929 } }),
    finish(1467, roetten, "Take the deep road to the Hall of Explorers and give Roetten his package."),
    accept(707, stormpike, "Prospector Stormpike, in the Hall of Explorers, sends you to his partner Ironband in Loch Modan."),
    accept(687, gerrig, "Gerrig Bonegrip in the Forlorn Cavern sends you to Theldurin, camped in the southern Badlands."),
    taxi("fly", B.at("Thorgrum Borrelson", 33.9, 51, 1432), "Thelsamar, Loch Modan", "Fly to Thelsamar."),
    action("sethearth", hearthstove, "Bind at the Thelsamar inn. The Badlands road starts just south of here.", thelsamar),
    accept(2500, ghak, "Ghak Healtouch, beside the inn in Thelsamar, wants reagents from the Badlands."),
    finish(707, ironband, "Ride east to Ironband's excavation by the dam."), accept(738, ironband),
    action("goto", bl(nil, 49.2, 7.8), "Take the road south out of Loch Modan into the Badlands."),
    accept(97617, dorgaron, "Dorgaron of the Explorers' League stands a little east of the road where it enters the Badlands. He wants the league's lost dig gear and artifacts recovered."),
    along(objective(2500, bl(nil, 52.0, 30.0), "On the way south, loot buzzards, crag coyotes and rock elementals for Ghak whenever they are near.",
      "Buzzard Gizzard", "Crag Coyote Fang", "Rock Elemental Shard"), 720),
    accept(720, bl("Crumpled Map", 53.03, 33.94), "Pick up the crumpled map lying beside the road north of the dwarven camp."),
    action("collect", bl("Explorers' League Supplies", 53.03, 34.65), "Search the Explorers' League supplies beside the map for Dorgaron's mining helmet.",
      { item = 278403, name = "Explorers' League Mining Helmet", ifOnQuest = 97617 }),
    accept(719, ryedol, "Prospector Ryedol and Sigrun share the camp in the middle of the Badlands."),
    withGuide("dungeon-uldaman", accept(718, sigrun, "Ask Sigrun beside Ryedol about the missing supplies. If you plan to run Uldaman, the dig is in the cliffs north of the camp.")),
    finish(720, ryedol),
    objective(719, bl(nil, 43.5, 30.5), "Go northwest to the Shadowforge camp. Kill dwarves until Ryedol's lucky pick drops.", "Ryedol's Lucky Pick"),
    objective(718, bl("Supply Crate", 66.9, 23.4), "Cross to the northeast and loot the supply crate at the wrecked camp.", "Supply Crate"),
    finish(718, sigrun), accept(733, sigrun), finish(719, ryedol),
    finish(1106, martek, "Martek lives by the trailer southwest of the camp."), accept(1108, martek),
    accept(703, rigglefuzz, "Rigglefuzz, beside Martek, wants buzzard wings."),
    accept(732, garek, "Garek camps east of Ryedol and wants the Sign of the Earth."),
    finish(738, skeleton, "Agmond's remains lie at the end of the gully in Agmond's End, in the south."), accept(739, skeleton),
    along(objective(739, bl(nil, 49.6, 66.7), "Kill Murdaloc and the Stonevault Bonesnappers in the troggs' cave mouth.", "Murdaloc", "12 Stonevault Bonesnappers"),
      1108),
    along(objective(1108, bl(nil, 50.3, 69.1), "Kill Stonevault troggs until you have the indurium flakes.", "10 Indurium Flake"), 97617),
    along(objective(97617, bl("Pristine Mattock", 49.25, 68.22), "The same troggs carry Unstudied Artifacts for Dorgaron. His Pristine Mattock lies on the ground near the cave mouth.",
      "8 Unstudied Artifact", "Pristine Mattock"), 1108),
    finish(687, theldurin, "Go south to Theldurin's camp at the south end of the Badlands."), accept(692, theldurin),
    objective(692, bl(nil, 53.9, 83.9), "Go on south to the Enraged Rock Elementals behind Theldurin's camp. They drop all three scroll fragments.",
      "Torn Scroll Fragment", "Crumpled Scroll Fragment", "Singed Scroll Fragment"),
    finish(692, theldurin),
    finish(1108, martek), accept(1137, martek, "Keep Martek's news for Fizzle. You pass the Shimmering Flats later."),
    accept(710, lotwil, "Lotwil Veriatus works at his circle at the west end of the Badlands."),
    along(objective(710, bl(nil, 18.0, 42.8), "Break Lesser Rock Elementals west of the circle for small shards.", "10 Small Stone Shard"), 2500),
    finish(710, lotwil), accept(711, lotwil),
    along(objective(711, bl(nil, 14.7, 35.3), "Hunt Rock Elementals farther northwest for the stone slabs.", "3 Large Stone Slab"), 2500),
    finish(711, lotwil), accept(712, lotwil),
    along(objective(703, bl(nil, 16.2, 60.3), "Ride south toward the ogre camp. Giant Buzzards circle the hills on the way: take their wings and gizzards.",
      "4 Buzzard Wing"), 2500),
    along(objective(712, bl(nil, 4.4, 77.9), "Go to the far southwest corner and take bracers from the Greater Rock Elementals.",
      "5 Bracers of Rock Binding"), 733, 732, 2500),
    along(objective(733, bl(nil, 11.0, 80.0), "Kill Dustbelcher ogres in the camp beside them for scrap metal.", "Scrap Metal"), 712, 732),
    objective(732, bl("Boss Tho'grun", 12.6, 75.5), "Boss Tho'grun leads the same ogre camp. Kill him for the Sign of the Earth.", "Sign of the Earth"),
    finish(712, lotwil, "Ride back north to Lotwil with the bracers."),
    finish(703, rigglefuzz, "Ride east to Rigglefuzz."), finish(733, sigrun),
    finish(732, garek),
    taxi("getfp", on.searing("Lanie Reed", 37.9, 30.9), "Thorium Point, Searing Gorge",
      "Take the west road from the Badlands into the Searing Gorge and climb to Thorium Point for the flight path."),
    action("hearth", hearthstove, "Hearth back to Thelsamar.", thelsamar),
    finish(2500, ghak),
    finish(97617, dorgaron, "Ride south down the road to the Badlands and give Dorgaron his gear."),
    finish(739, ironband, "Ride east around the loch to Ironband's Excavation Site and tell Ironband that Murdaloc is dead."),
    taxi("fly", B.at("Gryth Thurden", 55.5, 47.7, 1455), "Ironforge, Dun Morogh", "Fly to Ironforge."),
  })
end

-- Stormwind turn-ins, Booty Bay and the whole of Stranglethorn, then the Swamp of Sorrows and Nethergarde.
do
  local st, sw, sp = on.stv, on.stormwind, on.swamp
  local crank = st("Crank Fizzlebub", 27.12, 77.21)
  local krazek = st("Krazek", 26.94, 77.21)
  local kebok = st("Kebok", 27.0, 77.13)
  local seahorn = st("Fleet Master Seahorn", 27.2, 77.0)
  local revilgaz = st("Baron Revilgaz", 27.23, 76.87)
  local catelyn = st("Catelyn the Blade", 27.3, 77.5)
  local bloads = st("Privateer Bloads", 26.8, 76.4)
  local mackinley = st("\"Sea Wolf\" MacKinley", 27.8, 77.1)
  local drizzlik = st("Drizzlik", 28.29, 77.59)
  local crazz = st("First Mate Crazz", 28.1, 76.22)
  local deeg = st("Deeg", 26.9, 77.3)
  local dizzy = st("Dizzy One-Eye", 28.6, 75.9)
  local slim = st("Whiskey Slim", 27.14, 77.45)
  local fin = st("Fin Fizracket", 27.61, 76.74)
  local shaky = st("\"Shaky\" Phillipe", 26.9, 73.6)
  local ruzzgot = st("Caravaneer Ruzzgot", 27.37, 74.08)
  local lozgil = st("Wharfmaster Lozgil", 26.35, 73.56)
  local dudd = st("Dudd Fizzlescroll", 28.27, 76.35)
  local skindle = st("Innkeeper Skindle", 27.0, 77.3)
  local nimetz = st("Brother Nimetz", 37.83, 3.56)
  local gnaz = st("Gnaz Blunderflame", 50.98, 35.21)
  local knaz = st("Knaz Blunderflame", 51.05, 35.23)
  local ledger = st("Venture Co. Ledger", 42.76, 18.53)
  local ogres = st(nil, 51.1, 27.5)
  local hemet = st("Hemet Nesingwary", 35.66, 10.81)
  local erlgadin = st("Sir S. J. Erlgadin", 35.55, 10.55)
  local barnil = st("Barnil Stonepot", 35.66, 10.53)
  local biggs = sp("Watcher Biggs", 26.74, 59.83)
  local bootyBay = { bind = "Booty Bay" }

  q(543, "The Perenolde Tiara", 40, 30)
  B.elite(543, "Grel'borg the Miser")
  q(542, "Return to Milton", 38, 20, 540)
  q(3636, "Bring the Light", 42, 39)
  q(1477, "Vital Supplies", 45, 40)
  q(1395, "Supplies for Nethergarde", 45, 40, 1477)
  q(209, "Skullsplitter Tusks", 42, 37, 189)
  q(669, "Sunken Treasure", 40, 35, 668)
  q(603, "Ansirem's Key", 37, 32, 602)
  q(610, "\"Pretty Boy\" Duncan", 39, 32, 603)
  q(611, "The Curse of the Tides", 40, 32, 610)
  B.elite(611, "Gazban and the Altar of the Tides murlocs")
  q(600, "Venture Company Mining", 41, 30, 605)
  q(621, "Zanzil's Secret", 44, 35)
  q(617, "Akiris by the Bundle", 43, 38)
  q(623, "Akiris by the Bundle", 43, 38, 617)
  q(606, "Scaring Shaky", 41, 30)
  q(607, "Return to MacKinley", 41, 30, 606)
  q(609, "Voodoo Dues", 44, 30, 607)
  q(613, "Cracking Maury's Foot", 44, 30, 609)
  q(2872, "Stoley's Debt", 45, 40)
  q(595, "The Bloodsail Buccaneers", 41, 37)
  q(597, "The Bloodsail Buccaneers", 41, 37, 595)
  q(599, "The Bloodsail Buccaneers", 41, 37, 597)
  q(604, "The Bloodsail Buccaneers", 43, 37, 599)
  q(587, "Up to Snuff", 41, 37, 595)
  q(576, "Keep An Eye Out", 42, 37, 595)
  q(196, "Raptor Mastery", 41, 28, 195)
  q(197, "Raptor Mastery", 43, 28, 196)
  q(193, "Panther Mastery", 40, 28, 192)
  q(205, "Troll Witchery", 40, 30, 207)
  q(202, "Colonel Kurzen", 40, 30, 574)
  q(208, "Big Game Hunter", 43, 28, { 188, 193, 197 })
  q(206, "Mai'Zoth", 46, 30, { 202, 205 })
  q(338, "The Green Hills of Stranglethorn", 40, 30, 583)
  q(339, "Chapter I", 40, 30)
  q(340, "Chapter II", 40, 30)
  q(341, "Chapter III", 40, 30)
  q(342, "Chapter IV", 40, 30)
  for id = 338, 342 do quest[id].optional = true end
  q(95322, "Get the Goods", 40, 36, nil, true)
  quest[95322].ifDone = 94928
  q(95325, "We've Been Robbed!", 40, 36, 95322, true)
  quest[95325].ifDone = 95322
  q(95326, "The Big Payback", 39, 36, 95325, true)
  quest[95326].ifDone = 95325
  quest[95327].ifDone = 95326
  q(95786, "An Acquaintance in Southshore", 40, 30, 205, true)
  q(97420, "Reduce, Reuse, Reconcile", 36, nil, nil, true)
  q(97405, "Noise Complaints", 44, nil, 97420, true)
  q(95384, "Partial Mystical Notes", 40, 32, nil, true)
  quest[95384].startItem = 213127
  q(95385, "Torn Mystical Scroll", 43, nil, nil, true)
  quest[95385].startItem = 217161
  -- Elites (quest database Forever ranks): the route asks at the pickup.
  elite(193, "Bhag'thera")
  elite(197, "Tethis")
  elite(202, "Colonel Kurzen")
  elite(208, "King Bangalash")
  elite(206, "Mai'Zoth")
  elite(613, "Mosh'Ogg ogres")
  elite(97405, "Mosh'Ogg ogres")
  q(348, "Stranglethorn Fever", 45, 40)
  local fever = accept(348, fin, "Fin Fizracket, on the ground floor below the inn, wants a cure from a witch doctor in Mistvale Valley.")
  fever.elite = "Mokk the Savage"
  q(624, "Cortello's Riddle", 43, 35)
  quest[624].startItem = 4056
  q(625, "Cortello's Riddle", 43, 35, 624)
  q(1398, "Driftwood", 42, 30, 1421)
  q(1425, "Deliver the First Shipment", 42, 30, 1398)
  q(1258, "... and Bugs", 40, 33, 1204)
  q(2864, "Tran'rek", 45, 40)
  q(580, "Whiskey Slim's Lost Grog", 50, 40)

  chapter("stv-41", "Stranglethorn and the Swamp of Sorrows", M.stv, 41, 43, {
    "https://bindonforever.com/zones/stranglethorn-vale",
    "https://bindonforever.com/zones/swamp-of-sorrows",
    "https://forever-xp.com/quests/94929/",
    "https://www.wowhead.com/forever/quest=94929/deliver-the-second-shipment",
    "https://www.wowhead.com/forever/zone=33/stranglethorn-vale",
    "https://forever-xp.com/quests/zone/stranglethorn-vale/",
    "https://github.com/Questie/QuestieDB/tree/0f37b70d070470d50560b1f7d035136ed8a9666f",
    qdb,
  }, { "tanaris-43", "shendralas" }, {
    action("goto", B.at(nil, 73.0, 50.2, 1455), "Take the Deeprun Tram to Stormwind.", { name = "Deeprun Tram to Stormwind", skipOn = 1453 }),
    B.optional(finish(3636, sw("Archbishop Benedictus", 50.3, 45.5), "If you killed Amnennar in Razorfen Downs, report to Archbishop Benedictus in the Cathedral of Light.")),
    accept(1477, sw("High Sorcerer Andromath", 48.71, 87.62), "High Sorcerer Andromath, in the Wizard's Sanctum, sends supplies toward Nethergarde."),
    taxi("fly", B.at("Gyll", 27.5, 77.8, 1434), "Booty Bay, Stranglethorn", "Fly to Booty Bay."),
    finish(669, seahorn, "Fleet Master Seahorn takes the elven gem sample from Faldir's Cove."),
    finish(603, catelyn, "Catelyn the Blade waits for Ansirem's word."), accept(610, catelyn),
    action("sethearth", skindle, "Bind at the Booty Bay inn.", bootyBay),
    accept(606, mackinley),
    fever,
    accept(595, crazz, "First Mate Crazz, on the dock behind the inn, sends you to look for Bloodsail papers."),
    accept(617, bloads, "Privateer Bloads wants reeds from the naga on the west coast."),
    accept(95322, ruzzgot, "After delivering the lion hides to Friz at Powderfuse Port, ask Ruzzgot by the tunnel about the missing Bloodsail trunk."),
    finish(595, st("Bloodsail Correspondence", 27.28, 69.52), "Walk north out of town to the shore camp and read the Bloodsail papers on the barrel."),
    accept(597, st("Bloodsail Correspondence", 27.28, 69.52), "Read the Bloodsail Correspondence again and accept its follow-up before going back to Crazz."),
    objective(610, st("\"Pretty Boy\" Duncan", 27.4, 69.4), "Kill \"Pretty Boy\" Duncan in the same camp and take Catelyn's blade.", "Catelyn's Blade"),
    objective(617, st(nil, 26.3, 62.6), "Kill Naga Explorers on the coast north of town for Akiris reeds.", "10 Bundles of Akiris Reed"),
    along(objective(606, st(nil, 33.0, 65.3), "Go east into Mistvale Valley and loot giblets from the elder gorillas.", "5 Mistvale Giblets"), 348),
    action("collect", st(nil, 33.0, 65.3), "The same gorillas drop Gorilla Fangs. Keep killing them until you have 10 for Witch Doctor Unbagwa.",
      { item = 2799, count = 10, name = "Gorilla Fangs", ifOnQuest = 348 }),
    objective(348, st("Witch Doctor Unbagwa", 35.27, 60.41),
      "Go northeast to Witch Doctor Unbagwa's camp and give him the fangs. He calls three waves of gorillas, then Mokk the Savage: kill Mokk for his heart. Bring a partner if you can.",
      "Heart of Mokk"),
    objective(95322, st("Bloodsail Trunk", 29.9, 71.0), "On the way back to town, look for the Bloodsail Trunk behind a tree on the hill just outside Booty Bay.", "Bloodsail Trunk"),
    finish(95322, ruzzgot), accept(95325, ruzzgot),
    finish(597, crazz), accept(599, crazz),
    finish(610, catelyn), accept(611, catelyn),
    finish(606, shaky, "\"Shaky\" Phillipe waits on the dock at the town's mouth."), accept(607, shaky),
    finish(607, mackinley), accept(609, mackinley),
    finish(348, fin, "Give Fin Fizracket the Heart of Mokk."),
    finish(617, bloads),
    finish(599, seahorn), accept(604, seahorn),
    accept(587, deeg, "Deeg wants his snuff back from the Bloodsail pirates."), accept(576, dizzy),
    along(B.objectivePart(604, 1, st(nil, 27.1, 83.1), "Leave through the south tunnel and kill Bloodsail Swashbucklers on the Wild Shore.",
      "10 Bloodsail Swashbucklers"), 587, 576),
    along(B.objectivePart(604, 2, st("Bloodsail Charts", 27.73, 83.1), "Search the Wild Shore camps for a copy of the charts.", "Bloodsail Charts"), 587, 576),
    along(B.objectivePart(604, 3, st("Bloodsail Orders", 27.18, 82.66), "Find the orders in the same string of camps.", "Bloodsail Orders"), 587, 576),
    along(objective(587, st(nil, 28.9, 82.7), "The pirates on this shore drop Deeg's snuff.", "15 Snuff"), 604, 576),
    along(objective(576, st(nil, 28.9, 82.7), "Loot Dizzy's Eye from the pirates on this shore.", "Dizzy's Eye"), 604, 587),
    action("collect", st("Bloodsail ship", 29.2, 88.6), "With a group, look for Cortello's scroll below deck on one of the three Bloodsail ships. Try the middle or eastern ship if it is missing.",
      { item = 4056, name = "Cortello's Riddle", unlessDone = 624, optional = true }),
    withItem(4056, accept(624, nil, "Read Cortello's Riddle from your bags. The first clue is in the Swamp of Sorrows.")),
    finish(587, deeg), finish(604, seahorn), finish(576, dizzy),
    accept(621, crank, "Take Zanzil's Secret from Crank before heading to the ruins with MacKinley's Voodoo Dues."),
    action("goto", st(nil, 40.0, 58.2), "Ride out of Booty Bay and head northeast to the southeastern Zanzil ruins."),
    along(B.objectivePart(609, 3, st("Chucky \"Ten Thumbs\"", 40.0, 58.2), "Start at the southeastern ruins for Chucky's ring.",
      "Chucky's Huge Ring"), 621),
    along(B.objectivePart(609, 1, st("Maury \"Club Foot\" Wilkins", 35.3, 51.3), "Continue to the western ruins for Maury's foot.",
      "Maury's Clubbed Foot"), 621),
    along(B.objectivePart(609, 2, st("Jon-Jon the Crow", 34.9, 51.8), "Jon-Jon stands near Maury. Kill him for the spyglass.",
      "Jon-Jon's Golden Spyglass"), 621),
    along(objective(621, st(nil, 37.3, 55.1), "Loot twelve samples of Zanzil's Mixture from his followers around both ruins.", "12 Zanzil's Mixture"), 609),
    action("goto", mackinley, "Return to Booty Bay before the northern loop. MacKinley then sends you to the ogres."),
    finish(621, crank),
    finish(609, mackinley), accept(613, mackinley, "Bring a group to the Mosh'Ogg mound for Maury's Key."),
    accept(209, kebok, "Kebok, on the top floor, wants Skullsplitter tusks from the ruins east of the Venture Co. mine."),
    accept(600, crank, "Take Crank's mining job for the same ride north."),
    accept(628, drizzlik),
    action("goto", st(nil, 31.8, 40.9), "Ride north out of Booty Bay to the raptor grounds west of the main road."),
    objective(196, st(nil, 31.8, 40.9), "Ride north through Mistvale toward the ruins and hunt Jungle Stalkers.", "10 Jungle Stalkers"),
    objective(600, st(nil, 41.7, 43.7), "Go east to the Venture Co. mine and take crystals from the workers.", "10 Singing Blue Crystal"),
    along(objective(209, st(nil, 45.8, 42.3), "Clear the Skullsplitter camp just east of the mine. Tusks drop from every troll there.", "18 Skullsplitter Tusk"),
      205),
    along(objective(205, st(nil, 45.8, 42.3), "Loot four fetishes from the Mystics and Witch Doctors. Keep any mystical notes or scrolls they drop for Dudd in Booty Bay.",
      "4 Skullsplitter Fetishes"), 209),
    accept(97420, gnaz, "Find Gnaz Blunderflame by the road south of the ogre mound. He wants oil from Lake Nazferiti."),
    objective(193, st("Bhag'thera", 49.6, 24.0), "Bhag'thera, an elite panther, prowls the ridge east of the road. Pull her away from the other cats.",
      "Fang of Bhag'thera"),
    along(objective(97420, st(nil, 40.6, 17.2), "At the lake, loot crude oil from Venture Co. Mechanics and look for drums at the camp.",
      "4 Drums of Crude Oil"), 95325, 95326),
    finish(95325, ledger, "Read the ledger at the Venture Co. camp east of the lake."), accept(95326, ledger),
    along(objective(95326, st("Venture Co. Agent", 43.5, 20.3), "Find the Venture Co. Agent in the building south of the ledger and recover Ruzzgot's Shipment.",
      "Ruzzgot's Shipment"), 97420),
    note(objective(202, st(nil, 48.5, 6.0), "Fight into the Kurzen caves for the Kurzen Elites and Subchiefs, then Colonel Kurzen at the back. He is elite: bring a group.",
      "6 Kurzen Elites", "4 Kurzen Subchiefs", "Kurzen's Head"), "Positions are quest database's cave spawns (Kurzen 49.9, 4.0); the cave layout needs an in-game check."),
    finish(205, nimetz, "Brother Nimetz is at the Rebel Camp."),
    forDungeon(accept(95786, nimetz, "Take Nimetz's report to Loremaster Dibbs in Southshore to unlock the Alliance Drowned City quests."), "dungeon-drowned-city"),
    finish(202, st("Lieutenant Doren", 38.0, 3.0)),
    accept(206, nimetz, "After Troll Witchery and Colonel Kurzen, Nimetz sends a group to Mai'Zoth at the Mosh'Ogg mound."),
    finish(193, erlgadin, "Ride south to Nesingwary's camp."), finish(196, hemet), accept(197, hemet),
    -- The pages drop at random while you hunt: each chapter shows only once you carry its full set.
    accept(338, barnil, "Take Barnil's book quest if you collected Green Hills of Stranglethorn pages while hunting."),
    B.ifItems({ { 2725, 1 }, { 2728, 1 }, { 2730, 1 }, { 2732, 1 } }, accept(339, barnil, "You carry pages 1, 4, 6 and 8: bind them into Chapter I.")),
    B.ifReady(finish(339, barnil)),
    B.ifItems({ { 2734, 1 }, { 2735, 1 }, { 2738, 1 }, { 2740, 1 } }, accept(340, barnil, "You carry pages 10, 11, 14 and 16: bind them into Chapter II.")),
    B.ifReady(finish(340, barnil)),
    B.ifItems({ { 2742, 1 }, { 2744, 1 }, { 2745, 1 }, { 2748, 1 } }, accept(341, barnil, "You carry pages 18, 20, 21 and 24: bind them into Chapter III.")),
    B.ifReady(finish(341, barnil)),
    B.ifItems({ { 2749, 1 }, { 2750, 1 }, { 2751, 1 } }, accept(342, barnil, "You carry pages 25, 26 and 27: bind them into Chapter IV.")),
    B.ifReady(finish(342, barnil)),
    B.ifReady(finish(338, barnil, "Give Barnil all four completed chapters.")),
    objective(628, st(nil, 25.4, 19.2), "Hunt the Elder Saltwater Crocolisks on the west coast for Drizzlik's skin. They are elite but a few levels below you.",
      "Elder Crocolisk Skin"),
    withItem(4027, objective(611, st("Altar of the Tides", 24.96, 23.58),
      "Swim to the altar in the Vile Reef. Use Catelyn's Blade at the altar to summon Gazban, then kill him and take the stone.",
      "Stone of the Tides")),
    action("goto", st(nil, 28.5, 43.7), "Follow the coast south to the raptor grounds. Keep clear of Grom'gol's Horde guards."),
    objective(197, st("Tethis", 28.5, 43.7), "Tethis, an elite raptor, circles the ruins where you hunted the Jungle Stalkers. Kill him for his talon.", "Talon of Tethis"),
    finish(197, hemet), accept(208, hemet),
    objective(208, st("King Bangalash", 38.2, 35.6), "King Bangalash, an elite white tiger, holds the hill east of the road with his panthers. Kill the cubs first.",
      "Head of Bangalash"),
    finish(97420, gnaz), accept(97405, knaz, "If you have a group, ask Knaz about the Mosh'Ogg ogres standing north of camp."),
    along(objective(97405, ogres, "At the Mosh'Ogg mound, kill three of each ogre on Knaz's list. Pull from the edge with your group.",
      "3 Mosh'Ogg Spellcrafters", "3 Mosh'Ogg Warmongers", "3 Mosh'Ogg Maulers", "3 Mosh'Ogg Shamans"), 206, 613),
    along(objective(206, st("Mai'Zoth", 52.9, 27.6), "Fight up the same ogre mound to Mai'Zoth and take the Mind's Eye. Bring a group.",
      "Mind's Eye"), 97405, 613),
    along(objective(613, ogres, "The Mosh'Ogg ogres at the mound also carry Maury's Key.", "Maury's Key"), 97405, 206),
    finish(97405, knaz),
    finish(206, nimetz, "Report back to Nimetz at the Rebel Camp if your group killed Mai'Zoth. Fly back from Darkshire if your hearthstone is cooling down."),
    finish(208, hemet, "Ride to Nesingwary's camp, south of the Rebel Camp, and give Hemet the Head of Bangalash."),
    action("hearth", skindle, "Hearth back to Booty Bay.", bootyBay),
    finish(600, crank), finish(209, kebok),
    finish(611, revilgaz),
    finish(95326, ruzzgot), accept(95327, ruzzgot, "Ruzzgot's follow-up goes back to Friz in Powderfuse Port. Take it if you plan to return to the Riverglades."),
    withItem(213127, accept(95384, dudd, "Read any Partial Mystical Notes you looted and show them to Dudd near the bank.")), finish(95384, dudd),
    withItem(217161, accept(95385, dudd, "Read any Torn Mystical Scroll the Skullsplitters or Bloodsail Warlocks dropped.")), finish(95385, dudd),
    finish(628, drizzlik), finish(613, mackinley),
    accept(623, bloads, "Before leaving the bay, take the reeds from Bloads to Privateer Groy in Theramore."),
    accept(2872, mackinley, "MacKinley's debt is collected in Steamwheedle Port, Tanaris."),
    accept(97332, lozgil, "Take Lozgil's replacement shipment if you plan to return to Powderfuse Port."),
    accept(580, slim, "Whiskey Slim's lost grog is in the Hinterlands. Keep it for later."),
    taxi("fly", B.at("Felicia Maline", 77.49, 44.29, 1431), "Darkshire, Duskwood", "Fly to Darkshire."),
    finish(1477, on.duskwood("Watchmaster Sorigal", 75.78, 46.16), "Watchmaster Sorigal stands by the town hall."),
    accept(1395, on.duskwood("Watchmaster Sorigal", 75.78, 46.16)),
    action("goto", sp(nil, 3.0, 61.0), "Take the east road through Deadwind Pass into the Swamp of Sorrows."),
    finish(624, sp("A Soggy Scroll", 22.87, 48.19), "Read the soggy scroll under the bridge in the swamp's west."),
    accept(625, sp("A Soggy Scroll", 22.87, 48.19), "The riddle continues in Dustwallow Marsh. Keep it for Theramore."),
    accept(1398, biggs, "Watcher Biggs camps on the road south of the bridge."),
    along(objective(1398, sp(nil, 87.30, 78.10), "Cross the swamp to Misty Reed Strand in the far east. Pick up the sundried driftwood on the beach.",
      "8 Sundried Driftwood"), 1258),
    along(objective(1258, sp(nil, 87.00, 77.40), "Kill crawlers on the same beach for their legs.", "12 Pristine Crawler Leg"), 1398),
    finish(1398, biggs), accept(1425, biggs),
    B.with({ ifDone = 1398 }, B.optional(accept(94929, biggs,
      "After Driftwood, Biggs offers a second shipment. Take it if you plan to visit Demar Brant at Farholde Keep in the Riverglades."))),
    action("goto", on.blasted(nil, 60.0, 15.0), "Take the road south out of the swamp into the Blasted Lands and head to Nethergarde Keep."),
    finish(1425, on.blasted("Quartermaster Lungertz", 66.52, 21.39)), finish(1395, on.blasted("Quartermaster Lungertz", 66.52, 21.39)),
    taxi("getfp", on.blasted("Alexandra Constantine", 65.5, 24.3), "Nethergarde Keep, Blasted Lands", "Learn the Nethergarde flight path from Alexandra Constantine, up on the platform."),
    taxi("fly", B.at("Gyll", 27.5, 77.8, 1434), "Booty Bay, Stranglethorn", "Fly back to Booty Bay."),
    accept(2864, krazek, "Before the boat, see Krazek on the top floor of the inn: he has a letter for Tran'rek in Gadgetzan."),
    withGuide("riverglades-farholde", action("note", nil,
      "Open the Farholde guide for Biggs's shipment and the Powderfuse Port deliveries. If you are continuing to Tanaris, abandon any of those deliveries before sailing.",
      { name = "Riverglades deliveries", drop = { 94929, 95327, 97332 } })),
    action("boat", st(nil, 25.8, 73.1), "Take the boat from Booty Bay to Ratchet. Check the guide when it docks.",
      { name = "Booty Bay - Ratchet", skipOn = M.barrens }),
  })
end

-- Theramore errands, Gadgetzan, the Shimmering Flats and Steamwheedle Port.
do
  local tn, dm, fl = on.tanaris, on.dustwallow, on.needles
  local bilgewhizzle = tn("Chief Engineer Bilgewhizzle", 52.46, 28.51)
  local luglunket = tn("Spigot Operator Luglunket", 52.49, 28.45)
  local curgle = tn("Curgle Cranklehop", 52.36, 26.91)
  local tranrek = tn("Tran'rek", 51.57, 26.76)
  local shreev = tn("Shreev", 50.96, 27.24)
  local yehkinya = tn("Yeh'kinya", 67.0, 22.4)
  local razzeric = fl("Razzeric", 80.33, 76.09)
  local pozzik = fl("Pozzik", 80.18, 75.88)
  local fizzle = fl("Fizzle Brassbolts", 78.06, 77.13)
  local kravel = fl("Kravel Koalbeard", 77.79, 77.27)
  local janene = dm("Innkeeper Janene", 66.6, 45.2)
  local jameson = dm("Guard Jameson", 66.1, 45.9)

  q(1187, "Razzeric's Tweaking", 41, 29, 1186)
  q(1188, "Safety First", 41, 29, 1187)
  q(1190, "Keeping Pace", 41, 29, 1137)
  q(1194, "Rizzle's Schematics", 41, 29, 1190)
  q(1112, "Parts for Kravel", 36, 30, 1111)
  q(1114, "Delivery to the Gnomes", 36, 30, 1112)
  q(1690, "Wastewander Justice", 43, 40)
  q(1707, "Water Pouch Bounty", 44, 40)
  q(3022, "Handle With Care", 47, 42)
  q(3520, "Screecher Spirits", 44, 40)
  q(626, "Cortello's Riddle", 51, 35, 625)
  q(1452, "Rhapsody's Kalimdor Kocktail", 43, 38, 1451)
  -- Forever quest (no quest database record; level from the published quest page's XP figure).
  q(98233, "Sword in the Slime", 42, 35, nil, true)

  chapter("tanaris-43", "Tanaris: Gadgetzan and the Shimmering Flats", M.tanaris, 43, 44, {
    "https://bindonforever.com/zones/tanaris",
    "https://bindonforever.com/zones/thousand-needles",
    "https://www.wowhead.com/forever/zone=440/tanaris",
    qdb,
  }, { "feralas-44", "shendralas" }, {
    accept(1112, on.barrens("Wharfmaster Dizzywig", 63.35, 38.45), "Wharfmaster Dizzywig, on the Ratchet dock where the boat lands, has parts for Kravel in the Shimmering Flats."),
    taxi("fly", B.at("Baldruc", 67.5, 51.3, 1445), "Theramore, Dustwallow Marsh", "Fly from Ratchet to Theramore."),
    finish(623, dm("Privateer Groy", 67.7, 51.7), "Privateer Groy is on the Theramore docks."),
    finish(1258, dm("Morgan Stern", 66.3, 45.5), "Morgan Stern, in the Theramore inn, takes the crawler legs."),
    accept(98233, jameson, "Guard Jameson, outside the inn, lost his training sword to an ooze across the bay."),
    action("sethearth", janene, "Bind at the Theramore inn, north of the docks.", { bind = "Theramore Isle" }),
    objective(1187, dm(nil, 54.1, 56.5), "Take the road west out of Theramore and look for the Seaforium booster in the wrecked camp south of the road.",
      "Seaforium Booster"),
    along(note(objective(98233, dm(nil, 52.9, 55.2), "Kill the swamp oozes in the bog beside the camp until Jameson's sword turns up.",
      "Jameson's Training Sword"), "Which ooze carries the sword is not published; the Acidic Swamp Oozes gather here (quest database)."), 1187),
    finish(625, dm("Musty Scroll", 31.1, 66.14), "Follow the riddle to the musty scroll in the southwest of the marsh."),
    accept(626, dm("Musty Scroll", 31.1, 66.14), "The last clue points to the Hinterlands. Keep it for later."),
    action("goto", jameson, "Ride back east along the road to Theramore."),
    finish(98233, jameson, "Give Guard Jameson his sword before you fly."),
    taxi("fly", B.at("Bera Stonehammer", 51, 29.3, 1446), "Gadgetzan, Tanaris", "Fly to Gadgetzan."),
    withGuide("dungeon-zul-farrak", accept(1690, bilgewhizzle,
      "Chief Engineer Bilgewhizzle and the spigot operator stand by the water tower. Gadgetzan also hands out the Zul'Farrak quests: plan the run here if you want it.")),
    accept(1707, luglunket),
    accept(3022, curgle, "Curgle wants a crate carried to Rut'theran Village. You will pass there from Feralas."),
    finish(2864, tranrek, "Tran'rek sits by the bank."),
    action("goto", fl(nil, 75.0, 90.0), "Ride north out of Gadgetzan along the road to the Mirage Raceway in the Shimmering Flats."),
    finish(1187, razzeric), accept(1188, razzeric, "Razzeric wants the booster checked by Shreev in Gadgetzan."),
    finish(1137, fizzle, "Fizzle Brassbolts is beside the raceway's grandstand."),
    accept(1190, pozzik),
    finish(1190, fl("Rizzle's Unguarded Plans", 77.21, 77.39), "Ask Zamek for his distraction, then grab Rizzle's plans in the gnome camp."),
    accept(1194, fl("Rizzle's Unguarded Plans", 77.21, 77.39)), finish(1194, pozzik),
    finish(1112, kravel, "Give Kravel Koalbeard the parts from Ratchet."), accept(1114, kravel),
    finish(1114, fizzle, "Hand the delicate car parts to Fizzle beside him."),
    action("goto", tn(nil, 51.5, 28.0), "Ride back south to Gadgetzan."),
    finish(1188, shreev, "Shreev sells goods by the north gate."),
    action("goto", tn(nil, 66.6, 23.0), "Take the road northeast to Steamwheedle Port."),
    accept(3520, yehkinya, "Yeh'kinya wants screecher spirits from Feralas. The pirate quests here wait until you are back at 49."),
    along(objective(1690, tn(nil, 63.9, 31.6), "Kill Wastewander Bandits and Thieves in the dunes south of the port.",
      "10 Wastewander Bandits", "10 Wastewander Thieves"), 1707),
    along(objective(1707, tn(nil, 63.9, 31.6), "The same bandits carry the water pouches.", "5 Wastewander Water Pouch"), 1690),
    B.objectivePart(1452, 1, tn(nil, 44.6, 39.6), "Hunt Rocs in the hills southwest of Gadgetzan for Rhapsody's gizzards.", "3 Roc Gizzard"),
    finish(1690, bilgewhizzle), finish(1707, luglunket),
  })
end

-- Feathermoon Stronghold and the Feralas mainland, with a trip to Rut'theran and Darnassus.
do
  local fe, tel = on.feralas, on.teldrassil
  local shandris = fe("Shandris Feathermoon", 30.28, 46.17)
  local latronicus = fe("Latronicus Moonspear", 30.38, 46.17)
  local ginro = fe("Ginro Hearthkindle", 31.86, 45.13)
  local quintis = fe("Quintis Jonespyre", 32.45, 43.79)
  local vestia = fe("Vestia Moonspear", 30.08, 45.06)
  local pratt = fe("Pratt McGrubben", 30.63, 42.71)
  local troyas = fe("Troyas Moonbreeze", 31.78, 45.5)
  local angelas = fe("Angelas Moonbreeze", 31.83, 45.61)
  local kindal = fe("Kindal Moonweaver", 65.94, 45.65)
  local jerkai = fe("Jer'kai Moonweaver", 65.95, 45.61)
  local gazebo = fe("Solarsal Gazebo", 26.31, 52.34)
  local rowboat = fe("Wrecked Row Boat", 45.44, 64.96)
  local backpacks = fe("Large Leather Backpacks", 73.32, 56.31)
  local pod = fe("Zukk'ash Pod", 72.07, 63.72)
  local fyldren = fe("Fyldren Moonfeather", 30.2, 43.2)
  local shyria = fe("Innkeeper Shyria", 31.0, 43.5)
  local erelas = tel("Erelas Ambersky", 55.5, 92.05)
  local daryn = tel("Daryn Lightwind", 55.41, 92.23)
  local feathermoon = { bind = "Feathermoon Stronghold" }

  q(4124, "The Missing Courier", 43, 40)
  q(4125, "The Missing Courier", 43, 40, 4124)
  q(4127, "Boat Wreckage", 44, 40, 4125)
  q(4129, "The Knife Revealed", 44, 40, 4127)
  q(4130, "Psychometric Reading", 44, 40, 4129)
  q(4131, "The Woodpaw Gnolls", 44, 40, 4130)
  q(4135, "The Writhing Deep", 46, 40, 4131)
  q(4265, "Freed from the Hive", 46, 40, 4135)
  q(4266, "A Hero's Welcome", 46, 40, 4265)
  q(4267, "Rise of the Silithid", 46, 40, 4266)
  q(2866, "The Ruins of Solarsal", 43, 40)
  q(2867, "Return to Feathermoon Stronghold", 43, 40, 2866)
  q(3130, "Against the Hatecrest", 43, 40, 2867)
  q(2869, "Against the Hatecrest", 43, 40, 3130)
  q(2870, "Against Lord Shalzaru", 45, 40, 2869)
  q(2871, "Delivering the Relic", 45, 40, 2870)
  q(2821, "The Mark of Quality", 46, 40)
  q(2939, "In Search of Knowledge", 47, 42)
  q(2940, "Feralas: A History", 47, 42, 2939)
  q(2941, "The Borrower", 48, 42, 2940)
  q(2982, "The High Wilderness", 44, 39)
  q(2766, "Find OOX-22/FE!", 45, 40)
  quest[2766].startItem = 8705
  q(2767, "Rescue OOX-22/FE!", 45, 40, 2766)
  q(2969, "Freedom for All Creatures", 47, 38)
  q(2970, "Doling Justice", 47, 38, 2969)
  q(2972, "Doling Justice", 47, 38, 2970)
  q(4281, "Thalanaar Delivery", 44, 40)
  quest[4281].startItem = 11463
  q(3661, "Favored of Elune?", 47, 42)
  q(3445, "The Sunken Temple", 51, 46)

  chapter("feralas-44", "Feralas: Feathermoon and the Twin Colossals", M.feralas, 44, 48, {
    "https://bindonforever.com/zones/feralas",
    "https://www.wowhead.com/forever/zone=357/feralas",
    qdb,
  }, { "hinterlands-48", "searing-gorge", "blasted-lands-47" }, {
    taxi("fly", B.at("Fyldren Moonfeather", 30.2, 43.2, 1444), "Feathermoon, Feralas", "Fly from Gadgetzan to Feathermoon Stronghold."),
    accept(2821, pratt, "Pratt McGrubben, by the flight master, wants thick yeti hides."),
    action("sethearth", shyria, "Bind at the Feathermoon inn.", feathermoon),
    accept(2866, shandris, "Shandris Feathermoon commands the stronghold from the building at its south end."),
    accept(4124, latronicus),
    accept(2939, troyas), accept(2982, angelas),
    finish(4124, ginro), accept(4125, ginro),
    finish(2866, gazebo, "Swim south to the Isle of Dread and find the gazebo at the Ruins of Solarsal."),
    accept(2867, gazebo), finish(2867, shandris), accept(3130, shandris),
    finish(3130, latronicus), accept(2869, latronicus),
    objective(2869, fe(nil, 26.6, 53.4), "Go southwest to the Ruins of Solarsal and kill the Hatecrest naga for their scales.", "10 Hatecrest Naga Scale"),
    finish(2869, latronicus), accept(2870, latronicus),
    objective(2870, fe("Lord Shalzaru", 28.5, 70.6), "Lord Shalzaru holds the cave at the south tip of the isle. Kill him for the relic.", "Mysterious Relic"),
    finish(2870, latronicus), accept(2871, latronicus), finish(2871, vestia),
    finish(4125, rowboat, "Take the ferry to the mainland and follow the coast south to the wrecked rowboat."),
    accept(4127, rowboat), finish(4127, ginro, "Bring the knife back to Ginro on Feathermoon."), accept(4129, ginro),
    finish(4129, quintis), accept(4130, quintis), finish(4130, ginro), accept(4131, ginro),
    action("goto", fe(nil, 55.4, 45.5), "Ferry back to the mainland and ride east along the road to the Twin Colossals."),
    objective(2821, fe(nil, 53.5, 55.5), "Kill Feral Scar yetis in the cave south of the road for thick hides. Keep any OOX distress beacon that drops.",
      "10 Thick Yeti Hide"),
    withItem(8705, accept(2766, nil, "If a yeti dropped the OOX-22/FE beacon, use it.")),
    finish(2766, fe("Homing Robot OOX-22/FE", 53.35, 55.7), "The robot hides in the yeti cave."),
    note(accept(2767, fe("Homing Robot OOX-22/FE", 53.35, 55.7), "Escort OOX-22/FE out of the cave and up the coast. It is a long escort; bring a partner."),
      "Escort path and ambushes need an in-game check."),
    objective(2767, fe(nil, 45.7, 43.4), "The robot walks northwest to the coast. Keep it alive until it flies off.", "Escort OOX-22/FE"),
    along(B.withItem(10699, objective(3520, fe(nil, 58.6, 58.8), "Ride east to the Gordunni ruins, south of the road. Kill Vale Screechers, use Yeh'kinya's Bramble on each corpse, then talk to the spirit it releases. Repeat for three spirits.", "Screecher Spirit")), 2982),
    B.objectivePart(1452, 2, fe(nil, 59.3, 60.6), "Hunt Ironfur bears for Rhapsody's livers.", "3 Ironfur Liver"),
    B.objectivePart(1452, 3, fe(nil, 62.0, 58.0), "Groddoc apes in the same valley give the other livers.", "3 Groddoc Liver"),
    along(objective(2982, fe(nil, 61.0, 56.1), "Clear Gordunni ogres in the ruins east of the Colossals.",
      "8 Gordunni Brutes", "8 Gordunni Shamans", "8 Gordunni Warlocks"), 3520, 1452),
    accept(2969, kindal, "Kindal and Jer'kai Moonweaver camp at Ancient Glade, just north of the road."),
    objective(2969, fe(nil, 66.7, 46.8), "Free the sprite darters trapped in cages at the Grimtotem camp.", "Sprite darters freed"),
    finish(2969, kindal), accept(2970, jerkai),
    objective(2970, fe(nil, 66.9, 38.8), "Kill Grimtotem naturalists, raiders and shamans at the camp north of the glade.",
      "12 Grimtotem Naturalists", "12 Grimtotem Raiders", "12 Grimtotem Shamans"),
    finish(2970, jerkai), accept(2972, jerkai, "Jer'kai's report goes to Tyrande in Darnassus."),
    finish(4131, backpacks, "Go southeast to the Woodpaw gnoll camp and find the backpacks."),
    accept(4135, backpacks),
    withItem(11463, accept(4281, backpacks, "If you found the undelivered parcel, keep it for Thalanaar.")),
    finish(4135, pod, "Enter the Writhing Deep south of the camp and find the Zukk'ash pod."),
    accept(4265, pod),
    objective(4265, pod, "Free the captive from the pod and help him out of the hive.", "Captive freed"),
    finish(4281, fe("Falfindel Waywarder", 89.64, 46.57), "Ride east along the road to Thalanaar and hand Falfindel the parcel."),
    action("hearth", shyria, "Hearth back to Feathermoon.", feathermoon),
    finish(2821, pratt), finish(4265, ginro), accept(4266, ginro), finish(4266, shandris), accept(4267, shandris),
    finish(2982, angelas), accept(3445, angelas, "Angelas sends you to Marvon Rivetseeker in Tanaris. Keep it for later."),
    taxi("fly", B.at("Vesprystus", 58.4, 94.02, 1438), "Rut'theran Village, Teldrassil", "Fly to Rut'theran Village."),
    finish(3022, erelas, "Give Curgle's crate to Erelas Ambersky."),
    accept(3661, erelas, "Erelas wants wildkin feathers from the Hinterlands. Keep it for later."),
    finish(2939, daryn),
    accept(2940, tel("Feralas: A History", 55.22, 91.46), "Read the book on the table beside Daryn."),
    finish(2940, daryn), accept(2941, daryn, "Daryn's book goes back to Curgle in Gadgetzan."),
    action("goto", tel(nil, 55.9, 89.5), "Take the portal up into Darnassus."),
    B.optional(finish(1044, on.darnassus("Thyn'tel Bladeweaver", 61.78, 39.19), "Give Thyn'tel the report on the Scythe of Elune if you carried it from Darkshire.")),
    finish(4267, on.darnassus("Gracina Spiritmight", 41.83, 85.62), "Gracina is in the Temple of the Moon."),
    finish(2972, on.darnassus("Tyrande Whisperwind", 39.1, 81.59), "Tyrande stands at the temple's upper level."),
    action("collect", on.darnassus("Auctioneer Tolon", 56.4, 51.8),
      "If they are cheap, buy 5 Troll Tribal Necklaces at the Auction House for Fraggar in the Hinterlands. Use Next to skip: the Witherbark trolls there drop them.",
      { item = 9259, count = 5, name = "Troll Tribal Necklaces" }),
    taxi("fly", B.at("Bera Stonehammer", 51, 29.3, 1446), "Gadgetzan, Tanaris", "Fly back down to Gadgetzan."),
  })
end

-- Gadgetzan's water survey, then the Hinterlands from Aerie Peak.
do
  local tn, hl = on.tanaris, on.hinterlands
  local fizzledowser = tn("Senior Surveyor Fizzledowser", 50.21, 27.48)
  local pestlezugg = tn("Alchemist Pestlezugg", 50.89, 26.96)
  local curgle = tn("Curgle Cranklehop", 52.36, 26.91)
  local fizzgrimble = tn("Innkeeper Fizzgrimble", 52.5, 27.9)
  local talonaxe = hl("Gryphon Master Talonaxe", 9.75, 44.47)
  local rhapsody = hl("Rhapsody Shindigger", 26.94, 48.59)
  local fraggar = hl("Fraggar Thundermantle", 14.83, 44.57)
  local maret = hl("Farseer Maret Firetend", 14.34, 42.61)
  local tove = hl("Tove Redstone", 11.84, 46.7)
  local gadgetzan = { bind = "Gadgetzan" }

  q(2944, "The Super Snapper FX", 48, 42, 2941)
  q(992, "Gadgetzan Water Survey", 46, 38)
  q(82, "Noxious Lair Investigation", 47, 39, 992)
  q(2988, "Witherbark Cages", 45, 40)
  q(2989, "The Altar of Zul", 48, 40, 2988)
  q(1469, "Rhapsody's Tale", 43, 38, 1452)
  q(2880, "Troll Necklace Bounty", 45, 40)
  q(2877, "Skulk Rock Clean-up", 48, 40)
  q(86616, "Repurposed Totems", 48, nil, nil, true)
  q(86620, "Fledgling Rescue", 41, 40, nil, true)
  q(86615, "Treaty Obligations", 41, 40, nil, true)
  quest[86616].optional = true
  q(485, "Find OOX-09/HL!", 48, 43)
  quest[485].startItem = 8704
  q(836, "Rescue OOX-09/HL!", 48, 43, 485)
  q(2990, "Thadius Grimshade", 47, 40, 2989)

  chapter("hinterlands-48", "The Hinterlands from Aerie Peak", M.hinterlands, 48, 49, {
    "https://bindonforever.com/zones/the-hinterlands",
    "https://bindonforever.com/zones/tanaris",
    "https://www.wowhead.com/forever/zone=47/the-hinterlands",
    qdb,
  }, { "ungoro-49", "searing-gorge", "blasted-lands-47" }, {
    action("sethearth", fizzgrimble, "Bind at the Gadgetzan inn. You come back here for Un'Goro.", gadgetzan),
    finish(2941, curgle, "Return Daryn's book to Curgle Cranklehop."),
    accept(2944, curgle, "Curgle lends you his camera for a turtle photo in the Hinterlands."),
    accept(992, fizzledowser, "Senior Surveyor Fizzledowser stands by the Gadgetzan water tower."),
    objective(992, tn(nil, 39.0, 29.2), "Ride west to the pool at Sandsorrow Watch and use the dowsing widget beside it.", "Tapped Dowsing Widget"),
    finish(992, fizzledowser), accept(82, fizzledowser),
    objective(82, tn(nil, 35.7, 39.8), "Kill Centipaar silithids in and around the Noxious Lair until the insect parts drop.", "Centipaar Insect Parts"),
    finish(82, pestlezugg, "Alchemist Pestlezugg is in the house beside the inn."),
    action("fly", on.dustwallow("Baldruc", 67.5, 51.3), "Fly to Theramore.",
      { flight = "Theramore, Dustwallow Marsh", skipOn = { M.wetlands, M.arathi } }),
    action("boat", on.dustwallow(nil, 71.5, 56.3), "Take the ship to Menethil Harbor. Check the guide when it docks.",
      { name = "Theramore - Menethil Harbor", skipOn = { M.wetlands, M.arathi } }),
    action("fly", on.arathi("Cedrik Prose", 45.7, 46.1), "Fly to Refuge Pointe.",
      { flight = "Refuge Pointe, Arathi", skipOn = M.arathi }),
    B.withGuide("the-orphan", action("goto", hl(nil, 9.0, 47.0), "Ride west out of Arathi through Hillsbrad and take the pass north into the Hinterlands. Aerie Peak is just inside.")),
    taxi("getfp", B.at("Guthrum Thunderfist", 11.1, 46.2, 1425), "Aerie Peak, The Hinterlands", "Learn the Aerie Peak flight path from Guthrum Thunderfist."),
    accept(86615, tove, "Tove Redstone, below the flight master, has lost the ambassador's satchel."),
    accept(2988, talonaxe), accept(86620, talonaxe, "Talonaxe also wants his lost gryphon eggs back."),
    accept(2880, fraggar, "Fraggar wants troll necklaces. Witherbark trolls drop them; turn them in when you have five."),
    accept(2877, fraggar),
    objective(86615, hl("Diplomatic Satchel", 13.46, 42.52), "The satchel lies inside Wildhammer Keep, just north of Fraggar.", "Diplomatic Satchel"),
    objective(86620, hl("Lost Gryphon Egg", 17.0, 51.2), "Ride east out of Aerie Peak. The large white eggs sit beside the trees south of the road.", "6 Lost Gryphon Egg"),
    finish(1452, rhapsody, "Rhapsody waits at the small camp east of Aerie Peak with his kocktail."),
    accept(1469, rhapsody, "Rhapsody's tale goes to Brohann Caskbelly in Stormwind."),
    along(B.objectivePart(2988, 1, hl(nil, 23.1, 58.8), "Open the Witherbark cages at the troll camp south of the road.",
      "First Witherbark Cage"), 2880, 3661),
    along(B.objectivePart(2988, 2, hl(nil, 23.4, 58.4), "The second cage is in the same camp.", "Second Witherbark Cage"), 2880, 3661),
    along(objective(3661, hl(nil, 28.1, 58.1), "Kill wildkin on the hills east of the camp for feathers.", "15 Wildkin Feather"), 2880),
    along(B.objectivePart(2988, 3, hl(nil, 32.0, 57.3), "The third cage sits in the eastern troll camp.", "Third Witherbark Cage"), 2880),
    finish(2880, fraggar, "Back at Aerie Peak, hand Fraggar the necklaces."),
    accept(86616, maret, "For the Altar of Zul circuit, ask Maret for her totem order before riding east."),
    finish(86615, tove), finish(2988, talonaxe), finish(86620, talonaxe), accept(2989, talonaxe),
    withItem(8704, accept(485, nil, "If a troll dropped the OOX-09/HL beacon, use it.")),
    objective(2877, hl(nil, 57.7, 42.8), "Ride east to Skulk Rock and kill the oozes in and around it.", "10 Green Sludges", "10 Jade Oozes"),
    finish(485, hl("Homing Robot OOX-09/HL", 49.35, 37.66), "The robot waits north of the road near Skulk Rock."),
    note(accept(836, hl("Homing Robot OOX-09/HL", 49.35, 37.66), "Escort OOX-09/HL to the coast in the southeast. Expect ambushes on the way."),
      "Escort route needs an in-game check."),
    objective(836, hl(nil, 79.3, 61.3), "The robot walks southeast to the coast. Keep it alive until it reaches the shore.", "Escort OOX-09/HL"),
    objective(2944, hl("Gammerita", 75.9, 63.8), "Find the turtle Gammerita on the beach and take her photo with the camera.", "Snapshot of Gammerita"),
    objective(580, hl(nil, 77.9, 65.5), "Search the wreck at Pupellyverbos Port for Whiskey Slim's grog.", "Pupellyverbos Port"),
    note(finish(626, hl("Cortello's Treasure", 80.8, 46.82), "Follow the last riddle to Cortello's treasure north along the coast. Its guardian is level 50; bring help or use Next."),
      "Guard level from the classic data."),
    along(objective(2989, hl(nil, 48.8, 68.4), "Ride east again to the Altar of Zul and do as Talonaxe asked there.", "Altar of Zul"), 86616),
    objective(86616, hl("Vilebranch Totem", 50, 63), "Look for the Vilebranch Totems on the approach north of the altar. Check the surrounding camp for any you still need.",
      "12 Vilebranch Totems"),
    finish(2877, fraggar, "Ride west to Aerie Peak for the last turn-ins."), finish(2989, talonaxe),
    finish(86616, maret),
    dungeon("zul-farrak", accept(2990, talonaxe,
      "Talonaxe offers Thadius Grimshade's errand only now, right after the Altar of Zul. Take it if you plan Zul'Farrak: Thadius waits in Nethergarde Keep.")),
    withGuide("dungeon-sunken-temple", taxi("fly", B.at("Dungar Longdrink", 71, 72.5, 1453), "Stormwind, Elwynn",
      "Fly to Stormwind. Brohann starts the Sunken Temple chain after Rhapsody's tale: plan the run here if you want it.")),
    finish(1469, on.stormwind("Brohann Caskbelly", 69.45, 40.4), "Brohann Caskbelly runs the Dwarven District's ale shop."),
    taxi("fly", B.at("Gyll", 27.5, 77.8, 1434), "Booty Bay, Stranglethorn", "Fly to Booty Bay."),
    finish(580, on.stv("Whiskey Slim", 27.14, 77.45), "Bring Whiskey Slim his grog."),
    finish(2767, on.stv("Oglethorpe Obnoticus", 28.36, 76.35), "Oglethorpe Obnoticus, on the dock by the bank, built the OOX robots."),
    finish(836, on.stv("Oglethorpe Obnoticus", 28.36, 76.35)),
    action("hearth", fizzgrimble, "Hearth back to Gadgetzan.", gadgetzan),
  })
end

-- Tanaris at 49: the pirate coast, the southern ruins and Thistleshrub, then a first pass through Un'Goro.
do
  local tn, ug = on.tanaris, on.ungoro
  local bilgewhizzle = tn("Chief Engineer Bilgewhizzle", 52.46, 28.51)
  local andi = tn("Andi Lynn", 52.82, 27.4)
  local poster = tn("Wanted Poster", 51.83, 27.04)
  local fizzledowser = tn("Senior Surveyor Fizzledowser", 50.21, 27.48)
  local pestlezugg = tn("Alchemist Pestlezugg", 50.89, 26.96)
  local marin = tn("Marin Noggenfogger", 51.81, 28.66)
  local sprinkle = tn("Sprinkle", 51.06, 26.87)
  local tranrek = tn("Tran'rek", 51.57, 26.76)
  local marvon = tn("Marvon Rivetseeker", 52.71, 45.92)
  local modiste = tn("Haughty Modiste", 66.56, 22.27)
  local chief = tn("Security Chief Bilgewhizzle", 67.06, 23.89)
  local stoley = tn("Stoley", 67.11, 23.98)
  local yehkinya = tn("Yeh'kinya", 67.0, 22.4)
  local fizzgrimble = tn("Innkeeper Fizzgrimble", 52.5, 27.9)
  local torwa = ug("Torwa Pathfinder", 71.64, 75.96)
  local muigin = ug("Muigin", 42.94, 9.64)
  local linken = ug("Linken", 44.66, 8.1)
  local williden = ug("Williden Marshal", 43.95, 7.14)
  local pack = ug("A Small Pack", 63.11, 69.06)
  local gadgetzan = { bind = "Gadgetzan" }

  q(1691, "More Wastewander Justice", 44, 40, 1690)
  q(5863, "The Dunemaul Compound", 49, 44)
  q(97530, "Dunemaul Dues", 47, 40, nil, true)
  q(87494, "Microcrystal Contamination", 55, 45, nil, true)
  quest[87494].startItem = 280459
  q(2781, "WANTED: Caliph Scorpidsting", 46, 39)
  q(2875, "WANTED: Andre Firebeard", 45, 40)
  q(10, "The Scrimshank Redemption", 48, 39, 82)
  q(110, "Insect Part Analysis", 48, 39, 10)
  q(113, "Insect Part Analysis", 48, 39, 110)
  q(162, "Rise of the Silithid", 49, 39, 113)
  q(3161, "Gahz'ridian", 48, 43)
  q(2873, "Stoley's Shipment", 45, 40, 2872)
  q(2874, "Deliver to MacKinley", 45, 40, 2873)
  q(8365, "Pirate Hats Ahoy!", 45, 40)
  q(8366, "Southsea Shakedown", 45, 40)
  q(2876, "Ship Schedules", 45, 40)
  quest[2876].startItem = 9250
  q(351, "Find OOX-17/TN!", 48, 43)
  quest[351].startItem = 8623
  q(648, "Rescue OOX-17/TN!", 48, 43, 351)
  q(2605, "The Thirsty Goblin", 49, 44)
  q(2606, "In Good Taste", 49, 44, 2605)
  q(2641, "Sprinkle's Secret Ingredient", 49, 44, 2606)
  q(3362, "Thistleshrub Valley", 50, 45)
  q(4290, "The Fare of Lar'korwi", 53, 48)
  q(4291, "The Scent of Lar'korwi", 53, 48, 4290)
  q(4292, "The Bait for Lar'korwi", 56, 48, 4291)
  q(4289, "The Apes of Un'Goro", 55, 47)
  q(3844, "It's a Secret to Everybody", 52, 47)
  q(3845, "It's a Secret to Everybody", 52, 47, 3844)
  q(3908, "It's a Secret to Everybody", 52, 47, 3845)
  q(3884, "Williden's Journal", 50, 48)
  quest[3884].startItem = 11116
  q(4141, "Muigin and Larion", 52, 47)
  q(4142, "A Visit to Gregan", 52, 47, 4141)

  chapter("ungoro-49", "Tanaris and Un'Goro Crater", M.tanaris, 49, 50, {
    "https://bindonforever.com/zones/tanaris",
    "https://bindonforever.com/zones/un-goro-crater",
    "https://www.wowhead.com/forever/zone=490/ungoro-crater",
    qdb,
  }, { "stv-50", "azshara-alt", "searing-alt" }, {
    accept(1691, bilgewhizzle),
    accept(5863, andi, "Andi Lynn, by the bank, wants the Dunemaul ogres cleared. You pass their compound in the south."),
    accept(2781, poster, "Read the wanted poster on the wall by the inn."), accept(2875, poster),
    accept(10, fizzledowser),
    finish(3445, marvon, "Ride south to Marvon Rivetseeker's camp at the Broken Pillar."),
    accept(3161, marvon),
    along(objective(2781, tn("Caliph Scorpidsting", 60.9, 37.8), "Caliph Scorpidsting roams the dunes northeast of Marvon. Kill him for his head.",
      "Caliph Scorpidsting's Head"), 1691),
    along(objective(1691, tn(nil, 65.4, 36.6), "Clear Wastewander Rogues, Assassins and Shadow Mages around the camps north of the pirate coast. Caliph walks through these same camps: kill him when he comes by.",
      "10 Wastewander Rogues", "10 Wastewander Assassins", "10 Wastewander Shadow Mages"), 2781),
    accept(8365, modiste, "Steamwheedle Port is just north. Haughty Modiste wants pirate hats."),
    finish(3520, yehkinya, "Yeh'kinya stands beside Haughty Modiste: hand in the screecher spirits now."),
    accept(8366, chief), accept(97530, chief, "Security Chief Bilgewhizzle also wants a bangle back from the Dunemaul ogres."),
    finish(2872, stoley), accept(2873, stoley),
    along(objective(8366, tn(nil, 72.2, 46.8), "Go south to Lost Rigger Cove and work through the Southsea pirates.",
      "10 Southsea Pirates", "10 Southsea Freebooters", "10 Southsea Dock Workers", "10 Southsea Swashbucklers"), 8365, 2873, 2875),
    along(objective(8365, tn(nil, 72.2, 46.8), "Every pirate there can drop a hat.", "20 Southsea Pirate Hat"), 8366, 2873),
    along(objective(2873, tn(nil, 72.2, 46.8), "Stoley's shipment is in a crate inside the cove.", "Stoley's Shipment"), 8366, 8365),
    objective(2875, tn("Andre Firebeard", 73.4, 47.1), "Andre Firebeard holds the upper deck of the ship at the cove's mouth.", "Firebeard's Head"),
    withItem(9250, accept(2876, nil, "If a pirate dropped a ship schedule, read it.")),
    along(objective(5863, tn(nil, 42.6, 55.1), "Ride west across the desert to the Dunemaul Compound. Clear Brutes and Enforcers, then Gor'marok.",
      "10 Dunemaul Brutes", "10 Dunemaul Enforcers", "Gor'marok the Ravager"), 97530),
    along(objective(97530, tn(nil, 40.4, 54.8), "Any Dunemaul ogre can drop the polished bangle.", "Brilliantly Polished Bangle"), 5863),
    objective(3161, tn(nil, 47.8, 64.8), "Go south-east to the Gahz'ridian ruins and dig up ornaments with Marvon's detector.", "30 Gahz'ridian Ornament"),
    objective(10, tn(nil, 56.0, 71.2), "Find Scrimshank's surveying gear in the silithid tunnels to the southeast.", "Scrimshank's Surveying Gear"),
    withItem(8623, accept(351, tn("Homing Robot OOX-17/TN", 60.23, 64.72), "If a silithid dropped the OOX-17/TN beacon, use it and find the robot.")),
    finish(351, tn("Homing Robot OOX-17/TN", 60.23, 64.72)),
    note(accept(648, tn("Homing Robot OOX-17/TN", 60.23, 64.72), "Escort OOX-17/TN north to Steamwheedle Port."),
      "Escort route needs an in-game check."),
    objective(648, tn(nil, 67.0, 23.1), "Stay with the robot until it reaches the port.", "Escort OOX-17/TN"),
    finish(8366, chief), finish(2875, chief), finish(2876, chief), finish(97530, chief),
    finish(2873, stoley), accept(2874, stoley, "Stoley sends word back to MacKinley in Booty Bay. Keep it for 50."),
    finish(8365, modiste),
    action("hearth", fizzgrimble, "Hearth back to Gadgetzan.", gadgetzan),
    finish(1691, bilgewhizzle), finish(2781, bilgewhizzle),
    finish(10, fizzledowser), accept(110, fizzledowser), finish(110, pestlezugg), accept(113, pestlezugg),
    finish(113, fizzledowser), accept(162, fizzledowser, "Fizzledowser's report goes to Darnassus. Keep it for later."),
    finish(5863, andi),
    accept(2605, marin, "Find Marin Noggenfogger in southeast Gadgetzan. He wants a dew gland."),
    accept(3362, tranrek),
    finish(3161, marvon, "Ride back south to Marvon with the ornaments."),
    along(objective(3362, tn(nil, 30.5, 66.1), "Ride southwest past the Dunemaul Compound into Thistleshrub Valley and kill the Thistleshrubs.",
      "8 Gnarled Thistleshrubs", "8 Thistleshrub Rootshapers"), 2605),
    along(objective(2605, tn(nil, 30.5, 66.1), "Dew Collectors in the valley drop the dew gland.", "Laden Dew Gland"), 3362),
    action("goto", ug(nil, 70.0, 80.0), "Take the ramp west out of Tanaris down into Un'Goro Crater."),
    accept(4290, torwa, "Torwa Pathfinder waits just inside the crater's south-east entrance."),
    accept(3844, ug("A Wrecked Raft", 63.02, 68.6), "Search the wrecked raft on the lakeshore."),
    finish(3844, pack), accept(3845, pack),
    objective(3845, pack, "Gather the compass, map and key from the raft's pack.", "Large Compass", "Curled Map Parchment", "Lion-headed Key"),
    objective(4290, ug(nil, 68.7, 56.7), "Find the threshadon carcass on the east shore and take a piece.", "Piece of Threshadon Carcass"),
    finish(4290, torwa, "Ride back south to Torwa with the carcass."), accept(4291, torwa),
    B.with({ points = { { 67.6, 73.6 }, { 63.3, 76.9 }, { 65.7, 67.1 }, { 61.9, 65.0 }, { 66.4, 62.3 } } },
      objective(4291, ug(nil, 67.6, 73.6), "Kill the Lar'korwi mates west of Torwa for their pheromone glands. They are spread out between here and the raft.",
        "2 Ravasaur Pheromone Gland")),
    withItem(280459, accept(87494, nil, "If a ravasaur dropped a Crystal Infused Scale, use it.")),
    finish(4291, torwa), finish(87494, torwa),
    accept(4292, torwa, "Torwa's next task calls Lar'korwi himself, a level 56 beast. Keep the pouch: you summon him on your next Un'Goro visit."),
    accept(4289, torwa, "Torwa also wants gorilla pelts. The gorillas live in the north-east: you hunt them on your next visit too."),
    withItem(11116, accept(3884, nil, "If a crater beast dropped a mangled journal, read it.")),
    action("goto", linken, "Ride north along the east side of the crater to Marshal's Refuge."),
    finish(3845, linken, "Give Linken his things."), accept(3908, linken),
    finish(3884, williden), accept(4141, muigin),
    taxi("getfp", ug("Gryfe", 45.2, 5.8), "Marshal's Refuge, Un'Goro Crater", "Learn the Marshal's Refuge flight path."),
    objective(4141, ug(nil, 56.3, 16.5), "Ride east along the north wall to the Bloodpetal Flayers and pick bloodpetals from the plants you kill.", "15 Bloodpetal"),
    finish(4141, muigin), accept(4142, muigin, "Muigin's next errand is in Feralas. Keep it for later."),
    action("hearth", fizzgrimble, "Hearth back to Gadgetzan.", gadgetzan),
    finish(2605, marin), accept(2606, marin), finish(2606, sprinkle), accept(2641, sprinkle),
    finish(3362, tranrek),
    taxi("fly", B.at("Bragok", 63.1, 37.2, 1413), "Ratchet, The Barrens", "Fly to Ratchet for the boat to Booty Bay."),
    action("boat", at(nil, 63.7, 38.6, M.barrens), "Take the boat from Ratchet to Booty Bay. Check the guide for the deliveries when it docks.",
      { name = "Ratchet - Booty Bay", skipOn = M.stv }),
    finish(2874, on.stv("\"Sea Wolf\" MacKinley", 27.78, 77.07), "Give Stoley's message to MacKinley."),
    finish(648, on.stv("Oglethorpe Obnoticus", 28.36, 76.35), "Report the third robot to Oglethorpe on the dock by the bank."),
    action("note", nil, "Uldaman and Zul'Farrak are grey for you now. Abandon A Sign of Hope and Thadius Grimshade if you still carry them.",
      { name = "Quest log", drop = { 721, 2990 } }),
  })
end

-- Alternate, 40-46: Shen'dralas, Forever's hidden Highborne temple south of the Valley of Bones.
do
  local sh = on.shendralas
  local mordent = sh("Mordent Evenshade", 35.0, 46.4)
  local biraxas = sh("Historian Biraxas", 45.8, 78.2)
  local kirandis = sh("Magister Kirandis", 47.2, 75.8)
  local liranne = sh("Liranne", 47.2, 65.2)
  local kogthug = sh("Kog'thug the Brave", 72.6, 31.4)
  local pylon = sh("Shen'dralar Pylon", 43.6, 34.2)
  -- Unstable Mana Rifts (Zygor's Forever map markers): crystals for 96018, the heart for 99258.
  local rifts = { { 37.6, 45.8 }, { 38.0, 52.2 }, { 45.2, 38.0 }, { 48.6, 43.0 }, { 50.4, 36.4 }, { 53.4, 51.2 } }

  q(92914, "Strange Pylons", 43, 35, nil, true)
  q(96010, "Fragments of the Pylons", 41, 35, 92914, true)
  q(96018, "Powering the Pylons", 43, 35, 96010, true)
  q(93016, "A Brief History Lesson", 43, 35, 96018, true)
  q(93394, "Meeting the Magister", 43, 35, 93016, true)
  q(99257, "A Heart of Crystal", 43, 35, nil, true)
  q(99258, "Mana Mania", 43, 35, 99257, true)
  B.elite(99258, "the Nascent Pylon Protector")
  q(93568, "Partially Digested Collar", 45, 35, nil, true)
  quest[93568].startItem = 259461
  q(93574, "Corpsefeeder's Carapace", 45, 35, nil, true)
  quest[93574].startItem = 259893
  q(93644, "Tattered Journal", 45, 35, nil, true)
  quest[93644].startItem = 260347
  q(93450, "Phantasmal Problems", 42, 35, nil, true)
  q(93546, "Spectral Iron Ore", 42, 35, 93450, true)
  q(96060, "Tempered Expectations", 42, 35, 93546, true)
  q(93341, "Forlorn Gardens", 43, 35, nil, true)
  q(93362, "What They've Done to My Peonies", 43, 35, 93341, true)
  q(93594, "Word of the Woods", 43, 35, 93341, true)

  -- Vindael's blade and Mithera's gardens, both factions (QuestHordeRiverglades.lua calls this too).
  -- Spots: foreverdb.net player pins; the ore deposits from Zygor's Forever map markers.
  local ore = { { 48.0, 64.0 }, { 51.1, 67.0 }, { 52.8, 70.9 }, { 54.0, 73.3 }, { 54.9, 77.7 }, { 55.0, 77.8 },
    { 51.7, 82.3 }, { 60.5, 63.3 }, { 62.4, 67.4 }, { 65.4, 80.9 }, { 70.0, 77.4 }, { 72.3, 67.5 } }
  function B.shendralasTemple()
    local vindael = sh("Vindael", 42.1, 78.8)
    local mithera = sh("Mithera", 53.2, 76.0)
    local woodwyrd = sh("Woodwyrd", 69.5, 71.8)
    return {
      accept(93450, vindael, "Vindael works outside the temple, west of its doors."),
      action("collect", sh("Unfinished Masterwork Sword", 42.0, 78.9), "Pick up the unfinished sword beside Vindael.",
        { item = 258734, count = 1, quest = 93450 }),
      B.objectiveAt(93450, sh(nil, 46.85, 60.45),
        "The sword only crosses over with a ghost: take off your gear to save on repairs and let the creatures at the foot of the "
        .. "temple stairs kill you. As a ghost you hold the Phantasmal Blade; run back to your body and revive.", "Phantasmal Blade"),
      finish(93450, vindael), accept(93546, vindael),
      accept(93341, mithera, "Mithera is inside the building east of the temple, up the path."),
      B.with({ points = ore, nearest = true }, B.objectiveAt(93546, sh(nil, 54.0, 73.3),
        "Mine Spectral Iron Deposits around the gardens east of the temple as you pass them.", "10 Spectral Iron Ore")),
      B.objectiveAt(93341, sh("Pedestal", 70.5, 79.8), "Ride east to the Forlorn Gardens and examine the pedestal.", "Pedestal examined"),
      finish(93341, mithera), accept(93362, mithera), accept(93594, mithera),
      finish(93594, woodwyrd, "Woodwyrd stands among the trees of the Forlorn Gardens."),
      B.objectiveAt(93362, sh(nil, 67.0, 72.0), "Cull the plants of the Forlorn Gardens: roses and tulips by the paths, marigolds all over.",
        "4 Rowdy Rose", "4 Terrible Tulip", "20 Malevolent Marigold"),
      finish(93362, mithera),
      finish(93546, vindael), accept(96060, vindael),
      withItem(271992, B.objectiveAt(96060, sh(nil, 50.9, 58.4),
        "Finish off bears, prowlers and Blind Screechers in the valley north of the temple with the Phantasmal Blade.",
        "8 Shen'dralas wildlife slain with the blade")),
      finish(96060, vindael),
    }
  end

  local sources = {
    "https://www.wowhead.com/forever/zone=16651/shendralas",
    "https://www.wowhead.com/forever/quest=92914/strange-pylons",
    "https://www.wowhead.com/forever/quest=99257/a-heart-of-crystal",
    "https://warcraft.wiki.gg/wiki/Shen'dralas",
    "https://foreverdb.net/quest/93450",
  }
  local steps = {
    note(action("goto", pylon, "From Nijel's Point, ride south through Desolace past the Valley of Bones into Shen'dralas."),
      "Entrance path not published; check the way in from the Valley of Bones in game."),
    accept(92914, pylon, "Examine the strange pylon on the rise north of the temple."),
    B.objectivePart(92914, 1, pylon, "Look over the western pylon you just touched.", "Western pylon found"),
    B.with({ path = { { 46.9, 61.0 } } }, B.objectivePart(92914, 3, sh(nil, 47.4, 77.9),
      "Ride south to the temple, climb the stairs and find the pylon inside it.", "Temple pylon found")),
    accept(99257, biraxas, "Historian Biraxas works upstairs inside the temple. Ask him about the pylon protectors."),
    B.objectivePart(92914, 2, sh(nil, 73.0, 23.3), "Cross the valley to the eastern pylon on the north-east ridge.",
      "Eastern pylon found"),
    objective(99257, sh(nil, 73.5, 23.0), "Destroy Decrepit Pylon Protectors at the pylon until a depleted crystal heart drops. "
      .. "The western pylon has them too.", "Depleted Crystal Heart"),
    withItem(259893, accept(93574, nil, "If Corpsefeeder dropped its carapace, read it. The beetle prowls the north of the zone.")),
    finish(93574, kogthug, "Kog'thug the Brave camps on the eastern ridge and wants the carapace."),
    withItem(260347, accept(93644, nil, "If an Outcast Necromancer dropped a tattered journal, read it.")),
    finish(92914, mordent, "Mordent Evenshade studies the pylons from his camp up on the cliff north-west of the temple."),
    accept(96010, mordent),
    action("goto", on.desolace(nil, 58.6, 88.8), "Ride north out of Shen'dralas through the Valley of Bones into Desolace.", { skipOn = M.desolace }),
    B.objectivePart(96010, 1, on.desolace("Pylon Shard", 68.1, 78.9),
      "Ride north-east to the Magram village and take the Pylon Fragment from the shard there. The centaurs attack on sight.", "Pylon Fragment"),
    B.objectivePart(96010, 2, on.desolace("Pylon Shard", 36.3, 85.6),
      "Ride west to the Gelkis village and take the Pylon Shard from the shard there.", "Pylon Shard"),
    finish(96010, mordent), finish(93644, mordent), accept(96018, mordent),
    B.with({ path = { { 46.9, 61.0 } } }, B.objectivePart(96018, 1, sh("Mana Sieve", 46.2, 78.0),
      "Take the Mana Sieve upstairs inside the temple.", "Mana Sieve")),
    finish(99257, biraxas), accept(99258, biraxas),
    B.with({ points = rifts, nearest = true }, action("collect", sh(nil, 45.2, 54.7),
      "Unstable Mana Rifts in the valley north of the temple give off blue orbs. Walk into them until you hold 8 Coalesced Mana Crystals.",
      { item = 255667, count = 8, quest = 96018 })),
    B.with({ points = rifts, nearest = true }, objective(99258, sh(nil, 45.2, 54.7),
      "Throw the crystal heart into an Unstable Mana Rift and kill the Nascent Pylon Protector that forms.",
      "Nascent Pylon Protector slain")),
    withItem(271882, B.objectivePart(96018, 2, sh(nil, 44.1, 35.7), "Use the Pile of Pylon Parts on the western pylon.",
      "Western pylon repaired")),
    withItem(271882, B.objectivePart(96018, 3, sh(nil, 73.0, 23.0), "Repair the eastern pylon the same way.",
      "Eastern pylon repaired")),
    finish(96018, mordent), accept(93016, mordent),
    finish(93016, mordent, "Listen to Mordent's account of the crystals."),
    accept(93394, mordent),
    withItem(259461, accept(93568, nil, "If a Prowler coughed up a partially digested collar, read it.")),
    finish(93568, liranne, "Liranne waits in the gardens north of the temple, up the stairs."),
    finish(93394, kirandis, "Magister Kirandis waits deep inside the temple."),
    finish(99258, biraxas, "Historian Biraxas is upstairs in the temple."),
  }
  for _, step in ipairs(B.shendralasTemple()) do steps[#steps + 1] = step end
  alternate("shendralas", "Shen'dralas: The Pylons and the Temple", M.shendralas, 40, 46, sources, { "feralas-44", "searing-gorge" }, steps)
end

-- Alternate, 45-50: Thorium Point and the Cauldron in the Searing Gorge.
-- 2026-12-12 pass: one sweep west and south-west, then the Cauldron and the Slag Pit (What the Flux? with
-- Maltorius), then the dig site and the escort, then Thorium Point once (tools/audits/2026-12-12-searing-gorge.md).
do
  local sg = on.searing
  local poster = sg("Wanted/Missing/Lost & Found", 37.65, 26.47)
  local scrange = sg("Taskmaster Scrange", 38.97, 27.51)
  local hansel = sg("Hansel Heavyhands", 38.58, 27.81)
  local burninate = sg("Master Smith Burninate", 38.8, 28.51)
  local lolo = sg("Lookout Captain Lolo Longstriker", 37.74, 26.56)
  local windblade = sg("Velarok Windblade", 39.06, 38.99)
  local outhouse = sg("Wooden Outhouse", 65.59, 62.17)
  local dorius = sg("Dorius Stonetender", 63.92, 60.99)

  q(7728, "STOLEN: Smithing Tuyere and Lookout's Spyglass", 48, 45)
  q(7729, "JOB OPPORTUNITY: Culling the Competition", 48, 45)
  q(7723, "Curse These Fat Fingers", 49, 45)
  q(7724, "Fiery Menace!", 49, 45)
  q(7727, "Incendosaurs? Whateverosaur is More Like It", 49, 45)
  q(7701, "WANTED: Overseer Maltorius", 50, 45)
  elite(7701, "Overseer Maltorius")
  q(7722, "What the Flux?", 50, 45)
  elite(7722, "Overseer Maltorius")
  q(3441, "Divine Retribution", 48, 40)
  q(3442, "The Flawless Flame", 48, 40, 3441)
  q(4449, "Caught!", 45, 43)
  q(3367, "Suntara Stones", 48, 40)

  alternate("searing-gorge", "Searing Gorge: Thorium Point", M.searing, 45, 50, {
    "https://bindonforever.com/zones/searing-gorge",
    "https://www.wowhead.com/forever/zone=51/searing-gorge",
    "https://foreverdb.net/quest/7722-what-the-flux",
    qdb,
  }, { "ungoro-49", "blasted-lands-47" }, {
    action("collect", nil, "Bring 15 Silk Cloth: the prisoner in the Grimesilt outhouse wants it. If your bags are short, buy it at an Auction House before you fly out, or use Next.",
      { item = 4306, count = 15, name = "Silk Cloth", forQuest = 4449 }),
    taxi("fly", B.at("Lanie Reed", 37.9, 30.9, 1427), "Thorium Point, Searing Gorge",
      "Fly to Thorium Point. You learned it from the Badlands; if not, ride west from the Badlands through the gorge gate."),
    accept(7728, poster, "Read the board at Thorium Point."), accept(7729, poster), accept(7701, poster),
    accept(7722, burninate, "Master Smith Burninate wants his Fiery Flux plans back. They sit beside Overseer Maltorius, so this goes with his bounty."),
    accept(7723, hansel), accept(7724, hansel), accept(7727, hansel),
    accept(3441, windblade, "Velarok Windblade stands on the ledge south of Thorium Point."),
    objective(3441, windblade, "Talk to Velarok again, ask about his vengeance and go through every dialogue page.", "Divine Retribution"),
    finish(3441, windblade), accept(3442, windblade),
    along(objective(7723, sg(nil, 33.0, 44.5), "Work west and south from the ledge. Heavy War Golems patrol the Cauldron's west rim; they drop Golem Oil too.",
      "20 Heavy War Golems"), 3442, 7724),
    along(objective(7724, sg(nil, 28.2, 64.8), "Keep heading south-west over the plateaus: Greater Lava Spiders, and fire elementals for Hearts of Flame.",
      "20 Greater Lava Spiders"), 3442, 7723),
    along(objective(3442, sg(nil, 30.5, 74.0), "Finish the Hearts of Flame on the elementals of the south-west lava pools, and the Golem Oil on the golems.",
      "4 Heart of Flame", "4 Golem Oil"), 7724, 7723),
    along(B.objectivePart(7728, 1, sg(nil, 39.9, 50.1), "Ride north-east to the Cauldron's south side. Dark Iron Steamsmiths carry the Smithing Tuyere.",
      "Smithing Tuyere"), 7723),
    B.objectivePart(7728, 2, sg(nil, 52.1, 58.0), "Dark Iron Lookouts stand on the ramps and ledges around the Cauldron's south side. One of them has the spyglass.",
      "Lookout's Spyglass"),
    finish(3442, windblade, "Climb north to Velarok on his ledge and hand in the flame on your way to the Cauldron ramp."),
    along(objective(7729, sg(nil, 43.3, 33.4), "Go down the ramp into the Cauldron. Kill Dark Iron Taskmasters and Slavers around the slave pens and into the Slag Pit.",
      "15 Dark Iron Taskmasters", "15 Dark Iron Slavers"), 7728),
    along(B.with({ path = { { 49.3, 43.7 }, { 49.6, 45.5 } } }, objective(7727, sg(nil, 51.4, 36.0),
      "Drop onto the metal walkway and enter the Slag Pit by the cave on the Cauldron's east side. Incendosaurs fill its lava pools.",
      "20 Incendosaurs")), 7729),
    along(objective(7701, sg("Overseer Maltorius", 40.8, 35.9), "Follow the Slag Pit down to its lowest chamber and kill Overseer Maltorius, an elite, for his head. Clear his guards first.",
      "Head of Overseer Maltorius"), 7722, 7729),
    objective(7722, sg(nil, 40.5, 35.6), "With Maltorius dead, take the Secret Plans: Fiery Flux from the table beside him.",
      "Secret Plans: Fiery Flux"),
    action("goto", outhouse, "Leave the Slag Pit and ride south-east to the Grimesilt dig site."),
    accept(4449, outhouse, "Knock on the outhouse door."),
    objective(4449, sg(nil, 63.3, 60.6), "Kill Dark Iron Geologists at the dig site. You also need 15 Silk Cloth from your bags or the Auction House.",
      "8 Dark Iron Geologists", "15 Silk Cloth"),
    finish(4449, outhouse),
    note(accept(3367, dorius, "Dorius Stonetender is held at the dig site. Escort him out; it is a hard fight at the end."),
      "Escort difficulty needs an in-game check."),
    objective(3367, sg(nil, 74.45, 19.29), "Keep Dorius alive on the walk north.", "Escort Dorius"),
    finish(3367, sg("Singed Letter", 74.45, 19.29), "Pick up the singed letter Dorius leaves behind."),
    action("goto", lolo, "Ride west along the north of the gorge to Thorium Point."),
    finish(7701, lolo), finish(7729, scrange), finish(7728, scrange),
    finish(7722, burninate), finish(7723, hansel), finish(7724, hansel), finish(7727, hansel),
  })
end

-- Alternate, 47-50: the Bloodmages' collections in the Blasted Lands.
do
  local bl = on.blasted
  local drazial = bl("Bloodmage Drazial", 50.55, 14.2)
  local lynnore = bl("Bloodmage Lynnore", 50.64, 14.3)
  local thadius = bl("Thadius Grimshade", 66.9, 19.47)
  local bernie = bl("Bernie Heisten", 63.51, 17.01)

  q(2581, "Snickerfang Jowls", 50, 45)
  q(2583, "A Boar's Vitality", 50, 45)
  q(2585, "The Decisive Striker", 50, 45)
  q(2601, "The Basilisk's Bite", 50, 45)
  q(2603, "Vulture's Vigor", 50, 45)
  q(87295, "Deflective Surface", 52, 46, nil, true)

  alternate("blasted-lands-47", "Blasted Lands: The Bloodmages' Collections", M.blasted, 47, 50, {
    "https://bindonforever.com/zones/blasted-lands",
    "https://www.wowhead.com/forever/zone=4/blasted-lands",
    qdb,
  }, { "ungoro-49" }, {
    B.optional(action("collect", nil, "If you have gold to spare, buy the beast parts at an Auction House before you fly out: 5 Snickerfang Jowls, 6 Blasted Boar Lungs, "
      .. "6 Scorpok Pincers, 11 Basilisk Brains and 14 Vulture Gizzards cover all five Bloodmage quests. Use Next to skip; they also drop there.",
      { items = { { 8391, 5 }, { 8392, 6 }, { 8393, 6 }, { 8394, 11 }, { 8396, 14 } }, name = "Blasted Lands parts" })),
    taxi("fly", B.at("Alexandra Constantine", 65.5, 24.3, 1419), "Nethergarde Keep, Blasted Lands", "Fly to Nethergarde Keep."),
    B.optional(finish(2990, thadius,
      "If you carry Talonaxe's errand, Thadius Grimshade is in the keep's tower. His Zul'Farrak task comes next in the Zul'Farrak guide.")),
    accept(87295, bernie, "Bernie Heisten, the food and drink seller in the storeroom on the keep's north-west side, wants basilisk scales for a shield."),
    accept(2581, drazial, "The Bloodmages Drazial and Lynnore camp west of Nethergarde on the edge of the Dreadmaul hills."),
    accept(2583, drazial), accept(2585, drazial), accept(2601, lynnore), accept(2603, lynnore),
    along(B.objectivePart(2581, 1, bl(nil, 46.7, 20.6), "Starving Snickerfangs roam just south-west of the camp. Keep every beast part you loot on the way: the five quests share them.",
      "3 Snickerfang Jowl"), 2583, 2585, 2601, 2603),
    along(B.objectivePart(2585, 1, bl(nil, 49.6, 18.5), "Scorpok Stingers in the same hills give the pincers.", "3 Scorpok Pincer"), 2581, 2583),
    along(B.objectivePart(2583, 1, bl(nil, 60.3, 28.6), "Go east to the Ashmane Boars for lungs.", "3 Blasted Boar Lung"), 2601, 2603),
    along(B.objectivePart(2601, 1, bl(nil, 61.3, 28.1), "Redstone Basilisks share those hills. Collect their brains.", "10 Basilisk Brain"), 2603, 87295),
    along(objective(87295, bl(nil, 61.3, 28.1), "The same Redstone Basilisks drop the scales Bernie wants.", "10 Redstone Basilisk Scale"), 2601),
    along(B.objectivePart(2603, 1, bl(nil, 56.4, 37.0), "Black Slayer and Bonepicker vultures circle farther south. Take their gizzards.", "10 Vulture Gizzard"), 2601),
    B.with({ points = { { 56.8, 21.4 }, { 60.8, 28.4 }, { 56.4, 37.0 }, { 51.2, 37.5 } } }, action("collect", bl(nil, 56.4, 37.0),
      "Count your bags before you hand anything in: the quests share these parts, so the log can say done too early. All five take 5 jowls, 6 lungs, 6 pincers, 11 brains and 14 gizzards. "
      .. "Scorpoks, boars and basilisks are north of here, hyenas west.",
      { items = { { 8391, 5 }, { 8392, 6 }, { 8393, 6 }, { 8394, 11 }, { 8396, 14 } }, name = "Parts for all five quests" })),
    action("goto", drazial, "Ride back north to the Bloodmages' camp."),
    finish(2581, drazial), finish(2583, drazial), finish(2585, drazial), finish(2601, lynnore), finish(2603, lynnore),
    finish(87295, bernie, "Ride back east to Nethergarde: Bernie is in the north-west storeroom, and the flight master is up on the platform in the south."),
  })
end
