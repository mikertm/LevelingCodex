# Hunt hints (2026-12-05)

Michael (Alliance warrior, level 43) couldn't find Ghostmaw for WANTED: Ghostmaw (95991 Alliance,
95992 Horde). The Alliance step said "prowls the south edge of Sunnyglade" (47.2, 56.7).

## Ghostmaw
- conquestcapped "WoW Forever Ghostmaw": level 42 elite, spawns at the waterfall at about 63.4, 37.2
  (north of the river fork above Rog'mar), swims south-west past Rog'mar and Sunnyglade, follows the river
  south and turns back near Wheeler's Grange. Slow; about 3 min respawn at the waterfall (player report).
- Icy Veins (Riverglades rare pets): in the water from Wheeler's Grange (51.3, 75.3) to Rog'mar (63.5, 36.5),
  "patrols all through the middle river".
- Zygor Forever (Riverglades 38-40, Jumbo Crawfish step): avoid Ghostmaw, swims in the river; markers 42.5, 64.9,
  45.1, 68.8, 49.6, 67.9.
- QuestDangerData spawn clusters: 47.2, 56.7 and 53.7, 41.7.
- Change: `B.GHOSTMAW_RIVER` (QuestData3040.lua), down and back up the river, on both factions' step;
  objective label Ghostmaw's Fang (Michael's quest log); target button on the Alliance step.

## Engine
`Q.waypoint`: a `points` loop now starts at the point nearest you (it started at the first point), then
goes on in order. `nearest = true` steps are unchanged.

## The pass
Zygor's Forever 1-60 guides were scanned for single named kill targets with patrol paths, several spawn
markers or "walks around / flies around / swims / patrols" tips; each was compared with our step. Applied in
the `HUNTS` table at the end of QuestClassData.lua (both routes, by quest and objective index): points
(Zygor's spawn markers and path, thinned) and a short hint in our own words.

Quests: 932 Melenas, 2518 Sathrah, 98025 Jai'vhanel (hint only), 142 Defias Messenger, 104 Old Murk-Eye,
1009 Ruuzel, 126 Yowler, 1373 Ongeku, 193 Bhag'thera, 628 Elder Saltwater Crocolisk, 2781 Caliph
Scorpidsting, 197 Tethis, 208 King Bangalash (hint only: calls two panthers at half health), 88809/2 Lord
Sarthiss, 7731 Stinglasher (text replaced: mostly outside the hive, not in the tunnels), 7816 Gammerita,
1886 Astor Hadren (Silverpine road from the Sepulcher north), 1205 Deadmire, 1131 Steelsnap, 852 Hezrul,
895 Baron Longshore, 879/1 Kuz, 1068/1 XT:4, 1068/2 XT:9, 96130 Chakuyak, 527/4 Farmer Getz, 529/1
Verringtan, 567/2 Citizen Wilkes, 567/4 Farmer Kalaba, 498/2 Jailor Marlgen, 1365 Khan Dez'hepah,
503 Jailor Borhuin, 566 Baron Vardus (several spawn places up to the Strahnbrad cellar), 586 Ana'thek
(hint only), 8279/2 Twilight Keeper Exeter.

Left out: cave targets that already have a way in (Zzarc' Vul 181, Miner Hackett), group objectives
(Fardel Dabyrie's family 1164), and quests not on our route (Isha Awak 873, Twilight Prophet 8498, Zarrat
Wormwing 91883, the hunter epic 7636).

## Check in game
- Ghostmaw's river sweep: does the river really run 63, 37 -> 54, 42 -> 47, 57 -> 42.5, 65 -> 51, 75?
- Baron Vardus's spawn spots between the ruins and Strahnbrad.
- Alliance order: Ghostmaw moved from the Sunnyglade outside work to the ride south from Bolder'ok (after the cave, Kaijo and Dunston), where the river runs on the way to Farholde Keep (Michael: the old order sent him back up to the cave).
- Alliance order: Fuzzle's turn-in and treasure moved after the whole cave block (Michael was sent out of the cave to Fuzzle between Chogg'Zac and Claire's turn-in, then back in).
