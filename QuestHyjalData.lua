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
  local everlook = a and ws("Maethrya", 62.3, 36.6) or ws("Yugrek", 60.5, 36.3)
  local gate = a and hy("Quintus Wainworth", 79.85, 70.69) or hy("Thark Gorax", 79.9, 70.7)
  local post = a and hy("Sefira Everbright", 15.7, 54.7) or hy("Zet'gan", 13.8, 54.8)
  local intro, western, blight, final, summit =
    a and 96833 or 96830, a and 91881 or 94782, a and 92449 or 95026, a and 92591 or 92592, a and 91688 or 95248
  local introEnd = a and ketharas or hy("Ortak Lomgok", 12.9, 52.9)
  local steps = {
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
    accept(intro, gate),
    accept(94479, hy("Loose Cog", 75.3, 77.4), "Pick up the Loose Cog beside the path to the hermit's cave."),
    finish(94479, ketharas),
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
    objective(91754, hy(nil, 59.0, 83.0), "Pick up Untainted Soil in the fields east of the ancients' outpost.", "6 Untainted Soil"),
    finish(96796, kaylaena,
      "Find Kaylaena at the workshop up the slope. Wait for the elite chimaera Ghansurok to pass before approaching."),
    accept(92594, kaylaena),
    objective(92594, shrubbery, "Cull the ordinary Tainted Shrubbery. Keep clear of Celastrus and Sunderbark.", "15 Tainted Shrubbery"),
    objective(91755, shrubbery, "Collect the leaves from Tainted Shrubbery as you clear the field.", "12 Verdant Leaves"),
    objective(91923, hy(nil, 65.7, 71.6), "With your group, defeat Celastrus and loot his frond.", "Broken Frond of Celastrus"),
    finish(92594, kaylaena), finish(93747, ketharas), finish(93759, ketharas),
    finish(91754, hyacinth), finish(91755, hyacinth), finish(91923, thylaen),
    accept(91770, hyacinth),
    objective(91770, fraxinus, "Apply Hyacinth's poultice to Fraxinus.", "Poultice applied"),
    finish(91770, fraxinus),
    accept(92959, fraxinus, "Sunderbark is an elite. Bring a group or skip to the Curious Crow."),
    objective(92959, hy(nil, 63.3, 74.1), "Defeat Sunderbark among the shrubs and plant the seed in his remains.", "Seed planted"),
    finish(92959, fraxinus),
    accept(95317, crow, "Find the crow on the slope southwest of the flight point."),
    accept(95320, crow),
    finish(95320, felflick, "Look for the caged demon among the pools north of the crow."),
    accept(95318, felflick),
    objective(95317, ashenCamp, "Loot notes from Ashen Acolytes in the camp. Avoid the elite Awakened Fel Ash Slimes.", "12 Fel Ash Experimentation Notes"),
    objective(95318, ashenCamp, "Kill Ashen Acolytes while you collect their notes.", "12 Ashen Acolytes"),
    finish(95318, felflick), finish(95317, crow),
    accept(95380, crow), accept(96262, crow),
    objective(95380, hy(nil, 48.4, 77.8), "Kill Noxious Slimes in the lower scar for ooze.", "8 Fel-Slime Ooze"),
    objective(96262, hy(nil, 48, 88), "Search beneath the healthy trees near the crow for pinecones.", "10 Prickly Pinecones"),
    finish(95380, crow), finish(96262, crow),
    accept(95316, crow),
    with({ points = { { 49.6, 69.9 }, { 46.4, 67.2 }, { 44.2, 68.4 }, { 42.8, 71.9 } } }, objective(95316, ashenCamp, "Use the supplied pinecones on the slime, alchemy, disease and vessel workstations in the Ashen Reign camp.",
      "Ashen Reign workstations destroyed")),
    finish(95316, crow),
    accept(western, crow),
    action("goto", post, "Follow the road west past Malorne's Retreat, then head north to your faction's Elderwild outpost."),
    finish(western, post),
    accept(blight, post),
    accept(final, post, "The summoned Reanimator is level 59-60. Bring help if needed, or skip the fight and still visit the Summit."),
    accept(90865, eluneth, "Find Eluneth on the slope above Mourning's Rest."),
    objective(blight, hy(nil, 22.5, 54.0), "Clear the undead in Mourning's Rest. Give wandering rare elite Death Wailers a wide berth.",
      "3 Forgotten Soldiers", "12 Fleshflay Raveners"),
    objective(90865, hy(nil, 24.5, 53.8), "Loot Watcher's Eyes from the Eternal Sentries among the ruins.", "8 Watcher's Eyes"),
    withItem(274411, objective(final, hy("Bone Pile", 27.5, 57.6),
      "Clear nearby undead and heal up, then use the Survivor's Torch at the bones. Defeat the Scourge Reanimator and loot its amulet.",
      "Reanimator's Amulet")),
    finish(90865, eluneth), finish(blight, post), finish(final, post),
    accept(summit, post),
    accept(96979, galvinquam, "Galvinquam Leafsyre rests by the road east of Mourning's Rest. Take his gourd first."),
    objective(96979, hy(nil, 41.4, 45.0), "Fill Galvinquam's drinking gourd at the waterfall up the road.", "Gourd refilled"),
    finish(96979, galvinquam),
    accept(96991, galvinquam, "Now take Galvinquam's pack along the road to the Summit."),
    action("goto", hy("Renalard", 60, 49.4),
      "Keep to the road through the Cradle and Dae'gun toward the eastern summit. Avoid the demon camps off the road."),
    taxi("getfp", fayran, SUMMIT, "Follow the uphill road into the Summit of Eternity and learn the flight to Tainted Foothills."),
    finish(96991, hy("Marn Euhorn", 68.3, 46.7)), finish(summit, thisalee),
    accept(93197, sebelia, "Take Sebelia's parcel for the Everlook post. The final hand-in earns an 18-slot bag."),
    taxi("fly", everlook, EVERLOOK, "Fly from the Summit through Tainted Foothills to Everlook."),
    finish(93197, vizzie), accept(93406, vizzie),
    objective(93406, ws(nil, 67, 43), "Loot the missing mail from Ice Thistle Yetis in the hills east of Everlook.", "4 Pieces of Missing Mail"),
    finish(93406, vizzie), accept(93269, vizzie),
    taxi("fly", fayran, SUMMIT, "Fly from Everlook through Tainted Foothills to the Summit of Eternity."),
    finish(93269, sebelia),
  }
  -- The Alliance introduction ends at the hermit's cave; the Horde one carries to Elderwild.
  local introAfter = a and 94479 or western
  for i, step in ipairs(steps) do
    if step.type == "turnin" and step.quest == introAfter then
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
