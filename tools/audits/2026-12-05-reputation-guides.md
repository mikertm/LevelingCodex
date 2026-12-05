# Reputation guides (2026-12-05)

Michael asked for reputation guides next (the Zygor gap list). Zygor's Forever build ships 15
reputation guides per faction (`Guides-Forever/Reputations/ZygorReputations*CLASSIC.lua`, build
1.6.37790). We used it only to see which factions it covers and in what order it works them; the
steps and wording in `QuestRepData.lua` are our own, and every quest, NPC and spot was checked
against the quest database cache (`tools/questfacts.py quest|npc`).

## Engine

- New step kind `rep`: `faction` (ID), `factionName`, `standing` (1 Hated .. 8 Exalted), optional
  `value` (reputation into that standing), `item`/`itemName`/`per = { count, rep }` for hand-ins.
  Done once `Q.standing` (C_Reputation.GetFactionDataByID, else GetFactionInfoByID, else the
  reputation list by name) reaches it. The step window lists standing, reputation to go and what
  your bags are worth (`Q.repLines`).
- `untilStanding`/`untilValue` on any step (with `faction`): skipped once the standing is reached.
- `repeatable = true`: QUEST_TURNED_IN doesn't mark the quest done, so the accept comes round
  again (Wintersaber, Zapped Giants). Repeatable quests have no QuestV2 row in the client data, so
  `questroute.py audit` accepts their IDs.
- Quests > Guides > Reputation lists them with your standing and the goal; Special no longer does.

## Guides (both factions unless noted)

| Guide | Faction ID | Notes |
|---|---|---|
| Timbermaw Hold | 576 | 8460 > 8462 > 8461 > 8465 > 8464; Unfriendly before the tunnel; kills to Revered; beads (21383, 5 = 50) to Exalted |
| Cenarion Circle | 609 | Twilight camps (11880/11881 spawns) to Honored; 8318; texts (20404, 10 = 250 via 8319) |
| Thorium Brotherhood | 59 | 7723, 7724, 7727, 7722, 7728, 7729 (objectives from the DB); trade goods to Friendly; Dark Iron Residue to Honored; Lokhtos after |
| Steamwheedle Cartel | 369 (Gadgetzan) | 7003, then repeatable 7725 (shrinker 18904); each turn-in counts for all four goblin towns |
| Bloodsail Buccaneers | 87 (and Booty Bay 21 to Hated) | warning note first; 1036 > 4621 |
| Ravenholdt | 349 | Syndicate kills to 11,999 Honored; Heavy Junkbox (16885, 5 = 75) |
| Argent Dawn | 529 | 5401 at Pureheart (WPL) / Garush (Tirisfal); Scourge kills to Honored; Scourgestones after |
| Gelkis / Magram Clan Centaur | 92 / 93 | Alliance 1382 / 1385, Horde 1368 / 1367; 1382's objective is Friendly with the Gelkis, so the quest is taken first |
| Wintersaber Trainers (Alliance) | 589 | repeatable 4970 to 1,500 Neutral, then 5201 + 5981 to Exalted |
| Capitals | 72, 47, 54, 69 / 76, 530, 81, 68 | four one-time cloth donations, then Runecloth (20 = 50) |

Left out: Hydraxian Waterlords (Molten Core only) and Brood of Nozdormu (Ahn'Qiraj raid only).

## To check in game

- Whether Forever's API answers `C_Reputation.GetFactionDataByID` or `GetFactionInfoByID`.
- Faction names (Gnomeregan Exiles may be "Gnomeregan"; the guides read by ID first).
- Repeatable turn-ins: that the game never flags them completed (the guide would stop looping).
- Values per hand-in (`per`) are Classic's; Forever may differ.
