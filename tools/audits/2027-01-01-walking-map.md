# Walking map, 2027-01-01

Michael asked for navigation as accurate as the walking-path add-on he had installed. That add-on has no licence, so
nothing of it was copied: the idea (walkable ground from the client's map files, a line to follow) was rebuilt with
our own scripts (`tools/walkmap`) and our own pathfinder (`Walk.lua`).

## Checks
- Every step to the next step within 4,000 yd, both factions, a sample of 4 to 6 parts of 24 per continent: about 1,900
  pairs. Before the last fixes 10 of 340 Kalimdor pairs had no way; after them the only ones left are Archmage Xylem's
  tower (reached by teleporters), the ferry between Auberdine and Rut'theran Village (the boat planner leads there) and
  one Felwood cave (1448 at 49.8, 23.2). Those keep the older navigation.
- The walk is 1.0 times the straight line in the middle case and 1.7 times at the 90th percentile.
- Time: at most 3.7 ms in one frame while it searches, a first line after about a second, 0.02 ms a look while you walk.
  Memory: 13 MB packed, up to 15 MB more with tiles unpacked.

## Joined by hand or by rule
- Lifts and portals: `HAND` in mk.py. Gaps: floors with 20 or more creatures on them are joined to the main ground across
  a small gap (Bloodvenom Post, Jaedenar, Blackfathom's stairs, Aka'rai's cave).

## To check in the game
- Lift captions at the Undercity and Thunder Bluff, caves (Fargodeep, Jaedenar), Searing Gorge's ledges, Thorium Point,
  bridges, and that doors the map calls open are.

## Second audit, the same day
Michael asked for another audit and polish. Method: reread `Walk.lua`, then a simulated player who walks from step to step
along `W.follow`'s aim on the real map (slides along walls, rides lifts, knows whether it is under a roof), about 1,600
routes on foot and mounted. Before: 35 to 40 of 500 got stuck beside a corner. After: one of the last 1,640 was late; the others without an arrival
have no way on the map (the ferry, the cave below, the tower).

Found and fixed: a goal without a way was searched for every 1.5 s; the better early line was ignored; a lift's caption
vanished at the lift and the storey stayed the old one after the ride; the arrow turned to the next corner through a wall;
beside a door or stair it aimed through the wall; the wrong storey was never questioned; switching targets searched again.

Also: the way from Loch Modan to the Searing Gorge led through the locked gate of the Stonewrought Pass (still locked in
Forever: key from the Alliance quest chain, or Lockpicking 225; a ghost walks through). Xylem's tower leads to Sanath
Lim-yo (28.1, 50.1). The corpse run follows the line. The trip planner's estimates came out 1.10 times too short in the
middle case (180 trips, quarter to quarter 1.03 to 1.22, worst 2.3): a measured walk now replaces them.

Left: the Felwood cave (1448 at 49.8, 23.2), and a spot with several floors over each other when the client can't say
whether you are under a roof. To check in the game: everything above, and whether the gate's key counts as held.

## Third audit, the same day
Michael asked for another audit of the path finding. A fresh angle this time: every creature and object of the database
as a goal (78,600 places, not only the quest steps), and trips between random ones, 30 to 3,000 yards, on foot and
mounted, some with the walker knocked aside or dropped onto another floor every 10 seconds.

Found and fixed:
- With floors over each other, or next to a wall, the line could end up to 20 yards beside the one you look for. Eastern
  Kingdoms: 108 places more than 8 yards off, now 14; on the wrong floor 170, now 153 (mostly furniture and ledges).
- A goal on a ledge beside the line: the last yards weren't counted, and the arrow stayed on the line's end.
- "Can I walk straight to the next corner?" was answered yes when the way ended on the floor above or below. That made
  the walker circle below spiral stairs and platforms. The same look back at the line now finds the part of it you can
  walk to, also in front of a gap one yard wide and just behind a corner.
- Only one wrong floor was remembered: with three floors the search flipped between two of them.
- Two places the map has a hole in are joined: the shore of Lordamere Lake at Dalaran (both ends of the join fell on one
  floor) and the Felwood cave (1448 at 49.8, 23.2; by hand). The arrow leads straight across such a hole.

Tried and dropped: a new search after walking 15 yards with a wall between you and the line. It made no difference.

- In a winding tower the turns of the stair lie over each other: the arrow took the next turn for the one you were on and
  skipped ahead. A later piece of the line on another storey now counts as 3 yards further away.
- A wrong floor left out of the next search came back through the height hint of someone standing nearby (Undercity).

The simulated player was too coarse until here: it steered four times a second and, at a wall, jumped a whole step sideways.
It made up faults and hid others. Steering ten times a second and sliding along walls, three more came out:

- The arrow moved on to any later stretch of the line within a yard, three corners ahead in a stair in Teldrassil that winds
  within two yards. Only the very next stretch counts like that now.
- At the Dalaran shore the line comes back underneath itself 90 yards later, and the arrow jumped there. A later stretch now
  counts as 0.2 yards further away for every yard of the line it would skip (`SKIP`).
- Running against a wall never led to a new search, which asked for 40 yards walked. Two seconds of running on the spot do
  too now (`PUSH_TIME`), and when your floor and the line's differ, the line's is doubted first.

Final version: 540 quest trips all led to their goal or to the line's end beside it (two never arrived before), with less than
half the steps along walls; 240 random trips all arrived at 0.99 times the line; 220 trips with the player thrown aside every
10 seconds were level with the version before (three ran out of time, four before).

Left alone, because nobody walks there: the mountain over Ironforge and its airfield, Shatterspear Vale, the ridge camp
over the Burning Steppes, the harpy ledges of Durotar. Test tools: `ugap.py` (closed-off pieces with somebody in them),
`un.py` (the joins in a map).

## Arrow fix and performance audit, 2027-01-02

Report: at the Golakka Hot Springs (Un'Goro 31.7, 50.0, step at 51.9, 49.85) the step window's arrow did not follow the line.

Two causes, both reproduced in the test client:

- The arrow aimed at the very next corner. At a bend 2 yards away that was 60 degrees off where the line visibly goes. It now aims along the line, up to 22 yards on, as far as you can walk straight (`ahead`).
- While the way was being worked out (median 71 frames, up to 4 seconds on long trips) it pointed straight at the quest.

The minimap's rim arrow and the game's own waypoint arrow pointed straight at the step too: the first now sits where the line leaves the minimap, the second is off until nothing stands between.

| 30 random trips, test client | Before | After |
|---|---|---|
| 50-800 yd: first line (median) | 71 frames | 14 frames |
| 50-800 yd: whole search | 216 ms | 75 ms |
| 2,000-12,000 yd: first line | 116-162 frames | 38 frames |
| 2,000-12,000 yd: whole search | 1.2-1.6 s | 0.6 s |
| Longest slice in one frame | 12-15 ms | 4-7.6 ms |
| Garbage, long trip | 8.5-9.4 MB | 6.3 MB |
| 10-40 yd off a long line | the whole search again | 8-46 ms |

- Same answers: 220 random trips (60 of them with the finished code) gave the same line corner for corner with the old and the new search.
- 91 simulated walks by the arrow all arrived, in the same distance (43,779 yd against 43,918).
- The data: 66 ms to read at the start of the game, 12.8 MB kept as plain strings (the garbage collector does not walk through them). The graph of a continent (7-8 ms, 1.3-1.6 MB) is now unpacked behind the loading screen and its packed copy dropped.
- While walking, one look at the line costs about 0.1 ms.

Not measured: the game itself. `/codex perf` names "Walk.lua" if it ever shows in a slow frame.

## Dry ground (2027-01-02)

Michael, mounted in Darnassus: "is this right for the path? go through the water and swim instead of the path ona mount?"

- Swimming cost 1.6 times walking, true only on foot. Now 3 times, plus 16 yards at each edge of the water (getting off the mount and on again). With the 3 alone Darnassus still took short dips.
- Gates on a block's border used to span bank and water together, so a dry way could be forced through a wet gate: the two now get their own.
- 500 trips between quest spots of one zone: 19,800 yd swum before, 11,500 now, for 1.2% more distance; trips with over 15 yd of swimming 113 to 72. The rest are islands, spots in the water and lakes where going round costs more.
- The second line across the city joined the two ends of the portal to Rut'theran Village. Lines stop at a portal now, and the arrow stays on its near end (it turned to the far one 4 yards before).
- 81 simulated walks all arrived. Searches take as long as before (59 s against 66 s for the 500 trips); the data grew by 0.24 MB.
- On foot below level 40 the same way is used, so a low level walks round a little more than the clock would ask for.
