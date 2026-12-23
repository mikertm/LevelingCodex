-- Raid guides, both factions: Onyxia's Lair (40 players), the Barrow Deeps (10) and Hyjal Summit (20),
-- open since 9 December 2026. They are dungeon guides with `raid` = the group's size: the same steps,
-- boss rows and role plans, in their own group under Quests > Dungeons, never part of the dungeon plan.
-- The client has no map or encounter rows for the two new raids (the server sends them), so those have
-- no `instanceID`: Quests.lua knows them by name, or by the first boss pulled. The encounter IDs are the
-- ones public combat logs report. Sources and open questions: tools/audits/2026-12-23-endgame-raids.md.
local routes = LevelingCodexQuests
local B = routes.build
local M, on = B.maps, B.on
local action, tip, enter = B.action, B.dungeon.tip, B.dungeon.enter

local LOREN = on.hyjal("Loren Ravenlock", 68.6, 47.6)
local THERA = on.winterspring("Thera Duskwhisper", 52.9, 40.4)
local NELANNA = on.winterspring("Nelanna Keeneye", 52.8, 40.4)

local function boss(encounter, npc, name, where, plan, abilities, tank, heal, dps, extra)
  local row = { encounter = encounter, npc = npc, name = name, where = where, tip = plan, abilities = abilities,
    roles = { tank = tank, heal = heal, dps = dps } }
  for key, value in pairs(extra or {}) do row[key] = value end
  return row
end

-- A stop that needs a hand from the player to count as done (a hand-in the quest data doesn't list yet).
local function visit(name, place, text)
  return action("note", place, text, { name = name })
end

local TOKENS = "Harbinger pieces are for warriors, shamans and warlocks, Sentinel pieces for paladins, rogues and priests, "
  .. "and Warden pieces for hunters, mages and druids."

local onyxia = {
  id = "raid-onyxias-lair", title = "Onyxia's Lair", zone = M.dustwallow, raid = 40, instanceID = 249,
  sources = {
    "https://news.blizzard.com/en-us/article/24303009",
    "https://news.blizzard.com/en-us/article/24315281",
    "https://classicwowforever.com/boss-guides/onyxia/",
  },
  bosses = {
    boss(1084, 10184, "Onyxia", "At the back of the only chamber, past the entrance tunnel and its guards.",
      "The main tank runs in first and turns her side-on against the back wall while the raid waits at the door. Fight at her side, never in front or behind. "
      .. "She takes off at 65% health and lands again at 40%.",
      {
        { "Flame Breath and Tail Sweep", "Only the main tank stands in front. The tail throws players into the whelp caves at the sides, so stay between her legs and wings." },
        { "Wing Buffet and Knock Away", "Both throw the tank back, and Knock Away also costs them threat. An off-tank stays second on threat, ready to taunt." },
        { "In the air: whelps and Lair Guards", "Whelps pour out of both side caves about 15 seconds after takeoff: a tank gathers them for area damage. Lair Guards follow about 25-40 seconds in, each for an off-tank; step away from Blast Nova." },
        { "In the air: Fireball and Deep Breath", "Spread out 8 yards. When she draws a deep breath, look which way she faces and run to the side out of that lane." },
        { "Landing (40%)", "Slow down near 42% and let the tank take her to the wall first. A big pack of whelps comes in behind the ranged players." },
        { "Bellowing Roar and Eruption", "The roar fears everyone for 4 seconds. Use Fear Ward or Tremor Totem on the tank, and stay off the cracks in the floor." },
      },
      "Turn her side-on at the back wall with your back to it. Off-tanks take whelps and Lair Guards. Taunt her straight back to the wall when she lands.",
      "Reach the tank from her side. Spread out in the air and top everyone up before Deep Breath. Keep fear protection on the tank after she lands.",
      "Wait for the tank's threat at the pull and after landing. Kill whelps the moment they appear, then Lair Guards. Never stand behind her."),
  },
  prepare = {
    action("collect", nil, "Every player needs their own Drakefire Amulet in their bags to get in. The attunement guide linked above shows how to earn it.",
      { item = 16309, name = "Drakefire Amulet" }),
    tip("Raid setup", "Up to 40 players at level 60. Bring a main tank with fire resistance, two or three more tanks for whelps and guards, "
      .. "8-10 healers with a priest for Fear Ward or a shaman for Tremor Totem, and plenty of area damage."),
    tip("Before you leave", "Bring Greater Fire Protection Potions, bandages and a full repair. World buffs fall off when you enter the raid."),
    enter("Onyxia's Lair", on.dustwallow("Onyxia's Lair", 52.6, 76.8),
      "Ride to the Wyrmbog in the south of Dustwallow Marsh. The lair is the dragon-mouth cave in the hillside. Kill the four elite guards in the tunnel one at a time before the raid goes for Onyxia."),
  },
  inside = {
    tip("Onyxia's Warders", "Clear the guards in the entrance tunnel one by one, then rest and buff at the mouth of the chamber."),
  },
  after = {
    tip("Loot", "Onyxia drops the Tier 1 helm tokens and her head, which starts your faction's city quest. " .. TOKENS),
    visit("Tier 1 helm: The Eyes of the Spire", LOREN, "With a helm token, get The Eyes of the Spire from Loren Ravenlock in Mount Hyjal. "
      .. "It asks for the Eye of Blackhand and the Eye of Drakkisath, from Rend Blackhand and General Drakkisath in Upper Blackrock Spire."),
  },
}

local deeps = {
  id = "raid-barrow-deeps", title = "Barrow Deeps", instance = "The Barrow Deeps", zone = M.winterspring, raid = 10,
  sources = {
    "https://news.blizzard.com/en-us/article/24303009",
    "https://news.blizzard.com/en-us/article/24315281",
    "https://classicwowforever.com/raids/barrow-deeps/",
    "https://www.wowhead.com/forever/guide/raids/barrow-deeps/overview",
    "https://www.method.gg/wow-forever/raids/barrow-deeps",
  },
  bosses = {
    boss(3491, 259867, "Chillhowl", "On the edge of the Shimmering Cavern, the first boss from the Winterspring entrance.",
      "Clear the elementals around him first and use two tanks. Hold him by the wall and move him 20 yards along it whenever a snowdrift forms.",
      {
        { "Rime Slam", "Every hit adds a stack of Bitter Cold that never fades. Swap tanks after a Furious Smash, at about 10 stacks and always before 15." },
        { "Stalagmite Upheaval", "Stay 5 yards apart: spikes come up under random players every 10 seconds." },
        { "Snowlder Toss", "Sidestep the thrown snowball. It hits hard and knocks you back." },
        { "Frigid Squall and Blizzard", "He pulls everyone in at 30-45 seconds and every 50 seconds after. Run out past 20 yards before Furious Smash lands." },
        { "Snowdrift", "Leave the ice patch. The whole raid shifts the same way along the wall." },
      },
      "Swap after a Smash at about 10 stacks, never past 15. Drag him 20 yards along the wall off each ice patch, always the same direction.",
      "Bitter Cold makes each tank hit harder over time: save cooldowns for after the first Smash. Keep running with the raid during the pull.",
      "Stay 5 yards apart, sidestep the snowball and run out past 20 yards on every Squall before you go back to damage."),
    boss(3486, 259904, "Elder Tangleclaw", "In the small round cave nearest the Blackmaw Hold entrance.",
      "One tank holds him in the middle, facing away. Everyone else swaps to his totems the moment they appear. Save cooldowns for about 30% health, when all four stand at once.",
      {
        { "Totems", "Two drop about 15 seconds in, then every 45 seconds. Kill fire first, then wind, water and earth. Bleeds and other damage over time do nothing to them." },
        { "Flame Nova", "The fire totem's blasts grow by 20% each time. Never leave it standing." },
        { "Crushing Waters", "Hit the bubble to free the player inside, healers and the tank first. Killing the water totem doesn't free them." },
        { "Call of the Earth", "The earth totem brings Rumblers until it dies. The tank holds them, and they vanish with it." },
        { "Chain Lightning", "A 3 second cast that jumps to five players. Stay 5 yards apart." },
        { "Totemic Resurgence", "All four totems return near 30%. Use every cooldown to clear them." },
      },
      "Hold him in the middle of the cave facing away from the raid. Pick up the Rumblers. Use a cooldown for each wind totem and your biggest one near 30%.",
      "Stay 5 yards apart. If you are trapped in a bubble, tell the raid. Heal through the fire pulses until the totem is down.",
      "Totems before the boss, with direct attacks: fire, wind, water, earth. Break bubbles at once. Hold cooldowns for the last 30%."),
    boss(3489, 259902, "Khalith the Dreadspinner", "In the Silken Hollow, together with Broodweaver Arrax.",
      "Tank Arrax in the middle and keep Khalith slowed on a loop around him. They have separate health bars and must die within about 10 seconds of each other.",
      {
        { "Fixate", "Khalith chases one player for 20 seconds. Slow him, run a wide circle around Arrax and keep off the webs at the edge." },
        { "Coiled Gallows", "Everyone breaks the web of a trapped player right away." },
        { "Dreadful Pierce", "Arrax's heavy hit on the tank, about every 15 seconds. Use a defensive." },
        { "Ruinous Blight", "Raid-wide poison about every 25 seconds. Heal first, then cure." },
        { "Life Mate", "When one dies, the other goes berserk about 10 seconds later and kills the raid. Kill Arrax first only if Khalith is almost dead too." },
      },
      "Hold Arrax in the middle and save a defensive for Dreadful Pierce. Leave Khalith to whoever he chases.",
      "Top up the raid on each Blight, then cure poison. Keep an eye on the chased player and on anyone in a web.",
      "Slow Khalith whenever he chases somebody and break webs first. From half health, hit whichever has more left."),
    boss(3483, 259866, "Well of Sorrow", "By the flooded well, the first boss from the Mount Hyjal entrance.",
      "One tank is enough. Handle the Corrupted Tears one at a time, clear your stacks in the green pools and save cooldowns for the last 30%. It goes berserk after about 5 minutes.",
      {
        { "Power Overwhelming", "Three players get free spells and growing stacks every 30 seconds. Stay 8 yards from others and clear it in a Fel Drenched pool at 15-20 stacks, one player to a pool." },
        { "Hydraulic Press", "A heavy hit on the tank about every 18 seconds." },
        { "Merciless Flood", "Raid damage about every 28 seconds." },
        { "Corrupted Tears", "Three rise at 30 seconds, then every 40. Keep them 10 yards apart and kill them one at a time." },
        { "Violent Swell", "It punishes the raid when nobody is in melee range. Keep somebody there." },
      },
      "Never leave melee range, or Violent Swell hits the raid. Use a defensive for every other Hydraulic Press.",
      "Get ahead of each Merciless Flood. Watch players with high Power Overwhelming stacks on their way to a pool.",
      "Kill the Tears one at a time, away from each other. Use the free spells, then clear your stacks alone in a pool."),
    boss(3484, 259907, "Amethrax", "Along the outer wall of the crystal cavern.",
      "Everything repeats on a one-minute loop. Two tanks share the Crystal Breakers while the raid walks clockwise along the wall, away from growing crystals.",
      {
        { "Geode Pulse", "Raid damage at 6 and 18 seconds of each loop. Healing cooldowns go here." },
        { "Attunement", "At 30 seconds a giant crystal grows. Walk 25 yards clockwise along the wall." },
        { "Crystal Breaker", "A cone on the tank at 40, 50 and 60 seconds that wipes the tank's threat and makes the next one hit 50% harder for 15 seconds. Tanks take turns; everyone else stays straight behind him." },
        { "Expulsion", "Just after a minute he throws small crystals over the floor, and often a second giant one grows. Walk him another 30-40 yards the same way." },
        { "Unstable Amethyst", "The giant crystals burn anyone near them and never go away. Keep to clean wall." },
      },
      "Trade each Crystal Breaker: one, two, one, then the other way round. Taunt, then step to the wall so the cone faces no one.",
      "Plan raid cooldowns for 6 to 30 seconds of each loop. From 40 seconds the tanks take a big hit every 10 seconds.",
      "Stay behind him and walk clockwise with him at 30 seconds and again just after a minute. Best damage window: 6 to 30 seconds, while he stands still."),
    boss(3485, 259905, "Ravus and Darlissa", "In Vord'anaar Prison, behind the door the Brooch of the Wardens opens.",
      "They share one health pool. Tank them in the two back corners about 40 yards apart and choose one player to stand farthest out as the bait.",
      {
        { "Love Crazed", "Both rage when they are within 15 yards of each other. Keep them in their corners." },
        { "Out With a Bang", "The marked player takes it to the back wall, 15 yards from everyone. It leaves a pool." },
        { "Primal Attraction", "Each boss charms the player farthest from it, who then walks to that boss. Slow, root or stun them and bring them to half health before they get within 15 yards, or they die." },
        { "Ravish", "A heavy hit on the tank about every 13 seconds." },
        { "Passion Nova", "About 1,000 damage to everyone within 30 yards, every 20 seconds from each boss. Never stand in range of both." },
      },
      "One boss each, in opposite back corners. Never let them drift within 15 yards. Save a defensive for Ravish.",
      "Two healers, one toward each corner. Heal through each Passion Nova. Top up charmed players as soon as they turn friendly.",
      "Their health is shared, so hit either one. Slow the charmed players and use only direct damage on them until they turn friendly.",
      { finishName = "Ravus and Darlissa", targets = { "Ravus", "Darlissa" } }),
    boss(3487, 259911, "Del'lynar Songwood", "In Vord'anaar Prison.",
      "Split into two teams with three soakers each. The teams take turns in front of the Arcane Orbs. He leaves through a portal just under 10%, which counts as the kill.",
      {
        { "Arcane Orb", "Two in a row. The tank walks 20 yards out through their own team and three players stand in the line to soak. The next orb goes to the other team." },
        { "Runic Tempest", "Stay 5 yards from others for 12 seconds." },
        { "Arcane Cascade", "Move 8 yards away from the images." },
        { "Inexorable Advance", "Near 47 seconds of each minute he jumps. Go to the wall across from his landing and wait there until Overflowing Mana clears." },
        { "Time Stop", "Just under 10% he stuns everyone for 12 seconds. Be at full health." },
      },
      "Walk 20 yards out through your own team for the orb aimed at you. The other tank taunts as it lands and takes the next one.",
      "The soaking team takes the damage: heal them between orbs. Have everyone full before he drops under 10%.",
      "Soak only with your own team; the debuff makes a second orb deadly for 30 seconds. Move early for Inexorable Advance."),
    boss(3490, 259912, "Sonya Darkhallow", "At the end of Vord'anaar Prison.",
      "Two tanks swap on every Shadow Strike. The room goes dark at 75%, 50% and 25%: stack up and move as one. Save cooldowns for the Avatar near 20%. She goes berserk at 6:30.",
      {
        { "Forceful Kick and Shadow Strike", "The strike cuts the tank's armor by 95% for 14 seconds. The other tank taunts at once, back to a wall." },
        { "Fan of Knives", "She blinks around. Stay 10 yards apart." },
        { "Dark phases", "For 22 seconds, stack on the marker and move 15 yards the same way after each of the three Barrages." },
        { "Traps of Night and Effigies", "Traps root you. Walk out of an Effigy's beam or put a pillar between you." },
        { "Avatar of Vengeance", "Near 20% she hardly takes damage. Stun and kill the Avatar with everything you have; then she is stunned for 10 seconds." },
      },
      "Taunt the moment the other tank is struck and stand with your back to a wall. Use a cooldown if a swap comes late.",
      "Keep the struck tank alive for 14 seconds of lost armor. In the dark phases, move with the stack and heal between Barrages.",
      "Stay 10 yards apart in the light, stacked in the dark. Hold cooldowns and stuns for the Avatar near 20%."),
    boss(3488, 259913, "Umbrinoth", "In the Vault of Chains, down the green-lit passage Sonya's spirit opens.",
      "One tank and three healers. Two groups of five take turns in front of Infernal Slash. Save cooldowns and Goblin Dynamite for the last 20%. He goes berserk at 8:30.",
      {
        { "Infernal Slash", "Every 20 seconds five players soak it together. The two groups alternate." },
        { "Rain of Chaos", "Heavy raid damage every 30 seconds. Be near full health." },
        { "Marks of Doom and Chaos", "Doom: step 5 yards clear and get it decursed within 10 seconds. Chaos: take it to the chosen wall, then dispel. An infernal lands there." },
        { "Demons at 80%, 60% and 40%", "80%: twelve imps, interrupt Phase Explosion. 60%: an enraged felguard that heals with every hit, so kite it and never tank it. 40%: four felhunters that heal and shield him, so cleave them down. 20%: more of all three. Kite the felguard and burn the boss." },
        { "Cave In", "He speeds up at 20% and stuns the raid near 15%. Top everyone up first." },
      },
      "Hold him still in the middle so the soak groups know where to stand. Leave the felguard to the kiter.",
      "Three healers. Raid health before every Rain of Chaos and before 15%. Decurse Doom, but dispel Chaos only at the wall.",
      "Know your soak group. Interrupt the imps, kite the felguard and kill the felhunters. At 20%, ignore the new demons and burn him.",
      { optional = "optional", skip = "Skip boss unless your raid called Sonya's spirit to open the Vault of Chains." }),
  },
  prepare = {
    tip("Raid setup", "10 players at level 60, no attunement. Two tanks, two healers and six damage dealers handle every boss; bring a third healer for Umbrinoth. "
      .. "The lockout resets with the weekly reset."),
    tip("What to bring", "Frost, shadow and fire protection potions, poison cures and somebody who can remove curses. The Flasks of Natural Accuracy, Aggression, Precision and Swiftness "
      .. "give an extra bonus here and in Hyjal Summit. World buffs fall off when you enter."),
    tip("Three ways in", "The Winterspring door leads to Chillhowl, the Mount Hyjal door to the Well of Sorrow and the portal at the end of Blackmaw Hold to Elder Tangleclaw. "
      .. "The first five bosses can be done in any order."),
    enter("Barrow Deeps", on.winterspring("Barrow Deeps", 49.8, 47.2),
      "Go to the barrow south of Lake Kel'Theril in Winterspring. The Mount Hyjal entrance is a ramp in the north of the Tainted Foothills at 70.0, 62.0."),
  },
  inside = {
    tip("The prison door", "Vord'anaar Prison opens only with a Brooch of the Wardens. One brooch opens it for the whole raid. Loot a corrupted shard from each of the first five bosses: "
      .. "you need all five to make your own."),
    tip("Opening Umbrinoth's vault", "After Sonya, a player who can resurrect uses it on her body. Speak to her once she stands and follow the green-lit passage to the Vault of Chains."),
    tip("If you die", "Speak to the ghostly Fallen Warden near the Winterspring entrance to be sent to the Mount Hyjal one."),
  },
  after = {
    tip("Brooch of the Wardens", "Join the five shards from Chillhowl, Tangleclaw, Khalith, the Well of Sorrow and Amethrax into a Corrupted Gemstone. It starts a quest."),
    visit("Secret of the Barrow Deeps", THERA, "Take the gemstone's quest to Thera Duskwhisper of The Watchers, north of Lake Kel'Theril in Winterspring."),
    visit("The Intricate Filigree", NELANNA, "Once The Watchers honor you, buy the Intricate Filigree from Nelanna Keeneye for 200 gold. "
      .. "The brooch also takes 2 Arcanite Bars and a Greater Eternal Essence. The raid's smaller enemies give Watchers reputation only up to Friendly. "
      .. "After that it comes from the first five bosses each week and from the Unsullied Owl Statuette, a rare drop from those enemies."),
    tip("Sonya's Darkened Glaive", "If Sonya drops it, keep it. Take it to Maerion Thaelemaches in Mount Hyjal, then to Lorekeeper Lydros in the Dire Maul library. "
      .. "The last step is to kill Umbrinoth with it equipped."),
    tip("Loot", "Ravus and Darlissa drop the Tier 1 glove tokens. The leg tokens are in Sonya's Cache of the Wardens. " .. TOKENS),
    visit("Tier 1 gloves and legs", LOREN, "Take your tokens to Loren Ravenlock in Mount Hyjal. Blood Pact (gloves) asks for the Blood of Immol'thar from Dire Maul West. "
      .. "A Kingly Tribute (legs) asks for the Crown Jewels of Eldre'Thalas from the tribute chest in Dire Maul North."),
  },
}

local summit = {
  id = "raid-hyjal-summit", title = "Hyjal Summit", instance = "Hyjal Summit", zone = M.hyjal, raid = 20,
  sources = {
    "https://news.blizzard.com/en-us/article/24303009",
    "https://news.blizzard.com/en-us/article/24315281",
    "https://classicwowforever.com/raids/hyjal-summit/",
    "https://www.wowhead.com/forever/guide/raids/hyjal-summit/overview",
    "https://www.method.gg/wow-forever/raids/hyjal-summit",
  },
  bosses = {
    boss(3337, 249790, "Bandalar, Summit Guardian", "On the round platform at the entrance.",
      "Two tanks and four healers. The main tank faces him outward at the rim across from the entrance. Off-tanks drag each wave of treants onto the melee.",
      {
        { "Wild Slash", "A cone about every 20 seconds. Only the main tank stands in front." },
        { "Force of Nature", "Seven treants come after 20 seconds, then every minute. Gather them at the boss and kill them with area damage." },
        { "Entangling Roots", "Roots five players near 50 seconds. Dispel the ones marked by Heaven's Wrath first." },
        { "Heaven's Wrath", "Three marked players run to the edge, 10 yards from everyone." },
        { "Thorns", "Melee take damage while it is up. Ease off if healers fall behind." },
      },
      "Main tank: hold him at the far rim, facing out. Off-tank: pick up all seven treants and bring them to the melee.",
      "Dispel roots from marked players first. Expect spikes when the treants land and while melee hit into Thorns.",
      "Never stand in front. Kill treants at the boss. If Heaven's Wrath marks you, run to the edge alone."),
    boss(3338, 250070, "Old Gloomlurker", "In the misty lake of the Undergrove wing.",
      "Two tanks and five healers. Hold him by the big tree on the north side and never leave the lake, or he resets. You see only about 24 yards, so stay together.",
      {
        { "Horror in the mist", "One rises about 30 seconds in, then every 44 seconds, and hurts the raid until it dies. It never moves. Kill it before anything else." },
        { "Mournful Blow", "It knocks the main tank back and wipes their threat about every 35 seconds. The off-tank taunts right away." },
        { "Gruesome Wail", "He hits everyone within 30 yards about every 18 seconds. Stay grouped so healers can top everyone up." },
        { "Foglurker", "It joins about 45 seconds in. The off-tank holds it 10-15 yards to the side. Don't damage it." },
        { "Renewing Fog", "A Horror heals 10% of its health a second while he is near it. The main tank walks him 25-35 yards away, then back." },
      },
      "Walk him 25-35 yards from every Horror. Off-tank: hold the Foglurker aside and taunt after each Mournful Blow.",
      "Stay with the group and top everyone up after each Wail. The Horror's damage grows the longer it lives. Watch the swap after Mournful Blow.",
      "Horror first, then the boss. Don't touch the Foglurker, and stop for a moment after each taunt."),
    boss(3345, 250075, "Gharalis the Abyssal", "On the stone platform in the deep water of the Undergrove.",
      "Pull the fish off the three pearls with a hunter pet, then swim all three to the empty stands within a minute. Tank him at the edge and walk clockwise. "
      .. "When he falls, Kathris appears: burn her to 40% within half a minute, or he gets up again.",
      {
        { "Rotting Spit", "It leaves pools. Keep moving clockwise between them." },
        { "Vicious Bite", "About every 20 seconds, with a 20 second bleed. Swap tanks on each one." },
        { "Boiling Scream", "20 seconds of raid damage. Use a healing cooldown." },
        { "Reeking Miasma", "Step into the water to lose it, but get out when the water boils." },
        { "Kathris", "The off-tank without a bleed picks her up. If she isn't at 40% in 30-35 seconds, he returns at full health but takes 20% more damage. At 40% she stuns everyone for 8 seconds and he stays down." },
      },
      "Stand at the edge with your back to the water, walk clockwise and swap on every Vicious Bite.",
      "Five healers. Save cooldowns for Boiling Scream, and top up the raid before Kathris reaches 40% and stuns everyone.",
      "Burst for Kathris's half minute. If he returns, use cooldowns on him: he takes 20% more. Dip in the water to lose the Miasma."),
    boss(3346, 250077, "Kathris the Haunted", "In the burial chamber behind Gharalis.",
      "She starts at about 40% health. Set up an interrupt order for Shriek, swap tanks on Shrouding Bolt and stack at the wall for each Soul Tether.",
      {
        { "Shriek", "Interrupt every one." },
        { "Shrouding Bolt", "Swap tanks after each bolt." },
        { "Tortured Mind and Soul Rip", "Decurse Tortured Mind. Never dispel Soul Rip." },
        { "Soul Tether", "At 30%, 20% and 10% marked players stack at a wall spot, a new one each time going clockwise from the door. Kill the souls before they reach her." },
        { "Aura of Fear and puddles", "Stay out of the middle. The puddles don't go away." },
      },
      "Swap after every Shrouding Bolt and keep her out of the middle of the room.",
      "Raid cooldown for Haunt. Decurse Tortured Mind, but leave Soul Rip alone.",
      "Interrupts first. Keep area damage ready for the souls at 30%, 20% and 10%."),
    boss(3341, 249787, "Anara Chillwind", "In the round arena of the Southern Peaks.",
      "Two tanks. Hold her at the rim near the bridge. Marked players go to the wall before anyone dispels them. She resets if she leaves the arena.",
      {
        { "Lunar Mark and Umbral Mark", "Three marked players walk to the wall; then a priest or paladin dispels them." },
        { "Lunar Fire and Umbral Fire", "The tank steps 10 yards clear and the other tank takes over." },
        { "Starfall", "Stand still while she casts, then the raid takes one step the same way." },
        { "Lunar Cascade", "Three knockbacks. Keep them from throwing you into an Umbral void: the voids kill." },
        { "Singularity", "Near 2:20 it pulls for 15 seconds. Run outward the whole time." },
      },
      "Tank at the rim near the bridge. With Lunar or Umbral Fire, step 10 yards out while the other tank taunts.",
      "Don't dispel a mark until the player is at the wall. Heal on the move during Singularity.",
      "Marked: walk to the wall first. Move together after Starfall and never stand between a void and a knockback."),
    boss(3342, 253861, "Elder Minderel", "On the snowy shore of the Southern Peaks, where Ala'ro lies wounded.",
      "Heal the friendly Ala'ro. The fight starts with the first heal. Stay on the snow: it resets in the water. Kill the two huntresses, tanked apart, one after the other. Then Minderel joins the fight.",
      {
        { "Healing Ala'ro", "Hold Ala'ro at 90-95% until both huntresses are dead, then fill the bar. Too low and the fight resets. Leave Minderel alone until the bar is full: he takes almost no damage before that." },
        { "Sylandris and Aelandra", "Tank them apart. Sentinels run at the healers from 24 seconds on; pick them up." },
        { "Druids", "Kill Druids of the Talon as they land, since they drain Ala'ro. A Druid of the Claw charges in about once a minute: nobody tanks it. Stun it, kite it and burn it." },
        { "Crystallize and Cyclonic Winds", "Minderel freezes for 10 seconds as he joins, then about every 45, and takes 25% more Fire damage: use cooldowns. Give Cyclonic Winds room." },
        { "Faerie Fire, Enfeeble and Bloom", "Swap tanks on Faerie Fire, decurse Enfeeble and cure Bloom." },
        { "Moonfire and Lucent Beam", "Moonfire is the biggest damage on the raid. Walk away from the others with Lucent Beam; a priest or paladin dispels it." },
      },
      "One huntress each, well apart. Grab the Sentinels before they reach the healers. Later, swap on Faerie Fire.",
      "Split between Ala'ro and the raid: 90-95% first, full once the huntresses are dead. Decurse Enfeeble, cure Bloom.",
      "Druids of the Talon first, then the marked huntress. Step 12 yards out of Lunar Rage. Burst during Crystallize."),
    boss(3343, 250074, "Tracker Stillwind", "On the open plateau of the Southern Peaks. There are no walls to stop a fall.",
      "The fight switches between fire and frost about every 46 seconds. Two tanks, with the boss turned away in the middle. Keep one armed ice trap there for the wind. He speeds up near 15%.",
      {
        { "Serrated Barb", "A bleed on five players. Heal them through it." },
        { "Multi-Shot", "A cone with a 4 second cast at a random player. Step out sideways; backing up keeps you in it." },
        { "Fire half", "Burning Blade hits the tank and everyone within 5 yards of them. Melee stay at his back." },
        { "Freezing Arrow", "Frost half: step off the rings, which arm after 3 seconds and stay for the whole fight." },
        { "Howling Wind", "Near 1:00 and 1:29. One player springs the middle trap and the whole raid stands on its ice: a light push comes first, a hard one 7 seconds later." },
        { "Pierce Armor", "Frost half: it cuts the tank's armor by 75% for 15 seconds. The off-tank taunts as it lands." },
      },
      "Swap on Pierce Armor and keep him in the middle of the plateau, far from the edges.",
      "Watch the five bleeding players and the tank with pierced armor. Be on the ice before the hard push.",
      "Step out of Multi-Shot, keep off the armed rings, and get onto the middle trap's ice for Howling Wind."),
    boss(3344, 250076, "Ancient of Decay", "At the edge of the clearing in the Verdant Labyrinth.",
      "Two tanks. Pick a cure spot on his left side. Priests, paladins and shamans stand near it and clear Mycosis there.",
      {
        { "Mycosis", "Three players every 12 seconds. Walk to the cure spot, then get it cleansed. It leaves mushrooms that infect again, so keep clear of the spot. Druids can't remove it, and don't use a Disease Cleansing Totem." },
        { "Spore Explosion", "Stay 5 yards apart." },
        { "Rotting Breath", "A cone every 17-20 seconds. Swap tanks at 2 stacks." },
        { "Putrefaction", "He channels for 8 seconds about every 50. The raid walks clockwise out of it." },
        { "Putrid Strike", "A heavy hit on the tank." },
      },
      "Keep him facing away at the edge of the clearing. Never take a third Rotting Breath stack.",
      "Priests, paladins and shamans cure Mycosis at the spot on his left. Druids look after the tanks.",
      "Take Mycosis to the cure spot, stay 5 yards apart and walk clockwise when he channels."),
    boss(3339, 250080, "Time-Lost Battalion", "In the ruins of the Verdant Labyrinth.",
      "Three commanders come one at a time: Vaelorian, Basaltus and Astraea. The next one joins when the last is a little under half health. Later they return in the same order. Archers join from the west: kill them first.",
      {
        { "Vaelorian", "Dispel Fel Kindling at once. Run Chaos Brand's fire along the edge. Spread out 10 yards for Metamorphosis." },
        { "Basaltus", "Face him to a wall. Stay out of the Boulder Toss line and decurse Curse of the Mountain. Nobody can avoid Avalanche Wave: it hits and throws the whole raid after a 4 second cast. Be at full health." },
        { "Astraea", "Break Prismatic Aegis. Dispel Arcane Bloom only at the edge." },
        { "Reinforcements", "They come from the west. Archers first." },
      },
      "Taunt each commander the moment they return. Save a cooldown for Metamorphosis, and face Basaltus to a wall.",
      "Fel Kindling off at once, Arcane Bloom only at the edge. Top everyone up while Basaltus casts Avalanche Wave.",
      "Archers, then the commander. Break Astraea's shield fast, and spread out 10 yards during Metamorphosis.",
      { targets = { "Vaelorian", "Basaltus", "Astraea" } }),
    boss(3340, 257638, "Sylvestris Dusksong", "In the round ruin at the end of the Verdant Labyrinth, with the bird Stormwraith.",
      "They share one health pool, but only one can be hurt at first. Hit Sylvestris to about 80%, then the bird to about 60%. Then she mounts it, neither is protected and you hit both.",
      {
        { "Elune's protection", "The protected one takes almost no damage, so hit the other. It ends when she mounts the bird." },
        { "Ricochet", "Stay 10 yards apart." },
        { "Charged Shot", "A 4 second cast at the tank. Use a defensive; then the other tank taunts." },
        { "Ruination", "A curse on five players every 30-35 seconds. A mage or druid removes it within 15 seconds." },
        { "Rain of Arrows and Lightning Aura", "Leave the arrows. Below 60%, only tanks and melee stay within 10 yards of the bird." },
      },
      "A defensive for each Charged Shot, then the other tank taunts. Hold the bird 10 yards from the raid below 60%.",
      "Mages and druids clear Ruination within 15 seconds. Top up the tank before Charged Shot lands.",
      "Hit the one without protection; once she rides the bird, hit both. Stay 10 yards apart the whole fight.",
      { targets = { "Sylvestris Dusksong", "Stormwraith" } }),
    boss(3347, 250082, "Council of Thorns", "On the star platform in the Emerald Antechamber, once the three wings are clear.",
      "Four tanks and five healers against four druids who share one health pool. Hold Lady Starsong 25-30 yards to the west. If one of them leaves the chamber, the fight resets.",
      {
        { "Baelin Ashleaf", "Use tank cooldowns against his bear form. He is stunned for 10 seconds after each roar and takes 25% more damage: burst him." },
        { "Mave Whisperwind", "Interrupt Tranquility, about every 21 seconds." },
        { "Elder Sendariel", "Hurricane covers 40 yards. Stay more than 20 yards from him, and kill his treants." },
        { "Lady Starsong", "Starsurge and Moonfire hit hard. Cure Insect Swarm on five players." },
      },
      "One druid each, all kept inside the chamber. Baelin's tank needs cooldowns. Starsong's stays 25-30 yards west.",
      "Assign a healer to each tank. Cure Insect Swarm at once and stay out of Hurricane.",
      "Shared health: hit Baelin while he is stunned. Set an interrupt order for Mave's Tranquility.",
      { targets = { "Baelin Ashleaf", "Mave Whisperwind", "Elder Sendariel", "Lady Starsong" } }),
    boss(3348, 250078, "Nythus the Dreambound", "At the north end of the Rootspire. The dragon never moves.",
      "Take your places first: the fight starts when somebody talks to him. Two tanks and five or six healers. The raid stacks on the east side, 20 yards out. Save every cooldown for Dreamless Waking near 1:26. The fight ends at about 10% health.",
      {
        { "Emerald Lightning", "It hits the farthest player every 16 seconds. One soaker stands 13 yards or more from everyone." },
        { "Breath of Decay", "A 40 yard cone in front every 18 seconds. Swap tanks after each." },
        { "Crushing Brambles", "Five players from 30 seconds, then every 51. Swap to the brambles at once: a trapped player dies after 25 seconds." },
        { "Unstable Dream", "A knockback near 51 seconds. Stand where it won't throw you into the breath. For about 30 seconds after it you cast faster and regain mana, but take 15% more damage." },
        { "Dreamless Waking", "Near 1:26 Nythus is stunned for 10 seconds and takes double damage." },
      },
      "Swap after each Breath of Decay. Nobody else ever stands in front.",
      "Rootbound Agony never stops, so plan your mana. Heal the Lightning soaker and players in brambles first.",
      "Brambles come first. Hold cooldowns for the 10 seconds of Dreamless Waking, when damage counts double."),
    boss(3349, 250079, "The Wild King", "At the top of the Rootspire, the last boss.",
      "Two tanks, five healers. Hold him in the middle: there are no walls. About every 40-45 seconds he takes a new shape. From 85% Dreamfall hurts the whole raid until he dies, and from 65% Wild Spirits keep coming. "
      .. "Bring nature resistance.",
      {
        { "Raven", "Swap tanks on Dire Laceration, which halves healing on them. Dreadful Screech fears the raid: use Fear Ward or Tremor Totem." },
        { "Lizard", "Chain Lightning hits the tank and jumps 10 yards: everyone else keeps 10 yards from the tank. Ranged players and healers stand about 22 yards out, 5 yards apart. Savage Slam leaps at a random player after 3 seconds and stuns within 15 yards." },
        { "Spider", "Cure Malignancy. When he starts Silken Tomb, everyone stacks within 10 yards so area damage breaks the five cocoons." },
        { "Dreamfall", "Nature damage on everyone every 2 seconds from 85% until he dies. It can't be avoided: healers heal through it." },
        { "Wild Spirits", "One every 8 seconds from 65% to the end. If it chases you, lead it past the boss. Slow and kill it before it reaches you: it explodes for about 10 yards." },
        { "Wild Form", "From about 45% he bleeds, shocks and poisons at once. Only the tank stands in front. Assimilation pools come every 10 seconds and heal him, so keep them away from him." },
      },
      "Hold him in the middle, swap on Dire Laceration and stand alone in front once Wild Form starts.",
      "Fear Ward or Tremor Totem for the raven, cures for the spider, and steady raid healing for Dreamfall from 85% to the end.",
      "Keep 10 yards from the tank for the lizard, stack for the spider's cocoons and kill each Wild Spirit before the boss."),
  },
  prepare = {
    tip("Raid setup", "20 players at level 60, no attunement. Two tanks and four or five healers for most bosses, but four tanks for the Council of Thorns. "
      .. "Bring priests or paladins for dispels, mages or druids for curses, and an interrupt order."),
    tip("What to bring", "Nature, frost and shadow protection potions, Free Action Potions and poison cures. The Flasks of Natural Accuracy, Aggression, Precision and Swiftness "
      .. "give an extra bonus here and in the Barrow Deeps. World buffs fall off when you enter."),
    enter("Hyjal Summit", on.hyjal("Hyjal Summit", 89.8, 32.7),
      "Fly to the Summit of Eternity in Mount Hyjal and ride east to the raid entrance."),
  },
  inside = {
    tip("Choose your wing", "Bandalar guards the way in. After him the Undergrove, the Southern Peaks and the Verdant Labyrinth can be cleared in any order. "
      .. "The Rootspire opens once all nine wing bosses are dead."),
    tip("The Wild King Must Die", "Pick up Jereman's quest after Nythus, before the last fight. If you finished it before it had a reward, claim yours from Rix Xizzix in Booty Bay."),
  },
  after = {
    tip("Loot", "Kathris drops the Tier 1 shoulder tokens, Tracker Stillwind the boots and the Wild King the chest. " .. TOKENS),
    visit("Tier 1 shoulders, chest and boots", LOREN, "Take your tokens to Loren Ravenlock in Mount Hyjal. The Weight of the World (shoulders) asks for the Mantle of the Grand Crusader "
      .. "from Balnazzar and the Shattered Pauldron of Rivendare from Baron Rivendare, on the two sides of Stratholme. Heart of Flesh, Heart of Stone (chest) asks for the Direhorn Matriarch's Heart and the Stone Heart of the Watcher "
      .. "from Shaper's Terrace. The Path of Frost (boots) asks for an Everfrost Sample from Ras Frostwhisper and Gandling's Signet Ring from Darkmaster Gandling in Scholomance."),
  },
}

-- Attunement and dungeon guides a raid builds on, and the guides that should point back to it.
local LINKS = {
  ALLIANCE = {
    [onyxia.id] = { "onyxia-attunement", "dungeon-upper-blackrock-spire" },
    [deeps.id] = { "dungeon-blackmaw-hold", "dungeon-dire-maul-west", "dungeon-dire-maul-north" },
    [summit.id] = { "dungeon-stratholme", "dungeon-shapers-terrace", "dungeon-scholomance" },
  },
}
LINKS.HORDE = { [onyxia.id] = { "attunement-onyxia-horde", "dungeon-upper-blackrock-spire" },
  [deeps.id] = LINKS.ALLIANCE[deeps.id], [summit.id] = LINKS.ALLIANCE[summit.id] }

for _, faction in ipairs({ "ALLIANCE", "HORDE" }) do
  local route = routes[faction]
  local known = {}
  for _, section in ipairs(route.sections) do known[section.id] = section end
  for _, raid in ipairs({ onyxia, deeps, summit }) do
    local section = { id = raid.id, title = raid.title, zone = raid.zone, instance = raid.instance, instanceID = raid.instanceID,
      raid = raid.raid, bosses = raid.bosses, sources = raid.sources, links = LINKS[faction][raid.id],
      levels = { 60, 60 }, minimum = 60, side = true, category = "dungeon", verified = false, steps = {} }
    for _, phase in ipairs({ "prepare", "inside", "after" }) do
      for _, step in ipairs(raid[phase]) do
        local row = { phase = phase }
        for key, value in pairs(step) do row[key] = value end
        section.steps[#section.steps + 1] = row
      end
    end
    route.sections[#route.sections + 1] = section
  end
  local attunement = known[LINKS[faction][onyxia.id][1]]
  attunement.links = attunement.links or {}
  attunement.links[#attunement.links + 1] = onyxia.id
end
