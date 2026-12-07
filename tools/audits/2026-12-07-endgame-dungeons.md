# Endgame dungeon audit (2026-12-07)

Michael asked for an end-game audit of the dungeon guides: bosses and tactics as they exist in WoW: Forever.
Checked every 50-60 dungeon's boss list against the client's encounter table (`quests.instances` in
`tools/reference/forever.json`, the `questroute.py audit` warning "the game's encounters not in the boss
list") and the tactics against Forever and Classic boss guides. The Forever-only 50-60 dungeons (Alcaz Prison,
Blackmaw Hold, The Shaper's Terrace) were audited on 2026-11-29 and only re-checked against the hotfixes since.
Our own wording throughout.

Sources: [Blizzard's Forever hotfixes](https://worldofwarcraft.blizzard.com/en-us/news/24315281) ·
[Wowhead Forever dungeon overview](https://www.wowhead.com/forever/guide/dungeons-overview-locations-details) ·
[Warcraft Tavern Forever BRD](https://www.warcrafttavern.com/forever/guides/blackrock-depths/),
[UBRS](https://www.warcrafttavern.com/forever/guides/upper-blackrock-spire/),
[Stratholme living](https://www.warcrafttavern.com/forever/guides/stratholme-living/) and
[undead](https://www.warcrafttavern.com/forever/guides/stratholme-undead/),
[Scholomance](https://www.warcrafttavern.com/forever/guides/scholomance/),
[Dungeon Set 2](https://www.warcrafttavern.com/forever/guides/dungeon-set-2-quests/) ·
[Icy Veins Scholomance](https://icy-veins.com/wow-classic/scholomance-dungeon-guide) and
[LBRS](https://icy-veins.com/wow-classic/lower-blackrock-spire-guide) ·
[Brazier of Invocation summon rooms](https://warcraft.wiki.gg/wiki/Brazier_of_Invocation) ·
[Dark Keeper Key](https://warcraft.wiki.gg/wiki/Dark_Keeper_Key).

## Missing encounters (added)

| Dungeon | Added | Encounter |
|---|---|---|
| Blackrock Depths | The Vault (Watchman Doomgrip), optional | 2791 |
| Blackrock Depths | Princess Moira Bronzebeard, optional | 2789 |
| Lower Blackrock Spire | Halycon split from Gizrul (one row hid encounter 274) | 274 / 273 |
| Upper Blackrock Spire | Lord Valthalak (summoned, Dungeon Set 2) | 3070 |
| Dire Maul West | Lord Hel'nurath (warlock Dreadsteed ritual) | 2793 |
| Scholomance | Kormok (summoned, Dungeon Set 2) | 3055 |

Also added without an encounter ID (finish by Next): Mor Grayhoof (LBRS, Voone's room), Isalien (DM East,
Alzzin's hall), Jarien and Sothos (Stratholme, Balnazzar's room), Jed Runewatcher (UBRS rare). Dungeon Set 2
exists on Forever: the 2026-12-01 hotfix fixed Jarien and Sothos's loot. Every summon is optional with a skip line.
The Horde guides copy the Alliance boss rows, so both factions get them.

Still not listed, on purpose: City of Dalaran's Mana Wraith (adds around Arcanic Enigma, 2026-11-29) and the
Ruins of Lordaeron Captain's separate encounter (already a row under another name). LBRS rares other than Halycon
(Spirestone trio, Bannok, Ghok, Crystal Fang, Burning Felguard) have no encounter and no reliable tactics.

## Tactics fixed

- **Houndmaster Grebmar** said he carries the Dark Keeper key. He doesn't: a Dark Keeper summoned at the Black
  Vault's portrait drops it. Where line moved to the Detention Block approach.
- **Warder Stilgiss** said "kill Verek first" and that the Vault needs Dark Keeper keys. Now: Frost Ward absorbs
  frost, burn Stilgiss then Verek; he guards the Black Vault off the Hall of Crafting.
- **Heart of the Mountain** (both factions): the twelve Relic Coffers, Doomgrip and the Secret Safe.
- **Pyroguard Emberseer**: three or more players click the Blackrock Altar (was "seven altars").
- **Goraluk** Backhand stun; **Drakkisath** Conflagration needs a second tank or kiter.
- **King Gordok / Cho'Rush**: the tips contradicted each other. Kill the King with Cho'Rush alive; Cho'Rush crowns you.
- **Prince Tortheldrin**: Arcane Blast and pulling kiters back (was "teleports to random players").
- **Scholomance**: Kirtonos (no lever claim; Wing Flap, Dominate Mind), Rattlegore (threat drop, Viewing Room Key),
  Marduk and Vectus (hostile after Dawn's Gambit; Shadow Shield, Flamestrike), Ras (Freeze, Fear), Krastinov
  (enrage at half, was "past the viewing hall"), Alexei (bodyguards), Ravenian (knockback threat), Malicia (Heal,
  Renew, Corruption; was "poison"), Gandling (Arcane Missiles, curse, locked rooms).
- **Lower Spire**: Omokk's two guards, Vosh'gajin's Shadow Priests (was "totems"), Smolderweb's frontal stun,
  Urok's summon items and fear, Wyrmthalak's adds at half health.
- **Stratholme**: Forresten (Lullaby and Multi-Shot, was "fears and slows"), Malown's Undead Postmen, Willey's
  riflemen (was "cannon knockback"), the floor pattern that calls the Hammersmith and Swordsmith, Balnazzar's Deep
  Sleep, Barthilas (Mighty Blow, Crowd Pummel, Key to the City), Anastari's Possess break at half health, Maleki's
  Ice Tomb, Ramstein's Knockout (was "knockback"), Baron Rivendare (Mortal Strike, Unholy Aura, Forever's gates
  that close on the pull and open on death or reset, hotfixes 2026-12-01/03, and the Gauntlet Gate's 45 minutes).

## Forever changes worth knowing (not step text)

- Enemies in 50+ dungeons deal 10% more damage (2026-12-01).
- 5 dungeon resets an hour (2026-11-20); no mounting in Stratholme (2026-11-09).
- UBRS health and damage were raised to the intended values (2026-11-17).
- Elder Bloodmane's Purge no longer strips buffs (2026-12-04); Vitrix's Poison Shock was lowered (2026-11-19).

## To check in game

- NPC IDs of the new rows (portrait and kill credit): Doomgrip 9476, Moira 8929, Gizrul 10268, Mor Grayhoof 16080,
  Jed 10509, Valthalak 16042, Isalien 16097, Hel'nurath 14506, Kormok 16118, Jarien 16101.
- Whether Princess Moira's encounter ends (and marks her row) when the Emperor dies first.
