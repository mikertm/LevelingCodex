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

# Second pass (same day, Michael: "another audit of your new changes and polishing passes")

Method: equip every pick until nothing is left, for nine classes, both factions, levels 12 to 60, and
read where each piece comes from; compare every source with the quest database's own sides and levels.

| Found | Fix |
| --- | --- |
| About 110 items (288823-288931, 289294...) from the beta's last-day event: item level 30 copies of Molten Core gear dropped by Super Hogger and an Infernal. The live game has neither | `EVENT_ITEMS` in tools/lootdata.py (also takes out the 13 an earlier download had put in, seven of them as world drops), `EVENT_NPCS` in tools/lootsources.py |
| Rix Xizzix (214954) and the two Rune Brokers (233335, 233428) still sell Season of Discovery gear in the database | joined `LEFTOVER_VENDORS` |
| Quest rewards suggested up to 15 levels early: most quests can be taken long before they can be done (Greater Friend of the Library opens at 20 and is level 35) | quest sources carry `questLevel`; suggested from quest level - 4 (orange in the log). Class quests keep the level they open at |
| 24 quest sources (Alterac Valley, Mission Accomplished!) had no side or the wrong one | the quest database's race limits now set it for every quest |
| Alliance players sent to kill Alliance scouts in the Barrens, and the like (74 sources), Horde players to the Stockade | `killable` in loot-more.json (by name), `ONE_SIDE` in tools/lootdata.py |
| 1,000 "Unique" items weren't known as unique: a second Snake Hoop for the other finger | `restrictions.unique` from ItemSparse MaxCount 1 or the unique-equipped flag |
| 467 requirement lines ("Requires Ratchet - Honored") were only text, so that gear was never sure | `read_requirements`: reputation and standing, skill and rank. `L.reputations()` reads your standings |
| 10 drops from enemies 11+ levels below the item | `drop_odd_levels`, only while another source remains |
| 104 quests started by a poster, chest or item had no place | `quest_start` in tools/lootsources.py: the object's name and spot, or "Starts from <item>" |
| About 930 left-over items ("Deprecated ...", "(Test)") nobody can have | `LEFTOVERS`, only without a source |
| A listing seen a week ago still counted as for sale | `B.SALE_DAYS` 2, and the row says how long ago it was seen |
| Hiding or turning in all five kept picks of a slot left it empty | the search runs again (`spent`, `skipped`) |
| Rare enemies had no zone in the list | added |

Checked and right: the Alliance has its own way into the Ruins of Lordaeron; armour, weapon damage and
stat totals that stand out belong to real Forever items.

To check in game: standings (a vendor item for a faction you know), and that the numbers on "Auction house" rows are still there.
