# Blasted Lands audit (2026-12-17)

Michael reported (screenshot at Bernie Heisten, 63.5, 17.0) that the guide sent him to an inn:
Nethergarde Keep has no inn. Checked every Blasted Lands step of both routes
(`stv-41` Nethergarde stop, `blasted-lands-47`, `blasted-51`, Horde `blasted-47`, `blasted-50`,
the Mazen's Behest hand-in in `QuestData3040.lua`) against the quest database (revision 0f7d8ad,
`questfacts.py quest/item`), QuestServiceData.lua and Zygor's Forever 1.6.37790 guide (comparison only).

All NPC and quest coordinates match the quest database. Text fixes (no data changes):

| Step | Before | After |
|---|---|---|
| Accept 87295 Deflective Surface (both routes) | "inside the keep's inn" | food and drink seller in the storeroom on the keep's north-west side |
| Turn in 87295 (47 alternate) | "Bernie is in the inn, and the flight master is on the wall" | north-west storeroom; flight master up on the platform in the south |
| Turn in 87295 (51) | "give Bernie his scales" | adds "in the north-west storeroom" |
| Accept 2783 Petty Squabbles | "in the Nethergarde courtyard" | at the top of the Nethergarde tower |
| Turn in 1364 Mazen's Behest | "inside the keep" | at the top of the Nethergarde tower |
| Learn the Nethergarde flight path | - | names Alexandra Constantine, up on the platform |
| 2603 Vulture's Vigor (47 alternate) | Spiteflayers at 60.0, 35.9 (level 52) | Black Slayers and Bonepickers (46-50) at 57.0, 35.8 |
| 2581 Snickerfang Jowls (47 alternate) | "just south of the camp" | "just south-west" (spawns at 46.5, 23.2) |

Gap found, not added yet: Forever's Alliance chain The Orphan 96797 (Orphan Matron Aria, Dalaran,
Alterac 21.62, 73.17) -> Into the Darkness 96798 (Lieutenant Connar, 66.07, 19.38) -> Escaping the
Shadows 96811 (escort Sergeant Danneth out of the Serpent's Coil mine, entrance 65.14, 32.82) ->
A Heavy Responsibility 96799 (Danneth, 65.22, 15.36) -> Thicker Than Water 96812 (back to Aria).
All level 54, min 45. Michael chose an opt-in side guide (QuestSpecialData.lua `the-orphan`, offered from the Hillsbrad ride of `hinterlands-48`). The route doesn't pass Dalaran between 45 and 51 (the Refuge Pointe to Aerie
Peak ride would grow from ~1,600 to ~5,200 yd), so it is waiting on Michael's choice.
