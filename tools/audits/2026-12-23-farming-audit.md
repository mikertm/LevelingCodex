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

## Second pass (same day)

Asked for as "do another audit pass on the already done things". All 46 farms were compared again, drop by
drop, with Forever players' drop records (metabot.gg's zone and mob pages) and Classic's loot tables where
Forever has none. **Where this section differs from the tables above, it wins.**

### What was wrong

| Problem | Now |
|---|---|
| Coin and greys were a guess from the mob's level: several times too high for humanoids, and beasts' greys were too low | `coin` (copper carried) and `loot` (what a vendor pays for every unlisted drop, greens included), averages per kill from the loot records, per farm |
| Living Essence on Tar Lurkers at 25% | 3.5%, with Un'Goro Soil 25% and Heart of the Wild 15% beside it |
| Nightbane worgen listed cloth | They drop none: Sharp Claw and skins |
| Both owlbeast farms counted a hide | They can't be skinned |
| One leather a farm, one hide every kill | `skins`: each hide by its share of the corpses, adding up to 1 at most |
| A loop counted ore and herbs your skill can't gather yet | A node with its own skill counts once you have it |
| Kills an hour above what the camps hold (Deadwind ogres: about 28 spawns) | Cut to what the spawns allow: Deadwind 35, Kurzen 105, Blackrock 110, Legashi 85, Jadefire 90, Twilight 85 |
| Herb loops guessed each herb's share | Shares from the Forever spawns of the farm's own zones, two herbs a node |
| Several `where` lines named the wrong part of a zone | Rewritten from the spawn records |

The first pass called some node rates "logged" Forever runs. They are published figures, not our own logs:
read every rate as an estimate.

### The arrow

- A /reload ended the farm loop. It is saved per character (`farmWay`) and picked up again, quietly, when you
  were gone under 30 minutes or a farm run is still being timed.
- The map pin a farm left behind blocked the Codex's own pin after a /reload: it read as the player's
  waypoint. The last pin the Codex set is remembered (`questMapPin`).
- Find, or a trainer or vendor trip, threw the farm away. The loop now waits and takes the arrow back when
  the trip ends. The Find menu offers "Back to my farm" and "Back to my step".

### Still estimates

- Ore a vein (about 2), rare veins' share (they share spawn points with the common ones, so no record says)
  and Deviate Fish 0.4 a cast.
- `loot` prices green gear at a vendor. One that sells at auction is a bonus on top.

Tests: scenarios `farmRuns`, `farmZones` (both factions), `auctionFarms`, `farmGuide`, `farmWayKept`;
`gold_farm_checks()` holds the data's shape.

## Third pass (same day)

Asked for as "do another AAA audit pass on everything already completed". It covers what the first two left as
estimates, and odd cases in farm runs. **Where this section differs from those above, it wins.**

### Gathering figures

Sources: Forever gather records published at farmboy.evyl.net (ore, mining and herbalism pages; every loot from
a vein is one hit), Classic's loot tables for the same nodes, wow-professions.com's Forever mining and herbalism
changes (item IDs), warcraft.wiki.gg's Forever profession pages, and published guides for thorium vein sizes.

- A vein takes two to four hits (about three) at one ore each; a small thorium vein one or two, a rich one
  two to four. The figures were about two ore a vein.
- Per hit: Copper .96 with Rough Stone .67; Tin .96, Coarse .62; Iron .96, Heavy .77; Mithril .95, Solid .98;
  Silver 1.0; Gold .85; Truesilver .48; small thorium .96, Dense .79; rich thorium .90, Dense .78, Arcane
  Crystal .054, Pitchblende .044. Pyrite .02-.026, Bauxite .028. A small vein gives no Arcane Crystal.
- Rare veins, by recorded gathers: silver 16% of tin and silver (78,000), gold 11% of iron and gold (47,000),
  truesilver 15% of mithril and truesilver (19,000); in the thorium zones small .60, rich .27, truesilver .13.
- Herbs: two a node confirmed for all of them. Forever's Frilled Lichen, Rosecap and Stranglevine are listed.
  Bloodvine and Black Lotus are left out: their records look mixed with Classic's.
- `up = { skill, units }`: the same drop from a node a higher skill opens (rich thorium at 275).
- Deviate Fish: 85% of casts into a school, 29-30% in open water, about 60 casts an hour working the schools.
  The pools can be cast at from skill 1, and at 75 no fish gets away.

### Bugs

| Problem | Now |
|---|---|
| A looted clam opened later (or a drop disenchanted) counted twice | What leaves the bags while something is looted comes off |
| A loot window the game never closed made vendor gold loot | A loading screen or an NPC window ends it |
| Loot from the first five minutes away stayed when that time was taken out | It goes with the time; come back sooner and both stay |
| A run waiting to start began while flying over the farm | Not on a flight |
| One silly auction listing for a grey inflated a run | Greys and bound items are worth a vendor's price |
| Skill for a farm's lowest mob counted every hide | By the share of the mob levels it covers |
| Rare drops read "0 an hour" and "0%" | One decimal |
| "Killing farms start at level 11" for both factions | Worked out from your faction's farms |
| Check prices skipped the farm you had open when it was low on the list | That farm is searched first |

Checked and left alone: grey levels, faction and zone filters, mail, trade, quest, crafting and repair handling,
the arrow's return after a /reload or a side trip, search, your own zone figures, node skill thresholds.

### Still estimates

- Kills and nodes an hour. Higher published kill rates are worked out from mob health, not logged; ours stay
  on the careful side. A timed run shows your own.
- Gems from veins and the copper you pass on a tin loop are left out, so ore loops are slightly low.
