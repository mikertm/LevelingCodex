-- Role plans for every dungeon boss, shared by the Alliance and Horde routes (by exact boss name).
-- Each entry is { tank, healer, damage }: one or two short sentences, ASCII, our own wording.
-- Class tips name the class ("Mage: decurse"). Sources: the audited boss tips and mechanics in
-- DungeonEncounters.lua, tools/audits/2026-12-07-endgame-dungeons.md and its Forever pages.
-- Shown as YOUR JOB / BY ROLE on boss steps (Q.detailBlocks) and in Post tactics.
local roles = {
  -- Ragefire Chasm
  ["Oggleflint"] = {
    "Face him away from the group; his cleave hits everyone in front.",
    "A light fight. Keep the tank topped up and watch anyone who drifts in front.",
    "Melee stay behind him. Finish him before the next trogg pack wanders in.",
  },
  ["Taragaman the Hungerer"] = {
    "Hold him in the middle of the platform so Uppercut can't throw you into the lava.",
    "Stay outside Fire Nova range and top up melee after each blast.",
    "Ranged stay back. Melee step out when low as Fire Nova comes round.",
  },
  ["Jergosh the Invoker"] = {
    "Curse of Weakness lowers your damage and threat: ask for a decurse and keep him in reach of casters.",
    "Priest or paladin: dispel Immolate. Mage or druid: remove the curse from the tank.",
    "Interrupt his casts. Give the tank a few seconds of threat before you open.",
  },
  ["Bazzalan"] = {
    "He hits fast with poison; stand him with his back to the wall.",
    "Cleanse poison from the tank (druid, paladin, shaman totem). Otherwise easy.",
    "He has little health: focus him and stay behind him.",
  },

  -- Wailing Caverns
  ["Kresh"] = {
    "Pick him up as he swims past and pull him onto the shore.",
    "He hits softly. Use the fight to drink if you need to.",
    "His armour is thick: casters lead. Warriors: Sunder Armor helps.",
  },
  ["Lady Anacondra"] = {
    "Pull her guards off first; she likes to stand back and cast.",
    "She sleeps whoever she can reach. Stay at range and get Sleep dispelled.",
    "Assign interrupts: Sleep first, then Healing Touch. Melee watch Thorns damage.",
  },
  ["Lord Cobrahn"] = {
    "Hold him steady; at low health he becomes a serpent and his poison bites harder.",
    "Dispel Druid's Slumber on others and cleanse poison once he turns into a snake.",
    "Save interrupts for Slumber and Healing Touch. Burn him fast after the change.",
  },
  ["Deviate Faerie Dragon (rare, may be absent)"] = {
    "Grab the Druids of the Fang first, then the dragon.",
    "Its Sleep hits an area: dispel the sleepers, starting with the tank.",
    "Kill the druids first, then the dragon. Its Arcane Explosion hits everyone close.",
  },
  ["Lord Pythas"] = {
    "Pull him away from the bridge packs before you fight.",
    "Stay out of Thunderclap range and dispel Sleep quickly.",
    "Ranged stay back from the clap. Interrupt Sleep and Healing Touch.",
  },
  ["Skum"] = {
    "Pull him out of the water onto the ledge.",
    "Chain lightning jumps between players: spread and heal the group after.",
    "Spread out and burn him while the tank holds him on dry ground.",
  },
  ["Lord Serpentis"] = {
    "Clear his guards first and pull him off the ledge.",
    "Keep line of sight on the tank and dispel Sleep quickly.",
    "Interrupt Sleep and Healing Touch; he goes down quickly without heals.",
  },
  ["Verdan the Everliving"] = {
    "Hold him on firm ground; his vines root you and his hits are heavy.",
    "Stand close enough that you can still reach the tank when Grasping Vines roots you.",
    "Burn him before the vines come round again. Ranged stay a little back.",
  },
  ["Mutanus the Devourer"] = {
    "Pick up every wave of the escort event so none reach the Disciple, then hold Mutanus.",
    "Keep the Disciple alive during the waves. Mutanus fears, sleeps and stuns: stay at range.",
    "Kill the waves fast with area damage. Ranged stay away from his Terrify.",
  },

  -- The Deadmines
  ["Rhahk'Zor"] = {
    "Pull him into the open room so the group has space. Slam stuns you for a moment: taunt or hit hard once it ends.",
    "He hits harder than the trash before him. Heal the tank through each Slam stun.",
    "Wait a few seconds for threat, then burn from behind. Ranged can open early once the tank has him.",
  },
  ["Miner Johnson (rare, may be absent)"] = {
    "His blows strip your armour more and more; use a defensive late.",
    "Tank damage rises as the fight goes on: heal harder near the end.",
    "Burn him quickly before the armour stacks build.",
  },
  ["Sneed's Shredder"] = {
    "Clear the lumber mill first. When the Shredder breaks, taunt Sneed: he disarms you.",
    "Feared players can run into packs. Keep the mill clear and heal them back.",
    "Kill the Shredder, then Sneed. Wait a moment on Sneed until the tank has him.",
  },
  ["Gilnid"] = {
    "Clear the goblin smelters first and pull him alone.",
    "Molten Metal slows. Paladin: Blessing of Freedom on whoever has it.",
    "Kill the goblins near him first, then focus Gilnid.",
  },
  ["Mr. Smite"] = {
    "Hold both Blackguards and Smite. At two thirds and one third he stomps and swaps weapons.",
    "Expect War Stomp at each swap: top everyone up before it.",
    "Kill the Blackguards first. Stay behind Smite: he hits harder after each swap.",
  },
  ["Captain Greenskin"] = {
    "Face him away; he cleaves. Pick up his pirates.",
    "Watch melee in case someone drifts in front of him.",
    "Stay behind him. Kill his pirates if they come along.",
  },
  ["Edwin VanCleef"] = {
    "Pick him up on the deck. At low health he calls Blackguards: grab them at once.",
    "Save mana for the end, when his Blackguards join.",
    "Burn him. Switch to the Blackguards unless VanCleef is nearly dead.",
  },
  ["Cookie"] = {
    "Pull him away from the galley's pirates so you face only him. He hits softly.",
    "A light fight: keep the tank up and drink if needed before VanCleef's deck.",
    "Focus him hard: he eats to heal himself, so a slow kill drags on. Stun or kick his eating if you can.",
  },

  -- Shadowfang Keep
  ["Rethilgore"] = {
    "Pick him up as soon as the cell doors open. Soul Drain stuns its target: if it's you, others hold him briefly.",
    "Heal whoever Soul Drain stuns until it ends; it's his only real threat.",
    "Burn him fast. If he turns to you during a drain, step back toward the tank.",
  },
  ["Razorclaw the Butcher"] = {
    "Pull him away from the doors and courtyard so no worgen packs join.",
    "Butcher Drain saps a player's health: heal its target until it ends.",
    "Burn him down. Nothing to dodge; just avoid pulling the courtyard.",
  },
  ["Baron Silverlaine"] = {
    "Use a defensive while Veil of Shadow cuts healing on you. Turn him so melee hit his back.",
    "Mage or druid: remove Veil of Shadow (a curse) from the tank, or heal harder until it ends.",
    "Burn him; ranged stay back from melee. Mages: decurse the tank between casts.",
  },
  ["Commander Springvale"] = {
    "Pull him with his guards and hold all of them.",
    "His Hammer of Justice stuns the tank: heal through it.",
    "Interrupt Holy Light. Wait out Divine Shield, then attack again.",
  },
  ["Odo the Blindwatcher"] = {
    "He hits harder at 75, 45 and 25 percent health. Save your defensive for the last stretch.",
    "Healing need climbs late: spend little early and save mana for under 25 percent.",
    "Use damage cooldowns from 45 percent so his strongest stretch is short.",
  },
  ["Deathsworn Captain (rare, may be absent)"] = {
    "Face him away from the group; he cleaves. Pull him from his patrol to cleared ground.",
    "His cleave and heavy swings make steady tank healing important.",
    "Stay behind him and burn. A rare: worth the kill for its loot.",
  },
  ["Fenrus the Devourer"] = {
    "He only spawns once the room's wolves die. Hold him in the middle of the room.",
    "Cleanse Toxic Saliva from the tank (druid, paladin, shaman totem); it slows and hurts.",
    "Burn him; nothing to dodge. Stay out of the doorway so no wolves join.",
  },
  ["Wolf Master Nandos"] = {
    "Pick up each worg as it appears; a loose worg goes straight for the healer.",
    "Call out any worg that reaches you and step toward the tank.",
    "Kill the worgs as they come, then Nandos. Hunters and warlocks: help peel loose worgs.",
  },
  ["Archmage Arugal"] = {
    "Follow him when he teleports to the ledges and pick him up again.",
    "Void Bolt hits the tank hard. Stand where a pillar can block his line of sight to you.",
    "Use the pillars against Void Bolt, follow him across the room and control a charmed player.",
  },

  -- The Stockade
  ["Targorr the Dread"] = {
    "Save a stun or defensive for his enrage at low health. Pull him from his cell alone.",
    "Thrash gives him sudden extra swings: keep the tank above half at all times.",
    "Burn him; stun him once he enrages at low health.",
  },
  ["Kam Deepfury"] = {
    "Shield Slam stuns you; stay high on health.",
    "Top up the tank before each Shield Slam.",
    "Melee attack from behind while his block chance is up; spells can't be blocked.",
  },
  ["Hamhock"] = {
    "Hold him still in the hall. His Bloodlust speeds his swings: a defensive helps while it lasts.",
    "Spread out: his Chain Lightning jumps between players. Heal the tank harder during Bloodlust.",
    "Interrupt Chain Lightning and spread. Shaman: Purge his Bloodlust; priest: Dispel Magic on him.",
  },
  ["Bazil Thredd"] = {
    "Smoke Bomb stuns you; get him back as soon as it ends.",
    "Stay outside the smoke so you can keep healing.",
    "Ranged stay outside the bomb and defend yourself if he turns on you.",
  },
  ["Bruegal Ironknuckle"] = {
    "A rare that may be in the last cell. Clear the prisoners around him, then hold him.",
    "He hits hard for his level: steady tank healing.",
    "Burn him; the rest of the cells should be clear first.",
  },
  ["Dextren Ward"] = {
    "Clear the nearby cells first; his shout fears everyone near.",
    "Shaman: Tremor Totem. Priest: Fear Ward on the tank.",
    "Kill him fast; feared players run into the cells.",
  },

  -- Blackfathom Deeps
  ["Ghamoo-ra"] = {
    "Pull him to the shore by the entrance; Trample hits anyone around him.",
    "Stay out of trample range and heal the tank steadily; he hits slowly but hard.",
    "His armour is thick: casters lead. Warriors: stack Sunder Armor. Melee step out when low.",
  },
  ["Lady Sarevess"] = {
    "Face her away: Forked Lightning hits a cone.",
    "Frost Nova roots: heal rooted players in her reach.",
    "Stay behind her and kill her guards first.",
  },
  ["Gelihast"] = {
    "Pull him onto cleared ground; his Net roots anyone near him in place.",
    "Heal netted players who can't move away from him.",
    "Burn him; netted melee just keep hitting.",
  },
  ["Lorgus Jett"] = {
    "Clear the cultists around him first, then hold him on the shore.",
    "His Lightning Bolts land on the tank: steady heals.",
    "Interrupt his Lightning Bolt and kill his totems.",
  },
  ["Twilight Lord Kelris"] = {
    "Pull him off the platform; Mind Blast hits you hard.",
    "He sleeps the healer: ask a priest or paladin to dispel you.",
    "Interrupt Mind Blast. Dispel Sleep on the healer at once.",
  },
  ["Old Serra'kis"] = {
    "An underwater fight: hold him close to the surface. Water breathing helps.",
    "Watch your breath bar; heal through his bites.",
    "Burn him fast before breath runs out. Warlock: Unending Breath for the group.",
  },
  ["Aku'mai"] = {
    "Move him out of the poison clouds. Save a defensive for his frenzy late in the fight.",
    "Heal harder during the frenzy and step out of the poison clouds.",
    "Move out of the clouds. Hunter: Tranquilizing Shot removes the frenzy.",
  },
  ["Baron Aquanis (Horde quest)"] = {
    "Clear around the stone before you summon him, then build threat.",
    "His frost bolts land on the tank: steady heals.",
    "Wait for threat, then interrupt his Frostbolt.",
  },

  -- Gnomeregan
  ["Grubbis"] = {
    "Hold the trogg waves during Emi's event, then pick up Grubbis and Chomper together.",
    "Heal the tank through the waves; watch anyone near the troggs.",
    "Area damage on the troggs. Stun and focus Grubbis and Chomper one at a time.",
  },
  ["Viscous Fallout"] = {
    "Its nature damage ignores armour: a nature resistance aura or totem helps.",
    "Steady heals on the tank all fight; armour won't soften the hits.",
    "Burn it; nothing to dodge. It is weak to fire and frost.",
  },
  ["Electrocutioner 6000"] = {
    "Face him away so Megavolt hits only you.",
    "Chain Bolt jumps: spread so it hits fewer players. Top up everyone after a jump.",
    "Spread out and burn. Stay out of his front.",
  },
  ["Crowd Pummeler 9-60"] = {
    "Tank him against a wall and keep the party away from the ledges.",
    "Crowd Pummel hits everyone near him: top up melee.",
    "Ranged fight from range. Melee stand behind and step out when low.",
  },
  ["Dark Iron Ambassador (rare, may be absent)"] = {
    "Hold him; his fire shield burns you while you're near.",
    "Heal the melee taking fire shield damage.",
    "Ranged do the work while the shield burns nearby players.",
  },
  ["Mekgineer Thermaplugg"] = {
    "Knock Away drops your threat: taunt him back.",
    "Bombs that reach the group explode: heal through them.",
    "One ranged player presses the pillar buttons. Kill walking bombs as they appear.",
  },

  -- Razorfen Kraul
  ["Roogug"] = {
    "Pick up the Earth Rumbler at once and hold Roogug with it.",
    "Steady tank healing; the rumbler hits hard if loose.",
    "Control nearby quilboar and kill the elemental first, then Roogug.",
  },
  ["Aggem Thorncurse"] = {
    "Grab the Boar Spirit as soon as it appears.",
    "Watch the Boar Spirit; it hurts if loose.",
    "Interrupt Chain Heal so it can't bounce.",
  },
  ["Death Speaker Jargba"] = {
    "Hold him while the group deals with a charmed player.",
    "A charmed party member may hit you: be ready.",
    "Stun or sheep the charmed player and hold area damage briefly.",
  },
  ["Overlord Ramtusk"] = {
    "Hold him away from the group; Thunderclap slows and hurts everyone near.",
    "Heal melee after each Thunderclap. Stay out of its range.",
    "Ranged stay back from the clap. Melee step out when low.",
  },
  ["Agathelos the Raging"] = {
    "Be first in so his charge hits you. Save a defensive for his enrage.",
    "Heal harder once he enrages near the end.",
    "Wait for the tank, then burn. Hunter: Tranquilizing Shot on the enrage.",
  },
  ["Blind Hunter (rare, may be absent)"] = {
    "Hold the bat; its Sonic Burst silences anyone near.",
    "Stay outside the silence so you can keep casting.",
    "Casters stay at range; melee burn it.",
  },
  ["Earthcaller Halmgar (rare, may be absent)"] = {
    "Pick up the Earth Rumbler he summons and hold both.",
    "Move out of the Earthbind Totem's slow.",
    "Kill the totem, then the boss.",
  },
  ["Charlga Razorflank"] = {
    "Pick up her guards with her and turn them away from the group.",
    "Spread out against Chain Bolt. Watch melee if her guards cleave.",
    "Interrupt her heals and Renew. Spread to limit Chain Bolt.",
  },

  -- Scarlet Monastery
  ["Interrogator Vishas"] = {
    "Hold him; at low health guards rush in from the hall. Pick them up.",
    "Dispel Immolate (priest, paladin). Save mana for the guards.",
    "Handle the guards that join, then finish him.",
  },
  ["Ironspine (rare, may be absent)"] = {
    "Move him out of his poison cloud each time it lands; Curse of Weakness lowers your threat.",
    "Mage or druid: decurse Curse of Weakness from the tank. Stay out of the cloud.",
    "Stay out of the poison cloud and give the tank a lead while the curse is up.",
  },
  ["Fallen Champion (rare, may be absent)"] = {
    "Face him away from the group; his cleave hits everyone in front.",
    "He hits harder than the graveyard trash: steady tank healing.",
    "Stay behind him and burn. Pull him from cleared ground so no ghosts join.",
  },
  ["Azshir the Sleepless (rare, may be absent)"] = {
    "Clear around him first: his fear can scatter the group into packs.",
    "Call of the Grave deals heavy damage when it ends: top up marked players before then.",
    "Interrupt Soul Siphon. Priest: Fear Ward on the tank helps.",
  },
  ["Bloodmage Thalnos"] = {
    "Hold him still; Flame Spike lands in front of him.",
    "Stay at range; heal melee caught by Flame Spike.",
    "Melee step back during Flame Spike. Interrupt his Fire Nova if you can.",
  },
  ["Houndmaster Loksey"] = {
    "Pick up the hounds with him and use a defensive during his Bloodlust.",
    "Heal through his Bloodlust burst.",
    "Kill or control the hounds first. Stun Loksey during his Bloodlust.",
  },
  ["Arcanist Doan"] = {
    "Hold him at the room's back; when he shields himself, run out with everyone.",
    "Stay away from Doan; he silences and polymorphs nearby players.",
    "Run out when Arcane Bubble goes up: Detonation hits everyone near. Spread out.",
  },
  ["Herod"] = {
    "Keep him away from the group; kite him a little during Whirlwind if you must.",
    "Heal melee after each Whirlwind. Save mana for his enrage at low health.",
    "Melee back out during Whirlwind. After he dies, trainees rush in: kill them.",
  },
  ["High Inquisitor Fairbanks"] = {
    "Hold him in the room; clear the approach first so his fear doesn't pull packs.",
    "Mage or druid: decurse Curse of Blood. Dispel Sleep if it hits the tank.",
    "Interrupt his heal; burn him while he can't.",
  },
  ["Mograine and Whitemane"] = {
    "Hold Mograine. When Whitemane raises him, pick him up again at once.",
    "Heal through Mograine's stun. Top everyone up before Whitemane's Deep Sleep hits the party.",
    "Burn Mograine, then Whitemane while the tank holds the raised Mograine. Interrupt her heals.",
  },

  -- Razorfen Downs
  ["Tuten'kash"] = {
    "Pick him up from the web and hold him off the group.",
    "Cleanse the poison and keep the tank up through the webs.",
    "Burn him; kill spiders that come with him.",
  },
  ["Plaguemaw the Rotting"] = {
    "He patrols: pull him away from other packs onto cleared ground.",
    "Cleanse the disease from the tank (priest, paladin, shaman totem).",
    "Burn him once he's away from the packs.",
  },
  ["Mordresh Fire Eye"] = {
    "Hold him where ranged can reach his casts but stay clear of his Fire Nova.",
    "Top up melee after each Fire Nova; Fireball can land on anyone.",
    "Interrupt Fireball. Ranged stay clear of Fire Nova; melee step out when low.",
  },
  ["Glutton"] = {
    "He enrages as the fight goes on; save a defensive for later.",
    "Stay out of melee range: his disease cloud hits anyone near.",
    "Use damage cooldowns early to shorten his ramp. Ranged stay out of the cloud.",
  },
  ["Ragglesnout (rare, may be absent)"] = {
    "Hold him while the group deals with a charmed player.",
    "Dispel Shadow Word: Pain. A charmed player may come for you.",
    "Interrupt his heal and sheep or stun the charmed player until it wears off.",
  },
  ["Amnennar the Coldbringer"] = {
    "Pick up the frost adds he calls, then come back to him.",
    "Stay away from melee: Frost Nova roots everyone near.",
    "Kill the frost adds first, then Amnennar.",
  },

  -- Uldaman
  ["Revelosh"] = {
    "Hold him; he's a caster with guards nearby.",
    "Spread out against Chain Lightning and heal after jumps.",
    "Interrupt Chain Lightning and kill his guards first.",
  },
  ["The Lost Dwarves (Baelog, Eric and Olaf)"] = {
    "Hold Olaf facing away; Baelog shoots from range.",
    "Heal from behind cover so Baelog's arrows can't reach you.",
    "Control Eric, kill Baelog, then Olaf from behind.",
  },
  ["Ironaya"] = {
    "Keep her front clear: Arcing Smash hits a cone. Her stomp and knock-up hit you hardest.",
    "Keep the tank topped up through the stomp and knock-up.",
    "Spread out and stay out of her front.",
  },
  ["Obsidian Sentinel"] = {
    "Hold the Sentinel; shards spawn around it.",
    "The shards hit softly: steady tank healing, and quick heals on anyone a shard reaches.",
    "Kill the shards quickly before they heal the Sentinel.",
  },
  ["Ancient Stone Keeper"] = {
    "Move him out of the moving sand storms.",
    "Stay back from his pulses and out of the storms.",
    "Ranged stay back; everyone steps out of the sand storms.",
  },
  ["Galgann Firehammer"] = {
    "Hold him in his room; Flame Lash hits you hard.",
    "Keep clear of Fire Nova and heal melee after it.",
    "Interrupt Flame Lash when you can. Ranged stay clear of the nova.",
  },
  ["Grimlok"] = {
    "Pick up the basilisks with him; their gaze stuns.",
    "He shrinks players and bolts: heal whoever he picks on.",
    "Kill the basilisks first, then Grimlok. Interrupt Lightning Bolt.",
  },
  ["Archaedas"] = {
    "Hold Archaedas; others handle the awakened guardians.",
    "Watch whoever the dwarves and watchers chase.",
    "Switch to the awakened dwarves and the two watchers as they wake.",
  },

  -- Zul'Farrak
  ["Antu'sul"] = {
    "Pick up the basilisks he calls quickly; they come in waves.",
    "Keep the basilisks off you and call for help when one reaches you.",
    "Kill the basilisks. Save an interrupt for his heal at low health.",
  },
  ["Theka the Martyr"] = {
    "Hold him through the scarab form; your physical hits won't land then.",
    "Steady heals; his scarab form lasts a short time.",
    "Physical attacks stop working when he turns into a scarab: use spells or wait.",
  },
  ["Witch Doctor Zum'rah"] = {
    "Pick up the zombies that climb out of the graves.",
    "Shadow Bolt Volley hits everyone: heal the group.",
    "Destroy his ward totem. Interrupt Shadow Bolt Volley.",
  },
  ["Shadowpriest Sezz'ziz"] = {
    "Hold Sezz'ziz and Nekrum when they come down together.",
    "He heals Nekrum and himself; keep the tank up.",
    "Interrupt and focus Sezz'ziz before Nekrum.",
  },
  ["Nekrum Gutchewer"] = {
    "Hold Nekrum and the last wave off the healer.",
    "Stay behind the tank during the pyramid waves.",
    "Finish Sezz'ziz first, then Nekrum.",
  },
  ["Hydromancer Velratha"] = {
    "Hold her by the pool and pick up her naga guards.",
    "Her frost bolts slow and hurt: stay at range and heal through them.",
    "Interrupt her heal first, then Frostbolt.",
  },
  ["Gahz'rilla (summoned)"] = {
    "Tank him under the entrance arch so Gahz'rilla Slam can't launch you far.",
    "Dispel Freeze Solid (magic) and stay back from the slam.",
    "Ranged stay back. Interrupt Icicle. Mages: he is weak to fire.",
  },
  ["Chief Ukorz Sandscalp and Ruuzlu"] = {
    "Hold Ukorz facing away; he cleaves and enrages at low health.",
    "Heal through his enrage; Ruuzlu hits hard if he gets loose.",
    "Control Ruuzlu, kill Ukorz from behind, then Ruuzlu.",
  },

  -- Maraudon
  ["Noxxion"] = {
    "Pick up the spawns while Noxxion is immune.",
    "Cleanse poison and heal the group through the spawns.",
    "Kill the small elementals while he's immune, then return to him.",
  },
  ["Razorlash"] = {
    "Pull him off his patrol onto cleared ground and face him away.",
    "Steady tank healing; his Puncture adds a bleed.",
    "Fight behind him; he cleaves anyone in front.",
  },
  ["Lord Vyletongue"] = {
    "Clear the satyr guards first. When he blinks away, find him and pick him up again.",
    "Keep the tank in range when he blinks across the room.",
    "Move with him after each blink; ranged keep casting. Interrupt his Multi-Shot if you can.",
  },
  ["Celebras the Cursed"] = {
    "Hold him and pick up the corrupted spirits he calls.",
    "Break roots where you can and heal through his Wrath.",
    "Kill the summoned spirits, then Celebras.",
  },
  ["Landslide"] = {
    "Tank him with your back to a wall, away from drop-offs; his knockback is strong.",
    "Stay away from the ledges and keep the tank in range after each knockback.",
    "Switch to the rock adds when they spawn at low health, then finish him.",
  },
  ["Tinkerer Gizlock"] = {
    "Turn him away from the group; his Goblin Dragon Gun breathes fire in front.",
    "Stay at his side, clear of the fire and the bombs.",
    "Fight from his side and stay out of the bombs.",
  },
  ["Rotgrip"] = {
    "Puncture stacks a bleed on you; use a defensive as it builds.",
    "Keep the tank healthy as the bleed stacks; Fatal Bite spikes.",
    "Burn him quickly so the stacks don't build.",
  },
  ["Princess Theradras"] = {
    "Tank her against a wall so her knockback keeps you close; she hits very hard.",
    "Stay out of the dust field and keep the tank above half: her blows come fast.",
    "Ranged spread out. Melee watch the knockback and the dust field.",
  },

  -- Sunken Temple
  ["Atal'alarion (statue event)"] = {
    "Fight with room behind you so his knockback is safe.",
    "Stay out of melee range; he hits hard and sweeps.",
    "Melee behind him; ranged stay back.",
  },
  ["Troll minibosses (six balconies)"] = {
    "Pull each balcony guardian back from the edge, one at a time.",
    "Drink between balconies; the guardians cast shadow and frost.",
    "Kill all six guardians in turn; then the barrier drops. Interrupt their casts.",
  },
  ["Jammal'an the Prophet and Ogom the Wretched"] = {
    "Hold both; Ogom hits hard and Jammal'an stays at range.",
    "Expect Hex of Jammal'an on a player: they'll attack you until controlled.",
    "Focus Jammal'an and interrupt his heals. Crowd control the hexed player.",
  },
  ["Dreamscythe"] = {
    "Face the dragon away from the party; its breath sleeps or hurts in a cone.",
    "Stay behind the dragon, out of the breath; a slept tank needs heals while they wake.",
    "Stay behind the dragon and burn. Clear the hall first so no pack joins.",
  },
  ["Weaver"] = {
    "Face the dragon away from the party; its breath hits a cone in front.",
    "Stay behind the dragon, out of the breath, and keep the tank topped up.",
    "Stay behind the dragon and burn. Weaver dies first in the first pair.",
  },
  ["Morphaz"] = {
    "Face the dragon away from the party; he joins with Hazzas later.",
    "Stay behind it, out of the breath.",
    "Spread ranged and stay out of the breath.",
  },
  ["Hazzas"] = {
    "Keep the dragon facing away while the group finishes the pair.",
    "Stay out of the breath; two dragons means more tank damage.",
    "Stay behind and burn one dragon at a time.",
  },
  ["Avatar of Hakkar (optional, needs Hakkari Blood)"] = {
    "Hold the Avatar while the group puts out the flames.",
    "Stay out of melee and heal steadily; the servants hit too.",
    "Kill the servants, take their blood and put out all four flames.",
  },
  ["Shade of Eranikus"] = {
    "Hold him on the platform; War Stomp stuns everyone near.",
    "Stay clear of War Stomp. If Deep Slumber sleeps you, the group uses potions and bandages until you wake.",
    "Ranged stay clear of War Stomp. Melee step out when low.",
  },

  -- Blackrock Depths
  ["Lord Roccor"] = {
    "Hold him in place; Flame Shock and Earth Shock land on you.",
    "Priest or paladin: dispel Flame Shock. Stay back from Ground Tremor.",
    "Ranged stay out of the tremor. Melee step out when low.",
  },
  ["Houndmaster Grebmar"] = {
    "Clear the hound packs first. His Demoralizing Shout lowers your damage and threat: open with your best threat.",
    "Once the hounds are dead he's a plain fight; keep the tank steady.",
    "Give the tank a few seconds of lead, then burn. Warriors: your own shout cancels his.",
  },
  ["High Interrogator Gerstahn"] = {
    "Hold her in the torture room; Mind Blast and Shadow Word: Pain hit you hard.",
    "Dispel Shadow Word: Pain. She fears: Fear Ward on the tank or a Tremor Totem.",
    "Interrupt Mind Blast. Kill her before her shield soaks too much.",
  },
  ["Warder Stilgiss"] = {
    "Hold Stilgiss; someone else holds or controls Verek, his hound, until Stilgiss dies.",
    "Spread out against Frostbolt Volley and dispel the slows.",
    "Mages: his Frost Ward absorbs frost, so switch to fire or arcane. Kill Stilgiss, then Verek.",
  },
  ["The Vault (Watchman Doomgrip)"] = {
    "Pick up Doomgrip and all the constructs together.",
    "A long fight: save mana. Healing on the tank steadies once the constructs are down.",
    "Area damage on the constructs, then Doomgrip. Loot the Secret Safe after.",
  },
  ["Ring of Law"] = {
    "Hold each wave in the middle of the ring.",
    "The final opponent is random; save a cooldown for it.",
    "Area damage on the waves. Save damage cooldowns for the final opponent.",
  },
  ["Pyromancer Loregrain"] = {
    "Hold him away from his Searing Totems where you can.",
    "Dispel Flame Shock (priest, paladin). The totems hit whoever they see.",
    "Kill the Searing Totems as they drop, then him. Interrupt his casts.",
  },
  ["Lord Incendius"] = {
    "Tank with your back to the wall so his Mighty Blow knockback can't throw you away.",
    "Stay out of Fire Storm. Mage or druid: decurse the elemental curse.",
    "Move out of the fire. Fire resistance helps.",
  },
  ["Fineous Darkvire"] = {
    "Hold him; his Holy Strike hits harder than he looks.",
    "Steady tank healing; he heals himself if not stopped.",
    "Save an interrupt or stun for his Holy Light.",
  },
  ["Bael'Gar"] = {
    "Pick up the fire elementals he calls; he is immune to fire.",
    "Heal the tank through the adds; stay back.",
    "Kill the elementals quickly. Mages: use frost on him; fire does nothing.",
  },
  ["General Angerforge"] = {
    "Hold him. At low health he calls Anvilrage reinforcements: grab them.",
    "Save mana for the adds; keep them off you.",
    "Use damage cooldowns at low health so the adds come late.",
  },
  ["Golem Lord Argelmach"] = {
    "Clear the golems around him first: he wakes them when pulled.",
    "Spread for Chain Lightning and heal after each jump.",
    "Interrupt Chain Lightning. He also shocks melee: step out when low.",
  },
  ["Hurley Blackbreath"] = {
    "Hold Hurley and his Blackbreath Crones near the kegs you broke.",
    "Fight away from the bar crowd; his Drunken Rage spikes the tank.",
    "Kill the crones, then Hurley. Never pull the bar patrons.",
  },
  ["Ribbly Screwspigot"] = {
    "Pick up his bodyguards one at a time; he flees at low health.",
    "Steady healing; his guards hit hard together.",
    "Control or kill the bodyguards, then Ribbly. Stop him before he runs into the bar.",
  },
  ["Plugger Spazzring"] = {
    "Clear the patrons first, then pull him. He throws mugs and stuns.",
    "If the bar turns on you, save mana: it's a long fight.",
    "Don't break his kegs or steal his ale: the whole bar attacks.",
  },
  ["Phalanx"] = {
    "Turn him away from the group; he hits hard, not fast.",
    "Heal melee after his Fire Nova and Thunderclap.",
    "Ranged stay back from the nova and clap.",
  },
  ["Ambassador Flamelash"] = {
    "Hold Flamelash; others intercept the fire spirits.",
    "Fire resistance and steady healing; he burns the tank.",
    "Kill the spirits before they reach and strengthen the boss. Area damage helps.",
  },
  ["The Seven"] = {
    "Pick up each dwarf as it joins; they come one at a time.",
    "Vile'rel heals and Seeth'rel freezes: watch the whole group.",
    "Focus each dwarf as it comes. Interrupt Vile'rel's heals.",
  },
  ["Magmus"] = {
    "Hold him in a gap clear of the fire jets. War Stomp stuns you briefly.",
    "Stay out of the jets and keep the tank topped up.",
    "Fight in clear gaps away from the jets.",
  },
  ["Princess Moira Bronzebeard (optional)"] = {
    "Hold the Emperor; leave Moira for crowd control unless you need her down.",
    "Moira heals the Emperor and Mind Blasts: dispel Shadow Word: Pain.",
    "Interrupt her heals on the Emperor. Leave her alive if anyone needs The Royal Rescue.",
  },
  ["Emperor Dagran Thaurissan"] = {
    "Hold him facing away; Hand of Thaurissan stuns you and Avatar of Flame burns everyone near.",
    "Heal through his Avatar of Flame burst. Moira heals him: someone interrupts her.",
    "Keep pressure on the Emperor and interrupt Moira's heals. Leave Moira alive for her quest.",
  },

  -- Lower Blackrock Spire
  ["Highlord Omokk"] = {
    "Tank Omokk with your back to a wall; Knock Away sends you flying.",
    "Steady tank healing; watch the guard that's free.",
    "Control one ogre guard, kill the other, then Omokk.",
  },
  ["Shadow Hunter Vosh'gajin"] = {
    "Hold her away from her two priests; she cleaves.",
    "Remove Curse of Blood (mage, druid) and watch for Hex on the tank.",
    "Kill or control the two Shadow Priests first, then Vosh'gajin.",
  },
  ["War Master Voone"] = {
    "Hold him; he cleaves, snap-kicks and throws axes at range.",
    "Steady healing; his axes hit whoever is far away.",
    "Ranged spread out against his thrown axes. Melee fight behind him.",
  },
  ["Mor Grayhoof (summoned)"] = {
    "Turn him away when he takes a feral form; he changes forms often.",
    "Steady tank healing; he hits hard in bear and cat form.",
    "Interrupt his heals (Healing Touch, Rejuvenation).",
  },
  ["Mother Smolderweb"] = {
    "Keep her facing away from the group; her frontal stuns.",
    "Cleanse the stacking poison unless someone needs it for Mother's Milk.",
    "Stay behind her. Kill the spiderlings around her den first.",
  },
  ["Urok Doomhowl (event)"] = {
    "Pick up each ogre wave so none reach the healer.",
    "Stay away from Urok's Intimidating Roar. The waves come fast: save mana.",
    "Ranged stay out of fear range. Area damage on the waves.",
  },
  ["Quartermaster Zigris"] = {
    "Hold him in his room; he shoots and throws stun bombs.",
    "Steady healing; his Stun Bomb catches everyone near.",
    "Save a stun or interrupt for his healing potion.",
  },
  ["Halycon"] = {
    "Clear her den first. Her bites and Rend hurt.",
    "Keep the tank healed through heavy melee.",
    "Burn her, then get ready: Gizrul comes in after her.",
  },
  ["Gizrul the Slavener"] = {
    "He arrives after Halycon. Save a defensive for his frenzy.",
    "Heal harder during his frenzy; Fatal Bite spikes the tank.",
    "Hunter: Tranquilizing Shot removes the frenzy. Burn him fast.",
  },
  ["Overlord Wyrmthalak"] = {
    "Hold him; at half health two Bloodaxe Veterans join. Pick them up.",
    "Save mana for the second half; his Blast Wave hits everyone near.",
    "Control both adds, kill the boss, then the adds.",
  },

  -- Upper Blackrock Spire
  ["Pyroguard Emberseer"] = {
    "Pick up the Incarcerators, then Emberseer when he breaks free.",
    "Fire Nova and Flamebuffet stack on melee: watch them.",
    "Three or more players click the altar. Area damage on the Incarcerators, then burn him.",
  },
  ["Solakar Flamewreath"] = {
    "Pick up each whelp and handler wave from the Hatchery eggs.",
    "Heal the group through the waves; whelps swarm the healer.",
    "Area damage on the whelps. Don't step on more eggs than needed.",
  },
  ["Goraluk Anvilcrack"] = {
    "Backhand stuns you: a second player taunts until you're back.",
    "Steady tank healing; he hits hard with his hammer.",
    "Burn him; be ready to off-tank during Backhand.",
  },
  ["Jed Runewatcher (rare, may be absent)"] = {
    "Tank him with his back to a wall; he hits hard and fast.",
    "He hits hard and fast: keep the tank topped up and be ready for a quick burst.",
    "Burn him; he is a rare worth the stop. Melee stay behind him.",
  },
  ["Warchief Rend Blackhand and Gyth"] = {
    "Hold the arena waves near the gate. When Gyth lands, hold him facing away from the group.",
    "A long event: save mana for Gyth and Rend. Gyth's breath freezes and poisons.",
    "Area damage on the waves. Focus Gyth when he lands, then Rend.",
  },
  ["The Beast"] = {
    "Fight in the cleared corridor; fear and knockback can send players into packs.",
    "Heal the Fireball target through the burning damage.",
    "Fire resistance helps. Stay in the cleared corridor.",
  },
  ["Lord Valthalak (summoned)"] = {
    "Hold Valthalak; the group kills the spectral adds.",
    "From 40% the whole group takes Shadow Bolt Volley: use cooldowns.",
    "Kill each add at once: its channel kills its target. Burn from 40%.",
  },
  ["General Drakkisath"] = {
    "Control his guards first. Conflagration disables you: a second tank or kiter takes him.",
    "Spread and move out of Flamestrike; fire resistance helps the tank.",
    "Spread and move out of the fire. Kill the guards first.",
  },

  -- Dire Maul
  ["Pusillin"] = {
    "Clear the chase route, then pick up the imps when he finally fights.",
    "Heal through his Fireballs and Blast Wave.",
    "Area damage on the imps, then Pusillin.",
  },
  ["Zevrim Thornhoof"] = {
    "Hold him by the altar; his Intense Pain hits you.",
    "Heal the player he sacrifices on the altar until it ends.",
    "Burn him; the sacrificed player can't help.",
  },
  ["Hydrospawn"] = {
    "Tank him against a wall so his knockback stays controlled.",
    "Heal through Riptide; Massive Geyser launches players.",
    "Kill the small water elementals he splits off.",
  },
  ["Lethtendris"] = {
    "Hold her and her imp Pimgib together.",
    "Heal the whole group through Shadow Bolt Volley.",
    "Kill Pimgib first, then interrupt her volley.",
  },
  ["Alzzin the Wildshaper"] = {
    "Stay with him when he changes form and pick up the adds he calls.",
    "Steady healing; he roots and withers in his forms.",
    "Pick up the summoned adds, then return to him.",
  },
  ["Isalien (summoned)"] = {
    "Pick up Isalien; someone off-tanks her hippogryph Empyrean.",
    "Steady tank healing; two targets hit hard.",
    "Off-tank or control Empyrean. Interrupt Isalien's casts.",
  },
  ["Tendris Warpwood"] = {
    "Clear the trees first; his roots and stuns land on you.",
    "Stay in range when he roots the tank; Trample hits melee.",
    "Clear trees before pulling. Melee watch Trample.",
  },
  ["Illyanna Ravenoak"] = {
    "Hold Illyanna and her bear Ferra.",
    "Spread out against her Volley.",
    "Kill or control the bear first; spread against Volley.",
  },
  ["Magister Kalendris"] = {
    "Hold him in shadow form; Mind Blast hits you hard.",
    "Dispel Shadow Word: Pain from the tank and anyone else.",
    "Interrupt Mind Blast; priest or paladin dispel SW: Pain.",
  },
  ["Immol'thar"] = {
    "Hold him; Trample and Infected Bite hit hard.",
    "Stay out of melee range; his eyes hunt casters.",
    "Kill incoming eyes. Ranged stay out of melee.",
  },
  ["Prince Tortheldrin"] = {
    "Hold him; he pulls far players back and knocks them away with Arcane Blast.",
    "Stay out of Arcane Blast range; his Counterspell can lock you.",
    "Melee step out during Whirlwind. Ranged stay close enough not to be pulled.",
  },
  ["Lord Hel'nurath (warlock ritual)"] = {
    "Hold the demon off the casters once it appears.",
    "Heal through the ritual and the demon's hits.",
    "Keep the ritual going for the warlock; kill the demon after.",
  },
  ["Tsu'zee (rare, may be absent)"] = {
    "Her gouge drops your threat: pull her back fast.",
    "Steady healing; she stealths near the courtyard.",
    "Wait for the tank to have her before attacking.",
  },
  ["Guard Mol'dar"] = {
    "On a normal kill, face him away from the group.",
    "On a normal kill, keep heals on the tank through his cleave. On a Tribute run he stays alive.",
    "Stay behind him, out of the cleave, if you kill him. Leave him alive on a Tribute run.",
  },
  ["Stomper Kreeg"] = {
    "Hold him; he whirlwinds and war stomps.",
    "Heal melee after each spin.",
    "Melee step back during the spin. On a Tribute run, bring him drinks instead.",
  },
  ["Guard Fengus"] = {
    "Pull him into a cleared area; he hits hard with Strike.",
    "On a normal kill he hits hard with Strike: keep heals on the tank. Tribute runs skip him.",
    "Burn him; leave him alive on a Tribute run.",
  },
  ["Guard Slip'kik"] = {
    "On a Tribute run, freeze him with the repaired trap instead of fighting.",
    "If you fight, he hits hard: steady tank healing.",
    "Use the repaired trap to get past him on a Tribute run.",
  },
  ["Captain Kromcrush"] = {
    "Hold Kromcrush; he calls two ogre guards.",
    "Save cooldowns for the two guards he calls.",
    "Control the guards he calls and focus Kromcrush.",
  },
  ["Cho'Rush the Observer"] = {
    "Hold him with the King but keep him alive; he crowns your group once Gordok falls.",
    "He casts mage and priest spells: heal the tank through them.",
    "Interrupt him but never kill him on a Tribute run.",
  },
  ["King Gordok"] = {
    "Tank him in a steady spot; Mortal Strike cuts your healing and War Stomp stuns.",
    "Heal through Mortal Strike's reduced healing and the War Stomp stun.",
    "Burn Gordok while Cho'Rush is held; Cho'Rush crowns you after.",
  },

  -- Scholomance
  ["Kirtonos the Herald (summoned)"] = {
    "Tank against a wall; Wing Flap knocks you back. He disarms in human form.",
    "Dispel a mind-controlled player or have them controlled.",
    "Control a charmed player. Burn him on the balcony.",
  },
  ["Jandice Barov"] = {
    "Hold Jandice; when she splits into images, find her again.",
    "Mage or druid: remove Curse of Blood from the tank.",
    "Clear the images with area damage, then find the real Jandice and burn her.",
  },
  ["Rattlegore"] = {
    "His stun drops your threat: open hard and taunt him back after.",
    "Steady tank healing; Knock Away can throw the tank out of range.",
    "Hold damage until the tank has a clear lead.",
  },
  ["Marduk Blackpool"] = {
    "Face him away; he cleaves. His Defiling Aura hurts everyone near.",
    "Watch melee health while his shadow shield is up.",
    "Stand behind him and step out when low.",
  },
  ["Vectus"] = {
    "The Viewing Room students come first; then hold Vectus away from the group.",
    "Move out of Flamestrike and heal after Blast Wave.",
    "Move out of Flamestrike; melee watch Blast Wave.",
  },
  ["Ras Frostwhisper"] = {
    "Tank him facing away; Freeze roots you and his knockback resets position.",
    "Clear the room first so his fear doesn't pull packs. Remove Chill Nova slows.",
    "Interrupt Frostbolt Volley. Mages: he is immune to frost.",
  },
  ["Kormok (summoned)"] = {
    "Hold Kormok and pick up the bone minions he raises.",
    "Heal through the bone minions; the bone mages hit hard.",
    "Kill the bone mages first; area damage on the minions.",
  },
  ["Doctor Theolen Krastinov"] = {
    "He enrages at half health: save a defensive for the second half.",
    "Heal harder from half health; Rend bleeds the tank.",
    "Save damage cooldowns for the second half.",
  },
  ["Lorekeeper Polkelt"] = {
    "Hold him still; his disease stacks on you.",
    "Cleanse the disease from the tank before the stacks build.",
    "Burn him before the stacks build; stay out of his acid.",
  },
  ["Lady Illucia Barov"] = {
    "Clear the room first; her fear can pull packs.",
    "Dispel her Curse of Agony; expect fear and mind control.",
    "Control anyone she takes over and interrupt Shadow Shock.",
  },
  ["Lord Alexei Barov"] = {
    "Hold Alexei; his bodyguards are controlled or killed first.",
    "Ranged stay at range from his Unholy Aura.",
    "Control or kill his two guards, then Alexei from range.",
  },
  ["The Ravenian"] = {
    "Face him away; taunt after each knockback.",
    "Steady tank healing; Trample hits melee.",
    "Stay behind him; melee watch Trample.",
  },
  ["Instructor Malicia"] = {
    "Pull her away from the student packs and face her away.",
    "Dispel her Corruption and Slow from the group, and dispel Renew from her.",
    "Interrupt her Heal every time; priest: Dispel Magic on her Renew.",
  },
  ["Darkmaster Gandling"] = {
    "When he ports you to a side room, kill its adds to get out. Hold him otherwise.",
    "Decurse the Darkmaster's curse. A ported player needs help to get back.",
    "Interrupt Arcane Missiles. Kill the adds in your side room to get out.",
  },

  -- Stratholme
  ["The Unforgiven"] = {
    "Pick up the ghosts that come with him.",
    "The ghosts swarm whoever they see: heal the players they jump until they die.",
    "Kill the non-elite ghosts first, then the boss.",
  },
  ["Ezra Grimm"] = {
    "Clear the shop entrance before anyone opens the tobacco box, then pick him up at the door.",
    "He hits like a heavy elite: steady tank healing. No tricks.",
    "Burn him once the tank has him. Don't open the box mid-pull.",
  },
  ["Timmy the Cruel"] = {
    "He appears once the courtyard's undead are dead. Hold him through his enrage with a defensive.",
    "Keep the tank topped up, above all once he enrages; he swings fast.",
    "Clear the courtyard so he spawns, then burn him. Stun him late.",
  },
  ["Hearthsinger Forresten (rare, may be absent)"] = {
    "Enchanting Lullaby sleeps you: you grab threat back on waking, so taunt at once.",
    "Spread out against Multi-Shot and keep the tank up through the sleep.",
    "Spread out. Hold damage briefly after the tank wakes.",
  },
  ["Skul (rare, may be absent)"] = {
    "Pick him up quickly; he's a caster with little health.",
    "His Frostbolt and Arcane Bolt hit the tank and whoever he faces.",
    "Interrupt his bolts and burn him; he dies fast.",
  },
  ["Postmaster Malown"] = {
    "Pick up the postmen with Malown. He fears: Fear Ward or Tremor Totem on you.",
    "Dispel his fear quickly and heal through Wailing Dead stacks on melee.",
    "Shackle or turn the postmen; their hits stack Wailing Dead. Then burn Malown.",
  },
  ["Cannon Master Willey"] = {
    "Pick up the Crimson Riflemen as they come; they shoot from range.",
    "Heal through the rifle fire; it lands on anyone in sight.",
    "Control or burn the riflemen. Players can fire the room's cannons at them.",
  },
  ["Archivist Galford"] = {
    "Burning Winds can hit anyone and drop threat: taunt him back after it.",
    "Spread heals across the group; Burning Winds isn't only on the tank.",
    "Burn him; ranged spread a little.",
  },
  ["Malor the Zealous"] = {
    "Hold him; Holy Strike hits hard and his Seal adds up the longer he lives.",
    "Steady tank healing; heal harder as his Seal stacks.",
    "Interrupt his heals and burn him before his Seal stacks up.",
  },
  ["Crimson Hammersmith"] = {
    "Clicking the floor pattern calls him: only click between pulls, then pick him up.",
    "He hits hard for a summoned elite: keep heals on the tank and drink before the click.",
    "Burn him; the plans he drops are for blacksmiths. Wait for the tank to have him first.",
  },
  ["Balnazzar"] = {
    "Hold him away from the group; Psychic Scream fears everyone near.",
    "Dispel Deep Sleep and Shadow Shock damage. Stay out of fear range.",
    "Outrange the scream and sheep or stun any charmed player.",
  },
  ["Jarien and Sothos (summoned)"] = {
    "Tank both together; each has Mortal Strike.",
    "Heal the tank through Mortal Strike's reduced healing.",
    "Focus one, then the other. Interrupt Sothos's casts.",
  },
  ["Magistrate Barthilas"] = {
    "Tank him facing a wall; Mighty Blow knocks you back and Crowd Pummel hits around him.",
    "Steady tank healing; melee near him get pummelled.",
    "Melee watch Crowd Pummel; step out when low.",
  },
  ["Stonespine (rare, may be absent)"] = {
    "Use a defensive for Vicious Rend; it bleeds hard.",
    "Steady tank healing through the bleed.",
    "Burn it fast before the bleeds pile up.",
  },
  ["Baroness Anastari"] = {
    "Hold her; when she possesses someone, she drops off you.",
    "Decurse Banshee Curse; expect a short silence on nearby casters.",
    "Bring the possessed player to half health to break it. Decurse.",
  },
  ["Nerub'enkan"] = {
    "Pick up the scarabs he summons and hold him.",
    "Cleanse the poison; it stacks on the tank.",
    "Kill the summoned scarabs, then Nerub'enkan.",
  },
  ["Maleki the Pallid"] = {
    "Ice Tomb freezes you: he turns on someone else until it ends.",
    "Keep his new target alive while the tank is frozen.",
    "Interrupt Frostbolt and Drain Life.",
  },
  ["Ramstein the Gorger"] = {
    "Knockout makes him turn to the second on threat: keep a taunt ready.",
    "He hits very hard: keep heals on the tank, and on the second on threat after Knockout.",
    "Burn him. Abominations follow in the square: wait for the tank.",
  },
  ["Black Guard Swordsmith"] = {
    "Clicking the floor pattern calls him: only click between pulls, then pick him up.",
    "He hits hard for a summoned elite: keep heals on the tank and drink before the click.",
    "Burn him; the plans he drops are for blacksmiths. Wait for the tank to have him first.",
  },
  ["Baron Rivendare"] = {
    "Hold him; his skeletons come in waves. The gate closes when he pulls.",
    "Watch the tank through Mortal Strike; melee take Unholy Aura damage.",
    "Kill the skeletons before he consumes them with Death Pact to heal.",
  },

  -- Hall of Thanes (Forever)
  ["Faldrim Anvilmar"] = {
    "Pull him once the ghosts around his tomb are clear. His curse lowers your damage: ask for a decurse.",
    "Mage or druid: decurse Anvilmar's Curse from the tank. Mind Blast spikes the tank.",
    "Interrupt Mind Blast when you can. Kill stray ghosts first.",
  },
  ["Magmatus"] = {
    "Drag Magmatus away from the group so his Fire Nova misses the ranged.",
    "Heal whoever Combust hits and watch melee near the nova.",
    "Kill the Dark Iron Summoner first. Ranged stay out of the fire pulses.",
  },
  ["Plunder"] = {
    "Tank him with your back to a wall on cleared ground so Knock Away can't throw you into packs.",
    "Stay close enough to reach the tank after a knockback.",
    "Wait for the patrol to reach cleared ground, then burn.",
  },
  ["Durgen Dirgehammer"] = {
    "Clear the looters first. His fear lasts several seconds: Fear Ward on you or a Tremor Totem.",
    "Rend bleeds the tank: heal through it and the golems.",
    "Kill Durgen before his two stone golems.",
  },

  -- Ruins of Lordaeron (Forever)
  ["Witherfang"] = {
    "Wait for her alley patrol and pull her alone at range; pick up any broodlings.",
    "Cleanse her poison from the tank if you can; it isn't urgent.",
    "Kill loose broodlings first, then her.",
  },
  ["The Baron"] = {
    "Back to a wall. Knockout stuns you: stay topped up and pick him up again after.",
    "Keep the tank high before each Knockout; it hits hard.",
    "Melee stay behind him. Stun him when you can.",
  },
  ["Viktor the Vile (optional event)"] = {
    "Pick up each of the five waves before they reach the healer.",
    "Start at full mana: the waves come fast.",
    "Area damage on the waves. Viktor himself is a plain fight.",
  },
  ["The Abandoned (optional event)"] = {
    "Hold the three waves from the courtyard statue, then him. Frost Nova roots melee.",
    "Heal the tank through Drain Life; keep mana for the waves.",
    "Interrupt or stun his Drain Life channel.",
  },
  ["Bjork"] = {
    "Clear the undead along his path first, ghouls above all, then pull him.",
    "Steady tank healing; his shield doesn't stop his hits.",
    "While his green shield is up spells do nothing: switch to physical attacks or wait it out.",
  },
  ["Rath'mael"] = {
    "If Flamestrike lands, move him clear of the fire at once.",
    "Stay out of the fire; heal melee caught in it.",
    "Interrupt or stun Flamestrike; melee step out if it lands.",
  },
  ["Lordaeron Captain (rare, may be absent)"] = {
    "Pull him back onto cleared ground, away from the patrols.",
    "He hits like an elite captain: steady tank healing.",
    "Burn him on cleared ground; only Horde can fight him.",
  },

  -- Excavation Site: Wetlands (Forever)
  ["Saltspine"] = {
    "Pull it to a dry spot by the lake. Dust Storm makes you miss: build threat first.",
    "Stay well back from Dust Storm.",
    "Ranged stay back. Give the tank time before you open.",
  },
  ["Shadetooth"] = {
    "Clear the hidden raptors in the grass first. Save a defensive for its enrage at low health.",
    "Its roar fears: be ready to heal feared players.",
    "Kill its two Thicket Hunters, then Shadetooth.",
  },
  ["Highland Horror (optional, Alliance quest)"] = {
    "Pull it away from the Oil Slimes; its roots last a long time.",
    "Rooted players can't move: fight away from the slimes so nobody is stuck in them.",
    "Interrupt Wild Regeneration or it heals back up.",
  },
  ["Highland Horror (optional)"] = {
    "Pull it away from the Oil Slimes; its roots last a long time.",
    "Rooted players can't move: fight away from the slimes so nobody is stuck in them.",
    "Interrupt Wild Regeneration or it heals back up.",
  },
  ["Relic Guardian"] = {
    "Tank it away from the edge, facing away from the group.",
    "Stay back from its stomp; heal melee after each one.",
    "Ranged stay back from the stomp. Clear nearby Dragonmaw first.",
  },

  -- City of Dalaran (Forever)
  ["Atrexis the Grave Knight"] = {
    "He disarms you: hold threat with what you have until it ends.",
    "Keep the tank topped up during Unholy Frenzy; he swings much faster while it lasts.",
    "Kill the Kirin Tor Necromancers first. Shaman: Purge Unholy Frenzy; priest: Dispel Magic on him.",
  },
  ["Lyn the Ignored (optional, needs the Tome of Dalaran)"] = {
    "Hold Lyn and pick up the skeletons she raises.",
    "Mage or druid: decurse Curse of Thorns from the tank.",
    "Kill the skeletons as they rise, then Lyn.",
  },
  ["Arcane Anomaly"] = {
    "Arcane Bolt hits you hard; use a defensive.",
    "Plan for heavy spell damage on the tank.",
    "Stay close behind it so the rotating Focal Blast misses you.",
  },
  ["Arcanic Enigma"] = {
    "Hold the Enigma while the group kills the Mana Phantoms.",
    "Dispel Manamorph promptly. Stay outside the silence.",
    "Kill the two Mana Phantoms first and interrupt their Mana Burn.",
  },
  ["Unstable Sentinel"] = {
    "Face its Arcing Smash away from the group.",
    "Stay outside Malfunction range.",
    "Ranged move out of Malfunction range. A stun before the cast stops it.",
  },
  ["Fel Ancient"] = {
    "Move it out of the green Fel Timbers pools.",
    "Use a root breaker on Entangle and leave the pools.",
    "Leave the green pools; break roots.",
  },
  ["Mana Devourer"] = {
    "Hold it while the group burns it fast.",
    "Debilitate drains your mana: heal efficiently.",
    "Use damage cooldowns early, before the party runs low on mana.",
  },
  ["Shade of the Archmage"] = {
    "Hold the Shade; when it runs dry it polymorphs the group and evocates.",
    "Dodge Bounding Mana going out and coming back.",
    "Dodge each Bounding Mana projectile both ways. Burn after Evocation.",
  },

  -- The Drowned City (Forever)
  ["Zul'Alai"] = {
    "Step out before Monstrous Slam finishes. At 30% he attacks faster: use a defensive.",
    "Dispel Rotted Strike from the tank first.",
    "Ranged stay back. Finish him before he heals back up.",
  },
  ["Var'Taka"] = {
    "Face her away. If Harpoon pulls you in, get behind her to dodge Cleave.",
    "Steady tank healing; the priestesses heal her if left alone.",
    "Control or kill both Brinescale Priestesses first: they heal.",
  },
  ["Captain Dreadrise"] = {
    "Clear the pirate packs before pulling him by the wreck.",
    "Watch the player trapped by Embrine.",
    "Interrupt Waterbolt Volley. Switch to the Abyssal Bubble and break it.",
  },
  ['"Pyromancer" Braxton'] = {
    "Head Smash stuns you; stay high.",
    "Keep the tank healthy through the stun.",
    "Clear nearby pirates before pulling.",
  },
  ["Gill"] = {
    "Hold him still so his dynamite lands in a predictable place, away from the group.",
    "Move out of the bomb landing area and heal anyone hit.",
    "Move out of the bomb landing area, then return to damage.",
  },
  ["Umbra"] = {
    "Several bleeds stack on you: use a defensive as they build.",
    "Heal through the stacking Rend.",
    "Kill the Muckdwellers first, then Umbra.",
  },
  ["Primeval Elemental (optional)"] = {
    "Keep an eye on breath while slowed.",
    "Heal through Freeze Water and keep the tank up.",
    "Bring water breathing or use the air pocket above.",
  },
  ["Deathless Marrow"] = {
    "Pick up the Shield Slam Guardians; bring adds to Marrow for cleave.",
    "Heal the whole party through Bloodbolt.",
    "Kill Shield Slam Guardians first and interrupt Sorcerer Fireballs. Each add down makes Marrow take 20% more.",
  },
  ["Min'loth the Serpent"] = {
    "Hold him through both forms; Drench hits hard in troll form.",
    "Heal the group if Deluge goes through; cleanse poison in serpent form.",
    "Interrupt Deluge. In serpent form use fear breaks.",
  },

  -- Krol'dok Stronghold (Forever)
  ["Slavecrusher Grox"] = {
    "Let the patrol pass, then tank him away from the slave pens.",
    "Watch for prisoners on you; call them out.",
    "Pick up the prisoners he pulls into the fight.",
  },
  ["Twilight Commander Zarmok"] = {
    "His bleed stacks on you: use a defensive as it builds.",
    "Keep the tank topped up through the bleed.",
    "Burn him so the bleed stacks stay low; his death opens the gate.",
  },
  ["War Handler Ashka"] = {
    "Pick up both wolves; help the player they fixate on.",
    "Heal whoever the wolves chase.",
    "Control and kill Snarlfang and Terrorhowl first.",
  },
  ["Nar'gurk"] = {
    "Clear the gnolls and cultists first.",
    "Heal the whole group through Shadow Bolt Volley.",
    "Bring a charmed player to half health to free them.",
  },
  ["Bossman Toof"] = {
    "Pull in a gap between waves; use a defensive during Mortal Strike.",
    "Heal through Mortal Strike's reduced healing.",
    "Focus the shamans and control the brutes from the bridge.",
  },
  ["Kroog"] = {
    "Face him away from the group; his cleave hits everyone in front of him.",
    "His cleave only hits the front, so steady healing on the tank is all he needs.",
    "Melee stay behind him, out of the cleave. Ranged can open as soon as the tank has him.",
  },
  ["Overlord Mugg"] = {
    "Expect harder hits after his weapon swaps.",
    "His adds cut healing on the tank: get them killed.",
    "Spread so his leap catches fewer players. Kill his adds first.",
  },

  -- Alcaz Prison (Forever)
  ["Tidemistress Ca'zass"] = {
    "Hold her; her enchantresses are controlled.",
    "Dispel roots and move out of the Blizzard.",
    "Rotate interrupts on Frostbolt Volley.",
  },
  ["Overseer Wrex"] = {
    "Pull packs into the entrance corridor while Wrex patrols; use a defensive during Mortal Strike.",
    "Heal through Mortal Strike's reduced healing.",
    "Clear the side rooms first. Loot his keyring after.",
  },
  ["Katerina the Cleaner"] = {
    "Hold her once the chaplains are handled.",
    "Cleanse Deadly Poison. Heal a garroted player above 90% to clear the bleed.",
    "Control or interrupt the two chaplains first.",
  },
  ["Blazeroar"] = {
    "At 30% she becomes a dragon: face her away and save a defensive.",
    "Heal the ticking party damage; fear protection helps.",
    "Draw her out of Flamestrike with a pillar if melee can't stay on her.",
  },
  ["The Questioner"] = {
    "Hold him; Rend bleeds you.",
    "Keep healing the tank through Rend.",
    "Stop Drain Life with an interrupt or dispel.",
  },

  -- Blackmaw Hold (Forever)
  ["Impaan the Imprisoner"] = {
    "Pick up his imps with him.",
    "Steady healing; his Shadowbolts hit hard if not interrupted.",
    "Interrupt his Shadowbolt casts, whatever the spell is called.",
  },
  ["Bonesnout the Unbroken"] = {
    "Trample and Stomp stun you; stay high.",
    "Heal the stunned tank. Stay out of melee.",
    "Kill the four Legashi Ritualists first. Ranged stay out of melee.",
  },
  ["Moontouched Wanderer"] = {
    "Hold it facing away; call out the enrage so someone stuns it.",
    "Dispel Moonfire from whoever it hits; heal the tank harder during its enrage.",
    "Stun it when it enrages. Hunter: Tranquilizing Shot works too.",
  },
  ["Withermaw"] = {
    "Pull it into a cleared part of the grotto. Use a defensive when Maul lands.",
    "Intimidating Roar can fear you: Fear Ward, Will of the Forsaken or a Tremor Totem keeps you healing.",
    "Fight in a cleared part of the grotto. Tremor Totem or Fear Ward on the healer keeps the heals coming.",
  },
  ["Tunnelweb Matriarch"] = {
    "Pick it up the moment it leaves stealth, before it reaches a caster.",
    "Cleanse poisoned players and dispel roots.",
    "Watch for it while clearing; it hides in stealth. Wait for the tank once it shows.",
  },
  ["Elder Shaman Bloodmane"] = {
    "Pick up both Feral Spirits before area damage starts.",
    "Spread out against Chain Lightning.",
    "Interrupt Chain Lightning. Wait for the tank on the spirits.",
  },
  ["Blackmaw Behemoth"] = {
    "Pick up both Clawbert and the Behemoth.",
    "Heal through the whirlwind and roars.",
    "Focus Clawbert first. Interrupt the roar; leave melee during Whirlwind.",
  },
  ["Unbound Spirit"] = {
    "Pick up enemies attacking Bramblesnap.",
    "Heal the party through the Fire Nova pulses.",
    "Attack the totem Bramblesnap channels on, then the Spirit. Interrupt Fireball.",
  },
  ["Varrox Bleakhoof"] = {
    "Tank him near the room edge, with room for a targeted player.",
    "Move clear when someone is targeted.",
    "If targeted, run away from the group. Rotate interrupts on fear and Shadow Bolt Volley.",
  },
  ["Gortek the Apprentice"] = {
    "Clear nearby packs first. His Earth Shock hits you and can stop a cast: keep a defensive for low health.",
    "He is a caster: heal the tank through Earth Shock and any Lightning Bolt that gets through.",
    "Interrupt every Lightning Bolt and burn him; casters die fast.",
  },
  ["Mopes"] = {
    "Pull the imp away from other packs; it casts, so line of sight pulls it to you.",
    "Its Shadow Bolt hurts whoever it targets: watch the whole party, not just the tank.",
    "Interrupt Shadow Bolt and burn it; imps have little health.",
  },

  -- The Shaper's Terrace (Forever)
  ["Titanosaur"] = {
    "Hold it with its tail away from the group; it fears.",
    "Fear Ward or Tremor Totem helps.",
    "Fight from the sides, clear of the tail.",
  },
  ["Ravasaur Hunters"] = {
    "Hold the raptor the group kills.",
    "Heal the tank and anyone the free raptor jumps.",
    "Control one raptor with Hibernate, Freezing Trap or roots; keep area damage off it.",
  },
  ["Thunderhoof"] = {
    "Pull it away from the patrols so no extra pack joins.",
    "Stay out of Thunderclap range; heal melee caught in it.",
    "Interrupt the lightning cast. Ranged stay out of melee range for Thunderclap.",
  },
  ["Venomridge"] = {
    "Hold it near the tar pools but out of them.",
    "Cleanse poison across the group.",
    "Stay out of melee when you can; Stomp hits there.",
  },
  ["Direhorn Matriarch"] = {
    "Save a defensive as Puncture builds.",
    "Heal through the stacking bleed.",
    "Fight to the side, clear of her tail and charge.",
  },
  ["King Op"] = {
    "Clear the packs around him first, then build a solid lead on threat before anyone opens.",
    "A plain melee rare: keep heals on the tank and drink before the pull.",
    "Wait for the tank to build threat before attacking; he turns on anyone who pulls him early.",
  },
  ["Cinder"] = {
    "Face the boss away from the group.",
    "When Conflagration disables the tank, heal Cinder's next target.",
    "Clear the fire elementals before the panel.",
  },
  ["Snowtalon"] = {
    "Move the fight away from the large blue crystals.",
    "Cover rooted melee; stay away from the crystals so they can't silence you.",
    "Ranged stay back from Frost Nova and Howling Blast.",
  },
  ["Bolt"] = {
    "Hold it in the open, well away from the other panels.",
    "Chain Lightning jumps: spread out and top up everyone after each jump.",
    "Spread out. Nature spells may do nothing: switch to another school if your numbers stop.",
  },
  ["Vitrix"] = {
    "Hold it still where you pulled it so ranged can stay out of its Poison Shock pulse.",
    "Stay beyond the Poison Shock pulse and heal melee who take it.",
    "Stun Vitrix when you can to cut its damage. Ranged stay outside the pulse.",
  },
  ["Nanaya"] = {
    "Expect a new element each quarter of her health; save mitigation.",
    "Save healing cooldowns for the later phases; each new element hits harder.",
    "Save damage cooldowns for the later phases, after each element shift.",
  },
}

-- Copy each plan onto its boss rows (both routes). Quests.lua's addBossRows carries it to the step.
for _, faction in ipairs({ "ALLIANCE", "HORDE" }) do
  local route = LevelingCodexQuests and LevelingCodexQuests[faction]
  for _, section in ipairs(route and route.sections or {}) do
    for _, boss in ipairs(section.bosses or {}) do
      local r = roles[boss.name]
      if r and not boss.roles then boss.roles = { tank = r[1], heal = r[2], dps = r[3] } end
    end
  end
end
