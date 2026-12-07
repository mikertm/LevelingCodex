# Chapter chaining audit (2026-12-07)

How a finished chapter moves on (Quests.lua `chainChapter` / `Q.nextChapter`), checked against
every chapter of both routes.

## How it works

- Main-route chapters never need it: the route walks from one main chapter into the next by itself.
  The chain only steps in when the chapter you were playing has no step left: an alternate (the
  Riverglades, Loch Modan, Darkshore, the 50-60 alternates...), or the last main chapter with work.
- Not at 60 (the end card stays), not while you look back at a step, not outside normal guidance,
  and not while a step of the chapter waits (a start item, a skill). Since this audit, a chapter
  finished just before a /reload chains too (the saved place's chapter counts as being played).

## Problems found and fixed

1. **The main-route fallback never fired for alternates.** It looked for a main chapter *after* the
   ended one in the chapter list, but alternates sit at the end of that list (Alliance: all the
   30-60 alternates; Horde: the Riverglades chapters at 67-73), so there was nothing after them.
   Now an alternate rejoins the main route wherever it fits your level; a main chapter still only
   goes forward.
2. **A first suggestion still too high slid down the list.** Loch Modan (11-18) lists Wetlands
   (20-25) first; finished at 16-17, the next suggestion with work was Ashenvale, over the sea. Now a
   first suggestion that is still above you (or whose quests aren't open yet) sends you to the main
   route at your level (Westfall); at 18 it takes the Wetlands. A suggestion you already finished is
   passed over as before.
3. **A /reload right after finishing a chapter** left the step window empty with only the suggestion
   button. Now it chains on login too.

## Checked and fine

- Every `suggest` ID on both routes names a real chapter (section and step suggestions).
- No loops: a chapter you finished has no work, so two chapters that suggest each other (Horde
  Bolderok and East Sea) can't bounce.
- Same-zone chapters chain in order: Farholde -> Sunnyglade, Rog'mar -> Bolderok -> East Sea.

## Left as it is (judgement calls)

- An alternate that rejoins the main route further on skips main chapters in between: Sunnyglade
  (40-46) goes to Feralas 44, past Desolace 40, Badlands 41, STV 41 and Tanaris 43. That follows
  the chapter's own first suggestion; the skipped pickups stay under Missed quests.

## Where each alternate goes (at its last two levels, assuming the target has work left)

```
A loch-modan               at 17: -> westfall (main route)
A loch-modan               at 18: -> wetlands-early (first suggestion)
A darkshore                at 19: -> ashenvale-early (first suggestion)
A darkshore                at 20: -> ashenvale-early (first suggestion)
A ashenvale-early          at 23: -> stonetalon (first suggestion)
A ashenvale-early          at 24: -> stonetalon (first suggestion)
A stonetalon               at 27: -> ashenvale-late (first suggestion)
A stonetalon               at 28: -> ashenvale-late (first suggestion)
A ashenvale-late           at 29: -> darkshire-30 (first suggestion)
A ashenvale-late           at 30: -> darkshire-30 (first suggestion)
A wetlands-early           at 24: -> duskwood (first suggestion)
A wetlands-early           at 25: -> duskwood (first suggestion)
A redridge-late            at 28: -> duskwood-late (first suggestion)
A redridge-late            at 29: -> duskwood-late (first suggestion)
A duskwood-late            at 29: -> darkshire-30 (first suggestion)
A duskwood-late            at 30: -> darkshire-30 (first suggestion)
A southshore               at 29: -> darkshire-30 (first suggestion)
A southshore               at 30: -> darkshire-30 (first suggestion)
A riverglades-farholde     at 40: -> riverglades-shroud (first suggestion)
A riverglades-farholde     at 41: -> riverglades-shroud (first suggestion)
A riverglades-shroud       at 45: -> feralas-44 (first suggestion)
A riverglades-shroud       at 46: -> feralas-44 (first suggestion)
A stv-30                   at 34: -> needles-33 (first suggestion)
A stv-30                   at 35: -> needles-33 (first suggestion)
A theramore-33             at 36: -> desolace-35 (first suggestion)
A theramore-33             at 37: -> desolace-35 (first suggestion)
A shendralas               at 45: -> feralas-44 (first suggestion)
A shendralas               at 46: -> feralas-44 (first suggestion)
A searing-gorge            at 49: -> ungoro-49 (first suggestion)
A searing-gorge            at 50: -> ungoro-49 (first suggestion)
A blasted-lands-47         at 49: -> ungoro-49 (first suggestion)
A blasted-lands-47         at 50: -> ungoro-49 (first suggestion)
A azshara-alt              at 53: -> ungoro-53 (first suggestion)
A azshara-alt              at 54: -> ungoro-53 (first suggestion)
A searing-alt              at 55: -> steppes-56 (first suggestion)
A searing-alt              at 56: -> steppes-56 (first suggestion)
A winterspring-alt         at 59: -> mount-hyjal (first suggestion)
A winterspring-alt         at 60: -> mount-hyjal (first suggestion)
A silithus-alt             at 59: -> winterspring-alt (first suggestion)
A silithus-alt             at 60: -> winterspring-alt (first suggestion)
A powderfuse-shipping      at 46: -> tanaris-43 (first suggestion)
A powderfuse-shipping      at 47: -> tanaris-43 (first suggestion)
A desolace-gelkis          at 44: -> desolace-40 (first suggestion)
A desolace-gelkis          at 45: -> shendralas (first suggestion)
A mount-hyjal              at 59: -> silithus-59 (first suggestion)
A mount-hyjal              at 60: -> silithus-59 (first suggestion)
H silverpine-early         at 14: -> crossroads (first suggestion)
H silverpine-early         at 15: -> crossroads (first suggestion)
H shimmering-flats         at 30: -> hillsbrad-30 (first suggestion)
H shimmering-flats         at 31: -> hillsbrad-30 (first suggestion)
H stv-30                   at 33: -> flats-33 (first suggestion)
H stv-30                   at 34: -> flats-33 (first suggestion)
H desolace-31              at 35: -> flats-33 (first suggestion)
H desolace-31              at 36: -> flats-33 (first suggestion)
H dustwallow-33            at 36: -> desolace-34 (first suggestion)
H dustwallow-33            at 37: -> desolace-34 (first suggestion)
H badlands-37              at 39: -> arathi-38 (first suggestion)
H badlands-37              at 40: -> arathi-38 (first suggestion)
H dustwallow-40            at 45: -> feralas-43 (first suggestion)
H dustwallow-40            at 46: -> feralas-43 (first suggestion)
H searing-45               at 49: -> hinterlands-48 (first suggestion)
H searing-45               at 50: -> hinterlands-48 (first suggestion)
H blasted-47               at 49: -> feralas-49 (first suggestion)
H blasted-47               at 50: -> feralas-49 (first suggestion)
H ungoro-48                at 49: -> feralas-49 (first suggestion)
H ungoro-48                at 50: -> feralas-49 (first suggestion)
H searing-alt              at 52: -> azshara-52 (first suggestion)
H searing-alt              at 53: -> azshara-52 (first suggestion)
H azshara-alt              at 53: -> felwood-53 (first suggestion)
H azshara-alt              at 54: -> felwood-53 (first suggestion)
H ungoro-alt               at 55: -> winterspring-55 (first suggestion)
H ungoro-alt               at 56: -> winterspring-55 (first suggestion)
H felwood-alt              at 55: -> ungoro-54 (first suggestion)
H felwood-alt              at 56: -> ungoro-54 (first suggestion)
H plaguelands-alt          at 57: -> silithus-58 (first suggestion)
H plaguelands-alt          at 58: -> silithus-58 (first suggestion)
H silithus-alt             at 59: -> winterspring-alt (first suggestion)
H silithus-alt             at 60: -> winterspring-alt (first suggestion)
H winterspring-alt         at 59: -> mount-hyjal (first suggestion)
H winterspring-alt         at 60: -> mount-hyjal (first suggestion)
H riverglades-rogmar       at 40: -> riverglades-bolderok (first suggestion)
H riverglades-rogmar       at 41: -> riverglades-bolderok (first suggestion)
H riverglades-bolderok     at 45: -> riverglades-eastsea (first suggestion)
H riverglades-bolderok     at 46: -> riverglades-eastsea (first suggestion)
H riverglades-eastsea      at 44: -> riverglades-bolderok (first suggestion)
H riverglades-eastsea      at 45: -> riverglades-bolderok (first suggestion)
H shendralas-pylons        at 45: -> feralas-43 (first suggestion)
H shendralas-pylons        at 46: -> feralas-43 (first suggestion)
H powderfuse-shipping      at 46: -> tanaris-46 (first suggestion)
H powderfuse-shipping      at 47: -> tanaris-46 (first suggestion)
H desolace-gelkis          at 44: -> swamp-41 (first suggestion)
H desolace-gelkis          at 45: -> swamp-41 (first suggestion)
H ungoro-pylons            at 58: -> ungoro-alt (first suggestion)
H ungoro-pylons            at 59: -> ungoro-alt (first suggestion)
H mount-hyjal              at 59: -> silithus-59 (first suggestion)
H mount-hyjal              at 60: -> silithus-59 (first suggestion)
```

## Every chapter's suggestions

```
===== ALLIANCE
  0 main         northshire                   1-5  suggest=[]  nextmain=elwynn
  1 main         elwynn                       6-12  suggest=[]  nextmain=coldridge
  2 main         coldridge                    1-6  suggest=[]  nextmain=dunmorogh
  3 main         dunmorogh                    6-12  suggest=[]  nextmain=shadowglen
  4 main         shadowglen                   1-6  suggest=[]  nextmain=teldrassil
  5 main         teldrassil                   6-12  suggest=[]  nextmain=zephras
  6 main         zephras                      1-5  suggest=[]  nextmain=shendar
  7 main         shendar                      5-8  suggest=[]  nextmain=valanaar
  8 main         valanaar                     8-13  suggest=[]  nextmain=westfall
  9 main         westfall                     12-18  suggest=[]  nextmain=lakeshire
 10 main         lakeshire                    17-22  suggest=['ashenvale-early(18-24,ALT)', 'wetlands-early(20-25,ALT)', 'redridge-late(23-29,ALT)']  nextmain=duskwood
 11 main         duskwood                     21-27  suggest=['duskwood-late(25-30,ALT)', 'redridge-late(23-29,ALT)', 'ashenvale-late(24-30,ALT)']  nextmain=wetlands
 12 main         wetlands                     26-30  suggest=['southshore(27-30,ALT)', 'duskwood-late(25-30,ALT)', 'ashenvale-late(24-30,ALT)']  nextmain=darkshire-30
 13 ALT          loch-modan                   11-18  suggest=['wetlands-early(20-25,ALT)', 'ashenvale-early(18-24,ALT)', 'wetlands(26-30)', 'duskwood(21-27)', 'lakeshire(17-22)', 'westfall(12-18)', 'darkshore(12-20,ALT)']  nextmain=darkshire-30
 14 ALT          darkshore                    12-20  suggest=['ashenvale-early(18-24,ALT)', 'wetlands-early(20-25,ALT)', 'stonetalon(22-28,ALT)', 'wetlands(26-30)', 'duskwood(21-27)', 'lakeshire(17-22)', 'westfall(12-18)', 'loch-modan(11-18,ALT)']  nextmain=darkshire-30
 15 ALT          ashenvale-early              18-24  suggest=['stonetalon(22-28,ALT)', 'ashenvale-late(24-30,ALT)', 'wetlands-early(20-25,ALT)', 'lakeshire(17-22)', 'duskwood(21-27)']  nextmain=darkshire-30
 16 ALT          stonetalon                   22-28  suggest=['ashenvale-late(24-30,ALT)', 'wetlands-early(20-25,ALT)', 'duskwood(21-27)', 'redridge-late(23-29,ALT)', 'wetlands(26-30)']  nextmain=darkshire-30
 17 ALT          ashenvale-late               24-30  suggest=['darkshire-30(30-32)', 'wetlands(26-30)', 'southshore(27-30,ALT)', 'duskwood-late(25-30,ALT)', 'redridge-late(23-29,ALT)', 'stonetalon(22-28,ALT)']  nextmain=darkshire-30
 18 ALT          wetlands-early               20-25  suggest=['duskwood(21-27)', 'redridge-late(23-29,ALT)', 'ashenvale-late(24-30,ALT)', 'wetlands(26-30)', 'duskwood-late(25-30,ALT)']  nextmain=darkshire-30
 19 ALT/manual   redridge-late                23-29  suggest=['duskwood-late(25-30,ALT)', 'duskwood(21-27)', 'wetlands-early(20-25,ALT)', 'wetlands(26-30)', 'southshore(27-30,ALT)', 'ashenvale-late(24-30,ALT)']  nextmain=darkshire-30
 20 ALT/manual   duskwood-late                25-30  suggest=['darkshire-30(30-32)', 'wetlands(26-30)', 'southshore(27-30,ALT)', 'ashenvale-late(24-30,ALT)', 'redridge-late(23-29,ALT)']  nextmain=darkshire-30
 21 ALT          southshore                   27-30  suggest=['darkshire-30(30-32)', 'wetlands(26-30)', 'duskwood-late(25-30,ALT)', 'ashenvale-late(24-30,ALT)']  nextmain=darkshire-30
 22 main         darkshire-30                 30-32  suggest=['stv-30(30-35,ALT)', 'theramore-33(33-37,ALT)']  nextmain=hillsbrad-32
 23 main         hillsbrad-32                 31-34  suggest=['theramore-33(33-37,ALT)', 'stv-30(30-35,ALT)']  nextmain=needles-33
 24 main         needles-33                   33-35  suggest=['theramore-33(33-37,ALT)', 'stv-30(30-35,ALT)']  nextmain=desolace-35
 25 ALT          riverglades-farholde         36-41  suggest=['riverglades-shroud(40-46,ALT)', 'dustwallow-40(40-41)']  nextmain=desolace-35
 26 ALT          riverglades-shroud           40-46  suggest=['feralas-44(44-48)', 'searing-gorge(45-50,ALT)', 'shendralas(40-46,ALT)', 'powderfuse-shipping(40-47,ALT)']  nextmain=desolace-35
 27 main         desolace-35                  35-37  suggest=['riverglades-farholde(36-41,ALT)', 'theramore-33(33-37,ALT)', 'desolace-gelkis(37-45,ALT)']  nextmain=stv-36
 28 main         stv-36                       36-38  suggest=['stv-30(30-35,ALT)', 'riverglades-farholde(36-41,ALT)']  nextmain=swamp-38
 29 main         swamp-38                     38-39  suggest=['riverglades-farholde(36-41,ALT)']  nextmain=arathi-39
 30 main         arathi-39                    39-40  suggest=['riverglades-farholde(36-41,ALT)', 'riverglades-shroud(40-46,ALT)']  nextmain=dustwallow-40
 31 main         dustwallow-40                40-41  suggest=['riverglades-shroud(40-46,ALT)']  nextmain=desolace-40
 32 ALT          stv-30                       30-35  suggest=['needles-33(33-35)', 'theramore-33(33-37,ALT)', 'stv-36(36-38)']  nextmain=desolace-40
 33 ALT          theramore-33                 33-37  suggest=['desolace-35(35-37)', 'stv-36(36-38)', 'riverglades-farholde(36-41,ALT)']  nextmain=desolace-40
 34 main         desolace-40                  40-41  suggest=['badlands-41(41-42)', 'shendralas(40-46,ALT)', 'desolace-gelkis(37-45,ALT)']  nextmain=badlands-41
 35 main         badlands-41                  41-42  suggest=['stv-41(41-43)', 'searing-gorge(45-50,ALT)', 'riverglades-shroud(40-46,ALT)']  nextmain=stv-41
 36 main         stv-41                       41-43  suggest=['tanaris-43(43-44)', 'shendralas(40-46,ALT)']  nextmain=tanaris-43
 37 main         tanaris-43                   43-44  suggest=['feralas-44(44-48)', 'shendralas(40-46,ALT)']  nextmain=feralas-44
 38 main         feralas-44                   44-48  suggest=['hinterlands-48(48-49)', 'searing-gorge(45-50,ALT)', 'blasted-lands-47(47-50,ALT)']  nextmain=hinterlands-48
 39 main         hinterlands-48               48-49  suggest=['ungoro-49(49-50)', 'searing-gorge(45-50,ALT)', 'blasted-lands-47(47-50,ALT)']  nextmain=ungoro-49
 40 main         ungoro-49                    49-50  suggest=['stv-50(50-50)', 'azshara-alt(50-54,ALT)', 'searing-alt(50-56,ALT)']  nextmain=stv-50
 41 ALT          shendralas                   40-46  suggest=['feralas-44(44-48)', 'searing-gorge(45-50,ALT)']  nextmain=stv-50
 42 ALT          searing-gorge                45-50  suggest=['ungoro-49(49-50)', 'blasted-lands-47(47-50,ALT)']  nextmain=stv-50
 43 ALT          blasted-lands-47             47-50  suggest=['ungoro-49(49-50)']  nextmain=stv-50
 44 main         stv-50                       50-50  suggest=['searing-alt(50-56,ALT)', 'azshara-alt(50-54,ALT)']  nextmain=searing-50
 45 main         searing-50                   50-51  suggest=['azshara-alt(50-54,ALT)']  nextmain=blasted-51
 46 main         blasted-51                   51-51  suggest=['searing-alt(50-56,ALT)', 'azshara-alt(50-54,ALT)']  nextmain=wpl-51
 47 main         wpl-51                       51-52  suggest=['searing-alt(50-56,ALT)', 'azshara-alt(50-54,ALT)']  nextmain=felwood-52
 48 main         felwood-52                   52-52  suggest=['azshara-alt(50-54,ALT)', 'searing-alt(50-56,ALT)']  nextmain=feralas-52
 49 main         feralas-52                   52-53  suggest=['azshara-alt(50-54,ALT)', 'searing-alt(50-56,ALT)']  nextmain=azshara-53
 50 main         azshara-53                   53-53  suggest=['searing-alt(50-56,ALT)']  nextmain=ungoro-53
 51 main         ungoro-53                    53-54  suggest=['searing-alt(50-56,ALT)', 'winterspring-alt(55-60,ALT)']  nextmain=winterspring-54
 52 main         winterspring-54              54-55  suggest=['searing-alt(50-56,ALT)', 'winterspring-alt(55-60,ALT)']  nextmain=winterspring-55
 53 main         winterspring-55              55-56  suggest=['mount-hyjal(57-60,ALT)', 'silithus-alt(55-60,ALT)', 'searing-alt(50-56,ALT)']  nextmain=steppes-56
 54 main         steppes-56                   56-57  suggest=['silithus-alt(55-60,ALT)', 'winterspring-alt(55-60,ALT)']  nextmain=plaguelands-57
 55 main         plaguelands-57               57-58  suggest=['silithus-alt(55-60,ALT)', 'winterspring-alt(55-60,ALT)']  nextmain=plaguelands-58
 56 main         plaguelands-58               58-59  suggest=['silithus-alt(55-60,ALT)', 'winterspring-alt(55-60,ALT)']  nextmain=silithus-59
 57 main         silithus-59                  59-59  suggest=['mount-hyjal(57-60,ALT)', 'winterspring-alt(55-60,ALT)']  nextmain=silithus-60
 58 main         silithus-60                  59-60  suggest=['winterspring-alt(55-60,ALT)', 'silithus-alt(55-60,ALT)']  nextmain=None
 59 ALT/manual   azshara-alt                  50-54  suggest=['ungoro-53(53-54)', 'searing-alt(50-56,ALT)']  nextmain=None
 60 ALT/manual   searing-alt                  50-56  suggest=['steppes-56(56-57)', 'winterspring-alt(55-60,ALT)', 'silithus-alt(55-60,ALT)']  nextmain=None
 61 ALT/manual   winterspring-alt             55-60  suggest=['mount-hyjal(57-60,ALT)', 'silithus-alt(55-60,ALT)', 'silithus-60(59-60)']  nextmain=None
 62 ALT/manual   silithus-alt                 55-60  suggest=['winterspring-alt(55-60,ALT)', 'silithus-60(59-60)']  nextmain=None
104 ALT/manual   powderfuse-shipping          40-47  suggest=['tanaris-43(43-44)', 'riverglades-shroud(40-46,ALT)']  nextmain=None
105 ALT/manual   desolace-gelkis              37-45  suggest=['desolace-40(40-41)', 'shendralas(40-46,ALT)']  nextmain=None
106 ALT          mount-hyjal                  57-60  suggest=['silithus-59(59-59)', 'silithus-alt(55-60,ALT)', 'winterspring-alt(55-60,ALT)']  nextmain=None
===== HORDE
  0 main         valley-of-trials             1-6  suggest=[]  nextmain=durotar
  1 main         durotar                      6-10  suggest=[]  nextmain=northern-durotar
  2 main         northern-durotar             10-12  suggest=['crossroads(12-15)', 'silverpine-early(12-15,ALT)']  nextmain=camp-narache
  3 main         camp-narache                 1-6  suggest=[]  nextmain=mulgore
  4 main         mulgore                      6-12  suggest=['crossroads(12-15)', 'silverpine-early(12-15,ALT)']  nextmain=deathknell
  5 main         deathknell                   1-6  suggest=[]  nextmain=tirisfal
  6 main         tirisfal                     6-12  suggest=[]  nextmain=silverpine
  7 main         silverpine                   12-15  suggest=[]  nextmain=zephras
  8 ALT          silverpine-early             12-15  suggest=['crossroads(12-15)']  nextmain=zephras
  9 main         zephras                      1-5  suggest=[]  nextmain=shendar
 10 main         shendar                      5-9  suggest=[]  nextmain=valanaar
 11 main         valanaar                     9-12  suggest=['crossroads(12-15)', 'silverpine-early(12-15,ALT)']  nextmain=crossroads
 12 main         crossroads                   12-15  suggest=[]  nextmain=barrens-north
 13 main         barrens-north                15-16  suggest=[]  nextmain=barrens-south
 14 main         barrens-south                16-18  suggest=[]  nextmain=sun-rock
 15 main         sun-rock                     18-21  suggest=[]  nextmain=zoramgar
 16 main         zoramgar                     21-22  suggest=[]  nextmain=sepulcher
 18 main         sepulcher                    22-23  suggest=[]  nextmain=hillsbrad
 19 main         hillsbrad                    23-25  suggest=[]  nextmain=camp-taurajo
 20 main         camp-taurajo                 25-26  suggest=[]  nextmain=stonetalon-sunrock
 21 main         stonetalon-sunrock           25-27  suggest=[]  nextmain=ashenvale-splintertree
 22 main         ashenvale-splintertree       26-28  suggest=[]  nextmain=thousand-needles
 23 main         thousand-needles             28-30  suggest=['shimmering-flats(29-31,ALT)', 'stv-30(30-34,ALT)', 'desolace-31(31-36,ALT)']  nextmain=hillsbrad-30
 24 ALT          shimmering-flats             29-31  suggest=['hillsbrad-30(30-33)', 'stv-30(30-34,ALT)', 'desolace-31(31-36,ALT)']  nextmain=hillsbrad-30
 25 main         hillsbrad-30                 30-33  suggest=['flats-33(33-34)', 'dustwallow-33(33-37,ALT)']  nextmain=flats-33
 26 main         flats-33                     33-34  suggest=['desolace-34(34-36)', 'dustwallow-33(33-37,ALT)']  nextmain=desolace-34
 27 main         desolace-34                  34-36  suggest=['stv-35(35-37)', 'dustwallow-33(33-37,ALT)', 'desolace-gelkis(37-45,ALT)']  nextmain=stv-35
 28 main         stv-35                       35-37  suggest=['dustwallow-37(37-38)', 'badlands-37(37-40,ALT)', 'riverglades-rogmar(36-41,ALT)']  nextmain=dustwallow-37
 29 main         dustwallow-37                37-38  suggest=['arathi-38(38-39)', 'badlands-37(37-40,ALT)', 'riverglades-rogmar(36-41,ALT)']  nextmain=arathi-38
 30 main         arathi-38                    38-39  suggest=['badlands-39(39-40)', 'riverglades-rogmar(36-41,ALT)']  nextmain=badlands-39
 31 main         badlands-39                  39-40  suggest=['stv-40(40-41)', 'dustwallow-40(40-46,ALT)', 'riverglades-rogmar(36-41,ALT)']  nextmain=stv-40
 32 ALT          stv-30                       30-34  suggest=['flats-33(33-34)', 'desolace-34(34-36)', 'dustwallow-33(33-37,ALT)']  nextmain=stv-40
 33 ALT          desolace-31                  31-36  suggest=['flats-33(33-34)', 'stv-35(35-37)', 'dustwallow-33(33-37,ALT)']  nextmain=stv-40
 34 ALT          dustwallow-33                33-37  suggest=['desolace-34(34-36)', 'stv-35(35-37)', 'arathi-38(38-39)']  nextmain=stv-40
 35 ALT          badlands-37                  37-40  suggest=['arathi-38(38-39)', 'stv-40(40-41)']  nextmain=stv-40
 36 main         stv-40                       40-41  suggest=['swamp-41(41-42)', 'dustwallow-40(40-46,ALT)', 'riverglades-bolderok(41-46,ALT)']  nextmain=swamp-41
 37 main         swamp-41                     41-42  suggest=['desolace-41(41-41)', 'dustwallow-40(40-46,ALT)', 'riverglades-bolderok(41-46,ALT)', 'riverglades-eastsea(41-45,ALT)', 'desolace-gelkis(37-45,ALT)']  nextmain=desolace-41
 38 main         desolace-41                  41-41  suggest=['tanaris-41(41-43)', 'dustwallow-40(40-46,ALT)', 'shendralas-pylons(41-46,ALT)']  nextmain=tanaris-41
 39 main         tanaris-41                   41-43  suggest=['feralas-43(43-45)', 'dustwallow-40(40-46,ALT)', 'riverglades-eastsea(41-45,ALT)', 'shendralas-pylons(41-46,ALT)']  nextmain=feralas-43
 40 main         feralas-43                   43-45  suggest=['stv-44(44-45)', 'searing-45(45-50,ALT)', 'dustwallow-40(40-46,ALT)', 'shendralas-pylons(41-46,ALT)']  nextmain=stv-44
 41 main         stv-44                       44-45  suggest=['swamp-45(45-46)', 'searing-45(45-50,ALT)']  nextmain=swamp-45
 42 main         swamp-45                     45-46  suggest=['tanaris-46(46-48)', 'searing-45(45-50,ALT)']  nextmain=tanaris-46
 43 main         tanaris-46                   46-48  suggest=['hinterlands-48(48-49)', 'searing-45(45-50,ALT)', 'blasted-47(47-50,ALT)', 'ungoro-48(48-50,ALT)']  nextmain=hinterlands-48
 44 main         hinterlands-48               48-49  suggest=['feralas-49(49-50)', 'ungoro-48(48-50,ALT)', 'blasted-47(47-50,ALT)']  nextmain=feralas-49
 45 main         feralas-49                   49-50  suggest=['blasted-50(50-51)', 'searing-alt(50-53,ALT)', 'ungoro-alt(50-56,ALT)', 'azshara-alt(51-54,ALT)']  nextmain=blasted-50
 46 ALT          dustwallow-40                40-46  suggest=['feralas-43(43-45)', 'tanaris-41(41-43)']  nextmain=blasted-50
 47 ALT          searing-45                   45-50  suggest=['hinterlands-48(48-49)', 'feralas-49(49-50)', 'ungoro-48(48-50,ALT)', 'blasted-50(50-51)', 'searing-alt(50-53,ALT)']  nextmain=blasted-50
 48 ALT          blasted-47                   47-50  suggest=['feralas-49(49-50)', 'ungoro-48(48-50,ALT)', 'blasted-50(50-51)']  nextmain=blasted-50
 49 ALT          ungoro-48                    48-50  suggest=['feralas-49(49-50)', 'blasted-50(50-51)', 'ungoro-alt(50-56,ALT)']  nextmain=blasted-50
 50 main         blasted-50                   50-51  suggest=['searing-alt(50-53,ALT)', 'azshara-alt(51-54,ALT)']  nextmain=searing-51
 51 main         searing-51                   51-52  suggest=['azshara-alt(51-54,ALT)', 'ungoro-alt(50-56,ALT)']  nextmain=azshara-52
 52 main         azshara-52                   52-53  suggest=['felwood-alt(52-56,ALT)', 'ungoro-alt(50-56,ALT)']  nextmain=felwood-53
 53 main         felwood-53                   53-54  suggest=['ungoro-alt(50-56,ALT)', 'plaguelands-alt(53-58,ALT)']  nextmain=ungoro-54
 54 main         ungoro-54                    54-55  suggest=['felwood-alt(52-56,ALT)', 'plaguelands-alt(53-58,ALT)', 'ungoro-pylons(53-59,ALT)']  nextmain=winterspring-55
 55 main         winterspring-55              55-56  suggest=['mount-hyjal(57-60,ALT)', 'plaguelands-alt(53-58,ALT)', 'winterspring-alt(55-60,ALT)']  nextmain=plaguelands-56
 56 main         plaguelands-56               56-57  suggest=['silithus-alt(55-60,ALT)', 'winterspring-alt(55-60,ALT)']  nextmain=plaguelands-57
 57 main         plaguelands-57               57-58  suggest=['silithus-alt(55-60,ALT)', 'winterspring-alt(55-60,ALT)']  nextmain=silithus-58
 58 main         silithus-58                  58-59  suggest=['mount-hyjal(57-60,ALT)', 'silithus-alt(55-60,ALT)', 'winterspring-alt(55-60,ALT)']  nextmain=silithus-59
 59 main         silithus-59                  59-60  suggest=['winterspring-alt(55-60,ALT)', 'silithus-alt(55-60,ALT)', 'plaguelands-alt(53-58,ALT)']  nextmain=None
 60 ALT/manual   searing-alt                  50-53  suggest=['azshara-52(52-53)', 'azshara-alt(51-54,ALT)']  nextmain=None
 61 ALT/manual   azshara-alt                  51-54  suggest=['felwood-53(53-54)', 'felwood-alt(52-56,ALT)']  nextmain=None
 62 ALT/manual   ungoro-alt                   50-56  suggest=['winterspring-55(55-56)', 'plaguelands-alt(53-58,ALT)', 'ungoro-pylons(53-59,ALT)']  nextmain=None
 63 ALT/manual   felwood-alt                  52-56  suggest=['ungoro-54(54-55)', 'ungoro-alt(50-56,ALT)']  nextmain=None
 64 ALT/manual   plaguelands-alt              53-58  suggest=['silithus-58(58-59)', 'winterspring-alt(55-60,ALT)', 'silithus-alt(55-60,ALT)']  nextmain=None
 65 ALT/manual   silithus-alt                 55-60  suggest=['winterspring-alt(55-60,ALT)', 'silithus-59(59-60)']  nextmain=None
 66 ALT/manual   winterspring-alt             55-60  suggest=['mount-hyjal(57-60,ALT)', 'silithus-alt(55-60,ALT)', 'silithus-59(59-60)']  nextmain=None
 67 ALT          riverglades-rogmar           36-41  suggest=['riverglades-bolderok(41-46,ALT)', 'riverglades-eastsea(41-45,ALT)', 'stv-40(40-41)', 'swamp-41(41-42)', 'tanaris-41(41-43)', 'feralas-43(43-45)']  nextmain=None
 68 ALT          riverglades-bolderok         41-46  suggest=['riverglades-eastsea(41-45,ALT)', 'feralas-43(43-45)', 'stv-44(44-45)', 'swamp-45(45-46)', 'tanaris-46(46-48)']  nextmain=None
 69 ALT          riverglades-eastsea          41-45  suggest=['riverglades-bolderok(41-46,ALT)', 'shendralas-pylons(41-46,ALT)', 'feralas-43(43-45)', 'stv-44(44-45)', 'swamp-45(45-46)', 'powderfuse-shipping(40-47,ALT)']  nextmain=None
 70 ALT          shendralas-pylons            41-46  suggest=['feralas-43(43-45)', 'stv-44(44-45)', 'swamp-45(45-46)', 'tanaris-46(46-48)']  nextmain=None
 72 ALT/manual   powderfuse-shipping          40-47  suggest=['tanaris-46(46-48)', 'riverglades-eastsea(41-45,ALT)']  nextmain=None
 73 ALT/manual   desolace-gelkis              37-45  suggest=['swamp-41(41-42)', 'desolace-41(41-41)']  nextmain=None
 74 ALT/manual   ungoro-pylons                53-59  suggest=['ungoro-alt(50-56,ALT)', 'winterspring-55(55-56)']  nextmain=None
 75 ALT          mount-hyjal                  57-60  suggest=['silithus-59(59-60)', 'silithus-alt(55-60,ALT)', 'winterspring-alt(55-60,ALT)']  nextmain=None

```
