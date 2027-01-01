# Loot tool pass, 2027-01-01

Asked for by the owner: compare the Loot tab and the gear ratings with two gear add-ons installed in
the client and take what makes ours better, easier and more accurate.

## Licenses
One add-on is all rights reserved, the other is CC BY-NC-ND (no derivatives). Nothing was copied from
either: no code, text, weights or lists. They only showed which questions to ask. Every item and source
added comes from the Forever client tables, the quest database (reuse permitted) or public item pages.

## What they did better, and what we built
| Theirs | Ours now |
|---|---|
| Best items for every slot on one screen | Loot > Best upgrades (`LootBest.lua`), rated against what you wear |
| Lists by kind of source | Anything, Quests, Dungeons, Raids, Buy / craft, Lucky drops, Auction house |
| Gear for the next levels | Up to 5 levels ahead |
| Each stat's share of an item's value | The stat cards on an item's page say "score +7.2" |
| More Forever items | 500 more items, 2,260 more sources, 127 items' stats corrected |
| - | By place: which dungeon, zone or profession does most for you |

## Accuracy fixes found on the way
- 489 quest sources belonged to one class and 47 to certain races, but 177 of their rewards had no limit
  of their own, so they were suggested to everyone. Now filtered. Turned-in quests too.
- `ctx.professions` was read everywhere and never set: profession gear was always "check the skill".
- 503 Blackrock Depths drops sat under zone number 1585 instead of the dungeon.
- Four quests with a giver per faction sent the Alliance to Undercity (and one Horde quest to Ironforge).
- "Increases your attack speed and casting speed by N%" wasn't scored. It counts as crit x 1.5 for
  casters, 1 for healers, 0.65 for physical damage, 0.5 for tanks: an estimate, no simulator lists it.

## Caught before shipping
- The quest database still has the original game's rank vendors (306 sources) and Season of Discovery's
  dungeon set sellers (Mokvar 230317, Deliana 230319 and two guards: 144 items with no level, so a level
  10 mage was told to buy a level 60 set). Both are filtered, with tests.

## Left out
- Items nobody is known to give, world drops and reputation vendors as sure suggestions (they stay "unverified").
- Shield block value: neither the tooltips nor the client table gives it. Set bonuses stay notes.
- About 270 quest lists and 27 vendor items only one source mentions.

## Checked
Simulated equipping every pick until nothing is left for eight classes between 12 and 60: it settles in 3-4 rounds.
One warlock pair (head, hands at 58) swaps back and forth by 0.2-0.9% when both change at once, over the hit cap.

## To check in game
Search time and smoothness when the page first opens, skill reading, auction prices on the Auction house list.
