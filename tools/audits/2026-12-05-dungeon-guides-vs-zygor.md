# Dungeon guides vs Zygor Forever (2026-12-05)

Compared every Codex dungeon guide (both factions) with Zygor's Forever dungeon guides
(build 1.6.37790, read-only reference on Michael's PC). Ideas only: no Zygor text was copied;
every line below and in the data is our own wording. Quest and NPC facts come from the quest
database cache and `tools/reference/forever.json` where they exist; Forever-only quests
(96773, 97196) use the NPC spots Zygor's guide gives, unverified in game.

## Findings

- **Quest coverage**: the Codex matched or beat Zygor in almost every dungeon. Gaps found:
  - Razorfen Downs: The Coldbringer's Eye (Forever; Alliance 96773 from Archmage Lan'dalock,
    Alterac 15.3, 73.95; Horde 97196 from Sutara Plainstalker, Mulgore 34.6, 22.8; the eye drops
    from Amnennar). **Added** as optional steps (pickup, loot, hand-in). Level 40/35 is a guess.
  - SM Cathedral (Alliance): the Brother Anton breadcrumb (6141, Brother Crowley in Stormwind).
    **Added**, optional, dropped once The Scarlet Crusade (261) is taken.
  - Blackrock Depths (Horde): Yorba's Yuka Screwspigot (4324) and Ribbly Screwspigot (4136)
    were only shown when carried. **Added** the optional pickup and the Flame Crest hand-in.
  - Dire Maul North (Alliance): Free Knot! (5525) and The Gordok Ogre Suit (5518) existed only in
    the Horde guide. **Added**, with the material tip before the run.
  - Left out on purpose (outdoor trips or second runs; noted for later): The Love Potion (4201,
    herbs, Azshara giants, Un'Goro hot springs), Mosh'aru's tablets (5065/4788, needs the Sunken
    Temple chain and Zul'Mashar), Uldaman's second visit (762/1139 Ambassador and Tablets of
    Will; 2200/2201/2204 necklace gems), Horde Nathanos's Duskwing / The Corpulent One
    (6135/6136, outdoor Eastern Plaguelands; Ramstein stays a carried quest).
- **Bosses**: the game's encounter lists had bosses we skipped. **Added** with tips and ability
  notes: BRD Houndmaster Grebmar, Warder Stilgiss, Plugger Spazzring, Phalanx; Dire Maul West
  Tsu'zee (rare); Stratholme Hearthsinger Forresten (rare), Skul (rare), Postmaster Malown,
  Malor the Zealous, Crimson Hammersmith, Stonespine (rare), Black Guard Swordsmith. Optional
  ones are marked to skip (blacksmith plans bosses, Ribbly-style side bosses).
- **Horde Deadmines**: the Horde had no Deadmines guide. **Added** (approach from Grom'gol
  through Duskwood into Westfall, the Moonbrook mine path to the portal, the shared boss list).
- **Navigation to bosses**: neither guide can draw an arrow inside an instance (the game gives
  add-ons no position there). Zygor gives short "go here" lines; we had none. **Added** a
  `where` line for every boss (about 235, ASCII, 110 characters at most), shown as "Where: ..."
  on boss steps, the Quests tab's boss page and in Post tactics. Lines we weren't sure of were
  left out (Wailing Caverns fanglords other than Kresh and Mutanus, Angerforge, Lethtendris,
  the Dark Iron Ambassador, Gizlock).
- Zygor has no guides for the Forever-only Blackmaw Hold or Shaper's Terrace; the Codex does.
  Our boss tips and mechanics are at least as detailed as Zygor's.

## To check in game

- Where lines in BRD (the bar bosses), Stratholme (Malown's postboxes, Malor's crate) and
  Dire Maul West.
- The Coldbringer's Eye NPC spots, levels and whether the hand-in is the same NPC.
- The Horde Deadmines approach and portal path.
