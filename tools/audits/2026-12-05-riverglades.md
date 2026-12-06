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

## Farholde leftovers in the Sunnyglade chapter (2026-12-05, later)

Michael (Alliance, 43) had Foal Play, Freshwater Fiends, Stun 'Em and Stick 'Em and Gnoll
Infestation unfinished in his log while following "Sunnyglade and the Twilight's Shroud" (40-46).
All four live in the Farholde chapter (36-41, alternate), which the Sunnyglade chapter never looked
back at. Added to the Sunnyglade chapter as `B.optional` steps (shown only while the quest is in the
log), at places it already passes, so no extra trips:

| Quest | Where in the Sunnyglade chapter | Spot |
|---|---|---|
| Foal Play (94615) clues + turn-in | end of the Ghostmaw river leg, Wheeler's Grange, before the keep | Zygor 54.31, 77.90; Benjy 54.8, 73.0 |
| Stun 'Em and Stick 'Em (95156) hay | same stop | Zygor Hay Bale 54.85, 75.86 |
| Freshwater Fiends (94614) | same stop, river just south-west of the grange | 49.6, 78.8 (the Farholde chapter's murloc spot) |
| Stun 'Em and Stick 'Em turn-in | Farholde Keep, with Kaijo's bounty at Ember | 66.0, 79.6 |
| Gnoll Infestation (94678) | after Gelinda's quests (29.6, 71.4), Bristle Hills 13% west; turn-in at Dalton on the way out | 17.4, 71.8; Dalton 39.4, 74.6 |

Follow-ups (Coyote Huntin', Wheeler's Fleeing Steeds, Southern Watch Gnoll Report) are not added: a
character this late has outgrown them.

Data fix: 95156 is "Stun 'Em and Stick 'Em" in Michael's quest log (Zygor 1.6.37790 still says
"Stuff 'Em"), and its one objective is "Bundle of Hay: 0/3" (Zygor: click Hay Bale, collect 3
Bundle of Hay 268536). The Codex said "Destroy the Harvest Sentries". Scenario
`questRivergladesLeftovers`.

To check in game: whether a Bundle of Hay must then be used on something ("Stick 'Em") before Ember
takes it; the log shows only the one objective.

## Why the guide left the Farholde chapter (2026-12-05, later)

Michael reached 43 in the Swamp of Sorrows, entered the Riverglades at 43 and started the Farholde
chapter (36-41) from the top. At the next login the guide was on the Sunnyglade chapter (40-46). With a
saved place the chapter holds (scenario `questRivergladesStayOnChapter`); without one (Forever does
not always load SavedVariables back) Quests.lua `chooseSection` only considered chapters that fit your
level, so an outleveled alternate never won, whatever your log held. Now a chapter with quests in your
log counts up to three levels past its range, a chapter that fits your level wins a tie, and optional
rows for a quest their chapter never picks up (`row.away`: the leftovers above, carried hand-ins) no
longer make that chapter "active" for login and zone catch-up (`chooseSection`, `activeStep` with a
map, `containingSection`). Scenario `questRivergladesStayNoSave`.

## It still switched mid-session (2026-12-06)

Michael (44) had done most of the Sunnyglade chapter on 12-04, went back to start Farholde from the
top, and on 12-06 at 00:10 UTC, two minutes after handing Freshwater Fiends and Foal Play to Benjy, the
guide moved to the Sunnyglade chapter's leftover "Turn in Stun 'Em and Stick 'Em" (his saved
questPlace said exactly that). His log held quests of both chapters (The Western Front, Saving Marshal
Ryan, A Small Favor from Sunnyglade). Cause: `resumeLocal` on a map change (leaving the zone's map and
coming back, or the client naming a neighbour map at the edge) runs `activeStep(nil, map)`, which adds
8 for a chapter that fits your level and only 1 for the chapter you follow, then `followFrom` that row.
Now, while the chapter you follow is in this zone and `hasSectionWork(selected, map)`, a map change
never moves you to another chapter of the zone. Scenarios `questRivergladesBothChapters`,
`questRivergladesBothChaptersStarted`, `questRivergladesBothChaptersTurnin` (his log and done list from
the SavedVariables journal).

## Gelinda on the Farholde chapter (2026-12-06)

Michael (44, Farholde chapter, gnolls in progress) stood at Gelinda Coppergleam's camp (30.2, 69.1) and
asked whether Clear 'em Out (95792) and Proof of Profit (95934) are in the guide. They were, but only in
the Sunnyglade chapter (40-46; Zygor has them in its 44-46 chapter). The Farholde chapter passes her camp
on the way back east from the Bristle Hills gnolls to Captain Dalton, so it now carries the same six
steps right after Snargl, gated by a new step field `minLevel = 41` (Quests.lua `gated`: filtered below
it, `Q.reason` says why; `questroute.py` accepts the field and leaves such steps out of a chapter's
simulation when `minLevel` is above the chapter's first level). Once done there, the Sunnyglade chapter's
copies count as done. Scenarios `questRivergladesGelinda` (44: pending, after the gnolls) and
`questRivergladesGelindaLow` (38: filtered).
