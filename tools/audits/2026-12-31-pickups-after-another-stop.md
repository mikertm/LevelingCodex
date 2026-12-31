# Pickups hidden by another stop's quests (2026-12-31)

Michael: Torwa had two quests the guide never offered. His saved guide place showed 3764, 1047, 6761 and 3781
(ungoro-53's Darnassus stop, at the end of the chapter) turned in before the Un'Goro stop. `markPassed` in
Quests.lua then passed every earlier pickup of the chapter that no later quest needs: 87492 Uncanny Crystal.

- Fix: progress counts per visit (steps in a row on one map). A later visit's turned-in quests pass nothing in a
  visit you are still working in. It applies to every chapter of both factions. Scenario `questLaterStopDone`.
- 4301 The Mighty U'cha (Torwa, after 4289 through `ifDone`, not `chain`: a chain pulled a player on ungoro-49's bloodpetals back for 4289; level 55, minimum 50, 5,650 XP, Beastsmasher or Beastslayer) was left
  out before as a second crossing for one quest. Added to ungoro-53 and ungoro-54: taken with the ape pelts, hunted
  after the last refuge hand-ins (about 900 yd), handed in at Torwa (about 1,550 yd) beside the path to Tanaris.
  Source: foreverdb.net/quest/4301 (giver, pelt and hand-in confirmed by players). The ride out replaces
  the flight to Gadgetzan.

Check in game: the way into Fungal Rock (63.88,16.44 > 69.07,17.62) and U'cha's spot (68.1,13.5).
