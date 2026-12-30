-- The journal's storybook voice: a line of lore for every land, the prose that opens each chapter,
-- the book's preface, words for your closest companion, and a few moments of their own (your first
-- mount, a new home, an inn's fire, the milestones of the road). Our own wording, ASCII only.
local _, ns = ...
local J = ns.journey
local Q = ns.quests
local function try(...) return Q.try(...) end

local Lr = {}
J.lore = Lr

-- One or two lines per land, as a book would open a chapter set there.
Lr.ZONES = {
  ["Elwynn Forest"] = { "Green hills, quiet farms and a forest that hums with bees. Every hero has to start somewhere.",
    "Under the oaks of Elwynn, the road to everything begins.",
    "Kobolds in the mines, wolves at the treeline and a lake as still as glass.", "Farm bells, abbey bells, and a city gate just down the road." },
  ["Westfall"] = { "Golden fields gone to seed, scarecrows that walk, and a people asking who will help them now.",
    "Wind over empty farmland, and a red bandana behind every haystack.",
    "Dust on the road, a lighthouse on the cliff and trouble under every farmhouse.", "The harvest failed, the farmers left, and the scarecrows kept watch alone." },
  ["Redridge Mountains"] = { "Red cliffs over a blue lake, a town on the bridge and orcs in the hills.",
    "Lakeside farms, gnolls in the hills and a town that could use a hero.",
    "Fishing boats on the lake and blackrock smoke over the ridge.", "A bridge town holding its breath, waiting for the next raid." },
  ["Duskwood"] = { "A forest where the sun forgot to rise. Lock the door and keep the lantern lit.",
    "Crows, cobwebs and a graveyard that will not stay quiet.",
    "The trees lean in to listen, and the wolves don't hunt alone.", "Darkshire's lamps burn all day, and nobody asks why." },
  ["Dun Morogh"] = { "Snow to the knees, ale by the fire, and troggs where the mines used to be.",
    "Frost on the beard and fire in the forge: the mountain makes its folk sturdy.",
    "Gnomes in exile, dwarves at the gate, and snow that never quite melts.", "A cold welcome and a warm hearth, the dwarven way." },
  ["Loch Modan"] = { "A great dam, a deep loch and the smell of pipe smoke over the water.",
    "Fishermen, dwarven sentries and the long shadow of the Stonewrought Dam.",
    "Sheep on the hills, trolls in the caves and a lighthouse on the water.", "Quiet roads, good fishing and kobolds who did not get the message." },
  ["Wetlands"] = { "Mud, rot and raptors. Even the frogs here look tired.",
    "Drowned roads, broken dams and something large moving in the reeds.",
    "Mud to the ankle, crocolisks to the knee, and a road that never dries.", "An old fortress in the mist, and dragons sleeping in the hills." },
  ["Teldrassil"] = { "A world tree's crown, wrapped in old magic and older vows.",
    "Soft light through ancient leaves, and a quiet that makes you whisper.",
    "Every path winds under leaves as big as roofs.", "Owls in the branches, cats in the grass and a sea of clouds below." },
  ["Darkshore"] = { "A long grey coast where old ruins whisper and the sea keeps its secrets.",
    "Mist rolls off the water, and the old elven stones remember everything.",
    "Tides, ruins and a lighthouse watching an empty sea.", "Grey sand, old furbolg dens and ships that never came home." },
  ["Ashenvale"] = { "An ancient forest where every tree is watching, and some of them fight back.",
    "Moss, shrines and the long war between the forest and the axe.",
    "Glades of silver light where every footstep sounds too loud.", "Sentinels in the branches, and axes ringing at the forest's edge." },
  ["Stonetalon Mountains"] = { "Stone, smoke and saws: a mountain bleeding where the goblins cut it.",
    "High peaks, deep scars and harpies screaming from the cliffs.",
    "A long climb to the peak, and the wind wants you off it.", "Where the mountain still stands green, it stands defiant." },
  ["Durotar"] = { "Red earth, hard sun and harder people. Nothing here is given.",
    "Cactus, scorpids and a wind that tastes of iron.",
    "Dry hills, sharp rocks and a capital of iron at the end of the road.", "The sea is warm, the sun is hot, and the boars are angry." },
  ["Mulgore"] = { "Wide grass under wide skies, where the wind carries the drums of the plains.",
    "Rolling plains and gentle streams, where the Earth Mother still listens.",
    "Kodo trails in the grass and mesas rising like sleeping giants.", "Simple tents, wise elders and the smell of cookfires on the plains." },
  ["Tirisfal Glades"] = { "Grey trees, cold light and the dead who refuse to rest.",
    "Mist over dead fields, and the Undercity's lamps far below.",
    "The bells of a dead city still toll in the fog.", "Pumpkins, plague and the lonely spires of the old monastery." },
  ["Silverpine Forest"] = { "Pines and fog, and howling in the hills.",
    "Grey wolves, grey trees and the grey walls of Shadowfang above it all.",
    "Old roads, old ghosts and the smell of the sea through the pines.", "A lake in the forest, and something walking under the water." },
  ["The Barrens"] = { "Dust to the horizon, lions in the grass and a crossroads at the heart of it all.",
    "So much land, so little shade.",
    "Thorn hills, dry riverbeds and a sky that never ends.", "Zhevra at a gallop, raptors in the reeds and dust in every pocket." },
  ["Hillsbrad Foothills"] = { "Orchards and farms caught between two flags.",
    "Apple carts, old farms and a quiet war just over the hill.",
    "Green fields, a mill wheel turning and a ruined fort on the hill.", "A pleasant place to farm, if you ignore the war." },
  ["Alterac Mountains"] = { "Frozen passes and fallen kings. Ogres hold what men lost.",
    "Snow, ruin and the ghosts of a crown that betrayed its own.",
    "Wolves on the passes and a fallen capital under the snow.", "Cold stone and colder ambition." },
  ["Arathi Highlands"] = { "Old stone circles and older grudges on the windswept highlands.",
    "Wind over the grass, and the stones of the first human kingdom.",
    "A wall of stone across the valley, and raptors on the open grass.", "Broken towers, trolls in the hills and a farm worth fighting for." },
  ["Thousand Needles"] = { "Pillars of rock like a stone forest, and a long fall below every bridge.",
    "Stone spires in the sun, and long drops between them.",
    "Wind through the spires and the slow call of the kodo.", "Every bridge sways, and every pillar has its own small kingdom." },
  ["Desolace"] = { "A land of bones and ash, where centaur tribes wage endless war.",
    "Dust and bones and the endless thunder of kodo herds.",
    "The ground is grey, the bones are grey, and the centaur are always angry.", "Shadow and dust, broken towers and old magic in the stones." },
  ["Stranglethorn Vale"] = { "Jungle heat, pirate ships and tigers in the trees. Watch your back.",
    "Every vine hides a panther, and every panther has friends.",
    "Troll ruins in the trees and a goblin port full of pirates.", "Hunters come here for trophies. The jungle hunts them back." },
  ["Dustwallow Marsh"] = { "Mist, mud and the shadow of a black dragon over the swamp.",
    "Mosquitoes the size of sparrows, and something worse in the fog.",
    "A human fortress on an island, and a swamp that swallows boots.", "Crocolisks, rotting docks and a great black wing over the water." },
  ["Badlands"] = { "Cracked earth and the bones of giants, baking under a merciless sun.",
    "Dust devils, dragonkin and a sky the colour of rust.",
    "Canyons, ogres and the burned bones of dragons.", "Nothing grows here but trouble and copper ore." },
  ["Swamp of Sorrows"] = { "A drowned land of grief, where the trees weep into black water.",
    "Still black water, and old sorrows under every root.",
    "Grey mist over still water, and a temple sunk beneath it.", "Even the lizards here look like they're mourning something." },
  ["Feralas"] = { "Giant trees, wild beasts and the broken halls of the highborne.",
    "Moss-hung giants of the forest, and ogres in the ruins of the elves.",
    "Green as Stranglethorn, wet as the Wetlands and twice as old.", "Ancient elven halls, swallowed by forest and haunted by pride." },
  ["The Hinterlands"] = { "Green hills where gryphons nest and trolls guard their temples.",
    "Wild forest, high nests and the drums of the Witherbark at night.",
    "Owlbeasts in the woods and dwarves keeping the old roads.", "A wild, high country where the sky feels close." },
  ["Tanaris"] = { "Sand, sun and a goblin city that sells everything, including water.",
    "Dunes to the edge of sight, and pirates on the coast.",
    "Sand worms, pirate coves and a long walk between wells.", "The sun is relentless, and the goblins charge for shade." },
  ["Searing Gorge"] = { "Ash falls like snow over a pit of fire and chains.",
    "Slag, smoke and the hammering of the Dark Iron at their forges.",
    "A pit of fire and iron, and a mountain full of enemies.", "The air shimmers, the ground smoulders, and the chains never stop." },
  ["Blasted Lands"] = { "Red sky, scorched earth and a dark portal humming with old war.",
    "A wound in the world, still red and still open.",
    "Ash, rock and the long shadow of an old invasion.", "Even the wind here sounds angry." },
  ["Un'Goro Crater"] = { "A lost world of steaming jungle, where the ground shakes under every footstep.",
    "Dinosaurs, glowing crystals and plants that would like to eat you.",
    "Hot springs, giant footprints and an ooze in every pool.", "A crater where the world is younger and much, much hungrier." },
  ["Azshara"] = { "Autumn colours over drowned palaces. Beautiful, and full of ghosts.",
    "Broken columns by a lonely sea, still dreaming of a queen.",
    "Red trees, blue water and broken stairs climbing to nowhere.", "A coast of ruins, where the naga still remember their queen." },
  ["Felwood"] = { "A poisoned forest, glowing sickly green. Breathe lightly.",
    "Corruption in every root, and satyrs dancing where the dryads sang.",
    "The trees are wrong, the water is wrong, and the beasts are worse.", "A green glow at night, and nothing good comes out of it." },
  ["Burning Steppes"] = { "Black rock and red fire under the shadow of the mountain.",
    "Fire on the hills and the black dragonflight in the smoke.",
    "Embers on the wind and orcs in the black hills.", "The ground is warm underfoot, and the sky is never clear." },
  ["Western Plaguelands"] = { "Fields of the dead and farms that remember being alive.",
    "Empty farms, crows on the fences and the dead tilling the fields.",
    "Scarlet banners on the hill, and the dead in the fields below.", "A land of wheat and plague, and a few brave people holding on." },
  ["Eastern Plaguelands"] = { "The heart of the plague. Even the light seems tired here.",
    "Bone and blight to the horizon, and a few stubborn souls holding the line.",
    "The rot runs deep, but a light still burns at the chapel.", "Bones in the rivers and ghouls in the woods. Keep moving." },
  ["Winterspring"] = { "Snow, silence and the howl of wind over frozen falls.",
    "Crystal snow and frostsabers, and a goblin town keeping warm.",
    "Hot springs steam in the snow, and furbolgs guard the passes.", "White hills, blue ice and the cold that never lets go." },
  ["Silithus"] = { "A desert buzzing with things that should stay buried.",
    "Sand, wind and the hum of a hive under your feet.",
    "Twisted crystals in the sand, and clicking in the dark.", "The edge of the world, guarded by things with too many legs." },
  ["Deadwind Pass"] = { "Dead trees, a dead wind and a tower that stares back.",
    "No birds sing here. Even the crows keep their distance.",
    "Silence, stone and a tower nobody should climb.", "The air is still, and the shadows move anyway." },
  ["Moonglade"] = { "A quiet glade where druids gather and the moon is always near.",
    "Soft grass, silver water and peace that the rest of the world forgot.",
    "A lake of silver light, and the sound of wings over the trees.", "Even the wolves here seem at peace." },
  ["Stormwind City"] = { "White stone, blue banners and the busiest bank in the kingdom.",
    "Canals, cathedral bells and a king's banners over every street.",
    "Trade carts, guards on every corner and the smell of fresh bread.", "The heart of the kingdom, rebuilt in stone and stubbornness." },
  ["Ironforge"] = { "A city carved into the mountain, loud with hammers and louder with stories.",
    "The Great Forge roars, and the tram rumbles somewhere far below.",
    "Under the mountain, the forge never cools and the ale never runs dry.", "Hammers, gossip and the best auction house under any mountain." },
  ["Darnassus"] = { "Moonwells, quiet paths and a temple open to the stars.",
    "Wisps drift between the boughs, and the sentinels never sleep.",
    "Old trees, still water and the temple bells at dusk.", "A city grown, not built, and older than it looks." },
  ["Orgrimmar"] = { "Spikes, smoke and drums. A city built to stand.",
    "Every street a shout, every shop a fortress, every orc ready.",
    "Red walls, iron spikes and the war drums that never stop.", "A city of the strong, built in a valley of hard stone." },
  ["Thunder Bluff"] = { "Tents high on the mesas, where the wind is always singing.",
    "Lifts creak, totems watch, and the plains stretch on forever below.",
    "Four mesas, one people, and the drums carry from peak to peak.", "Above the plains, close to the sky, and far from trouble." },
  ["Undercity"] = { "Below the ruins of a fallen capital, the Forsaken keep their own counsel.",
    "Green water, dark halls and apothecaries who ask no questions.",
    "A city under a city, where the lamps burn green.", "Dark tunnels, quiet streets and the queen's eye on everything." },
  ["Zephras Isle"] = { "A sky-touched island, all wind and wings, where the Skyborne first learn to fly.",
    "Wind over cliff and wave: a cradle for those born to the sky.",
    "Clouds below, open sky above, and a long first leap ahead.", "The isle where wings are tested, and the wind is the teacher." },
  ["Riverglades"] = { "River country of reeds and slow water, where every bend hides a camp.",
    "Green banks, cold fords and old trails along the water.",
    "Mist on the river at dawn, and something always moving in the reeds." },
  ["Shen'dralas"] = { "Old elven pride among broken stones, and magic that never quite faded.",
    "Pale towers and quiet halls, still keeping the secrets of the highborne.",
    "Ruins too proud to fall, and keepers too proud to leave." },
  ["Mount Hyjal"] = { "The world tree's mountain, green and ancient and watchful.",
    "Old forests on high slopes, where the druids keep their oldest vigil.",
    "A sacred mountain, scarred by an old war and slowly healing." },
}

local function pick(list, seed) return J.pick(list, seed) end
local function fill(text, vars) return J.fill(text, vars) end

-- A line about a land, or nil (the same line every time for the same land).
function Lr.zoneLine(name)
  if type(name) ~= "string" then return nil end
  local lines = Lr.ZONES[name]
  return lines and pick(lines, name) or nil
end

-- Numbers the way a storyteller says them.
local WORDS = { "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve" }
local function say(n)
  n = tonumber(n) or 0
  if n == 0 then return "no" end
  return WORDS[n] or ns.thousands(n)
end
Lr.say = say
local function count(n, one, many)
  n = tonumber(n) or 0
  return say(n) .. " " .. (n == 1 and one or (many or (one .. "s")))
end
local function capital(s) return (s:gsub("^%l", string.upper)) end
local function joinNames(list)
  if #list == 0 then return nil end
  if #list == 1 then return list[1] end
  return table.concat(list, ", ", 1, #list - 1) .. " and " .. list[#list]
end

-- A few sentences for a chapter, from its moments and Stats' record of the level.
function Lr.chapterProse(l, events, rec, current)
  local n = { quest = 0, death = 0, boss = 0, dungeon = 0, pal = 0, rez = 0, craft = 0, auction = 0, close = 0, flight = 0,
    elite = 0, chain = 0, rare = 0, pvp = 0, camp = 0, wipe = 0 }
  local zones, seen, pals, dungeons = {}, {}, {}, {}
  for _, e in ipairs(events) do
    local k = e.k
    if k == "chain" or k == "elite" then n.quest = n.quest + 1 end
    if n[k] then n[k] = n[k] + 1 end
    if k == "pal" and e.s then pals[#pals + 1] = e.s:match("with (.+)$") or e.s:match("Met (.-) on") end
    if k == "dungeon" and e.s then dungeons[#dungeons + 1] = e.s end
    local zn = e.m and J.landOf(e.m)
    if zn and not seen[zn] then seen[zn] = true; zones[#zones + 1] = zn end
  end
  local quests = rec and tonumber(rec.quests) or n.quest
  local foes = rec and tonumber(rec.kills) or 0
  local deaths = rec and tonumber(rec.deaths) or n.death
  local seed = "chapter" .. l
  local out = {}
  -- where
  if #zones > 2 then
    out[#out + 1] = fill(pick({ "The road ran long this time: %a%, and on to %b%.", "This chapter wandered from %a% to %b%." }, seed),
      { a = zones[1], b = zones[#zones] })
  elseif #zones == 2 then
    out[#out + 1] = fill(pick({ "The story moved between %a% and %b%.", "Half in %a%, half in %b%." }, seed), { a = zones[1], b = zones[2] })
  elseif #zones == 1 then
    out[#out + 1] = fill(pick({ "%a% was home for this chapter.", "All of it happened in %a%.", "%a% kept you busy." }, seed), { a = zones[1] })
  end
  -- the work
  if quests > 0 and foes > 0 then
    out[#out + 1] = fill(pick({ "It was %q% finished and %f% fallen that made it so.", "It took %q% and %f% to earn the next step.",
      "On the list: %q% to see through and %f% to face." }, seed .. "w"), { q = count(quests, "quest"), f = count(foes, "foe") })
  elseif quests > 0 then
    out[#out + 1] = capital(count(quests, "quest")) .. " finished, " .. (quests == 1 and "one promise kept." or "each one a promise kept.")
  elseif foes > 0 then
    out[#out + 1] = capital(count(foes, "foe")) .. " fell before you."
  end
  -- the deeper roads
  if n.boss > 0 or n.dungeon > 0 then
    out[#out + 1] = n.boss > 0 and ("Below ground, " .. count(n.boss, "great foe") .. " fell" .. (n.wipe > 0 and ", though not at the first try." or "."))
      or "You went down into the dark, and came back out."
  end
  if n.elite > 0 then out[#out + 1] = "You took on " .. (n.elite == 1 and "an elite" or count(n.elite, "elite")) .. " and walked away." end
  if n.rare > 0 then out[#out + 1] = "A rare beast crossed your path, and lost." end
  if n.pvp > 0 then out[#out + 1] = "Steel met steel with the other faction." end
  -- the falls
  if deaths == 0 and (quests + foes) >= 10 then
    out[#out + 1] = pick({ "Not once did you fall.", "You never once saw the spirit healer.", "Nobody laid you low." }, seed .. "d")
  elseif deaths == 1 then
    out[#out + 1] = pick({ "You fell once, and got back up.", "One fall, one long walk back." }, seed .. "d")
  elseif deaths > 1 then
    out[#out + 1] = "You fell " .. say(deaths) .. " times, and each time you got back up."
  end
  if n.close > 0 then out[#out + 1] = "At least once it came down to a sliver of health." end
  -- the company and the rest of life
  local names = joinNames(pals)
  if names then out[#out + 1] = names .. " shared the road." end
  if n.rez > 0 then out[#out + 1] = "Someone raised you when it mattered." end
  if n.craft > 0 then out[#out + 1] = "Between the battles there was work at the bench." end
  if n.auction > 0 then out[#out + 1] = "The auction house saw you more than once." end
  if n.camp > 0 then out[#out + 1] = "There was a fire, and a moment to rest by it." end
  if n.flight > 0 then out[#out + 1] = "New wings carried you further." end
  if current then out[#out + 1] = pick({ "The chapter is still being written.", "The ink here is still wet.", "And the page is not finished yet." }, seed .. "c") end
  -- keep it to a few sentences: the first, then the most telling
  local keep = {}
  for i, s in ipairs(out) do
    if i <= 5 or (current and i == #out) then keep[#keep + 1] = s end
  end
  return table.concat(keep, " ")
end

-- The book's preface on the Story page: the whole journey so far in a paragraph.
function Lr.preface(j, V)
  if type(j) ~= "table" or #j.events == 0 then return nil end
  local first = j.events[1]
  local zone = first and first.m and J.landOf(first.m)
  local lands = #j.order
  local totals = V and V.totals or {}
  local days = math.max(1, math.floor(((J.now() or 0) - (tonumber(j.started) or 0)) / 86400) + 1)
  local parts = {}
  parts[1] = "This is the story of " .. (V and V.name or "a hero") .. (V and V.className ~= "" and (", " .. (V.race ~= "" and (V.race .. " ") or "") .. V.className) or "")
    .. ", begun " .. (zone and ("in " .. zone .. " ") or "") .. (days == 1 and "today." or (say(days) .. " days ago."))
  if lands > 1 then parts[#parts + 1] = "Since then the road has crossed " .. count(lands, "land") .. "." end
  local q, k = tonumber(totals.quests) or 0, tonumber(totals.kills) or 0
  if q + k > 0 then parts[#parts + 1] = "There have been " .. count(q, "quest") .. " and " .. count(k, "foe") .. " along the way." end
  local d = tonumber(j.deaths) or 0
  parts[#parts + 1] = d == 0 and "Not a single fall yet." or ("There have been " .. count(d, "fall") .. ", and every time, you rose.")
  parts[#parts + 1] = "What follows is written as it happened, newest first."
  return table.concat(parts, " ")
end

-- A line about your closest companion.
function Lr.companionLine(name, rec)
  local secs = tonumber(rec and rec.seconds) or 0
  local lines = secs >= 36000 and { "Some friendships are forged in fire. This one was forged in a great many fires.",
      "Where you went, they went. That says everything." }
    or secs >= 7200 and { "A good companion makes a long road short.", "Shoulder to shoulder through more than one hard day." }
    or { "Every friendship starts with a single invite.", "The start of something, perhaps." }
  return pick(lines, name)
end

----------------------------------------------------------------------------
-- First visits to the great cities
----------------------------------------------------------------------------
local CITIES = {
  ["Stormwind City"] = "Walked through the great gates of Stormwind City for the first time",
  ["Ironforge"] = "Stepped into the warm, loud halls of Ironforge for the first time",
  ["Darnassus"] = "Crossed the bridge into Darnassus, quiet beneath the great tree",
  ["Orgrimmar"] = "Passed under the spiked gates of Orgrimmar for the first time",
  ["Thunder Bluff"] = "Rode the lift up to Thunder Bluff and saw the plains from the clouds",
  ["Undercity"] = "Descended into the Undercity beneath the ruins of Lordaeron",
}
function J.firstVisitLine(name)
  return CITIES[name]
end

----------------------------------------------------------------------------
-- Moments of the road: a first mount, a new home, an inn's fire, milestones
----------------------------------------------------------------------------
J.ICON.mount, J.ICON.home, J.ICON.rest, J.ICON.milestone = "Ability_Mount_RidingHorse", "INV_Misc_Rune_01", "Spell_Nature_Sleep",
  "INV_Misc_Ribbon_01"
J.KEEP.mount, J.KEEP.milestone = true, true

local MOUNT = { "Saddled up for the first time and rode out of %zone%: the world just got smaller",
  "Rode out of %zone% on your own mount at last. Walking is for other people now",
  "Your own mount, at last: the roads of %zone% flew by", "Climbed into the saddle in %zone% and felt the wind for the first time",
  "No more walking: you rode out of %zone% on four legs that were not your own" }
for _, s in ipairs({ "Saddled up in %zone% and never looked back",
  "The first gallop out of %zone%: wind, speed, joy" }) do MOUNT[#MOUNT + 1] = s end
local HOME = { "Made %place% your home: the hearthstone knows the way back now", "Settled on %place% as home, for now",
  "Bound your hearthstone to %place%", "Hung up your cloak at %place%: home, for a while", "Told the innkeeper at %place% to keep a bed ready",
  "Home is wherever the hearthstone says. Today it says %place%" }
for _, s in ipairs({ "Called %place% home and meant it",
  "Left the hearthstone set at %place%, where the beds are soft" }) do HOME[#HOME + 1] = s end
local REST = { "Warmed your hands by the fire at %place% after a long road", "Rested your feet at %place%",
  "Took a seat by the hearth at %place% and listened to the talk", "Ordered something warm at %place% and let the road wait",
  "Heard a bard murder a good song at %place%, and enjoyed it anyway", "Slept under a real roof at %place% for once",
  "Traded rumours over a mug at %place%" }
for _, s in ipairs({ "Shook the dust off at %place% and slept like a stone",
  "Put your feet up at %place% and let the world turn",
  "Listened to the fire crackle at %place%",
  "Shared a table and a story at %place%" }) do REST[#REST + 1] = s end
local REST_GAP = 7200 -- seconds between two inn moments

-- Milestones: { key, thresholds, line(n) }
local MARKS = {
  { "quests", { 50, 100, 250, 500, 750, 1000 }, { "The %n%th quest of your journey, done. The notice boards know you now",
    "%n% quests handed in. Somewhere a quest giver is running out of problems",
    "Quest number %n%, done. The yellow exclamation marks have started to look friendly",
    "%n% promises kept since the journal began", "The %n%th quest: your quest log has seen things",
    "%n% quests behind you, and the road still full of them" } },
  { "kills", { 100, 500, 1000, 2500, 5000, 10000 }, { "%n% foes defeated on the road so far, and counting",
    "%n% fallen foes. The wilds have started to whisper your name", "Foe number %n% went down. You've stopped keeping score. The journal hasn't",
    "%n% foes overcome since the first page", "%n% fights won. The blade needs a whetstone, and maybe a rest",
    "%n% enemies behind you. Not one of them got a second chance" } },
  { "miles", { 5, 10, 25, 50, 100 }, { "%n% miles walked since the journal began. The boots are holding up",
    "%n% miles on foot. The cobbler would be proud", "Another milestone on the road: %n% miles, one step at a time",
    "%n% miles walked. The soles are thinner, the legs are stronger", "%n% miles of road behind you, and the map keeps getting bigger",
    "Somewhere around mile %n%, the road started to feel like home", "%n% miles. A blister for every one of them, near enough" } },
  { "deaths", { 10, 25, 50, 100 }, { "Fell for the %n%th time. Still standing, in the end",
    "Death number %n%. The spirit healer has started saving you a seat", "%n% deaths, and %n% returns. The stubborn kind of hero",
    "The %n%th trip to the graveyard. You know the way by heart", "%n% times fallen, %n% times back up" } },
}

local function journal() return J.data() end

local function counts()
  local st = ns.stats and select(2, ns.stats.data())
  if ns.settingsLost or not st then st = ns.stats and (ns.stats.data()) end
  local t = st and st.totals or {}
  local j = journal()
  return { quests = tonumber(t.quests) or 0, kills = tonumber(t.kills) or 0,
    miles = math.floor((tonumber(j.walked) or 0) / 1760), deaths = tonumber(j.deaths) or 0 }
end

-- Each milestone fires once, when a count crosses it; the first reading only seeds.
function Lr.checkMarks()
  local j = journal()
  j.marks = type(j.marks) == "table" and j.marks or {}
  local now = counts()
  for _, m in ipairs(MARKS) do
    local key, value = m[1], now[m[1]]
    local passed = 0
    for _, t in ipairs(m[2]) do if value >= t then passed = t end end
    if j.marks[key] == nil then
      j.marks[key] = passed
    elseif passed > (tonumber(j.marks[key]) or 0) then
      j.marks[key] = passed
      local lines = type(m[3]) == "table" and m[3] or { m[3] }
      J.add("milestone", fill(J.rotate and J.rotate(lines, key, passed) or lines[1], { n = ns.thousands(passed) }), nil,
        { n = key .. ":" .. passed })
    end
  end
end

-- The first time you sit on your own mount (once per journal). The game says "mounted" on a flight
-- path too, so a taxi (now or in the last 30 s) never counts, and the saddle has to hold for two
-- readings at least 4 s apart: the first one only notes it.
Lr.MOUNT_HOLD, Lr.TAXI_GRACE = 4, 30
local function onTaxi()
  local t = try(UnitOnTaxi, "player")
  return t == true or t == 1
end
function Lr.checkMount()
  local j = journal()
  if j.mounted then return end
  local t = J.now()
  if onTaxi() then Lr.lastTaxi, Lr.mountSeen = t, nil; return end
  local up = try(IsMounted)
  if not (up == true or up == 1) or (J.inInstance and J.inInstance()) then Lr.mountSeen = nil; return end
  if Lr.lastTaxi and t - Lr.lastTaxi < Lr.TAXI_GRACE then return end
  if not Lr.mountSeen then
    Lr.mountSeen = t
    ns.after(Lr.MOUNT_HOLD + 0.5, function() pcall(Lr.checkMount) end)
    return
  end
  if t - Lr.mountSeen < Lr.MOUNT_HOLD then return end
  j.mounted = true
  local zone = J.zoneName()
  J.add("mount", fill(pick(MOUNT, zone), { zone = zone }))
end

-- Journals from before the taxi check may hold a flight written as the first ride: take it out once,
-- and the next real ride writes it again.
function Lr.fixMount(j)
  if j.mountFix == 1 then return end
  j.mountFix = 1
  local kept = {}
  for _, e in ipairs(j.events or {}) do if e.k ~= "mount" then kept[#kept + 1] = e end end
  if #kept ~= #(j.events or {}) then
    j.events = kept
    J.version = (J.version or 0) + 1
  end
  j.mounted = nil
end

-- A card as a big moment goes into the book, so you watch the story being written: one at a time,
-- Lr.CARD_GAP (20 s) apart; in combat the newest waits for the next tick out of it. The level-up
-- banner and the profession cards already tell levels and caps. db.noJourneyCards turns it off.
Lr.CARD_GAP = 20
Lr.CARD_KINDS = { boss = "A boss falls", first = "A first", rare = "A rare foe", mount = "Your own mount", chain = "A story ends",
  dungeon = "Into the deep", run = "A dungeon run", pvp = "Blood and honour", bg = "A battleground", zone = "A new land",
  death = "A fall", close = "A close call", wipe = "A wipe", elite = "An elite falls", milestone = "A milestone", home = "A new home",
  guild = "A guild", duel = "A duel", rez = "Saved", upgrade = "Better gear", mirth = "A funny thing happened", title = "A new title" }
-- Kinds with a label above (the recap uses it) that never show a card.
Lr.NO_CARD = { jubilee = true }
function Lr.announce(e)
  if type(e) ~= "table" or not Lr.CARD_KINDS[e.k] or Lr.NO_CARD[e.k] or ns.db().noJourneyCards then return end
  if e.k == "upgrade" and (tonumber(e.iq) or 0) < 3 then return end
  if try(InCombatLockdown) or (try(UnitAffectingCombat, "player")) then Lr.pendingCard = e; return end
  local t = J.now()
  if Lr.lastCard and t - Lr.lastCard < Lr.CARD_GAP then Lr.pendingCard = e; return end
  Lr.lastCard, Lr.pendingCard = t, nil
  local text = e.s or ""
  if #text > 64 then text = text:sub(1, 61) .. "..." end
  local l = tonumber(e.l) or J.level()
  ns.showCard("A NEW LINE IN YOUR JOURNEY", "Chapter " .. (J.roman and J.roman(l) or l) .. "  -  level " .. l,
    { { J.ICON[e.k] or J.ICON.quest, Lr.CARD_KINDS[e.k], text } }, function()
      if J.openChapter then J.openChapter(l) end
      ns.openTab("journey")
    end, { tab = "journey" })
end
function Lr.flushCard()
  local e = Lr.pendingCard
  if not e or try(InCombatLockdown) then return end
  if Lr.lastCard and J.now() - Lr.lastCard < Lr.CARD_GAP then return end
  Lr.pendingCard = nil
  Lr.announce(e)
end
do
  local add = J.add
  J.add = function(...)
    local e = add(...)
    local ok, err = pcall(Lr.announce, e)
    if not ok and not Lr.errored then Lr.errored = true; ns.sayAs("journey", "journey error: " .. Q.plain(err)) end
    return e
  end
end

-- "Last time on your journey...": the first login after a break (Lr.RECAP_GAP since the journal last
-- ticked) shows a card with the last session's biggest moments and says it in chat. j.seen = the last
-- 10 s tick, j.sessionAt = when that session began; a journal without them recaps its last busy day.
-- db.noJourneyRecap turns it off (Journey > Map > YOUR JOURNAL).
Lr.RECAP_GAP, Lr.RECAP_DELAY = 900, 12
local RECAP_WEIGHT = { mount = 10, boss = 9, chain = 8, dungeon = 8, run = 8, rare = 8, first = 7, elite = 7, bg = 7, pvp = 6,
  level = 6, zone = 5, death = 5, close = 5, wipe = 5, milestone = 5, duel = 4, rez = 4, guild = 4, upgrade = 4, home = 3,
  cap = 6, quest = 1, mirth = 4, title = 5, standing = 4, learned = 2, discover = 1, holiday = 5 }
local RECAP_LABEL = { level = "A new level", quest = "A quest", cap = "A craft mastered", discover = "A new place", learned = "New abilities" }
local RECAP_OPEN = { "Last time on your journey", "Previously, in your story", "When last we left you", "The story so far" }

-- The moments of the last session: { events, from, to } or nil.
function Lr.lastSession(j)
  local list = j.events or {}
  if #list == 0 then return nil end
  local from, to = tonumber(j.sessionAt), tonumber(j.seen)
  if not (from and to) then
    to = tonumber(list[#list].t) or 0
    from = to - 6 * 3600
  end
  local out = {}
  for _, e in ipairs(list) do
    local t = tonumber(e.t) or 0
    if t >= from and t <= to + 60 then out[#out + 1] = e end
  end
  if #out == 0 then return nil end
  return { events = out, from = from, to = to }
end

-- The recap: an opening, one sentence, and up to four rows { icon, label, text } in the order they happened.
function Lr.recap(j)
  local s = Lr.lastSession(j)
  if not s then return nil end
  local lands, landSeen, quests, deaths, lo, hi = {}, {}, 0, 0, nil, nil
  for _, e in ipairs(s.events) do
    local land = e.m and J.landOf and J.landOf(e.m)
    if land and not landSeen[land] then landSeen[land] = true; lands[#lands + 1] = Q.plain(land) end
    if e.k == "quest" or e.k == "chain" then quests = quests + 1 end
    if e.k == "death" then deaths = deaths + 1 end
    local l = tonumber(e.l)
    if l then lo, hi = math.min(lo or l, l), math.max(hi or l, l) end
  end
  local bits = {}
  if #lands > 0 then
    local shown = {}
    for i = 1, math.min(3, #lands) do shown[i] = lands[i] end
    if #lands > 3 then shown[#shown + 1] = count(#lands - 3, "other land") end
    bits[#bits + 1] = "you walked " .. joinNames(shown)
  end
  if lo and hi and hi > lo then bits[#bits + 1] = "rose from level " .. lo .. " to " .. hi end
  if quests > 0 then bits[#bits + 1] = "finished " .. count(quests, "quest") end
  if deaths > 0 then bits[#bits + 1] = "fell " .. (deaths == 1 and "once" or (deaths == 2 and "twice" or (say(deaths) .. " times"))) end
  if #bits == 0 then bits[1] = "you wrote " .. count(#s.events, "line") .. " in the book" end
  local opening = pick(RECAP_OPEN, "recap" .. s.to)
  local sentence = capital(joinNames(bits)) .. "."
  -- the weightiest moments, one per kind, then put back in order
  local ranked = {}
  for i, e in ipairs(s.events) do
    local w = RECAP_WEIGHT[e.k]
    if w then ranked[#ranked + 1] = { e = e, w = w, i = i } end
  end
  table.sort(ranked, function(a, b) if a.w ~= b.w then return a.w > b.w end return a.i > b.i end)
  local rows, kinds = {}, {}
  for _, r in ipairs(ranked) do
    if #rows >= 4 then break end
    if not kinds[r.e.k] or r.e.k == "boss" then
      kinds[r.e.k] = true
      rows[#rows + 1] = r
    end
  end
  table.sort(rows, function(a, b) return a.i < b.i end)
  local out = {}
  for _, r in ipairs(rows) do
    local text = Q.plain(r.e.s or "")
    if #text > 64 then text = text:sub(1, 61) .. "..." end
    out[#out + 1] = { J.ICON[r.e.k] or J.ICON.quest, Lr.CARD_KINDS[r.e.k] or RECAP_LABEL[r.e.k] or "A moment", text }
  end
  return { opening = opening, sentence = sentence, rows = out, level = hi, events = #s.events }
end

-- Show it (held in combat, after the other login cards); once a session.
function Lr.showRecap()
  local r = Lr.pendingRecap
  if not r then return end
  if try(InCombatLockdown) or (try(UnitAffectingCombat, "player")) then return end
  Lr.pendingRecap = nil
  Lr.lastRecap = r
  if ns.db().noJourneyRecap then return end
  ns.sayAs("journey", r.opening .. "... " .. r.sentence)
  local l = r.level or J.level()
  local rows = r.rows
  if #rows == 0 then rows = { { J.ICON.quest, "Last time", r.sentence } } end
  Lr.lastCard = J.now()
  ns.showCard(r.opening:upper() .. "...", "Chapter " .. (J.roman and J.roman(l) or l) .. "  -  level " .. l, rows, function()
    if J.openChapter then J.openChapter(l) end
    ns.openTab("journey")
  end, { tab = "journey" })
end

-- At login: a break since the last tick starts a new session (a /reload doesn't).
function Lr.startSession(j)
  local t = J.now()
  local seen = tonumber(j.seen)
  if seen and t - seen < Lr.RECAP_GAP then return false end
  local ok, r = pcall(Lr.recap, j)
  j.sessionAt, j.seen = t, t
  if ok and r then
    Lr.pendingRecap = r
    ns.after(Lr.RECAP_DELAY, function() pcall(Lr.showRecap) end)
  end
  return true
end

local function bindPlace()
  local place = try(GetBindLocation)
  if type(place) == "string" and place ~= "" then return Q.plain(place) end
end

local EVENTS = {
  HEARTHSTONE_BOUND = function()
    local j = journal()
    local place = bindPlace()
    if not place or place == j.home then return end
    j.home = place
    J.add("home", fill(pick(HOME, place), { place = place }))
  end,
  PLAYER_UPDATE_RESTING = function()
    local resting = try(IsResting)
    if not (resting == true or resting == 1) then return end
    local j = journal()
    local t = J.now()
    if t - (tonumber(j.lastRest) or 0) < REST_GAP or (J.inInstance and J.inInstance()) then return end
    local place = try(GetSubZoneText)
    if type(place) ~= "string" or place == "" or place == try(GetZoneText) then return end -- a city's streets, not an inn
    j.lastRest = t
    J.add("rest", fill(pick(REST, place .. t), { place = Q.plain(place) }))
  end,
  PLAYER_MOUNT_DISPLAY_CHANGED = function() Lr.checkMount() end,
  PLAYER_CONTROL_LOST = function() if onTaxi() then Lr.lastTaxi, Lr.mountSeen = J.now(), nil end end,
}

local frame
function ns.startJourneyLore()
  if frame then return end
  local j = journal()
  Lr.fixMount(j)
  Lr.startSession(j)
  if j.home == nil then j.home = bindPlace() or false end -- the bind you log in with is not a new home
  frame = CreateFrame("Frame")
  for event in pairs(EVENTS) do pcall(frame.RegisterEvent, frame, event) end
  if ns.perfWatch then ns.perfWatch(frame, "JourneyLore.lua") end
  frame:SetScript("OnEvent", function(_, event, ...)
    local ok, err = pcall(EVENTS[event], ...)
    if not ok and not Lr.errored then Lr.errored = true; ns.sayAs("journey", "journey error: " .. Q.plain(err)) end
  end)
  ns.every(10, function()
    local ok, err = pcall(function()
      journal().seen = J.now()
      Lr.checkMarks(); Lr.checkMount(); Lr.flushCard(); Lr.showRecap()
    end)
    if not ok and not Lr.errored then Lr.errored = true; ns.sayAs("journey", "journey error: " .. Q.plain(err)) end
  end)
end

J.recap = Lr

function ns.journeyLoreDebugLines()
  local j = journal()
  local marks = {}
  for k, v in pairs(type(j.marks) == "table" and j.marks or {}) do marks[#marks + 1] = k .. " " .. tostring(v) end
  table.sort(marks)
  local r = Lr.lastRecap or Lr.pendingRecap
  return { "journey recap: " .. (r and (r.events .. " moments, " .. #r.rows .. " rows: " .. r.sentence) or "none this session")
    .. ", session from " .. tostring(j.sessionAt) .. ", last seen " .. tostring(j.seen),
    "journey lore: home " .. tostring(j.home) .. ", mounted " .. tostring(j.mounted == true) .. ", marks "
    .. (#marks > 0 and table.concat(marks, ", ") or "not read yet") }
end
