# UI visuals audit, 2026-12-22

Asked for: an audit of the UI's graphics and a push to top-tier professional visuals, in a style of
the Codex's own: an adventure guide and journal with your character at the heart of the story.
Every page was drawn before and after with `tools/uishot.py` (the test client's frames; stand-in
icons and body font). Nothing here has been seen in the game yet.

## What was wrong, most visible first

1. **No material.** Windows, cards and tabs were flat rectangles with one or two pixel outlines, often
   doubled in cyan. Depth came from lines, not light.
2. **Chosen things were cyan blocks.** The open tab, rail entry and Next step shared one flat fill, the
   loudest thing on every page.
3. **Three looks at once.** The game's stretched red buttons, the parchment book and flat teal
   panels sat side by side.
4. **Paper clipped to near white**, and its shadowed ink headings looked blurred.
5. **The step window, seen most, had the least identity.** A plain box with a square banner.
6. **Progress was hard to see**: 3 px bars, many in the same colour as their track.
7. **Text collisions**: figures over figures on Crafting, Farms and Shopping, a count bubble over its
   label, the level-up banner's rule through its title, Journey figures over their discs.
8. **Unreadable labels on parchment** (check boxes and choices on Companions).
9. **Dead space**: an empty header band, a black scroll gutter, short Journey pages ending mid-window.
10. **Leather that looked like clouds**, and ornaments with gaps in the line.
11. **The auction house** had the right idea (a trading desk) and flat boxes to say it with.

## The look: the adventurer's journal

The window is a bound book: dyed leather, a brass rim with corner fittings, an engraved title plaque
and your portrait in a medallion. What you chose is a slip of vellum written in ink. What you can choose
is a label sunk in the leather. The page's one main action is polished brass. Progress is a lit fill in
a groove. The auction house keeps its console, now smoked glass boards screwed to a leather desk.

## What changed

- Painted by `tools/uiart.py`: 2 texture atlases (teal and gold), leather and vellum tiles. Two OFL fonts.
- Shared pieces in `Art.lua`; every tab, the step window, the level-up banner, pop-up cards, loot
  tracker and menus, and all eight auction house pages use them.
- Bars, chosen states, stamps, tags, seals and headings redrawn; the collisions above fixed.
- A missing file falls back to the older drawing, and the external UI theme is left as it was.

## Cost

About 10 MB of textures, of which one atlas is drawn at a time. No new timers or per-frame work.

## Left

- Only seeing it in the game will settle text sharpness at small UI scales and how the brass reads
  against bright zones.
- The Journey's seals and the class portrait use the game's icons, so the pictures show stand-ins.

## Second round (2026-12-23)

Every page drawn again and ranked. What was weakest, and what it became:

- Square icons on round seals: `waxring` and `ring` pieces, laid over the icon (`K.round`).
- Pages ending halfway: four engravings (`tools/uiplates.py`, `media/plates.tga`) at the foot of a short
  page, sepia on paper and gold on leather (`Book.scene`; only with 130 px or more to fill).
- The empty middle of the header: a brass experience bar with your chapter.
- Trainer timeline boxes: brass studs; the level you look at is lit. The Road Ahead's chosen card has
  a lit rim, and the chosen rows of the Item Book and Tips are slips of vellum like every other choice.
- The game's grey search boxes: slots in the leather, rimmed gold while you type (`A.dressEdit`).
- Dark tick boxes on paper: drawn in ink (`tickOff`, `tickOn`).
- Tabs snapping: the new page fades in over 0.16 s (one alpha a frame, then the timer stops).
- The bare Deals page, the unreadable "You" on the journal's maps, uneven page margins.

Cost: 2 MB of textures.

## Third round (2026-12-23): the Journey first

- Fifteen more engravings: `media/lands.tga` (forest, snow, gloom, plains, desert, jungle, swamp, city) and
  `media/scenes.tga` (coast, fire, blight, armory, trophies, desk, tavern). A land's climate picks its
  engraving (`J.landPlate`): it opens every chapter, sits on the cover and on the Map's land card, and in
  the corner of the current step's sheet on the Quests tab. Each Journey page closes with its own scenes.
- Square icons on paper: round `token` rims in brass, `tokenTint` for an item's quality or a fall.
- Flat bars on paper: a groove pressed into the sheet with a lit fill (`X.meter`).
- The road to 60, the bond ladder, the Story filters, the level charts and the fellowship banner
  (`cloth` tinted by its colours, `clothTrim` over it) redrawn.
- This Level's talent sheet has an armory in its empty corner; Loot's mismatched backdrop is gone.

Cost: 8 MB of textures (two sheets of 4 MB, loaded when a page first shows one). No per-frame work.

## Fourth round (2026-12-23): the storybook

Asked for: more unique graphics in the storybook, more flavor text, events and variety.

- `tools/uitales.py` paints six new sheets: `tales` and `deeds` (16 woodcut scenes), `beasts` (16 creature portraits), `crests` (nine class shields, seven emblems), `letters` (an illuminated alphabet) and `borders` (16 bands). White on clear, tinted in game, drawn through `Book.plate` and `Book.cell`; without them the pages are as they were.
- Story: a picture with a caption for each chapter's weightiest moment (never the one its neighbour shows), a border for the land, illuminated capitals, a prologue by race and class, an interlude before every later part, a contents page in parts with thumbnails. Page numbers moved: the prologue is pages 4 and 5.
- New page: Bestiary. New moments: reading, crossing, homecoming, stand, giant, unbroken, ghostwalk, vigil, stride, beast. All from events the client sends; the kind of a foe comes from your target, else its name (English).
- Limits: only foes that give experience count (the client's kill line is the source), so grey foes don't. Not checked in game: ITEM_TEXT_READY and the creature type calls on Forever, and the art at small UI scales.

## Fifth round (2026-12-23): the Story pages

Read every chapter as drawn: the same few pictures came round, every page had one layout, and the prose was the only story on it.

- `tools/uisagas.py` paints four sheets, 32 woodcuts: `foes` (eight shapes), `sagas` (second versions of the commonest scenes), `wonders` and `marvels` (sixteen sights).
- JourneyFables.lua: a short tale of the chapter's biggest moment and what people were overheard saying. Three page designs take turns; blank paper closes with the part's emblem.
- JourneyWonders.lua: wonders, audiences, paybacks, strangers' blessings, meals, long falls, days away; three Trophies cards.
- Found on the way: anything turned by the level alone repeats when the page design does (every 3 levels) in a pool of three.

Cost: 16 MB of textures, each 4 MB sheet loaded when a page first shows one. Polling: `IsFalling` four times a second, buffs every 10 s out of combat.
Not checked in game: `IsFalling`, the buff names and the subzone names on Forever.
