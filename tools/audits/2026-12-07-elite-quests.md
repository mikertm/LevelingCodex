# Elite quest flags, 2026-12-07

Michael: many Riverglades elite quests weren't labelled (e.g. King of the Wild Plains).

## Why they showed no label
- The Horde Riverglades file only said "X is elite" in `note()` text, which players never see; no `B.elite` flags.
- The Alliance King of the Wild Plains was flagged, but its kill step loots Ombassa's Hide, so the chip read "Collect"
  and nothing on the step said elite after the pickup question. Now an elite quest's complete step is a red
  "Elite" chip (QuestMap.lua `questStepKind`) and accept/complete text ends with "Elite: <name>..." (Quests.lua `Q.text`).

## Source
Wowhead Forever's quest listings (`/forever/quests=0.16591` for the Riverglades, and the two continent lists, capped
at 1000 each) carry `"type":1` for Elite/Group quests (81 dungeon, 62 raid, 41 PvP). Wowhead then answered 405,
so classic zones beyond those lists were not checked.

## Riverglades (all 24 type-1 quests; 175 in the zone)
Already flagged: 94679, 95986, 95562, 95991, 95120. Added:
- Alliance: 94890 Bring Me His Head (Overlord Kilgar), 95912 WANTED: Blademaster Kaijo.
- Horde: 94533 Snargl, 96105 Ombassa, 95992 Ghostmaw, 95427 Chogg'Zac, 95433 Executioner Morg, 94768 Overlord Kilgar,
  95882 Scoutmaster Vargas, Bloodmaster's Ring 94670/94739/94962/94964/94965/95063 (the ring foes).
- Not flagged: 94926 Drop the Hammer and 95935/95936 Hail the Dragonslayer start from an elite's drop (Komuk,
  Scaldaron); the optional collect step before them already says elite. 96085 Upstream Contamination isn't on the route.

## Other Forever quests (type 1, on the route)
91775 Nimsy, 91777 Geosculptor Yip and Mother Fang, 98403 Xethorr, 98293 Dragonmaw (like 98291), 98216 Goaz Warder,
99258 Nascent Pylon Protector, 91794 Felguard Sentinels, 92706 Bruuz, 97003 Chol'aruk, 92878 Namida Grimtotem,
96261 Broodmother Valraxx, 97985 Stormheart, 95885 the Offering Stone spirit, 97250 Encroaching Soldiers, 99156 Riptear.
Side-guide quests (95284, 86814) are left: side sections ignore `elite`.

## Classic quests (second pass, same day)
Michael asked for the classic quests Wowhead types as Elite to be audited. Sources: Wowhead Classic quest pages
(objective summary and player comments) for the first 32, ForeverDB quest pages for the rest, then a zone-by-zone
sweep of Wowhead Forever's quest lists (all Eastern Kingdoms and Kalimdor zones) for elite quests the capped lists missed.
A quest is flagged only when its own objective means fighting an elite.

Flagged (35): 248 Stonewatch Tower orcs, 540 the ogre by the Worn Leather Book (level 40 elite), 541 and 547 Dun Garok
(30+ elites), 543 Grel'borg the Miser, 611 Gazban and the elite murlocs, 631 the Dark Iron saboteurs (elite),
639 Syndicate in Stromgarde, 679 Boulderfist ogres in Stromgarde, 969 Frostmaul giants (shards between their patrols),
1151 Rok'Alim the Pounder, 1173 Overlord Mok'Morokk, 3062 Edana Hatetalon, 3127 Land Walkers and Cliff Giants (48-50 elite),
3181 Margol the Rager (48 elite), 3452 Twilight cultists of Firewatch Ridge, 3463 Dark Iron guards at the towers,
3566 Lathoric the Black and Obsidion, 5054 Ursius, 5055 Brumeran, 5056 Shy-Rotam, 5088 Arikara, 5156 Entropic Beasts and
Horrors, 6025 Hearthglen, 6283 Bloodfury Ripper, 7845/7849/7850/7862 Jintha'Alor, 8554 Negolash, 5151 the Enraged Panther,
6284 Besseleth, 7816 Gammerita, 91752 Shinyfinder Narf, 95999 Incinerator Gar'im.

Left unflagged (typed Elite, but no elite to fight, per comments/objectives): 629 The Vile Reef and 705 Pearl Diving
(shards/pearls taken without a fight), 695 (talk), 1090 (waves of normal mobs), 1100, 1448, 2935, 4787, 6182-6185, 8308
(read/talk/deliver), 1166 and 1172 (comments: no elites), 1424 (mobs labelled elite are soloable fish), 1488 (Jugkar
isn't elite), 2944 (a photo, no kill), 3182/3201/7847 (hand-ins after the elite kill), 3372, 5098, 5153, 5168, 8304
(no elite objective), 96876 (starts from an item; nothing to fight). Quests only in dungeon/side guides are left: side
sections ignore `elite`.

Note: q() rebuilds a quest table, so a flag must follow the LAST q() of that quest in load order (543 is defined again
in QuestData4050.lua, 6284 in QuestHorde22to30.lua).

## To check in game
- The ring fights: are they solo fights? If so, drop their flags.
- 97250 and 95885: whether the soldiers / the spirit are really elite.
