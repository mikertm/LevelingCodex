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

## Second pass (same day)
Michael: "do another audit pass on the already done things, to make sure its all of AAA quality and
its all accurate". The first pass was re-read as someone else's work. Where the two sections differ,
this one is right.

### Wrong in the first pass, fixed
- **Druid forms ignored the weapon.** In Forever, Cat and Bear Form auto attacks use the equipped
  weapon's DPS (a swing is 1.0 s / 2.5 s whatever the weapon's speed), weapon abilities and chance on
  hit work in form (Blizzard's class deep dive, 2026-09-30). Cat 8 per point of DPS, Bear 4.9. The old
  `feral` switch is gone; a saved profile that had it counts the weapon now.
- **One proc a minute was a guess, and low.** `L.PROC_RATE` holds rates measured from combat logs
  (github.com/wowsims/forever issue 964) for 120+ weapons; the median, 1.9, stands for the rest.
- **Most proc text was not read**: damage without a school, bleeds, ticks, two-part hits, stolen
  life, extra attacks, Strength and attack power buffs. A bleed renewed early doesn't stack. A proc
  counts 70% of the same weapon DPS (abilities don't strike with it) and isn't halved in the off-hand.
- **Hit cap**: hit listed twice (melee and spells) counted twice; only the new item was charged, not
  credited, so changing from one ring to another could look worse than it was; talents were ignored
  (`hitTalents`); 17% for casters, not 16%. Excess is worth nothing, or 40% with two weapons.
- **Weapon types**: rogues use one-handed axes (Blizzard, 2026-10-07) and dual wield from 10; druids
  use polearms from 20 (Wowhead's and Warcraft Tavern's Forever guides; the client's own skill list
  wins when it can be read).
- **Share codes** dropped off-hand, speed, dagger and two-hander settings, and the tank role.
- **Test Item 1** (4996) was listed as an Argent Dawn reward: `unobtainable` in loot-overrides.json.

### Weights again
- wowhandbook's pages for 1.60.1.71542 were rewritten on 2026-12-22 and weigh hit again. The base
  values are now the middle of that site, neverff.com and mythicsim.com, which mostly agree within
  20% (they differ most on Arms and Retribution hit).
- Healers' mana stats use the published values, without the leveling extra on top.
- A tank's threat stats stay at two thirds of the published ones: Michael tanks to live first, and his
  2026-12-02 report (armor gloves over Strength gloves) still holds.
- **1% crit and hit by level**, measured on the game's own numbers: casters and healers
  (level/60)^2, from the damage of each spell rank (Frostbolt 46 at 14, 134 at 32, 475 at 60);
  physical ^1.3, from weapon DPS by level; avoidance ^1.7, from health.

### Checked and right
- Every talent percentage the weights use, against TalentTreeData.lua. Agility per 1% crit.
- The whole catalog, not samples: 7,494 items with a source, armor and weapon DPS against others of
  the same slot, quality and level, and stat budgets. The outliers are the game's own (bonus armor
  cloth, caster weapons with little DPS).
- The best weapons and chests for all paths at 22, 42 and 60, and 60 random bags a spec at 25 and 60:
  nothing swaps back and forth.

## Assumptions to check in game
- Proc rates of weapons nobody has measured (1.9 a minute). Druids and polearms at a weapon master.
- 1,230 items have no stats in the data: random "of the ..." bonuses, and 243 level 60 items (mostly raid
  sets) the public databases have no Forever tooltip for. In game the client's tooltip fills them in.
- Set bonuses, enchants and all other effects are still not scored and still say so.

## The first raids (same day)
Raids open on Forever: Onyxia's Lair, The Barrow Deeps, Hyjal Summit (since December 9). Molten Core, Blackwing Lair,
Zul'Gurub, both Ahn'Qiraj raids and Naxxramas have no date yet (theforeverguides.com/raids/schedule, warcraftmaps.com/roadmap).

### Added
- `tools/newloot.py` (hand-written tables) -> `tools/reference/loot-new.json` -> `loot.json`: 943 items and 955 sources.
  Hyjal Summit 273 boss drops + 6 shared, Barrow Deeps 142 + 4, Onyxia 35, and the rest new drops of dungeon bosses and
  outdoor rares. Drop lists come from published loot tables, checked against the "Dropped by" line of each tooltip.
- Boss names and raid entrances match QuestRaidData.lua (a test compares them).
- Tier 1: 18 sets, 6 pieces each. The source names the Corrupted token and its boss; the note gives Loren
  Ravenlock's place, the quest and the dungeon items it takes. The 18 tokens themselves are not gear and are not listed.
- 39 creatures' drops were left out for want of a place; the third pass found them.

### Fixed on the way
- Raids that aren't open no longer suggest gear. 1,529 sources (drops, quests, crafts, reputation) are flagged `closed` with
  the raid's name. An item's page still lists the source and says the raid isn't open. **When a raid opens: take it out of
  `CLOSED_RAIDS` in tools/lootdata.py and run `resolve`.**
- Stats the stored tooltips had lost (mana and health regeneration, block value, class-specific lines, negative stats) are
  back. The client's own tables (`clientstats`) agree with all 943 new tooltips: 0 differences.
- Attack power against one kind of enemy: ten more items.

### Left out of the score on purpose
Haste, effects that need a condition and spell procs without a published rate. The item says so.

### To confirm in game
- PvP gear and world bosses: answered in the third pass below.

## Third pass (same day)

### Fixed
- **PvP gear.** The catalog suggested the original game's rank gear (441 items such as Grand Marshal's Claymore, item level 78).
  Forever's PvP vendors don't sell it. They sell "Premier" gear, which was in the catalog without a source. New
  `tools/pvploot.py` (called by `resolve` and `build`) drops the old sources and gives 531 items theirs: faction, vendor,
  rank and price. Blue pieces need level 55, Honor and battleground marks but no rank; each epic is the blue piece plus
  a seal that needs PvP rank 8 to 13; weapons and shields need rank 14.
- **The other faction's shops.** Vendor and reputation sources had no faction, so a Horde character was offered gear from
  Alliance vendors and the reverse. 3,498 vendor sources now have a side (from QuestServiceData.lua and a short table).
- **Battleground reputation gear.** Warsong Gulch and Alterac Valley rewards were hidden as unverified, and other sources
  read "Faction 509". 414 sources now name the reputation and standing, and for battlegrounds the quartermaster and place.
- **World bosses** (Kazzak, Azuregos, the four dragons) aren't in the game: marked `closed` (`CLOSED_BOSSES`).
- **The 39 creatures left out** now have a place, and so do ten rares whose drops were in the catalog without a source: 46 new
  items, 57 sources. Six are dungeon enemies (Dalaran, Drowned City, Alcaz Prison, Krol'dok, Shaper's Terrace, Blackmaw
  Hold). Jade's spot is unpublished: zone only. Skipped: a mount and an item that only starts a quest.
- **Wrong stats:** Eskhandar's Pelt and Collar counted attack power against Humanoids all the time; Shard of the Scale had
  lost its mana regeneration.

### Checked and right
- Every raid drop and Tier 1 piece: 1,044 tooltips read again against the catalog (only the three items above differed), about
  30 items against the published numbers of the December raid loot buff, boss lists against three published tables.
- Best gear for all 29 paths at 28, 42 and 60 on both sides, and 60 random weapon bags a path at 25 and 60: nothing swaps
  back and forth. No weights changed.

### Not settled
- Barrow Deeps glove and leg tokens: published pages disagree or say unconfirmed. The bosses stay as they were.
- Argent Dawn's "Armaments of Battle" quests: no source shows them on Forever, none rules them out. Left alone.
- The boots' battleground marks: two pages say Darkspear Islands, one says Alterac Valley. The Codex says Darkspear Islands.

### Sources
PvP: icy-veins.com/wow-forever/pvp-rank-system, wowforever.be/guides/pvp, gamingcy.com/blog/wow-forever-pvp,
dving.net/guides/wow-forever-pvp-gear-costs-guide, warcrafttavern.com/forever/guides/pvp-vendors, wowhandbook.com/pvp/vendors.
World bosses: gamertagmythras.com/blog/world-of-warcraft/wow-forever-world-bosses, warcraftmaps.com/guides/world-bosses.
Rares: talentsforever.com/zones (one page a zone), 60.tools/guides/rares, warcraft.wiki.gg, outof.games.
Raids: wowhandbook.com, frostyboost.com, conquestcapped.com, method.gg, wowtbc.gg.
