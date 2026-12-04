# Class macros: second audit, smart consumables, trinket riders, tidy

2026-12-04. Follows [2026-11-14-path-macros.md](2026-11-14-path-macros.md) (every class's guide and path sets) and
[2026-11-10-warrior-smart-macros.md](2026-11-10-warrior-smart-macros.md) (the design rules). Game data: build
1.60.1.70888 (the daily game data workflow found no newer Forever build through 2026-12-03).

## 1. Audit of every set

`python tools/gamedata.py macros CLASS` for all nine classes: **0 errors**. Warnings: Warrior 4, Paladin 0, Hunter 10,
Rogue 14, Priest 3, Shaman 14, Mage 6, Warlock 5, Druid 7. Every warning is one the 2026-11-14 pass kept on purpose and
explains in the macro's tips (a cooldown spell that must land first on a Burst/Panic button, or a cooldown step in a
cast sequence that the steps before it outlast). Nothing new since: no spell, rank or learn level in the macros moved.

What the owner's characters show (staged `macros-cache.txt` of Silfer-Strife, Beatrix-Ashford):

| Finding | Why it matters | Fix |
| --- | --- | --- |
| Silfer (custom path, Arms macros) still had the guide set's Shield Slam, Shield Wall and Challenge Shout, and a `Cleave` macro no set has used for weeks. 19 macros in all. | The refresh only edits names your path's set uses: macros of another path, or a name a later Codex dropped, stay forever with old bodies and fill the 18 character slots, so Set up macros starts failing ("slots may be full"). | `ns.retiredMacros()` / **/codex macros tidy** (below). `Cleave`'s old body joins `warriorLegacyBodies`. |
| Harness lint: `/castsequence [help,nodead][@player] reset=20 Inner Fire` read the second condition as a step (6 false warnings, Priest and Druid Buffs). | Noise in the data warnings. | run.py strips every leading `[...]` group. |

## 2. Research (Forever macro guides)

Read: rankedboost.com/world-of-warcraft/forever/macros, realmfirst.net (Forever macro beginner guide),
senseos.gg/guides/wow-forever/macros, wowforeverclasses.com (macros every class), wow4ever.quest (macros article).
Several say their macros weren't tested in the live client; Blizzard has published no Forever macro reference.

- Agreed with our rules: 255 characters, one GCD spell per press with off-GCD riders, `/castsequence` advances only
  on a successful cast and stalls on a step it can't cast, `@mouseover`/`@player`/`@targettarget`, `/stopcasting`
  before an interrupt, `/use 13` / `/use 14` for trinkets, `/cancelform`, `/dismount`.
- Disagreements between pages: stance numbers (one says unconfirmed for Forever), the self-cast key, `known:`
  (one says skip it). The Codex already avoids `[mod:]` (controller triggers) and has used `known:` since 2026-11-10.
- Most-recommended all-class macros the Codex lacked: **healthstone + healing potion**, **eat + drink**, and
  **trinkets on the cooldown button**. Focus macros were left out (a controller can't set focus without a key).
- The Codex's own Warlock Healthstone macro already relied on `/use` of an item you don't carry being skipped.

## 3. Smart macros: Potion and Eat & drink (PathMacros.lua `ns.COMMON_MACROS`, Macros.lua)

Every class gets them on top of its path's set (`ns.withCommonMacros`, Talents.lua; the Python audit adds them too,
`load_common_macros` / `common_for`). Pads and keys no class uses: **Potion** LT+RT+Down / V, **Eat & drink** (mana
classes) or **Eat** (Warrior, Rogue) LT+RT+Up / Shift+V. Largest set at one level is now 16 (Warrior guide).

| Macro | Body (written from your bags) | Choice |
| --- | --- | --- |
| Potion | `/use item:<best healthstone>` then `/use item:<best healing potion>` | Item IDs (any client language). Healthstone first: it is free; while it cools the press may stop there and the next press drinks the potion (tip). |
| Eat & drink | `/cancelform [nocombat]` (Druid), `/use [combat] item:<best mana potion>`, `/use [nocombat] item:<food>`, `/use [nocombat] item:<drink>` | Food/drink found by the item's spell ("Food", "Drink", "Refreshment"), the highest required level you can use, conjured first on a tie. In combat food can't be eaten, so the button is the mana potion. |
| Eat | `/use [combat,@player] item:<bandage>`, `/use [nocombat] item:<food>` | Rage and energy need no water; in combat the best bandage your First Aid skill allows (`ns.profSkill("FIRST_AID")`, any while unreadable). |
| Feed pet (Hunter, all three sets: `smart = "feed"` on the set entry, **Data.lua** too) | `#showtooltip Feed Pet`, `/cast Feed Pet`, `/use item:<food>` | The best pet food in your bags by item level: food words in the name (fish, bread, cheese, fungus, fruit, meat; raw meat and fish count), filtered by `GetPetFoodTypes()` ("Raw Meat" = Meat). Replaces the "Edit first: replace Tough Jerky" tip; a macro you edited stays yours. Stand-in: Tough Jerky (117). |

Empty bags give a stand-in (Minor Healing Potion 118, Refreshing Spring Water 159, Tough Hunk of Bread 4540) that
shows grey. Bodies are rewritten 1 s after BAG_UPDATE_DELAYED, PLAYER_REGEN_ENABLED, PLAYER_LEVEL_UP and
PLAYER_ENTERING_WORLD, never in combat, only for an existing macro the Codex made (`made`, or a body of only
`#showtooltip`, `/cancelform [nocombat]` and `/use [..] item:N` lines: `ns.isSmartBody`, so it works without
SavedVariables), and not with `db.noAutoMacros`. `ns.macrosFor` returns them with the live body, so the Macros tab and
the copy box show what Set up macros writes. Scenario `smartMacros`.

ID lists (worst first): healthstones 5512, 19004-5, 5511, 19006-7, 5509, 19008-9, 5510, 19010-11, 9421, 19012-13;
healing potions 118, 858, 4596, 929, 1710, 3928, 18839, 13446; mana potions 2455, 3385, 3827, 6149, 13443, 18841, 13444.

Round 2 (same day, "another polishing round"): Feed pet and the bandage line.

## 4. Trinket riders on Burst buttons

`/use 13` and `/use 14` (with the button's own condition) end every Burst macro: Hunter bm; Mage arcane 30-39 and
40-60; Priest guide 57-60 (**Data.lua**), disc, holy; Rogue guide 30-39 and 40-60 (**Data.lua**), subtlety 31-47 and
48-60, assassination; Shaman elemental; Warrior fury. Last line, so a trinket without a use effect or still cooling
never blocks the cooldowns before it. Each gets the tip "Last it uses your trinkets...". The bodies before are in
`ns.OLD_MACRO_BODIES` (the block at the end of PathMacros.lua), so existing macros update in place.

**Data.lua changes to mirror in the guide pages:** Priest Burst 57-60 and Rogue Burst 30-39 / 40-60 bodies end with
`/use [harm,nodead] 13`, `/use [harm,nodead] 14` (Priest) or `/use [combat] 13`, `/use [combat] 14` (Rogue), and their
tips end with the trinket line.

## 5. Old macros: /codex macros tidy

`ns.retiredMacros()`: a macro whose name your path's set doesn't use now or later, but whose body is still a Codex body
(any set, `warriorLegacyBodies`, `OLD_MACRO_BODIES`). Set up macros and a path switch name them;
**/codex macros tidy** deletes them (`DeleteMacro`, highest index first, never in combat). A macro you edited isn't a
Codex body and stays.

## Check in game

- `/codex macros`: Potion and Eat & drink (Eat on a warrior) appear in Esc > Macros > character tab; drag them on.
- Buy or loot better water, finish a fight: the macro's icon switches to it.
- Does `/use item:N` of an item you no longer carry skip to the next line, as the Warlock Healthstone macro assumes?
- Silfer: `/codex macros tidy` should delete Cleave, Shield Slam, Shield Wall and Challenge Shout (Arms path).
