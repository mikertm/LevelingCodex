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
