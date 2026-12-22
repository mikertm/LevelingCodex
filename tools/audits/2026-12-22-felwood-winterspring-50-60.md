# Felwood, Winterspring and the 50-60 chapters (2026-12-22)

Michael: "do an audit of the felwood guide quests, wintergrasp and the 50-60 guides for alliance first
and then horde after, look up resources etc to ensure accuracy" ("wintergrasp" read as Winterspring).
Builds on `2026-12-17-leveling-50-60.md` and `2026-12-19-azshara.md`; those findings are not repeated.

## Sources and method

- foreverdb.net quest pages for all 576 quests our 50-60 chapters or their zones name (read as normal
  pages). It marks what Forever players recorded ("seen by N") apart from Classic data. Every pickup
  and hand-in of both routes was compared with those pins.
- The quest database's Forever spawns (`questfacts.py npc|object`), clustered per objective, against
  each `complete` step's spot. foreverdb's "Objective area" values were used as support only: one
  polygon point each, sometimes on the wrong map.
- Reference guide B (Forever 1.6.37790), for order and quest IDs only.
- The client reference: every quest ID below is in `forever.json`.

Result: every pickup and hand-in matched player pins except roaming NPCs (Centaur Pariah, Herald
Moonstalker, Bluff Runner Windstrider, Curator Thorius, Harbinger Balthazad) and Mission Accomplished!.
What was wrong was mostly *where the targets are*, below.

## Both factions

- **Mission Accomplished! had the two factions' IDs swapped.** Forever: 5237 = Alliance (Commander
  Ashlam, hand-in seen by 6), 5238 = Horde (High Executor Derrington, seen by 10); guide B agrees. The
  cached quest database has them the other way round, so the step could never finish. Swapped, both
  IDs grouped in `Q.SAME_QUESTS`, portraits added by hand to `QuestNPCData.lua`. `questgaps.py` now
  lists their prerequisites as mismatches: that is the old database, not the route.
- 5087 Winterfall Runners: a group of three on the road from the Timbermaw exit past Donova toward
  Everlook (27.9,34.5 to 52.5,35.5; area confirmed by 4 players). The Alliance route sent you to 60,50,
  south of Everlook, where there are none. Now an on-the-way goal for the ride east and a real step on
  the way back.
- 4501 Beware of Pterrordax: split. Pterrordax by the north wall and south of the hive, Frenzied ones in
  the west (39,48; 33,38; 23,40; 23,60). The Alliance step stood at the hive for both.
- 8278 Noggle's Last Hope: pincers live in the middle (40,61; 49,61), flayers and rock stalkers in the
  south. Split; pincers come with Dredge Crushers. Log order is Flayer, Pincer, Fang.
- 3463 / 7728 Searing Gorge: arrow goes round all four towers; the tuyere (Steamsmiths, 39.9,50.1) and
  spyglass (Lookouts, four spots) are separate steps.
- 5542 / 5543 / 5544 (Tirion): no Plaguebats at the Alliance's 47.5,49.3. Points on the real clusters,
  Demon Dogs split into its three hound kinds.
- 92859: loop over chimaera (57.8,43.9; 62.7,44.9) and owl (57.9,35.5; 62.6,33.8) spots; 57,39 had neither.
- 5901 / 5903: loop over the five termite mounds. 5082: the northern camp (the only Den Watchers), then
  the road camp.

## Alliance

- 978 Moontouched Wildkin: feathers are objects on the ground (22 spots, mostly along the Donova to
  Everlook road), not owlbeast drops. Gathered on that ride instead of after it.
- 4512 ooze jars: used on the corpses (item 11912's jars); the "check in game" note is gone.
- Added 5245 Troubled Spirits of Kel'Theril (Jaron, seen by 16): four fragments at the lake beside the
  road at the start of `winterspring-55`, handed to Aurora Skycaller (46.5,16.1) next to Adon at 58.
- 8307 / 8313 Sandy Cookbook: Cooking 285 only (gated).

## Horde

- Added to Felwood (main and side route): 86577 A Sampling of Putrescence (Kelek, seen by 46), 86612
  Stag Lord's Bauble (Statue of Malorne to Winna, seen by 13).
- Added the north Winterspring camp to `silithus-58`: 97264 Shardtooth Pulling, 97403 Two-Headed
  Ravagers, 97404 Too Bad to Bear (58.3,12.8). Same mobs and ground as Chillwind Horns.
- Added 87492 Uncanny Crystal for players who reach Torwa with his ape pelts.
- 4145 Larion and Muigin: one step stood at the lashers; trappers and flayers grow elsewhere. Four parts.
- 6042: Monstrous Plaguebats are in the north (42,30 to 57,27), now after the Frenzied Plaguehounds.

## Looked at and left out

5246 Fragments of the Past (back to Azshara), 5249 / 5142 / 5601 (exclusive pairs), 6604 / 6605
(breadcrumbs the route is past), 4084 for the Alliance (1,500 yd extra), 8307 / 8313 for the Horde
(cooks only), 8466 / 8467 / 8469 / 5405 (repeatable or commission), corrupted plant and salve quests,
97235 (nobody has recorded its objective).

## Check in game

- Mission Accomplished! finishes for each faction.
- Kuroma and Kamuro: how tough they are, and whether both stand by the camp (one source, two players).
- The three Runners: the full length of their walk.
- 5245: whether each lake spot gives its own fragment.
- Hyjal 93407, 93547, 93127, 92329: Alliance only here and in guide B; foreverdb names no faction.
