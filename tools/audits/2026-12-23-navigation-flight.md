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

- Every simulated trip arrives, except those to or from Zephras Isle (the second pass below corrected this).
- The few trips longer than the straight line are guesses about mountains or a long flight network, and were left alone.
- One planner call in the test client: 0.5 ms on the same continent (0.17 before), 0.9 ms across the sea (1.3 before). Answers are cached until you move 1% of a map.

## Second pass, same day

The first pass's own assumptions checked against sources, and the arrow targets added today (farms, professions, raids, holidays, reputations) driven through the planner: about 5,500 trips to 1,369 Alliance and 1,487 Horde targets, with every flight and with none, plus the route's own trips again. All arrive, Zephras Isle included.

| Problem | Fix |
|---|---|
| The Deeprun Tram was missing: without the Ironforge flight the arrow went straight over the mountains, or to Thorium Point | tram roads (Stormwind 66.6, 34.7 / Ironforge 73.0, 50.2, 120 s), and the tram steps in the guides have their entrance as a spot |
| Walks between Elwynn's side, the Searing Gorge, Khaz Modan and Teldrassil were timed as straight lines | `detour` factors (3, 2.5 and 5) in every walking leg |
| Zephras Isle does have rides back: open to every race | skyboats Dalaran 12.8, 51.2 to 65.9, 83.5 and Mulgore 34.3, 26.1 to 57.9, 80.8; `boatPlan` starts a trip that needs two rides |
| No Teldrassil ferry | Auberdine 33.3, 39.8 to Rut'theran 54.8, 97.2 |
| Boat wait of 150 s was far too short | 265 s: 60 s at each dock, 75 to 120 s between them. The one-way ring Auberdine, Menethil, Southshore takes 415 s for two legs |
| Long flights timed as one straight line | `flownYards`: along the known links |
| On foot at 40+ the planner forgot your mount | the speed seen while mounted this session counts |
| With flight trips turned off, rides were still compared with flights the arrow wouldn't offer | walking only, then |

Flight speed held up: 17 published Classic flight times fit 16.7 s plus 24.4 yards a second (ours: 20 s and 25).

Sources: Wowhead's Classic travel guide (dock and ride times), warcraft.wiki.gg flight times, foreverwowmap.com/transport (dock spots), method.gg travel routes (the ring's order), izoate.com and dtgre.com (Zephras Isle). The Skyborne-only portal from Dalaran to Stormwind is left to the guide's step.

## Unverified in game

Forever's own ride times and tram wait, the detour factors and the walk factor over a zone border (1.3) are estimates.
