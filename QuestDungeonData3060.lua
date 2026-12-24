-- Alliance dungeon detours for levels 30-60. Source notes: tools/audits/2026-11-10-dungeons-30-60.md.
-- Outdoor pickups are tagged on the leveling route (forDungeon) where the route passes their givers;
-- each guide repeats them, with any prerequisite chain, so it can be played on its own.
local B = LevelingCodexQuests.build
local route = LevelingCodexQuests.ALLIANCE
local M, on = B.maps, B.on
local at, q, accept, finish, action = B.at, B.q, B.accept, B.finish, B.action
local objective, part, withItem, uncertain = B.objectiveAt, B.objectivePart, B.withItem, B.note
local qdb = "Cached quest records (revision 0f7d8ad)"

local function add(section, prepare, inside, after)
  section.side, section.category, section.verified = true, "dungeon", false
  section.steps = {}
  for _, group in ipairs({ { "prepare", prepare }, { "inside", inside }, { "after", after } }) do
    for _, step in ipairs(group[2] or {}) do
      step.phase = group[1]
      section.steps[#section.steps + 1] = step
    end
  end
  route.sections[#route.sections + 1] = section
  return section
end

local function tip(name, text)
  return action("note", nil, text, { name = name })
end

local function enter(name, place, text)
  return action("dungeon", place, text, { name = name })
end

-- A quest only the guides use; the route's own registration wins when it has one.
local function need(id, name, level, min, pre, forever)
  if not B.quest[id] then q(id, name, level, min, pre, forever) end
end

local function fromItem(id, item, name, level, min, pre, forever)
  need(id, name, level, min, pre, forever)
  B.quest[id].startItem = item
end

-- Copies of route steps (same quest IDs and metadata) for a guide's lead-in chain, in route order.
local function copy(sectionId, ids)
  local wanted = {}
  for _, id in ipairs(ids) do wanted[id] = true end
  for _, section in ipairs(route.sections) do
    if section.id == sectionId then
      local out = {}
      for _, step in ipairs(section.steps) do
        if step.quest and wanted[step.quest] then
          local c = {}
          for key, value in pairs(step) do c[key] = value end
          c.optional, c.dungeon, c.also, c.phase = nil, nil, nil, nil
          out[#out + 1] = c
        end
      end
      return out
    end
  end
  error("dungeon prep section missing: " .. sectionId)
end

local function join(...)
  local out = {}
  for _, list in ipairs({ ... }) do
    for _, step in ipairs(list) do out[#out + 1] = step end
  end
  return out
end

-- Put steps right after the first step of a kind for a quest.
local function insertAfter(list, quest, kind, steps)
  for i, step in ipairs(list) do
    if step.quest == quest and step.type == kind then
      for j, extra in ipairs(steps) do table.insert(list, i + j, extra) end
      return list
    end
  end
  error("dungeon prep step missing: " .. kind .. " " .. quest)
end

B.dungeon = { add = add, tip = tip, enter = enter, copy = copy }

do
  local name = "The Drowned City"
  local krazek = on.stv("Krazek", 26.94, 77.21)
  local dibbs = on.hillsbrad("Loremaster Dibbs", 50.57, 57.09)
  local timear = on.alterac("Archmage Timear", 15.37, 74.09)
  local abra = on.alterac("Abra Cadabra", 12.01, 70.45)
  local karnik = on.ironforge("Historian Karnik", 77.54, 11.82)
  q(95787, "Take Two With Water", 40, 30, 95786, true)
  q(95788, "Magics of the Drowned City", 40, 30, 95786, true)
  q(95798, "The Web of Magic", 40, 30, 95788, true)
  q(95799, "Findings for the Explorer's League", 40, 30, 95787, true)

  add({ id = "dungeon-drowned-city", title = name, zone = M.stv, levels = { 35, 40 }, instanceID = 2970,
    bosses = {
      { name = "Zul'Alai", encounter = 3474, npc = 258905,
        tip = "Clear the hill before pulling. After the fight, take the left path for the first tablet, then head toward the central pool." },
      { name = "Var'Taka", encounter = 3475, npc = 258924,
        tip = "Take the stairs from the central pool. After the fight, click the Glowing Pearl and look near the room for the third tablet." },
      { name = "Captain Dreadrise", encounter = 3476, npc = 260042,
        tip = "Clear the pirate packs before pulling him by the wreck. Click his Glowing Pearl and find the second tablet partly hidden in a skull." },
      { name = '"Pyromancer" Braxton', npc = 260468, optional = "rare",
        tip = "Watch for this rare elite while clearing the Saltseer pirates." },
      { name = "Gill", npc = 264177, optional = "rare",
        tip = "Check the right side of the approach to the Deep Archives as you pass." },
      { name = "Umbra", npc = 264172, optional = "rare",
        tip = "Look for the rare and its pack in the Deep Archives." },
      { name = "Primeval Elemental (optional)", encounter = 3511, npc = 263886,
        tip = "Dive into the Deep Archives water tunnels and kill all Undying Offerings to summon the boss. Bring water breathing or use the air pocket above the chamber." },
      { name = "Deathless Marrow", encounter = 3478, npc = 269586,
        tip = "The pearls behind Var'Taka and Dreadrise open the west barrier. Loot the Ancient Gurubashi Idol after the fight if you have Timear's quest." },
      { name = "Min'loth the Serpent", encounter = 3479, npc = 260243,
        tip = "After both forms fall, check for the fourth tablet near his room and a chest at the nearby wreck." },
    },
    sources = {
      "https://news.blizzard.com/en-gb/article/24301455/explore-the-new-dungeons-of-world-of-warcraft-forever",
      "https://www.wow-pro.com/the-drowned-city-guide-wow-forever/",
      "https://www.method.gg/wow-forever/dungeons/the-drowned-city",
      "https://www.icy-veins.com/wow-forever/drowned-city-quests/",
    } },
    join(copy("stv-36", { 203, 204, 207, 205 }), copy("stv-41", { 205, 95786 }), {
      finish(95786, dibbs, "Deliver Nimetz's report to Dibbs just north of the Southshore inn."),
      accept(95787, dibbs), accept(95788, dibbs),
      accept(97130, timear, "Find Timear outside the Violet Hold in Dalaran while you are north of Stranglethorn."),
      accept(95789, krazek, "Find Krazek inside on the top floor of the Booty Bay inn."), accept(95791, krazek),
      enter(name, on.stv("Sunken Hollow", 21.4, 27.9),
        "Swim out past the Vile Reef, south of the Haunted Isle. Dive near the tablet beside Sunken Hollow and follow the cave to the portal."),
    }), {
      objective(95787, nil, "Make four rubbings: first down the left path after Zul'Alai, second partly inside a skull in the pirate area, third near Var'Taka, fourth near Min'loth.",
        "First Tablet of I'lalai", "Second Tablet of I'lalai", "Third Tablet of I'lalai", "Fourth Tablet of I'lalai"),
      objective(95788, nil, "Loot five fetishes from trolls as you clear the city.", "5 I'lalai Fetishes"),
      objective(95789, nil, "Loot ten artifacts from the Saltseer pirates. Check the count before leaving with the group.", "10 Voodoo-Infused Artifacts"),
      objective(95791, nil, "Defeat Captain Dreadrise and kill three Saltseer Coroners near his wreck. Interrupt the Coroners' Healing Wave and Chain Lightning.", "Captain Dreadrise", "3 Saltseer Coroners"),
      objective(97130, nil, "Loot the idol from Deathless Marrow after defeating the Deathless Guardians encounter.", "Ancient Gurubashi Idol"),
    }, {
      finish(95789, krazek, "Return to Krazek inside on the top floor of the Booty Bay inn."), finish(95791, krazek),
      finish(95787, dibbs), accept(95799, dibbs),
      finish(95788, dibbs), accept(95798, dibbs),
      finish(95798, abra), finish(97130, timear),
      finish(95799, karnik, "Deliver the translations to Historian Karnik in the Hall of Explorers."),
    })
end

-- A pickup whose prerequisite another guide or the route gives: shown once that quest is turned in
-- (`ifDone`), so the guide still plays on its own.
local function afterDone(id, step)
  step.chain, step.ifDone = nil, id
  return step
end

local sm = "Scarlet Monastery"
local smDoor = at("Scarlet Monastery approach", 82.65, 32.88, M.tirisfal)
local smApproach = tip("Alliance approach", "Fly to Southshore, ride north through Hillsbrad and Silverpine and keep east of Brill. "
  .. "The monastery stands in the far north-east of Tirisfal. Expect Forsaken patrols on the way.")
local brm = at("Blackrock Mountain", 34.8, 85.3, M.searing)
local dmDoor = at("Dire Maul", 59.0, 44.8, M.feralas)

-- Scarlet Monastery: Library. Mae Paledust's book and Forever's Past Due.
do
  local name = "Scarlet Monastery: Library"
  local mae = on.ironforge("Librarian Mae Paledust", 74.97, 12.48)
  local olvek = on.alterac("Magus Olvek", 9.75, 63.36)
  need(1050, "Mythology of the Titans", 38, 28)
  need(96800, "Past Due", 38, nil, nil, true)
  add({ id = "dungeon-scarlet-monastery-library", title = name, zone = M.tirisfal, levels = { 33, 40 },
    instanceID = 189, instance = sm,
    links = { "dungeon-scarlet-monastery-graveyard", "dungeon-scarlet-monastery-armory", "dungeon-scarlet-monastery-cathedral" },
    bosses = {
      { name = "Houndmaster Loksey", encounter = 446, npc = 3974,
        tip = "He waits with three hounds and sends them in at the start. Kill the dogs first, then tank him away from the next pack; he Bloodlusts, so save a stun for it." },
      { name = "Arcanist Doan", encounter = 447, npc = 6487,
        tip = "Clear the last hall first. When he shields himself and starts Detonation, everyone runs out of range; he also Polymorphs and Silences, so spread out." },
    },
    sources = { "https://www.wowhead.com/forever/zone=796", "https://www.wowhead.com/forever/quest=96800", qdb } }, {
    accept(1050, mae, "Librarian Mae Paledust waits in the Hall of Explorers."),
    uncertain(accept(96800, olvek, "Magus Olvek wants an overdue book back from the monastery. He stands near the Dalaran crater in the Alterac Mountains."),
      "Forever quest with no published hand-in; Olvek is assumed to take it back."),
    smApproach,
    enter(name, smDoor, "Climb the monastery stairs together. In the entry hall the Library wing is the second door."),
  }, {
    objective(1050, nil, "Clear the hall past Houndmaster Loksey. The book lies on the floor of the library's long gallery.", "Mythology of the Titans"),
    uncertain(objective(96800, nil, "Search the library shelves for The Lost Magic of the Runemasters as you clear toward Doan.",
      "The Lost Magic of the Runemasters"), "Book location not published; check the shelves near Doan."),
    tip("In the Name of the Light", "Houndmaster Loksey counts for Raleigh's quest. Open the Cathedral guide if you carry it."),
  }, {
    finish(1050, mae),
    uncertain(finish(96800, olvek, "Bring the book back to Magus Olvek."), "Hand-in NPC assumed from the giver."),
  })
end

-- Scarlet Monastery: Armory. No Alliance quest of its own; Herod counts for In the Name of the Light.
do
  local name = "Scarlet Monastery: Armory"
  add({ id = "dungeon-scarlet-monastery-armory", title = name, zone = M.tirisfal, levels = { 35, 42 },
    instanceID = 189, instance = sm,
    links = { "dungeon-scarlet-monastery-cathedral", "dungeon-scarlet-monastery-library" },
    bosses = {
      { name = "Herod", encounter = 448, npc = 3975,
        tip = "Clear the training hall and his room first. During Whirlwind the melee step back and the tank kites him; at low health he enrages, and a wave of trainees runs in after he dies, so stay ready." },
    },
    sources = { "https://www.wowhead.com/forever/zone=796", qdb } }, {
    smApproach,
    enter(name, smDoor, "In the monastery's entry hall the Armory is the third door. Regroup at the portal."),
  }, {
    tip("Armory run", "Clear the stables and the training yard, then the hall of arms. Herod waits at the end; plan where the group stands for the trainee wave after he dies."),
    tip("In the Name of the Light", "Herod counts for Raleigh's quest. Open the Cathedral guide if you carry it."),
  })
end

-- Scarlet Monastery: Cathedral. Brother Anton's chain from Desolace ends at Raleigh in Southshore.
do
  local name = "Scarlet Monastery: Cathedral"
  local raleigh = on.hillsbrad("Raleigh the Devout", 51.47, 58.35)
  need(1053, "In the Name of the Light", 40, 34, 1052)
  need(6141, "Brother Anton", 39, 34)
  B.quest[6141].breadcrumb = 261
  local crowley = on.stormwind("Brother Crowley", 52.6, 43.2)
  local anton = on.desolace("Brother Anton", 66.52, 7.91)
  local prep = join({
    B.optional(accept(6141, crowley, "Brother Crowley in Stormwind's Cathedral of Light sends you to Brother Anton at Nijel's Point in Desolace.")),
    B.optional(finish(6141, anton, "Brother Anton waits just south of the Nijel's Point inn.")),
  }, copy("desolace-35", { 261, 1052 }), {
    finish(1052, raleigh, "Bring Anton's letter to Raleigh the Devout upstairs inside the Southshore inn."),
    accept(1053, raleigh, "Find Raleigh upstairs inside the Southshore inn. His quest covers three wings."),
    smApproach,
    enter(name, smDoor, "The Cathedral is the last door in the entry hall. Loksey and Herod are in the Library and Armory wings."),
  })
  add({ id = "dungeon-scarlet-monastery-cathedral", title = name, zone = M.tirisfal, levels = { 37, 44 },
    instanceID = 189, instance = sm,
    links = { "dungeon-scarlet-monastery-library", "dungeon-scarlet-monastery-armory", "dungeon-scarlet-monastery-graveyard" },
    bosses = {
      { name = "High Inquisitor Fairbanks", encounter = 449, npc = 4542,
        tip = "Optional, behind the side door in the courtyard. He is weak but heals himself; interrupt and burn him." },
      { name = "Mograine and Whitemane", encounter = 450, npc = 3976, finishName = "High Inquisitor Whitemane",
        targets = { "Scarlet Commander Mograine", "High Inquisitor Whitemane" },
        tip = "Clear the entire cathedral before pulling Mograine at the altar. Whitemane joins when he falls." },
    },
    sources = { "https://www.wowhead.com/forever/zone=796", qdb } }, prep, {
    part(1053, 4, nil, "Library wing: kill Houndmaster Loksey at the start of the halls.", "Houndmaster Loksey"),
    part(1053, 3, nil, "Armory wing: kill Herod at the end of the hall of arms.", "Herod"),
    part(1053, 2, nil, "Cathedral wing: cross the courtyard, clear the nave and pull Mograine.", "Scarlet Commander Mograine"),
    part(1053, 1, nil, "Whitemane comes when Mograine dies. Kill her and Mograine together.", "High Inquisitor Whitemane"),
  }, {
    finish(1053, raleigh, "Return to Raleigh upstairs inside the Southshore inn."),
  })
end

-- Razorfen Downs. Benedictus's quest and Belnistrasz's escort.
do
  local name = "Razorfen Downs"
  need(3523, "Scourge of the Downs", 37, 32)
  need(3525, "Extinguishing the Idol", 37, 32, 3523)
  need(96773, "The Coldbringer's Eye", 40, 35, nil, true)
  local landalock = on.alterac("Archmage Lan'dalock", 15.3, 73.95)
  local prep = join({
    B.optional(accept(96773, landalock, "If you pass the Dalaran camp in Alterac, Archmage Lan'dalock wants the eye Amnennar the Coldbringer wears.")),
  }, copy("dustwallow-40", { 3636, 6626 }), {
    enter(name, at("Razorfen Downs entrance", 49.3, 93.1, M.barrens),
      "Myriam waits outside the thorn path. Follow it up to the portal at the top of the mound."),
  })
  add({ id = "dungeon-razorfen-downs", title = name, zone = M.barrens, levels = { 35, 42 }, instanceID = 129, instance = name,
    links = { "dungeon-razorfen-kraul" },
    bosses = {
      { name = "Tuten'kash", encounter = 2780, npc = 7355,
        tip = "Ringing the gong calls spider waves and then Tuten'kash. His poison and web stack on the tank, so cleanse it and save a cooldown for the end." },
      { name = "Plaguemaw the Rotting", encounter = 2781, npc = 7356,
        tip = "A plain fight. Cure his disease on the tank and keep him away from the next pack." },
      { name = "Mordresh Fire Eye", encounter = 2782, npc = 7357,
        tip = "He casts Fireball and Fire Nova; interrupt the fireballs and melee watch their health." },
      { name = "Glutton", encounter = 2784, npc = 8567,
        tip = "He enrages and grows stronger the longer you take, so use cooldowns from the start. His Disease Cloud hurts melee." },
      { name = "Ragglesnout (rare, may be absent)", encounter = 2783, npc = 7354,
        tip = "Check Amnennar's room as you clear toward the last platform." },
      { name = "Amnennar the Coldbringer", encounter = 2785, npc = 7358,
        tip = "Frost Nova roots the group and he calls frost adds twice. Kill the adds fast and keep the healer out of melee." },
    },
    sources = { "https://www.wowhead.com/forever/zone=722", qdb } }, prep, {
    accept(3523, nil, "Speak to Belnistrasz in the first room and agree to help him."),
    finish(3523, nil, "Give the Oathstone back to Belnistrasz."),
    accept(3525, nil, "Clear the idol room first, then start Belnistrasz's ritual."),
    objective(3525, nil, "Protect Belnistrasz from the waves until the ritual ends. Pull adds off him at once.", "Idol extinguished"),
    finish(3525, nil, "Open the brazier he leaves behind for your reward."),
    objective(3636, nil, "Follow the paths to the top of the downs and kill Amnennar the Coldbringer.", "Amnennar the Coldbringer"),
    B.optional(objective(96773, nil, "Loot the Coldbringer's Eye from Amnennar's body.", "The Coldbringer's Eye")),
  }, {
    finish(3636, on.stormwind("Archbishop Benedictus", 50.31, 45.47), "Archbishop Benedictus stands in the Cathedral of Light."),
    B.optional(finish(96773, landalock, "Take the eye to Archmage Lan'dalock at the Dalaran camp in Alterac.")),
  })
end

-- Uldaman. Ironforge, Thelsamar and the Badlands camps feed it; most hand-ins are in Ironforge.
do
  local name = "Uldaman"
  local ifg, bl, lm = on.ironforge, on.badlands, on.lochModan
  local stormpike = ifg("Prospector Stormpike", 74.64, 11.74)
  local krom = ifg("Krom Stoutarm", 74.2, 9.4)
  local karnik = ifg("Historian Karnik", 77.54, 11.82)
  local belgrum = ifg("Advisor Belgrum", 77.34, 9.71)
  local magellas = ifg("High Explorer Magellas", 69.93, 18.55)
  local dinita = ifg("Dinita Stonemantle", 33.88, 59.15)
  local talvash = ifg("Talvash del Kissel", 36.38, 3.61)
  local ryedol = bl("Prospector Ryedol", 53.42, 43.39)
  local theldurin = bl("Theldurin the Lost", 51.39, 76.87)
  local ghak = lm("Ghak Healtouch", 37.07, 49.38)
  local ironband = lm("Prospector Ironband", 65.93, 65.62)
  need(2398, "The Lost Dwarves", 40, 35)
  need(2240, "The Hidden Chamber", 40, 35, 2398)
  need(1360, "Reclaimed Treasures", 43, 33)
  need(721, "A Sign of Hope", 35, 35, 720)
  need(722, "Amulet of Secrets", 40, 35, 721)
  need(723, "Prospect of Faith", 40, 35, 722)
  need(724, "Prospect of Faith", 40, 35, 723)
  need(725, "Passing Word of a Threat", 40, 35, 724)
  need(726, "Passing Word of a Threat", 40, 35, 725)
  need(709, "Solution to Doom", 40, 30)
  need(17, "Uldaman Reagent Run", 42, 36, 2500)
  need(704, "Agmond's Fate", 38, 30, 739)
  fromItem(2198, 7666, "The Shattered Necklace", 41, 37)
  need(2199, "Lore for a Price", 41, 37, 2198)
  need(2278, "The Platinum Discs", 47, 40)
  need(2279, "The Platinum Discs", 47, 40, 2278)
  need(2439, "The Platinum Discs", 47, 40, 2279)
  need(2418, "Power Stones", 36, 30)
  local rigglefuzz = bl("Rigglefuzz", 42.39, 52.93)
  local prep = join({
    accept(2398, stormpike, "Prospector Stormpike in the Hall of Explorers has lost a dig team in Uldaman."),
    accept(1360, krom, "Krom Stoutarm, beside him, left a treasure chest in Uldaman."),
  }, copy("badlands-41", { 707, 738, 739, 2500, 720 }))
  insertAfter(prep, 720, "turnin", { accept(721, ryedol, "Ryedol sends you to find Hammertoe Grez in Uldaman.") })
  insertAfter(prep, 721, "accept", {
    accept(2418, rigglefuzz, "Rigglefuzz, at his camp in the middle of the Badlands, wants power stones from the Shadowforge dwarves in Uldaman."),
  })
  insertAfter(prep, 739, "complete", { accept(709, theldurin, "Ride south to Theldurin's camp; he wants a tablet from Uldaman.") })
  insertAfter(prep, 2500, "turnin", { accept(17, ghak, "Ghak now wants fungus caps from Uldaman.") })
  insertAfter(prep, 739, "turnin", {
    accept(704, ironband, "Ironband wants Agmond's urns from Uldaman."),
    enter(name, at("Uldaman entrance", 42.4, 12.9, M.badlands),
      "Ride south into the Badlands. The excavation in the north cliffs leads to the outer caves; the portal is at the back."),
  })
  add({ id = "dungeon-uldaman", title = name, zone = M.badlands, levels = { 38, 47 }, instanceID = 70, instance = name,
    bosses = {
      { name = "Revelosh", encounter = 547, npc = 6910,
        tip = "Kill his trogg guards first and interrupt his Chain Lightning. He drops the Shaft of Tsol for the Hidden Chamber." },
      { name = "The Lost Dwarves (Baelog, Eric and Olaf)", encounter = 548, npc = 6906,
        tip = "Three dwarves at once: crowd control or kill Eric first, keep Olaf faced away and stop Baelog's arrows with line of sight." },
      { name = "Ironaya", encounter = 549, npc = 7228,
        tip = "Her Arcing Smash hits everyone in front, so face her away. She knocks the tank up and stomps; stay spread." },
      { name = "Obsidian Sentinel", encounter = 1887, npc = 7023,
        tip = "It splits off shards as its health drops. Kill the shards quickly or the sentinel heals." },
      { name = "Ancient Stone Keeper", encounter = 551, npc = 7206,
        tip = "Tank it away from the group; it pulses damage around itself. Sand Storms wander the room, so step out of their path." },
      { name = "Galgann Firehammer", encounter = 552, npc = 7291,
        tip = "Interrupt his Fire Nova and Flame Lash. Melee step out when he starts casting." },
      { name = "Grimlok", encounter = 553, npc = 4854,
        tip = "Kill his basilisks first. He shrinks players and casts Lightning Bolt; interrupt where you can." },
      { name = "Archaedas", encounter = 554, npc = 2748,
        tip = "Clear the room edges, then wake him at the altar. He wakes dwarf guardians and later stone watchers; the tank holds him while others kill the adds." },
    },
    sources = { "https://www.wowhead.com/forever/zone=1337", qdb } }, prep, {
    finish(721, nil, "Find Hammertoe Grez in the outer caves before the portal."),
    accept(722, nil, "Hammertoe wants his amulet back from Magregan Deepshadow."),
    objective(722, nil, "Kill Magregan Deepshadow in the Shadowforge camp of the outer caves and take the amulet.", "Hammertoe's Amulet"),
    finish(722, nil, "Give Hammertoe his amulet."),
    accept(723, nil, "Take the amulet for Ryedol."),
    objective(709, nil, "The Tablet of Ryun'eh sits in a chest in the outer caves near Magregan.", "Tablet of Ryun'eh"),
    objective(2418, nil, "Shadowforge dwarves in the outer caves and inside drop Dentrium and An'Alleum Power Stones. Loot them as you go.",
      "8 Dentrium Power Stones", "8 An'Alleum Power Stones"),
    objective(704, nil, "Open Agmond's urns in the outer caves and inside the instance.", "4 Carved Stone Urns"),
    objective(17, nil, "Pick Magenta Fungus Caps from the mushrooms in both parts of Uldaman.", "12 Magenta Fungus Caps"),
    finish(2398, nil, "Baelog's dwarves wait in the first chamber inside. Speak to Baelog after the fight with the troggs."),
    accept(2240, nil, "Read Baelog's journal and take his Hidden Chamber task."),
    objective(2240, nil, "Combine the Shaft of Tsol from Revelosh and the Gni'kiv Medallion from Baelog's chest, then use the staff in the map room.",
      "Hidden Chamber explored"),
    objective(1360, nil, "Krom's chest is in the North Common Hall, past Ironaya.", "Krom Stoutarm's Treasure"),
    withItem(7666, accept(2198, nil, "If a Shattered Necklace drops, use it.")),
    accept(2278, nil, "After Archaedas, click the Discs of Norgannon in the treasure chamber to accept the quest."),
    objective(2278, nil, "Talk to the Lore Keeper of Norgannon and continue through every dialogue page until the objective completes.", "Stone watcher's lore"),
    finish(2278, nil, "Click the Discs of Norgannon again, then take their next quest before leaving the chamber."),
    accept(2279, nil, "Take the miniature discs for the Explorers' League."),
  }, {
    finish(723, ryedol, "Ride to Ryedol's camp in the Badlands."), accept(724, ryedol),
    finish(2418, rigglefuzz, "Ride south-west to Rigglefuzz's camp."),
    finish(709, theldurin),
    finish(704, ironband), finish(17, ghak),
    finish(724, karnik, "Historian Karnik is in the Hall of Explorers."), accept(725, karnik),
    finish(725, belgrum), accept(726, belgrum), finish(726, karnik),
    finish(2240, stormpike), finish(1360, krom),
    finish(2279, magellas), accept(2439, magellas), finish(2439, dinita, "Dinita Stonemantle works in the Vault of Ironforge."),
    finish(2198, talvash, "Talvash del Kissel is in the Mystic Ward."),
    accept(2199, talvash, "Talvash wants five Silver Bars for his information about the necklace."),
    objective(2199, talvash, "Bring five Silver Bars from Mining or the Auction House.", "5 Silver Bars"),
    finish(2199, talvash, "Finish at Talvash. His next quest is for a separate return to Uldaman."),
  })
end

-- Krol'dok Stronghold, Forever's Riverglades dungeon. Pickups at Farholde Keep and Twilight's Shroud.
do
  local name = "Krol'dok Stronghold"
  local rg = on.riverglades
  local brant = rg("Demar Brant", 66.67, 81.01)
  local ashe = rg("Ashe Amberhall", 66.75, 81.1)
  local riftan = rg("Sergeant Riftan", 30.71, 49.06)
  local dumas = rg("Alphonse Dumas", 64.46, 82.03)
  local sable = rg("Melanie Sable", 66.21, 83.36)
  fromItem(94980, 267138, "Krol'dok Moulding", 41, 40, nil, true)
  need(94981, "Key Ingredients", 41, 40, 94980, true)
  need(94997, "Lingering Essence", 42, 38, 94983, true)
  need(94998, "Curios of Curiosity", 42, 38, 94997, true)
  need(96771, "Vengeance of the Highborne", 45, 37, nil, true)
  local ranath = on.alterac("Ranath Nightstride", 17.8, 66.0)
  local prep = join({ accept(96771, ranath,
    "For an extra dungeon quest, see Ranath Nightstride in the Dalaran inn. Use Next to skip the detour.") },
    copy("riverglades-shroud", { 94879, 94881, 94886, 94888, 94889, 94890, 94891, 94907, 94982, 94983, 94984 }), {
      enter(name, rg("Krol'dok Stronghold entrance", 37.5, 37.3),
        "Ride north past Sunnyglade to the ogre fortress. Use the small cave west of the closed gates."),
    })
  add({ id = "dungeon-krol-dok-stronghold", title = name, zone = M.riverglades, levels = { 40, 45 }, instanceID = 3039, instance = name,
    bosses = {
      { name = "Slavecrusher Grox", encounter = 3450, npc = 258966,
        tip = "Several ogre packs and a long patrol come first; let the patrol pass before you pull him. Tank him away from the slave pens." },
      { name = "Twilight Commander Zarmok", encounter = 3452, npc = 258972,
        tip = "He leaves a heavy bleed on the tank, so healers keep the tank topped up. His death opens the big gate behind him." },
      { name = "War Handler Ashka", encounter = 3453, npc = 259281,
        tip = "She fights with two wolves. Kill or crowd control the wolves first; she may stand off the main road." },
      { name = "Nar'gurk", encounter = 3449, npc = 258964,
        tip = "Clear or crowd control the gnolls and cultists before engaging Nar'gurk." },
      { name = "Bossman Toof", npc = 264773,
        tip = "Clear waves of brutes on the bridge. Wait for a gap in the waves, then pull Toof and control his two shamans." },
      { name = "Kroog", npc = 262716, optional = "rare",
        tip = "An ogre rare that may be present on the way to Mugg." },
      { name = "Overlord Mugg", encounter = 3451, npc = 258968,
        tip = "The last boss at the top of the hill. Spread out because he leaps around the room, and kill his adds first: they cut the healing on the tank." },
    },
    sources = { "https://conquestcapped.com/guides/wow-forever/wow-forever-kroldok-stronghold-guide/",
      "https://www.warcrafttavern.com/forever/guides/kroldok-stronghold/",
      "https://www.method.gg/wow-forever/full-quest-guide-for-kroldok-stronghold-in-wow-forever-how-to-get-and-complete-all-quests", qdb } }, prep, {
    objective(94983, nil, "Loot Twilight Bangles from the Twilight's Hammer cultists inside.", "8 Twilight Bangles"),
    action("collect", nil, "After War Handler Ashka, find Tunk at the forge and loot the Krol'dok Moulding.",
      { item = 267138, count = 1, name = "Krol'dok Moulding", unlessDone = 94980 }),
    withItem(267138, accept(94980, nil, "Use the Krol'dok Moulding from Tunk to start its quest.")),
    objective(96771, nil, "Kill Zalfan Moonshadow, who patrols near Nar'gurk.", "Zalfan Moonshadow"),
    objective(94984, nil, "Kill Nar'gurk and loot the Tome of Twilight.", "Tome of Twilight"),
    objective(94982, nil, "Climb to the top of the hill and kill Overlord Mugg for his eye.", "Eye of Mugg"),
  }, {
    finish(94983, riftan, "Riftan waits at the edge of the Twilight's Shroud."),
    accept(94997, riftan, "Take the satchel of mementos back to Ashe."),
    finish(94984, ashe), finish(94997, ashe),
    accept(94998, ashe),
    finish(94998, sable, "Melanie Sable, the enchanter at Farholde Keep, studies the curios."),
    finish(94982, brant),
    finish(94980, dumas, "Alphonse Dumas at Farholde Keep can cast the moulding into a key."),
    accept(94981, dumas, "He needs 4 Thick Leather and 12 Iron Bars for the Krol'dok Compound Key. Bring them from your professions or buy them at the Auction House."),
    finish(94981, dumas),
    finish(96771, ranath, "Return to Ranath Nightstride in Dalaran."),
  })
end

-- Zul'Farrak. The Hinterlands chain to Thadius Grimshade, Gadgetzan's errands and the Mosh'aru tablets.
do
  local name = "Zul'Farrak"
  local ta = on.tanaris
  local talonaxe = on.hinterlands("Gryphon Master Talonaxe", 9.75, 44.47)
  local thadius = on.blasted("Thadius Grimshade", 66.9, 19.47)
  local tranrek = ta("Tran'rek", 51.57, 26.76)
  local bilgewhizzle = ta("Chief Engineer Bilgewhizzle", 52.46, 28.51)
  local trenton = ta("Trenton Lighthammer", 51.41, 28.75)
  local yehkinya = ta("Yeh'kinya", 66.99, 22.36)
  local wizzle = on.needles("Wizzle Brassbolts", 78.14, 77.12)
  local tabetha = on.dustwallow("Tabetha", 46.06, 57.09)
  need(2990, "Thadius Grimshade", 47, 40, 2989)
  need(2991, "Nekrum's Medallion", 47, 40, 2990)
  need(2992, "The Divination", 47, 40, 2991)
  need(2993, "Return to the Hinterlands", 47, 40, 2992)
  need(2865, "Scarab Shells", 45, 40, 2864)
  need(2768, "Divino-matic Rod", 47, 40)
  need(3042, "Troll Temper", 45, 40)
  need(3527, "The Prophecy of Mosh'aru", 47, 40, 3520)
  need(2770, "Gahz'rilla", 50, 40)
  need(2846, "Tiara of the Deep", 46, 40)
  local prep = join(copy("stv-41", { 2864 }), copy("hinterlands-48", { 2988, 2989 }), {
    accept(2990, talonaxe, "Missable: Talonaxe offers Sharpbeak's feather only right after The Altar of Zul. Take it before leaving."),
    finish(2990, thadius, "Thadius Grimshade is in the Nethergarde Keep tower in the Blasted Lands."),
    accept(2991, thadius, "Thadius wants Nekrum's Medallion from Zul'Farrak."),
    accept(2846, tabetha, "Tabetha, in the Dustwallow marsh hut south-west of Theramore, wants the Tiara of the Deep."),
    accept(2770, wizzle, "Wizzle Brassbolts at the Shimmering Flats wants Gahz'rilla's scale."),
  }, copy("tanaris-43", { 2864, 3520 }), {
    accept(2865, tranrek, "Tran'rek, by the Gadgetzan bank, wants scarab shells."),
    accept(2768, bilgewhizzle, "Bilgewhizzle, by the water tower, lost a Divino-matic Rod in the city."),
    accept(3042, trenton, "Trenton Lighthammer, the Gadgetzan blacksmith, wants troll temper."),
  }, copy("feralas-44", { 3520 }), copy("ungoro-49", { 3520 }), {
    accept(3527, yehkinya, "After Screecher Spirits, Yeh'kinya wants the first two Mosh'aru tablets."),
    enter(name, at("Zul'Farrak entrance", 38.7, 19.8, M.tanaris),
      "Ride west from Gadgetzan into the Zul'Farrak dunes. The portal is in the city's outer wall."),
  })
  add({ id = "dungeon-zul-farrak", title = name, zone = M.tanaris, levels = { 42, 48 }, instanceID = 209, instance = name,
    links = { "dungeon-sunken-temple" },
    bosses = {
      { name = "Antu'sul", encounter = 595, npc = 8127,
        tip = "Clear the basilisk pit first. He calls basilisks and heals at low health; kill the adds and interrupt the heal." },
      { name = "Theka the Martyr", encounter = 596, npc = 7272,
        tip = "He turns into a scarab and becomes immune to physical damage; casters finish him. Loot the first Mosh'aru tablet." },
      { name = "Witch Doctor Zum'rah", encounter = 597, npc = 7271,
        tip = "Entering the graveyard wakes zombies. Kill his ward totem and interrupt his Shadow Bolt Volley." },
      { name = "Shadowpriest Sezz'ziz", encounter = 599,
        tip = "Free Sergeant Bly's group and hold the stairs. Sezz'ziz arrives in the final wave with Nekrum." },
      { name = "Nekrum Gutchewer", encounter = 598, npc = 7796,
        tip = "Finish Nekrum after the Shadowpriest. Speak to Bly afterward if your quest needs his rod." },
      { name = "Hydromancer Velratha", encounter = 593, npc = 7795,
        tip = "In the pool area west of the pyramid. Interrupt her heals and frost bolts; loot the Tiara and the second tablet." },
      { name = "Gahz'rilla (summoned)", encounter = 594, npc = 7273,
        tip = "Clear the pool area, then ring its gong with the Mallet of Zul'Farrak." },
      { name = "Chief Ukorz Sandscalp and Ruuzlu", encounter = 600, npc = 7267, finishName = "Chief Ukorz Sandscalp",
        targets = { "Chief Ukorz Sandscalp", "Ruuzlu" },
        tip = "Last at the top of the steps. Kill Ruuzlu or crowd control him; Ukorz enrages and cleaves, so face him away." },
    },
    sources = { "https://www.wowhead.com/forever/zone=1176", qdb } }, prep, {
    objective(3042, nil, "Loot Troll Temper from the Sandfury trolls as you clear.", "20 Vials of Troll Temper"),
    objective(2865, nil, "Open the scarab-filled sand mounds and kill the scarabs for shells.", "5 Uncracked Scarab Shells"),
    objective(3527, nil, "Loot one tablet from Theka the Martyr and the other from Hydromancer Velratha.", "First Mosh'aru Tablet", "Second Mosh'aru Tablet"),
    objective(2846, nil, "Velratha carries the Tiara of the Deep.", "Tiara of the Deep"),
    objective(2768, nil, "After the pyramid event, recover with the group, then talk to Sergeant Bly and demand the Divino-matic Rod to make him hostile. Kill him and loot the rod.", "Divino-matic Rod"),
    objective(2991, nil, "Nekrum Gutchewer drops his medallion at the end of the pyramid event.", "Nekrum's Medallion"),
    uncertain(objective(2770, nil, "Ring the gong at Velratha's pool with the Mallet of Zul'Farrak and kill Gahz'rilla.", "Gahz'rilla's Electrified Scale"),
      "The Mallet comes from a separate Hinterlands quest; skip this one without it."),
  }, {
    finish(3042, trenton), finish(2768, bilgewhizzle), finish(2865, tranrek), finish(3527, yehkinya),
    finish(2770, wizzle), finish(2846, tabetha),
    finish(2991, thadius, "Take the medallion back to Thadius in Nethergarde Keep."),
    accept(2992, thadius), objective(2992, thadius, "Wait while Thadius performs the divination.", "The Divination"), finish(2992, thadius),
    accept(2993, thadius, "Thadius sends the divination's word back to Gryphon Master Talonaxe."),
    finish(2993, talonaxe, "Fly to Aerie Peak in the Hinterlands and speak with Talonaxe at the gryphon roost. Use Next if you won't go back there."),
  })
end

-- Maraudon. Theramore and Desolace pickups; Theradras's Seed of Life ends in Moonglade.
do
  local name = "Maraudon"
  local ds = on.desolace
  local tervosh = on.dustwallow("Archmage Tervosh", 66.42, 49.26)
  local marandis = ds("Keeper Marandis", 63.83, 10.67)
  local talendria = ds("Talendria", 68.5, 8.88)
  local willow = ds("Willow", 62.2, 39.63)
  local pariah = ds("Centaur Pariah", 50.42, 86.65)
  local cavindra = ds("Cavindra", 32.1, 63.96)
  need(7070, "Shadowshard Fragments", 42, 38)
  need(7065, "Corruption of Earth and Seed", 51, 45)
  need(7041, "Vyletongue Corruption", 47, 41)
  need(7028, "Twisted Evils", 47, 41)
  need(7067, "The Pariah's Instructions", 48, 39)
  need(7044, "Legends of Maraudon", 49, 41)
  need(7046, "The Scepter of Celebras", 49, 41, 7044)
  need(7066, "Seed of Life", 51, 45)
  add({ id = "dungeon-maraudon", title = name, zone = M.desolace, levels = { 44, 52 }, instanceID = 349, instance = name,
    bosses = {
      { name = "Noxxion", encounter = 422, npc = 13282,
        tip = "Orange side. He splits into small spawns and becomes immune; kill the spawns with area damage. Drops the Celebrian Rod." },
      { name = "Razorlash", encounter = 423, npc = 12258,
        tip = "Orange side, patrols. Face his cleave away from the group." },
      { name = "Lord Vyletongue", encounter = 424, npc = 12236,
        tip = "Purple side. Kill his satyr guards, then chase him when he blinks. Drops the Celebrian Diamond." },
      { name = "Celebras the Cursed", encounter = 425, npc = 12225,
        tip = "Clear the grove around him. He roots and calls a corrupted forest spirit; kill the add and avoid his Wrath. Speak to his redeemed spirit after." },
      { name = "Landslide", encounter = 426, npc = 12203,
        tip = "Tank him in place: his knockback throws the tank, and he calls rock adds at low health." },
      { name = "Tinkerer Gizlock", encounter = 427, npc = 13601,
        tip = "Clear the goblins first. He shoots bombs and his Goblin Dragon Gun burns melee; stay at his side." },
      { name = "Rotgrip", encounter = 428, npc = 13596,
        tip = "Look for the crocolisk in the water below the inner falls." },
      { name = "Princess Theradras", encounter = 429, npc = 12201,
        tip = "Her dust field and knockback break the group apart. Tank her with your back to a wall and spread ranged. Her death frees Zaetar's spirit." },
    },
    sources = { "https://www.wowhead.com/forever/zone=2100", qdb } }, {
    accept(7070, tervosh, "Archmage Tervosh in Theramore's tower wants shadowshard fragments."),
    accept(7065, marandis, "Keeper Marandis at Nijel's Point wants Princess Theradras slain."),
    accept(7041, talendria, "Talendria, also at Nijel's Point, gives you a vial for the Vylestem vines."),
    accept(7028, willow, "Willow camps in the middle of Desolace. She wants crystal carvings from the constructs."),
    accept(7067, pariah, "Missable: the Centaur Pariah wanders south of the Kolkar camps. Read his instructions; the quest cannot be started inside."),
    accept(7044, cavindra, "Cavindra waits in the outer cave by the purple and orange paths."),
    enter(name, at("Maraudon outer cave", 29.1, 62.6, M.desolace),
      "Enter the cave in the Valley of Spears. Purple (left) leads to Vyletongue, orange (right) to Noxxion; both join the inner falls."),
  }, {
    objective(7070, nil, "Shadowshard smashers and rumblers on both outer sides drop the fragments.", "10 Shadowshard Fragments"),
    withItem(17757, objective(7067, nil, "Kill the Nameless Prophet in the outer caves for the Amulet of Spirits. Use it on each khan spirit to make it attackable: three are in the outer caves and two inside the instance, one on each wing. Kill all five, loot their gems and use a gem to combine them into the Amulet of Union.", "Amulet of Union")),
    withItem(17693, objective(7041, nil, "Fill the vial at the orange crystal pool, then use it on the Vylestem vines and kill the scions that emerge.",
      "8 plants healed")),
    objective(7044, nil, "Take the Celebrian Rod from Noxxion and the Celebrian Diamond from Lord Vyletongue.", "Celebrian Rod", "Celebrian Diamond"),
    finish(7044, nil, "Kill Celebras the Cursed, then speak to Celebras the Redeemed."),
    accept(7046, nil, "Watch Celebras make the scepter."), objective(7046, nil, "Follow Celebras to the stone, click the Incantations of Celebras and stay until the ritual ends.", "Scepter of Celebras"),
    finish(7046, nil, "Speak to Celebras again for the scepter."),
    objective(7028, nil, "Constructs throughout the inner halls drop the carvings.", "15 Theradric Crystal Carvings"),
    objective(7065, nil, "Use the scepter's portal to Theradras's chamber or walk the falls, then kill Princess Theradras.", "Princess Theradras"),
    accept(7066, nil, "Missable: speak to Zaetar's Spirit right after Theradras dies for the Seed of Life."),
  }, {
    finish(7067, pariah), finish(7028, willow), finish(7065, marandis), finish(7041, talendria),
    finish(7070, tervosh),
    finish(7066, on.moonglade("Keeper Remulos", 36.18, 41.79), "Keeper Remulos is at the shrine in Moonglade."),
  })
end

-- The Temple of Atal'Hakkar. The long Stormwind chain, the Stone Circle and the Un'Goro haze.
do
  local name = "Sunken Temple"
  local brohann = on.stormwind("Brohann Caskbelly", 69.45, 40.4)
  local rhapsody = on.hinterlands("Rhapsody Shindigger", 26.94, 48.59)
  local exile = on.hinterlands("Atal'ai Exile", 33.75, 75.21)
  local marvon = on.tanaris("Marvon Rivetseeker", 52.71, 45.92)
  local gregan = on.feralas("Gregan Brewspewer", 45.12, 25.57)
  local muigin = on.ungoro("Muigin", 42.94, 9.64)
  need(1452, "Rhapsody's Kalimdor Kocktail", 43, 38, 1451)
  need(1469, "Rhapsody's Tale", 43, 38, 1452)
  need(1475, "Into The Temple of Atal'Hakkar", 50, 41, 1469)
  need(3446, "Into the Depths", 51, 46, 3444)
  need(3447, "Secret of the Circle", 51, 46, 3444)
  need(1446, "Jammal'an the Prophet", 53, 38)
  need(4143, "Haze of Evil", 52, 47, 4142)
  fromItem(3373, 10454, "The Essence of Eranikus", 55, 48)
  -- After Zul'Farrak's Prophecy of Mosh'aru: Yeh'kinya's egg from Jintha'alor, filled in the temple.
  need(4787, "The Ancient Egg", 50, 40, 3527)
  need(3528, "The God Hakkar", 53, 40, 4787)
  local yehkinya = on.tanaris("Yeh'kinya", 66.99, 22.36)
  local prep = join(copy("swamp-38", { 1448, 1449 }), copy("arathi-39", { 1449, 1450, 1451 }), {
    accept(1452, rhapsody, "Rhapsody wants Roc gizzards from Tanaris and Groddoc and Ironfur livers from Feralas."),
  }, copy("tanaris-43", { 1452 }), {
    afterDone(3527, accept(4787, yehkinya, "After Zul'Farrak's Prophecy of Mosh'aru, Yeh'kinya at Steamwheedle Port wants an ancient egg from Jintha'alor in the Hinterlands.")),
  }, copy("feralas-44", { 1452, 3445 }), copy("hinterlands-48", { 1452 }), {
    objective(4787, on.hinterlands("Ancient Egg", 57.6, 86.8), "The ancient egg sits in a nest on the south side of Jintha'alor.", "Ancient Egg"),
  }, copy("hinterlands-48", { 1469 }), {
    accept(1475, brohann, "Missable: Brohann only offers this after Rhapsody's Tale. Take it before you leave Stormwind."),
    accept(1446, exile, "The Atal'ai Exile hides in the troll ruins of the southern Hinterlands."),
  }, copy("ungoro-49", { 3445, 4141, 4142 }), {
    finish(4787, yehkinya, "Give Yeh'kinya the ancient egg at Steamwheedle Port, east of Gadgetzan."),
    accept(3528, yehkinya, "He gives you the Egg of Hakkar to fill at the temple's altar."),
    accept(3444, marvon, "Marvon left his Stone Circle in a chest at his Ratchet workshop."),
    objective(3444, at("Marvon's Chest", 62.5, 38.5, M.barrens), "Open the chest in Marvon's Ratchet workshop.", "Stone Circle"),
    finish(3444, marvon), accept(3446, marvon), accept(3447, marvon),
  }, copy("feralas-52", { 4142 }), {
    accept(4143, gregan, "Gregan wants Atal'ai Haze from the temple's lurkers and worms."),
    enter(name, at("Temple of Atal'Hakkar", 69.7, 53.5, M.swamp),
      "Swim to the sunken temple in the Pool of Tears. Take the stairs down from the ring of broken walls to the portal."),
  })
  add({ id = "dungeon-sunken-temple", title = name, zone = M.swamp, levels = { 47, 54 }, instanceID = 109,
    instance = "Sunken Temple", links = { "dungeon-zul-farrak" },
    bosses = {
      { name = "Atal'alarion (statue event)", encounter = 3582, npc = 8580,
        tip = "Activate the six statues in the circle in the right order to call him. He knocks people back and hits hard; tank him away from the walls." },
      { name = "Troll minibosses (six balconies)", npc = 5716,
        tip = "Kill all six troll guardians on the balconies to open the way to Jammal'an. Each fights alone with a few adds." },
      { name = "Jammal'an the Prophet and Ogom the Wretched", encounter = 3589, npc = 5710,
        finishName = "Jammal'an the Prophet", targets = { "Jammal'an the Prophet", "Ogom the Wretched" },
        tip = "Kill Jammal'an first and interrupt his heals. His Hex of Jammal'an turns a player against the group; crowd control them." },
      { name = "Dreamscythe", encounter = 3588, tip = "Clear the hall and pull the first pair of green dragons." },
      { name = "Weaver", encounter = 3587, tip = "Finish the other green dragon in the first pair." },
      { name = "Morphaz", encounter = 3586, tip = "Clear the approach before pulling the second pair of dragons." },
      { name = "Hazzas", encounter = 3585, tip = "Finish the other green dragon in the second pair." },
      { name = "Avatar of Hakkar (optional, needs Hakkari Blood)", encounter = 3583, npc = 8443,
        tip = "Summoned with the blood for The God Hakkar. Put out the four flames when Hakkar's servants appear." },
      { name = "Shade of Eranikus", encounter = 3584, npc = 5709,
        tip = "Clear his room carefully. His War Stomp and Deep Slumber hit the group; dispel the sleep on the healer. Loot the Essence of Eranikus." },
    },
    sources = { "https://www.wowhead.com/forever/zone=1477", qdb } }, prep, {
    finish(3447, nil, "Use the statues in the circle of the lower ring in order, then touch the Idol of Hakkar."),
    objective(1475, nil, "Loot Atal'ai Tablets from the plinths around the temple.", "10 Atal'ai Tablets"),
    objective(4143, nil, "Deep Lurkers, Murk Worms and Oozes in the flooded halls drop the haze.", "5 Atal'ai Haze"),
    finish(3446, nil, "Find the Altar of Hakkar in the central chamber after the trolls."),
    objective(1446, nil, "Kill Jammal'an the Prophet and loot his head.", "Head of Jammal'an"),
    uncertain(objective(3528, nil, "At the altar use the Egg of Hakkar, put out all four flames with Hakkari Blood from the Bloodkeepers, then kill the Avatar of Hakkar. Loot its Essence of Hakkar and use it to fill your egg.",
      "Filled Egg of Hakkar"), "Event order from the Horde guide: check in game."),
    withItem(10454, accept(3373, nil, "Use the Essence of Eranikus from the Shade.")),
    finish(3373, nil, "Place the essence in the Essence Font in Eranikus's lair."),
  }, {
    finish(1475, brohann), finish(1446, exile), finish(4143, muigin),
    finish(3528, yehkinya, "Fly to Gadgetzan and ride east to Yeh'kinya at Steamwheedle Port with the filled egg."),
  })
end

-- Blackrock Depths. Ironforge's Thaurissan chain, Kharanos, Morgan's Vigil and Flame Crest.
do
  local name = "Blackrock Depths"
  local ifg, bs = on.ironforge, on.steppes
  local magni = ifg("King Magni Bronzebeard", 39.09, 56.2)
  local enohar = on.blasted("Enohar Thunderbrew", 63.63, 20.63)
  local ragnar = on.dunMorogh("Ragnar Thunderbrew", 46.83, 52.36)
  local oralius = bs("Oralius", 84.56, 68.68)
  local jalinda = bs("Jalinda Sprig", 85.41, 70.06)
  local maxwort = bs("Maxwort Uberglint", 65.15, 23.91)
  local yuka = bs("Yuka Screwspigot", 66.06, 21.95)
  local yorba = on.tanaris("Yorba Screwspigot", 67.04, 24.01)
  need(4341, "Kharan Mighthammer", 59, 50, 3701)
  need(4342, "Kharan's Tale", 59, 50, 4341)
  need(4361, "The Bearer of Bad News", 59, 50, 4342)
  need(4362, "The Fate of the Kingdom", 59, 50, 4361)
  need(4363, "The Princess's Surprise", 59, 50, 4362)
  need(4128, "Ragnar Thunderbrew", 55, 50)
  need(4126, "Hurley Blackbreath", 55, 50, 4128)
  need(4286, "The Good Stuff", 56, 50)
  need(4262, "Overmaster Pyron", 52, 48)
  need(4263, "Incendius!", 56, 48, 4262)
  need(4123, "The Heart of the Mountain", 55, 50)
  need(4324, "Yuka Screwspigot", 53, 48)
  need(4136, "Ribbly Screwspigot", 53, 48, 4324)
  need(4024, "A Taste of Flame", 58, 52, 4022)
  local cyrus = bs("Cyrus Therepentous", 95.09, 31.56)
  local prep = join(copy("steppes-56", { 3702, 3701 }), {
    accept(4341, magni, "King Magni wants news of Kharan Mighthammer, held in the Depths."),
    accept(4324, yorba, "If you pass Steamwheedle Port, Yorba Screwspigot sends you to her brother Yuka."),
    accept(4128, enohar, "Enohar Thunderbrew at Nethergarde Keep sends you to his brother in Kharanos."),
    finish(4128, ragnar, "Ragnar Thunderbrew is in the Kharanos brewery."), accept(4126, ragnar),
    accept(4286, oralius, "Oralius at Morgan's Vigil wants Dark Iron fanny packs."),
    accept(4262, jalinda, "Jalinda Sprig wants Overmaster Pyron dead."),
    finish(4324, yuka, "Yuka Screwspigot is at Flame Crest."), accept(4136, yuka),
    accept(4123, maxwort, "Maxwort Uberglint, also at Flame Crest, wants the Heart of the Mountain."),
    afterDone(4022, accept(4024, cyrus, "After the Black Dragonflight Molt, Cyrus Therepentous has a second task: Bael'Gar's essence from the Depths.")),
    action("goto", brm, "Enter Blackrock Mountain from the Searing Gorge or the Burning Steppes and take the chain down to the Depths' door."),
    uncertain(objective(4262, nil, "Overmaster Pyron guards the quarry by the Depths' entrance. Kill him before the run.", "Overmaster Pyron"),
      "Some guides place Pyron just inside the instance."),
    finish(4262, jalinda, "Take Pyron's death back to Jalinda at Morgan's Vigil."), accept(4263, jalinda),
    enter(name, brm, "In Blackrock Mountain, cross the chains to the Depths' portal at the bottom."),
  })
  add({ id = "dungeon-blackrock-depths", title = name, zone = M.searing, levels = { 50, 58 }, instanceID = 230, instance = name,
    links = { "dungeon-lower-blackrock-spire" },
    bosses = {
      { name = "Lord Roccor", encounter = 228, npc = 9025,
        tip = "A rock elemental near the start. Dispel Flame Shock and step out of his Ground Tremor." },
      { name = "Houndmaster Grebmar", encounter = 229, npc = 9319,
        tip = "Clear the two dog packs he patrols between, then pull him alone. His shout lowers the tank's damage; keep the tank healed." },
      { name = "High Interrogator Gerstahn", encounter = 227, npc = 9018,
        tip = "In the Detention Block. Dispel her Shadow Word: Pain and interrupt her Mind Blast." },
      { name = "Warder Stilgiss", encounter = 233, npc = 9041,
        tip = "Guards the Black Vault with his hound Verek. Frost Ward soaks frost damage, so use other schools; burn Stilgiss, then Verek." },
      { name = "The Vault (Watchman Doomgrip)", encounter = 2791, npc = 9476,
        tip = "Opening all twelve Relic Coffers with Relic Coffer Keys wakes four Warbringer Constructs and Watchman Doomgrip. Hold them on the tank and kill the constructs first." },
      { name = "Ring of Law", encounter = 230, npc = 9027,
        tip = "Jumping into the arena starts waves and a random boss. Fight in the middle and save cooldowns for the boss." },
      { name = "Pyromancer Loregrain", encounter = 231, npc = 9024,
        tip = "Kill his searing totems and interrupt his Flame Shock." },
      { name = "Lord Incendius", encounter = 232, npc = 9017,
        tip = "At the Black Anvil. His knockback and Fire Storm spread the group; tank him against a wall." },
      { name = "Fineous Darkvire", encounter = 234, npc = 9056,
        tip = "Interrupt or stun his Holy Light. He carries Ironfel." },
      { name = "Bael'Gar", encounter = 235, npc = 9016,
        tip = "A fire giant who calls fire elementals. Kill the adds and keep the tank healed." },
      { name = "General Angerforge", encounter = 236, npc = 9033,
        tip = "At low health he calls a large add wave. Push him low together and burn the last part fast." },
      { name = "Golem Lord Argelmach", encounter = 237, npc = 8983,
        tip = "Clear his golems first: he wakes the ones nearby. Interrupt his Chain Lightning." },
      { name = "Hurley Blackbreath", encounter = 238, npc = 9537,
        tip = "In the Grim Guzzler, after the ale kegs are broken. Fight him away from the bar crowd." },
      { name = "Ribbly Screwspigot", encounter = 240, npc = 9543,
        tip = "In the Grim Guzzler. Pulling him angers his bodyguards; take them one at a time." },
      { name = "Plugger Spazzring", encounter = 241, npc = 9499,
        tip = "The barkeep. Stealing his ale or breaking his kegs turns the whole bar on you; pull him only once the patrons are ready to fight." },
      { name = "Phalanx", encounter = 239, npc = 9502,
        tip = "A huge golem at the bar's back door. He knocks the tank back and Fireballs the group, so tank him against a wall." },
      { name = "Ambassador Flamelash", encounter = 242, npc = 9156,
        tip = "Fire elementals walk to him from the runes. Stop them reaching him or he grows stronger." },
      { name = "The Seven", encounter = 243, npc = 9039,
        tip = "Doom'rel starts seven fights in a row. Kill each dwarf before the next joins." },
      { name = "Magmus", encounter = 244, npc = 9938,
        tip = "A giant in the throne room approach; the fire jets on the floor hurt, so stay off them." },
      { name = "Princess Moira Bronzebeard (optional)", encounter = 2789, npc = 8929,
        tip = "She fights beside the Emperor and heals him. Alliance on The Royal Rescue must leave her alive; once the Emperor dies she stops fighting." },
      { name = "Emperor Dagran Thaurissan", encounter = 2790, npc = 9019,
        tip = "Princess Moira heals him. Do not kill her if you want Moira's quest; burn the Emperor through her heals." },
    },
    sources = { "https://www.wowhead.com/forever/zone=1584", qdb } }, prep, {
    finish(4341, nil, "Kharan Mighthammer sits in a cell of the Detention Block."),
    accept(4342, nil, "Listen to Kharan's story."), objective(4342, nil, "Talk to Kharan and continue through every dialogue page until his tale is complete.", "Kharan's Tale"), finish(4342, nil, "Speak to Kharan again."),
    accept(4361, nil, "Take Kharan's news back to Magni."),
    objective(4286, nil, "Loot Dark Iron fanny packs from the dwarves throughout the Depths.", "20 Dark Iron Fanny Packs"),
    objective(4263, nil, "Kill Lord Incendius at the Black Anvil.", "Lord Incendius"),
    withItem(11231, objective(4024, nil, "Kill Bael'Gar and use the Altered Black Dragonflight Molt on his body.", "Encased Fiery Essence")),
    uncertain(objective(4123, nil, "In the Black Vault, open all twelve Relic Coffers. Kill Watchman Doomgrip and his constructs, then open the Secret Safe for the Heart of the Mountain.", "Heart of the Mountain"),
      "Check the Vault's lock in game."),
    objective(4126, nil, "In the Grim Guzzler, break the ale kegs and kill Hurley Blackbreath for the recipe.", "Lost Thunderbrew Recipe"),
    objective(4136, nil, "Talk to Ribbly Screwspigot in the Grim Guzzler and demand his head to start the fight. Kill him and his cronies, then loot his head.", "Ribbly's Head"),
  }, {
    finish(4286, oralius), finish(4263, jalinda), finish(4123, maxwort), finish(4136, yuka),
    finish(4024, cyrus, "Ride east along the northern cliffs to Cyrus Therepentous."),
    finish(4126, ragnar),
    finish(4361, magni), accept(4362, magni, "Magni sends you back for Princess Moira."),
    objective(4362, nil, "On your next full run, kill Emperor Thaurissan in the throne room without killing Moira.", "Emperor Dagran Thaurissan"),
    finish(4362, nil, "Speak to Princess Moira after the Emperor dies."),
    accept(4363, nil, "Take Moira's message to her father."),
    finish(4363, magni),
  })
end

-- Lower Blackrock Spire. Morgan's Vigil and Flame Crest pickups; Drakkisath's orders lead upstairs.
do
  local name = "Lower Blackrock Spire"
  local bs = on.steppes
  local helendis = bs("Helendis Riverhorn", 85.82, 68.95)
  local kibler = bs("Kibler", 65.89, 21.92)
  local john = bs("Ragged John", 65.01, 23.76)
  local maxwell = bs("Marshal Maxwell", 84.74, 69.02)
  need(4701, "Put Her Down", 59, 55)
  need(4862, "En-Ay-Es-Tee-Why", 59, 55)
  need(4729, "Kibler's Exotic Pets", 59, 55)
  need(4866, "Mother's Milk", 60, 55)
  need(4867, "Urok Doomhowl", 60, 55)
  need(5001, "Bijou's Belongings", 59, 55)
  need(5002, "Message to Maxwell", 59, 55, 5001)
  need(5081, "Maxwell's Mission", 60, 55, 5002)
  add({ id = "dungeon-lower-blackrock-spire", title = name, zone = M.searing, levels = { 55, 60 }, instanceID = 229,
    instance = "Blackrock Spire", links = { "dungeon-upper-blackrock-spire", "dungeon-blackrock-depths" },
    bosses = {
      { name = "Highlord Omokk", encounter = 267, npc = 9196,
        tip = "Two ogre guards join him: control one and kill the other first. Tank him facing away with your back to the wall; his knockback throws people off the platform." },
      { name = "Shadow Hunter Vosh'gajin", encounter = 268, npc = 9236,
        tip = "Kill or control her two Shadow Priests first. Remove Curse of Blood; Hex turns a player into a frog for a few seconds." },
      { name = "War Master Voone", encounter = 269, npc = 9237,
        tip = "He throws axes and cleaves. Ranged stay spread; melee stay behind him." },
      { name = "Mor Grayhoof (summoned)", npc = 16080,
        tip = "A druid spirit called with the Brazier of Beckoning in Voone's room (Dungeon Set 2 quest). He heals himself and changes forms; interrupt the heals." },
      { name = "Mother Smolderweb", encounter = 270, npc = 10596,
        tip = "Keep her facing away: her stun is a frontal cone. Her poison stacks on the tank; the Mother's Milk player lets her poison them on purpose." },
      { name = "Urok Doomhowl (event)", encounter = 271, npc = 10584,
        tip = "Put Omokk's Head and the Roughshod Pike on the tribute pile to call him. Ogre waves come first; tank Urok away from ranged, who must avoid his fear." },
      { name = "Quartermaster Zigris", encounter = 272, npc = 9736,
        tip = "He nets and stun-bombs, and drinks a healing potion: stun or interrupt it." },
      { name = "Halycon", encounter = 274, npc = 10220,
        tip = "The worg mother in her den. Clear the pups and worgs around her first; she hits hard." },
      { name = "Gizrul the Slavener", encounter = 273, npc = 10268,
        tip = "Runs in once Halycon dies. He frenzies, so keep a tranquilize or a tank cooldown ready." },
      { name = "Overlord Wyrmthalak", encounter = 275, npc = 9568,
        tip = "At half health two elite dragonkin join. Control them, kill the boss, then the adds. Loot General Drakkisath's Command." },
    },
    sources = { "https://www.wowhead.com/forever/zone=1583", qdb } }, {
    accept(4701, helendis, "Helendis Riverhorn at Morgan's Vigil wants the worg Halycon put down."),
    accept(4862, kibler, "Kibler at Flame Crest wants spider eggs."),
    accept(4729, kibler, "He also gives you a cage for a worg pup."),
    accept(4866, john, "Ragged John, nearby, wants you poisoned by Mother Smolderweb."),
    enter(name, brm, "In Blackrock Mountain take the upper path and climb to the Spire's portal."),
  }, {
    accept(4867, nil, "Warosh, a troll near the start, gives you his scroll."),
    objective(4867, nil, "Loot Omokk's Head from Highlord Omokk and take the Roughshod Pike from its rack on the bridge route. At Urok's Tribute Pile beyond Mother Smolderweb, use the head with the pike in your bags. Defeat the ogre waves, then Urok, and loot Warosh's Mojo.", "Warosh's Mojo"),
    finish(4867, nil, "Return to Warosh."),
    accept(5001, nil, "Bijou, a gnome near the spider halls, lost her belongings."),
    objective(5001, nil, "Her belongings are on a crate near Mother Smolderweb.", "Bijou's Belongings"),
    finish(5001, nil, "Bring Bijou her belongings."), accept(5002, nil, "Take Bijou's information to Marshal Maxwell."),
    objective(4862, nil, "Loot spider eggs in the spider halls.", "15 Spire Spider Eggs"),
    objective(4866, nil, "Let Mother Smolderweb poison you, then go straight back to Ragged John.", "Poisoned by Mother Smolderweb"),
    withItem(12262, objective(4729, nil, "Use the cage on Bloodaxe Worg Pups near Halycon.", "Caged Worg Pup")),
    objective(4701, nil, "Kill Halycon in the worg kennels.", "Halycon"),
    tip("Drakkisath's orders", "Wyrmthalak drops General Drakkisath's Command. Keep it; the Upper Blackrock Spire guide picks it up."),
  }, {
    finish(4866, john, "Ragged John cures you; go to him while still poisoned."),
    finish(4862, kibler), finish(4729, kibler), finish(4701, helendis),
    finish(5002, maxwell), accept(5081, maxwell, "Maxwell's own mission is another Lower Spire run: Voone, Omokk and Wyrmthalak."),
    objective(5081, nil, "On your next run, kill War Master Voone, Highlord Omokk and Overlord Wyrmthalak.", "War Master Voone", "Highlord Omokk", "Overlord Wyrmthalak"),
    finish(5081, maxwell),
  })
end

-- Upper Blackrock Spire. Needs the Seal of Ascension; Ridgewell's clasp and Drakkisath's demise.
do
  local name = "Upper Blackrock Spire"
  local bs = on.steppes
  local ridgewell = on.stormwind("Count Remington Ridgewell", 76.94, 47.83)
  local mayara = bs("Mayara Brightwing", 84.84, 69.12)
  local maxwell = bs("Marshal Maxwell", 84.74, 69.02)
  local haleh = on.winterspring("Haleh", 54.55, 51.2)
  local malyfous = on.winterspring("Malyfous Darkhammer", 60.99, 38.78)
  need(4766, "Mayara Brightwing", 60, 57)
  need(4764, "Doomrigger's Clasp", 60, 57, 4766)
  need(4765, "Delivery to Ridgewell", 60, 57, 4764)
  fromItem(5089, 12780, "General Drakkisath's Command", 60, 55)
  need(5102, "General Drakkisath's Demise", 60, 55, 5089)
  need(5160, "The Matron Protectorate", 60, 57)
  need(5047, "Finkle Einhorn, At Your Service!", 60, 55)
  add({ id = "dungeon-upper-blackrock-spire", title = name, zone = M.searing, levels = { 58, 60 }, instanceID = 229,
    instance = "Blackrock Spire", links = { "dungeon-lower-blackrock-spire" },
    bosses = {
      { name = "Pyroguard Emberseer", encounter = 3062, npc = 9816,
        tip = "Clear the room, then three or more of you click the Blackrock Altar. Kill the Incarcerators with area damage; he breaks free after. Melee watch Fire Nova." },
      { name = "Solakar Flamewreath", npc = 10264,
        tip = "Touching the egg wakes waves of whelps and handlers before him. Hold them on the tank and use area damage." },
      { name = "Goraluk Anvilcrack", npc = 10899,
        tip = "A hard-hitting ogre whose Backhand stuns the tank; a second player taunts during the stun." },
      { name = "Jed Runewatcher (rare, may be absent)", npc = 10509,
        tip = "A rare that patrols Goraluk's room. A plain melee fight; tank him against a wall." },
      { name = "Warchief Rend Blackhand and Gyth", encounter = 3063, npc = 10429, finishName = "Warchief Rend Blackhand",
        targets = { "Gyth", "Warchief Rend Blackhand" },
        tip = "The event sends many waves before Gyth lands with Rend. Fight near the door so the waves come in a line; kill Gyth, then Rend." },
      { name = "The Beast", encounter = 3068, npc = 10430,
        tip = "Fireballs, fear and a knockback. Tank him in the corridor so nobody is feared into packs. Skin his body afterward to reveal Finkle Einhorn." },
      { name = "Lord Valthalak (summoned)", encounter = 3070, npc = 16042,
        tip = "Called with the Brazier of Beckoning in The Beast's room (Dungeon Set 2 quest). Kill his adds at once: their channel kills its target. Shadow Bolt Volley from 40%." },
      { name = "General Drakkisath", encounter = 3069, npc = 10363,
        tip = "Control or pull his two Chromatic Elite Guards first. Conflagration disables the tank, so a second tank or a kiter takes over; ranged spread for Flamestrike." },
    },
    sources = { "https://www.wowhead.com/forever/zone=1583", qdb } }, {
    tip("Seal of Ascension", "Upper Spire needs a Seal of Ascension from Vaelan in Lower Blackrock Spire. One group member with the seal opens the door."),
    accept(4766, ridgewell, "Count Remington Ridgewell in Stormwind Keep sends you to Mayara."),
    finish(4766, mayara, "Mayara Brightwing is at Morgan's Vigil."), accept(4764, mayara),
    withItem(12780, accept(5089, nil, "Use General Drakkisath's Command if you looted it in Lower Blackrock Spire.")),
    finish(5089, maxwell), accept(5102, maxwell, "Maxwell wants General Drakkisath dead."),
    enter(name, brm, "Climb to the Spire's portal in Blackrock Mountain. The Upper Spire door is at the start, past the first ramps."),
  }, {
    objective(4764, nil, "Doomrigger's Clasp sits in a chest along the way to Rend.", "Doomrigger's Clasp"),
    accept(5160, nil, "After Rend and Gyth, talk to Awbee on the ledge beyond the stadium and finish the dialogue. Accept the quest to receive Awbee's Scale."),
    accept(5047, nil, "After The Beast dies, have the group's skinner skin it to reveal Finkle Einhorn. Talk to him and finish his dialogue to receive the quest and the flesh sample."),
    objective(5102, nil, "Kill General Drakkisath in his hall.", "General Drakkisath"),
  }, {
    finish(4764, mayara), accept(4765, mayara), finish(4765, ridgewell),
    finish(5102, maxwell),
    finish(5160, haleh, "Haleh lives at Mazthoril in Winterspring."),
    finish(5047, malyfous, "Malyfous Darkhammer is at the Everlook forge."),
  })
end

-- Dire Maul: East. Feathermoon, the Lariss Pavilion and Rabine Saturna's Felvine.
do
  local name = "Dire Maul: East"
  local fe = on.feralas
  local goodman = on.stormwind("Crier Goodman", 56.39, 74.09)
  local latronicus = fe("Latronicus Moonspear", 30.38, 46.17)
  local azj = fe("Azj'Tordin", 76.91, 37.35)
  local rabine = on.moonglade("Rabine Saturna", 51.69, 45.1)
  need(7494, "Feathermoon Stronghold", 57, 54)
  need(7488, "Lethtendris's Web", 57, 54, 7494)
  need(7441, "Pusillin and the Elder Azj'Tordin", 58, 54)
  need(5526, "Shards of the Felvine", 60, 56, 5527)
  B.breadcrumb(7494, 7488)
  add({ id = "dungeon-dire-maul-east", title = name, zone = M.feralas, levels = { 55, 60 }, instanceID = 429, instance = "Dire Maul",
    links = { "dungeon-dire-maul-west", "dungeon-dire-maul-north" },
    bosses = {
      { name = "Pusillin", encounter = 2792, npc = 14354,
        tip = "An imp who runs off when you speak to him. Chase him through the halls; he fights at the end with his imps." },
      { name = "Zevrim Thornhoof", encounter = 343, npc = 11490,
        tip = "His Sacrifice stuns and drains one player. After he dies, talk to Ironbark in the Conservatory and ask him to open the door to Alzzin." },
      { name = "Hydrospawn", encounter = 344, npc = 13280,
        tip = "A water elemental. His Riptide and knockback scatter the group; tank him against a wall." },
      { name = "Lethtendris", encounter = 345, npc = 14327,
        tip = "Kill her pimgib imp first. She casts Shadow Bolt Volley; spread and interrupt." },
      { name = "Alzzin the Wildshaper", encounter = 346, npc = 11492,
        tip = "He changes form often. Kill his adds and keep moving with him. Use the Reliquary on the Felvine after he dies." },
      { name = "Isalien (summoned)", npc = 16097,
        tip = "A night elf spirit called with the Brazier of Beckoning in Alzzin's hall (Dungeon Set 2 quest). Hold her hippogryph Empyrean apart and interrupt her spells." },
    },
    sources = { "https://www.wowhead.com/forever/zone=2557", qdb } }, join(copy("silithus-59", { 5527 }), copy("silithus-60", { 5527 }), {
    accept(5526, rabine, "Rabine wants a shard of the Felvine sealed in the Reliquary."),
    accept(7494, goodman, "Crier Goodman in Stormwind's Trade District announces the Feathermoon call."),
    finish(7494, latronicus, "Latronicus Moonspear commands Feathermoon Stronghold."),
    accept(7488, latronicus),
    accept(7441, azj, "Azj'Tordin waits at the Lariss Pavilion in eastern Feralas."),
    uncertain(enter(name, dmDoor, "Ride to the ruined city in central Feralas. The East wing's portal is in the courtyard reached from the Broken Commons."),
      "Wing entrance positions from the classic map; check in game."),
  }), {
    objective(7441, nil, "Talk to Pusillin at every stop as you chase him through the halls. At his last stop, speak again to start the fight; kill him and loot his book and Crescent Key.", "Azj'Tordin's Book of Incantations"),
    objective(7488, nil, "Kill Lethtendris and loot her web.", "Lethtendris's Web"),
    withItem(18539, objective(5526, nil, "Kill Alzzin, loot a Felvine Shard from the vine behind him, then use the Reliquary of Purity in your bags to seal it.", "Sealed Reliquary of Purity")),
  }, {
    finish(7441, azj), finish(7488, latronicus), finish(5526, rabine),
  })
end

-- Dire Maul: West. The pylons, Immol'thar and the Athenaeum.
do
  local name = "Dire Maul: West"
  local runethorn = on.feralas("Scholar Runethorn", 31.65, 43.45)
  need(7482, "Elven Legends", 60, 54)
  need(7461, "The Madness Within", 60, 56)
  need(7462, "The Treasure of the Shen'dralar", 60, 56, 7461)
  add({ id = "dungeon-dire-maul-west", title = name, zone = M.feralas, levels = { 57, 60 }, instanceID = 429, instance = "Dire Maul",
    links = { "dungeon-dire-maul-east", "dungeon-dire-maul-north" },
    bosses = {
      { name = "Tendris Warpwood", encounter = 350, npc = 11489,
        tip = "A treant with heavy roots and stuns. Tank him near the courtyard door and heal through the roots." },
      { name = "Illyanna Ravenoak", encounter = 347, npc = 11488,
        tip = "A hunter with a pet bear. Kill or crowd control the bear; she volleys the group." },
      { name = "Magister Kalendris", encounter = 348, npc = 11487,
        tip = "Interrupt his Mind Blast and dispel his Shadow Word: Pain." },
      { name = "Immol'thar", encounter = 349, npc = 11496,
        tip = "Shut down the five pylons first. He summons eyes of Immol'thar; kill them and avoid his Trample." },
      { name = "Prince Tortheldrin", encounter = 361, npc = 11486,
        tip = "In the Athenaeum. He whirlwinds, knocks players back with Arcane Blast and pulls kiters back to him; keep healers ready." },
      { name = "Lord Hel'nurath (warlock ritual)", encounter = 2793, npc = 14506,
        tip = "Only comes in the warlock's Dreadsteed ritual. The group keeps the ritual going while the warlock leads; tank him away from the casters." },
      { name = "Tsu'zee (rare, may be absent)", encounter = 2794, npc = 11467,
        tip = "A stealthed rogue rare. Her Gouge and Blind break the tank's hold; keep a second player ready to pick her up." },
    },
    sources = { "https://www.wowhead.com/forever/zone=2557", qdb } }, {
    accept(7482, runethorn, "Scholar Runethorn at Feathermoon wants news of Kariel Winthalus."),
    uncertain(enter(name, dmDoor, "Ride to the ruined city in central Feralas. The West wing's portal is in the Capital Gardens courtyard."),
      "Wing entrance positions from the classic map; check in game."),
  }, {
    accept(7461, nil, "The Shen'dralar Ancient in the gardens wants Immol'thar freed and destroyed, and Prince Tortheldrin with him."),
    objective(7461, nil, "Kill the guardians at the five pylons, then Immol'thar in his prison, then Prince Tortheldrin in the Athenaeum.", "Immol'thar", "Prince Tortheldrin"),
    finish(7461, nil, "Return to the Shen'dralar Ancient."),
    accept(7462, nil, "Kill Prince Tortheldrin, then look for the treasure in the Athenaeum."),
    finish(7462, nil, "Open the Treasure of the Shen'dralar in the Athenaeum."),
    uncertain(objective(7482, nil, "Kariel Winthalus's spirit is in the Athenaeum library. Speak to him.", "Kariel Winthalus"),
      "Some guides do Elven Legends in the Gordok wing; check where Kariel is."),
  }, {
    finish(7482, runethorn),
  })
end

-- Dire Maul: North. The Gordok ogres and the tribute run.
do
  local name = "Dire Maul: North"
  need(5528, "The Gordok Taste Test", 60, 57)
  need(7703, "Unfinished Gordok Business", 60, 56)
  need(5525, "Free Knot!", 60, 57)
  need(5518, "The Gordok Ogre Suit", 60, 56)
  add({ id = "dungeon-dire-maul-north", title = name, zone = M.feralas, levels = { 57, 60 }, instanceID = 429, instance = "Dire Maul",
    links = { "dungeon-dire-maul-west", "dungeon-dire-maul-east" },
    bosses = {
      { name = "Guard Mol'dar", encounter = 362, npc = 14326,
        tip = "For the tribute run, leave the guards alive. If you fight him, face his cleave away." },
      { name = "Stomper Kreeg", encounter = 363, npc = 14322,
        tip = "A drunk ogre. If fought, his whirlwind hits melee." },
      { name = "Guard Fengus", encounter = 364, npc = 14321,
        tip = "Tribute run: leave him alive. Otherwise tank him away from patrols." },
      { name = "Guard Slip'kik", encounter = 365, npc = 14323,
        tip = "Use the Ogre Suit or freeze trap to slip past him for the tribute; otherwise a plain fight." },
      { name = "Captain Kromcrush", encounter = 366, npc = 14325,
        tip = "He calls two ogre guards at low health. Save cooldowns for that." },
      { name = "Cho'Rush the Observer", encounter = 367, npc = 14324,
        tip = "A caster beside King Gordok. Interrupt him but leave him alive: once the King dies he turns friendly and crowns your group." },
      { name = "King Gordok", encounter = 368, npc = 11501,
        tip = "Focus him while Cho'Rush lives; his Mortal Strike and War Stomp need a steady tank. The ogres then crown your group." },
    },
    sources = { "https://www.wowhead.com/forever/zone=2557", qdb } }, {
    tip("Ogre suit", "Knot Thimblejack in the wing sews a Gordok Ogre Suit. Pack 4 Bolts of Runecloth, 8 Rugged Leather and 2 Rune Thread if your group wants one."),
    uncertain(enter(name, dmDoor, "Ride to the ruined city in central Feralas. The Gordok wing's portal is on the north side of the courtyard."),
      "Wing entrance positions from the classic map; check in game."),
  }, {
    tip("Tribute run", "Leave the guards alive and kill only King Gordok for the tribute chest. Any guard you kill makes the chest smaller. Stay in the wing until he falls: the chest only pays players who were there."),
    accept(5525, nil, "Knot Thimblejack sits in chains in the wing and wants the Gordok Shackle Key."),
    objective(5525, nil, "The Gordok guards carry the Gordok Shackle Key; loot it as you clear.", "Gordok Shackle Key"),
    finish(5525, nil, "Unlock Knot's shackles with the key."),
    accept(5518, nil, "Freed, Knot offers to sew a Gordok Ogre Suit from your cloth, leather, thread and some Ogre Tannin."),
    objective(5518, nil, "The Ogre Tannin is in a basket inside the wing; only one of you can take it.",
      "4 Bolts of Runecloth", "8 Rugged Leather", "2 Rune Thread", "Ogre Tannin"),
    finish(5518, nil, "Hand Knot the materials for the suit."),
    accept(5528, nil, "After King Gordok falls, Stomper Kreeg offers a taste test."),
    finish(5528, nil, "Try the brew and turn the quest in to Kreeg."),
    accept(7703, nil, "Captain Kromcrush wants the Gauntlet of Gordok Might; Prince Tortheldrin in the West wing has it."),
    uncertain(objective(7703, nil, "Kill Prince Tortheldrin in Dire Maul West and take the gauntlet from the chest.", "Gauntlet of Gordok Might"),
      "The gauntlet's chest is in the West wing; open that guide."),
    finish(7703, nil, "Bring the gauntlet back to Kromcrush."),
  })
end

-- Scholomance. Light's Hope, Chillwind Camp and Caer Darrow; Ras Frostwhisper's chain runs through Stratholme.
do
  local name = "Scholomance"
  local betina = on.epl("Betina Bigglezink", 71.66, 49.94)
  local leonid = on.epl("Leonid Barthalomew the Revered", 71.89, 48.29)
  local weldon = on.wpl("Weldon Barov", 43.45, 83.73)
  local eva = on.wpl("Eva Sarkhoff", 70.22, 73.71)
  local marduke = on.wpl("Magistrate Marduke", 70.57, 74.11)
  need(5529, "Plagued Hatchlings", 58, 55)
  need(5343, "Barov Family Fortune", 60, 52)
  need(5382, "Doctor Theolen Krastinov, the Butcher", 60, 55)
  need(5515, "Krastinov's Bag of Horrors", 60, 55, 5382)
  need(5384, "Kirtonos the Herald", 60, 55, 5515)
  need(5461, "The Human, Ras Frostwhisper", 60, 57, 5384)
  need(5462, "The Dying, Ras Frostwhisper", 60, 57, 5461)
  need(5463, "Menethil's Gift", 60, 57, 5462)
  need(5464, "Menethil's Gift", 60, 57, 5463)
  need(5465, "Soulbound Keepsake", 60, 57, 5464)
  need(5466, "The Lich, Ras Frostwhisper", 60, 57, 5465)
  add({ id = "dungeon-scholomance", title = name, zone = M.wpl, levels = { 57, 60 }, instanceID = 289, instance = name,
    links = { "dungeon-stratholme" },
    bosses = {
      { name = "Kirtonos the Herald (summoned)", encounter = 2805, npc = 10506,
        tip = "Placing the Blood of Innocents on the porch brazier calls him. Tank him with your back to a wall so Wing Flap can't throw anyone out; dispel Dominate Mind." },
      { name = "Jandice Barov", encounter = 2804, npc = 10503,
        tip = "She splits into many images. Area damage clears them; find the real one and burn her." },
      { name = "Rattlegore", encounter = 2811, npc = 11622,
        tip = "A bone giant whose stun drops the tank's threat: let the tank build threat first. He drops the Viewing Room Key." },
      { name = "Marduk Blackpool", encounter = 2809,
        tip = "On the balcony above the Viewing Room; he turns hostile once a Dawn's Gambit is used. Melee watch Shadow Shield, which hurts attackers, and stay out of his cleave." },
      { name = "Vectus", encounter = 2813, npc = 10432,
        tip = "On the same balcony. Dawn's Gambit, placed in the Viewing Room, turns the students below into skeletons and wakes him; move out of his Flamestrikes." },
      { name = "Ras Frostwhisper", encounter = 2810, npc = 10508,
        tip = "Interrupt his casts and tank him facing away so Freeze hits nobody else; his Fear can pull packs, so clear the room. Use the Soulbound Keepsake on him for Ras's quest first." },
      { name = "Kormok (summoned)", encounter = 3055, npc = 16118,
        tip = "Called with the Brazier of Beckoning in Ras's room (Dungeon Set 2 quest). He raises bone minions and mages; kill the mages and use area damage on the minions." },
      { name = "Doctor Theolen Krastinov", encounter = 2802, npc = 11261,
        tip = "One of the six side rooms. He enrages at half health and knocks the tank away; save cooldowns for the second half." },
      { name = "Lorekeeper Polkelt", encounter = 2808, npc = 10901,
        tip = "His disease stacks on the tank; cure it." },
      { name = "Lady Illucia Barov", encounter = 2806, npc = 10502,
        tip = "Clear her room and fight away from the doorway." },
      { name = "Lord Alexei Barov", encounter = 2807,
        tip = "Control or kill his two bodyguards first. Ranged and healers stay at range from his Unholy Aura." },
      { name = "The Ravenian", encounter = 2812, npc = 10507,
        tip = "Tramples and cleaves, and his knockback drops threat; the tank faces him away and taunts after each knockback." },
      { name = "Instructor Malicia", encounter = 2803, npc = 10505,
        tip = "Interrupt or dispel her Heal and Renew; dispel her Corruption and Slow." },
      { name = "Darkmaster Gandling", encounter = 2801, npc = 1853,
        tip = "Appears once the six side bosses are dead. Interrupt Arcane Missiles and decurse. He sends players to a locked side room: they kill its adds to get out." },
    },
    sources = { "https://www.wowhead.com/forever/zone=2057", qdb } }, {
    tip("Skeleton Key", "Scholomance needs the Skeleton Key from the Chillwind Camp key chain. One key holder opens the door for everyone."),
    accept(5529, betina, "Betina Bigglezink at Light's Hope Chapel wants the plagued hatchlings cleared."),
    accept(5343, weldon, "Weldon Barov at Chillwind Camp wants his family's deeds."),
    accept(5382, eva, "Eva Sarkhoff waits by the Caer Darrow ruins with her husband. Ask why she is here and finish every page of her story to reveal the quest."),
    enter(name, at("Caer Darrow", 69.4, 72.8, M.wpl), "Cross to Caer Darrow and enter the Scholomance through the castle's crypt with your key."),
  }, {
    objective(5529, nil, "Kill the plagued hatchlings in the dragon nests past the first halls.",
      "20 Plagued Hatchlings"),
    objective(5382, nil, "Kill Doctor Theolen Krastinov, then burn the Remains of Eva and Lucien Sarkhoff in his room.", "Doctor Theolen Krastinov", "Remains burned"),
    objective(5343, nil, "Loot the four deeds from the Barov family members and the chests in their rooms.",
      "Deed to Caer Darrow", "Deed to Brill", "Deed to Tarren Mill", "Deed to Southshore"),
    finish(5382, eva, "Step outside to Eva Sarkhoff if you want to keep going in the same run."),
    accept(5515, eva), objective(5515, nil, "Kill Jandice Barov and loot Krastinov's bag.", "Krastinov's Bag of Horrors"),
    finish(5515, eva), accept(5384, eva, "Eva gives you the Blood of Innocents for Kirtonos."),
    withItem(13523, objective(5384, nil, "Place the Blood of Innocents in the brazier on the porch and kill Kirtonos.", "Kirtonos the Herald")),
  }, {
    finish(5384, eva), finish(5529, betina), finish(5343, weldon),
    accept(5461, marduke, "Magistrate Marduke, beside Eva, starts the Ras Frostwhisper chain."),
    objective(5461, at("Stromgarde", 22.5, 65.8, M.arathi), "Search the ruins of Stromgarde in the Arathi Highlands for the Keepsake of Remembrance.", "Keepsake of Remembrance"),
    finish(5461, marduke), accept(5462, marduke),
    finish(5462, leonid, "Leonid Barthalomew is in Light's Hope Chapel."), accept(5463, leonid),
    finish(5463, nil, "In Stratholme, place the Keepsake on Menethil's Gift, the unholy ground of the dead side."),
    accept(5464, nil, "Take the Soulbound Keepsake back."),
    finish(5464, leonid), accept(5465, leonid), finish(5465, marduke), accept(5466, marduke),
    withItem(13752, objective(5466, nil, "On your next Scholomance run, use the Soulbound Keepsake on Ras Frostwhisper, then kill him.", "Human Head of Ras Frostwhisper")),
    finish(5466, marduke),
  })
end

-- Stratholme. Light's Hope pickups, Egan by the gate and Tirion's painting.
do
  local name = "Stratholme"
  local epl = on.epl
  local alen = epl("Caretaker Alen", 69.93, 53.72)
  local egan = epl("Egan", 11.36, 26.6)
  local zverenhoff = epl("Duke Nicholas Zverenhoff", 71.63, 50.09)
  local betina = epl("Betina Bigglezink", 71.66, 49.94)
  local smokey = epl("Smokey LaRue", 70.88, 48.43)
  local leonid = epl("Leonid Barthalomew the Revered", 71.89, 48.29)
  local tyrosus = epl("Lord Maxwell Tyrosus", 71.9, 48.41)
  local tirion = epl("Tirion Fordring", 5.2, 35.6)
  local renfray = on.wpl("Artist Renfray", 65.77, 75.37)
  need(5281, "The Restless Souls", 60, 55)
  need(5282, "The Restless Souls", 60, 55, 5281)
  need(5251, "The Archivist", 60, 55)
  fromItem(5262, 13250, "The Truth Comes Crashing Down", 60, 55, 5251)
  need(5263, "Above and Beyond", 60, 55, 5262)
  need(5264, "Lord Maxwell Tyrosus", 60, 55, 5263)
  need(5265, "The Argent Hold", 60, 55, 5264)
  local argentHold = epl("The Argent Hold", 71.96, 48.41)
  need(5212, "The Flesh Does Not Lie", 60, 55)
  need(5213, "The Active Agent", 60, 55, 5212)
  need(5214, "The Great Ezra Grimm", 60, 55)
  need(5243, "Houses of the Holy", 60, 55)
  need(5848, "Of Love and Family", 60, 52, 5846)
  local prep = join(copy("plaguelands-57", { 5542, 5543, 5544, 5742, 5781, 5845 }),
    copy("plaguelands-58", { 5845, 5846 }), {
    accept(5848, renfray, "Renfray describes where the painting hangs in Stratholme."),
    accept(5281, alen, "Caretaker Alen at Light's Hope wants Egan found."),
    accept(5251, zverenhoff, "Duke Nicholas Zverenhoff wants Archivist Galford dead."),
    accept(5212, betina, "Betina wants plagued flesh samples."),
    accept(5214, smokey, "Smokey LaRue wants a box of Ezra Grimm's tobacco."),
    accept(5243, leonid, "Leonid wants Stratholme's holy water."),
    finish(5281, egan, "Egan waits outside Stratholme's gate."), accept(5282, egan, "He gives you a blaster for the restless souls."),
    enter(name, at("Stratholme gate", 26.5, 10.4, M.epl),
      "The main gate leads to the living side (Scarlet Bastion). The service gate on the east side leads to the dead side and Baron Rivendare."),
  })
  add({ id = "dungeon-stratholme", title = name, zone = M.epl, levels = { 57, 60 }, instanceID = 329, instance = name,
    links = { "dungeon-scholomance" },
    bosses = {
      { name = "The Unforgiven", encounter = 472, npc = 10516,
        tip = "Non-elite ghosts spawn when he is pulled. Kill them, then the boss." },
      { name = "Ezra Grimm", encounter = 2797,
        tip = "Opening the tobacco box in his smoke shop calls him. Fight him in the shop doorway and loot the tobacco after." },
      { name = "Timmy the Cruel", encounter = 474, npc = 10808,
        tip = "Appears after the market's undead are cleared. A heavy hitter who enrages; keep the tank topped up." },
      { name = "Hearthsinger Forresten (rare, may be absent)", encounter = 473, npc = 10558,
        tip = "A ghostly bard. Enchanting Lullaby sleeps a player and Multi-Shot hits several: spread out and tank him away from other packs." },
      { name = "Skul (rare, may be absent)", encounter = 2799, npc = 10393,
        tip = "A skeletal mage rare. Interrupt his Frostbolts and keep moving out of his frost spells." },
      { name = "Postmaster Malown", encounter = 2798, npc = 11143,
        tip = "Opening the third postbox with the Key to the City calls him with three Undead Postmen. Shackle or turn the postmen, kill the rest, then Malown; dispel his fear." },
      { name = "Cannon Master Willey", encounter = 475, npc = 10997,
        tip = "He calls Crimson Riflemen: control or burn them, and fire the room's cannons at them. Healers keep away from him so the adds don't run to them." },
      { name = "Archivist Galford", encounter = 477, npc = 10811,
        tip = "In the archive. Burning Winds can hit anyone, tank included; spread healing. Burn the archive after he dies for Zverenhoff's quest." },
      { name = "Malor the Zealous", encounter = 476, npc = 11032,
        tip = "Clear the Scarlet halls around him first. He hits hard and heals; interrupt his Holy Light." },
      { name = "Crimson Hammersmith", encounter = 2796, npc = 11120,
        tip = "Spawns when someone clicks the pattern on the floor. Click it only between pulls and only if a blacksmith needs him." },
      { name = "Balnazzar", encounter = 478, npc = 10813,
        tip = "Grand Crusader Dathrohan turns into Balnazzar at 40% health. Tank him mid-room; dispel Deep Sleep, outrange Psychic Scream and control any charmed player." },
      { name = "Jarien and Sothos (summoned)", npc = 16101, targets = { "Jarien", "Sothos" },
        tip = "Two spirits called with the Brazier of Beckoning in Balnazzar's room (Dungeon Set 2 quest). Tank both; Mortal Strike is the main threat." },
      { name = "Magistrate Barthilas", encounter = 482,
        tip = "Tank him facing a wall: Mighty Blow knocks back and Crowd Pummel hits everyone near. He drops the Key to the City. Opening the service gate sends him to the back." },
      { name = "Stonespine (rare, may be absent)", encounter = 2800, npc = 10809,
        tip = "A gargoyle that patrols between the first two ziggurats. Pull him clear; the tank uses a defensive for his bleed." },
      { name = "Baroness Anastari", encounter = 479, npc = 10436,
        tip = "Atop a ziggurat. Bring a possessed player to half health to break Possess; decurse Banshee Curse and expect Silence." },
      { name = "Nerub'enkan", encounter = 480, npc = 10437,
        tip = "Atop a ziggurat. Clear nearby undead first, then use area damage on his scarabs; the tank holds threat through the webs." },
      { name = "Maleki the Pallid", encounter = 481, npc = 10438,
        tip = "Atop a ziggurat. Ice Tomb freezes the tank and he turns on someone else: keep them alive. Interrupt Frostbolt and Drain Life." },
      { name = "Ramstein the Gorger", encounter = 483, npc = 10439,
        tip = "Appears when the abominations in Slaughter Square are dead. Knockout turns him to the second on threat; keep a taunt ready." },
      { name = "Black Guard Swordsmith", encounter = 2795, npc = 11121,
        tip = "Spawns when someone clicks the pattern on the floor. Click it only between pulls and only if a blacksmith needs him." },
      { name = "Baron Rivendare", encounter = 484, npc = 10440,
        tip = "The door closes when he pulls and opens again when he dies or resets. Mortal Strike on the tank, Unholy Aura on melee: kill his skeletons before Death Pact heals him. Opening the Gauntlet Gate starts a 45 minute timer for his prisoner." },
    },
    sources = { "https://www.wowhead.com/forever/zone=2017", qdb } }, prep, {
    withItem(13289, objective(5282, nil, "Use Egan's Blaster on ghostly citizens, then again on the souls that break free.", "15 Restless Souls freed")),
    objective(5212, nil, "Any creature in the city can drop plagued flesh.", "10 Plagued Flesh Samples"),
    objective(5243, nil, "Search the supply crates through the streets for holy water.", "5 Stratholme Holy Water"),
    objective(5214, nil, "Ezra Grimm's smoke shop is on the living side. Open the tobacco box to call him, kill him and loot the tobacco.", "Grimm's Premium Tobacco"),
    objective(5848, nil, "In the Scarlet Bastion, the painting hangs behind the twin moons painting.", "Of Love and Family"),
    objective(5251, nil, "Kill Archivist Galford and burn the Scarlet Archive.", "Archivist Galford", "Scarlet Archive"),
    tip("Head of Balnazzar", "Loot the Head of Balnazzar and keep it. It starts its quest once The Archivist is handed in."),
  }, {
    finish(5282, egan), finish(5214, smokey), finish(5243, leonid), finish(5212, betina),
    accept(5213, betina, "Betina's follow-up needs Scourge data from the dead side's ziggurats."),
    finish(5251, zverenhoff), withItem(13250, accept(5262, zverenhoff, "Use the Head of Balnazzar now.")),
    finish(5262, zverenhoff), accept(5263, zverenhoff, "Zverenhoff now wants Baron Rivendare."),
    objective(5213, nil, "On a dead-side run, search the ziggurats for new Scourge data.", "Scourge Data"),
    objective(5263, nil, "On a dead-side run, kill Baron Rivendare and take his head.", "Head of Baron Rivendare"),
    finish(5213, betina), finish(5263, zverenhoff), accept(5264, zverenhoff), finish(5264, tyrosus, "Lord Maxwell Tyrosus is inside the chapel."),
    accept(5265, tyrosus, "Tyrosus opens the Argent Hold for you."), finish(5265, argentHold, "Open the Argent Hold beside him and choose your reward."),
    finish(5848, tirion, "Bring the painting to Tirion Fordring at his hut."),
  })
end
