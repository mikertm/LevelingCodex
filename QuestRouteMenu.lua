-- QuestRouteMenu.lua: the step window's Quests button. A left click opens a quick list of the
-- leveling routes (quest chapters) that suit your level (Quests.lua's Q.levelRoutes): click one to
-- load it, or to pick it up where you left it when you have started it. A right click opens the
-- Quests tab, as the button always did.
-- Plain frames only, never attached to the controller (the step window isn't either), so nothing
-- here can taint Blizzard's controller actions; Esc closes it through Window.lua's closeWithEsc.
local _, ns = ...
local Q = ns.quests
local try = Q.try
local RM = {}
ns.routeMenu = RM

RM.LIMIT = 10           -- routes listed; the rest are in Quests > Route
local ROW, WIDTH, PAD = 24, 340, 8
local menu, rows = nil, {}

local BOOK = { icon = "Interface\\QuestFrame\\UI-QuestLog-BookIcon", alt = "INV_Misc_Book_09" }
local function paintIcon(tex, look)
  if look.icon and ns.art.hasFile(look.icon) then
    tex:SetTexture(look.icon)
    tex:SetTexCoord(0, 1, 0, 1)
  else
    ns.setIcon(tex, look.alt)
    tex:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  end
end

local function rowAt(i)
  if rows[i] then return rows[i] end
  local r = CreateFrame("Button", nil, menu)
  r:SetSize(WIDTH - 2 * PAD, ROW)
  r.hl = r:CreateTexture(nil, "HIGHLIGHT")
  r.hl:SetAllPoints()
  r.hl:SetColorTexture(1, 1, 1, 0.1)
  r.lit = r:CreateTexture(nil, "BACKGROUND")
  r.lit:SetAllPoints()
  r.icon = r:CreateTexture(nil, "ARTWORK")
  r.icon:SetSize(16, 16)
  r.icon:SetPoint("LEFT", 2, 0)
  r.label = r:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  r.label:SetPoint("LEFT", 24, 0)
  r.label:SetJustifyH("LEFT")
  try(r.label.SetWordWrap, r.label, false)
  r.where = r:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  r.where:SetPoint("RIGHT", -4, 0)
  r.where:SetJustifyH("RIGHT")
  try(r.where.SetWordWrap, r.where, false)
  r:SetScript("OnEnter", ns.art.showTip)
  r:SetScript("OnLeave", ns.art.hideTip)
  rows[i] = r
  return r
end

local function build()
  if menu then return menu end
  menu = ns.art.frame("Frame", "LevelingCodexRouteMenu", UIParent)
  menu:SetFrameStrata("DIALOG")
  menu:SetClampedToScreen(true)
  menu:EnableMouse(true)
  menu:SetSize(WIDTH, 60)
  menu:Hide()
  menu.title = menu:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  menu.title:SetPoint("TOPLEFT", PAD + 2, -PAD)
  menu.title.codexHead = 12
  menu.close = ns.art.iconButton(menu, ns.art.FILES.closeUp, "x")
  menu.close:SetSize(18, 18)
  if menu.close.icon then menu.close.icon:SetSize(16, 16) end
  menu.close:SetPoint("TOPRIGHT", -4, -4)
  menu.close.codexLabel, menu.close.tipTitle = "Close", "Close"
  menu.close:SetScript("OnClick", function() menu:Hide() end)
  menu.foot = menu:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  menu.foot:SetWidth(WIDTH - 2 * PAD)
  menu.foot:SetJustifyH("LEFT")
  if ns.closeWithEsc then ns.closeWithEsc(menu) end
  -- the controller: D-pad between the rows, A picks, B closes (it's opened on purpose and closes after a pick)
  if ns.gamepad and ns.gamepad.attach then
    ns.gamepad.attach(menu, { focusables = ns.gamepad.autoFocusables(menu) })
  end
  RM.menu = menu
  return menu
end

-- Load a route: back from a side guide first, then the chapter's active quest when it has one
-- (where you left it), else its first open step.
function RM.load(section)
  local before = Q.current()
  if before and before.section == section then return true end
  if before and before.section.side then Q.jump(section) end
  if not Q.resumeActive(section) then Q.jump(section) end
  local now = Q.current()
  if not (now and now.section == section) then return false end
  ns.showQuestViewer()
  return true
end

local function pick(entry)
  local section = entry.section
  if entry.current then menu:Hide() return end
  if RM.load(section) then
    ns.sayAs("quests", (entry.started and "Back on " or "Now following ") .. Q.plain(section.title) .. ".")
  else
    ns.sayAs("quests", "Couldn't switch to " .. Q.plain(section.title) .. " right now.")
  end
  menu:Hide()
end

function RM.refresh()
  if not (menu and menu:IsShown()) then return end
  ns.art.paintCard(menu)
  local C = ns.C
  local lvl = UnitLevel("player") or 1
  menu.title:SetText("ROUTES FOR LEVEL " .. lvl)
  menu.title:SetTextColor(ns.rgba(C.gold))
  local list, more = Q.levelRoutes(RM.LIMIT)
  local y, n = 28, 0
  local function add(label, where, lit, onClick, tipTitle, tipText, tipRows, codex)
    n = n + 1
    local r = rowAt(n)
    r:ClearAllPoints()
    r:SetPoint("TOPLEFT", PAD, -y)
    r.where:SetText(where or "")
    local whereW = math.ceil(tonumber(try(r.where.GetStringWidth, r.where)) or 90)
    r.label:SetWidth(math.max(60, WIDTH - 2 * PAD - 24 - whereW - 12))
    r.label:SetText(label)
    paintIcon(r.icon, BOOK)
    r.lit:SetColorTexture(C.gold[1], C.gold[2], C.gold[3], lit and 0.18 or 0)
    r.label:SetTextColor(ns.rgba(lit and C.gold or C.light))
    r.tipTitle, r.tipText, r.tipRows, r.codexLabel = tipTitle, tipText, tipRows, codex
    r:SetScript("OnClick", onClick)
    r:Show()
    y = y + ROW
  end
  for _, e in ipairs(list) do
    local s = e.section
    local title = Q.plain(s.title)
    local pct = e.total > 0 and math.floor(e.done / e.total * 100 + 0.5) or 0
    local state = e.current and "Current" or e.started and ("Resume " .. pct .. "%") or "Start"
    local where = "Lv " .. s.levels[1] .. "-" .. s.levels[2] .. "  " .. state
    local tip = e.current and "You are on this route."
      or e.started and "Click to pick it up where you left it."
      or "Click to start this route."
    local tipRows = { { "Levels", s.levels[1] .. "-" .. s.levels[2] }, { "Steps done", e.done .. " of " .. e.total } }
    if e.here then tipRows[#tipRows + 1] = { "In the zone you're in" } end
    if s.alternate then tipRows[#tipRows + 1] = { "A side route: it ends on its own and suggests where to go next." } end
    add(title, where, e.current, function() pick(e) end, title, tip, tipRows, "Route " .. title)
  end
  if #list == 0 then
    add("No other route fits your level", nil, false, function() end, "Nothing to switch to",
      "Every leveling route for your level is done or not open yet.", nil, "No routes")
  end
  y = y + 4
  add(more > 0 and ("All routes (" .. more .. " more)") or "All routes", nil, false, function()
    menu:Hide(); ns.openQuestRoute()
  end, "All routes", "Opens Quests > Route: every route for your level, with its steps.", nil, "All routes")
  for i = n + 1, #rows do rows[i]:Hide() end
  menu.foot:ClearAllPoints()
  menu.foot:SetPoint("TOPLEFT", PAD + 2, -(y + 4))
  menu.foot:SetText("Right-click the Quests button to open the Quests tab.")
  menu:SetHeight(y + 12 + math.ceil(tonumber(try(menu.foot.GetStringHeight, menu.foot)) or 12) + PAD)
  ns.skinSupport.fonts(menu)
end

-- Open or close the list beside `anchor` (the Quests button): below it in the top half of the
-- screen, else above it. False when there's nowhere to show it.
function RM.toggle(anchor)
  build()
  if menu:IsShown() then menu:Hide() return true end
  if not (anchor and anchor:IsVisible()) then return false end
  menu:ClearAllPoints()
  local top = tonumber(try(anchor.GetTop, anchor)) or 0
  local screen = tonumber(try(UIParent.GetHeight, UIParent)) or 768
  if top > screen / 2 then
    menu:SetPoint("TOPRIGHT", anchor, "BOTTOMRIGHT", 0, -4)
  else
    menu:SetPoint("BOTTOMRIGHT", anchor, "TOPRIGHT", 0, 4)
  end
  menu:Show()
  RM.refresh()
  if ns.gamepad then ns.gamepad.refresh(menu) end
  return true
end

function RM.hide() if menu then menu:Hide() end end
function RM.shown() return menu and menu:IsShown() or false end
