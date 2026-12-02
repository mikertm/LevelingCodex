# Leveling Codex Add-on API: tabs and Journey entries

Other WoW: Forever addons can add their own **tab to the /codex window** and write into the **Journey storybook**: moments in the story, a page of their own and a section on the Trophies page. Everything goes through the global `LevelingCodexAPI` (the same table as the [guide pack API](GUIDE_PACK_API.md)).

API versions: tabs **1**, Journey **1** (Leveling Codex 0.37.0 and newer). Check `LevelingCodexAPI.TAB_API_VERSION` and `LevelingCodexAPI.JOURNEY_API_VERSION` before you register.

Two promises hold for every call:

- **Checked input, plain answers.** Every `Register...` call returns `true`, or `false, firstProblem, allProblems` naming the field and what to change (`layout is "grid"; use one of page, canvas`). Unknown fields are ignored and listed as warnings. In game, `/codex tabs` lists every tab and Journey part with its problems.
- **Your errors stay yours.** Codex runs every function you hand it in `pcall`. A tab that errors shows its own error card with **Try again** (after 3 errors it stays on the card until clicked); a Journey page or Trophies section that errors shows one line on its sheet. The chat names the error once a session. The rest of the Codex keeps working.

## Quick start

Copy [`docs/addon-api-example/MyCodexTab`](docs/addon-api-example/MyCodexTab) into `World of Warcraft\_forever_\Interface\AddOns\`, rename the folder, the `.toc` and the ids, and change it. It adds a **Coin Purse** tab, a Journey moment the first time you gain a gold in one go, and a **LUCKY COINS** section on the Trophies page.

```toc
## Interface: 16001
## Title: My Codex Tab
## Dependencies: LevelingCodex
## OptionalDeps: LevelingCodex_Journey
Tab.lua
```

`## OptionalDeps: LevelingCodex_Journey` loads you after the Journey module when it's there. You don't strictly need it: Journey registrations and entries made before the module loads wait for it.

Restart the game after adding or changing a `.toc` (a `/reload` is enough for Lua changes).

## Tabs

```lua
local api = LevelingCodexAPI
if not api or (api.TAB_API_VERSION or 0) < 1 then return end

local ok, why = api.RegisterTab("MyCodexTab", {
    apiVersion = 1,
    title = "Coin Purse",              -- the tab's name, up to 24 characters
    icon = "INV_Misc_Coin_02",         -- optional: an icon name, texture path or file ID
    tip = "The money you gained.",     -- optional, up to 200
    author = "Your name",              -- optional, up to 40
    version = "1.0.0",                 -- optional, up to 20
    draw = function(ui, ctx)
        local y = ui.heading("YOUR COINS", 0)
        y = y + ui.text("Hello from my addon.", 0, y, ui.width, "body")
        return y                        -- how tall you drew
    end,
})
if not ok then print("MyCodexTab: " .. why) end
```

Where it shows: add-on tabs sit in the **Add-ons** group of the tab row, just before Settings. With one add-on tab the row shows that tab under its own title; with two or more, an **Add-ons** tab opens a strip with each of them (like Leveling and Stats). LB/RB on a controller step through them too. Up to 12 add-on tabs.

You can register any time, before or after login. A tab registered after the window was built rebuilds the window once so it shows.

### Spec fields

| Field | | |
|---|---|---|
| `apiVersion` | required | `1` |
| `title` | required | ASCII, up to 24 characters |
| `draw` | required | `draw(ui, ctx)` for a page tab, `draw(frame, ctx)` for a canvas tab |
| `layout` | `"page"` (default) or `"canvas"` | see below |
| `width` | `"standard"` (default) or `"wide"` | `"wide"` makes the window its widest preset (1160) while your tab shows, as far as the screen allows |
| `height` | `"auto"` (default) or `"fill"` | `"fill"` makes the window as tall as the screen while your tab shows |
| `header` | `true` (default) or `false` | Codex's header above your content: your icon, title, "by author - version" and a gold rule (46 px) |
| `icon`, `tip`, `author`, `version` | optional | shown in the header and in `/codex tabs` |
| `create` | optional, canvas only | `create(frame, ctx)`, once, the first time the tab shows |
| `OnShow` | optional | `OnShow(ctx)`: your tab came into view (the window opened on it, or the player switched to it) |
| `OnHide` | optional | `OnHide()`: it left the screen (another tab, or the window closed) |
| `OnThemeChanged` | optional | `OnThemeChanged(theme)`: the player switched the Codex theme (the window was rebuilt) |

`ctx` = `{ id, width, height, level, theme }`: your area's size in pixels (below the header), the level the window shows (the player can step through levels), and `theme` as `GetTheme()` returns it.

### Page layout: the drawing kit

A page tab draws with Codex's own widgets, so it looks like the rest of the window, follows the theme (Forever teal, Codex gold, an external UI skin), scrolls, and works with a controller. Coordinates are pixels from your area's top-left; **y grows downwards**. `ui.width` is your width. The window redraws everything on each refresh, so draw the whole tab each time `draw` is called, and return the height you used (the page scrolls when it's taller than the window).

| Call | Draws |
|---|---|
| `ui.text(text, x, y, width, style, color, justify)` -> height | text. Styles: `title`, `head`, `label`, `small`, `body` (default), `reading`, `mono`. Justify: `LEFT`, `CENTER`, `RIGHT` |
| `ui.heading(text, y, subtitle)` -> height | a section heading across the page with a gold rule under it |
| `ui.card(x, y, width, height, kind)` | a card: `"parchment"` or `"dark"` (default) |
| `ui.rect(x, y, width, height, color)` | a filled rectangle |
| `ui.line(x1, y1, x2, y2, color, thickness)` | a line |
| `ui.icon(icon, x, y, size, tipTitle, tipText, onClick)` | a spell-style icon with a tooltip |
| `ui.button(label, x, y, width, onClick, tip, lit)` -> 22 | a button |
| `ui.check(label, x, y, checked, onClick, tip)` -> 24 | a check box |
| `ui.choices(x, y, width, labels, lit, onPick, tips)` -> 24 | a row of 1-8 choices with one lit; `onPick(index)` |
| `ui.hit(x, y, width, height, tipTitle, tipText, onClick, label)` | an invisible clickable strip with a tooltip (for rows) |
| `ui.color(name)` -> r, g, b, a | a theme colour |

Colours are a theme name (`gold`, `light`, `dim`, `accent`, `ink`, `inkSoft` on parchment, `parch`, `panel`, `edge`, ...) or `{ r, g, b, a }`. Text must be plain ASCII (WoW's fonts can't draw curly quotes, dashes or arrows; Codex swaps the common ones and shows `?` for the rest; `|` colour codes are not allowed).

To redraw when your data changes, call `LevelingCodexAPI.RefreshTab(id)` (it does nothing unless your tab is showing). Keep state in your own variables: the widgets are pooled and reused between redraws, so don't keep them.

### Canvas layout: your own frames

With `layout = "canvas"` Codex hands you a plain frame filling the page (under the header) and draws nothing in it. Build your frames in `create(frame, ctx)` once, and lay them out in `draw(frame, ctx)` on each refresh. Codex shows the frame while your tab is open, hides it otherwise, keeps it across theme switches, and hides the page's scroll bar. Use this for special layouts (a big map, a custom list). Your frames are yours: Codex's controller navigation doesn't reach into a canvas.

### Other tab calls

- `RefreshTab(id)` -> true/false
- `OpenTab(id)` -> true, or false and why: opens the window on your tab
- `IsTabShown(id)` -> true/false
- `ValidateTab(id, spec)` -> ok, errors, warnings: checks without registering
- `GetTabs()` -> `{ { id, title, author, version, loaded, problems, error } }`, refused tabs included
- `GetTheme()` -> `{ theme, version, colors = { name = { r, g, b, a } } }` (copies)

## Journey

The Journey is a storybook of the character's life. Your addon can add three things to it.

### 1. A source and its kinds of moment

Register once, while your addon loads, the kinds of moment you will write:

```lua
api.RegisterJourneySource("MyFishing", {
    apiVersion = 1,
    title = "Fish Log",                -- up to 40
    icon = "Trade_Fishing",            -- default icon for its kinds
    kinds = {                          -- 1-20 kinds: letters, digits and _, up to 24
        catch = { label = "Catch", group = "fortunes", keep = true },
        lost  = { label = "Lost one", icon = "INV_Misc_Bag_10", group = "deaths" },
    },
})
```

A kind's `group` decides where its moments show: the Story page's filter and the Map page's layer. Groups: `quests`, `battles`, `fortunes`, `fellowship`, `travels` (the default layer), `deaths` (the Falls layer), `endgame`. `keep = true` keeps those moments when the journal trims old small moments (it holds 2,000).

### 2. Entries

```lua
local ok, why = api.AddJourneyEntry("MyFishing", {
    kind = "catch",                                   -- required, one of your kinds
    text = "Landed a whopper before breakfast",       -- required, up to 200: one line of the story
    detail = "Mightfish, 32 lb",                      -- optional, up to 300 (its tooltip)
    icon = "INV_Misc_Fish_02",                        -- optional, else the kind's icon
    who = "Ann",                                      -- optional: a person in the moment, up to 48
    level = 30,                                       -- optional, 1-60: else the player's level
    mapID = 1429, x = 41.5, y = 65.2,                 -- optional: a map pin (0-100); else where the player stands
    pin = false,                                      -- optional: no pin on the map at all
    key = "first-whopper",                            -- optional, up to 64: written once per character
})
```

The moment joins the story at its level, with your icon, in the chapter, the filters, the map and the Overview's latest lines. Write it like the Codex does: past tense, a short sentence, no full stop needed ("Landed a whopper before breakfast").

Limits: 20 entries a minute per source; the journal keeps your newest 500 moments. Entries written before the journal opens (before `PLAYER_LOGIN`) wait, up to 100. Without the Journey module, `AddJourneyEntry` returns `false, "the Journey module isn't loaded"` after login.

`GetJourneyEntries(sourceID, limit)` returns your moments, newest first: `{ kind, text, detail, who, level, time, mapID, x, y }` (copies, default 50).

### 3. A page, and a Trophies section

A **page** gets its own ribbon at the top of the book and draws on both sheets. Each sheet gets the same drawing kit as a tab (in the book's ink colours: use `ink` and `inkSoft` for text):

```lua
api.RegisterJourneyPage("MyFishingPage", {
    apiVersion = 1,
    title = "Fish Log",                -- the ribbon, up to 20 (it can't take an existing page's name)
    tip = "Every fish you landed.",
    after = "Trophies",                -- optional: the ribbon it follows (Overview, Story, Quest Log, Map, Trophies, Companions, Fellowships)
    draw = function(left, right, ctx)
        local h = left.heading("THE CATCH", 0)
        h = h + left.text("Caught at level " .. ctx.level, 0, h, left.width, "body", "ink")
        local rh = right.text("The other sheet", 0, 0, right.width, "body", "ink")
        return h, rh                    -- how tall each sheet drew
    end,
})
```

A **Trophies section** sits on the Trophies page under your heading:

```lua
api.RegisterJourneyTrophy("MyFishingTrophy", {
    apiVersion = 1,
    title = "BIGGEST FISH",            -- the heading, up to 40
    subtitle = "Fish Log",             -- optional, up to 60
    draw = function(col, ctx)
        return col.text("A 32 lb Mightfish", 10, 0, col.width - 20, "small", "ink")  -- the height used
    end,
})
```

`ctx` = `{ level, theme }` for both.

### Listening

`LevelingCodexAPI.RegisterCallback(event, fn)` (shared with the guide pack API) also takes:

| Event | Arguments |
|---|---|
| `JOURNEY_ENTRY` | `entry`: every moment the journal writes, the Codex's own too: `{ kind, source (nil for Codex's own), text, detail, who, level, time, mapID, x, y }` |
| `TAB_SHOWN` / `TAB_HIDDEN` | the add-on tab's id |
| `THEME_CHANGED` | the new theme, as `GetTheme()` returns it |

The first argument of every callback is the event name.

### Other Journey calls

- `ValidateJourneySource(id, spec)` -> ok, errors, warnings
- `GetJourneyParts()` -> `{ { what = "source"/"page"/"trophy", id, title, loaded, problems, error } }`

## Rules of the road

- Register before you draw or write; ids are letters, digits, `_` and `-` (starting with a letter, up to 48) and register once.
- Only `LevelingCodexAPI` and the fields above are public. `LevelingCodexCore` and everything else inside the Codex can change in any release.
- Keep your own data in your own SavedVariables. WoW: Forever sometimes doesn't load saved variables back, so cope with an empty table.
- WoW: Forever runs Lua 5.1. `pcall` `RegisterEvent` for anything beyond the core events: an unknown event throws.
