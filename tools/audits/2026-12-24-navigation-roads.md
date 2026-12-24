# Navigation: the roads between zones (2026-12-24)

Michael asked for a big push on navigation. The arrow had hand-written roads for zone pairs the route
uses, so any other trip without a flight pointed straight at the target.

## Method

The mock drives `Q.destination` from random spots and from every cross-map step pair of both routes,
teleporting to each waypoint until it arrives, with no flight paths and with all of them.

| Random same-continent zone pairs (3,186, Alliance) | before | after |
|---|---|---|
| Straight at a target over 1,200 yd away, no flight paths | 1,402 | 0 |
| The same with every flight path | 498 | 0 |

Horde: 4 left after the change. All 1,860 route trips and 5,556 trips to dungeon, farm, reputation, holiday
and profession spots arrive. Planning costs about 0.75 ms on one continent and 1.1 ms across the sea.

## Changes

- `QuestRoads.lua`: about 55 passes, both ends in map coordinates, and the shortest way over them.
- Walking legs in flight, boat, tram and Hearthstone comparisons are timed along those roads.
- Steps with a way in (about 74) skipped trip planning from anywhere on the continent; now only on their own map.
- Flight masters and docks in another zone are led to through the pass there.
- Eastern to Western Plaguelands: the waypoint was Tirion's hut (5.2, 36), now the bridge road (7.2, 60.9).
- THE WAY THERE in the step window.

## Not verified in game

- My own estimates: Redridge/Duskwood (Redridge 1.5, 90), Elwynn/Westfall, Elwynn/Redridge, Thousand Needles/Feralas,
  Alterac/Western Plaguelands, and the Riverglades, Shen'dralas and Hyjal passes, which come from the route's own steps.
- Times assume your run speed and straight stretches between passes; winding roads take longer.
- The locked gate between Loch Modan and the Searing Gorge is left out (it needs a key).
- Left as they are: Horde trips from northern Stranglethorn to Westfall go by Duskwood; the guide's own step swims the coast.
