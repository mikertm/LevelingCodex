# Fury warrior macros: audit against Forever (2026-12-13)

Michael asked for the Fury set (PathMacros.lua `WARRIOR.fury`) to be as well researched and as smart as the
Protection set. Method: `python tools/gamedata.py facts WARRIOR fury` and `macros WARRIOR` against the committed
reference (build 1.60.1.70888), the design rules in `2026-11-10-warrior-smart-macros.md` (a macro stops at the
first known spell that can't be used now; riders go after the main spell and must be off the global cooldown),
the 2026-11-14 path macro audit, and Forever Fury leveling guides.

## Forever facts that shape the set

| Fact | Source | Effect on the macros |
| --- | --- | --- |
| Reckless Swings (Fury talent, path level 34): next 4 swings +5 Rage, 15 s cooldown, costs 25% of base health, on the GCD | reference `spells`, SpellPower.csv (11-14 audit) | Was "in the spellbook" only. timesaver.gg's Forever leveling priority puts it second, "above 30% health". Now its own button |
| Heroic Strike no longer gives the old off-hand hit benefit in Forever | mobalytics Forever Fury leveling guide | The Fight 40-60 tip claimed it did; removed |
| Bloodthirst 30 Rage, 6 s cooldown (shared with Mortal Strike / Shield Slam), on the GCD | reference | While it cools down Fight stops at it, so nothing queued Heroic Strike between Bloodthirsts |
| Tactical Mastery (14) keeps 10 Rage; Improved Tactical Mastery adds 15 (Fury path 58-60) | Spell.csv `$m1` = 10 (11-14 audit); the reference tooltip's "25" is the talent branch | Fight 30-39 tip now says 10, 25 at 60 |
| Bloodrage, Heroic Strike, Charge, stances are off the GCD; Death Wish, Berserker Rage, Reckless Swings, Whirlwind, Bloodthirst are on it | reference `offgcd` (SpellCooldowns.csv) | Riders: Heroic Strike and Bloodrage only |
| Intercept costs 10 Rage | reference | Out of combat you have no Rage, so the Charge stance dance stays the opener |
| Slam: 15 s cooldown, a cast that resets your swing without Improved Slam (not on the Fury path) | reference | Still not macroed |

## Changes

| Name | Levels | Button / key | Before | Now |
| --- | --- | --- | --- | --- |
| Fight | 40-60 | RT+A / 1 | Dance, Bloodthirst, `[harm,nodead]` Heroic Strike rider (249 chars) | Same, plus a `/cast [combat] Bloodrage` rider before Heroic Strike, so it fires on the swap back to Berserker (Michael 2026-12-14 at 49: no Rage, auto attacking only) (253 chars: `nodead` dropped on the out-of-combat Battle Stance branch, the HS rider unconditioned since `/targetenemy` already picked an enemy). Old body in `OLD_MACRO_BODIES` |
| Reckless (new) | 34-60 | RT+X / 3 | none (Revenge/Overpower used this button until 29) | `[combat]` Reckless Swings, then Bloodrage rider |
| Rage dump (new) | 40-60 | RT+Y / 4 | none (Rend again used this button until 29) | Retarget, attack, Heroic Strike: spends Rage while Bloodthirst cools down |
| Fight 30-39, Fight 40-60, Rage up | | | tips | Tactical Mastery numbers, off-hand claim removed, point to the new buttons |

Fury at 60 now has 14 named macros plus Potion and Eat (16 of 18 slots).

Not changed, and why:
- **Recklessness (50)**: 30 min cooldown on the GCD; it can't ride with Death Wish on Burst. Stays in the spellbook (Burst tip).
- **Overpower 30+**: costs a stance swap from Berserker; guides agree it isn't worth it while leveling.
- **Interrupt 12-37**: Fury has no shield and Pummel comes at 38.
- Pads and keys of every existing name are unchanged.

## TalentPaths.lua

- Fury Reckless Swings `why`: adds the health cost and "Your Reckless macro casts it with Bloodrage."

## Check in game

- Fury 40+: Fight with 45+ Rage casts Bloodthirst, queues Heroic Strike and fires Bloodrage on one press.
- Reckless at 34+: Reckless Swings and Bloodrage on one press; confirm the health cost is a quarter of base health.
- Rage dump: Heroic Strike queues while Bloodthirst cools down, and pressing it again while queued does no harm.

## Sources

- https://timesaver.gg/guides/wow-forever/warrior/fury (Reckless Swings above 30% health, priority list)
- https://mobalytics.gg/wow-forever/classes/1-60-fury-warrior-leveling-guide (Heroic Strike off-hand change, 30-60 play)
- https://www.method.gg/wow-forever/class-guides/fury-warrior/rotation-and-playstyle (Rage above 60 into Heroic Strike)
- All macro text is our own.

## Follow-up 2026-12-14: Battle Stance until 58 (Michael's choice)

Michael at 49 in Un'Goro: "dying very fast, had no rage so i was just auto attacking". Causes: the Charge dance kept
only 10 of the Charge's Rage (Tactical Mastery 10 until Improved Tactical Mastery at 58-60), Bloodthirst needs 30, and
Fight's Bloodrage sat behind Bloodthirst; Berserker adds 10% damage taken. timesaver.gg's Forever Fury guide advises
mostly Battle Stance before Improved Tactical Mastery. Michael picked "Battle Stance until 58" on a decision card.

| Name | Levels | Now |
| --- | --- | --- |
| Fight | 10-39 | Battle: Charge, then Heroic Strike; Bloodrage `[combat][stance:1,harm,nodead]` fires on the Charge press (Charge first, so a failed Charge stops before it and Bloodrage never blocks a Charge) |
| Fight | 40-57 | Battle: Charge + Bloodrage, then Bloodthirst, Bloodrage rider, Heroic Strike |
| Fight | 58-60 | The Berserker dance body (unchanged) |
| Fight pack | 36-57 | `[stance:2] Battle Stance; [stance:3] Whirlwind; Thunder Clap` (Clap in Battle, Whirlwind after Intercept/Pummel) |
| Fight pack | 58-60 | Whirlwind + Cleave (unchanged body) |
| Rend again | 4-39 (was 4-29) | Rend works in Battle |
| Revenge (Overpower) | 12-33 (was 12-29) | Overpower works in Battle; Reckless takes RT+X at 34 |
| Rage up, Panic, Intercept | tips | Berserker Rage needs Berserker; Panic is Retaliation in Battle |

Old bodies (Fight 30-39 dance, Fight 40-60 of 2026-12-13) are in `OLD_MACRO_BODIES`. Talent path unchanged: Improved
Whirlwind (38-39) only pays in Berserker until 58.

Check in game: Charge and Bloodrage on one press (Bloodrage must not stop the Charge); Fight pack after Intercept
Whirlwinds, and the next Fight press goes back to Battle.
