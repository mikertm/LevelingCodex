# Gold farms audit (2026-12-04)

GoldFarmData.lua's 46 farms checked against the Forever quest database (QuestieDB `data/Forever`,
the same records `tools/questfacts.py` reads): each mob's level and spawn zone, each item's ID, which
mobs drop it in the farm's zone, and the Wowhead drop chances in QuestieDB's
`support/Forever/DropTables/classicItemDrops.lua` where it has them (Classic figures; the Forever logs
the guides quoted agree with them, e.g. Dunemaul mageweave about 3 kills in 4). Herb and vein skills
checked against ProfessionData.lua.

## Changes

| Farm | Was | Now | Why |
|---|---|---|---|
| Goretusks | 12-15, boar meat 0.45 | 12-17, 0.72 | Young 12-13, Goretusk 14-15, Great 16-17; meat 72-74% |
| Venture Co. (Barrens) | 13-15, linen 1.0 | 13-16, 0.7 | Mercenaries 15-16; linen 70-73% |
| Dalaran Protectors | 14-15, linen 0.73 | 14-16, 0.55 | Mages 15-16; linen 55% |
| Defias (Westfall) | Looters 14-17, linen 0.5 + wool 0.1 | Looters and Pillagers 13-15, linen 0.65, no wool | Looter 13-14, Pillager 14-15; neither drops wool; linen 64-66% |
| Blackrock orcs | - | note added | Sentries, scouts, shadowcasters, hunters, gladiators are elite (rank 1) |
| Bael'dun | 21-24, wool 0.62 | 21-26, 0.45 | Officers 26; wool 52% (excavators) to 32% (riflemen) |
| Durnholde Syndicate | 20-24, wool 0.55 | 20-22, 0.45 | Watchmen 20-21, rogues and mages 21-22; wool 41-47% |
| Wetlands raptors | Raptor Flesh 0.4 | removed | No Wetlands raptor drops Raptor Flesh (12184) |
| Stranglethorn raptors | - | new, 33-36, Raptor Flesh 0.4, Heavy Leather | Stranglethorn and Lashtail raptors drop it (no chance on record: the guides' 0.4 kept) |
| Nightbane | 25-30 | 26-30 | Worgen 26-27 is the lowest |
| Kurzen | 32-35 | 32-37 | Elites and witch doctors 36-37 |
| Sparkleshell | 34-35, meat 0.32 | 30-35, 0.3 | Tortoises 30-31, borers 32-33; meat 28-32% |
| Syndicate (Alterac) | 35-36 | 33-37 | Thieves 33-34, spies 35-36, sentries 36-37 |
| Mudrock turtles | 39-43, meat 0.41, clam 0.33 | 37-43, 0.34, 0.15 | Only Spikeshells (37-38) have Forever spawns on record; meat 34%; only Borers drop clams |
| Gordunni | 40-44, mageweave 0.7 | 40-47, 0.55 | Warlords 46-47; mageweave 50-55% |
| Cured Ham Steak | ID 8952 | 4599 | 8952 is Roasted Quail |
| Steeljaw | 42-45 | 42-43 | Steeljaw Snapper 42-43 |
| Dunemaul | 46-47, mageweave 0.95 | 45-48, 0.75 | Ogres 45-46, brutes and warlocks to 48; mageweave 73-76% |
| Surf Gliders | meat 0.39 | 0.41 | 41% |
| Legashi | 51-52, felcloth 0.03 | 51-53, 0.09 | Rogues and hellcallers 53; felcloth 9-10% |
| Jadefire | 52-54, felcloth 0.05 | 50-54, 0.075 | Felsworn and rogues 50-51; felcloth 7-8.5% |
| Tar Lurkers | 52-54 | 50-54 | Tar Beasts 50-51 |
| Scorpok | 50-53, pincer 0.4 | 50-51, 0.37 | Only Stingers (50-51) spawn there on record; pincer 37% |
| Winterspring owls | egg 0.4 | 0.48, Ironfeather ID 15420 | eggs 46-51% |
| Deadwind ogres | runecloth 0.45 | 0.75 | runecloth 76-78% |
| Twilight | 58-60, runecloth 0.45 | 57-60, 0.53 | Avengers 57-59; runecloth 52-56% |
| Sungrass loop | skill 210 | 230 | Sungrass needs 230 (210 is Purple Lotus) |

## Checked and right
Every other item ID; the exiles' charms, coal and elementals (34/12/11%, 39/13%, 32%); Elemental
Earth 9%; rocs' eggs 33%, wings 38%, plumes 5%; Hinterlands owlbeasts' eggs 48-54%, plumes 8%;
jaguar and wolf levels and drops; every vein and the other herb loops' skills.

## Still unverified
Kills and nodes an hour, coin per kill (a formula), Raptor Flesh, Living Essence, Ironfeather,
Enchanted Water, tails, shells and the leather a skin gives (no chances on record), the Barrens
fishing skill for Deviate Fish (25), and the Mudrock Borer, Scorpok Lasher spawns Forever may have
that the database lacks.
