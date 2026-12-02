-- An example guide pack for Leveling Codex. Copy this folder, rename it (folder, .toc and the pack
-- id below), and replace the guides with your own. The full reference is GUIDE_PACK_API.md:
-- https://github.com/mikertm/LevelingCodex/blob/main/GUIDE_PACK_API.md
local addonName = ...

local api = LevelingCodexAPI
if not api or (api.GUIDE_PACK_API_VERSION or 0) < 2 then
    print("|cffff7f00" .. addonName .. ": needs Leveling Codex 0.37 or newer (guide pack API 2).|r")
    return
end

local ELWYNN = 1429 -- UiMapID of Elwynn Forest

local ok, reason = api.RegisterGuidePack("MyCodexGuides", {
    apiVersion = 2,
    title = "My Codex Guides",
    author = "Your name",
    version = "1.0.0",
    notes = "An example pack: the first Northshire quests.",
    guides = {
        {
            id = "northshire-start",
            title = "Northshire: First Steps",
            group = "Starting zones",
            mapID = ELWYNN,
            minLevel = 1,
            maxLevel = 4,
            faction = "Alliance",
            race = "Human",
            summary = "The first quests around Northshire Abbey.",
            next = "northshire-wolves",
            steps = {
                { kind = "accept", questID = 783, title = "A Threat Within",
                  text = "Talk to Deputy Willem in front of the abbey.",
                  npc = "Deputy Willem", mapID = ELWYNN, x = 48.17, y = 42.94 },
                { kind = "turnin", questID = 783, title = "A Threat Within",
                  text = "Find Marshal McBride inside the abbey.",
                  npc = "Marshal McBride", mapID = ELWYNN, x = 48.92, y = 41.61 },
                { kind = "accept", questID = 7, title = "Kobold Camp Cleanup",
                  text = "Take the marshal's next task.",
                  npc = "Marshal McBride", mapID = ELWYNN, x = 48.92, y = 41.61 },
                { kind = "note", title = "Train your spells",
                  text = "Visit your class trainer inside the abbey if you have a new spell to learn.",
                  class = { "MAGE", "PRIEST", "WARLOCK" } },
                { kind = "complete", questID = 7, title = "Kobold Camp Cleanup",
                  text = "Kill Kobold Vermin north of the abbey.",
                  mapID = ELWYNN, x = 48.8, y = 36.4, mobs = { "Kobold Vermin" } },
                { kind = "turnin", questID = 7, title = "Kobold Camp Cleanup",
                  text = "Return to Marshal McBride.",
                  npc = "Marshal McBride", mapID = ELWYNN, x = 48.92, y = 41.61 },
            },
        },
        {
            id = "northshire-wolves",
            title = "Northshire: Wolves",
            group = "Starting zones",
            mapID = ELWYNN,
            minLevel = 2,
            maxLevel = 5,
            faction = "Alliance",
            steps = {
                { kind = "accept", questID = 5261, title = "Eagan Peltskinner",
                  text = "Deputy Willem sends you to Eagan.",
                  npc = "Deputy Willem", mapID = ELWYNN, x = 48.17, y = 42.94,
                  unlessDone = 33 },
                { kind = "turnin", questID = 5261, title = "Eagan Peltskinner",
                  text = "Go around the abbey to Eagan on the north side.",
                  npc = "Eagan Peltskinner", mapID = ELWYNN, x = 48.94, y = 40.16 },
                { kind = "accept", questID = 33, title = "Wolves Across the Border",
                  text = "Eagan wants wolf meat.",
                  npc = "Eagan Peltskinner", mapID = ELWYNN, x = 48.94, y = 40.16 },
                { kind = "complete", questID = 33, title = "Wolves Across the Border",
                  text = "Loot Tough Wolf Meat from the wolves around the abbey.",
                  mapID = ELWYNN, x = 49.7, y = 39.1 },
                { kind = "turnin", questID = 33, title = "Wolves Across the Border",
                  text = "Bring the meat to Eagan.",
                  npc = "Eagan Peltskinner", mapID = ELWYNN, x = 48.94, y = 40.16 },
            },
        },
    },
})

if not ok then
    print("|cffff7f00" .. addonName .. " was not loaded: " .. tostring(reason) .. " (type /codex packs for every problem)|r")
end
