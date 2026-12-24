# Step order, loops and steps that never finished, 2026-12-24

Both factions, every leveling chapter 1-60, the side chapters and the quests added in
`QuestExtras.lua`. Yards are straight-line savings, so real rides save more where a road bends.

## Steps that waited for the whole quest

A `complete` step without `objectiveIndex` is only done when the whole quest is ready. Where a later
step still worked on the same quest, the first one could not finish by itself. Fixed with
`objectivePart`, `sticky` or a collect step in: 56, 99050, 4763, 177 (Alliance starts and Duskwood), 784,
818, 826, 496, 501, 98093, 962 (Horde 1-30), 6161, 3881, 4864, 91794, and the class quests 28, 29, 272,
1712, 2478, 94466, 78261, 78676. The two rogue chains and the lockpicking step where the game shows
nothing until the end still say "Use Next". `quest_part_checks()` in tests/run.py now fails a new one.

## Alliance: moved

| Chapter | What | Yards |
|---|---|---|
| wetlands-early, wetlands | 275; 464 | small |
| ashenvale-early | 945 | 550 |
| ashenvale-late | 1011 | 1,550 |
| hillsbrad-32 | Hillsbrad loop; Arathi loop | 480; 1,100 |
| needles-33, theramore-33 | 1105; 1320 | 870; 380 |
| stv-30, stv-36 | hunts; raptors | 450; 290 |
| stv-41 | trunk 95322/95325; Bangalash's hand-in 208 | 550; 1,350 |
| feralas-44, ungoro-49 | loops | 270; 440 |
| riverglades-shroud | 96084's stream on the way to Farholde, not after it; Friz before Whizzbuzz | 1,600; 110 |

Also Elwynn, Teldrassil, Zephras Isle, Westfall and Lakeshire (small loops).

## Horde: moved

| Chapter | What | Yards |
|---|---|---|
| durotar | 96822 after Benedict; 97225 after Zalazane | 300; 300 |
| mulgore | 98424; 758 on the way back | 180; 300 |
| tirisfal | 427 before the Bareth escort | 540 |
| barrens | 97253; 95774; 5041 taken after 871 (its prerequisite) | 260-350; 340 |
| thousand-needles | Arnak and Lakota before the last notes | 270 |
| hillsbrad-30 | yeti cave flames before the Azurelode Mine | 430 |
| flats-33 | south, hive, north, camps | 280 |
| desolace-31, desolace-34 | Smeed, kodos and bones before Ghost Walker Post | 360-480 |
| stv-35 | Vile Reef before Zimmix; basilisks before the camps | 320; 270 |
| dustwallow-33, dustwallow-37 | 1177 on the way up | 370 |
| badlands-37, badlands-39 | troggs and buzzards before Kargath; 711 in before the Dustbowl | 615; 530 |
| stv-40 | Ziata'jai skulls after the east ruins | 150 |
| feralas-43 | Old Key on the way south; Isildien, then the Lower Wilds, then the yetis | 290; 640 |
| stv-44 | gorillas and Unbagwa from the trunk; naga beach before the Bloodsail ships; Maury and Jon-Jon first | 350+ |
| searing-45 | Cauldron, spiders, dig site, Lookouts, Slag Pit in one circle | 800 |
| tanaris-46 | ornaments, Dunemaul, lair, Thistleshrub | 650 |
| hinterlands-48 | Violet Tragan before Jintha'alor | 325 |
| ungoro-48 | north from the carcass, Torwa on the way back | 850 |
| winterspring-55 | owlbeasts before Everlook | 435 |
| riverglades-rogmar, riverglades-bolderok | carcass before the plains; Jom-jom on the way back | 300; 390 |

## Looked at and kept

- **Quest log cap** (all dungeons planned): stv-36 can't carry 574/329 longer; the Horde's felwood-53,
  ungoro-54 and Plaguelands chapters sit at exactly 20.
- **Terrain**: Jintha'alor's terraces, azshara-52's cliff top and foot, the Andorhal towers, swamp-45's cave.
- **The quest decides**: splintertree's moonwell, hillsbrad 499 then 501, Donova-Everlook-Donova (6603 opens
  5082), Dorn's Test of Faith (he teleports you), feralas' and hinterlands' OOX robots (random drop),
  desolace-34's first Thunder Axe visit (1480 is a drop), Khan Jehn at the end of desolace-gelkis.
- **An escort**: tanaris-46's ornaments (3161) would be shorter after Tooga, but you would lead the turtle past them.
- `questgaps.py` still lists 429 (wants 428) and the known 50-60 lines: 428 only sends you to Rane Yorick, and
  Erland's escort ends beside the same man.

## Method

`python3 tools/questorder.py FACTION RACES [CLASSES]` lists the moves that shorten a chapter; read each against
the texts, the map and the log cap, then `tools/questroute.py audit`. After route changes rerun questshop,
questmobs, questnpcs and questdanger: their files had not been rebuilt since the December quest additions, so
portraits and target buttons were missing for those quests.
