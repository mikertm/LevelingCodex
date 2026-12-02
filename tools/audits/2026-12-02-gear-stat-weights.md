# Gear upgrade stat weights: audit for WoW: Forever (2026-12-02)

Michael (prot warrior) saw an Agility + Intellect plate belt (Embossed Plate Girdle of the Falcon)
called an upgrade over Mail Combat Belt (+7 Str +6 Sta), then a Heavy Mithril Gauntlet (+132 armor)
called a downgrade from Ogre Grips (+4 Str +2 Sta) for Protection.

## What was wrong
- One weight table per role, shared by every class. "Melee damage" was rogue-shaped (Agility 1.2 >
  Strength 1), so warriors, paladins and shamans valued Agility over Strength.
- Tank armor was 0.02 against Stamina 1.3: 132 armor was worth less than 2 Stamina.
- Casters weighted `spellHit`/`spellCrit` only. Forever merges melee, ranged and spell hit into one
  Hit stat (and crit into one Crit), and the loot data reads "Improves your chance to hit by 1%" as
  `hit`, so casters scored hit gear at zero.
- The automatic profile followed the talent *plan* (Michael's custom plan is Arms/Fury), never the
  talents actually spent.
- Forever talents that convert stats were ignored (Mental Dexterity, Champion of the Light,
  Spiritual Guidance).
- Bonus healing gives a third as much spell damage in Forever; casters scored healing gear at zero.

## Sources
- Stat conversions: statrat.info/mechanics/attack-stats (Forever ChrClasses, build 1.60.1.70205):
  Str = 2 AP for warriors, paladins, shamans, druids, 1 for rogues, hunters; Agility = 1 AP for
  rogues, hunters (2 ranged AP), cat druids only; 14 AP per weapon DPS. Same as Classic.
- Per-spec weights: wowhandbook.com/bis/<class>/<spec>/ "Stat weights" (Forever client
  1.60.1.70862-71139), all 27 specs. Units: hit and crit per 1%, the rest per point; weapon DPS 14
  for physical specs, 3.78 for tanks. These are level 60 raid weights.
- Forever talent text: tools/reference/forever.json (client 1.60.1.70888): Mental Dexterity 150% of
  Intellect as AP, Champion of the Light 60% of Intellect as spell damage, Spiritual Guidance 25% of
  Spirit as healing. The percentage is read from TalentTreeData.lua at runtime, so a game data update
  follows a change. (Wowforevertalent/wowhandbook quote lower hotfixed values for Mental Dexterity
  (33/66/100%) and Champion of the Light ("up to 12%"): check in game.)
- Zygor Forever 1.6 `Item-Statweights.lua` was compared and not used: it is the TBC/Wrath table
  (expertise, armor penetration, haste ratings) and rates prot warrior Agility above Strength.

## What the Codex does now (LootProfiles.lua `SPECS`, `L.specWeights`)
- Each class and spec starts from its wowhandbook Forever weights (physical per AP, tanks per Stamina,
  casters per spell power, healers per healing).
- Leveling adjustments: hit, crit and Agility's crit share count 70% (no raid buffs, same-level
  mobs); casters and healers +0.2 Int, +0.15 Spirit, +0.25 Stamina, +0.3 mp5 (downtime, soloing);
  spell penetration 10%; physical specs +0.1 Stamina. Shadow priests value Spirit (Spirit Tap).
- Armor (none on the source pages): tanks 0.04 per armor against Stamina 1 (about 25 armor per
  Stamina at level 40, 2,000 armor), prot paladins 0.044 (Toughness), bears 0.1, others 0.01
  (physical) or 0.002 (casters).
- Talent conversions are added by rank: your spent talents for your automatic profile, else the
  path's plan up to the level being scored.
- The automatic profile follows the tree holding most of your spent talents (10+ points, one tree
  ahead); a profile chosen in the Loot tab stays.
- Weapon DPS: 14 per DPS for physical DPS specs (ranged for hunters, melee 2-3), 3.78 for tanks,
  wand DPS 1 for casters and 0.5 for healers; feral druids ignore weapon damage.

## Weights in use (top stats, level 60)
See the dump below (`hit`/`spellHit` and `crit`/`spellCrit` are per 1%).

```
DRUID    Balance        L60  | spellHit=10.15 hit=10.15 spellCrit=7.45 crit=7.45 sp=1.00 spArcane=0.60 int=0.40 spNature=0.40 sta=0.40 | w m0.0 r0.0
DRUID    Feral          L60  | spellCrit=17.59 crit=17.59 spellHit=14.39 hit=14.39 str=2.42 agi=2.03 feralAp=1.00 ap=1.00 sta=0.50 | w m0.0 r0.0
DRUID    Feral Bear     L60  | spellHit=6.88 hit=6.88 crit=4.94 spellCrit=4.94 dodge=4.35 defense=1.50 sta=1.10 str=0.54 agi=0.42 | w m0.0 r0.0
DRUID    Feral Cat      L60  | spellCrit=17.59 crit=17.59 spellHit=14.39 hit=14.39 str=2.42 agi=2.03 feralAp=1.00 ap=1.00 sta=0.50 | w m0.0 r0.0
DRUID    Restoration    L60  | spellCrit=2.10 crit=2.10 heal=1.00 mp5=0.90 spi=0.60 int=0.55 sta=0.35 armor=0.00 | w m0.0 r0.0
HUNTER   Beast Mastery  L60  | spellCrit=18.45 crit=18.45 hit=16.06 spellHit=16.06 agi=2.54 int=1.12 rap=1.00 ap=1.00 sta=0.50 | w m2.0 r14.0
HUNTER   Marksmanship   L60  | spellCrit=22.05 crit=22.05 hit=16.62 spellHit=16.62 agi=2.58 int=1.08 rap=1.00 ap=1.00 sta=0.50 | w m2.0 r14.0
HUNTER   Survival       L60  | spellCrit=21.93 crit=21.93 hit=15.34 spellHit=15.34 agi=2.77 int=1.09 rap=1.00 ap=1.00 sta=0.50 | w m3.0 r14.0
MAGE     Arcane         L60  | spellHit=10.29 hit=10.29 spellCrit=7.25 crit=7.25 int=1.03 spArcane=1.00 sp=1.00 sta=0.40 mp5=0.30 | w m0.0 r0.0
MAGE     Fire           L60  | hit=12.53 spellHit=12.53 spellCrit=7.94 crit=7.94 sp=1.00 spFire=1.00 int=0.54 sta=0.40 mp5=0.30 | w m0.0 r0.0
MAGE     Frost          L60  | hit=9.80 spellHit=9.80 spellCrit=5.59 crit=5.59 sp=1.00 spFrost=1.00 int=0.57 sta=0.40 mp5=0.30 | w m0.0 r0.0
PALADIN  Holy           L60  | spellCrit=4.90 crit=4.90 mp5=1.00 heal=1.00 int=0.65 sta=0.35 spi=0.30 armor=0.00 | w m0.0 r0.0
PALADIN  Protection     L60  | parry=4.67 dodge=4.35 spellHit=3.50 hit=3.50 spellCrit=2.10 crit=2.10 block=2.00 defense=1.50 sta=1.10 | w m3.8 r0.0
PALADIN  Retribution    L60  | spellHit=40.50 hit=40.50 spellCrit=28.00 crit=28.00 spHoly=2.64 sp=2.64 str=2.43 int=1.88 agi=1.45 | w m14.0 r0.0
PRIEST   Discipline     L60  | spellCrit=6.86 crit=6.86 heal=1.00 mp5=0.70 int=0.40 sta=0.35 spi=0.30 armor=0.00 | w m0.0 r0.0
PRIEST   Holy           L60  | spellCrit=2.94 crit=2.94 heal=1.00 mp5=0.90 spi=0.70 int=0.55 sta=0.35 armor=0.00 | w m0.0 r0.0
PRIEST   Shadow         L60  | crit=8.23 spellCrit=8.23 spellHit=7.98 hit=7.98 spShadow=1.00 sp=1.00 mp5=0.60 spi=0.50 int=0.44 | w m0.0 r0.0
ROGUE    Assassination  L60  | spellCrit=19.80 crit=19.80 spellHit=19.60 hit=19.60 agi=1.74 str=1.10 ap=1.00 sta=0.50 armor=0.01 | w m14.0 r0.0
ROGUE    Combat         L60  | hit=16.94 spellHit=16.94 crit=16.66 spellCrit=16.66 agi=1.67 str=1.10 ap=1.00 sta=0.50 armor=0.01 | w m14.0 r0.0
ROGUE    Subtlety       L60  | spellCrit=15.97 crit=15.97 spellHit=14.84 hit=14.84 agi=1.65 str=1.10 ap=1.00 sta=0.50 armor=0.01 | w m14.0 r0.0
SHAMAN   Elemental      L60  | hit=8.26 spellHit=8.26 crit=5.98 spellCrit=5.98 sp=1.00 spNature=0.80 sta=0.40 int=0.39 mp5=0.30 | w m0.0 r0.0
SHAMAN   Enhancement    L60  | hit=36.40 spellHit=36.40 spellCrit=23.72 crit=23.72 str=2.20 int=1.99 ap=1.00 agi=0.92 sta=0.50 | w m14.0 r0.0
SHAMAN   Restoration    L60  | spellCrit=4.20 crit=4.20 heal=1.00 mp5=0.90 int=0.60 spi=0.50 sta=0.35 armor=0.00 | w m0.0 r0.0
WARLOCK  Affliction     L60  | spellCrit=6.47 crit=6.47 spellHit=6.09 hit=6.09 spShadow=1.00 sp=1.00 int=0.60 sta=0.40 spi=0.34 | w m0.0 r0.0
WARLOCK  Demonology     L60  | hit=9.80 spellHit=9.80 crit=5.49 spellCrit=5.49 sp=1.00 mp5=0.58 int=0.52 spShadow=0.50 spFire=0.50 | w m0.0 r0.0
WARLOCK  Destruction    L60  | spellHit=8.05 hit=8.05 crit=6.37 spellCrit=6.37 sp=1.00 int=0.56 spFire=0.50 spShadow=0.50 sta=0.40 | w m0.0 r0.0
WARRIOR  Arms           L60  | hit=32.13 spellHit=32.13 crit=23.13 spellCrit=23.13 str=2.20 agi=1.27 ap=1.00 sta=0.50 armor=0.01 | w m14.0 r0.0
WARRIOR  Fury           L60  | spellCrit=28.62 crit=28.62 spellHit=16.03 hit=16.03 str=2.20 agi=1.57 ap=1.00 sta=0.50 armor=0.01 | w m14.0 r0.0
WARRIOR  Protection     L60  | hit=6.88 spellHit=6.88 crit=4.94 spellCrit=4.94 parry=4.67 dodge=4.35 block=1.50 defense=1.50 sta=1.10 | w m3.8 r0.0
```
