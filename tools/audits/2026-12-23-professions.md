# Profession guides, both factions (2026-12-23)

Asked for by Michael: "do deep audits of the profession guides". All twelve guides, the Professions tab,
the crafting window guide, the trainer card and the disenchant table.

## Sources
- Game data 1.60.1.71619. Only the `professions` section of `tools/reference/forever.json` was updated here
  (the class part belongs to the talent audit; the whole file comes with the Game data PR).
- foreverdb.net profession and leveling pages, NPC pages for trainer spots, Blizzard's hotfix notes to 18 December.
- The quest database's service NPCs and herb/vein spawns (`tools/questfacts.py`).

## Changed
| Where | Before | After |
|---|---|---|
| Alchemy 265-300, alternative | 2 Sungrass, 2 Blindweed, 1 Crystal Vial | 1, 1 and 1; orange until 275, about 49 crafts |
| First rank and trainer recipes below 50 | Capital trainers only | Nearest trainer of your faction anywhere |
| Mining, Herbalism, Skinning, First Aid, Cooking, Fishing: trainer ranks | One or two named NPCs, or capitals | Nearest trainer of your faction |
| Blacksmithing, Tailoring, Enchanting, Leatherworking, Alchemy, Engineering: 50, 125 and 200 | A few city trainers | Every known trainer who teaches that rank |
| Ornate Thorium Handaxe | No spot | Magnus Frostwake, Western Plaguelands 68.1, 77.6 |
| Roast Raptor | Hammon Karwn, Nerrist only | Keena, Arathi Highlands 74.0, 32.8 |
| Gnome Engineering 16 / 90 | Read as skill 16 | Skill 1 of 75, bonus shown |
| Purple Lotus, Sungrass, Golden Sansam, Dreamfoil, Mountain Silversage | No Azshara | Azshara added (95-130 spawns for most) |
| Route rows | BUY / QUEST on known recipes | No tag once known |

Dalaran's trainers are marked Alliance only: the route data shows the town as hostile to the Horde, and
every Dalaran vendor recorded on foreverdb.net is an Alliance one.

## Checked and kept
Every step's recipe, colours, reagents and ranks match the newest data. The routes were compared with other
published routes and with every cheaper recipe in the same skill range; none was clearly better.

## Not settled
- Annora's spot comes from published guides, not player records. Pexmit is a rare spawn seen at six spots.
- Whether Patricia Egan and Jarael teach past Apprentice is unknown, so they are left out.
- Forever-only trainer spots come from player records. Check a few in game.
- The camping recipes (Incense Candle, Greenhouse) now give no skill points past the level that teaches them.

## Second pass (the same day)
Every alternative, note and source line naming a recipe was compared with the reference by script (all correct), and
the "where" line of every rank, step, part and rod was printed for both factions and read.

| Where | Change |
|---|---|
| Jase Farlane 1423 70.8, 48.2; Kor'gar 2548 77.6, 51.0; Pexmit 2482 58.6, 34.0; Annora 1418 65.3, 42.6 | Spots added, so the arrow leads there |
| Kaylaena Springwhisper 2482 60.2, 61.4 | Added to Expert and Artisan Engineering |
| Rogvar, Master Mycologist Shurome | Added to Expert Alchemy |
| Drakk Stonehand, Hahrana Ironhide | Added to Expert Leatherworking |
| Angus Hammerhand | Added to Journeyman Blacksmithing |
| Lawrence Schneider | Removed from Journeyman and Expert Tailoring: published guides list him as an Apprentice trainer only |
| `ns.PROF_JUNIORS` | 18 starting-area Mining, Herbalism and Skinning trainers, who stop at 75: first rank only |
| Place `level` | A trainer in a zone far above your level is passed over while another teaches the same |
| Thorium Widget to 300, Heavy Mithril Boots to 250 | The craft counts are now stated (about 60 for ten points, about 42 for four) |
| Unlearned guide | Closest trainer and Show the way |

Extra sources: rankedboost.com and warcrafttavern.com Forever trainer lists, conquestcapped.com (Enchanting).

## Third pass (the same day)
Every guide was run at every skill from 1 to 300 for four race and faction pairs (step, rank due, shopping list,
where to go). Craft counts in notes, camp reagents and beast levels were compared with the game reference and the
quest database's spawns.

| Where | Change |
|---|---|
| Bolt of Runecloth 205-210 | The rest of the route uses about 650 bolts (Belt 81, Gloves 64, Cuffs 180, Shoulders 322), not 300 |
| Thorium Tube 285-300, alternative | Thorium Shells: orange to 305, 15 crafts, 30 bars and 15 Dense Blasting Powder against 96 bars. Schematic 16051 drops from Mijan and the Vilebranch Aman'zasi Guards and trades on the Auction House |
| Level 300 blueprints | Alchemy Laboratory, Molten Foundry, Master Forge, Fishing Hut, Trapper's Workbench: drops recorded by players on foreverdb.net. Arcane Forge (Nanaya), Seed Hybridizer (Tendris Warpwood), Sewing Machine (Vectus), Anarchist's Workbench (Ezra Grimm), Expert Campfire (Slavecrusher Grox): wow-professions.com, wowforever.be and leprestore.com agree; foreverdb.net records the matching reagents for the first, third and fourth |
| Greenhouse | Reagents named (two herbs of skill 220 and 210) |
| Skinning | Loch Modan: Elder Mountain Boars and Black Bear Patriarchs (16-17) stand in the east; Elder Black Bears are 11-12. Rotting Orchard worgen are 28-30. Elder Rage Scars reach 49 (skill 245) |

Left out on purpose: Happy Camper, who sells thirteen blueprints for 15s outside Ironforge and Orgrimmar on some
sites. The wiki lists the vendor as PTR only, and the same blueprints cost up to 27g at auction, so they aren't on live realms.

Vein zones were left as they are. The quest database gives one list of shared node spots for most ores, so its
counts don't show which ore really appears there; the lists follow what players mined.

Still open: Annora and Pexmit in game, and what Patricia Egan and Jarael teach (foreverdb.net only records "Alchemy" for her).
