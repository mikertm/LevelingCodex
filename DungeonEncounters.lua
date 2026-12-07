-- Fight notes shared by the Alliance and Horde routes. Encounter IDs stay in the route tables.
-- Classic notes expand the existing audited boss tips. Additional encounter sources:
-- https://www.method.gg/wow-forever/dungeons/hall-of-thanes
-- https://www.method.gg/wow-forever/dungeons/the-drowned-city
-- https://www.method.gg/wow-forever/dungeons/kroldok-stronghold
-- https://www.method.gg/wow-forever/dungeons/razorfen-downs
-- https://www.wowhead.com/forever/guide/maraudon-dungeon-overview-location-rewards
-- Keep ability names and responses short enough for the in-game step window.
local mechanics = {
  -- Ragefire Chasm
  ["Oggleflint"] = { { "Cleave", "Tank: face him away from the group. Melee: stay behind him." } },
  ["Taragaman the Hungerer"] = {
    { "Uppercut", "Fight in the middle of the platform to stay out of the lava." },
    { "Fire Nova", "Ranged stay back. Heal melee after the blast." },
  },
  ["Jergosh the Invoker"] = {
    { "Immolate", "Dispel the fire damage over time." },
    { "Curse of Weakness", "Remove it from the tank when possible." },
  },
  ["Bazzalan"] = { { "Poison", "Cleanse the tank while focusing the boss." } },

  -- Hall of Thanes
  ["Faldrim Anvilmar"] = {
    { "Anvilmar's Curse", "Decurse the tank." },
    { "Mind Blast", "Interrupt when available." },
  },
  ["Magmatus"] = {
    { "Fire Nova", "Tank away from the group so ranged stay clear." },
    { "Combust", "Heal whoever takes the fire damage." },
  },
  ["Plunder"] = { { "Knock Away", "Fight with the tank's back to a wall on cleared ground." } },
  ["Durgen Dirgehammer"] = {
    { "Fear", "Clear nearby packs first. Fear Ward or Tremor Totem helps." },
    { "Rend", "Heal the tank through the bleed and golems." },
  },

  -- Ruins of Lordaeron
  ["Witherfang"] = { { "Poison", "Cleanse the tank if you can. Kill loose broodlings." } },
  ["The Baron"] = { { "Knockout", "Top up the tank before Knockout stuns them." } },
  ["Viktor the Vile (optional event)"] = { { "Five waves", "Start at full mana and keep waves off the healer." } },
  ["The Abandoned (optional event)"] = {
    { "Drain Life", "Interrupt or stun the channel." },
    { "Frost Nova", "Expect nearby players to be rooted." },
  },
  ["Bjork"] = { { "Green shield", "Use physical attacks while the shield blocks spells." } },
  ["Rath'mael"] = { { "Flamestrike", "Interrupt Flamestrike. If it lands, move out of the fire and bring the boss with you." } },
  ["Lordaeron Captain (rare, may be absent)"] = { { "Patrols", "Pull the captain back onto cleared ground." } },

  -- Deadmines
  ["Rhahk'Zor"] = { { "Slam", "Healers keep the tank healthy through the stun." } },
  ["Miner Johnson (rare, may be absent)"] = { { "Armor reduction", "Tank damage builds as the fight goes on. Focus the rare." } },
  ["Sneed's Shredder"] = {
    { "Fear", "Clear the mill before the pull so feared players stay safe." },
    { "Disarm", "Sneed jumps out when the Shredder breaks. Let the tank regain threat." },
  },
  ["Gilnid"] = { { "Molten Metal", "Use Blessing of Freedom to clear the slow." } },
  ["Mr. Smite"] = { { "War Stomp", "Kill both Blackguards before the group stun and weapon swaps." } },
  ["Captain Greenskin"] = { { "Cleave", "Keep everyone except the tank behind him." } },
  ["Edwin VanCleef"] = { { "Blackguard reinforcements", "Clear the first pair quickly and be ready for more at lower health." } },
  ["Cookie"] = { { "Self-healing", "Focus Cookie to shorten the fight." } },

  -- Wailing Caverns
  ["Kresh"] = { { "Heavy armor", "Use spells against Kresh's heavy armor." } },
  ["Lady Anacondra"] = {
    { "Sleep and Healing Touch", "Interrupt Sleep first and use the next interrupt on her heal." },
    { "Thorns", "Watch melee health if the buff stays up." },
  },
  ["Lord Cobrahn"] = {
    { "Druid's Slumber and Healing Touch", "Save interrupts for the sleep and heal." },
    { "Serpent form", "Finish him quickly after the change." },
  },
  ["Deviate Faerie Dragon (rare, may be absent)"] = { { "Druids of the Fang", "Stop their sleep casts and kill them first." } },
  ["Lord Pythas"] = {
    { "Sleep and Healing Touch", "Interrupt both when possible." },
    { "Thunderclap", "Ranged stay back from the melee slow." },
  },
  ["Skum"] = { { "Chained lightning", "Spread out to limit jumps." } },
  ["Lord Serpentis"] = { { "Sleep and Healing Touch", "Clear his guards and save interrupts for both casts." } },
  ["Verdan the Everliving"] = { { "Grasping vines", "Healers: get within range of the tank before the root lands. Keep the tank topped up." } },
  ["Mutanus the Devourer"] = {
    { "Escort waves", "Protect the Disciple until the boss arrives." },
    { "Stun, fear and sleep", "Ranged stay clear of melee. Ready fear breaks and dispels." },
  },

  -- Shadowfang Keep
  ["Rethilgore"] = { { "Soul Drain", "Heal the stunned target through the drain." } },
  ["Razorclaw the Butcher"] = { { "Butcher Drain", "Heal the affected player until the drain ends." } },
  ["Baron Silverlaine"] = { { "Veil of Shadow", "Use a defensive while healing on the tank is reduced." } },
  ["Commander Springvale"] = {
    { "Holy Light", "Interrupt the heal." },
    { "Divine Shield", "Resume attacking when the shield drops." },
  },
  ["Odo the Blindwatcher"] = { { "Rising damage", "He hits harder at 75, 45 and 25 percent health. Tank: save a defensive for the last stretch." } },
  ["Deathsworn Captain (rare, may be absent)"] = { { "Cleave", "Keep the group behind the captain." } },
  ["Fenrus the Devourer"] = { { "Toxic Saliva", "Cleanse the poison from the tank." } },
  ["Wolf Master Nandos"] = { { "Summoned worgs", "Pick them up and kill them as they appear." } },
  ["Archmage Arugal"] = {
    { "Void Bolt", "Step behind a pillar to break line of sight on Void Bolt." },
    { "Teleport", "Reposition when he moves." },
    { "Mind control", "Crowd control the player until the curse wears off." },
  },

  -- Blackfathom Deeps
  ["Ghamoo-ra"] = { { "Trample", "Ranged stay clear. Use spells and armor debuffs against his heavy armor." } },
  ["Lady Sarevess"] = {
    { "Forked Lightning", "Keep her facing away from the party." },
    { "Frost Nova", "Be ready to heal players rooted within shooting range." },
  },
  ["Gelihast"] = { { "Net", "Fight on cleared ground so rooted players can stay put safely." } },
  ["Lorgus Jett"] = { { "Shaman casts", "Clear the cultists and save an interrupt for Jett." } },
  ["Baron Aquanis (Horde quest)"] = { { "Fathom Stone", "Clear around the stone before summoning and let the tank establish threat." } },
  ["Twilight Lord Kelris"] = {
    { "Sleep", "Dispel the healer quickly if they are put to sleep." },
    { "Mind Blast", "Be ready to heal the tank through Mind Blast." },
  },
  ["Old Serra'kis"] = { { "Underwater pull", "Start with a full breath bar or use water breathing." } },
  ["Aku'mai"] = {
    { "Poison clouds", "Move the boss and party out of the poison." },
    { "Frenzy", "Save tank cooldowns and extra healing for the burst." },
  },

  -- Excavation Site: Wetlands
  ["Saltspine"] = { { "Dust Storm", "Ranged: stay back. Give the tank time to build threat through the misses." } },
  ["Shadetooth"] = {
    { "Fear roar", "Clear the hidden raptors in the grass before pulling." },
    { "Enrage", "Save defensive cooldowns for low health." },
  },
  ["Highland Horror (optional)"] = {
    { "Wild Regeneration", "Interrupt the heal." },
    { "Roots", "Fight away from the Oil Slimes so rooted players stay safe." },
  },
  ["Relic Guardian"] = { { "Stomp", "Ranged stay back. Keep the guardian facing away on clear ground." } },

  -- City of Dalaran
  ["Atrexis the Grave Knight"] = {
    { "Unholy Frenzy", "Purge Unholy Frenzy if you can. Keep the tank topped up while it lasts." },
    { "Skeletons and disarm", "Kill the necromancers first. Give a disarmed tank time to recover threat." },
  },
  ["Lyn the Ignored (optional, needs the Tome of Dalaran)"] = { { "Curse of Thorns", "Decurse the tank and pick up the skeletons." } },
  ["Arcane Anomaly"] = {
    { "Focal Blast", "Follow the rotation from close behind the boss." },
    { "Arcane Bolt", "Plan for heavy spell damage on the tank." },
  },
  ["Arcanic Enigma"] = {
    { "Mana Burn", "Interrupt the Mana Phantoms and kill them first." },
    { "Manamorph", "Dispel Manamorph promptly. Ranged: stay outside the silence." },
  },
  ["Unstable Sentinel"] = {
    { "Arcing Smash", "Face the boss away from the party." },
    { "Malfunction", "Keep ranged outside its reach or stun before the cast." },
  },
  ["Fel Ancient"] = {
    { "Fel Timbers", "Move out of the green pools." },
    { "Entangle", "Break roots so players can leave the pools." },
  },
  ["Mana Devourer"] = { { "Debilitate", "Use damage cooldowns before the party runs low on mana." } },
  ["Shade of the Archmage"] = {
    { "Bounding Mana", "Dodge each projectile on the way out and back." },
    { "Polymorph and Evocation", "Expect a group polymorph when the Shade runs out of mana." },
  },

  -- Gnomeregan
  ["Grubbis"] = { { "Chomper", "Pick up Grubbis and his pet together, then stun and focus one at a time." } },
  ["Viscous Fallout"] = { { "Nature damage", "Armor will not absorb it. Give the tank steady healing." } },
  ["Electrocutioner 6000"] = {
    { "Chain Bolt", "Spread out so fewer players are hit." },
    { "Megavolt", "Keep the boss facing away from the party." },
  },
  ["Crowd Pummeler 9-60"] = { { "Crowd Pummel", "Tank against a wall and keep the party away from ledges." } },
  ["Dark Iron Ambassador (rare, may be absent)"] = { { "Fire shield", "Let ranged handle the damage while the shield burns nearby players." } },
  ["Mekgineer Thermaplugg"] = {
    { "Walking bombs", "Assign a ranged player to the pillar buttons. Deal with walking bombs as they appear." },
    { "Knock Away", "Taunt back after the tank loses threat." },
  },

  -- Razorfen Kraul
  ["Roogug"] = { { "Earth Rumbler", "Control nearby quilboar and kill the elemental first." } },
  ["Aggem Thorncurse"] = {
    { "Boar Spirit", "Tank picks up the spirit as soon as it appears." },
    { "Chain Heal", "Interrupt the heal to stop it bouncing." },
  },
  ["Death Speaker Jargba"] = { { "Mind control", "Stun or sheep the player and hold area damage briefly." } },
  ["Overlord Ramtusk"] = { { "Thunderclap", "Ranged stay back and heal melee after the hit." } },
  ["Agathelos the Raging"] = {
    { "Charge", "Let the tank be first in." },
    { "Enrage", "Save a defensive for the end." },
  },
  ["Blind Hunter (rare, may be absent)"] = { { "Sonic Burst", "Healers and casters stay out of the nearby silence." } },
  ["Earthcaller Halmgar (rare, may be absent)"] = {
    { "Earth Rumbler", "Let the tank pick it up." },
    { "Earthbind Totem", "Kill the totem or move out of its slow." },
  },
  ["Charlga Razorflank"] = {
    { "Renew", "Interrupt healing casts when possible." },
    { "Chain Bolt", "Spread to limit jumps between players." },
  },

  -- Scarlet Monastery
  ["Interrogator Vishas"] = { { "Immolate", "Dispel the fire damage over time after handling his guards." } },
  ["Ironspine (rare, may be absent)"] = {
    { "Poison cloud", "Move the fight out of the cloud." },
    { "Curse of Weakness", "Decurse the tank." },
  },
  ["Fallen Champion (rare, may be absent)"] = { { "Cleave", "Face the Champion away from the group." } },
  ["Azshir the Sleepless (rare, may be absent)"] = {
    { "Soul Siphon", "Interrupt the channel." },
    { "Call of the Grave", "Top up marked players before the debuff expires." },
    { "Fear", "Clear nearby packs before the pull." },
  },
  ["Bloodmage Thalnos"] = { { "Flame Spike", "Melee step back during the cast. Healers stay at range." } },
  ["Houndmaster Loksey"] = { { "Bloodlust", "Kill or control the hounds first and stun Loksey during his burst." } },
  ["Arcanist Doan"] = {
    { "Detonation", "Run out when he shields himself and starts casting." },
    { "Polymorph and Silence", "Spread out and keep the healer away from Doan." },
  },
  ["Herod"] = {
    { "Whirlwind", "Melee back out and the tank kites if needed." },
    { "Enrage and trainees", "Save a defensive for low health. Be ready for trainees after the kill." },
  },
  ["High Inquisitor Fairbanks"] = {
    { "Heal", "Interrupt the heal and decurse Curse of Blood." },
    { "Fear and Sleep", "Clear the hidden room approach so crowd control cannot pull more enemies." },
  },
  ["Mograine and Whitemane"] = {
    { "Hammer of Justice and Divine Shield", "Heal through Mograine's stun and wait out his immunity." },
    { "Deep Sleep and Scarlet Resurrection", "Whitemane sleeps the party and raises Mograine. Pick him up again and finish Whitemane first." },
  },

  -- Razorfen Downs
  ["Tuten'kash"] = { { "Poison and webs", "Cleanse the poison and keep the tank up through the webs." } },
  ["Plaguemaw the Rotting"] = { { "Disease", "Cleanse it from the tank and keep the boss away from other packs." } },
  ["Mordresh Fire Eye"] = {
    { "Fireball", "Interrupt Fireball." },
    { "Fire Nova", "Ranged: stay clear of the blast. Healers: top up melee afterward." },
  },
  ["Glutton"] = {
    { "Disease Cloud", "Stay out of melee range unless needed." },
    { "Enrage", "Use damage cooldowns early to limit how long his damage can ramp." },
  },
  ["Ragglesnout (rare, may be absent)"] = {
    { "Heal and Shadow Word: Pain", "Interrupt the heal and dispel the damage over time." },
    { "Dominate Mind", "Control the charmed player until it wears off." },
  },
  ["Amnennar the Coldbringer"] = {
    { "Frost Nova", "Keep the healer away from melee before the root." },
    { "Frost adds", "Pick them up and kill them before resuming the boss." },
  },

  -- Uldaman
  ["Revelosh"] = { { "Chain Lightning", "Interrupt and spread out to limit the jumps." } },
  ["The Lost Dwarves (Baelog, Eric and Olaf)"] = { { "Three dwarves", "Control Eric, face Olaf away and use cover against Baelog's arrows." } },
  ["Ironaya"] = {
    { "Arcing Smash", "Keep her front clear except for the tank." },
    { "Stomp and knock-up", "Spread out. Healers: keep the tank topped up through the stomp and knock-up." },
  },
  ["Obsidian Sentinel"] = { { "Obsidian shards", "Kill summoned shards quickly before they can heal the Sentinel." } },
  ["Ancient Stone Keeper"] = { { "Sand Storms and pulses", "Ranged stay back. Everyone steps out of the moving sand storms." } },
  ["Galgann Firehammer"] = { { "Fire Nova and Flame Lash", "Interrupt when available and keep ranged clear of the nova." } },
  ["Grimlok"] = { { "Lightning Bolt and Shrink", "Kill the basilisks first. Interrupt Lightning Bolt." } },
  ["Archaedas"] = { { "Animated guardians", "Tank: hold Archaedas. Everyone else: switch to awakened dwarves and watchers." } },

  -- The Stockade has its own named boss abilities in the route.
  ["Bruegal Ironknuckle"] = { { "Nearby prisoners", "Clear them before pulling the rare." } },

  -- The Drowned City
  ["Zul'Alai"] = {
    { "Monstrous Slam", "Step out of melee before the cast finishes to avoid the stun." },
    { "Rotted Strike", "Ranged: stay back. Dispel the tank first to clear the attack and movement slows." },
    { "Undying Oath", "At 30% health, use tank defensives to handle faster attacks. Finish Zul'Alai before he heals back up." },
  },
  ["Var'Taka"] = {
    { "Brinescale Priestesses", "Control or kill both priestesses first. They heal themselves and Var'Taka." },
    { "Harpoon and Cleave", "Tank: face Var'Taka away from the group. If Harpoon pulls you in, get behind him to dodge Cleave." },
  },
  ["Captain Dreadrise"] = {
    { "Waterbolt Volley", "Interrupt the party-wide cast. Dreadrise can also be stunned." },
    { "Embrine", "Switch to the Abyssal Bubble immediately and break it before the trapped player drowns." },
  },
  ['"Pyromancer" Braxton'] = { { "Head Smash", "Keep the tank healthy through the stun and clear nearby pirates before pulling." } },
  ["Deathless Marrow"] = {
    { "Bloodbolt", "Heal the whole party through Bloodbolt." },
    { "Reinforcements", "Kill Shield Slam Guardians first. Bring adds to Marrow for cleave and interrupt Sorcerer Fireballs." },
    { "Poisoned Blood", "Each add you kill makes Marrow take 20% more damage. Use the opening to focus the boss." },
  },
  ["Gill"] = { { "Throw Dynamite", "Move out of the bomb landing area." } },
  ["Umbra"] = { { "Rend", "Several bleeds can stack up. Kill the Muckdwellers first." } },
  ["Primeval Elemental (optional)"] = {
    { "Freeze Water", "Heal through the group hit and keep an eye on breath while slowed." },
    { "Waterbolt", "Keep the tank topped up. If you're running out of breath, surface through the opening above." },
  },
  ["Min'loth the Serpent"] = {
    { "Drench", "In troll form, keep the tank healthy through the heavy single-target hit." },
    { "Deluge", "Interrupt Deluge if you can. Heal the group if it goes through. Min'loth returns to full health in serpent form." },
    { "Fear and Poison Bolt Volley", "In serpent form, use fear breaks and cleanse the poison quickly." },
  },

  -- Krol'dok Stronghold
  ["Slavecrusher Grox"] = { { "Force Compliance", "Pick up the prisoners he pulls into the fight and keep them off the healer." } },
  ["Twilight Commander Zarmok"] = { { "Stacking bleed", "Keep the tank topped up. Use a tank defensive as the bleed stacks build." } },
  ["War Handler Ashka"] = { { "Command: Kill!", "Control and kill Snarlfang and Terrorhowl first. Help the player they fixate on." } },
  ["Nar'gurk"] = {
    { "Convert", "Use controlled damage to bring the charmed player to half health and free them." },
    { "Shadow Bolt Volley", "Be ready to heal the whole group." },
  },
  ["Bossman Toof"] = {
    { "Mortal Strike", "Use a tank defensive while Mortal Strike reduces healing." },
    { "Bloodlust and bridge adds", "Focus the shamans and control the Brutes coming from the bridge." },
  },
  ["Kroog"] = { { "Cleave", "Face Kroog away from the group and keep melee behind him." } },
  ["Overlord Mugg"] = {
    { "Mugg's Fury", "Expect harder tank damage after his weapon swaps." },
    { "Crushing Slam", "Spread so the leap and knockback catch fewer players." },
  },

  -- Zul'Farrak
  ["Antu'sul"] = {
    { "Called basilisks", "Pick up the adds quickly and keep them off the healer." },
    { "Healing", "Save an interrupt for his low-health heal." },
  },
  ["Theka the Martyr"] = { { "Scarab form", "Physical attacks stop working during the transformation. Use spells." } },
  ["Witch Doctor Zum'rah"] = {
    { "Ward totem", "Destroy the ward totem. Tank: pick up the zombies." },
    { "Shadow Bolt Volley", "Interrupt the party-wide cast." },
  },
  ["Shadowpriest Sezz'ziz"] = { { "Healing", "Interrupt and focus Sezz'ziz before Nekrum." } },
  ["Nekrum Gutchewer"] = { { "Pyramid waves", "Keep Nekrum and the last wave off the healer while the group finishes Sezz'ziz." } },
  ["Hydromancer Velratha"] = { { "Heals and frost bolts", "Interrupt the heal first. Keep ranged at a safe distance." } },
  ["Gahz'rilla (summoned)"] = {
    { "Gahz'rilla Slam", "Tank under the entrance arch to limit the launch and fall. Ranged stay back." },
    { "Freeze Solid and Icicle", "Dispel the stun and interrupt the slowing ice cast." },
  },
  ["Chief Ukorz Sandscalp and Ruuzlu"] = { { "Enrage and cleave", "Control Ruuzlu and keep the group behind Ukorz." } },

  -- Maraudon
  ["Noxxion"] = { { "Noxxion's Spawn", "Kill the small elementals while Noxxion is immune." } },
  ["Razorlash"] = { { "Cleave", "Fight behind the boss once the tank pulls it off its patrol." } },
  ["Lord Vyletongue"] = { { "Blink", "Move with him after clearing the satyr guards." } },
  ["Celebras the Cursed"] = { { "Roots and corrupted spirits", "Break roots where possible and kill the summoned spirits." } },
  ["Landslide"] = { { "Knockback and rock adds", "Tank away from drop-offs. Switch to the rock adds when they spawn at low boss health." } },
  ["Tinkerer Gizlock"] = { { "Goblin Dragon Gun and bombs", "Fight at his side and stay clear of the fire." } },
  ["Rotgrip"] = {
    { "Puncture", "Keep the tank healthy as the bleed stacks." },
    { "Fatal Bite", "Plan for a heavy bite and recovery on Rotgrip." },
  },
  ["Princess Theradras"] = { { "Dust field and knockback", "Tank against a wall and keep ranged spread." } },

  -- Sunken Temple
  ["Atal'alarion (statue event)"] = { { "Knockback", "Fight with room behind the group so the knockback stays safe." } },
  ["Troll minibosses (six balconies)"] = { { "Six balconies", "Work around the ring until all six guardians are down and the barrier drops." } },
  ["Jammal'an the Prophet and Ogom the Wretched"] = {
    { "Healing", "Focus Jammal'an and interrupt his heals." },
    { "Hex of Jammal'an", "Crowd control the transformed player." },
  },
  ["Dreamscythe"] = { { "Dragon breath", "Face the dragon away from the party." } },
  ["Weaver"] = { { "Dragon breath", "Keep the party behind the dragon." } },
  ["Morphaz"] = { { "Dragon breath", "Face the dragon away and spread ranged players." } },
  ["Hazzas"] = { { "Dragon breath", "Keep the dragon facing away while the group finishes the pair." } },
  ["Avatar of Hakkar (optional, needs Hakkari Blood)"] = { { "Flames of Hakkar", "Use the blood from the summoned servants to put out all four flames." } },
  ["Shade of Eranikus"] = {
    { "War Stomp", "Keep ranged and the healer clear of the nearby stun." },
    { "Deep Slumber", "If Deep Slumber hits the healer, use defensives or backup heals until they wake." },
  },

  -- Blackrock Depths
  ["Lord Roccor"] = {
    { "Ground Tremor", "Ranged: stay back from the tremor." },
    { "Flame Shock and Earth Shock", "Dispel Flame Shock and keep the tank topped up." },
  },
  ["High Interrogator Gerstahn"] = { { "Mind Blast and Shadow Word: Pain", "Interrupt Mind Blast and dispel the damage over time." } },
  ["Houndmaster Grebmar"] = { { "Demoralizing Shout and hounds", "Clear the hound packs first, then burn him; the shout lowers the tank's damage." } },
  ["Warder Stilgiss"] = {
    { "Frost Ward", "Frost spells are absorbed: mages and frost users switch school." },
    { "Frost Nova and Frostbolt Volley", "Spread, dispel the slows, and hold Verek apart until Stilgiss dies." },
  },
  ["The Vault (Watchman Doomgrip)"] = { { "Warbringer Constructs", "Tank all five together; kill the constructs, then Doomgrip. Loot the Secret Safe after." } },
  ["Princess Moira Bronzebeard (optional)"] = { { "Heals", "Interrupt her heals on the Emperor. Do not kill her if anyone needs The Royal Rescue." } },
  ["Ring of Law"] = { { "Arena waves", "Fight in the middle and save damage cooldowns for the random final opponent." } },
  ["Pyromancer Loregrain"] = { { "Searing Totem and Flame Shock", "Kill the totems and remove the fire damage over time if available." } },
  ["Lord Incendius"] = { { "Fire Storm and knockback", "Tank with your back to a wall and keep clear of the fire." } },
  ["Fineous Darkvire"] = { { "Holy Light", "Save an interrupt or stun for his heal." } },
  ["Bael'Gar"] = { { "Fire elementals", "Pick up the elementals and kill them quickly." } },
  ["General Angerforge"] = { { "Reinforcements", "Use damage cooldowns at low health and keep adds off the healer." } },
  ["Golem Lord Argelmach"] = { { "Chain Lightning", "Interrupt after clearing the nearby golems." } },
  ["Hurley Blackbreath"] = { { "Keg event", "Clear a safe spot before breaking the kegs. Keep the fight away from the bar crowd." } },
  ["Ribbly Screwspigot"] = { { "Bodyguards", "Control or kill the bodyguards one at a time." } },
  ["Plugger Spazzring"] = { { "Bar brawl", "Breaking his kegs turns the bar on you. Clear the patrons first, then pull him." } },
  ["Phalanx"] = { { "Fire Nova and Thunderclap", "Ranged stay back. The tank turns him from the group; he hits hard, not fast." } },
  ["Ambassador Flamelash"] = { { "Fire spirits", "Intercept the elementals before they reach and strengthen the boss." } },
  ["The Seven"] = { { "Successive dwarves", "Focus one dwarf at a time before the next joins." } },
  ["Magmus"] = { { "Fire jets", "Fight in clear gaps away from the jets." } },
  ["Emperor Dagran Thaurissan"] = { { "Moira's heals", "Keep pressure on the Emperor. Leave Moira alive for her quest." } },

  -- Lower Blackrock Spire
  ["Highlord Omokk"] = { { "Ogre guards and knockback", "Control one guard, kill the other, then Omokk with the tank's back to a wall." } },
  ["Shadow Hunter Vosh'gajin"] = { { "Shadow Priests, Hex and curse", "Kill or control the two priests first; remove the curse." } },
  ["War Master Voone"] = { { "Thrown axes and cleave", "Ranged spread out. Melee fight behind the boss." } },
  ["Mother Smolderweb"] = { { "Frontal stun", "Keep her facing away from the group." }, { "Stacking poison", "Cleanse the tank except when the Mother's Milk quest needs the poison." } },
  ["Urok Doomhowl (event)"] = { { "Ogre waves", "Pick up each wave as it arrives so it cannot reach the healer." }, { "Intimidating Roar", "Ranged and healer keep away from his fear." } },
  ["Quartermaster Zigris"] = { { "Healing potion", "Save a stun or interrupt for his heal." } },
  ["Halycon"] = { { "Heavy melee", "Clear her den first and keep the tank healed." } },
  ["Gizrul the Slavener"] = { { "Frenzy", "He arrives after Halycon. Save a defensive or enrage removal for him." } },
  ["Mor Grayhoof (summoned)"] = { { "Self-heals and forms", "Interrupt his heals; the tank turns him away when he takes a feral form." } },
  ["Overlord Wyrmthalak"] = { { "Dragonkin at half health", "Control both adds, kill the boss, then the adds." } },

  -- Upper Blackrock Spire
  ["Pyroguard Emberseer"] = {
    { "Blackrock Altar", "Three or more players click the altar. Use area damage on the Incarcerators." },
    { "Fire Nova and Flamebuffet", "Melee watch their health; burn him before the stacks build." },
  },
  ["Jed Runewatcher (rare, may be absent)"] = { { "Heavy melee", "Tank him with his back to a wall and burn him." } },
  ["Lord Valthalak (summoned)"] = {
    { "Spectral adds", "Kill each add at once: its channel kills the player it targets." },
    { "Shadow Bolt Volley", "From 40% the whole group takes shadow damage; use cooldowns and burn." },
  },
  ["Solakar Flamewreath"] = { { "Whelp and handler waves", "Tank picks up the waves. Use area damage on the whelps." } },
  ["Goraluk Anvilcrack"] = { { "Backhand", "It stuns the tank: a second player taunts until it ends." } },
  ["Warchief Rend Blackhand and Gyth"] = { { "Arena waves", "Hold the waves near the gate. Focus Gyth when he lands, then Rend." } },
  ["The Beast"] = {
    { "Fear and knockback", "Fight in the cleared corridor to keep players out of neighboring packs." },
    { "Fireball", "Healers keep the target up through the fire damage." },
  },
  ["General Drakkisath"] = { { "Conflagration", "The tank is disabled: a second tank or kiter takes him." }, { "Flamestrike", "Spread and move out of the fire. Control his guards first." } },

  -- Dire Maul: East
  ["Pusillin"] = { { "Imp reinforcements", "Clear the chase route and pick up the imps when he finally fights." } },
  ["Zevrim Thornhoof"] = { { "Sacrifice", "Heal the player stunned on the altar through the drain." } },
  ["Hydrospawn"] = { { "Riptide and knockback", "Tank against a wall so the knockback stays controlled." } },
  ["Lethtendris"] = { { "Shadow Bolt Volley", "Kill Pimgib first, then interrupt the volley." } },
  ["Alzzin the Wildshaper"] = { { "Form changes and adds", "Stay with Alzzin when he changes form and pick up the summoned adds." } },
  ["Isalien (summoned)"] = { { "Empyrean and spells", "Off-tank or control the hippogryph; interrupt Isalien's casts." } },

  -- Dire Maul: West
  ["Tendris Warpwood"] = { { "Roots and stuns", "Keep the healer in range and clear trees before pulling." } },
  ["Illyanna Ravenoak"] = { { "Volley and pet", "Spread and kill or control the bear first." } },
  ["Magister Kalendris"] = { { "Mind Blast and Shadow Word: Pain", "Interrupt Mind Blast and dispel the damage over time." } },
  ["Immol'thar"] = { { "Eyes and Trample", "Kill incoming eyes and keep ranged out of melee." } },
  ["Prince Tortheldrin"] = { { "Whirlwind and Arcane Blast", "Melee: step out during Whirlwind. He pulls far players back and knocks them away." } },
  ["Lord Hel'nurath (warlock ritual)"] = { { "Ritual", "Keep the ritual going for the warlock and hold the demon off the casters." } },
  ["Tsu'zee (rare, may be absent)"] = { { "Stealth and Gouge", "She hides in stealth near the courtyard; a gouge can drop threat, so the tank pulls her back fast." } },

  -- Dire Maul: North
  ["Guard Mol'dar"] = { { "Cleave", "On a normal kill, face him away from the group." } },
  ["Stomper Kreeg"] = { { "Whirlwind", "Melee step back during the spin if your group fights him." } },
  ["Guard Fengus"] = { { "Patrol", "On a normal kill, pull him into a cleared area." } },
  ["Guard Slip'kik"] = { { "Broken trap", "Use the repaired trap to get past him on a Tribute run." } },
  ["Captain Kromcrush"] = { { "Ogre guard reinforcements", "Save control or cooldowns for the two guards he calls." } },
  ["Cho'Rush the Observer"] = { { "Spellcasting", "Interrupt him but keep him alive; he crowns your group once the King falls." } },
  ["King Gordok"] = { { "Mortal Strike and War Stomp", "Tank in a steady position and use a defensive through reduced healing." } },

  -- Scholomance
  ["Kirtonos the Herald (summoned)"] = { { "Wing Flap and Dominate Mind", "Tank against a wall; dispel or control a charmed player." } },
  ["Jandice Barov"] = { { "Illusions", "Clear the images with area damage and find the real Jandice." } },
  ["Rattlegore"] = { { "Stun and Knock Away", "His stun drops the tank's threat: hold damage until the tank has a lead." } },
  ["Marduk Blackpool"] = { { "Shadow Shield and Cleave", "Melee watch your health while the shield is up and stand behind him." } },
  ["Vectus"] = { { "Flamestrike and Blast Wave", "Move out of the fire; the Viewing Room students come first." } },
  ["Ras Frostwhisper"] = { { "Freeze and Frostbolt Volley", "Tank him facing away and interrupt his casts." }, { "Fear", "Clear the room first so fear doesn't pull packs." } },
  ["Doctor Theolen Krastinov"] = { { "Enrage at half health", "Save damage and a tank defensive for the second half." } },
  ["Lorekeeper Polkelt"] = { { "Stacking disease", "Cleanse the tank before the stacks build." } },
  ["Lady Illucia Barov"] = { { "Fear and mind control", "Clear the room first and control anyone she takes over." } },
  ["Lord Alexei Barov"] = { { "Unholy Aura and bodyguards", "Control or kill his two guards; ranged stay at range from the aura." } },
  ["The Ravenian"] = { { "Knock Away and Trample", "Tank faces him away and taunts after each knockback." } },
  ["Instructor Malicia"] = { { "Heal and Renew", "Interrupt Heal, dispel Renew, and dispel her Corruption." } },
  ["Kormok (summoned)"] = { { "Bone minions and mages", "Kill the bone mages first; area damage on the minions." } },
  ["Darkmaster Gandling"] = { { "Shadow Portal", "A player sent to a side room kills its adds to get out." }, { "Arcane Missiles and curse", "Interrupt the missiles and decurse." } },

  -- Stratholme
  ["The Unforgiven"] = { { "Ghost adds", "Kill the non-elite ghosts first, then the boss." } },
  ["Ezra Grimm"] = { { "Tobacco box", "Clear the shop entrance before opening the box to call him." } },
  ["Timmy the Cruel"] = { { "Enrage", "Keep the tank topped up, most of all once he enrages." } },
  ["Hearthsinger Forresten (rare, may be absent)"] = { { "Enchanting Lullaby and Multi-Shot", "Spread out; a slept tank grabs threat back on waking." } },
  ["Skul (rare, may be absent)"] = { { "Frostbolt and Arcane Bolt", "A caster with little health: interrupt and burn him." } },
  ["Postmaster Malown"] = { { "Undead Postmen", "Shackle or turn the postmen; their hits stack Wailing Dead." }, { "Fear", "Dispel fear quickly." } },
  ["Malor the Zealous"] = { { "Holy Strike and heals", "Interrupt his heals and burn him before his Seal adds up." } },
  ["Crimson Hammersmith"] = { { "Floor pattern", "Clicking the pattern calls him: only between pulls." } },
  ["Stonespine (rare, may be absent)"] = { { "Vicious Rend", "The tank uses a defensive for the bleed." } },
  ["Cannon Master Willey"] = { { "Crimson Riflemen", "Control or burn the riflemen; the room's cannons hurt them." } },
  ["Archivist Galford"] = { { "Burning Winds", "It can hit anyone; spread heals and let the tank regain threat." } },
  ["Balnazzar"] = { { "Deep Sleep and Psychic Scream", "Dispel the sleep, outrange the scream, control any charmed player." } },
  ["Jarien and Sothos (summoned)"] = { { "Mortal Strike", "Tank both and heal the tank through reduced healing." } },
  ["Magistrate Barthilas"] = { { "Mighty Blow and Crowd Pummel", "Tank him facing a wall; melee watch the pummel." } },
  ["Baroness Anastari"] = { { "Possess", "Bring the possessed player to half health to break it." }, { "Banshee Curse and Silence", "Decurse; expect a short silence." } },
  ["Nerub'enkan"] = { { "Scarabs and poison", "Kill the summoned scarabs and cleanse poison." } },
  ["Maleki the Pallid"] = { { "Ice Tomb", "The tank is frozen: keep his new target alive." }, { "Frostbolt and Drain Life", "Interrupt both." } },
  ["Ramstein the Gorger"] = { { "Knockout", "He turns to the second on threat; keep a taunt ready." } },
  ["Black Guard Swordsmith"] = { { "Floor pattern", "Clicking the pattern calls him: only between pulls." } },
  ["Baron Rivendare"] = { { "Skeletons and Death Pact", "Kill the skeletons before he consumes them to heal." }, { "Mortal Strike and Unholy Aura", "Healers watch the tank; melee watch the aura." }, { "Gates", "The door closes when he pulls; it opens when he dies or resets." } },
}

-- Where each boss stands inside its dungeon, as a landmark or "after X". The game gives add-ons no
-- position inside an instance, so the step window says it in words (Where: ...). Our own wording;
-- left out where we are not sure. Checked against the 2026-12-05 Zygor comparison and the guides'
-- own sources (tools/audits/2026-12-05-dungeon-guides-vs-zygor.md).
local where = {
  -- Ragefire Chasm
  ["Oggleflint"] = "With the troggs in the first caves below the entrance.",
  ["Taragaman the Hungerer"] = "In the fiery middle of the chasm, past the troggs.",
  ["Jergosh the Invoker"] = "In the Searing Blade's chambers at the back of the chasm.",
  ["Bazzalan"] = "In the last room of the Searing Blade's chambers, past Jergosh.",

  -- Hall of Thanes
  ["Faldrim Anvilmar"] = "Circles the large tomb in Anvilmar's Rest, the first halls.",
  ["Magmatus"] = "With a Dark Iron Summoner where the Dark Iron breach opens into the caverns.",
  ["Plunder"] = "Patrols the hall after the Dark Iron pack, before the golem bridge.",
  ["Durgen Dirgehammer"] = "In the round chamber of the Reliquary of Kings, past the golem bridge.",

  -- Ruins of Lordaeron
  ["Witherfang"] = "Patrols the alleys east of the entrance, a little to the south.",
  ["The Baron"] = "At the end of the first streets, straight south of the entrance.",
  ["Viktor the Vile (optional event)"] = "Called from the fireplace of the burned house in the south-west.",
  ["The Abandoned (optional event)"] = "Called from the statue in the south-west courtyard, west of the Baron.",
  ["Bjork"] = "By the tower on the west side, toward the north.",
  ["Rath'mael"] = "In the graveyard on the west side, back toward the middle.",
  ["Lordaeron Captain (rare, may be absent)"] = "On the west side, when he is up.",

  -- The Deadmines
  ["Rhahk'Zor"] = "Behind the first wooden door, past the opening mine tunnels.",
  ["Miner Johnson (rare, may be absent)"] = "With the miners in the tunnels between Rhahk'Zor and the lumber mill.",
  ["Sneed's Shredder"] = "In the lumber mill, the big cavern full of saws past Rhahk'Zor's door.",
  ["Gilnid"] = "Up the ramps of the foundry cavern, after the lumber mill.",
  ["Mr. Smite"] = "At the foot of the ship's ramp, in the cove past the cannon door.",
  ["Captain Greenskin"] = "On the ship's main deck.",
  ["Edwin VanCleef"] = "On the top deck at the back of the ship.",
  ["Cookie"] = "Below the ship, on a small ledge in the water.",

  -- Wailing Caverns
  ["Kresh"] = "Swims the river in the first big cavern.",
  ["Mutanus the Devourer"] = "Comes at the end of the Disciple's escort, back near the entrance.",

  -- Shadowfang Keep
  ["Rethilgore"] = "In the cells just inside the keep, left of the entrance courtyard.",
  ["Razorclaw the Butcher"] = "In the kitchen, through the door after the courtyard.",
  ["Baron Silverlaine"] = "In the dining hall upstairs from the kitchen.",
  ["Commander Springvale"] = "Past Silverlaine's dining hall, with his guards.",
  ["Odo the Blindwatcher"] = "At the top of the ramp beyond Springvale, under the roof.",
  ["Deathsworn Captain (rare, may be absent)"] = "On the courtyard path before Fenrus, when he is up.",
  ["Fenrus the Devourer"] = "In the room past the outer courtyard.",
  ["Wolf Master Nandos"] = "In the hall below Arugal's tower, with his worgs.",
  ["Archmage Arugal"] = "At the top of the tower, the last room past Nandos.",

  -- The Stockade
  ["Targorr the Dread"] = "In a cell off the entry hall.",
  ["Kam Deepfury"] = "In the cells of the east wing.",
  ["Hamhock"] = "Farther down the east wing.",
  ["Bazil Thredd"] = "At the end of the east wing.",
  ["Bruegal Ironknuckle"] = "In the west wing, when he is up.",
  ["Dextren Ward"] = "At the end of the west wing.",

  -- Blackfathom Deeps
  ["Ghamoo-ra"] = "In the water of the first big cave; swim down after the entrance ramps.",
  ["Lady Sarevess"] = "In the naga hall past Ghamoo-ra's pool.",
  ["Gelihast"] = "In the murloc cave reached through the side tunnel by Sarevess.",
  ["Lorgus Jett"] = "In the moonshrine ruins, by the water, with his cultists.",
  ["Baron Aquanis (Horde quest)"] = "Summoned at the Fathom Stone, in the water.",
  ["Twilight Lord Kelris"] = "In the moonshrine room with the four braziers.",
  ["Old Serra'kis"] = "Underwater in the flooded room between Kelris and Aku'mai.",
  ["Aku'mai"] = "In the cave behind Kelris's room, after the brazier waves.",

  -- Gnomeregan
  ["Grubbis"] = "Comes with Emi Shortfuse's trogg waves, early in the dungeon.",
  ["Viscous Fallout"] = "In the slime-filled tunnel off the Hall of Gears.",
  ["Electrocutioner 6000"] = "In the Engineering Labs, below the Hall of Gears.",
  ["Crowd Pummeler 9-60"] = "In the Launch Bay.",
  ["Mekgineer Thermaplugg"] = "In the Tinkers' Court at the very bottom; the Workshop Key opens the back way.",

  -- Razorfen Kraul
  ["Roogug"] = "Near the first quilboar camps inside the thorns.",
  ["Aggem Thorncurse"] = "In the thorny pen beyond Roogug.",
  ["Death Speaker Jargba"] = "On the path after Aggem, with geomancers and adds.",
  ["Overlord Ramtusk"] = "In the middle of the thorn maze, guarded by spearhides.",
  ["Agathelos the Raging"] = "In the boar pit beyond Ramtusk.",
  ["Blind Hunter (rare, may be absent)"] = "In the bat cave off the side paths, when he is up.",
  ["Earthcaller Halmgar (rare, may be absent)"] = "In the side paths near the middle, when he is up.",
  ["Charlga Razorflank"] = "In her hut at the far end of the Kraul, above the last pens.",

  -- Excavation Site
  ["Saltspine"] = "By the lake just inside the entrance.",
  ["Shadetooth"] = "In the thicket beyond the lake, in the tall grass.",
  ["Highland Horror (optional)"] = "By the camp shelter and Dragonmaw dig past Shadetooth.",
  ["Highland Horror (optional, Alliance quest)"] = "By the camp shelter and Dragonmaw dig past Shadetooth.",
  ["Relic Guardian"] = "At the lost dig at the end; the Archival Panel to its right wakes it.",

  -- City of Dalaran
  ["Atrexis the Grave Knight"] = "In the Circle of Wills, down in the Underbelly near the entrance.",
  ["Lyn the Ignored (optional, needs the Tome of Dalaran)"] = "Summoned at the circle near the sewer exit.",
  ["Arcane Anomaly"] = "In the graveyard past the sewers, before the way up into the city.",
  ["Arcanic Enigma"] = "On the city route after the graveyard, with its Mana Phantoms.",
  ["Unstable Sentinel"] = "Along the city streets, among the library's angry tomes.",
  ["Fel Ancient"] = "In the square behind the barrier; the mage there opens it.",
  ["Mana Devourer"] = "In the Violet Hold room.",
  ["Shade of the Archmage"] = "On top of the Violet Citadel; Archmage Modera on its steps sends you up.",

  -- Scarlet Monastery
  ["Interrogator Vishas"] = "In the torture room at the end of the first Graveyard halls.",
  ["Ironspine (rare, may be absent)"] = "In the Graveyard's crypt halls, when he is up.",
  ["Fallen Champion (rare, may be absent)"] = "In the Graveyard's crypt halls, when he is up.",
  ["Azshir the Sleepless (rare, may be absent)"] = "In the Graveyard's crypt halls, when he is up.",
  ["Bloodmage Thalnos"] = "In the crypt at the end of the Graveyard.",
  ["Houndmaster Loksey"] = "At the start of the Library halls, with his hounds.",
  ["Arcanist Doan"] = "At the top of the Library, past the last bookshelf hall.",
  ["Herod"] = "In the hall of arms at the end of the Armory, past the training yard.",
  ["High Inquisitor Fairbanks"] = "Behind the side door in the Cathedral courtyard.",
  ["Mograine and Whitemane"] = "At the altar at the far end of the Cathedral.",

  -- Razorfen Downs
  ["Tuten'kash"] = "Comes down the spider tunnel when you ring the gong near the start.",
  ["Plaguemaw the Rotting"] = "On the winding path up the mound, past the first boneyard.",
  ["Mordresh Fire Eye"] = "On the spiral ramp in the middle of the Downs.",
  ["Glutton"] = "On the bridge path past Mordresh.",
  ["Ragglesnout (rare, may be absent)"] = "On the last climb toward Amnennar, when he is up.",
  ["Amnennar the Coldbringer"] = "At the top of the Downs, the last platform.",

  -- The Drowned City
  ["Zul'Alai"] = "On the hill after the entrance cave.",
  ["Var'Taka"] = "Up the stairs from the central pool.",
  ["Captain Dreadrise"] = "By the wreck in the Saltseer pirate area.",
  ["\"Pyromancer\" Braxton"] = "Among the Saltseer pirates, when he is up.",
  ["Gill"] = "On the right of the approach to the Deep Archives, when he is up.",
  ["Umbra"] = "In the Deep Archives, when it is up.",
  ["Primeval Elemental (optional)"] = "In the flooded tunnels of the Deep Archives.",
  ["Deathless Marrow"] = "Behind the west barrier; the pearls behind Var'Taka and Dreadrise open it.",
  ["Min'loth the Serpent"] = "In the last chamber, by a wreck.",

  -- Uldaman
  ["Revelosh"] = "In the trogg caves near the front entrance.",
  ["The Lost Dwarves (Baelog, Eric and Olaf)"] = "In the room with the dwarf crates before the Hall of the Keepers.",
  ["Ironaya"] = "Behind the sealed door in the Hall of the Keepers; the Staff of Prehistoria opens it.",
  ["Obsidian Sentinel"] = "In the room after Ironaya.",
  ["Ancient Stone Keeper"] = "In the big room after the Obsidian Sentinel.",
  ["Galgann Firehammer"] = "With the Dark Iron dwarves past the Stone Keeper.",
  ["Grimlok"] = "On the trogg side path before Archaedas.",
  ["Archaedas"] = "In the Chamber of Khaz'mul at the end; wake him at the altar.",

  -- Zul'Farrak
  ["Antu'sul"] = "In the basilisk pit.",
  ["Theka the Martyr"] = "In his hut near the pyramid.",
  ["Witch Doctor Zum'rah"] = "In the graveyard at the north-west.",
  ["Shadowpriest Sezz'ziz"] = "Atop the pyramid; he comes down with the last wave of the stairs event.",
  ["Nekrum Gutchewer"] = "Comes with Sezz'ziz in the final wave of the stairs event.",
  ["Hydromancer Velratha"] = "In the pool area west of the pyramid.",
  ["Gahz'rilla (summoned)"] = "In the pool behind Velratha; ring its gong.",
  ["Chief Ukorz Sandscalp and Ruuzlu"] = "At the top of the steps past the pyramid, the far end.",

  -- Maraudon
  ["Noxxion"] = "At the end of the orange path, Foulspore Cavern.",
  ["Razorlash"] = "Patrols the orange path before Noxxion.",
  ["Lord Vyletongue"] = "At the end of the purple path, the Wicked Grotto.",
  ["Celebras the Cursed"] = "In the grove of Poison Falls, the first area through the inner portal.",
  ["Landslide"] = "In inner Maraudon, between Celebras and Earth Song Falls.",
  ["Rotgrip"] = "In the water below the inner falls.",
  ["Princess Theradras"] = "In the Earth Song Falls cavern at the very end.",

  -- Sunken Temple
  ["Atal'alarion (statue event)"] = "In the lower ring of the temple, at the six statues.",
  ["Troll minibosses (six balconies)"] = "On the six balconies around the upper ring.",
  ["Jammal'an the Prophet and Ogom the Wretched"] = "In the middle of the upper ring once the six balconies fall.",
  ["Dreamscythe"] = "On the dragon level, the first pair.",
  ["Weaver"] = "With Dreamscythe, the first dragon pair.",
  ["Morphaz"] = "On the dragon level, the second pair.",
  ["Hazzas"] = "With Morphaz, the second dragon pair.",
  ["Avatar of Hakkar (optional, needs Hakkari Blood)"] = "Summoned in the Sanctum below the dragon level.",
  ["Shade of Eranikus"] = "In the dragon chamber at the very bottom.",

  -- Krol'dok Stronghold
  ["Slavecrusher Grox"] = "Near the slave pens, past the first ogre packs.",
  ["Twilight Commander Zarmok"] = "In the room before the big gate; his death opens it.",
  ["War Handler Ashka"] = "With her two wolves past the big gate, sometimes off the main road.",
  ["Nar'gurk"] = "With the gnolls and Twilight cultists further up; Zalfan Moonshadow patrols near.",
  ["Bossman Toof"] = "At the end of the bridge, behind waves of brutes.",
  ["Kroog"] = "On the way to Mugg, when he is up.",
  ["Overlord Mugg"] = "At the top of the hill, the last boss.",

  -- Blackrock Depths
  ["High Interrogator Gerstahn"] = "In the Detention Block, left of the first hall.",
  ["Lord Roccor"] = "On the path from the entrance down to the Ring of Law.",
  ["Houndmaster Grebmar"] = "Down the hall at the low point by the Detention Block, between two dog packs.",
  ["Ring of Law"] = "In the arena in the middle of the city.",
  ["Pyromancer Loregrain"] = "In the Shrine of Thaurissan, the hall past the arena.",
  ["Warder Stilgiss"] = "In the Black Vault off the Hall of Crafting, with Verek.",
  ["The Vault (Watchman Doomgrip)"] = "In the Black Vault, once all twelve Relic Coffers are open.",
  ["Princess Moira Bronzebeard (optional)"] = "Beside the Emperor in the Imperial Seat.",
  ["Lord Incendius"] = "At the Black Anvil, deep in the city.",
  ["Fineous Darkvire"] = "In the Hall of Crafting near the Black Anvil.",
  ["Bael'Gar"] = "On a ledge over the lava near the Black Forge.",
  ["Golem Lord Argelmach"] = "In the Manufactory, up from the Field of Giants.",
  ["Hurley Blackbreath"] = "In the Grim Guzzler, once the ale kegs are broken.",
  ["Phalanx"] = "Guards the Grim Guzzler's back door; wakes if the bar turns hostile.",
  ["Ribbly Screwspigot"] = "In the Grim Guzzler, with his bodyguards.",
  ["Plugger Spazzring"] = "Behind the Grim Guzzler's bar.",
  ["Ambassador Flamelash"] = "In the Chamber of Enchantment, past the Grim Guzzler's back door.",
  ["The Seven"] = "In the Summoners' Tomb past Flamelash; talk to Doom'rel.",
  ["Magmus"] = "At the doors of the Imperial Seat, among the fire jets.",
  ["Emperor Dagran Thaurissan"] = "On the throne in the Imperial Seat, the last room.",

  -- Lower Blackrock Spire
  ["Highlord Omokk"] = "In Hordemar City, the ogres' halls near the start.",
  ["Shadow Hunter Vosh'gajin"] = "In Tazz'Alaor, the troll hold.",
  ["War Master Voone"] = "In Tazz'Alaor, up the ramps past Vosh'gajin.",
  ["Mother Smolderweb"] = "In the spider tunnels off the middle of the Spire.",
  ["Urok Doomhowl (event)"] = "Summoned at his pike, at the end of a side path.",
  ["Quartermaster Zigris"] = "In the Hordemar storehouse off the middle hall.",
  ["Halycon"] = "In the worg den near the end of Lower Spire.",
  ["Gizrul the Slavener"] = "Runs into the worg den after Halycon dies.",
  ["Mor Grayhoof (summoned)"] = "Summoned in War Master Voone's room.",
  ["Overlord Wyrmthalak"] = "In the Spire Throne at the end of Lower Spire.",

  -- Upper Blackrock Spire
  ["Pyroguard Emberseer"] = "In the Hall of Binding at the top of the first climb.",
  ["Solakar Flamewreath"] = "In the rookery past Emberseer, at the egg room.",
  ["Goraluk Anvilcrack"] = "In a side room after the rookery.",
  ["Jed Runewatcher (rare, may be absent)"] = "Patrols Goraluk's room, when he is up.",
  ["Lord Valthalak (summoned)"] = "Summoned in The Beast's room.",
  ["Warchief Rend Blackhand and Gyth"] = "In the Stadium; the event starts at the balcony.",
  ["The Beast"] = "In the hall past the Stadium.",
  ["General Drakkisath"] = "In the last hall past The Beast.",

  -- Dire Maul
  ["Pusillin"] = "Near the east wing's entrance; he runs off through the halls.",
  ["Zevrim Thornhoof"] = "In the pit at the bottom of the east wing ramps.",
  ["Hydrospawn"] = "In the pool room on the east wing's upper level.",
  ["Alzzin the Wildshaper"] = "Behind the door Ironbark opens, at the end of the east wing.",
  ["Isalien (summoned)"] = "Summoned in Alzzin's hall.",
  ["Tendris Warpwood"] = "In the west wing courtyard.",
  ["Illyanna Ravenoak"] = "On the west wing's first level, past Tendris.",
  ["Magister Kalendris"] = "In the west wing halls near the pylons.",
  ["Immol'thar"] = "In the prison in the middle of the west wing; the five pylons hold him.",
  ["Prince Tortheldrin"] = "In the Athenaeum at the end of the west wing.",
  ["Tsu'zee (rare, may be absent)"] = "In the west wing halls, stealthed, when she is up.",
  ["Guard Mol'dar"] = "At the north wing's first gate.",
  ["Stomper Kreeg"] = "In the courtyard past Mol'dar.",
  ["Guard Fengus"] = "In the courtyard's middle.",
  ["Guard Slip'kik"] = "Before the Gordok throne room hall.",
  ["Captain Kromcrush"] = "In the hall before the throne room.",
  ["Cho'Rush the Observer"] = "Beside King Gordok in the throne room.",
  ["King Gordok"] = "In the throne room at the end of the north wing.",

  -- Scholomance
  ["Kirtonos the Herald (summoned)"] = "On the porch past the entrance, at the brazier.",
  ["Jandice Barov"] = "In the Reliquary, down from the entrance halls.",
  ["Rattlegore"] = "In the Great Ossuary, the bone pit down from Jandice's room.",
  ["Marduk Blackpool"] = "On the balcony above the Viewing Room.",
  ["Vectus"] = "On the balcony above the Viewing Room, with Marduk.",
  ["Ras Frostwhisper"] = "In the lower halls past the Great Ossuary.",
  ["Kormok (summoned)"] = "Summoned in Ras Frostwhisper's room.",
  ["Doctor Theolen Krastinov"] = "One of the six side rooms around the Headmaster's study.",
  ["Lorekeeper Polkelt"] = "One of the six side rooms.",
  ["Lady Illucia Barov"] = "One of the six side rooms.",
  ["Lord Alexei Barov"] = "One of the six side rooms.",
  ["The Ravenian"] = "One of the six side rooms.",
  ["Instructor Malicia"] = "One of the six side rooms.",
  ["Darkmaster Gandling"] = "In the Headmaster's study, in the middle of the six rooms.",

  -- Stratholme
  ["The Unforgiven"] = "On the living side, where the ghosts gather.",
  ["Ezra Grimm"] = "In the smoke shop on Market Row.",
  ["Timmy the Cruel"] = "In King's Square near the start of the living side.",
  ["Cannon Master Willey"] = "In Crusaders' Square, before the Scarlet Bastion.",
  ["Archivist Galford"] = "In the Scarlet Bastion's archive.",
  ["Crimson Hammersmith"] = "In the Scarlet Bastion.",
  ["Black Guard Swordsmith"] = "On the dead side.",
  ["Balnazzar"] = "In the throne room at the end of the Scarlet Bastion.",
  ["Jarien and Sothos (summoned)"] = "Summoned in Balnazzar's throne room.",
  ["Malor the Zealous"] = "In the Scarlet Bastion halls before the archive.",
  ["Hearthsinger Forresten (rare, may be absent)"] = "On the living side's streets, when he is up.",
  ["Skul (rare, may be absent)"] = "On the living side's streets, when he is up.",
  ["Postmaster Malown"] = "Comes after you open the three postboxes with the postbox key.",
  ["Magistrate Barthilas"] = "At the gate into the dead side.",
  ["Stonespine (rare, may be absent)"] = "On the dead side's streets, when he is up.",
  ["Baroness Anastari"] = "In the first ziggurat on the dead side.",
  ["Nerub'enkan"] = "In the second ziggurat.",
  ["Maleki the Pallid"] = "In the third ziggurat.",
  ["Ramstein the Gorger"] = "In the slaughterhouse yard once the ziggurats fall.",
  ["Baron Rivendare"] = "In the slaughterhouse at the end.",

  -- Alcaz Prison
  ["Tidemistress Ca'zass"] = "In the flooded entrance area with her enchantresses.",
  ["Overseer Wrex"] = "Patrols the central prison area and its three side rooms.",
  ["Katerina the Cleaner"] = "Past Wrex, with two Alcaz Chaplains.",
  ["Blazeroar"] = "Zarla Ober in the last rooms; she turns into Blazeroar at 30%.",
  ["The Questioner"] = "In a side room; leave him for last, after Mason's quest.",

  -- The Shaper's Terrace
  ["Venomridge"] = "By the yellow crystals and tar pools.",
  ["Direhorn Matriarch"] = "Near the eastern edge of the terrace.",
  ["Cinder"] = "At the red panel along the south wall.",
  ["Snowtalon"] = "At the blue panel behind the left waterfall.",
  ["Nanaya"] = "At the Pillar of Assimilation once the four panel bosses fall.",

  -- Blackmaw Hold
  ["Impaan the Imprisoner"] = "Outside, near the entrance packs.",
  ["Bonesnout the Unbroken"] = "In Bonesnout's Thicket, ringed by four Legashi Ritualists.",
  ["Moontouched Wanderer"] = "In the south-east of Bonesnout's Thicket, when it is up.",
  ["Withermaw"] = "In the Festering Grotto.",
  ["Elder Shaman Bloodmane"] = "In his own room, opposite the Totem of Ursol.",
  ["Blackmaw Behemoth"] = "In the room past the Totem of Ursoc.",
  ["Unbound Spirit"] = "Elder Bramblesnap starts it.",
}

local skip = {
  ["Viktor the Vile (optional event)"] = "Optional event. Skip boss if your group is passing the fireplace waves.",
  ["The Abandoned (optional event)"] = "Optional event. Skip boss if your group is passing the courtyard statue.",
  ["Baron Aquanis (Horde quest)"] = "Skip boss if nobody needs the quest or can summon him at the Fathom Stone.",
  ["Highland Horror (optional)"] = "Horde has no quest for this detour. Skip boss unless the group wants the fight.",
  ["Highland Horror (optional, Alliance quest)"] = "Skip boss if your group does not need Horrors in the Highland.",
  ["Lyn the Ignored (optional, needs the Tome of Dalaran)"] = "Skip boss if nobody has the Tome of Dalaran to summon her.",
  ["High Inquisitor Fairbanks"] = "Optional hidden-room fight. Skip boss if the group is going straight to the altar.",
  ["Primeval Elemental (optional)"] = "Optional underwater detour. Skip boss if your group is staying on the main route.",
  ["Bossman Toof"] = "Skip boss if your group passes the bridge encounter. Mark defeated after the fight.",
  ["Gahz'rilla (summoned)"] = "Skip boss if nobody is ringing the gong with the Mallet of Zul'Farrak.",
  ["Atal'alarion (statue event)"] = "Skip boss if your group is passing the statue event.",
  ["Avatar of Hakkar (optional, needs Hakkari Blood)"] = "Skip boss if nobody is starting the Hakkar event.",
  ["Urok Doomhowl (event)"] = "Skip boss if your group is passing Warosh's challenge or lacks the items to start it.",
  ["Solakar Flamewreath"] = "Skip boss if the group is passing the egg event.",
  ["Goraluk Anvilcrack"] = "Skip boss if the group is passing this side pull.",
  ["Guard Mol'dar"] = "Tribute run: leave Mol'dar alive and choose Skip boss.",
  ["Stomper Kreeg"] = "Tribute run: pass Kreeg and choose Skip boss.",
  ["Guard Fengus"] = "Tribute run: move past Fengus without fighting and choose Skip boss.",
  ["Guard Slip'kik"] = "Tribute run: trap or bypass Slip'kik and choose Skip boss.",
  ["Captain Kromcrush"] = "Tribute run: use the Gordok Ogre Suit to send him away and choose Skip boss.",
  ["Cho'Rush the Observer"] = "Tribute run: leave Cho'Rush alive, choose Skip boss, then focus King Gordok.",
  ["Kirtonos the Herald (summoned)"] = "Skip boss if nobody is using Blood of Innocents to summon him.",
  ["Ezra Grimm"] = "Skip boss if your group is passing the tobacco shop.",
  ["Hurley Blackbreath"] = "Skip boss if your group is passing the keg event.",
  ["Ribbly Screwspigot"] = "Skip boss if your group is leaving Ribbly and his bodyguards alone.",
  ["Warder Stilgiss"] = "Skip boss if your group isn't going into the Black Vault.",
  ["The Vault (Watchman Doomgrip)"] = "Skip boss unless your group has all twelve Relic Coffer Keys.",
  ["Princess Moira Bronzebeard (optional)"] = "Skip boss: Alliance leave her alive; Horde may kill her for her loot.",
  ["Mor Grayhoof (summoned)"] = "Skip boss unless someone has the Brazier of Beckoning and his Dungeon Set 2 quest.",
  ["Lord Valthalak (summoned)"] = "Skip boss unless someone has the Brazier of Beckoning and his Dungeon Set 2 quest.",
  ["Isalien (summoned)"] = "Skip boss unless someone has the Brazier of Beckoning and her Dungeon Set 2 quest.",
  ["Kormok (summoned)"] = "Skip boss unless someone has the Brazier of Beckoning and his Dungeon Set 2 quest.",
  ["Jarien and Sothos (summoned)"] = "Skip boss unless someone has the Brazier of Beckoning and their Dungeon Set 2 quest.",
  ["Lord Hel'nurath (warlock ritual)"] = "Skip boss unless a warlock is doing the Dreadsteed ritual.",
  ["Plugger Spazzring"] = "Skip boss if your group is leaving the Grim Guzzler friendly.",
  ["Phalanx"] = "Skip boss if your group is leaving the Grim Guzzler friendly.",
  ["Postmaster Malown"] = "Skip boss if nobody is opening the postboxes with the Key to the City.",
  ["Crimson Hammersmith"] = "Skip boss unless a blacksmith in the group needs him.",
  ["Black Guard Swordsmith"] = "Skip boss unless a blacksmith in the group needs him.",
}

for _, faction in ipairs({ "ALLIANCE", "HORDE" }) do
  for _, section in ipairs(LevelingCodexQuests[faction].sections) do
    for _, boss in ipairs(section.bosses or {}) do
      local name = boss.name
      if name == "Highland Horror (optional, Alliance quest)" then
        boss.abilities = mechanics["Highland Horror (optional)"]
      else
        boss.abilities = boss.abilities or mechanics[name]
      end
      boss.where = boss.where or where[name]
      if skip[name] then
        boss.optional, boss.skip = "optional", skip[name]
      elseif name:match(" %(rare[,)]") then
        boss.optional = "rare"
      end
    end
  end
end
