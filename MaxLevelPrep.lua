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
local GROUPS = {
  onyxia = "RAID ATTUNEMENT", ["dungeon-set"] = "GEAR TO COLLECT",
  shadowforge = "DUNGEON KEYS", commission = "OTHER PREP", core = "LATER CONTENT",
}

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
  return { task = task, done = done, first = first, cleared = cleared, confirmed = confirmed, manual = manual, gear = gear }
end

local function meter(U, x, y, w, done, total, color)
  U.rect(x, y, w, 3, C.bg, "border", 1)
  if done > 0 then U.rect(x, y, math.max(2, w * done / total), 3, color, "border", 2) end
end

local active, selectedStep

local function openTask(U, id)
  active, selectedStep = id, nil
  U.refreshTop()
end

local function actionLabel(progress)
  if not progress.first then return "Review guide" end
  return progress.done == 0 and "Start guide" or "Continue guide"
end

local function taskRail(U, w, y, entries, level, shown)
  for _, entry in ipairs(entries) do
    local task = entry.task
    local group = GROUPS[task.id]
    if group then y = y + U.T(group, 0, y, w, "label", C.gold) + 5 end
    local top, current = y, entry == shown
    local color = entry.first and (current and C.accent or C.edgeSoft) or C.green
    local icon = U.icon(ICONS[task.id] or "INV_Misc_Book_09", 8, top + 9, 24)
    icon:EnableMouse(false)
    y = top + 7 + U.T(task.title, 40, top + 7, w - 51, "body", C.light) + 4
    local status = entry.first and ("Suggested " .. task.level .. "+") or "Complete"
    local tone = not entry.first and C.green or (level >= task.level and C.gold or C.dim)
    U.T(status, 40, y, w - 70, "small", tone)
    U.T(entry.done .. "/" .. #task.steps, w - 33, y, 25, "small", C.dim, "RIGHT")
    y = math.max(y + 15, top + 46)
    meter(U, 8, y, w - 16, entry.done, #task.steps, color)
    y = y + 8
    U.box(0, top, w, y - top, C.panel, color)
    if current then U.rect(0, top, 3, y - top, color, "border", 2) end
    U.hit(0, top, w, y - top, task.title, task.summary, function() openTask(U, task.id) end,
      actionLabel(entry) .. ": " .. task.title)
    y = y + 7
  end
  return y
end

local function taskHeader(U, x, y, w, entry)
  local task, top = entry.task, y
  U.icon(ICONS[task.id] or "INV_Misc_Book_09", x + 12, y + 12, 38):EnableMouse(false)
  y = y + 10
  y = y + U.T(task.priority, x + 62, y, w - 74, "label", C.gold) + 3
  y = y + U.T(task.title, x + 62, y, w - 74, "head", C.light) + 9
  y = math.max(y, top + 59)
  U.T("Suggested level " .. task.level .. "+", x + 12, y, w - 126, "small", C.dim)
  y = y + U.T(entry.done .. "/" .. #task.steps .. " complete", x + w - 111, y, 99, "small",
    entry.first and C.light or C.green, "RIGHT") + 8
  meter(U, x + 12, y, w - 24, entry.done, #task.steps, entry.first and C.accent or C.green)
  y = y + 11
  U.box(x, top, w, y - top, C.panel, C.edge)
  U.rect(x, top, 3, y - top, C.accent, "border", 2)
  return y + 12
end

local function routeActions(U, x, y, w, entry, openGuide)
  local section = entry.task.guide and Q.section(entry.task.guide)
  if not section then return y end
  local enabled = Q.guidanceMode() ~= "off"
  local following = Q.guideEnabled() and Q.followingPrep(section)
  local minimum = enabled and Q.guideMinimum(section)
  if enabled and not minimum then
    local primary = following and "Show step window" or "Load step guide"
    local width = openGuide and (w - 8) / 2 or w
    U.btn(primary, x, y, width, function()
      selectedStep = nil
      ns.followPrepQuestGuide(section)
      U.refreshTop()
    end, true)
    if openGuide then
      U.btn("View full route", x + width + 8, y, width, function() openGuide(section) end)
    end
    y = y + 30
  else
    if minimum then
      y = y + U.T("Live guide opens at level " .. minimum .. ".", x, y + 4, w, "small", C.dim) + 12
    end
    if openGuide then
      U.btn("View full route", x, y, w, function() openGuide(section) end)
      y = y + 30
    end
  end
  if following and section.side then
    local label = Q.guidanceMode() == "prep" and "Stop step guide" or "Return to leveling"
    U.btn(label, x, y, w, function() ns.returnFromPrepQuestGuide(section) end)
    y = y + 29
  end
  local row = following and Q.routeRow()
  return y + 4, row and row.section == section and row or nil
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
  y = y + 8 + U.T("LIVE STEP  |  " .. style.label, xText, y + 8, x + w - xText - 12, "label", C.gold) + 6
  y = y + U.T(Q.label(step), xText, y, x + w - xText - 12, "head", C.light) + 8
  y = y + U.T(Q.detail(step, row.requiredFor), x + 12, y, w - 24, "body", C.light) + 12
  U.box(x, top, w, y - top, C.panel, C.edge)
  U.rect(x, top, 3, y - top, style.color, "border", 2)
  return y + 10
end

local function milestoneStatus(entry, i)
  if entry.cleared[i] then return "Done", C.green end
  local quest = entry.task.steps[i][3]
  local log = quest and Q.log(quest)
  if log then return log.ready and "Ready" or "In log", C.gold end
  if entry.first == i then return "Next", C.gold end
  return "To do", C.dim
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
    local status = entry.cleared[i] and "COMPLETE" or (entry.first == i and "CURRENT STEP" or "STEP PREVIEW")
    U.rect(x, top, 3, 34, entry.cleared[i] and C.green or C.accent, "border", 2)
    U.T(status, x + 12, y + 11, w - 98, "label", C.inkSoft)
    U.T(i .. " / " .. #task.steps, x + w - 73, y + 11, 61, "small", C.inkSoft, "RIGHT")
    y = y + 31 + U.T(step[1], x + 12, y + 31, w - 24, "head", C.ink) + 5
    y = y + U.T(step[2], x + 12, y, w - 24, "body", C.ink) + 13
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
  y = y + U.T(live and "PREP MILESTONES" or "GUIDE STEPS", x, y + 4, w, "label", C.gold) + 10
  for n, row in ipairs(task.steps) do
    local topRow = y
    local current = (not live or selectedStep) and i == n
    local status, tone = milestoneStatus(entry, n)
    if entry.gear and n == 1 then status = entry.gear.count .. "/" .. #entry.gear.set end
    U.plate(x + 7, y + 6, 23, 20, C.panel, tone)
    U.T(tostring(n), x + 7, y + 9, 23, "small", tone, "CENTER")
    local h = U.T(row[1], x + 39, y + 8, w - 97, "body", C.light)
    U.T(status, x + w - 53, y + 10, 44, "small", tone, "RIGHT")
    y = y + math.max(32, h + 17)
    U.box(x, topRow, w, y - topRow, C.panel, current and C.accent or C.edgeSoft)
    U.hit(x, topRow, w, y - topRow, row[1], row[2], function() selectedStep = n; U.refreshTop() end,
      "Preview: " .. row[1])
    y = y + 4
  end
  if showingGear then y = ns.drawPrepGear(U, x, y + 10, w, entry.gear) end
  return y
end

function ns.renderMaxLevelPrep(U, W, level, openGuide)
  local y = U.sectionTitle("Max Level Prep", 0)
  local faction = Q.try(UnitFactionGroup, "player")
  local defaults = TASKS[faction]
  if not defaults then
    return y + U.T("Your faction's checklist will load when your character enters the world.", 0, y, W, "body", C.dim)
  end
  local tasks = {}
  for _, task in ipairs(defaults) do tasks[#tasks + 1] = task end
  for _, guide in ipairs(ns.guidePacks.sections(faction)) do
    if guide.prep then tasks[#tasks + 1] = guide.prep end
  end
  local db, entries, shown, completed = ns.charDB(), {}, nil, 0
  for i, task in ipairs(tasks) do
    local gear = task.id == "dungeon-set" and ns.prepGear() or nil
    local entry = taskProgress(task, db.maxLevelPrep, gear)
    entries[i] = entry
    if task.id == active then shown = entry end
    if not entry.first then completed = completed + 1 end
  end
  local rail = math.min(183, math.floor(W * 0.35))
  local x, w = rail + 14, W - rail - 14
  U.T(completed .. "/" .. #entries .. " guides complete", x, y, w, "small", C.dim, "RIGHT")
  local railBottom = taskRail(U, rail, y + 21, entries, level, shown)
  if shown then
    U.btn("Back to prep checklist", x, y, 153, function() openTask(U, nil) end)
    y = taskHeader(U, x, y + 33, w, shown)
    local live
    y, live = routeActions(U, x, y, w, shown, openGuide)
    y = stepPage(U, x, y, w, shown, db, live)
  else
    y = y + 21
    local entry = entries[1]
    for _, candidate in ipairs(entries) do
      if candidate.first then entry = candidate; break end
    end
    local task = entry.task
    y = taskHeader(U, x, y, w, entry)
    local top = y
    y = y + 12 + U.T(task.summary, x + 12, y + 12, w - 24, "body", C.ink) + 12
    U.box(x, top, w, y - top, C.parch, C.edge)
    U.btn(actionLabel(entry), x, y + 9, w, function() openTask(U, task.id) end, true)
    y = y + 42
  end
  return math.max(y, railBottom)
end

local gearEvents = CreateFrame("Frame")
for _, event in ipairs({ "BAG_UPDATE_DELAYED", "PLAYER_EQUIPMENT_CHANGED", "PLAYERBANKSLOTS_CHANGED", "BANKFRAME_OPENED" }) do
  pcall(gearEvents.RegisterEvent, gearEvents, event)
end
gearEvents:SetScript("OnEvent", function()
  ns.refreshTab("prep")
  if ns.refreshQuestTab then ns.refreshQuestTab() end
end)

ns.addTab("prep", "Max Level Prep", function()
  local UI = ns.ui
  return ns.renderMaxLevelPrep(UI, UI.W, UnitLevel("player") or 1, ns.openQuestGuide and function(guide) ns.openQuestGuide(guide, "prepTab") end)
end)
