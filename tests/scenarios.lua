-- Test scenarios. Each S.<name>() raises on failure; tests/run.py runs them per class and API variant.
-- They only use what a player (or the client) can reach: events, /codex, frames by global name,
-- clicks, drags and hovers, so they keep working however the addon is organised inside.

local S = {}
SCENARIOS = S

-- The client's talent-window toggle (the addon hooks it if it exists at login).
function ToggleTalentFrame() if ToggleTalentFrame_Mock then ToggleTalentFrame_Mock() end end

local function check(cond, msg, level)
  if not cond then error("ASSERT: " .. msg, (level or 1) + 1) end
end

local function D() return LevelingCodexData and LevelingCodexData[MOCK.class] end
local function win() return _G.LevelingCodexFrame end
local function toast() return _G.LevelingCodexToast end
local function slash(msg) SlashCmdList.LEVELINGCODEX(msg) end

local function chatHas(pat)
  for _, line in ipairs(MOCK.chat) do if line:find(pat) then return true end end
  return false
end

local function labelOf(b)
  return b.codexLabel or (b.label and b.label._text) or b._text
end

local function findButton(root, pred)
  for _, b in ipairs(MOCK.buttons(root)) do
    local l = labelOf(b)
    if l and pred(l, b) then return b end
  end
end

-- Tabs that sit in a group's strip (the tab under the window opens the group).
local TAB_GROUP = { ["This Level"] = "Leveling", Talents = "Leveling", Trainer = "Leveling", Macros = "Leveling",
  Tips = "Leveling", Gold = "Stats" }

local function click(root, text, mouse)
  local b = findButton(root, function(l) return l == text end)
  if not b and root == win() and TAB_GROUP[text] then
    local group = findButton(root, function(l) return l == TAB_GROUP[text] end)
    if group then group:Click(mouse) end
    b = findButton(root, function(l) return l == text end)
  end
  -- Settings come in pages: look through each one.
  if not b and root == win() and findButton(root, function(l) return l == "Map and arrow" end) then
    for _, page in ipairs({ "General", "Questing", "Map and arrow", "Group", "Helpers" }) do
      local control = findButton(root, function(l) return l == page end)
      if control then control:Click() end
      b = findButton(root, function(l) return l == text end)
      if b then break end
    end
  end
  -- Follow the redesigned board's visible navigation when an older scenario asks for a
  -- control that moved to an area, a focused options page, or another grid page.
  if not b and root == win() then
    local function press(name)
      local control = findButton(root, function(l) return l == name end)
      if control then control:Click(mouse); return true end
    end
    if text == "Step" then press("Route")
    elseif text == "Show all steps" then press("Area steps")
    elseif text:find("^Track ") or text:find("^Untrack ") or text:find("^Show ") then press("In progress") end
    b = findButton(root, function(l) return l == text end)
    if not b then
      local group = ({ ["Fastest"] = "Your route", ["Every quest"] = "Your route", ["Recommended"] = "Your route", ["All"] = "Your route", ["None"] = "Your route",
        ["Ask"] = "Your route", ["Always take"] = "Your route", ["Always skip"] = "Your route", ["Auto-accept"] = "Helpers", ["Auto turn-in"] = "Helpers",
        ["Auto-fly and bind"] = "Helpers", ["Sell junk"] = "Helpers", ["Repair"] = "Helpers", ["Minimap"] = "Map and step window", ["World map"] = "Map and step window",
        ["Compact"] = "Map and step window", ["2 steps"] = "Map and step window", ["5 steps"] = "Map and step window", ["10 steps"] = "Map and step window",
        ["Step window size -"] = "Map and step window", ["Step window size +"] = "Map and step window", ["Party steps"] = "Party play", ["Share quests"] = "Party play",
        ["Ping together"] = "Party play", ["Steps done"] = "Party play", ["Quest items"] = "Party play", ["Progress"] = "Party play", ["Flights"] = "Party play" })[text]
      if group and press("Back to options") then press(group)
      elseif group then press(group) end
      b = findButton(root, function(l) return l == text end)
    end
    for _ = 1, 40 do
      if b then break end
      if not (press("Next dungeons page") or press("Next guides page")) then break end
      b = findButton(root, function(l) return l == text end)
    end
  end
  check(b, "no button '" .. text .. "'", 2)
  b:Click(mouse)
  return b
end

local function hover(b)
  MOCK.fire(b, "OnEnter")
  MOCK.fire(b, "OnLeave")
end

local function questViewer()
  local frame = _G.LevelingCodexQuestViewer
  check(frame and frame:IsShown(), "quest viewer shown")
  return frame
end

local function questText(root, value)
  local texts = {}
  for _, child in ipairs({ root:GetRegions() }) do
    if child:IsShown() and child._text and child._text:find(value, 1, true) then return true end
    -- the step title shows the name; its full label ("Accept - X") is its codexLabel
    if child:IsShown() and type(child.codexLabel) == "string" and child.codexLabel:find(value, 1, true) then return true end
    if child:IsShown() and child._text and child._text ~= "" then texts[#texts + 1] = child._text end
  end
  -- A checklist row in the step window shows its goal and its count apart: "Kobold Vermin" "4/10".
  if #texts == 2 and (texts[1] .. " " .. texts[2]):find(value, 1, true) then return true end
  for _, child in ipairs({ root:GetChildren() }) do
    if child:IsShown() and questText(child, value) then return true end
  end
  return false
end

-- A piece of the step window whose text begins with this (UP NEXT lists the next step first).
local function questTextStarts(root, value)
  for _, child in ipairs({ root:GetRegions() }) do
    if child:IsShown() and child._text and child._text:sub(1, #value) == value then return true end
  end
  for _, child in ipairs({ root:GetChildren() }) do
    if child:IsShown() and questTextStarts(child, value) then return true end
  end
  return false
end

-- The Quests tab's Quest log sub-tab, with this queue's heading ("Missed quests (2)").
local function questQueue(name)
  click(win(), "Quest log")
  click(win(), name == "Missed quests" and "Missed pickups" or name)
  check(questText(win(), name .. " ("), "quest view is available: " .. name, 2)
end

-- A guide's button under Quests > Guides, opening folded level bands ("+ LEVELS ...") until it shows.
-- Guides opens on Your level; each view (All levels, Dungeons, Special, Class) shows one list.
local function guideButton(name)
  click(win(), "Guides")
  local function find() return findButton(win(), function(l) return l == name end) end
  local function pages()
    local b = find()
    for _ = 1, 40 do
      if b then return b end
      local next = findButton(win(), function(l) return l == "Next guides page" or l == "Next dungeons page" end)
      if not next then break end
      next:Click(); b = find()
    end
    return b
  end
  local b = pages()
  for _, view in ipairs({ "Your level", "All levels", "Dungeons", "Special", "Class" }) do
    if b then break end
    if view ~= "Dungeons" then click(win(), "Guides") end
    local tab = findButton(win(), function(l) return l == view end)
    if tab then
      tab:Click()
      b = pages()
      if not b and view == "All levels" then
        local bands = {}
        for _, control in ipairs(MOCK.buttons(win())) do
          local label = labelOf(control)
          if label and label:find("^LEVELS ") then bands[#bands + 1] = label end
        end
        for _, label in ipairs(bands) do
          click(win(), label); b = pages()
          if b then break end
          click(win(), "All level bands")
        end
      end
      while not b do
        local folded = findButton(win(), function(l) return l:find("^%+ LEVELS") ~= nil end)
        if not folded then break end
        folded:Click()
        b = find()
      end
    end
  end
  return b
end

-- Quests > Guides, then one of its views ("Your level", "All levels", "Dungeons", "Special", "Class").
local function guidesView(name)
  click(win(), "Guides")
  click(win(), name)
end

-- A button under Quests > Step (Resume active quest, Return to leveling, ...).
local function stepTool(name)
  click(win(), "Step")
  return click(win(), name)
end

-- Opens a guide's page and, for a leveling route or class guide, presses Start on it (a guide row
-- only opens its page). Dungeon and special pages are left open for their own buttons.
local function clickGuide(name)
  local b = guideButton(name)
  check(b, "no guide button '" .. name .. "'", 2)
  b:Click()
  local start = findButton(win(), function(l) return l == "Start this route" or l == "Start this guide" end)
  if start then start:Click() end
end

-- Browse the visible area nodes and six-card pages; data scenarios still inspect every authored
-- step, while the board itself is deliberately bounded. This never follows or advances a step.
local function walkRoute(visit)
  click(win(), "Route")
  local function press(name)
    local button = findButton(win(), function(l) return l == name end)
    if button then button:Click(); return true end
  end
  for _ = 1, 80 do if not press("Previous areas page") then break end end
  for _ = 1, 80 do
    local areas = {}
    for _, button in ipairs(MOCK.buttons(win())) do
      local label = labelOf(button)
      if label and label:find("^Area %d+:") then areas[#areas + 1] = label end
    end
    if #areas == 0 then break end
    for _, name in ipairs(areas) do
      press(name); press("Area steps")
      press("Show all steps")
      for _ = 1, 100 do
        local result = visit()
        if result then return result end
        if not press("Next steps page") then break end
      end
      press("Back to journey")
    end
    if not press("Next areas page") then break end
  end
  click(win(), "Route")
end

local function routeHas(text)
  local found = false
  walkRoute(function()
    if questText(win(), text) then found = true end
  end)
  return found
end

local function routeStep(title)
  return walkRoute(function()
    for _, button in ipairs(MOCK.buttons(win())) do
      if button:IsShown() and button.tipTitle == title then return button end
    end
  end)
end

local function guideHas(text)
  local function press(name)
    local b = findButton(win(), function(l) return l == name end)
    if b then b:Click(); return true end
  end
  local phases = {}
  for _, phase in ipairs({ "Prepare", "Inside", "Turn-ins" }) do
    local b = findButton(win(), function(l) return l == phase or l == phase .. " (now)" end)
    if b then phases[#phases + 1] = labelOf(b) end
  end
  if #phases == 0 then phases[1] = false end
  for _, phase in ipairs(phases) do
    if phase then press(phase) end
    for _ = 1, 80 do if not press("Previous guide area") then break end end
    for _ = 1, 80 do
      for _ = 1, 100 do
        if questText(win(), text) then return true end
        if not press("Next steps page") then break end
      end
      if not press("Next guide area") then break end
    end
  end
  return false
end

function S.questStart()
  local frame = questViewer()
  check(questText(frame, "A Threat Within"), "fresh Human route starts at A Threat Within")
  local target = _G.LevelingCodexQuestTarget
  check(target and target:IsShown() and target:GetAttribute("macrotext") == "/targetexact Deputy Willem",
    "the target button targets the step's quest giver")
  click(frame, "Next")
  check(questText(frame, "Accept - Nibbled-On Book"), "skipping the first quest skips its dependent steps")
  click(frame, "Back")
  check(questText(frame, "A Threat Within"), "back returns to initial step")
  click(frame, "Quests")
  check(not questText(win(), "Unverified") and not questText(frame, "Unverified"), "no Unverified labels for players")
  check(questText(frame, "Levels 1-5") and not findButton(frame, function(l) return l == "Pin" end),
    "the step window shows the level range and has no Pin button")
end

function S.questProgress()
  MOCK.questDone[783], MOCK.questDone[5261], MOCK.questDone[33] = true, true, true
  MOCK.questLog = { { questID = 7, objectives = { { text = "Kobold Vermin 4/10", numFulfilled = 4 } } } }
  S.login()
  check(questText(questViewer(), "Kobold Vermin 4/10"), "login resumes the active objective")
  check(LevelingCodexQuestArrow and LevelingCodexQuestArrow:IsShown(), "same-map arrow shown")
  MOCK.facing = nil
  MOCK.advance(0.5)
  check(questText(LevelingCodexQuestArrow, " yd"), "compass fallback when facing is absent")
  MOCK.questDone[7], MOCK.questLog = true, {}
  MOCK.event("QUEST_TURNED_IN", 7)
  check(not questText(questViewer(), "Kobold Vermin 4/10"), "turn-in clears completed objective")
end

function S.questClassic()
  C_QuestLog.GetInfo = function() return nil end
  C_QuestLog.GetQuestObjectives = function() return nil end
  C_QuestLog.IsQuestFlaggedCompleted = function() return nil end
  GetNumQuestLogEntries = function() return 1 end
  GetQuestLogTitle = function() return "Kobold Camp Cleanup", 2, nil, false, false, false, nil, 7 end
  GetNumQuestLeaderBoards = function() return 1 end
  GetQuestLogLeaderBoard = function() return "Kobold Vermin 3/10", "monster", false end
  IsQuestFlaggedCompleted = function(id) return id == 783 or id == 5261 or id == 33 end
  S.login()
  check(questText(questViewer(), "Kobold Vermin 3/10"), "classic fallback resumes objective")
end

function S.questPastRoute()
  MOCK.level = 31
  S.login()
  slash("quests")
  check(questText(win(), "Darkshire: Mor'Ladim and the Worgen"), "level 31 lists the Darkshire chapter")
  clickGuide("Wetlands")
  check(questText(questViewer(), "Wetlands"), "the Wetlands section is listed")
  clickGuide("Elwynn Forest")
  check(questText(questViewer(), "Elwynn Forest"), "can jump to the nearest available section")
end

function S.questNavigation()
  MOCK.level, MOCK.questX, MOCK.questY = 6, 43.77, 65.8
  for _, id in ipairs({ 2158, 96627, 95998, 96626, 54, 91772 }) do
    MOCK.questDone[id] = true
  end
  for _, id in ipairs({ 91775, 62, 60, 47 }) do
    MOCK.questLog[#MOCK.questLog + 1] = { questID = id }
  end
  S.login()
  local frame = questViewer()
  click(frame, "Next") -- hearth binding
  click(frame, "Next") -- training
  check(questText(frame, "Follow the road south"), "arrives at the first Elwynn travel step")
  MOCK.onTaxi = true
  MOCK.questX, MOCK.questY = 35.8, 80.3
  MOCK.event("ZONE_CHANGED_NEW_AREA")
  MOCK.advance(0.5)
  check(questText(frame, "Follow the road south"), "passing over a waypoint on a taxi does not complete it")
  MOCK.onTaxi = false
  MOCK.advance(0.5)
  check(not questText(frame, "Follow the road south"), "travel completes within range")
  check(questText(frame, "Accept - Lost Necklace"), "arrival advances to the farm quest")
end

function S.questTravelArrow()
  MOCK.race, MOCK.level, MOCK.questMap, MOCK.questX, MOCK.questY = "Skyborne", 19, 1433, 32.5, 31.5
  for _, section in ipairs(LevelingCodexQuests.ALLIANCE.sections) do
    if section.id == "lakeshire" then
      for _, step in ipairs(section.steps) do
        if step.quest == 124 then break end
        if step.type == "accept" then MOCK.questDone[step.quest] = true end
      end
    end
  end
  MOCK.questLog = { { questID = 124, objectives = { { text = "Redridge Brutes 4/10" } } } }
  MOCK.taxiNodes = { { "Stormwind, Elwynn", "CURRENT" }, { "Lakeshire, Redridge", "REACHABLE" } }
  S.login()
  slash("quests")
  stepTool("Resume active quest")
  local frame = questViewer()
  check(questText(frame, "Redridge Brutes 4/10"), "following the active Redridge objective")
  local arrow = LevelingCodexQuestArrow
  local art = arrow:GetRegions()
  check(art:IsShown() and math.abs(math.sin(art._rot) + 1) < 0.01, "east is right when facing north")

  MOCK.questMap, MOCK.questX, MOCK.questY = 1453, 77.2, 82.72
  MOCK.event("ZONE_CHANGED_NEW_AREA")
  check(questText(frame, "Redridge Brutes 4/10"), "travel keeps the same quest selected")
  check(questText(arrow, "Leave Stormwind for Redridge\n") and questText(arrow, " yd"),
    "Stormwind points to a named exit with the distance to it under the label")

  MOCK.event("TAXIMAP_OPENED")
  check(questText(arrow, "Fly to Lakeshire"), "learned routes redirect the arrow to the flight master")
  MOCK.taxiNodes[2][2] = "DISTANT"
  MOCK.event("TAXIMAP_OPENED")
  check(questText(arrow, "Leave Stormwind for Redridge"), "an unavailable flight falls back to the road")
  MOCK.taxiNodes[2][2] = "REACHABLE"
  MOCK.event("TAXIMAP_OPENED")
  MOCK.onTaxi = true
  MOCK.questMap, MOCK.questX, MOCK.questY = 1433, 32.5, 31.5
  MOCK.mapSizes = { [1433] = LevelingCodexQuests.ALLIANCE.extents[1433] }
  LevelingCodexQuests.ALLIANCE.extents[1433] = nil
  MOCK.advance(0.25)
  check(questText(arrow, "In flight") and not art:IsShown() and not questText(arrow, " yd"),
    "flight suspends the heading and distance")
  MOCK.onTaxi = false
  MOCK.advance(0.25)
  check(art:IsShown() and questText(arrow, "43 yd"), "landing restores the arrow and distance using the client map size")
  MOCK.facing = 3 * math.pi / 2
  MOCK.advance(0.05)
  check(math.abs(math.cos(art._rot) - 1) < 0.01, "the arrow straightens promptly when the player faces east")

  MOCK.event("PLAYER_LEAVING_WORLD")
  check(not art:IsShown() and not questText(arrow, " yd"), "loading clears the old heading immediately")
  MOCK.questMap, MOCK.questX, MOCK.questY = 1429, 42.1, 65.9
  MOCK.event("PLAYER_ENTERING_WORLD")
  check(questText(arrow, "Take the east road to Redridge") and not questText(arrow, "43 yd"),
    "hearthing to Goldshire gives a road leg back to the quest zone")
  check(questText(frame, "Redridge Brutes 4/10"), "hearth travel preserves objective progress")

  MOCK.questMap = 1457
  MOCK.event("ZONE_CHANGED_NEW_AREA")
  check(questText(arrow, "Travel to Redridge Mountains") and not art:IsShown() and not questText(arrow, " yd"),
    "an unsupported connection names the destination zone")
  MOCK.questMap, MOCK.questX, MOCK.questY = 1433, 0, 0
  MOCK.event("ZONE_CHANGED_NEW_AREA")
  check(questText(arrow, "Position unavailable") and not art:IsShown(), "an invalid map position has no heading")
end

function S.questObjectiveWaypoints()
  MOCK.level, MOCK.questMap, MOCK.questX, MOCK.questY = 15, 1436, 45.3, 20
  for _, section in ipairs(LevelingCodexQuests.ALLIANCE.sections) do
    if section.id == "westfall" then
      for _, step in ipairs(section.steps) do
        if step.quest == 92745 then break end
        if step.quest then MOCK.questDone[step.quest] = true end
      end
    end
  end
  local diggers = { text = "Kobold Diggers 0/4", finished = false }
  local miners = { text = "Riverpaw Miners 0/6", finished = false }
  MOCK.questLog = { { questID = 92745, objectives = { diggers, miners } } }
  S.login()
  slash("quests")
  stepTool("Resume active quest")
  local frame, arrow = questViewer(), LevelingCodexQuestArrow
  check(questText(frame, "Jangolode Mine") and questText(arrow, "Arrived"), "first mine objective points to Jangolode")

  diggers.text, diggers.finished = "Kobold Diggers 4/4", true
  MOCK.event("QUEST_LOG_UPDATE")
  check(questText(frame, "Gold Coast Quarry") and not questText(frame, "Kobold Diggers 4/4"),
    "the first objective advances without waiting for the whole quest")
  check(questText(arrow, " yd"), "the arrow leaves the completed location")
  MOCK.questX, MOCK.questY = 29.8, 48.1
  MOCK.event("ZONE_CHANGED_NEW_AREA")
  check(questText(arrow, "Arrived"), "the new arrow leads to the quarry")

  miners.text, miners.finished = "Riverpaw Miners 6/6", true
  MOCK.event("QUEST_LOG_UPDATE")
  check(questText(frame, "Turn in - The State of the Mines"), "the last objective advances to the turn-in")
end

-- Duskwood: Lean Wolf Flanks for Seasoned Wolf Kabobs also drop from the Young Black Ravagers of the
-- Ira's Dagger hunt and the wolves around the spider woods, so both steps list the kabobs.
function S.questDuskwoodFlanks()
  MOCK.level, MOCK.questMap, MOCK.questX, MOCK.questY = 23, 1431, 55.3, 63.7
  MOCK.questLog = {
    { questID = 96137, objectives = { { text = "Young Black Ravager slain: 2/10" }, { text = "Black Ravager slain: 0/7" } } },
    { questID = 245, objectives = { { text = "Pygmy Venom Web Spider slain: 0/15" } } },
    { questID = 90, objectives = { { text = "Lean Wolf Flank: 3/10" }, { text = "Stormwind Seasoning Herbs: 0/1" } } },
  }
  S.login()
  slash("quests")
  local function preview(title)
    local button = routeStep("Complete - " .. title)
    check(button, "route objective is available for " .. title)
    button:Click()
  end
  local frame = questViewer()
  preview("Ira's Dagger")
  check(questText(frame, "WHILE YOU'RE HERE") and questText(frame, "Seasoned Wolf Kabobs")
    and questText(frame, "Lean Wolf Flank 3/10"), "the ravager hunt lists the kabobs' wolf flanks")
  preview("Eight-Legged Menaces")
  check(questText(frame, "Seasoned Wolf Kabobs") and questText(frame, "Lean Wolf Flank 3/10"),
    "and so does the spider step")
end

function S.questRedridgeOverlap()
  MOCK.level, MOCK.questMap, MOCK.questX, MOCK.questY = 19, 1433, 52.0, 76.6
  MOCK.questLog = {
    { questID = 20, objectives = { { text = "Battleworn Axe 3/10" } } },
    { questID = 98387, objectives = { { text = "Blackrock Supplies 4/10" } } },
    { questID = 92, objectives = { { text = "Great Goretusk Snout 2/5" } } },
    { questID = 122, objectives = { { text = "Underbelly Whelp Scale 1/6" } } },
  }
  S.login()
  slash("quests")
  local function preview(title)
    local button = routeStep("Complete - " .. title)
    check(button, "route objective is available for " .. title)
    button:Click()
  end
  preview("Blackrock Blockade")
  local frame = questViewer()
  check(questText(frame, "Blackrock Supplies 4/10"), "the primary objective keeps its live progress")
  check(questText(frame, "WHILE YOU'RE HERE") and questText(frame, "Battleworn Axe 3/10"),
    "the blockade step shows the overlapping axe objective")
  MOCK.questLog[1].objectives[1].text = "Battleworn Axe 5/10"
  MOCK.event("QUEST_LOG_UPDATE")
  check(questText(frame, "Battleworn Axe 5/10"), "the overlapping objective updates live")
  MOCK.questLog[1].isComplete = true
  MOCK.event("QUEST_LOG_UPDATE")
  check(not questText(frame, "WHILE YOU'RE HERE") and questText(frame, "Blackrock Supplies 4/10"),
    "completed axes leave the panel without changing the primary objective")
  preview("Redridge Goulash")
  check(questText(frame, "Great Goretusk Snout 2/5") and questText(frame, "Underbelly Whelp Scale 1/6"),
    "the south-shore loop shows ingredients and scales together")
  MOCK.event("QUEST_REMOVED", 122)
  check(not questText(frame, "Underbelly Whelp Scale"), "abandoned overlap leaves the panel")
end

function S.questSkyborne()
  MOCK.race, MOCK.level, MOCK.questMap = "Skyborne", 19, 1433
  MOCK.questLog = { { questID = 14 } } -- an older Westfall quest is still in the log
  S.login()
  check(questText(questViewer(), "Lakeshire"), "level 19 Skyborne starts in Lakeshire with an older Westfall quest")
  slash("quests")
  check(not findButton(win(), function(l) return l == "Northshire Valley" end), "Human start stays race filtered")
  check(guideButton("Westfall"), "the shared Westfall section remains available")
end

function S.questLayout()
  MOCK.race, MOCK.level, MOCK.questMap = "Skyborne", 19, 1433
  MOCK.questLog = { { questID = 3741, isComplete = true }, { questID = 246 } }
  S.login()
  slash("quests")
  local opener = findButton(win(), function(label) return label == "Show step window" or label == "Hide step window" end)
  check(opener, "step window control is visible")
  local _, content = opener:GetPoint(1)
  local function checkBounds()
    local bounds = {}
    for _, button in ipairs(MOCK.buttons(win())) do
      local point, relative, _, x, y = button:GetPoint(1)
      if button:IsVisible() and point == "TOPLEFT" and relative == content then
        local name = labelOf(button) or button.tipTitle or "unnamed control"
        local right, bottom = x + button:GetWidth(), -y + button:GetHeight()
        check(x >= 0 and -y >= 0 and right <= content:GetWidth() and bottom <= content:GetHeight(),
          "quest control fits the scroll content: " .. name)
        for _, other in ipairs(bounds) do
          check(x >= other.right or right <= other.x or -y >= other.bottom or bottom <= other.y,
            "quest controls overlap: " .. name .. " and " .. other.name)
        end
        bounds[#bounds + 1] = { name = name, x = x, y = -y, right = right, bottom = bottom }
      end
    end
    check(#bounds >= 8, "layout check covered the quest controls")
  end
  checkBounds()
  check(questText(win(), "CURRENT STEP"), "current action has a dedicated card")
  check(not questText(win(), "Accept - Hilary's Necklace"), "finished steps are hidden by default")
  click(win(), "Show all steps")
  check(routeHas("Accept - Hilary's Necklace"), "finished steps can be shown through area pages")
  check(not questText(win(), "The Defias Brotherhood"), "route shows only the selected section")
  checkBounds()
  questQueue("Ready to turn in")
  check(questText(win(), "Hilary's Necklace"), "ready view lists the turn-in")
  checkBounds()
  questQueue("Missed quests")
  check(questText(win(), "Missed quests"), "missed view has its own heading")
  checkBounds()
  clickGuide("Westfall")
  check(routeHas("The Defias Brotherhood"), "switching sections exposes that route's area cards")
  checkBounds()
end

function S.questBind()
  MOCK.race, MOCK.level, MOCK.questMap, MOCK.bind = "Skyborne", 18, 1433, "Goldshire"
  S.login()
  local frame = questViewer()
  check(questText(frame, "Flight path - Lakeshire, Redridge"), "Lakeshire starts at its flight path")
  click(frame, "Next")
  -- Deputy Feldon stands beside the gryphon master: his pickup comes before the walk to the inn.
  check(questText(frame, "Accept - Show of Force"), "Feldon's pickup follows the flight path")
  click(frame, "Next")
  check(questText(frame, "Bind hearthstone"), "bind step follows the flight path")
  check(questText(frame, "Your hearthstone is set to Goldshire"), "bind step names the current bind")
  check(questText(frame, "Use Next to keep your current bind"), "binding explicitly explains how to skip")
  click(frame, "Next")
  check(MOCK.bind == "Goldshire" and not questText(frame, "Bind hearthstone"), "Next skips the bind without changing it")
  click(frame, "Back")
  check(questText(frame, "Bind hearthstone"), "Back restores a skipped bind step")
  MOCK.bind = "Lakeshire"
  MOCK.event("HEARTHSTONE_BOUND")
  check(not questText(frame, "Bind hearthstone"), "binding at the inn finishes the step")
  check(questText(frame, "Accept - A Free Lunch"), "the route moves on after binding")
  MOCK.bind = "Goldshire"
  MOCK.event("HEARTHSTONE_BOUND")
  check(questText(frame, "Bind hearthstone"), "binding elsewhere brings the step back")
  slash("quests")
  click(win(), "Settings")
  click(win(), "Skip hearthstone binding steps")
  check(LevelingCodexDB.questSkipBind, "skip setting is saved")
  check(not questText(frame, "Bind hearthstone"), "skip setting hides bind steps")
  check(questText(frame, "Accept - A Free Lunch"), "skip setting moves on to the next step")
  click(win(), "Quests")
  check(not routeHas("Bind hearthstone"), "skipped bind steps leave the route list")
  local hearth = routeStep("Return to Lakeshire")
  check(hearth, "hearth step is in the route list")
  MOCK.bags[6948] = 1
  hearth:Click()
  check(questText(frame, "Your hearthstone is set to Goldshire") and questText(frame, "lake road west"),
    "return step names the different bind and keeps the route to Lakeshire")
  check(not questText(frame, "Hearth to Lakeshire"), "return step does not recommend a hearth to the wrong town")
  local item = _G.LevelingCodexQuestItem
  check(not (item and item:IsShown()), "no Hearthstone button while it is set to another town")
  MOCK.bind = "Lakeshire"
  MOCK.event("HEARTHSTONE_BOUND")
  check(questText(frame, "Use your hearthstone") and not questText(frame, "Your hearthstone is set to Goldshire"),
    "return step offers the hearth when it leads to Lakeshire")
  item = _G.LevelingCodexQuestItem
  check(item and item:IsShown() and item:GetAttribute("item") == "item:6948",
    "a hearth step to your bind town puts the Hearthstone on the item button")
  MOCK.cooldowns = { [6948] = { MOCK.time, 3540 } }
  MOCK.event("QUEST_LOG_UPDATE")
  check(questText(frame, "Your hearthstone is ready in 59 min: travel there instead.")
    and not questText(LevelingCodexQuestArrow, "Hearth to Lakeshire"), "a hearthstone on cooldown sends you by road")
end

function S.questTravelFlight()
  MOCK.race, MOCK.level, MOCK.questMap = "Skyborne", 28, 1431
  MOCK.taxiNodes = { { "Darkshire, Duskwood", "CURRENT" }, { "Stormwind, Elwynn", "REACHABLE" } }
  MOCK.gossipOptions = { { gossipOptionID = 7, name = "I want to browse your goods." },
    { gossipOptionID = 8, name = "Show me where I can fly." } }
  S.login()
  local frame = questViewer()
  check(questText(frame, "Fly - Stormwind, Elwynn"), "the Wetlands section starts with the flight to Stormwind")
  MOCK.event("GOSSIP_SHOW")
  MOCK.event("TAXIMAP_OPENED")
  check(MOCK.gossipOption == nil and MOCK.tookTaxi == nil, "travel automation is off by default")
  slash("quests")
  click(win(), "Settings")
  click(win(), "Auto-fly: take the guide's flights and binds")
  check(LevelingCodexDB.questAutoTravel, "the travel setting is saved")
  MOCK.alt = true
  MOCK.event("GOSSIP_SHOW")
  MOCK.event("TAXIMAP_OPENED")
  check(MOCK.gossipOption == nil and MOCK.tookTaxi == nil, "holding Alt keeps the flight master's choices")
  MOCK.alt = false
  MOCK.combat = true
  MOCK.event("TAXIMAP_OPENED")
  check(MOCK.tookTaxi == nil, "no flights taken in combat")
  MOCK.combat = false
  MOCK.event("GOSSIP_SHOW")
  check(MOCK.gossipOption == 8, "the flight master's flight option is picked")
  MOCK.event("TAXIMAP_OPENED")
  check(MOCK.tookTaxi == 2 and chatHas("flying to Stormwind, Elwynn"), "the step's flight is taken")
  MOCK.tookTaxi = nil
  MOCK.taxiNodes[2][2] = "UNREACHABLE"
  MOCK.event("TAXIMAP_OPENED")
  check(MOCK.tookTaxi == nil, "an unreachable destination is left to the player")
end

function S.questTravelBind()
  MOCK.race, MOCK.level, MOCK.questMap, MOCK.bind = "Skyborne", 18, 1433, "Goldshire"
  MOCK.gossipOptions = { { gossipOptionID = 3, name = "Make this inn your home." },
    { gossipOptionID = 4, name = "Show me where I can fly." } }
  LevelingCodexDB = { questAutoTravel = true }
  S.login()
  local frame = questViewer()
  check(questText(frame, "Flight path - Lakeshire, Redridge"), "Lakeshire starts at its flight path")
  MOCK.event("GOSSIP_SHOW")
  check(MOCK.gossipOption == 4, "a flight path step opens the flight master's map")
  MOCK.gossipOption = nil
  click(frame, "Next")
  check(questText(frame, "Accept - Show of Force"), "Feldon's pickup beside the flight master comes next")
  click(frame, "Next")
  check(questText(frame, "Bind hearthstone"), "the bind step follows")
  MOCK.event("GOSSIP_SHOW")
  check(MOCK.gossipOption == nil, "no bind option picked away from the step's inn")
  MOCK.questX, MOCK.questY = 22.1, 44.6
  MOCK.event("GOSSIP_SHOW")
  check(MOCK.gossipOption == 3, "the innkeeper's bind option is picked at the step's inn")
  -- Reported from the game: confirming the bind and hiding its popup from addon code made Forever
  -- show "LevelingCodex has been blocked from an action only available to the Blizzard UI", later
  -- at the Spirit Healer too. The bind popup is the player's: the Codex never accepts or hides it.
  MOCK.event("CONFIRM_BINDER", "Lakeshire")
  check(MOCK.forbidden == nil, "the bind popup is left to the player (no Blizzard-only call)")
end

function S.questGrind()
  MOCK.race, MOCK.level, MOCK.questMap = "Skyborne", 14, 1436
  LevelingCodexCharDB = { questFlights = { ["Sentinel Hill, Westfall"] = true } }
  local grind
  for _, section in ipairs(LevelingCodexQuests.ALLIANCE.sections) do
    if section.id == "westfall" then
      for _, step in ipairs(section.steps) do
        if step.type == "grind" then grind = step; break end
        if step.quest then MOCK.questDone[step.quest] = true end
      end
    end
  end
  MOCK.xp, MOCK.xpMax, MOCK.rested = 1000, 4000, 600
  S.login()
  local frame = questViewer()
  check(questText(frame, "Level up") and questText(frame, "Reach level 15"), "the Westfall grind step is current")
  check(questText(frame, "XP 1000 / 4000 (25%)") and questText(frame, "3000 XP to level 15")
    and questText(frame, "Rested: 600 XP"), "the grind step shows the XP still to go")
  MOCK.event("CHAT_MSG_COMBAT_XP_GAIN", "Defias Looter dies, you gain 150 experience.")
  MOCK.event("CHAT_MSG_COMBAT_XP_GAIN", "You gain 300 experience.")
  MOCK.xp = 1150
  MOCK.event("PLAYER_XP_UPDATE", "player")
  check(questText(frame, "2850 XP to level 15, about 19 kills"), "kills are estimated from the last kills' XP")
  MOCK.questLog = { { questID = 999, title = "Elsewhere", isComplete = true } }
  MOCK.rewardXP = { [999] = 875 }
  MOCK.event("QUEST_LOG_UPDATE")
  check(questText(frame, "Ready turn-ins: about 875 XP"), "XP waiting in finished quests is shown")
  -- A grind target inside a level: level 15 and 40%.
  grind.xp = 0.4
  MOCK.level, MOCK.xp, MOCK.questLog = 15, 800, {}
  MOCK.event("PLAYER_LEVEL_UP", 15)
  check(questText(frame, "800 XP to 40% of level 15"), "a share of a level is a grind target")
  MOCK.xp = 1700
  MOCK.event("PLAYER_XP_UPDATE", "player")
  check(not questText(frame, "Reach level 15"), "reaching the share finishes the grind step")
end

-- Reported from the game: "LevelingCodex has been blocked from an action only available to the
-- Blizzard UI" kept coming back and taint.log stayed empty. The game's ADDON_ACTION_FORBIDDEN names
-- the function: the Codex says it once in chat and keeps it for /codex debug.
function S.blockedReport()
  S.login()
  MOCK.event("ADDON_ACTION_FORBIDDEN", "SomeOtherAddon", "CastSpellByName()")
  check(not (LevelingCodexDB.blocked and LevelingCodexDB.blocked[1]) and not chatHas("blocked the Codex"),
    "another addon's block is left alone")
  MOCK.event("ADDON_ACTION_FORBIDDEN", "LevelingCodex", "C_Minimap.SetTracking()")
  check(chatHas("the game blocked the Codex from C_Minimap%.SetTracking%(%)"), "a block of the Codex is named in chat")
  local b = LevelingCodexDB.blocked and LevelingCodexDB.blocked[1]
  check(b and b.func == "C_Minimap.SetTracking()" and b.event == "ADDON_ACTION_FORBIDDEN",
    "the block is kept in the saved settings")
  local said = #MOCK.chat
  MOCK.event("ADDON_ACTION_FORBIDDEN", "LevelingCodex", "C_Minimap.SetTracking()")
  check(#MOCK.chat == said and #LevelingCodexDB.blocked == 2, "the same block is said once a session, but every one is kept")
  for i = 1, 12 do MOCK.event("ADDON_ACTION_BLOCKED", "LevelingCodex", "TakeTaxiNode()") end
  check(#LevelingCodexDB.blocked == 10 and LevelingCodexDB.blocked[1].func == "TakeTaxiNode()", "the last 10 are kept")
  MOCK.chat = {}
  slash("debug")
  check(chatHas("blocked by the game: TakeTaxiNode%(%) %(ADDON_ACTION_BLOCKED%)"), "/codex debug lists the blocks")
  LevelingCodexDB.blocked[1].stack = "[C]: in function 'SetPreferredGamepadInteractTarget'\n"
    .. "Interface/AddOns/Blizzard_UIParent/UIParent.lua:120: in function 'CloseSpecialWindows'"
  MOCK.chat = {}
  slash("debug")
  check(chatHas("stack: Blizzard_UIParent/UIParent%.lua:120: in function 'CloseSpecialWindows'"),
    "/codex debug prints the newest block's stack, the game's own lines too")
  LevelingCodexDB.blocked[10] = { func = "SetPreferredGamepadInteractTarget()", event = "ADDON_ACTION_FORBIDDEN" }
  slash("debug")
  check(chatHas("blocked by the game %(previous session%): SetPreferredGamepadInteractTarget"),
    "saved blocks from before this session are labeled")
  -- The events are synchronous: a blocked call made by the Codex is traced to the Codex line.
  local setWaypoint = C_Map.SetUserWaypoint
  C_Map.SetUserWaypoint = function(point)
    pcall(MOCK.event, "ADDON_ACTION_FORBIDDEN", "LevelingCodex", "UNKNOWN()") -- the client's C side
    return setWaypoint(point)
  end
  MOCK.userWaypoint = nil
  click(questViewer(), "Next")
  C_Map.SetUserWaypoint = setWaypoint
  b = LevelingCodexDB.blocked[1]
  check(b.func == "UNKNOWN()" and b.where and b.where:find("^Theme%.lua:%d+ < QuestClient%.lua:%d+ < QuestGuide%.lua:%d+"),
    "a blocked call names the Codex lines right above it (try helpers, then the caller): " .. tostring(b.where))
  check(chatHas("blocked the Codex from UNKNOWN%(%) at .*QuestGuide%.lua:%d+"), "chat names that line")
end

function S.questCleanup()
  MOCK.level = 20
  MOCK.questLog = { { questID = 783, title = "A Threat Within", level = 1 },
    { questID = 999, title = "Stray Errand", level = 19 },
    { questID = 7, title = "Kobold Camp Cleanup", level = 2, isComplete = true } }
  S.login()
  slash("quests")
  click(win(), "Quest log"); click(win(), "Clean up")
  check(questText(win(), "Quest log cleanup"), "the library lists quests to clean up")
  check(questText(win(), "Stray Errand") and questText(win(), "Not in your guides") and questText(win(), "Grey"),
    "each quest says why it is listed")
  check(not findButton(win(), function(l) return l == "Abandon Kobold Camp Cleanup" end),
    "a finished grey quest is left for its turn-in")
  click(win(), "Abandon Stray Errand")
  check(MOCK.abandoned == nil, "the first click only asks")
  click(win(), "Click again to abandon")
  check(MOCK.abandoned == 999 and chatHas("abandoned Stray Errand"), "the second click abandons the quest")
end

function S.questReward()
  S.login()
  local buttons = {}
  for i = 1, 3 do buttons[i] = CreateFrame("Button", "QuestInfoRewardsFrameQuestInfoItem" .. i, UIParent) end
  MOCK.questChoices = 3
  MOCK.rewardChoices = { { "Mail Vest", 1, 450 }, { "Cloth Gloves", 1, nil }, { "Rough Arrow", 200, 1 } }
  MOCK.event("QUEST_COMPLETE")
  check(not chatHas("sells for the most"), "waits while an item's info is still loading")
  MOCK.rewardChoices[2][3] = 1300
  MOCK.advance(0.6)
  local mark = _G.LevelingCodexRewardMark
  check(mark and mark:IsShown() and mark:GetParent() == buttons[2], "a coin marks the best-selling choice")
  check(chatHas("Cloth Gloves sells for the most %(13s%)"), "chat names it with its price")
  check(not MOCK.questRewarded, "the Codex never picks the reward")
  MOCK.event("QUEST_FINISHED")
  check(not mark:IsShown(), "the mark goes when the quest window closes")
  LevelingCodexDB.noRewardHint = true
  MOCK.event("QUEST_COMPLETE")
  check(not mark:IsShown(), "the setting turns the mark off")
  LevelingCodexDB.noRewardHint = nil
  MOCK.chat = {}
  slash("debug")
  check(chatHas("reward mark: 3 choices %(Mail Vest 4s 50c, Cloth Gloves 13s, Rough Arrow x200 2s%), 2 reads; "
    .. "marked Cloth Gloves on QuestInfoRewardsFrameQuestInfoItem2"), "debug says what the last reward window read")
end

local function rewardLines()
  local n = 0
  for _, line in ipairs(MOCK.chat) do if line:find("sells for the most") then n = n + 1 end end
  return n
end

-- A price still loading when the quest window closes or opens again: no late line, no second line.
function S.questRewardStale()
  S.login()
  for i = 1, 2 do CreateFrame("Button", "QuestInfoRewardsFrameQuestInfoItem" .. i, UIParent) end
  MOCK.questChoices = 2
  MOCK.rewardChoices = { { "Mail Vest", 1, 450 }, { "Cloth Gloves", 1, nil } }
  MOCK.event("QUEST_COMPLETE")
  MOCK.event("QUEST_FINISHED")
  MOCK.rewardChoices[2][3] = 1300
  MOCK.advance(4)
  check(rewardLines() == 0, "a closed quest window gets no reward line")
  local mark = _G.LevelingCodexRewardMark
  check(not (mark and mark:IsShown()), "and no mark")
  slash("debug")
  check(chatHas("reward mark: 2 choices %(Mail Vest 4s 50c, Cloth Gloves price not loaded%), 1 read; "
    .. "the window closed while waiting for a price"), "debug says the read stopped with the window")
  MOCK.rewardChoices[2][3] = nil
  MOCK.event("QUEST_COMPLETE")
  MOCK.advance(0.3)
  MOCK.event("QUEST_FINISHED")
  MOCK.event("QUEST_COMPLETE")
  MOCK.rewardChoices[2][3] = 1300
  MOCK.advance(4)
  check(rewardLines() == 1, "reopening the window says it once (said " .. rewardLines() .. ")")
end

-- A slow price is waited for; one that never loads is named, so the line never claims too much.
function S.questRewardSlowPrice()
  S.login()
  local buttons = {}
  for i = 1, 3 do buttons[i] = CreateFrame("Button", "QuestInfoRewardsFrameQuestInfoItem" .. i, UIParent) end
  MOCK.questChoices = 3
  MOCK.rewardChoices = { { "Mail Vest", 1, 450 }, { "Cloth Gloves", 1, nil }, { "Rough Arrow", 200, 1 } }
  MOCK.event("QUEST_COMPLETE")
  MOCK.advance(2)
  check(rewardLines() == 0, "still waits for a price after 2 s")
  MOCK.rewardChoices[2][3] = 1300
  MOCK.advance(0.6)
  check(chatHas("Cloth Gloves sells for the most %(13s%)%.$"), "then names the best reward")
  check(_G.LevelingCodexRewardMark:GetParent() == buttons[2], "and marks it")
  MOCK.event("QUEST_FINISHED")
  MOCK.chat = {}
  MOCK.rewardChoices[2][3] = nil
  MOCK.event("QUEST_COMPLETE")
  MOCK.advance(5)
  check(chatHas("Mail Vest sells for the most %(4s 50c%), but the price of Cloth Gloves didn't load%."),
    "a price that never loads is named")
  check(_G.LevelingCodexRewardMark:GetParent() == buttons[1], "the best known reward is marked")
  check(rewardLines() == 1, "said once")
  MOCK.event("QUEST_FINISHED")
  MOCK.chat = {}
  MOCK.rewardChoices = { { "Mail Vest", 1, 450 }, { "Cloth Gloves", 1, 450 }, { "Rough Arrow", 200, 1 } }
  MOCK.event("QUEST_COMPLETE")
  check(chatHas("Mail Vest sells for the most %(4s 50c%), tied with Cloth Gloves%."), "a tie says so")
end

-- The mark goes on the button QuestInfo tagged with that choice, even when the buttons start with
-- a fixed reward.
function S.questRewardButtons()
  S.login()
  local frame = CreateFrame("Frame", "QuestInfoRewardsFrame", UIParent)
  frame.RewardButtons = {}
  local kinds = { { "reward", 1 }, { "choice", 1 }, { "choice", 2 } }
  for i, k in ipairs(kinds) do
    local b = CreateFrame("Button", "QuestInfoRewardsFrameQuestInfoItem" .. i, frame)
    b.type = k[1]
    b:SetID(k[2])
    frame.RewardButtons[i] = b
  end
  MOCK.questChoices = 2
  MOCK.rewardChoices = { { "Mail Vest", 1, 450 }, { "Cloth Gloves", 1, 1300 } }
  MOCK.event("QUEST_COMPLETE")
  check(_G.LevelingCodexRewardMark:GetParent() == frame.RewardButtons[3], "the second choice's own button is marked")
end

function S.questMobTarget()
  MOCK.questDone[783], MOCK.questDone[5261], MOCK.questDone[33] = true, true, true
  local vermin = { text = "Kobold Vermin 4/10", numFulfilled = 4, numRequired = 10 }
  MOCK.questLog = { { questID = 7, objectives = { vermin } } }
  S.login()
  local target = _G.LevelingCodexQuestTarget
  check(target and target:IsShown() and target:GetAttribute("macrotext") == "/targetexact Kobold Vermin",
    "an objective step targets the creatures it needs")
  MOCK.fire(target, "OnEnter")
  check(#GameTooltip._lines == 1 and GameTooltip._lines[1] == "Target Kobold Vermin",
    "the target tooltip shows just the creature name")
  MOCK.fire(target, "OnLeave")
  MOCK.ns.questMobs[7] = { "Kobold Vermin", "Kobold Worker" }
  MOCK.event("QUEST_LOG_UPDATE")
  check(target:GetAttribute("macrotext") == "/targetexact Kobold Worker\n/targetexact Kobold Vermin",
    "the first creature listed goes last, so it wins when both are near")
  MOCK.fire(target, "OnEnter")
  check(#GameTooltip._lines == 2 and GameTooltip._lines[2] == "Kobold Vermin, Kobold Worker",
    "the compact tooltip still shows every supported target")
  MOCK.fire(target, "OnLeave")
  local many = {}
  for i = 1, 30 do many[i] = "Kobold Tunnel Rat " .. i end
  MOCK.ns.questMobs[7] = many
  MOCK.event("QUEST_LOG_UPDATE")
  local macro = target:GetAttribute("macrotext")
  check(#macro <= 255 and macro:find("Kobold Tunnel Rat 1$"), "a long list is cut to fit a macro, keeping the first")
  vermin.text, vermin.numFulfilled, vermin.finished = "Kobold Vermin 10/10", 10, true
  MOCK.event("QUEST_LOG_UPDATE")
  check(not (target:IsShown() and target:GetAttribute("macrotext"):find("Kobold")),
    "finished objectives stop targeting their creatures")
end

function S.questMapPin()
  S.login()
  local frame = questViewer()
  local function pin() local w = MOCK.userWaypoint; return w and w.uiMapID, w and w.position.x, w and w.position.y end
  local map, x, y = pin()
  check(map == 1429 and math.abs(x - 0.4817) < 0.0001 and math.abs(y - 0.4294) < 0.0001 and MOCK.superTracked,
    "the current step gets the game's map waypoint")
  click(frame, "Next")
  local _, x2 = pin()
  check(x2 and math.abs(x2 - 0.4817) > 0.0001, "the waypoint follows the next step")
  MOCK.userWaypoint = { uiMapID = 1429, position = { x = 0.1, y = 0.1 } }
  click(frame, "Back")
  map, x = pin()
  check(x == 0.1, "a waypoint the player placed is never replaced")
  MOCK.userWaypoint = nil
  MOCK.event("QUEST_LOG_UPDATE")
  check(pin() == 1429, "once the player's waypoint is gone the step is pinned again")
  LevelingCodexDB.noQuestMapPin = true
  MOCK.event("QUEST_LOG_UPDATE")
  check(MOCK.userWaypoint == nil, "the setting clears the Codex's waypoint")
end


function S.nativeModules()
  S.login()
  slash("options")
  slash("")
  if not win() or not win():IsShown() then slash("") end
  click(win(), "Settings")
  for _, page in ipairs({ "General", "Questing", "Map and arrow", "Group", "Helpers" }) do
    click(win(), page)
  end
  if MOCK.ns.moduleAvailable("Prep") then
    slash("prep")
    check(questText(win(), "Max Level Prep"), "prep works with this module selection")
    local function bookArt(frame, texture)
      for _, region in ipairs({ frame:GetRegions() }) do
        if region.GetTexture and region:IsShown() and region:GetTexture() == texture then return region end
      end
      for _, child in ipairs({ frame:GetChildren() }) do
        local found = child:IsShown() and bookArt(child, texture)
        if found then return found end
      end
    end
    local art = "Interface\\AddOns\\LevelingCodex\\media\\"
    check(bookArt(win(), MOCK.fileID(art .. "journey-paper.tga")), "native Prep draws the shared book paper")
    local leather = bookArt(win(), MOCK.fileID(art .. "journey-leather.tga"))
    local _, canvas
    if leather then _, canvas = leather:GetPoint() end
    check(canvas and leather:GetWidth() == canvas:GetWidth(), "native Prep fills the expanded canvas")
    local prepWidth, prepHeight = win():GetWidth(), win():GetHeight()
    check(canvas:GetWidth() >= 980 and prepHeight >= 800, "native Prep opens with the expanded desktop window")
    local shadowforge = findButton(win(), function(label) return label == "Start guide: Shadowforge Key" end)
    check(shadowforge and shadowforge:GetHeight() >= 66 and questText(win(), "Take Dark Iron Legacy before"),
      "overview cards give the summary a visible reading area")
    local displayWidth = UIParent:GetWidth()
    UIParent:SetWidth(950)
    MOCK.ns.ui.refresh()
    check(win():GetWidth() * win():GetScale() <= 918.01 and canvas:GetWidth() == 870,
      "the shared window reflows the Prep canvas before scaling it to fit")
    UIParent:SetWidth(displayWidth)
    MOCK.ns.ui.refresh()
    click(win(), "Plan my next dungeon")
    check(win():GetWidth() == prepWidth and win():GetHeight() == prepHeight, "the planner keeps the overview window size")
    check(questText(win(), "BEFORE YOU GO") and questText(win(), "Franclorn"), "Prep has a standalone dungeon plan")
    if not MOCK.ns.moduleAvailable("QuestGuide") then
      check(not findButton(win(), function(label) return label == "Open dungeon guide" end), "the planner only links loaded guides")
    end
    click(win(), "Back to prep checklist")
    click(win(), "Start guide: Alliance Argent Dawn Commission")
    check(questText(win(), "My Codex Guides"), "the documented pack appears in Prep")
    if not MOCK.ns.moduleAvailable("QuestGuide") then
      MOCK.event("QUEST_TURNED_IN", 5401)
      check(questText(win(), "2/2 complete"), "the documented pack can track quests without Quest Guide")
    end
    click(win(), "Back to prep checklist")
    click(win(), "Start guide: Onyxia's Lair")
    check(questText(win(), "Helendis Riverhorn"), "prep opens its own checklist")
    check(win():GetWidth() == prepWidth and win():GetHeight() == prepHeight, "the checklist keeps the overview window size")
    local back = findButton(win(), function(label) return label == "Back to prep checklist" end)
    local step = findButton(win(), function(label) return label == "Preview: Start Dragonkin Menace" end)
    local done = findButton(win(), function(label) return label == "Done" end)
    check(back and step and done, "detail navigation and checklist actions are reachable")
    local _, _, _, stepX = step:GetPoint()
    local _, _, _, doneX = done:GetPoint()
    check(doneX > stepX + step:GetWidth(), "the step reader sits beside the milestone index")
    local detailLeather = bookArt(win(), MOCK.fileID(art .. "journey-leather.tga"))
    check(detailLeather and detailLeather:GetWidth() == canvas:GetWidth(), "details use the full book canvas")
    click(win(), "Next step")
    check(questText(win(), "Take the report to Magistrate Solomon"), "Next step previews the next milestone")
    click(win(), "Previous step")
    check(questText(win(), "Speak to Helendis Riverhorn"), "Previous step previews the preceding milestone")
    click(win(), "Next step")
    click(win(), "Back to current step")
    check(questText(win(), "Speak to Helendis Riverhorn"), "returning to the current step leaves progress unchanged")
    click(win(), "Back to prep checklist")
    click(win(), "Resume Onyxia's Lair")
    check(questText(win(), "Speak to Helendis Riverhorn"), "the cover resumes the last checklist")
    if MOCK.ns.moduleAvailable("QuestGuide") then
      check(questText(win(), "Live guide opens at level 48"), "low-level characters can preview the guide before it opens")
    end
    if not MOCK.ns.moduleAvailable("QuestGuide") then
      MOCK.event("QUEST_TURNED_IN", 6502)
      check(questText(win(), "7/7 complete"), "standalone Prep reads quest completion")
      if MOCK.ns.moduleAvailable("Journey") then
        local moment = MOCK.ns.journey.latestEndgame()
        check(moment and moment.q == 6502, "Journey records Prep turn-ins without Quest Guide loaded")
      end
    end
  end
  if MOCK.ns.moduleAvailable("QuestGuide") then
    slash("quests")
    check(_G.LevelingCodexQuestViewer and _G.LevelingCodexQuestViewer:IsShown(), "the quest addon shows its step window")
  else
    check(_G.LevelingCodexQuests == nil and not _G.LevelingCodexQuestViewer, "the quest guide data and frame did not load")
  end
  if MOCK.ns.moduleAvailable("Loot") then
    for class, paths in pairs(MOCK.ns.TALENT_PATHS or {}) do
      local presets = MOCK.ns.loot.profilePaths(class, true)
      check(#paths == #presets, "standalone Loot has all " .. class .. " presets")
      for i, path in ipairs(paths) do
        local preset = presets[i]
        check(path.key == preset.key and path.spec == preset.spec and path.role == preset.role,
          "standalone Loot matches the talent path's scoring preset")
      end
    end
    slash("loot")
    check(questText(win(), "Protection") and not questText(win(), "Loot profiles are not available"),
      "Warrior Loot scoring works with this module selection")
    click(win(), "Profiles")
    click(win(), "Arms")
    check(LevelingCodexCharDB.lootProfileKey == "arms" and questText(win(), "Melee damage"),
      "the Arms scoring profile is selectable")
    click(win(), MOCK.ns.moduleAvailable("Leveling") and "Follow talent path" or "Use class default")
    check(not LevelingCodexCharDB.lootProfileKey, "the profile can return to automatic scoring")
  end
  if MOCK.ns.moduleAvailable("Professions") then click(win(), "Professions") end
  if MOCK.ns.moduleAvailable("Stats") then click(win(), "Stats") end
  if MOCK.ns.moduleAvailable("Journey") then click(win(), "Journey") end
  if MOCK.ns.moduleAvailable("Auction") then
    MOCK.openAuction()
    MOCK.closeAuction()
  end
  if MOCK.ns.moduleAvailable("Utilities") then
    MOCK.openMerchant({})
    MOCK.closeMerchant()
    MOCK.openMail({})
    MOCK.closeMail()
  end
  if MOCK.ns.moduleAvailable("Stats") and not MOCK.ns.moduleAvailable("QuestGuide") then
    MOCK.instanceName, MOCK.instanceID = "Deadmines", 36
    MOCK.event("ZONE_CHANGED_NEW_AREA")
    MOCK.event("ENCOUNTER_END", 1, "Rhahk'Zor", 1, 5, 1)
    MOCK.event("BOSS_KILL", 1, "Rhahk'Zor")
    local totals = MOCK.ns.stats.data().totals
    check(totals.dungeons == 1 and totals.bosses == 1, "standalone Stats counts dungeon runs and deduplicates boss kills")
  end
  slash("debug")
  MOCK.level = 2
  MOCK.event("PLAYER_LEVEL_UP", 2)
  MOCK.advance(1.5)
end

function S.questGuideSwitch()
  S.login()
  local frame = questViewer()
  check(MOCK.userWaypoint and _G.LevelingCodexQuestTarget:IsShown(), "the enabled guide owns a pin and shows its target button")
  LevelingCodexDB.questAutoAccept = true
  MOCK.gossipAvailable = { { questID = 783, title = "A Threat Within" } }
  slash("quests")
  click(win(), "Settings")
  click(win(), "Questing")
  click(win(), "Off")
  check(not frame:IsShown() and not _G.LevelingCodexQuestArrow:IsShown()
    and not _G.LevelingCodexQuestTarget:IsShown() and not MOCK.userWaypoint,
    "disabling the guide clears its frame, arrow, target and owned waypoint")
  MOCK.event("GOSSIP_SHOW")
  MOCK.interactionQuest = 783
  MOCK.event("QUEST_DETAIL")
  check(not MOCK.gossipPicked and not MOCK.questAccepted, "the disabled guide cannot accept quests")
  MOCK.userWaypoint = { uiMapID = 1429, position = { x = 0.4817, y = 0.4294 } }
  MOCK.advance(1)
  MOCK.event("QUEST_LOG_UPDATE")
  check(MOCK.userWaypoint and not frame:IsShown(), "later updates keep the guide off and preserve an external waypoint on a route step")
  slash("loot")
  check(not frame:IsShown(), "Loot opens independently of the quest guide")
  slash("quests")
  click(win(), "Route")
  click(win(), "Enable Codex quest guide")
  check(frame:IsShown() and questText(frame, "A Threat Within"), "resume shows the intended route again")
  MOCK.event("QUEST_DETAIL")
  check(MOCK.questAccepted == 783, "resume restores the player's automation settings")
  MOCK.questLog = { { questID = 783, title = "A Threat Within" } }
  MOCK.event("QUEST_ACCEPTED", 783)
  check(MOCK.watches and MOCK.watches[783], "the guide watches its own quest")
  MOCK.watches[7] = true
  click(win(), "Settings")
  click(win(), "Questing")
  click(win(), "Off")
  check(not MOCK.watches[783] and MOCK.watches[7], "turning the guide off removes only the watch it added")
end

function S.questPrepAlliance()
  MOCK.level = 55
  LevelingCodexDB = { noQuestGuide = true }
  -- One old manual check predates inventory-aware progress.
  LevelingCodexCharDB = { maxLevelPrep = { ["dungeon-set"] = { [1] = true } } }
  S.login()
  slash("quests")
  click(win(), "60 Prep")
  check(questText(win(), "Max Level Prep"), "prep is available independently from the saved guide setting")
  check(questText(win(), "DUNGEON KEYS & SHORTCUTS") and questText(win(), "GEAR & OTHER PREP"),
    "the dashboard groups access keys and gear separately")
  local shadowforge = findButton(win(), function(label) return label == "Start guide: Shadowforge Key" end)
  local skeleton = findButton(win(), function(label) return label == "Start guide: Skeleton Key" end)
  check(shadowforge and skeleton, "the first key cards are both reachable")
  local _, _, _, leftX, leftY = shadowforge:GetPoint()
  local _, _, _, rightX, rightY = skeleton:GetPoint()
  check(leftX == rightX and leftY > rightY, "the nested Prep spread stacks keys on the same page")
  click(win(), "Start guide: Onyxia's Lair")
  check(questText(win(), "Helendis Riverhorn") and questText(win(), "CURRENT STEP"),
    "Alliance prep highlights the next unfinished milestone")
  click(win(), "Done")
  check(questText(win(), "1/7 complete") and questText(win(), "Take the report to Magistrate Solomon"),
    "checking a step advances the current card to the next unfinished milestone")
  click(win(), "Preview: Start Dragonkin Menace")
  click(win(), "Done")
  check(questText(win(), "0/7 complete"), "a manual check can be undone from its step preview")
  click(win(), "Preview: Break Windsor out")
  check(questText(win(), "Jail Break!") and questText(win(), "STEP PREVIEW"), "earlier or later steps can be inspected")
  click(win(), "Preview: Start Dragonkin Menace")
  click(win(), "View full route")
  check(questText(win(), "You can browse its steps here") and not findButton(win(), function(l) return l == "Follow this guide" end),
    "the full route is a read-only preview while the guide is off")
  click(win(), "Back to 60 Prep")
  if not MOCK.minimal then
    MOCK.event("QUEST_TURNED_IN", 6502)
    check(questText(win(), "7/7 complete"), "a confirmed final turn-in completes the attunement checklist")
  end
  click(win(), "Back to prep checklist")
  click(win(), "Start guide: Dungeon Set 1")
  check(questText(win(), "0/8 collected"), "an old manual check cannot hide missing gear")
  click(win(), "Preview: Ask about An Earnest Proposition")
  local upgrade = findButton(win(), function(label, button) return label == "Done" and button.tipText == "Ask about An Earnest Proposition" end)
  check(upgrade, "the upgrade step has a checkbox")
  upgrade:Click()
  check(questText(win(), "1/2 complete"), "the trainer milestone can be checked off independently")
  MOCK.instanceName, MOCK.instanceID = "Blackrock Depths", 230
  MOCK.event("ZONE_CHANGED_NEW_AREA")
  local frame = _G.LevelingCodexQuestViewer
  check(not (frame and frame:IsShown()) and not MOCK.userWaypoint, "starting prep and entering a dungeon leave live route guidance off")
end

function S.questPrepLiveGuide()
  MOCK.level, MOCK.questMap, MOCK.questX, MOCK.questY = 55, 1428, 85.8, 69
  S.login()
  local viewer = questViewer()
  slash("prep")
  click(win(), "Start guide: Onyxia's Lair")
  click(win(), "Load step guide")
  check(questText(viewer, "Accept - Dragonkin Menace"), "Prep loads the Onyxia starter in the step window")
  check(questText(win(), "LIVE STEP") and questText(win(), "Accept - Dragonkin Menace"), "Prep displays the live quest step")
  check(LevelingCodexCharDB.questPlace.side.prep, "the saved guide place records the Prep detour")
  MOCK.questLog = { { questID = 4182, title = "Dragonkin Menace", objectives = { { text = "Dragonkin 0/5", numFulfilled = 0 } } } }
  MOCK.event("QUEST_ACCEPTED", 1, 4182)
  check(questText(viewer, "Dragonkin Menace") and not questText(viewer, "Accept - Dragonkin Menace"),
    "accepting the quest advances the live step")
  MOCK.questLog[1].isComplete = true
  MOCK.event("QUEST_LOG_UPDATE")
  check(questText(win(), "Ready") and questText(viewer, "Turn in - Dragonkin Menace"),
    "ready quests change the live step and milestone status")
  MOCK.questDone[4182], MOCK.questLog = true, {}
  MOCK.event("QUEST_TURNED_IN", 4182)
  check(questText(win(), "1/7 complete") and questText(win(), "The True Masters"), "turn-in updates Prep and the live route")
  MOCK.instanceName, MOCK.instanceID = "Blackrock Depths", 230
  MOCK.event("ZONE_CHANGED_NEW_AREA")
  check(questText(win(), "LIVE STEP") and not questText(viewer, "Boss -"), "entering a dungeon keeps the selected Prep chain")
  click(win(), "Preview: Break Windsor out")
  check(questText(win(), "STEP PREVIEW") and questText(viewer, "The True Masters"), "milestone previews leave the live guide active")
  click(win(), "Back to live step")
  click(win(), "Return to leveling")
  check(not questText(win(), "LIVE STEP"), "returning to leveling ends the Prep detour")
end

function S.questPrepOnly()
  MOCK.level, MOCK.questMap, MOCK.questX, MOCK.questY = 48, 1428, 85.8, 69
  LevelingCodexDB = { questPrepOnly = true, questAutoAccept = true, questAutoTurnin = true }
  S.login()
  local function visible()
    local frame = _G.LevelingCodexQuestViewer
    return frame and frame:IsShown()
  end
  check(not visible(), "Prep-only login does not show the leveling route")
  slash("")
  click(win(), "Settings")
  click(win(), "Questing")
  click(win(), "Leveling and Prep")
  check(visible(), "the mode selector can resume normal leveling")
  click(win(), "Prep only")
  check(not visible() and not MOCK.userWaypoint, "the mode selector clears normal guidance and its waypoint")
  MOCK.instanceName, MOCK.instanceID = "Blackrock Depths", 230
  MOCK.event("ZONE_CHANGED_NEW_AREA")
  check(not visible(), "entering a dungeon cannot start live guidance in Prep-only mode")
  MOCK.instanceName, MOCK.instanceID = nil, nil
  slash("prep")
  click(win(), "Start guide: Onyxia's Lair")
  click(win(), "Load step guide")
  check(visible() and questText(questViewer(), "Accept - Dragonkin Menace"), "Alliance can load the starter at 48")
  check(not MOCK.userWaypoint, "a Prep-only live step leaves the shared waypoint alone")
  MOCK.gossipAvailable = { { questID = 4182, title = "Dragonkin Menace" } }
  MOCK.interactionQuest = 4182
  MOCK.event("GOSSIP_SHOW")
  MOCK.event("QUEST_DETAIL")
  check(not MOCK.gossipPicked and not MOCK.questAccepted, "Prep-only leaves quest interactions to the player")
  MOCK.questLog = { { questID = 4182, title = "Dragonkin Menace", isComplete = true } }
  MOCK.event("QUEST_ACCEPTED", 1, 4182)
  check(questText(questViewer(), "Turn in - Dragonkin Menace"), "the quest log still drives live steps")
  click(win(), "Stop step guide")
  check(not visible() and not LevelingCodexCharDB.questPlace.side, "stopping Prep stays paused")
  MOCK.event("QUEST_LOG_UPDATE")
  check(not visible(), "later quest-log changes do not bring back the leveling route")
  MOCK.level = 57
  MOCK.event("PLAYER_LEVEL_UP", 57)
  click(win(), "Back to prep checklist")
  click(win(), "Start guide: Mount Hyjal")
  click(win(), "Load step guide")
  check(visible() and questText(questViewer(), "Mount Hyjal"), "Hyjal works as a Prep-only detour")
  click(win(), "Stop step guide")
  check(not visible(), "leaving Hyjal does not start a normal leveling route")
end

function S.questPrepGuidePack()
  MOCK.level = 55
  local api = LevelingCodexAPI
  check(api.GUIDE_PACK_API_VERSION == 2, "the pack can discover the protocol version")
  local route = { id = "trial", title = "Community Trial", mapID = 1429, minLevel = 52, prep = true,
    faction = "Alliance", steps = {
      { kind = "accept", questID = 199999, title = "The Trial", text = "Speak to the trial master." },
      { kind = "complete", questID = 199999, title = "The Trial", text = "Complete the trial." },
      { kind = "turnin", questID = 199999, title = "The Trial", text = "Return to the trial master." },
    } }
  local spec = { apiVersion = 1, title = "Community Pack", guides = { route } }
  spec.guides[2] = { id = "bad" }
  check(not api.RegisterGuidePack("TrialPack", spec), "bad routes reject the whole pack")
  spec.guides[2] = nil
  check(api.RegisterGuidePack("TrialPack", spec), "a valid pack registers")
  check(not api.RegisterGuidePack("trialpack", spec), "case-insensitive pack IDs cannot collide")
  route.title = "Changed by caller"
  LevelingCodexDB = { questPrepOnly = true }
  S.login()
  check(not api.RegisterGuidePack("LatePack", spec), "registration closes when the route data loads")
  slash("prep")
  click(win(), "Start guide: Community Trial")
  check(questText(win(), "Community Pack"), "Prep credits the pack and uses the registered snapshot")
  click(win(), "Load step guide")
  check(questText(questViewer(), "Accept - The Trial"), "the pack uses the normal step viewer")
  MOCK.questLog = { { questID = 199999, title = "The Trial", isComplete = true } }
  MOCK.event("QUEST_ACCEPTED", 1, 199999)
  check(questText(win(), "2/3 complete") and questText(questViewer(), "Turn in - The Trial"),
    "registered quest objectives update route and checklist")
  MOCK.questDone[199999], MOCK.questLog = true, {}
  MOCK.event("QUEST_TURNED_IN", 199999)
  check(questText(win(), "3/3 complete") and not _G.LevelingCodexQuestViewer:IsShown(),
    "finishing the pack leaves Prep-only guidance paused")
end

-- Guide pack API 2: friendly validation, the template pack, the Packs view, class and race
-- filters, `next` chaining (waiting for its level), callbacks, /codex packs and automation.
function S.guidePackApi()
  local api = LevelingCodexAPI
  check(api.GUIDE_PACK_API_VERSION == 2, "the API says version 2")
  local ok, first, all = api.RegisterGuidePack("BadPack", { apiVersion = 2, title = "Bad Pack", guides = {
    { id = "one", title = "One", mapID = 1429, minLevel = 1, steps = {
      { kind = "accept", questID = "33", title = "Wolves", text = "Go." },
      { kind = "fly", text = "Fly.", mapID = 1429, x = 10, y = 10 },
      { kind = "walk", text = "Walk." },
    } } } })
  check(not ok and first:find('guide 1 %("one"%) step 1: questID must be a whole number, got "33"'), "the first problem names where and what: " .. tostring(first))
  check(#all == 3 and all[2]:find("step 2: flight must be text") and all[3]:find('kind is "walk"; use one of'),
    "every problem is listed: " .. table.concat(all, " / "))
  local valid, errors, warnings = api.ValidateGuidePack("Typo", { apiVersion = 2, title = "Typo", guides = {
    { id = "a", title = "A", mapID = 1429, minLevel = 1, steps = { { kind = "note", text = "Hi.", questId = 5 } } } } })
  check(valid and #errors == 0 and warnings[1] and warnings[1]:find('unknown field "questId" is ignored'), "a typo is a warning")
  valid, errors = api.ValidateGuidePack("Fancy", { apiVersion = 2, title = "Fancy", guides = {
    { id = "a", title = "Caf\195\169", mapID = 1429, minLevel = 1, steps = { { kind = "note", text = "a|cff00ff00b" } } } } })
  check(not valid and errors[1]:find("title has a character WoW's font can't draw") and errors[2]:find("has a |"), "text problems are explained")
  -- the documented template registers as it ships
  local root = debug.getinfo(1, "S").source:match("^@(.*)tests/[^/]*$") or ""
  local template = assert(loadfile(root .. "docs/guide-pack-template/MyCodexGuides/Guides.lua"))
  template("MyCodexGuides", {})
  check(api.RegisterGuidePack("ClassPack", { apiVersion = 2, title = "Class Pack", guides = {
    { id = "mage", title = "Mage Only Guide", mapID = 1429, minLevel = 1, class = "MAGE", steps = { { kind = "note", text = "Mages." } } },
    { id = "old", title = "Classic Pack Guide", mapID = 1429, minLevel = 1, faction = "Alliance", steps = {
      { kind = "accept", questID = 783, title = "A Threat Within", text = "Talk to Willem.", mapID = 1429, x = 48.17, y = 42.94 } } },
  } }), "a class pack registers")
  check(api.RegisterGuidePack("OldPack", { apiVersion = 1, title = "Old Pack", guides = {
    { id = "old", title = "Version One Guide", mapID = 1429, minLevel = 1, faction = "Alliance", steps = {
      { kind = "accept", questID = 783, title = "A Threat Within", text = "Talk to Willem.", mapID = 1429, x = 48.17, y = 42.94 } } } } }),
    "a version 1 pack still registers")
  local events = {}
  check(api.RegisterCallback("GUIDE_STARTED", function(e, id) events[#events + 1] = e .. " " .. id end)
    and api.RegisterCallback("GUIDE_FINISHED", function(e, id) events[#events + 1] = e .. " " .. id end)
    and not api.RegisterCallback("NOPE", print), "callbacks register for known events only")
  MOCK.level = 1
  S.login()
  check(not api.RegisterGuidePack("LatePack", { apiVersion = 2, title = "Late", guides = {} }), "registration closes at login")
  slash("quests")
  click(win(), "Packs")
  check(questText(win(), "My Codex Guides") and questText(win(), "by Your name") and questText(win(), "For your level: Northshire: First Steps"),
    "the Packs view has a card per pack with a pick for your level")
  check(questText(win(), "Bad Pack: not loaded") and questText(win(), "questID must be a whole number"), "a refused pack shows why")
  click(win(), "Pack My Codex Guides")
  check(questText(win(), "FOR YOUR LEVEL") and questText(win(), "STARTING ZONES") and questText(win(), "Northshire: First Steps"),
    "a pack's page lists the guides for your level and its groups")
  check(not questText(win(), "Mage Only Guide"), "a class guide is hidden from other classes")
  click(win(), "All packs")
  check(questText(win(), "Guide packs"), "All packs goes back to the overview")
  guidesView("Special")
  check(not questText(win(), "Northshire: First Steps"), "pack guides have their own view")
  -- version 1 guides leave automation to their pack
  LevelingCodexDB.questAutoAccept = true
  check(api.StartGuide(api.GetGuideID("OldPack", "old")), "StartGuide starts a pack guide")
  MOCK.interactionQuest, MOCK.questAccepted = 783, nil
  MOCK.event("QUEST_DETAIL")
  check(not MOCK.questAccepted, "Codex does not automate a version 1 pack's guide")
  check(api.StartGuide(api.GetGuideID("ClassPack", "old")), "StartGuide switches guides")
  MOCK.event("QUEST_DETAIL")
  check(MOCK.questAccepted == 783, "Codex automates a version 2 pack's guide")
  local bad, why = api.StartGuide("pack:nope:none")
  check(not bad and why:find("no guide"), "StartGuide says why it can't")
  -- the template's first guide, then its next one at level 2
  click(win(), "Packs")
  click(win(), "Pack My Codex Guides")
  click(win(), "Northshire: First Steps")
  check(questText(win(), "Next guide: Northshire: Wolves"), "the guide page names its next guide")
  click(win(), "Back to packs")
  check(questText(win(), "FOR YOUR LEVEL"), "Back to packs returns to the pack's page")
  click(win(), "Northshire: First Steps")
  click(win(), "Follow this guide")
  local id, title, pack = api.GetCurrentGuide()
  check(id == "pack:mycodexguides:northshire-start" and title == "Northshire: First Steps" and pack == "mycodexguides",
    "GetCurrentGuide names the pack guide: " .. tostring(id))
  check(questText(questViewer(), "A Threat Within"), "the step window follows the pack guide")
  local done, total = api.GetGuideProgress(id)
  check(done == 0 and total == 5, "the mage-only note is left out for a warrior: " .. tostring(done) .. "/" .. tostring(total))
  MOCK.chat = {}
  for _, q in ipairs({ 783, 7 }) do MOCK.questDone[q] = true end
  MOCK.questLog = {}
  MOCK.event("QUEST_TURNED_IN", 7)
  check(chatHas("It starts by itself at level 2"), "a next guide above your level waits for it")
  check(events[#events] == "GUIDE_FINISHED pack:mycodexguides:northshire-start", "GUIDE_FINISHED fires: " .. tostring(events[#events]))
  MOCK.level = 2
  MOCK.event("PLAYER_LEVEL_UP", 2)
  check(api.GetCurrentGuide() == "pack:mycodexguides:northshire-wolves" and chatHas("starting the next guide: Northshire: Wolves"),
    "the next guide starts at its level")
  check(events[#events] == "GUIDE_STARTED pack:mycodexguides:northshire-wolves", "GUIDE_STARTED fires for a chained guide")
  MOCK.chat = {}
  slash("packs")
  check(chatHas("My Codex Guides 1.0.0: 2 guides") and chatHas("Bad Pack was not loaded") and chatHas("questID must be a whole number"),
    "/codex packs lists packs and problems")
  local listed = api.GetPacks()
  check(#listed == 5 and listed[4].loaded == false and listed[5].problems[1]:find("registration closed") and listed[1].guides == 2, "GetPacks lists loaded and refused packs")
  check(api.GetTheme().colors.gold, "GetTheme hands out the palette")
end

-- Add-on tabs (AddonAPI.lua): friendly validation, the example addon, the Add-ons group, page and
-- canvas layouts, OnShow / OnHide, a tab that errors (its own card, the rest of the Codex fine),
-- a late registration after the window was built, wide tabs and /codex tabs.
function S.addonTabApi()
  local api = LevelingCodexAPI
  check(api.TAB_API_VERSION == 1, "the API says tab version 1")
  local ok, first, all = api.RegisterTab("bad tab", { apiVersion = 1, title = "Caf\195\169", layout = "grid" })
  check(not ok and first:find("id must be a name") and #all == 4, "every tab problem is listed: " .. table.concat(all or {}, " / "))
  check(all[3]:find("layout is \"grid\"; use one of page, canvas") and all[4]:find("draw must be a function"), "the layout and draw are explained")
  local valid, errors, warnings = api.ValidateTab("Typo", { apiVersion = 1, title = "Typo", draw = print, OnShwo = print })
  check(valid and #errors == 0 and warnings[1]:find('unknown field "OnShwo" is ignored'), "a typo is a warning")
  local root = debug.getinfo(1, "S").source:match("^@(.*)tests/[^/]*$") or ""
  assert(loadfile(root .. "docs/addon-api-example/MyCodexTab/Tab.lua"))("MyCodexTab", {})
  local shown, hidden, created, drawn = 0, 0, 0, 0
  check(api.RegisterTab("CanvasTab", { apiVersion = 1, title = "Canvas", layout = "canvas", width = "wide",
    create = function(f) created = created + 1; f.label = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight"); f.label:SetText("Drawn by hand") end,
    draw = function(f, ctx) drawn = drawn + 1; check(ctx.width > 0 and ctx.height > 0, "a canvas knows its size") end,
    OnShow = function() shown = shown + 1 end, OnHide = function() hidden = hidden + 1 end }), "a canvas tab registers")
  check(api.RegisterTab("BoomTab", { apiVersion = 1, title = "Boom", draw = function(ui) ui.text("half", 0, 0, 100); error("kaboom") end }),
    "a broken tab registers")
  check(not api.RegisterTab("CanvasTab", { apiVersion = 1, title = "Again", draw = print }), "an id registers once")
  S.login()
  slash("")
  click(win(), "Add-ons")
  check(findButton(win(), function(l) return l == "Coin Purse" end) and findButton(win(), function(l) return l == "Boom" end),
    "the Add-ons strip lists the tabs")
  click(win(), "Coin Purse")
  check(questText(win(), "YOUR COINS") and questText(win(), "Add-on tab") and questText(win(), "by Your name"),
    "the page tab draws under its header")
  if not MOCK.minimal then
    MOCK.setMoney(500)
    MOCK.setMoney(1500)
    check(questText(win(), "0g 15s 0c"), "RefreshTab redraws it with new data")
  end
  click(win(), "Best gain")
  check(questText(win(), "your best single gain"), "a choice row works")
  click(win(), "Canvas")
  MOCK.advance(0.1)
  local canvas
  for _, child in ipairs({ win():GetChildren() }) do
    for _, c in ipairs({ child:GetChildren() }) do if c.label and c.label._text == "Drawn by hand" then canvas = c end end
  end
  check(created == 1 and drawn >= 1 and canvas and canvas:IsShown(), "the canvas is created once and shown")
  check(shown == 1 and api.IsTabShown("CanvasTab"), "OnShow fires: " .. shown)
  local wide = win():GetWidth()
  click(win(), "Coin Purse")
  check(not canvas:IsShown() and hidden == 1, "leaving hides the canvas and fires OnHide: " .. tostring(canvas:IsShown()) .. " " .. hidden)
  check(win():GetWidth() < wide, "a wide tab widens the window only while it shows")
  MOCK.chat = {}
  click(win(), "Boom")
  check(questText(win(), "Boom hit an error") and questText(win(), "kaboom") and chatHas("Boom"), "a broken tab shows its own error card")
  click(win(), "Try again")
  click(win(), "Try again")
  click(win(), "Try again")
  check(questText(win(), "Boom hit an error"), "it keeps its card")
  click(win(), "Settings")
  check(questText(win(), "WINDOW WIDTH"), "the rest of the Codex is fine")
  check(api.RegisterTab("LateTab", { apiVersion = 1, title = "Late", draw = function(ui) return ui.text("Late text", 0, 0) end }),
    "a tab registers after the window was built")
  click(win(), "Add-ons")
  click(win(), "Late")
  check(questText(win(), "Late text"), "the late tab shows")
  check(api.OpenTab("MyCodexTab") and questText(win(), "YOUR COINS"), "OpenTab opens a tab")
  MOCK.chat = {}
  slash("tabs")
  check(chatHas("tab Coin Purse 1.0.0 by Your name") and chatHas("tab Boom") and chatHas("kaboom") and chatHas("was not loaded: id must be a name"),
    "/codex tabs lists tabs and problems")
  local listed = api.GetTabs()
  check(#listed == 6 and listed[6].loaded == false, "GetTabs lists loaded and refused tabs: " .. #listed)
end

-- The Journey API (JourneyAPI.lua): sources and their kinds, entries (waiting for the journal,
-- keys, limits, checks), the Story filter, a page and a Trophies section, a page that errors.
function S.journeyApi()
  local api = LevelingCodexAPI
  local ok, first = api.RegisterJourneySource("Bad", { apiVersion = 1, title = "Bad", kinds = { ["no way"] = {} } })
  check(not ok and first:find("kinds has the name"), "a bad kind name is explained: " .. tostring(first))
  check(api.RegisterJourneySource("Fishing", { apiVersion = 1, title = "Fish Log", icon = "Trade_Fishing",
    kinds = { catch = { label = "Catch", group = "fortunes", keep = true }, lost = { label = "Lost one", icon = "INV_Misc_Bag_10", group = "deaths" } } }),
    "a source registers")
  check(api.AddJourneyEntry("Fishing", { kind = "catch", text = "Landed a whopper before breakfast", key = "whopper" }), "an entry waits for the journal")
  local bad, why = api.AddJourneyEntry("Fishing", { kind = "fish", text = "x" })
  check(not bad and why:find('kind is "fish"; this source has catch, lost'), "a wrong kind is explained: " .. tostring(why))
  bad, why = api.AddJourneyEntry("Fishing", { kind = "catch", text = "x", mapID = 1429, x = 120, y = 3 })
  check(not bad and why:find("x must be a map coordinate"), "coordinates are checked")
  local heard = {}
  api.RegisterCallback("JOURNEY_ENTRY", function(_, e) heard[#heard + 1] = e end)
  check(api.RegisterJourneyPage("FishPage", { apiVersion = 1, title = "Fish Log", tip = "Every fish.", after = "Trophies",
    draw = function(left, right, ctx)
      local h = left.heading("THE CATCH", 0)
      h = h + left.text("Caught at level " .. ctx.level, 0, h, left.width, "body", "ink")
      return h, right.text("The other sheet", 0, 0, right.width)
    end }), "a page registers")
  check(api.RegisterJourneyPage("BrokenPage", { apiVersion = 1, title = "Broken", draw = function() error("snapped line") end }), "a broken page registers")
  check(api.RegisterJourneyTrophy("FishTrophy", { apiVersion = 1, title = "BIGGEST FISH", subtitle = "Fish Log",
    draw = function(col) return col.text("A whopper", 10, 0, col.width - 20, "small", "ink") end }), "a trophy section registers")
  S.login()
  local list = api.GetJourneyEntries("Fishing")
  check(#list == 1 and list[1].text == "Landed a whopper before breakfast" and list[1].kind == "catch", "the waiting entry is written at login")
  check(not api.AddJourneyEntry("Fishing", { kind = "catch", text = "Landed a whopper again", key = "whopper" }), "a key is written once")
  check(api.AddJourneyEntry("Fishing", { kind = "lost", text = "The line snapped", pin = false }), "a second entry is written")
  check(heard[#heard] and heard[#heard].source == "fishing" and heard[#heard].kind == "lost", "JOURNEY_ENTRY names the source and kind")
  local limited
  for i = 1, 25 do
    local done, reason = api.AddJourneyEntry("Fishing", { kind = "catch", text = "Fish " .. i })
    if not done then limited = reason end
  end
  check(limited and limited:find("a minute"), "entries are limited per minute")
  slash("")
  click(win(), "Journey")
  click(win(), "Story")
  check(questText(win(), "The line snapped"), "the entry is in the story")
  click(win(), "Deaths")
  check(questText(win(), "The line snapped") and not questText(win(), "Landed a whopper"), "a kind joins its group's filter")
  click(win(), "Trophies")
  check(questText(win(), "BIGGEST FISH") and questText(win(), "A whopper"), "the trophy section draws")
  click(win(), "Fish Log")
  check(questText(win(), "THE CATCH") and questText(win(), "Caught at level") and questText(win(), "The other sheet"), "the page draws on both sheets")
  MOCK.chat = {}
  click(win(), "Broken")
  check(questText(win(), "hit an error: ") and questText(win(), "snapped line") and chatHas("Broken"), "a broken page shows a line on its sheet")
  click(win(), "Overview")
  check(questText(win(), "THE ROAD TO 60"), "the rest of the book draws")
  MOCK.chat = {}
  slash("tabs")
  check(chatHas("journey source Fish Log") and chatHas("journey page Broken: error") and chatHas("journey source Bad was not loaded"),
    "/codex tabs lists the Journey parts")
  MOCK.level = MOCK.level + 1
  MOCK.event("PLAYER_LEVEL_UP", MOCK.level)
  check(heard[#heard].source == nil and heard[#heard].kind, "JOURNEY_ENTRY fires for the Codex's own moments too")
end

-- TrepGuides' way (version 1): packs split into parts, then steps tuned through Codex internals
-- after registration (gates and the top level). That must keep working.
function S.guidePackTrepStyle()
  local api = LevelingCodexAPI
  local steps = {}
  for i = 1, 250 do steps[i] = { kind = "note", text = "Step " .. i .. "." } end
  steps[1] = { kind = "accept", questID = 783, title = "A Threat Within", text = "Talk to Willem.", mapID = 1429, x = 48.17, y = 42.94 }
  steps[2] = { kind = "note", title = "Only after 999", text = "Gated." }
  check(api.RegisterGuidePack("tg-trepguides-speedrun-a-1", { apiVersion = 1, title = "TrepGuides SpeedRun (A)", guides = {
    { id = "g001-1-6-elwynn-p1", title = "SpeedRun - 1-6 - Elwynn (1/2)", mapID = 1429, minLevel = 1, faction = "Alliance", steps = steps },
  } }), "a split version 1 pack registers")
  for _, section in ipairs(LevelingCodexCore.guidePacks.sections("Alliance")) do
    if section.id == "pack:tg-trepguides-speedrun-a-1:g001-1-6-elwynn-p1" then
      section.levels[2] = 6
      section.steps[2].ifDone = 999
      section.tuned = true
    end
  end
  MOCK.level = 1
  S.login()
  slash("quests")
  click(win(), "Packs")
  check(questText(win(), "TrepGuides SpeedRun (A)"), "the pack shows as a card")
  click(win(), "Pack TrepGuides SpeedRun (A)")
  check(questText(win(), "1-6"), "the tuned top level shows")
  LevelingCodexDB.questAutoAccept = true
  check(api.StartGuide("pack:tg-trepguides-speedrun-a-1:g001-1-6-elwynn-p1"), "the pack guide starts")
  check(not LevelingCodexCore.quests.questAutomationAllowed(), "Codex leaves automation to a version 1 pack")
  local _, total = api.GetGuideProgress("pack:tg-trepguides-speedrun-a-1:g001-1-6-elwynn-p1")
  check(total == 249, "a step gated through the internals stays hidden: " .. tostring(total))
end

function S.questPrepDungeon()
  MOCK.level = 55
  LevelingCodexDB = { questPrepOnly = true }
  S.login()
  slash("prep")
  click(win(), "Plan my next dungeon")
  check(questText(win(), "Marshal Windsor") and questText(win(), "Needs lead-in")
    and questText(win(), "If offered") and not questText(win(), "WANTED poster"), "BRD shows Alliance and conditional pickups")
  MOCK.event("QUEST_TURNED_IN", 4224)
  MOCK.questLog = { { questID = 4241, title = "Marshal Windsor" }, { questID = 7848, title = "Attunement to the Core" } }
  MOCK.event("QUEST_LOG_UPDATE")
  check(questText(win(), "In log"), "accepted quests update pickups")
  click(win(), "Inside")
  check(questText(win(), "Core Fragment beside the Molten Core portal") and questText(win(), "Detention Block")
    and questText(win(), "Jail Break!"), "BRD groups Key, Core and Windsor objectives")
  check(not questText(win(), "Return to Lothos near the BRD entrance"), "phase switching focuses the view")
  MOCK.questLog[2].isComplete = true
  MOCK.event("QUEST_LOG_UPDATE")
  click(win(), "After the run")
  check(questText(win(), "Turn in") and questText(win(), "Return to Lothos"), "ready quests update turn-ins")
  MOCK.questDone[7848], MOCK.questLog[2] = true, nil
  MOCK.event("QUEST_TURNED_IN", 7848)
  check(questText(win(), "Done"), "turn-ins mark the corresponding run activity done")
  click(win(), "Hide done")
  check(not questText(win(), "Return to Lothos"), "the planner can hide completed activities")
  click(win(), "Hide done")
  check(questText(win(), "Return to Lothos"), "the planner can show completed activities again")
  click(win(), "Blackmaw Hold")
  check(questText(win(), "BEFORE YOU GO"), "a new dungeon starts with preparation")
  click(win(), "Blackrock Depths")
  check(questText(win(), "AFTER THE RUN"), "the planner remembers each dungeon's selected phase")
  click(win(), "Shadowforge Key")
  check(questText(win(), "Franclorn Forgewright"), "run links reach a relevant standalone task")
  click(win(), "Back to dungeon plan")
  check(questText(win(), "AFTER THE RUN"), "returning from a task preserves the run phase")
  click(win(), "Open dungeon guide")
  check(questText(win(), "Blackrock Depths"), "the planner opens the existing dungeon guide")
  local viewer = _G.LevelingCodexQuestViewer
  check(not (viewer and viewer:IsShown()), "exploring the plan does not take over live guidance")
  click(win(), "Back to 60 Prep")
  click(win(), "Load dungeon steps")
  check(questText(questViewer(), "Blackrock Depths"), "the player can start the dungeon guide explicitly")
end

function S.questPrepDungeonHorde()
  MOCK.faction, MOCK.race, MOCK.level = "Horde", "Orc", 57
  LevelingCodexDB = { noQuestGuide = true }
  S.login()
  slash("prep")
  click(win(), "Plan my next dungeon")
  check(questText(win(), "WANTED poster") and not questText(win(), "Marshal Windsor"), "BRD shows Horde pickups")
  click(win(), "Blackmaw Hold")
  check(questText(win(), "Beneath Nordrassil from Jediga") and questText(win(), "Ekkal"), "Blackmaw has Horde and shared pickups")
  click(win(), "Inside")
  check(questText(win(), "Nordrassil Root Caps"), "Blackmaw includes inside objectives")
  click(win(), "Shaper's Terrace")
  check(questText(win(), "15 Power Crystals of each color") and questText(win(), "Chemist Fuely"), "Terrace includes group prep")
  click(win(), "After the run")
  check(questText(win(), "Return to Mayena Earthseeker"), "Terrace lists turn-in destinations")
end

function S.questPrepJourney()
  MOCK.level = 55
  LevelingCodexDB = { noQuestGuide = true }
  S.login()
  local journey = MOCK.ns.journey
  slash("prep")
  click(win(), "Start guide: Onyxia's Lair")
  click(win(), "Done")
  check(not journey.latestEndgame(), "manual checklist ticks do not create story milestones")
  MOCK.event("QUEST_TURNED_IN", 6502)
  MOCK.event("QUEST_TURNED_IN", 6502)
  local function count(predicate)
    local total = 0
    for _, event in ipairs(journey.data().events) do
      if predicate(event) then total = total + 1 end
    end
    return total
  end
  check(count(function(e) return e.q == 6502 end) == 1 and journey.latestEndgame().s:find("Drakefire Amulet"),
    "the attunement replaces the generic quest event and is written once")

  MOCK.bags[18249] = 1
  MOCK.event("BAG_UPDATE_DELAYED")
  MOCK.event("BAG_UPDATE_DELAYED")
  check(count(function(e) return e.k == "prep" and e.s:find("Crescent Key", 1, true) end) == 1,
    "verified keys are recorded once across bag events")
  for _, id in ipairs({ 16730, 16731, 16732, 16733, 16734, 16735, 16736, 16737 }) do MOCK.bags[id] = 1 end
  MOCK.event("BAG_UPDATE_DELAYED")
  check(journey.latestEndgame().s:find("Battlegear of Valor"), "a complete class set reaches Journey")
  MOCK.bags[21996] = 1
  MOCK.event("BAG_UPDATE_DELAYED")
  check(journey.latestEndgame().s:find("first Dungeon Set 2 upgrade"), "the first Tier 0.5 piece is recorded")

  click(win(), "Back to prep checklist")
  check(questText(win(), "first Dungeon Set 2 upgrade"), "the Prep overview shows the latest moment")
  click(win(), "Endgame in Journey")
  check(questText(win(), "WHAT HAPPENED") and questText(win(), "Drakefire Amulet"),
    "the overview links to the endgame chapter in Journey")

  MOCK.instanceName, MOCK.instanceID = "The Deadmines", 36
  MOCK.event("ZONE_CHANGED_NEW_AREA")
  MOCK.event("BOSS_KILL", 2639, "Edwin VanCleef")
  check(journey.latestEndgame().k == "prep", "an unrelated leveling boss stays out of Endgame")
  MOCK.instanceName, MOCK.instanceID = "Blackrock Depths", 230
  MOCK.event("ZONE_CHANGED_NEW_AREA")
  MOCK.event("BOSS_KILL", 238, "Hurley Blackbreath")
  check(journey.latestEndgame().prepDungeon, "a boss from a Prep dungeon joins the filtered story")
  MOCK.instanceName, MOCK.instanceType = "Onyxia's Lair", "raid"
  MOCK.event("ZONE_CHANGED_NEW_AREA")
  MOCK.event("ENCOUNTER_END", 1084, "Onyxia", 1, 40, 0)
  check(journey.latestEndgame().prepDungeon, "failed raid attempts are not victories")
  MOCK.event("ENCOUNTER_END", 1084, "Onyxia", 1, 40, 1)
  MOCK.event("BOSS_KILL", 1084, "Onyxia")
  local raid = journey.latestEndgame()
  check(raid.k == "boss" and raid.raid and raid.who == "Onyxia"
    and count(function(e) return e.k == "boss" and e.who == "Onyxia" end) == 1,
    "a confirmed raid kill joins the story once")
end

function S.questPrepGear()
  MOCK.level = 55
  LevelingCodexDB = { noQuestGuide = true }
  S.login()
  slash("prep")
  click(win(), "Start guide: Dungeon Set 1")
  check(questText(win(), "Battlegear of Valor") and questText(win(), "0/8 collected"), "Warrior checklist lists Valor")
  local bracers = findButton(win(), function(label) return label == "Bracers of Valor" end)
  check(bracers, "the bracers row is interactive")
  MOCK.fire(bracers, "OnEnter")
  local _, link = GameTooltip:GetItem()
  check(link == "item:16735", "the row opens the native bracers tooltip")
  MOCK.fire(bracers, "OnLeave")
  MOCK.bags[16735] = 1
  MOCK.event("BAG_UPDATE_DELAYED")
  check(questText(win(), "1/8 collected"), "a bag pickup updates progress")
  MOCK.equipped[1] = "item:16731"
  MOCK.event("PLAYER_EQUIPMENT_CHANGED", 1)
  check(questText(win(), "2/8 collected"), "equipped pieces update progress")
  MOCK.bags[16735], MOCK.bags[21996] = nil, 1
  MOCK.event("BAG_UPDATE_DELAYED")
  check(questText(win(), "2/8 collected") and questText(win(), "Upgraded"), "the converted wrists still count")
  bracers = findButton(win(), function(label) return label == "Bracers of Valor" end)
  MOCK.fire(bracers, "OnEnter")
  local _, upgradedLink = GameTooltip:GetItem()
  check(upgradedLink == "item:21996", "the upgraded row links the actual Tier 0.5 item")
  MOCK.fire(bracers, "OnLeave")
  MOCK.bags[21996] = nil
  MOCK.event("BAG_UPDATE_DELAYED")
  check(questText(win(), "1/8 collected"), "missing gear comes off the checklist")
  for _, id in ipairs({ 16730, 16732, 16733, 16734, 16735, 16736, 16737 }) do MOCK.bags[id] = 1 end
  MOCK.event("BAG_UPDATE_DELAYED")
  check(questText(win(), "1/2 complete") and questText(win(), "At 58, look for Deliana"), "collecting all eight advances the guide")
  click(win(), "Back to prep checklist")
  click(win(), "Start guide: Crescent Key")
  MOCK.bags[18249] = 1
  MOCK.event("BAG_UPDATE_DELAYED")
  check(questText(win(), "1/1 complete"), "the Dire Maul key marks itself complete when acquired")
end

function S.questPrepHorde()
  MOCK.faction, MOCK.race, MOCK.level = "Horde", "Orc", 55
  LevelingCodexDB = { noQuestGuide = true }
  S.login()
  slash("quests")
  click(win(), "60 Prep")
  click(win(), "Start guide: Onyxia's Lair")
  check(questText(win(), "Warlord Goretooth") and not questText(win(), "Helendis"), "Horde prep follows the Horde chain")
  if not MOCK.minimal then
    MOCK.questLog = { { questID = 4903, title = "Warlord's Command" } }
    MOCK.event("QUEST_ACCEPTED", 1, 4903)
    check(questText(win(), "1/7 complete"), "the accepted milestone follows the live quest log")
  end
  click(win(), "Back to prep checklist")
  click(win(), "Start guide: Skeleton Key")
  check(questText(win(), "Scarlet Diversions"), "Horde prep points to the Bulwark")
  click(win(), "Preview: Mark the towers and collect fragments")
  check(questText(win(), "Apothecary Dithers"), "the selected Horde milestone names the right quest giver")
end

-- The step sound: the game finishing a step (an accept, a turn-in) plays it; Next doesn't.
function S.stepSound()
  S.login()
  local frame = questViewer()
  check(questText(frame, "Accept - A Threat Within"), "Northshire starts with A Threat Within")
  MOCK.sounds = {}
  MOCK.questLog = { { questID = 783 } }
  MOCK.event("QUEST_ACCEPTED", 1, 783)
  MOCK.event("QUEST_LOG_UPDATE")
  check(#MOCK.sounds == 1, "accepting the step's quest plays the step sound (" .. #MOCK.sounds .. ")")
  check(MOCK.sounds[1].channel == "Master", "on the Master channel, so a low effects volume doesn't hide it")
  MOCK.questLog = {}
  MOCK.questDone[783] = true
  MOCK.event("QUEST_TURNED_IN", 783, 100, 0)
  MOCK.event("QUEST_LOG_UPDATE")
  check(#MOCK.sounds == 2, "turning it in plays it again (" .. #MOCK.sounds .. ")")
  click(frame, "Next")
  check(#MOCK.sounds == 2, "Next is quiet")
  MOCK.chat = {}
  slash("debug")
  check(chatHas("step sound: played 2 times this session, last for Turn in %- A Threat Within"),
    "debug says when the step sound played")
end

-- The step window colours each step by kind: a chip and a tinted title row.
function S.stepKinds()
  local kind = MOCK.ns.questStepKind
  check(kind({ type = "accept" }) == "accept" and kind({ type = "turnin" }) == "turnin"
    and kind({ type = "fly" }) == "travel" and kind({ type = "boss" }) == "dungeon"
    and kind({ type = "note" }) == "other" and kind({ type = "buy" }) == "collect", "step kinds")
  check(MOCK.ns.questKindStyle("other", { type = "train" }).label == "Train", "other kinds use the step's word")
  check(MOCK.ns.questKindStyle("dungeon", { type = "boss" }).label == "Boss", "a boss step's chip")
  S.login()
  local frame = questViewer()
  local function shown(text)
    local function walk(f)
      for _, r in ipairs({ f:GetRegions() }) do if r:IsShown() and r._text == text then return true end end
      for _, c in ipairs({ f:GetChildren() }) do if c:IsShown() and walk(c) then return true end end
    end
    return walk(frame)
  end
  check(frame.chip and frame.chip.text._text == "Accept" and shown("A Threat Within") and not shown("Accept - A Threat Within"),
    "an accept step: the chip says Accept, the title shows the name alone")
  local band = frame.statusBand
  check(band and band:IsShown(), "the step kind has a tint behind the title row")
  local _, _, _, left, top = band:GetPoint(2)
  local _, _, _, chipLeft, chipTop = frame.chip:GetPoint()
  check(left < chipLeft and chipLeft - left <= 4 and top > chipTop and band:GetHeight() >= frame.chip:GetHeight(),
    "the band is inset around the chip, beside the portrait")
  local accept = frame.chip.plate._color
  check(accept[1] > accept[2], "the chip is gold for a pickup")
  MOCK.questLog = { { questID = 783 } }
  MOCK.event("QUEST_ACCEPTED", 1, 783)
  MOCK.event("QUEST_LOG_UPDATE")
  local turnin = frame.chip.plate._color
  check(frame.chip.text._text == "Turn in" and turnin[2] > turnin[1] and turnin[2] > turnin[3], "a turn-in step: green")
  click(frame, "Compact")
  local _, _, _, compactLeft = band:GetPoint(2)
  check(band:IsShown() and compactLeft < left, "the title tint follows the chip in compact mode")
end

-- Up next rows: the step's icon and how far it is, updating as you move.
function S.stepUpNext()
  local northshire
  for _, s in ipairs(LevelingCodexQuests.ALLIANCE.sections) do if s.id == "northshire" then northshire = s end end
  table.insert(northshire.steps, 3, { type = "goto", text = "Look in on Stormwind.", map = 1453, x = 50, y = 50 })
  MOCK.mapInfo = { [1453] = { name = "Stormwind City", mapType = 3, parentMapID = 1415 } }
  MOCK.questX, MOCK.questY = 44, 41
  S.login()
  local frame = questViewer()
  local function dist()
    local function walk(f)
      for _, r in ipairs({ f:GetRegions() }) do
        if r:IsShown() and type(r._text) == "string" and r._text:match("^%d+ yd$") then return r._text end
      end
      for _, c in ipairs({ f:GetChildren() }) do local hit = c:IsShown() and walk(c); if hit then return hit end end
    end
    return walk(frame)
  end
  local before = dist()
  check(before, "an up-next row shows its distance")
  check(questText(frame, "Stormwind City"), "a step on another map shows its zone")
  MOCK.questX = 47
  MOCK.advance(0.5)
  check(dist() and dist() ~= before, "and it updates as you move")
  MOCK.questX, MOCK.questY = nil, nil -- no position (an instance)
  MOCK.advance(0.5)
  check(not dist(), "no position: no distances, no error")
end

-- A turn-in step shows the XP it gives, and when it levels you up.
function S.stepXP()
  MOCK.xp, MOCK.xpMax = 100, 400
  MOCK.rewardXP = { [783] = 350 }
  S.login()
  local frame = questViewer()
  MOCK.questLog = { { questID = 783 } }
  MOCK.event("QUEST_ACCEPTED", 1, 783)
  MOCK.event("QUEST_LOG_UPDATE")
  if MOCK.minimal then check(not questText(frame, " XP"), "no XP API: no chip"); return end
  check(questText(frame, "+350 XP") and questText(frame, "levels you up"), "the turn-in's XP chip")
  MOCK.rewardXP[783] = 100
  MOCK.event("QUEST_LOG_UPDATE")
  check(questText(frame, "+100 XP") and not questText(frame, "levels you up"), "not enough to level")
  MOCK.questLog = {}
  MOCK.questDone[783] = true
  MOCK.event("QUEST_TURNED_IN", 783, 100, 0)
  MOCK.event("QUEST_LOG_UPDATE")
  check(not questText(frame, "+100 XP"), "the next step has no chip")
end

-- A small 3D portrait of the step's NPC, the step's icon when the model can't show.
function S.questPortrait()
  MOCK.ns.questNPCs[783] = { start = 197, finish = 823 }
  S.login()
  local frame = questViewer()
  local p = frame.portrait
  check(p.rim and p.rim._color[1] == MOCK.ns.C.edgeSoft[1], "the portrait has a rim in the active theme's edge colour")
  if MOCK.minimal then
    check(p and p:IsShown() and p.icon:IsShown() and not (p.model and p.model:IsShown()), "no models: the icon")
    return
  end
  check(p:IsShown() and p.creature == 197 and p.model:IsShown(), "an accept step shows its giver")
  -- A quest several NPCs give (class quests): the one the step names.
  local giver
  for _, section in ipairs(LevelingCodexQuests.ALLIANCE.sections) do
    for _, step in ipairs(section.steps) do
      if step.quest == 783 and step.type == "accept" then giver = giver or step.npc end
    end
  end
  check(giver, "the 783 pickup names its NPC")
  MOCK.ns.questNPCs[783].by = { [giver] = 198 }
  MOCK.event("QUEST_LOG_UPDATE")
  check(p.creature == 198, "the step's own NPC wins over the first giver")
  MOCK.ns.questNPCs[783].by = nil
  MOCK.questLog = { { questID = 783 } }
  MOCK.event("QUEST_ACCEPTED", 1, 783)
  MOCK.event("QUEST_LOG_UPDATE")
  check(p.creature == 823, "a turn-in shows its finisher")
  MOCK.modelFails = true
  MOCK.ns.questNPCs[783].finish = 824
  MOCK.event("QUEST_LOG_UPDATE")
  local asked = p.model._asked
  MOCK.advance(1.2)
  check(p.icon:IsShown(), "a model still loading after a second shows the icon meanwhile")
  MOCK.advance(2.2)
  check(p.model._asked == asked + 1, "a model still loading is asked for once more")
  MOCK.modelFails = nil
  MOCK.advance(0.5)
  check(p.model:IsShown() and not p.icon:IsShown(), "a model that loads late replaces the icon")
  MOCK.modelFails = true
  MOCK.ns.questNPCs[783].finish = 825
  MOCK.event("QUEST_LOG_UPDATE")
  -- Reported from the game: Zombie Juice's step showed Tavernkeep Smitts, the step before's NPC. A
  -- creature the client hasn't loaded leaves the old model drawn, and that passed for loaded.
  MOCK.advance(0.3)
  check(not (p.model:IsShown() and p.model._shows and p.model._shows ~= 825), "the step before's NPC never stands in for this one")
  MOCK.advance(11)
  check(p.icon:IsShown() and not p.model:IsShown(), "a model that never loads gives way to the icon")
  MOCK.targetGUID = "Creature-0-1-2-3-825-0001"
  MOCK.event("PLAYER_TARGET_CHANGED")
  MOCK.advance(0.5)
  check(p.model:IsShown() and p.model._unit == "target" and not p.icon:IsShown(),
    "targeting the step's NPC shows it from the target")
  MOCK.targetGUID = nil
  -- Talking to the NPC (the quest window is open): drawn from that unit at once.
  MOCK.ns.questNPCs[783].finish = 826
  MOCK.npcGUID = "Creature-0-1-2-3-826-0001"
  MOCK.event("QUEST_LOG_UPDATE")
  check(p.model:IsShown() and p.model._unit == "npc", "the NPC you talk to is drawn from that unit")
  MOCK.npcGUID, MOCK.modelFails = nil, nil
  MOCK.ns.questNPCs[783] = nil -- a quest started by an object or item: no NPC to show
  MOCK.event("QUEST_LOG_UPDATE")
  check(p:IsShown() and p.icon:IsShown() and not p.model:IsShown(), "no NPC ID: the well shows the icon")
  LevelingCodexDB.noQuestPortrait = true
  MOCK.event("QUEST_LOG_UPDATE")
  check(not p:IsShown(), "the setting hides it")
end

-- The step window's buttons: a wide themed Next, small icon buttons with tooltips.
function S.stepButtons()
  S.login()
  local frame = questViewer()
  local nextB = findButton(frame, function(l) return l == "Next" end)
  check(nextB and nextB.label and nextB.label._text:find("^Next step") and nextB:GetWidth() > 200, "a wide Next step")
  for _, name in ipairs({ "Back", "Quests", "Hide" }) do
    local b = findButton(frame, function(l) return l == name end)
    check(b and b:GetWidth() <= 30, name .. " is an icon button")
    MOCK.fire(b, "OnEnter")
    check(GameTooltip._lines[1] == name, name .. " names itself on hover")
    MOCK.fire(b, "OnLeave")
  end
  check(nextB.rim and nextB.shade and nextB.bevel, "Next has an inset face, shading and a raised top edge")
  for _, name in ipairs({ "Back", "Quests", "Hide", "Compact" }) do
    local b = findButton(frame, function(l) return l == name end)
    check(b and not b.edgeLines, name .. " has no outline")
    if b.icon then check(not (b.bg and b.bg:IsShown()), name .. " is just its art") end
  end
  local hide = findButton(frame, function(l) return l == "Hide" end)
  local compactB = findButton(frame, function(l) return l == "Compact" end)
  if hide.icon then
    check(hide.icon._path == "Interface\\Buttons\\UI-Panel-MinimizeButton-Up"
      and not (compactB.icon and compactB.icon._path == hide.icon._path),
      "Hide is the close button, not the compact switch's minus")
  else
    check(hide.label._text ~= (compactB.label and compactB.label._text), "Hide and the compact switch read differently")
  end
  local before = nextB.fill._color[1]
  slash("")
  click(win(), "Settings")
  click(win(), "Codex (gold)") -- Settings' theme switch
  check(math.abs(nextB.fill._color[1] - before) > 0.1, "a theme switch repaints Next")
  check(frame.portrait.rim._color[1] == MOCK.ns.C.edgeSoft[1], "a theme switch repaints the portrait rim")
  click(frame, "Next")
  check(findButton(frame, function(l) return l == "Back" end), "Next still moves on")
end

-- Step window comfort: size (down to half for small screens, Ctrl+wheel), background, fading in
-- combat, compact mode.
function S.stepComfort()
  S.login()
  local frame = questViewer()
  slash("")
  click(win(), "Settings")
  for _ = 1, 2 do click(win(), "Step window size +") end
  check(math.abs(frame:GetScale() - 1.2) < 0.001, "the size stepper scales the window")
  for _ = 1, 10 do click(win(), "Step window size -") end
  check(math.abs(frame:GetScale() - 0.5) < 0.001, "down to half size for small screens")
  local textAlpha = frame:GetAlpha() or 1
  for _ = 1, 3 do click(win(), "Step window background -") end
  check(frame.background and math.abs((frame.background:GetAlpha() or 1) - 0.7) < 0.01
    and (frame:GetAlpha() or 1) == textAlpha, "the background stepper fades the background only")
  check(not frame:IsMouseWheelEnabled(), "the wheel stays the camera's")
  MOCK.fire(frame, "OnEnter"); MOCK.ctrl = true; MOCK.advance(0.1)
  check(frame:IsMouseWheelEnabled(), "Ctrl over the window takes the wheel")
  MOCK.fire(frame, "OnMouseWheel", 1)
  check(math.abs(frame:GetScale() - 0.6) < 0.001, "and the wheel resizes it")
  MOCK.ctrl = false; MOCK.fire(frame, "OnLeave"); MOCK.advance(0.1)
  check(not frame:IsMouseWheelEnabled(), "letting go gives the wheel back")
  MOCK.event("PLAYER_REGEN_DISABLED")
  MOCK.advance(0.5)
  check(math.abs((frame:GetAlpha() or 1) - 0.3) < 0.01, "combat fades the window")
  MOCK.fire(frame, "OnEnter"); MOCK.advance(0.5)
  check(math.abs((frame:GetAlpha() or 1) - 1) < 0.01, "the mouse brings it back")
  MOCK.fire(frame, "OnLeave"); MOCK.advance(0.5)
  check((frame:GetAlpha() or 1) < 0.5, "leaving fades it again")
  MOCK.event("PLAYER_REGEN_ENABLED"); MOCK.advance(0.5)
  check(math.abs((frame:GetAlpha() or 1) - 1) < 0.01, "after combat it's back")
  LevelingCodexDB.noQuestFade = true
  MOCK.event("PLAYER_REGEN_DISABLED"); MOCK.advance(0.5)
  check(math.abs((frame:GetAlpha() or 1) - 1) < 0.01, "with the setting off nothing fades")
  MOCK.event("PLAYER_REGEN_ENABLED")
  local tall = frame:GetHeight()
  click(frame, "Compact")
  check(frame:GetHeight() < tall and not questText(frame, "UP NEXT") and findButton(frame, function(l) return l == "Expand" end),
    "compact mode keeps only the title row, the bar and the buttons")
  click(frame, "Expand")
  check(questText(frame, "UP NEXT"), "and expands again")
end

-- The guide setup card offers the step window's size and compact mode (laptops meet them on first run).
function S.stepSetupWindow()
  S.login()
  slash("quests")
  local frame = questViewer()
  click(win(), "Setup"); click(win(), "Map and step window")
  click(win(), "Step window size -")
  check(math.abs(frame:GetScale() - 0.9) < 0.001, "the setup card's size stepper")
  click(win(), "Compact")
  check(LevelingCodexDB.questCompact and not questText(frame, "UP NEXT"), "and its Compact check box")
  click(win(), "Back to options"); click(win(), "Helpers")
  local function box(name) return findButton(win(), function(l) return l == name end) end
  check(box("Sell junk") and box("Sell junk"):GetChecked() and box("Repair") and box("Repair"):GetChecked(),
    "the vendor helpers start on")
  click(win(), "Sell junk")
  check(LevelingCodexDB.noAutoSell and not box("Sell junk"):GetChecked(), "Sell junk turns junk selling off")
  click(win(), "Repair")
  check(LevelingCodexDB.noAutoRepair and not box("Repair"):GetChecked(), "Repair turns repairing off")
  click(win(), "Sell junk")
  check(not LevelingCodexDB.noAutoSell, "and back on")
end

-- Compact mode on a step with no goals and no spot draws the title row alone.
function S.stepCompactNote()
  local northshire
  for _, s in ipairs(LevelingCodexQuests.ALLIANCE.sections) do if s.id == "northshire" then northshire = s end end
  table.insert(northshire.steps, 1, { type = "note", text = "Read this first." })
  LevelingCodexDB = { questCompact = true }
  S.login()
  local frame = questViewer()
  check(frame:IsShown() and frame.chip.text._text == "Note" and not questText(frame, " yd"),
    "a compact note step: chip and title, no count or distance")
end

-- At any size the target button sits beside the window (in UIParent units), the arrow keeps its room
-- above it, and in combat a new size waits (the secure buttons beside it can't move then).
function S.stepScaleButtons()
  S.login()
  local frame = questViewer()
  frame._left, frame._top = 400, 600 -- the window's edges in its own units
  slash("")
  click(win(), "Settings")
  for _ = 1, 5 do click(win(), "Step window size -") end
  check(math.abs(frame:GetScale() - 0.5) < 0.001, "half size")
  local target = _G.LevelingCodexQuestTarget
  local _, _, _, x, y = target:GetPoint()
  check(target:IsShown() and math.abs(x - (400 * 0.5 - 10)) < 0.01 and math.abs(y - (600 * 0.5 - 72 * 0.5)) < 0.01,
    "the target button sits beside the half-size window (" .. tostring(x) .. ", " .. tostring(y) .. ")")
  check(frame._clampInsets and math.abs(frame._clampInsets[3] - 152) < 0.01, "the arrow keeps its room above the window")
  MOCK.combat = true
  click(win(), "Step window size +")
  check(math.abs(frame:GetScale() - 0.5) < 0.001, "in combat the new size waits")
  MOCK.combat = false
  MOCK.event("PLAYER_REGEN_ENABLED")
  check(math.abs(frame:GetScale() - 0.6) < 0.001, "and applies after combat")
end

-- A dragged window keeps its spot on screen when it's resized (Ctrl+wheel stays under the cursor).
function S.stepScaleSaved()
  LevelingCodexDB = { questPosition = { "CENTER", "CENTER", 100, 50 } }
  S.login()
  local frame = questViewer()
  slash("")
  click(win(), "Settings")
  click(win(), "Step window size -")
  local _, _, _, x, y = frame:GetPoint()
  check(math.abs(x * frame:GetScale() - 100) < 0.01 and math.abs(y * frame:GetScale() - 50) < 0.01,
    "a dragged window keeps its spot when resized (" .. tostring(x) .. ", " .. tostring(y) .. ")")
end

-- Compact mode's distance on the title row stays live as you move.
function S.stepCompactDistance()
  LevelingCodexDB = { questCompact = true }
  MOCK.questX, MOCK.questY = 44, 41
  S.login()
  local frame = questViewer()
  local function dist()
    local function walk(f)
      for _, r in ipairs({ f:GetRegions() }) do
        if r:IsShown() and type(r._text) == "string" and r._text:match("^%d+ yd$") then return r._text end
      end
      for _, c in ipairs({ f:GetChildren() }) do local hit = c:IsShown() and walk(c); if hit then return hit end end
    end
    return walk(frame)
  end
  local before = dist()
  check(before, "compact shows how far the step is")
  MOCK.questX = 46
  MOCK.advance(0.5)
  check(dist() and dist() ~= before, "and it updates as you move (" .. tostring(before) .. " then " .. tostring(dist()) .. ")")
end

-- Titles keep their meaning: a travel chip says the step's own verb, and a step without a name takes
-- the first sentence of its text as its title (not "Travel" twice).
function S.stepTitles()
  local style = MOCK.ns.questKindStyle
  check(style("travel", { type = "fly" }).label == "Fly" and style("travel", { type = "getfp" }).label == "Flight path"
    and style("travel", { type = "boat" }).label == "Boat" and style("travel", { type = "goto" }).label == "Travel",
    "travel chips say the step's own verb")
  local northshire
  for _, s in ipairs(LevelingCodexQuests.ALLIANCE.sections) do if s.id == "northshire" then northshire = s end end
  table.insert(northshire.steps, 1, { type = "goto", text = "Go down the tunnel to the cave. Mind the kobolds.",
    map = 1429, x = 52, y = 47 })
  S.login()
  local frame = questViewer()
  local function shown(text)
    local function walk(f)
      for _, r in ipairs({ f:GetRegions() }) do if r:IsShown() and r._text == text then return true end end
      for _, c in ipairs({ f:GetChildren() }) do if c:IsShown() and walk(c) then return true end end
    end
    return walk(frame)
  end
  check(frame.chip.text._text == "Travel" and shown("Go down the tunnel to the cave."),
    "a nameless step's title is the first sentence of its text")
end

-- Recommended stays the lit dungeon choice as you level past some of its runs.
function S.questSetupLevelled()
  S.login()
  slash("quests")
  click(win(), "Setup"); click(win(), "Your route")
  click(win(), "Recommended")
  MOCK.level = 30
  MOCK.event("PLAYER_LEVEL_UP", 30)
  slash("quests")
  guidesView("Dungeons")
  local rec = findButton(win(), function(l) return l == "Recommended" end)
  check(rec and rec.codexOn, "Recommended is still lit at level 30")
  check(not findButton(win(), function(l) return l:find("^Your picks") end), "not your picks")
end

-- A dungeon run done before the guide knew about it: every quest of the guide is turned in, but
-- the guide never saw you enter. Steps after the entry are done, so the entry is too.
function S.dungeonDoneBefore()
  MOCK.level = 25
  local guide
  for _, s in ipairs(LevelingCodexQuests.ALLIANCE.sections) do if s.id == "dungeon-deadmines" then guide = s end end
  for _, step in ipairs(guide.steps) do if step.quest then MOCK.questDone[step.quest] = true end end
  S.login()
  slash("quests")
  clickGuide("The Deadmines")
  click(win(), "Follow this guide")
  local frame = questViewer()
  check(not questText(frame, "Dungeon - The Deadmines"), "the entry step isn't left to do")
  check(not questText(frame, "Deadmines"), "a finished guide hands back to leveling: " .. MOCK.textUnder(frame))
end

-- After a /reload the game keeps the waypoint the Codex set, but the Codex has forgotten it set it:
-- one on a step of your route is still the Codex's and follows the step; the player's own stays.
function S.questMapPinReload()
  local northshire
  for _, s in ipairs(LevelingCodexQuests.ALLIANCE.sections) do if s.id == "northshire" then northshire = s end end
  local old
  for _, s in ipairs(northshire.steps) do
    if s.map == 1429 and s.x and math.abs(s.x - 48.17) > 1 then old = s; break end
  end
  MOCK.userWaypoint = { uiMapID = 1429, position = { x = old.x / 100, y = old.y / 100 } }
  S.login()
  local w = MOCK.userWaypoint
  check(w and math.abs(w.position.x - 0.4817) < 0.0001 and math.abs(w.position.y - 0.4294) < 0.0001,
    "the waypoint left on an earlier step moves to the current step")
  MOCK.userWaypoint = { uiMapID = 1429, position = { x = 0.1, y = 0.1 } }
  MOCK.event("QUEST_LOG_UPDATE")
  check(MOCK.userWaypoint.position.x == 0.1, "a waypoint off the route is the player's and stays")
end

-- The quest arrow: drag it anywhere, Ctrl+wheel resizes it, lock and reset; it hides with the window.
function S.arrowMove()
  LevelingCodexDB = { questArrowScale = 9 }
  S.login()
  local arrow, frame = _G.LevelingCodexQuestArrow, questViewer()
  check(arrow:GetParent() == UIParent and arrow:IsShown(), "the arrow lives on its own")
  check(math.abs(arrow:GetScale() - 2) < 0.001, "a saved scale out of bounds is held at 200%")
  -- The wheel zooms the camera unless Ctrl is held over the arrow.
  check(not arrow:IsMouseWheelEnabled(), "the arrow leaves the mouse wheel to the camera")
  MOCK.fire(arrow, "OnEnter")
  MOCK.advance(0.1)
  check(not arrow:IsMouseWheelEnabled(), "hovering alone still leaves the wheel to the camera")
  MOCK.ctrl = true
  MOCK.advance(0.1)
  check(arrow:IsMouseWheelEnabled(), "Ctrl held over the arrow takes the wheel to resize it")
  MOCK.ctrl = false
  MOCK.advance(0.1)
  check(not arrow:IsMouseWheelEnabled(), "letting go of Ctrl gives it back")
  MOCK.ctrl = true
  MOCK.advance(0.1)
  MOCK.fire(arrow, "OnLeave")
  check(not arrow:IsMouseWheelEnabled(), "and so does moving off the arrow")
  MOCK.ctrl = false
  slash("")
  click(win(), "Settings")
  click(win(), "Reset arrow")
  win():Hide()
  local _, rel = arrow:GetPoint()
  check(rel == frame and math.abs(arrow:GetScale() - 1) < 0.001, "unmoved, it sits above the step window at 100%")
  check(select(3, frame:GetClampRectInsets()) >= 76, "the window keeps room for it on screen")
  MOCK.drag(arrow, 100, 50)
  local p = LevelingCodexDB.questArrowPos
  _, rel = arrow:GetPoint()
  check(p and rel == UIParent, "dragging puts it anywhere and saves the spot")
  check(select(3, frame:GetClampRectInsets()) == 0, "a moved arrow no longer pads the window")
  -- where its centre is on screen: the anchor offset in the arrow's own (scaled) units times its scale
  local function centre()
    local point, _, _, x, y = arrow:GetPoint()
    return point, x * arrow:GetScale(), y * arrow:GetScale()
  end
  local _, cx, cy = centre()
  MOCK.ctrl = true
  MOCK.fire(arrow, "OnMouseWheel", 1)
  check(math.abs(arrow:GetScale() - 1.1) < 0.001 and LevelingCodexDB.questArrowScale, "Ctrl+wheel resizes it")
  local point, cx2, cy2 = centre()
  check(point == "CENTER" and math.abs(cx2 - cx) < 0.01 and math.abs(cy2 - cy) < 0.01,
    "resizing a moved arrow keeps its centre where it was")
  MOCK.fire(arrow, "OnMouseWheel", -1)
  MOCK.ctrl = false
  MOCK.fire(arrow, "OnMouseWheel", 1)
  check(math.abs(arrow:GetScale() - 1) < 0.001, "the wheel alone leaves the size")
  LevelingCodexDB.questArrowLocked = true
  local x = p[3]
  MOCK.drag(arrow, 30, 30)
  check(LevelingCodexDB.questArrowPos[3] == x, "a locked arrow stays put")
  click(frame, "Hide")
  check(not arrow:IsShown(), "it hides with the step window")
end

-- The arrow's colour says how far off course you face: green heading for the step, its own gold with
-- the step to your side, red with it behind you; Settings turns it off.
function S.arrowColor()
  MOCK.questX, MOCK.questY, MOCK.facing = 60, 60, 0 -- away from Deputy Willem, the first step
  S.login()
  local art = _G.LevelingCodexQuestArrow:GetRegions()
  check(art:IsShown() and art._rot, "the arrow points at the step")
  local ahead = art._rot -- facing this way puts the step straight ahead
  local function tint(facing)
    MOCK.facing = facing
    MOCK.advance(0.3)
    return art:GetVertexColor()
  end
  local r, g, b = tint(ahead)
  check(math.abs(art._rot) < 0.01 and g == 1 and r < 0.5 and b < 0.5, "heading for the step: green")
  r, g, b = tint(ahead + math.rad(10))
  check(g == 1 and r < 0.5, "a little off is still green")
  r, g, b = tint(ahead + math.pi / 2)
  check(math.abs(r - 1) < 0.01 and math.abs(g - 1) < 0.01 and math.abs(b - 1) < 0.01,
    "the step to your side: the arrow's own gold")
  local r2, g2 = tint(ahead - math.rad(55))
  check(g2 == 1 and r2 > 0.4 and r2 < 1, "turning toward it blends to green")
  r, g, b = tint(ahead + math.pi)
  check(r == 1 and g < 0.5 and b < 0.5, "the step behind you: red")
  slash("")
  click(win(), "Settings")
  click(win(), "Colour the arrow by direction")
  win():Hide()
  check(LevelingCodexDB.noArrowColor, "Settings turns it off")
  r, g, b = tint(ahead + math.pi - 0.01)
  check(r == 1 and g == 1 and b == 1, "and the arrow stays gold")
end

-- The icon's height over the arrow's centre, sampled every frame at 60 fps for `seconds`:
-- the lowest and highest it went and the biggest move from one frame to the next.
local function bobRun(arrow, seconds)
  local function lift()
    local point, _, _, _, y = arrow.here:GetPoint()
    return point == "CENTER" and y or nil
  end
  local low, high, jump, last = math.huge, -math.huge, 0, lift() or 0
  for _ = 1, math.floor(seconds * 60 + 0.5) do
    MOCK.advance(1 / 60, 1 / 60)
    local y = lift() or 1000 -- an icon off its centre anchor counts as a jump
    low, high = math.min(low, y), math.max(high, y)
    jump = math.max(jump, math.abs(y - last))
    last = y
  end
  return low, high, jump
end

-- The arrow on arrival: the step's icon bobs over a gold ring that pulses once; leaving brings it back.
-- In game the bob (a Translation looping BOUNCE) jumped where it turned: it is now drawn from the
-- clock every frame, so it rises and falls 8 px with no step at the turns or where it loops.
function S.arrowArrival()
  MOCK.questX, MOCK.questY = 60, 60 -- away from Deputy Willem (the default spot is next to him)
  S.login()
  local arrow = _G.LevelingCodexQuestArrow
  check(not arrow.here:IsShown() and arrow:GetRegions():IsShown(), "away from the step the arrow points")
  local willemX, yardsPerPercent = 48.17, 34.70833 -- Elwynn map width / 100
  MOCK.questX, MOCK.questY = willemX + 25 / yardsPerPercent, 42.94
  MOCK.advance(0.5)
  check(not arrow.here:IsShown() and arrow:GetRegions():IsShown() and questText(arrow, "25 yd"),
    "the arrow still points to Deputy Willem inside the old 35-yard radius")
  MOCK.questX = willemX + 7 / yardsPerPercent
  MOCK.advance(0.5)
  check(questText(arrow, "Deputy Willem") and questText(arrow, "Arrived"), "arrival names the step's NPC")
  check(arrow.here:IsShown() and not arrow:GetRegions():IsShown(), "the arrow turns into the step's icon")
  check(arrow.here._atlas == "crosshair_quest_64", "a pickup shows the yellow !")
  check(arrow.pulse:IsPlaying(), "the ring pulses")
  local low, high, jump = bobRun(arrow, 1)
  check(not arrow.pulse:IsPlaying(), "the ring pulses once")
  check(low > -0.01 and low < 0.5 and high > 7.5 and high < 8.01,
    "the icon bobs 8 px (went from " .. low .. " to " .. high .. ")")
  low, high, jump = bobRun(arrow, 2.5) -- three more loops
  check(high > 7.5 and jump < 0.6, "the bob goes on smoothly, also at its turns (biggest step " .. jump .. " px)")
  MOCK.questX = willemX + 9 / yardsPerPercent
  MOCK.advance(0.5)
  check(not arrow.here:IsShown() and arrow:GetRegions():IsShown(), "leaving the spot brings the arrow back")
  local _, _, _, _, y = arrow.here:GetPoint()
  check(y == 0, "and the icon is back on its centre for the next arrival")
  LevelingCodexDB.noArrowBounce = true
  MOCK.questX = willemX
  MOCK.advance(0.5)
  low, high = bobRun(arrow, 1)
  check(arrow.here:IsShown() and low == 0 and high == 0, "with the animation off the icon stays still")
end

-- Step icons: the client's own crosshair art (the cursor icons without the pointer tip, drawn by
-- Blizzard at 32, 48, 64, 96 and 128 px), the smallest drawing at least as big as the icon is on
-- screen. Without atlases, the old 16-32 px gossip and cursor files.
function S.questIconArt()
  MOCK.questX, MOCK.questY = 48.17, 42.94 -- Deputy Willem, the first step (a pickup)
  S.login()
  MOCK.advance(0.5)
  if MOCK.minimal then -- no C_Texture (and no C_Map, so no arrival to watch)
    local tex = UIParent:CreateTexture()
    check(MOCK.ns.questMap.setIcon(tex, { type = "accept" }, 36) and not tex._atlas
      and tex._path == "Interface\\GossipFrame\\AvailableQuestIcon", "a client without the atlases shows the gossip ! file")
    return
  end
  local arrow, viewer = _G.LevelingCodexQuestArrow, questViewer()
  check(arrow.here:IsShown(), "arriving shows the step's icon")
  -- 36 px at scale 1 on a 1080p screen is 51 pixels; the step title's 16 px is 23
  check(arrow.here._atlas == "crosshair_quest_64", "the arrival ! is the 64 px drawing: " .. tostring(arrow.here._atlas))
  check(viewer.titleIcon._atlas == "crosshair_quest_32", "the title's ! is the 32 px one: " .. tostring(viewer.titleIcon._atlas))
  -- on a 4K screen the same 36 px is 101 pixels
  MOCK.screenHeight = 2160
  MOCK.questX, MOCK.questY = 60, 60
  MOCK.advance(0.5)
  MOCK.questX, MOCK.questY = 48.17, 42.94
  MOCK.advance(0.5)
  check(arrow.here._atlas == "crosshair_quest_128", "on 4K the arrival ! is the 128 px one: " .. tostring(arrow.here._atlas))
  -- a texture going back to a file loses the atlas's coordinates
  local tex = viewer:CreateTexture()
  MOCK.ns.questMap.setIcon(tex, { type = "accept" }, 36)
  MOCK.ns.questMap.setIcon(tex, { type = "boss" }, 36)
  local l, t, _, _, _, _, r, b = tex:GetTexCoord()
  check(tex._path == "Interface\\TargetingFrame\\UI-TargetingFrame-Skull" and l == 0 and t == 0 and r == 1 and b == 1,
    "a step without crosshair art (a boss) shows its own file, whole")
end

-- Minimap: pins for the current and next steps, an edge arrow out of range, a dotted line.
function S.minimapPins()
  S.login()
  local pins = _G.LevelingCodexMinimapPins
  if MOCK.minimal then
    MOCK.advance(0.5)
    check(not (pins and pins:IsShown()), "no map API: no pins, no error")
    return
  end
  MOCK.viewRadius = 200
  -- Five percent south of Deputy Willem: about 116 yd (Elwynn is 2314.6 yd tall), 40 px out.
  MOCK.questX, MOCK.questY = 48.17, 47.94
  MOCK.advance(0.2)
  check(pins and pins:IsShown() and pins.current:IsShown(), "the current step gets a minimap pin")
  local _, _, _, x, y = pins.current:GetPoint()
  check(math.abs(x) < 0.5 and y > 0, "north is up")
  check(#pins.next >= 1 and pins.next[1]:IsShown(), "the next steps get small pins")
  local function dots()
    local n = 0
    for _, d in ipairs(pins.dots) do if d:IsShown() then n = n + 1 end end
    return n
  end
  check(dots() > 0, "a dotted line leads to the step")
  local pinSets, dotSets = pins.current._pointSets, pins.dots[1]._pointSets
  MOCK.advance(1)
  check(pins.current._pointSets == pinSets and pins.dots[1]._pointSets == dotSets,
    "standing still, nothing on the minimap is moved again")
  MOCK.questY = 47.5
  MOCK.advance(0.2)
  check(pins.current._pointSets > pinSets, "moving moves the pins")
  MOCK.questY = 47.94
  MOCK.advance(0.2)
  MOCK.cvars = { rotateMinimap = "1" }
  MOCK.facing = math.pi / 2 -- facing west: north is to the right
  MOCK.advance(0.2)
  _, _, _, x, y = pins.current:GetPoint()
  check(x > 0 and math.abs(y) < 0.5, "a rotating minimap turns the pins with you")
  MOCK.cvars, MOCK.facing = {}, 0
  MOCK.questY = 60 -- 394 yd south of Willem: off the minimap, no trip
  MOCK.advance(0.2)
  check(not pins.edge:IsShown() and not pins.current:IsShown() and dots() > 0,
    "the game's own waypoint arrow marks the rim, so ours stays off; the dots still run there")
  MOCK.superTracked = false -- you track something else: the game's arrow points there instead
  MOCK.advance(0.2)
  check(pins.edge:IsShown(), "while the game's arrow tracks something else, ours shows")
  MOCK.superTracked = true
  MOCK.advance(0.2)
  check(not pins.edge:IsShown(), "and gives way again once it tracks the Codex's waypoint")
  LevelingCodexDB.noQuestMapPin = true
  MOCK.event("QUEST_LOG_UPDATE")
  MOCK.advance(0.2)
  check(pins.edge:IsShown(), "without the map pin, our edge arrow shows")
  MOCK.questY = 80
  MOCK.advance(0.2)
  check(not pins.current:IsShown() and pins.edge:IsShown(), "out of range the pin becomes an edge arrow")
  _, _, _, x, y = pins.edge:GetPoint()
  check(math.abs(math.sqrt(x * x + y * y) - 66.5) < 0.6, "on the rim of a round minimap")
  MOCK.minimapShape = "SQUARE"
  MOCK.advance(0.2)
  _, _, _, x, y = pins.edge:GetPoint()
  check(math.abs(math.max(math.abs(x), math.abs(y)) - 66.5) < 0.6, "on the edge of a square minimap")
  LevelingCodexDB.noQuestMapPin = nil
  MOCK.minimapShape, MOCK.viewRadius = nil, 0
  MOCK.minimapZoom = 9 -- no zoom table entry either
  MOCK.advance(0.2)
  check(not pins.current:IsShown() and not pins.edge:IsShown(), "no usable scale: no pins")
  MOCK.viewRadius, MOCK.minimapZoom = 200, nil
  LevelingCodexDB.noMinimapLine = true
  MOCK.questY = 47.94
  MOCK.advance(0.2)
  check(pins.current:IsShown() and dots() == 0, "the line can be turned off")
  LevelingCodexDB.noMinimapSteps = true
  MOCK.event("QUEST_LOG_UPDATE")
  MOCK.advance(0.2)
  check(not pins:IsShown(), "and the pins")
end

-- Minimap route: the dots run to the current step (no second line past it); they fade
-- toward the rim and stop on arrival, where the pin pulses; pins name their step on hover and let
-- clicks through; next steps off the minimap wait on the rim; a ghost's line leads to the corpse.
function S.minimapRoute()
  S.login()
  if MOCK.minimal then return end
  local pins = _G.LevelingCodexMinimapPins
  local function shown(list)
    local out = {}
    for _, d in ipairs(list or {}) do if d:IsShown() then out[#out + 1] = d end end
    return out
  end
  local function brightest(list, from, to)
    local a = 0
    for i = from, to do if list[i] then a = math.max(a, list[i]:GetAlpha() or 0) end end
    return a
  end
  local function tooltipHas(text)
    for _, line in ipairs(GameTooltip._lines or {}) do
      if type(line) == "string" and line:find(text, 1, true) then return true end
    end
    return false
  end
  -- 100 yd across half the minimap: Deputy Willem 46 yd north (32 px), then Marshal McBride
  -- about 28 px further on, then Willem again.
  MOCK.viewRadius = 100
  MOCK.questX, MOCK.questY = 48.17, 44.94
  MOCK.advance(0.3)
  local line = shown(pins.dots)
  check(pins.ahead == nil, "no second line")
  check(#line > 0, "the dots run to the current step")

  -- Willem 116 yd north is off the minimap: the line runs to the rim and fades out there.
  MOCK.questY = 47.94
  MOCK.advance(0.3)
  line = shown(pins.dots)
  check(#line >= 5 and line[#line]:GetAlpha() < 0.6 * brightest(line, 1, #line - 2),
    "the line fades out toward the rim")

  -- At the step (30 yd out, inside the 35 yd arrival; 52 px at 40 yd across, room for a line):
  -- no line, and the pin pulses its ring once.
  MOCK.viewRadius, MOCK.questY = 40, 44.24
  MOCK.advance(0.3)
  check(#shown(pins.dots) == 0, "on arrival the line stops")
  check(pins.current:IsShown() and pins.current.pulse and pins.current.pulse:IsPlaying(), "and the pin pulses")
  MOCK.advance(1)
  check(not pins.current.pulse:IsPlaying(), "once")

  MOCK.fire(pins.current, "OnEnter")
  check(tooltipHas("A Threat Within") and tooltipHas(" yd"), "hovering a pin names its step and how far it is")
  MOCK.fire(pins.current, "OnLeave")
  check(pins.current._mouseClick == false and pins.current._mouseMotion == true, "clicks go through to the minimap")

  -- 20 yd across: Marshal McBride, 66 yd away, waits on the rim, faded.
  MOCK.viewRadius = 20
  MOCK.advance(0.3)
  local n = pins.next[1]
  local _, _, _, x, y = n:GetPoint()
  check(n:IsShown() and math.abs(math.sqrt(x * x + y * y) - 66.5) < 0.6 and n:GetAlpha() < 0.6,
    "a next step off the minimap waits on its rim, faded")
  MOCK.fire(n, "OnEnter")
  check(tooltipHas("Marshal McBride") or tooltipHas("A Threat Within"), "and names its step on hover")
  MOCK.fire(n, "OnLeave")

  -- A ghost: the pin and the line lead to the corpse, 46 yd east.
  MOCK.viewRadius = 100
  MOCK.ghost, MOCK.corpse = true, { 1429, 49.5, 44.24 }
  MOCK.advance(0.5)
  _, _, _, x, y = pins.current:GetPoint()
  check(x > 20 and math.abs(y) < 1, "as a ghost the minimap leads to your corpse (" .. x .. ", " .. y .. ")")
  MOCK.ghost = false
end

-- Pace: kill XP lines with rested or group text and in the client's own words; the debug line.
function S.paceKills()
  S.login()
  if MOCK.minimal then return end
  local st, lvl = LevelingCodexCharDB.stats, MOCK.level
  MOCK.event("CHAT_MSG_COMBAT_XP_GAIN", "Kobold Vermin dies, you gain 1,250 experience. (+625 exp Rested bonus)")
  MOCK.event("CHAT_MSG_COMBAT_XP_GAIN", "Kobold Worker dies, you gain 40 experience. (+8 exp Group bonus)")
  MOCK.event("CHAT_MSG_COMBAT_XP_GAIN", "You gain 300 experience.")
  check(st.levels[lvl].killXP == 1290 and st.levels[lvl].kills == 2, "rested and group lines count, a plain gain doesn't")
  MOCK.chat = {}
  slash("debug")
  check(chatHas('pace: last XP line "You gain 300 experience." %-> not counted'), "debug names the last XP line")
  MOCK.event("CHAT_MSG_COMBAT_XP_GAIN", "Kobold Worker dies, you gain 40 experience.")
  MOCK.chat = {}
  slash("debug")
  check(chatHas('pace: last XP line "Kobold Worker dies, you gain 40 experience." %-> kill 40 XP'),
    "and what a kill line counted")
end

-- Pace: the kill line in another client language.
function S.paceKillsLocale()
  COMBATLOG_XPGAIN_FIRSTPERSON = "%s stirbt, Ihr bekommt %d Erfahrung."
  S.login()
  if MOCK.minimal then COMBATLOG_XPGAIN_FIRSTPERSON = nil; return end
  MOCK.event("CHAT_MSG_COMBAT_XP_GAIN", "Kobold stirbt, Ihr bekommt 75 Erfahrung.")
  local l = LevelingCodexCharDB.stats.levels[MOCK.level]
  COMBATLOG_XPGAIN_FIRSTPERSON = nil
  check(l.killXP == 75 and l.kills == 1, "the client's own wording counts")
end

-- Pace: a kill line with the client's grammar codes (|1a;b; picks a particle, |4 a plural) counts.
function S.paceKillsGrammar()
  COMBATLOG_XPGAIN_FIRSTPERSON = "%s|1i;ga; jugeossseumnida. gyeongheomchi %d|4jeom:jeom; hoekdeuk."
  S.login()
  if MOCK.minimal then COMBATLOG_XPGAIN_FIRSTPERSON = nil; return end
  MOCK.event("CHAT_MSG_COMBAT_XP_GAIN", "Kobold ga jugeossseumnida. gyeongheomchi 75jeom hoekdeuk.")
  local l = LevelingCodexCharDB.stats.levels[MOCK.level]
  COMBATLOG_XPGAIN_FIRSTPERSON = nil
  check(l and l.killXP == 75 and l.kills == 1, "a line with grammar codes counts")
end

-- Pace: a kill line that puts the number before the creature's name.
function S.paceKillsNumberFirst()
  COMBATLOG_XPGAIN_FIRSTPERSON = "%2$d XP: %1$s stirbt."
  S.login()
  if MOCK.minimal then COMBATLOG_XPGAIN_FIRSTPERSON = nil; return end
  MOCK.event("CHAT_MSG_COMBAT_XP_GAIN", "75 XP: Kobold stirbt.")
  local l = LevelingCodexCharDB.stats.levels[MOCK.level]
  COMBATLOG_XPGAIN_FIRSTPERSON = nil
  check(l and l.killXP == 75 and l.kills == 1, "a number-first line counts")
end

-- Stats: a level first counted partway in remembers where counting began.
function S.statsFromPct()
  MOCK.level, MOCK.xp, MOCK.xpMax = 5, 400, 1000
  S.login()
  if MOCK.minimal then return end
  MOCK.advance(2)
  local st = LevelingCodexCharDB.stats
  check(st.levels[5].fromPct == 40, "level 5 counted from 40%")
  MOCK.level, MOCK.xp = 6, 50
  MOCK.event("PLAYER_LEVEL_UP", 6)
  MOCK.advance(2)
  check(st.levels[6] and st.levels[6].fromPct == nil, "a level reached by levelling up has no mark")
  check(MOCK.ns.thousands(21400) == "21,400" and MOCK.ns.thousands(999) == "999"
    and MOCK.ns.thousands(1234567) == "1,234,567", "thousands")
  local earlier = MOCK.ns.stats.earlierLevels(6, 3)
  check(#earlier == 1 and earlier[1].level == 5 and earlier[1].record == st.levels[5], "earlier levels, newest first")
  check(MOCK.ns.stats.levelRecord(6) == st.levels[6] and MOCK.ns.stats.levelRecord(7) == nil
    and st.levels[7] == nil, "a level's record, never made by asking")
  MOCK.xp = 500
  slash("")
  click(win(), "Stats")
  click(win(), "Reset stats")
  click(win(), "Click again to reset")
  MOCK.advance(2)
  local again = LevelingCodexCharDB.stats.levels[6]
  check(again and again.fromPct == 50, "after Reset stats, a level counted from partway in is marked again")
end

-- An outleveled dungeon's row fades like an outleveled guide's.
function S.guideRowsFade()
  MOCK.race, MOCK.level = "Human", 40
  S.login()
  slash("quests")
  guidesView("Dungeons")
  local function find(f, text)
    for _, r in ipairs({ f:GetRegions() }) do if r._text == text and r:IsShown() then return r end end
    for _, c in ipairs({ f:GetChildren() }) do local hit = c:IsShown() and find(c, text); if hit then return hit end end
  end
  local title = find(win(), "The Deadmines")
  local dim = MOCK.ns.C.dim
  local r, g, b = title:GetTextColor()
  check(math.abs(r - dim[1]) < 0.01 and math.abs(g - dim[2]) < 0.01 and math.abs(b - dim[3]) < 0.01,
    "the outleveled Deadmines row is dimmed")
end

-- A long guide title stays on one line inside its row.
function S.guideRowsLong()
  MOCK.race, MOCK.level = "Human", 32
  S.login()
  slash("quests")
  local title = "Stranglethorn Early: Rebel Camp and Nesingwary"
  local row = guideButton(title)
  check(row and row._type == "Button" and not row.SetLook, "a guide is a row, not a panel button")
  local function find(f)
    for _, r in ipairs({ f:GetRegions() }) do if r._text == title and r:IsShown() then return r end end
    for _, c in ipairs({ f:GetChildren() }) do local hit = c:IsShown() and find(c); if hit then return hit end end
  end
  local fs = find(win())
  check(fs and fs:GetWidth() <= row:GetWidth() - 24, "the title keeps clear of the range and the tag")
  guidesView("All levels")
  check(findButton(win(), function(l) return l:find("^LEVELS 30%-40") end),
    "an open band keeps its label")
end

-- Minimap: the line bends through a step's way-in points to the step itself.
function S.minimapPath()
  -- the questEntrancePath step: tunnel points (48, 43) and (50, 45), the cave at (52, 47)
  local northshire
  for _, s in ipairs(LevelingCodexQuests.ALLIANCE.sections) do if s.id == "northshire" then northshire = s end end
  table.insert(northshire.steps, 1, { type = "goto", text = "Go down the tunnel to the cave.", map = 1429,
    x = 52, y = 47, path = { { 48, 43 }, { 50, 45 } } })
  MOCK.questX, MOCK.questY, MOCK.viewRadius = 44, 41, 400
  S.login()
  if MOCK.minimal then return end
  local pins = _G.LevelingCodexMinimapPins
  MOCK.advance(0.5)
  local function shown(list) local n = 0; for _, t in ipairs(list) do if t:IsShown() then n = n + 1 end end; return n end
  check(shown(pins.bends) == 2, "a bend dot at the second tunnel point and at the cave")
  local _, _, _, px, py = pins.current:GetPoint()
  local far = 0
  for _, d in ipairs(pins.dots) do
    if d:IsShown() then local _, _, _, x, y = d:GetPoint(); far = math.max(far, math.sqrt(x * x + y * y)) end
  end
  check(far > math.sqrt(px * px + py * py) + 5, "dots go on past the pin, through the tunnel")
  MOCK.questX, MOCK.questY = 48, 43
  MOCK.advance(0.5)
  check(shown(pins.bends) == 1, "past the first point, one bend is left")
  MOCK.questMap, MOCK.questX, MOCK.questY = 1415, 46.02, 70.09 -- on the continent map
  MOCK.advance(0.5) -- an error in the minimap's OnUpdate fails the scenario here
end

-- World map: numbered pins for the current and next steps on the map the world map shows.
function S.worldMapPins()
  S.login()
  if MOCK.minimal then return end
  MOCK.worldMapID = 1429
  WorldMapFrame:Show()
  local pins = _G.LevelingCodexWorldMapPins
  check(pins and pins:IsShown() and pins.current:IsShown(), "the current step shows on the world map")
  local _, _, _, x, y = pins.current:GetPoint()
  check(math.abs(x - 482.66) < 1 and math.abs(y + 286.84) < 1, "at the step's spot on the map")
  check(pins.next[1]:IsShown(), "the next step gets a numbered pin")
  -- Zoomed in, the canvas is drawn twice as large: the pins keep their size and stay on their spot.
  MOCK.canvasScale = 2
  MOCK.advance(0.1)
  _, _, _, x, y = pins.current:GetPoint()
  check(math.abs(pins.current:GetScale() - 0.5) < 0.001 and math.abs(x - 965.32) < 2 and math.abs(y + 573.68) < 2,
    "zooming the map keeps the pins' size and spot (scale " .. tostring(pins.current:GetScale()) .. ", x " .. x .. ")")
  MOCK.canvasScale = nil
  MOCK.advance(0.1)
  _, _, _, x = pins.current:GetPoint()
  check(math.abs(pins.current:GetScale() - 1) < 0.001 and math.abs(x - 482.66) < 1, "zooming back out")
  MOCK.fire(pins.current, "OnEnter")
  check(GameTooltip._lines[1] and GameTooltip._lines[1]:find("A Threat Within", 1, true), "hovering names the step")
  MOCK.fire(pins.current, "OnLeave")
  MOCK.worldMapID = 1453
  WorldMapFrame:OnMapChanged()
  check(not pins.current:IsShown(), "another map hides the pins")
  MOCK.worldMapID = 1429
  LevelingCodexDB.noWorldMapSteps = true
  WorldMapFrame:OnMapChanged()
  check(not pins:IsShown(), "the setting turns them off")
end

-- Special and class guides say what you get from them, in their row and on their page.
function S.guideRewards()
  MOCK.race, MOCK.level = "Human", 20
  S.login()
  slash("quests")
  guidesView("Special")
  local reward = "A sleeping bag: rest in it for up to 3% bonus XP"
  check(questText(win(), reward), "a special chain says what you get")
  click(win(), "Class")
  check(questText(win(), "Teaches Defensive Stance, Taunt and Sunder Armor"), "a class guide says what it teaches")
  click(win(), "Special")
  click(win(), "Cozy Sleeping Bag")
  check(questText(win(), "You get: " .. reward), "and so does its page")
end

function S.specialGuideLists()
  MOCK.race, MOCK.level = "Human", 20
  local sections = LevelingCodexQuests.ALLIANCE.sections
  for i = 1, 132 do
    local steps = {}
    for j = 1, (i == 132 and 108 or 1) do
      steps[j] = { type = "note", name = "Test step " .. j, text = "Test instructions " .. j,
        map = j % 2 == 0 and 1429 or 1432 }
    end
    sections[#sections + 1] = { id = "test-special-" .. i, title = "Test guide " .. i,
      zone = 1429, levels = { 1, 60 }, side = true, category = "special", steps = steps }
  end
  S.login()
  slash("quests")
  guidesView("Special")
  local Q = MOCK.ns.quests
  local before = Q.current()
  local U = MOCK.ns.ui
  local outer = win():GetWidth()
  check(U.canvasSize() >= 800, "Special uses the wide canvas")
  U.scrollTo(100000)
  local offset = U.scrollOffset()
  check(offset > 0, "the full guide library has a scroll range")
  click(win(), "Test guide 132")
  local back = findButton(win(), function(label) return label == "Back to guides" end)
  check(back and select(2, back:GetPoint()) ~= select(2, findButton(win(), function(label) return label == "Test step 108" end):GetPoint()),
    "Back to guides stays outside the scrolling step rows")
  back:Click()
  check(U.scrollOffset() == offset, "returning from a guide restores the library scroll position")
  click(win(), "Test guide 132")
  check(Q.current() == before, "browsing the guide leaves the current step alone")
  click(win(), "Test step 108")
  check(Q.current() == before and questText(win(), "Test instructions 108"), "selecting a library row previews it")
  click(win(), "Follow this guide")
  local overlay = questViewer()
  click(overlay, "Show guide steps")
  local list = overlay.guideList
  check(list and list:GetVerticalScrollRange() > 0, "the viewer scrolls through the followed guide")
  MOCK.fire(list, "OnMouseWheel", -1)
  check(list:GetVerticalScroll() > 0, "the viewer's wheel scrolls the list")
  list:SetVerticalScroll(list:GetVerticalScrollRange())
  click(overlay, "Test step 108")
  check(Q.current().step.name == "Test step 108" and Q.routeRow().step.name == "Test step 1",
    "selecting a viewer row opens it without advancing the route")
  click(overlay, "Back to current step")
  check(Q.current() == Q.routeRow() and list:GetVerticalScroll() == 0, "the viewer returns to the active step and scrolls to it")
  list:SetVerticalScroll(list:GetVerticalScrollRange())
  click(overlay, "Test step 108")
  click(overlay, "Hide guide steps")
  click(overlay, "Back to current step")
  check(Q.current() == Q.routeRow(), "the return control also works with the list closed")
  click(win(), "See current step")
  check(Q.current().step.name == "Test step 1", "the followed guide opens its current step")
  check(win():GetWidth() == outer, "the wider Special canvas keeps the shared window size")
end

-- World map: a dotted route line from you, through a step's way-in points, to the step.
function S.worldMapLine()
  local northshire
  for _, s in ipairs(LevelingCodexQuests.ALLIANCE.sections) do if s.id == "northshire" then northshire = s end end
  table.insert(northshire.steps, 1, { type = "goto", text = "Go down the tunnel to the cave.", map = 1429,
    x = 52, y = 47, path = { { 48, 43 }, { 50, 45 } } })
  MOCK.questX, MOCK.questY = 44, 41
  S.login()
  if MOCK.minimal then return end
  MOCK.worldMapID = 1429
  WorldMapFrame:Show()
  local pins = _G.LevelingCodexWorldMapPins
  local function dots()
    local list = {}
    for _, d in ipairs(pins.dots or {}) do if d:IsShown() then list[#list + 1] = d end end
    return list
  end
  local line = dots()
  check(#line > 5, "a dotted line runs on the world map (" .. #line .. " dots)")
  check(line[1].edge and line[1].edge:IsShown(), "each dot has a dark edge, so it reads on the parchment map")
  check(pins:GetFrameLevel() >= 2000 and pins.line:GetFrameLevel() >= 2000 and pins.current:GetFrameLevel() >= 2000,
    "the pins and the line draw at the map's own pin level, above its art (" .. pins:GetFrameLevel() .. ")")
  MOCK.chat = {}
  slash("debug")
  check(chatHas("world map line: %d+ dots from you to the step"), "debug says what the line drew")
  local far = 0
  for _, d in ipairs(line) do local _, _, _, x = d:GetPoint(); far = math.max(far, x) end
  check(far > 0.5 * 1002 and far <= 0.52 * 1002 + 1, "through the tunnel points to the cave (" .. far .. ")")
  MOCK.canvasScale = 2
  MOCK.advance(0.1)
  local farZoomed = 0
  for _, d in ipairs(dots()) do local _, _, _, x = d:GetPoint(); farZoomed = math.max(farZoomed, x) end
  check(math.abs(pins.line:GetScale() - 0.5) < 0.001 and farZoomed > 2 * 0.5 * 1002 and farZoomed <= 2 * 0.52 * 1002 + 2,
    "zoomed in, the line keeps its dot size and its spots (" .. farZoomed .. ")")
  MOCK.canvasScale = nil
  MOCK.advance(0.1)
  local _, _, _, x1 = line[1]:GetPoint()
  MOCK.questX = 46
  MOCK.advance(0.5)
  local _, _, _, x2 = dots()[1]:GetPoint()
  check(x2 > x1, "moving with the map open moves the line's start")
  MOCK.worldMapID = 1453
  WorldMapFrame:OnMapChanged()
  check(#dots() == 0, "a map you're not on has no line")
  MOCK.chat = {}
  slash("debug")
  check(chatHas("world map line: none, the map shows 1453 and you're on 1429"), "and debug says why")
  MOCK.worldMapID = 1429
  WorldMapFrame:OnMapChanged()
  slash("")
  click(win(), "Settings")
  click(win(), "Route line on the world map")
  check(LevelingCodexDB.noWorldMapLine and #dots() == 0, "Settings turns it off")
  click(win(), "Route line on the world map")
  check(#dots() > 0, "and on again")
end

-- The step window's completion bar: steps you're past out of the guide's steps, sliding to its value.
function S.stepProgress()
  S.login()
  local bar, frame = _G.LevelingCodexQuestBar, questViewer()
  check(bar and bar:IsShown() and questText(bar, "0%"), "a fresh guide starts at 0%")
  click(frame, "Next")
  click(frame, "Next")
  MOCK.advance(0.1)
  local mid = bar.fill:GetWidth()
  MOCK.advance(0.6)
  check(bar.fill:GetWidth() > mid and not questText(bar, "0%"), "skipped steps fill the bar, sliding")
  MOCK.fire(bar, "OnEnter")
  local l = GameTooltip._lines
  check(l[1] and l[1]:find(" steps done (", 1, true) and l[2] and l[2]:find(" quests turned in", 1, true)
    and l[3] == "Click to see the route.", "the tooltip counts steps, then turn-ins: " .. tostring(l[1]))
  MOCK.fire(bar, "OnLeave")
  local pct = MOCK.textUnder(bar):match("(%d+)%%")
  bar:Click()
  check(win() and win():IsShown() and findButton(win(), function(l) return l == "Area steps" end),
    "clicking opens the journey")
  click(win(), "Guides")
  check(pct and (questText(win(), "Current " .. pct .. "%") or (pct == "0" and questText(win(), "Current"))),
    "the guide list shows the bar's percentage: " .. tostring(pct))
  LevelingCodexDB.noStepBar = true
  MOCK.event("QUEST_LOG_UPDATE")
  check(not bar:IsShown(), "the bar can be turned off")
end

-- The step window: the step's icon before its title, a flash on a rising count, a glow on completion.
function S.stepPolish()
  -- The questProgress setup: Kobold Vermin (quest 7) in progress after the first Northshire quests.
  MOCK.questDone[783], MOCK.questDone[5261], MOCK.questDone[33] = true, true, true
  MOCK.questLog = { { questID = 7, objectives = { { text = "Kobold Vermin 4/10", numFulfilled = 4 } } } }
  S.login()
  local frame = questViewer()
  -- the kill's target in the portrait (QuestNPCData.lua: Kobold Vermin, 6), the small icon hidden
  check(frame.portrait:IsShown() and frame.portrait.creature == 6 and not frame.titleIcon:IsShown(),
    "a kill step shows its target before its title")
  local row
  for _, c in ipairs({ frame:GetChildren() }) do
    if c.count and c.count._text == "4/10" and c:IsShown() then row = c end
  end
  check(row and row.bar and row.bar:IsShown() and row.track:IsShown()
    and math.abs(row.bar:GetWidth() - 0.4 * row.track:GetWidth()) < 1, "a 4/10 goal fills 40% of its bar")
  local c = row.bar._color
  check(c and math.abs(c[1] - 0.95) < 0.01 and math.abs(c[2] - 0.45) < 0.01, "in the kill step's red")
  local function flashing()
    for g in pairs(MOCK.anims) do if g._owner and g._owner._isFlash and g:IsPlaying() then return true end end
    return false
  end
  check(not flashing(), "nothing flashes before progress")
  MOCK.questLog[1].objectives[1] = { text = "Kobold Vermin 5/10", numFulfilled = 5 }
  MOCK.event("QUEST_LOG_UPDATE")
  check(flashing(), "a rising count flashes its row")
  MOCK.questLog[1].objectives[1] = { text = "Kobold Vermin 10/10", numFulfilled = 10, finished = true }
  MOCK.questLog[1].isComplete = true
  MOCK.event("QUEST_LOG_UPDATE")
  check(frame.glowAnim and frame.glowAnim:IsPlaying(), "a step the game finished makes the window's edge glow")
  check(MOCK.sounds and #MOCK.sounds > 0, "and plays a sound")
end

-- The Quests tab: a fixed step card and button row, then Step, Route, Guides and Quest log sub-tabs.
function S.questTabViews()
  S.login(); slash("quests")
  for _, name in ipairs({ "Setup", "Previous step", "Next step", "Show on map", "Step", "Route", "Guides", "Dungeons", "Quest log", "Party" }) do
    check(findButton(win(), function(l) return l == name end), "the quest board has " .. name)
  end
  check(findButton(win(), function(l) return l == "Area steps" end), "Journey opens first with area drill-down")
  click(win(), "Step")
  check(findButton(win(), function(l) return l == "Resume active quest" end), "the selected step retains its tools")
  click(win(), "Guides")
  check(findButton(win(), function(l) return l == "Your level" end).codexOn, "Routes opens on Your level")
  click(win(), "All levels")
  local band = findButton(win(), function(l) return l:find("^LEVELS 30%-40") end)
  check(band, "level bands are selectable tiles")
  band:Click()
  check(questText(win(), "Levels 3") and findButton(win(), function(l) return l == "All level bands" end), "a band opens its guide grid")
  click(win(), "Dungeons")
  check(findButton(win(), function(l) return l == "Recommended" end), "Dungeons has pickup plan choices")
  questQueue("Ready to turn in")
  check(questText(win(), "Ready to turn in"), "quest log categories open focused queues")
  stepTool("Report this step")
end

-- A buy step that lists several items waits until the bags hold every one of them.
function S.questBuyItems()
  for _, section in ipairs(LevelingCodexQuests.ALLIANCE.sections) do
    if section.id == "northshire" then
      table.insert(section.steps, 1, { type = "buy", items = { { 2320, 1 }, { 3713, 2 } }, name = "Thread and spices",
        text = "Buy Fine Thread and two Soothing Spices.", map = 1429, x = 48, y = 43 })
    end
  end
  MOCK.bags[2320] = 1
  S.login()
  local frame = questViewer()
  check(questText(frame, "Buy - Thread and spices"), "a buy step with two items waits for both")
  check(questText(frame, "In your bags 0/2"), "it counts the item still missing")
  MOCK.bags[3713] = 2
  MOCK.event("BAG_UPDATE_DELAYED")
  check(not questText(frame, "Buy - Thread and spices"), "it ticks off once the bags hold every item")
end

-- A buy step stays behind you once a later step of its guide is done, even with empty bags
-- (the items were handed in before a logout).
function S.questBuyUsedUp()
  for _, section in ipairs(LevelingCodexQuests.ALLIANCE.sections) do
    if section.id == "northshire" then
      table.insert(section.steps, 1, { type = "buy", items = { { 3713, 2 } }, name = "Used up thread",
        text = "Buy Fine Thread.", map = 1429, x = 48, y = 43 })
    end
  end
  MOCK.questDone[783] = true
  MOCK.questDone[1218] = true -- the quest the spices were for, handed in
  S.login()
  check(not questText(questViewer(), "Buy - Used up thread"), "a buy step before a finished step doesn't come back")
end

-- A vendor errand for a quest's item stays until that quest is handed in: an unrelated later step done
-- long ago (here Northshire's 783) must not skip it (Soothing Spices, bought for quest 1218).
function S.questBuyNotSkipped()
  for _, section in ipairs(LevelingCodexQuests.ALLIANCE.sections) do
    if section.id == "northshire" then
      table.insert(section.steps, 1, { type = "buy", item = 3713, count = 3, name = "Spices errand",
        text = "Buy Soothing Spices.", map = 1429, x = 48, y = 43 })
    end
  end
  MOCK.questDone[783] = true
  S.login()
  check(questText(questViewer(), "Buy - Spices errand"), "an unrelated finished step doesn't skip a buy for a quest not handed in")
  MOCK.questDone[1218] = true
  S.login()
  check(not questText(questViewer(), "Buy - Spices errand"), "handing in the quest ends the errand")
end

-- Step types and gates: collect/buy by bag count, abandon, skipOn, profession, maxLevel, sticky goals.
function S.questStepTypes()
  local northshire
  for _, section in ipairs(LevelingCodexQuests.ALLIANCE.sections) do
    if section.id == "northshire" then northshire = section end
  end
  local added = {
    { type = "collect", item = 2589, count = 5, name = "Linen Cloth", text = "Collect five Linen Cloth.", map = 1429, x = 48, y = 43 },
    { type = "collect", item = "Glowing Stone", name = "Glowing Stone", text = "Keep an eye out for a Glowing Stone.", sticky = true },
    { type = "abandon", quest = 999, name = "Old Errand", text = "Abandon Old Errand to make room." },
    { type = "goto", text = "Head into Elwynn.", map = 1429, x = 60, y = 60, skipOn = 1429 },
    { type = "note", text = "Miners only.", profession = "MINING" },
    { type = "note", text = "Low levels only.", maxLevel = 3 },
    { type = "note", text = "While Old Errand is in your log.", ifOnQuest = 999 },
    { type = "note", text = "Once A Threat Within is done.", ifDone = 783 },
  }
  for i, step in ipairs(added) do table.insert(northshire.steps, i, step) end
  MOCK.bags[2589] = 2
  MOCK.questLog = { { questID = 999, title = "Old Errand" } }
  S.login()
  local frame = questViewer()
  check(questText(frame, "Collect - Linen Cloth") and questText(frame, "In your bags 2/5"), "a collect step counts your bags")
  MOCK.bags[2589] = 5
  MOCK.event("BAG_UPDATE_DELAYED")
  check(questText(frame, "Abandon - Old Errand"), "enough items finish the collect step; the sticky goal is passed over")
  check(questText(frame, "ON THE WAY") and questText(frame, "Collect - Glowing Stone 0/1"),
    "a passed sticky goal shows under the current step")
  MOCK.bags[2589] = 0
  MOCK.event("BAG_UPDATE_DELAYED")
  check(questText(frame, "Abandon - Old Errand"), "using the items later doesn't bring the collect step back")
  MOCK.questLog = {}
  MOCK.event("QUEST_REMOVED", 999)
  check(questText(frame, "Low levels only."), "abandoning finishes its step, skipOn passes a map you're on, "
    .. "a profession you don't have filters its step, and gated quest steps wait")
  MOCK.bags["Glowing Stone"] = 1
  MOCK.event("BAG_UPDATE_DELAYED")
  check(not questText(frame, "ON THE WAY"), "a finished sticky goal leaves the window")
  MOCK.level = 4
  MOCK.event("PLAYER_LEVEL_UP", 4)
  check(questText(frame, "Accept - A Threat Within"), "maxLevel skips a step once you're past it")
  MOCK.questDone[783], MOCK.questLog = true, {}
  MOCK.event("QUEST_TURNED_IN", 783)
  check(questText(frame, "Once A Threat Within is done."), "an ifDone step appears once its quest is turned in")
end

-- Steps with several spots: the arrow loops through them, or leads to the nearest one.
function S.questWaypoints()
  local northshire
  for _, section in ipairs(LevelingCodexQuests.ALLIANCE.sections) do
    if section.id == "northshire" then northshire = section end
  end
  table.insert(northshire.steps, 1, { type = "note", text = "Clear the wolves along the slope.", map = 1429,
    points = { { 48, 43 }, { 52, 47 }, { 44, 39 } } })
  table.insert(northshire.steps, 2, { type = "note", text = "Use the nearest mailbox.", map = 1429,
    points = { { 40, 40 }, { 70, 70 } }, nearest = true })
  MOCK.questX, MOCK.questY = 48, 43
  S.login()
  local frame, arrow = questViewer(), LevelingCodexQuestArrow
  MOCK.advance(0.5)
  check(questText(arrow, "(spot 2 of 3)"), "reaching a spot moves the arrow on to the next")
  check(math.abs(MOCK.userWaypoint.position.x - 0.52) < 0.0001, "the map pin follows the arrow's spot")
  MOCK.questX, MOCK.questY = 52, 47
  MOCK.advance(0.5)
  check(questText(arrow, "(spot 3 of 3)"), "the next spot follows")
  MOCK.questX, MOCK.questY = 44, 39
  MOCK.advance(0.5)
  check(questText(arrow, "(spot 1 of 3)"), "after the last spot the arrow loops")
  click(frame, "Next")
  MOCK.advance(0.5)
  check(questText(frame, "Use the nearest mailbox.") and questText(arrow, "(spot 1 of 2)"), "nearest picks the closest spot")
  MOCK.questX, MOCK.questY = 66, 66
  MOCK.advance(0.5)
  check(questText(arrow, "(spot 2 of 2)"), "nearest changes as you move")
end

-- Route tooltips say why a step was skipped; Show on map, Report this step, the step count setting,
-- the quest tracker, the arrival time and the flight timer.
function S.questWindowExtras()
  MOCK.race, MOCK.level, MOCK.questMap, MOCK.bind = "Skyborne", 18, 1433, "Goldshire"
  S.login()
  local frame = questViewer()
  check(questText(frame, "Flight path - Lakeshire, Redridge"), "Lakeshire starts at its flight path")
  click(frame, "Next")
  slash("quests")
  click(win(), "Route")
  if findButton(win(), function(l) return l == "Show all steps" end) then click(win(), "Show all steps") end
  local skipped = routeStep("Flight path - Lakeshire, Redridge")
  check(skipped and skipped.tipText:find("Skipped: you passed it with Next", 1, true), "the route list says why a step was skipped")
  click(win(), "Route"); click(win(), "Show on map")
  check(MOCK.openedMap == 1433, "Show on map opens the world map at the step")
  stepTool("Report this step")
  local copy = _G.LevelingCodexCopy
  local report = copy and copy:IsShown() and copy.edit:GetText() or ""
  check(report:find("Guide: lakeshire", 1, true) and report:find("Position: 1433", 1, true)
    and report:find("Hearthstone: Goldshire", 1, true), "the step report has the guide, position and hearth")
  copy:Hide()
  check(questText(frame, "UP NEXT"), "two steps ahead are listed by default")
  LevelingCodexDB.questPreview = 0
  MOCK.event("QUEST_LOG_UPDATE")
  check(not questText(frame, "UP NEXT"), "the step count setting can hide the steps ahead")
  LevelingCodexDB.questPreview = 2
end

-- The tracker follows the step's quest and lets go of a watch the Codex added.
function S.questTracker()
  MOCK.questDone[783], MOCK.questDone[5261], MOCK.questDone[33] = true, true, true
  MOCK.questLog = { { questID = 7, objectives = { { text = "Kobold Vermin 4/10", numFulfilled = 4 } } },
    { questID = 15, title = "Investigate Echo Ridge" } }
  MOCK.watches = { [15] = true }
  S.login()
  check(questText(questViewer(), "Kobold Vermin 4/10"), "login resumes the active objective")
  check(MOCK.watches[7], "the current step's quest is added to the tracker")
  LevelingCodexDB.noQuestWatch = true
  MOCK.event("QUEST_LOG_UPDATE")
  check(not MOCK.watches[7] and MOCK.watches[15], "the Codex takes off only a watch it added")
end

function S.questArrowTimes()
  MOCK.questX, MOCK.questY = 40, 40
  S.login()
  local arrow = LevelingCodexQuestArrow
  MOCK.advance(0.3)
  MOCK.questX, MOCK.questY = 40.4, 40.2
  MOCK.advance(0.3)
  MOCK.questX, MOCK.questY = 40.8, 40.4
  MOCK.advance(0.3)
  local caption = ""
  for _, r in ipairs({ arrow:GetRegions() }) do
    if r._text then caption = caption .. r._text end
  end
  check(caption:find(" yd %- %d+:%d%d"), "moving toward the step shows an arrival time: " .. caption)
  MOCK.taxiNodes = { { "Stormwind, Elwynn", "CURRENT" }, { "Lakeshire, Redridge", "REACHABLE" } }
  MOCK.event("TAXIMAP_OPENED")
  TakeTaxiNode(2)
  MOCK.onTaxi = true
  MOCK.advance(5)
  check(questText(arrow, "In flight to Lakeshire - 0:05"), "the flight timer counts up")
  MOCK.onTaxi = false
  MOCK.advance(0.5)
  MOCK.event("TAXIMAP_OPENED")
  TakeTaxiNode(2)
  MOCK.onTaxi = true
  MOCK.advance(2)
  check(questText(arrow, "left"), "a timed flight says how long is left the next time")
  MOCK.onTaxi = false
  MOCK.advance(0.5)
end

-- A new character gets the guide setup card: pace, dungeons and helpers, then Done.
function S.questSetup()
  S.login()
  local frame = questViewer()
  click(frame, "Set up the guide")
  check(questText(win(), "SET UP YOUR GUIDE"), "the step window opens the guide setup")
  local function seg(name) return findButton(win(), function(l) return l == name end) end
  check(seg("Fastest").codexOn and not seg("Every quest").codexOn, "a fresh setup lights Fastest")
  check(seg("Recommended") and seg("All") and seg("None"), "dungeons are three choices")
  local off, on = seg("Every quest"), seg("Fastest")
  check(off:GetAlpha() == 1 and off.plate and off.plate:IsShown(), "an unlit choice is a flat plate, not a dimmed button")
  if on.Left then
    check(off.Left:GetAlpha() == 0 and on.Left:GetAlpha() == 1 and not on.plate:IsShown(),
      "the panel button's art shows on the lit choice only")
  end
  local onLabel, offLabel = on.GetFontString and on:GetFontString(), off.GetFontString and off:GetFontString()
  if on.tick and onLabel and offLabel then
    local _, _, _, x = onLabel:GetPoint()
    local _, _, _, ox = offLabel:GetPoint()
    check(x and x >= 8 and ox == 0, "the lit label moves right of its tick; an unlit one stays centred")
  end
  click(win(), "None")
  check(seg("None").codexOn and not seg("Recommended").codexOn, "None lights once nothing is planned")
  click(win(), "Recommended")
  check(seg("Recommended").codexOn, "Recommended lights the recommended plan")
  click(win(), "All")
  check(seg("All").codexOn and LevelingCodexDB.questDungeons, "All plans every run")
  click(win(), "Recommended")
  check(seg("Recommended").codexOn and not LevelingCodexDB.questDungeons, "and back")
  LevelingCodexDB.questKeepGrey, LevelingCodexDB.questOptional = true, false
  slash("quests")
  check(not seg("Fastest").codexOn and not seg("Every quest").codexOn and questText(win(), "Custom: see Settings"),
    "a mixed pace lights neither and says so")
  click(win(), "Back to options"); click(win(), "Helpers")
  local accept = seg("Auto-accept")
  check(accept and accept.GetChecked and not accept:GetChecked(), "helpers are check boxes")
  click(win(), "Every quest")
  check(LevelingCodexDB.questKeepGrey and LevelingCodexDB.questOptional, "Every quest keeps grey and side quests")
  check(seg("Every quest").codexOn and not questText(win(), "Custom: see Settings"), "and lights")
  click(win(), "Auto-accept")
  check(LevelingCodexDB.questAutoAccept, "the setup turns helpers on")
  check(seg("Auto-accept"):GetChecked(), "and ticks the box")
  click(win(), "Fastest")
  check(not LevelingCodexDB.questKeepGrey and not LevelingCodexDB.questOptional, "Fastest drops them again")
  click(win(), "Back to options"); click(win(), "Map and step window")
  check(seg("Minimap"):GetChecked() and seg("World map"):GetChecked(), "both route lines start on")
  click(win(), "World map")
  check(LevelingCodexDB.noWorldMapLine and not seg("World map"):GetChecked(), "the setup turns the world map line off")
  click(win(), "Minimap")
  check(LevelingCodexDB.noMinimapLine, "and the minimap line")
  -- the party: every party sync option, with quest sharing on by default and the chat lines off
  click(win(), "Back to options"); click(win(), "Party play")
  check(seg("Party steps"):GetChecked() and seg("Share quests"):GetChecked() and seg("Ping together"):GetChecked(),
    "party sync, quest sharing and the together ping start on")
  check(not seg("Steps done"):GetChecked() and not seg("Quest items"):GetChecked() and not seg("Progress"):GetChecked()
    and not seg("Flights"):GetChecked(), "the party chat lines start off")
  click(win(), "Share quests")
  check(LevelingCodexDB.questShareParty == false and not seg("Share quests"):GetChecked(), "the setup turns quest sharing off")
  click(win(), "Share quests")
  check(LevelingCodexDB.questShareParty == true and seg("Share quests"):GetChecked(), "and back on")
  click(win(), "Party steps")
  click(win(), "Ping together")
  check(LevelingCodexDB.noPartySteps and LevelingCodexDB.noPartyPing, "party steps and the ping turn off")
  for _, name in ipairs({ "Steps done", "Quest items", "Progress", "Flights" }) do click(win(), name) end
  check(LevelingCodexDB.questAnnounceSteps and LevelingCodexDB.questAnnounceItems and LevelingCodexDB.questAnnounceProgress
    and LevelingCodexDB.questAnnounceFlights and seg("Flights"):GetChecked(), "the setup turns each party chat line on")
  LevelingCodexDB.questDungeons = false
  LevelingCodexDB.questDungeonPlan = { ["dungeon-deadmines"] = true }
  slash("quests")
  click(win(), "Back to options"); click(win(), "Your route")
  check(seg("Your picks (1)") and seg("Your picks (1)").codexOn, "a hand-made plan shows as your picks")
  click(win(), "Done")
  check(LevelingCodexDB.questSetupDone and not questText(win(), "SET UP YOUR GUIDE"), "Done closes the setup")
  local offer = findButton(frame, function(l) return l == "Set up the guide" end)
  check(not (offer and offer:IsShown()), "the step window stops offering the setup")
  click(win(), "Setup")
  check(questText(win(), "SET UP YOUR GUIDE"), "Guide setup opens it again")
end

-- Steps shown ahead (the setup card and Settings, 0-10): the list runs on into the next section.
function S.questPreviewAhead()
  MOCK.race, MOCK.level, MOCK.questMap, MOCK.bind = "Skyborne", 22, 1433, "Lakeshire"
  local order, seen = {}, {}
  for _, section in ipairs(LevelingCodexQuests.ALLIANCE.sections) do
    if section.id == "lakeshire" then
      for _, step in ipairs(section.steps) do
        if step.quest and not seen[step.quest] then seen[step.quest], order[#order + 1] = true, step.quest end
      end
    end
  end
  local last, before = order[#order], order[#order - 1]
  for _, id in ipairs(order) do
    if id ~= last and id ~= before then MOCK.questDone[id] = true end
  end
  MOCK.questLog = { { questID = before, isComplete = true }, { questID = last, isComplete = true } }
  S.login()
  slash("quests")
  stepTool("Resume active quest")
  local frame = questViewer()
  LevelingCodexDB.questPreview = 8
  MOCK.event("QUEST_LOG_UPDATE")
  local Q = MOCK.ns.quests
  local row, i = Q.current()
  local ahead = row and Q.upcoming(i, 8) or {}
  check(row and row.section.id == "lakeshire" and #ahead == 8 and ahead[1].section.id == "lakeshire"
    and ahead[8].section.id == "duskwood", "the test starts a few steps before the end of Lakeshire")
  for n, r in ipairs(ahead) do
    check(questText(frame, Q.label(r.step)), "8 steps ahead lists step " .. n .. ": " .. Q.label(r.step))
  end
  check(questText(frame, "Next section: Duskwood"), "the list names the next section where it starts")

  local function seg(name) return findButton(win(), function(l) return l == name end) end
  click(win(), "Setup"); click(win(), "Map and step window")
  check(not seg("2 steps").codexOn and questText(win(), "8 steps: see Settings"),
    "the setup card says when the count is one Settings set")
  click(win(), "10 steps")
  check(LevelingCodexDB.questPreview == 10 and seg("10 steps").codexOn, "the setup card can show 10 steps ahead")
  click(win(), "2 steps")
  check(LevelingCodexDB.questPreview == 2 and seg("2 steps").codexOn and not questText(frame, Q.label(ahead[8].step)),
    "and back to 2")
  click(win(), "Settings")
  click(win(), "Map and arrow")
  local function stepsButton(label)
    for _, b in ipairs(MOCK.buttons(win())) do
      if labelOf(b) == label and b.tipText and b.tipText:find("steps the step window lists", 1, true) then return b end
    end
    check(false, "Settings has a '" .. label .. "' button for the steps shown ahead", 2)
  end
  LevelingCodexDB.questPreview = 9
  stepsButton("+"):Click()
  check(LevelingCodexDB.questPreview == 10, "Settings goes up to 10 steps ahead")
  stepsButton("+"):Click()
  check(LevelingCodexDB.questPreview == 10, "Settings stops at 10 steps ahead")
  stepsButton("-"):Click()
  check(LevelingCodexDB.questPreview == 9, "Settings can show fewer steps ahead")
end

-- Hostile elites and rares near the current step are named until you outlevel them.
function S.questDanger()
  S.login()
  local frame = questViewer()
  MOCK.ns.questDanger[1429] = { { "Test Brute", 3, 4, "elite", "", spots = { 90, 90, 48.3, 43.1 } },
    { "Friendly Guard", 3, 4, "elite", "A", spots = { 48.2, 43 } } }
  MOCK.event("QUEST_LOG_UPDATE")
  check(questText(frame, "Watch out here: Elite Test Brute (3-4)."), "a hostile elite near the step is named")
  check(not questText(frame, "Friendly Guard"), "creatures friendly to you are left out")
  MOCK.level = 8
  MOCK.event("PLAYER_LEVEL_UP", 8)
  check(not questText(frame, "Watch out here"), "an elite you've outleveled is left out")
  MOCK.level = 1
  LevelingCodexDB.noDangerWarnings = true
  MOCK.event("PLAYER_LEVEL_UP", 1)
  check(not questText(frame, "Watch out here"), "the setting turns the warnings off")
end

-- Party distances count the steps your own route shows (not filtered, grey or cut) between your real
-- step and a member's: the first of yours at or past their position in the guide's data.
local function partySteps(theirPos)
  local Q = MOCK.ns.quests
  local steps = Q.rows()
  local mine, at = Q.routeRow()
  local function shown(r) return r.state ~= "filtered" and not r.grey and not r.cut end
  local n, i = 0, theirPos > mine.pos and at or at - 1
  while steps[i] and steps[i].section == mine.section
      and (theirPos > mine.pos and steps[i].pos < theirPos or theirPos < mine.pos and steps[i].pos >= theirPos) do
    if shown(steps[i]) then n = n + 1 end
    i = theirPos > mine.pos and i + 1 or i - 1
  end
  return math.max(1, n)
end

local function fromParty(name, text) MOCK.event("CHAT_MSG_ADDON", "LevCodex", text, "PARTY", name) end

-- Sharing a quest needs a click (QuestLogPushQuest is protected): the shown card naming that
-- quest, clicked like a player would.
local function shareCard(title)
  local toast = MOCK.ns.getToast and MOCK.ns.getToast()
  return toast and toast:IsShown() and questText(toast, "SHARE") and questText(toast, title) and toast or nil
end
local function clickShareCard(title)
  local toast = shareCard(title)
  check(toast, "a card offers to share " .. title)
  MOCK.inClick = true
  toast:GetScript("OnMouseUp")(toast, "LeftButton")
  MOCK.inClick = false
end

local function addonCount(pattern)
  local n = 0
  for _, m in ipairs(MOCK.addonSent or {}) do if m.text:find(pattern) then n = n + 1 end end
  return n
end

-- In a party: your step goes out by addon message, others' steps show in the step window, and the
-- opt-in quest sharing and flight announcements.
function S.questParty()
  MOCK.party = true
  S.login()
  local frame = questViewer()
  MOCK.event("GROUP_ROSTER_UPDATE")
  local last = MOCK.addonSent and MOCK.addonSent[#MOCK.addonSent]
  check(MOCK.addonPrefixes and MOCK.addonPrefixes.LevCodex and last and last.channel == "PARTY", "the Codex talks to the party by addon message")
  local pos
  for _, m in ipairs(MOCK.addonSent) do pos = tonumber(m.text:match("^S;northshire;(%d+);Accept %- A Threat Within$")) or pos end
  check(pos, "the current step is told to the party")
  MOCK.event("CHAT_MSG_ADDON", "LevCodex", "S;northshire;40;Turn in - Bounty on Garrick Padfoot", "PARTY", "Ann-Realm")
  check(questText(frame, "Ann: Turn in - Bounty on Garrick Padfoot " .. partySteps(40) .. " ahead"),
    "a party member's step shows with how far ahead they are")
  MOCK.event("CHAT_MSG_ADDON", "LevCodex", "S;westfall;3;Accept - Westfall Stew", "PARTY", "Bo")
  check(questText(frame, "Bo: Accept - Westfall Stew") and questText(frame, " ahead in Westfall"),
    "a member in a later leveling guide of your route counts the steps between you")
  MOCK.event("CHAT_MSG_ADDON", "LevCodex", "S;dungeon-deadmines;1;Enter - The Deadmines", "PARTY", "Bo")
  check(questText(frame, "Bo: Enter - The Deadmines The Deadmines"), "a member in a side guide shows that guide")
  MOCK.questLog = { { questID = 783 } }
  MOCK.event("QUEST_ACCEPTED", 1, 783)
  MOCK.advance(0.6)
  check(not MOCK.pushed, "the offer waits a moment, so a member who takes it at the same time isn't offered it")
  MOCK.advance(2)
  check(not MOCK.pushed, "never shared from a timer: the game blocks it")
  clickShareCard("A Threat Within")
  check(MOCK.pushed == 783, "a guide quest you accept is offered to the party on a click (on by default)")
  LevelingCodexDB.questShareParty = false
  MOCK.pushed = nil
  MOCK.questLog = { { questID = 783 }, { questID = 7 } }
  MOCK.event("QUEST_ACCEPTED", 2, 7)
  MOCK.advance(2.6)
  check(not MOCK.pushed, "turned off, quest sharing stays off")
  LevelingCodexDB.questAnnounceFlights = true
  MOCK.taxiNodes = { { "Stormwind, Elwynn", "CURRENT" }, { "Lakeshire, Redridge", "REACHABLE" } }
  TakeTaxiNode(2)
  local said = MOCK.said and MOCK.said[#MOCK.said]
  check(said and said.text == "{rt6} Codex: Flying to: Lakeshire." and said.channel == "PARTY", "the flight is said in party chat")
  MOCK.party = false
  MOCK.event("GROUP_ROSTER_UPDATE")
  check(not questText(frame, "Ann:"), "leaving the party clears the party's steps")
end

-- Party sync: one row per party member in the step window, with their level and where they are
-- against you (same step with their goal, N behind, N ahead, another guide, no step shared), and a
-- heading that says when everyone is on your step. Distances count the steps your own route shows
-- (questPartyCatchUp checks Back). The roster decides who shows.
function S.questPartySync()
  MOCK.party = true
  MOCK.partyMembers = { { name = "Ann", level = 5, class = "MAGE" }, { name = "Bo", realm = "Elsewhere", level = 4, class = "WARRIOR" } }
  S.login()
  local frame = questViewer()
  MOCK.event("GROUP_ROSTER_UPDATE")
  local function myPos()
    local pos
    for _, m in ipairs(MOCK.addonSent) do pos = tonumber(m.text:match("^S;northshire;(%d+);")) or pos end
    return pos
  end
  local pos = myPos()
  check(pos, "your step goes out")
  local goal
  for _, m in ipairs(MOCK.addonSent) do if m.text:find("^G;") then goal = m.text end end
  check(goal == "G;", "your goal goes out with it (none on an accept step)")
  check(questText(frame, "Ann (5) no step shared") and questText(frame, "Bo (4) no step shared"),
    "party members who haven't shared a step show with their level")
  fromParty("Ann-Realm", "S;northshire;" .. pos .. ";Accept - A Threat Within")
  fromParty("Ann-Realm", "G;Kobold Vermin slain: 3/10")
  check(questText(frame, "Ann (5): Kobold Vermin slain: 3/10 same step"), "a member on your step shows their goal")
  check(questText(frame, "PARTY") and not questText(frame, "ALL ON THIS STEP"), "not everyone is on your step yet")
  fromParty("Bo-Elsewhere", "S;northshire;" .. pos .. ";Accept - A Threat Within")
  check(questText(frame, "PARTY - ALL ON THIS STEP"), "the heading says when everyone is on your step")
  -- a step of another class (in the guide's data, not in your route) counts from the next one you have
  local Q = MOCK.ns.quests
  local steps = Q.rows()
  local mine, at = Q.routeRow()
  local gap
  for k = at, #steps - 1 do
    if steps[k + 1].section ~= mine.section then break end
    if steps[k + 1].pos > steps[k].pos + 1 then gap = k; break end
  end
  check(gap, "Northshire has another class's step after yours")
  local theirs = steps[gap].pos + 1
  fromParty("Ann-Realm", "S;northshire;" .. theirs .. ";Accept - Another class's quest")
  check(questText(frame, "Ann (5): Accept - Another class's quest " .. partySteps(theirs) .. " ahead"),
    "a member on a step your route doesn't have counts from the next one you do")
  local past = steps[gap + 1].pos
  check(partySteps(past) < past - pos, "past it, the guide's data has more steps than your route shows")
  fromParty("Ann-Realm", "S;northshire;" .. past .. ";Turn in - Something")
  check(questText(frame, "Ann (5): Turn in - Something " .. partySteps(past) .. " ahead"),
    "a member ahead of you, counted in the steps your route shows")
  check(not questText(frame, "ALL ON THIS STEP"), "the heading follows")
  click(frame, "Next")
  click(frame, "Next")
  MOCK.advance(2.5)
  local now = myPos()
  check(now and now > pos, "your new step goes out after Next")
  check(questText(frame, "Bo (4): Accept - A Threat Within " .. partySteps(pos) .. " behind"), "a member behind you")
  fromParty("Bo-Elsewhere", "S;westfall;3;Accept - Westfall Stew")
  check(questText(frame, "Bo (4): Accept - Westfall Stew") and questText(frame, " ahead in Westfall"),
    "a member in a later leveling guide counts across the guides between you")
  MOCK.partyMembers = { MOCK.partyMembers[1] }
  MOCK.event("GROUP_ROSTER_UPDATE")
  check(questText(frame, "Ann (5)") and not questText(frame, "Bo (4)"), "a member who left the party is gone")
  MOCK.raid = true
  MOCK.event("GROUP_ROSTER_UPDATE")
  check(not questText(frame, "Ann (5)"), "nothing in a raid")
end

-- Keeping in touch: your step goes out again every minute; a member whose Codex goes quiet for
-- 3 minutes drops out (an older Codex, which sends no goals or heartbeat, keeps its step 15 minutes);
-- offline and dead members are marked; the party is asked for its steps only when someone new joins.
function S.questPartyHeartbeat()
  MOCK.party = true
  MOCK.partyMembers = { { name = "Ann", level = 5 }, { name = "Bo", level = 4 } }
  S.login()
  local frame = questViewer()
  MOCK.event("GROUP_ROSTER_UPDATE")
  check(addonCount("^HELLO$") == 1, "joining asks the party for their steps")
  MOCK.event("GROUP_ROSTER_UPDATE")
  check(addonCount("^HELLO$") == 1, "a roster update with the same people asks nothing")
  local pos = MOCK.ns.quests.routeRow().pos
  fromParty("Ann", "S;northshire;" .. pos .. ";Accept - A Threat Within")
  fromParty("Ann", "G;")
  fromParty("Bo", "S;northshire;" .. pos .. ";Accept - A Threat Within")
  local before = addonCount("^S;")
  MOCK.advance(65, 0.5)
  check(addonCount("^S;") > before, "your step goes out again every minute")
  check(questText(frame, "Ann (5): Accept - A Threat Within same step"), "Ann still shows a minute later")
  MOCK.advance(130, 0.5)
  check(questText(frame, "Ann (5) no step shared"), "a Codex that goes quiet for 3 minutes drops out")
  check(questText(frame, "Bo (4): Accept - A Threat Within same step"), "an older Codex keeps its step for 15 minutes")
  MOCK.partyMembers[2].offline = true
  MOCK.event("GROUP_ROSTER_UPDATE")
  check(questText(frame, "Bo (4): Accept - A Threat Within offline"), "an offline member is marked")
  MOCK.partyMembers[2].offline, MOCK.partyMembers[2].dead = false, true
  MOCK.advance(5.5, 0.5)
  check(questText(frame, "Bo (4): Accept - A Threat Within same step (dead)"), "and a dead one, within 5 s")
  check(addonCount("^HELLO$") == 1, "nobody new yet")
  table.insert(MOCK.partyMembers, { name = "Cy", level = 6 })
  MOCK.event("GROUP_ROSTER_UPDATE")
  check(addonCount("^HELLO$") == 2, "someone new joining asks again")
  MOCK.chat = {}
  slash("debug")
  check(chatHas("party member Bo: older Codex"), "debug lists each member")
end

-- Quests > Party: each member with their guide, step, live goal and when you last heard from them;
-- Follow <name>'s guide when they're in another guide; the quests they have that you don't (Ask to
-- share) and the reverse (Share); the party switches.
function S.questPartyTab()
  MOCK.party = true
  MOCK.partyMembers = { { name = "Ann", level = 5, class = "MAGE" }, { name = "Bo", level = 4, class = "WARRIOR" } }
  MOCK.questLog = { { questID = 783, title = "A Threat Within" } }
  S.login()
  MOCK.event("GROUP_ROSTER_UPDATE")
  fromParty("Ann", "S;westfall;3;Accept - Westfall Stew")
  fromParty("Ann", "G;")
  fromParty("Ann", "L;7,33,783")
  slash("quests")
  click(win(), "Party")
  check(findButton(win(), function(l) return l == "Party member: Ann" end) and findButton(win(), function(l) return l == "Party member: Bo" end), "the Party board has one panel per member")
  click(win(), "Party member: Bo")
  check(questText(win(), "Bo (4) Warrior") and questText(win(), "Bo needs the Quest Codex to share a step"), "a member without the Codex has a detail panel")
  click(win(), "Back to party"); click(win(), "Party member: Ann")
  check(questText(win(), "Ann (5) Mage"), "the member detail shows level and class")
  check(questText(win(), "Westfall: Accept - Westfall Stew"), "with their guide and step")
  check(questText(win(), "heard just now"), "and when you last heard from them")
  check(questText(win(), "Ann has, you don't (2)"), "the quests Ann has that you don't")
  click(win(), "Ask Ann to share Wolves Across the Border")
  check(addonCount("^R;33;Ann$") == 1, "asking sends Ann's Codex a share request")
  check(not questText(win(), "You have, Ann doesn't"), "Ann has everything you have")
  fromParty("Ann", "L;7,33")
  check(questText(win(), "You have, Ann doesn't (1)"), "the reverse")
  click(win(), "Share A Threat Within")
  check(MOCK.pushed == 783, "Share offers your quest to the party")
  click(win(), "Follow Ann's guide")
  check(MOCK.ns.quests.current().section.id == "westfall", "following switches your guide to Ann's")
  click(win(), "Party")
  check(not findButton(win(), function(l) return l == "Follow Ann's guide" end), "no Follow once you're in the same guide")
  click(win(), "Party settings"); click(win(), "Quest items")
  check(LevelingCodexDB.questAnnounceItems, "the party switches are in the tab too")
  MOCK.party = false
  MOCK.event("GROUP_ROSTER_UPDATE")
  click(win(), "Party")
  check(questText(win(), "You're not in a party"), "out of a party the tab says so")
end

-- Share requests: a member's Ask to share offers them your quest (once per 10 s); one the game won't
-- share says so to them; auto-share waits 2.5 s and leaves out a quest every member already has.
function S.questPartyShare()
  MOCK.party = true
  MOCK.partyMembers = { { name = "Ann", level = 5 } }
  MOCK.questLog = { { questID = 783, title = "A Threat Within" } }
  S.login()
  MOCK.event("GROUP_ROSTER_UPDATE")
  check(addonCount("^L;783$") >= 1, "your quest log goes out")
  fromParty("Ann", "R;783;Tester")
  check(not MOCK.pushed and chatHas("Ann asks for A Threat Within"), "a share request from a party member")
  clickShareCard("A Threat Within")
  check(MOCK.pushed == 783, "shared on a click")
  MOCK.pushed = nil
  MOCK.chat = {}
  fromParty("Ann", "R;783;Tester")
  check(not chatHas("asks for"), "once per 10 s")
  MOCK.advance(11)
  fromParty("Ann", "R;783;Someone")
  check(not chatHas("asks for"), "a request for someone else")
  MOCK.notPushable = { [783] = true }
  fromParty("Ann", "R;783;Tester")
  check(not MOCK.pushed and addonCount("^N;783;Ann$") == 1, "a quest the game won't share says so")
  fromParty("Ann", "N;33;Tester")
  check(chatHas("Ann can't share Wolves Across the Border"), "and the asker hears it")
  MOCK.notPushable = nil
  LevelingCodexDB.questShareParty = true
  fromParty("Ann", "S;northshire;1;Accept - A Threat Within")
  fromParty("Ann", "G;")
  fromParty("Ann", "L;33,783")
  table.insert(MOCK.questLog, { questID = 33, title = "Wolves Across the Border" })
  MOCK.event("QUEST_ACCEPTED", 2, 33)
  MOCK.advance(2.6)
  check(not shareCard("Wolves Across the Border"), "auto-share leaves out a quest every member already has")
  table.insert(MOCK.questLog, { questID = 7, title = "Kobold Camp Cleanup" })
  MOCK.event("QUEST_ACCEPTED", 3, 7)
  MOCK.advance(2.6)
  clickShareCard("Kobold Camp Cleanup")
  check(MOCK.pushed == 7, "and offers one a member lacks")
end

-- Party chat announcements (Settings > Party, each off by default, said as "Codex: ..."): quest
-- items you pick up (each new count; a route item that starts a quest) and quest progress (an
-- objective finished, a quest ready to turn in). Nothing for what's in your log at login, at most a
-- line a second (a newer count of the same item replaces a waiting one), nothing in a raid, and
-- what quest tracker already says in party chat is left to it.
function S.questPartyChat()
  MOCK.party = true
  local function goal(text, kind, have, need)
    return { text = text .. ": " .. have .. "/" .. need, type = kind, numFulfilled = have, numRequired = need,
      finished = have >= need }
  end
  local meat = goal("Tough Wolf Meat", "item", 2, 8)
  local vermin, worker = goal("Kobold Vermin slain", "monster", 9, 10), goal("Kobold Worker slain", "monster", 0, 10)
  MOCK.questLog = { { questID = 33, title = "Wolves Across the Border", objectives = { meat } },
    { questID = 7, title = "Kobold Camp Cleanup", objectives = { vermin, worker } } }
  S.login()
  MOCK.advance(5) -- the quest log can fill in over the first seconds: nothing is said for it
  MOCK.event("GROUP_ROSTER_UPDATE")
  local function hints()
    local n = 0
    for _, line in ipairs(MOCK.chat) do if line:find("Settings > Party", 1, true) then n = n + 1 end end
    return n
  end
  check(hints() == 1, "joining a party says once where the chat announcements are")
  MOCK.event("GROUP_ROSTER_UPDATE")
  check(hints() == 1, "only once a session")
  local function set(obj, have)
    obj.numFulfilled, obj.finished = have, have >= obj.numRequired
    obj.text = obj.text:gsub("%d+/", have .. "/")
    MOCK.event("QUEST_LOG_UPDATE")
  end
  local function said(text)
    local n = 0
    for _, m in ipairs(MOCK.said or {}) do if m.channel == "PARTY" and m.text == text then n = n + 1 end end
    return n
  end
  set(meat, 3)
  check(not MOCK.said, "announcements are off by default")
  slash("quests")
  click(win(), "Settings")
  click(win(), "Say quest items I pick up")
  click(win(), "Say quest progress in party chat")
  check(LevelingCodexDB.questAnnounceItems and LevelingCodexDB.questAnnounceProgress, "Settings turns them on")
  check(not MOCK.said, "nothing for what was already in your log")
  set(meat, 4)
  check(said("{rt6} Codex: Loot: Tough Wolf Meat: 4/8 - [Wolves Across the Border]") == 1, "a quest item you pick up is said in party chat")
  set(meat, 5)
  set(meat, 6)
  check(#MOCK.said == 1, "a line a second at most")
  MOCK.advance(1.1)
  check(#MOCK.said == 2 and said("{rt6} Codex: Loot: Tough Wolf Meat: 6/8 - [Wolves Across the Border]") == 1,
    "a newer count replaces the waiting one")
  set(worker, 5)
  MOCK.advance(1.1)
  check(#MOCK.said == 2, "kills are said when the objective is finished, not each one")
  set(vermin, 10)
  MOCK.advance(1.1)
  check(said("{rt6} Codex: Objective complete: Kobold Vermin slain: 10/10 - [Kobold Camp Cleanup]") == 1, "a finished objective")
  set(worker, 10)
  MOCK.advance(1.1)
  check(said("{rt6} Codex: Ready to turn in: [Kobold Camp Cleanup]") == 1
    and said("{rt6} Codex: Objective complete: Kobold Worker slain: 10/10 - [Kobold Camp Cleanup]") == 0, "the last objective says the quest is ready instead")
  MOCK.bagItems = { { id = 1307, name = "Gold Pickup Schedule", level = 1, quality = 1 } }
  MOCK.bags[1307] = 1
  MOCK.event("BAG_UPDATE_DELAYED")
  MOCK.advance(1.1)
  check(said("{rt6} Codex: Found quest item: [Gold Pickup Schedule] - starts [The Collector]") == 1, "a route item that starts a quest")
  -- quest tracker says finished objectives and quest-starting items itself: the Codex leaves those to it.
  MOCK.makeQuestProvider({ announce = { channel = "party", objectives = true, items = true } })
  MOCK.bags[1307] = 0
  MOCK.event("BAG_UPDATE_DELAYED")
  MOCK.bags[1307] = 1
  MOCK.event("BAG_UPDATE_DELAYED")
  local bandana, thug = goal("Red Burlap Bandana", "item", 5, 12), goal("Defias Thug slain", "monster", 9, 10)
  table.insert(MOCK.questLog, { questID = 18, title = "Brotherhood of Thieves", objectives = { bandana, thug } })
  MOCK.event("QUEST_LOG_UPDATE")
  set(thug, 10)
  MOCK.advance(1.1)
  set(bandana, 6)
  MOCK.advance(1.1)
  check(said("{rt6} Codex: Found quest item: [Gold Pickup Schedule] - starts [The Collector]") == 1
    and said("{rt6} Codex: Objective complete: Defias Thug slain: 10/10 - [Brotherhood of Thieves]") == 0, "what quest tracker says is left to it")
  check(said("{rt6} Codex: Loot: Red Burlap Bandana: 6/12 - [Brotherhood of Thieves]") == 1, "item counts still go out")
  click(win(), "Settings")
  check(questText(win(), "avoids repeating them"), "Settings explains duplicate announcement suppression")
  MOCK.raid = true
  set(bandana, 7)
  MOCK.advance(1.1)
  check(said("{rt6} Codex: Loot: Red Burlap Bandana: 7/12 - [Brotherhood of Thieves]") == 0, "nothing in a raid")
end

-- Settings > Say steps I finish in party chat: a step the game finished (not Next or Back) goes out
-- as "Codex: Done - <step>".
function S.questPartyChatSteps()
  MOCK.party = true
  S.login()
  MOCK.advance(5)
  LevelingCodexDB.questAnnounceSteps = true
  local frame = questViewer()
  MOCK.event("GROUP_ROSTER_UPDATE")
  check(not chatHas("Settings > Party"), "no hint once an announcement is on")
  MOCK.questLog = { { questID = 783, title = "A Threat Within" } }
  MOCK.event("QUEST_ACCEPTED", 1, 783)
  MOCK.event("QUEST_LOG_UPDATE")
  local last = MOCK.said and MOCK.said[#MOCK.said]
  check(last and last.text == "{rt6} Codex: Accepted: [A Threat Within]" and last.channel == "PARTY", "a step the game finished is said")
  MOCK.advance(1.1)
  MOCK.questLog = {}
  MOCK.questDone[783] = true
  MOCK.event("QUEST_TURNED_IN", 783, 100, 0)
  MOCK.event("QUEST_LOG_UPDATE")
  last = MOCK.said[#MOCK.said]
  check(last.text == "{rt6} Codex: Turned in: [A Threat Within]", "and the next one")
  local n = #MOCK.said
  MOCK.advance(1.1)
  click(frame, "Next")
  MOCK.advance(1.1)
  check(#MOCK.said == n, "Next isn't a finished step")
end

function S.questPartyPolishedChat()
  MOCK.party = true
  MOCK.questLinks = { [783] = "|cffffff00|Hquest:783:1|h[A Threat Within]|h|r" }
  S.login()
  MOCK.advance(5)
  LevelingCodexDB.questAnnounceSteps = true
  MOCK.questLog = { { questID = 783, title = "A Threat Within" } }
  MOCK.event("QUEST_ACCEPTED", 1, 783)
  local line = MOCK.said and MOCK.said[#MOCK.said]
  check(line and line.text:find("{rt6} Codex: Accepted:", 1, true), "accepted quests have a recognizable marker and status")
  check(line.text:find("|Hquest:783:1|h[A Threat Within]|h", 1, true), "party announcements preserve the native clickable quest link")
  check(not line.text:find("|T", 1, true), "party transport contains no custom texture escapes")
  local filter = MOCK.chatFilters and MOCK.chatFilters.CHAT_MSG_PARTY
  check(filter, "party chat has a local visual filter")
  local blocked, display, author, language = filter(nil, "CHAT_MSG_PARTY", line.text, "Ann", "enUS")
  check(blocked == false and author == "Ann" and language == "enUS", "visual formatting preserves the chat sender and metadata")
  check(display:find("|T", 1, true) and display:find("|cff", 1, true), "Codex clients render a badge and colored status")
  check(display:find("|TInterface\\GossipFrame\\AvailableQuestIcon:14:14|t", 1, true),
    "status icons retain their full Blizzard texture path")
  check(display:find("|Hquest:783:1|h[A Threat Within]|h", 1, true), "visual filter preserves quest links")
  check(filter(nil, "CHAT_MSG_PARTY", "A normal party message", "Ann") == nil, "other party messages are untouched")
  MOCK.advance(1.1)
  MOCK.questLinks[783], MOCK.questLog, MOCK.questDone[783] = nil, {}, true
  MOCK.event("QUEST_TURNED_IN", 783)
  local turnedIn = MOCK.said[#MOCK.said].text
  check(turnedIn:find("Turned in:", 1, true) and turnedIn:find("|Hquest:783:1|h", 1, true),
    "turn-in announcements retain the known native link after the quest leaves the log")
  local _, finished = filter(nil, "CHAT_MSG_PARTY", turnedIn, "Ann")
  check(finished:find("ReadyCheck-Ready", 1, true), "turned-in quests use a completion check rather than a ready question mark")
end

function S.questPartyAnnouncementPreview()
  S.login()
  slash("")
  click(win(), "Settings")
  local before = #MOCK.chat
  click(win(), "Preview quest announcements")
  check(not MOCK.said, "preview never sends a party message")
  check(#MOCK.chat >= before + 5, "preview shows several announcement states privately")
  check(chatHas("|T"), "private previews use the same graphical presentation")
  slash("quests")
  click(win(), "Party")
  click(win(), "Preview quest announcements")
  check(not MOCK.said, "Party tab preview is also private while solo")
end

function S.questPartyAnnouncementBudget()
  MOCK.party = true
  MOCK.questLinks = { [783] = "|cffffff00|Hquest:783:1" .. string.rep(":0", 150)
    .. "|h[" .. string.rep("Long quest title ", 30) .. "]|h|r" }
  S.login()
  MOCK.advance(5)
  LevelingCodexDB.questAnnounceSteps = true
  MOCK.questLog = { { questID = 783, title = string.rep("Long quest title ", 30) } }
  MOCK.event("QUEST_ACCEPTED", 1, 783)
  local line = MOCK.said and MOCK.said[#MOCK.said]
  check(line and #line.text <= 255, "long announcements fit the chat byte limit")
  check(line.text:find("{rt6} Codex: Accepted:", 1, true), "long messages retain their status and marker")
  if line.text:find("|H", 1, true) then
    check(line.text:match("|Hquest:[^|]+|h%b[]|h"), "length limiting never cuts a native link in half")
  end
end

function S.questPartyProviderAnnounce()
  MOCK.party = true
  MOCK.makeQuestProvider({ announce = { channel = "party", objectives = true, items = true } })
  Questie.db.profile.questAnnounceAccepted = true
  Questie.db.profile.questAnnounceCompleted = true
  S.login()
  MOCK.advance(5)
  LevelingCodexDB.questAnnounceSteps = true
  MOCK.questLog = { { questID = 783, title = "A Threat Within" } }
  MOCK.event("QUEST_ACCEPTED", 1, 783)
  check(not MOCK.said, "quest tracker handles its enabled accepted-quest announcement")
  MOCK.advance(1.1)
  MOCK.questLog, MOCK.questDone[783] = {}, true
  MOCK.event("QUEST_TURNED_IN", 783)
  check(not MOCK.said, "quest tracker handles its enabled quest turn-in announcement")
end

-- Trips through flight masters (QuestTravel.lua): the arrow leads to a flight master when flying
-- is quicker, the flight map marks the flight (travel automation takes it), a flight path you
-- don't have close to the way is learned on the way, and Quests > Nearest flight master.
local function redridgeBrutes(x, y)
  MOCK.race, MOCK.level, MOCK.questMap, MOCK.questX, MOCK.questY = "Skyborne", 19, 1433, 32.5, 31.5
  for _, section in ipairs(LevelingCodexQuests.ALLIANCE.sections) do
    if section.id == "lakeshire" then
      for _, step in ipairs(section.steps) do
        if step.quest == 124 then break end
        if step.type == "accept" then MOCK.questDone[step.quest] = true end
      end
    end
  end
  MOCK.questLog = { { questID = 124, objectives = { { text = "Redridge Brutes 4/10" } } } }
  S.login()
  slash("quests")
  stepTool("Resume active quest")
  check(questText(questViewer(), "Redridge Brutes 4/10"), "following the Redridge objective")
  MOCK.questX, MOCK.questY = x or 32.5, y or 31.5
  MOCK.advance(0.3)
end

-- Party sync sends your step's live goal ("G;Redridge Brutes 4/10") with your step, and a new count
-- within 2 s. With every announcement on, a kill step whose quest is just ready says "ready to turn
-- in" once, not "Done" as well.
function S.questPartyGoal()
  MOCK.party = true
  redridgeBrutes()
  MOCK.advance(5)
  MOCK.event("GROUP_ROSTER_UPDATE")
  local function sent(text)
    for _, m in ipairs(MOCK.addonSent or {}) do if m.text == text then return true end end
    return false
  end
  check(sent("G;Redridge Brutes 4/10"), "your step's goal goes out to the party")
  LevelingCodexDB.questAnnounceSteps, LevelingCodexDB.questAnnounceItems = true, true
  LevelingCodexDB.questAnnounceProgress = true
  MOCK.questLog[1].objectives[1].text = "Redridge Brutes 5/10"
  MOCK.event("QUEST_LOG_UPDATE")
  check(not sent("G;Redridge Brutes 5/10"), "at most every 2 s")
  MOCK.advance(2.1)
  check(sent("G;Redridge Brutes 5/10"), "a new count goes out once the 2 s are up")
  check(not MOCK.said, "a kill that doesn't finish the objective isn't said")
  MOCK.questLog[1].objectives[1] = { text = "Redridge Brutes 10/10", finished = true }
  MOCK.event("QUEST_LOG_UPDATE")
  MOCK.advance(1.1)
  local lines = {}
  for _, m in ipairs(MOCK.said or {}) do lines[#lines + 1] = m.text end
  check(#lines == 1 and lines[1] == "{rt6} Codex: Ready to turn in: [A Baying of Gnolls]",
    "one line for the finished kill step: " .. table.concat(lines, " | "))
end

-- Catch-up cues: a note when a member is 3 or more steps behind you, a ping when the last member
-- reaches your step (Settings: Ping when the party is together on my step, at most every 20 s; a
-- soft chime on the Sound Effects channel by default, Settings > Ping sound picks another and plays
-- it), and the compact step window's one-line party summary.
function S.questPartyCatchUp()
  MOCK.party = true
  MOCK.partyMembers = { { name = "Ann", level = 19 }, { name = "Bo", level = 18 } }
  redridgeBrutes()
  local frame = questViewer()
  MOCK.event("GROUP_ROSTER_UPDATE")
  MOCK.advance(6)
  MOCK.sounds = {}
  local function pings(id)
    local n = 0
    for _, s in ipairs(MOCK.sounds) do if s.id == (id or 18019) and s.channel == "SFX" then n = n + 1 end end
    return n
  end
  local Q = MOCK.ns.quests
  local steps = Q.rows()
  local mine, at = Q.routeRow()
  local here, section = mine.pos, mine.section.id
  -- a place four of your steps back
  local n, i = 0, at
  while n < 4 do
    i = i - 1
    local r = steps[i]
    if r.state ~= "filtered" and not r.grey and not r.cut then n = n + 1 end
  end
  check(steps[i].section == mine.section, "the Redridge step has four steps before it")
  local back = steps[i].pos
  local function to(name, p)
    fromParty(name, "S;" .. section .. ";" .. p .. ";Somewhere")
    fromParty(name, "G;")
  end
  to("Ann", here)
  check(pings() == 0, "one member on your step isn't the whole party")
  to("Bo", back)
  check(questText(frame, "Bo is " .. partySteps(back) .. " steps behind you."), "a member 3+ steps behind is named")
  check(pings() == 0, "no ping while someone is behind")
  to("Bo", here)
  check(pings() == 1 and not questText(frame, "steps behind you"),
    "the last member reaching your step pings: a soft chime your Sound Effects volume sets")
  check(pings(8960) == 0, "not the ready-check sound")
  LevelingCodexDB.questCompact = true
  MOCK.ns.questRefresh()
  check(questText(frame, "Party: all on this step"), "the compact window's party line")
  LevelingCodexDB.questCompact = false
  to("Bo", back)
  to("Bo", here)
  check(pings() == 1, "at most a ping every 20 s")
  to("Bo", back)
  MOCK.advance(21)
  to("Bo", here)
  check(pings() == 2, "and again after that")
  to("Bo", back)
  MOCK.advance(21)
  LevelingCodexDB.noPartyPing = true
  to("Bo", here)
  check(pings() == 2, "the ping can be turned off")
  -- Back shows the step before (done), but the party keeps hearing where you really are
  local function lastStep()
    local text
    for _, m in ipairs(MOCK.addonSent) do if m.text:find("^S;") then text = m.text end end
    return text and tonumber(text:match("^S;[^;]*;(%d+);"))
  end
  click(frame, "Back")
  MOCK.advance(2.5)
  check(Q.current() ~= Q.routeRow(), "Back shows an earlier step")
  check(lastStep() == here, "going Back to look doesn't tell the party you're behind")
  check(questText(frame, "Ann (19): Somewhere same step"), "and the rows still measure from your real step")
  -- Settings > Ping sound: picking one plays it, and the next ping uses it
  slash("quests")
  click(win(), "Settings")
  local count = #MOCK.sounds
  click(win(), "Party invite")
  check(LevelingCodexDB.partyPingSound == 2 and #MOCK.sounds == count + 1 and pings(880) == 1,
    "picking a ping sound plays it so you can hear it")
  LevelingCodexDB.noPartyPing = false
  to("Bo", back)
  MOCK.advance(21)
  to("Bo", here)
  check(pings(880) == 2, "the next ping uses it")
end

-- Playing together: on your step, who you're waiting for once your quest is ready and who hasn't
-- got its quest; the heading once every one of you is ready to turn in; a member in the next zone
-- counted in steps; Show <name>'s step and Call the party to my step (a card for the others); the
-- party leader; names with accents keep their letters and still match share requests; the elite
-- step says when you're in a party.
function S.questPartyTogether()
  MOCK.party = true
  MOCK.playerName = "M\195\175a"
  MOCK.partyMembers = { { name = "Ann", level = 19, leader = true }, { name = "Zo\195\171", realm = "Far", level = 18 } }
  redridgeBrutes()
  local frame = questViewer()
  MOCK.event("GROUP_ROSTER_UPDATE")
  MOCK.advance(6)
  local Q = MOCK.ns.quests
  local zoe = "Zo\195\171"
  local function to(name, pos, goal, quests, section)
    fromParty(name, "S;" .. (section or Q.routeRow().section.id) .. ";" .. pos .. ";Somewhere")
    fromParty(name, "G;" .. (goal or ""))
    if quests then fromParty(name, "L;" .. quests) end
  end
  -- your own messages echo back under your name: never a member
  fromParty("M\195\175a-Realm", "S;lakeshire;1;Me")
  MOCK.chat = {}
  slash("debug")
  check(chatHas("Codex members seen: 0"), "your own echoed message isn't a party member")
  local here = Q.routeRow().pos
  to("Ann", here, "Redridge Brutes 2/10", "124")
  to(zoe .. "-Far", here, "", "")
  check(questText(frame, zoe .. " (18): Somewhere same step"), "a name with an accent keeps its letters")
  check(questText(frame, zoe .. " doesn't have A Baying of Gnolls yet"), "a member on your step without its quest is named")
  check(not questText(frame, "Waiting on Ann"), "nobody is waited on while your own quest is open")
  -- your quest is ready: who you're waiting for
  MOCK.questLog[1].objectives[1] = { text = "Redridge Brutes 10/10", finished = true }
  MOCK.event("QUEST_LOG_UPDATE")
  MOCK.advance(2.5)
  here = Q.routeRow().pos
  to("Ann", here, "Redridge Brutes 7/10", "124")
  to(zoe .. "-Far", here, "ready to turn in", "124")
  check(questText(frame, "Waiting on Ann: Redridge Brutes 7/10."), "once your quest is ready, who you're waiting for")
  check(not questText(frame, "Waiting on " .. zoe), "not a member who is ready too")
  to("Ann", here, "ready to turn in", "124")
  check(questText(frame, "PARTY - ALL READY TO TURN IN"), "the heading when every one of you is ready")
  -- share requests reach a name with an accent
  fromParty("Ann", "R;124;M\195\175a")
  clickShareCard("A Baying of Gnolls")
  check(MOCK.pushed == 124, "a share request for a name with an accent")
  -- a member in the next zone is counted in steps
  to(zoe .. "-Far", 1, "", nil, "duskwood")
  check(questText(frame, " ahead in Duskwood"), "a member in your next zone, counted in steps")
  -- the Party board: leader, tally, Show <name>'s step, Call the party to my step
  slash("quests")
  click(win(), "Party")
  check(questText(win(), "Ann  (leader)") and questText(win(), "1 of 2 on your step"), "the board names the leader and counts who is on your step")
  click(win(), "Call the party to my step")
  check(addonCount("^C;lakeshire;" .. here .. ";") == 1, "calling sends your step to the party")
  click(win(), "Call the party to my step")
  check(addonCount("^C;") == 1, "once every 10 s")
  click(win(), "Party member: " .. zoe)
  check(questText(win(), zoe .. " (18)"), "the member page keeps the accent")
  local mine = Q.routeRow()
  click(win(), "Show " .. zoe .. "'s step")
  check(Q.current() ~= mine and Q.current().section.id == "duskwood" and Q.routeRow() == mine,
    "Show <name>'s step shows their step and keeps your place")
  Q.leaveReview()
  -- a member calls the party: a chat line and a card that shows their step
  MOCK.chat = {}
  fromParty("Ann", "C;duskwood;1;Accept - Something in Duskwood")
  check(chatHas("Ann calls the party to their step: Accept %- Something in Duskwood"), "a call is said in chat")
  local toast = MOCK.ns.getToast and MOCK.ns.getToast()
  check(toast and toast:IsShown() and questText(toast, "ANN CALLS THE PARTY"), "and shown on a card")
  toast:GetScript("OnMouseUp")(toast, "LeftButton")
  check(Q.current().section.id == "duskwood", "clicking the card shows their step")
  -- the elite step says when you're in a party
  check(Q.eliteText({ name = "X", elite = "Y" }):find("party of 3", 1, true), "the elite step mentions your party")
  for i = #MOCK.problems, 1, -1 do
    if MOCK.problems[i]:find("non-ascii", 1, true) and (MOCK.problems[i]:find(zoe, 1, true) or MOCK.problems[i]:find("M\195\175a", 1, true)) then
      table.remove(MOCK.problems, i)
    end
  end
end

-- Forever names carry surnames, not the same way everywhere: the addon message's sender is
-- "Ever Hillsong-Realm" while the party frame's UnitName is "Ever" (and the reverse). Steps kept
-- saying "no step shared", your own echo became a member, and share requests missed.
function S.questPartySurnames()
  MOCK.party = true
  MOCK.playerName = "Silfer"
  MOCK.partyMembers = { { name = "Ever", level = 38 }, { name = "Bo Lark", level = 37 } }
  redridgeBrutes()
  local frame = questViewer()
  MOCK.event("GROUP_ROSTER_UPDATE")
  MOCK.advance(6)
  local Q = MOCK.ns.quests
  local here = Q.routeRow().pos
  local section = Q.routeRow().section.id
  fromParty("Silfer Strife-Realm", "S;" .. section .. ";" .. here .. ";Me")
  fromParty("Silfer Strife-Realm", "C;" .. section .. ";" .. here .. ";Me")
  MOCK.chat = {}
  slash("debug")
  check(chatHas("Codex members seen: 0"), "your own echo under your full name isn't a member")
  check(not chatHas("calls the party"), "nor is your own call heard")
  fromParty("Ever Hillsong-Realm", "S;" .. section .. ";" .. here .. ";Somewhere")
  fromParty("Ever Hillsong-Realm", "G;Redridge Brutes 3/10")
  fromParty("Ever Hillsong-Realm", "L;124")
  fromParty("Bo-Realm", "S;" .. section .. ";" .. here .. ";Somewhere")
  check(questText(frame, "Ever (38): Redridge Brutes 3/10 same step"), "a sender with a surname matches the party frame's name")
  check(questText(frame, "Bo Lark (37): Somewhere same step"), "and a party name with a surname matches a short sender")
  check(not questText(frame, "no step shared"), "nobody shows as no step shared")
  fromParty("Ever Hillsong-Realm", "R;124;Silfer")
  clickShareCard("A Baying of Gnolls")
  check(MOCK.pushed == 124, "a share request names you by your first name")
  MOCK.pushed = nil
  MOCK.advance(11)
  fromParty("Bo-Realm", "R;124;Silfer Strife")
  clickShareCard("A Baying of Gnolls")
  check(MOCK.pushed == 124, "or by your full name")
end

local function arrowCaption()
  local caption = ""
  for _, r in ipairs({ LevelingCodexQuestArrow:GetRegions() }) do
    if r._text and r:IsShown() then caption = caption .. r._text end
  end
  return caption
end

local function arrowSays(text) return arrowCaption():find(text, 1, true) ~= nil end

local function taxiMap(nodes)
  MOCK.taxiNodes = nodes
  if not _G.TaxiFrame then
    local frame = CreateFrame("Frame", "TaxiFrame", UIParent)
    for i = 1, 4 do CreateFrame("Button", "TaxiButton" .. i, frame) end
  end
  TaxiFrame:Show()
  MOCK.event("TAXIMAP_OPENED")
end

local function walkTo(map, x, y)
  local zone = map ~= MOCK.questMap
  MOCK.questMap, MOCK.questX, MOCK.questY = map, x, y
  if zone then MOCK.event("ZONE_CHANGED_NEW_AREA") end
  MOCK.advance(0.3)
end

function S.questFlightPlan()
  redridgeBrutes()
  walkTo(1436, 56.0, 50.0) -- Westfall, 66 yd from the Sentinel Hill flight master
  check(not arrowSays("Fly to"), "no trip is planned before the guide knows your flight paths: " .. arrowCaption())

  -- A flight map in Stormwind said what you have: Lakeshire, not Sentinel Hill.
  taxiMap({ { "Stormwind, Elwynn", "CURRENT" }, { "Lakeshire, Redridge", "REACHABLE" } })
  TaxiFrame:Hide()
  walkTo(1436, 56.0, 50.0)
  check(arrowSays("Learn the Sentinel Hill flight path, then fly to Lakeshire") and arrowSays(" yd"),
    "a flight master you haven't talked to starts the trip: " .. arrowCaption())
  walkTo(1436, 56.6, 52.7)
  check(arrowSays("Learn this flight path, then fly to Lakeshire"), "at that flight master: learn it, then fly")

  taxiMap({ { "Sentinel Hill, Westfall", "CURRENT" }, { "Stormwind, Elwynn", "REACHABLE" },
    { "Lakeshire, Redridge", "REACHABLE" } })
  local mark = _G.LevelingCodexTaxiMark
  check(mark and mark:IsShown() and questText(mark, "fly to Lakeshire"), "the flight map names the guide's flight")
  local glow = _G.LevelingCodexTaxiGlow
  check(glow, "the flight map has the Codex's light")
  local _, onto = glow:GetPoint(1)
  check(glow:IsShown() and onto == _G.TaxiButton3, "the guide's flight master lights up on the map")
  check(not glow:IsMouseEnabled(), "the light lets the click through to the flight master")
  -- Its ring pulses from the clock, like the arrival bob: no jump where it turns (an Alpha looping
  -- BOUNCE could step there in game).
  local low, high, jump, last = math.huge, -math.huge, 0, glow.ring:GetAlpha() or 1
  for _ = 1, 240 do -- 4 s at 60 fps
    MOCK.advance(1 / 60, 1 / 60)
    local a = glow.ring:GetAlpha() or 1
    low, high, jump, last = math.min(low, a), math.max(high, a), math.max(jump, math.abs(a - last)), a
  end
  check(low < 0.4 and high > 0.95 and jump < 0.05,
    "the ring pulses smoothly (" .. low .. " to " .. high .. ", biggest step " .. jump .. ")")
  check(MOCK.tookTaxi == nil, "the flight is only marked while travel automation is off")
  TaxiFrame:Hide()
  walkTo(1436, 56.0, 50.0)
  check(arrowSays("Fly to Lakeshire from Sentinel Hill") and arrowSays(" yd"),
    "a long trip leads to the flight master with its distance: " .. arrowCaption())
  local mini = _G.LevelingCodexMinimapPins
  check(mini and mini:IsShown() and mini.current:IsShown() and mini.current.icon
    and mini.current.icon._atlas == "crosshair_taxi_32", "the minimap leads to the flight master too")
  -- Reported from the game: Forever hides your speed from addons at times (a secret value), and
  -- math on it was blocked 374 times. The trip is planned at walking speed then.
  MOCK.runSpeed = MOCK.SECRET
  walkTo(1436, 55.0, 49.0)
  check(arrowSays("Fly to Lakeshire from Sentinel Hill"), "a secret run speed still plans the trip: " .. arrowCaption())
  MOCK.runSpeed = nil
  walkTo(1436, 56.6, 52.7)
  check(arrowSays("Fly to Lakeshire: talk to the flight master"), "at the flight master the arrow says where to fly")

  LevelingCodexDB.questAutoTravel = true
  MOCK.gossipOptions = { { gossipOptionID = 7, name = "I want to browse your goods." },
    { gossipOptionID = 8, name = "Show me where I can fly." } }
  MOCK.event("GOSSIP_SHOW")
  check(MOCK.gossipOption == 8, "travel automation opens the flight map at the trip's flight master")
  taxiMap(MOCK.taxiNodes)
  check(MOCK.tookTaxi == 3 and chatHas("flying to Lakeshire"), "travel automation takes the trip's flight")
  TaxiFrame:Hide()
  LevelingCodexDB.questAutoTravel = nil
  MOCK.tookTaxi = nil

  LevelingCodexDB.noFlightPlans = true
  walkTo(1436, 56.0, 50.0)
  check(not arrowSays("from Sentinel Hill"), "Plan trips through flight masters off: no trip")
  LevelingCodexDB.noFlightPlans = nil

  -- Quests > Nearest flight master, and back.
  slash("quests")
  click(win(), "Nearest flight master")
  MOCK.advance(0.3)
  check(arrowSays("Nearest flight master: Sentinel Hill") and arrowSays(" yd") and chatHas("Sentinel Hill flight master"),
    "the arrow points to the nearest flight master: " .. arrowCaption())
  click(win(), "Back to the step")
  MOCK.advance(0.3)
  check(not arrowSays("Nearest flight master"), "pressing it again returns the arrow to the step")
end

function S.questFlightLearn()
  redridgeBrutes(27, 55) -- 69 yd from the Lakeshire flight master, 377 yd from the brutes
  check(arrowSays(" yd") and not arrowSays("Learn"), "nothing to learn before the guide knows your flight paths")
  taxiMap({ { "Stormwind, Elwynn", "CURRENT" }, { "Sentinel Hill, Westfall", "REACHABLE" } })
  check(not (_G.LevelingCodexTaxiMark and LevelingCodexTaxiMark:IsShown()), "no flight is marked when walking is quicker")
  TaxiFrame:Hide()
  MOCK.advance(0.3)
  check(arrowSays("Learn the Lakeshire flight path on the way") and arrowSays(" yd"),
    "a flight path you don't have close to the way is learned first: " .. arrowCaption())
  LevelingCodexDB.noFlightLearn = true
  MOCK.advance(0.3)
  check(not arrowSays("Learn"), "Lead me to flight paths I don't have off: straight to the step")
  LevelingCodexDB.noFlightLearn = nil
  taxiMap({ { "Lakeshire, Redridge", "CURRENT" }, { "Stormwind, Elwynn", "REACHABLE" } })
  TaxiFrame:Hide()
  MOCK.advance(0.3)
  check(not arrowSays("Learn") and arrowSays(" yd"), "once learned the arrow goes on to the step: " .. arrowCaption())
  slash("debug")
  check(chatHas("travel: %d+ flight points for your faction"), "the debug output reports travel planning")
end

-- A Fly step whose flight path you don't have, or that no flight of yours reaches: the step says how
-- to get there (fly to the closest flight path you have and ride on), waits at the flight master
-- until you've learned it, and the flight map marks the closest flight instead.
function S.questFlightGap()
  redridgeBrutes()
  local Q = MOCK.ns.quests
  local fly = { type = "fly", flight = "Lakeshire, Redridge", map = 1433, x = 25.3, y = 59, npc = "Ariena Stormfeather",
    text = "Fly to Lakeshire." }
  -- From Ironforge to Sentinel Hill: fly to Stormwind and ride on.
  local sentinel = { type = "fly", flight = "Sentinel Hill, Westfall", map = 1436, x = 56.6, y = 52.7, npc = "Thor", text = "Fly to Sentinel Hill." }
  walkTo(1455, 55.9, 47.9)
  check(Q.flightGap(sentinel) == nil, "nothing is said before the guide knows your flight paths")
  taxiMap({ { "Ironforge, Dun Morogh", "CURRENT" }, { "Stormwind, Elwynn", "REACHABLE" } })
  TaxiFrame:Hide()
  check(Q.text(sentinel):find("You don't have the Sentinel Hill flight path yet. Fly to Stormwind, the closest flight path you have, then ride", 1, true)
    and Q.text(sentinel):find("talk to Thor to learn it", 1, true), "fly closer and ride on: " .. Q.text(sentinel))
  walkTo(1436, 56.6, 52.7) -- at the Sentinel Hill flight master
  taxiMap({ { "Sentinel Hill, Westfall", "CURRENT" }, { "Stormwind, Elwynn", "REACHABLE" } })
  TaxiFrame:Hide()
  local gap = Q.flightGap(fly)
  check(gap and gap.kind == "unknown" and Q.flightUnlearned(fly), "a flight path you don't have is found")
  check(gap and not gap.via and Q.text(fly):find("You don't have the Lakeshire flight path yet: ride there and talk to Ariena Stormfeather to learn it", 1, true),
    "no flight gets you closer: ride there and learn it: " .. Q.text(fly))
  check(not Q.text(fly):find("choose Lakeshire", 1, true), "it doesn't ask for a flight you can't take")
  -- at the flight master: learn it
  walkTo(1433, 25.3, 59)
  check(Q.text(fly):find("talk to Ariena Stormfeather to learn it", 1, true), "at the flight master: talk to learn it")
  -- the flight map names the flight to take instead, or says to ride
  TaxiFrame:Show()
  MOCK.ns.markTaxi(nil, nil, "Quest Codex: no flight gets you to Lakeshire yet: ride there")
  check(_G.LevelingCodexTaxiMark:IsShown() and questText(_G.LevelingCodexTaxiMark, "ride there")
    and not _G.LevelingCodexTaxiGlow:IsShown(), "the flight map can say to ride with nothing lit")
  TaxiFrame:Hide()
  -- learned: the step is as written again
  taxiMap({ { "Lakeshire, Redridge", "CURRENT" }, { "Stormwind, Elwynn", "REACHABLE" } })
  TaxiFrame:Hide()
  check(Q.flightGap(fly) == nil and Q.text(fly):find("choose Lakeshire", 1, true), "once learned, fly as the step says")
  -- A flight path you have but can't reach: from Astranaar the way to Rut'theran Village goes
  -- through Auberdine.
  local rut = { type = "fly", flight = "Rut'theran Village, Teldrassil", map = 1438, x = 58.4, y = 93.9, npc = "Vesprystus",
    text = "Fly to Rut'theran Village." }
  taxiMap({ { "Rut'theran Village, Teldrassil", "CURRENT" } })
  TaxiFrame:Hide()
  walkTo(1440, 34.5, 48)
  taxiMap({ { "Astranaar, Ashenvale", "CURRENT" } })
  TaxiFrame:Hide()
  gap = Q.flightGap(rut)
  check(gap and gap.kind == "link" and gap.gap and gap.gap.name == "Auberdine, Darkshore",
    "a missing connecting flight path is named: " .. tostring(gap and gap.gap and gap.gap.name))
  check(Q.text(rut):find("goes through Auberdine, a flight path you don't have", 1, true), "and the step says so: " .. Q.text(rut))
end

-- Questing in a zone, its own flight path is worth a longer way round than one on the road.
function S.questFlightZone()
  redridgeBrutes(32.5, 31.5)
  local Q = MOCK.ns.quests
  taxiMap({ { "Stormwind, Elwynn", "CURRENT" }, { "Sentinel Hill, Westfall", "REACHABLE" } })
  TaxiFrame:Hide()
  walkTo(1433, 25.3, 95) -- south of Lakeshire, the brutes are north of it
  local yards = Q.worldYards({ map = 1433, x = 25.3, y = 95 }, { map = 1433, x = 25.3, y = 59 })
  check(yards and yards > 500 and yards < 1000 and arrowSays("Learn the Lakeshire flight path on the way"),
    "the zone's flight path " .. tostring(yards and math.floor(yards)) .. " yd away is learned first: " .. arrowCaption())
end

-- Reported from the game: at the Ironforge flight master the arrow said "Fly to Menethil Harbor"
-- (the Wetlands' flight hub), but the flight map marked nothing and travel automation didn't fly.
-- The trip planner measured the walk to Ironbeard's Tomb as a straight line over the mountains and
-- chose walking, and the flight map only asked the planner.
function S.questFlightHub()
  MOCK.race, MOCK.level, MOCK.questMap, MOCK.questX, MOCK.questY = "Dwarf", 24, 1455, 55.6, 47.9
  for _, section in ipairs(LevelingCodexQuests.ALLIANCE.sections) do
    if section.id == "wetlands" then
      for _, step in ipairs(section.steps) do
        if step.quest == 470 then break end
        if step.type == "accept" then MOCK.questDone[step.quest] = true end
      end
    end
  end
  MOCK.questLog = { { questID = 470, objectives = { { text = "Sida's Bag: 0/1" } } } }
  S.login()
  local nodes = { { "Ironforge, Dun Morogh", "CURRENT" }, { "Menethil Harbor, Wetlands", "REACHABLE" },
    { "Thelsamar, Loch Modan", "REACHABLE" } }
  taxiMap(nodes)
  TaxiFrame:Hide()
  slash("quests")
  stepTool("Resume active quest")
  MOCK.advance(0.3)
  check(questText(questViewer(), "Digging Through the Ooze"), "following the ooze in the Wetlands")
  check(arrowSays("Fly to Menethil Harbor"), "the arrow sends you to Menethil Harbor: " .. arrowCaption())
  taxiMap(nodes)
  local mark, glow = _G.LevelingCodexTaxiMark, _G.LevelingCodexTaxiGlow
  check(mark and mark:IsShown() and questText(mark, "fly to Menethil Harbor"),
    "the flight map names the flight the arrow asked for")
  check(glow, "the flight map has the Codex's light")
  local _, onto = glow:GetPoint(1)
  check(glow:IsShown() and onto == _G.TaxiButton2, "Menethil Harbor lights up on the flight map")
  check(MOCK.tookTaxi == nil, "the flight is only marked while travel automation is off")
  TaxiFrame:Hide()
  LevelingCodexDB.questAutoTravel = true
  MOCK.gossipOptions = { { gossipOptionID = 7, name = "I want to browse your goods." },
    { gossipOptionID = 8, name = "Show me where I can fly." } }
  MOCK.event("GOSSIP_SHOW")
  check(MOCK.gossipOption == 8, "travel automation opens the flight map at the hub's flight master")
  taxiMap(nodes)
  check(MOCK.tookTaxi == 2 and chatHas("flying to Menethil Harbor"), "travel automation takes the hub's flight")
  TaxiFrame:Hide()
end

-- Reported from the game: in Darkshire the arrow sent you to Sentinel Hill for Sven's Camp (on the
-- Duskwood-Westfall border), and once you landed it said "Fly to Darkshire": the trip planner chose
-- walking from Sentinel Hill, and the zone-hub fallback flew you back to a hub farther from the step.
function S.questFlightBack()
  MOCK.race, MOCK.level, MOCK.questMap, MOCK.questX, MOCK.questY = "Human", 26, 1431, 77.4, 44.3
  local open = {}
  for _, section in ipairs(LevelingCodexQuests.ALLIANCE.sections) do
    if section.id == "duskwood" then
      for _, step in ipairs(section.steps) do
        if step.type == "goto" and step.text and step.text:find("Sven's Camp", 1, true) then break end
        if step.type == "accept" and step.quest then open[step.quest] = true end
        if step.type == "turnin" and step.quest then open[step.quest] = nil; MOCK.questDone[step.quest] = true end
      end
    end
  end
  MOCK.questLog = {}
  for id in pairs(open) do MOCK.questLog[#MOCK.questLog + 1] = { questID = id, isComplete = id == 230 } end
  S.login()
  local nodes = { { "Darkshire, Duskwood", "CURRENT" }, { "Sentinel Hill, Westfall", "REACHABLE" },
    { "Stormwind, Elwynn", "REACHABLE" } }
  taxiMap(nodes)
  TaxiFrame:Hide()
  slash("quests")
  stepTool("Resume active quest")
  MOCK.advance(0.3)
  check(questText(questViewer(), "Sven"), "following the way to Sven's Camp")
  -- Walked into Westfall: Sven's Camp is a short walk over the east bridge, not a flight back to
  -- Darkshire (the hub flight only when it can beat walking).
  walkTo(1436, 56.0, 50.0)
  check(not arrowSays("Fly to") and arrowSays("east bridge into Duskwood"),
    "walking in, the arrow leads over the bridge: " .. arrowCaption())
  walkTo(1431, 77.4, 44.3)
  taxiMap(nodes)
  TakeTaxiNode(2)
  TaxiFrame:Hide()
  MOCK.onTaxi = true
  MOCK.advance(1)
  MOCK.onTaxi = false
  walkTo(1436, 56.6, 52.7) -- landed at Sentinel Hill
  check(questText(questViewer(), "Sven"), "still on the way to Sven's Camp")
  check(not arrowSays("Fly to"), "after landing the arrow doesn't fly you back: " .. arrowCaption())
  check(arrowSays(" yd"), "it leads on to Sven's Camp with its distance: " .. arrowCaption())
end

function S.questFlightMorbent()
  MOCK.race, MOCK.level, MOCK.questMap, MOCK.questX, MOCK.questY = "Human", 31, 1431, 77.4, 44.3
  MOCK.bind = "Darkshire"
  for _, id in ipairs({ 538, 181, 173, 58, 221, 134, 225 }) do MOCK.questDone[id] = true end
  S.login()
  MOCK.questLog = { { questID = 325, isComplete = true } } -- Morbent's Bane for Sven
  MOCK.event("QUEST_ACCEPTED", 1, 325)
  local frame = questViewer()
  check(questText(frame, "give him Morbent's Bane"), "the Darkshire guide starts with Sven's turn-in")
  MOCK.questLog[#MOCK.questLog + 1] = { questID = 153, isComplete = true }
  MOCK.event("QUEST_LOG_UPDATE")
  local nodes = { { "Darkshire, Duskwood", "CURRENT" }, { "Sentinel Hill, Westfall", "REACHABLE" } }
  taxiMap(nodes)
  check(arrowSays("Fly to Sentinel Hill"), "the arrow routes to Sven via Sentinel Hill: " .. arrowCaption())
  TakeTaxiNode(2)
  TaxiFrame:Hide()
  MOCK.onTaxi = true
  MOCK.advance(1)
  MOCK.onTaxi = false
  walkTo(1436, 56.6, 52.7)
  check(questText(frame, "give him Morbent's Bane") and not questText(frame, "Auberdine - Stormwind Harbor"),
    "landing at Sentinel Hill keeps the turn-in current")
  check(arrowSays(" yd") and not arrowSays("Fly to"), "the arrow leads on foot to Sven: " .. arrowCaption())
end

-- Reported from the game: at the Scarlet camp by the Valley of Bones the arrow said "Travel to Desolace
-- 271 yd". Forever reports that corner of Desolace as Shen'dralas (map 2652, whose rectangle covers it).
-- A step on another map a short walk away is pointed at plainly, and UP NEXT gives yards.
function S.questNearOtherMap()
  MOCK.race, MOCK.level, MOCK.questMap, MOCK.questX, MOCK.questY = "NightElf", 36, 1443, 62.0, 88.0
  for _, section in ipairs(LevelingCodexQuests.ALLIANCE.sections) do
    if section.id == "desolace-35" then
      for _, step in ipairs(section.steps) do
        if step.type == "complete" and step.quest == 261 then break end
        if step.quest and step.quest ~= 261 then MOCK.questDone[step.quest] = true end
      end
    end
  end
  MOCK.questLog = { { questID = 261, isComplete = false } }
  S.login()
  slash("quests")
  stepTool("Resume active quest")
  MOCK.advance(0.3)
  local frame = questViewer()
  check(questText(frame, "Undead Ravager"), "the Scarlet camp step is current")
  walkTo(2652, 35.5, 30.5) -- about 200 yd east of the camp, reported as Shen'dralas
  check(questText(frame, "Undead Ravager"), "the step stays current on Shen'dralas")
  check(arrowSays(" yd") and not arrowSays("Travel to") and not arrowSays("another zone") and not arrowSays("Follow"),
    "a step a short walk away on another map gets a plain distance: " .. arrowCaption())
end

-- Standing inside the step's zone on the world grid (here Desolace's south, which the client may
-- report as Shen'dralas) but past the short-walk range, the arrow still points straight at it.
function S.questArrowInsideZone()
  MOCK.race, MOCK.level, MOCK.questMap, MOCK.questX, MOCK.questY = "NightElf", 36, 1443, 62.0, 88.0
  for _, section in ipairs(LevelingCodexQuests.ALLIANCE.sections) do
    if section.id == "desolace-35" then
      for _, step in ipairs(section.steps) do
        if step.type == "complete" and step.quest == 261 then break end
        if step.quest and step.quest ~= 261 then MOCK.questDone[step.quest] = true end
      end
    end
  end
  MOCK.questLog = { { questID = 261, isComplete = false } }
  S.login()
  slash("quests")
  stepTool("Resume active quest")
  MOCK.advance(0.3)
  local frame = questViewer()
  check(questText(frame, "Undead Ravager"), "the Scarlet camp step is current")
  walkTo(2652, 75, 10) -- Shen'dralas by the map ID, Desolace's south-east by the world grid, ~900 yd away
  local yards = tonumber(arrowCaption():match("(%d+) yd"))
  check(yards and yards > 500 and not arrowSays("Travel to") and not arrowSays("Fly to") and not arrowSays("another zone"),
    "inside the step's zone the arrow points straight at it: " .. arrowCaption())
  -- The arrow turns as you move between two ticks (aimed 20 times a second, not 4).
  local art = { LevelingCodexQuestArrow:GetRegions() }
  art = art[1]
  MOCK.facing = 0
  MOCK.advance(0.06)
  local before = art._rot
  MOCK.questX, MOCK.questY = 75, 30
  MOCK.advance(0.06)
  check(before and art._rot and math.abs(art._rot - before) > 0.01, "the arrow re-aims between ticks: "
    .. tostring(before) .. " -> " .. tostring(art._rot))
end

-- A road leg reached once leads on to the step: at the Westfall bridge the arrow points into
-- Duskwood instead of only naming the road until the client changes the map.
function S.questRoadPassed()
  MOCK.race, MOCK.level, MOCK.bind = "Human", 31, "Darkshire"
  MOCK.questMap, MOCK.questX, MOCK.questY = 1436, 56.55, 52.70
  for _, section in ipairs(LevelingCodexQuests.ALLIANCE.sections) do
    if section.id == "darkshire-30" then
      for _, step in ipairs(section.steps) do
        if step.quest == 215 then break end
        if step.quest then MOCK.questDone[step.quest] = true end
      end
    end
  end
  S.login()
  check(arrowSays("bridge into Duskwood"), "the arrow leads to the Westfall bridge: " .. arrowCaption())
  local road = LevelingCodexQuests.ALLIANCE.roadTo[1434][1436]
  local wp = road and road.waypoint
  check(wp and wp.map == 1436, "the bridge is a Westfall spot")
  if not wp then return end
  walkTo(1436, wp.x, wp.y)
  walkTo(1436, wp.x - 0.5, wp.y)
  check(not arrowSays("bridge into Duskwood") and arrowSays(" yd"), "past the bridge the arrow leads on: " .. arrowCaption())
end

local function allText(root)
  local out = {}
  for _, child in ipairs({ root:GetRegions() }) do
    if child:IsShown() and child._text then out[#out + 1] = child._text end
  end
  for _, child in ipairs({ root:GetChildren() }) do
    if child:IsShown() then out[#out + 1] = allText(child) end
  end
  return table.concat(out, " | ")
end

function S.questDarkshireStranglethornHandoff()
  MOCK.race, MOCK.level, MOCK.bind = "Human", 31, "Darkshire"
  MOCK.questMap, MOCK.questX, MOCK.questY = 1436, 56.55, 52.70
  for _, section in ipairs(LevelingCodexQuests.ALLIANCE.sections) do
    if section.id == "darkshire-30" then
      for _, step in ipairs(section.steps) do
        if step.quest == 215 then break end
        if step.quest then MOCK.questDone[step.quest] = true end
      end
    end
  end
  S.login()
  local frame = questViewer()
  check(questText(frame, "Darkshire") and questText(frame, "Levels 30-32"), "reload keeps the Darkshire chapter at Sentinel Hill")
  check(not questText(frame, "Auberdine - Stormwind Harbor"), "Sentinel Hill resumes without the Auberdine ship")
  check(questText(frame, "Follow the road south into Stranglethorn Vale"), "the next step is the overland approach to Rebel Camp: " .. allText(frame))
  check(arrowSays("bridge into Duskwood"), "the arrow leads across the Westfall bridge: " .. arrowCaption())
  walkTo(1431, 8, 64)
  check(arrowSays("road south into Stranglethorn"), "in Duskwood the arrow leads to the south road: " .. arrowCaption())
  walkTo(1434, 40.6, 3.5)
  check(questText(frame, "Accept - Jungle Secrets"), "crossing the border leads to Thorsen's pickup")
end

function S.questDarkshirePantherSuggestion()
  MOCK.race, MOCK.level, MOCK.bind = "Human", 31, "Darkshire"
  MOCK.questMap, MOCK.questX, MOCK.questY = 1431, 73.9, 44.4
  for _, section in ipairs(LevelingCodexQuests.ALLIANCE.sections) do
    if section.id == "darkshire-30" then
      for _, step in ipairs(section.steps) do
        if step.quest == 185 then break end
        if step.quest then MOCK.questDone[step.quest] = true end
      end
    end
  end
  MOCK.questLog = { { questID = 185, isComplete = true }, { questID = 190, objectives = {
    { text = "Young Panther slain: 1/10", numFulfilled = 1, numRequired = 10 },
  } } }
  S.login()
  local frame = questViewer()
  walkTo(1434, 41.5, 12.0)
  check(questText(frame, "Darkshire") and questText(frame, "Young Panthers prowl east of the camp"),
    "entering Stranglethorn keeps the Darkshire chapter on Panther Mastery: " .. allText(frame))
  check(not findButton(frame, function(label) return label == "Try Stranglethorn Early: Rebel Camp and Nesingwary" end),
    "the step window does not offer a route switch during its own Stranglethorn hunt")
  slash("quests")
  check(guideButton("Stranglethorn Early: Rebel Camp and Nesingwary"), "the longer route is still available in Quests")
end

function S.questDarkshireSouthshorePreview()
  MOCK.race, MOCK.level, MOCK.bind = "Human", 31, "Darkshire"
  MOCK.questMap, MOCK.questX, MOCK.questY = 1431, 73.9, 44.4
  LevelingCodexDB = { questPreview = 10, questDungeonPlan = { ["dungeon-gnomeregan"] = true } }
  for _, section in ipairs(LevelingCodexQuests.ALLIANCE.sections) do
    if section.id == "darkshire-30" then
      for _, step in ipairs(section.steps) do
        if step.flight == "Stormwind, Elwynn" then break end
        if step.quest and step.quest ~= 185 and step.quest ~= 190 then MOCK.questDone[step.quest] = true end
      end
    elseif section.id == "dungeon-gnomeregan" then
      for _, step in ipairs(section.steps) do
        if step.type == "accept" and step.phase == "prepare" and step.quest ~= 2929 then
          MOCK.questDone[step.quest] = true
        end
      end
    end
  end
  MOCK.questLog = { { questID = 185, isComplete = true }, { questID = 190, isComplete = true }, { questID = 2929 } }
  S.login()
  local frame = questViewer()
  walkTo(1434, 35.55, 10.55)
  check(questText(frame, "Turn in - Tiger Mastery"), "Darkshire keeps the first hunts active in Stranglethorn")
  for _, id in ipairs({ 185, 190 }) do
    table.remove(MOCK.questLog, 1)
    MOCK.questDone[id] = true
    MOCK.event("QUEST_TURNED_IN", id)
  end
  check(questText(frame, "Fly to Stormwind") and questText(frame, "Next section: Southshore, Alterac and Refuge Pointe"),
    "Stormwind is current and Southshore is a preview after the hunts: " .. allText(frame))
  check(questText(frame, "Dungeon quests ready"), "a dungeon is ready alongside the outdoor route")
  click(frame, "Try Stranglethorn Early: Rebel Camp and Nesingwary")
  check(questText(frame, "Stranglethorn Early") and questText(frame, "Levels 30-35"),
    "the Stranglethorn button opens the longer outdoor route while a dungeon is ready: " .. allText(frame))
  click(frame, "Run Gnomeregan")
  check(questText(frame, "Gnomeregan"), "the dungeon icon still opens its own guide")
end

-- Dungeon ahead: before a run's first pickup the route asks whether to plan it. Plan adds its
-- quests, Skip (Next) leaves them out, and a ready run leads the step text with find a group.
function S.questDungeonChoice()
  MOCK.race, MOCK.level, MOCK.questMap, MOCK.questX, MOCK.questY = "Human", 17, 1453, 61.88, 30.56
  local open = {}
  for _, section in ipairs(LevelingCodexQuests.ALLIANCE.sections) do
    if section.id == "westfall" then
      for _, step in ipairs(section.steps) do
        if step.quest == 92751 and step.type == "turnin" then break end
        if step.type == "accept" and step.quest then open[step.quest] = true end
        if step.type == "turnin" and step.quest then open[step.quest] = nil; MOCK.questDone[step.quest] = true end
      end
    end
  end
  open[92751] = nil
  MOCK.questLog = { { questID = 92751, isComplete = true } }
  for id in pairs(open) do MOCK.questLog[#MOCK.questLog + 1] = { questID = id } end
  S.login()
  slash("quests")
  stepTool("Resume active quest")
  local frame = questViewer()
  check(questText(frame, "Turn in - "), "resumes at Sprite's turn-in")
  table.remove(MOCK.questLog, 1)
  MOCK.questDone[92751] = true
  MOCK.event("QUEST_TURNED_IN", 92751)
  MOCK.questLog[#MOCK.questLog + 1] = { questID = 92752 }
  MOCK.event("QUEST_ACCEPTED", 1, 92752)
  check(questText(frame, "Dungeon ahead - The Deadmines") and questText(frame, "group of five")
    and questText(frame, "Recommended for you"), "the route asks about the Deadmines before its first pickup: " .. allText(frame))
  check(findButton(frame, function(l) return l == "Plan The Deadmines" end)
    and findButton(frame, function(l) return l == "Skip" end), "the step window offers Plan and Skip")
  check(findButton(win(), function(l) return l == "Plan The Deadmines" end)
    and findButton(win(), function(l) return l == "Skip this run" end), "the Quests tab offers both for controllers")
  check(findButton(win(), function(l) return l == "Skip run" end)
    and not findButton(win(), function(l) return l == "Next step" end),
    "the Quests tab's Next step says it skips the run, like the step window's")

  click(frame, "Skip")
  check(LevelingCodexDB.questDungeonPlan["dungeon-deadmines"] == false and chatHas("The Deadmines is skipped"),
    "Skip leaves the run out")
  check(not questText(frame, "Dungeon ahead") and questText(frame, "Accept - "), "the route goes on to the pickups")
  click(frame, "Back")
  check(questText(frame, "Dungeon ahead - The Deadmines"), "Back returns to the choice")
  click(frame, "Plan The Deadmines")
  check(LevelingCodexDB.questDungeonPlan["dungeon-deadmines"] == true and chatHas("The Deadmines is planned"),
    "Plan adds the run")
  check(not questText(frame, "Dungeon ahead"), "planning goes on with the route")

  for _, id in ipairs({ 2040, 168, 167 }) do
    MOCK.questLog[#MOCK.questLog + 1] = { questID = id }
    MOCK.event("QUEST_ACCEPTED", 1, id)
  end
  check(not findButton(frame, function(l) return l == "Run The Deadmines" end), "finish the remaining outdoor chains before declaring the run ready")
  for _, section in ipairs(LevelingCodexQuests.ALLIANCE.sections) do
    if section.id == "dungeon-deadmines" then
      for _, step in ipairs(section.steps) do
        if step.phase == "prepare" and step.type == "accept" and step.quest ~= 2040 and step.quest ~= 168 and step.quest ~= 167 then
          MOCK.questDone[step.quest] = true
        end
      end
    end
  end
  MOCK.event("QUEST_QUERY_COMPLETE")
  check(questText(frame, "Dungeon quests ready - find a group"), "a ready run has a short reminder after the quest instructions")
  local dungeon = findButton(frame, function(l) return l == "Run The Deadmines" end)
  check(dungeon and dungeon:GetWidth() <= 32, "the run action is a compact icon")
end

-- The quests a section's route takes before the step `stop` matches: turned in before it (MOCK.questDone)
-- or still open (returned as a set, for the quest log).
local function routeUpTo(sectionId, stop)
  local open = {}
  local route = LevelingCodexQuests[MOCK.faction == "Horde" and "HORDE" or "ALLIANCE"]
  for _, section in ipairs(route.sections) do
    if section.id == sectionId then
      for _, step in ipairs(section.steps) do
        if stop(step) then break end
        if step.type == "accept" and step.quest then open[step.quest] = true end
        if step.type == "turnin" and step.quest then open[step.quest] = nil; MOCK.questDone[step.quest] = true end
      end
    end
  end
  return open
end

local function hasButton(root, label)
  return findButton(root, function(l) return l == label end) ~= nil
end

-- A Human at Deputy Rainer in Elwynn with Westbrook Garrison Needs Help! (239) ready, Hogger's poster next.
local function eliteAtHogger(hoggerInLog)
  MOCK.race, MOCK.level, MOCK.questMap, MOCK.questX, MOCK.questY = "Human", 11, 1429, 24.3, 74.5
  local open = routeUpTo("elwynn", function(s) return s.quest == 239 and s.type == "turnin" end)
  open[239] = nil
  MOCK.questLog = { { questID = 239, isComplete = true } }
  for id in pairs(open) do MOCK.questLog[#MOCK.questLog + 1] = { questID = id } end
  if hoggerInLog then MOCK.questLog[#MOCK.questLog + 1] = { questID = 176 } end
  S.login()
  slash("quests")
  stepTool("Resume active quest")
  local frame = questViewer()
  check(questText(frame, "Turn in - Westbrook Garrison Needs Help!"), "resumes at Rainer's turn-in: " .. allText(frame), 2)
  table.remove(MOCK.questLog, 1)
  MOCK.questDone[239] = true
  MOCK.event("QUEST_TURNED_IN", 239)
  MOCK.questLog[#MOCK.questLog + 1] = { questID = 11 }
  MOCK.event("QUEST_ACCEPTED", 1, 11)
  return frame
end

-- An elite quest's pickup asks first: Take it keeps it, Skip passes it (Back asks again), and the
-- Quests tab offers the same choice for controller players.
function S.questEliteAsk()
  local frame = eliteAtHogger()
  check(questText(frame, 'Elite quest - WANTED: "Hogger"') and questText(frame, "Hogger (elite)")
    and questText(frame, "bring a group"), "the route asks before Hogger's poster: " .. allText(frame))
  check(hasButton(frame, "Take it") and hasButton(frame, "Skip") and not hasButton(frame, "Next"),
    "the step window offers Take it, and Next says Skip")
  click(win(), "Step")
  check(hasButton(win(), "Take it") and hasButton(win(), "Skip it"), "the Quests tab's Step view offers both")
  check(hasButton(win(), "Skip") and not hasButton(win(), "Next step"), "and its Next step button says Skip")

  click(frame, "Skip")
  check(LevelingCodexCharDB.questElite[176] == false and chatHas('WANTED: "Hogger" is skipped'),
    "Skip remembers the choice for this character")
  check(not questText(frame, "Elite quest") and not questText(frame, 'Accept - WANTED: "Hogger"')
    and questText(frame, "Complete - Riverpaw Gnoll Bounty"), "the route passes Hogger and goes on: " .. allText(frame))
  click(frame, "Next")
  check(not questText(frame, 'WANTED: "Hogger"'), "Hogger's own objective is passed too: " .. allText(frame))
  click(frame, "Back")
  click(frame, "Back")
  check(questText(frame, 'Elite quest - WANTED: "Hogger"') and LevelingCodexCharDB.questElite[176] == nil,
    "Back to the question asks again: " .. allText(frame))
  click(frame, "Take it")
  check(LevelingCodexCharDB.questElite[176] == true and questText(frame, 'Accept - WANTED: "Hogger"'),
    "Take it goes on to the pickup: " .. allText(frame))
end

-- A quest you already have (or have done) never asks.
function S.questEliteInLog()
  local frame = eliteAtHogger(true)
  check(not questText(frame, "Elite quest") and questText(frame, "Complete - Riverpaw Gnoll Bounty"),
    "with Hogger in the log there's no question: " .. allText(frame))
  check(LevelingCodexCharDB.questElite == nil or LevelingCodexCharDB.questElite[176] == nil, "and nothing is saved")
end

-- Settings > Elite quests: Ask (default), Always take, Always skip.
function S.questEliteModes()
  LevelingCodexDB = { questEliteMode = "take" }
  local frame = eliteAtHogger()
  check(not questText(frame, "Elite quest") and questText(frame, 'Accept - WANTED: "Hogger"'),
    "Always take goes straight to the pickup: " .. allText(frame))
  click(win(), "Settings")
  click(win(), "Questing")
  local function lit(label)
    local b = findButton(win(), function(l) return l == label end)
    return b and b.codexOn
  end
  check(lit("Always take") and not lit("Ask"), "Settings lights the mode in use")
  click(win(), "Always skip")
  check(LevelingCodexDB.questEliteMode == "skip" and lit("Always skip"), "Always skip is saved")
  check(not questText(frame, "Elite quest") and not questText(frame, 'Accept - WANTED: "Hogger"')
    and questText(frame, "Complete - Riverpaw Gnoll Bounty"), "Always skip passes the quest without asking: " .. allText(frame))
  click(win(), "Ask")
  check(LevelingCodexDB.questEliteMode == nil and questText(frame, 'Elite quest - WANTED: "Hogger"'),
    "Ask brings the question back: " .. allText(frame))
  check(LevelingCodexCharDB.questElite == nil or LevelingCodexCharDB.questElite[176] == nil,
    "the modes don't save a choice for the quest")
  click(win(), "Quests")
  click(win(), "Setup"); click(win(), "Your route")
  check(hasButton(win(), "Ask") and hasButton(win(), "Always take") and hasButton(win(), "Always skip"),
    "the guide setup card has the same three choices")
  click(win(), "Always take")
  check(LevelingCodexDB.questEliteMode == "take" and questText(frame, 'Accept - WANTED: "Hogger"'),
    "the setup card sets the mode too")
end

-- Skipping an elite quest passes the quests that need it; the Quests tab's Take it and Skip it work too.
local function eliteChainFixture()
  local function step(kind, id, name, y, chain, elite)
    return { type = kind, quest = id, name = name, text = "Test elite chain.", map = 1430, x = 50, y = y,
      level = 33, min = 30, chain = chain, elite = elite }
  end
  local sections = LevelingCodexQuests.ALLIANCE.sections
  sections[#sections + 1] = { id = "test-elite", title = "Test Elite Chain", zone = 1430, levels = { 32, 34 },
    alternate = true, verified = false, steps = {
      step("accept", 999201, "Test Bounty", 50, nil, "Test Brute"),
      step("complete", 999201, "Test Bounty", 60, nil, "Test Brute"),
      step("turnin", 999201, "Test Bounty", 50, nil, "Test Brute"),
      step("accept", 999202, "Test Follow-up", 50, { 999201 }),
      step("turnin", 999202, "Test Follow-up", 50, { 999201 }),
      step("accept", 999203, "Test Errand", 52),
      step("turnin", 999203, "Test Errand", 52),
    } }
end

function S.questEliteChain()
  eliteChainFixture()
  MOCK.race, MOCK.level, MOCK.questMap, MOCK.questX, MOCK.questY = "Human", 33, 1430, 50, 50
  S.login()
  local frame = questViewer()
  check(questText(frame, "Elite quest - Test Bounty") and questText(frame, "the quests that need it"),
    "the fixture's elite pickup asks, naming its follow-ups: " .. allText(frame))
  slash("quests")
  stepTool("Skip it")
  check(LevelingCodexCharDB.questElite[999201] == false and questText(frame, "Accept - Test Errand"),
    "the Quests tab's Skip it passes the quest and its follow-up: " .. allText(frame))
  click(frame, "Back")
  check(questText(frame, "Elite quest - Test Bounty"), "Back asks again: " .. allText(frame))
  stepTool("Take it")
  check(LevelingCodexCharDB.questElite[999201] == true and questText(frame, "Accept - Test Bounty"),
    "the Quests tab's Take it goes on to the pickup: " .. allText(frame))
  MOCK.questLog = { { questID = 999201, isComplete = true } }
  MOCK.event("QUEST_ACCEPTED", 1, 999201)
  check(questText(frame, "Turn in - Test Bounty"), "the taken quest goes on as usual: " .. allText(frame))
end

-- The same choice with no quest log or map APIs (the minimal client) and nothing saved: an elite
-- pickup put first in Northshire asks at login; Skip, Back and the Quests tab's Take it work.
function S.questEliteFresh()
  for _, section in ipairs(LevelingCodexQuests.ALLIANCE.sections) do
    if section.id == "northshire" then
      table.insert(section.steps, 1, { type = "accept", quest = 999301, name = "Test Elite Bounty", elite = "Test Brute",
        text = "Test elite pickup.", map = 1429, x = 48.9, y = 41.6, level = 1, min = 1 })
      table.insert(section.steps, 2, { type = "turnin", quest = 999301, name = "Test Elite Bounty", elite = "Test Brute",
        text = "Test elite hand-in.", map = 1429, x = 48.9, y = 41.6 })
    end
  end
  LevelingCodexDB, LevelingCodexCharDB = nil, nil
  S.login()
  local frame = questViewer()
  check(questText(frame, "Elite quest - Test Elite Bounty") and questText(frame, "Test Brute (elite)"),
    "a fresh character is asked at the elite pickup: " .. allText(frame))
  click(frame, "Skip")
  check(questText(frame, "Accept - A Threat Within"), "Skip passes the pickup and its hand-in: " .. allText(frame))
  click(frame, "Back")
  check(questText(frame, "Elite quest - Test Elite Bounty"), "Back asks again: " .. allText(frame))
  slash("quests")
  stepTool("Take it")
  check(questText(frame, "Accept - Test Elite Bounty"), "the Quests tab's Take it goes on to the pickup: " .. allText(frame))
end

-- Inside a dungeon: zoning in opens its guide (Settings > Open a dungeon's guide when you enter
-- it), each boss is a step with its tip, ticked off by ENCOUNTER_END or BOSS_KILL (or Next; never
-- the combat log, which Forever keeps from addons), the tracker focuses on the current boss, and
-- leaving goes back to the route.
function S.questBossSteps()
  MOCK.race, MOCK.level, MOCK.questMap = "Human", 20, nil
  MOCK.instanceName, MOCK.instanceID = "Deadmines", 36
  MOCK.party = true
  MOCK.partyMembers = { { name = "Ann", level = 20 } }
  MOCK.questLog = { { questID = 166, objectives = { { text = "Head of VanCleef: 0/1" } } } }
  LevelingCodexDB = { noDungeonOpen = true }
  S.login()
  local frame = questViewer()
  check(not questText(frame, "Boss - "), "with the setting off, entering keeps the route")
  LevelingCodexDB.noDungeonOpen = nil
  MOCK.instanceName, MOCK.instanceID = nil, nil
  MOCK.event("ZONE_CHANGED_NEW_AREA")
  MOCK.instanceName, MOCK.instanceID = "Deadmines", 36
  LevelingCodexCharDB.questPins = { 166 }
  MOCK.event("ZONE_CHANGED_NEW_AREA")
  check(questText(frame, "Boss - Rhahk'Zor")
    and chatHas("The Deadmines: the step window follows its guide"), "zoning in opens the guide at its first boss")
  check(questText(frame, "WATCH FOR") and questText(frame, "Slam"), "the tracker shows the current boss's tactics")
  check(not questText(frame, "UP NEXT") and not questText(frame, "TRACKING")
    and not questText(frame, "Ann (20)") and not questText(frame, "%"),
    "next steps, pins, party and route progress stay out of the boss tracker")
  check(questText(frame, "Pull him back to the group"), "the boss card leads with the fight's plan")
  check(questText(frame, "Then: Boss - Miner Johnson"), "one dim line names the next boss")
  check(not questText(frame, "ON THE WAY") and not questText(frame, "Head of VanCleef"),
    "the run's quest objectives stay out of the boss tracker")
  local target = _G.LevelingCodexQuestTarget
  check(target and target:GetAttribute("macrotext") == "/targetexact Rhahk'Zor", "the target button targets the boss")

  MOCK.event("ENCOUNTER_END", 2741, "Rhahk'Zor", 1, 5, 0)
  check(questText(frame, "Boss - Rhahk'Zor"), "a wipe (ENCOUNTER_END without success) changes nothing")
  MOCK.event("ENCOUNTER_END", 2741, "Rhahk'Zor", 1, 5, 1)
  check(questText(frame, "Boss - Miner Johnson"), "ENCOUNTER_END ticks the boss off")
  click(frame, "Skip rare")
  check(questText(frame, "Boss - Sneed's Shredder"), "Skip rare passes a rare that isn't there")
  MOCK.event("ENCOUNTER_END", 2742, "Sneed's Shredder", 1, 5, 1)
  check(questText(frame, "Boss - Gilnid"), "ENCOUNTER_END ticks the next boss off")
  MOCK.event("BOSS_KILL", 2743, "Gilnid")
  check(questText(frame, "Boss - Mr. Smite"), "BOSS_KILL ticks a boss off")
  MOCK.event("BOSS_KILL", 2744, "Captain Greenskin")
  check(questText(frame, "Boss - Mr. Smite"), "a boss killed out of order is ticked off, the current one stays")
  MOCK.event("ENCOUNTER_END", 2745, "Mr. Smite", 1, 5, 1)
  check(questText(frame, "Boss - Edwin VanCleef"), "the next boss skips one already down")
  check(target:GetAttribute("macrotext") == "/targetexact Edwin VanCleef", "the target button follows the boss")

  MOCK.instanceName, MOCK.instanceID = nil, nil
  MOCK.event("ZONE_CHANGED_NEW_AREA")
  check(not questText(frame, "Boss - "), "leaving the dungeon leaves the boss steps")
  MOCK.instanceName, MOCK.instanceID = "Deadmines", 36
  MOCK.event("ZONE_CHANGED_NEW_AREA")
  check(questText(frame, "Boss - Edwin VanCleef"), "running back in keeps the bosses already down")
end

-- Inside a dungeon the step window keeps to the step: no party, steps ahead, tracked quests or quests
-- nearby. Boss tactics go to party chat or a whisper, and show only to you when solo.
function S.dungeonFocusShare()
  MOCK.race, MOCK.level, MOCK.questMap = "Human", 20, nil
  MOCK.instanceName, MOCK.instanceID = "Deadmines", 36
  MOCK.party = true
  MOCK.partyMembers = { { name = "Ann", level = 20 } }
  S.login()
  local frame = questViewer()
  check(questText(frame, "Boss - Rhahk'Zor") and hasButton(frame, "Post tactics") and hasButton(frame, "Whisper tactics"),
    "a boss card offers both share buttons")
  MOCK.said = {}
  click(frame, "Post tactics")
  local said = MOCK.said
  check(#said >= 2 and said[1].channel == "PARTY" and said[1].text:find("^Rhahk'Zor tactics: Pull him back")
    and said[2].text == "- Slam: Healers keep the tank healthy through the stun.", "Post tactics sends the plan and each mechanic to party chat")
  for _, line in ipairs(said) do check(#line.text <= 255 and not line.text:find("[\128-\255]"), "chat lines are short ASCII") end
  MOCK.said = {}
  click(frame, "Whisper tactics")
  check(#MOCK.said == 0, "the whisper waits for a name")
  local copy = _G.LevelingCodexCopy
  if copy and copy.edit then copy.edit:SetText("Bo") end
  click(copy, "Whisper")
  check(#MOCK.said >= 2 and MOCK.said[1].channel == "WHISPER", "the whisper goes to one player")
  check(LevelingCodexDB.tacticsWhisper == "Bo", "the whisper name is kept for next time")
  MOCK.said = {}
  slash("tactics Cy")
  check(#MOCK.said >= 2 and MOCK.said[1].channel == "WHISPER", "/codex tactics Name whispers")
  -- every boss of both factions fits the chat limit
  for _, faction in ipairs({ "ALLIANCE", "HORDE" }) do
    for _, section in ipairs(LevelingCodexQuests[faction].sections) do
      for _, boss in ipairs(section.bosses or {}) do
        local lines = LevelingCodexCore.bossChatLines({ type = "boss", name = boss.name, text = boss.tip, abilities = boss.abilities })
        check(#lines >= 2, boss.name .. " has a plan and mechanics to share")
        for _, l in ipairs(lines) do check(#l <= 255, boss.name .. " fits a chat line") end
      end
    end
  end
  MOCK.party, MOCK.partyMembers = false, nil
  MOCK.said = {}
  click(frame, "Post tactics")
  check(#MOCK.said == 0 and chatHas("only shown here"), "solo, the tactics show only in your own chat")
  -- a non-boss step while inside: no party block, preview or tracking
  MOCK.party = true
  MOCK.partyMembers = { { name = "Ann", level = 20 } }
  LevelingCodexCharDB.questPins = { 166 }
  click(frame, "Back")
  check(not questText(frame, "UP NEXT") and not questText(frame, "TRACKING") and not questText(frame, "Ann (20)")
    and not hasButton(frame, "Post tactics"), "inside the dungeon other steps stay short too")
  LevelingCodexDB.noDungeonFocus = true
  MOCK.event("QUEST_LOG_UPDATE")
  check(questText(frame, "Ann (20)"), "the setting brings the party list back")
end

function S.questStockadeBossGuide()
  MOCK.race, MOCK.level, MOCK.questMap = "Human", 26, nil
  MOCK.instanceName, MOCK.instanceID = "Stormwind Stockade", 34
  MOCK.questLog = {
    { questID = 377, objectives = { { text = "Hand of Dextren Ward: 0/1" } } },
    { questID = 388, objectives = { { text = "Red Wool Bandana: 0/10" } } },
  }
  S.login()
  local frame = questViewer()
  check(questText(frame, "Boss - Targorr the Dread") and questText(frame, "0/5 bosses") and questText(frame, "Thrash")
    and not questText(frame, "Chain Lightning"), "the step window shows the current fight's mechanics")
  slash("quests")
  guidesView("Dungeons")
  click(win(), "The Stockade")
  check(questText(win(), "0/5 bosses") and questText(win(), "Thrash") and not questText(win(), "Chain Lightning"),
    "the inside page starts on one encounter")
  check(questTextStarts(frame, "Keep the tank topped up for sudden extra swings")
    and questTextStarts(win(), "Keep the tank topped up for sudden extra swings"),
    "both boss views put the response on its own line")
  click(win(), "Quest checklist")
  check(questText(win(), "INSIDE") and questText(win(), "The Color of Blood"),
    "the quest checklist still shows dungeon objectives during the run")
  click(win(), "Bosses in order")
  click(win(), "Next boss")
  check(questText(win(), "Shield Slam") and questText(frame, "Boss - Targorr the Dread"),
    "previewing Kam in the board leaves the followed boss alone")
  click(win(), "Current boss")
  MOCK.event("BOSS_KILL", 2757, "Kam Deepfury")
  check(questText(win(), "1/5 bosses") and questText(win(), "Thrash"), "a kill out of order counts without moving the current boss")
  MOCK.event("ENCOUNTER_END", 2756, "Targorr the Dread", 1, 5, 1)
  check(questText(win(), "2/5 bosses") and questText(win(), "Chain Lightning") and questText(frame, "Bloodlust"),
    "both views advance to Hamhock and show his abilities")
  MOCK.event("BOSS_KILL", 2758, "Hamhock")
  check(questText(frame, "Smoke Bomb"), "Bazil's card calls out his stun")
  MOCK.event("BOSS_KILL", 2760, "Bazil Thredd")
  check(questText(frame, "Skip rare if you don't see the boss") and hasButton(frame, "Skip rare")
    and hasButton(frame, "Mark defeated") and hasButton(win(), "Skip rare"), "Bruegal is clearly optional in both views")
  click(frame, "Compact")
  check(questText(frame, "Rare") and questText(frame, "WATCH FOR") and questText(frame, "Nearby prisoners")
    and questTextStarts(frame, "Clear them before pulling the rare")
    and hasButton(frame, "Skip rare"), "compact mode keeps the rare's tactics and skip control")
  click(frame, "Expand")
  click(win(), "Skip rare")
  check(questText(win(), "4/5 bosses") and questText(frame, "Intimidating Shout")
    and not questText(frame, "ON THE WAY"),
    "skipping Bruegal advances to the next fight's tactics without counting a kill")
  click(win(), "Previous boss")
  check(questText(win(), "Skipped") and questText(win(), "Bruegal Ironknuckle"), "the board records a skip")
  click(frame, "Back")
  check(hasButton(frame, "Mark defeated"), "Back lets the player revisit the rare")
  click(frame, "Mark defeated")
  check(questText(win(), "Defeated") and questText(frame, "Boss - Dextren Ward"),
    "a player who found Bruegal can record the kill manually")
  click(win(), "Current boss")
  MOCK.event("BOSS_KILL", 2759, "Dextren Ward")
  click(win(), "Inside")
  check(questText(win(), "5/5 bosses"), "the board retains the completed clear")
end

function S.questDungeonEncounterGuides()
  MOCK.race, MOCK.level, MOCK.questMap = "Human", 42, nil
  MOCK.instanceName, MOCK.instanceID = "Scarlet Monastery", 189
  S.login()
  local frame = questViewer()
  check(not questText(frame, "Boss - Interrogator Vishas"), "a shared map does not assume the Graveyard")
  MOCK.event("ENCOUNTER_START", 450, "High Inquisitor Whitemane", 1, 5)
  check(questText(frame, "Boss - High Inquisitor Fairbanks") and hasButton(frame, "Skip boss"),
    "a Cathedral encounter selects the wing and identifies Fairbanks as optional")
  click(frame, "Skip boss")
  check(questText(frame, "Boss - Mograine and Whitemane") and questText(frame, "Scarlet Resurrection")
    and questText(frame, "0/1 bosses"), "both phases are one encounter")
  MOCK.event("BOSS_KILL", nil, "Scarlet Commander Mograine")
  check(questText(frame, "Boss - Mograine and Whitemane"), "Mograine's first fall does not finish the encounter")
  MOCK.event("ENCOUNTER_END", 450, "High Inquisitor Whitemane", 1, 5, 1)
  check(not questText(frame, "Boss - Mograine and Whitemane"), "the successful encounter advances both phases")
  MOCK.event("ENCOUNTER_START", 446, "Houndmaster Loksey", 1, 5)
  check(questText(frame, "Boss - Houndmaster Loksey") and questText(frame, "Bloodlust"), "another wing selects its own boss guide")
  click(frame, "Return to leveling")
  MOCK.event("BOSS_KILL", 446, "Houndmaster Loksey")
  check(not questText(frame, "Boss - Arcanist Doan"), "leaving the guide prevents an encounter from reopening it")

  MOCK.instanceName, MOCK.instanceID = "Uldaman", 70
  MOCK.event("ZONE_CHANGED_NEW_AREA")
  check(questText(frame, "Boss - Revelosh") and questText(frame, "Chain Lightning"), "Alliance Uldaman has ability notes")
  MOCK.event("BOSS_KILL", 547, "Alternate encounter name")
  check(questText(frame, "Boss - The Lost Dwarves") and questText(frame, "1/8 bosses"), "the numeric encounter ID advances the Alliance guide")

  MOCK.instanceName, MOCK.instanceID = "Dire Maul: North", 429
  MOCK.event("ZONE_CHANGED_NEW_AREA")
  check(questText(frame, "Tribute run: leave Mol'dar alive") and questText(frame, "0/1 bosses"), "the named wing opens with Tribute instructions")
  for _ = 1, 6 do click(frame, "Skip boss") end
  check(questText(frame, "Boss - King Gordok") and questText(frame, "Mortal Strike")
    and questText(frame, "0/1 bosses"), "Tribute skips all six optional fights and keeps the required boss")

  MOCK.instanceName, MOCK.instanceID = "Alcaz Prison", 2994
  MOCK.event("ZONE_CHANGED_NEW_AREA")
  for _, id in ipairs({ 3410, 3403, 3418 }) do MOCK.event("BOSS_KILL", id) end
  check(questText(frame, "Boss - Blazeroar") and questText(frame, "becomes a dragon at 30% health"),
    "the fight card explains Blazeroar's phase transition")

  MOCK.instanceName, MOCK.instanceID = "Blackmaw Hold", 2974
  MOCK.event("ZONE_CHANGED_NEW_AREA")
  MOCK.event("BOSS_KILL", 3316)
  check(questText(frame, "Boss - Bonesnout the Unbroken") and questText(frame, "four Legashi Ritualists"),
    "the fight card explains how to remove Bonesnout's damage reduction before the pull")
  MOCK.event("BOSS_KILL", 3322)
  click(frame, "Skip rare")
  MOCK.event("BOSS_KILL", 3315)
  click(frame, "Skip rare")
  MOCK.event("BOSS_KILL", 3327)
  check(questText(frame, "Boss - Blackmaw Behemoth") and questText(frame, "focus Clawbert first"),
    "the fight card names the priority target")
end

-- A step's `path`: the arrow leads through the way in, in order, then to the step's own spot;
-- a position the client reports on the continent map still counts.
function S.questEntrancePath()
  local northshire
  for _, section in ipairs(LevelingCodexQuests.ALLIANCE.sections) do
    if section.id == "northshire" then northshire = section end
  end
  table.insert(northshire.steps, 1, { type = "goto", text = "Go down the tunnel to the cave.", map = 1429,
    x = 52, y = 47, path = { { 48, 43 }, { 50, 45 } } })
  MOCK.questX, MOCK.questY = 40, 40
  S.login()
  local frame, arrow = questViewer(), LevelingCodexQuestArrow
  MOCK.advance(0.5)
  check(questText(frame, "Go down the tunnel") and questText(arrow, "(way in 1 of 2)"), "a path starts at its first point")
  MOCK.questX, MOCK.questY = 48, 43
  MOCK.advance(0.5)
  check(questText(arrow, "(way in 2 of 2)"), "reaching a point leads on to the next")
  MOCK.questMap, MOCK.questX, MOCK.questY = 1415, 46.02, 70.09 -- Elwynn 50, 45 on the continent map
  MOCK.advance(0.5)
  check(not questText(arrow, "way in") and questText(arrow, " yd"),
    "a point reached on the continent map counts; then the step's own spot")
end

-- The pace card: XP per hour, time to level, where this level's XP came from, finished levels.
function S.paceCard()
  MOCK.level, MOCK.xp, MOCK.xpMax, MOCK.rested = 5, 400, 1000, 150
  local function rec(seconds, xp, q, k, quests, kills)
    return { seconds = seconds, xp = xp, questXP = q, killXP = k, rested = 0, quests = quests, kills = kills, deaths = 0,
      goldIn = {}, goldOut = {} }
  end
  -- what an earlier session (or a /reload) saved
  LevelingCodexCharDB = { stats = { version = 1, zones = {}, totals = { goldIn = {}, goldOut = {} },
    levels = { [3] = rec(0, 0, 0, 0, 0, 0), [4] = rec(3900, 900, 600, 250, 4, 9), [5] = rec(1800, 300, 200, 100, 2, 3) } } }
  LevelingCodexCharDB.stats.levels[5].rested = 1200
  S.login()
  MOCK.event("CHAT_MSG_COMBAT_XP_GAIN", "Kobold Vermin dies, you gain 50 experience.")
  MOCK.xp = 450
  MOCK.event("PLAYER_XP_UPDATE", "player")
  slash("")
  click(win(), "This Level")
  if MOCK.minimal then check(questText(win(), "YOUR PACE"), "the card shows without the XP calls"); return end
  check(questText(win(), "Level 5: 450 / 1,000 XP") and questText(win(), "Level 6 in about"), "the XP bar's figures")
  check(questText(win(), "30 min on this level (all sessions)"), "time on the level survives a reload")
  check(questText(win(), "XP per hour this session, 1,200 rested XP on this level"), "the rested figure says what it counts")
  check(questText(win(), "Quests 200 XP, 2 turned in") and questText(win(), "Kills 150 XP, 4 kills"), "XP by source")
  check(questText(win(), "Level 4") and questText(win(), "1 h 5 min, 4 quests, 9 kills"), "the last levels")
  click(win(), ">")
  check(questText(win(), "Level 4") and not questText(win(), "Level 5"),
    "above your level, the last levels are still the ones you finished")
  click(win(), "<")
  click(win(), "<")
  click(win(), "<")
  check(questText(win(), "0 min on this level"), "an empty record draws without dividing by zero")
  click(win(), "<")
  check(questText(win(), "No stats for level 2 yet."), "a level without stats says so")
end

function S.paceCardLost()
  slash("")
  click(win(), "This Level")
  check(questText(win(), "since you logged in"), "without saved data the card says what it counts")
end

function S.questCorpse()
  S.login()
  local arrow = _G.LevelingCodexQuestArrow
  MOCK.ghost, MOCK.corpse = true, { 1429, 50, 50 }
  MOCK.advance(0.5)
  check(arrow:IsShown() and questText(arrow, "Your corpse - "), "a ghost's arrow leads to the corpse")
  MOCK.questX, MOCK.questY = 50, 50.2
  MOCK.advance(0.5)
  check(questText(arrow, "Your corpse is here"), "the arrow says when you reach the corpse")
  MOCK.corpse = nil
  MOCK.advance(0.5)
  check(questText(arrow, "Return to your corpse"), "a corpse the client can't place still gets a hint")
  MOCK.ghost = false
  MOCK.advance(0.5)
  check(not questText(arrow, "corpse"), "alive again, the arrow leads to the step")
end

function S.questGossip()
  S.login()
  local frame = questViewer()
  check(questText(frame, "Accept - A Threat Within"), "fresh route starts with an accept")
  MOCK.gossipAvailable = { { questID = 999, title = "Other" }, { questID = 783, title = "A Threat Within" } }
  MOCK.event("GOSSIP_SHOW")
  check(MOCK.gossipPicked == nil, "gossip is left alone while auto-accept is off")
  LevelingCodexDB.questAutoAccept = true
  MOCK.alt = true
  MOCK.event("GOSSIP_SHOW")
  check(MOCK.gossipPicked == nil, "holding Alt keeps the gossip list")
  MOCK.alt = false
  MOCK.event("GOSSIP_SHOW")
  check(MOCK.gossipPicked == 783, "auto-accept picks the guide quest from a gossip list")
  MOCK.greetingAvailable = { { title = "Other", questID = 999 }, { title = "A Threat Within" } }
  MOCK.event("QUEST_GREETING")
  check(MOCK.greetingPicked == 2, "auto-accept picks the guide quest from a greeting by title")
  local played
  local original = PlaySound
  PlaySound = function(id) played = id end
  MOCK.questLog = { { questID = 783 } }
  MOCK.event("QUEST_ACCEPTED", 1, 783)
  check(played, "a step the game finishes plays a sound")
  played = nil
  click(frame, "Next")
  check(not played, "Next stays quiet")
  PlaySound = original
end

-- quest tracker side by side: its auto-questing and hold-back key take precedence over the Codex's.
function S.questIntegrationAuto()
  S.login()
  local frame = questViewer()
  check(questText(frame, "Accept - A Threat Within"), "fresh route starts with an accept")
  LevelingCodexDB.questAutoAccept = true
  MOCK.gossipAvailable = { { questID = 783, title = "A Threat Within" } }
  Questie = {} -- loaded, settings not built yet
  MOCK.event("GOSSIP_SHOW")
  check(MOCK.gossipPicked == 783, "quest tracker without settings leaves auto-accept to the Codex")
  MOCK.gossipPicked = nil
  MOCK.makeQuestProvider({ autoAccept = true })
  MOCK.event("GOSSIP_SHOW")
  check(MOCK.gossipPicked == nil, "quest tracker's auto-accept handles gossip lists")
  MOCK.interactionQuest = 783
  MOCK.event("QUEST_DETAIL")
  check(not MOCK.questAccepted, "quest tracker's auto-accept handles the quest window")
  MOCK.makeQuestProvider({ legacyAccept = true })
  MOCK.event("GOSSIP_SHOW")
  check(MOCK.gossipPicked == nil, "an older quest tracker's autoaccept counts too")
  slash("quests")
  click(win(), "Settings")
  click(win(), "Questing")
  check(questText(win(), "Your quest tracker's auto-accept is on and handles quest pickups."), "the tickbox says quest tracker handles it")

  MOCK.makeQuestProvider({}) -- auto-accept off, key Shift
  click(win(), "Settings")
  local box = findButton(win(), function(l) return l == "Auto-accept the current guide quest" end)
  MOCK.fire(box, "OnEnter")
  check(table.concat(GameTooltip._lines or {}, " "):find("Hold Alt or Shift to stop it.", 1, true),
    "the tooltip names quest tracker's key")
  MOCK.shift = true
  MOCK.event("GOSSIP_SHOW")
  MOCK.event("QUEST_DETAIL")
  check(MOCK.gossipPicked == nil and not MOCK.questAccepted, "quest tracker's key holds the Codex back")
  MOCK.shift, MOCK.alt = false, true
  MOCK.event("QUEST_DETAIL")
  check(not MOCK.questAccepted, "Alt holds back the quest window too")
  MOCK.alt = false
  MOCK.event("QUEST_DETAIL")
  check(MOCK.questAccepted == 783, "the Codex accepts when quest tracker's auto-accept is off and no key is held")
  MOCK.chat = {}
  slash("debug")
  check(chatHas("quest tracker: loaded %(version .-%), auto%-accept off, auto%-complete off, key Shift"),
    "debug reports quest tracker's settings")

  local objective = { text = "Speak to McBride 1/1", numFulfilled = 1, numRequired = 1, finished = true }
  MOCK.questLog = { { questID = 783, title = "A Threat Within", objectives = { objective } } }
  MOCK.event("QUEST_ACCEPTED", 783)
  MOCK.event("QUEST_LOG_UPDATE")
  LevelingCodexDB.questAutoTurnin, MOCK.questChoices = true, 0
  MOCK.makeQuestProvider({ autocomplete = true })
  MOCK.event("QUEST_COMPLETE")
  check(not MOCK.questRewarded, "quest tracker's auto-complete handles turn-ins")
  click(win(), "Settings")
  check(questText(win(), "Your quest tracker's auto-complete is on and handles quest turn-ins."), "the turn-in tickbox says so")
  MOCK.makeQuestProvider({})
  MOCK.event("QUEST_COMPLETE")
  check(MOCK.questRewarded == 783, "the Codex turns in when quest tracker's auto-complete is off")
end

-- quest tracker side by side: the step window sits beside external quest tracker until you move it.
function S.questIntegrationTracker()
  S.login()
  local viewer = questViewer()
  local p, rel, rp, x, y = viewer:GetPoint()
  check(p == "RIGHT" and rel == UIParent and x == -48 and y == 80, "default spot without quest tracker")
  MOCK.makeQuestProvider({ cx = 1700 }) -- quest tracker builds its tracker after login
  MOCK.event("QUEST_LOG_UPDATE")
  p, rel, rp, x, y = viewer:GetPoint()
  check(p == "TOPRIGHT" and rel == Questie_BaseFrame and rp == "TOPLEFT" and x == -12 and y == -40,
    "beside a right-hand tracker, on its left")
  MOCK.chat = {}
  slash("debug")
  check(chatHas("Step window: beside external quest tracker"), "debug names the placement")
  Questie_BaseFrame._cx = 200
  MOCK.event("QUEST_LOG_UPDATE")
  p, rel, rp, x, y = viewer:GetPoint()
  check(p == "TOPLEFT" and rel == Questie_BaseFrame and rp == "TOPRIGHT" and x == 58 and y == -40,
    "beside a left-hand tracker, on its right, clear of the item and target buttons")
  Questie_BaseFrame.GetCenter = function() return nil end
  MOCK.event("QUEST_LOG_UPDATE")
  check(select(2, viewer:GetPoint()) == UIParent, "a tracker without a position yet is ignored")
  Questie_BaseFrame.GetCenter = nil
  Questie_BaseFrame:Hide()
  MOCK.event("QUEST_LOG_UPDATE")
  p, rel, rp, x, y = viewer:GetPoint()
  check(p == "RIGHT" and rel == UIParent and x == -48 and y == 80, "a hidden tracker restores the default spot")
  MOCK.drag(viewer, -30, 0)
  Questie_BaseFrame:Show()
  MOCK.event("QUEST_LOG_UPDATE")
  p, rel, rp, x, y = viewer:GetPoint()
  check(rel == UIParent and x == -78, "a dragged position wins over external quest tracker")
  MOCK.chat = {}
  slash("debug")
  check(chatHas("Step window: saved position"), "debug names the saved position")
end

-- external quest tracker changing without a quest event, in combat, and an anchor the client refuses.
function S.questIntegrationTrackerLive()
  S.login()
  local viewer = questViewer()
  MOCK.makeQuestProvider({ cx = 1700 })
  MOCK.advance(0.25)
  check(select(2, viewer:GetPoint()) == Questie_BaseFrame, "a tracker shown without a quest event is noticed on the next tick")
  MOCK.combat = true
  MOCK.event("PLAYER_REGEN_DISABLED")
  Questie_BaseFrame:Hide()
  MOCK.event("QUEST_LOG_UPDATE")
  MOCK.advance(0.25)
  check(select(2, viewer:GetPoint()) == Questie_BaseFrame, "the window stays put in combat")
  MOCK.combat = false
  MOCK.event("PLAYER_REGEN_ENABLED")
  MOCK.advance(0.25)
  local p, rel, _, x, y = viewer:GetPoint()
  check(p == "RIGHT" and rel == UIParent and x == -48 and y == 80, "after combat it moves to the default spot")
  Questie_BaseFrame:ClearAllPoints()
  Questie_BaseFrame:SetPoint("TOP", viewer, "BOTTOM") -- anchoring to it would now be a loop
  Questie_BaseFrame:Show()
  MOCK.advance(0.25)
  check(select(2, viewer:GetPoint()) == UIParent, "an anchor the client refuses leaves the window in its default spot")
  MOCK.chat = {}
  slash("debug")
  check(chatHas("Step window: default spot"), "debug says where the window is")
end

-- quest database fixture: Kobold Camp Cleanup (7) in Elwynn; see the plan's test geometry.
local function koboldDB(opts)
  opts = opts or {}
  MOCK.makeQuestDataProvider({
    contract = opts.contract, noZones = opts.noZones,
    quests = { [7] = { objectives = opts.objectives or { [1] = { { 6, nil, 0 }, { 257, nil, 0 }, { 999, nil, 0 } } } } },
    npcs = {
      [6] = { name = "Kobold Vermin", spawns = {
        [12] = { { 50.0, 38.0 }, { 47.0, 34.0 }, { 48.9, 40.6, 5 }, { 48.8, 54.0 } },
        [40] = { { 48.8, 44.0 } } } },
      [257] = { name = "Kobold Worker", spawns = { [12] = { { 44.0, 36.4 } } } },
      [999] = { name = "Ghost" },
    },
    objects = opts.objects, items = opts.items,
  })
end

function S.questIntegrationDB()
  S.login()
  slash("quests")
  click(win(), "Settings")
  click(win(), "Map and arrow")
  check(not questText(win(), "Point the arrow at the nearest objective"), "no setting without quest database")
  MOCK.chat = {}
  slash("debug")
  check(chatHas("quest tracker: not loaded") and chatHas("quest database: not installed"), "debug names what is missing")
  koboldDB({ contract = 0 })
  MOCK.chat = {}
  slash("debug")
  check(chatHas("quest database: off %(contract check failed%)"), "an incompatible quest database is refused")
  koboldDB({ noZones = true })
  MOCK.chat = {}
  slash("debug")
  check(chatHas("quest database: off %(no zone table%)"), "quest database without its zone table is refused")
  koboldDB()
  MOCK.chat = {}
  slash("debug")
  check(chatHas("quest database: contract 4 %(baked%), 2 zone maps, arrow: "), "a usable quest database is reported")
  click(win(), "Settings")
  click(win(), "Map and arrow")
  check(questText(win(), "Point the arrow at the nearest objective"), "the setting shows with quest database")
end

function S.questIntegrationMinimal()
  MOCK.makeQuestProvider({ autoAccept = true })
  koboldDB()
  S.login()
  slash("quests")
  click(win(), "Settings")
  MOCK.event("GOSSIP_SHOW")
  MOCK.event("QUEST_DETAIL")
  MOCK.chat = {}
  slash("debug")
  check(chatHas("quest tracker: loaded") and chatHas("quest database: contract 4"), "the quest tracker block works on a minimal client")
end

-- The last-mile arrow: Kobold Camp Cleanup's camp is at (48.8, 36.4) in Elwynn.
local function koboldCamp(objectives, x, y)
  MOCK.questDone[783], MOCK.questDone[5261], MOCK.questDone[33] = true, true, true
  MOCK.questLog = { { questID = 7, objectives = objectives } }
  MOCK.questMap, MOCK.questX, MOCK.questY = 1429, x, y
  S.login()
end

local function moveTo(x, y)
  MOCK.questX, MOCK.questY = x, y
  MOCK.advance(0.25)
end

function S.questIntegrationNearest()
  koboldDB()
  local vermin = { text = "Kobold Vermin 4/10", finished = false }
  koboldCamp({ vermin }, 48.8, 50.0)
  local arrow = LevelingCodexQuestArrow
  local art = arrow:GetRegions()
  check(questText(arrow, "315 yd") and not questText(arrow, "Kobold Vermin"), "outside the camp the arrow leads to the camp")
  moveTo(48.8, 44.0)
  check(questText(arrow, "Kobold Vermin - 145 yd"), "inside the camp: the nearest unphased spawn on this map")
  MOCK.chat = {}
  slash("debug")
  check(chatHas("arrow: inside the camp, 2 spawns, nearest Kobold Vermin"), "debug reports the candidates")
  moveTo(48.8, 48.0)
  check(questText(arrow, "Kobold Vermin - 235 yd"), "still inside before CAMP_LEAVE; spawns past SPAWN_RANGE ignored")
  moveTo(48.8, 50.0)
  check(questText(arrow, "315 yd"), "leaving the camp returns to the camp point")
  moveTo(48.8, 48.0)
  check(questText(arrow, "268 yd"), "no re-entry before CAMP_ENTER")
  moveTo(50.0, 38.5)
  check(questText(arrow, "Kobold Vermin nearby") and not art:IsShown(), "next to a spawn: nearby, no arrow art")
  moveTo(48.8, 44.0)
  LevelingCodexDB.noNearestSpawn = true
  MOCK.advance(0.25)
  check(questText(arrow, "176 yd") and not questText(arrow, "Kobold Vermin"), "the setting turns it off")
  LevelingCodexDB.noNearestSpawn = nil
  local worker = { text = "Kobold Worker 0/5", finished = false }
  MOCK.questLog = { { questID = 7, objectives = { vermin, worker } } }
  MOCK.event("QUEST_LOG_UPDATE")
  moveTo(48.8, 44.0)
  check(questText(arrow, "Kobold Vermin - 145 yd"), "two objectives: the nearest of both")
  vermin.text, vermin.finished = "Kobold Vermin 10/10", true
  MOCK.event("QUEST_LOG_UPDATE")
  MOCK.advance(0.25)
  check(questText(arrow, "Kobold Worker - 242 yd"), "a finished objective drops its spawns")
  MOCK.questLog = { { questID = 7, objectives = { { text = "Gnoll Pelt 0/5", finished = false } } } }
  MOCK.event("QUEST_LOG_UPDATE")
  MOCK.advance(0.25)
  check(questText(arrow, "Kobold Vermin - 145 yd"), "no name match: every objective counts, spawnless ones skipped")
  MOCK.questDone[7], MOCK.questLog = true, {}
  MOCK.event("QUEST_TURNED_IN", 7)
  MOCK.advance(0.25)
  check(not questText(arrow, "Kobold Vermin"), "a new step drops the old nearest target")
end

function S.questIntegrationNearestFallback()
  koboldDB()
  koboldCamp({ { text = "Kobold Vermin 10/10", finished = true }, { text = "Gnoll Pelt 0/5", finished = false } }, 48.8, 44.0)
  check(questText(LevelingCodexQuestArrow, "Kobold Worker - 242 yd"), "the wide fallback leaves out finished objectives")
end

function S.questIntegrationNearestItem()
  koboldDB({
    objectives = { [3] = { { 1001, nil, 0 } } },
    items = { [1001] = { name = "Large Candle", npcDrops = { 6 }, objectDrops = { 50 } } },
    objects = { [50] = { name = "Candle Box", spawns = { [12] = { { 47.5, 42.0 } } } } },
  })
  koboldCamp({ { text = "Large Candle: 2/8", finished = false } }, 48.8, 44.0)
  local arrow = LevelingCodexQuestArrow
  check(questText(arrow, "Candle Box - 65 yd"), "item objectives lead to whatever drops them")
  moveTo(47.5, 42.5)
  check(questText(arrow, "Candle Box nearby"), "nearby an item source")
end

function S.questIntegrationNearestPart()
  MOCK.makeQuestDataProvider({
    quests = { [92745] = { objectives = { [1] = { { 1101, nil, 0 }, { 1102, nil, 0 } } } } },
    npcs = {
      [1101] = { name = "Kobold Digger", spawns = { [40] = { { 46.5, 22.0 } } } },
      [1102] = { name = "Riverpaw Miner", spawns = { [40] = { { 45.3, 22.5 } } } },
    },
  })
  MOCK.level, MOCK.questMap, MOCK.questX, MOCK.questY = 15, 1436, 45.3, 22.0
  for _, section in ipairs(LevelingCodexQuests.ALLIANCE.sections) do
    if section.id == "westfall" then
      for _, step in ipairs(section.steps) do
        if step.quest == 92745 then break end
        if step.quest then MOCK.questDone[step.quest] = true end
      end
    end
  end
  MOCK.questLog = { { questID = 92745, objectives = {
    { text = "Kobold Diggers 0/4", finished = false }, { text = "Riverpaw Miners 0/6", finished = false } } } }
  S.login()
  slash("quests")
  stepTool("Resume active quest")
  MOCK.advance(0.25)
  local arrow = LevelingCodexQuestArrow
  check(questText(arrow, "Kobold Digger - 42 yd") and not questText(arrow, "Riverpaw"),
    "an objective-part step only uses its own objective")
end

-- Deferred review minors, one scenario each.
function S.questIntegrationNearestCleared()
  koboldDB()
  koboldCamp({ { text = "Kobold Vermin 4/10", finished = false } }, 48.8, 44.0)
  local arrow = LevelingCodexQuestArrow
  check(questText(arrow, "Kobold Vermin - 145 yd"), "the nearest spawn first")
  moveTo(50.0, 38.5)
  check(questText(arrow, "Kobold Vermin nearby"), "standing at the spawn")
  moveTo(48.8, 44.0)
  check(questText(arrow, "Kobold Vermin - 240 yd"), "a spawn you just visited is skipped")
  MOCK.advance(90)
  check(questText(arrow, "Kobold Vermin - 145 yd"), "it counts again after 90 seconds")
end

function S.questIntegrationArrowClamp()
  S.login()
  local _, _, top = questViewer():GetClampRectInsets()
  check(top and top >= 76, "the screen clamp keeps the arrow above the window on screen")
end

function S.questIntegrationNearestRetext()
  koboldDB()
  local line = { text = "", finished = false } -- objective text not loaded yet
  koboldCamp({ line }, 48.8, 44.0)
  local arrow = LevelingCodexQuestArrow
  check(questText(arrow, "Kobold Vermin - 145 yd"), "no text yet: the wide search")
  line.text = "Kobold Worker 0/5"
  MOCK.event("QUEST_LOG_UPDATE")
  MOCK.advance(0.25)
  check(questText(arrow, "Kobold Worker - 242 yd"), "the objective text arriving narrows the search")
end

function S.questIntegrationNearestLateData()
  local quests = {}
  MOCK.makeQuestDataProvider({ quests = quests, npcs = { [6] = { name = "Kobold Vermin", spawns = { [12] = { { 50.0, 38.0 } } } } } })
  koboldCamp({ { text = "Kobold Vermin 4/10", finished = false } }, 48.8, 44.0)
  local arrow = LevelingCodexQuestArrow
  check(questText(arrow, "176 yd"), "no quest database objectives yet: today's arrow")
  quests[7] = { objectives = { [1] = { { 6, nil, 0 } } } }
  MOCK.advance(5)
  check(questText(arrow, "Kobold Vermin - 145 yd"), "an empty spawn list is looked up again after 5 seconds")
end

function S.questIntegrationRecheck()
  koboldDB({ contract = 0 })
  koboldCamp({ { text = "Kobold Vermin 4/10", finished = false } }, 48.8, 44.0)
  local arrow = LevelingCodexQuestArrow
  check(questText(arrow, "176 yd"), "a refused contract keeps today's arrow")
  LibQuestieDB.RequireContract = function() return true end -- quest database finished starting up
  MOCK.advance(10)
  check(questText(arrow, "Kobold Vermin - 145 yd"), "quest database is checked once more after 10 seconds")
end

function S.questIntegrationNearestEmptyText()
  koboldDB({ objectives = { [1] = { { 6, "", 0 } } } })
  koboldCamp({ { text = "Kobold Vermin 4/10", finished = false } }, 48.8, 44.0)
  check(questText(LevelingCodexQuestArrow, "Kobold Vermin - 145 yd"), "an empty objective text falls back to the NPC's name")
end

function S.questIntegrationNearestEmptyName()
  MOCK.makeQuestDataProvider({ quests = { [7] = { objectives = { [1] = { { 6, "Kobold Vermin", 0 } } } } },
    npcs = { [6] = { name = "", spawns = { [12] = { { 50.0, 38.0 } } } } } })
  koboldCamp({ { text = "Kobold Vermin 4/10", finished = false } }, 48.8, 44.0)
  check(questText(LevelingCodexQuestArrow, "Kobold Vermin - 145 yd"), "an empty NPC name falls back to the objective's")
end

function S.questIntegrationNearestNoRows()
  koboldDB()
  koboldCamp({}, 48.8, 44.0) -- the log gives no objective lines
  check(questText(LevelingCodexQuestArrow, "Kobold Vermin - 145 yd"), "no objective lines: the wide search")
end

function S.questIntegrationNearestNoScale()
  koboldDB()
  koboldCamp({ { text = "Kobold Vermin 4/10", finished = false } }, 48.8, 44.0)
  LevelingCodexQuests.ALLIANCE.extents[1429] = nil
  MOCK.advance(0.25)
  MOCK.chat = {}
  slash("debug")
  -- Without the route's size for the map the client's own world table gives it (QuestFlightData.lua).
  check(not chatHas("arrow: no map scale") and questText(LevelingCodexQuestArrow, "Kobold Vermin - 145 yd"),
    "a map the route has no size for still gets one from the world table")
end

function S.questIntegrationNearestRoundTrip()
  koboldDB()
  koboldCamp({ { text = "Kobold Vermin 4/10", finished = false } }, 48.8, 44.0)
  local frame, arrow = questViewer(), LevelingCodexQuestArrow
  moveTo(48.8, 48.0)
  check(questText(arrow, "Kobold Vermin - 235 yd"), "inside the camp")
  click(frame, "Next")
  MOCK.advance(0.25)
  click(frame, "Back")
  MOCK.advance(0.25)
  check(questText(arrow, "268 yd"), "leaving the step and coming back starts outside the camp")
end

function S.questIntegrationNearestError()
  koboldDB()
  MOCK.questDataError = true
  koboldCamp({ { text = "Kobold Vermin 4/10", finished = false } }, 48.8, 44.0)
  local arrow = LevelingCodexQuestArrow
  check(questText(arrow, "176 yd") and not questText(arrow, "Kobold Vermin"), "a read error keeps today's arrow")
  MOCK.chat = {}
  slash("debug")
  check(chatHas("quest database: off %(read failed"), "debug names the read error")
  MOCK.questDataError = false
  MOCK.advance(0.25)
  check(questText(arrow, "176 yd"), "no retry straight away")
  MOCK.advance(10)
  check(questText(arrow, "Kobold Vermin - 145 yd"), "one retry after 10 seconds")
  MOCK.questDataError = true
  MOCK.questLog = { { questID = 7, objectives = { { text = "Kobold Vermin 4/10", finished = false },
    { text = "Kobold Worker 0/5", finished = false } } } }
  MOCK.event("QUEST_LOG_UPDATE")
  MOCK.advance(0.25)
  MOCK.questDataError = false
  MOCK.advance(15)
  check(questText(arrow, "176 yd"), "a second read error turns it off for the session")
end

function S.questFlights()
  MOCK.race, MOCK.level, MOCK.questMap = "Skyborne", 18, 1433
  LevelingCodexCharDB = { questFlights = { ["Darkshire, Duskwood"] = true } }
  C_TaxiMap = { GetTaxiNodesForMap = function(map)
    if map == 1415 then return { { name = "Lakeshire, Redridge", isUndiscovered = false },
      { name = "Darkshire, Duskwood", isUndiscovered = true } } end
  end }
  S.login()
  check(not questText(questViewer(), "Flight path - Lakeshire, Redridge"), "a flight path the game lists as known is skipped")
  check(LevelingCodexCharDB.questFlights == nil or not LevelingCodexCharDB.questFlights["Darkshire, Duskwood"],
    "the client clears a path falsely remembered by an older version")
  C_TaxiMap = nil
end

function S.questDuskwood()
  MOCK.race, MOCK.level, MOCK.questMap, MOCK.bind = "Skyborne", 23, 1431, "Lakeshire"
  S.login()
  local frame = questViewer()
  check((questText(frame, "Duskwood") and questText(frame, "Levels 21-27")), "a level 23 in Duskwood starts the Duskwood section")
  check(questText(frame, "Flight path - Darkshire, Duskwood"), "Duskwood starts at the Darkshire flight path")
  MOCK.bind = "Darkshire"
  MOCK.event("HEARTHSTONE_BOUND")
  click(frame, "Next")
  check(questText(frame, "Accept - The Totem of Infliction"), "Darkshire starts with the first pickups, Madame Eva by the flight master")
end

function S.questDuskwoodDagger()
  MOCK.race, MOCK.level, MOCK.questMap, MOCK.bind = "Skyborne", 24, 1431, "Darkshire"
  LevelingCodexCharDB = { questFlights = { ["Darkshire, Duskwood"] = true } }
  MOCK.questDone[56] = true
  for _, id in ipairs({ 163, 164, 165, 57, 101, 96139 }) do
    MOCK.questLog[#MOCK.questLog + 1] = { questID = id }
  end
  S.login()
  local frame = questViewer()
  check(questText(frame, "Accept - Eight-Legged Menaces") and not questText(frame, "Accept - Ira's Dagger"),
    "the west loop starts without waiting for a rare drop")
  MOCK.bags[281143] = 1
  MOCK.event("BAG_UPDATE_DELAYED")
  check(questText(frame, "Accept - Ira's Dagger") and questText(frame, "from your bags"),
    "looting the dagger adds its pickup on the west loop")
  click(frame, "Next")
  check(questText(frame, "Accept - Eight-Legged Menaces") and not questText(frame, "Accept - Ira's Dagger"),
    "skipping the dagger keeps the main spider circuit available")
end

function S.questDuskwoodHandoff()
  MOCK.level, MOCK.questMap, MOCK.questX, MOCK.questY = 25, 1431, 23.8, 36.5
  for _, section in ipairs(LevelingCodexQuests.ALLIANCE.sections) do
    if section.id == "duskwood" then
      for _, step in ipairs(section.steps) do
        if step.quest and step.quest ~= 133 then MOCK.questDone[step.quest] = true end
      end
    end
  end
  MOCK.questLog = { { questID = 133, objectives = { { text = "Ghoul Ribs 6/7" } } } }
  S.login()
  slash("quests")
  stepTool("Resume active quest")
  local frame = questViewer()
  check(questText(frame, "Ghoul Ribs 6/7"), "resume the final Duskwood quest")
  MOCK.questDone[133], MOCK.questLog = true, {}
  MOCK.event("QUEST_TURNED_IN", 133)
  check(questText(frame, "Reach level 26 for Wetlands"), "an underleveled handoff shows the catch-up step")
  MOCK.level = 26
  MOCK.event("PLAYER_LEVEL_UP", 26)
  check(questText(frame, "Hearth to Darkshire") and questText(frame, "Felicia Maline") and questText(frame, "flight to Stormwind"),
    "at level 26 the route names the return, flight master and onward flight")
end

function S.questRaleighDirections()
  MOCK.level, MOCK.questMap, MOCK.questX, MOCK.questY = 39, 1424, 51.47, 58.35
  MOCK.questDone[261] = true
  MOCK.questLog = { { questID = 1052, isComplete = true } }
  S.login()
  slash("quests")
  stepTool("Resume active quest")
  local frame = questViewer()
  check(questText(frame, "Turn in - Down the Scarlet Path"), "resume at Raleigh's turn-in: " .. allText(frame))
  check(questText(frame, "upstairs inside the Southshore inn"), "Raleigh's visible directions say to enter and go upstairs")
  local copies = 0
  for _, section in ipairs(LevelingCodexQuests.ALLIANCE.sections) do
    for _, step in ipairs(section.steps) do
      if step.quest == 1052 and step.type == "turnin" then
        check(step.text:find("upstairs inside the Southshore inn", 1, true), section.id .. " gives the indoor directions")
        copies = copies + 1
      end
    end
  end
  check(copies >= 2, "the outdoor route and the monastery checklist both give directions")
end

function S.questMazenDirections()
  local pickup, handIn
  for _, section in ipairs(LevelingCodexQuests.ALLIANCE.sections) do
    if section.id == "swamp-38" then
      for _, step in ipairs(section.steps) do
        if step.quest == 1363 and step.type == "accept" then pickup = step end
        if step.quest == 1363 and step.type == "turnin" then handIn = step end
      end
    end
  end
  check(pickup and pickup.text:find("library by the Mage Quarter canal", 1, true),
    "the Mazen pickup directs the player to the library")
  check(handIn and handIn.text:find("upstairs", 1, true),
    "the hand-in tells the player how to reach Dellis")
end

function S.questLevelingAuditRoutes()
  local function section(faction, id)
    for _, entry in ipairs(LevelingCodexQuests[faction].sections) do
      if entry.id == id then return entry.steps end
    end
    error("missing route " .. id)
  end
  local function find(steps, quest, kind)
    for index, step in ipairs(steps) do
      if step.quest == quest and step.type == kind then return index, step end
    end
    error("missing " .. kind .. " for quest " .. quest)
  end

  local ruins = section("HORDE", "dungeon-ruins-of-lordaeron")
  local patrol = find(ruins, 356, "turnin")
  local riptear = find(ruins, 99156, "turnin")
  local wrath, wrathStep = find(ruins, 92422, "accept")
  check(patrol < riptear and riptear < wrath and wrathStep.chain[1] == 99156,
    "the standalone Ruins guide finishes both patrols before Kristof's pickup")

  local _, charm = find(section("HORDE", "zoramgar"), 6462, "accept")
  local ashenvale = section("HORDE", "ashenvale-splintertree")
  check(charm.npc == "Mitsuwa" and find(ashenvale, 6462, "complete") < find(ashenvale, 6482, "accept"),
    "the early Zoram'gar pickup can be done on the later Ruul visit")

  local _, hand = find(section("HORDE", "durotar"), 99048, "accept")
  local north = section("HORDE", "northern-durotar")
  local fins = find(north, 99051, "turnin")
  local giant, giantStep = find(north, 99052, "accept")
  check(hand.min == 8 and fins < giant and giantStep.class == "HUNTER" and giantStep.elite and giantStep.optional,
    "the naga chain starts at the supported level and keeps the elite follow-up optional for Hunters")

  for faction, quest in pairs({ ALLIANCE = 96264, HORDE = 79360 }) do
    local kraul = section(faction, "dungeon-razorfen-kraul")
    local _, pickup = find(kraul, quest, "accept")
    local _, objective = find(kraul, quest, "complete")
    local _, turnin = find(kraul, quest, "turnin")
    check(pickup.min == 30 and pickup.class == "SHAMAN" and pickup.phase == "prepare"
      and objective.phase == "inside" and turnin.phase == "after",
      faction .. " Shaman Elemental Aid spans all three phases at level 30")
  end

  local _, fishing = find(section("ALLIANCE", "westfall"), 95065, "accept")
  check(fishing.optional and fishing.ifItems[1][1] == 6529 and fishing.ifItems[1][2] == 1
    and fishing.ifItems[2][1] == 6530 and fishing.ifItems[2][2] == 3,
    "Fishin' Time is optional and requires both supplies before a harbor detour")
end

function S.questSouthshoreForebodingPlans()
  MOCK.level, MOCK.questMap, MOCK.questX, MOCK.questY = 33, 1424, 48.14, 59.11
  for _, section in ipairs(LevelingCodexQuests.ALLIANCE.sections) do
    if section.id == "hillsbrad-32" then
      for _, step in ipairs(section.steps) do
        if step.quest == 505 and step.type == "turnin" then break end
        if step.quest and step.quest ~= 505 and step.quest ~= 510 and step.quest ~= 564 then
          MOCK.questDone[step.quest] = true
        end
      end
    end
  end
  MOCK.questLog = { { questID = 505, isComplete = true }, { questID = 564, isComplete = true } }
  S.login()
  slash("quests")
  stepTool("Resume active quest")
  local frame = questViewer()
  check(questText(frame, "Turn in - Syndicate Assassins"), "resume at Maleb with Syndicate Assassins ready")

  table.remove(MOCK.questLog, 1)
  MOCK.questDone[505] = true
  MOCK.event("QUEST_TURNED_IN", 505)
  check(questText(frame, "Turn in - Costly Menace") and not questText(frame, "Turn in - Foreboding Plans"),
    "the Southshore route passes Maleb's hand-in if Foreboding Plans was never picked up: " .. allText(frame))
  click(frame, "Back")
  check(questText(frame, "Pick up this quest first."), "reviewing the hand-in explains why it is unavailable")
  click(frame, "Next")
  questQueue("Missed quests")
  check(questText(win(), "Foreboding Plans"), "the earlier pickup in Alterac is available under Missed pickups")

  MOCK.questLog[#MOCK.questLog + 1] = { questID = 510, isComplete = true }
  MOCK.event("QUEST_LOG_UPDATE")
  check(questText(frame, "Turn in - Foreboding Plans"), "Maleb's hand-in returns once Foreboding Plans is in the log")
  table.remove(MOCK.questLog)
  MOCK.questDone[510] = true
  MOCK.event("QUEST_TURNED_IN", 510)
  check(questText(frame, "Turn in - Costly Menace"), "turning in the plans advances the Southshore route")
end

function S.questBrackenwallVenom()
  local checked = 0
  for _, section in ipairs(LevelingCodexQuests.HORDE.sections) do
    if section.id == "dustwallow-37" or section.id == "dustwallow-33" then
      local objectives, positions = {}, {}
      for index, step in ipairs(section.steps) do
        if step.type == "complete" and step.quest then
          objectives[step.quest], positions[step.quest] = step, index
        end
      end
      local spies, shield, eyes = objectives[1201], objectives[1322], objectives[1206]
      check(spies and shield and eyes and positions[1322] == positions[1201] + 1,
        section.id .. " collects venom while the player is near the Theramore Infiltrators")
      check(spies.also and spies.also[1] == 1322 and not eyes.also,
        section.id .. " shows venom progress with the infiltrators and keeps Jarl's hunt separate")
      check(shield.mobs and shield.mobs[1] == "Darkfang Venomspitter",
        section.id .. " targets Darkfang spiders at the venom stop")
      check(shield.objectives[1] == "6 Acidic Venom Sacs" and eyes.objectives[1] == "40 Unpopped Darkmist Eyes",
        section.id .. " shows the Forever quest counts before live progress loads")
      checked = checked + 1
    end
  end
  check(checked == 2, "both Horde Brackenwall routes are covered")
end

function S.questHordeMissedPickup()
  MOCK.faction, MOCK.race, MOCK.level = "Horde", "Orc", 48
  MOCK.questMap, MOCK.questX, MOCK.questY = 1424, 61.44, 19.06
  for _, section in ipairs(LevelingCodexQuests.HORDE.sections) do
    if section.id == "hinterlands-48" then
      for _, step in ipairs(section.steps) do
        if step.quest == 7816 and step.type == "turnin" then break end
        if step.quest and step.quest ~= 7816 and step.quest ~= 2933 then MOCK.questDone[step.quest] = true end
      end
    end
  end
  MOCK.questLog = { { questID = 7816, isComplete = true } }
  S.login()
  slash("quests")
  stepTool("Resume active quest")
  local frame = questViewer()
  check(questText(frame, "Turn in - Gammerita, Mon!"), "resume at the preceding hand-in")
  MOCK.questLog, MOCK.questDone[7816] = {}, true
  MOCK.event("QUEST_TURNED_IN", 7816)
  if questTextStarts(frame, "Fly to Tarren Mill.") then click(frame, "Next") end
  check(questText(frame, "Accept - Venom Bottles") and not questText(frame, "Turn in - Venom Bottles"),
    "recover the missed pickup before sending the player to Lydon: " .. allText(frame))
  check(not questText(frame, "Complete - Undamaged Venom Sac"), "do not preview an objective for an unaccepted follow-up")

  MOCK.questLog = { { questID = 2933, isComplete = true } }
  MOCK.event("QUEST_ACCEPTED", 1, 2933)
  check(questText(frame, "Turn in - Venom Bottles"), "a real quest in the log can be turned in")
  MOCK.questLog, MOCK.questDone[2933] = {}, true
  MOCK.event("QUEST_TURNED_IN", 2933)
  check(questText(frame, "Accept - Undamaged Venom Sac"), "the actual hand-in unlocks the follow-up")
end

function S.questLakeshireHandoff()
  MOCK.race, MOCK.level, MOCK.questMap, MOCK.bind = "Skyborne", 22, 1433, "Lakeshire"
  for _, section in ipairs(LevelingCodexQuests.ALLIANCE.sections) do
    if section.id == "lakeshire" then
      for _, step in ipairs(section.steps) do
        if step.quest and step.quest ~= 20 then MOCK.questDone[step.quest] = true end
      end
    end
  end
  MOCK.questLog = { { questID = 20, isComplete = true } }
  S.login()
  slash("quests")
  stepTool("Resume active quest")
  local frame = questViewer()
  check(questText(frame, "Turn in - Blackrock Menace"), "resume at the last Lakeshire turn-in")
  check(questText(frame, "Next section: Duskwood"), "the last Lakeshire step names the next section")
  MOCK.questDone[20], MOCK.questLog = true, {}
  MOCK.event("QUEST_TURNED_IN", 20)
  check((questText(frame, "Duskwood") and questText(frame, "Levels 21-27")) and questText(frame, "Flight path - Darkshire"),
    "the final turn-in leads straight to Duskwood")
end

function S.questDuskwoodZoneEntry()
  MOCK.race, MOCK.level, MOCK.questMap, MOCK.bind = "Skyborne", 20, 1433, "Lakeshire"
  LevelingCodexCharDB = { questFlights = { ["Lakeshire, Redridge"] = true, ["Darkshire, Duskwood"] = true } }
  for _, section in ipairs(LevelingCodexQuests.ALLIANCE.sections) do
    if section.id == "lakeshire" then
      for _, step in ipairs(section.steps) do
        if step.quest and step.quest ~= 20 then MOCK.questDone[step.quest] = true end
      end
    end
  end
  MOCK.questLog = { { questID = 20, isComplete = true } }
  S.login()
  local frame = questViewer()
  -- Select the section so its return-to-town step is current before turning in.
  slash("quests")
  clickGuide("Lakeshire")
  check(questText(win(), "You are on this route."), "Lakeshire's page says you're on it")
  click(win(), "First open step")
  check(questText(frame, "Return to Lakeshire"), "the guide is still on the Lakeshire hearth step")

  MOCK.questMap, MOCK.questX, MOCK.questY = 1431, 77.7, 44.4
  MOCK.event("ZONE_CHANGED_NEW_AREA")
  check((questText(frame, "Duskwood") and questText(frame, "Levels 21-27")) and not questText(frame, "Return to Lakeshire"),
    "walking into Duskwood switches to local pickups even without an accepted quest there")
  check(questText(frame, "Bind hearthstone") and questText(frame, "Accept - The Totem of Infliction"),
    "Duskwood starts with the next local steps, including pickups available at level 20")

  MOCK.event("ZONE_CHANGED_NEW_AREA") -- Sometimes the map still shows the old zone during the event.
  MOCK.questMap, MOCK.questX, MOCK.questY = 1433, 25, 40
  MOCK.advance(0.5)
  check((questText(frame, "Lakeshire") and questText(frame, "Levels 17-22")) and questText(frame, "Turn in - Blackrock Menace"),
    "a delayed map update still resumes the old zone's unfinished turn-in")
  check(next(LevelingCodexCharDB.questSkips) == nil, "changing zones does not skip any quest permanently")
end

function S.questItem()
  S.login()
  local frame = questViewer()
  check(not (_G.LevelingCodexQuestItem and _G.LevelingCodexQuestItem:IsShown()), "no item button without a quest item")
  MOCK.bags["Nibbled-On Book"] = 1
  click(frame, "Next")
  check(questText(frame, "Accept - Nibbled-On Book"), "the book step is current")
  local button = _G.LevelingCodexQuestItem
  check(button and button:IsShown(), "the step's item gets a button")
  check(button._secure and button:GetAttribute("type") == "item" and button:GetAttribute("item") == "Nibbled-On Book",
    "the secure button uses the step's item")
  hover(button)
  MOCK.combat = true
  MOCK.bags["Nibbled-On Book"] = 0
  MOCK.event("BAG_UPDATE_DELAYED")
  check(button:IsShown(), "the button waits for the end of combat")
  MOCK.combat = false
  MOCK.event("PLAYER_REGEN_ENABLED")
  check(not button:IsShown(), "after combat the used-up item's button goes")
  click(frame, "Back")
  MOCK.questLog = { { questID = 783 } }
  MOCK.questItems[1] = { "|cffffffff|Hitem:5555::::|h[Thing]|h|r", 134400 }
  MOCK.bags[5555] = 2
  MOCK.event("QUEST_ACCEPTED", 1, 783)
  check(questText(frame, "A Threat Within"), "the quest in the log is current")
  check(button:IsShown() and button:GetAttribute("item") == "item:5555", "the quest log's own usable item is used")
  check(button.count._text == "2", "the button shows how many you carry")
  LevelingCodexDB.noQuestItem = true
  MOCK.event("QUEST_LOG_UPDATE")
  check(not button:IsShown(), "the setting hides the button")
end

local function questButtonFixture()
  MOCK.questDone[783], MOCK.questDone[5261], MOCK.questDone[33] = true, true, true
  MOCK.questLog = { { questID = 7, objectives = { { text = "Kobold Vermin 4/10", numFulfilled = 4, numRequired = 10 } } } }
  MOCK.questItems[1] = { "|cffffffff|Hitem:5555::::|h[Thing]|h|r", 134400 }
  MOCK.bags[5555] = 2
  S.login()
  local item, target = _G.LevelingCodexQuestItem, _G.LevelingCodexQuestTarget
  check(item and item:IsShown() and target and target:IsShown(), "both quest buttons are available")
  return questViewer(), item, target
end

local function questOffsetSlider(label)
  local function find(root)
    for _, child in ipairs({ root:GetChildren() }) do
      if child:IsShown() then
        if child:GetObjectType() == "Slider" and child.codexLabel == label then return child end
        local found = find(child)
        if found then return found end
      end
    end
  end
  local slider = find(win())
  check(slider, "offset slider is available: " .. label)
  return slider
end

function S.questButtonOptions()
  local frame, item, target = questButtonFixture()
  slash("")
  click(win(), "Settings")
  click(win(), "Questing")
  click(win(), "Quest item position: Right")
  check(item:GetLeft() ~= nil and select(1, item:GetPoint()) == "TOPLEFT", "item can move to the right")
  check(select(1, target:GetPoint()) == "TOPRIGHT", "target keeps its own left placement")
  local _, parent, _, x, y = item:GetPoint()
  check(parent == UIParent, "secure buttons stay independent of the movable step window")
  local slider = questOffsetSlider("Quest item horizontal offset")
  slider:SetValue(37)
  local _, _, _, movedX = item:GetPoint()
  check(math.abs(movedX - x - 37) < 0.001, "horizontal slider moves the item immediately")
  questOffsetSlider("Quest item vertical offset"):SetValue(-23)
  check(math.abs(select(5, item:GetPoint()) - y + 23) < 0.001, "vertical slider moves the item immediately")
  click(win(), "Target position: Bottom")
  check(select(1, target:GetPoint()) == "TOPLEFT", "target can move below the panel")
  click(win(), "Quest item position: Bottom")
  questOffsetSlider("Quest item horizontal offset"):SetValue(0)
  questOffsetSlider("Quest item vertical offset"):SetValue(0)
  local _, _, _, ix, iy = item:GetPoint()
  local _, _, _, tx, ty = target:GetPoint()
  check(tx >= ix + item:GetWidth() and math.abs(iy - ty) < 0.001, "bottom buttons sit side by side without overlapping")
  click(win(), "Target position: Top")
  check(select(1, target:GetPoint()) == "BOTTOMLEFT", "target can move above the panel")
  click(win(), "Show the quest item button")
  check(not item:IsShown() and target:IsShown(), "item can be disabled independently")
  click(win(), "Show the target button")
  check(not target:IsShown(), "target can be disabled independently")
  slash("quests")
  click(win(), "Setup")
  click(win(), "Map and step window")
  check(not findButton(win(), function(l) return l == "Show the quest item button" end):GetChecked(), "setup shares the item toggle")
  click(win(), "Show the quest item button")
  click(win(), "Show the target button")
  check(item:IsShown() and target:IsShown(), "setup can turn both buttons back on")
  click(win(), "Quest item position: Top")
  check(select(1, item:GetPoint()) == "BOTTOMLEFT", "setup can place the item above the panel")
  questOffsetSlider("Target horizontal offset"):SetValue(-41)
  questOffsetSlider("Target vertical offset"):SetValue(19)
  click(win(), "Target horizontal offset +")
  check(questOffsetSlider("Target horizontal offset"):GetValue() == -36, "offset steppers move by 5 pixels")
  click(win(), "Reset quest item position")
  check(select(1, item:GetPoint()) == "TOPRIGHT", "reset returns the item to the left")
  click(win(), "Reset target position")
  check(select(1, target:GetPoint()) == "TOPRIGHT" and questOffsetSlider("Target horizontal offset"):GetValue() == 0,
    "reset clears the target's placement and offsets")
  -- The protected buttons must stay where they were until combat ends.
  local _, _, _, oldX, oldY = target:GetPoint()
  MOCK.combat = true
  MOCK.event("PLAYER_REGEN_DISABLED")
  click(win(), "Target position: Right")
  questOffsetSlider("Target horizontal offset"):SetValue(75)
  check(select(1, target:GetPoint()) == "TOPRIGHT" and select(4, target:GetPoint()) == oldX
    and select(5, target:GetPoint()) == oldY, "placement changes wait through combat")
  click(win(), "Show the quest item button")
  check(item:IsShown(), "hiding the secure item button also waits through combat")
  MOCK.combat = false
  MOCK.event("PLAYER_REGEN_ENABLED")
  check(select(1, target:GetPoint()) == "TOPLEFT" and not item:IsShown(), "pending placement and visibility apply after combat")
  click(win(), "Show the quest item button")
  win():Hide()
  frame:Hide()
  check(not item:IsShown() and not target:IsShown(), "hiding the guide hides the repositioned buttons")
end

function S.questButtonSavedLayout()
  LevelingCodexDB = { questViewerScale = 0.7, questItemLayout = { side = "right", x = 24, y = -17 },
    questTargetLayout = { side = "bottom", x = -30, y = 11 } }
  local frame, item, target = questButtonFixture()
  local _, _, _, x, y = item:GetPoint()
  check(select(1, item:GetPoint()) == "TOPLEFT" and math.abs(x - ((frame:GetLeft() + frame:GetWidth()) * 0.7 + 6 + 24)) < 0.001
    and math.abs(y - ((frame:GetTop() - 26) * 0.7 - 17)) < 0.001, "saved right placement follows the scaled panel")
  local _, _, _, tx, ty = target:GetPoint()
  check(math.abs(tx - (frame:GetLeft() * 0.7 + 56 - 30)) < 0.001
    and math.abs(ty - ((frame:GetTop() - frame:GetHeight()) * 0.7 - 10 + 11)) < 0.001, "bottom placement follows the scaled panel height")
  MOCK.fire(frame, "OnDragStart", "LeftButton")
  frame._left, frame._top = 200, 600
  MOCK.fire(frame, "OnDragStop")
  check(math.abs(select(4, item:GetPoint()) - ((200 + frame:GetWidth()) * 0.7 + 30)) < 0.001,
    "buttons follow the panel when it is dragged")
  slash("")
  click(win(), "Settings")
  click(win(), "Questing")
  click(win(), "Compact step window")
  check(math.abs(select(5, target:GetPoint()) - ((600 - frame:GetHeight()) * 0.7 + 1)) < 0.001,
    "bottom placement follows compact mode's new height")
end

function S.questButtonInvalidLayout()
  LevelingCodexDB = { questItemLayout = "invalid", questTargetLayout = { side = "elsewhere", x = 99999, y = "bad" } }
  local _, item, target = questButtonFixture()
  check(select(1, item:GetPoint()) == "TOPRIGHT" and select(1, target:GetPoint()) == "TOPRIGHT", "invalid sides fall back to the left")
  slash("")
  click(win(), "Settings")
  click(win(), "Questing")
  check(questOffsetSlider("Quest item horizontal offset"):GetValue() == 0
    and questOffsetSlider("Target horizontal offset"):GetValue() == UIParent:GetWidth()
    and questOffsetSlider("Target vertical offset"):GetValue() == 0, "invalid offsets fall back or clamp to the slider range")
end

-- Move the handle as the client does: StartMoving may change its anchor, and the final
-- screen edges are what the player dropped. The mock's default GetLeft/GetTop are fixed.
local function dragQuestHandle(handle, dx, dy)
  check(handle and handle:IsShown(), "quest button drag handle is visible")
  local point, _, _, x, y = handle:GetPoint()
  local left = point == "TOPRIGHT" and x - handle:GetWidth() or x
  local top = point == "BOTTOMLEFT" and y + handle:GetHeight() or y
  MOCK.fire(handle, "OnDragStart", "LeftButton")
  check(handle._moving, "the handle starts moving")
  handle._left, handle._top = left + dx, top + dy
  MOCK.fire(handle, "OnDragStop")
  check(not handle._moving, "the handle stops moving")
end

function S.questButtonDragging()
  local frame, item, target = questButtonFixture()
  slash("")
  click(win(), "Settings")
  click(win(), "Questing")
  click(win(), "Unlock button dragging")
  local itemMover, targetMover = _G.LevelingCodexQuestItemMover, _G.LevelingCodexQuestTargetMover
  check(itemMover and itemMover:IsShown() and targetMover and targetMover:IsShown(), "unlock shows both drag handles")
  check(not itemMover._secure and not targetMover._secure, "handles do not use the item or target action")
  local _, _, _, x, y = item:GetPoint()
  local targetX, targetY = select(4, target:GetPoint()), select(5, target:GetPoint())
  dragQuestHandle(itemMover, 540, -61)
  check(math.abs(select(4, item:GetPoint()) - x - 540) < 0.001 and math.abs(select(5, item:GetPoint()) - y + 61) < 0.001,
    "dropping the item handle moves only its button, including beyond the old slider range")
  check(select(4, target:GetPoint()) == targetX and select(5, target:GetPoint()) == targetY, "item dragging leaves the target in place")
  check(questOffsetSlider("Quest item horizontal offset"):GetValue() == 540
    and questOffsetSlider("Quest item vertical offset"):GetValue() == -61, "dragged offsets appear in Settings")
  check(item:GetAttribute("type") == "item" and target:GetAttribute("type") == "macro", "dragging preserves normal button actions")
  slash("quests")
  click(win(), "Setup")
  click(win(), "Map and step window")
  check(findButton(win(), function(l) return l == "Lock button dragging" end), "setup shares the unlock state")
  click(win(), "Target position: Bottom")
  local _, _, _, bottomX, bottomY = target:GetPoint()
  dragQuestHandle(targetMover, -120, 85)
  check(select(4, target:GetPoint()) == bottomX - 120 and select(5, target:GetPoint()) == bottomY + 85, "bottom handle saves the drop with its own anchor")
  click(win(), "Target position: Top")
  local _, _, _, topX, topY = target:GetPoint()
  dragQuestHandle(targetMover, 13, -17)
  check(select(4, target:GetPoint()) == topX + 13 and select(5, target:GetPoint()) == topY - 17, "top handle saves the button's bottom anchor")
  local savedX = select(4, item:GetPoint())
  MOCK.fire(frame, "OnDragStart", "LeftButton")
  frame._left = frame:GetLeft() + 60
  MOCK.fire(frame, "OnDragStop")
  check(select(4, item:GetPoint()) == savedX + 60, "dragged buttons still follow the step panel")
  MOCK.combat = true
  MOCK.event("PLAYER_REGEN_DISABLED")
  check(not itemMover:IsShown() and not targetMover:IsShown(), "combat hides drag handles")
  MOCK.fire(itemMover, "OnDragStart", "LeftButton")
  check(not itemMover._moving, "dragging is blocked in combat")
  MOCK.combat = false
  MOCK.event("PLAYER_REGEN_ENABLED")
  check(itemMover:IsShown() and targetMover:IsShown(), "drag handles return after combat")
  MOCK.fire(itemMover, "OnDragStart", "LeftButton")
  MOCK.combat = true
  MOCK.event("PLAYER_REGEN_DISABLED")
  check(not itemMover._moving and not itemMover:IsShown(), "entering combat cancels an active drag")
  click(win(), "Lock button dragging")
  MOCK.combat = false
  MOCK.event("PLAYER_REGEN_ENABLED")
  check(not itemMover:IsShown() and not targetMover:IsShown(), "locking in combat keeps the handles hidden afterward")
  click(win(), "Reset quest item position")
  check(select(4, item:GetPoint()) == frame:GetLeft() - 6, "reset clears dragged offsets")
  click(win(), "Unlock button dragging")
  frame:Hide()
  check(not itemMover:IsShown() and not targetMover:IsShown(), "hiding the guide also hides its drag handles")
end

function S.questButtonDragPreview()
  S.login()
  slash("")
  click(win(), "Settings")
  click(win(), "Questing")
  click(win(), "Unlock button dragging")
  local mover = _G.LevelingCodexQuestItemMover
  check(mover and mover:IsShown() and not (_G.LevelingCodexQuestItem and _G.LevelingCodexQuestItem:IsShown()),
    "the item can be positioned without an item on the current step")
  dragQuestHandle(mover, 80, -42)
  check(LevelingCodexDB.questItemLayout.x == 80 and LevelingCodexDB.questItemLayout.y == -42, "preview drag saves offsets")
  click(win(), "Lock button dragging")
  check(not mover:IsShown(), "lock removes the preview")
  if not MOCK.minimal then
    MOCK.bags["Nibbled-On Book"] = 1
    click(questViewer(), "Next")
    local item = _G.LevelingCodexQuestItem
    check(item and item:IsShown() and select(4, item:GetPoint()) == questViewer():GetLeft() - 6 + 80,
      "a quest item appearing later uses its dragged position")
  end
end

function S.questButtonMinimalLayout()
  S.login()
  local target = _G.LevelingCodexQuestTarget
  check(target and target:IsShown(), "target works without optional APIs")
  slash("")
  click(win(), "Settings")
  click(win(), "Questing")
  click(win(), "Target position: Right")
  check(select(1, target:GetPoint()) == "TOPLEFT", "minimal client can reposition the target")
  questOffsetSlider("Target horizontal offset"):SetValue(18)
  click(win(), "Show the target button")
  check(not target:IsShown(), "minimal client can hide the target")
  slash("quests")
  click(win(), "Setup")
  click(win(), "Map and step window")
  click(win(), "Show the target button")
  check(target:IsShown(), "minimal setup shares the visibility option")
end

function S.questButtonController()
  LevelingCodexDB = {}
  MOCK.gamepadUI, MOCK.gamepad = true, true
  S.login()
  slash("")
  click(win(), "Settings")
  click(win(), "Questing")
  local function press(button) MOCK.fire(win(), "OnGamePadButtonDown", button) end
  local function adjust()
    local minus, plus = "Quest item horizontal offset -", "Quest item horizontal offset +"
    -- Changing tabs keeps the closest focus position, which can be below this row.
    for _ = 1, 100 do press("PADDUP") end
    for _ = 1, 100 do
      local focused = LevelingCodexPadFocus and LevelingCodexPadFocus.target
      if focused and (labelOf(focused) == minus or labelOf(focused) == plus) then break end
      press("PADDDOWN")
    end
    check(LevelingCodexPadFocus and (labelOf(LevelingCodexPadFocus.target) == minus or labelOf(LevelingCodexPadFocus.target) == plus),
      "D-pad reaches the offset adjustment row")
    if labelOf(LevelingCodexPadFocus.target) == minus then press("PADDRIGHT") end
    check(labelOf(LevelingCodexPadFocus.target) == plus, "D-pad selects the plus button")
    local before = questOffsetSlider("Quest item horizontal offset"):GetValue()
    press("PAD1")
    check(questOffsetSlider("Quest item horizontal offset"):GetValue() == before + 5, "controller A adjusts the offset")
  end
  adjust()
  slash("quests")
  click(win(), "Setup")
  click(win(), "Map and step window")
  adjust()
  press("PAD2")
  check(not win():IsShown(), "controller B closes setup")
end

function S.questRace()
  MOCK.race, MOCK.level, MOCK.questMap = "Skyborne", 13, 1436
  S.login()
  slash("quests")
  check(not routeHas("A Swift Message"), "Human-only quests are left out for other races")
end

function S.questRaceHuman()
  MOCK.race, MOCK.level, MOCK.questMap = "Human", 13, 1436
  S.login()
  slash("quests")
  check(routeHas("A Swift Message"), "Humans keep the Swift Message chain")
end

function S.questPassed()
  MOCK.race, MOCK.level, MOCK.questMap = "Skyborne", 15, 1436
  local requested, loaded
  QueryQuestsCompleted = function() requested = true end
  GetQuestsCompleted = function(completed)
    if loaded then completed[102] = true end
  end
  C_QuestLog.GetAllCompletedQuestIDs = function() return {} end
  S.login()
  loaded = true
  MOCK.event("QUEST_QUERY_COMPLETE")
  QueryQuestsCompleted, GetQuestsCompleted = nil, nil
  check(requested, "classic history is requested when both APIs are available")
  local frame = questViewer()
  check(not questText(frame, "Accept - Report to Gryan Stoutmantle"), "a pickup you moved past is not the current step")
  check(questText(frame, "Accept - Westfall Stew"), "a pickup a later quest still needs stays current")
  slash("quests")
  questQueue("Missed quests")
  check(questText(win(), "The Forgotten Heirloom"), "passed pickups are listed under Missed quests")
end

function S.questBreadcrumb()
  MOCK.race, MOCK.level, MOCK.questMap = "Human", 13, 1436
  for _, section in ipairs(LevelingCodexQuests.ALLIANCE.sections) do
    for _, step in ipairs(section.steps) do
      if step.quest == 109 then step.breadcrumb = 12 end
    end
  end
  MOCK.questLog = { { questID = 12 } }
  S.login()
  local frame = questViewer()
  check(not questText(frame, "Report to Gryan Stoutmantle"), "a breadcrumb drops off once its follow-up is in the log")
  check(questText(frame, "Accept - The Forgotten Heirloom"), "the route continues with the next pickup")
end

-- Verification notes (`uncertain`) are for us, not players: the owner doesn't want "Check in game"
-- notes in the step window or the route list (2026-11-13), like the old Unverified label.
function S.questNoCheckNotes()
  MOCK.race, MOCK.level = "Human", 1
  for _, section in ipairs(LevelingCodexQuests.ALLIANCE.sections) do
    if section.id == "northshire" then
      for _, step in ipairs(section.steps) do step.uncertain = "Confirm this NPC's spot." end
    end
  end
  S.login()
  local frame = questViewer()
  check(questText(frame, "Northshire"), "the Northshire step is shown: " .. allText(frame))
  check(not questText(frame, "Check in game") and not questText(frame, "Confirm this NPC's spot"),
    "no verification note in the step window: " .. allText(frame))
  slash("quests")
  check(not questText(win(), "Check in game") and not questText(win(), "Confirm this NPC's spot"),
    "no verification note on the Quests tab")
end

function S.questWetlands()
  for _, section in ipairs(LevelingCodexQuests.ALLIANCE.sections) do
    if section.id == "wetlands" then
      for _, step in ipairs(section.steps) do
        if step.quest == 633 and step.type == "turnin" then
          check(not step.text:lower():find("swim"), "the Thandol return crosses the bridge instead of swimming beneath it")
        end
      end
    end
  end
  MOCK.race, MOCK.level, MOCK.questMap = "Skyborne", 28, 1437
  S.login()
  local frame = questViewer()
  check((questText(frame, "Wetlands") and questText(frame, "Levels 26-30")), "a level 28 in the Wetlands follows the Wetlands section")
  check(questText(frame, "Accept - Tramping Paws"), "the trip there is skipped once you are in the Wetlands: " .. allText(frame))

  for _, section in ipairs(LevelingCodexQuests.ALLIANCE.sections) do
    if section.id == "wetlands" then
      for _, step in ipairs(section.steps) do
        if step.quest and step.quest ~= 98221 and step.quest ~= 464 then MOCK.questDone[step.quest] = true end
      end
    end
  end
  local plans = { { text = "Menethil Harbor 0/1" }, { text = "Thelsamar 0/1" },
    { text = "Southshore 1/1", finished = true }, { text = "Ironforge 0/1" } }
  MOCK.questLog = { { questID = 98221, objectives = plans },
    { questID = 464, objectives = { { text = "Dragonmaw War Banners 3/8" } } } }
  MOCK.questX, MOCK.questY = 38.46, 46.02
  MOCK.event("QUEST_LOG_UPDATE")
  slash("quests")
  stepTool("Resume active quest")
  check(questText(frame, "Ironforge 0/1") and questText(LevelingCodexQuestArrow, "Arrived"),
    "Angerfang starts at the western Ironforge plan even though it is fourth in the quest log")
  check(questText(frame, "Dragonmaw War Banners 3/8"), "show banner progress during the plan sweep")
  plans[4].finished = true
  MOCK.event("QUEST_LOG_UPDATE")
  check(questText(frame, "Menethil Harbor 0/1"), "the next plan has its own objective")
  plans[1].finished = true
  MOCK.event("QUEST_LOG_UPDATE")
  check(questText(frame, "Thelsamar 0/1"), "the route passes the already-destroyed Southshore plan")
end

function S.questWetlandsTravel()
  -- Redridge, not Duskwood: at 28 Duskwood now offers the Darkshire chapter's first pickups.
  MOCK.race, MOCK.level, MOCK.questMap = "Skyborne", 28, 1433
  S.login()
  local frame = questViewer()
  check(questText(frame, "Fly - Stormwind, Elwynn"), "from Redridge the Wetlands section starts with the way there")
  click(frame, "Next")
  check(questText(frame, "The Doomed Fleet"), "Bishop Farthing's pickup in Stormwind follows the flight")
  click(frame, "Next")
  check(questText(frame, "Deeprun Tram"), "the tram step follows the Stormwind pickup")
end

local function wetlandsRidgeQuests()
  MOCK.race, MOCK.level, MOCK.questMap, MOCK.questX, MOCK.questY = "Human", 28, 1437, 63, 41.8
  local keep = { [98245] = true, [98246] = true, [98072] = true, [98283] = true }
  for _, section in ipairs(LevelingCodexQuests.ALLIANCE.sections) do
    if section.id == "wetlands" then
      for _, step in ipairs(section.steps) do
        if step.quest and not keep[step.quest] then MOCK.questDone[step.quest] = true end
      end
    end
  end
  MOCK.questLog = {
    { questID = 98245, objectives = { { text = "Razormaw Incisor: 3/10" } } },
    { questID = 98246, objectives = { { text = "Perfect Razormaw Egg: 4/12" } } },
    { questID = 98072, objectives = { { text = "Pristine Crimson Scale: 5/8" } } },
    { questID = 98283, objectives = { { text = "Malignant Rotclaw Flesh: 0/1" }, { text = "Carnage's Head: 0/1" } } },
  }
end

function S.questWetlandsRidgeLoop()
  wetlandsRidgeQuests()
  S.login()
  slash("quests")
  stepTool("Resume active quest")
  local frame = questViewer()
  for _, text in ipairs({ "Razormaw Incisor", "Perfect Razormaw Egg", "Pristine Crimson Scale", "Malignant Rotclaw Flesh" }) do
    check(questText(frame, text), "the ridge loop tracks all overlapping objectives: " .. text .. " / " .. allText(frame))
  end
  check(questText(frame, "whelps") and questText(frame, "Raptor Ridge"), "loop instructions connect the slope and ridge")
end

function S.questWetlandsCarnageChoice()
  wetlandsRidgeQuests()
  MOCK.questDone = {}
  for _, section in ipairs(LevelingCodexQuests.ALLIANCE.sections) do
    if section.id == "wetlands" then
      for _, step in ipairs(section.steps) do
        if step.quest == 98283 then break end
        if step.quest and step.quest ~= 98072 then MOCK.questDone[step.quest] = true end
      end
    end
  end
  MOCK.questLog = { MOCK.questLog[3], { questID = 275, isComplete = true } }
  MOCK.questDone[98245], MOCK.questDone[98246] = true, true
  MOCK.questDone[275] = nil
  MOCK.questX, MOCK.questY = 56.37, 40.4
  S.login()
  local frame = questViewer()
  slash("quests")
  stepTool("Resume active quest")
  check(questText(frame, "Turn in - Blisters on The Land"), "Rethiel takes the preceding quest first: " .. allText(frame))
  table.remove(MOCK.questLog, 2)
  MOCK.questDone[275] = true
  MOCK.event("QUEST_TURNED_IN", 275)
  check(questText(frame, "Elite quest - Carnage") and hasButton(frame, "Take it") and hasButton(frame, "Skip"),
    "Carnage is offered at Rethiel through the elite choice: " .. allText(frame))
  click(frame, "Skip")
  check(LevelingCodexCharDB.questElite[98283] == false and questText(frame, "Pristine Crimson Scale"),
    "skipping Carnage keeps the shared whelp loop available")
end

function S.questWetlandsCarnageSummon()
  wetlandsRidgeQuests()
  for _, id in ipairs({ 98245, 98246, 98072 }) do MOCK.questDone[id] = true end
  MOCK.questLog = { { questID = 98283, objectives = {
    { text = "Malignant Rotclaw Flesh: 1/1", finished = true }, { text = "Carnage's Head: 0/1" },
  } } }
  MOCK.bags[280331] = 1
  S.login()
  slash("quests")
  stepTool("Resume active quest")
  local frame = questViewer()
  check(questText(frame, "Offering Stone") and questText(frame, "69.5, 34.7"), "Carnage's instructions identify the cave entrance and summon point")
  local item, target = LevelingCodexQuestItem, LevelingCodexQuestTarget
  check(item and item:IsShown() and item:GetAttribute("item") == "item:280331", "Carnage has a usable flesh button")
  check(target and target:GetAttribute("macrotext") == "/targetexact Carnage", "the summon step targets Carnage rather than the bait bears")
end

function S.questWetlandsEarly()
  -- The 20-25 Wetlands chapter starts in Menethil Harbor, where the Auberdine ship lands, and
  -- takes Fitzsimmons' Greenwarden breadcrumb as a normal step (it is optional in the 26-30 route).
  MOCK.race, MOCK.level, MOCK.questMap, MOCK.questX, MOCK.questY = "NightElf", 21, 1437, 9.6, 59.8
  S.login()
  local frame = questViewer()
  check(questText(frame, "Levels 20-25"), "a level 21 in Menethil follows the early Wetlands chapter")
  check(questText(frame, "Flight path - Menethil Harbor, Wetlands"), "the early chapter starts at the Menethil flight master")
  click(frame, "Next")
  MOCK.bind = "Menethil Harbor"
  MOCK.event("HEARTHSTONE_BOUND")
  check(questText(frame, "Accept - The Absent Minded Prospector"), "the Menethil pickups follow the bind")
  click(frame, "Next")
  check(questText(frame, "Accept - The Greenwarden"), "the Greenwarden breadcrumb is a normal step in the early chapter")
end

function S.questWetlandsAfterEarly()
  -- The 26-30 Wetlands route after the 20-25 chapter (2026-11-12 audit): the early chapter turns in
  -- many quests the 26-30 route also has. Those turn-ins say nothing about the 26-30 route's own
  -- earlier pickups, so Howin's quests and the rest must not go to Missed quests.
  MOCK.race, MOCK.level, MOCK.bind = "Human", 27, "Menethil Harbor"
  for _, section in ipairs(LevelingCodexQuests.ALLIANCE.sections) do
    if section.id == "duskwood" or section.id == "wetlands-early" then
      for _, step in ipairs(section.steps) do
        if step.quest and not step.optional then MOCK.questDone[step.quest] = true end
      end
    end
  end
  MOCK.questMap, MOCK.questX, MOCK.questY = 1437, 49.4, 42.2
  S.login()
  local frame = questViewer()
  check(questText(frame, "Accept - Blisters on The Land"), "after the early chapter, the Greenwarden chain continues before the coast: " .. allText(frame))
  slash("quests")
  questQueue("Missed quests")
  for _, name in ipairs({ "Razormaw Needling", "Trying Times", "War Banners", "Apprentice's Duties" }) do
    check(not questText(win(), name), name .. " is still on the route, not missed: " .. allText(win()))
  end
end

function S.questWetlandsHarloPickup()
  MOCK.race, MOCK.level, MOCK.bind = "Skyborne", 29, "Menethil Harbor"
  MOCK.questMap, MOCK.questX, MOCK.questY = 1437, 10.85, 55.90
  for _, section in ipairs(LevelingCodexQuests.ALLIANCE.sections) do
    if section.id == "wetlands" then
      for _, step in ipairs(section.steps) do
        if step.quest == 631 then break end
        if step.quest and step.quest ~= 472 then MOCK.questDone[step.quest] = true end
      end
    end
  end
  S.login()
  local frame = questViewer()
  check(questText(frame, "Accept - Fall of Dun Modr"), "Harlo's pickup stays available at the harbor after completing the raptor quests: " .. allText(frame))
  click(frame, "Next")
  MOCK.event("QUEST_LOG_UPDATE")
  check(not questText(frame, "Accept - Fall of Dun Modr"), "Next still skips Harlo's pickup")
end

function S.questTheramoreArrival()
  MOCK.race, MOCK.level = "Human", 33
  MOCK.questMap, MOCK.questX, MOCK.questY = 1437, 5.1, 63.4
  S.login()
  slash("quests")
  clickGuide("Theramore and the Shimmering Flats")
  local frame = questViewer()
  check(questText(frame, "Menethil Harbor - Theramore Isle"), "the crossing starts at Menethil")
  walkTo(1445, 67.5, 51.3)
  check(questText(frame, "Theramore and the Shimmering Flats") and not questText(frame, "Menethil Harbor - Theramore Isle"),
    "landing in Theramore continues the selected Shimmering Flats route: " .. allText(frame))
  slash("quests")
  clickGuide("Theramore and the Shimmering Flats")
  check(not questText(frame, "Menethil Harbor - Theramore Isle"), "starting the route at the dock skips the completed crossing")
end

function S.questSwampShipment()
  MOCK.race, MOCK.level = "NightElf", 38
  MOCK.questMap, MOCK.questX, MOCK.questY = 1435, 26.74, 59.83
  MOCK.questDone[1363], MOCK.questDone[563] = true, true
  MOCK.questLog = { { questID = 1364 }, { questID = 1448 }, { questID = 543 }, { questID = 1396 } }
  LevelingCodexDB = { questOptional = true }
  S.login()
  slash("quests")
  clickGuide("Swamp of Sorrows and Nethergarde")
  local frame = questViewer()
  check(not questText(frame, "Deliver the Second Shipment"), "Biggs has no Riverglades shipment on the first visit")

  MOCK.level = 42
  MOCK.questDone[1396], MOCK.questDone[1421] = true, true
  MOCK.questLog = { { questID = 1398, isComplete = true } }
  MOCK.event("PLAYER_LEVEL_UP", 42)
  MOCK.event("QUEST_LOG_UPDATE")
  slash("quests")
  clickGuide("Stranglethorn and the Swamp of Sorrows")
  stepTool("Resume active quest")
  check(questText(frame, "Turn in - Driftwood"), "the later visit leads to the Driftwood turn-in: " .. allText(frame))
  check(not questText(frame, "Deliver the Second Shipment"), "the Riverglades shipment stays hidden until Driftwood is handed in")

  MOCK.questDone[1398], MOCK.questLog = true, {}
  MOCK.event("QUEST_TURNED_IN", 1398)
  check(questText(frame, "Accept - Deliver the First Shipment"), "Driftwood leads to the Nethergarde pickup: " .. allText(frame))
  MOCK.questLog = { { questID = 1425 } }
  MOCK.event("QUEST_ACCEPTED", 1425)
  MOCK.event("QUEST_LOG_UPDATE")
  check(questText(frame, "Accept - Deliver the Second Shipment"),
    "turning in Driftwood unlocks the Riverglades pickup at Biggs: " .. allText(frame))
end

function S.questDarkCouncilProgress()
  MOCK.race, MOCK.level = "Human", 39
  MOCK.questMap, MOCK.questX, MOCK.questY = 1416, 61.94, 43.47
  local mages = { text = "Argus Shadow Mage slain: 0/4", finished = false }
  local head = { text = "Head of Nagaz: 0/1", finished = false }
  MOCK.questLog = { { questID = 537, objectives = { mages, head } } }
  S.login()
  slash("quests")
  clickGuide("Arathi Highlands, Alterac and Aerie Peak")
  stepTool("Resume active quest")
  local frame, arrow = questViewer(), LevelingCodexQuestArrow
  check(questText(frame, "Kill the Argus Shadow Mages") and questText(arrow, "Arrived"),
    "Dark Council starts at the camp: " .. allText(frame))

  mages.text, mages.finished = "Argus Shadow Mage slain: 4/4", true
  MOCK.event("QUEST_LOG_UPDATE")
  check(questText(frame, "Find Nagaz in the Syndicate house") and not questText(arrow, "Arrived"),
    "finishing only the mages advances the arrow to Nagaz: " .. allText(frame))
  walkTo(1416, 39.22, 14.31)
  check(questText(arrow, "Arrived"), "the Nagaz arrow reaches the house")
end

function S.questRivergladesKroldokUnlock()
  MOCK.faction, MOCK.race, MOCK.level = "Horde", "Orc", 44
  MOCK.questMap, MOCK.questX, MOCK.questY = 2548, 59.39, 45.63
  MOCK.bind = "Rog'mar"
  for _, section in ipairs(LevelingCodexQuests.HORDE.sections) do
    if section.id == "riverglades-bolderok" then
      for _, step in ipairs(section.steps) do
        if step.quest == 95278 then break end
        if step.quest and step.quest ~= 94968 and step.quest ~= 94972 then MOCK.questDone[step.quest] = true end
      end
    end
  end
  MOCK.questLog = { { questID = 95278, isComplete = true } }
  LevelingCodexDB = { questDungeonPlan = { ["dungeon-krol-dok-stronghold"] = true } }
  S.login()
  slash("quests")
  clickGuide("Riverglades: Bolder'ok and the Twilight's Shroud")
  stepTool("Resume active quest")
  local frame = questViewer()
  check(questText(frame, "It Is Time, Brother..."), "the guide resumes at Krom'rosh's report: " .. allText(frame))
  check(not questText(frame, "Eye of Mugg") and not questText(frame, "Tome of Twilight"),
    "the two dungeon pickups stay hidden until the report is turned in")

  MOCK.questDone[95278], MOCK.questLog = true, {}
  MOCK.event("QUEST_TURNED_IN", 95278)
  check(questText(frame, "Eye of Mugg"), "the report unlocks Eye of Mugg at Krom'rosh: " .. allText(frame))
  MOCK.questLog = { { questID = 94968 } }
  MOCK.event("QUEST_ACCEPTED", 94968)
  MOCK.event("QUEST_LOG_UPDATE")
  check(questText(frame, "Tome of Twilight"), "the route then leads to Tran'gul for Tome of Twilight: " .. allText(frame))
end

function S.questBootyBayArrival()
  MOCK.faction, MOCK.race, MOCK.level = "Horde", "Orc", 50
  MOCK.questMap, MOCK.questX, MOCK.questY = 1413, 63.7, 38.6
  MOCK.questDone[2873] = true
  MOCK.questLog = { { questID = 2874, isComplete = true } }
  S.login()
  slash("quests")
  clickGuide("Booty Bay, Stonard and the Blasted Lands")
  local frame = questViewer()
  check(questText(frame, "Ratchet - Booty Bay"), "the delivery route starts on the boat in Ratchet")
  walkTo(1434, 25.8, 73.1)
  check(questText(frame, "Turn in - Deliver to MacKinley"), "MacKinley is the next step after docking: " .. allText(frame))
  MOCK.event("QUEST_LOG_UPDATE")
  check(questText(frame, "Turn in - Deliver to MacKinley"), "the turn-in stays current without pressing Next")
end

function S.questPowderfuseShipping()
  MOCK.level, MOCK.questMap, MOCK.questX, MOCK.questY = 42, 2548, 77.1, 52.9
  S.login()
  slash("quests")
  clickGuide("Powderfuse Shipping: Friz and Tazzik")
  local frame = questViewer()
  check(questText(frame, "Finish Smuggler's Bargain"), "shipping explains its prerequisite")
  check(not questText(frame, "Accept - Shipping and Handling"), "Friz's pickup waits for Smuggler's Bargain")
  MOCK.questDone[95294] = true
  MOCK.event("QUEST_TURNED_IN", 95294)
  check(questText(frame, "Accept - Shipping and Handling"), "Friz's pickup appears after turning in Smuggler's Bargain")

  MOCK.questLog = { { questID = 95296, isComplete = true } }
  MOCK.event("QUEST_ACCEPTED", 95296)
  MOCK.event("QUEST_LOG_UPDATE")
  check(questText(frame, "Powderfuse Port - Steamwheedle Port"), "the shipment leads to the outbound ship")
  walkTo(1446, 67.6, 23.1)
  check(questText(frame, "Turn in - Shipping and Handling"), "arrival passes the ship step and leads to customs")
end

function S.questUnGoroPylonUnlock()
  MOCK.faction, MOCK.race, MOCK.level = "Horde", "Orc", 54
  MOCK.questMap, MOCK.questX, MOCK.questY = 1449, 41.92, 2.7
  S.login()
  slash("quests")
  clickGuide("Un'Goro: J.D. Collie and the Three Pylons")
  local frame = questViewer()
  check(questText(frame, "Accept - Crystals of Power"), "Collie starts the route with Crystals of Power")
  MOCK.questDone[4284] = true
  MOCK.event("QUEST_TURNED_IN", 4284)
  check(questText(frame, "Accept - The Northern Pylon"), "the crystal hand-in advances the route to the pylons")
end

function S.questGelkisContinuation()
  MOCK.faction, MOCK.race, MOCK.level = "Horde", "Orc", 41
  MOCK.questMap, MOCK.questX, MOCK.questY = 1443, 36.22, 79.25
  MOCK.questDone[1368], MOCK.questDone[1370], MOCK.questDone[1373] = true, true, true
  S.login()
  slash("quests")
  clickGuide("Gelkis Village and the Valley of Bones")
  local frame = questViewer()
  check(questText(frame, "Accept - Valley of Bones"), "turning in Ongeku opens the Forever branch at Uthek")
  check(not questText(frame, "Accept - Khan Jehn"), "the later Khan Jehn does not replace the Valley of Bones pickup")
end

function S.questSkycutterDalaranJoin()
  MOCK.race, MOCK.level = "Skyborne", 12
  MOCK.questMap, MOCK.questX, MOCK.questY = 1416, 12.3, 56.3
  for _, section in ipairs(LevelingCodexQuests.ALLIANCE.sections) do
    if section.id == "valanaar" then
      for _, step in ipairs(section.steps) do
        if step.quest == 94946 then break end
        if step.quest then MOCK.questDone[step.quest] = true end
      end
    end
  end
  MOCK.questLog = { { questID = 94946, isComplete = true } }
  S.login()
  slash("quests")
  clickGuide("Valanaar")
  local frame = questViewer()
  check(questTextStarts(frame, "Turn in to Denaaris Stargale"),
    "starting Valanaar at the Dalaran dock leads to Denaaris: " .. allText(frame))
end

function S.questRagefireZeppelinRoundTrip()
  MOCK.faction, MOCK.race, MOCK.level = "Horde", "Orc", 14
  MOCK.questMap, MOCK.questX, MOCK.questY = 1458, 56.25, 92.2
  MOCK.questLog = { { questID = 5722 }, { questID = 5723 }, { questID = 5726, isComplete = true } }
  S.login()
  slash("quests")
  guidesView("Dungeons")
  click(win(), "Ragefire Chasm")
  click(win(), "Follow this guide")
  local frame = questViewer()
  check(questTextStarts(frame, "Enter the Undercity"), "joining in the Undercity leads to Varimathras: " .. allText(frame))
  MOCK.questLog[#MOCK.questLog + 1] = { questID = 5725 }
  MOCK.event("QUEST_ACCEPTED", #MOCK.questLog, 5725)
  check(questTextStarts(frame, "Leave the Undercity and take the zeppelin"),
    "accepting the books quest keeps the return zeppelin: " .. allText(frame))
  walkTo(1411, 50.8, 13.8)
  check(questTextStarts(frame, "Bring the insignia to Thrall"),
    "landing in Durotar advances the return leg to Thrall: " .. allText(frame))
end

function S.questHordeCozyWestfallJoin()
  MOCK.faction, MOCK.race, MOCK.level = "Horde", "Orc", 25
  MOCK.questMap, MOCK.questX, MOCK.questY = 1436, 37.3, 89.2
  MOCK.questLog = { { questID = 79007, isComplete = true } }
  S.login()
  slash("quests")
  guidesView("Special")
  click(win(), "Cozy Sleeping Bag")
  click(win(), "Follow this guide")
  local frame = questViewer()
  check(questTextStarts(frame, "Search the Burned-Out Remains in the burned field"),
    "joining in Westfall leads to the farmstead: " .. allText(frame))
end

function S.questWinterspringIronforgeJoin()
  MOCK.race, MOCK.level = "Human", 56
  MOCK.questMap, MOCK.questX, MOCK.questY = 1455, 55.5, 47.7
  for _, section in ipairs(LevelingCodexQuests.ALLIANCE.sections) do
    if section.id == "winterspring-55" then
      for _, step in ipairs(section.steps) do
        if step.quest then MOCK.questDone[step.quest] = true end
      end
    end
  end
  S.login()
  slash("quests")
  clickGuide("Winterspring: Everlook and the Southern Valleys")
  local frame = questViewer()
  check(not questTextStarts(frame, "Walk back through Timbermaw Hold")
      and not questTextStarts(frame, "Fly to Auberdine") and not questText(frame, "Auberdine - Menethil Harbor"),
    "restarting from Ironforge passes the earlier travel legs: " .. allText(frame))
end

function S.questHillsbradThunderBluffJoin()
  MOCK.faction, MOCK.race, MOCK.level = "Horde", "Orc", 24
  MOCK.questMap, MOCK.questX, MOCK.questY = 1456, 47, 49.82
  LevelingCodexCharDB = { questFlights = { ["Tarren Mill, Hillsbrad"] = true } }
  for _, section in ipairs(LevelingCodexQuests.HORDE.sections) do
    if section.id == "hillsbrad" then
      for _, step in ipairs(section.steps) do
        if step.quest and step.quest ~= 1067 and step.quest ~= 1086 then MOCK.questDone[step.quest] = true end
      end
    end
  end
  MOCK.questLog = { { questID = 1067, isComplete = true } }
  S.login()
  slash("quests")
  clickGuide("Hillsbrad Foothills")
  local frame = questViewer()
  check(not questTextStarts(frame, "Leave the Undercity and take the Durotar zeppelin"),
    "joining in Thunder Bluff skips the older zeppelin leg: " .. allText(frame))
  check(questText(frame, "Turn in - Return to Thunder Bluff"), "Zamah's local hand-in is available: " .. allText(frame))
end

function S.questStranglethornRoad()
  -- A 30-60 map: the arrow knows its size, and from Duskwood it names the road south.
  MOCK.race, MOCK.level, MOCK.questMap, MOCK.questX, MOCK.questY = "Human", 37, 1434, 38.5, 5.0
  -- Everything the route picks up before this point is done.
  for _, section in ipairs(LevelingCodexQuests.ALLIANCE.sections) do
    if not section.side and not section.alternate then
      for _, step in ipairs(section.steps) do
        if section.id == "stv-36" and step.quest == 203 then break end
        if step.type == "accept" and step.quest then MOCK.questDone[step.quest] = true end
      end
      if section.id == "stv-36" then break end
    end
  end
  MOCK.questLog = { { questID = 203, objectives = { { text = "Kurzen Jungle Fighters 3/15" } } } }
  S.login()
  slash("quests")
  stepTool("Resume active quest")
  local frame = questViewer()
  check(questText(frame, "Stranglethorn") and questText(frame, "Levels 36-38"), "Stranglethorn resumes its 36-38 guide")
  local arrow = LevelingCodexQuestArrow
  check(questText(arrow, " yd"), "the Stranglethorn waypoint shows a distance")
  MOCK.questMap, MOCK.questX, MOCK.questY = 1431, 44.0, 80.0
  MOCK.event("ZONE_CHANGED_NEW_AREA")
  MOCK.advance(0.25)
  check(questText(arrow, "Follow the road south into Stranglethorn"), "from Duskwood the arrow names the road south")
end

function S.questStranglethornStockpile()
  MOCK.race, MOCK.level, MOCK.questMap, MOCK.questX, MOCK.questY = "Human", 37, 1434, 45.82, 8.18
  MOCK.questLog = {
    { questID = 574, objectives = { { text = "Kurzen Commandos 3/10" }, { text = "Kurzen Headshrinkers 0/6" } } },
    { questID = 97047, objectives = { { text = "Compound Cage Key 0/1" }, { text = "Kurzen Fighter's Uniform 0/1" } } },
  }
  S.login()
  slash("quests")
  clickGuide("Stranglethorn: Rebels, Kurzen and Nesingwary")
  local step = routeStep("Complete - Special Forces")
  check(step, "the Stranglethorn route has a Stockpile objective for Special Forces")
  step:Click()
  local frame = questViewer()
  check(questText(frame, "Kurzen Commandos 3/10"), "the guide shows live Special Forces progress")
  check(questText(frame, "WHILE YOU'RE HERE") and questText(frame, "Compound Cage Key 0/1"),
    "the cook's key is visible while clearing Special Forces")
  MOCK.questLog[2].objectives[1].text = "Compound Cage Key 1/1"
  MOCK.questLog[2].objectives[1].finished = true
  MOCK.event("QUEST_LOG_UPDATE")
  check(not questText(frame, "Compound Cage Key") and questText(frame, "Kurzen Fighter's Uniform 0/1"),
    "the grouped panel keeps only the uniform after looting the key")
end

local TICK = "Interface\\RaidFrame\\ReadyCheck-Ready"
local function shownTexture(root, path)
  for _, r in ipairs({ root:GetRegions() }) do
    if r:IsShown() and r._path == path then return true end
  end
  for _, c in ipairs({ root:GetChildren() }) do
    if c:IsShown() and shownTexture(c, path) then return true end
  end
  return false
end

-- The step window shows a step's objectives as a checklist: the goal, its count on the right and a
-- tick once it's done, from either log style; the Quests tab keeps the log's own words.
function S.questStepChecklist()
  MOCK.questDone[783], MOCK.questDone[5261], MOCK.questDone[33] = true, true, true
  MOCK.questLog = { { questID = 7, objectives = { { text = "4/10 Kobold Vermin slain" } } } }
  S.login()
  local frame = questViewer()
  check(questText(frame, "Kobold Vermin slain 4/10") and not questText(frame, "4/10 Kobold Vermin slain"),
    "Forever's '4/10 goal' objective is a checklist row with the count on the right: " .. allText(frame))
  check(not shownTexture(frame, TICK), "an unfinished goal has no tick")
  MOCK.questLog[1].objectives = { { text = "Kobold Vermin slain: 10/10", finished = true },
    { text = "Kobold Worker slain: 2/10" } }
  MOCK.event("QUEST_LOG_UPDATE")
  check(questText(frame, "Kobold Vermin slain done") and questText(frame, "Kobold Worker slain 2/10"),
    "the classic 'goal: 2/10' style splits the same way; a finished goal says done: " .. allText(frame))
  local doneRow
  for _, c in ipairs({ frame:GetChildren() }) do
    if c.count and c.count._text == "done" and c:IsShown() then doneRow = c end
  end
  check(doneRow and doneRow.bar:IsShown() and math.abs(doneRow.bar:GetWidth() - doneRow.track:GetWidth()) < 1
    and math.abs(doneRow.bar._color[2] - 0.85) < 0.01, "with a full green bar")
  check(shownTexture(frame, TICK), "a finished goal is ticked")
  click(frame, "Quests")
  check(questText(win(), "Kobold Vermin slain: 10/10") and questText(win(), "Kobold Worker slain: 2/10"),
    "the Quests tab's step card keeps the log's own words, one goal per line")
  MOCK.questLog[1].objectives[1] = { text = "Kobold Vermin slain: 9/10" }
  MOCK.event("QUEST_LOG_UPDATE")
  check(not shownTexture(frame, TICK), "a pooled row loses its tick when it shows an unfinished goal")
end

function S.questWetlandsDig()
  -- In game (2026-11-12) Prospector Whelgar, beside Merrin, offered Uncovering the Past to a level
  -- 24 who had just taken Ormer's first hunt and Merrin's letter. The pickup comes then, not after
  -- the raptors (that sent you back to the cave), the raptor step shows the fragments, Ormer's
  -- second hunt and the rest of the fragments share the dig, and Ormer (nearer the dig) comes first.
  MOCK.race, MOCK.level, MOCK.questMap, MOCK.questX, MOCK.questY = "NightElf", 24, 1437, 38.8, 52.3
  for _, id in ipairs({ 463, 276, 277, 98282, 470, 98197, 279, 484, 281, 284, 285, 286, 98189, 305 }) do
    MOCK.questDone[id] = true
  end
  MOCK.questLog = { { questID = 294 }, { questID = 306 } }
  S.login()
  local frame = questViewer()
  check(questText(frame, "Levels 20-25") and questText(frame, "Accept - Uncovering the Past"),
    "Whelgar's pickup comes with Merrin's, before the raptors: " .. allText(frame))
  MOCK.questLog[#MOCK.questLog + 1] = { questID = 299 }
  MOCK.event("QUEST_ACCEPTED", 3, 299)
  check(questText(frame, "Complete - Ormer's Revenge") and questText(frame, "Uncovering the Past"),
    "the raptor hunt is next and shows the fragments on the way: " .. allText(frame))
  MOCK.questLog[1].isComplete = true
  MOCK.event("QUEST_LOG_UPDATE")
  check(questText(frame, "Turn in - Ormer's Revenge"), "then back to Ormer: " .. allText(frame))
  MOCK.questDone[294] = true
  table.remove(MOCK.questLog, 1)
  MOCK.event("QUEST_TURNED_IN", 294)
  check(questText(frame, "Accept - Ormer's Revenge"), "Ormer's second hunt follows the first: " .. allText(frame))
  MOCK.questLog[#MOCK.questLog + 1] = { questID = 295 }
  MOCK.event("QUEST_ACCEPTED", 3, 295)
  check(questText(frame, "Complete - Uncovering the Past") and questText(frame, "Sarltooth"),
    "the rest of the fragments share the dig with the hunt, with a Sarltooth warning: " .. allText(frame))
  for _, entry in ipairs(MOCK.questLog) do entry.isComplete = true end
  MOCK.event("QUEST_LOG_UPDATE")
  check(questText(frame, "UP NEXT") and questTextStarts(frame, "Turn in - Uncovering the Past"),
    "Ormer, nearer the dig, comes before Whelgar: " .. allText(frame))
end

function S.questWetlandsEnd()
  for _, section in ipairs(LevelingCodexQuests.ALLIANCE.sections) do
    if section.id == "wetlands" then
      for _, step in ipairs(section.steps) do
        if step.type == "boat" and step.name == "Stormwind Harbor - Auberdine" then
          check(step.ifOnQuest == 98209, "the Wetlands boat requires the unfinished Auberdine delivery")
        end
      end
    end
  end
  -- The Wetlands section ends in Auberdine: Nord'el for Thundris, then the ship to Stormwind for Darkshire.
  MOCK.race, MOCK.level, MOCK.questMap = "Skyborne", 30, 1439
  MOCK.questLog = { { questID = 98209, isComplete = true } }
  S.login()
  slash("quests")
  stepTool("Resume active quest")
  local frame = questViewer()
  check(questText(frame, "Turn in - Bloom of the Heavens"), "resume at the final Wetlands turn-in")
  check(not questText(frame, "Last step in this guide"), "the Wetlands turn-in is no longer the end of the route")
  MOCK.questDone[98209], MOCK.questLog = true, {}
  MOCK.event("QUEST_TURNED_IN", 98209)
  check(frame:IsShown() and questText(frame, "Auberdine - Stormwind Harbor"), "the route continues with the ship to Stormwind")
  check(questText(frame, "Darkshire"), "the next guide is the Darkshire chapter")
end

function S.questRouteEnd()
  -- The leveling route ends in Moonglade at 60: Umber's last hand-in is the final step.
  MOCK.level, MOCK.questMap = 60, 1450
  MOCK.questLog = { { questID = 1185, isComplete = true } }
  S.login()
  slash("quests")
  stepTool("Resume active quest")
  local frame = questViewer()
  check(questText(frame, "Turn in - Under the Chitin Was..."), "resume at the last turn-in of the route")
  check(questText(frame, "Last step in this guide"), "the final turn-in identifies itself as the last step")
  MOCK.questDone[1185], MOCK.questLog = true, {}
  MOCK.event("QUEST_TURNED_IN", 1185)
  check(frame:IsShown() and questText(frame, "End of the leveling guide"), "the guide shows its ending after the turn-in")
  check(not findButton(frame, function(label) return label == "Next" end), "the ending has no dead Next button")
  click(frame, "Hide")
  click(win(), "Show step window")
  check(frame:IsShown() and questText(frame, "End of the leveling guide"), "the end card can be reopened")
  click(frame, "Back")
  check(questText(frame, "Turn in - Under the Chitin Was..."), "Back can review the final step")
end


-- Each Alliance race starts in its own zone at level 1.
for name, start in pairs({ Dwarf = "Coldridge Valley", Gnome = "Coldridge Valley", NightElf = "Shadowglen",
    Skyborne = "Thendal Grove" }) do
  S["questStart" .. name] = function()
    MOCK.race, MOCK.level = name, 1
    S.login()
    check(questText(questViewer(), start), name .. " starts in " .. start)
    slash("quests")
    check(not findButton(win(), function(l) return l == "Northshire Valley" end), name .. " doesn't see the Human start")
    check(guideButton("Westfall"), name .. " joins the shared route at Westfall")
  end
end

-- Each Horde race starts in its own zone at level 1 and never sees the Alliance route.
for name, start in pairs({ Orc = { "Valley of Trials", "Your Place In The World" },
    Troll = { "Valley of Trials", "Your Place In The World" },
    Tauren = { "Camp Narache", "Camp Narache" },
    Scourge = { "Deathknell", "Deathknell" }, Skyborne = { "Thendal Grove", "Coming of Age" } }) do
  S["questStartHorde" .. name] = function()
    MOCK.faction, MOCK.race, MOCK.level = "Horde", name, 1
    S.login()
    check(questText(questViewer(), start[1]) and questText(questViewer(), start[2]),
      name .. " starts in " .. start[1])
    slash("quests")
    check(not findButton(win(), function(l) return l == "Northshire Valley" or l == "Westfall" end),
      name .. " doesn't see Alliance guides")
    MOCK.faction = nil
  end
end

-- Windshaper Skyborne share Zephras Isle with the High Order but take their own faction's chains.
function S.questHordeSkyborne()
  MOCK.faction, MOCK.race, MOCK.level, MOCK.questMap = "Horde", "Skyborne", 6, 2521
  S.login()
  slash("quests")
  check(routeHas("The Windshapers") and routeHas("Meddlesome Mages"), "Horde Skyborne get the Windshaper chain")
  check(not routeHas("The High Order") and not routeHas("A Magical Affront"), "Horde Skyborne don't get the High Order chain")
  MOCK.faction = nil
end

-- Kalimdor races who take the zeppelin to Silverpine at 12 get the alternate route there.
function S.questHordeSilverpine()
  MOCK.faction, MOCK.race, MOCK.level, MOCK.questMap = "Horde", "Orc", 13, 1421
  S.login()
  check(questText(questViewer(), "Tirisfal and Silverpine"), "an Orc in Silverpine at 13 is on the Silverpine alternate")
  MOCK.faction = nil
end

-- All Horde starts join the Barrens; each race only sees its own arrival quests.
function S.questHordeBarrens()
  MOCK.faction, MOCK.race, MOCK.level, MOCK.questMap = "Horde", "Tauren", 13, 1413
  S.login()
  check(questText(questViewer(), "The Crossroads"), "a level 13 Tauren in the Barrens is on the Crossroads guide")
  slash("quests")
  check(routeHas("Journey to the Crossroads") and not routeHas("Crossroads Conscription"),
    "Tauren turn in their own arrival quest, not the Durotar one")
  MOCK.faction = nil
end

-- Horde 30-60: a level 36 in Stranglethorn resumes its 35-37 chapter, the route ends at Karus in
-- Orgrimmar at 60, and the Horde's own Zul'Farrak guide opens at the door.
function S.questHordeStranglethorn()
  MOCK.faction, MOCK.race, MOCK.level, MOCK.questMap, MOCK.questX, MOCK.questY = "Horde", "Troll", 36, 1434, 32.0, 28.0
  S.login()
  local frame = questViewer()
  check(questText(frame, "Stranglethorn") and questText(frame, "Levels 35-37"),
    "a level 36 Troll at Grom'gol follows the Horde Stranglethorn chapter")
  click(frame, "Next")
  check(questText(frame, "Stranglethorn") and questText(frame, "Levels 35-37"), "Next stays in the chapter")
  MOCK.faction = nil
end

-- Player feedback: clicking a route switched to it without a word, and the Route sub-tab then led
-- with other routes, so it didn't look like you were on the one you picked.
-- The overview must describe the route being followed while guide pages are only previews.
-- Option summaries must update from the same choices that actually change the route.
function S.questTabOverview()
  MOCK.race, MOCK.level, MOCK.questMap = "Dwarf", 12, 1432
  MOCK.mapInfo = { [1432] = { name = "Loch Modan" }, [1439] = { name = "Darkshore" } }
  S.login()
  slash("quests")
  clickGuide("Loch Modan")
  click(win(), "Route")
  check(questText(win(), "Area: Loch Modan"), "the overview names the active route's area")
  check(questText(win(), "Pace: Fastest") and questText(win(), "Elites: Ask"), "the overview shows the active options")
  local viewer = questViewer()
  local before = MOCK.textUnder(viewer)
  guideButton("Darkshore"):Click()
  check(questText(win(), "PREVIEW") and questText(win(), "Area: Darkshore"), "a guide page labels its preview and area")
  check(MOCK.textUnder(viewer) == before, "browsing another area never changes the followed step")
  click(win(), "Start this route")
  check(questText(win(), "Darkshore") and questText(win(), "Following"), "starting updates the route overview")
  click(win(), "Setup")
  click(win(), "Every quest")
  click(win(), "Always skip")
  click(win(), "None")
  click(win(), "Done")
  check(questText(win(), "Pace: Every quest") and questText(win(), "Elites: Always skip")
    and questText(win(), "Dungeons: None"), "the closed setup still confirms every routing choice")
  if not MOCK.minimal then
    MOCK.mapInfo = nil
    C_Map.GetMapInfo = function() error("map data unavailable") end
    click(win(), "Route")
    check(questText(win(), "Darkshore") and not questText(win(), "Area: nil"), "missing area APIs keep the route readable")
  end
end

-- The journey must stay a single screen even when a route has hundreds of steps.
-- In-game report: the board's circles and tile headers were empty. Artwork paths
-- must reach SetTexture intact, including GossipFrame art outside Interface/Icons.
function S.questBoardIcons()
  MOCK.race, MOCK.level, MOCK.questMap = "Dwarf", 12, 1432
  S.login(); slash("quests")
  local function textures()
    local found = {}
    local function walk(frame)
      for _, region in ipairs(frame._regions) do
        if region._shown and region._type == "Texture" then
          check(not (region._path or ""):find("Interface\\Icons\\Interface\\", 1, true),
            "quest artwork paths must not receive a second icon-directory prefix")
          found[#found + 1] = region
        end
      end
      for _, child in ipairs(frame._children) do if child._shown then walk(child) end end
    end
    walk(win())
    return found
  end
  local function artwork(file)
    for _, texture in ipairs(textures()) do
      if texture._path == file then return texture end
    end
  end
  local map = "Interface\\Icons\\INV_Misc_Map_01"
  check(artwork(map), "journey area nodes and sidebar display game map artwork")
  click(win(), "Guides")
  check(artwork(map), "route tiles display game map artwork")
  click(win(), "Dungeons")
  check(artwork("Interface\\Icons\\INV_Misc_Head_Dragon_01"), "dungeon tiles display game artwork")
  click(win(), "Quest log")
  check(artwork("Interface\\GossipFrame\\AvailableQuestIcon"), "quest-log cards display quest artwork outside the icon directory")
  MOCK.missingTextures[map:lower()] = true
  click(win(), "Guides")
  local fallback = false
  for _, texture in ipairs(textures()) do
    if texture:GetTexture() == 134400 then fallback = true end
  end
  check(fallback, "unavailable board artwork displays the question-mark fallback")
end

function S.questBoardAreaMaps()
  local maps = { 1432, 1437, 1417 }
  local names = { "Loch Modan", "Wetlands", "Arathi Highlands" }
  local steps = {}
  MOCK.mapArt, MOCK.mapInfo, MOCK.mapOverlays = {}, {}, {}
  for i, map in ipairs(maps) do
    MOCK.mapInfo[map] = { name = names[i] }
    MOCK.mapArt[map] = {
      layers = { { layerWidth = 768, layerHeight = 512, tileWidth = 256, tileHeight = 256 } },
      textures = { { 900000 + i * 10 + 1, 900000 + i * 10 + 2, 900000 + i * 10 + 3,
        900000 + i * 10 + 4, 900000 + i * 10 + 5, 900000 + i * 10 + 6 } },
    }
    MOCK.mapOverlays[map] = { { textureWidth = 300, textureHeight = 270, offsetX = 150, offsetY = 110,
      fileDataIDs = { 901000 + i * 10 + 1, 901000 + i * 10 + 2, 901000 + i * 10 + 3, 901000 + i * 10 + 4 } } }
    steps[#steps + 1] = { type = "note", name = names[i] .. " stop", text = "Visit " .. names[i] .. ".", map = map }
  end
  LevelingCodexQuests.ALLIANCE.sections[#LevelingCodexQuests.ALLIANCE.sections + 1] = {
    id = "test-area-art", title = "Test area artwork", zone = 1432, levels = { 11, 18 }, steps = steps,
  }
  MOCK.race, MOCK.level, MOCK.questMap = "Dwarf", 12, 1432
  S.login(); slash("quests"); clickGuide("Test area artwork")
  if MOCK.minimal then
    check(questText(win(), "Map unavailable") and questText(win(), "Loch Modan"),
      "without map APIs the area preview keeps its name and explains unavailable art")
    return
  end
  local function artUnder(root)
    local found = {}
    local function walk(frame)
      for _, region in ipairs(frame._regions) do
        if region._shown and region._type == "Texture" and type(region._tex) == "number"
          and region._tex > 900000 and region._tex < 902000 then
          found[region._tex] = region
          for _, v in ipairs(region._coords or {}) do check(v >= 0 and v <= 1, "map tiles crop within their texture") end
        end
      end
      for _, child in ipairs(frame._children) do if child._shown then walk(child) end end
    end
    walk(root)
    return found
  end
  local art = artUnder(win())
  for i = 1, 3 do
    check(art[900000 + i * 10 + 2] and art[900000 + i * 10 + 5], "each journey area uses its own map tiles")
    check(art[901000 + i * 10 + 4], "each map includes explored terrain over its base parchment")
  end
  local edge = art[901014]._coords
  check(edge[2] <= 44 / 64 and edge[4] <= 14 / 16, "partial exploration tiles exclude power-of-two texture padding")
  local before = MOCK.textUnder(questViewer())
  click(win(), "Area 2: Wetlands")
  check(MOCK.textUnder(questViewer()) == before and not MOCK.openedMap, "map previews leave the followed step and world map alone")
  click(win(), "Guides")
  check(artUnder(win())[900012], "route cards use their zone's real map tiles")
  C_MapExplorationInfo.GetExploredMapTextures = function() error("exploration unavailable") end
  click(win(), "Route")
  check(artUnder(win())[900012], "unavailable exploration APIs keep the base map usable")
  C_Map.GetMapArtLayers = function() error("map art unavailable") end
  click(win(), "Route")
  check(questText(win(), "Map unavailable") and not next(artUnder(win())), "failed map APIs show a named placeholder and hide pooled map tiles")
  C_Map.GetMapArtLayers, C_Map.GetMapArtLayerTextures = nil, nil
  click(win(), "Guides"); click(win(), "Route")
  check(questText(win(), "Map unavailable"), "clients without map-art APIs keep the board usable")
end

function S.questBoardJourney()
  local steps = {}
  for i = 1, 36 do steps[#steps + 1] = { type = "note", name = "Loch stop " .. i, text = "Read the Loch instruction " .. i .. ".", map = 1432 } end
  steps[#steps + 1] = { type = "note", name = "Coastal stop", text = "Read the coastal instruction.", map = 1439 }
  steps[#steps + 1] = { type = "note", name = "Return stop", text = "Return to the Loch.", map = 1432 }
  LevelingCodexQuests.ALLIANCE.sections[#LevelingCodexQuests.ALLIANCE.sections + 1] = {
    id = "test-journey-board", title = "Test journey board", zone = 1432, levels = { 11, 18 }, steps = steps,
  }
  MOCK.race, MOCK.level, MOCK.questMap = "Dwarf", 12, 1432
  MOCK.mapInfo = { [1432] = { name = "Loch Modan" }, [1439] = { name = "Darkshore" } }
  S.login()
  slash("quests")
  clickGuide("Test journey board")
  local opener = findButton(win(), function(l) return l == "Hide step window" or l == "Show step window" end)
  local _, content = opener:GetPoint()
  local _, viewport = MOCK.ns.ui.canvasSize()
  check(content:GetHeight() <= viewport, "the route overview fits the available space without drawing the full itinerary")
  local before = MOCK.textUnder(questViewer())
  click(win(), "Area 2: Darkshore")
  check(questText(win(), "Coastal stop") and questText(win(), "AREA PREVIEW"), "an area node opens its own quest panel")
  check(MOCK.textUnder(questViewer()) == before, "area browsing leaves the followed quest and arrow alone")
  click(win(), "Area steps")
  check(questText(win(), "Coastal stop") and not questText(win(), "Loch stop 36"), "area steps contain only the selected leg")
  click(win(), "Back to journey")
  click(win(), "Area 1: Loch Modan")
  click(win(), "Area steps")
  check(not questText(win(), "Loch stop 36"), "long areas are paged")
  click(win(), "Next steps page")
  local oldPage = false
  for _, b in ipairs(MOCK.buttons(win())) do if b.tipTitle == "Note - Loch stop 1" then oldPage = true end end
  check(questText(win(), "Loch stop 7") and not oldPage, "the next page replaces the first six quest cards")
end

function S.questBoardDungeons()
  MOCK.level, MOCK.questMap = 20, 1436
  S.login()
  slash("quests")
  guidesView("Dungeons")
  local a = findButton(win(), function(l) return l == "Hall of Thanes" end)
  local b = findButton(win(), function(l) return l == "Ruins of Lordaeron" end)
  check(a and b, "the dungeon board includes the early runs")
  local _, _, _, ax, ay = a:GetPoint()
  local _, _, _, bx, by = b:GetPoint()
  check(bx >= ax + a:GetWidth() and ay == by, "dungeon cards sit side by side with space between them")
  click(win(), "Plan The Deadmines")
  check(LevelingCodexDB.questDungeonPlan["dungeon-deadmines"], "a tile plans its run without following it")
  check(not questText(questViewer(), "Enter the Deadmines"), "planning leaves the leveling guide active")
end

function S.questBoardSearch()
  local steps = { { type = "note", text = "Stay at the Loch.", map = 1432 } }
  for i = 1, 12 do steps[#steps + 1] = { type = "note", text = "Coastal errand " .. i, map = 1439 } end
  steps[#steps + 1] = { type = "accept", quest = 999181, name = "Needle Paperwork", text = "Pick up the paperwork.", map = 1439, min = 11 }
  steps[#steps + 1] = { type = "accept", quest = 999182, name = "Optional Paperwork", text = "An optional errand.", map = 1439, min = 11, optional = true }
  LevelingCodexQuests.ALLIANCE.sections[#LevelingCodexQuests.ALLIANCE.sections + 1] = {
    id = "test-board-search", title = "Test board search", zone = 1432, levels = { 11, 18 }, steps = steps,
  }
  MOCK.race, MOCK.level, MOCK.questMap = "Dwarf", 12, 1432
  S.login(); slash("quests")
  local before = MOCK.textUnder(questViewer())
  click(win(), "Guides")
  LevelingCodexQuestSearch:SetText("Needle Paperwork")
  MOCK.fire(LevelingCodexQuestSearch, "OnEnterPressed")
  local match = findButton(win(), function(l) return l == "Accept - Needle Paperwork" end)
  check(match, "quest-name searches retain a card for the matching quest")
  match:Click()
  check(questText(win(), "Needle Paperwork"), "search opens the area and card page containing the matching quest")
  check(MOCK.textUnder(questViewer()) == before, "search previews leave the followed step alone")
  click(win(), "Guides")
  LevelingCodexQuestSearch:SetText("Optional Paperwork")
  MOCK.fire(LevelingCodexQuestSearch, "OnEnterPressed")
  check(not findButton(win(), function(l) return l == "Accept - Optional Paperwork" end)
    and questText(win(), "outside your current route options"), "filtered matches explain their exclusion instead of opening an unrelated area")
  click(win(), "Setup"); click(win(), "Your route"); click(win(), "Every quest")
  click(win(), "Guides")
  LevelingCodexQuestSearch:SetText("Optional Paperwork")
  MOCK.fire(LevelingCodexQuestSearch, "OnEnterPressed")
  local optional = findButton(win(), function(l) return l == "Accept - Optional Paperwork" end)
  check(optional, "enabling optional quests makes the search result navigable")
  optional:Click()
  check(questText(win(), "Optional Paperwork"), "the enabled match opens its own area page")
end

function S.questBoardExternalGuide()
  local sections = LevelingCodexQuests.ALLIANCE.sections
  for _, name in ipairs({ "A", "B" }) do
    sections[#sections + 1] = { id = "board-run-" .. name, title = "Board run " .. name, zone = 1436, levels = { 13, 18 }, side = true, category = "dungeon", steps = {
      { type = "note", phase = "prepare", text = "Prepare for " .. name },
      { type = "note", phase = "inside", text = "Inside " .. name },
      { type = "note", phase = "after", text = "After " .. name },
    } }
  end
  sections[#sections + 1] = { id = "board-linked-route", title = "Board linked route", zone = 1436, levels = { 13, 18 }, steps = {
    { type = "note", text = "A related guide is available.", guide = "board-run-B" },
  } }
  MOCK.level, MOCK.questMap = 14, 1436
  S.login(); slash("quests"); clickGuide("Board linked route")
  guidesView("Dungeons"); click(win(), "Board run A"); click(win(), "Turn-ins")
  stepTool("Plan Board run B")
  local prepare = findButton(win(), function(l) return l == "Prepare" end)
  local after = findButton(win(), function(l) return l == "Turn-ins" end)
  check(prepare and prepare.codexOn and after and not after.codexOn, "opening a related guide clears the previous dungeon's phase selection")
end

-- Area headings follow travel order, including returning to an earlier area.
function S.questTabItinerary()
  LevelingCodexQuests.ALLIANCE.sections[#LevelingCodexQuests.ALLIANCE.sections + 1] = {
    id = "test-itinerary", title = "Test travel itinerary", zone = 1432, levels = { 11, 18 }, steps = {
      { type = "note", name = "First stop", text = "First stop.", map = 1432 },
      { type = "note", name = "Second stop", text = "Second stop.", map = 1439 },
      { type = "note", name = "Return stop", text = "Return stop.", map = 1432 },
    },
  }
  MOCK.race, MOCK.level, MOCK.questMap = "Dwarf", 12, 1432
  MOCK.mapInfo = { [1432] = { name = "Loch Modan" }, [1439] = { name = "Darkshore" } }
  S.login(); slash("quests"); clickGuide("Test travel itinerary")
  local positions = {}
  for i, name in ipairs({ "Area 1: Loch Modan", "Area 2: Darkshore", "Area 3: Loch Modan" }) do
    local b = findButton(win(), function(l) return l == name end)
    check(b, "consecutive area node is available: " .. name)
    positions[i] = select(4, b:GetPoint())
  end
  check(positions[1] < positions[2] and positions[2] < positions[3], "area nodes preserve route order, including a return visit")
  local before = MOCK.textUnder(questViewer())
  click(win(), "Area 3: Loch Modan")
  check(questText(win(), "Return stop") and MOCK.textUnder(questViewer()) == before, "a return-area preview is independent of the followed step")
end

-- Planning pickups and actively following a dungeon are independent states.
function S.questTabDungeonStates()
  MOCK.race, MOCK.level, MOCK.questMap = "Human", 20, 1436
  S.login()
  slash("quests")
  guidesView("Dungeons")
  click(win(), "The Deadmines")
  check(questText(win(), "Not planned") and questText(win(), "PREVIEW"), "an unplanned dungeon opens as a preview")
  check(findButton(win(), function(l) return l == "Prepare" end) and findButton(win(), function(l) return l == "Inside" end) and findButton(win(), function(l) return l == "Turn-ins" end),
    "the dungeon page explains its three stages")
  local pickup
  for _, b in ipairs(MOCK.buttons(win())) do
    if b:IsShown() and type(b.tipTitle) == "string" and b.tipTitle:find("^Accept %- ") then pickup = b; break end
  end
  check(pickup, "the dungeon preview has a pickup to inspect")
  pickup:Click()
  check(questText(win(), "FOLLOWING") and questText(win(), "PREVIEW"),
    "inspecting a dungeon step keeps the followed leveling route in the overview")
  click(win(), "Plan this run")
  check(questText(win(), "Planned") and questText(win(), "PREVIEW"), "planning leaves the leveling route active")
  click(win(), "Start inside")
  click(win(), "Guides")
  click(win(), "Dungeons")
  click(win(), "The Deadmines")
  check(questText(win(), "Following") and questText(win(), "Planned"), "a followed dungeon still confirms its pickup plan")
end

function S.questTabStagePreview()
  LevelingCodexQuests.ALLIANCE.sections[#LevelingCodexQuests.ALLIANCE.sections + 1] = {
    id = "test-stage-run", title = "Test stage run", zone = 1436, levels = { 20, 30 }, side = true, category = "dungeon",
    steps = {
      { type = "note", phase = "prepare", text = "Prepare for the test run." },
      { type = "note", phase = "inside", text = "Inside the test run." },
      { type = "note", phase = "after", text = "Finish the test run." },
    },
  }
  MOCK.race, MOCK.level, MOCK.questMap = "Human", 26, 1436
  S.login()
  slash("quests")
  guidesView("Dungeons")
  click(win(), "Test stage run")
  click(win(), "Start inside")
  check(questText(questViewer(), "Inside the test run."), "the run is following its inside phase")
  guidesView("Dungeons")
  click(win(), "The Deadmines")
  for _, b in ipairs(MOCK.buttons(win())) do
    if type(b.tipTitle) == "string" and b.tipTitle:find("^Accept %- ") then b:Click(); break end
  end
  guidesView("Dungeons")
  click(win(), "Test stage run")
  check(findButton(win(), function(l) return l == "Inside (now)" end) and not findButton(win(), function(l) return l == "Prepare (now)" end),
    "another dungeon's step preview cannot move the followed dungeon's stage highlight")
end

function S.questRoutePick()
  MOCK.race, MOCK.level, MOCK.questMap = "Dwarf", 12, 1432
  S.login()
  local frame = questViewer()
  check(questText(frame, "Levels 11-18"), "the Dwarf starts on Loch Modan")
  slash("quests")
  check(questText(win(), "Following") and questText(win(), "Loch Modan"), "Journey names the followed route")
  local row = guideButton("Darkshore")
  check(row, "Darkshore is listed under Guides", 2)
  row:Click()
  check(not questText(frame, "Levels 12-20"), "clicking a guide row doesn't switch routes")
  check(findButton(win(), function(l) return l == "Start this route" end), "its page offers Start this route")
  check(questText(win(), "until you start this one"), "the page says which route you stay on")
  check(questText(win(), "Area:"), "the preview identifies the selected area")
  -- a step row of a route you're only previewing doesn't move the step window
  local stepRow
  for _, b in ipairs(MOCK.buttons(win())) do
    if b:IsShown() and type(b.tipTitle) == "string" and b.tipTitle:find("^Accept %- ") then stepRow = b; break end
  end
  check(stepRow, "the preview lists Darkshore's pickups", 2)
  stepRow:Click()
  check(questText(frame, "Levels 11-18") and not questText(frame, "Levels 12-20"),
    "clicking a step of a previewed route keeps the step window on yours")
  click(win(), "Start this route")
  check(questText(frame, "Levels 12-20"), "Start this route switches the step window")
  check(chatHas("Now following Darkshore"), "starting a route says so in chat")
  check(questText(win(), "Following") and findButton(win(), function(l) return l == "Area steps" end),
    "Start opens the new route's journey board")
  check(questText(win(), "Darkshore"), "the journey confirms which route started")
  MOCK.advance(31)
  click(win(), "Route")
  check(not questText(win(), "Started. The step window"), "the confirmation goes after half a minute")
  clickGuide("Darkshore")
  check(questText(win(), "You are on this route."), "the page of the route you're on says so")
  click(win(), "Route")
  local preview = guideButton("Loch Modan")
  check(preview, "Routes offers another route")
  preview:Click()
  check(questText(frame, "Levels 12-20"), "previewing another route keeps you on yours")
  click(win(), "Back to guides"); click(win(), "Route")
  check(questText(win(), "Following") and questText(win(), "Darkshore"), "Journey keeps the followed route after previewing")
  click(win(), "Change route")
  check(guideButton("Darkshore"), "Change route opens the guide list")
  -- a route above your level says so on its page
  local later = guideButton("Duskwood")
  check(later, "Duskwood is listed under Guides", 2)
  later:Click()
  check(questText(win(), "It starts at level 21; you are 12."), "a later route's page says when it starts")
end

local function hillsbradNote()
  for _, section in ipairs(LevelingCodexQuests.HORDE.sections) do
    if section.id == "hillsbrad-30" then
      for n, step in ipairs(section.steps) do
        if step.type == "note" then return section, n, step end
      end
    end
  end
end

-- Player feedback: Tarren Mill's quest log clean-up note came back after every /reload until Next.
function S.questNoteOnce()
  MOCK.faction, MOCK.race, MOCK.level, MOCK.questMap = "Horde", "Orc", 30, 1441
  S.login()
  slash("quests")
  clickGuide("Tarren Mill, Alterac and Hammerfall")
  local frame = questViewer()
  check(questText(frame, "Clean out your quest log"), "Tarren Mill starts with the clean-up note")
  click(frame, "Next")
  check(not questText(frame, "Clean out your quest log"), "Next passes the note")
  local saved = false
  for key in pairs(LevelingCodexCharDB.questSkips or {}) do
    if key:find("^hillsbrad%-30:note:") then saved = true end
  end
  check(saved, "the passed note is kept with the character's skips")
  MOCK.faction = nil
end

-- After a reload: a note passed with Next (saved) stays passed.
function S.questNoteSaved()
  local _, n = hillsbradNote()
  check(n, "hillsbrad-30 has a note step", 2)
  LevelingCodexCharDB = { questSkips = { ["hillsbrad-30:note:" .. n .. ":1"] = true } }
  MOCK.faction, MOCK.race, MOCK.level, MOCK.questMap = "Horde", "Orc", 30, 1441
  S.login()
  slash("quests")
  clickGuide("Tarren Mill, Alterac and Hammerfall")
  check(not questText(questViewer(), "Clean out your quest log"), "a saved note doesn't come back after a reload")
  MOCK.faction = nil
end

-- Without SavedVariables: a later step of the chapter the game finished passes the note too.
function S.questNoteLater()
  MOCK.faction, MOCK.race, MOCK.level, MOCK.questMap = "Horde", "Orc", 30, 1441
  MOCK.questDone[1145] = true
  S.login()
  slash("quests")
  clickGuide("Tarren Mill, Alterac and Hammerfall")
  check(not questText(questViewer(), "Clean out your quest log"),
    "the note is passed once a later quest of the chapter is turned in")
  MOCK.faction = nil
end

function S.questHordeRouteEnd()
  MOCK.faction, MOCK.race, MOCK.level, MOCK.questMap = "Horde", "Orc", 60, 1454
  MOCK.questLog = { { questID = 4511, isComplete = true } }
  S.login()
  slash("quests")
  stepTool("Resume active quest")
  local frame = questViewer()
  check(questText(frame, "Turn in - Calm Before the Storm") and questText(frame, "Last step in this guide"),
    "the Horde route's last step is the Calm Before the Storm hand-in")
  MOCK.questDone[4511], MOCK.questLog = true, {}
  MOCK.event("QUEST_TURNED_IN", 4511)
  check(questText(frame, "End of the leveling guide"), "the Horde guide shows its ending at 60")
  MOCK.faction = nil
end

function S.questHordeDungeon()
  MOCK.faction, MOCK.race, MOCK.level, MOCK.questMap = "Horde", "Tauren", 46, nil
  MOCK.instanceName, MOCK.instanceID = "Zul'Farrak", 209
  S.login()
  local frame = questViewer()
  check(questText(frame, "Boss - Antu'sul") and chatHas("Zul'Farrak: the step window follows its guide"),
    "zoning into Zul'Farrak opens the Horde guide at its first boss")
  MOCK.faction, MOCK.instanceName, MOCK.instanceID = nil, nil, nil
end

-- Reported in game: Sovik's quest is behind gossip, so leaving Orgrimmar after
-- only visiting the vendor sends the player back from Booty Bay.
local function sovikPickup(dungeon, withoutRigWars)
  MOCK.faction, MOCK.race, MOCK.level = "Horde", "Orc", 30
  MOCK.questMap, MOCK.questX, MOCK.questY = 1454, 75.49, 25.36
  LevelingCodexDB = { questDungeonPlan = { ["dungeon-gnomeregan"] = true } }
  MOCK.questLog = withoutRigWars and {} or { { questID = 2841 } }
  if not dungeon then
    for _, section in ipairs(LevelingCodexQuests.HORDE.sections) do
      if not section.side and not section.alternate then
        for _, step in ipairs(section.steps) do
          if step.quest == 2842 then break end
          if step.quest and step.quest ~= 2841 then MOCK.questDone[step.quest] = true end
        end
        if section.id == "hillsbrad-30" then break end
      end
    end
  end
  S.login()
  slash("quests")
  if dungeon then
    guidesView("Dungeons")
    click(win(), "Gnomeregan")
    click(win(), "Follow this guide")
    if withoutRigWars then
      check(questText(questViewer(), "Accept - Rig Wars"), "Nogg is offered first")
      click(questViewer(), "Next")
    end
  else
    clickGuide("Tarren Mill, Alterac and Hammerfall")
    -- Travel and clean-up notes before the city pickups still need acknowledging.
    for _ = 1, 20 do
      if questTextStarts(questViewer(), "Sovik") then break end
      click(questViewer(), "Next")
    end
  end
  local frame = questViewer()
  check(questText(frame, "Accept - Chief Engineer Scooty"), "Sovik's pickup is current")
  check(questText(frame, "What else do you have to say?"), "Sovik's pickup explains the required gossip choice")
  check(questText(frame, "quest log") and questText(frame, "Orgrimmar"), "confirm the quest before leaving Orgrimmar")
  MOCK.event("GOSSIP_CLOSED")
  check(questText(frame, "Accept - Chief Engineer Scooty"), "closing gossip cannot acknowledge the pickup")
  MOCK.questLog[#MOCK.questLog + 1] = { questID = 2842 }
  MOCK.event("QUEST_ACCEPTED", 2, 2842)
  check(not questTextStarts(frame, "Sovik"), "accepting the quest advances past Sovik")
end

function S.questSovikDungeon() sovikPickup(true) end
function S.questSovikRoute() sovikPickup(false) end
function S.questSovikWithoutRigWars() sovikPickup(true, true) end

local function incendiariesAfterUse(ready)
  MOCK.faction, MOCK.race, MOCK.level = "Horde", "Orc", 56
  MOCK.questMap, MOCK.questX, MOCK.questY = 1420, 83.2, 69.1
  if ready then MOCK.questLog = { { questID = 5096, isComplete = true } }
  else MOCK.questDone[5096] = true end
  for _, section in ipairs(LevelingCodexQuests.HORDE.sections) do
    if section.id == "plaguelands-56" then
      for _, step in ipairs(section.steps) do
        if step.type == "accept" and step.quest == 5096 then break end
        if step.quest then MOCK.questDone[step.quest] = true end
      end
    end
  end
  S.login()
  slash("quests")
  clickGuide("Plaguelands: the Bulwark and Tirion Fordring")
  local frame = questViewer()
  for _ = 1, 12 do
    if questTextStarts(frame, "Take a Flame in a Bottle") or questTextStarts(frame, "Garush hands out") then break end
    click(frame, "Next")
  end
  check(not questTextStarts(frame, "Take a Flame in a Bottle"), "a finished Scarlet Diversions never sends you back for an incendiary")
  check(questTextStarts(frame, "Garush hands out"), "the route continues to the Argent Dawn pickup")
end

function S.questIncendiariesDone() incendiariesAfterUse(false) end
function S.questIncendiariesReady() incendiariesAfterUse(true) end

local function upperSpireDialoguePickup(quest, name)
  MOCK.race, MOCK.level, MOCK.questMap = "Human", 60, nil
  S.login()
  slash("quests")
  guidesView("Dungeons")
  click(win(), "Upper Blackrock Spire")
  click(win(), "Start inside")
  local frame = questViewer()
  local found = false
  for _ = 1, 60 do
    -- The pickup instructions are on the current card, not in UP NEXT.
    if questText(frame, "Accept - " .. name) and questText(frame, "dialogue") then found = true; break end
    local nextButton = findButton(frame, function(l) return l == "Next" end)
    if not nextButton then break end
    nextButton:Click()
  end
  check(found, name .. " is offered before receiving its supplied quest item")
  MOCK.questLog = { { questID = quest } }
  MOCK.event("QUEST_ACCEPTED", 1, quest)
  check(not questTextStarts(frame, quest == 5160 and "Awbee" or "After The Beast"), "accepting the NPC quest advances the guide")
end

function S.questAwbeePickup() upperSpireDialoguePickup(5160, "The Matron Protectorate") end
function S.questFinklePickup() upperSpireDialoguePickup(5047, "Finkle Einhorn, At Your Service!") end

function S.questHearthModernCooldown()
  for _, section in ipairs(LevelingCodexQuests.ALLIANCE.sections) do
    if section.id == "northshire" then
      table.insert(section.steps, 1, { type = "hearth", bind = "Goldshire", map = 1429, x = 47, y = 41,
        text = "Return to Goldshire, then talk to the flight master." })
    end
  end
  MOCK.bind, MOCK.bags[6948], MOCK.time = "Goldshire", 1, 20
  GetItemCooldown = nil
  C_Item.GetItemCooldown = function(id) if id == 6948 then return 10, 3600, true end end
  C_Container.GetItemCooldown = function(bag, slot) return 0, 0, true end
  S.login()
  check(questText(questViewer(), "ready in 60 min"), "modern item cooldown does not mistake an item ID for a bag")
  local b = LevelingCodexQuestItem
  check(b and b:IsShown() and questText(b, "60m"), "clickable hearthstone shows its live cooldown")
  MOCK.advance(61)
  check(questText(b, "59m"), "clickable item cooldown updates while the step stays current")
end

function S.questFlightRouteInitialization()
  local initialized
  TaxiNodeOnButtonEnter = function(button) initialized = button end
  local original = TakeTaxiNode
  TakeTaxiNode = function(slot)
    check(initialized == _G["TaxiButton" .. slot], "initialize the destination route before taking a connecting flight")
    original(slot)
  end
  _G.TaxiButton2 = CreateFrame("Button", "TaxiButton2", UIParent)
  S.questTravelFlight()
end

function S.questCompletedSet()
  C_QuestLog.IsQuestFlaggedCompleted = function() return false end
  C_QuestLog.GetAllCompletedQuestIDs = function() return { [783] = true, [92710] = true } end
  S.login()
  check(not questText(questViewer(), "Accept - A Threat Within"), "completed quest ID sets skip earlier pickups on a fresh DB")
end

function S.questDungeonPreparation()
  MOCK.race, MOCK.level, MOCK.questMap = "Human", 24, 1437
  S.login()
  slash("quests")
  guidesView("Dungeons")
  click(win(), "Excavation Site: Wetlands")
  click(win(), "Prepare quests")
  check(LevelingCodexDB.questDungeonPlan["dungeon-excavation-site"], "preparation plans the dungeon pickups while leveling")
  check(questText(questViewer(), "Songblade Search"), "prepare offers the Lakeshire prerequisite before the run level")
  -- Finish every outdoor quest and travel step through player acknowledgements.
  for _ = 1, 60 do
    local frame = questViewer()
    check(not questTextStarts(frame, "Meet the group at the upper dig"), "preparing never sends you to enter the dungeon")
    if findButton(frame, function(l) return l == "Return to leveling" end) == nil then break end
    click(frame, "Next")
  end
  check(not findButton(questViewer(), function(l) return l == "Return to leveling" end), "finishing preparation returns to leveling")
end

function S.questDungeonIncompletePreparation()
  MOCK.level, MOCK.questMap = 28, 1437
  LevelingCodexDB = { questDungeonPlan = { ["dungeon-excavation-site"] = true } }
  MOCK.questLog = { { questID = 98815 }, { questID = 95772 }, { questID = 95647 } }
  S.login()
  check(not findButton(questViewer(), function(l) return l == "Run Excavation Site: Wetlands" end),
    "three quests do not declare the dungeon ready while outdoor prerequisites remain")
end

local function classSideFixture()
  local function step(kind, id, name)
    return { type = kind, quest = id, name = name, text = "Test class chain.", min = 10, level = 10,
      chain = id == 999002 and { 999001 } or nil }
  end
  local sections = LevelingCodexQuests.ALLIANCE.sections
  sections[#sections + 1] = { id = "test-class-side", title = "Warrior: Test Chain",
    zone = 1436, levels = { 10, 12 }, side = true, class = "WARRIOR", steps = {
      step("accept", 999001, "First class quest"),
      step("complete", 999001, "Find first item"), step("complete", 999001, "Find second item"),
      step("turnin", 999001, "First class quest"),
      step("accept", 999002, "Second class quest"), step("turnin", 999002, "Second class quest"),
    } }
end

function S.questClassSide()
  classSideFixture()
  MOCK.level, MOCK.questMap = 13, 1436
  S.login()
  check(questText(questViewer(), "Accept - Report to Gryan Stoutmantle"), "class quests do not interrupt the route")
  slash("quests")
  clickGuide("Warrior: Test Chain")
  check(questText(questViewer(), "Accept - First class quest"), "selecting the side section follows its quest")
  click(questViewer(), "Next")
  check(questText(questViewer(), "Accept - Report to Gryan Stoutmantle"), "skipping the chain returns to leveling")
  clickGuide("Warrior: Test Chain")
  check(questText(questViewer(), "Accept - First class quest"), "reopening a class guide restores unfinished quests")
  stepTool("Return to leveling")
  check(questText(questViewer(), "Accept - Report to Gryan Stoutmantle"), "you can leave a class guide early")
  clickGuide("Warrior: Test Chain")
  MOCK.questLog = { { questID = 999001 } }
  MOCK.event("QUEST_ACCEPTED", 1, 999001)
  check(questText(questViewer(), "Complete - Find first item"), "the side guide advances on quest events")
  click(questViewer(), "Next")
  check(questText(questViewer(), "Complete - Find second item"), "Next advances one part of a multi-part objective")
  MOCK.questLog[1].isComplete = true
  MOCK.event("QUEST_LOG_UPDATE")
  check(questText(questViewer(), "Turn in - First class quest"), "the turn-in still follows the final objective")
  MOCK.questDone[999001], MOCK.questDone[999002] = true, true
  MOCK.questLog = {}
  MOCK.event("QUEST_TURNED_IN", 999002)
  check(questText(questViewer(), "Accept - Report to Gryan Stoutmantle"), "finishing returns to the same leveling step")
  click(win(), "Settings")
  click(win(), "Show class quests")
  click(win(), "Quests")
  check(not findButton(win(), function(l) return l == "Warrior: Test Chain" end), "hidden side sections are not selectable")
end

function S.questDetourLibrary()
  local sections = LevelingCodexQuests.ALLIANCE.sections
  sections[#sections + 1] = { id = "test-dungeon", title = "Test Dungeon", zone = 1436,
    levels = { 13, 18 }, side = true, category = "dungeon", verified = false, steps = {
      { type = "accept", phase = "prepare", quest = 999011, name = "Dungeon Test Pickup", min = 13, text = "Talk to the guide." },
      { type = "dungeon", phase = "prepare", name = "Test Dungeon", text = "Enter with your group." },
      { type = "accept", phase = "inside", quest = 999012, name = "Dungeon Test Inside", min = 15, text = "Talk to the prisoner." },
      { type = "turnin", phase = "after", quest = 999011, name = "Dungeon Test Pickup", text = "Return to the guide." },
      { type = "turnin", phase = "after", quest = 999012, name = "Dungeon Test Inside", text = "Return to the prisoner." },
    } }
  MOCK.level, MOCK.questMap = 13, 1436
  S.login()
  slash("quests")
  click(win(), "Settings")
  click(win(), "Show class quests")
  click(win(), "Quests")
  guidesView("Dungeons")
  click(win(), "Test Dungeon")
  check(findButton(win(), function(l) return l == "Prepare" end) and findButton(win(), function(l) return l == "Inside" end)
    and findButton(win(), function(l) return l == "Turn-ins" end), "dungeon stages are selectable")
  click(win(), "Inside")
  check(questText(win(), "Requires level 15"), "the inside checklist shows the actual level gate")
  click(win(), "Follow this guide")
  check(questText(questViewer(), "Dungeon Test Pickup"), "dungeon guide starts independently of class quests")
  MOCK.questLog = { { questID = 999011, title = "Dungeon Test Pickup", objectives = { { text = "Dungeon widgets: 0/2" } } } }
  MOCK.event("QUEST_ACCEPTED", 1, 999011)
  check(questText(questViewer(), "Enter with your group"), "acceptance advances to the dungeon entrance")
  MOCK.questLog[2] = { questID = 999012, isComplete = true }
  MOCK.event("QUEST_LOG_UPDATE")
  click(win(), "After the run")
  check(questText(questViewer(), "Turn in - Dungeon Test Inside") and not questText(questViewer(), "Turn in - Dungeon Test Pickup"),
    "the after-run phase skips unfinished turn-ins")
  stepTool("Return to leveling")
  check(questText(questViewer(), "Report to Gryan Stoutmantle"), "return restores the leveling step")
  click(win(), "Quest log")
  click(win(), "Track Dungeon Test Pickup")
  check(questText(questViewer(), "TRACKING") and questText(questViewer(), "Dungeon Test Pickup"), "pinned quests stay visible across guides")
  click(win(), "Guides")
  local search = _G.LevelingCodexQuestSearch
  check(search and search:IsShown(), "search field is available")
  search:SetText("Dungeon Test Inside")
  MOCK.fire(search, "OnEnterPressed")
  check(questText(win(), "Dungeon Test Inside"), "search finds a quest inside a detour")
  MOCK.questLog = {}
  MOCK.event("QUEST_TURNED_IN", 999011)
  check(not questText(questViewer(), "TRACKING"), "completed quests disappear from the pinned list")
end

function S.questDungeonContent()
  MOCK.level, MOCK.questMap = 15, 1455
  MOCK.questDone[96392], MOCK.questDone[96390], MOCK.questDone[96391] = true, true, true
  S.login()
  slash("quests")
  guidesView("Dungeons")
  click(win(), "Hall of Thanes")
  check(guideHas("Old Ironforge Incursion"), "Hall of Thanes shows its outdoor unlock")
  click(win(), "Inside")
  check(guideHas("The Treaty of Understanding"), "its inside checklist includes the starter")
  click(win(), "Follow this guide")
  check(questText(questViewer(), "Accept - Old Ironforge Incursion"), "completed map prep leads directly to the dungeon pickup")
  click(questViewer(), "Return to leveling")
  MOCK.instanceName, MOCK.instanceID = "The Hall of Thanes", 3065
  MOCK.event("PLAYER_ENTERING_WORLD")
  click(win(), "Follow this guide")
  check(questText(questViewer(), "Accept - An Ancient Grudge"), "reopening inside starts with the first obtainable inside quest")
  click(questViewer(), "Return to leveling")
  guidesView("Special")
  click(win(), "Cozy Sleeping Bag")
  click(win(), "Follow this guide")
  check(questText(questViewer(), "Accept - ... and that note you found") and questText(questViewer(), "Alexston Farmstead"),
    "the Alliance sleeping bag detour starts in Westfall")
end

function S.questAlternateSharedPickup()
  local sections = LevelingCodexQuests.ALLIANCE.sections
  for _, suffix in ipairs({ "First", "Second" }) do
    sections[#sections + 1] = { id = "alternate-" .. suffix, title = "Alternate " .. suffix,
      zone = 1436, levels = { 13, 18 }, alternate = true, verified = false, steps = {
        { type = "accept", quest = 999020, name = "Shared Alternate Pickup", text = "Talk to the guide." },
      } }
  end
  MOCK.level, MOCK.questMap = 13, 1436
  S.login()
  slash("quests")
  clickGuide("Alternate First")
  check(questText(questViewer(), "Accept - Shared Alternate Pickup"), "the first alternate offers the quest")
  click(questViewer(), "Next")
  clickGuide("Alternate Second")
  check(questText(questViewer(), "Accept - Shared Alternate Pickup"), "manual skips stay in their own alternate")
  MOCK.questDone[999020] = true
  MOCK.event("QUEST_TURNED_IN", 999020)
  check(not questText(questViewer(), "Accept - Shared Alternate Pickup"), "game completion is shared across alternates")
end

function S.questSouthshoreTurnin()
  local turtle = { questID = 555, objectives = { { text = "Turtle Meat: 1/10" } } }
  MOCK.race, MOCK.level, MOCK.questMap = "Human", 33, 1416
  MOCK.questLog = { turtle, { questID = 98071, isComplete = true } }
  for _, id in ipairs({ 98059, 647, 98219, 536, 559, 560, 561, 562, 659 }) do MOCK.questDone[id] = true end
  S.login()
  slash("quests")
  stepTool("Resume active quest")
  local frame = questViewer()
  check(questText(frame, "Turtle Meat 1/10"), "the level 33 route is following the turtle objective")

  MOCK.questMap, MOCK.questX, MOCK.questY = 1424, 52.13, 58.74
  MOCK.event("ZONE_CHANGED_NEW_AREA")
  check(questText(frame, "Turtle Meat 1/10"), "the ready turn-in does not switch to the older Southshore alternate")
  MOCK.questDone[98071], MOCK.questLog = true, { turtle }
  MOCK.event("QUEST_TURNED_IN", 98071)
  MOCK.event("QUEST_LOG_UPDATE")
  check(questText(frame, "Turtle Meat 1/10"), "turning in Brewer's Trade keeps the turtle objective in view")
end

function S.questPinCapacity()
  MOCK.level, MOCK.questMap = 13, 1436
  for i = 1, 4 do MOCK.questLog[i] = { questID = 999030 + i, title = "Pin test " .. i } end
  S.login()
  slash("quests")
  click(win(), "Quest log")
  for i = 1, 3 do click(win(), "Track Pin test " .. i) end
  MOCK.questLog[1].isComplete = true
  MOCK.event("QUEST_LOG_UPDATE")
  click(win(), "Track Pin test 4")
  check(not questText(questViewer(), "Pin test 1") and questText(questViewer(), "Pin test 4"),
    "finishing objectives frees a pin slot for a new quest")
end

function S.questLibraryResume()
  local sections = LevelingCodexQuests.ALLIANCE.sections
  for i, name in ipairs({ "Earlier Active Quest", "Local Active Quest" }) do
    local id, map = 999040 + i, 1454 + i
    sections[#sections + 1] = { id = "active-test-" .. i, title = name, zone = map,
      levels = { 49, 50 }, verified = false, steps = {
        { type = "accept", quest = id, name = name, map = map, text = "Talk to the guide." },
        { type = "complete", quest = id, name = name, map = map, text = "Work on the objective." },
        { type = "turnin", quest = id, name = name, map = map, text = "Return to the guide." },
      } }
  end
  MOCK.level, MOCK.questMap = 50, 1456
  MOCK.questLog = {
    { questID = 999041, title = "Earlier Active Quest", objectives = { { text = "Widgets: 1/20" } } },
    { questID = 999042, title = "Local Active Quest", objectives = { { text = "Gizmos: 0/10" } } },
  }
  S.login()
  slash("quests")
  stepTool("Resume active quest")
  check(questText(questViewer(), "Complete - Local Active Quest"), "the local active quest takes precedence")
  click(win(), "Quest log")
  click(win(), "Show Earlier Active Quest")
  check(questText(questViewer(), "Complete - Earlier Active Quest") and questText(questViewer(), "Widgets 1/20"),
    "the library follows an unfinished objective from an earlier section")
end

function S.questRivergladesPreviewProgress()
  local riverglades = "Riverglades: Sunnyglade and the Twilight's Shroud"
  MOCK.race, MOCK.level, MOCK.questMap = "Human", 40, 1434
  S.login()
  slash("quests")
  clickGuide("Stranglethorn and the Swamp of Sorrows")
  MOCK.questLog = { { questID = 617, objectives = { { text = "Bundles of Akiris Reed: 0/10" } } } }
  MOCK.event("QUEST_LOG_UPDATE")
  stepTool("Resume active quest")
  clickGuide("The Drowned City")
  click(win(), "Follow this guide")
  check(questText(questViewer(), "The Drowned City"), "the dungeon is now the active guide")

  local tile = guideButton(riverglades)
  check(tile, "Riverglades is visible in Routes")
  local function completeBadge()
    return ("\n" .. MOCK.textUnder(win()) .. "\n"):find("\nComplete\n", 1, true)
  end
  check(not completeBadge(), "an untouched Riverglades tile does not show Complete")
  tile:Click()
  check(questText(win(), "Saving Sunnyglade") and questText(win(), "Available"), "the first Riverglades quest is still available")
  check(not completeBadge(), "an untouched Riverglades preview does not show Complete")

  MOCK.questLog[2] = { questID = 94877, objectives = { { text = "Twilight Raiders: 0/8" } } }
  MOCK.event("QUEST_ACCEPTED", 2, 94877)
  check(not completeBadge(), "accepting one Riverglades quest does not complete the rest of the guide")
end

-- Reported from the game (2026-12-04): logged in at the Farholde Keep inn, about 110 yd from the
-- flight master, and the Riverglades guide still said "Fly to Farholde Keep" at 0%. A Fly step only
-- counted as done within 35 yd of its flight master, which a flight lands you at but an inn doesn't.
function S.questFlyAlreadyThere()
  MOCK.race, MOCK.level, MOCK.questMap, MOCK.questX, MOCK.questY = "Human", 42, 2548, 62.8, 82.4
  S.login()
  MOCK.advance(1)
  local row = MOCK.ns.quests.current()
  check(row and row.section.id == "riverglades-shroud", "the Riverglades guide is current: " .. tostring(row and row.section.id))
  check(row and row.step.type ~= "fly", "standing in Farholde Keep passes its Fly step: " .. tostring(row and row.key))
  check(not questText(questViewer(), "Fly to Farholde Keep"), "the window no longer says Fly to Farholde Keep")
  local frame = questViewer()
  for _ = 1, 8 do
    if questText(frame, "Fly to Farholde Keep") then break end
    click(frame, "Back")
    MOCK.advance(0.3)
  end
  check(questText(questViewer(), "Fly to Farholde Keep"), "looking back at the Fly step")
  check(not questText(questViewer(), "Gretchen Mayberry"), "the keep's own flight master isn't an elite to watch out for")
end

function S.questClassCatchup()
  classSideFixture()
  MOCK.level = 31
  S.login()
  slash("quests")
  questQueue("Missed quests")
  check(questText(win(), "First class quest"), "older characters can still catch up on a class unlock")
  check(not questText(win(), "Second class quest"), "catch-up does not offer a locked follow-up")
end

function S.questHunterGuides()
  MOCK.race, MOCK.level, MOCK.questMap = "Dwarf", 10, 1426
  S.login()
  slash("quests")
  check(guideButton("Hunter: Taming in Dun Morogh"), "Dwarves get their tame guide")
  check(not findButton(win(), function(l) return l == "Hunter: Taming in Elwynn" end), "Human taming is race filtered")
  check(not questText(win(), "Warrior: Defensive Stance"), "another class's guides are hidden")
  clickGuide("Hunter: Taming in Dun Morogh")
  check(questText(questViewer(), "Accept - Taming the Beast"), "the guide starts at the Dwarf taming pickup")
end

-- Horde class quests: inline steps on the route and side guides filtered by race.
function S.questHordeHunter()
  MOCK.faction, MOCK.race, MOCK.level, MOCK.questMap = "Horde", "Orc", 11, 1411
  S.login()
  slash("quests")
  check(routeHas("Taming the Beast"), "an Orc Hunter's Durotar route includes Taming the Beast")
  MOCK.faction = nil
end

function S.questHordeShaman()
  MOCK.faction, MOCK.race, MOCK.level, MOCK.questMap = "Horde", "Tauren", 20, 1413
  S.login()
  slash("quests")
  check(guideButton("Shaman: Water Totem"), "Tauren Shamans get the Horde Water Totem guide")
  clickGuide("Shaman: Water Totem")
  check(questText(questViewer(), "Call of Water"), "the Water Totem guide opens at its first step")
  MOCK.faction = nil
end

function S.questShamanGuides()
  MOCK.race, MOCK.level, MOCK.questMap = "Dwarf", 30, 1455
  S.login()
  slash("quests")
  clickGuide("Shaman: Air Totem")
  check(questText(questViewer(), "Accept - Call of Air"), "the Air Totem quest is in the class guide at 30")
end

function S.questWestfallDeed()
  MOCK.level, MOCK.questMap = 12, 1436
  S.login()
  check(questText(questViewer(), "Accept - Report to Gryan Stoutmantle"), "no random drop needed to start Westfall")
  MOCK.bags[1972] = 1
  MOCK.event("BAG_UPDATE_DELAYED")
  check(questText(questViewer(), "Accept - Furlbrow's Deed"), "looting the deed reveals its pickup")
  local item = _G.LevelingCodexQuestItem
  check(item and item:IsShown(), "the deed can be used from the guide")
  MOCK.questLog = { { questID = 184 } }
  MOCK.bags[1972] = 0
  MOCK.event("QUEST_ACCEPTED", 1, 184)
  check(questText(questViewer(), "Turn in - Furlbrow's Deed"), "the hand-in stays after the pickup item is consumed")
  MOCK.questLog = {}
  MOCK.event("QUEST_TURNED_IN", 184)
  check(questText(questViewer(), "Accept - Report to Gryan Stoutmantle"), "the route resumes after the deed")
end

function S.questQuarryKeg()
  MOCK.race, MOCK.level, MOCK.questMap = "Dwarf", 10, 1426
  S.login()
  slash("quests")
  check(not routeHas("Stolen Blasting Powder"), "the entire powder chain is hidden without the keg")
  MOCK.bags[268548] = 1
  MOCK.event("BAG_UPDATE_DELAYED")
  check(routeHas("Stolen Blasting Powder"), "looting the keg reveals the chain")
  MOCK.bags[268548] = 0
  MOCK.questDone[95213] = true
  MOCK.event("QUEST_TURNED_IN", 95213)
  check(routeHas("Complete - Stolen Blasting Powder"), "the follow-up stays visible after turning in the keg")
end

function S.questWestfall()
  MOCK.race, MOCK.level, MOCK.questMap = "Skyborne", 13, 1436
  S.login()
  check(questText(questViewer(), "Westfall"), "Skyborne can enter the shared Westfall route")
  slash("quests")
  check(routeHas("The Defias Brotherhood"), "solo Defias lead-in is visible with dungeons off")
  check(not routeHas("Dungeon - The Deadmines"), "dungeon run is hidden by default")
  click(win(), "Settings")
  click(win(), "Plan every dungeon run")
  click(win(), "Quests")
  check(routeHas("Dungeon - The Deadmines"), "dungeon setting reveals the Deadmines run")
end

-- Reported in game: logging in at Menethil with Wetlands turn-ins ready kept the Duskwood guide,
-- because catch-up pulled Sven's whole chain (needed for The Doomed Fleet) from Duskwood.
function S.questLoginWetlandsLocal()
  local log = {
    { questID = 163, isComplete = true }, { questID = 164, isComplete = true },
    { questID = 96139, objectives = { { text = "Raven Hill Tome: 0/1" } } },
    { questID = 56, objectives = { { text = "Skeletal Warrior slain: 0/8" } } },
    { questID = 174, objectives = { { text = "Bronze Tube: 0/1" } } },
    { questID = 279, objectives = { { text = "Bluegill Murloc slain: 0/12" } } },
    { questID = 484, isComplete = true }, { questID = 98197, isComplete = true },
    { questID = 98282, objectives = { { text = "Unruptured Stalker Gland: 0/1" } } },
    { questID = 305, isComplete = true }, { questID = 463, isComplete = true },
    { questID = 470, objectives = { { text = "Sida's Bag: 0/1" } } },
    { questID = 288, objectives = { { text = "Flagon of Dwarven Honeymead: 0/1" } } },
    { questID = 98208, objectives = { { text = "Nord'el: 0/1" } } },
  }
  -- The client often has no position at the first update; Proving Your Worth makes Seeking Wisdom takeable.
  MOCK.race, MOCK.level, MOCK.questMap, MOCK.questLog = "Human", 24, nil, log
  for _, id in ipairs({ 245, 268, 323 }) do MOCK.questDone[id] = true end
  S.login()
  MOCK.questMap, MOCK.questX, MOCK.questY = 1437, 10.4, 60.6
  MOCK.event("ZONE_CHANGED_NEW_AREA")
  MOCK.advance(2)
  local frame = questViewer()
  check(questText(frame, "Wetlands") and not questText(frame, "Duskwood") and not questText(frame, "Sven"),
    "logging in at Menethil follows the Wetlands, not a Duskwood prerequisite")
  slash("quests")
  questQueue("Ready to turn in")
  check(questText(win(), "The Greenwarden"), "an optional breadcrumb in your log shows its turn-in")
end

-- Warriors with Fire Hardened Mail collect its Scorched Spider Fangs from the same Thelgen Rock
-- stalkers as Alchemical Hazards' gland; nobody else sees the step.
local function thelgenRoute(log)
  MOCK.race, MOCK.level, MOCK.questLog = "Human", 22, log
  MOCK.questMap, MOCK.questX, MOCK.questY = 1437, 52.6, 62.9
  S.login()
  slash("quests")
  click(win(), "Show all steps")
end

function S.questWarriorFangs()
  thelgenRoute({
    { questID = 98282, objectives = { { text = "Unruptured Stalker Gland: 0/1" } } },
    { questID = 1701, objectives = { { text = "Scorched Spider Fang: 12/50" }, { text = "Charred Horn: 0/12" },
      { text = "Galvanized Horn: 0/1" }, { text = "Vial of Phlogiston: 0/1" } } },
  })
  check(routeHas("Complete - Alchemical Hazards") and routeHas("Complete - Fire Hardened Mail"),
    "a Warrior with Fire Hardened Mail collects the fangs at Thelgen Rock")
end

function S.questWarriorFangsOtherClass() -- run as a Mage
  thelgenRoute({
    { questID = 98282, objectives = { { text = "Unruptured Stalker Gland: 0/1" } } },
    { questID = 1701, objectives = { { text = "Scorched Spider Fang: 12/50" } } },
  })
  check(routeHas("Complete - Alchemical Hazards") and not routeHas("Complete - Fire Hardened Mail"),
    "other classes never get the Warrior's fang step")
end

function S.questWarriorFangsNotTaken()
  LevelingCodexDB = { questOptional = true } -- even with optional quests shown
  thelgenRoute({ { questID = 98282, objectives = { { text = "Unruptured Stalker Gland: 0/1" } } } })
  check(routeHas("Complete - Alchemical Hazards") and not routeHas("Complete - Fire Hardened Mail"),
    "without Fire Hardened Mail in the log there is no fang step")
end

-- Class objectives the route passes (from the class quest audit): shown only to the class, only
-- while the quest is in the log. One check per faction, run as that class.
local function routeAt(race, level, map, x, y, log)
  MOCK.race, MOCK.level, MOCK.questLog = race, level, log
  MOCK.questMap, MOCK.questX, MOCK.questY = map, x, y
  S.login()
  slash("quests")
  click(win(), "Show all steps")
end

function S.questClassAlongDruid() -- run as a Druid
  routeAt("NightElf", 16, 1439, 47.0, 14.0, { { questID = 272, objectives = { { text = "Pendant of the Sea Lion: 0/1" } } } })
  check(routeHas("Travel - Trial of the Sea Lion"), "a Druid with Trial of the Sea Lion gets the Darkshore lockbox stop")
end

function S.questClassAlongDruidNotTaken() -- run as a Druid
  routeAt("NightElf", 16, 1439, 47.0, 14.0, {})
  check(routeHas("Darkshore") and not routeHas("Trial of the Sea Lion"), "no lockbox stop without the quest")
end

function S.questClassAlongShaman() -- run as a Shaman
  MOCK.faction = "Horde"
  routeAt("Orc", 13, 1413, 52.0, 30.0, { { questID = 1525, objectives = { { text = "Fire Tar: 0/1" }, { text = "Reagent Pouch: 0/1" } } } })
  check(routeHas("Complete - Call of Fire"), "a Shaman with Call of Fire gets the Fire Tar step at the Crossroads")
end

function S.questClassAlongShamanNotTaken() -- run as a Shaman
  MOCK.faction = "Horde"
  routeAt("Orc", 13, 1413, 52.0, 30.0, {})
  check(routeHas("Crossroads") and not routeHas("Complete - Call of Fire"), "no Fire Tar step without the quest")
end

-- Reported in game: with Show optional quests on, the step window said "Turn in - Unrequited Love"
-- (Hollee's note, carried from Darkshore) to a player who never took it.
function S.questCarriedTurninNotTaken()
  LevelingCodexDB = { questOptional = true }
  thelgenRoute({ { questID = 98282, objectives = { { text = "Unruptured Stalker Gland: 0/1" } } } })
  check(routeHas("Complete - Alchemical Hazards") and not routeHas("Turn in - Unrequited Love"),
    "no turn-in for an optional quest you don't have, even with optional quests shown")
end

function S.questCarriedTurninCarried()
  LevelingCodexDB = { questOptional = true }
  thelgenRoute({ { questID = 98282, objectives = { { text = "Unruptured Stalker Gland: 0/1" } } },
    { questID = 98461, isComplete = true } })
  check(routeHas("Turn in - Unrequited Love"), "carrying Hollee's note keeps its turn-in")
end

-- Outleveled pickups leave the route and guides show progress by level band.
function S.questGrey()
  local sections = LevelingCodexQuests.ALLIANCE.sections
  local function step(kind, id, name, level, chain)
    return { type = kind, quest = id, name = name, text = name, level = level, min = 1, chain = chain }
  end
  sections[#sections + 1] = { id = "test-grey", title = "Test grey route", zone = 1436, levels = { 12, 30 },
    verified = true, steps = {
      step("accept", 999301, "Grey Errand", 5), step("turnin", 999301, "Grey Errand", 5),
      step("accept", 999302, "Grey Prerequisite", 6), step("turnin", 999302, "Grey Prerequisite", 6),
      step("accept", 999303, "Fresh Follow-up", 20, { 999302 }), step("turnin", 999303, "Fresh Follow-up", 20, { 999302 }),
    } }
  MOCK.level, MOCK.questMap = 20, 1436
  S.login()
  slash("quests")
  clickGuide("Test grey route")
  local frame = questViewer()
  check(questText(frame, "Accept - Grey Prerequisite"), "a grey pickup leaves the route unless a later quest needs it")
  guidesView("Your level")
  check(questText(win(), "Current"), "the guide you're on leads Your level")
  click(win(), "All levels")
  check(findButton(win(), function(l) return l:find("LEVELS 12-20", 1, true) ~= nil end),
    "guides are grouped by level band with progress and status")
  check(not questText(win(), "% done"), "guides are rows with a tag, not buttons with a % done line")
  questQueue("Missed quests")
  check(questText(win(), "Outleveled (grey)") and questText(win(), "Grey Errand"), "the grey pickup is listed as outleveled")
  click(win(), "Settings")
  click(win(), "Keep grey quests in the route")
  check(questText(frame, "Accept - Grey Errand"), "the setting keeps grey pickups in the route")
end

-- Dungeon plans, the "find a group" moment, chain position and a full log.
function S.questDungeonPlan()
  local sections = LevelingCodexQuests.ALLIANCE.sections
  local function step(kind, id, name, text, extra)
    local s = { type = kind, quest = id, name = name, text = text, min = 13 }
    for k, v in pairs(extra or {}) do s[k] = v end
    return s
  end
  sections[#sections + 1] = { id = "test-plan-route", title = "Test plan route", zone = 1436, levels = { 13, 18 },
    verified = true, steps = {
      step("accept", 999201, "Plan Outdoor Errand", "Talk to the farmer."),
      step("accept", 999202, "Plan Dungeon Pickup", "Talk to the scout.", { optional = true, dungeon = "test-plan-dungeon" }),
      step("accept", 999205, "Plan Optional Errand", "Talk to the camper.", { optional = true }),
      step("turnin", 999201, "Plan Outdoor Errand", "Return to the farmer."),
      step("accept", 999206, "Plan Second Errand", "Talk to the farmer again.", { chain = { 999201 } }),
      step("accept", 999207, "Plan Third Errand", "Talk to the farmer once more.", { chain = { 999206 } }),
    } }
  sections[#sections + 1] = { id = "test-plan-dungeon", title = "Test Plan Dungeon", zone = 1436,
    levels = { 13, 18 }, side = true, category = "dungeon", verified = false,
    bosses = { { name = "Test Warden", tip = "Interrupt the test bolt." } }, steps = {
      step("accept", 999203, "Plan Dungeon Errand", "Talk to the guard.", { phase = "prepare" }),
      { type = "dungeon", phase = "prepare", name = "Test Plan Dungeon", text = "Enter the test dungeon with your group." },
      step("turnin", 999202, "Plan Dungeon Pickup", "Report to the scout.", { phase = "after" }),
      step("turnin", 999203, "Plan Dungeon Errand", "Report to the guard.", { phase = "after" }),
    } }
  MOCK.level, MOCK.questMap = 14, 1436
  S.login()
  slash("quests")
  clickGuide("Test plan route")
  local frame = questViewer()
  check(questText(frame, "Accept - Plan Outdoor Errand"), "the plan fixture starts at its first pickup")
  check(questText(frame, "Chain: part 1 of 3"), "a story chain shows its position")
  MOCK.questLog = { { questID = 999201, objectives = { { text = "Hay bales 0/3" } } } }
  MOCK.event("QUEST_ACCEPTED", 1, 999201)
  check(not questText(frame, "Plan Dungeon Pickup") and not questText(frame, "Plan Optional Errand"),
    "unplanned dungeon pickups and optional errands stay hidden")
  guidesView("Dungeons")
  check(findButton(win(), function(l) return l == "Recommended" end) and questText(win(), "Not planned"),
    "the dungeon list offers plans")
  click(win(), "Test Plan Dungeon")
  click(win(), "Bosses in order")
  check(questText(win(), "BOSSES IN ORDER") and questText(win(), "Interrupt the test bolt."), "the dungeon page retains boss tips")
  click(win(), "Quest checklist")
  click(win(), "Plan this run")
  check(findButton(win(), function(l) return l == "Planned: its pickups are in your route" end), "the dungeon page shows the plan")
  check(questText(frame, "Accept - Plan Dungeon Pickup"), "a planned run adds its pickup to the route")
  MOCK.questLog[2] = { questID = 999202 }
  MOCK.questLog[3] = { questID = 999203 }
  MOCK.event("QUEST_LOG_UPDATE")
  check(chatHas("Find a group"), "a planned run with its pickups done says to find a group")
  click(frame, "Run Test Plan Dungeon")
  check(questText(frame, "Enter the test dungeon"), "the run button opens the dungeon checklist")
  click(frame, "Return to leveling")
  click(win(), "Settings")
  click(win(), "Show optional quests")
  check(questText(frame, "Accept - Plan Optional Errand"), "optional errands follow their own setting")
  C_QuestLog.GetMaxNumQuestsCanAccept = function() return 3 end
  MOCK.event("QUEST_LOG_UPDATE")
  check(questText(frame, "Your quest log is full (3/3)"), "a full log warns before a pickup")
  check(questText(frame, "Quests > Quest log lists ones you can drop"), "it points to where the clean-up list is")
  C_QuestLog.GetMaxNumQuestsCanAccept = nil
  click(win(), "Quests")
  guidesView("Dungeons")
  click(win(), "None")
  check(not findButton(frame, function(l) return l == "Run Test Plan Dungeon" end), "dropping the plan removes the run prompt")
end

function S.questCatchup()
  MOCK.race, MOCK.level, MOCK.questMap = "Skyborne", 19, 1433
  for _, id in ipairs({ 244, 129, 130, 120 }) do MOCK.questDone[id] = true end
  MOCK.questLog = {
    { questID = 246, objectives = { { text = "Redridge Mongrels 4/10" } } },
    { questID = 3741, isComplete = true },
    { questID = 125 },
  }
  S.login()
  slash("quests")
  questQueue("Ready to turn in")
  check(questText(win(), "Hilary's Necklace"), "ready quests have their own list")
  stepTool("Resume active quest")
  check(questText(questViewer(), "Accept - The Price of Shoes"), "catch-up retains a prerequisite for later quests")
  MOCK.questDone[118] = true
  MOCK.event("QUEST_TURNED_IN", 118)
  check(questText(questViewer(), "Redridge Mongrels 4/10"), "resume opens an active objective")
  questQueue("Missed quests")
  check(questText(win(), "Selling Fish"), "earlier pickups remain available for review")
  check(next(LevelingCodexCharDB.questSkips) == nil, "catch-up leaves manual skips alone")
  questQueue("Ready to turn in")
  local ready
  for _, button in ipairs(MOCK.buttons(win())) do
    if button:IsVisible() and button.tipTitle == "Hilary's Necklace" then ready = button; break end
  end
  check(ready, "ready quest is clickable")
  ready:Click()
  check(questText(questViewer(), "Turn in - Hilary's Necklace"), "ready quest opens its turn-in")
  MOCK.questDone[3741] = true
  MOCK.questLog = { MOCK.questLog[1], MOCK.questLog[3] } -- the game takes it out of the log
  MOCK.event("QUEST_TURNED_IN", 3741)
  check(questText(questViewer(), "Redridge Mongrels 4/10"), "turn-in review returns to the resumed quest")
  check(not questText(win(), "Hilary's Necklace"), "turned-in quest leaves the ready list")
end

local function questDetourFixture()
  local route = LevelingCodexQuests.ALLIANCE
  local function quest(kind, id, name, chain)
    return { type = kind, quest = id, name = name, text = name, min = 12, level = 15, chain = chain }
  end
  local sections = route.sections
  sections[#sections + 1] = { id = "test-outbound", title = "Test outbound", zone = 1436, levels = { 12, 18 },
    verified = true, steps = {
      { type = "grind", text = "Choose a detour", level = 16, suggest = { "test-detour" } },
      quest("accept", 999101, "Earlier prerequisite"), quest("turnin", 999101, "Earlier prerequisite"),
      quest("accept", 999104, "Continue along the shared route"), quest("turnin", 999104, "Continue along the shared route"),
    } }
  sections[#sections + 1] = { id = "test-detour", title = "Test detour", zone = 1432, levels = { 12, 18 },
    verified = true, alternate = true, suggest = { "test-outbound" }, steps = {
      quest("accept", 999102, "Detour objective"), quest("complete", 999102, "Detour objective"),
      quest("turnin", 999102, "Detour objective"),
      quest("accept", 999103, "Detour follow-up", { 999101 }), quest("turnin", 999103, "Detour follow-up", { 999101 }),
    } }
end

function S.questDetour()
  questDetourFixture()
  MOCK.level, MOCK.questMap = 15, 1436
  S.login()
  slash("quests")
  clickGuide("Test outbound")
  local frame = questViewer()
  click(frame, "Try Test detour")
  check(questText(frame, "Accept - Detour objective"), "suggestion switches to the optional route")
  MOCK.questDone[999101], MOCK.questDone[999102], MOCK.questDone[999103] = true, true, true
  MOCK.level = 16
  MOCK.event("QUEST_LOG_UPDATE")
  check(questText(frame, "End of the alternate route"), "an alternate ends at its own boundary")
  click(frame, "Try Test outbound")
  check(questText(frame, "Continue along the shared route"), "the finished detour returns to the shared route")
  click(frame, "Next")
  check(frame:IsShown() and questText(frame, "End of the leveling guide"),
    "the shared route ends without continuing into a detour")
end

function S.questCrossZoneResume()
  questDetourFixture()
  MOCK.level, MOCK.questMap = 15, 1432
  MOCK.questLog = { { questID = 999102, objectives = { { text = "Detour progress 2/5" } } } }
  S.login()
  slash("quests")
  clickGuide("Test outbound")
  stepTool("Resume active quest")
  local frame = questViewer()
  check(not questText(frame, "Choose a detour"), "resume switches away from the selected guide")
  check(questText(frame, "Detour progress 2/5"), "resume starts with the objective in your zone")
  MOCK.questDone[999102], MOCK.questLog = true, {}
  MOCK.event("QUEST_TURNED_IN", 999102)
  check(questText(frame, "Accept - Earlier prerequisite"), "cross-zone resume retains an earlier prerequisite")
  check(questText(frame, "Required for Detour follow-up"), "catch-up explains why the earlier step is required")
  MOCK.questDone[999101] = true
  MOCK.event("QUEST_TURNED_IN", 999101)
  check(questText(frame, "Accept - Detour follow-up"), "the prerequisite leads back to the quest that needed it")
  check(next(LevelingCodexCharDB.questSkips) == nil, "resume leaves manual skips alone")
end

function S.questZoneResume()
  questDetourFixture()
  MOCK.level, MOCK.questMap = 15, 1436
  MOCK.questLog = { { questID = 999102, objectives = { { text = "Detour progress 2/5" } } } }
  S.login()
  local frame = questViewer()
  check((questText(frame, "Westfall") and questText(frame, "Levels 12-18")), "a remote active quest does not pull the guide away at login")

  MOCK.onTaxi, MOCK.questMap = true, 1432
  MOCK.event("ZONE_CHANGED_NEW_AREA")
  check((questText(frame, "Westfall") and questText(frame, "Levels 12-18")), "a taxi flyover does not change sections")
  MOCK.onTaxi = false
  MOCK.event("PLAYER_CONTROL_GAINED")
  check(questText(frame, "Detour progress 2/5"), "entering a zone catches up to its active quest")
  MOCK.questDone[999102], MOCK.questLog = true, {}
  MOCK.event("QUEST_TURNED_IN", 999102)
  check(questText(frame, "Accept - Earlier prerequisite") and questText(frame, "Required for Detour follow-up"),
    "zone catch-up keeps the required pickup for when the route needs it")
  MOCK.questDone[999101] = true
  MOCK.event("QUEST_TURNED_IN", 999101)
  check(questText(frame, "Accept - Detour follow-up"), "catch-up returns to the quest that needed it")
  check(next(LevelingCodexCharDB.questSkips) == nil, "zone catch-up does not write skips")
end

function S.questLoginResume()
  questDetourFixture()
  MOCK.level, MOCK.questMap = 15, 1432
  C_QuestLog.GetAllCompletedQuestIDs = function() return { 999101 } end
  S.login()
  MOCK.event("QUEST_LOG_UPDATE") -- The client can send an empty update before the first real log.
  MOCK.questLog = { { questID = 999102, isComplete = true } }
  MOCK.event("QUEST_LOG_UPDATE")
  check(questText(questViewer(), "Turn in - Detour objective"),
    "a late quest log resumes at the turn-in and uses completed history from the bulk scan")
end

function S.questHistoryResume()
  questDetourFixture()
  MOCK.level, MOCK.questMap = 15, 1432
  local section = LevelingCodexQuests.ALLIANCE.sections[#LevelingCodexQuests.ALLIANCE.sections]
  table.insert(section.steps, 1, { type = "sethearth", bind = "Thelsamar", text = "Bind before starting" })
  C_QuestLog.GetAllCompletedQuestIDs = function() return { 999101, 999102 } end
  S.login()
  local frame = questViewer()
  check(questText(frame, "Accept - Detour follow-up"), "completed local history skips earlier setup with no active quest")
  check(not questText(frame, "Bind before starting"), "the earlier bind is not required to resume")
end

function S.questAlternateRoutes()
  MOCK.race, MOCK.level, MOCK.questMap = "Dwarf", 12, 1432
  S.login()
  local frame = questViewer()
  check((questText(frame, "Loch Modan") and questText(frame, "Levels 11-18")), "starting in Loch Modan selects its local route")
  check(questText(frame, "Flight path - Thelsamar, Loch Modan"), "local start skips the way there")
  check(questText(frame, "Use Next to skip this flight path"), "the flight path explains how to skip")
  click(frame, "Next")
  check(questText(frame, "Accept - Thelsamar Blood Sausages"), "Loch Modan starts with a Thelsamar pickup")
  check(not LevelingCodexCharDB.questFlights["Thelsamar, Loch Modan"], "skipping does not record a flight path as learned")
  slash("quests")
  check(guideButton("Darkshore"), "other suitable routes are offered through Routes")
  clickGuide("Darkshore")
  check(questText(frame, "Boat - Stormwind Harbor - Auberdine"), "Darkshore provides the way to Auberdine")
  MOCK.questMap = 1439
  MOCK.event("ZONE_CHANGED_NEW_AREA")
  check(questText(frame, "Flight path - Auberdine, Darkshore"), "entering Darkshore skips the approach")
  click(frame, "Next")
  MOCK.bind = "Auberdine"
  MOCK.event("HEARTHSTONE_BOUND")
  check(questText(frame, "Accept - Washed Ashore"), "Darkshore continues with its first pickup")
  MOCK.questMap = 1432
  MOCK.event("ZONE_CHANGED_NEW_AREA")
  check((questText(frame, "Loch Modan") and questText(frame, "Levels 11-18")), "entering another alternate zone follows its available pickups")
end

function S.questLochHistory()
  MOCK.race, MOCK.level, MOCK.questMap = "Dwarf", 18, 1432
  local completed, seen = {}, {}
  for _, section in ipairs(LevelingCodexQuests.ALLIANCE.sections) do
    if section.id == "loch-modan" then
      for _, step in ipairs(section.steps) do
        if step.quest and not seen[step.quest] then
          completed[#completed + 1], seen[step.quest] = step.quest, true
        end
      end
    end
  end
  C_QuestLog.GetAllCompletedQuestIDs = function() return completed end
  S.login()
  local frame = questViewer()
  check(questText(frame, "End of the alternate route"), "completed Loch Modan history advances past setup and reminders")
  check(not findButton(frame, function(label) return label == "Next" end), "a completed route needs no manual Next")
  slash("quests")
  check(questText(win(), "Complete"), "the completed selected route has an explicit Complete badge")
end

function S.questLochReady()
  MOCK.race, MOCK.level, MOCK.questMap = "Dwarf", 17, 1432
  MOCK.questLog = { { questID = 250 } }
  C_QuestLog.IsComplete = function(id) return id == 250 or id == 199 end
  S.login()
  local frame = questViewer()
  check(questText(frame, "Cross to the east ramp"), "a client-complete delivery resumes at the barrel")
  MOCK.questLog = { { questID = 199 } }
  MOCK.event("QUEST_TURNED_IN", 250)
  check(questText(frame, "Take the clue back to Hinderweir"), "the same-title follow-up keeps its own turn-in")
end

function S.questLochFlight()
  MOCK.race, MOCK.level, MOCK.questMap = "Dwarf", 12, 1432
  local learned = false
  C_TaxiMap = { GetTaxiNodesForMap = function(map)
    if map == 1415 then return { { name = "Thelsamar, Loch Modan", isUndiscovered = not learned } } end
  end }
  S.login()
  local frame = questViewer()
  check(questText(frame, "Flight path - Thelsamar, Loch Modan"), "unknown flight is shown")
  learned = true
  MOCK.event("NEW_TAXI_PATH")
  C_TaxiMap = nil
  check(not questText(frame, "Flight path - Thelsamar, Loch Modan")
    and questText(frame, "Accept - Thelsamar Blood Sausages"), "learning the flight path advances without Next")
end

function S.questLochBingles()
  MOCK.race, MOCK.level, MOCK.questMap = "Dwarf", 17, 1432
  MOCK.questX, MOCK.questY = 48.73, 30.09
  local objectives = {
    { text = "Wrench 0/1" }, { text = "Screwdriver 0/1" },
    { text = "Hammer 0/1" }, { text = "Blastencapper 0/1" },
  }
  MOCK.questLog = { { questID = 2038, objectives = objectives } }
  S.login()
  local frame, arrow = questViewer(), LevelingCodexQuestArrow
  check(questText(frame, "Wrench 0/1") and questText(arrow, "Arrived"), "Bingles starts at the wrench camp")
  objectives[1].text, objectives[1].finished = "Wrench 1/1", true
  MOCK.event("QUEST_LOG_UPDATE")
  check(questText(frame, "Screwdriver 0/1") and not questText(frame, "Wrench 1/1") and questText(arrow, " yd"),
    "the wrench advances the waypoint to the screwdriver")
  for i = 2, 4 do objectives[i].finished = true end
  MOCK.event("QUEST_LOG_UPDATE")
  check(questText(frame, "Turn in - Bingles' Missing Supplies"), "all four tools advance to the turn-in")
end

function S.questWestfallDetour()
  MOCK.level, MOCK.questMap, MOCK.bind = 14, 1436, "Sentinel Hill"
  LevelingCodexCharDB = { questFlights = { ["Sentinel Hill, Westfall"] = true } }
  for _, section in ipairs(LevelingCodexQuests.ALLIANCE.sections) do
    if section.id == "westfall" then
      for _, step in ipairs(section.steps) do
        if step.type == "grind" then break end
        if step.quest then MOCK.questDone[step.quest] = true end
      end
    end
  end
  S.login()
  local frame = questViewer()
  check(findButton(frame, function(label) return label == "Try Loch Modan" end), "the step window offers a detour")
  slash("quests")
  check(guideButton("Loch Modan"), "Westfall offers Loch Modan through Routes")
  guideButton("Darkshore"):Click()
  check(not questText(frame, "Levels 12-20"), "previewing a route doesn't switch to it")
  click(win(), "Start this route")
  check((questText(frame, "Darkshore") and questText(frame, "Levels 12-20")), "Westfall also offers quest XP through Darkshore")
end

function S.questRecorder()
  S.login()
  MOCK.interactionQuest = 783
  MOCK.event("QUEST_DETAIL")
  check(not LevelingCodexDB.rec, "recording is off by default")
  slash("record")
  LevelingCodexDB.questAutoAccept = true
  MOCK.combat = true
  MOCK.event("QUEST_DETAIL")
  check(not MOCK.questAccepted, "no automatic acceptance in combat")
  MOCK.combat = false
  MOCK.event("QUEST_DETAIL")
  check(MOCK.questAccepted == 783, "accepts the active guide quest out of combat")
  local objective = { text = "Speak to McBride 0/1", numFulfilled = 0, numRequired = 1 }
  MOCK.questLog = { { questID = 783, title = "A Threat Within", objectives = { objective } } }
  MOCK.event("QUEST_ACCEPTED", 783)
  objective.text, objective.numFulfilled, objective.finished = "Speak to McBride 1/1", 1, true
  MOCK.event("QUEST_LOG_UPDATE")
  local records = LevelingCodexDB.rec
  check(records[#records].type == "complete" and records[#records].count == 1 and records[#records].map == 1429,
    "objective gain records the count and map")
  LevelingCodexDB.questAutoTurnin = true
  MOCK.questChoices = 1
  MOCK.event("QUEST_COMPLETE")
  check(not MOCK.questRewarded, "never picks a reward")
  MOCK.questChoices = 0
  MOCK.event("QUEST_COMPLETE")
  check(MOCK.questRewarded == 783, "turns in the active quest without reward choices")
  MOCK.event("QUEST_TURNED_IN", 783)
  check(LevelingCodexDB.rec and #LevelingCodexDB.rec >= 3, "quest events recorded")
  slash("record")
  local count = #LevelingCodexDB.rec
  MOCK.event("QUEST_DETAIL")
  check(#LevelingCodexDB.rec == count, "toggling recording off stops new observations")
end

function S.questController()
  MOCK.gamepad, MOCK.gamepadUI = true, true
  S.login()
  local frame = questViewer()
  local manager = GamepadMode.FrameControlsManager
  slash("quests")
  click(win(), "Step")
  check(LevelingCodexPadFocus and LevelingCodexPadFocus:IsShown(), "the Codex has its own controller focus")
  win().padChrome.close:Click()
  MOCK.advance(0.6)
  check(not win():IsShown() and frame:IsShown(), "the X closes the Codex and leaves the step guide visible")
  check(manager:GetActiveFrame() == nil, "closing the Codex returns native focus to gameplay")
  check(not (LevelingCodexPadFocus and LevelingCodexPadFocus:IsShown()),
    "closing the Codex does not give the step guide backup focus")
  check(not frame._gamepad and not frame._padStick, "the step guide leaves controller buttons and movement to the game")
  MOCK.event("GAME_PAD_ACTIVE_CHANGED")
  check(manager:GetActiveFrame() == nil, "using the controller again leaves focus with gameplay")

  slash("quests")
  check(LevelingCodexPadFocus:IsShown(), "opening the Codex restores its own focus")
  click(win(), "Next step")
  check(questText(frame, "Accept - Nibbled-On Book"), "Next step in Quests advances the guide")
  click(win(), "Previous step")
  check(questText(frame, "Accept - A Threat Within"), "Previous step in Quests goes back")
  click(win(), "Hide step window")
  check(not frame:IsShown(), "the guide can be hidden from Quests")
  click(win(), "Show step window")
  check(frame:IsShown(), "the guide can be shown again from Quests")
end

-- the level the plan puts a point in, as the guide reads (nil before 10)
local function planAt(level)
  local hit
  for _, p in ipairs(D().plan) do
    if level >= p.from and level <= p.to then hit = p end
  end
  return hit
end

----------------------------------------------------------------------------
-- Talent window mock: retail-style trait buttons nested a few frames deep.
----------------------------------------------------------------------------

local talent = {}
S.talent = talent

-- mode "name": buttons answer GetDefinitionInfo() with a spellID (C_Traits style)
-- mode "icon": buttons only carry an icon texture
-- all = "all": a button for every talent of the class tree, not only the guide plan's
function S.makeTalentWindow(mode, frameName, all)
  if not D() then return end
  local root = CreateFrame("Frame", frameName or "PlayerSpellsFrame", UIParent)
  root:SetSize(800, 600)
  root:Hide()
  local talents = CreateFrame("Frame", nil, root)
  local canvas = CreateFrame("Frame", nil, talents)
  local trees = {}
  talent.root, talent.byName, talent.mode = root, {}, mode
  local id = 9000
  local function addButton(tree, name, iconName)
    if not trees[tree] then trees[tree] = CreateFrame("Frame", nil, canvas) end
    id = id + 1
    local b = CreateFrame("Button", nil, trees[tree])
    b:SetSize(40, 40)
    local spellID = id
    MOCK.spells[spellID] = name
    if mode == "name" then
      b.GetDefinitionInfo = function() return { spellID = b.spellID } end
      b.spellID = spellID
    end
    local tex = b:CreateTexture(nil, "ARTWORK")
    tex:SetTexture("Interface\\Icons\\" .. iconName)
    b.iconTex = tex
    -- the trait UI's node shapes: circle, square and choice nodes, each with its own border art
    local shapes = { "circle", "square", "choice" }
    b.expectShape = shapes[(id % 3) + 1]
    if mode == "name" then
      b.StateBorder = b:CreateTexture(nil, "OVERLAY")
      b.StateBorder:SetAllPoints()
      b.StateBorder:SetAtlas("talents-node-" .. b.expectShape .. "-yellow")
    else
      b.IconMask = b:CreateTexture(nil, "ARTWORK") -- only the mask tells the shape
      b.IconMask:SetAtlas("talents-node-" .. b.expectShape .. "-mask")
    end
    return b
  end
  -- decoys first, so a sloppy finder picks the wrong thing
  for i = 1, 25 do addButton("Decoy", "Decoy Talent " .. i, "inv_misc_questionmark_decoy" .. i) end
  for _, p in ipairs(D().plan) do
    if not talent.byName[p.name] then talent.byName[p.name] = addButton(p.tree, p.name, p.icon) end
  end
  local tree = all == "all" and MOCK.ns.talentTrees and MOCK.ns.talentTrees[MOCK.class]
  for _, t in ipairs(tree and tree.talents or {}) do
    if not talent.byName[t.name] then talent.byName[t.name] = addButton(tree.tabs[t.tab], t.name, t.icon) end
  end
  ToggleTalentFrame_Mock = function() if root:IsShown() then root:Hide() else root:Show() end end
  return root
end

----------------------------------------------------------------------------
-- Scenarios
----------------------------------------------------------------------------

-- The client's start-up order: our ADDON_LOADED, PLAYER_LOGIN, PLAYER_ENTERING_WORLD.
function S.login()
  MOCK.event("ADDON_LOADED", "LevelingCodex")
  MOCK.event("VARIABLES_LOADED")
  MOCK.event("PLAYER_LOGIN")
  MOCK.event("PLAYER_ENTERING_WORLD", true, false)
  MOCK.advance(1)
  check(type(LevelingCodexDB) == "table", "LevelingCodexDB created")
  check(type(LevelingCodexCharDB) == "table", "LevelingCodexCharDB created")
  if D() then
    check(chatHas("loaded the"), "login message")
    local mini = _G.LevelingCodexMinimapButton
    if LevelingCodexDB.noMinimap then
      check(not (mini and mini:IsShown()), "minimap button hidden when turned off")
    else
      check(mini and mini:IsShown(), "minimap button shown")
    end
  end
end

-- Level 1 -> 60, letting each banner play out.
function S.levelups()
  for level = 2, 60 do
    MOCK.level = level
    MOCK.event("PLAYER_LEVEL_UP", level, 10, 0, 0, 0, 0, 0)
    MOCK.advance(1.2)
    if D() and not LevelingCodexDB.noToast then
      check(not (toast() and toast():IsShown()), "banner waits for the game's own level-up display (level " .. level .. ")")
    end
    MOCK.advance(3.3)
    if D() and not LevelingCodexDB.noToast then
      local t = toast()
      check(t and t:IsShown(), "banner shown at level " .. level)
      check(t.title and t.title:GetText() == "New at Level " .. level, "banner title at level " .. level)
    end
    MOCK.advance(10)
    if D() then check(not toast():IsShown(), "banner fades by itself at level " .. level) end
  end
end

-- The banner always closes by itself, even with the cursor on it (a controller leaves the hidden
-- cursor in the middle of the screen, where the banner sits: the owner's banner never went away);
-- click opens the window.
function S.bannerMouse()
  if not D() then return end
  MOCK.level = 20
  MOCK.event("PLAYER_LEVEL_UP", 20)
  MOCK.advance(4.5)
  local t = toast()
  MOCK.mouseOver[t] = true
  MOCK.advance(12)
  check(not t:IsShown(), "banner fades by itself with the cursor on it")
  MOCK.mouseOver[t] = nil
  MOCK.event("PLAYER_LEVEL_UP", 20)
  MOCK.advance(4.5)
  MOCK.fire(t, "OnMouseUp", "LeftButton")
  MOCK.advance(1.5)
  check(not t:IsShown(), "left-click dismisses the banner")
  check(win() and win():IsShown(), "left-click on the banner opens the window")
  win():Hide()
end

-- Banner test mode, drag, right-click close, /codex test N.
function S.bannerTest()
  if not D() then return end
  slash("test")
  MOCK.advance(0.6)
  local t = toast()
  check(t:IsShown(), "test banner shown")
  MOCK.advance(20)
  check(t:IsShown(), "test banner stays up")
  MOCK.drag(t, 40, -25)
  check(LevelingCodexDB.toastPos, "dragging the test banner saves its position")
  MOCK.fire(t, "OnMouseUp", "LeftButton")
  check(t:IsShown(), "left-click keeps the test banner")
  MOCK.fire(t, "OnMouseUp", "RightButton")
  MOCK.advance(1.5)
  check(not t:IsShown(), "right-click closes the test banner")
  for _, l in ipairs({ 1, 9, 10, 30, 59, 60 }) do
    slash("test " .. l)
    MOCK.advance(0.6)
    check(t.title:GetText() == "New at Level " .. l, "/codex test " .. l)
    MOCK.fire(t, "OnMouseUp", "RightButton")
    MOCK.advance(1.5)
  end
end

local TABS = { "This Level", "Talents", "Trainer", "Macros", "Tips", "Professions", "Quests", "Stats", "Settings" }

local function openAt(level, tab)
  MOCK.level = level
  if not (win() and win():IsShown()) then slash("") end
  check(win():IsShown(), "window opens")
  local now = findButton(win(), function(l) return l == "You" or l:find("^Back to") end)
  check(now, "level reset button")
  now:Click()
  click(win(), tab)
end

-- Escape and the pad's B close the Codex through an override binding, never UISpecialFrames:
-- the game's CloseSpecialWindows reads every name there, so a Codex entry tainted a B press at a
-- gossip window and Forever forbade SetPreferredGamepadInteractTarget (2026-12-01).
function S.escapeClose()
  if not D() then return end
  slash("")
  check(win() and win():IsShown(), "the window opens")
  for _, name in ipairs(UISpecialFrames) do
    check(not name:find("^LevelingCodex"), "no Codex frame in UISpecialFrames (" .. name .. ")")
  end
  check(MOCK.pressEscape() == "override" and not win():IsShown(), "Escape closes the Codex window")
  check(#MOCK.overrides == 0, "closing it lets go of Escape")
  -- an Escape with the window closed is the game's own again (a gossip window's B)
  check(MOCK.pressEscape() == "special", "Escape goes to the game while the Codex is closed")
  -- opened in combat: the binding waits for the end of the fight
  MOCK.event("PLAYER_REGEN_DISABLED"); MOCK.combat = true
  slash("")
  check(win():IsShown() and #MOCK.overrides == 0, "no binding change in combat")
  MOCK.combat = false; MOCK.event("PLAYER_REGEN_ENABLED")
  check(MOCK.pressEscape() == "override" and not win():IsShown(), "after the fight Escape closes it")
  check(#MOCK.overrides == 0, "and lets go again")
end

-- Browse every level 1-60 on every tab with the arrows, hovering everything.
function S.browse()
  if not D() then
    slash("")
    check(win() and win():IsShown(), "the Codex opens for a class without a published class guide")
    check(not findButton(win(), function(label) return label == "Leveling" end), "unsupported class has no Leveling tab")
    click(win(), "Settings")
    return
  end
  for _, tab in ipairs(TABS) do
    openAt(1, tab)
    for level = 1, 60 do
      local b = MOCK.buttons(win())
      for _, x in ipairs(b) do hover(x) end
      MOCK.staleUnder(win(), tab .. " at " .. level)
      if level < 60 then click(win(), ">") end
    end
    for _ = 1, 65 do click(win(), "<") end
  end
  win():Hide()
end

-- Click every button on every tab, each from a fresh state, at a few levels.
function S.everyButton()
  if not D() then return end
  for _, level in ipairs({ 1, 9, 10, 30, 60 }) do
    for _, tab in ipairs(TABS) do
      openAt(level, tab)
      local n = #MOCK.buttons(win())
      for i = 1, n do
        openAt(level, tab)
        local list = MOCK.buttons(win())
        local b = list[i]
        if b then
          hover(b)
          b:Click("LeftButton")
          MOCK.advance(0.3)
          if win() and win():IsShown() then MOCK.staleUnder(win(), tab .. " after a click") end
        end
      end
      -- leave the banner closed for the next round
      local t = toast()
      if t and t.unlocked then openAt(level, "Settings"); click(win(), "Lock banner") end
      if t and t:IsShown() then MOCK.fire(t, "OnMouseUp", "RightButton"); MOCK.advance(1.5) end
    end
  end
  if win() then win():Hide() end
  -- clicking every toggle an odd number of times leaves things off: put the defaults back
  for _, k in ipairs({ "noToast", "quiet", "noAutoMacros", "noTalentGuide", "noMinimap", "noAutoTrack", "noProfCards", "noCraftGuide" }) do
    if LevelingCodexDB[k] then
      LevelingCodexDB[k] = nil
    end
  end
  slash("minimap"); slash("minimap") -- re-apply the minimap setting
  -- the path cards were clicked too: back to the Codex guide's path
  LevelingCodexCharDB.talentPath, LevelingCodexCharDB.customTalents = nil, nil
end

-- Settings: both themes, all pad names, banner move/lock, sizes, window position.
function S.settings()
  if not D() then return end
  openAt(30, "Settings")
  click(win(), "Codex (gold)")
  check(LevelingCodexDB.theme == "codex", "theme saved")
  check(win() and win():IsShown(), "window rebuilt and shown after theme switch")
  click(win(), "This Level")
  click(win(), "Settings")
  click(win(), "Forever (teal)")
  check(LevelingCodexDB.theme == "forever", "theme back to forever")
  for _, pad in ipairs({ "PlayStation", "Switch", "Xbox" }) do click(win(), "Settings"); click(win(), pad) end
  click(win(), "Move banner")
  check(toast():IsShown() and toast().unlocked, "banner unlocked and shown")
  MOCK.drag(toast(), -30, 10)
  click(win(), "Lock banner")
  check(not toast():IsShown(), "banner hidden after lock")
  click(win(), "+"); click(win(), "+"); click(win(), "-")
  MOCK.drag(win(), 10, 10)
  click(win(), "Settings")
  win():Hide()
end

-- Minimap: show/hide, hover, clicks and drag (round and square minimaps).
function S.minimap()
  if not D() then return end
  local mini = _G.LevelingCodexMinimapButton
  check(mini and mini:IsShown(), "minimap button exists")
  check((mini.icon._path or ""):lower():find("achievement_level_60"), "the Level 60 badge, not the common book")
  if LevelingCodexDB.minimapAngle == nil then
    -- right side, about 10 degrees up: clear of Forever's own buttons and the lower-left spot most addons use
    local _, rel, _, x, y = mini:GetPoint(1)
    check(rel == Minimap and x > 0 and y > 0 and y < x * 0.3, "default spot on the right (" .. tostring(x) .. ", " .. tostring(y) .. ")")
  end
  hover(mini)
  mini:Click("LeftButton")
  check(win():IsShown(), "left-click opens the window")
  mini:Click("LeftButton")
  check(not win():IsShown(), "left-click again closes it")
  local function viewerShown() local v = _G.LevelingCodexQuestViewer; return v and v:IsShown() end
  local before = viewerShown()
  mini:Click("RightButton")
  if before then
    check(not viewerShown() and not win():IsShown(), "right-click hides the step window, not the Codex")
  else
    check(viewerShown() or win():IsShown(), "right-click shows the step window (or the Quests tab without a step)")
  end
  if win():IsShown() then win():Hide() end
  mini:Click("RightButton")
  check(viewerShown() == before, "right-click again puts it back")
  if win():IsShown() then win():Hide() end
  for _, shape in ipairs({ "ROUND", "SQUARE" }) do
    MOCK.minimapShape = shape
    MOCK.fire(mini, "OnDragStart", "LeftButton")
    local cx, cy = Minimap:GetCenter()
    MOCK.cursor = { cx, cy + 100 }
    MOCK.advance(0.1)
    MOCK.cursor = { cx - 100, cy }
    MOCK.advance(0.1)
    MOCK.fire(mini, "OnDragStop")
    check(math.abs((LevelingCodexDB.minimapAngle or -1) - 180) < 0.01, "drag saves the angle (" .. shape .. ")")
    local _, rel, _, x, y = mini:GetPoint(1)
    check(rel == Minimap and x < 0 and math.abs(y) < 0.01, "button sits on the left of the minimap (" .. shape .. ")")
  end
  slash("minimap")
  check(not mini:IsShown(), "/codex minimap hides it")
  slash("minimap")
  check(mini:IsShown(), "/codex minimap shows it")
end

----------------------------------------------------------------------------
-- Controller (Gamepad.lua): Forever's navigation, the Codex's own as a backup
----------------------------------------------------------------------------

local function pad(f, b) MOCK.fire(f, "OnGamePadButtonDown", b) end
local function nav() return GamepadMode.FrameControlsManager end

-- Forever can block binding changes immediately, then blame the same addon
-- when Blizzard's action bars change visibility in combat.
function S.padProtectedActions()
  if not D() or not GamepadMode then return end
  local manager = nav()
  local frameShown, frameHidden = manager.FrameShown, manager.FrameHidden
  local touched
  function manager:FrameShown(...)
    touched = true
    MOCK.event("ADDON_ACTION_FORBIDDEN", "LevelingCodex", "SetPreferredGamepadInteractTarget()")
    return frameShown(self, ...)
  end
  function manager:FrameHidden(...)
    touched = true
    return frameHidden(self, ...)
  end
  MOCK.gamepadUI, MOCK.gamepad = true, true
  LevelingCodexDB.padNative = true -- an existing save may still opt into Forever
  local history = LevelingCodexDB.blocked
  local count = #(history or {})
  openAt(30, "Settings")
  win():Hide()
  MOCK.event("PLAYER_REGEN_DISABLED")
  MOCK.combat = true
  if touched then
    for _, bar in ipairs({ "TopCenteredAnchorPossessBar", "RightCenteredAnchorRightBar" }) do
      MOCK.event("ADDON_ACTION_BLOCKED", "LevelingCodex", "GamepadMainActionBarFramePageUnit" .. bar .. ":SetShown()")
    end
  end
  MOCK.combat = false
  MOCK.event("PLAYER_REGEN_ENABLED")
  MOCK.gamepadUI, LevelingCodexDB.padNative = nil, nil
  manager.FrameShown, manager.FrameHidden = frameShown, frameHidden
  check(#(LevelingCodexDB.blocked or {}) == count, "opening and closing the Codex leaves protected controller actions to the game")
end

-- A theme switch rebuilds the window and moves the highlight into the new one.
function S.padThemeRebuild()
  if not D() or not GamepadMode then return end
  MOCK.gamepadUI, MOCK.gamepad = true, true
  openAt(30, "Settings")
  local old = win()
  click(win(), "Codex (gold)")
  check(not old:IsShown() and win() ~= old, "switching themes replaces the window")
  check(LevelingCodexPadFocus:IsShown() and LevelingCodexPadFocus.target:IsVisible(), "the new window has a visible highlight")
  click(win(), "Forever (teal)")
  win():Hide()
  MOCK.gamepadUI, MOCK.gamepad = nil, nil
end

-- LB/RB switch tabs, keeping B-to-close.
function S.padTabs()
  if not D() or not GamepadMode then return end
  MOCK.gamepadUI, MOCK.gamepad = true, true
  openAt(30, "This Level")
  pad(win(), "PADRSHOULDER")
  check(MOCK.textUnder(win()):find("Talent tree") and win()._padPropagate == false, "RB: next tab (Talents), button kept")
  pad(win(), "PADLSHOULDER"); pad(win(), "PADLSHOULDER")
  check(MOCK.textUnder(win()):find("Minimap button"), "LB twice from Talents wraps to Settings")
  pad(win(), "PADX")
  check(win()._padPropagate == true, "unused buttons go to the game")
  pad(win(), "PAD2")
  check(not win():IsShown(), "B closes")
  MOCK.gamepadUI, MOCK.gamepad = nil, nil
end

-- A window opened in combat gets its highlight once combat ends.
function S.padCombatOpen()
  if not D() or not GamepadMode then return end
  MOCK.gamepadUI, MOCK.gamepad = true, true
  MOCK.combat = true
  openAt(30, "Settings")
  check(not (LevelingCodexPadFocus and LevelingCodexPadFocus:IsShown()), "no focus in combat")
  MOCK.combat = false
  MOCK.event("PLAYER_REGEN_ENABLED")
  check(LevelingCodexPadFocus and LevelingCodexPadFocus:IsShown(), "highlight appears once combat ends")
  win():Hide()
  MOCK.gamepadUI, MOCK.gamepad = nil, nil
end

-- Picking up and putting down the controller while the window is open.
function S.padPickUp()
  if not D() or not GamepadMode then return end
  openAt(30, "Settings")
  MOCK.chat = {}; slash("debug")
  check(chatHas("controller: not in use"), "no controller: not in use")
  MOCK.gamepad = true
  MOCK.event("GAME_PAD_ACTIVE_CHANGED", true)
  check(LevelingCodexPadFocus and LevelingCodexPadFocus:IsShown(), "highlight appears without reopening")
  MOCK.gamepad = nil
  MOCK.event("GAME_PAD_ACTIVE_CHANGED", false)
  check(not LevelingCodexPadFocus:IsShown(), "the highlight goes away")
  win():Hide()
end

local function focusLabel()
  local t = LevelingCodexPadFocus and LevelingCodexPadFocus.target
  return t and (t.label and t.label:GetText() or t.tipTitle or (t.GetText and t:GetText())) or ""
end

local function reachSkillUpTick()
  for _ = 1, 80 do
    if focusLabel():find("Profession skill%-up cards") then return true end
    pad(win(), "PADDDOWN")
  end
end

-- D-pad focus, tooltips, A to activate, and B to close.
function S.padNavigation()
  if not D() or not GamepadMode then return end
  MOCK.gamepadUI, MOCK.gamepad = true, true
  openAt(30, "Settings")
  click(win(), "Helpers")
  check(LevelingCodexPadFocus and LevelingCodexPadFocus:IsShown(), "highlight shown")
  check(reachSkillUpTick(), "D-pad reaches the skill-up tick")
  check(GameTooltip:IsOwned(LevelingCodexPadFocus.target), "focusing shows its tooltip")
  check(win()._padPropagate == false, "the D-pad moves focus in the Codex")
  pad(win(), "PAD1")
  check(LevelingCodexDB.noProfCards == true, "A ticks it")
  pad(win(), "PAD1")
  check(not LevelingCodexDB.noProfCards, "A unticks it")
  MOCK.chat = {}; slash("debug")
  check(chatHas("controller: Codex navigation"), "debug reports Codex navigation")
  pad(win(), "PAD2")
  check(not win():IsShown() and not LevelingCodexPadFocus:IsShown(), "B closes and the highlight goes away")
  MOCK.gamepadUI, MOCK.gamepad = nil, nil
end

-- Forever's controller UI on, but playing with the mouse: no outline until a pad button is pressed,
-- and moving the mouse hides it again (Michael, 2026-12-03: a hard yellow box sat on Journey rows).
function S.padMouseUser()
  if not D() or not GamepadMode then return end
  MOCK.gamepadUI, MOCK.gamepad = true, nil
  MOCK.cursor = { 100, 100 }
  openAt(30, "Settings")
  click(win(), "Helpers")
  check(not (LevelingCodexPadFocus and LevelingCodexPadFocus:IsShown()), "no outline while you use the mouse")
  pad(win(), "PADDDOWN")
  check(LevelingCodexPadFocus and LevelingCodexPadFocus:IsShown(), "a D-pad press shows the outline")
  local first = LevelingCodexPadFocus.target
  pad(win(), "PADDDOWN")
  check(LevelingCodexPadFocus.target ~= first, "the next press moves it")
  local edge = LevelingCodexPadFocus.edges[1]
  local _, _, _, a = edge:GetVertexColor()
  check(#LevelingCodexPadFocus.glow == 4 and LevelingCodexPadFocus.wash, "the outline has a soft glow")
  MOCK.advance(0.5)
  check(LevelingCodexPadFocus:IsShown(), "it stays while the mouse is still")
  MOCK.cursor = { 160, 140 }
  MOCK.advance(0.5)
  check(not LevelingCodexPadFocus:IsShown(), "moving the mouse hides it")
  MOCK.event("GAME_PAD_ACTIVE_CHANGED", true)
  check(LevelingCodexPadFocus:IsShown(), "picking up the controller shows it again")
  win():Hide()
  MOCK.gamepadUI, MOCK.gamepad = nil, nil
end

-- Moving past the bottom scrolls; the right stick scrolls.
function S.padBackupScroll()
  if not D() or not GamepadMode then return end
  MOCK.gamepadUI, MOCK.gamepad = true, true
  openAt(30, "Settings")
  click(win(), "Map and arrow")
  for _ = 1, 80 do -- down past the first screen (the content shows about 480 px)
    local t = LevelingCodexPadFocus.target
    if t.padY and t.padY > 600 then break end
    pad(win(), "PADDDOWN")
  end
  check((LevelingCodexPadFocus.target.padY or 0) > 600, "the D-pad reaches the lower part of Settings")
  check(LevelingCodexPadFocus.target:IsShown(), "focused piece visible")
  check(MOCK.scrollOf(win()) > 0, "scrolled to bring a lower piece into view")
  local before = MOCK.scrollOf(win())
  MOCK.fire(win(), "OnGamePadStick", "Right", 0, 1)
  MOCK.advance(0.5)
  check(MOCK.scrollOf(win()) < before, "right stick up scrolls up")
  MOCK.fire(win(), "OnGamePadStick", "Right", 0, 0)
  win():Hide()
  MOCK.gamepadUI, MOCK.gamepad = nil, nil
end

-- (Review 3) combat starts while the window is open in Codex mode: a D-pad press must not leave
-- the window swallowing the controller, and after combat the highlight is back where it was.
function S.padBackupCombat()
  if not D() or not GamepadMode then return end
  MOCK.gamepadUI, MOCK.gamepad = true, true
  openAt(30, "Settings")
  pad(win(), "PADDDOWN")
  local t = LevelingCodexPadFocus.target
  check(win()._padPropagate == false, "the D-pad is the Codex's before combat")
  MOCK.event("PLAYER_REGEN_DISABLED"); MOCK.combat = true
  pad(win(), "PADDDOWN")
  check(win()._padPropagate == true and not LevelingCodexPadFocus:IsShown(), "in combat the controller goes to the game")
  MOCK.combat = false; MOCK.event("PLAYER_REGEN_ENABLED"); MOCK.advance(0.1)
  check(LevelingCodexPadFocus:IsShown() and LevelingCodexPadFocus.target == t, "after combat the highlight is back where it was")
  pad(win(), "PADDDOWN")
  check(LevelingCodexPadFocus.target ~= t, "and the D-pad moves it again")
  win():Hide()
  MOCK.gamepadUI, MOCK.gamepad = nil, nil
end

-- The copy box focuses its text and buttons using Codex navigation.
function S.padCopyBox()
  if not D() or not GamepadMode then return end
  MOCK.gamepadUI, MOCK.gamepad = true, true
  openAt(30, "Macros")
  local original = LevelingCodexPadFocus.target
  click(win(), "Copy")
  local copy = _G.LevelingCodexCopy
  check(LevelingCodexPadFocus:IsShown() and LevelingCodexPadFocus.target == copy.edit, "the copy box focuses the text first")
  pad(copy, "PADDRIGHT")
  check(LevelingCodexPadFocus.target ~= copy.edit, "D-pad moves to the box's buttons")
  pad(copy, "PAD2")
  check(not copy:IsShown(), "B closes the copy box")
  check(win():IsShown() and LevelingCodexPadFocus.target == original, "closing the copy box restores the main window's focus")
  win():Hide()
  MOCK.gamepadUI, MOCK.gamepad = nil, nil
end

-- Review fix 3: the Talents tab's tree nodes and every-point rows are reachable.
function S.padTalents()
  if not D() or not GamepadMode then return end
  MOCK.gamepadUI, MOCK.gamepad = true, true
  openAt(30, "Talents")
  local node, row
  for _ = 1, 120 do
    local t = LevelingCodexPadFocus.target
    local title = t and t.tipTitle or ""
    if title:find("^Level %d+:") then row = t; break end
    if title:find("%d/%d") and t:GetScript("OnClick") then node = t end
    pad(win(), "PADDDOWN")
  end
  check(node, "the D-pad reaches a talent tree node")
  check(row, "the D-pad reaches the every-point rows")
  local level = row and tonumber(row.tipTitle:match("^Level (%d+)"))
  pad(win(), "PAD1")
  check(level and MOCK.textUnder(win()):find("Level " .. level) and not MOCK.textUnder(win()):find("Talent tree"),
    "A on a row opens that level")
  win():Hide()
  MOCK.gamepadUI, MOCK.gamepad = nil, nil
end

-- Review fix 7: after the right stick scrolls, the highlight sits on a piece in view.
function S.padStickKeepsFocus()
  if not D() or not GamepadMode then return end
  MOCK.gamepadUI, MOCK.gamepad = true, true
  openAt(30, "Settings")
  MOCK.fire(win(), "OnGamePadStick", "Right", 0, -1)
  MOCK.advance(1.5)
  MOCK.fire(win(), "OnGamePadStick", "Right", 0, 0)
  local off = MOCK.scrollOf(win())
  check(off > 0, "the stick scrolled down")
  local _, _, _, _, ty = LevelingCodexPadFocus.target:GetPoint(1)
  check(ty and -ty >= off - 30 and -ty <= off + 480, "the highlight is on a piece in view (" .. tostring(ty) .. ", " .. off .. ")")
  win():Hide()
  MOCK.gamepadUI, MOCK.gamepad = nil, nil
end

function S.padHighlightClips()
  if not D() or not GamepadMode then return end
  MOCK.gamepadUI, MOCK.gamepad = true, true
  openAt(30, "Settings")
  click(win(), "General")
  local frame, outline = win(), LevelingCodexPadFocus
  local function findScroll(root)
    if root:GetObjectType() == "ScrollFrame" then return root end
    for _, child in ipairs({ root:GetChildren() }) do
      local sc = findScroll(child)
      if sc then return sc end
    end
  end
  local scroll, target = findScroll(frame), outline.target
  check(scroll and target and target.padY, "Settings opens with a focused scroll control")
  frame._left, frame._right, frame._bottom, frame._top = 0, 800, 0, 650
  scroll._left, scroll._right, scroll._bottom, scroll._top = 30, 750, 100, 550
  target._left, target._right, target._bottom, target._top = 50, 250, 85, 145
  scroll:SetVerticalScroll(20)
  local _, owner, _, _, bottom = outline:GetPoint(2)
  check(outline:IsShown() and outline:GetParent() == target and owner == target and bottom == 15,
    "a partly visible control's outline stops at the scroll edge")
  target._scale = 2
  target._left, target._right, target._bottom, target._top = 25, 125, 42.5, 72.5
  scroll:SetVerticalScroll(25)
  check(select(5, outline:GetPoint(2)) == 7.5, "clipping accounts for the control's effective scale")
  target._scale = 1
  target._bottom, target._top = 10, 70
  scroll:SetVerticalScroll(40)
  check(not outline:IsShown(), "a fully clipped control has no outline")
  target._bottom, target._top = 130, 190
  scroll:SetVerticalScroll(0)
  check(outline:IsShown(), "the outline returns when the same control is visible")
  frame:Hide()
  MOCK.gamepadUI, MOCK.gamepad = nil, nil
end

-- Forever's addon compartment (the addons button under the clock) lists the Codex.
function S.compartment()
  if not D() or not AddonCompartmentFrame then return end
  local found = {}
  for _, a in ipairs(AddonCompartmentFrame.registeredAddons) do
    if a.text == "The Leveling Codex" then found[#found + 1] = a end
  end
  check(#found == 1, "the Codex is in the addon compartment once (" .. #found .. ")")
  local entry = found[1]
  if not entry then return end
  check(type(entry.icon) == "string" and entry.icon:lower():find("achievement_level_60"), "with the Level 60 badge")
  entry.func(entry, { buttonName = "LeftButton" })
  check(win() and win():IsShown(), "click opens the Codex")
  entry.func(entry, { buttonName = "LeftButton" })
  check(not win():IsShown(), "click again closes it")
  local function viewerShown() local v = _G.LevelingCodexQuestViewer; return v and v:IsShown() end
  local before = viewerShown()
  entry.func(entry, { buttonName = "RightButton" })
  if before then
    check(not viewerShown() and not win():IsShown(), "right-click hides the step window, not the Codex")
  else
    check(viewerShown() or win():IsShown(), "right-click shows the step window (or the Quests tab without a step)")
  end
  if win():IsShown() then win():Hide() end
  entry.func(entry, { buttonName = "RightButton" })
  check(viewerShown() == before, "right-click again puts it back")
  if win():IsShown() then win():Hide() end
  local owner = CreateFrame("Button", nil, UIParent)
  entry.funcOnEnter(owner)
  local lines = table.concat(GameTooltip._lines or {}, " / ")
  check(GameTooltip:IsOwned(owner) and lines:find("The Leveling Codex") and lines:find("Left%-click"), "hover shows the tooltip")
  check(not lines:find("Drag"), "no minimap drag hint in the compartment")
  entry.funcOnLeave(owner)
end

-- Every slash command, including junk.
function S.slash()
  for _, cmd in ipairs({ "", "", "pad ps", "pad switch", "pad nope", "pad xbox", "test", "test 45", "banner", "banner",
      "quiet", "quiet", "minimap", "minimap", "reset", "debug", "help", "MACROS", "  test  ", "zzz" }) do
    slash(cmd)
    MOCK.advance(0.2)
  end
  if win() then win():Hide() end
  if toast() then MOCK.fire(toast(), "OnMouseUp", "RightButton"); MOCK.advance(1.5) end
end

-- Macros at every level, staying within the client's limits.
function S.macros()
  if not D() then slash("macros"); return end
  for level = 1, 60 do
    MOCK.level = level
    slash("macros")
  end
  check(#MOCK.macros > 0, "macros were created")
  -- combat: deferred until the fight ends
  MOCK.macros = {}
  MOCK.combat = true
  slash("macros")
  check(#MOCK.macros == 0, "no macros made in combat")
  check(chatHas("in combat"), "combat message")
  MOCK.combat = false
  MOCK.event("PLAYER_REGEN_ENABLED")
  check(#MOCK.macros > 0, "macros made when combat ends")
  -- no free slots
  MOCK.macros = {}
  MOCK.charMacroSlots = 0
  slash("macros")
  check(chatHas("couldn't make"), "full macro slots reported")
  local copy = _G.LevelingCodexCopy
  check(copy and copy:IsShown(), "copy box offered when macros can't be made")
  local want = {}
  for _, m in ipairs(D().macros) do if MOCK.level >= m.lo and MOCK.level <= m.hi then want[#want + 1] = m end end
  check(copy.edit:GetText() == want[1].body, "copy box holds the first macro that failed")
  if #want > 1 then
    click(copy, "Next")
    check(copy.edit:GetText() == want[2].body, "Next shows the second failed macro")
    click(copy, "Back")
    check(copy.edit:GetText() == want[1].body, "Back returns to the first")
  end
  click(copy, "Done")
  check(not copy:IsShown(), "Done closes the copy box")
  MOCK.charMacroSlots = nil
end

-- The player already has their own macro under one of the guide's names: Set up macros keeps
-- it, says so, and offers the Codex version in the copy box.
function S.ownMacroSameName()
  if not D() then return end
  MOCK.level = 30
  local list = {}
  for _, m in ipairs(D().macros) do if 30 >= m.lo and 30 <= m.hi then list[#list + 1] = m end end
  if #list == 0 then return end
  local name = list[1].name
  MOCK.macros = { { name = name, icon = 1, body = "/say this one is mine", perChar = true } }
  if LevelingCodexCharDB then LevelingCodexCharDB.made = nil end
  MOCK.chat = {}
  slash("macros")
  check(MOCK.macros[1].body == "/say this one is mine", "player's own " .. name .. " macro kept")
  check(chatHas("kept your own"), "chat says the player's macro was kept")
  local copy = _G.LevelingCodexCopy
  check(copy and copy:IsShown() and copy.edit:GetText() == list[1].body, "copy box offers the Codex version of " .. name)
  copy:Hide()
  -- and the level-up refresh leaves it alone too
  MOCK.level = 31
  MOCK.event("PLAYER_LEVEL_UP", 31)
  MOCK.advance(1.5)
  check(MOCK.macros[1].body == "/say this one is mine", "level-up leaves the player's macro alone")
  MOCK.advance(12)
  MOCK.macros = {}
end

-- The Copy button on a macro card: body selected, read-only, Esc closes and frees the keyboard.
function S.copyMacro()
  if not D() then return end
  openAt(30, "Macros")
  local list = {}
  for _, m in ipairs(D().macros) do if 30 >= m.lo and 30 <= m.hi then list[#list + 1] = m end end
  if #list == 0 then win():Hide(); return end
  click(win(), "Copy")
  local copy = _G.LevelingCodexCopy
  check(copy:IsShown(), "copy box opens")
  local eb = copy.edit
  check(eb:GetText() == list[1].body, "copy box shows the macro body")
  check(eb:HasFocus() and eb._highlight, "body is selected and focused")
  eb._text = "oops"
  MOCK.fire(eb, "OnTextChanged", true)
  check(eb:GetText() == list[1].body, "typing can't change the macro")
  MOCK.fire(eb, "OnEscapePressed")
  check(not copy:IsShown() and not eb:HasFocus(), "Esc closes it and gives the keyboard back")
  win():Hide()
end

-- Each tab keeps its own scroll position.
function S.scrollMemory()
  if not D() then return end
  local function scroller(f)
    for _, c in ipairs((f or win())._children) do
      if c._type == "ScrollFrame" then return c end
      local inner = scroller(c)
      if inner then return inner end
    end
  end
  openAt(30, "Talents")
  local sf = scroller()
  sf:SetVerticalScroll(300)
  local talents = sf:GetVerticalScroll()
  check(talents > 0, "talents tab scrolls")
  click(win(), "Trainer")
  check(sf:GetVerticalScroll() == 0, "trainer tab starts at the top")
  sf:SetVerticalScroll(120)
  click(win(), "Talents")
  check(sf:GetVerticalScroll() == talents, "talents tab scroll kept")
  click(win(), "Trainer")
  check(sf:GetVerticalScroll() == 120, "trainer tab scroll kept")
  click(win(), ">")
  check(sf:GetVerticalScroll() == 120, "browsing levels keeps the scroll")
  win():Hide()
  slash("")
  check(sf:GetVerticalScroll() == 120, "reopening keeps the scroll")
  win():Hide()
end

-- Controller: B or Back closes the window, other buttons pass through to the game.
function S.gamepadClose()
  if not D() or MOCK.minimal then return end
  for _, name in ipairs({ "LevelingCodexFrame", "LevelingCodexCopy" }) do
    if name == "LevelingCodexFrame" then slash("") else S.copyOpen() end
    local f = _G[name]
    check(f:IsShown(), name .. " open")
    MOCK.fire(f, "OnGamePadButtonDown", "PAD1")
    check(f:IsShown() and f._padPropagate == true, "A passes through on " .. name)
    MOCK.combat = true
    MOCK.fire(f, "OnGamePadButtonDown", "PAD2")
    check(f:IsShown() and f._padPropagate == true, "in combat B is left to the game on " .. name)
    MOCK.combat = false
    MOCK.fire(f, "OnGamePadButtonDown", "PAD2")
    check(not f:IsShown(), "B closes " .. name)
    check(f._padPropagate == true, "input passes through again once closed (" .. name .. ")")
  end
  if win() then win():Hide() end
end
function S.copyOpen()
  openAt(30, "Macros")
  local b = findButton(win(), function(l) return l == "Copy" end)
  if b then b:Click() else _G.LevelingCodexCopy:Show() end
  win():Hide()
end

-- The key binding toggles the window.
function S.binding()
  if not D() then return end
  for _, body in ipairs(BINDING_BODIES or {}) do
    local f = assert(loadstring(body))
    f()
    check(win():IsShown(), "binding opens the window")
    f()
    check(not win():IsShown(), "binding closes the window")
  end
end

-- Macros the addon made follow your level (auto-update), your own macros are left alone.
function S.macroAutoUpdate()
  if not D() then return end
  MOCK.macros = {}
  -- a macro of the player's own that shares no name with ours
  MOCK.macros[1] = { name = "MyOwnMacro", icon = 1, body = "/say hi", perChar = true }
  MOCK.level = 1
  for level = 1, 60 do
    MOCK.level = level
    if level == 1 then slash("macros") end
    MOCK.event("PLAYER_LEVEL_UP", level)
    MOCK.advance(1.5)
    for _, m in ipairs(D().macros) do
      if level >= m.lo and level <= m.hi then
        local i = GetMacroIndexByName(m.name)
        if i > 0 and LevelingCodexCharDB.made and LevelingCodexCharDB.made[m.name] then
          check(MOCK.macros[i].body == m.body, "macro " .. m.name .. " follows level " .. level)
        end
      end
    end
  end
  check(MOCK.macros[1].body == "/say hi", "player's own macro untouched")
  if toast() then MOCK.advance(12) end
end

local function installedMacroBody(name)
  local macro = MOCK.macros[GetMacroIndexByName(name)]
  return macro and macro.body
end

function S.druidMacros()
  local function has(name, text)
    local body = installedMacroBody(name)
    return body and body:find(text, 1, true)
  end

  MOCK.level = 60
  if not MOCK.minimal then
    -- A character can log in with an old macro and no record of who made it.
    MOCK.macros = { { name = "Heal up", icon = 134400, perChar = true,
      body = "#showtooltip\n/cancelform\n/cast [@player,combat] Regrowth; [@player] Healing Touch" } }
    LevelingCodexCharDB.made = nil
  end
  slash("macros")
  check(has("Heal up", "[@player,combat] reset=combat Rejuvenation, Regrowth"), "combat Heal up starts with self Rejuvenation")
  check(has("Heal up", "[@player,nocombat] reset=combat Healing Touch, Regrowth"), "out of combat Heal up starts with self Healing Touch")
  check(has("Fight Cat", "/dismount") and has("Fight Cat", "Rake,Claw,Claw,Claw,Ferocious Bite"),
    "Fight Cat shifts and retains the full rotation")
  check(has("Prowl Cat", "[noform:3,known:1066][noform:2,noknown:1066] Cat Form")
      and has("Prowl Cat", "[combat] Shifting Power; [nostealth] Prowl; Ravage"),
    "Prowl Cat accounts for both Cat slots and keeps its existing abilities")
  check(has("Panic Bear", "/dismount") and has("Panic Bear", "[noform:1] Dire Bear Form")
      and has("Panic Bear", "/cast Frenzied Regeneration\n/cast Enrage"),
    "Panic Bear shifts before its emergency abilities")
  check(has("Cancel Form", "Moonkin Form\n/cancelform"), "Cancel Form is created with a form-sensitive tooltip")
end

function S.warriorPackMacros()
  local function has(name, text)
    local body = installedMacroBody(name)
    return body and body:find(text, 1, true) and true or false
  end
  MOCK.level = 1
  slash("macros")
  check(has("Fight", "Heroic Strike") and has("Fight", "/targetenemy [noharm][dead]"),
    "Warrior's first Fight attacks and picks the nearest enemy when none is selected")
  check(not installedMacroBody("Fight pack"), "no Clap macro before training level")

  MOCK.level = 6
  slash("macros")
  check(has("Fight", "[nocombat,harm,nodead] Charge; [harm,nodead] Heroic Strike"),
    "Fight Charges out of combat and queues Heroic Strike in combat after level 4")
  check(installedMacroBody("Fight pack"):match("\n/cast Thunder Clap$") and not has("Fight pack", "Cleave"),
    "Thunder Clap has its button as soon as it can be trained, without Cleave yet")

  MOCK.level = 20
  slash("macros")
  local fight = installedMacroBody("Fight")
  check(fight:find("[nocombat,harm,nodead] Battle Stance", 1, true) and
    fight:find("[combat,nostance:2,known:71] Defensive Stance", 1, true) and fight:find("Sunder Armor\n", 1, true),
    "pre-Vanguard Fight dances to Battle for Charge and back to Defensive for Sunder")
  check(fight:match("\n/cast %[combat%] Bloodrage$"), "Bloodrage rides after the attack, in combat only")
  check(not installedMacroBody("Rage up") and not installedMacroBody("Cleave"),
    "Bloodrage and Cleave no longer take their own macro slots")
  check(installedMacroBody("Fight pack"):match("\n/cast Thunder Clap$") and not has("Fight pack", "Cleave"),
    "Thunder Clap alone from 20: no Cleave wasted on one enemy (Michael, 2026-12-04)")
  check(has("Battle Shout", "[combat,harm,nodead,known:1160] Demoralizing Shout; Battle Shout"),
    "the Shout button buffs out of combat and Demoralizing Shouts in combat")
  check(has("Taunt", "[@targettarget,harm,nodead] Taunt\n") and
    installedMacroBody("Taunt"):match("\n/cast [^\n]*Sunder Armor$"),
    "Taunt works through a selected party member and Sunders on the same press")
  check(has("Revenge", "[stance:1,harm,nodead] Overpower; [harm,nodead] Revenge\n") and
    installedMacroBody("Revenge"):match("Shield Block$"), "Revenge casts Overpower in Battle and Shield Block rides along")
  check(has("Block & Revenge", "[nostance:2,equipped:Shields] Defensive Stance;") and
    installedMacroBody("Block & Revenge"):match("\n/cast %[stance:2,harm,nodead%] Revenge$"),
    "Shield Block can enter Defensive and Revenge rides along")
  check(has("Victory Rush", "/targetenemy [noharm][dead]"), "Victory Rush picks the next enemy after a kill")
  check(has("Shield Bash", "[@mouseover,harm,nodead][harm,nodead] Shield Bash"), "Shield Bash takes a mouseover enemy")
  check(not installedMacroBody("Shield Slam"), "no Shield Slam macro before its talent level")
  for _, m in ipairs(MOCK.macros) do
    check(not m.body:find("/castsequence", 1, true), m.name .. " never uses a cast sequence")
  end

  MOCK.level = 30
  slash("macros")
  fight = installedMacroBody("Fight")
  check(fight:find("[nocombat,stance:2,known:1310317,harm]", 1, true) and
    fight:find("[nocombat,harm] Battle Stance", 1, true),
    "Fight uses Defensive Charge with Vanguard and retains a Battle fallback")
  local clap = installedMacroBody("Fight pack")
  check(clap:find("[stance:3,known:71] Defensive Stance;", 1, true) and clap:match("; Thunder Clap$") and
    not clap:find("Sunder", 1, true), "Berserker can swap for Clap")

  MOCK.level = 40
  slash("macros")
  check(installedMacroBody("Fight"):find("Sunder Armor\n", 1, true), "Sunder stays usable when Shield Slam unlocks")
  check(has("Shield Slam", "[harm,nodead] Shield Slam\n") and installedMacroBody("Shield Slam"):match("Shield Block$"),
    "Shield Slam has its own button with Shield Block riding along")
  check(installedMacroBody("Panic"):match("\n/cast Last Stand$"), "Last Stand has its own button")
  check((installedMacroBody("Shield Wall") or ""):match("\n/cast [^\n]*Shield Wall$"), "Shield Wall has its own button")
  check(has("Shield Wall", "[nostance:2,equipped:Shields] Defensive Stance;"),
    "Shield Wall can enter Defensive with a shield equipped")
  check(has("Shield Bash", "[stance:3,harm,nodead] Pummel;") and has("Shield Bash", "[equipped:Shields,harm,nodead] Shield Bash;"),
    "one interrupt button chooses Pummel or Shield Bash")
end

function S.warriorMacroUpgrade()
  LevelingCodexCharDB.made = nil
  local pack = "#showtooltip\n/startattack\n/cast [combat,stance:1] Defensive Stance\n" ..
    "/castsequence [combat] reset=target Thunder Clap, Sunder Armor, Cleave, Sunder Armor, Sunder Armor"
  local fight = "#showtooltip\n/startattack\n/cast [nocombat] Charge\n/cast [nostance:2] Defensive Stance\n" ..
    "/castsequence [combat] reset=target Shield Slam, Rend, Sunder Armor, Sunder Armor, Shield Slam, Sunder Armor, Sunder Armor, Sunder Armor"
  MOCK.macros = {
    { name = "Fight pack", icon = 1, body = pack, perChar = true },
    { name = "Fight", icon = 1, body = fight, perChar = true },
    { name = "Panic", icon = 1, body = "#showtooltip\n/castsequence reset=180 Last Stand, Shield Wall", perChar = true },
    { name = "Victory Rush", icon = 1, body = "/say mine", perChar = true },
    { name = "Taunt", icon = 1, body = "#showtooltip Taunt\n/cast [stance:2,harm,nodead] Taunt", perChar = true },
    -- from the one-spell-per-button build
    { name = "Revenge", icon = 1, body = "#showtooltip\n/startattack\n/cast Revenge", perChar = true },
    { name = "Shield Slam", icon = 1, perChar = true,
      body = "#showtooltip Shield Slam\n/startattack [harm,nodead]\n/cast [harm,nodead] Shield Slam" },
  }
  MOCK.level = 40
  MOCK.event("PLAYER_LEVEL_UP", 40)
  MOCK.advance(1.5)
  check(#MOCK.macros == 7, "automatic upgrade edits existing macros only")
  check(MOCK.macros[1].name == "Fight pack" and MOCK.macros[1].body:match("Thunder Clap$"),
    "legacy pack macro updates in place without SavedVariables")
  check(MOCK.macros[2].name == "Fight" and MOCK.macros[2].body:match("Bloodrage$"),
    "legacy single-target loop updates in place without SavedVariables")
  check(MOCK.macros[3].name == "Panic" and MOCK.macros[3].body:match("\n/cast Last Stand$"),
    "legacy defensive sequence updates in place without SavedVariables")
  check(MOCK.macros[5].name == "Taunt" and MOCK.macros[5].body:find("Sunder Armor", 1, true),
    "Taunt from the split-macro build updates in place without SavedVariables")
  check(MOCK.macros[6].body:find("Overpower", 1, true) and MOCK.macros[7].body:match("Shield Block$"),
    "one-spell buttons from the previous build update in place without SavedVariables")
  slash("macros")
  check(MOCK.macros[4].body == "/say mine" and chatHas("kept your own"), "manual upgrade preserves a player macro")
  check(installedMacroBody("Shield Wall") and installedMacroBody("Block & Revenge"), "setup adds newly available buttons")
end

-- Talent tracing against a mock talent window.
local function traceCheck(level, expectTrace)
  local hit = planAt(level)
  local trace, hint = _G.LevelingCodexTalentTrace, _G.LevelingCodexTalentHint
  if not hit then
    check(not (trace and trace:IsShown()), "no trace before 10 (level " .. level .. ")")
    return
  end
  check(hint and hint:IsShown(), "hint card shown at level " .. level)
  local _, rel = hint:GetPoint(1)
  check(rel == talent.root, "hint card sits on the talent window at level " .. level)
  if expectTrace then
    check(trace and trace:IsShown(), "trace shown at level " .. level)
    local _, on = trace:GetPoint(1)
    local want = talent.byName[hit.name]
    if talent.mode == "icon" then
      -- talents can share an icon: any button wearing the right icon is a correct match
      check(on and on.iconTex and on.iconTex._tex == want.iconTex._tex, "trace on " .. hit.name .. "'s icon at level " .. level)
    else
      check(on == want, "trace on " .. hit.name .. " at level " .. level)
    end
  end
end

local function runTalentLevels(expectTrace)
  for level = 1, 60 do
    MOCK.level = level
    ToggleTalentFrame()
    MOCK.advance(0.8)
    traceCheck(level, expectTrace)
    ToggleTalentFrame()
    MOCK.advance(0.8)
    local trace, hint = _G.LevelingCodexTalentTrace, _G.LevelingCodexTalentHint
    check(not (trace and trace:IsShown()), "trace hidden after closing (level " .. level .. ")")
    check(not (hint and hint:IsShown()), "hint hidden after closing (level " .. level .. ")")
  end
end

function S.talentByName()
  if not D() then return end
  runTalentLevels(not MOCK.minimal) -- minimal API has no way to read talent names or icons
end

function S.talentByIcon()
  if not D() then return end
  runTalentLevels(not MOCK.minimal)
end

-- Turning the guide off hides it.
function S.talentGuideOff()
  if not D() then return end
  MOCK.level = 30
  openAt(30, "Settings")
  click(win(), "Trace my talent in the talent window")
  check(LevelingCodexDB.noTalentGuide, "check box turns the guide off")
  win():Hide()
  ToggleTalentFrame()
  MOCK.advance(0.8)
  local trace, hint = _G.LevelingCodexTalentTrace, _G.LevelingCodexTalentHint
  check(not (trace and trace:IsShown()) and not (hint and hint:IsShown()), "guide hidden when turned off")
  ToggleTalentFrame()
  openAt(30, "Settings")
  click(win(), "Trace my talent in the talent window")
  check(not LevelingCodexDB.noTalentGuide, "check box turns the guide back on")
  win():Hide()
end

-- Levelling up in combat (the killing blow) must not create macros nobody asked for.
function S.combatLevelUp()
  if not D() then return end
  MOCK.macros = {}
  MOCK.level = 20
  MOCK.combat = true
  MOCK.event("PLAYER_LEVEL_UP", 20)
  MOCK.advance(1.5)
  MOCK.combat = false
  MOCK.event("PLAYER_REGEN_ENABLED")
  MOCK.advance(0.5)
  check(#MOCK.macros == 0, "combat level-up created " .. #MOCK.macros .. " macro(s) nobody asked for")
  -- but macros the Codex made are still brought up to date after the fight
  MOCK.level = 9
  slash("macros")
  local before = #MOCK.macros
  check(before > 0, "macros made at 9")
  MOCK.level = 10
  MOCK.combat = true
  MOCK.event("PLAYER_LEVEL_UP", 10)
  MOCK.advance(1.5)
  MOCK.combat = false
  MOCK.event("PLAYER_REGEN_ENABLED")
  MOCK.advance(0.5)
  check(#MOCK.macros == before, "no new macros after combat")
  for _, m in ipairs(D().macros) do
    if 10 >= m.lo and 10 <= m.hi then
      local i = GetMacroIndexByName(m.name)
      if i > 0 then check(MOCK.macros[i].body == m.body, m.name .. " updated after combat") end
    end
  end
  MOCK.advance(12)
end

-- SavedVariables didn't load: macros made last session must still follow your level,
-- and the player is told their settings didn't persist.
function S.lostSavedVariables()
  if not D() then return end
  -- this run started with no saved variables but with last session's macros (see run.py)
  local found
  for _, line in ipairs(MOCK.chat) do if line:find("didn't load") then found = true end end
  check(found, "chat note that settings didn't persist")
  openAt(MOCK.level, "Settings")
  check(MOCK.textUnder(win()):find("didn't load"), "settings tab shows the note")
  win():Hide()
  for level = MOCK.level + 1, 60 do
    MOCK.level = level
    MOCK.event("PLAYER_LEVEL_UP", level)
    MOCK.advance(1.5)
    -- the set your path gives (the class runs spend a spec path's talents first: that path's macros)
    for _, m in ipairs(MOCK.ns.macrosFor(level)) do
      do
        local i = GetMacroIndexByName(m.name)
        if i > 0 then check(MOCK.macros[i].body == m.body, m.name .. " follows level " .. level .. " without saved variables") end
      end
    end
    MOCK.advance(10)
  end
  check(MOCK.macros[1].body == "/say mine", "player's own macro untouched")
end

-- A clean install must not claim settings were lost.
function S.noFalseLostNote()
  for _, line in ipairs(MOCK.chat) do check(not line:find("didn't load"), "no lost-settings note on a fresh install") end
end

-- Once the talent is traced, the finder stops walking the window.
function S.talentFinderCost()
  if not D() or MOCK.minimal then return end
  MOCK.level = 30
  ToggleTalentFrame()
  MOCK.advance(1)
  traceCheck(30, true)
  local walked = MOCK.walked
  MOCK.advance(20)
  check(MOCK.walked - walked < 5, "finder kept walking the tree (" .. (MOCK.walked - walked) .. " walks in 20s)")
  -- talent not in the window (other tab): searches back off instead of walking every second
  local hit = planAt(30)
  local b = talent.byName[hit.name]
  b:Hide()
  walked = MOCK.walked
  MOCK.advance(30)
  local perSearch = 40 -- frames in the mock window
  local searches = (MOCK.walked - walked) / perSearch
  check(searches <= 10, "finder searched " .. searches .. " times in 30s while the talent was missing")
  b:Show()
  MOCK.advance(10)
  traceCheck(30, true)
  ToggleTalentFrame()
  MOCK.advance(0.5)
end

-- Reported in game: the trace stayed up after closing the talent window. Close it every way
-- (Esc/close button hide it directly, not through the toggle) and check nothing is left.
function S.talentCloseDirect()
  if not D() or MOCK.minimal then return end
  for _, level in ipairs({ 10, 16, 30, 60 }) do
    MOCK.level = level
    talent.root:Show()
    MOCK.advance(0.6)
    traceCheck(level, true)
    talent.root:Hide() -- no toggle, no time passing
    local trace, hint = _G.LevelingCodexTalentTrace, _G.LevelingCodexTalentHint
    check(not trace:IsShown() and not hint:IsShown(), "guide hidden the moment the window closes (level " .. level .. ")")
    MOCK.advance(5)
    check(not trace:IsShown() and not hint:IsShown(), "guide stays hidden after closing (level " .. level .. ")")
  end
end

-- Talent buttons are pooled: when the traced button is reused for another talent, the trace follows.
function S.talentPooledButtons()
  if not D() or MOCK.minimal or talent.mode ~= "name" then return end
  MOCK.level = 30
  ToggleTalentFrame()
  MOCK.advance(1)
  traceCheck(30, true)
  local hit = planAt(30)
  local a = talent.byName[hit.name]
  -- swap the spells of the traced button and a decoy
  local decoy = MOCK.buttons(talent.root)[1]
  a.spellID, decoy.spellID = decoy.spellID, a.spellID
  talent.byName[hit.name] = decoy
  MOCK.advance(1)
  traceCheck(30, true)
  a.spellID, decoy.spellID = decoy.spellID, a.spellID
  talent.byName[hit.name] = a
  MOCK.advance(1)
  traceCheck(30, true)
  ToggleTalentFrame()
  MOCK.advance(0.5)
end

-- A talent UI that loads on demand after login, under a name we don't know, opened by its own
-- toggle function: the guide still finds it.
function S.lateTalentUI()
  if not D() or MOCK.minimal then return end
  local root = S.makeTalentWindow("name", "ForeverTalentsUI")
  function PlayerSpellsFrame_Toggle() if root:IsShown() then root:Hide() else root:Show() end end
  MOCK.event("ADDON_LOADED", "Blizzard_PlayerSpells")
  MOCK.advance(1)
  MOCK.level = 30
  PlayerSpellsFrame_Toggle()
  MOCK.advance(1)
  traceCheck(30, true)
  PlayerSpellsFrame_Toggle()
  MOCK.advance(1)
  local hint = _G.LevelingCodexTalentHint
  check(not (hint and hint:IsShown()), "hint hides when the late talent UI closes")
end

-- The guide only shows while there's a point to spend, and traces the next point in the plan.
function S.talentPoints()
  if not D() or not talent.root then return end
  local trace, hint
  local function guideShown()
    trace, hint = _G.LevelingCodexTalentTrace, _G.LevelingCodexTalentHint
    return (trace and trace:IsShown()) or (hint and hint:IsShown())
  end
  MOCK.level = 30
  MOCK.unspent = 0
  talent.root:Show()
  MOCK.advance(1)
  check(not guideShown(), "nothing shown with 0 points to spend")
  -- two points left at 30: the level-29 point comes first
  MOCK.unspent = 2
  MOCK.advance(0.5)
  check(hint and hint:IsShown(), "hint shown with 2 points to spend")
  check(hint.label:GetText():find("2 POINTS TO SPEND"), "hint says 2 points to spend")
  if not MOCK.minimal then
    local want = talent.byName[planAt(29).name]
    local _, on = trace:GetPoint(1)
    check(on == want or (talent.mode == "icon" and on.iconTex._tex == want.iconTex._tex), "traces the level-29 point first")
  end
  MOCK.unspent = 1
  MOCK.advance(0.5)
  traceCheck(30, not MOCK.minimal)
  -- the player clicks it: no points left, the guide goes away while the window stays open
  MOCK.unspent = 0
  MOCK.advance(0.5)
  check(not guideShown(), "guide hides once the point is spent")
  check(talent.root:IsShown(), "talent window still open")
  talent.root:Hide()
  MOCK.unspent = nil
  MOCK.advance(0.5)
end

-- The trace takes the talent button's shape (circle, square or choice node).
function S.talentShape()
  if not D() or not talent.root or MOCK.minimal then return end
  local seen = {}
  for level = 10, 60 do
    MOCK.level = level
    talent.root:Show()
    MOCK.advance(0.6)
    local trace = _G.LevelingCodexTalentTrace
    local _, b = trace:GetPoint(1)
    if b and b.expectShape then
      check(trace.shape == b.expectShape, "trace shape " .. tostring(trace.shape) .. ", button is " .. b.expectShape .. " (level " .. level .. ")")
      if talent.mode == "name" then
        check(trace.copied and trace.shapeLine._atlas == b.StateBorder._atlas, "trace copies the button's border art (level " .. level .. ")")
        local _, rel = trace.shapeLine:GetPoint(1)
        check(rel == b.StateBorder, "outline sits on the button's border (level " .. level .. ")")
      else
        check(not trace.copied, "no border art to copy in icon mode")
        check(trace.disc:IsShown() == (b.expectShape ~= "square"), "round glow for round nodes (level " .. level .. ")")
        check(trace.edges[1]:IsShown() == (b.expectShape == "square"), "box only for square nodes (level " .. level .. ")")
        if b.expectShape == "square" then
          -- Forever's square nodes have clipped corners: the outline cuts them too
          check(trace.cut and trace.cut > 0, "square outline has clipped corners (level " .. level .. ")")
          for i, k in ipairs(trace.corners) do
            check(k:IsShown() and k._rot and math.abs(math.abs(math.deg(k._rot)) - 45) < 0.01,
              "corner cut " .. i .. " drawn at 45 degrees (level " .. level .. ")")
          end
          local _, _, _, x = trace.edges[1]:GetPoint(1)
          check(x == -3 + trace.cut, "top side starts after the corner cut (level " .. level .. ")")
        else
          for _, k in ipairs(trace.corners) do check(not k:IsShown(), "no corner cuts on round nodes") end
        end
      end
      seen[b.expectShape] = true
    end
    talent.root:Hide()
    MOCK.advance(0.3)
  end
  check(seen.circle and seen.square, "both circle and square talents were traced")
end

-- /codex debug runs anywhere and reports the art and the talent guide.
----------------------------------------------------------------------------
-- Gathering tracking: Forever drops Find Herbs / Find Minerals; the Codex turns it back on.
----------------------------------------------------------------------------

local TRACK = {
  herbs = { name = "Find Herbs", texture = 133939, category = "spell", spellID = 2383 },
  minerals = { name = "Find Minerals", texture = 136025, category = "spell", spellID = 2580 },
  beasts = { name = "Track Beasts", texture = 132328, category = "spell", spellID = 1494 },
  flight = { name = "Flight Master", texture = 136456, category = "other", active = true },
}

local function trackEntry(name)
  for i, t in ipairs(MOCK.tracking) do if t.name == name then return t, i end end
end

local function trackOn(name)
  local t = trackEntry(name)
  return t and t.active
end

local function gatherOn()
  return trackOn("Find Herbs") or trackOn("Find Minerals")
end

-- what the client does at a loading screen: gathering tracking is gone
local function dropTracking()
  for _, t in ipairs(MOCK.tracking) do if t.category == "spell" then t.active = false end end
end

local function hasTrackingAPI() return C_Minimap ~= nil end

-- Before login: which trackers the character knows ("herbs,minerals", "multi" = both can be on at once).
function S.trackKnown(which)
  MOCK.tracking = { { name = TRACK.flight.name, texture = TRACK.flight.texture, category = "other", active = true } }
  for key in tostring(which or ""):gmatch("[^,]+") do
    if key == "multi" then MOCK.multiTrack = true
    elseif key == "herbsOn" then
      local t = TRACK.herbs
      MOCK.tracking[#MOCK.tracking + 1] = { name = t.name, texture = t.texture, category = t.category, spellID = t.spellID, active = true }
    elseif TRACK[key] then
      local t = TRACK[key]
      MOCK.tracking[#MOCK.tracking + 1] = { name = t.name, texture = t.texture, category = t.category, spellID = t.spellID, active = false }
    end
  end
end

-- After login the Codex turns gathering tracking back on (once the client is ready).
function S.trackRestored()
  MOCK.advance(7)
  if not hasTrackingAPI() then
    check(#MOCK.trackCalls == 0, "no tracking calls without the API")
    check(chatHas("is off"), "a client without the tracking API gets a reminder instead")
    return
  end
  check(gatherOn(), "gathering tracking back on after login")
  check(trackOn("Flight Master"), "town tracking left alone")
  if MOCK.multiTrack then
    check(trackOn("Find Herbs") and trackOn("Find Minerals"), "both trackers on when the client allows both")
  end
  check(chatHas("back on"), "says it turned tracking back on")
  for _, c in ipairs(MOCK.trackCalls) do check(c.name ~= "Flight Master", "never touches town tracking") end
end

-- A loading screen drops it again: the one the player picked last comes back.
function S.trackLoadingScreen()
  if not hasTrackingAPI() then return end
  local _, herbs = trackEntry("Find Herbs")
  local _, minerals = trackEntry("Find Minerals")
  local pick = minerals and "Find Minerals" or "Find Herbs"
  local idx = minerals or herbs
  if herbs and minerals then
    -- the player switches to the other one by hand
    pick = trackOn("Find Herbs") and "Find Minerals" or "Find Herbs"
    idx = pick == "Find Herbs" and herbs or minerals
  end
  C_Minimap.SetTracking(idx, true)
  MOCK.advance(1)
  local chatLines
  for _ = 1, 3 do
    dropTracking()
    MOCK.event("PLAYER_ENTERING_WORLD", false, false)
    MOCK.advance(7)
    check(trackOn(pick), pick .. " (the player's pick) back on after a loading screen")
    chatLines = chatLines or #MOCK.chat
  end
  check(#MOCK.chat == chatLines, "only says so once a session")
end

-- Dead or a ghost: wait. Alive again: back on.
function S.trackDeath()
  if not hasTrackingAPI() then return end
  MOCK.dead = true
  dropTracking()
  MOCK.event("PLAYER_ALIVE")
  MOCK.advance(7)
  check(not gatherOn(), "nothing turned on while a ghost")
  MOCK.dead = false
  MOCK.event("PLAYER_UNGHOST")
  MOCK.advance(7)
  check(gatherOn(), "back on after resurrecting")
end

-- In combat: wait for the fight to end (the mock flags tracking changes in combat).
function S.trackCombat()
  if not hasTrackingAPI() then return end
  dropTracking()
  MOCK.combat = true
  MOCK.event("PLAYER_ENTERING_WORLD", false, false)
  MOCK.advance(7)
  check(not gatherOn(), "waits for combat to end")
  MOCK.combat = false
  MOCK.event("PLAYER_REGEN_ENABLED")
  MOCK.advance(3)
  check(gatherOn(), "back on after combat")
end

-- Another tracking (Track Beasts) is the player's choice: leave it.
function S.trackOtherChoice()
  if not hasTrackingAPI() then return end
  local _, i = trackEntry("Track Beasts")
  if not i then
    local t = TRACK.beasts
    MOCK.tracking[#MOCK.tracking + 1] = { name = t.name, texture = t.texture, category = t.category, spellID = t.spellID, active = false }
    i = #MOCK.tracking
  end
  dropTracking()
  MOCK.tracking[i].active = true
  MOCK.event("PLAYER_ENTERING_WORLD", false, false)
  MOCK.advance(7)
  check(trackOn("Track Beasts"), "Track Beasts left on")
  check(not gatherOn(), "gathering not forced over another tracking")
  MOCK.tracking[i].active = false
end

-- The setting turns it off; turning it back on restores right away.
function S.trackSettingOff()
  dropTracking()
  local calls = #MOCK.trackCalls
  if D() then
    openAt(30, "Settings")
    click(win(), "Keep Find Herbs / Find Minerals on")
    win():Hide()
  else
    LevelingCodexDB.noAutoTrack = true
  end
  check(LevelingCodexDB.noAutoTrack, "check box turns tracking restore off")
  MOCK.event("PLAYER_ENTERING_WORLD", false, false)
  MOCK.advance(7)
  check(#MOCK.trackCalls == calls, "no tracking calls while turned off")
  if D() then
    openAt(30, "Settings")
    click(win(), "Keep Find Herbs / Find Minerals on")
    win():Hide()
    check(not LevelingCodexDB.noAutoTrack, "check box turns it back on")
    MOCK.advance(1)
    if hasTrackingAPI() then check(gatherOn(), "turning the setting on restores tracking") end
  else
    LevelingCodexDB.noAutoTrack = nil
  end
end

-- Logging in with tracking that looks on: it is toggled off and on so the minimap draws it.
function S.trackKick()
  if not hasTrackingAPI() then return end
  MOCK.advance(7)
  local seenOff, seenOn
  for _, c in ipairs(MOCK.trackCalls) do
    if c.name == "Find Herbs" then
      if not c.on then seenOff = true elseif seenOff then seenOn = true end
    end
  end
  check(seenOff and seenOn, "tracking that looked on at login was toggled off and back on")
  check(trackOn("Find Herbs"), "and is on")
end

-- Learning Herbalism later: Find Herbs goes on.
function S.trackLearn()
  if not hasTrackingAPI() then return end
  check(not gatherOn(), "nothing to track yet")
  local t = TRACK.herbs
  MOCK.tracking[#MOCK.tracking + 1] = { name = t.name, texture = t.texture, category = t.category, spellID = t.spellID, active = false }
  MOCK.event("LEARNED_SPELL_IN_TAB", t.spellID, 1)
  MOCK.event("SPELLS_CHANGED")
  MOCK.advance(7)
  check(trackOn("Find Herbs"), "Find Herbs on after learning Herbalism")
end

function S.trackDebug()
  MOCK.chat = {}
  slash("debug")
  check(chatHas("gathering tracking:"), "debug reports gathering tracking")
end

function S.debugReport()
  MOCK.chat = {}
  slash("debug")
  check(chatHas("art files:"), "debug lists the art files")
  check(chatHas("unspent points:"), "debug shows the talent points")
  if talent.root then
    talent.root:Show(); MOCK.advance(0.6)
    MOCK.chat = {}
    slash("debug")
    check(chatHas("talent window:"), "debug names the talent window")
    talent.root:Hide(); MOCK.advance(0.3)
  end
end

-- Blizzard art is used when the client has it, and its absence never breaks anything.
function S.artUsed()
  if not D() then return end
  slash("")
  local f = win()
  local expectArt = not MOCK.minimal and not MOCK.noArt
  check((f._backdrop ~= nil) == expectArt, "dialog border " .. (expectArt and "used" or "skipped"))
  win():Hide()
end

-- Icon buttons under the window with a given tooltip title.
local function iconsTitled(title)
  local out = {}
  for _, b in ipairs(MOCK.buttons(win())) do
    if b.tipTitle == title or (b.tipTitle and b.tipTitle:find("^" .. title:gsub("%p", "%%%0") .. "  %d")) then out[#out + 1] = b end
  end
  return out
end

-- Talents tab: a tree node per talent, filled in to the level shown, and a click shows every point.
function S.talentTree()
  if not D() then return end
  openAt(16, "Talents")
  local seen = {}
  for _, p in ipairs(D().plan) do
    if not seen[p.name] then
      seen[p.name] = true
      local nodes = iconsTitled(p.name)
      check(#nodes >= 1, "tree node for " .. p.name)
      local node = nodes[1]
      -- rank at 16
      local r = 0
      for _, q in ipairs(D().plan) do
        if q.name == p.name then
          for l = q.from, math.min(q.to, 16) do if l >= q.from then r = r + 1 end end
        end
      end
      check(node.tipTitle == p.name .. "  " .. r .. "/" .. p.max, p.name .. " shows " .. r .. "/" .. p.max .. " at 16, got " .. tostring(node.tipTitle))
      check((r == 0) == (node.tex._desat == true), p.name .. " greyed out only when no points yet")
    end
  end
  -- click a future talent: its points and reasons appear
  local future
  for _, p in ipairs(D().plan) do if p.from > 40 then future = p; break end end
  if future then
    iconsTitled(future.name)[1]:Click()
    local text = MOCK.textUnder(win())
    check(text:find("Level " .. future.from, 1, true), "detail lists level " .. future.from .. " for " .. future.name)
    local snippet = future.why:match("^[A-Za-z0-9 ,%.']+") or "" -- not %w: it takes UTF-8 bytes on Windows
    if #snippet > 8 then check(text:find(snippet, 1, true), "detail shows why " .. future.name) end
  end
  -- the whole game tree is drawn: a talent the guide never takes shows greyed at 0
  local tree = MOCK.ns.talentTrees and MOCK.ns.talentTrees[MOCK.class]
  local inPlan = {}
  for _, p in ipairs(D().plan) do inPlan[p.name] = true end
  for _, t in ipairs(tree and tree.talents or {}) do
    if not inPlan[t.name] then
      local node = iconsTitled(t.name)[1]
      check(node and node.tipTitle == t.name .. "  0/" .. t.max and node.tex._desat == true,
        t.name .. " (not in the plan) is drawn greyed at 0")
      break
    end
  end
  win():Hide()
end

-- Nodes sit at the game's rows and columns (TalentTreeData.lua): the trees side by side, a talent under
-- a prerequisite in its column.
function S.talentTreeLayout()
  local tree = D() and MOCK.ns.talentTrees and MOCK.ns.talentTrees[MOCK.class]
  if not tree then return end
  openAt(30, "Talents")
  local function spot(name)
    local node = iconsTitled(name)[1]
    check(node, "tree node for " .. name)
    local _, _, _, x, y = node:GetPoint(1)
    return x, y
  end
  local byName = {}
  for _, t in ipairs(tree.talents) do byName[t.name] = t end
  local maxX1, minX2 = -1e9, 1e9
  for _, t in ipairs(tree.talents) do
    local x, y = spot(t.name)
    if t.tab == 1 then maxX1 = math.max(maxX1, x) elseif t.tab == 2 then minX2 = math.min(minX2, x) end
    for _, pn in ipairs(t.prereq) do
      local o = byName[pn]
      if o and o.tab == t.tab and o.col == t.col then
        local px, py = spot(pn)
        check(px == x and py > y, t.name .. " sits under its prerequisite " .. pn)
      end
    end
  end
  check(maxX1 < minX2, "the first tree sits left of the second")
  -- every node sits inside the trees, above the talent detail card under them (Affliction has 9 rows)
  local bottom, detailTop = 0, nil
  for _, b in ipairs(MOCK.buttons(win())) do
    local _, _, _, _, by = b:GetPoint(1)
    if by and b.tipTitle and b.tipTitle:find("  %d+/%d+$") then bottom = math.max(bottom, -by + (b:GetWidth() or 0)) end
    if by and b.tipTitle and byName[b.tipTitle] and b:GetWidth() == 40 then detailTop = -by end
  end
  check(detailTop, "the talent detail card under the trees")
  check(bottom < detailTop, "every node sits above the detail card (" .. bottom .. " < " .. tostring(detailTop) .. ")")
  win():Hide()
end

-- With the game's tree layout available, nodes sit where the talent window puts them.
function S.traitLayoutTree()
  if not D() or MOCK.minimal then return end
  local names, id = {}, 700
  for _, p in ipairs(D().plan) do
    if not names[p.name] then
      id = id + 1
      names[p.name] = id
      MOCK.spells[50000 + id] = p.name
      -- reverse order: the first talent in the plan sits furthest right
      MOCK.traitNodes[id] = { posX = 10000 - id * 100, posY = 0, spellID = 50000 + id }
    end
  end
  openAt(30, "Talents")
  local prevX = {} -- per tree: each tree is its own grid
  for _, p in ipairs(D().plan) do
    if names[p.name] then
      local node = iconsTitled(p.name)[1]
      local _, _, _, x = node:GetPoint(1)
      if prevX[p.tree] then check(x < prevX[p.tree], p.name .. " sits left of the talent before it (game layout)") end
      prevX[p.tree] = x
      names[p.name] = nil
    end
  end
  check(not MOCK.textUnder(win()):find("Open your talent window once", 1, true), "no layout note once the game's layout is known")
  win():Hide()
end

----------------------------------------------------------------------------
-- Talent paths (Talents.lua): the spec paths, Custom, the rules, share codes, the trainer list
----------------------------------------------------------------------------

-- A spec path of this class by key (TalentPaths.lua).
local function specPath(key)
  for _, p in ipairs((MOCK.ns.TALENT_PATHS or {})[MOCK.class] or {}) do
    if p.key == key then return p end
  end
end

-- The talents a plan has after its first n points, as the game's trait nodes would report them.
local function seedTraitRanks(plan, n)
  local ranks, order = {}, {}
  local points = {}
  for _, p in ipairs(plan) do
    for l = p.from, p.to do points[#points + 1] = { level = l, name = p.name } end
  end
  table.sort(points, function(a, b) return a.level < b.level end)
  for i = 1, math.min(n, #points) do
    local name = points[i].name
    if not ranks[name] then order[#order + 1] = name end
    ranks[name] = (ranks[name] or 0) + 1
  end
  MOCK.traitNodes = {}
  for i, name in ipairs(order) do
    MOCK.spells[60000 + i] = name
    MOCK.traitNodes[800 + i] = { posX = i * 100, posY = 0, spellID = 60000 + i, rank = ranks[name] }
  end
end

local function listHas(list, value)
  for _, v in ipairs(list or {}) do if v == value then return true end end
  return false
end

function S.talentPathApi()
  local ns = MOCK.ns
  if not D() then
    check(#ns.talentPaths() == 0, "no talent paths without a guide")
    check(ns.talentAt(20) == nil, "no talent point without a guide")
    return
  end
  MOCK.level = 40
  if MOCK.class == "DRUID" then
    check(#ns.talentPaths() == 6, "Druid: the guide, four spec paths and Custom (got " .. #ns.talentPaths() .. ")")
    return
  end
  local key, how = ns.talentPathKey()
  check(key == "guide" and how == "default", "the Codex guide by default, got " .. tostring(key) .. " " .. tostring(how))
  ns.setTalentPath("arms")
  check(ns.talentAt(40).name == "Mortal Strike", "Arms puts level 40 into Mortal Strike")
  check(LevelingCodexCharDB.talentPath == "arms", "the choice is saved for the character")
  check(select(2, ns.talentPathKey()) == "saved", "a chosen path counts as saved")
  -- the trainer list swaps talent spells: Shield Slam ranks go, Mortal Strike ranks come
  local v48 = ns.trainAt(48)
  check(v48 and listHas(v48.spells, "Mortal Strike (Rank 2)"), "Arms trains Mortal Strike (Rank 2) at 48")
  check(not listHas(v48.spells, "Shield Slam (Rank 2)"), "Arms has no Shield Slam ranks")
  check(#v48.spells == #v48.icons and #v48.spells == #v48.notes, "trainer spells, notes and icons stay parallel")
  ns.setTalentPath("guide")
  check(listHas(ns.trainAt(48).spells, "Shield Slam (Rank 2)"), "the guide path keeps its Shield Slam ranks")
  -- custom: the game's rules
  ns.setTalentPath("custom")
  ns.customClear()
  local ok, why = ns.customAdd("Mortal Strike")
  check(not ok and why == "Needs 30 points in Arms (has 0)", "Mortal Strike needs 30 Arms points, got " .. tostring(why))
  check(select(2, ns.customAdd("Bogus Talent")) == "Not a talent", "an unknown talent is refused")
  check(ns.customFrom("arms"), "a custom path starts from Arms")
  check(#ns.customPoints() == 51, "Arms copied in full")
  check(select(2, ns.customAdd("Deflection")) == "All 51 points placed", "no 52nd point")
  for _ = 1, 11 do ns.customUndo() end
  check(#ns.customPoints() == 40, "undo removes the last points")
  check(ns.talentAt(49) and not ns.talentUnplanned(49), "level 49 still planned")
  check(ns.talentAt(50) == nil and ns.talentUnplanned(50), "level 50 not planned yet")
  check(not ns.talentUnplanned(9), "no point to plan before 10")
  -- share codes
  local code = ns.talentCode()
  check(code:find("^LC1%-WARRIOR%-%w%w%w%w%-"), "a share code: " .. code)
  ns.customClear()
  check(#ns.customPoints() == 0, "clear empties the custom path")
  check(ns.readTalentCode("  " .. code:lower() .. "\n"), "a pasted code with spaces and lower case reads")
  check(#ns.customPoints() == 40, "the code brings back 40 points")
  local ok2, r2 = ns.readTalentCode((code:gsub("WARRIOR", "MAGE")))
  check(not ok2 and r2 == "This code is for a Mage", "another class's code is refused, got " .. tostring(r2))
  local ok3, r3 = ns.readTalentCode((code:gsub("^(LC1%-WARRIOR%-)%w%w%w%w", "%1ZZZZ")))
  check(not ok3 and r3 == "This code was made for other talent trees", "another tree version is refused, got " .. tostring(r3))
  local ok4, r4 = ns.readTalentCode("hello")
  check(not ok4 and r4 == "Not a Talent Codex code", "a non-code is refused")
  check(#ns.customPoints() == 40, "a refused code changes nothing")
  -- a save from before a game patch: cut at the first point that no longer fits
  LevelingCodexCharDB.customTalents = { "Improved Rend", "Bogus", "Improved Rend" }
  ns.setTalentPath("custom")
  check(#ns.customPoints() == 1, "a stale custom path is cut at its first bad point")
  -- a saved key that no longer exists
  LevelingCodexCharDB.talentPath = "gone"
  check(ns.talentPathKey() == "guide", "an unknown saved path falls back to the guide")
  LevelingCodexCharDB.talentPath = nil
  if MOCK.minimal then
    check(ns.talentPathKey() == "guide", "no trait API: the guide")
    check(not ns.customFromLive(), "no trait API: no current talents to copy")
    return
  end
  -- no saved path: the spec path your spent talents follow
  seedTraitRanks(specPath("arms").plan, 12)
  MOCK.event("TRAIT_CONFIG_UPDATED", 7)
  local k2, h2 = ns.talentPathKey()
  check(k2 == "arms" and h2 == "matched", "spent Arms talents pick Arms, got " .. tostring(k2) .. " " .. tostring(h2))
  check(LevelingCodexCharDB.talentPath == nil, "a matched path isn't saved")
  check(ns.customFromLive(), "your current talents copy into a custom path")
  check(#ns.customPoints() == 12, "all 12 spent points copied")
  -- ranks that still read 0 at login (the trees loading) are read again a few seconds later
  seedTraitRanks(specPath("arms").plan, 12)
  for _, n in pairs(MOCK.traitNodes) do n.saved, n.rank = n.rank, 0 end
  MOCK.event("TRAIT_CONFIG_UPDATED", 7)
  check(ns.talentPathKey() == "guide", "no ranks yet: the guide")
  for _, n in pairs(MOCK.traitNodes) do n.rank = n.saved end
  MOCK.advance(6)
  check(ns.talentPathKey() == "arms", "ranks that arrive later are matched")
  MOCK.traitNodes = {}
  MOCK.event("TRAIT_CONFIG_UPDATED", 7)
  LevelingCodexCharDB.talentPath, LevelingCodexCharDB.customTalents = nil, nil
end

-- The Talents tab's path cards: click one to follow it (saved), the tree and every-point list follow.
function S.talentPathPick()
  if not D() then return end
  local ns = MOCK.ns
  local paths = ns.talentPaths()
  local p = paths[2]
  if not p or p.custom then return end
  openAt(30, "Talents")
  -- the guide card's tags fit their line (every guide card shows both by default)
  local function fontString(root, value)
    for _, r in ipairs({ root:GetRegions() }) do
      if r._text == value and r:IsShown() then return r end
    end
    for _, k in ipairs({ root:GetChildren() }) do
      local f = fontString(k, value)
      if f then return f end
    end
  end
  local tag = fontString(win(), "Codex guide  -  Chosen")
  check(tag and (tag:GetWidth() or 0) >= tag:GetStringWidth(), "the guide card's tags fit their line")
  click(win(), "Path: " .. p.spec)
  check(LevelingCodexCharDB.talentPath == p.key, "clicking a card chooses its path")
  local text = MOCK.textUnder(win())
  check(text:find("Chosen", 1, true), "the chosen card says so")
  local own = ((ns.PATH_MACROS or {})[MOCK.class] or {})[p.key]
  check(text:find(own and ("Macros follow this path; tips follow the " .. D().spec .. " guide.")
    or ("Macros and tips follow the " .. D().spec .. " guide."), 1, true), "the card says what follows the path")
  local hit, rank = ns.talentAt(30)
  local node = iconsTitled(hit.name)[1]
  check(node and node.tipTitle == hit.name .. "  " .. rank .. "/" .. hit.max, "the tree shows " .. hit.name .. " " .. rank .. "/" .. hit.max)
  local row
  for _, b in ipairs(MOCK.buttons(win())) do
    if b.tipTitle == "Level 30: " .. hit.name .. " " .. rank .. "/" .. hit.max then row = b end
  end
  check(row, "every point in order follows the path at 30")
  -- a talent the guide takes at 30 but this path never does: greyed at 0
  local inPath = {}
  for _, e in ipairs(p.plan) do inPath[e.name] = true end
  for _, e in ipairs(D().plan) do
    if not inPath[e.name] then
      local n = iconsTitled(e.name)[1]
      check(n and n.tipTitle == e.name .. "  0/" .. e.max and n.tex._desat == true, e.name .. " greyed on " .. p.spec)
      break
    end
  end
  click(win(), "Path: " .. paths[1].spec)
  check(LevelingCodexCharDB.talentPath == "guide", "the guide's card chooses it again")
  win():Hide()
  LevelingCodexCharDB.talentPath = nil
end

-- The controller reaches the path cards and the tree (the Codex's own navigation), and A chooses a path.
function S.padTalentPaths()
  if not D() or not GamepadMode then return end
  MOCK.gamepadUI, MOCK.gamepad = true, true
  openAt(30, "Talents")
  local guideLabel = "Path: " .. MOCK.ns.talentPaths()[1].spec
  local card
  for _ = 1, 40 do
    local t = LevelingCodexPadFocus.target
    local l = t and t.codexLabel or ""
    if l:find("^Path: ") and l ~= guideLabel then card = l; break end
    pad(win(), "PADDDOWN")
  end
  check(card, "the D-pad reaches a path card")
  pad(win(), "PAD1")
  local want
  for _, p in ipairs(MOCK.ns.talentPaths()) do if "Path: " .. p.spec == card then want = p.key end end
  check(LevelingCodexCharDB.talentPath == want, "A on a card chooses its path")
  local node
  for _ = 1, 80 do
    local t = LevelingCodexPadFocus.target
    if t and (t.tipTitle or ""):find("%d/%d") and t:GetScript("OnClick") then node = t; break end
    pad(win(), "PADDDOWN")
  end
  check(node, "the D-pad reaches a tree node")
  win():Hide()
  MOCK.gamepadUI, MOCK.gamepad = nil, nil
  LevelingCodexCharDB.talentPath = nil
end

-- The custom path editor: start from a path, undo, clear (two clicks), place points by clicking the
-- tree, the game's rules refusing a point with the reason.
function S.talentCustom()
  if not D() or MOCK.class ~= "WARRIOR" then return end
  local function text() return MOCK.textUnder(win()) end
  local function has(label) return findButton(win(), function(l) return l == label end) ~= nil end
  openAt(60, "Talents")
  click(win(), "Path: Custom")
  check(LevelingCodexCharDB.talentPath == "custom", "the Custom card chooses Custom")
  check(text():find("Points placed: 0 of 51 - next point is level 10", 1, true), "an empty custom path counts 0 of 51")
  check(has("Start from: Arms") and has("Start from: Protection") and has("Start empty"), "start from a path or empty")
  check(not has("Start from: My current talents"), "no current talents to copy here (nothing readable)")
  click(win(), "Start from: Arms")
  check(text():find("Points placed: 51 of 51", 1, true), "Arms copied in full")
  check(not has("Start from: Arms"), "the start row goes once the path has points")
  click(win(), "Undo")
  check(text():find("Points placed: 50 of 51 - next point is level 60", 1, true), "undo takes the last point back")
  check(text():find("Lv 59", 1, true), "the last point placed is marked with its level")
  check(has("Done"), "starting from a path opens the editor")
  iconsTitled("Mortal Strike")[1]:Click()
  check(text():find("Points placed: 50 of 51", 1, true), "a refused point changes nothing")
  check(text():find("Can't place it: Already taken", 1, true), "the editor says why a point was refused")
  click(win(), "Clear")
  check(text():find("Points placed: 50 of 51", 1, true), "one click on Clear only asks")
  click(win(), "Clear")
  check(text():find("Points placed: 0 of 51 - next point is level 10", 1, true), "a second click clears")
  iconsTitled("Improved Rend")[1]:Click()
  check(text():find("Points placed: 1 of 51 - next point is level 11", 1, true), "clicking a talent places the next point")
  check(text():find("Lv 10", 1, true), "the point just placed is marked")
  check(iconsTitled("Mortal Strike")[1].tipText:find("^Needs 30 points in Arms"), "a closed talent's tooltip says why")
  click(win(), "Done")
  check(has("Edit path"), "Done closes the editor")
  check(MOCK.ns.talentAt(10).name == "Improved Rend", "the custom point is level 10's talent")
  win():Hide()
  LevelingCodexCharDB.talentPath, LevelingCodexCharDB.customTalents = nil, nil
end

function S.talentPresets()
  LevelingCodexCharDB = { talentPath = "custom", customTalents = { "Improved Rend" } }
  S.login()
  openAt(60, "Talents")
  local function save(name)
    click(win(), "Save preset")
    LevelingCodexCopy.edit:SetText(name)
    click(LevelingCodexCopy, "Save preset")
  end
  save("Leveling")
  click(win(), "Undo")
  click(win(), "Start from: Protection")
  save("Tank")
  click(win(), "Load preset: Leveling")
  check(#MOCK.ns.customPoints() == 1, "the migrated custom path can be saved and loaded")
  click(win(), "Undo")
  click(win(), "Load preset: Tank")
  check(#MOCK.ns.customPoints() == 51, "a second build is saved separately")
  click(win(), "Load preset: Leveling")
  check(#MOCK.ns.customPoints() == 1, "edits to a loaded path leave the saved preset intact")
  click(win(), "Delete preset: Tank")
  click(win(), "Confirm delete: Tank")
  check(not findButton(win(), function(label) return label == "Load preset: Tank" end)
    and #MOCK.ns.customPoints() == 1, "deleting a preset leaves the active path alone")
end

-- Share codes: copy one out, paste one back (a bad one says why and changes nothing).
function S.talentCode()
  if not D() or MOCK.class ~= "WARRIOR" then return end
  local function text() return MOCK.textUnder(win()) end
  openAt(60, "Talents")
  click(win(), "Path: Custom")
  click(win(), "Start from: Fury")
  click(win(), "Share code")
  local copy = _G.LevelingCodexCopy
  check(copy and copy:IsShown() and copy.edit:GetText():find("^LC1%-WARRIOR%-"), "Share code shows the code")
  local code = copy.edit:GetText()
  copy:Hide()
  click(win(), "Clear"); click(win(), "Clear")
  check(text():find("Points placed: 0 of 51", 1, true), "cleared")
  click(win(), "Paste code")
  check(copy:IsShown() and copy.edit:GetText() == "", "Paste code opens an empty box")
  copy.edit:SetText("nonsense")
  click(copy, "Use this code")
  check(copy:IsShown() and copy.count:GetText() == "Not a Talent Codex code", "a bad code says why")
  check((copy.count:GetWidth() or 0) > 0 and copy.count:GetWidth() <= 210, "the reason wraps clear of the buttons")
  check(text():find("Points placed: 0 of 51", 1, true), "a bad code changes nothing")
  copy.edit:SetText(code)
  click(copy, "Use this code")
  check(not copy:IsShown(), "a good code closes the box")
  check(text():find("Points placed: 51 of 51", 1, true), "the code brings the path back")
  win():Hide()
  LevelingCodexCharDB.talentPath, LevelingCodexCharDB.customTalents = nil, nil
end

-- A saved path comes back next session (the persisted run saves "fury": Warrior has it, Mage doesn't).
function S.talentPathSaved()
  if not D() then return end
  local key, how = MOCK.ns.talentPathKey()
  local want = MOCK.class == "WARRIOR" and "fury" or "guide"
  check(key == want, "the saved path comes back: " .. tostring(key))
  check(how == (MOCK.class == "WARRIOR" and "saved" or "default"), "how it was picked: " .. tostring(how))
  openAt(MOCK.level, "Talents")
  local chosen
  for _, b in ipairs(MOCK.buttons(win())) do
    if b.codexLabel and b.codexLabel:find("^Path: ") and (b.tipText or ""):find("You follow this path.", 1, true) then
      chosen = b.codexLabel
    end
  end
  check(chosen == (MOCK.class == "WARRIOR" and "Path: Fury" or "Path: " .. MOCK.ns.talentPaths()[1].spec),
    "the chosen card: " .. tostring(chosen))
  win():Hide()
end

-- Before login in a lost-SavedVariables run: the talents of the class's first spec path's first 15
-- points are spent (the run starts at 25).
function S.talentSeed()
  local paths = (MOCK.ns.TALENT_PATHS or {})[MOCK.class]
  if paths and paths[2] then seedTraitRanks(paths[2].plan, 15) end
end

-- SavedVariables didn't load: the path your spent talents follow is picked (and not saved).
function S.talentPathLost()
  local paths = (MOCK.ns.TALENT_PATHS or {})[MOCK.class]
  if not D() or not paths or not paths[2] then return end
  local key, how = MOCK.ns.talentPathKey()
  check(key == paths[2].key and how == "matched", "spent talents pick " .. paths[2].key .. ", got " .. tostring(key) .. " " .. tostring(how))
  openAt(MOCK.level, "Talents")
  check(MOCK.textUnder(win()):find("Picked from the talents you have spent. Choose one to keep it.", 1, true), "the tab says why")
  check(LevelingCodexCharDB.talentPath == nil, "a matched path isn't saved")
  click(win(), "Path: " .. paths[2].spec)
  check(LevelingCodexCharDB.talentPath == paths[2].key, "choosing it keeps it")
  check(not MOCK.textUnder(win()):find("Picked from the talents", 1, true), "no note once chosen")
  win():Hide()
end

-- A saved path your spent talents don't follow (Michael, 2026-12-04: a Protection warrior on a saved Arms-like
-- path got Mortal Strike in Fight and on the trainer): a chat line and a card; clicking it switches the path.
function S.talentPathMismatch()
  if not D() or MOCK.class ~= "WARRIOR" then return end
  local ns = MOCK.ns
  if not ns.traitRanks then return end
  ns.setTalentPath("arms")
  seedTraitRanks(D().plan, 30)
  if toast() then MOCK.fire(toast(), "OnMouseUp", "RightButton"); MOCK.advance(1.5) end
  MOCK.chat = {}
  MOCK.event("TRAIT_CONFIG_UPDATED", 1)
  MOCK.advance(4)
  check(ns.traitRanks(), "the spent talents read")
  local best, mine = ns.talentPathMismatch()
  check(best and best.key == "guide" and mine and mine.key == "arms", "the talents follow the guide, the macros Arms: " ..
    tostring(best and best.key) .. " / " .. tostring(mine and mine.key))
  check(chatHas("your talents follow the Protection path, but the Codex is set to Arms"), "chat says so")
  check(toast() and toast():IsShown() and MOCK.textUnder(toast()):find("YOUR TALENTS FOLLOW PROTECTION", 1, true), "the card says so")
  MOCK.fire(toast(), "OnMouseUp", "LeftButton")
  MOCK.advance(1)
  check(LevelingCodexCharDB.talentPath == "guide", "clicking the card switches the path: " .. tostring(LevelingCodexCharDB.talentPath))
  check(ns.talentPathMismatch() == nil, "no mismatch once switched")
  for _, m in ipairs(ns.macrosFor(45)) do
    check(not (m.body or ""):find("Mortal Strike", 1, true), "no Mortal Strike in the Protection macros: " .. m.name)
  end
  MOCK.advance(10)
  MOCK.traitNodes = nil
end

-- The chosen path drives every talent display: chat, banner, This Level, the minimap tooltip and the
-- trace in the talent window; a custom path's unplanned point says to plan it.
function S.talentPathFollow()
  if not D() or MOCK.class ~= "WARRIOR" then return end
  local ns = MOCK.ns
  ns.setTalentPath("arms")
  local function levelUp(level)
    MOCK.chat = {}
    MOCK.level = level
    MOCK.event("PLAYER_LEVEL_UP", level, 10, 0, 0, 0, 0, 0)
    MOCK.advance(4.5)
  end
  levelUp(40)
  check(chatHas("Mortal Strike 1/1"), "chat names the Arms point at 40")
  check(MOCK.textUnder(toast()):find("Mortal Strike  1/1", 1, true), "banner names the Arms point at 40")
  MOCK.advance(10)
  openAt(40, "This Level")
  check(MOCK.textUnder(win()):find("Mortal Strike", 1, true), "This Level shows the Arms point")
  win():Hide()
  local mini = _G.LevelingCodexMinimapButton
  MOCK.fire(mini, "OnEnter")
  check((GameTooltip._lines[2] or ""):find("^Arms"), "minimap tooltip names the path: " .. tostring(GameTooltip._lines[2]))
  check(table.concat(GameTooltip._lines, " "):find("Mortal Strike", 1, true), "minimap tooltip: the talent now")
  MOCK.fire(mini, "OnLeave")
  MOCK.unspent = 1
  ToggleTalentFrame()
  MOCK.advance(0.8)
  local trace = _G.LevelingCodexTalentTrace
  local _, on = trace:GetPoint(1)
  check(trace:IsShown() and on == talent.byName["Mortal Strike"], "the trace is on Mortal Strike")
  ToggleTalentFrame()
  MOCK.advance(0.8)
  -- a custom path that stops at 49
  ns.customFrom("arms")
  for _ = 1, 11 do ns.customUndo() end
  ns.setTalentPath("custom")
  levelUp(50)
  check(chatHas("plan it in .-/codex talents.- %(your custom path has none for this level%)"), "chat: plan the point")
  check(MOCK.textUnder(toast()):find("Plan it in /codex talents", 1, true), "banner: plan the point")
  MOCK.advance(10)
  openAt(50, "This Level")
  check(MOCK.textUnder(win()):find("Your custom path has no point for level 50 yet. Plan it on the Talents tab.", 1, true),
    "This Level: plan the point")
  win():Hide()
  ToggleTalentFrame()
  MOCK.advance(0.8)
  local hint = _G.LevelingCodexTalentHint
  check(hint:IsShown() and hint.name:GetText() == "No point planned", "hint card: no point planned")
  check(hint.next:GetText() == "Plan it in /codex talents.", "hint card: plan it")
  check(not trace:IsShown(), "nothing traced without a planned point")
  ToggleTalentFrame()
  MOCK.advance(0.8)
  MOCK.unspent = nil
  slash("debug")
  check(chatHas("talent path: custom %(saved%), custom points: 40"), "debug names the path")
  LevelingCodexCharDB.talentPath, LevelingCodexCharDB.customTalents = nil, nil
end

-- The trainer list and the Macros tab under another spec's path.
function S.talentTrainerPath()
  if not D() or MOCK.class ~= "WARRIOR" then return end
  MOCK.ns.setTalentPath("arms")
  openAt(48, "Trainer")
  local text = MOCK.textUnder(win())
  check(text:find("Mortal Strike (Rank 2)", 1, true), "Arms trains Mortal Strike (Rank 2)")
  check(not text:find("Shield Slam (Rank 2)", 1, true), "no Shield Slam ranks for Arms")
  click(win(), "Macros")
  check(MOCK.textUnder(win()):find("Built for the Arms path.", 1, true), "the Macros tab names the path")
  MOCK.ns.setTalentPath("guide")
  click(win(), "Trainer")
  check(MOCK.textUnder(win()):find("Shield Slam (Rank 2)", 1, true), "the guide path trains Shield Slam")
  click(win(), "Macros")
  check(not MOCK.textUnder(win()):find("These macros are built for", 1, true), "no note on the guide path")
  win():Hide()
  LevelingCodexCharDB.talentPath = nil
end

-- The Trainer tab reads your spellbook: a reached visit whose spells you haven't learned says TO TRAIN,
-- one you trained says TRAINED, and without a spellbook a reached visit only says REACHED.
function S.trainerKnown()
  if not D() then return end
  local ns = MOCK.ns
  local book, owedName = {}, nil
  for _, t in ipairs(ns.trainVisits()) do
    if t.level <= 20 then
      for _, sp in ipairs(t.spells) do
        local name, rank = ns.plain(sp):match("^(.-)%s*%(Rank (%d+)%)%s*$")
        name = name or ns.plain(sp)
        if not owedName and t.level >= 12 then owedName = name
        else book[#book + 1] = { name, rank and ("Rank " .. rank) or "" } end
      end
    end
  end
  if not owedName then return end
  -- keep the owed spell out entirely (a lower rank of it would still count as not learned)
  local kept = {}
  for _, b in ipairs(book) do if b[1] ~= owedName then kept[#kept + 1] = b end end
  MOCK.spellBook = kept
  openAt(20, "Trainer")
  local text = MOCK.textUnder(win())
  if GetNumSpellTabs then -- the minimal client has no spellbook
    check(text:find("TO TRAIN", 1, true), "an unlearned spell shows TO TRAIN")
    check(text:find("TRAINED", 1, true), "learned visits show TRAINED")
  end
  MOCK.spellBook = nil
  click(win(), "This Level")
  click(win(), "Trainer")
  text = MOCK.textUnder(win())
  check(text:find("REACHED", 1, true), "without a spellbook a reached visit says REACHED")
  check(not text:find("TO TRAIN", 1, true), "without a spellbook nothing is owed")
  win():Hide()
end

-- Every spec path has its own macro set (PathMacros.lua): choosing the path gives its macros at every
-- level (Set up macros makes exactly that set's versions, the Macros tab names the path), switching path
-- moves the macros the Codex made to the new path's versions in place, and a custom path takes the set
-- of the path that shares the most points with it.
function S.pathMacros()
  if not D() then return end
  local ns = MOCK.ns
  local sets = (ns.PATH_MACROS or {})[MOCK.class] or {}
  local specPaths = 0
  for _, p in ipairs(ns.talentPaths()) do
    if not p.guide and not p.custom then
      specPaths = specPaths + 1
      local set = sets[p.key]
      check(set, p.key .. " has its own macros")
      if set then
        ns.setTalentPath(p.key)
        check(ns.pathMacros() == ns.withCommonMacros(set), p.key .. ": the macros follow the path")
        MOCK.macros, MOCK.chat = {}, {}
        local levels = { 60 }
        for _, m in ipairs(set) do levels[#levels + 1] = m.lo end
        for _, level in ipairs(levels) do
          MOCK.level = level
          slash("macros")
          for _, m in ipairs(set) do
            if level >= m.lo and level <= m.hi then
              check(installedMacroBody(m.name) == (m.smart and ns.smartBody(m.smart) or m.body), p.key .. " " .. m.name .. " at " .. level)
            end
          end
        end
        check(not chatHas("couldn't make"), p.key .. ": every macro fits the character slots")
        openAt(40, "Macros")
        check(MOCK.textUnder(win()):find("Built for the " .. p.spec .. " path.", 1, true), p.key .. ": the Macros tab names the path")
        for _, m in ipairs(ns.macrosFor(40)) do
          check(#iconsTitled(m.name) > 0, p.key .. ": " .. m.name .. " shows on the Macros tab")
        end
        win():Hide()
      end
    end
  end
  check(specPaths > 0, "the class has spec paths")
  -- switching path: a macro the Codex made under a name both sets use takes the new path's body
  MOCK.macros, MOCK.chat = {}, {}
  MOCK.level = 60
  ns.setTalentPath("guide")
  slash("macros")
  local moved
  for _, p in ipairs(ns.talentPaths()) do
    local set = sets[p.key]
    if set and not moved then
      for _, m in ipairs(set) do
        if not m.smart and 60 >= m.lo and 60 <= m.hi and installedMacroBody(m.name) and installedMacroBody(m.name) ~= m.body then
          moved = { p = p, m = m }
          break
        end
      end
    end
  end
  if moved then
    MOCK.chat = {}
    ns.setTalentPath(moved.p.key)
    check(installedMacroBody(moved.m.name) == moved.m.body, moved.m.name .. " switches to the " .. moved.p.key .. " version")
    check(chatHas("your macros now follow the " .. moved.p.spec .. " path"), "chat says the macros follow the new path")
    -- recognising a body needs GetMacroInfo, which the minimal client lacks (it goes by charDB.made there)
    if not MOCK.minimal then check(ns.countOurMacros() > 0, "macros made on another path still count as the Codex's") end
  end
  -- a custom path gets the set of the path closest to its points
  for _, p in ipairs(ns.talentPaths()) do
    if sets[p.key] then
      ns.setTalentPath("custom")
      ns.customFrom(p.key)
      local mp = ns.macroPath()
      check(mp and mp.key == p.key, "a custom path started from " .. p.key .. " uses its macros")
      openAt(30, "Macros")
      check(MOCK.textUnder(win()):find("Your custom path uses the " .. p.spec .. " macros", 1, true), "the Macros tab says which set")
      win():Hide()
      break
    end
  end
  ns.customClear()
  check(ns.macroPath() and ns.macroPath().guide, "an empty custom path uses the guide's macros")
  LevelingCodexCharDB.talentPath, LevelingCodexCharDB.customTalents = nil, nil
  ns.talentVersion = ns.talentVersion + 1
  MOCK.macros = {}
end

-- A macro an older Codex made (a body it no longer ships, PathMacros.lua's OLD_MACRO_BODIES) is still the
-- Codex's own without saved variables: the next level-up moves it to the current version.
function S.oldMacroBodies()
  if not D() or MOCK.minimal then return end
  local ns = MOCK.ns
  local old = (ns.OLD_MACRO_BODIES or {})[MOCK.class]
  if not old then return end
  local names = {}
  for name in pairs(old) do names[#names + 1] = name end
  table.sort(names)
  local tried = 0
  for _, name in ipairs(names) do
    local want
    for _, m in ipairs(ns.pathMacros()) do
      if m.name == name and m.lo > 1 and not want then want = m end
    end
    if want then
      MOCK.macros = { { name = name, icon = 134400, body = old[name][1], perChar = true } }
      LevelingCodexCharDB.made = {}
      MOCK.level = want.lo
      MOCK.event("PLAYER_LEVEL_UP", want.lo)
      MOCK.advance(1.5)
      check(MOCK.macros[1].body == want.body, name .. ": an old Codex body is updated at level " .. want.lo)
      tried = tried + 1
      MOCK.advance(10)
    end
    if tried >= 3 then break end
  end
  MOCK.macros = {}
end

-- Smart macros (PathMacros.lua's COMMON_MACROS): Potion and Eat & drink (Eat for rage and energy users) name the
-- best consumables in your bags for your level, follow the bags out of combat only, stay the Codex's without saved
-- variables, and never touch a macro of yours under the same name. /codex macros tidy deletes Codex macros your
-- path no longer uses, and only those.
function S.smartMacros()
  if not D() then return end
  local ns = MOCK.ns
  local mana = MOCK.class ~= "WARRIOR" and MOCK.class ~= "ROGUE"
  local eat = mana and "Eat & drink" or "Eat"
  MOCK.macros, MOCK.chat = {}, {}
  LevelingCodexCharDB.made = {}
  MOCK.level = 20
  MOCK.bagItems = {
    { id = 5509, name = "Healthstone", level = 1, count = 1 },
    { id = 858, name = "Lesser Healing Potion", level = 3, count = 2 },
    { id = 929, name = "Healing Potion", level = 12, count = 3 },
    { id = 3385, name = "Lesser Mana Potion", level = 14, count = 2 },
    { id = 4541, name = "Freshly Baked Bread", level = 5, count = 10, spell = "Food" },
    { id = 1179, name = "Ice Cold Milk", level = 5, count = 10, spell = "Drink" },
    { id = 1205, name = "Melon Juice", level = 15, count = 10, spell = "Drink" },
    { id = 8077, name = "Conjured Mineral Water", level = 35, count = 10, spell = "Drink" },
    { id = 1251, name = "Linen Bandage", level = 0, count = 5 },
    { id = 2672, name = "Stringy Wolf Meat", level = 0, itemLevel = 10, count = 4 },
    { id = 4593, name = "Bristle Whisker Catfish", level = 15, itemLevel = 25, count = 3, spell = "Food" },
  }
  MOCK.petDiet = { "Meat" }
  slash("macros")
  local potion = installedMacroBody("Potion")
  if MOCK.minimal then
    -- no bag API: the stand-ins, still made and still the Codex's
    check(potion == "#showtooltip\n/use item:118", "Potion: a stand-in without the bag API")
    check(installedMacroBody(eat), eat .. ": made without the bag API")
    MOCK.bagItems, MOCK.macros = {}, {}
    return
  end
  check(potion == "#showtooltip\n/use item:5509\n/use item:929", "Potion: the healthstone, then the best potion (" .. tostring(potion) .. ")")
  local want = mana and ("#showtooltip\n" .. (MOCK.class == "DRUID" and "/cancelform [nocombat]\n" or "") ..
    "/use [combat] item:3385\n/use [nocombat] item:4593\n/use [nocombat] item:1205")
    or "#showtooltip\n/use [combat,@player] item:1251\n/use [nocombat] item:4593"
  check(installedMacroBody(eat) == want, eat .. ": food and the best water you can drink at 20 (" .. tostring(installedMacroBody(eat)) .. ")")
  check(not installedMacroBody(mana and "Eat" or "Eat & drink"), "only the version for this class")
  if MOCK.class == "HUNTER" then
    -- Feed pet: the best food in your bags your pet's diet allows (raw meat counts), no editing needed
    check(installedMacroBody("Feed pet") == "#showtooltip Feed Pet\n/cast Feed Pet\n/use item:2672",
      "Feed pet: the meat a meat-eater eats (" .. tostring(installedMacroBody("Feed pet")) .. ")")
    MOCK.petDiet = { "Fish", "Meat" }
    MOCK.event("BAG_UPDATE_DELAYED")
    MOCK.advance(2)
    check(installedMacroBody("Feed pet") == "#showtooltip Feed Pet\n/cast Feed Pet\n/use item:4593",
      "Feed pet: the better fish once the pet eats fish")
  end
  MOCK.petDiet = nil
  -- better water arrives: rewritten after the bag change, out of combat only
  MOCK.level = 35
  MOCK.combat = true
  MOCK.event("BAG_UPDATE_DELAYED")
  MOCK.advance(2)
  check(installedMacroBody(eat) == want, eat .. ": not edited in combat")
  MOCK.combat = false
  MOCK.event("PLAYER_REGEN_ENABLED")
  MOCK.advance(2)
  if mana then
    check((installedMacroBody(eat) or ""):find("item:8077", 1, true), eat .. ": conjured water once you can drink it")
  end
  -- empty bags: a stand-in the macro still owns
  MOCK.bagItems = {}
  MOCK.event("BAG_UPDATE_DELAYED")
  MOCK.advance(2)
  check(installedMacroBody("Potion") == "#showtooltip\n/use item:118", "Potion: a stand-in with empty bags")
  if not MOCK.minimal then
    -- no saved variables: the body alone says it is the Codex's
    LevelingCodexCharDB.made = {}
    MOCK.bagItems = { { id = 929, name = "Healing Potion", level = 12, count = 1 } }
    MOCK.event("BAG_UPDATE_DELAYED")
    MOCK.advance(2)
    check(installedMacroBody("Potion") == "#showtooltip\n/use item:929", "Potion: followed without saved variables")
    -- your own macro named Potion stays yours
    MOCK.macros[GetMacroIndexByName("Potion")].body = "/say my potion"
    LevelingCodexCharDB.made = {}
    MOCK.event("BAG_UPDATE_DELAYED")
    MOCK.advance(2)
    check(installedMacroBody("Potion") == "/say my potion", "a macro of yours named Potion is never rewritten")
    -- tidy: a Codex macro of a set your path doesn't use goes, one you edited stays
    local keep = {}
    for _, m in ipairs(ns.pathMacros()) do keep[m.name] = true end
    local stray
    for _, set in ipairs(ns.classMacroSets()) do
      for _, m in ipairs(set) do
        if not keep[m.name] and not stray and not m.smart then stray = m end
      end
    end
    if not stray then
      local paths = ns.talentPaths()
      for _, p in ipairs(paths) do
        if not p.guide and not p.custom and not stray then
          ns.setTalentPath(p.key)
          keep = {}
          for _, m in ipairs(ns.pathMacros()) do keep[m.name] = true end
          for _, m in ipairs(D().macros) do
            if not keep[m.name] and not stray then stray = m end
          end
          if not stray then LevelingCodexCharDB.talentPath = nil; ns.talentVersion = ns.talentVersion + 1 end
        end
      end
    end
    if stray then
      MOCK.chat = {}
      MOCK.macros[#MOCK.macros + 1] = { name = stray.name, icon = 134400, body = stray.body, perChar = true }
      MOCK.macros[#MOCK.macros + 1] = { name = "Mine", icon = 134400, body = "/say mine", perChar = true }
      slash("macros")
      check(chatHas("/codex macros tidy"), "setup names the old macros and how to tidy them")
      slash("macros tidy")
      check(GetMacroIndexByName(stray.name) == 0, stray.name .. ": an old Codex macro is deleted")
      check(GetMacroIndexByName("Mine") > 0 and installedMacroBody("Potion") == "/say my potion", "your own macros stay")
      check(chatHas("deleted 1 old Codex macro"), "chat says what was deleted")
      MOCK.chat = {}
      slash("macros tidy")
      check(chatHas("no old Codex macros"), "a second tidy finds nothing")
    end
    LevelingCodexCharDB.talentPath = nil
    ns.talentVersion = ns.talentVersion + 1
  end
  MOCK.bagItems, MOCK.macros = {}, {}
end

-- Macros tab: each macro on its controller button and its key, drawn as glyphs and keycaps.
function S.macroMockups()
  if not D() then return end
  for _, pad in ipairs({ "PlayStation", "Xbox", "Switch" }) do
    openAt(30, "Settings")
    click(win(), pad)
    click(win(), "Macros")
    for _, m in ipairs(D().macros) do
      if 30 >= m.lo and 30 <= m.hi then
        local n = #iconsTitled(m.name)
        local want = 1 + (m.pad ~= "" and 1 or 0) + (m.kb ~= "" and 1 or 0)
        check(n >= want, m.name .. " appears on the controller, the key bar and its card (" .. n .. "/" .. want .. ")")
      end
    end
    local text = MOCK.textUnder(win())
    check(text:find("ON YOUR CONTROLLER", 1, true) and text:find("ON YOUR KEYBOARD", 1, true), "both mock-ups drawn")
    if pad == "PlayStation" and not MOCK.minimal then
      -- shapes are drawn with turned strokes, not as text
      local turned = 0
      local function walk(f)
        for _, r in ipairs(f._regions) do if r._shown and r._rot and r._rot ~= 0 then turned = turned + 1 end end
        for _, c in ipairs(f._children) do if c._shown then walk(c) end end
      end
      walk(win())
      check(turned > 0, "PlayStation shapes drawn")
    end
  end
  openAt(30, "Settings"); click(win(), "Xbox")
  win():Hide()
end

-- The banner never sits on top of the game's own level-up display.
function S.bannerBuiltIn()
  if not D() then return end
  LevelingCodexDB.toastPos = nil
  if MOCK.ns.builtInSpotY == nil then
    -- game display never seen: the usual level-up spot near the top
    MOCK.ns.showToast(25, true, true)
    local _, _, _, _, dy = toast():GetPoint(1)
    check(dy == -190, "banner defaults to the game's usual level-up spot (y " .. tostring(dy) .. ")")
    toast():Hide()
  end
  local builtin = _G.EventToastManagerFrame or CreateFrame("Frame", "EventToastManagerFrame", UIParent)
  builtin._top = 1080 - 180 -- the game's display: its top 180 below the top of the screen
  builtin:Show()
  MOCK.level = 25
  MOCK.event("PLAYER_LEVEL_UP", 25)
  MOCK.advance(3)
  check(not (toast() and toast():IsShown()), "banner waits while the game's level-up display is up")
  builtin:Hide()
  MOCK.advance(1)
  check(toast():IsShown(), "banner shows once the game's display is gone")
  local _, _, _, x, y = toast():GetPoint(1)
  check(y == -180, "banner takes the game's display's spot (y " .. tostring(y) .. ")")
  -- a bigger banner still starts at that spot (offsets are in its scaled units)
  LevelingCodexDB.toastScale = 1.5
  MOCK.ns.placeToast()
  _, _, _, x, y = toast():GetPoint(1)
  check(y == -120, "scaled banner starts at the same spot (y " .. tostring(y) .. ")")
  LevelingCodexDB.toastScale = 1
  -- where you dragged it wins
  LevelingCodexDB.toastPos = { "TOP", "TOP", 40, -400 }
  MOCK.ns.placeToast()
  _, _, _, x, y = toast():GetPoint(1)
  check(x == 40 and y == -400, "a banner you moved stays where you put it")
  LevelingCodexDB.toastPos = nil
  MOCK.ns.placeToast()
  -- a game display that never goes away doesn't swallow the banner
  MOCK.advance(12)
  builtin:Show()
  MOCK.event("PLAYER_LEVEL_UP", 26)
  MOCK.advance(10)
  check(toast():IsShown(), "banner shows after 8 s even if the game's display stays up")
  builtin:Hide()
  MOCK.advance(12)
end

-- A level-up display under a name we don't know is found and waited for, then remembered.
function S.bannerFindsDisplay()
  if not D() or MOCK.minimal then return end
  local f = _G.ForeverLevelUpBanner or CreateFrame("Frame", "ForeverLevelUpBanner", UIParent)
  f:Show()
  MOCK.level = 33
  MOCK.event("PLAYER_LEVEL_UP", 33)
  MOCK.advance(5)
  check(not toast():IsShown(), "banner waits for the game's display it found")
  check(MOCK.ns.builtInLevelUp == "ForeverLevelUpBanner", "remembers the game's display (" .. tostring(MOCK.ns.builtInLevelUp) .. ")")
  f:Hide()
  MOCK.advance(1)
  check(toast():IsShown() and toast().title:GetText() == "New at Level 33", "unlocks shown right after it")
  MOCK.advance(12)
end

-- Keycaps have a light face (dark legends on a dark cap were unreadable in game).
function S.keycapsLight()
  if not D() then return end
  openAt(30, "This Level")
  local light = 0
  local function walk(f)
    for _, r in ipairs(f._regions) do
      local c = r._shown and r._tex == "color" and r._color
      if c and c[1] > 0.8 and c[2] > 0.8 and c[3] > 0.7 and r._w > 18 then light = light + 1 end
    end
    for _, c in ipairs(f._children) do if c._shown then walk(c) end end
  end
  walk(win())
  local keyed = 0
  for _, m in ipairs(D().macros) do if 30 >= m.lo and 30 <= m.hi and m.kb ~= "" then keyed = keyed + 1 end end
  check(light >= keyed, "a light keycap face per key (" .. light .. " for " .. keyed .. " keys)")
  win():Hide()
end

-- The card above the talent window stays on screen: a window near the top gets it underneath.
function S.talentHintOnScreen()
  if not D() or not talent.root then return end
  MOCK.level = 30
  for _, case in ipairs({ { 600, 150, "above" }, { 1075, 200, "below" }, { 1075, 30, "inside" } }) do
    talent.root._top, talent.root._bottom = case[1], case[2]
    talent.root:Show()
    MOCK.advance(0.6)
    local hint = _G.LevelingCodexTalentHint
    check(hint:IsShown() and hint.where == case[3], "card goes " .. case[3] .. " (got " .. tostring(hint.where) .. ")")
    local p, rel, rp = hint:GetPoint(1)
    check(rel == talent.root, "card still anchored to the talent window")
    talent.root:Hide()
    MOCK.advance(0.3)
  end
  -- a bar hanging under the window (Forever's controller hints): the card goes below the bar
  if EnumerateFrames then
    local bar = CreateFrame("Frame", nil, UIParent); bar:SetSize(600, 62)
    bar._top, bar._bottom = 202, 140
    talent.root._top, talent.root._bottom = 1075, 200
    talent.root:Show()
    MOCK.advance(0.6)
    local hint = _G.LevelingCodexTalentHint
    local _, rel, _, _, y = hint:GetPoint(1)
    check(hint.where == "below" and rel == talent.root and y and y <= -66,
      "talent card below the bar (" .. tostring(hint.where) .. ", offset " .. tostring(y) .. ")")
    talent.root:Hide()
    bar:Hide()
    MOCK.advance(0.3)
  end
  talent.root._top, talent.root._bottom = nil, nil
end

-- The trace takes the theme's colour, not the node's own green or yellow.
function S.talentTraceThemed()
  if not D() or not talent.root or MOCK.minimal or talent.mode ~= "name" then return end
  MOCK.level = 30
  talent.root:Show()
  MOCK.advance(0.6)
  local t = _G.LevelingCodexTalentTrace
  check(t.copied and t.shapeLine._desat and t.shapeGlow._desat, "copied border art is greyed out before the theme tint")
  talent.root:Hide()
  MOCK.advance(0.3)
end

-- Controller panels follow the controller: L2 set on the left, R2 set on the right.
function S.controllerSides()
  if not D() then return end
  for level = 1, 60 do
    MOCK.level = level
    openAt(level, "Macros")
    local g = MOCK.ns.controllerLayout
    if g and g.L and g.R then
      check(g.L.px < g.R.px, "L2 set left of R2 set at level " .. level)
    end
    if g and g["L+R"] and (g.L or g.R) then
      local side = g.L or g.R
      check(g["L+R"].px > 14, "L2 + R2 set centred under the sides at level " .. level)
    end
  end
  win():Hide()
end

-- Tabs: the hover glow never lights the selected tab.
function S.tabGlow()
  if not D() then return end
  openAt(20, "Tips")
  for _, b in ipairs(MOCK.buttons(win())) do
    if b.glow then
      local selected = labelOf(b) == "Leveling"
      check(b.glow:IsShown() == not selected, "hover glow " .. (selected and "off" or "on") .. " for " .. labelOf(b))
    end
  end
  win():Hide()
end

-- The talent window is already open when we log in.
function S.talentBeforeLogin()
  if not (D() and talent.root) then return end
  MOCK.level = 30
  talent.root:Show()
  MOCK.event("ADDON_LOADED", "Blizzard_PlayerSpells")
end
function S.talentBeforeLoginCheck()
  if not D() then return end
  MOCK.advance(1)
  traceCheck(30, not MOCK.minimal)
  ToggleTalentFrame()
  MOCK.advance(0.5)
end

----------------------------------------------------------------------------
-- Professions (ProfessionData.lua): skills, the Professions tab, skill-up cards, the crafting window
----------------------------------------------------------------------------

-- skills:BS;97;150,MI;140;225:professions[:Horde[:Skyborne]]  (the step parser splits on ":")
-- api "skilllines": the client only has the classic skill list (no GetProfessions).
function S.skills(list, api, faction, race)
  MOCK.skillAPI = api or "professions"
  if MOCK.skillAPI ~= "professions" then GetProfessions, GetProfessionInfo = nil, nil end
  MOCK.faction, MOCK.race = faction, race
  local names = { BS = "Blacksmithing", MI = "Mining", HE = "Herbalism", TA = "Tailoring", EN = "Enchanting",
    SK = "Skinning", LW = "Leatherworking", AL = "Alchemy", EG = "Engineering", FA = "First Aid",
    CO = "Cooking", FI = "Fishing" }
  for part in (list or ""):gmatch("[^,]+") do
    local k, r, m = part:match("(%a+);(%d+);(%d+)")
    MOCK.setSkill(names[k], tonumber(r), tonumber(m))
  end
end

-- /codex debug reports each profession's skill and step.
function S.profDebug()
  if not D() then return end
  MOCK.chat = {}
  slash("debug")
  check(chatHas("profession: Blacksmithing 97/150, step 95%-100 Rough Bronze Leggings, about 3 more"), "BS step in debug")
  check(chatHas("profession: Mining 140/225, step 125%-175"), "Mining step in debug")
  local via = (GetProfessions and "professions") or "skill lines"
  check(chatHas("profession skills read from: " .. via), "skills read from " .. via)
end

local function profText() return MOCK.textUnder(win()) end
local function profButton(name) return findButton(win(), function(label) return label == name end) end

function S.profNone()
  if not D() then return end
  MOCK.chat = {}
  slash("debug")
  check(chatHas("profession: Blacksmithing not learned") and chatHas("profession: Mining not learned"), "no professions")
  check(chatHas("profession: Tailoring not learned"), "Tailoring not learned in debug")
  check(chatHas("profession: Enchanting not learned"), "Enchanting not learned in debug")
  check(chatHas("profession: Herbalism not learned"), "Herbalism not learned in debug")
  openAt(9, "Professions")
  local content = profText()
  check(content:find("No supported professions learned", 1, true) and content:find("PROFESSION GUIDES", 1, true),
    "nothing learned: the guide picker shows")
  for _, k in ipairs({ "Blacksmithing", "Mining", "Tailoring", "Enchanting", "Herbalism", "Skinning", "Leatherworking",
      "Alchemy", "Engineering", "First Aid", "Cooking", "Fishing" }) do
    check(profButton(k), "a button for every guide: " .. k)
  end
  check(not profButton("All guides"), "no way back needed before a guide is open")
  click(win(), "Enchanting")
  content = profText()
  check(content:find("\nEnchanting\n", 1, true) and content:find("Not learned  |  ", 1, true)
    and content:find("Runed Copper Rod", 1, true), "browsing a guide")
  click(win(), "All guides")
  check(profText():find("PROFESSION GUIDES", 1, true) and profButton("Fishing"), "All guides goes back to the picker")
  win():Hide()
  MOCK.level = 10
  MOCK.event("PLAYER_LEVEL_UP", 10, 10, 0, 0, 0, 0, 0)
  MOCK.advance(4.5)
  local t = toast()
  check(t and t:IsShown() and not MOCK.textUnder(t):find("TRAIN JOURNEYMAN"), "no level-up row for unlearned professions")
end

function S.profLearnedSwitch()
  LevelingCodexDB.noProfCards = true
  MOCK.setSkill("Mining", 30, 75)
  MOCK.advance(1.2)
  openAt(30, "Professions")
  check(profButton("Mining") and not profButton("Blacksmithing"), "one learned guide button")
  MOCK.setSkill("Blacksmithing", 97, 150)
  MOCK.advance(1.2)
  check(profButton("Blacksmithing") and profText():find("Mining 30 / 75"), "new button without switching away from Mining")
  MOCK.removeSkill("Mining")
  MOCK.advance(1.2)
  check(not profButton("Mining") and profText():find("Blacksmithing 97 / 150"), "select learned fallback after unlearning")
  MOCK.setSkill("Mining", 30, 75)
  MOCK.advance(1.2)
  check(profButton("Mining") and profText():find("Blacksmithing 97 / 150"), "relearning doesn't override the current guide")
  for _, b in ipairs(MOCK.buttons(win())) do
    if b.tipTitle and b.tipTitle:find("^100%-112") then b:Click(); break end
  end
  check(profText():find("STEP PREVIEW"), "clicked route preview")
  MOCK.setSkill("Blacksmithing", 98, 150)
  MOCK.advance(1.2)
  MOCK.setSkill("Blacksmithing", 97, 150)
  MOCK.advance(1.2)
  check(profText():find("CURRENT STEP") and not profText():find("STEP PREVIEW"), "rank change clears the preview permanently")
  MOCK.removeSkill("Mining")
  MOCK.removeSkill("Blacksmithing")
  MOCK.advance(1.2)
  check(profText():find("No supported professions learned", 1, true), "switch updates to empty while open")
end

function S.profReaderRecovery()
  MOCK.setSkill("Mining", 30, 75)
  MOCK.setSkill("Blacksmithing", 97, 150)
  openAt(30, "Professions")
  click(win(), "Mining")
  local profs, line = GetProfessions, GetSkillLineInfo
  if profs then GetProfessions = function() error("profession list is loading") end end
  GetSkillLineInfo = function(i)
    if i == 2 then error("Mining row is loading") end
    return line(i)
  end
  MOCK.event("SKILL_LINES_CHANGED")
  MOCK.advance(1.2)
  check(not profButton("Mining") and profText():find("skills are unavailable", 1, true), "partial read reports unavailable")
  check(profText():find("Blacksmithing 97 / 150"), "readable skill stays visible")
  GetProfessions, GetSkillLineInfo = profs, line
  MOCK.event("SKILL_LINES_CHANGED")
  MOCK.advance(1.2)
  check(profText():find("Mining 30 / 75"), "selection returns after the reader recovers")
  if profs then
    GetProfessions = function() return nil, 2 end
    MOCK.skillsCollapsed = true
    MOCK.event("SKILL_LINES_CHANGED")
    check(not profButton("Mining") and profText():find("Blacksmithing 97 / 150"), "complete read with a hole proves absence")
    check(not profText():find("expand Professions", 1, true), "complete read wins over closed fallback")
    GetProfessions, MOCK.skillsCollapsed = profs, false
  end
end

function S.profReaderRecoversAfterOpen()
  MOCK.setSkill("Mining", 30, 75)
  MOCK.advance(1.2)
  local profs, count = GetProfessions, GetNumSkillLines
  if profs then GetProfessions = function() error("profession list is loading") end end
  GetNumSkillLines = function() error("Skills tab is loading") end
  openAt(30, "Professions")
  check(not profButton("Mining") and profText():find("skills are unavailable", 1, true), "unavailable read while opening")
  GetProfessions, GetNumSkillLines = profs, count
  MOCK.event("SKILL_LINES_CHANGED")
  MOCK.advance(1.2)
  check(profButton("Mining") and profText():find("Mining 30 / 75"), "a healthy read refreshes the view opened during failure")
end

function S.profOpenHeadingWithClosedWeapons()
  local count, line = GetNumSkillLines, GetSkillLineInfo
  GetNumSkillLines = function() return count() + 1 end
  GetSkillLineInfo = function(i)
    if i > count() then return "Weapon Skills", true, false end
    return line(i)
  end
  openAt(30, "Professions")
  check(profButton("Mining"), "Mining confirmed with the Professions heading open")
  MOCK.removeSkill("Mining")
  MOCK.advance(1.2)
  check(not profText():find("Mining 30 / 75", 1, true) and profText():find("No supported professions learned", 1, true),
    "an unrelated closed heading cannot hide an unlearned profession")
end

-- Without GetProfessions the classic skill list hides lines under a closed heading: the guide
-- keeps the skill it saw last, and the card still comes when the heading opens again.
function S.profCollapsed()
  if not D() then return end
  MOCK.skillsCollapsed = true
  MOCK.event("SKILL_LINES_CHANGED"); MOCK.advance(1.2)
  openAt(30, "Professions"); click(win(), "Blacksmithing")
  check(profText():find("Blacksmithing 97 / 150"), "closed heading: still the skill seen before")
  check(not profButton("Tailoring"), "closed heading does not add unconfirmed guides")
  win():Hide()
  MOCK.setSkill("Blacksmithing", 100, 150); MOCK.advance(1.2) -- a skill-up the list doesn't show
  MOCK.skillsCollapsed = false
  MOCK.event("SKILL_LINES_CHANGED"); MOCK.advance(1.2)
  local t = toast()
  check(t and t:IsShown() and t.title:GetText() == "Blacksmithing 100", "card when the heading opens again")
end

-- A closed heading from the start (nothing seen yet this session): say so, not "not learned".
function S.skillsClosed() MOCK.skillsCollapsed = true end
function S.profCollapsedCold()
  if not D() then return end
  openAt(30, "Professions")
  check(profText():find("expand Professions", 1, true) and not profButton("Blacksmithing"), "tab: heading closed")
  MOCK.chat = {}
  slash("debug")
  check(chatHas("profession: Blacksmithing not seen"), "debug: not seen")
  MOCK.skillsCollapsed = false
  MOCK.event("SKILL_LINES_CHANGED"); MOCK.advance(1.2)
  check(profButton("Blacksmithing") and profText():find("Blacksmithing 97 / 150"), "heading opened: skill read")
  win():Hide()
end

-- The Professions tab at Blacksmithing 97/150 and Mining 140/225 (set by the skills step).
function S.profTab()
  if not D() then return end
  openAt(30, "Professions")
  click(win(), "Blacksmithing")
  click(win(), "To 300")
  local t = profText()
  check(t:find("Blacksmithing 97 / 150"), "skill header")
  check(t:find("Rough Bronze Leggings") and t:find("About 3 crafts to skill 100"), "now card")
  check(t:find("(skill 95)"), "learn level")
  check(t:find("SHOPPING LIST TO 300"), "shopping list")
  check(t:find("1620 Thorium Bar"), "shopping list counts the 100 Thorium Bars the two Imperial Plate quests take")
  check(t:find("24 Heavy Grinding Stone"), "shopping list counts only the stones the route doesn't make itself")
  for _, b in ipairs(MOCK.buttons(win())) do
    if b.tipTitle and b.tipTitle:find("^100%-112") then b:Click(); break end
  end
  check(profText():find("STEP PREVIEW") and profText():find("make 24 more"), "clicked step shows; the note says how many more stones")
  for _, b in ipairs(MOCK.buttons(win())) do
    if b.tipTitle and b.tipTitle:find("^95%-100") then b:Click(); break end
  end
  check(profText():find("CURRENT STEP") and profText():find("About 3 crafts to skill 100"), "clicking your own step goes back to it")
  check(t:find("LEVELING ROUTE"), "route list")
  check(t:find("TRAIN EXPERT") == nil, "Expert not due at 97")
  click(win(), "Mining")
  t = profText()
  check(t:find("Mining 140 / 225") and t:find("Iron Deposit") and t:find("Arathi Highlands"), "mining header, vein, zones")
  MOCK.staleUnder(win(), "Professions")
  win():Hide()
end

-- The shopping list counts to your cap first (the next cap once you're at it); To 300 counts the
-- whole route, and the choice holds for the session.
function S.profShopScope()
  if not D() then return end
  openAt(30, "Professions")
  click(win(), "Blacksmithing")
  local t = profText()
  check(t:find("SHOPPING LIST TO 150", 1, true), "the list counts to your cap first")
  check(t:find("\n10 Green Dye", 1, true), "a step that crosses the cap counts its crafts to the cap")
  local function shopPart(text)
    local a = text:find("SHOPPING LIST", 1, true)
    local b = a and text:find("CAMP OBJECTS", a, true)
    return a and text:sub(a, b or #text) or ""
  end
  check(not shopPart(t):find("Thorium Bar", 1, true) and not shopPart(t):find("Mithril Bar", 1, true), "nothing past the cap")
  check(findButton(win(), function(l) return l == "To 150 (your cap)" end), "the switch names your cap")
  click(win(), "To 300")
  t = profText()
  check(t:find("SHOPPING LIST TO 300", 1, true) and t:find("1620 Thorium Bar", 1, true) and
    t:find("\n25 Green Dye", 1, true), "To 300 counts the whole route")
  click(win(), "Mining")
  click(win(), "Blacksmithing")
  check(profText():find("SHOPPING LIST TO 300", 1, true), "the choice holds when you come back")
  click(win(), "To 150 (your cap)")
  MOCK.setSkill("Blacksmithing", 150, 150); MOCK.advance(1.2)
  t = profText()
  check(t:find("SHOPPING LIST TO 225", 1, true) and findButton(win(), function(l) return l == "To 225 (next cap)" end),
    "at your cap the list counts to the next one")
  check(shopPart(t):find("Mithril Bar", 1, true) and not shopPart(t):find("Thorium Bar", 1, true), "and stops there")
  MOCK.setSkill("Blacksmithing", 210, 300); MOCK.advance(1.2)
  t = profText()
  check(t:find("SHOPPING LIST TO 300", 1, true) and not findButton(win(), function(l) return l == "To 300" end),
    "with a cap of 300 there's nothing to switch")
  win():Hide()
end

function S.profRouteOverview()
  local ns = MOCK.ns
  ns.auction.record(2447, "Peacebloom", 20, 100)
  ns.auction.record(3371, "Empty Vial", 10, 100)
  ns.auction.record(247754, "Minor Arcane Elixir", 40, 100)
  local spell = C_Spell and C_Spell.GetSpellInfo
  if C_Spell then C_Spell.GetSpellInfo = function(id) if id == 1245246 then return { castTime = 3000 } end end end
  openAt(30, "Professions")
  click(win(), "Alchemy")
  local edit = LevelingCodexProfessionTarget
  local function target(value)
    edit:SetText(value)
    edit:GetScript("OnEnterPressed")(edit)
  end
  target("6")
  local t = profText()
  check(t:find("SHOPPING LIST TO 6", 1, true) and t:find("5 Peacebloom", 1, true), "a custom goal truncates materials and craft count")
  check(t:find("About 5 crafts to skill 6", 1, true) and not t:find("Elixir of Minor Defense", 1, true), "the route stops at the goal")
  check(t:find("-1s 50c", 1, true) and t:find("+25c", 1, true) and t:find("-1s 25c", 1, true), "budget uses saved prices and the corrected vendor value")
  check(t:find("Oldest AH price", 1, true), "price age is visible with the budget collapsed")
  check(t:find(C_Spell and "15 sec" or "5 crafts", 1, true), "cast time falls back to craft count without spell data")
  click(win(), "Reset")
  check(edit:GetText() == "75" and not profButton("Reset"), "reset clears the custom goal from the target controls")
  target("6")
  click(win(), "Costs")
  check(profText():find("Net excludes trainer fees", 1, true), "the breakdown explains the scope of the net estimate")
  click(win(), "Hide costs")
  check(not profText():find("Net excludes trainer fees", 1, true), "the breakdown collapses")
  click(win(), "Costs")
  local scroll = edit:GetParent():GetParent():GetParent()
  click(win(), "Route")
  local routeScroll = scroll:GetVerticalScroll()
  check(routeScroll > 0, "Route jumps below the overview")
  click(win(), "Overview")
  check(scroll:GetVerticalScroll() < routeScroll, "Overview returns to the top card")
  click(win(), "Materials")
  check(scroll:GetVerticalScroll() >= routeScroll, "Materials jumps to the shopping list")
  click(win(), "To 300")
  check(profText():find("material prices missing", 1, true) and edit:GetText() == "300", "reset follows the full route and marks partial prices")
  click(win(), "Tailoring")
  target("25")
  local plan = { crafts = {}, products = {} }
  local list = ns.profShopping("TAILORING", 20, 75, 65, plan)
  check(list[1][1] == "Linen Cloth" and not plan.products["Bolt of Linen Cloth"], "intermediates consumed by the route are excluded from sales")
  click(win(), "Alchemy")
  check(edit:GetText() == "300", "custom goals do not follow the player to another profession")
  if C_Spell then C_Spell.GetSpellInfo = spell end
  win():Hide()
end

-- Other guides: every guide you haven't learned, shown as if you were starting it.
function S.profBrowse()
  if not D() then return end
  MOCK.faction, MOCK.race = "Alliance", "Human"
  openAt(30, "Professions")
  click(win(), "Blacksmithing")
  click(win(), "Other guides")
  local t = profText()
  check(t:find("OTHER PROFESSION GUIDES", 1, true), "the picker opens")
  check(profButton("Tailoring") and profButton("Fishing") and profButton("First Aid"), "it lists the guides you haven't learned")
  local count = 0
  for _, b in ipairs(MOCK.buttons(win())) do if labelOf(b) == "Blacksmithing" then count = count + 1 end end
  check(count == 1, "a learned guide keeps its own button, not a second one in the picker")
  click(win(), "Alchemy")
  t = profText()
  check(t:find("\nAlchemy\n", 1, true) and t:find("Not learned  |  Any Alchemy trainer", 1, true), "where to learn it")
  check(t:find("FIRST STEP", 1, true) and t:find("Minor Arcane Elixir", 1, true), "its first step")
  check(t:find("LEVELING ROUTE", 1, true) and t:find("SHOPPING LIST TO 300", 1, true) and t:find("from 1", 1, true),
    "its route and shopping list from 1")
  check(not t:find("CURRENT STEP", 1, true) and not t:find("TRAIN JOURNEYMAN", 1, true), "no now card or training for a guide you lack")
  for _, b in ipairs(MOCK.buttons(win())) do
    if b.tipTitle and b.tipTitle:find("^90%-120") then b:Click(); break end
  end
  t = profText()
  check(t:find("STEP PREVIEW", 1, true) and t:find("Skill 90-120", 1, true) and
    t:find("Elixir of Wisdom", 1, true), "a step can be opened")
  click(win(), "Other guides")
  click(win(), "Herbalism")
  t = profText()
  check(t:find("Herbalism  -  not learned", 1, true) and t:find("Peacebloom  1\n", 1, true) and
    t:find("Elwynn Forest", 1, true), "a gathering guide lists its first nodes without colours")
  MOCK.setSkill("Herbalism", 1, 75); MOCK.advance(1.2)
  t = profText()
  check(t:find("Herbalism 1 / 75", 1, true) and t:find("CURRENT STEP", 1, true), "learning it turns the page into your guide")
  click(win(), "Mining")
  check(profText():find("Mining 140 / 225", 1, true), "your own guides are a click away")
  MOCK.removeSkill("Herbalism"); MOCK.advance(1.2)
  MOCK.faction, MOCK.race = nil, nil
  MOCK.staleUnder(win(), "Professions")
  win():Hide()
end

-- Tier card, route done, not learned, faction and Skyborne zones.
function S.profTabCases()
  if not D() then return end
  MOCK.setSkill("Blacksmithing", 150, 150)
  openAt(30, "Professions"); click(win(), "Blacksmithing")
  check(profText():find("TRAIN EXPERT") and profText():find("Bengus Deepforge"), "Expert due at 150, level 30")
  MOCK.level = 15
  click(win(), "Blacksmithing")
  check(profText():find("AT YOUR CAP"), "stuck at the cap at level 15")
  MOCK.level = 30
  MOCK.setSkill("Blacksmithing", 300, 300)
  click(win(), "Blacksmithing")
  check(profText():find("ROUTE COMPLETE"), "route done at 300")
  MOCK.removeSkill("Blacksmithing")
  MOCK.removeSkill("Mining")
  MOCK.advance(1.2)
  check(profText():find("No supported professions learned", 1, true), "unlearned skills removed")
  MOCK.setSkill("Mining", 30, 75)
  MOCK.advance(1.2)
  MOCK.faction, MOCK.race = "Alliance", "Human"
  click(win(), "Mining")
  check(profText():find("Elwynn Forest") and not profText():find("Durotar"), "Alliance copper zones only")
  MOCK.faction, MOCK.race = "Horde", "Orc"
  click(win(), "Mining")
  check(profText():find("Durotar") and not profText():find("Elwynn Forest"), "Horde copper zones only")
  MOCK.race = "Skyborne"
  click(win(), "Mining")
  check(profText():find("Zephras Isle"), "Skyborne starting isle for Copper")
  MOCK.faction, MOCK.race = nil, nil
  win():Hide()
end

-- A theme switch rebuilds the window: the Professions tab is still there.
function S.profTabAfterTheme()
  if not D() then return end
  openAt(30, "Settings"); click(win(), "Codex (gold)")
  click(win(), "Professions")
  check(profText():find("Blacksmithing") or profText():find("Mining"), "Professions tab survives a theme rebuild")
  click(win(), "Settings"); click(win(), "Forever (teal)")
  win():Hide()
end

-- Skill-up cards: only when a step starts, a tier is due or a vein opens; one card for a jump.
-- (1.2 s waits: the minimal client has no skill events, so its cards come from a 1 s poll.)
function S.profSkillUps()
  if not D() then return end
  local function dismiss(t) MOCK.fire(t, "OnMouseUp", "RightButton"); MOCK.advance(1.5) end
  MOCK.setSkill("Blacksmithing", 94, 150)       -- first reading this session: no card
  MOCK.advance(1.2)
  check(not (toast() and toast():IsShown()), "no card for the first reading")
  MOCK.setSkill("Blacksmithing", 95, 150)       -- step boundary at 95
  MOCK.advance(1.2)
  local t = toast()
  check(t and t:IsShown() and t.title:GetText() == "Blacksmithing 95", "card at a new step")
  check(t.sub:GetText() == "Journeyman Blacksmithing", "card subtitle: your tier (" .. tostring(t.sub:GetText()) .. ")")
  check(MOCK.textUnder(t):find("Rough Bronze Leggings"), "card names the next recipe")
  dismiss(t)
  MOCK.setSkill("Blacksmithing", 96, 150)       -- an ordinary point
  MOCK.advance(1.2)
  check(not t:IsShown(), "no card for an ordinary point")
  MOCK.setSkill("Blacksmithing", 112, 150)      -- jumps over 100 and 112: one card, both steps
  MOCK.advance(1.2)
  local text = MOCK.textUnder(t)
  check(t:IsShown() and text:find("Heavy Grinding Stone") and text:find("Rough Bronze Leggings"), "one card for two boundaries")
  dismiss(t)
  MOCK.level = 30
  MOCK.setSkill("Blacksmithing", 125, 150)      -- Expert can be trained now
  MOCK.advance(1.2)
  check(t:IsShown() and MOCK.textUnder(t):find("TRAIN EXPERT"), "Expert card at 125")
  for _, row in ipairs(t.rows or {}) do
    local v = row:IsShown() and row.value and row.value:GetText()
    check(not v or #v <= 60, "banner row fits on its line: " .. tostring(v))
  end
  MOCK.fire(t, "OnMouseUp", "LeftButton"); MOCK.advance(1.5)
  check(win() and win():IsShown() and MOCK.textUnder(win()):find("Blacksmithing 125"), "click opens the Professions tab")
  win():Hide()
  MOCK.setSkill("Mining", 64, 75)               -- first Mining reading
  MOCK.advance(1.2)
  MOCK.setSkill("Mining", 65, 75)
  MOCK.advance(1.2)
  check(t:IsShown() and MOCK.textUnder(t):find("Tin Vein"), "new vein card")
  dismiss(t)
  MOCK.setSkill("Lockpicking", 1, 75); MOCK.advance(1.2)
  MOCK.setSkill("Lockpicking", 50, 75); MOCK.advance(1.2)
  check(not t:IsShown(), "no card for a profession the guide doesn't cover")
  LevelingCodexDB.noProfCards = true
  MOCK.setSkill("Blacksmithing", 140, 150); MOCK.advance(1.2)
  check(not t:IsShown(), "cards off in Settings")
  LevelingCodexDB.noProfCards = nil
end

-- Skill 65 reached at level 9 (Journeyman needs level 10): the level-up to 10 brings the
-- training row, once. Runs after profSkillUps (Mining 65/75).
function S.profLevelTier()
  if not D() then return end
  local function levelUp(level)
    MOCK.level = level
    MOCK.event("PLAYER_LEVEL_UP", level, 10, 0, 0, 0, 0, 0)
    MOCK.advance(4.5)
    local t = toast()
    return t and t:IsShown() and MOCK.textUnder(t) or ""
  end
  MOCK.level = 9
  MOCK.setSkill("Mining", 65, 75); MOCK.advance(1.2)
  MOCK.chat = {}
  local text = levelUp(10)
  check(text:find("TRAIN JOURNEYMAN MINING"), "level-up banner: train Journeyman Mining")
  check(chatHas("Mining: train .-Journeyman"), "level-up chat: train Journeyman")
  check(not text:find("BLACKSMITHING"), "no row for Blacksmithing (Expert needs level 20)")
  MOCK.advance(10)
  check(not levelUp(11):find("TRAIN JOURNEYMAN"), "only at the level that unlocks it")
  MOCK.advance(10)
end

-- Opening the Codex within a minute of a banner opens what it was about.
function S.bannerOpensTarget()
  if not D() then return end
  openAt(30, "Settings"); win():Hide()          -- last tab: Settings
  MOCK.setSkill("Blacksmithing", 94, 150); MOCK.advance(1.2)
  MOCK.setSkill("Blacksmithing", 95, 150); MOCK.advance(1.2)   -- skill-up card
  slash("")
  check(MOCK.textUnder(win()):find("Blacksmithing 95 / 150"), "opens on the profession the card was about")
  win():Hide()
  slash("")
  check(MOCK.textUnder(win()):find("Blacksmithing 95 / 150"), "used once: reopening keeps the tab you were on")
  click(win(), "Settings"); win():Hide()
  MOCK.setSkill("Blacksmithing", 100, 150); MOCK.advance(1.2)
  MOCK.advance(61)
  slash("")
  check(MOCK.textUnder(win()):find("Minimap button"), "after a minute it opens as usual")
  win():Hide()
end

function S.profRemovedBanner(shortcut)
  MOCK.setSkill("Mining", 30, 75)
  MOCK.setSkill("Blacksmithing", 94, 150)
  MOCK.advance(1.2)
  MOCK.setSkill("Blacksmithing", 95, 150)
  MOCK.advance(1.2)
  local t = toast()
  check(t and t:IsShown(), "profession card before unlearning")
  MOCK.removeSkill("Blacksmithing")
  MOCK.advance(1.2)
  if shortcut == "click" then MOCK.fire(t, "OnMouseUp", "LeftButton") else slash("") end
  check(win() and win():IsShown() and profText():find("Mining 30 / 75"), "stale shortcut selects a learned guide")
  check(not profButton("Blacksmithing"), "stale shortcut cannot expose unlearned guide")
end

function S.herbalismTab()
  openAt(1, "Professions")
  local text = profText()
  check(profButton("Herbalism") and not (profButton("Blacksmithing") or profButton("Mining") or
    profButton("Tailoring") or profButton("Enchanting")), "only learned Herbalism button")
  check(text:find("Herbalism 1 / 75") and text:find("Peacebloom  1  orange") and
    text:find("Silverleaf  1  orange") and text:find("Earthroot  15  red"), "starter herbs and first unlock")
  check(text:find("Elwynn Forest") and not text:find("Durotar"), "Alliance starter zones")
  MOCK.faction, MOCK.race = "Horde", "Orc"
  click(win(), "Herbalism")
  check(profText():find("Durotar") and not profText():find("Elwynn Forest"), "Horde starter zones")
  MOCK.race = "Skyborne"
  click(win(), "Herbalism")
  check(profText():find("Zephras Isle"), "Skyborne starter zone")
  check(text:find("LEVELING ROUTE") and text:find("270%-300") and text:find("CAMP OBJECTS"), "route and camp sections")
  check(text:find("20  Incense Candle") and text:find("140  Greenhouse") and
    text:find("300  Seed Hybridizer"), "camp unlocks")
  check(not text:find("Smelt") and not text:find("SHOPPING LIST"), "gathering route has no crafting advice")
  MOCK.setSkill("Herbalism", 25, 75); MOCK.advance(1.2)
  check(profText():find("Peacebloom  1  yellow"), "Peacebloom turns yellow at 25")
  MOCK.setSkill("Herbalism", 50, 75); MOCK.advance(1.2)
  check(profText():find("Peacebloom  1  yellow") and profText():find("TRAIN JOURNEYMAN"), "still yellow, and training at 50")
  MOCK.setSkill("Herbalism", 65, 75); MOCK.advance(1.2)
  check(profText():find("Peacebloom  1  green"), "Forever's herbs turn green at skill + 65")
  MOCK.setSkill("Herbalism", 300, 300); MOCK.advance(1.2)
  check(profText():find("ROUTE COMPLETE") and profText():find("Black Lotus opens at 300"), "cap and Black Lotus")
  click(win(), "Settings")
  click(win(), "Helpers")
  local cards = findButton(win(), function(label) return label == "Profession skill-up cards" end)
  check(cards and cards.tipText and cards.tipText:find("Herbalism"), "Settings explains Herbalism cards")
end

function S.herbalismCards()
  MOCK.level = 1
  local function set(rank, cap)
    MOCK.setSkill("Herbalism", rank, cap)
    MOCK.advance(1.2)
    return toast()
  end
  local function dismiss()
    local t = toast()
    if t and t:IsShown() then MOCK.fire(t, "OnMouseUp", "RightButton"); MOCK.advance(1.5) end
  end
  set(14, 75)
  local t = set(15, 75)
  check(t and t:IsShown() and t.title:GetText() == "Herbalism 15" and
    MOCK.textUnder(t):find("NEW HERB") and MOCK.textUnder(t):find("Earthroot %(15%)"), "Earthroot unlock card")
  MOCK.fire(t, "OnMouseUp", "LeftButton")
  check(win() and win():IsShown() and profText():find("Herbalism 15 / 75"), "herb card opens its guide")
  win():Hide()
  set(119, 150); dismiss()
  t = set(120, 150)
  check(t:IsShown() and MOCK.textUnder(t):find("Grave Moss %(120%)"), "off-route herb unlock")
  dismiss()
  t = set(125, 150)
  check(t:IsShown() and MOCK.textUnder(t):find("TRAIN EXPERT"), "Expert training at 125")
  dismiss()
  check(not set(126, 150):IsShown(), "ordinary point does not show a card")
  set(269, 300); dismiss()
  t = set(270, 300)
  local content = MOCK.textUnder(t)
  check(t:IsShown() and content:find("NEW STEP") and content:find("Dreamfoil %(270%)"), "late route handoff and herb unlock")
  dismiss()
  set(299, 300); dismiss()
  t = set(300, 300)
  check(t:IsShown() and MOCK.textUnder(t):find("Black Lotus %(300%)"), "Black Lotus unlock at 300")
end

function S.firstAidTab()
  if GetProfessions then GetNumSkillLines, GetSkillLineInfo = nil, nil end
  openAt(10, "Professions")
  check(profButton("Mining") and profButton("Engineering") and profButton("First Aid"),
    "First Aid is shown alongside both learned primary professions")
  click(win(), "First Aid")
  check(profText():find("First Aid 1 / 75", 1, true) and profText():find("Linen Bandage", 1, true),
    "First Aid starts with Linen Bandage")
  MOCK.setSkill("First Aid", 125, 150); MOCK.advance(1.2)
  local text = profText()
  check(text:find("UNLOCK EXPERT", 1, true) and text:find("Under Wraps", 1, true) and
    text:find("Buy and read Expert First Aid - Under Wraps from Deneb Walker in Arathi Highlands", 1, true),
    "the Expert book is available at 125 before character level 20, from your faction's vendor")
  click(win(), "Show the way")
  check(chatHas("the arrow points to Deneb Walker"), "Show the way points the arrow at the book vendor")
  openAt(34, "Professions")
  MOCK.setSkill("First Aid", 225, 225); MOCK.advance(1.2)
  text = profText()
  check(text:find("AT YOUR CAP", 1, true) and text:find("level 35", 1, true) and
    not text:find("UNLOCK ARTISAN", 1, true), "Triage waits until level 35")
  MOCK.advance(10)
  MOCK.chat = {}
  MOCK.level = 35
  MOCK.event("PLAYER_LEVEL_UP", 35, 10, 0, 0, 0, 0, 0)
  MOCK.advance(4.5)
  local card = toast()
  check(card and card:IsShown() and MOCK.textUnder(card):find("UNLOCK ARTISAN FIRST AID", 1, true) and
    chatHas("First Aid: unlock .-Artisan"), "the level-up banner and chat announce the quest unlock")
  openAt(35, "Professions")
  text = profText()
  check(text:find("UNLOCK ARTISAN", 1, true) and text:find("Theramore", 1, true) and
    text:find("Hammerfall", 1, true) and text:find("15 patients", 1, true),
    "Triage shows both doctors and the objective")
  MOCK.setSkill("First Aid", 290, 300); MOCK.advance(1.2)
  text = profText()
  check(text:find("Heavy Runecloth Bandage", 1, true) and text:find("22 Runecloth", 1, true),
    "the last bandage step and cloth estimate")
  MOCK.setSkill("First Aid", 300, 300); MOCK.advance(1.2)
  check(profText():find("ROUTE COMPLETE", 1, true), "First Aid route ends at 300")
end

-- The Professions tab is a book page: a spine rail of your professions, and a RECIPES TO BUY card
-- naming the vendor (or quest giver) for every recipe a trainer doesn't teach, with Show the way.
function S.profRecipesToBuy()
  openAt(35, "Professions")
  click(win(), "Alchemy")
  MOCK.setSkill("Alchemy", 270, 300); MOCK.advance(1.2)
  local t = profText()
  check(t:find("PROFESSIONS", 1, true) and t:find("270 / 300", 1, true), "the spine names your professions and skill")
  check(t:find("RECIPES TO BUY", 1, true) and t:find("Recipe: Elixir of Superior Defense", 1, true), "the recipe card")
  check(t:find("Soolie Berryfizz", 1, true) and t:find("Ironforge", 1, true), "the card names the vendor and where")
  check(not t:find("Kor'geld", 1, true) or t:find("or Kor'geld", 1, true), "the other faction's vendor isn't the place")
  local a, b = t:find("RECIPES TO BUY", 1, true), t:find("SHOPPING LIST", 1, true)
  check(a and b and a < b, "recipes come before the shopping list")
  MOCK.chat = {}
  click(win(), "Way to Recipe: Elixir of Superior Defense")
  check(chatHas("the arrow points to Soolie Berryfizz"), "Show the way points the arrow at the recipe vendor")
  check(findButton(win(), function(l) return l == "Way to Recipe: Elixir of Superior Defense" end), "the button stays")
  -- a material taken off the shopping list stays listed, marked, in the shared setting
  click(win(), "Tick Leaded Vial")
  check(LevelingCodexDB.shopSkip and LevelingCodexDB.shopSkip["Leaded Vial"], "Remove writes the shared shopSkip")
  check(profText():find("Leaded Vial[^\n]*  %-  removed") and profText():find("1 material removed", 1, true),
    "a removed material stays listed and marked")
  click(win(), "Tick Leaded Vial")
  check(not LevelingCodexDB.shopSkip["Leaded Vial"] and not profText():find("material removed", 1, true), "Add back")
  -- To 300 and back keeps the scroll
  local function scroller(f)
    for _, c in ipairs((f or win())._children) do
      if c._type == "ScrollFrame" then return c end
      local inner = scroller(c)
      if inner then return inner end
    end
  end
  MOCK.setSkill("Alchemy", 200, 225); MOCK.advance(1.2)
  local sf = scroller()
  sf:SetVerticalScroll(400)
  local at = sf:GetVerticalScroll()
  check(at > 0 and findButton(win(), function(l) return l == "To 300" end), "below the cap the list has To 300")
  do
    click(win(), "To 300"); MOCK.advance(0.1)
    check(sf:GetVerticalScroll() == at, "To 300 keeps the scroll")
    local cap = findButton(win(), function(l) return l and l:find("^To %d+ %(") end)
    check(cap, "the cap choice"); if cap then cap:Click() end; MOCK.advance(0.1)
    check(sf:GetVerticalScroll() > 0, "back to the cap keeps the scroll")
  end
  click(win(), "Herbalism")
  check(not profText():find("RECIPES TO BUY", 1, true), "a gathering guide has no recipe card")
  click(win(), "Other guides")
  check(profText():find("OTHER PROFESSION GUIDES", 1, true) and profButton("Blacksmithing"), "the picker from the spine")
  click(win(), "Blacksmithing")
  t = profText()
  check(t:find("BROWSING A GUIDE", 1, true) and t:find("Plans: Imperial Plate Boots", 1, true) and
    t:find("Derotain Mudsipper", 1, true), "a browsed guide lists its quest plans too")
  check(profButton("Reading Blacksmithing"), "the browsed guide shows on the spine")
  MOCK.staleUnder(win(), "Professions")
  win():Hide()
end

function S.alchemyTab()
  openAt(35, "Professions")
  check(profButton("Alchemy"), "learned Alchemy has a guide button")
  click(win(), "Alchemy")
  local content = profText()
  check(content:find("Alchemy 1 / 75", 1, true) and content:find("Minor Arcane Elixir", 1, true),
    "Apprentice starts with a Forever recipe")
  MOCK.setSkill("Alchemy", 200, 225); MOCK.advance(1.2)
  content = profText()
  check(content:find("TRAIN ARTISAN", 1, true) and content:find("Kylanna Windwhisper", 1, true) and
    content:find("Rogvar", 1, true) and content:find("level 35", 1, true), "Artisan rank unlock and trainers")
  check(content:find("SHOPPING LIST TO 225", 1, true) and not content:find("Stonescale Oil", 1, true),
    "to the Expert cap the oil isn't needed yet")
  click(win(), "To 300")
  content = profText()
  check(content:find("75 Leaded Vial (includes 43 for 86 Stonescale Oil", 1, true),
    "the shared vial row separates oil supplies from the vials for earlier recipes")
  MOCK.bags = { ["Stonescale Eel"] = 3, ["Leaded Vial"] = 1 }
  MOCK.setSkill("Alchemy", 265, 300); MOCK.advance(1.2)
  content = profText()
  check(content:find("Recipe: Elixir of Superior Defense", 1, true) and
    content:find("Elixir of Greater Defense", 1, true), "final recipe shows the vendor item's name")
  check(content:find("43 Stonescale Eel", 1, true) and content:find("43 Leaded Vial", 1, true) and
    content:find("43 Crystal Vial", 1, true), "shopping list includes both materials for the oil")
  if GetItemCount then
    check(content:find("you can make 2", 1, true), "bag estimate is limited by the vial")
  end
  MOCK.setSkill("Alchemy", 300, 300); MOCK.advance(1.2)
  check(profText():find("ROUTE COMPLETE", 1, true), "Alchemy route ends at 300")
end

function S.skinningLeatherworkingTab()
  openAt(35, "Professions")
  click(win(), "Skinning")
  local content = profText()
  check(content:find("Skinning 1 / 75") and content:find("Skinning Knife") and content:find("Elwynn Forest"),
    "starter Skinning guide")
  check(not content:find("Durotar") and not content:find("SHOPPING LIST"), "faction-filtered gathering guide")
  MOCK.faction, MOCK.race = "Horde", "Skyborne"
  click(win(), "Skinning")
  check(profText():find("Zephras Isle") and profText():find("Durotar") and not profText():find("Elwynn Forest"),
    "Skyborne and Horde Skinning locations")
  MOCK.setSkill("Skinning", 279, 300); MOCK.advance(1.2)
  local card = toast()
  if card and card:IsShown() then MOCK.fire(card, "OnMouseUp", "RightButton"); MOCK.advance(1.5) end
  MOCK.setSkill("Skinning", 280, 300); MOCK.advance(1.2)
  check(profText():find("Un'Goro Crater") and profText():find("280%-300"), "late Skinning route")
  card = toast()
  check(card and card:IsShown() and MOCK.textUnder(card):find("NEW STEP"), "Skinning step card")
  MOCK.setSkill("Skinning", 300, 300); MOCK.advance(1.2)
  check(profText():find("ROUTE COMPLETE"), "Skinning cap")
  click(win(), "Leatherworking")
  content = profText()
  check(content:find("Leatherworking 1 / 75") and content:find("57 Ruined Leather Scraps") and
    content:find("SHOPPING LIST TO 75"), "Leatherworking starter and shopping estimate, to the Apprentice cap")
  check(content:find("125  Tanning Rack") and content:find("Runic Leather Headband"), "hotfixed camp unlock and final step")
  MOCK.setSkill("Leatherworking", 200, 225); MOCK.advance(1.2)
  check(profText():find("TRAIN ARTISAN") and profText():find("Hahrana Ironhide"), "Leatherworking Artisan trainer")
end

----------------------------------------------------------------------------
-- Crafting window mock: TradeSkillFrame with 8 visible rows TradeSkillSkill1..8 showing the
-- recipes from `offset`. Row text carries a count and orange ones a colour code, like the game.
-- style "retail": no classic calls, only C_TradeSkillUI.
----------------------------------------------------------------------------

local RELATIVE = { optimal = 0, medium = 1, easy = 2, trivial = 3 }

-- Tailoring: the shopping list in raw cloth (bolts become their cloth), the cloth section.

-- How far down the window (draw y) the first shown text matching pat sits; the text dump follows
-- the widget pools, not the screen, so order on screen is read from the anchors.
local function textY(root, pat)
  local found
  local function walk(f)
    for _, r in ipairs(f._regions) do
      if not found and r._shown and r._text and r._text:find(pat) and r._points[1] then found = -r._points[1][5] end
    end
    for _, c in ipairs(f._children) do if c._shown and not found then walk(c) end end
  end
  walk(root)
  return found
end

-- The shopping list's text only (between its title and the cloth section).
local function shoppingText()
  local whole = findButton(win(), function(l) return l == "To 300" end)
  if whole and not whole.codexOn then whole:Click() end
  local t = profText()
  local a = t:find("SHOPPING LIST TO 300", 1, true)
  local b = t:find("\nCLOTH\n", a or 1, true)
  return a and t:sub(a, b or #t) or ""
end

function S.cookingTab()
  if GetProfessions then GetNumSkillLines, GetSkillLineInfo = nil, nil end
  openAt(10, "Professions")
  check(profButton("Mining") and profButton("Cooking"), "Cooking is shown alongside Mining")
  click(win(), "Cooking")
  local text = profText()
  check(text:find("Cooking 1 / 75", 1, true) and text:find("Basic Campfire", 1, true) and
    text:find("Station: Cooking Fire", 1, true), "Cooking shows how to make and use a fire")
  MOCK.setSkill("Cooking", 125, 150); MOCK.advance(1.2)
  text = profText()
  check(text:find("UNLOCK EXPERT", 1, true) and text:find("Expert Cookbook", 1, true) and
    text:find("Expert Cookbook from Shandrina in Ashenvale", 1, true), "the Expert book from your faction's vendor")
  MOCK.setSkill("Cooking", 225, 225); MOCK.advance(1.2)
  text = profText()
  check(text:find("AT YOUR CAP", 1, true) and text:find("level 35", 1, true), "Artisan Cooking requires level 35")
  openAt(35, "Professions")
  text = profText()
  check(text:find("UNLOCK ARTISAN", 1, true) and text:find("Clamlette Surprise", 1, true) and
    text:find("Dirge Quikcleave", 1, true), "Artisan Cooking shows the quest giver")
  local shopping = shoppingText()
  check(shopping:find("12 Giant Egg", 1, true) and shopping:find("10 Zesty Clam Meat", 1, true) and
    shopping:find("20 Alterac Swiss", 1, true), "the shopping list reserves quest materials at the 225 cap")
  MOCK.setSkill("Cooking", 225, 300); MOCK.advance(1.2)
  shopping = shoppingText()
  check(not shopping:find("Giant Egg", 1, true) and not shopping:find("Zesty Clam Meat", 1, true) and
    not shopping:find("Alterac Swiss", 1, true), "raising the cap clears quest materials at the same skill")
  MOCK.setSkill("Cooking", 285, 300); MOCK.advance(1.2)
  text = profText()
  check(text:find("Nightfin Soup", 1, true) and text:find("Gikkix", 1, true) and
    shoppingText():find("17 Raw Nightfin Snapper", 1, true), "Nightfin Soup finishes the route at a Cooking Fire")
  MOCK.setSkill("Cooking", 300, 300); MOCK.advance(1.2)
  check(profText():find("ROUTE COMPLETE", 1, true), "Cooking route ends at 300")
end

function S.fishingTab()
  if GetProfessions then GetNumSkillLines, GetSkillLineInfo = nil, nil end
  openAt(19, "Professions")
  check(profButton("Mining") and profButton("Engineering") and profButton("Cooking") and
    profButton("First Aid") and profButton("Fishing"), "both primary and all three secondary professions are shown")
  click(win(), "Fishing")
  local text = profText()
  local starterZone = MOCK.faction == "Horde" and "Durotar" or "Elwynn Forest"
  check(text:find("Fishing 1 / 75", 1, true) and text:find(starterZone, 1, true) and
    text:find("Shiny Bauble", 1, true), "the first step gives faction-appropriate water and a starter lure")
  MOCK.setSkill("Fishing", 125, 150); MOCK.advance(1.2)
  check(not profText():find("UNLOCK EXPERT", 1, true), "the book waits until character level 20")
  openAt(20, "Professions")
  text = profText()
  check(text:find("UNLOCK EXPERT", 1, true) and text:find("The Bass and You", 1, true) and
    text:find("Old Man Heming", 1, true), "the book and vendor appear at level 20 and skill 125")
  openAt(34, "Professions")
  MOCK.setSkill("Fishing", 225, 225); MOCK.advance(1.2)
  text = profText()
  check(text:find("AT YOUR CAP", 1, true) and text:find("level 35", 1, true), "Nat Pagle requires character level 35")
  openAt(35, "Professions")
  text = profText()
  check(text:find("UNLOCK ARTISAN", 1, true) and text:find("Feralas Ahi", 1, true) and
    text:find("Sar'theris Striker", 1, true) and text:find("Misty Reed Mahi Mahi", 1, true) and
    text:find("Savage Coast Blue Sailfin", 1, true), "the rank card shows all four quest fish")
  check(shoppingText() == "", "quest fish are caught during the quest and stay off the shopping list")
  MOCK.setSkill("Fishing", 225, 300); MOCK.advance(1.2)
  text = profText()
  check(text:find("Tidefury Cove", 1, true) and not text:find("UNLOCK ARTISAN", 1, true) and
    not text:find("Feralas Ahi", 1, true), "raising the cap clears the quest objectives and leaves the final water")
  MOCK.setSkill("Fishing", 300, 300); MOCK.advance(1.2)
  check(profText():find("ROUTE COMPLETE", 1, true), "Fishing route ends at 300")
end

function S.engineeringTab()
  openAt(35, "Professions")
  check(profButton("Engineering"), "learned Engineering has a guide button")
  click(win(), "Engineering")
  local content = profText()
  check(content:find("Engineering 1 / 75", 1, true) and content:find("Rough Blasting Powder", 1, true),
    "Engineering starts at actual skill for a Gnome")
  MOCK.setSkill("Engineering", 200, 225); MOCK.advance(1.2)
  content = profText()
  check(content:find("TRAIN ARTISAN", 1, true) and content:find("Buzzek Bracketswing", 1, true),
    "Artisan Engineering unlocks at 200 and level 35")
  MOCK.setSkill("Engineering", 235, 300); MOCK.advance(1.2)
  content = profText()
  check(content:find("Tools: Blacksmith Hammer, Arclight Spanner", 1, true) and
    content:find("Station: Anvil", 1, true), "bombs show both bag tools and the station")
  check(shoppingText():find("114 Solid Stone", 1, true) and
    not shoppingText():find("\n%d+ Solid Blasting Powder"), "raw stone covers both bombs and their triggers")
  MOCK.setSkill("Engineering", 285, 300); MOCK.advance(1.2)
  content = profText()
  check(content:find("Thorium Tube", 1, true) and content:find("Xizzer Fizzbolt", 1, true) and
    content:find("binds on pickup", 1, true), "the last stretch names the bind-on-pickup schematic vendor")
  MOCK.setSkill("Engineering", 300, 300); MOCK.advance(1.2)
  check(profText():find("ROUTE COMPLETE", 1, true), "Engineering route ends at 300")
end

local function tailoring() click(win(), "Tailoring"); return profText() end

-- Two shopping-list texts in the same column whose lines overlap (a row that wraps into the next).
local function shoppingOverlap()
  local top, bottom = textY(win(), "^SHOPPING LIST TO 300$"), textY(win(), "^CLOTH$")
  local items = {}
  local function walk(f)
    for _, r in ipairs(f._regions) do
      if r._shown and r._text and r._points[1] and top and bottom then
        local y = -r._points[1][5]
        if y > top and y < bottom then items[#items + 1] = { x = r._points[1][4], y = y, h = r:GetStringHeight(), t = r._text } end
      end
    end
    for _, c in ipairs(f._children) do if c._shown then walk(c) end end
  end
  walk(win())
  for i, a in ipairs(items) do
    for j, b in ipairs(items) do
      if i < j and a.x == b.x and a.y < b.y + b.h and b.y < a.y + a.h then return a.t .. " | " .. b.t end
    end
  end
end

function S.tailorTab()
  if not D() then return end
  openAt(30, "Professions")
  local t = tailoring()
  check(t:find("Tailoring 150 / 225"), "Tailoring header")
  check(t:find("Earthen Vest"), "step at 150: Earthen Vest")
  check(t:find("SHOPPING LIST TO 225") and t:find("\nCLOTH\n"), "shopping list (to your cap) and cloth section")
  local shop = shoppingText()
  check(not shop:find("%d+ Bolt of"), "no bolt rows in the shopping list: they're counted as cloth")
  local cloth, bolts = shop:match("(%d+) Runecloth %(for (%d+) bolts")
  check(cloth and tonumber(cloth) == 5 * tonumber(bolts), "Runecloth row: 5 per bolt (" .. tostring(cloth) .. ", " .. tostring(bolts) .. ")")
  check(t:find("Make them from Silk Cloth %(4 each%)"), "step card: bolts are made from Silk Cloth")
  local now, linen = textY(win(), "^Silk Cloth  %-  you need this now"), textY(win(), "^Linen Cloth$")
  check(now and linen and now < linen, "this step's cloth (Silk) first, marked")
  check(t:find("Humanoids level 27%-39"), "silk mob levels")
  if GetItemCount then
    MOCK.bags["Mageweave Cloth"] = 20
    check(tailoring():find("Mageweave Cloth %(for %d+ bolts, you have 20%)"), "have: cloth in bags")
    MOCK.bags["Bolt of Mageweave"] = 10
    check(tailoring():find("Mageweave Cloth %(for %d+ bolts, you have 70%)"), "have: held bolts count as 5 cloth each")
    MOCK.bags["Mageweave Cloth"], MOCK.bags["Bolt of Mageweave"] = nil, nil
    local over = shoppingOverlap()
    check(not over, "shopping rows don't overlap: " .. tostring(over))
    MOCK.bags["Bolt of Silk Cloth"] = 12
    local held = tailoring()
    check(held:find("Make them from Silk Cloth %(4 each%): your 0 make 0") and not held:find("your 48"),
      "step card: held bolts aren't cloth that makes more bolts")
    MOCK.bags["Bolt of Silk Cloth"] = nil
  else
    check(not t:find("you have"), "no bag counts without GetItemCount")
  end
  check(profButton("Tailoring") and not (profButton("Blacksmithing") or profButton("Mining")), "only learned Tailoring button")
  win():Hide()
  openAt(30, "Professions")
  check(profText():find("Tailoring 150 / 225"), "the picked profession stays after reopening")
  MOCK.staleUnder(win(), "Professions")
  click(win(), "Settings")
  click(win(), "Helpers")
  local cards = findButton(win(), function(l) return l == "Profession skill-up cards" end)
  check(cards and cards.tipText and cards.tipText:find("every profession the Codex guides", 1, true),
    "Settings: skill-up cards cover every guided profession")
  check(findButton(win(), function(l) return l == "Show what to learn at profession trainers" end) and
    findButton(win(), function(l) return l == "Include profession supplies" end), "Settings: the trainer and vendor switches")
  win():Hide()
end

-- Faction zones, more bolts than needed, the end of the route.
function S.tailorTabCases()
  if not D() then return end
  openAt(30, "Professions")
  local t = tailoring()
  check(t:find("Westfall") and not t:find("Durotar"), "Alliance cloth zones")
  MOCK.faction = "Horde"
  t = tailoring()
  check(t:find("Durotar") and not t:find("Westfall"), "Horde cloth zones")
  MOCK.race = "Skyborne"
  t = tailoring()
  check(t:find("Durotar") and not t:find("Zephras Isle"), "Skyborne: their faction's zones")
  MOCK.faction, MOCK.race = nil, nil
  local _, before = shoppingText():match("(%d+) Runecloth %(for (%d+) bolts")
  MOCK.bags["Bolt of Runecloth"] = 999
  tailoring()
  local shop = shoppingText()
  check(not shop:find("%-%d"), "no negative counts with 999 bolts held")
  local _, after = shop:match("(%d+) Runecloth %(for (%d+) bolts")
  check(before and after == before, "held bolts don't change the need")
  MOCK.bags["Bolt of Runecloth"] = nil
  MOCK.setSkill("Tailoring", 50, 75)
  t = tailoring()
  check(t:find("TRAIN JOURNEYMAN") and t:find("Taleen Shimmerthread") and not t:find("Zephras Isle tailors: Sellandus"),
    "Journeyman card names the Zephras Isle trainers")
  MOCK.setSkill("Tailoring", 260, 300)
  t = tailoring()
  check(t:find("Runecloth Cuffs") and t:find("Pexmit"), "step at 260: Runecloth Cuffs from Pexmit")
  check(t:find("Runecloth  %-  you need this now"), "Runecloth marked at 260")
  MOCK.setSkill("Tailoring", 285, 300)
  t = tailoring()
  check(t:find("Runecloth Shoulders") and t:find("Venomspew patterns") and t:find("need a Loom"),
    "Runecloth finish: the vendor patterns need a Loom")
  MOCK.setSkill("Tailoring", 300, 300)
  t = tailoring()
  check(t:find("ROUTE COMPLETE") and not t:find("you need this now"), "route done at 300")
  MOCK.setSkill("Tailoring", 150, 225)
  win():Hide()
end

-- Only Tailoring learned: the tab opens on it.
function S.tailorOnly()
  if not D() then return end
  openAt(30, "Professions")
  local t = profText()
  check(t:find("Tailoring 20 / 75") and t:find("Bolt of Linen Cloth"), "opens on Tailoring without a click")
  check(t:find("Linen Cloth  %-  you need this now"), "Linen Cloth first for the bolt step")
  win():Hide()
end

function S.tailorSkillUps()
  if not D() then return end
  MOCK.advance(10)
  MOCK.setSkill("Tailoring", 159, 225); MOCK.advance(1.2)
  MOCK.setSkill("Tailoring", 160, 225); MOCK.advance(1.2)
  local t = toast()
  check(t and t:IsShown() and t.title:GetText() == "Tailoring 160", "Tailoring card at a new step")
  check(t and MOCK.textUnder(t):find("Crimson Silk Vest"), "card names Crimson Silk Vest")
  MOCK.fire(t, "OnMouseUp", "RightButton"); MOCK.advance(10)
  MOCK.level = 9
  MOCK.setSkill("Tailoring", 60, 75); MOCK.advance(1.2)
  MOCK.advance(10)
  MOCK.level = 10
  MOCK.event("PLAYER_LEVEL_UP", 10, 10, 0, 0, 0, 0, 0)
  MOCK.advance(4.5)
  t = toast()
  local text = t and t:IsShown() and MOCK.textUnder(t) or ""
  check(text:find("TRAIN JOURNEYMAN TAILORING") and text:find("%(%d+%.%d, %d+%.%d%)"), "level-up banner: train Journeyman Tailoring, with a trainer's spot")
  MOCK.advance(10)
end

function S.tailorDebug()
  if not D() then return end
  MOCK.chat = {}
  slash("debug")
  check(chatHas("profession: Tailoring 150/225, step 147%-160 Earthen Vest"), "Tailoring step in debug")
end

function S.tailorClosed()
  if not D() then return end
  MOCK.chat = {}
  slash("debug")
  check(chatHas("profession: Tailoring not seen"), "Tailoring not seen under a closed heading")
end

-- Enchanting: rods per step, Motes counted as Strange Dust, the disenchanting section and your bags.
local function enchanting() click(win(), "Enchanting"); return profText() end

function S.enchantTab()
  if not D() then return end
  openAt(30, "Professions")
  local t = enchanting()
  check(t:find("Enchanting 150 / 225"), "Enchanting header")
  check(t:find("Enchant Bracer %- Lesser Stamina") and t:find("About 5 crafts to skill 155"), "step at 150")
  check(t:find("Enchant your own bracers"), "what to enchant")
  check(t:find("\nDISENCHANTING\n"), "disenchanting section")
  if GetItemCount then
    check(t:find("Rod: Runed Silver Rod %- you need it"), "rod line: you need it")
    MOCK.bags["Runed Silver Rod"] = 1
    check(enchanting():find("Rod: Runed Silver Rod %(you have it%)"), "rod line: you have it")
    MOCK.bags["Runed Silver Rod"] = nil
    t = enchanting()
  else
    check(t:find("Rod: Runed Silver Rod") and not t:find("you need it"), "rod line without bag counts")
  end
  check(not shoppingText():find("%d+ Mote of Magic"), "no Mote rows in the shopping list")
  local marked, first = textY(win(), "^Item level 31%-35  %-  Soul Dust.*you need this now"), textY(win(), "^Item level 5%-15")
  check(marked and first and marked < first, "the Soul Dust band first and marked")
  check(t:find("3 Lesser make 1 Greater"), "essence line")
  if not C_Container then check(not t:find("IN YOUR BAGS"), "no bag list without the bag API") end
  local b = profButton("Enchanting")
  check(b and not (profButton("Blacksmithing") or profButton("Mining") or profButton("Tailoring")), "only learned Enchanting button")
  local _, _, _, x = b:GetPoint(1)
  check(x and x + b:GetWidth() <= MOCK.ns.ui.canvasSize(), "Enchanting button fits the content width")
  MOCK.staleUnder(win(), "Professions")
  win():Hide()
end

-- A better rod, the start and the end of the route.
function S.enchantTabCases()
  if not D() then return end
  openAt(30, "Professions")
  if GetItemCount then
    MOCK.bags = { ["Runed Truesilver Rod"] = 1 }
    check(enchanting():find("Rod: Runed Silver Rod %(you have it%)"), "a better rod counts")
    MOCK.bags = {}
  end
  MOCK.setSkill("Enchanting", 1, 75)
  local t = enchanting()
  check(t:find("Runed Copper Rod") and t:find("Dust to Motes"), "skill 1: the rod, then Dust to Motes")
  check(shoppingText():find("Strange Dust %(for %d+ motes"), "Motes counted as Strange Dust")
  check(shoppingText():find("\n1 Mote of Magic"), "the rod's first Mote stays on the list: it must be bought")
  if GetItemCount then
    check(not t:find("Make them from Strange Dust"), "skill 1, no rod: no 'make them from' (Dust to Motes needs the rod)")
    MOCK.setSkill("Enchanting", 12, 75)
    MOCK.bags = { ["Runed Copper Rod"] = 1, ["Strange Dust"] = 4 }
    check(enchanting():find("Make them from Strange Dust %(1 makes 3%): your 4 make 12"), "Motes: 1 dust makes 3")
    MOCK.bags = { ["Runed Arcanite Rod"] = 1 }
    MOCK.setSkill("Enchanting", 265, 300)
    check(enchanting():find("Rod: Runed Truesilver Rod %(you have it%)"), "an Arcanite rod counts for the Truesilver one")
    MOCK.bags = {}
  end
  check(t:find("Item level 5%-15  %-  Strange Dust[^\n]*you need this now"), "the Strange Dust band marked at 1")
  MOCK.setSkill("Enchanting", 265, 300)
  t = enchanting()
  check(t:find("Enchant Shield %- Greater Stamina") and t:find("Mythrin'dir") and t:find("any shield"), "skill 265: shield, formula vendor")
  MOCK.setSkill("Enchanting", 300, 300)
  t = enchanting()
  check(t:find("ROUTE COMPLETE") and not t:find("you need this now"), "route done at 300")
  MOCK.setSkill("Enchanting", 150, 225)
  win():Hide()
end

function S.enchantBags()
  if not D() or not C_Container then return end
  MOCK.bagItems = {
    { name = "Ironforge Boots", quality = 2, level = 22, class = "Armor" },
    { name = "Rusty Sword", quality = 2, level = 8, class = "Weapon" },
    { name = "Blue Cloak", quality = 3, level = 33, class = "Armor" },
    { name = "Quest Gloves", quality = 2, level = 1, itemLevel = 53, class = "Armor" },
    { name = "Epic Boots", quality = 4, level = 45, itemLevel = 63, class = "Armor" },
    { name = "Linen Shirt", quality = 1, level = 5, class = "Armor" },
    { name = "Copper Ore", quality = 1, level = 1, class = "Trade Goods" },
    { name = "Unseen Gloves", quality = 2, level = 30, class = "Armor", loaded = false },
  }
  openAt(30, "Professions")
  local t = enchanting()
  check(t:find("IN YOUR BAGS"), "bag list")
  check(t:find("Quest Gloves %(item level 53%): Dream Dust or Lesser Eternal Essence"),
    "disenchant uses item level even when a quest item has no equip level")
  check(t:find("Epic Boots %(item level 63%): Nexus Crystal"), "high-level epics give Nexus Crystals")
  check(t:find("Ironforge Boots %(item level 27%): Soul Dust or Greater Astral Essence"), "green armour: dust then essence")
  check(t:find("Rusty Sword %(item level 13%): Lesser Magic Essence or Strange Dust"), "green weapon: essence then dust")
  check(t:find("Blue Cloak %(item level 38%): Large Glowing Shard"), "blue: the shard")
  check(not t:find("Linen Shirt") and not t:find("Copper Ore") and not t:find("Unseen Gloves"), "white, non-gear and unloaded items left out")
  local boots, sword = textY(win(), "^Ironforge Boots"), textY(win(), "^Rusty Sword")
  check(boots and sword and boots < sword, "the Soul Dust item first at 150")
  MOCK.bagItems = {}
  for i = 1, 12 do MOCK.bagItems[i] = { name = "Green Thing " .. i, quality = 2, level = 10 + i, class = "Armor" } end
  t = enchanting()
  local rows = 0
  for _ in t:gmatch("Green Thing %d+ %(item level") do rows = rows + 1 end
  check(rows == 8, "at most 8 bag rows (" .. rows .. ")")
  MOCK.bagItems = {}
  check(enchanting():find("No material estimates for gear in your bags"), "empty bags")
  win():Hide()
end

function S.enchantSkillUps()
  if not D() then return end
  MOCK.advance(10)
  MOCK.setSkill("Enchanting", 159, 225); MOCK.advance(1.2)
  MOCK.setSkill("Enchanting", 160, 225); MOCK.advance(1.2)
  local t = toast()
  check(t and t:IsShown() and t.title:GetText() == "Enchanting 160", "Enchanting card at a new step")
  check(t and MOCK.textUnder(t):find("Enchant Boots %- Lesser Agility"), "card names Boots - Lesser Agility")
  MOCK.fire(t, "OnMouseUp", "RightButton"); MOCK.advance(10)
  MOCK.level = 9
  MOCK.setSkill("Enchanting", 60, 75); MOCK.advance(1.2)
  MOCK.advance(10)
  MOCK.level = 10
  MOCK.event("PLAYER_LEVEL_UP", 10, 10, 0, 0, 0, 0, 0)
  MOCK.advance(4.5)
  t = toast()
  local text = t and t:IsShown() and MOCK.textUnder(t) or ""
  check(text:find("TRAIN JOURNEYMAN ENCHANTING") and text:find("%(%d+%.%d, %d+%.%d%)"), "level-up banner: train Journeyman Enchanting, with a trainer's spot")
  MOCK.advance(10)
end

function S.enchantDebug()
  if not D() then return end
  MOCK.chat = {}
  slash("debug")
  check(chatHas("profession: Enchanting 150/225, step 135%-155 Enchant Bracer %- Lesser Stamina"), "Enchanting step in debug")
end

function S.makeCraftWindow(style)
  local f = CreateFrame("Frame", "TradeSkillFrame", UIParent); f:SetSize(384, 512); f:Hide()
  -- the selected recipe's details pane: its name in big letters, like the game's
  local details = CreateFrame("Frame", nil, f); details:SetSize(300, 180)
  local dname = details:CreateFontString(nil, "OVERLAY"); dname:SetText("Rough Bronze Leggings")
  MOCK.trade = { line = "Blacksmithing", rank = 97, max = 150, style = style or "classic", offset = 0, selected = 0, rows = {},
    recipes = { { "Rough Sharpening Stone", "trivial", 5 }, { "Copper Chain Belt", "trivial", 3 }, { "Runed Copper Belt", "easy", 1 },
                { "Rough Bronze Leggings", "optimal", 4 } } }
  -- style "scrollbox": Forever's own window, a modern ScrollBox of anonymous pooled rows
  local box = style == "scrollbox" and CreateFrame("Frame", nil, f) or nil
  if box then box:SetSize(300, 140) end
  for i = 1, 8 do
    local b = CreateFrame("Button", (not box) and ("TradeSkillSkill" .. i) or nil, box or f); b:SetSize(300, 16)
    MOCK.trade.rows[i] = b
  end
  MOCK.trade.layout = function()
    for i, b in ipairs(MOCK.trade.rows) do
      local r = MOCK.trade.recipes[i + MOCK.trade.offset]
      if r then
        local name = r[2] == "optimal" and ("|cffff8040" .. r[1] .. "|r") or r[1]
        b:SetText("  " .. name .. (r[3] > 0 and (" [" .. r[3] .. "]") or "")); b:Show()
      else
        b:Hide()
      end
    end
  end
  MOCK.trade.layout()
  if box then
    -- scrolls by percentage; ScrollToElementDataByPredicate is added by the scenario that wants it
    -- (elements are tree nodes whose GetData() holds the recipe's name)
    local function maxOffset() return math.max(0, #MOCK.trade.recipes - 8) end
    box.SetScrollPercentage = function(_, p)
      MOCK.trade.offset = math.floor(math.max(0, math.min(1, p)) * maxOffset() + 0.5)
      MOCK.trade.layout()
    end
    box.GetScrollPercentage = function()
      local m = maxOffset()
      return m > 0 and MOCK.trade.offset / m or 0
    end
    MOCK.trade.box = box
    MOCK.trade.scrollToPredicate = function(_, pred)
      for i, r in ipairs(MOCK.trade.recipes) do
        local node = { GetData = function() return { name = r[1], kind = r[2] } end }
        if pred(node) then
          MOCK.trade.offset = math.max(0, math.min(i - 4, maxOffset()))
          MOCK.trade.layout()
          return node
        end
      end
    end
    return f
  end
  -- the classic list scrolls through FauxScrollFrame_SetOffset + TradeSkillFrame_Update
  TradeSkillListScrollFrame = CreateFrame("ScrollFrame", "TradeSkillListScrollFrame", f)
  TRADE_SKILLS_DISPLAYED = 8
  FauxScrollFrame_SetOffset = function(frame, offset) if frame == TradeSkillListScrollFrame then MOCK.trade.offset = offset end end
  TradeSkillFrame_Update = function() MOCK.trade.layout() end
  if style == "retail" then
    GetTradeSkillLine, GetNumTradeSkills, GetTradeSkillInfo, SelectTradeSkill = nil, nil, nil, nil
    S.retailAPI()
  end
  return f
end

-- Retail's C_TradeSkillUI over MOCK.trade.
function S.retailAPI()
    C_TradeSkillUI = {
      GetBaseProfessionInfo = function()
        return { professionName = MOCK.trade.line, skillLevel = MOCK.trade.rank, maxSkillLevel = MOCK.trade.max }
      end,
      GetAllRecipeIDs = function()
        local ids = {}
        for i = 1, #MOCK.trade.recipes do ids[i] = 1000 + i end
        return ids
      end,
      GetRecipeInfo = function(id)
        local r = MOCK.trade.recipes[id - 1000]
        if r then return { name = r[1], learned = true, numAvailable = r[3], relativeDifficulty = RELATIVE[r[2]] } end
      end,
      OpenRecipe = function(id)
        local i = id - 1000
        MOCK.trade.selected = i
        MOCK.trade.offset = math.max(0, i - 4)
        MOCK.trade.layout()
      end,
    }
end

local function openCraft() TradeSkillFrame:Show(); MOCK.event("TRADE_SKILL_SHOW"); MOCK.advance(0.6) end
local function closeCraft() TradeSkillFrame:Hide(); MOCK.event("TRADE_SKILL_CLOSE"); MOCK.advance(0.6) end
local function craftReady() return D() and not MOCK.minimal and _G.TradeSkillFrame end

function S.craftFirstAid()
  MOCK.trade.line, MOCK.trade.rank, MOCK.trade.max = "First Aid", 180, 225
  MOCK.trade.recipes = { { "Silk Bandage", "easy", 0 } }
  MOCK.trade.layout()
  openCraft()
  local hint, trace = LevelingCodexCraftHint, LevelingCodexCraftTrace
  check(hint and hint:IsShown() and not trace:IsShown() and
    MOCK.textUnder(hint):find("Manual: Heavy Silk Bandage", 1, true), "the missing recipe names its manual")
  MOCK.trade.recipes[2] = { "Heavy Silk Bandage", "medium", 1 }
  MOCK.trade.layout(); MOCK.advance(1)
  local _, row = trace:GetPoint(1)
  check(trace:IsShown() and row == TradeSkillSkill2 and MOCK.trade.selected == 0 and MOCK.trade.offset == 0,
    "First Aid outlines the learned bandage without touching the list")
  closeCraft()
end

-- Reported from the game: at First Aid 150/150 the card only said "First Aid trainer (skill 150)" for
-- Silk Bandage. At your cap it names the book for your faction with its spot, the next recipe's
-- trainer, and /codex way points the arrow there.
function S.craftFirstAidCap()
  local horde = MOCK.faction == "Horde"
  MOCK.trade.line, MOCK.trade.rank, MOCK.trade.max = "First Aid", 150, 150
  MOCK.trade.recipes = { { "Heavy Wool Bandage", "medium", 3 } }
  MOCK.trade.layout()
  openCraft()
  local hint, trace = LevelingCodexCraftHint, LevelingCodexCraftTrace
  local text = MOCK.textUnder(hint)
  local vendor, zone, other = "Deneb Walker", "Arathi Highlands", "Balai Lok'Wein"
  local trainer = "Nissa Firestone"
  if horde then vendor, zone, other, trainer = "Balai Lok'Wein", "Dustwallow Marsh", "Deneb Walker", "Arnok" end
  check(hint:IsShown() and not trace:IsShown() and text:find("At your cap", 1, true)
    and text:find("Expert First Aid - Under Wraps", 1, true) and text:find(vendor, 1, true)
    and text:find(zone, 1, true) and not text:find(other, 1, true), "at the cap the card names your faction's book vendor: " .. text)
  check(text:find("Also learn Silk Bandage", 1, true) and text:find(trainer, 1, true), "and where to learn the next bandage")
  check(chatHas("/codex way"), "the chat offers the arrow")
  closeCraft()
  slash("way")
  check(chatHas("the arrow points to " .. vendor), "/codex way points the arrow at the vendor")
  check(LevelingCodexQuestArrow:IsShown(), "the arrow shows")
  slash("way")
  check(chatHas("leads to your step again"), "/codex way again leads back to the step")
  -- at the vendor, the shopping card offers the book
  MOCK.openMerchant{ items = { { id = 16084, name = "Expert First Aid - Under Wraps", price = 10000 } } }
  MOCK.advance(1)
  check(LevelingCodexShopCard and LevelingCodexShopCard:IsShown()
    and MOCK.textUnder(LevelingCodexShopCard):find("Expert First Aid - Under Wraps", 1, true), "the vendor card offers the book")
  MOCK.closeMerchant()
end

function S.craftEngineering()
  MOCK.trade.line, MOCK.trade.rank, MOCK.trade.max = "Engineering", 285, 300
  MOCK.trade.recipes = { { "Thorium Widget", "medium", 0 } }
  MOCK.trade.layout()
  openCraft()
  local hint, trace = LevelingCodexCraftHint, LevelingCodexCraftTrace
  check(hint and hint:IsShown() and not trace:IsShown() and MOCK.textUnder(hint):find("Xizzer Fizzbolt", 1, true),
    "missing Thorium Tube lists the schematic vendor")
  MOCK.trade.recipes[2] = { "Thorium Tube", "optimal", 1 }
  MOCK.trade.layout(); MOCK.advance(1)
  local _, row = trace:GetPoint(1)
  check(trace:IsShown() and row == TradeSkillSkill2 and MOCK.trade.selected == 0 and MOCK.trade.offset == 0,
    "Engineering outlines the learned recipe without touching the list")
  closeCraft()
end

function S.craftAlchemy()
  MOCK.trade.line, MOCK.trade.rank, MOCK.trade.max = "Alchemy", 265, 300
  MOCK.trade.recipes = { { "Elixir of Greater Defense", "optimal", 0 }, { "Stonescale Oil", "trivial", 0 } }
  MOCK.bags = { ["Stonescale Eel"] = 3 }
  MOCK.trade.layout()
  openCraft()
  local hint, trace = LevelingCodexCraftHint, LevelingCodexCraftTrace
  check(hint and hint:IsShown(), "Alchemy crafting guide opens")
  local _, row = trace:GetPoint(1)
  check(row == TradeSkillSkill1, "oil is skipped while a leaded vial is missing")
  MOCK.bags["Leaded Vial"] = 1; MOCK.advance(1)
  _, row = trace:GetPoint(1)
  check(row == TradeSkillSkill2 and MOCK.textUnder(hint):find("You can make 2", 1, true),
    "make two Stonescale Oil from one eel and the only vial, even when grey")
  MOCK.bags["Stonescale Oil"] = 2; MOCK.advance(1)
  _, row = trace:GetPoint(1)
  check(row == TradeSkillSkill1 and MOCK.trade.selected == 0 and MOCK.trade.offset == 0,
    "enough oil returns the hint to the elixir without touching the list")
  closeCraft()
end

-- The craft profit card: the selected recipe's auction price after the cut against its materials.
function S.craftProfit()
  local ns = MOCK.ns
  MOCK.trade.line, MOCK.trade.rank, MOCK.trade.max = "Alchemy", 205, 300
  MOCK.trade.recipes = { { "Elixir of Agility", "optimal", 3 }, { "Stonescale Oil", "easy", 0 } }
  MOCK.trade.selected = 0
  MOCK.trade.layout()
  -- the classic details pane: its scroll child and three reagent frames (two to a row)
  local child = CreateFrame("Frame", "TradeSkillDetailScrollChildFrame", TradeSkillFrame); child:SetSize(300, 380)
  for i = 1, 8 do
    local r = CreateFrame("Frame", "TradeSkillReagent" .. i, child); r:SetSize(147, 43)
    if i > 3 then r:Hide() end
  end
  MOCK.openMerchant{ items = { { id = 3372, name = "Leaded Vial", price = 80 } } }
  MOCK.advance(3.5); MOCK.closeMerchant()
  check((ns.db().vendorCosts or {})["Leaded Vial"] == 80, "a vendor's prices are remembered for craft costs")
  ns.auction.record(3820, "Stranglekelp", 1500, 40)
  ns.auction.record(3821, "Goldthorn", 2500, 30)
  ns.auction.record(8949, "Elixir of Agility", 9000, 12)
  openCraft()
  local block = _G.LevelingCodexCraftProfitInline
  check(not (block and block:IsShown()), "no profit figures before a recipe is selected")
  MOCK.trade.selected = 1; MOCK.advance(1)
  block = _G.LevelingCodexCraftProfitInline
  local card = _G.LevelingCodexCraftProfit
  check(block and block:IsShown() and not (card and card:IsShown()), "the figures sit inside the window, no card beside it")
  check(block:GetParent() == child, "inside the details pane")
  local _, rel, relPoint = block:GetPoint(1)
  check(rel == TradeSkillReagent3 and relPoint == "BOTTOMLEFT", "under the last row of reagents")
  local t = MOCK.textUnder(block)
  check(t:find("Sells for, after the 5% cut", 1, true) and t:find("Materials", 1, true), "the elixir's price and its materials")
  check(t:find("Craft it", 1, true) and t:find("For all 3 your bags make", 1, true), "9000 after the cut beats 4080: craft it, and all 3")
  check(block:IsMouseEnabled() ~= true, "the block never takes the mouse or the controller")
  ns.auction.record(8949, "Elixir of Agility", 3000, 12); MOCK.advance(1)
  t = MOCK.textUnder(block)
  check(t:find("Sell the materials", 1, true), "a cheap elixir is a loss")
  TradeSkillReagent3:Hide(); MOCK.advance(1)
  _, rel = block:GetPoint(1)
  check(rel == TradeSkillReagent1, "two reagents: under the first row")
  TradeSkillReagent3:Show()
  MOCK.trade.selected = 2; MOCK.advance(1)
  t = block:IsShown() and MOCK.textUnder(block) or ""
  check(t:find("Scan the auction house", 1, true) or t:find("No price yet", 1, true), "an unpriced item asks for a scan")
  -- no auction price, but a vendor buys it: judged against the vendor
  MOCK.itemIDs["Stonescale Oil"] = 13423
  ns.auction.record(13422, "Stonescale Eel", 5, 20); MOCK.advance(1)
  t = MOCK.textUnder(block)
  check(t:find("A vendor pays", 1, true) and t:find("judged against the vendor", 1, true), "a vendor price stands in for a missing auction price")
  ns.db().noCraftProfit = true; MOCK.advance(1)
  check(not block:IsShown(), "the setting turns the figures off")
  ns.db().noCraftProfit = nil; MOCK.advance(1)
  check(block:IsShown(), "and back on")
  -- a window whose reagent frames we can't find: the card below it, with every material
  for i = 1, 8 do _G["TradeSkillReagent" .. i]:Hide() end
  MOCK.trade.selected = 1; MOCK.advance(1)
  card = _G.LevelingCodexCraftProfit
  t = card and card:IsShown() and MOCK.textUnder(card) or ""
  check(not block:IsShown() and t:find("Elixir of Agility", 1, true) and t:find("Leaded Vial (vendor)", 1, true),
    "no reagent frames: the card below the window")
  check(card.icon and card.icon:GetTexture() ~= nil and card:IsMouseEnabled() ~= true, "the card's icon, no mouse")
  closeCraft()
  check(not card:IsShown() and not block:IsShown(), "everything hides with the window")
end

function S.craftLeatherworking()
  MOCK.trade.line, MOCK.trade.rank, MOCK.trade.max = "Leatherworking", 235, 300
  MOCK.trade.recipes = { { "Nightscape Pants", "easy", 0 } }
  MOCK.trade.layout()
  openCraft()
  local hint, trace = LevelingCodexCraftHint, LevelingCodexCraftTrace
  check(hint and hint:IsShown() and MOCK.textUnder(hint):find("Wicked Leather Gauntlets"), "Leatherworking hint")
  local status = MOCK.textUnder(hint)
  check(status:find("Recipe not learned") and status:find("Leonard Porter") and status:find("Western Plaguelands")
    and not status:find("Werg Thickblade"), "missing Leatherworking recipe names your faction's pattern vendor")
  MOCK.trade.recipes[2] = { "Wicked Leather Gauntlets", "optimal", 3 }
  MOCK.trade.layout(); MOCK.advance(1)
  local _, row = trace:GetPoint(1)
  check(trace:IsShown() and row == TradeSkillSkill2 and MOCK.trade.selected == 0 and MOCK.trade.offset == 0,
    "Leatherworking trace leaves the recipe list alone")
  MOCK.trade.line, MOCK.trade.rank, MOCK.trade.max = "Skinning", 20, 75
  MOCK.trade.recipes = { { "Camp Chair", "optimal", 3 } }
  MOCK.trade.layout(); MOCK.advance(1)
  check(hint:IsShown() and not trace:IsShown() and MOCK.textUnder(hint):find("Skin starter beasts", 1, true),
    "switching to Skinning replaces the recipe trace with gathering advice")
  closeCraft()
end

function S.craftTrace()
  if not craftReady() then return end
  MOCK.setSkill("Blacksmithing", 97, 150)
  openCraft()
  local tr, h = _G.LevelingCodexCraftTrace, _G.LevelingCodexCraftHint
  check(h and h:IsShown(), "card beside the crafting window")
  local text = MOCK.textUnder(h)
  check(text:find("Rough Bronze Leggings") and text:find("About 3 crafts to skill 100") and text:find("Materials for 4 crafts"), "card text")
  check(text:find("Orange"), "live colour on the card")
  check(tr and tr:IsShown(), "row traced")
  local _, rel = tr:GetPoint(1)
  check(rel == TradeSkillSkill4, "trace on the Rough Bronze Leggings row (its text has a colour code and a count)")
  closeCraft()
  check(not tr:IsShown() and not h:IsShown(), "trace and card hide with the window")
end

function S.craftGathering()
  openCraft()
  local hint, trace = LevelingCodexCraftHint, LevelingCodexCraftTrace
  check(hint and hint:IsShown() and trace and trace:IsShown(), "crafting guide before switching professions")
  for _, profession in ipairs({
    { "Mining", 80, 150, "Silver Vein", "Rock Garden" },
    { "Mining", 185, 225, "Mithril Deposit" },
    { "Herbalism", 20, 75, "Peacebloom", "Incense Candle" },
    { "Fishing", 150, 225, "Fish at Booty Bay or Tidefury Cove", "Fishing Rack" },
    { "Skinning", 170, 225, "Skin yetis and worgen", "Field Guide" },
  }) do
    MOCK.trade.line, MOCK.trade.rank, MOCK.trade.max = unpack(profession, 1, 3)
    MOCK.trade.recipes = profession[5] and { { profession[5], "optimal", 2 } } or {}
    MOCK.trade.layout()
    MOCK.advance(0.6)
    check(hint:IsShown() and not trace:IsShown() and MOCK.textUnder(hint):find(profession[4], 1, true),
      profession[1] .. " provides gathering advice without outlining a camp recipe")
  end
  closeCraft()
  TradeSkillFrame:Show(); MOCK.advance(0.6)
  check(hint:IsShown(), "a gathering-only window may open without a crafting event")
  TradeSkillFrame:Hide()
  check(not hint:IsShown(), "gathering hint closes with the window")
end

function S.craftProfessionBook()
  MOCK.setSkill("Mining", 185, 225)
  MOCK.setSkill("Fishing", 150, 225)
  MOCK.professionSpells = { "Fishing", "Mining", "Heroic Strike" }
  local tip = GameTooltip
  tip:SetOwner(UIParent, "ANCHOR_RIGHT")
  tip:SetSpellBookItem(1, "spell")
  local function lines() return table.concat(tip._lines, "\n") end
  check(lines():find("Fishing 150 / 225", 1, true) and lines():find("Tidefury Cove", 1, true), "Fishing's native profession tooltip")
  tip:SetSpellBookItem(2, "spell")
  check(lines():find("Mithril Deposit", 1, true) and not lines():find("Tidefury Cove", 1, true), "switching tooltips replaces the advice")
  local spellBook = C_SpellBook
  C_SpellBook = { GetSpellBookItemName = function() return "Find Minerals" end }
  tip:SetSpellBookItem(2, 0)
  check(lines():find("Mining 185 / 225", 1, true), "the modern spellbook's tracking spell identifies Mining")
  C_SpellBook = spellBook
  tip:SetSpellBookItem(3, "spell")
  check(lines() == "Heroic Strike", "ordinary spell tooltips are untouched")
  LevelingCodexDB.noCraftGuide = true
  tip:SetSpellBookItem(1, "spell")
  check(lines() == "Fishing", "profession hints follow the setting")
  LevelingCodexDB.noCraftGuide = nil
  tip:Hide()
end

function S.craftNotLearned()
  if not craftReady() then return end
  table.remove(MOCK.trade.recipes, 4); MOCK.trade.layout()
  openCraft()
  check(MOCK.textUnder(LevelingCodexCraftHint):find("Recipe not learned"), "not learned")
  check(not LevelingCodexCraftTrace:IsShown(), "nothing to trace")
  closeCraft()
  table.insert(MOCK.trade.recipes, { "Rough Bronze Leggings", "optimal", 4 })
  MOCK.trade.layout()
end

function S.craftGrey()
  if not craftReady() then return end
  MOCK.trade.recipes[4][2] = "trivial"; MOCK.trade.layout()
  openCraft()
  check(MOCK.textUnder(LevelingCodexCraftHint):find("Next in the guide: Heavy Grinding Stone"), "grey: move on")
  closeCraft()
  MOCK.trade.recipes[4][2] = "optimal"; MOCK.trade.layout()
end

function S.craftScrolled()
  if not craftReady() then return end
  for i = 1, 10 do table.insert(MOCK.trade.recipes, 1, { "Filler " .. i, "trivial", 0 }) end
  MOCK.trade.offset = 0
  MOCK.trade.layout()
  openCraft()
  local h = LevelingCodexCraftHint
  check(h:IsShown() and not LevelingCodexCraftTrace:IsShown(), "card without a trace when the row is off screen")
  check(MOCK.textUnder(h):lower():find("scroll to the recipe.", 1, true), "the card says to scroll to it")
  MOCK.trade.offset = 11; MOCK.trade.layout() -- the player scrolls to it
  MOCK.advance(2.3)
  check(LevelingCodexCraftTrace:IsShown(), "traced once the player scrolls to it")
  check(MOCK.trade.selected == 0, "nothing selected for the player")
  closeCraft()
  for _ = 1, 10 do table.remove(MOCK.trade.recipes, 1) end
  MOCK.trade.offset = 0
  MOCK.trade.layout()
end

-- Reported in game: on the controller the crafting list wouldn't scroll once the card came up, then
-- the game crashed. The guide selected the recipe, scrolled the list and clicked its row by itself
-- (and offered Show it to do the same). The crafting window is the player's: the guide only reads
-- it and outlines the row when it's in view.
function S.craftHandsOff()
  if not craftReady() then return end
  for i = 1, 10 do table.insert(MOCK.trade.recipes, 1, { "Filler " .. i, "trivial", 0 }) end
  local touched, restore = {}, {}
  local function spy(t, k, label)
    local f = t and t[k]
    if type(f) ~= "function" then return end
    t[k] = function(...) touched[#touched + 1] = label; return f(...) end
    restore[#restore + 1] = function() t[k] = f end
  end
  local box = MOCK.trade.box
  if box then box.ScrollToElementDataByPredicate = MOCK.trade.scrollToPredicate end
  spy(_G, "SelectTradeSkill", "SelectTradeSkill")
  spy(_G, "FauxScrollFrame_SetOffset", "FauxScrollFrame_SetOffset")
  spy(_G, "TradeSkillFrame_Update", "TradeSkillFrame_Update")
  spy(C_TradeSkillUI, "OpenRecipe", "C_TradeSkillUI.OpenRecipe")
  spy(box, "SetScrollPercentage", "SetScrollPercentage")
  spy(box, "ScrollToElementDataByPredicate", "ScrollToElementDataByPredicate")
  for i, b in ipairs(MOCK.trade.rows) do spy(b, "Click", "row " .. i .. " Click") end
  for _, pad in ipairs({ true, false }) do
    local who = pad and "controller" or "mouse"
    MOCK.gamepad, MOCK.gamepadUI = pad or nil, pad or nil
    MOCK.trade.offset, MOCK.trade.selected = 0, 0
    MOCK.trade.layout()
    for k in pairs(touched) do touched[k] = nil end
    openCraft()
    MOCK.advance(3)
    check(#touched == 0, who .. ": the guide never drives the crafting window (" .. table.concat(touched, ", ") .. ")")
    check(MOCK.trade.offset == 0 and MOCK.trade.selected == 0, who .. ": the list stays where the player left it")
    local h = LevelingCodexCraftHint
    local text = h and h:IsShown() and MOCK.textUnder(h) or ""
    local instruction = C_TradeSkillUI and "Check filters or scroll to the recipe." or "Scroll to the recipe."
    check(text:find(instruction, 1, true), who .. ": the card says where to find the recipe")
    check(not text:find("Show it"), who .. ": no Show it button")
    closeCraft()
  end
  MOCK.gamepad, MOCK.gamepadUI = nil, nil
  for _, undo in ipairs(restore) do undo() end
  if box then box.ScrollToElementDataByPredicate = nil end
  for _ = 1, 10 do table.remove(MOCK.trade.recipes, 1) end
  MOCK.trade.offset, MOCK.trade.selected = 0, 0
  MOCK.trade.layout()
end

-- The crafting guide turned off in Settings: nothing over the crafting window.
function S.craftGuideOff()
  if not craftReady() then return end
  LevelingCodexDB.noCraftGuide = true
  openCraft()
  check(not (LevelingCodexCraftHint and LevelingCodexCraftHint:IsShown()), "no card when turned off")
  closeCraft()
  LevelingCodexDB.noCraftGuide = nil
end

-- The Mining (smelting) window at 80: Smelt Silver is the one that still gives points.
function S.craftSmelting()
  if not craftReady() then return end
  MOCK.setSkill("Mining", 80, 150)
  local saved = { MOCK.trade.line, MOCK.trade.rank, MOCK.trade.max, MOCK.trade.recipes, MOCK.trade.offset }
  MOCK.trade.line, MOCK.trade.rank, MOCK.trade.max, MOCK.trade.offset = "Mining", 80, 150, 0
  MOCK.trade.recipes = { { "Smelt Copper", "trivial", 9 }, { "Smelt Tin", "trivial", 2 }, { "Smelt Silver", "optimal", 3 },
                         { "Smelt Bronze", "medium", 1 } }
  MOCK.trade.layout()
  openCraft()
  local text = MOCK.textUnder(LevelingCodexCraftHint)
  check(text:find("MINING  80 / 150", 1, true) and text:find("Smelt Silver") and
    text:find("About 20 crafts to skill 100"), "smelting card")
  local _, rel = LevelingCodexCraftTrace:GetPoint(1)
  check(LevelingCodexCraftTrace:IsShown() and rel == TradeSkillSkill3, "Smelt Silver row traced")
  closeCraft()
  MOCK.trade.line, MOCK.trade.rank, MOCK.trade.max, MOCK.trade.recipes, MOCK.trade.offset = unpack(saved)
  MOCK.trade.layout()
end

-- The class trainer card: the guide's spells you can learn now, their cost, what else is on offer.
function S.classTrainer()
  MOCK.level = 8
  local window = CreateFrame("Frame", "ClassTrainerFrame", UIParent)
  window:SetSize(384, 512)
  window:Show()
  MOCK.trainer = { { "Heroic Strike", rank = "Rank 2", cost = 200 }, { "Hamstring", rank = "Rank 1", cost = 300 },
    { "Thunder Clap", rank = "Rank 1", category = "used" }, { "Parry", cost = 100 },
    { "Rend", rank = "Rank 2", category = "unavailable", cost = 600 } }
  MOCK.money = 400
  MOCK.event("TRAINER_SHOW")
  local card = _G.LevelingCodexTrainerHint
  if MOCK.minimal then
    check(not (card and card:IsShown()), "no trainer card without the trainer APIs")
    return
  end
  check(card and card:IsShown(), "the class trainer gets a card")
  check(questText(card, "Train 2 spells  -  5s") and questText(card, "Heroic Strike (Rank 2), Hamstring (Rank 1)"),
    "the card lists the guide's spells to train now and their cost")
  check(questText(card, "Also here, not in the guide: Parry.") and questText(card, "You have 4s: 1s short"),
    "the card names other spells on offer and says when money is short")
  check(not questText(card, "Rend"), "spells the trainer can't teach yet are left out")
  hover(card)
  MOCK.trainer[1].category = "used"
  MOCK.event("TRAINER_UPDATE")
  check(questText(card, "Train 1 spell  -  3s"), "the card updates as you train")
  MOCK.trainer[2].category = "used"
  MOCK.event("TRAINER_UPDATE")
  check(questText(card, "Nothing from the guide to train") and questText(card, "Next visit: level 10"),
    "with the guide's spells trained the card points to the next visit")
  MOCK.chat = {}
  slash("debug")
  check(chatHas("class trainer: yes, guide spells now: 0"), "/codex debug reports the class trainer")
  MOCK.event("TRAINER_CLOSED")
  check(not card:IsShown(), "closing the trainer hides the card")
  MOCK.tradeskillTrainer = true
  MOCK.event("TRAINER_SHOW")
  check(not card:IsShown(), "profession trainers get no class card")
  MOCK.tradeskillTrainer = false
  LevelingCodexDB.noTrainerGuide = true
  MOCK.event("TRAINER_SHOW")
  check(not card:IsShown(), "the setting turns the card off")
end

-- A profession trainer: the card lists the next rank when you can train it and the route recipes this
-- trainer teaches up to your cap, and names where the next one it doesn't teach comes from.
function S.profTrainer()
  MOCK.level = 30
  MOCK.setSkill("Blacksmithing", 97, 150); MOCK.advance(1.2)
  local window = CreateFrame("Frame", "ClassTrainerFrame", UIParent)
  window:SetSize(384, 512)
  window:Show()
  MOCK.tradeskillTrainer = true
  MOCK.trainer = {
    { "Rough Bronze Leggings", "Blacksmithing", 95, category = "used" },
    { "Heavy Grinding Stone", "Blacksmithing", 100, category = "unavailable", cost = 500 },
    { "Iron Buckle", "Blacksmithing", 125, category = "unavailable", cost = 800 },
    { "Bronze Warhammer", "Blacksmithing", 100, category = "unavailable", cost = 900 },
    { "Silver Rod", "Blacksmithing", 100, cost = 300 },
    { "Blacksmithing", "Blacksmithing", 125, rank = "Expert", category = "unavailable", cost = 10000 },
  }
  MOCK.money = 1000
  MOCK.event("TRAINER_SHOW")
  local card = _G.LevelingCodexTrainerHint
  if MOCK.minimal then
    check(not (card and card:IsShown()), "no trainer card without the trainer APIs")
    return
  end
  check(card and card:IsShown() and questText(card, "PROFESSION TRAINER"), "a profession trainer gets its own card")
  check(questText(card, "Nothing to learn here yet") and
    questText(card, "Next here: Heavy Grinding Stone at 100, Bronze Warhammer at 100, Iron Buckle at 125"),
    "before the skill is there it says what this trainer teaches next")
  check(questText(card, "Expert Blacksmithing at skill 125 and level 20"), "and when the next rank opens")
  check(questText(card, "Not taught here: Green Iron Bracers (learn at 140): Learn from Bengus Deepforge in Ironforge"),
    "and where the route's next recipe this trainer lacks comes from")
  check(not questText(card, "Silver Rod"), "recipes off the route are left out")
  MOCK.setSkill("Blacksmithing", 100, 150); MOCK.advance(1.2)
  MOCK.trainer[2].category, MOCK.trainer[4].category = "available", "available"
  MOCK.event("TRAINER_UPDATE")
  check(questText(card, "Learn 2 recipes  -  14s") and questText(card, "Heavy Grinding Stone (100-112), Bronze Warhammer (129-140)"),
    "what to learn now for the route, and the cost")
  check(questText(card, "You have 10s: 4s short"), "and when money is short")
  MOCK.trainer[2].category, MOCK.trainer[4].category = "used", "used"
  MOCK.setSkill("Blacksmithing", 125, 150); MOCK.advance(1.2)
  MOCK.trainer[3].category, MOCK.trainer[6].category = "available", "available"
  MOCK.money = 100000
  MOCK.event("TRAINER_UPDATE")
  check(questText(card, "Train Expert + 1 recipe  -  1g 8s") and questText(card, "Expert Blacksmithing (to 225), Iron Buckle (125-129)"),
    "the next rank comes first")
  MOCK.chat = {}
  slash("debug")
  check(chatHas("profession trainer: Blacksmithing, route items now: 2"), "/codex debug reports the profession trainer")
  table.remove(MOCK.trainer, 6)
  MOCK.event("TRAINER_UPDATE")
  check(questText(card, "Expert Blacksmithing isn't listed here: Bengus Deepforge"), "a rank this trainer doesn't teach points to one who does")
  LevelingCodexDB.noTrainerGuide = true
  MOCK.event("TRAINER_SHOW")
  check(card:IsShown(), "the class trainer setting leaves the profession card alone")
  LevelingCodexDB.noTrainerGuide, LevelingCodexDB.noProfTrainer = nil, true
  MOCK.event("TRAINER_SHOW")
  check(not card:IsShown(), "Settings > Trainers turns the profession card off")
  LevelingCodexDB.noProfTrainer = nil
  MOCK.removeSkill("Blacksmithing"); MOCK.advance(1.2)
  MOCK.trainer = { { "Blacksmithing", nil, nil, rank = "Apprentice", cost = 10 } }
  MOCK.event("TRAINER_SHOW")
  check(questText(card, "Start Blacksmithing here") and questText(card, "Professions > Other guides"),
    "a profession you don't have yet points to its guide")
  MOCK.event("TRAINER_CLOSED")
  check(not card:IsShown(), "closing the trainer hides the card")
  MOCK.tradeskillTrainer = false
end

-- Vendor: greys sell one by one when a vendor opens, guide items and the Hearthstone are kept.
function S.vendorJunk()
  for _, section in ipairs(LevelingCodexQuests.ALLIANCE.sections) do
    if section.id == "northshire" then
      table.insert(section.steps, 1, { type = "collect", item = 3301, count = 1, name = "Kept Fang", text = "Keep it." })
    end
  end
  S.login()
  MOCK.money = 0
  MOCK.bagItems = {
    { name = "Broken Fang", id = 3300, quality = 0, level = 1, sell = 12, count = 3 },
    { name = "Linen Cloth", id = 2589, quality = 1, level = 1, sell = 13 },
    { name = "Kept Fang", id = 3301, quality = 0, level = 1, sell = 5 },
    { name = "Hearthstone", id = 6948, quality = 0, level = 1, sell = 5 },
    { name = "Odd Rag", id = 3302, quality = 0, level = 1, sell = 4, loaded = false },
    { name = "Torn Ear", id = 3303, quality = 0, level = 1, sell = 0 },
    { name = "Chipped Claw", id = 3304, quality = 0, level = 1, sell = 7 },
  }
  MOCK.openMerchant({ items = {} })
  if MOCK.minimal then
    MOCK.advance(2)
    check(#MOCK.sold == 0, "no selling without the container APIs")
    return
  end
  MOCK.advance(0.2)
  check(#MOCK.sold == 1 and MOCK.sold[1][1] == 3300, "the first grey sells right after the vendor opens")
  MOCK.bagItems[7] = { name = "Silk Cloth", id = 4306, quality = 1, level = 1, sell = 150 }
  MOCK.advance(2)
  check(#MOCK.sold == 1, "a slot that changed since the scan is skipped (Silk Cloth stays)")
  check(MOCK.money == 36 and chatHas("Sold 1 grey item for 36c%."), "one chat line with the total")
  MOCK.closeMerchant()
  MOCK.bagItems = { { name = "Broken Fang", id = 3300, quality = 0, level = 1, sell = 12 },
    { name = "Chipped Claw", id = 3304, quality = 0, level = 1, sell = 7 } }
  MOCK.sold = {}
  MOCK.openMerchant({ items = {} })
  MOCK.advance(0.2)
  MOCK.closeMerchant()
  MOCK.advance(2)
  check(#MOCK.sold == 1 and chatHas("the vendor closed"), "closing the vendor stops the run and says so")
  MOCK.sold, MOCK.alt = {}, true
  MOCK.openMerchant({ items = {} })
  MOCK.advance(2)
  check(#MOCK.sold == 0, "Alt holds selling back")
  MOCK.alt = false
  MOCK.closeMerchant()
  LevelingCodexDB.noAutoSell = true
  MOCK.openMerchant({ items = {} })
  MOCK.advance(2)
  check(#MOCK.sold == 0, "Settings can turn selling off")
end

-- The owner's report "auto sell junk did not" (the repair worked): WoW: Forever, like retail, reads
-- item info through C_Item.GetItemInfo, and the junk scan only asked the old global GetItemInfo, so
-- no grey had a price. The scenarios after this one run without the global.
function S.noGlobalItemInfo()
  GetItemInfo = nil
end

-- The owner's report "says i need 10 peacebloom have 0, i have 10 in my bag": WoW: Forever, like
-- retail, counts items through C_Item.GetItemCount, and the Shopping tab (and the profession
-- guides) asked only the old global. The scenarios after this one run without the global.
function S.noGlobalItemCount()
  GetItemCount = nil
end

-- Vendor: repairs with your own money once the junk money is in, or says it's short.
function S.vendorRepair()
  S.login()
  if MOCK.minimal then return end
  MOCK.money = 150
  MOCK.bagItems = { { name = "Broken Fang", id = 3300, quality = 0, level = 1, sell = 100 } }
  MOCK.openMerchant({ items = {}, canRepair = true, repairCost = 210 })
  MOCK.advance(2)
  check(MOCK.repaired == 210 and chatHas("Repaired for 2s 10c%."), "repairs after the junk money comes in")
  MOCK.closeMerchant()
  MOCK.repaired, MOCK.money, MOCK.bagItems = nil, 100, {}
  MOCK.openMerchant({ items = {}, canRepair = true, repairCost = 210 })
  MOCK.advance(1)
  check(not MOCK.repaired and chatHas("Not enough money to repair %(2s 10c%)%."), "says when money is short")
  MOCK.closeMerchant()
  MOCK.money, MOCK.alt = 1000, true
  MOCK.openMerchant({ items = {}, canRepair = true, repairCost = 210 })
  MOCK.advance(1)
  check(not MOCK.repaired, "Alt holds repairing back")
  MOCK.alt = false
  MOCK.closeMerchant()
  LevelingCodexDB.noAutoRepair = true
  MOCK.openMerchant({ items = {}, canRepair = true, repairCost = 210 })
  MOCK.advance(1)
  check(not MOCK.repaired, "Settings can turn repairing off")
end

-- Vendor, the owner's report "auto repair didn't work": Forever fires MERCHANT_SHOW before the
-- vendor window shows (MOCK.merchantLate). The greys still sell and the repair still runs once the
-- window is there, and /codex debug says what the last visit did.
function S.vendorLateWindow()
  S.login()
  MOCK.money, MOCK.merchantLate = 150, 0.4
  MOCK.bagItems = { { name = "Broken Fang", id = 3300, quality = 0, level = 1, sell = 100 } }
  MOCK.openMerchant({ items = {}, canRepair = true, repairCost = 210 })
  MOCK.advance(3)
  check(#MOCK.sold == 1 and MOCK.sold[1][1] == 3300, "the grey sells once the late window shows")
  check(MOCK.repaired == 210 and chatHas("Repaired for 2s 10c%."), "and the repair follows")
  MOCK.chat = {}
  slash("debug")
  check(chatHas("vendor: last visit: window .* after MERCHANT_SHOW; sold 1 grey item for 1s; repaired for 2s 10c"),
    "debug says what the last visit did")
  MOCK.closeMerchant()
  MOCK.repaired, MOCK.money, MOCK.bagItems = nil, 1000, {}
  MOCK.openMerchant({ items = {}, canRepair = true, repairCost = 210 })
  MOCK.advance(1)
  check(MOCK.repaired == 210, "with nothing to sell the repair runs once the window shows")
  MOCK.closeMerchant()
  MOCK.repaired, MOCK.sold = nil, {}
  MOCK.bagItems = { { name = "Broken Fang", id = 3300, quality = 0, level = 1, sell = 100 } }
  MOCK.openMerchant({ items = {}, canRepair = true, repairCost = 210 })
  MOCK.advance(0.2)
  MOCK.closeMerchant()
  MOCK.advance(2)
  check(#MOCK.sold == 0 and not MOCK.repaired, "a vendor closed before its window showed gets nothing")
  MOCK.chat = {}
  slash("debug")
  check(chatHas("vendor: last visit: closed before its window showed"), "and debug says so")
  MOCK.money, MOCK.alt = 1000, true
  MOCK.openMerchant({ items = {}, canRepair = true, repairCost = 210 })
  MOCK.advance(1)
  MOCK.chat = {}
  slash("debug")
  check(not MOCK.repaired and chatHas("vendor: last visit: .*held back %(Alt%)"), "debug names what held it back")
  MOCK.alt, MOCK.merchantLate = false, nil
  MOCK.closeMerchant()
end

-- Vendor: a card lists what your coming steps need from this vendor, with one Buy button.
function S.vendorShopping()
  for _, section in ipairs(LevelingCodexQuests.ALLIANCE.sections) do
    if section.id == "northshire" then
      table.insert(section.steps, 2, { type = "buy", item = 3713, count = 3, name = "Soothing Spices",
        text = "Buy 3 Soothing Spices.", map = 1429, x = 48, y = 43 })
      table.insert(section.steps, 3, { type = "buy", item = 159, count = 5, name = "Refreshing Spring Water",
        text = "Buy 5 Refreshing Spring Water.", map = 1429, x = 48, y = 43 })
    end
  end
  S.login()
  if MOCK.minimal then
    MOCK.openMerchant({ items = {} })
    MOCK.advance(1)
    check(not (_G.LevelingCodexShopCard and _G.LevelingCodexShopCard:IsShown()), "no card without the merchant API")
    return
  end
  MOCK.money = 1000
  local spices = { id = 3713, name = "Soothing Spices", price = 50, per = 1, stock = -1, maxStack = 20 }
  MOCK.openMerchant({ items = { { id = 4540, name = "Tough Hunk of Bread", price = 5 }, spices } })
  MOCK.advance(0.5)
  local card = _G.LevelingCodexShopCard
  check(card and card:IsShown() and questText(card, "3 x Soothing Spices"), "the card lists a coming step's item")
  check(not questText(card, "Hunk of Bread"), "items no step needs are left out")
  click(card, "Buy for 1s 50c")
  check(#MOCK.bought == 1 and MOCK.bought[1][1] == 3713 and MOCK.bought[1][2] == 3, "Buy buys the count")
  check(chatHas("Bought 3 Soothing Spices for 1s 50c%."), "chat says what it bought")
  MOCK.event("BAG_UPDATE_DELAYED")
  check(not card:IsShown(), "the card hides once nothing is left to buy")
  MOCK.closeMerchant()
  -- The water step: 5 at 25c is 1s 25c.
  local water = { id = 159, name = "Refreshing Spring Water", price = 25, per = 1, stock = -1 }
  MOCK.bought, MOCK.money = {}, 100
  MOCK.openMerchant({ items = { water } })
  MOCK.advance(0.5)
  check(findButton(card, function(l) return l == "Need 25c more" end), "short of gold: the button says how much")
  click(card, "Need 25c more")
  check(#MOCK.bought == 0, "and buys nothing")
  MOCK.closeMerchant()
  water.stock, MOCK.money = 2, 1000
  MOCK.openMerchant({ items = { water } })
  MOCK.advance(0.5)
  check(questText(card, "only 2 in stock"), "limited stock is noted")
  click(card, "Buy for 50c")
  check(MOCK.bought[1][2] == 2, "and only the stock is bought")
  MOCK.closeMerchant()
  check(not card:IsShown(), "closing the vendor hides the card")
end

-- Vendor: the shopping card also offers what your current profession steps need from this vendor:
-- materials (a part's own materials), a tool, the rod you lack; never what a later step needs.
function S.vendorProfSupplies()
  S.login()
  MOCK.setSkill("Tailoring", 40, 75)
  MOCK.setSkill("Engineering", 30, 75)
  MOCK.advance(1.2)
  MOCK.money = 100000
  MOCK.bags = { ["Coarse Thread"] = 5 }
  local thread = { id = 2320, name = "Coarse Thread", price = 10, per = 1, stock = -1, maxStack = 200 }
  local hammer = { id = 5956, name = "Blacksmith Hammer", price = 16 }
  MOCK.openMerchant({ items = { thread, { id = 2321, name = "Fine Thread", price = 100 }, hammer,
    { id = 2604, name = "Red Dye", price = 50 } } })
  MOCK.advance(0.5)
  local card = _G.LevelingCodexShopCard
  if MOCK.minimal then
    check(not (card and card:IsShown()), "no card without the merchant API")
    return
  end
  check(card and card:IsShown() and questText(card, "34 x Coarse Thread") and questText(card, "for Linen Belt (Tailoring)"),
    "the card offers the thread your step's crafts still need (39, you have 5)")
  check(questText(card, "1 x Blacksmith Hammer") and questText(card, "for Handful of Copper Bolts (Engineering)"),
    "and the tool your Engineering step needs")
  check(not questText(card, "Fine Thread") and not questText(card, "Red Dye"), "nothing a later step needs")
  click(card, "Buy for 3s 56c")
  check(#MOCK.bought == 2 and MOCK.bought[1][1] == 2320 and MOCK.bought[1][2] == 34 and MOCK.bought[2][1] == 5956,
    "one click buys them")
  MOCK.closeMerchant()
  MOCK.bought, MOCK.bags = {}, { ["Coarse Thread"] = 39, ["Blacksmith Hammer"] = 1 }
  MOCK.openMerchant({ items = { thread, hammer } })
  MOCK.advance(0.5)
  check(not card:IsShown(), "with the thread and the hammer in your bags there's nothing to buy")
  MOCK.closeMerchant()
  MOCK.removeSkill("Tailoring"); MOCK.removeSkill("Engineering")
  MOCK.setSkill("Enchanting", 12, 75); MOCK.advance(1.2)
  MOCK.bags = {}
  local rod = { id = 6217, name = "Copper Rod", price = 124 }
  local mote = { id = 1245321, name = "Mote of Magic", price = 40 }
  MOCK.openMerchant({ items = { rod, mote } })
  MOCK.advance(0.5)
  check(questText(card, "1 x Copper Rod") and questText(card, "1 x Mote of Magic") and
    questText(card, "for Runed Copper Rod (Enchanting)"), "without the rod your step needs, the card offers its materials")
  check(not questText(card, "9 x Mote of Magic"), "the step's own Motes are made from Strange Dust, not bought")
  MOCK.closeMerchant()
  LevelingCodexDB.noProfShop = true
  MOCK.openMerchant({ items = { rod, mote } })
  MOCK.advance(0.5)
  check(not card:IsShown(), "Settings > Vendor > Include profession supplies turns it off")
  MOCK.closeMerchant()
  LevelingCodexDB.noProfShop = nil
end

-- Stats: XP, gold by source, activity and zone time, counted per level and saved.
local STATS_MAPS = { [1429] = { name = "Elwynn Forest", mapType = 3, parentMapID = 1415 },
  [12] = { name = "Northshire", mapType = 5, parentMapID = 1429 } }

function S.statsCounters()
  MOCK.mapInfo = STATS_MAPS
  LevelingCodexCharDB = { stats = "x" } -- a broken saved shape is replaced, not used
  S.login()
  if MOCK.minimal then MOCK.advance(2); return end
  local lvl = MOCK.level
  local st = LevelingCodexCharDB.stats
  check(type(st) == "table" and st.version == 1, "broken saved stats start fresh")
  local function L() return st.levels[lvl] end
  MOCK.setMoney(1000)
  MOCK.event("QUEST_TURNED_IN", 783, 120, 500)
  MOCK.setMoney(1500)
  check(L().goldIn.quest == 500 and L().quests == 1 and L().questXP == 120, "a turn-in: quest gold, count and XP")
  MOCK.event("LOOT_OPENED"); MOCK.setMoney(1600); MOCK.event("LOOT_CLOSED")
  check(L().goldIn.loot == 100, "money while looting is loot")
  MOCK.event("TRAINER_SHOW"); MOCK.setMoney(1400); MOCK.event("TRAINER_CLOSED")
  check(L().goldOut.training == 200, "money spent at a trainer is training")
  MOCK.setMoney(1350)
  check(L().goldOut.other == 50, "anything else is other")
  MOCK.event("CHAT_MSG_COMBAT_XP_GAIN", "Kobold Vermin dies, you gain 45 experience.")
  check(L().killXP == 45 and L().kills == 1, "a kill's XP and count")
  MOCK.event("PLAYER_DEAD")
  check(L().deaths == 1 and st.totals.deaths == 1, "a death")
  MOCK.event("UNIT_SPELLCAST_SUCCEEDED", "player", "cast-1", 8690)
  check(st.totals.hearths == 1, "a hearthstone use")
  check(not next(MOCK.events.UNIT_SPELLCAST_SUCCEEDED or {}),
    "spell casts are watched for you only, not every unit around you")
  MOCK.event("UNIT_SPELLCAST_SUCCEEDED", "party1", "cast-2", 8690)
  check(st.totals.hearths == 1, "a party member's hearthstone doesn't count as yours")
  MOCK.event("TIME_PLAYED_MSG", 3600, 600)
  check(st.played.total == 3600 and st.played.level == 600, "/played is remembered")
  local before = L().seconds
  MOCK.advance(3)
  check(L().seconds >= before + 3 and st.zones[1429] and st.zones[1429].seconds >= 3, "time goes to the level and the zone")
  MOCK.questMap = 12
  local elwynn = st.zones[1429].seconds
  MOCK.advance(2)
  check(st.zones[1429].seconds >= elwynn + 2 and not st.zones[12], "a subzone map rolls up to its zone")
  MOCK.questMap = 1429
  MOCK.bagItems = { { name = "Broken Fang", id = 3300, quality = 0, level = 1, sell = 40 } }
  MOCK.openMerchant({ items = {} })
  MOCK.advance(1)
  MOCK.closeMerchant()
  check(L().goldIn.junk == 40 and (L().goldIn.sales or 0) == 0, "the Codex's junk sales are junk, not sales")
  local z = st.zones[1429]
  check(z.goldIn == L().goldIn.quest + L().goldIn.loot + L().goldIn.junk + L().goldIn.other and z.goldIn == 1640
    and z.goldOut == 250, "gold goes to the zone you were in (" .. tostring(z.goldIn) .. " / "
    .. tostring(z.goldOut) .. ")")
  MOCK.questMap = 12
  MOCK.setMoney(MOCK.money - 30)
  check(z.goldOut == 280 and not st.zones[12], "gold in a subzone goes to its zone")
  MOCK.questMap = 1429
  local old = { seconds = 60, xp = 0, quests = 0, name = "Westfall" }
  st.zones[1436] = old -- a zone saved before zones kept gold
  MOCK.questMap = 1436
  MOCK.mapInfo[1436] = { name = "Westfall", mapType = 3, parentMapID = 1415 }
  MOCK.setMoney(MOCK.money + 5)
  check(old.goldIn == 5 and old.goldOut == 0, "an older zone record starts counting gold")
  MOCK.questMap = 1429
end

-- Stats: a turn-in that levels you up keeps its gold with the level you turned it in at, whichever
-- comes first, the reward's money or the level-up.
function S.statsLevelUp()
  MOCK.money = 1000 -- known at login: no early gain to move around
  S.login()
  if MOCK.minimal then return end
  local st, lvl = LevelingCodexCharDB.stats, MOCK.level
  local function gold(level, key)
    local l = st.levels[level]
    return l and l.goldIn[key] or 0
  end
  -- the turn-in, the level-up, then its money
  MOCK.event("QUEST_TURNED_IN", 783, 120, 500)
  MOCK.level = lvl + 1
  MOCK.event("PLAYER_LEVEL_UP", lvl + 1)
  MOCK.setMoney(1500)
  check(gold(lvl, "quest") == 500 and gold(lvl + 1, "quest") == 0,
    "the reward stays with the level it was earned at (" .. gold(lvl, "quest") .. " / " .. gold(lvl + 1, "quest") .. ")")
  -- the money, the level-up, then the turn-in
  MOCK.setMoney(1800)
  MOCK.level = lvl + 2
  MOCK.event("PLAYER_LEVEL_UP", lvl + 2)
  MOCK.event("QUEST_TURNED_IN", 33, 100, 300)
  check(gold(lvl + 1, "quest") == 300 and gold(lvl + 1, "other") == 0 and gold(lvl + 2, "other") == 0
    and gold(lvl + 2, "quest") == 0, "money that came first moves to quest rewards at its own level")
  -- the level-up its XP caused, then the turn-in, then its money
  MOCK.advance(3)
  MOCK.level, MOCK.xp = lvl + 3, 40
  MOCK.event("PLAYER_LEVEL_UP", lvl + 3)
  MOCK.event("QUEST_TURNED_IN", 18, 200, 700)
  MOCK.setMoney(2500)
  check(gold(lvl + 2, "quest") == 700 and gold(lvl + 3, "quest") == 0,
    "a level-up just before its own turn-in still files the reward at the level it finished")
end

-- The Stats tab: tiles, level splits with bars, gold earned and spent, activity tiles and zones, a
-- session/character switch; two clicks reset.
function S.statsTab()
  MOCK.mapInfo, MOCK.money = STATS_MAPS, 1000 -- money known at login, so the reward's change is filed
  LevelingCodexCharDB = { stats = { version = 1, zones = {}, totals = { goldIn = {}, goldOut = {} },
    levels = { [MOCK.level + 1] = { seconds = 0, xp = 0, questXP = 0, killXP = 0, rested = 0, quests = 0, kills = 0,
      deaths = 0, goldIn = {}, goldOut = {} } } } } -- an empty record: drawn without dividing by zero
  S.login()
  MOCK.event("QUEST_TURNED_IN", 783, 120, 500)
  MOCK.setMoney(1500)
  MOCK.advance(2)
  slash("")
  click(win(), "Stats")
  for _, head in ipairs({ "LEVEL SPLITS", "GOLD EARNED", "GOLD SPENT", "ACTIVITY", "ZONES", "XP PER HOUR",
      "NEXT LEVEL IN", "GOLD PER HOUR" }) do
    check(questText(win(), head), "the Stats tab has " .. head)
  end
  local function seg(name) return findButton(win(), function(l) return l == name end) end
  if not MOCK.minimal then
    check(seg("This character") and seg("This character").codexOn, "the character's figures by default")
  end
  check((MOCK.minimal or questText(win(), "Quest rewards")) and not questText(win(), "Repairs"),
    "only sources that moved money (the minimal client has no GetMoney)")
  check(not MOCK.minimal or questText(win(), "Nothing yet."), "an empty column says so")
  local split = findButton(win(), function(l) return l == "Level " .. MOCK.level end)
  check(split, "each level split is hoverable")
  MOCK.fire(split, "OnEnter")
  -- (the minimal client counts nothing here, like statsCounters: only the line's shape is checked)
  check(GameTooltip._lines and GameTooltip._lines[2]
    and GameTooltip._lines[2]:find(MOCK.minimal and "Quest XP " or "Quest XP 120", 1, true),
    "hovering a split gives its XP by source")
  MOCK.fire(split, "OnLeave")
  check(MOCK.minimal or questText(win(), "Elwynn Forest"), "zones show (the minimal client has no map API)")
  check(findButton(win(), function(l) return l == "Time" end), "zones switch between time and gold")
  click(win(), "Money")
  check(questText(win(), "Earned") and questText(win(), "Spent"), "the gold view has its key")
  if not MOCK.minimal then
    local zone = findButton(win(), function(l) return l == "Zone Elwynn Forest" end)
    check(zone, "each zone's gold is hoverable")
    MOCK.fire(zone, "OnEnter")
    check(GameTooltip._lines and GameTooltip._lines[1] and GameTooltip._lines[2]
      and GameTooltip._lines[2]:find("Earned", 1, true), "hovering a zone gives earned and spent")
    MOCK.fire(zone, "OnLeave")
  end
  click(win(), "Time")
  click(win(), "This session")
  check(seg("This session").codexOn and not findButton(win(), function(l) return l == "Level " .. (MOCK.level + 1) end),
    "this session's figures leave out levels from saved sessions")
  click(win(), "This character")
  click(win(), "Reset stats")
  click(win(), "Click again to reset")
  check(LevelingCodexCharDB.stats.totals.quests == 0, "two clicks reset the saved stats")
end

-- The full feature set fits along the bottom of the window.
function S.tabRowFits()
  S.login()
  slash("")
  local frame, tabs = win(), {}
  for _, b in ipairs({ frame:GetChildren() }) do
    if b._type == "Button" and b.label and b.SetSelected then tabs[#tabs + 1] = b end
  end
  check(#tabs == 8, "eight tabs (" .. #tabs .. ")")
  local total = 0
  local anchor, _, _, left, base = tabs[1]:GetPoint()
  check(anchor == "BOTTOMLEFT" and left == 14 and base > 0, "the footer starts inside the window")
  for _, b in ipairs(tabs) do
    check(math.abs(b:GetWidth() - tabs[1]:GetWidth()) <= 1, "bottom tabs have equal widths")
    total = total + b:GetWidth()
  end
  for i = 2, #tabs do
    local _, previous, _, gap = tabs[i]:GetPoint()
    check(previous == tabs[i - 1] and gap == 3, "adjacent tabs have one consistent gap")
    total = total + gap
  end
  check(total == frame:GetWidth() - 28, "the footer spans the page width")
end

-- The Gold tab's mount fund: progress against the goal, steppers, a riding trainer's price and the
-- level-up line at the goal level.
function S.goldMountFund()
  MOCK.money = 300000 -- 30g
  MOCK.level = 38
  S.login()
  slash("")
  click(win(), "Gold")
  check(questText(win(), "MOUNT FUND") and questText(win(), "Riding at level 40"), "the Gold tab has the mount fund")
  if MOCK.minimal then
    check(questText(win(), "can't be read"), "without GetMoney it says so")
    return
  end
  check(questText(win(), "33%") and questText(win(), "60g to go"), "30g of 90g: 33% and 60g to go")
  click(win(), "Goal +")
  check(LevelingCodexDB.mountGoal == 950000 and questText(win(), "65g to go"), "Goal + adds 5g")
  click(win(), "Level -")
  check(questText(win(), "Riding at level 39"), "Level - moves the goal level")
  click(win(), "Reset goal")
  check(LevelingCodexDB.mountGoal == nil and questText(win(), "Riding at level 40"), "Reset goal goes back to the default")
  MOCK.trainer = { { "Apprentice Riding", cost = 200000 } }
  MOCK.event("TRAINER_SHOW")
  check(LevelingCodexDB.mountTraining == 200000 and chatHas("costs 20g"), "a riding trainer's price is read and said")
  MOCK.trainer = {}
  MOCK.level = 40
  MOCK.event("PLAYER_LEVEL_UP", 40)
  check(chatHas("riding fund 30g"), "the goal level's level-up says where the fund stands")
  MOCK.setMoney(1000000)
  check(questText(win(), "You have it"), "with the gold at the goal level it says go buy it")
end

-- The auction tools: quick searches for what the guide needs, a full scan, the price history and its
-- trend, tooltip lines, the sell helper (fills the price only on a click) and the Gold tab's card.
function S.auctionTools()
  local day = math.floor((1700000000 + math.floor(MOCK.time)) / 86400)
  LevelingCodexDB = LevelingCodexDB or {}
  LevelingCodexDB.auction = { version = 1, realms = { Mockrealm = { items = {
    [2592] = { name = "Wool Cloth", low = 90, med = 100, n = 4, vendor = 33, at = 1700000000 - 86400,
      days = { [day - 2] = { low = 90, med = 100 }, [day - 1] = { low = 95, med = 100 } } } } } } }
  S.login()
  MOCK.setSkill("Tailoring", 40, 75)
  MOCK.advance(1.2)
  slash("")
  click(win(), "Gold")
  check(questText(win(), "AUCTION HOUSE"), "the Gold tab has the auction house card")
  if MOCK.minimal then
    check(not _G.LevelingCodexAHPanel, "no Codex tab without the auction house API")
    return
  end
  check(questText(win(), "1 item priced on Mockrealm"), "the seeded history counts")
  GameTooltip:SetOwner(UIParent)
  GameTooltip:SetHyperlink("item:2592")
  local function tipHas(text)
    for _, line in ipairs(GameTooltip._lines or {}) do if line:find(text, 1, true) then return true end end
    return false
  end
  check(tipHas("Auction: ") and tipHas("MoneyFrame") and not tipHas("Usual") and tipHas("|cff9e9e9e(") and not tipHas("Codex prices"), "the tooltip has the Auction line in coin icons, the age on it, no heading or Usual line")
  -- the vendor price joins a tooltip that has no Sell Price line (gear on the AH), and stays out of one that has
  check(tipHas("Vendor: "), "a tooltip without the game's Sell Price line gets the vendor price")
  MOCK.tipSellLine = true
  GameTooltip:SetHyperlink("item:2592")
  check(tipHas("Sell Price") and not tipHas("Vendor: "), "the game's Sell Price line keeps the Codex's vendor line out")
  MOCK.tipSellLine = nil
  -- over a bag stack the Auction line prices the stack, like the game's Sell Price line
  do
    local slot = #MOCK.bagItems + 1
    MOCK.bagItems[slot] = { name = "Wool Cloth", id = 2592, quality = 1, level = 1, sell = 33, count = 5, class = "Trade Goods" }
    do
      local owner = CreateFrame("Button", nil, UIParent)
      owner.GetBagID = function() return 0 end
      owner.GetID = function() return slot end
      GameTooltip:SetOwner(owner)
      GameTooltip:SetHyperlink("item:2592")
      check(tipHas("(5 x "), "the Auction line prices the stack and says each")
      GameTooltip:SetOwner(UIParent)
      GameTooltip:SetHyperlink("item:2592")
      MOCK.bagItems[slot] = { empty = true }
    end
  end
  MOCK.auctions = { { id = 2589, name = "Linen Cloth", count = 20, buyout = 2000 },
    { id = 2589, name = "Linen Cloth", count = 10, buyout = 1500 },
    { id = 2592, name = "Wool Cloth", count = 5, buyout = 1000 } }
  -- the old floating card's off switch (an earlier build) must not take the tabs away, and a
  -- "*Tab*" button away from the tab row must not carry them off
  LevelingCodexDB.noAuctionCard = true
  local stray = CreateFrame("Button", "AuctionHouseFrameStrayTab", AuctionHouseFrame)
  stray:SetSize(40, 20)
  stray._left, stray._top = 2000, 600
  MOCK.openAuction()
  MOCK.advance(8)
  check(not _G.LevelingCodexAuctionCard and not _G.LevelingCodexTradeCard, "no cards float over the auction house")
  check(not _G.LevelingCodexAHPanel or not LevelingCodexAHPanel:IsShown(), "the Codex tab waits for a click")
  local searchedLinen = false
  for _, name in ipairs(MOCK.browsed) do if name == "Linen Cloth" then searchedLinen = true end end
  check(searchedLinen, "it searched for the cloth the Tailoring step needs")
  local tabButton = click(AuctionHouseFrame, "Codex")
  local panel = _G.LevelingCodexAHPanel
  check(panel and panel:IsShown() and questText(panel, "AUCTION CODEX"), "the Codex tab shows its panel")
  check(tabButton._points[1] and tabButton._points[1][2] == AuctionHouseFrame.Tabs[3], "the tab sits after the last tab")
  local market = findButton(AuctionHouseFrame, function(l) return l == "Market" end)
  local deals = findButton(AuctionHouseFrame, function(l) return l == "Deals" end)
  local sell = findButton(AuctionHouseFrame, function(l) return l == "Quick Sell" end)
  local scan = findButton(AuctionHouseFrame, function(l) return l == "Scan" end)
  local shopping = findButton(AuctionHouseFrame, function(l) return l == "Shopping" end)
  check(market and deals and sell and scan and shopping and deals:GetParent() == AuctionHouseFrame and market._points[1][2] == tabButton
    and deals._points[1][2] == market and shopping._points[1][2] == deals and sell._points[1][2] == shopping and scan._points[1][2] == sell,
    "Market, Deals, Shopping, Quick Sell and Scan are tabs of their own after Codex")
  click(AuctionHouseFrame, "Deals")
  check(panel:IsShown() and questText(panel, "CODEX DEALS"), "the Deals tab opens its page")
  click(AuctionHouseFrame, "Codex")
  check(questText(panel, "FOR YOUR GUIDE") and questText(panel, "x Linen Cloth") and questText(panel, "1s each"),
    "Overview prices the cloth the guide needs")
  click(AuctionHouseFrame, "Buy")
  check(not panel:IsShown() and MOCK.displayMode == "Buy", "another tab hides the Codex panel")
  click(AuctionHouseFrame, "Codex")
  click(AuctionHouseFrame, "Scan")
  check(questText(panel, "FULL SCAN") and questText(panel, "LOOK UP AN ITEM"), "the Scan page")
  check(findButton(panel, function(l) return l == "Paged scan" end) and findButton(panel, function(l) return l == "Instant scan" end)
    and findButton(panel, function(l, b) return l == "Instant scan" and tostring(b.tipText):find("hitch", 1, true) end),
    "the Scan page offers both scans and says the instant one may hitch")
  click(panel, "Scan speed Fast")
  check(LevelingCodexDB.auctionScanSpeed == 16, "Scan speed sets how much of a frame a scan may use")
  check(select(2, MOCK.ns.auction.canScanAll()) == "paged", "Scan all uses the paged scan by default")
  click(panel, "Scan all uses Instant scan")
  check(LevelingCodexDB.auctionScanAll == "instant", "Scan all uses can be set to the instant scan (saved)")
  click(panel, "Scan all")
  MOCK.advance(4)
  check(MOCK.replicated == 1 and chatHas("Full scan: 3 listings, 2 items priced"), "Scan all scans the whole auction house")
  check(select(2, MOCK.ns.auction.canFullScan()) == "Next full scan in 15 min", "a second full scan waits")
  check(select(2, MOCK.ns.auction.canScanAll()) == "paged", "while it cools down, Scan all offers the paged scan")
  MOCK.browsePage = 1
  click(panel, "Scan all")
  MOCK.advance(1)
  check(chatHas("Paged scan started") and select(3, MOCK.ns.auction.fullProgress()) == "paged", "the paged scan starts")
  MOCK.advance(4)
  check(MOCK.replicated == 1, "the second click doesn't use the instant scan again")
  check(chatHas("Paged scan: 2 items priced in 2 pages") and (MOCK.moreRequested or 0) >= 1
    and MOCK.ns.auction.store().pagedAt, "the paged scan reads every page, with no cooldown")
  MOCK.browsePage = nil
  check(MOCK.ns.auction.canScanAll(), "another paged scan can start at once")
  -- a busy server drops a request for the next page: the scan asks again instead of stopping
  MOCK.browsePage, MOCK.browseDrop = 1, 1
  local asked = MOCK.moreRequested or 0
  click(panel, "Scan all")
  MOCK.advance(12)
  check(chatHas("Paged scan: 2 items priced in 2 pages") and (MOCK.moreRequested or 0) >= asked + 2
    and not chatHas("paged scan stopped"), "a dropped page is asked for again")
  MOCK.browsePage = nil
  -- the instant scan gets no answer (the server's limit, or another addon used it): the paged
  -- scan takes over, and Scan all doesn't offer the instant scan again for 15 minutes
  local store = MOCK.ns.auction.store()
  store.fullAt, store.fullTriedAt = store.fullAt - 3600, nil
  MOCK.replicateSilent, MOCK.replicateRows = true, nil
  check(select(2, MOCK.ns.auction.canScanAll()) == "instant", "the instant scan is due again")
  local pagedBefore = store.pagedAt
  click(panel, "Scan all")
  MOCK.advance(70)
  check(chatHas("Reading page by page instead") and store.pagedAt ~= pagedBefore, "no answer: the paged scan takes over")
  MOCK.advance(5)
  check(select(2, MOCK.ns.auction.canScanAll()) == "paged", "the unanswered scan still counts toward the 15 minutes")
  local dbg = table.concat(MOCK.ns.auctionDebugLines(), "\n")
  check(dbg:find("no answer in 60 s", 1, true) and dbg:find("last asked for", 1, true), "/codex debug says what the full scan did")
  -- the rows arrive without REPLICATE_ITEM_LIST_UPDATE: the row count answers instead
  MOCK.replicateSilent, MOCK.replicateNoEvent = nil, true
  store.fullAt, store.fullTriedAt = store.fullAt - 3600, nil
  click(panel, "Scan all")
  MOCK.advance(6)
  check(chatHas("Full scan: 3 listings, 2 items priced") and MOCK.replicated == 3, "the full scan reads rows that came without the event")
  MOCK.replicateNoEvent = nil
  -- another addon's full scan (Auctionator's): the Codex files its rows too
  MOCK.auctions[#MOCK.auctions + 1] = { id = 4306, name = "Silk Cloth", count = 1, buyout = 1500 }
  MOCK.event("REPLICATE_ITEM_LIST_UPDATE")
  MOCK.advance(4)
  check(chatHas("Read another addon's full scan: 4 listings, 3 items priced"), "another addon's full scan is read")
  table.remove(MOCK.auctions)
  LevelingCodexAHLookup:SetText("linen")
  click(panel, "Look up")
  check(questText(panel, "Lowest now") and questText(panel, "Linen Cloth") and questText(panel, "Listed"), "the look-up shows the item's prices")
  click(panel, "Clear look-up")
  check(questText(panel, "RECENT LOOK-UPS") and not questText(panel, "Lowest now"), "clearing the look-up lists the recent ones")
  click(panel, "Look up Linen Cloth")
  check(questText(panel, "Lowest now") and questText(panel, "Linen Cloth"), "a recent look-up opens again")
  GameTooltip:SetHyperlink("item:2592")
  check(tipHas("a good time to sell") and tipHas("above usual") and not tipHas("Trend"),
    "the verdict says how far the price is from usual, without a separate trend line")
  check(tipHas("Auction: ") and tipHas("Range: ") and tipHas("WHITE8X8") and not tipHas("Usual: ") and not tipHas("Last "), "the days' range is a gauge on its own line, no Usual or Last days lines")
  do
    local line
    for _, l in ipairs(GameTooltip._lines or {}) do if l:find("Range: ", 1, true) then line = l end end
    local _, coinsN = (line or ""):gsub("MoneyFrame", "")
    local g = (line or ""):find("WHITE8X8", 1, true)
    check(coinsN >= 2 and g and line:sub(1, g):find("MoneyFrame", 1, true) and line:sub(g):find("MoneyFrame", 1, true),
      "the gauge has the low and high price either side (" .. tostring(line) .. ")")
  end
  MOCK.shift = true
  GameTooltip:SetHyperlink("item:2589")
  check(tipHas("Listed: 30, up to ") and not tipHas("Listings at the last look") and not tipHas("Middle listing"),
    "Shift adds one line: how many are listed and the dearest")
  MOCK.shift = false
  MOCK.closeAuction()
  MOCK.openAuction()
  MOCK.advance(0.5)
  check(panel:IsShown() and questText(panel, "LOOK UP AN ITEM"), "the Codex tab opens again where you left it")
  check(MOCK.ns.auctionPanel.lastError == nil, "every page draws (" .. tostring(MOCK.ns.auctionPanel.lastError) .. ")")
  MOCK.closeAuction()
  check(not panel:IsVisible(), "the panel goes with the auction house")
  click(win(), "Gold")
  check(questText(win(), "FOR YOUR GUIDE") and questText(win(), "Linen Cloth"), "the Gold tab lists what the guide needs with prices")
  click(win(), "Price lines on item tooltips")
  GameTooltip:SetHyperlink("item:2589")
  check(not tipHas("Auction: ") and not tipHas("Usual"), "the setting turns the tooltip lines off")
  click(win(), "Forget prices")
  click(win(), "Forget prices")
  check(questText(win(), "No price history yet"), "Forget prices clears the history")
  click(win(), "Add the Codex tabs to the auction house")
  MOCK.openAuction()
  MOCK.advance(0.5)
  check(not findButton(AuctionHouseFrame, function(l) return l == "Codex" or l == "Deals" end) and not panel:IsShown(), "the setting takes the tabs away")
  MOCK.closeAuction()
  MOCK.removeSkill("Tailoring")
end

-- A big full scan is read a slice at a time (never all in one frame) and still files every item.
function S.auctionBigScan()
  S.login()
  if MOCK.minimal then return end
  local clock = debugprofilestop
  debugprofilestop = nil -- a fixed number of rows a frame without the clock
  MOCK.auctions = {}
  for i = 1, 5000 do
    local id = 30000 + (i % 1200)
    MOCK.auctions[i] = { id = id, name = "Thing " .. id, count = 1 + i % 5, buyout = 100 + i }
  end
  MOCK.openAuction()
  MOCK.advance(2)
  MOCK.ns.auction.fullScan()
  MOCK.advance(15)
  local debug = table.concat(MOCK.ns.auctionDebugLines(), "\n")
  local frames = tonumber(debug:match("items, (%d+) frames"))
  check(chatHas("Full scan: 5,000 listings, 1,200 items priced"), "the big scan files every item")
  check(frames and frames >= 20, "it spread over frames (" .. tostring(frames) .. ")")
  -- an item that errors while its price is saved is skipped; the scan still finishes
  do
    local A = MOCK.ns.auction
    local record = A.record
    A.record = function(id, ...)
      if id == 30007 then error("broken item") end
      return record(id, ...)
    end
    A.store().fullAt, A.store().fullTriedAt = 0, 0
    MOCK.advance(1)
    A.fullScan()
    MOCK.advance(15)
    A.record = record
    check(chatHas("Full scan: 5,000 listings, 1,199 items priced") and not A.scanning(),
      "a broken item is skipped and the scan finishes")
    check(table.concat(MOCK.ns.auctionDebugLines(), " "):find("auction scan error: row", 1, true), "/codex debug names the error")
  end
  -- with the clock: game frames that run long (the mock's frames pass 50 ms or more) make the scan
  -- read smaller slices and rest, and it still finishes
  do
    local A = MOCK.ns.auction
    local c = 0
    debugprofilestop = function() c = c + 0.02; return GetTime() * 1000 + c end
    A.store().fullAt, A.store().fullTriedAt = 0, 0
    MOCK.advance(1)
    A.fullScan()
    MOCK.advance(60)
    local dbg = table.concat(MOCK.ns.auctionDebugLines(), " ")
    local slow = tonumber(dbg:match("frames %((%d+) slow%)"))
    check(not A.scanning() and slow and slow > 0 and dbg:find("longest slice", 1, true),
      "slow game frames cut the slices and the scan finishes (" .. tostring(slow) .. " slow)")
  end
  debugprofilestop = clock
  -- a frame chain that stops (an error, a lost timer) is restarted by the watchdog
  do
    local A = MOCK.ns.auction
    A.store().fullAt, A.store().fullTriedAt = 0, 0
    MOCK.advance(1)
    local real, dropped = MOCK.ns.after, false
    MOCK.ns.after = function(sec, fn)
      if sec == 0 and not dropped and A.scanning() then dropped = true; return end
      return real(sec, fn)
    end
    A.fullScan()
    MOCK.advance(3)
    MOCK.ns.after = real
    check(dropped and A.scanning(), "the scan's chain was cut and it waits")
    MOCK.advance(60)
    check(not A.scanning() and table.concat(MOCK.ns.auctionDebugLines(), " "):find("restarted", 1, true),
      "the watchdog restarts a stopped scan and it finishes")
  end
  -- item data for thousands of items nobody in the loot code asked about (a scan loads them)
  -- folds into one refresh after the scan, not one every tenth of a second
  do
    local A, L = MOCK.ns.auction, MOCK.ns.loot
    A.store().fullAt, A.store().fullTriedAt = 0, 0
    MOCK.advance(1)
    A.fullScan()
    MOCK.advance(0.5)
    local before, during, ticks = L.flushes or 0, 0, 0
    for i = 1, 40 do
      if not A.scanning() then break end
      for k = 1, 50 do MOCK.event("GET_ITEM_INFO_RECEIVED", 50000 + i * 50 + k, true) end
      MOCK.advance(0.25)
      ticks = i
      if A.scanning() then during = (L.flushes or 0) - before end
    end
    check(ticks >= 2, "the scan ran while the item data came (" .. ticks .. ")")
    MOCK.advance(60)
    check(not A.scanning() and during == 0, "item data during a scan refreshes no loot comparisons (" .. during .. ")")
    check(table.concat(MOCK.ns.auctionDebugLines(), " "):find("%d+ item data loads")
      and table.concat(L.debugLines(), " "):find("not ours", 1, true), "/codex debug counts the item data loads")
    local n = L.flushes or 0
    MOCK.advance(10)
    check((L.flushes or 0) - n <= 1, "at most one refresh follows the scan")
  end
  MOCK.closeAuction()
end

-- With Auctionator loaded: its prices through its public API, no searches of the Codex's own
-- over its queries, and a button that hands the guide's items to its search.
function S.auctionAuctionator()
  local asked, searches = {}, {}
  Auctionator = { API = { v1 = {
    GetAuctionPriceByItemID = function(caller, id)
      assert(caller == "LevelingCodex", "the caller ID is the Codex's")
      asked[#asked + 1] = id
      if id == 2589 then return 120 end
    end,
    GetAuctionAgeByItemID = function(_, id) if id == 2589 then return 1 end end,
    MultiSearch = function(caller, terms)
      assert(caller == "LevelingCodex" and type(terms) == "table", "MultiSearch gets the caller and a list")
      assert(AuctionHouseFrame:IsShown(), "Auction house is not open")
      searches[#searches + 1] = table.concat(terms, ",")
    end,
  } } }
  MOCK.itemIDs["Linen Cloth"] = 2589
  S.login()
  MOCK.setSkill("Tailoring", 40, 75)
  MOCK.advance(1.2)
  GameTooltip:SetOwner(UIParent)
  GameTooltip:SetHyperlink("item:2589")
  local function tipHas(text)
    for _, line in ipairs(GameTooltip._lines or {}) do if line:find(text, 1, true) then return true end end
    return false
  end
  check(#asked > 0 and not tipHas("Usual") and not tipHas("Vendor: "),
    "Auctionator draws its own tooltip lines: the Codex adds none from its price")
  local day = math.floor((1700000000 + math.floor(MOCK.time)) / 86400)
  local rec = LevelingCodexDB.auction.realms.Mockrealm.items[2589]
  check(rec and rec.ator and rec.days[day - 1] and rec.days[day - 1].low == 120,
    "Auctionator's price is filed into the history for the day it scanned it")
  rec.days[day - 3] = { low = 60, med = 60 }
  rec.days[day - 2] = { low = 60, med = 60 }
  GameTooltip:SetHyperlink("item:2591")
  GameTooltip:SetHyperlink("item:2589")
  check(tipHas("Auctionator)") and tipHas("Range: ") and not tipHas("Auction: ") and not tipHas("Vendor: "),
    "with days of history the block adds the trend and leaves the price to Auctionator")
  MOCK.auctions = { { id = 2589, name = "Linen Cloth", count = 20, buyout = 2000 } }
  -- Auctionator's tabs: unnamed buttons on a frame of their own, in the row after Auctions
  local holder = CreateFrame("Frame", nil, AuctionHouseFrame)
  local atorTabs = {}
  for i = 1, 4 do
    local t = CreateFrame("Button", nil, holder)
    t:SetSize(90, 32)
    t._left, t._top = 279 + (i - 1) * 93, 102
    atorTabs[i] = t
  end
  MOCK.openAuction()
  MOCK.advance(8)
  local codexTab = findButton(AuctionHouseFrame, function(l) return l == "Codex" end)
  local scanTab = findButton(AuctionHouseFrame, function(l) return l == "Scan" end)
  local rail = _G.LevelingCodexAHTabRail
  local rp = rail and rail._points[1]
  local sp = scanTab and scanTab._points[1]
  local cp = codexTab._points[1]
  check(rail and rail:IsShown() and rp and rp[1] == "BOTTOMLEFT" and rp[2] == AuctionHouseFrame and rp[3] == "BOTTOMRIGHT"
    and sp and sp[2] == rail and cp and cp[2] == rail and cp[5] > sp[5]
    and codexTab:GetFrameLevel() > atorTabs[4]:GetFrameLevel() and rail:GetFrameLevel() < codexTab:GetFrameLevel(),
    "with Auctionator's tabs the row is full: the Codex tabs stand on a rail up the right edge from the bottom corner")
  check(codexTab.side and codexTab.side.icon:IsShown() and codexTab.artRegions[1]._alpha == 0,
    "side tabs: an icon and a plate, the bottom-tab art faded out")
  check(table.concat(MOCK.ns.auctionPanelDebugLines(), " "):find("column up the right edge", 1, true), "/codex debug says where the tabs went")
  check(#MOCK.browsed == 0, "no quick searches over Auctionator's (" .. #MOCK.browsed .. " sent)")
  click(AuctionHouseFrame, "Codex")
  local card = _G.LevelingCodexAHPanel
  check(card and card:IsShown() and questText(card, "x Linen Cloth") and questText(card, "1s 20c each (Auctionator"),
    "Overview prices the cloth from Auctionator")
  check(questText(card, "not in Auctionator yet"), "an item Auctionator hasn't priced says so")
  click(card, "Search in Auctionator")
  check(#searches == 1 and searches[1]:find("Linen Cloth", 1, true) and chatHas("Searching Auctionator"),
    "the button hands the guide's items to Auctionator's search")
  LevelingCodexDB.auctionScanAll = "instant"
  click(card, "Scan all")
  MOCK.advance(2)
  check(MOCK.replicated == 1, "Scan all still builds a history of your own")
  GameTooltip:SetHyperlink("item:2589")
  check(tipHas("Auction: "), "with its own scan the Codex block comes back")
  local debug = table.concat(MOCK.ns.auctionDebugLines(), "\n")
  check(debug:find("Auctionator loaded", 1, true), "/codex debug names Auctionator")
  MOCK.closeAuction()
  slash("")
  click(win(), "Gold")
  check(questText(win(), "leaves searching to it"), "the Gold tab explains the searches")
  MOCK.removeSkill("Tailoring")
  Auctionator = nil
  MOCK.itemIDs["Linen Cloth"] = nil
end

-- Quick sell and deals: posting from your bags with the undercut, the vendor floor and the loss
-- warning; buying a commodity (search, total, confirm), an item (one click) and a cancelled
-- purchase whose price went up. Every protected call happens inside a click (the mock checks).
function S.auctionTrade()
  local day = math.floor((1700000000 + math.floor(MOCK.time)) / 86400)
  local function hist(low, n, before, vendor)
    return { low = low, med = low, n = n, at = 1700000000, vendor = vendor,
      days = { [day - 2] = { low = before, med = before }, [day - 1] = { low = before, med = before }, [day] = { low = low, med = low } } }
  end
  LevelingCodexDB = LevelingCodexDB or {}
  local items = {
    [2589] = hist(100, 30, 100), [2592] = hist(150, 4, 300), [5001] = hist(1000, 2, 1000), [5002] = hist(800, 1, 800),
    [774] = hist(10, 3, 10, 50), [818] = hist(20, 2, 20, 50), [2318] = hist(40, 2, 100, 1),
  }
  items[2589].name, items[2592].name, items[5001].name, items[5002].name = "Linen Cloth", "Wool Cloth", "Rough Bracers", "Bound Ring"
  items[774].name, items[818].name, items[2318].name = "Malachite", "Tigerseye", "Light Leather"
  LevelingCodexDB.auction = { version = 1, realms = { Mockrealm = { items = items } } }
  MOCK.bagItems = {
    { name = "Linen Cloth", id = 2589, quality = 1, level = 1, sell = 13, count = 20, class = "Trade Goods" },
    { name = "Wool Cloth", id = 2592, quality = 1, level = 1, sell = 33, count = 5, class = "Trade Goods" },
    { name = "Rough Bracers", id = 5001, quality = 2, level = 10, sell = 40, count = 1, class = "Armor", item = true },
    { name = "Bound Ring", id = 5002, quality = 2, level = 10, sell = 40, count = 1, class = "Armor", item = true, bound = true },
    { name = "Malachite", id = 774, quality = 1, level = 1, sell = 50, count = 3, class = "Trade Goods" },
  }
  MOCK.money = 100000
  MOCK.auctions = { { id = 818, name = "Tigerseye", count = 2, buyout = 40 }, { id = 818, name = "Tigerseye", count = 1, buyout = 200 },
    { id = 2318, name = "Light Leather", count = 1, buyout = 40, item = true },
    { id = 2318, name = "Light Leather", count = 1, buyout = 80, item = true } }
  MOCK.auctions[#MOCK.auctions + 1] = { id = 2592, name = "Wool Cloth", count = 5, buyout = 750, mine = true }
  MOCK.auctions[#MOCK.auctions + 1] = { id = 2592, name = "Wool Cloth", count = 2, buyout = 280 }
  S.login()
  if MOCK.minimal then check(not _G.LevelingCodexAHPanel, "no Codex tab without the modern auction house"); return end
  MOCK.openAuction()
  MOCK.advance(2)
  click(AuctionHouseFrame, "Codex")
  local card = _G.LevelingCodexAHPanel
  check(questText(card, "MONEY TO MAKE") and questText(card, "to sell, about"), "Overview sums up what there is to sell")
  click(AuctionHouseFrame, "Quick Sell")
  MOCK.advance(8) -- the live price checks of the bag items
  check(card:IsShown() and questText(card, "Linen Cloth  x20"), "Selling lists what to sell")
  check(not questText(card, "Bound Ring"), "a bound item isn't offered")
  check(questText(card, "Vendor pays more") and questText(card, "50c each at a vendor"), "a price under the vendor's is blocked")
  local T = MOCK.ns.auctionTrade
  check(T.sellPrice(774).blocked and T.sellPrice(2589).price == 99, "the undercut is a copper, the vendor floor holds")
  check(select(2, T.status(2592)) == "AH price below usual: maybe keep it for now" and select(2, T.status(774)) == "A vendor pays more than the AH (after its cut)", "each row says how its price looks")
  check(#MOCK.posted == 0, "nothing posts by itself")
  click(card, "Raise Linen Cloth")
  check(T.sellPrice(2589).price == 103 and T.sellPrice(2589).custom and questText(card, "(your price)"), "+ raises the price 5%")
  click(card, "Reset Linen Cloth")
  check(T.sellPrice(2589).price == 99, "Auto goes back to the undercut")
  check(findButton(card, function(l) return l == "Post next" end)._text == "Post next\n20 Linen Cloth, 99c each", "Post next names the most valuable item")
  click(card, "Post next")
  check(#MOCK.posted == 1 and MOCK.posted[1].qty == 20 and MOCK.posted[1].unit == 99 and MOCK.posted[1].kind == "commodity",
    "Post next puts the whole stack up at the undercut price")
  check(chatHas("Posted 20 Linen Cloth at 99c each %(deposit 1s 20c%)"), "the post is said in chat with the deposit")
  MOCK.advance(1)
  click(card, "Post Wool Cloth")
  check(#MOCK.posted == 1 and chatHas("54%% under the usual 3s"), "a post far under the usual price asks for a second click")
  click(card, "Post Wool Cloth")
  check(#MOCK.posted == 2 and MOCK.posted[2].unit == 139, "the second click posts it under the live cheapest that isn't yours")
  MOCK.advance(1)
  click(card, "Post Rough Bracers")
  check(#MOCK.posted == 3 and MOCK.posted[3].kind == "item" and MOCK.posted[3].unit == 999, "an item posts one at a time")
  MOCK.advance(1)
  check(not findButton(card, function(l) return l == "Post Malachite" end) or #MOCK.posted == 3, "the vendor floor stops a post")
  -- your auctions
  check(questText(card, "YOUR AUCTIONS") and questText(card, "1 listed") and questText(card, "5 x Wool Cloth"), "Selling lists your auctions")
  click(card, "Check undercuts")
  MOCK.advance(3)
  check(T.undercutCount() == 1 and questText(card, "UNDERCUT") and questText(card, "cheapest 1s 40c"), "Check undercuts finds a cheaper listing")
  click(card, "Cancel Wool Cloth")
  check(not MOCK.cancelled and chatHas("deposit is lost"), "Cancel asks for a second click")
  click(card, "Cancel Wool Cloth")
  MOCK.advance(2)
  check(MOCK.cancelled == 1 and chatHas("comes back by mail") and questText(card, "nothing listed"), "the second click cancels it")
  -- deals
  click(AuctionHouseFrame, "Deals")
  check(questText(card, "Tigerseye") and questText(card, "Vendor") and questText(card, "50c") and questText(card, "+30c")
    and not questText(card, "Light Leather"), "Deals opens on listings under vendor price with side-by-side comparison")
  click(card, "Flips")
  check(questText(card, "Light Leather") and not questText(card, "Tigerseye"), "Flips lists the flips")
  click(card, "Under vendor")
  click(card, "Deal Tigerseye")
  MOCK.advance(1)
  check(T.dealLabel(818) == "Buy 2 for 40c", "the search shows how many are under the limit and the total")
  -- commodity stack cap buttons: 1 / half / all
  click(card, "Buy 1 Tigerseye")
  check(T.dealLabel(818) == "Buy 1 for 20c", "Buy 1 caps the commodity purchase to 1 unit")
  click(card, "Buy all Tigerseye")
  check(T.dealLabel(818) == "Buy 2 for 40c", "Buy all restores the full profitable quantity")
  click(card, "Deal Tigerseye")
  MOCK.advance(1)
  check(#MOCK.purchases == 0 and T.dealLabel(818) == "Confirm 40c", "a commodity purchase asks to confirm the server's total")
  T.recheckDeals({ T.buying[818].deal })
  MOCK.advance(1)
  check(T.dealLabel(818) == "Confirm 40c", "background rechecks leave the displayed confirmation open")
  T.setMaxBuy(19)
  check(questText(card, "Cancel quote"), "the top action can release a quote even when its row is filtered out")
  check(not T.buy(818) and MOCK.cancelledPurchase and #MOCK.purchases == 0,
    "a locked quote above a new max pay is cancelled at confirmation")
  T.setMaxBuy(0)
  MOCK.advance(5)
  click(card, "Refresh Tigerseye")
  MOCK.advance(1)
  click(card, "Deal Tigerseye")
  MOCK.advance(1)
  click(card, "Next deal")
  MOCK.advance(1)
  check(#MOCK.purchases == 1 and MOCK.purchases[1].qty == 2 and chatHas("Bought 2 Tigerseye for 40c"), "Confirm buys them")
  check(T.notes().paid[818].each == 20, "what you paid is kept")
  click(card, "Flips")
  click(card, "Deal Light Leather")
  MOCK.advance(1)
  click(card, "Deal Light Leather")
  check(#MOCK.purchases == 2 and MOCK.purchases[2].id == 2318, "an item listing is bought with one click after the search")
  click(card, "Under vendor")
  -- strict 1-copper price safeguard: even a 1c rise over the shown price cancels the purchase
  MOCK.priceBump = 1
  MOCK.ns.auctionPanel.refresh()
  click(card, "Refresh Tigerseye")
  MOCK.advance(1)
  check(T.dealLabel(818) == "Buy 2 for 40c", "per-row Refresh re-checks the item right away (" .. T.dealLabel(818) .. ")")
  click(card, "Deal Tigerseye")
  MOCK.advance(1)
  check(MOCK.cancelledPurchase and #MOCK.purchases == 2 and chatHas("cancelled the buy to protect your gold"),
    "even a 1c price increase above the shown total is cancelled")
  MOCK.priceBump = nil
  -- multi-item non-commodity auctions (like bags/patterns): never say 'Buy 80 for 2s 50c' and log 80
  -- when WoW only buys 1 auction per click; step through each lot accurately (1/3 -> 1/2 -> 1)
  MOCK.auctions[#MOCK.auctions + 1] = { id = 5003, name = "Small Red Pouch", count = 1, buyout = 3, item = true, auctionID = 500301 }
  local duplicateLot = #MOCK.auctions + 1
  MOCK.auctions[duplicateLot] = { id = 5003, name = "Small Red Pouch", count = 1, buyout = 3, item = true, auctionID = 500301 }
  MOCK.auctions[#MOCK.auctions + 1] = { id = 5003, name = "Small Red Pouch", count = 1, buyout = 4, item = true }
  MOCK.auctions[#MOCK.auctions + 1] = { id = 5003, name = "Small Red Pouch", count = 1, buyout = 5, item = true }
  MOCK.ns.auction.store().items[5003] = hist(3, 80, 3, 250)
  MOCK.ns.auction.store().items[5003].name = "Small Red Pouch"
  MOCK.ns.auction.version = MOCK.ns.auction.version + 1
  MOCK.advance(1.2)
  MOCK.ns.auctionPanel.refresh()
  click(card, "Deal Small Red Pouch")
  MOCK.advance(1)
  check(T.dealLabel(5003) == "Buy 1 for 3c (1/3)" and questText(card, "3 separate lots"),
    "multi-listing non-commodity items show 1 auction per click (1/3) instead of claiming all 80 at once (" .. T.dealLabel(5003) .. ")")
  table.remove(MOCK.auctions, duplicateLot)
  click(card, "Deal Small Red Pouch")
  check(#MOCK.purchases == 3 and MOCK.purchases[3].qty == 1 and MOCK.purchases[3].total == 3
    and chatHas("Bought 1 Small Red Pouch for 3c") and T.dealLabel(5003) == "Buy 1 for 4c (1/2)",
    "clicking Buy buys 1 pouch for 3c, logs 1 (not 80), and queues the next lot (1/2)")
  check(questText(card, "Pay " .. MOCK.ns.coins(4)), "the row quotes the next lot after the 3c listing is bought")
  -- if a lot was already bought by someone else (PlaceBid completes no purchase), nothing is logged
  MOCK.itemPurchaseGone = true
  local buysBefore = #T.notes().log
  click(card, "Deal Small Red Pouch")
  MOCK.setMoney(MOCK.money - 1)
  MOCK.advance(3)
  MOCK.itemPurchaseGone = nil
  check(#T.notes().log == buysBefore and chatHas("Couldn't buy Small Red Pouch"),
    "an unavailable item listing logs no fake purchase and advances to the remaining lot")
  -- a deal whose check finds nothing left says Gone for a moment, then leaves the list by itself
  -- (even while a stored price, e.g. a gear variant's, still looks like a deal)
  for i = #MOCK.auctions, 1, -1 do if MOCK.auctions[i].id == 5003 then table.remove(MOCK.auctions, i) end end
  T.buying[5003] = nil
  click(card, "Refresh Small Red Pouch")
  MOCK.advance(4)
  MOCK.ns.auction.store().items[5003] = hist(3, 80, 3, 250)
  MOCK.ns.auction.store().items[5003].name = "Small Red Pouch"
  MOCK.ns.auction.version = MOCK.ns.auction.version + 1
  MOCK.ns.auctionPanel.refresh()
  local function listed(id) for _, d in ipairs(T.deals("vendor", nil, true)) do if d.id == id then return true end end return false end
  check(T.dealLabel(5003) == "Gone" and listed(5003), "a gone deal shows Gone first (" .. T.dealLabel(5003) .. ")")
  MOCK.advance(9)
  MOCK.ns.auctionPanel.refresh()
  check(not listed(5003) and not questText(card, "Small Red Pouch"), "and leaves the Deals list by itself a few seconds later")
  MOCK.ns.auction.store().items[5003] = nil
  T.buying[5003] = nil
  click(card, "Hide Tigerseye")
  check(T.isHidden(818) and not questText(card, "Tigerseye"), "Hide takes a deal off the list")
  click(card, "Show hidden")
  check(questText(card, "Tigerseye"), "Show hidden brings it back to view")
  click(card, "Unhide Tigerseye")
  click(card, "Hide hidden")
  check(not T.isHidden(818), "Unhide")
  check(questText(card, "Min any") and not questText(card, "At least 10s"), "the filters start folded into one summary line")
  check(not (_G.LevelingCodexAHMinBox and _G.LevelingCodexAHMinBox:IsShown()), "the folded filters hide the min profit box")
  click(card, "Deal filters")
  check(MOCK.ns.db().auctionDealFilters, "Filters opens them and remembers it")
  click(card, "At least 10s")
  check(#T.deals() == 0 and questText(card, "No deals"), "Worth at least drops small deals")
  click(card, "At least Any")
  -- a flip posted under what you paid asks twice
  MOCK.bagItems[#MOCK.bagItems + 1] = { name = "Light Leather", id = 2318, quality = 1, level = 1, sell = 0, count = 1, class = "Trade Goods", item = true }
  check(T.sellPrice(2318).loss == 40, "a post under what you paid is flagged")
  for _ = 1, 2 do MOCK.auctions[#MOCK.auctions + 1] = { id = 2318, name = "Light Leather", count = 1, buyout = 41, item = true } end
  click(AuctionHouseFrame, "Quick Sell")
  MOCK.advance(3)
  click(card, "Post Light Leather")
  check(#MOCK.posted == 3 and chatHas("you paid"), "posting it under what you paid asks for a second click")
  check(table.concat(MOCK.ns.auctionTradeDebugLines(), " "):find("3 posts, 3 buys", 1, true), "/codex debug counts posts and buys")
  slash("")
  click(win(), "Gold")
  check(questText(win(), "SELLING AND DEALS") and questText(win(), "Deals worth at least"), "the Gold tab has the selling settings")
  click(win(), "5%")
  check(T.sellPrice(2589).price == 99 and T.sellPrice(2589).matched, "after a post your own listing is matched, never undercut")
  T.sellLive[2589] = nil
  check(T.sellPrice(2589).price == 95, "Undercut by 5% prices 5% under the lowest")
  -- the sniper (Watch list and Newest modes) + Recheck deals clearing stale deals
  click(AuctionHouseFrame, "Deals")
  local A = MOCK.ns.auction
  MOCK.bagItems[#MOCK.bagItems + 1] = {
    name = "Unsellable Reagent", id = 99903, quality = 1, level = 1, sell = 500, noValue = true, count = 1,
  }
  A.record(99903, "Unsellable Reagent", 1, 1)
  MOCK.event("BAG_UPDATE_DELAYED")
  check(not questText(card, "Unsellable Reagent")
      and not table.concat(A.snipeList(), "|"):find("Unsellable Reagent", 1, true)
      and not T.check({ id = 99903, vendor = 500 }), "a bag no-value flag overrides a positive sell price across Deals")
  MOCK.auctions[#MOCK.auctions + 1] = { id = 2592, name = "Wool Cloth", count = 1, buyout = 20 }
  -- A cheap browse result can be a bid or a vanished listing. Only a buyout
  -- from the exact search should appear as a sniper deal.
  MOCK.auctions[#MOCK.auctions].browsePrice = 1
  local before = #MOCK.browsed
  local beforeSearchCount = MOCK.ns.auction.searchCount
  local throttled = true
  C_AuctionHouse.IsThrottledMessageSystemReady = function() return not throttled end
  click(card, "Snipe deals")
  MOCK.advance(0.8)
  check(#MOCK.browsed == before, "a throttled sniper waits before sending the query")
  throttled = false
  check(MOCK.ns.auction.sniper.on and chatHas("Sniping deals: watching"), "Snipe deals starts watching")
  MOCK.advance(12)
  check(#MOCK.browsed > before + 3 and chatHas("Deal: Wool Cloth listed at 20c"), "the sniper finds a deal and says so")
  check(MOCK.ns.auction.searchCount == beforeSearchCount,
    "the throttled watch query stays a sniper query when retried")
  check(not chatHas("Deal: Wool Cloth listed at 1c") and MOCK.ns.auction.price(2592).low == 20,
    "the sniper only announces and keeps the exact buyout, even after another browse")
  local chimed = false
  for _, snd in ipairs(MOCK.sounds or {}) do if snd.id == 18019 then chimed = true end end
  check(chimed and T.isLive(2592), "with a chime, marked live")
  click(card, "Snipe Newest")
  check(MOCK.ns.auction.snipeMode() == "newest", "switching sniper to Newest sweeps newest listings")
  MOCK.bagItems[#MOCK.bagItems + 1] = {
    name = "Blinding Powder", id = 5530, quality = 1, level = 1, sell = 125, count = 1, class = "Trade Goods",
  }
  MOCK.ns.auction.record(5530, "Blinding Powder", 100, 74)
  MOCK.auctions[#MOCK.auctions + 1] = { name = "Blinding Powder", id = 5530, buyout = 100 }
  MOCK.auctions[#MOCK.auctions - 1].buyout = 100
  MOCK.bagItems[#MOCK.bagItems + 1] = {
    name = "White Leather Bag", id = 99902, quality = 1, level = 1, sell = 75, count = 1, class = "Container",
  }
  MOCK.auctions[#MOCK.auctions + 1] = {
    name = "White Leather Bag", id = 99902, buyout = 10000, browsePrice = 62, item = true, itemSuffix = 77,
  }
  MOCK.advance(10)
  check(not T.isLive(5530) and not T.buying[5530] and not chatHas("Deal: Blinding Powder")
      and not questText(card, "Blinding Powder"),
    "Newest and the Deals page exclude Blinding Powder even when client and cache report 1s 25c")
  check(not table.concat(A.snipeList(), "|"):find("Blinding Powder", 1, true)
      and not T.check({ id = 5530, vendor = 125 }), "Watch list and manual checks skip the same exclusion")
  check(MOCK.ns.auction.price(2592).low == 100 and not T.isLive(2592),
    "an old cheap browse price cannot keep a deal live after the buyout rises")
  check(MOCK.ns.auction.price(99902).low == 10000 and not T.isLive(99902)
      and not chatHas("Deal: White Leather Bag"),
    "the bag's 62c browse price is replaced by its exact 1g buyout without a false alert")
  check(MOCK.searchKeys[99902].itemSuffix == 77, "the exact verification keeps the browse result's variant key")
  click(card, "Snipe Watch list")
  click(card, "Snipe deals")
  local after = #MOCK.browsed
  MOCK.advance(5)
  check(not MOCK.ns.auction.sniper.on and #MOCK.browsed <= after + 1, "a second click stops it")
  -- Forever can group several identical non-stackable listings in a result.
  -- The buyout applies to the one auction ID exposed by the row.
  local bag = MOCK.auctions[#MOCK.auctions]
  bag.buyout, bag.resultQuantity = 877, 14
  local auction = MOCK.ns.auction
  local bagItem = MOCK.bagItems[#MOCK.bagItems]
  bagItem.sell = 875
  auction.record(99902, "White Leather Bag", 63, 14)
  T.refresh()
  MOCK.advance(1.2)
  T.refresh()
  click(card, "Refresh White Leather Bag")
  MOCK.advance(1)
  check(auction.price(99902).low == 877 and not findButton(card, function(label)
    return label == "Deal White Leather Bag"
  end), "refresh removes the false bag deal at 8s 77c against a vendor price of 8s 75c")
  bag.buyout, bag.resultQuantity = 874, 12
  auction.record(99902, "White Leather Bag", 63, 12)
  MOCK.advance(1.2)
  T.refresh()
  click(card, "Refresh White Leather Bag")
  MOCK.event("ITEM_SEARCH_RESULTS_UPDATED", { itemID = 99902, itemSuffix = 12 })
  check(T.dealLabel(99902) == "Looking...", "results for a different variant cannot finish the pending check")
  MOCK.advance(1)
  check(auction.price(99902).low == 874 and T.dealLabel(99902) == "Buy 1 for 8s 74c",
    "refresh offers one bag at the full buyout when it is a real deal")
  check(MOCK.searchKeys[99902].itemSuffix == 77, "the row refresh keeps the verified variant key")
  -- Recheck deals performs live exact listing checks and clears vanished deals
  for i = #MOCK.auctions, 1, -1 do if MOCK.auctions[i].id == 818 then table.remove(MOCK.auctions, i) end end
  click(card, "Recheck deals")
  MOCK.advance(4)
  check(MOCK.ns.auction.store().items[818].n == 0, "Recheck deals removes vanished listings from the deal list")
  for _, pg in ipairs({ "Codex", "Deals", "Quick Sell", "Scan" }) do click(AuctionHouseFrame, pg) end
  check(MOCK.ns.auctionPanel.lastError == nil, "every page draws (" .. tostring(MOCK.ns.auctionPanel.lastError) .. ")")
  click(AuctionHouseFrame, "Deals")
  MOCK.advance(10)
  T.refresh()
  click(card, "Scan all")
  check(auction.scanning(), "Scan all starts from the Deals page")
  T.refresh()
  check(questText(card, "Scanning auction house") and not T.buy(99902),
    "a full-market scan pauses the top purchase action and blocks an old ready quote")
  MOCK.advance(4)
  check(not auction.scanning() and not questText(card, "Scanning auction house"),
    "top actions resume after scan completion")
  local hotfixed = {
    { id = 4390, name = "Iron Grenade", old = 500, price = 125, listing = 200 },
    { id = 247754, name = "Minor Arcane Elixir", old = 25, price = 5, listing = 10 },
  }
  for _, item in ipairs(hotfixed) do
    auction.store().items[item.id] = { name = item.name, vendor = item.old, low = item.listing, n = 1 }
    check(auction.price(item.id).vendor == item.price, "saved pre-hotfix price is corrected for " .. item.name)
    MOCK.bagItems[#MOCK.bagItems + 1] = { id = item.id, name = item.name, sell = item.old, quality = 1, level = 1 }
    check(T.vendorPrice(item.id, auction.price(item.id)) == item.price, "stale live item data is corrected for " .. item.name)
    auction.record(item.id, item.name, item.listing, 1)
    check(not T.sniperCandidate(item.id, item.name, item.listing, 1), "the old vendor price cannot create a snipe")
  end
  for _, deal in ipairs(T.deals("vendor", false, true)) do
    check(deal.id ~= 4390 and deal.id ~= 247754, "the Deals list uses the corrected vendor prices")
  end
  -- watch-list learning: an item that comes back with nothing near a deal three times rests a lap
  A.noteSnipeResult("Restless Pebble", false)
  A.noteSnipeResult("Restless Pebble", false)
  check(not A.snipeRests("Restless Pebble"), "two misses don't rest an item yet")
  A.noteSnipeResult("Restless Pebble", false)
  check(A.snipeRests("Restless Pebble") and not A.snipeRests("Restless Pebble"), "three misses rest it for one lap")
  A.noteSnipeResult("Restless Pebble", true)
  for _ = 1, 9 do A.noteSnipeResult("Restless Pebble", false) end
  check(A.snipeResting() >= 1, "the session counts resting items")
  A.retarget(A.sniper.kind)
  check(not A.snipeRests("Restless Pebble"), "a filter change gives every item a fresh look")
  -- the sniper pauses while nothing it finds could be bought (budget spent, gold short) and
  -- carries on by itself once you can buy again
  do
    local db = MOCK.ns.db()
    local budgetBefore = db.auctionBudget
    db.auctionBudget = 1
    A.sniper.holdRead = nil
    A.toggleSnipe(true)
    local before = #MOCK.browsed
    MOCK.advance(5)
    T.refresh()
    check(A.sniper.on and A.sniper.paused == "budget" and #MOCK.browsed == before,
      "a spent budget pauses the sniper's searches (" .. tostring(A.sniper.paused) .. ", " .. (#MOCK.browsed - before) .. " searches)")
    check(chatHas("Sniper paused") and questText(card, "Paused:"), "the pause is said in chat and on the Deals deck")
    db.auctionBudget = budgetBefore
    MOCK.advance(5)
    check(A.sniper.paused == nil and #MOCK.browsed > before and chatHas("Sniper back on"),
      "clearing the budget lets it carry on")
    local money = MOCK.money
    MOCK.money = 0
    A.sniper.holdRead = nil
    MOCK.advance(5)
    check(A.sniper.paused == "gold", "no gold pauses it too (" .. tostring(A.sniper.paused) .. ")")
    MOCK.money = money
    MOCK.advance(5)
    check(A.sniper.paused == nil, "gold back: it carries on")
    A.toggleSnipe(false)
    local ids = {}
    for id in pairs(T.live) do ids[#ids + 1] = id end
    for _, id in ipairs(ids) do T.clearLiveDeal(id) end
  end
  -- Watch-list pinning (*) puts a chosen item at #1 priority, and Pages mode continuously walks
  -- multi-page browse results, updating market price histories and finding deals past page 1.
  T.toggleWatch(2589, "Linen Cloth", true)
  check(T.isWatched(2589) and A.snipeList()[1] == "Linen Cloth", "pinned watch item jumps to #1 on the Watch list")
  T.toggleWatch(2589, "Linen Cloth", false)
  MOCK.bagItems[#MOCK.bagItems + 1] = { id = 99911, name = "Deep Page Gem", sell = 400, quality = 2, level = 20 }
  MOCK.bagItems[#MOCK.bagItems + 1] = { id = 99912, name = "Shallow Pool Gem", sell = 300, quality = 2, level = 20 }
  MOCK.auctions = {
    { id = 2589, name = "Linen Cloth", count = 1, buyout = 180 },
    { id = 2592, name = "Wool Cloth", count = 1, buyout = 290 },
    { id = 99911, name = "Deep Page Gem", count = 1, buyout = 80 },
    { id = 99912, name = "Shallow Pool Gem", count = 1, buyout = 150 },
    { id = 4306, name = "Silk Cloth", count = 1, buyout = 5000 },
    { id = 4338, name = "Mageweave Cloth", count = 1, buyout = 5000 },
  }
  MOCK.browsePage = 2
  A.SWEEP_SLICE = 1 -- a page is filed a slice a frame (a big page in one go hitched the game)
  local moreBefore = MOCK.moreRequested or 0
  click(card, "Snipe Pages")
  check(A.snipeMode() == "sweep", "Pages mode selects continuous page scanning")
  click(card, "Snipe deals")
  MOCK.advance(6)
  check((MOCK.moreRequested or 0) >= moreBefore + 2 and (A.sniper.priced or 0) >= 2,
    "Pages mode walks through multiple browse pages and updates market price histories (" .. tostring(A.sniper.priced) .. " priced)")
  check(auction.price(2589).low == 180, "non-deal listings scanned on sniper pages update their stored price history")
  check((A.sweepSlices or 0) > 0, "a page is filed over several frames")
  A.SWEEP_SLICE = 150
  check(T.isLive(99911) and T.dealLabel(99911) == "Buy 1 for 80c",
    "Pages mode discovers and verifies a sniping deal sitting on a later page (" .. T.dealLabel(99911) .. ")")
  -- the snipe pop-up offers the live deal over the auction house, with its Buy button
  local pop = _G.LevelingCodexSnipeAlert
  check(pop and pop:IsShown() and questText(pop, "Deep Page Gem") and questText(pop, "Listed 80c"),
    "the snipe pop-up shows the live deal with its Buy button")
  check(questText(pop, "VENDOR") and questText(pop, "each"), "the pop-up tags the deal's kind and shows its profit per item")
  if T.isLive(99912) then
    check(questText(pop, "1 of 2"), "the pop-up counts both live deals")
    click(pop, "Next deal")
    check(questText(pop, "Shallow Pool Gem") and questText(pop, "2 of 2"), "Next shows the second live deal")
    click(pop, "Next deal")
    check(questText(pop, "Deep Page Gem"), "Next wraps round to the first")
  else
    check(false, "the second under-vendor gem goes live too")
  end
  -- the pop-up follows the Deals page's choices: a vendor deal leaves it on Flips, a minimum it
  -- doesn't reach or a pay cap under its price, and comes back when they're undone
  click(card, "Flips")
  check(not pop:IsShown(), "switching to Flips takes the vendor deal off the snipe pop-up")
  click(card, "Under vendor")
  check(pop:IsShown() and questText(pop, "Deep Page Gem"), "switching back to Under vendor brings the deal back")
  click(card, "At least 1g")
  check(not pop:IsShown(), "a minimum profit the deal doesn't reach hides the pop-up")
  click(card, "At least Any")
  check(pop:IsShown(), "lowering the minimum brings the pop-up back")
  click(card, "Max buy 10s")
  MOCK.advance(1)
  check(pop:IsShown(), "a pay cap over the deal's price keeps it")
  click(card, "Max buy No cap")
  local boughtBefore = #MOCK.purchases
  click(pop, "Buy deal")
  MOCK.advance(1)
  click(pop, "Buy deal") -- a commodity: the second click confirms the server's price
  MOCK.advance(3)
  check(#MOCK.purchases == boughtBefore + 1, "the pop-up's Buy buys the deal")
  click(card, "Snipe deals")
  local ss = MOCK.ns.auction.snipeSession()
  check(ss.alerts >= 1 and ss.searches > 0 and ss.run > 0 and ss.checks >= 1 and ss.buys >= 1 and ss.est > 0,
    "the sniper's session record counts its time, searches, alerts and checks (" .. ss.alerts .. " alerts, " .. ss.searches .. " searches, " .. ss.checks .. " checks, " .. ss.buys .. " buys, est " .. ss.est .. ", run " .. ss.run .. ")")
  local runStopped = ss.run
  MOCK.advance(30)
  check(MOCK.ns.auction.snipeSession().run == runStopped, "a stopped sniper's time stops too")
  MOCK.browsePage = nil
  MOCK.closeAuction()
  -- The listing cost becomes a realized win when the purchased stack is sold to an NPC.
  MOCK.bagItems = {
    { name = "Tigerseye", id = 818, quality = 1, level = 1, sell = 50, count = 2, class = "Trade Goods" },
  }
  local market = MOCK.ns.auctionMarket
  local beforeSale = market.record()
  MOCK.openMerchant({ items = {} })
  MOCK.advance(0.5)
  local shop = _G.LevelingCodexShopCard
  check(shop and shop:IsShown(), "the vendor card offers the tracked snipe")
  shop.sellSnipes:Click()
  MOCK.advance(1)
  local afterSale = market.record()
  check(afterSale.wins == beforeSale.wins + 1 and afterSale.profit == beforeSale.profit + 60
      and not T.notes().paid[818], "vendoring the two bargains closes their holding for a 60c win")
  MOCK.closeMerchant()
  -- your own loot of a sniped item isn't sniping money: of 12 Tigerseye sold, only the one still
  -- held from a snipe counts
  local held = T.logTrade("buy", 818, "Tigerseye", 1, 20)
  held.total, held.dealKind, held.vendor = 20, "vendor", 50
  afterSale = market.record()
  MOCK.bagItems = {
    { name = "Tigerseye", id = 818, quality = 1, level = 1, sell = 50, count = 12, class = "Trade Goods" },
  }
  MOCK.openMerchant({ items = {} })
  MOCK.advance(0.5)
  MOCK.bagItems = {}
  MOCK.event("BAG_UPDATE_DELAYED")
  MOCK.advance(1)
  local loot = market.record()
  check(loot.wins == afterSale.wins + 1 and loot.net == afterSale.net + 30 and loot.income == afterSale.income,
    "vendoring 11 looted Tigerseye with the sniped one counts only the snipe (income " .. loot.income .. "/" .. afterSale.income .. " wins " .. loot.wins .. "/" .. afterSale.wins .. " net " .. loot.net .. " was " .. afterSale.net .. ")")
  MOCK.closeMerchant()
  -- gear variants: a flip on random-enchant gear is judged against its own suffix's prices
  do
    local AU, TR = MOCK.ns.auction, MOCK.ns.auctionTrade
    local d0 = math.floor(MOCK.time / 86400)
    AU.store().items[99960] = { name = "Bandit Cloak", low = 500, n = 12, at = MOCK.time, vendor = 0,
      days = { [d0 - 2] = { low = 5000, med = 5000 }, [d0 - 1] = { low = 5000, med = 5000 } } }
    AU.recordVariant(99960, 11, 20, 600, 3)
    check(AU.variantPrice(99960, 11) and AU.variantPrice(99960, 11).low == 600, "a variant's listing is kept apart by its suffix")
    AU.store().items[99960].vars = {
      [11] = { low = 600, n = 3, ilvl = 20, days = { [d0 - 2] = 600, [d0 - 1] = 620 } },
      [22] = { low = 2000, n = 10, ilvl = 20, days = { [d0 - 2] = 5000, [d0 - 1] = 5100 } },
    }
    AU.version = (AU.version or 0) + 1
    AU.retarget("flip")
    check(not TR.sniperCandidate(99960, "Bandit Cloak", 500, 10, { itemID = 99960, itemSuffix = 11, itemLevel = 20 }),
      "a cheap 'of the Bear' isn't a flip against the item's mixed usual price")
    check(not TR.sniperCandidate(99960, "Bandit Cloak", 500, 10),
      "a listing without its suffix on gear with variants isn't valued as a flip")
    local monkey = TR.sniperCandidate(99960, "Bandit Cloak", 2000, 10, { itemID = 99960, itemSuffix = 22, itemLevel = 20 })
    check(monkey and monkey.kind == "flip" and monkey.worth == 5000 and monkey.suffix == 22 and monkey.exactKey.itemSuffix == 22,
      "an underpriced variant is a flip at its own usual price, searched by its exact key")
    local listed
    for _, d in ipairs(TR.deals(nil, true, true)) do if d.id == 99960 then listed = d end end
    check(listed and listed.suffix == 22 and listed.worth == 5000, "the Deals list values gear by variant (" .. tostring(listed and listed.suffix) .. ")")
  end
end

-- The Market tab: movers from days and from readings, the chart, hot items, the ticker; the
-- sniper following the Deals choices, checking a deal it finds and showing its potential profit;
-- a flip bought, posted and sold (the game's chat line) in the trade record; each page's refresh.
-- Quick Sell's live checks (own listings, lone listings, pricing modes, what you keep), Cancel
-- undercut, and the Deals page's budget and flip confidence.
-- The deal buyer's price guards: resale against the next listing, stale quotes and locks, a vendor
-- price that fell, the basket of ready deals and what this visit is estimated to make.
function S.auctionSnipeGuard()
  local day = math.floor((1700000000 + math.floor(MOCK.time)) / 86400)
  local function hist(low, n, before, vendor)
    return { low = low, med = low, n = n, at = 1700000000, vendor = vendor,
      days = { [day - 3] = { low = before, med = before }, [day - 2] = { low = before, med = before },
        [day - 1] = { low = before, med = before }, [day] = { low = low, med = low } } }
  end
  LevelingCodexDB = LevelingCodexDB or {}
  local items = { [3575] = hist(30, 18, 100, 1), [3576] = hist(66, 12, 100, 1), [3577] = hist(30, 4, 30, 50) }
  items[3575].name, items[3576].name, items[3577].name = "Iron Bar", "Tin Bar", "Gold Bar"
  LevelingCodexDB.auction = { version = 1, realms = { Mockrealm = { items = items } } }
  MOCK.money = 100000
  MOCK.auctions = {
    -- Iron Bar (usual 1s, buy limit 70c): 5 at 30c, 3 at 68c, then a wall of 10 at 72c
    { id = 3575, name = "Iron Bar", count = 5, buyout = 150 }, { id = 3575, name = "Iron Bar", count = 3, buyout = 204 },
    { id = 3575, name = "Iron Bar", count = 10, buyout = 720 },
    -- Tin Bar: 2 at 66c under the limit, 10 at 71c right above it
    { id = 3576, name = "Tin Bar", count = 2, buyout = 132 }, { id = 3576, name = "Tin Bar", count = 10, buyout = 710 },
    -- Gold Bar: a vendor deal, 4 at 30c that a vendor buys for 50c
    { id = 3577, name = "Gold Bar", count = 4, buyout = 120 },
  }
  S.login()
  if MOCK.minimal then return end
  MOCK.openAuction()
  MOCK.advance(2)
  click(AuctionHouseFrame, "Deals")
  click(_G.LevelingCodexAHPanel, "Flips") -- Deals opens on Under vendor
  local card = _G.LevelingCodexAHPanel
  local T = MOCK.ns.auctionTrade
  click(card, "Deal Iron Bar")
  MOCK.advance(1)
  local b = T.buying[3575]
  check(b and b.stage == "ready" and b.qty == 5 and b.total == 150 and b.trimmed == 3 and b.resale == 67 and b.nextListing == 68,
    "resale: the 68c bars sit too close to the 72c wall, so only the 30c ones are bought (" .. T.dealLabel(3575) .. ")")
  check(b and b.est == 165 and select(1, T.potential(b.deal)) == 165, "the estimate resells just under the next listing after the cut")
  check(questText(card, "Ready to buy: 1 deal"), "the basket line counts the checked deal")
  click(card, "Deal Tin Bar")
  MOCK.advance(1)
  check(T.dealLabel(3576) == "No profit left" and T.buying[3576].why == "no margin",
    "a flip the next listing leaves no profit on isn't offered (" .. T.dealLabel(3576) .. ")")
  -- a stale quote is searched again before anything is spent
  MOCK.advance(50)
  MOCK.ns.auctionPanel.refresh()
  check(T.dealLabel(3575) == "Recheck price" and not questText(card, "Ready to buy"), "a quote older than 45 s asks for a recheck")
  local searched = MOCK.searched or 0
  click(card, "Deal Iron Bar")
  check(#MOCK.purchases == 0 and chatHas("s old, so the Codex is checking") and (MOCK.searched or 0) == searched + 1,
    "Buy on a stale quote searches again instead of buying")
  MOCK.advance(1)
  check(T.dealLabel(3575) == "Buy 5 for 1s 50c", "the fresh quote is ready again (" .. T.dealLabel(3575) .. ")")
  -- the basket of two ready deals, and the Next deal button names its place in it
  click(card, "Under vendor")
  click(card, "Deal Gold Bar")
  MOCK.advance(1)
  check(questText(card, "Ready to buy: 1 deal") and T.basket(nil).n == 2, "the basket counts the deals of the kind shown")
  click(card, "Flips")
  -- a stale price lock is let go and searched again
  click(card, "Deal Iron Bar")
  MOCK.advance(1)
  check(T.dealLabel(3575) == "Confirm 1s 50c", "the server's total is locked (" .. T.dealLabel(3575) .. ")")
  MOCK.advance(35)
  MOCK.cancelledPurchase = nil
  click(card, "Deal Iron Bar")
  check(MOCK.cancelledPurchase and #MOCK.purchases == 0, "an old lock is cancelled, not confirmed")
  MOCK.advance(1)
  click(card, "Deal Iron Bar")
  MOCK.advance(1)
  click(card, "Deal Iron Bar")
  MOCK.advance(1)
  check(#MOCK.purchases == 1 and MOCK.purchases[1].qty == 5 and MOCK.purchases[1].total == 150
    and chatHas("Bought 5 Iron Bar for 1s 50c %(%+1s 65c est%. flip%)"), "the purchase is said with its resale estimate")
  check(T.visit.est == 165 and questText(card, "est. +1s 65c"), "this visit's estimated profit is kept and shown")
  check(T.notes().log[#T.notes().log].est == 165, "the trade record keeps the estimate")
  -- the vendor pays less now: the quote's limit follows it
  click(card, "Under vendor")
  click(card, "Deal Gold Bar")
  MOCK.advance(1)
  check(T.dealLabel(3577) == "Confirm 1s 20c", "the vendor deal is locked (" .. T.dealLabel(3577) .. ")")
  MOCK.ns.auction.store().items[3577].vendor = 25
  MOCK.ns.auction.version = MOCK.ns.auction.version + 1
  click(card, "Deal Gold Bar")
  check(#MOCK.purchases == 1 and MOCK.cancelledPurchase and chatHas("more than your deal limit"), "a vendor price that fell blocks the buy")
  check(MOCK.ns.auctionPanel.lastError == nil, "the Deals page draws without errors")
end

-- Quick Sell lists every tradeable item in your bags: an item some route step names somewhere
-- (Silk Cloth, a level 40 turn-in) used to vanish from it; one your profession still needs is kept
-- back (KEEP N), or stays listed as NEEDED when all of it is needed.
-- The vendor card's SNIPED FOR VENDOR list: one line per item (a long name never wraps into its
-- profit line), the most valuable first, and a last line for what doesn't fit.
-- Only items bought as under-vendor deals are sold as snipes: a flip that sits under its vendor
-- price, a soulbound item, a quest item and an item a quest in your log asks for stay (a player's
-- cloak bought for a quest went with the snipes); a stack bought partly as a flip sells only the
-- under-vendor part.
function S.vendorSnipeKeeps()
  MOCK.bagItems = {
    { name = "Sniped Belt", id = 91001, quality = 2, level = 20, sell = 1000, count = 1, class = "Armor" },
    { name = "Flipped Gloves", id = 91002, quality = 2, level = 20, sell = 1000, count = 1, class = "Armor" },
    { name = "Bound Bracers", id = 91003, quality = 2, level = 20, sell = 1000, count = 1, class = "Armor", bound = true },
    { name = "Old Relic", id = 91004, quality = 1, level = 20, sell = 1000, count = 1, class = "Quest" },
    { name = "Tough Cloak", id = 91005, quality = 2, level = 20, sell = 1000, count = 1, class = "Armor" },
    { name = "Twin Rings", id = 91006, quality = 2, level = 20, sell = 1000, count = 1, class = "Armor" },
    { name = "Twin Rings", id = 91006, quality = 2, level = 20, sell = 1000, count = 1, class = "Armor" },
  }
  MOCK.questLog[#MOCK.questLog + 1] = { questID = 99001, title = "A Cloak for Bob",
    objectives = { { text = "Tough Cloak: 0/1", type = "item", finished = false, numFulfilled = 0, numRequired = 1 } } }
  S.login()
  local T = MOCK.ns.auctionTrade
  local paid = T.notes().paid
  for id = 91001, 91005 do paid[id] = { each = 500, qty = 1, kind = "vendor" } end
  paid[91002].kind = "flip"
  paid[91006] = { each = 500, qty = 2, kind = "vendor", vendorQty = 1 }
  MOCK.ns.db().vendorSellSnipes = true
  local soldBefore, chatFrom = #(MOCK.sold or {}), #MOCK.chat
  MOCK.openMerchant({ items = {} })
  MOCK.advance(8)
  local sold = #(MOCK.sold or {}) - soldBefore
  local skipped = table.concat(MOCK.ns.vendor.snipeSkipped or {}, "; ")
  check(sold == 2, "only the under-vendor deals are sold (" .. sold .. " sold; kept: " .. skipped .. ")")
  for _, want in ipairs({ "Bound Bracers: soulbound", "Old Relic: a quest item", "Tough Cloak: a quest in your log needs it" }) do
    check(skipped:find(want, 1, true), "kept " .. want .. " (" .. skipped .. ")")
  end
  local line
  for i = chatFrom + 1, #MOCK.chat do if MOCK.chat[i]:find("snipes for", 1, true) then line = MOCK.chat[i] end end
  check(line and line:find("Hold Alt at the vendor to keep them", 1, true), "the auto-sell line says Alt keeps them (" .. tostring(line) .. ")")
  MOCK.closeMerchant()
  MOCK.ns.db().vendorSellSnipes = nil
end

function S.vendorSnipeCard()
  MOCK.bagItems = {}
  local names = { "Jagged Star of Healing", "Raider's Boots of Arcane Protection", "Shimmering Trousers of Arcane Protection",
    "Huntsman's Armor of the Whale", "Tigerseye", "Malachite", "Shadowgem", "Moss Agate" }
  for i, name in ipairs(names) do
    MOCK.bagItems[#MOCK.bagItems + 1] = { name = name, id = 90000 + i, quality = 2, level = 20, sell = 1000 * i, count = 1, class = "Armor" }
  end
  S.login()
  local T = MOCK.ns.auctionTrade
  for i = 1, #names do T.notes().paid[90000 + i] = { each = 500 * i, qty = 1, kind = "vendor" } end
  MOCK.openMerchant({ items = {} })
  MOCK.advance(0.5)
  local shop = _G.LevelingCodexShopCard
  check(shop and shop:IsShown() and questText(shop, "SNIPED FOR VENDOR"), "the vendor card lists the snipes")
  check(questText(shop, "1 x Moss Agate") and questText(shop, "paid"), "the most valuable snipe comes first, with what it cost")
  check(questText(shop, "and 3 more items"), "the snipes that don't fit are summed on one line")
  check((shop.sellSnipes:GetText() or ""):find("Sell 8 snipes", 1, true), "the button sells all of them (" .. tostring(shop.sellSnipes:GetText()) .. ")")
  -- the card keeps its side while it changes height
  local side = shop.where
  MOCK.bagItems[8] = { empty = true }
  MOCK.ns.vendor.refreshCard()
  check(shop.where == side, "the card stays on its side as it shrinks (" .. tostring(side) .. " -> " .. tostring(shop.where) .. ")")
  MOCK.closeMerchant()
  -- Sell sniped items at vendors (off by default): sold as the vendor window shows
  local soldBefore = #(MOCK.sold or {})
  MOCK.openMerchant({ items = {} })
  MOCK.advance(1)
  check(#(MOCK.sold or {}) == soldBefore, "sniped items are kept unless the setting is on")
  MOCK.closeMerchant()
  MOCK.ns.db().vendorSellSnipes = true
  -- the game drops a sale now and then (three snipes were left on the card in game): another pass sells them
  MOCK.dropSales = 2
  local chatFrom = #MOCK.chat
  MOCK.openMerchant({ items = {} })
  MOCK.advance(8)
  -- one short summary, not a line per item (a giant wall of lines in game)
  local itemLines, summaries = 0, 0
  for i = chatFrom + 1, #MOCK.chat do
    if MOCK.chat[i]:find("Vendored", 1, true) then itemLines = itemLines + 1 end
    if MOCK.chat[i]:find("snipes for", 1, true) then summaries = summaries + 1 end
  end
  check(itemLines == 0 and summaries == 1, "selling snipes says one summary line (" .. itemLines .. " item lines, " .. summaries .. " summaries)")
  check((MOCK.dropSales or 0) == 0 and (MOCK.ns.vendor.snipePasses or 0) >= 1, "a dropped sale gets another pass")
  check(#(MOCK.sold or {}) == soldBefore + 7 and chatHas("Sold 7 snipes for"), "with the setting on they are sold as the vendor opens ("
    .. (#(MOCK.sold or {}) - soldBefore) .. ")")
  MOCK.closeMerchant()
  MOCK.ns.db().vendorSellSnipes = nil
end

function S.auctionQuickSellKept()
  local day = math.floor((1700000000 + math.floor(MOCK.time)) / 86400)
  local function hist(name, low)
    return { name = name, low = low, med = low, n = 20, at = 1700000000, vendor = 10,
      days = { [day - 2] = { low = low, med = low }, [day - 1] = { low = low, med = low }, [day] = { low = low, med = low } } }
  end
  LevelingCodexDB = LevelingCodexDB or {}
  LevelingCodexDB.auction = { version = 1, realms = { Mockrealm = { items = {
    [4306] = hist("Silk Cloth", 300), [2589] = hist("Linen Cloth", 100), [2592] = hist("Wool Cloth", 200) } } } }
  MOCK.bagItems = {
    { name = "Silk Cloth", id = 4306, quality = 1, level = 1, sell = 38, count = 18, class = "Trade Goods" },
    { name = "Linen Cloth", id = 2589, quality = 1, level = 1, sell = 13, count = 20, class = "Trade Goods" },
    { name = "Wool Cloth", id = 2592, quality = 1, level = 1, sell = 33, count = 5, class = "Trade Goods" },
  }
  MOCK.money = 100000
  MOCK.auctions = { { id = 4306, name = "Silk Cloth", count = 20, buyout = 6000 } }
  S.login()
  if MOCK.minimal then return end
  local T = MOCK.ns.auctionTrade
  check(MOCK.ns.quests.routeItems()[4306], "Silk Cloth is an item the route names")
  local supplies = MOCK.ns.profSupplies
  MOCK.ns.profSupplies = function()
    return { { name = "Linen Cloth", n = 12, label = "Linen Bag (Tailoring)" }, { name = "Wool Cloth", n = 9, label = "Gray Woolen Shirt (Tailoring)" } }
  end
  MOCK.openAuction()
  MOCK.advance(2)
  click(AuctionHouseFrame, "Quick Sell")
  local card = _G.LevelingCodexAHPanel
  MOCK.advance(10)
  local rows = {}
  for _, r in ipairs(T.sellable()) do rows[r.id] = r end
  check(rows[4306] and rows[4306].count == 18 and not rows[4306].need, "Silk Cloth is in Quick Sell, all 18")
  check(questText(card, "Silk Cloth  x18"), "the Silk Cloth row shows")
  check(rows[2589] and rows[2589].count == 8 and rows[2589].have == 20 and rows[2589].need == 12, "Linen keeps 12 back for Tailoring, posts 8")
  check(questText(card, "Linen Cloth  x8") and questText(card, "KEEP 12"), "the Linen row says what's kept")
  check(rows[2592] and rows[2592].kept and rows[2592].count == 5, "Wool, all needed, stays listed as needed")
  check(questText(card, "NEEDED") and questText(card, "Post all"), "the Wool row says it's needed")
  check(T.nextPost() and T.nextPost().id ~= 2592, "Post next passes over a needed item")
  local posted = #(MOCK.posted or {})
  click(card, "Post Wool Cloth")
  check(#(MOCK.posted or {}) == posted, "the first Post on a needed item only asks")
  MOCK.ns.profSupplies = supplies
  MOCK.closeAuction()
end

-- Live check off: opening the auction house (straight onto Quick Sell) searches none of your bag items.
function S.auctionLiveOff()
  LevelingCodexDB = LevelingCodexDB or {}
  LevelingCodexDB.auctionNoLiveCheck = true
  MOCK.bagItems = {
    { name = "Linen Cloth", id = 2589, quality = 1, level = 1, sell = 13, count = 20, class = "Trade Goods" },
    { name = "Wool Cloth", id = 2592, quality = 1, level = 1, sell = 33, count = 5, class = "Trade Goods" },
  }
  MOCK.auctions = { { id = 2589, name = "Linen Cloth", count = 30, buyout = 3000 }, { id = 2592, name = "Wool Cloth", count = 4, buyout = 640 } }
  S.login()
  if MOCK.minimal then return end
  MOCK.searched, MOCK.browsed = 0, {}
  MOCK.openAuction()
  MOCK.advance(2)
  for _, pg in ipairs({ "Codex", "Market", "Deals", "Scan", "Quick Sell" }) do click(AuctionHouseFrame, pg); MOCK.advance(5) end
  check((MOCK.searched or 0) == 0 and #MOCK.browsed == 0, "the first visit after login, through every page, searches nothing with Live check off")
  MOCK.ns.auctionTrade.checkSellPrices({ 2589 }, true)
  MOCK.advance(3)
  do
    local out = table.concat(MOCK.ns.auctionTradeDebugLines(), "/")
    check(out:find("quick sell live checks: 1 batches, 1 items", 1, true) and out:find("with Live check off", 1, true), "/codex debug says what started live checks (" .. out:sub(1, 300) .. ")")
  end
  MOCK.closeAuction()
  MOCK.advance(1)
  MOCK.searched, MOCK.browsed = 0, {}
  MOCK.openAuction()
  MOCK.advance(15)
  check((MOCK.searched or 0) == 0 and #MOCK.browsed == 0,
    "with Live check off, opening the auction house searches nothing (" .. (MOCK.searched or 0) .. " item searches, " .. #MOCK.browsed .. " browses)")
  -- Scan on open: Scan all as the house opens, then not again within 15 min
  MOCK.closeAuction()
  MOCK.advance(1)
  local A = MOCK.ns.auction
  MOCK.openAuction()
  MOCK.advance(2)
  click(AuctionHouseFrame, "Scan")
  click(_G.LevelingCodexAHPanel, "Scan on open")
  check(LevelingCodexDB.auctionAutoScan, "the Scan page turns Scan on open on")
  MOCK.closeAuction()
  MOCK.advance(1)
  MOCK.browsed = {}
  MOCK.openAuction()
  MOCK.advance(30)
  check(A.autoScans == 1 and #MOCK.browsed > 0 and A.lastScanAt(), "opening the house starts Scan all (" .. A.autoScans .. ", " .. #MOCK.browsed .. " browses)")
  MOCK.closeAuction()
  MOCK.advance(60)
  MOCK.openAuction()
  MOCK.advance(10)
  check(A.autoScans == 1, "not again within 15 min")
  MOCK.closeAuction()
  MOCK.advance(16 * 60)
  MOCK.openAuction()
  MOCK.advance(10)
  check(A.autoScans == 2, "and again once 15 min have passed")
end

function S.auctionQuickSell()
  local day = math.floor((1700000000 + math.floor(MOCK.time)) / 86400)
  local function hist(low, n, before, vendor, days)
    local d = {}
    for k = 1, (days or 2) do d[day - k] = { low = before, med = before } end
    d[day] = { low = low, med = low }
    return { low = low, med = low, n = n, at = 1700000000, vendor = vendor, days = d }
  end
  LevelingCodexDB = LevelingCodexDB or {}
  local items = { [2589] = hist(100, 30, 100), [2592] = hist(150, 4, 300), [2318] = hist(100, 20, 100, 5, 6),
    [818] = hist(20, 1, 200, 1), [774] = hist(10, 12, 100, 1, 6) }
  items[2589].name, items[2592].name, items[2318].name = "Linen Cloth", "Wool Cloth", "Light Leather"
  items[818].name, items[774].name = "Tigerseye", "Malachite"
  LevelingCodexDB.auction = { version = 1, realms = { Mockrealm = { items = items } } }
  MOCK.bagItems = {
    { name = "Linen Cloth", id = 2589, quality = 1, level = 1, sell = 13, count = 20, class = "Trade Goods" },
    { name = "Wool Cloth", id = 2592, quality = 1, level = 1, sell = 33, count = 5, class = "Trade Goods" },
    { name = "Light Leather", id = 2318, quality = 1, level = 1, sell = 5, count = 10, class = "Trade Goods" },
  }
  MOCK.money = 100000
  MOCK.auctions = {
    -- Linen: a lone listing of 1 at 40c far under 30 at 100c
    { id = 2589, name = "Linen Cloth", count = 1, buyout = 40 }, { id = 2589, name = "Linen Cloth", count = 30, buyout = 3000 },
    -- Wool: yours is the cheapest
    { id = 2592, name = "Wool Cloth", count = 5, buyout = 600, mine = true }, { id = 2592, name = "Wool Cloth", count = 4, buyout = 640 },
    -- Light Leather: yours is undercut
    { id = 2318, name = "Light Leather", count = 5, buyout = 500, mine = true }, { id = 2318, name = "Light Leather", count = 10, buyout = 900 },
    -- deals: Tigerseye (one listing, a risky flip), Malachite (12 listed over 6 steady days, a safe flip)
    { id = 818, name = "Tigerseye", count = 1, buyout = 20 }, { id = 774, name = "Malachite", count = 12, buyout = 120 },
  }
  S.login()
  if MOCK.minimal then return end
  local T = MOCK.ns.auctionTrade
  MOCK.openAuction()
  MOCK.advance(2)
  click(AuctionHouseFrame, "Quick Sell")
  local card = _G.LevelingCodexAHPanel
  check(questText(card, "OLD PRICE") or questText(card, "QUEUED") or questText(card, "..."), "rows say their price isn't live yet")
  MOCK.advance(10)
  check(T.liveCheck(2589) and T.liveCheck(2592) and T.liveCheck(2318), "opening Quick Sell checks the bag items live")
  local linen = T.sellPrice(2589)
  check(linen.skipped and linen.skipped.price == 40 and linen.price == 99, "a lone cheap listing is passed over (" .. linen.price .. ")")
  check(questText(card, "LONE") and questText(card, "LIVE"), "the row tags the live price and the lone listing")
  local wool = T.sellPrice(2592)
  check(wool.matched and wool.price == 120, "your own cheapest listing is matched, not undercut (" .. wool.price .. ")")
  check(questText(card, "YOURS"), "the row says it matches your price")
  -- hovering a row shows the item's own tooltip, with the Codex's lines and how Quick Sell priced it
  do
    local h = findButton(card, function(l) return l == "Chart Linen Cloth" end)
    h:GetScript("OnEnter")(h)
    local lines = table.concat(GameTooltip._lines or {}, "/")
    check(lines:find("Auction: ", 1, true) and lines:find("Click to see its price chart", 1, true), "a row's hover shows the item tooltip (" .. lines:sub(1, 160) .. ")")
    GameTooltip:Hide()
  end
  -- live checks run only on Quick Sell, and the sniper waits for them
  do
    local A = MOCK.ns.auction
    T.checkSellPrices({ 2592, 2318 }, true)
    check(T.sellCheckActive() and A.snipeHold() == "quicksell", "the sniper waits while Quick Sell checks prices")
    click(AuctionHouseFrame, "Market")
    check(not T.sellCheckActive() or (T.sellCheckState()) and select(2, T.sellCheckState()) <= 1, "leaving Quick Sell stops its live checks")
    MOCK.advance(6)
    check(not T.sellCheckActive() and A.snipeHold() ~= "quicksell", "and the sniper carries on")
    click(AuctionHouseFrame, "Quick Sell")
  end
  -- one item's price refreshed on its own
  local before, at = MOCK.searched or 0, T.liveCheck(2589).at
  MOCK.auctions[2].buyout = 2700
  MOCK.advance(2)
  click(card, "Refresh Linen Cloth")
  MOCK.advance(2)
  check((MOCK.searched or 0) == before + 1 and T.liveCheck(2589).at > at and T.sellPrice(2589).price == 89,
    "R refreshes one row's live price (" .. T.sellPrice(2589).price .. ")")
  MOCK.auctions[2].buyout = 3000
  T.checkSellPrices({ 2589 }, true)
  MOCK.advance(2)
  check(T.sellPrice(2318).price == 89, "an undercut listing of yours doesn't hold the price up")
  local net = T.sellNet({ id = 2589, count = 20, bag = 0, slot = 1 }, linen)
  check(net.gross == 1980 and net.cut == 99 and net.deposit == 120 and net.net == 1761 and net.vendor == 260,
    "what you keep is the price less the cut and deposit (" .. net.net .. ")")
  check(questText(card, "you get " .. MOCK.ns.money(1761)) and questText(card, "YOU GET") and questText(card, "MORE THAN A VENDOR"),
    "rows and the summary show what you keep")
  click(card, "Skip lone listings")
  check(T.sellPrice(2589).price == 39, "Beat all undercuts the very cheapest")
  click(card, "Skip lone listings")
  -- pricing modes
  check(T.sellPrice(2592).warn, "Wool at 1s 20c is far under its usual 3s")
  click(card, "Pricing Smart")
  check(T.sellPrice(2592).price == 240 and not T.sellPrice(2592).warn, "Smart keeps it at 80% of usual")
  click(card, "Pricing Usual")
  check(T.sellPrice(2592).price == 300, "Usual posts at the usual price")
  click(card, "Pricing Undercut")
  -- live check first, then post
  MOCK.advance(700)
  MOCK.ns.auctionPanel.refresh()
  check(not T.liveCheck(2589), "a live check goes stale after 10 minutes")
  MOCK.auctions[2].buyout = 2400 -- the market moved: 80c each now
  T.stopSellChecks()
  local posted = #MOCK.posted
  local function row(id) for _, r in ipairs(T.sellable()) do if r.id == id then return r end end end
  T.post(row(2589))
  check(#MOCK.posted == posted and chatHas("Checking what"), "a post without a fresh price checks it first")
  MOCK.advance(2)
  local first = row(2589)
  check(first.sell.live and first.sell.price == 79, "the check sees the new price (" .. first.sell.price .. ")")
  click(card, "Post " .. first.name)
  check(#MOCK.posted == posted + 1 and MOCK.posted[#MOCK.posted].unit == 79, "the next click posts at the live price")
  -- live check off posts at once
  click(card, "Live check")
  check(not T.liveFirst(), "Live check can be turned off")
  MOCK.advance(700)
  posted = #MOCK.posted
  click(card, "Post Light Leather")
  check(#MOCK.posted == posted + 1, "with Live check off a post goes straight up")
  click(card, "Live check")
  -- Cancel undercut walks your undercut auctions
  T.queryOwned()
  MOCK.advance(1)
  click(card, "Check undercuts")
  MOCK.advance(4)
  check(T.undercutCount() >= 1 and questText(card, "Cancel undercut ("), "Cancel undercut shows how many are undercut")
  local cancelled = MOCK.cancelled or 0
  click(card, "Cancel undercut")
  check((MOCK.cancelled or 0) == cancelled and chatHas("Click again within 5 s"), "the first click arms it")
  click(card, "Cancel undercut")
  check((MOCK.cancelled or 0) == cancelled + 1, "the next click cancels the most valuable undercut auction")
  check(T.isRelist(2318), "a cancelled auction is marked to relist")
  MOCK.bagItems[#MOCK.bagItems + 1] = { name = "Light Leather", id = 2318, quality = 1, level = 1, sell = 5, count = 5, class = "Trade Goods" }
  MOCK.event("BAG_UPDATE_DELAYED")
  MOCK.advance(3)
  check(questText(card, "RELIST"), "it comes back tagged RELIST")
  -- Deals: confidence and budget
  click(AuctionHouseFrame, "Deals")
  click(_G.LevelingCodexAHPanel, "Flips") -- Deals opens on Under vendor
  local deals = {}
  for _, d in ipairs(T.deals()) do deals[d.id] = d end
  check(deals[818] and deals[818].conf == "risky" and deals[774] and deals[774].conf == "safe",
    "a lone listing with little history is risky, a busy steady one is safe")
  check(questText(card, "RISKY") and questText(card, "SAFE"), "deal rows show the confidence")
  if not MOCK.ns.db().auctionDealFilters then click(card, "Deal filters") end
  click(card, "Skip risky flips")
  check(not questText(card, "Tigerseye") and questText(card, "Malachite"), "risky flips can be hidden")
  click(card, "Skip risky flips")
  click(card, "Budget 1g")
  check(T.budget() == 10000 and questText(card, "Spent nothing") == false and questText(card, "of " .. MOCK.ns.money(10000)),
    "the budget shows what's left this visit")
  MOCK.money = 100000
  T.visit.spent = 9950
  click(card, "Deal Malachite")
  MOCK.advance(1)
  click(card, "Deal Malachite")
  check(#MOCK.purchases == 0 and chatHas("to stay in your budget"), "a commodity buy is cut to fit the budget")
  click(card, "Deal Malachite")
  MOCK.advance(1)
  click(card, "Next deal")
  MOCK.advance(1)
  check(#MOCK.purchases == 1 and MOCK.purchases[1].qty == 5, "it buys what the budget covers (" .. tostring(MOCK.purchases[1] and MOCK.purchases[1].qty) .. ")")
  -- the sniper session and scoreboard tooltips are label / value rows
  local function tipLines(name)
    local b = findButton(card, function(l) return l == name end)
    if not b then return "" end
    GameTooltip:ClearLines()
    MOCK.fire(b, "OnEnter")
    return table.concat(GameTooltip._lines or {}, "\n")
  end
  local sess = tipLines("Sniper session")
  check(sess:find("Running", 1, true) and sess:find("Searches", 1, true) and sess:find("Bought", 1, true)
    and not sess:find("listings checked", 1, true), "the sniper session tooltip is short rows (" .. sess .. ")")
  local score = tipLines("Scoreboard trades")
  check(score:find("Won / lost", 1, true) and score:find("Net profit", 1, true) and score:find("Click for your trade history", 1, true),
    "the scoreboard tooltip is short rows (" .. score .. ")")
  -- Quick Sell: the wheel scrolls the list under the cursor, the bag list and YOUR AUCTIONS each
  local store = LevelingCodexDB.auction.realms.Mockrealm.items
  for k = 1, 16 do
    local id = 5000 + k
    store[id] = hist(500 + k, 10, 500 + k)
    store[id].name = "Wheel Item " .. k
    MOCK.bagItems[#MOCK.bagItems + 1] = { name = "Wheel Item " .. k, id = id, quality = 1, level = 1, sell = 2, count = 1, class = "Trade Goods" }
    MOCK.auctions[#MOCK.auctions + 1] = { id = id, name = "Wheel Item " .. k, count = 1, buyout = 600, mine = true }
  end
  MOCK.event("BAG_UPDATE_DELAYED")
  click(AuctionHouseFrame, "Quick Sell")
  T.queryOwned()
  MOCK.advance(2)
  MOCK.ns.auctionPanel.refresh()
  local function zones(f, out)
    for _, c in ipairs({ f:GetChildren() }) do
      if c.codexKey and c:IsShown() then out[c.codexKey] = c end
      zones(c, out)
    end
    return out
  end
  local z = zones(card, {})
  check(z.selling and z.mine and z.selling._wheel and z.mine._wheel, "both Quick Sell lists have their own wheel area")
  local function pagers(f, out)
    for _, r in ipairs({ f:GetRegions() }) do
      if r:IsShown() and r._text and r._text:find("(mouse wheel scrolls)", 1, true) then out[#out + 1] = r._text:match("^(%d+)%-") end
    end
    for _, c in ipairs({ f:GetChildren() }) do if c:IsShown() then pagers(c, out) end end
    return out
  end
  local p0 = table.concat(pagers(card, {}), ",")
  check(p0 == "1,1", "both lists start at the top (" .. p0 .. ")")
  if z.selling and z.mine then
    MOCK.fire(z.selling, "OnMouseWheel", -1)
    local p1 = table.concat(pagers(card, {}), ",")
    check(p1 == "4,1", "the wheel over the bag list scrolls it, not YOUR AUCTIONS (" .. p1 .. ")")
    z = zones(card, {})
    MOCK.fire(z.mine, "OnMouseWheel", -1)
    local p2 = table.concat(pagers(card, {}), ",")
    check(p2 == "4,4", "the wheel over YOUR AUCTIONS scrolls that list (" .. p2 .. ")")
    z = zones(card, {})
    MOCK.fire(z.selling, "OnMouseWheel", 1)
    z = zones(card, {})
    MOCK.fire(z.mine, "OnMouseWheel", 1)
    check(table.concat(pagers(card, {}), ",") == "1,1", "scrolling back up returns to the top")
  end
  for _, pg in ipairs({ "Codex", "Market", "Deals", "Quick Sell", "Scan" }) do click(AuctionHouseFrame, pg) end
  check(MOCK.ns.auctionPanel.lastError == nil, "every page draws (" .. tostring(MOCK.ns.auctionPanel.lastError) .. ")")
end

-- Realm-wide price sharing (AuctionShare.lua): your readings go out over the hidden channel, others'
-- come in and fill the store, odd prices wait for a second player, liars are muted, the history
-- only takes prices two players agree on.
-- Saved prices in their compact shapes (2026-12-04: Michael's file was 23 MB, the readings and gear
-- variants as tables most of it): an older table store is rewritten after login, a slice a frame;
-- readings, variants and the usual price read the same before and after.
function S.auctionCompact()
  local day = math.floor((1700000000 + math.floor(MOCK.time)) / 86400)
  local t = time()
  LevelingCodexDB = LevelingCodexDB or {}
  local items = {
    [2589] = { name = "Linen Cloth", low = 100, n = 20, at = t - 600,
      tk = { t - 7200, 90, 30, t - 3600, 95, 25, t - 600, 100, 20 },
      days = { [day - 3] = { low = 80, med = 120, last = 80 }, [day - 2] = { low = 100, med = 100, last = 100 },
        [day - 1] = { low = 90, med = 90, last = 90 }, [day] = { low = 100, med = 100, last = 100 } } },
    [15347] = { name = "Bandit Cloak", low = 1000, n = 3, at = t - 60, days = {},
      vars = { [11] = { low = 600, n = 3, at = t - 3600, ilvl = 20, days = { [day - 2] = 600, [day - 1] = 620 } },
               [22] = { low = 900, n = 1, at = t - 20 * 86400, ilvl = 20, days = { [day - 20] = 900 } } } },
  }
  -- an item with more gear variants than are kept
  local many = { name = "Scout's Boots", low = 300, n = 9, at = t - 60, days = {}, vars = {} }
  for k = 1, 24 do many.vars[k] = { low = 300 + k, n = 1, at = t - k * 60, ilvl = 15, days = { [day] = 300 + k } } end
  items[14300] = many
  S.login()
  local A = MOCK.ns.auction
  -- seeded after login (the minimal client has no realm name): the pass starts 20 s in
  for id, it in pairs(items) do A.store().items[id] = it end
  local before = A.ticks(2589)
  local p0 = A.price(2589)
  check(#before == 3 and before[2].low == 95 and before[3].n == 20, "an older table of readings still reads")
  check(p0 and p0.usual == 100 and p0.days == 4 and p0.trend == 0,
    "the usual price and trend from the days (usual " .. tostring(p0 and p0.usual) .. ", trend " .. tostring(p0 and p0.trend) .. ")")
  local v11 = A.variantPrice(15347, 11)
  check(v11 and v11.low == 600 and v11.usual == 600 and v11.days == 2, "an older table variant still reads")
  MOCK.advance(25)
  for _ = 1, 40 do MOCK.advance(0.1) end
  local it = A.store().items[2589]
  check(type(it.tk) == "string", "the readings are one string after the compact pass (" .. type(it.tk) .. ")")
  local after = A.ticks(2589)
  check(#after == 3 and after[1].t == t - 7200 and after[2].low == 95 and after[3].n == 20, "the readings read the same after the pass")
  check(it.days[day - 1].last == nil and it.days[day].last == 100, "only today keeps its last reading")
  local p1 = A.price(2589)
  check(p1.usual == p0.usual and p1.trend == p0.trend, "the usual price is the same after the pass")
  local cloak = A.store().items[15347]
  check(type(cloak.vars[11]) == "string" and cloak.vars[22] == nil, "variants are strings, a variant unseen for 14 days is gone")
  v11 = A.variantPrice(15347, 11)
  check(v11 and v11.low == 600 and v11.n == 3 and v11.ilvl == 20 and v11.usual == 600 and v11.days == 2,
    "a variant reads the same after the pass")
  local n = 0
  for k in pairs(A.store().items[14300].vars) do n = n + 1; check(k <= A.VARIANT_MAX, "the newest variants stay (" .. k .. ")") end
  check(n == A.VARIANT_MAX, "an item keeps its " .. A.VARIANT_MAX .. " newest variants (" .. n .. ")")
  -- new readings go on the string; the market reads the last two from its end
  MOCK.advance(120)
  A.record(2589, "Linen Cloth", 130, 18)
  local aT, aLow, aN, bT, bLow, bN = A.lastTicks(A.store().items[2589])
  check(aLow == 100 and bLow == 130 and bN == 18 and aN == 20 and bT > aT, "the newest two readings from the end of the string")
  local r = MOCK.ns.auctionMarket.row(2589)
  check(r and r.move == 30 and r.supply == -10, "the market's move and supply from the string (" .. tostring(r and r.move) .. ", " .. tostring(r and r.supply) .. ")")
  for k = 1, 60 do MOCK.advance(120); A.record(2589, "Linen Cloth", 130 + k, 18) end
  check(#A.ticks(2589) == A.TICKS, "at most " .. A.TICKS .. " readings kept (" .. #A.ticks(2589) .. ")")
  A.recordVariant(15347, 33, 22, 777, 2)
  local v33 = A.variantPrice(15347, 33)
  check(v33 and v33.low == 777 and v33.ilvl == 22 and type(A.store().items[15347].vars[33]) == "string", "a new variant is filed compact")
  local lines = table.concat(MOCK.ns.auctionDebugLines(), "\n")
  check(lines:find("compact pass done", 1, true), "/codex debug reports the compact pass")
end

function S.auctionShare()
  local day = math.floor((1700000000 + math.floor(MOCK.time)) / 86400)
  local t = time()
  LevelingCodexDB = LevelingCodexDB or {}
  local hist = { [day - 3] = { low = 100, med = 100 }, [day - 2] = { low = 100, med = 100 }, [day - 1] = { low = 100, med = 100 } }
  LevelingCodexDB.auction = { version = 1, realms = { Mockrealm = { items = {
    [2589] = { name = "Linen Cloth", low = 100, n = 20, at = t - 7200, days = hist } } } } }
  S.login()
  local A, Sh = MOCK.ns.auction, MOCK.ns.auctionShare
  local b = Sh.b36
  check(Sh.isMyName("Tester Strife-Mockrealm") and Sh.isMyName("Tester") and not Sh.isMyName("Testa-Mockrealm"),
    "your own name with a surname (Forever's sender form) is you")
  A.store().items[2589] = A.store().items[2589] or { name = "Linen Cloth", low = 100, n = 20, at = t - 7200 }
  A.store().items[2589].days = hist
  -- the minimal client has no CHAT_MSG_ADDON: its reading is fed straight in
  local function from(who, text)
    if MOCK.minimal then Sh.receive(text, who) else MOCK.event("CHAT_MSG_ADDON", "LevCodexP", text, "CHANNEL", who) end
  end
  local function sentWith(code)
    for _, m in ipairs(MOCK.addonSent or {}) do
      if m.prefix == "LevCodexP" and m.text:find(code, 1, true) then return m end
    end
  end
  check(MOCK.minimal or (MOCK.addonPrefixes and MOCK.addonPrefixes.LevCodexP), "the sharing prefix is registered")
  MOCK.advance(16)
  if not MOCK.minimal then
    check(MOCK.channels.LevCodexPrices, "the price channel is joined after the world loads")
  end
  A.record(2589, "Linen Cloth", 90, 20)
  MOCK.advance(3)
  local m = sentWith(b(2589) .. "," .. b(90) .. ",")
  if MOCK.minimal then
    check(not m, "without a channel or a guild nothing is sent")
  else
    check(m and m.channel == "CHANNEL" and m.target == MOCK.channels.LevCodexPrices and m.text:sub(1, 3) == "P1;",
      "your own reading goes out on the price channel (" .. tostring(m and m.text) .. ")")
    -- the channel hands it back under a name UnitName doesn't give (a surname, the realm): still yours
    local peersBefore = Sh.stats.peers
    from("Tester Strife-Mockrealm", m.text)
    check(Sh.stats.peers == peersBefore and (Sh.stats.echo or 0) >= 1, "your own message coming back is not another player ("
      .. Sh.stats.peers .. " players)")
  end
  -- a price from another player fills the store, marked as shared, outside the history
  MOCK.advance(60)
  MOCK.lootItems = MOCK.lootItems or {}
  MOCK.lootItems[4306] = MOCK.lootItems[4306] or { name = "Silk Cloth", quality = 1 }
  from("Ann-Mockrealm", "P1;" .. b(4306) .. "," .. b(1200) .. ",5,0")
  local it = A.store().items[4306]
  check(it and it.low == 1200 and it.n == 5 and A.price(4306).shared, "a shared price is filed and marked shared (" .. MOCK.ns.auctionShareDebugLines()[1] .. ")")
  check(next(it.days) == nil, "one player's price doesn't join the history")
  -- (the minimal client's item cache doesn't know it)
  check(MOCK.minimal or (it.name and it.name ~= ""), "an item first known from someone else gets its name (" .. tostring(it.name) .. ")")
  local tip = A.tooltipLines(4306)
  local sharedLine = false
  for _, e in ipairs(tip) do if tostring(e[1]):find("shared)", 1, true) then sharedLine = true end end
  check(sharedLine, "the tooltip says the price is shared (" .. tostring(tip[1] and tip[1][1]) .. ")")
  from("Bo", "P1;" .. b(4306) .. "," .. b(1250) .. ",4,0")
  check(next(A.store().items[4306].days) ~= nil, "a second player agreeing puts it in the history")
  -- Settings > Helpers shows what sharing did, away from the auction house
  if not (win() and win():IsShown()) then slash("") end
  click(win(), "Settings")
  click(win(), "Helpers")
  check(questText(win(), "PRICE SHARING") and questText(win(), "heard 2 prices from 2 players") and questText(win(), "Of those: 2 filed")
    and questText(win(), "Last update just now.") and not questText(win(), "from Bo")
    and questText(win(), "in your database comes from other players"),
    "Settings > Helpers shows the shared prices this session, the last update and the database count")
  win():Hide()
  -- a shared price is never sent on again
  local before = #(MOCK.addonSent or {})
  MOCK.advance(5)
  check(not sentWith(b(4306) .. ","), "a price from someone else isn't passed on")
  -- an older price than your own is passed over
  from("Ann-Mockrealm", "P1;" .. b(2589) .. "," .. b(50) .. ",3," .. b(10))
  check(A.store().items[2589].low == 90, "a price older than your own reading is passed over")
  -- an outlier waits for a second player
  MOCK.advance(60)
  from("Ann-Mockrealm", "P1;" .. b(2589) .. "," .. b(5) .. ",9,0")
  check(A.store().items[2589].low == 90, "a price far under the usual waits for a second player (" .. tostring(A.store().items[2589].low) .. ", days "
    .. tostring(A.price(2589).days) .. ", usual " .. tostring(A.price(2589).usual) .. ")")
  from("Bo", "P1;" .. b(2589) .. "," .. b(5) .. ",9,0")
  check(A.store().items[2589].low == 5, "a second player confirms it")
  local today = A.store().items[2589].days[day]
  check(today and today.low == 5, "a confirmed odd price joins the day's history: both players agreed (" .. tostring(today and today.low) .. ")")
  -- odd prices nobody contradicts (a real silly listing) only wait: the sender isn't ignored (Michael, 2026-11-28)
  A.record(2589, "Linen Cloth", 100, 20)
  for i = 1, 8 do MOCK.advance(61); from("Cy", "P1;" .. b(2589) .. "," .. b(9999) .. ",1,0") end
  check(not Sh.muted["Cy"], "a sender with odd prices nobody contradicts isn't ignored")
  -- a player whose odd prices other players keep contradicting is ignored
  for i = 1, 6 do
    MOCK.advance(61); from("Cy", "P1;" .. b(2589) .. "," .. b(9999) .. ",1,0")
    from("Ed", "P1;" .. b(2589) .. "," .. b(100) .. ",20,0")
  end
  check(Sh.muted["Cy"], "a sender contradicted five times is ignored (" .. tostring(Sh.people["Cy"] and Sh.people["Cy"].contradicted) .. ")")
  check(not Sh.muted["Ed"], "the player who disagreed isn't")
  MOCK.advance(61)
  from("Cy", "P1;" .. b(4338) .. "," .. b(700) .. ",2,0")
  check(not A.store().items[4338], "a muted sender's prices are ignored")
  check(table.concat(Sh.fieldLines(), " "):find("1 player is ignored", 1, true), "Settings names one ignored player in the singular")
  -- a price four times the usual is no longer odd: it is filed at once
  MOCK.advance(61)
  from("Ed", "P1;" .. b(2589) .. "," .. b(400) .. ",3,0")
  check(A.store().items[2589].low == 400, "a price four times the usual is filed (" .. tostring(A.store().items[2589].low) .. ")")
  -- audit (2026-11-27): a busy sender's few contradicted prices don't get them muted
  for m = 0, 2 do
    local parts = {}
    for i = 1, 30 do parts[i] = b(5000 + m * 30 + i) .. "," .. b(300) .. ",2,0" end
    MOCK.advance(61); from("Dot", "P1;" .. table.concat(parts, "/"))
  end
  A.record(2589, "Linen Cloth", 100, 20)
  for i = 1, 6 do
    MOCK.advance(61); from("Dot", "P1;" .. b(2589) .. "," .. b(9999) .. ",1,0")
    from("Fay", "P1;" .. b(2589) .. "," .. b(100) .. ",20,0")
  end
  check(not Sh.muted["Dot"], "a sender whose contradicted prices are a small share of what they sent isn't muted")
  -- your own other characters are never held back: their reading is as good as yours
  A.store().shareAlts = A.store().shareAlts or {}
  A.store().shareAlts["Silfer Strife"] = true
  MOCK.advance(61)
  from("Silfer Strife-Mockrealm", "P1;" .. b(2589) .. "," .. b(9) .. ",4,0")
  check(A.store().items[2589].low == 9 and Sh.people["Silfer Strife"] and Sh.people["Silfer Strife"].alt,
    "a price from your own alt isn't held back (" .. tostring(A.store().items[2589].low) .. ")")
  local fl = table.concat(Sh.fieldLines(), " | ")
  check(fl:find("Silfer Strife (your character): 1 filed of 1", 1, true), "Settings lists who shared and that it's your character (" .. fl .. ")")
  check(fl:find("Player 1: ", 1, true) and not fl:find("Bo", 1, true) and not fl:find("Ann", 1, true),
    "Settings shows other players as Player N, never their names (" .. fl .. ")")
  -- a price you got, then scanned yourself, is counted as replaced, not lost
  MOCK.advance(61)
  A.record(2589, "Linen Cloth", 95, 20)
  MOCK.advance(61)
  fl = table.concat(Sh.fieldLines(), " | ")
  check(fl:find("have since replaced", 1, true), "Settings says your own scans replaced prices you got (" .. fl .. ")")
  -- broken or own messages do nothing
  from("Dee", "P1;zz,!!/1,2")
  from("Dee", "nonsense")
  from("Tester", "P1;" .. b(4339) .. ",5,1,0")
  check(not A.store().items[4339], "your own echo is ignored")
  check(Sh.stats.bad >= 2, "broken entries are counted, not filed")
  -- audit (2026-11-27): a reading is placed at the time it was read, in the market's readings too
  MOCK.advance(61)
  from("Ann-Mockrealm", "P1;" .. b(4500) .. "," .. b(800) .. ",3," .. b(5))
  local tk = A.ticks(4500)
  local at45 = A.store().items[4500] and A.store().items[4500].at
  check(at45 and math.abs(at45 - (time() - 330)) <= 1 and tk[#tk] and math.abs(tk[#tk].t - at45) <= 1,
    "a 5 minute old shared price is filed 5 and a half minutes back, its market reading too (" .. tostring(at45 and time() - at45) .. " s, reading "
    .. tostring(tk[#tk] and time() - tk[#tk].t) .. " s)")
  -- a flood of prices is filed a few at a time, not all in one frame
  local perSecond = Sh.PER_SECOND
  Sh.PER_SECOND = 5
  MOCK.advance(61)
  local parts = {}
  for i = 1, 30 do parts[i] = b(4600 + i) .. "," .. b(250) .. ",2,0" end
  from("Gil", "P1;" .. table.concat(parts, "/"))
  local filedNow = 0
  for i = 1, 30 do if A.store().items[4600 + i] then filedNow = filedNow + 1 end end
  check(filedNow <= 5 and Sh.inboxSize() >= 25 and table.concat(Sh.fieldLines(), " "):find("waiting to be filed", 1, true),
    "past the budget, prices wait in the inbox (" .. filedNow .. " filed, " .. Sh.inboxSize() .. " waiting)")
  Sh.PER_SECOND = perSecond
  for _ = 1, 12 do MOCK.advance(0.1) end
  local filedLater = 0
  for i = 1, 30 do if A.store().items[4600 + i] then filedLater = filedLater + 1 end end
  check(filedLater == 30 and Sh.inboxSize() == 0, "the inbox is filed over the next moments (" .. filedLater .. " of 30, " .. Sh.inboxSize() .. " waiting)")
  -- audit (2026-11-26): a new item's odd price is weighed against your own reading of it
  A.record(4400, "Heavy Stone", 1000, 5)
  MOCK.advance(61)
  from("Ann-Mockrealm", "P1;" .. b(4400) .. "," .. b(10) .. ",3,0")
  check(A.store().items[4400].low == 1000, "a price far under your own recent reading waits for a second player")
  if not MOCK.minimal then
    -- a player with your name on a connected realm is someone else
    from("Tester-Otherrealm", "P1;" .. b(4401) .. "," .. b(300) .. ",2,0")
    check(A.store().items[4401] and A.store().items[4401].low == 300, "a same-named player from another realm is not you")
    -- prices come only over the channel or the guild
    MOCK.event("CHAT_MSG_ADDON", "LevCodexP", "P1;" .. b(4402) .. "," .. b(300) .. ",2,0", "WHISPER", "Eve")
    check(not A.store().items[4402], "a whispered price message is ignored")
    -- an ID the game has no item for never enters the store
    local had = C_Item.GetItemInfoInstant
    C_Item.GetItemInfoInstant = function(id) if id == 1999999 then return nil end return id end
    from("Ann-Mockrealm", "P1;" .. b(1999999) .. "," .. b(300) .. ",2,0")
    C_Item.GetItemInfoInstant = had
    check(not A.store().items[1999999], "a made-up item ID is not filed")
    -- lines typed into the price channel stay out of chat, others don't
    local f = MOCK.chatFilters and MOCK.chatFilters.CHAT_MSG_CHANNEL
    check(f and f(nil, "CHAT_MSG_CHANNEL", "hi", "Bo", "", "6. LevCodexPrices", "", "", 0, 6, "LevCodexPrices") == true
      and not f(nil, "CHAT_MSG_CHANNEL", "LevCodexPrices", "Bo", "", "1. General", "", "", 0, 1, "General"),
      "chat typed into the price channel is hidden, General isn't")
    check(MOCK.chatFilters.CHAT_MSG_CHANNEL_NOTICE_USER, "the channel's owner notices are filtered too")
    -- a refused join is tried again, and Settings says when it gave up
    Sh.setOn(false)
    MOCK.channelRefused = true
    Sh.setOn(true)
    MOCK.advance(62)
    check(not MOCK.channels.LevCodexPrices and not Sh.joinFailed(), "a refused join waits to try again")
    MOCK.channelRefused = nil
    MOCK.advance(62)
    check(MOCK.channels.LevCodexPrices, "the join is tried again a minute later")
    Sh.setOn(false)
    MOCK.channelRefused = true
    Sh.setOn(true)
    MOCK.advance(62 * 6)
    local lines = table.concat(Sh.fieldLines(), " ")
    check(Sh.joinFailed() and lines:find("wouldn't let it join", 1, true), "after five refusals it says why (" .. lines .. ")")
    MOCK.channelRefused = nil
    Sh.setOn(true)
    check(MOCK.channels.LevCodexPrices and not Sh.joinFailed(), "turning it on again joins")
    MOCK.auctions = {}
    MOCK.openAuction()
    MOCK.advance(2)
    click(AuctionHouseFrame, "Scan")
    local panel = _G.LevelingCodexAHPanel
    local AP = MOCK.ns.auctionPanel
    check(questText(panel, "Share prices") and questText(panel, "Realm channel: sent")
      and not AP.lastError, "the Scan page has the sharing switch and its count (" .. tostring(AP.lastError) .. ")")
    check(AP.scanBottom and AP.scanBottom + 8 <= AP.scanLimit, "the Scan page's settings fit inside the auction house ("
      .. tostring(AP.scanBottom) .. " of " .. tostring(AP.scanLimit) .. ")")
    click(panel, "Share prices")
    check(not Sh.on() and not MOCK.channels.LevCodexPrices, "turning it off leaves the channel")
    MOCK.closeAuction()
  end
  -- every item gets its turn: 400 cheap readings wait while dear ones keep arriving
  if Sh.on() == false then Sh.setOn(true) end
  for _ = 1, 30 do if not Sh.build() then break end end
  for i = 1, 400 do A.record(60000 + i, "Cheap " .. i, 1, 1) end
  local sentCheap = {}
  for round = 1, 12 do
    MOCK.advance(2)
    for i = 1, 600 do A.record(70000 + i, "Dear " .. i, 100000 + round, 20) end
    for _ = 1, 12 do
      local msg, ids = Sh.build()
      if not msg then break end
      for _, id in ipairs(ids) do if id > 60000 and id <= 60400 then sentCheap[id] = true end end
    end
  end
  -- the 1 s tick sends some of them while the clock moves on
  for _, m in ipairs(MOCK.addonSent or {}) do
    if m.prefix == "LevCodexP" then
      for part in m.text:gmatch("([0-9a-z]+),[0-9a-z]+,[0-9a-z]+,[0-9a-z]+") do
        local id = tonumber(part, 36)
        if id and id > 60000 and id <= 60400 then sentCheap[id] = true end
      end
    end
  end
  local cheap = 0
  for _ in pairs(sentCheap) do cheap = cheap + 1 end
  check(cheap == 400, "cheap items still go out while the sniper keeps finding dear ones (" .. cheap .. " of 400)")
  local dbg = table.concat(MOCK.ns.auctionShareDebugLines(), "\n")
  check(dbg:find("price sharing:", 1, true), "the debug line")
end

-- Catch-up at login: an old store asks once; another player's answer is filed even when its prices
-- are older than a live update may be; a player with a fresh scan answers an ask, unless someone
-- else answers first.
function S.auctionShareCatchup()
  local t = time()
  LevelingCodexDB = LevelingCodexDB or {}
  LevelingCodexDB.auction = { version = 1, realms = { Mockrealm = { items = {
    [2589] = { name = "Linen Cloth", low = 100, n = 20, at = t - 7200 } } } } }
  S.login()
  local A, Sh = MOCK.ns.auction, MOCK.ns.auctionShare
  local b = Sh.b36
  local function from(who, text) MOCK.event("CHAT_MSG_ADDON", "LevCodexP", text, "CHANNEL", who) end
  local function count(code)
    local n = 0
    for _, m in ipairs(MOCK.addonSent or {}) do
      if m.prefix == "LevCodexP" and m.text:sub(1, #code) == code then n = n + 1 end
    end
    return n
  end
  MOCK.advance(16)
  check(MOCK.channels.LevCodexPrices, "the price channel is joined")
  check(count("Q1;") == 0, "no ask before the channel has settled")
  MOCK.advance(25)
  check(count("Q1;") == 1 and Sh.catchup.askedAt and Sh.catchup.askedAt > 0, "a player without a recent scan asks to catch up")
  MOCK.advance(60)
  check(count("Q1;") == 1, "it asks once a session")
  MOCK.lootItems = MOCK.lootItems or {}
  MOCK.lootItems[4306] = MOCK.lootItems[4306] or { name = "Silk Cloth", quality = 1 }
  from("Ann-Mockrealm", "S1;" .. b(1))
  from("Ann-Mockrealm", "C1;" .. b(4306) .. "," .. b(1200) .. ",5," .. b(60))
  local it = A.store().items[4306]
  check(it and it.low == 1200 and Sh.catchup.filed == 1, "an hour-old catch-up price is filed (" .. tostring(it and it.low) .. ")")
  from("Ann-Mockrealm", "P1;" .. b(4307) .. "," .. b(500) .. ",5," .. b(60))
  check(not A.store().items[4307], "a live update that old is still passed over")
  check(table.concat(Sh.fieldLines(), " "):find("another player sent 1 price", 1, true), "Settings says what the catch-up brought")
  -- serving: a fresh scan of your own answers someone else's ask
  MOCK.advance(200)
  A.store().fullAt = time()
  for i = 1, 40 do A.record(80000 + i, "Fresh " .. i, 100 * i, 3) end
  MOCK.advance(20) -- the live updates go out first
  check(Sh.canServe(), "a fresh scan can serve a catch-up")
  from("Bo-Mockrealm", "Q1;")
  MOCK.advance(13)
  check(count("S1;") == 1, "it answers the ask once")
  MOCK.advance(30)
  check(count("C1;") >= 1 and Sh.catchup.sent >= 40, "and sends its prices as catch-up messages (" .. Sh.catchup.sent .. ")")
  -- someone else answering first: it stands down
  MOCK.advance(200)
  from("Cy-Mockrealm", "Q1;")
  from("Dee-Mockrealm", "S1;" .. b(3))
  MOCK.advance(15)
  check(count("S1;") == 1, "another player answering first means it doesn't answer too")
  -- a stale scan never serves
  MOCK.advance(200)
  A.store().fullAt = time() - 3600
  check(not Sh.canServe(), "an hour-old scan doesn't serve")
end

-- The trade record is kept per character (Michael, 2026-11-25: his paladin showed his warrior's
-- wins); the realm-wide record from before waits until a character claims it.
function S.auctionPerChar()
  local t = time()
  S.login()
  -- an older Codex kept one record for the realm (seeded after login: the minimal client has no realm name)
  local store = MOCK.ns.auction.store()
  store.items[2589] = { name = "Linen Cloth", low = 150, n = 30, at = t, days = {} }
  store.trade = { hidden = { [4306] = true }, log = {
    { t = t - 600, k = "buy", id = 2589, name = "Linen Cloth", qty = 10, each = 50 },
    { t = t - 300, k = "sold", id = 2589, name = "Linen Cloth", qty = 10, each = 200 },
  }, paid = { [2589] = { each = 50, qty = 5 } } }
  local T, M = MOCK.ns.auctionTrade, MOCK.ns.auctionMarket
  check(M.record().wins == 0 and #T.notes().log == 0, "an older shared record isn't this character's")
  check(T.isHidden(4306), "hidden items stay shared by the realm")
  check(T.legacyRecord() and T.legacyRecord().trades == 2, "the older record waits to be claimed")
  if not MOCK.minimal then
    MOCK.openAuction()
    MOCK.advance(2)
    click(AuctionHouseFrame, "Market")
    local panel = _G.LevelingCodexAHPanel
    click(panel, "Your trades")
    check(questText(panel, "kept per character"), "Your trades offers the older record")
    click(panel, "Claim record")
    check(not T.legacyRecord() == false, "one click doesn't claim it yet")
    click(panel, "Claim record")
    MOCK.closeAuction()
  else
    T.claimLegacy()
  end
  check(not T.legacyRecord() and M.record().wins == 1 and T.notes().paid[2589], "the claimed record is this character's ("
    .. tostring(M.record().wins) .. " wins)")
  -- another character starts its own
  MOCK.playerName = "Alt"
  T.logVersion = T.logVersion + 1
  check(M.record().wins == 0 and not T.notes().paid[2589] and T.isHidden(4306), "another character has its own record ("
    .. M.record().wins .. " wins, paid " .. tostring(T.notes().paid[2589]) .. ", hidden " .. tostring(T.isHidden(4306)) .. ")")
  T.logTrade("buy", 2589, "Linen Cloth", 1, 60)
  MOCK.playerName = nil
  T.logVersion = T.logVersion + 1
  check(M.record().wins == 1 and #T.notes().log == 2, "and doesn't touch the first one's")
  MOCK.playerName = nil
end

function S.auctionMarket()
  local day = math.floor((1700000000 + math.floor(MOCK.time)) / 86400)
  local t = time()
  local function hist(name, before, low, n, vendor)
    return { name = name, low = low, med = low, n = n, at = t, vendor = vendor,
      days = { [day - 2] = { low = before, med = before }, [day - 1] = { low = before, med = before }, [day] = { low = low, med = low } } }
  end
  LevelingCodexDB = LevelingCodexDB or {}
  local items = {
    [2589] = hist("Linen Cloth", 100, 150, 30), [2592] = hist("Wool Cloth", 300, 150, 4),
    [4338] = hist("Mageweave Cloth", 500, 200, 3),
    [4306] = { name = "Silk Cloth", low = 1500, n = 5, at = t, days = {}, tk = { t - 3600, 1000, 20, t - 60, 1500, 5 } },
  }
  LevelingCodexDB.auction = { version = 1, realms = { Mockrealm = { items = items } } }
  MOCK.money = 100000
  MOCK.auctions = { { id = 4338, name = "Mageweave Cloth", count = 3, buyout = 600 },
    { id = 2589, name = "Linen Cloth", count = 30, buyout = 4500 }, { id = 4306, name = "Silk Cloth", count = 5, buyout = 7500 } }
  S.login()
  local M = MOCK.ns.auctionMarket
  check(#M.gainers() == 2 and #M.losers() == 2, "movers from days and from readings (" .. #M.gainers() .. " up, " .. #M.losers() .. " down)")
  check(M.row(4306).move == 50 and M.row(4306).supply == -75 and M.row(4306).signal == "hot", "a price up 50% with the supply down 75% is hot")
  check(M.row(2592).signal == "buy", "a price far under its usual says buy")
  do
    -- the lists worked out from the rows are kept until the rows change; while the sniper files
    -- prices every second they're reused for M.LIVE_TTL seconds (the Market page hitched)
    local c = M.counts()
    check(c.up == 2 and c.down == 2 and c.rows == 4, "one pass counts the movers (" .. c.up .. " up, " .. c.down .. " down, " .. c.rows .. " rows)")
    local A = MOCK.ns.auction
    local b0 = M.memoStats.builds
    M.gainers(15); M.gainers(15)
    check(M.memoStats.builds - b0 <= 1, "an unchanged market reuses its movers list")
    A.record(2592, "Wool Cloth", 600, 4)
    MOCK.advance(1.3)
    check(#M.gainers(15) == 3, "a new price rebuilds the movers once the rows do while the sniper is off (" .. #M.gainers(15) .. ")")
    A.sniper.on = true
    A.record(2592, "Wool Cloth", 150, 4)
    MOCK.advance(1.3)
    check(#M.gainers(15) == 3, "while the sniper runs the movers wait up to " .. M.LIVE_TTL .. " s")
    MOCK.advance(M.LIVE_TTL)
    check(#M.gainers(15) == 2, "and then follow the new price (" .. #M.gainers(15) .. ")")
    A.sniper.on = false
    -- estimated sales: listings that vanish between your own readings, per day
    A.record(4338, "Mageweave Cloth", 200, 30)
    MOCK.advance(120)
    A.record(4338, "Mageweave Cloth", 210, 18)
    MOCK.advance(120)
    A.record(4338, "Mageweave Cloth", 210, 25) -- new listings add nothing
    check(A.volumeText(4338) == "~12 sold a day", "vanished listings count as sold a day (" .. tostring(A.volumeText(4338)) .. ")")
    GameTooltip:SetOwner(UIParent)
    GameTooltip:SetHyperlink("item:4338")
    local lines = table.concat(GameTooltip._lines or {}, "/")
    check(not lines:find("sold a day", 1, true), "the estimate stays out of the tooltip (Michael: the AH tools only)")
  end
  MOCK.openAuction()
  MOCK.advance(2)
  click(AuctionHouseFrame, "Codex")
  local panel = _G.LevelingCodexAHPanel
  check(questText(panel, "MARKET MOVERS") and questText(panel, "YOUR TRADES") and questText(panel, "+50%"), "Overview shows the movers")
  check(questText(panel, "GOLD NOW") and questText(panel, "THIS VISIT") and questText(panel, "TO SELL") and questText(panel, "NET PROFIT")
    and not MOCK.ns.auctionPanel.lastError, "the Overview's scoreboard (" .. tostring(MOCK.ns.auctionPanel.lastError) .. ")")
  click(panel, "Tile DEALS")
  check(questText(panel, "CODEX DEALS"), "the DEALS tile opens the Deals page")
  click(AuctionHouseFrame, "Market")
  check(questText(panel, "TRACKED") and questText(panel, "RISING") and questText(panel, "SHARE RISING") and questText(panel, "50% up")
    and not MOCK.ns.auctionPanel.lastError, "the Market page's pulse strip (" .. tostring(MOCK.ns.auctionPanel.lastError) .. ")")
  click(panel, "Tile HOT / SIGNALS")
  check(questText(panel, "HOT RIGHT NOW"), "the HOT tile opens Hot and signals")
  click(panel, "Movers")
  click(AuctionHouseFrame, "Scan")
  check(questText(panel, "ITEMS PRICED") and questText(panel, "WITH HISTORY") and questText(panel, "FRESH (1 H)") and questText(panel, "LAST SCAN")
    and not MOCK.ns.auctionPanel.lastError, "the Scan page's price data strip (" .. tostring(MOCK.ns.auctionPanel.lastError) .. ")")
  click(AuctionHouseFrame, "Codex")
  do
    local tk = findButton(panel, function(l) return l == "Ticker Silk Cloth" end)
    check(tk and tk:IsShown() and questText(tk, "Silk Cloth") and questText(tk, "15s") and questText(tk, "+50%"),
      "the ticker shows each move as a button with its name, price and change")
    MOCK.advance(1)
    check(not MOCK.ns.auctionPanel.lastError, "the ticker scrolls without an error")
    tk:Click()
    check(questText(panel, "CODEX MARKET") and questText(panel, "PRICE CHART") and questText(panel, "Silk Cloth"),
      "a click on the ticker charts that item")
    click(panel, "Interval 1h")
    check(not MOCK.ns.auctionPanel.lastError and questText(panel, "Range (30 h)"), "the 1h interval buckets the readings")
    click(panel, "Interval 1m")
    check(not MOCK.ns.auctionPanel.lastError and questText(panel, "Range (30 min)"), "the 1m interval")
    click(panel, "Interval Auto")
    click(AuctionHouseFrame, "Codex")
  end
  click(AuctionHouseFrame, "Market")
  check(questText(panel, "CODEX MARKET") and questText(panel, "TOP GAINERS") and questText(panel, "TOP LOSERS")
    and questText(panel, "PRICE CHART") and questText(panel, "-50%"), "the Market page lists gainers and losers with a chart")
  click(panel, "Sales")
  check(questText(panel, "TOP SELLERS") and questText(panel, "Mageweave Cloth") and questText(panel, "~12/d")
    and questText(panel, "SALES MOVING") and not MOCK.ns.auctionPanel.lastError, "Sales lists the top sellers by estimated sales (" .. tostring(MOCK.ns.auctionPanel.lastError) .. ")")
  click(panel, "Chart Mageweave Cloth")
  check(questText(panel, "Sold a day") and questText(panel, "~12 (est.)"), "the chart gives the estimated sales a day")
  click(panel, "Movers")
  click(panel, "Chart Wool Cloth")
  check(questText(panel, "usual 3s") and questText(panel, "BUY") and questText(panel, "Range (days)"), "a click charts the item with its signal")
  check(questText(panel, "Since last look") and questText(panel, "Listed") and questText(panel, "Swings"), "the chart's figures")
  -- an item a scan filed by ID only (page by page, or another addon's scan) gets its name and icon
  -- from the item cache, not "item 763" and a question mark
  do
    local A = MOCK.ns.auction
    MOCK.lootItems[763] = { name = "Tarnished Chain Boots" }
    A.record(763, nil, 1625, 1)
    local r = MOCK.ns.auctionMarket.row(763)
    check(r and r.name == "Tarnished Chain Boots" and A.store().items[763].name == "Tarnished Chain Boots" and A.iconOf(763) == 134400,
      "a nameless item takes the cache's name and icon (" .. tostring(r and r.name) .. ")")
    A.store().items[763] = nil
  end
  -- a price saved before the readings were kept is the first reading: one search gives a change
  do
    local A = MOCK.ns.auction
    local it = A.store().items[2592]
    local keep = it.tk
    it.tk, it.at, it.low, it.n = nil, it.at - 3600, 900, 4
    A.record(2592, "Wool Cloth", 1000, 6)
    local tk = A.ticks(2592)
    check(#tk == 2 and tk[1].low == 900 and tk[2].low == 1000, "the old price seeds the readings")
    A.record(2592, "Wool Cloth", 1100, 5)
    check(#A.ticks(2592) == 3 or A.ticks(2592)[1].low == 900, "a search soon after keeps the earlier reading to compare with")
    local r = MOCK.ns.auctionMarket.row(2592)
    check(r and r.move and r.wasN, "since last look and listed have two readings")
    it.tk = keep
  end
  local lines = 0
  local function count(f)
    for _, r in ipairs({ f:GetRegions() }) do if r._isLine and r:IsShown() and r._start and r._finish then lines = lines + 1 end end
    for _, c in ipairs({ f:GetChildren() }) do count(c) end
  end
  count(panel)
  check(lines >= 2, "the chart draws its price as a line (" .. lines .. " segments)")
  click(panel, "Hot and signals")
  check(questText(panel, "HOT RIGHT NOW") and questText(panel, "BUY AND SELL SIGNALS") and questText(panel, "HOT"), "hot items and signals")
  local before = #MOCK.browsed
  click(panel, "Recheck movers")
  local function recheckText()
    local b = findButton(panel, function(l) return l == "Recheck movers" end)
    return b and b:GetText() or ""
  end
  check(recheckText():find("Working 0 / ", 1, true), "a quick refresh shows its progress on the button (" .. recheckText() .. ")")
  MOCK.advance(4.5)
  check(recheckText() == "Done", "the button says Done when its searches are back (" .. recheckText() .. ")")
  MOCK.advance(5)
  check(recheckText() == "Recheck movers", "then it goes back to its name")
  local silk = false
  for i = before + 1, #MOCK.browsed do if MOCK.browsed[i] == "Silk Cloth" then silk = true end end
  check(silk and chatHas("Rechecking"), "Recheck movers searches the page's items again from the header")
  -- the sniper on flips only
  click(AuctionHouseFrame, "Deals")
  click(panel, "Flips")
  local sn = MOCK.ns.auction.sniper
  MOCK.bagItems = {
    { name = "Mageweave Cloth", id = 4338, quality = 1, level = 1, sell = 3, count = 1, class = "Trade Goods" },
    { name = "Blinding Powder", id = 99901, quality = 1, level = 1, sell = 0, count = 1, class = "Trade Goods" },
  }
  local A = MOCK.ns.auction
  A.record(4338, "Mageweave Cloth", 200, 3)
  local T = MOCK.ns.auctionTrade
  A.retarget("flip")
  T.setMinProfit(10)
  check(("," .. table.concat(A.snipeList(), ",") .. ","):find(",Mageweave Cloth,", 1, true),
    "Flips watches a profitable flip even if the vendor value is below the profit threshold")
  T.setMinProfit(0)
  A.retarget("flip")
  A.store().items[99901] = hist("Blinding Powder", 900, 1, 1, 500) -- stale vendor value
  A.record(99901, "Blinding Powder", 1, 1)
  MOCK.auctions[#MOCK.auctions + 1] = { id = 99901, name = "Blinding Powder", count = 1, buyout = 1 }
  click(panel, "Snipe deals")
  for _, name in ipairs(sn.list) do check(name ~= "Blinding Powder", "watch list skips items with no NPC sell price") end
  check(sn.on and sn.kind == "flip", "the sniper takes the kind chosen on the page")
  MOCK.advance(12)
  check(T.dealLabel(4338) == "Buy 3 for 6s", "a deal the sniper finds is checked at once (" .. T.dealLabel(4338) .. ")")
  check(questText(panel, "+8s 25c") and findButton(panel, function(l) return l == "Buy all Mageweave Cloth" end) and questText(panel, "potential profit"),
    "its row and the sniper show the potential profit and stack cap choices")
  click(panel, "Under vendor")
  check(sn.kind == "vendor", "a new choice changes what the sniper watches")
  if sn.on then click(panel, "Snipe deals") end
  check(not findButton(panel, function(l) return l == "All deals" end), "there is no All deals choice any more")
  click(panel, "Flips")
  A.retarget(nil)
  check(sn.kind == "vendor", "a sniper with no choice watches under-vendor deals")
  check(findButton(panel, function(l) return l == "Recheck deals" end) and findButton(panel, function(l) return l == "Scan all" end),
    "the Deals page has its own refresh next to Scan all")
  -- buy, post and sell a flip
  click(panel, "Deal Mageweave Cloth")
  MOCK.advance(1)
  click(panel, "Deal Mageweave Cloth")
  MOCK.advance(1)
  check(#MOCK.purchases == 1, "the deal is bought")
  MOCK.auctions = {}
  MOCK.bagItems = { { name = "Mageweave Cloth", id = 4338, quality = 1, level = 1, sell = 0, count = 3, class = "Trade Goods" } }
  MOCK.event("BAG_UPDATE_DELAYED")
  click(AuctionHouseFrame, "Quick Sell")
  check(findButton(panel, function(l) return l == "Reprice bags" end), "Quick Sell has Reprice bags")
  MOCK.advance(3)
  click(panel, "Post Mageweave Cloth")
  check(#MOCK.posted == 1, "the flip is posted at its usual price once none remain listed")
  MOCK.event("CHAT_MSG_SYSTEM", "A buyer has been found for your auction of Mageweave Cloth.")
  local rec = M.record()
  check(rec.wins == 1 and rec.profit > 0 and rec.flips[1].name == "Mageweave Cloth", "the sale closes the post as a won flip")
  click(AuctionHouseFrame, "Market")
  click(panel, "Your trades")
  check(questText(panel, "NET PROFIT") and questText(panel, "FLIPS WON") and questText(panel, "100%") and questText(panel, "SOLD")
    and questText(panel, "BOUGHT") and questText(panel, "POSTED"), "Your trades shows the record and the log")
  for _, pg in ipairs({ "Codex", "Market", "Deals", "Quick Sell", "Scan" }) do click(AuctionHouseFrame, pg) end
  check(MOCK.ns.auctionPanel.lastError == nil, "every page draws (" .. tostring(MOCK.ns.auctionPanel.lastError) .. ")")
  check(table.concat(MOCK.ns.auctionMarketDebugLines(), " "):find("1 won", 1, true), "/codex debug sums the record")
  -- sales of auctions posted elsewhere (Auctionator, Blizzard's Sell tab), and sales while offline:
  -- the listing joins the record from your auctions list, the price comes from the mail's invoice
  do
    MOCK.auctions = { { id = 2589, name = "Linen Cloth", count = 20, buyout = 2000, mine = true } }
    T.queryOwned()
    MOCK.advance(1)
    local posts = 0
    for _, e in ipairs(T.notes().log) do if e.k == "post" and e.name == "Linen Cloth" then posts = posts + 1 end end
    check(posts == 1, "a listing posted outside the Codex joins the record (" .. posts .. ")")
    T.queryOwned()
    MOCK.advance(1)
    posts = 0
    for _, e in ipairs(T.notes().log) do if e.k == "post" and e.name == "Linen Cloth" then posts = posts + 1 end end
    check(posts == 1, "only once")
    local before = M.record().income
    MOCK.event("CHAT_MSG_SYSTEM", "A buyer has been found for your auction of Linen Cloth.")
    MOCK.inbox = { { sender = "Stormwind Auction House", subject = "Auction successful: Linen Cloth", money = 1900,
      invoice = { type = "seller", item = "Linen Cloth", buyer = "Bo", bid = 2000, buyout = 2000, deposit = 60, cut = 100, count = 20 } } }
    MOCK.event("MAIL_SHOW")
    MOCK.event("MAIL_INBOX_UPDATE")
    MOCK.advance(1)
    local rec = M.record()
    check(rec.income - before == 1900 and (rec.pending or 0) == 0, "the chat's sale takes its price from the mail (" .. (rec.income - before) .. ")")
    MOCK.event("MAIL_INBOX_UPDATE")
    MOCK.advance(1)
    check(M.record().income - before == 1900, "the same mail counts once")
    -- sold while you were offline: no chat line, only the mail
    MOCK.inbox[2] = { sender = "Stormwind Auction House", subject = "Auction successful: Wool Cloth", money = 950,
      invoice = { type = "seller", item = "Wool Cloth", buyer = "Cy", bid = 1000, buyout = 1000, deposit = 20, cut = 50, count = 5 } }
    MOCK.event("MAIL_INBOX_UPDATE")
    MOCK.advance(1)
    check(M.record().income - before == 1900 + 950, "a sale made while offline counts from its mail")
    MOCK.inbox = {}
    MOCK.event("MAIL_INBOX_UPDATE")
    MOCK.advance(1)
    check(M.record().income - before == 2850, "taking the mail changes nothing")
    -- a half-loaded inbox when the mailbox opens never makes a sale still in the box count again
    local sale = { sender = "Stormwind Auction House", subject = "Auction successful: Copper Ore", money = 475,
      invoice = { type = "seller", item = "Copper Ore", buyer = "Di", bid = 500, buyout = 500, deposit = 10, cut = 25, count = 5 } }
    MOCK.inbox = { sale }
    MOCK.event("MAIL_INBOX_UPDATE")
    MOCK.advance(1)
    local once = M.record().income
    MOCK.event("MAIL_CLOSED")
    MOCK.inbox = {}
    MOCK.event("MAIL_SHOW")
    MOCK.advance(1)
    MOCK.inbox = { sale }
    MOCK.event("MAIL_INBOX_UPDATE")
    MOCK.advance(1)
    check(M.record().income == once, "a sale left in the mailbox counts once across visits (" .. (M.record().income - once) .. ")")
    MOCK.event("MAIL_CLOSED")
    -- the log keeps its newest entries, but trimming them never changes the record
    local r0 = M.record()
    local net0, wins0, income0 = r0.net, r0.wins, r0.income
    for i = 1, T.LOG_SIZE + 20 do T.logTrade("post", 2589, "Linen Cloth", 1, 100, 1) end
    local r1 = M.record()
    check(#T.notes().log == T.LOG_SIZE and r1.net == net0 and r1.wins == wins0 and r1.income == income0 and r1.carried > 0,
      "trimmed log entries keep their money (net " .. r1.net .. " was " .. net0 .. ", wins " .. r1.wins .. ")")
    click(AuctionHouseFrame, "Market")
    click(panel, "Your trades")
    click(panel, "Reset record")
    click(panel, "Reset record")
    check(M.record().net == 0 and M.record().wins == 0 and #T.notes().log == 0, "Reset record starts the record over")
  end
  -- Live DB + Ticker sync: sniper/search readings immediately update A.price(id).trend and A.history(id)
  -- even when today's full-scan median existed, filter grey trash, and rank fresh items ahead of stale +9900% spikes.
  do
    local A = MOCK.ns.auction
    local dNow = math.floor(MOCK.time / 86400)
    MOCK.lootItems[99950] = { name = "A Pretty Rock", quality = 0, sell = 1 }
    A.store().items[99950] = {
      name = "A Pretty Rock", low = 8500, n = 1, at = MOCK.time - 1800,
      days = { [dNow - 1] = { low = 100, med = 100 }, [dNow] = { low = 8500, med = 8500 } },
    }
    A.store().items[99951] = {
      name = "Neophyte's Robe", low = 10000, n = 1, at = MOCK.time - 1800,
      days = { [dNow - 1] = { low = 100, med = 100 }, [dNow] = { low = 10000, med = 10000 } },
    }
    -- Linen Cloth (2589) had days[dNow].med = 150 (+50% vs 100); sniper/search finds a live 180c listing (no med passed)
    local prevLive = select(1, A.liveStats())
    A.record(2589, "Linen Cloth", 180, 25)
    local pAfter = A.price(2589)
    local hAfter = A.history(2589)
    check(pAfter.trend == 80 and hAfter[#hAfter].med == 180 and select(1, A.liveStats()) > prevLive,
      "live sniper/search updates immediately update trend and today's chart point (" .. tostring(pAfter.trend) .. ")")
    local tk = M.ticker(8)
    local hasGrey, hasVanity = false, false
    for _, r in ipairs(tk) do
      if r.id == 99950 then hasGrey = true end
      if r.id == 99951 then hasVanity = true end
    end
    check(not hasGrey and not hasVanity and tk[1] and tk[1].id == 2589,
      "the live ticker excludes grey trash and vanity spikes, placing freshly scanned movers at #1")
    MOCK.ns.auctionPanel.refresh()
    check(questText(panel, "from searches"), "the header says how many prices came from searches")
  end
  MOCK.closeAuction()
end

-- Without saved data the tab says it counts from login.
function S.statsTabLost()
  slash("")
  click(win(), "Stats")
  check(questText(win(), "Counting since you logged in"), "without saved data the tab says what it counts")
  check(not findButton(win(), function(l) return l == "This character" end), "no switch without saved data")
end

-- Vendor with a server round trip (money and bought items arrive later): the repair waits for the
-- junk money, and a second click on Buy doesn't buy the list again.
function S.vendorServer()
  for _, section in ipairs(LevelingCodexQuests.ALLIANCE.sections) do
    if section.id == "northshire" then
      table.insert(section.steps, 2, { type = "buy", item = 3713, count = 3, name = "Soothing Spices",
        text = "Buy 3 Soothing Spices.", map = 1429, x = 48, y = 43 })
    end
  end
  S.login()
  MOCK.serverDelay = 0.3
  MOCK.money = 150
  MOCK.bagItems = { { name = "Broken Fang", id = 3300, quality = 0, level = 1, sell = 100 } }
  MOCK.openMerchant({ items = {}, canRepair = true, repairCost = 210 })
  MOCK.advance(2)
  check(MOCK.repaired == 210 and not chatHas("Not enough money to repair"),
    "the repair waits for the junk money to arrive")
  MOCK.closeMerchant()
  MOCK.money, MOCK.bagItems = 1000, {}
  MOCK.openMerchant({ items = { { id = 3713, name = "Soothing Spices", price = 50 } } })
  MOCK.advance(0.5)
  local card = _G.LevelingCodexShopCard
  card.buy:Click()
  card.buy:Click()
  MOCK.advance(1)
  check(#MOCK.bought == 1, "a second click before the items arrive buys nothing more (" .. #MOCK.bought .. " buys)")
  check(not card:IsShown(), "the card hides once the items are in your bags")
end

-- Vendor: a purchase the game refuses (full bags) is never called bought; one that arrives late is.
function S.vendorBuyFails()
  for _, section in ipairs(LevelingCodexQuests.ALLIANCE.sections) do
    if section.id == "northshire" then
      table.insert(section.steps, 2, { type = "buy", item = 3713, count = 3, name = "Soothing Spices",
        text = "Buy 3 Soothing Spices.", map = 1429, x = 48, y = 43 })
    end
  end
  S.login()
  MOCK.serverDelay, MOCK.money, MOCK.buyFails = 0.3, 1000, true
  MOCK.openMerchant({ items = { { id = 3713, name = "Soothing Spices", price = 50 } } })
  MOCK.advance(0.5)
  local card = _G.LevelingCodexShopCard
  card.buy:Click()
  MOCK.advance(0.5)
  check(not chatHas("Bought"), "nothing is called bought before it arrives")
  MOCK.advance(5)
  check(not chatHas("Bought") and chatHas("Couldn't buy 3 Soothing Spices"), "a purchase that never arrives says so")
  check(card:IsShown() and findButton(card, function(l) return l == "Buy for 1s 50c" end), "and the card offers Buy again")
  MOCK.buyFails = nil
  card.buy:Click()
  check(not chatHas("Bought"), "the items are on their way")
  MOCK.advance(1)
  check(chatHas("Bought 3 Soothing Spices for 1s 50c%."), "once they're in your bags, chat says what it bought")
end

-- Vendor with a controller: the shopping card never takes the controller from the vendor window.
function S.vendorPad()
  for _, section in ipairs(LevelingCodexQuests.ALLIANCE.sections) do
    if section.id == "northshire" then
      table.insert(section.steps, 2, { type = "buy", item = 3713, count = 3, name = "Soothing Spices",
        text = "Buy 3 Soothing Spices.", map = 1429, x = 48, y = 43 })
    end
  end
  MOCK.gamepad, MOCK.gamepadUI = true, true
  S.login()
  MOCK.money = 1000
  MOCK.openMerchant({ items = { { id = 3713, name = "Soothing Spices", price = 50 } } })
  MOCK.advance(1)
  local card = _G.LevelingCodexShopCard
  check(card and card:IsShown(), "the card shows with a controller too")
  check(GamepadMode.FrameControlsManager:GetActiveFrame() ~= card, "the card doesn't take the controller's focus")
  check(not (LevelingCodexPadFocus and LevelingCodexPadFocus:IsShown()), "and gets no highlight of its own")
  check(#MOCK.bought == 0, "nothing is bought")
end

-- Vendor: a quest in your log that needs a vendor item, next to the step that buys it, counts once.
function S.vendorShoppingQuest()
  routeAt("Human", 35, 1445, 66.4, 51.5, { { questID = 1218, title = "Soothing Spices",
    objectives = { { text = "Soothing Spices: 0/3", finished = false } } } })
  MOCK.money = 1000
  MOCK.openMerchant({ items = { { id = 3713, name = "Soothing Spices", price = 50 } } })
  MOCK.advance(0.5)
  local card = _G.LevelingCodexShopCard
  check(card and card:IsShown() and questText(card, "3 x Soothing Spices"), "Theramore: the card lists Jarl's spices")
  check(not questText(card, "6 x Soothing Spices"), "the buy step and the quest don't add up")
  check(questText(card, "Swamp Eye"), "it says who they're for")
end

-- A trainer's real skill requirements that differ from the guide show in /codex debug.
function S.trainerReqs()
  if not D() or MOCK.minimal then return end
  MOCK.trainer = { { "Rough Bronze Leggings", "Blacksmithing", 80 }, { "Runed Copper Belt", "Blacksmithing", 80 },
                   { "Copper Bracers", "Blacksmithing", 1 }, { "Smelt Silver", "Mining", 70 } }
  MOCK.event("TRAINER_SHOW")
  MOCK.chat = {}
  slash("debug")
  check(chatHas("trainer: Rough Bronze Leggings needs 80 %(guide says 95%)"), "difference reported")
  check(chatHas("trainer: Smelt Silver needs 70 %(guide says 75%)"), "smelt difference reported")
  check(not chatHas("Runed Copper Belt needs"), "matching values not reported")
  check(not chatHas("Copper Bracers"), "recipes off the route not reported")
end

-- The game sends TRADE_SKILL_SHOW before its window is on screen: the card still comes.
function S.craftEventFirst()
  if not craftReady() then return end
  closeCraft()
  check(not (LevelingCodexCraftHint and LevelingCodexCraftHint:IsShown()), "starts with the window closed")
  MOCK.event("TRADE_SKILL_SHOW")
  MOCK.advance(0.4)
  TradeSkillFrame:Show()
  MOCK.advance(0.6)
  check(LevelingCodexCraftHint and LevelingCodexCraftHint:IsShown(), "card when the window shows after the event")
  closeCraft()
end

-- A recipe you know but the window's filter or a closed heading hides; one you don't know shows its alternative.
function S.craftFiltered()
  if not craftReady() then return end
  table.remove(MOCK.trade.recipes, 4); MOCK.trade.layout()
  MOCK.knownSpells[2668] = true
  openCraft()
  check(MOCK.textUnder(LevelingCodexCraftHint):find("Recipe hidden"), "known but filtered")
  closeCraft()
  MOCK.knownSpells[2668] = nil
  openCraft()
  local text = MOCK.textUnder(LevelingCodexCraftHint)
  check(text:find("Recipe not learned") and text:find("Alternative: Runed Copper Belt"), "not learned shows the alternative")
  local hint, knownSpell = LevelingCodexCraftHint, IsPlayerSpell
  local expanded = hint:GetHeight()
  IsPlayerSpell = nil
  MOCK.advance(0.6)
  text = MOCK.textUnder(hint)
  check(text:find("Recipe unavailable") and not text:find("Recipe not learned"), "unknown recipe knowledge is shown as unavailable")
  IsPlayerSpell = knownSpell
  table.insert(MOCK.trade.recipes, { "Rough Bronze Leggings", "optimal", 0 })
  MOCK.trade.layout(); MOCK.advance(0.6)
  text = MOCK.textUnder(hint)
  check(text:find("Missing materials") and not text:find("Alternative:") and hint:GetHeight() < expanded,
    "a visible recipe without materials has a shorter hint and no stale alternative")
  closeCraft()
  MOCK.trade.recipes[#MOCK.trade.recipes][3] = 4
  MOCK.trade.layout()
end

-- Classic calls that exist but return nothing (compatibility stubs): C_TradeSkillUI is read instead.
function S.craftClassicStubs()
  if not craftReady() then return end
  local count = GetNumTradeSkills
  S.retailAPI()
  GetNumTradeSkills = function() return 0 end
  openCraft()
  check(MOCK.textUnder(LevelingCodexCraftHint):find("Materials for 4 crafts"), "recipe read through C_TradeSkillUI")
  closeCraft()
  GetNumTradeSkills = count
  C_TradeSkillUI = nil
end

-- The recipe is in the list but scrolled out of view: the row search slows down (it walks the
-- whole window), yet a row scrolled into view is outlined within about 2 s.
function S.craftRowBackoff()
  if not craftReady() then return end
  for i = 1, 10 do table.insert(MOCK.trade.recipes, 1, { "Filler " .. i, "trivial", 0 }) end
  MOCK.trade.offset = 0
  MOCK.trade.layout()
  local searches, walk = 0, TradeSkillFrame.GetChildren
  TradeSkillFrame.GetChildren = function(self) searches = searches + 1; return walk(self) end
  openCraft()
  searches = 0
  MOCK.advance(20)
  check(searches <= 14, "row searched " .. searches .. " times in 20 s while scrolled out of view")
  check(not LevelingCodexCraftTrace:IsShown(), "no outline while out of view")
  local at
  for i, r in ipairs(MOCK.trade.recipes) do if r[1] == "Rough Bronze Leggings" then at = i end end
  MOCK.trade.offset = at - 3; MOCK.trade.layout() -- the player scrolls to it
  MOCK.advance(2.3)
  check(LevelingCodexCraftTrace:IsShown(), "outlined within about 2 s of scrolling into view")
  TradeSkillFrame.GetChildren = nil
  closeCraft()
  for _ = 1, 10 do table.remove(MOCK.trade.recipes, 1) end
  MOCK.trade.offset = 0
  MOCK.trade.layout()
end

-- Reported in game: with the crafting window near the top of the screen the card went below it,
-- over the controller hint bar the game hangs under the window. Bars touching the window's edge
-- count as part of the window.
function S.craftHintClearsBar()
  if not craftReady() or not EnumerateFrames then return end
  TradeSkillFrame._top, TradeSkillFrame._bottom = 1075, 560
  local bar = CreateFrame("Frame", nil, UIParent); bar:SetSize(600, 62)
  bar._top, bar._bottom = 562, 500
  openCraft()
  local h = LevelingCodexCraftHint
  local _, rel, _, _, y = h:GetPoint(1)
  check(h.where == "below" and rel == TradeSkillFrame and y and y <= -66,
    "card below the bar under the window (" .. tostring(h.where) .. ", offset " .. tostring(y) .. ")")
  closeCraft()
  bar:Hide()
  TradeSkillFrame._top, TradeSkillFrame._bottom = nil, nil
end

-- Tailoring at 150 (Earthen Vest takes 3 Bolts of Silk Cloth): with only the cloth, the bolt is
-- outlined first; with bolts, the step's recipe again.
local function tailorWindow(fillers)
  local saved = { MOCK.trade.line, MOCK.trade.rank, MOCK.trade.max, MOCK.trade.recipes, MOCK.trade.offset, MOCK.trade.selected }
  MOCK.setSkill("Tailoring", 150, 225)
  MOCK.trade.line, MOCK.trade.rank, MOCK.trade.max, MOCK.trade.offset, MOCK.trade.selected = "Tailoring", 150, 225, 0, 0
  MOCK.trade.recipes = { { "Bolt of Silk Cloth", "trivial", 11 }, { "Crimson Silk Vest", "optimal", 0 }, { "Earthen Vest", "medium", 0 } }
  for i = 1, fillers or 0 do table.insert(MOCK.trade.recipes, 1, { "Filler " .. i, "trivial", 0 }) end
  MOCK.bags = { ["Silk Cloth"] = 46 }
  MOCK.trade.layout()
  return function()
    MOCK.trade.line, MOCK.trade.rank, MOCK.trade.max, MOCK.trade.recipes, MOCK.trade.offset, MOCK.trade.selected = unpack(saved)
    MOCK.bags = {}
    MOCK.trade.layout()
  end
end

function S.craftTailoring()
  if not craftReady() then return end
  local restore = tailorWindow()
  openCraft()
  local text = MOCK.textUnder(LevelingCodexCraftHint)
  check(text:find("46 Silk Cloth in your bags can make 11 Bolts of Silk Cloth.", 1, true), "bolts first with only the cloth")
  local _, rel = LevelingCodexCraftTrace:GetPoint(1)
  check(LevelingCodexCraftTrace:IsShown() and rel == TradeSkillSkill1, "the bolt row is outlined (grey, but still the one to make)")
  MOCK.bags["Bolt of Silk Cloth"] = 11; MOCK.advance(1)
  text = MOCK.textUnder(LevelingCodexCraftHint)
  _, rel = LevelingCodexCraftTrace:GetPoint(1)
  check(text:find("Earthen Vest") and not text:find("first"), "with bolts: the step's recipe")
  check(LevelingCodexCraftTrace:IsShown() and rel == TradeSkillSkill3, "Earthen Vest outlined")
  MOCK.bags = {}; MOCK.advance(1)
  text = MOCK.textUnder(LevelingCodexCraftHint)
  check(text:find("Earthen Vest") and not text:find("first"), "no bolts, no cloth: the step's recipe")
  MOCK.bags = { ["Silk Cloth"] = 46 }
  local vest = table.remove(MOCK.trade.recipes, 3); MOCK.trade.layout(); MOCK.advance(1)
  text = MOCK.textUnder(LevelingCodexCraftHint)
  check(text:find("Earthen Vest") and text:find("Recipe not learned") and not text:find("first"),
    "the step's recipe not learned: say so, not bolts first")
  table.insert(MOCK.trade.recipes, vest)
  table.remove(MOCK.trade.recipes, 1); MOCK.trade.layout(); MOCK.advance(1)
  text = MOCK.textUnder(LevelingCodexCraftHint)
  check(text:find("Earthen Vest") and not text:find("first"), "bolt recipe not in the list: the step's recipe")
  closeCraft()
  restore()
end

-- Enchanting: a missing rod is outlined first (a better rod counts, a grey rod is still needed), then
-- Dust to Motes when you have the dust but no Motes.
local function enchantWindow(skill, max, recipes, bags)
  MOCK.setSkill("Enchanting", skill, max)
  MOCK.trade.line, MOCK.trade.rank, MOCK.trade.max, MOCK.trade.offset, MOCK.trade.selected = "Enchanting", skill, max, 0, 0
  MOCK.trade.recipes = recipes
  MOCK.bags = bags
  MOCK.trade.layout()
  MOCK.advance(1)
end

function S.craftEnchanting()
  if not craftReady() then return end
  local saved = { MOCK.trade.line, MOCK.trade.rank, MOCK.trade.max, MOCK.trade.recipes, MOCK.trade.offset, MOCK.trade.selected }
  enchantWindow(150, 225, { { "Runed Silver Rod", "easy", 0 }, { "Enchant Bracer - Lesser Stamina", "optimal", 0 },
    { "Dust to Motes", "trivial", 3 } }, {})
  openCraft()
  local text = MOCK.textUnder(LevelingCodexCraftHint)
  check(text:find("Make this rod first for Enchant Bracer - Lesser Stamina.", 1, true), "rod first")
  local _, rel = LevelingCodexCraftTrace:GetPoint(1)
  check(LevelingCodexCraftTrace:IsShown() and rel == TradeSkillSkill1, "the rod row is outlined")
  MOCK.bags["Runed Truesilver Rod"] = 1; MOCK.advance(1)
  text = MOCK.textUnder(LevelingCodexCraftHint)
  _, rel = LevelingCodexCraftTrace:GetPoint(1)
  check(text:find("Enchant Bracer %- Lesser Stamina") and not text:find("first"), "a better rod counts: the step's recipe")
  check(LevelingCodexCraftTrace:IsShown() and rel == TradeSkillSkill2, "the bracer row is outlined")
  MOCK.bags = {}
  table.remove(MOCK.trade.recipes, 2); MOCK.trade.layout(); MOCK.advance(1)
  text = MOCK.textUnder(LevelingCodexCraftHint)
  check(text:find("Recipe not learned") and not text:find("first"), "the step's recipe missing: not learned, not the rod")
  enchantWindow(270, 300, { { "Runed Truesilver Rod", "trivial", 0 }, { "Enchant Shield - Greater Stamina", "optimal", 0 } }, {})
  text = MOCK.textUnder(LevelingCodexCraftHint)
  check(text:find("Make this rod first for Enchant Shield - Greater Stamina.", 1, true) and
    not text:find("No skill points"), "a grey rod still needed")
  check(LevelingCodexCraftTrace:IsShown(), "the grey rod is outlined")
  enchantWindow(1, 75, { { "Runed Copper Rod", "optimal", 0 }, { "Dust to Motes", "optimal", 5 } }, { ["Strange Dust"] = 5 })
  text = MOCK.textUnder(LevelingCodexCraftHint)
  check(text:find("Runed Copper Rod") and not text:find("Make this first"), "skill 1: the rod, not Motes (Dust to Motes needs the rod)")
  enchantWindow(12, 75, { { "Dust to Motes", "trivial", 5 }, { "Enchant Bracer - Inferior Stamina", "optimal", 0 } },
    { ["Runed Copper Rod"] = 1, ["Strange Dust"] = 5 })
  text = MOCK.textUnder(LevelingCodexCraftHint)
  check(text:find("5 Strange Dust in your bags can make 15 Motes of Magic.", 1, true), "Motes first: 3 per dust")
  closeCraft()
  MOCK.trade.line, MOCK.trade.rank, MOCK.trade.max, MOCK.trade.recipes, MOCK.trade.offset, MOCK.trade.selected = unpack(saved)
  MOCK.bags = {}
  MOCK.trade.layout()
end

-- The crafting window closed by its own close button (no event yet): the guide goes at once.
function S.craftOnHide()
  if not craftReady() then return end
  openCraft()
  check(LevelingCodexCraftHint:IsShown(), "card up")
  TradeSkillFrame:Hide()
  check(not LevelingCodexCraftHint:IsShown() and not LevelingCodexCraftTrace:IsShown(), "card and outline hide with the window")
  MOCK.event("TRADE_SKILL_CLOSE"); MOCK.advance(0.6)
end

-- Smelting at 66 (Bronze beats green Tin), 100 (Silver is yellow: a chance, not a count) and 145 (nothing gives points).
function S.craftSmeltingCases()
  if not craftReady() then return end
  local saved = { MOCK.trade.line, MOCK.trade.rank, MOCK.trade.max, MOCK.trade.recipes, MOCK.trade.offset }
  local function at(rank, recipes)
    MOCK.setSkill("Mining", rank, 225)
    MOCK.trade.line, MOCK.trade.rank, MOCK.trade.max, MOCK.trade.offset = "Mining", rank, 225, 0
    MOCK.trade.recipes = recipes
    MOCK.trade.layout()
    openCraft()
    local text = MOCK.textUnder(LevelingCodexCraftHint)
    closeCraft()
    return text
  end
  local t = at(66, { { "Smelt Copper", "trivial", 9 }, { "Smelt Tin", "easy", 2 }, { "Smelt Bronze", "medium", 1 } })
  check(t:find("Smelt Bronze") and not t:find("Smelt Tin"), "66: Smelt Bronze, the better chance")
  t = at(100, { { "Smelt Copper", "trivial", 9 }, { "Smelt Tin", "trivial", 2 }, { "Smelt Bronze", "easy", 1 },
                { "Smelt Silver", "medium", 3 } })
  check(t:find("Smelt Silver") and t:find("chance of a point") and not t:find("crafts to skill", 1, true), "100: a chance, not a count")
  t = at(145, { { "Smelt Copper", "trivial", 9 }, { "Smelt Bronze", "trivial", 1 }, { "Smelt Silver", "trivial", 3 },
                { "Smelt Iron", "trivial", 5 } })
  check(t:find("no skill points at 145") and t:find("Smelt Gold") and t:find("155"), "145: mine instead, Gold from 155")
  t = at(184, { { "Smelt Gold", "easy", 3 } })
  check(t:find("Smelt Gold") and t:find("chance of a point"), "184: Gold still gives points")
  t = at(185, { { "Smelt Gold", "trivial", 3 } })
  check(t:find("no skill points at 185"), "185: Gold is grey, mine instead")
  MOCK.trade.line, MOCK.trade.rank, MOCK.trade.max, MOCK.trade.recipes, MOCK.trade.offset = unpack(saved)
  MOCK.trade.layout()
end

-- A new character's intro cinematic (or Alt+Z) hides UIParent: the step window comes back with it.
-- Only the player's own Hide keeps it closed.
function S.questUiHidden()
  MOCK.faction, MOCK.race, MOCK.level, MOCK.questMap, MOCK.questX, MOCK.questY = "Horde", "Scourge", 1, 1420, 30.0, 71.8
  S.login()
  local frame = questViewer()
  check(questText(frame, "Rude Awakening"), "a fresh Undead starts at Rude Awakening")
  UIParent:Hide()
  check(not frame:IsVisible(), "hidden with the UI")
  UIParent:Show()
  MOCK.event("QUEST_LOG_UPDATE")
  MOCK.advance(1)
  check(frame:IsShown() and frame:IsVisible(), "back when the UI comes back")
  click(frame, "Hide")
  UIParent:Hide()
  UIParent:Show()
  MOCK.event("QUEST_LOG_UPDATE")
  check(not frame:IsShown(), "a window the player hid stays hidden")
  MOCK.faction = nil
end

-- A fresh character whose client lists flight points as known: guides it hasn't started show no %.
function S.questFreshProgress()
  MOCK.faction, MOCK.race, MOCK.level, MOCK.questMap, MOCK.questX, MOCK.questY = "Horde", "Scourge", 1, 1420, 30.0, 71.8
  LevelingCodexCharDB = { questFlights = { ["Crossroads, The Barrens"] = true, ["Ratchet, The Barrens"] = true,
    ["The Sepulcher, Silverpine Forest"] = true, ["Undercity, Tirisfal"] = true, ["Orgrimmar, Durotar"] = true } }
  S.login()
  MOCK.questLog = { { questID = 363 } }
  MOCK.event("QUEST_ACCEPTED", 1, 363)
  MOCK.event("QUEST_LOG_UPDATE")
  slash("quests")
  for _, name in ipairs({ "The Crossroads", "Silverpine Forest", "Northern Barrens" }) do
    check(guideButton(name), "the guide list has " .. name)
  end
  local function tagged(root)
    for _, r in ipairs({ root:GetRegions() }) do
      if r:IsShown() and type(r._text) == "string" and r._text:find("^Later %d+%%") then return r._text end
    end
    for _, c in ipairs({ root:GetChildren() }) do
      local hit = c:IsShown() and tagged(c)
      if hit then return hit end
    end
  end
  local tag = tagged(win())
  check(not tag, "no guide you haven't started shows a percentage: " .. tostring(tag))
  MOCK.faction = nil
end

----------------------------------------------------------------------------
-- external UI (MOCK.makeexternal UI): its skin API themes the Codex. Its pieces must only go on the
-- backing frames the Codex makes for them: external UI fades every texture of a frame it skinned again
-- whenever some Blizzard windows open (the talent window among them, under the talent card).
----------------------------------------------------------------------------

local function eachFrame(root, fn)
  fn(root)
  for _, c in ipairs({ root:GetChildren() }) do eachFrame(c, fn) end
end

local function euiCalled(kind, frame)
  for _, c in ipairs(MOCK.eui.calls) do
    if c[1] == kind and (frame == nil or c[2] == frame) then return true end
  end
  return false
end

-- Every frame external UI keeps for its re-fade is a backing frame (codexSkin) holding only its textures.
local function euiOnlyOnBacking()
  for frame, kind in pairs(MOCK.eui.skinned) do
    if MOCK.eui.restrip[frame] then
      check(frame.codexSkin, "external UI's " .. kind .. " went on a Codex frame (" .. tostring(frame:GetName()) .. ")", 2)
      for _, r in ipairs({ frame:GetRegions() }) do
        check(MOCK.eui.own[r] or not r:IsObjectType("Texture"), "a Codex texture on an external UI backing frame", 2)
      end
    end
  end
end

-- external UI's re-fade leaves every Codex texture under these frames as it was.
local function survivesRestrip(roots, what)
  local before, n = {}, 0
  for _, root in ipairs(roots) do
    eachFrame(root, function(f)
      for _, r in ipairs({ f:GetRegions() }) do
        if r:IsObjectType("Texture") and not MOCK.eui.own[r] then before[r] = r:GetAlpha(); n = n + 1 end
      end
    end)
  end
  check(n > 0, what .. " has textures to check", 2)
  MOCK.euiRestrip()
  for r, a in pairs(before) do check(r:GetAlpha() == a, "external UI's re-fade hid a texture of " .. what, 2) end
end

local function usesFont(root, path)
  local hit
  eachFrame(root, function(f)
    for _, r in ipairs({ f:GetRegions() }) do
      if r:IsShown() and r._font == path and r._text and r._text ~= "" then hit = true end
    end
  end)
  return hit
end

local MORPHEUS = "Fonts\\MORPHEUS.TTF"

-- Installed and on: the theme at login, external UI's shell, close button and font, nothing on content.
function S.euiSkin()
  local E = MOCK.eui
  check(E and E.fired.LevelingCodex, "the Codex registered its skin with external UI and it ran")
  check(#E.registry == 1, "registered once (" .. #E.registry .. ")")
  if not D() then return end
  openAt(30, "This Level")
  local f = win()
  check(f.euiSkin and E.skinned[f.euiSkin] == "Shell", "the window's backing frame has external UI's window shell")
  check(f._backdrop == nil, "no Blizzard dialog border under the external UI shell")
  check(euiCalled("CloseButton"), "the close button is external UI's")
  check(euiCalled("PageButton"), "the level arrows are external UI's")
  check(usesFont(f, E.font), "the window's text is in the external UI font")
  check(not usesFont(f, MORPHEUS), "no Morpheus headings in the external UI theme")
  for _, tab in ipairs({ "Talents", "Trainer", "Macros", "Tips", "Professions", "Quests", "Stats", "Settings" }) do
    click(win(), tab)
    check(not usesFont(win(), MORPHEUS), "no Morpheus on " .. tab)
  end
  click(win(), "This Level")
  euiOnlyOnBacking()
  survivesRestrip({ win() }, "the Codex window")
  local v = questViewer()
  check(v.euiSkin and E.skinned[v.euiSkin] == "Panel", "the step window's backing frame has external UI's panel")
  check(v._backdrop == nil, "no Blizzard dialog border on the step window")
  check(not usesFont(v, MORPHEUS), "no Morpheus on the step window")
  survivesRestrip({ v }, "the step window")
  euiOnlyOnBacking()
  win():Hide()
end

-- The trainer, talent, crafting and vendor cards: an external UI panel behind them, their icons kept.
function S.euiCards()
  local seen = 0
  for _, name in ipairs({ "LevelingCodexTrainerHint", "LevelingCodexTalentHint", "LevelingCodexCraftHint", "LevelingCodexShopCard" }) do
    local card = _G[name]
    if card then
      seen = seen + 1
      check(card.euiSkin and MOCK.eui.skinned[card.euiSkin] == "Panel", name .. " has an external UI panel behind it")
      check(card._backdrop == nil, name .. " has no Blizzard tooltip border")
      check(not usesFont(card, MORPHEUS), name .. " has no Morpheus heading")
      survivesRestrip({ card }, name)
    end
  end
  check(seen > 0 or MOCK.minimal, "a card to check")
  euiOnlyOnBacking()
end

-- Settings: the external UI theme sits beside the other two and a choice made with it on is kept apart.
function S.euiThemePick()
  if not D() then return end
  openAt(30, "Settings")
  click(win(), "General")
  check(findButton(win(), function(l) return l == "External skin" end), "Settings offers the external UI theme")
  local before = LevelingCodexDB.theme
  click(win(), "Forever (teal)")
  check(LevelingCodexDB.euiTheme == "forever", "the choice made with external UI on is saved apart")
  check(LevelingCodexDB.theme == before, "the theme without external UI is untouched")
  check(win():IsShown() and not (win().euiSkin and win().euiSkin:IsShown()), "the window rebuilt without the external UI shell")
  check(not MOCK.minimal == (win()._backdrop ~= nil), "Forever teal draws its own border again")
  local v = _G.LevelingCodexQuestViewer
  if v and v:IsShown() then check(not (v.euiSkin and v.euiSkin:IsShown()), "the step window drops the external UI panel") end
  click(win(), "Settings")
  click(win(), "General")
  click(win(), "External skin")
  check(LevelingCodexDB.euiTheme == "ellesmere", "external UI chosen again")
  check(win().euiSkin and win().euiSkin:IsShown(), "the external UI shell is back")
  if v and v:IsShown() then check(v.euiSkin and v.euiSkin:IsShown(), "the step window's panel is back") end
  euiOnlyOnBacking()
  win():Hide()
end

-- A new accent colour in external UI repaints the Codex and never opens a closed window. A colour
-- picker sends a change for every step of a drag: the Codex repaints once, after the last.
function S.euiAccent()
  if not D() then return end
  if win() then win():Hide() end
  MOCK.euiLooks({ 1, 0.5, 0 })
  MOCK.advance(0.5)
  check(not (win() and win():IsShown()), "an accent change leaves the window closed")
  openAt(30, "Settings")
  click(win(), "General")
  local accent = MOCK.ns.C.accent
  check(accent[1] == 1 and accent[2] == 0.5 and accent[3] == 0, "the Codex follows external UI's new accent")
  local function shells()
    local n = 0
    for _, c in ipairs(MOCK.eui.calls) do if c[1] == "Shell" then n = n + 1 end end
    return n
  end
  local before = shells()
  for i = 1, 8 do MOCK.euiLooks({ 0.2, 0.6, 0.1 * i }); MOCK.advance(0.05) end
  check(shells() == before, "no repaint while the colour is still moving")
  MOCK.advance(0.5)
  check(shells() == before + 1, "one repaint after the last change (" .. (shells() - before) .. ")")
  check(win():IsShown(), "an accent change keeps an open window open")
  check(math.abs(MOCK.ns.C.accent[3] - 0.8) < 1e-9, "and repaints it in the last colour")
  euiOnlyOnBacking()
  win():Hide()
end

function S.euiDebug()
  MOCK.chat = {}
  slash("debug")
  if MOCK.eui and MOCK.eui.off then
    check(chatHas("external UI: installed, skin off"), "debug says external UI's skin is off for the Codex")
  elseif MOCK.eui then
    check(chatHas("external UI: skin on %(api 4, style eui%)"), "debug says the external UI skin is on")
  else
    check(chatHas("external UI: not installed"), "debug says external UI isn't installed")
  end
end

-- external UI installed with its skin for the Codex turned off: nothing changes.
function S.euiOff()
  check(MOCK.eui and not MOCK.eui.fired.LevelingCodex, "the skin callback never ran")
  if not D() then return end
  openAt(30, "Settings")
  check(not findButton(win(), function(l) return l == "External skin" end), "no external UI theme while its skin is off")
  check(not win().euiSkin, "no external UI shell")
  check(not MOCK.minimal == (win()._backdrop ~= nil), "the Codex draws its own border")
  win():Hide()
  S.euiDebug()
end

function S.euiDispatch() MOCK.euiDispatch() end

-- external UI's callback after the Codex started (its PLAYER_LOGIN came second): the theme switches live.
function S.euiLate()
  local v = questViewer()
  check(not v.euiSkin, "Forever teal until external UI's callback runs")
  if D() then openAt(30, "This Level"); win():Hide() end
  MOCK.euiDispatch()
  check(MOCK.eui.fired.LevelingCodex, "the callback ran")
  check(v.euiSkin and v.euiSkin:IsShown(), "the step window takes the external UI panel at once")
  check(not usesFont(v, MORPHEUS), "and its fonts")
  if D() then
    check(not win():IsShown(), "the window stays closed")
    openAt(30, "This Level")
    check(win().euiSkin and win().euiSkin:IsShown(), "the window opens in the external UI theme")
    win():Hide()
  end
  euiOnlyOnBacking()
end

-- Saved settings from before external UI (Codex gold): installing external UI still brings its theme.
function S.euiSkinOn()
  check(MOCK.eui.fired.LevelingCodex, "the callback ran")
  check(MOCK.ns.C.eui == true, "the external UI theme is on")
  local v = questViewer()
  check(v.euiSkin and v.euiSkin:IsShown(), "the step window has the external UI panel")
  if D() then
    openAt(30, "This Level")
    check(win().euiSkin and win().euiSkin:IsShown(), "the window has the external UI shell")
    win():Hide()
  end
  euiOnlyOnBacking()
end

local function lootSetup()
  MOCK.level=30
  MOCK.lootItems[900001]={name="Old Vest",stats={ITEM_MOD_STRENGTH_SHORT=10}}
  MOCK.lootItems[900002]={name="Better Vest",stats={ITEM_MOD_STRENGTH_SHORT=100}}
  MOCK.equipped[5]="item:900001"
  MOCK.skills={{name="Cloth",rank=1,max=1}}
  MOCK.event("PLAYER_LOGIN")
  slash("loot")
  check(win() and win():IsShown() and questText(win(),"Loot"),"Loot tab opens")
end
function S.lootTab()
  lootSetup()
  for _,name in ipairs({"Compare","Tracked","Profiles","Upgrades"}) do click(win(),name) end
  check(questText(win(),"Level 30") and questText(win(),"Scoring profile") and questText(win(),"0 active"),
    "the Loot header shows level context, scoring profile, and active targets")
  MOCK.equipped[5]="item:900002"
  if MOCK.event("PLAYER_EQUIPMENT_CHANGED",5)==0 then MOCK.event("PLAYER_REGEN_ENABLED") end
  MOCK.advance(0.2)
  local canRead=type(GetItemInfo)=="function" or type(C_Item)=="table" and type(C_Item.GetItemInfo)=="function"
  check(questText(win(),canRead and "Better Vest" or "Item 900002"),"paper doll refreshes after equipment changes")
  click(win(),"Browse Ranged / relic")
  local relic=MOCK.class=="PALADIN" or MOCK.class=="SHAMAN" or MOCK.class=="DRUID"
  check(questText(win(),relic and "Relic upgrades" or "Ranged upgrades"),"paper doll chooses the class's ranged or relic category")
end
function S.lootGraphics()
  lootSetup()
  check(questText(win(),"Armor") and questText(win(),"Accessories") and questText(win(),"Weapons"),
    "equipment slots have visible group headings")
  check(questText(win(),"1 / 17") or questText(win(),"Equipment data unavailable"),
    "the portrait panel summarizes how many equipment slots are filled")
  local chestSlot=findButton(win(),function(label) return label=="Browse Chest" end)
  MOCK.fire(chestSlot,"OnEnter")
  local _,link=GameTooltip:GetItem()
  check(GameTooltip:IsOwned(chestSlot) and link=="item:900001",
    "the equipment slot opens the native item tooltip")
  MOCK.fire(chestSlot,"OnLeave")
  local chestIcon,headIcon,model
  local function walk(f)
    for _,b in ipairs({f:GetChildren()}) do
      if b:IsShown() then
        if b:GetObjectType()=="PlayerModel" then model=b end
        if b.tex and b.tipTitle=="Chest" then chestIcon=b.tex end
        if b.tex and b.tipTitle=="Head" then headIcon=b.tex end
        walk(b)
      end
    end
  end
  walk(win())
  check(not model,"Loot uses a static portrait instead of inheriting player animations")
  local canRead=type(GetItemInfo)=="function" or type(C_Item)=="table" and type(C_Item.GetItemInfo)=="function"
  local chestTexture=canRead and 134400 or MOCK.fileID("Interface\\PaperDoll\\UI-PaperDoll-Slot-Chest")
  check(chestIcon and chestIcon:GetTexture()==chestTexture,"native item IDs and unloaded-item slot art reach the renderer intact")
  check(headIcon and headIcon:GetTexture()==MOCK.fileID("Interface\\PaperDoll\\UI-PaperDoll-Slot-Head"),"complete empty-slot texture paths stay intact")
  local darkBackground
  local function checkSurfaces(frame)
    for _,r in ipairs({frame:GetRegions()}) do
      if r:IsShown() then
        check(not (r._path and r._path:find("loot-paper.tga",1,true)),"Loot backgrounds do not depend on the client's paper texture tint")
        local color=r._color
        if r:GetObjectType()=="Texture" and color then
          local _,anchor=r:GetPoint(1)
          local _,opposite=r:GetPoint(2)
          if anchor==frame and opposite==frame and frame:GetWidth()>=500 and frame:GetHeight()>=420 then
            darkBackground=darkBackground or (color[1]<0.22 and color[2]<0.22 and color[3]<0.22 and color[4]==1)
          end
        end
      end
    end
    for _,child in ipairs({frame:GetChildren()}) do if child:IsShown() then checkSurfaces(child) end end
  end
  checkSurfaces(win())
  check(darkBackground,"Loot uses an opaque dark background even in a bright game scene")
end
function S.lootCardViews()
  lootSetup();click(win(),"Compare")
  click(win(),"Equipped")
  local canRead=type(GetItemInfo)=="function" or type(C_Item)=="table" and type(C_Item.GetItemInfo)=="function"
  local chest=findButton(win(),function(label) return label=="Chest: "..(canRead and "Old Vest" or "Item 900001") end)
  check(chest and chest:GetWidth()<400 and chest:GetHeight()>=44,"equipment is browsed in readable item cards")
  click(win(),"Bags")
  check(questText(win(),"No bag equipment") or questText(win(),"Bag items unavailable"),"an empty or unavailable bag view is explained")
  if C_Container and canRead then
    for i=1,7 do
      local id=900010+i;local name="Bag Vest "..i
      MOCK.lootItems[id]={name=name,stats={ITEM_MOD_STRENGTH_SHORT=1}}
      MOCK.bagItems[#MOCK.bagItems+1]={id=id,name=name,class="Armor",quality=2,level=1}
    end
    MOCK.lootItems[900018]={name="Bag Blade",slot="INVTYPE_WEAPONMAINHAND",classID=2,subclassID=0,stats={ITEM_MOD_STRENGTH_SHORT=1}}
    MOCK.bagItems[#MOCK.bagItems+1]={id=900018,name="Bag Blade",class="Weapon",quality=2,level=1}
    MOCK.event("BAG_UPDATE_DELAYED");MOCK.advance(0.2)
    click(win(),"Next items")
    check(findButton(win(),function(label) return label=="Bag: Bag Vest 7" end),"bag cards remain reachable beyond the first page")
    check(findButton(win(),function(label) return label=="Bag: Bag Blade" end)
      and findButton(win(),function(label) return label=="Bag: Bag Vest 7" end),"different kinds of gear can be compared from the same bag view")
    local filter=LevelingCodexLootInventorySearch
    filter:SetText("Blade");filter:GetScript("OnEnterPressed")(filter)
    check(findButton(win(),function(label) return label=="Bag: Bag Blade" end)
      and not findButton(win(),function(label) return label=="Bag: Bag Vest 7" end),"bag filtering finds items and resets paging")
  end
  click(win(),"Scoring settings")
  local protection=findButton(win(),function(label) return label=="Protection" end)
  local arms=findButton(win(),function(label) return label=="Arms" end)
  check(protection and arms and protection:GetWidth()>240 and protection:GetHeight()>=80
    and select(4, arms:GetPoint()) >= select(4, protection:GetPoint()) + protection:GetWidth(),
    "specialization cards use the available workspace without overlapping")
  click(win(),"Arms")
  check(LevelingCodexCharDB.lootProfileKey=="arms","specialization cards apply their selected scoring profile")
  click(win(),"Export profile")
  check(LevelingCodexLootProfileCode and LevelingCodexLootProfileCode:IsShown() and #LevelingCodexLootProfileCode:GetText()>0,"profile sharing remains available")
  click(win(),"Tracked");click(win(),"Browse upgrades")
  check(questText(win(),"Your equipment"),"the empty target page leads directly to equipment browsing")
end
function S.lootDetailCards()
  lootSetup();click(win(),"Compare")
  local edit=LevelingCodexLootItem
  edit:SetText("900002");edit:GetScript("OnEnterPressed")(edit)
  local canRead=type(GetItemInfo)=="function" or type(C_Item)=="table" and type(C_Item.GetItemInfo)=="function"
  click(win(),"Full comparison")
  click(win(),"Upgrades");click(win(),"Browse Chest");click(win(),"Compare")
  check(findButton(win(),function(label) return label=="Back to items" end)
    and questText(win(),canRead and "Better Vest" or "Item 900002"),
    "browsing upgrades preserves the selected comparison and its detail view")
  if canRead then
    check(questText(win(),"Equipped: 10") and questText(win(),"New: 100"),"stat cards show independently known before and after values")
    local strength=findButton(win(),function(label) return label=="Strength comparison" end)
    check(strength and strength:GetWidth()<400,"individual stat comparisons are grouped cards")
    MOCK.fire(strength,"OnEnter")
    check(GameTooltip:IsOwned(strength),"stat comparison details are available on focus or hover")
    MOCK.fire(strength,"OnLeave")
    MOCK.lootItems[900005]={name="Old Sword",slot="INVTYPE_WEAPONMAINHAND",classID=2,subclassID=0,stats={ITEM_MOD_STRENGTH_SHORT=10}}
    MOCK.lootItems[900006]={name="Old Shield",slot="INVTYPE_SHIELD",classID=4,subclassID=6,stats={ITEM_MOD_STRENGTH_SHORT=5}}
    MOCK.lootItems[900007]={name="New Two-hander",slot="INVTYPE_2HWEAPON",classID=2,subclassID=1,stats={ITEM_MOD_STRENGTH_SHORT=20}}
    MOCK.equipped[16],MOCK.equipped[17]="item:900005","item:900006"
    MOCK.event("PLAYER_EQUIPMENT_CHANGED",16);MOCK.advance(0.2)
    edit:SetText("900007");edit:GetScript("OnEnterPressed")(edit)
    check(questText(win(),"Equipped: 15") and questText(win(),"New: 20"),"two-hand comparisons include both replaced items")
    edit:SetText("900002");edit:GetScript("OnEnterPressed")(edit)
    MOCK.lootItems[900004]={name="Unknown Vest",loaded=false}
    MOCK.equipped[5]="item:900004";MOCK.event("PLAYER_EQUIPMENT_CHANGED",5);MOCK.advance(0.2)
  end
  check(questText(win(),"Stat comparison unavailable"),"missing equipment facts never become a zero baseline in a graph")
  edit:SetText("2572");edit:GetScript("OnEnterPressed")(edit)
  click(win(),"Sources")
  check(findButton(win(),function(label) return label=="Source details 1" end),"acquisition details are organized into expandable source cards")
  check(not questText(win(),"Materials:"),"source summaries start compact")
  click(win(),"Source details 1")
  check(questText(win(),"Database reference") or questText(win(),"Client reference"),"source evidence stays visible while browsing")
  check(questText(win(),"Materials:") and questText(win(),"Bolt of Linen Cloth"),"expanding a crafting source reveals its actual materials")
  click(win(),"Source details 1")
  check(not questText(win(),"Materials:"),"source cards can be folded back to their summary")
  click(win(),"Track source 1")
  local target
  for _,t in pairs(LevelingCodexCharDB.lootTargets or {}) do if t.id==2572 and t.sourceID=="craft:2389:2572" then target=t end end
  check(target and questText(win(),"Source tracked"),"source card actions track the selected acquisition route")
end
-- A wrong slot handler, lost filter/page, or an item detail appended below the list
-- would break this player-visible browse/back flow.
function S.lootBrowse()
  lootSetup()
  check(questText(win(),"Your equipment"),"loot starts with the equipment paper doll")
  check(win():GetWidth()>810,"Loot has room for a result list beside the item preview")
  for _,name in ipairs({"Head","Neck","Shoulders","Back","Chest","Wrists","Hands","Waist","Legs","Feet",
    "Ring 1","Ring 2","Trinket 1","Trinket 2","Main hand","Off hand","Ranged / relic"}) do
    check(findButton(win(),function(label) return label=="Browse "..name end),"paper doll slot is clickable: "..name)
  end
  local function clickThroughArtwork(control)
    local _,anchor,_,x,y=control:GetPoint(1)
    for _,child in ipairs({control:GetParent():GetChildren()}) do
      local _,relative,_,cx,cy=child:GetPoint(1)
      if child.tex and child:IsShown() and child:IsMouseEnabled() and relative==anchor
          and cx<x+control:GetWidth() and cx+child:GetWidth()>x
          and cy>y-control:GetHeight() and cy-child:GetHeight()<y then
        check(control:GetFrameLevel()>child:GetFrameLevel(),"the first click on an item icon reaches its row action")
      end
    end
    control:Click()
  end
  local chest=findButton(win(),function(label) return label=="Browse Chest" end)
  local redraws=0
  chest:HookScript("OnHide",function() redraws=redraws+1 end)
  MOCK.leftMouseDown=true
  MOCK.event("PLAYER_REGEN_ENABLED");MOCK.advance(0.3)
  check(redraws==0,"a background refresh does not replace a slot button during a click")
  MOCK.leftMouseDown=false
  clickThroughArtwork(chest)
  check(questText(win(),"Chest upgrades") and questText(win(),"Currently equipped"),"slot opens its results and equipped baseline")
  check(MOCK.scrollOf(win())==0,"the results page opens with its navigation visible")
  local results=0
  for _,control in ipairs(MOCK.buttons(win())) do
    if control.codexLabel and control.codexLabel:find("^Inspect item ") then
      results=results+1
      check(control:GetWidth()>=320,"the results give item names and their acquisition text more room")
    end
  end
  check(results==5,"five items fit on the first results page")
  check(findButton(win(),function(label) return label=="Availability filters" end),"the visible level opens the filters directly")
  check(not findButton(win(),function(label) return label=="Slot Shoulder" or label=="All sources" end),"slot and source lists stay off the results page")
  click(win(),"Change slot")
  local shoulder=findButton(win(),function(label) return label=="Slot Shoulder" end)
  check(shoulder and shoulder:GetWidth()>240 and questText(win(),"Accessories") and questText(win(),"Weapons"),
    "the slot picker groups the slots in full-width columns")
  MOCK.fire(shoulder,"OnEnter")
  check(GameTooltip._lines[1]=="Shoulder","reused slot rows have their own tooltip, not an old equipped item")
  MOCK.fire(shoulder,"OnLeave")
  click(win(),"Back to results")
  click(win(),"Availability filters")
  for _,source in ipairs({"Quest reward","Dungeon drop","Raid drop","Vendor","Crafted","PvP"}) do
    check(findButton(win(),function(label) return label==source end),source.." is visible when filters open")
  end
  local function enabled(source)
    return findButton(win(),function(label) return label==source end).codexOn
  end
  local source=findButton(win(),function(label) return label=="World drop" end)
  check(source.codexOn and enabled("Dungeon drop") and enabled("Reputation"),"sources start enabled")
  clickThroughArtwork(source)
  check(not enabled("World drop") and enabled("Dungeon drop") and enabled("Reputation") and LevelingCodexLootZone:IsShown(),
    "one click excludes a source without altering the others")
  click(win(),"Show results")
  check(questText(win(),"World drop excluded"),"results identify the excluded source")
  click(win(),"Filters")
  click(win(),"Clear sources")
  check(not enabled("Dungeon drop") and not enabled("Reputation"),"clear sources turns off every tile")
  click(win(),"Show results")
  check(questText(win(),"No acquisition sources selected"),"no sources selected has a clear empty state")
  click(win(),"Choose sources")
  click(win(),"Dungeon drop");click(win(),"Reputation")
  check(enabled("Dungeon drop") and enabled("Reputation") and not enabled("Raid drop"),
    "dungeons and reputation can be enabled together")
  click(win(),"All sources")
  click(win(),"Local / active")
  check(findButton(win(),function(label) return label=="Local / active" end).codexOn,"local ordering is explicitly selectable")
  click(win(),"Best upgrade")
  check(findButton(win(),function(label) return label=="Best upgrade" end).codexOn,"upgrade ordering is explicitly selectable")
  local level=LevelingCodexLootPlanLevel
  level:SetText("60")
  click(win(),"Show results")
  check(questText(win(),"Available by level 60"),"Show results accepts a typed plan level without Enter")
  click(win(),"Filters")
  click(win(),"Use my level")
  check(level:GetText()=="30","the player level can be restored directly")
  click(win(),"Raise loot plan level")
  check(level:GetText()=="31","the level stepper adjusts by one")
  click(win(),"Lower loot plan level")
  check(level:GetText()=="30","the level stepper can return to the original level")
  level:SetText("0")
  click(win(),"Show results")
  check(level:IsShown() and questText(win(),"Enter a level from 1 to 60"),"invalid levels leave the filter controls available")
  click(win(),"Use my level")
  click(win(),"Show results")
  check(not (LevelingCodexLootZone and LevelingCodexLootZone:IsShown()),"filter fields are hidden from results")
  click(win(),"Next loot page")
  check(questText(win(),"Page 2 of"),"results can be paged")
  local row
  for _,candidate in ipairs(MOCK.buttons(win())) do
    if candidate.codexLabel and candidate.codexLabel:find("^Inspect item ") and not candidate.codexOn then
      row=candidate;break
    end
  end
  check(row,"a different result can be selected")
  local label=row.codexLabel
  clickThroughArtwork(row)
  local active=findButton(win(),function(candidate) return candidate==label end)
  check(active and active.codexOn and LevelingCodexLootSearch:IsShown() and questText(win(),"Selected item"),
    "a single click changes the selection while keeping the results visible")
  click(win(),"Full comparison")
  click(win(),"Back to results")
  check(questText(win(),"Page 2 of"),"returning from details retains the result page")
  local search=LevelingCodexLootSearch
  search:SetFocus()
  if MOCK.event("BAG_UPDATE_DELAYED")==0 then MOCK.event("PLAYER_REGEN_ENABLED") end
  MOCK.advance(0.2)
  check(search:HasFocus(),"background equipment updates do not interrupt search typing")
  search:SetText("Red Linen Robe");search:GetScript("OnEnterPressed")(search)
  check(findButton(win(),function(label) return label=="Inspect item 2572" end),"chest browsing includes robes")
  check(questText(win(),"Tailoring: Red Linen Robe"),
    "the preview shows the actual recipe source before opening details")
  local itemRow=findButton(win(),function(label) return label=="Inspect item 2572" end)
  local routeRow=findButton(win(),function(label) return label=="Sources for item 2572" end)
  local _,_,_,itemX=itemRow:GetPoint(1)
  local _,_,_,routeX=routeRow:GetPoint(1)
  check(itemX+itemRow:GetWidth()<=routeX,"the source shortcut has its own hit area beside the item")
  check(questText(win(),"Crafted / Tailoring: Red Linen Robe"),"the source stays readable on the item row")
  click(win(),"Sources for item 2572")
  check(questText(win(),"Tailoring: Red Linen Robe") and questText(win(),"Bolt of Linen Cloth")
    and findButton(win(),function(label) return label=="Track source 1" end),"the result's source link opens the route it advertises")
  click(win(),"Back to results")
  check(LevelingCodexLootSearch:GetText()=="Red Linen Robe","returning from a source preserves the item search")
  click(win(),"Inspect item 2572")
  local _,_,_,_,beforeTrack=search:GetPoint(1)
  click(win(),"Track this item")
  local _,_,_,_,afterTrack=search:GetPoint(1)
  check(beforeTrack==afterTrack and questText(win(),"Target tracked"),"tracking feedback keeps the result controls in place")
  click(win(),"Full comparison");click(win(),"Sources")
  check(questText(win(),"Crafted") and questText(win(),"Track route"),"item details retain the recipe and its track action")
  click(win(),"Back to results")
  search:SetText("no-such-item-123");search:GetScript("OnEnterPressed")(search)
  check(questText(win(),"No matching items"),"empty results explain the filters")
  click(win(),"Filters")
  check(LevelingCodexLootZone and LevelingCodexLootZone:IsShown(),"advanced filters can be opened")
  local zone=LevelingCodexLootZone
  zone:SetText("no-such-zone-123")
  click(win(),"Show results")
  check(questText(win(),"No matching items") and questText(win(),"Zone: no-such-zone-123"),"results show the applied filter")
  click(win(),"Filters")
  click(win(),"Reset filters")
  click(win(),"Show results")
  check(LevelingCodexLootSearch:GetText()=="" and not questText(win(),"No matching items"),"reset restores the slot list")
  click(win(),"Back to character")
  click(win(),"Browse Ring 2")
  check(questText(win(),"Ring upgrades") and questText(win(),"Ring 1") and questText(win(),"Ring 2"),"paired slots show both equipped baselines")
  click(win(),"Back to character")
  click(win(),"Browse Off hand")
  check(questText(win(),"Off hand upgrades"),"off hand opens its own equipment category")
end
function S.lootWeaponRoutes()
  MOCK.lootItems[15225]={name="Sequoia Hammer of the Whale",slot="INVTYPE_WEAPONMAINHAND",
    classID=2,subclassID=4,stats={ITEM_MOD_STAMINA_SHORT=6}}
  MOCK.equipped[16]="item:15225:0:0:0:0:0:-15"
  lootSetup()
  click(win(),"Browse Main hand")
  check(questText(win(),"One-hand + shield"),"Protection starts with a shield-compatible main-hand list")
  local edit=LevelingCodexLootSearch
  edit:SetText("Whirlwind Warhammer");edit:GetScript("OnEnterPressed")(edit)
  check(questText(win(),"No matching items"),"Protection does not include two-handers by default")
  click(win(),"Weapon filters")
  click(win(),"Two-hand")
  click(win(),"Maces")
  click(win(),"Show results")
  check(questText(win(),"Whirlwind Warhammer") and questText(win(),"The Islander"),
    "explicit weapon types show the reward and the beginning of its chain")
  check(findButton(win(),function(label) return label=="Inspect item 6976" end),
    "the two-handed mace result is selectable")
  if type(GetItemInfo)=="function" or (C_Item and C_Item.GetItemInfo) then
    check(questText(win(),"+18.7 DPS"),"the preview shows verified weapon DPS even with uncertain item effects")
  end
  check(questText(win(),"prevents a shield"),"the preview explains the shield trade-off")
  if C_Map and C_Map.SetUserWaypoint then
    click(win(),"Map preview pickup")
    check(MOCK.userWaypoint and MOCK.userWaypoint.uiMapID==1453 and LevelingCodexLootSearch:IsShown(),
      "the preview pins the next pickup without leaving the weapon list")
    click(win(),"Clear loot map target")
  end
  click(win(),"Sources for item 6976")
  check(questText(win(),"Whirlwind Weapon") and questText(win(),"The Summoning")
    and questText(win(),"The Islander") and questText(win(),"Bath'rah the Windwatcher"),
    "the source view shows the named chain and its reward contact")
  if C_Map and C_Map.SetUserWaypoint then
    click(win(),"Map quest 1718")
    check(MOCK.userWaypoint and MOCK.userWaypoint.uiMapID==1453,"the chain-start pin leads to the Alliance starter")
    click(win(),"Clear loot map target")
  end
  MOCK.questDone[1718]=true
  click(win(),"Back to results")
  if IsQuestFlaggedCompleted or C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted then
    check(questText(win(),"Next quest") and questText(win(),"The Affray"),"a completed chain starter advances the preview")
  else
    check(questText(win(),"The Islander"),"the route keeps its known starter when completion cannot be read")
  end
  click(win(),"Weapon filters")
  click(win(),"Use profile default")
  click(win(),"Axes")
  click(win(),"Show results")
  edit:SetText("Gutterblade");edit:GetScript("OnEnterPressed")(edit)
  check(questText(win(),"Raene Wolfrunner"),"the one-hand axe shows the start of the Raene chain")
  click(win(),"Sources for item 17046")
  check(questText(win(),"Reward quest pickup at Krolg") and questText(win(),"Turn in to Raene Wolfrunner"),
    "the reward step distinguishes pickup from turn-in")
end
function S.lootLevelAvailability()
  lootSetup()
  MOCK.level=31
  MOCK.event("PLAYER_LEVEL_UP",31);MOCK.advance(0.2)
  click(win(),"Browse Main hand")
  check(questText(win(),"Available by level 31"),"the list identifies the level used for source availability")
  local edit=LevelingCodexLootSearch
  for _,id in ipairs({"289294","274383","20003","276338"}) do
    edit:SetText(id);edit:GetScript("OnEnterPressed")(edit)
    check(questText(win(),"No matching items"),"unverified weapon "..id.." is hidden even when searched directly")
  end
  edit:SetText("6220");edit:GetScript("OnEnterPressed")(edit)
  check(findButton(win(),function(label) return label=="Inspect item 6220" end),
    "level-appropriate dungeon weapons remain discoverable")
  edit:SetText("289294");edit:GetScript("OnEnterPressed")(edit)
  click(win(),"Filters");click(win(),"Show unverified sources");click(win(),"Show results")
  check(findButton(win(),function(label) return label=="Inspect item 289294" end)
    and questText(win(),"Source unverified"),"the explicit discovery filter labels unverified weapons")
end
function S.lootCompareVerdicts()
  lootSetup(); click(win(),"Compare")
  local edit=_G.LevelingCodexLootItem
  check(edit,"item link input exists")
  edit:SetText("900002"); edit:GetScript("OnEnterPressed")(edit)
  local canRead=type(GetItemInfo)=="function" or type(C_Item)=="table" and type(C_Item.GetItemInfo)=="function"
  check(questText(win(),canRead and "Estimated gear score" or "Needs review"),"actual uncataloged item compares or explains missing APIs: "..MOCK.textUnder(win()))
  click(win(),"Equipped")
  check(LevelingCodexLootItem:IsShown(),"item input stays visible after comparing")
  click(win(),"Chest: "..(canRead and "Old Vest" or "Item 900001"))
  check(findButton(win(),function(label) return label=="Chest: "..(canRead and "Old Vest" or "Item 900001") end)
    and questText(win(),"Equipped baseline") and questText(win(),"Selected item"),
    "one click compares another item beside the equipment picker")
  click(win(),"Planning")
  check(LevelingCodexLootPreviewLevel:IsShown(),"planning controls are still reachable")
  click(win(),"Use live character")
  check(not LevelingCodexLootPreviewLevel:IsShown(),"live mode closes the planning controls")
  edit:SetText("900002");edit:GetScript("OnEnterPressed")(edit)
  click(win(),"Track this item"); click(win(),"Tracked")
  check(findButton(win(),function(label) return label:find(" - tracked",1,true) and (label:find("Better Vest",1,true) or label:find("900002",1,true)) end),"tracked item is listed")
end
function S.lootInputBounds()
  lootSetup(); click(win(),"Compare")
  local edit=_G.LevelingCodexLootItem
  check(edit,"item link input exists")
  edit:SetText(string.rep("x",2049)); edit:GetScript("OnEnterPressed")(edit)
  check(questText(win(),"valid item"),"invalid item input has a clear message")
end
function S.lootTracker()
  S.lootCompareVerdicts();MOCK.advance(0.5)
  check(_G.LevelingCodexLootTracker and LevelingCodexLootTracker:IsShown(),"tracked loot opens the optional tracker")
  check(LevelingCodexLootTracker:GetHeight()<160,"a single target keeps the floating tracker compact")
  check(questText(LevelingCodexLootTracker,"Source unverified"),"a target without verified sources explains what's missing")
  check(not findButton(LevelingCodexLootTracker,function(label) return label=="Clear loot map" end),"a map clear action only appears for an active loot waypoint")
  local target=findButton(LevelingCodexLootTracker,function(label) return label:find("^Loot target ") end)
  check(target,"the tracked item has a hover target")
  MOCK.fire(target,"OnEnter")
  local _,link=GameTooltip:GetItem()
  check(GameTooltip:IsOwned(target) and link=="item:900002","hovering a tracked item opens its native stat tooltip")
  MOCK.fire(target,"OnLeave")
  check(not GameTooltip:IsShown(),"the tracker closes its own tooltip on leave")
  slash("loot");click(win(),"Compare")
  local edit=LevelingCodexLootItem
  edit:SetText("2572");edit:GetScript("OnEnterPressed")(edit)
  click(win(),"Track this item");MOCK.advance(0.5)
  check(questText(LevelingCodexLootTracker,"Tailoring: Red Linen Robe"),"an item-only target shows a known recipe source")
  click(LevelingCodexLootTracker,"Loot target Red Linen Robe")
  check(questText(win(),"Bolt of Linen Cloth"),"the tracker opens the route it displays")
  edit:SetText("276339");edit:GetScript("OnEnterPressed")(edit)
  click(win(),"Track this item");MOCK.advance(0.5)
  check(questText(LevelingCodexLootTracker,"Prey and Predator") and questText(LevelingCodexLootTracker,"Mount Hyjal"),
    "the tracker shows the quest and zone even when the source is above the player's level")
  click(win(),"Tracked")
  check(questText(win(),"Prey and Predator") and questText(win(),"Mount Hyjal") and questText(win(),"Level 54"),
    "the journal card shows the target's destination and required level")
  check(findButton(win(),function(label) return label=="Map Cured Staghide Leggings" end),
    "item-only tracking can expose the known source waypoint")
  check(not findButton(win(),function(label) return label=="Map Red Linen Robe" end),
    "a craft route without coordinates has no map action")
  if C_Map and C_Map.SetUserWaypoint then
    click(win(),"Map Cured Staghide Leggings")
    check(MOCK.userWaypoint and MOCK.userWaypoint.uiMapID==2482,"the journal pins the source shown on the card")
    check(not OpenWorldMap or MOCK.openedMap==2482,"mouse users still get the destination map")
    click(win(),"Clear loot map target")
    check(not MOCK.userWaypoint,"clearing the pin leaves the tracked item available")
    if OpenWorldMap and InputUtil then
      MOCK.blockControllerMap,MOCK.gamepadUI,MOCK.openedMap=true,true,nil
      click(LevelingCodexLootTracker,"Map loot target Cured Staghide Leggings")
      check(not chatHas("SetPreferredGamepadInteractTarget") and not MOCK.openedMap,
        "the tracked reward does not open Blizzard's protected controller map")
      check(MOCK.userWaypoint and MOCK.userWaypoint.uiMapID==2482 and MOCK.superTracked,
        "the controller action still sets and tracks the reward waypoint")
      check(chatHas("Open your world map"),"the tracker tells controller users how to see the pin")
      click(LevelingCodexLootTracker,"Clear loot map")
      MOCK.blockControllerMap,MOCK.gamepadUI=nil,nil
    end
  end
  click(LevelingCodexLootTracker,"Loot target Cured Staghide Leggings")
  check(questText(win(),"Starts with Kala'th") and questText(win(),"Source requires level 54"),
    "the shown quest route opens with its giver and availability")
  check(not MOCK.questRewarded,"loot guidance never selects a reward")
end
function S.lootTooltips()
  lootSetup()
  GameTooltip:SetHyperlink("item:900002")
  local lines=GameTooltip._lines or {}
  local itemAPI=type(GetItemInfo)=="function" or (C_Item and C_Item.GetItemInfo)
  check(not itemAPI and #lines==1 or #lines==2 and lines[1]:find("Codex: Upgrade:",1,true) and lines[2]:find("vs Old Vest",1,true),
    "Codex adds a score line and one detail line (what it replaces): "..table.concat(lines," / "))
  local count=0
  for _,line in ipairs(GameTooltip._lines or {}) do if line:find("Codex:",1,true) then count=count+1 end end
  check(count==1,"one annotation even with setter and item callbacks ("..count..")")
  GameTooltip:SetHyperlink("item:900001")
  count=0
  for _,line in ipairs(GameTooltip._lines or {}) do if line:find("Codex:",1,true) then count=count+1 end end
  check(count==1,"reused tooltip has one current annotation")
  GameTooltip:SetHyperlink("item:2572")
  check(GameTooltip._lines[1]:find("Rank #",1,true) and GameTooltip._lines[1]:find("gear score",1,true),
    "a verified catalog comparison has rank and score on one line")
  local plain=#GameTooltip._lines
  click(win(),"Scoring settings")
  click(win(),"Show other profile ranks")
  GameTooltip:SetHyperlink("item:2572")
  check(#GameTooltip._lines>plain and GameTooltip._lines[plain+1]:find("Arms:",1,true),"other profile ranks are opt-in")
  click(win(),"Show other profile ranks")
  GameTooltip:SetHyperlink("item:2572")
  check(#GameTooltip._lines==plain,"the tooltip drops the other profiles when they are disabled")
  check(not MOCK.questRewarded and #(MOCK.sold or {})==0,"tooltip guidance is read-only")
end
-- Gear with an effect, an enchant, a level above yours or an untrained weapon still gets a
-- score (an estimate that says what it leaves out), never "Score unavailable".
function S.lootScoreDetails()
  lootSetup()
  if not (type(GetItemInfo)=="function" or (C_Item and C_Item.GetItemInfo)) then return end
  local function tip(ref)
    GameTooltip:SetHyperlink(ref)
    return GameTooltip._lines or {}
  end
  MOCK.lootItems[900020]={name="Charm Vest",stats={ITEM_MOD_STRENGTH_SHORT=40},effect="Use: Charms a squirrel."}
  local lines=tip("item:900020")
  check(lines[1]:find("Codex: Upgrade: about +",1,true) and lines[2] and lines[2]:find("skips use effect",1,true),
    "an item with a Use effect is scored as an estimate: "..table.concat(lines," / "))
  lines=tip("item:900002:1900")
  check(lines[1]:find("Codex: Upgrade: about +",1,true) and lines[2]:find("skips enchant",1,true),
    "an enchanted item is scored and the enchant named: "..table.concat(lines," / "))
  MOCK.lootItems[900021]={name="Later Vest",level=35,stats={ITEM_MOD_STRENGTH_SHORT=60}}
  lines=tip("item:900021")
  check(lines[1]:find("Codex: At level 35: +",1,true) and lines[1]:find("(upgrade)",1,true),
    "an item above your level is rated for the level you can wear it: "..table.concat(lines," / "))
  for _,l in ipairs(lines) do check(not l:find("Score unavailable",1,true),"no blank score") end
  lines=tip("item:900001")
  check(#lines==1 and lines[1]:find("Codex: Equipped",1,true) and not lines[1]:find("vs ",1,true),
    "the item you wear shows its standing, not a comparison with itself: "..table.concat(lines," / "))
  for _,l in ipairs(tip("item:900002:0:0:0:0:0:0:0:0:0:0:0:3:1:2")) do check(not l:find("gem",1,true),"Forever has no gems: "..l) end
  MOCK.lootItems[900022]={name="Wand of Nope",slot="INVTYPE_RANGEDRIGHT",classID=2,subclassID=19,stats={ITEM_MOD_INTELLECT_SHORT=3}}
  lines=tip("item:900022")
  check(lines[1]:find("Codex: Cannot equip: Your class can't use Wands",1,true),"a weapon the class can't use says so: "..lines[1])
  MOCK.lootItems[900023]={name="Libram of Nope",slot="INVTYPE_RELIC",classID=4,subclassID=7,stats={}}
  lines=tip("item:900023")
  check(lines[1]:find("Codex: Cannot equip: Your class can't use librams",1,true),"a relic of another class says so: "..lines[1])
  MOCK.lootItems[900024]={name="Trinket of Use",slot="INVTYPE_TRINKET",stats={},effect="Use: Increases armor by 520 for 20 sec."}
  lines=tip("item:900024")
  check(lines[1]:find("Codex: Only its use effect: not scored",1,true),"an effects-only trinket says so: "..table.concat(lines," / "))
end
function S.lootTooltipStaysOpen()
  lootSetup()
  for _,tip in ipairs({GameTooltip,ItemRefTooltip}) do
    tip:SetOwner(UIParent,"ANCHOR_RIGHT")
    tip:SetHyperlink("item:900002")
    tip:AddLine("Shared tooltip detail")
    MOCK.advance(0.3)
    check(tip:IsShown(),tip:GetName().." remains open after delayed loot-data refresh")
    for _,event in ipairs({"GET_ITEM_INFO_RECEIVED","BAG_UPDATE_DELAYED","PLAYER_EQUIPMENT_CHANGED","PLAYER_REGEN_ENABLED"}) do
      MOCK.event(event,900002,true)
      MOCK.advance(0.2)
      check(tip:IsShown() and tip:IsOwned(UIParent),tip:GetName().." keeps its visibility and owner after "..event)
      local callback=tip:GetScript("OnTooltipSetItem")
      if callback then callback(tip) end
      local ours,shared=0,0
      for _,line in ipairs(tip._lines or {}) do
        if line:find("Codex:",1,true) then ours=ours+1 end
        if line=="Shared tooltip detail" then shared=shared+1 end
      end
      check(ours==1 and shared==1,"refresh callbacks preserve shared tooltip content without duplicate advice")
    end
    tip:Hide();MOCK.advance(0.3)
    check(not tip:IsShown(),"a player-closed tooltip stays closed")
    tip:SetHyperlink("item:900001")
    check(tip:IsShown(),"the next item tooltip can open normally")
    tip:Hide()
  end
end
function S.lootPad()
  if not GamepadMode then return end
  MOCK.gamepadUI, MOCK.gamepad = true, true
  lootSetup();click(win(),"Compare");MOCK.advance(0.6)
  check(LevelingCodexLootItem and not LevelingCodexLootItem.padSkip,"controller can focus the item input")
  check(LevelingCodexPadFocus and LevelingCodexPadFocus:IsShown(),"fallback controller can navigate Loot")
  MOCK.combat=true;MOCK.event("PLAYER_REGEN_DISABLED");MOCK.combat=false;MOCK.event("PLAYER_REGEN_ENABLED")
  MOCK.advance(0.6)
  check(not MOCK.forbidden,"loot controller recovery is safe")
end
function S.lootCacheLate()
  lootSetup();click(win(),"Compare")
  MOCK.lootItems[900003]={name="Late Vest",loaded=false,stats={ITEM_MOD_STRENGTH_SHORT=50}}
  local edit=LevelingCodexLootItem
  edit:SetText("900003");edit:GetScript("OnEnterPressed")(edit)
  edit:SetText("900002");edit:GetScript("OnEnterPressed")(edit)
  MOCK.lootItems[900003].loaded=true;MOCK.event("GET_ITEM_INFO_RECEIVED",900003,true);MOCK.advance(1)
  local canRead=type(GetItemInfo)=="function" or type(C_Item)=="table" and type(C_Item.GetItemInfo)=="function"
  check(questText(win(),canRead and "Better Vest" or "Item 900002"),"late response does not replace the selected candidate")
end

-- Journey: the adventure journal records the start, new zones, a trail, levels, quests, deaths,
-- dungeons, bosses and companions, each as an ASCII line of the story.
local function journeyHas(kind, pat)
  local j = LevelingCodexCharDB.journey
  for _, e in ipairs(j and j.events or {}) do
    if (not kind or e.k == kind) and (not pat or e.s:find(pat, 1, true)) then return e end
  end
end

function S.journeyRecord()
  MOCK.mapInfo = STATS_MAPS
  LevelingCodexCharDB = { journey = "broken" } -- a broken saved shape starts a fresh journal
  S.login()
  MOCK.advance(3)
  local j = LevelingCodexCharDB.journey
  check(type(j) == "table" and j.version == 1, "a broken journal starts fresh")
  check(journeyHas("start", "begins in"), "the first zone starts the journey")
  if not MOCK.minimal then
    check(j.zones[1429], "Elwynn Forest is a land you have explored")
    local before = j.points
    for i = 1, 6 do MOCK.questX = 48 + i * 1.1; MOCK.advance(2.1) end
    check(j.points > before and j.trail[1429] and #j.trail[1429] >= 1, "walking leaves a trail (" .. j.points .. ")")
    local walked = tonumber(j.walked) or 0
    check(walked > 150, "walking adds to the miles (" .. walked .. " yd)")
    -- a flight path: nothing walked, the flown yards kept apart
    MOCK.onTaxi = true
    for i = 1, 5 do MOCK.questX = 55 + i * 3; MOCK.advance(2.1) end
    MOCK.onTaxi = false
    check(math.abs((tonumber(j.walked) or 0) - walked) < 1, "a flight path doesn't count as walked ("
      .. tostring(j.walked) .. " yd)")
    check((tonumber(j.flown) or 0) > 300, "the flight's yards are kept as flown (" .. tostring(j.flown) .. ")")
    -- moving faster than any mount without the client calling it a taxi (a boat, a lagging UnitOnTaxi)
    MOCK.advance(8)
    for i = 1, 5 do MOCK.questX = 40 - i * 3; MOCK.advance(2.1) end
    check(math.abs((tonumber(j.walked) or 0) - walked) < 1, "travel faster than a mount isn't walked ("
      .. tostring(j.walked) .. " yd)")
    MOCK.questX = 48
  end
  MOCK.level = MOCK.level + 1
  MOCK.event("PLAYER_LEVEL_UP", MOCK.level)
  local up = journeyHas("level")
  check(up and up.l == MOCK.level and up.s:find(tostring(MOCK.level), 1, true), "a level-up is a moment")
  -- the minimal client knows none of the optional events (turn-ins, deaths, dungeons)
  if MOCK.minimal then return end
  MOCK.event("QUEST_TURNED_IN", 166, 100, 0)
  check(journeyHas(nil, "Conquered Edwin VanCleef and saved Westfall"), "a famous turn-in has its own line")
  MOCK.event("QUEST_TURNED_IN", 783, 100, 0)
  local q = journeyHas(nil, nil)
  for _, e in ipairs(j.events) do if e.q == 783 then q = e end end
  check(q and q.q == 783 and #q.s > 10 and q.d and q.d:find("^Quest: "), "a turn-in reads as a line of the story")
  MOCK.event("PLAYER_DEAD")
  check(journeyHas("death") and j.deaths == 1, "a death is remembered")
  MOCK.party, MOCK.partyMembers = true, { { name = "Bo", level = 6, class = "MAGE" } }
  MOCK.advance(6)
  check(journeyHas("pal", "Bo") and j.pals.Bo and j.pals.Bo.class == "MAGE", "a party member becomes a companion")
  MOCK.instanceName, MOCK.instanceID = "The Deadmines", 36
  MOCK.event("PLAYER_ENTERING_WORLD", false, false)
  check(journeyHas("dungeon", "The Deadmines") and journeyHas("dungeon", "with Bo"), "a dungeon run names who came")
  MOCK.event("ENCOUNTER_END", 1, "Edwin VanCleef", 1, 5, 1)
  MOCK.event("BOSS_KILL", 1, "Edwin VanCleef")
  local bosses = 0
  for _, e in ipairs(j.events) do if e.k == "boss" then bosses = bosses + 1 end end
  check(bosses == 1 and journeyHas("boss", "saved Westfall"), "a boss is written once, a famous one in its own words")
  MOCK.instanceName, MOCK.instanceID = nil, nil
  for _, e in ipairs(j.events) do
    check(not e.s:find("[^\32-\126]") and not e.s:find("%%"), "moments are ASCII with no template left: " .. e.s)
  end
end

-- Journey: the tab draws the cover, the road, the map, the story and companions; filters and the
-- world map trail.
function S.journeyTab()
  MOCK.mapInfo = STATS_MAPS
  S.login()
  MOCK.advance(3)
  for i = 1, 4 do MOCK.questX = 40 + i * 3; MOCK.advance(6.3) end
  MOCK.event("PLAYER_DEAD")
  MOCK.level = MOCK.level + 1
  MOCK.event("PLAYER_LEVEL_UP", MOCK.level)
  MOCK.event("QUEST_TURNED_IN", 176, 100, 0)
  slash("")
  click(win(), "Journey")
  local pages = {
    { nil, "THE JOURNEY OF", "THE ROAD TO 60", "WHERE YOU ARE", "FELLOW ADVENTURERS",
      "CHAPTER " .. MOCK.ns.journey.roman(MOCK.level), "Level " .. MOCK.level },
    { "Map", "THE MAP", "YOUR JOURNAL" },
    { "Trophies", "FIRSTS", "NEMESES", "CRAFT MILESTONES" },
    { "Companions", "FELLOW ADVENTURERS", "THE JOURNEY OF" },
    { "Story", "WHAT HAPPENED", "CHAPTER " .. MOCK.ns.journey.roman(MOCK.level), "OF 2" },
  }
  for _, p in ipairs(pages) do
    if p[1] then click(win(), p[1]) end
    for i = 2, #p do check(questText(win(), p[i]), "the Journey " .. (p[1] or "Overview") .. " page has " .. p[i]) end
  end
  -- the Map page: every moment it holds, layers that switch on and off
  if not MOCK.minimal then
  click(win(), "Map")
  check(questText(win(), "WHAT HAPPENED HERE"), "the Map page lists what happened on that map")
  check(findButton(win(), function(l) return l == "Layer Quests" end), "the Map page has a switch per layer")
  click(win(), "Layer Quests")
  check(type(LevelingCodexDB.journeyMapHide) == "table" and LevelingCodexDB.journeyMapHide.quests, "a layer switch hides its moments")
  check(findButton(win(), function(l) return l == "Layer Quests" end), "the switch stays after the redraw")
  click(win(), "Layer Quests")
  check(not LevelingCodexDB.journeyMapHide.quests, "and shows them again")
  check(MOCK.ns.journey.pageError == nil, "the Map page draws without an error: " .. tostring(MOCK.ns.journey.pageError))
  -- the map across the whole book, and back on the page
  local plate = findButton(win(), function(l) return l == "Small map" end)
  check(plate and plate.codexOn, "the map starts on the page")
  click(win(), "Large map")
  check(LevelingCodexDB.journeyMapLarge == true, "Large map is saved")
  check(questText(win(), "THE MAP") and questText(win(), "YOUR JOURNAL") and questText(win(), "WHAT HAPPENED HERE"),
    "the large map keeps the journal and the land beside it")
  check(findButton(win(), function(l) return l == "Layer Quests" end), "the large map keeps its layer switches")
  check(MOCK.ns.journey.pageError == nil, "the large map draws without an error: " .. tostring(MOCK.ns.journey.pageError))
  local largeBtn = findButton(win(), function(l) return l == "Large map" end)
  check(largeBtn and largeBtn.codexOn, "Large map is lit")
  click(win(), "Small map")
  check(not LevelingCodexDB.journeyMapLarge, "Small map puts it back on the page")
  click(win(), "Story")
  end
  check(not questText(win(), "THE ROAD TO 60"), "the Story page leaves the overview out")
  if MOCK.minimal then return end -- no optional events, no map positions
  check(questText(win(), "Brought down Hogger"), "the story has the turn-in")
  click(win(), "Deaths")
  check(not questText(win(), "Brought down Hogger") and questText(win(), "Elwynn Forest"),
    "the Deaths filter leaves quests out")
  click(win(), "All")
  local moment = findButton(win(), function(l) return l:find("^Moment ") end)
  check(MOCK.minimal or moment, "a moment with a spot can be shown on the map")
  if moment then moment:Click() end
  check(MOCK.minimal or findButton(win(), function(l) return l:find("^Pin ") end), "moments are pinned on the map")
  check(questText(win(), "LANDS EXPLORED"), "a moment opens the Map page")
  if not MOCK.minimal then
    MOCK.worldMapID = 1429
    WorldMapFrame:Show()
    MOCK.advance(2.1)
    local trail = _G.LevelingCodexJourneyTrail
    check(not trail or not trail:IsShown(), "the Journey overlay is hidden by default")
    check(#MOCK.ns.journey.runs(1429, 30) > 0, "the Journey map still has recorded trail runs")

    click(win(), "Show my trail on the world map")
    trail = _G.LevelingCodexJourneyTrail
    local shown = 0
    for _, r in ipairs(trail and { trail:GetRegions() } or {}) do if r:IsShown() then shown = shown + 1 end end
    check(LevelingCodexDB.showJourneyMap == true and trail and trail:IsShown() and shown > 2,
      "the world map shows the trail after opting in (" .. shown .. ")")
    click(win(), "Show my trail on the world map")
    check(not LevelingCodexDB.showJourneyMap and not trail:IsShown(), "the setting hides the world map trail")
    local points = LevelingCodexCharDB.journey.points
    MOCK.questX = MOCK.questX + 3
    MOCK.advance(6.3)
    check(LevelingCodexCharDB.journey.points > points and not trail:IsShown(), "travel recording continues while the overlay is hidden")
    WorldMapFrame:Hide()
  end
  click(win(), "Erase the journal")
  click(win(), "Click again to erase")
  check(#LevelingCodexCharDB.journey.events == 0, "two clicks erase the journal")
end

-- The Journey as a book: a wide spread with a lore line per land, chapter prose, the preface, and the
-- road's own moments (a first mount, a new home, an inn, milestones). The bind you log in with is no new home.
function S.journeyLore()
  MOCK.mapInfo = STATS_MAPS
  MOCK.bind = "Goldshire"
  S.login()
  MOCK.advance(3)
  local J = MOCK.ns.journey
  local j = LevelingCodexCharDB.journey
  -- every line of lore is short ASCII in our own voice
  for name, lines in pairs(J.lore.ZONES) do
    for _, line in ipairs(lines) do
      check(not line:find("[\128-\255]") and #line <= 130, "the lore for " .. name .. " is short ASCII")
    end
  end
  check(J.lore.zoneLine("Elwynn Forest") and J.lore.zoneLine("Nowhere") == nil, "a land has its line of lore")
  check(J.firstVisitLine("Stormwind City") and not J.firstVisitLine("Westfall"), "a great city has its own first visit")
  check(J.levelLine(20, "Elwynn Forest"):find("no longer a beginner", 1, true), "level 20 reads as a milestone")
  slash("")
  click(win(), "Journey")
  check(math.floor(_G.LevelingCodexFrame:GetWidth() + 0.5) == 1072, "the Journey opens in the shared wide window ("
    .. tostring(_G.LevelingCodexFrame:GetWidth()) .. ")")
  for _, t in ipairs({ "THE JOURNEY OF", "OVERVIEW", "- 2 -", "- 3 -", "TODAY'S ENTRY", "THE ROAD TO 60" }) do
    check(questText(win(), t), "the book's Overview spread has " .. t)
  end
  click(win(), "Story")
  check(questText(win(), "- 4 -") and questText(win(), "WHAT HAPPENED"), "the Story opens on your chapter, with its page numbers")
  click(win(), "Contents")
  check(questText(win(), "THE STORY SO FAR") and questText(win(), "THE NARRATOR"), "the contents open with the preface and the narrator")
  check(J.lore.preface(j, { className = "Warrior", race = "Human", totals = {} }):find("Tester", 1, true), "the preface names you")
  check(questText(win(), "- 2 -"), "the contents are the first pages")
  click(win(), "Map")
  check(questText(win(), "THE MAP"), "the Map spread draws")
  if not MOCK.minimal then
    check(questText(win(), J.lore.zoneLine("Elwynn Forest")), "the Map page tells the land's lore")
    check(questText(win(), "Moments written here"), "the Map page counts what happened in the land")
  end
  click(win(), "Trophies")
  check(questText(win(), "THE LEDGER  -  BATTLES") and questText(win(), "FIRSTS"), "the Trophies page flows both sheets")
  click(win(), "Companions")
  check(questText(win(), "FRIENDS AND STRANGERS"), "the Companions spread draws")
  if MOCK.minimal then return end
  -- the bind at login is not a new home; a new one is
  check(j.home == "Goldshire" and not journeyHas("home"), "the bind you log in with is no new home")
  MOCK.event("HEARTHSTONE_BOUND")
  check(not journeyHas("home"), "binding the same inn again writes nothing")
  MOCK.bind = "Sentinel Hill"
  MOCK.event("HEARTHSTONE_BOUND")
  check(journeyHas("home", "Sentinel Hill"), "a new home is a moment")
  -- a flight path says "mounted" too: it is no first ride
  check(j.mountFix == 1, "an older journal's ride is checked again once")
  MOCK.mounted, MOCK.onTaxi = true, true
  MOCK.event("PLAYER_MOUNT_DISPLAY_CHANGED")
  MOCK.advance(10.5)
  MOCK.advance(10.5)
  check(not journeyHas("mount"), "a flight path is not your own mount")
  MOCK.onTaxi = false
  MOCK.advance(10.5)
  check(not journeyHas("mount"), "just after landing still isn't a ride")
  MOCK.mounted = false
  MOCK.advance(31)
  -- a moment in the saddle is not enough; the first mount, once
  MOCK.mounted = true
  MOCK.event("PLAYER_MOUNT_DISPLAY_CHANGED")
  check(not journeyHas("mount"), "the first reading only notes the saddle")
  MOCK.advance(10.5)
  MOCK.advance(10.5)
  local mounts = 0
  for _, e in ipairs(j.events) do if e.k == "mount" then mounts = mounts + 1 end end
  check(mounts == 1, "the first ride is written once (" .. mounts .. ")")
  -- an inn's fire, then not again for a while
  MOCK.subZone, MOCK.resting = "Lion's Pride Inn", true
  MOCK.event("PLAYER_UPDATE_RESTING")
  MOCK.event("PLAYER_UPDATE_RESTING")
  local rests = 0
  for _, e in ipairs(j.events) do if e.k == "rest" then rests = rests + 1 end end
  check(rests == 1 and journeyHas("rest", "Lion's Pride Inn"), "resting at an inn is a moment, once (" .. rests .. ")")
  -- a milestone fires when a count crosses it, not at the first reading
  check(type(j.marks) == "table" and j.marks.deaths == 0, "the first reading only seeds the milestones")
  j.deaths = 9
  MOCK.event("PLAYER_DEAD")
  MOCK.event("PLAYER_ALIVE")
  MOCK.advance(10.5)
  local tenth = false
  for _, e in ipairs(j.events) do if e.k == "milestone" and e.n == "deaths:10" then tenth = true end end
  check(tenth, "the tenth fall is a milestone")
  -- the chapter's prose reads the chapter
  local prose = J.lore.chapterProse(MOCK.level, j.events, nil, true)
  local openPage = false
  for _, w in ipairs({ "still", "not yet", "not done", "More soon", "yours to write" }) do
    if prose:find(w, 1, true) then openPage = true end
  end
  check(prose:find("Elwynn Forest", 1, true) and openPage, "the chapter prose names the land and the open page")
  check(not prose:find("%", 1, true), "the chapter prose fills every word")
  click(win(), "Story")
  click(win(), "Latest")
  local ride = journeyHas("mount")
  check(ride and questText(win(), ride.s), "the story has the first ride")
  for _, e in ipairs(j.events) do check(not e.s:find("[\128-\255]") and not e.s:find("%%%a"), "moments are plain: " .. e.s) end
end

-- Journey deeds: firsts, close calls, rares, upgrades and profession caps become moments and
-- fill the Trophies page; the Overview opens with today's entry.
function S.journeyDeeds()
  MOCK.mapInfo = STATS_MAPS
  MOCK.bagItems = { { name = "Linen Scrap", id = 2589, quality = 1 } }
  MOCK.lootItems[7001] = { name = "Worn Tunic", quality = 1, itemLevel = 5 }
  MOCK.lootItems[7002] = { name = "Defias Vest", quality = 2, itemLevel = 18 }
  MOCK.equipped[5] = "|cffffffff|Hitem:7001::::::::|h[Worn Tunic]|h|r"
  MOCK.setSkill("Tailoring", 70, 75)
  S.login()
  MOCK.advance(3)
  local j = LevelingCodexCharDB.journey
  check(not journeyHas("first"), "what you carried at login is no first")
  if MOCK.minimal then
    slash("")
    click(win(), "Journey")
    click(win(), "Trophies")
    check(questText(win(), "FIRSTS"), "the Trophies page draws in the minimal client")
    return
  end
  -- firsts: a bag, then a green
  MOCK.bagSlots = { [1] = 6 }
  MOCK.bagItems[2] = { name = "Gnoll Paw Charm", id = 5001, quality = 2 }
  MOCK.event("BAG_UPDATE_DELAYED")
  check(j.firsts.green and j.firsts.green.n == "Gnoll Paw Charm" and journeyHas("first", "Gnoll Paw Charm"),
    "a first green is a moment")
  check(j.firsts.bag and not j.firsts.bag.had, "a first bag is a moment")
  check(not j.firsts.blue, "a green is not a blue")
  -- a close call
  MOCK.target = { name = "Kobold Vermin", hostile = true }
  MOCK.combat = true
  MOCK.event("PLAYER_REGEN_DISABLED")
  MOCK.health = 9
  MOCK.event("UNIT_HEALTH", "player")
  MOCK.health = 40
  MOCK.combat = false
  MOCK.event("PLAYER_REGEN_ENABLED")
  local close = journeyHas("close")
  check(close and close.pct == 9 and close.who == "Kobold Vermin", "a fight under 15% health is a close call")
  -- a fight that stays above 15% is not
  MOCK.event("PLAYER_REGEN_DISABLED"); MOCK.health = 50; MOCK.event("UNIT_HEALTH", "player"); MOCK.event("PLAYER_REGEN_ENABLED")
  check(j.closeCalls == 1, "an easy fight is no close call")
  MOCK.health = 100
  -- a rare you fought
  MOCK.target = { name = "Mother Fang", hostile = true, kind = "rare" }
  MOCK.targetGUID = "Creature-0-1-2-3-471-0001"
  MOCK.event("PLAYER_TARGET_CHANGED")
  MOCK.target.dead = true
  MOCK.event("UNIT_HEALTH", "target")
  MOCK.event("UNIT_HEALTH", "target")
  check(journeyHas("rare", "Mother Fang") and j.rares == 1, "a rare you fought is written once")
  MOCK.target, MOCK.targetGUID = nil, nil
  -- an upgrade you keep on
  MOCK.equipped[5] = "|cff1eff00|Hitem:7002::::::::|h[Defias Vest]|h|r"
  MOCK.event("PLAYER_EQUIPMENT_CHANGED", 5, false)
  MOCK.advance(30)
  check(not journeyHas("upgrade"), "an upgrade waits to see if it stays on")
  MOCK.advance(32)
  local up = journeyHas("upgrade", "Defias Vest")
  check(up and up.d == "Item level 5 to 18", "a piece kept on is an upgrade")
  -- a profession cap
  MOCK.setSkill("Tailoring", 75, 75)
  check(journeyHas("cap", "Tailoring"), "reaching a tier's cap is a moment")
  -- a death names the foe you fought last
  MOCK.target = { name = "Kobold Tunneler", hostile = true }
  MOCK.combat = true
  MOCK.event("PLAYER_REGEN_DISABLED")
  MOCK.event("PLAYER_DEAD")
  MOCK.combat = false
  MOCK.event("PLAYER_REGEN_ENABLED")
  MOCK.target = nil
  local death = journeyHas("death")
  check(death and death.who == "Kobold Tunneler", "a death remembers who did it")
  check(j.closeCalls == 1, "a fight you died in is no close call")
  slash("")
  click(win(), "Journey")
  check(questText(win(), "TODAY'S ENTRY") and questText(win(), "Gnoll Paw Charm"), "the Overview opens with today's entry")
  click(win(), "Trophies")
  for _, t in ipairs({ "FIRSTS", "NEMESES", "CLOSE CALLS", "BOSSES AND RARES", "GEAR UPGRADES", "CRAFT MILESTONES",
    "Gnoll Paw Charm", "Kobold Tunneler", "Mother Fang", "Defias Vest", "still out there" }) do
    check(questText(win(), t), "the Trophies page has " .. t)
  end
  click(win(), "Story")
  check(questText(win(), "Kobold Vermin"), "the story has the close call")
  local plate = findButton(win(), function(l) return l:find("^Plate level ") end)
  check(plate, "a chapter shows its map plate")
  if plate then plate:Click(); check(questText(win(), "LANDS EXPLORED"), "a plate opens the Map page") end
  for _, e in ipairs(j.events) do
    check(not e.s:find("[^\32-\126]") and not e.s:find("%%%a"), "moments are ASCII with no template left: " .. e.s)
  end
end

-- Journey tales: dungeon runs and wipes, battlegrounds, honor, duels, killed by a player,
-- resurrections, trades, emotes, the guild, crafting, the auction house and the mailbox, the purse
-- and a quest given up; the Quest Log page; the ledger and friends.
-- Camping, as Forever does it: a fire's passing warmth is no camp; Camp Benefits (sitting a minute at a
-- campfire) writes one moment with what the camp objects gave; the sleeping bag's Well-Rested joins that
-- same moment; buffs already on you at login are a baseline; a later fire is a new moment.
function S.journeyCamp()
  MOCK.mapInfo = STATS_MAPS
  S.login()
  MOCK.advance(12)
  local J = MOCK.ns.journey
  local T = J.tales
  local j = LevelingCodexCharDB.journey
  local function camps()
    local out = {}
    for _, e in ipairs(j.events) do if e.k == "camp" then out[#out + 1] = e end end
    return out
  end
  check(T.campEffect("Lodestone: Melee Attack Power increased by 49.") == "Lodestone"
    and select(2, T.campEffect("Lodestone: Melee Attack Power increased by 49.")) == "melee attack power up by 49",
    "a camp benefit line reads as object and effect")
  if MOCK.minimal then return end
  local t0 = MOCK.time
  MOCK.buffs = { { name = "Cozy Fire", id = 3, exp = t0 + 60 } }
  MOCK.advance(12)
  check(#camps() == 0, "walking past a fire is not a camp")
  MOCK.buffs = { { name = "Cozy Fire", id = 3, exp = t0 + 60 }, { name = "Camp Benefits", id = 7, exp = t0 + 7300,
    tip = { "Gained the following camp benefits:", "", "Lodestone: Melee Attack Power increased by 49.", "2 hours remaining" } } }
  MOCK.advance(12)
  local c = camps()
  check(#c == 1 and c[1].s:find("melee attack power up by 49", 1, true), "Camp Benefits is a camp, with what it gave: " .. tostring(c[1] and c[1].s))
  check(c[1] and c[1].d == "Camp: Lodestone" and c[1].co == "Lodestone" and T.tally("camps") == 1, "the camp's detail and tally")
  local first = c[1] and c[1].s
  MOCK.spells[900001] = "Unroll Bag"
  MOCK.event("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", 900001)
  table.insert(MOCK.buffs, { name = "Well-Rested", id = 8, stacks = 1, exp = MOCK.time + 7200 })
  MOCK.advance(12)
  c = camps()
  check(#c == 1 and c[1].wr == 1 and c[1].d:find("Well-Rested x1", 1, true), "the sleeping bag joins the same camp: " .. tostring(c[1] and c[1].d))
  check(c[1] and c[1].s ~= first and c[1].s:find(first:match("^[^;]+"), 1, true), "the line grows and keeps its opening: " .. tostring(c[1] and c[1].s))
  MOCK.buffs[3].stacks = 3
  MOCK.advance(12)
  c = camps()
  check(#c == 1 and c[1].wr == 3 and T.tally("sleeps") == 1, "stacking Well-Rested still rewrites the one moment: " .. tostring(c[1] and c[1].s))
  -- a /reload: the buffs on you are a baseline, not a new camp
  T.campState.seeded, T.campState.open = false, nil
  MOCK.advance(24)
  check(#camps() == 1, "buffs already on you are not a new camp")
  -- later, another fire with the party
  MOCK.advance(1300)
  MOCK.party, MOCK.partyMembers = true, { { name = "Ann", level = 9, class = "MAGE" } }
  MOCK.buffs = { { name = "Camp Benefits", id = 11, exp = MOCK.time + 7200,
    tip = { "Gained the following camp benefits:", "Mana Well: Mana regeneration increased by 6.", "Incense Candle: Intellect increased by 8." } } }
  MOCK.advance(12)
  c = camps()
  check(#c == 2 and c[2].s:find("Ann", 1, true) and c[2].co == "Mana Well,Incense Candle", "a second fire with the party: " .. tostring(c[2] and c[2].s))
  check(c[2] and (c[2].s:find("first", 1, true) or c[2].s:find("new to you", 1, true)), "a comfort you never had before is told as new: " .. tostring(c[2] and c[2].s))
  -- the bag alone, far from any fire
  MOCK.advance(1300)
  MOCK.party, MOCK.partyMembers = nil, {}
  MOCK.buffs = { { name = "Well-Rested", id = 20, stacks = 1, exp = MOCK.time + 7200 } }
  MOCK.advance(12)
  c = camps()
  check(#c == 3 and not c[3].sat and c[3].s:lower():find("bag", 1, true), "the bag on its own is a nap: " .. tostring(c[3] and c[3].s))
  check(LevelingCodexCharDB.journey.campBest == 3 and T.tally("camps") == 2 and T.tally("sleeps") == 2, "the camp counts")
  -- Well-Rested about to fade: one reminder
  MOCK.chat = {}
  MOCK.buffs[1].exp = MOCK.time + 240
  MOCK.advance(12)
  MOCK.advance(12)
  local nudges = 0
  for _, line in ipairs(MOCK.chat) do if line:find("Well-Rested fades in 4 minutes", 1, true) then nudges = nudges + 1 end end
  check(nudges == 1 and #camps() == 3, "a fading Well-Rested is said once and is no new camp (" .. nudges .. ")")
  MOCK.ns.db().noCampNudge = true
  MOCK.buffs[1].exp = MOCK.time + 200
  MOCK.buffs[1].id = 21
  MOCK.chat = {}
  MOCK.advance(12)
  check(not chatHas("fades in"), "the reminder can be turned off")
  MOCK.chat = {}
  slash("camp")
  check(chatHas("Well%-Rested x1, 3 min left") and chatHas("No Camp Benefits") and chatHas("So far: 2 campfires"),
    "/codex camp says the camp buffs and the tally: " .. table.concat(MOCK.chat, " | "))
  check(LevelingCodexCharDB.journey.campCompany and LevelingCodexCharDB.journey.campCompany.Ann == 1, "who sat at the fire with you is counted")
  check(T.campObjectIcon("Lodestone") == "trade_mining" and T.campClimate("Duskwood") == "gloom" and T.campClimate("Elwynn Forest") == nil,
    "camp objects carry their profession's icon, lands their weather")
  check(J.momentIcon(camps()[3]) == J.ICON.nap and J.momentIcon(camps()[1]) == nil, "a nap shows the sleep icon")
  -- the Trophies page counts them, the map has a Camps layer
  slash("")
  click(win(), "Journey")
  click(win(), "Trophies")
  for _, t in ipairs({ "AROUND THE CAMPFIRE", "FAVOURITE SPOTS", "COMFORTS BY THE FIRE", "Lodestone", "Well-Rested x3", "BY THE FIRE",
    "SHARED THE FIRE WITH", "Ann" }) do
    check(questText(win(), t), "the Trophies page has " .. t)
  end
  click(win(), "Map")
  check(findButton(win(), function(l) return l == "Layer Camps" end), "the Map page has a Camps layer")
  c = camps()
  local prose = J.voice.chapterProse(J.level(), c, nil, false) or ""
  check(prose:lower():find("lodestone", 1, true) or prose:lower():find("bag", 1, true) or prose:find("fire", 1, true),
    "the chapter tells the camps: " .. prose)
  for _, e in ipairs(c) do print("CAMP: " .. e.s .. " [" .. tostring(e.d) .. "]") end
  print("PROSE: " .. prose)
  -- straight out of a dungeon to a fire: the camp remembers the run
  MOCK.advance(1300)
  J.add("run", "Ran the Deadmines with friends", nil, { who = "The Deadmines" })
  MOCK.buffs = { { name = "Camp Benefits", id = 41, exp = MOCK.time + 7300,
    tip = { "Gained the following camp benefits:", "", "Lodestone: Melee Attack Power increased by 49.", "2 hours remaining" } } }
  MOCK.advance(12)
  c = camps()
  local last = c[#c] and c[#c].s or ""
  check(last:find("dungeon", 1, true) or last:find("run", 1, true) or last:find("loot", 1, true), "a camp after a dungeon says so: " .. last)
end

function S.journeyTales()
  MOCK.mapInfo = STATS_MAPS
  MOCK.money = 500
  MOCK.questLog = { { isHeader = true, title = "Elwynn Forest" },
    { questID = 33, title = "Wolves Across the Border", level = 2,
      objectives = { { text = "Tough Wolf Meat: 4/8", numFulfilled = 4, numRequired = 8, finished = false, type = "item" } } },
    { questID = 47, title = "Gold Dust Exchange", level = 3, objectives = {} } }
  S.login()
  MOCK.advance(3)
  slash("")
  click(win(), "Journey")
  click(win(), "Quest Log")
  check(questText(win(), "THE QUEST LOG"), "the Quest Log page draws")
  check(MOCK.ns.journey.pageError == nil, "the Quest Log page draws without an error: " .. tostring(MOCK.ns.journey.pageError))
  if MOCK.minimal then return end
  for _, t in ipairs({ "2 quests in hand", "ELWYNN FOREST", "Wolves Across the Border", "GOALS",
    "Tough Wolf Meat: 4/8" }) do
    check(questText(win(), t), "the Quest Log page has " .. t)
  end
  if MOCK.minimal then return end
  check(questText(win(), "WHEN IT'S DONE, THE JOURNAL WILL READ"), "the quest page tells the line it will write")
  check(questText(win(), "SCRIBBLED IN THE MARGIN"), "the quest page has a note in the margin")
  click(win(), "Quest Gold Dust Exchange")
  check(questText(win(), "LEVEL 3 QUEST"), "a quest in the list opens its page")
  local j = LevelingCodexCharDB.journey
  -- the purse: a first gold coin
  MOCK.setMoney(15000)
  check(journeyHas("gold", "first gold coin"), "a first gold coin is a moment")
  -- a dungeon run with two wipes, then the boss
  MOCK.instanceName, MOCK.instanceID = "The Deadmines", 36
  MOCK.event("PLAYER_ENTERING_WORLD", false, false)
  MOCK.event("ENCOUNTER_END", 1, "Rhahk'Zor", 1, 5, 0)
  MOCK.event("ENCOUNTER_END", 1, "Rhahk'Zor", 1, 5, 0)
  local wipe = journeyHas("wipe")
  check(wipe and wipe.s:find("Wiped 2 times on Rhahk'Zor", 1, true), "a second wipe rewrites the first (" .. tostring(wipe and wipe.s) .. ")")
  MOCK.event("ENCOUNTER_END", 1, "Rhahk'Zor", 1, 5, 1)
  local boss = journeyHas("boss", "Rhahk'Zor")
  check(boss and boss.d and boss.d:find("after 2 wipes", 1, true), "the boss remembers the wipes")
  MOCK.advance(400)
  MOCK.instanceName, MOCK.instanceID = nil, nil
  MOCK.event("PLAYER_ENTERING_WORLD", false, false)
  local run = journeyHas("run", "The Deadmines")
  check(run and run.d and run.d:find("2 wipes", 1, true), "leaving tells the run")
  -- a battleground won
  MOCK.instanceName, MOCK.instanceType = "Warsong Gulch", "pvp"
  MOCK.event("PLAYER_ENTERING_WORLD", false, false)
  MOCK.bgWinner = 1
  MOCK.event("UPDATE_BATTLEFIELD_SCORE")
  check(journeyHas("bg", "Warsong Gulch") and journeyHas("bg", "Alliance"), "a battleground and its victory")
  MOCK.instanceName, MOCK.instanceType, MOCK.bgWinner = nil, nil, nil
  MOCK.event("PLAYER_ENTERING_WORLD", false, false)
  MOCK.event("CHAT_MSG_COMBAT_HONOR_GAIN", "Grukk dies, honorable kill Rank: Scout (Estimated Honor Points: 20)")
  check(journeyHas("pvp", "Grukk") and j.tally.honor == 1, "a first honorable kill")
  MOCK.event("CHAT_MSG_SYSTEM", "Tester has defeated Bo in a duel")
  check(journeyHas("duel", "Bo") and j.tally.duelsWon == 1, "a duel won")
  -- killed by another player, then raised by a friend
  MOCK.target = { name = "Grukk", hostile = true, player = true, race = "Orc", class = "WARRIOR" }
  MOCK.event("PLAYER_DEAD")
  MOCK.target = nil
  local pvp = journeyHas("death", "Grukk, Orc Warrior")
  check(pvp and pvp.pvp, "a death to another player says who they were")
  MOCK.event("RESURRECT_REQUEST", "Ann")
  MOCK.event("PLAYER_ALIVE")
  check(journeyHas("rez", "Ann") and j.people.Ann and j.people.Ann.rez == 1, "a resurrection names who raised you")
  MOCK.tradeName = "Ann"
  MOCK.event("TRADE_SHOW")
  MOCK.event("UI_INFO_MESSAGE", 0, "Trade complete.")
  check(journeyHas("trade", "Ann"), "a first trade with someone")
  MOCK.event("CHAT_MSG_TEXT_EMOTE", "Ann waves at you.", "Ann")
  MOCK.event("CHAT_MSG_TEXT_EMOTE", "Ann waves at you.", "Ann")
  local waves = 0
  for _, e in ipairs(j.events) do if e.k == "emote" then waves = waves + 1 end end
  check(waves == 1, "a wave is written once a day per person")
  MOCK.event("CHAT_MSG_TEXT_EMOTE", "Max Deadlift thanks Takria Doyouknow.", "Max Deadlift")
  check(not journeyHas("emote", "Doyouknow") and not j.people["Max Deadlift"], "an emote at someone else is not about you")
  check(MOCK.ns.journey.tales.aimedAtYou("Bo bows before you.") and MOCK.ns.journey.tales.aimedAtYou("Bo admires your hat."),
    "an emote that says you or your is about you")
  MOCK.guild = "Dawn Watch"
  MOCK.event("PLAYER_GUILD_UPDATE")
  check(journeyHas("guild", "Dawn Watch"), "joining a guild")
  -- a crafting session
  MOCK.trade = { line = "Blacksmithing", rank = 48, max = 75, recipes = {} }
  MOCK.event("TRADE_SKILL_SHOW")
  MOCK.event("CHAT_MSG_LOOT", "You create: |cffffffff|Hitem:2862::::::::|h[Rough Sharpening Stone]|h|rx3.")
  MOCK.event("CHAT_MSG_LOOT", "You create: |cffffffff|Hitem:2862::::::::|h[Rough Sharpening Stone]|h|r.")
  MOCK.event("CHAT_MSG_SKILL", "Your skill in Blacksmithing has increased to 50.")
  MOCK.event("TRADE_SKILL_CLOSE")
  MOCK.trade = nil
  local craft = journeyHas("craft", "the anvil")
  check(craft and craft.s:find("4 Rough Sharpening Stone", 1, true) and craft.d == "Blacksmithing 49 to 50",
    "a crafting session is one moment (" .. tostring(craft and craft.s) .. ")")
  check(journeyHas("skill", "Blacksmithing reached 50"), "a profession milestone")
  -- the auction house: a visit, two sales, the mailbox, an expired lot
  MOCK.openAuction()
  MOCK.event("AUCTION_HOUSE_AUCTION_CREATED", 1)
  MOCK.event("AUCTION_HOUSE_AUCTION_CREATED", 2)
  MOCK.setMoney(14800)
  MOCK.closeAuction()
  check(journeyHas("auction", "Your first auction"), "a first auction house visit")
  MOCK.event("CHAT_MSG_SYSTEM", "A buyer has been found for your auction of Linen Cloth.")
  MOCK.event("CHAT_MSG_SYSTEM", "A buyer has been found for your auction of Wool Cloth.")
  check(journeyHas("sold", "Buyers snapped up your Linen Cloth and Wool Cloth"), "sales close together are one moment")
  MOCK.event("MAIL_SHOW")
  MOCK.setMoney(19800)
  MOCK.event("MAIL_CLOSED")
  check(journeyHas("gold", "50s"), "the mailbox gold from sales")
  MOCK.event("CHAT_MSG_SYSTEM", "Your auction of Copper Bar has expired.")
  check(journeyHas("expired", "Copper Bar"), "an expired auction")
  -- a quest given up
  MOCK.event("QUEST_ACCEPTED", 47)
  table.remove(MOCK.questLog, 3)
  MOCK.event("QUEST_LOG_UPDATE")
  MOCK.event("QUEST_REMOVED", 47)
  MOCK.advance(3)
  check(journeyHas("abandon", "Gold Dust Exchange"), "a quest given up is remembered")
  -- the pages
  click(win(), "Trophies")
  for _, t in ipairs({ "THE LEDGER", "Honorable kills", "AT THE WORKBENCH", "THE AUCTION HOUSE", "DUNGEON RUNS", "BATTLEFIELDS",
    "Rough Sharpening Stone" }) do
    check(questText(win(), t), "the Trophies page has " .. t)
  end
  click(win(), "Companions")
  check(questText(win(), "FRIENDS AND STRANGERS") and questText(win(), "one resurrection, one trade"), "friends are remembered")
  click(win(), "Story")
  click(win(), "Fortunes")
  check(questText(win(), "Buyers snapped up") and not questText(win(), "Bested Bo"), "the Fortunes filter")
  click(win(), "Fellowship")
  check(questText(win(), "Dawn Watch"), "the Fellowship filter")
  click(win(), "Overview")
  check(questText(win(), "Someone brought you back from the dead"), "today's entry tells the MMO moments")
  for _, e in ipairs(j.events) do
    check(not e.s:find("[^\32-\126]") and not e.s:find("%%%a"), "moments are ASCII with no template left: " .. e.s)
  end
end

-- Journey wilds: mining, herbs, skinning and fishing. A gathering cast and its loot lines make a
-- haul: the first of a kind, a new material, a rare find, the tenth and a long session are moments,
-- the Trophies page counts them and the chapter's prose mentions them.
function S.journeyWilds()
  MOCK.mapInfo = STATS_MAPS
  MOCK.spells[2575], MOCK.spells[7620] = "Mining", "Fishing"
  MOCK.lootItems[2770] = { name = "Copper Ore", quality = 1 }
  MOCK.lootItems[774] = { name = "Malachite", quality = 2 }
  MOCK.lootItems[6291] = { name = "Raw Brilliant Smallfish", quality = 1 }
  MOCK.lootItems[6351] = { name = "Dented Crate", quality = 1 }
  S.login()
  MOCK.advance(3)
  local J = MOCK.ns.journey
  local j = LevelingCodexCharDB.journey
  local function loot(id, name, n)
    MOCK.event("CHAT_MSG_LOOT", "You receive loot: |cffffffff|Hitem:" .. id .. "::::::::|h[" .. name .. "]|h|r" .. (n and ("x" .. n) or "") .. ".")
  end
  local function mine(withGem)
    MOCK.event("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", 2575)
    loot(2770, "Copper Ore", 2)
    if withGem then loot(774, "Malachite") end
    MOCK.advance(3.5)
  end
  if MOCK.minimal then -- no spell or loot events: the page still draws
    slash("")
    click(win(), "Journey")
    click(win(), "Trophies")
    check(questText(win(), "IN THE WILDS"), "the Trophies page has the wilds in the minimal client")
    return
  end
  loot(2770, "Copper Ore") -- loot with no gathering cast first is no vein
  MOCK.advance(3.5)
  check(J.wilds.count("mining") == 0, "loot without a gathering cast counts nothing")
  mine()
  check(J.wilds.count("mining") == 1 and journeyHas("mine", "Copper Ore"), "the first vein is a moment")
  mine(true)
  check(journeyHas("mine", "Malachite") and j.wilds.mining.best.name == "Malachite", "a rare find is a moment and the best find")
  for _ = 3, 10 do mine() end
  local tenth
  for _, e in ipairs(j.events) do if e.k == "mine" and e.d == "10 veins" then tenth = e end end
  check(J.wilds.count("mining") == 10 and tenth, "the tenth vein is a milestone")
  check(j.wilds.mining.items["Copper Ore"] == 20, "the ore is counted (" .. tostring(j.wilds.mining.items["Copper Ore"]) .. ")")
  MOCK.advance(601)
  check(journeyHas("mine", "10 veins in a row") or (function()
    for _, e in ipairs(j.events) do if e.k == "mine" and e.d and e.d:find("in a row") then return true end end
  end)(), "a long session is told when it ends")
  -- fishing: a catch per cast, a new fish, something odd from the water
  MOCK.event("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", 7620)
  loot(6291, "Raw Brilliant Smallfish")
  MOCK.advance(3.5)
  check(J.wilds.count("fishing") == 1 and journeyHas("fish", "Raw Brilliant Smallfish"), "the first catch is a moment")
  MOCK.event("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", 7620)
  loot(6351, "Dented Crate")
  MOCK.advance(3.5)
  check(journeyHas("fish", "Dented Crate"), "something odd from the water is a moment")
  -- the prose and the Trophies page
  local prose = J.lore.chapterProse(MOCK.level, j.events, nil, true)
  check(prose:find("vein", 1, true) and prose:find("fish", 1, true), "the chapter's prose tells the gathering and the fishing: " .. prose)
  slash("")
  click(win(), "Journey")
  click(win(), "Trophies")
  check(questText(win(), "IN THE WILDS") and questText(win(), "Veins mined") and questText(win(), "Best find: Malachite"),
    "the Trophies page has the wilds")
  click(win(), "Story")
  click(win(), "Latest")
  click(win(), "Fortunes")
  local veins = findButton(win(), function(l) return l:find("^Fold Worked the veins") ~= nil end)
  check(veins, "a day of mining folds into one line")
  veins:Click()
  check(questText(win(), "Malachite"), "the Fortunes filter keeps gathering, and the fold opens")
  for _, e in ipairs(j.events) do check(not e.s:find("[^\32-\126]") and not e.s:find("%%%a"), "moments are plain: " .. e.s) end
end

-- Journey voice: a first and last name, the narrator, traits and the epithet; the Story turns a
-- level per spread.
function S.journeyVoice()
  MOCK.mapInfo = STATS_MAPS
  S.login()
  MOCK.advance(3)
  local J = MOCK.ns.journey
  local j = LevelingCodexCharDB.journey
  local first, last = J.voice.names()
  check(first == "Tester" and last == nil, "a name without a surname reads as a first name")
  -- Forever: UnitFullName gives name, surname, whatever the nameplate setting says
  local savedFull, savedPI = _G.UnitFullName, _G.C_PlayerInfo
  rawset(_G, "C_PlayerInfo", setmetatable({ ShouldDisplaySurname = function() return false end }, { __index = savedPI }))
  rawset(_G, "UnitFullName", function(unit) if unit == "player" then return "Tester", "Brightwood" end end)
  check(select(2, J.voice.names()) == "Brightwood", "Forever's UnitFullName surname is read")
  if GetRealmName then
    rawset(_G, "UnitFullName", function(unit) if unit == "player" then return "Tester", GetRealmName() end end)
    check(select(2, J.voice.names()) ~= GetRealmName(), "a realm in UnitFullName is not a surname")
  end
  rawset(_G, "UnitFullName", savedFull)
  rawset(_G, "C_PlayerInfo", savedPI)
  check(J.voice.setSurname("Ashford") and select(2, J.voice.names()) == "Ashford", "a last name can be set")
  check(not J.voice.setSurname("Ash<ford>"), "a last name is letters only")
  check(J.voice.epithet(j) == nil or type(J.voice.epithet(j)) == "string", "the epithet is a word or nothing")
  for i = 1, 3 do
    MOCK.level = MOCK.level + 1
    MOCK.event("PLAYER_LEVEL_UP", MOCK.level)
    MOCK.event("QUEST_TURNED_IN", 176, 100, 0)
    MOCK.advance(2.1)
  end
  slash("")
  click(win(), "Journey")
  check(questText(win(), "TESTER ASHFORD"), "the cover carries the full name")
  click(win(), "Story")
  check(questText(win(), "CHAPTER " .. J.roman(MOCK.level)), "the Story opens on your chapter")
  click(win(), "< Previous chapter")
  check(questText(win(), "CHAPTER " .. J.roman(MOCK.level - 1)), "Previous turns back a level")
  click(win(), "Next chapter >")
  check(questText(win(), "CHAPTER " .. J.roman(MOCK.level)), "Next turns forward again")
  click(win(), "Contents")
  check(questText(win(), "CONTENTS") and findButton(win(), function(l) return l == "Chapter level " .. (MOCK.level - 2) end),
    "the contents list every chapter")
  findButton(win(), function(l) return l == "Chapter level " .. (MOCK.level - 2) end):Click()
  check(questText(win(), "CHAPTER " .. J.roman(MOCK.level - 2)), "a chapter in the contents opens it")
  -- the narrator changes the voice, and each voice reads differently
  click(win(), "Contents")
  local seen = {}
  for _, label in ipairs({ "Chronicler", "Fireside", "Bard" }) do
    click(win(), label)
    check(J.voice.style() == label:lower():gsub("chronicler", "chronicle"), "the narrator is " .. label)
    seen[J.lore.preface(j, { className = "Warrior", race = "Human", totals = {} })] = true
  end
  local n = 0
  for _ in pairs(seen) do n = n + 1 end
  check(n == 3, "the three narrators tell the preface three ways")
  check(J.lore.preface(j, { className = "Warrior", race = "Human", totals = {} }):find("Ashford", 1, true), "the preface uses the last name")
  click(win(), "Set last name")
  local copy = _G.LevelingCodexCopy
  check(copy and copy:IsShown(), "Set last name opens the box")
  copy.edit:SetText("-")
  click(copy, "Save name")
  check(select(2, J.voice.names()) == nil, "a dash means no last name")
  for _, e in ipairs(j.events) do check(not e.s:find("[^\32-\126]") and not e.s:find("%%%a"), "moments are plain: " .. e.s) end
end

-- Journey: chapter prose reads the chapter (named quests, killers, close calls, gold, pace, the clock,
-- finds) and neighbouring chapters don't read alike; every line is filled, plain and grammatical.
function S.journeyProse()
  MOCK.mapInfo = STATS_MAPS
  S.login()
  MOCK.advance(3)
  local J = MOCK.ns.journey
  local base = J.now() - 20 * 86400
  local function ev(l, k, t, extra)
    local e = { t = base + l * 86400 + t, k = k, l = l, m = 1429, x = 50, y = 50, s = "Did a thing in Elwynn Forest" }
    for key, v in pairs(extra or {}) do e[key] = v end
    return e
  end
  local chapters = {
    [20] = { ev(20, "level", 0, { s = "Reached level 20 in Elwynn Forest" }), ev(20, "quest", 100, { d = "Quest: The Fargodeep Mine" }),
      ev(20, "quest", 200, { d = "Quest: Wolves Across the Border" }), ev(20, "death", 300, { who = "Hogger" }),
      ev(20, "upgrade", 400, { s = "Swapped an old belt for a Studded Belt", iq = 2 }) },
    [21] = { ev(21, "level", 0, { s = "Level 21 in Elwynn Forest" }), ev(21, "chain", 100, { d = "Quest: The Collector" }),
      ev(21, "close", 200, { who = "Princess", pct = 6 }), ev(21, "first", 300, { s = "Found your first blue: a Lucky Charm" }) },
    [22] = { ev(22, "level", 0, { s = "Level 22 in Elwynn Forest" }), ev(22, "boss", 100, { who = "Van Cleef", s = "Defeated Van Cleef in the Deadmines" }),
      ev(22, "dungeon", 50), ev(22, "pal", 60, { who = "Ann" }), ev(22, "pal", 61, { who = "Bo" }) },
    [23] = { ev(23, "level", 0, { s = "Level 23 in Elwynn Forest" }), ev(23, "death", 100, { who = "Ogre" }), ev(23, "death", 200, { who = "Gnoll" }),
      ev(23, "death", 300, { who = "Murloc" }), ev(23, "wipe", 400) },
    [24] = { ev(24, "level", 0, { s = "Level 24 in Elwynn Forest" }), ev(24, "home", 100, { s = "Made Goldshire your home" }),
      ev(24, "milestone", 200, { s = "Turned in your 100th quest" }), ev(24, "abandon", 300) },
  }
  local stats = LevelingCodexCharDB.stats
  if type(stats) == "table" and type(stats.levels) == "table" then
    stats.levels[20] = { seconds = 7200, xp = 1000, questXP = 800, killXP = 200, rested = 0, quests = 1, kills = 12, deaths = 1, goldIn = 50000, goldOut = 10000 }
    stats.levels[21] = { seconds = 3600, xp = 1000, questXP = 100, killXP = 900, rested = 400, quests = 14, kills = 160, deaths = 0, goldIn = 0, goldOut = 30000 }
    stats.levels[22] = { seconds = 9000, xp = 1000, questXP = 500, killXP = 500, rested = 0, quests = 5, kills = 40, deaths = 0 }
    stats.levels[23] = { seconds = 5000, xp = 1000, questXP = 500, killXP = 500, rested = 0, quests = 3, kills = 20, deaths = 3 }
  end
  local seen, firsts = {}, {}
  for l = 20, 24 do
    local rec = MOCK.ns.stats.levelRecord(l)
    local prose = J.lore.chapterProse(l, chapters[l], rec, l == 24)
    check(prose ~= "" and not prose:find("%%%a") and not prose:find("[^\32-\126]"), "chapter " .. l .. " prose is filled and plain")
    check(not prose:find(" were one ") and not prose:find("One quest were") and not prose:find("[^%d]1 quests"), "chapter " .. l .. " prose is grammatical")
    check(not seen[prose], "chapter " .. l .. " reads differently from the others")
    seen[prose] = true
    firsts[prose:match("^[^.]+")] = true
  end
  local p20 = J.lore.chapterProse(20, chapters[20], MOCK.ns.stats.levelRecord(20), false)
  check(p20:find("Hogger", 1, true), "a fall names its killer: " .. p20)
  local p21 = J.lore.chapterProse(21, chapters[21], MOCK.ns.stats.levelRecord(21), false)
  check(p21:find("The Collector", 1, true) and p21:find("Princess", 1, true), "a finished chain and a close call are named: " .. p21)
  local p22 = J.lore.chapterProse(22, chapters[22], MOCK.ns.stats.levelRecord(22), false)
  check(p22:find("Van Cleef", 1, true), "a boss is named: " .. p22)
  -- neighbouring chapters that look alike still read differently, in every voice, and the wider noticing works
  local Vo = J.voice
  local before = J.data().voice
  local look = {}
  for l = 40, 47 do
    local t = base + l * 3600
    look[l] = { { t = t, k = "level", l = l, m = 1429, x = 50, y = 50, s = "Level " .. l },
      { t = t + 100, k = "quest", l = l, m = 1429, x = 50, y = 50, s = "Did a thing", d = "Quest: Wolves Across the Border", q = 33 },
      { t = t + 200, k = "quest", l = l, m = 1429, x = 50, y = 50, s = "Did a thing", d = "Quest: The Fargodeep Mine", q = 62 },
      { t = t + 300, k = "dungeon", l = l, m = 1429, x = 50, y = 50, s = "Ventured into the Deadmines", who = "The Deadmines" },
      { t = t + 400, k = "wipe", l = l, m = 1429, x = 50, y = 50, s = "Wiped", who = "Rhahk'Zor" },
      { t = t + 500, k = "boss", l = l, m = 1429, x = 50, y = 50, s = "Defeated Rhahk'Zor", who = "Rhahk'Zor" } }
  end
  local events = J.data().events
  local added = {}
  for l = 40, 48 do
    local t = base + l * 3600
    local e1 = { t = t, k = "level", l = l, m = 1429, x = 50, y = 50, s = "Level " .. l }
    local e2 = { t = t + 1, k = "quest", l = l - 1, m = 1429, x = 50, y = 50, s = "Done", d = "Quest: The Final Step", q = 99 }
    events[#events + 1] = e1; events[#events + 1] = e2
    added[#added + 1] = e1; added[#added + 1] = e2
  end
  local finalStep, wipeWin = false, false
  for _, style in ipairs(Vo.STYLES) do
    Vo.setStyle(style)
    local prevFirst
    for l = 40, 47 do
      local prose = J.lore.chapterProse(l, look[l], nil, false)
      check(prose ~= "" and not prose:find("%%%a") and not prose:find("[^\32-\126]"), style .. " chapter " .. l .. " is filled and plain: " .. prose)
      local first = prose:match("^[^.!]+")
      check(first ~= prevFirst, style .. " chapters " .. (l - 1) .. " and " .. l .. " open differently: " .. tostring(first))
      prevFirst = first
      if prose:find("The Final Step", 1, true) then finalStep = true end
      if prose:find("Rhahk'Zor", 1, true) then wipeWin = true end
    end
  end
  check(finalStep, "a chapter can end on the quest that brought the next level")
  -- a pool turns through every line (a step of 7 into a pool of 7 used to land on the same line each level)
  Vo.setStyle("fireside")
  local turned, nturned = {}, 0
  for l = 1, 7 do
    local t = Vo.tell({ fireside = { "a", "b", "c", "d", "e", "f", "g" } }, "pool", l)
    if not turned[t] then turned[t] = true; nturned = nturned + 1 end
  end
  check(nturned == 7, "a pool of seven lines gives seven chapters seven lines (" .. nturned .. ")")
  check(J.story.away(147 * 3600) == "six days" and J.story.away(9 * 86400) == "over a week", "a break reads in days and weeks: "
    .. J.story.away(147 * 3600))
  check(Vo.span(7200) == "two hours" and Vo.span(5400) == "an hour and a half" and Vo.span(2400) == "40 minutes",
    "a stretch of time reads as spoken: " .. Vo.span(5400))
  -- one battleground, one duel: singular every time
  local one = { { t = base + 1, k = "level", l = 33, m = 1429, x = 50, y = 50, s = "Level 33" },
    { t = base + 2, k = "bg", l = 33, m = 1429, x = 50, y = 50, s = "Won Warsong Gulch", d = "Victory", who = "Warsong Gulch" },
    { t = base + 3, k = "quest", l = 33, m = 1429, x = 50, y = 50, s = "Did a thing", d = "Quest: Westfall Stew", q = 36 },
    { t = base + 4, k = "quest", l = 33, m = 1429, x = 50, y = 50, s = "Did a thing", d = "Quest: Westfall Stew", q = 36 } }
  for _, style in ipairs(Vo.STYLES) do
    Vo.setStyle(style)
    for l = 30, 36 do
      for _, e in ipairs(one) do e.l = l end
      local prose = J.lore.chapterProse(l, one, nil, false)
      check(not prose:find("[Oo]ne battles") and not prose:find("[Oo]ne times") and not prose:find("[Oo]ne battleground wins")
        and not prose:find("[Oo]ne battlegrounds"), style .. " one battleground is singular: " .. prose)
      check(not prose:find("Westfall Stew and Westfall Stew", 1, true), style .. " a quest done twice is named once: " .. prose)
    end
  end
  check(wipeWin, "a boss that wiped the party and then fell is told")
  check(Vo.lastError == nil, "the storybook's noticers run without an error: " .. tostring(Vo.lastError))
  for _ = 1, #added do events[#events] = nil end
  J.data().voice = before
  check(MOCK.ns.journeyStoryDebugLines and MOCK.ns.journeyStoryDebugLines()[1]:find("noticers", 1, true), "the story debug line")
end

-- Journey: companions remember what you did together (quests, foes, falls, lands, moments tagged with
-- who was there), each has a page, and you can write a note on them.
function S.journeyCompanions()
  MOCK.mapInfo = STATS_MAPS
  S.login()
  MOCK.advance(3)
  local J = MOCK.ns.journey
  local Co = J.companions
  check(Co.nameText("") == "a stranger" and Co.nameText("Ann") == "Ann", "a name always prints")
  check(Co.nameText("\195\137lya") == "\195\137lya", "a name with letters beyond ASCII keeps them")
  slash("")
  click(win(), "Journey")
  click(win(), "Companions")
  check(questText(win(), "FELLOW ADVENTURERS") and questText(win(), "Nobody has shared the road"), "an empty Companions page draws")
  check(J.pageError == nil, "the Companions page draws without an error: " .. tostring(J.pageError))
  if MOCK.minimal then return end
  local j = LevelingCodexCharDB.journey
  MOCK.party, MOCK.partyMembers = true, { { name = "Ann", level = 5, class = "MAGE" }, { name = "Bo", level = 4, class = "WARRIOR" } }
  MOCK.advance(12)
  check(j.fellows.Ann and j.fellows.Ann.met and j.fellows.Ann.theirLevel == 5, "a companion's first meeting is kept")
  MOCK.event("QUEST_TURNED_IN", 176, 100, 0)
  local q
  for _, e in ipairs(j.events) do if e.q == 176 then q = e end end
  check(q and q.with == "Ann,Bo", "a quest done in a party names who was there (" .. tostring(q and q.with) .. ")")
  check(j.fellows.Ann.quests == 1 and j.fellows.Bo.quests == 1, "the quest counts for each companion")
  MOCK.ns.stats.count("kills", 3)
  MOCK.advance(6)
  check(j.fellows.Ann.kills == 3, "foes felled together are counted (" .. tostring(j.fellows.Ann.kills) .. ")")
  MOCK.event("PLAYER_DEAD")
  check(j.fellows.Bo.deaths == 1, "a fall in their company is counted")
  MOCK.advance(120)
  check(j.fellows.Ann.zones and next(j.fellows.Ann.zones), "the lands walked together are kept")
  slash("")
  slash("")
  click(win(), "Journey")
  click(win(), "Companions")
  for _, t in ipairs({ "FELLOW ADVENTURERS", "Ann", "Bo", "A TRUE COMPANION", "SHARED MOMENTS", "YOUR NOTE", "side by side",
    "with you now", "Lands walked together" }) do
    check(questText(win(), t), "the Companions page has " .. t)
  end
  check(J.pageError == nil, "the Companions page draws without an error: " .. tostring(J.pageError))
  click(win(), "Companion Bo")
  check(Co.chosen() == "Bo", "a row opens that companion's page")
  click(win(), "Note Bo")
  local copy = _G.LevelingCodexCopy
  check(copy and copy:IsShown(), "Write a note opens the box")
  copy.edit:SetText("Steady tank from Lakeshire, owes me a drink")
  check(findButton(copy, function(l) return l == "Save note" end) and not findButton(copy, function(l) return l == "Use this code" end),
    "the note box says Save note, not Use this code")
  click(copy, "Save note")
  check(j.notes.Bo == "Steady tank from Lakeshire, owes me a drink", "the note is kept")
  check(questText(win(), "owes me a drink"), "the note shows on their page")
  check(findButton(win(), function(l) return l == "Note Bo" end), "the note button stays on their page")
  check(Co.setNote("Bo", string.rep("x", 201)) == false and j.notes.Bo, "a note too long is refused")
  check(Co.setNote("Bo", "") == true and j.notes.Bo == nil, "an empty note removes it")
  MOCK.party, MOCK.partyMembers = nil, {}
  MOCK.advance(6)
  click(win(), "Companions")
  check(questText(win(), "Bo") and not questText(win(), "with you now"), "a companion who left is remembered as last seen")
  for _, e in ipairs(j.events) do check(not e.s:find("[^\32-\126]"), "moments are ASCII: " .. e.s) end
end

-- The social side of the Journey: sightings, adding and tagging, whispers, fellowships, bonds, portraits,
-- Codex to Codex (titles, signatures, toasts, cheers), witnesses, campfires, battlegrounds, reunions,
-- faces you miss, anniversaries, forgetting someone and the Fellowships page.
function S.journeySocial()
  MOCK.mapInfo = STATS_MAPS
  S.login()
  MOCK.advance(3)
  local J = MOCK.ns.journey
  local So = J.social
  slash("")
  click(win(), "Journey")
  click(win(), "Companions")
  check(questText(win(), "ADD SOMEONE") and questText(win(), "SEEN ON THE ROAD"), "the Companions page has the social cards")
  check(J.pageError == nil, "the Companions page draws without an error: " .. tostring(J.pageError))
  click(win(), "Fellowships")
  check(questText(win(), "FELLOWSHIPS") and questText(win(), "AWARDS") and questText(win(), "GROUP PORTRAITS"), "an empty Fellowships page draws")
  check(J.pageError == nil, "the Fellowships page draws without an error: " .. tostring(J.pageError))
  slash("add Eve")
  local j = LevelingCodexCharDB.journey
  check(j.people.Eve and j.people.Eve.added, "/codex add Name puts them in the book")
  if MOCK.minimal then return end
  -- sightings
  MOCK.units.nameplate1 = { name = "Cara", class = "PRIEST", level = 8, guild = "Dawn" }
  MOCK.units.nameplate2 = { name = "Zed", friend = false, class = "ROGUE" }
  MOCK.event("NAME_PLATE_UNIT_ADDED", "nameplate1")
  MOCK.event("NAME_PLATE_UNIT_ADDED", "nameplate2")
  check(j.sighted.Cara and j.sighted.Cara.n == 1 and j.sighted.Cara.d == 1 and j.sighted.Cara.c == "PRIEST", "a friendly player nearby is pencilled in")
  check(j.sighted.Zed == nil, "a hostile player is not pencilled in")
  MOCK.resting = true
  MOCK.units.nameplate3 = { name = "Dax" }
  MOCK.event("NAME_PLATE_UNIT_ADDED", "nameplate3")
  check(j.sighted.Dax == nil, "no new names while resting in a town")
  MOCK.resting = nil
  MOCK.units.nameplate3 = nil
  slash("")
  slash("")
  click(win(), "Journey")
  click(win(), "Companions")
  check(questText(win(), "Cara") and questText(win(), "seen on 1 day"), "SEEN ON THE ROAD lists Cara")
  click(win(), "Companion Cara")
  check(J.companions.chosen() == "Cara" and questText(win(), "BOND: STRANGER"), "a pencilled name opens a page with its bond")
  click(win(), "Tag Friend")
  check(j.tags.Cara and j.tags.Cara.Friend and So.inBook("Cara"), "a tag puts them in the book")
  click(win(), "Entry Cara")
  local copy = _G.LevelingCodexCopy
  copy.edit:SetText("Healed me through the Fargodeep mine")
  click(copy, "Save entry")
  check(j.diary.Cara and j.diary.Cara[1].s == "Healed me through the Fargodeep mine", "a dated entry is kept")
  check(questText(win(), "Fargodeep mine"), "the entry shows on their page")
  -- the unit menus stay the game's: an addon's entries there tainted CloseMenus, and Forever then
  -- blocked SetPreferredGamepadInteractTarget at a trainer ("LevelingCodex_Journey has been blocked")
  check(next(MOCK.menus) == nil, "the Codex adds nothing to the game's unit menus")
  check(not questText(win(), "Add to my journey"), "the page no longer points at a menu entry")
  -- whispers: spam gets no reply and counts for nothing
  MOCK.event("CHAT_MSG_WHISPER", "cheap gold", "Spammer-Realm")
  check(j.people.Spammer == nil, "a whisper you never answered is not a conversation")
  MOCK.event("CHAT_MSG_WHISPER", "hi there", "Gil-Realm")
  MOCK.event("CHAT_MSG_WHISPER_INFORM", "hello!", "Gil-Realm")
  check(j.people.Gil and j.people.Gil.whispers == 1, "a whispered conversation counts")
  local found
  for _, e in ipairs(j.events) do if e.k == "whisper" and e.who == "Gil" then found = e end end
  check(found, "the first conversation is a moment")
  -- a party: the Codex says hello, a fellowship forms, the bond grows
  MOCK.ns.db().journeyScreenshots = true
  MOCK.party, MOCK.partyMembers = true, { { name = "Ann", level = 5, class = "MAGE" }, { name = "Bo", level = 4, class = "PRIEST" } }
  MOCK.addonSent = {}
  MOCK.event("GROUP_ROSTER_UPDATE")
  MOCK.advance(6)
  local hi
  for _, m in ipairs(MOCK.addonSent) do if m.prefix == "LevCodexJ" and m.text:find("^HI;1;") then hi = m end end
  check(hi and hi.channel == "PARTY" and hi.text:find("Ann=") and hi.text:find("Bo="), "joining a party says hello to their Codex")
  MOCK.event("CHAT_MSG_ADDON", "LevCodexJ", "HI;1;the Wanderer;14;312;22;Tester=3:2", "PARTY", "Ann-Realm")
  check(j.people.Ann and j.people.Ann.codex and j.people.Ann.codex.ep == "the Wanderer" and j.people.Ann.codex.bond == 3,
    "their journal title and their bond with you are kept")
  MOCK.advance(1800, 1)
  local key = "Ann,Bo"
  check(j.fellowships[key] and j.fellowships[key].formed, "the same party for half an hour becomes a fellowship")
  local fe
  for _, e in ipairs(j.events) do if e.k == "fellowship" then fe = e end end
  check(fe and fe.with == key, "the fellowship's birth is a moment naming them")
  MOCK.advance(1800, 1)
  check(j.bonds.Ann == 3, "an hour together makes an ally (" .. tostring(j.bonds.Ann) .. ")")
  local bond
  for _, e in ipairs(j.events) do if e.k == "bond" and e.who == "Ann" then bond = e end end
  check(bond, "the bond growing is a moment")
  MOCK.event("QUEST_TURNED_IN", 176, 100, 0)
  check(j.fellowships[key].quests == 1, "a quest done together counts for the fellowship")
  -- a group portrait and a cheer for the party
  MOCK.addonSent = {}
  MOCK.level = 6
  MOCK.event("PLAYER_LEVEL_UP", 6)
  MOCK.advance(1)
  check(#j.portraits >= 1 and #j.portraits[#j.portraits].who == 2, "a level gained in a party is a group portrait")
  check((MOCK.screenshots or 0) >= 1, "the portrait takes a screenshot when that is on")
  local lv
  for _, m in ipairs(MOCK.addonSent) do if m.text == "LV;6" then lv = m end end
  check(lv, "your level-up is told to the party's Codex")
  -- a level their party frame doesn't show is refused (a spoofed or spammed cheer)
  MOCK.event("CHAT_MSG_ADDON", "LevCodexJ", "LV;30", "PARTY", "Ann")
  check(not journeyHas("cheer", "level 30"), "a cheer for a level Ann isn't is ignored")
  MOCK.partyMembers[1].level = 7
  MOCK.event("CHAT_MSG_ADDON", "LevCodexJ", "LV;7", "PARTY", "Ann")
  local cheer
  for _, e in ipairs(j.events) do if e.k == "cheer" and e.who == "Ann" then cheer = e end end
  check(cheer and cheer.s:find("level 7"), "a companion's level-up is a cheer in your journal")
  -- sign my journal
  slash("")
  slash("")
  click(win(), "Journey")
  click(win(), "Companions")
  click(win(), "Companion Ann")
  check(questText(win(), "keeps a Codex journal too") and questText(win(), "WHERE YOU MET"), "their page shows their journal and where you met")
  MOCK.addonSent = {}
  click(win(), "Sign Ann")
  check(MOCK.addonSent[1] and MOCK.addonSent[1].text == "SQ;Ann", "Ask to sign sends the request")
  MOCK.event("CHAT_MSG_ADDON", "LevCodexJ", "SG;Tester;Best tank in Elwynn", "PARTY", "Bo")
  check(j.signatures.Bo == nil, "a signature nobody asked for is ignored")
  MOCK.event("CHAT_MSG_ADDON", "LevCodexJ", "SG;Tester;Best mage in Elwynn; truly", "PARTY", "Ann")
  check(j.signatures.Ann and j.signatures.Ann[1].s == "Best mage in Elwynn; truly", "the signature is kept")
  -- the asker hears whether the request arrived; the button rests a minute between asks
  MOCK.addonSent = {}
  click(win(), "Sign Ann")
  check(#MOCK.addonSent == 0, "asking twice within a minute sends nothing (" .. tostring(MOCK.addonSent[1] and MOCK.addonSent[1].text) .. ")")
  local signB = findButton(win(), function(l) return l == "Sign Ann" end)
  check(signB and (signB.GetText and tostring(signB:GetText()) or ""):find("Again in", 1, true),
    "the button rests and says when (" .. tostring(signB and signB.GetText and signB:GetText()) .. ")")
  MOCK.advance(61)
  click(win(), "Sign Ann")
  MOCK.event("CHAT_MSG_ADDON", "LevCodexJ", "QA;Tester", "PARTY", "Ann")
  check(J.social.signState("Ann") == "seen" and questText(win(), "has your request"), "Ann's Codex says it has the request")
  MOCK.addonSent = {}
  MOCK.advance(61)
  click(win(), "Sign Ann")
  MOCK.advance(7)
  check(J.social.signState("Ann") == "waiting", "asking again waits for an answer")
  MOCK.event("CHAT_MSG_ADDON", "LevCodexJ", "SG;Tester;Second line", "PARTY", "Ann")
  check(MOCK.addonSent[#MOCK.addonSent].text == "GA;Ann", "a signature is answered so the signer knows it arrived")
  -- a request: the card opens the box with a line ready
  local toastCard = _G.LevelingCodexToast
  MOCK.addonSent = {}
  MOCK.advance(25)
  MOCK.event("CHAT_MSG_ADDON", "LevCodexJ", "SQ;Tester", "PARTY", "Bo")
  check(MOCK.addonSent[1] and MOCK.addonSent[1].text == "QA;Bo", "a request is answered at once")
  MOCK.advance(4)
  check(toastCard and toastCard:IsShown() and questText(toastCard, "ASKS FOR A LINE") and questText(toastCard, "Click to write your line"),
    "the request card says what clicking does")
  copy:Hide()
  toastCard:GetScript("OnMouseUp")(toastCard, "LeftButton")
  check(copy:IsShown() and questText(copy, "Sign it") and questText(copy, "asked you to write"), "clicking the card opens the signing box")
  copy:Hide()
  click(win(), "Companion Bo")
  check(questText(win(), "asked you to sign their journal"), "their page shows the request")
  MOCK.addonSent = {}
  click(win(), "Write in Bo's journal")
  check(copy:IsShown(), "Write your line opens the box")
  click(copy, "Sign it")
  check(MOCK.addonSent[1] and MOCK.addonSent[1].text:find("^SG;Bo;"), "signing sends your line")
  check(journeyHas("signed", "Signed Bo's journal"), "the signer's journal keeps the line")
  check(j.wrote.Bo and j.wrote.Bo[1], "and remembers what you wrote")
  MOCK.event("CHAT_MSG_ADDON", "LevCodexJ", "GA;Tester", "PARTY", "Bo")
  check(J.social.acks["GA:bo"] == nil, "Bo's answer confirms the line arrived")
  MOCK.addonSent = {}
  MOCK.event("CHAT_MSG_ADDON", "LevCodexJ", "TS;Tester", "PARTY", "Bo")
  MOCK.event("CHAT_MSG_ADDON", "LevCodexJ", "TS;Tester", "PARTY", "Bo")
  check(MOCK.addonSent[1] and MOCK.addonSent[1].text == "TA;Bo", "a toast is answered")
  local toasts = 0
  for _, e in ipairs(j.events) do if e.k == "toast" then toasts = toasts + 1 end end
  check(toasts == 1 and j.people.Bo.toasts == 1, "a toast is written once an hour")
  -- raising one: both journals keep it, and the answer confirms it
  MOCK.addonSent = {}
  click(win(), "Companion Ann")
  click(win(), "Toast Ann")
  check(MOCK.addonSent[1] and MOCK.addonSent[1].text == "TS;Ann", "Raise a toast sends it")
  check(journeyHas("toast", "Ann"), "the toast you raise goes in your journal too")
  MOCK.event("CHAT_MSG_ADDON", "LevCodexJ", "TA;Tester", "PARTY", "Ann")
  check(J.social.acks["TA:ann"] == nil, "Ann's answer confirms the toast arrived")
  -- Forever senders carry surnames: "Ann Rowan" answers for the Ann of your party frame
  MOCK.advance(700)
  MOCK.addonSent = {}
  click(win(), "Toast Ann")
  check(MOCK.addonSent[1] and MOCK.addonSent[1].text == "TS;Ann", "a second toast after ten minutes")
  MOCK.event("CHAT_MSG_ADDON", "LevCodexJ", "TA;Tester Strife", "PARTY", "Ann Rowan-Realm")
  check(J.social.acks["TA:ann"] == nil, "an answer from a sender with a surname confirms the toast")
  MOCK.chat = {}
  MOCK.advance(8)
  check(not chatHas("No answer from"), "no 'no answer' line for a surnamed sender")
  MOCK.addonSent = {}
  MOCK.event("CHAT_MSG_ADDON", "LevCodexJ", "TS;Tester Strife", "PARTY", "Bo Lark-Realm")
  check(MOCK.addonSent[1] and MOCK.addonSent[1].text == "TA;Bo" and MOCK.addonSent[1].channel ~= "WHISPER",
    "a surnamed toast is answered to the party name")
  -- thanks: sent, answered, received
  MOCK.addonSent = {}
  click(win(), "Thank Ann")
  check(MOCK.addonSent[1] and MOCK.addonSent[1].text:find("^TY;Ann;"), "Thank them sends the thanks (" .. tostring(MOCK.addonSent[1] and MOCK.addonSent[1].text) .. ")")
  check(journeyHas("thanks", "Ann") and j.people.Ann.thanksGiven == 1, "your thanks go in your journal")
  MOCK.event("CHAT_MSG_ADDON", "LevCodexJ", "YA;Tester", "PARTY", "Ann")
  check(J.social.acks["YA:ann"] == nil, "Ann's answer confirms the thanks arrived")
  MOCK.addonSent = {}
  MOCK.event("CHAT_MSG_ADDON", "LevCodexJ", "TY;Tester;rez", "PARTY", "Bo")
  check(MOCK.addonSent[1] and MOCK.addonSent[1].text == "YA;Bo", "thanks are answered")
  check(journeyHas("thanks", "Bo") and journeyHas("thanks", "the resurrection") and j.people.Bo.thanksGot == 1, "thanks received are written")
  -- memories: one you shared, sent into their book
  local bossDown = J.add("boss", "Felled Hogger with friends", "Boss", { who = "Hogger" })
  check(bossDown and bossDown.with and bossDown.with:find("Ann"), "a boss in the party is a shared moment")
  slash("")
  slash("")
  click(win(), "Journey")
  click(win(), "Companions")
  click(win(), "Companion Ann")
  MOCK.addonSent = {}
  click(win(), "Memory Ann")
  check(MOCK.addonSent[1] and MOCK.addonSent[1].text:find("^MM;Ann;boss;%d+;%d+;Felled Hogger"), "Share a memory sends the best shared moment ("
    .. tostring(MOCK.addonSent[1] and MOCK.addonSent[1].text) .. ")")
  local again
  for _, e in ipairs(J.social.memories("Ann")) do if e == bossDown then again = true end end
  check(j.people.Ann.memGiven == 1 and not again, "a sent memory is not offered again")
  MOCK.addonSent = {}
  MOCK.event("CHAT_MSG_ADDON", "LevCodexJ", "MM;Tester;run;5;2;Cleared the Deadmines; barely", "PARTY", "Ann")
  MOCK.event("CHAT_MSG_ADDON", "LevCodexJ", "MM;Tester;run;5;2;Cleared the Deadmines; barely", "PARTY", "Ann")
  check(MOCK.addonSent[1] and MOCK.addonSent[1].text == "MA;Ann", "a memory is answered")
  local mems = 0
  for _, e in ipairs(j.events) do if e.k == "memory" then mems = mems + 1 end end
  check(mems == 1 and J.social.receivedMemories("Ann")[1].s == "Cleared the Deadmines; barely", "a memory is kept once, semicolons and all")
  click(win(), "Companion Ann")
  check(questText(win(), "THEIR MEMORIES OF YOU") and questText(win(), "Between your journals"), "their page shows the memories and the record")
  -- a death: who saw it, who tried to save you
  -- Forever hides other players' casts: a secret spell ID is passed over without an error
  MOCK.event("UNIT_SPELLCAST_SUCCEEDED", "party2", "cast", MOCK.SECRET)
  check(not J.social.isHeal(MOCK.SECRET), "a secret spell is not a heal")
  check(not J.social.errored, "a secret cast from a party member raises no error")
  MOCK.spells[2061] = "Flash Heal"
  MOCK.event("UNIT_SPELLCAST_SUCCEEDED", "party2", "cast", 2061)
  MOCK.event("PLAYER_DEAD")
  MOCK.advance(1)
  local death
  for _, e in ipairs(j.events) do if e.k == "death" then death = e end end
  check(death and death.saw and death.saw:find("Ann") and death.saw:find("Cara"), "the death names who saw it (" .. tostring(death and death.saw) .. ")")
  check(death and death.tried == "Bo" and j.people.Bo.saved == 1, "a healer in the party tried to save you")
  check(death and death.d and death.d:find("tried to save you"), "the moment says so")
  MOCK.dead = nil
  -- a campfire and a battleground
  local camp = J.add("camp", "Made camp", "Campfire")
  check(camp.with and camp.with:find("Cara") and j.people.Cara and j.people.Cara.camp == 1, "campfire company is kept")
  MOCK.bgScores = { { name = "Hal", faction = 1, class = "PALADIN" }, { name = "Ivo", faction = 0, class = "SHAMAN" } }
  J.add("bg", "Won Warsong Gulch", "Battleground")
  check(j.sighted.Hal and j.sighted.Hal.bgw == 1 and j.sighted.Ivo and j.sighted.Ivo.bgv == 1, "battleground allies and foes are pencilled in")
  -- a trade read from both sides accepting
  MOCK.tradeName = "Jo"
  MOCK.event("TRADE_SHOW")
  MOCK.event("TRADE_ACCEPT_UPDATE", 1, 1)
  MOCK.event("TRADE_CLOSED")
  MOCK.advance(1)
  check(j.people.Jo and j.people.Jo.trades == 1, "a trade both sides accepted counts")
  -- a reunion after days apart
  MOCK.party, MOCK.partyMembers = nil, {}
  MOCK.event("GROUP_ROSTER_UPDATE")
  local old = J.now() - 3 * 86400
  j.fellows.Ann.last, j.sighted.Ann.l, j.people.Ann.last, j.people.Ann.met, j.trace.Ann.last = old, old, old, old, old
  MOCK.party, MOCK.partyMembers = true, { { name = "Ann", level = 9, class = "MAGE" } }
  MOCK.event("GROUP_ROSTER_UPDATE")
  local re
  for _, e in ipairs(j.events) do if e.k == "reunion" and e.who == "Ann" then re = e end end
  check(re and re.s:find("3 days"), "meeting again after days apart is a reunion")
  -- faces you miss, anniversaries, awards
  MOCK.party, MOCK.partyMembers = nil, {}
  MOCK.event("GROUP_ROSTER_UPDATE")
  local long = J.now() - 12 * 86400
  j.fellows.Ann.last, j.sighted.Ann.l, j.people.Ann.last, j.people.Ann.met, j.trace.Ann.last = long, long, long, long, long
  check(So.missed()[1] and So.missed()[1].name == "Ann", "an ally unseen for 12 days is missed")
  J.social.toggleTag("Eve", "Friend")
  j.people.Eve.met = J.now() - 30 * 86400 - 3600
  So.anniversaries()
  local ann
  for _, e in ipairs(j.events) do if e.k == "anniversary" and e.who == "Eve" then ann = e end end
  check(ann and ann.s:find("a month"), "a month since you met is an anniversary")
  local aw = So.awards()
  check(aw[1] and aw[1].title == "Road companion", "the awards are given")
  slash("")
  slash("")
  click(win(), "Journey")
  click(win(), "Companions")
  check(questText(win(), "FACES YOU MISS") and questText(win(), "haven't seen"), "the page lists the faces you miss")
  click(win(), "Fellowships")
  check(questText(win(), "ROAD COMPANION") and questText(win(), "WHAT YOU DID TOGETHER"), "the Fellowships page has awards and its record")
  check(J.pageError == nil, "the Fellowships page draws without an error: " .. tostring(J.pageError))
  check(questText(win(), "BAND SUPERLATIVES") and questText(win(), "by popular vote") and J.honours.lastError == nil,
    "the fellowship hands out its superlatives: " .. tostring(J.honours.lastError))
  click(win(), "Rename fellowship")
  copy.edit:SetText("The Night Watch")
  click(copy, "Save name")
  check(j.fellowships[key].named == "The Night Watch" and questText(win(), "THE NIGHT WATCH"), "a fellowship can be renamed")
  -- the band: a toast to the fellowship, and a name a fellow gives it
  MOCK.party, MOCK.partyMembers = true, { { name = "Ann", level = 9, class = "MAGE" }, { name = "Bo", level = 9, class = "WARRIOR" } }
  MOCK.event("GROUP_ROSTER_UPDATE")
  MOCK.addonSent = {}
  click(win(), "Toast fellowship")
  local tb
  for _, m in ipairs(MOCK.addonSent) do if m.text:find("^TB;") then tb = m end end
  check(tb and tb.text == "TB;Ann,Bo;The Night Watch", "Toast the band tells the party (" .. tostring(tb and tb.text) .. ")")
  check(j.fellowships[key].toasts == 1 and journeyHas("toast", "The Night Watch"), "the band's toast is in your journal")
  MOCK.addonSent = {}
  MOCK.event("CHAT_MSG_ADDON", "LevCodexJ", "TB;Bo,Tester;The Lantern Lot", "PARTY", "Ann")
  check(MOCK.addonSent[1] and MOCK.addonSent[1].text == "BA;Ann", "a band toast is answered")
  check(j.fellowships[key].toasts == 2 and journeyHas("toast", "Ann raised a toast to The Night Watch")
    or journeyHas("toast", "lifted a mug to the fellowship: The Night Watch"), "their toast reaches your fellowship under your name for it")
  MOCK.event("CHAT_MSG_ADDON", "LevCodexJ", "FN;Bo,Tester;The Lantern Lot", "PARTY", "Ann")
  check(j.fellowships[key].offered == "The Lantern Lot", "a name a fellow gives the band is offered")
  click(win(), "Fellowships")
  check(questText(win(), "calls the band The Lantern Lot"), "the page shows the offered name")
  click(win(), "Use fellowship name")
  check(j.fellowships[key].named == "The Lantern Lot" and not j.fellowships[key].offered, "Use that name takes it")
  MOCK.addonSent = {}
  J.social.rename(key, "The Late Shift")
  local fn
  for _, m in ipairs(MOCK.addonSent) do if m.text:find("^FN;") then fn = m end end
  check(fn and fn.text == "FN;Ann,Bo;The Late Shift", "renaming shares the name with the band")
  -- milestones: hours together, once each
  MOCK.advance(6)
  local fg = j.fellowships[key]
  check(type(fg.marks) == "table", "a fellowship's milestones start from where it stands")
  fg.secs = 5 * 3600 + 10
  MOCK.advance(6)
  local mile
  for _, e in ipairs(j.events) do if e.k == "fellowship" and e.d == "Fellowship milestone" then mile = e end end
  check(mile and mile.s:find("5 hours") and mile.with == key, "five hours together is a milestone (" .. tostring(mile and mile.s) .. ")")
  MOCK.advance(6)
  local miles = 0
  for _, e in ipairs(j.events) do if e.k == "fellowship" and e.d == "Fellowship milestone" and e.s:find("5 hours") then miles = miles + 1 end end
  local ms = {}
  for _, e in ipairs(j.events) do if e.d == "Fellowship milestone" then ms[#ms + 1] = e.s end end
  check(miles == 1, "a milestone is written once: " .. table.concat(ms, " / "))
  -- the page: last together, firsts, motto, pin
  slash("")
  slash("")
  click(win(), "Journey")
  click(win(), "Fellowships")
  check(questText(win(), "Together right now") and questText(win(), "FIRSTS TOGETHER") and questText(win(), "FIRST BOSS"),
    "the page says when you were last together and the firsts you shared")
  -- names: many styles, stable for a band, a new one on New name
  local Sx = J.social
  check(Sx.autoName(key, fg) == Sx.autoName(key, fg), "a band's name comes out the same every time")
  local before, sent0 = Sx.fellowshipName(fg, key), #MOCK.addonSent
  click(win(), "Reroll fellowship")
  check(fg.roll and fg.roll >= 1 and fg.named and fg.named ~= before and questText(win(), fg.named),
    "New name gives the band another name (" .. tostring(before) .. " -> " .. tostring(fg.named) .. ")")
  MOCK.advance(61)
  local shared
  for i = sent0 + 1, #MOCK.addonSent do if tostring(MOCK.addonSent[i].text):find("^FN;") then shared = true end end
  check(shared, "the new name is shared with the band")
  local seen, count, bad = {}, 0, nil
  local deedy = { ["The Floor Inspectors"] = 1, ["The Corpse Run Club"] = 1, ["Spirit Healer Regulars"] = 1, ["The Graveyard Shift"] = 1,
    ["The Ghost Walkers"] = 1, ["Mostly Dead Company"] = 1, ["Frequent Fallers"] = 1, ["The Soul Shard Donors"] = 1,
    ["Lie Down Lodge"] = 1, ["The Run Back Society"] = 1 }
  local deeds = 0
  for i = 1, 120 do
    local k = (i % 3 == 0) and ("Zed" .. i) or ("Ann" .. i .. ",Bo" .. i)
    local nm = Sx.autoName(k, { fz = "Westfall", deaths = (i % 2 == 0) and 6 or 0 })
    if not seen[nm] then seen[nm] = true; count = count + 1 end
    if #nm < 3 or #nm > 32 or nm:find("[^%w%s%p]") then bad = nm end
    if deedy[nm] then deeds = deeds + 1 end
  end
  check(not bad, "every name is 3 to 32 plain characters (" .. tostring(bad) .. ")")
  check(count >= 80, "120 bands get many different names (" .. count .. ")")
  check(deeds >= 3, "a band that keeps dying earns names for it (" .. deeds .. ")")
  click(win(), "Motto fellowship")
  copy.edit:SetText("Lanterns up, heads down")
  click(copy, "Save motto")
  check(fg.motto == "Lanterns up, heads down" and questText(win(), "Lanterns up, heads down"), "a motto of your own goes under the banner")
  click(win(), "Pin fellowship")
  check(fg.pinned and J.social.fellowships()[1].key == key, "a pinned fellowship comes first")
  -- disband: two clicks, out of the book, and it won't form again
  click(win(), "Disband fellowship")
  check(j.fellowships[key], "one click only arms Disband")
  click(win(), "Disband fellowship")
  check(j.fellowships[key] == nil and j.disbanded[key], "two clicks disband it")
  local left
  for _, e in ipairs(j.events) do if e.k == "fellowship" and e.with == key then left = e end end
  check(not left, "its milestones and founding leave the journal")
  MOCK.advance(10)
  check(j.fellowships[key] == nil, "the same company doesn't start it again")
  check(questText(win(), "1 fellowship disbanded"), "the list says one was disbanded")
  click(win(), "Undisband fellowships")
  check(next(j.disbanded) == nil, "Let them form again clears it")
  MOCK.advance(6)
  check(j.fellowships[key] and not j.fellowships[key].formed, "it starts forming again from nothing")
  MOCK.party, MOCK.partyMembers = nil, {}
  MOCK.event("GROUP_ROSTER_UPDATE")
  -- forget someone
  click(win(), "Companions")
  click(win(), "Companion Bo")
  click(win(), "Forget Bo")
  check(j.pals.Bo, "one click doesn't forget")
  click(win(), "Forget Bo")
  check(j.pals.Bo == nil and j.people.Bo == nil and j.fellowships[key] == nil, "two clicks forget them")
  for _, e in ipairs(j.events) do
    check(e.who ~= "Bo" and not (e.with and e.with:find("Bo")), "no moment names them: " .. e.s)
  end
  MOCK.party, MOCK.partyMembers = true, { { name = "Bo", level = 5, class = "PRIEST" } }
  MOCK.advance(12)
  check(j.pals.Bo == nil and j.fellows.Bo == nil, "a forgotten name is not recorded again")
  slash("add Bo")
  check(j.forgotten.Bo == nil and j.people.Bo, "adding them back remembers them")
  -- a pair (you and one friend) becomes a fellowship, with its days and lands
  MOCK.partyMembers = { { name = "Cy", level = 5, class = "MAGE" } }
  MOCK.advance(6)
  check(j.fellowships.Cy, "a pair is counted as a fellowship in the making")
  j.fellowships.Cy.secs = So.FORM_SECS - 5
  MOCK.advance(6)
  check(j.fellowships.Cy.formed and j.fellowships.Cy.auto and type(j.fellowships.Cy.dl) == "table", "a pair forms a fellowship")
  click(win(), "Fellowships")
  check(questText(win(), "YOUR BAND RIGHT NOW") and questText(win(), "DAYS TOGETHER") and questText(win(), "Not yet awarded"),
    "the Fellowships page shows the band, its days and the awards cabinet")
  check(J.pageError == nil, "the Fellowships page draws without an error: " .. tostring(J.pageError))
  MOCK.party, MOCK.partyMembers = false, {}
  -- a removed name stays removed in every form (Forever names may carry a surname)
  j.sighted["Cy Ember"] = { f = J.now(), l = J.now(), n = 3, d = 3 }
  So.forget("Cy")
  check(j.sighted["Cy Ember"] == nil and j.fellowships.Cy == nil and J.isForgotten("Cy Ember"), "forgetting takes every form of the name")
  for _, a in ipairs(So.awards()) do check(a.name ~= "Cy" and a.name ~= "Cy Ember", "no award names a forgotten person") end
  -- you are never someone you met
  local mine = UnitName("player")
  j.people[mine .. " Strife"] = { met = J.now() }
  So.tidy()
  check(j.people[mine .. " Strife"] == nil, "your own name (with a surname) is cleared from the people you met")
  -- pencilled names fade
  j.sighted.Old = { f = J.now() - 40 * 86400, l = J.now() - 40 * 86400, n = 1, d = 1 }
  j.sighted.Regular = { f = J.now() - 40 * 86400, l = J.now() - 40 * 86400, n = 6, d = 6 }
  So.prune(true)
  check(j.sighted.Old == nil and j.sighted.Regular, "a pencilled name fades after 30 days, a regular face stays")
  click(win(), "Companions")
  check(J.pageError == nil, "the Companions page draws without an error: " .. tostring(J.pageError))
  for _, e in ipairs(j.events) do check(not e.s:find("[^\32-\126]"), "moments are ASCII: " .. e.s) end
end

-- All tabs share the same dimensions, with one height setting for the whole window.
function S.windowHeight()
  S.login()
  slash("")
  local f = _G.LevelingCodexFrame
  local width, height, scale = f:GetWidth(), f:GetHeight(), f:GetScale()
  check(height == 800, "the shared default height is 800 px")
  for _, label in ipairs({ "Max Level Prep", "Journey", "Loot", "Settings" }) do
    click(win(), label)
    check(f:GetWidth() == width and f:GetHeight() == height and f:GetScale() == scale,
      label .. " keeps the shared window dimensions")
  end
  click(win(), "Lock the Codex window")
  click(win(), "Lock the quest step window")
  click(win(), "Lock the arrow")
  check(LevelingCodexDB.windowLocked and LevelingCodexDB.questLocked and LevelingCodexDB.questArrowLocked,
    "General settings expose all three lock controls")
  local header
  for _, child in ipairs({ f:GetChildren() }) do
    if child:GetScript("OnDragStart") then header = child; break end
  end
  check(header, "the Codex has a drag header")
  MOCK.fire(header, "OnDragStart")
  MOCK.fire(header, "OnDragStop")
  check(not LevelingCodexDB.windowPos, "the main position lock blocks dragging")
  click(win(), "Lock the Codex window")
  MOCK.fire(header, "OnDragStart")
  MOCK.fire(header, "OnDragStop")
  check(LevelingCodexDB.windowPos, "unlocking the Codex restores dragging")
  local overlay = questViewer()
  MOCK.drag(overlay, 30, 30)
  check(not LevelingCodexDB.questPosition, "dragging a locked viewer leaves its saved position alone")
  click(win(), "Lock the quest step window")
  MOCK.drag(overlay, 30, 30)
  check(LevelingCodexDB.questPosition, "unchecking the lock lets you move the viewer")
  click(win(), "Height +")
  check(math.floor(f:GetHeight() + 0.5) == 880, "Height + makes it taller (" .. tostring(f:GetHeight()) .. ")")
  click(win(), "Fit the screen")
  check(f:GetHeight() > 900 and f:GetHeight() <= 1080, "Fit the screen fills the screen (" .. tostring(f:GetHeight()) .. ")")
  click(win(), "Short")
  check(math.floor(f:GetHeight() + 0.5) == 620, "Short makes it 620 (" .. tostring(f:GetHeight()) .. ")")
  click(win(), "Fit page")
  local _, _, _, widthX = findButton(f, function(label) return label == "Wide" end):GetPoint()
  local _, _, _, rightX = findButton(f, function(label) return label == "Open in Options > AddOns" end):GetPoint()
  check(rightX > widthX, "General settings use both columns")
  click(win(), "Loot")
  local fitted, width = f:GetHeight(), f:GetWidth()
  check(fitted < 800 and fitted > 460, "Fit page shrinks the equipment overview")
  click(win(), "Max Level Prep")
  check(f:GetHeight() >= fitted and f:GetWidth() == width, "Fit page makes room for longer tabs at the same width")
  click(win(), "Settings")
  click(win(), "Default")
  local grip = _G.LevelingCodexSizeGrip
  check(grip, "the window has a size grip")
  if grip then
    MOCK.cursor = { 500, 500 }
    grip:GetScript("OnMouseDown")(grip)
    MOCK.cursor = { 500, 400 }
    grip:GetScript("OnUpdate")(grip, 0.1)
    grip:GetScript("OnMouseUp")(grip)
    check(f:GetHeight() > 850, "dragging the grip down makes it taller (" .. tostring(f:GetHeight()) .. ")")
  end
end

function S.windowWidth()
  S.login()
  slash("")
  local frame, U = win(), MOCK.ns.ui
  for index, choice in ipairs({ "Compact", "Standard", "Wide" }) do
    click(frame, "Settings")
    click(frame, choice)
    local width, height, scale = frame:GetWidth(), frame:GetHeight(), frame:GetScale()
    check(width == ({ 942, 1072, 1232 })[index], choice .. " applies to the whole window")
    for _, tab in ipairs({ "This Level", "Talents", "Quests", "Max Level Prep", "Journey", "Loot", "Professions", "Stats", "Settings" }) do
      click(frame, tab)
      if tab == "Quests" then
        click(frame, "Dungeons")
        local list = {}
        for _, b in ipairs(MOCK.buttons(frame)) do
          if labelOf(b) and labelOf(b):find("^Prepare: ") then list[#list + 1] = b end
        end
        check(#list == (index == 1 and 6 or 9), "the dungeon grid fits the selected width and height")
      end
      check(frame:GetWidth() == width and frame:GetHeight() == height and frame:GetScale() == scale
        and U.canvasSize() == width - 72, tab .. " fills the selected window width")
    end
  end
  local panel = MOCK.openOptions("Leveling Codex")
  click(panel, "Compact")
  check(frame:GetWidth() == 942 and LevelingCodexDB.windowWidth == "compact", "game Options applies and saves the same width")
end

-- Journey: past the point limit the busiest zone's trail is thinned, never cut off.
function S.journeyThin()
  local p = {}
  for i = 1, 60 do p[#p + 1] = string.format("%03d%03d", i * 10, 500) end
  local run = table.concat(p)
  local runs = {}
  for i = 1, 4 do runs[i] = { l = 5, p = run } end
  LevelingCodexCharDB = { journey = { version = 1, started = 0, zones = {}, order = {}, trail = { [1429] = runs },
    points = 240, walked = 0, events = {}, pals = {}, deaths = 0 } }
  local journey = LevelingCodexCharDB.journey
  S.login()
  if MOCK.minimal then return end
  -- a lower cap (the module's own table), so a few samples cross it
  local J = MOCK.ns.journey
  J.MAX_POINTS = 200
  MOCK.questX = 20; MOCK.advance(2.1)
  MOCK.questX = 30; MOCK.advance(2.1)
  check(journey.points <= 200, "the trail is thinned under the cap (" .. tostring(journey.points) .. ")")
  check(#journey.trail[1429] >= 4, "every run is kept")
end

-- The Story keeps a busy chapter readable: a day of auction trips folds into one line (a click opens
-- it), the chapter runs over several pages with page turns, its highlights lead the left sheet, and a
-- flight once written as the first ride is taken out of an older journal.
function S.journeyStoryPages()
  local base = 1700000000 - 20 * 86400
  local events = { { t = base, k = "level", l = 7, s = "Level 7 at last" },
    { t = base + 60, k = "mount", l = 7, s = "Your own mount, at last: the roads of Elwynn Forest flew by" },
    { t = base + 120, k = "boss", l = 7, s = "Brought down Hogger at last", m = 1429, x = 40, y = 60 } }
  for i = 1, 40 do
    events[#events + 1] = { t = base + 200 + i * 60, k = "auction", l = 7, s = "Haggled at the auction house in Stormwind City: bought "
      .. i .. " lots", d = "10s spent" }
  end
  for i = 1, 30 do
    events[#events + 1] = { t = base + 86400 * (1 + math.floor(i / 3)) + i * 60, k = "quest", l = 7, s = "Saw quest number " .. i
      .. " through", m = 1429, x = 30 + i, y = 40 }
  end
  LevelingCodexCharDB = { journey = { version = 1, started = base, zones = {}, order = {}, trail = {}, points = 0, walked = 0,
    events = events, pals = {}, deaths = 0, mounted = true } }
  local j = LevelingCodexCharDB.journey
  MOCK.level = 7
  S.login()
  MOCK.advance(3)
  check(j.mountFix == 1 and not j.mounted and not journeyHas("mount"), "a ride from an older journal is taken out to be written again")
  slash("")
  click(win(), "Journey")
  click(win(), "Story")
  click(win(), "Latest")
  check(questText(win(), "HIGHLIGHTS") and questText(win(), "Brought down Hogger at last"), "the chapter's highlights lead it")
  local fold = findButton(win(), function(l) return l == "Fold Traded at the auction house 40 times" end)
  check(fold, "forty trips to the auction house fold into one line")
  check(questText(win(), "4g spent in all"), "the fold sums what the trips spent")
  check(not questText(win(), "bought 17 lots"), "the folded trips are not each written out")
  fold:Click()
  check(questText(win(), "bought 3 lots"), "a click opens the fold")
  click(win(), "Fold Traded at the auction house 40 times")
  check(not questText(win(), "bought 3 lots"), "and a second click folds it again")
  local nextPage = findButton(win(), function(l) return l:find("^Page 2 of %d >$") ~= nil end)
  check(nextPage, "a long chapter runs over more than one page")
  nextPage:Click()
  check(questText(win(), "CHAPTER VII, CONTINUED") and questText(win(), "PAGE 2"), "the second page of the chapter")
  check(findButton(win(), function(l) return l == "< Page 1" end), "and a way back")
  -- trips to the same auction house in an afternoon become one moment
  j.events = {}
  for _ = 1, 4 do
    MOCK.openAuction()
    MOCK.event("AUCTION_HOUSE_AUCTION_CREATED", 1)
    MOCK.closeAuction()
    MOCK.advance(60)
  end
  local trips = 0
  for _, e in ipairs(j.events) do if e.k == "auction" then trips = trips + 1 end end
  check(trips == 2, "the first auction is its own moment, the next trips share one (" .. trips .. ")")
  check(journeyHas("auction", "3 visits"), "the shared moment counts the visits")
  -- a big moment shows a card as it is written; small ones don't, and the setting turns it off
  local J = MOCK.ns.journey
  MOCK.advance(30)
  J.add("rare", "Slew the dread Mor'Ladim in the dark")
  local toast = _G.LevelingCodexToast
  check(toast and toast:IsShown() and questText(toast, "A NEW LINE IN YOUR JOURNEY") and questText(toast, "Slew the dread Mor'Ladim"),
    "a rare kill shows a card as it goes into the book")
  MOCK.advance(30)
  toast:Hide()
  J.add("herb", "Picked some Peacebloom")
  check(not toast:IsShown(), "a herb is no card")
  if not win() or not win():IsShown() then slash("") end
  click(win(), "Settings")
  click(win(), "Show a card when the journal writes a big moment")
  check(LevelingCodexDB.noJourneyCards, "Settings turns the journal cards off")
  J.add("boss", "Brought down Hogger again")
  check(not toast:IsShown(), "the setting turns the cards off")
  click(win(), "Show \"Last time on your journey...\" when I log in")
  check(LevelingCodexDB.noJourneyRecap, "Settings turns the login recap off")
  click(win(), "Show a card when the journal writes a big moment")
  click(win(), "Show \"Last time on your journey...\" when I log in")
  check(not LevelingCodexDB.noJourneyCards and not LevelingCodexDB.noJourneyRecap, "and back on")
end

-- "Last time on your journey...": the first login after a break recaps the last session (its lands,
-- levels and biggest moments) in a card and a chat line; a /reload soon after doesn't, nor the setting.
function S.journeyRecap()
  local now = 1700000000
  local from, to = now - 3 * 3600, now - 3600
  local events = { { t = from - 86400, k = "quest", l = 30, s = "An old quest from the day before", m = 1416, x = 40, y = 40 },
    { t = from + 60, k = "zone", l = 35, s = "Climbed into the Alterac Mountains", m = 1416, x = 50, y = 50 },
    { t = from + 600, k = "quest", l = 35, s = "Took the Syndicate rings off their dead", m = 1416, x = 40, y = 30 },
    { t = from + 900, k = "quest", l = 35, s = "Cleared the ogre mound", m = 1416, x = 42, y = 30 },
    { t = from + 1200, k = "level", l = 36, s = "Level 36: the road climbs on", m = 1417, x = 30, y = 30 },
    { t = from + 1500, k = "boss", l = 36, s = "Brought down Marez Cowl", m = 1417, x = 20, y = 20 },
    { t = from + 1800, k = "death", l = 36, s = "Fell to a Boulderfist ogre", m = 1417, x = 22, y = 20 } }
  LevelingCodexCharDB = { journey = { version = 1, started = from - 86400, zones = {}, order = {}, points = 2, walked = 0,
    trail = { [1429] = { { l = 35, p = "400400410400420400430400440400450400460400470400480400490400500400" },
      { l = 35, p = "400500420500440500460500" } } }, walkFix = 1, walked = 900, events = events, pals = {}, deaths = 1, sessionAt = from, seen = to } }
  local j = LevelingCodexCharDB.journey
  MOCK.mapInfo = MOCK.mapInfo or {}
  MOCK.mapInfo[1416] = { name = "Alterac Mountains", mapType = 3 }
  MOCK.mapInfo[1417] = { name = "Arathi Highlands", mapType = 3 }
  MOCK.level = 36
  S.login()
  MOCK.advance(14)
  local t = toast()
  check(t and t:IsShown() and questText(t, "Brought down Marez Cowl") and questText(t, "Level 36"),
    "the recap card shows the last session's biggest moments")
  check(not questText(t, "An old quest"), "a moment from an earlier session is not in the recap")
  check(chatHas("rose from level 35 to 36") and chatHas("finished two quests") and chatHas("fell once"),
    "the chat line tells the last session")
  check(chatHas("Alterac Mountains"), "and names the lands")
  check(j.sessionAt and j.sessionAt >= now, "a new session begins")
  check(j.walkFix == 2 and math.abs((j.walked or 0) - 347) < 2, "an older journal's miles are counted again from its"
    .. " trail, without the flight's long steps (" .. tostring(j.walked) .. " yd)")
  slash("")
  click(win(), "Journey")
  check(questText(win(), "Last time:"), "a short day's entry tells what happened last time")
  -- the next login soon after (a /reload) is the same session: no recap
  local lore = MOCK.ns.journey.recap
  lore.pendingRecap = nil
  MOCK.advance(20)
  check(lore.startSession(j) == false, "a reload within the gap starts no new session")
  -- after a long break with the setting off: nothing said
  j.seen = j.seen - 3600
  LevelingCodexDB.noJourneyRecap = true
  MOCK.chat = {}
  t:Hide()
  check(lore.startSession(j) == true, "a break starts a new session")
  MOCK.advance(14)
  check(not chatHas("Last time") and not chatHas("Previously") and not t:IsShown(), "the setting keeps the recap quiet")
  LevelingCodexDB.noJourneyRecap = nil
end

-- Quest lines match the quest: loot from foes (Forever writes "0/7 Name"), a hunt, a bounty, gathering,
-- a delivery; and a line that opens like a recent one gives way to another.
function S.journeyQuestLines()
  S.login()
  MOCK.advance(2)
  local J = MOCK.ns.journey
  MOCK.questLog = {
    { questID = 512, title = "Noble Deaths", objectives = { { text = "0/7 Alterac Signet Ring", type = "item", numRequired = 7 } } },
    { questID = 999301, title = "Ogre Trouble", objectives = { { text = "0/10 Boulderfist Ogre slain", type = "monster", numRequired = 10 } } },
    { questID = 999302, title = "WANTED: Marez Cowl", objectives = { { text = "Marez Cowl slain: 0/1", type = "monster" } } },
    { questID = 999303, title = "Healing Herbs", objectives = { { text = "Snapvine: 0/8", type = "item" } } },
    { questID = 999304, title = "Escort the Merchant", objectives = { { text = "Escort Merchant Gil to safety", type = "event" } } },
  }
  MOCK.event("QUEST_LOG_UPDATE")
  MOCK.advance(6)
  local noble = J.questLine(512, "Noble Deaths", "Alterac Mountains")
  check(J.questKind(512) == "loot", "a ring taken from the Syndicate is loot (" .. tostring(J.questKind(512)) .. ")")
  check(not noble:find("errand") and (noble:find("Alterac Signet Ring") or noble:find("Syndicate")),
    "Noble Deaths reads as taking the rings: " .. noble)
  check(J.questKind(999301) == "kill" and J.questLine(999301, nil, "Arathi Highlands"):find("Boulderfist Ogre"), "a hunt names its foe: "
    .. J.questLine(999301, nil, "Arathi Highlands"))
  check(J.questKind(999302) == "wanted" and J.questLine(999302, nil, "Arathi Highlands"):find("Marez Cowl"), "a bounty names its outlaw: "
    .. J.questLine(999302, nil, "Arathi Highlands"))
  check(J.questKind(999303) == "gather" and J.questLine(999303, nil, "Elwynn Forest"):find("Snapvine"), "gathering names the goods")
  check(J.questKind(999304) == "escort" and J.questLine(999304, nil, "Elwynn Forest"):find("Merchant Gil"), "an escort names the ward: "
    .. J.questLine(999304, nil, "Elwynn Forest"))
  -- the same opening twice in a row gives way to another line
  local line = J.questLine(999301, nil, "Arathi Highlands")
  J.add("quest", line)
  local again = J.questLine(999301, nil, "Arathi Highlands")
  local function open2(t) return (t:lower():match("^(%S+%s+%S+)")) end
  check(open2(again) ~= open2(line), "a line that opens like the last quest moment gives way: " .. line .. " / " .. again)
  -- quests without objectives read from their titles: a search, a report, a legend
  check(J.questKind(999311, "Search for Tyranis") == "seek" and J.questLine(999311, "Search for Tyranis", "Desolace"):find("Tyranis", 1, true),
    "a search names who it seeks: " .. J.questLine(999311, "Search for Tyranis", "Desolace"))
  check(J.questKind(999312, "Report to Captain Grayson") == "report", "a report is a report")
  check(J.questKind(999313, "The Legend of Stalvan") == "lore", "a legend is lore")
  -- a quest taken in another land and finished here can say so; giving one up has its own words
  local j = J.data()
  local carried = 0
  for i = 1, 12 do
    local id = 999400 + i
    j.taken[id] = { t = J.now() - 3 * 86400, l = 1, m = 1436 }
    local text = J.questLine(id, "Gnoll Paws " .. i, "Elwynn Forest")
    if J.questLines.lastSituation == "carried" or J.questLines.lastSituation == "overdue" then carried = carried + 1 end
    check(not text:find("%%%a") and not text:find("[^\32-\126]"), "a situation line is filled and plain: " .. text)
  end
  check(carried >= 4, "quests held long or carried from another land often say so (" .. carried .. " of 12)")
  -- objectives that aren't foes or goods: a count of things done, standing with a faction
  MOCK.questLog = {
    { questID = 999501, title = "Kodo Roundup", objectives = { { text = "Kodos Tamed: 0/5", type = "monster", numRequired = 5 } } },
    { questID = 999502, title = "Strange Alliance", objectives = { { text = "Friendly / Friendly Gelkis Clan Centaur", type = "reputation" } } } }
  MOCK.event("QUEST_LOG_UPDATE")
  MOCK.advance(6)
  local kodo = J.questLine(999501, nil, "Desolace")
  check(J.questKind(999501) == "tally" and not kodo:find("Tameds", 1, true), "Kodos Tamed is a tally, not a foe: " .. kodo)
  local centaur = J.questLine(999502, nil, "Desolace")
  check(J.questKind(999502) == "standing" and not centaur:find("/", 1, true) and not centaur:find("Friendly Friendly", 1, true),
    "a faction objective reads as standing: " .. centaur)
  -- an emote is told in the journal's words, in the past
  local licked = J.tales.emoteLine("The Mufasaprime licks you.", "Mufasaprime", "Desolace")
  check(licked:find("licked you", 1, true) and not licked:find("The Mufasaprime", 1, true), "an emote reads as a moment: " .. licked)
  check(J.tales.emoteLine("Gus laughs at you.", "Gus", "Desolace"):find("laughed at you", 1, true), "the emote keeps its words")
  local gave = J.abandonLine(999302, "WANTED: Marez Cowl", "Arathi Highlands")
  check(gave and gave:find("Marez Cowl", 1, true), "giving up a bounty names the outlaw: " .. tostring(gave))
end

-- Mailbox: Take all empties the inbox one take at a time (gold, then each attachment), leaves Cash
-- on Delivery mail, says what it took, and tags items back from an expired auction RELIST.
local function mailFixture()
  return {
    { sender = "Alliance Auction House", subject = "Auction won: Ivycloth Pants of the Eagle", auction = true,
      items = { { id = 9798, name = "Ivycloth Pants of the Eagle" } } },
    { sender = "Alliance Auction House", subject = "Auction successful: Linen Cloth", auction = true, money = 12345 },
    { sender = "Alliance Auction House", subject = "Auction won: Delicate Ribcage (3)", auction = true,
      items = { { id = 5003, name = "Delicate Ribcage", count = 3 } } },
    { sender = "Alliance Auction House", subject = "Auction expired: Nimble Leather Gloves", auction = true,
      items = { { id = 7281, name = "Nimble Leather Gloves" } } },
    { sender = "Bo", subject = "Pay me", cod = 500, items = { { id = 2589, name = "Linen Cloth", count = 20 } } },
    { sender = "Ann", subject = "Gift", money = 100, items = { { id = 2589, name = "Linen Cloth", count = 5 },
      { id = 2592, name = "Wool Cloth", count = 2 } } },
  }
end

function S.mailTakeAll()
  S.login()
  MOCK.money = 0
  MOCK.openMail(mailFixture())
  MOCK.advance(1)
  local card = _G.LevelingCodexMailCard
  if MOCK.minimal then
    check(not (card and card:IsShown()), "no card without the mail API")
    return
  end
  check(card and card:IsShown(), "the mail card shows at the mailbox")
  check(questText(card, "5 mails: 5 items, 1g 24s 45c"), "it counts the mails, items and gold (COD apart)")
  check(questText(card, "1 COD left alone"), "and says the COD mail is left")
  click(card, "Take all")
  check(findButton(card, function(l) return l == "Stop" end), "the button stops a run")
  MOCK.advance(10)
  check(#MOCK.inbox == 2, "the auction mails are emptied and gone, " .. #MOCK.inbox .. " left")
  check(MOCK.inbox[1].sender == "Bo" and MOCK.inbox[1].items[1], "the COD mail keeps its item")
  check(MOCK.money == 12445, "all the gold was taken (" .. tostring(MOCK.money) .. ")")
  check(#MOCK.mailTaken == 7, "one take per gold and item (" .. #MOCK.mailTaken .. ")")
  check(chatHas("Took 5 items and 1g 24s 45c from 5 mails%."), "chat says what it took")
  check(chatHas("Left 1 Cash on Delivery mail for you to pay"), "and the COD mail it left")
  check(chatHas("1 item came back from the auction house: Quick Sell marks them RELIST"), "returned items are noted")
  local store = LevelingCodexDB.auction and LevelingCodexDB.auction.realms and LevelingCodexDB.auction.realms.Mockrealm
  local mine = store and store.trade and store.trade.chars and store.trade.chars.Tester
  check(mine and mine.relist and mine.relist[7281], "the expired auction's item is tagged RELIST (for this character)")
  check(questText(card, "Nothing to take."), "the card says the inbox is empty")
  MOCK.closeMail()
  check(not card:IsShown(), "closing the mailbox hides the card")
  -- Forever's controller UI draws its own mail window: MailFrame stays hidden, the card still shows
  MOCK.inbox = mailFixture()
  MOCK.event("MAIL_SHOW")
  MOCK.event("MAIL_INBOX_UPDATE")
  MOCK.advance(1)
  check(card:IsShown() and questText(card, "5 mails"), "the card shows without MailFrame")
  slash("mail")
  MOCK.advance(10)
  check(#MOCK.inbox == 2, "/codex mail takes all")
  MOCK.event("MAIL_CLOSED")
  check(not card:IsShown(), "MAIL_CLOSED hides the card")
  -- walking away without MAIL_CLOSED (Forever's controller mail window, 2026-11-25)
  MOCK.inbox = mailFixture()
  MOCK.event("MAIL_SHOW")
  MOCK.event("MAIL_INBOX_UPDATE")
  MOCK.advance(1)
  check(card:IsShown(), "the card shows again")
  MOCK.questX = MOCK.questX + 0.2
  MOCK.advance(1)
  check(card:IsShown(), "a step aside keeps it")
  MOCK.questX = MOCK.questX + 5
  MOCK.advance(1)
  check(not card:IsShown(), "walking away hides the card without MAIL_CLOSED")
  -- a mail window that hid without MAIL_CLOSED
  MOCK.inbox = mailFixture()
  MailFrame:Show()
  MOCK.event("MAIL_SHOW")
  MOCK.event("MAIL_INBOX_UPDATE")
  MOCK.advance(1)
  check(card:IsShown(), "the card shows with MailFrame")
  MailFrame:Hide()
  MOCK.advance(1)
  check(not card:IsShown(), "MailFrame hiding hides the card")
end

-- Full bags: the gold still comes, the items stay; the key binding runs it; closing stops it.
function S.mailBagsFull()
  S.login()
  if MOCK.minimal then return end
  MOCK.money, MOCK.freeSlots = 0, 1
  MOCK.openMail(mailFixture())
  MOCK.advance(1)
  _G.LevelingCodexMailTakeAll:Click()
  MOCK.advance(15)
  check(MOCK.money == 12445, "the gold is taken with full bags (" .. tostring(MOCK.money) .. ")")
  local items = 0
  for _, t in ipairs(MOCK.mailTaken) do if t[1] == "item" then items = items + 1 end end
  check(items == 1, "only one item fit (" .. items .. ")")
  check(chatHas("Your bags are full: %d+ items stay in the mail%."), "chat says items stayed")
  -- closing the mailbox mid-run stops it
  MOCK.freeSlots, MOCK.mailDelay = 20, 1
  MOCK.chat = {}
  _G.LevelingCodexMailTakeAll:Click()
  MOCK.advance(0.5)
  MOCK.closeMail()
  check(chatHas("%(the mailbox closed%)"), "closing the mailbox ends the run")
  local n = #MOCK.mailTaken
  MOCK.advance(5)
  check(#MOCK.mailTaken <= n + 1, "nothing more is taken after closing")
end

-- Settings: Take all as the mailbox opens; an item the server won't give is passed over.
function S.mailAutoTake()
  S.login()
  if MOCK.minimal then return end
  slash("")
  click(win(), "Settings")
  click(win(), "Take all as the mailbox opens")
  check(LevelingCodexDB.mailAutoTake, "the setting is saved")
  MOCK.money = 0
  MOCK.mailRefuse = { [9798] = true }
  MOCK.openMail(mailFixture())
  MOCK.advance(15)
  check(MOCK.money == 12445, "the inbox is emptied by itself (" .. tostring(MOCK.money) .. ")")
  check(MOCK.inbox[1].items[1] and MOCK.inbox[1].items[1].id == 9798, "a refused item is passed over")
  check(chatHas("Took 4 items"), "the rest is taken")
end

-- In game, walking to the Scarlet camp at the Valley of Bones (which Forever reports as Shen'dralas)
-- switched the guide to the level 40-46 Shen'dralas chapter: players took it for part of Desolace.
-- Standing inside Desolace with Desolace work left, the guide stays on Desolace.
function S.questStayInDesolace()
  MOCK.race, MOCK.level, MOCK.questMap, MOCK.questX, MOCK.questY = "NightElf", 39, 1443, 62.0, 88.0
  for _, section in ipairs(LevelingCodexQuests.ALLIANCE.sections) do
    if section.id == "desolace-35" then
      for _, step in ipairs(section.steps) do
        if step.type == "complete" and step.quest == 261 then break end
        if step.quest and step.quest ~= 261 then MOCK.questDone[step.quest] = true end
      end
    end
  end
  MOCK.questLog = { { questID = 261, isComplete = false } }
  S.login()
  slash("quests")
  stepTool("Resume active quest")
  MOCK.advance(0.3)
  local Q = MOCK.ns.quests
  local function sectionId() local row = Q.current(); return row and row.section.id end
  check(sectionId() == "desolace-35", "the Desolace chapter is current: " .. tostring(sectionId()))
  walkTo(2652, 35.5, 30.5) -- the camp's corner of Desolace, reported as Shen'dralas
  MOCK.event("ZONE_CHANGED_NEW_AREA")
  MOCK.advance(1)
  check(sectionId() == "desolace-35", "the guide stays on Desolace at the Valley of Bones: " .. tostring(sectionId()))
end

-- In game the Stranglethorn guide stopped on "Turn in - Favor for Krazek" ("Give Krazek four Lesser
-- Bloodstone Ore if you brought them") with Return to Corporal Kaleb next: nothing in the route ever
-- sent the player for the ore. The favor now shows only while your bags hold four ore, and a turn-in
-- the log says isn't ready leaves the route alone (its follow-up waits with it).
-- Reported from the game: in Ironforge with the Booty Bay flight path, the Stranglethorn chapter
-- said "Take the boat from Ratchet's dock to Booty Bay". On the boat's destination continent, away
-- from its dock, the route passes the boat and goes on to Booty Bay.
function S.questBoatNotNeeded()
  MOCK.race, MOCK.level, MOCK.questMap, MOCK.questX, MOCK.questY = "Human", 37, 1455, 55.9, 47.9
  local stv
  for _, section in ipairs(LevelingCodexQuests.ALLIANCE.sections) do
    if section.id == "stv-36" then
      stv = section
      for _, step in ipairs(section.steps) do
        if step.type == "boat" then break end
        if step.quest then MOCK.questDone[step.quest] = true end
      end
    end
  end
  MOCK.questDone[1180], MOCK.questDone[1040] = nil, nil
  MOCK.questLog = { { questID = 1180, isComplete = false }, { questID = 1040, isComplete = false } }
  S.login()
  local Q = MOCK.ns.quests
  taxiMap({ { "Ironforge, Dun Morogh", "CURRENT" }, { "Booty Bay, Stranglethorn", "REACHABLE" } })
  TaxiFrame:Hide()
  Q.jump(stv)
  MOCK.advance(0.5)
  local row = Q.current()
  check(row and row.section.id == "stv-36" and row.step.type ~= "boat",
    "in Ironforge the boat from Ratchet is passed: " .. tostring(row and (row.step.type .. " " .. tostring(row.step.quest) .. " " .. tostring(row.step.text))))
  local boat
  for _, r in ipairs((Q.rows())) do
    if r.section == stv and r.step.type == "boat" then boat = r end
  end
  check(boat and boat.state == "skipped" and Q.reason(boat):find("already on the continent", 1, true),
    "the route says why: " .. tostring(boat and boat.state) .. " " .. tostring(boat and Q.reason(boat)))
  -- At Ratchet's dock the boat is the way.
  walkTo(1413, 63.5, 38.4)
  MOCK.advance(0.5)
  row = Q.current()
  check(row and (row.step.type == "boat" or row.step.type == "getfp"), "at Ratchet the dock steps come back: " .. tostring(row and row.step.type))
end

function S.questFavorForKrazek()
  MOCK.race, MOCK.level, MOCK.questMap, MOCK.questX, MOCK.questY = "Human", 37, 1434, 27.0, 77.3
  for _, section in ipairs(LevelingCodexQuests.ALLIANCE.sections) do
    if section.id == "stv-36" then
      for _, step in ipairs(section.steps) do
        if step.type == "accept" and step.quest == 627 then break end
        if step.quest and step.quest ~= 210 and step.quest ~= 201 then MOCK.questDone[step.quest] = true end
      end
    end
  end
  MOCK.questDone[210], MOCK.questDone[201] = true, true
  MOCK.questLog = {}
  S.login()
  LevelingCodexDB.questOptional = true -- "Every quest": the favor is an optional quest
  slash("quests")
  stepTool("Resume active quest")
  MOCK.advance(0.3)
  local Q = MOCK.ns.quests
  local function stateOf(kind, quest)
    for _, row in ipairs((Q.rows())) do
      if row.section.id == "stv-36" and row.step.type == kind and row.step.quest == quest then return row.state end
    end
  end
  local function at() local row = Q.current(); return row and row.step.type .. ":" .. tostring(row.step.quest) end
  check(stateOf("accept", 627) == "filtered", "without the ore the favor stays out of the route: " .. tostring(stateOf("accept", 627)))
  check(stateOf("accept", 622) == "filtered", "and so does its follow-up: " .. tostring(stateOf("accept", 622)))
  check(at() ~= "accept:627" and at() ~= "turnin:627" and at() ~= "accept:622", "the route moves on: " .. tostring(at()))
  -- The case from the game: the favor already in the log without the ore.
  MOCK.questLog = { { questID = 627, isComplete = false, objectives = { { text = "Lesser Bloodstone Ore: 0/4", finished = false } } } }
  MOCK.event("QUEST_LOG_UPDATE")
  MOCK.advance(1)
  check(stateOf("turnin", 627) == "filtered", "a favor in the log without the ore doesn't stop the route: " .. tostring(stateOf("turnin", 627)))
  check(at() ~= "turnin:627" and at() ~= "accept:622", "the route is not held at Krazek: " .. tostring(at()))
  -- With four ore in your bags the favor is on the route again.
  MOCK.questLog = {}
  MOCK.bags[4278] = 4
  MOCK.event("QUEST_LOG_UPDATE")
  MOCK.event("BAG_UPDATE_DELAYED")
  MOCK.advance(1)
  check(stateOf("accept", 627) ~= "filtered", "with four ore the favor shows: " .. tostring(stateOf("accept", 627)))
  MOCK.bags[4278] = nil
end

-- The same spot after a /reload or a login there: the Desolace work in the log keeps the guide on Desolace.
function S.questStayInDesolaceLogin()
  MOCK.race, MOCK.level, MOCK.questMap, MOCK.questX, MOCK.questY = "NightElf", 39, 2652, 35.5, 30.5
  for _, section in ipairs(LevelingCodexQuests.ALLIANCE.sections) do
    if section.id == "desolace-35" then
      for _, step in ipairs(section.steps) do
        if step.type == "complete" and step.quest == 261 then break end
        if step.quest and step.quest ~= 261 then MOCK.questDone[step.quest] = true end
      end
    end
  end
  MOCK.questLog = { { questID = 261, isComplete = false } }
  S.login()
  MOCK.advance(1)
  local row = MOCK.ns.quests.current()
  check(row and row.section.id == "desolace-35", "logging in at the Valley of Bones keeps Desolace: " .. tostring(row and row.section.id))
end

-- In game the "Accept - Kodo Roundup" step stayed on screen after Smeed gave the quest (the item
-- button already showed the Kombobulator from the log). The window was showing the pickup picked
-- from the route list (an earlier step, the flight path, was still the route's), and the game
-- finishing a step you look at didn't move the look on.
function S.questKodoRoundupAccept()
  MOCK.race, MOCK.level, MOCK.questMap, MOCK.questX, MOCK.questY = "NightElf", 36, 1443, 60.8, 61.8
  for _, section in ipairs(LevelingCodexQuests.ALLIANCE.sections) do
    if section.id == "desolace-35" then
      for _, step in ipairs(section.steps) do
        if step.type == "accept" and step.quest == 5561 then break end
        if step.quest and step.quest ~= 5501 and step.quest ~= 1459 then MOCK.questDone[step.quest] = true end
      end
    end
  end
  MOCK.questLog = { { questID = 5501, isComplete = false }, { questID = 1459, isComplete = false } }
  S.login()
  MOCK.advance(0.3)
  local frame = questViewer()
  local Q = MOCK.ns.quests
  local function at() local row = Q.current(); return row and row.key end
  check(at() ~= "desolace-35:accept:5561:1", "an earlier step is the route's: " .. tostring(at()))
  slash("quests")
  local button = routeStep("Accept - Kodo Roundup")
  check(button, "the route lists the Kodo Roundup pickup")
  button:Click()
  check(at() == "desolace-35:accept:5561:1" and questText(frame, "Accept - Kodo Roundup"), "the window shows the pickup")
  table.insert(MOCK.questLog, { questID = 5561, isComplete = false })
  MOCK.event("QUEST_ACCEPTED", 5561)
  MOCK.event("QUEST_LOG_UPDATE")
  MOCK.advance(1)
  check(at() == "desolace-35:complete:5561:1" and not questText(frame, "Accept - Kodo Roundup"),
    "accepting the quest moves the window on to its work: " .. tostring(at()))
end

----------------------------------------------------------------------------
-- The guide's place between sessions (charDB.questPlace)
----------------------------------------------------------------------------

-- Player report (CurseForge, 2026-11-27): "my quests don't seem right compared to my last play".
-- In Thelsamar with Vidra's, Kadrell's and Grenhild's quests in the log, the guide worked its place
-- out again at login and jumped to Grenhild's jar quest, past Brock's errands the player was on.
local function lochLog()
  MOCK.race, MOCK.level, MOCK.questMap, MOCK.questX, MOCK.questY = "Dwarf", 12, 1432, 35, 47
  MOCK.questDone[414] = true
  LevelingCodexCharDB = { questFlights = { ["Thelsamar, Loch Modan"] = true } }
  MOCK.questLog = { { questID = 418, objectives = { { text = "Boar Intestines: 0/3" } } },
    { questID = 416, objectives = { { text = "Tunnel Rat Ear: 0/12" } } },
    { questID = 1339, isComplete = true }, { questID = 86667, objectives = { { text = "Ceramic Jar: 0/1" } } } }
end

local BROCK = { key = "loch-modan:accept:6387:1", section = "loch-modan", quest = 6387, type = "accept", pos = 15 }

-- Without a saved place: the guide stays in the chapter's earlier steps here, not at the jar quest.
function S.questLoginSameChapter()
  lochLog()
  S.login()
  MOCK.event("QUEST_LOG_UPDATE")
  local row = MOCK.ns.quests.current()
  check(row and row.key == BROCK.key,
    "logging in at Thelsamar keeps the steps before the jar quest: " .. tostring(row and row.key))
end

-- With a saved place: the step you left off on, through the log arriving and the zone event.
function S.questPlaceRestore()
  lochLog()
  LevelingCodexCharDB.questPlace = { v = 1, section = "loch-modan", step = BROCK, main = BROCK }
  S.login()
  local Q = MOCK.ns.quests
  check(Q.current() and Q.current().key == BROCK.key, "login carries on from Brock's pickup: " .. tostring(Q.current() and Q.current().key))
  MOCK.event("QUEST_LOG_UPDATE")
  MOCK.event("ZONE_CHANGED_NEW_AREA")
  MOCK.advance(1)
  check(Q.current().key == BROCK.key, "the quest log and the zone event keep it: " .. Q.current().key)
  -- the game finishing the saved step moves on as usual
  table.insert(MOCK.questLog, { questID = 6387, isComplete = true })
  MOCK.event("QUEST_ACCEPTED", 6387)
  MOCK.event("QUEST_LOG_UPDATE")
  check(Q.current().key == "loch-modan:turnin:6387:1", "accepting it moves on: " .. Q.current().key)
  check(LevelingCodexCharDB.questPlace.step.key == "loch-modan:turnin:6387:1", "the new step is saved")
  local line
  for _, l in ipairs(MOCK.ns.questDebugLines()) do if l:find("guide place") then line = l end end
  check(line and line:find("restored loch%-modan:accept:6387:1"), "/codex debug says the place was restored: " .. tostring(line))
  -- later zone changes catch up as before: the hold is only for the login
  MOCK.questMap, MOCK.questX, MOCK.questY = 1455, 50, 50
  MOCK.event("ZONE_CHANGED_NEW_AREA")
  MOCK.questMap, MOCK.questX, MOCK.questY = 1432, 35, 47
  MOCK.event("ZONE_CHANGED_NEW_AREA")
  check(Q.current().section.id == "loch-modan", "back in Loch Modan the chapter stays")
end

-- A new version moved the steps: a quest step is found by its quest, a travel step near its old spot.
function S.questPlaceShifted()
  lochLog()
  local moved = { key = "loch-modan:accept:6387:1", section = "loch-modan", quest = 6387, type = "accept", pos = 40 }
  LevelingCodexCharDB.questPlace = { v = 1, section = "loch-modan", step = moved, shapes = { ["loch-modan"] = "1:1" },
    visited = { ["loch-modan:goto:25:1"] = true } }
  S.login()
  local Q = MOCK.ns.quests
  check(Q.current().key == BROCK.key, "the saved quest step is found again: " .. Q.current().key)
  check(not (LevelingCodexCharDB.questPlace.visited or {})["loch-modan:goto:25:1"], "a travel arrival from another shape isn't carried over")
end

-- A saved place the route no longer has, and Find my place / /codex resync.
function S.questPlaceResync()
  lochLog()
  LevelingCodexCharDB.questPlace = { v = 1, section = "no-such-chapter",
    step = { key = "no-such-chapter:accept:1:1", section = "no-such-chapter", quest = 1, type = "accept", pos = 1 } }
  S.login()
  local Q = MOCK.ns.quests
  check(Q.current() and Q.current().section.id == "loch-modan", "an unknown saved chapter falls back to the quest log")
  -- now a place that no longer matches the quest log: resync works it out again
  local before = Q.current().key
  slash("quests")
  stepTool("Find my place")
  check(chatHas("found your place from your quest log"), "Find my place says where you are")
  check(Q.current().section.id == "loch-modan", "Find my place stays in Loch Modan")
  slash("resync")
  check(Q.current().key == before or Q.current().section.id == "loch-modan", "/codex resync works too")
end

-- Esc > Options > AddOns > Leveling Codex holds the Settings tab's pages; both read and write the
-- same settings, so a change in either place shows in the other.
function S.addonOptions()
  S.login()
  local main = MOCK.optionPanels["Leveling Codex"]
  check(main, "the Codex has a category in the game's Options")
  for _, name in ipairs({ "Quest Codex", "Quest Codex/Map and arrow", "Quest Codex/Group", "Talent Codex",
    "Profession Codex", "Loot Codex", "Journey Codex", "Auction Codex", "Helper Codex" }) do
    check(MOCK.optionPanels[name], "each module has its own entry: " .. name)
  end
  check(not MOCK.optionPanels["Leveling Codex/Helpers"], "the old subcategories are gone")
  check(MOCK.minimal or (MOCK.optionOrder[1] and MOCK.optionOrder[1].name == "Leveling Codex"), "listed under AddOns")
  local auction = MOCK.openOptions("Auction Codex")
  check(questText(auction, "PRICE SHARING") and questText(auction, "Auction Codex"), "the Auction Codex page has price sharing")
  local journeyPage = MOCK.openOptions("Journey Codex")
  check(questText(journeyPage, "JOURNEY POP-UPS"), "the Journey Codex page has its pop-ups")
  local function box(root, label) return findButton(root, function(l) return l == label end) end
  -- Options -> Codex
  local helpers = MOCK.openOptions("Helper Codex")
  check(questText(helpers, "VENDOR") and questText(helpers, "MAILBOX") and not questText(helpers, "PRICE SHARING"), "the Helper Codex page has its sections")
  local sell = box(helpers, "Sell grey items at vendors")
  check(sell and sell:GetChecked(), "junk selling starts on")
  sell:Click()
  check(LevelingCodexDB.noAutoSell and not sell:GetChecked(), "unticking it turns junk selling off")
  slash("")
  click(win(), "Settings")
  click(win(), "Helpers")
  local inCodex = box(win(), "Sell grey items at vendors")
  check(inCodex and not inCodex:GetChecked(), "the Codex's tab shows it off too")
  -- Codex -> Options
  click(win(), "Repair at vendors")
  check(LevelingCodexDB.noAutoRepair, "the Codex's tab turns repairing off")
  MOCK.advance(1)
  check(not box(helpers, "Repair at vendors"):GetChecked(), "the Options page follows within a second")
  -- choices and steppers
  local questing = MOCK.openOptions("Quest Codex")
  check(not helpers:IsShown(), "one page at a time")
  click(questing, "Always skip")
  check(LevelingCodexDB.questEliteMode == "skip", "the elite choice is saved")
  check(box(questing, "Always skip").codexOn and not box(questing, "Ask").codexOn, "and lit")
  click(questing, "Quest item horizontal +")
  check(questText(questing, "5 px"), "the quest item button's offset moves")
  local map = MOCK.openOptions("Quest Codex/Map and arrow")
  click(map, "Step window size +")
  check(math.abs((tonumber(LevelingCodexDB.questViewerScale) or 0) - 1.1) < 0.001, "the step window grows")
  check(questText(map, "110%"), "and the page says its size")
  local group = MOCK.openOptions("Quest Codex/Group")
  click(group, "Share guide quests with my party")
  check(LevelingCodexDB.questShareParty == false, "quest sharing turns off")
  local general = MOCK.openOptions("Leveling Codex")
  click(general, "Codex (gold)")
  check(box(general, "Codex (gold)").codexOn, "the theme switches")
  click(general, "Level-up messages in chat")
  check(LevelingCodexDB.quiet, "chat messages go quiet")
  -- opening the game's Options from the Codex and from chat
  MOCK.openedCategory = nil
  slash("options Helpers")
  check(MOCK.openedCategory ~= nil, "/codex options opens the game's Options")
  slash("debug")
  check(chatHas("game options: " .. (MOCK.minimal and "interface options" or "settings")), "debug says how the pages were added")
  check(not chatHas("last error"), "no page failed to draw")
end

-- Codex to Codex: a flood is cut off, a blocked journal is not heard, a stranger's whisper is not a
-- request, cards from one player wait their turn; notes show on tooltips and when they join.
function S.journeyGuard()
  MOCK.mapInfo = STATS_MAPS
  S.login()
  MOCK.advance(3)
  local J = MOCK.ns.journey
  local So = J.social
  local j = LevelingCodexCharDB.journey
  MOCK.party = true
  MOCK.partyMembers = { { name = "Mal", level = 5, class = "ROGUE" }, { name = "Ann", level = 5, class = "MAGE" } }
  MOCK.event("GROUP_ROSTER_UPDATE")
  MOCK.advance(1)
  if not MOCK.minimal then
  -- a flood from one player: the bucket runs dry, then the sender is ignored for the session
  for i = 1, 30 do MOCK.event("CHAT_MSG_ADDON", "LevCodexJ", "TS;Tester", "PARTY", "Mal") end
  check(So.flooded.Mal and So.guard.flooded == 1, "a player who keeps sending is ignored (" .. tostring(So.guard.dropped) .. " dropped)")
  check(chatHas("sending too much"), "the flood is said in chat once")
  local toasts = 0
  for _, e in ipairs(j.events) do if e.k == "toast" and e.who == "Mal" then toasts = toasts + 1 end end
  check(toasts <= 1, "thirty toasts write at most one moment (" .. toasts .. ")")
  -- a stranger's whispered request is dropped
  MOCK.event("CHAT_MSG_ADDON", "LevCodexJ", "SQ;Tester", "WHISPER", "Nobody")
  check(So.guard.strangers == 1, "a whispered request from a stranger is dropped")
  -- a blocked journal
  So.setBlocked("Ann", true)
  check(So.blocked("Ann") and j.blocked.Ann, "a journal can be blocked")
  MOCK.event("CHAT_MSG_ADDON", "LevCodexJ", "TS;Tester", "PARTY", "Ann")
  check(So.guard.blocked >= 1 and not journeyHas("toast", "Ann"), "a blocked journal's toast is not heard")
  So.setBlocked("Ann", false)
  check(not So.blocked("Ann"), "and unblocked again")
  -- the card budget: a second card from the same player within two minutes goes to chat
  check(So.cardIn("Ann", "A", "b", {}) == true and So.cardIn("Ann", "A", "b", {}) == false, "one card per player at a time")
  end
  -- a note: on the tooltip, and said when they join the party
  J.companions.setNote("Bo", "Lent me 2g, pay back")
  local lines = So.tooltipLines("Bo")
  check(lines and lines[2] and lines[2]:find("pay back", 1, true), "the note shows on their tooltip")
  LevelingCodexDB.noJourneyTooltip = true
  check(So.tooltipLines("Bo") == nil, "the tooltip setting turns it off")
  LevelingCodexDB.noJourneyTooltip = nil
  MOCK.chat = {}
  MOCK.partyMembers[3] = { name = "Bo", level = 6, class = "WARRIOR" }
  MOCK.event("GROUP_ROSTER_UPDATE")
  MOCK.advance(1)
  check(MOCK.minimal or chatHas("Your note on Bo"), "joining the party says your note")
  -- the sender side: a second toast too soon says when
  MOCK.chat = {}
  So.toast("Bo")
  So.toast("Bo")
  check(MOCK.minimal or chatHas("raise another toast to Bo in"), "a second toast says when it can go")
  -- the list of companions: views and pages
  for i = 1, 20 do
    j.pals["Pal" .. i] = { seconds = 120 + i, class = "MAGE", first = time() - i * 86400 * 3, level = 5 }
  end
  slash("")
  click(win(), "Journey")
  click(win(), "Companions")
  check(J.pageError == nil, "the Companions page draws: " .. tostring(J.pageError))
  local allB = findButton(win(), function(l) return l:find("^All %(%d+%)$") ~= nil end)
  local allLabel = allB and labelOf(allB)
  check(allLabel ~= nil, "the list has an All view with a count")
  click(win(), allLabel)
  check(questText(win(), "Page 1 of"), "a long list is paged")
  click(win(), "Companions next")
  check(questText(win(), "Page 2 of"), "the next page turns")
end

-- What happens inside a dungeon: a boss's time, a clutch save, a find, someone leaving, the run's story.
function S.journeyDungeons()
  MOCK.mapInfo = STATS_MAPS
  S.login()
  MOCK.advance(3)
  local J = MOCK.ns.journey
  local j = LevelingCodexCharDB.journey
  if MOCK.minimal then
    slash("")
    click(win(), "Journey")
    click(win(), "Trophies")
    check(J.pageError == nil, "Trophies draws without dungeon events: " .. tostring(J.pageError))
    return
  end
  MOCK.party = true
  MOCK.partyMembers = { { name = "Ann", level = 20, class = "MAGE" }, { name = "Bo", level = 20, class = "PRIEST" },
    { name = "Cy", level = 20, class = "ROGUE" } }
  MOCK.event("GROUP_ROSTER_UPDATE")
  MOCK.instanceName, MOCK.instanceID = "The Deadmines", 36
  MOCK.event("PLAYER_ENTERING_WORLD", false, false)
  MOCK.event("ENCOUNTER_START", 1, "Rhahk'Zor", 1, 5)
  MOCK.advance(42)
  MOCK.event("ENCOUNTER_END", 1, "Rhahk'Zor", 1, 5, 1)
  MOCK.advance(1)
  local boss = journeyHas("boss", "Rhahk'Zor")
  check(boss and boss.d and boss.d:find("down in 0:4", 1, true) and boss.d:find("nobody fell", 1, true),
    "a boss remembers how long it took (" .. tostring(boss and boss.d) .. ")")
  -- two of the party down when the next boss falls, and you still standing
  MOCK.partyMembers[1].dead, MOCK.partyMembers[2].dead = true, true
  MOCK.advance(2)
  MOCK.event("ENCOUNTER_START", 2, "Sneed", 1, 5)
  MOCK.advance(30)
  MOCK.event("ENCOUNTER_END", 2, "Sneed", 1, 5, 1)
  check(journeyHas("clutch", "Sneed"), "a boss downed with the party on the floor is a clutch moment")
  MOCK.partyMembers[1].dead, MOCK.partyMembers[2].dead = nil, nil
  -- a blue drop
  MOCK.lootItems[5196] = { name = "Smite's Reaver", quality = 3 }
  MOCK.event("CHAT_MSG_LOOT", "You receive loot: |cff0070dd|Hitem:5196::::::::|h[Smite's Reaver]|h|r.")
  MOCK.advance(3)
  check(journeyHas("loot", "Smite's Reaver"), "a blue found inside is a moment")
  -- someone leaves after a while, someone fills the gap
  MOCK.advance(200)
  MOCK.partyMembers[3] = { name = "Dee", level = 20, class = "WARRIOR" }
  MOCK.event("GROUP_ROSTER_UPDATE")
  check(journeyHas("left", "Cy") and journeyHas("joined", "Dee"), "a change of company mid-run is written")
  MOCK.advance(400)
  MOCK.instanceName, MOCK.instanceID = nil, nil
  MOCK.event("PLAYER_ENTERING_WORLD", false, false)
  local run = journeyHas("run", "The Deadmines")
  check(run and run.d and run.d:find("Smite's Reaver", 1, true), "the run's story names its best find (" .. tostring(run and run.d) .. ")")
  local rec = j.delves and j.delves["The Deadmines"]
  check(rec and rec.runs == 1 and rec.bosses["Rhahk'Zor"] and rec.bosses["Rhahk'Zor"].k == 1, "the dungeon's record is kept")
  slash("")
  click(win(), "Journey")
  click(win(), "Trophies")
  check(questText(win(), "DUNGEON RECORDS") and questText(win(), "The Deadmines"), "Trophies has the dungeon records")
  check(J.pageError == nil, "Trophies draws: " .. tostring(J.pageError))
end

-- The party's own moments: a level at your side, a raise, a stranger's invite, the parting.
function S.journeyParty()
  MOCK.mapInfo = STATS_MAPS
  S.login()
  MOCK.advance(3)
  local J = MOCK.ns.journey
  if MOCK.minimal then return end
  MOCK.event("PARTY_INVITE_REQUEST", "Ann-Realm")
  MOCK.party = true
  MOCK.partyMembers = { { name = "Ann", level = 6, class = "MAGE" } }
  MOCK.event("GROUP_ROSTER_UPDATE")
  check(journeyHas("invite", "Ann"), "a stranger's invite you took is a moment")
  MOCK.advance(70)
  MOCK.partyMembers[1].level = 7
  MOCK.advance(2)
  check(journeyHas("cheer", "Ann"), "a companion's level at your side is a cheer")
  MOCK.partyMembers[1].dead = true
  MOCK.advance(2)
  MOCK.spells[2006] = "Resurrection"
  MOCK.event("UNIT_SPELLCAST_SUCCEEDED", "player", "cast-9", 2006)
  MOCK.partyMembers[1].dead = nil
  MOCK.advance(2)
  check(journeyHas("raised", "Ann"), "raising a party member is a moment")
  MOCK.advance(1000)
  MOCK.partyMembers = {}
  MOCK.party = nil
  MOCK.event("GROUP_ROSTER_UPDATE")
  local parted = journeyHas("parted", "Ann")
  check(parted and parted.with == "Ann", "a long group's end is written")
end

-- Places discovered, faction standing and new abilities (JourneyExplore.lua).
function S.journeyExplore()
  MOCK.mapInfo = STATS_MAPS
  S.login()
  MOCK.advance(12)
  local J = MOCK.ns.journey
  local Ex = J.explore
  -- the minimal client has neither event: its lines go straight to the reader
  local function sys(text) if MOCK.minimal then Ex.line(text) else MOCK.event("CHAT_MSG_SYSTEM", text) end end
  if not MOCK.minimal then MOCK.event("UI_INFO_MESSAGE", 0, "Discovered: Goldshire") end
  sys("Discovered: Goldshire")
  sys("Discovered Fargodeep Mine: 15 experience gained.")
  check(Ex.placeCount() == 2, "two places discovered, the doubled line once: " .. Ex.placeCount())
  local e = journeyHas("discover", "Goldshire")
  check(e and e.who == "Goldshire" and not e.s:find("%%"), "a discovery is a moment naming the place")
  sys("Discovered: Goldshire")
  check(Ex.placeCount() == 2, "a place is only discovered once")
  if not MOCK.minimal then
    check(#Ex.placesOn("Elwynn Forest") == 2, "the places are kept by land")
  end
  sys("You are now Friendly with Stormwind.")
  local st = journeyHas("standing", "Stormwind")
  check(st and st.n == 5 and not st.s:find("%%"), "a new standing is a moment")
  sys("You are now Friendly with Stormwind.")
  local n = 0
  for _, ev in ipairs(LevelingCodexCharDB.journey.events) do if ev.k == "standing" then n = n + 1 end end
  check(n == 1, "the same standing again writes nothing")
  sys("You have learned a new spell: |cff71d5ff|Hspell:845|h[Cleave]|h|r.")
  sys("You have learned a new spell: Rend (Rank 2).")
  sys("You have learned a new ability: Hamstring.")
  check(not journeyHas("learned"), "a trainer visit waits for its last line")
  MOCK.advance(10)
  local le = journeyHas("learned", "Cleave and Hamstring")
  check(le and not le.s:find("Rend", 1, true), "one moment for the visit's new abilities, no later ranks: " .. tostring(le and le.s))
  local today = J.deeds.today()
  check(today:find("Friendly with Stormwind", 1, true) and today:find("new places", 1, true), "today's entry tells them: " .. today)
  slash("")
  click(win(), "Journey")
  click(win(), "Trophies")
  check(questText(win(), "CORNERS OF THE MAP") and questText(win(), "STANDING AMONG THE FACTIONS"), "Trophies has the places and the factions")
  click(win(), "Map")
  if not MOCK.minimal then
    check(questText(win(), "PLACES DISCOVERED") and questText(win(), "Places discovered"), "the Map page lists the land's places")
  end
  click(win(), "Story")
  check(J.pageError == nil and (J.voice.lastError == nil), "the book draws with the new moments: " .. tostring(J.pageError or J.voice.lastError))
end

-- The sky the journal pictures (JourneyWeather.lua): stamped on moments, told on some quests, in chapters,
-- today's entry and Trophies.
function S.journeyWeather()
  MOCK.mapInfo = STATS_MAPS
  S.login()
  MOCK.advance(3)
  local J = MOCK.ns.journey
  local Wx = J.weather
  local function ascii(s) return type(s) == "string" and not s:find("[\128-\255]") and not s:find("%%") end
  check(Wx, "the weather module loads")
  -- the mock has no date(): the season comes from the journal's idea of today
  local today = J.mirth.today
  J.mirth.today = function() return 1, 10 end
  local winter = 1000
  local snowy = {}
  for _, k in ipairs(Wx.CLIMATES.Snow[1]) do snowy[k] = true end
  check(snowy[Wx.sky("Dun Morogh", winter)], "Dun Morogh in January gets a winter sky: " .. tostring(Wx.sky("Dun Morogh", winter)))
  check(Wx.sky("Dun Morogh", winter) == Wx.sky("Dun Morogh", winter + 60), "the sky holds for a while")
  J.mirth.today = function() return 7, 2 end
  local hot = Wx.sky("Tanaris", 1000)
  J.mirth.today = today
  check(hot == "heat" or hot == "sandstorm" or hot == "dust", "Tanaris in July is hot and dry: " .. tostring(hot))
  for key, sky in pairs(Wx.SKIES) do
    check(ascii(sky[1]) and ascii(sky[2]) and ascii(sky[3]), key .. " is ASCII")
  end
  if not MOCK.minimal then -- the minimal client gives no land to stand in
    local e = J.add("level", "Reached level 5", "Level 5")
    check(e and Wx.SKIES[e.sky or ""], "an outdoor moment gets its sky: " .. tostring(e and e.sky))
    local tails = 0
    for i = 1, 40 do
      local q = J.add("quest", "Gathered linen for the tailor number " .. i, "Quest: Linen " .. i)
      if q and q.s:find(", ", 1, true) then tails = tails + 1 end
      check(q and ascii(q.s), "a quest line stays ASCII")
    end
    check(tails > 0 and tails < 30, "some quest moments carry their sky (" .. tails .. " of 40)")
    local lines = J.tales.todayLines(0)
    local said = false
    for _, l in ipairs(lines) do if l:find("today", 1, true) and ascii(l) then said = true end end
    check(said, "today's entry tells the sky")
  end
  slash("")
  click(win(), "Journey")
  click(win(), "Trophies")
  check(questText(win(), "UNDER EVERY SKY"), "Trophies has UNDER EVERY SKY")
  click(win(), "Story")
  check(J.pageError == nil and (J.voice.lastError == nil), "the pages draw: " .. tostring(J.pageError or J.voice.lastError))
end

-- Holidays and world events (JourneyHolidays.lua).
function S.journeyHolidays()
  MOCK.mapInfo = STATS_MAPS
  S.login()
  MOCK.advance(3)
  local J = MOCK.ns.journey
  local Hd, Mi = J.holidays, J.mirth
  local today = Mi.today
  local function count(kind)
    local n = 0
    for _, e in ipairs(LevelingCodexCharDB.journey.events) do if e.k == kind then n = n + 1 end end
    return n
  end
  Mi.today = function() return 6, 10 end
  Hd.tick()
  check(count("holiday") == 0 and Hd.activeKey() == nil, "no holiday in early June")
  Mi.today = function() return 12, 20 end
  check(Hd.activeKey() == "winter", "Winter Veil by the date while the calendar is quiet")
  Hd.tick()
  local e = journeyHas("holiday")
  check(e and e.who == "Feast of Winter Veil" and not e.s:find("%%"), "the holiday's arrival is a moment: " .. tostring(e and e.s))
  Hd.tick()
  check(count("holiday") == 1, "an arrival is written once a year")
  local q = J.add("quest", "Turned in a quest", "Quest: Treats for Greatfather Winter", { q = 7023 })
  check(q.hol == "winter" and q.s:find("Treats for Greatfather Winter", 1, true), "a holiday quest gets the holiday's line: " .. q.s)
  local plainQ = J.add("quest", "Turned in a quest", "Quest: The Defias Brotherhood", { q = 65 })
  check(plainQ.hol == nil and plainQ.s:find("^Turned in a quest"), "other quests keep their own line")
  local festive
  for l = 11, 29 do
    local lv = J.add("level", "Reached level " .. l, nil, { l = l })
    if lv.s:find("Winter Veil", 1, true) then festive = lv end
  end
  check(festive and not festive.s:find("%%"), "some levels during Winter Veil get a festive line")
  check(J.deeds.today():find("Feast of Winter Veil is on", 1, true), "today's entry says the holiday is on")
  check(Mi.holiday() == "winter", "the funny moments follow the holiday")
  -- the game's calendar wins once it answers
  local had, hadDT = C_Calendar, C_DateAndTime
  C_Calendar = { GetNumDayEvents = function() return 1 end,
    GetDayEvent = function() return { title = "Darkmoon Faire (Elwynn Forest)", calendarType = "HOLIDAY" } end }
  C_DateAndTime = C_DateAndTime or { GetCurrentCalendarTime = function() return { month = 12, monthDay = 20, year = 2026 } end }
  check(Hd.active(true).darkmoon and not Hd.active(true).winter, "the calendar's holidays replace the dates")
  Hd.tick()
  check(journeyHas("holiday", "Darkmoon"), "the Faire's arrival is written")
  MOCK.subZone = "Darkmoon Faire"
  local n = count("holiday")
  Hd.tick()
  Hd.tick()
  check(count("holiday") == n + 1, "a walk around the Faire is written once a month")
  C_Calendar, C_DateAndTime = had, hadDT
  Hd.calendarSeen = false
  MOCK.subZone = nil
  Mi.today = today
  slash("")
  click(win(), "Journey")
  click(win(), "Trophies")
  check(questText(win(), "FEASTS AND FESTIVALS"), "Trophies keeps the holidays")
  click(win(), "Story")
  check(J.pageError == nil and J.voice.lastError == nil, "the book draws: " .. tostring(J.pageError or J.voice.lastError))
end

-- The storybook Overview: today's entry in the narrator's voice and the tale so far.
function S.journeyMirth()
  MOCK.mapInfo = STATS_MAPS
  S.login()
  MOCK.advance(3)
  local J = MOCK.ns.journey
  local Mi = J.mirth
  local j = LevelingCodexCharDB.journey
  local function count(kind)
    local n = 0
    for _, e in ipairs(j.events) do if e.k == kind then n = n + 1 end end
    return n
  end
  local function ascii(s) return type(s) == "string" and not s:find("[\128-\255]") and not s:find("%%") end
  -- a funny moment of each kind reads cleanly
  for _, sit in ipairs({ "any", "swim", "inn", "city", "still", "ghost", "night", "Snow", "WARRIOR", "DRUID" }) do
    local e = Mi.trigger(sit)
    check(type(e) == "table" and e.k == "mirth" and ascii(e.s) and #e.s > 20, sit .. " writes a funny moment: " .. tostring(e and e.s))
  end
  -- the same pool doesn't repeat a line until it runs dry
  local seen, dup = {}, false
  j.mirth.used = {}
  for _ = 1, #Mi.LINES.swim do
    local e = Mi.trigger("swim")
    if seen[e.s] then dup = true end
    seen[e.s] = true
  end
  check(not dup, "a pool tells every line before repeating one")
  -- the tick: rare, spaced, at most a few a day
  j.mirth.last, j.mirth.dayN = nil, 0
  local roll = Mi.roll
  Mi.roll = function() return 1 end
  local before = count("mirth")
  MOCK.advance(Mi.TICK + 1)
  check(count("mirth") == before + 1, "a lucky quiet minute writes a funny moment")
  MOCK.advance(Mi.TICK * 3)
  check(count("mirth") == before + 1, "the next one waits " .. Mi.GAP .. " seconds")
  -- your own emote
  local me = UnitName("player")
  local function emote(text, who)
    if MOCK.minimal then Mi.emote(text, who) else MOCK.event("CHAT_MSG_TEXT_EMOTE", text, who) end
  end
  emote("You dance with joy.", me)
  check(journeyHas("mirth", "anc"), "your own /dance can make the journal")
  local n = count("mirth")
  emote("You dance with joy.", me)
  check(count("mirth") == n, "one dance a day is enough")
  emote("Ann dances with you.", "Ann")
  check(count("mirth") == n, "someone else's dance is not yours")
  Mi.roll = roll
  -- titles: new traits and more epithets
  j.closeCalls = 12
  local found
  for _, t in ipairs(J.voice.traits(j)) do if t[1] == "survivor" then found = true end end
  check(found, "twelve close calls make you a survivor")
  check(#J.voice.TRAITS.wanderer.epithets >= 8 and J.voice.TRAITS.jester and J.voice.TRAITS.nightowl, "more titles to wear")
  local ep = J.voice.epithet(j)
  check(type(ep) == "string" and ascii(ep), "an epithet: " .. tostring(ep))
  -- deaths: the first, a milestone, a fall with no killer, a critter
  j.deaths = 1
  local e = J.add("death", "Fell to Hogger", "Death 1", { who = "Hogger" })
  check(Mi.lastDeath == "first" and ascii(e.s) and e.s:find("Hogger", 1, true), "the first death has its own line: " .. e.s)
  j.deaths = 25
  e = J.add("death", "Fell to a wolf", "Death 25", { who = "Young Wolf" })
  check(Mi.lastDeath == "milestone" and e.s:find("25", 1, true), "the 25th death is a milestone: " .. e.s)
  j.deaths = 26
  MOCK.advance(400)
  Mi.lastDeath = nil
  e = J.add("death", "Died", "Death 26", nil)
  check((Mi.lastDeath == "fall" or e.s == "Died") and ascii(e.s), "a death with no killer may read as a fall: " .. e.s)
  local falls = 0
  for k = 1, 8 do
    MOCK.advance(400)
    j.deaths = 26 + k
    Mi.lastDeath = nil
    J.add("death", "Died", "Death", nil)
    if Mi.lastDeath == "fall" then falls = falls + 1 end
  end
  check(falls > 0 and falls < 8, "some deaths with no killer are falls, not all: " .. falls)
  j.deaths = 26
  j.deaths = 27
  MOCK.advance(90)
  e = J.add("death", "Fell to Hogger", "Death 27", { who = "Hogger" })
  check(ascii(e.s), "a death soon after another reads cleanly: " .. e.s)
  -- the quest log's margin
  for _, args in ipairs({ { { ready = true }, "Fair" }, { {}, "Far too hard" }, { {}, "Trivial" }, { {}, "Fair" } }) do
    local m = Mi.margin(783, args[1], args[2])
    check(ascii(m) and #m > 5, "a margin note for " .. args[2] .. ": " .. tostring(m))
  end
  -- fellowship milestones for deeds together
  local t = J.now()
  j.fellowships["Ann"] = { formed = t - 9000, first = t - 9000, secs = 9000, quests = 9, bosses = 0 }
  Mi.bandDeeds({ with = "Ann" })
  j.fellowships["Ann"].quests = 10
  local before2 = count("fellowship")
  Mi.bandDeeds({ with = "Ann" })
  check(count("fellowship") == before2 + 1 and journeyHas("fellowship", "10"), "ten quests together is a fellowship milestone")
  Mi.bandDeeds({ with = "Ann" })
  check(count("fellowship") == before2 + 1, "a milestone is written once")
  -- the book shows it all
  slash("")
  click(win(), "Journey")
  check(J.pageError == nil and Mi.lastError == nil, "the Journey draws: " .. tostring(J.pageError or Mi.lastError))
  click(win(), "Story")
  check(J.pageError == nil and J.voice.lastError == nil, "the chapter with funny moments draws: " .. tostring(J.pageError or J.voice.lastError))
  click(win(), "Fellowships")
  check(J.pageError == nil, "the Fellowships page draws: " .. tostring(J.pageError))
  for _, style in ipairs({ "chronicle", "fireside", "bard" }) do
    J.voice.setStyle(style)
    local prose = J.voice.chapterProse(J.level(), j.events, nil, true)
    check(type(prose) == "string" and not prose:find("%%"), style .. " tells a chapter with funny moments")
    local today = J.deeds.today()
    check(not today:find("%%"), style .. " tells the day")
  end
end

function S.journeyHonours()
  MOCK.mapInfo = STATS_MAPS
  S.login()
  MOCK.advance(3)
  local J = MOCK.ns.journey
  local Mi, Ho = J.mirth, J.honours
  local j = LevelingCodexCharDB.journey
  local function count(kind)
    local n = 0
    for _, e in ipairs(j.events) do if e.k == kind then n = n + 1 end end
    return n
  end
  local function ascii(s) return type(s) == "string" and not s:find("[\128-\255]") and not s:find("%%") end
  -- full bags, once a day
  local n = count("mirth")
  local function errorMsg(text) if MOCK.minimal then Mi.errorMessage(3, text) else MOCK.event("UI_ERROR_MESSAGE", 3, text) end end
  errorMsg("Inventory is full.")
  check(count("mirth") == n + 1 and journeyHas("mirth", "bag"), "full bags make a funny moment")
  errorMsg("Inventory is full.")
  check(count("mirth") == n + 1, "full bags only once a day")
  -- stepping away (not within ten minutes of the last one)
  MOCK.advance(700)
  MOCK.afk = true
  if MOCK.minimal then Mi.flags("player") else MOCK.event("PLAYER_FLAGS_CHANGED", "player") end
  check(count("mirth") == n + 2, "going AFK makes a funny moment")
  MOCK.afk = false
  -- /played: the first reading only notes it, a new day played is a line
  if MOCK.minimal then Mi.played(3600) else MOCK.event("TIME_PLAYED_MSG", 3600, 600) end
  check(count("mirth") == n + 2, "the first /played only notes where you are")
  if MOCK.minimal then Mi.played(90000) else MOCK.event("TIME_PLAYED_MSG", 90000, 600) end
  local e = journeyHas("mirth", "one day")
  check(e and ascii(e.s), "a day played is a funny moment: " .. tostring(e and e.s))
  -- holidays
  local today = Mi.today
  for _, d in ipairs({ { 12, 24, "winter" }, { 10, 31, "hallow" }, { 2, 14, "love" }, { 4, 1, "fools" }, { 6, 10, nil } }) do
    Mi.today = function() return d[1], d[2] end
    check(Mi.holiday() == d[3], d[1] .. "/" .. d[2] .. " is " .. tostring(d[3]))
    if d[3] then
      local list = Mi.situations()
      check(list[1] == d[3], "the time of year is the first situation")
      local m = Mi.trigger(d[3])
      check(m and ascii(m.s), d[3] .. " has its lines: " .. tostring(m and m.s))
    end
  end
  Mi.today = today
  -- titles: the first look only notes them, a new deed writes a moment
  Ho.check(true)
  local t0 = count("title")
  for _ = 1, 10 do J.add("mirth", "Tripped over nothing", "A funny thing happened") end
  Ho.check(true)
  check(count("title") == t0 + 1 and journeyHas("title", "Keeper of Fools"), "ten funny moments earn Keeper of Fools")
  Ho.check(true)
  check(count("title") == t0 + 1, "a title is announced once")
  check(Ho.isEarned("Keeper of Fools"), "the deed title is earned")
  -- wearing it
  check(Ho.wear("Boss-Breaker") == false, "a title not earned can't be worn")
  check(Ho.wear("Keeper of Fools") and J.voice.epithet(j) == "Keeper of Fools", "the title you wear is your epithet")
  slash("")
  click(win(), "Journey")
  check(questText(win(), "Keeper of Fools"), "the cover shows the title you wear")
  click(win(), "Trophies")
  check(questText(win(), "TITLES") and questText(win(), "Wearing: Keeper of Fools") and questText(win(), "NOT YET EARNED"),
    "the Trophies page lists your titles")
  check(J.pageError == nil and Ho.lastError == nil, "the Trophies page draws: " .. tostring(J.pageError or Ho.lastError))
  check(questText(win(), "1 title") and not questText(win(), "Boss-Breaker"), "titles fold by group, locked ones folded away")
  click(win(), "Titles not yet earned")
  check(questText(win(), "Boss-Breaker"), "the locked titles open on a click")
  click(win(), "Titles not yet earned")
  click(win(), "Title none")
  check(j.title == false and J.voice.epithet(j) == nil, "you can wear no title")
  click(win(), "Title auto")
  check(j.title == nil, "or let the journal choose")
  click(win(), "Title Keeper of Fools")
  check(j.title == "Keeper of Fools", "clicking a title wears it")
  -- more deeds, and the facts card
  j.placeN = 50
  Ho.check(true)
  check(Ho.isEarned("the Pathfinder"), "discovering 50 places earns the Pathfinder")
  local facts = Ho.facts(j)
  for _, f in ipairs(facts) do
    check(type(f[1]) == "string" and not tostring(f[2]):find("[\128-\255]") and not f[3]:find("[\128-\255]"), "a fact is ASCII: " .. tostring(f[1]))
  end
  click(win(), "Trophies")
  check(questText(win(), "RECORDS AND CURIOSITIES") and Ho.lastError == nil, "Trophies has RECORDS AND CURIOSITIES: " .. tostring(Ho.lastError))
  -- earned titles stay when the trait fades
  j.closeCalls = 12
  Ho.check(true)
  check(Ho.isEarned("the Survivor"), "a trait earns its titles")
  j.closeCalls = 0
  check(Ho.isEarned("the Survivor"), "an earned title stays yours")
  -- superlatives
  j.people = j.people or {}
  j.people.Ann = { rez = 3, whispers = 2 }
  j.people.Bo = { rez = 1, trades = 4 }
  local list = Ho.superlatives("Ann,Bo", { "Ann", "Bo" }, 0)
  local got = {}
  for _, a in ipairs(list) do got[a[1]] = a[2] end
  check(got["Most likely to pick you up"] == "Ann" and got["Best trading partner"] == "Bo" and got["Chattiest"] == "Ann",
    "the band's superlatives go to the right people")
  check(list[#list][5] and ascii(list[#list][1]), "and one is by popular vote")
  local again = Ho.superlatives("Ann,Bo", { "Ann", "Bo" }, 0)
  check(again[#again][1] == list[#list][1], "the vote stays the same for a band")
  check(#Ho.superlatives("Ann", { "Ann" }, 0) == 1, "a pair gets the popular vote only")
  local lines = ns and ns.journeyHonoursDebugLines and ns.journeyHonoursDebugLines() or MOCK.ns.journeyHonoursDebugLines()
  check(lines[1]:find("Keeper of Fools", 1, true), "/codex debug says which title you wear")
end

function S.journeyOverview()
  MOCK.mapInfo = STATS_MAPS
  S.login()
  MOCK.advance(3)
  local J = MOCK.ns.journey
  slash("")
  click(win(), "Journey")
  check(questText(win(), "TODAY'S ENTRY") and questText(win(), "THE TALE SO FAR"), "the Overview has today's entry and the tale so far")
  check(J.pageError == nil and J.overview.lastError == nil, "the Overview draws: " .. tostring(J.pageError or J.overview.lastError))
  for _, style in ipairs({ "chronicle", "fireside", "bard" }) do
    J.voice.setStyle(style)
    local t, tale = J.deeds.today(), J.overview.tale()
    check(type(t) == "string" and #t > 20 and type(tale) == "string" and #tale > 20, style .. " tells the day and the tale")
    check(not t:find("%%") and not tale:find("%%"), style .. " leaves no placeholder (" .. t .. " / " .. tale .. ")")
  end
  -- a fuller day: quests, a level, two falls to the same foe
  MOCK.advance(3000)
  for i = 1, 3 do J.add("quest", "Finished an errand " .. i) end
  J.add("level", "Reached level 6", nil, nil)
  J.add("death", "Fell to Hogger", nil, { who = "Hogger" })
  J.add("death", "Fell to Hogger again", nil, { who = "Hogger" })
  for _, style in ipairs({ "chronicle", "fireside", "bard" }) do
    J.voice.setStyle(style)
    local t, tale = J.deeds.today(), J.overview.tale()
    check(not t:find("%%") and not tale:find("%%") and t:find("twice", 1, true), style .. " tells a fuller day: " .. t)
    check(tale:find("Hogger", 1, true), style .. " names the nemesis in the tale: " .. tale)
    check(not tale:find("Twice deaths", 1, true) and not tale:find("Once deaths", 1, true), style .. " counts falls as a number of times: " .. tale)
  end
  -- a dungeon with no boss down yet reads as its own sentence
  J.add("dungeon", "Entered the Deadmines", nil, { who = "The Deadmines" })
  for _, style in ipairs({ "chronicle", "fireside", "bard" }) do
    J.voice.setStyle(style)
    local tale = J.overview.tale()
    check(not tale:find("no boss", 1, true) and not tale:find("%%"), style .. " tells a bossless dungeon cleanly: " .. tale)
  end
end

-- The Shopping tab (AuctionShop.lua): the Alchemy route to your cap less bags, bank and another
-- character, priced from the store, bought with the deal flow (search, buy, confirm), the Pay up to
-- cap, any recipe added by name, the slash command. Run with skills:AL;10;75.
function S.auctionShopping()
  local day = math.floor((1700000000 + math.floor(MOCK.time)) / 86400)
  local function hist(name, low, n)
    return { name = name, low = low, med = low, n = n, at = 1700000000,
      days = { [day - 2] = { low = low, med = low }, [day - 1] = { low = low, med = low }, [day] = { low = low, med = low } } }
  end
  LevelingCodexDB = LevelingCodexDB or {}
  LevelingCodexDB.auction = { version = 1, realms = { Mockrealm = { items = {
    [2447] = hist("Peacebloom", 20, 200), [765] = hist("Silverleaf", 10, 60), [785] = hist("Mageroyal", 30, 40),
    [2449] = hist("Earthroot", 25, 40), [2589] = hist("Linen Cloth", 15, 100) } } } }
  LevelingCodexDB.shopStock = { Mockrealm = { Altchar = { at = 1, items = { Earthroot = 500 } } } }
  MOCK.bags["Peacebloom"] = 4
  MOCK.bank["Silverleaf"] = 5
  MOCK.money = 1000000
  MOCK.auctions = {
    { id = 2447, name = "Peacebloom", count = 200, buyout = 4000 },
    { id = 765, name = "Silverleaf", count = 10, buyout = 100 }, { id = 765, name = "Silverleaf", count = 100, buyout = 10000 },
    { id = 785, name = "Mageroyal", count = 40, buyout = 1200 },
    { id = 2589, name = "Linen Cloth", count = 50, buyout = 750 },
  }
  S.login()
  if MOCK.minimal then check(not _G.LevelingCodexAHPanel, "no Codex tabs without the modern auction house"); return end
  local Sp = MOCK.ns.auctionShop
  check(Sp and #MOCK.ns.recipeBook > 2000, "the recipe book is loaded")
  MOCK.openAuction()
  MOCK.advance(2)
  click(AuctionHouseFrame, "Shopping")
  local card = _G.LevelingCodexAHPanel
  check(card:IsShown() and questText(card, "Peacebloom") and questText(card, "Silverleaf"), "Shopping lists the route's materials")
  local rows = Sp.rows("all", "cap")
  local byName = {}
  for _, r in ipairs(rows) do byName[r.name] = r end
  local route = {}
  for _, m in ipairs(MOCK.ns.profShopping("ALCHEMY", 10, 75, 75)) do route[m[1]] = m[2] end
  check(byName.Peacebloom.need == route.Peacebloom and byName.Peacebloom.bags == 4
    and byName.Peacebloom.buy == route.Peacebloom - 4, "bags count against what's needed")
  check(byName.Silverleaf.bank == 5 and byName.Silverleaf.buy == route.Silverleaf - 5, "the bank counts too")
  check(byName["Empty Vial"].vendor and questText(card, "VENDOR"), "vials are a vendor's")
  if byName.Earthroot then
    check(byName.Earthroot.alts >= byName.Earthroot.need and byName.Earthroot.buy == 0, "another character's stock counts")
  end
  check(questText(card, "COST NOW") and questText(card, "GOLD AFTER"), "the totals show")
  -- buy: search, buy (the list's quantity), confirm
  local want = byName.Peacebloom.buy
  click(card, "Shop Peacebloom")
  MOCK.advance(1)
  check(Sp.action(Sp.rows("all", "cap")[1]) and Sp.quote(2447) and Sp.quote(2447).qty == want, "the search quotes only what the list needs")
  check(#MOCK.purchases == 0, "nothing is bought by the search")
  click(card, "Shop Peacebloom")
  MOCK.advance(1)
  check(#MOCK.purchases == 0 and Sp.quote(2447).stage == "confirm", "a stack asks to confirm the total")
  click(card, "Shop Peacebloom")
  MOCK.advance(1)
  check(#MOCK.purchases == 1 and MOCK.purchases[1].id == 2447 and MOCK.purchases[1].qty == want
    and chatHas("for your shopping list"), "Confirm buys them")
  check(not MOCK.ns.auctionTrade.notes().paid[2447], "a shopping buy isn't a flip in the trade record")
  -- Michael: bought 61 Mageroyal and the row asked for 61 more: an auction win waits in the mailbox
  local function peace() for _, r in ipairs(Sp.rows("all", "cap")) do if r.name == "Peacebloom" then return r end end end
  check(MOCK.bags["Peacebloom"] == 4 and peace().buy == 0 and peace().mail == want
    and Sp.action(peace()) == "In the mail", "what you bought counts while it waits in the mailbox")
  MOCK.bags["Peacebloom"] = 4 + 3
  check(peace().mail == want - 3 and peace().buy == 0, "taking part of the mail moves it into the bags")
  MOCK.bags["Peacebloom"] = 4 + want
  MOCK.event("BAG_UPDATE_DELAYED")
  check(not Sp.quote(2447) and (function() for _, r in ipairs(Sp.rows("all", "cap")) do if r.name == "Peacebloom" then return r.buy == 0 end end end)(),
    "the list updates from the bags")
  -- Pay up to: Silverleaf usually costs 10c; +25% stops at 13c, so only the cheap ten are bought
  click(card, "Shop Silverleaf")
  MOCK.advance(1)
  check(Sp.quote(765) and Sp.quote(765).qty == 10, "Pay up to leaves the dear listings")
  -- Michael: "it should be current market prices". Mageroyal usually 30c but 79c on today's scan:
  -- Pay up to counts from today's cheapest, so the row still buys (it said "Over your max").
  MOCK.ns.auction.record(785, "Mageroyal", 79, 40, 79, 79)
  for _, a in ipairs(MOCK.auctions) do if a.id == 785 then a.buyout = 79 * a.count end end
  MOCK.ns.auctionTrade.refresh()
  MOCK.advance(1)
  local mrow
  for _, r in ipairs(Sp.rows("all", "cap")) do if r.name == "Mageroyal" then mrow = r end end
  if mrow and mrow.buy > 0 then
    check(Sp.limit(mrow) == math.ceil(79 * 1.25), "Pay up to counts from the cheapest listing now")
    click(card, "Shop Mageroyal")
    MOCK.advance(1)
    local mq = Sp.quote(785)
    check(mq and (mq.qty or 0) > 0, "a market above its usual price still buys")
    MOCK.ns.auctionTrade.cancelBuy(785)
  end
  click(card, "Pay Any")
  click(card, "Shop Silverleaf")
  MOCK.advance(1)
  -- the old quote (ten) is kept until searched again; a new search with Any price sees them all
  MOCK.ns.auctionTrade.cancelBuy(765)
  click(card, "Shop Silverleaf")
  MOCK.advance(1)
  check(Sp.quote(765) and Sp.quote(765).qty == byName.Silverleaf.buy, "Any price takes what's needed")
  click(card, "Pay +25%")
  -- untick an item: out of the totals and buying
  local before = Sp.totals(Sp.rows("all")).items
  click(card, "Tick Silverleaf")
  check(Sp.skipped("Silverleaf") and Sp.totals(Sp.rows("all")).items == before - 1, "an unticked item leaves the totals")
  check(questText(card, "skipped: need") and questText(card, "1 skipped (still listed)"), "a skipped item stays listed for reference")
  click(card, "Put back Silverleaf")
  check(not Sp.skipped("Silverleaf"), "Put back brings it back")
  click(card, "Tick Silverleaf")
  click(card, "Tick Silverleaf")
  check(not Sp.skipped("Silverleaf"), "ticking it again brings it back")
  -- a target skill, the steps with their cost, a budget
  click(card, "Shop for Alchemy")
  click(card, "Shop To a skill")
  click(card, "Skill -25")
  click(card, "Skill -25")
  check(Sp.skillTarget() == 100 and questText(card, "REACHES") and questText(card, "100"), "a skill target of 100")
  -- a typed skill
  LevelingCodexAHShopSkillBox:SetText("205")
  LevelingCodexAHShopSkillBox:GetScript("OnEnterPressed")(LevelingCodexAHShopSkillBox)
  check(Sp.skillTarget() == 205 and questText(card, "205"), "typing 205 sets the skill target")
  click(card, "Skill -25")
  click(card, "Skill -25")
  click(card, "Skill -25")
  click(card, "Skill -5")
  check(Sp.skillTarget() == 125, "the steppers still work: " .. Sp.skillTarget())
  click(card, "Skill +5")
  click(card, "Skill -5")
  click(card, "Skill -25")
  check(Sp.skillTarget() == 100, "back to 100")
  local want100 = {}
  for _, m in ipairs(MOCK.ns.profShopping("ALCHEMY", 10, 75, 100)) do want100[m[1]] = m[2] end
  for _, r in ipairs(Sp.rows("ALCHEMY")) do check(r.need == want100[r.name], "the list stops at 100: " .. r.name) end
  click(card, "Show Steps")
  check(questText(card, "Elixir of Minor Defense") and questText(card, "total"), "Steps shows each step with its cost")
  check(questText(card, "Buys ") or questText(card, "Nothing more to buy"), "each step names what it buys")
  local stepBtn = findButton(card, function(l) return l == "Shop to 55" end)
  check(stepBtn and stepBtn.tipRows and #stepBtn.tipRows > 0, "a step's button lists the items it would buy")
  click(card, "Shop to 55")
  check(Sp.mode() == "skill" and Sp.skillTarget() == 55, "a step's button sets the target")
  check(questText(card, "PRICE EACH"), "and shows the materials")
  click(card, "Shop On a budget")
  -- your own budget
  LevelingCodexAHShopBudgetBox:SetText("2.5")
  LevelingCodexAHShopBudgetBox:GetScript("OnEnterPressed")(LevelingCodexAHShopBudgetBox)
  check(Sp.budget() == 25000, "typing 2.5 sets a 2g 50s budget: " .. Sp.budget())
  click(card, "Budget 1g")
  local alch
  for _, p in ipairs(Sp.learned()) do if p.key == "ALCHEMY" then alch = p end end
  local reach, spent = Sp.budgetReach(alch, 10000)
  check(reach and spent <= 10000 and (reach == 300 or Sp.costTo(alch, reach + 1) > 10000), "the budget's reach is the highest skill it pays for")
  check(questText(card, tostring(reach)) and questText(card, "for 1g"), "the page says how far 1g gets you")
  click(card, "Show Materials")
  click(card, "Shop To 75 (your cap)")
  click(card, "Shop for Everything")
  -- your own list: any recipe by name
  check(questText(card, "IDEAS FOR YOUR SKILL") and #MOCK.ns.auctionShop.ideas(4) > 0, "an empty box suggests recipes for your skill")
  LevelingCodexAHShopBox:SetText("Heavy Linen Ban")
  LevelingCodexAHShopBox:GetScript("OnTextChanged")(LevelingCodexAHShopBox, true) -- as typed
  click(card, "Add Heavy Linen Bandage")
  check(chatHas("Shopping list: 1 x Heavy Linen Bandage %(First Aid recipe%)"), "a recipe joins the list")
  click(card, "More Heavy Linen Bandage")
  click(card, "More Heavy Linen Bandage")
  check(Sp.list()[1].n == 3, "+ adds crafts")
  click(card, "Shop for My list (1)")
  check(questText(card, "Linen Cloth") and not questText(card, "Silverleaf"), "My list shows only its materials")
  local linen
  for _, r in ipairs(Sp.rows("mine")) do if r.name == "Linen Cloth" then linen = r end end
  check(linen and linen.need == 6, "three bandages need six linen")
  -- parts you can make become their materials: three bolts are six linen; off, the bolts are bought
  Sp.add("Brown Linen Robe", 1)
  local function mine(name)
    for _, r in ipairs(Sp.rows("mine")) do if r.name == name then return r end end
  end
  check(mine("Linen Cloth").need == 12 and not mine("Bolt of Linen Cloth") and mine("Coarse Thread").vendor, "a robe's bolts become linen")
  click(card, "Make the parts myself")
  check(mine("Bolt of Linen Cloth").need == 3 and mine("Linen Cloth").need == 6, "without making parts the bolts are bought")
  click(card, "Make the parts myself")
  Sp.remove(2)
  slash("shop add Rough Stone 20")
  check(chatHas("Shopping list: 20 x Rough Stone %(item%)"), "/codex shop add takes an item")
  slash("shop")
  check(chatHas("Shopping list: .* to buy across"), "/codex shop sums it up")
  click(card, "Remove Rough Stone")
  check(#Sp.list() == 1, "x removes an entry")
  click(card, "Clear shopping list")
  click(card, "Clear shopping list")
  check(#Sp.list() == 0, "Clear takes two clicks")
  check(not MOCK.ns.auctionPanel.lastError, "the page draws without errors: " .. tostring(MOCK.ns.auctionPanel.lastError))
  slash("debug")
  check(chatHas("shopping list: %d+ recipes known"), "/codex debug reports the shopping list")
end

-- Every Fly step counts as done anywhere in its town (questFlyAlreadyThere): an inn the route
-- binds at near a Fly step's flight master must lie inside that reach, or logging in there leaves
-- "Fly to X" on screen (Ironforge's inn is about 300 yd from its gryphon master).
function S.questFlyTowns()
  S.login()
  local Q = MOCK.ns.quests
  local reach = Q.FLY_TOWN
  check(type(reach) == "number" and reach >= 300, "a Fly step reaches across its town: " .. tostring(reach))
  local checked = 0
  for _, fac in ipairs({ "ALLIANCE", "HORDE" }) do
    local inns, flies = {}, {}
    for _, sec in ipairs(LevelingCodexQuests[fac].sections) do
      for _, s in ipairs(sec.steps) do
        if s.map and s.x then
          if s.type == "sethearth" then inns[#inns + 1] = s end
          if s.type == "fly" then flies[#flies + 1] = { s = s, sec = sec.id } end
        end
      end
    end
    for _, f in ipairs(flies) do
      for _, inn in ipairs(inns) do
        local d = Q.worldYards(f.s, inn)
        if d and d < 600 then
          checked = checked + 1
          check(d <= reach, fac .. " " .. f.sec .. ": the " .. tostring(inn.bind) .. " inn is "
            .. math.floor(d) .. " yd from the " .. tostring(f.s.flight) .. " flight master")
        end
      end
    end
  end
  check(checked > 10, "fly steps with an inn in town were checked: " .. checked)
end
