# Step guide behavior audit, 2026-12-24

How the step guide picks, finishes, skips and resumes steps, and what its window and buttons do in odd
moments. The wording, order and navigation of the guides were audited separately the same day.

## Method

The addon was loaded in the test client and played by a script: take each step the guide shows, do it
(accept, finish the goal, hand in, arrive), and go on to the end.

- The whole main route 1-60: Alliance (Human) and Horde (Orc), plus a Human kept four levels behind.
- The same with a trip to another map and back every sixth step and a dungeon in and out in between.
- Flights over other zones, deaths and level-ups in the middle of goals (levels 1-40).
- By hand: skipped, abandoned, failed and out-of-order quests, Back and Next in every order, a full log.

## Fixed

| Situation | Before | Now |
|---|---|---|
| Next on a buy or collect step of a quest in the log (Needles 1218, Duskwood 174, Farholde 95988...) | Nothing happened; the route was stuck there | It counts as skipped |
| A short trip to another zone | 48 of roughly 1,400 trips and dungeon visits came back to another step or chapter; one ended the guide at level 30 | None did in the same playthroughs |
| A step skipped with Next, later | Back passed over it, though its tooltip said Back brings it back | Back stops there; "Do this step" takes the skip back |
| Looking at a finished step | Looked like the current step; only Next led back | A note says why, "Back to my step" returns, and the look ends once the route moves on |
| A failed quest | Shown as in progress, and its pickup could stay passed after abandoning it | A note says to abandon it, then its pickup returns |
| Three or more levels below a chapter | No hint | A note points to the guides that fit your level |
| Nothing left below 60 | "Open Quests to revisit a section" | Says where side chapters, dungeons and missed quests are |

## Checked and fine

- Both routes play from 1 to 60 without a stuck step once the first fix is in.
- Abandoning a quest brings its pickup back; handing in out of order returns to your step.
- Next on a goal passes that quest's hand-in too, and finishing the goal later brings the hand-in back.
- Dungeon entry and exit, death and level-ups never changed the step.
- 122 flights: one moved the step (Wetlands, a flight over the zone that lands where it began), left as is.

## Not checked

Everything here ran in the test client. How Forever reports a failed quest (`isComplete` -1 or
`C_QuestLog.IsFailed`) is an assumption from the Classic and retail clients.
