# Leveling Codex Guide Pack API

A guide pack is a separate WoW: Forever addon that adds your own guides to Leveling Codex. Players install it like any addon, and its guides show in **/codex > Quests > Packs**: a card per pack, then the pack's guides grouped by `group` (or level band). Each guide uses Codex's step window, arrow, map pins, quest tracking and progress. A guide with `prep = true` also shows in **Max Level Prep**.

API version: **2** (Leveling Codex 0.37.0 and newer). Version 1 packs (Codex 0.35-0.36) keep working unchanged.

## Quick start

Copy the working example in [`docs/guide-pack-template/MyCodexGuides`](docs/guide-pack-template/MyCodexGuides) into `World of Warcraft\_forever_\Interface\AddOns\`, rename the folder, the `.toc` and the pack id, and replace its guides with yours. It is two files:

**MyCodexGuides.toc**

```toc
## Interface: 16001
## Title: My Codex Guides
## Dependencies: LevelingCodex
Guides.lua
```

**Guides.lua**

```lua
local api = LevelingCodexAPI
if not api or (api.GUIDE_PACK_API_VERSION or 0) < 2 then return end

local ok, reason = api.RegisterGuidePack("MyCodexGuides", {
    apiVersion = 2,
    title = "My Codex Guides",
    author = "Your name",
    guides = {
        {
            id = "northshire-start",
            title = "Northshire: First Steps",
            mapID = 1429, minLevel = 1, maxLevel = 4,
            faction = "Alliance", race = "Human",
            next = "northshire-wolves",
            steps = {
                { kind = "accept", questID = 783, title = "A Threat Within",
                  text = "Talk to Deputy Willem in front of the abbey.",
                  npc = "Deputy Willem", mapID = 1429, x = 48.17, y = 42.94 },
                { kind = "turnin", questID = 783, title = "A Threat Within",
                  text = "Find Marshal McBride inside the abbey.",
                  npc = "Marshal McBride", mapID = 1429, x = 48.92, y = 41.61 },
            },
        },
        {
            id = "argent-commission",
            title = "Alliance Argent Dawn Commission",
            group = "Level 60 prep",
            mapID = 1422, minLevel = 50,
            faction = "Alliance",
            prep = true,
            summary = "Pick up the commission before your Plaguelands dungeon runs.",
            steps = {
                { kind = "accept", questID = 5401, title = "Argent Dawn Commission",
                  text = "Speak to Argent Officer Pureheart at Chillwind Camp.",
                  npc = "Argent Officer Pureheart", mapID = 1422, x = 42.97, y = 83.55 },
                { kind = "turnin", questID = 5401, title = "Argent Dawn Commission",
                  text = "Take the commission and equip it before fighting undead.",
                  npc = "Argent Officer Pureheart", mapID = 1422, x = 42.97, y = 83.55 },
            },
        },
    },
})
if not ok then print("MyCodexGuides: " .. reason) end
```

Restart the game after adding or changing a `.toc` (a `/reload` is enough for Lua changes). Keep **Leveling Codex** and its **Quest Guide** module enabled.

## Checking your pack

- `RegisterGuidePack` returns `true`, or `false, firstProblem, allProblems`. Every problem names where it is and what to change, for example `guide 2 ("northshire-wolves") step 4: questID must be a whole number, got "33"`.
- In game, `/codex packs` lists every pack, its guide count, its warnings (unknown fields such as a misspelled `questId` are ignored and listed) and, for a refused pack, every problem. The Packs view shows refused packs too.
- `LevelingCodexAPI.ValidateGuidePack(packID, spec)` checks a pack without registering it, any time: it returns `ok, errors, warnings` (two lists).

A pack is all or nothing: one bad guide or step refuses the whole pack, so players never get half a route.

## Registering

Call `LevelingCodexAPI.RegisterGuidePack(packID, spec)` while your addon loads (its main chunk or its `ADDON_LOADED`), before `PLAYER_LOGIN`. Registration closes when Codex starts. Codex copies the documented fields, so changing your tables afterwards does nothing. Read your SavedVariables at `ADDON_LOADED` if your registration depends on settings (a route choice, for example).

### The pack

| Field | Format |
| --- | --- |
| `packID` (first argument) | 1-64 letters, digits, `-` or `_`, starting with a letter. Case does not matter. Keep it stable: saved progress is tied to it. |
| `apiVersion` | `2` (or `1`, see Version 1 below). |
| `title` | Pack name, up to 64 characters. |
| `guides` | A list of 1-200 guides. |
| `author`, `version` | Optional, up to 64 / 32 characters. Shown in the Packs view. |
| `notes` | Optional description, up to 360 characters. |
| `website` | Optional, up to 120 characters, shown as text. |
| `automation` | Optional. Leave it out to let Codex's own auto-accept, auto turn-in and auto-fly settings work in your guides; `false` turns them off for your guides. |

### A guide

| Field | Format |
| --- | --- |
| `id` | Like the pack id, unique within the pack. Keep it stable. |
| `title` | Up to 80 characters. |
| `mapID` | UiMapID of the guide's main zone (Elwynn Forest is 1429). |
| `minLevel`, `maxLevel` | 1-60. A guide starts at `minLevel`; it shows Outleveled past `maxLevel` (default 60). |
| `faction` | Optional `"Alliance"` or `"Horde"`; leave out for both. |
| `class`, `race` | Optional. One token or a list: `"MAGE"`, `{ "WARRIOR", "PALADIN" }`. Races: HUMAN, DWARF, NIGHTELF, GNOME, ORC, TROLL, TAUREN, SCOURGE (or UNDEAD), SKYBORNE. Case does not matter. Other characters never see the guide. |
| `group` | Optional heading (up to 40 characters) that groups guides in the Packs view, e.g. `"Speed leveling"`. |
| `summary` | Optional, up to 360 characters, shown on the guide's page and in Prep. |
| `next` | Optional. The guide to start when this one ends: an id from your pack, `"OtherPack:guide-id"` for another pack, or a list of them (the first one this character has wins). A next guide with nothing left to do is passed over; one above the player's level starts by itself when they reach it. |
| `prep` | Optional `true` to also list the guide in Max Level Prep. |
| `steps` | A list of 1-1,000 steps, in order. |

### A step

Every step has a `kind` and `text` (directions, up to 1,000 characters).

| `kind` | Needs | Done when |
| --- | --- | --- |
| `accept` | `questID`, `title` | the quest is in the log (or already turned in) |
| `complete` | `questID`, `title` | the log says it is ready to turn in |
| `turnin` | `questID`, `title` | it is turned in |
| `abandon` | `questID`, `title` | the quest has left the log |
| `goto` | a waypoint | you arrive, or click Next |
| `fly` | a waypoint at the destination's flight master, `flight` (the destination's name as the flight map shows it, e.g. `"Lakeshire, Redridge"`) | you land there |
| `getfp` | a waypoint, `flight` | you know that flight path |
| `sethearth` | `bind` (the town `GetBindLocation` returns, e.g. `"Goldshire"`) | your hearthstone is set there |
| `hearth` | `bind`; give it a waypoint in that town | you arrive at the waypoint, or click Next (the step window shows a Hearthstone button) |
| `grind` | `level` (2-60); optional `xp`, a share of that level (0.5 = halfway) | you reach it |
| `collect`, `buy` | `itemID`; optional `count` (default 1) | your bags hold them |
| `train`, `note` | - | the player clicks Next |

Optional fields on any step:

| Field | Format |
| --- | --- |
| `title` | Up to 100 characters (the step's heading). |
| `mapID`, `x`, `y` | A waypoint: UiMapID and map coordinates 0-100. |
| `npc` | Who to talk to, up to 100 characters. |
| `itemID` | An item the step window offers as a use button. |
| `mobs` | Up to 6 creature names for the target button. |
| `ifOnQuest`, `ifDone`, `unlessDone` | A quest ID: show the step only while that quest is in the log / only once it is turned in / not once it is turned in. |
| `maxLevel` | Skip the step above this level. |
| `class`, `race` | Show the step only to these (as on a guide). |

Text must be plain ASCII (WoW's font draws nothing else) without `|`.

## Reading and steering Codex

These calls work after `PLAYER_LOGIN` and need the Quest Guide module (each returns `nil` or `false, why` without it).

| Call | Returns |
| --- | --- |
| `GetGuideID(packID, guideID)` | The full id Codex uses for your guide (`"pack:mycodexguides:northshire-start"`). |
| `GetCurrentGuide()` | `id, title, packID` of the guide the player follows now (`packID` nil for Codex's own). |
| `GetGuideProgress(id)` | `done, total, status` (`"current"`, `"done"`, `"outleveled"`, `"later"`, ...). |
| `StartGuide(id)` | `true`, or `false, why` (level too low, nothing left to do, guide off). |
| `GetPacks()` | Every pack: `{ id, title, author, version, website, guides, loaded, problems }`. |
| `RegisterCallback(event, fn)` | `true` for `"GUIDE_STARTED"` and `"GUIDE_FINISHED"`; `fn(event, guideID)`. A guide finishes when its last step is done or the player clicks Next past it. |
| `GetTheme()` | `{ theme, version, colors = { gold = { r, g, b, a }, ... } }`, copies of Codex's palette (`version` changes on every theme switch), for settings panels that match Codex. |

Anything else in Codex (`LevelingCodexCore` and its tables) is internal and can change in any version.

## Version 1

Packs registered with `apiVersion = 1` work as before: the same fields, plus everything above, but Codex leaves quest and travel automation to the pack while its guide is open (the pack's own automation keeps working). Use `apiVersion = 2` and Codex's automation applies to your guides too.

Guides from packs are opt-in side routes: they never replace Codex's own leveling route, and the player returns to it when a guide ends (unless the guide has a `next`).
