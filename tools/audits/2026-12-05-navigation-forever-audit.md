# 2026-12-05 navigation and Forever content audit

Reference: Zygor Forever guides 1.6.37790 on the owner's PC
(`C:\Dev\Starbreak\reference\Addons\ZG Release 1.6.37790 Forever`, leveling A/H and dungeon A/H files).
Method: every Codex route step (13,577 at the start) dumped from the Lua, every reference step parsed;
Forever quests (5-digit IDs) and their givers, finishers and objective spots compared by quest ID;
reference steps that say "Enter the cave / crypt / mine", "Follow the path up/down", "Jump down"
matched to Codex steps of the same quest without a `path`. Our step text is our own wording.

## Ways in (QuestClassData.lua, `WAYS` block at the end)

One table puts a `path` on every matching step of both routes (map, quest, step kind, objective).
Only steps inside get one (objectives, and hand-ins to an NPC or object inside), never a hub turn-in.

| Place | Quest(s) | Way in |
|---|---|---|
| Drywhisker Gorge (Arathi) | 642 turn-in, 651 accept | 80.9,39.96 > 82.66,36.16 |
| Kor'gresh's cave (Arathi) | 693 | 53.75,77.37 |
| Zzarc' Vul's mound (Duskwood) | 181 | 34.08,77.02 |
| Grizzled Den (Dun Morogh) | 98319 | 42.2,54.13 |
| Den Mother (Darkshore) | 2139 | 52.4,35.94 |
| Echo Ridge Mine (Northshire) | 91752 | 47.68,31.81 |
| Fargodeep Mine (Elwynn) | 62 | 38.97,82.33 |
| Fel Rock (Teldrassil) | 932 | 54.65,52.45 |
| Writhing Deep (Feralas) | 4135 turn-in, 4265 | 73.17,63.88 > 72.69,64.56 |
| Lord Shalzaru (Feralas) | 2870 | 26.09,67.26 |
| Gaping Chasm (Tanaris) | 10 | 55.78,68.91 > 57.61,70.67 |
| Gorishi hive (Un'Goro) | 3883 | 49.95,81.7 |
| Fungal Rock (Un'Goro) | 4301 | 63.88,16.44 > 69.07,17.62 |
| Shadow Hold (Felwood) | 5165 | 38.4,59.74 > 35.41,58.69 |
| Kurzen Stockpile (STV) | 97047 | 45.82,8.18 |
| Skull Rock, Burning Blade Coven, Dustwind Cave (Durotar) | 1501, 6394, 1525/2 | see table |
| Den of Flame (Dustwallow) | 1166/3 | 38.41,66.04 |
| Splithoof Hold (Thousand Needles) | 1197, 1803/2 | 44.05,37.34 > 42.06,34.68 |
| Mulara's cave (Desolace) | 93044 | 38.05,85.17 > 38.58,91.3 > 37.98,95.26 |
| Darrow Hill cave (Hillsbrad) | 553/1 (top floor), 553/2 (downstairs) | 46.21,31.86 > 44.11,28.54 / 45.0,28.07 |
| Stagalbog Cave (Swamp of Sorrows) | 2623 | 66.37,76.54 > 64.07,87.93 |
| Shadowvale crypt (Tirisfal) | 99153, 91316 | 12.9,65.73 |
| Pools of Vision (Thunder Bluff) | every Apothecary Zamah and Clarice Foster step | 29.84,29.88 |

Quests.lua `pathWaypoint`: standing indoors (`IsIndoors`) within 60 yd of the step and closer to it
than to any point of its way in, the step is the goal (a login or hearth inside a cave no longer
sends you back out). Scenario `questPathIndoors`.

Left as they are: the Searing Gorge Slag Pit (7727): the reference enters through the Cauldron walkway
(49.32,43.74 > 49.58,45.49, kill spot 51.40,36.00) while the Codex text uses the north rim entrance;
check in game which is quicker. Hadrec's crypt (Desolace/Silverpine) is 20 yd in: no path needed.

## Fixes

- Clarice Foster (264): she walks around inside the Pools of Vision (24.72,22.3), not on the Spirit Rise (QuestHordeBarrens.lua).
- The Sacred Flame (1197): the Cloven Hoof comes from the Ancient Brazier (object 20807) at 42.01,31.51, not from Galak Flame Guards.
- Undead paladin Redemption (94440/94441): plans from the Scarlet camp at 79.58,55.13, turned in to Deathguard Falgan, who gives 94441; 94441 is turned in to Danitha (reference 1.6.37790). The Codex sent you back to Billmuth.

## Forever gaps filled

- Mount Hyjal (QuestHyjalData.lua): the chapter now follows the reference's 58-60 chapters in our own
  order for both factions (faction-only quests through `A()`/`H()`). New quests: 95611, 90487, 92008,
  92009, 92011, 92328, 92329 (A, elite Ghansurok), 95319, 96321, 96131, 95378, 95379, 96435, 92612,
  96209, 95006, 93773, 96930, 92171, 96931, 96939, 96964, 96978, 92702/92064/96559/93383 (A),
  93952, 92111, 93831, 91697, 93826, 93827, 93825, 95027 (A) / 92609 (H), 90702 (A), 93615,
  92015/92014/96992/92593/96494/96529/96676 (A), 92317, 96957, 92100 (optional: a chance spawn),
  96550, 90750/95218/94832/96077 (A), 96674 (A), 96145, 92147, 96252, 96296, 92500, 91883, 93617,
  92960, 96003, 96025, 95793, 96959, 97009, 97010, 92335, 96971, 90647, 93407/93547/93127 (A),
  96616/96622/91794/96998 (H), 97001/97006/97007 (H, gated on 97000).
  Not added: 93925 Beads for Brerufa (repeatable, not in the client reference); the steps mention the beads.
- 91952 The Source of the Corruption: Alliance accept at Greta (winterspring-54), optional turn-in at Ketharas.
  The Horde route leaves it out: carrying it through the Plaguelands pushed the planned-dungeon log past 20.
- 97000 Grain of Memory (Horde): optional accept at Abigail Sawyer in plaguelands-57.
- 92842 A Cousin Abroad (Alliance): optional turn-in at Quintus (pickup not found).

## Back-and-forth sweep (every zone, both factions)

questloops.py (hubs, zig-zags, late pickups) plus a return-trip check: a visit to a spot, a trip of 250+ yd
without travel steps, then a return to the same spot (within 60 yd, the whole stop within 150 yd) where every
step could have been done on the first visit (accepts with their prerequisites in, turn-ins not fed by the trip).
Both measure on the 2D map, so a cave under a spot the route passes looks "on the way" (see Sunnyglade).

Fixed:
- A searing-alt: Cyrus' A Taste of Flame proof and turn-in right after the pickup (the molt comes from Searing Gorge),
  before Dreadmaul Rock, instead of a ride back east.
- H dustwallow-40 / tanaris-41: Mok'Morokk's snuff with the Firemane kills, then the hatchlings, then strongbox and grog
  on the way west to the raptors (parts now 1, 3, 2 by objectiveIndex).
- H winterspring-55: Gregor Greystone (6029, 6030) and Jessica Redpath (5601) taken with the Everlook hand-ins,
  before the chimaera hunt west of town.
- H felwood-53 / felwood-alt: Greta and Taronn first, Maybess (west side) last.
- A mount-hyjal: Elaena and Witherbeard (92960, 95793) accepted at the fox hunt beside them (Horde order unchanged).

Reviewed and kept (the return is needed anyway, or the "return" work depends on the trip):
- Westfall Defias hand-ins (the Deadmines), Hinterlands Fraggar necklaces (Witherbark drops), Blasted Lands
  bloodmage hand-ins (the hunt), Hillsbrad "finish the skulls / tongues" catch-up steps, Loch Modan Ylva's banner
  (on the way to the south-eastern slopes), Mulgore Boarton's fish (the pole and Fishing are near Cairne's lodge),
  Tanaris-46 Zul'Farrak pickups (Gadgetzan is revisited for the Scrimshank chain), Valanaar Endaria (only Shamans
  pass her earlier), Tirisfal warlock grimoire, Rog'mar Tan'jani (beside the hand-ins).
- Riverglades (Ember, Claire): left to the Riverglades thread.
- Remaining questloops hub items are under 400 yd and mostly cross-chapter.

## Still open (next pass)

- Forever riding quests ("Learning to Ride" 97018 and the per-race "Your First ..." quests).
- Scattered Forever quests the reference has and the Codex doesn't, outside Hyjal. Alliance: 92812, 93227,
  95329, 95961, 95982, 95219, 95295, 95957, 95975, 88857, 95599, 86615, 86620, 96797, 97530, 87494, 87295,
  96798, 96799, 96811, 96812, 86577, 86611, 88813, 88821, 88884, 88917, 87492, 97986, 97987, 98109, 97536.
  Horde: 97332, 79229, 93464, 97534, 98205, 98215, 98231, 95982, 95599, 97378, 95325-95327, 98203, 87492,
  87494, 91488, 91568, 91608, 86577, 86612, 91497, 91500, 91531, 91538, 91547, 97986, 97988, 98109.

## Check in game

- Every new way in: the arrow should lead to the entrance first and then inside.
- Mount Hyjal: Moonglade trip (Dendrite upstairs, Orokai), the timed crate, Kaylaena's ledge path, the den
  elders, Jereman at the Crow Effigy, the Veteran of the Third War spawning, the Dae'gun order, the Horde
  Old Wardrobe and Undercity follow-ups.
- The Undead paladin plans spot (79.58,55.13) and Falgan's turn-in.
