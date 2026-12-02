# Boss tactics pass (2026-12-02)

Michael asked for the dungeon step window to focus on the boss fight and for the tactics to be
checked. Every boss of both factions (260 entries, Horde mostly sharing the Alliance text through
`H.bosses`) was read for wrong abilities and unclear wording. Every boss has a tip and at least
one mechanic (DungeonEncounters.lua); every one fits chat (scenario `dungeonFocusShare`).

## Fixes

| Boss | Before | After | Why |
|---|---|---|---|
| Lord Roccor (BRD) | "Cure his poison"; mechanic Poison | "Dispel Flame Shock"; mechanic Flame Shock and Earth Shock | Roccor casts Earth Shock, Flame Shock and Ground Tremor; no poison. |
| Fineous Darkvire (BRD) | "Cleanse his poison and stun his heal"; mechanic Healing | "Interrupt or stun his Holy Light"; mechanic Holy Light | A paladin: Holy Strike and Holy Light, no poison. |
| Maleki the Pallid (Strat) | "dispel Drain Life" | interrupt Frostbolt and Drain Life, dispel Ice Tomb | Drain Life is a channel (interrupt); Ice Tomb is his dispellable freeze. |
| Grimlok (Uldaman) | "He shrinks and Lightning Bolts the group" | "He shrinks players and casts Lightning Bolt" | Shrink is cast on players. |
| Ancient Stone Keeper (Uldaman) | "sand pools" | moving Sand Storms | The Keeper summons roaming sand storms. |
| Odo the Blindwatcher (SFK) | "grows stronger the longer the fight lasts" | hits harder at 75, 45 and 25 percent | Howling Rage stacks by health, not time. |
| Kresh (WC) | "armor slows physical damage" | "armor soaks physical damage" | Wording. |
| Captain Greenskin (DM) | "Burn his low health companion first" | "Kill or crowd control the pirates with him first" | Unclear. |

The Forever-only dungeons (Hall of Thanes, Ruins of Lordaeron, City of Dalaran, Excavation Site,
Drowned City, Kroldok Stronghold, Alcaz Prison, Blackmaw Hold, Shaper's Terrace) were left as the
2026-11-30 pass wrote them from method.gg and Wowhead; check them in game.
