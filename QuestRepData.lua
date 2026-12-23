-- Reputation guides for both factions: one special guide per faction you can earn standing with
-- outside a raid. Each ends with a `rep` step (done once your standing reaches it); quests a guide
-- repeats are `repeatable` and stop with `untilStanding`. Sources and choices:
-- tools/audits/2026-12-05-reputation-guides.md. Quest, NPC and spawn facts are from the quest
-- database (Forever); the wording is our own.
local B = LevelingCodexQuests.build
local M = B.maps
local at, q, action = B.at, B.q, B.action

local HATED, HOSTILE, UNFRIENDLY, NEUTRAL, FRIENDLY, HONORED, REVERED, EXALTED = 1, 2, 3, 4, 5, 6, 7, 8
local WORDS = { "Hated", "Hostile", "Unfriendly", "Neutral", "Friendly", "Honored", "Revered", "Exalted" }

local felwood, winterspring, silithus, searing, feralas = M.felwood, M.winterspring, M.silithus, M.searing, M.feralas
local stv, desolace, arathi, alterac, wpl = M.stv, M.desolace, M.arathi, M.alterac, M.wpl
local stormwind, ironforge, darnassus = 1453, 1455, 1457
local orgrimmar, thunderBluff, undercity, tirisfal = 1454, 1456, 1458, 1420

-- Quests (quest database: level, required level, prerequisite).
q(8460, "Timbermaw Ally", 48, 45, nil, true)
q(8462, "Speak to Nafien", 55, 45, 8460, true)
q(8461, "Deadwood of the North", 55, 45, nil, true)
q(8465, "Speak to Salfa", 55, 45, 8461, true)
q(8464, "Winterfall Activity", 58, 45, nil, true)
q(8318, "Secret Communication", 60, 57, nil, true)
q(8319, "Encrypted Twilight Texts", 60, 57, 8318, true)
q(7723, "Curse These Fat Fingers", 49, 45, nil, true)
q(7724, "Fiery Menace!", 49, 45, nil, true)
q(7727, "Incendosaurs? Whateverosaur is More Like It", 49, 45, nil, true)
q(7722, "What the Flux?", 50, 45, nil, true)
q(7728, "STOLEN: Smithing Tuyere and Lookout's Spyglass", 48, 45, nil, true)
q(7729, "JOB OPPORTUNITY: Culling the Competition", 48, 45, nil, true)
q(7003, "Zapped Giants", 48, 45, nil, true)
q(7725, "Again With the Zapped Giants", 55, 45, 7003, true)
q(1036, "Avast Ye, Scallywag", 60, 55, nil, true)
q(4621, "Avast Ye, Admiral!", 60, 55, 1036, true)
q(5401, "Argent Dawn Commission", 55, 50, nil, true)
q(4970, "Frostsaber Provisions", 60, 58, nil, true)
q(5201, "Winterfall Intrusion", 60, 58, nil, true)
q(5981, "Rampaging Giants", 60, 58, nil, true)
q(1382, "Strange Alliance", 35, 30, nil, true)
q(1385, "Brutal Politics", 35, 30, nil, true)
q(1368, "Gelkis Alliance", 33, 30, nil, true)
q(1367, "Magram Alliance", 33, 30, nil, true)

-- A step that brings you to `standing` (value = reputation into it) with a faction.
local function rep(faction, name, standing, place, text, extra)
  local step = action("rep", place, text, extra)
  step.faction, step.factionName, step.standing = faction, name, standing
  step.name = WORDS[standing] .. (extra and extra.value and " " .. extra.value or "") .. " with " .. name
  return step
end

-- A step that stops once your standing with the faction reaches `standing` (+ value).
local function upTo(step, faction, name, standing, value)
  step.faction, step.factionName, step.untilStanding, step.untilValue = faction, name, standing, value
  return step
end

-- A quest the NPC offers again and again: kept until the faction reaches `standing`.
local function again(step, faction, name, standing, value)
  step.repeatable = true
  return upTo(step, faction, name, standing, value)
end

local function guide(route, section)
  section.side, section.category, section.verified = true, "special", false
  route.sections[#route.sections + 1] = section
end

-- One guide per faction for both routes; `build(faction)` returns the section ("ALLIANCE"/"HORDE").
local guides = {}
local function both(build) guides[#guides + 1] = build end

-- Timbermaw Hold ------------------------------------------------------------------------------
both(function()
  local TM, name = 576, "Timbermaw Hold"
  local grazle = at("Grazle", 50.9, 85.0, felwood)
  local nafien = at("Nafien", 64.8, 8.1, felwood)
  local salfa = at("Salfa", 27.7, 34.5, winterspring)
  local tunnel = { { 65.1, 8.0, felwood }, { 68.4, 5.8, felwood } }
  local village = at(nil, 67.3, 36.4, winterspring)
  return { id = "rep-timbermaw", title = name, zone = felwood, levels = { 47, 60 }, rep = TM,
    reward = "Timbermaw Hold friendship, then Exalted",
    sources = { "https://www.wowhead.com/classic/guide/timbermaw-hold-reputation" },
    steps = {
      B.accept(8460, grazle, "Grazle keeps a small camp by the road in southern Felwood. Take his request to thin out the Deadwood furbolgs."),
      B.objectiveAt(8460, at(nil, 48.3, 91.0, felwood), "Deadwood Village is just south of Grazle: kill six each of the warriors, pathfinders and gardeners. Keep any Deadwood Headdress Feathers.",
        "Deadwood Warrior", "Deadwood Pathfinder", "Deadwood Gardener"),
      B.finish(8460, grazle),
      B.accept(8462, grazle, "Grazle sends you north to Nafien."),
      B.finish(8462, nafien, "Ride to the far north of Felwood. Nafien waits at the foot of the path up to Timbermaw Hold."),
      B.accept(8461, nafien, "Nafien wants the Deadwood camp next to him cleared too."),
      B.objectiveAt(8461, at(nil, 62.1, 8.0, felwood), "The northern Deadwood camp sits just west of Nafien: six den watchers, six avengers and six shamans.",
        "Deadwood Den Watcher", "Deadwood Avenger", "Deadwood Shaman"),
      rep(TM, name, UNFRIENDLY, at(nil, 62.1, 8.0, felwood), "Until the Timbermaw stop attacking you on sight, keep killing Deadwood furbolgs here: the tunnel guards turn friendly once you are Unfriendly."),
      B.finish(8461, nafien),
      B.accept(8465, nafien, "Nafien asks you to carry word to Salfa on the Winterspring side."),
      B.with({ path = tunnel }, B.finish(8465, salfa, "Walk up into Timbermaw Hold and follow the tunnel to the Winterspring exit. Salfa stands just outside it.")),
      B.accept(8464, salfa, "Salfa needs the Winterfall furbolgs pushed back."),
      B.objectiveAt(8464, village, "Winterfall Village lies east of Everlook: eight shamans, eight den watchers and eight ursas. Keep the Winterfall Spirit Beads they drop.",
        "Winterfall Shaman", "Winterfall Den Watcher", "Winterfall Ursa"),
      B.finish(8464, salfa),
      rep(TM, name, REVERED, village, "Kill Winterfall and Deadwood furbolgs until Revered: every kill counts until then. Hand Deadwood Headdress Feathers to Grazle or Nafien and a Deadwood Ritual Totem (a drop) to Kernda, just above Nafien, for extra standing."),
      rep(TM, name, EXALTED, salfa, "From Revered only hand-ins count. Bring Winterfall Spirit Beads to Salfa (five at a time) and feathers to Grazle or Nafien until Exalted.",
        { item = 21383, itemName = "Winterfall Spirit Beads", per = { 5, 50 } }),
    },
  }
end)

-- Cenarion Circle -----------------------------------------------------------------------------
both(function()
  local CC, name = 609, "Cenarion Circle"
  local bor = at("Bor Wildmane", 48.6, 37.8, silithus)
  local camps = { { 26.4, 34.7 }, { 38.6, 44.6 }, { 18.2, 84.2 } }
  return { id = "rep-cenarion-circle", title = name, zone = silithus, levels = { 55, 60 }, rep = CC,
    reward = "Cenarion Circle standing up to Exalted",
    sources = { "https://www.wowhead.com/classic/guide/cenarion-circle-reputation" },
    steps = {
      rep(CC, name, HONORED, at(nil, 26.4, 34.7, silithus), "Fight the Twilight's Hammer cultists at their camps in Silithus: every kill counts until Honored. Keep the Encrypted Twilight Texts they drop.",
        { points = camps, nearest = true }),
      B.accept(8318, bor, "In Cenarion Hold, Bor Wildmane takes the cultists' coded texts."),
      B.objectiveAt(8318, at(nil, 26.4, 34.7, silithus), "Collect ten Encrypted Twilight Texts from the cultists.", "Encrypted Twilight Text"),
      B.finish(8318, bor),
      rep(CC, name, EXALTED, bor, "Keep bringing Bor Wildmane ten Encrypted Twilight Texts at a time. The quests in Cenarion Hold and the Ahn'Qiraj dungeons add standing too.",
        { item = 20404, itemName = "Encrypted Twilight Texts", per = { 10, 250 }, points = camps, nearest = true }),
    },
  }
end)

-- Thorium Brotherhood -------------------------------------------------------------------------
both(function()
  local TB, name = 59, "Thorium Brotherhood"
  local hansel = at("Hansel Heavyhands", 38.6, 27.8, searing)
  local burninate = at("Master Smith Burninate", 38.8, 28.5, searing)
  local scrange = at("Taskmaster Scrange", 39.0, 27.5, searing)
  local board = at("Wanted Board", 37.6, 26.5, searing)
  local slagPit = { { 49.3, 43.7, searing }, { 49.6, 45.5, searing } }
  return { id = "rep-thorium", title = name, zone = searing, levels = { 45, 60 }, rep = TB,
    reward = "Thorium Brotherhood recipes from Lokhtos",
    sources = { "https://www.wowhead.com/classic/guide/thorium-brotherhood-reputation" },
    steps = {
      B.accept(7723, hansel, "Thorium Point sits on the cliff in the north of the Searing Gorge. Hansel Heavyhands has three jobs."),
      B.accept(7724, hansel),
      B.accept(7727, hansel),
      B.accept(7722, burninate, "Master Smith Burninate lost some plans."),
      B.accept(7728, board, "Read the board by the forge for two more jobs."),
      B.accept(7729, board),
      B.objectiveAt(7729, at(nil, 44.6, 35.5, searing), "Kill fifteen Dark Iron taskmasters and fifteen slavers around the Cauldron.", "Dark Iron Taskmaster", "Dark Iron Slaver"),
      B.objectiveAt(7723, at(nil, 36.0, 45.3, searing), "Heavy War Golems walk the ground around the Cauldron: twenty of them.", "Heavy War Golem"),
      B.objectivePart(7728, 1, at(nil, 39.9, 50.1, searing), "Dark Iron Steamsmiths carry the Smithing Tuyere.", "Smithing Tuyere"),
      B.objectivePart(7728, 2, at(nil, 52.1, 58.0, searing), "Dark Iron Lookouts on the ramps around the Cauldron's south side carry the spyglass.",
        "Lookout's Spyglass"),
      B.objectiveAt(7724, at(nil, 28.0, 53.3, searing), "Greater Lava Spiders crawl the western plateaus: twenty of them.", "Greater Lava Spider"),
      B.with({ path = slagPit }, B.objectiveAt(7722, at(nil, 40.4, 35.7, searing), "Go down into the Slag Pit and cross the bridge inside. Kill Overseer Maltorius, an elite, and take the Secret Plans from the table beside him.", "Secret Plans: Fiery Flux")),
      B.objectiveAt(7727, at(nil, 46.5, 23.7, searing), "Incendosaurs swim in the lava pools of the Slag Pit: twenty of them. Keep their Incendosaur Scales.", "Incendosaur"),
      B.finish(7723, hansel),
      B.finish(7724, hansel),
      B.finish(7727, hansel),
      B.finish(7728, scrange),
      B.finish(7729, scrange),
      B.finish(7722, burninate),
      rep(TB, name, FRIENDLY, burninate, "Burninate takes trade goods until Friendly: Incendosaur Scales (2), Heavy Leather (10), Iron Bars (4), Kingsblood (4) or Coal (bought from him). Each hand-in is worth 25 standing."),
      rep(TB, name, HONORED, burninate, "Up to Honored he only takes Dark Iron Residue (4 a time), which drops from the Dark Iron dwarves inside Blackrock Depths.",
        { item = 18945, itemName = "Dark Iron Residue", per = { 4, 25 } }),
      rep(TB, name, EXALTED, burninate, "From Honored, Lokhtos Darkbargainer in Blackrock Depths takes Dark Iron Ore (10 a time) and the Molten Core's Fiery Cores, Lava Cores, Core Leather and Blood of the Mountain."),
    },
  }
end)

-- Steamwheedle Cartel -------------------------------------------------------------------------
both(function()
  local SW, name = 369, "Gadgetzan"
  local zorbin = at("Zorbin Fandazzle", 44.8, 43.4, feralas)
  local giants = at(nil, 44.2, 52.9, feralas)
  local giantSpots = { { 44.2, 52.9 }, { 45.5, 55.9 }, { 36.4, 35.3 } }
  return { id = "rep-steamwheedle", title = "Steamwheedle Cartel", zone = feralas, levels = { 45, 60 }, rep = SW,
    reward = "Standing with all four goblin towns",
    sources = { "https://www.wowhead.com/classic/guide/steamwheedle-cartel-reputation" },
    steps = {
      B.accept(7003, zorbin, "Zorbin Fandazzle works on the dock of the Forgotten Coast in Feralas. His Ultra-Shrinker is the fastest Steamwheedle standing there is: every turn-in counts for Booty Bay, Everlook, Gadgetzan and Ratchet at once."),
      B.withItem(18904, B.objectiveAt(7003, giants, "Shrink the sea giants along the coast with Zorbin's Ultra-Shrinker, then kill the small version for its Miniaturization Residue. If you lose the shrinker, abandon the quest and take it again.",
        "Miniaturization Residue")),
      B.finish(7003, zorbin),
      again(B.accept(7725, zorbin, "Zorbin now takes ten residues a time."), SW, name, EXALTED),
      again(B.withItem(18904, B.objectiveAt(7725, giants, "Ten Miniaturization Residues from shrunk giants. Hand them in and take the quest again.", "Miniaturization Residue")), SW, name, EXALTED),
      again(B.finish(7725, zorbin), SW, name, EXALTED),
      rep(SW, name, EXALTED, zorbin, "Keep zapping giants until Exalted. Killing Southsea and Bloodsail pirates and Wastewander bandits helps on the way.",
        { points = giantSpots, nearest = true }),
    },
  }
end)

-- Bloodsail Buccaneers ------------------------------------------------------------------------
both(function()
  local BS, name = 87, "Bloodsail Buccaneers"
  local bay = at(nil, 27.7, 76.0, stv)
  local duncan = at("\"Pretty Boy\" Duncan", 27.4, 69.4, stv)
  local firallon = at("Fleet Master Firallon", 30.6, 90.6, stv)
  return { id = "rep-bloodsail", title = name, zone = stv, levels = { 55, 60 }, rep = BS,
    reward = "The pirates' trust, and a pirate hat",
    sources = { "https://www.wowhead.com/classic/guide/bloodsail-buccaneers-reputation" },
    steps = {
      action("note", nil, "Siding with the pirates makes Booty Bay and the other goblin towns hate you: their guards attack, and their flight masters, vendors and auction house won't serve you until you win them back. Do it at level 60 if at all."),
      rep(21, "Booty Bay", HATED, bay, "Turn on Booty Bay: kill the Booty Bay Bruisers around town. Bring a friend; they hit hard and come in numbers."),
      rep(BS, name, FRIENDLY, bay, "Keep killing Bruisers until the Bloodsail count you as friends."),
      B.accept(1036, duncan, "\"Pretty Boy\" Duncan waits at the pirate camp north of Booty Bay."),
      B.finish(1036, firallon, "Fleet Master Firallon is on the pirate ship moored south of Booty Bay."),
      B.accept(4621, firallon, "Firallon wants two goblins gone."),
      B.objectiveAt(4621, at(nil, 27.2, 76.9, stv), "Baron Revilgaz and Fleet Master Seahorn stand at the top of the Booty Bay inn. They are level 60 elites: bring a group.",
        "Baron Revilgaz", "Fleet Master Seahorn"),
      B.finish(4621, firallon),
    },
  }
end)

-- Ravenholdt ----------------------------------------------------------------------------------
both(function()
  local RH, name = 349, "Ravenholdt"
  local fahrad = at("Fahrad", 84.5, 80.3, alterac)
  return { id = "rep-ravenholdt", title = name, zone = arathi, levels = { 30, 60 }, rep = RH,
    reward = "Ravenholdt standing (rogues first)",
    sources = { "https://www.wowhead.com/classic/guide/ravenholdt-reputation" },
    steps = {
      rep(RH, name, HONORED, at(nil, 27.7, 63.8, arathi), "Kill Syndicate members: Stromgarde's Syndicate in Arathi and their camps in Alterac and Hillsbrad. Kills count until 11,999 into Honored.",
        { value = 11999, points = { { 27.7, 63.8 }, { 31.8, 27.4 } }, nearest = true }),
      rep(RH, name, EXALTED, fahrad, "From there only Heavy Junkboxes count: rogues pick them from the pockets of level 50-60 humanoids. Fahrad in Ravenholdt Manor takes five at a time. Non-rogues can buy them from rogues.",
        { item = 16885, itemName = "Heavy Junkboxes", per = { 5, 75 } }),
    },
  }
end)

-- Argent Dawn ---------------------------------------------------------------------------------
both(function(faction)
  local AD, name = 529, "Argent Dawn"
  local officer = faction == "HORDE" and at("Argent Officer Garush", 83.2, 68.5, tirisfal)
    or at("Argent Officer Pureheart", 43.0, 83.5, wpl)
  local undead = { { 45.0, 66.4 }, { 37.5, 56.0 }, { 63.6, 58.0 } }
  return { id = "rep-argent-dawn", title = name, zone = wpl, levels = { 50, 60 }, rep = AD,
    reward = "Argent Dawn standing up to Exalted",
    sources = { "https://www.wowhead.com/classic/guide/argent-dawn-reputation" },
    steps = {
      B.accept(5401, officer, faction == "HORDE" and "Argent Officer Garush stands at the Bulwark on the Tirisfal side of the Plaguelands. Take the Argent Dawn Commission and wear it in a trinket slot: Scourgestones only drop while you wear it."
        or "Argent Officer Pureheart stands at Chillwind Camp in the Western Plaguelands. Take the Argent Dawn Commission and wear it in a trinket slot: Scourgestones only drop while you wear it."),
      B.finish(5401, officer),
      rep(AD, name, HONORED, at(nil, 45.0, 66.4, wpl), "Kill the Scourge in the Plaguelands (Andorhal, the farms and Gahrron's Withering): kills count until Honored. Keep the Minion's and Invader's Scourgestones.",
        { points = undead, nearest = true }),
      rep(AD, name, REVERED, officer, "Hand Scourgestones to the officer for Valor Tokens and standing. Kills keep counting to the end of Honored."),
      rep(AD, name, EXALTED, officer, "From Revered, Scourgestones, Stratholme and Scholomance (the bosses and the Corruptor's Scourgestones) and the Plaguelands quests bring you to Exalted."),
    },
  }
end)

-- The centaur clans of Desolace ---------------------------------------------------------------
for _, clan in ipairs({ "gelkis", "magram" }) do
  both(function(faction)
    local gelkis = clan == "gelkis"
    local id, name = gelkis and 92 or 93, gelkis and "Gelkis Clan Centaur" or "Magram Clan Centaur"
    local horde = faction == "HORDE"
    local quest = gelkis and (horde and 1368 or 1382) or (horde and 1367 or 1385)
    local giver = horde and at("Gurda Wildmane", 56.3, 59.7, desolace) or at("Captain Pentigast", 66.7, 10.9, desolace)
    local leader = gelkis and at("Uthek the Wise", 36.2, 79.2, desolace) or at("Warug", 75.0, 68.2, desolace)
    local foes = gelkis and at(nil, 70.0, 75.0, desolace) or at(nil, 37.0, 85.0, desolace)
    local other = gelkis and "Magram" or "Gelkis"
    return { id = "rep-" .. clan, title = name, zone = desolace, levels = { 30, 45 }, rep = id,
      reward = (gelkis and "Gelkis" or "Magram") .. " standing, up to Revered",
      sources = { "https://www.wowhead.com/classic/guide/desolace-centaur-reputation" },
      steps = {
        action("note", nil, "Pick one clan: every kill for this one costs you standing with the " .. other .. ", and both stop at Revered."),
        B.accept(quest, giver, horde and "Gurda Wildmane at Shadowprey's road camp asks you to choose a side among the centaur." or "Captain Pentigast at Nijel's Point asks you to choose a side among the centaur."),
        rep(id, name, FRIENDLY, foes, "Kill the " .. other .. " centaur in their village until the " .. (gelkis and "Gelkis" or "Magram") .. " count you as friends."),
        B.finish(quest, leader, (gelkis and "Uthek the Wise waits in the Gelkis village in the south of Desolace." or "Warug waits in the Magram village in the east of Desolace.")),
        rep(id, name, REVERED, foes, "Keep killing the " .. other .. " until Revered, the most either clan gives."),
      },
    }
  end)
end

-- Wintersaber Trainers (Alliance) -------------------------------------------------------------
local wintersaber = function(faction)
  if faction ~= "ALLIANCE" then return end
  local WT, name = 589, "Wintersaber Trainers"
  local rivern = at("Rivern Frostwind", 49.9, 9.8, winterspring)
  local meat = at(nil, 58.1, 19.8, winterspring)
  local furbolgs = at(nil, 67.5, 37.5, winterspring)
  local giants = at(nil, 62.0, 68.5, winterspring)
  return { id = "rep-wintersaber", title = name, zone = winterspring, levels = { 58, 60 }, rep = WT,
    reward = "Reins of the Winterspring Frostsaber at Exalted",
    sources = { "https://www.wowhead.com/classic/guide/wintersaber-trainers-reputation" },
    steps = {
      again(B.accept(4970, rivern, "Rivern Frostwind trains frostsabers on the ledge at Frostsaber Rock, in the far north of Winterspring. A long grind: only these quests give standing."), WT, name, NEUTRAL, 1500),
      again(B.objectiveAt(4970, meat, "Shardtooth bears and Chillwind chimaeras around Frostwhisper Gorge: five meat of each.", "Shardtooth Meat", "Chillwind Meat"), WT, name, NEUTRAL, 1500),
      again(B.finish(4970, rivern, "Hand in the meat and take the quest again until 1,500 into Neutral."), WT, name, NEUTRAL, 1500),
      again(B.accept(5201, rivern, "Now Rivern wants the Winterfall furbolgs culled."), WT, name, EXALTED),
      again(B.accept(5981, rivern, "Take the giant hunt here as well."), WT, name, EXALTED),
      again(B.objectiveAt(5201, furbolgs, "Winterfall Village, east of Everlook: five shamans and five ursas.", "Winterfall Shaman", "Winterfall Ursa"), WT, name, EXALTED),
      again(B.objectiveAt(5981, giants, "Frostmaul giants and preservers in the southern canyon: four of each. The way down starts at 58.9, 63.7.", "Frostmaul Giant", "Frostmaul Preserver"), WT, name, EXALTED),
      again(B.finish(5201, rivern), WT, name, EXALTED),
      again(B.finish(5981, rivern), WT, name, EXALTED),
      rep(WT, name, EXALTED, rivern, "Repeat both quests until Exalted, then buy the Reins of the Winterspring Frostsaber from Rivern."),
    },
  }
end
guides[#guides + 1] = wintersaber

-- The capitals: cloth donations ---------------------------------------------------------------
local CAPITALS = {
  ALLIANCE = {
    { "stormwind", 72, "Stormwind City", at("Clavicus Knavingham", 53.9, 81.7, stormwind), { 7791, 7793, 7794, 7795 }, "in the Mage Quarter" },
    { "ironforge", 47, "Ironforge", at("Mistina Steelshield", 43.2, 31.6, ironforge), { 7802, 7803, 7804, 7805 }, "in the Great Forge" },
    { "gnomeregan", 54, "Gnomeregan Exiles", at("Bubulo Acerbus", 74.1, 48.2, ironforge), { 7807, 7808, 7809, 7811 }, "in Tinker Town, Ironforge" },
    { "darnassus", 69, "Darnassus", at("Raedon Duskstriker", 64.0, 23.0, darnassus), { 7792, 7798, 7799, 7800 }, "near the Craftsmen's Terrace" },
  },
  HORDE = {
    { "orgrimmar", 76, "Orgrimmar", at("Rashona Straglash", 63.6, 51.2, orgrimmar), { 7826, 7827, 7831, 7824 }, "in the Valley of Strength" },
    { "darkspear", 530, "Darkspear Trolls", at("Vehena", 37.7, 87.9, orgrimmar), { 7833, 7834, 7835, 7836 }, "in the Valley of Spirits, Orgrimmar" },
    { "thunder-bluff", 81, "Thunder Bluff", at("Rumstag Proudstrider", 43.0, 42.7, thunderBluff), { 7820, 7821, 7822, 7823 }, "on the central rise" },
    { "undercity", 68, "Undercity", at("Ralston Farnsley", 71.7, 29.2, undercity), { 7813, 7814, 7817, 7818 }, "in the Rogues' Quarter" },
  },
}
local CLOTH = { { "Wool", 12 }, { "Silk", 26 }, { "Mageweave", 40 }, { "Runecloth", 50 } }
for faction, list in pairs(CAPITALS) do
  for _, c in ipairs(list) do
    local key, id, name, npc, quests, where = c[1], c[2], c[3], c[4], c[5], c[6]
    for i, cloth in ipairs(CLOTH) do
      q(quests[i], "A Donation of " .. cloth[1], 60, cloth[2], i == 4 and { quests[1], quests[2], quests[3] } or nil, true)
    end
    guides[#guides + 1] = function(f)
      if f ~= faction then return end
      local steps = {}
      for i, cloth in ipairs(CLOTH) do
        steps[#steps + 1] = B.accept(quests[i], npc,
          npc.name .. " " .. where .. " takes 60 " .. cloth[1] .. (cloth[1] == "Runecloth" and "" or " Cloth")
          .. " for a one-time donation (from level " .. cloth[2] .. ").")
        steps[#steps + 1] = B.finish(quests[i], npc, "Hand over the cloth.")
      end
      steps[#steps + 1] = rep(id, name, EXALTED, npc, "After the four donations, " .. npc.name .. " takes Runecloth 20 at a time, again and again, until Exalted.",
        { item = 14047, itemName = "Runecloth", per = { 20, 50 } })
      return { id = "rep-" .. key, title = name, zone = npc.map, levels = { 12, 60 }, rep = id,
        reward = name .. " Exalted: its racial mount",
        sources = { "https://www.wowhead.com/classic/guide/cloth-quartermaster-reputation" },
        steps = steps }
    end
  end
end

for _, f in ipairs({ "ALLIANCE", "HORDE" }) do
  local route = LevelingCodexQuests[f]
  for _, build in ipairs(guides) do
    local section = build(f)
    if section then guide(route, section) end
  end
end
