-- Run summaries use the faction routes in QuestDungeonData3060.lua,
-- QuestHordeDungeons4560.lua, QuestSpecialData.lua and QuestForeverDungeons.lua.
local _, ns = ...
local Q = ns.quests

local BRD = {
  { id = 3802, name = "Dark Iron Legacy", minimum = 48,
    before = "As a ghost, talk to Franclorn Forgewright on the central ledge in Blackrock Mountain. Finish his first conversation and take the follow-up before resurrecting.",
    inside = "Kill Fineous Darkvire near the Black Anvil for Ironfel. Return it to Franclorn's statue in the Shrine of Thaurissan for the Shadowforge Key.", insideTurnIn = true },
  { id = 7848, name = "Attunement to the Core", minimum = 55, offer = "If offered",
    before = "Ask Lothos Riftwaker on the ledge near the BRD entrance. Pick this up if it is available on your realm.",
    inside = "With the quest in your log, take the Core Fragment beside the Molten Core portal.",
    after = "Return to Lothos near the BRD entrance to unlock the shortcut." },
}

local BRD_ALLIANCE = {
  { id = 4241, name = "Marshal Windsor", minimum = 48, requires = 4224,
    before = "After The True Masters, take Marshal Maxwell's quest at Morgan's Vigil. If it is missing, continue the Onyxia chain first.",
    inside = "Find Windsor in the Detention Block and accept Abandoned Hope from him.", insideTurnIn = true },
  { id = 4242, name = "Abandoned Hope", requires = 4241,
    inside = "Take Abandoned Hope from Windsor before leaving the Detention Block.",
    after = "Report to Marshal Maxwell at Morgan's Vigil. This unlocks the note for a later run." },
  { id = 4264, name = "A Crumpled Up Note", minimum = 50, requires = 4242,
    inside = "After Abandoned Hope, look for the note on Anvilrage enemies. Read it and take it to Windsor in his cell.", insidePickup = true, insideTurnIn = true },
  { id = 4282, name = "A Shred of Hope", minimum = 50, requires = 4264,
    inside = "Accept from Windsor after the note. Kill General Angerforge and Golem Lord Argelmach for his papers and return them to him.", insidePickup = true, insideTurnIn = true },
  { id = 4322, name = "Jail Break!", minimum = 50, requires = 4282,
    inside = "After returning the papers, clear the cell block and escort Windsor out. Agree on the escort with your group before starting.", insidePickup = true,
    after = "Report to Marshal Maxwell at Morgan's Vigil, then pick up Stormwind Rendezvous." },
  { id = 4286, name = "The Good Stuff", minimum = 50,
    before = "Optional. Pick up from Oralius at Morgan's Vigil.",
    inside = "Loot Dark Iron Fanny Packs from the dwarves as you clear.",
    after = "Take the fanny packs back to Oralius." },
  { id = 4263, name = "Incendius!", minimum = 48, requires = 4262,
    before = "Optional. Finish Overmaster Pyron for Jalinda Sprig at Morgan's Vigil, then accept her follow-up.",
    inside = "Kill Lord Incendius at the Black Anvil.",
    after = "Return to Jalinda Sprig at Morgan's Vigil." },
}

local BRD_HORDE = {
  { id = 4081, name = "KILL ON SIGHT: Dark Iron Dwarves", minimum = 48,
    before = "Optional. Read the WANTED poster at Kargath.",
    inside = "Kill Anvilrage Guardsmen, Wardens and Footmen in the Detention Block and nearby halls.",
    after = "Report to Warlord Goretooth at Kargath." },
  { id = 7201, name = "The Last Element", minimum = 48,
    before = "Optional. Ask Shadowmage Vivian Lagrave at Kargath.",
    inside = "Loot Essence of the Elements from golems and fire elementals.",
    after = "Bring the essence to Shadowmage Vivian Lagrave." },
  { id = 3907, name = "Disharmony of Fire", minimum = 48, requires = 3906,
    before = "Optional. Finish Disharmony of Flame for Thunderheart at Kargath, then take the follow-up.",
    inside = "Kill Lord Incendius at the Black Anvil and loot the Tablet of Kurniya.",
    after = "Return to Thunderheart at Kargath." },
}

local BLACKMAW = {
  { id = 92069, name = "Claws That Rend, Tusks that Gore", minimum = 45,
    before = "Pick up from Ogtinc in Azshara (42.4, 42.7).",
    inside = "Loot the tusks from Bonesnout and the claws from Withermaw.",
    after = "Return to Ogtinc in Azshara." },
  { id = 97327, name = "Blackmaw Pouches", minimum = 55,
    before = "Pick up from Ekkal in Azshara (42.0, 38.9).",
    inside = "Loot five pouches from Blackmaw and Legashi enemies.",
    after = "Return to Ekkal in Azshara." },
}

local TERRACE = {
  { name = "Power Crystals for Nanaya", offer = "Group prep",
    before = "If your group plans to fight Nanaya, bring 15 Power Crystals of each color. One player needs all 15 of a color to activate its panel. You can gather missing crystals inside.",
    inside = "Red calls Cinder, blue calls Snowtalon, yellow calls Bolt and green calls Vitrix. Defeat all four, then return to the Pillar of Assimilation." },
}

local RUNS = {
  { name = "Blackrock Depths", short = "Blackrock Depths", id = "dungeon-blackrock-depths",
    instance = 230, icon = "INV_Misc_Key_08", place = "Blackrock Mountain", level = "50-60", common = BRD,
    note = "Use the chains inside Blackrock Mountain to descend to the portal. Agree on a prison, key or deep run when you form the group.",
    Alliance = BRD_ALLIANCE, Horde = BRD_HORDE },
  { name = "Blackmaw Hold", short = "Blackmaw Hold", id = "dungeon-blackmaw-hold",
    instance = 2974, icon = "INV_Misc_MonsterClaw_04", place = "Azshara", level = "55-60", common = BLACKMAW,
    note = "Enter through the carved bear-head gate (38.5, 33.3). Follow the tunnel north and uphill to the portal. At 60, the portal behind Varrox Bleakhoof leads into the Barrow Deeps raid.",
    Alliance = {
      { id = 92344, name = "Get to the Roots of It", minimum = 45, requires = 92345,
        before = "Take Beneath Nordrassil from Commander Truesong in Azshara to Mathrengyl Bearwalker in Darnassus, then accept the follow-up.",
        inside = "Gather ten Nordrassil Root Caps inside the hold.", after = "Return to Mathrengyl Bearwalker in Darnassus." },
    },
    Horde = {
      { id = 92343, name = "Get to the Roots of It", minimum = 45, requires = 92346,
        before = "Take Beneath Nordrassil from Jediga in Azshara to Nara Wildmane in Thunder Bluff, then accept the follow-up.",
        inside = "Gather ten Nordrassil Root Caps inside the hold.", after = "Return to Nara Wildmane in Thunder Bluff." },
    },
  },
  { name = "The Shaper's Terrace", short = "Shaper's Terrace", id = "dungeon-shapers-terrace",
    instance = 3001, icon = "INV_Misc_Gem_Crystal_02", place = "Un'Goro Crater", level = "58-60", common = TERRACE,
    note = "From Marshal's Refuge, take the trail by the Northern Crystal Pylon to the portal. Keep the Direhorn Matriarch's Heart and the Stone Heart of the Watcher: your Tier 1 chest needs both.",
    Alliance = {
      { id = 95924, name = "Panic at the Digsite", minimum = 55,
        before = "Pick up from Curator Thorius at the Hall of Explorers in Ironforge.",
        inside = "Kill Ravasaur Matriarchs, Ironhide Ravasaurs and Venomridge by the tar pools.", after = "Return to Curator Thorius in Ironforge." },
      { id = 95925, name = "Mapping the Way Forward", minimum = 55,
        before = "Pick up from Curator Thorius and get your cartographer's kit before leaving Ironforge.",
        inside = "Use the kit to survey the five landmarks listed in the quest log.", after = "Return to Curator Thorius in Ironforge." },
    },
    Horde = {
      { id = 97049, name = "Essence of Seeping Slimes", minimum = 55,
        before = "Pick up from Chemist Fuely in the Undercity.",
        inside = "Loot eight Seeping Slime Essences from slimes by the tar pools.", after = "Return to Chemist Fuely in the Undercity." },
      { id = 95926, name = "The Dark Crystal", minimum = 55,
        before = "Pick up from Master Apothecary Faranell in the Undercity.",
        inside = "Gather the Drained Crystal Fragment near the Achromatic Crystal.", after = "Return to Master Apothecary Faranell in the Undercity." },
      { id = 95928, name = "Crystalline Elements", minimum = 55,
        before = "Pick up from Mayena Earthseeker in Mulgore.",
        inside = "Collect the Moist, Charged, Noxious and Fiery Crystals as you clear.", after = "Return to Mayena Earthseeker in Mulgore." },
    },
  },
}

local selected, phaseByRun, hideDone = 1, {}, false
function ns.prepJourneyDungeon(instance)
  for _, run in ipairs(RUNS) do
    if run.instance == instance then return true end
  end
end
local phases = {
  { "before", "BEFORE YOU GO", "INV_Misc_Map_01" },
  { "inside", "INSIDE", "INV_Sword_04" },
  { "after", "AFTER THE RUN", "INV_Misc_Note_01" },
}

local function status(P, task, phase, level)
  if not task.id then return task.offer, P.inkSoft end
  if Q.turnedIn(task.id) then return "Done", P.green end
  local entry = Q.log(task.id)
  if entry then
    if phase == "before" then return "In log", P.green end
    if entry.ready then
      if phase == "inside" and task.after then return "Done", P.green end
      return "Turn in", P.gold
    end
    return phase == "after" and "After objective" or "In progress", P.gold
  end
  if task.minimum and level < task.minimum then return "Level " .. task.minimum, P.inkSoft end
  if task.requires and not Q.turnedIn(task.requires) then return "Needs lead-in", P.inkSoft end
  if phase == "before" then return task.offer or "Pick up", P.gold end
  if phase == "inside" and (task.insidePickup or not task.before) then return "Starts inside", P.gold end
  return "After pickup", P.inkSoft
end

local ACTIONABLE = { ["Pick up"] = true, ["Turn in"] = true, ["In progress"] = true, ["Starts inside"] = true }

local function drawPhase(U, P, x, y, w, phase, tasks, level)
  local key, title, icon = phase[1], phase[2], phase[3]
  local rows, ready, done = {}, 0, 0
  for _, task in ipairs(tasks) do
    if task[key] then
      local label, tone = status(P, task, key, level)
      if ACTIONABLE[label] then ready = ready + 1 end
      if label == "Done" then done = done + 1 end
      if not hideDone or label ~= "Done" then
        rows[#rows + 1] = { task = task, label = label, tone = tone }
      end
    end
  end
  U.icon(icon, x, y, 20):EnableMouse(false)
  local counts = ready .. " available now" .. (done > 0 and ("  |  " .. done .. " done") or "")
  local statusW = w >= 350 and 173 or 108
  local h = U.T(title, x + 27, y + 3, w - statusW - 37, "label", P.ink)
  local statusH = U.T(counts, x + w - statusW, y + 3, statusW, "small",
    ready > 0 and P.gold or P.inkSoft, "RIGHT")
  y = y + math.max(20, h + 3, statusH + 3) + 6
  U.rect(x, y, w, 1, P.edge, "border")
  y = y + 4
  if #rows == 0 then
    local empty = done > 0 and "Everything in this phase is complete." or "No activities for this phase."
    return y + 8 + U.T(empty, x + 9, y + 8, w - 18, "body", P.inkSoft)
  end
  for _, row in ipairs(rows) do
    local top, task = y, row.task
    local titleY = y + 8
    if w >= 350 then
      local nameH = U.T(task.name, x + 9, titleY, w - 129, "body", P.ink)
      local statusH = U.T(row.label, x + w - 112, titleY + 1, 103, "label", row.tone, "RIGHT")
      y = titleY + math.max(nameH, statusH + 1) + 6
    else
      y = titleY + U.T(task.name, x + 9, titleY, w - 18, "body", P.ink) + 3
      y = y + U.T(row.label, x + 9, y, w - 18, "label", row.tone) + 4
    end
    y = y + U.T(task[key], x + 9, y, w - 18, w >= 400 and "reading" or "body", P.ink) + 9
    if ACTIONABLE[row.label] then
      U.rect(x, top + 3, w, y - top - 5, P.wash, nil, -2)
      U.rect(x, top + 3, 2, y - top - 5, P.gold, "border", 2)
    end
    U.rect(x, y, w, 1, P.edgeSoft, "border")
    y = y + 2
  end
  return y
end

local function runIndex(U, P, B, x, y, w, faction, run, openGuide, openTask)
  y = B.heading(U, P, "CHOOSE A DUNGEON", x, y, w)
  for i, option in ipairs(RUNS) do
    y = B.button(U, P, x, y, w, option.short, function()
      selected = i
      U.refreshTop()
    end, i == selected, option.icon)
  end

  local section = Q.section(run.id)
  local canFollow = section and Q.guidanceMode() ~= "off" and not Q.guideMinimum(section)
  if section and (canFollow or openGuide) then
    y = B.heading(U, P, "DUNGEON GUIDE", x, y + 10, w)
    if canFollow then
      local label = Q.followingPrep(section) and "Show dungeon steps" or "Load dungeon steps"
      y = B.button(U, P, x, y, w, label, function() ns.followPrepQuestGuide(section) end, true)
    end
    if openGuide then
      y = B.button(U, P, x, y, w, "Open dungeon guide", function() openGuide(section) end)
    end
  end
  if selected == 1 then
    y = B.heading(U, P, "RELATED CHECKLISTS", x, y + 10, w)
    if faction == "Alliance" then
      y = B.button(U, P, x, y, w, "Onyxia", function() openTask("onyxia") end)
    end
    y = B.button(U, P, x, y, w, "Shadowforge Key", function() openTask("shadowforge") end)
    y = B.button(U, P, x, y, w, "Molten Core shortcut", function() openTask("core") end)
  end
  return y
end

function ns.drawPrepDungeon(U, P, w, level, faction, openGuide, openTask, viewport)
  local B = ns.prepBook
  local run = RUNS[selected]
  local meta = run.place .. "  |  Levels " .. run.level .. "  |  5 players"
  local y = B.header(U, w, "Back to prep checklist", function() openTask(nil) end,
    run.icon, run.name, meta, run.note)
  local V = B.layout(U, P, w, y, 0.35, viewport)
  local left = runIndex(U, P, B, V.lx, y + 17, V.lw, faction, run, openGuide, openTask)
  local right = y + 18
  local phase = phaseByRun[selected] or 1
  right = right + U.segments(V.rx, right, V.rw, { "Before you go", "Inside", "After the run" }, phase, function(i)
    phaseByRun[selected] = i
    U.refresh()
  end) + 7
  U.check("Hide done", V.rx, right, hideDone, function()
    hideDone = not hideDone
    U.refresh()
  end, "Hide completed activities in the dungeon planner.", P.ink)
  right = right + 34
  local tasks = {}
  for _, group in ipairs({ run.common, run[faction] }) do
    for _, task in ipairs(group) do tasks[#tasks + 1] = task end
  end
  right = drawPhase(U, P, V.rx, right, V.rw, phases[phase], tasks, level)
  return B.finish(V, left, right, 210)
end
