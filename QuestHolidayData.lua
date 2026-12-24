-- Holiday event guides for both factions: one special guide per holiday (Darkmoon Faire: one per
-- site, Lunar Festival: the festival and the elders of each continent). A section's `holiday` names
-- the event (JourneyHolidays.lua's keys); Quests > Guides > Holidays lists them as on or off by the
-- game's calendar (Q.holidayOn). Sources and choices: tools/audits/2026-12-05-holiday-guides.md.
-- Quest, NPC and spawn facts are from the quest database (Forever); the wording is our own.
local B = LevelingCodexQuests.build
local at, q, action, accept, finish = B.at, B.q, B.action, B.accept, B.finish
local objectiveAt, objectivePart, withItem, with = B.objectiveAt, B.objectivePart, B.withItem, B.with

-- uiMap IDs
local stormwind, orgrimmar, ironforge, thunderBluff, darnassus, undercity = 1453, 1454, 1455, 1456, 1457, 1458
local durotar, mulgore, barrens, alterac, blasted, tirisfal = 1411, 1412, 1413, 1416, 1419, 1420
local silverpine, wpl, epl, hillsbrad, hinterlands, dunMorogh = 1421, 1422, 1423, 1424, 1425, 1426
local searing, steppes, elwynn, lochModan, stv, westfall, wetlands = 1427, 1428, 1429, 1432, 1434, 1436, 1437
local teldrassil, darkshore, ashenvale, needles, stonetalon, feralas = 1438, 1439, 1440, 1441, 1442, 1444
local dustwallow, tanaris, azshara, felwood, ungoro, moonglade = 1445, 1446, 1447, 1448, 1449, 1450
local silithus, winterspring = 1451, 1452

local guides = {}
local function add(faction, build) guides[#guides + 1] = { faction = faction, build = build } end

-- Lunar Festival ------------------------------------------------------------------------------
q(8871, "The Lunar Festival", 1, 1)
q(8873, "The Lunar Festival", 1, 1)
B.breadcrumb(8871, 8867)
B.breadcrumb(8873, 8867)
q(8867, "Lunar Fireworks", 1, 1)
q(8883, "Valadar Starsong", 1, 1, 8867)

local function lunarMain(faction)
  local alliance = faction == "ALLIANCE"
  local herald = alliance and at("Lunar Festival Emissary", 37.12, 64.71, stormwind) or at("Lunar Festival Herald", 40.84, 31.74, orgrimmar)
  local harbinger = alliance and at("Lunar Festival Harbinger", 37.65, 65.63, stormwind) or at("Lunar Festival Harbinger", 41.66, 31.98, orgrimmar)
  local vendor = alliance and at("Lunar Festival Vendor", 37.3, 64.05, stormwind) or at("Lunar Festival Vendor", 41.27, 32.36, orgrimmar)
  local valadar = at("Valadar Starsong", 53.65, 35.26, moonglade)
  local first = alliance and 8871 or 8873
  local city = alliance and "the Park District of Stormwind" or "the Valley of Wisdom in Orgrimmar"
  return { id = "holiday-lunar", title = "Lunar Festival", zone = harbinger.map, levels = { 1, 60 }, holiday = "lunar",
    reward = "A trip to Moonglade and the festival's fireworks",
    sources = { "https://www.wowhead.com/classic/guide/lunar-festival" },
    steps = {
      accept(first, herald, "The festival's messenger in " .. city .. " invites you to the celebration."),
      finish(first, harbinger, "The Lunar Festival Harbinger stands a few steps away, under the beam of moonlight."),
      accept(8867, harbinger, "The Harbinger wants to see some fireworks first."),
      action("buy", vendor, "Buy 8 small rockets and 2 rocket clusters (any colour) from the Lunar Festival Vendor.",
        { items = { { alliance and 21558 or 21557, 8 }, { alliance and 21571 or 21576, 2 } }, quest = 8867 }),
      objectiveAt(8867, harbinger, "Fire the rockets and clusters from your bags anywhere around the Harbinger.",
        "Lunar Fireworks Fired", "Lunar Fireworks Cluster Fired"),
      finish(8867, harbinger),
      accept(8883, harbinger, "The Harbinger gives you a Lunar Festival Invitation."),
      withItem(21711, finish(8883, valadar, "Step into the beam of moonlight beside the Harbinger and use the Lunar Festival Invitation: it takes you to Moonglade. Valadar Starsong waits in Nighthaven.")),
      action("note", valadar, "Valadar trades Coins of Ancestry for festive clothes, dumplings and Elune's Candle. Each elder you honour gives one coin: the elder guides lead you to them. The invitation brings you back to the city you came from.", { quest = 8883 }),
    },
  }
end
add("ALLIANCE", lunarMain)
add("HORDE", lunarMain)

-- Every elder outside a dungeon: { quest, name, x, y, map }. Talking to one gives the quest, done at once.
local ELDERS = {
  hammershout = { 8646, "Elder Hammershout", 36.27, 66.14, stormwind },
  stormbrow = { 8649, "Elder Stormbrow", 40.13, 62.73, elwynn },
  skychaser = { 8675, "Elder Skychaser", 56.65, 47.11, westfall },
  starglade = { 8716, "Elder Starglade", 53.08, 18.45, stv },
  winterhoof = { 8674, "Elder Winterhoof", 26.47, 76.53, stv },
  bellowrage = { 8647, "Elder Bellowrage", 57.92, 54.93, blasted },
  dawnstrider = { 8683, "Elder Dawnstrider", 64.46, 23.95, steppes },
  rumblerock = { 8636, "Elder Rumblerock", 83.13, 47.37, steppes },
  ironband = { 8651, "Elder Ironband", 21.46, 78.97, searing },
  goldwell = { 8653, "Elder Goldwell", 46.7, 51.58, dunMorogh },
  bronzebeard = { 8866, "Elder Bronzebeard", 29.2, 17.05, ironforge },
  silvervein = { 8642, "Elder Silvervein", 32.87, 46.33, lochModan },
  highpeak = { 8643, "Elder Highpeak", 50.0, 48.05, hinterlands },
  meadowrun = { 8722, "Elder Meadowrun", 65.97, 47.82, wpl },
  moonstrike = { 8714, "Elder Moonstrike", 69.18, 73.45, wpl },
  windrun = { 8688, "Elder Windrun", 34.06, 64.1, epl },
  snowcrown = { 8650, "Elder Snowcrown", 71.69, 50.72, epl },
  graveborn = { 8652, "Elder Graveborn", 61.87, 53.84, tirisfal },
  darkcore = { 8648, "Elder Darkcore", 66.63, 38.22, undercity },
  obsidian = { 8645, "Elder Obsidian", 44.98, 41.14, silverpine },
  bladeleaf = { 8715, "Elder Bladeleaf", 57.3, 60.77, teldrassil },
  bladeswift = { 8718, "Elder Bladeswift", 33.49, 14.3, darnassus },
  starweave = { 8721, "Elder Starweave", 36.81, 46.77, darkshore },
  riversong = { 8725, "Elder Riversong", 34.65, 48.48, ashenvale },
  nightwind = { 8723, "Elder Nightwind", 37.64, 53.0, felwood },
  stonespire = { 8672, "Elder Stonespire", 61.45, 37.81, winterspring },
  brightspear = { 8726, "Elder Brightspear", 55.61, 43.65, winterspring },
  skygleam = { 8720, "Elder Skygleam", 72.55, 85.24, azshara },
  runetotem = { 8670, "Elder Runetotem", 53.2, 43.68, durotar },
  darkhorn = { 8677, "Elder Darkhorn", 41.13, 33.84, orgrimmar },
  windtotem = { 8680, "Elder Windtotem", 62.7, 36.73, barrens },
  moonwarden = { 8717, "Elder Moonwarden", 51.42, 30.71, barrens },
  highmountain = { 8686, "Elder High Mountain", 45.09, 57.92, barrens },
  bloodhoof = { 8673, "Elder Bloodhoof", 47.54, 57.81, mulgore },
  proudhorn = { 8678, "Elder Proudhorn", 72.98, 23.37, thunderBluff },
  skyseer = { 8682, "Elder Skyseer", 45.29, 50.0, needles },
  morningdew = { 8724, "Elder Morningdew", 79.74, 77.31, needles },
  grimtotem = { 8679, "Elder Grimtotem", 76.72, 37.9, feralas },
  dreamseer = { 8684, "Elder Dreamseer", 51.61, 26.99, tanaris },
  ragetotem = { 8671, "Elder Ragetotem", 35.96, 80.12, tanaris },
  thunderhorn = { 8681, "Elder Thunderhorn", 50.35, 76.07, ungoro },
  primestone = { 8654, "Elder Primestone", 21.14, 10.51, silithus },
  bladesing = { 8719, "Elder Bladesing", 48.96, 37.66, silithus },
}
for _, e in pairs(ELDERS) do q(e[1], (e[2]:gsub("^Elder (.*)$", "%1 the Elder")), 1, 1) end

-- A hint for an elder whose spot is easy to miss.
local ELDER_HINT = {
  starglade = "on the hill above the Nesingwary camp",
  winterhoof = "on the cliff above Booty Bay",
  bellowrage = "beside the path down to the Dark Portal",
  rumblerock = "at Morgan's Vigil",
  ironband = "on the hill above Thorium Point's road south",
  meadowrun = "on the road east of Sorrow Hill",
  windrun = "in the Crown Guard Tower ruins",
  snowcrown = "near Light's Hope Chapel",
  graveborn = "in the Brill graveyard",
  darkcore = "beside the bank, near the Harbinger",
  bladeswift = "by the Cenarion Enclave",
  stonespire = "just north of Everlook",
  brightspear = "on the snowy rise south of Everlook",
  skygleam = "on the cliff above the coast in the far south-east",
  windtotem = "near the Crossroads' northern road",
  highmountain = "beside the road south of Camp Taurajo",
  skyseer = "on the Freewind Post mesa",
  morningdew = "at the Mirage Raceway",
  primestone = "beside the Twilight's Hammer gate in the far north-west",
  bladesing = "in Cenarion Hold",
}

local function elderSteps(order)
  local steps = {}
  for _, key in ipairs(order) do
    local e = ELDERS[key]
    local place = at(e[2], e[3], e[4], e[5])
    local hint = ELDER_HINT[key]
    steps[#steps + 1] = accept(e[1], place, "Pay your respects to " .. e[2] .. (hint and (", " .. hint) or "") .. ".")
    steps[#steps + 1] = finish(e[1], place, "Accept the blessing at once: it gives you a Coin of Ancestry.")
  end
  return steps
end

local function eldersNote(text)
  return action("note", nil, text)
end

add("ALLIANCE", function()
  local steps = elderSteps({ "hammershout", "stormbrow", "skychaser", "starglade", "winterhoof", "bellowrage", "dawnstrider",
    "rumblerock", "ironband", "goldwell", "bronzebeard", "silvervein", "highpeak", "meadowrun", "moonstrike", "windrun",
    "snowcrown", "graveborn", "obsidian" })
  steps[#steps + 1] = eldersNote("Four more elders sit inside Blackrock Depths, Lower Blackrock Spire, Stratholme and Zul'Farrak's neighbour dungeons; one stands in the Undercity, which this guide leaves out.")
  return { id = "holiday-lunar-elders-ek", title = "Lunar Festival: elders of the Eastern Kingdoms", zone = stormwind,
    levels = { 1, 60 }, holiday = "lunar", reward = "Coins of Ancestry for Valadar Starsong",
    sources = { "https://www.wowhead.com/classic/guide/lunar-festival" }, steps = steps }
end)
add("HORDE", function()
  local steps = elderSteps({ "darkcore", "graveborn", "obsidian", "moonstrike", "meadowrun", "windrun", "snowcrown",
    "highpeak", "silvervein", "goldwell", "ironband", "dawnstrider", "rumblerock", "bellowrage", "stormbrow", "skychaser",
    "starglade", "winterhoof" })
  steps[#steps + 1] = eldersNote("Four more elders sit inside Blackrock Depths, Lower Blackrock Spire and Stratholme; two stand in Stormwind and Ironforge, which this guide leaves out. Goldwell, Silvervein, Stormbrow and Skychaser are in Alliance towns: mind the guards.")
  return { id = "holiday-lunar-elders-ek", title = "Lunar Festival: elders of the Eastern Kingdoms", zone = undercity,
    levels = { 1, 60 }, holiday = "lunar", reward = "Coins of Ancestry for Valadar Starsong",
    sources = { "https://www.wowhead.com/classic/guide/lunar-festival" }, steps = steps }
end)
add("ALLIANCE", function()
  local steps = elderSteps({ "bladeswift", "bladeleaf", "starweave", "riversong", "nightwind", "stonespire", "brightspear",
    "skygleam", "runetotem", "windtotem", "moonwarden", "highmountain", "bloodhoof", "skyseer", "morningdew", "grimtotem",
    "dreamseer", "ragetotem", "thunderhorn", "primestone", "bladesing" })
  steps[#steps + 1] = eldersNote("Elders also wait in Maraudon, Dire Maul, Zul'Farrak and the Sunken Temple, and in Orgrimmar and Thunder Bluff, which this guide leaves out. Runetotem, Bloodhoof and the Barrens elders stand in Horde lands: mind the guards.")
  return { id = "holiday-lunar-elders-kalimdor", title = "Lunar Festival: elders of Kalimdor", zone = darnassus,
    levels = { 1, 60 }, holiday = "lunar", reward = "Coins of Ancestry for Valadar Starsong",
    sources = { "https://www.wowhead.com/classic/guide/lunar-festival" }, steps = steps }
end)
add("HORDE", function()
  local steps = elderSteps({ "darkhorn", "runetotem", "windtotem", "moonwarden", "highmountain", "bloodhoof", "proudhorn",
    "skyseer", "morningdew", "grimtotem", "dreamseer", "ragetotem", "thunderhorn", "primestone", "bladesing", "riversong",
    "starweave", "nightwind", "stonespire", "brightspear", "skygleam" })
  steps[#steps + 1] = eldersNote("Elders also wait in Maraudon, Dire Maul, Zul'Farrak and the Sunken Temple, and in Darnassus and Teldrassil, which this guide leaves out. Starweave stands in Auberdine: mind the guards.")
  return { id = "holiday-lunar-elders-kalimdor", title = "Lunar Festival: elders of Kalimdor", zone = orgrimmar,
    levels = { 1, 60 }, holiday = "lunar", reward = "Coins of Ancestry for Valadar Starsong",
    sources = { "https://www.wowhead.com/classic/guide/lunar-festival" }, steps = steps }
end)

-- Love is in the Air --------------------------------------------------------------------------
q(8897, "Dearest Colara,", 1, 1)
q(8903, "Dangerous Love", 1, 1, 8897)
q(9024, "Aristan's Hunch", 1, 1, 8903)
q(9025, "Morgan's Discovery", 1, 1, 9024)
q(9026, "Tracing the Source", 1, 1, 9025)
q(9027, "Tracing the Source", 1, 1, 9026)
q(9028, "The Source Revealed", 1, 1, 9027)
q(8900, "Dearest Elenia,", 1, 1)
q(8904, "Dangerous Love", 1, 1, 8900)
q(8979, "Fenstad's Hunch", 1, 1, 8904)
q(8980, "Zinge's Assessment", 1, 1, 8979)
q(8982, "Tracing the Source", 1, 1, 8980)
q(8983, "Tracing the Source", 1, 1, 8982)
q(8984, "The Source Revealed", 1, 1, 8983)
q(9029, "A Bubbling Cauldron", 1, 1)

local staffron = at("Apothecary Staffron Lerent", 89.53, 75.52, alterac)
local cauldron = at("Fragrant Cauldron", 89.58, 75.66, alterac)
local toStaffron = { { 75.5, 24.0, hillsbrad }, { 77.7, 19.4, hillsbrad }, { 84.3, 84.3, alterac } }

add("ALLIANCE", function()
  local heldric = at("Lieutenant Jocryn Heldric", 63.83, 70.55, stormwind)
  local colara = at("Colara Dean", 61.71, 75.48, stormwind)
  local aristan = at("Aristan Mottar", 61.92, 74.96, stormwind)
  local allison = at("Innkeeper Allison", 60.39, 75.27, stormwind)
  local morgan = at("Morgan Pestle", 63.16, 74.41, stormwind)
  local evert = at("Evert Sorisam", 50.78, 60.09, stormwind)
  return { id = "holiday-love", title = "Love is in the Air", zone = stormwind, levels = { 1, 60 }, holiday = "love",
    reward = "The festival's cauldron and its rewards",
    sources = { "https://www.wowhead.com/classic/guide/love-is-in-the-air" },
    steps = {
      accept(8897, heldric, "A lovesick lieutenant by the canal asks you to carry a note."),
      finish(8897, colara, "Colara Dean waits outside the Stormwind bank."),
      accept(8903, aristan, "Aristan Mottar, beside her, suspects something odd about all this romance."),
      action("buy", allison, "Buy a Love Token, a Cologne Bottle and a Perfume Bottle from Innkeeper Allison in the Gilded Rose. You need the bottles again later, so buy one more of each.",
        { items = { { 21815, 1 }, { 21833, 2 }, { 21829, 2 } }, quest = 8903 }),
      objectiveAt(8903, aristan, "Wear the cologne or perfume, give the Love Token to anyone with a heart over their head, then open the pledge you get back until a Stormwind Guard's Card turns up.",
        "Stormwind Guard's Card"),
      finish(8903, aristan),
      accept(9024, aristan, "Aristan wants the scents looked at."),
      finish(9024, morgan, "Morgan Pestle's shop is just east of the bank."),
      accept(9025, morgan),
      finish(9025, aristan),
      accept(9026, aristan),
      finish(9026, allison, "Ask Innkeeper Allison where the scents come from."),
      accept(9027, allison),
      finish(9027, evert, "Evert Sorisam runs The Finest Thread on the canals."),
      accept(9028, evert, "Evert points you at an apothecary hiding in the hills."),
      with({ path = toStaffron }, finish(9028, staffron, "Take the path up behind Ravenholdt Manor in the far east of Alterac: Apothecary Staffron Lerent works by a bubbling cauldron.")),
      accept(9029, cauldron, "Look at the Fragrant Cauldron beside him."),
      finish(9029, cauldron),
    },
  }
end)
add("HORDE", function()
  local orok = at("Orok Deathbane", 51.29, 70.19, orgrimmar)
  local elenia = at("Elenia Haydon", 66.93, 45.24, undercity)
  local fenstad = at("Fenstad Argyle", 66.67, 44.72, undercity)
  local norman = at("Innkeeper Norman", 67.74, 37.89, undercity)
  local zinge = at("Apothecary Zinge", 50.14, 67.97, undercity)
  local mara = at("Mara Rennick", 71.26, 28.31, undercity)
  return { id = "holiday-love", title = "Love is in the Air", zone = undercity, levels = { 1, 60 }, holiday = "love",
    reward = "The festival's cauldron and its rewards",
    sources = { "https://www.wowhead.com/classic/guide/love-is-in-the-air" },
    steps = {
      accept(8900, orok, "A lovesick grunt in the Valley of Strength asks you to carry a note to the Undercity."),
      finish(8900, elenia, "Elenia Haydon waits beside the Undercity bank."),
      accept(8904, fenstad, "Fenstad Argyle, next to her, suspects something odd about all this romance."),
      action("buy", norman, "Buy a Love Token, a Cologne Bottle and a Perfume Bottle from Innkeeper Norman. You need the bottles again later, so buy one more of each.",
        { items = { { 21815, 1 }, { 21833, 2 }, { 21829, 2 } }, quest = 8904 }),
      objectiveAt(8904, fenstad, "Wear the cologne or perfume, give the Love Token to anyone with a heart over their head, then open the pledge you get back until a Guardian's Moldy Card turns up.",
        "Guardian's Moldy Card"),
      finish(8904, fenstad),
      accept(8979, fenstad, "Fenstad wants the scents looked at."),
      finish(8979, zinge, "Apothecary Zinge works in the Apothecarium."),
      accept(8980, zinge),
      finish(8980, fenstad),
      accept(8982, fenstad),
      finish(8982, norman, "Ask Innkeeper Norman where the scents come from."),
      accept(8983, norman),
      finish(8983, mara, "Mara Rennick runs the tailor's shop in the Magic Quarter."),
      accept(8984, mara, "Mara points you at an apothecary hiding in the hills."),
      with({ path = toStaffron }, finish(8984, staffron, "Take the path up behind Ravenholdt Manor in the far east of Alterac: Apothecary Staffron Lerent works by a bubbling cauldron.")),
      accept(9029, cauldron, "Look at the Fragrant Cauldron beside him."),
      finish(9029, cauldron),
    },
  }
end)

-- Children's Week -----------------------------------------------------------------------------
q(1468, "Children's Week", 10, 10)
q(1479, "The Bough of the Eternals", 10, 10, 1468)
q(1558, "The Stonewrought Dam", 10, 10, 1468)
q(1687, "Spooky Lighthouse", 10, 10, 1468)
q(4822, "You Scream, I Scream...", 10, 10, 1468)
q(558, "Jaina's Autograph", 10, 10, 1468)
q(171, "A Warden of the Alliance", 10, 10, { 558, 4822 })
q(172, "Children's Week", 10, 10)
q(1800, "Lordaeron Throne Room", 10, 10, 172)
q(910, "Down at the Docks", 10, 10, 172)
q(911, "Gateway to the Frontier", 10, 10, 172)
q(915, "You Scream, I Scream...", 10, 10, 172)
q(925, "Cairne's Hoofprint", 10, 10, 172)
q(5502, "A Warden of the Horde", 10, 10, { 915, 925 })

add("ALLIANCE", function()
  local whistle = 18598
  local matron = at("Orphan Matron Nightingale", 56.31, 53.99, stormwind)
  local function orphan(x, y, map) return at("Human Orphan", x, y, map) end
  local home = orphan(56.31, 53.99, stormwind)
  local lighthouse = orphan(30.52, 85.82, westfall)
  local dam = orphan(48.26, 14.11, lochModan)
  local bank = orphan(41.04, 42.91, darnassus)
  local jaina = at("Lady Jaina Proudmoore", 66.27, 49.04, dustwallow)
  local tower = orphan(66.27, 49.04, dustwallow)
  local function call(step) return withItem(whistle, step) end
  return { id = "holiday-children", title = "Children's Week", zone = stormwind, levels = { 10, 60 }, holiday = "children",
    reward = "A pet of your choice from the orphan",
    sources = { "https://www.wowhead.com/classic/guide/childrens-week" },
    steps = {
      accept(1468, matron, "Orphan Matron Nightingale in the Cathedral District has a child who needs looking after."),
      action("buy", at("Emmithue Smails", 61.27, 74.99, stormwind), "The orphan will ask for ice cream: buy a Tigule and Foror's Strawberry Ice Cream from Emmithue Smails by the Trade District bank.",
        { item = 7228, count = 1, quest = 4822 }),
      call(finish(1468, home, "Blow the Human Orphan Whistle and talk to your orphan.")),
      call(accept(1479, home, "Your orphan wants to see the Darnassus bank.")),
      call(accept(1558, home, "The second trip is to the Stonewrought Dam in Loch Modan.")),
      call(accept(1687, home, "The third trip is to the lighthouse off Westfall's coast.")),
      objectiveAt(1687, lighthouse, "Walk out to the Westfall Lighthouse on the south-west coast with your orphan."),
      call(finish(1687, lighthouse, "Whistle for your orphan and talk to him.")),
      objectiveAt(1558, dam, "Stand in the middle of the Stonewrought Dam at the north end of Loch Modan."),
      call(finish(1558, dam, "Whistle for your orphan and talk to him.")),
      objectiveAt(1479, bank, "Take the boat from Auberdine to Rut'theran and go up to the Darnassus bank."),
      call(finish(1479, bank, "Whistle for your orphan and talk to him.")),
      call(accept(4822, bank, "Now the child wants ice cream.")),
      call(accept(558, bank, "The child also wants Lady Jaina Proudmoore's autograph.")),
      call(finish(4822, bank, "Give him the ice cream.")),
      objectiveAt(558, jaina, "Lady Jaina is at the top of the tower in Theramore Isle. Ask her for an autograph.", "Jaina's Autograph"),
      call(finish(558, tower, "Whistle for your orphan and give him the autograph.")),
      call(accept(171, tower, "Time to take him home.")),
      finish(171, matron, "Hand the whistle back to Orphan Matron Nightingale and pick your reward."),
    },
  }
end)
add("HORDE", function()
  local whistle = 18597
  local matron = at("Orphan Matron Battlewail", 70.72, 25.19, orgrimmar)
  local function orphan(x, y, map) return at("Orcish Orphan", x, y, map) end
  local home = orphan(70.72, 25.19, orgrimmar)
  local docks = orphan(63.6, 38.6, barrens)
  local rampart = orphan(48.0, 6.3, barrens)
  local throne = orphan(61.8, 72.0, tirisfal)
  local cairne = at("Cairne Bloodhoof", 60.3, 51.68, thunderBluff)
  local rise = orphan(60.3, 51.68, thunderBluff)
  local function call(step) return withItem(whistle, step) end
  return { id = "holiday-children", title = "Children's Week", zone = orgrimmar, levels = { 10, 60 }, holiday = "children",
    reward = "A pet of your choice from the orphan",
    sources = { "https://www.wowhead.com/classic/guide/childrens-week" },
    steps = {
      accept(172, matron, "Orphan Matron Battlewail in the Valley of Honor has a child who needs looking after."),
      action("buy", at("Alowicious Czervik", 50.65, 65.62, orgrimmar), "The orphan will ask for ice cream: buy a Tigule and Foror's Strawberry Ice Cream in the Valley of Strength.",
        { item = 7228, count = 1, quest = 915 }),
      call(finish(172, home, "Blow the Orcish Orphan Whistle and talk to your orphan.")),
      call(accept(910, home, "Your orphan wants to see the docks of Ratchet.")),
      call(accept(911, home, "The second trip is to the Mor'shan Rampart, on the Barrens' northern edge.")),
      call(accept(1800, home, "The third trip is to the old throne room of Lordaeron, above the Undercity.")),
      objectiveAt(910, docks, "Walk out onto the Ratchet docks with your orphan."),
      call(finish(910, docks, "Whistle for your orphan and talk to him.")),
      with({ uncertain = "Mor'shan spot from memory: check in game" }, objectiveAt(911, rampart, "Ride north to the Mor'shan Rampart, the gate to Ashenvale.")),
      call(finish(911, rampart, "Whistle for your orphan and talk to him.")),
      with({ uncertain = "throne room spot from memory: check in game" }, objectiveAt(1800, throne, "Take the zeppelin to Tirisfal and walk into the ruined throne room before the Undercity lifts.")),
      call(finish(1800, throne, "Whistle for your orphan and talk to him.")),
      call(accept(915, throne, "Now the child wants ice cream.")),
      call(accept(925, throne, "The child also wants one of Cairne Bloodhoof's hoofprints.")),
      call(finish(915, throne, "Give him the ice cream.")),
      objectiveAt(925, cairne, "Cairne Bloodhoof is on the High Rise of Thunder Bluff. Ask him for a hoofprint.", "Cairne's Hoofprint"),
      call(finish(925, rise, "Whistle for your orphan and give him the hoofprint.")),
      call(accept(5502, rise, "Time to take him home.")),
      finish(5502, matron, "Hand the whistle back to Orphan Matron Battlewail and pick your reward."),
    },
  }
end)

-- Midsummer Fire Festival ---------------------------------------------------------------------
q(9367, "The Festival of Fire", 1, 1)
q(9368, "The Festival of Fire", 1, 1)
q(9388, "Flickering Flames in Kalimdor", 25, 1)
q(9389, "Flickering Flames in the Eastern Kingdoms", 25, 1)
q(9322, "Wild Fires in Kalimdor", 50, 50)
q(9323, "Wild Fires in the Eastern Kingdoms", 50, 50)

local FLAMES = {
  stormwind = { 9367, 1, "Flame of Stormwind", 49.71, 72.29, stormwind },
  ironforge = { 9367, 2, "Flame of Ironforge", 64.6, 24.84, ironforge },
  darnassus = { 9367, 3, "Flame of Darnassus", 56.6, 92.12, teldrassil },
  orgrimmar = { 9368, 1, "Flame of Orgrimmar", 42.1, 34.3, orgrimmar },
  thunderBluff = { 9368, 2, "Flame of Thunder Bluff", 20.99, 26.77, thunderBluff },
  undercity = { 9368, 3, "Flame of the Undercity", 66.01, 36.85, undercity },
  ashenvale = { 9388, 1, "Flame of Ashenvale", 64.81, 71.62, ashenvale },
  barrens = { 9388, 2, "Flame of the Barrens", 59.77, 39.28, barrens },
  darkshore = { 9388, 3, "Flame of Darkshore", 41.52, 90.68, darkshore },
  stonetalon = { 9388, 4, "Flame of Stonetalon", 59.45, 72.36, stonetalon },
  hillsbrad = { 9389, 1, "Flame of Hillsbrad", 54.42, 34.01, hillsbrad },
  silverpine = { 9389, 2, "Flame of Silverpine", 54.26, 69.46, silverpine },
  westfall = { 9389, 3, "Flame of Westfall", 34.02, 80.4, westfall },
  wetlands = { 9389, 4, "Flame of the Wetlands", 51.23, 17.29, wetlands },
  azshara = { 9322, 1, "Flame of Azshara", 41.42, 43.25, azshara },
  silithus = { 9322, 2, "Flame of Silithus", 77.93, 18.83, silithus },
  ungoro = { 9322, 3, "Flame of Un'Goro", 70.31, 75.86, ungoro },
  winterspring = { 9322, 4, "Flame of Winterspring", 30.73, 43.12, winterspring },
  blasted = { 9323, 1, "Flame of the Blasted Lands", 54.1, 31.13, blasted },
  plaguelands = { 9323, 2, "Flame of the Plaguelands", 50.1, 61.42, epl },
  hinterlands = { 9323, 3, "Flame of the Hinterlands", 62.1, 53.33, hinterlands },
  searing = { 9323, 4, "Flame of Searing Gorge", 32.84, 73.04, searing },
}

local function flames(order)
  local steps = {}
  for _, key in ipairs(order) do
    local f = FLAMES[key]
    steps[#steps + 1] = objectivePart(f[1], f[2], at(f[3], f[4], f[5], f[6]), "Touch the " .. f[3] .. ".", f[3])
  end
  return steps
end
local function append(list, more) for _, s in ipairs(more) do list[#list + 1] = s end return list end

add("ALLIANCE", function()
  local lore = at("Festival Loremaster", 50.03, 71.95, stormwind)
  local keeper = at("Festival Flamekeeper", 49.39, 71.86, stormwind)
  local loreRut = at("Festival Loremaster", 56.47, 92.23, teldrassil)
  local keeperRut = at("Festival Flamekeeper", 56.56, 91.94, teldrassil)
  local steps = {
    accept(9367, lore, "The Festival Loremaster stands by the bonfire in the Mage Quarter's square."),
    accept(9389, lore),
    accept(9388, lore),
    accept(9323, keeper, "The Festival Flamekeeper, beside him, has the level 50 flames."),
    accept(9322, keeper),
  }
  append(steps, flames({ "stormwind", "westfall", "ironforge", "wetlands", "hillsbrad", "silverpine", "hinterlands",
    "plaguelands", "searing", "blasted", "darkshore", "ashenvale", "stonetalon", "barrens", "ungoro", "silithus",
    "azshara", "winterspring", "darnassus" }))
  append(steps, {
    finish(9389, keeperRut, "Any Festival Flamekeeper takes the flames: there is one beside the bonfire in Rut'theran Village."),
    finish(9388, keeperRut),
    finish(9323, keeperRut),
    finish(9322, keeperRut),
    finish(9367, loreRut, "The Loremaster beside him takes the city flames."),
    action("note", keeperRut, "Level 50 and over: the Flamekeeper also asks for the flames inside Blackrock Spire, Dire Maul, Scholomance and Stratholme, and the Loremaster rewards a raid on the Horde capitals' bonfires. Both are left to you.", { quest = 9367 }),
  })
  return { id = "holiday-midsummer", title = "Midsummer Fire Festival", zone = stormwind, levels = { 1, 60 }, holiday = "midsummer",
    reward = "Festival experience and a capital's blessing",
    sources = { "https://www.wowhead.com/classic/guide/midsummer-fire-festival" }, steps = steps }
end)
add("HORDE", function()
  local tale = at("Festival Talespinner", 42.77, 34.95, orgrimmar)
  local keeper = at("Festival Flamekeeper", 42.61, 34.21, orgrimmar)
  local steps = {
    accept(9368, tale, "The Festival Talespinner stands by the bonfire in the Valley of Wisdom."),
    accept(9389, tale),
    accept(9388, tale),
    accept(9323, keeper, "The Festival Flamekeeper, beside him, has the level 50 flames."),
    accept(9322, keeper),
  }
  append(steps, flames({ "orgrimmar", "barrens", "stonetalon", "ashenvale", "darkshore", "azshara", "winterspring",
    "ungoro", "silithus", "thunderBluff", "undercity", "silverpine", "hillsbrad", "wetlands", "hinterlands", "plaguelands",
    "searing", "blasted", "westfall" }))
  append(steps, {
    finish(9389, keeper, "Back in Orgrimmar, any Festival Flamekeeper takes the flames."),
    finish(9388, keeper),
    finish(9323, keeper),
    finish(9322, keeper),
    finish(9368, tale, "The Talespinner beside him takes the city flames."),
    action("note", keeper, "Level 50 and over: the Flamekeeper also asks for the flames inside Blackrock Spire, Dire Maul, Scholomance and Stratholme, and the Talespinner rewards a raid on the Alliance capitals' bonfires. Both are left to you.", { quest = 9368 }),
  })
  return { id = "holiday-midsummer", title = "Midsummer Fire Festival", zone = orgrimmar, levels = { 1, 60 }, holiday = "midsummer",
    reward = "Festival experience and a capital's blessing",
    sources = { "https://www.wowhead.com/classic/guide/midsummer-fire-festival" }, steps = steps }
end)

-- Harvest Festival ----------------------------------------------------------------------------
q(8149, "Honoring a Hero", 30, 30)
q(8150, "Honoring a Hero", 30, 30)
add("ALLIANCE", function()
  local wagner = at("Wagner Hammerstrike", 52.6, 36.03, dunMorogh)
  local tomb = at("Uther's Tomb", 52.14, 83.57, wpl)
  return { id = "holiday-harvest", title = "Harvest Festival", zone = dunMorogh, levels = { 30, 60 }, holiday = "harvest",
    reward = "A seat at the festival's feast",
    sources = { "https://www.wowhead.com/classic/guide/harvest-festival" },
    steps = {
      accept(8149, wagner, "Wagner Hammerstrike stands at the festival table outside the gates of Ironforge."),
      with({ path = { { 46.6, 81.3, wpl }, { 51.6, 79.9, wpl } } }, withItem(19850, objectiveAt(8149, tomb,
        "Uther's Tomb is in the hills of southern Western Plaguelands, among level 50 undead. Go inside and use Uther's Tribute at his statue."))),
      finish(8149, wagner, "Bring word back to Wagner before the festival ends."),
    },
  }
end)
add("HORDE", function()
  local javnir = at("Javnir Nashak", 46.1, 13.77, durotar)
  local monument = at("Grom's Monument", 83.0, 78.4, ashenvale)
  return { id = "holiday-harvest", title = "Harvest Festival", zone = durotar, levels = { 30, 60 }, holiday = "harvest",
    reward = "A seat at the festival's feast",
    sources = { "https://www.wowhead.com/classic/guide/harvest-festival" },
    steps = {
      accept(8150, javnir, "Javnir Nashak stands at the festival table outside the gates of Orgrimmar."),
      with({ uncertain = "monument spot from memory: check in game" }, withItem(19851, objectiveAt(8150, monument,
        "Grom's Monument stands in Demon Fall Canyon in eastern Ashenvale, among demons near level 50. Use Grom's Tribute at its base."))),
      finish(8150, javnir, "Bring word back to Javnir before the festival ends."),
    },
  }
end)

-- Hallow's End --------------------------------------------------------------------------------
q(8311, "Hallow's End Treats for Jesper!", 10, 10)
q(8373, "The Power of Pine", 25, 25)
q(8312, "Hallow's End Treats for Spoops!", 10, 10)
q(1657, "Stinking Up Southshore", 25, 25)
q(8322, "Rotten Eggs", 30, 30)
q(8409, "Ruined Kegs", 25, 25, 8322)

-- A trick for a treat: the innkeeper's little quest leaves no trace in the game's quest history,
-- so the step is the treat itself, until the treat quest is handed in.
local function trick(npc, emote, treat, item, bag, text)
  return { with({ unlessDone = bag }, action("collect", npc, text .. " Target " .. npc.name .. ", type " .. emote
    .. " in chat, then take and hand in the quest " .. npc.name .. " offers for the " .. treat .. ".", { item = item, count = 1, quest = bag })) }
end

add("ALLIANCE", function()
  local jesper = at("Jesper", 56.53, 51.76, stormwind)
  local hartman = at("Sergeant Hartman", 49.98, 57.48, hillsbrad)
  local steps = { accept(8311, jesper, "Jesper, at the orphanage in the Cathedral District, wants festival treats from around the Alliance capitals.") }
  append(steps, trick(at("Innkeeper Allison", 60.39, 75.27, stormwind), "/flex", "Stormwind Nougat", 20492, 8311, "Innkeeper Allison in the Gilded Rose has a treat for a trick."))
  append(steps, trick(at("Innkeeper Firebrew", 18.15, 51.45, ironforge), "/chicken", "Ironforge Mint", 20490, 8311, "Take the tram to Ironforge: Innkeeper Firebrew in the Commons has the next one."))
  append(steps, trick(at("Talvash del Kissel", 36.38, 3.61, ironforge), "/train", "Gnomeregan Gumdrop", 20494, 8311, "Talvash del Kissel's shop is in the Mystic Ward."))
  append(steps, trick(at("Innkeeper Saelienne", 67.42, 15.65, darnassus), "/dance", "Darnassus Marzipan", 20496, 8311, "Innkeeper Saelienne in Darnassus has the last treat."))
  append(steps, {
    finish(8311, jesper, "Bring all four treats back to Jesper."),
    accept(8373, hartman, "From level 25: Sergeant Hartman in Southshore needs help with Forsaken pranksters."),
    withItem(20604, objectiveAt(8373, at(nil, 48.6, 57.8, hillsbrad), "Walk around Southshore and use the Stink Bomb Cleaner on a stink bomb the Horde has left (a small device in orange smoke).")),
    finish(8373, hartman),
  })
  return { id = "holiday-hallow", title = "Hallow's End", zone = stormwind, levels = { 10, 60 }, holiday = "hallow",
    reward = "Treat bags and a Hallow's End costume wand",
    sources = { "https://www.wowhead.com/classic/guide/hallows-end" }, steps = steps }
end)
add("HORDE", function()
  local spoops = at("Spoops", 71.44, 22.81, orgrimmar)
  local yanka = at("Darkcaller Yanka", 55.58, 69.9, tirisfal)
  local southshore = at(nil, 50.5, 57.5, hillsbrad)
  local steps = { accept(8312, spoops, "Spoops, at the orphanage in the Valley of Honor, wants festival treats from around the Horde capitals.") }
  append(steps, trick(at("Innkeeper Gryshka", 54.1, 68.41, orgrimmar), "/flex", "Orgrimmar Nougat", 20493, 8312, "Innkeeper Gryshka in the Valley of Strength has a treat for a trick."))
  append(steps, trick(at("Kali Remik", 56.13, 74.24, durotar), "/train", "Darkspear Gumdrop", 20495, 8312, "Kali Remik is in Sen'jin Village, south of Razor Hill."))
  append(steps, trick(at("Innkeeper Pala", 45.81, 64.71, thunderBluff), "/dance", "Thunder Bluff Marzipan", 20497, 8312, "Innkeeper Pala in Thunder Bluff has the next one."))
  append(steps, trick(at("Innkeeper Norman", 67.74, 37.89, undercity), "/chicken", "Undercity Mint", 20491, 8312, "Innkeeper Norman in the Undercity has the last treat."))
  append(steps, {
    accept(1657, yanka, "From level 25: Darkcaller Yanka runs the Wickerman Festival south of the Undercity and wants Southshore made to smell."),
    accept(8322, yanka, "From level 30 she also has a crate of rotten eggs for the Southshore inn."),
    withItem(20387, objectiveAt(1657, southshore, "Ride to Southshore and throw the Forsaken Stink Bombs into the middle of the town.", "Toss Stink Bomb into Southshore")),
    objectiveAt(8322, at("Keg", 51.37, 58.98, hillsbrad), "Slip into the Southshore inn and drop the eggs into the main brew keg."),
    finish(8322, at("Keg", 51.37, 58.98, hillsbrad), "The keg is now ruined."),
    accept(8409, at("Keg", 51.37, 58.98, hillsbrad)),
    finish(1657, yanka, "Get back to Darkcaller Yanka in Tirisfal."),
    finish(8409, yanka),
    finish(8312, spoops, "Bring all four treats back to Spoops in Orgrimmar."),
  })
  return { id = "holiday-hallow", title = "Hallow's End", zone = orgrimmar, levels = { 10, 60 }, holiday = "hallow",
    reward = "Treat bags and a Hallow's End costume wand",
    sources = { "https://www.wowhead.com/classic/guide/hallows-end" }, steps = steps }
end)

-- Feast of Winter Veil ------------------------------------------------------------------------
q(7062, "The Reason for the Season", 10, 10)
q(7063, "The Feast of Winter Veil", 10, 10, 7062)
q(7022, "Greatfather Winter is Here!", 10, 10)
q(7025, "Treats for Greatfather Winter", 10, 10, 7022)
q(7042, "Stolen Winter Veil Treats", 30, 30)
q(7043, "You're a Mean One...", 35, 30, 7042)
q(7045, "A Smokywood Pastures Thank You!", 30, 30, 7043)
q(8762, "Metzen the Reindeer", 40, 40)
q(6964, "The Reason for the Season", 10, 10)
q(7061, "The Feast of Winter Veil", 10, 10, 6964)
q(6961, "Great-father Winter is Here!", 10, 10)
q(6962, "Treats for Great-father Winter", 10, 10, 6961)
q(6963, "Stolen Winter Veil Treats", 30, 30)
q(6983, "You're a Mean One...", 35, 30, 6963)
q(6984, "A Smokywood Pastures Thank You!", 30, 30, 6983)
q(8746, "Metzen the Reindeer", 40, 40)

local snowman = at("Strange Snowman", 35.44, 72.46, alterac)
local greench = at("The Abominable Greench", 37.26, 71.16, alterac)
local metzen = at("Metzen the Reindeer", 73.35, 48.07, tanaris)
local toMetzen = { { 68.6, 41.5, tanaris }, { 69.8, 42.5, tanaris }, { 73.2, 45.6, tanaris } }
local COOKIES = "Learn Cooking if you haven't, buy the Gingerbread Cookie recipe and 5 Holiday Spices from the Smokywood Pastures vendor, and bring 5 Small Eggs (birds drop them, or the auction house). Bake 5 cookies at any fire."

add("ALLIANCE", function()
  local goli = at("Goli Krumn", 30.26, 59.38, ironforge)
  local karnik = at("Historian Karnik", 77.54, 11.82, ironforge)
  local magni = at("King Magni Bronzebeard", 39.09, 56.2, ironforge)
  local wulmort = at("Wulmort Jinglepocket", 33.7, 67.23, ironforge)
  local winter = at("Greatfather Winter", 33.2, 65.41, ironforge)
  local gwenna = at("Gwenna Firebrew", 18.64, 51.76, ironforge)
  return { id = "holiday-winter", title = "Feast of Winter Veil", zone = ironforge, levels = { 10, 60 }, holiday = "winter",
    reward = "Gifts from Greatfather Winter",
    sources = { "https://www.wowhead.com/classic/guide/feast-of-winter-veil" },
    steps = {
      accept(7062, goli, "Goli Krumn in the Great Forge wonders what the feast is really about."),
      finish(7062, karnik, "Historian Karnik is in the Hall of Explorers."),
      accept(7063, karnik),
      finish(7063, magni, "King Magni Bronzebeard holds court in the High Seat."),
      accept(7022, wulmort, "Wulmort Jinglepocket runs the Smokywood Pastures stall by the Commons' tree."),
      finish(7022, winter, "Greatfather Winter sits beside the tree."),
      accept(7025, winter, "He has a sweet tooth: cookies and milk."),
      action("collect", wulmort, COOKIES, { item = 17197, count = 5, quest = 7025 }),
      action("buy", gwenna, "Buy an Ice Cold Milk from Gwenna Firebrew at the Stonefire Tavern.", { item = 1179, count = 1, quest = 7025 }),
      finish(7025, winter, "Hand the cookies and milk to Greatfather Winter. He takes them again for another gift."),
      accept(7042, wulmort, "From level 30: someone has run off with the Smokywood treats."),
      finish(7042, snowman, "A strange snowman stands in the snow of southern Alterac, west of the road from Hillsbrad."),
      accept(7043, snowman),
      objectiveAt(7043, greench, "Wait nearby for the Abominable Greench, a level 36 elite yeti who appears around Growless Cave with a shout, and take back the Stolen Treats. Bring friends.",
        "Stolen Treats"),
      finish(7043, wulmort, "Bring the treats back to Wulmort in Ironforge."),
      accept(7045, wulmort),
      finish(7045, winter),
      accept(8762, wulmort, "From level 40: Metzen the Reindeer has gone missing."),
      withItem(21315, with({ path = toMetzen }, objectiveAt(8762, metzen, "Open the Smokywood Satchel for the reindeer dust, then find Metzen chained up in the Wastewander camp in eastern Tanaris and sprinkle the dust on him.",
        "Metzen the Reindeer", "Pouch of Reindeer Dust"))),
      finish(8762, wulmort),
    },
  }
end)
add("HORDE", function()
  local furmund = at("Furmund", 50.85, 65.26, orgrimmar)
  local sagorne = at("Sagorne Creststrider", 38.66, 35.92, orgrimmar)
  local cairne = at("Cairne Bloodhoof", 60.3, 51.68, thunderBluff)
  local kaymard = at("Kaymard Copperpinch", 53.33, 66.49, orgrimmar)
  local winter = at("Great-father Winter", 52.49, 69.18, orgrimmar)
  local gryshka = at("Innkeeper Gryshka", 54.1, 68.41, orgrimmar)
  return { id = "holiday-winter", title = "Feast of Winter Veil", zone = orgrimmar, levels = { 10, 60 }, holiday = "winter",
    reward = "Gifts from Great-father Winter",
    sources = { "https://www.wowhead.com/classic/guide/feast-of-winter-veil" },
    steps = {
      accept(6961, kaymard, "Kaymard Copperpinch runs the Smokywood Pastures stall in the Valley of Strength."),
      finish(6961, winter, "Great-father Winter sits beside the tree."),
      accept(6962, winter, "He has a sweet tooth: cookies and milk."),
      action("collect", kaymard, COOKIES, { item = 17197, count = 5, quest = 6962 }),
      action("buy", gryshka, "Buy an Ice Cold Milk from Innkeeper Gryshka.", { item = 1179, count = 1, quest = 6962 }),
      finish(6962, winter, "Hand the cookies and milk to Great-father Winter. He takes them again for another gift."),
      accept(6964, furmund, "Furmund in the Valley of Strength wonders what the feast is really about."),
      finish(6964, sagorne, "Sagorne Creststrider is in the Valley of Wisdom."),
      accept(7061, sagorne),
      finish(7061, cairne, "Cairne Bloodhoof is on the High Rise of Thunder Bluff."),
      accept(6963, kaymard, "From level 30: someone has run off with the Smokywood treats."),
      finish(6963, snowman, "A strange snowman stands in the snow of southern Alterac, west of the road from Hillsbrad."),
      accept(6983, snowman),
      objectiveAt(6983, greench, "Wait nearby for the Abominable Greench, a level 36 elite yeti who appears around Growless Cave with a shout, and take back the Stolen Treats. Bring friends.",
        "Stolen Treats"),
      finish(6983, kaymard, "Bring the treats back to Kaymard in Orgrimmar."),
      accept(6984, kaymard),
      finish(6984, winter),
      accept(8746, kaymard, "From level 40: Metzen the Reindeer has gone missing."),
      withItem(21315, with({ path = toMetzen }, objectiveAt(8746, metzen, "Open the Smokywood Satchel for the reindeer dust, then find Metzen chained up in the Wastewander camp in eastern Tanaris and sprinkle the dust on him.",
        "Metzen the Reindeer", "Pouch of Reindeer Dust"))),
      finish(8746, kaymard),
    },
  }
end)

-- Darkmoon Faire ------------------------------------------------------------------------------
-- Turn-ins the faire takes again and again: each shows only while your bags hold the items.
-- { quest, name, min level, item, count, npc key }
local TURNINS = {
  { 7881, "Carnival Boots", 1, 2309, 3, "chronos" }, { 7882, "Carnival Jerkins", 10, 2314, 3, "chronos" },
  { 7883, "The World's Largest Gnome!", 20, 5739, 3, "chronos" }, { 7884, "Crocolisk Boy and the Bearded Murloc", 30, 8185, 1, "chronos" },
  { 7885, "Armor Kits", 40, 15564, 8, "chronos" }, { 7941, "More Armor Kits", 40, 15564, 8, "chronos" },
  { 7889, "Coarse Weightstone", 1, 3240, 10, "kerri" }, { 7890, "Heavy Grinding Stone", 10, 3486, 7, "kerri" },
  { 7891, "Green Iron Bracers", 20, 3835, 3, "kerri" }, { 7892, "Big Black Mace", 30, 7945, 1, "kerri" },
  { 7893, "Rituals of Strength", 40, 12644, 8, "kerri" }, { 7939, "More Dense Grinding Stones", 40, 12644, 8, "kerri" },
  { 7894, "Copper Modulator", 1, 4363, 5, "rinling" }, { 7895, "Whirring Bronze Gizmo", 10, 4375, 7, "rinling" },
  { 7896, "Green Fireworks", 20, 9313, 36, "rinling" }, { 7897, "Mechanical Repair Kits", 30, 11590, 6, "rinling" },
  { 7898, "Thorium Widget", 40, 15994, 6, "rinling" }, { 7942, "More Thorium Widgets", 40, 15994, 6, "rinling" },
  { 7899, "Small Furry Paws", 1, 5134, 5, "yebb" }, { 7900, "Torn Bear Pelts", 10, 11407, 5, "yebb" },
  { 7901, "Soft Bushy Tails", 20, 4582, 5, "yebb" }, { 7902, "Vibrant Plumes", 30, 5117, 5, "yebb" },
  { 8222, "Glowing Scorpid Blood", 40, 19933, 10, "yebb" }, { 8223, "More Glowing Scorpid Blood", 40, 19933, 10, "yebb" },
}
for _, t in ipairs(TURNINS) do q(t[1], t[2], t[3], t[3]) end
local FAIRE = {
  elwynn = { map = elwynn, title = "Darkmoon Faire: Elwynn Forest", chronos = { 43.61, 70.84 }, kerri = { 40.49, 69.93 },
    rinling = { 41.71, 70.72 }, yebb = { 40.17, 69.53 }, where = "south of Goldshire" },
  mulgore = { map = mulgore, title = "Darkmoon Faire: Mulgore", chronos = { 37.19, 42.53 }, kerri = { 38.62, 46.41 },
    rinling = { 38.0, 44.31 }, yebb = { 38.35, 46.24 }, where = "north of Bloodhoof Village" },
}
local FAIRE_NPC = { chronos = "Chronos", kerri = "Kerri Hicks", rinling = "Rinling", yebb = "Yebb Neblegear" }
local FAIRE_WHAT = { chronos = "leatherworking", kerri = "blacksmithing", rinling = "engineering", yebb = "hunting drops" }

local function faire(site)
  local f = FAIRE[site]
  local steps = {}
  for _, t in ipairs(TURNINS) do
    local spot = f[t[6]]
    local npc = at(FAIRE_NPC[t[6]], spot[1], spot[2], f.map)
    local item = { { t[4], t[5] } }
    steps[#steps + 1] = with({ repeatable = true }, B.ifItems(item, accept(t[1], npc,
      npc.name .. " takes " .. t[5] .. " of these for prize tickets (" .. FAIRE_WHAT[t[6]] .. "). You have them with you.")))
    steps[#steps + 1] = with({ repeatable = true }, finish(t[1], npc, "Hand them over for the tickets."))
  end
  steps[#steps + 1] = action("note", at("Gelvas Grimegate", site == "elwynn" and 41.5 or 38.15, site == "elwynn" and 68.87 or 44.66, f.map),
    "Trade your tickets with Gelvas Grimegate for prizes. Sayge, by the entrance, reads fortunes that give a two-hour buff. The turn-ins above show only while your bags hold their goods.")
  return { id = "holiday-darkmoon-" .. site, title = f.title, zone = f.map, levels = { 1, 60 }, holiday = "darkmoon",
    holidayWhere = site, reward = "Darkmoon Faire prize tickets",
    sources = { "https://www.wowhead.com/classic/guide/darkmoon-faire" }, steps = steps }
end
for _, faction in ipairs({ "ALLIANCE", "HORDE" }) do
  add(faction, function() return faire("elwynn") end)
  add(faction, function() return faire("mulgore") end)
end

for _, f in ipairs({ "ALLIANCE", "HORDE" }) do
  local route = LevelingCodexQuests[f]
  for _, g in ipairs(guides) do
    if g.faction == f then
      local section = g.build(f)
      section.side, section.category, section.verified = true, "special", false
      route.sections[#route.sections + 1] = section
    end
  end
end
