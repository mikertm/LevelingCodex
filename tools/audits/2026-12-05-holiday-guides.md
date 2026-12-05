# Holiday event guides (2026-12-05)

Michael asked for the holiday event guides, the next Zygor gap. Zygor's Forever build
(`ZG Release 1.6.37790 Forever`, `Guides-Forever/Events/ZygorEventsAllianceCLASSIC.lua`, Alliance only)
covers: Children's Week, the Darkmoon Faire (Elwynn and Mulgore: Sayge, the four turn-in NPCs,
Spawn of Jubjub, frogs), Hallow's End, the Harvest Festival, the Feast of Winter Veil, the Lunar
Festival (main line and an elders path), Love is in the Air (quests and Gift Giving) and the
Midsummer Fire Festival. It was read for coverage, order and a few exploration spots only; every
quest, NPC and spawn below comes from the quest database (Forever), the wording is ours.

## What we built (`QuestHolidayData.lua`, both factions)

| Guide | Quests | Left out |
|---|---|---|
| Lunar Festival | 8871 / 8873 (Stormwind / Orgrimmar invitation), 8867, 8883 | 8862-8865 coin purchases (a note) |
| Elders of the Eastern Kingdoms / of Kalimdor | every outdoor elder, accept + hand-in | dungeon elders; the other faction's capital elders |
| Love is in the Air | 8897 / 8900 letter, 8903-9028 / 8904-8984 chain, 9029 cauldron | Gift Giving (repeatable) |
| Children's Week | 1468 chain to 171 / 172 chain to 5502 | |
| Midsummer Fire Festival | 9367 / 9368, 9388, 9389, 9322 and 9323 (level 50) | A Light in Dark Places (dungeon flames), stealing the other faction's flames (a note) |
| Harvest Festival | 8149 / 8150 | |
| Hallow's End | 8311 / 8312 treats, 8373 (A, 25+), 1657 + 8322/8409 (H, 25/30+) | Crashing the Wickerman (PvP) |
| Feast of Winter Veil | 7062-7063 / 6964-7061, 7022-7025 / 6961-6962, 7042-7045 / 6963-6984, 8762 / 8746 | The Hero of the Day (Deeprock Salt) |
| Darkmoon Faire: Elwynn Forest / Mulgore | all ticket turn-ins of Chronos, Kerri Hicks, Rinling, Yebb Neblegear | fortunes, Spawn of Jubjub, prize trades (a note) |

Forever differences seen: Yebb Neblegear takes Glowing Scorpid Blood (8222/8223) at 40+, not the
classic Evil Bat Eyes (7903/7943, no QuestV2 row). The emote quests of Hallow's End (8353-8360)
have no QuestV2 row either, so those steps are `collect` steps for the treat.

## Choices

- Holiday quests scale, so a guide's quest level is its required level.
- A guide is never hidden when its holiday is off: the Holidays view says "Not on today" and the
  guide page says the quests only come while it is on. On-today comes from the game's calendar;
  without a calendar answer, the four fixed-date holidays use their dates and the rest say
  "See the calendar".
- Darkmoon Faire turn-ins are repeatable and behind `ifItems`: the guide is what you can hand in now.

## Check in game

- Calendar titles on Forever (does the Faire's title name its site?).
- Horde Children's Week spots: Mor'shan Rampart (Barrens 48.0, 6.3) and the Lordaeron throne room
  (Tirisfal 61.8, 72.0) are from memory; Grom's Monument (Ashenvale 83.0, 78.4) too.
- Whether the Hallow's End emote quests are offered and handed in the way the steps say.
- Turn-in counts for the Faire (from Zygor's Forever guide: Coarse Weightstone 10, Turtle Scale Leggings 1).
