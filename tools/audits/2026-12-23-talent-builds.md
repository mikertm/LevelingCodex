# Talent builds and class changes, build 1.60.1.71619 (2026-12-23)

Asked for: "deep audits of talent builds and class changes", every class and spec, find and fix.
The game reference (`tools/reference/forever.json`) and `TalentTreeData.lua` moved from build 70888 to 71619.
Every plan line of all 27 paths was read against the new tooltip of its talent, every order was checked for the
earliest level each key talent opens, and each path was compared with the current published leveling builds.
Macros were audited separately.

## What the class changes were

| Class | Changes that matter while leveling |
|---|---|
| Druid | Improved Wrath became Starlight Wrath (Wrath and Starfire 0.1 sec per rank, Wrath 10% cheaper); Improved Moonfire became Moon and Stars and now opens Vengeance; Improved Starfire has 2 ranks (stun only); Eclipse adds up to 20% Wrath crit; Moonfury became Dreamstate; Moonkin Form +10% Arcane and Nature damage; Lacerate 20% weapon damage per stack; Natural Reaction +10% dodge |
| Hunter | Strider Kick shares its cooldown with Aimed Shot and Multi-Shot; Summon Hawk 24 + 4%; Trueshot Aura 15 to 90; Volley 30 sec cooldown |
| Mage | Arcane and Fire spell damage up 9-19%, Ice Barrier absorbs more, Winter's Chill chance follows the Frostbolt rank's cast time |
| Paladin | Holy Shock heals 274, Illumination refunds 70%, Oath of Light lasts 60 min and is free, Improved Righteous Fury 12%, Holy Shield 62 |
| Priest | Penance heals 252, Soul Warding 60%, Power Infusion on you and your target, Improved Mind Flay 18/35%, Shadow Weaving 3% a stack, Vampiric Embrace also 10% to the party |
| Rogue | Aggression 30%, Dual Wield Specialization 100%, Mutilate 100% + 44 and 50% on poisoned targets, Hemorrhage 145% (210% dagger) and 40%, Boot Knife cuts the next finisher by 10 Energy |
| Shaman | Stormstrike 100% every 8 sec, Mental Dexterity 33/66/100%, Maelstrom Weapon 20% a stack at every rank, Tidal Focus 2% a rank, Call of Thunder halves bolt mana, Purification speeds up heals, Riptide +50% Chain Heal |
| Warlock | Wrack makes Corruption, Siphon Life and Bane of Agony tick twice as fast; Soul Siphon counts only those three |
| Warrior | Spearing Strike gives 15 Rage instead of costing any; Mortal Strike 150% + 85; Enrage 30% chance on any hit for up to 10%, always on a crit for up to 25%; Iron Will has 3 ranks; Bastion is Physical damage |

## Paths whose order changed (TalentPaths.lua)

| Path | Before | Now | Why |
|---|---|---|---|
| Druid Balance | old tree, 27 audit errors | 33/0/18: Starlight Wrath 10-14, Moon and Stars 18-19, Insect Swarm 25, Vengeance 26-29 and 34, Eclipse 30-32, Nature's Grace 33, Genesis 35-39, Moonkin Form 40, then Nature's Focus, Naturalist, Reflection, Heart of the Wild, Improved Starfire | The tree was rebuilt. Vengeance now opens at 25, ten levels sooner. Dreamstate is left out: solo questing gets more from +10% damage and mana while casting |
| Druid Restoration | Improved Wrath 10-12 | Starlight Wrath 10-12 | Renamed talent |
| Druid Feral Cat | Leader of the Pack later, Rend and Tear 45-49, Shifting Power 51, Primal Bite 52 | Predatory Strikes 25-27, Leader of the Pack 30, Rend and Tear 35-39, Shifting Power 40, Primal Bite 41, Naturalist 48-52, Furor 56-60 | Same talents at 60. Each key talent now comes at the first level it opens; the Restoration support points follow |
| Rogue Subtlety | Ghostly Strike 35, Hemorrhage 38, Boot Knife 43-47, Death Mark 48 | Ghostly Strike 25, Premeditation 27, Hemorrhage 30, Preparation 31, Boot Knife 35-39, Death Mark 40; Malice 41-45, Improved Slice and Dice 46-48 | Same talents at 60. Hemorrhage and Boot Knife were buffed enough to beat the early Assassination detour the 2026-11-14 pass chose |
| Shaman Elemental | Reverberation 2 ranks before Call of Thunder | Reverberation 29, Call of Thunder 30, Lightning Overload 31-33, Reverberation 34 | Call of Thunder now halves bolt mana, so it is taken the level it opens |
| Warrior Arms | Two-Handed Weapon Specialization 25-27, Improved Charge 28, Piercing Howl 60 | Spearing Strike 25, Two-Handed Weapon Specialization 26-28, Improved Charge rank 2 at 60, no Piercing Howl | Spearing Strike makes Rage now. One more castable, one fewer |

## Compared and left as they are

All nine Codex guides (Data.lua), Beast Mastery, Marksmanship, Survival, Arcane, Fire, Frost, Holy, Protection and
Retribution Paladin, the three Priest paths, Combat, Assassination, Enhancement, Restoration Shaman, the three Warlock
paths, Fury, Protection Warrior and Feral Bear: their cores match the current builds, no rule breaks, and the changes above
did not open a better order. Their numbers were corrected where the game's changed.

## Data.lua changes to mirror in the guide pages

| Before | After |
|---|---|
| +20 now, growing to +100 by 60 as you train its ranks | +15 now, growing to +90 by 60 as you train its ranks |
| Each Mind Flay tick deals 10% more than the last per rank (20% at 2/2) | Each Mind Flay tick deals 18% more than the last (35% at 2/2) |
| heals you for 20% of your Shadow damage for 30 sec. | heals you for 20% of your Shadow damage and your party for 10% for 30 sec. |
| adds +2% Shadow damage taken from you, 5 stacks (+10%) | adds +3% Shadow damage taken from you, 5 stacks (+15%) |
| Sinister Strike and Eviscerate deal 15% more — your two main attacks.", more = "+5% more." | Sinister Strike and Eviscerate deal 30% more at 3/3 — your two main attacks.", more = "+10% more." |
| Off-hand damage +50%. Your off-hand weapon hits on every auto attack.", more = "+25% more." | Off-hand damage +100% at 2/2. Your off-hand weapon hits on every auto attack.", more = "+50% more." |
| equal to 50% of your Intellect, 150% at 3/3. Intellect gear now hits harder. Flurry needs this maxed.", more = "+50% more | equal to 33% of your Intellect, 100% at 3/3. Intellect gear now hits harder. Flurry needs this maxed.", more = "+33% more |
| Stormstrike: a 150% weapon hit every 6 sec for 8% of base mana; your next Earth Shock within 12 sec deals 20% more. | Stormstrike: a 100% weapon hit every 8 sec for 8% of base mana; your next Lightning Bolt, Chain Lightning or Earth Shock within 12 sec deals 20% more. |
| Each stack is 4% per point: at 5/5 and 5 stacks, Lightning Bolt is instant and free.", more = "+4% more per stack." | Each stack makes your next Lightning Bolt 20% faster and cheaper, so at 5 it is instant and free. More points stack it faster: +9% spell hit and +15% Lightning Bolt damage per stack at 5/5.", more = "Stacks more often, +2% spell hit, +3% Lightning Bolt damage per stack." |
| At 5 Maelstrom stacks, Lightning Bolt — free and instant at 5/5. | At 5 Maelstrom stacks, Lightning Bolt — free and instant. |
| Press them in turn: each comes back every 6 sec. | Press them in turn: Stormstrike comes back every 8 sec, shocks every 6. |
| Drain Life gets up to 36% stronger with your other effects on the target — so DoT first, then drain.", more = "+4% more per effect." | Drain Life and Wrack get up to 36% stronger with Corruption, Siphon Life and Bane of Agony on the target — so DoT first, then drain.", more = "+4% more per DoT." |
| a 200-mana channel (86 Shadow per second at 60, buffed 2 Nov) that makes your other Shadow DoTs deal 10% more for 6 sec. | a 200-mana, 6 sec channel. While it runs, your Corruption, Siphon Life and Bane of Agony tick twice as fast. |
| Soul Siphon makes Drain Life stronger for every effect you have on the target. | Soul Siphon makes Drain Life stronger for each of Corruption, Siphon Life and Bane of Agony on the target. |
| Wrack (40) is a channel (86 Shadow per second at 60) that makes your other Shadow DoTs deal 10% more for 6 sec. | Wrack (40) is a 6 sec channel that makes Corruption, Siphon Life and Bane of Agony tick twice as fast. |
| up to +10% to everything you deal while holding a shield | up to +10% Physical damage while holding a shield |

The "86 Shadow per second at 60" figure for Wrack was removed: the client only shows its rank 1 (25.2 a second).

## Sources

The game's own tables (build 1.60.1.71619), Blizzard's Forever hotfix notes (news 24315281), the community change list at
wowforever.wclbox.com, and the published Forever leveling builds per spec (November and December 2026). Not play-tested.

## Second pass (2026-12-23)

All 27 paths, their reasons and the macro tips read again line by line against the max-rank tooltips and spell sheets of
build 71619, and the published order per spec compared where one exists. Changes (this section wins over the ones above):

| Path | Before | After | Why |
|---|---|---|---|
| Warlock Demonology | Suppression 10-13 first, Soul Link 34, Demonic Pact 44 | Unholy Power 10-14, Demonic Energies 15-16, Fel Vitality 17-19, Improved Sayaad 20-22, Master Summoner 23-24, Demonic Brand 25-27, Fel Domination 28, Demonic Sacrifice 29, Soul Link 30, Demonic Knowledge 31-33, Demonic Embrace 34, Master Demonologist 35-39, Demonic Pact 40, Improved Corruption 41-45, Suppression 46-50 | Same talents at 60; four Affliction points first held every key talent back. Macros follow (Searing Pain 25, Succubus 20, Quick pet 28, Soul Link 30) |
| Hunter Survival | Improved Wing Clip 40-42, Deterrence 43, Counterattack 44 | Lightning Reflexes 40-44 | It was believed hidden; it is a real talent (+15% Agility) and still opens Lacerating Strikes at 45 |
| Priest Discipline | Power in Light 41-45, Twilight Focus 46-48, Improved Renew, Divine Fury 51-55, Improved Inner Fire | Holy Specialization 41-45, Divine Fury 46-50, Twilight Focus 51-53, Power in Light 54-58, Holy Precision 59-60 | Same reason: +5% Holy crit feeds Divine Aegis, and Divine Fury comes 5 levels sooner |
| Priest Holy | Spell Warding 41-42 | Holy Specialization 41-42 | Same reason |
| Warlock Affliction (Data.lua) | Pandemic 28-30, Siphon Life 31 | Pandemic 28-29, Siphon Life 30, Pandemic 31 | Siphon Life opens at 30; the Fight macro starts at 30 and the tip chapter says 30 |

Wrong text fixed: Cataclysm (3/6/10%, not 10% a rank), Fel Vitality (you gain mana, not health), Endurance Training and
Unleashed Fury (no later ranks follow), Protection Paladin's Divine Intellect (5/5, not 4/5), Fire Power's cap (4/8/12%),
Twin Disciplines (Renew, not Penance), Penance (a channel), Restoration Druid's Heart of the Wild (no spell power),
Demonic Sacrifice and Demonic Pact (what to do with them), two "every guide" lines. In Data.lua also: update dates taken
out of Sniper Shot, Fire Blast, Ice Lance, Defensive Stance and the two-hander talent, Seal of Command's Judgement
(49 at rank 1, 77 at rank 2), and the unproven "Drain Life lost 28%".

Compared with a published order and left: Elemental, Balance, Feral Cat, Subtlety (a different, Combat-heavy split), Holy
Paladin (Retribution first is faster solo), Affliction. Lone Wolf stays out of Survival: the path keeps its pet.
Not in the client data: Riposte's 6 sec disarm (its tooltip prints 0 sec). Not play-tested.

## Third pass (2026-12-23): trainer lists

Checked and clean: no talent is left out of any class tree (`hidden` is empty for all nine), every path's order, and the
numbers and levels named in plan reasons, trainer notes, tip chapters and macro tips (each compared by script with the
game's text; the few that differ are sums or roundings of it).

Data.lua `train`, to mirror in the guide pages:

| Class | Change |
|---|---|
| Druid, Priest, Shaman | The lines "Train (the) new ranks ..." are gone; every rank stands at its level, with the spell's own note |
| Priest | "New level-10 spells" / "New level-20 spells" became the twelve race spells with all their ranks |
| Mage | "Teleports" / "Portals" became the cities; added Arcane Missiles 7 (56), Fireball 11 (60) |
| Paladin | Added Voice of Truth (20), Hammer of the Righteous (40) |
| Rogue, Warlock | Backstab 8, Shadow Bolt 9 and Immolate 7 (60) were folded into the next rank's note; now their own lines |
| All | Notes say when a rank comes from a book or a class quest |

Why it mattered: the Codex compares each line with your spellbook. A sentence is never in it, so those visits always read
"to train" and the route's train steps could not finish on their own. Books did the same to every class at 60.

Not sold by a trainer (Talents.lua `SOURCES`; the client's item effects and quest rewards on foreverdb.net, checked against
conquestcapped.com's class lists): 39 book ranks, 35 quest spells. Unsure, so never counted as owed: Teleport:
Dalaran, and rank 1 of Confounding Flash, Contingency Plan and Divine Grace (their sources don't name a quest or a
trainer). No drop is recorded yet for Ferocious Bite 6. Healing Touch 11, Rejuvenation 11 and Starfire 7 are raid books.

`tools/gamedata.py audit` now fails on a sentence in a trainer list and on any rank up to 60 that is never listed
(`missing_ranks`; `UNTAUGHT` holds the client's unused rows). It also reads names of five words ("Aspect of the Hawk
(Rank 3)", "Curse of the Elements (Rank 1)") as spells; it used to skip them as sentences.
