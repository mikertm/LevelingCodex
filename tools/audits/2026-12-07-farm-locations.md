# Gold farm guides and locations audit (2026-12-07)

Michael: "audit the guides and locations". Checked all 46 farms in GoldFarmData.lua and the
spawn spots tools/farmspots.py writes (GoldFarmSpots.lua) against the quest database Forever
NPC and object records (spawns, levels, rank). Method: per farm, every creature/object the
name patterns match, its levels, rank and spawn counts per zone; per-creature spawn ranges
(min/median/max x and y) against the farm's `where` text; farm `lo`-`hi` against the levels of
the normal-rank matched mobs that spawn in the farm's zones.

## Fixed

| Farm | Problem | Change |
|---|---|---|
| (tool) | Elites, rares and bosses were counted as farm spawns | farmspots.py skips any `rank` > 0 |
| angerfang | Forever's elite Dragonmaw Infiltrator/Soulbinder/Reclaimer (rank 1, 300 spawns at x 51-78) made the two busiest spots east of the camp | Now one spot at 47.5, 46.6 (Angerfang Encampment, 94 spawns) |
| surf-gliders, twilight, kurzen | Elite Giant Surf Gliders, Twilight Prophet/Marauder, the rare Lord Everun counted | Left out by the rank rule (spots barely move) |
| jaguars | Name says panthers; only Swamp Jaguar (36-37) matched | Pattern adds Shadow Panther (39-40, 12 spawns); levels now 36-40 as listed |
| venture-barrens | lo-hi 13-16, mobs 13-18 (Overseer) | 13-18 |
| blackrock-redridge | hi 25, grunts and outrunners stop at 21 | 19-21 |
| syndicate-alterac | 33-37, mobs 32-39 | 32-39; where: "Strahnbrad and the northern hills" (Sentries x 46-60 y 16-36, Assassins x 37-42 y 14-23; no Syndicate at the Ruins of Alterac) |
| mudrock | 37-43 and clams: only Mudrock Spikeshell (37-38) spawns (Tortoise, Burrower, Borer, Snapjaw have no spawns in Forever or Classic data), and Spikeshells don't drop Big-mouth Clam | 37-38, clam drop removed, note says so; where "north of Theramore" (spawns y 5-42, Theramore 66, 49) |
| rock-elementals | where "around Angor Fortress"; spawns are west (Lesser, ~19, 43) and south (Rock, ~41, 78) | where: "The western hills (Lesser) and the south of the zone" |
| gordunni | where named the Ruins of Ravenwind; spawns are Gordunni Outpost (~75, 30) and south Feralas (~60, 68) | where: "Gordunni Outpost and the ogre ruins of south Feralas" |
| howlers | where "south-east of Camp Mojache"; spots around Mojache and in the west (28.9, 48) | where: "The plains around Camp Mojache and in the west" |
| rocs | where "north of Gadgetzan"; spawns are west/south-west (y 25-54) | "west and south of Gadgetzan" |
| tar-lurkers | where named the Slithering Scar (south); every spot is the northern tar pits | "The Lakkari Tar Pits, north Un'Goro" |
| deadwind-ogres | "by the Blasted Lands border": Deadwind Pass doesn't border it | "by the Swamp of Sorrows border" |
| durnholde | "east of Tarren Mill" | "south-east of Tarren Mill" |
| herb-fadeleaf | where named Witherbark hills (Arathi/Hinterlands), not in its zones | "The Shifting Mire and the Stranglethorn jungle" |

## Checked, fine

Goretusk, Dalaran, Defias, Bael'dun (Alliance-friendly, Horde farm), Nightbane, Kurzen, STV
raptors and Venture Co., Sparkleshell, the three Arathi exiles, Steeljaw, Hinterlands owlbeasts
(west to east Vicious, Primitive, Savage confirmed), Dunemaul, Legashi, Jadefire, Scorpok,
Winterspring owlbeasts, Twilight, every mining and herb loop, Deviate Fish (Lushwater, Stagnant
and Forgotten pools). Shared patterns (Syndicate, Venture Co.) are kept apart by zone and level.

## Not checked here

Drop rates and item IDs (audited 2026-12-04 and 2026-12-06). Faction hostility: the database's
`friendlyToFaction` marks hostile beasts as "AH", so it can't be trusted for this.
