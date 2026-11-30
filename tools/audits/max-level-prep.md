# Max Level Prep audit

Cross-checked Zygor Forever 1.6.37551 against Blizzard's raid overview, the Codex's Forever loot reference, and the existing faction-specific quest routes. The Prep module uses its own wording and stays usable with both Loot and Quest Guide disabled.

| Guide | Findings and changes |
|---|---|
| Onyxia | Verified the faction starters in Zygor's raid attunement and dungeon guides. Added Morgan's Vigil and Kargath coordinates, the Horde command item and loose Blackrock Documents, the Eitrigg and Thrall handoff, Stormwind Rendezvous, and the Mazthoril rune. Blizzard describes a Horde lead-in, while the Zygor route and the available quest record start at Goretooth's dialogue and command item. Prep tells players how to confirm the active quest before leaving Kargath. |
| Shadowforge, Scholomance and Upper Spire | Explained the two steps with Franclorn before resurrection, the mold and materials from Gadgetzan to Fire Plume Ridge, and the Araj pickup and final turn-in. Added the seal placement, orb, breath and pickup sequence at Emberstrife. |
| Stratholme and Dire Maul | Added Key to the City from Magistrate Barthilas and Crescent Key from Pusillin. The Zygor dungeon guides show why players need both shortcuts. Prep checks inventory for each key. |
| Argent Dawn and Hyjal | Added faction quartermaster coordinates and the Winterspring potion materials, gorge entrance, tunnel and faction quest contacts. Zygor's current leveling files confirm the commission pickups and gorge approach. The Hyjal-specific handoff uses the Codex's Forever Hyjal route. |
| Dungeon Set 1 | Added all eight base pieces for each of the nine classes, the corresponding Dungeon Set 2 pieces, and representative farming sources or Auction House availability. Names, slots, icons and trade flags came from the committed Forever loot reference. Zygor's common dungeon gear table confirmed boss sources for 57 of the 72 pieces, including Ras Frostwhisper for Magister's Mantle where the committed loot reference has a source gap. The committed source rows provide the additional trash and boss options. |
| An Earnest Proposition | Updated Deliana and Mokvar's coordinates, level 58, 20 gold and class bracers. The Zygor Horde Priest entry instructs Winterspring, while the Horde quest records consulted list Silithus Venom Samples. Prep names the record's source and tells players to use the item specified by their own quest log. |
| Molten Core and Blackwing Lair | Zygor includes both legacy raid routes. Blizzard's opening lineup lists Onyxia, Barrow Deeps and Hyjal Summit. Prep keeps the existing Molten Core shortcut as later content with availability conditional and leaves Blackwing Lair outside the opening prep checklist. |

References

- Zygor Forever 1.6.37551, faction dungeon files and high-level chapters in the supplied local reference.
- Committed Forever item, quest and source facts in `tools/reference/loot.json`, faction routes in `QuestSpecialData.lua`, `QuestHordeDungeons4560.lua`, and `QuestHyjalData.lua`.
- [Blizzard's Forever raid overview](https://worldofwarcraft.blizzard.com/en-us/news/24303009/world-of-warcraft-forever-vis%C3%A3o-geral-dos-raides-locais-tamanho-dos-grupos-e-harmoniza%C3%A7%C3%A3o).
- [Horde Warrior quest record](https://www.foreverdb.app/en/forever/quests/8920/an-earnest-proposition) and [Horde Priest quest record](https://questing.wiki/wow-forever/quests/8916/).
- [Magister's Mantle, item 16689](https://forever.undrwrldcub.com/db/items/item-16689/).
