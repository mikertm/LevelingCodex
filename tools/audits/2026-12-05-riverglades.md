# Riverglades guide audit, third pass (2026-12-05)

Michael found Apprentice Claire in the lower cave under Sunnyglade (fixed in 88620a5). This pass
looked for the same kind of trouble in both factions' Riverglades guides: NPCs or objectives
underground, inside buildings, on ship decks or in caves; wrong spots; givers; prerequisites.

## Method

- Every quest NPC the two routes name (about 90) against Wowhead's Forever spawn data (mapper
  coordinates, read in the browser) and the Zygor Forever 1.6.37551 guides' `goto` spots. All quest
  givers and finishers sit within 1% of both, apart from Clugfist (0.9%) and Innkeeper Toka (1.3%).
- Every Zygor step that says cave, hole, mine, tower, upstairs/downstairs, deck or underwater,
  matched to the Codex step for the same quest and objective.
- Objective spots against Zygor's, flagging anything 3% or more apart, then checked against
  forevertavern's Forever spawn points.
- Zygor's "turn in X, accept Y" pairs against the Codex order (Freshwater Fiends and Gnoll
  Infestation come earlier in the Codex; Polestar's route also takes Freshwater Fiends first, so kept).
- QuestieDB has no Forever-only quest records (95xxx), so prerequisites could not be checked
  mechanically beyond that.

## Changes (both factions unless noted)

| Quest | Before | After | Why |
|---|---|---|---|
| Saving Sunnyglade, Curious Trinkets, Scraps of Knowledge, Biting the Hand (A) | 45.5, 55.8 (south of Sunnyglade) | 47.8, 48.6 | The cultists hold the farm buildings: Zygor pins 46.5-49.2, 44.7-50.2; forevertavern Raider 46.1, 48.5, Shadowmancer 45.7, 47.8, Neophyte 50.3, 46.0 |
| Encroaching Twilight, Twilight Missives, Biting the Hand (H) | 39.5, 45.5 "camp below the ogre fortress", 43.3, 49.9, 42.0, 47.5 | 47.8, 48.6 / 46.5, 47.6 / 47.8, 48.9 | Same |
| The Purple Ones, Sickening Lights, Twilight No More! (H) | 45.5, 51.2, no way in | 48.4, 49.8 / 48.6, 49.6, path down the stairs at 49.9, 46.1 | The brutes, ritualists and circles are in the cave under Sunnyglade (the Alliance's Claire steps, Polestar's cave entrance 50.0, 46.0) |
| Clear 'em Out | 30.1, 72.9 "cave south of her camp" | 29.6, 71.4, path to the cave mouth 30.29, 69.49 | The cave opens right beside Gelinda |
| Proof of Profit (Cubic Draconia) | 30.1, 73.2 "search the hills" | 30.12, 73.33, path mouth then 29.36, 73.01 | Upstairs inside the cave (Zygor) |
| Scaldaron (optional) | no way in | path to the cave mouth | Spawns 30.4-31.4, 72-74, beside the draconia |
| Forlorn Pit: Ogre Miners (A 96015, H Rise Up!) | "the dig" | path to the mine entrance 27.52, 36.51, says it is a mine | Zygor: inside the mine, Leave the mine at 27.52, 36.51; Crag'rog spawns at its mouth |
| Twilight Thrall (A) | "use a conduit" | climb to the top of the tower | Zygor 26.55, 47.85 |
| Rescue the Scouts (A 94888) | 27.4, 38.8 | 28.5, 43.1, open the metal cages | Zygor |
| Coyote Huntin' (A, Sootfur) | 53.8, 86.2 "prowls" | 54.25, 85.82 "small cave" | Zygor: inside the small cave; Wowhead spawns 53.9-54.5, 84.3-86.0 |
| Dunston Willis chain (A) | 68.6, 12.6 | 68.74, 12.54, small cave at the north end of Bolder'ok | Zygor |
| WANTED: Trapclaw | 80.5, 53.7 / 79.5, 52.5 "shore" / "under the docks" | 84.4, 51.1, under water east of the port | Zygor underwater 84.37, 51.10 / 83.69, 51.31; forevertavern 84.9, 52.0 |
| Unchecked Expansion (Windstead) | straight north | path up the mountain at 81.35, 41.54 | Zygor's way over the mountain |
| Ship steps (Smuggler's Special, Smuggler's Bargain, See Ya Scallywags!, Admiral Lamora) | "board it", "stash nearby" | top deck for the captains and Lamora, middle deck for the charges, the chest on the bottom deck | Zygor |
| Biting the Hand (escort) | "follow Fuzzle" | Fuzzle turns on you with two friends at the stash | Zygor (kill Fuzzle objective, two allies spawn) |
| Fuzzle (H goto) | "hides in the brush" | caged at the south end of the farms, path up from 46.64, 53.66 | Zygor, Alliance text |
| Clugfist (H) | 64.2, 15.7 | 64.5, 14.8, inside his hall | Wowhead 64.4-64.6, 14.8; Zygor inside the building |
| Innkeeper Toka (H) | 58.4, 46.2 | 58.0, 45.1 | Wowhead 58, 45; Zygor 57.96, 45.08 |
| Jom-jom's Escape (H) | east of Gorgegut | in the cave east of Gorgegut | Zygor |

Nothing changed in quest order or gating. Coordinates that matched were left as they were.

## Check in game

- The arrow through the Sunnyglade stairs for the Horde Purple Ones / Sickening Lights / Chogg'Zac.
- Gelinda's cave: does the upstairs path at 29.4, 73.0 reach the Cubic Draconia?
- The Forlorn Pit entrance at 27.5, 36.5 for both factions' miner quests.
- Trapclaw's spot under water east of the port.

## Sunnyglade cave in one visit (2026-12-05, later)

Michael reported the Alliance guide sending him down to Apprentice Claire in the lower cave, then
straight back out to Fuzzle's cage (Biting the Hand), and down to Claire again after Fuzzle's
treasure. Now everything above ground comes first (Elbrim, Fuzzle, the cultist kills, Ghostmaw,
Fuzzle's treasure) and the cave is one visit: Claire's two pickups, the brutes, ritualists and
circles, both turn-ins, Cut Off the Heads, Chogg'Zac and An Unsettling Discovery. Prerequisites are
unchanged (Cut Off the Heads still follows both of Claire's quests; Biting the Hand's two parts keep
their order). `questloops.py` now reports Claire's pickups as "late" and a hub repeat: it measures
on the map, where Claire stands right under the farm; underground she is a long walk away, so these
two lines are expected.

The arrow: way-in points walked through are shared by every step that names them this session
(Quests.lua `pathPassed`), so after the stairs and the hole the next cave step no longer leads back
up to the stairs. A step's own progress and the shared points are forgotten 400 yd from all of the
path's points. Scenario `questClaireCaveOnce`.
