-- Horde route: the Riverglades (Forever zone: Rog'mar, Bolder'ok, Powderfuse Port) and Shen'dralas,
-- four alternate routes, and the Horde Krol'dok Stronghold guide.
-- Source notes: tools/audits/2026-11-12-horde-riverglades.md.
--
-- quest database's cached Forever data has no Riverglades or Shen'dralas quests. Givers, enders and their
-- positions come from bindonforever.com quest and NPC pages (quest database-format data for client build
-- 1.60.1.70888); objectives, levels and sides from ForeverDB quest pages; quest-starting items from the
-- client's ItemSparse table; the instance and its encounters from tools/reference/forever.json.
-- Objective spots are the centre of the target creatures' published spawn points. Anything the
-- sources did not settle carries a B.note for an in-game check.
local B = LevelingCodexQuests.build
local H = B.horde
local route = LevelingCodexQuests.HORDE
local M, on = B.maps, B.on
local accept, finish, action, taxi = B.accept, B.finish, B.action, B.taxi
local objective, part, withItem, along, note = B.objectiveAt, B.objectivePart, B.withItem, B.along, B.note
local need, alternate, dungeon = H.need, H.alternate, H.dungeon
local rg = on.riverglades

-- The target button's creatures (QuestMobData.lua has no Forever-only Riverglades quests).
local function targets(step, ...)
  step.mobs = { ... }
  return step
end

local function fromItem(id, item, name, level, min, prerequisite)
  need(id, name, level, min, prerequisite, true)
  B.quest[id].startItem = item
end

local ROGMAR = "Rog'mar, Riverglades"
local rogmarInn = { bind = "Rog'mar" }

-- Places more than one chapter uses (bindonforever NPC pages; the flight points from the client).
local place = {
  flight = rg("Grakna", 59.6, 45.1),
  toka = rg("Innkeeper Toka", 58.0, 45.1),
  kromrosh = rg("Krom'rosh", 59.4, 45.6),
  kreza = rg("Kreza Darkthorn", 59.9, 46.0),
  gorg = rg("Gorg", 58.6, 44.6),
  neza = rg("Neza Bloodsnout", 60.5, 47.9),
  tanjani = rg("Tan'jani", 58.1, 45.3),
  trangul = rg("Tran'gul", 59.5, 44.0),
  dagrosh = rg("Da'grosh", 33.5, 37.9),
  clugfist = rg("Clugfist", 64.5, 14.8),
  friz = rg("Friz Frazzlespark", 77.1, 52.9),
  whizzbuzz = rg("Wharfmaster Whizzbuzz", 79.5, 52.7),
}

local zoneSources = {
  "https://bindonforever.com/zones/riverglades",
  "https://bindonforever.com/npcs/riverglades",
  "https://www.foreverdb.app/en/forever/zones/riverglades/quests",
  "https://warcraft.wiki.gg/wiki/Riverglades",
}

-- The goblin barge between Tanaris and the Riverglades (both factions). Rog'mar's flights reach
-- Hammerfall, Kargath, Stonard and Flame Crest once you have learned it.
do
  local steamwheedle = on.tanaris(nil, 68.6, 23.0)
  H.road(M.tanaris, M.riverglades, steamwheedle, "Take the barge from Steamwheedle Port to Powderfuse Port")
  H.road(M.riverglades, M.tanaris, rg(nil, 80.6, 54.6), "Take the barge from Powderfuse Port to Steamwheedle Port")
  H.road(M.swamp, M.riverglades, on.swamp(nil, 72.47, 3.46), "Follow the northeast Swamp shore into the Riverglades")
  H.road(M.desolace, M.shendralas, on.desolace(nil, 58.6, 88.8),
    "Ride into the Valley of Bones at the south end of Desolace and on into Shen'dralas")
end

-- Alternate, 36-41: Rog'mar, the plains, Turner's Logging Camp, Meadowsbrook and the Bristle Hills.
do
  local p = place
  local carcass = rg("Picked Carcass", 61.6, 58.8)
  local plains = rg(nil, 53.3, 56.8)
  local turner = rg(nil, 41.5, 62.5)
  local meadowsbrook = rg(nil, 42.7, 80.8)
  local bristle = rg(nil, 16.6, 70.8)
  local sleebo = rg("Sleebo Fizzlespout", 68.2, 48.6)
  local pools = rg(nil, 61.96, 58.18)

  need(93786, "A Message in Blood", 36, 35, nil, true)
  need(93787, "Food for the Taking", 36, 36, nil, true)
  need(94480, "A Gift From Our Enemies", 36, 36, { 93786, 93787 }, true)
  need(94481, "A Serving of Strength", 38, 36, 94480, true)
  need(94483, "Show Them How It's Done", 39, 36, { 93786, 93787 }, true)
  need(93788, "Borrowed Blades", 38, 36, nil, true)
  need(93976, "The Goblin Trader", 36, 36, 93788, true)
  need(94535, "Bristle Hills Bandits", 38, 36, nil, true)
  need(94532, "Gnoll Infestation", 38, 36, nil, true)
  need(94533, "Snargl's Snout", 40, 36, nil, true)
  B.elite(94533, "Snargl")
  need(96107, "Feathers for Fletching", 40, 36, nil, true)
  need(96108, "Poison Tips", 40, 36, 96107, true)
  need(96109, "A Hunter's Quiver", 40, 36, 96108, true)
  need(96103, "A Feast for Buzzards", 38, 36, nil, true)
  need(96104, "Song of the Strider", 39, 36, 96103, true)
  need(96105, "King of the Wild Plains", 41, 36, 96104, true)
  B.elite(96105, "Ombassa")
  need(95951, "Fetch 'n' Fletch", 38, 36, nil, true)
  need(95955, "Stick 'Em", 39, 36, 95951, true)
  need(95062, "Frazzlespark's Crate", 36, 36, nil, true)
  need(95033, "On the Other Side", 41, 40, nil, true)
  -- Breadcrumbs into Rog'mar (bindonforever: Commander Aggro'gosh at Grom'gol, Tor'gan at Hammerfall);
  -- handed in only if you carry them.
  need(95141, "Report to Rog'mar", 38, 36, nil, true)
  need(95143, "Finding Tan'jani", 38, 36, nil, true)
  need(94895, "Lost Shipping Crate", 38, 36, nil, true)
  need(94930, "Lost Shipping Crate", 38, 36, nil, true)
  -- Sleebo Fizzlespout on the road east of Rog'mar (bindonforever 96063, 96067; the marsh gas and
  -- G45-B4G spots and the order from a published Forever guide's Horde Riverglades chapter).
  need(96063, "Gaseous Gold", 38, nil, nil, true)
  need(96067, "Rock 'em and Sock 'em", 40, nil, 96063, true)

  alternate("riverglades-rogmar", "Riverglades: Rog'mar and the Plains", M.riverglades, 36, 41, zoneSources,
    { "riverglades-bolderok", "riverglades-eastsea" }, {
    note(action("goto", p.flight, "Travel to Rog'mar, the Horde camp in the middle of the Riverglades. From Kalimdor, take the "
      .. "goblin barge from Steamwheedle Port in Tanaris to Powderfuse Port and ride west along the road. From the Eastern "
      .. "Kingdoms, ride in from the Badlands or north from the Swamp of Sorrows."),
      "The barge is confirmed by several sources; the overland ways in come from zone notes and need an in-game check."),
    taxi("getfp", p.flight, ROGMAR, "Learn the Rog'mar flight path from Grakna. It links to Kargath, Stonard, Hammerfall and Flame Crest."),
    B.optional(finish(95141, p.kromrosh, "If Commander Aggro'gosh sent you, report to Krom'rosh.")),
    B.optional(finish(95143, p.tanjani, "If Tor'gan in Hammerfall sent you, find Tan'jani a little west of Krom'rosh.")),
    accept(93786, p.kromrosh, "Krom'rosh leads the camp. He wants blood from the Alliance farm at Meadowsbrook."),
    accept(93787, p.kromrosh, "Take the feed satchels while you are at Meadowsbrook."),
    accept(93788, p.kreza, "Kreza Darkthorn, the camp smith, wants the lumberjacks' axes."),
    accept(94535, p.kreza, "She also wants the ore the gnolls stole from the miners."),
    note(action("sethearth", p.toka, "Make Rog'mar your home at Innkeeper Toka. Each trip in this guide ends back here.", rogmarInn),
      "Bind name assumed to be Rog'mar."),
    accept(95951, p.tanjani, "Tan'jani the headhunter wants wood for throwing spears."),
    accept(94532, p.neza, "Neza Bloodsnout, the huntress at the south edge of camp, has three hunts for you."),
    note(accept(94533, p.neza), "Snargl is elite (level 40)."), accept(96107, p.neza),
    action("goto", plains, "Ride south onto the plains below Rog'mar."),
    targets(objective(96107, plains, "Kill Low Plains Buzzards for their coarse feathers.", "6 Plains Buzzard Feathers"),
      "Low Plains Buzzard"),
    accept(96103, carcass, "Look at the picked carcass just north of the Alliance watchtower and take its skull for Neza."),
    action("goto", turner, "Ride west along the river to Turner's Logging Camp, an Alliance lumber camp."),
    along(note(targets(objective(93788, rg(nil, 37.1, 62.6), "Kill the lumberjacks on the west side of the camp and take their axes.",
      "10 Woodworker's Axe"), "Turner's Mill Lumberjack", "Woodworker"),
      "Which of the camp's workers carry the axes is not published."), 95951),
    along(note(withItem(271629, objective(95951, rg(nil, 38.5, 62.5),
      "Pick up Wood Bundles from the Peasant Woodpiles around the camp, then use the bundles to fletch them into spears.", "20 Makeshift Stickin' Spears")),
      "Woodpile spots need an in-game check; a published Forever guide uses the Wood Bundle (271629) to fletch."), 93788),
    action("goto", meadowsbrook, "Ride south to the Meadowsbrook farm."),
    along(targets(objective(93786, rg(nil, 46.13, 81.17), "Kill Meadowsbrook Farmhands in the fields around the farm.",
      "12 Meadowsbrook Farmhands"), "Meadowsbrook Farmhand"), 93787),
    along(objective(93787, rg(nil, 46.13, 81.17), "Take Feed Satchels from the farm buildings and fields.", "6 Feed Satchels"), 93786),
    action("goto", bristle, "Ride west to the gnoll hills. Pass south of Southern Watch, the Alliance town."),
    along(targets(objective(94532, bristle, "Kill Redridge Mystics, Trappers and Brutes in the Bristle Hills.",
      "8 Redridge Mystics", "8 Redridge Trappers", "6 Redridge Brutes"), "Redridge Mystic", "Redridge Trapper", "Redridge Brute"),
      94535, 94533),
    along(note(objective(94535, bristle, "Loot Stolen Ore from the gnolls as you fight.", "40 Stolen Ore"),
      "Which gnolls carry the ore is not published."), 94532),
    note(targets(objective(94533, rg("Snargl", 16.6, 71.5), "Snargl leads the gnolls in the middle of the hills. Clear his guards first, "
      .. "then kill him for his snout.", "Snargl's Snout"), "Snargl"), "Elite, level 40: bring a friend if you are below 40."),
    action("hearth", p.toka, "Hearth to Rog'mar.", rogmarInn),
    finish(93786, p.kromrosh), finish(93787, p.kromrosh), accept(94480, p.kromrosh),
    finish(94480, p.gorg, "Bring the stolen feed straight to Gorg, the camp cook, a few steps away."),
    accept(94483, p.kromrosh, "Krom'rosh now wants the Farholde soldiers at Turner's Logging Camp thinned out."),
    finish(93788, p.kreza), finish(94535, p.kreza),
    accept(93976, p.kreza, "Kreza has a blade for a goblin trader at Powderfuse Port. Keep it until the end of this guide."),
    finish(95951, p.tanjani), accept(95955, p.tanjani),
    finish(94532, p.neza), finish(94533, p.neza), finish(96107, p.neza), accept(96108, p.neza),
    finish(96103, p.neza, "Show Neza the skull. She knows the lion that made those marks."), accept(96104, p.neza),
    action("goto", sleebo, "Ride east along the road to Sleebo Fizzlespout, who camps on the way to Powderfuse Port."),
    accept(96063, sleebo, "Sleebo wants marsh gas from the pools on the plains."),
    action("goto", pools, "Ride south-west to the pools near the Alliance watchtower."),
    along(objective(96063, pools, "Loot Marsh Gas Vials from the vents beside the pools.", "8 Marsh Gas Vials"), 96108),
    targets(objective(96108, rg(nil, 58.1, 59.8), "Kill Glade Vipers by the same pools for their venom.", "4 Glade Viper Venom"),
      "Glade Viper"),
    targets(objective(96104, rg(nil, 52.9, 57.7), "Ride west and kill Roving Tallstriders until one leaves its beak whole.", "Intact Tallstrider Beak"),
      "Roving Tallstrider"),
    along(targets(part(94483, 1, rg(nil, 47.64, 65.53), "Kill Farholde Priests east of Turner's Logging Camp.",
      "8 Farholde Priests"), "Farholde Priest"), 95955),
    targets(part(94483, 2, rg(nil, 44.94, 64.92), "Kill Farholde Scouts along the same road.",
      "12 Farholde Scouts"), "Farholde Scout"),
    action("goto", rg(nil, 54.6, 48.8), "Ride back north toward Rog'mar. Stop at the river below the camp."),
    note(targets(objective(95955, rg(nil, 54.6, 48.8), "Throw your spears at the Freshwater Crocolisks along the river around Rog'mar.",
      "10 Freshwater Crocolisks"), "Freshwater Crocolisk"),
      "River spots near camp from a published Forever guide's route (the crocolisks also swim by Turner's Logging Camp); check whether the spears are thrown from an item button."),
    action("goto", p.kromrosh, "Ride up into Rog'mar."),
    finish(95955, p.tanjani), finish(94483, p.kromrosh),
    accept(94481, p.gorg, "Gorg, the camp cook, has another task for you."),
    finish(96108, p.neza), accept(96109, p.neza), finish(96104, p.neza), accept(96105, p.neza),
    note(targets(objective(94481, rg(nil, 55.9, 38.7), "Feed the Rog'mar Trainees at the training grounds just northwest of camp.",
      "8 Rog'mar Trainees fed"), "Rog'mar Trainee"), "Check whether the stew is used from an item button."),
    finish(94481, p.gorg),
    action("goto", rg(nil, 55.5, 54.5), "Ride south to the lions' hill on the plains."),
    along(targets(objective(96109, rg(nil, 55.0, 54.2), "Kill Wildplains Huntresses and Patriarchs for prized lion hides.",
      "6 Prized Lion Hides"), "Wildplains Huntress", "Wildplains Patriarch"), 96105),
    note(withItem(271779, targets(objective(96105, rg("Ombassa", 57.1, 56.3),
      "At the top of the hill, use the Tallstrider Call to bring out Ombassa, the pride leader. Kill it and take its hide.",
      "Ombassa's Hide"), "Ombassa")), "Ombassa is elite (level 41). Bring a friend if you need one."),
    action("goto", p.neza, "Ride back to Rog'mar."),
    finish(96109, p.neza), finish(96105, p.neza),
    B.optional(accept(95033, p.tanjani, "If you go to Feralas next, Tan'jani sends you to Witch Doctor Uzer'i at Camp Mojache.")),
    action("goto", sleebo, "Ride east along the road toward Powderfuse Port. Stop at Sleebo's camp."),
    finish(96063, sleebo), accept(96067, sleebo, "Sleebo wants help testing his new creation."),
    note(targets(objective(96067, rg("G45-B4G", 68.3, 48.7), "Fight Sleebo's machine, G45-B4G, beside his camp.", "G45-B4G tested"), "G45-B4G"),
      "From a published Forever guide's route; the objective text is not published."),
    finish(96067, sleebo),
    action("goto", p.friz, "Ride on east along the road to Powderfuse Port, the goblin town on the coast."),
    finish(93976, p.friz, "Give Kreza's blade to Friz Frazzlespark and tell her they are even."),
    B.optional(finish(94895, p.friz, "Hand over the lost crate from Shadowprey Village.")),
    B.optional(finish(94930, p.friz, "Hand over the lost crate from Freewind Post.")),
    accept(95062, p.friz, "Friz has a crate for Krom'rosh."),
    action("goto", p.kromrosh, "Ride back west to Rog'mar."),
    finish(95062, p.kromrosh),
  })
end

-- Alternate, 41-46: Sunnyglade, the Bolder'ok ogres and their Bloodmaster's Ring, and the Twilight's Shroud.
do
  local p = place
  local clubtoe = rg("Clubtoe", 50.0, 47.0)
  local fuzzle = rg("Fuzzle", 47.3, 51.4)
  local stash = rg("Fuzzle's Treasure", 41.6, 47.7)
  local jezap = rg("Jezap Jinglesprocket", 65.6, 21.4)
  local ring = rg(nil, 65.4, 19.7)
  local gobam = rg("Gobam", 67.0, 17.2)
  local gorgegut = rg("Gorgegut", 69.6, 25.9)
  local hamur = rg("Hamur", 67.2, 21.8)
  local jomjom = rg("Jom-jom", 73.4, 24.7)
  local cragrog = rg("Crag'rog", 27.7, 36.5)
  -- The cultists hold the farm buildings of Sunnyglade (Zygor's Forever guide pins 46.5-49.2, 44.7-50.2;
  -- forevertavern's Raider 46.1, 48.5, Shadowmancer 45.7, 47.8, Neophyte 50.3, 46.0). The brutes, ritualists
  -- and Chogg'Zac are in the cave under it: down the stairs at 49.9, 46.1 (the Alliance's Claire steps).
  local camp = rg(nil, 47.8, 48.6)
  local caves = rg(nil, 48.4, 49.8)
  local function underground(step) return B.with({ path = { { 49.89, 46.06 } } }, step) end
  local shroud = rg(nil, 26.0, 42.5)
  local gelinda = rg("Gelinda Coppergleam", 30.2, 69.1)
  local nazok = rg("Na'zok", 70.7, 28.1)

  -- Gelinda Coppergleam in the Bristle Hills and Na'zok south of Bolder'ok (bindonforever 95792, 95934,
  -- 95936, 95162, 95163); the objective spots come from a published Forever guide's Horde Riverglades
  -- chapters, which also send you there.
  need(95792, "Clear 'em Out", 42, 36, nil, true)
  need(95934, "Proof of Profit", 42, nil, nil, true)
  fromItem(95936, 271613, "Hail the Dragonslayer", 43, 36)
  need(95162, "Paletusk Harvesting", 41, 38, nil, true)
  need(95163, "Drive Them Back", 40, 38, nil, true)
  need(94672, "Encroaching Twilight", 41, 36, nil, true)
  need(94680, "Twilight Missives", 41, 36, nil, true)
  need(94727, "Digging for Answers", 40, 36, 94680, true)
  need(94961, "Biting the Hand", 40, 36, nil, true)
  need(94963, "Biting the Hand", 40, 36, 94961, true)
  need(95992, "WANTED: Ghostmaw", 42, 38, nil, true)
  B.elite(95992, "Ghostmaw")
  need(95882, "WANTED: Scoutmaster Vargas", 43, 38, nil, true)
  B.elite(95882, "Scoutmaster Vargas")
  need(95602, "Sickening Lights", 40, 36, nil, true)
  need(95417, "The Purple Ones", 40, 36, nil, true)
  need(95601, "The Purple Ones", 40, 36, 95417, true)
  need(95427, "Twilight No More!", 41, 36, 95601, true)
  B.elite(95427, "Chogg'Zac")
  need(95418, "Spread the Word", 40, 36, 95427, true)
  need(95420, "Land of Giants", 40, 36, 95418, true)
  need(95424, "Might Makes Right", 41, 36, nil, true)
  need(95425, "Unworthy Champion", 42, 36, nil, true)
  need(95428, "Clugfist's Decree", 41, 36, 95424, true)
  need(94744, "The Wayward Warrior", 43, 38, 95428, true)
  need(94556, "Jom-jom's Escape", 42, 36, nil, true)
  need(95183, "Step One: Rock", 41, 38, { 95424, 95425 }, true)
  need(94668, "Bloodmaster's Ring", 41, 36, nil, true)
  need(94669, "Pay to Play", 41, 36, 94668, true)
  need(94670, "Bloodmaster's Ring", 41, 36, 94669, true)
  B.elite(94670, "Buzzbeak")
  need(94739, "Bloodmaster's Ring", 42, 36, 94670, true)
  B.elite(94739, "Kronk")
  need(94962, "Bloodmaster's Ring", 42, 36, 94739, true)
  B.elite(94962, "Bonegnaw")
  need(94964, "Bloodmaster's Ring", 43, 36, 94962, true)
  B.elite(94964, "Mog'thar")
  need(94733, "Our Ogre Friend", 41, 36, 94964, true)
  need(94734, "A Boar's Delight", 41, 36, 94733, true)
  need(94737, "A Treat for a Friend", 41, 36, 94734, true)
  need(94965, "Bloodmaster's Ring", 44, 36, 94737, true)
  B.elite(94965, "Snufflesnout")
  need(95063, "Bloodmaster's Ring", 45, 36, 94965, true)
  B.elite(95063, "Chub'chob")
  need(95431, "Rumblings of Discontent", 41, 38, nil, true)
  need(95432, "Rise Up!", 43, 36, 95431, true)
  need(95433, "Death to the Executioner", 46, 36, 95432, true)
  B.elite(95433, "Executioner Morg")
  need(94745, "Carving a Path", 44, 38, nil, true)
  need(94748, "Break Their Chains", 44, 38, nil, true)
  need(94768, "Bring Me His Head", 46, 38, { 94745, 94748 }, true)
  B.elite(94768, "Overlord Kilgar")
  need(95278, "It Is Time, Brother...", 45, 38, 94768, true)
  need(94968, "Eye of Mugg", 45, 40, 95278, true)
  need(94972, "Tome of Twilight", 44, 39, 95278, true)
  need(94975, "A Token of Vengeance", 42, 38, 94768, true)

  local function ringFight(id, foe, level, text)
    return note(targets(objective(id, ring, text, foe), foe),
      "Ring fight (level " .. level .. "); the quest is flagged elite. Check whether it is a solo fight.")
  end

  alternate("riverglades-bolderok", "Riverglades: Bolder'ok and the Twilight's Shroud", M.riverglades, 41, 46, zoneSources,
    { "riverglades-eastsea" }, {
    taxi("fly", p.flight, ROGMAR, "Fly to Rog'mar. If you have never been there, follow the way in from the Rog'mar guide."),
    taxi("getfp", p.flight, ROGMAR, "Learn the Rog'mar flight path from Grakna if you rode in."),
    accept(94672, p.trangul, "Tran'gul keeps watch on the Twilight's Hammer at Sunnyglade."), accept(94680, p.trangul),
    accept(95992, rg("WANTED!", 59.5, 47.0), "Read the wanted poster at the south end of camp: Ghostmaw, a white crocolisk."),
    accept(95882, rg("Wanted", 59.6, 47.0), "The second poster names Scoutmaster Vargas, an Alliance scout."),
    note(action("sethearth", p.toka, "Make Rog'mar your home at Innkeeper Toka before you leave. This guide hearths back here.", rogmarInn),
      "Bind name assumed to be Rog'mar."),
    B.with({ path = { { 46.64, 53.66 } } }, action("goto", fuzzle, "Ride west toward Sunnyglade. Fuzzle, a gnoll, is locked in a cage "
      .. "at the south end of the farms: take the path up the hill from the south-east.")),
    accept(94961, fuzzle, "Fuzzle pays for Twilight finger bones."),
    action("goto", camp, "The Twilight's Hammer hold the farm buildings of Sunnyglade, just north of Fuzzle."),
    along(targets(objective(94672, camp, "Kill Twilight Raiders and Neophytes around the farm buildings.", "8 Twilight Raiders", "8 Twilight Neophytes"),
      "Twilight Raider", "Twilight Neophyte"), 94680, 94961),
    along(targets(objective(94680, rg(nil, 46.5, 47.6), "Kill Twilight Shadowmancers around the farm buildings for their missives.",
      "3 Twilight Missives"), "Twilight Shadowmancer"), 94961),
    along(note(objective(94961, rg(nil, 47.8, 48.9), "Loot finger bones from the Twilight cultists as you go.", "20 Twilight Finger Bones"),
      "Drop sources are not published; any Twilight's Hammer member is the guess."), 94672, 94680),
    finish(94961, fuzzle), accept(94963, fuzzle),
    objective(94963, stash, "Follow Fuzzle to its hidden stash. There Fuzzle turns on you with two friends: kill them.", "Fuzzle's Treasure"),
    finish(94963, stash, "Open Fuzzle's treasure."),
    action("goto", rg(nil, 41.2, 64.0), "Ride south to the river by Turner's Logging Camp."),
    B.with({ points = B.GHOSTMAW_RIVER }, targets(objective(95992, rg("Ghostmaw", 41.2, 65.9), "Ghostmaw, an elite white crocolisk, "
      .. "swims the middle river from the waterfall above Rog'mar down to Wheeler's Grange and back. The arrow follows the river: "
      .. "he is somewhere along it. Kill him for his fang.", "Ghostmaw's Fang"), "Ghostmaw")),
    action("goto", gelinda, "Ride west into the Bristle Hills to Gelinda Coppergleam's camp."),
    accept(95792, gelinda, "Gelinda Coppergleam wants the dragon whelps in the cave beside her camp cleared."),
    accept(95934, gelinda, "She also wants a piece of Cubic Draconia from the same hills."),
    along(B.with({ path = { { 30.29, 69.49 } } }, targets(objective(95792, rg(nil, 29.6, 71.4), "Kill Cinderscale Whelps and Warriors in "
      .. "the cave whose mouth is right beside her camp.", "8 Cinderscale Whelps", "4 Cinderscale Warriors"),
      "Cinderscale Whelp", "Cinderscale Warrior")), 95934),
    B.with({ path = { { 30.29, 69.49 }, { 29.33, 73.01 } } }, objective(95934, rg(nil, 30.14, 73.33), "Follow the cave path up to its "
      .. "upper level and take the piece of Cubic Draconia there.", "Cubic Draconia")),
    B.optional(note(B.with({ path = { { 30.29, 69.49 } } }, action("collect", rg("Scaldaron", 31.5, 73.3), "Scaldaron, an elite dragon, waits in the cave just east of the whelps. "
      .. "With a group, kill him for his head. He respawns only about every 2 hours: if he isn't up, use Next to skip him unless you want to wait.", { item = 271613, name = "Head of Scaldaron" }),
      "Elite (level 43) in the earlier notes; spot from a published Forever guide's route."))),
    withItem(271613, accept(95936, nil, "If you took the Head of Scaldaron, read it. Krom'rosh at Rog'mar wants it.")),
    finish(95792, gelinda), finish(95934, gelinda),
    action("goto", p.trangul, "Ride back east to Rog'mar."),
    finish(94672, p.trangul), finish(94680, p.trangul), accept(94727, p.trangul),
    finish(95936, p.kromrosh, "Give Krom'rosh the Head of Scaldaron."),
    finish(95992, p.tanjani, "Give Tan'jani the fang: the poster was his."),
    action("goto", clubtoe, "Ride west to Sunnyglade and find Clubtoe, an ogre who digs for the cult."),
    finish(94727, clubtoe, "Get Clubtoe talking about what the cult digs for."),
    accept(95602, clubtoe), accept(95417, clubtoe),
    finish(95417, rg("Twilight Brute", 49.2, 46.7), "Look at the dead ogre just west of Clubtoe."),
    accept(95601, rg("Twilight Brute", 49.2, 46.7)),
    along(underground(targets(objective(95601, caves, "Go down the stairs east of the farm into the cave under Sunnyglade. "
      .. "Kill the Empowered Brutes and Twilight Ritualists.", "5 Empowered Brutes", "10 Twilight Ritualists"),
      "Empowered Brute", "Twilight Ritualist")), 95602),
    along(underground(objective(95602, rg(nil, 48.6, 49.6), "Destroy the purple ritual circles on the cave floor.",
      "5 Twilight Ritual Circles")), 95601),
    finish(95601, clubtoe), finish(95602, clubtoe), accept(95427, clubtoe),
    note(underground(targets(objective(95427, rg("Chogg'Zac", 45.4, 51.2), "Chogg'Zac, a two-headed ogre, waits deep in the cave "
      .. "under Sunnyglade. Bring a group and take both heads.", "Chogg's Head", "Zac's Head"), "Chogg'Zac")), "Elite quest; group size not known."),
    finish(95427, clubtoe), accept(95418, clubtoe),
    action("goto", p.trangul, "Ride back to Rog'mar."),
    finish(95418, p.trangul), accept(95420, p.trangul),
    action("goto", p.clugfist, "Ride north into the hills to Bolder'ok, the town of the free ogres."),
    finish(95420, p.clugfist, "Offer the head to Clugfist, the ogre chief, inside his hall."),
    accept(95424, p.clugfist), accept(95425, p.clugfist), accept(94668, p.clugfist),
    finish(94668, jezap, "Jezap Jinglesprocket runs the Bloodmaster's Ring just south of Clugfist."), accept(94669, jezap),
    note(objective(94669, jezap, "Pay Jezap the safety deposit.", "Safety deposit paid"), "The fee is not published."),
    finish(94669, jezap), accept(94670, jezap),
    ringFight(94670, "Buzzbeak", 41, "Step into the ring and beat Buzzbeak."),
    finish(94670, jezap), accept(94739, jezap),
    ringFight(94739, "Kronk", 42, "Back into the ring: Kronk is next."),
    finish(94739, jezap), accept(94962, jezap),
    ringFight(94962, "Bonegnaw", 42, "Your third fight is Bonegnaw."),
    finish(94962, jezap), accept(94964, jezap),
    ringFight(94964, "Mog'thar", 43, "Your fourth fight is Mog'thar."),
    finish(94964, jezap), accept(94733, jezap),
    finish(94733, gobam, "Gobam waits just north of the ring."),
    accept(94734, gobam, "Gobam wants Sweetberries and Riverweed. Both grow on your way: the berries in the eastern hills, the weed along the river to Rog'mar."),
    accept(94556, jomjom, "Jom-jom, in the cave east of Gorgegut, wants to go home to Clugfist."),
    note(objective(94556, jomjom, "Keep Jom-jom alive on the walk back to Clugfist.", "Escort Jom-jom"),
      "Escort path not published. If it starts at once, do the next steps after it."),
    finish(94556, p.clugfist),
    action("goto", nazok, "Ride south out of Bolder'ok to Na'zok's farm."),
    accept(95162, nazok, "Na'zok wants boar meat from the Mature Paletusks in the hills around his farm."),
    note(accept(95163, nazok, "He also wants his Young Paletusks brought back to the farm."), "How the young boars are brought back is not published."),
    along(targets(objective(95162, rg(nil, 67.5, 29.0), "Kill Mature Paletusks in the hills around the farm for Chunks of Boar Meat.",
      "10 Chunk of Boar Meat"), "Mature Paletusk"), 95424),
    along(targets(part(95424, 1, rg(nil, 67.6, 30.2), "Kill Twilight Maulers in the camp south of Bolder'ok.", "7 Twilight Maulers"),
      "Twilight Mauler"), 95162),
    along(targets(part(95424, 2, rg(nil, 74.1, 29.2), "Kill Twilight Firecallers farther east, toward the water.", "7 Twilight Firecallers"),
      "Twilight Firecaller"), 95425),
    note(targets(objective(95425, rg("Klunk", 74.8, 27.1), "Klunk took Clugfist's weapon to a cave by the water. Kill him and take it back.",
      "Skullbasher"), "Klunk"), "One source calls the weapon Skullthumper, another Skullbasher."),
    note(targets(objective(95882, rg("Scoutmaster Vargas", 73.4, 34.2), "Swim to the small island south of here. Scoutmaster Vargas "
      .. "camps there with his pet. Kill him for his eye.", "Scoutmaster's Eye"), "Scoutmaster Vargas"),
      "Elite quest (level 43); his pet fights with him."),
    note(part(94734, 1, rg(nil, 78.9, 37.4), "Ride south-east to the hills above the Eastsea raiders' camp and pick Sweetberries.", "8 Sweetberry"),
      "Spot from a published Forever guide's route."),
    note(targets(objective(95163, rg(nil, 72.6, 39.9), "Ride west through the fields south of the farm and gather Young Paletusks for Na'zok.",
      "10 Young Paletusks"), "Young Paletusk"), "Spot from a published Forever guide's route; whether the boars follow you or are an item is not published."),
    action("goto", nazok, "Ride north back to Na'zok's farm."),
    finish(95162, nazok), finish(95163, nazok),
    action("goto", p.clugfist, "Go back to Bolder'ok."),
    finish(95424, p.clugfist), finish(95425, p.clugfist), accept(95428, p.clugfist),
    accept(95183, gorgegut, "After both of Clugfist's tasks, see Gorgegut east of the ring for Hamur's rock errand."),
    objective(95183, rg(nil, 70.0, 27.0), "Loot the sparkling Rock Piles in the shallows near Bolder'ok. Miners can track them with Find Minerals.", "10 Good Rocks"),
    finish(95183, hamur, "Take the rocks back to Hamur, in the camp to the northwest."),
    action("goto", rg(nil, 62.4, 40.8), "Ride south along the river toward Rog'mar."),
    note(part(94734, 2, rg(nil, 62.4, 40.8), "Pick Riverweed along the banks as you go.", "12 Riverweed"),
      "Spots from a published Forever guide's route; the weed grows all along the river down to Rog'mar."),
    action("goto", p.kromrosh, "Ride on to Rog'mar."),
    finish(95428, p.kromrosh), accept(94744, p.kromrosh),
    finish(95882, p.neza, "Give Neza the scoutmaster's eye."),
    action("goto", p.dagrosh, "Ride west past Sunnyglade to the hills east of the Twilight's Shroud and find Da'grosh."),
    finish(94744, p.dagrosh),
    accept(94745, p.dagrosh), accept(94748, p.dagrosh), accept(95431, p.dagrosh),
    finish(95431, cragrog, "Crag'rog, a Bolder'ok ogre, hides at the mouth of the Forlorn Pit, the mine just west."), accept(95432, cragrog),
    note(B.with({ path = { { 27.52, 36.51 } } }, targets(objective(95432, rg(nil, 26.5, 33.9), "Go into the Forlorn Pit mine and win "
      .. "over the Ogre Miners. Their Twilight Subjugators fight back.", "5 Ogre Miners recruited"), "Twilight Subjugator", "Ogre Miner")),
      "How the miners are recruited (talking, or freeing them) is not published."),
    finish(95432, cragrog), accept(95433, cragrog),
    along(targets(objective(94745, shroud, "Fight into the Twilight's Shroud. Kill Twilight Fanatics, Corrupters and Champions.",
      "8 Twilight Fanatics", "8 Twilight Corrupters", "8 Twilight Champions"), "Twilight Fanatic", "Twilight Corrupter", "Twilight Champion"),
      94748, 95433),
    along(note(objective(94748, rg(nil, 26.1, 44.7), "Free the captured Rog'mar Scouts held in the fortress.", "5 Rog'mar Scouts rescued"),
      "How the scouts are freed is not published."), 94745),
    note(targets(objective(95433, rg("Executioner Morg", 28.3, 41.1), "Executioner Morg, a huge ogre, guards the Shroud. Bring a group, "
      .. "kill him and take his mace.", "Executioner's Mace"), "Executioner Morg"), "Elite, level 46."),
    finish(94745, p.dagrosh), finish(94748, p.dagrosh), accept(94768, p.dagrosh),
    note(targets(objective(94768, rg("Overlord Kilgar", 26.3, 44.2), "Overlord Kilgar commands the stronghold inside the Shroud. "
      .. "Bring a group, kill him and take his head.", "Kilgar's Head"), "Overlord Kilgar"), "Elite quest (level 46)."),
    finish(94768, p.dagrosh), accept(95278, p.dagrosh),
    dungeon("krol-dok-stronghold", accept(94975, p.dagrosh, "Da'grosh also wants ears from the cultists inside Krol'dok Stronghold, "
      .. "whose cave entrance is a short ride east of here.")),
    action("hearth", p.toka, "Hearth to Rog'mar.", rogmarInn),
    B.withGuide("dungeon-krol-dok-stronghold", finish(95278, p.kromrosh,
      "Report to Krom'rosh to unlock his and Tran'gul's Krol'dok quests.")),
    dungeon("krol-dok-stronghold", B.with({ ifDone = 95278 },
      accept(94968, p.kromrosh, "Krom'rosh wants the Eye of Mugg from Krol'dok Stronghold."))),
    dungeon("krol-dok-stronghold", B.with({ ifDone = 95278 },
      accept(94972, p.trangul, "Tran'gul wants the Tome of Twilight from Nar'gurk in Krol'dok Stronghold."))),
    action("goto", p.clugfist, "Ride north to Bolder'ok."),
    finish(95433, p.clugfist, "Give Clugfist the executioner's mace."),
    finish(94734, gobam, "Give Gobam the Sweetberries and Riverweed."), accept(94737, gobam), finish(94737, jezap),
    accept(94965, jezap),
    ringFight(94965, "Snufflesnout", 44, "Back to the ring: Snufflesnout."),
    finish(94965, jezap), accept(95063, jezap),
    ringFight(95063, "Chub'chob", 45, "The last fight: Chub'chob, the Bloodmaster of Bolder'ok."),
    finish(95063, p.clugfist, "Tell Clugfist you are the new champion of the ring."),
  })
end

-- Alternate, 41-45: Powderfuse Port's errands, the murloc shore, Argo's sea monster and the Eastsea pirates.
do
  local p = place
  local fimbo = rg("Fimbo Greasemitz", 79.0, 54.2)
  local argo = rg("Argo Brinewhistle", 80.0, 52.5)
  local poster = rg("WANTED!", 78.5, 53.9)
  local hide = rg("Painted Hide", 72.3, 61.9)
  local bentcoin = rg("Captain Bentcoin", 91.3, 39.7)
  local haynes = rg("Captain Haynes", 91.2, 39.8)
  local murlocs = rg(nil, 72.4, 69.5)
  local islands = rg(nil, 73.6, 73.5)
  local crew = rg(nil, 82.0, 43.8)
  local raiders = rg(nil, 76.0, 32.0)

  need(95295, "I Know a Guy", 40, 36, nil, true)
  need(95118, "Saltwater Savages", 41, 36, nil, true)
  need(95121, "A Taste of the Sea", 40, 36, nil, true)
  need(95254, "WANTED: Trapclaw", 42, 36, nil, true)
  need(95120, "WANTED: Old Rot-Chum", 42, 36, nil, true)
  need(95260, "Terrors From the Deep", 42, 38, nil, true)
  need(95261, "It Takes Guts", 42, 38, 95260, true)
  need(95267, "The Monster Surfaces", 42, 38, 95261, true)
  need(95119, "Unfriendly Competition", 43, 38, nil, true)
  need(95122, "Unchecked Expansion", 44, 38, 95119, true)
  need(95123, "A Blast Ye Scurvy Dogs!", 44, 38, 95119, true)
  need(95165, "See Ya, Scallywags!", 44, 38, { 95122, 95123 }, true)
  need(95124, "Admiral Lamora", 45, 38, { 95122, 95123 }, true)
  need(95288, "Smuggler's Paradise", 43, 38, nil, true)
  need(95293, "Smuggler's Special", 42, 38, 95288, true)
  need(95294, "Smuggler's Bargain", 42, 38, 95293, true)

  alternate("riverglades-eastsea", "Riverglades: Powderfuse Port and the Eastsea Pirates", M.riverglades, 41, 45, {
    "https://bindonforever.com/zones/riverglades",
    "https://www.foreverdb.app/en/forever/zones/riverglades/quests",
    "https://warcraft.wiki.gg/wiki/Powderfuse_Port",
    "https://www.method.gg/wow-forever/all-travel-routes-in-wow-forever-boats-zeppelins",
  }, { "riverglades-bolderok", "shendralas-pylons" }, {
    action("goto", p.friz, "Travel to Powderfuse Port: take the barge from Steamwheedle Port in Tanaris, or fly to Rog'mar and ride east "
      .. "along the road."),
    B.optional(finish(95144, p.friz, "Deliver Fizzgrimble's crate from Gadgetzan.")),
    B.with({ ifDone = 93976 }, accept(95288, p.friz, "After The Goblin Trader, Friz wants her smuggled goods back from the Eastsea pirates.")),
    accept(95118, p.whizzbuzz, "Wharfmaster Whizzbuzz runs the docks. He wants the murlocs and the pirates gone."),
    accept(95119, p.whizzbuzz),
    accept(95121, fimbo, "Fimbo Greasemitz wants seafood for a new stew."),
    accept(95254, poster, "Read the wanted posters by the inn."), note(accept(95120, poster), "Old Rot-Chum is elite (level 42)."),
    targets(objective(95254, rg("Trapclaw", 84.4, 51.1), "Trapclaw, a huge red crab, walks the sea floor east of the port. "
      .. "Swim out and kill it under water for its pincer.",
      "Trapclaw's Pincer"), "Trapclaw"),
    finish(95254, fimbo),
    accept(95260, hide, "Ride south along the shore. Look at the painted hide lying on the beach."),
    action("goto", murlocs, "Go on south to the murloc camps along the Eastwind Shore."),
    along(targets(objective(95118, murlocs, "Kill Murloc Oracles and Warriors along the shore.", "8 Murloc Oracles", "8 Murloc Warriors"),
      "Murloc Oracle", "Murloc Warrior"), 95121),
    along(note(targets(objective(95121, rg(nil, 74.2, 67.2), "Loot eyes from the murlocs and meat from the Sand Crawlers on the beach.",
      "12 Saltwater Murloc Eyes", "6 Sand Crawler Meat"), "Sand Crawler", "Murloc Oracle", "Murloc Warrior"),
      "Sand Crawler spots on this beach need an in-game check."), 95118),
    note(targets(objective(95120, rg("Old Rot-Chum", 74.3, 73.4), "Old Rot-Chum swims among the murloc islands to the south. "
      .. "Kill it and take its harpoon as proof.", "Rot-Covered Harpoon"), "Old Rot-Chum"), "Elite, level 42."),
    action("goto", p.whizzbuzz, "Ride back north to Powderfuse Port."),
    finish(95118, p.whizzbuzz), finish(95120, p.whizzbuzz), finish(95121, fimbo),
    finish(95260, argo, "Argo Brinewhistle, a fisherman on the docks, knows the monster on the hide."), accept(95261, argo),
    action("goto", crew, "Ride north along the coast to the Eastsea crew's camps."),
    along(targets(objective(95119, crew, "Kill Eastsea Buccaneers and Musketeers along the shore.", "10 Eastsea Buccaneers",
      "10 Eastsea Musketeers"), "Eastsea Buccaneer", "Eastsea Musketeer"), 95288),
    B.with({ ifDone = 93976 }, along(objective(95288, crew, "Loot Smuggled Goods from the Eastsea pirates.", "8 Smuggled Goods"), 95119)),
    action("goto", p.whizzbuzz, "Go back to Powderfuse Port."),
    finish(95119, p.whizzbuzz), accept(95122, p.whizzbuzz), accept(95123, p.whizzbuzz),
    B.with({ ifDone = 93976 }, finish(95288, p.friz)), B.with({ ifDone = 95288 }, accept(95293, p.friz,
      "Friz has a special delivery for Captain Bentcoin at Windstead. You pass there with the charges later.")),
    B.with({ path = { { 81.35, 41.54 } } }, action("goto", raiders, "Take the path up the mountain north of the port and over it "
      .. "to the pirates who burned Windstead.")),
    along(targets(objective(95122, raiders, "Kill Eastsea Raiders and Bombardiers.", "8 Eastsea Raiders", "8 Eastsea Bombardiers"),
      "Eastsea Raider", "Eastsea Bombardier"), 95123),
    along(objective(95123, rg(nil, 79.5, 32.9), "Take Eastsea Powder Kegs around Windstead. Check the basement under the roofless house.",
      "5 Eastsea Powder Kegs"), 95122),
    targets(part(95261, 1, rg(nil, 69.0, 26.0), "If you still need entrails, hunt the paletusks or prowlers west of Windstead.",
      "15 Beast Entrails"), "Juvenile Paletusk", "Plains Prowler"),
    part(95261, 2, rg(nil, 76.8, 26.7), "Enter the ogre cave northwest of Windstead and pick Rotflesh Mushrooms inside.",
      "8 Rotflesh Mushrooms"),
    action("goto", p.whizzbuzz, "Ride south over the mountain path back to Powderfuse Port."),
    finish(95122, p.whizzbuzz), finish(95123, p.whizzbuzz), accept(95165, p.whizzbuzz), accept(95124, p.whizzbuzz),
    finish(95261, argo), accept(95267, argo),
    action("goto", bentcoin, "Ride north-east to the ruins of Windstead."),
    B.with({ ifDone = 95288 }, finish(95293, bentcoin, "Deliver the Friz Special to Captain Bentcoin on the top deck of the ship.")),
    B.with({ ifDone = 95293 }, accept(95294, haynes, "Captain Haynes, beside him on the top deck, has an offer for Friz.")),
    note(part(95165, 3, rg(nil, 91.1, 39.4), "One Eastsea boat lies off Windstead. Board it and plant a charge on the cannon ammunition on its middle deck.", "Third charge planted"),
      "Boat spots from a published Forever guide's route; the objective names are not published."),
    action("goto", rg(nil, 90.5, 29.8), "Ride north to the Eastsea ships and Admiral Lamora's camp."),
    along(note(part(95165, 2, rg(nil, 90.6, 29.6), "Plant a charge on the middle deck of the boat by Lamora's camp.", "Second charge planted"),
      "Boat spot from a published Forever guide's route."), 95124),
    note(targets(objective(95124, rg("Admiral Lamora", 90.5, 29.6), "Kill Admiral Lamora on the top deck of his ship and take his key. Open the Admiral's Treasure Chest on the bottom deck.",
      "Admiral Lamora", "Lamora's Loot"), "Admiral Lamora"), "Group size needed is not known; spots from a published Forever guide's route."),
    note(part(95165, 1, rg(nil, 88.3, 25.8), "The last boat lies farther north-west along the shore. Plant your last charge on its middle deck.", "First charge planted"),
      "Boat spot from a published Forever guide's route."),
    action("goto", p.whizzbuzz, "Ride back to Powderfuse Port."),
    finish(95165, p.whizzbuzz), finish(95124, p.whizzbuzz),
    B.with({ ifDone = 95293 }, finish(95294, p.friz)),
    B.with({ ifDone = 95294 }, B.optional(accept(95295, p.friz, "If you go to Stranglethorn next, Friz sends you to her contact in Booty Bay."))),
    action("goto", islands, "Ride south to the murloc islands where you found the painted hide."),
    note(withItem("Big Ball o' Bait", targets(objective(95267, rg("Monstrous Threshadon", 72.9, 73.6),
      "Throw the Big Ball o' Bait into the water by the fresh wreckage, then kill the sea monster and take its head.",
      "Sea Monster's Head"), "Monstrous Threshadon")), "Wreckage spot is not published."),
    action("goto", argo, "Ride back to Powderfuse Port."),
    finish(95267, argo),
  })
end

-- Alternate, 41-46: Shen'dralas from Shadowprey Village. The pylon and temple quests are for both
-- factions; the centaur lines need Gelkis or Magram standing from Desolace and are left out.
do
  local sh = on.shendralas
  local mordent = sh("Mordent Evenshade", 35.2, 46.6)
  local biraxas = sh("Historian Biraxas", 46.0, 78.2)
  local kirandis = sh("Magister Kirandis", 47.4, 76.5)
  local liranne = sh("Liranne", 47.5, 65.6)
  local kogthug = sh("Kog'thug the Brave", 72.7, 31.2)
  local pylon = sh("Shen'dralar Pylon", 43.6, 34.3)
  -- Unstable Mana Rifts (Zygor's Forever map markers): crystals for 96018, the heart for 99258.
  local rifts = { { 37.6, 45.8 }, { 38.0, 52.2 }, { 45.2, 38.0 }, { 48.6, 43.0 }, { 50.4, 36.4 }, { 53.4, 51.2 } }

  need(92914, "Strange Pylons", 43, 35, nil, true)
  need(96010, "Fragments of the Pylons", 41, 35, 92914, true)
  need(96018, "Powering the Pylons", 43, 35, 96010, true)
  need(93016, "A Brief History Lesson", 43, 35, 96018, true)
  need(93394, "Meeting the Magister", 43, 35, 93016, true)
  need(99257, "A Heart of Crystal", 43, 35, nil, true)
  need(99258, "Mana Mania", 43, 35, 99257, true)
  fromItem(93568, 259461, "Partially Digested Collar", 45, 35)
  fromItem(93574, 259893, "Corpsefeeder's Carapace", 45, 35)
  fromItem(93644, 260347, "Tattered Journal", 45, 35)

  local steps = {
    taxi("fly", on.desolace(nil, 21.6, 74.0), "Shadowprey Village, Desolace", "Fly to Shadowprey Village in Desolace."),
    note(action("goto", on.desolace(nil, 58.6, 88.8), "Ride east across southern Desolace to the Valley of Bones, then south "
      .. "into Shen'dralas."), "The road south from the Valley of Bones is from zone notes; check it in game."),
    accept(92914, pylon, "Examine the strange pylon in the Valley of Bones once its mana elementals are dead."),
    part(92914, 1, pylon, "Look over the western pylon you just touched.", "Western pylon found"),
    B.with({ path = { { 46.9, 61.0 } } }, part(92914, 3, sh(nil, 47.4, 77.9),
      "Ride south to the temple, climb the stairs and find the pylon inside it.", "Temple pylon found")),
    note(accept(99257, biraxas, "Historian Biraxas works upstairs inside the temple. He wants a crystal heart from a pylon guard."),
      "His text mentions an earlier errand; check that he offers this on your first visit."),
    part(92914, 2, sh(nil, 73.0, 23.3), "Cross the valley to the eastern pylon on the north-east ridge.", "Eastern pylon found"),
    targets(objective(99257, sh(nil, 73.5, 23.0), "Kill Decrepit Pylon Protectors at the pylon until a crystal heart drops. "
      .. "The western pylon has them too.", "Depleted Crystal Heart"), "Decrepit Pylon Protector"),
    withItem(259893, accept(93574, nil, "If Corpsefeeder dropped its carapace, read it.")),
    finish(93574, kogthug, "Kog'thug the Brave, a quilboar chief at Bristleback Retreat, wants the carapace."),
    withItem(260347, accept(93644, nil, "If an outcast necromancer dropped a tattered journal, read it.")),
    finish(92914, mordent, "Mordent Evenshade camps at Evenshade's Overlook, up on the cliff north-west of the temple."),
    accept(96010, mordent),
    action("goto", on.desolace(nil, 58.6, 88.8), "Ride north out of Shen'dralas through the Valley of Bones into Desolace.", { skipOn = M.desolace }),
    part(96010, 1, on.desolace("Pylon Shard", 68.1, 78.9),
      "Ride north-east to the Magram village and take the Pylon Fragment from the shard there. The centaurs attack on sight.",
      "Pylon Fragment"),
    part(96010, 2, on.desolace("Pylon Shard", 36.3, 85.6), "Ride west to the Gelkis village and take the Pylon Shard from the shard there.",
      "Pylon Shard"),
    finish(96010, mordent), finish(93644, mordent), accept(96018, mordent),
    B.with({ path = { { 46.9, 61.0 } } }, part(96018, 1, sh("Mana Sieve", 46.2, 78.0),
      "Borrow the Mana Sieve upstairs inside the temple.", "Mana Sieve")),
    finish(99257, biraxas), accept(99258, biraxas),
    B.with({ points = rifts, nearest = true }, action("collect", sh(nil, 45.2, 54.7),
      "Unstable Mana Rifts in the valley north of the temple give off blue orbs. Walk into them until you hold 8 Coalesced Mana Crystals.",
      { item = 255667, count = 8, quest = 96018 })),
    B.with({ points = rifts, nearest = true }, objective(99258, sh(nil, 45.2, 54.7),
      "Throw the crystal heart into an Unstable Mana Rift and kill the Nascent Pylon Protector that forms.",
      "Nascent Pylon Protector slain")),
    withItem(271882, part(96018, 2, sh(nil, 44.1, 35.7), "Use the Pile of Pylon Parts on the western pylon.", "Western pylon repaired")),
    withItem(271882, part(96018, 3, sh(nil, 73.0, 23.0), "Repair the eastern pylon the same way.", "Eastern pylon repaired")),
    finish(96018, mordent), accept(93016, mordent),
    finish(93016, mordent, "Listen to Mordent's story of the crystals."),
    accept(93394, mordent),
    withItem(259461, accept(93568, nil, "If a prowler coughed up a partially digested collar, read it.")),
    finish(93568, liranne, "Liranne waits in the gardens north of the temple, up the stairs."),
    finish(93394, kirandis, "Magister Kirandis waits deep inside the temple."),
    finish(99258, biraxas, "Historian Biraxas is upstairs in the temple."),
  }
  -- Vindael's blade and Mithera's gardens: the same steps as the Alliance chapter (QuestData4050.lua).
  for _, step in ipairs(B.shendralasTemple()) do steps[#steps + 1] = step end
  alternate("shendralas-pylons", "Shen'dralas: The Pylons and the Temple", M.shendralas, 41, 46, {
    "https://bindonforever.com/zones/shendralas",
    "https://www.foreverdb.app/en/forever/zones/shen-dralas/quests",
    "https://warcraft.wiki.gg/wiki/Shen'dralas",
    "https://foreverdb.net/quest/93450",
  }, nil, steps)
end

-- Krol'dok Stronghold for the Horde: Krom'rosh, Tran'gul and Da'grosh send you in; a moulding that
-- drops inside becomes a key at Kreza Darkthorn's forge.
do
  local name = "Krol'dok Stronghold"
  local p = place

  fromItem(94973, 267137, "Krol'dok Moulding", 41, 38)
  need(94974, "Key Ingredients", 41, 38, 94973, true)

  local steps = {}
  local function add(phase, list)
    for _, step in ipairs(list) do
      step.phase, step.optional, step.dungeon = phase, nil, nil
      steps[#steps + 1] = step
    end
  end
  add("prepare", { B.skipOnceDone(action("note", nil,
    "If Clugfist has no quests for you, finish the Rog'mar and Sunnyglade story in the Riverglades guides first.",
    { name = "Rog'mar and Sunnyglade" }), 95420) })
  local leadIn = { [95424] = true, [95425] = true, [95428] = true, [94744] = true,
    [94745] = true, [94748] = true, [95431] = true, [94768] = true, [95278] = true,
    [94975] = true, [94968] = true, [94972] = true }
  for _, section in ipairs(route.sections) do
    if section.id == "riverglades-bolderok" then
      for _, step in ipairs(section.steps) do
        if leadIn[step.quest] then
          local copy = {}
          for key, value in pairs(step) do copy[key] = value end
          copy.also, copy.guide = nil, nil
          add("prepare", { copy })
        end
      end
    end
  end
  add("prepare", {
    action("dungeon", rg("Krol'dok Stronghold entrance", 37.5, 37.3),
      "Go to the ogre fortress west of Sunnyglade. Use the cave west of the closed gates.", { name = name }),
  })
  add("inside", {
    objective(94975, nil, "Take ears from the Twilight's Hammer cultists all through the stronghold.", "15 Cultist Ears"),
    action("collect", nil, "After Handler Ashka, find Tunk at the forge and loot the Krol'dok Moulding.",
      { item = 267137, count = 1, name = "Krol'dok Moulding", unlessDone = 94973 }),
    withItem(267137, accept(94973, nil, "Use the Krol'dok Moulding from Tunk to start its quest.")),
    objective(94972, nil, "Kill Nar'gurk and loot the Tome of Twilight.", "Tome of Twilight"),
    objective(94968, nil, "Climb to the top and kill Overseer Mugg for his eye.", "Eye of Mugg"),
  })
  add("after", {
    finish(94975, p.dagrosh, "Leave the dungeon and give Da'grosh the ears."),
    action("goto", p.kromrosh, "Ride east to Rog'mar."),
    finish(94968, p.kromrosh), finish(94972, p.trangul),
    finish(94973, p.kreza, "Show the moulding to Kreza Darkthorn at the forge."),
    accept(94974, p.kreza, "She can cast a key from it if you bring 4 Thick Leather and 12 Iron Bars."),
    action("collect", p.kreza, "Bring 4 Thick Leather and 12 Iron Bars. Gather them with Skinning and Mining or buy them at an Auction House.",
      { items = { { 4304, 4 }, { 3575, 12 } }, name = "Thick Leather and Iron Bars", ifOnQuest = 94974 }),
    finish(94974, p.kreza, "Hand over the leather and bars for the Krol'dok Compound Key."),
  })

  route.sections[#route.sections + 1] = {
    id = "dungeon-krol-dok-stronghold", title = name, zone = M.riverglades, levels = { 40, 45 },
    instanceID = 3039, instance = name, side = true, category = "dungeon", verified = false,
    bosses = H.bosses("dungeon-krol-dok-stronghold"),
    sources = {
      "https://www.foreverdb.app/en/forever/dungeons-raids/krol-dok-stronghold/quests",
      "https://bindonforever.com/dungeons/kroldok-stronghold",
      "https://www.warcrafttavern.com/forever/guides/kroldok-stronghold/",
      "https://bindonforever.com/quest/94968",
      "https://bindonforever.com/quest/94972",
      "https://bindonforever.com/quest/94975",
      "https://bindonforever.com/quest/94973",
      "https://bindonforever.com/quest/94974",
    },
    steps = steps,
  }
end

-- Links between the Horde 30-60 files (loaded last of the band files, so every section exists):
-- where each band's last chapters lead on, and where the main route offers the Forever-zone
-- alternates and they hand back.
do
  local byId = {}
  for _, section in ipairs(LevelingCodexQuests.HORDE.sections) do byId[section.id] = section end
  local function offer(id, ...)
    local section = assert(byId[id], "Horde 30-60 links: no section " .. id)
    section.suggest = section.suggest or {}
    for _, other in ipairs({ ... }) do
      assert(byId[other], "Horde 30-60 links: no section " .. other)
      local seen = false
      for _, have in ipairs(section.suggest) do seen = seen or have == other end
      if not seen then section.suggest[#section.suggest + 1] = other end
    end
  end
  -- 30-40 into 40-50, and the Riverglades from the late 30s.
  offer("stv-35", "riverglades-rogmar")
  offer("dustwallow-37", "riverglades-rogmar")
  offer("arathi-38", "riverglades-rogmar")
  offer("badlands-39", "stv-40", "dustwallow-40", "riverglades-rogmar")
  offer("badlands-37", "stv-40")
  -- 40-50: the later Riverglades and Shen'dralas.
  offer("stv-40", "riverglades-bolderok")
  offer("swamp-41", "riverglades-bolderok", "riverglades-eastsea")
  offer("desolace-41", "shendralas-pylons")
  offer("tanaris-41", "riverglades-eastsea", "shendralas-pylons")
  offer("feralas-43", "shendralas-pylons")
  offer("riverglades-rogmar", "stv-40", "swamp-41", "tanaris-41", "feralas-43")
  offer("riverglades-bolderok", "feralas-43", "stv-44", "swamp-45", "tanaris-46")
  offer("riverglades-eastsea", "feralas-43", "stv-44", "swamp-45")
  offer("shendralas-pylons", "feralas-43", "stv-44", "swamp-45", "tanaris-46")
  -- 40-50 into 50-60.
  offer("feralas-49", "blasted-50", "searing-alt", "ungoro-alt", "azshara-alt")
  offer("searing-45", "blasted-50", "searing-alt")
  offer("blasted-47", "blasted-50")
  offer("ungoro-48", "blasted-50", "ungoro-alt")
  -- Tan'jani's breadcrumb from Rog'mar is handed in at Camp Mojache (shown only while you carry it).
  B.hordeInline("feralas-43", "accept", 3121, {
    B.optional(B.finish(95033, B.on.feralas("Witch Doctor Uzer'i", 74.42, 43.36),
      "If you carried Tan'jani's message from the Riverglades, give it to Witch Doctor Uzer'i.")),
  })
end
