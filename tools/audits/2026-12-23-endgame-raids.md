# Endgame audit and the first raids (2026-12-23)

Michael: "also do an end game guide audit, the first end game raids were released for example". Covers Max Level
Prep, the level 60 dungeon guides against the December hotfixes, and new guides for the three raids that opened on
December 9, 2026 (15:00 PST; weekly reset Tuesday 7:00 PST in the Americas, Wednesday 5:00 CET in Europe).

## New: QuestRaidData.lua
| Raid | Players | Attunement | Bosses |
|---|---|---|---|
| Onyxia's Lair (map 249) | 40 | Drakefire Amulet (16309) | Onyxia (1084) |
| Barrow Deeps | 10 | none | 9, Umbrinoth hidden and optional |
| Hyjal Summit | 20 | none | 13: three wings in any order, then the Rootspire |

Every boss has a plan, where to find it, its abilities and a tank, healer and damage line, in our own words.
Tier 1 = a raid token plus dungeon items, handed in to Loren Ravenlock (Mount Hyjal 68.6, 47.6):

| Piece | Token from | Quest | Dungeon items |
|---|---|---|---|
| Helm | Onyxia | The Eyes of the Spire | Eye of Blackhand, Eye of Drakkisath (UBRS) |
| Shoulders | Kathris | The Weight of the World | Mantle of the Grand Crusader, Shattered Pauldron of Rivendare (Stratholme) |
| Chest | The Wild King | Heart of Flesh, Heart of Stone | Direhorn Matriarch's Heart, Stone Heart of the Watcher (Shaper's Terrace) |
| Gloves | Ravus and Darlissa | Blood Pact | Blood of Immol'thar (Dire Maul West) |
| Legs | Sonya's cache | A Kingly Tribute | Crown Jewels of Eldre'Thalas (Dire Maul North tribute) |
| Boots | Tracker Stillwind | The Path of Frost | Everfrost Sample, Gandling's Signet Ring (Scholomance) |

Harbinger = Warrior, Shaman, Warlock; Sentinel = Paladin, Rogue, Priest; Warden = Hunter, Mage, Druid.

## Engine
Raids are dungeon guides with `raid = players`. They open on zoning in (map ID, else the English name, else the first
pulled boss's encounter ID, learned for the session), turn to whichever boss is pulled, skip bosses the weekly lockout
has down (`Q.readRaidLock`) and stay out of the dungeon plan. Quests > Dungeons has Dungeons | Raids.

## Max Level Prep
A RAIDS chapter: Barrow Deeps, Hyjal Summit, Tier 1 armor and the Molten Core shortcut (that raid isn't open yet).
Onyxia's card no longer talks about her as a future raid and links to her guide.

## Existing dungeon guides, corrected
- Balnazzar: Dathrohan turns at 40% health (hotfix Dec 9), not half.
- Stratholme: The Great Ezra Grimm and Grimm's Premium Tobacco on both factions (the Alliance guide and the target
  button still used Classic's Fras Siabi). `tools/questmobs.py` renames him.
- Alcaz Prison, The Man in the Iron Chains: free Mason from his cage by the last boss, hand in at the entrance (Dec 9).
- Dire Maul North: the tribute chest only pays players present when the king falls (Dec 7).

## Sources
Blizzard news 24303009 (raids) and 24315281 / forum 2446356 (hotfixes), Wowhead Forever raid overviews and quest 5214,
wow.gg, Icy Veins, Method, classicwowforever.com boss pages, wowhandbook, forevermeta.me. Encounter IDs: Warcraft Logs,
as quoted in a public GitHub issue (Spotnick2/AltStable#739). The two new raids are not in the client tables we hold
(1.60.1.70888).

## To confirm in game
- `/run print(GetInstanceInfo())` inside the Barrow Deeps and Hyjal Summit: names and map IDs (then set `instanceID`).
- The entrance to Onyxia's Lair: sources differ (52.6, 76.8 used; another says 56, 71).
- Encounter names against ENCOUNTER_START, and that lockouts mark killed bosses after a second night.
- Loot data has no Barrow Deeps or Hyjal Summit drops yet (owned by the loot audit).
