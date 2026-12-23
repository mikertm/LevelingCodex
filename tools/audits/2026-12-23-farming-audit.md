# Farming audit (2026-12-23)

Asked for as "do deep audits of the farming function". Covers the Farms tab in the auction house, the
Gold tab's card, Quests > Farms, the arrow's farm loop, farm runs, and the data of all 46 farms. Farm data
was compared with the quest database's Forever records (spawns, levels, loot, skinning) and with
published Forever and Classic farm guides.

## Farm runs (AuctionFarms.lua)

The old run compared your purse and bags with what they were at Start. Anything that changed them in
between counted as farmed.

| Problem | Now |
|---|---|
| Selling, buying, training, mail, trades, auctions, the bank, flights and quest rewards changed the run's gold | Only what arrives while no such window is open counts; repairs still come off |
| Equipping a drop took it out of the run | Worn gear counts as held |
| Greys, skins the farm doesn't list and other loot counted for nothing | "Other loot" at the vendor's or the auction price |
| Start in town counted the way there | The run waits and starts when you reach the farm |
| The zone was compared by English name, so a client in another language never counted as there | By map ID, the English name only without one |
| Being dead stopped the clock | It counts: a death costs farm time |
| A long frame or loading screen lost seconds | Real elapsed time |
| Quests > Farms and the Gold tab didn't refresh during a run | They do |

A run saved by an older version carries on from its figures.

## Lists and guide

- Zones of the other faction were listed and the arrow could lead there (Copper in Durotar for an
  Alliance miner). `sides` gives each gathering loop its zones per faction and `GF.mapOK` keeps the
  arrow and Quests > Farms to your own and contested zones.
- "Your level" hid gathering loops you had outleveled, though ore and herbs sell the same. A loop your
  skill covers always stays.
- "Grey" and "easy" follow the game's own grey level instead of a fixed gap.
- `/codex farm way roc` picked the Blackrock orcs ("roc" inside "Blackrock"). Whole words win, then
  starts of words, then zones and drops.
- The Gold tab's farm name could run into its figure.
- The Timing and Your best run tiles opened a farm the current filters hid.

## Spots (GoldFarmSpots.lua, tools/farmspots.py)

A spot was the average of a block of spawns, so with mobs in a ring it landed where nothing stands: 38
spots were over 30 yards from any spawn, the worst 157. A spot is now a real spawn, the one with the most
others within 45 yards. Spots with under 15% of the busiest one's spawns are dropped, and the loop is in the
order of the shortest round trip. Added: Mulgore, Tirisfal Glades and Teldrassil for the starter loops,
the Barrens for Briarthorn.

## Data (GoldFarmData.lua)

| Farm | Change |
|---|---|
| sparkleshell, mudrock | Skinning: Heavy Leather was missing |
| steeljaw | Skinning: Thick Leather was missing |
| jadefire | Mobs from 49 (was 50); Runecloth 21% (was 30), Felcloth 5.5% (was 7.5), Mageweave 38% (was 25), averaged over both camps |
| syndicate-alterac | To level 40 (was 39) |
| owlbeasts-winterspring | Eggs 45% (was 48) |
| herb-fadeleaf | 65 nodes an hour, was 35 (a logged Forever run had 74) |
| mine-thorium | 55 nodes an hour (was 40): logged Forever runs had 54 to 84 |

Item IDs were all right and the other drop chances matched the records.

Turtle Scale stays a drop at 8%: Forever players' records show it both looted and skinned
(https://metabot.gg/en/wow-forever/items/turtle-scale). Kill and node rates:
https://metabot.gg/en/wow-forever/gold-farming. Which mobs skin: https://foreverstacks.com/farm-spots/.

## Not verified in game

- Kills and nodes an hour are estimates. Your own timed runs are the better figure.
- Which windows Forever's controller interface opens for each NPC (a window it never announces would let
  that gold count).

## Left as is

The farm arrow ends at a /reload or when you use Find. Load the farm again.

Tests: scenarios `farmRuns`, `farmZones` (both factions), `auctionFarms`, `farmGuide`.
