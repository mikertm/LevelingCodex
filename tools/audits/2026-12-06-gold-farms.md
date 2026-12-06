# Gold farms audit, second pass (2026-12-06)

Michael asked for the gold farms (Auction Codex > Farms, the Gold tab card, GoldFarmData.lua and
AuctionFarms.lua) to be audited again: the code and the data. The 2026-12-04 pass is in
`2026-12-04-gold-farms.md`.

## Sources

- QuestieDB `data/Forever` (cloned fresh) through `tools/questfacts.py`: every drop's item ID and
  name, which mobs in the farm's zone drop it, their levels and spawn counts; Wowhead chances from
  `support/Forever/DropTables/classicItemDrops.lua`.
- Zygor's Forever gold guides (ZG Release 1.6.37790, `Guides-Forever/Gold` on Michael's PC, read
  only): Forever ships a single farming guide, "Linen Cloth" (kill Ragefire Chasm's mobs), and empty
  stubs for gathering and gold runs. Nothing there to check the farms against.

## Code fixes (AuctionFarms.lua, AuctionPanel.lua)

| What | Was | Now |
|---|---|---|
| Skinning | A hide counted with any Skinning rank | Only when your skill reaches the farm's lowest mob (Classic's rule: level x 10 - 100 to level 20, then level x 5); the breakdown says "With Skinning 210: ..." |
| Greys counted twice | Beast farms listing grey drops (shells, tails, wings, stones) also got the 0.12 x level^2 grey estimate | `greys = true` on those 7 farms: no grey estimate, the line hides when it's 0 |
| Item lookup | The name in your scans first, the data's ID only as a fallback (a name another item shares could price it) | The data's checked ID first; the name only when there is none |
| Unpriced greys | 14 grey/white drops had no ID, so an item never seen at the auction house had no price at all (not even the vendor's) | Every drop has its ID (all checked against the database), so a vendor price fills in |
| Leather | Skins priced by name only | `GF.SKIN_IDS` (Light 2318, Medium 2319, Heavy 4234, Thick 4304, Rugged 8170) |
| Unknown skill | A closed skill heading or a client without the skill API read as "Needs Mining" | Unknown is not missing: no "Needs" until the game says you don't have it |
| Empty list text | "they start at level 10" | Killing farms start at 11 (lowest mob 12 less one), gathering loops sooner with the profession |

## Data changes (GoldFarmData.lua)

| Farm | Was | Now | Why |
|---|---|---|---|
| Jadefire satyrs | runecloth 0.4, mageweave 0.1 | runecloth 0.3, mageweave 0.25 | Felsworn and rogues (50-51, 39 spawns) drop mageweave 61% and no runecloth; the 51-54 satyrs (48 spawns) drop runecloth |
| 14 drops | no ID | IDs | Thick Scaly Tail 4555, Speckled Shell Fragment 4556, Long Soft Tail 1688, Bristly Whisker 1686, Large Fang 5637, Burning/Thundering/Cresting Charm 4479/4480/4481, Coal 3857, Enchanted Water 4791, Lifeless Stone 4784, Jagged Piece of Stone 4553, Buzzard Wing 3404, Vibrant Plume 5117 |
| 7 beast farms | - | `greys = true` | Sparkleshell, jaguars, rock elementals, Mudrock, rocs, Steeljaw, Surf Gliders |

## Checked and right

Every item ID and name; every mob farm's level range against the zone's droppers; the cloth chances
(Goretusk meat 72-74%, Venture Co. linen 70-73%, Dalaran 55%, Defias 64-66%, Bael'dun 52/32%,
Durnholde 41-47%, Gordunni 50-55%, Dunemaul 73-76%, Legashi felcloth 9-10%, Deadwind runecloth
76-78%, Twilight runecloth 52-56%), eggs, plumes, elementals and charms as the first pass found them.

## Harness

`gold_farm_checks()` in tests/run.py: fields, ASCII, levels 1-60, kind and faction, a profession and
skill on gathering farms, kills an hour 10-300, a known skin, an ID on every drop and one ID per
item name. The `auctionFarms` scenario checks the greys flag, the Skinning rule, an unknown skill and
that the data's IDs win.

## Still unverified

Kills and nodes an hour, the coin formula, Raptor Flesh, Living Essence, Ironfeather, tails, shells,
Enchanted Water and clam chances (no figures on record), the Mudrock Borer and Scorpok Lasher spawns
Forever may have that the database lacks, and the Barrens fishing skill for Deviate Fish.
