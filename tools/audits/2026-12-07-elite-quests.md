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

## Classic quests Wowhead calls Elite that the route doesn't flag
About 65 (e.g. 540, 543, 611, 1166, 1173, 3181, 5054-5056, 6182-6185, 8304). Many are talk/delivery links of elite chains,
so each needs a look before flagging; not done here.

## To check in game
- The ring fights: are they solo fights? If so, drop their flags.
- 97250 and 95885: whether the soldiers / the spirit are really elite.
