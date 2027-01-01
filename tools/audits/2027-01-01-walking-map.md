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
