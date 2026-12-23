# Loot tab and gear rating audit, every class and spec (2026-12-23)

Michael: "do deep audits of the loot and rating system for gear upgrades for all classes and specs".
Follows `2026-12-02-gear-stat-weights.md`. Covers LootProfiles.lua (weights), LootCompare.lua (the
rating), LootEquip.lua, LootHints.lua and the item data (tools/lootdata.py).

## What was wrong, and the fix

### Weights (LootProfiles.lua)
- **Raid buffs were inside the numbers.** The published weights include Blessing of Kings (2.2
  Strength = 2 x 1.1) and full talents. Both are taken out: talents come in by the ranks you have.
- **1% crit or hit counted the same at 15 as at 60.** It is a share of what you do, so it now follows
  your level: 8% of its level 60 value at 10, 27% at 20, 61% at 40. Same for dodge, parry, block and
  defense. Agility's crit part follows with the Agility a point of crit costs at that level.
- **Agility is worked out, not guessed**: attack power (rogues, hunters, cats) + crit + a tank's
  dodge + armor.
- **Downtime**: casters and healers value Intellect, Spirit, Stamina and mana per 5 sec more while
  leveling, half of that extra at 60.
- Base numbers updated to wowhandbook's pages for client 1.60.1.71542 (it no longer weighs hit; the
  last published value stays).

### Weapons (LootCompare.lua `weaponValue`)
- An **off-hand** counted its full DPS. It hits for half and misses more: 27% of the main hand's
  (Combat rogue 40%, 80% with the talent; Fury and Arms 37% with theirs).
- **Weapon speed** counts for builds that strike for weapon damage (a slow main hand is better).
- **Assassination** needs daggers: any other weapon is marked down (85% before 40, 60% after).
  Subtlety reads a dagger's Hemorrhage bonus. **Arms and Retribution** count their two-hander talent.
- Survival's melee weapon counts for more than the other hunters'.
- A fishing pole's damage is worth nothing (it was the top rogue weapon at 22).

### Comparisons (LootCompare.lua `compareSlots`)
- **A tank wearing a shield** was offered two-handers as upgrades. Never now.
- **Two-hander against one-hander**: rated with the best shield, off-hand or weapon in your bags
  (`L.bagPartner`), both ways round. Before, a one-hander was measured alone against the two-hander.
  A simulation of 60 random bags per spec at 25 and 60 (3,480 runs) never swaps back and forth.
- **Gear worn for its effect** (a trinket whose use can't be scored) was "an empty slot", so any stat
  trinket replaced it, by itself with auto-equip on. Now it asks you to compare. An empty slot of a
  pair still takes the item at once.
- **Effects with a plain average count**: "Use: Increases X by N for D sec (C Min Cooldown)" as
  N x D / C; a weapon's damage "Chance on hit" at one proc a minute; "Adds N damage to your melee
  attacks". Marked "Effect averaged over time" and shown as an estimate (~).
- **Hit past the cap** is left out: 6% below 60, 8% at 60 (16% for casters); melee lose 60% of the excess.
- Crit or hit the client lists twice (melee and spells) counts once.

### Item data (tools/lootdata.py, loot-overrides.json)
- **Attack power against one kind of enemy was added to everyday attack power** (for example
  "+36 Attack Power" and "+36 Attack Power Vs Beasts" stored as 72). 28 items fixed through
  `conditionalAP`, two more moved to druid forms only. The parser no longer reads "vs", "against" or
  "when fighting" lines as stats. Checked on Forever item pages. Not verified, left alone:
  Cho'Rush's Blade (18484), Blade of Reckoning (12061).
- More Equip lines read as stats (feral attack power, "spell damage and healing by up to N", crit
  "with melee and ranged attacks"): 33 effect lines.
- Catalog moved to game build 1.60.1.71619: 12,454 items (76 new).

## How it was checked
- The catalog's best weapons, chests, rings and trinkets for all 29 paths at 22, 42 and 60 were read
  through. Spot results: Arms slow two-handers, Combat slow swords and maces, casters spell power
  staves, healers healing weapons, bears Stamina and armor.
- Unit tests for each rule (tests/test_lootcompare.py, test_lootprofiles.py, test_lootdata.py).

## After the talent pass for build 71619
- Mental Dexterity (Enhancement) turned 150% of Intellect into attack power, now 100%: read from the
  talent data, so Intellect fell from 2.3 to 1.75 attack power at 60. Combat's off-hand talent is
  +100% now (was 25%).
- Balance takes Heart of the Wild (+10% Intellect). Its published crit weight stays: the page may or
  may not include the new Eclipse bonus.

## Assumptions to check in game
- One proc a minute for "Chance on hit" effects; Forever doesn't publish proc rates.
- Set bonuses, enchants and all other effects are still not scored and still say so.
