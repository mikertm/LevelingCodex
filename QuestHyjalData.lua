-- Shared outdoor alternate for Forever. Source notes: tools/audits/2026-11-28-leveling-30-60.md.
local routes = LevelingCodexQuests
local B = routes.build
local M = B.maps
local hy, ws = B.on.hyjal, B.on.winterspring
local q, accept, finish, action, taxi = B.q, B.accept, B.finish, B.action, B.taxi
local objective, with, withItem = B.objectiveAt, B.with, B.withItem

local ID = "mount-hyjal"
local EVERLOOK = "Everlook, Winterspring"
local FOOTHILLS = "Tainted Foothills, Mount Hyjal"
local SUMMIT = "Summit of Eternity, Mount Hyjal"
local vizzie = ws("Innkeeper Vizzie", 61.36, 38.83)
local evie = ws("Evie Whirlbrew", 60.8, 37.8)
local entrance = ws("Hyjal tunnel", 51, 83.5)
local arrival = hy("Winterspring tunnel", 86.7, 74.3)
local bluebell = hy("Bluebell", 55.1, 82.5)
local fayran = hy("Fayran Elthas", 68.6, 44.1)
local ketharas = hy("Ketharas", 73.3, 81.9)
local kaylaena = hy("Kaylaena Springwhisper", 60.1, 61.2)
local hyacinth = hy("Hyacinth", 54, 84.4)
local fraxinus = hy("Fraxinus", 53.4, 84.3)
local thylaen = hy("Thylaen", 54.8, 84.6)
local crow = hy("Curious Crow", 48.3, 85.7)
local felflick = hy("Felflick", 49.3, 77.2)
local shrubbery = hy(nil, 63, 70.8)
local ashenCamp = hy(nil, 45.8, 69.6)
local eluneth = hy("Eluneth", 18.78, 62.01)
local thisalee = hy("Thisalee Crow", 69, 50)
local sebelia = hy("Sebelia", 70.8, 51.4)
local galvinquam = hy("Galvinquam Leafsyre", 32.9, 54.4)

-- The branch through the Curious Crow opens The Western Post without the elite fights.
q(94479, "One Person's Trash", 56, 54, nil, true)
q(95568, "Seeds for a New Season", 56, 54, nil, true)
q(95569, "Hope for Hatchlings", 56, 54, nil, true)
q(96796, "Woods Workshop", 56, 54, 94479, true)
q(93747, "Violence Into Verdure", 56, 54, 95568, true)
q(93759, "The Bounty of Nature", 56, 54, { 94479, 95568, 95569 }, true)
q(92594, "Kindling, Kinda", 56, 54, nil, true)
q(91754, "Rub Some Dirt In It", 56, 54, nil, true)
q(91755, "Leaves to Ligatures", 56, 54, nil, true)
q(91770, "Bark Bite", 56, 54, { 91754, 91755 }, true)
q(91923, "Celastrus the Bitter", 57, 54, nil, true)
B.elite(91923, "Celastrus the Bitter")
q(92959, "The Dying Ancients", 56, 55, 91770, true)
B.elite(92959, "Sunderbark")
q(95317, "Notation, Notation, Notation", 57, 54, nil, true)
q(95320, "A Curious Question", 57, 54, nil, true)
q(95318, "Taste of Ash", 57, 54, 95320, true)
q(95380, "A Prolific Source", 57, 54, 95317, true)
q(96262, "Prickly Pinecones", 57, 54, 95317, true)
q(95316, "The Experimental Method", 57, 54, { 95380, 96262 }, true)
q(90865, "Eyes of the Watchers", 58, 54, nil, true)
q(96979, "Sacred Refreshment", 57, 54, nil, true)
q(96991, "Trail Assist", 59, 56, 96979, true)
q(93197, "Mending Communications", 58, 56, nil, true)
q(93406, "Unfrozen Deliveries", 56, 56, 93197, true)
q(93269, "Top of the Post", 58, 56, 93406, true)

q(96833, "Venom Maws", 56, 54, nil, true)
q(96830, "Farsight Guided", 57, 54, nil, true)
q(91881, "The Western Post", 57, 54, 95316, true)
q(94782, "The Western Post", 57, 54, 95316, true)
q(92449, "Blight No More", 58, 54, nil, true)
q(95026, "Blight No More", 58, 54, nil, true)
q(92591, "Final Death", 59, 57, nil, true)
q(92592, "Final Death", 59, 57, nil, true)
q(91688, "To the Summit of Eternity", 59, 54, { 92449, 92591 }, true)
q(95248, "To the Summit of Eternity", 59, 54, { 95026, 92592, 94782 }, true)

-- The rest of the zone (2026-12-05 pass against the reference guides' Mount Hyjal 58-60 chapters).
q(92842, "A Cousin Abroad", 56, 54, nil, true)
q(95611, "Rites of Respect", 57, 54, { 93747, 93759 }, true)
q(90487, "Ancient Allies", 57, 54, 95611, true)
q(92008, "Premiere Parts", 57, 54, 96796, true)
q(92009, "Crate Expectations", 57, 54, 92008, true)
q(92011, "Rubble Rummage", 58, 55, 92009, true)
q(92328, "Siegecraft", 58, 55, 92011, true)
q(92329, "Drum Up Trouble", 58, 55, 92328, true)
B.elite(92329, "Ghansurok")
q(95319, "Crystalline Collection", 57, 54, 95318, true)
q(96321, "The Dying God", 57, 54, nil, true)
q(96131, "An Oldstone But An Old Friend", 57, 54, 96321, true)
q(95378, "The Hydra's Head", 57, 54, 95319, true)
q(95379, "A Revenge So Sweet", 57, 54, 95319, true)
q(96435, "A Fitting End", 57, 54, 95378, true)
q(92612, "Aid from Moonglade", 58, 55, 96131, true)
q(96209, "The Ancient, Orokai", 58, 55, 92612, true)
q(95006, "Stolen Power", 58, 55, 96209, true)
q(93773, "The Pact", 58, 55, 95006, true)
q(96930, "The Capricious Corvid", 58, 55, 93773, true)
q(92171, "Taking to New Heights", 58, 55, 93773, true)
q(96931, "Heading Up the Mountain", 58, 55, 96930, true)
q(96939, "The Balance of Life and Death", 58, 55, 96931, true)
q(96964, "A Clever Creature", 58, 55, 96931, true)
q(96978, "Violent Venison", 58, 55, 96931, true)
q(92702, "Branch Out", 58, 55, nil, true)
q(92064, "Tree Free", 58, 55, 92702, true)
q(96559, "Supply Drop", 58, 55, 92064, true)
q(93383, "Contents Under Pressure", 58, 55, 96559, true)
q(93952, "Balance Through Strength", 58, 55, nil, true)
q(92111, "Of Friend and Fur", 58, 55, 93952, true)
q(93831, "Sweetpaw Jam", 58, 55, 92111, true)
q(91697, "Meet the Elders", 58, 55, 93831, true)
q(93826, "Deal Dread to Deadwood", 58, 55, 91697, true)
q(93827, "Windswept Wards", 58, 55, 91697, true)
q(93825, "Barkbound Blessings", 58, 55, 91697, true)
q(95027, "Feathers in Flight", 58, 55, nil, true)
q(92609, "Feathers in Flight", 58, 55, nil, true)
q(90702, "Disturbed Grave", 58, 55, nil, true)
q(93615, "Kits and Cats", 58, 55, nil, true)
q(92015, "Area Denial Skunks", 58, 55, nil, true)
q(92014, "Fox Hole", 58, 55, 92015, true)
q(96992, "Resupply", 58, 55, 92014, true)
q(92593, "Avalanche of Corruption", 59, 56, 96992, true)
q(96494, "Gathering Storm", 59, 56, 92593, true)
q(96529, "A Shaw Deal", 59, 56, 96494, true)
q(96676, "Unsealing Blackthorne Pact", 59, 56, 96529, true)
q(92317, "Stolen Life", 58, 55, 96939, true)
q(96957, "Bone Sweet Bone", 58, 55, 96939, true)
q(92100, "Anywhere But Here", 58, 55, nil, true)
q(96550, "Battle Recall", 58, 55, 92100, true)
q(90750, "More Work?", 58, 55, 92449, true)
q(95218, "More of the Same", 58, 55, 90750, true)
q(94832, "Belle's Ring", 58, 55, 95218, true)
q(96077, "Belle's Ring", 58, 55, 94832, true)
q(96674, "Ewe Wandered Off", 58, 55, nil, true)
q(96145, "Past Wing and Claw", 58, 55, nil, true)
q(92147, "Highfeather Helper", 58, 55, 96145, true)
q(96252, "Tarnished Treasures", 58, 55, 96145, true)
q(96296, "Fetid Corruption", 58, 55, nil, true)
q(92500, "A Bit of the Sky", 58, 55, 92171, true)
q(91883, "Spear of the Skylord", 58, 55, nil, true)
q(93617, "Prey and Predator", 58, 55, 96978, true)
q(92960, "Siphoned Ephemeral Essence", 59, 56, nil, true)
q(96003, "Drawing Down the Malevolent", 59, 56, 92960, true)
q(96025, "As the Crow Flies", 59, 56, 96003, true)
q(95793, "Stemming the Demon Tide", 59, 56, nil, true)
q(96959, "Blademaster's Bonfires", 59, 56, nil, true)
q(97009, "Maerion's Misery", 59, 56, nil, true)
q(97010, "Blind Vengeance", 59, 56, 97009, true)
q(92335, "Ashes of the Legion Ascent", 59, 56, 96964, true)
q(96971, "To Outfox a Demon", 59, 56, 96964, true)
q(90647, "The Staff of the Mountain", 59, 56, 92335, true)
q(93407, "A Thorn in the Paw", 59, 56, nil, true)
q(93547, "A Thorny Solution", 59, 56, 93407, true)
q(93127, "Summit Sentries", 59, 56, 93407, true)
q(96616, "Herbs for the Bruised and Weary", 58, 55, 96830, true)
q(96622, "A Rest Without Pain", 58, 55, 96616, true)
q(91794, "Flags of Our Forebears", 58, 55, nil, true)
B.elite(91794, "the Felguard Sentinels")
q(96998, "Tribal Colors", 59, 56, nil, true)
q(97001, "Sawyer's Legacy", 58, 55, 97000, true)
q(97006, "Notarized Claim", 58, 55, 97001, true)
q(97007, "Wood Remains", 58, 55, 97006, true)

local sources = {
  "https://polestar.guide/guides/50-60/mount-hyjal",
  "https://pullwise.gg/forever/zones/mount-hyjal",
  "https://www.forever-xp.com/quests/zone/mount-hyjal/",
  "https://bytetavern.com/wow-forever-how-to-get-to-mount-hyjal/",
  "https://www.icy-veins.com/wow-forever/news/this-quest-makes-the-run-to-mount-hyjal-in-wow-forever-much-easier/",
  "https://www.playermanual.com/games/world-of-warcraft/forever/leveling-quests/mount-hyjal-first-quest/",
  "https://www.method.gg/wow-forever/get-a-free-18-slot-bag-and-running-speed-trinket-in-wow-forever-hyjal-quest-chain",
  "https://github.com/csdworks/atis-hyjal-56-60-guide/blob/main/RestedXP/AtisHyjalGuide_RXP/AtisHyjalGuide_RXP.lua",
}

-- These travel steps pass on arrival even if the character took a known flight instead.
local function beforeHyjal(step)
  return with({ skipOn = M.hyjal }, step)
end

local function approach(place, text)
  return beforeHyjal(action("goto", place, text))
end

local function chapter(route, faction)
  local a = faction == "ALLIANCE"
  local part = B.objectivePart
  local everlook = a and ws("Maethrya", 62.3, 36.6) or ws("Yugrek", 60.5, 36.3)
  local gate = a and hy("Quintus Wainworth", 79.85, 70.69) or hy("Thark Gorax", 79.9, 70.7)
  local post = a and hy("Sefira Everbright", 15.7, 54.7) or hy("Zet'gan", 13.8, 54.8)
  local intro, western, blight, final, summit =
    a and 96833 or 96830, a and 91881 or 94782, a and 92449 or 95026, a and 92591 or 92592, a and 91688 or 95248
  local feathers = a and 95027 or 92609
  local introEnd = a and ketharas or hy("Ortak Lomgok", 12.9, 52.9)
  local mg = B.on.moonglade
  local dendrite, orokai = mg("Dendrite Starblaze", 56.21, 30.65), mg("Orokai", 41.48, 43.63)
  local nami = ws("Nami", 61.32, 36.91)
  local velician = hy("Velician", 36.73, 78.37)
  local brerufa = hy("Brerufa", 20.58, 71.71)
  local osi, suma = hy("Osi Mistpaw", 21.09, 80.21), hy("Suma Mossmane", 20.82, 79.79)
  local pinespeaker, mistpaw = hy("Elder Pinespeaker", 21.76, 79.39), hy("Elder Mistpaw", 21.78, 78.97)
  local thobon = hy("Thobon Sapclaw", 20.52, 78.8)
  local deadwood = hy(nil, 23.76, 64.08)
  local shallakal, jereman = hy("Shalla'kal", 31.34, 50.31), hy("Jereman", 41.51, 45.38)
  local marrosis, mourning = hy("Marrosis", 27.1, 49.97), hy(nil, 24.33, 54.96)
  local johun = hy("Johun \"Punchy\" Dillas", 43.98, 37.77)
  local omnuron, phoebe = hy("Skylord Omnuron", 54.32, 63.96), hy("Phoebe Highfeather", 54.49, 63.93)
  local harpies = hy(nil, 50.95, 57.85)
  local kalath = hy("Kala'th", 28.68, 43.03)
  local elaena, witherbeard = hy("Elaena Moonwhisper", 43.76, 32.23), hy("Witherbeard", 43.73, 31.91)
  local yashiro, maerion = hy("Yashiro", 49.34, 32.65), hy("Maerion Thaelemaches", 63.32, 25.81)
  local renalard, tiala = hy("Renalard", 60.03, 49.34), hy("Tiala Whitemane", 68.85, 50.6)
  local hounds, daegun = hy(nil, 61.57, 30.52), hy(nil, 50.82, 36.16)
  local ortak, kaltinzan = hy("Ortak Lomgok", 12.94, 52.85), hy("Kal'tinzan", 13.76, 53.05)
  -- Kaylaena's workshop sits on a ledge: the way up starts south-east of it.
  local function up(step) return with({ path = { { 63.63, 65.87 } } }, step) end
  -- The furbolg den west of Malorne's Retreat: Osi and the elders are inside.
  local function den(step) return with({ path = { { 21.02, 74.11 } } }, step) end
  local function A(step) return a and step or false end
  local function H(step) return not a and step or false end

  local list = {
    beforeHyjal(taxi("fly", everlook, EVERLOOK,
      "Make for Everlook. If you already know Tainted Foothills, fly there from Everlook to bypass the gorge.")),
    beforeHyjal(taxi("getfp", everlook, EVERLOOK, "Learn your faction's Everlook flight path before leaving town.")),
    beforeHyjal(accept(92859, evie, "For a safer first crossing, ask Evie for her shrouding potion quest.")),
    beforeHyjal(objective(92859, ws(nil, 57, 39), "Loot chimaera fur and owl feathers in the snow west of Everlook.",
      "5 Chillwind Chimaera Fur", "5 Winterspring Owl Feathers")),
    beforeHyjal(finish(92859, evie)),
    approach(ws("Frostwhisper Gorge", 62.3, 67),
      "Take the road south from Everlook. Give the elite Frostmaul giants space and stay mounted."),
    approach(ws("Darkwhisper Gorge mouth", 60.3, 73),
      "Before the elite demons, drink a Potion of Winterspring Shrouding if you have one and dismiss your pet. The potion reduces detection while you are in Winterspring."),
    approach(ws(nil, 59.2, 76.5), "Follow the gorge floor south, leaving room to pass the Hederine patrols."),
    approach(ws(nil, 61.2, 79.5), "Stay on the downhill path as it bends east. Avoid the side camps."),
    approach(ws(nil, 61.1, 81.5), "Keep to the gorge floor until the path opens west."),
    approach(ws(nil, 58.3, 82.2), "Turn west around the bend in the gorge."),
    approach(ws(nil, 56.6, 80.7), "Follow the passage north-west past the demons."),
    approach(ws(nil, 55.6, 83), "Follow the passage southwest toward the tunnel."),
    approach(ws(nil, 53.5, 84.6), "Continue west around the last bend."),
    approach(entrance, "Enter the tunnel at the far west end of Darkwhisper Gorge. Continue until the map changes to Mount Hyjal."),
    action("goto", arrival, "Once the map reads Mount Hyjal, follow the road west out of the tunnel."),
    A(B.optional(finish(92842, gate, "Hand Quintus the letter from his cousin."))),
    accept(intro, gate),
    accept(94479, hy("Loose Cog", 75.3, 77.4), "Pick up the Loose Cog beside the path to the hermit's cave."),
    finish(94479, ketharas),
    B.optional(finish(91952, ketharas, "Give Ketharas Greta's report on the corruption in Felwood.")),
    accept(95568, ketharas), accept(95569, ketharas), accept(96796, ketharas),
    objective(95568, hy(nil, 75.3, 77.4),
      "Gather seeds from Untainted Flowers on the slopes northeast of the cave.", "10 Untainted Seeds"),
    objective(95569, hy(nil, 75.3, 77.4), "Look for owl eggs on the same slopes.", "12 Hyjal Owl Eggs"),
    finish(95568, ketharas), finish(95569, ketharas),
    accept(93747, ketharas), accept(93759, ketharas),
    objective(93759, hy(nil, 72.5, 78.0), "Hunt Hyjal Stags and dig up Scarlet Dart Tubers on the slopes north and south of the cave.",
      "2 Hyjal Venison Cuts", "6 Scarlet Dart Tubers"),
    with({ points = { { 66.4, 79.3 }, { 66.3, 83.1 }, { 63.0, 82.8 } } }, withItem("Bag of Enchanted Seeds", objective(93747, hy(nil, 66.4, 79.3),
      "On the way west, use the seeds beside the ruined ballista, flying machine and catapult in the fields.", "3 Siege Equipment Reclaimed"))),
    taxi("getfp", bluebell, FOOTHILLS, "Follow the westbound foothills road to Bluebell and learn the flight back to Everlook."),
    accept(91754, hyacinth), accept(91755, hyacinth),
    accept(91923, thylaen, "Celastrus is an elite that roams the shrub field. Group up or skip this hunt."),
    up(finish(96796, kaylaena,
      "Take the path up to Kaylaena's workshop. Wait for the elite chimaera Ghansurok to pass before approaching.")),
    up(accept(92594, kaylaena)), up(accept(92008, kaylaena, "Kaylaena also wants parts from Nami in Everlook. Keep it: you deliver them later.")),
    objective(92594, shrubbery, "Cull the ordinary Tainted Shrubbery. Keep clear of Celastrus and Sunderbark.", "15 Tainted Shrubbery"),
    objective(91755, shrubbery, "Collect the leaves from Tainted Shrubbery as you clear the field.", "12 Verdant Leaves"),
    objective(91923, hy(nil, 65.7, 71.6), "With your group, defeat Celastrus and loot his frond.", "Broken Frond of Celastrus"),
    objective(91754, hy(nil, 62.8, 83.2), "Pick up Untainted Soil, the glowing dirt piles in the fields south of the shrubs.", "6 Untainted Soil"),
    finish(93747, ketharas), finish(93759, ketharas), accept(95611, ketharas),
    withItem("Sacred Stag Bundle", objective(95611, hy(nil, 66.66, 84.24),
      "Bury the stag's remains with the Sacred Stag Bundle in the clearing west of the cave.", "Remains buried")),
    finish(95611, ketharas), accept(90487, ketharas),
    finish(91754, hyacinth), finish(91755, hyacinth), finish(91923, thylaen),
    accept(91770, hyacinth),
    withItem("Herbal Soil Poultice", objective(91770, fraxinus, "Apply Hyacinth's poultice to Fraxinus.", "Poultice applied")),
    finish(91770, fraxinus), finish(90487, fraxinus),
    accept(92959, fraxinus, "Sunderbark is an elite. Bring a group or skip to the Curious Crow."),
    objective(92959, hy(nil, 63.3, 74.1), "Defeat Sunderbark among the shrubs and plant the seed in his remains.", "Seed planted"),
    finish(92959, fraxinus),
    accept(95317, crow, "Find the crow on the slope southwest of the flight point."),
    accept(95320, crow),
    finish(95320, felflick, "Look for the caged demon among the pools north of the crow."),
    accept(95318, felflick),
    objective(95317, ashenCamp, "Loot notes from Ashen Acolytes in the camp. Avoid the elite Awakened Fel Ash Slimes.", "12 Fel Ash Experimentation Notes"),
    objective(95318, ashenCamp, "Kill Ashen Acolytes while you collect their notes.", "12 Ashen Acolytes"),
    finish(95318, felflick), accept(95319, felflick),
    finish(95317, crow), accept(95380, crow), accept(96262, crow),
    accept(96321, velician, "Ride west along the scar to Velician, who watches over a dying ancient."),
    part(95319, 2, hy("Pristine Crystallized Fel-Slime", 48.12, 82.64), "Take the large pristine crystal from the slime pools.", "Pristine Fel-Slime Crystal"),
    objective(95380, hy(nil, 47.54, 76.21), "Kill Noxious Slimes in the lower scar for ooze.", "8 Fel-Slime Ooze"),
    part(95319, 1, hy(nil, 47.54, 76.21), "Pick up the small fel-slime crystals around the same pools.", "8 Fel-Slime Crystals"),
    objective(96262, hy(nil, 47.3, 88.54), "Search beneath the healthy trees near the crow for pinecones.", "10 Prickly Pinecones"),
    finish(95380, crow), finish(96262, crow), finish(96321, crow),
    accept(96131, crow), accept(95316, crow),
    finish(95319, felflick), accept(95378, felflick), accept(95379, felflick),
    withItem("Pristine Fel-Slime Crystal", objective(95379, hy("Brashann Grimdark", 49.56, 69.72),
      "Use the pristine crystal on Brashann Grimdark while he casts to stun him, then kill him.", "Brashann Grimdark slain")),
    with({ points = { { 49.6, 69.9 }, { 46.4, 67.5 }, { 44.4, 68.5 }, { 42.5, 72.7 } } }, withItem("Slimy Pinecone", objective(95316, ashenCamp,
      "Use the slimy pinecones on the vessel, disease, alchemy and slime workstations in the Ashen Reign camp.",
      "Ashen Reign workstations disrupted"))),
    with({ points = { { 46.29, 67.52 }, { 44.39, 68.54 }, { 42.49, 72.71 } } }, objective(95378, hy(nil, 46.29, 67.52),
      "Kill Tyaeha Darkoath, Dazka Shadowsleep and Frezzlie Popwhiz, one beside each workstation, and take their bones.",
      "Bones of Tyaeha Darkoath", "Bones of Dazka Shadowsleep", "Bones of Frezzlie Popwhiz")),
    finish(95378, felflick), finish(95379, felflick), accept(96435, felflick),
    finish(95316, crow),
    accept(western, crow),
    finish(96131, ketharas, "Ride back east to Ketharas with news of the Oldstone."),
    accept(92612, ketharas),
    action("goto", dendrite, "Travel to Moonglade: fly to Nighthaven, or take the Timbermaw tunnel from Winterspring."),
    finish(92612, dendrite, "Dendrite Starblaze is upstairs in the building on the north side of Nighthaven."),
    accept(96209, dendrite),
    finish(96209, orokai, "Orokai, an ancient, stands by the lake west of Nighthaven."), accept(95006, orokai),
    objective(95006, orokai, "Ask Orokai what he learned from the branch and watch the events.", "Events observed"),
    finish(95006, dendrite), accept(93773, dendrite),
    finish(92008, nami, "Fly to Everlook. Nami is inside the building beside the inn."),
    accept(92009, nami, "Crate Expectations is timed (about 2 hours). Take the crate straight to Kaylaena."),
    taxi("fly", bluebell, FOOTHILLS, "Fly from Everlook to Tainted Foothills."),
    up(finish(92009, kaylaena, "Bring the crate up to Kaylaena's workshop before the timer runs out.")),
    up(accept(92011, kaylaena)), up(finish(92594, kaylaena)),
    finish(93773, ketharas), accept(96930, ketharas), accept(92171, ketharas),
    finish(96930, crow), accept(96931, crow),
    withItem("Bag of Ashen Warlock Bones", objective(96435, hy("Slime Altar", 40.86, 80.24),
      "Throw the warlocks' bones onto the Slime Altar at the west end of the scar.", "Bones thrown on the altar")),
    finish(96435, hy("Slime Altar", 40.86, 80.24), "Hand the quest in at the altar itself."),
    A(accept(92702, hy("Fenwick Togglespring", 25.28, 75.95), "Fenwick, a gnome, hangs from a tree beside the road west.")),
    A(objective(92702, hy("Sturdy Tree Branch", 24.7, 78.06), "Take a sturdy branch from beneath the trees nearby.", "Grabbing Branch")),
    A(finish(92702, hy("Fenwick Togglespring", 25.28, 75.95))), A(accept(92064, hy("Fenwick Togglespring", 25.28, 75.95))),
    A(objective(92064, hy("Tree Branch", 25.28, 75.95), "Destroy the branch that holds Fenwick.", "Tree Branch destroyed")),
    A(finish(92064, hy("Fenwick Togglespring", 25.28, 75.95))), A(accept(96559, hy("Fenwick Togglespring", 25.28, 75.95))),
    accept(93952, brerufa, "Brerufa waits on the road north-west of the furbolg den."),
    action("goto", post, "Follow the road north to your faction's Elderwild outpost."),
    finish(western, post),
    accept(blight, post),
    accept(final, post, "The summoned Reanimator is level 59-60. Bring help if needed, or skip the fight and still visit the Summit."),
    A(accept(95027, hy("Hnaz Blunderflame", 15.63, 50.01))),
    H(accept(92609, post)),
    H(accept(96616, ortak)),
    H(accept(91794, kaltinzan)),
    accept(90865, eluneth, "Find Eluneth on the slope above Mourning's Rest."),
    A(with({ path = { { 31.45, 76.45 } } }, finish(96559, hy("Personal Survival Pack", 25.47, 74.61),
      "Ride south-east to the canyon rim and drop carefully into Malorne's Retreat. The pack lies on the canyon floor."))),
    A(accept(93383, hy("Personal Survival Pack", 25.47, 74.61))),
    A(objective(93383, hy("Personal Survival Pack", 25.47, 74.61), "Stand by while the pack discharges.", "Pack discharged")),
    A(finish(93383, hy("Personal Survival Pack", 25.47, 74.61))),
    objective(93952, deadwood, "Kill Deadwood Den Guardians. Keep any Deadwood Tribal Beads they drop: Brerufa takes eight at a time for experience and standing.",
      "9 Deadwood Den Guardians"),
    finish(93952, brerufa),
    accept(92111, brerufa),
    den(finish(92111, osi, "Go into the furbolg den. Osi Mistpaw is inside.")), den(accept(93831, osi)),
    objective(93831, hy(nil, 29.4, 77.9), "Pick Bear Berries from the green bushes along the road east of the den.", "30 Bear Berries"),
    den(finish(93831, osi)), den(accept(91697, osi)),
    den(part(91697, 1, pinespeaker, "Speak with Elder Pinespeaker on the den's lower floor.", "Elder Pinespeaker")),
    den(part(91697, 2, mistpaw, "Speak with Elder Mistpaw beside him.", "Elder Mistpaw")),
    den(finish(91697, mistpaw)), den(accept(93826, mistpaw)),
    den(accept(93827, thobon)), den(accept(93825, suma)),
    objective(93826, deadwood, "Back among the Deadwood, kill Totemics and Fel-Tenders.", "8 Deadwood Totemics", "8 Deadwood Fel-Tenders"),
    objective(93825, hy(nil, 30.78, 78.37), "Pick Moonveil Moss, the small green tufts on tree trunks along the road.", "12 Moonveil Moss"),
    objective(feathers, a and hy(nil, 30.78, 78.37) or hy(nil, 34.76, 77.14),
      "Kill Hyjal Owls and search the nests in the yellow trees for feathers.", "9 Hyjal Owl Feathers"),
    den(finish(93826, pinespeaker)), den(finish(93825, suma)),
    A(finish(95027, hy("Hnaz Blunderflame", 15.63, 50.01))),
    A(accept(90702, hy("Unmarked Grave", 22.44, 48.55), "Look at the unmarked grave at the north end of Mourning's Rest.")),
    accept(93615, shallakal, "Shalla'kal sits by the road east of Mourning's Rest. Her three cats hide around the zone."),
    accept(96979, galvinquam, "Galvinquam Leafsyre rests by the road east of Mourning's Rest. Take his gourd first."),
    withItem("Galvinquam's Drinking Gourd", objective(96979, hy(nil, 41.5, 44.98), "Fill Galvinquam's gourd from the bridge over the waterfall up the road.", "Gourd refilled")),
    part(93615, 1, hy("Solstice", 38.55, 47.32), "Find Solstice hiding on a rock west of the bridge.", "Solstice found"),
    finish(96931, jereman, "Use the Crow Effigy on the bridge railing; Jereman lands beside it."),
    accept(96939, jereman), accept(96964, jereman), accept(96978, jereman),
    part(93615, 3, hy("Brie", 41.97, 36.63), "Find Brie, a small black cat, running around north of the bridge.", "Brie found"),
    A(accept(92015, johun, "Johun walks around the camp north of the bridge.")),
    A(objective(92015, hy(nil, 43.66, 37.13), "Use the skunk traps around the camp. Don't touch the skunks.", "6 Skunks repelled")),
    A(finish(92015, johun)), A(accept(92014, johun)),
    finish(96979, galvinquam), accept(96991, galvinquam, "Now take Galvinquam's pack along the road to the Summit."),
    finish(96939, marrosis, "Marrosis stands on the hill above Mourning's Rest."),
    accept(92317, marrosis), accept(96957, marrosis),
    withItem(274411, objective(final, hy("Bone Pile", 27.5, 57.6),
      "Clear nearby undead and heal up, then use the Survivor's Torch at the bones. Defeat the Scourge Reanimator and loot its amulet.",
      "Reanimator's Amulet")),
    part(93615, 2, hy("Whisperfur", 27.08, 62.1), "Find Whisperfur hiding on the wall south of the bones.", "Whisperfur found"),
    B.optional(accept(92100, hy("Veteran of the Third War", 24.33, 54.96),
      "Killing Forgotten Soldiers sometimes raises a Veteran of the Third War. If one appears, take his quest.")),
    A(objective(90702, mourning, "Kill Fleshflay Raveners until one drops the fallen soldier's ring.", "Ring of the Fallen Soldier")),
    objective(92317, mourning, "Kill the undead in Mourning's Rest for a Drop of Stolen Life.", "Drop of Stolen Life"),
    objective(90865, hy(nil, 24.5, 53.8), "Loot Watcher's Eyes from the Eternal Sentries among the ruins.", "8 Watcher's Eyes"),
    objective(96957, mourning, "Pick up the white Sun-Bleached Bonepiles around the ruins.", "20 Sun-Bleached Bones"),
    objective(blight, hy(nil, 22.5, 54.0), "Clear the undead in Mourning's Rest. Give wandering rare elite Death Wailers a wide berth.",
      "3 Forgotten Soldiers", "12 Fleshflay Raveners"),
    finish(96957, marrosis),
    finish(90865, eluneth), finish(blight, post), A(finish(90702, post)), finish(final, post), H(finish(92609, post)),
    accept(summit, post),
    A(accept(90750, post)),
    A(accept(96674, hy("Mirt", 15.9, 52.77))),
    A(part(90750, 1, hy("Peasant", 15.52, 52.77), "Talk to one of the workers walking around the outpost.", "Worker spoken to")),
    A(finish(90750, hy("Daythor Brellan", 15.56, 52.08), "Daythor Brellan is inside the tent.")),
    A(accept(95218, hy("Daythor Brellan", 15.56, 52.08))), A(finish(95218, post)), A(accept(94832, post)),
    A(finish(94832, hy("Daythor Brellan", 15.56, 52.08))), A(accept(96077, hy("Daythor Brellan", 15.56, 52.08),
      "Michelle Belle is in Goldshire: keep this for your next trip to Stormwind.")),
    A(objective(96674, hy(nil, 13.06, 51.63), "Catch an escaped sheep west of the outpost and lead it back to Mirt within a minute. Repeat until six are home.",
      "6 Escaped Sheep returned")),
    A(finish(96674, hy("Mirt", 15.9, 52.77))),
    B.optional(finish(92100, hy("Embroidered Scabbard", 8.73, 46.49), "Take the veteran's message to the embroidered scabbard on the cliffs west of the outpost.")),
    with({ ifDone = 92100 }, accept(96550, hy("Embroidered Scabbard", 8.73, 46.49))),
    objective(96550, hy("Veteran of the Third War", 8.74, 46.44), "Listen to the veteran's whole story.", "Story heard"),
    finish(96550, hy("Veteran of the Third War", 8.74, 46.44)),
    H(B.optional(finish(97000, hy("Old Wardrobe", 33.28, 40.96),
      "Abigail Sawyer's grain: the old wardrobe stands below the hill east of the road. Jump down from the hill to reach it."))),
    H(with({ ifDone = 97000 }, accept(97001, hy("Old Wardrobe", 33.28, 40.96)))),
    H(objective(96616, hy(nil, 37.35, 45.97), "Pick Hyjal Silphium, the blue flowers at the base of trees north of the road.", "12 Hyjal Silphium")),
    H(finish(96616, ortak)), H(accept(96622, ortak)),
    H(part(96622, 1, hy("Enho Runehoof", 12.77, 53.78), "Give Enho the poultice.", "Poultice delivered to Enho")),
    H(part(96622, 2, hy("Maruke", 11.83, 48.52), "Then take one to Maruke at the north end of the outpost.", "Poultice delivered to Maruke")),
    H(finish(96622, ortak)),
    accept(96145, hy("Lisbael Highfeather", 42.09, 52.12), "Lisbael Highfeather waits by the road east of the Elderwild hills."),
    accept(96296, hy("Corrupted Growth", 48.54, 56.32), "Look at the corrupted growth on a tree trunk east of Lisbael."),
    finish(92171, omnuron, "Skylord Omnuron stands at the Highfeather perch to the south-east."),
    accept(92500, omnuron), accept(91883, omnuron),
    finish(96145, phoebe), accept(92147, phoebe), accept(96252, phoebe),
    objective(92500, hy("The Jewel of the Horizon", 47.7, 59.57), "Take the Jewel of the Horizon from its nest. Watch for stealthed harpies.", "The Jewel of the Horizon"),
    objective(96252, hy(nil, 47.62, 58.01), "Pick up the gold bangles in the trees and nests.", "8 Tarnished Highfeather Bangles"),
    objective(91883, hy("Zarrat Wormwing", 54.85, 57.33), "Kill Zarrat Wormwing, a stealthed harpy who moves around the roost, for Omnuron's spear.", "Omnuron's Spear"),
    objective(96296, harpies, "Remove the corrupted growths, the green-smoking cones on the tree trunks.", "6 Corrupted Growths removed"),
    objective(93827, harpies, "Kill Wormwing harpies for their amulets.", "16 Enchanted Harpy Amulets"),
    objective(92147, harpies, "Collect pinfeathers from the same harpies.", "18 Wormwing Pinfeathers"),
    finish(91883, omnuron), finish(92147, phoebe), finish(96296, phoebe), finish(96252, phoebe),
    A(accept(92960, elaena, "Elaena Moonwhisper and Witherbeard wait at the edge of Dae'gun, just north of the foxes. Watch out for the winged elite Doomguards there.")),
    A(accept(95793, witherbeard)),
    A(objective(92014, hy(nil, 43.02, 34.12), "Kill Rustleaf Foxes north of Johun's camp for their tails.", "9 Rustleaf Fox Tails")),
    A(finish(92014, johun)), A(accept(96992, johun)),
    finish(96978, kalath, "Kala'th stands by the road west of the bridge."), accept(93617, kalath),
    A(objective(96992, hy(nil, 33.86, 42.89), "Pick up nails and metal brackets around the broken carts.", "30 Nails", "6 Metal Brackets")),
    objective(93617, hy(nil, 34.56, 44.88), "Kill Predatory Hyjal Stags nearby.", "6 Predatory Hyjal Stags"),
    finish(93617, kalath), finish(93615, shallakal),
    A(den(finish(93827, thobon, "Ride south-west to the furbolg den and give Thobon the amulets."))),
    A(finish(96992, johun)), A(accept(92593, johun)),
    H(accept(92960, elaena, "Elaena Moonwhisper and Witherbeard wait at the edge of Dae'gun. Watch out for the winged elite Doomguards there.")),
    H(accept(95793, witherbeard)),
    accept(96959, yashiro, "Yashiro is upstairs in the ruined building. His bonfires are an escort: wait for him if he's gone."),
    accept(97009, maerion, "Maerion Thaelemaches waits at the north-east end of Dae'gun."),
    objective(92960, hounds, "Kill Defiling Hounds south of Maerion for their essences.", "6 Ephemeral Essences"),
    objective(97009, hounds, "Take spikes from the same hounds.", "12 Felhound Spikes"),
    finish(97009, maerion), accept(97010, maerion),
    H(accept(96998, hy("Troll Remains", 61.65, 41.53), "Look at the troll remains on the way south.")),
    finish(96964, renalard, "Renalard is inside the building south of Dae'gun."),
    accept(92335, renalard), accept(96971, renalard),
    part(96959, 2, hy("Southeast Bonfire", 54.95, 40.17), "Light the south-east bonfire.", "Southeast Bonfire lit"),
    objective(96971, hy(nil, 54.24, 36.02), "Pick up the small metal chests of abandoned supplies around Dae'gun.", "8 Abandoned Supplies"),
    objective(95793, hy(nil, 54.42, 35.13), "Kill Felguard Sentinels around Dae'gun.", "12 Felguard Sentinels"),
    H(B.objectivePart(91794, 1, hy(nil, 54.42, 35.13), "Pick up scraps of Horde heraldry from the Felguard Sentinels.", "3 Scraps of Horde Heraldry")),
    A(objective(92593, hy(nil, 53.83, 33.44), "Climb to the top of the Dae'gun Horde tower and look out.", "Tower scouted")),
    withItem("Explosive Runeshard", objective(97010, hy(nil, 53.46, 33.37), "From the top of the tower, use the runeshard and watch.", "Runeshards detonated")),
    objective(92011, daegun, "Pick up red wire, white mounds of excrement and grey metal scraps around Dae'gun.",
      "5 Frayed Wire", "5 Calcified Excrement", "5 Warped Metal Scraps"),
    part(96959, 1, hy("South Bonfire", 49.05, 36.2), "Light the south bonfire.", "South Bonfire lit"),
    objective(92335, hy("Azgalor's Remains", 49.38, 34.54), "Collect Azgalor's ashes from his remains.", "Azgalor's Ashes"),
    H(B.objectivePart(91794, 2, hy("Horde Flag", 49.81, 31.68), "Take the Horde flag from the ruined camp.", "Horde Flag")),
    finish(96959, yashiro), finish(95793, witherbeard),
    finish(92960, elaena), accept(96003, elaena),
    withItem("Eye of Endless Influence", part(96003, 2, hy("Mazzogore the Weak", 50.15, 39.51),
      "Use the Eye on Mazzogore inside the building to weaken him, then kill him.", "Mazzogore slain")),
    withItem("Eye of Endless Influence", part(96003, 1, hy("Bethra'zel the Feeble", 58.67, 31.79),
      "Do the same to Bethra'zel in the building to the north-east.", "Bethra'zel slain")),
    finish(97010, maerion),
    finish(96003, elaena), accept(96025, elaena),
    A(finish(92593, johun)), A(accept(96494, johun)),
    finish(96971, renalard),
    taxi("getfp", fayran, SUMMIT, "Follow the uphill road into the Summit of Eternity and learn the flight to Tainted Foothills."),
    finish(96991, hy("Marn Euhorn", 68.3, 46.7)), finish(summit, thisalee), finish(96025, thisalee),
    A(accept(93407, tiala, "Tiala Whitemane is inside the building beside Thisalee.")),
    accept(93197, sebelia, "Take Sebelia's parcel for the Everlook post. The final hand-in earns an 18-slot bag."),
    taxi("fly", bluebell, FOOTHILLS, "Fly to Tainted Foothills."),
    up(finish(92011, kaylaena)), up(accept(92328, kaylaena)),
    up(part(92328, 1, hy("Battery", 60.59, 61.2), "Connect both battery cables at the back of the glaive thrower.", "Battery cables connected")),
    up(part(92328, 2, hy("Gear Adjustment", 60.46, 61.29), "Adjust the two large gears under the glaive thrower's wing.", "Gears adjusted")),
    up(finish(92328, kaylaena)),
    A(up(accept(92329, kaylaena, "Drum Up Trouble summons the elite Ghansurok. Fight him beside Kaylaena: she helps and heals you."))),
    A(objective(92329, hy("Empty Drum", 59.09, 64.16), "Beat the empty drum on the cliff and draw Ghansurok to the glaive thrower.", "Ghansurok drawn in")),
    A(up(finish(92329, kaylaena))),
    finish(92500, ketharas), finish(92317, ketharas), finish(92335, ketharas), accept(90647, ketharas),
    H(action("goto", hy(nil, 21.83, 56.86), "Ride west along the road past Malorne's Retreat toward Mourning's Rest and the furbolg den.",
      { name = "Ride west" })),
    H(finish(91794, kaltinzan)), H(finish(96998, post)),
    H(den(finish(93827, thobon, "Back at the furbolg den, give Thobon the amulets."))),
    taxi("fly", fayran, SUMMIT, "Fly to the Summit of Eternity."),
    finish(90647, tiala),
    A(objective(93407, hy(nil, 76.09, 45.17), "Pick thorn seeds from the leafless bushes east of the summit. Blackthorne foes hit hard: keep near the road.", "18 Thorn Seeds")),
    A(finish(93407, tiala)), A(accept(93547, tiala)), A(accept(93127, tiala)),
    A(with({ points = { { 69.3, 45.56 }, { 70.14, 48.62 }, { 71.28, 48.83 } } }, objective(93547, hy("Ashen Soil", 69.3, 45.56),
      "Plant thorn seeds in the ashen soil by the storage tower, the trees and the inn.", "Thorn seeds planted"))),
    A(part(93127, 2, hy("Western Sentinel Stone", 68.34, 27.23), "Ride north past the flight master and empower the western sentinel stone.", "Western Sentinel Stone")),
    A(part(93127, 1, hy("Northern Sentinel Stone", 83.15, 26.62), "Ride east to the northern stone, up on the hill.", "Northern Sentinel Stone")),
    A(objective(96494, hy(nil, 84.97, 33.24), "Ride south along the eastern heights and find the way into Hyjal Summit.", "Entrance found")),
    A(part(93127, 3, hy("Southern Sentinel Stone", 84.79, 36.52), "The southern stone stands just below it.", "Southern Sentinel Stone")),
    A(finish(93547, tiala)), A(finish(93127, tiala)),
    A(finish(96494, johun)), A(accept(96529, johun)),
    taxi("fly", everlook, EVERLOOK, "Fly from the Summit through Tainted Foothills to Everlook."),
    finish(93197, vizzie), accept(93406, vizzie),
    objective(93406, ws(nil, 67, 43), "Loot the missing mail from Ice Thistle Yetis in the hills east of Everlook.", "4 Pieces of Missing Mail"),
    finish(93406, vizzie), accept(93269, vizzie),
    A(finish(96529, B.at("Master Mathias Shaw", 78.31, 70.74, M.stormwind), "Travel to Stormwind. Shaw is upstairs in the SI:7 building in Old Town.")),
    A(accept(96676, B.at("Master Mathias Shaw", 78.31, 70.74, M.stormwind))),
    A(finish(96077, B.at("Michelle Belle", 43.39, 65.55, M.elwynn), "Michelle Belle is upstairs in the Goldshire inn.")),
    taxi("fly", fayran, SUMMIT, "Fly back to the Summit of Eternity."),
    finish(93269, sebelia),
    A(finish(96676, johun, "Ride down to Johun's camp north of the bridge with Shaw's answer.")),
    H(finish(97001, B.at("Abigail Sawyer", 54.72, 38.74, M.undercity), "Travel to the Undercity. Abigail Sawyer is on the canal ring, north-west of the Trade Quarter.")),
    H(accept(97006, B.at("Abigail Sawyer", 54.72, 38.74, M.undercity))),
    H(finish(97006, B.at("Royal Overseer Bauhaus", 69.79, 43.14, M.undercity), "Royal Overseer Bauhaus is on the east side of the Trade Quarter.")),
    H(accept(97007, B.at("Royal Overseer Bauhaus", 69.79, 43.14, M.undercity))),
    H(finish(97007, B.at("Abigail Sawyer", 54.72, 38.74, M.undercity))),
  }
  local steps = {}
  for _, step in ipairs(list) do
    if step then steps[#steps + 1] = step end
  end
  -- The Alliance introduction ends at the hermit's cave; the Horde one carries to Elderwild.
  -- (after the Elderwild pickups, so the post's own quests come first).
  local introAfter, afterKind = a and 94479 or feathers, a and "turnin" or "accept"
  for i, step in ipairs(steps) do
    if step.type == afterKind and step.quest == introAfter then
      table.insert(steps, i + 1, finish(intro, introEnd))
      break
    end
  end

  local from = a and { "winterspring-55", "winterspring-alt", "silithus-59" }
    or { "winterspring-55", "winterspring-alt", "silithus-58" }
  for _, section in ipairs(route.sections) do
    for _, id in ipairs(from) do
      if section.id == id then
        section.suggest = section.suggest or {}
        table.insert(section.suggest, 1, ID)
      end
    end
  end
  route.sections[#route.sections + 1] = {
    id = ID, title = "Mount Hyjal: Foothills to the Summit", zone = M.hyjal, levels = { 57, 60 },
    alternate = true, verified = false, sources = sources, steps = steps,
    suggest = { "silithus-59", "silithus-alt", "winterspring-alt" },
  }
  route.roadTo[M.hyjal] = route.roadTo[M.hyjal] or {}
  route.roadTo[M.hyjal][M.winterspring] = { waypoint = entrance, label = "Take the Darkwhisper Gorge tunnel into Mount Hyjal" }
  route.roadTo[M.winterspring] = route.roadTo[M.winterspring] or {}
  route.roadTo[M.winterspring][M.hyjal] = { waypoint = arrival, label = "Take the eastern tunnel back to Winterspring" }
end

chapter(routes.ALLIANCE, "ALLIANCE")
chapter(routes.HORDE, "HORDE")
