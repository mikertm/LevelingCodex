# Alliance 48-55 chapters: Forever quests and loops (2026-12-13)

Michael asked for the same kind of pass as the Searing Gorge one on the chapters that follow it.
Sources: foreverdb.net quest pages (Forever givers, pins, prerequisites), the reference Forever guide on
the owner's PC (quest coverage and NPC names), QuestDangerData.lua (elite/rare ranks).

## Added

| Chapter | Quest | Where it sits |
|---|---|---|
| hinterlands-48 | 86615 Treaty Obligations (Tove Redstone 11.84,46.7; satchel 13.46,42.52) | with Fraggar's Wildhammer Keep work |
| hinterlands-48 | 86620 Fledgling Rescue (Talonaxe; eggs ~17.0,51.2) | east of Aerie Peak on the way out |
| ungoro-49 | 97530 Dunemaul Dues (Security Chief Bilgewhizzle 67.06,23.89; bangle from Dunemaul ogres ~40.4,54.8) | accepted with 8366; ogres moved to the southern loop (Gahz'ridian -> Dunemaul -> tunnels -> OOX) so it is handed in at the port with the pirate quests. 5863 is now accepted at Andi on the first Gadgetzan visit and handed in after the hearth. |
| ungoro-49 | 87494 Microcrystal Contamination (item 280459 from ravasaurs; Torwa) | withItem accept after the Lar'korwi glands, handed in with 4291 |
| ungoro-53 | 87492 Uncanny Crystal (Torwa; crystal 66.19,75.16) | with 4292 |
| blasted-lands-47, blasted-51 | 87295 Deflective Surface (Bernie Heisten 63.51,17.01; scales from Redstone Basilisks ~54.4,29.8) | along with 2601; handed in at Nethergarde before flying out |
| felwood-52 | 86577 A Sampling of Putrescence (Kelek Skykeeper 51.14,81.75; bears/wolves ~45.3,77.8) | along with 8460 Deadwood |
| felwood-52 | 86611 Stag Lord's Bauble (Statue of Malorne 42.10,47.28 underwater; Golhine the Hooded 61.93,24.54) | picked up between the oozes and Shatter Scar, handed in at Talonbranch |
| azshara-53 | 88821 Making Contact -> 88917 Slithering Looters -> 88884 Highborne Tablets (Saria Fairmoon 50.56,42.71) | between Kim'jael's visits; Eldarath order is now Some Rune/relics, runes, Sarthiss, Sesspira (key), hoard 41.0,50.57, Saria, three tablets (objectiveIndex 1-3), Saria, Kim'jael |

Elite check: Lady Sesspira is a rare (QuestDangerData), Warlord Krellian has no elite/rare record.
No new elite flags.

## Left out on purpose

- 88813 The Head of the Serpent (Krellian in the Temple of Zin-Malor) and 89037 Murloc Thieves: 88813 is
  given by Truesong only after 88809/88812, i.e. at the far west end of Azshara after the route has left the
  temple area; it leads into a dungeon chain (92345). Taking it would mean a full crossing back.
- 96797-96812 (The Orphan / Into the Darkness, Blasted Lands): starts at Orphan Matron Aria in Alterac.
- 97986 / 98109 / 97987 (Argent Arbiter chain, Plaguelands): needs 8152 Rapid Escape, which the route does not do.
- The classic quests earlier audits left out stay out (4289, 4301, 4284, pylons, 3790, 7735, 5882, 5245, 6186, 7261).

## NPC names

Only difference at 44+: the reference calls the 5904 hand-in object "Northridge Lumber Mill Crate"; our step
already says to click the crate and then the Termite Barrel, so it stays.

## Check in game

- The objective names: "Diplomatic Satchel", "6 Lost Gryphon Egg", "Brilliantly Polished Bangle",
  "10 Redstone Basilisk Scale", "8 Putrescent Bear Organs" / "10 Putrescent Wolf Organs",
  "Damaged Blue Crystal", "Staff of Archmage Selwyn", the three tablets.
- Whether Making Contact really needs Slay the Spitelash (QuestieDB says so, unconfirmed).
- Sesspira's key: the collect step finishes once Lady Sesspira's Key (238345) is in your bags.

## Un'Goro pass (same day, Michael: "audit the ungoro ones now")

ungoro-49:
- 4141 Muigin and Larion: objective moved from 67.6,32.6 (Lashers/Threshers, a ~2,100 yd round trip from
  the refuge) to the Bloodpetal Flayer cluster at 56.3,16.5 (quest database: 8 spawns, level 51-52;
  every Bloodpetal mob drops the petals per QuestMobData). Walk 21,546 -> 20,422 yd.
- 4292 The Bait for Lar'korwi (min 48) and 4289 The Apes of Un'Goro (min 47) are now accepted at Torwa
  after 4291 and carried to ungoro-53 (the reference guide does the same).

ungoro-53 (walk 14,909 -> 13,635 yd with the gorillas added):
- Order: refuge pickups, tar pits (46.6,17) before A-Me, gorilla pelts at 66.1,16.1 beside A-Me (all three
  gorilla kinds share that cluster), the optional Mithril Casing escort, the foodstuffs crate, Lar'korwi
  (79.9,49.9), Torwa (4292, 4289 in; 87492 crystal 203 yd west and back), hive, pterrordaxes,
  diemetradons, research crate, Krakle, Fire Plume Ridge, Ringo escort to the refuge.
- 1047 The New Frontier: giver is Herald Moonstalker (NPC 10878, quest database startedBy), who walks a loop;
  the step had "Darnassus notice" at 61.6,40.6. Now a `points` loop with nearest = true.
- Left out: 4301 The Mighty U'cha (needs 4289 turned in at Torwa first, then a second trip to the north-east
  cave), 4284 Crystals of Power and the pylons (quest log space, as decided 2026-11-10).
- Elites: none of Lar'korwi, U'cha or the gorillas has an elite/rare record in QuestDangerData.

Tanaris half of ungoro-49 (Michael asked about it from Marvon's step): checked loop by loop. Gadgetzan ->
Marvon -> Caliph -> Wastewander camps -> Steamwheedle Port -> Lost Rigger Cove -> Gahz'ridian -> Dunemaul
(moved here today) -> silithid tunnels -> OOX escort to the port -> hearth. The two port visits are forced (the
pirate quests are given there, the OOX escort ends there). Handing Gahz'ridian in to Marvon during the
southern loop instead of after the hearth was measured and costs ~280 yd more, so it stays. No elites
(Gor'marok, Caliph Scorpidsting, Andre Firebeard have no elite/rare record) and no NPC name differences.
