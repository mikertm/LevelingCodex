# Step guide wording and directions, 2026-12-24

Both factions, levels 1-60, plus the dungeon, class and special guides. The question for each step: does the
text alone tell you where to go, who to talk to and what to do there? Arrow and routing code was left alone.

## What was found and changed

- **5,605 of 10,017 pickup, hand-in and training steps only named the NPC.** `QuestWhereData.lua` now says
  where each one stands, by map and name. Phrases come from the spawn coordinates against the landmarks of
  each town (inn, bank, gates, flight master), read against the texts the routes already had.
- **Wrong directions**: about 40 texts gave a compass direction or landmark that did not fit the coordinates.
  Checked by comparing the direction in the text with the bearing from the step before (50 degrees or more off).
- **Long legs without a direction**: about 75 steps over 200 yd now start with one.
- **Objective spots off their targets**: 35 or so quests whose objective step sat 90 yd or more from the nearest
  clustered spawn got points in `HUNTS` (QuestClassData.lua); `false` as the objective index limits an entry to
  a step for the whole quest.
- **Order**: Badlands (Alliance, badlands-41): troggs, then Theldurin, then his rock elementals (53.9, 83.9),
  then Theldurin again. Riverglades (Alliance, riverglades-shroud): Ghostmaw on the ride south from Bolder'ok.
- **Facts**: Gadgetzan Water Survey is at the Sandsorrow Watch pool (the Alliance text said the Noxious Lair);
  Gorlash is a sea giant (a Horde text said crocolisk); the Alliance Dire Maul West guide names Prince
  Tortheldrin for The Madness Within; Miles Welsh is in the Pools of Vision; Gan'rul Bloodeye's Cleft of Shadow
  is described the same way everywhere.

## Method, to repeat it

1. Load both routes with `gamedata.load_lua_global(questroute.ROUTES, ...)`.
2. Convert each step's spot to world yards with `ns.questWorld` and print bearing and yards from the step before
   next to its text; read chapter by chapter.
3. Compare each `complete` step with the quest database spawns of its targets.
4. List `complete` texts that name no creature which drops or counts for the quest.

`tests/run.py` `quest_where_checks()` fails any step that again only names its NPC.

## Not settled

- 611 The Curse of the Tides: the altar's exact spot in the Vile Reef is not confirmed.
- NPC phrases are from coordinates, not from standing there: indoors (which floor, which room) is the likeliest
  thing to be off. Forever-only NPCs have fewer sources.
