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

Dalaran's trainers are marked Alliance only: the route data shows the town as hostile to the Horde.

## Checked and kept
Every step's recipe, colours, reagents and ranks match the newest data. The routes were compared with other
published routes and with every cheaper recipe in the same skill range; none was clearly better.

## Not settled
- Annora, Jase Farlane, Pexmit and Kor'gar: no confirmed spot, so the guide names them without an arrow.
- Forever-only trainer spots come from player records. Check a few in game.
- The camping recipes (Incense Candle, Greenhouse) now give no skill points past the level that teaches them.
