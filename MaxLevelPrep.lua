-- A read-only prep guide, available with or without the leveling route. Quest milestones use the same live log
-- as the route. Steps the client can't verify can be checked by the player.
local _, ns = ...
local Q, C = ns.quests, ns.C

-- Onyxia prerequisites follow Blizzard's Forever raid overview (news/24303009).
-- Dungeon and zone details follow the corresponding Codex guides.
-- An Earnest Proposition contacts are from the Forever quest records (8905, 8915).
local ONYXIA = {
  Alliance = { guide = "onyxia-attunement", finish = 6502, steps = {
    { "Start Dragonkin Menace", "Speak to Helendis Riverhorn at Morgan's Vigil (85.8, 69.0) in the Burning Steppes. The quest opens at 48. Hunt the dragonkin north of the camp and return to Helendis.", 4182 },
    { "Follow The True Masters", "Take the report to Magistrate Solomon in Lakeshire, then speak to Highlord Bolvar in Stormwind Keep. Return through Lakeshire to Marshal Maxwell at Morgan's Vigil.", 4224 },
    { "Find Marshal Windsor", "Find Windsor in the Blackrock Depths Detention Block, then report back to Maxwell with Abandoned Hope.", 4242 },
    { "Find the note and Windsor's information", "Loot A Crumpled Up Note from enemies in Blackrock Depths after Abandoned Hope. Return to Windsor and recover his information from General Angerforge and Golem Lord Argelmach.", 4282 },
    { "Break Windsor out", "Escort Windsor out during Jail Break! and return to Maxwell.", 4322 },
    { "Meet Windsor in Stormwind", "Take Stormwind Rendezvous from Maxwell, then speak to Squire Rowe just inside the Stormwind gates to summon Windsor. Follow him to Stormwind Keep and finish The Great Masquerade with Bolvar.", 6403 },
    { "Get your Drakefire Amulet", "For The Dragon's Eye, use the blue rune inside Mazthoril to reach Haleh above the cave. Accept Drakefire Amulet, loot Drakkisath's blood in Upper Blackrock Spire and bring it back. Carry the amulet into the raid.", 6502 },
  } },
  Horde = { guide = "attunement-onyxia-horde", finish = 6602, steps = {
    { "Start at Kargath", "Talk through Warlord Goretooth's dialogue in Kargath (5.8, 47.5), Badlands. If he gives you his command as an item, use it from your bags. Check for Warlord's Command in your log before entering Lower Blackrock Spire.", 4903, "accept" },
    { "Complete Warlord's Command", "Defeat Highlord Omokk, War Master Voone and Overlord Wyrmthalak in Lower Blackrock Spire. Look for the loose Important Blackrock Documents near the Spire generals before leaving. Take them back to Goretooth.", 4903 },
    { "Bring Rend's head to Thrall", "Take Eitrigg's Wisdom to Grommash Hold in Orgrimmar. Speak to Eitrigg, then Thrall. Accept For The Horde! before your Upper Blackrock Spire run and bring Rend Blackhand's head back to Thrall.", 4974 },
    { "Find Rexxar and meet Myranda", "Follow Thrall's story to Rexxar on the Desolace-Feralas road, then take his testament to Myranda the Hag in the Western Plaguelands.", 6568 },
    { "Get the disguise", "Take Oculus Illusions from Myranda before Upper Blackrock Spire and loot 20 Black Dragonspawn Eyes. Return to Myranda for the disguise amulet, then use it before approaching Emberstrife in the Wyrmbog.", 6570 },
    { "Pass Emberstrife's tests", "Bring him the skulls of Scryer, Somnus, Chronalis and Axtroz. Take the Dull Drakefire Amulet back to Rexxar.", 6601 },
    { "Get your Drakefire Amulet", "Defeat General Drakkisath in Upper Blackrock Spire for his blood and return to Rexxar. Keep the amulet in your bags for the raid.", 6602 },
  } },
}

local SCHOLOMANCE = {
  Alliance = { guide = "scholomance-key", finish = 5505, steps = {
    { "Start at Chillwind Camp", "Take the Plaguelands call to arms to Commander Ashlam Valorfist in Western Plaguelands. Complete Clear the Way.", 5092 },
    { "Mark the towers and collect fragments", "Do All Along the Watchtowers, then take Scholomance and Skeletal Fragments from Alchemist Arbington.", 5537 },
  } },
  Horde = { guide = "scholomance-key-horde", finish = 5511, steps = {
    { "Start at the Bulwark", "Take the Plaguelands call to arms to High Executor Derrington. Complete Scarlet Diversions at the nearby Scarlet camp.", 5096 },
    { "Mark the towers and collect fragments", "Do All Along the Watchtowers, then take Scholomance and Skeletal Fragments from Apothecary Dithers.", 964 },
  } },
}

local COMMISSION = {
  Alliance = { "Pick up the commission", "Speak to Argent Officer Pureheart at Chillwind Camp (43.0, 83.6) in Western Plaguelands.", 5401 },
  Horde = { "Pick up the commission", "Speak to Argent Officer Garush at the Bulwark (83.2, 68.5) on the Tirisfal side of the Western Plaguelands border.", 5405 },
}

local function tasksFor(faction)
  local onyxia, scholo, commission = ONYXIA[faction], SCHOLOMANCE[faction], COMMISSION[faction]
  local horde = faction == "Horde"
  return {
    { id = "onyxia", title = "Onyxia's Lair", level = 55, priority = "Required for Onyxia",
      summary = "Start the Drakefire Amulet chain early. Barrow Deeps and Hyjal Summit have no attunement.",
      guide = onyxia.guide, finish = onyxia.finish, steps = onyxia.steps },
    { id = "dungeon-set", title = "Dungeon Set 1", level = 55, priority = "Gear to save",
      summary = "Save your class set pieces from late-level dungeons for Dungeon Set 2 (Tier 0.5) upgrades.",
      steps = {
        { "Keep your class set drops", "Use the checklist below to plan your dungeon runs. Start with the bracers for your first upgrade at 58. Collect the remaining pieces while you work through the chain." },
        { "Ask about An Earnest Proposition", horde
          and "At 58, look for Mokvar in the Valley of Wisdom (34.9, 38.3), Orgrimmar. Pick up An Earnest Proposition before farming. Bring your bracers, 20 gold and the 15 samples named in your quest log. The Horde quest record lists venom from spiders and scorpids in Silithus."
          or "At 58, look for Deliana in the High Seat (43.5, 52.6), Ironforge. Pick up An Earnest Proposition before farming. Bring your bracers, 20 gold and 15 Winterspring Blood Samples from frostsabers and bears." },
      } },
    { id = "shadowforge", title = "Shadowforge Key", level = 52, priority = "Blackrock Depths shortcut",
      summary = "Take Dark Iron Legacy before a Blackrock Depths run. The first quest opens at 48.",
      guide = horde and "shadowforge-key-horde" or "shadowforge-key", finish = 3802, steps = {
        { "Talk to Franclorn Forgewright", "As a ghost, speak to Franclorn on the ledge in the middle of Blackrock Mountain. Finish his first conversation and accept the second Dark Iron Legacy before returning to your body.", 3801 },
        { "Recover Ironfel", "Kill Fineous Darkvire near the Black Anvil in Blackrock Depths and loot Ironfel. Take it to Franclorn's statue in the Shrine of Thaurissan to receive the key.", 3802 },
      } },
    { id = "scholomance", title = "Skeleton Key", level = 55, priority = "Scholomance group key",
      summary = "Start the Plaguelands quests before you put together a Scholomance run.",
      guide = scholo.guide, finish = scholo.finish, steps = {
        scholo.steps[1], scholo.steps[2],
        { "Forge the key", "Hand in the fragments to your alchemist and take Mold Rhymes With... to Krinkle Goodsteel in Gadgetzan with 15 gold. Accept Fire Plume Forged, then use the mold with two Thorium Bars beside the lava at Fire Plume Ridge in Un'Goro. Return to your alchemist.", horde and 5802 or 5801 },
        { "Finish the Skeleton Key", "Pick up Araj's Scarab from your alchemist before you go. Bring a group to kill Araj in the center of Andorhal and loot his scarab. Return to the alchemist, then accept and turn in The Key to Scholomance.", scholo.finish },
      } },
    { id = "seal", title = "Seal of Ascension", level = 57, priority = "Upper Blackrock Spire group key",
      summary = "Pick up this chain in Lower Blackrock Spire so you can collect its gems during your run.",
      guide = horde and "ubrs-seal-horde" or "ubrs-seal", finish = 4743, steps = {
        { "Find Vaelan", "Loot an Unadorned Seal of Ascension from the Spire's orcs. Speak to the Scarshield Infiltrator on the ledge near the start of Lower Blackrock Spire and follow his dialogue.", 4742, "accept" },
        { "Collect the three gemstones", "Defeat Highlord Omokk, War Master Voone and Overlord Wyrmthalak in Lower Blackrock Spire, then return to Vaelan with their gems and the seal.", 4742 },
        { "Forge the seal", "Open Vaelan's Gift for the Orb of Draconic Energy. Bring a group to Emberstrife in the Wyrmbog (56.7, 87.7). When his will falters, stop damage and place the Unforged Seal in front of him. Use the orb, aim his flame at the seal, then pick it up and return to Vaelan.", 4743 },
      } },
    { id = "city-key", title = "Key to the City", level = 58, priority = "Stratholme service gate",
      item = 12382, guide = "dungeon-stratholme", summary = "Enter through the main gate on your first run and pick up the key for the service entrance.",
      steps = {
        { "Loot Magistrate Barthilas", "Use the main entrance by the west gate in Eastern Plaguelands. Look for Magistrate Barthilas near the service gate inside Stratholme. Kill him and loot the Key to the City." },
      } },
    { id = "crescent", title = "Crescent Key", level = 58, priority = "Dire Maul North and West",
      item = 18249, guide = "dungeon-dire-maul-east",
      summary = "Get the key on a Dire Maul East run to open the North and West wings.",
      steps = {
        { "Chase Pusillin through Dire Maul East", "At the East entrance, speak to Pusillin. Follow him and talk again each time he stops. At his final stop, finish the dialogue, defeat him and loot the Crescent Key." },
      } },
    { id = "commission", title = "Argent Dawn Commission", level = 50, priority = "Dungeon reputation",
      guide = "argent-dawn-commission",
      summary = "Get your commission before fighting undead in the Plaguelands, Scholomance or Stratholme.",
      steps = {
        commission,
        { "Equip it for your runs", "Wear the trinket so eligible undead can drop Scourgestones. Save them for Argent Dawn turn-ins." },
      } },
    { id = "hyjal", title = "Mount Hyjal", level = 57, priority = "Late leveling",
      summary = "Open a late-level questing option through Winterspring and start the local quest chains.",
      guide = "prep-mount-hyjal", steps = {
        { "Start in Everlook", "Learn your faction's flight path. Ask Evie for the shrouding potion quest, gather five chimaera furs and five owl feathers west of town, then bring them back to Evie.", 92859 },
        { "Cross Darkwhisper Gorge", "Ride south from Everlook to the mouth of Darkwhisper Gorge (60.3, 73.0). Use the shrouding potion before the elite demons. Follow the gorge floor to the tunnel at the far west end (51.0, 83.5)." },
        { "Quest in the foothills", "Follow the road west out of the tunnel. Start with " .. (horde and "Thark Gorax" or "Quintus Wainworth") .. " near 79.9, 70.7 and learn the Tainted Foothills flight path." },
      } },
    { id = "core", title = "Molten Core shortcut", level = 55, priority = "Later content",
      summary = "Shortcut for a later raid. Check whether Lothos Riftwaker offers the quest on your realm.",
      guide = horde and "molten-core-attunement-horde" or "molten-core-attunement", finish = 7848, steps = {
        { "Check for Attunement to the Core", "If available, pick it up from Lothos Riftwaker on the ledge near the Blackrock Depths entrance.", 7848, "accept" },
        { "Pick up the Core Fragment", "If you have the quest, take the fragment near the Molten Core portal inside Blackrock Depths and return to Lothos.", 7848 },
      } },
  }
end

local TASKS = { Alliance = tasksFor("Alliance"), Horde = tasksFor("Horde") }

-- These turn-ins already have a quest event in Journey. Give that event a
-- specific endgame entry instead of writing a second entry for the same quest.
local JOURNEY_QUESTS = {
  [6502] = { "onyxia", "Earned the Drakefire Amulet and unlocked Onyxia's Lair.", "Attunement" },
  [6602] = { "onyxia", "Earned the Drakefire Amulet and unlocked Onyxia's Lair.", "Attunement" },
  [3802] = { "shadowforge", "Recovered the Shadowforge Key from Franclorn's shrine.", "Blackrock Depths" },
  [5505] = { "scholomance", "Earned the Skeleton Key to Scholomance.", "Dungeon access" },
  [5511] = { "scholomance", "Earned the Skeleton Key to Scholomance.", "Dungeon access" },
  [4743] = { "seal", "Forged the Seal of Ascension and opened the way to Upper Blackrock Spire.", "Dungeon access" },
  [7848] = { "core", "Returned the Core Fragment and earned the Molten Core shortcut.", "Attunement" },
  [5401] = { "commission", "Received the Argent Dawn Commission for your work in the Plaguelands.", "Reputation" },
  [5405] = { "commission", "Received the Argent Dawn Commission for your work in the Plaguelands.", "Reputation" },
}

function ns.prepJourneyQuest(id) return JOURNEY_QUESTS[id] end

local function gameDone(step)
  local id = step[3]
  if not id then return false end
  local entry = Q.log(id)
  return Q.turnedIn(id) or entry and (step[4] == "accept" or step[4] == "complete" and entry.ready) or false
end

local ICONS = {
  onyxia = "INV_Misc_Head_Dragon_Black", shadowforge = "INV_Misc_Key_08",
  scholomance = "INV_Misc_Key_03", seal = "INV_Jewelry_Ring_32",
  ["city-key"] = "INV_Misc_Key_09", crescent = "INV_Misc_Key_10",
  commission = "INV_Jewelry_Talisman_08", hyjal = "INV_Misc_Map_01",
  ["dungeon-set"] = "INV_Chest_Chain_07", core = "Spell_Fire_LavaSpawn",
}
local ACCESS = { shadowforge = true, scholomance = true, seal = true, ["city-key"] = true, crescent = true }
local BOOK = "INV_Misc_Book_09"

local function taskProgress(task, saved, gear)
  local done, first = 0, nil
  local cleared, confirmed = {}, {}
  local manual = saved and saved[task.id]
  local finished = task.finish and Q.turnedIn(task.finish) or task.item and Q.itemCount(task.item) > 0
  for i, step in ipairs(task.steps) do
    if gear and i == 1 then
      confirmed[i] = gear.count == #gear.set
      cleared[i] = confirmed[i]
    else
      confirmed[i] = finished or gameDone(step)
      cleared[i] = confirmed[i] or manual and manual[i]
    end
    if cleared[i] then done = done + 1
    elseif not first then first = i end
  end
  local section = task.guide and Q.section(task.guide)
  local following = section and Q.guideEnabled() and Q.followingPrep(section)
  return { task = task, done = done, first = first, cleared = cleared, confirmed = confirmed,
    manual = manual, gear = gear, section = section, following = following }
end

local function meter(U, x, y, w, done, total, color, h)
  h = h or 4
  U.rect(x, y, w, h, C.code, "border", 1)
  if done > 0 then U.rect(x, y, w * done / total, h, color, "border", 2) end
end

local active, selectedStep, backTo

local function openTask(U, id, from)
  active, selectedStep, backTo = id, nil, from
  U.refreshTop()
end

local function actionLabel(progress)
  if not progress.first then return "Review guide" end
  return progress.done == 0 and "Start guide" or "Continue guide"
end

local function progressLabel(entry)
  if entry.gear then return entry.gear.count .. "/" .. #entry.gear.set .. " collected" end
  return entry.done .. "/" .. #entry.task.steps .. " complete"
end

local PAPER, INK, SOFT_INK = { 0.92, 0.85, 0.69 }, { 0.16, 0.11, 0.074 }, { 0.30, 0.22, 0.14 }
local BRASS, RULE, LEATHER = { 0.74, 0.51, 0.24 }, { 0.47, 0.32, 0.17, 0.46 }, { 0.11, 0.069, 0.047 }
local FILES = ns.art.FILES
local EMBLEMS = { onyxia = ICONS.onyxia, dungeon = "INV_Misc_Map_01", keys = ICONS.shadowforge, gear = ICONS["dungeon-set"] }

local function border(U, x, y, w, h, color)
  U.rect(x, y, w, 1, color, "border")
  U.rect(x, y + h - 1, w, 1, color, "border")
  U.rect(x, y, 1, h, color, "border")
  U.rect(x + w - 1, y, 1, h, color, "border")
end

local function emblem(U, icon, x, y, w, h)
  U.rect(x, y, w, h, LEATHER, nil, 1)
  U.picture(FILES.dialogDark, x, y, w, h, nil, { 0.56, 0.44, 0.34 }, 3)
  border(U, x, y, w, h, BRASS)
  border(U, x + 5, y + 5, w - 10, h - 10, RULE)
  local size = math.min(86, w - 16, h - 16)
  local ix, iy = x + math.floor((w - size) / 2), y + math.floor((h - size) / 2)
  U.picture(FILES.slot, ix - 6, iy - 6, size + 12, size + 12, nil, nil, 4)
  U.icon(icon, ix, iy, size):EnableMouse(false)
end

local function sheet(U, x, y, w, h)
  U.rect(x + 2, y + 3, w, h, { 0.38, 0.27, 0.17 }, nil, 0)
  U.rect(x, y, w, h, PAPER, nil, 1)
  U.picture(FILES.parchment, x, y, w, h, { 0, 0.586, 0, 0.655 }, { 0.95, 0.90, 0.80 }, 2)
  border(U, x, y, w, h, RULE)
  border(U, x + 4, y + 4, w - 8, h - 8, RULE)
end

local function binding(U, y, w, h)
  U.rect(0, y, w, h, LEATHER, nil, -3)
  U.picture(FILES.dialogDark, 0, y, w, h, nil, { 0.69, 0.50, 0.34 }, -2)
  border(U, 0, y, w, h, BRASS)
end

ns.prepEmblem, ns.prepSheet = emblem, sheet

local function boardHeading(U, y, w, title)
  local h = U.T(title, 0, y, w, "label", C.gold)
  U.rect(0, y + h + 4, w, 1, C.edgeSoft, "border")
  return y + h + 12
end

local function cover(U, w, level, entry)
  local task = entry.task
  local spine = math.floor(w * 0.47)
  local inset, textW = 18, spine - 35
  local y = 14
  y = y + U.T("Max Level Prep", inset, y, textW, "title", INK) + 5
  y = y + U.T("Level " .. level .. "  |  Raid attunement", inset, y, textW, "label", SOFT_INK) + 7
  y = y + U.T(task.title, inset, y, textW, "head", INK) + 4
  local current = entry.first and task.steps[entry.first][1] or "Attunement complete"
  y = y + U.T(current, inset, y, textW, "small", INK) + 12
  local h = math.max(144, y + 34)
  local caption = entry.following and "Live guide" or progressLabel(entry)
  U.T(caption, inset, h - 29, textW - 14, "small", SOFT_INK)
  U.T(">", spine - 29, h - 29, 15, "body", SOFT_INK, "RIGHT")
  meter(U, inset, h - 11, textW, entry.done, #task.steps, BRASS, 3)
  binding(U, 0, w, h)
  sheet(U, 5, 5, spine - 5, h - 10)
  emblem(U, EMBLEMS.onyxia, spine, 5, w - spine - 5, h - 10)
  U.hit(0, 0, w, h, task.title, task.summary, function() openTask(U, task.id) end,
    actionLabel(entry) .. ": " .. task.title)
  return h + 10
end

local function entryLine(U, x, y, w, entry, level)
  local task = entry.task
  local top = y
  U.icon(ICONS[task.id] or BOOK, x + 3, y + 8, 25):EnableMouse(false)
  local caption = entry.following and "Live guide" or not entry.first and "Complete"
    or (level < task.level and ("Suggested " .. task.level .. "+") or task.priority)
  local textW = w - 40
  local h = U.T(task.title, x + 36, y + 7, textW, "body", INK)
  y = y + 10 + h
  y = y + U.T(caption .. "  |  " .. progressLabel(entry), x + 36, y, textW, "small", SOFT_INK) + 8
  y = math.max(y, top + 42)
  U.rect(x + 2, y, w - 4, 1, RULE, "border")
  U.hit(x, top, w, y - top, task.title, task.summary, function() openTask(U, task.id) end,
    actionLabel(entry) .. ": " .. task.title)
  return y + 1
end

local function chapterHeading(U, kind, title, x, y, w)
  local h = 41
  border(U, x, y, w, h, BRASS)
  U.rect(x + 1, y + 1, w - 2, h - 2, LEATHER, nil, 3)
  U.icon(EMBLEMS[kind], x + 8, y + 9, 23):EnableMouse(false)
  U.T(title, x + 40, y + 8, w - 47, "label", { 1, 0.88, 0.63 })
  return y + h + 5
end

local function spread(U, y, w, level, access, other, community)
  local top, inset, gap = y, 13, 16
  local col = math.floor((w - gap - 2 * inset) / 2)
  local x = inset + col + gap
  local left = chapterHeading(U, "keys", "DUNGEON KEYS & SHORTCUTS", inset, top + 12, col)
  for _, entry in ipairs(access) do left = entryLine(U, inset, left, col, entry, level) end
  if #community > 0 then
    left = left + 10 + U.T("COMMUNITY GUIDES", inset, left + 8, col, "label", SOFT_INK)
    for _, entry in ipairs(community) do left = entryLine(U, inset, left, col, entry, level) end
  end

  local j = ns.journey
  if j and j.openEndgame then
    local event = j.latestEndgame()
    local begin = left + 7
    U.icon("INV_Misc_Book_11", inset + 3, begin + 6, 23):EnableMouse(false)
    left = begin + 5 + U.T("Endgame in Journey", inset + 36, begin + 4, col - 40, "body", INK)
    if event then
      left = left + 3 + U.T(event.s, inset + 36, left + 2, col - 40, "small", SOFT_INK)
    end
    left = math.max(begin + 37, left + 7)
    U.hit(inset, begin, col, left - begin, "Endgame in Journey", event and event.s, j.openEndgame, "Endgame in Journey")
  end

  local right = chapterHeading(U, "dungeon", "PLAN MY NEXT DUNGEON", x, top + 12, col)
  U.hit(x, top + 12, col, right - top - 12, "Plan my next dungeon",
    "See what you can pick up, finish and turn in on your next run.",
    function() openTask(U, "dungeon-plan") end, "Plan my next dungeon")
  right = chapterHeading(U, "gear", "GEAR & OTHER PREP", x, right + 6, col)
  for _, entry in ipairs(other) do right = entryLine(U, x, right, col, entry, level) end

  local bottom = math.max(left, right) + 13
  binding(U, top, w, bottom - top)
  local half = math.floor(w / 2)
  sheet(U, 5, top + 4, half - 7, bottom - top - 10)
  sheet(U, half + 2, top + 4, w - half - 7, bottom - top - 10)
  U.rect(half - 1, top + 5, 2, bottom - top - 10, BRASS, "border")
  return bottom + 4
end

local function taskHeader(U, y, w, entry)
  local task, top = entry.task, y
  local artW = math.floor(w * 0.32)
  local textW = w - artW - 28
  local name = task.id == "onyxia" and "onyxia" or task.id == "dungeon-set" and "gear"
    or ACCESS[task.id] and "keys" or "dungeon"
  y = y + 13 + U.T(task.priority, 15, y + 13, textW, "label", SOFT_INK) + 4
  y = y + U.T(task.title, 15, y, textW, "head", INK) + 7
  y = y + U.T(task.summary, 15, y, textW, "body", INK) + 12
  y = y + U.T("Suggested level " .. task.level .. "+  |  " .. entry.done .. "/" .. #task.steps .. " complete",
    15, y, textW, "small", SOFT_INK) + 9
  y = math.max(y, top + 97)
  meter(U, 15, y, textW, entry.done, #task.steps, BRASS, 4)
  y = y + 12
  sheet(U, 0, top, w, y - top)
  local artX = w - artW
  emblem(U, EMBLEMS[name], artX, top + 6, artW - 6, y - top - 12)
  return y + 11
end

local function routeActions(U, x, y, w, entry, openGuide)
  local section, following = entry.section, entry.following
  if not section then return y end
  local enabled = Q.guidanceMode() ~= "off"
  local minimum = enabled and Q.guideMinimum(section)
  local actions = {}
  if enabled and not minimum then
    actions[#actions + 1] = { following and "Show step window" or "Load step guide", function()
      selectedStep = nil
      ns.followPrepQuestGuide(section)
      U.refreshTop()
    end, true }
  end
  if openGuide then
    actions[#actions + 1] = { "View full route", function() openGuide(section) end }
  end
  if following and section.side then
    local label = Q.guidanceMode() == "prep" and "Stop step guide" or "Return to leveling"
    actions[#actions + 1] = { label, function() ns.returnFromPrepQuestGuide(section) end }
  end
  if minimum then
    y = y + U.T("Live guide opens at level " .. minimum .. ".", x, y + 2, w, "small", C.dim) + 10
  end
  if #actions > 0 then
    local each = math.floor((w - (#actions - 1) * 7) / #actions)
    for i, action in ipairs(actions) do
      U.btn(action[1], x + (i - 1) * (each + 7), y, each, action[2], action[3])
    end
    y = y + 32
  end
  local row = following and Q.routeRow()
  return y, row and row.section == section and row or nil
end

local function liveCard(U, x, y, w, row)
  local step, top = row.step, y
  local style = ns.questKindStyle(ns.questStepKind(step), step)
  local art = ns.questIcon(step)
  local xText = x + 12
  if art then
    U.icon(art, xText, y + 10, 22):EnableMouse(false)
    xText = xText + 30
  end
  y = y + 10 + U.T("LIVE STEP  |  " .. style.label, xText, y + 10, x + w - xText - 14, "label", C.gold) + 6
  y = y + U.T(Q.label(step), x + 14, y + 4, w - 28, "head", C.light) + 12
  y = y + U.T(Q.detail(step, row.requiredFor), x + 14, y, w - 28, "body", C.light) + 15
  U.box(x, top, w, y - top, C.panel, C.edge)
  U.rect(x + 1, top + 6, 3, y - top - 12, style.color, "border", 2)
  return y + 10
end

local function milestoneStatus(entry, i)
  if entry.cleared[i] then return "Done" end
  local quest = entry.task.steps[i][3]
  local log = quest and Q.log(quest)
  if log then return log.ready and "Ready" or "In log" end
  if entry.first == i then return "Next" end
  return "To do"
end

local function stepPage(U, x, y, w, entry, db, live)
  local task = entry.task
  local i = selectedStep or entry.first or #task.steps
  local step = task.steps[i]
  local showingGear = entry.gear and i == 1
  if live and not selectedStep then
    y = liveCard(U, x, y, w, live)
  else
    local top = y
    local status = (live and "STEP PREVIEW") or (entry.cleared[i] and "COMPLETE")
      or (entry.first == i and "CURRENT STEP" or "STEP PREVIEW")
    U.T(status, x + 15, y + 13, w - 122, "label", C.inkSoft)
    U.T("Step " .. i .. " of " .. #task.steps, x + w - 100, y + 13, 85, "small", C.inkSoft, "RIGHT")
    y = y + 33 + U.T(step[1], x + 15, y + 33, w - 30, "head", C.ink) + 6
    y = y + U.T(step[2], x + 15, y, w - 30, "body", C.ink) + 13
    U.box(x, top, w, y - top, C.parch, C.edge)
    if live then
      U.btn("Back to live step", x, y + 6, w, function() selectedStep = nil; U.refreshTop() end)
      y = y + 35
    elseif entry.confirmed[i] and not showingGear then
      y = y + 7 + U.T("Completed in game", x + 12, y + 7, w - 24, "small", C.green) + 9
    elseif not showingGear then
      U.check("Done", x + 5, y + 2, entry.manual and entry.manual[i], function()
        db.maxLevelPrep = db.maxLevelPrep or {}
        local manual = db.maxLevelPrep[task.id] or {}
        db.maxLevelPrep[task.id] = manual
        manual[i] = not manual[i] or nil
        selectedStep = nil
        U.refresh()
      end, step[1])
      y = y + 34
    end
  end
  y = boardHeading(U, y + 8, w, live and "PREP MILESTONES" or "GUIDE STEPS")
  local ledger = y
  for n, row in ipairs(task.steps) do
    local topRow = y
    local current = (not live or selectedStep) and i == n
    local status = milestoneStatus(entry, n)
    local tone = entry.cleared[n] and { 0.21, 0.38, 0.13 } or current and { 0.49, 0.25, 0.09 } or SOFT_INK
    if entry.gear and n == 1 then status = entry.gear.count .. "/" .. #entry.gear.set end
    U.plate(x + 9, y + 7, 23, 19, PAPER, current and BRASS or RULE)
    U.T(entry.cleared[n] and "+" or tostring(n), x + 9, y + 10, 23, "small", tone, "CENTER")
    local h = U.T(row[1], x + 42, y + 8, w - 108, "body", INK)
    U.T(status, x + w - 61, y + 10, 50, "small", tone, "RIGHT")
    y = y + math.max(33, h + 17)
    if n < #task.steps then U.rect(x + 8, y, w - 16, 1, RULE, "border") end
    if current then U.rect(x + 1, topRow + 5, 3, y - topRow - 10, BRASS, "border", 2) end
    U.hit(x, topRow, w, y - topRow, row[1], row[2], function() selectedStep = n; U.refreshTop() end,
      "Preview: " .. row[1])
    y = y + 4
  end
  sheet(U, x, ledger, w, y - ledger)
  if entry.gear then y = ns.drawPrepGear(U, x, y + 12, w, entry.gear) end
  return y
end

function ns.renderMaxLevelPrep(U, W, level, openGuide)
  local faction = Q.try(UnitFactionGroup, "player")
  local defaults = TASKS[faction]
  if not defaults then
    local y = U.sectionTitle("Max Level Prep", 0)
    return y + U.T("Your faction's checklist will load when your character enters the world.", 0, y, W, "body", C.dim)
  end
  if active == "dungeon-plan" then
    return ns.drawPrepDungeon(U, W, level, faction, openGuide, function(id)
      openTask(U, id, id and "dungeon-plan")
    end)
  end
  local tasks = {}
  for _, task in ipairs(defaults) do tasks[#tasks + 1] = task end
  for _, guide in ipairs(ns.guidePacks.sections(faction)) do
    if guide.prep then tasks[#tasks + 1] = guide.prep end
  end
  local db, shown, featured = ns.charDB()
  local access, other, community = {}, {}, {}
  for _, task in ipairs(tasks) do
    local gear = task.id == "dungeon-set" and ns.prepGear() or nil
    local entry = taskProgress(task, db.maxLevelPrep, gear)
    if task.id == active then shown = entry end
    if task.id == "onyxia" then featured = entry
    else
      local group = task.id:match("^pack:") and community or ACCESS[task.id] and access or other
      group[#group + 1] = entry
    end
  end

  if shown then
    U.btn(backTo and "Back to dungeon plan" or "Back to prep checklist", 0, 0, 165, function() openTask(U, backTo) end)
    local y = taskHeader(U, 30, W, shown)
    local live
    y, live = routeActions(U, 0, y, W, shown, openGuide)
    return stepPage(U, 0, y, W, shown, db, live)
  end

  return spread(U, cover(U, W, level, featured), W, level, access, other, community)
end

local gearEvents = CreateFrame("Frame")
for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "BAG_UPDATE_DELAYED", "PLAYER_EQUIPMENT_CHANGED", "PLAYERBANKSLOTS_CHANGED", "BANKFRAME_OPENED" }) do
  pcall(gearEvents.RegisterEvent, gearEvents, event)
end
gearEvents:SetScript("OnEvent", function()
  local j = ns.journey
  if ns.started and j and j.recordPrep then
    if Q.itemCount(12382) > 0 then j.recordPrep("city-key", "Added the Key to the City to your collection.", "Stratholme") end
    if Q.itemCount(18249) > 0 then j.recordPrep("crescent", "Added the Crescent Key to your collection.", "Dire Maul") end
    local gear = ns.prepGear()
    if gear then
      if gear.count == #gear.set then
        j.recordPrep("dungeon-set", "Collected all eight class dungeon pieces for " .. gear.set.name .. ".", "Dungeon Set 1 and its upgrades")
      end
      if gear.upgrades == #gear.set then
        j.recordPrep("dungeon-set-upgraded", "Completed your class's Dungeon Set 2 upgrades.", gear.set.name)
      elseif gear.upgrades > 0 then
        j.recordPrep("dungeon-set-first-upgrade", "Added your first Dungeon Set 2 upgrade to your collection.", gear.set.name)
      end
    end
  end
  ns.refreshTab("prep")
  if ns.refreshQuestTab then ns.refreshQuestTab() end
end)

ns.addTab("prep", "Max Level Prep", function()
  local UI = ns.ui
  return ns.renderMaxLevelPrep(UI, UI.W, UnitLevel("player") or 1, ns.openQuestGuide and function(guide) ns.openQuestGuide(guide, "prepTab") end)
end, 720)
