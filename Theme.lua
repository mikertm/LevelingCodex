-- The Leveling Codex: in-game companion for the WoW: Forever leveling guides.
-- Theme.lua: colour themes, ASCII-safe text, controller names and small drawing helpers.
-- Every module shares the addon table `ns`; cross-module calls go through ns at call time,
-- so load order only matters for the values each file reads while it loads.

local _, ns = ...

-- Each native feature has its own Lua namespace. Optional files join this
-- table after WoW has loaded the required LevelingCodex core.
LevelingCodexCore = ns

local featureAPI = {
  Leveling = "setupMacros", QuestGuide = "startQuestGuide", Prep = "renderMaxLevelPrep",
  Loot = "loot", Professions = "startProfessions", Journey = "journey",
  Stats = "stats", Auction = "auction", Utilities = "mailbox", Paths = "walk",
}

function ns.moduleAvailable(feature) return ns[featureAPI[feature]] ~= nil end

local settingsFeature = {
  ["LEVEL-UP BANNER"] = "Leveling", ["MESSAGES AND MACROS"] = "Leveling",
  ["TALENT WINDOW GUIDE"] = "Leveling", ["CLASS TRAINERS"] = "Leveling",
  ["PROFESSION TRAINERS"] = "Professions",
  ["JOURNEY POP-UPS"] = "Journey", ["PROFESSIONS"] = "Professions",
  ["VENDOR"] = "Utilities", ["MAILBOX"] = "Utilities", ["GATHERING"] = "Utilities",
  ["PRICE SHARING"] = "Auction", ["AUCTION HOUSE"] = "Auction", ["LOOT"] = "Loot",
}

function ns.settingsSectionAvailable(page, title)
  local feature = settingsFeature[title]
  if not feature and (page == "Questing" or page == "Map and arrow" or page == "Group") then feature = "QuestGuide" end
  return not feature or ns.moduleAvailable(feature)
end


ns.GOLD, ns.WHITE, ns.GREEN = "|cffffd100", "|cffffffff", "|cff40ff40"
ns.QUESTION_ICON = 134400 -- red question mark: with #showtooltip the macro shows the spell it will cast

-- Colour themes ----------------------------------------------------------------
-- "forever": a journal bound in the teal of WoW: Forever's logo, with brass fittings and cream text.
-- "codex":   the guide site's brown leather, gold and parchment.
-- kit = the sheet of art pieces (Art.lua), leather = the hide's tint, vellum = the paper's, btnInk /
-- brassInk / slipInk = the text on a leather button, a brass one and a slip of vellum.
ns.THEMES = {
  forever = {
    kit = "kitForever", leather = { 0.20, 0.40, 0.45 }, vellum = { 1, 0.99, 0.97, 1 },
    bg = { 0.03, 0.085, 0.105, 0.97 }, panel = { 0.045, 0.12, 0.145, 1 },
    gold = { 0.93, 0.78, 0.48 }, goldDim = { 0.70, 0.58, 0.37 }, edge = { 0.47, 0.38, 0.23, 1 },
    edgeSoft = { 0.30, 0.27, 0.19, 1 },
    parch = { 0.88, 0.80, 0.64, 1 }, ink = { 0.17, 0.10, 0.05 }, inkSoft = { 0.38, 0.26, 0.14 },
    light = { 0.93, 0.90, 0.82 }, dim = { 0.66, 0.68, 0.64 }, code = { 0.01, 0.04, 0.06, 1 },
    codeInk = { 0.75, 0.93, 0.98 }, green = { 0.56, 0.80, 0.42 },
    accent = { 0.36, 0.78, 0.82 }, gem = { 0.93, 0.78, 0.48, 1 },
    chipFill = { 0.86, 0.68, 0.37, 1 }, chipInk = { 0.15, 0.09, 0.03 },
    btnOn = { 0.13, 0.46, 0.52, 1 }, btnOnInk = { 0.96, 0.99, 1 }, btnOff = { 0.035, 0.10, 0.12, 1 },
    btnInk = { 0.95, 0.83, 0.57, 1 }, brassInk = { 0.17, 0.09, 0.02, 1 }, slipInk = { 0.24, 0.13, 0.05, 1 },
    iconFrame = { 0.72, 0.58, 0.32, 0.9 }, rowLabel = { 0.60, 0.86, 0.87 }, burst = { 0.4, 0.85, 1 },
    toastHeader = { 0.95, 0.88, 0.70 }, toastTitle = { 0.97, 0.84, 0.55 }, band = { 0.01, 0.06, 0.1 },
    rock = { 0.32, 0.5, 0.62 }, wash = { 0.02, 0.06, 0.1, 0.74 }, glow = { 0.2, 0.62, 0.82 },
    titleInk = { 0.97, 0.88, 0.66 }, tipTitle = { 0.93, 0.78, 0.48 },
    parchGlow = { 0.16, 0.72, 0.88 }, -- the teal wash along the bottom of Forever's quest parchment
  },
  codex = {
    kit = "kitCodex", leather = { 0.42, 0.27, 0.165 }, vellum = { 1, 0.99, 0.97, 1 },
    btnInk = { 0.97, 0.84, 0.55, 1 }, brassInk = { 0.17, 0.09, 0.02, 1 }, slipInk = { 0.24, 0.13, 0.05, 1 },
    bg = { 0.085, 0.07, 0.055, 0.97 }, panel = { 0.13, 0.105, 0.08, 1 },
    gold = { 1, 0.82, 0.3 }, goldDim = { 0.72, 0.57, 0.28 }, edge = { 0.75, 0.6, 0.3, 1 },
    edgeSoft = { 0.45, 0.36, 0.2, 1 },
    parch = { 0.9, 0.85, 0.73, 1 }, ink = { 0.2, 0.13, 0.06 }, inkSoft = { 0.4, 0.3, 0.18 },
    light = { 0.92, 0.88, 0.78 }, dim = { 0.62, 0.58, 0.5 }, code = { 0.05, 0.04, 0.03, 1 },
    codeInk = { 0.95, 0.88, 0.65 }, green = { 0.55, 0.9, 0.45 },
    accent = { 1, 0.82, 0.3 }, gem = { 1, 0.85, 0.35, 1 },
    chipFill = { 0.85, 0.68, 0.32, 1 }, chipInk = { 0.15, 0.09, 0.03 },
    btnOn = { 0.78, 0.6, 0.25, 1 }, btnOnInk = { 0.15, 0.09, 0.03 }, btnOff = { 0.16, 0.12, 0.08, 1 },
    iconFrame = { 0.85, 0.68, 0.25, 0.9 }, rowLabel = { 1, 0.82, 0.3 }, burst = { 1, 0.78, 0.3 },
    toastHeader = { 1, 0.9, 0.6 }, toastTitle = { 1, 0.82, 0 }, band = { 0, 0, 0 },
    rock = { 0.62, 0.48, 0.34 }, wash = { 0.06, 0.045, 0.03, 0.72 }, glow = { 0.55, 0.38, 0.15 },
    titleInk = { 1, 0.86, 0.45 }, tipTitle = { 1, 0.82, 0 },
    parchGlow = { 0.85, 0.5, 0.16 },
  },
}

-- The active palette. Mutated in place by useTheme, so `local C = ns.C` stays valid everywhere.
local C = {}
ns.C = C

-- A third theme, "external UI", exists while external UI lends the Codex its look (skin adapter); its
-- palette carries eui = true, which the other two leave out (a key a theme doesn't name is cleared).
ns.themeVersion = 0 -- bumped on every switch, so long-lived frames know to repaint
function ns.useTheme(name)
  local key = ns.THEMES[name] and name or "forever"
  local t = ns.THEMES[key]
  for k in pairs(C) do if t[k] == nil then C[k] = nil end end
  for k, v in pairs(t) do C[k] = v end
  ns.themeKey = key
  ns.themeVersion = ns.themeVersion + 1
end
ns.useTheme("forever")

function ns.rgba(t) return t[1], t[2], t[3], t[4] or 1 end

-- The bags you carry: the backpack, the bag slots and, where the client has one, the reagent bag
-- (WoW: Forever, like retail, numbers it NUM_BAG_SLOTS + 1 = bag 5, and the bank bags after it).
-- Quick Sell walked bags 0-4 only and never saw the ores in the reagent bag (2026-12-17). Without
-- NUM_REAGENTBAG_SLOTS bag 5 is the first bank bag, so it stays out.
local bagList
function ns.bagIDs()
  if bagList then return bagList end
  local list, n = {}, tonumber(NUM_BAG_SLOTS) or 4
  for b = 0, n do list[#list + 1] = b end
  if (tonumber(NUM_REAGENTBAG_SLOTS) or 0) > 0 then
    local r = type(Enum) == "table" and type(Enum.BagIndex) == "table" and tonumber(Enum.BagIndex.ReagentBag)
    for i = 1, tonumber(NUM_REAGENTBAG_SLOTS) do list[#list + 1] = (r and i == 1) and r or n + i end
  end
  bagList = list
  return list
end
-- The bank's containers: the bank itself (-1) and its bags, which come after every carried bag.
function ns.bankBagIDs()
  local list, first = { -1 }, tonumber(ITEM_INVENTORY_BANK_BAG_OFFSET) or #ns.bagIDs() - 1
  for i = 1, tonumber(NUM_BANKBAGSLOTS) or 7 do list[#list + 1] = first + i end
  return list
end

-- The saved settings, or an empty table before they exist (never nil).
-- SavedVariables may not load in Forever, so nothing may depend on what's in here.
function ns.db() return LevelingCodexDB or {} end
function ns.charDB() return LevelingCodexCharDB or {} end

-- Call an API that might not exist in Forever. Returns ok, results...
function ns.try(fn, ...)
  if type(fn) ~= "function" then return false end
  return pcall(fn, ...)
end

-- GetItemInfo's returns (name, link, quality, ..., sellPrice 11th, classID 12th): C_Item.GetItemInfo
-- where the client has it (WoW: Forever, like retail, reads item info there: asking only the old
-- global left every grey without a price), else the classic global; nil while the item isn't cached,
-- on an error or without either call.
local function okValues(ok, ...) if ok then return ... end end
function ns.itemInfoAPI()
  if type(C_Item) == "table" and type(C_Item.GetItemInfo) == "function" then return C_Item.GetItemInfo end
  if type(GetItemInfo) == "function" then return GetItemInfo end
end
function ns.itemInfo(item)
  local get = ns.itemInfoAPI()
  if not get or item == nil then return nil end
  if not ns.english and type(item) == "string" then item = ns.itemID(item) or item end -- Names.lua: an English name
  return okValues(pcall(get, item))
end

-- Forever's Professions window is one frame with two pages: the overview of every profession (its first
-- tab, `BookPage`) and a profession's recipes (`CraftingPage`). The trade skill you left stays open
-- behind the overview, so a visible window alone doesn't mean a recipe list is on screen.
function ns.professionOverviewShown()
  local page = type(ProfessionsFrame) == "table" and ProfessionsFrame.BookPage
  if type(page) ~= "table" or type(page.IsVisible) ~= "function" then return false end
  local ok, up = pcall(page.IsVisible, page)
  return ok and up == true
end

-- GetItemCount: C_Item.GetItemCount where the client has it (WoW: Forever, like retail, moved it there:
-- the Shopping tab asked only the old global and said "have 0" with 10 Peacebloom in the bags), else
-- the classic global. A name the call doesn't count is tried again by its item ID. nil without either
-- call or on an error; `bank` adds the bank.
function ns.itemCountAPI()
  if type(C_Item) == "table" and type(C_Item.GetItemCount) == "function" then return C_Item.GetItemCount end
  if type(GetItemCount) == "function" then return GetItemCount end
end
local function countWith(get, item, bank)
  local ok, n = pcall(get, item, bank and true or nil)
  return ok and tonumber(n) or nil
end
function ns.itemCount(item, bank)
  local get = ns.itemCountAPI()
  if not get or item == nil then return nil end
  if not ns.english and type(item) == "string" then
    local ids, sum = ns.itemIDs(item), nil -- Names.lua: the client counts its own names only
    for _, id in ipairs(ids) do
      local c = countWith(get, id, bank)
      if c then sum = (sum or 0) + c end
    end
    if #ids > 0 then return sum end
  end
  local n = countWith(get, item, bank)
  if (n == nil or n == 0) and type(item) == "string" then
    local instant = (type(C_Item) == "table" and C_Item.GetItemInfoInstant) or GetItemInfoInstant
    local ok, id = false, nil
    if type(instant) == "function" then ok, id = pcall(instant, item) end
    id = ok and tonumber(id) or nil
    if id then
      local byID = countWith(get, id, bank)
      if byID and (n == nil or byID > n) then n = byID end
    end
  end
  return n
end

-- Timers: C_Timer when the client has it, else a small OnUpdate scheduler.
local jobs, clock
local function schedule(sec, fn, every)
  local job = { at = (GetTime and GetTime() or 0) + sec, fn = fn, every = every }
  if not clock then
    clock = CreateFrame("Frame")
    clock:SetScript("OnUpdate", function()
      local now = GetTime and GetTime() or 0
      local due = {}
      for i = #jobs, 1, -1 do
        local j = jobs[i]
        if j.cancelled then table.remove(jobs, i)
        elseif now >= j.at then
          due[#due + 1] = j
          if j.every then j.at = now + j.every else table.remove(jobs, i) end
        end
      end
      for _, j in ipairs(due) do j.fn() end
    end)
    jobs = {}
  end
  jobs[#jobs + 1] = job
  return job
end

-- While the hitch recorder runs (Perf.lua, /codex perf) each callback is timed under the file and
-- line that set it up; otherwise it runs as it is.
local function timed(fn, label)
  local P = ns.perf
  if not (P and P.on()) then return fn end
  label = label or P.label(4)
  return function(...) return P.timed(label, fn, ...) end
end

function ns.after(sec, fn)
  fn = timed(fn)
  if C_Timer and C_Timer.After then C_Timer.After(sec, fn) else schedule(sec, fn) end
end

-- Repeating timer; returns a handle with :Cancel().
function ns.every(sec, fn)
  local inner, label = fn, ns.perf and ns.perf.label and ns.perf.label(3) or nil
  fn = function(...)
    local P = ns.perf
    if P and P.on() then return P.timed(label or "timer", inner, ...) end
    return inner(...)
  end
  if C_Timer and C_Timer.NewTicker then return C_Timer.NewTicker(sec, fn) end
  local job = schedule(sec, fn, sec)
  job.Cancel = function(self) self.cancelled = true end
  return job
end

-- Text -----------------------------------------------------------------------

ns.PADS = {
  xbox   = { L = "LT", R = "RT", A = "A",     B = "B",      X = "X",      Y = "Y" },
  ps     = { L = "L2", R = "R2", A = "Cross", B = "Circle", X = "Square", Y = "Triangle" },
  switch = { L = "ZL", R = "ZR", A = "B",     B = "A",      X = "Y",      Y = "X" },
}

-- Characters the default game font can't draw.
local SWAP = {
  { "↑", "Up" }, { "↓", "Down" }, { "←", "Left" }, { "→", "Right" }, { "⇧", "Shift " },
  { "—", "-" }, { "–", "-" }, { "×", "x" }, { "’", "'" }, { "‘", "'" }, { "“", '"' }, { "”", '"' },
  { "…", "..." }, { "≈", "~" }, { "·", "-" }, { "−", "-" }, { "|", "/" },
}

function ns.plain(s)
  s = tostring(s or "")
  -- plain ASCII without a "|" has nothing to swap (most text: route steps, names); the 17 swaps
  -- below cost far more than this look, and the route reads thousands of strings at a time
  if not s:find("[|\128-\255]") then return s end
  -- A spaced arrow reads "then" ("Nova → Ice Lance"), or "to" between numbers ("8 → 5.5 sec");
  -- only one inside a pad combo ("RT+→") is the d-pad's Right.
  s = s:gsub("(%d) → (%d)", "%1 to %2"):gsub(" → ", " > ")
  for _, p in ipairs(SWAP) do s = s:gsub(p[1], p[2]) end
  return s
end

-- Turn Xbox button names in guide text into the chosen controller's names.
function ns.padText(s)
  local P = ns.PADS[ns.db().pad or "xbox"] or ns.PADS.xbox
  s = ns.plain(s)
  s = s:gsub("A/B/X/Y", "\2A/\2B/\2X/\2Y")
  s = s:gsub("%f[%w]LT%f[%W]", "\1L"):gsub("%f[%w]RT%f[%W]", "\1R")
  s = s:gsub("(\1[LR]%s*%+%s*)([ABXY])%f[%W]", "%1\2%2")
  s = s:gsub("(mash%a*) ([ABXY])%f[%W]", "%1 \2%2"):gsub("(works) ([ABXY]) and ([ABXY])%f[%W]", "%1 \2%2 and \2%3")
  s = s:gsub("\1([LR])", function(k) return P[k] end):gsub("\2([ABXY])", function(k) return P[k] end)
  return s
end

-- Copper as "1g 20s 5c" with each part in its coin's colour (colour codes are ASCII).
function ns.coins(copper)
  copper = math.max(0, math.floor(tonumber(copper) or 0))
  local parts = {}
  local g, s, c = math.floor(copper / 10000), math.floor(copper / 100) % 100, copper % 100
  if g > 0 then parts[#parts + 1] = "|cffffd100" .. g .. "g|r" end
  if s > 0 then parts[#parts + 1] = "|cffc7c7cf" .. s .. "s|r" end
  if c > 0 or #parts == 0 then parts[#parts + 1] = "|cffeda55f" .. c .. "c|r" end
  return table.concat(parts, " ")
end

-- A whole number with thousands separators: 21400 -> "21,400".
function ns.thousands(n)
  n = math.floor((tonumber(n) or 0) + 0.5)
  local digits = tostring(math.abs(n))
  local out = digits:reverse():gsub("(%d%d%d)", "%1,"):reverse()
  if out:sub(1, 1) == "," then out = out:sub(2) end
  return (n < 0 and "-" or "") .. out
end

-- Copper as "1g 20s 5c" (ASCII, no coin icons).
function ns.money(copper)
  copper = math.max(0, math.floor(tonumber(copper) or 0))
  local parts = {}
  local g, s, c = math.floor(copper / 10000), math.floor(copper / 100) % 100, copper % 100
  if g > 0 then parts[#parts + 1] = g .. "g" end
  if s > 0 then parts[#parts + 1] = s .. "s" end
  if c > 0 or #parts == 0 then parts[#parts + 1] = c .. "c" end
  return table.concat(parts, " ")
end

-- Each feature folder speaks under its own name, so a player who runs only the auction tools
-- or only the Journey next to other add-ons sees "Auction Codex", "Journey Codex", ...
-- The core (window, /codex, minimap, settings) stays "Leveling Codex".
ns.NAME = "Leveling Codex"
ns.MODULE_NAMES = {
  talents = "Talent Codex",
  quests = "Quest Codex",
  prep = "Endgame Codex",
  loot = "Loot Codex",
  professions = "Profession Codex",
  journey = "Journey Codex",
  stats = "Stats Codex",
  auction = "Auction Codex",
  helpers = "Helper Codex",
}

function ns.moduleName(key)
  return ns.MODULE_NAMES[key] or ns.NAME
end

function ns.sayAs(key, msg)
  local line = ns.GOLD .. ns.moduleName(key) .. ":|r " .. msg
  if DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.AddMessage then DEFAULT_CHAT_FRAME:AddMessage(line)
  elseif print then print(line) end
end

function ns.say(msg)
  ns.sayAs(nil, msg)
end

-- Drawing helpers that work across client versions -----------------------------

function ns.iconPath(name)
  if type(name) == "number" then return name end
  if not name or name == "" then return ns.QUESTION_ICON end
  if type(name) ~= "string" then return ns.QUESTION_ICON end
  if name:find("[/\\]") then return name end
  return "Interface\\Icons\\" .. name
end

-- Missing textures render green in Forever: fall back to the question mark.
function ns.setIcon(tex, name)
  local ok = tex:SetTexture(ns.iconPath(name))
  if ok == false then tex:SetTexture(ns.QUESTION_ICON) end
end

-- Paint a texture as a fade between two colors (both modern and old APIs).
function ns.fade(tex, orient, r, g, b, a1, a2)
  tex:SetColorTexture(1, 1, 1, 1)
  if CreateColor and tex.SetGradient then
    if pcall(tex.SetGradient, tex, orient, CreateColor(r, g, b, a1), CreateColor(r, g, b, a2)) then return end
  end
  if tex.SetGradientAlpha and pcall(tex.SetGradientAlpha, tex, orient, r, g, b, a1, r, g, b, a2) then return end
  tex:SetColorTexture(r, g, b, (a1 + a2) / 2)
end

function ns.fadeAccent(tex, orient, a1, a2)
  ns.fade(tex, orient, C.accent[1], C.accent[2], C.accent[3], a1, a2)
end

-- Cards beside a game window (talent, crafting) ---------------------------------

-- Screen-space edges of a frame (nil where the client won't say).
-- (No closure per call: the edge scan below asks this of every frame in the game.)
local function edgeGet(f, m)
  local fn = f[m]
  if not fn then return nil end
  local ok, v = pcall(fn, f)
  return (ok and type(v) == "number") and v or nil
end
local function screenEdges(f)
  local sc = edgeGet(f, "GetEffectiveScale") or 1
  local t, b, l, r = edgeGet(f, "GetTop"), edgeGet(f, "GetBottom"), edgeGet(f, "GetLeft"), edgeGet(f, "GetRight")
  return t and t * sc, b and b * sc, l and l * sc, r and r * sc
end

local function shownFrame(f)
  if not f.IsVisible then return false end
  local ok, v = pcall(f.IsVisible, f)
  return ok and v
end

-- Ours: a LevelingCodex* frame or anything inside one.
local function oursOrInside(f)
  for _ = 1, 8 do
    if not f then return false end
    local ok, n = pcall(f.GetName, f)
    if ok and type(n) == "string" and n:find("^LevelingCodex") then return true end
    local pok, p = pcall(f.GetParent, f)
    f = pok and p or nil
  end
  return false
end

-- How far bars hanging off the window's top and bottom edges reach past it (Forever puts its
-- controller hints right under the crafting window). Walks every frame in the game (thousands:
-- one walk was a 15-35 ms frame blamed on the core, 2026-12-10), so the walk is spread over frames,
-- ns.EDGE_MS a frame (the card stays where it was meanwhile and is placed again at the end), runs
-- when the window opens and again 1 and 3 s later (bars can come a moment after the window).
ns.EDGE_MS = 1.5
ns.edgeStats = { scans = 0, slices = 0, frames = 0 }
local function scanEdges(root, state, yield)
  local top, bottom, left, right = screenEdges(root)
  if not (top and bottom and EnumerateFrames) then state.edgeUp, state.edgeDown = 0, 0; return end
  local bars = {}
  local ok, f = pcall(EnumerateFrames)
  local budget = 8000
  local n = 0
  while ok and f and budget > 0 do
    budget = budget - 1
    n = n + 1
    if f ~= root and shownFrame(f) then
      local t, b, l, r = screenEdges(f)
      -- bar-sized and near the window's top or bottom edge (two bars deep at most)
      if t and b and t > b and t - b < 200 and (t <= bottom + 212 or b >= top - 212) then
        bars[#bars + 1] = { t, b, l, r, f }
      end
    end
    if yield and n % 40 == 0 then yield() end
    ok, f = pcall(EnumerateFrames, f)
  end
  ns.edgeStats.frames = ns.edgeStats.frames + n
  local up, down = top, bottom
  for _ = 1, 2 do -- twice: a bar under a bar
    for _, x in ipairs(bars) do
      local t, b, l, r = x[1], x[2], x[3], x[4]
      if not (l and r and left and right) or (r > left + 20 and l < right - 20) then
        local below = t <= down + 12 and t >= down - 40 and b < down
        local above = b >= up - 12 and b <= up + 40 and t > up
        if (below or above) and not oursOrInside(x[5]) then
          if below then down = b end
          if above then up = t end
        end
      end
    end
  end
  state.edgeUp, state.edgeDown = up - top, bottom - down
end

-- The sliced walk: a coroutine stepped once a frame by ns.after(0) while ns.EDGE_MS of
-- debugprofilestop is used up in that frame. done() places the card again.
local function scanSliced(root, state, done)
  local clock = debugprofilestop
  ns.edgeStats.scans = ns.edgeStats.scans + 1
  if type(clock) ~= "function" or (ns.EDGE_MS or 0) >= 1e6 or not coroutine then
    pcall(scanEdges, root, state)
    return true
  end
  local start = clock()
  local co = coroutine.create(function()
    scanEdges(root, state, function()
      if clock() - start >= ns.EDGE_MS then coroutine.yield() end
    end)
  end)
  local token = {}
  state.edgeJob = token
  local function step()
    if state.edgeJob ~= token then return end
    start = clock()
    ns.edgeStats.slices = ns.edgeStats.slices + 1
    local ok = coroutine.resume(co)
    if not ok or coroutine.status(co) == "dead" then
      state.edgeJob = nil
      if not ok then state.edgeUp, state.edgeDown = state.edgeUp or 0, state.edgeDown or 0 end
      if state.edgeRoot == root then pcall(done) end
      return
    end
    ns.after(0, step)
  end
  step()
  return state.edgeJob == nil
end

local RESCAN = { 1, 2 } -- seconds to the next look after each scan

-- True when the next look for bars around the window is due (callers that only redraw on change
-- call ns.placeByWindow again then).
function ns.windowEdgesDue(state)
  return state.edgeRoot ~= nil and not state.edgeJob and (GetTime and GetTime() or 0) >= (state.edgeNext or 0)
end

-- Put card h above the window when there's room, else below it, else inside its top edge,
-- clear of any bar hanging off the window. state: the caller's table for this window (set
-- state.edgeRoot = nil when the window closes, so the next open looks again).
-- A mark on UIParent drawn over a Blizzard window's button (the reward coins): one strata above the
-- button's, so the window raising itself (the controller UI does on focus) never covers it.
local STRATA = { "BACKGROUND", "LOW", "MEDIUM", "HIGH", "DIALOG", "FULLSCREEN", "FULLSCREEN_DIALOG", "TOOLTIP" }
function ns.stackAbove(f, button)
  local ok, strata = pcall(button.GetFrameStrata, button)
  local want = "DIALOG"
  for i, name in ipairs(STRATA) do
    if ok and name == strata then want = STRATA[math.min(i + 1, #STRATA - 1)] end
  end
  if f:GetFrameStrata() ~= want then f:SetFrameStrata(want) end
  f:SetFrameLevel(50)
end

function ns.placeByWindow(h, root, state)
  local now = GetTime and GetTime() or 0
  if state.edgeRoot ~= root then
    state.edgeRoot, state.edgeScans, state.edgeNext, state.edgeJob = root, 0, 0, nil
    state.edgeUp, state.edgeDown = 0, 0
  end
  if now >= (state.edgeNext or 0) and not state.edgeJob then
    state.edgeScans = (state.edgeScans or 0) + 1
    state.edgeNext = RESCAN[state.edgeScans] and now + RESCAN[state.edgeScans] or math.huge
    scanSliced(root, state, function()
      if h:IsShown() then ns.placeByWindow(h, root, state) end
    end)
  end
  h:ClearAllPoints()
  local top, bottom = screenEdges(root)
  local screen = screenEdges(UIParent)
  local hs = select(2, pcall(h.GetEffectiveScale, h))
  hs = type(hs) == "number" and hs > 0 and hs or 1
  local up, down = state.edgeUp or 0, state.edgeDown or 0
  local pad = tonumber(h.codexPad) or 0 -- the rim drawn outside the card (Art.lua A.CARD_PAD)
  local need = ((h:GetHeight() or 100) + 12 + 2 * pad) * hs
  local fitsAbove = not (top and screen and top + up + need > screen)
  local fitsBelow = bottom and bottom - down - need > 0
  local where = fitsAbove and "above" or (fitsBelow and "below" or "inside")
  -- a card that changes height (rows sold or bought) stays on the side it was on while it still
  -- fits there, so it doesn't jump across the window under the cursor (state.side; clear it to re-pick)
  if state.sideRoot == root and state.side == "below" and fitsBelow then where = "below" end
  state.side, state.sideRoot = where, root
  local ok
  if where == "above" then ok = pcall(h.SetPoint, h, "BOTTOM", root, "TOP", 0, 6 + pad + up / hs)
  elseif where == "below" then ok = pcall(h.SetPoint, h, "TOP", root, "BOTTOM", 0, -6 - pad - down / hs)
  else ok = pcall(h.SetPoint, h, "TOP", root, "TOP", 0, -44) end
  if not ok then h:ClearAllPoints(); h:SetPoint("TOP", UIParent, "TOP", 0, -80); where = "screen" end
  h.where = where
end
