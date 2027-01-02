# Gear scoring against two other add-ons, every spec (2027-01-02)

Asked: are all classes and specs getting the right profile and the right upgrades? Compared with the
weights two installed gear add-ons use (read only: no code, list or weight of theirs was copied; both
licences forbid it). Every number below comes from our own sources.

## Method
- 28 class and spec pairs at level 15, 25, 35, 45, 55 and 60: weights side by side, then the best
  catalog item per slot under each system, and how much our pick loses when the others score it.
- Profile choice: every path's own points, level 10 to 60, with that path or the guide chosen.

## Result
Our picks lose about 0-5% under the better matching of the other two for most specs and levels. The
two disagree with each other as much or more. The differences that were ours to fix:

| What | Before | Now | Why |
|---|---|---|---|
| Arcane mage | Spirit and Int about as good as spell power | spell power first; Int 0.6 (+40% with Arcane Blast); Spirit .45 and mp5 .7 below 60 | published weights already count mana, the leveling extras counted it again |
| Arcane school split | .6 Arcane / .4 Fire | .85 / .15 | the path casts Arcane Blast and Missiles; Fire Blast is the rest |
| Destruction split | .8 Shadow / .2 Fire | .6 / .4, then .3 / .7 with Incinerate | rotation: Immolate, Conflagrate, Incinerate |
| Caster haste | 1.5 x crit | 1 where crits do double damage, .8 Fire, 1.2 Arcane, .5 Shadow, Affliction and Holy paladin | damage over time gains little; a crit that doubles equals a cast |
| Crit, hit | 30% off everywhere | casters and healers none, physical 15%, tanks 30% | `levelShare` already scales them; the cut came twice |
| Holy paladin | crit 17, Int 1.5 | 25, 1.8 | Illumination; published 26.7 and 2.8 |
| Stamina, Arms, Fury, Retribution, Enhancement below 60 | .5 | .8 | they take every hit while questing |

## Profile choice
- Holy priest at 19-38 got Shadow or Discipline gear while following the Holy path, Restoration shaman
  at 20 got Elemental: their paths spend early points in those trees. `follows()` now keeps the path's
  spec. Kept on purpose: a Holy paladin quests as Retribution to about 27, a Restoration shaman as
  Elemental until 20 (the other tree is 6+ points ahead).
- Live talents count from 5 points (level 14), not 10 (level 19).

## Checked and left alone
Hit caps, tank weights, bear and cat weapon damage, Retribution spell power, Survival as a melee hunter,
Fury off-hand, wands, dagger rules, racial stat bonuses (too small to change a pick).

## Still differs, on purpose
- Destruction at 35-45: the others keep Shadow gear after Incinerate.
- Enhancement and Retribution: the three systems disagree about spell power against Strength.
- Published weights are for level 60 raids; leveling values are reasoned from the game's numbers, not
  simulated.
