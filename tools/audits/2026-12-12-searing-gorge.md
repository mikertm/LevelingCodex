# 2026-12-12: Searing Gorge (Alliance alternate `searing-gorge`, 45-50)

Reported by Michael (Silfer-Strife, warrior): the chapter zig-zagged, and What the Flux? (7722) was missing.

## Facts checked
- 7722 What the Flux?: Master Smith Burninate (38.8, 28.5) gives and takes it, no prerequisite, minimum level 45
  (foreverdb.net Forever pins, kovarel, wclbox). Objective Secret Plans: Fiery Flux at 40.5, 35.6, the table
  beside Overseer Maltorius (elite) in the Slag Pit's lowest chamber: flagged `elite(7722, "Overseer Maltorius")`
  in QuestData4050.lua (the alternate's steps) and QuestData5060.lua (the 50-51 chapter's steps).
- NPC 8479 is "Velarok Windblade" on Forever (Horde files, the 50-51 chapter, a reference guide); the alternate said Kalaran.
- Fire elementals (Hearts of Flame) spawn on the west and south-west plateaus (24-42, 34-78), not only east of the Cauldron.
- Slag Pit way in: the metal walkway at 49.3, 43.7, the cave mouth at 49.6, 45.5; Taskmasters and Slavers are on the floor and in the cave.

## Before -> after (step order)
Before: Cauldron floor (44.6, 35.5) -> Slag Pit (50.7, 35.7) -> Maltorius -> west rim golems (36.0, 45.3) -> east elementals
(54.5, 44.9) -> south ramp tools (41.2, 49.8) -> south-west spiders (27.3, 76.5) -> dig site -> escort -> Velarok -> Thorium Point.
About 4,850 yd walked (straight lines between step spots).

After: Thorium Point (+ 7722) -> Velarok (3441, accept 3442) -> west rim golems (33.0, 44.5) -> south-west spiders and
elementals (28.2, 64.8 / 30.5, 74.0) -> south Cauldron tools (40.1, 50.3) -> hand in 3442 at Velarok -> Cauldron floor
Taskmasters/Slavers (43.3, 33.4) -> Slag Pit Incendosaurs (path in) -> Maltorius + plans -> dig site -> escort -> Thorium Point.
About 4,370 yd, with one more quest. questloops.py's remaining "zig-zag" (Maltorius from the Velarok step) is the 2D map
measuring a cave under the Cauldron.

## To check in game
- That the plans table is reachable only past Maltorius (the step tells you to kill him first).
