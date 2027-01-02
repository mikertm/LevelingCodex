-- Gold.lua: the Gold tab. The mount fund: the gold you're saving for riding, how far you are and
-- how long it takes at this session's net gold per hour (Stats.lua). The goal is yours to set
-- (Forever's costs aren't in the client data); a riding trainer's price replaces the training part
-- of it when you visit one. The auction tools add their cards here too (ns.gold.addSection).
local _, ns = ...
local try = ns.quests.try

local G = {}
ns.gold = G

G.DEFAULT_LEVEL = 40
G.DEFAULT_GOAL = 100 * 10000 -- copper: Forever's Apprentice Riding at 40, first mount included (Honored: 90g); set your own
G.STEP = 5 * 10000          -- the -/+ buttons move the goal 5g at a time
local sections = {}         -- other files' cards: { order, draw(y) -> y }

function G.addSection(order, draw)
  sections[#sections + 1] = { order = order, draw = draw }
  table.sort(sections, function(a, b) return a.order < b.order end)
end

local function money() return tonumber(try(GetMoney)) end
local function level() return tonumber(UnitLevel("player")) or 1 end

function G.goal()
  local db = ns.db()
  return math.max(G.STEP, tonumber(db.mountGoal) or G.DEFAULT_GOAL)
end
function G.goalLevel()
  local db = ns.db()
  return math.max(1, math.min(60, tonumber(db.mountGoalLevel) or G.DEFAULT_LEVEL))
end
function G.setGoal(copper)
  ns.db().mountGoal = math.max(G.STEP, math.floor(copper))
end
function G.setGoalLevel(l)
  ns.db().mountGoalLevel = math.max(1, math.min(60, math.floor(l)))
end

-- Where you stand: { have, goal, left, pct, ready, rate, eta }.
function G.fund()
  local have, goal = money(), G.goal()
  if not have then return { goal = goal } end
  local left = math.max(0, goal - have)
  local rate = ns.stats and ns.stats.goldRate and ns.stats.goldRate()
  return { have = have, goal = goal, left = left, pct = math.min(100, math.floor(have * 100 / goal)),
    ready = left == 0, rate = rate, eta = rate and left > 0 and left * 3600 / rate or nil }
end

local function duration(seconds)
  local minutes = math.floor((tonumber(seconds) or 0) / 60 + 0.5)
  if minutes < 60 then return minutes .. " min" end
  return math.floor(minutes / 60) .. " h " .. (minutes % 60) .. " min"
end

-- A riding trainer: its price for riding training is what training costs, not a guess.
local function readTrainer()
  for i = 1, tonumber(try(GetNumTrainerServices)) or 0 do
    local name, _, category = try(GetTrainerServiceInfo, i)
    name = ns.enSpell(name)
    if type(name) == "string" and name:find("Riding", 1, true) and category ~= "header" then
      local cost = tonumber(try(GetTrainerServiceCost, i))
      if cost and cost > 0 then
        local db = ns.db()
        if db.mountTraining ~= cost then
          db.mountTraining = cost
          ns.sayAs("stats", ns.plain(name) .. " costs " .. ns.money(cost) .. " here: the Gold tab counts it in your mount fund.")
        end
        return
      end
    end
  end
end

-- The level-up to your goal level says where the fund stands, once.
local function levelUp(newLevel)
  if tonumber(newLevel) ~= G.goalLevel() then return end
  local f = G.fund()
  if not f.have then return end
  if f.ready then
    ns.sayAs("stats", "Level " .. newLevel .. ": you have the " .. ns.money(f.goal) .. " for riding. Visit a riding trainer.")
  else
    ns.sayAs("stats", "Level " .. newLevel .. ": " .. (f.have > 0
      and ("riding fund " .. ns.money(f.have) .. " of " .. ns.money(f.goal) .. ", " .. ns.money(f.left) .. " to go.")
      or ("riding costs " .. ns.money(f.goal) .. " and you have none saved yet.")))
  end
end

local events
function ns.startGold()
  if events then return end
  events = CreateFrame("Frame")
  pcall(events.RegisterEvent, events, "TRAINER_SHOW")
  pcall(events.RegisterEvent, events, "PLAYER_LEVEL_UP")
  pcall(events.RegisterEvent, events, "PLAYER_MONEY")
  if ns.perfWatch then ns.perfWatch(events, "Gold.lua") end
  events:SetScript("OnEvent", function(_, event, arg)
    if event == "TRAINER_SHOW" then pcall(readTrainer)
    elseif event == "PLAYER_LEVEL_UP" then pcall(levelUp, arg)
    elseif ns.refreshTab then ns.refreshTab("gold") end
  end)
end

----------------------------------------------------------------------------
-- The tab
----------------------------------------------------------------------------

local function render()
  local U, C = ns.ui, ns.C
  local W = U.W
  local K = ns.art.book.kit
  local f = G.fund()
  local y = K.header(U, W, "GOLD  -  YOUR PURSE AND WHAT IT'S FOR", "Gold", nil, nil,
    f.have and (f.ready and "MOUNT READY" or (f.pct .. "% OF MOUNT")) or nil, f.ready and C.green or C.gold)

  -- Mount fund: a framed mount icon, the purse against the goal, a bar with quarter marks
  local top = y
  y = y + 14
  K.seal(U, "Ability_Mount_RidingHorse", 18, y + 2, 40)
  K.label(U, "MOUNT FUND", 72, y, W - 86)
  U.T("Riding at level " .. G.goalLevel(), 14, y, W - 28, "small", C.light, "RIGHT")
  y = y + 22
  if f.have then
    U.T(ns.coins(f.have) .. "  of  " .. ns.coins(f.goal), 72, y, W - 86, "head", C.light)
    U.T(f.pct .. "%", 14, y + 4, W - 28, "body", C.gold, "RIGHT")
    y = y + 30
    local bw = W - 28
    local g, kit = C.gold, ns.art.kit()
    if kit then U.slice(12, y - 2, bw + 4, 16, "track", nil, nil, 0)
    else
      U.rect(14, y, bw, 12, { 0.05, 0.05, 0.08, 0.9 })
      ns.art.book.frame(U, 13, y - 1, bw + 2, 14, { g[1], g[2], g[3], 0.4 }, 3)
    end
    local fill = bw * f.pct / 100
    if fill >= 1 then U.rect(14, y, fill, 12, f.ready and { 0.3, 0.75, 0.35, 1 } or C.gold, nil, 1) end
    if kit then K.gloss(U, 14, y, fill, 12) end
    for q = 1, 3 do U.rect(14 + math.floor(bw * q / 4), y, 1, 12, { 0, 0, 0, 0.5 }, "border", 2) end
    y = y + 20
    local line
    if f.ready and level() >= G.goalLevel() then
      line = "You have it: visit a riding trainer and a mount vendor."
    elseif f.ready then
      line = "You have the gold. Riding opens at level " .. G.goalLevel() .. ": keep it until then."
    elseif f.eta then
      line = ns.money(f.left) .. " to go: about " .. duration(f.eta) .. " at this session's "
        .. ns.money(f.rate) .. " net per hour."
    else
      line = ns.money(f.left) .. " to go. Your pace shows once you've earned gold this session."
    end
    y = y + U.T(line, 14, y, W - 28, "small", C.light) + 6
  else
    y = y + U.T("Your money can't be read on this client.", 14, y, W - 28, "small", C.dim) + 6
  end
  local db = ns.db()
  if db.mountTraining then
    y = y + U.T("A riding trainer asked " .. ns.money(db.mountTraining) .. " for Apprentice Riding (your race's first mount comes with it).",
      14, y, W - 28, "small", C.dim) + 6
  else
    y = y + U.T("The goal starts at 100g, Forever's price for riding with your first mount (90g at Honored with your home city). A riding trainer's price shows here once you visit one.",
      14, y, W - 28, "small", C.dim) + 6
  end
  -- steppers: the goal and its level
  local function stepper(label, value, x, minus, plus)
    U.T(label, x, y + 4, 90, "body", C.light)
    U.btn("-", x + 92, y, 28, function() minus(); U.refresh() end, false).codexLabel = label .. " -"
    U.T(value, x + 124, y + 4, 70, "body", C.gold, "CENTER")
    U.btn("+", x + 198, y, 28, function() plus(); U.refresh() end, false).codexLabel = label .. " +"
  end
  stepper("Goal", ns.money(G.goal()), 14, function() G.setGoal(G.goal() - G.STEP) end,
    function() G.setGoal(G.goal() + G.STEP) end)
  stepper("Level", tostring(G.goalLevel()), 260, function() G.setGoalLevel(G.goalLevel() - 1) end,
    function() G.setGoalLevel(G.goalLevel() + 1) end)
  y = y + 32
  if db.mountGoal or db.mountGoalLevel then
    U.btn("Reset goal", 14, y, 120, function()
      db.mountGoal, db.mountGoalLevel = nil, nil
      U.refresh()
    end, false, "Back to level " .. G.DEFAULT_LEVEL .. " and " .. ns.money(G.DEFAULT_GOAL) .. ".")
    y = y + 30
  end
  y = y + 4
  U.box(0, top, W, y - top, C.panel, C.edge)
  y = y + 12

  for _, s in ipairs(sections) do y = s.draw(y) end
  return y + 20
end

ns.addTab("gold", "Gold", render)
