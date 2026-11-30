# Leveling Codex Guide Pack API

Guide packs are separate WoW Forever addons. Players enable each pack in WoW's AddOns list and choose when to follow a guide. Codex displays registered routes in **Quests > Guides > Special**. A route with `prep = true` also appears in **Max Level Prep** when that module is enabled.

## Install a pack

Create two files in `Interface/AddOns/MyCodexPack/`. Give your pack a unique folder name and use it as the registration ID.

**MyCodexPack.toc**

```toc
## Interface: 16001
## Title: My Codex Guide Pack
## Dependencies: LevelingCodex
Guide.lua
```

**Guide.lua**

```lua
local api = LevelingCodexAPI
if not api or api.GUIDE_PACK_API_VERSION < 1 then return end

local ok, reason = api.RegisterGuidePack("MyCodexPack", {
    apiVersion = 1,
    title = "My Codex Guide Pack",
    guides = {
        {
            id = "alliance-commission",
            title = "Alliance Argent Dawn Commission",
            mapID = 1422,
            minLevel = 50,
            faction = "Alliance",
            prep = true,
            summary = "Pick up the commission before your Plaguelands dungeon runs.",
            steps = {
                {
                    kind = "accept",
                    questID = 5401,
                    title = "Argent Dawn Commission",
                    text = "Speak to Argent Officer Pureheart at Chillwind Camp.",
                    npc = "Argent Officer Pureheart",
                    mapID = 1422, x = 42.97, y = 83.55,
                },
                {
                    kind = "turnin",
                    questID = 5401,
                    title = "Argent Dawn Commission",
                    text = "Take the commission and equip it before fighting undead.",
                    npc = "Argent Officer Pureheart",
                    mapID = 1422, x = 42.97, y = 83.55,
                },
            },
        },
    },
})

if not ok then
    print("MyCodexPack: " .. reason)
end
```

Restart WoW after creating or editing the TOC. Keep **Leveling Codex: Core** and the pack enabled. Enable **Quest Guide** for the step window and guide library. Enable **60 Prep** for Prep checklists. Those checklists track quest progress even when Quest Guide is unchecked. To follow a live Prep guide alongside another leveling addon, set **Settings > Questing > Quest guidance** to **Prep only**.

## Contract

`LevelingCodexAPI.GUIDE_PACK_API_VERSION` is the latest supported version. Call `LevelingCodexAPI.RegisterGuidePack(packID, spec)` from your addon's Lua file during its initial load, before `PLAYER_LOGIN`. It returns `true` on success or `false, reason` if validation fails. Each pack is registered as a whole. Codex takes a snapshot of the documented fields. Use a normal startup-loaded addon.

| Field | Format |
| --- | --- |
| `packID`, guide `id` | Up to 64 characters, starting with a letter. Letters, digits, underscores and hyphens are allowed. IDs are compared case-insensitively. Keep them stable so saved progress can be restored. |
| `spec.apiVersion` | `1` |
| `spec.title` | Pack name, up to 64 characters. Shown as the source of its guides. |
| `spec.guides` | Dense array of 1–50 guide tables. Each guide ID must be unique within the pack. |
| Guide `title` | Player-facing guide name, up to 80 characters. |
| Guide `mapID` | Positive integer UiMapID for the guide's main zone. |
| Guide `minLevel` | Integer from 1 to 60. Guides can be previewed earlier. |
| Guide `faction` | Optional `"Alliance"` or `"Horde"`. Omit for both. |
| Guide `prep` | Optional boolean. Set `true` to also show this guide as a Prep checklist. |
| Guide `summary` | Optional Prep description, up to 360 characters. |
| Guide `steps` | Dense array of 1–250 step tables in guide order. |

Each step requires a `kind` and `text` (directions, up to 1,000 characters). Use printable ASCII in player-facing text. The pipe character is reserved by WoW text formatting.

| Step kind | Fields and progress |
| --- | --- |
| `accept` | Requires a positive integer `questID` and a quest `title` of up to 100 characters. Advances when the quest enters the log or is already turned in. |
| `complete` | Also requires `questID` and `title`. Advances when the log says the quest is ready to turn in. |
| `turnin` | Also requires `questID` and `title`. Advances on turn-in. |
| `goto` | Requires a waypoint. The live route uses arrival detection. Prep checklists let players mark the milestone manually. |
| `note` | An instruction the player can advance past. |

A waypoint uses a positive integer `mapID` and both `x` and `y` in **0–100** map coordinates. You can add it to quest and note steps. `npc` is an optional display name of up to 100 characters. Travel and note steps can supply an optional `title` of up to 100 characters.

Registered guides are opt-in side routes. They appear for the matching faction and do not join the main leveling route. They use Codex's normal preview and step UI. Registration supplies guide data. It does not grant access to the internal module table or replace Codex routes.
