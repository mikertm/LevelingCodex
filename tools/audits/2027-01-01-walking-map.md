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
