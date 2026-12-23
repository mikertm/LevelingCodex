# Navigation and flight paths audit, 2026-12-23

Asked for by the owner. Covers the arrow, trip planner, flight path data, learned flights, boats, zeppelins and roads for both factions, all levels. The 50-60 routes were audited separately.

## How it was checked

- Every flight point, link, boat and road entry read and compared for both factions.
- The planner was driven in the mock client over the route's own cross-map trips (886 Alliance, 982 Horde) and 700 random cross-map trips per faction, following each instruction until arrival. All of it is the test client: nothing here was walked in game.
- Seven new scenarios (`-k quests-nav`). Each fails on c7aad32 and passes now.

## Fixed

| Problem | Fix |
|---|---|
| A flight path learned after a flight map was read stayed "not reachable" from that flight master | `openedSince` / `Q.flightOpen` |
| The druid flight masters in Nighthaven were offered to everyone | `Q.DRUID_FLIERS`: druids only, as a start |
| Nearest flight master lost to a shortcut or ship | `Q.pointedLeg` comes first; ends once you change continent |
| An unlearned Fly step finished on entering town | stays pending until learned |
| Trips across the sea used the first dock listed, on foot | `boatPlan` times every ride, with a flight or the road to its dock |
| Same-continent zeppelins and barges ignored | `Q.boatLeg` compares them with riding and flying |
| Auto-fly missed the dock flight, and ignored side trips | `Q.atPlannedFlightMaster`, `Q.flightTarget` follow the arrow's leg |
| Hillsbrad to Alterac led back to the crossroads from the north | road flag `across` |
| Turned back for a flight after passing a gate (Timbermaw Hold) | no hub flight once the road was passed |
| Bunthen's druid flight and Scooty's transporter planned as ordinary rides | road flags `class`, `special` |
| Alliance roads missing out of EPL, Alterac, Blasted Lands, Tanaris, Un'Goro, Silithus, Winterspring, Felwood and Moonglade | added in `QuestData3040.lua` |
| Horde road missing from Moonglade to Winterspring | added in `QuestHorde5060.lua` |
| Tanaris to Un'Goro label had the wrong direction | relabelled |

## After the fixes

- Every simulated trip arrives, except those to or from Zephras Isle, which has no ride back by design.
- The few trips longer than the straight line are guesses about mountains or a long flight network, and were left alone.
- One planner call in the test client: 0.5 ms on the same continent (0.17 before), 0.9 ms across the sea (1.3 before). Answers are cached until you move 1% of a map.

## Unverified in game

Ride waits (150 s), flight speeds and the walk factor over a zone border (1.3) are estimates.
